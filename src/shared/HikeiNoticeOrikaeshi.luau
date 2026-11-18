--!strict
-- 秘計の知らせ（HikeiNoticeController の並びの、秘計の発動・打ち消し・期限切れ・失敗の知らせ）を、幅を絞って折り返すかを決める
-- （#144 の PM判断 2026-11-13 19:56 の 1）
--
-- - 画面の上部の会話の枠を出している間、知らせは枠の下へ寄る（KaiwaWaku.oshiOf。#125 の PM判断 2026-11-10 18:03）。寄せた先が
--   タッチの操作ボタン（通常攻撃・チャージ攻撃・ガード・奥義・ジャンプ）に掛かる知らせだけ、右端を操作ボタンの左の
--   Config.luau の TouchControls 節の Gap（画面の倍率を掛けた実際のピクセル）手前までに絞り、見出しと添える文を、文字の大きさと
--   全文を保って折り返す。左端と上端は動かさない（並びの枠は動かさず、中の知らせだけを並びの左端にそろえて狭める）
-- - 掛からない知らせは、幅・高さ・文字を変えない（shiboru が false。今の幅と HEIGHT をそのまま返す）
-- - 折り返して高さが増えると、下の操作ボタンに近づく。増えた高さの範囲に掛かる操作ボタンも右端の上限に入れて決め直し、
--   それでも入らない（見出しの1字の幅が残らない）知らせは絞らない（hairu が false。今のまま出す。省略・追加の縮小はしない）
-- - 絞った知らせが、今は掛かっていないほかの HUD（会話の枠・戦況・撃破数・秘計の枚・体力の枠・ミニマップ・詳細の2段・
--   拠点の固定札）に新しく掛かるなら絞らない。絞る前から掛かっている部品（会話の枠の下へ同じ高さに寄る拠点の固定札など）は
--   moto に名前を返す（この決まりでは解けない重なり）
-- - 文の高さは呼ぶ側が測る（クライアントは TextService、テストは文字数からの見積もり）
--
-- 幅の基準（#144 の PM判断 2026-11-14 の a）
-- - 実際のピクセルの決まった下限は置かない。見出し（秘計の名前）が 1 行で入る幅を残せるときだけ絞る。見出しが 2 行になる幅しか
--   残らなければ絞らない（riyu は Midashi。1字の幅も残らなければ Haba）。文字の縮小・省略はしない
-- - 添える文は、文の区切り（HikeiNotice.detailKugiriOf。発動者の名前と助詞の後、文節の間）で折り返す。区切り1つが 1 行に
--   入らないときだけ、その区切りの中を字で折り返す。折り返した文（改行入り）を detailBun に返す
--
-- 次の置き場所「体力の枠の上・左端」（TairyokuUe。同じ PM判断の b。tairyokuUeOf）
-- - 絞っても入らない知らせ（kakaru で hairu でない）の次の候補。左端を体力の枠にそろえ、下端を体力の枠の Gap 上に置く。幅は
--   今の幅のまま（入らない文は同じ決まりで折り返し、実際の行数の高さで確かめる）
-- - 操作ボタンとは Gap あけ、ほかの HUD（体力の枠・会話の枠・拠点の固定札・ミニマップ・詳細の2段・秘計の枚・戦況・撃破数）と
--   移動スティックを出す範囲（TouchLayout.thumbstickOf。名前は Stick）に掛からず、画面の中に全文が入るときだけ hairu。
--   掛かる部品の名前を kakaru に返す（空かない組は未配置。1行化・文の削除・スティックの移動で合わせない）
-- - 体力の枠は移動スティックを出す範囲の中にあるので、その上も必ず範囲の中になる（spec の総当たりで、Stick を避けて入る組は 0）。
--   Stick を数えないときの結果は、比べるために spec に残す。入力を受けない表示でも、スティックや指で文字が隠れるので採らない
--   （#144 の PM判断 2026-11-14 09:00。確認用の経路だけ残す）
--
-- 次の置き場所「上部の戦況の帯の下・会話の枠の上」（SenkyoShita。#144 の PM判断 2026-11-14 09:00。senkyoShitaOf）
-- - 絞っても入らない知らせ 1 件を、元の文字の大きさ・今の幅・区切りで折り返した実際の行数のまま、戦況の帯の下端と会話の枠の
--   上端の間に置けるかを確かめる。上下は Config.luau の KaiwaWaku 節の Aida（会話の枠とほかの部品の間。実際のピクセル）ずつ
--   あける。横は、その間の高さに掛かる部品（操作ボタンは Gap あける。ほかの HUD・移動スティックを出す範囲）を除いた空きのうち、
--   今の並びの左端にいちばん近い位置。上端は画面（安全な範囲。トップバーとノッチの下）の上端より上へ出さない
-- - 見出しが 1 行で入り、縦も横も空きに入り、置いた範囲がどの部品にも掛からず画面の中にあるときだけ hairu。入らなければ、
--   足りない向き（Takasa・Haba）と掛かる部品の名前を kakaru に、空きと要る大きさ（実際のピクセル）を aki〜・iru〜 に返す
--   （未配置のまま残す。部品を隠す・ずらす、文字を縮める、文を省く、幅を絞る、で合わせない）
-- - 実際の描画は見積もりと 1 行ずれることがあるので、添える文が 1 行多いときに要る高さと、それでも入るか（ooi〜）も返す
-- - 会話の枠が戦況の帯のすぐ下（Aida 下）に出る画面は、間が Aida ほどしか無く、知らせ 1 件の高さ（1 行ずつで実 48px + 上下の
--   Aida）は入らない。会話の枠が左上の秘計の枚の下へ回る画面（KaiwaWaku.kihonOf の shita。持ち込み 2〜3 枚の幅 560〜770 など）は、
--   間が空いて置ける（590x465 で実 67px）。HikeiNoticeController の並びの枠は 4 件ぶんの高さで会話の枠に掛かるので、この画面の知らせは
--   枠の下の操作ボタンの高さまで寄っている（spec の総当たり。1 件ぶんの範囲で寄せる模型の入らない 138 組は 138 組とも Takasa、
--   実物の並びの範囲で寄せると入らない 2596 組のうち 909 組が置ける）
-- - 会話の枠を出していない・戦況の帯の範囲が無いときは置かない（KaiwaNashi・SenkyoNashi。知らせは元の位置に出る）
--
-- 並びの置き場所（haichiOf。#144 の PM判断 2026-11-14 11:00）
-- - 上の 3 つ（絞る・上の置き場所）を、並びの知らせごとに「元の場所 → 上（元の幅）→ 絞り → 保持」の順で選ぶ。並びを会話の枠の
--   下へ寄せるかは、4 件ぶんの空の枠でなく、出している件数と高さ（narabiTakasaOf）で決める。上に書いた「未配置（今のまま出す）」は
--   無くなり、どこにも置けない知らせは出さずに保持する（HikeiNoticeHoji）。絞りは添える文の行数の上限（Config.luau の
--   TouchControls 節の HikeiNoticeShiboriGyoMax）までで、orikaeshiOf・senkyoShitaOf そのものの決まりは変えていない
local Config = require("./Config")
local KaiwaWaku = require("./KaiwaWaku")
local TouchLayout = require("./TouchLayout")

export type Rect = TouchLayout.Rect

-- 名前の付いた部品の範囲（実際のピクセル）
export type Buhin = {
	name: string,
	rect: Rect,
}

-- 文 text を幅 haba（並びの単位。math.huge なら折り返さない）で折り返したときの高さ（並びの単位）
export type Hakaru = (text: string, haba: number) -> number

export type Input = {
	-- 知らせの左上（実際のピクセル。会話の枠の下へ寄せた後）
	x: number,
	y: number,
	-- 知らせ1件の今の幅（並びの単位。縮める前）と、並びを縮める倍率
	haba: number,
	scale: number,
	title: string,
	detail: string,
	-- 添える文の区切り（つなぐと detail になる。HikeiNotice.detailKugiriOf。省くと字で折り返す）
	detailKugiri: { string }?,
	-- 操作ボタンと、ほかの HUD（実際のピクセル。HikeiNoticeOrikaeshi.buhinOf）
	botan: { Buhin },
	hoka: { Buhin },
	-- 操作ボタンとの間（実際のピクセル）
	gap: number,
	titleTakasa: Hakaru,
	detailTakasa: Hakaru,
	-- 操作ボタンに掛からなくても折り返す（元の幅の 1 行に全文が入らない知らせ。幅は絞らず、同じ決まりで折り返して確かめる）
	oru: boolean?,
	-- 実描画で添える文が見積もりより多かった行数（その分だけ高くして確かめる）
	detailTashi: number?,
}

export type Kekka = {
	-- 今の幅と高さのままだと操作ボタンに掛かるか
	kakaru: boolean,
	-- 折り返して入るか（掛からなければ true）と、入らない理由（幅が残らない Haba、見出しが 1 行で入らない Midashi、
	-- 新しく掛かるほかの HUD の名前）
	hairu: boolean,
	riyu: string?,
	-- 幅を絞って折り返すか（kakaru で hairu のときだけ）
	shiboru: boolean,
	-- 知らせ1件の幅と高さ（並びの単位。絞らなければ今の幅と HEIGHT）
	haba: number,
	takasa: number,
	-- 見出しと添える文の枠の高さ（並びの単位）と行数
	titleTakasa: number,
	detailTakasa: number,
	titleGyo: number,
	detailGyo: number,
	-- 出す添える文（絞ったときは区切りで折り返した改行入り。絞らなければ detail のまま）
	detailBun: string,
	-- 絞った後の、いちばん近い操作ボタンとその間（実際のピクセル。絞らなければ nil）
	nokori: number?,
	nokoriBuhin: string?,
	-- 絞る前から掛かっていて、絞っても掛かるほかの HUD の名前
	moto: { string },
}

local HikeiNoticeOrikaeshi = {}

-- HikeiNoticeController の知らせ1件の高さ（HEIGHT）、見出しと添える文の枠の高さ、見出しの上と添える文の下の余白、
-- 文字の左右の余白の合計（左端の帯 STRIPE 6 + 20）、見出しの文字の大きさ（Ui.TextSize.Large。幅がこれより狭ければ入らない）
HikeiNoticeOrikaeshi.HEIGHT = 56
HikeiNoticeOrikaeshi.TITLE_TAKASA = 26
HikeiNoticeOrikaeshi.DETAIL_TAKASA = 20
HikeiNoticeOrikaeshi.UE = 4
HikeiNoticeOrikaeshi.SHITA = 6
HikeiNoticeOrikaeshi.YOKO = 26
HikeiNoticeOrikaeshi.TITLE_MOJI = 24

local function scaled(r: Rect, s: number): Rect
	return { x = r.x * s, y = r.y * s, width = r.width * s, height = r.height * s }
end

-- 描画後の座標（整数のピクセル）で比べるための範囲（#144 の PM判断 2026-11-14 の 6。丸め前の 7.57px を 8px と数えない）
-- - soto が true（既定。MARUME_SOTO）: 左上は切り下げ、右下は切り上げて、外向きに丸める（描画が端をどちらへ丸めても、この
--   範囲の外へは出ない。上端 91.57 の会話の枠が 91 に描かれても足りる側）。会話の枠のすぐ上に 7.57px で残っていた知らせも
--   枠の下へ寄る（2026-11-14 の実描画で、寄せた先の間が実 7.857px だったので外向きに倒した。クライアントは実物どうしを比べる）
-- - soto が false: 端をいちばん近い整数へ丸める（四捨五入。比べるために spec に組の数を残す）
HikeiNoticeOrikaeshi.MARUME_SOTO = true

function HikeiNoticeOrikaeshi.marumeOf(r: Rect, soto: boolean?): Rect
	local sotoMuki = if soto == nil then HikeiNoticeOrikaeshi.MARUME_SOTO else soto
	local x, y, migi, shita
	if sotoMuki then
		x, y = math.floor(r.x + 1e-6), math.floor(r.y + 1e-6)
		migi, shita = math.ceil(r.x + r.width - 1e-6), math.ceil(r.y + r.height - 1e-6)
	else
		x, y = math.round(r.x), math.round(r.y)
		migi, shita = math.round(r.x + r.width), math.round(r.y + r.height)
	end
	return { x = x, y = y, width = migi - x, height = shita - y }
end

-- 2つの範囲の間（重なっていれば負）。描画後の座標で比べる（marumeOf）
function HikeiNoticeOrikaeshi.marumeAidaOf(a: Rect, b: Rect, soto: boolean?): number
	local ra, rb = HikeiNoticeOrikaeshi.marumeOf(a, soto), HikeiNoticeOrikaeshi.marumeOf(b, soto)
	local dx = math.max(rb.x - (ra.x + ra.width), ra.x - (rb.x + rb.width))
	local dy = math.max(rb.y - (ra.y + ra.height), ra.y - (rb.y + rb.height))
	return math.max(dx, dy)
end

-- 2つの範囲の間（重なっていれば負）。TouchLayout.overlaps が掛かると答えない一番大きい間
local function aidaOf(a: Rect, b: Rect): number
	local dx = math.max(b.x - (a.x + a.width), a.x - (b.x + b.width))
	local dy = math.max(b.y - (a.y + a.height), a.y - (b.y + b.height))
	return math.max(dx, dy)
end

-- タッチの配置（TouchLayout.compute の結果）の操作ボタンと、ほかの HUD（実際のピクセル）。kaiwa は出している会話の枠
-- （実際のピクセル。出していなければ省く）。ジャンプは右下の角まで（Sumiobi.touchObstaclesOf と同じ）。拠点の固定札は、
-- 会話の枠の下へ寄せた位置（LabelSentakuController と同じ KaiwaWaku.oshiOf）。fudaNashi なら、固定札を入れない（固定札を
-- 出していない間は空きを予約しない。HikeiNoticeFuda.sakeruOf。省くと今までどおり入れる）
function HikeiNoticeOrikaeshi.buhinOf(
	layout: TouchLayout.Layout,
	kaiwa: Rect?,
	fudaNashi: boolean?
): ({ Buhin }, { Buhin })
	local s = layout.scale
	local jump = layout.jump
	local botan: { Buhin } = {
		{ name = "Attack", rect = scaled(layout.attack, s) },
		{ name = "ChargeKogeki", rect = scaled(layout.chargeKogeki, s) },
		{ name = "Guard", rect = scaled(layout.guard, s) },
		{ name = "Ougi", rect = scaled(layout.ougi, s) },
		{
			name = "Jump",
			rect = scaled(
				{ x = jump.x, y = jump.y, width = layout.width - jump.x, height = layout.height - jump.y },
				s
			),
		},
	}
	local hoka: { Buhin } = {}
	for i, card in layout.hikei do
		table.insert(hoka, { name = `Hikei{i}`, rect = scaled(card, s) })
	end
	local screens = TouchLayout.screensOf(layout.width, layout.height, nil, s)
	for _, name in { "BattleStatus", "Gekihasu", "Status", "Minimap" } do
		table.insert(hoka, { name = name, rect = scaled(screens[name], s) })
	end
	if layout.butaiShosai then
		table.insert(hoka, { name = "ButaiShosai", rect = scaled(layout.butaiShosai, s) })
	end
	if layout.koteiFuda and not fudaNashi then
		local fuda = scaled(layout.koteiFuda, s)
		fuda.y += KaiwaWaku.oshiOf(kaiwa, fuda)
		table.insert(hoka, { name = "KoteiFuda", rect = fuda })
	end
	if kaiwa then
		table.insert(hoka, { name = "Kaiwa", rect = kaiwa })
	end
	return botan, hoka
end

-- 操作ボタンとの間（実際のピクセル）。Config.luau の TouchControls 節の Gap に画面の倍率を掛ける
function HikeiNoticeOrikaeshi.gapOf(layout: TouchLayout.Layout, params: Config.TouchControlsSection?): number
	return (params or Config.TouchControls).Gap * layout.scale
end

-- 枠の高さ（1行なら moto のまま、折り返した分だけ足す）と行数
local function wakuOf(hakaru: Hakaru, text: string, haba: number, moto: number): (number, number)
	if text == "" then
		return moto, 0
	end
	local ichi = hakaru(text, math.huge)
	local ori = hakaru(text, haba)
	if ichi <= 0 or ori <= ichi + 1e-6 then
		return moto, 1
	end
	return moto + math.ceil(ori - ichi - 1e-6), math.max(math.round(ori / ichi), 2)
end

-- 添える文を区切りで折り返したときの、枠の高さ・行数・出す文（改行入り）。1 行に入れば text のまま。区切りを順に同じ行へ足し、
-- 入らなくなったら次の行へ送る。区切り1つが 1 行に入らなければ、その行だけ字で折り返す（高さは測った値）
local function kugiruOf(
	hakaru: Hakaru,
	text: string,
	kugiri: { string }?,
	haba: number,
	moto: number
): (number, number, string)
	if text == "" then
		return moto, 0, text
	end
	local ichi = hakaru(text, math.huge)
	if ichi <= 0 or hakaru(text, haba) <= ichi + 1e-6 then
		return moto, 1, text
	end
	local bubun: { string } = if kugiri and table.concat(kugiri) == text then kugiri else { text }
	local gyo: { string } = {}
	local ima = ""
	for _, each in bubun do
		if each == "" then
			continue
		end
		if ima == "" then
			ima = each
		elseif hakaru(ima .. each, haba) <= ichi + 1e-6 then
			ima ..= each
		else
			table.insert(gyo, ima)
			ima = each
		end
	end
	table.insert(gyo, ima)
	local takasa, kazu = 0, 0
	for _, each in gyo do
		local h = hakaru(each, haba)
		takasa += h
		kazu += math.max(math.round(h / ichi), 1)
	end
	return moto + math.ceil(takasa - ichi - 1e-6), math.max(kazu, 2), table.concat(gyo, "\n")
end

local function sonomama(input: Input, kakaru: boolean, riyu: string?): Kekka
	return {
		kakaru = kakaru,
		hairu = not kakaru and riyu == nil,
		riyu = riyu,
		shiboru = false,
		haba = input.haba,
		takasa = HikeiNoticeOrikaeshi.HEIGHT,
		titleTakasa = HikeiNoticeOrikaeshi.TITLE_TAKASA,
		detailTakasa = HikeiNoticeOrikaeshi.DETAIL_TAKASA,
		titleGyo = 1,
		detailGyo = if input.detail == "" then 0 else 1,
		detailBun = input.detail,
		nokori = nil,
		nokoriBuhin = nil,
		moto = {},
	}
end

-- 知らせ1件を、幅を絞って折り返すか
function HikeiNoticeOrikaeshi.orikaeshiOf(input: Input): Kekka
	local s = input.scale
	local height = HikeiNoticeOrikaeshi.HEIGHT
	local ima: Rect = { x = input.x, y = input.y, width = input.haba * s, height = height * s }
	local kakaru = false
	for _, b in input.botan do
		if TouchLayout.overlaps(ima, b.rect) then
			kakaru = true
			break
		end
	end
	if not kakaru and not input.oru then
		return sonomama(input, false, nil)
	end

	-- 高さが増えると、その範囲に掛かる操作ボタンが増えて幅が狭まり、さらに高さが増える。増えなくなるまで決め直す
	local gap = input.gap
	local takasa = height
	local haba = input.haba
	local titleWaku, titleGyo = HikeiNoticeOrikaeshi.TITLE_TAKASA, 1
	local detailWaku, detailGyo, detailBun = HikeiNoticeOrikaeshi.DETAIL_TAKASA, 1, input.detail
	local kimatta = false
	-- 掛かる操作ボタンが 1 つも無い折り返し（oru）は、高さが増えた後にもう 1 回確かめる
	for _ = 1, #input.botan + (if kakaru then 1 else 2) do
		local migi = input.x + input.haba * s
		local shita = input.y + takasa * s
		for _, b in input.botan do
			local r = b.rect
			if r.y < shita + gap and input.y < r.y + r.height + gap and input.x < r.x + r.width + gap then
				migi = math.min(migi, r.x - gap)
			end
		end
		-- UDim の Offset は整数なので、幅は切り下げ、高さは切り上げる
		haba = math.floor((migi - input.x) / s + 1e-6)
		local moji = haba - HikeiNoticeOrikaeshi.YOKO
		if moji < HikeiNoticeOrikaeshi.TITLE_MOJI then
			return sonomama(input, kakaru, "Haba")
		end
		titleWaku, titleGyo = wakuOf(input.titleTakasa, input.title, moji, HikeiNoticeOrikaeshi.TITLE_TAKASA)
		-- 見出し（秘計の名前）が 2 行になる幅には絞らない
		if titleGyo > 1 then
			return sonomama(input, kakaru, "Midashi")
		end
		detailWaku, detailGyo, detailBun =
			kugiruOf(input.detailTakasa, input.detail, input.detailKugiri, moji, HikeiNoticeOrikaeshi.DETAIL_TAKASA)
		local tashi = input.detailTashi or 0
		if tashi > 0 and input.detail ~= "" then
			detailWaku += tashi * math.ceil(input.detailTakasa(input.detail, math.huge) - 1e-6)
			detailGyo += tashi
		end
		local tsugi = HikeiNoticeOrikaeshi.UE + titleWaku + detailWaku + HikeiNoticeOrikaeshi.SHITA
		if tsugi <= takasa then
			kimatta = true
			break
		end
		takasa = tsugi
	end
	if not kimatta then
		return sonomama(input, kakaru, "Haba")
	end

	local ato: Rect = { x = input.x, y = input.y, width = haba * s, height = takasa * s }
	local moto: { string } = {}
	for _, h in input.hoka do
		if TouchLayout.overlaps(ato, h.rect) then
			if not TouchLayout.overlaps(ima, h.rect) then
				return sonomama(input, kakaru, h.name)
			end
			table.insert(moto, h.name)
		end
	end
	local nokori, nokoriBuhin = math.huge, nil :: string?
	for _, b in input.botan do
		local aida = aidaOf(ato, b.rect)
		if aida < nokori then
			nokori, nokoriBuhin = aida, b.name
		end
	end
	return {
		kakaru = kakaru,
		hairu = true,
		riyu = nil,
		shiboru = true,
		haba = haba,
		takasa = takasa,
		titleTakasa = titleWaku,
		detailTakasa = detailWaku,
		titleGyo = titleGyo,
		detailGyo = detailGyo,
		detailBun = detailBun,
		nokori = if nokoriBuhin then nokori else nil,
		nokoriBuhin = nokoriBuhin,
		moto = moto,
	}
end

-- 見出しが 1 行で入る、知らせ1件のいちばん狭い幅（並びの単位）。幅の候補を同じ基準で比べるために使う。ue までに無ければ nil
function HikeiNoticeOrikaeshi.midashiHabaOf(title: string, titleTakasa: Hakaru, ue: number): number?
	local ichi = titleTakasa(title, math.huge)
	for haba = HikeiNoticeOrikaeshi.YOKO + HikeiNoticeOrikaeshi.TITLE_MOJI, ue do
		if titleTakasa(title, haba - HikeiNoticeOrikaeshi.YOKO) <= ichi + 1e-6 then
			return haba
		end
	end
	return nil
end

-- 知らせ1件を幅 haba（並びの単位）で出したときの、見出しと添える文の行数・高さ・出す文（幅の候補を同じ基準で比べる）
export type Gyo = {
	titleGyo: number,
	detailGyo: number,
	titleTakasa: number,
	detailTakasa: number,
	takasa: number,
	detailBun: string,
}

function HikeiNoticeOrikaeshi.gyoOf(
	haba: number,
	title: string,
	detail: string,
	detailKugiri: { string }?,
	titleTakasa: Hakaru,
	detailTakasa: Hakaru
): Gyo
	local moji = haba - HikeiNoticeOrikaeshi.YOKO
	local titleWaku, titleGyo = wakuOf(titleTakasa, title, moji, HikeiNoticeOrikaeshi.TITLE_TAKASA)
	local detailWaku, detailGyo, detailBun =
		kugiruOf(detailTakasa, detail, detailKugiri, moji, HikeiNoticeOrikaeshi.DETAIL_TAKASA)
	return {
		titleGyo = titleGyo,
		detailGyo = detailGyo,
		titleTakasa = titleWaku,
		detailTakasa = detailWaku,
		takasa = HikeiNoticeOrikaeshi.UE + titleWaku + detailWaku + HikeiNoticeOrikaeshi.SHITA,
		detailBun = detailBun,
	}
end

-- 移動スティックを出す範囲（実際のピクセル。TouchLayout.thumbstickOf）。tairyokuUeOf の hoka に足して使う
function HikeiNoticeOrikaeshi.stickOf(layout: TouchLayout.Layout): Buhin
	return { name = "Stick", rect = scaled(TouchLayout.thumbstickOf(layout.width, layout.height), layout.scale) }
end

-- 体力の枠の範囲（実際のピクセル）
function HikeiNoticeOrikaeshi.statusOf(layout: TouchLayout.Layout): Rect
	return scaled(TouchLayout.screensOf(layout.width, layout.height, nil, layout.scale).Status, layout.scale)
end

export type OkibaInput = {
	-- 体力の枠と画面の大きさ（実際のピクセル）
	status: Rect,
	gamenHaba: number,
	gamenTakasa: number,
	-- 知らせ1件の今の幅（並びの単位）と、並びを縮める倍率
	haba: number,
	scale: number,
	title: string,
	detail: string,
	detailKugiri: { string }?,
	-- 操作ボタン（Gap あける）と、ほかの HUD・移動スティックを出す範囲（掛からない）。実際のピクセル
	botan: { Buhin },
	hoka: { Buhin },
	gap: number,
	titleTakasa: Hakaru,
	detailTakasa: Hakaru,
}

export type Okiba = {
	-- 置き場所の名前
	namae: string,
	-- どの部品にも掛からず、画面の中に全文が入るか
	hairu: boolean,
	-- 掛かる部品の名前（見出しが 1 行で入らなければ Midashi、画面の外に出れば Gamen）
	kakaru: { string },
	-- 知らせの左上（実際のピクセル。整数）と、幅と高さ（並びの単位）
	x: number,
	y: number,
	haba: number,
	takasa: number,
	titleTakasa: number,
	detailTakasa: number,
	titleGyo: number,
	detailGyo: number,
	detailBun: string,
	-- 「戦況の帯の下・会話の枠の上」だけ: 戦況の帯の下端から会話の枠の上端までの間（実際のピクセル。上下の Aida を引く前。
	-- 無ければ 0）、空きの幅と高さ（上下の Aida を引いた後）、要る幅と高さ（実際のピクセル。空きが無ければ 0）
	obiTakasa: number?,
	akiHaba: number?,
	akiTakasa: number?,
	iruHaba: number?,
	iruTakasa: number?,
	-- 同じく、添える文が 1 行多いときに要る高さ（実際のピクセル）と、それでも入るか
	ooiTakasa: number?,
	ooiHairu: boolean?,
	-- 候補 F だけ: GUI の部品（操作ボタン・ほかの HUD・会話の枠・ほかの知らせ）だけを見れば置けるか（戦闘の視界は入れない）と、
	-- 置く範囲に重なる戦闘の視界の障害物（重ならなければ "Nashi"、名前を , でつなぐ、障害物が取れていなければ "Fumei"。
	-- GUI で置けないときは見ていないので "-"）
	guiHairu: boolean?,
	shikai: string?,
}

HikeiNoticeOrikaeshi.TAIRYOKU_UE = "TairyokuUe"
HikeiNoticeOrikaeshi.SENKYO_SHITA = "SenkyoShita"

-- 次の置き場所「体力の枠の上・左端」に知らせ1件を置けるか
function HikeiNoticeOrikaeshi.tairyokuUeOf(input: OkibaInput): Okiba
	local s = input.scale
	local gyo = HikeiNoticeOrikaeshi.gyoOf(
		input.haba,
		input.title,
		input.detail,
		input.detailKugiri,
		input.titleTakasa,
		input.detailTakasa
	)
	-- UDim の Offset は整数なので、左上は切り下げる（体力の枠との間は Gap より狭まらない）
	local x = math.floor(input.status.x + 1e-6)
	local y = math.floor(input.status.y - input.gap - gyo.takasa * s + 1e-6)
	local hani: Rect = { x = x, y = y, width = input.haba * s, height = gyo.takasa * s }
	local kakaru: { string } = {}
	if gyo.titleGyo > 1 then
		table.insert(kakaru, "Midashi")
	end
	if x < 0 or y < 0 or x + hani.width > input.gamenHaba + 1e-6 or y + hani.height > input.gamenTakasa + 1e-6 then
		table.insert(kakaru, "Gamen")
	end
	for _, b in input.botan do
		if TouchLayout.overlaps(hani, b.rect, input.gap - 1e-6) then
			table.insert(kakaru, b.name)
		end
	end
	for _, h in input.hoka do
		if TouchLayout.overlaps(hani, h.rect) then
			table.insert(kakaru, h.name)
		end
	end
	return {
		namae = HikeiNoticeOrikaeshi.TAIRYOKU_UE,
		hairu = #kakaru == 0,
		kakaru = kakaru,
		x = x,
		y = y,
		haba = input.haba,
		takasa = gyo.takasa,
		titleTakasa = gyo.titleTakasa,
		detailTakasa = gyo.detailTakasa,
		titleGyo = gyo.titleGyo,
		detailGyo = gyo.detailGyo,
		detailBun = gyo.detailBun,
	}
end

-- 上部の戦況の帯（兵数・士気・時間）の範囲（実際のピクセル。会話の枠を置く材料と同じ TouchLayout.screensOf の BattleStatus）
function HikeiNoticeOrikaeshi.senkyoOf(layout: TouchLayout.Layout): Rect
	return scaled(TouchLayout.screensOf(layout.width, layout.height, nil, layout.scale).BattleStatus, layout.scale)
end

export type SenkyoShitaInput = {
	-- 上部の戦況の帯と、出している会話の枠（実際のピクセル。無ければ nil で、置かない）
	senkyo: Rect?,
	kaiwa: Rect?,
	-- 画面の大きさ（安全な範囲。実際のピクセル）
	gamenHaba: number,
	gamenTakasa: number,
	-- 今の並びの左端（実際のピクセル。横の空きの中で、ここにいちばん近い位置に置く）
	x: number,
	-- 知らせ1件の今の幅（並びの単位）と、並びを縮める倍率
	haba: number,
	scale: number,
	title: string,
	detail: string,
	detailKugiri: { string }?,
	-- 操作ボタン（Gap あける）と、ほかの HUD・移動スティックを出す範囲（掛からない）。実際のピクセル
	botan: { Buhin },
	hoka: { Buhin },
	gap: number,
	-- 戦況の帯・会話の枠との間（実際のピクセル。Config.luau の KaiwaWaku 節の Aida）
	aida: number,
	titleTakasa: Hakaru,
	detailTakasa: Hakaru,
	-- 実描画で添える文（無ければ見出し）が見積もりより多かった行数（省くと 0）。その分の高さを足して確かめる
	detailTashi: number?,
}

-- 次の置き場所「上部の戦況の帯の下・会話の枠の上」に知らせ1件を置けるか
function HikeiNoticeOrikaeshi.senkyoShitaOf(input: SenkyoShitaInput): Okiba
	local s = input.scale
	local gyo = HikeiNoticeOrikaeshi.gyoOf(
		input.haba,
		input.title,
		input.detail,
		input.detailKugiri,
		input.titleTakasa,
		input.detailTakasa
	)
	-- 添える文（無ければ見出し）が 1 行多いときの高さ
	local ichi = if input.detail ~= ""
		then input.detailTakasa(input.detail, math.huge)
		else input.titleTakasa(input.title, math.huge)
	local tashi = (input.detailTashi or 0) * math.ceil(ichi - 1e-6)
	if tashi > 0 then
		gyo.takasa += tashi
		if input.detail ~= "" then
			gyo.detailTakasa += tashi
			gyo.detailGyo += input.detailTashi or 0
		else
			gyo.titleTakasa += tashi
		end
	end
	local iruHaba, iruTakasa = input.haba * s, gyo.takasa * s
	local ooiTakasa = (gyo.takasa + math.ceil(ichi - 1e-6)) * s
	local kakaru: { string } = {}
	local okiba: Okiba = {
		namae = HikeiNoticeOrikaeshi.SENKYO_SHITA,
		hairu = false,
		kakaru = kakaru,
		x = 0,
		y = 0,
		haba = input.haba,
		takasa = gyo.takasa,
		titleTakasa = gyo.titleTakasa,
		detailTakasa = gyo.detailTakasa,
		titleGyo = gyo.titleGyo,
		detailGyo = gyo.detailGyo,
		detailBun = gyo.detailBun,
		obiTakasa = 0,
		akiHaba = 0,
		akiTakasa = 0,
		iruHaba = iruHaba,
		iruTakasa = iruTakasa,
		ooiTakasa = ooiTakasa,
		ooiHairu = false,
	}
	local senkyo, kaiwa = input.senkyo, input.kaiwa
	if not senkyo or not kaiwa then
		table.insert(kakaru, if senkyo then "KaiwaNashi" else "SenkyoNashi")
		return okiba
	end
	local function tasu(name: string)
		if not table.find(kakaru, name) then
			table.insert(kakaru, name)
		end
	end

	-- 縦: 戦況の帯の下端（画面の上端より上なら画面の上端）から会話の枠の上端まで。UDim の Offset は整数なので、上端は切り上げる
	local obiUe = math.max(senkyo.y + senkyo.height, 0)
	local obiShita = kaiwa.y
	local y = math.ceil(obiUe + input.aida - 1e-6)
	local akiTakasa = math.max(obiShita - input.aida - y, 0)

	-- 横: その間の高さに掛かる部品を除いた空き。要る幅が入る空きのうち、今の並びの左端にいちばん近く置ける空きを選ぶ
	-- （どれにも入らなければ、いちばん広い空き）
	type Fusagi = { hidari: number, migi: number, namae: string }
	local fusagi: { Fusagi } = {}
	local obi: Rect = { x = 0, y = obiUe, width = input.gamenHaba, height = obiShita - obiUe }
	if obi.height > 0 then
		for _, b in input.botan do
			if TouchLayout.overlaps(obi, b.rect, input.gap - 1e-6) then
				local r = b.rect
				table.insert(fusagi, { hidari = r.x - input.gap, migi = r.x + r.width + input.gap, namae = b.name })
			end
		end
		for _, h in input.hoka do
			if TouchLayout.overlaps(obi, h.rect) then
				local r = h.rect
				table.insert(fusagi, { hidari = r.x, migi = r.x + r.width, namae = h.name })
			end
		end
	else
		-- 会話の枠が戦況の帯の下に無い（スマホの右上の小さい枠など）: 間が無い（横の空きも無い）
		table.insert(fusagi, { hidari = 0, migi = input.gamenHaba, namae = "Kaiwa" })
	end
	table.sort(fusagi, function(a: Fusagi, b: Fusagi): boolean
		return a.hidari < b.hidari
	end)
	local x, akiHaba = math.floor(input.x + 1e-6), 0
	local hidariNamae: string?, migiNamae: string? = nil, nil
	local chikai = math.huge
	local function kuraberu(hidari: number, migi: number, hidariNo: string?, migiNo: string?)
		local aki = migi - hidari
		if aki <= 0 then
			return
		end
		if aki >= iruHaba - 1e-6 then
			local koko = math.clamp(input.x, hidari, math.max(migi - iruHaba, hidari))
			local toosa = math.abs(koko - input.x)
			if toosa < chikai then
				chikai = toosa
				-- 左端は切り下げる。空きの左へ出るなら切り上げる（右へはみ出したら、下の確かめで掛かる）
				x = math.floor(koko + 1e-6)
				if x < hidari - 1e-6 then
					x = math.ceil(hidari - 1e-6)
				end
				akiHaba, hidariNamae, migiNamae = aki, hidariNo, migiNo
			end
		elseif chikai == math.huge and aki > akiHaba then
			x = math.ceil(hidari - 1e-6)
			akiHaba, hidariNamae, migiNamae = aki, hidariNo, migiNo
		end
	end
	local saki: number, sakiNamae: string? = 0, nil
	for _, f in fusagi do
		kuraberu(saki, math.min(f.hidari, input.gamenHaba), sakiNamae, f.namae)
		if f.migi > saki then
			saki, sakiNamae = f.migi, f.namae
		end
	end
	kuraberu(saki, input.gamenHaba, sakiNamae, nil)

	if gyo.titleGyo > 1 then
		tasu("Midashi")
	end
	if akiTakasa < iruTakasa - 1e-6 then
		tasu("Takasa")
	end
	if akiHaba < iruHaba - 1e-6 then
		tasu("Haba")
		-- 横の空きを挟む部品
		if hidariNamae then
			tasu(hidariNamae)
		end
		if migiNamae then
			tasu(migiNamae)
		end
	end
	if obi.height <= 0 then
		tasu("Kaiwa")
	end
	-- 置いた範囲が掛かる部品（会話の枠は Aida、操作ボタンは Gap あける。戦況の帯は hoka の BattleStatus）
	local hani: Rect = { x = x, y = y, width = iruHaba, height = iruTakasa }
	if x < 0 or y < 0 or x + iruHaba > input.gamenHaba + 1e-6 or y + iruTakasa > input.gamenTakasa + 1e-6 then
		tasu("Gamen")
	end
	if TouchLayout.overlaps(hani, kaiwa, input.aida - 1e-6) then
		tasu("Kaiwa")
	end
	for _, b in input.botan do
		if TouchLayout.overlaps(hani, b.rect, input.gap - 1e-6) then
			tasu(b.name)
		end
	end
	for _, h in input.hoka do
		if TouchLayout.overlaps(hani, h.rect) then
			tasu(h.name)
		end
	end
	okiba.hairu = #kakaru == 0
	okiba.x = x
	okiba.y = y
	okiba.obiTakasa = math.max(obiShita - obiUe, 0)
	okiba.akiHaba = akiHaba
	okiba.akiTakasa = akiTakasa
	okiba.ooiHairu = okiba.hairu and akiTakasa >= ooiTakasa - 1e-6
	return okiba
end

HikeiNoticeOrikaeshi.E = "E"

-- 候補 E が避ける部品（実際のピクセル）。操作ボタン・ほかの HUD（buhinOf）と移動スティックを出す範囲（stickOf）。ジャンプは
-- 右下の角までではなく、ボタンの範囲だけ（jump は実描画の範囲。省くと、画面の大きさから 1 つに決めた計算値
-- TouchLayout.jumpHitotsuOf。大小両方を囲む layout.jump ではない）。ジャンプの下の空きを使えるようにする
-- 候補 E の検査に使うジャンプの計算値（実際のピクセル）
function HikeiNoticeOrikaeshi.eJumpOf(layout: TouchLayout.Layout): Rect
	return TouchLayout.jumpHitotsuOf(layout.width * layout.scale, layout.height * layout.scale)
end

function HikeiNoticeOrikaeshi.eSakeruOf(
	layout: TouchLayout.Layout,
	kaiwa: Rect?,
	jump: Rect?,
	fudaNashi: boolean?
): { Buhin }
	local botan, hoka = HikeiNoticeOrikaeshi.buhinOf(layout, kaiwa, fudaNashi)
	local sakeru: { Buhin } = {}
	for _, b in botan do
		if b.name == "Jump" then
			table.insert(sakeru, { name = "Jump", rect = jump or HikeiNoticeOrikaeshi.eJumpOf(layout) })
		else
			table.insert(sakeru, b)
		end
	end
	for _, h in hoka do
		table.insert(sakeru, h)
	end
	table.insert(sakeru, HikeiNoticeOrikaeshi.stickOf(layout))
	return sakeru
end

export type EInput = {
	-- 攻撃ボタンと、移動スティックを出す範囲（実際のピクセル）
	attack: Rect,
	stick: Rect,
	-- 画面の大きさ（安全な範囲。実際のピクセル）
	gamenHaba: number,
	gamenTakasa: number,
	-- 知らせ1件の今の幅（並びの単位）と、並びを縮める倍率
	haba: number,
	scale: number,
	title: string,
	detail: string,
	detailKugiri: { string }?,
	-- 避ける部品（操作ボタン・ほかの HUD・移動スティックを出す範囲・ほかの知らせ・目標の指示。実際のピクセル）と、その部品・
	-- 画面の端との間（実際のピクセル。Config.luau の KaiwaWaku 節の Aida）
	sakeru: { Buhin },
	aida: number,
	-- 折り返すときの添える文の行数の上限
	gyoMax: number,
	titleTakasa: Hakaru,
	detailTakasa: Hakaru,
	-- 実描画で添える文が見積もりより多かった行数（省くと 0）
	detailTashi: number?,
}

-- 比較用の候補 E「攻撃ボタンの下・移動スティックを出す範囲の右」に知らせ1件を置けるか（#144 の PM判断 2026-11-14 15:51。
-- 採用は未確定）。空きは、攻撃ボタンの下端から aida 下・移動スティックを出す範囲の右端から aida 右・画面（安全な範囲）の
-- 右端と下端から aida 内側。元の幅（空きより広ければ空きの幅）で、1 行に入らない添える文は区切りで折り返す（見出しは 1 行。
-- 添える文は gyoMax 行まで）。左から順に、避ける部品のどれとも aida あく位置を探す。文字は縮めず、末尾も省かない。
-- 入らなければ hairu は false で、kakaru に理由（縦が足りない Takasa、幅が足りない Haba、見出しが 1 行で入らない Midashi、
-- 行数の上限を超える Gyo、掛かる部品の名前）。akiHaba・akiTakasa は空き、iruHaba・iruTakasa は要る大きさ（実際のピクセル）
function HikeiNoticeOrikaeshi.eOf(input: EInput): Okiba
	local s = input.scale
	local aida = input.aida
	local hidari = math.ceil(input.stick.x + input.stick.width + aida - 1e-6)
	local ue = math.ceil(input.attack.y + input.attack.height + aida - 1e-6)
	local migi = input.gamenHaba - aida
	local shita = input.gamenTakasa - aida
	local akiHaba, akiTakasa = math.max(migi - hidari, 0), math.max(shita - ue, 0)
	local kakaru: { string } = {}
	local function tasu(name: string)
		if not table.find(kakaru, name) then
			table.insert(kakaru, name)
		end
	end
	local haba = math.min(input.haba, math.floor(akiHaba / s + 1e-6))
	local moji = haba - HikeiNoticeOrikaeshi.YOKO
	local titleWaku, titleGyo = HikeiNoticeOrikaeshi.TITLE_TAKASA, 1
	local detailWaku, detailGyo, detailBun =
		HikeiNoticeOrikaeshi.DETAIL_TAKASA, if input.detail == "" then 0 else 1, input.detail
	if moji < HikeiNoticeOrikaeshi.TITLE_MOJI then
		haba = input.haba
		tasu("Haba")
	else
		titleWaku, titleGyo = wakuOf(input.titleTakasa, input.title, moji, HikeiNoticeOrikaeshi.TITLE_TAKASA)
		if titleGyo > 1 then
			tasu("Midashi")
		end
		detailWaku, detailGyo, detailBun =
			kugiruOf(input.detailTakasa, input.detail, input.detailKugiri, moji, HikeiNoticeOrikaeshi.DETAIL_TAKASA)
		local tashi = input.detailTashi or 0
		if tashi > 0 and input.detail ~= "" then
			detailWaku += tashi * math.ceil(input.detailTakasa(input.detail, math.huge) - 1e-6)
			detailGyo += tashi
		end
		if detailGyo > math.max(input.gyoMax, 1) then
			tasu("Gyo")
		end
	end
	local takasa = math.max(
		HikeiNoticeOrikaeshi.UE + titleWaku + detailWaku + HikeiNoticeOrikaeshi.SHITA,
		HikeiNoticeOrikaeshi.HEIGHT
	)
	local iruHaba, iruTakasa = haba * s, takasa * s
	if akiTakasa < iruTakasa - 1e-6 then
		tasu("Takasa")
	end
	if akiHaba < iruHaba - 1e-6 then
		tasu("Haba")
	end
	-- 左から順に、どの部品とも aida あく位置（左端の候補は、空きの左端と、掛かる部品の右端から aida 右）
	local x = hidari
	if #kakaru == 0 then
		local kouho: { number } = { hidari }
		for _, b in input.sakeru do
			local koko = math.ceil(b.rect.x + b.rect.width + aida - 1e-6)
			if koko > hidari then
				table.insert(kouho, koko)
			end
		end
		table.sort(kouho)
		local mitsuketa = false
		local saisho: { string } = {}
		for n, koko in kouho do
			if koko + iruHaba > migi + 1e-6 then
				break
			end
			local hani: Rect = { x = koko, y = ue, width = iruHaba, height = iruTakasa }
			local ataru: { string } = {}
			for _, b in input.sakeru do
				if TouchLayout.overlaps(hani, b.rect, aida - 1e-6) then
					table.insert(ataru, b.name)
				end
			end
			if #ataru == 0 then
				x, mitsuketa = koko, true
				break
			end
			if n == 1 then
				saisho = ataru
			end
		end
		if not mitsuketa then
			for _, name in saisho do
				tasu(name)
			end
			if #kakaru == 0 then
				tasu("Haba")
			end
		end
	end
	return {
		namae = HikeiNoticeOrikaeshi.E,
		hairu = #kakaru == 0,
		kakaru = kakaru,
		x = x,
		y = ue,
		haba = haba,
		takasa = takasa,
		titleTakasa = titleWaku,
		detailTakasa = detailWaku,
		titleGyo = titleGyo,
		detailGyo = detailGyo,
		detailBun = detailBun,
		obiTakasa = 0,
		akiHaba = akiHaba,
		akiTakasa = akiTakasa,
		iruHaba = iruHaba,
		iruTakasa = iruTakasa,
		ooiTakasa = 0,
		ooiHairu = false,
	}
end

-- 候補 E・F が避けるジャンプの、保守的な大きい範囲（実際のピクセル。#144 の PM判断 2026-11-14 19:54「70px という計算だけに
-- 依存しない。実寸を取得できない場合は保守的な大きい範囲も比較」）。画面の大きさから 1 つに決めた計算値（eJumpOf）と、一辺 size
-- の大きいボタン（PlayerModule の TouchJump の大きいボタンの置き方。size が 120 なら (幅 - 170, 高さ - 210)）と、実物の範囲
-- （jitsu。読めたときだけ）をぜんぶ囲む
function HikeiNoticeOrikaeshi.eJumpHoshuOf(layout: TouchLayout.Layout, size: number, jitsu: Rect?): Rect
	local haba, takasa = layout.width * layout.scale, layout.height * layout.scale
	local hani = { HikeiNoticeOrikaeshi.eJumpOf(layout) }
	table.insert(hani, { x = haba - (size * 1.5 - 10), y = takasa - size * 1.75, width = size, height = size })
	if jitsu then
		table.insert(hani, jitsu)
	end
	local hidari, ue, migi, shita = math.huge, math.huge, -math.huge, -math.huge
	for _, r in hani do
		hidari, ue = math.min(hidari, r.x), math.min(ue, r.y)
		migi, shita = math.max(migi, r.x + r.width), math.max(shita, r.y + r.height)
	end
	return { x = hidari, y = ue, width = migi - hidari, height = shita - ue }
end

-- 画面（0,0 から gamenHaba x gamenTakasa。実際のピクセル）のうち、安全な範囲 anzen の外側（端末のノッチ・ホームバー・
-- トップバーの側）を、避ける部品（名前は Anzen）にする。安全な範囲が画面をぜんぶ覆っていれば空。候補 E・F の sakeru に足すと、
-- 知らせは安全な範囲の端からも aida 内側に入る
function HikeiNoticeOrikaeshi.anzenSotoOf(gamenHaba: number, gamenTakasa: number, anzen: Rect): { Buhin }
	local soto: { Buhin } = {}
	local function tasu(x: number, y: number, width: number, height: number)
		if width > 1e-6 and height > 1e-6 then
			table.insert(soto, { name = "Anzen", rect = { x = x, y = y, width = width, height = height } })
		end
	end
	local hidari, ue = math.max(anzen.x, 0), math.max(anzen.y, 0)
	local migi = math.min(anzen.x + anzen.width, gamenHaba)
	local shita = math.min(anzen.y + anzen.height, gamenTakasa)
	tasu(0, 0, hidari, gamenTakasa)
	tasu(migi, 0, gamenHaba - migi, gamenTakasa)
	tasu(0, 0, gamenHaba, ue)
	tasu(0, shita, gamenHaba, gamenTakasa - shita)
	return soto
end

HikeiNoticeOrikaeshi.F = "F"

export type FInput = {
	-- 拠点の固定札（実際のピクセル。会話の枠の下へ寄せた位置。buhinOf の hoka の KoteiFuda。無ければ nil で、置かない）
	fuda: Rect?,
	-- 画面の大きさ（安全な範囲。実際のピクセル）
	gamenHaba: number,
	gamenTakasa: number,
	-- 知らせ1件の今の幅（並びの単位）と、並びを縮める倍率
	haba: number,
	scale: number,
	title: string,
	detail: string,
	detailKugiri: { string }?,
	-- 避ける GUI の部品（操作ボタン・ほかの HUD・会話の枠・移動スティックを出す範囲・ほかの知らせ・目標の指示。実際のピクセル）と、
	-- その部品・画面の端との間（実際のピクセル。Config.luau の KaiwaWaku 節の Aida）
	sakeru: { Buhin },
	aida: number,
	gyoMax: number,
	titleTakasa: Hakaru,
	detailTakasa: Hakaru,
	detailTashi: number?,
	-- 戦闘の視界の障害物（画面上の自分のキャラクター・近くの敵・秘計の仕掛けや演出の範囲。実際のピクセル。
	-- HikeiNoticeShikai.haniOf）。取れていなければ nil（空の表は「取れていて、何も無い」。nil と空を同じにしない）
	shikai: { Buhin }?,
	-- 固定札のすぐ下（下端から aida 下）に GUI の空きが無いとき、上端をこの高さ（実際のピクセル）まで下げて探すか（省くと
	-- 下げない。固定札を知らせの段へ上げる比較用の候補 HikeiNoticeFuda の Irekae だけが渡す）
	yoyu: number?,
}

-- 比較用の候補 F「拠点の固定札の下・画面の中央」に知らせ1件を置けるか（#144 の PM判断 2026-11-14 19:54。採用は未確定。
-- 480x410 の会話なしで、元・上・絞り・候補 E のどれにも置けない失敗の知らせ向け）。縦は固定札の下端から aida 下。横は画面の
-- 中央にいちばん近い、避ける GUI の部品のどれとも aida あく位置。元の幅（画面より広ければ画面の幅）で、1 行に入らない添える
-- 文は区切りで折り返す（見出しは 1 行。添える文は gyoMax 行まで）。文字は縮めず、末尾も省かない。固定札・会話の枠は動かさない。
-- GUI の空きだけでは置かない: 中央は戦闘の視界なので、置く範囲が shikai の障害物に重なれば置かず（GUI で置ける位置のうち、
-- 重ならない位置があればそこ）、shikai が取れていなければ（nil）置かない。hairu は GUI と戦闘の視界の両方を通ったか。
-- guiHairu は GUI だけの結果、shikai は重なった障害物（別々に残す）。kakaru の理由は、固定札が無い FudaNashi、縦が足りない
-- Takasa、幅が足りない Haba、見出しが 1 行で入らない Midashi、行数の上限を超える Gyo、掛かる GUI の部品の名前、
-- 戦闘の視界に重なる Shikai:名前、戦闘の視界が取れていない ShikaiFumei
function HikeiNoticeOrikaeshi.fOf(input: FInput): Okiba
	local s = input.scale
	local aida = input.aida
	local kakaru: { string } = {}
	local function tasu(name: string)
		if not table.find(kakaru, name) then
			table.insert(kakaru, name)
		end
	end
	local fuda = input.fuda
	local ue = if fuda then math.ceil(fuda.y + fuda.height + aida - 1e-6) else 0
	local hidari, migi = aida, input.gamenHaba - aida
	local shita = input.gamenTakasa - aida
	local akiHaba, akiTakasa = math.max(migi - hidari, 0), math.max(shita - ue, 0)
	if not fuda then
		tasu("FudaNashi")
	end
	local haba = math.min(input.haba, math.floor(akiHaba / s + 1e-6))
	local moji = haba - HikeiNoticeOrikaeshi.YOKO
	local titleWaku, titleGyo = HikeiNoticeOrikaeshi.TITLE_TAKASA, 1
	local detailWaku, detailGyo, detailBun =
		HikeiNoticeOrikaeshi.DETAIL_TAKASA, if input.detail == "" then 0 else 1, input.detail
	if moji < HikeiNoticeOrikaeshi.TITLE_MOJI then
		haba = input.haba
		tasu("Haba")
	else
		titleWaku, titleGyo = wakuOf(input.titleTakasa, input.title, moji, HikeiNoticeOrikaeshi.TITLE_TAKASA)
		if titleGyo > 1 then
			tasu("Midashi")
		end
		detailWaku, detailGyo, detailBun =
			kugiruOf(input.detailTakasa, input.detail, input.detailKugiri, moji, HikeiNoticeOrikaeshi.DETAIL_TAKASA)
		local tashi = input.detailTashi or 0
		if tashi > 0 and input.detail ~= "" then
			detailWaku += tashi * math.ceil(input.detailTakasa(input.detail, math.huge) - 1e-6)
			detailGyo += tashi
		end
		if detailGyo > math.max(input.gyoMax, 1) then
			tasu("Gyo")
		end
	end
	local takasa = math.max(
		HikeiNoticeOrikaeshi.UE + titleWaku + detailWaku + HikeiNoticeOrikaeshi.SHITA,
		HikeiNoticeOrikaeshi.HEIGHT
	)
	local iruHaba, iruTakasa = haba * s, takasa * s
	if akiTakasa < iruTakasa - 1e-6 then
		tasu("Takasa")
	end
	if akiHaba < iruHaba - 1e-6 then
		tasu("Haba")
	end
	-- 横の位置の候補: 画面の中央と、避ける部品の右端から aida 右・左端から aida 左。中央に近い順に確かめる
	local chuo = math.floor((input.gamenHaba - iruHaba) / 2 + 1e-6)
	local x = chuo
	local y = ue
	local guiHairu = false
	local shikai = "-"
	if #kakaru == 0 then
		local kouho: { number } = { chuo }
		for _, b in input.sakeru do
			table.insert(kouho, math.ceil(b.rect.x + b.rect.width + aida - 1e-6))
			table.insert(kouho, math.floor(b.rect.x - aida - iruHaba + 1e-6))
		end
		table.sort(kouho, function(a: number, b: number): boolean
			local ta, tb = math.abs(a - chuo), math.abs(b - chuo)
			if ta ~= tb then
				return ta < tb
			end
			return a < b
		end)
		local function ataruOf(koko: number, buhin: { Buhin }, gap: number): { string }
			local hani: Rect = { x = koko, y = y, width = iruHaba, height = iruTakasa }
			local ataru: { string } = {}
			for _, b in buhin do
				if TouchLayout.overlaps(hani, b.rect, gap) and not table.find(ataru, b.name) then
					table.insert(ataru, b.name)
				end
			end
			return ataru
		end
		-- 上端の候補: 固定札のすぐ下。yoyu があれば、その高さまでの、避ける部品の下端から aida 下（上から順）
		local yKoho: { number } = { ue }
		local yoyu = input.yoyu or 0
		if yoyu > 0 then
			for _, b in input.sakeru do
				local shitaHashi = math.ceil(b.rect.y + b.rect.height + aida - 1e-6)
				if shitaHashi > ue and shitaHashi <= ue + yoyu + 1e-6 and shitaHashi + iruTakasa <= shita + 1e-6 then
					table.insert(yKoho, shitaHashi)
				end
			end
			table.sort(yKoho)
		end
		local guiOk: { number } = {}
		for _, yIma in yKoho do
			y = yIma
			local mae: number? = nil
			for _, koko in kouho do
				if koko == mae or koko < hidari - 1e-6 or koko + iruHaba > migi + 1e-6 then
					continue
				end
				mae = koko
				if #ataruOf(koko, input.sakeru, aida - 1e-6) == 0 then
					table.insert(guiOk, koko)
				end
			end
			if #guiOk > 0 then
				break
			end
		end
		if #guiOk == 0 then
			y = ue
			for _, name in ataruOf(chuo, input.sakeru, aida - 1e-6) do
				tasu(name)
			end
			if #kakaru == 0 then
				tasu("Haba")
			end
		else
			guiHairu = true
			x = guiOk[1]
			local shogai = input.shikai
			if not shogai then
				shikai = "Fumei"
				tasu("ShikaiFumei")
			else
				local yoi: number? = nil
				for _, koko in guiOk do
					if #ataruOf(koko, shogai, 0) == 0 then
						yoi = koko
						break
					end
				end
				if yoi then
					x = yoi
					shikai = "Nashi"
				else
					local ataru = ataruOf(x, shogai, 0)
					shikai = table.concat(ataru, ",")
					for _, name in ataru do
						tasu(`Shikai:{name}`)
					end
				end
			end
		end
	end
	return {
		namae = HikeiNoticeOrikaeshi.F,
		hairu = #kakaru == 0,
		kakaru = kakaru,
		x = x,
		y = y,
		haba = haba,
		takasa = takasa,
		titleTakasa = titleWaku,
		detailTakasa = detailWaku,
		titleGyo = titleGyo,
		detailGyo = detailGyo,
		detailBun = detailBun,
		obiTakasa = 0,
		akiHaba = akiHaba,
		akiTakasa = akiTakasa,
		iruHaba = iruHaba,
		iruTakasa = iruTakasa,
		ooiTakasa = 0,
		ooiHairu = false,
		guiHairu = guiHairu,
		shikai = shikai,
	}
end

-- 並びの中身の高さ（並びの単位）。takasa は出している知らせ1件ずつの高さ（消える途中の知らせ・撃破の札の枠・目標の指示も
-- 入れる。保持している知らせは入れない）、aida は知らせどうしの間。1 件も無ければ 0
function HikeiNoticeOrikaeshi.narabiTakasaOf(takasa: { number }, aida: number): number
	local goukei = 0
	for i, each in takasa do
		goukei += each + (if i > 1 then aida else 0)
	end
	return goukei
end

-- 並びの知らせ1件（上から。新しい順）
export type HaichiKen = {
	-- 秘計の知らせか（置き場所を選ぶ。ほかの知らせ・撃破の札の枠は並びの元の場所に元の高さのまま）
	hikei: boolean,
	-- 秘計の知らせでない枠の高さ（並びの単位。省くと HEIGHT）
	takasa: number?,
	title: string?,
	detail: string?,
	detailKugiri: { string }?,
	-- 消える途中か（並びの高さには数える。置き場所の決まりは変えない）
	kieru: boolean?,
	-- 実描画の結果。上の置き場所で添える文が見積もりより多かった行数、上の置き場所に実描画で入らなかったか、絞って出したら
	-- 実描画で入らなかった（字が切れる・行数の上限を超える）幅（並びの単位）
	ueTashi: number?,
	ueNg: boolean?,
	shiboriNg: { [number]: boolean }?,
	-- 測り直しを重ねても決まらなかった（どの幅にも絞らない）
	shiboriNgSubete: boolean?,
	-- 元の場所に元の幅で 1 行ずつ置いたら、実描画で全文が入らなかった（字が切れる）
	motoNg: boolean?,
	-- 絞って（折り返して）出したら、実描画で添える文が見積もりより多かった行数
	shiboriTashi: number?,
	-- 比較用の候補 E（攻撃ボタンの下。eOf）に実描画で入らなかったか、添える文が見積もりより多かった行数
	eNg: boolean?,
	eTashi: number?,
	-- 比較用の候補 F（固定札の下・画面の中央。fOf）に実描画で入らなかったか、添える文が見積もりより多かった行数
	fNg: boolean?,
	fTashi: number?,
}

export type HaichiInput = {
	-- 並びの左上（実際のピクセル。会話の枠の下へ寄せる前）
	x: number,
	y: number,
	-- 知らせ1件の今の幅（並びの単位）、並びを縮める倍率、知らせどうしの間（並びの単位）
	haba: number,
	scale: number,
	narabiAida: number,
	-- 出している会話の枠と、上部の戦況の帯（実際のピクセル。無ければ nil）
	kaiwa: Rect?,
	senkyo: Rect?,
	-- 実描画で会話の枠との間が aida に足りなかったときの直し。kaiwaOsu は枠より上に残した並びも枠の下へ寄せる、kaiwaTashi は
	-- 枠の下へ寄せる高さに足すピクセル
	kaiwaOsu: boolean?,
	kaiwaTashi: number?,
	-- 描画後の座標の丸め方（marumeOf の soto。省くと MARUME_SOTO）
	marumeSoto: boolean?,
	gamenHaba: number,
	gamenTakasa: number,
	-- 操作ボタンと、ほかの HUD（buhinOf）。ueHoka は上の置き場所だけが避ける部品（移動スティックを出す範囲）
	botan: { Buhin },
	hoka: { Buhin },
	ueHoka: { Buhin }?,
	gap: number,
	aida: number,
	-- 絞った知らせの添える文の行数の上限（Config.luau の TouchControls 節の HikeiNoticeShiboriGyoMax）
	gyoMax: number,
	titleTakasa: Hakaru,
	detailTakasa: Hakaru,
	ken: { HaichiKen },
	-- 比較用の候補 E（攻撃ボタンの下。eOf）を、保持になる知らせにだけ試すか（省くと試さない。#144 の PM判断 2026-11-14 15:51。
	-- 採用は未確定。botan の Attack と ueHoka の Stick が要る）
	eKoho: boolean?,
	-- 候補 E が避ける部品（eSakeruOf。省くと botan・hoka・ueHoka。botan のジャンプは右下の角までなので、省くと候補 E は
	-- ジャンプの下を使えない）
	eSakeru: { Buhin }?,
	-- 比較用の候補 F（固定札の下・画面の中央。fOf）を、保持になる（候補 E にも置けない）知らせにだけ試すか（省くと試さない。
	-- #144 の PM判断 2026-11-14 19:54。採用は未確定。hoka の KoteiFuda が要る）
	fKoho: boolean?,
	-- 候補 F が避ける GUI の部品（省くと eSakeru、それも省くと botan・hoka・ueHoka）と、戦闘の視界の障害物（取れていなければ
	-- nil で、候補 F には置かない）
	fSakeru: { Buhin }?,
	fShikai: { Buhin }?,
	-- 候補 F の上端を固定札のすぐ下から下げて探す高さ（fOf の yoyu。省くと下げない。比較用の HikeiNoticeFuda の Irekae が渡す）
	fYoyu: number?,
}

-- 知らせ1件の置き場所。Moto は並びの元の場所に元の幅で 1 行ずつ、Ue は上部の戦況の帯の下・会話の枠の上に元の幅、Shiboru は
-- 並びの中で幅を絞って折り返す、Hoji は安全な置き場所が無いので出さずに保持する
export type Haichi = {
	-- E は比較用の候補（攻撃ボタンの下。eKoho のときだけ）、F は比較用の候補（固定札の下・画面の中央。fKoho のときだけ）
	basho: "Moto" | "Ue" | "Shiboru" | "Hoji" | "E" | "F",
	-- 左上（実際のピクセル。Hoji は元の幅で並びに置いたときの位置）と、幅と高さ（並びの単位）
	x: number,
	y: number,
	haba: number,
	takasa: number,
	titleTakasa: number,
	detailTakasa: number,
	titleGyo: number,
	detailGyo: number,
	detailBun: string,
	-- Hoji の理由（「絞れない理由/上に置けない理由」。絞れない理由は orikaeshiOf の riyu か、行数の上限を超える Gyo、実描画で
	-- 入らなかった Jitsu。上に置けない理由は senkyoShitaOf の
	-- kakaru か、実描画で入らなかった Jitsu、ほかの知らせが置いてある Sumi、描画後の座標で会話の枠との間が足りない Marume）
	-- eKoho のときは、後ろに「/E:候補 E に置けない理由」（eOf の kakaru か、Jitsu・Sumi）が付く。fKoho のときは、その後ろに
	-- 「/F:候補 F に置けない理由」（fOf の kakaru か、Jitsu・Sumi）が付く
	riyu: string,
	-- 元の幅で全文を出すのに要る幅と高さ（実際のピクセル）
	iruHaba: number,
	iruTakasa: number,
	-- 確かめた絞りと上の置き場所（秘計の知らせで、確かめたときだけ）
	orikaeshi: Kekka?,
	okiba: Okiba?,
	-- 保持になった知らせで、候補 F を確かめた結果（fKoho のときだけ。GUI の結果と戦闘の視界の結果を読む用）
	fOkiba: Okiba?,
}

export type HaichiKekka = {
	-- 並びの中身を会話の枠の下へ寄せる高さ（実際のピクセル）と、並びの中身の高さ（並びの単位。絞る前。Ue と Hoji は入れない）
	oshi: number,
	takasa: number,
	ken: { Haichi },
}

-- 並びの知らせの置き場所をまとめて決める（#144 の PM判断 2026-11-14 11:00）
-- - 並びの中身を会話の枠の下へ寄せるかは、4 件ぶんの空の枠でなく、実際に出している件数と高さ（narabiTakasaOf）で決める
-- - 秘計の知らせは上から順に、(1) 並びの元の場所に元の幅で出して操作ボタンに掛からなければそのまま（Moto）(2) 掛かるなら、
--   上部の戦況の帯の下・会話の枠の上に元の幅で全文が入ればそこ（Ue。1 件まで。並びに残る知らせにも掛からない）(3) 入らなければ、
--   幅を絞って折り返す（Shiboru。添える文が gyoMax 行までで、実描画で入らなかった幅でないとき）(4) どれも無理なら出さずに
--   保持する（Hoji。元の幅でボタンを覆う形でも、切れた字でも出さない）
-- - Ue・Hoji に決まった知らせは並びから外れるので、残りの並びを寄せるかを数え直して決め直す
-- - Moto も全文の収まりを条件にする（#144 の PM判断 2026-11-14 の 1。末尾の省略を許さない）。見出しか添える文が元の幅の
--   1 行に入らない（見積もり）か、実描画で入らなかった（motoNg）知らせは、Moto に置かずに次の候補へ進む。操作ボタンに
--   掛からない知らせの (3) は、幅を絞らずに元の場所・元の幅のまま同じ決まりで折り返す（basho は Shiboru、幅は元の幅。高く
--   なった範囲が操作ボタンに近づけば幅も絞る。新しい置き場所ではなく、末尾の省略の代わり）
-- - 会話の枠との間は、描画後の座標（整数のピクセルへ丸めた範囲。marumeOf）で aida 以上あける（同じ PM判断の 6。丸め前の
--   7.57px を 8px と数えない）。足りない並びは枠の下へ寄せ、寄せた先の上端は丸めた枠の下端から aida 下の整数にする
function HikeiNoticeOrikaeshi.haichiOf(input: HaichiInput): HaichiKekka
	local s = input.scale
	local HEIGHT = HikeiNoticeOrikaeshi.HEIGHT
	local soto: { [number]: Haichi } = {}
	local ueSumi = false
	local marumeSoto = input.marumeSoto
	local kaiwa = if input.kaiwa then HikeiNoticeOrikaeshi.marumeOf(input.kaiwa, marumeSoto) else nil
	local kaiwaTashi = math.max(input.kaiwaTashi or 0, 0)

	-- 範囲 rect（実際のピクセル）を会話の枠の下へ寄せる高さ。描画後の座標で枠との間が aida 以上なら 0
	local function oshiOf(rect: Rect): number
		if not kaiwa then
			return 0
		end
		local r = HikeiNoticeOrikaeshi.marumeOf(rect, marumeSoto)
		local shita = kaiwa.y + kaiwa.height + input.aida + kaiwaTashi
		-- 横に aida 以上離れている・もう枠の下にある並びは寄せない
		if r.x >= kaiwa.x + kaiwa.width + input.aida or kaiwa.x >= r.x + r.width + input.aida or r.y >= shita then
			return 0
		end
		if not input.kaiwaOsu and aidaOf(r, kaiwa) >= input.aida - 1e-6 then
			return 0
		end
		return math.max(shita - rect.y, 0)
	end

	-- 元の幅の 1 行に全文が入るか（見積もり。文字の幅は枠の幅から左右の余白を引いた幅）
	local moji = input.haba - HikeiNoticeOrikaeshi.YOKO
	local function ichigyoOf(hakaru: Hakaru, text: string): boolean
		return text == "" or hakaru(text, moji) <= hakaru(text, math.huge) + 1e-6
	end
	-- 秘計の知らせごとの、元の幅の 1 行ずつに全文が入るか（実描画で入らなかった知らせは入らない）・折り返しに足す行数
	-- （実描画で入らなかったのに見積もりが 1 行なら 1 行足す）・元の幅で出すときの高さ（入らなければ折り返した高さ）
	local zenbunOf: { [number]: boolean } = {}
	local tashiOf: { [number]: number } = {}
	local motoTakasaOf: { [number]: number } = {}
	for i, ken in input.ken do
		if not ken.hikei then
			continue
		end
		local title, detail = ken.title or "", ken.detail or ""
		local ichigyo = ichigyoOf(input.titleTakasa, title) and ichigyoOf(input.detailTakasa, detail)
		local tashi = ken.shiboriTashi or 0
		if ken.motoNg and ichigyo and tashi == 0 then
			tashi = 1
		end
		zenbunOf[i] = ichigyo and not ken.motoNg
		tashiOf[i] = tashi
		motoTakasaOf[i] = HEIGHT
		if not zenbunOf[i] then
			local gyo = HikeiNoticeOrikaeshi.gyoOf(
				input.haba,
				title,
				detail,
				ken.detailKugiri,
				input.titleTakasa,
				input.detailTakasa
			)
			local ichi = if detail ~= "" then math.ceil(input.detailTakasa(detail, math.huge) - 1e-6) else 0
			motoTakasaOf[i] = math.max(gyo.takasa + tashi * ichi, HEIGHT)
		end
	end

	-- 並びに残る知らせ（nozoku 番目を除く）の中身の高さと、寄せる高さ
	local function narabiOf(nozoku: number?): (number, number)
		local takasa: { number } = {}
		for i, ken in input.ken do
			if not soto[i] and i ~= nozoku then
				table.insert(takasa, if ken.hikei then motoTakasaOf[i] else ken.takasa or HEIGHT)
			end
		end
		local naka = HikeiNoticeOrikaeshi.narabiTakasaOf(takasa, input.narabiAida)
		if naka <= 0 then
			return 0, 0
		end
		return naka, oshiOf({ x = input.x, y = input.y, width = input.haba * s, height = naka * s })
	end

	for _ = 1, #input.ken + 1 do
		local naka, oshi = narabiOf(nil)
		local y = input.y + oshi
		local kekka: { Haichi } = {}
		local hazushita = false
		for i, ken in input.ken do
			if soto[i] then
				kekka[i] = soto[i]
				continue
			end
			local title, detail = ken.title or "", ken.detail or ""
			local moto: Haichi = {
				basho = "Moto",
				x = input.x,
				y = y,
				haba = input.haba,
				takasa = if ken.hikei then HEIGHT else ken.takasa or HEIGHT,
				titleTakasa = HikeiNoticeOrikaeshi.TITLE_TAKASA,
				detailTakasa = HikeiNoticeOrikaeshi.DETAIL_TAKASA,
				titleGyo = 1,
				detailGyo = if detail == "" then 0 else 1,
				detailBun = detail,
				riyu = "",
				iruHaba = input.haba * s,
				iruTakasa = HEIGHT * s,
			}
			kekka[i] = moto
			if not ken.hikei then
				y += (moto.takasa + input.narabiAida) * s
				continue
			end
			local zenbun = zenbunOf[i]
			local k = HikeiNoticeOrikaeshi.orikaeshiOf({
				x = input.x,
				y = y,
				haba = input.haba,
				scale = s,
				title = title,
				detail = detail,
				detailKugiri = ken.detailKugiri,
				botan = input.botan,
				hoka = input.hoka,
				gap = input.gap,
				titleTakasa = input.titleTakasa,
				detailTakasa = input.detailTakasa,
				oru = not zenbun,
				detailTashi = tashiOf[i],
			})
			moto.orikaeshi = k
			if not k.kakaru and zenbun then
				y += (moto.takasa + input.narabiAida) * s
				continue
			end
			-- (2) 上の置き場所。残りの並び（この知らせを除いて寄せ直した範囲）にも掛からない
			local ueRiyu = "Sumi"
			local okiba: Okiba? = nil
			if ken.ueNg then
				ueRiyu = "Jitsu"
			elseif not ueSumi then
				local hoka = table.clone(input.hoka)
				for _, each in input.ueHoka or {} do
					table.insert(hoka, each)
				end
				local nokoriNaka, nokoriOshi = narabiOf(i)
				if nokoriNaka > 0 then
					table.insert(hoka, {
						name = "Narabi",
						rect = {
							x = input.x,
							y = input.y + nokoriOshi,
							width = input.haba * s,
							height = nokoriNaka * s,
						},
					})
				end
				local o = HikeiNoticeOrikaeshi.senkyoShitaOf({
					senkyo = input.senkyo,
					kaiwa = input.kaiwa,
					gamenHaba = input.gamenHaba,
					gamenTakasa = input.gamenTakasa,
					x = input.x,
					haba = input.haba,
					scale = s,
					title = title,
					detail = detail,
					detailKugiri = ken.detailKugiri,
					botan = input.botan,
					hoka = hoka,
					gap = input.gap,
					aida = input.aida,
					titleTakasa = input.titleTakasa,
					detailTakasa = input.detailTakasa,
					detailTashi = ken.ueTashi,
				})
				okiba = o
				ueRiyu = table.concat(o.kakaru, ",")
				local ueHairu = o.hairu
				if ueHairu and kaiwa then
					-- 置いた範囲と会話の枠の間も、描画後の座標で aida 以上
					local hani = HikeiNoticeOrikaeshi.marumeOf({
						x = o.x,
						y = o.y,
						width = o.haba * s,
						height = o.takasa * s,
					}, marumeSoto)
					if aidaOf(hani, kaiwa) < input.aida - 1e-6 then
						ueHairu = false
						ueRiyu = "Marume"
					end
				end
				if ueHairu then
					ueSumi = true
					soto[i] = {
						basho = "Ue",
						x = o.x,
						y = o.y,
						haba = o.haba,
						takasa = o.takasa,
						titleTakasa = o.titleTakasa,
						detailTakasa = o.detailTakasa,
						titleGyo = o.titleGyo,
						detailGyo = o.detailGyo,
						detailBun = o.detailBun,
						riyu = "",
						iruHaba = o.iruHaba or input.haba * s,
						iruTakasa = o.iruTakasa or o.takasa * s,
						orikaeshi = k,
						okiba = o,
					}
					hazushita = true
					break
				end
			end
			moto.okiba = okiba
			-- (3) 絞る
			local shiboriRiyu = k.riyu or ""
			if k.shiboru then
				if ken.shiboriNgSubete or (ken.shiboriNg and ken.shiboriNg[k.haba]) then
					shiboriRiyu = "Jitsu"
				elseif k.detailGyo > input.gyoMax then
					shiboriRiyu = "Gyo"
				else
					kekka[i] = {
						basho = "Shiboru",
						x = input.x,
						y = y,
						haba = k.haba,
						takasa = k.takasa,
						titleTakasa = k.titleTakasa,
						detailTakasa = k.detailTakasa,
						titleGyo = k.titleGyo,
						detailGyo = k.detailGyo,
						detailBun = k.detailBun,
						riyu = "",
						iruHaba = moto.iruHaba,
						iruTakasa = moto.iruTakasa,
						orikaeshi = k,
						okiba = okiba,
					}
					y += (k.takasa + input.narabiAida) * s
					continue
				end
			end
			-- (3.5) 比較用の候補 E（攻撃ボタンの下）。元・上・絞りがどれも無理な知らせにだけ試す（1 件まで。上の置き場所と同じ枠
			-- Betsu を使うので、上へ置いた知らせがあれば試さない）
			local eRiyu: string? = nil
			if input.eKoho then
				local attack: Rect?, stick: Rect? = nil, nil
				local sakeru: { Buhin } = {}
				for _, b in input.botan do
					if b.name == "Attack" then
						attack = b.rect
					end
					table.insert(sakeru, b)
				end
				for _, h in input.hoka do
					table.insert(sakeru, h)
				end
				for _, h in input.ueHoka or {} do
					if h.name == "Stick" then
						stick = h.rect
					end
					table.insert(sakeru, h)
				end
				sakeru = input.eSakeru or sakeru
				if ken.eNg then
					eRiyu = "Jitsu"
				elseif ueSumi then
					eRiyu = "Sumi"
				elseif not attack or not stick then
					eRiyu = "BuhinNashi"
				else
					local e = HikeiNoticeOrikaeshi.eOf({
						attack = attack,
						stick = stick,
						gamenHaba = input.gamenHaba,
						gamenTakasa = input.gamenTakasa,
						haba = input.haba,
						scale = s,
						title = title,
						detail = detail,
						detailKugiri = ken.detailKugiri,
						sakeru = sakeru,
						aida = input.aida,
						gyoMax = input.gyoMax,
						titleTakasa = input.titleTakasa,
						detailTakasa = input.detailTakasa,
						detailTashi = ken.eTashi,
					})
					if e.hairu then
						ueSumi = true
						soto[i] = {
							basho = "E",
							x = e.x,
							y = e.y,
							haba = e.haba,
							takasa = e.takasa,
							titleTakasa = e.titleTakasa,
							detailTakasa = e.detailTakasa,
							titleGyo = e.titleGyo,
							detailGyo = e.detailGyo,
							detailBun = e.detailBun,
							riyu = "",
							iruHaba = e.iruHaba or input.haba * s,
							iruTakasa = e.iruTakasa or e.takasa * s,
							orikaeshi = k,
							okiba = e,
						}
						hazushita = true
						break
					end
					eRiyu = table.concat(e.kakaru, ",")
				end
			end
			-- (3.6) 比較用の候補 F（固定札の下・画面の中央）。候補 E にも置けない知らせにだけ試す（1 件まで。同じ枠 Betsu を使う）
			local fRiyu: string? = nil
			if input.fKoho then
				local fSakeru: { Buhin } = {}
				if input.fSakeru or input.eSakeru then
					fSakeru = (input.fSakeru or input.eSakeru) :: { Buhin }
				else
					for _, b in input.botan do
						table.insert(fSakeru, b)
					end
					for _, h in input.hoka do
						table.insert(fSakeru, h)
					end
					for _, h in input.ueHoka or {} do
						table.insert(fSakeru, h)
					end
				end
				local fuda: Rect? = nil
				for _, h in input.hoka do
					if h.name == "KoteiFuda" then
						fuda = h.rect
					end
				end
				if ken.fNg then
					fRiyu = "Jitsu"
				elseif ueSumi then
					fRiyu = "Sumi"
				else
					-- 並びに残る知らせ（撃破の札の枠・目標の指示・ほかの秘計の知らせ）も避ける
					local sakeru = table.clone(fSakeru)
					local nokoriNaka, nokoriOshi = narabiOf(i)
					if nokoriNaka > 0 then
						table.insert(sakeru, {
							name = "Narabi",
							rect = {
								x = input.x,
								y = input.y + nokoriOshi,
								width = input.haba * s,
								height = nokoriNaka * s,
							},
						})
					end
					local f = HikeiNoticeOrikaeshi.fOf({
						fuda = fuda,
						gamenHaba = input.gamenHaba,
						gamenTakasa = input.gamenTakasa,
						haba = input.haba,
						scale = s,
						title = title,
						detail = detail,
						detailKugiri = ken.detailKugiri,
						sakeru = sakeru,
						aida = input.aida,
						gyoMax = input.gyoMax,
						titleTakasa = input.titleTakasa,
						detailTakasa = input.detailTakasa,
						detailTashi = ken.fTashi,
						shikai = input.fShikai,
						yoyu = input.fYoyu,
					})
					if f.hairu then
						ueSumi = true
						soto[i] = {
							basho = "F",
							x = f.x,
							y = f.y,
							haba = f.haba,
							takasa = f.takasa,
							titleTakasa = f.titleTakasa,
							detailTakasa = f.detailTakasa,
							titleGyo = f.titleGyo,
							detailGyo = f.detailGyo,
							detailBun = f.detailBun,
							riyu = "",
							iruHaba = f.iruHaba or input.haba * s,
							iruTakasa = f.iruTakasa or f.takasa * s,
							orikaeshi = k,
							okiba = f,
						}
						hazushita = true
						break
					end
					fRiyu = table.concat(f.kakaru, ",")
					moto.fOkiba = f
				end
			end
			-- (4) 保持する
			moto.basho = "Hoji"
			moto.riyu = if eRiyu then `{shiboriRiyu}/{ueRiyu}/E:{eRiyu}` else `{shiboriRiyu}/{ueRiyu}`
			if fRiyu then
				moto.riyu ..= `/F:{fRiyu}`
			end
			if okiba and okiba.iruTakasa then
				moto.iruTakasa = okiba.iruTakasa
			end
			soto[i] = moto
			hazushita = true
			break
		end
		if not hazushita then
			return { oshi = oshi, takasa = naka, ken = kekka }
		end
	end
	-- ここへは来ない（1 回りごとに 1 件が並びから外れる）
	error("HikeiNoticeOrikaeshi.haichiOf: 置き場所が決まらない")
end

export type DanAkiInput = {
	-- 並びの左上（実際のピクセル。会話の枠の下へ寄せる前）、知らせ1件の幅（並びの単位）、並びを縮める倍率、知らせどうしの間
	x: number,
	y: number,
	haba: number,
	scale: number,
	narabiAida: number,
	-- 置く段の数（元の高さ HEIGHT の枠）
	dan: number,
	-- 出している会話の枠（実際のピクセル）と、枠との間。kaiwaOsu・kaiwaTashi は haichiOf と同じ実描画の直し
	kaiwa: Rect?,
	aida: number,
	kaiwaOsu: boolean?,
	kaiwaTashi: number?,
	-- 操作ボタン（buhinOf の botan）
	botan: { Buhin },
}

-- 並びの元の場所に、元の幅・元の高さの枠を dan 段置いたとき、操作ボタンに掛からないか（#159 の PM判断 2026-11-19。残して出す
-- 目標の枠ともう 1 段を、タッチの配置で並べてよいかを決める）。今出している件数ではなく、dan 段を置いたと仮定した範囲で
-- 決める（出し分けの結果で答えが変わらないように。会話の枠の下へ寄せる高さも、その範囲で haichiOf と同じ決まりで出す）。
-- 掛かるかは Moto と同じく、ボタンの範囲との重なりだけを見る
function HikeiNoticeOrikaeshi.danAkiOf(input: DanAkiInput): boolean
	local takasa = HikeiNoticeOrikaeshi.narabiTakasaOf(
		table.create(math.max(input.dan, 0), HikeiNoticeOrikaeshi.HEIGHT),
		input.narabiAida
	)
	local rect: Rect = { x = input.x, y = input.y, width = input.haba * input.scale, height = takasa * input.scale }
	if rect.height <= 0 then
		return true
	end
	if input.kaiwa then
		local kaiwa = HikeiNoticeOrikaeshi.marumeOf(input.kaiwa)
		local r = HikeiNoticeOrikaeshi.marumeOf(rect)
		local shita = kaiwa.y + kaiwa.height + input.aida + math.max(input.kaiwaTashi or 0, 0)
		local yoko = r.x < kaiwa.x + kaiwa.width + input.aida and kaiwa.x < r.x + r.width + input.aida
		if yoko and r.y < shita and (input.kaiwaOsu or aidaOf(r, kaiwa) < input.aida - 1e-6) then
			rect.y = math.max(shita, rect.y)
		end
	end
	for _, b in input.botan do
		if TouchLayout.overlaps(rect, b.rect) then
			return false
		end
	end
	return true
end

-- 並びの範囲（実際のピクセル）と会話の枠から、並びの先頭の知らせの左上（実際のピクセル）。会話の枠の下へ寄せた位置
function HikeiNoticeOrikaeshi.hidariueOf(narabi: Rect, kaiwa: Rect?): (number, number)
	return narabi.x, narabi.y + KaiwaWaku.oshiOf(kaiwa, narabi)
end

return HikeiNoticeOrikaeshi
