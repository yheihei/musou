--!strict
local Fukuhei = require("./Fukuhei")
local Hoshin = require("./Hoshin")
local MichiShoheki = require("./MichiShoheki")
local Rakuseki = require("./Rakuseki")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- Config.luau の値を調整してもテストが揺れないよう、距離を固定する
local PARAMS: Fukuhei.Params = {
	Heisu = 20,
	KishuRadius = 40,
	JoninKishuRadius = 40,
	KishuShiki = 15,
	TsuigekiRadius = 80,
	TsuigekiTimeout = 15,
	SecchiKinshiRadius = 40,
	AtozusariTime = 30,
	AtozusariSpeed = 0.3,
	AtozusariRange = 8,
}

local function unit(id: string, gun: any, x: number, z: number, heisu: number?, fukuhei: boolean?): Fukuhei.Unit
	return { id = id, gun = gun, position = { x = x, z = z }, heisu = heisu or 30, fukuhei = fukuhei }
end

local function jonin(
	id: string,
	gun: any,
	x: number,
	z: number,
	butai: string?,
	defeated: boolean?,
	shuryo: boolean?
): Fukuhei.Jonin
	return { id = id, gun = gun, position = { x = x, z = z }, butai = butai, defeated = defeated, shuryo = shuryo }
end

local MIKATA_FUKUHEI = unit("Fukuhei1", "Mikatagun", 0, 0, 20, true)

test("半径の中に来た相手の部隊のうち、一番近い部隊を奇襲する", function()
	local units = {
		unit("Far", "Tekigun", 35, 0),
		unit("Near", "Tekigun", 0, 20),
		unit("Outside", "Tekigun", 41, 0),
	}
	local kishu = Fukuhei.kishuOf(MIKATA_FUKUHEI, units, {}, PARAMS) :: Fukuhei.Kishu
	expect(kishu.kikkake).toBe("Butai")
	expect(kishu.target).toBe("Near")
	expect(kishu.distance).toBe(20)
end)

test(
	"味方の部隊、潜んでいる相手の伏兵部隊、兵数の無い部隊、半径の外の部隊では奇襲しない",
	function()
		local units = {
			unit("Ally", "Mikatagun", 5, 0),
			unit("HiddenTeki", "Tekigun", 5, 0, 20, true),
			unit("Empty", "Tekigun", 5, 0, 0),
			unit("Outside", "Tekigun", 50, 0),
		}
		expect(Fukuhei.kishuOf(MIKATA_FUKUHEI, units, {}, PARAMS)).toBe(nil)
	end
)

test("味方軍の伏兵部隊は、プレイヤーが近づいても奇襲しない", function()
	expect(Fukuhei.kishuOf(MIKATA_FUKUHEI, {}, { { x = 1, z = 1 } }, PARAMS)).toBe(nil)
end)

test(
	"敵軍の伏兵部隊は、近づいたプレイヤーを奇襲する（交戦する部隊は無い）",
	function()
		local teki = unit("Fukuhei2", "Tekigun", 0, 0, 20, true)
		local kishu = Fukuhei.kishuOf(teki, {}, { { x = 100, z = 0 }, { x = 30, z = 0 } }, PARAMS) :: Fukuhei.Kishu
		expect(kishu.kikkake).toBe("Player")
		expect(kishu.target).toBe(nil)
		expect(kishu.distance).toBe(30)
		expect(Fukuhei.kishuOf(teki, {}, { { x = 100, z = 0 } }, PARAMS)).toBe(nil)
	end
)

test("敵軍の伏兵部隊は、プレイヤーより相手の部隊を交戦の相手にする", function()
	local teki = unit("Fukuhei2", "Tekigun", 0, 0, 20, true)
	local kishu = Fukuhei.kishuOf(teki, { unit("Mikata1", "Mikatagun", 30, 0) }, { { x = 1, z = 0 } }, PARAMS) :: Fukuhei.Kishu
	expect(kishu.kikkake).toBe("Butai")
	expect(kishu.target).toBe("Mikata1")
end)

-- 上忍と首領の本人の接近（#113 の PM判断 2026-10-21 19:57）

test(
	"部隊の中心が半径の外でも、敵軍の上忍の本人が来たら奇襲し、その上忍の部隊を交戦の相手にする",
	function()
		local units = { unit("Teki1", "Tekigun", 90, 0) }
		local kishu = Fukuhei.kishuOf(MIKATA_FUKUHEI, units, {}, PARAMS, { jonin("Jonin1", "Tekigun", 0, 35, "Teki1") }) :: Fukuhei.Kishu
		expect(kishu.kikkake).toBe("Jonin")
		expect(kishu.jonin).toBe("Jonin1")
		expect(kishu.target).toBe("Teki1")
		expect(kishu.distance).toBe(35)
	end
)

test(
	"部隊を率いた上忍の部隊の中心も半径の中なら、上忍の本人の接近として奇襲し、相手はその上忍の部隊（#113 の PM判断 2026-10-24 00:40）",
	function()
		local units = { unit("Teki1", "Tekigun", 30, 0) }
		local kishu = Fukuhei.kishuOf(MIKATA_FUKUHEI, units, {}, PARAMS, { jonin("Jonin1", "Tekigun", 10, 0, "Teki1") }) :: Fukuhei.Kishu
		expect(kishu.kikkake).toBe("Jonin")
		expect(kishu.jonin).toBe("Jonin1")
		expect(kishu.target).toBe("Teki1")
	end
)

test(
	"近くに無関係な守備の部隊の中心が来ていても、40 の内の上忍の本人を先にきっかけにする（#113 の PM判断 2026-10-24 00:40）",
	function()
		local units = { unit("Shubi", "Tekigun", 5, 0), unit("Teki1", "Tekigun", 0, 120) }
		local jonins = { jonin("Jonin1", "Tekigun", 0, 38, "Teki1") }
		local kishu = Fukuhei.kishuOf(MIKATA_FUKUHEI, units, {}, PARAMS, jonins) :: Fukuhei.Kishu
		expect(kishu.kikkake).toBe("Jonin")
		expect(kishu.jonin).toBe("Jonin1")
		expect(kishu.target).toBe("Teki1")
		-- 部隊を失った上忍でも、守備の部隊より先（交戦する部隊は無い）
		local tanki = Fukuhei.kishuOf(MIKATA_FUKUHEI, units, {}, PARAMS, { jonin("Jonin2", "Tekigun", 0, 38, nil) }) :: Fukuhei.Kishu
		expect(tanki.kikkake).toBe("Jonin")
		expect(tanki.jonin).toBe("Jonin2")
		expect(tanki.target).toBe(nil)
		-- 上忍が 40 の外なら、今までどおり守備の部隊
		local far = Fukuhei.kishuOf(MIKATA_FUKUHEI, units, {}, PARAMS, { jonin("Jonin1", "Tekigun", 0, 41, "Teki1") }) :: Fukuhei.Kishu
		expect(far.kikkake).toBe("Butai")
		expect(far.target).toBe("Shubi")
	end
)

test(
	"首領の本人より、近くに来た相手の部隊（本陣の守備）を先にきっかけにする",
	function()
		local units = { unit("Teki3", "Tekigun", 0, 30) }
		local jonins = { jonin("Shuryo1", "Tekigun", 0, 10, nil, false, true) }
		local kishu = Fukuhei.kishuOf(MIKATA_FUKUHEI, units, {}, PARAMS, jonins) :: Fukuhei.Kishu
		expect(kishu.kikkake).toBe("Butai")
		expect(kishu.target).toBe("Teki3")
		-- 部隊が来ていなければ首領の本人
		local shuryo = Fukuhei.kishuOf(MIKATA_FUKUHEI, {}, {}, PARAMS, jonins) :: Fukuhei.Kishu
		expect(shuryo.kikkake).toBe("Jonin")
		expect(shuryo.jonin).toBe("Shuryo1")
		-- 上忍と首領が両方来ていれば、首領が近くても上忍
		local both = Fukuhei.kishuOf(MIKATA_FUKUHEI, {}, {}, PARAMS, {
			jonin("Shuryo1", "Tekigun", 0, 10, nil, false, true),
			jonin("Jonin1", "Tekigun", 0, 39, nil),
		}) :: Fukuhei.Kishu
		expect(both.jonin).toBe("Jonin1")
	end
)

test("部隊を失った上忍と首領の本人でも奇襲する（交戦する部隊は無い）", function()
	local units = { unit("Empty", "Tekigun", 120, 0, 0) }
	local kishu = Fukuhei.kishuOf(MIKATA_FUKUHEI, units, {}, PARAMS, { jonin("Jonin1", "Tekigun", 20, 0, nil) }) :: Fukuhei.Kishu
	expect(kishu.kikkake).toBe("Jonin")
	expect(kishu.target).toBe(nil)
	-- 率いる部隊の兵数が 0 か、部隊がもういなければ、交戦する部隊は無い
	local zero = Fukuhei.kishuOf(MIKATA_FUKUHEI, units, {}, PARAMS, { jonin("Jonin2", "Tekigun", 20, 0, "Empty") }) :: Fukuhei.Kishu
	expect(zero.target).toBe(nil)
	local gone = Fukuhei.kishuOf(MIKATA_FUKUHEI, {}, {}, PARAMS, { jonin("Jonin3", "Tekigun", 20, 0, "Kieta") }) :: Fukuhei.Kishu
	expect(gone.target).toBe(nil)
	local shuryo = Fukuhei.kishuOf(
		MIKATA_FUKUHEI,
		{},
		{},
		PARAMS,
		{ jonin("Shuryo1", "Tekigun", 0, -38, nil, false, true) }
	) :: Fukuhei.Kishu
	expect(shuryo.kikkake).toBe("Jonin")
	expect(shuryo.jonin).toBe("Shuryo1")
end)

test("上忍の本人は JoninKishuRadius ちょうどまでで奇襲し、外では奇襲しない", function()
	local inside = Fukuhei.kishuOf(MIKATA_FUKUHEI, {}, {}, PARAMS, { jonin("Jonin1", "Tekigun", 24, 32, nil) })
	expect(inside ~= nil).toBe(true)
	expect(Fukuhei.kishuOf(MIKATA_FUKUHEI, {}, {}, PARAMS, { jonin("Jonin1", "Tekigun", 40.01, 0, nil) })).toBe(nil)
	-- 範囲だけを変えられる（部隊の中心の KishuRadius とは別）
	local wide: Fukuhei.Params = table.clone(PARAMS)
	wide.JoninKishuRadius = 60
	local far = Fukuhei.kishuOf(MIKATA_FUKUHEI, {}, {}, wide, { jonin("Jonin1", "Tekigun", 55, 0, nil) })
	expect(far ~= nil).toBe(true)
	expect(Fukuhei.kishuOf(MIKATA_FUKUHEI, { unit("Teki1", "Tekigun", 55, 0) }, {}, wide)).toBe(nil)
end)

test("味方軍の上忍と、倒れた敵軍の上忍では奇襲しない", function()
	local jonins = {
		jonin("Mikata1", "Mikatagun", 5, 0, nil),
		jonin("Taoreta", "Tekigun", 5, 0, nil, true),
	}
	expect(Fukuhei.kishuOf(MIKATA_FUKUHEI, {}, {}, PARAMS, jonins)).toBe(nil)
	-- 上忍と首領の本人を渡さなければ、今までどおり部隊とプレイヤーだけで判定する
	expect(Fukuhei.kishuOf(MIKATA_FUKUHEI, {}, {}, PARAMS)).toBe(nil)
end)

test("一番近い本人をきっかけにする", function()
	local kishu = Fukuhei.kishuOf(MIKATA_FUKUHEI, { unit("Teki2", "Tekigun", 0, -100) }, {}, PARAMS, {
		jonin("Jonin1", "Tekigun", 30, 0, nil),
		jonin("Jonin2", "Tekigun", 0, -25, "Teki2"),
	}) :: Fukuhei.Kishu
	expect(kishu.jonin).toBe("Jonin2")
	expect(kishu.target).toBe("Teki2")
end)

test("敵軍の伏兵部隊は、味方軍の上忍の本人では奇襲しない（広げない）", function()
	local teki = unit("Fukuhei2", "Tekigun", 0, 0, 20, true)
	expect(Fukuhei.kishuOf(teki, {}, {}, PARAMS, { jonin("Mikata1", "Mikatagun", 5, 0, nil) })).toBe(nil)
end)

-- 岩・道の障壁の壁を挟んだ相手（#114 の PM判断 2026-10-27 11:46「岩・道の障壁の壁を挟んだ相手は伏兵の奇襲の引き金にしない。
-- 発動条件の距離は維持し、障害物で隔てられた相手だけ除外して、ほかに有効な相手がいればその相手で奇襲できる」）。
-- 隔てる関数は FukuheiService と同じく、落石の岩の並びを Rakuseki.mitooshiOf で、道の障壁の壁を MichiShoheki.segmentClear で見る

-- 原点の北の落石の岩の並び（東西に並ぶ岩。x -16〜16・z -27〜-13。厚み 14）
local IWA: Rakuseki.Narabi = { x = 0, z = -20, ux = 1, uz = 0, hu = 16, hv = 7 }

-- 岩の並び iwa（空なら岩が消えた後）と道の障壁の壁を見通す関数 kabe から、伏兵部隊の判定に渡す関数を作る（FukuheiService と同じ）
local function mitooshiOf(iwa: { Rakuseki.Narabi }, kabe: Fukuhei.Mitooshi?): Fukuhei.Mitooshi?
	return Rakuseki.mitooshiOf(iwa, kabe)
end

-- 南北の平行な2本の道（西 x = 0、東 x = 50。帯は x -20〜20 と 30〜70 で、間の x 20〜30 は壁）。北と南の拠点は 40 × 40
local function heikoKabe(): (MichiShoheki.TsukoHani, Fukuhei.Mitooshi)
	local hani = MichiShoheki.build({
		kyoten = {
			{ id = "NW", x = 0, z = 0, sizeX = 40, sizeZ = 40 },
			{ id = "SW", x = 0, z = -300, sizeX = 40, sizeZ = 40 },
			{ id = "NE", x = 50, z = 0, sizeX = 40, sizeZ = 40 },
			{ id = "SE", x = 50, z = -300, sizeX = 40, sizeZ = 40 },
		},
		tsunagari = {
			{ kyotenA = "NW", kyotenB = "SW", keiyuten = {} },
			{ kyotenA = "NE", kyotenB = "SE", keiyuten = {} },
		},
		shutsugeki = {},
		taihi = {},
		rakuseki = {},
	}, {
		MichiHaba = 40,
		KyotenYoyu = 2,
		AshibaYoyu = 8,
		AshibaHaba = 24,
		SebameHaba = 28,
		SebameAtsusa = 8,
		Atsusa = 4,
	})
	return hani,
		function(ax: number, az: number, bx: number, bz: number): boolean
			return MichiShoheki.segmentClear(hani, ax, az, bx, bz, 0)
		end
end

test(
	"岩を挟んだ相手の部隊では奇襲せず潜み続け、岩を挟まない相手の部隊では奇襲する（距離は今までどおり 40）",
	function()
		local mitooshi = mitooshiOf({ IWA }, nil)
		-- 岩の向こう（北 30。間の岩の厚み 14）の部隊だけなら奇襲しない
		local iwagoshi = { unit("Iwagoshi", "Tekigun", 0, -30) }
		expect(Fukuhei.kishuOf(MIKATA_FUKUHEI, iwagoshi, {}, PARAMS, nil, mitooshi)).toBe(nil)
		-- 関数を渡さなければ今までどおり距離だけで奇襲する
		expect((Fukuhei.kishuOf(MIKATA_FUKUHEI, iwagoshi, {}, PARAMS) :: Fukuhei.Kishu).target).toBe("Iwagoshi")
		-- 岩の横を通って見通せる部隊（東 30・北 20）と、岩の手前の部隊では奇襲する
		local yoko = Fukuhei.kishuOf(MIKATA_FUKUHEI, { unit("Yoko", "Tekigun", 30, -20) }, {}, PARAMS, nil, mitooshi)
		expect((yoko :: Fukuhei.Kishu).target).toBe("Yoko")
		local temae = Fukuhei.kishuOf(MIKATA_FUKUHEI, { unit("Temae", "Tekigun", 0, -10) }, {}, PARAMS, nil, mitooshi)
		expect((temae :: Fukuhei.Kishu).target).toBe("Temae")
		-- 岩の向こうでも半径の外なら、そもそも候補にならない
		local far = { unit("Far", "Tekigun", 0, -41) }
		expect(#Fukuhei.saegirareOf(MIKATA_FUKUHEI, far, {}, PARAMS, nil, mitooshi)).toBe(0)
	end
)

test(
	"岩越しの候補が一番近くても、遮られない候補がいればその相手で奇襲し、除いた候補は saegirareOf に出る",
	function()
		local mitooshi = mitooshiOf({ IWA }, nil)
		local units = { unit("Iwagoshi", "Tekigun", 0, -30), unit("Konata", "Tekigun", 0, 36) }
		local kishu = Fukuhei.kishuOf(MIKATA_FUKUHEI, units, {}, PARAMS, nil, mitooshi) :: Fukuhei.Kishu
		expect(kishu.kikkake).toBe("Butai")
		expect(kishu.target).toBe("Konata")
		expect(kishu.distance).toBe(36)
		local saegirare = Fukuhei.saegirareOf(MIKATA_FUKUHEI, units, {}, PARAMS, nil, mitooshi)
		expect(#saegirare).toBe(1)
		expect(saegirare[1].kikkake).toBe("Butai")
		expect(saegirare[1].id).toBe("Iwagoshi")
		expect(saegirare[1].distance).toBe(30)
		-- 隔てる関数が無ければ、除いた候補は無い
		expect(#Fukuhei.saegirareOf(MIKATA_FUKUHEI, units, {}, PARAMS, nil, nil)).toBe(0)
	end
)

test(
	"岩が消えたら（岩の並びが空になれば）、次の判定で岩のあった所の向こうの相手で奇襲する",
	function()
		local units = { unit("Iwagoshi", "Tekigun", 0, -30) }
		local iwa = { IWA }
		-- 岩がある間は潜み続ける（判定のたびに岩の並びを引き直す）
		for _ = 1, 3 do
			expect(Fukuhei.kishuOf(MIKATA_FUKUHEI, units, {}, PARAMS, nil, mitooshiOf(iwa, nil))).toBe(nil)
		end
		iwa = {}
		local kishu = Fukuhei.kishuOf(MIKATA_FUKUHEI, units, {}, PARAMS, nil, mitooshiOf(iwa, nil)) :: Fukuhei.Kishu
		expect(kishu.target).toBe("Iwagoshi")
		expect(kishu.distance).toBe(30)
	end
)

test(
	"道の障壁の壁を挟んだ隣の道の部隊では奇襲せず、同じ道の部隊で奇襲する",
	function()
		local hani, kabe = heikoKabe()
		local fukuhei = unit("Fukuhei1", "Mikatagun", 10, -150, 20, true)
		-- 隣の道（東の道の上、壁越しに 30）と同じ道（西の道の上、35）
		expect(MichiShoheki.contains(hani, 10, -150)).toBe(true)
		expect(MichiShoheki.contains(hani, 40, -150)).toBe(true)
		expect(MichiShoheki.contains(hani, 10, -115)).toBe(true)
		expect(MichiShoheki.contains(hani, 25, -150)).toBe(false)
		local mukou = { unit("Mukou", "Tekigun", 40, -150) }
		expect(Fukuhei.kishuOf(fukuhei, mukou, {}, PARAMS, nil, kabe)).toBe(nil)
		local units = { unit("Mukou", "Tekigun", 40, -150), unit("Michi", "Tekigun", 10, -115) }
		local kishu = Fukuhei.kishuOf(fukuhei, units, {}, PARAMS, nil, kabe) :: Fukuhei.Kishu
		expect(kishu.target).toBe("Michi")
		expect(kishu.distance).toBe(35)
		-- 障壁を置いていなければ（関数を渡さない）、近い隣の道の部隊
		expect((Fukuhei.kishuOf(fukuhei, units, {}, PARAMS) :: Fukuhei.Kishu).target).toBe("Mukou")
	end
)

test(
	"道の障壁の壁と岩の両方を見て、どちらかが隔てる相手を除く。岩が消えれば同じ道の相手で奇襲する",
	function()
		local _, kabe = heikoKabe()
		local fukuhei = unit("Fukuhei1", "Mikatagun", 10, -150, 20, true)
		-- 西の道を塞ぐ岩（z -137〜-123）。同じ道の北の部隊は岩越し、東の道の部隊は壁越し
		local iwa: Rakuseki.Narabi = { x = 0, z = -130, ux = 1, uz = 0, hu = 16, hv = 7 }
		local units = { unit("Mukou", "Tekigun", 40, -150), unit("Michi", "Tekigun", 10, -115) }
		expect(Fukuhei.kishuOf(fukuhei, units, {}, PARAMS, nil, mitooshiOf({ iwa }, kabe))).toBe(nil)
		local saegirare = Fukuhei.saegirareOf(fukuhei, units, {}, PARAMS, nil, mitooshiOf({ iwa }, kabe))
		expect(#saegirare).toBe(2)
		expect(saegirare[1].id).toBe("Mukou")
		expect(saegirare[2].id).toBe("Michi")
		local kishu = Fukuhei.kishuOf(fukuhei, units, {}, PARAMS, nil, mitooshiOf({}, kabe)) :: Fukuhei.Kishu
		expect(kishu.target).toBe("Michi")
	end
)

test(
	"上忍の本人が岩越しなら、近くに来ていてもきっかけにせず、次の順の遮られない部隊で奇襲する",
	function()
		local mitooshi = mitooshiOf({ IWA }, nil)
		-- 岩の向こうの上忍（北 30）の部隊は遠く（北 120）、岩の手前に無関係な守備の部隊（南 36）
		local jonins = { jonin("Jonin1", "Tekigun", 0, -30, "Teki1") }
		local units = { unit("Teki1", "Tekigun", 0, -120), unit("Shubi", "Tekigun", 0, 36) }
		local kishu = Fukuhei.kishuOf(MIKATA_FUKUHEI, units, {}, PARAMS, jonins, mitooshi) :: Fukuhei.Kishu
		expect(kishu.kikkake).toBe("Butai")
		expect(kishu.target).toBe("Shubi")
		expect(kishu.jonin).toBe(nil)
		-- 遮られない相手がいなければ奇襲しない
		local only = { unit("Teki1", "Tekigun", 0, -120) }
		expect(Fukuhei.kishuOf(MIKATA_FUKUHEI, only, {}, PARAMS, jonins, mitooshi)).toBe(nil)
		local saegirare = Fukuhei.saegirareOf(MIKATA_FUKUHEI, only, {}, PARAMS, jonins, mitooshi)
		expect(#saegirare).toBe(1)
		expect(saegirare[1].kikkake).toBe("Jonin")
		expect(saegirare[1].id).toBe("Jonin1")
		-- 岩越しの上忍が一番近くても、遮られない上忍（東 38）がいれば、その上忍が先
		local futari = { jonin("Jonin1", "Tekigun", 0, -30, "Teki1"), jonin("Jonin2", "Tekigun", 38, 0, nil) }
		local other = Fukuhei.kishuOf(MIKATA_FUKUHEI, units, {}, PARAMS, futari, mitooshi) :: Fukuhei.Kishu
		expect(other.kikkake).toBe("Jonin")
		expect(other.jonin).toBe("Jonin2")
		-- 岩の手前に来た上忍は今までどおりきっかけにし、相手は率いる部隊（中心が遠くても。率いる部隊も岩の手前の南 120）
		local temae = Fukuhei.kishuOf(
			MIKATA_FUKUHEI,
			{ unit("Teki1", "Tekigun", 0, 120), unit("Shubi", "Tekigun", 0, 36) },
			{},
			PARAMS,
			{ jonin("Jonin1", "Tekigun", 0, -10, "Teki1") },
			mitooshi
		) :: Fukuhei.Kishu
		expect(temae.kikkake).toBe("Jonin")
		expect(temae.target).toBe("Teki1")
	end
)

-- 上忍の本人がきっかけのときの、率いる部隊の見通し（#114 の PM判断 2026-10-27 13:51 の1「上忍本人がきっかけでも、率いる部隊を
-- 伏兵の交戦相手・士気低下の対象にする前に、伏兵と部隊が既存の岩・壁で隔てられていないか確認する」「交戦相手がいない場合は
-- 空振りで使用済みにならない形」）

test(
	"上忍の本人が見通せても、率いる部隊が岩越しならその上忍をきっかけにせず潜み続け、除いた上忍は butai 付きで saegirareOf に出る",
	function()
		local mitooshi = mitooshiOf({ IWA }, nil)
		-- 本人は岩の手前（北 10）、率いる部隊は岩の向こう（北 30）
		local jonins = { jonin("Jonin1", "Tekigun", 0, -10, "Teki1") }
		local units = { unit("Teki1", "Tekigun", 0, -30) }
		expect(Fukuhei.kishuOf(MIKATA_FUKUHEI, units, {}, PARAMS, jonins, mitooshi)).toBe(nil)
		local saegirare = Fukuhei.saegirareOf(MIKATA_FUKUHEI, units, {}, PARAMS, jonins, mitooshi)
		expect(#saegirare).toBe(2)
		expect(saegirare[1].kikkake).toBe("Jonin")
		expect(saegirare[1].id).toBe("Jonin1")
		expect(saegirare[1].distance).toBe(10)
		expect(saegirare[1].butai).toBe("Teki1")
		expect(saegirare[2].kikkake).toBe("Butai")
		expect(saegirare[2].id).toBe("Teki1")
		expect(saegirare[2].butai).toBe(nil)
		-- 率いる部隊の中心が半径の外（北 120）でも、岩越しなら同じ
		local far = { unit("Teki1", "Tekigun", 0, -120) }
		expect(Fukuhei.kishuOf(MIKATA_FUKUHEI, far, {}, PARAMS, jonins, mitooshi)).toBe(nil)
		local farSaegirare = Fukuhei.saegirareOf(MIKATA_FUKUHEI, far, {}, PARAMS, jonins, mitooshi)
		expect(#farSaegirare).toBe(1)
		expect(farSaegirare[1].butai).toBe("Teki1")
		-- 関数を渡さなければ今までどおり本人で奇襲し、相手は率いる部隊
		local nashi = Fukuhei.kishuOf(MIKATA_FUKUHEI, units, {}, PARAMS, jonins) :: Fukuhei.Kishu
		expect(nashi.kikkake).toBe("Jonin")
		expect(nashi.target).toBe("Teki1")
	end
)

test(
	"本人と率いる部隊が同じ側（どちらも見通せる）なら、今までどおり本人で奇襲し、相手はその部隊",
	function()
		local mitooshi = mitooshiOf({ IWA }, nil)
		-- 本人は岩の手前（北 10）、部隊は岩の横（東 30・北 20）か南（南 60。半径の外）
		for _, position in { { x = 30, z = -20 }, { x = 0, z = 60 } } do
			local units = { unit("Teki1", "Tekigun", position.x, position.z) }
			local jonins = { jonin("Jonin1", "Tekigun", 0, -10, "Teki1") }
			local kishu = Fukuhei.kishuOf(MIKATA_FUKUHEI, units, {}, PARAMS, jonins, mitooshi) :: Fukuhei.Kishu
			expect(kishu.kikkake).toBe("Jonin")
			expect(kishu.jonin).toBe("Jonin1")
			expect(kishu.target).toBe("Teki1")
			expect(#Fukuhei.saegirareOf(MIKATA_FUKUHEI, units, {}, PARAMS, jonins, mitooshi)).toBe(0)
		end
	end
)

test(
	"本人が岩越しで率いる部隊が見通せるなら、本人ではなく部隊の中心で奇襲する（相手はその部隊）",
	function()
		local mitooshi = mitooshiOf({ IWA }, nil)
		local jonins = { jonin("Jonin1", "Tekigun", 0, -30, "Teki1") }
		local units = { unit("Teki1", "Tekigun", 0, 20) }
		local kishu = Fukuhei.kishuOf(MIKATA_FUKUHEI, units, {}, PARAMS, jonins, mitooshi) :: Fukuhei.Kishu
		expect(kishu.kikkake).toBe("Butai")
		expect(kishu.target).toBe("Teki1")
		expect(kishu.jonin).toBe(nil)
		local saegirare = Fukuhei.saegirareOf(MIKATA_FUKUHEI, units, {}, PARAMS, jonins, mitooshi)
		expect(#saegirare).toBe(1)
		expect(saegirare[1].id).toBe("Jonin1")
		-- 本人が隔てられたので、率いる部隊の ID は添えない
		expect(saegirare[1].butai).toBe(nil)
	end
)

test(
	"率いる部隊が岩越しの上忍を除いても、ほかの見通せる相手（守備の部隊・別の上忍・部隊を失った上忍）がいればその相手で奇襲する",
	function()
		local mitooshi = mitooshiOf({ IWA }, nil)
		local iwagoshi = jonin("Jonin1", "Tekigun", 0, -10, "Teki1")
		-- 守備の部隊（南 36）
		local units = { unit("Teki1", "Tekigun", 0, -30), unit("Shubi", "Tekigun", 0, 36) }
		local shubi = Fukuhei.kishuOf(MIKATA_FUKUHEI, units, {}, PARAMS, { iwagoshi }, mitooshi) :: Fukuhei.Kishu
		expect(shubi.kikkake).toBe("Butai")
		expect(shubi.target).toBe("Shubi")
		-- 別の上忍（東 38）と、その上忍が率いる見通せる部隊（東 60）
		local futari = { iwagoshi, jonin("Jonin2", "Tekigun", 38, 0, "Teki2") }
		local withTeki2 = { unit("Teki1", "Tekigun", 0, -30), unit("Teki2", "Tekigun", 60, 0) }
		local other = Fukuhei.kishuOf(MIKATA_FUKUHEI, withTeki2, {}, PARAMS, futari, mitooshi) :: Fukuhei.Kishu
		expect(other.kikkake).toBe("Jonin")
		expect(other.jonin).toBe("Jonin2")
		expect(other.target).toBe("Teki2")
		-- 部隊を失った上忍（西 30）は本人だけを見る（交戦する部隊は無い）
		local tanki = { iwagoshi, jonin("Jonin3", "Tekigun", -30, 0, nil) }
		local alone = Fukuhei.kishuOf(MIKATA_FUKUHEI, { unit("Teki1", "Tekigun", 0, -30) }, {}, PARAMS, tanki, mitooshi) :: Fukuhei.Kishu
		expect(alone.kikkake).toBe("Jonin")
		expect(alone.jonin).toBe("Jonin3")
		expect(alone.target).toBe(nil)
	end
)

test(
	"部隊を失った上忍と首領は、岩があっても今までどおり本人だけを見て奇襲する（率いる部隊の兵数が 0 なら部隊を見ない）",
	function()
		local mitooshi = mitooshiOf({ IWA }, nil)
		local tanki = Fukuhei.kishuOf(
			MIKATA_FUKUHEI,
			{},
			{},
			PARAMS,
			{ jonin("Jonin1", "Tekigun", 0, -10, nil) },
			mitooshi
		)
		expect((tanki :: Fukuhei.Kishu).jonin).toBe("Jonin1")
		expect((tanki :: Fukuhei.Kishu).target).toBe(nil)
		-- 岩越しの兵数 0 の部隊を率いる上忍
		local zero = Fukuhei.kishuOf(
			MIKATA_FUKUHEI,
			{ unit("Empty", "Tekigun", 0, -30, 0) },
			{},
			PARAMS,
			{ jonin("Jonin2", "Tekigun", 0, -10, "Empty") },
			mitooshi
		) :: Fukuhei.Kishu
		expect(zero.jonin).toBe("Jonin2")
		expect(zero.target).toBe(nil)
		local shuryo = Fukuhei.kishuOf(
			MIKATA_FUKUHEI,
			{},
			{},
			PARAMS,
			{ jonin("Shuryo1", "Tekigun", 0, -10, nil, false, true) },
			mitooshi
		) :: Fukuhei.Kishu
		expect(shuryo.jonin).toBe("Shuryo1")
	end
)

test(
	"岩が消えたら、次の判定で本人をきっかけにし、岩のあった所の向こうの率いる部隊を相手にする",
	function()
		local jonins = { jonin("Jonin1", "Tekigun", 0, -10, "Teki1") }
		local units = { unit("Teki1", "Tekigun", 0, -30) }
		for _ = 1, 3 do
			expect(Fukuhei.kishuOf(MIKATA_FUKUHEI, units, {}, PARAMS, jonins, mitooshiOf({ IWA }, nil))).toBe(nil)
		end
		local kishu = Fukuhei.kishuOf(MIKATA_FUKUHEI, units, {}, PARAMS, jonins, mitooshiOf({}, nil)) :: Fukuhei.Kishu
		expect(kishu.kikkake).toBe("Jonin")
		expect(kishu.jonin).toBe("Jonin1")
		expect(kishu.target).toBe("Teki1")
	end
)

test(
	"道の障壁: 本人が同じ道にいても、率いる部隊が壁を挟んだ隣の道ならきっかけにせず、部隊も同じ道なら本人で奇襲する",
	function()
		local _, kabe = heikoKabe()
		local fukuhei = unit("Fukuhei1", "Mikatagun", 10, -150, 20, true)
		-- 本人は同じ西の道の上（北 25）、率いる部隊は東の道の上（壁越しに 30）
		local jonins = { jonin("Jonin1", "Tekigun", 10, -125, "Teki1") }
		local mukou = { unit("Teki1", "Tekigun", 40, -150) }
		expect(Fukuhei.kishuOf(fukuhei, mukou, {}, PARAMS, jonins, kabe)).toBe(nil)
		local saegirare = Fukuhei.saegirareOf(fukuhei, mukou, {}, PARAMS, jonins, kabe)
		expect(#saegirare).toBe(2)
		expect(saegirare[1].id).toBe("Jonin1")
		expect(saegirare[1].butai).toBe("Teki1")
		expect(saegirare[2].id).toBe("Teki1")
		-- ほかに同じ道の部隊（北 35）がいれば、その部隊で奇襲する
		local michi = { unit("Teki1", "Tekigun", 40, -150), unit("Michi", "Tekigun", 10, -115) }
		local other = Fukuhei.kishuOf(fukuhei, michi, {}, PARAMS, jonins, kabe) :: Fukuhei.Kishu
		expect(other.kikkake).toBe("Butai")
		expect(other.target).toBe("Michi")
		-- 率いる部隊も同じ道（南 50）なら、今までどおり本人で奇襲する
		local onaji = { unit("Teki1", "Tekigun", 10, -200) }
		local kishu = Fukuhei.kishuOf(fukuhei, onaji, {}, PARAMS, jonins, kabe) :: Fukuhei.Kishu
		expect(kishu.kikkake).toBe("Jonin")
		expect(kishu.target).toBe("Teki1")
		-- 本人が隣の道で率いる部隊が同じ道（北 30）なら、部隊の中心で奇襲する
		local tonari = { jonin("Jonin1", "Tekigun", 40, -140, "Teki1") }
		local butai = Fukuhei.kishuOf(fukuhei, { unit("Teki1", "Tekigun", 10, -120) }, {}, PARAMS, tonari, kabe) :: Fukuhei.Kishu
		expect(butai.kikkake).toBe("Butai")
		expect(butai.target).toBe("Teki1")
	end
)

test(
	"敵軍の伏兵部隊: 味方の上忍の本人はきっかけにせず、壁越しの味方の部隊も除き、見通せるプレイヤーで奇襲する（交戦する部隊は無い）",
	function()
		local _, kabe = heikoKabe()
		local teki = unit("Fukuhei2", "Tekigun", 10, -150, 20, true)
		-- 味方の上忍は同じ道（北 20）、率いる部隊は東の道の上（壁越しに 30）
		local jonins = { jonin("Mikata3", "Mikatagun", 10, -130, "Mikata1") }
		local units = { unit("Mikata1", "Mikatagun", 40, -150) }
		expect(Fukuhei.kishuOf(teki, units, {}, PARAMS, jonins, kabe)).toBe(nil)
		local saegirare = Fukuhei.saegirareOf(teki, units, {}, PARAMS, jonins, kabe)
		expect(#saegirare).toBe(1)
		expect(saegirare[1].kikkake).toBe("Butai")
		expect(saegirare[1].id).toBe("Mikata1")
		local player = Fukuhei.kishuOf(teki, units, { { x = 10, z = -120 } }, PARAMS, jonins, kabe) :: Fukuhei.Kishu
		expect(player.kikkake).toBe("Player")
		expect(player.target).toBe(nil)
		-- 味方の部隊も同じ道（南 25）なら、その部隊で奇襲する
		local onaji = { unit("Mikata1", "Mikatagun", 10, -175) }
		local butai = Fukuhei.kishuOf(teki, onaji, {}, PARAMS, jonins, kabe) :: Fukuhei.Kishu
		expect(butai.kikkake).toBe("Butai")
		expect(butai.target).toBe("Mikata1")
	end
)

test(
	"首領の本人が岩越しならきっかけにせず、岩の横から見通せる首領なら奇襲する",
	function()
		local mitooshi = mitooshiOf({ IWA }, nil)
		local iwagoshi = { jonin("Shuryo1", "Tekigun", 0, -30, nil, false, true) }
		expect(Fukuhei.kishuOf(MIKATA_FUKUHEI, {}, {}, PARAMS, iwagoshi, mitooshi)).toBe(nil)
		local yoko = { jonin("Shuryo1", "Tekigun", 30, -20, nil, false, true) }
		local kishu = Fukuhei.kishuOf(MIKATA_FUKUHEI, {}, {}, PARAMS, yoko, mitooshi) :: Fukuhei.Kishu
		expect(kishu.kikkake).toBe("Jonin")
		expect(kishu.jonin).toBe("Shuryo1")
		-- 岩越しの上忍と岩越しの部隊を除くと、見通せる首領が残る
		local jonins = {
			jonin("Jonin1", "Tekigun", 0, -32, nil),
			jonin("Shuryo1", "Tekigun", -30, 10, nil, false, true),
		}
		local units = { unit("Iwagoshi", "Tekigun", 0, -30) }
		local shuryo = Fukuhei.kishuOf(MIKATA_FUKUHEI, units, {}, PARAMS, jonins, mitooshi) :: Fukuhei.Kishu
		expect(shuryo.jonin).toBe("Shuryo1")
		local saegirare = Fukuhei.saegirareOf(MIKATA_FUKUHEI, units, {}, PARAMS, jonins, mitooshi)
		expect(#saegirare).toBe(2)
		expect(saegirare[1].kikkake).toBe("Jonin")
		expect(saegirare[1].id).toBe("Jonin1")
		expect(saegirare[2].kikkake).toBe("Butai")
	end
)

test(
	"敵軍の伏兵部隊も、岩越しの味方の部隊とプレイヤーでは奇襲せず、遮られないプレイヤーで奇襲する",
	function()
		local mitooshi = mitooshiOf({ IWA }, nil)
		local teki = unit("Fukuhei2", "Tekigun", 0, 0, 20, true)
		local units = { unit("Mikata1", "Mikatagun", 0, -30) }
		local iwagoshiPlayer = { { x = 5, z = -32 } }
		expect(Fukuhei.kishuOf(teki, units, iwagoshiPlayer, PARAMS, nil, mitooshi)).toBe(nil)
		local saegirare = Fukuhei.saegirareOf(teki, units, iwagoshiPlayer, PARAMS, nil, mitooshi)
		expect(#saegirare).toBe(2)
		expect(saegirare[1].kikkake).toBe("Butai")
		expect(saegirare[2].kikkake).toBe("Player")
		expect(saegirare[2].id).toBe(nil)
		-- 部隊の中心が岩越しでも、岩の手前のプレイヤー（南 20）がいれば、そのプレイヤーで奇襲する
		local players = { { x = 5, z = -32 }, { x = 0, z = 20 } }
		local kishu = Fukuhei.kishuOf(teki, units, players, PARAMS, nil, mitooshi) :: Fukuhei.Kishu
		expect(kishu.kikkake).toBe("Player")
		expect(kishu.distance).toBe(20)
		-- 岩が消えれば、今までどおりプレイヤーより相手の部隊が先
		local nashi = Fukuhei.kishuOf(teki, units, players, PARAMS, nil, mitooshiOf({}, nil)) :: Fukuhei.Kishu
		expect(nashi.kikkake).toBe("Butai")
		expect(nashi.target).toBe("Mikata1")
	end
)

test(
	"敵軍の伏兵部隊は、道の障壁の壁を挟んだ隣の道のプレイヤーでは奇襲せず、同じ道のプレイヤーで奇襲する",
	function()
		local _, kabe = heikoKabe()
		local teki = unit("Fukuhei2", "Tekigun", 10, -150, 20, true)
		expect(Fukuhei.kishuOf(teki, {}, { { x = 40, z = -150 } }, PARAMS, nil, kabe)).toBe(nil)
		local kishu = Fukuhei.kishuOf(teki, {}, { { x = 40, z = -150 }, { x = 10, z = -120 } }, PARAMS, nil, kabe) :: Fukuhei.Kishu
		expect(kishu.kikkake).toBe("Player")
		expect(kishu.distance).toBe(30)
		-- 隣の道の味方の部隊も壁越しなら除く
		expect(Fukuhei.kishuOf(teki, { unit("Mikata1", "Mikatagun", 40, -140) }, {}, PARAMS, nil, kabe)).toBe(nil)
	end
)

test("プレイヤーが何人来ていても、一番近いプレイヤーをきっかけにする", function()
	local teki = unit("Fukuhei2", "Tekigun", 0, 0, 20, true)
	local kishu = Fukuhei.kishuOf(teki, {}, { { x = 38, z = 0 }, { x = 0, z = 25 }, { x = 0, z = -30 } }, PARAMS) :: Fukuhei.Kishu
	expect(kishu.distance).toBe(25)
end)

-- 設置の制限（#113 の PM判断 2026-10-24 14:51「敵の目の前では伏兵を設置できない」）

-- 原点に軍 gun が伏兵を置くときの判定の入力
local function secchi(
	gun: any,
	units: { Fukuhei.Unit }?,
	kotai: { Fukuhei.Kotai }?,
	jonins: { Fukuhei.Jonin }?,
	players: { Fukuhei.Point }?
): Fukuhei.SecchiInput
	return {
		position = { x = 0, z = 0 },
		gun = gun,
		units = units or {},
		kotai = kotai or {},
		joninList = jonins or {},
		players = players or {},
	}
end

local function kotai(gun: any, x: number, z: number, butai: string?): Fukuhei.Kotai
	return { gun = gun, position = { x = x, z = z }, butai = butai }
end

test("相手が誰もいなければ置ける", function()
	expect(Fukuhei.secchiFukaOf(secchi("Mikatagun"), PARAMS)).toBe(nil)
	expect(#Fukuhei.secchiAiteOf(secchi("Mikatagun"), PARAMS)).toBe(0)
end)

test(
	"将だけ: 40 以内に倒れていない敵将（単騎・部隊を失った将も）か首領の本人がいれば断る。本人の位置で測る",
	function()
		-- 単騎の将（率いる部隊が無い）
		local tanki =
			Fukuhei.secchiFukaOf(secchi("Mikatagun", nil, nil, { jonin("Jonin1", "Tekigun", 0, 30, nil) }), PARAMS)
		expect(tanki and tanki.kind).toBe("Jonin")
		expect(tanki and tanki.id).toBe("Jonin1")
		expect(tanki and tanki.distance).toBe(30)
		-- 首領
		local shuryo = Fukuhei.secchiFukaOf(
			secchi("Mikatagun", nil, nil, { jonin("Shuryo1", "Tekigun", -20, 0, nil, false, true) }),
			PARAMS
		)
		expect(shuryo and shuryo.id).toBe("Shuryo1")
		-- 率いる部隊の中心が遠くても、本人が近ければ断る（部隊は兵数があっても中心が 40 の外）
		local led = Fukuhei.secchiAiteOf(
			secchi(
				"Mikatagun",
				{ unit("Teki1", "Tekigun", 0, 90) },
				nil,
				{ jonin("Jonin1", "Tekigun", 0, 35, "Teki1") }
			),
			PARAMS
		)
		expect(#led).toBe(1)
		expect(led[1].kind).toBe("Jonin")
	end
)

test(
	"一般兵だけ: 40 以内に兵数のある敵の部隊の中心か、敵の下忍の個体がいれば断る。部隊の中心が遠くても個体が近ければ断る",
	function()
		local center = Fukuhei.secchiFukaOf(secchi("Mikatagun", { unit("Shubi", "Tekigun", 25, 0) }), PARAMS)
		expect(center and center.kind).toBe("Butai")
		expect(center and center.id).toBe("Shubi")
		expect(center and center.distance).toBe(25)
		-- 部隊の中心は 60 で外。前に出た個体だけが 38 にいる
		local far = Fukuhei.secchiAiteOf(
			secchi(
				"Mikatagun",
				{ unit("Teki2", "Tekigun", 60, 0) },
				{ kotai("Tekigun", 38, 0, "Teki2"), kotai("Tekigun", 55, 0, "Teki2") }
			),
			PARAMS
		)
		expect(#far).toBe(1)
		expect(far[1].kind).toBe("Kotai")
		expect(far[1].id).toBe("Teki2")
		expect(far[1].distance).toBe(38)
		-- 部隊に属さない個体（窓口で出した敵）も生きている敵の兵として数える
		local madoguchi = Fukuhei.secchiFukaOf(secchi("Mikatagun", nil, { kotai("Tekigun", 0, -10, nil) }), PARAMS)
		expect(madoguchi and madoguchi.kind).toBe("Kotai")
		expect(madoguchi and madoguchi.id).toBe(nil)
	end
)

test("境界ちょうど 40 は断り、40 を少しでも超えれば置ける", function()
	local function at(distance: number): Fukuhei.SecchiAite?
		return Fukuhei.secchiFukaOf(
			secchi(
				"Mikatagun",
				{ unit("Teki1", "Tekigun", distance, 0) },
				{ kotai("Tekigun", 0, distance, "Teki1") },
				{ jonin("Jonin1", "Tekigun", -distance, 0, nil) }
			),
			PARAMS
		)
	end
	local edge = at(40)
	expect(edge and edge.distance).toBe(40)
	expect(
		#Fukuhei.secchiAiteOf(
			secchi(
				"Mikatagun",
				{ unit("Teki1", "Tekigun", 40, 0) },
				{ kotai("Tekigun", 0, 40, "Teki1") },
				{ jonin("Jonin1", "Tekigun", -40, 0, nil) }
			),
			PARAMS
		)
	).toBe(3)
	expect(at(40.01)).toBe(nil)
	-- 斜め（30, 30）は約 42.4 で外
	expect(Fukuhei.secchiFukaOf(secchi("Mikatagun", { unit("Teki1", "Tekigun", 30, 30) }), PARAMS)).toBe(nil)
	-- 距離は SecchiKinshiRadius だけで決まる（奇襲の距離とは別に変えられる）
	local wide = table.clone(PARAMS)
	wide.SecchiKinshiRadius = 60
	expect(Fukuhei.secchiFukaOf(secchi("Mikatagun", { unit("Teki1", "Tekigun", 50, 0) }), wide) ~= nil).toBe(true)
	expect(Fukuhei.secchiFukaOf(secchi("Mikatagun", { unit("Teki1", "Tekigun", 50, 0) }), PARAMS)).toBe(nil)
end)

test(
	"兵数 0 の部隊（中心も個体も）・倒れた将・潜んでいる敵の伏兵部隊（中心も個体も）・味方の部隊と将と個体とプレイヤーでは断らない",
	function()
		local input = secchi("Mikatagun", {
			unit("Empty", "Tekigun", 5, 0, 0),
			unit("HiddenTeki", "Tekigun", 0, 5, 20, true),
			unit("Mikata1", "Mikatagun", 3, 3),
		}, {
			kotai("Tekigun", 6, 0, "Empty"),
			kotai("Tekigun", 0, 6, "HiddenTeki"),
			kotai("Mikatagun", 2, 2, "Mikata1"),
		}, {
			jonin("Taoreta", "Tekigun", 1, 1, nil, true),
			jonin("Taoreta2", "Tekigun", -1, 1, "Teki9", true, true),
			jonin("Mikata3", "Mikatagun", 1, -1, "Mikata1"),
		}, { { x = 0, z = 1 } })
		expect(#Fukuhei.secchiAiteOf(input, PARAMS)).toBe(0)
	end
)

test(
	"敵軍の側の設置: 40 以内の味方のプレイヤー・味方の部隊の中心と個体・味方の将で断り、敵軍の部隊と将では断らない",
	function()
		local player =
			Fukuhei.secchiFukaOf(secchi("Tekigun", nil, nil, nil, { { x = 100, z = 0 }, { x = 0, z = 30 } }), PARAMS)
		expect(player and player.kind).toBe("Player")
		expect(player and player.id).toBe(nil)
		expect(player and player.distance).toBe(30)
		expect(Fukuhei.secchiFukaOf(secchi("Tekigun", nil, nil, nil, { { x = 41, z = 0 } }), PARAMS)).toBe(nil)
		local butai = Fukuhei.secchiFukaOf(secchi("Tekigun", { unit("Mikata1", "Mikatagun", 0, -20) }), PARAMS)
		expect(butai and butai.id).toBe("Mikata1")
		local kotaiOnly = Fukuhei.secchiFukaOf(
			secchi("Tekigun", { unit("Mikata1", "Mikatagun", 80, 0) }, { kotai("Mikatagun", 39, 0, "Mikata1") }),
			PARAMS
		)
		expect(kotaiOnly and kotaiOnly.kind).toBe("Kotai")
		local mikataJonin =
			Fukuhei.secchiFukaOf(secchi("Tekigun", nil, nil, { jonin("Mikata3", "Mikatagun", 10, 0, nil) }), PARAMS)
		expect(mikataJonin and mikataJonin.id).toBe("Mikata3")
		-- 自分の軍（敵軍）の部隊・個体・将・首領は相手ではない
		local own = secchi(
			"Tekigun",
			{ unit("Teki1", "Tekigun", 5, 0) },
			{ kotai("Tekigun", 3, 0, "Teki1") },
			{ jonin("Jonin1", "Tekigun", 2, 0, "Teki1"), jonin("Shuryo1", "Tekigun", 0, 2, nil, false, true) }
		)
		expect(Fukuhei.secchiFukaOf(own, PARAMS)).toBe(nil)
	end
)

test("近い順に並べ、先頭が一番近い相手", function()
	local list = Fukuhei.secchiAiteOf(
		secchi(
			"Mikatagun",
			{ unit("Teki1", "Tekigun", 35, 0) },
			{ kotai("Tekigun", 12, 0, "Teki1") },
			{ jonin("Jonin1", "Tekigun", 0, 20, "Teki1") }
		),
		PARAMS
	)
	expect(#list).toBe(3)
	expect(list[1].kind).toBe("Kotai")
	expect(list[2].kind).toBe("Jonin")
	expect(list[3].kind).toBe("Butai")
	local fuka = Fukuhei.secchiFukaOf(
		secchi(
			"Mikatagun",
			{ unit("Teki1", "Tekigun", 35, 0) },
			{ kotai("Tekigun", 12, 0, "Teki1") },
			{ jonin("Jonin1", "Tekigun", 0, 20, "Teki1") }
		),
		PARAMS
	)
	expect(fuka and fuka.distance).toBe(12)
end)

-- 設置地点から岩か壁に隔てられた相手（#114 の PM判断 2026-10-27 13:51 の2「設置時の『敵が40以内』は、近くで見通せる相手がいれば
-- 従来どおり禁止し、岩・壁で隔てられた相手だけなら禁止対象から除く。設置点への補正後の位置で判定し、遮蔽が消えれば既存の奇襲判定を
-- 使う。目の前での設置禁止や近くの有効な敵を無視しない」）。見通しの関数は奇襲の判定と同じ

test(
	"岩越しの相手（部隊の中心・個体・上忍の本人）だけが 40 の内なら置け、除いた相手は secchiSaegirareOf に近い順で出る",
	function()
		local input = secchi(
			"Mikatagun",
			{ unit("Teki1", "Tekigun", 0, -30) },
			{ kotai("Tekigun", 5, -28, "Teki1") },
			{ jonin("Jonin1", "Tekigun", -5, -35, "Teki1") }
		)
		input.mitooshi = mitooshiOf({ IWA }, nil)
		expect(Fukuhei.secchiFukaOf(input, PARAMS)).toBe(nil)
		expect(#Fukuhei.secchiAiteOf(input, PARAMS)).toBe(0)
		local saegirare = Fukuhei.secchiSaegirareOf(input, PARAMS)
		expect(#saegirare).toBe(3)
		expect(saegirare[1].kind).toBe("Kotai")
		expect(saegirare[2].kind).toBe("Butai")
		expect(saegirare[2].id).toBe("Teki1")
		expect(saegirare[2].distance).toBe(30)
		expect(saegirare[3].kind).toBe("Jonin")
		expect(saegirare[3].id).toBe("Jonin1")
		-- 関数を渡さなければ今までどおり距離だけで断る
		input.mitooshi = nil
		expect((Fukuhei.secchiFukaOf(input, PARAMS) :: Fukuhei.SecchiAite).kind).toBe("Kotai")
		expect(#Fukuhei.secchiSaegirareOf(input, PARAMS)).toBe(0)
	end
)

test(
	"岩越しの相手と見通せる相手が両方 40 の内にいれば、見通せる相手で今までどおり断る（岩越しの部隊の個体も手前に出ていれば数える）",
	function()
		local input = secchi(
			"Mikatagun",
			{ unit("Iwagoshi", "Tekigun", 0, -30), unit("Konata", "Tekigun", 0, 36) },
			{ kotai("Tekigun", 15, 0, "Iwagoshi") },
			{ jonin("Jonin1", "Tekigun", 0, -33, "Iwagoshi") }
		)
		input.mitooshi = mitooshiOf({ IWA }, nil)
		local fuka = Fukuhei.secchiFukaOf(input, PARAMS) :: Fukuhei.SecchiAite
		expect(fuka.kind).toBe("Kotai")
		expect(fuka.id).toBe("Iwagoshi")
		expect(fuka.distance).toBe(15)
		local list = Fukuhei.secchiAiteOf(input, PARAMS)
		expect(#list).toBe(2)
		expect(list[2].kind).toBe("Butai")
		expect(list[2].id).toBe("Konata")
		local saegirare = Fukuhei.secchiSaegirareOf(input, PARAMS)
		expect(#saegirare).toBe(2)
		expect(saegirare[1].id).toBe("Iwagoshi")
		expect(saegirare[2].id).toBe("Jonin1")
		-- 岩の横（東 30・北 20）から見通せる部隊も断る相手
		local yoko = secchi("Mikatagun", { unit("Yoko", "Tekigun", 30, -20) })
		yoko.mitooshi = mitooshiOf({ IWA }, nil)
		expect((Fukuhei.secchiFukaOf(yoko, PARAMS) :: Fukuhei.SecchiAite).id).toBe("Yoko")
	end
)

test(
	"岩越しの相手だけなら置け、置いた後に岩が消えれば次の奇襲の判定でその相手で奇襲する（遮蔽が消えれば既存の奇襲判定）",
	function()
		local units = { unit("Teki1", "Tekigun", 0, -30) }
		local input = secchi("Mikatagun", units)
		input.mitooshi = mitooshiOf({ IWA }, nil)
		expect(Fukuhei.secchiFukaOf(input, PARAMS)).toBe(nil)
		-- 原点に置いた伏兵部隊は、岩がある間は潜み続け、岩が消えれば奇襲する
		expect(Fukuhei.kishuOf(MIKATA_FUKUHEI, units, {}, PARAMS, nil, mitooshiOf({ IWA }, nil))).toBe(nil)
		local kishu = Fukuhei.kishuOf(MIKATA_FUKUHEI, units, {}, PARAMS, nil, mitooshiOf({}, nil)) :: Fukuhei.Kishu
		expect(kishu.target).toBe("Teki1")
		-- 岩が消えた後の設置は、今までどおり断る
		input.mitooshi = mitooshiOf({}, nil)
		expect((Fukuhei.secchiFukaOf(input, PARAMS) :: Fukuhei.SecchiAite).id).toBe("Teki1")
	end
)

test(
	"道の障壁: 壁を挟んだ隣の道の相手だけなら置け、同じ道の相手がいれば断る。味方軍の設置も敵軍の設置も同じ",
	function()
		local _, kabe = heikoKabe()
		local function at(
			gun: any,
			units: { Fukuhei.Unit }?,
			kotaiList: { Fukuhei.Kotai }?,
			jonins: { Fukuhei.Jonin }?,
			players: { Fukuhei.Point }?
		): Fukuhei.SecchiInput
			local input = secchi(gun, units, kotaiList, jonins, players)
			input.position = { x = 10, z = -150 }
			input.mitooshi = kabe
			return input
		end
		-- 味方軍の設置: 東の道の敵の部隊の中心（30）・個体（32）・上忍の本人（36.1）だけ
		local mikata = at(
			"Mikatagun",
			{ unit("Teki1", "Tekigun", 40, -150) },
			{ kotai("Tekigun", 42, -150, "Teki1") },
			{ jonin("Jonin1", "Tekigun", 40, -170, "Teki1") }
		)
		expect(Fukuhei.secchiFukaOf(mikata, PARAMS)).toBe(nil)
		expect(#Fukuhei.secchiSaegirareOf(mikata, PARAMS)).toBe(3)
		-- 同じ道に出た敵の個体（北 30）がいれば断る
		table.insert(mikata.kotai, kotai("Tekigun", 10, -120, "Teki1"))
		local fuka = Fukuhei.secchiFukaOf(mikata, PARAMS) :: Fukuhei.SecchiAite
		expect(fuka.kind).toBe("Kotai")
		expect(fuka.distance).toBe(30)
		-- 敵軍の設置: 東の道のプレイヤー（30）・味方の部隊（30）だけなら置け、同じ道のプレイヤー（北 20）がいれば断る
		local teki = at("Tekigun", { unit("Mikata1", "Mikatagun", 40, -150) }, nil, nil, { { x = 40, z = -150 } })
		expect(Fukuhei.secchiFukaOf(teki, PARAMS)).toBe(nil)
		local tekiSaegirare = Fukuhei.secchiSaegirareOf(teki, PARAMS)
		expect(#tekiSaegirare).toBe(2)
		expect(tekiSaegirare[1].kind).toBe("Butai")
		expect(tekiSaegirare[2].kind).toBe("Player")
		table.insert(teki.players, { x = 10, z = -130 })
		local player = Fukuhei.secchiFukaOf(teki, PARAMS) :: Fukuhei.SecchiAite
		expect(player.kind).toBe("Player")
		expect(player.distance).toBe(20)
	end
)

test(
	"設置点への補正後の位置で見る: 道の外（壁の中）に立って使っても、範囲の中へ寄せた点から見通せる相手で断り、壁越しの相手は除く",
	function()
		local hani, kabe = heikoKabe()
		-- 西の道の東の縁の外（x 23。縁は x 20、東の道の縁は x 30）に立つ。寄せた点は西の道の縁
		expect(MichiShoheki.contains(hani, 23, -150)).toBe(false)
		local x, z = MichiShoheki.clamp(hani, 23, -150, 0)
		expect(MichiShoheki.contains(hani, x, z)).toBe(true)
		expect(x < 23).toBe(true)
		-- 東の道の部隊（立った所から 17、寄せた点から壁越し）は数えない
		local input = secchi("Mikatagun", { unit("Teki1", "Tekigun", 40, -150) })
		input.position = { x = x, z = z }
		input.mitooshi = kabe
		expect(Fukuhei.secchiFukaOf(input, PARAMS)).toBe(nil)
		expect(#Fukuhei.secchiSaegirareOf(input, PARAMS)).toBe(1)
		-- 西の道の部隊（寄せた点から北 30）は断る相手
		table.insert(input.units, unit("Michi", "Tekigun", x, z + 30))
		expect((Fukuhei.secchiFukaOf(input, PARAMS) :: Fukuhei.SecchiAite).id).toBe("Michi")
	end
)

-- 合流する前の増援の部隊（#113 の PM判断 2026-10-27 17:48「合流途上の増援部隊を伏兵の奇襲対象から一時的に外し、伏兵は潜伏を
-- 維持する」「敵味方共通」「増援が合流して通常の対象になった後は、既存の距離・見通し・対象条件に従い」）

-- 上忍 joninId へ合流する前の増援の部隊（FukuheiService の unitOf が ButaiService.zoenOf を添えるのと同じ形）
local function zoenUnit(id: string, gun: any, x: number, z: number, joninId: string, heisu: number?): Fukuhei.Unit
	local result = unit(id, gun, x, z, heisu or 5)
	result.zoen = joninId
	return result
end

test(
	"増援の部隊の中心しか半径の中にいなければ奇襲せず潜み続け、外した増援は zoenHazushiOf に近い順で合流する上忍とともに出る",
	function()
		local units = {
			zoenUnit("Zoen2", "Tekigun", 0, 30, "Jonin1"),
			zoenUnit("Zoen1", "Tekigun", 10, 0, "Jonin2"),
			zoenUnit("Soto", "Tekigun", 41, 0, "Jonin1"),
			zoenUnit("Kara", "Tekigun", 5, 5, "Jonin1", 0),
		}
		expect(Fukuhei.kishuOf(MIKATA_FUKUHEI, units, {}, PARAMS)).toBe(nil)
		-- 上忍と首領の本人を渡しても、半径の外なら増援では奇襲しない
		expect(Fukuhei.kishuOf(MIKATA_FUKUHEI, units, {}, PARAMS, { jonin("Jonin1", "Tekigun", 0, 200, nil) })).toBe(
			nil
		)
		-- 半径の外の増援と兵数の無い増援は出さない
		local hazushi = Fukuhei.zoenHazushiOf(MIKATA_FUKUHEI, units, PARAMS)
		expect(#hazushi).toBe(2)
		expect(hazushi[1].id).toBe("Zoen1")
		expect(hazushi[1].distance).toBe(10)
		expect(hazushi[1].zoen).toBe("Jonin2")
		expect(hazushi[2].id).toBe("Zoen2")
		expect(hazushi[2].distance).toBe(30)
		expect(hazushi[2].zoen).toBe("Jonin1")
		-- 増援は隔てられた相手ではないので、saegirareOf には出ない
		expect(#Fukuhei.saegirareOf(MIKATA_FUKUHEI, units, {}, PARAMS, nil, mitooshiOf({}, nil))).toBe(0)
	end
)

test(
	"増援と通常の部隊がどちらも半径の中なら、増援のほうが近くても通常の部隊で奇襲し、交戦の相手もその部隊",
	function()
		local zoenButai = zoenUnit("Zoen1", "Tekigun", 0, 10, "Jonin1")
		local teki = unit("Teki2", "Tekigun", 0, 35)
		for _, units in { { zoenButai, teki }, { teki, zoenButai } } do
			local kishu = Fukuhei.kishuOf(MIKATA_FUKUHEI, units, {}, PARAMS) :: Fukuhei.Kishu
			expect(kishu.kikkake).toBe("Butai")
			expect(kishu.target).toBe("Teki2")
			expect(kishu.distance).toBe(35)
			local hazushi = Fukuhei.zoenHazushiOf(MIKATA_FUKUHEI, units, PARAMS)
			expect(#hazushi).toBe(1)
			expect(hazushi[1].id).toBe("Zoen1")
		end
		-- 部隊を率いる上忍（本人 38）がいれば、今までどおり上忍の本人が先で、相手は率いる部隊（増援ではない）
		local jonins = { jonin("Jonin1", "Tekigun", 0, 38, "Teki1") }
		local withLed = { zoenButai, teki, unit("Teki1", "Tekigun", 0, 120) }
		local honnin = Fukuhei.kishuOf(MIKATA_FUKUHEI, withLed, {}, PARAMS, jonins) :: Fukuhei.Kishu
		expect(honnin.kikkake).toBe("Jonin")
		expect(honnin.target).toBe("Teki1")
	end
)

test(
	"増援の印が無ければ（上忍が撃破されて印が外れた部隊・合流した後の将の部隊）、今までどおり一番近い部隊で奇襲する",
	function()
		-- 印を外した後（ButaiService.setZoen の nil）の部隊は、通常の部隊と同じ
		local hazureta = unit("Zoen1", "Tekigun", 0, 10, 5)
		local units = { hazureta, unit("Teki2", "Tekigun", 0, 35) }
		local kishu = Fukuhei.kishuOf(MIKATA_FUKUHEI, units, {}, PARAMS) :: Fukuhei.Kishu
		expect(kishu.kikkake).toBe("Butai")
		expect(kishu.target).toBe("Zoen1")
		expect(kishu.distance).toBe(10)
		expect(#Fukuhei.zoenHazushiOf(MIKATA_FUKUHEI, units, PARAMS)).toBe(0)
		-- 合流した後は増援の部隊が外れ、兵は将の部隊に入る（将の部隊の中心で今までどおり奇襲する）
		local gouryu = Fukuhei.kishuOf(MIKATA_FUKUHEI, { unit("Teki1", "Tekigun", 0, 12, 35) }, {}, PARAMS) :: Fukuhei.Kishu
		expect(gouryu.target).toBe("Teki1")
		-- 同じ位置の増援が、印を持つ間は奇襲せず、印が外れた次の判定で奇襲する
		local before = zoenUnit("Zoen3", "Tekigun", 20, 0, "Jonin1")
		expect(Fukuhei.kishuOf(MIKATA_FUKUHEI, { before }, {}, PARAMS)).toBe(nil)
		before.zoen = nil
		expect((Fukuhei.kishuOf(MIKATA_FUKUHEI, { before }, {}, PARAMS) :: Fukuhei.Kishu).target).toBe("Zoen3")
	end
)

test(
	"上忍の本人がきっかけの判定は、近くを走る増援の有無で変わらない（部隊を率いる上忍・部隊を失って増援を待つ上忍・半径の外の上忍）",
	function()
		-- 部隊を率いる上忍（本人 38、率いる部隊は遠く 120）と、その上忍へ走る増援（10）
		local jonins = { jonin("Jonin1", "Tekigun", 0, 38, "Teki1") }
		local withZoen = { unit("Teki1", "Tekigun", 0, 120), zoenUnit("Zoen1", "Tekigun", 0, 10, "Jonin1") }
		local without = { unit("Teki1", "Tekigun", 0, 120) }
		for _, units in { withZoen, without } do
			local kishu = Fukuhei.kishuOf(MIKATA_FUKUHEI, units, {}, PARAMS, jonins) :: Fukuhei.Kishu
			expect(kishu.kikkake).toBe("Jonin")
			expect(kishu.jonin).toBe("Jonin1")
			expect(kishu.target).toBe("Teki1")
			expect(kishu.distance).toBe(38)
		end
		-- 部隊を失った上忍の本人（30）は、走って来る増援（5）が近くても本人で奇襲する（交戦する部隊は無い。今までどおり）
		local tanki = { jonin("Jonin2", "Tekigun", 30, 0, nil) }
		for _, units in { { zoenUnit("Zoen2", "Tekigun", 5, 0, "Jonin2") }, {} } do
			local kishu = Fukuhei.kishuOf(MIKATA_FUKUHEI, units, {}, PARAMS, tanki) :: Fukuhei.Kishu
			expect(kishu.kikkake).toBe("Jonin")
			expect(kishu.jonin).toBe("Jonin2")
			expect(kishu.target).toBe(nil)
			expect(kishu.distance).toBe(30)
		end
		-- 上忍が半径の外なら、増援だけでは奇襲しない
		local far = { jonin("Jonin1", "Tekigun", 0, 41, "Teki1") }
		expect(Fukuhei.kishuOf(MIKATA_FUKUHEI, withZoen, {}, PARAMS, far)).toBe(nil)
		-- 首領の本人は部隊の後の順。増援を外すので、増援が近くても首領で奇襲する
		local shuryo = { jonin("Shuryo1", "Tekigun", 0, -30, nil, false, true) }
		local kishu = Fukuhei.kishuOf(
			MIKATA_FUKUHEI,
			{ zoenUnit("Zoen3", "Tekigun", 0, 5, "Jonin1") },
			{},
			PARAMS,
			shuryo
		) :: Fukuhei.Kishu
		expect(kishu.kikkake).toBe("Jonin")
		expect(kishu.jonin).toBe("Shuryo1")
		expect(kishu.target).toBe(nil)
	end
)

test(
	"敵軍の伏兵部隊も、味方軍の増援だけでは奇襲せず、プレイヤーか味方軍の通常の部隊がいればその相手で奇襲する",
	function()
		local teki = unit("Fukuhei2", "Tekigun", 0, 0, 20, true)
		local units = { zoenUnit("MikataZoen1", "Mikatagun", 0, 10, "Mikata3") }
		expect(Fukuhei.kishuOf(teki, units, {}, PARAMS)).toBe(nil)
		local hazushi = Fukuhei.zoenHazushiOf(teki, units, PARAMS)
		expect(#hazushi).toBe(1)
		expect(hazushi[1].id).toBe("MikataZoen1")
		expect(hazushi[1].zoen).toBe("Mikata3")
		-- プレイヤー（部隊の後の順）がいれば、増援が近くてもそのプレイヤーで奇襲する
		local players = { { x = 0, z = -30 } }
		local player = Fukuhei.kishuOf(teki, units, players, PARAMS) :: Fukuhei.Kishu
		expect(player.kikkake).toBe("Player")
		expect(player.target).toBe(nil)
		expect(player.distance).toBe(30)
		-- 味方軍の通常の部隊がいれば、プレイヤーより先にその部隊
		local withButai = { units[1], unit("Mikata1", "Mikatagun", 0, 38) }
		local butai = Fukuhei.kishuOf(teki, withButai, players, PARAMS) :: Fukuhei.Kishu
		expect(butai.kikkake).toBe("Butai")
		expect(butai.target).toBe("Mikata1")
		-- 自分の軍（敵軍）の増援は、もともと相手ではない
		expect(#Fukuhei.zoenHazushiOf(teki, { zoenUnit("TekiZoen1", "Tekigun", 0, 10, "Jonin1") }, PARAMS)).toBe(0)
		expect(#Fukuhei.zoenHazushiOf(MIKATA_FUKUHEI, units, PARAMS)).toBe(0)
	end
)

test(
	"岩越しの増援も zoenHazushiOf に出して saegirareOf には出さず、見通せる増援と岩越しの部隊しかいなければ潜み続ける",
	function()
		local mitooshi = mitooshiOf({ IWA }, nil)
		-- 見通せる増援（南 10）と岩越しの増援（北 30）と、岩越しの通常の部隊（北 30）
		local units = {
			zoenUnit("Zoen1", "Tekigun", 0, 10, "Jonin1"),
			zoenUnit("Zoen2", "Tekigun", 5, -30, "Jonin1"),
			unit("Iwagoshi", "Tekigun", 0, -30),
		}
		expect(Fukuhei.kishuOf(MIKATA_FUKUHEI, units, {}, PARAMS, nil, mitooshi)).toBe(nil)
		local saegirare = Fukuhei.saegirareOf(MIKATA_FUKUHEI, units, {}, PARAMS, nil, mitooshi)
		expect(#saegirare).toBe(1)
		expect(saegirare[1].id).toBe("Iwagoshi")
		local hazushi = Fukuhei.zoenHazushiOf(MIKATA_FUKUHEI, units, PARAMS)
		expect(#hazushi).toBe(2)
		expect(hazushi[1].id).toBe("Zoen1")
		expect(hazushi[2].id).toBe("Zoen2")
		-- 岩が消えれば、増援ではなく岩のあった所の向こうの通常の部隊で奇襲する
		local kishu = Fukuhei.kishuOf(MIKATA_FUKUHEI, units, {}, PARAMS, nil, mitooshiOf({}, nil)) :: Fukuhei.Kishu
		expect(kishu.target).toBe("Iwagoshi")
		-- 道の障壁: 同じ道の増援しかいなければ潜み続け、同じ道の通常の部隊で奇襲する（壁越しの部隊は今までどおり除く）
		local _, kabe = heikoKabe()
		local fukuhei = unit("Fukuhei1", "Mikatagun", 10, -150, 20, true)
		local michi = { zoenUnit("Zoen3", "Tekigun", 10, -130, "Jonin1"), unit("Mukou", "Tekigun", 40, -150) }
		expect(Fukuhei.kishuOf(fukuhei, michi, {}, PARAMS, nil, kabe)).toBe(nil)
		table.insert(michi, unit("Michi", "Tekigun", 10, -115))
		expect((Fukuhei.kishuOf(fukuhei, michi, {}, PARAMS, nil, kabe) :: Fukuhei.Kishu).target).toBe("Michi")
	end
)

test(
	"設置を断る判定は今までどおり、合流する前の増援の部隊の中心と個体も数える（奇襲のきっかけから外すのとは別）",
	function()
		local center =
			Fukuhei.secchiFukaOf(secchi("Mikatagun", { zoenUnit("Zoen1", "Tekigun", 25, 0, "Jonin1") }), PARAMS)
		expect(center and center.kind).toBe("Butai")
		expect(center and center.id).toBe("Zoen1")
		expect(center and center.distance).toBe(25)
		local kotaiOnly = Fukuhei.secchiFukaOf(
			secchi("Mikatagun", { zoenUnit("Zoen1", "Tekigun", 90, 0, "Jonin1") }, { kotai("Tekigun", 30, 0, "Zoen1") }),
			PARAMS
		)
		expect(kotaiOnly and kotaiOnly.kind).toBe("Kotai")
		expect(kotaiOnly and kotaiOnly.id).toBe("Zoen1")
		-- 敵軍の伏兵も同じ
		local teki =
			Fukuhei.secchiFukaOf(secchi("Tekigun", { zoenUnit("MikataZoen1", "Mikatagun", 0, 20, "Mikata3") }), PARAMS)
		expect(teki and teki.id).toBe("MikataZoen1")
	end
)

-- 追撃（#113 の PM判断 2026-10-24 00:40「伏兵は発動のきっかけとなった敵将を初期優先標的にし…」）

test(
	"追う将は、きっかけの上忍の本人か、きっかけの部隊を率いる上忍。首領・倒れた上忍・上忍のいない部隊・敵軍の伏兵部隊は追わない",
	function()
		local jonins = {
			jonin("Jonin1", "Tekigun", 0, 30, "Teki1"),
			jonin("Jonin2", "Tekigun", 0, 60, nil),
			jonin("Taoreta", "Tekigun", 0, 20, "Teki9", true),
			jonin("Shuryo1", "Tekigun", 0, 10, nil, false, true),
			jonin("Mikata3", "Mikatagun", 0, 5, "Mikata1"),
		}
		local function kishu(kikkake: Fukuhei.Kikkake, target: string?, joninId: string?): Fukuhei.Kishu
			return { kikkake = kikkake, target = target, jonin = joninId, distance = 10 }
		end
		expect(Fukuhei.tsuigekiSakiOf(MIKATA_FUKUHEI, kishu("Jonin", "Teki1", "Jonin1"), jonins)).toBe("Jonin1")
		expect(Fukuhei.tsuigekiSakiOf(MIKATA_FUKUHEI, kishu("Jonin", nil, "Jonin2"), jonins)).toBe("Jonin2")
		-- 部隊の接近でも、その部隊を率いる上忍を追う
		expect(Fukuhei.tsuigekiSakiOf(MIKATA_FUKUHEI, kishu("Butai", "Teki1", nil), jonins)).toBe("Jonin1")
		-- 上忍のいない守備の部隊・倒れた上忍の部隊・首領・プレイヤー
		expect(Fukuhei.tsuigekiSakiOf(MIKATA_FUKUHEI, kishu("Butai", "Shubi", nil), jonins)).toBe(nil)
		expect(Fukuhei.tsuigekiSakiOf(MIKATA_FUKUHEI, kishu("Butai", "Teki9", nil), jonins)).toBe(nil)
		expect(Fukuhei.tsuigekiSakiOf(MIKATA_FUKUHEI, kishu("Jonin", nil, "Shuryo1"), jonins)).toBe(nil)
		expect(Fukuhei.tsuigekiSakiOf(MIKATA_FUKUHEI, kishu("Player", nil, nil), jonins)).toBe(nil)
		-- 敵軍の伏兵部隊には広げない
		local teki = unit("Fukuhei2", "Tekigun", 0, 0, 20, true)
		expect(Fukuhei.tsuigekiSakiOf(teki, kishu("Butai", "Mikata1", nil), jonins)).toBe(nil)
	end
)

-- 伏兵部隊（原点）から見た追撃の判断の入力
local function tsuigekiInput(
	honnin: Fukuhei.Jonin?,
	joninButai: string?,
	aiteList: { string }?,
	hanareByo: number?,
	iwaTomari: boolean?
): Fukuhei.TsuigekiInput
	return {
		position = { x = 0, z = 0 },
		aiteList = aiteList or {},
		iwaTomari = iwaTomari == true,
		jonin = honnin,
		joninButai = joninButai,
		hanareByo = hanareByo or 0,
	}
end

test(
	"将が兵数のある部隊を率いていれば、その部隊と交戦する（ほかの部隊と交戦中でも加わる。交戦していれば接している）",
	function()
		local result =
			Fukuhei.tsuigekiOf(tsuigekiInput(jonin("Jonin1", "Tekigun", 0, 50, "Teki1"), "Teki1"), PARAMS, 30)
		expect(result.owari).toBe(nil)
		expect(result.kind).toBe("Butai")
		expect(result.butai).toBe("Teki1")
		expect(result.sesshoku).toBe(false)
		expect(result.hajimeru).toBe(true)
		expect(result.kyori).toBe(50)
		local joined = Fukuhei.tsuigekiOf(
			tsuigekiInput(jonin("Jonin1", "Tekigun", 0, 50, "Teki1"), "Teki1", { "Shubi", "Teki1" }),
			PARAMS,
			30
		)
		expect(joined.kind).toBe("Butai")
		expect(joined.sesshoku).toBe(true)
		expect(joined.hajimeru).toBe(false)
	end
)

test(
	"将が単騎（兵 0・部隊なし）なら本人の位置へ向かい、交戦を始める距離の内で接する",
	function()
		local result = Fukuhei.tsuigekiOf(tsuigekiInput(jonin("Jonin1", "Tekigun", 30, 40, nil)), PARAMS, 30)
		expect(result.kind).toBe("Honnin")
		expect(result.position).toEqual({ x = 30, z = 40 })
		expect(result.kyori).toBe(50)
		expect(result.sesshoku).toBe(false)
		expect(Fukuhei.tsuigekiOf(tsuigekiInput(jonin("Jonin1", "Tekigun", 0, 30, nil)), PARAMS, 30).sesshoku).toBe(
			true
		)
		expect(Fukuhei.tsuigekiOf(tsuigekiInput(jonin("Jonin1", "Tekigun", 0, 30.01, nil)), PARAMS, 30).sesshoku).toBe(
			false
		)
	end
)

test(
	"随伴の兵が全滅しても同じ将を本人で追い、増援が合流して部隊 ID が変わればその部隊と交戦する",
	function()
		-- 部隊ありで交戦 → 部隊が消えて単騎 → 増援の新しい部隊を率いる
		local honnin = jonin("Jonin1", "Tekigun", 0, 20, "Teki1")
		expect(Fukuhei.tsuigekiOf(tsuigekiInput(honnin, "Teki1", { "Teki1" }), PARAMS, 30).kind).toBe("Butai")
		local tanki = jonin("Jonin1", "Tekigun", 0, 20, nil)
		local alone = Fukuhei.tsuigekiOf(tsuigekiInput(tanki), PARAMS, 30)
		expect(alone.kind).toBe("Honnin")
		expect(alone.sesshoku).toBe(true)
		local zoen = jonin("Jonin1", "Tekigun", 0, 20, "Zoen3")
		local again = Fukuhei.tsuigekiOf(tsuigekiInput(zoen, "Zoen3", {}), PARAMS, 30)
		expect(again.kind).toBe("Butai")
		expect(again.butai).toBe("Zoen3")
	end
)

test("将が倒れたか戦場にいなければ、追うのをやめる（Gekiha）", function()
	expect(Fukuhei.tsuigekiOf(tsuigekiInput(nil), PARAMS, 30).owari).toBe("Gekiha")
	local taoreta = jonin("Jonin1", "Tekigun", 0, 10, nil, true)
	local result = Fukuhei.tsuigekiOf(tsuigekiInput(taoreta), PARAMS, 30)
	expect(result.owari).toBe("Gekiha")
	expect(result.kind).toBe(nil)
end)

test(
	"将の本人が TsuigekiRadius より離れたら追うのをやめる（Hanare。ちょうどなら追う）",
	function()
		expect(Fukuhei.tsuigekiOf(tsuigekiInput(jonin("Jonin1", "Tekigun", 0, 80, nil)), PARAMS, 30).kind).toBe(
			"Honnin"
		)
		local far = Fukuhei.tsuigekiOf(tsuigekiInput(jonin("Jonin1", "Tekigun", 0, 80.01, nil)), PARAMS, 30)
		expect(far.owari).toBe("Hanare")
		expect(far.kyori).toBe(80.01)
		-- 将の部隊と交戦していても、本人が離れたらやめる（部隊との交戦はそのまま残る）
		local butai = Fukuhei.tsuigekiOf(
			tsuigekiInput(jonin("Jonin1", "Tekigun", 0, 90, "Teki1"), "Teki1", { "Teki1" }),
			PARAMS,
			30
		)
		expect(butai.owari).toBe("Hanare")
	end
)

test(
	"本人へ向かう一歩が落石の岩の手前で止められたら、追うのをやめる（Iwa。岩を越えない）",
	function()
		local result =
			Fukuhei.tsuigekiOf(tsuigekiInput(jonin("Jonin1", "Tekigun", 0, 50, nil), nil, {}, 1, true), PARAMS, 30)
		expect(result.owari).toBe("Iwa")
		-- 将の部隊と交戦している間は動かないので見ない
		local butai = Fukuhei.tsuigekiOf(
			tsuigekiInput(jonin("Jonin1", "Tekigun", 0, 50, "Teki1"), "Teki1", { "Teki1" }, 1, true),
			PARAMS,
			30
		)
		expect(butai.kind).toBe("Butai")
	end
)

test(
	"接しない間が TsuigekiTimeout 秒続いたらやめる（Jikan）。接しているか、ほかの部隊と交戦している間はやめない",
	function()
		local far = jonin("Jonin1", "Tekigun", 0, 60, nil)
		expect(Fukuhei.tsuigekiOf(tsuigekiInput(far, nil, {}, 14.9), PARAMS, 30).kind).toBe("Honnin")
		expect(Fukuhei.tsuigekiOf(tsuigekiInput(far, nil, {}, 15), PARAMS, 30).owari).toBe("Jikan")
		-- ほかの部隊（守備など）と交戦している
		expect(Fukuhei.tsuigekiOf(tsuigekiInput(far, nil, { "Shubi" }, 30), PARAMS, 30).kind).toBe("Honnin")
		-- 接している
		local near = jonin("Jonin1", "Tekigun", 0, 20, nil)
		expect(Fukuhei.tsuigekiOf(tsuigekiInput(near, nil, {}, 30), PARAMS, 30).kind).toBe("Honnin")
		-- 将の部隊とまだ交戦を始められていない
		local led = jonin("Jonin1", "Tekigun", 0, 20, "Teki1")
		expect(Fukuhei.tsuigekiOf(tsuigekiInput(led, "Teki1", {}, 15), PARAMS, 30).owari).toBe("Jikan")
	end
)

test(
	"将の部隊が岩か道の障壁の壁に隔てられていれば交戦を始めず（hajimeru false）その場で待ち、接しない間が続けば Jikan でやめる",
	function()
		-- #114 の PM判断 2026-10-27 13:51 の1「壁越しの交戦・追撃を成立させず」
		local led = jonin("Jonin1", "Tekigun", 0, 20, "Teki1")
		local input = tsuigekiInput(led, "Teki1", {}, 1)
		expect(Fukuhei.tsuigekiOf(input, PARAMS, 30).hajimeru).toBe(true)
		input.saegirare = true
		local result = Fukuhei.tsuigekiOf(input, PARAMS, 30)
		expect(result.owari).toBe(nil)
		expect(result.kind).toBe("Butai")
		expect(result.butai).toBe("Teki1")
		expect(result.sesshoku).toBe(false)
		expect(result.hajimeru).toBe(false)
		input.hanareByo = 15
		expect(Fukuhei.tsuigekiOf(input, PARAMS, 30).owari).toBe("Jikan")
		-- 隔てるものが無くなれば、次の間隔で始める
		input.hanareByo = 5
		input.saegirare = false
		expect(Fukuhei.tsuigekiOf(input, PARAMS, 30).hajimeru).toBe(true)
		-- 本人へ向かうときは交戦を始めない（hajimeru は Butai だけ）
		local tanki = Fukuhei.tsuigekiOf(tsuigekiInput(jonin("Jonin1", "Tekigun", 0, 20, nil)), PARAMS, 30)
		expect(tanki.kind).toBe("Honnin")
		expect(tanki.hajimeru).toBe(false)
	end
)

test(
	"部隊を率いない将の本人が岩か道の障壁の壁に隔てられていれば、交戦を始める距離の内でも接していないと数え、隔てられたまま居続ければ "
		.. "TsuigekiTimeout 秒で Jikan にする。見通せる同じ距離では今までどおり接して追い続ける（#114 の PM判断 2026-10-27 15:48）",
	function()
		-- 壁の向こう 28（交戦を始める距離 30 の内）にいる単騎の将
		local input = tsuigekiInput(jonin("Jonin1", "Tekigun", 0, 28, nil), nil, {}, 1)
		input.honninSaegirare = true
		local saegirare = Fukuhei.tsuigekiOf(input, PARAMS, 30)
		expect(saegirare.kind).toBe("Honnin")
		expect(saegirare.owari).toBe(nil)
		expect(saegirare.sesshoku).toBe(false)
		-- 見通せる同じ距離なら接している（省いても同じ）
		input.honninSaegirare = false
		expect(Fukuhei.tsuigekiOf(input, PARAMS, 30).sesshoku).toBe(true)
		input.honninSaegirare = nil
		expect(Fukuhei.tsuigekiOf(input, PARAMS, 30).sesshoku).toBe(true)
		-- FukuheiService.stepTsuigeki と同じく、接したら最後に接した時刻を今にしながら、部隊を進める間隔ごとに判断する
		local function oikakeru(kakusu: (byo: number) -> boolean, max: number): (Fukuhei.TsuigekiOwari?, number)
			local sesshokuAt = 0
			for byo = 0.5, max, 0.5 do
				local step = tsuigekiInput(jonin("Jonin1", "Tekigun", 0, 28, nil), nil, {}, byo - sesshokuAt)
				step.honninSaegirare = kakusu(byo)
				local result = Fukuhei.tsuigekiOf(step, PARAMS, 30)
				if result.owari then
					return result.owari, byo
				end
				if result.sesshoku then
					sesshokuAt = byo
				end
			end
			return nil, max
		end
		-- 壁の向こうの距離の内に居続ければ、15 秒で攻略に戻る（前は距離だけで接していると数え、削れないまま追い続けた）
		local owari, byo = oikakeru(function()
			return true
		end, 60)
		expect(owari).toBe("Jikan")
		expect(byo).toBe(PARAMS.TsuigekiTimeout)
		-- 見通せる同じ距離なら、60 秒たっても追い続ける
		expect((oikakeru(function()
			return false
		end, 60))).toBe(nil)
		-- 10 秒隔てられた後に見通せる所へ来れば、そこで接し直して続く（隔てが無くなれば今までの追撃の判断へ戻る）
		expect((oikakeru(function(t: number): boolean
			return t <= 10
		end, 60))).toBe(nil)
		-- 将が部隊を率いていれば本人の隔ては見ない（接するのは将の部隊と交戦しているか。呼ぶ側も渡さない）
		local led = tsuigekiInput(jonin("Jonin1", "Tekigun", 0, 20, "Teki1"), "Teki1", { "Teki1" }, 20)
		led.honninSaegirare = true
		local butai = Fukuhei.tsuigekiOf(led, PARAMS, 30)
		expect(butai.kind).toBe("Butai")
		expect(butai.sesshoku).toBe(true)
		expect(butai.owari).toBe(nil)
	end
)

-- 攻略の方針に入る担当の拠点

local function tantoKyoten(id: string, gun: any, x: number, z: number): Fukuhei.Kyoten
	return { id = id, gun = gun, x = x, z = z }
end

test("担当の拠点は、相手の拠点のほうが近くても一番近い自分の軍の拠点", function()
	local kyotenList = {
		tantoKyoten("TekiNear", "Tekigun", 10, 0),
		tantoKyoten("MikataFar", "Mikatagun", 200, 0),
		tantoKyoten("MikataNear", "Mikatagun", 0, 100),
	}
	expect(Fukuhei.tantoOf({ x = 0, z = 0 }, "Mikatagun", kyotenList)).toBe("MikataNear")
end)

test(
	"自分の軍の拠点が無ければ一番近い拠点、拠点が無ければ nil。同じ距離なら一覧の先",
	function()
		local kyotenList = { tantoKyoten("Teki1", "Tekigun", 0, 50), tantoKyoten("Teki2", "Tekigun", 50, 0) }
		expect(Fukuhei.tantoOf({ x = 0, z = 0 }, "Mikatagun", kyotenList)).toBe("Teki1")
		expect(Fukuhei.tantoOf({ x = 0, z = 0 }, "Mikatagun", {})).toBe(nil)
	end
)

-- 攻略の方針に入った伏兵部隊の判断（HoshinService が、最後に着いた拠点の無い伏兵部隊に担当の拠点を渡して Hoshin.decide を呼ぶ）

local HOSHIN_PARAMS: Hoshin.Params = {
	Interval = 2,
	GeigekiDistance = 100,
	KyuenRate = 0.8,
	SaisetsuzokuRate = 1,
	AnzenDistance = 90,
	RidatsuTime = 6,
	TettaiGun = { Tekigun = true },
}

-- 南北に一列の拠点。味方軍の本陣（北）→ A → B（敵軍）→ 敵軍の本陣（南）。つながりの道のりは 200 ずつ
local function line(bShubi: number?): ({ Hoshin.Kyoten }, { Hoshin.Tsunagari })
	local kyotenList: { Hoshin.Kyoten } = {
		{ id = "MikataHonjin", gun = "Mikatagun", x = 0, z = 400, taikyuRate = 1, kogeki = false, honjin = true },
		{ id = "A", gun = "Mikatagun", x = 0, z = 200, taikyuRate = 1, kogeki = false },
		{ id = "B", gun = "Tekigun", x = 0, z = 0, taikyuRate = 1, kogeki = false, shubiHeisu = bShubi },
		{ id = "TekiHonjin", gun = "Tekigun", x = 0, z = -200, taikyuRate = 1, kogeki = false, honjin = true },
	}
	local tsunagariList: { Hoshin.Tsunagari } = {
		{ kyotenA = "MikataHonjin", kyotenB = "A", length = 200 },
		{ kyotenA = "A", kyotenB = "B", length = 200 },
		{ kyotenA = "B", kyotenB = "TekiHonjin", length = 200 },
	}
	return kyotenList, tsunagariList
end

-- 奇襲した位置 z（x = 0）の伏兵部隊。kyoten は HoshinService が渡す最後にいた拠点（無ければ担当の拠点 A）
local function fukuheiButai(z: number, kyoten: string?, atKyoten: boolean?): Hoshin.Butai
	return {
		id = "Fukuhei1",
		gun = "Mikatagun",
		position = { x = 0, z = z },
		hoshin = "Koryaku",
		tanto = "A",
		kyoten = kyoten,
		mokutekiKyoten = nil,
		atKyoten = atKyoten == true,
		heisu = 20,
		prevKyoten = nil,
		previous = nil,
	}
end

test(
	"拠点の外で奇襲した伏兵部隊は、相手の拠点のほうが近ければその拠点へまっすぐ向かう",
	function()
		local kyotenList, tsunagariList = line(nil)
		local decision = Hoshin.decide(fukuheiButai(60, "A"), kyotenList, tsunagariList, {}, HOSHIN_PARAMS)
		expect(decision.kind).toBe("Kyoten")
		expect(decision.kyoten).toBe("B")
		expect(decision.next).toBe("B")
		expect(decision.riyu).toBe("Koryaku")
	end
)

test(
	"道の途中で戦い終えた伏兵部隊は、自分の軍の拠点のほうが近くても、その拠点の中心へ戻らずに道に沿って相手の拠点へ向かう",
	function()
		-- #113 の PM判断 2026-10-21 21:35。今いる道（A と B の間）の両端から測る。前は A へ戻ってから B へ向かっていた
		local kyotenList, tsunagariList = line(nil)
		local decision = Hoshin.decide(fukuheiButai(140, "A"), kyotenList, tsunagariList, {}, HOSHIN_PARAMS)
		expect(decision.kyoten).toBe("B")
		expect(decision.next).toBe("B")
		expect(decision.riyu).toBe("Koryaku")
	end
)

test(
	"担当の拠点から来たものとして測るので、守備の多い相手の拠点の近くでも孤立とみなさずに攻める",
	function()
		local kyotenList, tsunagariList = line(100)
		local decision = Hoshin.decide(fukuheiButai(30, "A"), kyotenList, tsunagariList, {}, HOSHIN_PARAMS)
		expect(decision.kyoten).toBe("B")
		expect(decision.riyu).toBe("Koryaku")
		-- 最後にいた拠点を渡さないと、一番近い相手の拠点からしか測れず、孤立して戦力不足でその場にとどまる
		local stranded = Hoshin.decide(fukuheiButai(30, nil), kyotenList, tsunagariList, {}, HOSHIN_PARAMS)
		expect(stranded.kind).toBe("Stay")
		expect(stranded.riyu).toBe("Senryoku")
	end
)

-- 担当の拠点 A と本陣の間の C を敵軍が取り、A が孤立した一列。味方軍の本陣 → C（敵軍）→ A → B（敵軍）→ 敵軍の本陣
local function koritsuLine(cShubi: number): ({ Hoshin.Kyoten }, { Hoshin.Tsunagari })
	local kyotenList: { Hoshin.Kyoten } = {
		{ id = "MikataHonjin", gun = "Mikatagun", x = 0, z = 600, taikyuRate = 1, kogeki = false, honjin = true },
		{ id = "C", gun = "Tekigun", x = 0, z = 400, taikyuRate = 1, kogeki = false, shubiHeisu = cShubi },
		{ id = "A", gun = "Mikatagun", x = 0, z = 200, taikyuRate = 1, kogeki = false },
		{ id = "B", gun = "Tekigun", x = 0, z = 0, taikyuRate = 1, kogeki = false },
		{ id = "TekiHonjin", gun = "Tekigun", x = 0, z = -200, taikyuRate = 1, kogeki = false, honjin = true },
	}
	local tsunagariList: { Hoshin.Tsunagari } = {
		{ kyotenA = "MikataHonjin", kyotenB = "C", length = 200 },
		{ kyotenA = "C", kyotenB = "A", length = 200 },
		{ kyotenA = "A", kyotenB = "B", length = 200 },
		{ kyotenA = "B", kyotenB = "TekiHonjin", length = 200 },
	}
	return kyotenList, tsunagariList
end

test(
	"担当の拠点が孤立していれば、配置の攻略の部隊と同じく再接続か帰還を選ぶ",
	function()
		local kyotenList, tsunagariList = koritsuLine(10)
		local saisetsuzoku = Hoshin.decide(fukuheiButai(60, "A"), kyotenList, tsunagariList, {}, HOSHIN_PARAMS)
		expect(saisetsuzoku.kyoten).toBe("C")
		expect(saisetsuzoku.next).toBe("A")
		expect(saisetsuzoku.riyu).toBe("Saisetsuzoku")
		local strong, strongTsunagari = koritsuLine(100)
		local kikan = Hoshin.decide(fukuheiButai(60, "A"), strong, strongTsunagari, {}, HOSHIN_PARAMS)
		expect(kikan.kyoten).toBe("A")
		expect(kikan.riyu).toBe("Kikan")
	end
)

test(
	"拠点の中に置いた伏兵部隊はその拠点から道をたどり、目指す拠点を制圧したら次の相手の拠点を選び直す",
	function()
		local kyotenList, tsunagariList = line(nil)
		local fromA = Hoshin.decide(fukuheiButai(200, "A", true), kyotenList, tsunagariList, {}, HOSHIN_PARAMS)
		expect(fromA.kyoten).toBe("B")
		expect(fromA.next).toBe("B")
		local attacking = Hoshin.decide(fukuheiButai(0, "B", true), kyotenList, tsunagariList, {}, HOSHIN_PARAMS)
		expect(attacking.kyoten).toBe("B")
		expect(attacking.next).toBe(nil)
		kyotenList[3].gun = "Mikatagun"
		local after = Hoshin.decide(fukuheiButai(0, "B", true), kyotenList, tsunagariList, {}, HOSHIN_PARAMS)
		expect(after.kyoten).toBe("TekiHonjin")
		expect(after.next).toBe("TekiHonjin")
		expect(after.riyu).toBe("Koryaku")
	end
)
