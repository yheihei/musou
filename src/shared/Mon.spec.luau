--!strict
local Config = require("./Config")
local Mon = require("./Mon")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local ATSUSA = Config.Mon.Atsusa
local KUKAKU = { kukakuSizeX = 600, kukakuSizeZ = 1000 }
-- 南北に抜ける門（今までの形）と、東西に抜ける門。kabeHani は区画の端より狭い
local FUTSU: Mon.Ichi = { id = "F", x = 10, z = 20, haba = 40, kyotenA = "A", kyotenB = "B" }
local TATE: Mon.Ichi = { id = "T", x = 100, z = 50, haba = 40, kyotenA = "A", kyotenB = "B", tate = true }
local HANI: Mon.Ichi = {
	id = "H",
	x = 100,
	z = 50,
	haba = 40,
	kyotenA = "A",
	kyotenB = "B",
	tate = true,
	kabeHani = { hajime = 0, owari = 90 },
}

test(
	"壁と扉: ふつうの門は東西に、tate の門は南北に、区画の端から端まで延びる",
	function()
		expect(Mon.kabeOf(FUTSU, KUKAKU)).toEqual({
			{ x = -155, z = 20, sizeX = 290, sizeZ = ATSUSA },
			{ x = 165, z = 20, sizeX = 270, sizeZ = ATSUSA },
		})
		expect(Mon.kabeOf(TATE, KUKAKU)).toEqual({
			{ x = 100, z = -235, sizeX = ATSUSA, sizeZ = 530 },
			{ x = 100, z = 285, sizeX = ATSUSA, sizeZ = 430 },
		})
		expect(Mon.tobiraOf(TATE)).toEqual({ x = 100, z = 50, sizeX = ATSUSA, sizeZ = 40 })
	end
)

test("kabeHani: 壁は範囲の端まで。口が端に届く側の壁は無い", function()
	expect(Mon.kabeOf(HANI, KUKAKU)).toEqual({
		{ x = 100, z = 15, sizeX = ATSUSA, sizeZ = 30 },
		{ x = 100, z = 80, sizeX = ATSUSA, sizeZ = 20 },
	})
	local kuchiMade = table.clone(HANI)
	kuchiMade.kabeHani = { hajime = 30, owari = 90 }
	expect(#Mon.kabeOf(kuchiMade, KUKAKU)).toBe(1)
	expect({ Mon.hashiKa(HANI, KUKAKU) }).toEqual({ false, false })
end)

test("隣との分け方: 同じ線・同じ向きの門とだけ、口と口の真ん中で壁を分ける", function()
	local tonari = table.clone(TATE)
	tonari.id, tonari.z = "T2", 150
	local narabi = { TATE, tonari, FUTSU }
	expect({ Mon.hashiOf(TATE, KUKAKU, narabi) }).toEqual({ -500, 100 })
	expect({ Mon.hashiOf(tonari, KUKAKU, narabi) }).toEqual({ 100, 500 })
	expect({ Mon.hashiOf(FUTSU, KUKAKU, narabi) }).toEqual({ -300, 300 })
end)

test("向き: kyotenA のある側。無ければ kyotenB の反対の側", function()
	expect(Mon.mukiOf(TATE, { A = { x = 40, z = 300 }, B = { x = 160, z = 50 } })).toBe(-1)
	expect(Mon.mukiOf(TATE, { A = { x = 160, z = -300 } })).toBe(1)
	expect(Mon.mukiOf(TATE, { B = { x = 160, z = 50 } })).toBe(-1)
end)

test("側: 門の線から B の側へ、扉の厚みの半分と余裕より先にいる人だけが B", function()
	local sakai = ATSUSA / 2 + Config.Mon.GawaYoyu
	-- kyotenA が西（muki -1）なので、B は東
	expect(Mon.gawaOf(TATE, -1, 100 + sakai, 50)).toBe("B")
	expect(Mon.gawaOf(TATE, -1, 100 + sakai - 0.1, 400)).toBe("A")
	expect(Mon.gawaOf(TATE, 1, 100 - sakai, 50)).toBe("B")
	-- 外に残った人: kabeHani のある門は、壁の範囲の前にいる人だけを移す
	expect(Mon.nokoruKa(HANI, -1, 60, 80)).toBe(true)
	expect(Mon.nokoruKa(HANI, -1, 60, 91)).toBe(false)
	expect(Mon.nokoruKa(HANI, -1, 140, 80)).toBe(false)
	expect(Mon.nokoruKa(TATE, -1, 60, 91)).toBe(true)
end)

test(
	"移す先: B の側の口のすぐ内側。順番ごとに壁に沿ってずらし、口の端で止める",
	function()
		local kyori, kankaku = Config.Mon.UtsusuKyori, Config.Mon.UtsusuKankaku
		expect({ Mon.utsusuSakiOf(TATE, -1, 1) }).toEqual({ 100 + kyori, 50 })
		expect({ Mon.utsusuSakiOf(TATE, -1, 2) }).toEqual({ 100 + kyori, 50 + kankaku })
		expect({ Mon.utsusuSakiOf(TATE, 1, 99) }).toEqual({ 100 - kyori, 50 - (20 - Config.Mon.UtsusuFuchi) })
	end
)

test(
	"隔て: 2 点の間の線が、壁の範囲の中で門の線を横切る時だけ。線の上は隔てない",
	function()
		expect(Mon.hedateru(TATE, 60, 400, 140, 400)).toBe(true)
		expect(Mon.hedateru(TATE, 60, 0, 60, 100)).toBe(false)
		expect(Mon.hedateru(TATE, 100, 0, 140, 0)).toBe(false)
		expect(Mon.hedateru(HANI, 60, 0, 140, 100)).toBe(true)
		expect(Mon.hedateru(HANI, 60, 400, 140, 400)).toBe(false)
		-- ワールドへ替えた線でも同じ
		local sekai = Mon.sekaiOf(HANI, 1000, -2000)
		expect(Mon.hedateru(sekai, 1060, -2000, 1140, -1900)).toBe(true)
		expect(Mon.hedateru(sekai, 1060, -1600, 1140, -1600)).toBe(false)
	end
)

test(
	"門の手前: 今いる側の、口の前。負なら反対の側。道筋は壁の線の手前で切る",
	function()
		expect({ Mon.temaeOf(TATE, 60, 300, 12) }).toEqual({ 88, 50 })
		expect({ Mon.temaeOf(TATE, 60, 300, -12) }).toEqual({ 112, 50 })
		expect({ Mon.temaeOf(FUTSU, 60, 300, 12) }).toEqual({ 10, 32 })
		local michi = { { x = 60, z = 300 }, { x = 10, z = 60 }, { x = 10, z = -68 } }
		expect(Mon.michiTemae({ TATE, FUTSU }, michi, 8)).toEqual({ michi[1], michi[2], { x = 10, z = 28 } })
		expect(Mon.michiTemae({ FUTSU }, michi, 60)).toEqual({ michi[1], michi[2] })
		expect(Mon.michiTemae({ HANI }, michi, 12)).toEqual(michi)
	end
)

test(
	"門扉: 開くと B の側へ回り、口の端の内側に収まる（向きと muki のどちらでも）",
	function()
		for _, mon in { FUTSU, TATE } do
			for _, muki in { 1, -1 } do
				local monpi = Mon.monpiOf(mon, muki)
				for _, buhin in monpi.buhin do
					if buhin.shurui == "Ita" then
						local nishi, higashi, kita, minami = Mon.monpiKakomiOf(monpi, buhin, 1)
						local x, z = (nishi + higashi) / 2, (kita + minami) / 2
						expect(Mon.senKaraOf(mon, x, z) * muki < -ATSUSA).toBe(true)
						local sou = Mon.kyokuOf(mon, x, z) - Mon.kyokuOf(mon, mon.x, mon.z)
						expect(math.abs(sou) < mon.haba / 2 and math.abs(sou) > mon.haba / 2 - ATSUSA).toBe(true)
					end
				end
			end
		end
	end
)

test(
	"拠点を落とすと開く門の欄は構成に無い拠点と始めから味方軍の拠点を、プレイヤーだけの門はつながりのある拠点の間を受け付けない",
	function()
		local kyoten = { { id = "A", gun = "Tekigun" }, { id = "B", gun = "Mikatagun" } }
		local function mondaiKa(akuKyoten: string?): boolean
			return Mon.akuKyotenProblem({ id = "M", akuKyoten = akuKyoten }, kyoten) ~= nil
		end
		expect(mondaiKa(nil)).toBe(false)
		expect(mondaiKa("A")).toBe(false)
		expect(mondaiKa("B")).toBe(true)
		expect(mondaiKa("C")).toBe(true)
		local function dakeKazu(kyotenB: string, tsunagari: boolean, akuKyoten: string?): number
			local mon = { id = "M", kyotenA = "A", kyotenB = kyotenB, akuKyoten = akuKyoten }
			return #Mon.playerDakeProblems(mon, kyoten, function(): boolean
				return tsunagari
			end)
		end
		expect(dakeKazu("B", false)).toBe(0)
		expect(dakeKazu("B", true)).toBe(1)
		expect(dakeKazu("C", false)).toBe(1)
		expect(dakeKazu("B", false, "A")).toBe(1)
	end
)
