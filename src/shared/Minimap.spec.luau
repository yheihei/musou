--!strict
local Config = require("./Config")
local Minimap = require("./Minimap")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

test("長い辺を地図の一辺に合わせ、縦横の縮尺をそろえる", function()
	expect(Minimap.scaleOf(800, 800, 200)).toBe(0.25)
	expect(Minimap.scaleOf(1100, 1400, 280)).toBe(0.2)
	expect(Minimap.scaleOf(0, 0, 200)).toBe(0)
end)

test("範囲の中心は地図の真ん中、北は上で東は右", function()
	local scale = Minimap.scaleOf(800, 800, 200)
	local cx, cy = Minimap.toMap(-3000, 0, -3000, 0, scale, 200)
	expect(cx).toBe(100)
	expect(cy).toBe(100)
	-- 北（z の -）へ 280 スタッドは上へ 70 ピクセル
	local nx, ny = Minimap.toMap(-3000, -280, -3000, 0, scale, 200)
	expect(nx).toBe(100)
	expect(ny).toBe(30)
	-- 東（x の +）へ 220 スタッドは右へ 55 ピクセル
	local ex, ey = Minimap.toMap(-2780, 0, -3000, 0, scale, 200)
	expect(ex).toBe(155)
	expect(ey).toBe(100)
end)

test("範囲の外の位置は地図の縁に寄せる", function()
	local x, y = Minimap.clampToMap(-20, 230, 200)
	expect(x).toBe(0)
	expect(y).toBe(200)
	local insideX, insideY = Minimap.clampToMap(50, 60, 200)
	expect(insideX).toBe(50)
	expect(insideY).toBe(60)
end)

test("縁から内側へ寄せる幅を渡すと、丸が地図の外で切れない位置に寄せる", function()
	local x, y = Minimap.clampToMap(-20, 230, 200, 5)
	expect(x).toBe(5)
	expect(y).toBe(195)
end)

test("向きのない範囲はそのままの大きさ、90 度回した範囲は縦横が入れ替わる", function()
	local x, z = Minimap.boundsOf(1, 0, 0, 0, 0, 1, 800, 100, 400)
	expect(x).toBe(800)
	expect(z).toBe(400)
	-- Y 軸で 90 度回すと、パーツの X 軸はワールドの -Z、Z 軸はワールドの X を向く
	local turnedX, turnedZ = Minimap.boundsOf(0, -1, 0, 0, 1, 0, 800, 100, 400)
	expect(turnedX).toBe(400)
	expect(turnedZ).toBe(800)
end)

test("斜めに回した範囲は、囲む四角が大きくなる", function()
	local c = math.sqrt(0.5)
	local x, z = Minimap.boundsOf(c, -c, 0, 0, c, c, 100, 10, 100)
	expect(x).toBeNear(100 * c * 2)
	expect(z).toBeNear(100 * c * 2)
end)

test("向きは北から時計回りの度", function()
	expect(Minimap.facingOf(0, -1)).toBeNear(0)
	expect(Minimap.facingOf(1, 0)).toBeNear(90)
	expect(Minimap.facingOf(0, 1)).toBeNear(180)
	expect(Minimap.facingOf(-1, 0)).toBeNear(270)
	expect(Minimap.facingOf(0, 0)).toBe(0)
end)

-- 見ている味方部隊の候補（北を向いたカメラの前に3つ）
local KOHO = {
	{ id = "Mikata1", x = 0, z = -300 },
	{ id = "Mikata2", x = 60, z = -100 },
	{ id = "Mikata3", x = -200, z = 20 },
}

local function params(): Config.MinimapSection
	local p = table.clone(Config.Minimap)
	p.ChumokuAngle = 20
	p.ChumokuDelay = 0.6
	return p
end

test("カメラの向きの角度の中で、向きの差が一番小さい味方部隊を候補にする", function()
	-- カメラは原点で北（z の -）を向く。Mikata1 は真正面、Mikata2 は右へ約 31 度
	expect(Minimap.chumokuKohoOf(KOHO, 0, 0, 0, -1, params())).toBe("Mikata1")
	-- 東へ少し向けると、Mikata2 の方が向きの差が小さい
	local x, z = math.sin(math.rad(25)), -math.cos(math.rad(25))
	expect(Minimap.chumokuKohoOf(KOHO, 0, 0, x, z, params())).toBe("Mikata2")
end)

test("角度の中に味方部隊が無いか、カメラが真下を向いていれば候補は無い", function()
	-- 南を向くと角度の中に誰もいない
	expect(Minimap.chumokuKohoOf(KOHO, 0, 0, 0, 1, params())).toBe(nil)
	expect(Minimap.chumokuKohoOf(KOHO, 0, 0, 0, 0, params())).toBe(nil)
	expect(Minimap.chumokuKohoOf({}, 0, 0, 0, -1, params())).toBe(nil)
end)

test("自分に一番近い味方部隊", function()
	expect(Minimap.nearestOf(KOHO, -180, 0)).toBe("Mikata3")
	expect(Minimap.nearestOf(KOHO, 0, -280)).toBe("Mikata1")
	expect(Minimap.nearestOf({}, 0, 0)).toBe(nil)
end)

test("角度は Config で変えられる", function()
	local wide = params()
	wide.ChumokuAngle = 40
	-- 北向きのカメラから右へ約 31 度の Mikata2 は、20 度なら角度の外、40 度なら角度の中
	local list = { KOHO[2], KOHO[3] }
	expect(Minimap.chumokuKohoOf(list, 0, 0, 0, -1, params())).toBe(nil)
	expect(Minimap.chumokuKohoOf(list, 0, 0, 0, -1, wide)).toBe("Mikata2")
end)

test(
	"まだ選んでいなければ、角度の中の候補を、無ければ自分に一番近い部隊をすぐ選ぶ",
	function()
		local empty: Minimap.Chumoku = { current = nil, pending = nil, since = 0 }
		local alive = { Mikata1 = true, Mikata3 = true }
		expect(Minimap.nextChumoku(empty, "Mikata1", "Mikata3", alive, 10).current).toBe("Mikata1")
		expect(Minimap.nextChumoku(empty, nil, "Mikata3", alive, 10).current).toBe("Mikata3")
	end
)

test(
	"角度の中に味方部隊がいない間は、今の部隊のまま（向き直って戦っても詳細を出し続ける）",
	function()
		local state: Minimap.Chumoku = { current = "Mikata1", pending = nil, since = 0 }
		for now = 10, 20 do
			state = Minimap.nextChumoku(state, nil, "Mikata3", { Mikata1 = true, Mikata3 = true }, now, params())
			expect(state.current).toBe("Mikata1")
		end
	end
)

test("別の候補が ChumokuDelay 秒続いてから切り替える", function()
	local alive = { Mikata1 = true, Mikata2 = true }
	local state: Minimap.Chumoku = { current = "Mikata1", pending = nil, since = 0 }
	state = Minimap.nextChumoku(state, "Mikata2", "Mikata1", alive, 10, params())
	expect(state.current).toBe("Mikata1")
	expect(state.pending).toBe("Mikata2")
	state = Minimap.nextChumoku(state, "Mikata2", "Mikata1", alive, 10.5, params())
	expect(state.current).toBe("Mikata1")
	state = Minimap.nextChumoku(state, "Mikata2", "Mikata1", alive, 10.7, params())
	expect(state.current).toBe("Mikata2")
	expect(state.pending).toBe(nil)
end)

test(
	"候補が行き来する間は切り替えない（カメラの小さな動きで点滅させない）",
	function()
		local alive = { Mikata1 = true, Mikata2 = true, Mikata3 = true }
		local state: Minimap.Chumoku = { current = "Mikata1", pending = nil, since = 0 }
		local now = 10
		for _, koho in { "Mikata2", "Mikata3", "Mikata2", "Mikata1", "Mikata2", "Mikata3" } do
			state = Minimap.nextChumoku(state, koho, "Mikata1", alive, now, params())
			expect(state.current).toBe("Mikata1")
			now += 0.25
		end
	end
)

test("今の部隊がいなくなったら、待たずに候補か一番近い部隊へ移る", function()
	local state: Minimap.Chumoku = { current = "Mikata1", pending = "Mikata2", since = 10 }
	state = Minimap.nextChumoku(state, "Mikata3", "Mikata2", { Mikata2 = true, Mikata3 = true }, 10.1, params())
	expect(state.current).toBe("Mikata3")
	state = Minimap.nextChumoku(state, nil, "Mikata2", { Mikata2 = true }, 10.2, params())
	expect(state.current).toBe("Mikata2")
	-- 味方部隊がいなくなったら選ばない
	state = Minimap.nextChumoku(state, nil, nil, {}, 10.3, params())
	expect(state.current).toBe(nil)
end)
