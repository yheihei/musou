--!strict
local Config = require("./Config")
local IkikiTobi = require("./IkikiTobi")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- Config.luau の値を調整しても変わらないよう、決まりのテストでは決まった値を使う
local PARAMS: IkikiTobi.Params = {
	TomariByo = 2,
	TomariKyori = 2,
	KireByo = 1,
	ChikaKyori = 12,
	YokoKyori = 20,
	ChakuchiKyori = 12,
	Fuchi = 4,
	Takasa = 8,
	Yoyu = 4,
	Byo = 1,
	SagasuUe = 16,
	SagasuShita = 40,
}

-- 伊賀4 の本山の木戸に似せた門（ワールドの座標。口の幅 40、扉の上は床 100 から Mon 節の Takasa）
local function kido(): IkikiTobi.Mon
	return {
		id = "HonzanKido",
		x = 0,
		z = -220,
		haba = 40,
		kyotenA = "SakuNaka",
		kyotenB = "Yagura",
		tojiTomeru = { "Mikatagun" },
		ue = 100 + Config.Mon.Takasa,
	}
end

local function tekigun(id: string): boolean
	return id == "SakuNaka" or id == "Yagura"
end

test("Config の値（仮）: 1.5 秒止まったら、門の線から 12 先へ 1 秒で跳ぶ", function()
	expect(Config.IkikiTobi).toEqual({
		TomariByo = 1.5,
		TomariKyori = 2,
		KireByo = 0.75,
		ChikaKyori = 12,
		YokoKyori = 20,
		ChakuchiKyori = 12,
		Fuchi = 4,
		Takasa = 8,
		Yoyu = 4,
		Byo = 1,
		SagasuUe = 16,
		SagasuShita = 40,
	})
end)

test(
	"止まり: 歩こうとしながら TomariByo 秒動かなければ止まっている。動いたら数え直す",
	function()
		local tomari = IkikiTobi.newTomari(0, 0, 0)
		expect(IkikiTobi.tomaru(tomari, 0, 0, 0, PARAMS)).toBe(false)
		expect(IkikiTobi.tomaru(tomari, 1, 0, 1, PARAMS)).toBe(false)
		expect(IkikiTobi.tomaru(tomari, 1, 1, 2, PARAMS)).toBe(true)
		-- 動いたら（TomariKyori より先）その時から数え直す
		expect(IkikiTobi.tomaru(tomari, 5, 1, 3, PARAMS)).toBe(false)
		expect(IkikiTobi.tomaru(tomari, 5, 1, 4, PARAMS)).toBe(false)
		expect(IkikiTobi.tomaru(tomari, 5, 1, 5, PARAMS)).toBe(true)
	end
)

test(
	"止まり: 歩こうとしている知らせが KireByo 秒より空いたら（型・反応の間）数え直す",
	function()
		local tomari = IkikiTobi.newTomari(0, 0, 0)
		expect(IkikiTobi.tomaru(tomari, 0, 0, 0, PARAMS)).toBe(false)
		expect(IkikiTobi.tomaru(tomari, 0, 0, 1, PARAMS)).toBe(false)
		-- 1 秒から 3 秒まで知らせが無い（型の最中）→ 3 秒から数え直す
		expect(IkikiTobi.tomaru(tomari, 0, 0, 3, PARAMS)).toBe(false)
		expect(IkikiTobi.tomaru(tomari, 0, 0, 4, PARAMS)).toBe(false)
		expect(IkikiTobi.tomaru(tomari, 0, 0, 5, PARAMS)).toBe(true)
		-- 跳んだ後は数え直す
		IkikiTobi.naosu(tomari, 0, -232, 6)
		expect(IkikiTobi.tomaru(tomari, 0, -232, 6, PARAMS)).toBe(false)
	end
)

test(
	"越える門: 柵から櫓へ（北へ）。扉の前で止まり、戻る位置が門の向こうなら、門の線の 12 北の口の中へ",
	function()
		local mon, x, z = IkikiTobi.koeruOf(
			{ x = -1, z = -216 },
			{ x = 0, z = -300 },
			{ x = 0, z = -300 },
			{ kido() },
			"Tekigun",
			tekigun,
			PARAMS
		)
		expect(mon and mon.id).toBe("HonzanKido")
		expect(x).toBe(-1)
		expect(z).toBe(-232)
	end
)

test("越える門: 櫓から柵へ（南へ）も同じ口で、門の線の 12 南へ", function()
	local mon, x, z = IkikiTobi.koeruOf(
		{ x = 3, z = -224 },
		{ x = 0, z = -100 },
		{ x = 0, z = -100 },
		{ kido() },
		"Tekigun",
		tekigun,
		PARAMS
	)
	expect(mon and mon.id).toBe("HonzanKido")
	expect(x).toBe(3)
	expect(z).toBe(-208)
end)

test(
	"越える門: 口の横の壁に当たっていても、着地は口の端から Fuchi の内へ寄せる",
	function()
		local mon, x, z = IkikiTobi.koeruOf(
			{ x = 30, z = -216 },
			{ x = 0, z = -300 },
			{ x = 0, z = -300 },
			{ kido() },
			"Tekigun",
			tekigun,
			PARAMS
		)
		expect(mon and mon.id).toBe("HonzanKido")
		expect(x).toBe(16)
		expect(z).toBe(-232)
		local nishi = IkikiTobi.koeruOf(
			{ x = -38, z = -216 },
			{ x = 0, z = -300 },
			{ x = 0, z = -300 },
			{ kido() },
			"Tekigun",
			tekigun,
			PARAMS
		)
		expect(nishi and nishi.id).toBe("HonzanKido")
		-- 口の端（20）から YokoKyori（20）より外は門の前でない
		expect(
			(
				IkikiTobi.koeruOf(
					{ x = 41, z = -216 },
					{ x = 0, z = -300 },
					{ x = 0, z = -300 },
					{ kido() },
					"Tekigun",
					tekigun,
					PARAMS
				)
			)
		).toBe(nil)
	end
)

test("越えない: 戻る位置がこちら側・門から遠い・扉の厚みの中", function()
	local tojita = { kido() }
	-- 戻る位置が同じ側（部隊は柵にいる）
	expect(
		(
			IkikiTobi.koeruOf(
				{ x = 0, z = -216 },
				{ x = 0, z = -100 },
				{ x = 0, z = -100 },
				tojita,
				"Tekigun",
				tekigun,
				PARAMS
			)
		)
	).toBe(nil)
	-- 門の線から ChikaKyori より遠い
	expect(
		(
			IkikiTobi.koeruOf(
				{ x = 0, z = -200 },
				{ x = 0, z = -300 },
				{ x = 0, z = -300 },
				tojita,
				"Tekigun",
				tekigun,
				PARAMS
			)
		)
	).toBe(nil)
	-- 戻る位置が扉の厚みの中（向こう側とは言えない）
	expect(
		(
			IkikiTobi.koeruOf(
				{ x = 0, z = -216 },
				{ x = 0, z = -221 },
				{ x = 0, z = -221 },
				tojita,
				"Tekigun",
				tekigun,
				PARAMS
			)
		)
	).toBe(nil)
end)

test("越えない: 狙う相手へ寄る先がこちら側（戻る位置の側から跳び戻らない）", function()
	local tojita = { kido() }
	-- 櫓の側（北）で止まった個体が、戻る位置は櫓のまま、木戸の南の相手へ寄ろうとしている
	expect(
		(
			IkikiTobi.koeruOf(
				{ x = 0, z = -224 },
				{ x = 0, z = -300 },
				{ x = 0, z = -150 },
				tojita,
				"Tekigun",
				tekigun,
				PARAMS
			)
		)
	).toBe(nil)
	-- 柵の側（南）で止まり、寄る先（追う範囲の縁）も戻る位置も北なら越える
	local mon = IkikiTobi.koeruOf(
		{ x = 0, z = -216 },
		{ x = 0, z = -300 },
		{ x = 0, z = -262 },
		tojita,
		"Tekigun",
		tekigun,
		PARAMS
	)
	expect(mon and mon.id).toBe("HonzanKido")
end)

test(
	"越えない: 自軍の門でない（片側が相手の拠点・閉じている間に止める軍に入っている）",
	function()
		local tojita = { kido() }
		local sakuDake = function(id: string): boolean
			return id == "SakuNaka"
		end
		expect(
			(
				IkikiTobi.koeruOf(
					{ x = 0, z = -216 },
					{ x = 0, z = -300 },
					{ x = 0, z = -300 },
					tojita,
					"Tekigun",
					sakuDake,
					PARAMS
				)
			)
		).toBe(nil)
		-- 味方軍は閉じた木戸を通れないまま（両側を味方軍の拠点にしても、止める軍に入っている）
		local zenbu = function(_id: string): boolean
			return true
		end
		expect(
			(
				IkikiTobi.koeruOf(
					{ x = 0, z = -216 },
					{ x = 0, z = -300 },
					{ x = 0, z = -300 },
					tojita,
					"Mikatagun",
					zenbu,
					PARAMS
				)
			)
		).toBe(nil)
	end
)

test("越える門: 同じ線に門が並べば近い口", function()
	local higashi = kido()
	higashi.id = "Higashi"
	higashi.x = 60
	local mon = IkikiTobi.koeruOf(
		{ x = 45, z = -216 },
		{ x = 0, z = -300 },
		{ x = 0, z = -300 },
		{ kido(), higashi },
		"Tekigun",
		tekigun,
		PARAMS
	)
	expect(mon and mon.id).toBe("Higashi")
end)

test("軌道: 始まりと着地を通り、門の線を越える時に足が扉の上から Yoyu より上", function()
	local mon = kido()
	local ashi = 3
	local hajime = { x = -1, y = 100 + ashi, z = -216 }
	local chakuchi = { x = -1, y = 104 + ashi, z = -232 }
	local kd = IkikiTobi.kidoOf(hajime, chakuchi, ashi, mon, PARAMS)
	local x0, y0, z0 = IkikiTobi.ichiOf(kd, 0)
	expect(x0).toBe(-1)
	expect(y0).toBe(hajime.y)
	expect(z0).toBe(-216)
	local x1, y1, z1 = IkikiTobi.ichiOf(kd, PARAMS.Byo)
	expect(x1).toBe(-1)
	expect(y1).toBe(chakuchi.y)
	expect(z1).toBe(-232)
	-- 門の線（z -220）を越えるのは 4 / 16 の所
	local _, y, z = IkikiTobi.ichiOf(kd, PARAMS.Byo / 4)
	expect(z).toBe(-220)
	expect(y - ashi >= mon.ue + PARAMS.Yoyu - 1e-6).toBe(true)
	-- 過ぎた時刻は着地点のまま
	local _, yAto = IkikiTobi.ichiOf(kd, PARAMS.Byo * 2)
	expect(yAto).toBe(chakuchi.y)
end)

test("軌道: 低い所を跳ぶ時も、頂は両端の直線から Takasa より低くしない", function()
	local mon = kido()
	mon.ue = 0
	local kd = IkikiTobi.kidoOf({ x = 0, y = 3, z = -216 }, { x = 0, y = 3, z = -232 }, 3, mon, PARAMS)
	expect(kd.takasa).toBe(PARAMS.Takasa)
	local _, y = IkikiTobi.ichiOf(kd, PARAMS.Byo / 2)
	expect(y).toBe(3 + PARAMS.Takasa)
end)
