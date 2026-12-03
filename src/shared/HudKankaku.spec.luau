--!strict
local Config = require("./Config")
local GekihaEnshutsu = require("./GekihaEnshutsu")
local HudKankaku = require("./HudKankaku")
local TouchLayout = require("./TouchLayout")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local NAMES = { "WakuYoko", "WakuTate", "FudaYoko", "FudaTate", "Dan", "Kumi", "Retsu" }

test("間隔の値は 4 の倍数の段階（4・8・12・16）から選ぶ", function()
	for _, name in NAMES do
		local value = (HudKankaku :: any)[name]
		expect(type(value)).toBe("number")
		if not table.find({ 4, 8, 12, 16 }, value) then
			error(`{name} が {value}（4・8・12・16 のどれでもない）`)
		end
	end
end)

test(
	"小さい札より枠と帯の内側を広くあけ、項目の中より項目のまとまりどうしを広くあける",
	function()
		expect(HudKankaku.FudaYoko <= HudKankaku.WakuYoko).toBe(true)
		expect(HudKankaku.FudaTate <= HudKankaku.WakuTate).toBe(true)
		expect(HudKankaku.Dan <= HudKankaku.Kumi).toBe(true)
		expect(HudKankaku.Kumi < HudKankaku.Retsu).toBe(true)
		-- 左右の余白は上下より広い（横長の枠と帯の端の文字を、枠の縁から離す）
		expect(HudKankaku.WakuYoko > HudKankaku.WakuTate).toBe(true)
	end
)

test(
	"左下の体力の枠・秘計の枚・保護の表示・撃破の表示は、決まりの値で並べる（同じ値を数で書き直さない）",
	function()
		local hud = testkit.readFile("src/client/Controllers/HUDController.luau") :: string
		expect(hud ~= nil).toBe(true)
		for _, line in
			{
				"local PANEL_PADDING = HudKankaku.WakuYoko",
				"local NARABI = TairyokuWaku.narabi()",
				"local haichi = HikeiMai.haichiOf(keyText, definition.displayName, keySize, nameSize)",
				"Position = UDim2.fromOffset(PANEL_PADDING, TairyokuWaku.HOGO_JIKAN_Y)",
			}
		do
			if not string.find(hud, line, 1, true) then
				error(`HUDController.luau に「{line}」が無い`)
			end
		end
		-- 左下の枠の見出し・ゲージ・体力の数の欄と、2行の上下の余白（並びは TairyokuWaku.narabi）
		local waku = testkit.readFile("src/shared/TairyokuWaku.luau") :: string
		expect(waku ~= nil).toBe(true)
		for _, line in
			{
				"local gaugeX = left + TairyokuWaku.MIDASHI_WIDTH + HudKankaku.Kumi",
				"gaugeWidth = MIGI - TairyokuWaku.SUU_WIDTH - HudKankaku.Retsu - gaugeX",
				"row1Y = HudKankaku.WakuTate + half,",
				"row2Y = TairyokuWaku.HEIGHT - HudKankaku.WakuTate - half,",
				"local MIGI = TairyokuWaku.WIDTH - HudKankaku.WakuYoko",
			}
		do
			if not string.find(waku, line, 1, true) then
				error(`TairyokuWaku.luau に「{line}」が無い`)
			end
		end
		-- 秘計の枚の中は小さい札の余白（並びは HikeiMai.haichiOf）
		local mai = testkit.readFile("src/shared/HikeiMai.luau") :: string
		expect(mai ~= nil).toBe(true)
		if not string.find(mai, "local padX, padY = HudKankaku.FudaYoko, HudKankaku.FudaTate", 1, true) then
			error("HikeiMai.luau が枚の内側を小さい札の余白で並べない")
		end
		-- 撃破の表示の「撃破」と数字の間は、PC もタッチの配置も Kumi（同じ並びの GekihaEnshutsu.wakuOf。#221）
		local gekiha = testkit.readFile("src/client/GekihaHyoji.luau") :: string
		expect(gekiha ~= nil).toBe(true)
		if not string.find(gekiha, "GekihaEnshutsu.wakuOf(", 1, true) then
			error("GekihaHyoji.luau が GekihaEnshutsu.wakuOf で並べない")
		end
		for _, bairitsu in { 1, 0.75, 0.4 } do
			local narabi = GekihaEnshutsu.wakuOf(bairitsu)
			expect(narabi.label.x - narabi.countRight).toBe(HudKankaku.Kumi)
		end
		-- タッチの配置だけの別の並び（横書きの「撃破」）を表示の側に残さない
		if
			string.find(gekiha, "横書きの「撃破」は左", 1, true)
			or string.find(gekiha, "wakuOf(touchActive", 1, true)
		then
			error("GekihaHyoji.luau にタッチの配置だけの並びが残っている")
		end
	end
)

test(
	"幅の狭い枠（ミニマップの詳細）の内側の左右は、4 の倍数の段階で小さい札以上・枠と帯より狭く、詳細の行はこの値で並べる",
	function()
		local value = HudKankaku.SemaiWakuYoko
		if not table.find({ 4, 8, 12, 16 }, value) then
			error(`SemaiWakuYoko が {value}（4・8・12・16 のどれでもない）`)
		end
		expect(HudKankaku.FudaYoko <= value).toBe(true)
		expect(value < HudKankaku.WakuYoko).toBe(true)
		-- 詳細の行は ShosaiWaku が並べ、MinimapController はその並べ方で置く（#119 の PM判断 10/22 15:54 で3行にした）
		local ShosaiWaku = require("./ShosaiWaku")
		expect(ShosaiWaku.YOKO).toBe(value)
		local kumi = ShosaiWaku.kumiOf({
			name = "◆ 上忍3",
			fuda = "苦戦",
			jotai = "交戦 vs 上忍1",
			heisu = "兵力 90",
			shiki = "士気 50",
		}, function(text: string, size: number): number
			return (utf8.len(text) :: number) * size * 0.6
		end)
		for name, ran in { butai = kumi.butai, jotai = kumi.jotai, heiryoku = kumi.heiryoku } do
			if not ran or ran.x ~= value then
				error(`詳細の {name} の左端が SemaiWakuYoko でない`)
			end
		end
		for name, ran in { fuda = kumi.fuda, shiki = kumi.shiki } do
			if not ran or ShosaiWaku.WIDTH - (ran.x + ran.width) ~= value then
				error(`詳細の {name} の右端が SemaiWakuYoko でない`)
			end
		end
		local minimap = testkit.readFile("src/client/Controllers/MinimapController.luau") :: string
		expect(minimap ~= nil).toBe(true)
		for _, line in
			{
				"local kumi = ShosaiWaku.kumiOf(text, measure, shosaiCompact)",
				"label.Position = UDim2.fromOffset(ran.x, ran.y)",
				"label.Size = UDim2.fromOffset(ran.width, ran.height)",
			}
		do
			if not string.find(minimap, line, 1, true) then
				error(`MinimapController.luau に「{line}」が無い`)
			end
		end
	end
)

-- 部品と部品の間と画面の端からの余白（#182 の PM判断 10/21 11:50）。散らばっていた今の値を役割ごとの名前に移した。
-- 一律 12 にはそろえない。そろえるときは、狭い画面の実描画を見てから、この表と下の配置の検査を一緒に直す
local KANKAKU_IMA = {
	Hashi = 24,
	TsumiHogo = 6,
	TsumiSerifu = 12,
	Narabi = 6,
	TonariRenzoku = 4,
	TonariShosai = 6,
	TonariShirase = 12,
	TonariKazari = 8,
}

test(
	"部品と部品の間と画面の端からの余白は、役割ごとの名前に今の値のまま置く（一律 12 にそろえない）",
	function()
		for name, value in KANKAKU_IMA do
			local actual = (HudKankaku :: any)[name]
			if actual ~= value then
				error(`{name} が {actual}（今の値は {value}）`)
			end
		end
		-- タッチの配置の画面の端は Config.luau の TouchControls 節に置いたまま、HUD と同じ値
		expect(Config.TouchControls.Margin).toBe(HudKankaku.Hashi)
	end
)

-- 間隔を読むファイルごとに、あるはずの行（has）と、写しの数の行（old。まとめる前の書き方）
local YOMU_FILES: { { path: string, has: { string }, old: { string } } } = {
	{
		path = "src/client/Controllers/HUDController.luau",
		has = {
			"local HudKankaku = require(ReplicatedStorage.Shared.HudKankaku)",
			"local MARGIN = HudKankaku.Hashi",
			"local HIKEI_GAP = HudKankaku.Narabi",
			"local HIKEI_ABOVE = HudKankaku.TonariRenzoku * 2 + GekihaEnshutsu.RENZOKU_HEIGHT",
			"local HOGO_GAP = HudKankaku.TsumiHogo",
			"-(MARGIN + above)",
		},
		old = {
			"local MARGIN = 24",
			"local HIKEI_GAP = 6",
			"local HOGO_GAP = 6",
			"GEKIHASU_HEIGHT + 10",
		},
	},
	{
		path = "src/shared/TouchLayout.luau",
		has = {
			'local HudKankaku = require("./HudKankaku")',
			"local SCREEN_MARGIN = HudKankaku.Hashi",
			"local NOTICE_RIGHT = SCREEN_MARGIN + MINIMAP_SIZE + HudKankaku.TonariShirase",
			"local NOTICE_ITEM_HEIGHT = 56 + HudKankaku.Narabi",
			"local SHOSAI_GAP = HudKankaku.TonariShosai",
			"local HOGO_GAP = HudKankaku.TsumiHogo",
			"local PC_SERIFU_BOTTOM = SCREEN_MARGIN + STATUS_HEIGHT + HudKankaku.TsumiSerifu",
			"local PC_HIKEI_GAP = HudKankaku.Narabi",
			"local PC_RENZOKU_GAP = HudKankaku.TonariRenzoku",
			"local PC_HIKEI_ABOVE = PC_RENZOKU_GAP * 2 + PC_RENZOKU_HEIGHT",
		},
		old = {
			"local SCREEN_MARGIN = 24",
			"local NOTICE_RIGHT = 236",
			"56 + 6",
			"local SHOSAI_GAP = 6",
			"local HOGO_GAP = 6",
			"local PC_HIKEI_GAP = 6",
			"local PC_HIKEI_ABOVE = 10",
		},
	},
	{
		path = "src/shared/GekihaEnshutsu.luau",
		has = {
			'local HudKankaku = require("./HudKankaku")',
			"local PC_GAP = HudKankaku.TonariKazari",
			"local SCREEN_MARGIN = HudKankaku.Hashi",
			"local HOGO_GAP = HudKankaku.TsumiHogo",
		},
		old = { "local PC_GAP = 8", "local SCREEN_MARGIN = 24", "local HOGO_GAP = 6" },
	},
	{
		path = "src/client/GekihaHyoji.luau",
		has = { "local MARGIN = HudKankaku.Hashi", "local HUD_LIFT = 46 + HudKankaku.TsumiHogo" },
		old = { "local MARGIN = 24", "local HUD_LIFT = 52" },
	},
	{
		-- 戦闘中の台詞と勝利の会話の、画面の上部の会話の枠（#125 の PM判断 2026-11-10 18:03 で左下の枠をやめた）
		path = "src/client/KaiwaMado.luau",
		has = {
			"local HudKankaku = require(ReplicatedStorage.Shared.HudKankaku)",
			"hashi = HudKankaku.Hashi,",
			"hashi = HudKankaku.Hashi * s,",
		},
		old = { "hashi = 24", "local MARGIN = 24" },
	},
	{
		path = "src/client/Controllers/MinimapController.luau",
		has = { "local SHOSAI_GAP = HudKankaku.TonariShosai" },
		old = { "local SHOSAI_GAP = 6" },
	},
	{
		path = "src/client/Controllers/HikeiNoticeController.luau",
		has = {
			"local HudKankaku = require(ReplicatedStorage.Shared.HudKankaku)",
			"local RIGHT = Ui.Minimap.Right + Ui.Minimap.Size + HudKankaku.TonariShirase",
			"local GAP = HudKankaku.Narabi",
		},
		old = { "Ui.Minimap.Size + 12", "local GAP = 6" },
	},
	{
		path = "src/client/Ui.luau",
		has = { "local HudKankaku = require(ReplicatedStorage.Shared.HudKankaku)", "Right = HudKankaku.Hashi," },
		old = { "Right = 24," },
	},
}

test(
	"HUD の部品と TouchLayout・GekihaEnshutsu は、部品と部品の間と画面の端からの余白を HUD の間隔の決まりから読み、写しの数を持たない",
	function()
		for _, file in YOMU_FILES do
			local source = testkit.readFile(file.path) :: string
			if source == nil then
				error(`{file.path} を読めない`)
			end
			for _, line in file.has do
				if not string.find(source, line, 1, true) then
					error(`{file.path} に「{line}」が無い`)
				end
			end
			for _, line in file.old do
				if string.find(source, line, 1, true) then
					error(`{file.path} に写しの数の「{line}」が残る`)
				end
			end
		end
	end
)

local function expectRect(name: string, actual: TouchLayout.Rect?, expected: { number })
	if actual == nil then
		error(`{name} が無い`)
	end
	local r = actual :: TouchLayout.Rect
	for index, key in { "x", "y", "width", "height" } do
		local value = (r :: any)[key]
		if math.abs(value - expected[index]) > 1e-5 then
			error(`{name} の {key} が {value}（今の値は {expected[index]}）`)
		end
	end
end

local function hasRect(list: { TouchLayout.Rect }, expected: { number }): boolean
	for _, r in list do
		if
			math.abs(r.x - expected[1]) <= 1e-5
			and math.abs(r.y - expected[2]) <= 1e-5
			and math.abs(r.width - expected[3]) <= 1e-5
			and math.abs(r.height - expected[4]) <= 1e-5
		then
			return true
		end
	end
	return false
end

-- 代表の窓と端末の配置（x, y, 幅, 高さ）。HUD の間隔の決まりに移す前（ff42b35）の配置の計算と同じ値（PC の右下の一群は、
-- #182 の PM判断 10/21 20:52 で連続撃破の帯を撃破数の直上に空けた後の値）。
-- Studio の窓（ViewportSize 1179x819）の安全な範囲は 1179x761（上のバーの 58 を除く）。#182 の PM判断 2026-10-22 18:46 で、
-- 左下の体力の枠を撃破の表示と同じ高さ 72 にし、枠の上の操作の案内を消して、台詞を枠の上 12（TsumiSerifu）まで下げた
test(
	"部品と部品の間と画面の端からの余白で決まる PC の配置は、Studio の窓で今の値のまま",
	function()
		local width, height = 1179, 761
		local screens = TouchLayout.pcScreensOf(width, height, 3)
		expectRect("左下の体力の枠", screens.Status, { 24, 665, 460, 72 })
		expect(screens.Hint).toBe(nil)
		expectRect("台詞", screens.Serifu, { 24, 557, 440, 96 })
		-- 撃破の表示は右上（トップバーの空きの中。上部の戦況の右へ 10 あけて、幅に合わせて少し縮める）。連続撃破の帯は撃破の直下、
		-- 秘計の枚は画面の下の余白にそろえる（#182 の本人の指定 2026-11-07）
		local gekihasuScale = 275.5 / 280
		expectRect("撃破の表示", screens.Gekihasu, { 879.5, -52, 275.5, 96 * gekihasuScale })
		expectRect("連続撃破の帯", screens.Renzoku, { 879.5, -52 + 96 * gekihasuScale + 4, 275.5, 28 })
		expectRect("秘計の枚の並び", screens.Hikei, { 807, 679, 348, 58 })
		expectRect("ミニマップ", screens.Minimap, { 955, 84, 200, 200 })
		expectRect("秘計の知らせの並び", screens.HikeiNotice, { 623, 84, 320, 248 })
		-- 詳細は上段と下段の2段（#119 の PM判断 2026-10-23 20:01。段 76 と間 6）
		expectRect("見ている部隊の詳細", TouchLayout.pcButaiShosaiOf(width, height, 3), { 955, 290, 200, 158 })
		local card, basho = TouchLayout.pcKoteiFudaOf(width, height, 3)
		expectRect("中にいる拠点の固定札", card, { 309.5, 82, 200, 50 })
		expect(basho).toBe("BelowStatusLeft")
		-- 再出撃の保護の間（52 上へ寄せる）の、保護の表示と、上へ寄せた台詞
		local obstacles = GekihaEnshutsu.pcObstaclesOf(width, height, 3, 52)
		for _, expected in { { 24, 613, 300, 46 }, { 24, 505, 440, 96 } } do
			if not hasRect(obstacles, expected) then
				error(
					`撃破の飾りが避ける部品に ({expected[1]}, {expected[2]}) の {expected[3]}x{expected[4]} が無い`
				)
			end
		end
		local pcBasho = GekihaEnshutsu.pcBashoOf(width, height, 3, 0)
		expectRect("節目の大見出し", pcBasho.fushime, { 835, 591, 320, 80 })
		expectRect("連続撃破の札", pcBasho.renzoku, { 987, -52 + 96 * gekihasuScale + 4, 168, 28 })
	end
)

test(
	"部品と部品の間と画面の端からの余白で決まるタッチの配置は、Studio の窓と iPhone SE で今の値のまま",
	function()
		local layout = TouchLayout.compute(1179, 761)
		expect(layout.scale).toBe(1)
		expectRect("通常攻撃", layout.attack, { 857, 551, 140, 140 })
		expectRect("チャージ攻撃", layout.chargeKogeki, { 735, 566, 110, 110 })
		-- ガードは通常攻撃のすぐ上（横の中心が同じ）、奥義は前のガードの場所（#144 の PM判断 2026-11-12。前はガード 1061・奥義 955）
		expectRect("ガード", layout.guard, { 880, 445, 94, 94 })
		expectRect("奥義", layout.ougi, { 1061, 445, 94, 94 })
		expectRect("秘計の枚 1", layout.hikei[1], { 24, 92, 140, 96 })
		expectRect("秘計の枚 2", layout.hikei[2], { 176, 92, 140, 96 })
		expectRect("秘計の枚 3", layout.hikei[3], { 328, 92, 140, 96 })
		expectRect("台詞", layout.serifu, { 24, 505, 360, 108 })
		expectRect("秘計の知らせの並び", layout.hikeiNotice, { 623, 84, 320, 62 })
		expectRect("見ている部隊の詳細", layout.butaiShosai, { 743, 158, 200, 158 })
		expect(layout.butaiShosaiCompact).toBe(false)
		expectRect("中にいる拠点の固定札", layout.koteiFuda, { 955, 8, 200, 50 })
		expect(layout.koteiFudaBasho).toBe("TopRight")

		local se = TouchLayout.compute(667, 317)
		expect(se.scale).toBeNear(0.495312, 1e-5)
		expectRect("iPhone SE の通常攻撃", se.attack, { 1002.826498, 458.29653, 140, 140 })
		expectRect("iPhone SE のチャージ攻撃", se.chargeKogeki, { 880.826498, 473.29653, 110, 110 })
		expectRect("iPhone SE のガード", se.guard, { 1025.826498, 352.29653, 94, 94 })
		expectRect("iPhone SE の奥義", se.ougi, { 1228.624606, 352.29653, 94, 94 })
		expectRect("iPhone SE の秘計の枚 1", se.hikei[1], { 24, 92, 140, 96 })
		expectRect("iPhone SE の台詞", se.serifu, { 24, 290.728464, 670.90512, 201.271536 })
		expectRect(
			"iPhone SE の秘計の知らせの並び",
			se.hikeiNotice,
			{ 556.861649, 84, 553.762956, 107.291573 }
		)
		-- スマホの判断を渡さない iPhone SE の大きさは、通常攻撃の上のガードが詳細の2段の場所を使うので詳細を置かず、
		-- 秘計の知らせの下の空きに通常の固定札を置く（#144 の PM判断 2026-11-12。前は省スペースの2段の詳細
		-- (764.522758, 203.291573) と、下の段の真ん中の省スペース版の固定札。実際のスマホはもともと詳細を出さない）
		expect(se.butaiShosai).toBe(nil)
		expect(se.butaiShosaiCompact).toBe(false)
		expectRect(
			"iPhone SE の中にいる拠点の固定札",
			se.koteiFuda,
			{ 706.90512, 203.291573, 346.101848, 86.525462 }
		)
		expect(se.koteiFudaBasho).toBe("FreeSpace")
		expect(se.koteiFudaCompact).toBe(false)
	end
)
