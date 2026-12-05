--!strict
local Config = require("./Config")
local GekihaEnshutsu = require("./GekihaEnshutsu")
local Hikei = require("./Hikei")
local HudKankaku = require("./HudKankaku")
local TouchLayout = require("./TouchLayout")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- 横画面の端末の、上のバーを除いた画面の大きさ（ピクセル）
local DEVICES = {
	{ name = "iPhone SE", width = 667, height = 317 },
	{ name = "小さい Android", width = 640, height = 302 },
	{ name = "iPhone 14（ノッチとホームバーを除く）", width = 750, height = 311 },
	{ name = "iPhone 15 Pro Max（ノッチとホームバーを除く）", width = 814, height = 351 },
	{ name = "横長の Android", width = 800, height = 302 },
	{ name = "iPad", width = 1024, height = 710 },
	{ name = "iPad mini", width = 1133, height = 666 },
	{ name = "iPad Pro 12.9", width = 1366, height = 966 },
	{ name = "Android タブレット", width = 1280, height = 742 },
	{ name = "PC の小さい窓", width = 1100, height = 550 },
	{ name = "Studio の窓", width = 1280, height = 600 },
	{ name = "フル HD", width = 1920, height = 1022 },
}

-- ボタンの範囲を、名前を添えて並べる
local function buttonsOf(layout: TouchLayout.Layout): { { name: string, rect: TouchLayout.Rect } }
	local list = {
		{ name = "Attack", rect = layout.attack },
		{ name = "ChargeKogeki", rect = layout.chargeKogeki },
		{ name = "Guard", rect = layout.guard },
		{ name = "Ougi", rect = layout.ougi },
	}
	for slot, rect in layout.hikei do
		table.insert(list, { name = `Hikei{slot}`, rect = rect })
	end
	return list
end

-- ボタンと重なってはいけない範囲（ほかの戦闘の画面の部品、ジャンプボタン、サムスティック）
local function avoidedOf(layout: TouchLayout.Layout): { { name: string, rect: TouchLayout.Rect } }
	local list = {
		{ name = "Jump", rect = layout.jump },
		{ name = "Thumbstick", rect = TouchLayout.thumbstickOf(layout.width, layout.height) },
		{ name = "Serifu", rect = layout.serifu },
	}
	for name, rect in TouchLayout.screensOf(layout.width, layout.height, nil, layout.scale) do
		table.insert(list, { name = name, rect = rect })
	end
	return list
end

-- 重なりと画面からのはみ出しを文にして集める（無ければ空）
local function problemsOf(layout: TouchLayout.Layout): { string }
	local problems = {}
	local buttons = buttonsOf(layout)
	for index, button in buttons do
		local r = button.rect
		if r.x < 0 or r.y < 0 or r.x + r.width > layout.width or r.y + r.height > layout.height then
			table.insert(problems, `{button.name} が画面からはみ出す`)
		end
		for other = index + 1, #buttons do
			if TouchLayout.overlaps(r, buttons[other].rect) then
				table.insert(problems, `{button.name} と {buttons[other].name} が重なる`)
			end
		end
		for _, avoided in avoidedOf(layout) do
			if TouchLayout.overlaps(r, avoided.rect) then
				table.insert(problems, `{button.name} と {avoided.name} が重なる`)
			end
		end
	end
	return problems
end

test("倍率は設計の大きさに収まるように決め、大きい画面では縮めない", function()
	local p = Config.TouchControls
	expect(TouchLayout.scaleOf(667, 317)).toBeNear(317 / p.DesignHeight)
	expect(TouchLayout.scaleOf(1024, 710)).toBeNear(1024 / p.DesignWidth)
	expect(TouchLayout.scaleOf(1366, 966)).toBe(1)
	expect(TouchLayout.scaleOf(2560, 1380)).toBe(1)
	-- 大きさがまだ決まっていない画面では縮めない
	expect(TouchLayout.scaleOf(0, 0)).toBe(1)
end)

test(
	"標準のジャンプボタンは、短い辺が 500 以下なら一辺 70、それより大きければ 120 で右下に出る",
	function()
		expect(TouchLayout.jumpOf(667, 317)).toEqual({ x = 572, y = 227, width = 70, height = 70 })
		expect(TouchLayout.jumpOf(1024, 710)).toEqual({ x = 854, y = 500, width = 120, height = 120 })
	end
)

test(
	"短い辺が境目に近い画面では、大小どちらのジャンプボタンの範囲も避ける",
	function()
		-- 短い辺 480 は小さいジャンプボタンだが、ノッチやホームバーの分だけ大きく測られると大きいほうになる
		expect(TouchLayout.jumpOf(900, 480)).toEqual({ x = 730, y = 270, width = 145, height = 190 })
		expect(TouchLayout.jumpOf(900, 440)).toEqual({ x = 805, y = 350, width = 70, height = 70 })
	end
)

test(
	"どの端末でも、ボタンは画面に収まり、互いにもほかの画面の部品にも重ならない",
	function()
		for _, device in DEVICES do
			local layout = TouchLayout.compute(device.width, device.height)
			local problems = problemsOf(layout)
			if #problems > 0 then
				error(`{device.name}（{device.width}x{device.height}）: {table.concat(problems, "、")}`)
			end
			expect(layout.fits).toBe(true)
		end
	end
)

test("横画面のどの大きさでも、ボタンは収まって重ならない", function()
	local failures = {}
	for width = 560, 2600, 40 do
		for height = 240, 1100, 20 do
			if width >= height then
				local layout = TouchLayout.compute(width, height)
				if not layout.fits or #problemsOf(layout) > 0 then
					table.insert(failures, `{width}x{height}`)
				end
				for _, button in buttonsOf(layout) do
					local size = math.floor(math.min(button.rect.width, button.rect.height)) * layout.scale
					if size < Config.SmallScreen.MinTouchSize - 1e-6 then
						table.insert(failures, `{width}x{height}: {button.name} が {size}px`)
					end
				end
			end
		end
	end
	expect(failures).toEqual({})
end)

test("通常攻撃はジャンプボタンの左、チャージ攻撃は通常攻撃の左に並ぶ", function()
	for _, device in DEVICES do
		local layout = TouchLayout.compute(device.width, device.height)
		local gap = Config.TouchControls.Gap
		expect(layout.attack.x + layout.attack.width + gap).toBeNear(layout.jump.x)
		expect(layout.chargeKogeki.x + layout.chargeKogeki.width + gap).toBeNear(layout.attack.x)
		expect(layout.chargeKogeki.y + layout.chargeKogeki.height / 2).toBeNear(
			layout.attack.y + layout.attack.height / 2
		)
	end
end)

test(
	"スマホでは、通常攻撃の上端をジャンプボタンの上端にそろえ、ガードを通常攻撃のすぐ上に、奥義を右の余白に付けてジャンプボタンの上に置く（#144 の PM判断 2026-11-12）",
	function()
		local p = Config.TouchControls
		for _, sumaho in { false, true } do
			for _, size in { { 667, 317 }, { 640, 302 }, { 750, 311 }, { 814, 351 } } do
				local layout = TouchLayout.compute(size[1], size[2], nil, sumaho)
				expect(layout.attack.y).toBeNear(layout.jump.y)
				expect(layout.guard.x + layout.guard.width / 2).toBeNear(layout.attack.x + layout.attack.width / 2)
				expect(layout.guard.y + layout.guard.height + p.Gap).toBeNear(layout.attack.y)
				expect(layout.ougi.x + layout.ougi.width).toBeNear(layout.width - p.Margin)
				expect(layout.ougi.y + layout.ougi.height + p.Gap).toBeNear(layout.jump.y)
				expect(layout.ougi.x >= layout.guard.x + layout.guard.width + p.Gap).toBe(true)
			end
		end
	end
)

test(
	"奥義がジャンプボタンの上に入らない画面では、前と同じく、ガードを通常攻撃のすぐ上に右端をそろえて置き、奥義をガードの左に置く",
	function()
		local p = Config.TouchControls
		local layout = TouchLayout.compute(1100, 550)
		expect(layout.fits).toBe(true)
		expect(layout.guard.x + layout.guard.width).toBeNear(layout.attack.x + layout.attack.width)
		expect(layout.guard.x + layout.guard.width + p.Gap).toBeNear(layout.jump.x)
		expect(layout.guard.y + layout.guard.height + p.Gap).toBeNear(layout.attack.y)
		expect(layout.ougi.x + layout.ougi.width + p.Gap).toBeNear(layout.guard.x)
		expect(layout.ougi.y).toBeNear(layout.guard.y)
		-- 秘計の知らせの下に入れる
		local notice = layout.hikeiNotice
		expect(layout.ougi.y >= notice.y + notice.height + p.Gap).toBe(true)
	end
)

test(
	"秘計の枚は、左上の撃破数の下に枚の順に並び、サムスティックの範囲より上にある",
	function()
		local p = Config.TouchControls
		local layout = TouchLayout.compute(667, 317)
		local gekihasu = TouchLayout.gekihasuOf()
		expect(#layout.hikei).toBe(Hikei.MOCHIKOMI_MAX)
		for slot, rect in layout.hikei do
			expect(rect.y).toBe(gekihasu.y + gekihasu.height + p.Gap)
			expect(rect.x).toBe(p.Margin + (slot - 1) * (p.HikeiWidth + p.Gap))
		end
		local thumbstick = TouchLayout.thumbstickOf(layout.width, layout.height)
		expect(layout.hikei[1].y + layout.hikei[1].height < thumbstick.y).toBe(true)
	end
)

test("スマホでも、ボタンは指で押せる大きさ（44 ピクセル）を下回らない", function()
	for _, size in { { 567, 260 }, { 560, 240 }, { 667, 317 }, { 640, 302 }, { 750, 311 }, { 800, 302 } } do
		local layout = TouchLayout.compute(size[1], size[2])
		for _, button in buttonsOf(layout) do
			local shortSide = math.min(button.rect.width, button.rect.height) * layout.scale
			if shortSide < Config.SmallScreen.MinTouchSize - 1e-6 then
				error(`{size[1]}x{size[2]} の {button.name} は {shortSide} ピクセル`)
			end
		end
	end
end)

test("撃破数は左上の、画面上部の戦況と重ならない位置に移す", function()
	local layout = TouchLayout.compute(667, 317)
	local screens = TouchLayout.screensOf(layout.width, layout.height, nil, layout.scale)
	expect(TouchLayout.overlaps(screens.Gekihasu, screens.BattleStatus)).toBe(false)
	expect(TouchLayout.overlaps(screens.Gekihasu, layout.serifu)).toBe(false)
	expect(screens.Gekihasu.x).toBe(Config.TouchControls.Margin)
end)

test(
	"重なりは、間が gap より狭いときに重なるとみなし、ちょうど gap あいていれば重ならない",
	function()
		local a = { x = 0, y = 0, width = 10, height = 10 }
		expect(TouchLayout.overlaps(a, { x = 10, y = 0, width = 5, height = 5 })).toBe(false)
		expect(TouchLayout.overlaps(a, { x = 9, y = 9, width = 5, height = 5 })).toBe(true)
		expect(TouchLayout.overlaps(a, { x = 22, y = 0, width = 5, height = 5 }, 12)).toBe(false)
		expect(TouchLayout.overlaps(a, { x = 21, y = 0, width = 5, height = 5 }, 12)).toBe(true)
	end
)

-- スマホの横画面（上のバーを除いた画面の大きさ）。iPhone SE（第1世代）は一番小さい横画面として加える
local PHONES = {
	{ name = "iPhone SE", width = 667, height = 317 },
	{ name = "小さい Android", width = 640, height = 302 },
	{ name = "iPhone 14（ノッチとホームバーを除く）", width = 750, height = 311 },
	{ name = "iPhone 15 Pro Max（ノッチとホームバーを除く）", width = 814, height = 351 },
	{ name = "横長の Android", width = 800, height = 302 },
	{ name = "iPhone SE（第1世代）", width = 568, height = 262 },
}

test(
	"スマホでも、戦闘中の台詞と秘計の知らせの一番小さい文字は読める下限を下回らない",
	function()
		local minText = Config.SmallScreen.MinTextSize
		for _, phone in PHONES do
			local layout = TouchLayout.compute(phone.width, phone.height)
			-- 台詞は 13（SerifuController の TEXT_SIZE_MIN）、秘計の知らせは 14（Ui.TextSize.Small）まで小さくなる
			local serifu = 13 * layout.serifuScale
			local notice = 14 * layout.hikeiNoticeScale
			if serifu < minText - 1e-9 or notice < minText - 1e-9 then
				error(`{phone.name}: 台詞 {serifu}、秘計の知らせ {notice} ピクセル`)
			end
			-- ほかの部品はもっと縮めている
			expect(layout.scale < layout.serifuScale).toBe(true)
			expect(layout.scale < layout.hikeiNoticeScale).toBe(true)
		end
	end
)

test("大きい画面では、台詞と秘計の知らせもほかの部品と同じ倍率", function()
	for _, size in { { 1366, 966 }, { 1920, 1022 }, { 1280, 742 } } do
		local layout = TouchLayout.compute(size[1], size[2])
		expect(layout.scale).toBe(1)
		expect(layout.serifuScale).toBe(1)
		expect(layout.hikeiNoticeScale).toBe(1)
		expect(layout.hikeiNoticeWidth).toBeNear(320)
	end
end)

test("スマホでは、台詞を既定の位置（左下の HUD の上）に置く", function()
	for _, phone in PHONES do
		local layout = TouchLayout.compute(phone.width, phone.height)
		-- SerifuController の BOTTOM（画面の下端から台詞の枠の下端まで）
		expect(layout.serifu.y + layout.serifu.height).toBeNear(layout.height - 148)
		expect(layout.serifu.x).toBe(24)
	end
end)

-- 台詞と秘計の知らせの、画面からのはみ出しと、ほかの部品との重なりを文にして集める（無ければ空）
local function overlayProblemsOf(layout: TouchLayout.Layout): { string }
	local p = Config.TouchControls
	local problems = {}
	local screens = TouchLayout.screensOf(layout.width, layout.height, nil, layout.scale)
	local serifu = layout.serifu
	if
		serifu.x < 0
		or serifu.y < 0
		or serifu.x + serifu.width > layout.width
		or serifu.y + serifu.height > layout.height
	then
		table.insert(problems, "Serifu が画面からはみ出す")
	end
	-- ボタン（とジャンプボタン）とは間隔 Gap をあけ、ほかの部品とは重ならなければよい
	local others = {
		{ name = "Jump", rect = layout.jump, gap = p.Gap },
		{ name = "Attack", rect = layout.attack, gap = p.Gap },
		{ name = "ChargeKogeki", rect = layout.chargeKogeki, gap = p.Gap },
		{ name = "Guard", rect = layout.guard, gap = p.Gap },
		{ name = "Ougi", rect = layout.ougi, gap = p.Gap },
	}
	for slot, rect in layout.hikei do
		table.insert(others, { name = `Hikei{slot}`, rect = rect, gap = p.Gap })
	end
	for name, rect in screens do
		table.insert(others, { name = name, rect = rect, gap = 0 })
	end
	for _, other in others do
		if TouchLayout.overlaps(serifu, other.rect, other.gap) then
			table.insert(problems, `Serifu と {other.name} が重なる`)
		end
	end
	local notice = layout.hikeiNotice
	for _, other in others do
		if other.name ~= "HikeiNotice" and TouchLayout.overlaps(notice, other.rect, other.gap) then
			table.insert(problems, `HikeiNotice と {other.name} が重なる`)
		end
	end
	return problems
end

test(
	"横画面のどの大きさでも、台詞と秘計の知らせは収まり、ボタンにもほかの部品にも互いにも重ならない",
	function()
		local failures = {}
		for width = 560, 2600, 40 do
			for height = 240, 1100, 20 do
				if width >= height then
					local problems = overlayProblemsOf(TouchLayout.compute(width, height))
					if #problems > 0 then
						table.insert(failures, `{width}x{height}: {table.concat(problems, "、")}`)
					end
				end
			end
		end
		expect(failures).toEqual({})
	end
)

test("秘計の知らせが左の秘計の枚に近づく画面では、知らせを狭める", function()
	local p = Config.TouchControls
	-- 幅で縮める倍率が決まる、正方形に近い画面
	local layout = TouchLayout.compute(600, 400)
	local hikei = layout.hikei[#layout.hikei]
	expect(layout.hikeiNotice.x).toBeNear(hikei.x + hikei.width + p.Gap)
	expect(layout.hikeiNoticeWidth < 320).toBe(true)
	-- 知らせ1件の幅（縮める前）と倍率から、範囲の幅が決まる
	expect(layout.hikeiNoticeWidth * layout.hikeiNoticeScale / layout.scale).toBeNear(layout.hikeiNotice.width)
end)

-- 見ている味方部隊の詳細の、画面からのはみ出しと、ボタン・台詞・ほかの部品との重なりを文にして集める（無ければ空）。
-- 詳細はミニマップと奥義のボタンにちょうど Gap あけて並ぶので、計算の誤差で重なるとみなさないよう、わずかに狭く測る
local function shosaiProblemsOf(layout: TouchLayout.Layout): { string }
	local gap = Config.TouchControls.Gap - 1e-6
	local shosai = layout.butaiShosai
	if not shosai then
		return {}
	end
	local problems = {}
	if
		shosai.x < 0
		or shosai.y < 0
		or shosai.x + shosai.width > layout.width
		or shosai.y + shosai.height > layout.height
	then
		table.insert(problems, "ButaiShosai が画面からはみ出す")
	end
	local others = {
		{ name = "Jump", rect = layout.jump },
		{ name = "Attack", rect = layout.attack },
		{ name = "ChargeKogeki", rect = layout.chargeKogeki },
		{ name = "Guard", rect = layout.guard },
		{ name = "Ougi", rect = layout.ougi },
		{ name = "Serifu", rect = layout.serifu },
	}
	for slot, rect in layout.hikei do
		table.insert(others, { name = `Hikei{slot}`, rect = rect })
	end
	for name, rect in TouchLayout.screensOf(layout.width, layout.height, nil, layout.scale) do
		table.insert(others, { name = name, rect = rect })
	end
	for _, other in others do
		if TouchLayout.overlaps(shosai, other.rect, gap) then
			table.insert(problems, `ButaiShosai と {other.name} が重なる`)
		end
	end
	return problems
end

test(
	"スマホの大きさの画面では、スマホの判断を渡さなくても、通常攻撃の上のガードが詳細の場所を使うので詳細を置かず、置ける小さい画面では、ミニマップの左の秘計の知らせの下に、読める大きさで置く（#144 の PM判断 2026-11-12）",
	function()
		local p = Config.TouchControls
		local minText = Config.SmallScreen.MinTextSize
		-- 前はスマホの大きさでも詳細を置けた（iPhone SE（第1世代）を除く）。実際のスマホはスマホの小さい画面（isSumaho）で、
		-- もともと詳細を出さない
		for _, phone in PHONES do
			expect(TouchLayout.compute(phone.width, phone.height).butaiShosai).toBe(nil)
		end
		-- 画面の大きさと、省スペースの2段（2行目を出さない。段 56 と間 6）か
		for _, case in { { 667, 430, true }, { 760, 420, true }, { 900, 660, false } } do
			local label = `{case[1]}x{case[2]}`
			local layout = TouchLayout.compute(case[1], case[2])
			local shosai = layout.butaiShosai
			if not shosai then
				error(`{label}: 部隊の詳細を置けない`)
			end
			local screens = TouchLayout.screensOf(layout.width, layout.height, nil, layout.scale)
			expect(shosai.x + shosai.width + p.Gap).toBeNear(screens.Minimap.x)
			expect(shosai.y).toBeNear(layout.hikeiNotice.y + layout.hikeiNotice.height + p.Gap)
			-- 詳細は2段（#119 の PM判断 2026-10-23 20:01）
			expect(layout.butaiShosaiCompact).toBe(case[3])
			local danHeight = if case[3] then 56 else 76
			expect(shosai.height).toBeNear((danHeight * 2 + 6) * layout.butaiShosaiScale / layout.scale)
			-- 詳細の字の大きさの下限は 14（ShosaiWaku.TEXT_MIN）
			local text = 14 * layout.butaiShosaiScale
			if text < minText - 1e-9 then
				error(`{label}: 部隊の詳細の文字は {text} ピクセル`)
			end
			expect(layout.scale < layout.butaiShosaiScale).toBe(true)
		end
	end
)

test(
	"横画面のどの大きさでも、見ている味方部隊の詳細は置けたら収まり、ボタンにも台詞にもほかの部品にも重ならない",
	function()
		local failures = {}
		for width = 560, 2600, 40 do
			for height = 240, 1100, 20 do
				if width >= height then
					local problems = shosaiProblemsOf(TouchLayout.compute(width, height))
					if #problems > 0 then
						table.insert(failures, `{width}x{height}: {table.concat(problems, "、")}`)
					end
				end
			end
		end
		expect(failures).toEqual({})
	end
)

test(
	"タッチの配置では、通常の2段の詳細で中にいる拠点の固定札が省スペース版に落ちる画面なら、省スペースの2段にして固定札を通常の形で置く",
	function()
		-- 667x430 は通常の2段も置けるが、そうすると固定札の通常の形の空きが無くなる。省スペースの2段にすれば、その下に
		-- 通常の固定札を置ける（前は 667x375 で確かめた。通常攻撃の上のガードが詳細の場所を使うので、667x375 は詳細を置かない。
		-- #144 の PM判断 2026-11-12）
		local layout = TouchLayout.compute(667, 430)
		expect(layout.butaiShosai ~= nil).toBe(true)
		expect(layout.butaiShosaiCompact).toBe(true)
		expect(layout.koteiFuda ~= nil).toBe(true)
		expect(layout.koteiFudaCompact).toBe(false)
		local shosai = layout.butaiShosai :: TouchLayout.Rect
		local kotei = layout.koteiFuda :: TouchLayout.Rect
		expect(TouchLayout.overlaps(shosai, kotei, Config.TouchControls.Gap - 1e-6)).toBe(false)
		expect(kotei.y >= shosai.y + shosai.height + Config.TouchControls.Gap - 1e-6).toBe(true)
		-- 固定札の形が変わらない大きい画面は、通常の2段のまま
		for _, size in { { 1179, 761 }, { 1024, 710 } } do
			local big = TouchLayout.compute(size[1], size[2])
			expect(big.butaiShosai ~= nil).toBe(true)
			expect(big.butaiShosaiCompact).toBe(false)
			expect(big.koteiFudaCompact).toBe(false)
		end
	end
)

test("大きい画面では、見ている味方部隊の詳細もほかの部品と同じ倍率", function()
	for _, size in { { 1366, 966 }, { 1920, 1022 }, { 1280, 742 }, { 1024, 710 } } do
		local layout = TouchLayout.compute(size[1], size[2])
		expect(layout.butaiShosaiScale).toBe(layout.scale)
		expect(layout.butaiShosai ~= nil).toBe(true)
	end
end)

-- PC の窓の詳細の位置（ミニマップの一辺 200・上の余白 84・右の余白 24、ミニマップとの間 6）。詳細は上段と下段の2段
-- （#119 の PM判断 2026-10-23 20:01）で、段は 200x76（省スペースの形は 200x56）、段の間は 6（ShosaiWaku.nidanHeightOf）。
-- PC の詳細もタッチの配置と同じ枠。#119・#182 の PM判断 10/21 06:57 で見出しの行を、#119 の PM判断 10/22 15:54 で上忍の体力の
-- 行を外し、同じ枠に3行を大きい字で並べる
local PC_SHOSAI_TOP = 84 + 200 + 6
local PC_SHOSAI_BOTTOM = PC_SHOSAI_TOP + 76 * 2 + 6
local PC_SHOSAI_COMPACT_BOTTOM = PC_SHOSAI_TOP + 56 * 2 + 6

test(
	"PC の窓では、詳細の2段をミニマップの下に縮めずに置き、右下の一群と 6 あけられない窓では省スペースの2段、秘計の枚を出していれば高さ 604 ピクセルより低い窓では出さない",
	function()
		local shosai, compact = TouchLayout.pcButaiShosaiOf(1280, 768, 3)
		if not shosai then
			error("1280x768 の窓に詳細を置けない")
		end
		expect(shosai.x).toBe(1280 - 24 - 200)
		expect(shosai.y).toBe(PC_SHOSAI_TOP)
		expect(shosai.width).toBe(200)
		expect(shosai.height).toBe(76 * 2 + 6)
		expect(compact).toBe(false)
		-- 右下の秘計の枚の上端は、窓の下から 24（余白）+ 58（枚）= 82（撃破数は右上へ移した）。
		-- 通常の2段は、下端から 6 あけて枚の上端に届かない窓だけ（画面に使わない節目の大見出しの定位置は空けない。#182 の
		-- PM判断 2026-10-28 09:45）
		for count = 1, 3 do
			local _, full = TouchLayout.pcButaiShosaiOf(1280, PC_SHOSAI_BOTTOM + 6 + 82, count)
			expect(full).toBe(false)
			local low, lowCompact = TouchLayout.pcButaiShosaiOf(1280, PC_SHOSAI_BOTTOM + 6 + 82 - 1, count)
			expect(low and low.height).toBe(56 * 2 + 6)
			expect(lowCompact).toBe(true)
			-- 省スペースの2段も、下端から 6 あけられれば置く
			expect(TouchLayout.pcButaiShosaiOf(1280, PC_SHOSAI_COMPACT_BOTTOM + 6 + 82, count) ~= nil).toBe(true)
			expect(TouchLayout.pcButaiShosaiOf(1280, PC_SHOSAI_COMPACT_BOTTOM + 6 + 82 - 1, count)).toBe(nil)
		end
		expect(PC_SHOSAI_BOTTOM + 6 + 82).toBe(536)
		expect(PC_SHOSAI_COMPACT_BOTTOM + 6 + 82).toBe(496)
		-- 1280x720 は通常の2段（前は大見出しの定位置を空けて省スペースの2段にした）
		local _, at720 = TouchLayout.pcButaiShosaiOf(1280, 720, 3)
		expect(at720).toBe(false)
		-- 秘計を持ち込んでいなければ枚も撃破の帯も右下に出さないので、下端は画面の余白 24 まで使える（窓の下から 24 を基準にする
		local _, noHikei = TouchLayout.pcButaiShosaiOf(1280, PC_SHOSAI_BOTTOM + 24, 0)
		expect(noHikei).toBe(false)
		local _, noHikeiLow = TouchLayout.pcButaiShosaiOf(1280, PC_SHOSAI_BOTTOM + 24 - 1, 0)
		expect(noHikeiLow).toBe(true)
		expect(PC_SHOSAI_BOTTOM + 24).toBe(472)
		expect(TouchLayout.pcButaiShosaiOf(1280, PC_SHOSAI_COMPACT_BOTTOM + 24, 0) ~= nil).toBe(true)
		expect(TouchLayout.pcButaiShosaiOf(1280, PC_SHOSAI_COMPACT_BOTTOM + 24 - 1, 0)).toBe(nil)
	end
)

test(
	"PC の上部の戦況と撃破数は、トップバーの空きの中へ上げる（#182 の本人の指定 2026-11-07）",
	function()
		local topbar = { height = 58, left = 208, right = 1179 }
		expect(TouchLayout.pcJokyoYOf(1179, topbar)).toBe(6 - 58)
		local place = TouchLayout.pcGekihasuOf(1179, 819, topbar)
		expect(place.migiue).toBe(true)
		expect(place.rect.y).toBe(6 - 58)
		expect(place.rect.x + place.rect.width).toBe(1179 - 24)
		-- 上部の戦況とは横に重ならず、10 あける
		local statusRight = (1179 + 560) / 2
		expect(place.rect.x - statusRight >= 10 - 1e-6).toBe(true)
		-- 幅が狭くなるほど枠を縮めるが、下限を下回る窓は右下のまま
		local narrow = TouchLayout.pcGekihasuOf(1000, 700, { height = 58, left = 208, right = 1000 })
		expect(narrow.migiue).toBe(true)
		expect(narrow.scale < 1).toBe(true)
		expect(narrow.scale >= 0.65).toBe(true)
		local tooNarrow = TouchLayout.pcGekihasuOf(960, 640, { height = 58, left = 208, right = 960 })
		expect(tooNarrow.migiue).toBe(false)
		expect(tooNarrow.rect.y).toBe(640 - 24 - 72)
		-- Roblox のボタンが右の端まである窓（空きが足りない）では、どちらも上げない
		expect(TouchLayout.pcGekihasuOf(1179, 819, { height = 58, left = 208, right = 1000 }).migiue).toBe(false)
		expect(TouchLayout.pcJokyoYOf(1179, { height = 58, left = 208, right = 800 })).toBe(8)
		-- 戦況は左の Roblox のボタンにかかる窓でも上げない
		expect(TouchLayout.pcJokyoYOf(960, { height = 58, left = 208, right = 960 })).toBe(8)
	end
)

test(
	"PC のトップバーの実際の値は、値を渡さない置き場所の判断にも効く（#182）",
	function()
		TouchLayout.setTopbar({ height = 58, left = 208, right = 1000 })
		expect(TouchLayout.pcGekihasuOf(1179, 819).migiue).toBe(false)
		expect(TouchLayout.pcScreensOf(1179, 819, 3).Gekihasu.y).toBe(819 - 24 - 72)
		TouchLayout.setTopbar(nil)
		expect(TouchLayout.pcGekihasuOf(1179, 819).migiue).toBe(true)
	end
)

test(
	"PC のトップバーが低い環境でも、右上の撃破の表示はミニマップと重ならず、下に帯を空けない（#182・#354）",
	function()
		local width, height = 1400, 900
		for _, barHeight in { 36, 44, 58, 72 } do
			local bar = { height = barHeight, left = 208, right = width }
			local screens = TouchLayout.pcScreensOf(width, height, 3, bar)
			local place = TouchLayout.pcGekihasuOf(width, height, bar)
			expect(place.migiue).toBe(true)
			local gekihasu, minimap = screens.Gekihasu, screens.Minimap
			expect(gekihasu.y + gekihasu.height <= minimap.y - HudKankaku.TonariGekiha + 1e-6).toBe(true)
			-- 撃破の表示の下に空けていた帯は無い（#354）。その分、この幅の窓ではトップバーが低くても枠を縮めない
			-- （前は高さ 36 のトップバーで 0.8125 倍まで縮めていた）
			expect(screens.Renzoku).toBe(nil)
			expect(place.scale).toBe(1)
			-- 撃破の表示はトップバーの空きの中で、画面の上端から 6
			expect(place.rect.y + barHeight).toBe(6)
		end
		-- 枠の下端とミニマップの間が TonariGekiha に足りなくなる低さのトップバーでは、足りる倍率まで縮める
		local hikui = { height = 10, left = 208, right = width }
		local chijimeta = TouchLayout.pcGekihasuOf(width, height, hikui)
		local minimap = TouchLayout.pcScreensOf(width, height, 3, hikui).Minimap
		expect(chijimeta.migiue).toBe(true)
		expect(chijimeta.scale < 1).toBe(true)
		expect(chijimeta.rect.y + chijimeta.rect.height).toBeNear(minimap.y - HudKankaku.TonariGekiha)
	end
)

test(
	"PC で撃破の表示を右下に置く窓では、秘計の枚を撃破の表示のすぐ上に TonariGekiha だけあけて積む。右上に置く窓では画面の下の余白にそろえる（#354）",
	function()
		for count = 1, 3 do
			-- 右下に置く窓（幅が足りない）
			local semai = TouchLayout.pcScreensOf(700, 600, count)
			expect(TouchLayout.pcGekihasuOf(700, 600).migiue).toBe(false)
			local gekihasu, hikei = semai.Gekihasu, semai.Hikei
			expect(hikei.y + hikei.height).toBe(gekihasu.y - HudKankaku.TonariGekiha)
			expect(hikei.x + hikei.width).toBe(gekihasu.x + gekihasu.width)
			expect(semai.Renzoku).toBe(nil)
			-- 右上に置く窓
			local hiroi = TouchLayout.pcScreensOf(1400, 900, count)
			expect(TouchLayout.pcGekihasuOf(1400, 900).migiue).toBe(true)
			expect(hiroi.Hikei.y + hiroi.Hikei.height).toBe(900 - HudKankaku.Hashi)
			expect(hiroi.Renzoku).toBe(nil)
		end
	end
)

-- PC の窓の詳細の通常の2段を置けるか（画面の下の余白に収まり、PC の部品と 6 あけられるか）
local function pcNormalShosaiFits(width: number, height: number, count: number): boolean
	local normal = { x = width - 24 - 200, y = PC_SHOSAI_TOP, width = 200, height = 76 * 2 + 6 }
	if normal.x < 24 or normal.y + normal.height > height - 24 then
		return false
	end
	for _, screen in TouchLayout.pcScreensOf(width, height, count) do
		if TouchLayout.overlaps(normal, screen, 6 - 1e-6) then
			return false
		end
	end
	return true
end

test(
	"PC の窓では、画面に使わない節目の大見出しの定位置を空けず、本人の画面に近い 996x672 と前に省スペースになっていた高さ（秘計の枚ありで 644〜733、なしで 582〜671）で、詳細を今ある部品と重ならない通常の2段にする（#182 の PM判断 2026-10-28 09:45）",
	function()
		local gap = Config.LabelSentaku.KoteiGap
		local failures = {}
		local function check(width: number, height: number, count: number)
			local label = `{width}x{height} 枚{count}`
			local shosai, compact = TouchLayout.pcButaiShosaiOf(width, height, count)
			if not shosai then
				table.insert(failures, `{label}: 置けない`)
				return
			end
			if compact then
				table.insert(failures, `{label}: 省スペースの2段`)
			end
			if shosai.y + shosai.height > height - 24 then
				table.insert(failures, `{label}: 画面からはみ出す`)
			end
			for name, screen in TouchLayout.pcScreensOf(width, height, count) do
				if TouchLayout.overlaps(shosai, screen, 6 - 1e-6) then
					table.insert(failures, `{label}: {name} と重なる`)
				end
			end
			-- 中にいる拠点の固定札（今ある部品）は通常の形のまま、詳細と間をあける
			local kotei, _, koteiCompact = TouchLayout.pcKoteiFudaOf(width, height, count)
			if not kotei or koteiCompact then
				table.insert(failures, `{label}: 固定札が通常の形でない`)
			elseif TouchLayout.overlaps(kotei, shosai, gap - 1e-6) then
				table.insert(failures, `{label}: 固定札と重なる`)
			end
		end
		for count = 0, 3 do
			check(996, 672, count)
			local low = if count > 0 then 644 else 582
			for _, width in { 996, 1179, 1280, 1366, 1920 } do
				for height = low, low + 89 do
					check(width, height, count)
				end
			end
		end
		expect(failures).toEqual({})
	end
)

test(
	"PC のどの大きさの窓でも、詳細を省スペースの2段にするのは、通常の2段が画面の下の余白に収まらないか PC の部品と重なる窓と、通常の2段にすると中にいる拠点の固定札が通常の形で置けなくなる窓だけ",
	function()
		local failures = {}
		local kotei = 0
		for count = 0, 3 do
			for width = 640, 2600, 40 do
				for height = 360, 1200, 2 do
					local shosai, compact = TouchLayout.pcButaiShosaiOf(width, height, count)
					if not shosai or not compact or not pcNormalShosaiFits(width, height, count) then
						continue
					end
					-- 通常の2段を置けるのに省スペースの2段にした窓では、固定札が通常の2段の範囲に掛かる（省スペースの2段の
					-- 下の空きに置いている）
					local card, _, cardCompact = TouchLayout.pcKoteiFudaOf(width, height, count)
					local normal = { x = shosai.x, y = shosai.y, width = 200, height = 76 * 2 + 6 }
					if card and TouchLayout.overlaps(card, normal, Config.LabelSentaku.KoteiGap - 1e-6) then
						kotei += 1
					else
						table.insert(
							failures,
							`{width}x{height} 枚{count}: {if card then tostring(cardCompact) else "札なし"}`
						)
					end
				end
			end
		end
		expect(failures).toEqual({})
		-- 固定札のために省スペースの2段にする窓は、幅 694〜701 と 702〜769 の低い窓（秘計の枚を出していなければ高さ 554〜605 と
		-- 566〜605、出していれば 616〜649 と 628〜649）と、秘計の枚の有無によらず幅 370〜437・高さ 726〜765 と幅 248〜369・
		-- 高さ 714〜765 の窓だけ（この格子では幅 720 と 760。範囲の境は下の件で確かめる。#182 の PM判断 2026-10-28 11:45。
		-- 幅 694〜769 の高さは、#354 で撃破の表示の上の帯を無くした分だけ動いた）
		expect(kotei > 0).toBe(true)
	end
)

test(
	"PC の幅 694〜769 の低い窓で、通常の2段にすると固定札が置けなくなるか省スペース版になる高さでは、省スペースの2段にして固定札を前と同じ形と場所に残す",
	function()
		-- 696x600 は、通常の2段（下端 448）にすると固定札（200x50）の空きが無くなる。省スペースの2段（下端 408）なら、その下
		-- （470, 414）に通常の固定札を置ける
		local shosai, compact = TouchLayout.pcButaiShosaiOf(696, 600, 0)
		expect(shosai ~= nil).toBe(true)
		expect(compact).toBe(true)
		local card, basho, cardCompact = TouchLayout.pcKoteiFudaOf(696, 600, 0)
		expect(card and { card.x, card.y, card.width, card.height }).toEqual({ 470, 414, 200, 50 })
		expect(basho).toBe("FreeSpace")
		expect(cardCompact).toBe(false)
		-- 740x590 は、通常の2段にすると固定札が左上の省スペース版になる。省スペースの2段なら詳細の下に通常の固定札を置ける
		local _, compact740 = TouchLayout.pcButaiShosaiOf(740, 590, 0)
		expect(compact740).toBe(true)
		local _, _, card740Compact = TouchLayout.pcKoteiFudaOf(740, 590, 0)
		expect(card740Compact).toBe(false)
		-- 696x640 は、通常の2段の下（470, 454）に通常の固定札を置けるので、通常の2段
		local _, compact640 = TouchLayout.pcButaiShosaiOf(696, 640, 0)
		expect(compact640).toBe(false)
		local card640 = TouchLayout.pcKoteiFudaOf(696, 640, 0)
		expect(card640 and { card640.x, card640.y }).toEqual({ 470, 454 })
		-- 秘計を持ち込んでいれば、撃破の表示のすぐ上に秘計の枚（上端は窓の下から 24 + 72 + 4 + 58 = 158）がある。通常の2段を
		-- 置ける高さ 612 からのうち、省スペースの2段の下（470, 414）の通常の固定札が枚と 6 あけられる 414 + 50 + 6 + 158 = 628
		-- から 649 までは省スペースの2段にする。650 からは、通常の2段のままでも詳細の左（8, 338）に通常の固定札を置ける
		-- （上へ寄せた台詞の上端と 6 あく 338 + 50 + 6 + 256 = 650）ので、通常の2段
		for _, count in { 1, 3 } do
			local _, compact627 = TouchLayout.pcButaiShosaiOf(740, 627, count)
			expect(compact627).toBe(false)
			local card627, _, card627Compact = TouchLayout.pcKoteiFudaOf(740, 627, count)
			expect(card627 and { card627.x, card627.y }).toEqual({ 24, 82 })
			expect(card627Compact).toBe(true)
			for _, height in { 628, 649 } do
				local _, hikeiCompact = TouchLayout.pcButaiShosaiOf(740, height, count)
				expect(hikeiCompact).toBe(true)
				local hikeiCard, _, hikeiCardCompact = TouchLayout.pcKoteiFudaOf(740, height, count)
				expect(hikeiCard and { hikeiCard.x, hikeiCard.y, hikeiCard.width, hikeiCard.height }).toEqual({
					470,
					414,
					200,
					50,
				})
				expect(hikeiCardCompact).toBe(false)
			end
			local _, compact650 = TouchLayout.pcButaiShosaiOf(740, 650, count)
			expect(compact650).toBe(false)
			local card650, _, card650Compact = TouchLayout.pcKoteiFudaOf(740, 650, count)
			expect(card650 and { card650.x, card650.y }).toEqual({ 8, 338 })
			expect(card650Compact).toBe(false)
		end
	end
)

test(
	"PC の幅 702〜769 の窓で秘計を持ち込んでいなければ、固定札のために省スペースの2段にするのは高さ 566〜605 だけで、565 と 606 は通常の2段（幅 694〜701 は 554 から。#182 の PM判断 2026-10-28 11:45 の境を、#354 で撃破の表示の上の帯 4 + 28 を無くした分だけ下げた）",
	function()
		-- 省スペースの2段の下 6（470, 414）の通常の固定札（200x50）が右下の撃破の表示（上端は窓の下から 24 + 72 = 96）と
		-- 6 あけられるのは高さ 414 + 50 + 6 + 96 = 566 から。通常の2段の下 6（470, 454）なら 606 から
		for _, width in { 702, 717, 718, 740, 769 } do
			local _, compact565 = TouchLayout.pcButaiShosaiOf(width, 565, 0)
			expect(compact565).toBe(false)
			local _, _, card565Compact = TouchLayout.pcKoteiFudaOf(width, 565, 0)
			expect(card565Compact).toBe(true)
			for _, height in { 566, 605 } do
				local _, compact = TouchLayout.pcButaiShosaiOf(width, height, 0)
				expect(compact).toBe(true)
				local card, basho, cardCompact = TouchLayout.pcKoteiFudaOf(width, height, 0)
				expect(card and { card.x, card.y, card.width, card.height }).toEqual({ 470, 414, 200, 50 })
				expect(basho).toBe("FreeSpace")
				expect(cardCompact).toBe(false)
			end
			local _, compact606 = TouchLayout.pcButaiShosaiOf(width, 606, 0)
			expect(compact606).toBe(false)
			local card606, _, card606Compact = TouchLayout.pcKoteiFudaOf(width, 606, 0)
			expect(card606 and { card606.x, card606.y }).toEqual({ 470, 454 })
			expect(card606Compact).toBe(false)
		end
		-- 幅 694〜701 は、通常の2段だと固定札をどこにも置けない高さのうち、省スペース版（132x38）が撃破の表示と 6 あけられる
		-- 414 + 38 + 6 + 96 = 554 から省スペースの2段にする（554〜565 の固定札は省スペース版）
		for _, width in { 694, 701 } do
			local _, compact553 = TouchLayout.pcButaiShosaiOf(width, 553, 0)
			expect(compact553).toBe(false)
			local _, compact554 = TouchLayout.pcButaiShosaiOf(width, 554, 0)
			expect(compact554).toBe(true)
			local card554, _, card554Compact = TouchLayout.pcKoteiFudaOf(width, 554, 0)
			expect(card554 and { card554.x, card554.y, card554.width, card554.height }).toEqual({ 470, 414, 132, 38 })
			expect(card554Compact).toBe(true)
			local _, _, card566Compact = TouchLayout.pcKoteiFudaOf(width, 566, 0)
			expect(card566Compact).toBe(false)
			local _, compact606 = TouchLayout.pcButaiShosaiOf(width, 606, 0)
			expect(compact606).toBe(false)
		end
		-- 幅 702 の 554〜565 は、通常の2段でも左上に省スペース版を置けるので、通常の2段のまま
		local _, compact702 = TouchLayout.pcButaiShosaiOf(702, 554, 0)
		expect(compact702).toBe(false)
		-- 秘計を持ち込んでいれば、境は秘計の枚の高さ（4 + 58）の分だけ上で、幅 702〜769 は 628〜649、幅 694〜701 は
		-- 省スペース版が枚と 6 あけられる 414 + 38 + 6 + 158 = 616 から 649。650 からは詳細の左に通常の固定札が入る
		for _, count in { 1, 3 } do
			for _, height in { 612, 627, 650, 660, 700 } do
				local _, compact = TouchLayout.pcButaiShosaiOf(740, height, count)
				expect(compact).toBe(false)
			end
			for _, height in { 628, 649 } do
				local _, compact = TouchLayout.pcButaiShosaiOf(740, height, count)
				expect(compact).toBe(true)
			end
			for _, width in { 694, 701 } do
				local _, compact615 = TouchLayout.pcButaiShosaiOf(width, 615, count)
				expect(compact615).toBe(false)
				local _, compact616 = TouchLayout.pcButaiShosaiOf(width, 616, count)
				expect(compact616).toBe(true)
				local card616, _, card616Compact = TouchLayout.pcKoteiFudaOf(width, 616, count)
				expect(card616 and { card616.x, card616.y, card616.width, card616.height }).toEqual({
					470,
					414,
					132,
					38,
				})
				expect(card616Compact).toBe(true)
				local _, compact650 = TouchLayout.pcButaiShosaiOf(width, 650, count)
				expect(compact650).toBe(false)
			end
		end
	end
)

test(
	"PC の幅 370〜437 の窓の高さ 726〜765 では、秘計の枚の有無によらず、通常の2段だと固定札が左の省スペース版（8, 338）に落ちるので、省スペースの2段にして詳細の下に通常の固定札（8, 414）を置く（#182 の PM判断 2026-10-28 11:45 で、狭い窓にも同じ決まりを当てたままにした）",
	function()
		-- 上へ寄せた台詞の上端は窓の下から 108 + 96 + 52 = 256。省スペースの2段の下 6（8, 414）の通常の固定札がそれと 6 あけられる
		-- のは高さ 414 + 50 + 6 + 256 = 726 から、通常の2段の下 6（8, 454）なら 766 から
		for count = 0, 3 do
			for _, width in { 370, 400, 420, 437 } do
				local shosai, compact = TouchLayout.pcButaiShosaiOf(width, 740, count)
				expect(shosai and { shosai.x, shosai.y, shosai.width, shosai.height }).toEqual({
					width - 24 - 200,
					PC_SHOSAI_TOP,
					200,
					56 * 2 + 6,
				})
				expect(compact).toBe(true)
				local card, basho, cardCompact = TouchLayout.pcKoteiFudaOf(width, 740, count)
				expect(card and { card.x, card.y, card.width, card.height }).toEqual({ 8, 414, 200, 50 })
				expect(basho).toBe("FreeSpace")
				expect(cardCompact).toBe(false)
			end
			-- 高さの境。725 は通常の2段で、固定札は秘計の知らせの並びの下・詳細の左の省スペース版
			local _, compact725 = TouchLayout.pcButaiShosaiOf(420, 725, count)
			expect(compact725).toBe(false)
			local card725, _, card725Compact = TouchLayout.pcKoteiFudaOf(420, 725, count)
			expect(card725 and { card725.x, card725.y, card725.width, card725.height }).toEqual({ 8, 338, 132, 38 })
			expect(card725Compact).toBe(true)
			for _, height in { 726, 765 } do
				local _, compact = TouchLayout.pcButaiShosaiOf(420, height, count)
				expect(compact).toBe(true)
			end
			local _, compact766 = TouchLayout.pcButaiShosaiOf(420, 766, count)
			expect(compact766).toBe(false)
			local card766, _, card766Compact = TouchLayout.pcKoteiFudaOf(420, 766, count)
			expect(card766 and { card766.x, card766.y }).toEqual({ 8, 454 })
			expect(card766Compact).toBe(false)
			-- 幅の境。438 からは詳細の左（8, 338）に通常の固定札が入るので、通常の2段
			local _, compact438 = TouchLayout.pcButaiShosaiOf(438, 740, count)
			expect(compact438).toBe(false)
			local card438, _, card438Compact = TouchLayout.pcKoteiFudaOf(438, 740, count)
			expect(card438 and { card438.x, card438.y }).toEqual({ 8, 338 })
			expect(card438Compact).toBe(false)
		end
	end
)

test(
	"PC の窓で、通常の2段も置けるのに固定札のために省スペースの2段にするのは、幅 694〜701 と幅 702〜769 の低い窓（秘計の枚を出していなければ高さ 554〜605 と 566〜605、出していれば 616〜649 と 628〜649）、秘計の枚の有無によらず幅 370〜437・高さ 726〜765 と幅 248〜369・高さ 714〜765 の窓だけ（#182 の PM判断 2026-10-28 11:45。幅の境の前後と間の幅で、高さ 450〜800 を1ピクセルごとに確かめる）",
	function()
		local function expected(width: number, height: number, count: number): boolean
			if width >= 248 and width <= 369 then
				return height >= 714 and height <= 765
			elseif width >= 370 and width <= 437 then
				return height >= 726 and height <= 765
			elseif width >= 694 and width <= 701 then
				if count == 0 then
					return height >= 554 and height <= 605
				end
				return height >= 616 and height <= 649
			elseif width >= 702 and width <= 769 then
				if count == 0 then
					return height >= 566 and height <= 605
				end
				return height >= 628 and height <= 649
			end
			return false
		end
		local widths =
			{ 247, 248, 300, 369, 370, 400, 420, 437, 438, 600, 693, 694, 697, 701, 702, 717, 718, 740, 769, 770 }
		for _, width in { 800, 996, 1280, 1920 } do
			table.insert(widths, width)
		end
		local failures = {}
		for count = 0, 3 do
			for _, width in widths do
				for height = 450, 800 do
					local shosai, compact = TouchLayout.pcButaiShosaiOf(width, height, count)
					local forKotei = shosai ~= nil and compact and pcNormalShosaiFits(width, height, count)
					if forKotei ~= expected(width, height, count) then
						table.insert(failures, `{width}x{height} 枚{count}: {forKotei}`)
					end
				end
			end
		end
		expect(failures).toEqual({})
		-- 幅 248〜369 の高さ 714〜725 は、通常の2段だと固定札をどこにも置けず、省スペースの2段の下（8, 414）に省スペース版を置ける
		local card, _, cardCompact = TouchLayout.pcKoteiFudaOf(300, 720, 0)
		expect(card and { card.x, card.y, card.width, card.height }).toEqual({ 8, 414, 132, 38 })
		expect(cardCompact).toBe(true)
		local card740, _, card740Compact = TouchLayout.pcKoteiFudaOf(300, 740, 0)
		expect(card740 and { card740.x, card740.y }).toEqual({ 8, 414 })
		expect(card740Compact).toBe(false)
	end
)

test("PC の狭い窓では、左下の台詞の枠と重なるなら詳細を出さない", function()
	-- 台詞の枠は左から 24〜464、窓の下から 108〜204（#182 の PM判断 2026-10-22 18:46 で左下の枠の上の操作の案内を消し、
	-- 枠の上 12 まで下げた）。低い窓で、詳細の左端（窓の幅 - 224）が台詞の右端から 6 あけられなければ重なる
	expect(TouchLayout.pcButaiShosaiOf(464 + 6 + 224 - 1, 560, 0)).toBe(nil)
	expect(TouchLayout.pcButaiShosaiOf(464 + 6 + 224, 560, 0) ~= nil).toBe(true)
	-- 台詞の上端と省スペースの2段の下端（290 + 118）が 6 あく高さからは、台詞の枠は詳細より下にあるので重ならない
	expect(TouchLayout.pcButaiShosaiOf(464 + 6 + 224 - 1, 408 + 6 + 204, 0) ~= nil).toBe(true)
	expect(TouchLayout.pcButaiShosaiOf(464 + 6 + 224 - 1, 408 + 6 + 204 - 1, 0)).toBe(nil)
	local _, compact = TouchLayout.pcButaiShosaiOf(464 + 6 + 224 - 1, 720, 0)
	expect(compact).toBe(false)
end)

test(
	"タッチの配置の戦況は、縮めた枠がトップバーの空きに入れば空きの中へ寄せる（#182）",
	function()
		-- 844×390 の端末の横画面（安全な範囲 750×332 を想定）。倍率 0.55 で枠の幅は 308、左端 221・右端 529
		local topbar = { height = 58, left = 150, right = 750 }
		expect(TouchLayout.touchJokyoYOf(750, 0.55, topbar)).toBe(6 - 58)
		-- トップバーの高さが違っても、画面の上端からの余白は同じ
		expect(TouchLayout.touchJokyoYOf(750, 0.55, { height = 36, left = 150, right = 750 })).toBe(6 - 36)
		-- 広い端末（932×430、安全な範囲 814）でも同じ
		expect(TouchLayout.touchJokyoYOf(814, 0.6, { height = 58, left = 150, right = 814 })).toBe(6 - 58)
	end
)

test(
	"タッチの配置の戦況は、トップバーの空きが左右どちらかで足りなければトップバーの下のまま（#182）",
	function()
		-- 左の Roblox の操作が広い（枠の左端 221 から 8 あけられない）
		expect(TouchLayout.touchJokyoYOf(750, 0.55, { height = 58, left = 214, right = 750 })).toBe(8 * 0.55)
		expect(TouchLayout.touchJokyoYOf(750, 0.55, { height = 58, left = 213, right = 750 })).toBe(6 - 58)
		-- 右が狭い（枠の右端 529 から 8 あけられない。ノッチの側のずれを引いた値）
		expect(TouchLayout.touchJokyoYOf(750, 0.55, { height = 58, left = 150, right = 536 })).toBe(8 * 0.55)
		expect(TouchLayout.touchJokyoYOf(750, 0.55, { height = 58, left = 150, right = 537 })).toBe(6 - 58)
		-- 空きの右端が安全な範囲の幅を超えていても、幅までで数える
		expect(TouchLayout.touchJokyoYOf(320, 0.55, { height = 58, left = 0, right = 9999 })).toBe(8 * 0.55)
		-- 倍率が大きく枠が広いと入らない（枠は縮めない）
		expect(TouchLayout.touchJokyoYOf(750, 1, { height = 58, left = 150, right = 750 })).toBe(8)
	end
)

test(
	"タッチの配置の戦況は、トップバーの値が無いか高さが無ければトップバーの下のまま（#182）",
	function()
		expect(TouchLayout.touchJokyoYOf(750, 0.55, nil)).toBe(8 * 0.55)
		expect(TouchLayout.touchJokyoYOf(750, 0.55, { height = 0, left = 150, right = 750 })).toBe(8 * 0.55)
		-- トップバーがごく低いときも、今までの位置より下げない
		expect(TouchLayout.touchJokyoYOf(750, 0.55, { height = 2, left = 150, right = 750 })).toBe(4)
	end
)

-- #221 の見比べる画面（安全な範囲の大きさとして計算に渡す）と、スマホかタブレットか
local MIKURABE = {
	{ name = "スマホ 844x390", width = 844, height = 390, sumaho = true, tablet = false },
	{ name = "スマホ 667x375", width = 667, height = 375, sumaho = true, tablet = false },
	{ name = "タブレット 1024x768", width = 1024, height = 768, sumaho = false, tablet = true },
}

test(
	"タブレットの戦況も、スマホ・PC と同じくトップバーの空きへ寄せる（#221。844x390・667x375・1024x768・PC 1280x720）",
	function()
		-- トップバーは高さ 58、左の Roblox の操作の右端を 150（実機では未計測の仮の値）、右は安全な範囲の右端までとする
		for _, gamen in MIKURABE do
			local scale = TouchLayout.scaleOf(gamen.width, gamen.height)
			local bar = { height = 58, left = 150, right = gamen.width }
			local y = TouchLayout.touchJokyoYOf(gamen.width, scale, bar)
			-- 画面の上端から 6（トップバーの空きの中）
			expect(y).toBe(6 - 58)
			-- 縮めた枠は、トップバーの空きの左右の端から 8 以上あけて入る
			local haba = 560 * scale
			local left = (gamen.width - haba) / 2
			if left - 8 < bar.left or left + haba + 8 > bar.right then
				error(`{gamen.name} の戦況（{left}〜{left + haba}）がトップバーの空きに入らない`)
			end
			-- 上へ動くだけ（今までの位置より下げない）
			expect(y <= 8 * scale).toBe(true)
		end
		-- タブレット（倍率 0.914 で枠の幅 512、左端 256）は、左の操作が PC と同じ 208 まであっても入る
		local tabletScale = TouchLayout.scaleOf(1024, 768)
		expect(TouchLayout.touchJokyoYOf(1024, tabletScale, { height = 58, left = 208, right = 1024 })).toBe(6 - 58)
		-- 入らなければ、タブレットも今までどおりトップバーの下（左端 256 から 8 あけられない）
		expect(TouchLayout.touchJokyoYOf(1024, tabletScale, { height = 58, left = 249, right = 1024 })).toBe(
			8 * tabletScale
		)
		expect(TouchLayout.touchJokyoYOf(1024, tabletScale, { height = 58, left = 248, right = 1024 })).toBe(6 - 58)
		-- 667x375（枠の左端 169.4）は、左の操作の右端が 161 までなら入り、PC と同じ 208 では入らない
		local sumahoScale = TouchLayout.scaleOf(667, 375)
		expect(TouchLayout.touchJokyoYOf(667, sumahoScale, { height = 58, left = 161, right = 667 })).toBe(6 - 58)
		expect(TouchLayout.touchJokyoYOf(667, sumahoScale, { height = 58, left = 208, right = 667 })).toBe(
			8 * sumahoScale
		)
		-- PC（1280x720 の窓。安全な範囲は 1280x662）も画面の上端から 6
		local pcBar = { height = 58, left = 208, right = 1280 }
		expect(TouchLayout.pcJokyoYOf(1280, pcBar)).toBe(6 - 58)
		expect((1280 - 560) / 2 >= pcBar.left).toBe(true)
	end
)

test(
	"タッチの配置の撃破数は、PC の形を左上の空けてある範囲に収まる大きさへ詰め、操作ボタン・ミニマップ・トップバーと重ならない（#221）",
	function()
		local p = Config.TouchControls
		local place = TouchLayout.touchGekihasuOf()
		-- 枠は PC の形（280x96）の縦横の比のまま、空けてある範囲（240x72）の高さに合わせた 0.75 倍（210x72）。位置は範囲の左上
		expect(place.scale).toBe(0.75)
		expect(place.rect).toEqual({ x = p.Margin, y = 8, width = 210, height = 72 })
		expect(place.rect.width / place.rect.height).toBe(GekihaEnshutsu.PC_WAKU_WIDTH / GekihaEnshutsu.PC_WAKU_HEIGHT)
		expect(place.rect.width).toBe(GekihaEnshutsu.PC_WAKU_WIDTH * place.scale)
		-- PC の右下（右上に置けない窓）と同じ式の倍率
		local migishita = TouchLayout.pcGekihasuOf(960, 640, { height = 58, left = 208, right = 960 })
		expect(migishita.migiue).toBe(false)
		expect(migishita.scale).toBe(place.scale)
		-- 空けてある範囲（ほかの部品が避ける範囲）は変えない
		expect(TouchLayout.gekihasuOf()).toEqual({ x = p.Margin, y = 8, width = 240, height = 72 })
		local gamen: { { name: string, width: number, height: number, sumaho: boolean, tablet: boolean } } =
			table.clone(MIKURABE)
		for _, device in DEVICES do
			local sumaho = math.min(device.width, device.height) < Config.SmallScreen.SumahoShortSide
			table.insert(gamen, {
				name = device.name,
				width = device.width,
				height = device.height,
				sumaho = sumaho,
				tablet = not sumaho,
			})
		end
		for _, each in gamen do
			local layout = TouchLayout.compute(each.width, each.height, nil, each.sumaho, each.tablet)
			local screens = TouchLayout.screensOf(layout.width, layout.height, nil, layout.scale)
			local r = place.rect
			-- 空けてある範囲の中
			local slot = screens.Gekihasu
			expect(r.x >= slot.x and r.y >= slot.y).toBe(true)
			expect(r.x + r.width <= slot.x + slot.width and r.y + r.height <= slot.y + slot.height).toBe(true)
			-- トップバーの下（安全な範囲の中）で、画面の左の余白を守る
			expect(r.y >= 0 and r.x >= p.Margin).toBe(true)
			-- 操作ボタン（攻撃・チャージ・ガード・奥義・秘計の枚）とは Gap 以上あける。すぐ下の秘計の枚との間は Gap のまま
			for _, button in buttonsOf(layout) do
				if TouchLayout.overlaps(r, button.rect, p.Gap - 1e-6) then
					error(`{each.name} で撃破数が {button.name} に Gap より近い`)
				end
			end
			expect(layout.hikei[1].y - (r.y + r.height)).toBe(p.Gap)
			-- ジャンプボタン・ミニマップ・上部の戦況・秘計の知らせとも重ならない
			for name, other in
				{
					Jump = layout.jump,
					Minimap = screens.Minimap,
					BattleStatus = screens.BattleStatus,
					HikeiNotice = layout.hikeiNotice,
				}
			do
				if TouchLayout.overlaps(r, other) then
					error(`{each.name} で撃破数が {name} に重なる`)
				end
			end
		end
	end
)

test(
	"PC の撃破数（1280x720 の窓）は、トップバーの空きの中で、上部の戦況・ミニマップ・Roblox の操作と重ならない（#221 の見比べ）",
	function()
		-- 1280x720 の窓の安全な範囲は 1280x662（トップバー 58）
		local bar = { height = 58, left = 208, right = 1280 }
		local place = TouchLayout.pcGekihasuOf(1280, 662, bar)
		local screens = TouchLayout.pcScreensOf(1280, 662, 3, bar)
		expect(place.migiue).toBe(true)
		expect(place.scale).toBe(1)
		expect(place.rect).toEqual({ x = 976, y = 6 - 58, width = 280, height = 96 })
		-- トップバーの空きの横の範囲の中（Roblox の操作に掛からない）
		expect(place.rect.x >= bar.left and place.rect.x + place.rect.width <= bar.right).toBe(true)
		expect(TouchLayout.overlaps(place.rect, screens.BattleStatus, 10 - 1e-6)).toBe(false)
		expect(TouchLayout.overlaps(place.rect, screens.Minimap)).toBe(false)
		expect(screens.BattleStatus).toEqual({ x = 360, y = 6 - 58, width = 560, height = 68 })
	end
)

test(
	"PC のどの大きさの窓でも、詳細は置けたら画面に収まり、ほかの PC の部品と重ならない",
	function()
		local failures = {}
		for count = 0, 3 do
			for width = 640, 2600, 40 do
				for height = 360, 1200, 10 do
					local shosai = TouchLayout.pcButaiShosaiOf(width, height, count)
					if not shosai then
						continue
					end
					if shosai.x < 0 or shosai.y + shosai.height > height then
						table.insert(failures, `{width}x{height} 枚{count}: 画面からはみ出す`)
					end
					for name, screen in TouchLayout.pcScreensOf(width, height, count) do
						if TouchLayout.overlaps(shosai, screen, 6 - 1e-6) then
							table.insert(failures, `{width}x{height} 枚{count}: {name} と重なる`)
						end
					end
				end
			end
		end
		expect(failures).toEqual({})
	end
)

test(
	"PC の秘計の枚の並びは、持ち込みの数だけ右下の撃破数の上に右寄せで並べる",
	function()
		expect(TouchLayout.pcScreensOf(1280, 720, 0).Hikei).toBe(nil)
		local one = TouchLayout.pcScreensOf(1280, 720, 1).Hikei
		local three = TouchLayout.pcScreensOf(1280, 720, 3).Hikei
		if not one or not three then
			error("秘計の枚の並びが無い")
		end
		expect(one.x + one.width).toBe(1280 - 24)
		expect(one.width).toBe(112)
		expect(three.width).toBe(112 * 3 + 6 * 2)
		expect(three.y).toBe(720 - 82)
		-- 持ち込みの上限（3）より多い数を渡しても、3枚ぶんにする
		local many = TouchLayout.pcScreensOf(1280, 720, 5).Hikei
		expect(many and many.width).toBe(three.width)
	end
)

-- 中にいる拠点の固定札の大きさ（PC では縮めない）と、PC での間
local KOTEI_WIDTH, KOTEI_HEIGHT = 200, 50
-- 省スペース版の固定札の大きさ（縮める前。LabelSentakuController の KOTEI_COMPACT_WIDTH・KOTEI_COMPACT_HEIGHT）
local KOTEI_COMPACT_WIDTH, KOTEI_COMPACT_HEIGHT = 132, 38
local PC_KOTEI_GAP = Config.LabelSentaku.KoteiGap
-- 再出撃の保護の間に、左下の HUD の上の台詞を上へ寄せる高さ（HUDController の保護の表示の高さ 46 と間 6）
local HUD_LIFT = 46 + 6

-- 再出撃の保護の表示（左下の枠の上に 6 あけて出す 300x46）
local function hogoOf(status: TouchLayout.Rect): TouchLayout.Rect
	return { x = status.x, y = status.y - 6 - 46, width = 300, height = 46 }
end

local function liftedOf(r: TouchLayout.Rect): TouchLayout.Rect
	return { x = r.x, y = r.y - HUD_LIFT, width = r.width, height = r.height }
end

-- PC の窓で、固定札が避ける部品（PC の部品、上へ寄せた台詞、保護の表示、置ける窓の詳細）
local function pcAvoidedOf(width: number, height: number, count: number): { { name: string, rect: TouchLayout.Rect } }
	local screens = TouchLayout.pcScreensOf(width, height, count)
	local list = {}
	for name, rect in screens do
		table.insert(list, { name = name, rect = rect })
	end
	table.insert(list, { name = "LiftedSerifu", rect = liftedOf(screens.Serifu) })
	table.insert(list, { name = "Hogo", rect = hogoOf(screens.Status) })
	local shosai = TouchLayout.pcButaiShosaiOf(width, height, count)
	if shosai then
		table.insert(list, { name = "ButaiShosai", rect = shosai })
	end
	return list
end

test(
	"PC の窓では、固定札を戦況の真下の中央に置き、秘計の知らせの列と重なる窓では戦況の左端にそろえ、狭い窓では左端に寄せる",
	function()
		-- 窓の大きさ・秘計の枚の数・再出撃の保護で寄せる高さごとの、置き場所と左上の位置
		local cases = {
			{ 1920, 1080, "BelowStatus", 860, 82 },
			{ 1366, 768, "BelowStatus", 583, 82 },
			{ 1280, 720, "BelowStatusLeft", 360, 82 },
			{ 1100, 600, "BelowStatusLeft", 270, 82 },
			{ 900, 500, "TopLeft", 24, 82 },
		}
		for _, case in cases do
			for count = 0, 3 do
				for _, lift in { 0, HUD_LIFT } do
					local rect, basho = TouchLayout.pcKoteiFudaOf(case[1], case[2], count, lift)
					if not rect then
						error(`{case[1]}x{case[2]} 枚{count} 寄せ{lift}: 置けない`)
					end
					expect(basho).toBe(case[3])
					expect({ rect.x, rect.y, rect.width, rect.height }).toEqual({
						case[4],
						case[5],
						KOTEI_WIDTH,
						KOTEI_HEIGHT,
					})
				end
			end
		end
		-- 省いたときは、保護の間に寄せた位置も避ける
		expect(select(2, TouchLayout.pcKoteiFudaOf(1280, 720, 3))).toBe("BelowStatusLeft")
	end
)

test(
	"PC の低い窓では、再出撃の保護の間に上へ寄せた台詞も避けて、置き場所を保護の有無で変えない",
	function()
		-- 高さ 380 の窓では、上へ寄せた台詞（窓の下から 108 + 96 + 52 = 256 が上端）が戦況の真下の固定札に近づくので、
		-- 戦況の右に置く
		expect(select(2, TouchLayout.pcKoteiFudaOf(1280, 380, 0, 0))).toBe("BelowStatusLeft")
		local rect, basho = TouchLayout.pcKoteiFudaOf(1280, 380, 0)
		-- 右上（戦況の右）は撃破数の枠が使うので、空いた場所へ置く（#182）
		expect(basho).toBe("FreeSpace")
		expect(rect ~= nil).toBe(true)
		-- 境目は、寄せた台詞の上端（窓の下から 256）と固定札の下端（82 + 50）の間が 6 になる高さ
		expect(select(2, TouchLayout.pcKoteiFudaOf(1280, 82 + 50 + 6 + 256, 0))).toBe("BelowStatusLeft")
		expect(select(2, TouchLayout.pcKoteiFudaOf(1280, 82 + 50 + 6 + 256 - 1, 0))).toBe("FreeSpace")
	end
)

test("PC の狭い窓では、定位置の外の空き領域にも固定札を置ける", function()
	-- 左端の固定札（24〜224）と、秘計の知らせの列の左端（窓の幅 - 556）の間が 6 あけられる幅まで
	expect(select(2, TouchLayout.pcKoteiFudaOf(786, 600, 0))).toBe("TopLeft")
	for _, width in { 780, 785 } do
		for count = 0, 3 do
			local card, basho, compact = TouchLayout.pcKoteiFudaOf(width, 600, count)
			expect(basho).toBe("FreeSpace")
			expect(compact).toBe(false)
			expect(card and { card.width, card.height }).toEqual({ 200, 50 })
		end
	end
	expect(TouchLayout.pcKoteiFudaOf(640, 360, 3)).toBe(nil)
end)

test(
	"PC の窓で通常の固定札を置けないときは、縮めない省スペース版を同じ順で試す",
	function()
		-- 窓の大きさ、置き場所、左上の位置
		local cases = {
			-- 760x460 は、秘計の枚が無ければミニマップの下の空きに通常の固定札が入る（#354 で撃破の表示の上の帯を無くした）
			{ 760, 440, "TopLeft", 24, 82 },
			{ 900, 380, "TopRight", 900 - 24 - 132, 8 },
		}
		for _, case in cases do
			for count = 0, 3 do
				local rect, basho, compact = TouchLayout.pcKoteiFudaOf(case[1], case[2], count)
				expect(compact).toBe(true)
				expect(basho).toBe(case[3])
				expect(rect and { rect.x, rect.y, rect.width, rect.height }).toEqual({ case[4], case[5], 132, 38 })
			end
		end
		-- 省スペース版も置けない窓では出さない（3つ目の返り値も false）
		expect(select(3, TouchLayout.pcKoteiFudaOf(640, 360, 3))).toBe(false)
	end
)

test(
	"PC のどの大きさの窓でも、固定札は置けたら画面に収まり、ほかの部品・寄せた台詞・保護の表示・詳細と間をあける",
	function()
		local failures = {}
		for count = 0, 3 do
			for width = 640, 2600, 40 do
				for height = 360, 1200, 10 do
					local rect = TouchLayout.pcKoteiFudaOf(width, height, count)
					if not rect then
						continue
					end
					if
						rect.x < Config.SmallScreen.Margin
						or rect.y < 0
						or rect.x + rect.width > width - Config.SmallScreen.Margin
						or rect.y + rect.height > height - Config.SmallScreen.Margin
					then
						table.insert(failures, `{width}x{height} 枚{count}: 画面からはみ出す`)
					end
					for _, avoided in pcAvoidedOf(width, height, count) do
						if TouchLayout.overlaps(rect, avoided.rect, PC_KOTEI_GAP - 1e-6) then
							table.insert(failures, `{width}x{height} 枚{count}: {avoided.name} と重なる`)
						end
					end
				end
			end
		end
		expect(failures).toEqual({})
	end
)

test(
	"PC の窓では、固定札の5つの定位置候補は見ている味方部隊の詳細から離れていて、詳細のせいで置き場所が変わる窓は無い",
	function()
		local failures = {}
		for count = 0, 3 do
			for width = 640, 2600, 40 do
				for height = 360, 1200, 10 do
					local shosai = TouchLayout.pcButaiShosaiOf(width, height, count)
					if not shosai then
						continue
					end
					local candidates =
						TouchLayout.koteiFudaCandidatesOf(width, height, KOTEI_WIDTH, KOTEI_HEIGHT, 24, PC_KOTEI_GAP)
					for _, candidate in candidates do
						if TouchLayout.overlaps(candidate.rect, shosai, PC_KOTEI_GAP - 1e-6) then
							table.insert(failures, `{width}x{height} 枚{count}: {candidate.basho}`)
						end
					end
				end
			end
		end
		expect(failures).toEqual({})
	end
)

-- タッチの配置で、固定札が避ける部品（ボタン・ジャンプボタン・台詞と上へ寄せた台詞・保護の表示・ほかの部品・詳細・
-- 移動のサムスティックの範囲。サムスティックの範囲は通常の固定札も省スペース版も避ける。#180 の PM判断 10/20 朝）
local function touchAvoidedOf(layout: TouchLayout.Layout): { { name: string, rect: TouchLayout.Rect } }
	local list = {
		{ name = "Thumbstick", rect = TouchLayout.thumbstickOf(layout.width, layout.height) },
		{ name = "Jump", rect = layout.jump },
		{ name = "Attack", rect = layout.attack },
		{ name = "ChargeKogeki", rect = layout.chargeKogeki },
		{ name = "Guard", rect = layout.guard },
		{ name = "Ougi", rect = layout.ougi },
		{ name = "Serifu", rect = layout.serifu },
		{ name = "LiftedSerifu", rect = liftedOf(layout.serifu) },
	}
	for slot, rect in layout.hikei do
		table.insert(list, { name = `Hikei{slot}`, rect = rect })
	end
	local screens = TouchLayout.screensOf(layout.width, layout.height, nil, layout.scale)
	for name, rect in screens do
		table.insert(list, { name = name, rect = rect })
	end
	table.insert(list, { name = "Hogo", rect = hogoOf(screens.Status) })
	local shosai = layout.butaiShosai
	if shosai then
		table.insert(list, { name = "ButaiShosai", rect = shosai })
	end
	return list
end

test(
	"スマホでは固定札を移動のサムスティックの範囲から離し、定位置に置けなければ空き領域を探し、通常の固定札を置けなければ省スペース版にする",
	function()
		local gap = Config.TouchControls.Gap - 1e-6
		local minText = Config.SmallScreen.MinTextSize
		-- 置き場所・省スペース版か・左上の位置（実際の画面のピクセル）。下の段の真ん中（BottomCenter）の通常の固定札は、
		-- どのスマホでもサムスティックの範囲に重なるので使わない。スマホの判断を渡さない配置では、通常攻撃の上のガードが
		-- 詳細の2段の場所を使って詳細を置かないので（#144 の PM判断 2026-11-12）、秘計の知らせの下の空きに通常の固定札を置く
		-- （前は詳細の2段がその空きを使い、iPhone SE は省スペース版を下の段の真ん中に置いた。実際のスマホは省スペース版だけ）
		local expected = {
			["iPhone SE"] = { "FreeSpace", false, 350.1, 100.7 },
			["小さい Android"] = { "FreeSpace", false, 349.3, 98.4 },
			["iPhone 14（ノッチとホームバーを除く）"] = { "FreeSpace", false, 349.8, 99.8 },
			["iPhone 15 Pro Max（ノッチとホームバーを除く）"] = { "FreeSpace", false, 352.1, 105.8 },
			["横長の Android"] = { "FreeSpace", false, 226.5, 41.5 },
			["iPhone SE（第1世代）"] = { "FreeSpace", true, 232.1, 206.3 },
		}
		for _, phone in PHONES do
			local layout = TouchLayout.compute(phone.width, phone.height)
			local rect = layout.koteiFuda
			if not rect then
				error(`{phone.name}: 固定札を置けない`)
			end
			local case = expected[phone.name]
			expect(layout.koteiFudaBasho).toBe(case[1])
			expect(layout.koteiFudaCompact).toBe(case[2])
			local s = layout.scale
			expect(rect.x * s).toBeNear(case[3], 0.05)
			expect(rect.y * s).toBeNear(case[4], 0.05)
			if TouchLayout.overlaps(rect, TouchLayout.thumbstickOf(layout.width, layout.height), gap) then
				error(`{phone.name}: サムスティックの範囲と重なる`)
			end
			-- 固定札の一番小さい文字は 14（Ui.TextSize.Small）
			local text = 14 * layout.koteiFudaScale
			if text < minText - 1e-9 then
				error(`{phone.name}: 固定札の文字は {text} ピクセル`)
			end
			expect(layout.scale < layout.koteiFudaScale).toBe(true)
		end
		local fallback = TouchLayout.compute(667, 375)
		expect(fallback.koteiFuda ~= nil).toBe(true)
		expect(fallback.koteiFudaBasho).toBe("FreeSpace")
		expect(fallback.koteiFudaCompact).toBe(false)
		-- 通常の固定札の空き領域が無い画面でも、操作ボタンや台詞を隠して押し込まず、省スペース版にする
		expect(TouchLayout.compute(567, 260).koteiFudaCompact).toBe(true)
	end
)

test(
	"667x317 では、下の段の真ん中の通常の固定札がサムスティックの範囲に重なるので、範囲の外の空き領域に置き、スマホの小さい画面では省スペース版を下の段の真ん中の範囲の外に置く",
	function()
		local layout = TouchLayout.compute(667, 317)
		local s = layout.scale
		local thumbstick = TouchLayout.thumbstickOf(layout.width, layout.height)
		local ratio = layout.koteiFudaScale / s
		local bottomCenter: TouchLayout.Rect? = nil
		for _, candidate in
			TouchLayout.koteiFudaCandidatesOf(
				layout.width,
				layout.height,
				KOTEI_WIDTH * ratio,
				KOTEI_HEIGHT * ratio,
				Config.TouchControls.Margin,
				Config.TouchControls.Gap
			)
		do
			if candidate.basho == "BottomCenter" then
				bottomCenter = candidate.rect
			end
		end
		if not bottomCenter then
			error("下の段の真ん中の候補が無い")
		end
		-- 下の段の真ん中に置くと、左端（実際の画面で 247.8）がサムスティックの範囲の右端（266.8）より約 19 左に入る
		expect(bottomCenter.x * s).toBeNear(247.8, 0.05)
		expect((thumbstick.x + thumbstick.width) * s).toBeNear(266.8, 0.05)
		expect(TouchLayout.overlaps(bottomCenter, thumbstick)).toBe(true)
		-- スマホの判断を渡さない配置では、詳細の2段を置かないので（通常攻撃の上のガードがその場所を使う。#144 の PM判断
		-- 2026-11-12）、範囲の外の空き領域に通常の固定札を置く
		local rect = layout.koteiFuda
		if not rect then
			error("固定札を置けない")
		end
		expect(layout.butaiShosai).toBe(nil)
		expect(layout.koteiFudaBasho).toBe("FreeSpace")
		expect(layout.koteiFudaCompact).toBe(false)
		expect(rect.width * s).toBeNear(KOTEI_WIDTH * layout.koteiFudaScale)
		expect(TouchLayout.overlaps(rect, thumbstick, Config.TouchControls.Gap - 1e-6)).toBe(false)
		-- スマホの小さい画面（実際のスマホ）は通常の固定札を試さず、省スペース版を下の段の真ん中の範囲の外に置く（前と同じ場所）
		local sumaho = TouchLayout.compute(667, 317, nil, true)
		local compact = sumaho.koteiFuda
		if not compact then
			error("スマホの小さい画面の固定札を置けない")
		end
		expect(sumaho.koteiFudaBasho).toBe("BottomCenter")
		expect(sumaho.koteiFudaCompact).toBe(true)
		expect(compact.x * s).toBeNear(276.9, 0.05)
		expect(compact.y * s).toBeNear(272.5, 0.05)
		expect(compact.width * s).toBeNear(KOTEI_COMPACT_WIDTH * sumaho.koteiFudaScale)
		expect(TouchLayout.overlaps(compact, thumbstick, Config.TouchControls.Gap - 1e-6)).toBe(false)
	end
)

test(
	"サムスティックの範囲と離れていた固定札の置き場所は変えない（667x375・560x240・567x261・タブレット）",
	function()
		-- 画面の大きさ、置き場所、省スペース版か、左上の位置（実際の画面のピクセル）。#180 の 10/19・10/20 朝の値
		-- （667x375 は、通常攻撃の上のガードが詳細の2段の場所を使って詳細を置かないので、秘計の知らせの下の空きに通常の
		-- 固定札を置く。前は詳細の2段の下の 217.6。#144 の PM判断 2026-11-12）
		local cases = {
			{ 667, 375, "FreeSpace", false, 353.4, 109.4 },
			{ 560, 240, "FreeSpace", true, 228.5, 193.3 },
			{ 567, 261, "FreeSpace", true, 231.7, 205.5 },
			{ 1179, 761, "TopRight", false, 955, 8 },
		}
		for _, case in cases do
			local layout = TouchLayout.compute(case[1], case[2])
			local rect = layout.koteiFuda
			if not rect then
				error(`{case[1]}x{case[2]}: 固定札を置けない`)
			end
			expect(layout.koteiFudaBasho).toBe(case[3])
			expect(layout.koteiFudaCompact).toBe(case[4])
			expect(rect.x * layout.scale).toBeNear(case[5], 0.05)
			expect(rect.y * layout.scale).toBeNear(case[6], 0.05)
		end
	end
)

test(
	"通常の固定札を置けない一番低いスマホの横画面では、省スペース版を下の段の真ん中の空きに、読める大きさで置く",
	function()
		local minText = Config.SmallScreen.MinTextSize
		-- 画面の大きさと、省スペース版の左上の位置（実際の画面のピクセル）
		local cases = {
			{ 560, 240, 228.5, 193.3 },
			{ 567, 261, 231.7, 205.5 },
			{ 568, 262, 232.1, 206.3 },
		}
		for _, case in cases do
			local layout = TouchLayout.compute(case[1], case[2])
			local rect = layout.koteiFuda
			if not rect then
				error(`{case[1]}x{case[2]}: 省スペース版も置けない`)
			end
			expect(layout.koteiFudaCompact).toBe(true)
			expect(layout.koteiFudaBasho).toBe("FreeSpace")
			local s = layout.scale
			expect(rect.x * s).toBeNear(case[3], 0.05)
			expect(rect.y * s).toBeNear(case[4], 0.05)
			-- 大きさは、読める下限で止めた倍率（1行目と2行目の一番小さい文字 14 が 12 ピクセル）で縮めた省スペース版
			expect(rect.width * s).toBeNear(KOTEI_COMPACT_WIDTH * layout.koteiFudaScale)
			expect(rect.height * s).toBeNear(KOTEI_COMPACT_HEIGHT * layout.koteiFudaScale)
			if 14 * layout.koteiFudaScale < minText - 1e-9 then
				error(`{case[1]}x{case[2]}: 文字が読める下限より小さい`)
			end
			-- 左下の体力の枠より右、チャージ攻撃のボタンより左（下の段の真ん中）
			local status = TouchLayout.screensOf(layout.width, layout.height, nil, s).Status
			expect(rect.x > status.x + status.width).toBe(true)
			expect(rect.x + rect.width < layout.chargeKogeki.x).toBe(true)
		end
	end
)

test(
	"省スペース版の固定札は、通常の固定札を置ける画面では使わず、置いたら移動のサムスティックの範囲にも重ならない",
	function()
		local gap = Config.TouchControls.Gap - 1e-6
		local failures = {}
		local compactCount = 0
		for width = 560, 2600, 20 do
			for height = 240, 1100, 10 do
				if width < height then
					continue
				end
				local layout = TouchLayout.compute(width, height)
				local rect = layout.koteiFuda
				if not rect or not layout.koteiFudaCompact then
					continue
				end
				compactCount += 1
				local ratio = layout.koteiFudaScale / layout.scale
				expect(rect.width).toBeNear(KOTEI_COMPACT_WIDTH * ratio)
				local thumbstick = TouchLayout.thumbstickOf(layout.width, layout.height)
				if TouchLayout.overlaps(rect, thumbstick, gap) then
					table.insert(failures, `{width}x{height}: サムスティックの範囲と重なる`)
				end
				-- 通常の大きさの固定札は、5つの定位置のどれにも置けない（置けるなら通常の固定札を選んでいる）
				local obstacles = touchAvoidedOf(layout)
				for _, candidate in
					TouchLayout.koteiFudaCandidatesOf(
						layout.width,
						layout.height,
						KOTEI_WIDTH * ratio,
						KOTEI_HEIGHT * ratio,
						Config.TouchControls.Margin,
						Config.TouchControls.Gap
					)
				do
					local r = candidate.rect
					local inside = r.x >= Config.TouchControls.Margin
						and r.y >= 0
						and r.x + r.width <= layout.width - Config.TouchControls.Margin
						and r.y + r.height <= layout.height - Config.TouchControls.Margin
					local free = inside
					for _, avoided in obstacles do
						if TouchLayout.overlaps(r, avoided.rect, gap) then
							free = false
						end
					end
					if free then
						table.insert(failures, `{width}x{height}: 通常の固定札を {candidate.basho} に置ける`)
					end
				end
			end
		end
		expect(failures).toEqual({})
		-- 走査の中に、省スペース版を使う画面がある
		expect(compactCount > 0).toBe(true)
	end
)

test(
	"タブレットと大きい画面では、固定札をほかの部品と同じ倍率で、戦況の右か戦況の真下の中央に置く",
	function()
		local cases = {
			{ 1024, 710, "TopRight" },
			{ 1024, 768, "TopRight" },
			{ 1133, 666, "TopRight" },
			{ 1280, 742, "TopRight" },
			{ 1366, 966, "BelowStatus" },
			{ 1920, 1022, "BelowStatus" },
		}
		for _, case in cases do
			local layout = TouchLayout.compute(case[1], case[2])
			expect(layout.koteiFudaBasho).toBe(case[3])
			expect(layout.koteiFudaScale).toBe(layout.scale)
			local rect = layout.koteiFuda
			expect(rect and { rect.width, rect.height }).toEqual({ KOTEI_WIDTH, KOTEI_HEIGHT })
		end
	end
)

test(
	"横画面のどの大きさでも、固定札は置けたら収まり、読める大きさで、ボタン・台詞（上へ寄せた位置も）・保護の表示・ほかの部品・詳細・サムスティックの範囲と重ならない",
	function()
		local gap = Config.TouchControls.Gap - 1e-6
		local minText = Config.SmallScreen.MinTextSize
		local failures = {}
		for width = 560, 2600, 40 do
			for height = 240, 1100, 20 do
				if width < height then
					continue
				end
				local layout = TouchLayout.compute(width, height)
				local rect = layout.koteiFuda
				if not rect then
					continue
				end
				if
					rect.x < 0
					or rect.y < 0
					or rect.x + rect.width > layout.width
					or rect.y + rect.height > layout.height
				then
					table.insert(failures, `{width}x{height}: 画面からはみ出す`)
				end
				if 14 * layout.koteiFudaScale < minText - 1e-9 then
					table.insert(failures, `{width}x{height}: 文字が読める下限より小さい`)
				end
				for _, avoided in touchAvoidedOf(layout) do
					if TouchLayout.overlaps(rect, avoided.rect, gap) then
						table.insert(failures, `{width}x{height}: {avoided.name} と重なる`)
					end
				end
			end
		end
		expect(failures).toEqual({})
	end
)

test(
	"タッチの配置では、固定札の5つの定位置候補は見ている味方部隊の詳細から離れていて、詳細のせいで置き場所が変わる画面は無い",
	function()
		local p = Config.TouchControls
		local failures = {}
		for width = 560, 2600, 40 do
			for height = 240, 1100, 20 do
				if width < height then
					continue
				end
				local layout = TouchLayout.compute(width, height)
				local shosai = layout.butaiShosai
				if not shosai then
					continue
				end
				local ratio = layout.koteiFudaScale / layout.scale
				local candidates = TouchLayout.koteiFudaCandidatesOf(
					layout.width,
					layout.height,
					KOTEI_WIDTH * ratio,
					KOTEI_HEIGHT * ratio,
					p.Margin,
					p.Gap
				)
				for _, candidate in candidates do
					if TouchLayout.overlaps(candidate.rect, shosai, p.Gap - 1e-6) then
						table.insert(failures, `{width}x{height}: {candidate.basho}`)
					end
				end
			end
		end
		expect(failures).toEqual({})
	end
)

-- 2つの範囲が同じか（無いときはどちらも無い）
local function sameRect(a: TouchLayout.Rect?, b: TouchLayout.Rect?): boolean
	if a == nil or b == nil then
		return a == b
	end
	return a.x == b.x and a.y == b.y and a.width == b.width and a.height == b.height
end

test(
	"スマホの小さい画面では、置ける画面でも詳細の2段を置かず、ボタン・台詞・秘計の知らせ・倍率は詳細を置くときのまま（#119 の PM判断 2026-10-24 13:41）",
	function()
		local failures = {}
		for width = 560, 2600, 40 do
			for height = 240, 1100, 20 do
				if width < height then
					continue
				end
				local before = TouchLayout.compute(width, height)
				local after = TouchLayout.compute(width, height, nil, true)
				if after.butaiShosai ~= nil or after.butaiShosaiCompact then
					table.insert(failures, `{width}x{height}: 詳細を置いた`)
				end
				local same = after.scale == before.scale
					and after.fits == before.fits
					and after.serifuScale == before.serifuScale
					and after.hikeiNoticeScale == before.hikeiNoticeScale
					and sameRect(after.jump, before.jump)
					and sameRect(after.attack, before.attack)
					and sameRect(after.chargeKogeki, before.chargeKogeki)
					and sameRect(after.guard, before.guard)
					and sameRect(after.ougi, before.ougi)
					and sameRect(after.serifu, before.serifu)
					and sameRect(after.hikeiNotice, before.hikeiNotice)
				for slot, rect in before.hikei do
					same = same and sameRect(after.hikei[slot], rect)
				end
				if not same then
					table.insert(failures, `{width}x{height}: ほかの部品が動いた`)
				end
			end
		end
		expect(failures).toEqual({})
		-- 渡さないとき（タブレットと PC。スマホの小さい画面でない）は今までどおり置く
		expect(TouchLayout.compute(1024, 710).butaiShosai ~= nil).toBe(true)
		expect(TouchLayout.compute(1100, 550, nil, false).butaiShosai ~= nil).toBe(true)
	end
)

test(
	"スマホの小さい画面では、固定札を省スペース版だけで置き（空いた場所を大きい札で埋めない）、出さない詳細の2段の場所は障害物にせず、ボタン・台詞・サムスティックの範囲などとは今までどおり離す（#119 の PM判断 2026-10-24 15:45）",
	function()
		local gap = Config.TouchControls.Gap - 1e-6
		-- 置き場所・左上の位置（実際の画面のピクセル）。どれも省スペース版（866d584 では詳細の2段の空きに通常の固定札を置いた）。
		-- iPhone SE と小さい Android は詳細の2段があったときと同じ下の段の真ん中、iPhone 15 Pro Max と画面全体の 844x390・
		-- 932x430 は戦況の右（画面の右上。ミニマップの上）、iPhone 14 と横長の Android は戦況の真下の左端にそろえた位置
		local expected = {
			["iPhone SE"] = { "BottomCenter", 276.9, 272.5 },
			["小さい Android"] = { "BottomCenter", 263.4, 258.1 },
			["iPhone 14（ノッチとホームバーを除く）"] = { "BelowStatusLeft", 238.9, 42.8 },
			["iPhone 15 Pro Max（ノッチとホームバーを除く）"] = { "TopRight", 687.7, 4.4 },
			["横長の Android"] = { "BelowStatusLeft", 267.9, 41.5 },
			["iPhone SE（第1世代）"] = { "FreeSpace", 232.1, 206.3 },
			["iPhone 14 の横画面の全体"] = { "TopRight", 716.2, 4.9 },
			["iPhone 15 Pro Max の横画面の全体"] = { "TopRight", 802.7, 5.4 },
			["iPhone 14（左右のノッチを除く）"] = { "TopRight", 622.2, 4.9 },
		}
		local phones = table.clone(PHONES)
		table.insert(phones, { name = "iPhone 14 の横画面の全体", width = 844, height = 390 })
		table.insert(phones, { name = "iPhone 15 Pro Max の横画面の全体", width = 932, height = 430 })
		table.insert(phones, { name = "iPhone 14（左右のノッチを除く）", width = 750, height = 390 })
		for _, phone in phones do
			local layout = TouchLayout.compute(phone.width, phone.height, nil, true)
			local rect = layout.koteiFuda
			if not rect then
				error(`{phone.name}: 固定札を置けない`)
			end
			local case = expected[phone.name]
			expect(layout.koteiFudaBasho).toBe(case[1])
			expect(layout.koteiFudaCompact).toBe(true)
			expect(rect.x * layout.scale).toBeNear(case[2], 0.05)
			expect(rect.y * layout.scale).toBeNear(case[3], 0.05)
			-- 実際の画面での大きさは、省スペース版を読める下限で止めた倍率で縮めた大きさ
			expect(rect.width * layout.scale).toBeNear(KOTEI_COMPACT_WIDTH * layout.koteiFudaScale, 1e-6)
			expect(rect.height * layout.scale).toBeNear(KOTEI_COMPACT_HEIGHT * layout.koteiFudaScale, 1e-6)
		end
		-- 横画面のどの大きさでも、スマホの小さい画面の固定札は省スペース版で、置けない画面は無い（通常の固定札を試さなくても
		-- 消えない）。今までどおり、ボタン・台詞（上へ寄せた位置も）・保護の表示・ほかの部品・サムスティックの範囲とは離す
		local failures = {}
		for width = 560, 2600, 40 do
			for height = 240, 1100, 20 do
				if width < height then
					continue
				end
				local layout = TouchLayout.compute(width, height, nil, true)
				local rect = layout.koteiFuda
				if not rect then
					table.insert(failures, `{width}x{height}: 固定札を置けない`)
					continue
				end
				if not layout.koteiFudaCompact then
					table.insert(failures, `{width}x{height}: 通常の固定札にした`)
				end
				for _, avoided in touchAvoidedOf(layout) do
					if TouchLayout.overlaps(rect, avoided.rect, gap) then
						table.insert(failures, `{width}x{height}: {avoided.name} と重なる`)
					end
				end
			end
		end
		expect(failures).toEqual({})
		-- スマホの小さい画面でない（タブレット）なら、通常の固定札を置ける画面では今までどおり通常の固定札
		for _, size in { { 900, 700 }, { 1024, 768 }, { 1280, 800 } } do
			local layout = TouchLayout.compute(size[1], size[2])
			expect(layout.koteiFuda ~= nil).toBe(true)
			expect(layout.koteiFudaCompact).toBe(false)
		end
	end
)

test(
	"スマホにゲームパッドをつないで PC の配置になっても、スマホの小さい画面なら詳細の2段を置かず、固定札はそれを避けずに省スペース版で置く",
	function()
		local failures = {}
		for count = 0, 3 do
			for width = 640, 2600, 40 do
				for height = 360, 1200, 10 do
					local rect, compact = TouchLayout.pcButaiShosaiOf(width, height, count, true)
					if rect ~= nil or compact then
						table.insert(failures, `{width}x{height} 枚{count}: 詳細を置いた`)
					end
					local kotei, _, koteiCompact = TouchLayout.pcKoteiFudaOf(width, height, count, nil, true)
					if not kotei then
						-- 通常の固定札を置ける窓なら、省スペース版も置ける（通常の固定札を試さなくても消えない）
						if TouchLayout.pcKoteiFudaOf(width, height, count) then
							table.insert(failures, `{width}x{height} 枚{count}: 固定札を置けない`)
						end
						continue
					end
					if
						not koteiCompact
						or kotei.width ~= KOTEI_COMPACT_WIDTH
						or kotei.height ~= KOTEI_COMPACT_HEIGHT
					then
						table.insert(failures, `{width}x{height} 枚{count}: 通常の固定札にした`)
					end
					for _, avoided in pcAvoidedOf(width, height, count) do
						if
							avoided.name ~= "ButaiShosai"
							and TouchLayout.overlaps(kotei, avoided.rect, PC_KOTEI_GAP - 1e-6)
						then
							table.insert(failures, `{width}x{height} 枚{count}: {avoided.name} と重なる`)
						end
					end
				end
			end
		end
		expect(failures).toEqual({})
		-- 置ける窓（829x690・Studio の窓 1179x819。窓口の SetSumaho の on で決めたとき）でも置かない。渡さなければ今までどおり置く
		for _, size in { { 829, 690 }, { 1179, 819 } } do
			expect(TouchLayout.pcButaiShosaiOf(size[1], size[2], 3) ~= nil).toBe(true)
			expect(TouchLayout.pcButaiShosaiOf(size[1], size[2], 3, true)).toBe(nil)
		end
		-- 640x620 では、通常の固定札を詳細の置いてあった場所の近くにも置ける（詳細を避けない）
		local before = TouchLayout.pcKoteiFudaOf(640, 620, 0)
		local after = TouchLayout.pcKoteiFudaOf(640, 620, 0, nil, true)
		expect(sameRect(before, after)).toBe(false)
	end
)

-- スマホの小さい画面の代表の寸法（#119 の PM判断 2026-10-24 17:45 の確認条件）。PHONES に、ノッチを除かない横画面の全体と、
-- 左右のノッチだけを除いた iPhone 14 を足す
local SUMAHO_PHONES = table.clone(PHONES)
table.insert(SUMAHO_PHONES, { name = "iPhone 14 の横画面の全体", width = 844, height = 390 })
table.insert(SUMAHO_PHONES, { name = "iPhone 15 Pro Max の横画面の全体", width = 932, height = 430 })
table.insert(SUMAHO_PHONES, { name = "iPhone 14（左右のノッチを除く）", width = 750, height = 390 })

-- 2つの範囲の間（横と縦の離れの大きいほう。重なれば 0 以下）。overlaps(a, b, g) が false になるのは、この値が g 以上のとき
local function kankakuOf(a: TouchLayout.Rect, b: TouchLayout.Rect): number
	local dx = math.max(b.x - (a.x + a.width), a.x - (b.x + b.width))
	local dy = math.max(b.y - (a.y + a.height), a.y - (b.y + b.height))
	return math.max(dx, dy)
end

-- タッチの操作（7つのボタン・標準のジャンプボタン・移動のサムスティックの範囲）の名前
local SOSA = {
	Attack = true,
	ChargeKogeki = true,
	Guard = true,
	Ougi = true,
	Hikei1 = true,
	Hikei2 = true,
	Hikei3 = true,
	Jump = true,
	Thumbstick = true,
}

test(
	"スマホの小さい画面の省スペース版の固定札は、代表のスマホで、重要な情報（戦況・ミニマップ・秘計の知らせ・撃破・左下の体力・台詞と保護の間に寄せた台詞・保護の表示）とも、タッチの操作（7つのボタン・ジャンプボタン・サムスティックの範囲）とも Gap 以上離れる（#119 の PM判断 2026-10-24 17:45）",
	function()
		local gap = Config.TouchControls.Gap
		-- 置き場所と、重要な情報・タッチの操作との一番近い間（実際の画面のピクセル。下限は Gap に倍率を掛けた値）。
		-- 下の段の真ん中は台詞とサムスティックの範囲、戦況の真下の左は戦況（ちょうど Gap）と秘計の3枚目かサムスティックの範囲、
		-- 戦況の右はミニマップ（と秘計の知らせ）とガード・奥義が一番近い
		local expected = {
			["iPhone SE"] = { "BottomCenter", 28.85, 10.13 },
			["小さい Android"] = { "BottomCenter", 25.94, 7.43 },
			["iPhone 14（ノッチとホームバーを除く）"] = { "BelowStatusLeft", 5.83, 11.52 },
			["iPhone 15 Pro Max（ノッチとホームバーを除く）"] = { "TopRight", 9.11, 165.91 },
			["横長の Android"] = { "BelowStatusLeft", 5.66, 26.57 },
			["iPhone SE（第1世代）"] = { "FreeSpace", 4.91, 4.91 },
			["iPhone 14 の横画面の全体"] = { "TopRight", 13.74, 188.02 },
			["iPhone 15 Pro Max の横画面の全体"] = { "TopRight", 18.49, 210.65 },
			["iPhone 14（左右のノッチを除く）"] = { "TopRight", 13.74, 188.02 },
		}
		local failures = {}
		for _, phone in SUMAHO_PHONES do
			local layout = TouchLayout.compute(phone.width, phone.height, nil, true)
			local kotei = layout.koteiFuda
			if not kotei then
				error(`{phone.name}: 固定札を置けない`)
			end
			local parts = touchAvoidedOf(layout)
			local joho, sosa = math.huge, math.huge
			for _, part in parts do
				local kankaku = kankakuOf(kotei, part.rect)
				if kankaku < gap - 1e-6 then
					table.insert(failures, `{phone.name}: {part.name} との間が {kankaku}`)
				end
				if SOSA[part.name] then
					sosa = math.min(sosa, kankaku * layout.scale)
				else
					joho = math.min(joho, kankaku * layout.scale)
				end
			end
			local case = expected[phone.name]
			expect(layout.koteiFudaBasho).toBe(case[1])
			expect(layout.koteiFudaCompact).toBe(true)
			expect(joho).toBeNear(case[2], 0.01)
			expect(sosa).toBeNear(case[3], 0.01)
		end
		expect(failures).toEqual({})
	end
)

test(
	"スマホの小さい画面の固定札は、同じ画面の大きさなら戦闘中に変わる入力で動かない。秘計の枚は持ち込みの数によらず持ち込める数ぶん、秘計の知らせは積める件数ぶんの範囲を避けるので、置き直さない。ゲームパッドで PC の配置に替えたときだけ PC の配置の位置へ移るか、出さない（#119 の PM判断 2026-10-24 17:45）",
	function()
		-- スマホにゲームパッドをつないで PC の配置になったときの置き場所と左上（安全な範囲のピクセル）。無い画面は固定札を出さず、
		-- 中にいる拠点はワールドの名札で出す
		local pcExpected = {
			["iPhone 14 の横画面の全体"] = { "BelowStatusLeft", 142, 82 },
			["iPhone 15 Pro Max の横画面の全体"] = { "BelowStatusLeft", 186, 82 },
			["iPhone 14（左右のノッチを除く）"] = { "TopLeft", 24, 82 },
		}
		for _, phone in SUMAHO_PHONES do
			local width, height = phone.width, phone.height
			local layout = TouchLayout.compute(width, height, nil, true)
			local kotei = layout.koteiFuda
			if not kotei then
				error(`{phone.name}: 固定札を置けない`)
			end
			local before = table.clone(kotei)
			-- 配置は画面の大きさとスマホの小さい画面かだけで決まり、何度決めても同じ
			expect(sameRect(TouchLayout.compute(width, height, nil, true).koteiFuda, before)).toBe(true)
			-- 秘計の枚は、持ち込んだ数によらず持ち込める数のすべての枚の範囲を置く（使っても数えても動かない）
			expect(#layout.hikei).toBe(Hikei.MOCHIKOMI_MAX)
			-- 秘計の知らせは、出ていないときも積める件数のすべての範囲（実際の画面の高さ）
			expect(layout.hikeiNotice.height * layout.scale).toBeNear(
				(56 + HudKankaku.Narabi) * Config.TouchControls.HikeiNoticeMax * layout.hikeiNoticeScale,
				1e-6
			)
			expect(sameRect(layout.koteiFuda, before)).toBe(true)
			-- ゲームパッドで PC の配置になったとき。持ち込みの数（0〜3 枚）では動かない
			local pcKotei, pcBasho, pcCompact = TouchLayout.pcKoteiFudaOf(width, height, 0, nil, true)
			for count = 1, Hikei.MOCHIKOMI_MAX do
				expect(sameRect(TouchLayout.pcKoteiFudaOf(width, height, count, nil, true), pcKotei)).toBe(true)
			end
			local case = pcExpected[phone.name]
			if case then
				if not pcKotei then
					error(`{phone.name}: PC の配置で固定札を置けない`)
				end
				expect(pcBasho).toBe(case[1])
				expect(pcCompact).toBe(true)
				expect({ pcKotei.x, pcKotei.y, pcKotei.width, pcKotei.height }).toEqual({
					case[2],
					case[3],
					KOTEI_COMPACT_WIDTH,
					KOTEI_COMPACT_HEIGHT,
				})
			else
				expect(pcKotei).toBe(nil)
			end
		end
	end
)

test(
	"同じ大きさでスマホの小さい画面かが変わったら、詳細の2段がどちらも無い画面でも、固定札の置き場所か形が変われば置き直す（Ui.setTouchLayout。#119）",
	function()
		-- 600x370 は、どちらでも詳細の2段を置かないが、固定札は通常の形の空き領域から省スペース版の戦況の右に替わる
		local off = TouchLayout.compute(600, 370, nil, false)
		local on = TouchLayout.compute(600, 370, nil, true)
		expect(off.butaiShosai == nil and on.butaiShosai == nil).toBe(true)
		expect({ off.koteiFudaBasho, off.koteiFudaCompact }).toEqual({ "FreeSpace", false })
		expect({ on.koteiFudaBasho, on.koteiFudaCompact }).toEqual({ "TopRight", true })
		expect(TouchLayout.sameHaichi(off, on)).toBe(false)
		expect(TouchLayout.sameHaichi(on, off)).toBe(false)
		-- 詳細の2段を置くかが変わる画面（750x311）も、今までどおり置き直す
		expect(TouchLayout.sameHaichi(TouchLayout.compute(750, 311), TouchLayout.compute(750, 311, nil, true))).toBe(
			false
		)
		-- 固定札も詳細も変わらない画面（568x320）と、同じ大きさで同じ判断なら置き直さない
		expect(TouchLayout.sameHaichi(TouchLayout.compute(568, 320), TouchLayout.compute(568, 320, nil, true))).toBe(
			true
		)
		for _, phone in SUMAHO_PHONES do
			local a = TouchLayout.compute(phone.width, phone.height, nil, true)
			local b = TouchLayout.compute(phone.width, phone.height, nil, true)
			expect(TouchLayout.sameHaichi(a, b)).toBe(true)
		end
		-- 前の配置が無いときと、大きさが変わったときは置き直す
		expect(TouchLayout.sameHaichi(nil, on)).toBe(false)
		expect(
			TouchLayout.sameHaichi(TouchLayout.compute(667, 317, nil, true), TouchLayout.compute(750, 311, nil, true))
		).toBe(false)
	end
)

-- タブレット（SmallScreen.isTablet）の代表の寸法（#119 の PM判断 2026-10-31 の確認条件。縦横の向きと、安全な範囲の大きさ）
local TABLETS = {
	{ name = "iPad Air の横画面", width = 1180, height = 820 },
	{ name = "iPad Air の縦画面", width = 820, height = 1180 },
	{ name = "iPad の横画面", width = 1024, height = 768 },
	{ name = "iPad（安全な範囲）", width = 1024, height = 710 },
	{ name = "iPad mini（安全な範囲）", width = 1133, height = 666 },
	{ name = "iPad mini の縦画面", width = 744, height = 1133 },
	{ name = "iPad Pro 12.9", width = 1366, height = 966 },
	{ name = "Android タブレット（安全な範囲）", width = 1280, height = 742 },
	{ name = "900x700 のタブレット", width = 900, height = 700 },
	{ name = "開いた折りたたみのスマホ", width = 829, height = 690 },
	{ name = "Studio の窓（SetTouchControls on）", width = 1179, height = 819 },
}

-- 配置の、秘計の枚とタブレットの判断で変わる値のほかが同じか（ボタン・ジャンプボタン・台詞と、秘計の知らせの並びの右端・
-- 上端・高さ・倍率）。秘計の知らせは左の秘計の枚に近づく画面で狭めるので、枚が小さくなると幅だけ広がることがある（a が b より
-- 狭くならない）
local function sameSerifuNotice(a: TouchLayout.Layout, b: TouchLayout.Layout): boolean
	local na, nb = a.hikeiNotice, b.hikeiNotice
	return a.scale == b.scale
		and sameRect(a.serifu, b.serifu)
		and a.serifuScale == b.serifuScale
		and na.x + na.width == nb.x + nb.width
		and na.y == nb.y
		and na.height == nb.height
		and na.width >= nb.width
		and a.hikeiNoticeScale == b.hikeiNoticeScale
end

local function sameButtons(a: TouchLayout.Layout, b: TouchLayout.Layout): boolean
	return sameSerifuNotice(a, b)
		and sameRect(a.jump, b.jump)
		and sameRect(a.attack, b.attack)
		and sameRect(a.chargeKogeki, b.chargeKogeki)
		and sameRect(a.guard, b.guard)
		and sameRect(a.ougi, b.ougi)
end

test(
	"スマホの横画面（844x390 など）のタッチの配置は、タブレットの判断を足しても今と同じ（秘計の枚は通常の枚のまま）",
	function()
		local phones = table.clone(SUMAHO_PHONES)
		table.insert(phones, { name = "iPhone 14 の横画面の全体", width = 844, height = 390 })
		for _, phone in phones do
			local label = `{phone.name}（{phone.width}x{phone.height}）`
			-- 前の呼び方（スマホの小さい画面だけを渡す）と、タブレットでないと渡したときと、両方を渡したとき（スマホを先にする）
			local before = TouchLayout.compute(phone.width, phone.height, nil, true)
			for _, tablet in { false, true } do
				local layout = TouchLayout.compute(phone.width, phone.height, nil, true, tablet)
				if not sameButtons(layout, before) then
					error(`{label}（tablet {tablet}）: ボタンか台詞か秘計の知らせが動いた`)
				end
				expect(layout.butaiShosai).toBe(nil)
				expect(sameRect(layout.koteiFuda, before.koteiFuda)).toBe(true)
				expect(layout.koteiFudaCompact).toBe(before.koteiFudaCompact)
				expect(layout.hikeiChiisai).toBe(false)
				expect(layout.hikeiMaiScale).toBe(layout.scale)
				for slot, card in layout.hikei do
					expect(sameRect(card, before.hikei[slot])).toBe(true)
					expect(layout.hikeiMaiWidth).toBe(card.width)
					expect(layout.hikeiMaiHeight).toBe(card.height)
				end
				expect(TouchLayout.sameHaichi(before, layout)).toBe(true)
			end
		end
		-- 844x390 の枚は、設計の大きさの 140x96 を倍率 390/640 で縮める（実際の画面で約 85x58）
		local phone = TouchLayout.compute(844, 390, nil, true, false)
		expect(phone.scale).toBeNear(390 / 640)
		expect({ phone.hikei[1].x, phone.hikei[1].y, phone.hikei[1].width, phone.hikei[1].height }).toEqual({
			24,
			92,
			140,
			96,
		})
		expect(phone.hikei[3].x).toBe(24 + (140 + 12) * 2)
	end
)

test(
	"タブレットのタッチの配置では、詳細の2段を出さず、秘計の枚を押せる大きさの小さい枚にし、台詞・秘計の知らせ・固定札の形は今のまま（#119 の PM判断 2026-10-31）",
	function()
		local p = Config.TouchControls
		local minTouch = Config.SmallScreen.MinTouchSize
		for _, tablet in TABLETS do
			local label = `{tablet.name}（{tablet.width}x{tablet.height}）`
			local before = TouchLayout.compute(tablet.width, tablet.height)
			local layout = TouchLayout.compute(tablet.width, tablet.height, nil, false, true)
			expect(layout.fits).toBe(true)
			-- 詳細の2段（前は置いていた）を出さない
			if before.butaiShosai == nil then
				error(`{label}: 前の配置で詳細の2段を置いていなかった`)
			end
			if layout.butaiShosai ~= nil then
				error(`{label}: 詳細の2段を置いた`)
			end
			-- 台詞・秘計の知らせ（ミニマップの左）はそのまま（右下の操作ボタンは #144 で詰める。下のテスト）
			if not sameSerifuNotice(layout, before) then
				error(`{label}: 台詞か秘計の知らせが動いた`)
			end
			-- 固定札はスマホ扱いにせず通常の固定札のまま、出さない詳細の範囲も避ける（空白を札で埋めない）
			expect(layout.koteiFuda ~= nil).toBe(true)
			expect(layout.koteiFudaCompact).toBe(false)
			expect(layout.koteiFudaCompact).toBe(before.koteiFudaCompact)
			if
				TouchLayout.overlaps(
					layout.koteiFuda :: TouchLayout.Rect,
					before.butaiShosai :: TouchLayout.Rect,
					p.Gap
				)
			then
				error(`{label}: 固定札が出さない詳細の範囲に入った`)
			end
			-- 秘計の枚は小さい枚。実際の画面で TabletHikeiWidth x TabletHikeiHeight、倍率を掛けずに出す
			expect(layout.hikeiChiisai).toBe(true)
			expect(layout.hikeiMaiWidth).toBe(p.TabletHikeiWidth)
			expect(layout.hikeiMaiHeight).toBe(p.TabletHikeiHeight)
			expect(layout.hikeiMaiScale).toBe(1)
			for slot, card in layout.hikei do
				local old = before.hikei[slot]
				-- 見える枚と押せる範囲は同じ（透明な広い範囲を残さない）。押せる大きさを下回らない
				expect(card.width * layout.scale).toBeNear(layout.hikeiMaiWidth * layout.hikeiMaiScale)
				expect(card.height * layout.scale).toBeNear(layout.hikeiMaiHeight * layout.hikeiMaiScale)
				if math.min(card.width, card.height) * layout.scale < minTouch - 1e-9 then
					error(`{label} の {slot} 枚目: 押せる大きさより小さい`)
				end
				-- 前の枚より幅も高さも小さく、左上の同じ位置から並べる
				if card.width >= old.width or card.height >= old.height then
					error(`{label} の {slot} 枚目: 前の枚より小さくない`)
				end
				expect(card.y).toBe(old.y)
				if slot == 1 then
					expect(card.x).toBe(old.x)
				else
					-- 枚どうしの間は前と同じ Gap（縮める前の大きさ）
					local prev = layout.hikei[slot - 1]
					expect(card.x - (prev.x + prev.width)).toBeNear(p.Gap)
				end
			end
			-- 3枚の並びの幅と高さ（実際の画面）は前より小さい
			local row = layout.hikei[#layout.hikei]
			local oldRow = before.hikei[#before.hikei]
			expect((row.x + row.width) * layout.scale < (oldRow.x + oldRow.width) * before.scale).toBe(true)
		end
		-- iPad Air の横画面（倍率 1）は、前の 140x96 の3枚（幅 444）から 88x56 の3枚（幅 288）へ
		local air = TouchLayout.compute(1180, 820, nil, false, true)
		expect(air.scale).toBe(1)
		expect(air.hikei[3].x + air.hikei[3].width - air.hikei[1].x).toBe(88 * 3 + 12 * 2)
		local airBefore = TouchLayout.compute(1180, 820)
		expect(airBefore.hikei[3].x + airBefore.hikei[3].width - airBefore.hikei[1].x).toBe(140 * 3 + 12 * 2)
	end
)

-- 右下の操作ボタンの実際の画面のピクセルが x, y, 一辺か。小数第1位の値で比べる
local function expectBotan(layout: TouchLayout.Layout, r: TouchLayout.Rect, x: number, y: number, size: number)
	expect(r.x * layout.scale).toBeNear(x, 0.06)
	expect(r.y * layout.scale).toBeNear(y, 0.06)
	expect(r.width * layout.scale).toBeNear(size, 0.06)
	expect(r.height * layout.scale).toBeNear(size, 0.06)
end

-- 右下の操作ボタンの中心の間の距離で一番長いもの（実際の画面のピクセル）
local function longestTravelOf(layout: TouchLayout.Layout): number
	local list = { layout.jump, layout.attack, layout.chargeKogeki, layout.guard, layout.ougi }
	local longest = 0
	for index, a in list do
		for other = index + 1, #list do
			local b = list[other]
			local dx = (a.x + a.width / 2) - (b.x + b.width / 2)
			local dy = (a.y + a.height / 2) - (b.y + b.height / 2)
			longest = math.max(longest, math.sqrt(dx * dx + dy * dy) * layout.scale)
		end
	end
	return longest
end

test(
	"タブレットでは右下の操作ボタンをジャンプごと詰める（1024x768・1180x820・1366x1024 の前後。#144 の PM判断 2026-11-01 17:00）。ガードは通常攻撃のすぐ上、奥義はジャンプの上（#144 の PM判断 2026-11-12。前はガード (1088, 630)・奥義 (1010, 630)）",
	function()
		-- 詰める前（タブレットの判断を渡さない配置と同じ）
		local before = TouchLayout.compute(1180, 820)
		expect(before.tabletBotan).toBe(false)
		expectBotan(before, before.jump, 1010, 610, 120)
		expectBotan(before, before.attack, 858, 610, 140)
		expectBotan(before, before.chargeKogeki, 736, 625, 110)
		expectBotan(before, before.guard, 881, 504, 94)
		expectBotan(before, before.ougi, 1062, 504, 94)
		expect(longestTravelOf(before)).toBeNear(343, 0.5)

		local air = TouchLayout.compute(1180, 820, nil, false, true)
		expect(air.tabletBotan).toBe(true)
		expectBotan(air, air.jump, 1088, 718, 68)
		expectBotan(air, air.attack, 990, 708, 88)
		expectBotan(air, air.chargeKogeki, 912, 718, 68)
		expectBotan(air, air.guard, 1000, 630, 68)
		expectBotan(air, air.ougi, 1088, 630, 68)
		expect(longestTravelOf(air)).toBeNear(197, 0.5)

		local pro = TouchLayout.compute(1366, 1024, nil, false, true)
		expectBotan(pro, pro.jump, 1274, 922, 68)
		expectBotan(pro, pro.attack, 1176, 912, 88)
		expectBotan(pro, pro.chargeKogeki, 1098, 922, 68)
		expectBotan(pro, pro.guard, 1186, 834, 68)
		expectBotan(pro, pro.ougi, 1274, 834, 68)

		-- 倍率 0.914 の画面でも、ボタンの実際の大きさと間は同じ（前は 128 と 85.9）
		local ipadBefore = TouchLayout.compute(1024, 768)
		expectBotan(ipadBefore, ipadBefore.attack, 715, 558, 128)
		expectBotan(ipadBefore, ipadBefore.guard, 736.1, 461.1, 85.9)
		expectBotan(ipadBefore, ipadBefore.ougi, 916.1, 461.1, 85.9)
		local ipad = TouchLayout.compute(1024, 768, nil, false, true)
		expectBotan(ipad, ipad.jump, 934.1, 668.1, 68)
		expectBotan(ipad, ipad.attack, 836.1, 658.1, 88)
		expectBotan(ipad, ipad.chargeKogeki, 758.1, 668.1, 68)
		expectBotan(ipad, ipad.guard, 846.1, 580.1, 68)
		expectBotan(ipad, ipad.ougi, 934.1, 580.1, 68)
		expect(longestTravelOf(ipad)).toBeNear(197, 0.5)
	end
)

test(
	"タブレットの詰めたボタンは、スマホと同じ並びで、右の余白と下の余白に付き、間は TabletBotanGap で、指の移動が前より短い",
	function()
		local p = Config.TouchControls
		for _, tablet in TABLETS do
			local label = `{tablet.name}（{tablet.width}x{tablet.height}）`
			local before = TouchLayout.compute(tablet.width, tablet.height)
			local layout = TouchLayout.compute(tablet.width, tablet.height, nil, false, true)
			local gap = p.TabletBotanGap / layout.scale
			-- 下の段は左からチャージ・攻撃・ジャンプで、真ん中の高さがそろう
			expect(layout.chargeKogeki.x + layout.chargeKogeki.width + gap).toBeNear(layout.attack.x)
			expect(layout.attack.x + layout.attack.width + gap).toBeNear(layout.jump.x)
			local center = layout.attack.y + layout.attack.height / 2
			expect(layout.jump.y + layout.jump.height / 2).toBeNear(center)
			expect(layout.chargeKogeki.y + layout.chargeKogeki.height / 2).toBeNear(center)
			-- 上の段は、ガードが通常攻撃のすぐ上（横の中心が同じ）、奥義がジャンプのすぐ上（#144 の PM判断 2026-11-12）
			expect(layout.guard.x + layout.guard.width / 2).toBeNear(layout.attack.x + layout.attack.width / 2)
			expect(layout.guard.y + layout.guard.height + gap).toBeNear(layout.attack.y)
			expect(layout.ougi.y).toBeNear(layout.guard.y)
			expect(layout.ougi.x >= layout.guard.x + layout.guard.width + gap - 1e-6).toBe(true)
			expect(layout.ougi.x).toBeNear(layout.jump.x)
			-- 右の余白と下の余白に付く
			expect(layout.jump.x + layout.jump.width).toBeNear(layout.width - p.Margin)
			expect(layout.ougi.x + layout.ougi.width).toBeNear(layout.width - p.Margin)
			expect(layout.attack.y + layout.attack.height).toBeNear(layout.height - p.Margin)
			-- 実際の画面の大きさは画面によらない
			expect(layout.attack.width * layout.scale).toBeNear(p.TabletAttackSize)
			expect(layout.chargeKogeki.width * layout.scale).toBeNear(p.TabletChargeKogekiSize)
			expect(layout.guard.width * layout.scale).toBeNear(p.TabletGuardSize)
			expect(layout.ougi.width * layout.scale).toBeNear(p.TabletOugiSize)
			expect(layout.jump.width * layout.scale).toBeNear(p.TabletJumpSize)
			-- 一番遠いボタンの間が前の 7 割以下（縦画面。横画面は約 6 割）
			if longestTravelOf(layout) > longestTravelOf(before) * 0.7 then
				error(`{label}: {longestTravelOf(before)} → {longestTravelOf(layout)} で十分に短くない`)
			end
		end
	end
)

test(
	"タブレットのどの大きさでも、詰めたボタンは収まり、ジャンプもほかの部品も避け、指で押せる大きさを保つ",
	function()
		local failures = {}
		for width = 480, 2600, 40 do
			for height = 480, 1400, 20 do
				local layout = TouchLayout.compute(width, height, nil, false, true)
				if not layout.fits then
					table.insert(failures, `{width}x{height}: fits が false`)
				end
				local problems = problemsOf(layout)
				if #problems > 0 then
					table.insert(failures, `{width}x{height}: {table.concat(problems, "、")}`)
				end
				for _, button in buttonsOf(layout) do
					local size = math.min(button.rect.width, button.rect.height) * layout.scale
					if size < Config.SmallScreen.MinTouchSize - 1e-6 then
						table.insert(failures, `{width}x{height}: {button.name} が {size}px`)
					end
				end
			end
		end
		expect(failures).toEqual({})
	end
)

test(
	"タブレットのボタンの大きさは、44 ピクセルの下限より大きく、通常のボタンより小さく、中の文字は読める大きさに縮まる",
	function()
		local p = Config.TouchControls
		local minTouch = Config.SmallScreen.MinTouchSize
		for _, pair in
			{
				{ p.TabletAttackSize, p.AttackSize },
				{ p.TabletChargeKogekiSize, p.ChargeKogekiSize },
				{ p.TabletGuardSize, p.GuardSize },
				{ p.TabletOugiSize, p.OugiSize },
			}
		do
			expect(pair[1] > minTouch).toBe(true)
			expect(pair[1] < pair[2]).toBe(true)
			-- ボタンの文字（Ui.TextSize.Large の 24。通常攻撃は Huge の 44）を中の大きさのまま UIScale で縮める
			expect(24 * pair[1] / pair[2] >= Config.SmallScreen.MinTextSize).toBe(true)
		end
		expect(p.TabletJumpSize > minTouch).toBe(true)
		expect(p.TabletBotanGap >= 8).toBe(true)
	end
)

test(
	"スマホの横画面の通常攻撃・チャージ攻撃・ジャンプボタンは前と同じで、ガードは通常攻撃のすぐ上、奥義は前のガードの場所（812x375・724x318・844x390。#144 の PM判断 2026-11-01 17:00・2026-11-12。前はガード 742.9・665.4・772.1、奥義 680.8・612.7・707.5）",
	function()
		for _, tablet in { false, true } do
			local mini = TouchLayout.compute(812, 375, nil, true, tablet)
			expect(mini.tabletBotan).toBe(false)
			expectBotan(mini, mini.jump, 717, 285, 70)
			expectBotan(mini, mini.attack, 627.9, 278.9, 82)
			expectBotan(mini, mini.chargeKogeki, 556.5, 287.7, 64.5)
			expectBotan(mini, mini.guard, 641.4, 216.8, 55.1)
			expectBotan(mini, mini.ougi, 742.9, 216.8, 55.1)

			local safe = TouchLayout.compute(724, 318, nil, true, tablet)
			expect(safe.tabletBotan).toBe(false)
			expectBotan(safe, safe.jump, 629, 228, 70)
			expectBotan(safe, safe.attack, 553.5, 228, 69.6)
			expectBotan(safe, safe.chargeKogeki, 492.9, 235.5, 54.7)
			expectBotan(safe, safe.guard, 564.9, 175.3, 46.7)
			expectBotan(safe, safe.ougi, 665.4, 175.3, 46.7)

			local phone = TouchLayout.compute(844, 390, nil, true, tablet)
			expect(phone.tabletBotan).toBe(false)
			expectBotan(phone, phone.jump, 749, 300, 70)
			expectBotan(phone, phone.attack, 656.4, 290.1, 85.3)
			expectBotan(phone, phone.chargeKogeki, 582, 299.2, 67)
			expectBotan(phone, phone.guard, 670.4, 225.5, 57.3)
			expectBotan(phone, phone.ougi, 772.1, 225.5, 57.3)
		end
		-- 標準のジャンプボタンの計算も今のまま
		expect(TouchLayout.jumpOf(812, 375)).toEqual({ x = 717, y = 285, width = 70, height = 70 })
	end
)

-- 2つの範囲の中心の間の距離（実際の画面のピクセル）
local function centerDistanceOf(layout: TouchLayout.Layout, a: TouchLayout.Rect, b: TouchLayout.Rect): number
	local dx = (a.x + a.width / 2) - (b.x + b.width / 2)
	local dy = (a.y + a.height / 2) - (b.y + b.height / 2)
	return math.sqrt(dx * dx + dy * dy) * layout.scale
end

test(
	"代表の小さいスマホ（667x317）・スマホ（812x375）・10 インチのタブレット（1180x820）で、ガードは通常攻撃のすぐ上に移り、奥義は前のガードの場所へ移り、ほかのボタンは動かない（#144 の PM判断 2026-11-12）",
	function()
		-- 実際の画面のピクセル。前はガード (608.6, 174.5)・奥義 (556.0, 174.5)
		local se = TouchLayout.compute(667, 317, nil, true, false)
		expectBotan(se, se.jump, 572, 227, 70)
		expectBotan(se, se.attack, 496.7, 227, 69.3)
		expectBotan(se, se.chargeKogeki, 436.3, 234.4, 54.5)
		expectBotan(se, se.guard, 508.1, 174.5, 46.6)
		expectBotan(se, se.ougi, 608.6, 174.5, 46.6)
		-- ガードからチャージ攻撃への指の移動（中心の間）は 180 から 93 へ
		expect(centerDistanceOf(se, se.guard, se.chargeKogeki)).toBeNear(93.2, 0.06)

		-- 前はガード (742.9, 216.8)・奥義 (680.8, 216.8)。指の移動は 197 から 110 へ
		local mini = TouchLayout.compute(812, 375, nil, true, false)
		expectBotan(mini, mini.guard, 641.4, 216.8, 55.1)
		expectBotan(mini, mini.ougi, 742.9, 216.8, 55.1)
		expect(centerDistanceOf(mini, mini.guard, mini.chargeKogeki)).toBeNear(110.3, 0.06)

		-- 前はガード (1088, 630)・奥義 (1010, 630)。指の移動は 197 から 124 へ。右下のまとまりの外形（244x166）は前と同じ
		local air = TouchLayout.compute(1180, 820, nil, false, true)
		expectBotan(air, air.guard, 1000, 630, 68)
		expectBotan(air, air.ougi, 1088, 630, 68)
		expect(centerDistanceOf(air, air.guard, air.chargeKogeki)).toBeNear(124.5, 0.06)
		expect(air.jump.x + air.jump.width - air.chargeKogeki.x).toBeNear(244)
		expect(air.attack.y + air.attack.height - air.guard.y).toBeNear(166)
	end
)

test(
	"スマホ・タブレット・判断を渡さない配置のどの大きさでも、ガードは通常攻撃のすぐ上で、奥義がジャンプボタンの上なら横の中心がそろい、入らずにガードの左なら右端がそろい、ボタン・ほかの部品・ジャンプボタン・サムスティックの範囲と重ならず、44 ピクセルを下回らない（#144 の PM判断 2026-11-12）",
	function()
		local p = Config.TouchControls
		local failures: { string } = {}
		-- 画面の大きさの範囲（幅の始め・終わり・刻み、高さの始め・終わり・刻み）と、スマホの小さい画面か、タブレットか。
		-- スマホは短い辺が SumahoShortSide 未満（一番低い横画面の 560x240 と 567x260 を含む）
		local ranges = {
			{ 560, 1400, 7, 240, 479, 1, true, false },
			{ 480, 2600, 40, 480, 1400, 20, false, true },
			{ 560, 2600, 40, 240, 1100, 20, false, false },
		}
		for _, range in ranges do
			for width = range[1], range[2], range[3] do
				for height = range[4], range[5], range[6] do
					if width < height then
						continue
					end
					local sumaho, tablet = range[7] :: boolean, range[8] :: boolean
					local layout = TouchLayout.compute(width, height, nil, sumaho, tablet)
					local label =
						`{width}x{height}{if sumaho then " スマホ" elseif tablet then " タブレット" else ""}`
					local gap = if layout.tabletBotan then p.TabletBotanGap / layout.scale else p.Gap
					local attack, guard, ougi = layout.attack, layout.guard, layout.ougi
					if not layout.fits then
						table.insert(failures, `{label}: fits が false`)
					end
					if math.abs(guard.y + guard.height + gap - attack.y) > 1e-6 then
						table.insert(failures, `{label}: ガードが通常攻撃のすぐ上でない`)
					end
					-- 奥義はガードと下端がそろい、右（ジャンプボタンの上）か左に、間をあけて並ぶ
					local migi = ougi.x >= guard.x + guard.width + gap - 1e-6
					local hidari = ougi.x + ougi.width <= guard.x - gap + 1e-6
					if math.abs(ougi.y + ougi.height - guard.y - guard.height) > 1e-6 or not (migi or hidari) then
						table.insert(failures, `{label}: 奥義がガードの横に並ばない`)
					end
					-- ガードの横の範囲は通常攻撃の中。奥義が右なら横の中心が、左（前と同じ並び）なら右端が通常攻撃とそろう
					local zure = if migi
						then (guard.x + guard.width / 2) - (attack.x + attack.width / 2)
						else (guard.x + guard.width) - (attack.x + attack.width)
					if math.abs(zure) > 1e-6 or guard.x < attack.x - 1e-6 then
						table.insert(failures, `{label}: ガードと通常攻撃の横の位置がずれる`)
					end
					-- タブレットの奥義は、いつもジャンプの上
					if layout.tabletBotan and not migi then
						table.insert(failures, `{label}: タブレットの奥義がガードの左`)
					end
					local problems = problemsOf(layout)
					if #problems > 0 then
						table.insert(failures, `{label}: {table.concat(problems, "、")}`)
					end
					for _, button in buttonsOf(layout) do
						local size = math.min(button.rect.width, button.rect.height) * layout.scale
						if size < Config.SmallScreen.MinTouchSize - 1e-6 then
							table.insert(failures, `{label}: {button.name} が {size}px`)
						end
					end
					-- ガードからチャージ攻撃への指の移動は、ガードを右の余白に付けていた前より長くならない
					local mae: TouchLayout.Rect = {
						x = layout.width - p.Margin - guard.width,
						y = guard.y,
						width = guard.width,
						height = guard.height,
					}
					if
						centerDistanceOf(layout, guard, layout.chargeKogeki)
						> centerDistanceOf(layout, mae, layout.chargeKogeki) + 1e-6
					then
						table.insert(failures, `{label}: ガードからチャージ攻撃が前より遠い`)
					end
				end
			end
		end
		expect(failures).toEqual({})
		-- 一番低い横画面の 560x240（奥義がジャンプボタンの上に入らない）は前と同じ配置で、ガード (416.2, 101.2)・奥義
		-- (367.5, 101.2)。567x260 は奥義がジャンプボタンの上に入り、ガードは通常攻撃の中心の上（前はガード (513.0, 120.8)・
		-- 奥義 (463.8, 120.8)）
		local low = TouchLayout.compute(560, 240, nil, true, false)
		expectBotan(low, low.attack, 408, 150, 52.5)
		expectBotan(low, low.guard, 416.2, 101.2, 44.2)
		expectBotan(low, low.ougi, 367.5, 101.2, 44.2)
		local hikui = TouchLayout.compute(567, 260, nil, true, false)
		expectBotan(hikui, hikui.attack, 410.2, 170, 56.9)
		expectBotan(hikui, hikui.guard, 416.5, 120.8, 44.3)
		expectBotan(hikui, hikui.ougi, 513, 120.8, 44.3)
	end
)

test(
	"操作ボタンのまとまりが変わったら置き直し、標準のジャンプボタンはタブレットの戦闘の間だけ替える",
	function()
		-- 秘計の枚の形が同じ画面（通常の枚のまま）でも、ボタンが変わるので置き直す
		local off = TouchLayout.compute(640, 500, nil, false, false)
		local on = TouchLayout.compute(640, 500, nil, false, true)
		expect(on.hikeiChiisai).toBe(off.hikeiChiisai)
		expect(TouchLayout.sameHaichi(off, on)).toBe(false)
		expect(TouchLayout.sameHaichi(on, TouchLayout.compute(640, 500, nil, false, true))).toBe(true)
		-- 呼び出し側
		local touch = testkit.readFile("src/client/Controllers/TouchControlsController.luau") :: string
		for _, word in
			{
				"if not (shown and layout.tabletBotan) then",
				"HyojunJump.setOkiba(nil, nil)",
				"applyJump(shown, layout)",
			}
		do
			if not string.find(touch, word, 1, true) then
				error(`TouchControlsController.luau に「{word}」が無い`)
			end
		end
	end
)

test(
	"タブレットの小さい秘計の枚は、通常の枚に倍率を掛けた大きさより幅も高さも小さくなる画面だけで使い、押せる大きさを下回らない",
	function()
		local p = Config.TouchControls
		local minTouch = Config.SmallScreen.MinTouchSize
		expect(math.min(p.TabletHikeiWidth, p.TabletHikeiHeight) >= minTouch).toBe(true)
		-- タブレットでなければ使わない
		expect(TouchLayout.hikeiChiisaiOf(1, false)).toBe(false)
		expect(TouchLayout.hikeiChiisaiOf(1, nil)).toBe(false)
		expect(TouchLayout.hikeiChiisaiOf(1, true)).toBe(true)
		-- 境目は通常の枚の幅 140 x 倍率が 88 を超える倍率（約 0.629）
		local edge = p.TabletHikeiWidth / p.HikeiWidth
		expect(TouchLayout.hikeiChiisaiOf(edge + 0.001, true)).toBe(true)
		expect(TouchLayout.hikeiChiisaiOf(edge, true)).toBe(false)
		-- 700x500 のタブレット（倍率 0.625）は、通常の枚がもう約 88x60 なので通常の枚のまま（詳細の2段は出さない）
		local small = TouchLayout.compute(700, 500, nil, false, true)
		expect(small.hikeiChiisai).toBe(false)
		expect(small.butaiShosai).toBe(nil)
		expect(small.hikeiMaiScale).toBe(small.scale)
		expect(small.hikei[1].width * small.scale <= p.TabletHikeiWidth).toBe(true)
		-- 横画面のどの大きさのタブレットでも、枚は押せる大きさで、配置は収まる
		for width = 480, 2600, 40 do
			for height = 480, 1600, 40 do
				local layout = TouchLayout.compute(width, height, nil, false, true)
				for _, card in layout.hikei do
					if math.min(card.width, card.height) * layout.scale < minTouch - 1e-9 then
						error(`{width}x{height}: 秘計の枚が押せる大きさより小さい`)
					end
				end
				expect(layout.butaiShosai).toBe(nil)
				if layout.fits ~= TouchLayout.compute(width, height).fits and not layout.fits then
					error(`{width}x{height}: タブレットの配置だけ収まらない`)
				end
			end
		end
	end
)

test(
	"PC（1920x1080 と、900x500 のタッチでない小さい窓）の詳細の2段と固定札は、タブレットの判断を足しても今のまま",
	function()
		for _, size in { { 1920, 1080 }, { 900, 500 }, { 1280, 720 }, { 1100, 550 } } do
			for count = 0, 3 do
				local shosai, compact = TouchLayout.pcButaiShosaiOf(size[1], size[2], count, false, false)
				local beforeShosai, beforeCompact = TouchLayout.pcButaiShosaiOf(size[1], size[2], count)
				expect(sameRect(shosai, beforeShosai)).toBe(true)
				expect(compact).toBe(beforeCompact)
				local kotei, basho, koteiCompact = TouchLayout.pcKoteiFudaOf(size[1], size[2], count, nil, false)
				local beforeKotei, beforeBasho, beforeKoteiCompact = TouchLayout.pcKoteiFudaOf(size[1], size[2], count)
				expect(sameRect(kotei, beforeKotei)).toBe(true)
				expect(basho).toBe(beforeBasho)
				expect(koteiCompact).toBe(beforeKoteiCompact)
			end
		end
		-- 1920x1080 は2段を通常の形で出す
		expect(TouchLayout.pcButaiShosaiOf(1920, 1080, 3, false, false) ~= nil).toBe(true)
	end
)

test(
	"タブレットにゲームパッドをつないだ PC の配置では、詳細の2段を出さず、固定札と節目の大見出しは詳細を出す窓と同じに置く",
	function()
		for _, tablet in TABLETS do
			for count = 0, 3 do
				expect(TouchLayout.pcButaiShosaiOf(tablet.width, tablet.height, count, false, true)).toBe(nil)
				-- 固定札と節目の大見出しには tablet を渡さない（出さない詳細の範囲も避ける）
				local kotei, _, compact = TouchLayout.pcKoteiFudaOf(tablet.width, tablet.height, count, nil, false)
				local beforeKotei, _, beforeCompact = TouchLayout.pcKoteiFudaOf(tablet.width, tablet.height, count)
				expect(sameRect(kotei, beforeKotei)).toBe(true)
				expect(compact).toBe(beforeCompact)
				local shosai = TouchLayout.pcButaiShosaiOf(tablet.width, tablet.height, count)
				if kotei and shosai and TouchLayout.overlaps(kotei, shosai) then
					error(`{tablet.name} 枚{count}: 固定札が出さない詳細の範囲に入った`)
				end
			end
		end
		-- 呼び出し側が tablet を固定札・節目の大見出し・ワールドの名札へ渡していない
		for _, path in
			{
				"src/client/Controllers/LabelSentakuController.luau",
				"src/client/GekihaHyoji.luau",
			}
		do
			local source = testkit.readFile(path) :: string
			expect(source ~= nil).toBe(true)
			if string.find(source, "isTablet", 1, true) then
				error(
					`{path} がタブレットの判断を読む（固定札・名札・大見出しはスマホ扱いにしない）`
				)
			end
		end
		local minimap = testkit.readFile("src/client/Controllers/MinimapController.luau") :: string
		if
			not string.find(minimap, "TouchLayout.pcButaiShosaiOf(size.X, size.Y, hikeiCount, sumaho, tablet)", 1, true)
		then
			error("MinimapController.luau が PC の配置の詳細にタブレットの判断を渡していない")
		end
		local touch = testkit.readFile("src/client/Controllers/TouchControlsController.luau") :: string
		for _, word in
			{
				"TouchLayout.compute(size.X, size.Y, nil, sumaho, tablet)",
				"SmallScreen.isTablet(",
				"SmallScreen.TABLET_ATTRIBUTE",
				"Ui.setTablet(tablet)",
			}
		do
			if not string.find(touch, word, 1, true) then
				error(`TouchControlsController.luau に「{word}」が無い`)
			end
		end
	end
)

test(
	"同じ大きさでタブレットかが変わったら置き直し（秘計の枚の大きさと詳細の2段）、同じ判断なら置き直さない",
	function()
		for _, tablet in TABLETS do
			local off = TouchLayout.compute(tablet.width, tablet.height, nil, false, false)
			local on = TouchLayout.compute(tablet.width, tablet.height, nil, false, true)
			expect(TouchLayout.sameHaichi(off, on)).toBe(false)
			expect(TouchLayout.sameHaichi(on, off)).toBe(false)
			expect(TouchLayout.sameHaichi(on, TouchLayout.compute(tablet.width, tablet.height, nil, false, true))).toBe(
				true
			)
		end
		-- 700x500 は詳細の2段だけが変わる（枚は通常の枚のまま）
		local off = TouchLayout.compute(700, 500, nil, false, false)
		local on = TouchLayout.compute(700, 500, nil, false, true)
		expect(off.hikeiChiisai == on.hikeiChiisai).toBe(true)
		expect(TouchLayout.sameHaichi(off, on)).toBe(false)
	end
)

test(
	"標準のジャンプボタンを画面の大きさから 1 つに決める（短い辺 500 以下は 70x70 を右下から 95,90、ほかは 120x120 を 170,210。境目の近くでも囲まない）",
	function()
		local chiisai = TouchLayout.jumpHitotsuOf(590, 465)
		expect(chiisai.x).toBe(495)
		expect(chiisai.y).toBe(375)
		expect(chiisai.width).toBe(70)
		expect(chiisai.height).toBe(70)
		local sakai = TouchLayout.jumpHitotsuOf(900, 500)
		expect(sakai.width).toBe(70)
		local ookii = TouchLayout.jumpHitotsuOf(1179, 819)
		expect(ookii.x).toBe(1009)
		expect(ookii.y).toBe(609)
		expect(ookii.width).toBe(120)
		expect(ookii.height).toBe(120)
		-- jumpOf は今までどおり、境目の近くで大小両方を囲む
		local awase = TouchLayout.jumpOf(590, 465)
		expect(awase.x).toBe(420)
		expect(awase.width).toBe(145)
	end
)
