--!strict
-- ミニマップの下の、見ている対象の詳細（#119。文は ButaiJotai.shosaiOf・joninShosaiOf・shuryoShosaiOf）の1段の枠の中の
-- 並べ方と、文字の大きさの選び方。Roblox の API は使わない（MinimapController がこの並べ方で置き、TouchLayout.luau が同じ大きさで
-- 置き場所を決める）。文の幅は呼ぶ側が測る（measure(文, 文字の大きさ, 太さ)。クライアントは TextService で、Lune のテストは
-- BattleStatus.textWidth の見積もりで測る）。位置と大きさは段の枠の左上からのピクセル（タッチの配置で UIScale で縮める前の大きさ）。
--
-- - 詳細は上段（味方軍）と下段（敵軍）の武将の2段（#119 の PM判断 2026-10-23 20:01・21:14）。両段は同じ形と文字の階層で、間を DAN_KAN
--   （ミニマップと詳細の間と同じ HudKankaku.TonariShosai）あけて縦に積む（nidanHeightOf）。段の位置は軍で決め、上段が空でも
--   下段を繰り上げない
-- - 1段は3行（#119 の PM判断 2026-10-22 15:54。兵数の内訳・予備兵の数・上忍の体力の行を外した）。1行目は「◆」と名前と札、
--   2行目は状態（行き先・交戦の相手・待つ理由など）、3行目は左に「兵力 N」、右に士気（部隊を失った上忍は「部隊なし」）
-- - 段の枠の大きさは前の4行（14 ピクセルの字・16 ピクセルの行）の枠と同じ幅 WIDTH・高さ HEIGHT（200×76）にし、外した1行の分を
--   残る字と行の高さに回す。2行目を出さない段（本陣にとどまる首領・拠点の守備の部隊が担当の拠点を守っているだけ）も同じ高さのまま、2行を
--   枠の上下の真ん中に寄せる（2段の間と下段の位置を、上段の行の数で動かさない）
-- - 通常の2段を縦に置けない画面（タッチの配置の狭い画面と、PC の低い窓。どちらの形にするかは TouchLayout が決める。スマホの
--   小さい画面では詳細を出さない。#119 の PM判断 2026-10-24 13:41）では、
--   どちらの段も2行目を出さない省スペースの形（compact。高さ HEIGHT_COMPACT）にする。字の大きさと名前・札・兵力・士気の行は
--   同じで、状態の行だけを出さない（2段の並びで交戦の相手が分かり、軍団の状態は札で残る）
-- - 字の大きさは行ごとに大きい順の段階を持ち、測った幅に余裕（FIT_RATE 倍と FIT_PAD）を足して欄に入る一番大きい段階にする。
--   名前・状態・士気は 18、兵力は 20、札は 16 から（PM判断の目安。名前・士気は 18 前後、兵力は 20 前後）。どの行も一番小さい
--   段階は TEXT_MIN（14。前の詳細の字と同じ）で、それでも入らなければ TEXT_MIN のまま末尾を省く（fits が false）。
--   前より小さい字にはしない。ただし2行目（状態）は、TEXT_MIN で入らない文（英語の長い部隊名や拠点名の入る文。#448）だけ、
--   末尾を省く前に共通の口（MojiOsame.sizeOf）で JOTAI_KAGEN まで 1 ずつ縮める（日本語の状態の文は TEXT_MIN までに入るので
--   変わらない。ShosaiWaku.spec）
-- - 余裕は、タッチの配置で枠ごと縮めたときに1字ごとの幅が整数に丸まって広がる分（a4c216c の Studio の値で 5% ほど）を見込む
-- - 1行目は札を出す間だけ、名前の欄を札の左までにする。3行目は兵力を先に大きくし（20 から）、士気を入る大きさにする。
--   兵力と士気は下端にそろえて、大きさの違う字の並びの下の線を合わせる
-- - 枠の内側の左右は HUD の間隔の決まりの幅の狭い枠の余白（HudKankaku.SemaiWakuYoko）、兵力と士気の間は Retsu、
--   上下は TATE（前と同じ 6）

local HudKankaku = require("./HudKankaku")
local MojiOsame = require("./MojiOsame")

-- 文の太さ。名前・兵力・札は太字、状態と士気は本文の字
export type Futosa = "Body" | "Bold"

-- 文の幅を測る関数。measure(文, 文字の大きさ, 太さ) は、その大きさで1行に書いた文の幅（ピクセル）
export type Measure = (text: string, size: number, futosa: Futosa) -> number

-- 並べる文（ButaiJotai.Shosai の行）。jotai が nil なら2行目を出さない、fuda が nil なら札を出さない
export type Bun = {
	name: string,
	fuda: string?,
	jotai: string?,
	heisu: string,
	shiki: string,
}

-- 1つの欄の範囲と字の大きさ。fits は省かずに書けるか
export type Ran = {
	x: number,
	y: number,
	width: number,
	height: number,
	textSize: number,
	fits: boolean,
}

-- 並べ方。height は枠の高さ。fuda と jotai は出さなければ nil
export type Kumi = {
	height: number,
	butai: Ran,
	fuda: Ran?,
	jotai: Ran?,
	heiryoku: Ran,
	shiki: Ran,
}

-- 行の高さと、字の大きさの段階（大きい順）
export type Gyo = {
	height: number,
	sizes: { number },
}

local ShosaiWaku = {}

-- 枠の幅（ミニマップの一辺 Ui.Minimap.Size と同じ）と、内側の左右・上下の余白
ShosaiWaku.WIDTH = 200
ShosaiWaku.YOKO = HudKankaku.SemaiWakuYoko
ShosaiWaku.TATE = 6
-- 字の大きさの下限（前の詳細の字の Ui.TextSize.Small。TouchLayout の SHOSAI_TEXT_MIN）
ShosaiWaku.TEXT_MIN = 14
-- 2行目（状態）だけの、TEXT_MIN で入らない文を縮める下限（#448。固定札と同じ MojiOsame.KAGEN）
ShosaiWaku.JOTAI_KAGEN = MojiOsame.KAGEN

-- 行ごとの高さと字の大きさの段階。1行目（名前）・2行目（状態）・3行目（兵力）
ShosaiWaku.GYO = {
	Butai = { height = 22, sizes = { 18, 16, 14 } } :: Gyo,
	Jotai = { height = 20, sizes = { 18, 16, 14 } } :: Gyo,
	Heiryoku = { height = 22, sizes = { 20, 18, 16, 14 } } :: Gyo,
}
-- 3行目の右の士気（部隊を失った上忍は「部隊なし」）の字の大きさの段階
ShosaiWaku.SHIKI_SIZES = { 18, 16, 14 }

-- 札（苦戦・交戦終了・軍団の状態）。幅と高さ、字の大きさの段階、名前の欄との間、字の左右の余白
ShosaiWaku.FUDA = {
	width = 64,
	height = 18,
	sizes = { 16, 14 },
	gap = 4,
	yohaku = 2,
}

-- 欄に入るとみなす余裕。測った幅を FIT_RATE 倍して FIT_PAD を足す
ShosaiWaku.FIT_RATE = 1.05
ShosaiWaku.FIT_PAD = 2

-- 段の枠の高さ。通常の形（2行目を出さない段も同じ高さ）と、2行目を出さない省スペースの形
ShosaiWaku.HEIGHT = ShosaiWaku.TATE * 2
	+ ShosaiWaku.GYO.Butai.height
	+ ShosaiWaku.GYO.Jotai.height
	+ ShosaiWaku.GYO.Heiryoku.height
ShosaiWaku.HEIGHT_COMPACT = ShosaiWaku.HEIGHT - ShosaiWaku.GYO.Jotai.height
-- 上段と下段の間（ミニマップと詳細の間と同じ。TouchLayout の SHOSAI_DAN_KAN）
ShosaiWaku.DAN_KAN = HudKankaku.TonariShosai

-- 内側の幅（左右の余白を除く）
ShosaiWaku.INNER = ShosaiWaku.WIDTH - ShosaiWaku.YOKO * 2

-- 測った幅 measured の文が、幅 width の欄に入るか（余裕を見込む）
function ShosaiWaku.fitsIn(measured: number, width: number): boolean
	return measured * ShosaiWaku.FIT_RATE + ShosaiWaku.FIT_PAD <= width
end

-- 測った幅 measured の文に、余裕を見込んで取る欄の幅（切り上げ）
function ShosaiWaku.boxOf(measured: number): number
	return math.ceil(measured * ShosaiWaku.FIT_RATE + ShosaiWaku.FIT_PAD)
end

-- 文 text を幅 width の欄に入れる字の大きさ。段階 sizes（大きい順）のうち入る一番大きいもの。どれも入らなければ
-- 一番小さい段階と false（末尾を省く）
function ShosaiWaku.fitSize(
	text: string,
	width: number,
	sizes: { number },
	futosa: Futosa,
	measure: Measure
): (number, boolean)
	for _, size in sizes do
		if ShosaiWaku.fitsIn(measure(text, size, futosa), width) then
			return size, true
		end
	end
	return sizes[#sizes], false
end

-- 3行目の兵力と士気の字の大きさと、士気の欄の幅。兵力を大きい段階から試し、それぞれ士気を大きい段階から試して、
-- 兵力・Retsu・士気が内側の幅に入る最初の組。どれも入らなければ一番小さい段階どうしで、入らないほうを false にする
local function sanGyoOf(heisu: string, shiki: string, measure: Measure): (number, boolean, number, boolean, number)
	local inner = ShosaiWaku.INNER
	local retsu = HudKankaku.Retsu
	for _, heiryokuSize in ShosaiWaku.GYO.Heiryoku.sizes do
		local heiryokuBox = ShosaiWaku.boxOf(measure(heisu, heiryokuSize, "Bold"))
		for _, shikiSize in ShosaiWaku.SHIKI_SIZES do
			local shikiBox = ShosaiWaku.boxOf(measure(shiki, shikiSize, "Body"))
			if heiryokuBox + retsu + shikiBox <= inner then
				return heiryokuSize, true, shikiSize, true, shikiBox
			end
		end
	end
	-- 入らない（ありえない長さ）。士気を内側の半分までにして、兵力に残りを渡す
	local heiryokuSize = ShosaiWaku.GYO.Heiryoku.sizes[#ShosaiWaku.GYO.Heiryoku.sizes]
	local shikiSize = ShosaiWaku.SHIKI_SIZES[#ShosaiWaku.SHIKI_SIZES]
	local shikiBox = math.min(ShosaiWaku.boxOf(measure(shiki, shikiSize, "Body")), math.floor((inner - retsu) / 2))
	local heiryokuFits = ShosaiWaku.fitsIn(measure(heisu, heiryokuSize, "Bold"), inner - retsu - shikiBox)
	local shikiFits = ShosaiWaku.fitsIn(measure(shiki, shikiSize, "Body"), shikiBox)
	return heiryokuSize, heiryokuFits, shikiSize, shikiFits, shikiBox
end

-- 1段の枠の高さ。compact なら省スペースの形
function ShosaiWaku.danHeightOf(compact: boolean?): number
	return if compact then ShosaiWaku.HEIGHT_COMPACT else ShosaiWaku.HEIGHT
end

-- 2段（上段と下段と間）の高さ。compact なら省スペースの形
function ShosaiWaku.nidanHeightOf(compact: boolean?): number
	return ShosaiWaku.danHeightOf(compact) * 2 + ShosaiWaku.DAN_KAN
end

-- 下段の枠の上端（2段の枠の上端から）。上段を出さないときも同じ
function ShosaiWaku.gedanTopOf(compact: boolean?): number
	return ShosaiWaku.danHeightOf(compact) + ShosaiWaku.DAN_KAN
end

-- 詳細の1段の文 bun の並べ方。compact なら省スペースの形（2行目を出さない）。通常の形で2行目が無ければ、
-- 2行を枠の上下の真ん中に寄せる
function ShosaiWaku.kumiOf(bun: Bun, measure: Measure, compact: boolean?): Kumi
	local yoko, inner = ShosaiWaku.YOKO, ShosaiWaku.INNER
	local jotaiText = if compact then nil else bun.jotai
	local y = ShosaiWaku.TATE
	if not compact and not jotaiText then
		y += ShosaiWaku.GYO.Jotai.height / 2
	end

	-- 1行目。札を出す間は、名前の欄を札の左までにする
	local butaiGyo = ShosaiWaku.GYO.Butai
	local fuda: Ran? = nil
	local nameWidth = inner
	local fudaText = bun.fuda
	if fudaText then
		local f = ShosaiWaku.FUDA
		local size, fits = ShosaiWaku.fitSize(fudaText, f.width - f.yohaku * 2, f.sizes, "Bold", measure)
		fuda = {
			x = ShosaiWaku.WIDTH - yoko - f.width,
			y = y + (butaiGyo.height - f.height) / 2,
			width = f.width,
			height = f.height,
			textSize = size,
			fits = fits,
		}
		nameWidth = inner - f.width - f.gap
	end
	local nameSize, nameFits = ShosaiWaku.fitSize(bun.name, nameWidth, butaiGyo.sizes, "Bold", measure)
	local butai: Ran = {
		x = yoko,
		y = y,
		width = nameWidth,
		height = butaiGyo.height,
		textSize = nameSize,
		fits = nameFits,
	}
	y += butaiGyo.height

	-- 2行目
	local jotai: Ran? = nil
	if jotaiText then
		local gyo = ShosaiWaku.GYO.Jotai
		local size, fits = ShosaiWaku.fitSize(jotaiText, inner, gyo.sizes, "Body", measure)
		if not fits then
			-- TEXT_MIN でも入らない文だけ、末尾を省く前に JOTAI_KAGEN まで縮める（余裕の見込みは fitsIn と同じ）
			size, fits = MojiOsame.sizeOf(function(text: string, moji: number): number
				return measure(text, moji, "Body") * ShosaiWaku.FIT_RATE + ShosaiWaku.FIT_PAD
			end, jotaiText, inner, size - 1, ShosaiWaku.JOTAI_KAGEN)
		end
		jotai = { x = yoko, y = y, width = inner, height = gyo.height, textSize = size, fits = fits }
		y += gyo.height
	end

	-- 3行目。左に兵力、右に士気
	local heiryokuGyo = ShosaiWaku.GYO.Heiryoku
	local heiryokuSize, heiryokuFits, shikiSize, shikiFits, shikiBox = sanGyoOf(bun.heisu, bun.shiki, measure)
	local heiryoku: Ran = {
		x = yoko,
		y = y,
		width = inner - HudKankaku.Retsu - shikiBox,
		height = heiryokuGyo.height,
		textSize = heiryokuSize,
		fits = heiryokuFits,
	}
	local shiki: Ran = {
		x = ShosaiWaku.WIDTH - yoko - shikiBox,
		y = y,
		width = shikiBox,
		height = heiryokuGyo.height,
		textSize = shikiSize,
		fits = shikiFits,
	}
	return {
		height = ShosaiWaku.danHeightOf(compact),
		butai = butai,
		fuda = fuda,
		jotai = jotai,
		heiryoku = heiryoku,
		shiki = shiki,
	}
end

return ShosaiWaku
