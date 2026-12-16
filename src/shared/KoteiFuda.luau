--!strict
-- 中にいる拠点の固定札（#180。クライアントの LabelSentakuController）の中の並べ方（#182）。Roblox の API は使わない。
-- 文の幅は呼ぶ側が測る（measure(文, 文字の大きさ)。クライアントは TextService で、Lune のテストは BattleStatus.textWidth の
-- 見積もりで測る）。位置と大きさは固定札の枠の左上からのピクセル（タッチの配置で UIScale で縮める前の大きさ）。
--
-- - 形は通常の固定札（TSUJO）と省スペース版（COMPACT。#180 の PM判断 10/20）。枠の大きさは TouchLayout.luau の
--   KOTEI_FUDA_WIDTH・KOTEI_FUDA_HEIGHT・KOTEI_COMPACT_WIDTH・KOTEI_COMPACT_HEIGHT と同じで、置き場所の計算は変えない
--   （#180 の PM判断。固定札の置き場所を動かさない）
-- - 拠点の状態（孤立・兵糧庫）は2行目の文に足さず、1行目の右端に枠付きの小さい札（状態の札）で出す（#182 の PM判断
--   2026-10-22 09:45 の「苦戦/孤立の原案 3 状態を見て、通常画面との差が効くように磨く」。本人提供の資料の A「墨斬り」の
--   固定札は、名前の行の右端に「孤立」「兵糧庫」の枠付きの札を出す）。札は孤立 → 兵糧庫の順に左から並べ、最後の札の縁を
--   1行目の右端にそろえる。名前は左にそろえ、札の縁から nameGap（通常の形は Kumi、省スペース版は Dan）あけた左の欄に入る
--   一番大きい文字（titleMax から MOJI まで）にし、MOJI でも入らなければ末尾を省く（拠点 ID を添える確認用の長い名前など）。
--   名前の欄が NAME_MIN より狭くなるなら、後ろの札から省く（孤立と兵糧庫は同時にならない。兵糧庫は兵站線が切れても孤立しない
--   拠点）。札の内側の左右の余白（fudaPaddingX）は、通常の形を見本の 5 に近い 4、省スペース版を 2 にし、一番長い名前
--   （峠のふもと）と兵糧庫の札を 14 ピクセルで並べる
-- - 通常の固定札の2行目は、見本と同じく「耐久」＋ゲージ＋数の1行にする。左に軍の名前と「耐久」、右端に今の耐久と上限の数、
--   その間を Kumi ずつあけて耐久のゲージ（GAUGE_HEIGHT の細い線）を置く。数の欄は「上限/上限」の幅を取り（右にそろえる）、
--   耐久が減って桁が減ってもゲージの長さと位置を動かさない。ゲージが GAUGE_MIN より短くなるなら出さない
-- - 省スペース版の2行目は、軍の名前・耐久・数の1行の文のまま（ゲージは入らないので出さない。#182 の 10/22 朝の決まり）
-- - 文字は、名前と状態の札と通常の固定札の2行目を MOJI（14）以上にする。タッチの配置で読める下限で止めた倍率（TouchLayout の
--   KOTEI_FUDA_TEXT_MIN）で縮めても 12 ピクセル（SmallScreen 節の MinTextSize）を下回らない。省スペース版の2行目は、
--   入らなければ MinTextSize まで縮める（前の TextScaled の下限と同じ）。それでも入らない文（英語の
--   「Allied Durability 120/120」。#424）だけ、KAGEN まで縮める。名前も、MOJI で入らない文（英語の「Alliance Main Camp」。
--   #448）だけ、末尾を省く前に KAGEN まで縮める（日本語の名前は MOJI で、2行目は MinTextSize までに入るので変わらない。
--   KoteiFuda.spec）。縮め方は共通の口（MojiOsame.sizeOf。入る文は縮めない）
-- - 状態の札の縁（UIStroke）は札の外側に FUCHI だけ出るので、縁も1行目と内側の余白の中に収め、札どうしの縁の間を Dan あける

local Config = require("./Config")
local Hikei = require("./Hikei")
local HudKankaku = require("./HudKankaku")
local LabelSentaku = require("./LabelSentaku")
local Moji = require("./Moji")
local MojiOsame = require("./MojiOsame")

export type Rect = {
	x: number,
	y: number,
	width: number,
	height: number,
}

-- 文の幅を測る関数。measure(文, 文字の大きさ) は、その大きさで1行に書いた文の幅（ピクセル）
export type Measure = (string, number) -> number

-- 固定札の形の寸法。内側の左右と上の余白、1行目と2行目の高さ、行の間、1行目の文字の上限、名前と状態の札の間、
-- 状態の札の内側の左右の余白
export type Katachi = {
	width: number,
	height: number,
	paddingX: number,
	paddingY: number,
	titleHeight: number,
	detailHeight: number,
	dan: number,
	titleMax: number,
	nameGap: number,
	fudaPaddingX: number,
}

-- 状態の札の種類（閉じた拠点・孤立・兵糧庫）と、札に書く文
export type JotaiKind = "Tojita" | "Koritsu" | "Hyoroko"
export type Jotai = {
	kind: JotaiKind,
	moji: string,
}

-- 並べる中身。title は1行目の名前、jotai は状態の札（jotaiOf）、midashi は2行目の軍の名前と「耐久」、gun は軍の名前だけ
-- （英語の省スペース版の2行目。compactBunOf）、suuji は今の耐久と上限の数、suujiHaba は数の欄の幅を取る数（「上限/上限」）
export type Input = {
	title: string,
	jotai: { Jotai },
	midashi: string,
	gun: string,
	suuji: string,
	suujiHaba: string,
}

-- 状態の札1枚の範囲（縁を含まない）
export type FudaKumi = {
	kind: JotaiKind,
	moji: string,
	rect: Rect,
}

-- 並べ方。detailFull は2行目の文に数も入れるか（省スペース版）。gauge と suuji は通常の固定札の2行目のゲージと数の欄
-- （出さなければ nil）。titleFits は名前を省かずに書けるか、detailFits は2行目が読める下限の大きさで入るか
export type Kumi = {
	compact: boolean,
	width: number,
	height: number,
	title: Rect,
	titleSize: number,
	titleFits: boolean,
	fuda: { FudaKumi },
	detail: Rect,
	detailSize: number,
	detailFull: boolean,
	detailFits: boolean,
	gauge: Rect?,
	suuji: Rect?,
}

local KoteiFuda = {}

-- 通常の固定札（200×50）。上の余白 4、1行目 20、行の間 4、2行目 18、下の余白 4
KoteiFuda.TSUJO = {
	width = 200,
	height = 50,
	paddingX = 8,
	paddingY = 4,
	titleHeight = 20,
	detailHeight = 18,
	dan = HudKankaku.Dan,
	titleMax = 18,
	nameGap = HudKankaku.Kumi,
	fudaPaddingX = 4,
} :: Katachi

-- 省スペース版（132×38）。上の余白 2、1行目 18、2行目 16、下の余白 2
KoteiFuda.COMPACT = {
	width = 132,
	height = 38,
	paddingX = 4,
	paddingY = 2,
	titleHeight = 18,
	detailHeight = 16,
	dan = 0,
	titleMax = 16,
	nameGap = HudKankaku.Dan,
	fudaPaddingX = 2,
} :: Katachi

-- 名前の下限と、状態の札と通常の固定札の2行目の文字の大きさ（Ui.TextSize.Small。TouchLayout の KOTEI_FUDA_TEXT_MIN）
KoteiFuda.MOJI = 14
-- 状態の札の外側の縁の太さ
KoteiFuda.FUCHI = 1
-- 名前と省スペース版の2行目の文字の下限（#424・#448。1 ずつ下げて、入る一番大きい文字にする。名前は MOJI、2行目は
-- MinTextSize の 12 までに入る日本語の文は変わらない。入らない長い文だけ、ここまで縮める。これでも入らなければ、名前は末尾を省き、
-- 2行目はこの大きさのままはみ出す。英語の拠点の名前と2行目がこの大きさで入ることは KoteiFuda.spec で見張る）
KoteiFuda.KAGEN = MojiOsame.KAGEN
-- 名前の欄の下限（MOJI の2字分）。これより狭くなるなら後ろの札から省く
KoteiFuda.NAME_MIN = 28
-- 通常の固定札の2行目の耐久のゲージの太さ（見本の 5）と、出す下限の長さ
KoteiFuda.GAUGE_HEIGHT = 5
KoteiFuda.GAUGE_MIN = 40

-- 拠点の状態の札。閉じていれば閉（配置の tojiru）、孤立していれば孤立、兵糧庫（兵站線が切れても孤立しない拠点）なら兵糧庫を、
-- この順に返す。
-- 文は名札の2行目の「孤立」（LabelSentaku.kyotenDetailParts）と、秘計の兵糧庫の名前（Hikei.luau）をそのまま使う
function KoteiFuda.jotaiOf(parts: LabelSentaku.KyotenDetailParts, hyoroko: boolean): { Jotai }
	local list: { Jotai } = {}
	if parts.tojita then
		table.insert(list, { kind = "Tojita", moji = parts.tojitaMoji })
	end
	if parts.koritsu then
		table.insert(list, { kind = "Koritsu", moji = parts.koritsuMoji })
	end
	if hyoroko then
		table.insert(list, { kind = "Hyoroko", moji = Hikei.nameOf("Hyoroko") })
	end
	return list
end

-- 2行目の軍の名前 gun と「耐久」midashi の並び（文字の表の KoteiFuda.Midashi。固定札は色を付けた文を渡す。#392）
function KoteiFuda.midashiOf(gun: string, midashi: string): string
	return Moji.get("KoteiFuda.Midashi", { gun = gun, midashi = midashi })
end

-- 省スペース版の2行目の、軍の名前と耐久 midashi と数 suuji の並び（文字の表の KoteiFuda.CompactDetail）。gun は軍の名前だけ。
-- 英語の文は「耐久」の見出しを省いて gun と数だけにする（#448。PM判断 2026-10-22 13:45 の「長い見出しを先に短く」の仮案。
-- 「Enemy Durability 200/200」は下限 KAGEN でも入らない見込み）。日本語の文は今までどおり midashi と数
function KoteiFuda.compactBunOf(midashi: string, suuji: string, gun: string): string
	return Moji.get("KoteiFuda.CompactDetail", { midashi = midashi, suuji = suuji, gun = gun })
end

-- 拠点の名札と同じ部分（LabelSentaku.kyotenDetailParts）から、固定札に並べる中身を作る
function KoteiFuda.inputOf(title: string, parts: LabelSentaku.KyotenDetailParts, hyoroko: boolean): Input
	return {
		title = title,
		jotai = KoteiFuda.jotaiOf(parts, hyoroko),
		midashi = KoteiFuda.midashiOf(parts.gun, parts.taikyuMidashi),
		gun = parts.gun,
		suuji = `{parts.taikyu}/{parts.maxTaikyu}`,
		suujiHaba = `{parts.maxTaikyu}/{parts.maxTaikyu}`,
	}
end

-- 省スペース版の2行目の文（軍の名前・耐久・数の1行）
function KoteiFuda.compactDetailOf(input: Input): string
	return KoteiFuda.compactBunOf(input.midashi, input.suuji, input.gun)
end

local function rect(x: number, y: number, width: number, height: number): Rect
	return { x = x, y = y, width = width, height = height }
end

-- 文の欄の幅（測った幅を切り上げる）
local function habaOf(measure: Measure, text: string, size: number): number
	return math.ceil(measure(text, size))
end

-- 状態の札の幅（縁を含まない）
local function fudaWidthOf(measure: Measure, moji: string, k: Katachi): number
	return habaOf(measure, moji, KoteiFuda.MOJI) + k.fudaPaddingX * 2
end

-- 固定札の中の並べ方。compact なら省スペース版。measure は文の幅を測る関数
function KoteiFuda.kumiOf(input: Input, compact: boolean, measure: Measure): Kumi
	local k = if compact then KoteiFuda.COMPACT else KoteiFuda.TSUJO
	local fuchi = KoteiFuda.FUCHI
	local left = k.paddingX
	local right = k.width - k.paddingX
	local inner = right - left

	-- 1行目。状態の札を右端から左へ置き、残りを名前の欄にする。名前の欄が狭すぎれば後ろの札から省く
	local jotai = table.clone(input.jotai)
	local widths: { number } = {}
	local nameRight = right
	while true do
		table.clear(widths)
		local x = right - fuchi
		for index = #jotai, 1, -1 do
			local width = fudaWidthOf(measure, jotai[index].moji, k)
			widths[index] = width
			x -= width
			if index > 1 then
				x -= HudKankaku.Dan + fuchi * 2
			end
		end
		nameRight = if #jotai > 0 then x - fuchi - k.nameGap else right
		if #jotai == 0 or nameRight - left >= KoteiFuda.NAME_MIN then
			break
		end
		table.remove(jotai)
	end
	local fudaHeight = k.titleHeight - fuchi * 2
	local fudaY = k.paddingY + fuchi
	local fuda: { FudaKumi } = {}
	local x = right - fuchi
	for index = #jotai, 1, -1 do
		x -= widths[index]
		table.insert(
			fuda,
			1,
			{ kind = jotai[index].kind, moji = jotai[index].moji, rect = rect(x, fudaY, widths[index], fudaHeight) }
		)
		x -= HudKankaku.Dan + fuchi * 2
	end
	local nameWidth = nameRight - left
	local titleSize, titleFits = MojiOsame.sizeOf(measure, input.title, nameWidth, k.titleMax, KoteiFuda.MOJI)
	if not titleFits then
		titleSize, titleFits = MojiOsame.sizeOf(measure, input.title, nameWidth, KoteiFuda.MOJI - 1, KoteiFuda.KAGEN)
	end

	-- 2行目
	local detailY = k.paddingY + k.titleHeight + k.dan
	local minText = Config.SmallScreen.MinTextSize
	if compact then
		-- 入る文は今までの大きさ（MOJI から MinTextSize までに入る一番大きい文字）のまま。入らない文だけ KAGEN まで
		local size, fits = MojiOsame.sizeOf(
			measure,
			KoteiFuda.compactDetailOf(input),
			inner,
			KoteiFuda.MOJI,
			math.min(minText, KoteiFuda.KAGEN)
		)
		return {
			compact = true,
			width = k.width,
			height = k.height,
			title = rect(left, k.paddingY, nameWidth, k.titleHeight),
			titleSize = titleSize,
			titleFits = titleFits,
			fuda = fuda,
			detail = rect(left, detailY, inner, k.detailHeight),
			detailSize = size,
			detailFull = true,
			detailFits = fits,
			gauge = nil,
			suuji = nil,
		}
	end

	-- 通常の固定札。読める大きさで、軍の名前と「耐久」・Kumi・数の欄が入る一番大きい文字にし、間が GAUGE_MIN と両側の
	-- Kumi より広ければゲージを置く
	local size = KoteiFuda.MOJI
	local midashiWidth, suujiWidth = 0, 0
	local fits = false
	for candidate = KoteiFuda.MOJI, minText, -1 do
		size = candidate
		midashiWidth = habaOf(measure, input.midashi, size)
		suujiWidth = math.max(habaOf(measure, input.suujiHaba, size), habaOf(measure, input.suuji, size))
		if midashiWidth + HudKankaku.Kumi + suujiWidth <= inner then
			fits = true
			break
		end
	end
	if not fits then
		-- 読める下限でも入らなければ、数の欄を残して軍の名前と「耐久」の欄を詰める（末尾を省く）
		midashiWidth = math.max(inner - HudKankaku.Kumi - suujiWidth, 0)
	end
	local suujiX = right - suujiWidth
	local gaugeLeft = left + midashiWidth + HudKankaku.Kumi
	local gaugeRight = suujiX - HudKankaku.Kumi
	local gauge: Rect? = nil
	if fits and size == KoteiFuda.MOJI and gaugeRight - gaugeLeft >= KoteiFuda.GAUGE_MIN then
		local gaugeY = detailY + math.floor((k.detailHeight - KoteiFuda.GAUGE_HEIGHT) / 2)
		gauge = rect(gaugeLeft, gaugeY, gaugeRight - gaugeLeft, KoteiFuda.GAUGE_HEIGHT)
	end
	return {
		compact = false,
		width = k.width,
		height = k.height,
		title = rect(left, k.paddingY, nameWidth, k.titleHeight),
		titleSize = titleSize,
		titleFits = titleFits,
		fuda = fuda,
		detail = rect(left, detailY, midashiWidth, k.detailHeight),
		detailSize = size,
		detailFull = false,
		detailFits = fits,
		gauge = gauge,
		suuji = rect(suujiX, detailY, suujiWidth, k.detailHeight),
	}
end

return KoteiFuda
