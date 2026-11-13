--!strict
local Boshu = require("./Boshu")
local Config = require("./Config")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local AREAS: { Boshu.Area } = {
	{ id = "A", x = 0, z = 0, hx = 5, hz = 5 },
	{ id = "B", x = 20, z = 0, hx = 5, hz = 5 },
}

test(
	"募集の旗の既定は、本番のサーバーで有効、Studio のテストで無効（#188、本人 2026-11-12）",
	function()
		expect(Boshu.hata(false)).toBe(Config.Boshu.Yukou)
		expect(Boshu.hata(true)).toBe(Config.Boshu.YukouStudio)
		expect(Config.Boshu.Yukou).toBe(true)
		-- Studio の複数クライアントのテストは移動を断られるので、既定で使わない
		expect(Config.Boshu.YukouStudio).toBe(false)
		expect(Config.Boshu.KiteiJogen >= 1 and Config.Boshu.KiteiJogen <= Config.Party.MaxMembers).toBe(true)
	end
)

test("募集を使うのは、旗が有効な、戦闘のサーバーでないサーバーだけ", function()
	expect(Boshu.yukou(true, false)).toBe(true)
	expect(Boshu.yukou(false, false)).toBe(false)
	-- 戦闘のサーバーは旗が有効でも1サーバー1パーティーのまま（着いた人が自動でパーティーに入る。#187）
	expect(Boshu.yukou(true, true)).toBe(false)
	expect(Boshu.yukou(false, true)).toBe(false)
end)

test("エリアの中に入ったら、そのエリアにいる", function()
	expect(Boshu.tsugi(AREAS, nil, 0, 0)).toBe("A")
	expect(Boshu.tsugi(AREAS, nil, 5, -5)).toBe("A")
	expect(Boshu.tsugi(AREAS, nil, 20, 3)).toBe("B")
	expect(Boshu.tsugi(AREAS, nil, 10, 0)).toBe(nil)
	expect(Boshu.tsugi(AREAS, nil, 0, 5.1)).toBe(nil)
end)

test("出るのは余白の外まで出てから（境界の上で出入りをくり返さない）", function()
	local yohaku = Config.Boshu.DeruYohaku
	expect(Boshu.tsugi(AREAS, "A", 5 + yohaku, 0)).toBe("A")
	expect(Boshu.tsugi(AREAS, "A", 5 + yohaku + 0.1, 0)).toBe(nil)
	-- 外から来た人は、余白の中ではまだ入らない
	expect(Boshu.tsugi(AREAS, nil, 5 + yohaku, 0)).toBe(nil)
end)

test("今のエリアを出て隣のエリアに入っていたら、隣へ移る", function()
	expect(Boshu.tsugi(AREAS, "A", 18, 0)).toBe("B")
end)

test("無くなったエリアにいた人は、今の位置で決め直す", function()
	expect(Boshu.tsugi(AREAS, "C", 0, 0)).toBe("A")
	expect(Boshu.tsugi(AREAS, "C", 10, 0)).toBe(nil)
	expect(Boshu.tsugi({}, "A", 0, 0)).toBe(nil)
end)

test(
	"仮のエリアは、出現位置の前に横一列に並び、出現位置を含まず、互いに重ならない",
	function()
		local kari = Config.Boshu.Kari
		local areas = Boshu.kariAreas(100, 50, 0, -1)
		expect(#areas).toBe(kari.Kazu)
		for index, area in areas do
			expect(area.id).toBe(`Kari{index}`)
			expect(area.z).toBeNear(50 - kari.Kyori, 1e-9)
			expect(Boshu.naka(area, 100, 50, Config.Boshu.DeruYohaku)).toBe(false)
			expect(area.hx).toBe(kari.Hen / 2)
		end
		-- 真ん中のエリアは出現位置の正面
		expect(areas[(kari.Kazu + 1) / 2].x).toBeNear(100, 1e-9)
		for index = 2, #areas do
			local aida = math.abs(areas[index].x - areas[index - 1].x)
			expect(aida).toBeNear(kari.Aida, 1e-9)
			-- 余白を足しても隣と重ならない
			expect(aida > kari.Hen + Config.Boshu.DeruYohaku * 2).toBe(true)
		end
	end
)

test("仮のエリアは出現位置の向きに合わせて回る", function()
	local kari = Config.Boshu.Kari
	local areas = Boshu.kariAreas(0, 0, 1, 0)
	for _, area in areas do
		expect(area.x).toBeNear(kari.Kyori, 1e-9)
	end
end)

test("札は人数と上限", function()
	expect(Boshu.fuda(2, 4)).toBe("2/4")
end)

test(
	"設定人数がそろうまで出撃できない検査は既定で無効（#185。今までの「入った人数で出撃」を変えない）",
	function()
		expect(Config.Boshu.SoroiYukou).toBe(false)
		expect(Boshu.soroiHata()).toBe(Config.Boshu.SoroiYukou)
		expect(Boshu.kiteiJogen(false)).toBe(Config.Boshu.KiteiJogen)
		expect(Boshu.kiteiJogen(true)).toBe(Config.Boshu.SoroiKiteiJogen)
		expect(Config.Boshu.SoroiKiteiJogen >= 1 and Config.Boshu.SoroiKiteiJogen <= Config.Party.MaxMembers).toBe(true)
	end
)

test(
	"新しい組の人数の初期値は、検査の有効・無効のどちらでも 1（#191。本人 2026-11-13）",
	function()
		expect(Boshu.kiteiJogen(false)).toBe(1)
		expect(Boshu.kiteiJogen(true)).toBe(1)
	end
)

test("検査が無効なら、人数が設定人数より少なくても出撃できる", function()
	for jogen = 1, Config.Party.MaxMembers do
		for ninzu = 1, jogen do
			expect(Boshu.ninzuSorou(false, ninzu, jogen)).toBe(true)
		end
	end
end)

test("検査が有効なら、在籍の人数が設定人数と同じときだけ出撃できる", function()
	-- 設定人数 1 は 1 人で出撃できる
	expect(Boshu.ninzuSorou(true, 1, 1)).toBe(true)
	expect(Boshu.ninzuSorou(true, 1, 2)).toBe(false)
	expect(Boshu.ninzuSorou(true, 2, 2)).toBe(true)
	expect(Boshu.ninzuSorou(true, 1, 4)).toBe(false)
	expect(Boshu.ninzuSorou(true, 3, 4)).toBe(false)
	expect(Boshu.ninzuSorou(true, 4, 4)).toBe(true)
end)

test("退出した直後は、立っているエリアにも別のエリアにも入らない", function()
	local machi = Boshu.newMachi()
	expect(Boshu.taishutsu(machi, AREAS, 1, "A", 0, 0)).toBe("A")
	expect(Boshu.machiChu(machi, AREAS, 1, 0, 0)).toBe(true)
	-- 四角の外でも、余白の中ならまだ待つ
	expect(Boshu.machiChu(machi, AREAS, 1, 5 + Config.Boshu.DeruYohaku, 0)).toBe(true)
	expect(machi[1]).toBe("A")
end)

test("余白の外へ一度出たら待ちが解け、入り直せる", function()
	local machi = Boshu.newMachi()
	Boshu.taishutsu(machi, AREAS, 1, "A", 0, 0)
	expect(Boshu.machiChu(machi, AREAS, 1, 5 + Config.Boshu.DeruYohaku + 0.1, 0)).toBe(false)
	expect(machi[1]).toBe(nil)
	-- 戻ってきたら、今までどおりエリアにいる人として決まる
	expect(Boshu.machiChu(machi, AREAS, 1, 0, 0)).toBe(false)
	expect(Boshu.tsugi(AREAS, nil, 0, 0)).toBe("A")
end)

test("余白の外へ出た先が別のエリアなら、そのエリアに入れる", function()
	local machi = Boshu.newMachi()
	Boshu.taishutsu(machi, AREAS, 1, "A", 0, 0)
	expect(Boshu.machiChu(machi, AREAS, 1, 20, 0)).toBe(false)
	expect(Boshu.tsugi(AREAS, nil, 20, 0)).toBe("B")
end)

test(
	"窓口で組に入れた人の退出は、立っているエリアで待つ。どこにも立っていなければ待たない",
	function()
		local machi = Boshu.newMachi()
		expect(Boshu.taishutsu(machi, AREAS, 1, nil, 20, 0)).toBe("B")
		expect(Boshu.machiChu(machi, AREAS, 1, 20, 0)).toBe(true)
		expect(Boshu.taishutsu(machi, AREAS, 2, nil, 10, 0)).toBe(nil)
		expect(Boshu.machiChu(machi, AREAS, 2, 10, 0)).toBe(false)
	end
)

test("退出したときのエリアは、境界の外の余白にいても入れた時のエリア", function()
	local machi = Boshu.newMachi()
	expect(Boshu.taishutsu(machi, AREAS, 1, "A", 6, 0)).toBe("A")
	expect(Boshu.machiChu(machi, AREAS, 1, 6, 0)).toBe(true)
end)

test("入り直し待ちは人ごとで、ほかの人の出入りを変えない", function()
	local machi = Boshu.newMachi()
	Boshu.taishutsu(machi, AREAS, 1, "A", 0, 0)
	expect(Boshu.machiChu(machi, AREAS, 2, 0, 0)).toBe(false)
	expect(Boshu.machiChu(machi, AREAS, 1, 0, 0)).toBe(true)
end)

test("退室した人と、無くなったエリアの入り直し待ちは消える", function()
	local machi = Boshu.newMachi()
	Boshu.taishutsu(machi, AREAS, 1, "A", 0, 0)
	Boshu.machiKesu(machi, 1)
	expect(machi[1]).toBe(nil)
	Boshu.taishutsu(machi, AREAS, 2, "B", 20, 0)
	expect(Boshu.machiChu(machi, { AREAS[1] }, 2, 20, 0)).toBe(false)
	expect(machi[2]).toBe(nil)
end)

test("満員は在籍の人数が上限に届いたとき。人数そろいの検査の旗は見ない", function()
	expect(Boshu.manin(1, 1)).toBe(true)
	expect(Boshu.manin(1, 2)).toBe(false)
	expect(Boshu.manin(2, 2)).toBe(true)
	expect(Boshu.manin(3, 4)).toBe(false)
	expect(Boshu.manin(4, 4)).toBe(true)
end)

test("案内を出すのは定員で断られたときだけ。値は断った組の上限", function()
	expect(Boshu.annaiJogen("Manin", 1)).toBe(1)
	expect(Boshu.annaiJogen("Manin", 4)).toBe(4)
	for _, riyu in { "Shutsugekichu", "Shozokuzumi", "KumiNashi", "BoshuMuko", "JogenFusei" } do
		expect(Boshu.annaiJogen(riyu, 1)).toBe(nil)
	end
	expect(Boshu.annaiJogen(nil, 1)).toBe(nil)
	expect(Boshu.annaiJogen("Manin", nil)).toBe(nil)
end)

test("上限が最大より小さい組だけ、リーダーが人数を増やせると添える", function()
	local saidai = Config.Party.MaxMembers
	for jogen = 1, saidai - 1 do
		local annai, soe = Boshu.annaiText(jogen, saidai)
		expect(annai).toBe("満員です")
		expect(soe).toBe("リーダーが人数を増やせます")
		expect(Boshu.fuyaseru(jogen, saidai)).toBe(true)
	end
	local annai, soe = Boshu.annaiText(saidai, saidai)
	expect(annai).toBe("満員です")
	expect(soe).toBe(nil)
	expect(Boshu.fuyaseru(saidai, saidai)).toBe(false)
end)

test("案内は、出したエリアの余白の外へ出るまで残す", function()
	local yohaku = Config.Boshu.DeruYohaku
	expect(Boshu.annaiNokoru(AREAS, "A", 0, 0)).toBe(true)
	expect(Boshu.annaiNokoru(AREAS, "A", AREAS[1].hx + yohaku, 0)).toBe(true)
	expect(Boshu.annaiNokoru(AREAS, "A", AREAS[1].hx + yohaku + 0.1, 0)).toBe(false)
	expect(Boshu.annaiNokoru(AREAS, nil, 0, 0)).toBe(false)
	expect(Boshu.annaiNokoru(AREAS, "Nai", 0, 0)).toBe(false)
end)
