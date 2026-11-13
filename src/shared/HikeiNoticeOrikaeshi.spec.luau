--!strict
local Config = require("./Config")
local HikeiNoticeOrikaeshi = require("./HikeiNoticeOrikaeshi")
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
		expect(kazu.kumi).toBe(399400)
		expect(kazu.kakaru).toBe(32882)
		expect(kazu.shiboru).toBe(32744)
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
		-- 丸めた操作ボタンとの間は、Gap より 1px 未満しか狭まらない
		expect(aidaSaisho > -1).toBe(true)
		-- 絞る前から掛かっている部品が残る組（拠点の固定札と、詳細の2段の置き場所）
		expect(kazu.moto).toBe(8856)
		expect(motoNamae.KoteiFuda).toBe(5491)
		expect(motoNamae.ButaiShosai).toBe(3486)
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
