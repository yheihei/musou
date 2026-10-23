--!strict
local ChumokuNidan = require("./ChumokuNidan")
local Config = require("./Config")
local Gun = require("./Gun")
local Minimap = require("./Minimap")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

type Koho = ChumokuNidan.Koho
type State = ChumokuNidan.State

-- 選び方の値。Config.luau の Minimap 節の今の値を写し、仮の値を見直してもテストの意図が変わらないようにする
local function params(): Config.MinimapSection
	local p = table.clone(Config.Minimap)
	p.ChumokuAngle = 20
	p.ChumokuMinDistance = 15
	p.ChumokuDelay = 0.6
	p.ChumokuNearAngle = 6
	p.ChumokuNearMin = 3
	p.ChumokuNearDelay = 1.2
	return p
end

-- 周辺の距離（Kosen 節の StartDistance の今の値）
local SHUHEN = 30

local function butai(id: string, gun: Gun.Gun, x: number, z: number, extra: { [string]: any }?): Koho
	local koho: Koho = { id = id, kind = "Butai", gun = gun, x = x, z = z }
	for key, value in extra or {} do
		(koho :: any)[key] = value
	end
	return koho
end

local function jonin(id: string, gun: Gun.Gun, x: number, z: number): Koho
	return { id = Minimap.joninChumokuIdOf(id), kind = "Jonin", gun = gun, x = x, z = z, jonin = true }
end

-- 拠点（範囲は size 四方。yaw を省くと向きなし）
local function kyoten(id: string, gun: Gun.Gun, x: number, z: number, size: number, yaw: number?): Koho
	return {
		id = ChumokuNidan.kyotenIdOf(id),
		kind = "Kyoten",
		gun = gun,
		x = x,
		z = z,
		sizeX = size,
		sizeZ = size,
		yaw = yaw or 0,
	}
end

type Settei = {
	-- カメラの水平の向き（省くと北）
	look: { number }?,
	pinned: string?,
}

-- 選び直す。キャラクターは原点
local function step(state: State, list: { Koho }, now: number, settei: Settei?): State
	local s: Settei = settei or {}
	local look = s.look or { 0, -1 }
	return ChumokuNidan.next(state, {
		kohoList = list,
		originX = 0,
		originZ = 0,
		lookX = look[1],
		lookZ = look[2],
		pinned = s.pinned,
		now = now,
	}, params(), SHUHEN)
end

-- 南（候補のいない向き）
local MINAMI = { 0, 1 }

test(
	"直接ポイントした対象をその軍の段に出し、反対側の段は、近くに別の部隊がいても同じ地点の交戦相手を出す",
	function()
		-- 北を向いたカメラの真正面に敵将1の部隊。味方将3の部隊と交戦中で、交戦していない味方部隊がもっと近くにいる
		local list = {
			butai("Teki1", "Tekigun", 0, -200, { kosen = "Mikata1", jonin = true }),
			butai("Mikata1", "Mikatagun", 25, -200, { kosen = "Teki1", jonin = true }),
			butai("Mikata2", "Mikatagun", 5, -190),
		}
		local state = step(ChumokuNidan.newState(), list, 0)
		expect(state.chumoku.current).toBe("Teki1")
		expect(state.dan).toEqual({ Mikatagun = "Mikata1", Tekigun = "Teki1" })
	end
)

test("交戦の相手は、相手の部隊の Kosen から見ても数える", function()
	local list = {
		butai("Mikata1", "Mikatagun", 0, -200),
		butai("Teki1", "Tekigun", 20, -200, { kosen = "Mikata1" }),
		butai("Teki2", "Tekigun", 3, -195),
	}
	local state = step(ChumokuNidan.newState(), list, 0, { pinned = "Mikata1" })
	expect(state.dan).toEqual({ Mikatagun = "Mikata1", Tekigun = "Teki1" })
	-- 交戦の相手は軍の違う候補だけ
	expect(
		#ChumokuNidan.aiteListOf(
			{ butai("A", "Mikatagun", 0, 0, { kosen = "B" }), butai("B", "Mikatagun", 1, 0) },
			butai("A", "Mikatagun", 0, 0, { kosen = "B" })
		)
	).toBe(0)
end)

test(
	"交戦相手がいなければ、注目から周辺の距離（Kosen 節の StartDistance）以内の一番近い反対側の候補を出し、遠くの対象では埋めない（下段を繰り上げない）",
	function()
		expect(Config.Kosen.StartDistance).toBe(SHUHEN)
		local list = {
			butai("Teki1", "Tekigun", 0, -200),
			butai("Mikata1", "Mikatagun", 0, -225),
			butai("Mikata2", "Mikatagun", 0, -170),
		}
		local state = step(ChumokuNidan.newState(), list, 0, { pinned = "Teki1" })
		expect(state.dan).toEqual({ Mikatagun = "Mikata1", Tekigun = "Teki1" })
		-- ちょうど周辺の距離（30）は入れる。周辺の距離を省くと Kosen 節の StartDistance
		local kyokai = ChumokuNidan.next(ChumokuNidan.newState(), {
			kohoList = { butai("Teki1", "Tekigun", 0, -200), butai("Mikata2", "Mikatagun", 0, -170) },
			originX = 0,
			originZ = 0,
			lookX = 0,
			lookZ = -1,
			pinned = "Teki1",
			now = 0,
		}, params())
		expect(kyokai.dan).toEqual({ Mikatagun = "Mikata2", Tekigun = "Teki1" })
		-- 味方部隊が周辺の距離の外へ離れたら、上段は出さない（敵を上段へ繰り上げない）
		local far = {
			butai("Teki1", "Tekigun", 0, -200),
			butai("Mikata1", "Mikatagun", 0, -240),
			butai("Mikata2", "Mikatagun", 0, -140),
		}
		state = step(state, far, 0.25, { pinned = "Teki1" })
		expect(state.dan).toEqual({ Tekigun = "Teki1" })
		expect(state.dan.Mikatagun).toBe(nil)
	end
)

test(
	"交戦相手が複数なら注目に近いものを選び、同じ近さなら今出している対象を残す",
	function()
		local function list(teki2X: number): { Koho }
			return {
				butai("Mikata1", "Mikatagun", 0, -200),
				butai("Teki1", "Tekigun", 10, -200, { kosen = "Mikata1" }),
				butai("Teki2", "Tekigun", teki2X, -200, { kosen = "Mikata1" }),
			}
		end
		local state = step(ChumokuNidan.newState(), list(-20), 0, { pinned = "Mikata1" })
		expect(state.dan.Tekigun).toBe("Teki1")
		state = step(ChumokuNidan.newState(), list(-5), 0, { pinned = "Mikata1" })
		expect(state.dan.Tekigun).toBe("Teki2")
		-- Teki2 が Teki1 と同じ近さになっても、出している Teki2 のまま（ID の順の Teki1 へ替えない）
		for index = 1, 8 do
			state = step(state, list(-10), index * 0.25, { pinned = "Mikata1" })
			expect(state.dan.Tekigun).toBe("Teki2")
		end
		expect(
			ChumokuNidan.chikaiOf(
				{ butai("B", "Tekigun", 0, 10), butai("A", "Tekigun", 0, -10) },
				butai("X", "Mikatagun", 0, 0),
				nil
			)
		).toBe("A")
	end
)

test(
	"反対側の段は、今の対象が選べる間は、別の対象が ChumokuDelay 秒続けて一番になってから替える",
	function()
		local function list(teki2X: number): { Koho }
			return {
				butai("Mikata1", "Mikatagun", 0, -200),
				butai("Teki1", "Tekigun", 10, -200, { kosen = "Mikata1" }),
				butai("Teki2", "Tekigun", teki2X, -200, { kosen = "Mikata1" }),
			}
		end
		local state = step(ChumokuNidan.newState(), list(20), 0, { pinned = "Mikata1" })
		expect(state.dan.Tekigun).toBe("Teki1")
		state = step(state, list(5), 0.25, { pinned = "Mikata1" })
		expect(state.dan.Tekigun).toBe("Teki1")
		state = step(state, list(5), 0.5, { pinned = "Mikata1" })
		expect(state.dan.Tekigun).toBe("Teki1")
		state = step(state, list(5), 0.85, { pinned = "Mikata1" })
		expect(state.dan.Tekigun).toBe("Teki2")
		-- 一番が途中で元に戻れば、待ちを取り直す
		state = step(state, list(-12), 1, { pinned = "Mikata1" })
		state = step(state, list(12), 1.25, { pinned = "Mikata1" })
		expect(state.dan.Tekigun).toBe("Teki2")
	end
)

test(
	"反対側の今の対象がいなくなったか、選べる候補から外れたら、待たずに替えて古い対象を残さない",
	function()
		local state = step(ChumokuNidan.newState(), {
			butai("Mikata1", "Mikatagun", 0, -200),
			butai("Teki1", "Tekigun", 10, -200, { kosen = "Mikata1" }),
			butai("Teki2", "Tekigun", 20, -200),
		}, 0, { pinned = "Mikata1" })
		expect(state.dan.Tekigun).toBe("Teki1")
		-- Teki1 が倒れた。交戦していない Teki2 が周辺にいるので、すぐ Teki2
		state = step(state, {
			butai("Mikata1", "Mikatagun", 0, -200),
			butai("Teki2", "Tekigun", 20, -200),
		}, 0.1, { pinned = "Mikata1" })
		expect(state.dan.Tekigun).toBe("Teki2")
		-- Teki3 が Mikata1 と交戦を始めた。周辺の候補だった Teki2 は選べる候補から外れるので、すぐ Teki3
		state = step(state, {
			butai("Mikata1", "Mikatagun", 0, -200),
			butai("Teki2", "Tekigun", 20, -200),
			butai("Teki3", "Tekigun", 25, -200, { kosen = "Mikata1" }),
		}, 0.2, { pinned = "Mikata1" })
		expect(state.dan.Tekigun).toBe("Teki3")
	end
)

test(
	"拠点の所属が替わったら、拠点の段と反対側の段をすぐ入れ替え、前の所属の段を残さない",
	function()
		local state = step(ChumokuNidan.newState(), {
			kyoten("Kawabe", "Tekigun", 0, -200, 80),
			butai("Mikata1", "Mikatagun", 10, -190),
		}, 0, { pinned = ChumokuNidan.kyotenIdOf("Kawabe") })
		expect(state.dan).toEqual({ Mikatagun = "Mikata1", Tekigun = "Kyoten:Kawabe" })
		-- 味方軍が制圧した。範囲の中に敵軍の部隊が攻めてきている
		state = step(state, {
			kyoten("Kawabe", "Mikatagun", 0, -200, 80),
			butai("Mikata1", "Mikatagun", 10, -190),
			butai("Teki1", "Tekigun", -20, -210),
		}, 0.1, { pinned = ChumokuNidan.kyotenIdOf("Kawabe") })
		expect(state.dan).toEqual({ Mikatagun = "Kyoten:Kawabe", Tekigun = "Teki1" })
	end
)

test(
	"拠点を注目したら、範囲の中で拠点を攻めている相手の軍の部隊と上忍を交戦相手にし、潜んでいる伏兵部隊は数えない",
	function()
		-- 味方軍の拠点を攻める敵軍の部隊（範囲の中）と、範囲のすぐ外の敵軍の部隊
		local state = step(ChumokuNidan.newState(), {
			kyoten("Monzen", "Mikatagun", 0, -200, 80),
			butai("Teki2", "Tekigun", 0, -158),
			butai("Teki1", "Tekigun", 35, -230),
		}, 0, { pinned = ChumokuNidan.kyotenIdOf("Monzen") })
		expect(state.dan).toEqual({ Mikatagun = "Kyoten:Monzen", Tekigun = "Teki1" })
		-- 敵軍の拠点の中に、潜んでいる味方の伏兵部隊（ID の順では先）と、攻めている味方部隊
		state = step(ChumokuNidan.newState(), {
			kyoten("Toge", "Tekigun", 0, -200, 80),
			butai("Fukuhei1", "Mikatagun", 0, -200, { senpuku = true }),
			butai("Mikata2", "Mikatagun", 20, -190),
		}, 0, { pinned = ChumokuNidan.kyotenIdOf("Toge") })
		expect(state.dan).toEqual({ Mikatagun = "Mikata2", Tekigun = "Kyoten:Toge" })
		-- 部隊を失って単騎で攻める上忍も、攻める軍に数える
		state = step(ChumokuNidan.newState(), {
			kyoten("Toge", "Tekigun", 0, -200, 80),
			jonin("ShikenJonin3", "Mikatagun", 10, -200),
		}, 0, { pinned = ChumokuNidan.kyotenIdOf("Toge") })
		expect(state.dan).toEqual({ Mikatagun = "Jonin:ShikenJonin3", Tekigun = "Kyoten:Toge" })
	end
)

test("部隊どうしの交戦を、拠点を攻めていることより先にする", function()
	local list = {
		kyoten("Toge", "Tekigun", 0, -200, 80),
		butai("Mikata1", "Mikatagun", 0, -200, { kosen = "Shubi" }),
		butai("Shubi", "Tekigun", 20, -200, { kosen = "Mikata1" }),
	}
	local state = step(ChumokuNidan.newState(), list, 0, { pinned = "Mikata1" })
	expect(state.dan).toEqual({ Mikatagun = "Mikata1", Tekigun = "Shubi" })
	-- 守備を倒し切ったら、攻めている拠点
	state = step(state, { list[1], butai("Mikata1", "Mikatagun", 0, -200) }, 0.25, { pinned = "Mikata1" })
	expect(state.dan).toEqual({ Mikatagun = "Mikata1", Tekigun = "Kyoten:Toge" })
end)

test("周辺の距離と近さは、拠点の範囲の縁から測る（向きのある範囲も）", function()
	-- 拠点の中心までは 65 だが、範囲（80 四方）の縁までは 25
	local state = step(ChumokuNidan.newState(), {
		butai("Mikata1", "Mikatagun", 0, -100),
		kyoten("Toge", "Tekigun", 0, -165, 80),
	}, 0, { pinned = "Mikata1" })
	expect(state.dan).toEqual({ Mikatagun = "Mikata1", Tekigun = "Kyoten:Toge" })
	-- 横 80・縦 20 の範囲。向きなしなら北へ 30 の点は縁から 20、90 度回すと範囲の中
	local point = butai("P", "Mikatagun", 0, -30)
	local flat: Koho = {
		id = "Kyoten:A",
		kind = "Kyoten",
		gun = "Tekigun",
		x = 0,
		z = 0,
		sizeX = 80,
		sizeZ = 20,
		yaw = 0,
	}
	expect(ChumokuNidan.kyoriOf(point, flat)).toBeNear(20)
	local turned = table.clone(flat)
	turned.yaw = 90
	expect(ChumokuNidan.kyoriOf(point, turned)).toBeNear(0)
	expect(ChumokuNidan.kyoriOf(turned, point)).toBeNear(0)
	-- 部隊どうしは位置の間
	expect(ChumokuNidan.kyoriOf(point, butai("Q", "Tekigun", 30, -70))).toBeNear(50)
end)

test(
	"注目がいなくなったら、反対側の段に出していた対象へ移り、それもいなければ自分に一番近い味方軍の軍団（拠点と敵軍は除く）へ移る",
	function()
		local state = step(ChumokuNidan.newState(), {
			butai("Teki1", "Tekigun", 0, -200, { kosen = "Mikata1" }),
			butai("Mikata1", "Mikatagun", 30, -200, { kosen = "Teki1" }),
		}, 0)
		expect(state.chumoku.current).toBe("Teki1")
		expect(state.dan).toEqual({ Mikatagun = "Mikata1", Tekigun = "Teki1" })
		-- 敵将1の部隊が倒れ、カメラは何も無い南を向いている。同じ地点の相手だった味方部隊を注目にする
		state = step(state, { butai("Mikata1", "Mikatagun", 30, -200) }, 1, { look = MINAMI })
		expect(state.chumoku.current).toBe("Mikata1")
		expect(state.dan).toEqual({ Mikatagun = "Mikata1" })
		-- その味方部隊もいなくなった。自分に一番近い味方軍の軍団へ（もっと近い味方の拠点と敵軍の部隊は選ばない）
		state = step(state, {
			butai("Mikata3", "Mikatagun", 100, 50),
			jonin("ShikenJonin3", "Mikatagun", -20, 10),
			kyoten("IgaHonjin", "Mikatagun", 0, 5, 110),
			butai("Teki3", "Tekigun", 5, 5),
		}, 2, { look = MINAMI })
		expect(state.chumoku.current).toBe("Jonin:ShikenJonin3")
		expect(state.dan).toEqual({ Mikatagun = "Jonin:ShikenJonin3", Tekigun = "Teki3" })
	end
)

test(
	"注目は、両軍の候補と拠点のうち、別の候補が ChumokuDelay 秒続けて角度の中で一番になってから移り、角度の中に候補がいない間は今のまま",
	function()
		local list = {
			butai("Teki1", "Tekigun", 0, -200),
			kyoten("Monzen", "Mikatagun", 200, -200, 80),
		}
		local state = step(ChumokuNidan.newState(), list, 0)
		expect(state.dan).toEqual({ Tekigun = "Teki1" })
		-- 北東（拠点の中心の向き）へ振る
		local hokuto = { math.sqrt(0.5), -math.sqrt(0.5) }
		state = step(state, list, 0.1, { look = hokuto })
		expect(state.dan).toEqual({ Tekigun = "Teki1" })
		state = step(state, list, 0.5, { look = hokuto })
		expect(state.dan).toEqual({ Tekigun = "Teki1" })
		state = step(state, list, 0.75, { look = hokuto })
		expect(state.dan).toEqual({ Mikatagun = "Kyoten:Monzen" })
		-- 候補のいない南を向いても、今の注目のまま
		state = step(state, list, 1, { look = MINAMI })
		expect(state.dan).toEqual({ Mikatagun = "Kyoten:Monzen" })
		-- カメラを少し動かしても（角度の中で一番が同じなら）替えない
		for index = 1, 8 do
			local angle = math.rad(45 + (if index % 2 == 0 then 3 else -3))
			state = step(state, list, 1 + index * 0.25, { look = { math.sin(angle), -math.cos(angle) } })
			expect(state.dan).toEqual({ Mikatagun = "Kyoten:Monzen" })
		end
	end
)

test("注目が交戦の相手どうしで行き来しても、2段の対象は同じまま", function()
	-- 2つの部隊が同じ所で交戦していて、カメラの小さな動きで向きの一番が入れ替わる
	local list = {
		butai("Teki1", "Tekigun", 2, -200, { kosen = "Mikata1" }),
		butai("Mikata1", "Mikatagun", -2, -200, { kosen = "Teki1" }),
	}
	local state = step(ChumokuNidan.newState(), list, 0)
	local first = table.clone(state.dan)
	expect(first).toEqual({ Mikatagun = "Mikata1", Tekigun = "Teki1" })
	-- 1 秒ずつ左右へ振る（ChumokuDelay より長いので、注目は入れ替わる）
	local seen: { [string]: boolean } = {}
	for index = 1, 16 do
		local angle = math.rad(if index % 8 < 4 then -1.5 else 1.5)
		state = step(state, list, index * 0.25, { look = { math.sin(angle), -math.cos(angle) } })
		seen[state.chumoku.current :: string] = true
		expect(state.dan).toEqual(first)
	end
	expect(seen).toEqual({ Mikata1 = true, Teki1 = true })
end)

test("候補が無ければ2段とも出さず、注目の段だけなら反対側の段は空にする", function()
	local state = step(ChumokuNidan.newState(), {}, 0)
	expect(state.chumoku.current).toBe(nil)
	expect(state.dan).toEqual({})
	-- 敵軍の部隊だけ（初めは自分に一番近い味方軍の軍団を選ぶが、いないのでカメラの向きの先の敵軍の部隊）
	state = step(state, { butai("Teki1", "Tekigun", 0, -200) }, 0.25)
	expect(state.dan).toEqual({ Tekigun = "Teki1" })
	-- カメラの向きの先に何も無く、味方軍の軍団もいなければ出さない
	state = step(ChumokuNidan.newState(), { kyoten("Monzen", "Mikatagun", 0, 100, 80) }, 0, { look = MINAMI })
	expect(state.dan).toEqual({ Mikatagun = "Kyoten:Monzen" })
	state = step(ChumokuNidan.newState(), { kyoten("Monzen", "Mikatagun", 0, 100, 80) }, 0)
	expect(state.dan).toEqual({})
end)

test(
	"窓口で決めた対象がいればカメラの向きより先に注目にし、いなくなればカメラの向きで選ぶ。部隊を失った上忍はどちらの軍でも段に出す",
	function()
		local list = {
			butai("Teki1", "Tekigun", 0, -200),
			jonin("ShikenJonin1", "Tekigun", 300, 300),
			butai("Mikata1", "Mikatagun", 310, 290),
		}
		local state = step(ChumokuNidan.newState(), list, 0, { pinned = "Jonin:ShikenJonin1" })
		expect(state.dan).toEqual({ Mikatagun = "Mikata1", Tekigun = "Jonin:ShikenJonin1" })
		state = step(state, { list[1], list[3] }, 0.25, { pinned = "Jonin:ShikenJonin1" })
		expect(state.dan).toEqual({ Tekigun = "Teki1" })
	end
)

test("拠点の候補の ID と、確認用の文", function()
	expect(ChumokuNidan.kyotenIdOf("Kawabe")).toBe("Kyoten:Kawabe")
	expect(ChumokuNidan.kyotenOfChumoku("Kyoten:Kawabe")).toBe("Kawabe")
	expect(ChumokuNidan.kyotenOfChumoku("Kyoten:")).toBe(nil)
	expect(ChumokuNidan.kyotenOfChumoku("Mikata1")).toBe(nil)
	expect(ChumokuNidan.kyotenOfChumoku(nil)).toBe(nil)
	-- 部隊 ID・上忍の候補 ID と重ならない
	expect(ChumokuNidan.KYOTEN_PREFIX ~= Minimap.JONIN_CHUMOKU_PREFIX).toBe(true)
	expect(ChumokuNidan.describe(ChumokuNidan.newState())).toBe("Chumoku=-;Mikatagun=-;Tekigun=-")
	local state = step(ChumokuNidan.newState(), {
		butai("Teki1", "Tekigun", 0, -200, { kosen = "Mikata1" }),
		butai("Mikata1", "Mikatagun", 30, -200),
	}, 0)
	expect(ChumokuNidan.describe(state)).toBe("Chumoku=Teki1;Mikatagun=Mikata1;Tekigun=Teki1")
	expect(ChumokuNidan.DAN_JUN).toEqual({ "Mikatagun", "Tekigun" })
end)
