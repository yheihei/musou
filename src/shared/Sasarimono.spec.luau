--!strict
-- 戦場に刺さった矢・刀・槍（#374。Sasarimono.luau）の、共通の道具と散らす関数の濃さ・予算の検査。伊賀3 の置き方は
-- Iga3Shiro.spec.luau の「戦場に刺さった矢・刀・槍」
local Haichi = require("./Haichi")
local Iga2ShinShiro = require("./Iga2ShinShiro")
local Iga3Komono = require("./Iga3Komono")
local Iga3Shiro = require("./Iga3Shiro")
local Sasarimono = require("./Sasarimono")
local testkit = require("@testkit")

local test = testkit.test
local expect = testkit.expect

local D = Iga2ShinShiro.dogu
local kosei = Iga3Shiro.koseiOf(Haichi.get("Iga3") :: Haichi.Haichi) :: Iga3Shiro.Kosei

-- 道具を空の並びに組んで、部品の名前の並びを返す
local function kumuOf(tsukuru: (w: Iga2ShinShiro.Waku) -> ()): { string }
	local k = { list = {}, kazu = {} } :: any
	tsukuru(D.wakuOf(k, "T", 0, 0, 0))
	local names = {}
	for _, buhin in k.list do
		table.insert(names, string.match(buhin.name, "^(%a+)") :: string)
	end
	return names
end

test(
	"道具の部品の数: 刀 3・槍 2・折れた槍 2・折れた旗の竿 2・矢は 1 本 1（羽ありで 2）・壁の矢 1。伊賀3 の小物の矢も同じ道具",
	function()
		expect(kumuOf(function(w)
			Sasarimono.katana(w, 0, 0, 0.5, 0.9)
		end)).toEqual({ "KatanaHa", "KatanaTsuba", "KatanaTsuka" })
		expect(kumuOf(function(w)
			Sasarimono.yari(w, 0, 0, 1, 1)
		end)).toEqual({ "YariE", "YariHo" })
		expect(kumuOf(function(w)
			Sasarimono.oreYari(w, 0, 0, 0.3, 0.6)
		end)).toEqual({ "OreYariNe", "OreYariSaki" })
		expect(kumuOf(function(w)
			Sasarimono.hataSao(w, 0, 0, 1.4, 2.4)
		end)).toEqual({ "HataSao", "HataNuno" })
		expect(#kumuOf(function(w)
			Sasarimono.ya(w, { { 0, 0, 0.2, 0.4 }, { 1, 0, 0.2, 0.4 } }, false, -0.3, 2.1)
		end)).toBe(2)
		expect(#kumuOf(function(w)
			Sasarimono.ya(w, { { 0, 0, 0.2, 0.4 }, { 1, 0, 0.2, 0.4 } }, true, 0, 2.2)
		end)).toBe(4)
		expect(kumuOf(function(w)
			Sasarimono.kabeYa(w, 0, 30, 0, 0.4, -0.5, 2.3)
		end)).toEqual({ "KabeYa" })
		expect(kumuOf(Iga3Komono.DOGU.Ya.tsukuru :: any)).toEqual({ "YaE", "YaHane", "YaE", "YaHane", "YaE", "YaHane" })
		-- 地面の塊の型は 5 つで、どれも部品 4〜6
		expect(Sasarimono.KATAMARI_KAZU).toBe(5)
	end
)

-- 伊賀3 の城を、刺さった物の表 hyo で組んだ内訳と、刺さった物の部品の数
local function kumu(hyo: Sasarimono.Hyo): (Sasarimono.Uchiwake, number)
	local moto = Iga3Shiro.SASARI
	Iga3Shiro.SASARI = hyo
	local uchiwake = Iga3Shiro.sasariUchiwakeOf(kosei)
	local kazu = 0
	for _, buhin in Iga3Shiro.buhinOf(kosei) do
		if Iga3Shiro.shuruiOf(buhin.group) == "Sasari" then
			kazu += 1
		end
	end
	Iga3Shiro.SASARI = moto
	return uchiwake, kazu
end

test(
	"散らす関数: 予算に届いたら止める。濃さ 0 の深さと場所には置かない。間隔を狭めると道の端の塊が増える",
	function()
		local zenbu = Iga3Shiro.SASARI
		-- 予算 60: 門の壁の矢と門の前を先に置き、道の端は予算の残りまで
		local uchiwake, kazu = kumu({ yosan = 60, michi = zenbu.michi, monMae = zenbu.monMae, kabe = zenbu.kabe })
		expect(kazu <= 60 and kazu >= 55).toBe(true)
		expect(uchiwake.Michi1).toBe(nil)
		expect(uchiwake.Kabe0.katamari > 0).toBe(true)
		-- 濃さが全部 0 なら何も置かない
		local nashi, nashiKazu = kumu({ yosan = 300, michi = {}, monMae = {}, kabe = {} })
		expect(next(nashi)).toBe(nil)
		expect(nashiKazu).toBe(0)
		-- 城の外の道だけ（門と三の丸から奥には置かない）
		local soto = kumu({ yosan = 300, michi = { 32 }, monMae = {}, kabe = {} })
		local basho = {}
		for name in soto do
			table.insert(basho, name)
		end
		expect(basho).toEqual({ "Michi0" })
		-- 間隔を狭めると増える（予算の内）
		local koi, koiKazu = kumu({ yosan = 400, michi = { 20 }, monMae = {}, kabe = {} })
		expect(koi.Michi0.katamari > soto.Michi0.katamari).toBe(true)
		expect(koiKazu <= 400).toBe(true)
	end
)
