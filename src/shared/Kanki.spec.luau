--!strict
local Config = require("./Config")
local Kanki = require("./Kanki")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local function params(hajime: number, nagasa: number, fade: number): Config.KankiBamen
	return { Hajime = hajime, Nagasa = nagasa, Fade = fade, Volume = 0.6 }
end

local function near(actual: number, expected: number)
	expect(math.abs(actual - expected) < 1e-9).toBe(true)
end

test(
	"登録した歓声の素材の ID を Config の Id に置き、Id が無ければどの場面も今までの音を鳴らす",
	function()
		expect(Config.Kanki.Id).toBe(122653341021654)
		expect(Kanki.isToroku()).toBe(true)
		expect(Kanki.idOf(Config.Kanki.Id, nil)).toBe(122653341021654)
		expect(Kanki.idOf(nil, nil)).toBe(nil)
	end
)

test(
	"場面ごとに区間とフェードと音量を Config に置き、仮の値は PM判断の 0.35〜2.2 秒と末尾 0.25 秒",
	function()
		local names: { string } = {}
		for name, bamen in Config.Kanki.Bamen do
			table.insert(names, name)
			expect(bamen.Hajime >= 0).toBe(true)
			expect(bamen.Nagasa > 0).toBe(true)
			expect(bamen.Fade >= 0 and bamen.Fade <= bamen.Nagasa).toBe(true)
			expect(bamen.Volume > 0 and bamen.Volume <= 1).toBe(true)
			-- 素材の長さ（約 4.885 秒）の中に収まり、毎回全部は鳴らさない
			expect(bamen.Hajime + bamen.Nagasa <= Kanki.SOZAI.nagasa).toBe(true)
			expect(bamen.Nagasa < Kanki.SOZAI.nagasa).toBe(true)
		end
		table.sort(names)
		local expected = table.clone(Kanki.BAMEN) :: { string }
		table.sort(expected)
		expect(names).toEqual(expected)
		local uchitori = Kanki.paramsOf("Uchitori")
		near(uchitori.Hajime, 0.35)
		near(uchitori.Hajime + uchitori.Nagasa, 2.2)
		near(uchitori.Fade, 0.25)
	end
)

test(
	"撃破数の節目の歓声は、PM判断の比べる起点どおり、良報と同じ区間・フェード・音量（0.35〜2.2 秒・0.25 秒・0.5）",
	function()
		local fushime = Kanki.paramsOf("Fushime")
		expect(fushime).toEqual(Kanki.paramsOf("Ryoho"))
		near(fushime.Hajime, 0.35)
		near(fushime.Hajime + fushime.Nagasa, 2.2)
		near(fushime.Fade, 0.25)
		near(fushime.Volume, 0.5)
	end
)

test(
	"アセット ID は 1 以上の整数だけで、確認用に試す音があれば登録した素材より先に使う",
	function()
		expect(Kanki.isAssetId(9113890073)).toBe(true)
		expect(Kanki.isAssetId(0)).toBe(false)
		expect(Kanki.isAssetId(-5)).toBe(false)
		expect(Kanki.isAssetId(1.5)).toBe(false)
		expect(Kanki.isAssetId("9113890073")).toBe(false)
		expect(Kanki.isAssetId(nil)).toBe(false)
		expect(Kanki.idOf(111, nil)).toBe(111)
		expect(Kanki.idOf(111, 222)).toBe(222)
		expect(Kanki.idOf(nil, 222)).toBe(222)
		-- 窓口で試すのをやめた（0 や off）ら、登録した素材に戻る
		expect(Kanki.idOf(111, 0)).toBe(111)
		expect(Kanki.idOf(nil, false)).toBe(nil)
	end
)

test(
	"区間は場面の値のまま、素材の終わりで切り、フェードは鳴らす長さの内に収める",
	function()
		local kukan = Kanki.kukanOf(params(0.35, 1.85, 0.25), 4.885)
		near(kukan.hajime, 0.35)
		near(kukan.owari, 2.2)
		near(kukan.fade, 0.25)
		near(Kanki.nagasaOf(kukan), 1.85)
		-- 素材より長い区間は素材の終わりで切る
		local kireta = Kanki.kukanOf(params(4, 2, 0.25), 4.885)
		near(kireta.owari, 4.885)
		near(Kanki.nagasaOf(kireta), 0.885)
		-- 始めが素材の外なら鳴らす長さは 0
		local soto = Kanki.kukanOf(params(6, 1, 0.25), 4.885)
		expect(Kanki.nagasaOf(soto)).toBe(0)
		expect(soto.fade).toBe(0)
		-- フェードが鳴らす長さより長ければ、鳴らす長さ全部でフェードする
		near(Kanki.kukanOf(params(0, 0.2, 0.5), 4.885).fade, 0.2)
		-- 負の値は 0 にする
		local fu = Kanki.kukanOf(params(-1, 1, -0.3), 4.885)
		expect(fu.hajime).toBe(0)
		expect(fu.fade).toBe(0)
		-- 素材の長さが分からない（読み込む前）ときは素材の終わりで切らない
		near(Kanki.kukanOf(params(4, 2, 0.25), 0).owari, 6)
		near(Kanki.kukanOf(params(4, 2, 0.25), nil).owari, 6)
	end
)

test(
	"音量はフェードまでそのまま、フェードの間は直線で 0 へ下げ、鳴らし終えたら 0",
	function()
		local kukan = Kanki.kukanOf(params(0.35, 1.85, 0.25), 4.885)
		expect(Kanki.volumeAt(kukan, 0.6, -0.1)).toBe(0.6)
		expect(Kanki.volumeAt(kukan, 0.6, 0)).toBe(0.6)
		expect(Kanki.volumeAt(kukan, 0.6, 1.6)).toBe(0.6)
		near(Kanki.volumeAt(kukan, 0.6, 1.725), 0.3)
		near(Kanki.volumeAt(kukan, 0.6, 1.8), 0.12)
		expect(Kanki.volumeAt(kukan, 0.6, 1.85)).toBe(0)
		expect(Kanki.volumeAt(kukan, 0.6, 3)).toBe(0)
		-- フェードが 0 なら終わりまでそのままで、終わりで 0
		local kirippanashi = Kanki.kukanOf(params(0.35, 1.85, 0), 4.885)
		expect(Kanki.volumeAt(kirippanashi, 0.6, 1.849)).toBe(0.6)
		expect(Kanki.volumeAt(kirippanashi, 0.6, 1.85)).toBe(0)
	end
)

test("鳴らす長さの終わりで止める", function()
	local kukan = Kanki.kukanOf(params(0.35, 1.85, 0.25), 4.885)
	expect(Kanki.owatta(kukan, 0)).toBe(false)
	expect(Kanki.owatta(kukan, 1.84)).toBe(false)
	expect(Kanki.owatta(kukan, 1.85)).toBe(true)
	expect(Kanki.owatta(kukan, 2)).toBe(true)
end)

test(
	"フェードに入る前の次の歓声はまとめ、フェードの間と鳴らし終えた後は鳴らし直す",
	function()
		local kukan = Kanki.kukanOf(params(0.35, 1.85, 0.25), 4.885)
		expect(Kanki.matomeru(kukan, 0)).toBe(true)
		-- 同じ系統の報告の最短の間隔（HokokuKankaku）の後に来た次の良報も、フェードの前ならまとめる
		expect(Kanki.matomeru(kukan, Config.Sound.HokokuKankaku)).toBe(true)
		expect(Kanki.matomeru(kukan, 1.59)).toBe(true)
		expect(Kanki.matomeru(kukan, 1.6)).toBe(false)
		expect(Kanki.matomeru(kukan, 2)).toBe(false)
		expect(Kanki.matomeru(kukan, -0.1)).toBe(false)
	end
)

test(
	"1つの場面の歓声だけを止める頼みは、鳴らしている歓声がその場面だけのときに止め、ほかの場面をまとめていたら止めない",
	function()
		expect(Kanki.tomeruKa({ "Fushime" }, "Fushime")).toBe(true)
		-- 続けて越えた節目をまとめた歓声も、節目だけなので止める
		expect(Kanki.tomeruKa({ "Fushime", "Fushime" }, "Fushime")).toBe(true)
		-- 節目と同時の良報・敵将の最終撃破をまとめていたら、どちらが先に鳴らしても止めない
		expect(Kanki.tomeruKa({ "Fushime", "Uchitori" }, "Fushime")).toBe(false)
		expect(Kanki.tomeruKa({ "Seiatsu", "Fushime" }, "Fushime")).toBe(false)
		expect(Kanki.tomeruKa({ "Ryoho" }, "Fushime")).toBe(false)
		-- 鳴らしていなければ止めるものが無い
		expect(Kanki.tomeruKa({}, "Fushime")).toBe(false)
	end
)

test("素材の出典と規約のページ、タイトルに出すクレジットがある", function()
	expect(Kanki.SOZAI.name).toBe("Cheer-Crowd02-3(Short)")
	expect(Kanki.SOZAI.page).toBe("https://otologic.jp/free/se/applause-cheer01.html")
	expect(Kanki.SOZAI.licensePage).toBe("https://otologic.jp/free/license.html")
	expect(Kanki.SOZAI.license).toBe("CC BY 4.0")
	expect(Kanki.credit()).toBe("効果音：OtoLogic（CC BY 4.0）／一部編集")
end)
