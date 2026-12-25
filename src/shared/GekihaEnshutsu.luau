--!strict
-- 撃破の演出の判断（#182）。サーバーが決めた本人の撃破数（Player の Attribute の Gekihasu）の変化から、撃破の表示に添える
-- 加算・節目の飾りと音を決める。Roblox の API は使わない。
-- 表示はクライアントの GekihaHyoji、仮の値は Config.luau の GekihaEnshutsu 節にある。
--
-- - 撃破数の数字はいつも実数をすぐ出す（ここで決めるのは飾りだけ）。増えた分（正の差分）だけを飾りにし、Matome 秒の窓に
--   入った増加を1つの加算にまとめる。1体は小さく広げ（Punch）、2体以上は「+N」のまとまり（MatomeFull 体で MatomePunch と
--   LandingMax まで強める）
-- - 斬線の本数と数字の残像は、1 回の加算（1 つの窓）の体数だけで決める（#354。zansenOf）。1〜2 体は 1 本、OtoMatome 体以上は
--   2 本、MatomeFull 体以上は 3 本と数字の残像。続けて倒した数は数えない（窓をまたいで持ち越すものは無い）
-- - 節目は FushimeInterval ごと。FushimeStrong ごとは強め、FushimeMax ごとは最大（千人撃破）。1つの加算でいくつも越えたら
--   一番上の1件だけを出し、同じ節目は二度出さない
-- - 初めて読んだ値・減った値・同期（窓口の SetGekihasu と出撃の初期化。SYNC_ATTRIBUTE）と、止めている間（戦闘のフェーズの外・
--   イベントシーン・リザルト・出撃していない人）の増加は、加算も節目も出さずに基準にする。止めたら、まとめている途中の
--   加算も捨てる（戻ったときに古い祝賀を出さない）
-- - 節目は、画面の上寄りの墨帯のカットイン（Sumiobi・SumiobiHyoji）に出す（2026-10-22 15:37 の PM判断）。警告（isKeikoku）と
--   危機（DaiEnshutsu）の間と、墨帯を置けない画面では撃破の表示の端に縮める（katachiOf の Hashi）。端に縮めた節目は文を
--   出さず、数字の広がり・光・金の斬線・残像だけにする（#354）
-- - 撃破の表示の枠の中の並び（wakuOf・suujiOf）。数字の右に縦書きの「撃破」を寄せ、数字の右端を桁によらず動かさない。
--   琥珀の短い斜線は数字の動かない端に添える。タッチの配置も PC と同じ形で、枠の大きさだけを詰める（#221 の PM判断
--   2026-12-01。置き場所と倍率は TouchLayout.touchGekihasuOf）。縮めた画面でも「撃破」が読める下限を下回らないよう、
--   印に入る大きさまで字を上げる
-- - 演出の軽減（KEIGEN_ATTRIBUTE。Auto なら Roblox の設定のモーションの軽減）の間は、広げる・動かす・残像・閃光を抑える
--   （数は出す。節目の墨帯は薄く出し入れする）
-- - 節目の音は、祝賀・良報の短い歓声の場面 Fushime（Kanki.luau。#182 の PM判断 2026-10-31 09:24。kankiOf）。歓声の素材が無い間と
--   読み込めていない間だけ、今までの節目の音（otoOf。Config.luau の GekihaEnshutsu 節の Oto の Fushime）を鳴らす。加算の
--   まとまりの音は歓声にしない

local BattleStatus = require("./BattleStatus")
local Config = require("./Config")
local HudKankaku = require("./HudKankaku")
local Moji = require("./Moji")
local Kanki = require("./Kanki")
local TouchLayout = require("./TouchLayout")

export type Params = Config.GekihaEnshutsuSection
export type Rect = TouchLayout.Rect
export type Oto = Config.GekihaOto

-- 1つの加算（窓にまとめた増加）
export type Kasan = {
	-- まとめた増加の体数（1以上）
	count: number,
	-- 窓を閉じたときの撃破数
	value: number,
	-- 2体以上のまとまりか（「+N」を出す）
	matome: boolean,
	-- 数字を広げる倍率と、元の大きさへ着地するまでの秒数
	punch: number,
	landing: number,
	-- 数字に引く斬線の本数（1〜3）と、数字の残像を添えるか（zansenOf）
	zansen: number,
	zanzo: boolean,
}

-- 越えた節目
export type Fushime = {
	-- 節目の撃破数（FushimeInterval の倍数）
	value: number,
	-- 格。1 は FushimeInterval ごと、2 は FushimeStrong ごと（強め）、3 は FushimeMax ごと（最大）
	kaku: number,
	-- 大見出しの文
	text: string,
	-- 大見出しを出す秒数
	duration: number,
}

-- 窓を閉じたときに出す飾り
export type Flush = {
	kasan: Kasan,
	-- 越えた節目のうち一番上の1件。越えていなければ nil
	fushime: Fushime?,
}

-- 演出の軽減の決め方。On は軽減する、Off はしない、Auto は Roblox の設定（モーションの軽減）に従う
export type KeigenMode = "On" | "Off" | "Auto"

-- 節目の出し方。Midashi は墨帯に大見出しを出す、Hashi は撃破の表示の端に縮める（文は出さず、数字の飾りだけ）
export type Katachi = "Midashi" | "Hashi"

-- 撃破の表示の枠の中の並び（枠の左上からのピクセル。設計の大きさ）
export type Waku = {
	-- 枠の大きさ（縮める前のピクセル）と、数字の平常の大きさ・桁が多いときに縮める下限・縦の中心・箱の高さ
	width: number,
	height: number,
	countSize: number,
	countMinSize: number,
	countY: number,
	countHeight: number,
	-- 縦書きの「撃破」の文字の大きさと箱（朱の印）
	labelSize: number,
	label: Rect,
	-- 数字の箱の左端と右端。右端を桁によらず動かさない
	countLeft: number,
	countRight: number,
	-- 琥珀の短い斜線の中心と長さ
	kirikomiX: number,
	kirikomiY: number,
	kirikomiLength: number,
}

-- 数字の文字の大きさと、文の左端と右端（枠の中の位置）
export type Suuji = {
	size: number,
	left: number,
	right: number,
}

-- まとめている途中の加算
type Matome = {
	count: number,
	-- 窓を閉じる時刻
	closesAt: number,
}

export type State = {
	params: Params,
	-- 基準の撃破数（最後に読んだ値）。まだ読んでいないか数でなければ nil
	value: number?,
	-- 演出してよいか（戦闘のフェーズの出撃メンバーで、イベントシーンを再生していない）
	active: boolean,
	matome: Matome?,
	-- 出したか越えた一番上の節目。これ以下の節目は出さない
	fushime: number,
}

local GekihaEnshutsu = {}

-- 撃破数を加算でなく同期として読ませる印（Player の Attribute。同期した撃破数）。窓口の SetGekihasu と出撃の初期化が、
-- 撃破数を書いた後に同じ値を書く。クライアントは、印が変わったときと、撃破数が印と同じ値に変わったとき（撃破数と印の
-- どちらが先に届いても）、今の撃破数を飾りを出さずに基準にする
GekihaEnshutsu.SYNC_ATTRIBUTE = "GekihasuDoki"
-- 演出の軽減の決め方（Player の Attribute。On・Off。無ければ Auto）。窓口の SetEnshutsuKeigen が書く
GekihaEnshutsu.KEIGEN_ATTRIBUTE = "EnshutsuKeigen"

GekihaEnshutsu.keigenModes = { "On", "Off", "Auto" } :: { KeigenMode }

-- 撃破数の節目に鳴らす祝賀・良報の短い歓声の場面（Kanki.luau）
GekihaEnshutsu.KANKI_BAMEN = { "Fushime", "FushimeOo", "FushimeSen" } :: { Kanki.Bamen }

-- 撃破の表示をいつも空けておく範囲（PC の右下と、タッチの配置の左上。TouchLayout の GEKIHASU_WIDTH・GEKIHASU_HEIGHT と
-- 同じ値。枠は下の PC の形をこの範囲に収めて出す）と、飾りの数字の文字の大きさ（作るときの値）、桁が多くて枠に入らないときに
-- 数字を縮める下限
GekihaEnshutsu.WAKU_WIDTH = 240
GekihaEnshutsu.WAKU_HEIGHT = 72
GekihaEnshutsu.COUNT_SIZE = 64
GekihaEnshutsu.COUNT_MIN_SIZE = 32
-- 撃破の表示の枠と数字（#182 の本人の指定 2026-11-07。右上で大きく目立たせる。TouchLayout の PC_GEKIHASU_WIDTH・
-- PC_GEKIHASU_HEIGHT と同じ値）。「撃破」は数字の右の朱の印に縦書きで置く。タッチの配置も同じ形（#221 の PM判断 2026-12-01）
GekihaEnshutsu.PC_WAKU_WIDTH = 280
GekihaEnshutsu.PC_WAKU_HEIGHT = 96
GekihaEnshutsu.PC_COUNT_SIZE = 96
GekihaEnshutsu.PC_COUNT_HEIGHT = 96
GekihaEnshutsu.PC_COUNT_Y = 48
GekihaEnshutsu.PC_LABEL_SIZE = 30
-- 縦書きの「撃破」の、部品を作るときの文字の大きさ（資料の A の 22px。出すときの大きさは wakuOf の labelSize）
GekihaEnshutsu.LABEL_TATE_SIZE = 22
-- 琥珀の斜線の長さと中心の高さ、「撃破」の印の幅と高さ
local PC_KIRIKOMI_LENGTH = 168
local PC_KIRIKOMI_Y = 88
local PC_LABEL_WIDTH = 38
local PC_LABEL_HEIGHT = 72

-- 漢数字の 1〜9 と、位（千・百・十）
local KANJI_DIGITS = { "一", "二", "三", "四", "五", "六", "七", "八", "九" }
local KANJI_UNITS = { 1000, 100, 10 }
local KANJI_UNIT_NAMES = { "千", "百", "十" }

local function rect(x: number, y: number, width: number, height: number): Rect
	return { x = x, y = y, width = width, height = height }
end

-- 読んだ値を撃破数にする。数でない値（NaN・無限）と負の値は nil
local function valueOf(raw: unknown): number?
	if type(raw) ~= "number" or raw ~= raw or raw < 0 or raw == math.huge then
		return nil
	end
	return math.floor(raw)
end

-- n 以下で一番大きい step の倍数
local function floorTo(n: number, step: number): number
	return math.floor(n / step) * step
end

-- 撃破数の数字の文
function GekihaEnshutsu.countText(raw: unknown): string
	return tostring(valueOf(raw) or 0)
end

-- 加算のまとまりの文
function GekihaEnshutsu.kasanText(count: number): string
	return `+{count}`
end

-- 1〜9999 を漢数字にする（千・百・十の位の 1 には「一」を付けない）
local function kanjiOf(n: number): string
	local text = ""
	for index, unit in KANJI_UNITS do
		local digit = (n // unit) % 10
		if digit > 0 then
			text ..= (if digit == 1 then "" else KANJI_DIGITS[digit]) .. KANJI_UNIT_NAMES[index]
		end
	end
	local ones = n % 10
	if ones > 0 then
		text ..= KANJI_DIGITS[ones]
	end
	return text
end

-- 節目の大見出しの文。最大の格（1000ごと）は「千人撃破」「二千人撃破」「一万人撃破」のように漢数字で書き、
-- ほかは「100撃破」のように数字で書く。最大の格の数の書き方は言語で違う（英語は数字の「2000 KOs」。#392）ので、漢数字
-- （kanji）と数（value）の両方を差込に渡し、文字の表の文（Hud.Gekiha.FushimeSen）が使うほうを出す。言語では分けない
function GekihaEnshutsu.fushimeText(value: number, kaku: number): string
	if kaku >= 3 and value % 1000 == 0 and value < 100000000 then
		local man = value // 10000
		local sen = (value % 10000) // 1000
		local kanji = if man > 0 then kanjiOf(man) .. "万" else ""
		if sen > 0 then
			-- 千の位だけなら「千」、万に続くなら「一千」と書く
			kanji ..= (if sen == 1 and man == 0 then "" else KANJI_DIGITS[sen]) .. "千"
		end
		return Moji.get("Hud.Gekiha.FushimeSen", { kanji = kanji, value = value })
	end
	return Moji.get("Hud.Gekiha.Fushime", { value = value })
end

-- 節目の格。1 は FushimeInterval ごと、2 は FushimeStrong ごと、3 は FushimeMax ごと
function GekihaEnshutsu.kakuOf(value: number, params: Params?): number
	local p = params or Config.GekihaEnshutsu
	if value % p.FushimeMax == 0 then
		return 3
	elseif value % p.FushimeStrong == 0 then
		return 2
	end
	return 1
end

-- 撃破数が from（含めない）から to（含める）まで増えたときに越えた節目のうち、一番上の1件（格の高い順、同じ格なら大きい順）。
-- 越えていなければ nil
function GekihaEnshutsu.fushimeOf(from: number, to: number, params: Params?): Fushime?
	local p = params or Config.GekihaEnshutsu
	for _, step in { p.FushimeMax, p.FushimeStrong, p.FushimeInterval } do
		local top = floorTo(to, step)
		if top > from and top > 0 then
			local kaku = GekihaEnshutsu.kakuOf(top, p)
			return {
				value = top,
				kaku = kaku,
				text = GekihaEnshutsu.fushimeText(top, kaku),
				duration = p.FushimeTime[kaku],
			}
		end
	end
	return nil
end

-- 撃破の表示の枠の中の並び（縮める前のピクセル。PC もタッチの配置も同じ形）。bairitsu は枠を実際の画面で縮める倍率
-- （PC は TouchLayout.pcGekihasuOf の scale、タッチの配置は戦闘の画面の倍率 × TouchLayout.touchGekihasuOf の scale。省くと 1）。
-- 数字の右に縦書きの「撃破」を、数字の右端から HUD の間隔の決まりの Kumi だけあけて寄せる（数字と見出しを1つのまとまりに
-- 見せる）。琥珀の短い斜線は、数字の動かない端（右端）から伸ばす。「撃破」の字と、桁が多いときに数字を縮める下限は、実際の
-- 画面で読める下限（Config.luau の SmallScreen 節の MinTextSize）を下回らない大きさまで上げる（PC の倍率では変わらない。
-- 字は朱の印の箱に入る大きさまでで、箱と枠は広げない。操作ボタンに掛けない）
function GekihaEnshutsu.wakuOf(bairitsu: number?): Waku
	local s = if bairitsu and bairitsu > 0 then bairitsu else 1
	local yomeru = math.ceil(Config.SmallScreen.MinTextSize / s)
	-- 縦書きの2字が印の箱に入る一番大きい字
	local labelMax = math.floor(math.min(PC_LABEL_WIDTH, PC_LABEL_HEIGHT / 2))
	local pcWidth = GekihaEnshutsu.PC_WAKU_WIDTH
	local labelX = pcWidth - PC_LABEL_WIDTH
	local countRight = labelX - HudKankaku.Kumi
	return {
		width = pcWidth,
		height = GekihaEnshutsu.PC_WAKU_HEIGHT,
		countSize = GekihaEnshutsu.PC_COUNT_SIZE,
		countMinSize = math.min(math.max(GekihaEnshutsu.COUNT_MIN_SIZE, yomeru), GekihaEnshutsu.PC_COUNT_SIZE),
		countY = GekihaEnshutsu.PC_COUNT_Y,
		countHeight = GekihaEnshutsu.PC_COUNT_HEIGHT,
		labelSize = math.min(math.max(GekihaEnshutsu.PC_LABEL_SIZE, yomeru), labelMax),
		label = rect(labelX, GekihaEnshutsu.PC_COUNT_Y - PC_LABEL_HEIGHT / 2, PC_LABEL_WIDTH, PC_LABEL_HEIGHT),
		countLeft = 0,
		countRight = countRight,
		kirikomiX = countRight - PC_KIRIKOMI_LENGTH / 2,
		kirikomiY = PC_KIRIKOMI_Y,
		kirikomiLength = PC_KIRIKOMI_LENGTH,
	}
end

-- 撃破数の文 text の文字の大きさと、文の左端と右端。measure(文, 文字の大きさ) は文の幅（クライアントは TextService で測る）。
-- 平常は waku.countSize で、数字の箱に入らない桁数では入る大きさまで（waku.countMinSize まで）小さくする。右端を、桁に
-- よらず枠の同じ位置にする（桁が増えても枠と基準の位置を跳ねさせない）
function GekihaEnshutsu.suujiOf(text: string, waku: Waku, measure: (string, number) -> number): Suuji
	local box = waku.countRight - waku.countLeft
	local size = waku.countSize
	local full = measure(text, size)
	if full > box and full > 0 then
		size = math.max(waku.countMinSize, math.floor(size * box / full))
	end
	local width = math.min(measure(text, size), box)
	return { size = size, left = waku.countRight - width, right = waku.countRight }
end

-- 「+N」の右端の x（枠の左上から。縮める前のピクセル）の、出す位置と数字へ入る位置。数字の左端 left の上から ido だけ右へ
-- 動かす。haba は「+N」の文の幅、hidari は枠の左端から画面の左端までの幅（どちらも縮める前のピクセル）。数字が枠の左端まで
-- 伸びる桁数で、枠が画面の左に寄っている（タッチの配置の左上）ときは、文が画面の左へはみ出さないところまで右へ寄せる
function GekihaEnshutsu.kasanXOf(left: number, ido: number, haba: number, hidari: number): (number, number)
	local from = math.max(left - ido / 2, haba - hidari)
	return from, from + ido
end

-- 1 回の加算（1 つの窓）の体数 count で決める、数字に引く斬線の本数と、数字の残像を添えるか（#354 の PM判断。前は続けて
-- 倒した数の段階で決めていた）。1〜2 体は 1 本、OtoMatome 体以上は 2 本、MatomeFull 体以上は 3 本と数字の残像
function GekihaEnshutsu.zansenOf(count: number, params: Params?): (number, boolean)
	local p = params or Config.GekihaEnshutsu
	if count >= p.MatomeFull then
		return 3, true
	elseif count >= p.OtoMatome then
		return 2, false
	end
	return 1, false
end

-- count 体をまとめた加算。1体は Punch と LandingMin、2体以上はまとまりで、MatomeFull 体まで MatomePunch と LandingMax へ伸ばす。
-- 斬線の本数と残像は zansenOf
function GekihaEnshutsu.kasanOf(count: number, value: number, params: Params?): Kasan
	local p = params or Config.GekihaEnshutsu
	local zansen, zanzo = GekihaEnshutsu.zansenOf(count, p)
	if count <= 1 then
		return {
			count = count,
			value = value,
			matome = false,
			punch = p.Punch,
			landing = p.LandingMin,
			zansen = zansen,
			zanzo = zanzo,
		}
	end
	local t = math.clamp((count - 1) / math.max(p.MatomeFull - 1, 1), 0, 1)
	return {
		count = count,
		value = value,
		matome = true,
		punch = p.Punch + (p.MatomePunch - p.Punch) * t,
		landing = p.LandingMin + (p.LandingMax - p.LandingMin) * t,
		zansen = zansen,
		zanzo = zanzo,
	}
end

-- 演出の判断の状態を作る。まだ撃破数を読んでおらず、止めている
function GekihaEnshutsu.new(params: Params?): State
	return {
		params = params or Config.GekihaEnshutsu,
		value = nil,
		active = false,
		matome = nil,
		fushime = 0,
	}
end

-- 撃破数 raw を飾りを出さずに基準にする。まとめている途中の加算は捨て、raw 以下の節目は越えたことにする
function GekihaEnshutsu.sync(state: State, raw: unknown)
	local value = valueOf(raw)
	state.value = value
	state.matome = nil
	state.fushime = if value then floorTo(value, state.params.FushimeInterval) else 0
end

-- 演出してよいかを切り替える。切り替えたら、今の撃破数 raw を基準にする（止めるときは途中の加算を捨て、
-- 戻ったときは止めている間に増えた分と越えた節目を出さない）
function GekihaEnshutsu.setActive(state: State, active: boolean, raw: unknown)
	if state.active == active then
		return
	end
	state.active = active
	GekihaEnshutsu.sync(state, raw)
end

-- 時刻 now（秒）に撃破数 raw を読む。増えていれば加算の窓に入れる。新しく窓を開けたら、窓を閉じる時刻
-- （この時刻に flush を呼ぶ）を返す。初めて読んだ値・減った値・数でない値・同期の印 syncRaw（SYNC_ATTRIBUTE の値）と
-- 同じ値と、止めている間は基準にするだけ
function GekihaEnshutsu.observe(state: State, raw: unknown, now: number, syncRaw: unknown?): number?
	local value = valueOf(raw)
	local base = state.value
	local synced = value ~= nil and value ~= base and valueOf(syncRaw) == value
	if value == nil or base == nil or value < base or synced or not state.active then
		GekihaEnshutsu.sync(state, raw)
		return nil
	end
	if value == base then
		return nil
	end
	local delta = value - base
	state.value = value
	local matome = state.matome
	if matome then
		matome.count += delta
		return nil
	end
	local closesAt = now + state.params.Matome
	state.matome = { count = delta, closesAt = closesAt }
	return closesAt
end

-- 加算の窓を閉じて、出す飾りを返す。窓が無いか止めていれば nil
function GekihaEnshutsu.flush(state: State): Flush?
	local matome = state.matome
	local value = state.value
	state.matome = nil
	if not matome or not value or not state.active then
		return nil
	end
	local p = state.params
	local fushime = GekihaEnshutsu.fushimeOf(state.fushime, value, p)
	state.fushime = math.max(state.fushime, floorTo(value, p.FushimeInterval))
	return {
		kasan = GekihaEnshutsu.kasanOf(matome.count, value, p),
		fushime = fushime,
	}
end

-- 窓口に渡された文字列（on・off・auto。大文字と小文字は問わない）を演出の軽減の決め方にする。どれでもなければ nil
function GekihaEnshutsu.parseKeigenMode(text: unknown): KeigenMode?
	if type(text) ~= "string" then
		return nil
	end
	local lower = string.lower(text)
	for _, mode in GekihaEnshutsu.keigenModes do
		if string.lower(mode) == lower then
			return mode
		end
	end
	return nil
end

-- Attribute の値を演出の軽減の決め方にする。On と Off 以外（無いときを含む）は Auto
function GekihaEnshutsu.keigenModeOf(value: unknown): KeigenMode
	if value == "On" or value == "Off" then
		return value :: KeigenMode
	end
	return "Auto"
end

-- 演出を軽減するか。Attribute の値 value が On なら軽減し、Off ならしない。Auto なら reducedMotion（Roblox の設定の
-- モーションの軽減。GuiService.ReducedMotionEnabled）に従う
function GekihaEnshutsu.isKeigen(value: unknown, reducedMotion: boolean): boolean
	local mode = GekihaEnshutsu.keigenModeOf(value)
	if mode == "On" then
		return true
	elseif mode == "Off" then
		return false
	end
	return reducedMotion
end

-- 警告の間か（節目を端に縮める）。今は画面上部の戦況で残り時間を危険の赤で出している間
-- （BattleStatus.remainingEmphasis が Danger）。remaining は戦闘の残り時間（秒）。戦闘の外は nil。
-- 兵力 0 の赤は戦闘の間ずっと続くことがあるので含めない。本陣の危機の警告は、まだ画面に無い
function GekihaEnshutsu.isKeikoku(remaining: number?): boolean
	return BattleStatus.remainingEmphasis(remaining) == "Danger"
end

-- 節目の出し方。警告の間と、墨帯の置き場所が無い画面では端に縮める
function GekihaEnshutsu.katachiOf(keikoku: boolean, placed: boolean): Katachi
	return if keikoku or not placed then "Hashi" else "Midashi"
end

-- 窓の飾りに添える撃破の音と、節目の音か。節目があれば格の音（OtoMax 音まで）、なければ OtoMatome 体以上のまとまりの音
-- （MatomeFull 体以上は大きいほう）。
-- どれでもなければ鳴らさない（1〜2体は命中の音に任せる）
function GekihaEnshutsu.otoOf(flush: Flush, params: Params?): ({ Oto }, boolean)
	local p = params or Config.GekihaEnshutsu
	local fushime = flush.fushime
	if fushime then
		local list = p.Oto.Fushime[math.clamp(fushime.kaku, 1, #p.Oto.Fushime)] or {}
		return table.move(list, 1, math.min(#list, p.OtoMax), 1, {}), true
	end
	if flush.kasan.count >= p.OtoMatome then
		return { if flush.kasan.count >= p.MatomeFull then p.Oto.MatomeOo else p.Oto.Matome }, false
	end
	return {}, false
end

-- 窓の飾りに添える祝賀・良報の短い歓声の場面。節目を越えた窓（一度にいくつ越えても一番上の1件だけの窓1つ）は、格ごとの
-- KANKI_BAMEN（100ごと・500ごと・1000ごと。#638）、ほかは nil（加算のまとまりは歓声にしない）。歓声を鳴らせなかった（素材が無いか読み込めていない）ときは、
-- 呼ぶ側が otoOf の今までの節目の音を鳴らす
function GekihaEnshutsu.kankiOf(flush: Flush): Kanki.Bamen?
	local fushime = flush.fushime
	local list = GekihaEnshutsu.KANKI_BAMEN
	return if fushime then list[math.clamp(fushime.kaku, 1, #list)] else nil
end

-- 撃破の音を今鳴らしてよいか。節目の音はいつも鳴らす（鳴っているほかの撃破の音を止めて空ける）。ほかの音は、空き（free）が
-- あり、前に鳴らした時刻 lastAt から OtoInterval 秒以上たっていれば鳴らす
function GekihaEnshutsu.otoKyoka(lastAt: number?, now: number, free: number, fushime: boolean, params: Params?): boolean
	if fushime then
		return true
	end
	local p = params or Config.GekihaEnshutsu
	if free <= 0 then
		return false
	end
	return lastAt == nil or now - lastAt >= p.OtoInterval
end

return GekihaEnshutsu
