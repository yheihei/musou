--!strict
-- 戦闘中の台詞の置き場所: 左下の大きな立ち絵（背景抜きの顔）と、その右下に重なる細い会話帯。Roblox の API は使わない。
-- #515（本人 2026-12-11「顔が見にくくてキャラが立たない」「会話ウィンドウ細くし、顔は少しだけ左に」）。
--
-- - 立ち絵は一辺 KaoWariai × 画面の高さの正方形。下端は左下の体力の枠の上端（再出撃の保護の表示を出している間は lift だけ上）、
--   左へ HamidashiWariai × 画面の高さだけ画面の外へはみ出す
-- - 帯は立ち絵の右下に重なる（立ち絵の右端から KasaneWariai × 一辺だけ内側が左端）。下端は体力の枠の上端の Aida 上。
--   幅は画面の高さの HabaWariai 倍（KaiwaObi 節の HabaMin〜HabaMax に収める）。右の端と、帯の高さに掛かる右下の部品はよける。
--   幅 HabaMin が入らない画面だけ、立ち絵を KaoSemaiWariai まで縮めて帯を左へ寄せる
-- - 話者の顔の種類で帯の左端が変わる: Tachie は立ち絵の右下、Kao（立ち絵の登録の無い話者）は体力の枠の左端にそろえて帯の中に
--   今の四角い顔（文字の KaiwaObi.KaoBai 倍）、Nashi（顔の無い話者）は体力の枠の左端
-- - 本文の文字と行数の上限は KaiwaObi 節と同じ（MojiWariai・MojiMin・MojiMax・GyoMax）。帯の中は 左の余白・顔・名前・本文
-- - 値は Config.luau の KaiwaTachie 節。材料は KaiwaObi.Input（PC は実際の窓、タッチの配置は KaiwaObi.touchInputOf）

local Config = require("./Config")
local KaiwaObi = require("./KaiwaObi")

local KaiwaTachie = {}

export type Kao = "Tachie" | "Kao" | "Nashi"

export type Okiba = {
	-- 立ち絵の左端・下端・一辺（Tachie でなければ一辺 0）
	tachieX: number,
	tachieShita: number,
	tachie: number,
	-- 帯の左端・幅・下端
	x: number,
	width: number,
	shita: number,
	-- 本文と名前の文字の大きさ、帯の中の四角い顔の一辺（Kao でなければ 0）
	moji: number,
	namae: number,
	kao: number,
	-- 帯の中の左右の余白、顔と名前・名前と本文の間
	yoko: number,
	aida: number,
	-- 本文の上下の余白、行数の上限と、その行数のときの帯の高さの見積もり
	tate: number,
	gyoMax: number,
	takasaMax: number,
}

-- 本文の 1 行の高さの、文字の大きさに対する割合の見積もり（実際の高さは呼ぶ側が測る）
local GYO_MITSUMORI = 1.25

-- 今の画面の置き場所。kao は話者の顔の種類。帯を置けない画面と、Tsukau で使わない端末の種類は nil（呼ぶ側は今までの
-- 足元の帯 KaiwaObi に落とす）
function KaiwaTachie.okibaOf(
	input: KaiwaObi.Input,
	kao: Kao,
	params: Config.KaiwaTachieSection?,
	obiParams: Config.KaiwaObiSection?
): Okiba?
	local p = params or Config.KaiwaTachie
	local o = obiParams or Config.KaiwaObi
	-- 使わない端末の種類は置かない（呼ぶ側が足元の帯へ落とす。#518）
	if input.tanmatsu and not p.Tsukau[input.tanmatsu] then
		return nil
	end
	local h = input.height
	local moji = math.clamp(math.round(h * o.MojiWariai), o.MojiMin, o.MojiMax)
	local namae = math.min(math.max(math.round(moji * o.NamaeBai), o.NamaeMin), moji)
	local shikaku = if kao == "Kao" then math.round(moji * o.KaoBai) else 0
	local tate = math.ceil(moji * p.TateYohakuBai)
	local takasaMax = math.max(shikaku, math.ceil(moji * GYO_MITSUMORI * o.GyoMax) + 2 * tate)
	local lift = math.max(input.lift or 0, 0)
	local tachieShita = input.tairyoku.y - lift
	local shita = tachieShita - p.Aida
	if shita - takasaMax < 0 then
		return nil
	end
	-- 帯の右の限り（画面の右端は体力の枠と同じだけあける。帯の高さに掛かる右下の部品はよける）
	local migi = input.width - input.tairyoku.x
	for _, r in input.yokeru do
		if
			r.y < shita + p.Aida
			and r.y + r.height > shita - takasaMax - p.Aida
			and r.x + r.width / 2 >= input.width / 2
		then
			migi = math.min(migi, r.x - p.Aida)
		end
	end
	local nozomi = math.clamp(math.round(h * p.HabaWariai), o.HabaMin, o.HabaMax)
	local function hidariOf(wariai: number): (number, number, number)
		local ippen = math.round(h * wariai)
		local tachieX = -math.round(h * p.HamidashiWariai)
		local x = if kao == "Tachie" then tachieX + ippen - math.round(ippen * p.KasaneWariai) else input.tairyoku.x
		return ippen, tachieX, x
	end
	local ippen, tachieX, x = hidariOf(p.KaoWariai)
	if kao == "Tachie" and migi - x < o.HabaMin then
		ippen, tachieX, x = hidariOf(p.KaoSemaiWariai)
	end
	local width = math.floor(math.min(nozomi, migi - x))
	if width < o.HabaMin then
		return nil
	end
	return {
		tachieX = tachieX,
		tachieShita = tachieShita,
		tachie = if kao == "Tachie" then ippen else 0,
		x = x,
		width = width,
		shita = shita,
		moji = moji,
		namae = namae,
		kao = shikaku,
		yoko = math.ceil(moji * p.YokoYohakuBai),
		aida = o.NakaAida,
		tate = tate,
		gyoMax = o.GyoMax,
		takasaMax = takasaMax,
	}
end

-- 本文に使える幅の上限。namaeHaba は 1 行に出した名前の幅
function KaiwaTachie.honbunMaxOf(okiba: Okiba, namaeHaba: number): number
	local naka = okiba.width - okiba.yoko * 2 - namaeHaba - okiba.aida
	if okiba.kao > 0 then
		naka -= okiba.kao + okiba.aida
	end
	return math.max(math.floor(naka), 0)
end

-- 本文の高さ honbun（折り返した後の実際の高さ）の文を出す帯の高さ。帯は下端を動かさず上へ伸びる
function KaiwaTachie.takasaOf(okiba: Okiba, honbun: number): number
	return math.max(okiba.kao, math.ceil(honbun) + 2 * okiba.tate)
end

-- 帯の中の、四角い顔・名前・本文の左端（左へ寄せる）
function KaiwaTachie.narabiOf(okiba: Okiba, namaeHaba: number): { kaoX: number, namaeX: number, honbunX: number }
	local kaoX = okiba.yoko
	local namaeX = if okiba.kao > 0 then kaoX + okiba.kao + okiba.aida else kaoX
	return { kaoX = kaoX, namaeX = namaeX, honbunX = namaeX + namaeHaba + okiba.aida }
end

return KaiwaTachie
