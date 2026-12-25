--!strict
local Shitome = require("./Shitome")
local Trajectory = require("./Trajectory")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- 値を調整してもテストが揺れないよう、固定の値を渡す
local PARAMS: Shitome.Params = {
	Nokezori = { Yoko = 30, Ue = 20 },
	Fukitobi = { YokoBai = 1, YokoJogen = 50, UeBai = 0.5, UeJogen = 30 },
	Uchiage = { YokoBai = 0.5, YokoKagen = 10, UeBai = 1, UeJogen = 50, Chuugaeri = 1 },
	Tome = 0.05,
	Nami = 100,
	OkureJogen = 0.2,
	Sori = { 60, 80 },
	SoriByo = 0.15,
	Hineri = 30,
	Katamuki = 20,
	KaitenJogen = 1000,
	Barake = { Hayasa = 0.2, Muki = 10 },
	Hane = { Saitei = 20, Yoko = 0.5, Ue = 0.25 },
	Suberi = { Kyori = 1.5, Byo = 0.2 },
	Ne = { Takasa = 0.6, Katamuki = 10 },
	Kemuri = { Kankaku = 0.1, Kazu = 6, Saitei = 15, Todoku = 100 },
	Seiatsu = { Reaction = "Knockback", Tsuyosa = 40 },
	Sho = { Yoko = { 25, 40 }, Ue = { 28, 35 }, Tome = 0.12 },
}
local EAST = vector.create(1, 0, 0)

local function mannaka(): number
	return 0.5
end

test("のけぞりで倒しても飛び、吹き飛びは強さで伸びて上限で止まる", function()
	local nokezori = Shitome.shosokuOf("Flinch", EAST, 5, PARAMS)
	expect(nokezori.x).toBe(30)
	expect(nokezori.y).toBe(20)
	expect(Shitome.shosokuOf("Knockback", EAST, 45, PARAMS).x).toBe(45)
	expect(Shitome.shosokuOf("Knockback", EAST, 90, PARAMS).x).toBe(50)
	expect(Shitome.shosokuOf("Knockback", EAST, 90, PARAMS).y).toBe(30)
end)

test(
	"打ち上げで倒した体は、弱い打ち上げでも、のけぞりで倒した体より低くならない",
	function()
		expect(Shitome.shosokuOf("Launch", EAST, 5, PARAMS).y).toBe(20)
		expect(Shitome.shosokuOf("Launch", EAST, 5, PARAMS).x).toBe(10)
		expect(Shitome.shosokuOf("Launch", EAST, 45, PARAMS).y).toBe(45)
	end
)

test("将は、弱い当たりでも強い当たりでも、将の幅の中で飛ぶ", function()
	local yowai = Shitome.shosokuOf("Launch", EAST, 5, PARAMS, true)
	expect(yowai.x).toBe(25)
	expect(yowai.y).toBe(28)
	expect(Shitome.shosokuOf("Flinch", EAST, 5, PARAMS, true).x).toBe(25)
	expect(Shitome.shosokuOf("Knockback", EAST, 27, PARAMS, true).x).toBe(27)
	expect(Shitome.shosokuOf("Knockback", EAST, 90, PARAMS, true).x).toBe(40)
	expect(Shitome.okureOf(0, false, PARAMS, true)).toBeNear(0.12)
end)

test("攻撃元に近い体から順に飛び、空中の体は止めない", function()
	expect(Shitome.okureOf(0, false, PARAMS)).toBeNear(0.05)
	expect(Shitome.okureOf(5, false, PARAMS)).toBeNear(0.1)
	expect(Shitome.okureOf(100, false, PARAMS)).toBeNear(0.2)
	expect(Shitome.okureOf(5, true, PARAMS)).toBe(0)
end)

test(
	"宙返りは着地の見込みの時刻にちょうど 1 回転し、着く姿は反りだけになる",
	function()
		local tobi = Shitome.kimeru("Launch", EAST, 45, 0, false, 2.5, mannaka, PARAMS)
		expect(tobi.kaiten).toBe(360)
		local sori = Shitome.katachiOf(tobi, tobi.taiku, PARAMS)
		expect(math.abs(sori - 360 - tobi.sori) < 1).toBe(true)
		local owari = Trajectory.positionAt(Trajectory.new(vector.create(0, 2.5, 0), tobi.shosoku), tobi.taiku)
		expect(math.abs(owari.y - Shitome.ashiOf(2.5, 0.6, tobi.sori)) < 0.01).toBe(true)
		expect((Shitome.katachiOf(tobi, 0, PARAMS))).toBe(0)
	end
)

test("着地した所の合図を、負の座標も含めて読み戻せる", function()
	local list =
		Shitome.kemuriYomu(Shitome.kemuriKaku(3, { vector.create(-12.34, 5, 600.06), vector.create(0, -1, 2) }))
	expect(#list).toBe(2)
	expect(math.abs(list[1].x + 12.3) < 0.01).toBe(true)
	expect(math.abs(list[2].y + 1) < 0.01).toBe(true)
	expect(#Shitome.kemuriYomu(nil)).toBe(0)
end)

test("速く落ちた体だけ、1 回だけ跳ねる", function()
	local hane = Shitome.haneOf(vector.create(40, -30, 0), 0, PARAMS) :: vector
	expect(hane.x).toBe(20)
	expect(hane.y).toBe(7.5)
	expect(Shitome.haneOf(vector.create(40, -10, 0), 0, PARAMS)).toBe(nil)
	expect(Shitome.haneOf(vector.create(40, -30, 0), 1, PARAMS)).toBe(nil)
end)
