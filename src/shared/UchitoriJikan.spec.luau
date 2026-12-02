--!strict
-- 討ち取りの台詞の時刻表（#125 の PM判断 2026-11-05 22:59）。サーバーの JoninService.defeated → SenkyoSerifuService.onDefeated
-- （Gekiha を次の順番へ送る）→ GundanService.onDefeated（帳簿・倒れた本人の台詞・撃破の知らせ・UchitoriService.kakutei・
-- SenkyoSerifuService.uchitoriKakutei）→ 次の順番の Gekiha（SenkyoSerifu.pick・dasu）と同じ順で共有の判断を流し、クライアントの
-- SerifuController と同じ順番待ち（TaihiSerifu.ireru・tsugi。1本を IPPON 秒）で、各台詞の開始と終了の秒を出す。
-- 秒はシミュレーション上の秒で、サーバーが送った時刻にそのまま届くとする（実機ではサーバーからクライアントへの片道の分だけ遅れる）
-- この時刻表は台詞の順番待ちだけを流す（足元の帯の知らせは入れない）。帯を使う画面では、撃破の札「〜を撃破！」が先に
-- 帯を使い、本人の台詞はその間待つので、0.6 秒後に届く討ち取りが本人の最終離脱も追い越す（札 → 討ち取り → 本人。#213 の
-- PM判断 2026-12-01 17:30。ObiJun.spec）。ここでは、届いてすぐ出した本人の台詞は切らずに、待っている本人の台詞だけを
-- 討ち取りが追い越す

local Config = require("./Config")
local Gun = require("./Gun")
local Gundan = require("./Gundan")
local GundanNotice = require("./GundanNotice")
local SenkyoSerifu = require("./SenkyoSerifu")
local Serifu = require("./Serifu")
local TaihiSerifu = require("./TaihiSerifu")
local Uchitori = require("./Uchitori")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local MINE: Gun.Gun = "Mikatagun"
-- この時刻表は順番と捨て方を確かめる。1本を出す秒と一時退避の待ちの秒は、場の値に固定する（文の長さと待ちの数で変わる
-- 今の表示時間の式 Serifu.battleTime と、延ばした後に古い台詞が残らないことは Serifu.spec が確かめる。#184 の PM判断（1））
local IPPON = 4
local MACHI = 6
-- 決着の締め台詞（ID は場の中だけの名前。決着の計画は #126）
local SHIME = "KetchakuShime"

-- サーバーが送った台詞（送った時刻・話者・台詞 ID・戦闘中の台詞か）
type Okuri = { at: number, speaker: string, id: string, sento: boolean }
-- 右上の知らせ（専用の音も同じ時刻に鳴る）
type Shirase = { at: number, gundan: string, kind: GundanNotice.Kind }
-- クライアントの順番待ちの1本
type Gyo = { speaker: string, id: string, at: number }
-- 画面に出した1本（開始と終了の秒）
type Hyoji = { id: string, hajime: number, owari: number }

type Ba = {
	state: Gundan.State,
	yosu: { [string]: GundanNotice.Yosu },
	taihi: TaihiSerifu.State,
	uchitori: Uchitori.State<string>,
	entries: { SenkyoSerifu.Entry },
	played: { [string]: boolean },
	habuku: { [string]: boolean },
	-- 出撃メンバー（プレイヤー名）が使っているキャラクター
	characterOf: { [string]: string },
	okuri: { Okuri },
	shirase: { Shirase },
	kekka: { Uchitori.Kekka },
	gekihasu: { [string]: number },
	-- 決着（戦闘のフェーズを出た）時刻。この時刻からは戦闘中の台詞を送らず、クライアントは出している1本と順番待ちを捨てる
	ketchakuAt: number?,
	now: number,
}

-- いつも候補の先頭を選ぶ
local function first(_n: number): number
	return 1
end

-- 敵軍の上忍の初めての撃破で流れる行を持つ発火の表（#184 で伊賀1の表からは消えた。討ち取りと省く撃破の順番を確かめる見本）
local GEKIHA_NO_HYO: { SenkyoSerifu.Entry } = {
	{ id = "Iga1B15", kikkake = "Gekiha", gun = "Tekigun", speaker = "Hayate", hyojo = "Yorokobi" },
	{ id = "Iga1BJ1", kikkake = "Gekiha", gun = "Tekigun", by = "Jin", speaker = "Jin", hyojo = "Tsujo" },
}

-- 伊賀1の将の見本で、敵軍の上忍の軍団 Teki1（アウン）・Teki2（カルマ）と味方軍の Mikata1（試験の上忍3）を置いた場
-- （部隊 30・予備兵 60）。characterOf は出撃メンバーのキャラクター
local function newBa(characterOf: { [string]: string }): Ba
	local state = Gundan.new()
	for _, spec in
		{
			{ id = "Teki1", gun = "Tekigun", jonin = "Aun" },
			{ id = "Teki2", gun = "Tekigun", jonin = "Karma" },
			{ id = "Mikata1", gun = "Mikatagun", jonin = "ShikenJonin3" },
		} :: { { id: string, gun: Gun.Gun, jonin: string } }
	do
		assert(Gundan.add(state, {
			id = spec.id,
			gun = spec.gun,
			kind = "Jonin",
			jonin = spec.jonin,
			saihenMax = 30,
			heisu = { [spec.id] = 30 },
			butai = spec.id,
			yobihei = 60,
		}))
	end
	return {
		state = state,
		yosu = {},
		taihi = TaihiSerifu.new(),
		uchitori = Uchitori.new(),
		entries = GEKIHA_NO_HYO,
		played = {},
		habuku = {},
		characterOf = characterOf,
		okuri = {},
		shirase = {},
		kekka = {},
		gekihasu = {},
		ketchakuAt = nil,
		now = 0,
	}
end

-- 台詞を送る（SerifuService.play）
local function okuru(ba: Ba, at: number, speaker: string, id: string, sento: boolean?)
	table.insert(ba.okuri, { at = at, speaker = speaker, id = id, sento = sento ~= false })
end

-- 複製（GundanService.notifyChanges）。上忍の軍団の様子が移ったら、倒れた本人の台詞・知らせ・討ち取りの判断を流す
local function fukusei(ba: Ba)
	for _, gundan in Gundan.list(ba.state) do
		if gundan.kind ~= "Jonin" then
			continue
		end
		local ima = GundanNotice.yosuOf(gundan.jotai, gundan.reason)
		local mae = ba.yosu[gundan.id] or "Ikiteru"
		if ima == mae then
			continue
		end
		ba.yosu[gundan.id] = ima
		local joninId = gundan.jonin
		-- SenkyoSerifuService.yosuChanged
		if joninId then
			local line = TaihiSerifu.erabu(ba.taihi, joninId, mae, ima, first)
			if line then
				okuru(ba, ba.now, joninId, line.id)
			end
		end
		local kind = GundanNotice.kindFor(mae, ima, gundan.gun, MINE)
		if not kind then
			continue
		end
		table.insert(ba.shirase, { at = ba.now, gundan = gundan.id, kind = kind })
		if kind == "Uchitori" then
			-- UchitoriService.kakutei（台詞は SerifuDelay 秒後。待つ間に決着したら送らない）
			local by = Uchitori.kakutei(ba.uchitori, gundan.id)
			local kekka = Uchitori.serifuOf(ba.uchitori, ba.now, by ~= nil, by ~= nil and ba.characterOf[by] ~= nil)
			table.insert(ba.kekka, kekka)
			if kekka == "Dasu" and by then
				okuru(ba, ba.now + Config.Uchitori.SerifuDelay, ba.characterOf[by], "Uchitori")
			end
			-- SenkyoSerifuService.uchitoriKakutei
			if joninId and Uchitori.habuku(mae, ima, kekka) then
				ba.habuku[joninId] = true
			end
		end
	end
end

-- 時刻 at に、軍団 ids の上忍が同じ瞬間に倒れた（JoninService.defeated を順に。by は倒したプレイヤー、AI なら nil）。
-- 知らせごとに SenkyoSerifuService.onDefeated が Gekiha を次の順番へ送り、GundanService.onDefeated が帳簿を通す。
-- 次の順番で、送った順に Gekiha の台詞を選ぶ
local function gekiha(ba: Ba, at: number, ids: { string }, by: string?)
	ba.now = at
	local tsugi: { SenkyoSerifu.Henka } = {}
	for _, id in ids do
		local gundan = Gundan.get(ba.state, id) :: Gundan.Gundan
		local joninId = gundan.jonin :: string
		if by then
			ba.gekihasu[by] = (ba.gekihasu[by] or 0) + 1
		end
		table.insert(tsugi, {
			kikkake = "Gekiha",
			jonin = joninId,
			gun = gundan.gun,
			shuryo = false,
			by = if by then ba.characterOf[by] else nil,
		})
		local _, counted = Gundan.gekiha(ba.state, id, at)
		Uchitori.gekiha(ba.uchitori, id, by, counted)
		fukusei(ba)
	end
	local sortied = {}
	for _, character in ba.characterOf do
		sortied[character] = true
	end
	-- SenkyoSerifuService.handle（同じ上忍の印は1回の知らせで取る）
	for _, henka in tsugi do
		local joninId = henka.jonin :: string
		local habuku = ba.habuku[joninId] == true
		ba.habuku[joninId] = nil
		local picked = SenkyoSerifu.pick(ba.entries, henka, ba.played, sortied)
		for _, entry in SenkyoSerifu.dasu(picked, ba.played, habuku) do
			okuru(ba, at, entry.speaker, entry.id)
		end
	end
end

-- 予備兵を尽きさせる（戦闘の損耗）
local function yobiheiWoTsukusu(ba: Ba, at: number, id: string)
	ba.now = at
	Gundan.sonmoYobihei(ba.state, id, (Gundan.get(ba.state, id) :: Gundan.Gundan).yobihei)
	fukusei(ba)
end

-- 軍団の部隊（上忍が率いる部隊か、上忍が倒れた後の残った兵）を戦闘で失う
local function nokoriWoUshinau(ba: Ba, at: number, id: string)
	ba.now = at
	Gundan.removeButai(ba.state, id, "Haiso")
	fukusei(ba)
end

-- 予備兵も部隊も無い上忍にする（倒されたら戦場から直接退場する）
local function chokusetsu(ba: Ba, id: string)
	yobiheiWoTsukusu(ba, ba.now, id)
	nokoriWoUshinau(ba, ba.now, id)
	expect((Gundan.get(ba.state, id) :: Gundan.Gundan).jotai).toBe("Totsugeki")
end

-- クライアントの画面（SerifuController）。送った台詞が届いた順に ireru で入れ、1本を IPPON 秒出しては tsugi で次を出す。
-- 決着の時刻に出している1本と順番待ちを捨てる。shime は決着の締め台詞（決着の後に届く）
local function saisei(ba: Ba, shime: Okuri?): { Hyoji }
	local todoku: { { okuri: Okuri, index: number } } = {}
	for index, okuri in ba.okuri do
		local ketchakuAt = ba.ketchakuAt
		if not (okuri.sento and ketchakuAt and okuri.at >= ketchakuAt) then
			table.insert(todoku, { okuri = okuri, index = index })
		end
	end
	if shime then
		table.insert(todoku, { okuri = shime, index = #ba.okuri + 1 })
	end
	table.sort(todoku, function(a, b)
		if a.okuri.at ~= b.okuri.at then
			return a.okuri.at < b.okuri.at
		end
		return a.index < b.index
	end)
	local queue = Serifu.newBattleQueue() :: Serifu.BattleQueue<Gyo>
	local hyoji: { Hyoji } = {}
	local current: Hyoji? = nil
	-- 動いている処理の番号と、次の台詞を取り出す時刻
	local generation: number? = nil
	local tsugiAt: number? = nil
	local suteta = false
	local function tsugi(now: number)
		local line = TaihiSerifu.tsugi(queue, generation :: number, now, MACHI)
		if line then
			local hyoji1 = { id = line.id, hajime = now, owari = now + IPPON }
			table.insert(hyoji, hyoji1)
			current = hyoji1
			tsugiAt = hyoji1.owari
		else
			current = nil
			tsugiAt = nil
			generation = nil
		end
	end
	local index = 1
	while true do
		local kuru = todoku[index]
		local arrival = if kuru then kuru.okuri.at else math.huge
		local owari = tsugiAt or math.huge
		local ketchaku = if ba.ketchakuAt and not suteta then ba.ketchakuAt else math.huge
		if arrival == math.huge and owari == math.huge and ketchaku == math.huge then
			break
		end
		if ketchaku <= arrival and ketchaku <= owari then
			suteta = true
			Serifu.discard(queue)
			local shown = current
			if shown then
				shown.owari = ketchaku
			end
			current = nil
			tsugiAt = nil
			generation = nil
		elseif arrival <= owari then
			index += 1
			local okuri = kuru.okuri
			local started = TaihiSerifu.ireru(queue, { speaker = okuri.speaker, id = okuri.id, at = okuri.at })
			if started then
				generation = started
				tsugi(okuri.at)
			end
		else
			tsugi(owari)
		end
	end
	return hyoji
end

local function hyoOf(hyoji: { Hyoji }): { string }
	local result = {}
	for _, row in hyoji do
		table.insert(result, string.format("%s %.2f-%.2f", row.id, row.hajime, row.owari))
	end
	return result
end

local function shiraseOf(ba: Ba): { string }
	local result = {}
	for _, row in ba.shirase do
		table.insert(result, string.format("%s:%s %.2f", row.gundan, row.kind, row.at))
	end
	return result
end

-- 送った台詞 ID の数
local function okuttaKazu(ba: Ba, id: string): number
	local count = 0
	for _, okuri in ba.okuri do
		if okuri.id == id then
			count += 1
		end
	end
	return count
end

test(
	"場の前提: 1本 4 秒・討ち取りは知らせの 0.6 秒後・まとめは 4 秒・一時退避の待ちは 6 秒",
	function()
		-- 時刻表の期待の秒はこの値で書いている。値を変えたら期待も見直す
		expect(IPPON).toBe(4)
		expect(Config.Uchitori.SerifuDelay).toBe(0.6)
		expect(Config.Uchitori.SerifuMatome).toBe(5.5)
		expect(MACHI).toBe(6)
	end
)

test(
	"直接の最終撃破＋初回の撃破: 最終離脱 → 討ち取りの2本で、討ち取りは確定から 4 秒で始まり 8 秒で終わる",
	function()
		local ba = newBa({ yhei = "Jin" })
		chokusetsu(ba, "Teki1")
		gekiha(ba, 0, { "Teki1" }, "yhei")
		expect(hyoOf(saisei(ba))).toEqual({ "Iga1B12 0.00-4.00", "Uchitori 4.00-8.00" })
		-- 撃破の知らせと専用の音は確定の時刻のまま。報酬・撃破数は1回
		expect(shiraseOf(ba)).toEqual({ "Teki1:Uchitori 0.00" })
		expect(ba.kekka).toEqual({ "Dasu" })
		expect(ba.gekihasu).toEqual({ yhei = 1 })
		-- B15 と差し込みは送らず、出したことになる
		expect(okuttaKazu(ba, "Iga1B15")).toBe(0)
		expect(okuttaKazu(ba, "Iga1BJ1")).toBe(0)
		expect(ba.played.Iga1B15).toBe(true)
		expect(ba.played.Iga1BJ1).toBe(true)
		expect(ba.habuku).toEqual({})
		-- 省いた初回の称賛は後で出さない（次の上忍を一時退避で倒しても、倒れた本人の台詞だけ）
		gekiha(ba, 20, { "Teki2" }, "yhei")
		expect(hyoOf(saisei(ba))).toEqual({
			"Iga1B12 0.00-4.00",
			"Uchitori 4.00-8.00",
			"TaihiKarma1 20.00-24.00",
		})
		expect(okuttaKazu(ba, "Iga1B15")).toBe(0)
		expect(okuttaKazu(ba, "Iga1BJ1")).toBe(0)
		expect(shiraseOf(ba)).toEqual({ "Teki1:Uchitori 0.00", "Teki2:Taihi 20.00" })
		expect(ba.gekihasu).toEqual({ yhei = 2 })
	end
)

test(
	"一時退避の初回の撃破は B15 と差し込みを残し、遅れた最終撃破は最終離脱 → 討ち取りの2本で、討ち取りは確定から 4 秒",
	function()
		local ba = newBa({ yhei = "Jin" })
		gekiha(ba, 0, { "Teki1" }, "yhei")
		expect(hyoOf(saisei(ba))).toEqual({
			"TaihiAun1 0.00-4.00",
			"Iga1B15 4.00-8.00",
			"Iga1BJ1 8.00-12.00",
		})
		-- 待つ間に予備兵が尽き、残った兵を失って遅れて退場する
		yobiheiWoTsukusu(ba, 20, "Teki1")
		nokoriWoUshinau(ba, 30, "Teki1")
		expect((Gundan.get(ba.state, "Teki1") :: Gundan.Gundan).jotai).toBe("Taijo")
		expect(hyoOf(saisei(ba))).toEqual({
			"TaihiAun1 0.00-4.00",
			"Iga1B15 4.00-8.00",
			"Iga1BJ1 8.00-12.00",
			"Iga1B12 30.00-34.00",
			"Uchitori 34.00-38.00",
		})
		expect(shiraseOf(ba)).toEqual({ "Teki1:Taihi 0.00", "Teki1:Fuka 20.00", "Teki1:Uchitori 30.00" })
		expect(ba.kekka).toEqual({ "Dasu" })
		expect(okuttaKazu(ba, "Iga1B15")).toBe(1)
		expect(okuttaKazu(ba, "Iga1BJ1")).toBe(1)
		expect(ba.gekihasu).toEqual({ yhei = 1 })
	end
)

test(
	"一般の台詞の再生中: 出している1本は切らず、討ち取り → 最終離脱が待っている古い一般の台詞より前に出る",
	function()
		local ba = newBa({ yhei = "Jin" })
		chokusetsu(ba, "Teki1")
		-- 接近の台詞を出している間に、残り時間の台詞が待っている
		okuru(ba, 0, "Hayate", "Iga1B20")
		okuru(ba, 0.5, "Hayate", "Iga1B22")
		gekiha(ba, 1, { "Teki1" }, "yhei")
		-- 確定（1 秒）から、討ち取りは 3 秒後、本人の最終離脱は 7 秒後に始まり 11 秒後に終わる（#213 の PM判断 2026-12-01
		-- 17:30 の順。前は最終離脱 → 討ち取り）。待っていた台詞は捨てずに後ろへ
		expect(hyoOf(saisei(ba))).toEqual({
			"Iga1B20 0.00-4.00",
			"Uchitori 4.00-8.00",
			"Iga1B12 8.00-12.00",
			"Iga1B22 12.00-16.00",
		})
		expect(shiraseOf(ba)).toEqual({ "Teki1:Uchitori 1.00" })
	end
)

test(
	"順番待ちがいっぱいの一般の台詞の後ろでも、最終離脱と討ち取りは出している1本の次に出る",
	function()
		local ba = newBa({ yhei = "Jin" })
		chokusetsu(ba, "Teki1")
		okuru(ba, 0, "Hayate", "Iga1B20")
		okuru(ba, 0.1, "Hayate", "Iga1B22")
		okuru(ba, 0.2, "Hayate", "Iga1B23")
		okuru(ba, 0.3, "Hayate", "Iga1B24")
		gekiha(ba, 1, { "Teki1" }, "yhei")
		local hyo = hyoOf(saisei(ba))
		expect(hyo[1]).toBe("Iga1B20 0.00-4.00")
		expect(hyo[2]).toBe("Uchitori 4.00-8.00")
		expect(hyo[3]).toBe("Iga1B12 8.00-12.00")
	end
)

test(
	"2将の同時の直接の最終撃破: 討ち取りは1本（まとめ）で、待っている2人目の最終離脱の前に出る。B15 と差し込みは出さず、知らせは2つ",
	function()
		local ba = newBa({ yhei = "Jin" })
		chokusetsu(ba, "Teki1")
		chokusetsu(ba, "Teki2")
		gekiha(ba, 0, { "Teki1", "Teki2" }, "yhei")
		-- 1 人目の最終離脱は届いてすぐ出ている（切らない）。討ち取りは、待っている 2 人目の最終離脱を追い越す
		expect(hyoOf(saisei(ba))).toEqual({
			"Iga1B12 0.00-4.00",
			"Uchitori 4.00-8.00",
			"Iga1B13 8.00-12.00",
		})
		expect(shiraseOf(ba)).toEqual({ "Teki1:Uchitori 0.00", "Teki2:Uchitori 0.00" })
		expect(ba.kekka).toEqual({ "Dasu", "Matome" })
		expect(okuttaKazu(ba, "Uchitori")).toBe(1)
		expect(okuttaKazu(ba, "Iga1B15")).toBe(0)
		expect(okuttaKazu(ba, "Iga1BJ1")).toBe(0)
		expect(ba.habuku).toEqual({})
		expect(ba.gekihasu).toEqual({ yhei = 2 })
	end
)

test(
	"一時退避と直接の最終撃破が同時: 討ち取り → 最終離脱が、退避の側の B15・差し込みより前に出る",
	function()
		local ba = newBa({ yhei = "Jin" })
		chokusetsu(ba, "Teki2")
		gekiha(ba, 0, { "Teki1", "Teki2" }, "yhei")
		-- 一時退避の B15 と差し込みは残る（Teki1 の知らせの Gekiha）
		expect(hyoOf(saisei(ba))).toEqual({
			"TaihiAun1 0.00-4.00",
			"Uchitori 4.00-8.00",
			"Iga1B13 8.00-12.00",
			"Iga1B15 12.00-16.00",
			"Iga1BJ1 16.00-20.00",
		})
		expect(shiraseOf(ba)).toEqual({ "Teki1:Taihi 0.00", "Teki2:Uchitori 0.00" })
		expect(okuttaKazu(ba, "Iga1B15")).toBe(1)
	end
)

test(
	"AI の直接の最終撃破: 名乗りは出さず、最終離脱 → B15 の2本（討ち取りの台詞が無いので B15 は省かない）",
	function()
		local ba = newBa({ yhei = "Jin" })
		chokusetsu(ba, "Teki1")
		gekiha(ba, 0, { "Teki1" }, nil)
		expect(hyoOf(saisei(ba))).toEqual({ "Iga1B12 0.00-4.00", "Iga1B15 4.00-8.00" })
		expect(shiraseOf(ba)).toEqual({ "Teki1:Uchitori 0.00" })
		expect(ba.kekka).toEqual({ "Kizokunashi" })
		expect(okuttaKazu(ba, "Uchitori")).toBe(0)
		expect(okuttaKazu(ba, "Iga1BJ1")).toBe(0)
		expect(ba.gekihasu).toEqual({})
	end
)

test(
	"首領の決着の直前の最終撃破: 決着で戦闘の台詞を捨て、締め台詞だけを出す（討ち取りは後から出さない）",
	function()
		local ba = newBa({ yhei = "Jin" })
		chokusetsu(ba, "Teki1")
		gekiha(ba, 0, { "Teki1" }, "yhei")
		-- 討ち取りの台詞が届いた後に決着した。締め台詞は決着から Ketchaku 節の SerifuDelay 秒後に届く
		ba.ketchakuAt = 2
		local shime = { at = 2 + Config.Ketchaku.SerifuDelay, speaker = "Atoza", id = SHIME, sento = false }
		local shimeHyo = string.format("%s %.2f-%.2f", SHIME, shime.at, shime.at + IPPON)
		expect(hyoOf(saisei(ba, shime))).toEqual({ "Iga1B12 0.00-2.00", shimeHyo })
		-- 討ち取りの台詞を送る前に決着した（UchitoriService は戦闘のフェーズを出たら送らない）
		ba.ketchakuAt = 0.3
		shime.at = 0.3 + Config.Ketchaku.SerifuDelay
		shimeHyo = string.format("%s %.2f-%.2f", SHIME, shime.at, shime.at + IPPON)
		expect(hyoOf(saisei(ba, shime))).toEqual({ "Iga1B12 0.00-0.30", shimeHyo })
		expect(shiraseOf(ba)).toEqual({ "Teki1:Uchitori 0.00" })
	end
)

test(
	"同時の3人の一時退避: 3人目の退避が順番待ちで外れても、軍団の知らせは3つとも確定の時刻に出る",
	function()
		local ba = newBa({ yhei = "Jin" })
		gekiha(ba, 0, { "Teki1", "Teki2", "Mikata1" }, "yhei")
		expect(shiraseOf(ba)).toEqual({ "Teki1:Taihi 0.00", "Teki2:Taihi 0.00", "Mikata1:Taihi 0.00" })
		local hyo = hyoOf(saisei(ba))
		expect(hyo[1]).toBe("TaihiAun1 0.00-4.00")
		-- どの台詞も 6 秒（MachiMax）より長く待った一時退避ではない
		for _, row in saisei(ba) do
			if TaihiSerifu.isTaihi(row.id) then
				expect(row.hajime <= Config.TaihiSerifu.MachiMax).toBe(true)
			end
		end
	end
)
