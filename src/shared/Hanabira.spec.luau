--!strict
local Config = require("./Config")
local Hanabira = require("./Hanabira")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local DEF = Config.Kata.Hanafubuki.Hanabira

-- 決まった並びの 0〜1 の数（線形合同法）
local function randOf(seed: number): () -> number
	local state = seed
	return function(): number
		state = (state * 1103515245 + 12345) % 2147483648
		return state / 2147483648
	end
end

test(
	"花びらは扇形の開きの中の向きへ出て、判定の端の内側の決まった幅に届く（#208）",
	function()
		local rand = randOf(7)
		for _ = 1, 200 do
			local tane = Hanabira.tane(rand, 50, 16, 3, DEF)
			expect(math.abs(tane.kaku) <= math.rad(50) + 1e-6).toBe(true)
			expect(tane.todoku >= 16 * DEF.Uchi - 1e-6).toBe(true)
			expect(tane.todoku <= 16 + 1e-6).toBe(true)
			expect(tane.okure >= 0 and tane.okure < DEF.Dasu).toBe(true)
			expect(tane.jumyo > 0 and tane.jumyo <= DEF.Jumyo).toBe(true)
		end
	end
)

test("輪は全周へ出る", function()
	local rand = randOf(3)
	local ushiro = 0
	for _ = 1, 200 do
		local tane = Hanabira.tane(rand, 180, 20, 3, DEF)
		if math.abs(tane.kaku) > math.rad(90) then
			ushiro += 1
		end
	end
	expect(ushiro > 60).toBe(true)
end)

test(
	"出る前と消えた後は nil、出ている間は原点から端へ進み、足もとより下へ落ちない",
	function()
		local rand = randOf(11)
		for _ = 1, 100 do
			local tane = Hanabira.tane(rand, 50, 16, 3, DEF)
			expect(Hanabira.jotaiOf(tane, tane.okure - 0.01, DEF)).toBe(nil)
			expect(Hanabira.jotaiOf(tane, tane.okure + tane.jumyo + 0.01, DEF)).toBe(nil)
			local hajime = Hanabira.jotaiOf(tane, tane.okure, DEF) :: Hanabira.Jotai
			expect(math.sqrt(hajime.migi ^ 2 + hajime.mae ^ 2)).toBeNear(0, 1e-6)
			expect(hajime.toumei).toBe(0)
			local mae = 0
			for step = 1, 20 do
				local jotai = Hanabira.jotaiOf(tane, tane.okure + tane.jumyo * step / 20 - 1e-4, DEF) :: Hanabira.Jotai
				local kyori = math.sqrt(jotai.migi ^ 2 + jotai.mae ^ 2)
				-- 横揺れの分だけ端を越えてよい
				expect(kyori <= tane.todoku + DEF.Yure + 1e-6).toBe(true)
				expect(jotai.ue >= 0).toBe(true)
				expect(jotai.toumei >= 0 and jotai.toumei <= 1).toBe(true)
				mae = kyori
			end
			-- 終わりには届く先の近く（横揺れの幅まで）
			expect(math.abs(mae - tane.todoku) <= DEF.Yure + 0.1).toBe(true)
			local owari = Hanabira.jotaiOf(tane, tane.okure + tane.jumyo - 1e-4, DEF) :: Hanabira.Jotai
			expect(owari.toumei > 0.99).toBe(true)
			-- 終わりは出した高さより低い（落ちる）
			expect(owari.ue < tane.takasa).toBe(true)
		end
	end
)

test("始めは速く、端へ近づくほど遅い", function()
	local tane = Hanabira.tane(randOf(5), 0, 16, 3, DEF)
	local a = Hanabira.jotaiOf(tane, tane.okure + tane.jumyo * 0.25, DEF) :: Hanabira.Jotai
	local b = Hanabira.jotaiOf(tane, tane.okure + tane.jumyo * 0.5, DEF) :: Hanabira.Jotai
	local c = Hanabira.jotaiOf(tane, tane.okure + tane.jumyo * 0.75, DEF) :: Hanabira.Jotai
	local function kyori(j: Hanabira.Jotai): number
		return math.sqrt(j.migi ^ 2 + j.mae ^ 2)
	end
	expect(kyori(a) > tane.todoku * 0.4).toBe(true)
	expect(kyori(b) - kyori(a) > kyori(c) - kyori(b)).toBe(true)
end)

test("枚数は端末の倍率で減らし、1 枚は出す。値は Config で下げられる", function()
	local hana = Config.Kata.Hanafubuki
	expect(Hanabira.kazuOf(hana.Hanabira.Kazu, 1)).toBe(hana.Hanabira.Kazu)
	expect(Hanabira.kazuOf(hana.Hanabira.Kazu, hana.Hanabira.TouchBai) < hana.Hanabira.Kazu).toBe(true)
	expect(Hanabira.kazuOf(1, 0.1)).toBe(1)
	expect(Hanabira.owariOf(DEF)).toBeNear(DEF.Dasu + DEF.Jumyo, 1e-9)
	-- 派手にする（本人 2026-11-29）: 花びらは前の粒（扇形 40・輪 80・0.8 秒）より多く、長く舞う
	expect(hana.Hanabira.Kazu > 40).toBe(true)
	expect(hana.Hanabira.WaKazu > 80).toBe(true)
	expect(hana.Hanabira.Jumyo > 0.8).toBe(true)
	expect(hana.Hanabira.TouchBai > 0 and hana.Hanabira.TouchBai <= 1).toBe(true)
end)
