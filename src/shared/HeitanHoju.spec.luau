--!strict
local Config = require("./Config")
local HeitanHoju = require("./HeitanHoju")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- Config.luau の値を調整してもテストが揺れないよう、値を固定する
local PARAMS: HeitanHoju.Params = {
	Enabled = true,
	SentoKyori = 80,
	MukiKyori = 30,
	OugiKakudo = 60,
	YokoKakudo = 110,
	MichiMin = 40,
	MichiMax = 160,
	MichiKizami = 20,
	MichiHaba = 6,
	MichiMagari = 1.3,
	MichiTameshi = 2,
	KawariMinKyori = 25,
	MichiKankaku = 1,
	KirokuMax = 3,
}

local function near(a: number, b: number): boolean
	return math.abs(a - b) < 1e-6
end

local function item(bunrui: HeitanHoju.Bunrui, butai: string, gawa: HeitanHoju.Gawa?): HeitanHoju.Item
	return {
		byo = 0,
		butai = butai,
		bunrui = bunrui,
		kind = "Wide",
		koho = "Ougi",
		gawa = gawa,
		kyori = 20,
		mie = false,
	}
end

test("HeitanHoju: 切り分け", function()
	local function bunrui(input: { [string]: any }): HeitanHoju.Bunrui
		return HeitanHoju.bunruiOf({
			gun = input.gun or "Tekigun",
			jonin = input.jonin,
			zoen = input.zoen,
			shubi = input.shubi == true,
			kyori = input.kyori,
		}, PARAMS)
	end
	-- 敵将の部隊はメンバーが SentoKyori の内なら戦闘中、外なら通常の個体化。メンバーがいなければ戦闘中でない
	expect(bunrui({ jonin = "Teki1", kyori = 80 })).toBe("Sho")
	expect(bunrui({ jonin = "Teki1", kyori = 81 })).toBe("Tsujo")
	expect(bunrui({ jonin = "Teki1" })).toBe("Tsujo")
	-- 率いる上忍がいれば、防衛の部隊（守備の印つき）も敵将の部隊
	expect(bunrui({ jonin = "Teki1", shubi = true, kyori = 10 })).toBe("Sho")
	-- 増援は将の印で分ける。近さによらない
	expect(bunrui({ zoen = "Teki1", kyori = 500 })).toBe("Zoen")
	-- 拠点の守備と、将を失った部隊は変えない
	expect(bunrui({ shubi = true, kyori = 10 })).toBe("Shubi")
	expect(bunrui({ kyori = 10 })).toBe("Hoka")
	-- 味方軍は将の部隊でも増援でも変えない
	expect(bunrui({ gun = "Mikatagun", jonin = "Mikata1", kyori = 10 })).toBe("Mikata")
	expect(bunrui({ gun = "Mikatagun", zoen = "Mikata1", kyori = 10 })).toBe("Mikata")
end)

test("HeitanHoju: 候補を試す順", function()
	expect(HeitanHoju.junOf("Sho", 0)).toEqual({ "OugiNear", "OugiWide", "Yoko", "Michi", "Kawari" })
	-- 兵站の道が無ければ（孤立など）全周の視界の外だけ
	expect(HeitanHoju.junOf("Sho", nil)).toEqual({ "Kawari" })
	-- 増援は道の上を走るので Michi を持たず、今までの煙玉を扇の中で使う
	expect(HeitanHoju.junOf("Zoen", 0)).toEqual({ "OugiNear", "OugiWide", "Kemuri", "Kawari" })
	-- 向きの無い増援と、ほかの分類は今までのまま
	expect(HeitanHoju.junOf("Zoen", nil)).toBe(nil)
	for _, bunrui: HeitanHoju.Bunrui in { "Tsujo", "Shubi", "Hoka", "Mikata" } do
		expect(HeitanHoju.junOf(bunrui, 0)).toBe(nil)
	end
end)

test("HeitanHoju: 道の上の点と兵站の側の向き", function()
	local michi = { { x = 0, z = 0 }, { x = 0, z = 20 }, { x = 40, z = 20 } }
	local ten = HeitanHoju.tenOf(michi, 30) :: HeitanHoju.Point
	expect(ten.x).toBe(10)
	expect(ten.z).toBe(20)
	expect(HeitanHoju.tenOf(michi, 61)).toBe(nil)
	-- 30 進んだ点 (10, 20) への向き。最初の折れた先まで見る
	expect(near(HeitanHoju.mukiOf(michi, PARAMS) :: number, math.atan2(20, 10))).toBe(true)
	-- 道が短ければ道の終わりへ
	expect(near(HeitanHoju.mukiOf({ { x = 0, z = 0 }, { x = 5, z = 0 } }, PARAMS) :: number, 0)).toBe(true)
	-- 道が無い（将が道の終わりにいる）
	expect(HeitanHoju.mukiOf({ { x = 0, z = 0 } }, PARAMS)).toBe(nil)
	expect(HeitanHoju.mukiOf({ { x = 0, z = 0 }, { x = 0.5, z = 0 } }, PARAMS)).toBe(nil)
end)

test("HeitanHoju: 増援の来た側の向き", function()
	local position = { x = 10, z = 0 }
	-- 次の点の反対
	expect(near(HeitanHoju.ushiroOf(position, { x = 0, z = 0 }, nil) :: number, 0)).toBe(true)
	-- 止まっていれば将の反対
	expect(near(HeitanHoju.ushiroOf(position, nil, { x = 10, z = 20 }) :: number, math.atan2(-20, 0))).toBe(true)
	-- 次の点に着いたところなら将の反対
	expect(near(HeitanHoju.ushiroOf(position, position, { x = 0, z = 0 }) :: number, 0)).toBe(true)
	expect(HeitanHoju.ushiroOf(position, position, position)).toBe(nil)
	expect(HeitanHoju.ushiroOf(position, nil, nil)).toBe(nil)
end)

test("HeitanHoju: 扇の中の向きと差", function()
	local ougi = HeitanHoju.ougiOf(math.pi / 2, 0, 60)
	for _, u in { 0, 0.3, 1 } do
		for _, v in { 0, 0.49, 0.5, 1 } do
			expect(HeitanHoju.saOf(HeitanHoju.kakudoOf(ougi, u, v), math.pi / 2) <= 60 + 1e-6).toBe(true)
		end
	end
	-- 外側の範囲は扇に入らない
	local yoko = HeitanHoju.ougiOf(math.pi / 2, 60, 110)
	for _, u in { 0, 0.5, 1 } do
		for _, v in { 0, 1 } do
			local sa = HeitanHoju.saOf(HeitanHoju.kakudoOf(yoko, u, v), math.pi / 2)
			expect(sa >= 60 - 1e-6 and sa <= 110 + 1e-6).toBe(true)
		end
	end
	-- 左右の両方に出る
	expect(HeitanHoju.kakudoOf(ougi, 1, 0) > math.pi / 2).toBe(true)
	expect(HeitanHoju.kakudoOf(ougi, 1, 1) < math.pi / 2).toBe(true)
	-- 差は1周をまたいでも 0〜180
	expect(near(HeitanHoju.saOf(math.rad(350), math.rad(10)), 20)).toBe(true)
	expect(near(HeitanHoju.saOf(0, math.pi), 180)).toBe(true)
	expect(near(HeitanHoju.saOf(-math.pi / 2, math.pi), 90)).toBe(true)
	expect(HeitanHoju.gawaOf(60, PARAMS)).toBe("Heitan")
	expect(HeitanHoju.gawaOf(61, PARAMS)).toBe("Yoko")
	expect(HeitanHoju.gawaOf(110, PARAMS)).toBe("Yoko")
	expect(HeitanHoju.gawaOf(111, PARAMS)).toBe("Hantai")
end)

test("HeitanHoju: 方位は北から時計回り", function()
	local o = { x = 0, z = 0 }
	expect(near(HeitanHoju.hoiOf(o, { x = 0, z = -1 }), 0)).toBe(true)
	expect(near(HeitanHoju.hoiOf(o, { x = 1, z = 0 }), 90)).toBe(true)
	expect(near(HeitanHoju.hoiOf(o, { x = 0, z = 1 }), 180)).toBe(true)
	expect(near(HeitanHoju.hoiOf(o, { x = -1, z = 0 }), 270)).toBe(true)
end)

test("HeitanHoju: 道の上の候補", function()
	-- まっすぐの道は MichiMin から MichiKizami ごとに道の終わりまで
	local koho = HeitanHoju.michiKoho({ { x = 0, z = 0 }, { x = 100, z = 0 } }, PARAMS)
	expect(#koho).toBe(4)
	expect(koho[1].michinori).toBe(40)
	expect(koho[1].x).toBe(40)
	expect(koho[4].michinori).toBe(100)
	-- MichiMax より先は出さない
	expect(#HeitanHoju.michiKoho({ { x = 0, z = 0 }, { x = 500, z = 0 } }, PARAMS)).toBe(7)
	-- 折れ曲がって将に戻る道の先（道のりがまっすぐの距離の 1.3 倍より長い）は出さない
	local magari = HeitanHoju.michiKoho({ { x = 0, z = 0 }, { x = 60, z = 0 }, { x = 0, z = 1 } }, PARAMS)
	expect(#magari).toBe(2)
	expect(magari[2].michinori).toBe(60)
	-- MichiMin より短い道と、道が無いときは候補なし
	expect(#HeitanHoju.michiKoho({ { x = 0, z = 0 }, { x = 30, z = 0 } }, PARAMS)).toBe(0)
	expect(#HeitanHoju.michiKoho({ { x = 0, z = 0 } }, PARAMS)).toBe(0)
end)

test("HeitanHoju: 記録", function()
	local kiroku = HeitanHoju.newKiroku()
	for index = 1, 4 do
		HeitanHoju.tsuika(kiroku, item("Sho", `B{index}`, "Heitan"), PARAMS)
	end
	-- 一覧は上限まで、古いものから消える。数は消えない
	expect(#kiroku.list).toBe(3)
	expect(kiroku.list[1].butai).toBe("B2")
	expect(kiroku.kind.Sho.Wide).toBe(4)
	expect(kiroku.koho.Sho.Ougi).toBe(4)
	expect(kiroku.gawa.Sho.Heitan).toBe(4)
	-- 味方軍は数えるだけ。側が無ければ側を数えない
	HeitanHoju.tsuika(kiroku, item("Mikata", "M", nil), PARAMS)
	expect(#kiroku.list).toBe(3)
	expect(kiroku.list[3].butai).toBe("B4")
	expect(kiroku.kind.Mikata.Wide).toBe(1)
	expect(kiroku.gawa.Mikata).toBe(nil)
	HeitanHoju.miokuru(kiroku, "Sho", 2)
	HeitanHoju.miokuru(kiroku, "Sho", 0)
	HeitanHoju.miokuru(kiroku, "Sho", 3)
	expect(kiroku.miokuri.Sho).toBe(5)
end)

test("HeitanHoju: Config の値の関係", function()
	local p = Config.HeitanHoju
	-- 扇は全周より狭く、広げても反対の側を残す（囲みを消さないが、背後へは出さない）
	expect(p.OugiKakudo < p.YokoKakudo).toBe(true)
	expect(p.YokoKakudo < 180).toBe(true)
	-- 戦闘中の距離は敵の体が狙う距離と同じ
	expect(p.SentoKyori).toBe(Config.EnemyAI.AggroRange)
	-- 道の上の候補は輪の外から始まり、メンバーから PopDistance より遠い点まで届く
	expect(p.MichiMin >= Config.GeninKotai.WideSpread).toBe(true)
	expect(p.MichiMax > Config.GeninKotai.PopDistance).toBe(true)
	-- 代わりの全周は、空待ちの煙玉より目の前に出さない
	expect(p.KawariMinKyori > Config.GeninKotai.KaramachiMinDistance).toBe(true)
	expect(p.KawariMinKyori < Config.GeninKotai.WideSpread).toBe(true)
end)
