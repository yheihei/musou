--!strict
-- クランの紋の表（Kamon.luau）の検査（#351）。軍 → クラン（ステージの定義）→ 紋の画像が引けること、画像の ID が空の
-- クランは紋なしになること、伊賀1 の景色の道具が前から使っていた ID のままなことを確かめる
local Characters = require("./Characters")
local Gun = require("./Gun")
local Kamon = require("./Kamon")
local Stages = require("./Stages")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- ステージ stageId の軍 gun の紋（KyotenService の見回りと同じ引き方）
local function gunNoMon(stageId: string, gun: Gun.Gun): string
	return Kamon.gazoOf(Stages.clanOf(Stages.get(stageId) :: Stages.Stage, gun))
end

test(
	"Kamon: 伊賀は手裏剣、風魔は風の巴（伊賀1 の景色の道具の MON から移した ID のまま）。甲賀は亀甲に苦無",
	function()
		expect(Kamon.gazoOf("Iga")).toBe("rbxassetid://140684420660618")
		expect(Kamon.gazoOf("Fuma")).toBe("rbxassetid://94582445217497")
		expect(Kamon.gazoOf("Koga")).toBe("rbxassetid://84262795077386")
		expect(Kamon.aru("Iga")).toBe(true)
		expect(Kamon.aru("Fuma")).toBe(true)
		expect(Kamon.aru("Koga")).toBe(true)
	end
)

test("Kamon: クランが無い・表に無い・画像の ID が空なら、紋なし（空の文字列）", function()
	expect(Kamon.gazoOf(nil)).toBe("")
	expect(Kamon.gazoOf("Nanashi")).toBe("")
	expect(Kamon.aru(nil)).toBe(false)
	expect(Kamon.aru("Nanashi")).toBe(false)
	-- 行の ID が空のクランも、表に無いクランと同じ扱い（紋なしで色だけ）
	local mae = Kamon.GAZO.Koga
	Kamon.GAZO.Koga = ""
	expect(Kamon.gazoOf("Koga")).toBe("")
	expect(Kamon.aru("Koga")).toBe(false)
	-- ID を 1 か所入れれば引ける
	Kamon.GAZO.Koga = "rbxassetid://1"
	expect(Kamon.gazoOf("Koga")).toBe("rbxassetid://1")
	expect(Kamon.aru("Koga")).toBe(true)
	Kamon.GAZO.Koga = mae
end)

test(
	"Kamon: 表の行は、クランの ID か、空か rbxassetid:// で始まる ID。面の名前と色を持つ",
	function()
		local clan: { [string]: boolean } = {}
		for _, id in Characters.clanIds do
			clan[id] = true
		end
		for id, gazo in Kamon.GAZO do
			expect(clan[id]).toBe(true)
			expect(gazo == "" or string.match(gazo, "^rbxassetid://%d+$") ~= nil).toBe(true)
		end
		-- ストーリーに出る 3 クランは行を持つ
		for _, id in { "Iga", "Fuma", "Koga" } do
			expect(Kamon.GAZO[id] ~= nil).toBe(true)
		end
		expect(Kamon.MEN).toBe("Kamon")
		expect(Kamon.IRO).toEqual({ 240, 236, 226 })
	end
)

test(
	"Kamon: 軍 → クラン（ステージの定義）→ 紋。伊賀1 は 伊賀 と 風魔、伊賀3 は 伊賀 と 甲賀",
	function()
		expect(gunNoMon("Iga1", "Mikatagun")).toBe(Kamon.GAZO.Iga)
		expect(gunNoMon("Iga1", "Tekigun")).toBe(Kamon.GAZO.Fuma)
		expect(gunNoMon("Iga3", "Mikatagun")).toBe(Kamon.GAZO.Iga)
		expect(gunNoMon("Iga3", "Tekigun")).toBe(Kamon.GAZO.Koga)
		expect(Stages.clanOf(Stages.get("Iga3") :: Stages.Stage, "Tekigun")).toBe("Koga")
		-- 連合のクラン（風魔）は将のクランで、軍の紋は軍のクラン（伊賀）のまま
		expect(Stages.clanOf(Stages.get("Iga3") :: Stages.Stage, "Mikatagun")).toBe("Iga")
	end
)
