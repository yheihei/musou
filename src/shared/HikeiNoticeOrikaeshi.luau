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
	-- 操作ボタンと、ほかの HUD（実際のピクセル。HikeiNoticeOrikaeshi.buhinOf）
	botan: { Buhin },
	hoka: { Buhin },
	-- 操作ボタンとの間（実際のピクセル）
	gap: number,
	titleTakasa: Hakaru,
	detailTakasa: Hakaru,
}

export type Kekka = {
	-- 今の幅と高さのままだと操作ボタンに掛かるか
	kakaru: boolean,
	-- 折り返して入るか（掛からなければ true）と、入らない理由（幅が残らない Haba か、新しく掛かるほかの HUD の名前）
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

-- 2つの範囲の間（重なっていれば負）。TouchLayout.overlaps が掛かると答えない一番大きい間
local function aidaOf(a: Rect, b: Rect): number
	local dx = math.max(b.x - (a.x + a.width), a.x - (b.x + b.width))
	local dy = math.max(b.y - (a.y + a.height), a.y - (b.y + b.height))
	return math.max(dx, dy)
end

-- タッチの配置（TouchLayout.compute の結果）の操作ボタンと、ほかの HUD（実際のピクセル）。kaiwa は出している会話の枠
-- （実際のピクセル。出していなければ省く）。ジャンプは右下の角まで（Sumiobi.touchObstaclesOf と同じ）。拠点の固定札は、
-- 会話の枠の下へ寄せた位置（LabelSentakuController と同じ KaiwaWaku.oshiOf）
function HikeiNoticeOrikaeshi.buhinOf(layout: TouchLayout.Layout, kaiwa: Rect?): ({ Buhin }, { Buhin })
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
	if layout.koteiFuda then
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

local function sonomama(input: Input, kakaru: boolean, riyu: string?): Kekka
	return {
		kakaru = kakaru,
		hairu = not kakaru,
		riyu = riyu,
		shiboru = false,
		haba = input.haba,
		takasa = HikeiNoticeOrikaeshi.HEIGHT,
		titleTakasa = HikeiNoticeOrikaeshi.TITLE_TAKASA,
		detailTakasa = HikeiNoticeOrikaeshi.DETAIL_TAKASA,
		titleGyo = 1,
		detailGyo = if input.detail == "" then 0 else 1,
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
	if not kakaru then
		return sonomama(input, false, nil)
	end

	-- 高さが増えると、その範囲に掛かる操作ボタンが増えて幅が狭まり、さらに高さが増える。増えなくなるまで決め直す
	local gap = input.gap
	local takasa = height
	local haba = input.haba
	local titleWaku, titleGyo = HikeiNoticeOrikaeshi.TITLE_TAKASA, 1
	local detailWaku, detailGyo = HikeiNoticeOrikaeshi.DETAIL_TAKASA, 1
	local kimatta = false
	for _ = 1, #input.botan + 1 do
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
			return sonomama(input, true, "Haba")
		end
		titleWaku, titleGyo = wakuOf(input.titleTakasa, input.title, moji, HikeiNoticeOrikaeshi.TITLE_TAKASA)
		detailWaku, detailGyo = wakuOf(input.detailTakasa, input.detail, moji, HikeiNoticeOrikaeshi.DETAIL_TAKASA)
		local tsugi = HikeiNoticeOrikaeshi.UE + titleWaku + detailWaku + HikeiNoticeOrikaeshi.SHITA
		if tsugi <= takasa then
			kimatta = true
			break
		end
		takasa = tsugi
	end
	if not kimatta then
		return sonomama(input, true, "Haba")
	end

	local ato: Rect = { x = input.x, y = input.y, width = haba * s, height = takasa * s }
	local moto: { string } = {}
	for _, h in input.hoka do
		if TouchLayout.overlaps(ato, h.rect) then
			if not TouchLayout.overlaps(ima, h.rect) then
				return sonomama(input, true, h.name)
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
		kakaru = true,
		hairu = true,
		riyu = nil,
		shiboru = true,
		haba = haba,
		takasa = takasa,
		titleTakasa = titleWaku,
		detailTakasa = detailWaku,
		titleGyo = titleGyo,
		detailGyo = detailGyo,
		nokori = if nokoriBuhin then nokori else nil,
		nokoriBuhin = nokoriBuhin,
		moto = moto,
	}
end

-- 並びの範囲（実際のピクセル）と会話の枠から、並びの先頭の知らせの左上（実際のピクセル）。会話の枠の下へ寄せた位置
function HikeiNoticeOrikaeshi.hidariueOf(narabi: Rect, kaiwa: Rect?): (number, number)
	return narabi.x, narabi.y + KaiwaWaku.oshiOf(kaiwa, narabi)
end

return HikeiNoticeOrikaeshi
