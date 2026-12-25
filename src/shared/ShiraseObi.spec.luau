--!strict
local Config = require("./Config")
local HokokuOto = require("./HokokuOto")
local ShiraseObi = require("./ShiraseObi")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local MIKATA, TEKI = "Mikatagun", "Tekigun"
local IRO = { [MIKATA] = "#0000ff", [TEKI] = "#ff0000" }

test("軍団の知らせは、だれに良い知らせかで色を決め、再出撃は細い帯にする", function()
	local function of(kind: string, gun: string)
		return ShiraseObi.sugataOf(HokokuOto.otoGundan(kind, gun, "令"), MIKATA)
	end
	expect(of("Taihi", TEKI)).toEqual({ iro = "Yoi", hosoi = false })
	expect(of("Taihi", MIKATA)).toEqual({ iro = "Warui", hosoi = false })
	expect(of("Saishutsugeki", MIKATA)).toEqual({ iro = "Yoi", hosoi = true })
	expect(of("Saishutsugeki", TEKI)).toEqual({ iro = "Warui", hosoi = true })
	expect(of("Nashi", TEKI)).toEqual({ iro = "Futsu", hosoi = false })
end)

test("士気は細い帯、制圧・危機・策の成否は太い帯", function()
	expect(ShiraseObi.sugataOf(HokokuOto.otoShiki("Josho", TEKI), MIKATA)).toEqual({ iro = "Warui", hosoi = true })
	expect(ShiraseObi.sugataOf(HokokuOto.otoShiki("Kawarazu", MIKATA), MIKATA)).toEqual({ iro = "Futsu", hosoi = true })
	expect(ShiraseObi.sugataOf(HokokuOto.otoOf("Seiatsu"), MIKATA)).toEqual({ iro = "Yoi", hosoi = false })
	expect(ShiraseObi.sugataOf(HokokuOto.otoOf("Kiki"), MIKATA)).toEqual({ iro = "Warui", hosoi = false })
	expect(ShiraseObi.sugataOf(HokokuOto.otoSaku("Shippai"), MIKATA)).toEqual({ iro = "Warui", hosoi = false })
end)

test("秘計は、発動と打ち消しを軍で分け、失敗は細い帯", function()
	expect(ShiraseObi.sugataOfHikei("Hatsudo", TEKI, MIKATA)).toEqual({ iro = "Warui", hosoi = false })
	expect(ShiraseObi.sugataOfHikei("Uchikeshi", TEKI, MIKATA)).toEqual({ iro = "Yoi", hosoi = false })
	expect(ShiraseObi.sugataOfHikei("Shippai", MIKATA, MIKATA)).toEqual({ iro = "Futsu", hosoi = true })
end)

test("出しておく秒は文が長いほど長く、今までの秒を超えない", function()
	local mijikai = ShiraseObi.byoOf("宇迦を撃破！")
	local nagai = ShiraseObi.byoOf("西の馬出し・東の蔵屋敷を制圧！")
	expect(mijikai < nagai).toBe(true)
	expect(nagai < Config.Hikei.NoticeTime).toBe(true)
	expect(ShiraseObi.byoOf(string.rep("長", 100))).toBe(Config.Hikei.NoticeTime)
end)

test("名前に軍の色を付け、長い名前から探し、記号をそのまま出る形にする", function()
	local namae = { { na = "令", gun = MIKATA }, { na = "令・紫苑", gun = MIKATA } }
	expect(ShiraseObi.nuruOf("令・紫苑が囲まれた！", namae, IRO)).toBe(
		'<font color="#0000ff">令・紫苑</font>が囲まれた！'
	)
	expect(ShiraseObi.nuruOf("<b>&が発動", { { na = "<b>&", gun = TEKI } }, IRO)).toBe(
		'<font color="#ff0000">&lt;b&gt;&amp;</font>が発動'
	)
	expect(ShiraseObi.nuruOf("目標", { { na = "", gun = TEKI }, { na = "無い", gun = TEKI } }, IRO)).toBe("目標")
end)

test("字を置ける幅は、字の高さに掛かる操作ボタンの前まで", function()
	local p = Config.ShiraseObi
	local botan = {
		{ x = 600, y = 300, width = 60, height = 60 },
		{ x = 500, y = 100, width = 60, height = 60 },
		{ x = 0, y = 300, width = 60, height = 60 },
	}
	local x, haba = ShiraseObi.akiOf(800, 310, 330, botan)
	expect(x).toBe(800 * p.StickWariai + p.Yohaku)
	expect(math.abs(x + haba - (600 - p.Yohaku)) < 0.001).toBe(true)
	x, haba = ShiraseObi.akiOf(800, 310, 330, nil)
	expect(x + haba).toBe(800 - p.Yohaku)
end)

test("字は幅に入るまで縮め、下限で止める", function()
	expect(ShiraseObi.mojiOf(60, 1000, 10)).toBe(36)
	expect(ShiraseObi.mojiOf(60, 200, 10)).toBe(20)
	expect(ShiraseObi.mojiOf(60, 10, 10)).toBe(Config.ShiraseObi.MojiMin)
end)
