--!strict
-- 画面上部の戦況の表示（軍全体の士気・残り時間・兵力・両軍の総兵力と兵力差）で使う判断と文と、枠の中の並べ方。
-- Roblox の API は使わない。表示はクライアントの BattleStatusController、残り時間の強調のしきい値と総兵力の丸め方は
-- Config.luau の BattleStatus 節にある。
--
-- - 出すのは戦闘のフェーズの出撃メンバー（待機中でない人）だけ。イベントシーンの再生中は出さない
-- - 残り時間は「分:秒」で書く。書き方はリザルトの経過時間（ResultMessage.formatElapsed）に合わせる
-- - 残り時間の秒の端数は切り上げる。0:00 になるのは時間切れのときだけ
-- - 残り時間は TimeWarning 秒以下で注意、TimeDanger 秒以下で危険として強調する。画面に出す秒で比べる
-- - 兵力は「兵力 7」と書き、0 なら危険として強調する（次に誰かが倒れると負ける）
-- - ソロの初回死亡敗北が効いている出撃（#109。workspace の Attribute の SoloShibo）では、兵力（再出撃の残り回数）を出さず、
--   同じ場所に SOLO_SHIBO_TEXT を出す（showsHeiryoku）。旧の兵力と混ぜないよう、文に「兵力」を含めない
-- - 士気のゲージの長さは、Config.luau の Shiki 節の Min から Max までを 0 から 1 に直した割合
-- - 両軍の総兵力（#181 の帳簿の軍団の残兵力の合計。#119・#182）は、帳簿が有効な戦闘の間だけサーバーが workspace の
--   Attribute（GundanShiken・SoheiryokuMikatagun・SoheiryokuTekigun）に置く。そろっていなければ総兵力も兵力差も出さない
--   （帳簿の無い戦いに架空の値を入れない。soheiryokuOf）
-- - 窓口の SetSoheiryoku は、総兵力の試験値を帳簿と別の Attribute（SoheiryokuShikenchiMikatagun・
--   SoheiryokuShikenchiTekigun）に書く。帳簿の値がそろっていれば帳簿の値を出し（札なし）、そろっていないときだけ試験値を出して
--   「試験値」の札（SHIKENCHI_TEXT）を添える（hyojiSoheiryokuOf。帳簿の値と検証の結果を混ぜない）。札は枠の右の外側に置き、
--   枠の中の並べ方を変えない（試験値で確かめる並べ方を、帳簿の値のときと同じにする）
-- - 兵力差は味方軍 − 敵軍の兵の数の差で、「兵力差 +N」「兵力差 -N」「兵力差 0」と書く（符号の書き方は Gundan.saText と
--   同じ）。勝率や勝ち負けの見込みとしては書かない。数は Config.luau の BattleStatus 節の ManMin 以上なら「{N}万」に丸める
-- - 総兵力を出している間は、再出撃の兵力（パーティーが共有する再出撃の残り回数）を「兵力」と書かず「再出撃 残り N」と書き、
--   総兵力と取り違えさせない（ソロの初回死亡敗北の間は今までどおり SOLO_SHIBO_TEXT）
-- - 枠の中の並べ方（haichiOf）。狭い画面でも勝敗に直結する項目から残す。優先の順は、①残り時間と中央の文（ソロの文か
--   再出撃の兵力）、②両軍の総兵力、③士気、④兵力差と飾り（#182 の PM判断 10/21。BattleStatusController が描く飾りの帯と
--   切り込みは段の場所を取らないので、段を省いても残す）。総兵力がある形は、1段目に「味方軍 {総兵力}」・残り時間・
--   「{総兵力} 敵軍」を対置し（名前の札は数のすぐ外側）、2段目の中央に再出撃の兵力か
--   ソロの文、両脇に「士気」と細い士気のゲージ、3段目の中央に兵力差を出す。総兵力が無い形は、1段目に士気の太いゲージと
--   残り時間、2段目に「味方軍の士気」などの名前と中央の兵力（ソロの文）を出す。
--   タッチの配置で枠ごと縮めても文字が読める下限（Config.luau の SmallScreen 節の MinTextSize）を下回らないよう、
--   縮める倍率で割った大きさまで文字を大きくし、枠に入らない段は優先の低いものから省く（総兵力がある形は3段目の兵力差）。
--   2段も入らない画面では、1段に残り時間と中央の文だけを並べる（ichidan）。総兵力がある形の士気のゲージは「士気」の名前と
--   一緒にだけ出し、総兵力と取り違えさせない。名前の札は幅に入る一番長い書き方を選ぶ（「味方軍」→「味方」など）。
--   枠の大きさ（PANEL_WIDTH・PANEL_HEIGHT）は変えない

local Config = require("./Config")
local RemoteSchema = require("./RemoteSchema")

-- 強調の段階。None は強調しない、Warning は注意、Danger は危険
export type Emphasis = "None" | "Warning" | "Danger"

-- 士気の範囲。Config.luau の Shiki 節をそのまま渡せる
export type ShikiRange = {
	Min: number,
	Max: number,
}

local BattleStatus = {}

-- 残り時間が無いとき（戦闘のフェーズの外）に出す文
BattleStatus.NO_REMAINING = "--:--"

-- ソロの初回死亡敗北が効いている出撃で、兵力の代わりに出す文
BattleStatus.SOLO_SHIBO_TEXT = "倒れたら敗北"

-- 画面に出す残り時間の秒数。端数は切り上げる
local function shownSeconds(seconds: number): number
	-- 数でない値（NaN）は比べると偽になるので、負の値と同じく 0 秒にする
	return if seconds > 0 then math.ceil(seconds) else 0
end

-- 画面に出す兵力。端数は切り捨てる
local function shownHeiryoku(heiryoku: number): number
	-- 数でない値（NaN）は比べると偽になるので、負の値と同じく 0 にする
	return if heiryoku > 0 then math.floor(heiryoku) else 0
end

-- 戦況を出すか。phase は PartyState のフェーズ（届く前は nil）。
-- waiting は本人が出撃メンバーでないか（待機中の人と、パーティーにいない人）、playing はイベントシーンを再生しているか
function BattleStatus.isVisible(phase: RemoteSchema.Phase?, waiting: boolean, playing: boolean): boolean
	return phase == "Battle" and not waiting and not playing
end

-- 残り時間（秒）を「分:秒」で書く。分は桁をそろえず、60 分を超えても分で数える。残り時間が無ければ NO_REMAINING
function BattleStatus.formatRemaining(seconds: number?): string
	if seconds == nil then
		return BattleStatus.NO_REMAINING
	end
	local total = shownSeconds(seconds)
	return string.format("%d:%02d", total // 60, total % 60)
end

-- 残り時間の強調。残り時間が無ければ強調しない
function BattleStatus.remainingEmphasis(seconds: number?, params: Config.BattleStatusSection?): Emphasis
	if seconds == nil then
		return "None"
	end
	local p = params or Config.BattleStatus
	local shown = shownSeconds(seconds)
	if shown <= p.TimeDanger then
		return "Danger"
	elseif shown <= p.TimeWarning then
		return "Warning"
	end
	return "None"
end

-- 兵力を出すか。soloShibo はソロの初回死亡敗北が効いている出撃か（workspace の Attribute の SoloShibo が true か）。
-- 効いていれば兵力を出さず、SOLO_SHIBO_TEXT を出す
function BattleStatus.showsHeiryoku(soloShibo: boolean): boolean
	return not soloShibo
end

-- 兵力の文。兵力が無ければ（出撃していなければ）数の代わりに「-」を出す
function BattleStatus.heiryokuText(heiryoku: number?): string
	if heiryoku == nil then
		return "兵力 -"
	end
	return `兵力 {shownHeiryoku(heiryoku)}`
end

-- 兵力の強調。0 なら危険。兵力が無ければ強調しない
function BattleStatus.heiryokuEmphasis(heiryoku: number?): Emphasis
	if heiryoku == nil then
		return "None"
	end
	return if shownHeiryoku(heiryoku) > 0 then "None" else "Danger"
end

-- 士気のゲージの長さの割合（0 から 1）。range を省くと Config.luau の Shiki 節を使う。値が無ければ 0
function BattleStatus.shikiRatio(shiki: number?, range: ShikiRange?): number
	if shiki == nil then
		return 0
	end
	local r = range or Config.Shiki
	local ratio = (shiki - r.Min) / (r.Max - r.Min)
	-- 数でない値（NaN）は比べると偽になるので 0 にする
	return if ratio > 0 then math.min(ratio, 1) else 0
end

-- 帳簿（#181 の試作）が有効な戦闘の間だけ、サーバーが workspace に置く Attribute の名前。GundanShiken は true、
-- 総兵力は軍ごとの整数（その軍の全軍団の残兵力の合計）
BattleStatus.GUNDAN_SHIKEN_ATTRIBUTE = "GundanShiken"
BattleStatus.SOHEIRYOKU_ATTRIBUTES = table.freeze({
	Mikatagun = "SoheiryokuMikatagun",
	Tekigun = "SoheiryokuTekigun",
})
-- 窓口の SetSoheiryoku が総兵力の試験値を書く workspace の Attribute の名前（帳簿の Attribute とは別。帳簿の値ではない）。
-- サーバーが出撃とロビーへの帰還で消す
BattleStatus.SHIKENCHI_ATTRIBUTES = table.freeze({
	Mikatagun = "SoheiryokuShikenchiMikatagun",
	Tekigun = "SoheiryokuShikenchiTekigun",
})

-- 兵力差の文の頭
BattleStatus.SA_TEXT = "兵力差"

-- 総兵力に試験値を出している間、枠の右の外側に添える札の文
BattleStatus.SHIKENCHI_TEXT = "試験値"

-- 上部の戦況の枠の大きさ（設計の大きさのピクセル）。変えたら TouchLayout の BATTLE_STATUS_WIDTH・BATTLE_STATUS_HEIGHT も直す
BattleStatus.PANEL_WIDTH = 560
BattleStatus.PANEL_HEIGHT = 68

-- 両軍の総兵力（画面に出す 0 以上の整数）
export type Soheiryoku = {
	mikatagun: number,
	tekigun: number,
}

-- 兵力差の向き。味方軍が多ければ Mikatagun、敵軍が多ければ Tekigun、同じなら None
export type SaMuki = "Mikatagun" | "Tekigun" | "None"

-- 枠の中の項目1つ。位置と大きさは枠の左上を (0, 0) とする設計の大きさのピクセル
export type Koumoku = {
	x: number,
	y: number,
	width: number,
	height: number,
	-- 文字の大きさ（設計の大きさ）。ゲージは 0
	textSize: number,
	visible: boolean,
	-- 出す文。名前の札のように幅に合わせて書き方を選ぶ項目だけ。ほかは nil
	text: string?,
}

-- 枠の中の並べ方を決めるのに使う値
export type HaichiInput = {
	-- タッチの配置で戦況を縮める倍率（タッチの配置でなければ 1）
	scale: number,
	-- 残り時間の文（formatRemaining）
	remaining: string,
	-- 中央の文（再出撃の兵力かソロの文）
	sub: string,
	-- 両軍の総兵力。帳簿の無い戦いでは nil（試験値を出すときは試験値）
	soheiryoku: Soheiryoku?,
	-- soheiryoku が窓口の試験値か（「試験値」の札を添える）
	shikenchi: boolean?,
}

-- 枠の中の並べ方
export type Haichi = {
	-- 総兵力と兵力差を出す形か
	soheiryoku: boolean,
	remaining: Koumoku,
	-- 兵力差
	sa: Koumoku,
	-- 中央の文（再出撃の兵力かソロの文）。総兵力がある形は2段目、無い形は2段目、1段だけの画面は残り時間の右
	sub: Koumoku,
	-- 「試験値」の札。試験値の総兵力を出している間だけ、枠の右の外側（x が PANEL_WIDTH より右）に出す
	shikenchi: Koumoku,
	-- 総兵力の名前の札（「味方軍」「敵」など）と数
	mikatagunMei: Koumoku,
	tekigunMei: Koumoku,
	mikatagunKazu: Koumoku,
	tekigunKazu: Koumoku,
	-- 士気のゲージと、士気の名前（「士気」「味方軍の士気」など）
	mikatagunGauge: Koumoku,
	tekigunGauge: Koumoku,
	mikatagunShiki: Koumoku,
	tekigunShiki: Koumoku,
}

-- 枠の中の余白と間（設計の大きさのピクセル）
local SIDE_PADDING = 12 -- 枠の左右の端と、名前の札・ゲージの間
local CENTER_GAP = 10 -- 中央の列（残り時間・兵力差・中央の下の文）と両脇の間
local INNER_GAP = 6 -- 名前の札と、数・ゲージの間
local KAZU_MARGIN = 4 -- 総兵力の数の見積もりの幅に足す余裕
local CENTER_MIN = 136 -- 中央の列の一番狭い幅
local TEXT_MARGIN = 8 -- 中央の列の文の見積もりの幅に足す余裕
local ROW_PADDING = 2 -- 段の高さの、文字の大きさへの足し
local ROW_GAP = 2 -- 段と段の間（入らなければ 0 に詰める）
local GAUGE_THICK = 14 -- 総兵力が無い形の、士気の太いゲージの高さ
local GAUGE_THIN = 6 -- 総兵力がある形の、士気の細いゲージの高さ
local GAUGE_MIN = 24 -- ゲージを出す一番短い長さ
local SHIKENCHI_GAP = 6 -- 枠の右端と「試験値」の札の間
local SHIKENCHI_PADDING = 4 -- 「試験値」の札の文字の左右の余白
-- 残り時間の幅を見積もる一番長い文（99 分台まで同じ幅で、秒が進むたびに並べ直さない）
local REMAINING_WIDEST = "99:59"

-- 文字の大きさ（設計の大きさ）。読める下限を倍率で割った大きさより小さければ、そちらにする
local TEXT_SIZE = {
	Remaining = 28,
	Kazu = 26,
	Mei = 14,
	-- 総兵力がある形の2段目の中央の文（ソロの文か再出撃の兵力）と「士気」、3段目の兵力差。
	-- 勝敗に直結する中央の文を、補助の兵力差より大きく出す
	Sub = 16,
	ShikiMei = 12,
	Sa = 14,
	-- 総兵力が無い形の「味方軍の士気」と中央の下の文
	ShikiTitle = 14,
	SubLarge = 18,
	-- 「試験値」の札
	Shikenchi = 12,
}

-- 名前の札の書き方の組（味方軍の欄と敵軍の欄）。左右の両方が幅に入る一番前の組を使い、左右の書き方をそろえる
type Kumi = { string }
local MEI: { Kumi } = { { "味方軍", "敵軍" }, { "味方", "敵" } }
local SHIKI_SHORT: { Kumi } = { { "士気", "士気" } }
local SHIKI_TITLE: { Kumi } =
	{ { "味方軍の士気", "敵軍の士気" }, { "味方の士気", "敵の士気" }, { "士気", "士気" } }

-- 画面に出す数。端数は切り捨て、負の値と数でない値（NaN）は 0
local function shownCount(value: number): number
	return if value > 0 then math.floor(value) else 0
end

-- workspace の Attribute の値から、両軍の総兵力を読む。帳簿の印（GundanShiken が true）と両軍の数がそろっていなければ nil
-- （帳簿の無い戦いでは、総兵力も兵力差も出さない。架空の値を入れない）
function BattleStatus.soheiryokuOf(shiken: any, mikatagun: any, tekigun: any): Soheiryoku?
	if shiken ~= true or type(mikatagun) ~= "number" or type(tekigun) ~= "number" then
		return nil
	end
	return { mikatagun = shownCount(mikatagun), tekigun = shownCount(tekigun) }
end

-- 画面に出す総兵力と、それが窓口の試験値か。帳簿が有効な戦闘（GundanShiken が true）では帳簿の値だけを出し
-- （soheiryokuOf。試験値は混ぜない）、そうでなければ試験値（SHIKENCHI_ATTRIBUTES の両軍の数がそろっていれば）を出す。
-- どちらも無ければ nil
function BattleStatus.hyojiSoheiryokuOf(
	shiken: any,
	mikatagun: any,
	tekigun: any,
	shikenchiMikatagun: any,
	shikenchiTekigun: any
): (Soheiryoku?, boolean)
	if shiken == true then
		return BattleStatus.soheiryokuOf(shiken, mikatagun, tekigun), false
	end
	local shikenchi = BattleStatus.soheiryokuOf(true, shikenchiMikatagun, shikenchiTekigun)
	return shikenchi, shikenchi ~= nil
end

-- 兵力差。味方軍の総兵力 − 敵軍の総兵力（味方軍が多ければ正、同じなら 0）。勝率でなく兵の数の差
function BattleStatus.saOf(soheiryoku: Soheiryoku): number
	return soheiryoku.mikatagun - soheiryoku.tekigun
end

-- 兵力差の向き
function BattleStatus.saMukiOf(sa: number): SaMuki
	if sa >= 1 then
		return "Mikatagun"
	elseif sa <= -1 then
		return "Tekigun"
	end
	return "None"
end

-- 総兵力（と兵力差の大きさ）の数の文。ManMin 以上は万の位で切り捨てて「{N}万」と書く
function BattleStatus.kazuText(value: number, params: Config.BattleStatusSection?): string
	local p = params or Config.BattleStatus
	local count = shownCount(value)
	if count >= p.ManMin then
		return `{count // 10000}万`
	end
	return tostring(count)
end

-- 兵力差の文。「兵力差 +N」「兵力差 -N」「兵力差 0」。符号は ASCII の + と -（Gundan.saText と同じ書き方）で、
-- 端数は 0 の側へ切り捨てる
function BattleStatus.saText(sa: number, params: Config.BattleStatusSection?): string
	local value = if sa >= 0 then math.floor(sa) elseif sa < 0 then -math.floor(-sa) else 0
	if value > 0 then
		return `{BattleStatus.SA_TEXT} +{BattleStatus.kazuText(value, params)}`
	elseif value < 0 then
		return `{BattleStatus.SA_TEXT} -{BattleStatus.kazuText(-value, params)}`
	end
	return `{BattleStatus.SA_TEXT} 0`
end

-- 総兵力を出している間の、再出撃の兵力の文。「兵力」と書かず、総兵力と取り違えさせない
function BattleStatus.saishutsugekiText(heiryoku: number?): string
	if heiryoku == nil then
		return "再出撃 残り -"
	end
	return `再出撃 残り {shownHeiryoku(heiryoku)}`
end

-- 中央の下に出す再出撃の兵力の文。総兵力を出している間は saishutsugekiText、出していなければ heiryokuText
function BattleStatus.heiryokuLabelText(heiryoku: number?, soheiryoku: boolean): string
	return if soheiryoku then BattleStatus.saishutsugekiText(heiryoku) else BattleStatus.heiryokuText(heiryoku)
end

-- 文の幅の見積もり（設計の大きさのピクセル）。全角は文字の大きさ、半角は 0.66 倍、空白は 0.32 倍で数え、切り上げる
function BattleStatus.textWidth(text: string, size: number): number
	local em = 0
	for _, code in utf8.codes(text) do
		if code == 32 then
			em += 0.32
		elseif code < 128 then
			em += 0.66
		else
			em += 1
		end
	end
	return math.ceil(em * size)
end

local function hidden(): Koumoku
	return { x = 0, y = 0, width = 0, height = 0, textSize = 0, visible = false }
end

local function koumoku(x: number, y: number, width: number, height: number, textSize: number, text: string?): Koumoku
	return { x = x, y = y, width = width, height = height, textSize = textSize, visible = true, text = text }
end

-- 左の欄の項目を、枠の真ん中で折り返して右の欄の項目にする。text を渡すと右の欄の文にする
local function mirror(item: Koumoku, text: string?): Koumoku
	if not item.visible then
		return item
	end
	return koumoku(BattleStatus.PANEL_WIDTH - item.x - item.width, item.y, item.width, item.height, item.textSize, text)
end

-- 段の高さの並びを枠の高さの中に上下の真ん中で積み、各段の上端を返す。段の間を ROW_GAP あけて入らなければ
-- 間を詰め、それでも入らなければ nil
local function stack(heights: { number }): { number }?
	local total = 0
	for _, height in heights do
		total += height
	end
	for _, gap in { ROW_GAP, 0 } do
		local used = total + gap * (#heights - 1)
		if used <= BattleStatus.PANEL_HEIGHT then
			local ys = {}
			local y = math.floor((BattleStatus.PANEL_HEIGHT - used) / 2)
			for _, height in heights do
				table.insert(ys, y)
				y += height + gap
			end
			return ys
		end
	end
	return nil
end

-- 中央の列の文1つ（残り時間・兵力差・中央の下の文）。幅は文の見積もりに余裕を足し、CENTER_MIN より狭くしない。
-- 枠の左右の余白に入らなければ出さない
local function centerItem(text: string, size: number, y: number, height: number): Koumoku
	local width = math.max(CENTER_MIN, BattleStatus.textWidth(text, size) + TEXT_MARGIN)
	if width > BattleStatus.PANEL_WIDTH - SIDE_PADDING * 2 then
		return hidden()
	end
	return koumoku((BattleStatus.PANEL_WIDTH - width) / 2, y, width, height, size)
end

-- 書き方の組のうち、左右のどちらも幅 width に入る一番前の組。どれも入らなければ nil
local function fittingKumi(candidates: { Kumi }, size: number, width: number): Kumi?
	for _, kumi in candidates do
		if math.max(BattleStatus.textWidth(kumi[1], size), BattleStatus.textWidth(kumi[2], size)) <= width then
			return kumi
		end
	end
	return nil
end

-- 書き方の組の、左右の長いほうの幅
local function kumiWidth(kumi: Kumi, size: number): number
	return math.max(BattleStatus.textWidth(kumi[1], size), BattleStatus.textWidth(kumi[2], size))
end

-- 左の欄（味方軍）の、名前の札とゲージ。欄の右端は sideRight。名前の札は左端から、ゲージはその右から sideRight まで。
-- ゲージが GAUGE_MIN より短くなるなら名前の札を省き、それでも短ければゲージも出さない。
-- meiRequired なら、名前の札が入らないときはゲージも出さない（総兵力がある形で、名前の無いゲージを総兵力と取り違えさせない）。
-- 名前の札の組（入らなければ nil）も返す
local function shikiRow(
	candidates: { Kumi },
	size: number,
	y: number,
	height: number,
	gaugeHeight: number,
	sideRight: number,
	meiRequired: boolean
): (Koumoku, Koumoku, Kumi?)
	local kumi = fittingKumi(candidates, size, sideRight - SIDE_PADDING - INNER_GAP - GAUGE_MIN)
	if meiRequired and not kumi then
		return hidden(), hidden(), nil
	end
	local gaugeLeft = SIDE_PADDING
	local mei = hidden()
	if kumi then
		local width = kumiWidth(kumi, size)
		mei = koumoku(SIDE_PADDING, y, width, height, size, kumi[1])
		gaugeLeft = SIDE_PADDING + width + INNER_GAP
	end
	local gaugeWidth = sideRight - gaugeLeft
	if gaugeWidth < GAUGE_MIN then
		return hidden(), hidden(), nil
	end
	return mei, koumoku(gaugeLeft, y + (height - gaugeHeight) / 2, gaugeWidth, gaugeHeight, 0), kumi
end

-- 総兵力がある形の1段目の左の欄（味方軍）。数を中央の側（sideRight）へ右寄せで置き、名前の札をそのすぐ左に置く
-- （「味方軍 1200」とひとまとまりに読ませる）。名前の札は数と並べて入る一番長い書き方にし、どれも入らなければ数を
-- 読める下限の大きさまで小さくして試す
local function soheiryokuSide(
	kazu: string,
	kazuSize: number,
	floorSize: number,
	meiSize: number,
	y: number,
	height: number,
	sideRight: number
): (Koumoku, Koumoku, Kumi?)
	for _, size in { kazuSize, math.max(floorSize, TEXT_SIZE.Mei) } do
		local kazuWidth = BattleStatus.textWidth(kazu, size) + KAZU_MARGIN
		local kumi = fittingKumi(MEI, meiSize, sideRight - SIDE_PADDING - INNER_GAP - kazuWidth)
		if kumi then
			local meiWidth = kumiWidth(kumi, meiSize)
			local kazuLeft = sideRight - kazuWidth
			return koumoku(kazuLeft - INNER_GAP - meiWidth, y, meiWidth, height, meiSize, kumi[1]),
				koumoku(kazuLeft, y, kazuWidth, height, size),
				kumi
		end
	end
	-- 名前の札が入らなければ数だけ（数も入らない幅なら出さない）
	local kazuWidth = BattleStatus.textWidth(kazu, kazuSize)
	if kazuWidth > sideRight - SIDE_PADDING then
		return hidden(), hidden(), nil
	end
	return hidden(), koumoku(SIDE_PADDING, y, sideRight - SIDE_PADDING, height, kazuSize), nil
end

-- 2段が入らない画面の並べ方。勝敗に直結する残り時間と中央の文（ソロの文か再出撃の兵力）だけを1段に並べ、まとめて枠の
-- 真ん中に置く（総兵力・士気・兵力差は出さない）。並べて入らなければ残り時間だけ（それほど小さい画面は想定しない）
local function ichidan(
	result: Haichi,
	remainingText: string,
	remainingSize: number,
	sub: string,
	subSize: number
): Haichi
	local height = math.max(remainingSize, subSize) + ROW_PADDING
	if height > BattleStatus.PANEL_HEIGHT then
		return result
	end
	local y = math.floor((BattleStatus.PANEL_HEIGHT - height) / 2)
	local remainingWidth = BattleStatus.textWidth(remainingText, remainingSize) + TEXT_MARGIN
	local subWidth = BattleStatus.textWidth(sub, subSize) + TEXT_MARGIN
	local total = remainingWidth + CENTER_GAP + subWidth
	if total > BattleStatus.PANEL_WIDTH - SIDE_PADDING * 2 then
		result.remaining = centerItem(remainingText, remainingSize, y, height)
		return result
	end
	local left = (BattleStatus.PANEL_WIDTH - total) / 2
	result.remaining = koumoku(left, y, remainingWidth, height, remainingSize)
	result.sub = koumoku(left + remainingWidth + CENTER_GAP, y, subWidth, height, subSize)
	return result
end

-- 「試験値」の札。枠の右の外側に、枠の上端にそろえて置く（枠の中の並べ方は変えない）。size は文字の大きさ
local function shikenchiFuda(size: number): Koumoku
	return koumoku(
		BattleStatus.PANEL_WIDTH + SHIKENCHI_GAP,
		0,
		BattleStatus.textWidth(BattleStatus.SHIKENCHI_TEXT, size) + SHIKENCHI_PADDING * 2,
		size + ROW_PADDING * 2,
		size,
		BattleStatus.SHIKENCHI_TEXT
	)
end

-- 枠の中の並べ方。総兵力がある形と無い形で段の組み方を変え、文字は読める下限を倍率で割った大きさより小さくしない。
-- 入らない段は優先の低いものから省き（総兵力がある形は3段目の兵力差）、2段も入らなければ ichidan
function BattleStatus.haichiOf(input: HaichiInput, params: Config.SmallScreenSection?): Haichi
	local minTextSize = (params or Config.SmallScreen).MinTextSize
	local scale = if input.scale > 0 then math.min(input.scale, 1) else 1
	-- 縮めた画面で MinTextSize になる設計の大きさ（誤差で 1 大きくならないよう、わずかに引いてから切り上げる）
	local floorSize = math.ceil(minTextSize / scale - 1e-6)
	local function sizeOf(base: number): number
		return math.max(base, floorSize)
	end
	local result: Haichi = {
		soheiryoku = input.soheiryoku ~= nil,
		remaining = hidden(),
		sa = hidden(),
		sub = hidden(),
		shikenchi = hidden(),
		mikatagunMei = hidden(),
		tekigunMei = hidden(),
		mikatagunKazu = hidden(),
		tekigunKazu = hidden(),
		mikatagunGauge = hidden(),
		tekigunGauge = hidden(),
		mikatagunShiki = hidden(),
		tekigunShiki = hidden(),
	}
	local remainingSize = sizeOf(TEXT_SIZE.Remaining)
	local remainingText = if BattleStatus.textWidth(input.remaining, remainingSize)
			> BattleStatus.textWidth(REMAINING_WIDEST, remainingSize)
		then input.remaining
		else REMAINING_WIDEST
	local soheiryoku = input.soheiryoku
	if soheiryoku then
		local kazuSize = sizeOf(TEXT_SIZE.Kazu)
		local meiSize = sizeOf(TEXT_SIZE.Mei)
		local subSize = sizeOf(TEXT_SIZE.Sub)
		local shikiSize = sizeOf(TEXT_SIZE.ShikiMei)
		local saSize = sizeOf(TEXT_SIZE.Sa)
		-- 1段目は総兵力と残り時間、2段目は中央の文と士気、3段目は兵力差
		local heights = {
			math.max(remainingSize, kazuSize) + ROW_PADDING,
			math.max(subSize, shikiSize, GAUGE_THIN) + ROW_PADDING,
			saSize + ROW_PADDING,
		}
		-- 入らなければ、優先の低い兵力差の段から省く。2段も入らなければ残り時間と中央の文だけを1段に並べる
		local ys = stack(heights)
		if ys == nil then
			table.remove(heights)
			ys = stack(heights)
		end
		if ys == nil then
			return ichidan(result, remainingText, remainingSize, input.sub, subSize)
		end
		local rows = ys :: { number }
		result.remaining = centerItem(remainingText, remainingSize, rows[1], heights[1])
		local mikata = BattleStatus.kazuText(soheiryoku.mikatagun)
		local teki = BattleStatus.kazuText(soheiryoku.tekigun)
		-- 左右の数の大きさをそろえるため、長いほうの数で並べ方を決める
		local wider = if BattleStatus.textWidth(teki, kazuSize) > BattleStatus.textWidth(mikata, kazuSize)
			then teki
			else mikata
		local sideRight = (BattleStatus.PANEL_WIDTH - result.remaining.width) / 2 - CENTER_GAP
		local mei, kazu, meiKumi = soheiryokuSide(wider, kazuSize, floorSize, meiSize, rows[1], heights[1], sideRight)
		result.mikatagunMei = mei
		result.mikatagunKazu = kazu
		result.tekigunMei = mirror(mei, if meiKumi then meiKumi[2] else nil)
		result.tekigunKazu = mirror(kazu)
		-- 2段目の中央にソロの文か再出撃の兵力、両脇に「士気」と細いゲージ（名前の札と一緒にだけ出す）
		result.sub = centerItem(input.sub, subSize, rows[2], heights[2])
		local subWidth = if result.sub.visible then result.sub.width else CENTER_MIN
		local shiki, gauge, shikiKumi = shikiRow(
			SHIKI_SHORT,
			shikiSize,
			rows[2],
			heights[2],
			GAUGE_THIN,
			(BattleStatus.PANEL_WIDTH - subWidth) / 2 - CENTER_GAP,
			true
		)
		result.mikatagunShiki = shiki
		result.tekigunShiki = mirror(shiki, if shikiKumi then shikiKumi[2] else nil)
		result.mikatagunGauge = gauge
		result.tekigunGauge = mirror(gauge)
		if rows[3] then
			local saText = BattleStatus.saText(BattleStatus.saOf(soheiryoku))
			result.sa = centerItem(saText, saSize, rows[3], heights[3])
		end
		-- 試験値の総兵力を出している間だけ、札を添える（総兵力を出せない画面では、試験値も札も出さない）
		if input.shikenchi and result.mikatagunKazu.visible then
			result.shikenchi = shikenchiFuda(sizeOf(TEXT_SIZE.Shikenchi))
		end
		return result
	end
	local subSize = sizeOf(TEXT_SIZE.SubLarge)
	local titleSize = sizeOf(TEXT_SIZE.ShikiTitle)
	local heights = {
		math.max(remainingSize + ROW_PADDING, GAUGE_THICK),
		math.max(subSize, titleSize) + ROW_PADDING,
	}
	-- 2段が入らなければ、残り時間と中央の文だけを1段に並べる（中央の文の段を省かない）
	local ys = stack(heights)
	if ys == nil then
		return ichidan(result, remainingText, remainingSize, input.sub, subSize)
	end
	local rows = ys :: { number }
	result.remaining = centerItem(remainingText, remainingSize, rows[1], heights[1])
	local _, gauge = shikiRow(
		{},
		0,
		rows[1],
		heights[1],
		GAUGE_THICK,
		(BattleStatus.PANEL_WIDTH - result.remaining.width) / 2 - CENTER_GAP,
		false
	)
	result.mikatagunGauge = gauge
	result.tekigunGauge = mirror(gauge)
	result.sub = centerItem(input.sub, subSize, rows[2], heights[2])
	local subWidth = if result.sub.visible then result.sub.width else CENTER_MIN
	local sideRight = (BattleStatus.PANEL_WIDTH - subWidth) / 2 - CENTER_GAP
	local kumi = fittingKumi(SHIKI_TITLE, titleSize, sideRight - SIDE_PADDING)
	if kumi then
		local title = koumoku(SIDE_PADDING, rows[2], sideRight - SIDE_PADDING, heights[2], titleSize, kumi[1])
		result.mikatagunShiki = title
		result.tekigunShiki = mirror(title, kumi[2])
	end
	return result
end

return BattleStatus
