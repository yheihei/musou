--!strict
local Buki = require("./Buki")
local Config = require("./Config")
local HitShape = require("./HitShape")
local ShurikenMitame = require("./ShurikenMitame")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local v = vector.create

-- 原点に立って -Z を向いている
local ORIGIN: HitShape.Origin = { position = v(0, 0, 0), look = v(0, 0, -1) }

-- 手裏剣セットの3段目の判定（1枚投げる）
local NAGE = (Config.Bukishu.Shuriken.Attack[3].Hits :: { Config.HitDef })[1]
local LINE = HitShape.fromDef(NAGE.Shape, Config.Hitbox.Height) :: HitShape.Line

-- Config の中で見た目（Mitame）を持つ判定の場所を集める
local function collectMitame(value: any, path: string, found: { [string]: string })
	if type(value) ~= "table" then
		return
	end
	if type(value.Mitame) == "string" then
		found[path] = value.Mitame
	end
	for key, child in value do
		collectMitame(child, `{path}.{key}`, found)
	end
end

test(
	"見た目 Shuriken は手裏剣セットの手裏剣を投げる直線（3段目・5段目・C5・C6）にだけ付き、斬る・蹴る判定、C6 の締め、ジャンプ攻撃・奥義・刀セットには付けない",
	function()
		local found = {}
		collectMitame(Config, "Config", found)
		local expected: { [string]: string } = { ["Config.Bukishu.Shuriken.Attack.3.Hits.1"] = "Shuriken" }
		for index = 1, 3 do
			expected[`Config.Bukishu.Shuriken.Attack.5.Hits.{index}`] = "Shuriken"
		end
		for index = 1, 8 do
			expected[`Config.Bukishu.Shuriken.ChargeKogeki.5.Hits.{index}`] = "Shuriken"
		end
		for index = 1, 5 do
			expected[`Config.Bukishu.Shuriken.ChargeKogeki.6.Hits.{index}`] = "Shuriken"
		end
		expect(found).toEqual(expected)
		-- どれも直線で、太さは3段目と同じ（写して大きくした手裏剣の先端から先端とそろう）
		local set = Config.Bukishu.Shuriken
		for _, timeline in { set.Attack[3], set.Attack[5], set.ChargeKogeki[5], set.ChargeKogeki[6] } do
			for _, hit in timeline.Hits :: { Config.HitDef } do
				if hit.Mitame then
					expect(hit.Shape.Kind).toBe("Line")
					expect(hit.Shape.Width).toBe(NAGE.Shape.Width)
				end
			end
		end
		-- C6 の締めの球は今までどおり仮エフェクト
		local c6 = set.ChargeKogeki[6].Hits :: { Config.HitDef }
		expect(c6[#c6].Shape.Kind).toBe("Sphere")
		expect(c6[#c6].Mitame).toBe(nil)
	end
)

test("直線の中の敵に当たりが届く秒に、手裏剣はその敵の前への距離にいる", function()
	local hits = HitShape.query(LINE, ORIGIN, {
		{ ref = "mae", position = v(0, 0, -2) },
		{ ref = "naka", position = v(0.5, 0, -12.5) },
		{ ref = "oku", position = v(0, 0, -LINE.length) },
	})
	expect(#hits).toBe(3)
	for _, hit in hits do
		expect(ShurikenMitame.kyoriOf(LINE.length, LINE.speed, hit.delay)).toBeNear(hit.distance)
	end
end)

test("飛び終える秒は直線の端の敵に当たりが届く秒と同じで、3段目は 0.25 秒", function()
	local seconds = ShurikenMitame.jikanOf(LINE.length, LINE.speed)
	expect(seconds).toBeNear(30 / 120)
	local hits = HitShape.query(LINE, ORIGIN, { { ref = "oku", position = v(0, 0, -LINE.length) } })
	expect(hits[1].delay).toBeNear(seconds)
	expect(ShurikenMitame.jikanOf(30, 0)).toBe(0)
end)

test("投げる前は原点にいて、端に着いた後は直線の長さで止まる", function()
	expect(ShurikenMitame.kyoriOf(30, 120, -0.1)).toBe(0)
	expect(ShurikenMitame.kyoriOf(30, 120, 0)).toBe(0)
	expect(ShurikenMitame.kyoriOf(30, 120, 0.1)).toBeNear(12)
	expect(ShurikenMitame.kyoriOf(30, 120, 0.25)).toBeNear(30)
	expect(ShurikenMitame.kyoriOf(30, 120, 1)).toBe(30)
end)

test(
	"回る角度は秒に比例し、1コマ（30 fps）で4枚刃の半分の 45 度より小さく、飛ぶ間に 90 度より多く回る",
	function()
		expect(ShurikenMitame.kaitenOf(0)).toBe(0)
		expect(ShurikenMitame.kaitenOf(-1)).toBe(0)
		expect(ShurikenMitame.kaitenOf(0.5)).toBeNear(2 * ShurikenMitame.kaitenOf(0.25))
		expect(math.deg(ShurikenMitame.kaitenOf(1 / 30)) < 45).toBe(true)
		local seconds = ShurikenMitame.jikanOf(LINE.length, LINE.speed)
		expect(math.deg(ShurikenMitame.kaitenOf(seconds)) > 90).toBe(true)
	end
)

type Node = {
	Name: string?,
	ClassName: string,
	Properties: { [string]: any }?,
	Children: { Node }?,
}

local PART_CLASSES = { Part = true, WedgePart = true, MeshPart = true }

test(
	"武器の手裏剣のモデルは薄い向きが X で、写して大きくした先端から先端は3段目の判定の太さと同じ",
	function()
		expect(Buki.isBuki("Shuriken")).toBe(true)
		local model: Node = testkit.readJson("assets/weapons/Shuriken.model.json")
		-- 部品ごとの、原点からの軸ごとの一番遠い所（回した部品の寸法を軸に映して足す）
		local extent = { 0, 0, 0 }
		for _, part in model.Children or {} do
			if PART_CLASSES[part.ClassName] then
				local properties = part.Properties :: { [string]: any }
				local size = properties.Size
				local cframe = properties.CFrame.CFrame
				for axis = 1, 3 do
					local row = cframe.orientation[axis]
					local half = 0
					for index = 1, 3 do
						half += math.abs(row[index]) * size[index] / 2
					end
					extent[axis] = math.max(extent[axis], math.abs(cframe.position[axis]) + half)
				end
			end
		end
		-- 刃は Y と Z の面に並ぶ（Vfx は X を上へ向けて水平に寝かせる）
		expect(extent[1] < 0.2).toBe(true)
		expect(extent[2] * 2).toBeNear(2, 1e-3)
		expect(extent[3] * 2).toBeNear(2, 1e-3)
		expect(extent[3] * 2 * ShurikenMitame.OKISA).toBeNear(LINE.width, 1e-3)
	end
)
