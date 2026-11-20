--!strict
local Config = require("./Config")
local Fumikomi = require("./Fumikomi")
local Kawarimi = require("./Kawarimi")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local KARI = Config.Kata.Kari :: Config.KariKataSection
local KAWASHI = KARI.Kata.Kohaku.KariKohakuKawarimi.Kawashi :: Config.KawashiDef

test(
	"横の向きは、向きに垂直な水平の単位ベクトルで、北を向いた体の左は西・右は東（#194）",
	function()
		-- x は東、z は南が +。北は (0, -1)
		local x, z = Kawarimi.mukiOf(0, -1, "Hidari")
		expect(x :: number).toBeNear(-1)
		expect(z :: number).toBeNear(0)
		x, z = Kawarimi.mukiOf(0, -1, "Migi")
		expect(x :: number).toBeNear(1)
		expect(z :: number).toBeNear(0)
		-- 東を向いた体の左は北、右は南
		x, z = Kawarimi.mukiOf(1, 0, "Hidari")
		expect(x :: number).toBeNear(0)
		expect(z :: number).toBeNear(-1)
		x, z = Kawarimi.mukiOf(1, 0, "Migi")
		expect(x :: number).toBeNear(0)
		expect(z :: number).toBeNear(1)
		-- 南を向いた体の左は東、西を向いた体の左は南
		x, z = Kawarimi.mukiOf(0, 1, "Hidari")
		expect(x :: number).toBeNear(1)
		expect(z :: number).toBeNear(0)
		x, z = Kawarimi.mukiOf(-1, 0, "Hidari")
		expect(x :: number).toBeNear(0)
		expect(z :: number).toBeNear(1)
		-- 長さが 1 でない向きと斜めの向きでも、長さ 1 で向きに垂直。左と右は逆向き
		for _, look in { { 3, -4 }, { -0.2, 0.1 }, { 5, 5 }, { -7, -1 } } do
			local lx, lz = look[1], look[2]
			local hx, hz = Kawarimi.mukiOf(lx, lz, "Hidari")
			local mx, mz = Kawarimi.mukiOf(lx, lz, "Migi")
			local hidariX, hidariZ, migiX, migiZ = hx :: number, hz :: number, mx :: number, mz :: number
			expect(math.sqrt(hidariX * hidariX + hidariZ * hidariZ)).toBeNear(1, 1e-9)
			expect(hidariX * lx + hidariZ * lz).toBeNear(0, 1e-9)
			expect(migiX).toBeNear(-hidariX, 1e-9)
			expect(migiZ).toBeNear(-hidariZ, 1e-9)
			-- 上から見て、向きから左へは反時計回り（x は東、z は南なので、向き × 左 の外積の符号が負）
			expect(lx * hidariZ - lz * hidariX < 0).toBe(true)
		end
		-- 向きが無ければ決めない
		local nx, nz = Kawarimi.mukiOf(0, 0, "Hidari")
		expect(nx).toBe(nil)
		expect(nz).toBe(nil)
	end
)

test(
	"動く側は左が先で、左が短いときだけ右、どちらも短ければ動かない（#194）",
	function()
		-- 開けた所は左（クリップの足の運びが左前）
		expect(Kawarimi.erabu(10, 10, 4)).toBe("Hidari")
		-- 左が壁で短くても、Saitei 以上動けるなら左のまま（止まる所まで動く）
		expect(Kawarimi.erabu(6, 10, 4)).toBe("Hidari")
		expect(Kawarimi.erabu(4, 10, 4)).toBe("Hidari")
		-- 左が Saitei より短ければ右
		expect(Kawarimi.erabu(3.9, 10, 4)).toBe("Migi")
		expect(Kawarimi.erabu(0, 4, 4)).toBe("Migi")
		-- どちらも短ければ動かない（壁の角や狭い通路。右の方が長くても、Saitei に届かなければ動かない）
		expect(Kawarimi.erabu(0, 0, 4)).toBe(nil)
		expect(Kawarimi.erabu(1, 3.9, 4)).toBe(nil)
	end
)

test("横へ動く計画は、Hajime 秒後から Jikan 秒で等速に Kyori スタッド（#194）", function()
	local params: Kawarimi.Params = { Kyori = 10, Hajime = 0.25, Jikan = 0.4, Saitei = 4 }
	local plan = Kawarimi.planOf(params)
	expect(#plan).toBe(1)
	expect(plan[1].start).toBeNear(0.25, 1e-9)
	expect(plan[1].finish).toBeNear(0.65, 1e-9)
	expect(Fumikomi.total(plan)).toBe(10)
	expect(Fumikomi.finishOf(plan)).toBeNear(0.65, 1e-9)
	-- 始まる前は動かず、途中は等速、終わった後は増えない
	expect(Kawarimi.kyoriAt(params, 0, 10)).toBe(0)
	expect(Kawarimi.kyoriAt(params, 0.25, 10)).toBe(0)
	expect(Kawarimi.kyoriAt(params, 0.35, 10)).toBeNear(2.5, 1e-9)
	expect(Kawarimi.kyoriAt(params, 0.45, 10)).toBeNear(5, 1e-9)
	expect(Kawarimi.kyoriAt(params, 0.65, 10)).toBeNear(10, 1e-9)
	expect(Kawarimi.kyoriAt(params, 1.2, 10)).toBeNear(10, 1e-9)
	-- 壁の手前で打ち切った距離より先へは進まない（打ち切った所で止まり、戻らない）
	expect(Kawarimi.kyoriAt(params, 0.45, 3)).toBeNear(3, 1e-9)
	expect(Kawarimi.kyoriAt(params, 1.2, 3)).toBeNear(3, 1e-9)
	expect(Kawarimi.kyoriAt(params, 1.2, 0)).toBe(0)
	expect(Kawarimi.kyoriAt(params, 1.2, -1)).toBe(0)
	-- 距離か時間が無ければ動かない
	expect(#Kawarimi.planOf({ Kyori = 0, Hajime = 0.25, Jikan = 0.4, Saitei = 4 })).toBe(0)
	expect(#Kawarimi.planOf({ Kyori = 10, Hajime = 0.25, Jikan = 0, Saitei = 4 })).toBe(0)
	-- 始まりが負なら 0 秒から
	expect(Kawarimi.planOf({ Kyori = 10, Hajime = -1, Jikan = 0.4, Saitei = 4 })[1].start).toBe(0)
end)

test(
	"行き先は、向きに垂直に Kyori スタッドで、相手までの距離は縮まない（#194）",
	function()
		-- 原点で北の相手 (0, -7) を向いて左へ 10 → 西へ 10
		local x, z = Kawarimi.sakiOf(0, 0, 0, -7, "Hidari", 10)
		expect(x).toBeNear(-10, 1e-9)
		expect(z).toBeNear(0, 1e-9)
		x, z = Kawarimi.sakiOf(0, 0, 0, -7, "Migi", 10)
		expect(x).toBeNear(10, 1e-9)
		expect(z).toBeNear(0, 1e-9)
		-- 位置がずれていても同じだけ動く
		x, z = Kawarimi.sakiOf(100, -50, 1, 0, "Hidari", 4)
		expect(x).toBeNear(100, 1e-9)
		expect(z).toBeNear(-54, 1e-9)
		-- 横へ動くので、相手は遠くなるだけ（相手の体を通り抜けない）
		for _, gawa in { "Hidari", "Migi" } :: { Kawarimi.Gawa } do
			for _, kyori in { 0, 3, 10 } do
				local sx, sz = Kawarimi.sakiOf(2, 3, 6, -4, gawa, kyori)
				local mae = math.sqrt(6 * 6 + 4 * 4)
				local ato = math.sqrt((2 + 6 - sx) ^ 2 + (3 - 4 - sz) ^ 2)
				expect(ato).toBeNear(math.sqrt(mae * mae + kyori * kyori), 1e-9)
			end
		end
		-- 向きが無ければ動かない
		x, z = Kawarimi.sakiOf(5, 6, 0, 0, "Hidari", 10)
		expect(x).toBe(5)
		expect(z).toBe(6)
	end
)

test(
	"狐白の変わり身の候補の横への移動は、型の中に収まり、見て分かる長さで、判定を足さない（#194）",
	function()
		local def = KARI.Kata.Kohaku.KariKohakuKawarimi
		-- 目安（8〜12 スタッドを 0.3〜0.5 秒）の中
		expect(KAWASHI.Kyori >= 8 and KAWASHI.Kyori <= 12).toBe(true)
		expect(KAWASHI.Jikan >= 0.3 and KAWASHI.Jikan <= 0.5).toBe(true)
		-- 型（クリップの区間 1.2 秒）の中で終わる。秒は攻撃の速さで割らない型（割ると移動の区間がクリップとずれる）
		expect(def.Tosoku).toBe(true)
		expect(KAWASHI.Hajime >= 0).toBe(true)
		expect(KAWASHI.Hajime + KAWASHI.Jikan <= def.YobiDosa + def.Active + def.Recovery).toBe(true)
		-- 動かない下限は、動く距離より短く、体の幅（上忍の当たりの半径 × 2 ほど）より長い
		expect(KAWASHI.Saitei > 2 and KAWASHI.Saitei < KAWASHI.Kyori).toBe(true)
		-- 上忍の歩きより速い（歩いて位置を変えたのと見分けられる）
		expect(KAWASHI.Kyori / KAWASHI.Jikan > Config.Stats.Jonin.WalkSpeed).toBe(true)
		-- 判定は無いまま
		expect(#def.Hits).toBe(0)
		-- 横へ動く型はこの 1 つだけ（今の型・首領の型・キャラクターごとの型・ほかの試験用の型は動かない）
		local function nashi(list: { [string]: Config.KataDef })
			for id, kata in list do
				if id ~= "KariKohakuKawarimi" then
					expect(kata.Kawashi).toBe(nil)
				end
			end
		end
		nashi(Config.Kata.Jonin)
		nashi(Config.Kata.Shuryo)
		for _, kojin in Config.Kata.Kojin :: { [string]: { [string]: Config.KataDef } } do
			nashi(kojin)
		end
		for _, list in KARI.Kata do
			nashi(list)
		end
	end
)
