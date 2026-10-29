--!strict
local ChumokuNidan = require("./ChumokuNidan")
local Config = require("./Config")
local Gun = require("./Gun")
local Minimap = require("./Minimap")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

type Koho = ChumokuNidan.Koho
type Kyoten = ChumokuNidan.Kyoten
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
	p.ChumokuMaxDistance = 120
	p.ChumokuKeepDistance = 160
	return p
end

-- 周辺の距離（Kosen 節の StartDistance の今の値）
local SHUHEN = 30

-- 部隊 butai を率いる上忍 jonin。kosen は率いる部隊の交戦の相手の部隊 ID。候補 ID は将の Minimap.joninChumokuIdOf
local function hikiiru(jonin: string, butai: string, gun: Gun.Gun, x: number, z: number, kosen: string?): Koho
	return {
		id = Minimap.joninChumokuIdOf(jonin),
		joninId = jonin,
		gun = gun,
		x = x,
		z = z,
		butai = butai,
		kosen = kosen,
	}
end

-- 部隊を率いない上忍（単騎）か首領
local function tanki(jonin: string, gun: Gun.Gun, x: number, z: number): Koho
	return { id = Minimap.joninChumokuIdOf(jonin), joninId = jonin, gun = gun, x = x, z = z }
end

-- 拠点の範囲（size 四方。yaw を省くと向きなし）
local function kyoten(id: string, x: number, z: number, size: number, yaw: number?): Kyoten
	return { id = id, x = x, z = z, sizeX = size, sizeZ = size, yaw = yaw or 0 }
end

type Settei = {
	-- カメラの水平の向き（省くと北）
	look: { number }?,
	pinned: string?,
	kyoten: { Kyoten }?,
}

-- 選び直す。キャラクターは原点
local function step(state: State, list: { Koho }, now: number, settei: Settei?): State
	local s: Settei = settei or {}
	local look = s.look or { 0, -1 }
	return ChumokuNidan.next(state, {
		kohoList = list,
		kyotenList = s.kyoten,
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
	"直接ポイントした武将をその軍の段に出し、反対側の段は、近くに別の武将がいても率いる部隊どうしが交戦している武将を出す",
	function()
		-- 北を向いたカメラの真正面に敵将1の部隊。味方将3の部隊と交戦中で、交戦していない味方の武将がもっと近くにいる
		local list = {
			hikiiru("ShikenJonin1", "Teki1", "Tekigun", 0, -100, "Mikata1"),
			hikiiru("ShikenJonin3", "Mikata1", "Mikatagun", 25, -100, "Teki1"),
			hikiiru("ShikenJonin4", "Mikata2", "Mikatagun", 5, -90),
		}
		local state = step(ChumokuNidan.newState(), list, 0)
		expect(state.chumoku.current).toBe("Jonin:ShikenJonin1")
		expect(state.dan).toEqual({ Mikatagun = "Jonin:ShikenJonin3", Tekigun = "Jonin:ShikenJonin1" })
	end
)

test(
	"交戦の相手は、相手の部隊の Kosen から見ても数え、同じ軍の武将は数えない",
	function()
		local list = {
			hikiiru("ShikenJonin3", "Mikata1", "Mikatagun", 0, -200),
			hikiiru("ShikenJonin1", "Teki1", "Tekigun", 20, -200, "Mikata1"),
			hikiiru("ShikenJonin2", "Teki2", "Tekigun", 3, -195),
		}
		local state = step(ChumokuNidan.newState(), list, 0, { pinned = "Jonin:ShikenJonin3" })
		expect(state.dan).toEqual({ Mikatagun = "Jonin:ShikenJonin3", Tekigun = "Jonin:ShikenJonin1" })
		expect(
			#ChumokuNidan.aiteListOf(
				{ hikiiru("A", "A1", "Mikatagun", 0, 0, "B1"), hikiiru("B", "B1", "Mikatagun", 1, 0) },
				hikiiru("A", "A1", "Mikatagun", 0, 0, "B1")
			)
		).toBe(0)
	end
)

test(
	"拠点の守備などの武将のいない部隊と交戦していても、その部隊は段に出さず、同じ拠点の範囲の中の相手の武将を出す",
	function()
		-- 味方軍の門前（80 四方）を攻める敵将2の部隊は門前の守備（候補でない）と交戦している。門前の中には、周辺の距離より
		-- 離れて味方将3の部隊がいる
		local monzen = kyoten("Monzen", 0, -200, 80)
		local list = {
			hikiiru("ShikenJonin2", "Teki2", "Tekigun", -20, -170, "MonzenShubi"),
			hikiiru("ShikenJonin3", "Mikata1", "Mikatagun", 15, -225),
		}
		expect(ChumokuNidan.kyoriOf(list[1], list[2]) > SHUHEN).toBe(true)
		local state = step(ChumokuNidan.newState(), list, 0, { pinned = "Jonin:ShikenJonin2", kyoten = { monzen } })
		expect(state.dan).toEqual({ Mikatagun = "Jonin:ShikenJonin3", Tekigun = "Jonin:ShikenJonin2" })
		-- 注目を味方将3の部隊にしても、両段とも武将
		state = step(ChumokuNidan.newState(), list, 0, { pinned = "Jonin:ShikenJonin3", kyoten = { monzen } })
		expect(state.dan).toEqual({ Mikatagun = "Jonin:ShikenJonin3", Tekigun = "Jonin:ShikenJonin2" })
		-- 範囲の外へ出たら、周辺の距離の外なので反対側の段は出さない（拠点で埋めない）
		local soto = { list[1], hikiiru("ShikenJonin3", "Mikata1", "Mikatagun", 15, -250) }
		state = step(state, soto, 0.25, { pinned = "Jonin:ShikenJonin3", kyoten = { monzen } })
		expect(state.dan).toEqual({ Mikatagun = "Jonin:ShikenJonin3" })
	end
)

test(
	"相手の本陣を攻める味方の武将には、本陣の守備と交戦していても、本陣の中の首領を反対側の段に出す",
	function()
		local honjin = kyoten("FumaHonjin", 0, -300, 110)
		local list = {
			hikiiru("ShikenJonin3", "Mikata1", "Mikatagun", 40, -260, "FumaHonjinShubi"),
			tanki("ShikenShuryo", "Tekigun", 0, -300),
		}
		local state = step(ChumokuNidan.newState(), list, 0, { pinned = "Jonin:ShikenJonin3", kyoten = { honjin } })
		expect(state.dan).toEqual({ Mikatagun = "Jonin:ShikenJonin3", Tekigun = "Jonin:ShikenShuryo" })
	end
)

test("率いる部隊どうしの交戦を、同じ拠点の範囲の中にいることより先にする", function()
	local toge = kyoten("Toge", 0, -200, 80)
	local list = {
		hikiiru("ShikenJonin3", "Mikata1", "Mikatagun", 0, -200, "Teki1"),
		hikiiru("ShikenJonin1", "Teki1", "Tekigun", 25, -200, "Mikata1"),
		-- 同じ拠点の中で、もっと近い敵将2（交戦していない）
		tanki("ShikenJonin2", "Tekigun", 5, -200),
	}
	local state = step(ChumokuNidan.newState(), list, 0, { pinned = "Jonin:ShikenJonin3", kyoten = { toge } })
	expect(state.dan).toEqual({ Mikatagun = "Jonin:ShikenJonin3", Tekigun = "Jonin:ShikenJonin1" })
	-- 敵将1の部隊が倒れたら、同じ拠点の中の敵将2
	state = step(state, { list[1], list[3] }, 0.25, { pinned = "Jonin:ShikenJonin3", kyoten = { toge } })
	expect(state.dan).toEqual({ Mikatagun = "Jonin:ShikenJonin3", Tekigun = "Jonin:ShikenJonin2" })
end)

test("同じ拠点の中かは、拠点の範囲の向きも見る", function()
	-- 横 80・縦 20 の範囲。向きなしなら北へ 30 の点は外、90 度回すと中
	local flat: Kyoten = { id = "A", x = 0, z = 0, sizeX = 80, sizeZ = 20, yaw = 0 }
	local turned: Kyoten = { id = "A", x = 0, z = 0, sizeX = 80, sizeZ = 20, yaw = 90 }
	local list = {
		tanki("ShikenJonin3", "Mikatagun", 0, -38),
		tanki("ShikenJonin1", "Tekigun", 0, 38),
	}
	expect(ChumokuNidan.kyoriOf(list[1], list[2]) > SHUHEN).toBe(true)
	local state = step(ChumokuNidan.newState(), list, 0, { pinned = "Jonin:ShikenJonin3", kyoten = { flat } })
	expect(state.dan).toEqual({ Mikatagun = "Jonin:ShikenJonin3" })
	state = step(ChumokuNidan.newState(), list, 0, { pinned = "Jonin:ShikenJonin3", kyoten = { turned } })
	expect(state.dan).toEqual({ Mikatagun = "Jonin:ShikenJonin3", Tekigun = "Jonin:ShikenJonin1" })
	-- 武将どうしの近さは位置の間
	expect(ChumokuNidan.kyoriOf(tanki("P", "Mikatagun", 0, -30), tanki("Q", "Tekigun", 30, -70))).toBeNear(50)
end)

test(
	"交戦相手がいなければ、注目から周辺の距離（Kosen 節の StartDistance）以内の一番近い反対側の武将を出し、遠くの武将では埋めない（下段を繰り上げない）",
	function()
		expect(Config.Kosen.StartDistance).toBe(SHUHEN)
		local list = {
			hikiiru("ShikenJonin1", "Teki1", "Tekigun", 0, -200),
			hikiiru("ShikenJonin3", "Mikata1", "Mikatagun", 0, -225),
			hikiiru("ShikenJonin4", "Mikata2", "Mikatagun", 0, -170),
		}
		local state = step(ChumokuNidan.newState(), list, 0, { pinned = "Jonin:ShikenJonin1" })
		expect(state.dan).toEqual({ Mikatagun = "Jonin:ShikenJonin3", Tekigun = "Jonin:ShikenJonin1" })
		-- ちょうど周辺の距離（30）は入れる。周辺の距離を省くと Kosen 節の StartDistance
		local kyokai = ChumokuNidan.next(ChumokuNidan.newState(), {
			kohoList = { list[1], list[3] },
			originX = 0,
			originZ = 0,
			lookX = 0,
			lookZ = -1,
			pinned = "Jonin:ShikenJonin1",
			now = 0,
		}, params())
		expect(kyokai.dan).toEqual({ Mikatagun = "Jonin:ShikenJonin4", Tekigun = "Jonin:ShikenJonin1" })
		-- 味方の武将が周辺の距離の外へ離れたら、上段は出さない（敵を上段へ繰り上げない）
		local far = {
			hikiiru("ShikenJonin1", "Teki1", "Tekigun", 0, -200),
			hikiiru("ShikenJonin3", "Mikata1", "Mikatagun", 0, -240),
			hikiiru("ShikenJonin4", "Mikata2", "Mikatagun", 0, -140),
		}
		state = step(state, far, 0.25, { pinned = "Jonin:ShikenJonin1" })
		expect(state.dan).toEqual({ Tekigun = "Jonin:ShikenJonin1" })
		expect(state.dan.Mikatagun).toBe(nil)
	end
)

test("単騎の武将も候補にし、反対側の段は周辺の距離以内の武将を出す", function()
	-- 部隊を失って単騎で戦う敵将1（兵力 0 でも候補）と、そばの味方将3の部隊
	local list = {
		tanki("ShikenJonin1", "Tekigun", 0, -100),
		hikiiru("ShikenJonin3", "Mikata1", "Mikatagun", 12, -100),
	}
	local state = step(ChumokuNidan.newState(), list, 0)
	expect(state.chumoku.current).toBe("Jonin:ShikenJonin1")
	expect(state.dan).toEqual({ Mikatagun = "Jonin:ShikenJonin3", Tekigun = "Jonin:ShikenJonin1" })
end)

test(
	"交戦相手が複数なら注目に近いものを選び、同じ近さなら今出している武将を残す",
	function()
		local function list(teki2X: number): { Koho }
			return {
				hikiiru("ShikenJonin3", "Mikata1", "Mikatagun", 0, -200),
				hikiiru("ShikenJonin1", "Teki1", "Tekigun", 10, -200, "Mikata1"),
				hikiiru("ShikenJonin2", "Teki2", "Tekigun", teki2X, -200, "Mikata1"),
			}
		end
		local state = step(ChumokuNidan.newState(), list(-20), 0, { pinned = "Jonin:ShikenJonin3" })
		expect(state.dan.Tekigun).toBe("Jonin:ShikenJonin1")
		state = step(ChumokuNidan.newState(), list(-5), 0, { pinned = "Jonin:ShikenJonin3" })
		expect(state.dan.Tekigun).toBe("Jonin:ShikenJonin2")
		-- Teki2 が Teki1 と同じ近さになっても、出している Teki2 のまま（ID の順の Teki1 へ替えない）
		for index = 1, 8 do
			state = step(state, list(-10), index * 0.25, { pinned = "Jonin:ShikenJonin3" })
			expect(state.dan.Tekigun).toBe("Jonin:ShikenJonin2")
		end
		expect(
			ChumokuNidan.chikaiOf(
				{ tanki("B", "Tekigun", 0, 10), tanki("A", "Tekigun", 0, -10) },
				tanki("X", "Mikatagun", 0, 0),
				nil
			)
		).toBe("Jonin:A")
	end
)

test(
	"反対側の段は、今の武将が選べる間は、別の武将が ChumokuDelay 秒続けて一番になってから替える",
	function()
		local function list(teki2X: number): { Koho }
			return {
				hikiiru("ShikenJonin3", "Mikata1", "Mikatagun", 0, -200),
				hikiiru("ShikenJonin1", "Teki1", "Tekigun", 10, -200, "Mikata1"),
				hikiiru("ShikenJonin2", "Teki2", "Tekigun", teki2X, -200, "Mikata1"),
			}
		end
		local state = step(ChumokuNidan.newState(), list(20), 0, { pinned = "Jonin:ShikenJonin3" })
		expect(state.dan.Tekigun).toBe("Jonin:ShikenJonin1")
		state = step(state, list(5), 0.25, { pinned = "Jonin:ShikenJonin3" })
		expect(state.dan.Tekigun).toBe("Jonin:ShikenJonin1")
		state = step(state, list(5), 0.5, { pinned = "Jonin:ShikenJonin3" })
		expect(state.dan.Tekigun).toBe("Jonin:ShikenJonin1")
		state = step(state, list(5), 0.85, { pinned = "Jonin:ShikenJonin3" })
		expect(state.dan.Tekigun).toBe("Jonin:ShikenJonin2")
		-- 一番が途中で元に戻れば、待ちを取り直す
		state = step(state, list(-12), 1, { pinned = "Jonin:ShikenJonin3" })
		state = step(state, list(12), 1.25, { pinned = "Jonin:ShikenJonin3" })
		expect(state.dan.Tekigun).toBe("Jonin:ShikenJonin2")
	end
)

test(
	"反対側の今の武将がいなくなったか、選べる武将から外れたら、待たずに替えて古い武将を残さない",
	function()
		local state = step(ChumokuNidan.newState(), {
			hikiiru("ShikenJonin3", "Mikata1", "Mikatagun", 0, -200),
			hikiiru("ShikenJonin1", "Teki1", "Tekigun", 10, -200, "Mikata1"),
			hikiiru("ShikenJonin2", "Teki2", "Tekigun", 20, -200),
		}, 0, { pinned = "Jonin:ShikenJonin3" })
		expect(state.dan.Tekigun).toBe("Jonin:ShikenJonin1")
		-- 敵将1が倒れた。交戦していない敵将2が周辺にいるので、すぐ Teki2
		state = step(state, {
			hikiiru("ShikenJonin3", "Mikata1", "Mikatagun", 0, -200),
			hikiiru("ShikenJonin2", "Teki2", "Tekigun", 20, -200),
		}, 0.1, { pinned = "Jonin:ShikenJonin3" })
		expect(state.dan.Tekigun).toBe("Jonin:ShikenJonin2")
		-- 敵将5の部隊が Mikata1 と交戦を始めた。周辺の武将だった Teki2 は選べる武将から外れるので、すぐ Teki3
		state = step(state, {
			hikiiru("ShikenJonin3", "Mikata1", "Mikatagun", 0, -200),
			hikiiru("ShikenJonin2", "Teki2", "Tekigun", 20, -200),
			hikiiru("ShikenJonin5", "Teki3", "Tekigun", 25, -200, "Mikata1"),
		}, 0.2, { pinned = "Jonin:ShikenJonin3" })
		expect(state.dan.Tekigun).toBe("Jonin:ShikenJonin5")
		-- 敵将5も倒れ、Teki2 も周辺の外へ離れた。反対側の段は出さない（兵力 0 などの古い数を残さない）
		state = step(state, {
			hikiiru("ShikenJonin3", "Mikata1", "Mikatagun", 0, -200),
			hikiiru("ShikenJonin2", "Teki2", "Tekigun", 60, -200),
		}, 0.3, { pinned = "Jonin:ShikenJonin3" })
		expect(state.dan).toEqual({ Mikatagun = "Jonin:ShikenJonin3" })
	end
)

test(
	"注目がいなくなったら、反対側の段に出していた武将へ移り、それもいなければ自分に一番近い武将（両軍のどちらでも。首領も）へ移る",
	function()
		local state = step(ChumokuNidan.newState(), {
			hikiiru("ShikenJonin1", "Teki1", "Tekigun", 0, -100, "Mikata1"),
			hikiiru("ShikenJonin3", "Mikata1", "Mikatagun", 30, -100, "Teki1"),
		}, 0)
		expect(state.chumoku.current).toBe("Jonin:ShikenJonin1")
		expect(state.dan).toEqual({ Mikatagun = "Jonin:ShikenJonin3", Tekigun = "Jonin:ShikenJonin1" })
		-- 敵将1が倒れ、カメラは何も無い南を向いている。同じ地点の相手だった味方の武将を注目にする
		state = step(state, { hikiiru("ShikenJonin3", "Mikata1", "Mikatagun", 30, -100) }, 1, { look = MINAMI })
		expect(state.chumoku.current).toBe("Jonin:ShikenJonin3")
		expect(state.dan).toEqual({ Mikatagun = "Jonin:ShikenJonin3" })
		-- その味方の武将もいなくなった。自分に一番近い武将（味方の首領）へ。周辺の距離の外の敵将2は下段に出さない
		state = step(state, {
			hikiiru("ShikenJonin4", "Mikata3", "Mikatagun", 100, 50),
			tanki("IgaShuryo", "Mikatagun", -20, 10),
			tanki("ShikenJonin2", "Tekigun", 30, 30),
		}, 2, { look = MINAMI })
		expect(state.chumoku.current).toBe("Jonin:IgaShuryo")
		expect(state.dan).toEqual({ Mikatagun = "Jonin:IgaShuryo" })
	end
)

-- #119 の PM判断 2026-10-24 11:52 の場面。キャラクター（原点）の足元の東 8・南 6 に部隊を率いる敵将2、西 90 に戦いと関係の無い
-- 単騎の味方将4がいる。カメラは北の 60 先の敵将1を見ている
local function ashimotoTeki(): { Koho }
	return {
		hikiiru("ShikenJonin1", "Teki1", "Tekigun", 0, -60),
		hikiiru("ShikenJonin2", "Teki2", "Tekigun", 8, 6),
		tanki("ShikenJonin4", "Mikatagun", -90, 0),
	}
end

test(
	"注目がいなくなったら、遠めの戦いと関係の無い味方将より、足元の敵将を先に選んで下段に出し、上段は空けたまま（味方を先にしない）",
	function()
		local list = ashimotoTeki()
		local state = step(ChumokuNidan.newState(), list, 0)
		expect(ChumokuNidan.describe(state)).toBe("Chumoku=Jonin:ShikenJonin1;Mikatagun=-;Tekigun=Jonin:ShikenJonin1")
		-- 敵将1が倒れ、カメラは南（向きの先に武将がいない）。反対側の段は空なので、両軍で一番近い敵将2（10）を注目にし、
		-- 西 90 の味方将4（敵将2の周辺の外）は上段に出さない。待っても味方将4へ移らない
		local after = { list[2], list[3] }
		for index = 0, 8 do
			state = step(state, after, 1 + index * 0.25, { look = MINAMI })
			expect(ChumokuNidan.describe(state)).toBe(
				"Chumoku=Jonin:ShikenJonin2;Mikatagun=-;Tekigun=Jonin:ShikenJonin2"
			)
		end
		-- まだ選んでいないとき（出撃の直後など）も同じ
		state = step(ChumokuNidan.newState(), after, 0, { look = MINAMI })
		expect(ChumokuNidan.describe(state)).toBe("Chumoku=Jonin:ShikenJonin2;Mikatagun=-;Tekigun=Jonin:ShikenJonin2")
		-- 味方の武将のほうが近ければ味方の武将を選び、上段に出す（下段は周辺の距離の内の敵将2）
		state = step(ChumokuNidan.newState(), { list[2], tanki("ShikenJonin4", "Mikatagun", -4, 3) }, 0, {
			look = MINAMI,
		})
		expect(ChumokuNidan.describe(state)).toBe(
			"Chumoku=Jonin:ShikenJonin4;Mikatagun=Jonin:ShikenJonin4;Tekigun=Jonin:ShikenJonin2"
		)
		-- 敵将2も倒れ、味方将4も選ぶ距離の外へ離れた。武将がいないので2段とも出さない
		state = step(state, { tanki("ShikenJonin4", "Mikatagun", -200, 0) }, 1, { look = MINAMI })
		expect(ChumokuNidan.describe(state)).toBe("Chumoku=-;Mikatagun=-;Tekigun=-")
	end
)

test(
	"注目を移した後も、カメラで向けた武将へは今までの猶予で移り、カメラで選んだ注目は近くの武将に奪われない",
	function()
		local list = ashimotoTeki()
		local state = step(ChumokuNidan.newState(), { list[2], list[3] }, 0, { look = MINAMI })
		expect(state.chumoku.current).toBe("Jonin:ShikenJonin2")
		-- 西の味方将4へカメラを向けると、ChumokuDelay 秒の後に移る
		local nishi = { -1, 0 }
		state = step(state, { list[2], list[3] }, 0.25, { look = nishi })
		expect(state.chumoku.current).toBe("Jonin:ShikenJonin2")
		state = step(state, { list[2], list[3] }, 0.9, { look = nishi })
		expect(ChumokuNidan.describe(state)).toBe("Chumoku=Jonin:ShikenJonin4;Mikatagun=Jonin:ShikenJonin4;Tekigun=-")
		-- 向きの先から外しても（南）、足元のもっと近い敵将2へは移らない
		for index = 1, 8 do
			state = step(state, { list[2], list[3] }, 1 + index * 0.25, { look = MINAMI })
			expect(state.chumoku.current).toBe("Jonin:ShikenJonin4")
		end
	end
)

-- #119 の PM判断 2026-10-29 09:45 の場面。キャラクター（原点）の北 40 で敵将1の部隊と味方将3の部隊が交戦していて、
-- 東 60 に部隊を率いる敵将2がいる
local HIGASHI = { 1, 0 }
local function higashiTeki(): { Koho }
	return {
		hikiiru("ShikenJonin1", "Teki1", "Tekigun", 0, -40, "Mikata1"),
		hikiiru("ShikenJonin3", "Mikata1", "Mikatagun", 10, -40, "Teki1"),
		hikiiru("ShikenJonin2", "Teki2", "Tekigun", 60, 0),
	}
end

test(
	"注目がいなくなったときに、カメラが別の武将へ向いて ChumokuDelay 秒たっていなければ、反対側の段の武将へ移り、カメラの向きの先の武将へは向き始めてから ChumokuDelay 秒の後に移る",
	function()
		-- 向き始めたのが、注目がいなくなる 0.3 秒前（1）と、いなくなったのと同時（1.3）
		for _, mukiHajime in { 1, 1.3 } do
			local list = higashiTeki()
			local state = step(ChumokuNidan.newState(), list, 0)
			expect(ChumokuNidan.describe(state)).toBe(
				"Chumoku=Jonin:ShikenJonin1;Mikatagun=Jonin:ShikenJonin3;Tekigun=Jonin:ShikenJonin1"
			)
			if mukiHajime < 1.3 then
				state = step(state, list, mukiHajime, { look = HIGASHI })
				expect(state.chumoku.current).toBe("Jonin:ShikenJonin1")
			end
			-- 敵将1が倒れた。カメラの向きの先の敵将2でなく、反対側の段に出していた味方将3を注目にする（前は敵将2へ待たずに
			-- 移り、上段が空いた）
			local after = { hikiiru("ShikenJonin3", "Mikata1", "Mikatagun", 10, -40), list[3] }
			state = step(state, after, 1.3, { look = HIGASHI })
			expect(ChumokuNidan.describe(state)).toBe(
				"Chumoku=Jonin:ShikenJonin3;Mikatagun=Jonin:ShikenJonin3;Tekigun=-"
			)
			state = step(state, after, mukiHajime + 0.5, { look = HIGASHI })
			expect(state.chumoku.current).toBe("Jonin:ShikenJonin3")
			-- 向き始めてから ChumokuDelay 秒たったら、今までのカメラの切り替えで敵将2へ
			state = step(state, after, mukiHajime + 0.65, { look = HIGASHI })
			expect(ChumokuNidan.describe(state)).toBe(
				"Chumoku=Jonin:ShikenJonin2;Mikatagun=-;Tekigun=Jonin:ShikenJonin2"
			)
		end
	end
)

test(
	"注目がいなくなったときに反対側の段の武将がいなければ、カメラの向きの先の武将より自分に一番近い武将へ移り、猶予の後にカメラの向きの先へ移る。選べる武将がいなければ、カメラの向きの先に遠くの武将がいても2段とも出さない",
	function()
		-- 北 40 に単騎の敵将1（周辺に反対側の武将はいない）、南西 28 に単騎の味方将4、東 60 に敵将2
		local mikata4 = tanki("ShikenJonin4", "Mikatagun", -20, 20)
		local teki2 = hikiiru("ShikenJonin2", "Teki2", "Tekigun", 60, 0)
		local state = step(ChumokuNidan.newState(), { tanki("ShikenJonin1", "Tekigun", 0, -40), mikata4, teki2 }, 0)
		expect(ChumokuNidan.describe(state)).toBe("Chumoku=Jonin:ShikenJonin1;Mikatagun=-;Tekigun=Jonin:ShikenJonin1")
		state = step(state, { tanki("ShikenJonin1", "Tekigun", 0, -40), mikata4, teki2 }, 1, { look = HIGASHI })
		-- 敵将1が倒れた。カメラの向きの先の敵将2（60）より近い味方将4（28）へ
		state = step(state, { mikata4, teki2 }, 1.3, { look = HIGASHI })
		expect(ChumokuNidan.describe(state)).toBe("Chumoku=Jonin:ShikenJonin4;Mikatagun=Jonin:ShikenJonin4;Tekigun=-")
		state = step(state, { mikata4, teki2 }, 1.5, { look = HIGASHI })
		expect(state.chumoku.current).toBe("Jonin:ShikenJonin4")
		state = step(state, { mikata4, teki2 }, 1.65, { look = HIGASHI })
		expect(ChumokuNidan.describe(state)).toBe("Chumoku=Jonin:ShikenJonin2;Mikatagun=-;Tekigun=Jonin:ShikenJonin2")
		-- 敵将2が倒れ、味方将4は選ぶ距離の外へ離れた。カメラの向きの先の東 150 の敵将5（選ぶ距離の外）も選ばず、2段とも出さない
		local toku = { tanki("ShikenJonin4", "Mikatagun", -130, 0), tanki("ShikenJonin5", "Tekigun", 150, 0) }
		for index = 0, 4 do
			state = step(state, toku, 2 + index * 0.25, { look = HIGASHI })
			expect(ChumokuNidan.describe(state)).toBe("Chumoku=-;Mikatagun=-;Tekigun=-")
		end
	end
)

test(
	"注目は、両軍の武将のうち、別の武将が ChumokuDelay 秒続けて角度の中で一番になってから移り、角度の中に武将がいない間（武将のいない拠点だけを見ているときも）は今のまま",
	function()
		local list = {
			hikiiru("ShikenJonin1", "Teki1", "Tekigun", 0, -100),
			tanki("ShikenJonin3", "Mikatagun", 80, -80),
		}
		-- 武将のいない拠点（北西の川上）。拠点は候補にしない
		local kawakami = kyoten("Kawakami", -80, -80, 80)
		local state = step(ChumokuNidan.newState(), list, 0, { kyoten = { kawakami } })
		expect(state.dan).toEqual({ Tekigun = "Jonin:ShikenJonin1" })
		-- 北東（味方将3の向き）へ振る
		local hokuto = { math.sqrt(0.5), -math.sqrt(0.5) }
		state = step(state, list, 0.1, { look = hokuto, kyoten = { kawakami } })
		expect(state.dan).toEqual({ Tekigun = "Jonin:ShikenJonin1" })
		state = step(state, list, 0.5, { look = hokuto, kyoten = { kawakami } })
		expect(state.dan).toEqual({ Tekigun = "Jonin:ShikenJonin1" })
		state = step(state, list, 0.75, { look = hokuto, kyoten = { kawakami } })
		expect(state.dan).toEqual({ Mikatagun = "Jonin:ShikenJonin3" })
		-- 武将のいない拠点（北西の川上）を見ても、拠点は段に出さず、今の注目のまま
		local hokusei = { -math.sqrt(0.5), -math.sqrt(0.5) }
		for index = 1, 4 do
			state = step(state, list, 0.75 + index * 0.25, { look = hokusei, kyoten = { kawakami } })
			expect(state.dan).toEqual({ Mikatagun = "Jonin:ShikenJonin3" })
		end
		-- カメラを少し動かしても（角度の中で一番が同じなら）替えない
		for index = 1, 8 do
			local angle = math.rad(45 + (if index % 2 == 0 then 3 else -3))
			state = step(state, list, 2 + index * 0.25, { look = { math.sin(angle), -math.cos(angle) } })
			expect(state.dan).toEqual({ Mikatagun = "Jonin:ShikenJonin3" })
		end
	end
)

test("注目が交戦の相手どうしで行き来しても、2段の武将は同じまま", function()
	-- 2人の武将の部隊が同じ所で交戦していて、カメラの小さな動きで向きの一番が入れ替わる
	local list = {
		hikiiru("ShikenJonin1", "Teki1", "Tekigun", 2, -100, "Mikata1"),
		hikiiru("ShikenJonin3", "Mikata1", "Mikatagun", -2, -100, "Teki1"),
	}
	local state = step(ChumokuNidan.newState(), list, 0)
	local first = table.clone(state.dan)
	expect(first).toEqual({ Mikatagun = "Jonin:ShikenJonin3", Tekigun = "Jonin:ShikenJonin1" })
	-- 1 秒ずつ左右へ振る（ChumokuDelay より長いので、注目は入れ替わる）
	local seen: { [string]: boolean } = {}
	for index = 1, 16 do
		local angle = math.rad(if index % 8 < 4 then -1.5 else 1.5)
		state = step(state, list, index * 0.25, { look = { math.sin(angle), -math.cos(angle) } })
		seen[state.chumoku.current :: string] = true
		expect(state.dan).toEqual(first)
	end
	expect(seen).toEqual({ ["Jonin:ShikenJonin3"] = true, ["Jonin:ShikenJonin1"] = true })
end)

test(
	"武将がいなければ2段とも出さず、拠点だけでは出さない。注目の段だけなら反対側の段は空にする",
	function()
		local state = step(ChumokuNidan.newState(), {}, 0)
		expect(state.chumoku.current).toBe(nil)
		expect(state.dan).toEqual({})
		-- 武将のいない拠点だけ（カメラの向きの先にあっても）
		state = step(ChumokuNidan.newState(), {}, 0, { kyoten = { kyoten("Monzen", 0, -100, 80) } })
		expect(state.dan).toEqual({})
		-- 敵軍の武将だけ（カメラの向きの先の敵軍の武将）
		state = step(state, { hikiiru("ShikenJonin1", "Teki1", "Tekigun", 0, -100) }, 0.25)
		expect(state.dan).toEqual({ Tekigun = "Jonin:ShikenJonin1" })
		-- 武将が ChumokuMaxDistance より遠くにしかいなければ、カメラの向きの先でも、向きの先に何も無くても出さない
		for _, look in { { 0, -1 }, MINAMI } do
			state = step(ChumokuNidan.newState(), { hikiiru("ShikenJonin1", "Teki1", "Tekigun", 0, -200) }, 0, {
				look = look,
			})
			expect(state.chumoku.current).toBe(nil)
			expect(state.dan).toEqual({})
		end
	end
)

test(
	"窓口で決めた武将がいれば、遠くても、カメラの向きより先に注目にし、いなくなればカメラの向きで選ぶ。単騎の上忍はどちらの軍でも段に出す",
	function()
		-- 窓口で決めた敵将1は ChumokuKeepDistance より遠い
		local list = {
			hikiiru("ShikenJonin2", "Teki2", "Tekigun", 0, -100),
			tanki("ShikenJonin1", "Tekigun", 300, 300),
			hikiiru("ShikenJonin3", "Mikata1", "Mikatagun", 310, 290),
		}
		local state = step(ChumokuNidan.newState(), list, 0, { pinned = "Jonin:ShikenJonin1" })
		expect(state.dan).toEqual({ Mikatagun = "Jonin:ShikenJonin3", Tekigun = "Jonin:ShikenJonin1" })
		state = step(state, { list[1], list[3] }, 0.25, { pinned = "Jonin:ShikenJonin1" })
		expect(state.dan).toEqual({ Tekigun = "Jonin:ShikenJonin2" })
	end
)

test(
	"単騎の将を注目にした直後に、その将が増援の合流で新しい部隊を持っても、同じ将の段のまま（カメラの向きの別の武将へ移らない）",
	function()
		-- 10/23 の Studio の場面。窓口で部隊なしの敵将2を注目にし、カメラの向きの先（北）には敵首領がいる
		local shuryo = tanki("ShikenShuryo", "Tekigun", 0, -300)
		local before = {
			tanki("ShikenJonin2", "Tekigun", 60, -100),
			shuryo,
		}
		local state = step(ChumokuNidan.newState(), before, 0, { pinned = "Jonin:ShikenJonin2" })
		expect(state.dan).toEqual({ Tekigun = "Jonin:ShikenJonin2" })
		-- 増援が合流して、別の部隊 ID の部隊（Teki2Saihen1）を率いた
		local after = {
			hikiiru("ShikenJonin2", "Teki2Saihen1", "Tekigun", 62, -100),
			shuryo,
		}
		for index = 1, 8 do
			state = step(state, after, index * 0.25, { pinned = "Jonin:ShikenJonin2" })
			expect(state.chumoku.current).toBe("Jonin:ShikenJonin2")
			expect(state.dan).toEqual({ Tekigun = "Jonin:ShikenJonin2" })
		end
		-- 窓口で決めていなくても同じ。カメラで選んだ将を見続けている間（南を向いて角度の中に武将がいない間）は替えない
		state = step(ChumokuNidan.newState(), before, 0, { look = { 0.6, -0.8 } })
		expect(state.chumoku.current).toBe("Jonin:ShikenJonin2")
		for index = 1, 8 do
			state = step(state, after, index * 0.25, { look = MINAMI })
			expect(state.chumoku.current).toBe("Jonin:ShikenJonin2")
		end
	end
)

test(
	"反対側の段の将が、単騎から増援の合流で部隊を持っても、部隊を失って単騎になっても、周辺にいる間は待たずにそのまま出す",
	function()
		local mikata = hikiiru("ShikenJonin3", "Mikata1", "Mikatagun", 0, -200)
		local state = step(ChumokuNidan.newState(), {
			mikata,
			tanki("ShikenJonin1", "Tekigun", 12, -200),
			-- もっと遠い周辺の敵将2（同じ近さにならない限り替えない）
			hikiiru("ShikenJonin2", "Teki2", "Tekigun", 25, -200),
		}, 0, { pinned = "Jonin:ShikenJonin3" })
		expect(state.dan).toEqual({ Mikatagun = "Jonin:ShikenJonin3", Tekigun = "Jonin:ShikenJonin1" })
		-- 敵将1が増援の合流で Teki1Saihen1 を率いた
		state = step(state, {
			mikata,
			hikiiru("ShikenJonin1", "Teki1Saihen1", "Tekigun", 13, -200),
			hikiiru("ShikenJonin2", "Teki2", "Tekigun", 25, -200),
		}, 0.25, { pinned = "Jonin:ShikenJonin3" })
		expect(state.dan.Tekigun).toBe("Jonin:ShikenJonin1")
		expect(state.aite.pending).toBe(nil)
		-- その部隊も失って単騎に戻った
		state = step(state, {
			mikata,
			tanki("ShikenJonin1", "Tekigun", 14, -200),
			hikiiru("ShikenJonin2", "Teki2", "Tekigun", 25, -200),
		}, 0.5, { pinned = "Jonin:ShikenJonin3" })
		expect(state.dan.Tekigun).toBe("Jonin:ShikenJonin1")
		-- 敵将1が倒れたら、既存の決まりのまま待たずに周辺の敵将2へ替え、周辺の外へ離れたら段を出さない
		state = step(state, {
			mikata,
			hikiiru("ShikenJonin2", "Teki2", "Tekigun", 25, -200),
		}, 0.6, { pinned = "Jonin:ShikenJonin3" })
		expect(state.dan.Tekigun).toBe("Jonin:ShikenJonin2")
		state = step(state, {
			mikata,
			hikiiru("ShikenJonin2", "Teki2", "Tekigun", 45, -200),
		}, 0.7, { pinned = "Jonin:ShikenJonin3" })
		expect(state.dan).toEqual({ Mikatagun = "Jonin:ShikenJonin3" })
	end
)

test(
	"注目にする距離は、実体化圏（上忍と首領を個体で出す半径）の内で、保つ距離は選ぶ距離以上",
	function()
		local p = Config.Minimap
		expect(p.ChumokuMaxDistance <= Config.Jittaikaken.AppearRadius).toBe(true)
		expect(p.ChumokuKeepDistance <= Config.Jittaikaken.DisappearRadius).toBe(true)
		expect(p.ChumokuMaxDistance <= p.ChumokuKeepDistance).toBe(true)
		-- 周辺の武将（注目から StartDistance 以内）より遠くまで注目にできる
		expect(p.ChumokuMaxDistance > Config.Kosen.StartDistance).toBe(true)
	end
)

-- 10/24 の Studio の場面（試験用ステージの中央）。キャラクター（原点）の北 2 に敵将1の部隊、東 9 に味方将3の部隊がいて、
-- カメラは北を向く。数百スタッド先の北の本陣に敵首領
local function chuoRansen(kosen: boolean): { Koho }
	return {
		hikiiru("ShikenJonin1", "Teki1", "Tekigun", 0, -2, if kosen then "Mikata1" else nil),
		hikiiru("ShikenJonin3", "Mikata1", "Mikatagun", 9, 0, if kosen then "Teki1" else nil),
		tanki("ShikenShuryo", "Tekigun", 0, -420),
	}
end

test(
	"目の前で敵将と乱戦している間は、カメラの向きの先の遠くの敵首領を注目にせず、上段に味方将3・下段に敵将1を出す（10/24 の Studio の場面）",
	function()
		for _, kosen in { true, false } do
			local list = chuoRansen(kosen)
			-- 出撃の直後から敵首領が注目のままだった状態（MinimapNidan が Chumoku=Jonin:ShikenShuryo;Mikatagun=-;
			-- Tekigun=Jonin:ShikenShuryo）からも、まだ選んでいない状態からも
			local shuryo: State = {
				chumoku = { current = "Jonin:ShikenShuryo", pending = nil, since = 0 },
				aite = { current = nil, pending = nil, since = 0 },
				dan = { Tekigun = "Jonin:ShikenShuryo" },
			}
			expect(ChumokuNidan.describe(shuryo)).toBe(
				"Chumoku=Jonin:ShikenShuryo;Mikatagun=-;Tekigun=Jonin:ShikenShuryo"
			)
			for _, start in { shuryo, ChumokuNidan.newState() } do
				local state = step(start, list, 1)
				-- 足元の敵将1と、カメラの向きの外の味方将3は向きでは選ばないので、自分に一番近い武将（足元の敵将1）を注目にする
				-- （#119 の PM判断 2026-10-24 11:52。前は味方軍の武将を先にして味方将3だった）。2段は同じ
				expect(state.chumoku.current).toBe("Jonin:ShikenJonin1")
				expect(state.dan).toEqual({ Mikatagun = "Jonin:ShikenJonin3", Tekigun = "Jonin:ShikenJonin1" })
				for index = 1, 8 do
					state = step(state, list, 1 + index * 0.25)
					expect(ChumokuNidan.describe(state)).toBe(
						"Chumoku=Jonin:ShikenJonin1;Mikatagun=Jonin:ShikenJonin3;Tekigun=Jonin:ShikenJonin1"
					)
				end
			end
		end
		-- 味方の武将がいなければ、敵将1の段だけ
		local solo = { chuoRansen(true)[1], chuoRansen(true)[3] }
		local state = step(ChumokuNidan.newState(), solo, 0)
		expect(ChumokuNidan.describe(state)).toBe("Chumoku=Jonin:ShikenJonin1;Mikatagun=-;Tekigun=Jonin:ShikenJonin1")
	end
)

test(
	"注目の敵将が倒れたら、カメラの向きの先の遠くの味方首領へ移らず、反対側の段の味方将3へ移る（10/24 の伊賀1の場面）",
	function()
		-- 味方将3の横に同行し、北の 25 で敵将1の部隊と味方将3の部隊が交戦している。北の約 558 先に味方首領 ハヤテ
		local mikata = hikiiru("ShikenJonin3", "Mikata1", "Mikatagun", 6, 0, "Teki1")
		local hayate = tanki("Hayate", "Mikatagun", 3, -558)
		local state = step(ChumokuNidan.newState(), {
			mikata,
			hikiiru("ShikenJonin1", "Teki1", "Tekigun", 0, -25, "Mikata1"),
			hayate,
		}, 0)
		expect(state.chumoku.current).toBe("Jonin:ShikenJonin1")
		expect(state.dan).toEqual({ Mikatagun = "Jonin:ShikenJonin3", Tekigun = "Jonin:ShikenJonin1" })
		-- 敵将1が倒れた。カメラは北（ハヤテの向き）のまま
		for index = 1, 8 do
			state = step(state, { mikata, hayate }, 1 + index * 0.25)
			expect(state.chumoku.current).toBe("Jonin:ShikenJonin3")
			expect(state.dan).toEqual({ Mikatagun = "Jonin:ShikenJonin3" })
		end
	end
)

test(
	"注目が ChumokuKeepDistance より遠ざかったら保たずに外し、すぐ自分に一番近い武将へ移る。向け直せば近づいた武将へ移る",
	function()
		local mikata = tanki("ShikenJonin3", "Mikatagun", 40, 30)
		local function list(tekiZ: number): { Koho }
			return { tanki("ShikenJonin2", "Tekigun", 0, tekiZ), mikata }
		end
		local state = step(ChumokuNidan.newState(), list(-100), 0)
		expect(state.dan).toEqual({ Tekigun = "Jonin:ShikenJonin2" })
		-- 選ぶ距離（120）より遠ざかっても、保つ距離（160。ちょうども）の内なら、拠点だけを見ても前の武将のまま
		for index, z in { -130, -150, -160 } do
			state = step(state, list(z), index * 0.25, { look = { -1, 0 } })
			expect(state.chumoku.current).toBe("Jonin:ShikenJonin2")
		end
		-- 保つ距離の外へ出たら、カメラが向いたままでも待たずに外し、近い武将（味方将3）へ
		state = step(state, list(-165), 1)
		expect(state.chumoku.current).toBe("Jonin:ShikenJonin3")
		expect(state.dan).toEqual({ Mikatagun = "Jonin:ShikenJonin3" })
		-- 選ぶ距離の外の間は、カメラの向きの先でも移らない
		for index = 1, 4 do
			state = step(state, list(-130), 1 + index * 0.25)
			expect(state.chumoku.current).toBe("Jonin:ShikenJonin3")
		end
		-- 選ぶ距離（ちょうども）の内へ戻れば、向けた武将へ ChumokuDelay 秒の後に移る
		state = step(state, list(-120), 3)
		expect(state.chumoku.current).toBe("Jonin:ShikenJonin3")
		state = step(state, list(-120), 3.65)
		expect(state.chumoku.current).toBe("Jonin:ShikenJonin2")
	end
)

test(
	"注目がいなくなったときの移り先も ChumokuMaxDistance の内だけで、選ぶ距離の外の反対側の段の武将より近くの武将、誰もいなければ2段とも出さない",
	function()
		-- 注目の敵将1の交戦相手の味方将3は 125 先、別の味方将4も 125 先、敵将2は東の 110
		local mikata3 = hikiiru("ShikenJonin3", "Mikata1", "Mikatagun", 0, -125, "Teki1")
		local mikata4 = tanki("ShikenJonin4", "Mikatagun", -125, 0)
		local teki2 = tanki("ShikenJonin2", "Tekigun", 110, 0)
		local state = step(ChumokuNidan.newState(), {
			hikiiru("ShikenJonin1", "Teki1", "Tekigun", 0, -100, "Mikata1"),
			mikata3,
			mikata4,
			teki2,
		}, 0)
		-- 反対側の段は注目との関係で選ぶので、自分から 125 の味方将3も出す
		expect(state.dan).toEqual({ Mikatagun = "Jonin:ShikenJonin3", Tekigun = "Jonin:ShikenJonin1" })
		-- 敵将1が倒れ、カメラは南。反対側の段の味方将3も味方将4も選ぶ距離の外なので、選ぶ距離の内の敵将2
		state = step(state, { mikata3, mikata4, teki2 }, 1, { look = MINAMI })
		expect(state.chumoku.current).toBe("Jonin:ShikenJonin2")
		expect(state.dan).toEqual({ Tekigun = "Jonin:ShikenJonin2" })
		-- 敵将2も倒れた。選ぶ距離の内に誰もいないので、2段とも出さない（遠くの味方将3・4で埋めない）
		state = step(state, { mikata3, mikata4 }, 2, { look = MINAMI })
		expect(state.chumoku.current).toBe(nil)
		expect(state.dan).toEqual({})
		expect(ChumokuNidan.describe(state)).toBe("Chumoku=-;Mikatagun=-;Tekigun=-")
		-- 味方軍の武将が選ぶ距離の内にいても、もっと近い敵軍の武将を選ぶ（#119 の PM判断 2026-10-24 11:52）
		state = step(ChumokuNidan.newState(), {
			tanki("ShikenJonin4", "Mikatagun", -100, 0),
			tanki("ShikenJonin2", "Tekigun", 20, 0),
		}, 0, { look = MINAMI })
		expect(state.chumoku.current).toBe("Jonin:ShikenJonin2")
	end
)

test(
	"窓口で決めた遠くの武将は、決めるのをやめた後、保つ距離の外なら外れて近くの武将へ移る",
	function()
		local list = {
			tanki("ShikenShuryo", "Tekigun", 0, -420),
			hikiiru("ShikenJonin3", "Mikata1", "Mikatagun", 30, 20),
		}
		local state = step(ChumokuNidan.newState(), list, 0, { pinned = "Jonin:ShikenShuryo" })
		expect(state.dan).toEqual({ Tekigun = "Jonin:ShikenShuryo" })
		state = step(state, list, 0.25)
		expect(state.chumoku.current).toBe("Jonin:ShikenJonin3")
		expect(state.dan).toEqual({ Mikatagun = "Jonin:ShikenJonin3" })
	end
)

test("確認用の文", function()
	expect(ChumokuNidan.describe(ChumokuNidan.newState())).toBe("Chumoku=-;Mikatagun=-;Tekigun=-")
	local state = step(ChumokuNidan.newState(), {
		hikiiru("ShikenJonin1", "Teki1", "Tekigun", 0, -100, "Mikata1"),
		hikiiru("ShikenJonin3", "Mikata1", "Mikatagun", 30, -100),
	}, 0)
	expect(ChumokuNidan.describe(state)).toBe(
		"Chumoku=Jonin:ShikenJonin1;Mikatagun=Jonin:ShikenJonin3;Tekigun=Jonin:ShikenJonin1"
	)
	expect(ChumokuNidan.DAN_JUN).toEqual({ "Mikatagun", "Tekigun" })
end)
