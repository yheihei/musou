--!strict
local Config = require("./Config")
local HikeiNoticeOrikaeshi = require("./HikeiNoticeOrikaeshi")
local HudKankaku = require("./HudKankaku")
local KaiwaWaku = require("./KaiwaWaku")
local TouchLayout = require("./TouchLayout")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

type Rect = TouchLayout.Rect

local function scaled(r: Rect, s: number): Rect
	return { x = r.x * s, y = r.y * s, width = r.width * s, height = r.height * s }
end

-- 部品の範囲を、実際の画面の整数のピクセルへ外側に丸める（操作ボタンは左上が整数へ切り下がって出る。Sumiobi.spec と同じ）
local function sotoOf(o: Rect): Rect
	local x, y = math.floor(o.x), math.floor(o.y)
	return {
		x = x,
		y = y,
		width = math.ceil(o.x + o.width - 1e-6) - x,
		height = math.ceil(o.y + o.height - 1e-6) - y,
	}
end

-- 画面の上部の会話の枠（KaiwaMado と同じ材料から。Sumiobi.spec の touchKaiwaOf・sumahoKaiwaOf と同じ）。gyo は本文の行数、
-- mai は持ち込んだ秘計の枚の数。スマホの小さい画面は 2 行（トップバーは 58）
local HASHI = 24
local function kaiwaOf(layout: TouchLayout.Layout, gyo: number, mai: number, sumaho: boolean?): Rect
	local k = layout.scale
	local screens = TouchLayout.screensOf(layout.width, layout.height, nil, k)
	local hidari = screens.Gekihasu
	local migi, shita = hidari.x + hidari.width, hidari.y + hidari.height
	for slot = 1, math.min(mai, #layout.hikei) do
		local each = layout.hikei[slot]
		migi = math.max(migi, each.x + each.width)
		shita = math.max(shita, each.y + each.height)
	end
	local fuda = layout.koteiFuda
	local waku = KaiwaWaku.kihonOf({
		width = layout.width * k,
		height = layout.height * k,
		jokyo = scaled(screens.BattleStatus, k),
		minimap = scaled(screens.Minimap, k),
		hidariue = scaled({ x = hidari.x, y = hidari.y, width = migi - hidari.x, height = shita - hidari.y }, k),
		hashi = HASHI * k,
		sumaho = if sumaho then true else nil,
		topbar = if sumaho then { height = 58, left = 0, right = layout.width * k } else nil,
		yokeru = if sumaho and fuda then { scaled(fuda, k) } else nil,
	})
	local honbun = math.ceil(waku.moji * Config.KaiwaWaku.GyoTakasa) * (if sumaho then 2 else gyo)
	return KaiwaWaku.rectOf(waku, KaiwaWaku.takasaOf(waku, honbun, waku.moji, true))
end

-- 文の高さの見積もり（1行の高さは文字の大きさ。Sumiobi.spec の oriTakasaOf と同じ数え方）。見出し（GothamBlack 24）は全角を
-- 文字の大きさ・半角を 0.6 倍、添える文（Gotham 14）は Sumiobi.spec の byogaHaba と同じ全角 0.75 倍・半角 0.55 倍。
-- 実際の行数と高さは Roblox の描画で決まる（HikeiNoticeController が List の Attribute の SaigoOrikaeshi に書く）
local function mitsumori(moji: number, zenkaku: number, hankaku: number): HikeiNoticeOrikaeshi.Hakaru
	return function(text: string, haba: number): number
		local gyo, x = 1, 0
		for _, code in utf8.codes(text) do
			local w = (if code < 128 then hankaku else zenkaku) * moji
			if x + w > haba + 1e-9 then
				gyo += 1
				x = 0
			end
			x += w
		end
		return gyo * moji
	end
end
local titleTakasa = mitsumori(24, 1, 0.6)
local detailTakasa = mitsumori(14, 0.75, 0.55)

type Bamen = {
	layout: TouchLayout.Layout,
	kaiwa: Rect?,
	x: number,
	y: number,
	botan: { HikeiNoticeOrikaeshi.Buhin },
	hoka: { HikeiNoticeOrikaeshi.Buhin },
}

local function bamenOf(
	width: number,
	height: number,
	sumaho: boolean?,
	tablet: boolean?,
	gyo: number,
	mai: number
): Bamen
	local layout = TouchLayout.compute(width, height, nil, sumaho, tablet)
	local kaiwa = if gyo > 0 then kaiwaOf(layout, gyo, mai, sumaho) else nil
	local botan, hoka = HikeiNoticeOrikaeshi.buhinOf(layout, kaiwa)
	local x, y = HikeiNoticeOrikaeshi.hidariueOf(scaled(layout.hikeiNotice, layout.scale), kaiwa)
	return { layout = layout, kaiwa = kaiwa, x = x, y = y, botan = botan, hoka = hoka }
end

-- 実物の並びの範囲で寄せた場面。HikeiNoticeController の並びの枠（List）は、タッチの配置でも PC と同じ MAX_NOTICES（4）件ぶんの
-- 高さ（(HEIGHT + 知らせどうしの間) × 4 × 並びの倍率）で、その範囲が会話の枠に掛かれば中身を枠の下へ寄せる（applyOshi）。
-- bamenOf の範囲は TouchLayout の hikeiNotice（HikeiNoticeMax の 1 件ぶん）なので、会話の枠が左上の秘計の枚の下へ回った画面
-- （枠の上端が 1 件目の下端より下）では、bamenOf は寄らず、実物は寄って操作ボタンの高さまで下がる
local JITSU_KENSU = 4
local function jitsuOf(b: Bamen): Bamen
	local narabi = scaled(b.layout.hikeiNotice, b.layout.scale)
	narabi.height = (HikeiNoticeOrikaeshi.HEIGHT + HudKankaku.Narabi) * JITSU_KENSU * b.layout.hikeiNoticeScale
	local x, y = HikeiNoticeOrikaeshi.hidariueOf(narabi, b.kaiwa)
	return { layout = b.layout, kaiwa = b.kaiwa, x = x, y = y, botan = b.botan, hoka = b.hoka }
end

local function kekkaOf(b: Bamen, title: string, detail: string, kugiri: { string }?): HikeiNoticeOrikaeshi.Kekka
	return HikeiNoticeOrikaeshi.orikaeshiOf({
		x = b.x,
		y = b.y,
		haba = b.layout.hikeiNoticeWidth,
		scale = b.layout.hikeiNoticeScale,
		title = title,
		detail = detail,
		detailKugiri = kugiri,
		botan = b.botan,
		hoka = b.hoka,
		gap = HikeiNoticeOrikaeshi.gapOf(b.layout),
		titleTakasa = titleTakasa,
		detailTakasa = detailTakasa,
	})
end

-- 次の置き場所「体力の枠の上・左端」。stick は移動スティックを出す範囲を避けるか
local function okibaOf(
	b: Bamen,
	title: string,
	detail: string,
	kugiri: { string }?,
	stick: boolean
): HikeiNoticeOrikaeshi.Okiba
	local hoka = table.clone(b.hoka)
	if stick then
		table.insert(hoka, HikeiNoticeOrikaeshi.stickOf(b.layout))
	end
	local botan: { HikeiNoticeOrikaeshi.Buhin } = {}
	for _, each in b.botan do
		table.insert(botan, { name = each.name, rect = sotoOf(each.rect) })
	end
	return HikeiNoticeOrikaeshi.tairyokuUeOf({
		status = HikeiNoticeOrikaeshi.statusOf(b.layout),
		gamenHaba = b.layout.width * b.layout.scale,
		gamenTakasa = b.layout.height * b.layout.scale,
		haba = b.layout.hikeiNoticeWidth,
		scale = b.layout.hikeiNoticeScale,
		title = title,
		detail = detail,
		detailKugiri = kugiri,
		botan = botan,
		hoka = hoka,
		gap = HikeiNoticeOrikaeshi.gapOf(b.layout),
		titleTakasa = titleTakasa,
		detailTakasa = detailTakasa,
	})
end

-- 次の置き場所「上部の戦況の帯の下・会話の枠の上」。操作ボタンは丸め、移動スティックを出す範囲も避ける
local function senkyoShitaOf(b: Bamen, title: string, detail: string, kugiri: { string }?): HikeiNoticeOrikaeshi.Okiba
	local hoka = table.clone(b.hoka)
	table.insert(hoka, HikeiNoticeOrikaeshi.stickOf(b.layout))
	local botan: { HikeiNoticeOrikaeshi.Buhin } = {}
	for _, each in b.botan do
		table.insert(botan, { name = each.name, rect = sotoOf(each.rect) })
	end
	return HikeiNoticeOrikaeshi.senkyoShitaOf({
		senkyo = HikeiNoticeOrikaeshi.senkyoOf(b.layout),
		kaiwa = b.kaiwa,
		gamenHaba = b.layout.width * b.layout.scale,
		gamenTakasa = b.layout.height * b.layout.scale,
		x = b.x,
		haba = b.layout.hikeiNoticeWidth,
		scale = b.layout.hikeiNoticeScale,
		title = title,
		detail = detail,
		detailKugiri = kugiri,
		botan = botan,
		hoka = hoka,
		gap = HikeiNoticeOrikaeshi.gapOf(b.layout),
		aida = Config.KaiwaWaku.Aida,
		titleTakasa = titleTakasa,
		detailTakasa = detailTakasa,
	})
end

local function haniOf(b: Bamen, k: HikeiNoticeOrikaeshi.Kekka): Rect
	local s = b.layout.hikeiNoticeScale
	return { x = b.x, y = b.y, width = k.haba * s, height = k.takasa * s }
end

-- 絞った知らせと、丸めた操作ボタンのいちばん小さい間（実際のピクセル）
local function botanAidaOf(b: Bamen, k: HikeiNoticeOrikaeshi.Kekka): number
	local hani = haniOf(b, k)
	local saisho = math.huge
	for _, each in b.botan do
		local r = sotoOf(each.rect)
		local aida = math.max(
			math.max(r.x - (hani.x + hani.width), hani.x - (r.x + r.width)),
			math.max(r.y - (hani.y + hani.height), hani.y - (r.y + r.height))
		)
		saisho = math.min(saisho, aida)
	end
	return saisho
end

local MIJIKAI = { "兵糧庫", "Player1が発動" }
local NAGAI = { "兵糧庫", "Player1の効果が打ち消された" }
local SHIPPAI = { "秘計", "その番号の秘計は持ち込んでいません" }
-- 添える文の区切り（HikeiNotice.detailKugiriOf と同じ）
local MIJIKAI_KUGIRI = { "Player1が", "発動" }
local NAGAI_KUGIRI = { "Player1の", "効果が", "打ち消された" }
local SHIPPAI_KUGIRI = { "その番号の", "秘計は", "持ち込んで", "いません" }

test(
	"端末の判断なしのタッチの配置で会話の枠が 4 行の 660x465・700x470・750x475 は、今の幅のままだと操作ボタンに掛かるので、右端を操作ボタンの Gap 手前までに絞り、文字の大きさと全文のまま折り返す。絞った知らせは操作ボタンにも会話の枠にも掛からない",
	function()
		-- 画面、絞った幅と高さ（並びの単位。短い文・長い文・失敗の文）、長い文の添える文の行数、いちばん近い操作ボタン
		local cases: { { any } } = {
			{ 660, 465, 144, 56, 70, 70, "Guard" },
			{ 700, 470, 165, 56, 70, 70, "Guard" },
			{ 750, 475, 126, 56, 70, 70, "Ougi" },
		}
		for _, c in cases do
			local b = bamenOf(c[1], c[2], nil, nil, 4, 2)
			local gap = HikeiNoticeOrikaeshi.gapOf(b.layout)
			for i, bun in { MIJIKAI, NAGAI, SHIPPAI } do
				local k = kekkaOf(b, bun[1], bun[2])
				expect(k.kakaru).toBe(true)
				expect(k.hairu).toBe(true)
				expect(k.shiboru).toBe(true)
				expect(k.haba).toBe(c[3])
				expect(k.takasa).toBe(c[3 + i])
				expect(k.titleGyo).toBe(1)
				expect(k.detailGyo).toBe(if i == 1 then 1 else 2)
				expect(k.nokoriBuhin).toBe(c[7])
				-- 文字の枠は見出しの1字より広い（文字は縮めない）
				expect(k.haba - HikeiNoticeOrikaeshi.YOKO >= HikeiNoticeOrikaeshi.TITLE_MOJI).toBe(true)
				-- 操作ボタンとは Gap 以上（模型）、丸めた操作ボタンとも Gap - 1 以上あく
				expect((k.nokori :: number) >= gap - 1e-6).toBe(true)
				expect(botanAidaOf(b, k) >= gap - 1).toBe(true)
				local hani = haniOf(b, k)
				for _, each in b.botan do
					expect(TouchLayout.overlaps(hani, sotoOf(each.rect))).toBe(false)
				end
				local kaiwa = b.kaiwa :: Rect
				expect(TouchLayout.overlaps(hani, kaiwa)).toBe(false)
				expect(hani.y).toBeNear(kaiwa.y + kaiwa.height + Config.KaiwaWaku.Aida, 1e-6)
				-- 画面の中
				expect(hani.y + hani.height <= c[2]).toBe(true)
			end
		end
		-- 660x465 の値（実際のピクセル）。左端 282.9 から幅 123.4、高さは 1 行ずつで 48.0、添える文が 2 行で 60.0
		local b = bamenOf(660, 465, nil, nil, 4, 2)
		local k = kekkaOf(b, NAGAI[1], NAGAI[2])
		local hani = haniOf(b, k)
		expect(hani.x).toBeNear(282.86, 0.01)
		expect(hani.width).toBeNear(123.43, 0.01)
		expect(hani.height).toBeNear(60, 0.01)
		expect(k.nokori).toBeNear(7.70, 0.01)
	end
)

test(
	"操作ボタンに掛からない画面（スマホ配置 844x390・タブレット配置 1024x768・1179x761 の会話の枠あり、会話の枠なしの 660x465）は、幅・高さ・行を変えない",
	function()
		local cases: { { any } } = {
			{ 844, 390, true, nil, 4 },
			{ 1024, 768, nil, true, 4 },
			{ 1179, 761, nil, nil, 4 },
			{ 660, 465, nil, nil, 0 },
			{ 700, 470, nil, nil, 0 },
			{ 750, 475, nil, nil, 0 },
			-- 会話の枠が 2 行なら、寄せた先がガードの上で止まる
			{ 660, 465, nil, nil, 2 },
		}
		for _, c in cases do
			for mai = 0, 3 do
				local b = bamenOf(c[1], c[2], c[3], c[4], c[5], mai)
				for i, bun in { MIJIKAI, NAGAI, SHIPPAI } do
					local k = kekkaOf(b, bun[1], bun[2], ({ MIJIKAI_KUGIRI, NAGAI_KUGIRI, SHIPPAI_KUGIRI })[i])
					expect(k.kakaru).toBe(false)
					expect(k.hairu).toBe(true)
					expect(k.shiboru).toBe(false)
					expect(k.haba).toBe(b.layout.hikeiNoticeWidth)
					expect(k.takasa).toBe(HikeiNoticeOrikaeshi.HEIGHT)
					expect(k.titleTakasa).toBe(HikeiNoticeOrikaeshi.TITLE_TAKASA)
					expect(k.detailTakasa).toBe(HikeiNoticeOrikaeshi.DETAIL_TAKASA)
					expect(k.titleGyo).toBe(1)
					expect(k.detailGyo).toBe(1)
					expect(k.detailBun).toBe(bun[2])
					expect(k.nokori).toBe(nil)
				end
			end
		end
	end
)

test(
	"折り返して増えた高さが下の操作ボタンに届くなら、その操作ボタンの手前まで決め直す。見出しの1字の幅も残らなければ絞らず、今のままにする（省略・追加の縮小をしない）",
	function()
		local b = bamenOf(660, 465, nil, nil, 4, 2)
		-- 添える文が 3 行: 高さ 84 で通常攻撃の高さに届くので、通常攻撃の手前（幅 128）まで絞り直す
		local k = kekkaOf(b, "大火計", "WWWWWWWWWWWWWWWWWWWWの効果が打ち消された")
		expect(k.shiboru).toBe(true)
		expect(k.haba).toBe(128)
		expect(k.takasa).toBe(84)
		expect(k.detailGyo).toBe(3)
		expect(k.nokoriBuhin).toBe("Attack")
		-- もっと長い文: チャージ攻撃の高さまで届き、幅が残らない
		k = kekkaOf(b, "大火計", string.rep("効果が打ち消された", 6))
		expect(k.kakaru).toBe(true)
		expect(k.hairu).toBe(false)
		expect(k.shiboru).toBe(false)
		expect(k.riyu).toBe("Haba")
		expect(k.haba).toBe(b.layout.hikeiNoticeWidth)
		expect(k.takasa).toBe(HikeiNoticeOrikaeshi.HEIGHT)
		-- 幅 480 の画面（持ち込み 0 枚・会話の枠 4 行）: ガードが並びの左端のすぐ右にあり、短い文でも幅が残らない
		b = bamenOf(480, 465, nil, nil, 4, 0)
		k = kekkaOf(b, MIJIKAI[1], MIJIKAI[2])
		expect(k.kakaru).toBe(true)
		expect(k.shiboru).toBe(false)
		expect(k.riyu).toBe("Haba")
		expect(k.haba).toBe(b.layout.hikeiNoticeWidth)
	end
)

test(
	"絞った知らせが、今は掛かっていないほかの HUD に新しく掛かるなら絞らない。絞る前から掛かっている部品は moto に返す",
	function()
		local function hakaru(_text: string, haba: number): number
			return if haba < 200 then 60 else 20
		end
		-- 見出しは 1 行で入る
		local function midashi(_text: string, _haba: number): number
			return 20
		end
		local input: HikeiNoticeOrikaeshi.Input = {
			x = 100,
			y = 100,
			haba = 300,
			scale = 1,
			title = "見出し",
			detail = "文",
			botan = { { name = "Guard", rect = { x = 250, y = 110, width = 60, height = 60 } } },
			hoka = {},
			gap = 10,
			titleTakasa = midashi,
			detailTakasa = hakaru,
		}
		-- 幅 140（250 - 10 - 100）、高さ 4 + 26 + (20 + 40) + 6 = 96
		local k = HikeiNoticeOrikaeshi.orikaeshiOf(input)
		expect(k.shiboru).toBe(true)
		expect(k.haba).toBe(140)
		expect(k.takasa).toBe(96)
		expect(k.titleGyo).toBe(1)
		expect(k.detailGyo).toBe(3)
		expect(k.nokori).toBeNear(10)
		expect(#k.moto).toBe(0)
		-- 見出しが 2 行になる幅には絞らない
		input.titleTakasa = hakaru
		k = HikeiNoticeOrikaeshi.orikaeshiOf(input)
		expect(k.kakaru).toBe(true)
		expect(k.shiboru).toBe(false)
		expect(k.riyu).toBe("Midashi")
		expect(k.haba).toBe(300)
		expect(k.takasa).toBe(HikeiNoticeOrikaeshi.HEIGHT)
		expect(k.detailBun).toBe("文")
		input.titleTakasa = midashi
		-- 増えた高さ（156 より下）にだけある部品: 新しく掛かるので絞らない
		input.hoka = { { name = "Status", rect = { x = 0, y = 180, width = 400, height = 50 } } }
		k = HikeiNoticeOrikaeshi.orikaeshiOf(input)
		expect(k.shiboru).toBe(false)
		expect(k.hairu).toBe(false)
		expect(k.riyu).toBe("Status")
		expect(k.haba).toBe(300)
		-- 今の知らせにも掛かっている部品: 絞っても掛かるので名前を返す
		input.hoka = { { name = "KoteiFuda", rect = { x = 100, y = 100, width = 170, height = 40 } } }
		k = HikeiNoticeOrikaeshi.orikaeshiOf(input)
		expect(k.shiboru).toBe(true)
		expect(k.moto[1]).toBe("KoteiFuda")
	end
)

test(
	"どの画面（端末の判断なし・スマホ・タブレット、会話の枠なし・2〜4 行、持ち込み 0〜3 枚）でも、掛からない知らせは変えず、絞った知らせは操作ボタンと Gap あき、新しくほかの HUD に掛からない。拠点の固定札は会話の枠の下の同じ高さへ寄るので、絞る前から掛かる画面が残る",
	function()
		local failures: { string } = {}
		local kazu = { kumi = 0, kakaru = 0, shiboru = 0, hairanai = 0, moto = 0 }
		local aidaSaisho = math.huge
		local habaSaisho = math.huge
		local riyu: { [string]: number } = {}
		local motoNamae: { [string]: number } = {}
		local okiba = { stickAri = 0, stickSoto = 0, stickNashi = 0 }
		local okibaKakaru: { [string]: number } = {}
		-- 次の置き場所「戦況の帯の下・会話の枠の上」。置ける組・1 行多くても置ける組、理由ごとの組、間と空きと要る大きさの幅
		local ue = { oku = 0, ooi = 0, obiMin = math.huge, obiMax = 0, akiMax = 0, yokoMin = math.huge }
		local ueKakaru: { [string]: number } = {}
		-- 同じ置き場所を、実物の並びの範囲（jitsuOf）で寄せた場面で数える。掛かる組・絞っても入らない組・置ける組・1 行多くても
		-- 置ける組、置けない理由ごとの組、置ける組の配置と持ち込みの枚数ごとの組
		local jitsu =
			{ kakaru = 0, hairanai = 0, oku = 0, ooi = 0, yoyuMin = math.huge, habaMin = math.huge, habaMax = 0 }
		local jitsuKakaru: { [string]: number } = {}
		local jitsuOku: { [string]: number } = {}
		for _, mode in { { nil, nil, "nashi" }, { true, nil, "sumaho" }, { nil, true, "tablet" } } :: { { any } } do
			for width = 480, 1400, 10 do
				for height = 320, 1000, 5 do
					if width < height then
						continue
					end
					for _, gyo in { 0, 2, 3, 4 } do
						for mai = 0, 3 do
							-- スマホの小さい画面の会話の枠は 2 行だけ（同じ組を数え直さない）
							if mode[1] and gyo > 2 then
								continue
							end
							local b = bamenOf(width, height, mode[1], mode[2], gyo, mai)
							local k = kekkaOf(b, NAGAI[1], NAGAI[2], NAGAI_KUGIRI)
							local label = `{mode[3]} {width}x{height} gyo{gyo} mai{mai}`
							kazu.kumi += 1
							-- 実物の並びの範囲で寄せた場面の、次の置き場所「戦況の帯の下・会話の枠の上」
							if b.kaiwa then
								local jb = jitsuOf(b)
								local jk = if jb.y == b.y then k else kekkaOf(jb, NAGAI[1], NAGAI[2], NAGAI_KUGIRI)
								if jk.kakaru then
									jitsu.kakaru += 1
								end
								if jk.kakaru and not jk.hairu then
									jitsu.hairanai += 1
									local o = senkyoShitaOf(jb, NAGAI[1], NAGAI[2], NAGAI_KUGIRI)
									local key = table.concat(o.kakaru, ",")
									jitsuKakaru[key] = (jitsuKakaru[key] or 0) + 1
									if o.ooiHairu then
										jitsu.ooi += 1
									end
									if o.hairu then
										jitsu.oku += 1
										jitsuOku[mode[3]] = (jitsuOku[mode[3]] or 0) + 1
										jitsuOku[`mai{mai}`] = (jitsuOku[`mai{mai}`] or 0) + 1
										jitsu.yoyuMin =
											math.min(jitsu.yoyuMin, (o.akiTakasa :: number) - (o.iruTakasa :: number))
										jitsu.habaMin = math.min(jitsu.habaMin, width)
										jitsu.habaMax = math.max(jitsu.habaMax, width)
										-- 置いた範囲は、戦況の帯と会話の枠の間に Aida ずつあき、どの部品にも掛からない
										local s = jb.layout.hikeiNoticeScale
										local hani = { x = o.x, y = o.y, width = o.haba * s, height = o.takasa * s }
										local senkyo = HikeiNoticeOrikaeshi.senkyoOf(jb.layout)
										local aida = Config.KaiwaWaku.Aida
										if
											hani.y < senkyo.y + senkyo.height + aida - 1e-6
											or hani.y + hani.height > (jb.kaiwa :: Rect).y - aida + 1e-6
										then
											table.insert(
												failures,
												`{label}: 上の置き場所が間からはみ出す`
											)
										end
										if TouchLayout.overlaps(hani, HikeiNoticeOrikaeshi.stickOf(jb.layout).rect) then
											table.insert(failures, `{label}: 上の置き場所が Stick に掛かる`)
										end
										for _, each in jb.botan do
											if TouchLayout.overlaps(hani, sotoOf(each.rect)) then
												table.insert(
													failures,
													`{label}: 上の置き場所が {each.name} に掛かる`
												)
											end
										end
										for _, each in jb.hoka do
											if TouchLayout.overlaps(hani, each.rect) then
												table.insert(
													failures,
													`{label}: 上の置き場所が {each.name} に掛かる`
												)
											end
										end
									end
								end
							end
							if not k.kakaru or not k.shiboru then
								if k.shiboru or k.haba ~= b.layout.hikeiNoticeWidth or k.takasa ~= 56 then
									table.insert(failures, `{label}: 絞らないのに変わる`)
								end
								if k.kakaru then
									kazu.kakaru += 1
									kazu.hairanai += 1
									local r = k.riyu or "?"
									riyu[r] = (riyu[r] or 0) + 1
									-- 次の置き場所「体力の枠の上・左端」
									local ari = okibaOf(b, NAGAI[1], NAGAI[2], NAGAI_KUGIRI, true)
									local nashi = okibaOf(b, NAGAI[1], NAGAI[2], NAGAI_KUGIRI, false)
									if ari.hairu then
										okiba.stickAri += 1
									end
									if not table.find(ari.kakaru, "Stick") then
										okiba.stickSoto += 1
									end
									if nashi.hairu then
										okiba.stickNashi += 1
									else
										for _, name in nashi.kakaru do
											okibaKakaru[name] = (okibaKakaru[name] or 0) + 1
										end
									end
									-- 次の置き場所「戦況の帯の下・会話の枠の上」
									local o = senkyoShitaOf(b, NAGAI[1], NAGAI[2], NAGAI_KUGIRI)
									if o.hairu then
										ue.oku += 1
									end
									if o.ooiHairu then
										ue.ooi += 1
									end
									local key = table.concat(o.kakaru, ",")
									ueKakaru[key] = (ueKakaru[key] or 0) + 1
									ue.obiMin = math.min(ue.obiMin, o.obiTakasa :: number)
									ue.obiMax = math.max(ue.obiMax, o.obiTakasa :: number)
									ue.akiMax = math.max(ue.akiMax, o.akiTakasa :: number)
									ue.yokoMin = math.min(ue.yokoMin, (o.akiHaba :: number) - (o.iruHaba :: number))
									if math.abs((o.iruTakasa :: number) - 48) > 1e-6 or o.detailGyo ~= 1 then
										table.insert(
											failures,
											`{label}: 上の置き場所の要る高さ {o.iruTakasa}`
										)
									end
								end
								if gyo == 0 and k.kakaru then
									table.insert(failures, `{label}: 会話の枠なしで掛かる`)
								end
								continue
							end
							kazu.kakaru += 1
							kazu.shiboru += 1
							if k.titleGyo ~= 1 then
								table.insert(failures, `{label}: 見出しが {k.titleGyo} 行`)
							end
							local gap = HikeiNoticeOrikaeshi.gapOf(b.layout)
							local aida = botanAidaOf(b, k)
							aidaSaisho = math.min(aidaSaisho, aida - gap)
							habaSaisho = math.min(habaSaisho, k.haba)
							if aida < gap - 1 then
								table.insert(failures, `{label}: 操作ボタンとの間 {aida}`)
							end
							local ima = haniOf(b, kekkaOf(b, "", ""))
							local hani = haniOf(b, k)
							for _, h in b.hoka do
								if TouchLayout.overlaps(hani, h.rect) and not TouchLayout.overlaps(ima, h.rect) then
									table.insert(failures, `{label}: {h.name} に新しく掛かる`)
								end
							end
							if #k.moto > 0 then
								kazu.moto += 1
								for _, name in k.moto do
									motoNamae[name] = (motoNamae[name] or 0) + 1
								end
							end
						end
					end
				end
			end
		end
		expect(table.concat(failures, "\n")).toBe("")
		-- 掛かる 32882 組（画面・会話の枠の行数・持ち込みの枚数の組。全部が会話の枠あり）のうち、絞って入るのが 32744、入らないのが 138（見出しが 1 行で
		-- 入る幅が残らない 115、1字の幅も残らない 23。幅 480〜590・720・730 の画面）。絞った幅のいちばん狭い値は 99（並びの単位。実 約 85px。
		-- 見出し 3 字が 1 行で入るいちばん狭い幅は 98）。模型の上の組の数で、実機で起きる割合ではない
		-- 会話の枠を低くした後の数（KaiwaWaku 節の MotoBai 0.78。#159 の本人の決定 2026-11-24。枠が低くなった分、掛かる組が減った）。
		-- 上の文の数は低くする前: 掛かる 32882 → 31390、絞って入る 32744 → 31252。入らない 138 とその内訳は同じ
		expect(kazu.kumi).toBe(399400)
		expect(kazu.kakaru).toBe(31390)
		expect(kazu.shiboru).toBe(31252)
		expect(kazu.hairanai).toBe(138)
		expect(riyu.Midashi).toBe(115)
		expect(riyu.Haba).toBe(23)
		expect(riyu.Status).toBe(nil)
		expect(habaSaisho).toBe(99)
		-- 入らない 138 組の次の置き場所「体力の枠の上・左端」: 移動スティックを出す範囲を避けると、置ける組は 0（138 組とも未配置。
		-- 範囲の外に出る組も 0）。範囲を数えなければ 138 組とも、ほかの部品に掛からず全文が入る
		expect(okiba.stickAri).toBe(0)
		expect(okiba.stickSoto).toBe(0)
		expect(okiba.stickNashi).toBe(138)
		expect(next(okibaKakaru)).toBe(nil)
		-- 入らない 138 組の次の置き場所「戦況の帯の下・会話の枠の上」: 置ける組は 0（添える文が 1 行多いときも 0）。138 組とも高さが
		-- 足りず、置けば会話の枠に掛かる（Takasa,Kaiwa）。戦況の帯の下端から会話の枠の上端までの間は実 8.0〜9.9px で、上下の Aida
		-- （8 ずつ）を引くと残らない。要る高さは 1 行ずつの実 48px（間としては 48 + 16 = 64px、1 行多ければ 60 + 16 = 76px）。
		-- 横は 138 組とも足りる（空きは要る幅より 10px 以上広い）。模型の上の組の数で、実機で起きる割合ではない
		expect(ue.oku).toBe(0)
		expect(ue.ooi).toBe(0)
		expect(ueKakaru["Takasa,Kaiwa"]).toBe(138)
		expect(ue.obiMin).toBeNear(8, 1e-6)
		expect(ue.obiMax).toBeNear(9.857, 0.001)
		expect(ue.akiMax).toBe(0)
		expect(ue.yokoMin).toBeNear(10.29, 0.01)
		-- 実物の並びの範囲（4 件ぶんの高さ）で寄せると、掛かる組は 39473、絞っても入らない組は 2596 に増える（上の 138 組を含む。
		-- 増えるのは、会話の枠が左上の秘計の枚の下へ回って、並びの 2 件目より下の範囲だけが枠に掛かる画面）。そのうち「戦況の帯の下・
		-- 会話の枠の上」に置けるのは 909 組（端末の判断なし 674・タブレット 235・スマホ 0。持ち込み 2 枚 162・3 枚 747。画面の幅
		-- 560〜770）、添える文が 1 行多くても置けるのは 189 組。置けない 1687 組は、高さが足りない 1629（Takasa,Kaiwa。会話の枠が
		-- 戦況の帯のすぐ下）と、横が足りない 58（秘計の枚と詳細の2段の間）。置ける組の高さの余りは 0px から。模型の上の組の数で、
		-- 実機で起きる割合ではない
		-- 会話の枠を低くした後の数（KaiwaWaku 節の MotoBai 0.78。#159 の本人の決定 2026-11-24。枠が低くなった分、掛かる組が減った）。
		-- 上の文の数は低くする前: 掛かる 39473 → 37857、入らない 2596 → 2581、置ける 909 → 901、高さが足りない 1629 → 1623、
		-- 横が足りない 58 → 57、端末の判断なし 674 → 666、持ち込み 2 枚 162 → 158・3 枚 747 → 743
		expect(jitsu.kakaru).toBe(37857)
		expect(jitsu.hairanai).toBe(2581)
		expect(jitsu.oku).toBe(901)
		expect(jitsu.ooi).toBe(189)
		expect(jitsuKakaru[""]).toBe(901)
		expect(jitsuKakaru["Takasa,Kaiwa"]).toBe(1623)
		expect(jitsuKakaru["Haba,Hikei3,ButaiShosai"]).toBe(57)
		expect(jitsuOku.nashi).toBe(666)
		expect(jitsuOku.tablet).toBe(235)
		expect(jitsuOku.sumaho).toBe(nil)
		expect(jitsuOku.mai2).toBe(158)
		expect(jitsuOku.mai3).toBe(743)
		expect(jitsu.yoyuMin >= 0 and jitsu.yoyuMin < 0.01).toBe(true)
		expect(jitsu.habaMin).toBe(560)
		expect(jitsu.habaMax).toBe(770)
		-- 丸めた操作ボタンとの間は、Gap より 1px 未満しか狭まらない
		expect(aidaSaisho > -1).toBe(true)
		-- 絞る前から掛かっている部品が残る組（拠点の固定札と、詳細の2段の置き場所）
		-- 枠を低くした後（同上）: 8856 → 7364。詳細の2段に残る組が 3486 → 1994、固定札は同じ
		expect(kazu.moto).toBe(7364)
		expect(motoNamae.KoteiFuda).toBe(5491)
		expect(motoNamae.ButaiShosai).toBe(1994)
	end
)

test(
	"幅の候補を同じ基準（見出しが 1 行で入るか、添える文が区切りで何行になるか）で比べる。実 約 69px（80）は 3 字の見出しが 2 行になるので採らず、いちばん狭い 99（実 約 85px）・126（実 108px）・145（実 約 124px）は見出しが 1 行のまま、添える文を区切りで折り返す",
	function()
		-- 並びの倍率は、読める下限で止まった 6/7（660x465・750x475 など）
		local s = TouchLayout.compute(750, 475).hikeiNoticeScale
		expect(s).toBeNear(6 / 7, 1e-9)
		expect(80 * s).toBeNear(68.6, 0.05)
		expect(99 * s).toBeNear(84.9, 0.05)
		expect(126 * s).toBeNear(108, 0.05)
		expect(145 * s).toBeNear(124.3, 0.05)
		-- 幅（並びの単位）ごとの、短い文・長い文・失敗の文の { 見出しの行数, 添える文の行数, 高さ, 出す添える文 }
		local hyo: { { any } } = {
			{
				80,
				{ 2, 3, 108, "Player1が\n発動" },
				{ 2, 5, 136, "Player1の\n効果が\n打ち消された" },
				{ 1, 4, 98, "その番号の\n秘計は\n持ち込んで\nいません" },
			},
			{
				99,
				{ 1, 2, 70, "Player1が\n発動" },
				{ 1, 3, 84, "Player1の\n効果が\n打ち消された" },
				{ 1, 4, 98, "その番号の\n秘計は\n持ち込んで\nいません" },
			},
			{
				126,
				{ 1, 1, 56, "Player1が発動" },
				{ 1, 2, 70, "Player1の効果が\n打ち消された" },
				{ 1, 2, 70, "その番号の秘計は\n持ち込んでいません" },
			},
			{
				145,
				{ 1, 1, 56, "Player1が発動" },
				{ 1, 2, 70, "Player1の効果が\n打ち消された" },
				{ 1, 2, 70, "その番号の秘計は\n持ち込んでいません" },
			},
		}
		local bun = { MIJIKAI, NAGAI, SHIPPAI }
		local kugiri = { MIJIKAI_KUGIRI, NAGAI_KUGIRI, SHIPPAI_KUGIRI }
		for _, row in hyo do
			for i = 1, 3 do
				local g = HikeiNoticeOrikaeshi.gyoOf(row[1], bun[i][1], bun[i][2], kugiri[i], titleTakasa, detailTakasa)
				local e = row[1 + i]
				expect(g.titleGyo).toBe(e[1])
				expect(g.detailGyo).toBe(e[2])
				expect(g.takasa).toBe(e[3])
				expect(g.detailBun).toBe(e[4])
				-- 文は削らない（改行を除けば元の文）
				expect((string.gsub(g.detailBun, "\n", ""))).toBe(bun[i][2])
			end
		end
		-- 見出し（秘計の名前。2〜3 字）が 1 行で入るいちばん狭い幅
		for _, name in { "秘計", "伏兵", "落石", "挑発", "大喝" } do
			expect(HikeiNoticeOrikaeshi.midashiHabaOf(name, titleTakasa, 400)).toBe(74)
		end
		for _, name in { "大火計", "兵糧庫", "爆破罠", "鬼神化" } do
			expect(HikeiNoticeOrikaeshi.midashiHabaOf(name, titleTakasa, 400)).toBe(98)
		end
		-- 区切りを渡さなければ字で折り返す（文は同じ）
		local g = HikeiNoticeOrikaeshi.gyoOf(126, NAGAI[1], NAGAI[2], nil, titleTakasa, detailTakasa)
		expect(g.detailGyo).toBe(2)
		expect(g.detailBun).toBe(NAGAI[2])
		-- 絞った知らせの出す文（750x475 は幅 126）
		local k = kekkaOf(bamenOf(750, 475, nil, nil, 4, 2), NAGAI[1], NAGAI[2], NAGAI_KUGIRI)
		expect(k.haba).toBe(126)
		expect(k.takasa).toBe(70)
		expect(k.detailBun).toBe("Player1の効果が\n打ち消された")
	end
)

test(
	"絞っても入らない代表の画面で、次の置き場所「体力の枠の上・左端」は、ほかの HUD と操作ボタンには掛からず全文が入るが、移動スティックを出す範囲の中になるので置かない（未配置）",
	function()
		-- 画面、タブレットか、持ち込みの枚数、長い文が絞れない理由、置き場所の左上（実際のピクセル）
		local cases: { { any } } = {
			{ 480, 465, nil, 0, "Haba", 10, 370 },
			{ 560, 465, nil, 0, "Midashi", 12, 363 },
			{ 490, 320, nil, 0, "Midashi", 10, 224 },
			{ 720, 465, nil, 2, "Midashi", 15, 347 },
			{ 540, 320, true, 0, "Midashi", 11, 219 },
		}
		for _, c in cases do
			local b = bamenOf(c[1], c[2], nil, c[3], 4, c[4])
			local k = kekkaOf(b, NAGAI[1], NAGAI[2], NAGAI_KUGIRI)
			expect(k.kakaru).toBe(true)
			expect(k.hairu).toBe(false)
			expect(k.riyu).toBe(c[5])
			-- 移動スティックを出す範囲を避けると置けない（掛かるのは Stick だけ）
			local ari = okibaOf(b, NAGAI[1], NAGAI[2], NAGAI_KUGIRI, true)
			expect(ari.namae).toBe("TairyokuUe")
			expect(ari.hairu).toBe(false)
			expect(table.concat(ari.kakaru, ",")).toBe("Stick")
			-- 範囲を数えなければ、今の幅のまま 1 行ずつで入る
			local nashi = okibaOf(b, NAGAI[1], NAGAI[2], NAGAI_KUGIRI, false)
			expect(nashi.hairu).toBe(true)
			expect(nashi.x).toBe(c[6])
			expect(nashi.y).toBe(c[7])
			expect(nashi.haba).toBe(b.layout.hikeiNoticeWidth)
			expect(nashi.takasa).toBe(56)
			expect(nashi.titleGyo).toBe(1)
			expect(nashi.detailGyo).toBe(1)
			expect(nashi.detailBun).toBe(NAGAI[2])
			-- 体力の枠の Gap 上、左端は体力の枠
			local status = HikeiNoticeOrikaeshi.statusOf(b.layout)
			local s = b.layout.hikeiNoticeScale
			local gap = HikeiNoticeOrikaeshi.gapOf(b.layout)
			expect(status.x - nashi.x >= 0 and status.x - nashi.x < 1).toBe(true)
			local aida = status.y - (nashi.y + nashi.takasa * s)
			expect(aida >= gap - 1e-6 and aida < gap + 1).toBe(true)
			-- 画面の上から 3 分の 1 より下・左から 4 割より左（移動スティックを出す範囲の中）
			expect(nashi.y > c[2] / 3).toBe(true)
			expect(nashi.x < c[1] * 0.4).toBe(true)
		end
		-- 今の幅で 1 行に入らない文は、区切りで折り返した実際の行数の高さで置く（480x465 の失敗の文は 2 行で高さ 70、上端が 12 上がる）
		local b = bamenOf(480, 465, nil, nil, 4, 0)
		local nashi = okibaOf(b, SHIPPAI[1], SHIPPAI[2], SHIPPAI_KUGIRI, false)
		expect(nashi.hairu).toBe(true)
		expect(nashi.y).toBe(358)
		expect(nashi.takasa).toBe(70)
		expect(nashi.detailGyo).toBe(2)
		expect(nashi.detailBun).toBe("その番号の秘計は持ち込んで\nいません")
		-- 掛かる部品は名前で返す（会話の枠が体力の枠の上まで来る場面・見出しが 1 行で入らない幅）
		local input: HikeiNoticeOrikaeshi.OkibaInput = {
			status = { x = 10, y = 400, width = 200, height = 40 },
			gamenHaba = 480,
			gamenTakasa = 465,
			haba = 80,
			scale = 1,
			title = NAGAI[1],
			detail = NAGAI[2],
			detailKugiri = NAGAI_KUGIRI,
			botan = { { name = "Guard", rect = { x = 95, y = 300, width = 40, height = 40 } } },
			hoka = { { name = "Kaiwa", rect = { x = 0, y = 0, width = 480, height = 300 } } },
			gap = 6,
			titleTakasa = titleTakasa,
			detailTakasa = detailTakasa,
		}
		local o = HikeiNoticeOrikaeshi.tairyokuUeOf(input)
		expect(o.hairu).toBe(false)
		expect(o.takasa).toBe(136)
		expect(o.y).toBe(258)
		expect(table.concat(o.kakaru, ",")).toBe("Midashi,Guard,Kaiwa")
	end
)

-- 次の置き場所「上部の戦況の帯の下・会話の枠の上」を確かめる、作った場面（倍率 1。画面 800x400、戦況の帯の下端 48、会話の枠の
-- 上端 140、左上に撃破数、右にミニマップ。今の並びの左端は 300、知らせは幅 248・高さ 56 の 1 行ずつ）
local function ueInputOf(): HikeiNoticeOrikaeshi.SenkyoShitaInput
	return {
		senkyo = { x = 200, y = 8, width = 400, height = 40 },
		kaiwa = { x = 100, y = 140, width = 500, height = 120 },
		gamenHaba = 800,
		gamenTakasa = 400,
		x = 300,
		haba = 248,
		scale = 1,
		title = NAGAI[1],
		detail = NAGAI[2],
		detailKugiri = NAGAI_KUGIRI,
		botan = {},
		hoka = {
			{ name = "Gekihasu", rect = { x = 10, y = 10, width = 200, height = 60 } },
			{ name = "Minimap", rect = { x = 640, y = 60, width = 150, height = 150 } },
		},
		gap = 6,
		aida = 8,
		titleTakasa = titleTakasa,
		detailTakasa = detailTakasa,
	}
end

test(
	"次の置き場所「戦況の帯の下・会話の枠の上」は、戦況の帯の下端と会話の枠の上端の間に、上下の Aida をあけて、元の文字の大きさ・今の幅・実際の行数の知らせ 1 件が入るときだけ置ける。横は今の並びの左端にいちばん近い空き",
	function()
		-- 縦は 48 + 8 = 56 から 140 - 8 = 132 まで（76）。横は撃破数の右 210 からミニマップの左 640 まで（430）。今の左端のまま入る
		local o = HikeiNoticeOrikaeshi.senkyoShitaOf(ueInputOf())
		expect(o.namae).toBe("SenkyoShita")
		expect(o.hairu).toBe(true)
		expect(#o.kakaru).toBe(0)
		expect(o.x).toBe(300)
		expect(o.y).toBe(56)
		expect(o.haba).toBe(248)
		expect(o.takasa).toBe(56)
		expect(o.titleGyo).toBe(1)
		expect(o.detailGyo).toBe(1)
		expect(o.detailBun).toBe(NAGAI[2])
		expect(o.obiTakasa).toBe(92)
		expect(o.akiHaba).toBe(430)
		expect(o.akiTakasa).toBe(76)
		expect(o.iruHaba).toBe(248)
		expect(o.iruTakasa).toBe(56)
		-- 添える文が 1 行多くても入る（70 <= 76）
		expect(o.ooiTakasa).toBe(70)
		expect(o.ooiHairu).toBe(true)
		-- 今の幅で 1 行に入らない文は、区切りで折り返した実際の行数の高さで確かめる（失敗の文は 2 行で 70）
		local input = ueInputOf()
		input.title, input.detail, input.detailKugiri = SHIPPAI[1], SHIPPAI[2], SHIPPAI_KUGIRI
		input.haba = 202
		o = HikeiNoticeOrikaeshi.senkyoShitaOf(input)
		expect(o.hairu).toBe(true)
		expect(o.takasa).toBe(70)
		expect(o.detailGyo).toBe(2)
		expect(o.detailBun).toBe("その番号の秘計は持ち込んで\nいません")
		expect(o.iruTakasa).toBe(70)
		expect(o.ooiTakasa).toBe(84)
		expect(o.ooiHairu).toBe(false)
		-- ミニマップが左へ来て今の左端のままでは入らないとき、空きの中でいちばん近い位置へ寄せる（500 - 248 = 252）
		input = ueInputOf()
		input.hoka[2].rect.x = 500
		o = HikeiNoticeOrikaeshi.senkyoShitaOf(input)
		expect(o.hairu).toBe(true)
		expect(o.x).toBe(252)
		expect(o.akiHaba).toBe(290)
		-- 空きが 2 つあれば、入る空きのうち今の左端に近いほう（固定札 480〜500 の左。480 - 248 = 232）
		input = ueInputOf()
		table.insert(input.hoka, { name = "KoteiFuda", rect = { x = 480, y = 100, width = 20, height = 30 } })
		o = HikeiNoticeOrikaeshi.senkyoShitaOf(input)
		expect(o.hairu).toBe(true)
		expect(o.x).toBe(232)
		expect(o.akiHaba).toBe(270)
		-- 左上は整数（実際のピクセル）。上端は切り上げ、左端は切り下げる
		input = ueInputOf()
		input.senkyo = { x = 200, y = 8, width = 400, height = 40.04 }
		input.x = 300.86
		o = HikeiNoticeOrikaeshi.senkyoShitaOf(input)
		expect(o.hairu).toBe(true)
		expect(o.x).toBe(300)
		expect(o.y).toBe(57)
		expect(o.akiTakasa).toBe(75)
	end
)

test(
	"「戦況の帯の下・会話の枠の上」は、戦況・会話・ミニマップ・詳細・固定札・操作ボタン・移動スティックを出す範囲・画面（安全な範囲）のどれかで空きが足りなければ置かず、足りない向きと掛かる部品、空きと要る大きさを返す",
	function()
		local function kakaruOf(
			kaeru: (HikeiNoticeOrikaeshi.SenkyoShitaInput) -> ()
		): (string, HikeiNoticeOrikaeshi.Okiba)
			local input = ueInputOf()
			kaeru(input)
			local o = HikeiNoticeOrikaeshi.senkyoShitaOf(input)
			expect(o.hairu).toBe(#o.kakaru == 0)
			expect(o.ooiHairu and not o.hairu).toBe(false)
			return table.concat(o.kakaru, ","), o
		end
		-- 会話の枠が近い: 上端 120 なら空きはちょうど 56 で入る（1 行多いと入らない）。119 なら 1px 足りず、置けば会話の枠に掛かる
		local riyu, o = kakaruOf(function(input)
			(input.kaiwa :: Rect).y = 120
		end)
		expect(riyu).toBe("")
		expect(o.akiTakasa).toBe(56)
		expect(o.ooiHairu).toBe(false)
		riyu, o = kakaruOf(function(input)
			(input.kaiwa :: Rect).y = 119
		end)
		expect(riyu).toBe("Takasa,Kaiwa")
		expect(o.obiTakasa).toBe(71)
		expect(o.akiTakasa).toBe(55)
		expect(o.iruTakasa).toBe(56)
		-- 会話の枠が戦況の帯のすぐ下（Aida だけ下。KaiwaWaku.kihonOf の置き方）: 間は 8 で、空きは残らない
		riyu, o = kakaruOf(function(input)
			(input.kaiwa :: Rect).y = 56
		end)
		expect(riyu).toBe("Takasa,Kaiwa")
		expect(o.obiTakasa).toBe(8)
		expect(o.akiTakasa).toBe(0)
		expect(o.y).toBe(56)
		-- 戦況の帯が低い（下端 69）: 上端が 77 になり、空きが 55 に減る
		riyu, o = kakaruOf(function(input)
			(input.senkyo :: Rect).height = 61
		end)
		expect(riyu).toBe("Takasa,Kaiwa")
		expect(o.y).toBe(77)
		expect(o.akiTakasa).toBe(55)
		-- ミニマップが左へ来る: 撃破数の右 210 から 450 まで（240）で、幅が 8 足りない
		riyu, o = kakaruOf(function(input)
			input.hoka[2].rect.x = 450
		end)
		expect(riyu).toBe("Haba,Gekihasu,Minimap")
		expect(o.akiHaba).toBe(240)
		expect(o.iruHaba).toBe(248)
		expect(o.x).toBe(210)
		-- 詳細の2段・固定札が間の高さに掛かる
		riyu = kakaruOf(function(input)
			table.insert(input.hoka, { name = "ButaiShosai", rect = { x = 440, y = 130, width = 200, height = 150 } })
		end)
		expect(riyu).toBe("Haba,Gekihasu,ButaiShosai")
		riyu, o = kakaruOf(function(input)
			table.insert(input.hoka, { name = "KoteiFuda", rect = { x = 440, y = 20, width = 150, height = 30 } })
		end)
		expect(riyu).toBe("Haba,Gekihasu,KoteiFuda")
		expect(o.akiHaba).toBe(230)
		-- 間より上（戦況の帯の横）や下にある部品は数えない
		riyu = kakaruOf(function(input)
			table.insert(input.hoka, { name = "KoteiFuda", rect = { x = 610, y = 8, width = 150, height = 30 } })
			table.insert(input.hoka, { name = "Status", rect = { x = 10, y = 340, width = 300, height = 50 } })
		end)
		expect(riyu).toBe("")
		-- 操作ボタン: 間の高さから Gap より近ければ、左右も Gap あける（ガード 460〜510 の Gap 6 左の 454 まで。244 で 4 足りない）
		riyu, o = kakaruOf(function(input)
			input.botan = { { name = "Guard", rect = { x = 460, y = 145, width = 50, height = 50 } } }
		end)
		expect(riyu).toBe("Haba,Gekihasu,Guard")
		expect(o.akiHaba).toBe(244)
		-- ちょうど Gap 下（146）からのボタンは数えない
		riyu = kakaruOf(function(input)
			input.botan = { { name = "Guard", rect = { x = 460, y = 146, width = 50, height = 50 } } }
		end)
		expect(riyu).toBe("")
		-- 移動スティックを出す範囲: 間の高さに掛かれば、その右へ寄せる。右の空きも足りなければ置かない
		riyu, o = kakaruOf(function(input)
			table.insert(input.hoka, { name = "Stick", rect = { x = 0, y = 130, width = 320, height = 270 } })
		end)
		expect(riyu).toBe("")
		expect(o.x).toBe(320)
		riyu, o = kakaruOf(function(input)
			table.insert(input.hoka, { name = "Stick", rect = { x = 0, y = 130, width = 400, height = 270 } })
		end)
		expect(riyu).toBe("Haba,Stick,Minimap")
		expect(o.akiHaba).toBe(240)
		-- 画面（安全な範囲）: 右端が近ければ置かない（画面の端は名前が無い。はみ出す範囲は Gamen）
		riyu, o = kakaruOf(function(input)
			input.gamenHaba = 450
			table.remove(input.hoka, 2)
		end)
		expect(riyu).toBe("Haba,Gekihasu,Gamen")
		expect(o.akiHaba).toBe(240)
		-- 戦況の帯が画面の上端より上（トップバーの中）でも、知らせは画面の上端の Aida 下より上へ出さない
		riyu, o = kakaruOf(function(input)
			input.senkyo = { x = 200, y = -60, width = 400, height = 40 }
		end)
		expect(riyu).toBe("")
		expect(o.y).toBe(8)
		expect(o.obiTakasa).toBe(140)
		expect(o.akiTakasa).toBe(124)
		-- 見出しが 1 行で入らない幅
		riyu = kakaruOf(function(input)
			input.haba = 80
			input.hoka = {}
		end)
		expect(riyu).toBe("Midashi,Takasa,Kaiwa")
		-- 会話の枠が戦況の帯の下に無い（スマホの右上の小さい枠）: 間が無い
		riyu, o = kakaruOf(function(input)
			input.kaiwa = { x = 610, y = -50, width = 180, height = 100 }
		end)
		expect(riyu).toBe("Takasa,Haba,Kaiwa")
		expect(o.obiTakasa).toBe(0)
		expect(o.akiHaba).toBe(0)
		expect(o.akiTakasa).toBe(0)
		-- 会話の枠を出していない・戦況の帯の範囲が無い: 置かない（知らせは元の位置に出る）。要る大きさは返す
		riyu, o = kakaruOf(function(input)
			input.kaiwa = nil
		end)
		expect(riyu).toBe("KaiwaNashi")
		expect(o.iruHaba).toBe(248)
		expect(o.iruTakasa).toBe(56)
		expect(o.akiTakasa).toBe(0)
		riyu = kakaruOf(function(input)
			input.senkyo = nil
		end)
		expect(riyu).toBe("SenkyoNashi")
	end
)

test(
	"代表の画面（590x465・720x465・660x465・750x475、会話の枠が 4 行）で、会話の枠が戦況の帯のすぐ下に出る持ち込み 0〜2 枚は「戦況の帯の下・会話の枠の上」の間が 8px しか無く、1 行ずつの知らせ（実 48px）は入らない。会話の枠が左上の秘計の枚の下へ回る持ち込み 3 枚は、間が実 67〜83px あって置ける",
	function()
		-- 画面、持ち込みの枚数、絞って入るか、左上（実際のピクセル）、今の幅（並びの単位。端数は切り捨て）、要る幅と横の空き（実際のピクセル）
		local cases: { { any } } = {
			{ 590, 465, 0, false, 252, 49, 248, 212.82, 332.93 },
			{ 590, 465, 2, false, 252, 49, 248, 212.82, 332.93 },
			{ 720, 465, 0, false, 308, 57, 303, 259.71, 406.29 },
			{ 720, 465, 2, false, 308, 57, 303, 259.71, 406.29 },
			{ 660, 465, 2, true, 282, 53, 277, 238.07, 372.43 },
			{ 750, 475, 2, true, 321, 59, 315, 270.54, 423.21 },
		}
		for _, c in cases do
			local b = bamenOf(c[1], c[2], nil, nil, 4, c[3])
			local k = kekkaOf(b, NAGAI[1], NAGAI[2], NAGAI_KUGIRI)
			expect(k.kakaru).toBe(true)
			expect(k.hairu).toBe(c[4])
			local o = senkyoShitaOf(b, NAGAI[1], NAGAI[2], NAGAI_KUGIRI)
			expect(o.hairu).toBe(false)
			expect(table.concat(o.kakaru, ",")).toBe("Takasa,Kaiwa")
			expect(o.x).toBe(c[5])
			expect(o.y).toBe(c[6])
			expect(math.floor(o.haba)).toBe(c[7])
			expect(o.takasa).toBe(56)
			expect(o.titleGyo).toBe(1)
			expect(o.detailGyo).toBe(1)
			-- 間は Aida（8）だけ。上下の Aida を引くと残らない。要るのは実 48px（1 行多ければ 60px）
			expect(o.obiTakasa).toBeNear(8, 1e-6)
			expect(o.akiTakasa).toBe(0)
			expect(o.iruTakasa).toBeNear(48, 1e-6)
			expect(o.ooiTakasa).toBeNear(60, 1e-6)
			expect(o.ooiHairu).toBe(false)
			-- 横は足りる（撃破数の右からミニマップの左まで）
			expect(o.iruHaba).toBeNear(c[8], 0.01)
			expect(o.akiHaba).toBeNear(c[9], 0.01)
		end
		-- 持ち込み 3 枚は、会話の枠が左上の秘計の枚の下へ回る（上端 107〜134）。1 件ぶんの範囲（bamenOf）では知らせは寄らないが、
		-- 実物の並びの範囲（jitsuOf）は枠に掛かって操作ボタンの高さまで寄り、絞っても入らない。この候補は、今の並びの左端の
		-- まま、戦況の帯の Aida 下に置ける（寄らないときの位置より 3〜5px 下）
		-- 画面、絞れない理由、左上（実際のピクセル）、今の幅、間・空きの幅と高さ・要る幅（実際のピクセル）、1 行多くても置けるか
		local sanmai: { { any } } = {
			{ 590, 465, "Haba", 252, 49, 248, 67, 225.46, 50.04, 212.82, false },
			{ 720, 465, "Midashi", 308, 57, 303, 80, 275.14, 63.86, 259.71, true },
			{ 660, 465, "Haba", 282, 53, 277, 74, 252.21, 57.79, 238.07, false },
			{ 750, 475, "Midashi", 321, 59, 315, 83, 286.61, 66.89, 270.54, true },
		}
		for _, c in sanmai do
			local b = bamenOf(c[1], c[2], nil, nil, 4, 3)
			expect(kekkaOf(b, NAGAI[1], NAGAI[2], NAGAI_KUGIRI).kakaru).toBe(false)
			expect(b.y).toBeNear(scaled(b.layout.hikeiNotice, b.layout.scale).y, 1e-6)
			local jb = jitsuOf(b)
			expect(jb.y).toBeNear((b.kaiwa :: Rect).y + (b.kaiwa :: Rect).height + Config.KaiwaWaku.Aida, 1e-6)
			local k = kekkaOf(jb, NAGAI[1], NAGAI[2], NAGAI_KUGIRI)
			expect(k.kakaru).toBe(true)
			expect(k.hairu).toBe(false)
			expect(k.riyu).toBe(c[3])
			local o = senkyoShitaOf(jb, NAGAI[1], NAGAI[2], NAGAI_KUGIRI)
			expect(o.hairu).toBe(true)
			expect(#o.kakaru).toBe(0)
			expect(o.x).toBe(c[4])
			expect(o.y).toBe(c[5])
			expect(math.floor(o.haba)).toBe(c[6])
			expect(o.takasa).toBe(56)
			expect(o.titleGyo).toBe(1)
			expect(o.detailGyo).toBe(1)
			expect(o.detailBun).toBe(NAGAI[2])
			expect(o.obiTakasa).toBeNear(c[7], 0.01)
			expect(o.akiHaba).toBeNear(c[8], 0.01)
			expect(o.akiTakasa).toBeNear(c[9], 0.01)
			expect(o.iruHaba).toBeNear(c[10], 0.01)
			expect(o.iruTakasa).toBeNear(48, 1e-6)
			expect(o.ooiHairu).toBe(c[11])
			-- 寄らないときの位置（並びの上端）との差
			local sa = o.y - b.y
			expect(sa > 2 and sa < 5).toBe(true)
		end
	end
)

-- 並びの置き場所（haichiOf）。実物と同じ材料: 並びの左上は寄せる前、操作ボタンは buhinOf のまま、上の置き場所は移動スティックを
-- 出す範囲も避ける。gyoMax を省くと Config.luau の TouchControls 節の HikeiNoticeShiboriGyoMax
local function hikeiKen(bun: { string }, kugiri: { string }?): HikeiNoticeOrikaeshi.HaichiKen
	return { hikei = true, title = bun[1], detail = bun[2], detailKugiri = kugiri }
end

local function haichiOf(
	b: Bamen,
	ken: { HikeiNoticeOrikaeshi.HaichiKen },
	gyoMax: number?,
	marumeSoto: boolean?
): HikeiNoticeOrikaeshi.HaichiKekka
	local narabi = scaled(b.layout.hikeiNotice, b.layout.scale)
	return HikeiNoticeOrikaeshi.haichiOf({
		x = narabi.x,
		y = narabi.y,
		haba = b.layout.hikeiNoticeWidth,
		scale = b.layout.hikeiNoticeScale,
		narabiAida = HudKankaku.Narabi,
		kaiwa = b.kaiwa,
		senkyo = HikeiNoticeOrikaeshi.senkyoOf(b.layout),
		gamenHaba = b.layout.width * b.layout.scale,
		gamenTakasa = b.layout.height * b.layout.scale,
		botan = b.botan,
		hoka = b.hoka,
		ueHoka = { HikeiNoticeOrikaeshi.stickOf(b.layout) },
		gap = HikeiNoticeOrikaeshi.gapOf(b.layout),
		aida = Config.KaiwaWaku.Aida,
		gyoMax = gyoMax or Config.TouchControls.HikeiNoticeShiboriGyoMax,
		titleTakasa = titleTakasa,
		detailTakasa = detailTakasa,
		ken = ken,
		marumeSoto = marumeSoto,
	})
end

test(
	"並びの中身の高さは、出している知らせの件数と 1 件ずつの高さで数える（4 件ぶんの空の枠ではない）。知らせどうしの間は件数より 1 つ少ない",
	function()
		local aida = HudKankaku.Narabi
		expect(HikeiNoticeOrikaeshi.narabiTakasaOf({}, aida)).toBe(0)
		expect(HikeiNoticeOrikaeshi.narabiTakasaOf({ 56 }, aida)).toBe(56)
		expect(HikeiNoticeOrikaeshi.narabiTakasaOf({ 56, 56 }, aida)).toBe(112 + aida)
		expect(HikeiNoticeOrikaeshi.narabiTakasaOf({ 56, 56, 56 }, aida)).toBe(168 + aida * 2)
		expect(HikeiNoticeOrikaeshi.narabiTakasaOf({ 56, 56, 56, 56 }, aida)).toBe(224 + aida * 3)
		-- 絞って行数が増えた知らせは、その高さで数える（2 行 70・3 行 84）
		expect(HikeiNoticeOrikaeshi.narabiTakasaOf({ 70, 56, 84 }, aida)).toBe(210 + aida * 2)
		-- 今までの並びの枠（HikeiNoticeController の List。(HEIGHT + 間) × 4）より、4 件のときでも間 1 つぶん低い
		expect((56 + aida) * 4 - HikeiNoticeOrikaeshi.narabiTakasaOf({ 56, 56, 56, 56 }, aida)).toBe(aida)
	end
)

-- 並びの置き場所を確かめる、作った場面（倍率 1。ueInputOf と同じ画面。並びの左上は 300,100 で、1 件でも会話の枠（上端 140）に
-- 掛かって枠の下（260 + Aida 8 = 268）へ寄る。知らせは幅 248・高さ 56）
local function haichiInputOf(ken: { HikeiNoticeOrikaeshi.HaichiKen }): HikeiNoticeOrikaeshi.HaichiInput
	local ue = ueInputOf()
	return {
		x = 300,
		y = 100,
		haba = 248,
		scale = 1,
		narabiAida = 8,
		kaiwa = ue.kaiwa,
		senkyo = ue.senkyo,
		gamenHaba = 800,
		gamenTakasa = 400,
		botan = {},
		hoka = ue.hoka,
		ueHoka = {},
		gap = 6,
		aida = 8,
		gyoMax = 3,
		titleTakasa = titleTakasa,
		detailTakasa = detailTakasa,
		ken = ken,
	}
end
-- 寄せた先の知らせの右半分に掛かる操作ボタン（ガード 460〜510。Gap 6 手前の 454 まで絞ると幅 154）
local GUARD: HikeiNoticeOrikaeshi.Buhin = { name = "Guard", rect = { x = 460, y = 270, width = 50, height = 50 } }

test(
	"並びを会話の枠の下へ寄せるかは、出している件数ぶんの高さで決める。1 件ぶんの範囲が会話の枠より上なら寄せず、2 件目（消える途中の知らせでも）が掛かれば並びごと寄せる。保持した知らせと上へ置いた知らせは数えない",
	function()
		-- 並びの上端 56: 1 件（56〜112）は会話の枠（140〜）に掛からないので寄せない
		local input = haichiInputOf({ hikeiKen(NAGAI, NAGAI_KUGIRI) })
		input.y = 56
		local r = HikeiNoticeOrikaeshi.haichiOf(input)
		expect(r.oshi).toBe(0)
		expect(r.takasa).toBe(56)
		expect(r.ken[1].basho).toBe("Moto")
		expect(r.ken[1].y).toBe(56)
		-- 今までの 4 件ぶんの範囲（56〜312）は会話の枠に掛かり、1 件でも枠の下の 268 へ寄っていた
		expect(KaiwaWaku.oshiOf(input.kaiwa, { x = 300, y = 56, width = 248, height = 64 * 4 })).toBe(212)
		-- 2 件（56〜176）は掛かるので、並びごと枠の下へ寄せる。2 件目が消える途中でも数える
		for _, kieru in { false, true } do
			input.ken = { hikeiKen(NAGAI, NAGAI_KUGIRI), { hikei = false, kieru = kieru } }
			r = HikeiNoticeOrikaeshi.haichiOf(input)
			expect(r.oshi).toBe(212)
			expect(r.takasa).toBe(120)
			expect(r.ken[1].basho).toBe("Moto")
			expect(r.ken[1].y).toBe(268)
			expect(r.ken[2].y).toBe(332)
		end
		-- 件数 1〜4 の中身の高さと、寄せる高さ（上端 56。1 件だけ寄せない）
		for kensu, e in { { 56, 0 }, { 120, 212 }, { 184, 212 }, { 248, 212 } } do
			local ken: { HikeiNoticeOrikaeshi.HaichiKen } = {}
			for _ = 1, kensu do
				table.insert(ken, hikeiKen(MIJIKAI, MIJIKAI_KUGIRI))
			end
			input.ken = ken
			r = HikeiNoticeOrikaeshi.haichiOf(input)
			expect(r.takasa).toBe(e[1])
			expect(r.oshi).toBe(e[2])
			expect(r.ken[kensu].y).toBe(56 + e[2] + 64 * (kensu - 1))
		end
		-- 寄せた先で操作ボタンに掛かり、絞れない（行数の上限 1）知らせは保持する。並びから外れるので、残った 1 件は寄せない
		input.ken = { hikeiKen(NAGAI, NAGAI_KUGIRI), { hikei = false } }
		input.botan = { GUARD }
		input.gyoMax = 1
		r = HikeiNoticeOrikaeshi.haichiOf(input)
		expect(r.ken[1].basho).toBe("Hoji")
		expect(r.oshi).toBe(0)
		expect(r.takasa).toBe(56)
		expect(r.ken[2].basho).toBe("Moto")
		expect(r.ken[2].y).toBe(56)
		-- 知らせが無ければ寄せない
		input.ken = {}
		r = HikeiNoticeOrikaeshi.haichiOf(input)
		expect(r.oshi).toBe(0)
		expect(r.takasa).toBe(0)
	end
)

test(
	"秘計の知らせの置き場所は、元の場所（元の幅）→ 上（戦況の帯の下・会話の枠の上に元の幅）→ 絞り（添える文が行数の上限まで）→ 保持の順。絞れる知らせでも上に置けるなら上が先で、細い絞り（行数の上限を超える）は採らずに保持する",
	function()
		-- (1) 寄せた先（268）で操作ボタンに掛からない: 元の幅のまま
		local input = haichiInputOf({ hikeiKen(NAGAI, NAGAI_KUGIRI) })
		local r = HikeiNoticeOrikaeshi.haichiOf(input)
		local h = r.ken[1]
		expect(r.oshi).toBe(168)
		expect(h.basho).toBe("Moto")
		expect(h.x).toBe(300)
		expect(h.y).toBe(268)
		expect(h.haba).toBe(248)
		expect(h.takasa).toBe(56)
		expect(h.detailBun).toBe(NAGAI[2])
		expect(h.okiba).toBe(nil)
		-- (2) 掛かる: 幅 154 に絞れば入る（添える文 2 行）が、上に元の幅で全文が入るので上が先。並びには残らない
		input.botan = { GUARD }
		r = HikeiNoticeOrikaeshi.haichiOf(input)
		h = r.ken[1]
		expect(h.basho).toBe("Ue")
		expect(h.x).toBe(300)
		expect(h.y).toBe(56)
		expect(h.haba).toBe(248)
		expect(h.takasa).toBe(56)
		expect(h.titleGyo).toBe(1)
		expect(h.detailGyo).toBe(1)
		expect(h.detailBun).toBe(NAGAI[2])
		expect(r.oshi).toBe(0)
		expect(r.takasa).toBe(0)
		local k = h.orikaeshi :: HikeiNoticeOrikaeshi.Kekka
		expect(k.shiboru).toBe(true)
		expect(k.haba).toBe(154)
		expect((h.okiba :: HikeiNoticeOrikaeshi.Okiba).hairu).toBe(true)
		-- (3) 上は高さが 1px 足りない（会話の枠の上端 119）: 絞る。上下の Aida は削らない
		local kaiwa = input.kaiwa :: Rect
		kaiwa.y = 119
		r = HikeiNoticeOrikaeshi.haichiOf(input)
		h = r.ken[1]
		expect(h.basho).toBe("Shiboru")
		expect(h.x).toBe(300)
		expect(h.y).toBe(119 + 120 + 8)
		expect(h.haba).toBe(154)
		expect(h.takasa).toBe(70)
		expect(h.titleGyo).toBe(1)
		expect(h.detailGyo).toBe(2)
		expect(h.detailBun).toBe("Player1の効果が\n打ち消された")
		expect(table.concat((h.okiba :: HikeiNoticeOrikaeshi.Okiba).kakaru, ",")).toBe("Takasa,Kaiwa")
		-- (4) 上も不可で、絞ると添える文が行数の上限を超える: 絞らずに保持する（元の幅でボタンを覆う形にも戻さない）。
		-- 失敗の文は幅 100（操作ボタンが左へ 54 寄る）で 4 行になる。上限 3 では保持、上限 4 なら絞る
		input.ken = { hikeiKen(SHIPPAI, SHIPPAI_KUGIRI) }
		input.botan = { { name = "Guard", rect = { x = 406, y = 270, width = 50, height = 150 } } }
		r = HikeiNoticeOrikaeshi.haichiOf(input)
		h = r.ken[1]
		expect(h.basho).toBe("Hoji")
		expect(h.riyu).toBe("Gyo/Takasa,Kaiwa")
		expect(h.haba).toBe(248)
		expect(h.iruHaba).toBe(248)
		expect(h.iruTakasa).toBe(56)
		expect(r.oshi).toBe(0)
		expect(r.takasa).toBe(0)
		k = h.orikaeshi :: HikeiNoticeOrikaeshi.Kekka
		expect(k.shiboru).toBe(true)
		expect(k.haba).toBe(100)
		expect(k.titleGyo).toBe(1)
		expect(k.detailGyo).toBe(4)
		input.gyoMax = 4
		h = HikeiNoticeOrikaeshi.haichiOf(input).ken[1]
		expect(h.basho).toBe("Shiboru")
		expect(h.detailGyo).toBe(4)
		expect(h.takasa).toBe(98)
		-- 絞れない（見出しが 1 行で入らない・幅が残らない）知らせも、上が不可なら保持する。理由は「絞れない理由/上に置けない理由」
		input.gyoMax = 3
		input.ken = { hikeiKen(NAGAI, NAGAI_KUGIRI) }
		input.botan = { { name = "Guard", rect = { x = 380, y = 270, width = 50, height = 150 } } }
		h = HikeiNoticeOrikaeshi.haichiOf(input).ken[1]
		expect(h.basho).toBe("Hoji")
		expect(h.riyu).toBe("Midashi/Takasa,Kaiwa")
		input.botan = { { name = "Guard", rect = { x = 340, y = 270, width = 50, height = 150 } } }
		h = HikeiNoticeOrikaeshi.haichiOf(input).ken[1]
		expect(h.basho).toBe("Hoji")
		expect(h.riyu).toBe("Haba/Takasa,Kaiwa")
		-- 上が空けば（会話の枠が下がる）、保持していた知らせは上へ出せる。会話の枠が消えれば元の場所へ出せる
		kaiwa.y = 140
		h = HikeiNoticeOrikaeshi.haichiOf(input).ken[1]
		expect(h.basho).toBe("Ue")
		input.kaiwa = nil
		r = HikeiNoticeOrikaeshi.haichiOf(input)
		expect(r.oshi).toBe(0)
		expect(r.ken[1].basho).toBe("Moto")
		expect(r.ken[1].y).toBe(100)
	end
)

test(
	"実描画で 1 行多かった知らせは置き直す。上は 1 行ぶん高くして入れば上のまま、入らなければ絞りへ。絞って実描画で入らなかった幅はやめて保持する",
	function()
		local function kenOf(kaeru: (HikeiNoticeOrikaeshi.HaichiKen) -> ()): { HikeiNoticeOrikaeshi.HaichiKen }
			local ken = hikeiKen(NAGAI, NAGAI_KUGIRI)
			kaeru(ken)
			return { ken }
		end
		-- 上の空きは 76。1 行多い（56 + 14 = 70）でも入るので、高さ 70 で上に置く（上端は同じ 56。会話の枠との間は 14 残る）
		local input = haichiInputOf(kenOf(function(ken)
			ken.ueTashi = 1
		end))
		input.botan = { GUARD }
		local h = HikeiNoticeOrikaeshi.haichiOf(input).ken[1]
		expect(h.basho).toBe("Ue")
		expect(h.y).toBe(56)
		expect(h.takasa).toBe(70)
		expect(h.titleTakasa).toBe(26)
		expect(h.detailTakasa).toBe(34)
		expect(h.detailGyo).toBe(2)
		expect(h.iruTakasa).toBe(70)
		-- 空きが 66（会話の枠の上端 130）なら、見積もりの 1 行ずつ（56）は入るが、1 行多いと入らない: 絞りへ回す
		local kaiwa = input.kaiwa :: Rect
		kaiwa.y = 130
		input.ken = { hikeiKen(NAGAI, NAGAI_KUGIRI) }
		expect(HikeiNoticeOrikaeshi.haichiOf(input).ken[1].basho).toBe("Ue")
		input.ken = kenOf(function(ken)
			ken.ueTashi = 1
		end)
		h = HikeiNoticeOrikaeshi.haichiOf(input).ken[1]
		expect(h.basho).toBe("Shiboru")
		expect(h.haba).toBe(154)
		expect(table.concat((h.okiba :: HikeiNoticeOrikaeshi.Okiba).kakaru, ",")).toBe("Takasa,Kaiwa")
		-- 上に実描画で入らなかった知らせは、上を確かめない
		input.ken = kenOf(function(ken)
			ken.ueNg = true
		end)
		h = HikeiNoticeOrikaeshi.haichiOf(input).ken[1]
		expect(h.basho).toBe("Shiboru")
		expect(h.okiba).toBe(nil)
		-- 絞った幅 154 が実描画で入らなかった: その幅には絞らず保持する。ほかの幅（操作ボタンが動いて 160）なら絞れる
		input.ken = kenOf(function(ken)
			ken.ueNg = true
			ken.shiboriNg = { [154] = true }
		end)
		h = HikeiNoticeOrikaeshi.haichiOf(input).ken[1]
		expect(h.basho).toBe("Hoji")
		expect(h.riyu).toBe("Jitsu/Jitsu")
		input.botan = { { name = "Guard", rect = { x = 466, y = 270, width = 50, height = 50 } } }
		h = HikeiNoticeOrikaeshi.haichiOf(input).ken[1]
		expect(h.basho).toBe("Shiboru")
		expect(h.haba).toBe(160)
		-- 測り直しを重ねても決まらなかった知らせは、どの幅にも絞らない
		input.ken = kenOf(function(ken)
			ken.ueNg = true
			ken.shiboriNgSubete = true
		end)
		h = HikeiNoticeOrikaeshi.haichiOf(input).ken[1]
		expect(h.basho).toBe("Hoji")
		expect(h.riyu).toBe("Jitsu/Jitsu")
	end
)

test(
	"上の置き場所は 1 件まで。2 件とも操作ボタンに掛かれば、上の知らせを上へ、次の知らせは絞る（絞れなければ保持）。並びに残る知らせが元の場所にあって上の置き場所をふさぐなら、上へは置かない",
	function()
		-- 2 件とも寄せた先（268〜324、332〜388）で操作ボタン（270〜390）に掛かる
		local botan: { HikeiNoticeOrikaeshi.Buhin } =
			{ { name = "Guard", rect = { x = 460, y = 270, width = 50, height = 120 } } }
		local input = haichiInputOf({ hikeiKen(NAGAI, NAGAI_KUGIRI), hikeiKen(MIJIKAI, MIJIKAI_KUGIRI) })
		input.botan = botan
		local r = HikeiNoticeOrikaeshi.haichiOf(input)
		expect(r.ken[1].basho).toBe("Ue")
		expect(r.ken[1].y).toBe(56)
		-- 残った 1 件は並びの先頭（268）で絞る（短い文は幅 154 に 1 行で入る）
		expect(r.ken[2].basho).toBe("Shiboru")
		expect(r.ken[2].y).toBe(268)
		expect(r.ken[2].haba).toBe(154)
		expect(r.ken[2].takasa).toBe(56)
		expect(r.takasa).toBe(56)
		expect(r.oshi).toBe(168)
		-- 次の知らせが絞れなければ保持する（理由の後ろは Sumi。上の置き場所はほかの知らせが使っている）
		input.ken = { hikeiKen(NAGAI, NAGAI_KUGIRI), hikeiKen(NAGAI, NAGAI_KUGIRI) }
		input.gyoMax = 1
		r = HikeiNoticeOrikaeshi.haichiOf(input)
		expect(r.ken[1].basho).toBe("Ue")
		expect(r.ken[2].basho).toBe("Hoji")
		expect(r.ken[2].riyu).toBe("Gyo/Sumi")
		expect(r.takasa).toBe(0)
		-- 並びの上端 56 で、2 件（秘計の知らせと、置き場所を変えない知らせ）が掛かって寄る: 秘計の知らせを上へ移すと、残った
		-- 1 件は寄らずに元の場所（56〜112）へ戻り、上の置き場所（56〜）をふさぐ（Narabi）。上へは置かず、絞る
		input = haichiInputOf({ hikeiKen(NAGAI, NAGAI_KUGIRI), { hikei = false } })
		input.y = 56
		input.botan = botan
		r = HikeiNoticeOrikaeshi.haichiOf(input)
		expect(r.oshi).toBe(212)
		expect(r.ken[1].basho).toBe("Shiboru")
		expect(r.ken[1].y).toBe(268)
		local o = r.ken[1].okiba :: HikeiNoticeOrikaeshi.Okiba
		expect(o.hairu).toBe(false)
		expect(table.find(o.kakaru, "Haba") ~= nil).toBe(true)
		expect(r.ken[2].basho).toBe("Moto")
		expect(r.ken[2].y).toBe(268 + 70 + 8)
	end
)

test(
	"代表の画面: 720x465・持ち込み 3 枚は 1 件なら並びを寄せず、元の場所に元の幅で出す（今までは 4 件ぶんの枠で寄って実 57px・4 行に絞れていた）。590x465・2 枚は 1 件でも会話の枠に掛かって寄り、上も絞りも不可なので保持する（今までは元の幅でガードに掛かっていた）",
	function()
		-- 画面、持ち込みの枚数、置き場所、寄せる高さ、左上（実際のピクセル）、幅と高さ（並びの単位。幅は切り捨て）、添える文の行数、保持の理由
		local cases: { { any } } = {
			{ 720, 465, 3, "Moto", 0, 308, 54, 303, 56, 1, "" },
			{ 660, 465, 3, "Moto", 0, 282, 49, 277, 56, 1, "" },
			{ 750, 475, 3, "Moto", 0, 321, 56, 315, 56, 1, "" },
			{ 590, 465, 3, "Moto", 0, 252, 44, 248, 56, 1, "" },
			{ 660, 465, 2, "Shiboru", 132, 282, 182, 144, 70, 2, "" },
			{ 750, 475, 2, "Shiboru", 131, 321, 188, 126, 70, 2, "" },
			{ 590, 465, 2, "Hoji", 0, 252, 178, 248, 56, 1, "Haba/Takasa,Kaiwa" },
			{ 590, 465, 0, "Hoji", 0, 252, 178, 248, 56, 1, "Haba/Takasa,Kaiwa" },
		}
		for _, c in cases do
			local b = bamenOf(c[1], c[2], nil, nil, 4, c[3])
			local r = haichiOf(b, { hikeiKen(SHIPPAI, SHIPPAI_KUGIRI) })
			local h = r.ken[1]
			expect(h.basho).toBe(c[4])
			expect(math.floor(r.oshi)).toBe(c[5])
			expect(math.floor(h.x)).toBe(c[6])
			expect(math.floor(h.y)).toBe(c[7])
			expect(math.floor(h.haba)).toBe(c[8])
			expect(h.takasa).toBe(c[9])
			expect(h.detailGyo).toBe(c[10])
			expect(h.riyu).toBe(c[11])
			-- 元の幅で要る大きさ（実際のピクセル。1 行ずつで高さ 48）
			expect(h.iruHaba).toBeNear(b.layout.hikeiNoticeWidth * b.layout.hikeiNoticeScale, 1e-6)
			expect(h.iruTakasa).toBeNear(48, 1e-6)
		end
		-- 720x465・3 枚を今までの 4 件ぶんの範囲で寄せると、会話の枠の下の操作ボタンの高さまで下がり、実機では幅 67
		-- （実 57.4px）・添える文 4 行に絞れていた（DEV 2026-11-14 10:03。この見積もりでは見出しが入らず Midashi）。幅 67 の
		-- 添える文は行数の上限 3 を超えるので、今の決まりではこの絞りは採らない
		local b = bamenOf(720, 465, nil, nil, 4, 3)
		local jb = jitsuOf(b)
		expect(jb.y > b.y + 100).toBe(true)
		expect(kekkaOf(jb, SHIPPAI[1], SHIPPAI[2], SHIPPAI_KUGIRI).kakaru).toBe(true)
		expect(67 * b.layout.hikeiNoticeScale).toBeNear(57.4, 0.05)
		local g = HikeiNoticeOrikaeshi.gyoOf(67, SHIPPAI[1], SHIPPAI[2], SHIPPAI_KUGIRI, titleTakasa, detailTakasa)
		expect(g.detailGyo > Config.TouchControls.HikeiNoticeShiboriGyoMax).toBe(true)
		-- 同じ画面でも、置き場所を変えない知らせ（目標の指示など）と 2 件になると並びごと寄り、秘計の知らせは保持になる
		-- （目標の指示が消えて 1 件になれば、元の場所へ出せる）
		local r = haichiOf(b, { hikeiKen(SHIPPAI, SHIPPAI_KUGIRI), { hikei = false } })
		expect(r.ken[1].basho).toBe("Hoji")
		expect(r.ken[2].basho).toBe("Moto")
		expect(r.oshi).toBe(0)
		-- 会話の枠が消えれば、590x465・2 枚の保持していた知らせも元の場所へ出せる
		b = bamenOf(590, 465, nil, nil, 0, 2)
		r = haichiOf(b, { hikeiKen(SHIPPAI, SHIPPAI_KUGIRI) })
		expect(r.ken[1].basho).toBe("Moto")
		expect(r.oshi).toBe(0)
	end
)

test(
	"どの画面（総当たり 399400 組）でも、出している件数で数えた並びの置き場所は、元の場所（元の幅の 1 行ずつに全文が入る）か絞り・折り返し（添える文 3 行まで）か保持になり、出す知らせは操作ボタンに掛からず、会話の枠とは描画後の座標で 8px 以上あく。1 件なら保持は長い文 944 組・失敗の文 1075 組、置き場所を変えない知らせとの 2 件なら 2646 組",
	function()
		local kazu: { [string]: number } = {}
		local function tasu(key: string)
			kazu[key] = (kazu[key] or 0) + 1
		end
		local failures: { string } = {}
		local gyoMaxMita = 0
		local habaMin = math.huge
		local kaiwaAidaMin = math.huge
		for _, mode in { { nil, nil, "nashi" }, { true, nil, "sumaho" }, { nil, true, "tablet" } } :: { { any } } do
			for width = 480, 1400, 10 do
				for height = 320, 1000, 5 do
					if width < height then
						continue
					end
					for _, gyo in { 0, 2, 3, 4 } do
						for mai = 0, 3 do
							if mode[1] and gyo > 2 then
								continue
							end
							local b = bamenOf(width, height, mode[1], mode[2], gyo, mai)
							local s = b.layout.hikeiNoticeScale
							local gap = HikeiNoticeOrikaeshi.gapOf(b.layout)
							for _, v in
								{
									{ "N1", { hikeiKen(NAGAI, NAGAI_KUGIRI) } },
									{ "S1", { hikeiKen(SHIPPAI, SHIPPAI_KUGIRI) } },
									{ "N2", { hikeiKen(NAGAI, NAGAI_KUGIRI), { hikei = false } } },
								} :: { { any } }
							do
								local label = `{mode[3]} {width}x{height} gyo{gyo} mai{mai} {v[1]}`
								local r = haichiOf(b, v[2])
								local h = r.ken[1]
								tasu(`{v[1]} {h.basho}`)
								if v[1] == "N1" then
									-- 四捨五入で丸める場合（比べるための数。会話の枠が無ければ同じ結果）
									local shisha = if b.kaiwa then haichiOf(b, v[2], nil, false).ken[1] else h
									tasu(`Shisha {shisha.basho}`)
								end
								tasu(`{v[1]} {h.basho} {mode[3]}`)
								if h.basho == "Hoji" then
									tasu(`{v[1]} Hoji {h.riyu}`)
									tasu(`{v[1]} Hoji mai{mai}`)
								elseif h.basho == "Shiboru" then
									gyoMaxMita = math.max(gyoMaxMita, h.detailGyo)
									habaMin = math.min(habaMin, h.haba)
								end
								if h.basho ~= "Hoji" then
									local hani = { x = h.x, y = h.y, width = h.haba * s, height = h.takasa * s }
									-- 元の場所のままの知らせは、今までの決まりどおり操作ボタンに掛からなければよい（Gap は絞ったとき・上へ
									-- 置いたときにあける）。会話の枠との間は、寄せても寄せなくても、描画後の座標（外向きに丸めた整数の
									-- ピクセル）で Aida 以上（丸め前の 7.57px を許さない。足りない並びは枠の下へ寄せる）
									local moto = h.basho == "Moto"
									for _, each in b.botan do
										if
											TouchLayout.overlaps(
												hani,
												if moto then each.rect else sotoOf(each.rect),
												if moto then 0 else gap - 1
											)
										then
											table.insert(failures, `{label}: {h.basho} が {each.name} に近い`)
										end
									end
									if b.kaiwa then
										local aida = HikeiNoticeOrikaeshi.marumeAidaOf(hani, b.kaiwa)
										kaiwaAidaMin = math.min(kaiwaAidaMin, aida)
										if aida < Config.KaiwaWaku.Aida then
											table.insert(
												failures,
												`{label}: {h.basho} が会話の枠に近い（{aida}）`
											)
										end
									end
									-- Moto は元の幅の 1 行に全文が入る（末尾を省かない）
									if moto and v[1] ~= "N2" then
										local moji = h.haba - HikeiNoticeOrikaeshi.YOKO
										local bun = (v[2] :: any)[1]
										if
											titleTakasa(bun.title, moji) > titleTakasa(bun.title, math.huge)
											or detailTakasa(bun.detail, moji) > detailTakasa(bun.detail, math.huge)
										then
											table.insert(failures, `{label}: Moto に全文が入らない`)
										end
									end
								end
							end
						end
					end
				end
			end
		end
		expect(table.concat(failures, "\n", 1, math.min(#failures, 20))).toBe("")
		expect(kaiwaAidaMin).toBe(Config.KaiwaWaku.Aida)
		-- 模型の上の組の数で、実機で起きる割合ではない（画面・会話の枠の行数・持ち込みの枚数の組）。かっこの中は 2026-11-14 13:20
		-- の DEV 報告（Moto の末尾の省略を許し、会話の枠との間を丸め前の 7.57px まで許していた）の数
		-- 長い文 1 件（N1）: 元の場所 364910（366518）、絞り 33546（32744）、保持 944（138）。増えた保持 806 と絞り 802 は、
		-- 会話の枠のすぐ上に丸め前 7.57〜8.0px で残っていた知らせを、外向きに丸めた座標で 8px に足りないので枠の下へ寄せた分
		-- （例: 480x320 は知らせの下端 84、枠の上端 91.57 → 91）。上へ置く組は 0
		local function e(key: string, n: number?)
			expect(`{key} {kazu[key]}`).toBe(`{key} {n}`)
		end
		-- 会話の枠を低くした後の数（KaiwaWaku 節の MotoBai 0.78。#159 の本人の決定 2026-11-24。枠が低くなった分、掛かる組が減った）。
		-- 上と下の文の数は低くする前。N1: 元の場所 364910 → 366214、絞り 33546 → 32242。四捨五入: 365773 → 367265、
		-- 33096 → 31604。S1: 364008 → 365312、34317 → 33013。N2: 359803 → 361230、36951 → 35538、保持 2646 → 2632
		-- （端末の判断なし 1777 → 1763）。ほかの保持の数は同じ
		e("N1 Moto", 366214)
		e("N1 Ue", nil)
		e("N1 Shiboru", 32242)
		e("N1 Hoji", 944)
		e("N1 Hoji Midashi/Takasa,Kaiwa", 503)
		e("N1 Hoji Haba/Takasa,Kaiwa", 441)
		e("N1 Hoji nashi", 550)
		e("N1 Hoji tablet", 388)
		e("N1 Hoji sumaho", 6)
		-- 同じ長い文 1 件を四捨五入で丸めて数えると（marumeOf の soto が false。2026-11-14 の実描画の前の既定）、元の場所
		-- 365773、絞り 33096、保持 531
		e("Shisha Moto", 367265)
		e("Shisha Ue", nil)
		e("Shisha Shiboru", 31604)
		e("Shisha Hoji", 531)
		-- 失敗の文 1 件（S1。見出し 2 字・添える文 17 字）: 元の場所 364008（366518）、絞り・折り返し 34317（32683）、保持 1075（199）。
		-- この見積もりでは、添える文が元の幅の 1 行に入らない狭い画面（今までは末尾を省いて出していた）があり、元の場所・元の
		-- 幅のまま 2 行に折り返す（操作ボタンに近づけば幅も絞る）。折り返すと高くなって、会話の枠が無くても拠点の固定札・詳細の
		-- 2 段に掛かる 48 組（480x410・480x445〜460、タブレットの 480x335〜365）は保持になる
		e("S1 Moto", 365312)
		e("S1 Ue", nil)
		e("S1 Shiboru", 33013)
		e("S1 Hoji", 1075)
		e("S1 Hoji Haba/Takasa,Kaiwa", 500)
		e("S1 Hoji Midashi/Takasa,Kaiwa", 361)
		e("S1 Hoji Gyo/Takasa,Kaiwa", 100)
		e("S1 Hoji Status/Takasa,Kaiwa", 66)
		e("S1 Hoji KoteiFuda/KaiwaNashi", 32)
		e("S1 Hoji ButaiShosai/KaiwaNashi", 16)
		e("S1 Hoji nashi", 619)
		e("S1 Hoji tablet", 450)
		e("S1 Hoji sumaho", 6)
		-- 長い文と、置き場所を変えない知らせ（目標の指示など）の 2 件（N2）: 元の場所 359803（359927）、絞り 36951（36877）、
		-- 保持 2646（2596）。端末の判断なし 1777・タブレット 863・スマホ 6
		e("N2 Moto", 361230)
		e("N2 Ue", nil)
		e("N2 Shiboru", 35538)
		e("N2 Hoji", 2632)
		e("N2 Hoji nashi", 1763)
		e("N2 Hoji tablet", 863)
		e("N2 Hoji sumaho", 6)
		-- 絞った知らせの添える文は 3 行まで、幅のいちばん狭い値は 99（並びの単位。実 約 85px）
		expect(gyoMaxMita).toBe(3)
		expect(habaMin).toBe(99)
	end
)

-- 元の幅（248。文字の幅 222）の 1 行に入らない添える文（22 字で 231）
local NAGANAGA = { "兵糧庫", "ながいなまえのプレイヤーの効果が打ち消された" }
local NAGANAGA_KUGIRI = { "ながいなまえのプレイヤーの", "効果が", "打ち消された" }

test(
	"元の場所（Moto）も全文の収まりを条件にする。元の幅の 1 行に入らない添える文は末尾を省かず、元の場所・元の幅のまま区切りで折り返す（操作ボタンに掛からなければ幅は絞らない）。実描画で入らなかった知らせは 1 行ぶん高くして折り返す。見出しが 1 行に入らなければ保持する",
	function()
		-- PC の配置と同じ（操作ボタン・ほかの HUD・会話の枠なし）
		local function pcOf(ken: { HikeiNoticeOrikaeshi.HaichiKen }): HikeiNoticeOrikaeshi.HaichiInput
			local input = haichiInputOf(ken)
			input.kaiwa, input.senkyo, input.hoka = nil, nil, {}
			return input
		end
		-- 1 行に入る文は今までどおり Moto（幅 248・高さ 56・1 行ずつ）
		local r = HikeiNoticeOrikaeshi.haichiOf(pcOf({ hikeiKen(NAGAI, NAGAI_KUGIRI) }))
		expect(r.ken[1].basho).toBe("Moto")
		expect(r.ken[1].takasa).toBe(56)
		expect(r.ken[1].detailBun).toBe(NAGAI[2])
		-- 1 行に入らない文: 元の場所・元の幅のまま 2 行（高さ 70）。全文が残る
		r = HikeiNoticeOrikaeshi.haichiOf(pcOf({ hikeiKen(NAGANAGA, NAGANAGA_KUGIRI) }))
		local h = r.ken[1]
		expect(h.basho).toBe("Shiboru")
		expect(h.x).toBe(300)
		expect(h.y).toBe(100)
		expect(h.haba).toBe(248)
		expect(h.takasa).toBe(70)
		expect(h.titleGyo).toBe(1)
		expect(h.detailGyo).toBe(2)
		expect(h.detailBun).toBe("ながいなまえのプレイヤーの効果が\n打ち消された")
		expect((string.gsub(h.detailBun, "\n", ""))).toBe(NAGANAGA[2])
		expect((h.orikaeshi :: HikeiNoticeOrikaeshi.Kekka).kakaru).toBe(false)
		-- 2 件なら、下の知らせは折り返した高さの分だけ下がる
		r = HikeiNoticeOrikaeshi.haichiOf(pcOf({ hikeiKen(NAGANAGA, NAGANAGA_KUGIRI), hikeiKen(NAGAI, NAGAI_KUGIRI) }))
		expect(r.ken[2].basho).toBe("Moto")
		expect(r.ken[2].y).toBe(100 + 70 + 8)
		expect(r.takasa).toBe(70 + 8 + 56)
		-- 見積もりは 1 行でも、実描画で入らなかった（motoNg）知らせは Moto に置かず、1 行ぶん高くして折り返す
		local ken = hikeiKen(NAGAI, NAGAI_KUGIRI)
		ken.motoNg = true
		r = HikeiNoticeOrikaeshi.haichiOf(pcOf({ ken }))
		expect(r.ken[1].basho).toBe("Shiboru")
		expect(r.ken[1].haba).toBe(248)
		expect(r.ken[1].takasa).toBe(70)
		expect(r.ken[1].detailGyo).toBe(2)
		-- 折り返しても実描画で入らなかった幅（shiboriNg）は採らず、保持する
		ken.shiboriNg = { [248] = true }
		r = HikeiNoticeOrikaeshi.haichiOf(pcOf({ ken }))
		expect(r.ken[1].basho).toBe("Hoji")
		expect(r.ken[1].riyu).toBe("Jitsu/SenkyoNashi")
		-- 添える文が行数の上限を超えるなら保持する（3 行まで）
		local nagai4 = string.rep("あいうえおかきくけこ", 7)
		r = HikeiNoticeOrikaeshi.haichiOf(pcOf({ hikeiKen({ "兵糧庫", nagai4 }) }))
		expect(r.ken[1].basho).toBe("Hoji")
		expect(string.sub(r.ken[1].riyu, 1, 4)).toBe("Gyo/")
		-- 見出しが 1 行に入らない（10 字で 240）: 見出しは折り返さないので保持する
		r = HikeiNoticeOrikaeshi.haichiOf(
			pcOf({ hikeiKen({ "とてもながいひけいのなまえ", "Player1が発動" }) })
		)
		expect(r.ken[1].basho).toBe("Hoji")
		expect(string.sub(r.ken[1].riyu, 1, 8)).toBe("Midashi/")
	end
)

test(
	"折り返して高くなる知らせは、その高さで会話の枠の下へ寄せるかを決める。高くなった範囲が操作ボタンに近づけば幅も絞り、ほかの HUD に新しく掛かるなら保持する",
	function()
		-- 並びの上端 70: 1 行ずつ（70〜126）なら会話の枠（140〜）の上に 14 あくが、2 行（70〜140）は間が 0 になるので枠の下へ寄せる
		local input = haichiInputOf({ hikeiKen(NAGAI, NAGAI_KUGIRI) })
		input.y = 70
		local r = HikeiNoticeOrikaeshi.haichiOf(input)
		expect(r.oshi).toBe(0)
		expect(r.ken[1].basho).toBe("Moto")
		input.ken = { hikeiKen(NAGANAGA, NAGANAGA_KUGIRI) }
		-- 上（戦況の帯の下 56〜126。会話の枠まで 14）が空いていれば、今までの順どおり先に上へ置く
		r = HikeiNoticeOrikaeshi.haichiOf(input)
		expect(r.ken[1].basho).toBe("Ue")
		expect(r.ken[1].y).toBe(56)
		expect(r.ken[1].takasa).toBe(70)
		-- 上に置けなければ（戦況の帯の範囲なし）、枠の下へ寄せて元の幅のまま折り返す
		input.senkyo = nil
		r = HikeiNoticeOrikaeshi.haichiOf(input)
		expect(r.oshi).toBe(198)
		expect(r.takasa).toBe(70)
		expect(r.ken[1].basho).toBe("Shiboru")
		expect(r.ken[1].y).toBe(268)
		expect(r.ken[1].haba).toBe(248)
		expect(r.ken[1].takasa).toBe(70)
		-- 寄せた先で操作ボタン（ガード 460〜）に掛かれば、今までどおり幅も絞る
		input.botan = { GUARD }
		r = HikeiNoticeOrikaeshi.haichiOf(input)
		expect(r.ken[1].basho).toBe("Shiboru")
		expect(r.ken[1].haba).toBe(154)
		expect((r.ken[1].orikaeshi :: HikeiNoticeOrikaeshi.Kekka).kakaru).toBe(true)
		-- 会話の枠なしで、折り返して高くなった範囲（100〜170）が拠点の固定札（160〜）に新しく掛かる: 折り返さず保持する
		input = haichiInputOf({ hikeiKen(NAGANAGA, NAGANAGA_KUGIRI) })
		input.kaiwa = nil
		input.hoka = { { name = "KoteiFuda", rect = { x = 300, y = 160, width = 200, height = 30 } } }
		r = HikeiNoticeOrikaeshi.haichiOf(input)
		expect(r.ken[1].basho).toBe("Hoji")
		expect(r.ken[1].riyu).toBe("KoteiFuda/KaiwaNashi")
		-- 1 行に入る文なら、同じ場面でも元の場所に出る
		input.ken = { hikeiKen(NAGAI, NAGAI_KUGIRI) }
		expect(HikeiNoticeOrikaeshi.haichiOf(input).ken[1].basho).toBe("Moto")
	end
)

test(
	"会話の枠との間は、描画後の座標（外向きに丸めた整数のピクセル）で 8px 以上あける。枠のすぐ上に残っていた知らせも足りなければ枠の下へ寄せ、寄せた先の上端は丸めた枠の下端から 8px 下の整数にする。実描画で足りなかったときは、寄せ直す・1px ずつ足す",
	function()
		-- 丸め方: 既定は外向き（左上は切り下げ、右下は切り上げ）、soto が false なら四捨五入
		local m = HikeiNoticeOrikaeshi.marumeOf({ x = 10.4, y = 91.57, width = 20.2, height = 30 })
		expect(`{m.x},{m.y} {m.width}x{m.height}`).toBe("10,91 21x31")
		m = HikeiNoticeOrikaeshi.marumeOf({ x = 10.4, y = 91.57, width = 20.2, height = 30 }, false)
		expect(`{m.x},{m.y} {m.width}x{m.height}`).toBe("10,92 21x30")
		-- 整数の範囲は、どちらの丸め方でも変わらない（誤差で 1px 広げない）
		m = HikeiNoticeOrikaeshi.marumeOf({ x = 300, y = 268.0000001, width = 248, height = 56 })
		expect(`{m.x},{m.y} {m.width}x{m.height}`).toBe("300,268 248x56")
		local a = { x = 0, y = 36, width = 100, height = 48 }
		local kaiwa = { x = 0, y = 91.57, width = 100, height = 60 }
		expect(HikeiNoticeOrikaeshi.marumeAidaOf(a, kaiwa)).toBe(7)
		expect(HikeiNoticeOrikaeshi.marumeAidaOf(a, kaiwa, false)).toBe(8)

		-- 並びの上端 76.4: 1 件（下端 132.4 → 133）と会話の枠（上端 140.44 → 140）の間は、丸め前 8.04・外向きに丸めて 7。
		-- 枠の下へ寄せる。寄せた先は、外向きの枠の下端 261（260.44 の切り上げ）の 8px 下（269）
		local input = haichiInputOf({ hikeiKen(NAGAI, NAGAI_KUGIRI) })
		input.y = 76.4
		input.kaiwa = { x = 100, y = 140.44, width = 500, height = 120 }
		local r = HikeiNoticeOrikaeshi.haichiOf(input)
		expect(r.ken[1].basho).toBe("Moto")
		expect(r.ken[1].y).toBe(269)
		expect(r.oshi).toBeNear(269 - 76.4, 1e-9)
		-- 四捨五入なら 8px（132 と 140）で寄せない
		input.marumeSoto = false
		expect(HikeiNoticeOrikaeshi.haichiOf(input).oshi).toBe(0)
		input.marumeSoto = nil
		-- 外向きに丸めても 8px ある並び（上端 76: 下端 132、枠の上端 140）は寄せない
		input.y = 76
		r = HikeiNoticeOrikaeshi.haichiOf(input)
		expect(r.oshi).toBe(0)
		expect(r.ken[1].y).toBe(76)
		-- 実描画で足りなかった（kaiwaOsu）: 見積もりで足りていても枠の下へ寄せる
		input.kaiwaOsu = true
		r = HikeiNoticeOrikaeshi.haichiOf(input)
		expect(r.ken[1].y).toBe(269)
		-- 寄せた先でも実描画で足りなかった（kaiwaTashi）: その分だけ下げる
		input.kaiwaTashi = 1
		r = HikeiNoticeOrikaeshi.haichiOf(input)
		expect(r.ken[1].y).toBe(270)
		-- 横に 8px 以上離れた並び・もう枠の 8px 下にある並びは、kaiwaOsu でも動かさない
		input.kaiwaTashi = nil
		input.x = 608
		expect(HikeiNoticeOrikaeshi.haichiOf(input).oshi).toBe(0)
		input.x, input.y = 300, 269
		expect(HikeiNoticeOrikaeshi.haichiOf(input).oshi).toBe(0)

		-- 代表の画面 480x320・会話 2 行・持ち込み 1 枚: 知らせの下端 84、枠の上端 91.57（外向きに 91）で 7px。今までは寄せずに
		-- 元の場所へ出していた。枠の下へ寄せると操作ボタンに掛かり、絞れず（見出しが入らない）、上も高さが足りないので保持する。
		-- 四捨五入（92）なら 8px で元の場所のまま
		local b = bamenOf(480, 320, nil, nil, 2, 1)
		expect((b.kaiwa :: Rect).y).toBeNear(91.5714, 1e-3)
		local h = haichiOf(b, { hikeiKen(NAGAI, NAGAI_KUGIRI) }).ken[1]
		expect(h.basho).toBe("Hoji")
		expect(h.riyu).toBe("Midashi/Takasa,Kaiwa")
		expect(haichiOf(b, { hikeiKen(NAGAI, NAGAI_KUGIRI) }, nil, false).ken[1].basho).toBe("Moto")
		-- 490x320（下端 84.75、枠の上端 92.44）は、どちらの丸め方でも 7px で保持
		b = bamenOf(490, 320, nil, nil, 2, 1)
		expect(haichiOf(b, { hikeiKen(NAGAI, NAGAI_KUGIRI) }).ken[1].basho).toBe("Hoji")
		expect(haichiOf(b, { hikeiKen(NAGAI, NAGAI_KUGIRI) }, nil, false).ken[1].basho).toBe("Hoji")
	end
)

test(
	"絞った知らせが実描画で見積もりより 1 行多かったら（shiboriTashi）、その行数ぶん高くして確かめ直す。行数の上限（3 行）を超えるなら絞らない",
	function()
		local input = haichiInputOf({ hikeiKen(NAGAI, NAGAI_KUGIRI) })
		input.botan = { GUARD }
		input.senkyo = nil
		local r = HikeiNoticeOrikaeshi.haichiOf(input)
		expect(r.ken[1].basho).toBe("Shiboru")
		expect(r.ken[1].haba).toBe(154)
		local gyo, takasa = r.ken[1].detailGyo, r.ken[1].takasa
		local ken = hikeiKen(NAGAI, NAGAI_KUGIRI)
		ken.shiboriTashi = 1
		input.ken = { ken }
		r = HikeiNoticeOrikaeshi.haichiOf(input)
		expect(r.ken[1].basho).toBe("Shiboru")
		expect(r.ken[1].detailGyo).toBe(gyo + 1)
		expect(r.ken[1].takasa).toBe(takasa + 14)
		expect(r.ken[1].detailTakasa).toBe((takasa - 56 + 20) + 14)
		-- 上限を超える行数になるなら保持する
		ken.shiboriTashi = 4 - gyo
		r = HikeiNoticeOrikaeshi.haichiOf(input)
		expect(r.ken[1].basho).toBe("Hoji")
		expect(string.sub(r.ken[1].riyu, 1, 4)).toBe("Gyo/")
	end
)

-- 比較用の候補 E（攻撃ボタンの下・移動スティックを出す範囲の右。#144 の PM判断 2026-11-14 15:51）
local function eHaichiOf(
	b: Bamen,
	ken: { HikeiNoticeOrikaeshi.HaichiKen },
	eKoho: boolean?,
	jump: Rect?
): HikeiNoticeOrikaeshi.HaichiKekka
	local narabi = scaled(b.layout.hikeiNotice, b.layout.scale)
	return HikeiNoticeOrikaeshi.haichiOf({
		x = narabi.x,
		y = narabi.y,
		haba = b.layout.hikeiNoticeWidth,
		scale = b.layout.hikeiNoticeScale,
		narabiAida = HudKankaku.Narabi,
		kaiwa = b.kaiwa,
		senkyo = HikeiNoticeOrikaeshi.senkyoOf(b.layout),
		gamenHaba = b.layout.width * b.layout.scale,
		gamenTakasa = b.layout.height * b.layout.scale,
		botan = b.botan,
		hoka = b.hoka,
		ueHoka = { HikeiNoticeOrikaeshi.stickOf(b.layout) },
		gap = HikeiNoticeOrikaeshi.gapOf(b.layout),
		aida = Config.KaiwaWaku.Aida,
		gyoMax = Config.TouchControls.HikeiNoticeShiboriGyoMax,
		titleTakasa = titleTakasa,
		detailTakasa = detailTakasa,
		ken = ken,
		eKoho = eKoho,
		eSakeru = if eKoho then HikeiNoticeOrikaeshi.eSakeruOf(b.layout, b.kaiwa, jump) else nil,
	})
end

test(
	"候補 E を試さない（既定）なら、保持の結果は今までと同じ。試すと、保持の理由の後ろに候補 E に置けない理由が付く",
	function()
		local b = bamenOf(590, 465, nil, nil, 4, 2)
		local off = eHaichiOf(b, { hikeiKen(SHIPPAI, SHIPPAI_KUGIRI) }).ken[1]
		expect(off.basho).toBe("Hoji")
		expect(off.riyu).toBe("Haba/Takasa,Kaiwa")
		-- 配置のジャンプ（大小どちらのボタンも入る範囲 420,255 145x190）を渡すと、攻撃の下の左端がジャンプに近すぎる
		local awase = scaled(b.layout.jump, b.layout.scale)
		expect(awase.x).toBe(420)
		expect(awase.width).toBe(145)
		local on = eHaichiOf(b, { hikeiKen(SHIPPAI, SHIPPAI_KUGIRI) }, true, awase).ken[1]
		expect(on.basho).toBe("Hoji")
		expect(on.riyu).toBe("Haba/Takasa,Kaiwa/E:Jump")
		expect(on.x).toBe(off.x)
		expect(on.iruTakasa).toBe(off.iruTakasa)
	end
)

test(
	"590x465・持ち込み 2 枚・会話の枠 4 行: ジャンプを画面の大きさから 1 つに決めた計算値（495,375 70x70）で、保持になる失敗の知らせは候補 E（攻撃の下・移動スティックの範囲の右）に元の幅の 1 行ずつで全文が入る",
	function()
		local b = bamenOf(590, 465, nil, nil, 4, 2)
		local jump = HikeiNoticeOrikaeshi.eJumpOf(b.layout)
		expect(jump.x).toBe(495)
		expect(jump.y).toBe(375)
		expect(jump.width).toBe(70)
		expect(jump.height).toBe(70)
		-- ジャンプを渡さなければ、この計算値を使う
		local h = eHaichiOf(b, { hikeiKen(SHIPPAI, SHIPPAI_KUGIRI) }, true).ken[1]
		expect(h.basho).toBe("E")
		expect(h.riyu).toBe("")
		-- 移動スティックの範囲の右端 236 + 8、攻撃の下端 328.75 + 8 を切り上げた位置。幅と高さは元のまま（実 213x48）
		expect(h.x).toBe(244)
		expect(h.y).toBe(337)
		expect(math.floor(h.haba)).toBe(248)
		expect(h.takasa).toBe(56)
		expect(h.detailGyo).toBe(1)
		expect(h.detailBun).toBe(SHIPPAI[2])
		local o = h.okiba :: HikeiNoticeOrikaeshi.Okiba
		expect(o.namae).toBe("E")
		-- 空き（8px 内側）は 338x120
		expect(o.akiHaba).toBe(338)
		expect(o.akiTakasa).toBe(120)
		-- 置いた範囲は、避ける部品の全部と 8px 以上あき、画面の中
		local s = b.layout.hikeiNoticeScale
		local hani: Rect = { x = h.x, y = h.y, width = h.haba * s, height = h.takasa * s }
		for _, each in HikeiNoticeOrikaeshi.eSakeruOf(b.layout, b.kaiwa, jump) do
			expect(TouchLayout.overlaps(hani, each.rect, 8 - 1e-6)).toBe(false)
		end
		expect(hani.x + hani.width <= 590 - 8).toBe(true)
		expect(hani.y + hani.height <= 465 - 8).toBe(true)
		-- 実描画で入らなかった（eNg）なら、保持に戻る
		local ken = hikeiKen(SHIPPAI, SHIPPAI_KUGIRI)
		ken.eNg = true
		local ng = eHaichiOf(b, { ken }, true, jump).ken[1]
		expect(ng.basho).toBe("Hoji")
		expect(ng.riyu).toBe("Haba/Takasa,Kaiwa/E:Jitsu")
		-- 元の場所に置ける画面（会話なし）は、候補 E を試しても変わらない
		local nashi = bamenOf(590, 465, nil, nil, 0, 2)
		expect(eHaichiOf(nashi, { hikeiKen(SHIPPAI, SHIPPAI_KUGIRI) }, true, jump).ken[1].basho).toBe("Moto")
	end
)

test(
	"480x410・持ち込み 2 枚・会話なし: 攻撃の下は 410 - 380 = 30px（8px ずつあけると 14px）で、実 48px の全文は入らない。候補 E を試しても保持のまま（理由 E:Takasa）",
	function()
		local b = bamenOf(480, 410, nil, nil, 0, 2)
		local off = eHaichiOf(b, { hikeiKen(SHIPPAI, SHIPPAI_KUGIRI) }).ken[1]
		expect(off.basho).toBe("Hoji")
		expect(off.riyu).toBe("KoteiFuda/KaiwaNashi")
		-- ジャンプの計算値は 385,320 70x70（親の実測と同じ）
		local jump = HikeiNoticeOrikaeshi.eJumpOf(b.layout)
		expect(jump.x).toBe(385)
		expect(jump.y).toBe(320)
		expect(jump.width).toBe(70)
		local on = eHaichiOf(b, { hikeiKen(SHIPPAI, SHIPPAI_KUGIRI) }, true).ken[1]
		expect(on.basho).toBe("Hoji")
		expect(on.riyu).toBe("KoteiFuda/KaiwaNashi/E:Takasa")
		local stick = HikeiNoticeOrikaeshi.stickOf(b.layout).rect
		local attack = b.botan[1].rect
		local e = HikeiNoticeOrikaeshi.eOf({
			attack = attack,
			stick = stick,
			gamenHaba = 480,
			gamenTakasa = 410,
			haba = b.layout.hikeiNoticeWidth,
			scale = b.layout.hikeiNoticeScale,
			title = SHIPPAI[1],
			detail = SHIPPAI[2],
			detailKugiri = SHIPPAI_KUGIRI,
			sakeru = HikeiNoticeOrikaeshi.eSakeruOf(b.layout, nil, jump),
			aida = 8,
			gyoMax = 3,
			titleTakasa = titleTakasa,
			detailTakasa = detailTakasa,
		})
		expect(e.hairu).toBe(false)
		expect(table.find(e.kakaru, "Takasa") ~= nil).toBe(true)
		expect(e.akiTakasa).toBe(14)
		expect((e.iruTakasa :: number) > 14).toBe(true)
	end
)

-- 比較用の候補 F（拠点の固定札の下・画面の中央）と、候補 E の比較の広げ方（#144 の PM判断 2026-11-14 19:54）
type FOpt = {
	e: boolean?,
	f: boolean?,
	jump: Rect?,
	anzen: { HikeiNoticeOrikaeshi.Buhin }?,
	shikai: { HikeiNoticeOrikaeshi.Buhin }?,
}

local function fHaichiOf(b: Bamen, ken: { HikeiNoticeOrikaeshi.HaichiKen }, opt: FOpt): HikeiNoticeOrikaeshi.HaichiKekka
	local sakeru = HikeiNoticeOrikaeshi.eSakeruOf(b.layout, b.kaiwa, opt.jump)
	for _, each in opt.anzen or {} do
		table.insert(sakeru, each)
	end
	return HikeiNoticeOrikaeshi.haichiOf({
		x = b.x,
		y = b.y,
		haba = b.layout.hikeiNoticeWidth,
		scale = b.layout.hikeiNoticeScale,
		narabiAida = HudKankaku.Narabi,
		kaiwa = b.kaiwa,
		senkyo = HikeiNoticeOrikaeshi.senkyoOf(b.layout),
		gamenHaba = b.layout.width * b.layout.scale,
		gamenTakasa = b.layout.height * b.layout.scale,
		botan = b.botan,
		hoka = b.hoka,
		ueHoka = { HikeiNoticeOrikaeshi.stickOf(b.layout) },
		gap = HikeiNoticeOrikaeshi.gapOf(b.layout),
		aida = Config.KaiwaWaku.Aida,
		gyoMax = Config.TouchControls.HikeiNoticeShiboriGyoMax,
		titleTakasa = titleTakasa,
		detailTakasa = detailTakasa,
		ken = ken,
		eKoho = opt.e,
		eSakeru = sakeru,
		fKoho = opt.f,
		fShikai = opt.shikai,
	})
end

local function shippaiKen(): HikeiNoticeOrikaeshi.HaichiKen
	return hikeiKen(SHIPPAI, SHIPPAI_KUGIRI)
end

test("候補 E・F は既定で試さない", function()
	expect(Config.TouchControls.HikeiNoticeEKoho).toBe(false)
	expect(Config.TouchControls.HikeiNoticeFKoho).toBe(false)
	expect(Config.TouchControls.HikeiNoticeJumpHoshu).toBe(false)
end)

test(
	"480x410・持ち込み 2 枚・会話なし: 戦闘の視界の障害物が取れていて何も無ければ、保持になる失敗の知らせは候補 F（固定札の下・画面の中央）に全文が入る。固定札は動かない",
	function()
		local b = bamenOf(480, 410, nil, nil, 0, 2)
		local fuda: Rect? = nil
		for _, h in b.hoka do
			if h.name == "KoteiFuda" then
				fuda = h.rect
			end
		end
		local f = fuda :: Rect
		local off = fHaichiOf(b, { shippaiKen() }, {}).ken[1]
		expect(off.basho).toBe("Hoji")
		expect(off.riyu).toBe("KoteiFuda/KaiwaNashi")
		local h = fHaichiOf(b, { shippaiKen() }, { f = true, shikai = {} }).ken[1]
		expect(h.basho).toBe("F")
		expect(h.riyu).toBe("")
		-- 固定札の下端（137.1）から 8px 下を切り上げた 146。横は、画面の中央（153）にいちばん近い、移動スティックの範囲と 8px あく 200
		expect(h.y).toBe(146)
		expect(h.y >= f.y + f.height + 8).toBe(true)
		expect(h.x).toBe(200)
		-- 見積もりでは添える文が 2 行（元の幅 202・高さ 70。実 173x60）。末尾は省かない
		expect(h.haba).toBe(202)
		expect(h.detailGyo).toBe(2)
		expect(string.gsub(h.detailBun, "\n", "")).toBe(SHIPPAI[2])
		local o = h.okiba :: HikeiNoticeOrikaeshi.Okiba
		expect(o.namae).toBe("F")
		expect(o.guiHairu).toBe(true)
		expect(o.shikai).toBe("Nashi")
		-- 置いた範囲は、避ける GUI の部品の全部と 8px 以上あき、画面の中
		local s = b.layout.hikeiNoticeScale
		local hani: Rect = { x = h.x, y = h.y, width = h.haba * s, height = h.takasa * s }
		for _, each in HikeiNoticeOrikaeshi.eSakeruOf(b.layout, nil, nil) do
			expect(TouchLayout.overlaps(hani, each.rect, 8 - 1e-6)).toBe(false)
		end
		expect(hani.x + hani.width <= 480 - 8).toBe(true)
		expect(hani.y + hani.height <= 410 - 8).toBe(true)
		-- E も試す指定（EF）でも、E は縦が足りないので F へ進む
		expect(fHaichiOf(b, { shippaiKen() }, { e = true, f = true, shikai = {} }).ken[1].basho).toBe("F")
		-- 実描画で入らなかった（fNg）なら保持に戻る
		local ken = shippaiKen()
		ken.fNg = true
		local ng = fHaichiOf(b, { ken }, { e = true, f = true, shikai = {} }).ken[1]
		expect(ng.basho).toBe("Hoji")
		expect(ng.riyu).toBe("KoteiFuda/KaiwaNashi/E:Takasa/F:Jitsu")
	end
)

test(
	"候補 F は GUI の空きだけでは置かない: 戦闘の視界の障害物が取れていなければ置かず（ShikaiFumei）、自分のキャラクターや敵に重なれば置かない。GUI の結果と視界の結果は別々に残る",
	function()
		local b = bamenOf(480, 410, nil, nil, 0, 2)
		local fumei = fHaichiOf(b, { shippaiKen() }, { f = true }).ken[1]
		expect(fumei.basho).toBe("Hoji")
		expect(fumei.riyu).toBe("KoteiFuda/KaiwaNashi/F:ShikaiFumei")
		local fo = fumei.fOkiba :: HikeiNoticeOrikaeshi.Okiba
		expect(fo.guiHairu).toBe(true)
		expect(fo.shikai).toBe("Fumei")
		expect(fo.hairu).toBe(false)
		-- 画面の中央に立つ自分のキャラクター
		local jibun = { name = "Jibun", rect = { x = 215, y = 165, width = 50, height = 110 } }
		local kasanaru = fHaichiOf(b, { shippaiKen() }, { f = true, shikai = { jibun } }).ken[1]
		expect(kasanaru.basho).toBe("Hoji")
		expect(kasanaru.riyu).toBe("KoteiFuda/KaiwaNashi/F:Shikai:Jibun")
		local ko = kasanaru.fOkiba :: HikeiNoticeOrikaeshi.Okiba
		expect(ko.guiHairu).toBe(true)
		expect(ko.shikai).toBe("Jibun")
		-- 自分と敵の両方に重なれば、両方の名前が残る
		local teki = { name = "Teki", rect = { x = 300, y = 150, width = 30, height = 40 } }
		local futatsu = fHaichiOf(b, { shippaiKen() }, { f = true, shikai = { jibun, teki, teki } }).ken[1]
		expect(futatsu.riyu).toBe("KoteiFuda/KaiwaNashi/F:Shikai:Jibun,Shikai:Teki")
		-- 置く範囲（200,146 から 173x60）の外の障害物は重ならない
		local shita = { name = "Jibun", rect = { x = 215, y = 210, width = 50, height = 110 } }
		local hanareta = fHaichiOf(b, { shippaiKen() }, { f = true, shikai = { shita } }).ken[1]
		expect(hanareta.basho).toBe("F")
		expect((hanareta.okiba :: HikeiNoticeOrikaeshi.Okiba).shikai).toBe("Nashi")
	end
)

test(
	"ジャンプの保守的な範囲: 計算値と一辺 120 の大きいボタンと実物をぜんぶ囲む。590x465 の候補 E・480x410 の候補 F は、計算値の 70px では通るが、保守的な範囲では通らない",
	function()
		local b590 = bamenOf(590, 465, nil, nil, 4, 2)
		local size = Config.TouchControls.HikeiNoticeJumpHoshuSize
		expect(size).toBe(120)
		local hoshu = HikeiNoticeOrikaeshi.eJumpHoshuOf(b590.layout, size, nil)
		-- 計算値 495,375 70x70 と、大きいボタン 420,255 120x120 を囲む
		expect(hoshu.x).toBe(420)
		expect(hoshu.y).toBe(255)
		expect(hoshu.width).toBe(145)
		expect(hoshu.height).toBe(190)
		-- 実物が外へはみ出していれば、そこまで広げる
		local jitsu =
			HikeiNoticeOrikaeshi.eJumpHoshuOf(b590.layout, size, { x = 400, y = 300, width = 50, height = 50 })
		expect(jitsu.x).toBe(400)
		expect(jitsu.x + jitsu.width).toBe(565)
		expect(fHaichiOf(b590, { shippaiKen() }, { e = true }).ken[1].basho).toBe("E")
		local e = fHaichiOf(b590, { shippaiKen() }, { e = true, jump = hoshu }).ken[1]
		expect(e.basho).toBe("Hoji")
		expect(e.riyu).toBe("Haba/Takasa,Kaiwa/E:Jump")

		local b480 = bamenOf(480, 410, nil, nil, 0, 2)
		local hoshu480 = HikeiNoticeOrikaeshi.eJumpHoshuOf(b480.layout, size, nil)
		expect(hoshu480.x).toBe(310)
		expect(hoshu480.y).toBe(200)
		local f = fHaichiOf(b480, { shippaiKen() }, { e = true, f = true, shikai = {}, jump = hoshu480 }).ken[1]
		expect(f.basho).toBe("Hoji")
		expect(f.riyu).toBe("KoteiFuda/KaiwaNashi/E:Takasa/F:Jump,Stick")
		expect((f.fOkiba :: HikeiNoticeOrikaeshi.Okiba).guiHairu).toBe(false)
	end
)

test(
	"安全な範囲の外側は避ける部品（Anzen）になる。安全な範囲が画面をぜんぶ覆っていれば空。候補 E は、下の安全な範囲が狭まると入らなくなる",
	function()
		expect(#HikeiNoticeOrikaeshi.anzenSotoOf(590, 465, { x = 0, y = 0, width = 590, height = 465 })).toBe(0)
		local soto = HikeiNoticeOrikaeshi.anzenSotoOf(590, 465, { x = 44, y = 0, width = 502, height = 444 })
		expect(#soto).toBe(3)
		for _, each in soto do
			expect(each.name).toBe("Anzen")
		end
		-- 左 44・右 44・下 21
		expect(soto[1].rect.width).toBe(44)
		expect(soto[2].rect.x).toBe(546)
		expect(soto[3].rect.y).toBe(444)
		expect(soto[3].rect.height).toBe(21)
		local b = bamenOf(590, 465, nil, nil, 4, 2)
		-- 下 21px（ホームバー）なら候補 E（337 から実 48px。下端 385）は入る。下 80px なら入らない
		expect(fHaichiOf(b, { shippaiKen() }, { e = true, anzen = soto }).ken[1].basho).toBe("E")
		local semai = HikeiNoticeOrikaeshi.anzenSotoOf(590, 465, { x = 0, y = 0, width = 590, height = 385 })
		local h = fHaichiOf(b, { shippaiKen() }, { e = true, anzen = semai }).ken[1]
		expect(h.basho).toBe("Hoji")
		expect(h.riyu).toBe("Haba/Takasa,Kaiwa/E:Anzen")
	end
)

test(
	"重要な知らせ 2 件: 候補 E・F は合わせて 1 件まで（同じ枠を使う）。2 件目は保持のままで、理由に Sumi が残る",
	function()
		local b590 = bamenOf(590, 465, nil, nil, 4, 2)
		local r = fHaichiOf(b590, { shippaiKen(), shippaiKen() }, { e = true, f = true, shikai = {} })
		expect(r.ken[1].basho).toBe("E")
		expect(r.ken[2].basho).toBe("Hoji")
		expect(r.ken[2].riyu).toBe("Haba/Sumi/E:Sumi/F:Sumi")
		local b480 = bamenOf(480, 410, nil, nil, 0, 2)
		r = fHaichiOf(b480, { shippaiKen(), shippaiKen() }, { e = true, f = true, shikai = {} })
		expect(r.ken[1].basho).toBe("F")
		expect(r.ken[2].basho).toBe("Hoji")
		expect(r.ken[2].riyu).toBe("KoteiFuda/Sumi/E:Sumi/F:Sumi")
	end
)

test(
	"目標の指示・撃破の札の枠と同居: 590x465 の会話中は、枠が並びに残ったまま失敗の知らせが候補 E へ出る。480x410 の会話なしは、枠があると失敗の知らせは枠の下で折り返して出て（今までどおり）、候補 F は使わない",
	function()
		local waku: HikeiNoticeOrikaeshi.HaichiKen = { hikei = false, takasa = HikeiNoticeOrikaeshi.HEIGHT }
		local b590 = bamenOf(590, 465, nil, nil, 4, 2)
		local r = fHaichiOf(b590, { waku, shippaiKen() }, { e = true, f = true, shikai = {} })
		expect(r.ken[1].basho).toBe("Moto")
		expect(r.ken[2].basho).toBe("E")
		expect(r.ken[2].x).toBe(244)
		expect(r.ken[2].y).toBe(337)
		local b480 = bamenOf(480, 410, nil, nil, 0, 2)
		local off = fHaichiOf(b480, { waku, shippaiKen() }, {})
		local on = fHaichiOf(b480, { waku, shippaiKen() }, { e = true, f = true, shikai = {} })
		expect(off.ken[2].basho).toBe("Shiboru")
		expect(on.ken[2].basho).toBe("Shiboru")
		expect(on.ken[2].y).toBe(off.ken[2].y)
		expect(on.ken[2].haba).toBe(off.ken[2].haba)
	end
)

test(
	"表示の途中で会話が現れる: 590x465 は元の場所（会話なし）から候補 E（会話中）へ移る。480x410 は候補 F（会話なし）から、会話の下の絞り（今までどおりの置き場所）へ移り、会話の下へ寄った固定札の下には置かない",
	function()
		local nashi590 = fHaichiOf(
			bamenOf(590, 465, nil, nil, 0, 2),
			{ shippaiKen() },
			{ e = true, f = true, shikai = {} }
		)
		expect(nashi590.ken[1].basho).toBe("Moto")
		local ari590 = fHaichiOf(
			bamenOf(590, 465, nil, nil, 4, 2),
			{ shippaiKen() },
			{ e = true, f = true, shikai = {} }
		)
		expect(ari590.ken[1].basho).toBe("E")
		-- 590x465 は固定札が右上なので、候補 F だけでは置けない（中央の候補にならない）
		local f590 = fHaichiOf(bamenOf(590, 465, nil, nil, 4, 2), { shippaiKen() }, { f = true, shikai = {} }).ken[1]
		expect(f590.basho).toBe("Hoji")
		expect(f590.riyu).toBe("Haba/Takasa,Kaiwa/F:Hikei3,BattleStatus,Kaiwa")

		local nashi480 = fHaichiOf(
			bamenOf(480, 410, nil, nil, 0, 2),
			{ shippaiKen() },
			{ e = true, f = true, shikai = {} }
		)
		expect(nashi480.ken[1].basho).toBe("F")
		local b = bamenOf(480, 410, nil, nil, 4, 2)
		local off = fHaichiOf(b, { shippaiKen() }, {}).ken[1]
		local ari480 = fHaichiOf(b, { shippaiKen() }, { e = true, f = true, shikai = {} }).ken[1]
		expect(off.basho).toBe("Shiboru")
		expect(ari480.basho).toBe("Shiboru")
		expect(ari480.x).toBe(off.x)
		expect(ari480.y).toBe(off.y)
		-- その画面でもう 1 件が保持になっても、候補 F は操作ボタンと並びに掛かるので置かない
		local futatsu = fHaichiOf(b, { shippaiKen(), shippaiKen() }, { e = true, f = true, shikai = {} }).ken[2]
		expect(futatsu.basho).toBe("Hoji")
		expect(futatsu.riyu).toBe("Midashi/Takasa,Kaiwa/E:Takasa/F:Attack,ChargeKogeki,Guard,Stick,Narabi")
	end
)

test("候補 F は固定札の無い配置では置かない（FudaNashi）", function()
	local f = HikeiNoticeOrikaeshi.fOf({
		fuda = nil,
		gamenHaba = 480,
		gamenTakasa = 410,
		haba = 202,
		scale = 6 / 7,
		title = SHIPPAI[1],
		detail = SHIPPAI[2],
		detailKugiri = SHIPPAI_KUGIRI,
		sakeru = {},
		aida = 8,
		gyoMax = 3,
		titleTakasa = titleTakasa,
		detailTakasa = detailTakasa,
		shikai = {},
	})
	expect(f.hairu).toBe(false)
	expect(f.kakaru[1]).toBe("FudaNashi")
	expect(f.shikai).toBe("-")
end)

-- 残して出す目標の枠ともう 1 段が入るか（#159 の PM判断 2026-11-19）。並びの元の場所と会話の枠は、2026-11-19 の Studio の読み。
-- - 広いタブレット 1179×819: 並び (623,84)・知らせの幅 320・会話の枠 (320,84 627×116)・ガード (999,571 68×68。実物の GuiButton)
-- - 狭い 844×390: 並び (425,51)・幅 274（並びの単位 320 × 0.857）。スマホの判断 off はタブレットの詰めたボタンで、ガード
--   (673,209 68×68)・会話の枠 (293,54 406×79)。on はガード (670,225 57×57)・会話の枠 (412,54 286×76)。どちらも実物の
--   GuiButton と TouchLayout.compute（off は tablet、on は sumaho を渡す）で同じ値（2026-11-19 の Studio と lune）
local function danAkiOf(
	x: number,
	y: number,
	haba: number,
	scale: number,
	dan: number,
	kaiwa: Rect?,
	guard: Rect,
	kaiwaOsu: boolean?,
	kaiwaTashi: number?
): boolean
	return HikeiNoticeOrikaeshi.danAkiOf({
		x = x,
		y = y,
		haba = haba,
		scale = scale,
		narabiAida = HudKankaku.Narabi,
		dan = dan,
		kaiwa = kaiwa,
		aida = Config.KaiwaWaku.Aida,
		kaiwaOsu = kaiwaOsu,
		kaiwaTashi = kaiwaTashi,
		botan = { { name = "Guard", rect = guard } },
	})
end

test(
	"広いタブレットのタッチの配置は、会話の枠の下へ寄せても 2 段が操作ボタンに掛からない",
	function()
		local guard: Rect = { x = 999, y = 571, width = 68, height = 68 }
		local kaiwa: Rect = { x = 320, y = 84, width = 627, height = 116 }
		expect(danAkiOf(623, 84, 320, 1, 2, nil, guard)).toBe(true)
		expect(danAkiOf(623, 84, 320, 1, 2, kaiwa, guard)).toBe(true)
	end
)

test(
	"狭い 844×390 のタッチの配置は、会話の枠が無ければ 2 段が入り、会話の枠の下へ寄せると 2 段目がガードのボタンに掛かる（1 段なら掛からない）",
	function()
		-- スマホの判断 off（タブレットの詰めたボタン）
		local guard: Rect = { x = 673, y = 209, width = 68, height = 68 }
		local kaiwa: Rect = { x = 293, y = 54, width = 406, height = 79 }
		local scale = 274 / 320
		expect(danAkiOf(425, 51, 320, scale, 2, nil, guard)).toBe(true)
		expect(danAkiOf(425, 51, 320, scale, 2, kaiwa, guard)).toBe(false)
		expect(danAkiOf(425, 51, 320, scale, 1, kaiwa, guard)).toBe(true)
		-- 2026-11-18 の 844×390 のスマホの実測（会話の枠 (412,54 286×76)。寄せた 2 段目 y192〜240 がガードに 29×15px）
		local sumahoGuard: Rect = { x = 670, y = 225, width = 57, height = 57 }
		expect(danAkiOf(425, 51, 320, scale, 2, { x = 412, y = 54, width = 286, height = 76 }, sumahoGuard)).toBe(false)
	end
)

test(
	"2 段が入るかは、会話の枠と横に離れていれば寄せずに決め、0 段はいつも入る",
	function()
		local guard: Rect = { x = 670, y = 225, width = 57, height = 57 }
		local scale = 274 / 320
		-- 枠が並びの左に aida 以上離れている: 寄せない（並びは元の場所のまま 2 段が入る）
		local hanareta: Rect = { x = 100, y = 54, width = 425 - 100 - Config.KaiwaWaku.Aida, height = 79 }
		expect(danAkiOf(425, 51, 320, scale, 2, hanareta, guard)).toBe(true)
		-- 並びがもう枠の下にある: 寄せない
		expect(danAkiOf(425, 51, 320, scale, 2, { x = 293, y = 0, width = 406, height = 40 }, guard)).toBe(true)
		-- 並びが枠の上に aida 以上あけて収まる: 寄せない。実描画の直し（kaiwaOsu）が付いたら寄せる
		local shita: Rect = { x = 293, y = 51 + 104 + Config.KaiwaWaku.Aida + 2, width = 406, height = 30 }
		expect(danAkiOf(425, 51, 320, scale, 2, shita, { x = 670, y = 300, width = 57, height = 57 })).toBe(true)
		expect(danAkiOf(425, 51, 320, scale, 2, shita, { x = 670, y = 300, width = 57, height = 57 }, true)).toBe(false)
		expect(danAkiOf(425, 51, 320, scale, 0, nil, guard)).toBe(true)
		-- 足すピクセル（kaiwaTashi）の分だけ下がる
		local kaiwa: Rect = { x = 293, y = 54, width = 406, height = 79 }
		local hikui: Rect = { x = 670, y = 133 + Config.KaiwaWaku.Aida + 104, width = 57, height = 57 }
		expect(danAkiOf(425, 51, 320, scale, 2, kaiwa, hikui)).toBe(true)
		expect(danAkiOf(425, 51, 320, scale, 2, kaiwa, hikui, nil, 3)).toBe(false)
	end
)

test(
	"2 段が入るかは、同じ場面に枠を 2 つ並べた haichiOf の寄せる高さと、buhinOf の操作ボタンで数えた結果と同じ",
	function()
		local hairu, hairanai = 0, 0
		for _, c in
			{
				{ 844, 390, true, nil },
				{ 844, 390, nil, nil },
				-- 狭いタッチの画面でスマホの判断が off の実物（タブレットの詰めたボタン。844×300 から下は会話の枠が無くても入らない）
				{ 844, 390, nil, true },
				{ 844, 340, nil, true },
				{ 844, 300, nil, true },
				{ 700, 330, nil, true },
				{ 640, 300, nil, true },
				{ 740, 360, true, nil },
				{ 667, 375, true, nil },
				{ 1024, 768, nil, true },
				{ 1179, 761, nil, true },
			} :: { { any } }
		do
			for _, gyo in { 0, 1, 2, 3 } do
				local b = bamenOf(c[1], c[2], c[3], c[4], gyo, 3)
				local narabi = scaled(b.layout.hikeiNotice, b.layout.scale)
				local s = b.layout.hikeiNoticeScale
				local k = haichiOf(b, { { hikei = false }, { hikei = false } })
				local rect: Rect = {
					x = narabi.x,
					y = narabi.y + k.oshi,
					width = b.layout.hikeiNoticeWidth * s,
					height = (HikeiNoticeOrikaeshi.HEIGHT * 2 + HudKankaku.Narabi) * s,
				}
				local kakaru = false
				for _, each in b.botan do
					if TouchLayout.overlaps(rect, each.rect) then
						kakaru = true
					end
				end
				local aki = HikeiNoticeOrikaeshi.danAkiOf({
					x = narabi.x,
					y = narabi.y,
					haba = b.layout.hikeiNoticeWidth,
					scale = s,
					narabiAida = HudKankaku.Narabi,
					dan = 2,
					kaiwa = b.kaiwa,
					aida = Config.KaiwaWaku.Aida,
					botan = b.botan,
				})
				expect(aki).toBe(not kakaru)
				if aki then
					hairu += 1
				else
					hairanai += 1
				end
			end
		end
		-- 入る場面と入らない場面の両方を通っている
		expect(hairu > 0).toBe(true)
		expect(hairanai > 0).toBe(true)
	end
)

-- 残して出す目標の枠は並びの一番下に置く（HikeiNoticeController の NOKOSHI_ORDER。#159）。スマホの小さい画面で隠している間も、
-- 置き場所の計算は枠を 1 段と数える。下にある分には知らせの置き場所を変えないが、上にあると知らせを 2 段目とみなして絞るか
-- 保持にする（2026-11-19 の Studio。844×390 で会話の枠の下の伏兵の知らせの幅が 274 → 236px）
test(
	"残す枠が知らせの下なら、知らせの置き場所は 1 件だけのときと同じ。上にあると会話の枠の下で絞られるか保持になる",
	function()
		local fukuhei = hikeiKen({ "伏兵", "Player1が発動" })
		local shiboru, onaji = 0, 0
		for _, c in
			{
				{ 844, 390, true, nil },
				{ 844, 390, nil, true },
				{ 740, 360, true, nil },
				{ 667, 375, true, nil },
				{ 932, 430, true, nil },
				{ 1024, 768, nil, true },
			} :: { { any } }
		do
			for _, gyo in { 0, 1, 2 } do
				local b = bamenOf(c[1], c[2], c[3], c[4], gyo, 3)
				local hitori = haichiOf(b, { fukuhei })
				local shita = haichiOf(b, { fukuhei, { hikei = false } })
				local ue = haichiOf(b, { { hikei = false }, fukuhei })
				local moto, a, u = hitori.ken[1], shita.ken[1], ue.ken[2]
				-- 下にある残す枠は、知らせの置き場所を変えない
				expect(a.basho).toBe(moto.basho)
				expect(a.x).toBe(moto.x)
				expect(a.y).toBe(moto.y)
				expect(a.haba).toBe(moto.haba)
				expect(a.takasa).toBe(moto.takasa)
				expect(shita.oshi).toBe(hitori.oshi)
				if moto.basho == "Moto" then
					if u.basho == "Moto" then
						-- 上にあっても入る画面は、1 段ぶん下がるだけ
						expect(u.y > moto.y).toBe(true)
						onaji += 1
					else
						shiboru += 1
					end
				end
			end
		end
		-- 上にあると置き場所が変わる場面（直す前の Studio の再現）と、変わらない場面の両方を通っている
		expect(shiboru > 0).toBe(true)
		expect(onaji > 0).toBe(true)
		-- Studio で再現した場面: スマホ 844×390・会話の枠あり。1 件なら元の幅、上に 1 段あると絞る
		local b = bamenOf(844, 390, true, nil, 1, 3)
		expect(haichiOf(b, { fukuhei }).ken[1].basho).toBe("Moto")
		expect(haichiOf(b, { fukuhei, { hikei = false } }).ken[1].basho).toBe("Moto")
		expect(haichiOf(b, { { hikei = false }, fukuhei }).ken[2].basho).toBe("Shiboru")
	end
)

-- 2026-11-19 の Studio の読み（スマホの判断 off の狭いタッチの画面。仮の大きさごとの List の Attribute の NiDanAki）。会話の枠が
-- 無いとき、844×390・844×340・700×330 は入り、844×300・640×300 は 2 段目がガードのボタンに掛かって入らない
test(
	"狭いタッチの画面（タブレットの詰めたボタン）で会話の枠が無いとき、2 段が入るかは Studio の読みと同じ",
	function()
		for _, c in
			{
				{ 844, 390, true },
				{ 844, 340, true },
				{ 700, 330, true },
				{ 844, 300, false },
				{ 640, 300, false },
			} :: { { any } }
		do
			local b = bamenOf(c[1], c[2], nil, true, 0, 3)
			local narabi = scaled(b.layout.hikeiNotice, b.layout.scale)
			expect(HikeiNoticeOrikaeshi.danAkiOf({
				x = narabi.x,
				y = narabi.y,
				haba = b.layout.hikeiNoticeWidth,
				scale = b.layout.hikeiNoticeScale,
				narabiAida = HudKankaku.Narabi,
				dan = 2,
				aida = Config.KaiwaWaku.Aida,
				botan = b.botan,
			})).toBe(c[3])
		end
	end
)

-- PC の足元の帯の場所の知らせ（#182 の PM判断 2026-11-29「秘計の添える文は帯の 2 行目に出し、全文を出す」）。操作ボタンも
-- 会話の枠も無く（HikeiNoticeController はタッチの配置でなければ部品を渡さない）、幅は 320
local function pcHaichiOf(bun: { string }): HikeiNoticeOrikaeshi.Haichi
	return HikeiNoticeOrikaeshi.haichiOf({
		x = 800,
		y = 800,
		haba = 320,
		scale = 1,
		narabiAida = 8,
		kaiwa = nil,
		senkyo = nil,
		gamenHaba = 0,
		gamenTakasa = 0,
		botan = {},
		hoka = {},
		ueHoka = {},
		gap = 0,
		aida = 8,
		gyoMax = 3,
		titleTakasa = titleTakasa,
		detailTakasa = detailTakasa,
		ken = { hikeiKen(bun) },
	}).ken[1]
end

test(
	"PC の足元の帯の場所では、秘計の添える文は見出しの下の 2 行目に全文が出る。入らない長い文も省かずに折り返す",
	function()
		for _, bun in { MIJIKAI, NAGAI, SHIPPAI } do
			local k = pcHaichiOf(bun)
			expect(k.basho).toBe("Moto")
			expect(k.haba).toBe(320)
			expect(k.takasa).toBe(HikeiNoticeOrikaeshi.HEIGHT)
			expect(k.titleGyo).toBe(1)
			expect(k.detailGyo).toBe(1)
			expect(k.detailBun).toBe(bun[2])
		end
		-- 長い名前で 1 行に入らない文は、同じ幅のまま折り返して全文を出す（保持にも末尾の省略にもしない）
		local nagai = {
			"兵糧庫",
			"とてもとてもとてもとてもながいなまえのプレイヤーの効果が打ち消された",
		}
		local k = pcHaichiOf(nagai)
		expect(k.basho).toBe("Shiboru")
		expect(k.haba).toBe(320)
		expect(k.detailGyo).toBe(2)
		expect((string.gsub(k.detailBun, "\n", ""))).toBe(nagai[2])
	end
)
