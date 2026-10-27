--!strict
local Atozusari = require("./Atozusari")
local Config = require("./Config")
local Fukuhei = require("./Fukuhei")
local Kosen = require("./Kosen")
local MichiShoheki = require("./MichiShoheki")
local Rakuseki = require("./Rakuseki")
local Tanki = require("./Tanki")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- Config.luau の値を調整してもテストが揺れないよう、秒・速さ・距離を固定する
local PARAMS: Atozusari.Params = {
	Heisu = 20,
	KishuRadius = 40,
	JoninKishuRadius = 40,
	KishuShiki = 15,
	TsuigekiRadius = 80,
	TsuigekiTimeout = 15,
	AtozusariTime = 30,
	AtozusariSpeed = 0.3,
	AtozusariRange = 8,
}

local function unit(id: string, gun: any): Fukuhei.Unit
	return { id = id, gun = gun, position = { x = 0, z = 0 }, heisu = 20, fukuhei = true }
end

local function jonin(id: string, gun: any, butai: string?, defeated: boolean?, shuryo: boolean?): Fukuhei.Jonin
	return { id = id, gun = gun, position = { x = 0, z = 30 }, butai = butai, defeated = defeated, shuryo = shuryo }
end

local function kishu(kikkake: Fukuhei.Kikkake, target: string?, joninId: string?): Fukuhei.Kishu
	return { kikkake = kikkake, target = target, jonin = joninId, distance = 30 }
end

local MIKATA_FUKUHEI = unit("Fukuhei1", "Mikatagun")
local JONINS = {
	jonin("Jonin1", "Tekigun", "Teki1"),
	jonin("Jonin2", "Tekigun", nil),
	jonin("Taoreta", "Tekigun", "Teki9", true),
	jonin("Shuryo1", "Tekigun", nil, false, true),
	jonin("Mikata3", "Mikatagun", "Mikata1"),
}

test(
	"きっかけの上忍か首領の本人を隙の対象にする（首領も本人がきっかけなら対象）",
	function()
		expect(Atozusari.taishoOf(MIKATA_FUKUHEI, kishu("Jonin", "Teki1", "Jonin1"), JONINS)).toBe("Jonin1")
		-- 単騎・兵 0 の上忍
		expect(Atozusari.taishoOf(MIKATA_FUKUHEI, kishu("Jonin", nil, "Jonin2"), JONINS)).toBe("Jonin2")
		-- 首領（追撃は首領を追わないが、隙は本人がきっかけなら対象）
		expect(Atozusari.taishoOf(MIKATA_FUKUHEI, kishu("Jonin", nil, "Shuryo1"), JONINS)).toBe("Shuryo1")
		expect(Fukuhei.tsuigekiSakiOf(MIKATA_FUKUHEI, kishu("Jonin", nil, "Shuryo1"), JONINS)).toBe(nil)
	end
)

test(
	"部隊の中心がきっかけなら、その部隊を率いる上忍を隙の対象にする（追撃のきっかけの敵将と同じ）",
	function()
		expect(Atozusari.taishoOf(MIKATA_FUKUHEI, kishu("Butai", "Teki1", nil), JONINS)).toBe("Jonin1")
		expect(Fukuhei.tsuigekiSakiOf(MIKATA_FUKUHEI, kishu("Butai", "Teki1", nil), JONINS)).toBe("Jonin1")
	end
)

test(
	"部隊がきっかけなら、奇襲したときに伏兵部隊から TsuigekiRadius 以内（ちょうども含む）にいる率いる上忍だけを隙の対象にする（#113 の 2026-10-27）",
	function()
		local function hanare(x: number, z: number): { Fukuhei.Jonin }
			return { { id = "Jonin1", gun = "Tekigun", position = { x = x, z = z }, butai = "Teki1" } }
		end
		local butai = kishu("Butai", "Teki1", nil)
		-- 内側・境界（80）・外側
		expect(Atozusari.taishoOf(MIKATA_FUKUHEI, butai, hanare(0, 79.9), PARAMS)).toBe("Jonin1")
		expect(Atozusari.taishoOf(MIKATA_FUKUHEI, butai, hanare(0, 80), PARAMS)).toBe("Jonin1")
		expect(Atozusari.taishoOf(MIKATA_FUKUHEI, butai, hanare(48, -64), PARAMS)).toBe("Jonin1")
		expect(Atozusari.taishoOf(MIKATA_FUKUHEI, butai, hanare(0, 80.1), PARAMS)).toBe(nil)
		expect(Atozusari.taishoOf(MIKATA_FUKUHEI, butai, hanare(300, 0), PARAMS)).toBe(nil)
		-- 伏兵部隊の位置から測る
		local tooku: Fukuhei.Unit = {
			id = "Fukuhei1",
			gun = "Mikatagun",
			position = { x = 300, z = 0 },
			heisu = 20,
			fukuhei = true,
		}
		expect(Atozusari.taishoOf(tooku, butai, hanare(300, 0), PARAMS)).toBe("Jonin1")
		-- 本人がきっかけの将は、距離を見ない（奇襲の距離にいる）
		local honnin = { { id = "Shuryo1", gun = "Tekigun", position = { x = 0, z = 200 }, shuryo = true } }
		expect(Atozusari.taishoOf(MIKATA_FUKUHEI, kishu("Jonin", nil, "Shuryo1"), honnin :: any, PARAMS)).toBe(
			"Shuryo1"
		)
		-- 追撃のきっかけの敵将は変えない（遠い将も追う）
		expect(Fukuhei.tsuigekiSakiOf(MIKATA_FUKUHEI, butai, hanare(300, 0))).toBe("Jonin1")
	end
)

-- 岩か壁に隔てられた将（#114 の PM判断 2026-10-27 13:51 の2「部隊が引き金のときの将の30秒の隙も、距離80以内に加え、伏兵と将が
-- 岩・壁で隔てられていないことを開始時に判定する」）。見通しの関数は奇襲の判定と同じ（FukuheiService の mitooshiOf）

-- 原点の北の落石の岩の並び（東西に並ぶ岩。x -16〜16・z -27〜-13）
local IWA: Rakuseki.Narabi = { x = 0, z = -20, ux = 1, uz = 0, hu = 16, hv = 7 }

local function shoAt(x: number, z: number): { Fukuhei.Jonin }
	return { { id = "Jonin1", gun = "Tekigun", position = { x = x, z = z }, butai = "Teki1" } }
end

test(
	"部隊がきっかけでも、率いる上忍が伏兵部隊から岩越しなら 80 以内でも隙にせず、見通せる将と岩が消えた後は今までどおり隙にする",
	function()
		local mitooshi = Rakuseki.mitooshiOf({ IWA }, nil)
		local butai = kishu("Butai", "Teki1", nil)
		expect(Atozusari.taishoOf(MIKATA_FUKUHEI, butai, shoAt(0, -50), PARAMS, mitooshi)).toBe(nil)
		-- 関数を渡さなければ今までどおり距離だけで見る
		expect(Atozusari.taishoOf(MIKATA_FUKUHEI, butai, shoAt(0, -50), PARAMS)).toBe("Jonin1")
		-- 岩の横（東 30・北 20）と岩の手前（北 10）の将
		expect(Atozusari.taishoOf(MIKATA_FUKUHEI, butai, shoAt(30, -20), PARAMS, mitooshi)).toBe("Jonin1")
		expect(Atozusari.taishoOf(MIKATA_FUKUHEI, butai, shoAt(0, -10), PARAMS, mitooshi)).toBe("Jonin1")
		-- 岩が消えた後（岩の並びが空なら関数は無い）
		local nashi = Rakuseki.mitooshiOf({}, nil)
		expect(Atozusari.taishoOf(MIKATA_FUKUHEI, butai, shoAt(0, -50), PARAMS, nashi)).toBe("Jonin1")
		-- 見通せても 80 の外なら、今までどおり隙にしない
		expect(Atozusari.taishoOf(MIKATA_FUKUHEI, butai, shoAt(81, 0), PARAMS, mitooshi)).toBe(nil)
		-- 追撃のきっかけの敵将は変えない
		expect(Fukuhei.tsuigekiSakiOf(MIKATA_FUKUHEI, butai, shoAt(0, -50))).toBe("Jonin1")
	end
)

test(
	"部隊がきっかけでも、率いる上忍が道の障壁の壁を挟んだ隣の道にいれば隙にせず、同じ道にいれば隙にする",
	function()
		-- 南北の平行な2本の道（西 x = 0、東 x = 50。帯は x -20〜20 と 30〜70 で、間の x 20〜30 は壁）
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
		local function kabe(ax: number, az: number, bx: number, bz: number): boolean
			return MichiShoheki.segmentClear(hani, ax, az, bx, bz, 0)
		end
		local fukuhei: Fukuhei.Unit =
			{ id = "Fukuhei1", gun = "Mikatagun", position = { x = 10, z = -150 }, heisu = 20, fukuhei = true }
		local butai = kishu("Butai", "Teki1", nil)
		expect(Atozusari.taishoOf(fukuhei, butai, shoAt(40, -150), PARAMS, kabe)).toBe(nil)
		expect(Atozusari.taishoOf(fukuhei, butai, shoAt(10, -100), PARAMS, kabe)).toBe("Jonin1")
		-- 岩と壁の両方を見る関数でも同じ（西の道の北を塞ぐ岩の向こうの将は隙にしない）
		local iwa: Rakuseki.Narabi = { x = 0, z = -130, ux = 1, uz = 0, hu = 16, hv = 7 }
		local ryoho = Rakuseki.mitooshiOf({ iwa }, kabe)
		expect(Atozusari.taishoOf(fukuhei, butai, shoAt(10, -100), PARAMS, ryoho)).toBe(nil)
		expect(Atozusari.taishoOf(fukuhei, butai, shoAt(10, -170), PARAMS, ryoho)).toBe("Jonin1")
	end
)

test(
	"上忍の本人が岩越しで率いる部隊が見通せる奇襲（部隊の中心がきっかけ）では、隙を始めない。本人がきっかけの奇襲は見直さない",
	function()
		local mitooshi = Rakuseki.mitooshiOf({ IWA }, nil)
		local fukuhei: Fukuhei.Unit =
			{ id = "Fukuhei1", gun = "Mikatagun", position = { x = 0, z = 0 }, heisu = 20, fukuhei = true }
		local jonins = shoAt(0, -30)
		local units: { Fukuhei.Unit } = { { id = "Teki1", gun = "Tekigun", position = { x = 0, z = 20 }, heisu = 30 } }
		local result = Fukuhei.kishuOf(fukuhei, units, {}, PARAMS, jonins, mitooshi) :: Fukuhei.Kishu
		expect(result.kikkake).toBe("Butai")
		expect(result.target).toBe("Teki1")
		expect(Atozusari.taishoOf(fukuhei, result, jonins, PARAMS, mitooshi)).toBe(nil)
		-- 本人がきっかけなら、奇襲の判定が見通せる本人だけを選ぶので、隙の対象では見直さない
		expect(Atozusari.taishoOf(fukuhei, kishu("Jonin", "Teki1", "Jonin1"), jonins, PARAMS, mitooshi)).toBe("Jonin1")
	end
)

test(
	"上忍のいない部隊・倒れた将の部隊・プレイヤー・味方の将・敵軍の伏兵部隊の奇襲は、隙の対象にしない",
	function()
		expect(Atozusari.taishoOf(MIKATA_FUKUHEI, kishu("Butai", "Shubi", nil), JONINS)).toBe(nil)
		expect(Atozusari.taishoOf(MIKATA_FUKUHEI, kishu("Butai", "Teki9", nil), JONINS)).toBe(nil)
		expect(Atozusari.taishoOf(MIKATA_FUKUHEI, kishu("Jonin", nil, "Taoreta"), JONINS)).toBe(nil)
		expect(Atozusari.taishoOf(MIKATA_FUKUHEI, kishu("Player", nil, nil), JONINS)).toBe(nil)
		expect(Atozusari.taishoOf(MIKATA_FUKUHEI, kishu("Jonin", nil, "Mikata3"), JONINS)).toBe(nil)
		local teki = unit("Fukuhei2", "Tekigun")
		expect(Atozusari.taishoOf(teki, kishu("Butai", "Mikata1", nil), JONINS)).toBe(nil)
		expect(Atozusari.taishoOf(teki, kishu("Jonin", nil, "Mikata3"), JONINS)).toBe(nil)
	end
)

test("隙は奇襲から AtozusariTime 秒。伏兵部隊から離れる向きへ後ずさる", function()
	local jotai = Atozusari.hajimeru("Fukuhei1", { x = 10, z = 0 }, { x = 10, z = 20 }, 100, nil, PARAMS)
	expect(jotai.kaishiAt).toBe(100)
	expect(jotai.owariAt).toBe(130)
	expect(jotai.muki).toEqual({ x = 0, z = 1 })
	expect(jotai.aruita).toBe(0)
	expect(Atozusari.chuOf(jotai, 100)).toBe(true)
	expect(Atozusari.chuOf(jotai, 129.9)).toBe(true)
	expect(Atozusari.chuOf(jotai, 130)).toBe(false)
	expect(Atozusari.chuOf(nil, 100)).toBe(false)
	expect(Atozusari.nokoriOf(jotai, 112)).toBe(18)
	expect(Atozusari.nokoriOf(jotai, 140)).toBe(0)
end)

test(
	"後ずさりは AtozusariSpeed で進み、AtozusariRange で止まる（30 秒で 9 進む速さを 8 で止める）",
	function()
		local jotai = Atozusari.hajimeru("Fukuhei1", { x = 0, z = 0 }, { x = 0, z = 20 }, 0, nil, PARAMS)
		local here = { x = 0, z = 20 }
		local after = Atozusari.ippo(jotai, here, 0.5, nil, PARAMS)
		expect(after.x).toBe(0)
		expect(after.z).toBeNear(20.15)
		expect(jotai.aruita).toBeNear(0.15)
		expect(jotai.tomatta).toBe(false)
		-- 0.5 秒ずつ 30 秒
		here = after
		for _ = 2, 60 do
			here = Atozusari.ippo(jotai, here, 0.5, nil, PARAMS)
		end
		expect(jotai.aruita).toBeNear(8)
		expect(here.z).toBeNear(28)
		-- 範囲を後ずさり終えたら、その場にとどまる（止められたことにはしない）
		local still = Atozusari.ippo(jotai, here, 0.5, nil, PARAMS)
		expect(still).toEqual(here)
		expect(jotai.tomatta).toBe(false)
		expect(Atozusari.mokuhyoOf(jotai, here, PARAMS)).toBe(nil)
	end
)

test(
	"個体の後ずさった距離は実際に動いた分で数え、のけぞりで歩けなかった間（時間だけ経った間）は数えない（10/27 伊賀1で aruita 8 なのに実際は約 7.1）",
	function()
		local jotai = Atozusari.hajimeru("Fukuhei1", { x = 0, z = 0 }, { x = 0, z = 20 }, 0, nil, PARAMS)
		-- 1 秒のけぞって動かなかった後の呼び出し: 次の一歩は進めるが、距離は足さない
		expect(Atozusari.susumeru(jotai, { x = 0, z = 20 }, 1, nil, PARAMS)).toBe(true)
		expect(jotai.aruita).toBe(0)
		-- 前に見た位置から動いていなければ数えない
		Atozusari.kazoeru(jotai, { x = 0, z = 20 }, { x = 0, z = 20 }, PARAMS)
		expect(jotai.aruita).toBe(0)
		-- 後ずさる向きへ 0.3 歩いた分を数え、横へずれた分は数えない
		Atozusari.kazoeru(jotai, { x = 0, z = 20 }, { x = 0.5, z = 20.3 }, PARAMS)
		expect(jotai.aruita).toBeNear(0.3)
		-- 伏兵の方へ戻された分は引かない
		Atozusari.kazoeru(jotai, { x = 0.5, z = 20.3 }, { x = 0.5, z = 19 }, PARAMS)
		expect(jotai.aruita).toBeNear(0.3)
		-- 範囲を超えて数えない
		Atozusari.kazoeru(jotai, { x = 0.5, z = 19 }, { x = 0.5, z = 40 }, PARAMS)
		expect(jotai.aruita).toBe(8)
		expect(Atozusari.susumeru(jotai, { x = 0.5, z = 40 }, 0.5, nil, PARAMS)).toBe(false)
		expect(jotai.tomatta).toBe(false)
		expect(Atozusari.mokuhyoOf(jotai, { x = 0.5, z = 40 }, PARAMS)).toBe(nil)
	end
)

test("個体の次の一歩を通れなければ、止められたことを書き、距離は足さない", function()
	local jotai = Atozusari.hajimeru("Fukuhei1", { x = 0, z = 0 }, { x = 0, z = 20 }, 0, nil, PARAMS)
	local function kabe(_ax: number, _az: number, _bx: number, bz: number): boolean
		return bz < 21
	end
	expect(Atozusari.susumeru(jotai, { x = 0, z = 20.8 }, 1, kabe, PARAMS)).toBe(false)
	expect(jotai.tomatta).toBe(true)
	expect(jotai.aruita).toBe(0)
	expect(Atozusari.susumeru(jotai, { x = 0, z = 20.8 }, 0.5, kabe, PARAMS)).toBe(true)
	expect(jotai.tomatta).toBe(false)
	expect(jotai.aruita).toBe(0)
	-- 向きが無ければ進まない（止められたことにはしない）
	local soba = Atozusari.hajimeru("Fukuhei1", { x = 0, z = 0 }, { x = 0, z = 0 }, 0, nil, PARAMS)
	expect(Atozusari.susumeru(soba, { x = 0, z = 0 }, 1, nil, PARAMS)).toBe(false)
	expect(soba.tomatta).toBe(false)
	Atozusari.kazoeru(soba, { x = 0, z = 0 }, { x = 3, z = 3 }, PARAMS)
	expect(soba.aruita).toBe(0)
end)

test("個体を歩かせる先は、後ずさる向きへまだ後ずされる距離だけ先", function()
	local jotai = Atozusari.hajimeru("Fukuhei1", { x = 0, z = 0 }, { x = 30, z = 40 }, 0, nil, PARAMS)
	expect(jotai.muki).toEqual({ x = 0.6, z = 0.8 })
	local goal = Atozusari.mokuhyoOf(jotai, { x = 30, z = 40 }, PARAMS) :: Atozusari.Point
	expect(goal.x).toBeNear(34.8)
	expect(goal.z).toBeNear(46.4)
	jotai.aruita = 5
	local rest = Atozusari.mokuhyoOf(jotai, { x = 30, z = 40 }, PARAMS) :: Atozusari.Point
	expect(rest.x).toBeNear(31.8)
	expect(rest.z).toBeNear(42.4)
end)

test(
	"通れない一歩（壁・範囲の外・落石の岩）ならその場で止まり、距離を数えない。障害物が無くなればまた進む",
	function()
		local jotai = Atozusari.hajimeru("Fukuhei1", { x = 0, z = 0 }, { x = 0, z = 20 }, 0, nil, PARAMS)
		local kabe = true
		local seen: { { number } } = {}
		local function tooreru(ax: number, az: number, bx: number, bz: number): boolean
			table.insert(seen, { ax, az, bx, bz })
			return not kabe
		end
		local here = { x = 0, z = 20 }
		local after = Atozusari.ippo(jotai, here, 0.5, tooreru, PARAMS)
		expect(after).toEqual(here)
		expect(jotai.tomatta).toBe(true)
		expect(jotai.aruita).toBe(0)
		-- 確かめたのは今の位置から一歩先まで（回り込む先や遠くの点ではない）
		expect(seen[1][1]).toBe(0)
		expect(seen[1][2]).toBe(20)
		expect(seen[1][3]).toBe(0)
		expect(seen[1][4]).toBeNear(20.15)
		kabe = false
		after = Atozusari.ippo(jotai, here, 0.5, tooreru, PARAMS)
		expect(after.z).toBeNear(20.15)
		expect(jotai.tomatta).toBe(false)
		expect(jotai.aruita).toBeNear(0.15)
	end
)

test(
	"間隔が空いても、一度に進むのは 1 秒ぶんまで。向きが無ければ後ずさらない",
	function()
		local jotai = Atozusari.hajimeru("Fukuhei1", { x = 0, z = 0 }, { x = 0, z = 20 }, 0, nil, PARAMS)
		local after = Atozusari.ippo(jotai, { x = 0, z = 20 }, 5, nil, PARAMS)
		expect(after.z).toBeNear(20.3)
		expect(Atozusari.ippo(jotai, { x = 0, z = 20 }, -1, nil, PARAMS)).toEqual({ x = 0, z = 20 })
		-- 将が伏兵部隊の位置にいる
		local same = Atozusari.hajimeru("Fukuhei1", { x = 5, z = 5 }, { x = 5, z = 5 }, 0, nil, PARAMS)
		expect(same.muki).toBe(nil)
		expect(Atozusari.ippo(same, { x = 5, z = 5 }, 0.5, nil, PARAMS)).toEqual({ x = 5, z = 5 })
		expect(Atozusari.mokuhyoOf(same, { x = 5, z = 5 }, PARAMS)).toBe(nil)
	end
)

test(
	"隙の間にまた奇襲のきっかけになったら、その時刻から 30 秒へ延ばし、向きを替え、後ずさった距離は続けて数える",
	function()
		local mae = Atozusari.hajimeru("Fukuhei1", { x = 0, z = 0 }, { x = 0, z = 20 }, 0, nil, PARAMS)
		mae.aruita = 3
		mae.hidan = 40
		local ato = Atozusari.hajimeru("Fukuhei2", { x = 20, z = 20 }, { x = 0, z = 20 }, 10, mae, PARAMS)
		expect(ato.fukuhei).toBe("Fukuhei2")
		expect(ato.kaishiAt).toBe(0)
		expect(ato.owariAt).toBe(40)
		expect(ato.muki).toEqual({ x = -1, z = 0 })
		expect(ato.aruita).toBe(3)
		expect(ato.hidan).toBe(40)
		expect(Atozusari.nokoriKyoriOf(ato, PARAMS)).toBe(5)
	end
)

-- 味方軍の上忍は士気の差が JoninShikiThreshold 以上でないと削れないので、味方軍の側の士気を上げておく
local function side(gun: any, health: number): Kosen.JoninSide
	local stats = Config.Stats.Jonin
	local shiki = if gun == "Mikatagun" then 100 + Config.Kosen.JoninShikiThreshold else 100
	return { gun = gun, health = health, attack = stats.Attack, defense = stats.Defense, shiki = shiki }
end

test(
	"上忍同士の戦いで、隙の上忍が攻撃を向ける組だけを外す（隙の上忍を攻める組は残す）",
	function()
		local nerai: { Kosen.Pair } = {
			{ a = "Teki1", b = "Mikata1" },
			{ a = "Mikata1", b = "Teki1" },
			{ a = "Mikata2", b = "Teki1" },
			{ a = "Teki2", b = "Mikata2" },
		}
		local result = Atozusari.neraiOf(nerai, function(id: string): boolean
			return id == "Teki1"
		end)
		expect(result).toEqual({
			{ a = "Mikata1", b = "Teki1" },
			{ a = "Mikata2", b = "Teki1" },
			{ a = "Teki2", b = "Mikata2" },
		})
		-- 隙の上忍がいなければそのまま
		expect(Atozusari.neraiOf(nerai, function(): boolean
			return false
		end)).toEqual(nerai)
	end
)

test(
	"単騎の上忍同士では、隙の側は相手を削らず、相手からは今までどおり削られる",
	function()
		local a = side("Tekigun", 300)
		local b = side("Mikatagun", 300)
		local base = Kosen.joninStep(a, b, 2)
		expect(base.a < 300).toBe(true)
		expect(base.b < 300).toBe(true)
		-- どちらも隙でなければ Kosen.joninStep と同じ
		expect(Atozusari.joninStep(a, b, 2, false, false)).toEqual(base)
		-- a が隙なら b は減らず、a は同じだけ減る
		local tomaru = Atozusari.joninStep(a, b, 2, true, false)
		expect(tomaru.a).toBe(base.a)
		expect(tomaru.b).toBe(300)
		-- b が隙なら a は減らない
		local tomaruB = Atozusari.joninStep(a, b, 2, false, true)
		expect(tomaruB.a).toBe(300)
		expect(tomaruB.b).toBe(base.b)
		-- 隙の側が倒れたら相手の勝ち
		local yowai = side("Tekigun", 1)
		expect(Atozusari.joninStep(yowai, b, 60, true, false).winner).toBe("B")
	end
)

test(
	"単騎の上忍と部隊では、隙の上忍は兵を減らさず（端数も変えない）、部隊からは隙でないときと同じ速さで削られる",
	function()
		local stats = Config.Stats.Jonin
		local jo: Kosen.JoninSide =
			{ gun = "Tekigun", health = stats.MaxHealth, attack = stats.Attack, defense = stats.Defense, shiki = 100 }
		local bu: Kosen.Side = { heisu = 20, fraction = 0.4, shiki = 100, strength = 1, shihaiArea = 1 }
		local base = Tanki.step(jo, bu, 5)
		expect(base.loss > 0).toBe(true)
		expect(Atozusari.tankiStep(jo, bu, 5, false)).toEqual(base)
		local tomaru = Atozusari.tankiStep(jo, bu, 5, true)
		expect(tomaru.loss).toBe(0)
		expect(tomaru.heisu).toBe(20)
		expect(tomaru.fraction).toBe(0.4)
		expect(tomaru.damage).toBeNear(Tanki.hidanRate(jo, bu) * 5)
		expect(tomaru.health).toBeNear(stats.MaxHealth - Tanki.hidanRate(jo, bu) * 5)
		-- 体力より多くは減らさない
		local yowai = table.clone(jo)
		yowai.health = 1
		local owari = Atozusari.tankiStep(yowai, bu, 60, true)
		expect(owari.health).toBe(0)
		expect(owari.damage).toBe(1)
		-- 兵の無い部隊からは削られない
		local kara: Kosen.Side = { heisu = 0, shiki = 100 }
		expect(Atozusari.tankiStep(jo, kara, 1, true).damage).toBe(0)
	end
)
