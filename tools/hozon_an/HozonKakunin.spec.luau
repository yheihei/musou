--!strict
-- 案 HozonKakunin（未採用）の隔離モック（#150 の PM判断 2026-11-06 11:45、13:45）。本物の DataStore にも PlayerStore にも触らない。
-- PlayerStoreGenkai.spec.luau と同じ履歴（応答失敗→別の入室 7・8・9 件→やり直し、旧版の書き込み、閉じる）を、
-- 今の HozonRireki と並べて流す。入室の側（PlayerStore の代わり）は下の kaku の数行だけで、1 回の書き込みを
-- ok（書けた）・mae（変換の関数が呼ばれずに失敗）・chuu（関数は呼ばれたが書けずに失敗）・ato（書けた後に応答が失敗）で起こす。
-- 本体の鍵・保留の鍵・解決の道具の各段を同じ 4 つで止め、サーバーが閉じるのは入室の覚え（se）を捨てて表す。
-- 本体の鍵の版は公式資料のとおりに残す（各 UTC 時の最後の値だけが版になり、上書きされてから 30 日で消え、最新は消えない）。
-- 時刻は world.ima（秒）で、進めるテストだけが動かす。1 鍵の値が 4,194,304 文字を超える書込は、変換の関数の後で失敗する

local Config = require("../../src/shared/Config")
local HozonKakunin = require("./HozonKakunin")
local HozonRireki = require("../../src/shared/HozonRireki")
local Tokugi = require("../../src/shared/Tokugi")
local serde = require("@lune/serde")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local SPEC = { new = Tokugi.new, normalize = Tokugi.normalize, apply = Tokugi.apply }
local KENSU = Config.PlayerStore.RirekiKensu
local YONHON = { character = "Jin", makimono = 4 }
local IPPON = { character = "Jin", makimono = 1 }
-- 保留の鍵の上限（案の値）、保留を登録した時刻（秒）、1 日の秒数
local JOUGEN: HozonKakunin.Jougen = { kensu = 16, henko = 2000, zentai = 100 }
local TOKI = 1000
local NICHI = 24 * 60 * 60
local JI = 60 * 60
-- 1 鍵の値の上限の文字数（公式。JSON にした長さ）
local MOJI = 4194304

type Mode = "ok" | "mae" | "chuu" | "ato"

local FUSEI: { Mode } = { "mae", "chuu", "ato" }

local function utsushi(value: any): any
	if type(value) ~= "table" then
		return value
	end
	local copy = {}
	for key, item in value do
		copy[key] = utsushi(item)
	end
	return copy
end

-- 本体の鍵へ書く。同じ UTC 時の 2 度目からは最新の版を上書きし、時が変われば前の版を残して（上書きの時刻を付けて）新しい版を作る
local function kakikomu(world: any, value: any)
	local ji = world.ima // JI
	local han = world.han
	local saishin = han[#han]
	if saishin and saishin.ji == ji then
		saishin.value = utsushi(value)
	else
		if saishin then
			saishin.uwagaki = world.ima
		end
		table.insert(han, { version = `v{#han + 1}`, ji = ji, value = utsushi(value) })
	end
	world.saved = value
end

-- ListVersionsAsync で見える本体の版（上書きされてから HOJI 秒たった版は消えている。最新は消えない）
local function hanNoIchiran(world: any): { HozonKakunin.Han }
	local list: { HozonKakunin.Han } = {}
	for _, item in world.han do
		if item.uwagaki == nil or world.ima - item.uwagaki < HozonKakunin.HOJI then
			table.insert(list, { version = item.version, value = item.value })
		end
	end
	return list
end

-- 1 人の鍵の本体（saved）と保留の鍵（horyu）、本体の版（han）、時刻（ima）
local function newWorld(saved: any)
	local world = { saved = nil :: any, horyu = nil :: any, han = {}, ima = 0 }
	if saved ~= nil then
		kakikomu(world, saved)
	end
	return world
end

-- 鍵 key への UpdateAsync を 1 回。mode で失敗を起こす。返り値は変換の関数の 2 つ目の返り値（結果）と、関数が見た値（mae なら nil）、
-- 起きた失敗（上限の文字数を超える値は、関数の後で書けずに失敗する＝chuu）
local function koshin(world: any, key: string, mode: Mode, transform: (unknown) -> (any, any)): (any, any, Mode)
	if mode == "mae" then
		return nil, nil, mode
	end
	local raw = world[key]
	local value, kekka = transform(raw)
	local m = mode
	if value ~= nil and m ~= "chuu" and #serde.encode("json", value) > MOJI then
		m = "chuu"
	end
	if value ~= nil and m ~= "chuu" then
		if key == "saved" then
			kakikomu(world, value)
		else
			world[key] = value
		end
	end
	return kekka, raw, m
end

local function oboeta(makimono: number): any
	return { version = Tokugi.VERSION, characters = { Jin = { makimono = makimono, tokugi = { "Goriki1" } } } }
end

local function maki(data: any): number
	return Tokugi.recordOf(Tokugi.normalize(data) :: Tokugi.Data, "Jin").makimono
end

-- 保留の鍵に、解決していない保留があるか
local function youkakunin(world: any): boolean
	local ichiran = HozonKakunin.ichiran(world.horyu, TOKI, math.huge)
	return ichiran.mikaiketsu + ichiran.kettei > 0
end

-- 入室。読み込みで見た系列と記録を覚える。joutai は本人に見せる様子
-- hozonzumi 保存済み / mihozon 未保存（書けていないと確か） / kakuninchuu 確認中（書けたか分からない） / youkakunin 要確認（止めた）
local function nyushitsu(world: any, id: string): any
	return {
		id = id,
		from = 0,
		upto = 0,
		pending = {},
		mita = HozonKakunin.readJun(world.saved),
		mitaBase = SPEC.normalize(world.saved),
		-- 最後の不確かな書込の変換の関数で見た系列と、最初の不確かな書込の時刻（照合の手がかり）
		saigo = nil :: HozonKakunin.Jun?,
		hajime = nil :: number?,
		horyuJoutai = "nashi",
		horyuKekka = nil,
		horyu = {},
		jougen = JOUGEN,
		joutai = if youkakunin(world) then "youkakunin" else "hozonzumi",
	}
end

-- 溜めた変更を 1 回書く（PlayerStore の save の代わり）。mode は本体の書き込み、horyuMode は保留の鍵への登録、
-- kousinMode は登録の後の本体の件数更新（省くと mode）の結果
local function kaku(world: any, se: any, mode: Mode?, horyuMode: Mode?, kousinMode: Mode?): HozonKakunin.Hantei?
	local m = mode or "ok"
	if #se.pending == 0 then
		return nil
	end
	if m == "mae" then
		-- 書いていないと確か。不確かな分は増やさない
		se.joutai = if se.upto > se.from or se.horyuJoutai ~= "nashi" then "kakuninchuu" else "mihozon"
		return nil
	end
	local k: HozonKakunin.Kakunin = {
		id = se.id,
		from = se.from,
		upto = se.upto,
		mita = se.mita,
		mitaBase = se.mitaBase,
		horyu = se.horyuJoutai,
	}
	local written, hantei, katazuke = HozonKakunin.kaku(SPEC, world.saved, k, se.pending, KENSU)
	if written == nil then
		-- 判じられない。当てずに、先に保留の鍵へ書く（旧版はこの鍵を知らないので消さない）
		local item = HozonKakunin.horyuWoTsukuru(
			se.id,
			se.from,
			se.upto,
			hantei.riyu,
			table.move(se.pending, 1, se.upto - se.from, 1, {}),
			TOKI,
			{ mita = se.mita, saigo = se.saigo, hajime = se.hajime }
		)
		local kekka, _, okita = koshin(world, "horyu", horyuMode or "ok", function(raw)
			return HozonKakunin.horyuNi(raw, item, se.jougen)
		end)
		se.joutai = "kakuninchuu"
		se.horyuKekka = kekka
		if kekka == "zumi" or (kekka == "tsuika" and okita == "ok") then
			-- 鍵にあると確か（保留は消さないので、関数の中で見えたら残っている）
			se.horyuJoutai = "zumi"
			return kaku(world, se, kousinMode or m)
		end
		if kekka == "tsuika" then
			-- 関数は呼ばれたが書けたか分からない。同じ hid でやり直す
			se.horyuJoutai = "shikou"
		end
		-- mae（呼ばれない）と ippai（上限で書かない）は、書いていないと確か
		return hantei
	end
	if m ~= "chuu" then
		kakikomu(world, written)
	end
	if m ~= "ok" then
		-- 変換の関数は呼ばれたが、書けたか分からない。確かだった入室は、関数で見た値を次の判じの元にする
		if se.upto <= se.from then
			se.mita, se.mitaBase = hantei.mitaNow, hantei.baseNow
			se.hajime = world.ima
		end
		if se.horyuJoutai == "nashi" then
			-- 変更を当てたかもしれない試み（保留の後の件数更新は当てないので除く）
			se.saigo = hantei.mitaNow
		end
		se.upto = math.max(se.upto, se.from + katazuke)
		se.joutai = "kakuninchuu"
		return hantei
	end
	local held = if se.horyuJoutai == "zumi" then se.upto - se.from else 0
	for index = 1, held do
		table.insert(se.horyu, se.pending[index])
	end
	se.from += katazuke
	se.upto = se.from
	se.pending = table.move(se.pending, katazuke + 1, #se.pending, 1, {})
	se.mita, se.mitaBase = HozonKakunin.readJun(written), SPEC.normalize(written)
	se.saigo, se.hajime = nil, nil
	se.horyuJoutai = "nashi"
	se.joutai = if #se.pending > 0 then "mihozon" elseif #se.horyu > 0 then "youkakunin" else "hozonzumi"
	return hantei
end

local function ukeru(se: any, change: any)
	table.insert(se.pending, change)
end

-- 同じ鍵へ別の入室（ほかのサーバー）が count 件、巻物を 1 本ずつ足して書いて抜ける（案の版）
local function hokaNoNyushitsu(world: any, count: number, prefix: string?)
	for index = 1, count do
		local other = nyushitsu(world, `{prefix or "B"}{index}`)
		ukeru(other, IPPON)
		kaku(world, other)
	end
end

-- jun を知らない前の版（5e6a686 より前）が書く
local function maeNoHanGaKaku(world: any, change: any)
	kakikomu(world, Tokugi.apply(Tokugi.normalize(world.saved) or Tokugi.new(), change))
end

-- 今の main の版（rireki だけ）の別の入室が書く。jun と各入室の s を消す
local function imaNoHanGaKaku(world: any, id: string, change: any)
	kakikomu(world, HozonRireki.applyOnce(SPEC, world.saved, id, 0, { change }, KENSU))
end

-- A が巻物 4 本を受け、mode で失敗した世界（巻物 5 本、系列のある記録から始める）
local function fuseiKaraHajimeru(mode: Mode)
	local world = newWorld(nil)
	local first = nyushitsu(world, "Z")
	ukeru(first, { character = "Jin", makimono = 5 })
	kaku(world, first)
	local a = nyushitsu(world, "A")
	ukeru(a, YONHON)
	kaku(world, a, mode)
	return world, a
end

-- その後に別の入室が 9 件書き、A の 4 本が判じられなくなった世界。chuu なら本当は書けていない（本体 14）、ato なら書けている（18）
local function fumeiNoSekai(mode: Mode)
	local world, a = fuseiKaraHajimeru(mode)
	hokaNoNyushitsu(world, 9)
	return world, a
end

local HID = HozonKakunin.hidOf("A", 0)
local KONKYO = "版の履歴に A の書き込みが無い"

local function sagasu(world: any, hid: string): any
	for _, item in HozonKakunin.readHoryu(world.horyu) do
		if item.hid == hid then
			return item
		end
	end
	error(`保留 {hid} が無い`)
end

-- 運営の解決の道具（案。管理の権限は作っていない）。各段は 1 回の UpdateAsync で、mode で失敗を起こす
local function kimeru(world: any, hid: string, kind: "ateru" | "atenai", konkyo: string, mode: Mode?): any
	return (
		koshin(world, "horyu", mode or "ok", function(raw)
			return HozonKakunin.kettei(raw, hid, { kind = kind, konkyo = konkyo, dare = "unei", toki = TOKI + NICHI })
		end)
	)
end

-- 着手。直前に本体を読み、系列が無ければ先に印を書く
local function chakushu(world: any, hid: string, mode: Mode?): any
	if HozonKakunin.readJun(world.saved) == nil then
		koshin(world, "saved", "ok", function(raw)
			return HozonKakunin.shirushi(SPEC, raw, `m:{hid}`, KENSU), nil
		end)
	end
	local mita = HozonKakunin.readJun(world.saved)
	return (koshin(world, "horyu", mode or "ok", function(raw)
		return HozonKakunin.chakushu(raw, hid, mita)
	end))
end

-- 付与。返り値は結果と、付与が入ったと分かる本体の値（完了の根拠。分からなければ nil）
local function ataeru(world: any, hid: string, mode: Mode?): (any, any)
	local m = mode or "ok"
	local item = sagasu(world, hid)
	local written: any = nil
	local kekka, mitaAtai = koshin(world, "saved", m, function(raw)
		local value, result = HozonKakunin.fuyo(SPEC, raw, item, KENSU)
		written = value
		return value, result
	end)
	if kekka == "zumi" then
		-- 関数の中で、もう入っているのが見えた
		return kekka, mitaAtai
	end
	return kekka, if kekka == "ateta" and m == "ok" then written else nil
end

local function oeru(world: any, hid: string, hontai: any, mode: Mode?): any
	return (
		koshin(world, "horyu", mode or "ok", function(raw)
			return HozonKakunin.kanryo(raw, hid, hontai, "unei", TOKI + NICHI)
		end)
	)
end

-- 決定の後の段を、始めから終わりまで 1 回流す（どこで止まっても、前の実行の覚えを使わずにもう一度流せばよい）
local function tooshi(world: any, hid: string): any
	if sagasu(world, hid).joutai == "kaiketsu" then
		return "kaiketsu"
	end
	chakushu(world, hid)
	local kekka, hontai = ataeru(world, hid)
	if kekka == "ateta" or kekka == "zumi" then
		oeru(world, hid, hontai)
	end
	return kekka
end

-- 運営の照合（案）。見えている本体の版で照合し、書けていた・書けていないの証拠があるときだけ決定を書く。
-- 返り値は決定の結果（案が無ければ書かずに nil）と照合の結果
local function shogoSuru(world: any, hid: string): (any, HozonKakunin.Shogo)
	local shogo = HozonKakunin.shogo(sagasu(world, hid), hanNoIchiran(world))
	local kind, konkyo = HozonKakunin.kimeNoAn(shogo)
	if kind == nil or konkyo == nil then
		return nil, shogo
	end
	return kimeru(world, hid, kind, konkyo), shogo
end

-- 解決済み（当てない）の保留を count 件。henko は各件の変更
local function kaiketsuZumi(count: number, henko: { any }): { any }
	local list = {}
	for index = 1, count do
		local item = HozonKakunin.horyuWoTsukuru(`X{index}`, 0, #henko, "ochi", henko, 0)
		item.joutai = "kaiketsu"
		item.kettei = { kind = "atenai", konkyo = KONKYO, dare = "unei", toki = 0, kid = `k:X{index}:0` }
		item.kekka = { kind = "atenai", dare = "unei", toki = 0 }
		table.insert(list, item)
	end
	return list
end

test(
	"未実行: 変換の関数が呼ばれずに失敗した分は確かに書けておらず、やり直しで 1 回だけ入る",
	function()
		local world, a = fuseiKaraHajimeru("mae")
		expect(a.joutai).toBe("mihozon")
		expect(a.upto).toBe(0)
		expect(maki(world.saved)).toBe(5)
		local hantei = kaku(world, a) :: HozonKakunin.Hantei
		expect(hantei.riyu).toBe("kakujitsu")
		expect(maki(world.saved)).toBe(9)
		expect(a.joutai).toBe("hozonzumi")
	end
)

test(
	"呼ばれたが書けていない: 関数が呼ばれたことを成功にせず確認中にし、やり直しで確かめて 1 回だけ入る",
	function()
		local world, a = fuseiKaraHajimeru("chuu")
		expect(a.joutai).toBe("kakuninchuu")
		expect(maki(world.saved)).toBe(5)
		local hantei = kaku(world, a) :: HozonKakunin.Hantei
		expect(hantei.kind).toBe("Kakutei")
		expect(hantei.riyu).toBe("ochinashi")
		expect(maki(world.saved)).toBe(9)
		expect(a.joutai).toBe("hozonzumi")
	end
)

test(
	"書込成功後の応答失敗: やり直しで履歴から当て済みと分かり、二重にしない",
	function()
		local world, a = fuseiKaraHajimeru("ato")
		expect(a.joutai).toBe("kakuninchuu")
		local hantei = kaku(world, a) :: HozonKakunin.Hantei
		expect(hantei.riyu).toBe("rireki")
		expect(maki(world.saved)).toBe(9)
		expect(a.joutai).toBe("hozonzumi")
		expect(world.horyu).toBe(nil)
	end
)

test(
	"応答失敗→別の入室 RirekiKensu − 1 件→やり直し: 履歴で分かり 1 回だけ（今の版と同じ）",
	function()
		local world, a = fuseiKaraHajimeru("ato")
		hokaNoNyushitsu(world, KENSU - 1)
		local hantei = kaku(world, a) :: HozonKakunin.Hantei
		expect(hantei.riyu).toBe("rireki")
		expect(maki(world.saved)).toBe(5 + 4 + KENSU - 1)
	end
)

for _, count in { KENSU, 9 } do
	test(
		`応答失敗→別の入室 {count} 件→やり直し: 今の版は二重、案は当てずに要確認で残す`,
		function()
			-- 今の版。A の 4 本が履歴から落ち、もう一度入る
			local now = newWorld(oboeta(5))
			imaNoHanGaKaku(now, "A", YONHON)
			for index = 1, count do
				imaNoHanGaKaku(now, `B{index}`, IPPON)
			end
			expect(HozonRireki.appliedOf(now.saved, "A")).toBe(0)
			now.saved = HozonRireki.applyOnce(SPEC, now.saved, "A", 0, { YONHON }, KENSU)
			expect(maki(now.saved)).toBe(5 + 4 + count + 4)

			local world, a = fuseiKaraHajimeru("ato")
			hokaNoNyushitsu(world, count)
			ukeru(a, IPPON)
			local hantei = kaku(world, a) :: HozonKakunin.Hantei
			expect(hantei.kind).toBe("Fumei")
			expect(hantei.riyu).toBe("ochi")
			-- 保留の後の 1 本（確かな分）は、続く書き込みで落とさず入る
			expect(a.joutai).toBe("mihozon")
			kaku(world, a)
			expect(maki(world.saved)).toBe(5 + 4 + count + 1)
			expect(a.joutai).toBe("youkakunin")
			expect(#a.horyu).toBe(1)
			expect(#world.horyu).toBe(1)
			expect(world.horyu[1].riyu).toBe("ochi")
			expect(world.horyu[1].henko).toEqual({ YONHON })
		end
	)
end

test(
	"呼ばれたが書けていない→別の入室 9 件: 書けていないかもしれないが判じられず、要確認で残す（落とさない）",
	function()
		local world, a = fumeiNoSekai("chuu")
		local hantei = kaku(world, a) :: HozonKakunin.Hantei
		expect(hantei.riyu).toBe("ochi")
		-- 本体には入っていない。保留の鍵に 4 本が残る
		expect(maki(world.saved)).toBe(5 + 9)
		expect(world.horyu[1].henko).toEqual({ YONHON })
		expect(a.joutai).toBe("youkakunin")
	end
)

test(
	"応答失敗→旧版の書き込み: 系列が消えたと分かり、二重にせず要確認で残す（今の版は二重）",
	function()
		local world, a = fuseiKaraHajimeru("ato")
		maeNoHanGaKaku(world, IPPON)
		expect(HozonKakunin.readJun(world.saved)).toBe(nil)
		local hantei = kaku(world, a) :: HozonKakunin.Hantei
		expect(hantei.riyu).toBe("kyuhan")
		expect(maki(world.saved)).toBe(10)
		expect(a.joutai).toBe("youkakunin")
	end
)

test(
	"応答失敗→今の main の版の書き込み: jun は消えるが rireki の A は残り、履歴で分かって 1 回だけ",
	function()
		local world, a = fuseiKaraHajimeru("ato")
		imaNoHanGaKaku(world, "M", IPPON)
		expect(HozonKakunin.readJun(world.saved)).toBe(nil)
		local hantei = kaku(world, a) :: HozonKakunin.Hantei
		expect(hantei.riyu).toBe("rireki")
		expect(maki(world.saved)).toBe(10)
	end
)

test(
	"応答失敗→今の main の版が 8 件書く: A が履歴から落ち、jun も無いので要確認で残す",
	function()
		local world, a = fuseiKaraHajimeru("ato")
		for index = 1, KENSU do
			imaNoHanGaKaku(world, `M{index}`, IPPON)
		end
		local hantei = kaku(world, a) :: HozonKakunin.Hantei
		expect(hantei.riyu).toBe("kyuhan")
		expect(maki(world.saved)).toBe(5 + 4 + KENSU)
	end
)

test(
	"今までの記録（jun なし）の最初の書き込みが不確か: 誰も書いていなければ確かめられ、間に書かれたら要確認",
	function()
		-- 書けていた
		local world = newWorld(oboeta(5))
		local a = nyushitsu(world, "A")
		ukeru(a, YONHON)
		kaku(world, a, "ato")
		expect((kaku(world, a) :: HozonKakunin.Hantei).riyu).toBe("rireki")
		expect(maki(world.saved)).toBe(9)
		-- 書けていなかった
		world = newWorld(oboeta(5))
		a = nyushitsu(world, "A")
		ukeru(a, YONHON)
		kaku(world, a, "chuu")
		expect((kaku(world, a) :: HozonKakunin.Hantei).riyu).toBe("kawaranai")
		expect(maki(world.saved)).toBe(9)
		-- 書けていなかったが、間に旧版が書いた
		world = newWorld(oboeta(5))
		a = nyushitsu(world, "A")
		ukeru(a, YONHON)
		kaku(world, a, "chuu")
		maeNoHanGaKaku(world, IPPON)
		expect((kaku(world, a) :: HozonKakunin.Hantei).riyu).toBe("kyuhan")
		expect(maki(world.saved)).toBe(6)
	end
)

test(
	"要確認はやり直しを止め、旧版が本体を書いても保留の鍵に残り、次の入室でも本人に見える",
	function()
		local world, a = fumeiNoSekai("ato")
		kaku(world, a)
		-- やり直しても重ねない（溜めた変更が無いので書かない）
		expect(kaku(world, a)).toBe(nil)
		expect(#world.horyu).toBe(1)
		maeNoHanGaKaku(world, IPPON)
		expect(#world.horyu).toBe(1)
		-- 次の入室は保留の鍵を読んで「要確認 1 件」を出す（寿命で捨てない）
		local tsugi = nyushitsu(world, "A2")
		expect(tsugi.joutai).toBe("youkakunin")
	end
)

test(
	"保留の後の本体の書き込みが応答失敗でも、保留を重ねず、後の変更は別に 1 回だけ入る",
	function()
		local world, a = fumeiNoSekai("ato")
		ukeru(a, IPPON)
		kaku(world, a, "ato")
		expect(#world.horyu).toBe(1)
		kaku(world, a)
		kaku(world, a)
		expect(#world.horyu).toBe(1)
		expect(maki(world.saved)).toBe(5 + 4 + 9 + 1)
		expect(a.joutai).toBe("youkakunin")
	end
)

test(
	"保留の登録で mae・chuu・ato: 当てずに確認中で止め、やり直しても保留は同じ hid の 1 件だけ、本体は保留の分を足さない",
	function()
		for _, hm in FUSEI do
			local world, a = fumeiNoSekai("chuu")
			ukeru(a, IPPON)
			kaku(world, a, "ok", hm)
			expect(a.joutai).toBe("kakuninchuu")
			expect(a.horyuJoutai).toBe(if hm == "mae" then "nashi" else "shikou")
			expect(#HozonKakunin.readHoryu(world.horyu)).toBe(if hm == "ato" then 1 else 0)
			expect(maki(world.saved)).toBe(14)
			kaku(world, a)
			-- 書けていた（ato）なら、やり直しの関数の中で同じ hid が見えて重ねない
			expect(a.horyuKekka).toBe(if hm == "ato" then "zumi" else "tsuika")
			kaku(world, a)
			expect(#HozonKakunin.readHoryu(world.horyu)).toBe(1)
			expect(maki(world.saved)).toBe(14 + 1)
			expect(a.joutai).toBe("youkakunin")
		end
	end
)

test(
	"保留の登録の前後でサーバーが閉じる: 書けていなければ不確かな分の記録は残らず（限界）、書けていれば次の入室に要確認",
	function()
		for _, hm in { "mae", "chuu", "ato", "ok" } :: { Mode } do
			local world, a = fumeiNoSekai("chuu")
			ukeru(a, IPPON)
			kaku(world, a, "ok", hm, "mae")
			-- ここでサーバーが閉じる（a の覚えは消える）
			local nokoru = hm == "ato" or hm == "ok"
			expect(#HozonKakunin.readHoryu(world.horyu)).toBe(if nokoru then 1 else 0)
			local tsugi = nyushitsu(world, "A2")
			expect(tsugi.joutai).toBe(if nokoru then "youkakunin" else "hozonzumi")
			-- 本体は保留の分も閉じる前の 1 本も含まない。次の入室の変更は普通に入り、保留は変わらない
			expect(maki(world.saved)).toBe(14)
			ukeru(tsugi, IPPON)
			kaku(world, tsugi)
			expect(maki(world.saved)).toBe(15)
			expect(#HozonKakunin.readHoryu(world.horyu)).toBe(if nokoru then 1 else 0)
		end
	end
)

test(
	"本体の件数更新で mae・chuu・ato: 保留は重ねず、閉じても保留は残り、やり直しで件数が進んで後の 1 本は 1 回だけ",
	function()
		for _, km in FUSEI do
			local world, a = fumeiNoSekai("chuu")
			ukeru(a, IPPON)
			kaku(world, a, "ok", "ok", km)
			expect(a.joutai).toBe("kakuninchuu")
			expect(maki(world.saved)).toBe(14)
			expect(#HozonKakunin.readHoryu(world.horyu)).toBe(1)
			-- ここでサーバーが閉じても、保留は残って次の入室に要確認が出る
			expect(nyushitsu(world, "A2").joutai).toBe("youkakunin")
			kaku(world, a)
			kaku(world, a)
			expect(#HozonKakunin.readHoryu(world.horyu)).toBe(1)
			expect(maki(world.saved)).toBe(15)
			expect(a.joutai).toBe("youkakunin")
		end
	end
)

test(
	"保留を書きかけた範囲は、書けていないと判じても本体に当てない（登録されていれば解決で二重になる）",
	function()
		local world, a = fuseiKaraHajimeru("chuu")
		local function kakunin(horyu: HozonKakunin.HoryuJoutai): HozonKakunin.Kakunin
			return { id = "A", from = 0, upto = 1, mita = a.mita, mitaBase = a.mitaBase, horyu = horyu }
		end
		local written, hantei = HozonKakunin.kaku(SPEC, world.saved, kakunin("nashi"), a.pending, KENSU)
		expect(hantei.riyu).toBe("ochinashi")
		expect(maki(written)).toBe(9)
		expect((HozonKakunin.kaku(SPEC, world.saved, kakunin("shikou"), a.pending, KENSU))).toBe(nil)
		written = HozonKakunin.kaku(SPEC, world.saved, kakunin("zumi"), a.pending, KENSU)
		expect(maki(written)).toBe(5)
		expect(HozonRireki.appliedOf(written, "A")).toBe(1)
	end
)

test(
	"同じ人の 2 つのサーバー（抜けた後も書き直す A と次の入室 A2）が本体と保留の鍵に交互に書いても、保留は各 1 件で、解くと 1 回ずつ",
	function()
		local world = newWorld(nil)
		local z = nyushitsu(world, "Z")
		ukeru(z, { character = "Jin", makimono = 5 })
		kaku(world, z)
		local a = nyushitsu(world, "A")
		ukeru(a, YONHON)
		kaku(world, a, "chuu")
		local a2 = nyushitsu(world, "A2")
		ukeru(a2, IPPON)
		kaku(world, a2, "ato")
		hokaNoNyushitsu(world, 9)
		expect(maki(world.saved)).toBe(5 + 1 + 9)
		-- A の登録は書きかけ、間に A2 が登録して件数を進め、A がやり直す
		kaku(world, a, "ok", "chuu")
		kaku(world, a2)
		kaku(world, a)
		kaku(world, a2)
		kaku(world, a)
		local list = HozonKakunin.readHoryu(world.horyu)
		expect(#list).toBe(2)
		expect(list[1].hid).toBe("A2:0")
		expect(list[2].hid).toBe(HID)
		expect(maki(world.saved)).toBe(15)
		-- 照合で A の 4 本は書けていない、A2 の 1 本は書けていたと分かった
		kimeru(world, HID, "ateru", KONKYO)
		kimeru(world, "A2:0", "atenai", "版の履歴に A2 の書き込みがある")
		expect(tooshi(world, HID)).toBe("ateta")
		expect(maki(world.saved)).toBe(5 + 4 + 1 + 9)
		expect(nyushitsu(world, "A3").joutai).toBe("hozonzumi")
	end
)

test(
	"2 つの解決の道具が同じ保留を同時に解いても、決定は最初の 1 つ、付与は 1 回だけ（間に本人が遊んでも）",
	function()
		local world, a = fumeiNoSekai("chuu")
		kaku(world, a)
		expect(kimeru(world, HID, "ateru", KONKYO)).toBe("kiroku")
		expect(kimeru(world, HID, "ateru", "別の担当の照合")).toBe("zumi")
		expect(kimeru(world, HID, "atenai", "別の担当の照合")).toBe("mujun")
		expect(chakushu(world, HID)).toBe("kiroku")
		expect(chakushu(world, HID)).toBe("zumi")
		-- 本人が別のサーバーで遊んでいる
		local a2 = nyushitsu(world, "A2")
		ukeru(a2, IPPON)
		kaku(world, a2)
		-- 2 つの付与が本体の鍵で順に通る（UpdateAsync は鍵ごとに 1 つずつ）
		local k1, h1 = ataeru(world, HID)
		ukeru(a2, IPPON)
		kaku(world, a2)
		local k2, h2 = ataeru(world, HID)
		expect(k1).toBe("ateta")
		expect(k2).toBe("zumi")
		expect(oeru(world, HID, h2)).toBe("kiroku")
		expect(oeru(world, HID, h1)).toBe("zumi")
		expect(maki(world.saved)).toBe(14 + 1 + 4 + 1)
		expect(sagasu(world, HID).kettei.konkyo).toBe(KONKYO)
	end
)

test(
	"保留の登録と件数更新の間に旧版・今の main が本体を書いても、保留の鍵は残り、件数更新で当て直さない",
	function()
		for _, ban in { "mae", "ima" } do
			local world, a = fumeiNoSekai("ato")
			ukeru(a, IPPON)
			kaku(world, a, "ok", "ok", "mae")
			if ban == "mae" then
				maeNoHanGaKaku(world, IPPON)
			else
				imaNoHanGaKaku(world, "M", IPPON)
			end
			expect(#HozonKakunin.readHoryu(world.horyu)).toBe(1)
			kaku(world, a)
			kaku(world, a)
			expect(maki(world.saved)).toBe(5 + 4 + 9 + 1 + 1)
			expect(#HozonKakunin.readHoryu(world.horyu)).toBe(1)
			expect(a.joutai).toBe("youkakunin")
		end
	end
)

test(
	"付与の応答失敗→旧版が本体を書く→流し直し: 付与の印が消えて判じられず、当て直さずに止めて要確認のまま",
	function()
		local world, a = fumeiNoSekai("chuu")
		kaku(world, a)
		kimeru(world, HID, "ateru", KONKYO)
		chakushu(world, HID)
		expect((ataeru(world, HID, "ato"))).toBe("ateta")
		expect(maki(world.saved)).toBe(18)
		maeNoHanGaKaku(world, IPPON)
		expect(tooshi(world, HID)).toBe("fumei")
		expect(maki(world.saved)).toBe(19)
		expect(sagasu(world, HID).joutai).toBe("kettei")
		expect(nyushitsu(world, "A2").joutai).toBe("youkakunin")
	end
)

test(
	"今までの記録（rireki も jun も無い本体と、c990db4 の形の保留）を量を変えずに読み、系列の印を付けてから 1 回だけ解ける",
	function()
		local world = newWorld(oboeta(5))
		world.horyu = { { id = "A", kara = 0, made = 1, riyu = "kyuhan", henko = { YONHON } } }
		local list = HozonKakunin.readHoryu(world.horyu)
		expect(list[1].hid).toBe(HID)
		expect(list[1].joutai).toBe("mikaiketsu")
		expect(nyushitsu(world, "A2").joutai).toBe("youkakunin")
		expect(kimeru(world, HID, "ateru", KONKYO)).toBe("kiroku")
		local _, junNashi = HozonKakunin.chakushu(world.horyu, HID, HozonKakunin.readJun(world.saved))
		expect(junNashi).toBe("junNashi")
		expect(maki(world.saved)).toBe(5)
		expect(tooshi(world, HID)).toBe("ateta")
		expect(maki(world.saved)).toBe(9)
		expect(tooshi(world, HID)).toBe("kaiketsu")
		expect(maki(world.saved)).toBe(9)
		expect(world.saved.version).toBe(Tokugi.VERSION)
		expect(world.saved.characters.Jin.tokugi).toEqual({ "Goriki1" })
	end
)

test(
	"解決: 決定→着手→付与→完了で本体に 1 回だけ入り、保留は消さずに根拠と結果が残り、本人の要確認が消える",
	function()
		local world, a = fumeiNoSekai("chuu")
		kaku(world, a)
		expect(kimeru(world, HID, "ateru", KONKYO)).toBe("kiroku")
		expect(sagasu(world, HID).joutai).toBe("kettei")
		expect(nyushitsu(world, "A2").joutai).toBe("youkakunin")
		expect(tooshi(world, HID)).toBe("ateta")
		expect(maki(world.saved)).toBe(14 + 4)
		local item = sagasu(world, HID)
		expect(item.joutai).toBe("kaiketsu")
		expect(item.kettei.konkyo).toBe(KONKYO)
		expect(item.kekka.kind).toBe("ateta")
		expect(item.henko).toEqual({ YONHON })
		expect(tooshi(world, HID)).toBe("kaiketsu")
		expect(maki(world.saved)).toBe(14 + 4)
		expect(nyushitsu(world, "A3").joutai).toBe("hozonzumi")
	end
)

test(
	"当てないと決めた保留: 本体を変えず根拠つきで解決済みにし、付与の段は何もしない",
	function()
		local world, a = fumeiNoSekai("ato")
		kaku(world, a)
		expect(kimeru(world, HID, "atenai", "版の履歴に A の書き込みがある")).toBe("kiroku")
		local item = sagasu(world, HID)
		expect(item.joutai).toBe("kaiketsu")
		expect(item.kekka.kind).toBe("atenai")
		expect((ataeru(world, HID))).toBe("kaiketsu")
		expect(tooshi(world, HID)).toBe("kaiketsu")
		expect(maki(world.saved)).toBe(18)
		expect(nyushitsu(world, "A2").joutai).toBe("hozonzumi")
	end
)

test(
	"付与で mae・chuu・ato: 保留は外れず付与を待つまま、別の実行で流し直すと 1 回だけ入る（外した後で付与に失敗する欠落が起きない）",
	function()
		for _, fm in FUSEI do
			local world, a = fumeiNoSekai("chuu")
			kaku(world, a)
			kimeru(world, HID, "ateru", KONKYO)
			chakushu(world, HID)
			ataeru(world, HID, fm)
			expect(sagasu(world, HID).joutai).toBe("kettei")
			expect(maki(world.saved)).toBe(if fm == "ato" then 18 else 14)
			expect(nyushitsu(world, "A2").joutai).toBe("youkakunin")
			expect(tooshi(world, HID)).toBe(if fm == "ato" then "zumi" else "ateta")
			expect(maki(world.saved)).toBe(18)
			expect(sagasu(world, HID).joutai).toBe("kaiketsu")
		end
	end
)

test(
	"付与の後の完了の記録で mae・chuu・ato: 流し直しても付与を重ねない（付与の後で解決の記録が失敗しても二重にしない）",
	function()
		for _, om in FUSEI do
			local world, a = fumeiNoSekai("chuu")
			kaku(world, a)
			kimeru(world, HID, "ateru", KONKYO)
			chakushu(world, HID)
			local _, hontai = ataeru(world, HID)
			oeru(world, HID, hontai, om)
			expect(sagasu(world, HID).joutai).toBe(if om == "ato" then "kaiketsu" else "kettei")
			expect(tooshi(world, HID)).toBe(if om == "ato" then "kaiketsu" else "zumi")
			expect(maki(world.saved)).toBe(18)
			expect(sagasu(world, HID).joutai).toBe("kaiketsu")
		end
	end
)

test(
	"根拠の無い決定、食い違う決定、決定や着手の無い付与、付与の見えない完了は書かない（自動で当ても捨てもしない）",
	function()
		local world, a = fumeiNoSekai("chuu")
		kaku(world, a)
		local _, kekka =
			HozonKakunin.kettei(world.horyu, HID, { kind = "ateru", konkyo = " ", dare = "unei", toki = TOKI })
		expect(kekka).toBe("konkyoNashi")
		_, kekka =
			HozonKakunin.kettei(world.horyu, "X:0", { kind = "ateru", konkyo = KONKYO, dare = "unei", toki = TOKI })
		expect(kekka).toBe("nai")
		expect((ataeru(world, HID))).toBe("mikettei")
		kimeru(world, HID, "ateru", KONKYO)
		expect((ataeru(world, HID))).toBe("mikettei")
		expect(oeru(world, HID, world.saved)).toBe("mikakunin")
		expect(kimeru(world, HID, "atenai", "別の照合")).toBe("mujun")
		expect(sagasu(world, HID).joutai).toBe("kettei")
		expect(maki(world.saved)).toBe(14)
	end
)

test(
	"着手の後、付与の前に RirekiKensu を超えて入室があると判じられず止める。着手の前なら、そのとき読んだ系列で付与できる",
	function()
		-- 着手の前に遊ぶ
		local world, a = fumeiNoSekai("chuu")
		kaku(world, a)
		kimeru(world, HID, "ateru", KONKYO)
		hokaNoNyushitsu(world, KENSU + 1, "C")
		expect(tooshi(world, HID)).toBe("ateta")
		expect(maki(world.saved)).toBe(14 + KENSU + 1 + 4)
		-- 着手の後に遊ぶ（付与を試したかどうかを本体から確かめられない）
		world, a = fumeiNoSekai("chuu")
		kaku(world, a)
		kimeru(world, HID, "ateru", KONKYO)
		chakushu(world, HID)
		hokaNoNyushitsu(world, KENSU + 1, "C")
		expect(tooshi(world, HID)).toBe("fumei")
		expect(maki(world.saved)).toBe(14 + KENSU + 1)
		expect(sagasu(world, HID).joutai).toBe("kettei")
	end
)

test(
	"上限を超える保留は登録せず確認中で止め、本体を進めない。解決済みは件数の上限に数えず、全体の上限には数える",
	function()
		local world, a = fumeiNoSekai("chuu")
		a.jougen = { kensu = 1, henko = 2000, zentai = 100 }
		world.horyu = { HozonKakunin.horyuWoTsukuru("X", 0, 1, "ochi", { IPPON }, 0) }
		ukeru(a, IPPON)
		kaku(world, a)
		kaku(world, a)
		expect(a.horyuKekka).toBe("ippai")
		expect(a.joutai).toBe("kakuninchuu")
		expect(#HozonKakunin.readHoryu(world.horyu)).toBe(1)
		expect(maki(world.saved)).toBe(14)
		-- 運営が X を解く（当てない）と空きができ、登録して進む
		kimeru(world, "X:0", "atenai", "版の履歴に X の書き込みがある")
		kaku(world, a)
		kaku(world, a)
		expect(#HozonKakunin.readHoryu(world.horyu)).toBe(2)
		expect(maki(world.saved)).toBe(15)
		expect(a.joutai).toBe("youkakunin")
		local y = HozonKakunin.horyuWoTsukuru("Y", 0, 1, "ochi", { IPPON }, 0)
		expect(select(2, HozonKakunin.horyuNi(world.horyu, y, { kensu = 16, henko = 2000, zentai = 2 }))).toBe("ippai")
		expect(select(2, HozonKakunin.horyuNi(world.horyu, y, { kensu = 16, henko = 1, zentai = 100 }))).toBe("ippai")
		expect(select(2, HozonKakunin.horyuNi(world.horyu, y, JOUGEN))).toBe("tsuika")
	end
)

test(
	"長く解かれない保留: 時間が経っても当ても捨てもせず長引きとして数え、保留中の量と本体に入った量を分けて数える",
	function()
		local world, a = fumeiNoSekai("chuu")
		kaku(world, a)
		local a2 = nyushitsu(world, "A2")
		ukeru(a2, IPPON)
		kaku(world, a2)
		local ima = TOKI + 60 * NICHI
		local ichiran = HozonKakunin.ichiran(world.horyu, ima, 21 * NICHI)
		expect(ichiran.mikaiketsu).toBe(1)
		expect(ichiran.nagabiki).toBe(1)
		expect(ichiran.horyuHenko).toBe(1)
		expect(HozonKakunin.ichiran(world.horyu, TOKI + NICHI, 21 * NICHI).nagabiki).toBe(0)
		-- 保留中の 4 本は本体の量に足さない
		expect(maki(HozonKakunin.ryou(SPEC, world.horyu, "horyu"))).toBe(4)
		expect(maki(world.saved)).toBe(15)
		expect(sagasu(world, HID).joutai).toBe("mikaiketsu")
		kimeru(world, HID, "ateru", KONKYO)
		tooshi(world, HID)
		ichiran = HozonKakunin.ichiran(world.horyu, ima, 21 * NICHI)
		expect(ichiran.ateta).toBe(1)
		expect(ichiran.horyuHenko).toBe(0)
		expect(ichiran.nagabiki).toBe(0)
		expect(maki(HozonKakunin.ryou(SPEC, world.horyu, "horyu"))).toBe(0)
		expect(maki(HozonKakunin.ryou(SPEC, world.horyu, "ateta"))).toBe(4)
		expect(maki(world.saved)).toBe(19)
	end
)

test(
	"限界: 書けないままサーバーが閉じると、確かな分も不確かな分も残せない（保留の鍵にも書けない）",
	function()
		local world, a = fuseiKaraHajimeru("ato")
		ukeru(a, IPPON)
		-- 閉じる間（TojiruMachi 秒）の書き込みが全部 DataStore の手前で失敗する
		for _ = 1, 3 do
			kaku(world, a, "mae")
		end
		expect(a.joutai).toBe("kakuninchuu")
		-- 書けていた 4 本は本体にあるが、この入室は確かめられないまま消え、後の 1 本は失われる
		expect(maki(world.saved)).toBe(9)
		expect(world.horyu).toBe(nil)
	end
)

test(
	"照合: 不確かな書込と RirekiKensu 件目の別入室（か旧版）の間に UTC 時の境目があれば、残った版で書けていた・書けていないと分かり、決定の案が出る",
	function()
		for _, ban in { "hoka", "mae" } do
			-- 書けていた（ato）。時 0 の最後の値に A の項が残る
			local world, a = fuseiKaraHajimeru("ato")
			world.ima = JI
			if ban == "hoka" then
				hokaNoNyushitsu(world, KENSU + 1)
			else
				maeNoHanGaKaku(world, IPPON)
			end
			expect((kaku(world, a) :: HozonKakunin.Hantei).riyu).toBe(if ban == "hoka" then "ochi" else "kyuhan")
			local kekka, shogo = shogoSuru(world, HID)
			expect(shogo.kind).toBe("kaita")
			expect(shogo.version).toBe("v1")
			expect(kekka).toBe("kiroku")
			expect(sagasu(world, HID).kekka.kind).toBe("atenai")
			expect(maki(world.saved)).toBe(if ban == "hoka" then 5 + 4 + KENSU + 1 else 10)
			expect(nyushitsu(world, "A2").joutai).toBe("hozonzumi")
			-- 書けていない（chuu）。試みの後の同じ時に別の入室が書き、時 0 の最後の値に A が無く、落ちた番号も試みより前
			world, a = fuseiKaraHajimeru("chuu")
			hokaNoNyushitsu(world, 1)
			world.ima = JI
			if ban == "hoka" then
				hokaNoNyushitsu(world, KENSU, "C")
			else
				maeNoHanGaKaku(world, IPPON)
			end
			expect((kaku(world, a) :: HozonKakunin.Hantei).kind).toBe("Fumei")
			kekka, shogo = shogoSuru(world, HID)
			expect(shogo.kind).toBe("kaitenai")
			expect(kekka).toBe("kiroku")
			local mae = maki(world.saved)
			expect(tooshi(world, HID)).toBe("ateta")
			expect(maki(world.saved)).toBe(mae + 4)
			expect(nyushitsu(world, "A2").joutai).toBe("hozonzumi")
		end
	end
)

test(
	"照合: 期間内でも版が欠ける。不確かな書込から RirekiKensu 件目の別入室まで同じ UTC 時なら、書けていても書けていなくても nashi で、決定を書かず要確認のまま",
	function()
		for _, mode in { "ato", "chuu" } :: { Mode } do
			for _, tsugi in { false, true } do
				local world, a = fumeiNoSekai(mode)
				-- tsugi なら、判じて件数を進めるのは次の時（時 0 の版は A が落ちた後の値）
				if tsugi then
					world.ima = JI
				end
				kaku(world, a)
				-- 判じた時の版の A の項は件数更新（当てていない）、時 0 の版の A が無いのは落ちたから。どちらも証拠にしない
				expect(#hanNoIchiran(world)).toBe(if tsugi then 2 else 1)
				expect(HozonRireki.appliedOf(world.saved, "A")).toBe(1)
				local kekka, shogo = shogoSuru(world, HID)
				expect(shogo.kind).toBe("nashi")
				expect(kekka).toBe(nil)
				expect(sagasu(world, HID).joutai).toBe("mikaiketsu")
				expect(maki(world.saved)).toBe(if mode == "ato" then 18 else 14)
				expect(nyushitsu(world, "A2").joutai).toBe("youkakunin")
			end
		end
		-- 時は変わったが、試みの後の書込が次の時だけ: 時 0 の版に A が無いのは試みの前の値なので、書けていない証拠にしない
		local world, a = fuseiKaraHajimeru("chuu")
		world.ima = JI
		hokaNoNyushitsu(world, KENSU + 1)
		kaku(world, a)
		expect(#hanNoIchiran(world)).toBe(2)
		local kekka, shogo = shogoSuru(world, HID)
		expect(shogo.kind).toBe("nashi")
		expect(kekka).toBe(nil)
		expect(sagasu(world, HID).joutai).toBe("mikaiketsu")
	end
)

test(
	"保持切れ: 証拠の版は上書きされてから HOJI 秒（30 日）で消え、照合できなくなっても当ても捨てもしない。最新の版は消えない",
	function()
		local world, a = fuseiKaraHajimeru("ato")
		world.ima = JI
		hokaNoNyushitsu(world, KENSU + 1)
		kaku(world, a)
		-- 時 0 の版は、時 1 の最初の書込（JI）で上書きされた
		world.ima = JI + HozonKakunin.HOJI - 1
		expect(HozonKakunin.shogo(sagasu(world, HID), hanNoIchiran(world)).kind).toBe("kaita")
		world.ima = JI + HozonKakunin.HOJI
		expect(#hanNoIchiran(world)).toBe(1)
		local kekka, shogo = shogoSuru(world, HID)
		expect(shogo.kind).toBe("nashi")
		expect(kekka).toBe(nil)
		expect(sagasu(world, HID).joutai).toBe("mikaiketsu")
		expect(maki(world.saved)).toBe(5 + 4 + KENSU + 1)
		world.ima += 60 * NICHI
		expect(#hanNoIchiran(world)).toBe(1)
		expect(nyushitsu(world, "A2").joutai).toBe("youkakunin")
		-- 一覧は最初の試み（時刻 0）から HOJI 秒たった未解決を数える（登録からの長引きとは別）
		expect(HozonKakunin.ichiran(world.horyu, HozonKakunin.HOJI - 1, math.huge).kigire).toBe(0)
		expect(HozonKakunin.ichiran(world.horyu, HozonKakunin.HOJI, math.huge).kigire).toBe(1)
	end
)

test(
	"照合できない形: jun の無い記録からの不確かな書込、手がかりの無い前の形の保留、試みの間に系列が変わったものは、時をまたいでも nashi",
	function()
		local world = newWorld(oboeta(5))
		local a = nyushitsu(world, "A")
		ukeru(a, YONHON)
		kaku(world, a, "ato")
		world.ima = JI
		hokaNoNyushitsu(world, KENSU)
		expect((kaku(world, a) :: HozonKakunin.Hantei).kind).toBe("Fumei")
		expect(#hanNoIchiran(world)).toBe(2)
		expect((select(2, shogoSuru(world, HID)) :: HozonKakunin.Shogo).kind).toBe("nashi")
		expect(sagasu(world, HID).joutai).toBe("mikaiketsu")
		-- c990db4・51e82e0 の形（手がかりなし）
		local mae = { id = "A", kara = 0, made = 1, riyu = "kyuhan", henko = { YONHON } }
		local item = HozonKakunin.readHoryu({ mae })[1]
		expect(HozonKakunin.shogo(item, hanNoIchiran(world)).kind).toBe("nashi")
		expect(HozonKakunin.ichiran({ mae }, 0, math.huge).kigire).toBe(1)
		-- 最初と最後の試みの系列が違う（最初の系列の版に A が無く落ちも無くても、後の系列の試みは見えない）
		item = HozonKakunin.horyuWoTsukuru("A", 0, 1, "kyuhan", { YONHON }, TOKI, {
			mita = { e = "Z", s = 1, ochi = 0 },
			saigo = { e = "Y", s = 1, ochi = 0 },
			hajime = 0,
		})
		local hoka = { rireki = { { id = "B1", n = 1, s = 2 } }, jun = { e = "Z", s = 2, ochi = 0 } }
		expect(HozonKakunin.shogo(item, { { version = "v1", value = hoka } }).kind).toBe("nashi")
	end
)

test(
	"照合の食い違いと一部だけ: 版どうしが食い違えば mujun、一部だけ書けていれば bubun で、どちらも決定の案を出さない",
	function()
		local item = HozonKakunin.horyuWoTsukuru("A", 0, 1, "ochi", { YONHON }, TOKI, {
			mita = { e = "Z", s = 1, ochi = 0 },
			saigo = { e = "Z", s = 1, ochi = 0 },
			hajime = 0,
		})
		local kaita = { rireki = { { id = "A", n = 1, s = 2 } }, jun = { e = "Z", s = 2, ochi = 0 } }
		local kaitenai = { rireki = { { id = "B1", n = 1, s = 2 } }, jun = { e = "Z", s = 2, ochi = 0 } }
		expect(HozonKakunin.shogo(item, { { version = "v1", value = kaita } }).kind).toBe("kaita")
		expect(HozonKakunin.shogo(item, { { version = "v2", value = kaitenai } }).kind).toBe("kaitenai")
		local mujun =
			HozonKakunin.shogo(item, { { version = "v1", value = kaita }, { version = "v2", value = kaitenai } })
		expect(mujun.kind).toBe("mujun")
		expect(mujun.version).toBe("v1,v2")
		expect((HozonKakunin.kimeNoAn(mujun))).toBe(nil)
		-- 一部だけ: 1 回目の試み（4 本）は書け、2 回目（もう 1 本）は書けず、時をまたいで判じられなくなった
		local world, a = fuseiKaraHajimeru("ato")
		ukeru(a, IPPON)
		kaku(world, a, "chuu")
		world.ima = JI
		hokaNoNyushitsu(world, KENSU + 1)
		kaku(world, a)
		expect(sagasu(world, HID).henko).toEqual({ YONHON, IPPON })
		local kekka, shogo = shogoSuru(world, HID)
		expect(shogo.kind).toBe("bubun")
		expect(kekka).toBe(nil)
		expect(sagasu(world, HID).joutai).toBe("mikaiketsu")
		expect(maki(world.saved)).toBe(5 + 4 + KENSU + 1)
	end
)

test(
	"付与の後に判じられない（fumei）: 決定をやり直しても新しい ID で再付与せず、kid と根拠を保ち、食い違う決定は mujun。版に kid が残れば完了でき、残らなければ要確認のまま",
	function()
		for _, sakai in { true, false } do
			local world, a = fumeiNoSekai("chuu")
			kaku(world, a)
			kimeru(world, HID, "ateru", KONKYO)
			chakushu(world, HID)
			expect((ataeru(world, HID, "ato"))).toBe("ateta")
			-- 付与の後、旧版が本体を書いて kid が消える（sakai なら UTC 時が変わってから）
			if sakai then
				world.ima = JI
			end
			maeNoHanGaKaku(world, IPPON)
			expect(tooshi(world, HID)).toBe("fumei")
			expect(kimeru(world, HID, "ateru", "版を見直した")).toBe("zumi")
			expect(kimeru(world, HID, "atenai", "版を見直した")).toBe("mujun")
			expect(chakushu(world, HID)).toBe("zumi")
			expect(tooshi(world, HID)).toBe("fumei")
			local item = sagasu(world, HID)
			expect(item.kettei.kid).toBe(`k:{HID}`)
			expect(item.kettei.konkyo).toBe(KONKYO)
			expect(item.joutai).toBe("kettei")
			expect(maki(world.saved)).toBe(14 + 4 + 1)
			-- 版で kid の項を探し、見えた版を完了の根拠にする
			local kiroku = 0
			for _, han in hanNoIchiran(world) do
				if oeru(world, HID, han.value) == "kiroku" then
					kiroku += 1
				end
			end
			expect(kiroku).toBe(if sakai then 1 else 0)
			expect(sagasu(world, HID).joutai).toBe(if sakai then "kaiketsu" else "kettei")
			expect(maki(world.saved)).toBe(14 + 4 + 1)
			expect(nyushitsu(world, "A3").joutai).toBe(if sakai then "hozonzumi" else "youkakunin")
		end
	end
)

test(
	"全体の上限: 解決済み 100 件で埋まると未解決 0 件でも登録できず、その入室は後の確かな変更も本体に書けず、閉じると失い次の入室にも出ない。ほかの入室は書ける",
	function()
		local world, a = fumeiNoSekai("chuu")
		world.horyu = kaiketsuZumi(JOUGEN.zentai, { IPPON })
		local ichiran = HozonKakunin.ichiran(world.horyu, TOKI, math.huge)
		expect(ichiran.mikaiketsu + ichiran.kettei).toBe(0)
		expect(ichiran.zentai).toBe(JOUGEN.zentai)
		ukeru(a, IPPON)
		for _ = 1, 3 do
			kaku(world, a)
		end
		expect(a.horyuKekka).toBe("ippai")
		expect(a.joutai).toBe("kakuninchuu")
		-- 判じられない 4 本も、その後の確かな 1 本も入らない
		expect(maki(world.saved)).toBe(14)
		-- 不確かな書込の無い入室は今までどおり書ける
		local b = nyushitsu(world, "B")
		ukeru(b, IPPON)
		kaku(world, b)
		expect(b.joutai).toBe("hozonzumi")
		expect(maki(world.saved)).toBe(15)
		kaku(world, a)
		expect(a.horyuKekka).toBe("ippai")
		expect(maki(world.saved)).toBe(15)
		-- 解く保留が無いので空きはできない。A が閉じると 5 本は失われ、次の入室には要確認も出ない
		expect(#HozonKakunin.readHoryu(world.horyu)).toBe(JOUGEN.zentai)
		expect(nyushitsu(world, "A2").joutai).toBe("hozonzumi")
		local y = HozonKakunin.horyuWoTsukuru("Y", 0, 1, "ochi", { IPPON }, 0)
		expect(select(2, HozonKakunin.horyuNi(kaiketsuZumi(JOUGEN.zentai - 1, { IPPON }), y, JOUGEN))).toBe("tsuika")
	end
)

test(
	"容量: ふつうの大きさの 100 件は 1 鍵に収まるが、変更の多い保留は全体 100 件の前に 4,194,304 文字に当たり、その登録は書けずに確認中で止まる",
	function()
		local futsu = #serde.encode("json", kaiketsuZumi(JOUGEN.zentai, { IPPON }))
		expect(futsu < MOJI / 40).toBe(true)
		-- 未解決の変更の上限（2000）いっぱいの保留を、解決済みで積める件数
		local ooki = table.create(JOUGEN.henko, IPPON)
		local ikken = #serde.encode("json", kaiketsuZumi(1, ooki))
		local kazu = (MOJI - 1) // ikken
		expect(kazu < JOUGEN.zentai).toBe(true)
		-- A が 2000 本を受けて書けたか分からないまま判じられなくなる
		local world = newWorld(nil)
		local z = nyushitsu(world, "Z")
		ukeru(z, { character = "Jin", makimono = 5 })
		kaku(world, z)
		local a = nyushitsu(world, "A")
		for _ = 1, JOUGEN.henko do
			ukeru(a, IPPON)
		end
		kaku(world, a, "chuu")
		hokaNoNyushitsu(world, KENSU + 1)
		world.horyu = kaiketsuZumi(kazu, ooki)
		expect(#serde.encode("json", world.horyu) <= MOJI).toBe(true)
		kaku(world, a)
		kaku(world, a)
		-- 件数の上限には当たらない（tsuika）が、書く値が大きすぎて書けない
		expect(a.horyuKekka).toBe("tsuika")
		expect(a.horyuJoutai).toBe("shikou")
		expect(a.joutai).toBe("kakuninchuu")
		expect(#HozonKakunin.readHoryu(world.horyu)).toBe(kazu)
		expect(maki(world.saved)).toBe(5 + KENSU + 1)
	end
)
