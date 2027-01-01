--!strict
local Config = require("./Config")
local Gun = require("./Gun")
local Gundan = require("./Gundan")
local Haichi = require("./Haichi")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- Config.luau の値を調整しても変わらないよう、テストでは決まった値を使う
local PARAMS: Gundan.Params = {
	YobiheiRate = 2,
	YobiheiRateStage = { Bai = { Tekigun = 5 } },
	KyotenHojuMugen = false,
	SaihenInterval = 5,
	SaihenHeisu = 5,
	SaikiDelay = 45,
	GekihaSonmo = 10,
	SaikiHealth = 0.5,
	ChudanKikenTime = 10,
	IdoKyori = 2,
	SeiatsuSaisetsuzoku = { Enabled = false },
}

-- 軍ごとの ID の頭（味方軍は M、敵軍は T）
local function prefixOf(gun: Gun.Gun): string
	return if gun == "Mikatagun" then "M" else "T"
end

-- 両軍に、上忍の軍団（部隊 30・予備兵 60）、首領の軍団（本陣の守備 40・予備兵 80）、
-- 守備の軍団（部隊なし・予備兵 90）を1つずつ置いた帳簿。上忍の軍団の ID と率いる部隊の ID は同じ（配置の部隊 ID）
local function newState(): Gundan.State
	local state = Gundan.new()
	for _, gun in Gun.list do
		local p = prefixOf(gun)
		assert(Gundan.add(state, {
			id = `{p}Jonin`,
			gun = gun,
			kind = "Jonin",
			jonin = `{p}JoninChara`,
			saihenMax = 30,
			heisu = { [`{p}Jonin`] = 30 },
			butai = `{p}Jonin`,
			yobihei = 60,
		}))
		assert(Gundan.add(state, {
			id = `{p}Shuryo`,
			gun = gun,
			kind = "Shuryo",
			jonin = `{p}ShuryoChara`,
			kyoten = `{p}Honjin`,
			saihenMax = 40,
			heisu = { [`{p}Shuryo`] = 40 },
			yobihei = 80,
		}))
		assert(Gundan.add(state, {
			id = `Shubi{p}Kyoten`,
			gun = gun,
			kind = "Shubi",
			kyoten = `{p}Kyoten`,
			saihenMax = 30,
			yobihei = 90,
		}))
	end
	return state
end

local function getOf(state: Gundan.State, id: string): Gundan.Gundan
	return Gundan.get(state, id) :: Gundan.Gundan
end

-- 両軍の総兵力
local function totalsOf(state: Gundan.State): { number }
	return { Gundan.soheiryokuOf(state, "Mikatagun"), Gundan.soheiryokuOf(state, "Tekigun") }
end

local function expectKensaOk(state: Gundan.State, actual: { [string]: number }?)
	local problems = Gundan.kensa(state, actual)
	if #problems > 0 then
		error(table.concat(problems, "、"), 2)
	end
end

-- 定義と合計

test("残兵力は現在兵と予備兵の合計で、現在兵は軍団の部隊の兵数の合計", function()
	local state = Gundan.new()
	local gundan = assert(Gundan.add(state, {
		id = "Kumi",
		gun = "Tekigun",
		kind = "Jonin",
		jonin = "Chara",
		saihenMax = 30,
		heisu = { Kumi = 25, Fukuhei1 = 12 },
		butai = "Kumi",
		yobihei = 40,
	}))
	expect(Gundan.genzaiheiOf(gundan)).toBe(37)
	expect(gundan.yobihei).toBe(40)
	expect(Gundan.zanheiryokuOf(gundan)).toBe(77)
	expect(gundan.shoki).toBe(77)
	expect(Gundan.sonmoOf(gundan)).toBe(0)
	expect(Gundan.heiryokuOf(state, gundan)).toBe(77)
	-- 首領だけは、本陣の守備の 2 隊目の現在兵も足す（2 隊目の予備兵と、相手の軍の首領の兵は足さない）
	local hoka = newState()
	assert(Gundan.add(hoka, {
		id = "MShuryo2",
		gun = "Mikatagun",
		kind = "Shuryo",
		jonin = "MShuryoChara",
		kyoten = "MHonjin",
		saihenMax = 20,
		heisu = { MShuryo2 = 20 },
		yobihei = 40,
	}))
	expect(Gundan.heiryokuOf(hoka, getOf(hoka, "MShuryo"))).toBe(40 + 80 + 20)
	expect(Gundan.heiryokuOf(hoka, getOf(hoka, "TShuryo"))).toBe(40 + 80)
end)

test(
	"総兵力は軍の全軍団の残兵力の合計で、差は味方軍 − 敵軍（多い側の符号、同じなら 0）",
	function()
		local state = newState()
		expect(totalsOf(state)).toEqual({ 300, 300 })
		expect(Gundan.saOf(state)).toBe(0)
		expect(Gundan.saText(Gundan.saOf(state))).toBe("0")
		Gundan.sonmo(state, "TJonin", 12)
		expect(totalsOf(state)).toEqual({ 300, 288 })
		expect(Gundan.saOf(state)).toBe(12)
		expect(Gundan.saText(Gundan.saOf(state))).toBe("+12")
		Gundan.sonmo(state, "MShuryo", 20)
		expect(Gundan.saOf(state)).toBe(-8)
		expect(Gundan.saText(Gundan.saOf(state))).toBe("-8")
		for _, gun in Gun.list do
			local sum = 0
			for _, gundan in Gundan.list(state) do
				if gundan.gun == gun then
					sum += Gundan.zanheiryokuOf(gundan)
				end
			end
			expect(Gundan.soheiryokuOf(state, gun)).toBe(sum)
		end
	end
)

-- 開始時の帳簿の行（軍・種類・軍団長・守る拠点・現在兵・予備兵）
local function rowsOf(state: Gundan.State): { [string]: { any } }
	local rows = {}
	for _, gundan in Gundan.list(state) do
		rows[gundan.id] = {
			gundan.gun,
			gundan.kind,
			gundan.jonin or "-",
			gundan.kyoten or "-",
			Gundan.genzaiheiOf(gundan),
			gundan.yobihei,
		}
	end
	return rows
end

test(
	"試験用ステージの開始時の帳簿: 拠点5つのどれにも開始時の軍の守備の軍団があり、東の防衛の上忍の部隊は上忍の軍団",
	function()
		local state, problems = Gundan.forStage("Test", PARAMS)
		expect(problems).toEqual({})
		assert(state, "試験用ステージの帳簿が作れない")
		expect(rowsOf(state)).toEqual({
			Mikata1 = { "Mikatagun", "Jonin", "ShikenJonin3", "-", 30, 60 },
			Mikata2 = { "Mikatagun", "Shuryo", "Hayate", "MikataHonjin", 40, 80 },
			Teki1 = { "Tekigun", "Jonin", "ShikenJonin1", "-", 30, 60 },
			Teki2 = { "Tekigun", "Jonin", "ShikenJonin2", "-", 30, 60 },
			Teki3 = { "Tekigun", "Shuryo", "ShikenShuryo", "TekiHonjin", 40, 80 },
			ShubiNishi = { "Mikatagun", "Shubi", "-", "Nishi", 0, 90 },
			ShubiChuo = { "Tekigun", "Shubi", "-", "Chuo", 0, 90 },
			ShubiHigashi = { "Tekigun", "Shubi", "-", "Higashi", 0, 90 },
		})
		expect(totalsOf(state)).toEqual({ 300, 480 })
		expect(Gundan.saText(Gundan.saOf(state))).toBe("-180")
		-- 首領の伏兵は首領の軍団から、プレイヤーの伏兵は味方軍の首領の軍団から
		expect((Gundan.fukuheiGundanOf(state, "Tekigun", "ShikenShuryo") :: Gundan.Gundan).id).toBe("Teki3")
		expect((Gundan.fukuheiGundanOf(state, "Mikatagun", nil) :: Gundan.Gundan).id).toBe("Mikata2")
		expectKensaOk(state)
	end
)

test("配置の兵数が Config に無い部隊は帳簿に入れず、問題として返す", function()
	local haichi: Haichi.Haichi = {
		stageId = "GundanSpecNashi",
		kyoten = {
			{ id = "A", honjin = true, gun = "Mikatagun" },
			{ id = "B", honjin = true, gun = "Tekigun" },
		},
		tsunagari = { { kyotenA = "A", kyotenB = "B" } },
		butai = {
			{ id = "X", gun = "Tekigun", jonin = "Chara", hoshin = "Koryaku", kyoten = "B" },
		},
	}
	local state, problems = Gundan.fromHaichi(haichi, { Mikatagun = "Hayate" }, PARAMS)
	expect(#problems).toBe(1)
	expect(Gundan.ofButai(state, "X")).toBe(nil)
	-- 本陣には部隊の無い首領の軍団を作る（首領のいない軍は軍団長なし）
	local mikata = Gundan.shubiOf(state, "A", "Mikatagun") :: Gundan.Gundan
	expect(mikata.kind).toBe("Shuryo")
	expect(mikata.jonin).toBe("Hayate")
	expect(mikata.yobihei).toBe(Config.Kyoten.Shubi.Honjin * 3)
	expect((Gundan.shubiOf(state, "B", "Tekigun") :: Gundan.Gundan).jonin).toBe(nil)
	-- 予備兵の倍率は、ステージと軍ごとの表に行があればそれ、無ければ渡した基本か共通の値（#534）
	expect(Gundan.yobiheiRateOf("Bai", "Tekigun", PARAMS, 3)).toBe(5)
	expect(Gundan.yobiheiRateOf("Bai", "Mikatagun", PARAMS, 3)).toBe(3)
	expect(Gundan.yobiheiRateOf("Nai", "Tekigun", PARAMS)).toBe(2)
	-- 敵軍の将を再出撃させないステージでは、予備兵を持つ加勢の将も再起させない（#536）
	local saikiNashi = Gundan.forStage("Iga2Shin", PARAMS, 2) :: Gundan.State
	local kasei = getOf(saikiNashi, "TekiKasei1")
	expect({ kasei.yobihei > 0, Gundan.saikiNokoriOf(kasei) == 0 }).toEqual({ true, true })
end)

-- 補充・出し入れでは総兵力が変わらない

test(
	"補充は同じ軍団の予備兵から現在兵へ移すだけで、残兵力と総兵力は変わらない。足りなければある分だけ、0 なら補充しない",
	function()
		local state = newState()
		Gundan.sonmo(state, "TShuryo", 10)
		local before = totalsOf(state)
		expect(Gundan.hoju(state, "TShuryo", 2)).toBe(2)
		local shuryo = getOf(state, "TShuryo")
		expect(shuryo.heisu.TShuryo).toBe(32)
		expect(shuryo.yobihei).toBe(78)
		expect(Gundan.zanheiryokuOf(shuryo)).toBe(110)
		expect(totalsOf(state)).toEqual(before)
		-- 補充で作る守備の部隊も、守備の軍団の予備兵から出す
		expect(Gundan.addButai(state, "ShubiTKyoten", "ShubiTKyoten1", 2)).toBe(2)
		expect(getOf(state, "ShubiTKyoten").yobihei).toBe(88)
		expect(totalsOf(state)).toEqual(before)
		expectKensaOk(state)
		-- 予備兵が足りなければある分だけ補充し、0 なら補充しない（部隊も作らない）
		local shubi = getOf(state, "ShubiMKyoten")
		expect(Gundan.addButai(state, "ShubiMKyoten", "ShubiMKyoten1", 85)).toBe(85)
		expect(Gundan.hoju(state, "ShubiMKyoten1", 10)).toBe(5)
		expect(shubi.yobihei).toBe(0)
		expect(Gundan.hoju(state, "ShubiMKyoten1", 2)).toBe(0)
		expect(Gundan.addButai(state, "ShubiMKyoten", "ShubiMKyoten2", 2)).toBe(0)
		expect(Gundan.ofButai(state, "ShubiMKyoten2")).toBe(nil)
		expect(shubi.heisu.ShubiMKyoten1).toBe(90)
		-- 負の量や帳簿に無い部隊は動かさない
		expect(Gundan.hoju(state, "MJonin", -3)).toBe(0)
		expect(Gundan.hoju(state, "Nai", 3)).toBe(0)
		expectKensaOk(state)
	end
)

test(
	"段の効果の満員（manin。#507）は予備兵を使わず定員まで足し、部隊が全滅していれば作り直す（倒れた上忍の軍団は上忍なしで）",
	function()
		local state = newState()
		-- 率いる部隊が減っていれば定員まで足す（予備兵は減らず、総兵力は足した分だけ増える）
		Gundan.sonmo(state, "MJonin", 12)
		local before = Gundan.soheiryokuOf(state, "Mikatagun")
		expect(Gundan.manin(state, "MJonin", 0)).toEqual({
			butai = "MJonin",
			amount = 12,
			created = false,
			hikiiru = true,
		})
		expect(getOf(state, "MJonin").yobihei).toBe(60)
		expect(Gundan.soheiryokuOf(state, "Mikatagun")).toBe(before + 12)
		-- 率いる部隊が全滅して増援を待つ上忍には、定員の部隊を作って率いさせ、健在に戻す
		Gundan.removeButai(state, "MJonin", "Haiso")
		expect(getOf(state, "MJonin").jotai).toBe("Zoen")
		expect(Gundan.manin(state, "MJonin", 0)).toEqual({
			butai = "MJonin",
			amount = 30,
			created = true,
			hikiiru = true,
		})
		expect(getOf(state, "MJonin").jotai).toBe("Kenzai")
		expect(getOf(state, "MJonin").butai).toBe("MJonin")
		-- 上忍が倒れて退場していれば、上忍なしの部隊を作り、予備兵なしの再起待ちにする
		Gundan.sonmoYobihei(state, "TJonin", 60)
		Gundan.removeButai(state, "TJonin", "Haiso")
		expect((Gundan.gekiha(state, "TJonin", 5))).toBe("Taijo")
		expect(Gundan.manin(state, "TJonin", 10)).toEqual({
			butai = "TJonin",
			amount = 30,
			created = true,
			hikiiru = false,
		})
		expect(getOf(state, "TJonin").jotai).toBe("Saikimachi")
		expect(getOf(state, "TJonin").reason).toBe("NoYobihei")
		expect(getOf(state, "TJonin").butai).toBe(nil)
		-- 首領の軍団と帳簿に無い軍団は戻さない
		expect(Gundan.manin(state, "MShuryo", 0)).toBe(nil)
		expect(Gundan.manin(state, "Nai", 0)).toBe(nil)
		expectKensaOk(state)
	end
)

-- 損耗の数え方（二重損耗・会計漏れなし）

test(
	"交戦の損害（近傍も遠方も部隊の兵数）・個体の撃破・秘計は1回だけ損耗にし、知らせの後に同期しても二重に減らない",
	function()
		local state = newState()
		local before = Gundan.soheiryokuOf(state, "Mikatagun")
		-- 交戦の損害 3（heisuLost で知らせた分を損耗にしてから、兵数を同期する）
		expect(Gundan.sonmo(state, "MJonin", 3)).toBe(3)
		expect(Gundan.douki(state, "MJonin", 27)).toBe(0)
		-- 前線の個体が損害の数だけ倒れる見た目は、帳簿を動かさない。個体の撃破 1 は同期で数える
		expect(Gundan.douki(state, "MJonin", 26)).toBe(1)
		-- 大火計の割合の減少 4
		expect(Gundan.sonmo(state, "MJonin", 4)).toBe(4)
		expect(Gundan.douki(state, "MJonin", 22)).toBe(0)
		expect(Gundan.soheiryokuOf(state, "Mikatagun")).toBe(before - 8)
		expect(getOf(state, "MJonin").sonmo.Sento).toBe(8)
		expectKensaOk(state, { MJonin = 22, MShuryo = 40, TJonin = 30, TShuryo = 40 })
	end
)

test(
	"帳簿より多い兵数（補充を通していない増加）と帳簿に無い部隊は合わせず、問題として返す",
	function()
		local state = newState()
		local before = totalsOf(state)
		local loss, problem = Gundan.douki(state, "TJonin", 33)
		expect(loss).toBe(0)
		expect(problem ~= nil).toBe(true)
		expect(getOf(state, "TJonin").heisu.TJonin).toBe(30)
		local noLoss, noProblem = Gundan.douki(state, "Nai", 3)
		expect(noLoss).toBe(0)
		expect(noProblem ~= nil).toBe(true)
		expect(totalsOf(state)).toEqual(before)
		expect(Gundan.sonmo(state, "Nai", 3)).toBe(0)
	end
)

test(
	"検査は、戦場の部隊と帳簿の食い違い（帳簿に無い部隊・兵数の違い・戦場に無い部隊）を返す",
	function()
		local state = newState()
		local actual = { MJonin = 30, MShuryo = 40, TJonin = 30, TShuryo = 40 }
		expectKensaOk(state, actual)
		local problems = Gundan.kensa(state, { MJonin = 29, MShuryo = 40, TJonin = 30, Madoguchi1 = 5 })
		expect(#problems).toBe(3)
	end
)

test(
	"拠点の陥落: 範囲の中の部隊の残りは敗走の損耗、守備の軍団の予備兵は陥落の損耗。外した部隊は後で二重に減らない",
	function()
		local state = newState()
		expect(Gundan.addButai(state, "ShubiTKyoten", "ShubiTKyoten1", 30)).toBe(30)
		expect(Gundan.addButai(state, "TShuryo", "Fukuhei1", 20)).toBe(20)
		Gundan.sonmo(state, "ShubiTKyoten1", 24)
		local before = totalsOf(state)
		-- 範囲の中にいたのは守備の部隊（残り 6）と上忍の部隊（30）。潜んでいる伏兵部隊は呼ぶ側が渡さない
		local lost = Gundan.kanraku(state, "TKyoten", "Tekigun", { "ShubiTKyoten1", "TJonin" })
		expect(lost).toBe(6 + 30 + 60)
		local shubi = getOf(state, "ShubiTKyoten")
		expect(shubi.sonmo.Haiso).toBe(6)
		expect(shubi.sonmo.Kanraku).toBe(60)
		expect(shubi.jotai).toBe("Taijo")
		local jonin = getOf(state, "TJonin")
		expect(jonin.sonmo.Haiso).toBe(30)
		-- 上忍の軍団の予備兵は残り、生きている上忍は部隊を失っても補充へ帰らずに増援へ（#181 の PM判断 2026-10-23 00:38）
		expect(jonin.yobihei).toBe(60)
		expect(jonin.jotai).toBe("Zoen")
		expect(Gundan.ofButai(state, "Fukuhei1") ~= nil).toBe(true)
		expect(totalsOf(state)).toEqual({ before[1], before[2] - 96 })
		-- 外した部隊を後で同期しても、損耗にしても減らない
		expect(Gundan.douki(state, "ShubiTKyoten1", 0)).toBe(0)
		expect(Gundan.sonmo(state, "TJonin", 5)).toBe(0)
		expect(totalsOf(state)).toEqual({ before[1], before[2] - 96 })
		-- 相手の軍の部隊を渡しても敗走させない
		expect(Gundan.kanraku(state, "TKyoten", "Tekigun", { "MJonin" })).toBe(0)
		expect(getOf(state, "MJonin").heisu.MJonin).toBe(30)
		expectKensaOk(state)
	end
)

-- 上忍の軍団の状態の遷移（両軍で分けて確かめる）

test(
	"再起先が無ければ再起せず、理由を残す（次に再起先が決まれば再起する）",
	function()
		local state = newState()
		local gundan = getOf(state, "MJonin")
		Gundan.gekiha(state, "MJonin", 0, PARAMS)
		local health, failure = Gundan.saiki(state, "MJonin", nil, 60, "Kiken", PARAMS)
		expect(health).toBe(nil)
		expect(failure).toBe("NoDestination")
		expect(gundan.reason).toBe("Kiken")
		expect(gundan.yobihei).toBe(50)
		expect(Gundan.saiki(state, "MJonin", "MHonjin", 62, nil, PARAMS)).toBe(0.5)
		expect(gundan.reason).toBe(nil)
		-- 再起では兵を減らさない（#533）
		expect(gundan.yobihei).toBe(50)
		-- 戻った拠点は記録に残し、再編先にはしない（増援で進む）
		expect(gundan.saihensaki).toBe(nil)
		expect(gundan.jotai).toBe("Zoen")
		local record = state.kiroku.saki[#state.kiroku.saki]
		expect(record.kyoten).toBe("MHonjin")
		expect(record.saiki).toBe(true)
	end
)

test(
	"撃破の損耗（#533）: 撃破のたびに決まった数を、予備兵 → 率いていた部隊 → 合流前の増援 → ほかの部隊の順に失う。重ねての知らせでは減らさず、足りなければ残り全部で退場する",
	function()
		local function gekiha(sonmo: number, saikiNashi: boolean?): (Gundan.State, Gundan.Gundan, { Gundan.GekihaHeri })
			local state = newState()
			local gundan = getOf(state, "TJonin")
			gundan.saikiNashi = saikiNashi
			-- 部隊 30・増援 10・ほかの部隊 5・予備兵 45（残兵力 90）
			Gundan.zoen(state, "TJonin", "TZoen", 10)
			Gundan.addButai(state, "TJonin", "TAmari", 5)
			local params = table.clone(PARAMS)
			params.GekihaSonmo = sonmo
			local _, counted, heri = Gundan.gekiha(state, "TJonin", 10, params)
			expect(counted).toBe(true)
			local _, again, nashi = Gundan.gekiha(state, "TJonin", 30, params)
			expect(again).toBe(false)
			expect(nashi).toEqual({})
			expect(gundan.sonmo.Gekiha).toBe(math.min(sonmo, 90))
			expectKensaOk(state)
			return state, gundan, heri
		end
		-- 予備兵だけで足りる。待ちの始まりは最初の撃破のまま
		local _, tariru, nashi = gekiha(40)
		expect({ tariru.yobihei, Gundan.genzaiheiOf(tariru) }).toEqual({ 5, 45 })
		expect(nashi).toEqual({})
		expect(tariru.gekihaAt).toBe(10)
		expect(Gundan.isSaikiReady(tariru, 55, PARAMS)).toBe(true)
		-- 予備兵で足りず、部隊から順に引く。予備兵が尽きたので再起しない
		local _, tarinai, heri = gekiha(80)
		expect(heri).toEqual({ { butai = "TJonin", amount = 30 }, { butai = "TZoen", amount = 5 } })
		expect(tarinai.reason).toBe("NoYobihei")
		expect(Gundan.zanheiryokuOf(tarinai)).toBe(10)
		-- 残兵力より多ければ残り全部で、退場する
		local _, zenbu = gekiha(100)
		expect({ zenbu.jotai, Gundan.zanheiryokuOf(zenbu) } :: { any }).toEqual({ "Taijo", 0 } :: { any })
		-- もう再起させない将は、引いた後に残った予備兵も敗走で失う
		local _, saikiNashi = gekiha(40, true)
		expect({ saikiNashi.sonmo.Haiso, saikiNashi.yobihei, Gundan.genzaiheiOf(saikiNashi) }).toEqual({ 5, 0, 45 })
	end
)

-- 最新の PM判断（2026-10-21・帳簿試作の次段階）の会計

test(
	"伏兵は同じ軍団の予備兵から最大 20 を出し、戦闘中に潜んだまま外したら生き残りだけを同じ軍団へ戻す（総兵力は損耗の分だけ減る）",
	function()
		local state = newState()
		local before = totalsOf(state)
		local moto = getOf(state, "TJonin")
		expect(Gundan.fukuhei(state, "Tekigun", "TJoninChara", "Fukuhei1", 20)).toBe(20)
		expect(moto.yobihei).toBe(40)
		expect(Gundan.ofButai(state, "Fukuhei1")).toBe(moto)
		expect(totalsOf(state)).toEqual(before)
		-- 潜んだまま 6 が倒れ、戦闘中に外したら残りの 14 だけを予備兵へ戻す
		expect(Gundan.douki(state, "Fukuhei1", 14)).toBe(6)
		expect(Gundan.removeButai(state, "Fukuhei1", "Henkyaku")).toBe(14)
		expect(moto.yobihei).toBe(54)
		expect(moto.sonmo.Sento).toBe(6)
		expect(totalsOf(state)).toEqual({ before[1], before[2] - 6 })
		-- 首領の軍団もほかの軍団も増えない
		expect(getOf(state, "TShuryo").yobihei).toBe(80)
		expect(state.kiroku.fuhatsu).toBe(0)
		expect(state.kiroku.fuseigo).toEqual({})
		expectKensaOk(state)
	end
)

-- 増援（#181 の PM判断 2026-10-23 00:38「補充へ帰らず、増援が将へ駆けつける」）。両軍で、部隊を失った生存将は補充へ帰らず、
-- 予備兵から出した増援が合流する。増援は出した時から現在兵の内数で、合流で数え直さず、合流する前に倒れた分だけ損耗で減る

test(
	"増援は健在か増援の上忍の軍団の予備兵からだけ、予備兵を超えずに出し、部隊 ID を重ねない（首領・守備の軍団・再起待ち・"
		.. "退場からは出さない）",
	function()
		local state = newState()
		expect(Gundan.zoen(state, "TShuryo", "Z1", 5)).toBe(0)
		expect(Gundan.zoen(state, "ShubiTKyoten", "Z2", 5)).toBe(0)
		expect(Gundan.zoen(state, "TJonin", "TJonin", 5)).toBe(0)
		expect(Gundan.zoen(state, "TJonin", "Z3", 100)).toBe(60)
		expect(Gundan.zoen(state, "TJonin", "Z4", 5)).toBe(0)
		expect(Gundan.zoen(state, "Nai", "Z5", 5)).toBe(0)
		expect(Gundan.gekiha(state, "MJonin", 0, PARAMS)).toBe("Saikimachi")
		expect(Gundan.zoen(state, "MJonin", "Z6", 5)).toBe(0)
		expect(Gundan.ofButai(state, "Z1")).toBe(nil)
		expect(Gundan.ofButai(state, "Z6")).toBe(nil)
		-- 増援の部隊でない部隊は合流させない
		expect(Gundan.gouryu(state, "MShuryo")).toBe(nil)
		expect(Gundan.gouryu(state, "Nai")).toBe(nil)
		expect(Gundan.describe(getOf(state, "TJonin")).zoen).toEqual({ "Z3" })
		expect(Gundan.describe(getOf(state, "TJonin")).zoenHeisu).toBe(60)
		expectKensaOk(state)
	end
)

-- 拠点の兵を帳簿の予備兵から切り離した帳簿（本人 2026-11-14「拠点は無限に兵が出て良い」・2026-11-15「補充兵という概念がない」
-- 「総兵力は拠点の兵士数を入れない形に」）
test("拠点の補充は、切り離さなければ予備兵の分までで、尽きたら足さない", function()
	local state = newState()
	expect(Gundan.kyotenShubi(state, "TKyoten", "Tekigun", "ShubiTKyoten1", 10)).toBe(10)
	expect(getOf(state, "ShubiTKyoten").yobihei).toBe(80)
	Gundan.sonmoYobihei(state, "ShubiTKyoten", 80)
	Gundan.sonmo(state, "ShubiTKyoten1", 6)
	expect(Gundan.kyotenHoju(state, "ShubiTKyoten1", 6)).toBe(0)
	expect(getOf(state, "ShubiTKyoten").musho).toBe(0)
	expectKensaOk(state)
end)
