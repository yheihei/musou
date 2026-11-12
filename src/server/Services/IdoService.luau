--!strict
-- 出撃と帰還でサーバーを移る（#185 の案2、#187）。計算は ReplicatedStorage.Shared.ShutsugekiIdo、数値は Config の Ido 節。
--
-- - ロビーのサーバーは、経路の旗（既定は本番が Config.Ido.Yukou、Studio が YukouStudio。窓口の SetYoyakuIdo で上書き）が有効なら、1人の出撃を同じ Place の
--   予約サーバーへ送る。選択（ステージ・キャラクター・秘計）は出撃の切符にして TeleportData に載せる
-- - 着いたサーバー（戦闘のサーバー）は切符を読み、記録の読み込みを待ちながら、今の選択の決まり（SelectionService）を通して
--   選び直し、同じサーバーの中で出撃する。期限までに通らなければ切符を捨て、今のロビーの画面に任せる
-- - 戦闘のサーバーでの「ロビーへ戻る」は、帰還の切符を持たせて公開サーバーへ送る。リトライは今までどおり同じサーバーの中
-- - 移動が失敗したら、出撃も帰還も同じサーバーの中の今までの動きへ落とす（呼び出しの例外、TeleportInitFailed のやり直しを
--   使い切ったとき、送ってから IdoKigen 秒たっても残っているとき）
-- - 送る前に、送る人の記録（PlayerStore）の書き込みが済むのを Config.Ido.HozonMachi 秒まで待つ。過ぎても書けていなければ
--   送らずに、移動の失敗と同じ動きへ落とす（組は残して IdoShippai を返す。#192 の PM判断 2026-11-12 01:54）
-- - 戦闘のサーバーかどうかと、入った人の切符は SentoHantei が決めて読む（本番は予約サーバーの印、Studio は最初に入った人の
--   出撃の切符。本番の公開サーバーは切符を読まない）
-- - 戦闘のサーバーかどうかは workspace の Attribute（ShutsugekiIdo.SENTO_ATTRIBUTE）にも置く。切符からの出撃の進みも
--   Attribute（TOCHAKU_ATTRIBUTE）に置き、クライアント（IdoClient）が覆いを外すのに使う
-- - 募集の組（#188）の出撃は、人数を問わず同じ経路で送る（#190）。送れなかったら同じサーバーの中へは落とさず、
--   リーダーに理由を返す（ロビーのサーバーでは戦わない）。切符に組のリーダーを載せ、着いたサーバーでもリーダーにする
-- - 送っている間の進み（試行の番号・保存の待ち・接続・やり直し・失敗の理由と失敗の後にいる場所）を、送る人それぞれの
--   Player の Attribute（IdoHyoji.ATTRIBUTE）に置く。クライアント（IdoClient）が読み込み表示に使う。送る組のメンバーにだけ
--   置くので、別の組の画面には出ない。失敗の知らせは、同じサーバーの中の動きへ落とす前に置く（#187 の PM判断 2026-11-12 08:50）
-- - 経路の旗（窓口の上書きを含む）は workspace の Attribute（IdoHyoji.YUKOU_ATTRIBUTE）にも置く
-- - 2人以上が着くときの確認（全員がそろうこと、一部だけ着いたときの開始）と、保存と読み込みの重なりは未確認（#185 の分割案 6・7）

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")

local Config = require(ReplicatedStorage.Shared.Config)
local IdoHyoji = require(ReplicatedStorage.Shared.IdoHyoji)
local SelectionRules = require(ReplicatedStorage.Shared.SelectionRules)
local ShutsugekiIdo = require(ReplicatedStorage.Shared.ShutsugekiIdo)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local PlayerStore = require(script.Parent.Parent.PlayerStore)
local SentoHantei = require(script.Parent.Parent.SentoHantei)
local PartyService = require(script.Parent.PartyService)
local SelectionService = require(script.Parent.SelectionService)
local StageService = require(script.Parent.StageService)

local IdoService = {}

-- 送っている最中の1回分。メンバーの誰かが残っている間だけ持つ
type Okuri = {
	members: { Player },
	options: TeleportOptions,
	placeId: number,
	-- 同じサーバーの中の今までの動きへ落とす
	otosu: () -> (),
	-- TeleportInitFailed でやり直した回数
	kaisu: number,
	-- 終わったか（全員が出たか、落としたか）
	owari: boolean,
	-- 試行の番号（このサーバーで 1 から増える）。クライアントが知らせを対応付ける
	ban: number,
	shurui: IdoHyoji.Shurui,
	-- 落としたときにメンバーがいる場所
	basho: IdoHyoji.Basho,
	-- 記録の書き込みを待った秒（待ちが終わってから）
	hozon: number?,
	-- 保存の待ちが済んで、移動を呼び出す段階に入ったか（入る前の初期化の失敗の知らせは、前の試行のものなので読まない）
	yonda: boolean,
}

-- 着いたサーバーの、切符からの出撃の進み
type Tochaku = {
	kippu: ShutsugekiIdo.Kippu,
	-- 最初の人が着いた時刻（os.clock）
	hajime: number,
	-- Machi は選び直しの途中、Hajimeta は出撃した、Akirameta は期限切れ、Yameta は先にロビー以外のフェーズになっていた
	jotai: "Machi" | "Hajimeta" | "Akirameta" | "Yameta",
	-- 最後に断られた理由
	kyohi: string?,
}

-- 窓口で上書きした経路の旗。nil なら Config のまま
local yukouOverride: boolean? = nil
-- 窓口で上書きした出撃の送り先の PlaceId（失敗の確認用）。nil なら今の Place
local sakiOverride: number? = nil
-- 窓口で上書きした帰還の送り先の PlaceId（失敗の確認用）。nil なら今の Place
local kikanSakiOverride: number? = nil
-- 窓口で決めた確認用の切符。Member は来ない人を足し、Stage は存在しないステージにする。nil なら選択のまま
local nise: ("Member" | "Stage")? = nil
-- 最後に送ったときに、記録の書き込みを待った秒と、その結果（Kaketa は書けて送った、Shippai・Jikangire は送らなかった）
local hozonMatta: number? = nil
local hozonKekka: ShutsugekiIdo.Hozon? = nil
-- 窓口で、移動の呼び出しを止めているか（送ったまま残ったときの時間切れ IdoKigen と、接続の表示の確認用）
local tome = false
-- 送っている最中の人（UserId から）
local idoChu: { [number]: Okuri } = {}
-- 同じサーバーの中の動きへ落とした回数と、最後の理由
local otoshita = 0
local otoshitaRiyu: string? = nil
-- 送った回数（出撃と帰還）
local okutta = 0
-- 最後に置いた知らせ（確認用）
local saigoTsuchi: string? = nil
-- 最後に帰還の試行が終わった（送れずに落とした）時刻（os.clock）。直後のロビーからの帰還を受け付けない（IdoHyoji.modoruMachi）
local kikanOwatta: number? = nil
-- ロビーからの帰還を、前の試行が終わった直後なので受け付けなかった回数（確認用）
local modoruKotowatta = 0
local tochaku: Tochaku? = nil
-- 入ったときに読んだ切符の種類（UserId から。確認用）
local kippuShurui: { [number]: string } = {}

-- 戦闘のサーバーか（決めるのは SentoHantei）
function IdoService.isSento(): boolean
	return SentoHantei.isSento()
end

local function yukou(): boolean
	return if yukouOverride ~= nil then yukouOverride else ShutsugekiIdo.hata(RunService:IsStudio())
end

-- 経路の旗を workspace の Attribute に置く（クライアントが、押した直後から読み込み表示を出すかを決める）
local function yukouOku()
	workspace:SetAttribute(IdoHyoji.YUKOU_ATTRIBUTE, yukou())
end

-- 送っている組のメンバーに、進みを知らせる（Player の Attribute。残っている人にだけ）
local function shiraseru(okuri: Okuri, dan: IdoHyoji.TsuchiDan, riyu: IdoHyoji.Riyu?)
	local text = IdoHyoji.kaku({
		ban = okuri.ban,
		shurui = okuri.shurui,
		dan = dan,
		riyu = riyu,
		basho = if dan == "Shippai" then okuri.basho else nil,
		kaisu = okuri.kaisu,
		hozon = okuri.hozon,
	})
	saigoTsuchi = text
	for _, member in okuri.members do
		if member.Parent then
			member:SetAttribute(IdoHyoji.ATTRIBUTE, text)
		end
	end
end

-- 送るのをやめて、同じサーバーの中の今までの動きへ落とす。hyoji は画面に出す理由
local function otosu(okuri: Okuri, riyu: string, hyoji: IdoHyoji.Riyu)
	if okuri.owari then
		return
	end
	okuri.owari = true
	if okuri.shurui == "Kikan" then
		kikanOwatta = os.clock()
	end
	-- 落とした先のフェーズの変化より先に、理由と今いる場所を知らせる
	shiraseru(okuri, "Shippai", hyoji)
	for _, member in okuri.members do
		if idoChu[member.UserId] == okuri then
			idoChu[member.UserId] = nil
		end
	end
	otoshita += 1
	otoshitaRiyu = riyu
	warn(`IdoService: 移動できなかったので、同じサーバーの中で続ける（{riyu}）`)
	okuri.otosu()
end

local function teleport(okuri: Okuri, players: { Player })
	if tome then
		-- 窓口で止めている。呼ばずに、送ったまま残ったときと同じにする
		return
	end
	local ok, message = pcall(function()
		TeleportService:TeleportAsync(okuri.placeId, players, okuri.options)
	end)
	if not ok then
		otosu(okuri, `TeleportAsync: {tostring(message)}`, "Teleport")
	end
end

-- members を options の先へ送る。失敗したら otosuFn を呼ぶ。basho は、失敗したときにメンバーがいる場所
local function okuru(
	members: { Player },
	placeId: number,
	options: TeleportOptions,
	otosuFn: () -> (),
	shurui: IdoHyoji.Shurui,
	basho: IdoHyoji.Basho
)
	okutta += 1
	local okuri: Okuri = {
		members = members,
		options = options,
		placeId = placeId,
		otosu = otosuFn,
		kaisu = 0,
		owari = false,
		ban = okutta,
		shurui = shurui,
		basho = basho,
		hozon = nil,
		yonda = false,
	}
	for _, member in members do
		idoChu[member.UserId] = okuri
	end
	task.spawn(function()
		-- 送る人の記録の書き込みが済むのを待つ。上限が来ても書けていなければ送らない（着いた先が古い記録で始めるのを避ける。#192）
		local hajime = os.clock()
		local function hozon(): ShutsugekiIdo.Hozon
			local chu, shippai = false, false
			for _, member in members do
				if member.Parent then
					chu = chu or PlayerStore.kakikomiChu(member)
					shippai = shippai or PlayerStore.mihozon(member)
				end
			end
			return ShutsugekiIdo.hozon(chu, shippai, os.clock() - hajime)
		end
		local kekka = hozon()
		if kekka == "Matsu" then
			-- 待つときだけ、保存の待ちを知らせる（書けていれば、すぐ接続へ進む）
			shiraseru(okuri, "Hozon")
		end
		while kekka == "Matsu" and not okuri.owari do
			task.wait(0.1)
			kekka = hozon()
		end
		hozonMatta = os.clock() - hajime
		hozonKekka = kekka
		okuri.hozon = hozonMatta
		if okuri.owari then
			return
		end
		if kekka ~= "Kaketa" then
			otosu(okuri, `Hozon{kekka}`, if kekka == "Shippai" then "HozonShippai" else "HozonJikangire")
			return
		end
		local iru: { Player } = {}
		for _, member in members do
			if member.Parent then
				table.insert(iru, member)
			end
		end
		if okuri.owari or #iru == 0 then
			return
		end
		okuri.yonda = true
		shiraseru(okuri, "Setsuzoku")
		teleport(okuri, iru)
		-- 呼び出しが成功しても、知らせなしに残ることがある。期限が来ても残っていたら落とす
		task.wait(Config.Ido.IdoKigen)
		otosu(okuri, "IdoKigen", "IdoKigen")
	end)
end

local function isIdoChu(members: { Player }): boolean
	for _, member in members do
		if idoChu[member.UserId] then
			return true
		end
	end
	return false
end

-- 出撃の切符を作る。窓口で確認用の切符を決めていたら、来ない人を足すか、存在しないステージにする
local function kippuOf(stageId: string, members: { Player }, leader: number?): ShutsugekiIdo.Kippu
	local list: { ShutsugekiIdo.Member } = {}
	for _, member in members do
		table.insert(list, {
			id = member.UserId,
			chara = SelectionService.getCharacter(member),
			hikei = SelectionService.getHikei(member),
		})
	end
	if nise == "Member" and #list < Config.Party.MaxMembers then
		table.insert(list, { id = 1, chara = nil, hikei = {} })
	end
	return ShutsugekiIdo.shutsugekiKippu(if nise == "Stage" then "NaiStage" else stageId, list, leader)
end

-- 出撃を予約サーバーへ送る。送ったら（送っている最中も）true、同じサーバーで始めるなら false
local function okuruShutsugeki(_player: Player, members: { Player }, stageId: string, koko: () -> ()): boolean
	if isIdoChu(members) then
		return true
	end
	if not ShutsugekiIdo.okuruBeki(yukou(), SentoHantei.isSento(), #members) then
		return false
	end
	local options = Instance.new("TeleportOptions")
	-- 予約サーバーの ID はサーバーで作る。新しい ID の最初の移動でサーバーができる
	options.ReservedServerId = HttpService:GenerateGUID(false)
	options:SetTeleportData(kippuOf(stageId, members, nil) :: any)
	okuru(members, sakiOverride or game.PlaceId, options, koko, "Shutsugeki", "Koko")
	return true
end

-- 募集の組（#188）の出撃を戦闘のサーバーへ送る。人数を問わず送り、送れなかったら shippai を呼ぶ（ロビーのサーバーでは戦わない）。
-- 組のリーダーを切符に載せ、着いたサーバーでもリーダーにする
local function okuruKumi(player: Player, members: { Player }, stageId: string, shippai: () -> ())
	if isIdoChu(members) then
		return
	end
	local options = Instance.new("TeleportOptions")
	options.ReservedServerId = HttpService:GenerateGUID(false)
	options:SetTeleportData(kippuOf(stageId, members, player.UserId) :: any)
	okuru(members, sakiOverride or game.PlaceId, options, shippai, "Shutsugeki", "Lobby")
end

-- 戦闘のサーバーから公開サーバーへ帰す。送ったら（送っている最中も）true、同じサーバーのロビーへ戻すなら false。
-- ロビーのフェーズからの帰還（帰還に失敗してこのサーバーのロビーに残った人の「公開ロビーへ戻る」。#187 の PM判断 2026-11-12）は、
-- リーダーが押したときだけ、切符からの出撃を待っている間でなければ受け付ける（IdoHyoji.modoreru）。
-- 押し直しは新しい試行（新しい番号）になり、保存の待ちからやり直す。送っている最中の重なりは今の試行にまとめる。
-- 前の帰還の試行が終わってから Config の Ido 節の ModoruMachi 秒は受け付けない（リザルトからの帰還には掛けない）
local function okuruKikan(player: Player, members: { Player }, koko: () -> ()): boolean
	if isIdoChu(members) then
		return true
	end
	if not SentoHantei.isSento() or #members == 0 then
		return false
	end
	local phase = PartyService.getPhase()
	if phase == "Lobby" then
		local current = tochaku
		local machi = current ~= nil and current.jotai == "Machi"
		if not IdoHyoji.modoreru(true, phase, PartyService.getLeader() == player, machi) then
			return false
		end
		-- 前の帰還の試行が終わった直後は受け付けない（すぐ失敗する送り先への連打で試行を重ねない。ボタンも同じ秒だけ送らない）
		if IdoHyoji.modoruMachi(kikanOwatta, os.clock()) then
			modoruKotowatta += 1
			return false
		end
	end
	local options = Instance.new("TeleportOptions")
	options:SetTeleportData(ShutsugekiIdo.kikanKippu() :: any)
	okuru(members, kikanSakiOverride or game.PlaceId, options, koko, "Kikan", "ImaLobby")
	return true
end

local function onTeleportInitFailed(player: Player, result: Enum.TeleportResult, message: string)
	local okuri = idoChu[player.UserId]
	-- 保存を待っている試行には当てない（終わった前の試行の遅れた知らせで、保存の待ちを飛ばして送らないように。
	-- 同じサーバーから帰還を押し直せるので起こりうる）
	if not okuri or okuri.owari or not okuri.yonda then
		return
	end
	if not ShutsugekiIdo.yarinaosu(okuri.kaisu) then
		otosu(okuri, `TeleportInitFailed: {result.Name} {message}`, "InitFailed")
		return
	end
	okuri.kaisu += 1
	shiraseru(okuri, "Setsuzoku")
	task.wait(Config.Ido.YarinaoshiMachi)
	if okuri.owari or player.Parent == nil then
		return
	end
	teleport(okuri, { player })
end

-- 切符のメンバーのうち、着いていて、待機中でない人（切符の順）
local function tsuitaMembers(kippu: ShutsugekiIdo.Kippu): { Player }
	local result = {}
	for _, member in kippu.members or {} do
		local player = Players:GetPlayerByUserId(member.id)
		if player and PartyService.isMember(member.id) and not PartyService.isWaiting(player) then
			table.insert(result, player)
		end
	end
	return result
end

-- 切符のとおりに選び直して出撃する。通ったら nil、断られたら理由を返す。選択の決まりは飛ばさない
local function erabu(kippu: ShutsugekiIdo.Kippu, tsuita: { Player }): SelectionRules.Reject?
	local leader = PartyService.getLeader()
	if not leader then
		return "NotLeader"
	end
	if SelectionService.getStage() ~= kippu.stage then
		local reject = SelectionService.selectStage(leader, kippu.stage :: string)
		if reject then
			return reject
		end
	end
	for _, player in tsuita do
		local member = ShutsugekiIdo.memberOf(kippu, player.UserId) :: ShutsugekiIdo.Member
		if member.chara and SelectionService.getCharacter(player) ~= member.chara then
			local reject = SelectionService.selectCharacter(player, member.chara)
			if reject then
				return reject
			end
		end
		local mine = SelectionService.getHikei(player)
		for _, id in member.hikei do
			if not table.find(mine, id) then
				local reject = SelectionService.selectHikei(player, id, true)
				if reject then
					return reject
				end
			end
		end
	end
	return StageService.shutsugeki(leader, nil, nil, true)
end

local function setJotai(current: Tochaku, jotai: "Machi" | "Hajimeta" | "Akirameta" | "Yameta")
	current.jotai = jotai
	workspace:SetAttribute(ShutsugekiIdo.TOCHAKU_ATTRIBUTE, jotai)
end

-- 着いたサーバーで、切符のメンバーを待ち、選び直して出撃する
local function runTochaku(current: Tochaku)
	while true do
		if PartyService.getPhase() ~= "Lobby" then
			setJotai(current, "Yameta")
			return
		end
		local keika = os.clock() - current.hajime
		local tsuita = tsuitaMembers(current.kippu)
		local handan = ShutsugekiIdo.tochaku(#(current.kippu.members or {}), #tsuita, keika)
		if handan == "Akirameru" then
			setJotai(current, "Akirameta")
			return
		end
		if handan == "Hajimeru" then
			local reject = erabu(current.kippu, tsuita)
			if not reject then
				setJotai(current, "Hajimeta")
				return
			end
			current.kyohi = reject
			if not ShutsugekiIdo.erabinaosu(keika) then
				setJotai(current, "Akirameta")
				warn(
					`IdoService: 切符のとおりに出撃できなかった（{reject}）。ロビーの画面に任せる`
				)
				return
			end
		end
		task.wait(Config.Ido.ErabiMachi)
	end
end

local function onPlayerAdded(player: Player)
	if not SentoHantei.yomuServer() then
		-- 本番の公開サーバーは切符を読まない
		return
	end
	local kippu = SentoHantei.miru(player)
	kippuShurui[player.UserId] = if kippu then kippu.shurui else "Nashi"
	if SentoHantei.isSento() and not tochaku and kippu and kippu.shurui == "Shutsugeki" then
		local current: Tochaku = { kippu = kippu, hajime = os.clock(), jotai = "Machi", kyohi = nil }
		tochaku = current
		if kippu.leader then
			-- 送った組のリーダーを、着いた順に依らずリーダーにする（着いていなければ、着いた人の中で決まる）
			PartyService.setLeaderOverride(kippu.leader)
		end
		setJotai(current, "Machi")
		task.spawn(runTochaku, current)
	end
end

local function onPlayerRemoving(player: Player)
	kippuShurui[player.UserId] = nil
	local okuri = idoChu[player.UserId]
	if not okuri then
		return
	end
	idoChu[player.UserId] = nil
	for _, member in okuri.members do
		if idoChu[member.UserId] == okuri then
			return
		end
	end
	-- 全員が出た
	okuri.owari = true
end

local function registerDebugCommands()
	DebugCommand.register(
		"SetYoyakuIdo",
		"<on|off|kitei>",
		"出撃を予約サーバーへ送る経路の旗を上書きする（kitei で既定に戻す。既定は本番が Config.Ido.Yukou、Studio が YukouStudio）。上書きはこのサーバーの間だけ。Studio では移動のたびにサーバーが替わるので、帰還した後は打ち直す",
		function(value)
			if value == "on" then
				yukouOverride = true
			elseif value == "off" then
				yukouOverride = false
			elseif value == "kitei" then
				yukouOverride = nil
			else
				error(`on・off・kitei のどれかで指定する（{tostring(value)}）`, 0)
			end
			yukouOku()
			return `予約サーバーへ送る経路は {if yukou() then "有効" else "無効"}`
		end
	)
	DebugCommand.register(
		"SetIdoTome",
		"<on|off>",
		"移動の呼び出し（TeleportAsync）を止める。on の間の出撃と帰還は、接続の表示のまま残り、IdoKigen 秒で同じサーバーの中の動きへ落ちる（送ったまま残ったときの時間切れと、読み込み表示の確認用）。このサーバーの間だけ",
		function(value)
			if value ~= "on" and value ~= "off" then
				error(`on か off で指定する（{tostring(value)}）`, 0)
			end
			tome = value == "on"
			return `移動の呼び出しは {if tome then "止めている" else "止めていない"}`
		end
	)
	DebugCommand.register(
		"SetIdoSaki",
		"<PlaceId|kitei>",
		"出撃の送り先の PlaceId を上書きする（存在しない PlaceId で、移動の失敗から同じサーバーの中の出撃へ落ちるのを確かめる。kitei で今の Place に戻す）",
		function(value)
			if value == "kitei" then
				sakiOverride = nil
				return "出撃の送り先は今の Place"
			end
			sakiOverride = DebugCommand.toNumber(value, "PlaceId")
			return `出撃の送り先は PlaceId {sakiOverride}`
		end
	)
	DebugCommand.register(
		"SetKikanSaki",
		"<PlaceId|kitei>",
		"戦闘のサーバーからの帰還の送り先の PlaceId を上書きする（存在しない PlaceId で、帰還の失敗から同じサーバーのロビーへ落ちるのを確かめる。kitei で今の Place に戻す）",
		function(value)
			if value == "kitei" then
				kikanSakiOverride = nil
				return "帰還の送り先は今の Place"
			end
			kikanSakiOverride = DebugCommand.toNumber(value, "PlaceId")
			return `帰還の送り先は PlaceId {kikanSakiOverride}`
		end
	)
	DebugCommand.register(
		"SetSento",
		"<on|off>",
		"Studio のテストプレイの間、このサーバーを戦闘のサーバーとして扱うかを上書きする（移らずに、戦闘のサーバーのロビーに残った状態を作り、出撃前の画面の「公開ロビーへ戻る」を確かめる）。本番では何もしない",
		function(value)
			if value ~= "on" and value ~= "off" then
				error(`on か off で指定する（{tostring(value)}）`, 0)
			end
			if not SentoHantei.setKakunin(value == "on") then
				return "本番では戦闘のサーバーかを上書きしない"
			end
			return `戦闘のサーバーか {tostring(SentoHantei.isSento())}（Studio のテストプレイの間だけ）`
		end
	)
	DebugCommand.register(
		"SetIdoNise",
		"<Member|Stage|off>",
		"次に送る出撃の切符を確認用にする。Member は来ない人（UserId 1）を足す（着いたサーバーが TochakuKigen 秒待ってから、着いた人だけで出撃するのを確かめる）。Stage は存在しないステージにする（着いたサーバーが ErabiKigen 秒であきらめ、覆いが外れて出撃前の画面が出るのを確かめる）。off で選択のままに戻す",
		function(value)
			if value == "Member" or value == "Stage" then
				nise = value
			elseif value == "off" then
				nise = nil
			else
				error(`Member・Stage・off のどれかで指定する（{tostring(value)}）`, 0)
			end
			return `確認用の切符は {nise or "なし"}`
		end
	)
	DebugCommand.register(
		"DumpIdo",
		"",
		"サーバーを移る経路の状態を返す。sento は戦闘のサーバーか、yukou は経路の旗、keika はサーバーの経過秒、okutta は送った回数、otoshita は同じサーバーの中の動きへ落とした回数（riyu は最後の理由）、idoChu は送っている最中の人数、kippu は入ったときの切符の種類、tochaku は切符からの出撃の進み、hozon は最後に送る前に記録の書き込みを待った秒と結果（Kaketa は書けて送った、Shippai は保存に失敗した変更が残って送らなかった、Jikangire は書き終わらずに送らなかった）、tsuchi は最後にメンバーの Attribute（IdoJotai）に置いた知らせ（番号|種類|段階|理由|失敗の後にいる場所|やり直した回数|保存を待った秒）、tome は移動の呼び出しを止めているか、modoru は最後に帰還の試行が終わってからの秒/その直後なのでロビーからの帰還を受け付けない間か（Config の Ido 節の ModoruMachi 秒）/受け付けなかった回数（試行がまだ無ければ秒は -）、han は読み込み表示の版とプレースの版",
		function()
			local chu = 0
			for _ in idoChu do
				chu += 1
			end
			local kippu = {}
			for _, player in Players:GetPlayers() do
				table.insert(kippu, `{player.Name}:{kippuShurui[player.UserId] or "-"}`)
			end
			local current = tochaku
			return string.format(
				"sento=%s yukou=%s keika=%.1f okutta=%d otoshita=%d riyu=%s idoChu=%d kippu=%s tochaku=%s phase=%s hozon=%s tsuchi=%s tome=%s modoru=%s han=%d/%d",
				tostring(SentoHantei.isSento()),
				tostring(yukou()),
				workspace.DistributedGameTime,
				okutta,
				otoshita,
				otoshitaRiyu or "-",
				chu,
				table.concat(kippu, ","),
				if current
					then `{current.jotai}({current.kippu.stage},{string.format("%.1f", os.clock() - current.hajime)}s,kyohi={current.kyohi or "-"})`
					else "-",
				PartyService.getPhase(),
				if hozonMatta then string.format("%.1f/%s", hozonMatta, hozonKekka or "-") else "-",
				saigoTsuchi or "-",
				tostring(tome),
				string.format(
					"%s/%s/%d",
					if kikanOwatta then string.format("%.1f", os.clock() - kikanOwatta) else "-",
					tostring(IdoHyoji.modoruMachi(kikanOwatta, os.clock())),
					modoruKotowatta
				),
				IdoHyoji.HAN,
				game.PlaceVersion
			)
		end
	)
end

function IdoService.start()
	registerDebugCommands()
	yukouOku()
	StageService.setShutsugekiOkuri(okuruShutsugeki)
	StageService.setKikanOkuri(okuruKikan)
	StageService.setKumiOkuri(okuruKumi)
	TeleportService.TeleportInitFailed:Connect(onTeleportInitFailed)
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
end

return IdoService
