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

-- 自分のキャラクターのそばの部隊（Soba。拠点の中心の守備など）と、同じ方向の遠くの部隊（Toku）。キャラクターは原点で北を向く
local SOBA = { id = "Soba", x = 0, z = -6 }
local TOKU = { id = "Toku", x = 15, z = -150 }

test(
	"キャラクターのそばの部隊は向きの候補にせず、同じ方向の遠くの部隊を選ぶ（#119 の PM判断 10/20 朝の案A）",
	function()
		-- Soba は真正面（向きの差 0 度）でも、キャラクターから 15 スタッド以内なので候補にしない
		expect(Minimap.chumokuKohoOf({ SOBA, TOKU }, 0, 0, 0, -1, params())).toBe("Toku")
		-- 遠くの部隊がいなければ、向きの候補は無い（そばの部隊は向きでは選ばない）
		expect(Minimap.chumokuKohoOf({ SOBA }, 0, 0, 0, -1, params())).toBe(nil)
		-- 起点をキャラクターの後ろのカメラの位置（12 スタッド後ろ）にすると、そばの部隊が真正面になって選ばれていた（直す前）
		expect(Minimap.chumokuKohoOf({ SOBA, TOKU }, 0, 12, 0, -1, params())).toBe("Soba")
	end
)

test(
	"そばとみなすのは、キャラクターから ChumokuMinDistance スタッド以内（境目を含む）",
	function()
		local p = params()
		expect(p.ChumokuMinDistance).toBe(15)
		-- ちょうど 15 は候補にしない。15 より少しでも遠ければ候補にする
		local at = { id = "Kyokai", x = 0, z = -15 }
		local beyond = { id = "Kyokai", x = 0, z = -15.01 }
		expect(Minimap.chumokuKohoOf({ at }, 0, 0, 0, -1, p)).toBe(nil)
		expect(Minimap.chumokuKohoOf({ beyond }, 0, 0, 0, -1, p)).toBe("Kyokai")
		-- 斜めでも、水平の距離で測る（9, -12 は距離 15）
		expect(Minimap.chumokuKohoOf({ { id = "Naname", x = 9, z = -12 } }, 0, 0, 0, -1, p)).toBe(nil)
		-- Config で変えられる
		local wide = params()
		wide.ChumokuMinDistance = 200
		expect(Minimap.chumokuKohoOf({ SOBA, TOKU }, 0, 0, 0, -1, wide)).toBe(nil)
		local none = params()
		none.ChumokuMinDistance = 0
		expect(Minimap.chumokuKohoOf({ SOBA, TOKU }, 0, 0, 0, -1, none)).toBe("Soba")
	end
)

test(
	"カメラを見下ろしても水平の向きが残れば同じ部隊を選び、真下を向いて水平の向きが無ければ候補は無い",
	function()
		-- LookVector の水平の成分だけを使うので、見下ろす角度（水平の成分の長さ）で候補は変わらない
		for _, horizontal in { 1, 0.5, 0.17, 0.01 } do
			expect(Minimap.chumokuKohoOf({ SOBA, TOKU }, 0, 0, 0, -horizontal, params())).toBe("Toku")
		end
		-- キャラクターの真上から真下を向くと、水平の向きが無い
		expect(Minimap.chumokuKohoOf({ SOBA, TOKU }, 0, 0, 0, -1e-4, params())).toBe(nil)
	end
)

test(
	"カメラが少し揺れても、そばの部隊へ移らない（向きの候補は遠くの部隊のまま）",
	function()
		local list = { SOBA, TOKU, { id = "Higashi", x = 200, z = -10 } }
		-- Toku の方向（北から右へ約 5.7 度）の前後 ±8 度
		for _, degrees in { -2.3, 0, 3, 5.7, 9, 13.7 } do
			local x, z = math.sin(math.rad(degrees)), -math.cos(math.rad(degrees))
			expect(Minimap.chumokuKohoOf(list, 0, 0, x, z, params())).toBe("Toku")
		end
		-- 0.25 秒ごとに揺れても、今の部隊（Toku）のまま
		local alive = { Soba = true, Toku = true, Higashi = true }
		local state: Minimap.Chumoku = { current = "Toku", pending = nil, since = 0 }
		local now = 10
		for _, degrees in { -2, 2, -2, 2, -2, 2 } do
			local x, z = math.sin(math.rad(degrees)), -math.cos(math.rad(degrees))
			local koho = Minimap.chumokuKohoOf(list, 0, 0, x, z, params())
			state = Minimap.nextChumoku(state, koho, Minimap.nearestOf(list, 0, 0), alive, now, params())
			expect(state.current).toBe("Toku")
			now += 0.25
		end
	end
)

test(
	"そばの部隊しかいない初めは、一番近い部隊としてそばの部隊の詳細を出し、選んだ部隊がいなくなったらそばの部隊へ移る",
	function()
		local empty: Minimap.Chumoku = { current = nil, pending = nil, since = 0 }
		local koho = Minimap.chumokuKohoOf({ SOBA }, 0, 0, 0, -1, params())
		expect(koho).toBe(nil)
		local nearest = Minimap.nearestOf({ SOBA }, 0, 0)
		expect(Minimap.nextChumoku(empty, koho, nearest, { Soba = true }, 10, params()).current).toBe("Soba")
		-- 遠くの部隊を見ている間に、その部隊が全滅した。向きの先にほかの部隊がいなければ、一番近い（そばの）部隊へすぐ移る
		local state: Minimap.Chumoku = { current = "Toku", pending = nil, since = 0 }
		state = Minimap.nextChumoku(state, nil, "Soba", { Soba = true }, 11, params())
		expect(state.current).toBe("Soba")
		-- そばの部隊を出している間も、遠くの部隊が向きの先に入れば、猶予の後に切り替える
		local list = { SOBA, TOKU }
		local alive = { Soba = true, Toku = true }
		state =
			Minimap.nextChumoku(state, Minimap.chumokuKohoOf(list, 0, 0, 0, -1, params()), "Soba", alive, 12, params())
		expect(state.current).toBe("Soba")
		state = Minimap.nextChumoku(
			state,
			Minimap.chumokuKohoOf(list, 0, 0, 0, -1, params()),
			"Soba",
			alive,
			12.7,
			params()
		)
		expect(state.current).toBe("Toku")
	end
)

test(
	"向きの先に誰もいない間は、今の部隊のまま（毎回一番近いそばの部隊へ戻さない）",
	function()
		local list = { SOBA, TOKU }
		local alive = { Soba = true, Toku = true }
		local state: Minimap.Chumoku = { current = "Toku", pending = nil, since = 0 }
		-- 南を向くと、角度の中に遠くの部隊はいない（そばの部隊は向きでは選ばない）
		for now = 10, 15 do
			local koho = Minimap.chumokuKohoOf(list, 0, 0, 0, 1, params())
			expect(koho).toBe(nil)
			state = Minimap.nextChumoku(state, koho, Minimap.nearestOf(list, 0, 0), alive, now, params())
			expect(state.current).toBe("Toku")
		end
	end
)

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

test(
	"今の対象がいなくなったら、待たずに移り先へ移り、角度の中の別の候補へは向き始めてから ChumokuDelay 秒の後に移る",
	function()
		local alive = { Mikata2 = true, Mikata3 = true }
		-- Mikata3 を向き始めて 0.3 秒のときに、今の Mikata1 がいなくなった。角度の中の Mikata3 でなく、移り先の Mikata2 へ移る
		-- （#119 の PM判断 2026-10-29 09:45。前は角度の中の候補へ待たずに移った）
		local state: Minimap.Chumoku = { current = "Mikata1", pending = "Mikata3", since = 10 }
		state = Minimap.nextChumoku(state, "Mikata3", "Mikata2", alive, 10.3, params())
		expect(state.current).toBe("Mikata2")
		expect(state.pending).toBe("Mikata3")
		-- 向き始めてから ChumokuDelay 秒たったら、いつもの切り替えで Mikata3 へ
		state = Minimap.nextChumoku(state, "Mikata3", "Mikata2", alive, 10.5, params())
		expect(state.current).toBe("Mikata2")
		state = Minimap.nextChumoku(state, "Mikata3", "Mikata2", alive, 10.65, params())
		expect(state.current).toBe("Mikata3")
		expect(state.pending).toBe(nil)
		-- いなくなったときに向き始めたなら、そこから ChumokuDelay 秒
		state = { current = "Mikata1", pending = nil, since = 0 }
		state = Minimap.nextChumoku(state, "Mikata3", "Mikata2", alive, 20, params())
		expect(state.current).toBe("Mikata2")
		state = Minimap.nextChumoku(state, "Mikata3", "Mikata2", alive, 20.5, params())
		expect(state.current).toBe("Mikata2")
		state = Minimap.nextChumoku(state, "Mikata3", "Mikata2", alive, 20.65, params())
		expect(state.current).toBe("Mikata3")
		-- 角度の中に候補がいなければ移り先のまま。移り先も候補も無ければ選ばない
		state =
			Minimap.nextChumoku({ current = "Mikata1", pending = nil, since = 0 }, nil, "Mikata2", alive, 30, params())
		expect(state.current).toBe("Mikata2")
		state = Minimap.nextChumoku(state, nil, nil, {}, 30.1, params())
		expect(state.current).toBe(nil)
	end
)

test("部隊を失った上忍は、部隊 ID と重ならない ID で見ている対象の候補にする", function()
	local id = Minimap.joninChumokuIdOf("ShikenJonin3")
	expect(id).toBe("Jonin:ShikenJonin3")
	expect(Minimap.joninOfChumoku(id)).toBe("ShikenJonin3")
	expect(Minimap.joninOfChumoku("Mikata1")).toBe(nil)
	expect(Minimap.joninOfChumoku("Jonin:")).toBe(nil)
	expect(Minimap.joninOfChumoku(nil)).toBe(nil)
end)

test(
	"そばの上忍だけは、画面の中央（ChumokuNearAngle 度以内）に捉えれば候補にする。守備などの上忍のいない部隊と足元は候補にしない",
	function()
		local p = params()
		p.ChumokuNearAngle = 6
		p.ChumokuNearMin = 3
		-- 北 8 の上忍（部隊を失った上忍）と、北 200 の遠くの部隊。上忍は真北、遠くの部隊は北から右へ 10 度
		local jonin = { id = "Jonin:ShikenJonin3", x = 0, z = -8, jonin = true }
		local toku = { id = "Toku", x = 200 * math.sin(math.rad(10)), z = -200 * math.cos(math.rad(10)) }
		local id, near = Minimap.chumokuKohoOf({ jonin, toku }, 0, 0, 0, -1, p)
		expect(id).toBe("Jonin:ShikenJonin3")
		expect(near).toBe(true)
		-- 上忍を画面の中央から 7 度外すと、遠くの部隊を選ぶ
		local x, z = math.sin(math.rad(7)), -math.cos(math.rad(7))
		local far, farNear = Minimap.chumokuKohoOf({ jonin, toku }, 0, 0, x, z, p)
		expect(far).toBe("Toku")
		expect(farNear).toBe(false)
		-- 同じ所にいる守備（上忍のいない部隊）は、真ん中に捉えても候補にしない
		local shubi = { id = "Kawabe", x = 0, z = -8 }
		expect(Minimap.chumokuKohoOf({ shubi, toku }, 0, 0, x, z, p)).toBe("Toku")
		expect(Minimap.chumokuKohoOf({ shubi }, 0, 0, 0, -1, p)).toBe(nil)
		-- 足元（ChumokuNearMin 以内）の上忍は候補にしない（向きの差が測れない近さ）
		local ashimoto = { id = "Jonin:Ashimoto", x = 0, z = -3, jonin = true }
		expect(Minimap.chumokuKohoOf({ ashimoto }, 0, 0, 0, -1, p)).toBe(nil)
		-- そばの上忍と遠くの部隊が両方真ん中なら、向きの差が小さい方（北から右へ 0.5 度を向くと、上忍は 0.5 度、
		-- 北から右へ 0.6 度の遠くの部隊は 0.1 度）
		local front = { id = "Toku2", x = 200 * math.sin(math.rad(0.6)), z = -200 * math.cos(math.rad(0.6)) }
		local lookX, lookZ = math.sin(math.rad(0.5)), -math.cos(math.rad(0.5))
		expect(Minimap.chumokuKohoOf({ jonin, front }, 0, 0, lookX, lookZ, p)).toBe("Toku2")
	end
)

test("ChumokuNearAngle を 0 にすると、今までどおりそばの上忍も向きの候補にしない", function()
	local p = params()
	p.ChumokuNearAngle = 0
	local jonin = { id = "Jonin:ShikenJonin3", x = 0, z = -8, jonin = true }
	expect(Minimap.chumokuKohoOf({ jonin }, 0, 0, 0, -1, p)).toBe(nil)
	expect(Minimap.chumokuKohoOf({ jonin, TOKU }, 0, 0, 0, -1, p)).toBe("Toku")
end)

test("そばの上忍へは ChumokuNearDelay 秒続けて捉えてから切り替える", function()
	local p = params()
	p.ChumokuDelay = 0.6
	p.ChumokuNearDelay = 1.2
	local alive = { Toku = true, ["Jonin:ShikenJonin3"] = true }
	local state: Minimap.Chumoku = { current = "Toku", pending = nil, since = 0 }
	state = Minimap.nextChumoku(state, "Jonin:ShikenJonin3", "Jonin:ShikenJonin3", alive, 10, p, true)
	state = Minimap.nextChumoku(state, "Jonin:ShikenJonin3", "Jonin:ShikenJonin3", alive, 10.8, p, true)
	expect(state.current).toBe("Toku")
	state = Minimap.nextChumoku(state, "Jonin:ShikenJonin3", "Jonin:ShikenJonin3", alive, 11.25, p, true)
	expect(state.current).toBe("Jonin:ShikenJonin3")
	-- 遠くの部隊へは今までどおり ChumokuDelay 秒
	state = Minimap.nextChumoku(state, "Toku", "Jonin:ShikenJonin3", alive, 20, p, false)
	state = Minimap.nextChumoku(state, "Toku", "Jonin:ShikenJonin3", alive, 20.5, p, false)
	expect(state.current).toBe("Jonin:ShikenJonin3")
	state = Minimap.nextChumoku(state, "Toku", "Jonin:ShikenJonin3", alive, 20.65, p, false)
	expect(state.current).toBe("Toku")
end)

test(
	"仮の仲間の位置は、文字列にして読み戻せる（読めない組は飛ばし、上限まで）",
	function()
		local text = Minimap.niseNakamaTextOf({ { x = 12.34, z = -560 }, { x = 0, z = 7.25 } })
		expect(text).toBe("12.3,-560.0;0.0,7.2")
		local points = Minimap.niseNakamaOf(text)
		expect(#points).toBe(2)
		expect(points[1].x).toBeNear(12.3)
		expect(points[1].z).toBe(-560)
		expect(points[2].z).toBeNear(7.2)
		expect(#Minimap.niseNakamaOf(nil)).toBe(0)
		expect(#Minimap.niseNakamaOf(12)).toBe(0)
		expect(#Minimap.niseNakamaOf("")).toBe(0)
		expect(#Minimap.niseNakamaOf("a,b;1,2;3")).toBe(1)
		local oi: { { x: number, z: number } } = {}
		for index = 1, Minimap.NISE_NAKAMA_MAX + 3 do
			table.insert(oi, { x = index, z = index })
		end
		expect(#Minimap.niseNakamaOf(Minimap.niseNakamaTextOf(oi))).toBe(Minimap.NISE_NAKAMA_MAX)
	end
)
