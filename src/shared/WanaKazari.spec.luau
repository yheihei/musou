--!strict
-- 罠の地域にかかる拠点の飾り（#373。WanaKazari.luau）の、ステージに依らない決まりの検査。伊賀3 の並びの置き方は
-- Iga3Shiro.spec.luau の「罠の地域にかかる拠点の飾り」
local Config = require("./Config")
local Dankai = require("./Dankai")
local Haichi = require("./Haichi")
local Iga3Shiro = require("./Iga3Shiro")
local WanaKazari = require("./WanaKazari")
local testkit = require("@testkit")

local test = testkit.test
local expect = testkit.expect

local haichi = Haichi.get("Iga3") :: Haichi.Haichi
local kosei = Iga3Shiro.koseiOf(haichi) :: Iga3Shiro.Kosei
local ids: { string } = {}
for id in kosei.kyoten do
	table.insert(ids, id)
end
table.sort(ids)

local function gyoOf(id: string): any
	for _, gyo in Dankai.kyuchiOf("Iga3") do
		if gyo.id == id then
			return gyo
		end
	end
	error(`窮地の行 {id} が無い`)
end

test(
	"表は窮地の見た目の種類（Kyuchi 節の Mitame）の行を引く。糸の色はおえんの糸と同じ。貼る画像の ID は 0 以上の整数",
	function()
		expect(WanaKazari.HYO).toEqual({ Ito = "Kumonosu" })
		local mitame = Config.Kyuchi.Mitame :: { [string]: any }
		for name in WanaKazari.HYO do
			expect(mitame[name] ~= nil).toBe(true)
		end
		local oen = (Config.Kata :: any).Kojin.KariOen.OenIto.Enshutsu
		expect(WanaKazari.ITO_IRO).toEqual(oen.Iro)
		expect(WanaKazari.ITO_SOZAI).toBe("Neon")
		local hari = Config.ShiroHari :: { [string]: number }
		local names = {}
		for name, id in hari do
			table.insert(names, name)
			expect(id >= 0 and id == math.floor(id)).toBe(true)
		end
		table.sort(names)
		expect(names).toEqual({ "Kumonosu", "KumonosuMidare" })
	end
)

test(
	"飾る拠点は、窮地の行の罠の地域が範囲にかかる拠点（拠点 ID・ステージで分けない）。表に無い見た目の行は飾らない",
	function()
		-- 伊賀3 の 5 段のおえんの糸 3 行は、奥曲輪の 3 拠点（同じ拠点は 1 つ）
		expect(WanaKazari.kyotenOf(Dankai.kyuchiOf("Iga3"), kosei.kyoten, ids)).toEqual({
			{ kyoten = "OkuHigashi", shu = "Kumonosu" },
			{ kyoten = "OkuNaka", shu = "Kumonosu" },
			{ kyoten = "OkuNishi", shu = "Kumonosu" },
		})
		-- 伏兵・狐火の行（2 段）は飾らない
		expect(WanaKazari.kyotenOf({ gyoOf("OtoFukuhei"), gyoOf("UkaFukuhei") }, kosei.kyoten, ids)).toEqual({})
		-- 同じ地域でも、見た目を糸にした行なら、その地域にかかる拠点（西の竹林）を飾る
		local ito = table.clone(gyoOf("OtoFukuhei"))
		ito.mitame = "Ito"
		expect(WanaKazari.kyotenOf({ ito }, kosei.kyoten, ids)).toEqual({ { kyoten = "NishiTake", shu = "Kumonosu" } })
		-- 表に無い見た目・無い拠点の行は飾らない
		local nanashi = table.clone(gyoOf("OenOte"))
		nanashi.mitame = "Nanashi"
		expect(WanaKazari.kyotenOf({ nanashi }, kosei.kyoten, ids)).toEqual({})
		expect(WanaKazari.kyotenOf(Dankai.kyuchiOf("Nanashi"), kosei.kyoten, ids)).toEqual({})
	end
)

test(
	"部品の数は予算の内（拠点ごとに等分）。予算を減らすと、床の巣・角の巣と渡し糸・面の巣・垂れ糸の順に置いて、予算で止める",
	function()
		local moto = Iga3Shiro.WANA_KAZARI_YOSAN
		local function kazuOf(yosan: number): ({ [string]: number }, number)
			Iga3Shiro.WANA_KAZARI_YOSAN = yosan
			local list = Iga3Shiro.buhinOf(kosei)
			Iga3Shiro.WANA_KAZARI_YOSAN = moto
			local kazu: { [string]: number } = {}
			local zenbu = 0
			for _, buhin in list do
				if Iga3Shiro.shuruiOf(buhin.group) == "Kumonosu" then
					local shu = string.match(buhin.name, "^(%a+)") :: string
					kazu[shu] = (kazu[shu] or 0) + 1
					zenbu += 1
				end
			end
			return kazu, zenbu
		end
		local kazu, zenbu = kazuOf(30)
		expect(zenbu <= 30).toBe(true)
		-- 拠点ごとに 10: 床の巣 1・角の巣 2・渡し糸 2 本（4）・面の巣 3。垂れ糸は無い。管狐の部隊の持ち場（中の櫓台）は床の巣を
		-- 張らず（WanaKazari.YUKA_NUKI_KARADA。本人 2026-12-07）、空いた 1 つを面の巣に回す
		expect(kazu).toEqual({ SuYuka = 2, SuKado = 6, Watashi = 12, SuMen = 10 })
		local _, nashi = kazuOf(0)
		expect(nashi).toBe(0)
		local _, iga3 = kazuOf(moto)
		expect(iga3 <= moto).toBe(true)
	end
)

test(
	"床の巣を張らない拠点は、管狐の兵（WanaKazari.YUKA_NUKI_KARADA）の部隊の持ち場だけ（本人 2026-12-07「いずなが出てくる拠点、蜘蛛の糸の床なくしとくか」）",
	function()
		expect(WanaKazari.YUKA_NUKI_KARADA).toEqual({ Kudagitsune = true })
		expect(WanaKazari.yukaNukiOf({
			{ kyoten = "OkuNaka", heiKarada = "Kudagitsune" },
			{ kyoten = "OkuNishi", heiKarada = "KitsuneBi" },
			{ kyoten = "OkuHigashi" },
			{ heiKarada = "Kudagitsune" },
		})).toEqual({ OkuNaka = true })
		expect(WanaKazari.yukaNukiOf(haichi.butai :: any)).toEqual({ OkuNaka = true })
	end
)
