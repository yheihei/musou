--!strict
local Config = require("./Config")
local KaiwaObi = require("./KaiwaObi")
local TouchLayout = require("./TouchLayout")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local P = Config.KaiwaObi

-- PC の窓の材料（右下の部品は TouchLayout.pcScreensOf から。秘計は 3 枚）
local function pcOf(width: number, height: number, lift: number?): KaiwaObi.Input
	local screens = TouchLayout.pcScreensOf(width, height, 3)
	local yokeru: { KaiwaObi.Rect } = {}
	for _, name in { "Hikei", "Gekihasu", "Renzoku" } do
		if screens[name] then
			table.insert(yokeru, screens[name])
		end
	end
	return { width = width, height = height, tairyoku = screens.Status, yokeru = yokeru, lift = lift }
end

local function kasanaru(a: KaiwaObi.Rect, b: KaiwaObi.Rect): boolean
	return a.x < b.x + b.width and b.x < a.x + a.width and a.y < b.y + b.height and b.y < a.y + a.height
end

test("値は見本（1468×780 で幅 880・本文 24・顔 58）から起こした仮の値", function()
	expect(P.Aida).toBe(8)
	expect(P.HabaWariai).toBe(0.6)
	expect(P.HabaMax).toBe(880)
	expect(P.HabaMin).toBe(420)
	expect(P.HashiWariai).toBe(0.12)
	expect(P.MojiWariai).toBe(0.031)
	expect(P.MojiMin).toBe(20)
	expect(P.MojiMax).toBe(30)
	expect(P.NamaeBai).toBe(0.75)
	expect(P.NamaeMin).toBe(16)
	expect(P.KaoBai).toBe(2.4)
	expect(P.NakaAida).toBe(14)
	expect(P.TateYohakuBai).toBe(0.35)
	expect(P.GyoMax).toBe(2)
	expect(P.JiTomei).toBe(0.26)
	expect(P.SenTomei).toBe(0.15)
	expect(P.ShiraseAida).toBe(10)
	expect(P.ShiraseMax).toBe(2)
end)

test(
	"1468×780 の窓は、画面の中央・体力の枠の上端のすぐ上に幅 880 の帯を置く（見本と同じ）",
	function()
		local input = pcOf(1468, 780)
		local obi = KaiwaObi.okibaOf(input) :: KaiwaObi.Obi
		expect(obi ~= nil).toBe(true)
		expect(obi.width).toBe(880)
		expect(obi.x).toBe(294)
		expect(obi.shita).toBe(input.tairyoku.y - 8)
		expect(obi.moji).toBe(24)
		expect(obi.namae).toBe(18)
		expect(obi.kao).toBe(58)
		expect(obi.hashi).toBe(105)
		expect(obi.gyoMax).toBe(2)
	end
)

test(
	"本文が 1 行なら帯の高さは顔の一辺。2 行は上下の余白を足した高さで、下端は動かさず上へ伸びる",
	function()
		local obi = KaiwaObi.okibaOf(pcOf(1468, 780)) :: KaiwaObi.Obi
		expect(KaiwaObi.takasaOf(obi, 28)).toBe(58)
		expect(KaiwaObi.takasaOf(obi, 56)).toBe(56 + 2 * 9)
		local ichi = KaiwaObi.rectOf(obi, 58)
		local ni = KaiwaObi.rectOf(obi, 74)
		expect(ichi.y + ichi.height).toBe(obi.shita)
		expect(ni.y + ni.height).toBe(obi.shita)
		expect(ni.y).toBe(ichi.y - 16)
		expect(ni.x).toBe(obi.x)
		expect(ni.width).toBe(obi.width)
	end
)

test(
	"顔・名前・本文は横に並べて帯の中央へ寄せる。顔の無い話者は名前から始める",
	function()
		local obi = KaiwaObi.okibaOf(pcOf(1468, 780)) :: KaiwaObi.Obi
		-- 顔 58 + 14、名前 54、14、本文 528 = 668。左右は (880 - 668) / 2 = 106
		local n = KaiwaObi.narabiOf(obi, true, 54, 528, 58)
		expect(n.kaoX).toBe(106)
		expect(n.kaoY).toBe(0)
		expect(n.namaeX).toBe(106 + 58 + 14)
		expect(n.honbunX).toBe(106 + 58 + 14 + 54 + 14)
		-- 2 行の高さでは、顔を縦の中央に置く
		expect(KaiwaObi.narabiOf(obi, true, 54, 528, 74).kaoY).toBe(8)
		local nashi = KaiwaObi.narabiOf(obi, false, 54, 528, 58)
		expect(nashi.namaeX).toBe((880 - 54 - 14 - 528) / 2)
		expect(nashi.honbunX).toBe(nashi.namaeX + 54 + 14)
	end
)

test("本文に使える幅は、左右の薄れる部分・顔・名前とその間を引いた残り", function()
	local obi = KaiwaObi.okibaOf(pcOf(1468, 780)) :: KaiwaObi.Obi
	expect(KaiwaObi.honbunMaxOf(obi, true, 54)).toBe(880 - 105 * 2 - 58 - 14 - 54 - 14)
	expect(KaiwaObi.honbunMaxOf(obi, false, 54)).toBe(880 - 105 * 2 - 54 - 14)
	expect(KaiwaObi.honbunMaxOf(obi, true, 9999)).toBe(0)
end)

test("再出撃の保護の表示を出している間は、その高さだけ帯を上げる", function()
	local moto = KaiwaObi.okibaOf(pcOf(1468, 780)) :: KaiwaObi.Obi
	local ageta = KaiwaObi.okibaOf(pcOf(1468, 780, 30)) :: KaiwaObi.Obi
	expect(ageta.shita).toBe(moto.shita - 30)
	expect(ageta.x).toBe(moto.x)
end)

test("文字は画面の高さから決め、下限 20・上限 30 に収める", function()
	expect((KaiwaObi.okibaOf(pcOf(1280, 600)) :: KaiwaObi.Obi).moji).toBe(20)
	expect((KaiwaObi.okibaOf(pcOf(1920, 1080)) :: KaiwaObi.Obi).moji).toBe(30)
	expect((KaiwaObi.okibaOf(pcOf(2560, 1440)) :: KaiwaObi.Obi).moji).toBe(30)
	expect((KaiwaObi.okibaOf(pcOf(2560, 1440)) :: KaiwaObi.Obi).width).toBe(880)
end)

test(
	"どの窓の大きさでも、帯（いちばん高いとき）は画面の中で中央にあり、体力の枠と右下の部品に掛からない。置けない窓は帯にしない",
	function()
		local oita = 0
		local okenai = 0
		for width = 640, 2560, 40 do
			for height = 360, 1440, 30 do
				local input = pcOf(width, height)
				local obi = KaiwaObi.okibaOf(input)
				if obi then
					oita += 1
					local rect = KaiwaObi.rectOf(obi, obi.takasaMax)
					expect(obi.width >= P.HabaMin).toBe(true)
					expect(obi.width <= P.HabaMax).toBe(true)
					expect(rect.x >= 0 and rect.x + rect.width <= width).toBe(true)
					expect(rect.y >= 0 and rect.y + rect.height <= height).toBe(true)
					expect(math.abs(rect.x + rect.width / 2 - width / 2) <= 1).toBe(true)
					expect(kasanaru(rect, input.tairyoku)).toBe(false)
					for _, r in input.yokeru do
						expect(kasanaru(rect, r)).toBe(false)
					end
				else
					okenai += 1
				end
			end
		end
		expect(oita > 0).toBe(true)
		expect(okenai > 0).toBe(true)
		-- 撃破数が右上に入る広さの窓（1468×780・1280×680）は帯にできる
		expect(KaiwaObi.okibaOf(pcOf(1468, 780)) ~= nil).toBe(true)
		expect((KaiwaObi.okibaOf(pcOf(1280, 680)) :: KaiwaObi.Obi).width).toBe(768)
		-- 撃破数と秘計の枚を右下に積む狭い窓（983×683）と、スマホにゲームパッドをつないだ大きさ（844×390）は、
		-- 右下の部品をよけると幅が足りず、帯にしない（今までの上部の枠で出す）
		expect(KaiwaObi.okibaOf(pcOf(983, 683))).toBe(nil)
		expect(KaiwaObi.okibaOf(pcOf(844, 390))).toBe(nil)
	end
)
