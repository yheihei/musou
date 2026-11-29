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
	expect(P.ShiraseMax).toBe(1)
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

-- 16:9 の画面（幅 × 高さ。トップバー 58 を除いた範囲が安全な範囲）の材料に、既定の戦闘のカメラの足元の見込みを足す
local TOPBAR = 58
local function gamenOf(width: number, height: number): (KaiwaObi.Input, number)
	local input = pcOf(width, height - TOPBAR)
	local ashi = KaiwaObi.ashiOf(height) - TOPBAR
	input.ashi = ashi
	return input, ashi
end

test(
	"足元の見込みの値は仮の値（距離 12.5・体の中心まで 3・間 8。角度・画角・注視点は CameraView 節）",
	function()
		expect(P.AshiKyori).toBe(12.5)
		expect(P.AshiTakasa).toBe(3)
		expect(P.AshiAida).toBe(8)
		expect(Config.CameraView.SpawnPitch).toBe(15)
		expect(Config.CameraView.FallbackFov).toBe(70)
		expect(Config.CameraView.ChushiUe).toBe(2.0)
	end
)

test(
	"既定の戦闘のカメラで、足元は画面の高さの約 82% に映る。注視点を上へ寄せるほど・カメラが近いほど下に映る",
	function()
		expect(math.abs(KaiwaObi.ashiOf(1080) / 1080 - 0.816) < 0.001).toBe(true)
		expect(math.abs(KaiwaObi.ashiOf(768) / 768 - 0.816) < 0.001).toBe(true)
		local camera = table.clone(Config.CameraView)
		camera.ChushiUe = 0
		-- 注視点を寄せなければ、足元はもっと上（#159 の前の画面）
		expect(KaiwaObi.ashiOf(1080, nil, camera) < KaiwaObi.ashiOf(1080)).toBe(true)
		local chikai = table.clone(P)
		chikai.AshiKyori = 8
		expect(KaiwaObi.ashiOf(1080, chikai) > KaiwaObi.ashiOf(1080)).toBe(true)
	end
)

test(
	"1920×1080 は、いちばん高い帯の上端が足元の見込みより 8 以上下になるまで、幅 880 のまま帯を 11 下げる",
	function()
		local input, ashi = gamenOf(1920, 1080)
		local moto = KaiwaObi.okibaOf(pcOf(1920, 1080 - TOPBAR)) :: KaiwaObi.Obi
		local obi = KaiwaObi.okibaOf(input) :: KaiwaObi.Obi
		expect(moto.sageta).toBe(0)
		expect(moto.ashiKakari).toBe(0)
		-- 下げる前は、2 行の帯の上端が足元の見込みより上
		expect(moto.shita - moto.takasaMax < ashi).toBe(true)
		expect(obi.sageta).toBe(11)
		expect(obi.shita).toBe(moto.shita + 11)
		expect(obi.width).toBe(880)
		expect(obi.x).toBe(moto.x)
		expect(obi.ashiKakari).toBe(0)
		local rect = KaiwaObi.rectOf(obi, obi.takasaMax)
		expect(rect.y >= ashi + P.AshiAida).toBe(true)
		expect(KaiwaObi.rectOf(obi, obi.kao).y >= ashi + P.AshiAida).toBe(true)
		expect(rect.y + rect.height <= input.height - P.Aida).toBe(true)
		expect(kasanaru(rect, input.tairyoku)).toBe(false)
		for _, r in input.yokeru do
			expect(kasanaru(rect, r)).toBe(false)
		end
	end
)

test(
	"1366×768 は、帯の真下に体力の枠があって幅を変えずに下げられない。今までの場所のまま、足元の見込みに掛かる高さを残す（要判断）",
	function()
		local input, ashi = gamenOf(1366, 768)
		local moto = KaiwaObi.okibaOf(pcOf(1366, 768 - TOPBAR)) :: KaiwaObi.Obi
		local obi = KaiwaObi.okibaOf(input) :: KaiwaObi.Obi
		expect(obi.sageta).toBe(0)
		expect(obi.shita).toBe(moto.shita)
		expect(obi.width).toBe(moto.width)
		expect(obi.width).toBe(819)
		-- 2 行の帯は見込みの足元（と間 8）に 42、1 行の帯は 24 掛かる
		expect(obi.ashiKakari).toBe(42)
		expect(math.ceil(ashi + P.AshiAida) - KaiwaObi.rectOf(obi, obi.kao).y).toBe(24)
		-- 帯の下端は体力の枠のすぐ上で、帯の左端は体力の枠の右端より左（下げると体力の枠に掛かる）
		expect(obi.shita).toBe(input.tairyoku.y - P.Aida)
		expect(obi.x < input.tairyoku.x + input.tairyoku.width).toBe(true)
	end
)

test(
	"足元の見込みを渡しても、どの窓の大きさでも帯の幅は変わらず、体力の枠と右下の部品に掛からず、画面の下の余白を越えない",
	function()
		local sageta = 0
		for width = 640, 2560, 40 do
			for height = 360, 1440, 30 do
				local input = pcOf(width, height)
				local moto = KaiwaObi.okibaOf(input)
				input.ashi = KaiwaObi.ashiOf(height + TOPBAR) - TOPBAR
				local obi = KaiwaObi.okibaOf(input)
				expect(obi ~= nil).toBe(moto ~= nil)
				if obi and moto then
					local rect = KaiwaObi.rectOf(obi, obi.takasaMax)
					expect(obi.width).toBe(moto.width)
					expect(obi.x).toBe(moto.x)
					expect(obi.shita >= moto.shita).toBe(true)
					expect(obi.sageta).toBe(obi.shita - moto.shita)
					expect(rect.y + rect.height <= height - P.Aida).toBe(true)
					expect(kasanaru(rect, input.tairyoku)).toBe(false)
					for _, r in input.yokeru do
						expect(kasanaru(rect, r)).toBe(false)
					end
					if obi.sageta > 0 then
						sageta += 1
						expect(obi.ashiKakari == 0 or rect.y + rect.height == height - P.Aida).toBe(true)
					end
				end
			end
		end
		expect(sageta > 0).toBe(true)
		-- 見本の窓（1468×780）は下げない（下げると体力の枠をよけて幅が 880 → 484 に狭まる）
		local mihon = pcOf(1468, 780)
		mihon.ashi = KaiwaObi.ashiOf(780 + TOPBAR) - TOPBAR
		expect((KaiwaObi.okibaOf(mihon) :: KaiwaObi.Obi).sageta).toBe(0)
		expect((KaiwaObi.okibaOf(mihon) :: KaiwaObi.Obi).width).toBe(880)
	end
)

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

-- タッチの配置の材料（本物の TouchLayout.compute の結果から）。sumaho はスマホの小さい画面か（でなければタブレット）
local function touchOf(
	width: number,
	height: number,
	sumaho: boolean,
	lift: number?
): (KaiwaObi.Input, TouchLayout.Layout)
	local layout = TouchLayout.compute(width, height, nil, sumaho, not sumaho)
	return KaiwaObi.touchInputOf(layout, lift), layout
end

local function jitsuOf(r: TouchLayout.Rect, layout: TouchLayout.Layout): KaiwaObi.Rect
	local s = layout.scale
	return { x = r.x * s, y = r.y * s, width = r.width * s, height = r.height * s }
end

test(
	"タッチの配置の材料は、実際の画面の大きさと、縮めた左下の体力の枠（よける部品は無い）",
	function()
		local input, layout = touchOf(844, 390, true)
		expect(input.width).toBe(844)
		expect(input.height).toBe(390)
		expect(#input.yokeru).toBe(0)
		expect(input.lift).toBe(0)
		expect(input.ashi).toBe(nil)
		-- 体力の枠は設計の大きさに倍率を掛けた実際の範囲を、外向きに整数にした範囲
		local status = jitsuOf(TouchLayout.screensOf(layout.width, layout.height, nil, layout.scale).Status, layout)
		expect(layout.scale < 1).toBe(true)
		expect(input.tairyoku.x).toBe(math.floor(status.x))
		expect(input.tairyoku.y).toBe(math.floor(status.y))
		expect(input.tairyoku.x + input.tairyoku.width).toBe(math.ceil(status.x + status.width))
		expect(input.tairyoku.y + input.tairyoku.height).toBe(math.ceil(status.y + status.height))
		-- 再出撃の保護の表示の高さ（縮める前のピクセル）は、倍率を掛けて切り上げる
		expect((touchOf(844, 390, true, 40)).lift).toBe(math.ceil(40 * layout.scale))
		expect((touchOf(1180, 820, false, 40)).lift).toBe(40)
	end
)

test(
	"スマホ 844×390 のタッチの配置も、PC と同じ決まりで下の真ん中に帯を置く（幅は画面の 6 割・文字 20・顔 48）",
	function()
		local input = touchOf(844, 390, true)
		local obi = KaiwaObi.okibaOf(input) :: KaiwaObi.Obi
		expect(obi ~= nil).toBe(true)
		expect(obi.width).toBe(506)
		expect(obi.x).toBe(169)
		expect(obi.shita).toBe(input.tairyoku.y - P.Aida)
		expect(obi.shita).toBe(323)
		-- 文字と顔は PC と同じ値（戦闘の画面の倍率で縮めない）
		expect(obi.moji).toBe(20)
		expect(obi.namae).toBe(16)
		expect(obi.kao).toBe(48)
		expect(obi.gyoMax).toBe(2)
		local rect = KaiwaObi.rectOf(obi, obi.takasaMax)
		expect(math.abs(rect.x + rect.width / 2 - 844 / 2) <= 1).toBe(true)
		expect(rect.y >= 0 and rect.y + rect.height <= 390).toBe(true)
		expect(kasanaru(rect, input.tairyoku)).toBe(false)
	end
)

test("タブレット 1024×768 のタッチの配置も同じ帯（幅 614・文字 24・顔 58）", function()
	local input = touchOf(1024, 768, false)
	local obi = KaiwaObi.okibaOf(input) :: KaiwaObi.Obi
	expect(obi ~= nil).toBe(true)
	expect(obi.width).toBe(614)
	expect(obi.x).toBe(205)
	expect(obi.shita).toBe(input.tairyoku.y - P.Aida)
	expect(obi.shita).toBe(672)
	expect(obi.moji).toBe(24)
	expect(obi.namae).toBe(18)
	expect(obi.kao).toBe(58)
	local rect = KaiwaObi.rectOf(obi, obi.takasaMax)
	expect(math.abs(rect.x + rect.width / 2 - 1024 / 2) <= 1).toBe(true)
	expect(kasanaru(rect, input.tairyoku)).toBe(false)
end)

test(
	"タッチの配置の帯は、サムスティックの範囲・操作ボタン・秘計の枚をよけない（重なっても位置と幅を変えない）",
	function()
		for _, gamen in { { 844, 390, true }, { 1024, 768, false } } do
			local width, height, sumaho = gamen[1], gamen[2], gamen[3]
			local input, layout = touchOf(width, height, sumaho)
			local obi = KaiwaObi.okibaOf(input) :: KaiwaObi.Obi
			-- 幅は部品で詰めない（画面の幅の HabaWariai 倍のまま）
			expect(obi.width).toBe(math.floor(width * P.HabaWariai))
			local rect = KaiwaObi.rectOf(obi, obi.kao)
			-- 帯はサムスティックの範囲に掛かる（入力を受け取らない表示だけなので、そのまま出す）
			expect(kasanaru(rect, jitsuOf(TouchLayout.thumbstickOf(layout.width, layout.height), layout))).toBe(true)
			-- チャージ攻撃のボタンにも掛かる（よけない。本人に聞くまでそのまま）
			expect(kasanaru(rect, jitsuOf(layout.chargeKogeki, layout))).toBe(true)
			-- 左上の秘計の枚は帯より上にあって掛からない
			for _, mai in layout.hikei do
				expect(kasanaru(KaiwaObi.rectOf(obi, obi.takasaMax), jitsuOf(mai, layout))).toBe(false)
			end
		end
	end
)

test(
	"タッチの配置の幅 700 未満の画面も、幅を HabaMin まで広げて同じ帯にする（下の真ん中にそろえる）",
	function()
		for _, size in { { 568, 320 }, { 640, 360 }, { 667, 375 }, { 685, 338 }, { 699, 375 }, { 700, 375 } } do
			local input = touchOf(size[1], size[2], true)
			local obi = KaiwaObi.okibaOf(input) :: KaiwaObi.Obi
			expect(obi ~= nil).toBe(true)
			expect(obi.width).toBe(P.HabaMin)
			-- 横は画面の中央で、画面と体力の枠の左端からはみ出さない
			expect(math.abs(obi.x + obi.width / 2 - input.width / 2) <= 0.5).toBe(true)
			expect(obi.x >= input.tairyoku.x).toBe(true)
			expect(obi.x + obi.width <= input.width - input.tairyoku.x).toBe(true)
			-- 下端は体力の枠の上端の Aida 上、いちばん高い帯も画面に収まる
			expect(obi.shita).toBe(input.tairyoku.y - P.Aida)
			expect(obi.shita - obi.takasaMax >= 0).toBe(true)
		end
		-- HabaMin も入らない幅（体力の枠の左端より外へ出る）は帯にしない
		local semai: KaiwaObi.Input =
			{ width = 400, height = 300, tairyoku = { x = 12, y = 250, width = 200, height = 40 }, yokeru = {} }
		expect(KaiwaObi.okibaOf(semai)).toBe(nil)
	end
)

test(
	"タッチの配置でも、再出撃の保護の表示を出している間は、その高さだけ帯を上げる",
	function()
		local moto = KaiwaObi.okibaOf((touchOf(844, 390, true))) :: KaiwaObi.Obi
		local input, layout = touchOf(844, 390, true, 40)
		local ageta = KaiwaObi.okibaOf(input) :: KaiwaObi.Obi
		expect(ageta.shita).toBe(moto.shita - math.ceil(40 * layout.scale))
		expect(ageta.width).toBe(moto.width)
	end
)
