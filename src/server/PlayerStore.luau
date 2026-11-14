--!strict
-- プレイヤーごとの記録を DataStore に保存する共通の部品。特技の記録（TokugiService）と秘計の熟練度の記録（JukurendoService）と
-- 進行（ProgressService）が使う。記録の形と変更の当て方は、使う側が Spec で渡す（計算は ReplicatedStorage.Shared の純粋関数に置き、Lune でテストする）。
--
-- - 記録は入室したらすぐ作る（DataStore を確かめ終える前や読み込みの前に受けた変更も落とさない）
-- - 入室時に読み込み、失敗したら間を空けて読み直す。読み込めないままでも新規の記録で続ける（isLoaded が false）
-- - 記録を変えるときは変更（Change）を渡す。変更は書くまで溜め、今の記録は、保存済みの記録に溜めた変更を当てたものにする。
--   読み込む前に受けた変更も、読み込んだ記録に当て直す
-- - 保存は UpdateAsync で、DataStore に今ある記録に溜めた変更を当てて書く。読み込みに失敗したまま保存しても、
--   ほかのサーバーが先に書いていても、記録は消えない。書けた変更は溜めた変更から外し、書いた記録を保存済みの記録にする
-- - 保存は変更を受けたらすぐと、退室時とサーバーの終了時（BindToClose）に行う。
--   同じプレイヤーの保存は1つずつ行う（重ねると同じ変更を2回当てるため）
-- - 保存が全部失敗したら、変更を溜めたまま未保存（isUnsaved）にして本人の画面へ知らせる。次の変更でも書くが、来なくても、在室中も退室後も
--   サーバーがある間 Config.PlayerStore.KakinaoshiMachi 秒ごとに書き直す。未保存は溜めた変更を全部書けたときだけ消す。
--   閉じるときは TojiruMachi 秒まで待ち、書けなかった分は警告を残して失われる。DataStore が戻らないままサーバーが閉じたときの変更は守れない
--   （#150 の PM判断 2026-11-05 17:45、20:08）
-- - UpdateAsync が書き終えた後にエラーを返しても、やり直しで同じ変更は一度だけ入る（書いた入室と件数の短い履歴を
--   保存データに持つ。ReplicatedStorage.Shared.HozonRireki）。ただし、やり直すまでに同じ鍵へ別の入室が Config.PlayerStore.RirekiKensu 件以上
--   書くか、履歴を知らない前の版のサーバーが書くと、もう一度入る（防げない。PlayerStoreGenkai.spec.luau）。
--   2回当てても変わらない記録（Spec の idempotent）は履歴を持たず、保存の形を変えない
-- - サーバーを移る前の検査に、すべての記録をまとめた様子を返す（kakikomiChu・mihozon・yomikomi）。読み込めなかった記録は、
--   yominaosu で読み直せる（入室のときの読み込みは、失敗したら自分では読み直さない。#190）
-- - Studio では本番と別の DataStore（名前の後ろに Studio を付ける）に保存する
-- - Studio で DataStore が使えないとき（公開前のプレースや、API サービスへのアクセスを許していないとき）は、
--   警告を出してサーバーのメモリにだけ保存する。サーバーを閉じると消える。確かめるための読み（Probe）はこのために Studio でだけ行い、
--   確かめ終えるまで読みと保存は待つ
-- - 本番はメモリへ落とさない（読めた扱いのまま、書いた記録がサーバーを閉じると消える）。確かめる読みも行わない（結果を使わず、
--   返らないと全員の読みと保存を止める）。GetDataStore が失敗しても読み込みと保存の失敗として扱い、読み書きのたびに開き直す

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local HozonRireki = require(ReplicatedStorage.Shared.HozonRireki)

local PlayerStore = {}

-- 読み込みと保存を試す回数と、やり直すまでの秒数（回ごとに倍にする）
local ATTEMPTS = 3
local RETRY_WAIT = 1

-- 窓口で作る保存の障害（Studio のテストプレイだけ）。すべての記録の、本物の保存と同じ道で失敗させる。
-- Mae は書く前に、Ato は書いた後にエラーを返す
export type Koshou = "Mae" | "Ato"
local koshou: Koshou? = nil

-- 保存の障害を作る（nil で止める）。本番では何もせず false
function PlayerStore.setKoshou(value: Koshou?): boolean
	if not RunService:IsStudio() then
		return false
	end
	koshou = value
	return true
end

-- 窓口で作る、記録の様子の見せかけ（Studio のテストプレイだけ。#190）。本物の記録と保存には触らず、サーバーを移る前の検査
-- （kakikomiChu・mihozon・yomikomi）の返事だけを変える。Kakikomi は書いている最中、Mihozon は保存に失敗した変更が残っている、
-- YomikomiChu は読み込みの途中、YomikomiShippai は読み込めなかった
export type Mogi = "Kakikomi" | "Mihozon" | "YomikomiChu" | "YomikomiShippai"
local mogi: Mogi? = nil

-- 記録の様子の見せかけを作る（nil で止める）。本番では何もせず false
function PlayerStore.setMogi(value: Mogi?): boolean
	if not RunService:IsStudio() then
		return false
	end
	mogi = value
	return true
end

function PlayerStore.getMogi(): Mogi?
	return mogi
end

export type Spec<Data, Change> = {
	-- DataStore の名前。Studio では後ろに Studio を付けた名前を使う
	name: string,
	-- 新規の記録
	new: () -> Data,
	-- DataStore から読んだ値を記録にする。表でないなど読めなければ nil（新規として扱う）
	normalize: (raw: unknown) -> Data?,
	-- 記録に変更を1つ当てた記録を返す。引数は書き換えない
	apply: (data: Data, change: Change) -> Data,
	-- 同じ変更を2回当てても記録が変わらないか（和集合など）。true なら一度だけ当てる履歴を持たず、保存データの形を変えない
	idempotent: boolean?,
}

export type Store<Data, Change> = {
	-- 記録が変わったとき（読み込み・変更・保存で書いた記録を取り込んだとき・消したとき）に、プレイヤーで発火する
	changed: RBXScriptSignal,
	-- 入退室の処理と BindToClose を始める
	start: () -> (),
	-- 読み込みを終えたか（読み込めなかったときも true）
	isReady: (player: Player) -> boolean,
	-- 保存済みの記録を読めたか。一度でも保存できたら true。DataStore が使えない環境ではメモリから読むので true
	isLoaded: (player: Player) -> boolean,
	-- 保存が全部失敗して、書けていない変更が残っているか。書けたら false に戻る
	isUnsaved: (player: Player) -> boolean,
	-- 今の記録。入室していなければ新規の記録
	get: (player: Player) -> Data,
	-- 記録に変更を当て、すぐ保存する。入室していなければ何もせず false
	change: (player: Player, change: Change) -> boolean,
	-- 保存済みの記録ごと消して新規の記録にする（確認のやり直し用）。消せたら true
	reset: (player: Player) -> boolean,
	-- 保存先と、読み込みと保存の様子（窓口の確認用）
	describe: (player: Player) -> { [string]: any },
}

-- プレイヤー1人の記録の様子
type Record<Data, Change> = {
	-- 保存済みの記録（読み込んだ記録か、最後に書いた記録）。読み込む前と読めなかったときは新規の記録
	base: Data,
	-- まだ書いていない変更（受けた順）
	pending: { Change },
	-- base に pending を当てた、今の記録
	data: Data,
	ready: boolean,
	loaded: boolean,
	-- 保存している最中か
	saving: boolean,
	-- 保存が全部失敗して、書けていない変更が残っているか
	unsaved: boolean,
	-- この入室の ID と、書けたと確かめた変更の数。受けた変更の番号は 1 から続く（一度だけ当てる履歴に使う）
	id: string,
	written: number,
	-- 書き直しを待っているか（1人に1つだけ動かす）
	kakinaoshi: boolean,
	-- 読み込めなかった記録を読み直している最中か（1人に1つだけ動かす）
	yominaoshi: boolean,
	-- 退室したか
	left: boolean,
}

local function keyOf(userId: number): string
	return `Player_{userId}`
end

-- 作ったストアごとの、その人の記録を書いている最中かを返す関数
local kakikomi: { (player: Player) -> boolean } = {}
-- 作ったストアごとの、その人の記録に保存に失敗した変更が残っているかを返す関数
local mihozon: { (player: Player) -> boolean } = {}

-- 記録の読み込みの様子。Chu は読み込みの途中（入室の処理の前と、読み直しの途中も）、Shippai は読み込めなかった（新規の記録で
-- 続けている）、Yometa は保存済みの記録を読めた（一度でも保存できたときも）
export type Yomikomi = "Chu" | "Shippai" | "Yometa"
-- 作ったストアごとの、その人の記録の読み込みの様子を返す関数
local yomikomi: { (player: Player) -> Yomikomi } = {}
-- 作ったストアごとの、その人の読み込めなかった記録を読み直す関数
local yominaoshi: { (player: Player) -> () } = {}

-- どれかの記録に、まだ書いていない変更があるか、保存している最中か。サーバーを移る前に待つのに使う（#192）。
-- 保存が失敗して未保存のままの間も true（待つ側が上限の秒で打ち切る）
function PlayerStore.kakikomiChu(player: Player): boolean
	if mogi == "Kakikomi" or mogi == "Mihozon" then
		return true
	end
	for _, check in kakikomi do
		if check(player) then
			return true
		end
	end
	return false
end

-- どれかの記録に、保存に失敗して書けていない変更が残っているか（書き直しを待っている間も true）
function PlayerStore.mihozon(player: Player): boolean
	if mogi == "Mihozon" then
		return true
	end
	for _, check in mihozon do
		if check(player) then
			return true
		end
	end
	return false
end

-- すべての記録の読み込みの様子をまとめる（#190 の PM判断 2026-11-14。未保存と書き込み中の検査だけでは、読み込みが済んだ
-- ことにならない）。どれかが途中なら Chu、途中が無くてどれかが読み込めていなければ Shippai、全部読めていれば Yometa
function PlayerStore.yomikomi(player: Player): Yomikomi
	if mogi == "YomikomiChu" then
		return "Chu"
	elseif mogi == "YomikomiShippai" then
		return "Shippai"
	end
	local kekka: Yomikomi = "Yometa"
	for _, check in yomikomi do
		local jotai = check(player)
		if jotai == "Chu" then
			return "Chu"
		elseif jotai == "Shippai" then
			kekka = "Shippai"
		end
	end
	return kekka
end

-- 読み込めなかった記録を読み直し始める（待たない。済んだかは yomikomi で見る）。読めている記録と、読み込みの途中の記録には
-- 何もしない。入室のときの読み込みは失敗したら読み直さないので、押し直しで読み直せるようにする
function PlayerStore.yominaosu(player: Player)
	for _, naosu in yominaoshi do
		task.spawn(naosu, player)
	end
end

function PlayerStore.new<Data, Change>(spec: Spec<Data, Change>): Store<Data, Change>
	local records: { [Player]: Record<Data, Change> } = {}
	table.insert(kakikomi, function(player: Player): boolean
		local record = records[player]
		return record ~= nil and (#record.pending > 0 or record.saving)
	end)
	table.insert(mihozon, function(player: Player): boolean
		local record = records[player]
		return record ~= nil and record.unsaved
	end)
	-- 記録を保存する DataStore。開くまでと、メモリに保存するときは nil
	local opened: DataStore? = nil
	-- 保存先の種類（窓口の確認用）。Opening は確かめている最中（Studio）、DataStore、Memory（Studio で使えないとき）、
	-- Unavailable は本番で GetDataStore が失敗して開き直している間
	local kind = "Opening"
	-- Studio で DataStore が使えないときの保存先（UserId から引く）
	local memory: { [number]: Data } = {}
	-- サーバーを閉じ始めたか
	local closing = false
	local changedEvent = Instance.new("BindableEvent")
	local storeName = if RunService:IsStudio() then `{spec.name}Studio` else spec.name

	-- 失敗したら間を空けてやり直す。成功したら true と結果、全部失敗したら false と最後のエラーを返す
	local function retry(label: string, attempt: () -> any): (boolean, any)
		local wait = RETRY_WAIT
		local lastError: any = nil
		for index = 1, ATTEMPTS do
			local ok, result = pcall(attempt)
			if ok then
				return true, result
			end
			lastError = result
			warn(`PlayerStore（{storeName}）: {label} に失敗した（{index}/{ATTEMPTS}回目）: {result}`)
			if index < ATTEMPTS then
				task.wait(wait)
				wait *= 2
			end
		end
		return false, lastError
	end

	local function applyAll(data: Data, changes: { Change }): Data
		local result = data
		for _, change in changes do
			result = spec.apply(result, change)
		end
		return result
	end

	-- 保存先を決める。本番はメモリへ落とさない。Studio は確かめて、使えなければ警告を出してメモリに保存する
	local function openStore()
		if not RunService:IsStudio() then
			local ok, result = pcall(function()
				return DataStoreService:GetDataStore(storeName)
			end)
			if ok then
				opened = result
				kind = "DataStore"
			else
				warn(
					`PlayerStore: DataStore {storeName} を開けない（{result}）。読み込みと保存はやり直す`
				)
				kind = "Unavailable"
			end
			return
		end
		if game.GameId == 0 then
			warn(
				`PlayerStore: プレースが公開されていないので DataStore {storeName} を使えない。記録はこのサーバーのメモリにだけ保存する`
			)
			kind = "Memory"
			return
		end
		local ok, result = pcall(function()
			local dataStore = DataStoreService:GetDataStore(storeName)
			-- API サービスへのアクセスを許していないと、ここで失敗する
			dataStore:GetAsync("Probe")
			return dataStore
		end)
		if ok then
			opened = result
			kind = "DataStore"
			return
		end
		warn(
			`PlayerStore: DataStore {storeName} を使えない（{result}）。記録はこのサーバーのメモリにだけ保存する`
		)
		kind = "Memory"
	end

	-- 読み書きする DataStore。本番で開けていなければ開き直す。失敗はエラーのまま retry へ渡す
	local function dataStoreNow(): DataStore
		local dataStore = opened
		if dataStore then
			return dataStore
		end
		local reopened = DataStoreService:GetDataStore(storeName)
		opened = reopened
		kind = "DataStore"
		return reopened
	end

	-- 保存済みの記録を読む。読めたら記録（無ければ nil）と true、読めなければ nil と false を返す。
	-- 3つ目は、読んだ記録にこの入室の変更を何件目まで当ててあるか
	local function read(player: Player, record: Record<Data, Change>): (Data?, boolean, number)
		while kind == "Opening" do
			task.wait()
		end
		if kind == "Memory" then
			return memory[player.UserId], true, 0
		end
		local ok, raw = retry(`{player.Name} の読み込み`, function()
			return dataStoreNow():GetAsync(keyOf(player.UserId))
		end)
		if not ok then
			return nil, false, 0
		end
		return spec.normalize(raw), true, HozonRireki.appliedOf(raw, record.id)
	end

	-- 溜めた変更を UpdateAsync で書く。書けた値を返し、失敗はエラーのまま retry へ渡す（エラーでも書けていることがある）
	local function writeChanges(player: Player, record: Record<Data, Change>, from: number, changes: { Change }): any
		if koshou == "Mae" then
			error("窓口で作った保存の障害（書く前）", 0)
		end
		local written = dataStoreNow():UpdateAsync(keyOf(player.UserId), function(old: unknown)
			if spec.idempotent then
				return applyAll(spec.normalize(old) or spec.new(), changes)
			end
			return HozonRireki.applyOnce(spec, old, record.id, from, changes, Config.PlayerStore.RirekiKensu)
		end)
		if koshou == "Ato" then
			error("窓口で作った保存の障害（書いた後）", 0)
		end
		return written
	end

	-- 退室した人の変更を全部書けたら、記録を片付ける
	local function forgetIfDone(player: Player, record: Record<Data, Change>)
		if record.left and #record.pending == 0 and not record.saving and records[player] == record then
			records[player] = nil
		end
	end

	local save: (player: Player, record: Record<Data, Change>) -> ()

	-- 書けなかった変更を、書けるまで KakinaoshiMachi 秒ごとに書き直す（在室中も退室後も）。閉じるときは BindToClose が受け持つ
	local function kakinaoshi(player: Player, record: Record<Data, Change>)
		if record.kakinaoshi then
			return
		end
		record.kakinaoshi = true
		while #record.pending > 0 and not closing do
			task.wait(Config.PlayerStore.KakinaoshiMachi)
			if not closing then
				save(player, record)
			end
		end
		record.kakinaoshi = false
	end

	-- 溜めた変更を書く。同じプレイヤーの保存は1つずつ行い、前の保存が終わるのを待つ
	save = function(player: Player, record: Record<Data, Change>)
		-- 確かめ終えるまで書く先が決まらない。書くものが無ければ待たない
		while kind == "Opening" and #record.pending > 0 do
			task.wait()
		end
		while record.saving do
			task.wait()
		end
		local count = #record.pending
		if count == 0 then
			return
		end
		record.saving = true
		local changes = table.move(record.pending, 1, count, 1, {})
		local from = record.written
		local ok = true
		local written: any = nil
		if kind == "Memory" then
			local merged = applyAll(memory[player.UserId] or spec.new(), changes)
			memory[player.UserId] = merged
			written = merged
		else
			ok, written = retry(`{player.Name} の保存`, function()
				return writeChanges(player, record, from, changes)
			end)
		end
		record.saving = false
		if not ok then
			warn(
				`PlayerStore（{storeName}）: {player.Name} の変更 {#record.pending} 件が未保存。後でまた書く`
			)
			if not record.unsaved then
				record.unsaved = true
				if records[player] == record then
					changedEvent:Fire(player)
				end
			end
			if not closing then
				task.spawn(kakinaoshi, player, record)
			end
			return
		end
		-- 書けた変更を外し、書いた記録に、保存している間に受けた変更を当て直す
		record.written = from + count
		record.pending = table.move(record.pending, count + 1, #record.pending, 1, {})
		-- 保存している間に受けた変更は、待っている次の保存が書く。全部書けるまで未保存は消さない
		record.unsaved = record.unsaved and #record.pending > 0
		record.base = spec.normalize(written) or applyAll(record.base, changes)
		record.loaded = true
		record.data = applyAll(record.base, record.pending)
		if records[player] == record then
			changedEvent:Fire(player)
		end
		forgetIfDone(player, record)
	end

	-- 読んだ記録を取り込む（入室のときの読み込みと、読み直し）。読み込む間に保存できていれば、書いた記録の方が新しいので
	-- 読んだ記録は捨てる
	local function torikomu(record: Record<Data, Change>, stored: Data?, loaded: boolean, applied: number)
		if record.loaded then
			return
		end
		if stored then
			record.base = stored
		end
		record.loaded = loaded
		-- 読んだ記録に当たっている変更（書けたのに応答がエラーだった分）は、今の記録に重ねない
		local skip = math.max(applied - record.written, 0)
		record.data = applyAll(record.base, table.move(record.pending, skip + 1, #record.pending, 1, {}))
	end

	local function onPlayerAdded(player: Player)
		if records[player] then
			return
		end
		local fresh = spec.new()
		local record: Record<Data, Change> = {
			base = fresh,
			pending = {},
			data = fresh,
			ready = false,
			loaded = false,
			saving = false,
			unsaved = false,
			id = HttpService:GenerateGUID(false),
			written = 0,
			kakinaoshi = false,
			yominaoshi = false,
			left = false,
		}
		records[player] = record
		local stored, loaded, applied = read(player, record)
		if records[player] ~= record then
			-- 読み込む間に抜けた
			return
		end
		torikomu(record, stored, loaded, applied)
		record.ready = true
		changedEvent:Fire(player)
	end

	table.insert(yomikomi, function(player: Player): Yomikomi
		local record = records[player]
		if not record or not record.ready or record.yominaoshi then
			return "Chu"
		end
		return if record.loaded then "Yometa" else "Shippai"
	end)
	table.insert(yominaoshi, function(player: Player)
		local record = records[player]
		if not record or not record.ready or record.loaded or record.yominaoshi then
			return
		end
		record.yominaoshi = true
		local ok, stored, loaded, applied = pcall(read, player, record)
		record.yominaoshi = false
		if not ok or records[player] ~= record then
			return
		end
		torikomu(record, stored, loaded, applied)
		changedEvent:Fire(player)
	end)

	local function onPlayerRemoving(player: Player)
		local record = records[player]
		if not record then
			return
		end
		record.left = true
		save(player, record)
		-- 書けなかった変更は kakinaoshi が書き、書けたときに片付ける
		forgetIfDone(player, record)
	end

	local store: Store<Data, Change> = {
		changed = changedEvent.Event,
		start = function()
			Players.PlayerAdded:Connect(onPlayerAdded)
			Players.PlayerRemoving:Connect(onPlayerRemoving)
			-- DataStore を確かめる間、ほかのサービスの起動を待たせない
			task.spawn(openStore)
			for _, player in Players:GetPlayers() do
				task.spawn(onPlayerAdded, player)
			end
			-- サーバーを閉じるときに、残っている全員の変更を書き終えるまで、上限の秒まで待つ。
			-- 書けなかった分は失われるので、警告を残す
			game:BindToClose(function()
				closing = true
				local deadline = os.clock() + Config.PlayerStore.TojiruMachi
				local closingRecords = table.clone(records)
				local remaining = 0
				for player, record in closingRecords do
					remaining += 1
					task.spawn(function()
						save(player, record)
						while #record.pending > 0 and os.clock() < deadline do
							task.wait(RETRY_WAIT)
							save(player, record)
						end
						remaining -= 1
					end)
				end
				while remaining > 0 and os.clock() < deadline do
					task.wait()
				end
				for player, record in closingRecords do
					if #record.pending > 0 then
						warn(
							`PlayerStore（{storeName}）: {player.Name} の変更 {#record.pending} 件は閉じるまでに保存できなかった（未保存のまま失われる）`
						)
					end
				end
			end)
		end,
		isReady = function(player: Player): boolean
			local record = records[player]
			return record ~= nil and record.ready
		end,
		isLoaded = function(player: Player): boolean
			local record = records[player]
			return record ~= nil and record.loaded
		end,
		isUnsaved = function(player: Player): boolean
			local record = records[player]
			return record ~= nil and record.unsaved
		end,
		get = function(player: Player): Data
			local record = records[player]
			return if record then record.data else spec.new()
		end,
		change = function(player: Player, change: Change): boolean
			local record = records[player]
			if not record then
				return false
			end
			table.insert(record.pending, change)
			record.data = spec.apply(record.data, change)
			changedEvent:Fire(player)
			task.spawn(save, player, record)
			return true
		end,
		reset = function(player: Player): boolean
			local record = records[player]
			if not record or kind == "Opening" then
				return false
			end
			while record.saving do
				task.wait()
			end
			record.saving = true
			local ok = true
			if kind == "Memory" then
				memory[player.UserId] = nil
			else
				ok = retry(`{player.Name} の記録の削除`, function()
					return dataStoreNow():RemoveAsync(keyOf(player.UserId))
				end)
			end
			record.saving = false
			if not ok then
				return false
			end
			local fresh = spec.new()
			record.base = fresh
			record.pending = {}
			record.data = fresh
			record.ready = true
			record.loaded = true
			record.unsaved = false
			if records[player] == record then
				changedEvent:Fire(player)
			end
			return true
		end,
		describe = function(player: Player): { [string]: any }
			local record = records[player]
			return {
				store = kind,
				name = storeName,
				ready = record ~= nil and record.ready,
				loaded = record ~= nil and record.loaded,
				pending = if record then #record.pending else 0,
				saving = record ~= nil and record.saving,
				unsaved = record ~= nil and record.unsaved,
				kakinaoshi = record ~= nil and record.kakinaoshi,
			}
		end,
	}
	return store
end

return PlayerStore
