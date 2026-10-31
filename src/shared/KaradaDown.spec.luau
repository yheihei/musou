--!strict
local Config = require("./Config")
local KaradaDown = require("./KaradaDown")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

test("生きたままのダウンと起き上がりの間だけ直す", function()
	expect(KaradaDown.taishoka("Down", 303)).toBe(true)
	expect(KaradaDown.taishoka("GetUp", 303)).toBe(true)
end)

test(
	"倒れた体は行動を問わず直す（#139 の PM判断 2026-10-31 13:45。倒れて止まった寝姿で胴と脚が地面に隠れた）",
	function()
		for _, action in { "Down", "GetUp", "Attack", "Flinch" } do
			expect(KaradaDown.taishoka(action, 0)).toBe(true)
		end
		expect(KaradaDown.taishoka(nil, 0)).toBe(true)
		expect(KaradaDown.taishoka(nil, -5)).toBe(true)
	end
)

test(
	"倒れた体の Weld の持ち上げは、HumanoidRootPart が下りた分だけで、HipHeight を超えない",
	function()
		-- 倒れた瞬間は持ち上げない（体が浮かない）
		expect(KaradaDown.shiboMochiageOf(3, 3, 2)).toBe(0)
		-- 落ちている途中は下りた分だけ（char1 は立っていた高さのまま）
		expect(KaradaDown.shiboMochiageOf(3, 2.2, 2)).toBeNear(0.8, 1e-9)
		-- 地面に着けば HipHeight（前の一度に足す量と同じ）
		expect(KaradaDown.shiboMochiageOf(3, 1, 2)).toBe(2)
		-- 段から落ちても HipHeight まで、跳ね上がっても下げない
		expect(KaradaDown.shiboMochiageOf(3, -6, 2)).toBe(2)
		expect(KaradaDown.shiboMochiageOf(3, 3.4, 2)).toBe(0)
		expect(KaradaDown.shiboMochiageOf(3, 1, -1)).toBe(0)
	end
)

test("ほかの行動・行動の無いときは直さない", function()
	expect(KaradaDown.taishoka(nil, 303)).toBe(false)
	for _, action in { "Attack", "ChargeKogeki", "Flinch", "GuardHit", "KinkyuKaihi", "JumpAttack", "Ougi" } do
		expect(KaradaDown.taishoka(action, 303)).toBe(false)
	end
end)

test("立っていれば度合いは 0、寝ていれば 1、その間はまっすぐ変わる", function()
	local def = Config.Appearance
	expect(KaradaDown.omomiOf(1)).toBe(0)
	expect(KaradaDown.omomiOf(def.BoneDownOkiru)).toBe(0)
	expect(KaradaDown.omomiOf(def.BoneDownNeru)).toBe(1)
	expect(KaradaDown.omomiOf(0)).toBe(1)
	expect(KaradaDown.omomiOf(-0.3)).toBe(1)
	local naka = (def.BoneDownNeru + def.BoneDownOkiru) / 2
	expect(math.abs(KaradaDown.omomiOf(naka) - 0.5) < 1e-9).toBe(true)
end)

test("持ち上げと起こす角度は度合いに比例し、満ちたら Config の値", function()
	local def = Config.Appearance
	local mochiage, okoshi = KaradaDown.hoseiOf(1)
	expect(mochiage).toBe(def.BoneDownMochiage)
	expect(okoshi).toBe(def.BoneDownOkoshi)
	mochiage, okoshi = KaradaDown.hoseiOf(0)
	expect(mochiage).toBe(0)
	expect(okoshi).toBe(0)
	mochiage, okoshi = KaradaDown.hoseiOf(0.5)
	expect(math.abs(mochiage - def.BoneDownMochiage / 2) < 1e-9).toBe(true)
	expect(math.abs(okoshi - def.BoneDownOkoshi / 2) < 1e-9).toBe(true)
	mochiage, okoshi = KaradaDown.hoseiOf(2)
	expect(mochiage).toBe(def.BoneDownMochiage)
	expect(okoshi).toBe(def.BoneDownOkoshi)
end)

test("値は持ち上げるだけで沈めず、寝る側の境が起きる側の境より小さい", function()
	local def = Config.Appearance
	expect(def.BoneDownMochiage >= 0).toBe(true)
	expect(def.BoneDownOkoshi >= 0 and def.BoneDownOkoshi < 90).toBe(true)
	expect(def.BoneDownNeru < def.BoneDownOkiru).toBe(true)
end)

test("かける度合いは BoneDownYure 秒で 0 から 1 まで寄せ、行き過ぎない", function()
	local yure = Config.Appearance.BoneDownYure
	expect(math.abs(KaradaDown.yoseOf(0, 1, yure / 2) - 0.5) < 1e-9).toBe(true)
	expect(KaradaDown.yoseOf(0, 1, yure)).toBe(1)
	expect(KaradaDown.yoseOf(0, 1, yure * 3)).toBe(1)
	expect(math.abs(KaradaDown.yoseOf(1, 0, yure / 4) - 0.75) < 1e-9).toBe(true)
	expect(KaradaDown.yoseOf(0.3, 0.32, yure)).toBe(0.32)
	expect(KaradaDown.yoseOf(0.4, 0.4, 0)).toBe(0.4)
	expect(KaradaDown.yoseOf(0.4, 1, -1)).toBe(0.4)
end)
