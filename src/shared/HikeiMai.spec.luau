--!strict
local BattleStatus = require("./BattleStatus")
local Config = require("./Config")
local Hikei = require("./Hikei")
local HikeiMai = require("./HikeiMai")
local HudKankaku = require("./HudKankaku")
local InputMap = require("./InputMap")
local MojiOsame = require("./MojiOsame")
local TouchLayout = require("./TouchLayout")
local Moji = require("./Moji")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

type Rect = HikeiMai.Rect

local function inside(r: Rect): boolean
	return r.x >= HudKankaku.FudaYoko
		and r.y >= HudKankaku.FudaTate
		and r.x + r.width <= HikeiMai.WIDTH - HudKankaku.FudaYoko
		and r.y + r.height <= HikeiMai.HEIGHT - HudKankaku.FudaTate
end

local function overlaps(a: Rect, b: Rect): boolean
	return a.x < b.x + b.width and b.x < a.x + a.width and a.y < b.y + b.height and b.y < a.y + a.height
end

-- 持ち込める秘計の名前のすべて
local function names(): { string }
	local list = {}
	for _, id in Hikei.selectable() do
		local definition = Hikei.get(id)
		if definition then
			table.insert(list, definition.displayName)
		end
	end
	return list
end

test("枚の大きさは、HUD の秘計の枚と TouchLayout の PC の枚と同じ", function()
	expect({ HikeiMai.WIDTH, HikeiMai.HEIGHT }).toEqual({ 112, 58 })
	local hud = testkit.readFile("src/client/Controllers/HUDController.luau") :: string
	expect(hud ~= nil).toBe(true)
	for _, line in { "local HIKEI_WIDTH = HikeiMai.WIDTH", "local HIKEI_HEIGHT = HikeiMai.HEIGHT" } do
		if not string.find(hud, line, 1, true) then
			error(`HUDController.luau に「{line}」が無い`)
		end
	end
end)

test(
	"名前（18px）を主にし、キーボードの表記はキーの札を名前の左に1行で並べる",
	function()
		expect(HikeiMai.NAME_SIZE).toBe(18)
		expect(HikeiMai.NAME_SIZE > HikeiMai.KEY_SIZE).toBe(true)
		expect(HikeiMai.KEY_SIZE >= Config.SmallScreen.MinTextSize).toBe(true)
		expect(#names() > 0).toBe(true)
		for slot, binding in InputMap.Hikei do
			for _, name in names() do
				local haichi = HikeiMai.haichiOf(binding.labels.Keyboard, name)
				if haichi.kata ~= "Yoko" then
					error(`{slot} 枚目の {name} がキーボードの表記で1行に入らない`)
				end
				-- キーの札は名前の左で、縦の中心をそろえる
				expect(haichi.key.x + haichi.key.width + HudKankaku.Kumi).toBe(haichi.name.x)
				expect(haichi.key.y + haichi.key.height / 2).toBe(haichi.name.y + haichi.name.height / 2)
				expect(inside(haichi.key) and inside(haichi.name)).toBe(true)
				expect(BattleStatus.textWidth(name, HikeiMai.NAME_SIZE) <= haichi.name.width).toBe(true)
			end
		end
	end
)

test(
	"ゲームパッドの長い表記（十字キー左など）は、キーの札を上の段、名前を下の段に置き、どれも枚に収める",
	function()
		for slot, binding in InputMap.Hikei do
			local key = binding.labels.Gamepad
			for _, name in names() do
				local haichi = HikeiMai.haichiOf(key, name)
				expect(haichi.kata).toBe("Tate")
				if not (inside(haichi.key) and inside(haichi.name)) then
					error(`{slot} 枚目の {name}（{key}）が枚からはみ出す`)
				end
				expect(overlaps(haichi.key, haichi.name)).toBe(false)
				expect(BattleStatus.textWidth(key, HikeiMai.KEY_SIZE) <= haichi.key.width).toBe(true)
				expect(BattleStatus.textWidth(name, HikeiMai.NAME_SIZE) <= haichi.name.width).toBe(true)
			end
		end
	end
)

test(
	"使用済みはキーの札に短い「済」の印を出し、札の大きさと並びは使用済みでも変えない",
	function()
		expect(HikeiMai.keyTextOf("1", false)).toBe("1")
		expect(HikeiMai.keyTextOf("1", true)).toBe("済")
		expect(HikeiMai.keyTextOf("十字キー左", true)).toBe("済")
		for _, binding in InputMap.Hikei do
			for _, key in { binding.labels.Keyboard, binding.labels.Gamepad } do
				-- 札の幅は入力の表記と「済」の広いほうで決まり、「済」も入る
				expect(BattleStatus.textWidth(HikeiMai.sumiText(), HikeiMai.KEY_SIZE) <= HikeiMai.keyWidthOf(key)).toBe(
					true
				)
				expect(BattleStatus.textWidth(key, HikeiMai.KEY_SIZE) <= HikeiMai.keyWidthOf(key)).toBe(true)
			end
		end
	end
)

test(
	"スマホの秘計の枚の「済」の札は、一番小さいスマホでも読める大きさで、名前の下の枚の中に収まる",
	function()
		local minText = Config.SmallScreen.MinTextSize
		-- 前の「使用済み」の文字（18px）は、狭い画面で読める下限を下回っていた
		expect(18 * TouchLayout.compute(560, 240).scale < minText).toBe(true)
		for _, size in { { 667, 317 }, { 560, 285 }, { 560, 240 }, { 1179, 761 }, { 1920, 1080 } } do
			local layout = TouchLayout.compute(size[1], size[2])
			for _, card in layout.hikei do
				local textSize, r = HikeiMai.touchSumiOf(card.width, card.height, layout.scale)
				local where = `{size[1]}x{size[2]}`
				if textSize * layout.scale < minText - 1e-9 then
					error(
						`{where}: 「済」が {textSize * layout.scale} ピクセルで読める下限より小さい`
					)
				end
				expect(textSize >= HikeiMai.TOUCH_SUMI_SIZE).toBe(true)
				expect(r.x >= 0 and r.x + r.width <= card.width).toBe(true)
				expect(r.y + r.height <= card.height).toBe(true)
				-- 名前の欄（上端から TOUCH_NAME_BOTTOM まで）に重ならない
				if r.y < HikeiMai.TOUCH_NAME_BOTTOM then
					error(`{where}: 「済」の札（上端 {r.y}）が名前の欄に重なる`)
				end
				expect(r.height >= textSize).toBe(true)
			end
		end
	end
)

test(
	"スマホの秘計の枚の名前の欄は HikeiMai の値（上端 10・高さ 44・文字 32）で、TouchControlsController は touchNakamiOf で並べる",
	function()
		expect({ HikeiMai.TOUCH_NAME_Y, HikeiMai.TOUCH_NAME_HEIGHT, HikeiMai.TOUCH_NAME_SIZE }).toEqual({ 10, 44, 32 })
		expect(HikeiMai.TOUCH_NAME_BOTTOM).toBe(HikeiMai.TOUCH_NAME_Y + HikeiMai.TOUCH_NAME_HEIGHT)
		-- 名前の文字は Ui.TextSize.Title と同じ大きさ（前の TouchControlsController の名前の文字）
		local ui = testkit.readFile("src/client/Ui.luau") :: string
		expect(ui ~= nil).toBe(true)
		expect(tonumber(string.match(ui, "Ui%.TextSize = {.-Title = (%d+)"))).toBe(HikeiMai.TOUCH_NAME_SIZE)
		local source = testkit.readFile("src/client/Controllers/TouchControlsController.luau") :: string
		expect(source ~= nil).toBe(true)
		-- 名前の欄の位置を写した定数を残さない（枚の形ごとの並びは touchNakamiOf が決める）
		if
			string.find(source, "local HIKEI_NAME_Y", 1, true)
			or string.find(source, "local HIKEI_NAME_HEIGHT", 1, true)
		then
			error("TouchControlsController.luau に名前の欄の位置の定数が残る")
		end
		-- 使用済みは「済」の札で出し、前の「使用済み」の文字を残さない
		for _, word in
			{
				"HikeiMai.touchNakamiOf(w, h, layout.hikeiMaiScale, layout.hikeiChiisai)",
				"card.name.TextSize = nakami.nameSize",
				-- 名前は、欄に収まらない時だけ字を縮める共通の口に通す（#424）
				"Ui.osameru(card.name, card.nameHaba, card.nameSize, card.nameKagen)",
				"nakami.name.width, nakami.nameSize, nakami.nameKagen",
				"card.used.TextSize = nakami.sumiSize",
				"MojiBun = HikeiMai.sumiText",
			}
		do
			if not string.find(source, word, 1, true) then
				error(`TouchControlsController.luau に「{word}」が無い`)
			end
		end
		if string.find(source, '"使用済み"', 1, true) then
			error("TouchControlsController.luau に「使用済み」の文字が残る")
		end
	end
)

test(
	"自分の秘計を使った枚の「済」の判子は、キーボードの札は 1.6 倍から戻し、長い表記の札は枚からはみ出さない倍率まで下げる",
	function()
		expect(HikeiMai.SUMI_POP).toBe(1.6)
		expect(HikeiMai.SUMI_POP_TIME).toBe(0.15)
		expect(HikeiMai.HIKARI_TIME).toBe(0.25)
		local function within(key: HikeiMai.Rect, k: number): boolean
			local cx, cy = key.x + key.width / 2, key.y + key.height / 2
			local w, h = key.width * k, key.height * k
			return cx - w / 2 >= -1e-9
				and cx + w / 2 <= HikeiMai.WIDTH + 1e-9
				and cy - h / 2 >= -1e-9
				and cy + h / 2 <= HikeiMai.HEIGHT + 1e-9
		end
		-- キーボードの「1」（1行）は 1.6 倍まで広げても枚に収まる
		local yoko = HikeiMai.haichiOf("1", "鬼神化")
		expect(yoko.kata).toBe("Yoko")
		expect(HikeiMai.sumiPopOf(yoko.key)).toBe(1.6)
		-- ゲームパッドの長い表記（2段）は、枚に収まる倍率まで下げ、1 より小さくしない
		for _, keyText in { "十字キー左", "十字キー上", "十字キー右", "ButtonX" } do
			for _, name in { "鬼神化", "大喝", "伏兵", "兵糧庫" } do
				local haichi = HikeiMai.haichiOf(keyText, name)
				local k = HikeiMai.sumiPopOf(haichi.key)
				expect(k >= 1 and k <= 1.6).toBe(true)
				expect(within(haichi.key, k)).toBe(true)
			end
		end
		local tate = HikeiMai.haichiOf("十字キー左", "鬼神化")
		expect(tate.kata).toBe("Tate")
		expect(HikeiMai.sumiPopOf(tate.key) < 1.6).toBe(true)
	end
)

test(
	"スマホの秘計の枚の「済」の判子は、枚の大きさと位置を変えずに、枚からはみ出さない倍率で広げる",
	function()
		local minText = Config.SmallScreen.MinTextSize
		local minTouch = Config.SmallScreen.MinTouchSize
		local checked = 0
		for width = 560, 2600, 80 do
			for height = 240, 1100, 40 do
				if width < height then
					continue
				end
				local layout = TouchLayout.compute(width, height)
				for slot, card in layout.hikei do
					local where = `{width}x{height} の {slot} 枚目`
					-- 枚は押せる大きさのまま（判子と光は枚の中だけで、枚を広げない）
					if math.min(card.width, card.height) * layout.scale < minTouch - 1e-9 then
						error(`{where}: 枚の短い辺が押せる大きさより小さい`)
					end
					local textSize, sumi = HikeiMai.touchSumiOf(card.width, card.height, layout.scale)
					local k = HikeiMai.sumiPopOf(sumi, card.width, card.height)
					expect(k >= 1 and k <= HikeiMai.SUMI_POP).toBe(true)
					local cx, cy = sumi.x + sumi.width / 2, sumi.y + sumi.height / 2
					local w, h = sumi.width * k, sumi.height * k
					if
						cx - w / 2 < -1e-9
						or cx + w / 2 > card.width + 1e-9
						or cy - h / 2 < -1e-9
						or cy + h / 2 > card.height + 1e-9
					then
						error(`{where}: 「済」の判子（{k} 倍）が枚からはみ出す`)
					end
					expect(textSize * layout.scale >= minText - 1e-9).toBe(true)
					checked += 1
				end
			end
		end
		expect(checked > 100).toBe(true)
		-- 枚の下に寄せた札なので、一番小さいスマホでは 1.6 倍まで広げられず、枚の下端に届く倍率まで下げる
		local small = TouchLayout.compute(560, 240)
		local card = small.hikei[1]
		local _, sumi = HikeiMai.touchSumiOf(card.width, card.height, small.scale)
		local k = HikeiMai.sumiPopOf(sumi, card.width, card.height)
		expect(k < HikeiMai.SUMI_POP).toBe(true)
		expect(sumi.y + sumi.height / 2 + sumi.height * k / 2).toBeNear(card.height)
		-- 枚の大きさを渡さなければ PC の枚（WIDTH x HEIGHT）で決める
		local key = HikeiMai.haichiOf("1", "鬼神化").key
		expect(HikeiMai.sumiPopOf(key)).toBe(HikeiMai.sumiPopOf(key, HikeiMai.WIDTH, HikeiMai.HEIGHT))
	end
)

test(
	"スマホの秘計の枚も、自分の秘計を使ったら PC の枚と同じ強さで金に光らせ、「済」を判子で広げる",
	function()
		expect(HikeiMai.HIKARI_TSUYOSA).toBe(0.2)
		local touch = testkit.readFile("src/client/Controllers/TouchControlsController.luau") :: string
		local hud = testkit.readFile("src/client/Controllers/HUDController.luau") :: string
		expect(touch ~= nil and hud ~= nil).toBe(true)
		for _, word in
			{
				"DaiEnshutsu.shinkiShiyoOf(",
				"HikeiMai.sumiPopOf(sumi, w, h)",
				"HikeiMai.SUMI_POP_TIME",
				"HikeiMai.HIKARI_TIME",
				"HikeiMai.HIKARI_TSUYOSA",
				'DaiEnshutsuKanri.katachiOf("Hikei")',
				"GekihaHyoji.isKeigen()",
				'Name = "Hikari"',
			}
		do
			if not string.find(touch, word, 1, true) then
				error(`TouchControlsController.luau に「{word}」が無い`)
			end
		end
		if not string.find(hud, "HikeiMai.HIKARI_TSUYOSA", 1, true) then
			error("HUDController.luau の光の強さが HikeiMai.HIKARI_TSUYOSA でない")
		end
	end
)

-- タブレット（#119 の PM判断 2026-10-31）の代表の寸法（安全な範囲の大きさ。縦横の向き）
local TABLETS = {
	{ 1180, 820 },
	{ 820, 1180 },
	{ 1024, 768 },
	{ 1024, 710 },
	{ 1133, 666 },
	{ 744, 1133 },
	{ 1366, 966 },
	{ 1280, 742 },
	{ 900, 700 },
	{ 1179, 819 },
}

test(
	"スマホの枚（通常の枚）の中の並びは今のまま（名前は上端 10 から高さ 44 の欄に 32、「済」は touchSumiOf）",
	function()
		for _, size in { { 844, 390 }, { 667, 317 }, { 560, 240 }, { 750, 311 }, { 1179, 761 }, { 1920, 1080 } } do
			local layout = TouchLayout.compute(size[1], size[2], nil, true)
			expect(layout.hikeiChiisai).toBe(false)
			local card = layout.hikei[1]
			local nakami =
				HikeiMai.touchNakamiOf(layout.hikeiMaiWidth, layout.hikeiMaiHeight, layout.hikeiMaiScale, false)
			expect({ nakami.name.x, nakami.name.y, nakami.name.width, nakami.name.height }).toEqual({
				HudKankaku.FudaYoko,
				10,
				card.width - HudKankaku.FudaYoko * 2,
				44,
			})
			expect(nakami.nameSize).toBe(32)
			expect(nakami.senY).toBe(32)
			local sumiSize, sumi = HikeiMai.touchSumiOf(card.width, card.height, layout.scale)
			expect(nakami.sumiSize).toBe(sumiSize)
			expect({ nakami.sumi.x, nakami.sumi.y, nakami.sumi.width, nakami.sumi.height }).toEqual({
				sumi.x,
				sumi.y,
				sumi.width,
				sumi.height,
			})
		end
	end
)

test(
	"タブレットの小さい秘計の枚は、どの名前も欄に入り、名前と「済」は読める大きさで重ならず、使用済みの判子も枚からはみ出さない（#119 の PM判断 2026-10-31）",
	function()
		local p = Config.TouchControls
		local minText = Config.SmallScreen.MinTextSize
		local minTouch = Config.SmallScreen.MinTouchSize
		for _, size in TABLETS do
			local where = `{size[1]}x{size[2]}`
			local layout = TouchLayout.compute(size[1], size[2], nil, false, true)
			expect(layout.hikeiChiisai).toBe(true)
			local w, h, k = layout.hikeiMaiWidth, layout.hikeiMaiHeight, layout.hikeiMaiScale
			expect({ w, h, k }).toEqual({ p.TabletHikeiWidth, p.TabletHikeiHeight, 1 })
			-- 押せる大きさ（見える枚と同じ範囲）
			expect(math.min(w, h) * k >= minTouch).toBe(true)
			local nakami = HikeiMai.touchNakamiOf(w, h, k, true)
			local name, sumi = nakami.name, nakami.sumi
			-- 名前の欄は枚の中で、一番長い名前も入る
			expect(name.x >= 0 and name.y >= 0 and name.x + name.width <= w and name.y + name.height <= h).toBe(true)
			expect(name.height >= nakami.nameSize).toBe(true)
			for _, text in names() do
				if BattleStatus.textWidth(text, nakami.nameSize) > name.width then
					error(`{where}: 「{text}」が名前の欄（幅 {name.width}）に入らない`)
				end
			end
			-- 「済」の札は名前の欄の下の、枚の中の真ん中
			expect(sumi.x >= 0 and sumi.x + sumi.width <= w and sumi.y + sumi.height <= h).toBe(true)
			expect(sumi.x + sumi.width / 2).toBeNear(w / 2)
			if sumi.y < name.y + name.height then
				error(`{where}: 「済」の札（上端 {sumi.y}）が名前の欄に重なる`)
			end
			expect(sumi.height >= nakami.sumiSize).toBe(true)
			-- 文字は読める下限を下回らない（実際の画面の大きさ）
			expect(nakami.nameSize * k >= minText).toBe(true)
			expect(nakami.sumiSize * k >= minText).toBe(true)
			expect(nakami.nameSize).toBe(HikeiMai.CHIISAI_NAME_SIZE)
			expect(nakami.sumiSize).toBe(HikeiMai.CHIISAI_SUMI_SIZE)
			-- 使用済みの斜めの線は名前の欄の真ん中を切る
			expect(nakami.senY).toBe(name.y + name.height / 2)
			-- 自分の秘計を使ったときの「済」の判子は、枚からはみ出さない倍率で広げる
			local pop = HikeiMai.sumiPopOf(sumi, w, h)
			expect(pop >= 1 and pop <= HikeiMai.SUMI_POP).toBe(true)
			local cx, cy = sumi.x + sumi.width / 2, sumi.y + sumi.height / 2
			expect(cx - sumi.width * pop / 2 >= -1e-9 and cx + sumi.width * pop / 2 <= w + 1e-9).toBe(true)
			expect(cy - sumi.height * pop / 2 >= -1e-9 and cy + sumi.height * pop / 2 <= h + 1e-9).toBe(true)
			-- 前の枚（通常の枚を倍率で縮めた大きさ）より、名前と「済」の文字は小さくし、枚は幅も高さも小さい
			local before = TouchLayout.compute(size[1], size[2])
			local beforeCard = before.hikei[1]
			expect(w * k < beforeCard.width * before.scale).toBe(true)
			expect(h * k < beforeCard.height * before.scale).toBe(true)
			expect(nakami.nameSize * k < HikeiMai.TOUCH_NAME_SIZE * before.scale).toBe(true)
		end
		-- iPad Air の横画面（倍率 1）では、名前 20・「済」14 ピクセル、枚は 88x56（前は名前 32・枚 140x96）
		local nakami = HikeiMai.touchNakamiOf(88, 56, 1, true)
		expect({ nakami.name.x, nakami.name.y, nakami.name.width, nakami.name.height }).toEqual({ 8, 6, 72, 24 })
		expect({ nakami.sumi.x, nakami.sumi.y, nakami.sumi.width, nakami.sumi.height }).toEqual({ 31, 32, 26, 18 })
		expect(HikeiMai.sumiPopOf(nakami.sumi, 88, 56)).toBe(HikeiMai.SUMI_POP)
	end
)

-- タッチの配置で操作ボタンを出していない間（#222 の PM判断 2026-12-03）の、PC の枚（キーの札つき）の並べ方。
-- 画面の大きさ（安全な範囲）と、スマホの小さい画面か・タブレットかから、タッチの配置の秘計の枚の範囲（実際の画面のピクセル）と並べ方
local function touchWakuAt(width: number, height: number, sumaho: boolean, tablet: boolean)
	local layout = TouchLayout.compute(width, height, nil, sumaho, tablet)
	local s = layout.scale
	local ichi, ni = layout.hikei[1], layout.hikei[2]
	local slotWidth, slotHeight, pitch = ichi.width * s, ichi.height * s, (ni.x - ichi.x) * s
	return HikeiMai.touchWakuOf(slotWidth, slotHeight, pitch), slotWidth, slotHeight, pitch, layout
end

-- ゲームパッドをつないだスマホの横画面・狭い PC の窓・幅 1000 に満たないタブレット（名前, 幅, 高さ, スマホの小さい画面, タブレット）。
-- 文字が読める下限に届く画面（安全な範囲が幅 566・高さ 324 以上）
local BOTAN_NASHI: { { any } } = {
	{ "iPhone 14（Studio の端末の模擬）", 749, 388, true, false },
	{ "iPhone 14 Pro Max", 844, 390, true, false },
	{ "狭い PC の窓", 900, 600, false, false },
	{ "低い PC の窓", 1468, 479, false, false },
	{ "幅 1000 に満たないタブレット", 960, 600, false, true },
}

test(
	"操作ボタンの無いタッチの配置では、キーの札つきの枚を、タッチの配置の秘計の枚の範囲へ比を変えずに収める",
	function()
		for _, gamen in BOTAN_NASHI do
			local where = gamen[1] :: string
			local waku, slotWidth, slotHeight, pitch = touchWakuAt(gamen[2], gamen[3], gamen[4], gamen[5])
			-- 枚は範囲からはみ出さず（縦横の比は UIScale の 1 つの倍率）、大きくはしない
			if
				HikeiMai.WIDTH * waku.scale > slotWidth + 1e-6
				or HikeiMai.HEIGHT * waku.scale > slotHeight + 1e-6
				or waku.scale > 1
			then
				error(`{where}: 枚（倍率 {waku.scale}）が範囲 {slotWidth}x{slotHeight} からはみ出す`)
			end
			-- 幅か高さのどちらかは範囲いっぱい（余計に縮めない）。縮めない画面は倍率 1
			expect(
				waku.scale == 1
					or math.abs(HikeiMai.WIDTH * waku.scale - slotWidth) < 1e-6
					or math.abs(HikeiMai.HEIGHT * waku.scale - slotHeight) < 1e-6
			).toBe(true)
			-- 枚の左端は、操作ボタンの枚の左端にそろう（枚どうしが重ならない）
			expect(math.abs((HikeiMai.WIDTH + waku.aida) * waku.scale - pitch) < 1e-6).toBe(true)
			expect(waku.aida >= 0).toBe(true)
		end
	end
)

test(
	"操作ボタンの無いタッチの配置の枚は、キーの札（十字キーの表記）と名前が読める下限を下回らず、枚に収まる",
	function()
		local minText = Config.SmallScreen.MinTextSize
		for _, gamen in BOTAN_NASHI do
			local where = gamen[1] :: string
			local waku = touchWakuAt(gamen[2], gamen[3], gamen[4], gamen[5])
			-- 実際の画面での文字の大きさ
			if waku.keySize * waku.scale < minText - 1e-6 or waku.nameSize * waku.scale < minText - 1e-6 then
				error(
					`{where}: 文字が読める下限より小さい（キー {waku.keySize}・名前 {waku.nameSize}・倍率 {waku.scale}）`
				)
			end
			-- 文字を小さくはしない
			expect(waku.keySize >= HikeiMai.KEY_SIZE and waku.nameSize >= HikeiMai.NAME_SIZE).toBe(true)
			for slot, binding in InputMap.Hikei do
				for _, key in { binding.labels.Keyboard, binding.labels.Gamepad } do
					for _, name in names() do
						local haichi = HikeiMai.haichiOf(key, name, waku.keySize, waku.nameSize)
						if not (inside(haichi.key) and inside(haichi.name)) then
							error(`{where}: {slot} 枚目の {name}（{key}）が枚からはみ出す`)
						end
						expect(overlaps(haichi.key, haichi.name)).toBe(false)
						-- 文字は札と欄の幅と高さに入る
						if
							BattleStatus.textWidth(key, waku.keySize) > haichi.key.width
							or BattleStatus.textWidth(HikeiMai.sumiText(), waku.keySize) > haichi.key.width
							or BattleStatus.textWidth(name, waku.nameSize) > haichi.name.width
							or waku.keySize > haichi.key.height
							or waku.nameSize > haichi.name.height
						then
							error(`{where}: {slot} 枚目の {name}（{key}）の文字が札か欄からはみ出す`)
						end
					end
				end
			end
		end
		-- iPhone 14 の横画面（749x388。倍率 0.606）は、枚を 0.758 倍に縮め、キーの札の文字を 14 → 16、名前は 18 のまま
		-- （実際の画面で 12.1 と 13.6 ピクセル）
		local waku = touchWakuAt(749, 388, true, false)
		expect(math.abs(waku.scale - 140 * (388 / 640) / 112) < 1e-9).toBe(true)
		expect({ waku.keySize, waku.nameSize }).toEqual({ 16, 18 })
		-- 縮めない画面（狭い PC の窓）は、PC の枚と同じ文字の大きさ
		local pc = touchWakuAt(900, 600, false, false)
		expect({ pc.scale, pc.keySize, pc.nameSize }).toEqual({ 1, HikeiMai.KEY_SIZE, HikeiMai.NAME_SIZE })
		-- 文字の大きさを渡さない並び（PC の配置）は前のまま
		expect(HikeiMai.haichiOf("十字キー左", "鬼神化", HikeiMai.KEY_SIZE, HikeiMai.NAME_SIZE)).toEqual(
			HikeiMai.haichiOf("十字キー左", "鬼神化")
		)
		expect(HikeiMai.keyWidthOf("1", HikeiMai.KEY_SIZE)).toBe(HikeiMai.keyWidthOf("1"))
	end
)

test(
	"十字キーの表記が札に入る大きさで文字を止める（幅 566・高さ 324 に満たない画面だけ、キーの札の文字が読める下限を少し下回る）",
	function()
		local minText = Config.SmallScreen.MinTextSize
		-- 境目の画面（戦闘の画面の倍率 0.506。枚の倍率 0.632）は下限に届く
		local sakai = touchWakuAt(567, 324, true, false)
		expect(sakai.keySize * sakai.scale >= minText).toBe(true)
		-- 667x317（倍率 0.495）は、キーの札の文字が 19 で止まり、実際の画面で 11.7 ピクセル（下限 12 に 0.3 足りない）。
		-- 名前は下限に届き、どの表記と名前も札と欄に入る
		local hikui, slotWidth, slotHeight = touchWakuAt(667, 317, true, false)
		expect(HikeiMai.WIDTH * hikui.scale <= slotWidth + 1e-6 and HikeiMai.HEIGHT * hikui.scale <= slotHeight + 1e-6).toBe(
			true
		)
		expect(hikui.keySize).toBe(19)
		expect(hikui.keySize * hikui.scale < minText and hikui.keySize * hikui.scale > minText - 0.3).toBe(true)
		expect(hikui.nameSize * hikui.scale >= minText).toBe(true)
		for _, binding in InputMap.Hikei do
			for _, key in { binding.labels.Keyboard, binding.labels.Gamepad } do
				for _, name in names() do
					local haichi = HikeiMai.haichiOf(key, name, hikui.keySize, hikui.nameSize)
					expect(inside(haichi.key) and inside(haichi.name)).toBe(true)
					expect(BattleStatus.textWidth(key, hikui.keySize) <= haichi.key.width).toBe(true)
					expect(BattleStatus.textWidth(name, hikui.nameSize) <= haichi.name.width).toBe(true)
					-- 1 つ大きい文字だと、十字キーの表記は札に入らない
					if key == binding.labels.Gamepad then
						local okii = HikeiMai.haichiOf(key, name, hikui.keySize + 1, hikui.nameSize)
						expect(BattleStatus.textWidth(key, hikui.keySize + 1) > okii.key.width).toBe(true)
					end
				end
			end
		end
		-- 欄の高さを超える文字にはしない
		local semai = HikeiMai.touchWakuOf(HikeiMai.WIDTH * 0.4, HikeiMai.HEIGHT, HikeiMai.WIDTH * 0.4 + 6)
		expect(semai.keySize <= HikeiMai.haichiOf("1", "鬼神化").key.height).toBe(true)
		expect(semai.nameSize <= HikeiMai.haichiOf("1", "鬼神化").name.height).toBe(true)
		-- 大きさが決まる前（0）は縮めない
		local zero = HikeiMai.touchWakuOf(0, 0, 0)
		expect({ zero.scale, zero.keySize, zero.nameSize, zero.aida }).toEqual({
			1,
			HikeiMai.KEY_SIZE,
			HikeiMai.NAME_SIZE,
			0,
		})
	end
)

test("今の言語が en なら、使用済みの印は英語で出る（#392）", function()
	Moji.setGengo("en")
	local ok, err = pcall(function()
		expect(HikeiMai.keyTextOf("1", true)).toBe("Used")
		expect(HikeiMai.keyTextOf("1", false)).toBe("1")
	end)
	-- ほかの spec は既定の ja で走る
	Moji.setGengo(Moji.KITEI)
	if not ok then
		error(err, 0)
	end
end)

test(
	"スマホの枚の「済」の札は今の言語の文の幅。日本語は 1 字ぶんのまま、英語は「Used」が入る幅で枚の内に収まる（#392）",
	function()
		local W, H = 140, 96
		local jaSize, ja = HikeiMai.touchSumiOf(W, H, 1)
		local jaChiisai = HikeiMai.touchNakamiOf(W, H, 1, true)
		Moji.setGengo("en")
		local ok, err = pcall(function()
			for _, scale in { 1, 0.6, 0.45 } do
				local size, en = HikeiMai.touchSumiOf(W, H, scale)
				expect(en.width > size).toBe(true)
				expect(en.width >= math.min(BattleStatus.textWidth("Used", size), W - HudKankaku.FudaYoko * 2)).toBe(
					true
				)
				-- 枚の真ん中に置き、枚の左右の余白の内に収める
				expect(en.x + en.width / 2).toBe(W / 2)
				expect(en.x >= HudKankaku.FudaYoko).toBe(true)
				expect(en.x + en.width <= W - HudKankaku.FudaYoko).toBe(true)
			end
			local size, en = HikeiMai.touchSumiOf(W, H, 1)
			expect(size).toBe(jaSize)
			expect({ en.y, en.height }).toEqual({ ja.y, ja.height })
			expect(en.width > ja.width).toBe(true)
			local chiisai = HikeiMai.touchNakamiOf(W, H, 1, true)
			expect(chiisai.sumi.width > jaChiisai.sumi.width).toBe(true)
			expect(chiisai.sumi.x + chiisai.sumi.width / 2).toBe(W / 2)
		end)
		-- ほかの spec は既定の ja で走る
		Moji.setGengo(Moji.KITEI)
		if not ok then
			error(err, 0)
		end
		-- 日本語は 1 字ぶんと左右の余白
		expect(ja.width - jaSize > 0).toBe(true)
		local _, mata = HikeiMai.touchSumiOf(W, H, 1)
		expect(mata).toEqual(ja)
	end
)

-- スマホとタブレットのタッチの配置の、秘計の枚の形（画面の大きさ・スマホの小さい画面か・タブレットか）
local OSAME_GAMEN: { { any } } = {
	{ 749, 388, true, false },
	{ 844, 390, true, false },
	{ 667, 317, true, false },
	{ 560, 240, true, false },
	{ 1179, 819, false, true },
	{ 1366, 966, false, true },
	{ 900, 700, false, true },
}

test(
	"スマホの枚の名前は、欄に収まる文は今までの大きさのまま。日本語の秘計の名前は全部、どの画面でも縮まない（#424）",
	function()
		local kazu = 0
		for _, gamen in OSAME_GAMEN do
			local layout = TouchLayout.compute(gamen[1], gamen[2], nil, gamen[3], gamen[4])
			local nakami = HikeiMai.touchNakamiOf(
				layout.hikeiMaiWidth,
				layout.hikeiMaiHeight,
				layout.hikeiMaiScale,
				layout.hikeiChiisai
			)
			-- 下限は今の大きさ以下で、画面で読める下限（MinTextSize）を下回らない
			expect(nakami.nameKagen <= nakami.nameSize).toBe(true)
			expect(nakami.nameKagen).toBe(MojiOsame.yomeruKagenOf(nakami.nameSize, layout.hikeiMaiScale))
			if nakami.nameKagen < nakami.nameSize then
				expect(nakami.nameKagen * layout.hikeiMaiScale >= Config.SmallScreen.MinTextSize - 1e-9).toBe(true)
			end
			for id in Hikei.definitions do
				local name = Hikei.nameOf(id)
				local size, fits =
					MojiOsame.sizeOf(BattleStatus.textWidth, name, nakami.name.width, nakami.nameSize, nakami.nameKagen)
				kazu += 1
				if size ~= nakami.nameSize or not fits then
					error(
						`{gamen[1]}x{gamen[2]} の枚の「{name}」の文字が {nakami.nameSize} から {size} に変わる`
					)
				end
			end
		end
		expect(kazu >= 8 * #OSAME_GAMEN).toBe(true)
	end
)

test(
	"スマホの枚の名前は、欄に収まらない長い名前だけ、読める下限までの間で縮める。訳と欄は変えない（#424）",
	function()
		local layout = TouchLayout.compute(749, 388, nil, true, false)
		local nakami = HikeiMai.touchNakamiOf(layout.hikeiMaiWidth, layout.hikeiMaiHeight, layout.hikeiMaiScale, false)
		expect(nakami.name.width).toBe(140 - HudKankaku.FudaYoko * 2)
		expect(nakami.nameSize).toBe(32)
		Moji.setGengo("en")
		local ok, err = pcall(function()
			local name = Hikei.nameOf("Daikakei")
			expect(name).toBe("Great Fire")
			local size =
				MojiOsame.sizeOf(BattleStatus.textWidth, name, nakami.name.width, nakami.nameSize, nakami.nameKagen)
			expect(size < nakami.nameSize).toBe(true)
			expect(size >= nakami.nameKagen).toBe(true)
			-- 短い名前は英語でも今までの大きさ
			expect(
				(
					MojiOsame.sizeOf(
						BattleStatus.textWidth,
						"Taunt",
						nakami.name.width,
						nakami.nameSize,
						nakami.nameKagen
					)
				)
			).toBe(nakami.nameSize)
		end)
		-- ほかの spec は既定の ja で走る
		Moji.setGengo(Moji.KITEI)
		if not ok then
			error(err, 0)
		end
	end
)
