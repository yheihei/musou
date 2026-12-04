--!strict
local Config = require("./Config")
local Oshimodoshi = require("./Oshimodoshi")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local v = vector.create

local function near(a: vector, b: vector)
	expect(a.x).toBeNear(b.x)
	expect(a.y).toBeNear(b.y)
	expect(a.z).toBeNear(b.z)
end

test(
	"地上でのけぞりの攻撃を受けたら押し戻し、のけぞりの最中に受け直しても押し戻す",
	function()
		expect(Oshimodoshi.kimeru("Flinch", nil, true, false)).toBe("Oshi")
		expect(Oshimodoshi.kimeru("Flinch", "Flinch", true, false)).toBe("Oshi")
	end
)

test(
	"吹き飛び・打ち上げ・反応の無い攻撃は押し戻さない（軌道は Trajectory のまま）",
	function()
		expect(Oshimodoshi.kimeru("Knockback", nil, true, false)).toBe(nil)
		expect(Oshimodoshi.kimeru("Launch", nil, true, false)).toBe(nil)
		expect(Oshimodoshi.kimeru("None", nil, true, false)).toBe(nil)
	end
)

test("飛んでいる・倒れている・起き上がる間と、倒れた体は押し戻さない", function()
	expect(Oshimodoshi.kimeru("Flinch", "Air", true, false)).toBe(nil)
	expect(Oshimodoshi.kimeru("Flinch", "Down", true, false)).toBe(nil)
	expect(Oshimodoshi.kimeru("Flinch", "GetUp", true, false)).toBe(nil)
	expect(Oshimodoshi.kimeru("Flinch", nil, false, false)).toBe(nil)
end)

test(
	"のけぞらない状態（鬼神化）は地上の通常の当たりで踏ん張り、ほかは押し戻しと同じく何もしない",
	function()
		expect(Oshimodoshi.kimeru("Flinch", nil, true, true)).toBe("Funbari")
		expect(Oshimodoshi.kimeru("Knockback", nil, true, true)).toBe(nil)
		expect(Oshimodoshi.kimeru("Flinch", "Down", true, true)).toBe(nil)
		expect(Oshimodoshi.kimeru("Flinch", nil, false, true)).toBe(nil)
	end
)

test("押し戻す向きは攻撃元から離れる水平の向きで、高さの差は使わない", function()
	near(Oshimodoshi.direction(v(0, 0, 0), v(3, 5, 4), v(0, 0, 1)), v(0.6, 0, 0.8))
	near(Oshimodoshi.direction(v(10, 2, 0), v(4, 0, 0), v(0, 0, 1)), v(-1, 0, 0))
end)

test("攻撃元と重なっていたら背中の向き、それも無ければ 0", function()
	near(Oshimodoshi.direction(v(1, 0, 1), v(1, 3, 1), v(0, 0, 2)), v(0, 0, 1))
	near(Oshimodoshi.direction(v(1, 0, 1), v(1, 3, 1), v(0, 1, 0)), v(0, 0, 0))
end)

test(
	"壁が無いか遠ければそのまま押し戻し、近ければ体の半径と隙間を残して打ち切る",
	function()
		expect(Oshimodoshi.clamp(0.5, nil, 1.5)).toBe(0.5)
		expect(Oshimodoshi.clamp(0.5, 10, 1.5)).toBe(0.5)
		expect(Oshimodoshi.clamp(0.5, 1.8, 1.5)).toBeNear(1.8 - 1.5 - Oshimodoshi.GAP)
	end
)

test(
	"壁に体が付いていれば動かさず、押し戻す距離より長くも 0 より短くもしない",
	function()
		expect(Oshimodoshi.clamp(0.5, 1.5, 1.5)).toBe(0)
		expect(Oshimodoshi.clamp(0.5, 0.2, 1.5)).toBe(0)
		expect(Oshimodoshi.clamp(0, nil, 1.5)).toBe(0)
		expect(Oshimodoshi.clamp(-1, 10, 1.5)).toBe(0)
	end
)

test("押し戻しは秒数で距離に届き、初めに速く終わりに遅い", function()
	local distance, duration = 0.5, 0.12
	expect(Oshimodoshi.progress(distance, duration, 0)).toBe(0)
	expect(Oshimodoshi.progress(distance, duration, -1)).toBe(0)
	expect(Oshimodoshi.progress(distance, duration, duration)).toBeNear(distance)
	expect(Oshimodoshi.progress(distance, duration, 1)).toBeNear(distance)
	expect(Oshimodoshi.progress(distance, duration, duration / 2) > distance / 2).toBe(true)
	local before = 0
	for step = 1, 12 do
		local moved = Oshimodoshi.progress(distance, duration, duration * step / 12)
		expect(moved >= before).toBe(true)
		before = moved
	end
	expect(Oshimodoshi.progress(distance, 0, 0)).toBe(distance)
end)

test("上忍と首領（通常の将）の押し戻しは、下忍より短く 0 より長い", function()
	local params = Config.EnemyReaction
	expect(params.JoninFlinchPush < params.FlinchPush).toBe(true)
	expect(params.JoninFlinchPush > 0).toBe(true)
end)

test(
	"下忍の押し戻しは、のけぞり（動けず攻撃もしない間）の内に終わる（明けてから滑らない）",
	function()
		local params = Config.EnemyReaction
		expect(params.FlinchPushTime > 0).toBe(true)
		expect(params.FlinchPushTime <= params.Flinch).toBe(true)
	end
)

-- 判定の形の、攻撃する人から前への届く距離（スタッド）。扇・球・輪は半径
local function reachOf(shape: Config.ShapeDef): number
	local kind = shape.Kind
	if kind == "Box" then
		return shape.Range :: number
	elseif kind == "Line" then
		return shape.Length :: number
	end
	return shape.Radius :: number
end

test(
	"通常攻撃の途中段（のけぞり）で下忍を押し戻しても、次の段の前進で詰めるか、次の段の飛び道具が届く",
	function()
		local push = Config.EnemyReaction.FlinchPush
		for name, def in Config.Bukishu do
			local steps = def.Attack
			for index = 1, #steps - 1 do
				local step, nextStep = steps[index], steps[index + 1]
				local reach, flinch = 0, false
				for _, hit in step.Hits or {} do
					reach = math.max(reach, reachOf(hit.Shape))
					flinch = flinch or hit.Reaction == "Flinch"
				end
				if not flinch then
					continue
				end
				local ranged, nextReach = true, 0
				for _, hit in nextStep.Hits or {} do
					ranged = ranged and hit.Shape.Kind == "Line"
					nextReach = math.max(nextReach, reachOf(hit.Shape))
				end
				local ok = if ranged then nextReach >= reach + push else nextStep.Advance >= push
				if not ok then
					error(
						`{name} の {index} 段目の押し戻し {push} を、{index + 1} 段目で詰められない`
					)
				end
			end
		end
	end
)

test(
	"当たりの倍率が 0 以上なら攻撃元から離れる向きへ距離 × 倍率、省くと 1 倍（#141）",
	function()
		expect({ Oshimodoshi.oshiOf(0.5, nil, 10) }).toEqual({ 1, 0.5 })
		expect({ Oshimodoshi.oshiOf(0.5, 4, 10) }).toEqual({ 1, 2 })
		expect({ Oshimodoshi.oshiOf(0.5, 0, 10) }).toEqual({ 1, 0 })
		expect({ Oshimodoshi.oshiOf(-1, 2, 10) }).toEqual({ 1, 0 })
	end
)

test(
	"当たりの倍率が負なら攻撃元（円の中心）へ寄る向きへ引き寄せ、中心の手前で打ち切る（#251）",
	function()
		local nokosu = Oshimodoshi.HIKIYOSE_NOKOSU
		-- 16 離れた相手を 0.5 × 16 = 8 寄せる
		expect({ Oshimodoshi.oshiOf(0.5, -16, 16) }).toEqual({ -1, 8 })
		-- 将の体（0.25）は 4
		expect({ Oshimodoshi.oshiOf(0.25, -16, 16) }).toEqual({ -1, 4 })
		-- 近い相手は、中心の手前（HIKIYOSE_NOKOSU）までしか寄せない。通り過ぎない
		expect({ Oshimodoshi.oshiOf(0.5, -16, nokosu + 3) }).toEqual({ -1, 3 })
		-- もう手前にいれば動かさない
		expect({ Oshimodoshi.oshiOf(0.5, -16, nokosu) }).toEqual({ -1, 0 })
		expect({ Oshimodoshi.oshiOf(0.5, -16, 1) }).toEqual({ -1, 0 })
		-- 寄った後の位置は、元の位置より中心に近い（相手が中心へ寄る）
		local aida = 16
		local fugo, kyori = Oshimodoshi.oshiOf(0.5, -16, aida)
		local away = Oshimodoshi.direction(vector.create(0, 0, 0), vector.create(0, 0, aida), vector.create(0, 0, 1))
		local ato = vector.create(0, 0, aida) + away * (fugo * kyori)
		expect(vector.magnitude(ato)).toBeNear(8)
		expect(vector.magnitude(ato) < aida).toBe(true)
	end
)
