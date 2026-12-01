--!strict
local Config = require("./Config")
local Haichi = require("./Haichi")
local Kosen = require("./Kosen")
local Shiki = require("./Shiki")
local Stages = require("./Stages")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- Config.luau の値を調整してもテストが揺れないよう、計算の引数を固定する
local PARAMS: Shiki.Params = {
	Initial = 50,
	-- 今までのテストは、ステージで替えない形（どのステージもどの軍も Initial）で確かめる。ステージの値は SHOKI で確かめる
	StageInitial = {},
	Min = 0,
	Max = 100,
	-- 今までのテストは、下がる量に倍率の掛からない形（どちらの軍も 1）で確かめる。倍率は HANGEN で確かめる
	SageBairitsu = { Mikatagun = 1, Tekigun = 1 },
	Radius = 100,
	Duration = 60,
	Dekigoto = {
		JoninGekiha = { Gun = 5, Butai = 20 },
		KyotenKanraku = { Gun = 10, Butai = 30 },
		Hikei = { Gun = 2, Butai = 10 },
	},
	TochakuBairitsu = 1.5,
}

-- 敵軍の下がる量だけを半分にした引数（#233。Config.luau の Shiki 節の SageBairitsu と同じ形）
local HANGEN: Shiki.Params = table.clone(PARAMS)
HANGEN.SageBairitsu = { Mikatagun = 1, Tekigun = 0.5 }

-- ステージ A の敵軍だけ開始時の士気を替えた引数（#235。Config.luau の Shiki 節の StageInitial と同じ形）
local SHOKI: Shiki.Params = table.clone(PARAMS)
SHOKI.StageInitial = { A = { Tekigun = 60 }, Takai = { Mikatagun = 300, Tekigun = -20 } }

local KOSEN_PARAMS: Kosen.Params = {
	StartDistance = 30,
	Zensenhaba = 10,
	ReserveWeight = 0.5,
	ShikiEffect = 0.01,
	ShikiHoseiMin = 0.5,
	ShikiHoseiMax = 1.5,
	LossRate = 0.1,
	MaxStep = 0.5,
	GunStrength = { Mikatagun = 1, Tekigun = 1 },
	JoninPower = 0.5,
	JoninShikiThreshold = 20,
}

local function dekigoto(kind: Shiki.Kind, gun: "Mikatagun" | "Tekigun", x: number, z: number, at: number)
	return { kind = kind, gun = gun, position = { x = x, z = z }, at = at } :: Shiki.Dekigoto
end

local function butai(gun: "Mikatagun" | "Tekigun", x: number, z: number, shikiHosei: number?): Shiki.ButaiInput
	return { gun = gun, position = { x = x, z = z }, shikiHosei = shikiHosei or 0 }
end

test("出来事が無ければ、部隊の士気は軍全体の士気と同じ", function()
	local gun = Shiki.newGun(PARAMS)
	expect(gun).toEqual({ Mikatagun = 50, Tekigun = 50 })
	expect(Shiki.ofButai(gun, butai("Mikatagun", 0, 0), {}, 0, PARAMS)).toBe(50)
	expect(Shiki.ofButai(gun, butai("Tekigun", 0, 0, -15), {}, 0, PARAMS)).toBe(35)
end)

test("大喝で動揺している部隊は、動揺の下げ幅だけ士気が下がる", function()
	local gun = Shiki.newGun(PARAMS)
	local shaken = butai("Tekigun", 0, 0, -15)
	shaken.doyo = 15
	expect(Shiki.ofButai(gun, shaken, {}, 0, PARAMS)).toBe(20)
	shaken.doyo = 100
	expect(Shiki.ofButai(gun, shaken, {}, 0, PARAMS)).toBe(0)
	shaken.doyo = nil
	expect(Shiki.ofButai(gun, shaken, {}, 0, PARAMS)).toBe(35)
end)

test("出来事の補正は近くの部隊だけにかかり、距離が離れるほど小さい", function()
	local gun = Shiki.newGun(PARAMS)
	local list = { dekigoto("JoninGekiha", "Mikatagun", 0, 0, 0) }
	expect(Shiki.ofButai(gun, butai("Mikatagun", 0, 0), list, 0, PARAMS)).toBe(70)
	expect(Shiki.ofButai(gun, butai("Mikatagun", 50, 0), list, 0, PARAMS)).toBe(60)
	expect(Shiki.ofButai(gun, butai("Mikatagun", 0, 100), list, 0, PARAMS)).toBe(50)
	expect(Shiki.ofButai(gun, butai("Mikatagun", 300, 300), list, 0, PARAMS)).toBe(50)
end)

test("得をする軍の部隊は上がり、相手の軍の部隊は下がる", function()
	local gun = Shiki.newGun(PARAMS)
	local list = { dekigoto("KyotenKanraku", "Tekigun", 0, 0, 0) }
	expect(Shiki.ofButai(gun, butai("Tekigun", 0, 0), list, 0, PARAMS)).toBe(80)
	expect(Shiki.ofButai(gun, butai("Mikatagun", 0, 0), list, 0, PARAMS)).toBe(20)
end)

test("出来事の補正は時間で小さくなり、Duration 秒で消える", function()
	local gun = Shiki.newGun(PARAMS)
	local list = { dekigoto("JoninGekiha", "Mikatagun", 0, 0, 10) }
	expect(Shiki.ofButai(gun, butai("Mikatagun", 0, 0), list, 10, PARAMS)).toBe(70)
	expect(Shiki.ofButai(gun, butai("Mikatagun", 0, 0), list, 40, PARAMS)).toBe(60)
	expect(Shiki.ofButai(gun, butai("Mikatagun", 0, 0), list, 70, PARAMS)).toBe(50)
	expect(Shiki.ofButai(gun, butai("Mikatagun", 0, 0), list, 100, PARAMS)).toBe(50)
end)

test("出来事の補正は足し合わせ、部隊の士気は上限と下限で止まる", function()
	local gun = Shiki.newGun(PARAMS)
	local list = {
		dekigoto("KyotenKanraku", "Mikatagun", 0, 0, 0),
		dekigoto("KyotenKanraku", "Mikatagun", 0, 0, 0),
		dekigoto("JoninGekiha", "Mikatagun", 0, 0, 0),
	}
	expect(Shiki.ofButai(gun, butai("Mikatagun", 0, 0), list, 0, PARAMS)).toBe(100)
	expect(Shiki.ofButai(gun, butai("Tekigun", 0, 0), list, 0, PARAMS)).toBe(0)
	local one = { dekigoto("KyotenKanraku", "Mikatagun", 0, 0, 0) }
	expect(Shiki.ofButai(gun, butai("Mikatagun", 0, 0, 10), one, 0, PARAMS)).toBe(90)
end)

test(
	"軍全体の士気は、得をする軍が上がり相手の軍が下がって、上限と下限で止まる",
	function()
		local gun = Shiki.newGun(PARAMS)
		Shiki.applyToGun(gun, "KyotenKanraku", "Mikatagun", PARAMS)
		expect(gun).toEqual({ Mikatagun = 60, Tekigun = 40 })
		Shiki.applyToGun(gun, "Hikei", "Tekigun", PARAMS)
		expect(gun).toEqual({ Mikatagun = 58, Tekigun = 42 })
		for _ = 1, 10 do
			Shiki.applyToGun(gun, "KyotenKanraku", "Mikatagun", PARAMS)
		end
		expect(gun).toEqual({ Mikatagun = 100, Tekigun = 0 })
	end
)

test(
	"下がる量には下がる側の軍の倍率を掛ける。敵軍は半分、味方軍は同じで、下げない量には掛けない",
	function()
		expect(Shiki.sageRyo("Tekigun", 15, HANGEN)).toBe(7.5)
		expect(Shiki.sageRyo("Mikatagun", 15, HANGEN)).toBe(15)
		expect(Shiki.sageRyo("Tekigun", 0, HANGEN)).toBe(0)
		expect(Shiki.sageRyo("Tekigun", -10, HANGEN)).toBe(-10)
		-- Config.luau の値（本人の依頼 2026-12-01。敵軍の落ち方を全ステージ半分）
		expect(Shiki.sageRyo("Tekigun", 10)).toBe(5)
		expect(Shiki.sageRyo("Mikatagun", 10)).toBe(10)
	end
)

test(
	"軍全体の士気は、敵軍の下がる量だけが半分になる。上がる量と味方軍の下がる量は変わらない",
	function()
		-- 味方軍が得をする出来事: 味方軍 +10、敵軍は 10 の半分だけ下がる
		local gun = Shiki.newGun(HANGEN)
		Shiki.applyToGun(gun, "KyotenKanraku", "Mikatagun", HANGEN)
		expect(gun).toEqual({ Mikatagun = 60, Tekigun = 45 })
		-- 敵軍が得をする出来事: 敵軍 +10、味方軍は 10 そのまま下がる
		gun = Shiki.newGun(HANGEN)
		Shiki.applyToGun(gun, "KyotenKanraku", "Tekigun", HANGEN)
		expect(gun).toEqual({ Mikatagun = 40, Tekigun = 60 })
		-- 出来事の種類では分けない（どの種類も同じ倍率）
		for _, kind in Shiki.kinds do
			local ryo = HANGEN.Dekigoto[kind].Gun
			local kakunin = Shiki.newGun(HANGEN)
			Shiki.applyToGun(kakunin, kind, "Mikatagun", HANGEN)
			expect(kakunin).toEqual({ Mikatagun = 50 + ryo, Tekigun = 50 - ryo / 2 })
		end
	end
)

test(
	"部隊の出来事の補正は、敵軍の部隊を下げる量だけが半分になる。上げる量と味方軍の部隊を下げる量は変わらない",
	function()
		local gun = Shiki.newGun(HANGEN)
		local mikataToku = { dekigoto("KyotenKanraku", "Mikatagun", 0, 0, 0) }
		expect(Shiki.hosei(mikataToku[1], "Tekigun", { x = 0, z = 0 }, 0, HANGEN)).toBe(-15)
		expect(Shiki.hosei(mikataToku[1], "Mikatagun", { x = 0, z = 0 }, 0, HANGEN)).toBe(30)
		expect(Shiki.ofButai(gun, butai("Tekigun", 0, 0), mikataToku, 0, HANGEN)).toBe(35)
		expect(Shiki.ofButai(gun, butai("Mikatagun", 0, 0), mikataToku, 0, HANGEN)).toBe(80)
		-- 距離と時間で減った後の量にも同じ倍率（半分の距離で 15 の半分）
		expect(Shiki.ofButai(gun, butai("Tekigun", 50, 0), mikataToku, 0, HANGEN)).toBe(42.5)
		expect(Shiki.ofButai(gun, butai("Tekigun", 0, 0), mikataToku, 30, HANGEN)).toBe(42.5)
		local tekiToku = { dekigoto("KyotenKanraku", "Tekigun", 0, 0, 0) }
		expect(Shiki.ofButai(gun, butai("Tekigun", 0, 0), tekiToku, 0, HANGEN)).toBe(80)
		expect(Shiki.ofButai(gun, butai("Mikatagun", 0, 0), tekiToku, 0, HANGEN)).toBe(20)
	end
)

test(
	"開始時の士気はステージと軍から引く。書いていないステージ・軍・ステージなしは Initial で、下限と上限に収める",
	function()
		expect(Shiki.shokiOf("A", "Tekigun", SHOKI)).toBe(60)
		expect(Shiki.shokiOf("A", "Mikatagun", SHOKI)).toBe(50)
		expect(Shiki.shokiOf("B", "Tekigun", SHOKI)).toBe(50)
		expect(Shiki.shokiOf("B", "Mikatagun", SHOKI)).toBe(50)
		expect(Shiki.shokiOf(nil, "Tekigun", SHOKI)).toBe(50)
		expect(Shiki.shokiOf("Takai", "Mikatagun", SHOKI)).toBe(100)
		expect(Shiki.shokiOf("Takai", "Tekigun", SHOKI)).toBe(0)
		-- 軍全体の初期化も同じ関数を通る
		expect(Shiki.newGun(SHOKI, "A")).toEqual({ Mikatagun = 50, Tekigun = 60 })
		expect(Shiki.newGun(SHOKI, "B")).toEqual({ Mikatagun = 50, Tekigun = 50 })
		expect(Shiki.newGun(SHOKI)).toEqual({ Mikatagun = 50, Tekigun = 50 })
		-- 部隊の士気は軍全体の値から求めるので、開始時の部隊も、途中で足した部隊（補正 0）も同じ値から始まる
		local gun = Shiki.newGun(SHOKI, "A")
		expect(Shiki.ofButai(gun, butai("Tekigun", 0, 0), {}, 0, SHOKI)).toBe(60)
		expect(Shiki.ofButai(gun, butai("Mikatagun", 0, 0), {}, 0, SHOKI)).toBe(50)
	end
)

test(
	"Config.luau の開始時の士気は、伊賀2（Iga2Shin）の敵軍だけ 60 で、味方軍とほかのステージは 50（本人の依頼 2026-12-01）",
	function()
		expect(Config.Shiki.Initial).toBe(50)
		expect(Shiki.newGun(nil, "Iga2Shin")).toEqual({ Mikatagun = 50, Tekigun = 60 })
		expect(Shiki.newGun()).toEqual({ Mikatagun = 50, Tekigun = 50 })
		-- 配置のあるステージを全部見る（書いていないステージは 50）
		local mita = 0
		for _, stageId in { "Iga1", "Iga1Haiboku", "Iga1Gundan", "Iga2Shin", "Test" } do
			expect(Stages.get(stageId) ~= nil).toBe(true)
			expect(Haichi.get(stageId) ~= nil).toBe(true)
			mita += 1
			if stageId ~= "Iga2Shin" then
				expect(Shiki.newGun(nil, stageId)).toEqual({ Mikatagun = 50, Tekigun = 50 })
			end
		end
		expect(mita).toBe(5)
		-- 表のステージ ID と軍の名前は実在し、値は下限から上限まで（書き間違いは Initial に落ちて気づけないので、ここで止める）
		for stageId, guns in Config.Shiki.StageInitial do
			expect(Stages.get(stageId) ~= nil).toBe(true)
			for gun, value in guns do
				expect(gun == "Mikatagun" or gun == "Tekigun").toBe(true)
				expect(value >= Config.Shiki.Min and value <= Config.Shiki.Max).toBe(true)
			end
		end
	end
)

test("補正の消えた出来事だけを一覧から外す", function()
	local list = {
		dekigoto("JoninGekiha", "Mikatagun", 0, 0, 0),
		dekigoto("Hikei", "Tekigun", 0, 0, 30),
		dekigoto("KyotenKanraku", "Mikatagun", 0, 0, 50),
	}
	expect(Shiki.prune(list, 59, PARAMS)).toBe(0)
	expect(#list).toBe(3)
	expect(Shiki.prune(list, 95, PARAMS)).toBe(2)
	expect(#list).toBe(1)
	expect(list[1].kind).toBe("KyotenKanraku")
end)

test("出来事の種類を見分ける", function()
	for _, kind in Shiki.kinds do
		expect(Shiki.isKind(kind)).toBe(true)
	end
	expect(Shiki.isKind("Gekiha")).toBe(false)
	expect(Shiki.isKind(nil)).toBe(false)
end)

test("出来事で士気の差が付くと、交戦の損害が変わる", function()
	local gun = Shiki.newGun(PARAMS)
	local mikata = butai("Mikatagun", 0, 0)
	local teki = butai("Tekigun", 20, 0)
	local function fight(list: { Shiki.Dekigoto }): Kosen.Result
		local a = { heisu = 30, shiki = Shiki.ofButai(gun, mikata, list, 0, PARAMS) }
		local b = { heisu = 30, shiki = Shiki.ofButai(gun, teki, list, 0, PARAMS) }
		return Kosen.step(a, b, 10, KOSEN_PARAMS)
	end
	local even = fight({})
	expect(even.a.loss).toBe(even.b.loss)
	local boosted = fight({ dekigoto("JoninGekiha", "Mikatagun", 10, 0, 0) })
	expect(boosted.a.loss < even.a.loss).toBe(true)
	expect(boosted.b.loss > even.b.loss).toBe(true)
	expect(boosted.a.loss < boosted.b.loss).toBe(true)
end)

-- 途中で着いた将の鼓舞（#184 の PM判断追記 2026-11-10）。敵軍の軍全体の士気を value にして1回掛けた結果
local function kobuOf(value: number): (Shiki.Kobu?, Shiki.GunShiki)
	local gun = Shiki.newGun(PARAMS)
	gun.Tekigun = value
	return Shiki.tochakuKobu(Shiki.newKobu(), gun, "Tekigun", true, PARAMS), gun
end

test(
	"途中で着いた将の鼓舞は、その軍の軍全体の士気を 1.5 倍にする（上限を超えた分は切り捨てる）",
	function()
		for _, case in { { 50, 75 }, { 60, 90 }, { 80, 100 }, { 55, 82.5 } } do
			local kobu, gun = kobuOf(case[1])
			expect(kobu).toEqual({ gun = "Tekigun", mae = case[1], ato = case[2], yosu = "Josho" })
			expect(gun.Tekigun).toBe(case[2])
			-- 相手の軍（味方軍）の士気は変えない
			expect(gun.Mikatagun).toBe(50)
		end
	end
)

test(
	"鼓舞で値が増えなければ上昇としない（上限のままは最高潮、0 のままは変わらず）",
	function()
		local saikocho, gun = kobuOf(100)
		expect(saikocho).toEqual({ gun = "Tekigun", mae = 100, ato = 100, yosu = "Saikocho" })
		expect(gun.Tekigun).toBe(100)
		local kawarazu, zero = kobuOf(0)
		expect(kawarazu).toEqual({ gun = "Tekigun", mae = 0, ato = 0, yosu = "Kawarazu" })
		expect(zero.Tekigun).toBe(0)
	end
)

test(
	"鼓舞は軍全体の値にだけ掛け、部隊の士気は近隣の補正と動揺を足し引きする式のまま追従する",
	function()
		local gun = Shiki.newGun(PARAMS)
		gun.Tekigun = 60
		-- 率いる上忍を失い（-15）、大喝で動揺し（-10）、足元で味方軍に拠点を取られた（-30）敵軍の部隊
		local teki: Shiki.ButaiInput = { gun = "Tekigun", position = { x = 0, z = 0 }, shikiHosei = -15, doyo = 10 }
		local mikata = butai("Mikatagun", 0, 0)
		local list = { dekigoto("KyotenKanraku", "Mikatagun", 0, 0, 0) }
		expect(Shiki.ofButai(gun, teki, list, 0, PARAMS)).toBe(5)
		expect(Shiki.ofButai(gun, mikata, list, 0, PARAMS)).toBe(80)
		Shiki.tochakuKobu(Shiki.newKobu(), gun, "Tekigun", true, PARAMS)
		expect(gun.Tekigun).toBe(90)
		-- 部隊は軍全体の上がった分（+30）だけ上がる。部隊の値（5）に 1.5 を掛けた 7.5 にも、二重に掛けた値にもならない
		expect(Shiki.ofButai(gun, teki, list, 0, PARAMS)).toBe(35)
		-- 補正が消えた後も、軍全体の値からの式のまま
		expect(Shiki.ofButai(gun, teki, list, 60, PARAMS)).toBe(65)
		-- 味方軍の部隊は変わらない
		expect(Shiki.ofButai(gun, mikata, list, 0, PARAMS)).toBe(80)
	end
)

test(
	"到着を起こした拠点の陥落・上忍の撃破の士気の上下を先に済ませてから、鼓舞を掛ける",
	function()
		-- 敵本陣の隣の拠点の陥落（味方軍が得をする。敵軍 50 → 40）の後に掛けて 60
		local kanraku = Shiki.newGun(PARAMS)
		Shiki.applyToGun(kanraku, "KyotenKanraku", "Mikatagun", PARAMS)
		local a = Shiki.tochakuKobu(Shiki.newKobu(), kanraku, "Tekigun", true, PARAMS)
		expect(a).toEqual({ gun = "Tekigun", mae = 40, ato = 60, yosu = "Josho" })
		expect(kanraku).toEqual({ Mikatagun = 60, Tekigun = 60 })
		-- アウンの撃破（敵軍 50 → 45）の後に掛けて 67.5
		local gekiha = Shiki.newGun(PARAMS)
		Shiki.applyToGun(gekiha, "JoninGekiha", "Mikatagun", PARAMS)
		local b = Shiki.tochakuKobu(Shiki.newKobu(), gekiha, "Tekigun", true, PARAMS)
		expect(b).toEqual({ gun = "Tekigun", mae = 45, ato = 67.5, yosu = "Josho" })
		-- 逆の順（掛けてから下げる）は別の値になるので、順はサーバーが守る
		local gyaku = Shiki.newGun(PARAMS)
		Shiki.tochakuKobu(Shiki.newKobu(), gyaku, "Tekigun", true, PARAMS)
		Shiki.applyToGun(gyaku, "KyotenKanraku", "Mikatagun", PARAMS)
		expect(gyaku.Tekigun).toBe(65)
	end
)

test(
	"鼓舞は出撃ごとに1回だけ。到着の条件が同時に2つ起きても重ねず、その後は通常の上下に従う",
	function()
		local jotai = Shiki.newKobu()
		local gun = Shiki.newGun(PARAMS)
		expect(Shiki.tochakuKobu(jotai, gun, "Tekigun", true, PARAMS) ~= nil).toBe(true)
		expect(jotai.zumi).toBe(true)
		-- 同じ瞬間の2つ目の条件・再実体化・再接近・再送
		expect(Shiki.tochakuKobu(jotai, gun, "Tekigun", true, PARAMS)).toBe(nil)
		expect(Shiki.tochakuKobu(jotai, gun, "Tekigun", true, PARAMS)).toBe(nil)
		expect(gun).toEqual({ Mikatagun = 50, Tekigun = 75 })
		-- 掛け直さない。後の出来事は足し引きだけ
		Shiki.applyToGun(gun, "JoninGekiha", "Mikatagun", PARAMS)
		expect(gun).toEqual({ Mikatagun = 55, Tekigun = 70 })
		Shiki.applyToGun(gun, "Hikei", "Tekigun", PARAMS)
		expect(gun).toEqual({ Mikatagun = 53, Tekigun = 72 })
	end
)

test(
	"決着の後（戦闘のフェーズの外）は鼓舞を掛けず、済ませたことにもしない",
	function()
		local jotai = Shiki.newKobu()
		local gun = Shiki.newGun(PARAMS)
		expect(Shiki.tochakuKobu(jotai, gun, "Tekigun", false, PARAMS)).toBe(nil)
		expect(gun).toEqual({ Mikatagun = 50, Tekigun = 50 })
		expect(jotai.zumi).toBe(false)
	end
)

test(
	"新しい出撃では、士気も鼓舞を済ませた記憶も開始時に戻り、また1回だけ掛かる",
	function()
		local jotai = Shiki.newKobu()
		local gun = Shiki.newGun(PARAMS)
		Shiki.tochakuKobu(jotai, gun, "Tekigun", true, PARAMS)
		expect(gun.Tekigun).toBe(75)
		-- 再出撃（ShikiService の reset）
		jotai = Shiki.newKobu()
		gun = Shiki.newGun(PARAMS)
		expect(gun).toEqual({ Mikatagun = 50, Tekigun = 50 })
		expect(jotai.zumi).toBe(false)
		local kobu = Shiki.tochakuKobu(jotai, gun, "Tekigun", true, PARAMS)
		expect(kobu).toEqual({ gun = "Tekigun", mae = 50, ato = 75, yosu = "Josho" })
		expect(Shiki.tochakuKobu(jotai, gun, "Tekigun", true, PARAMS)).toBe(nil)
	end
)

test(
	"段の効果の士気の上昇は、その軍だけを上げて相手の軍は下げず、上限に収める（#202）",
	function()
		local gun = Shiki.newGun(PARAMS)
		expect(Shiki.ageru(gun, "Tekigun", 30, PARAMS)).toEqual({ gun = "Tekigun", mae = 50, ato = 80, yosu = "Josho" })
		expect(gun).toEqual({ Mikatagun = 50, Tekigun = 80 })
		-- 上限を超えた分は切り捨てる。上限のままなら最高潮
		expect(Shiki.ageru(gun, "Tekigun", 30, PARAMS)).toEqual({ gun = "Tekigun", mae = 80, ato = 100, yosu = "Josho" })
		expect(Shiki.ageru(gun, "Tekigun", 30, PARAMS).yosu).toBe("Saikocho")
		expect(gun.Mikatagun).toBe(50)
		-- 足す量が 0 なら変わらない
		expect(Shiki.ageru(Shiki.newGun(PARAMS), "Tekigun", 0, PARAMS).yosu).toBe("Kawarazu")
	end
)
