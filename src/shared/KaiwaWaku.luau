--!strict
-- 会話の枠（戦闘中の台詞と、戦闘画面のまま流す勝利の会話）の置き場所と大きさ。Roblox の API は使わない。
-- #125・#126 の PM判断 2026-11-10 18:03（本人「白い枠のところに大きく出してほしい。左下の会話の枠は廃止」）。
-- 戦闘中の台詞は、2026-11-28 から PC、2026-11-29 からタッチの配置も、足元の会話の帯（KaiwaObi.luau）に出す（#182）。
-- 戦闘中の台詞・勝利の会話ともに、この枠を使うのは帯にできない狭い画面だけ（#542）。
--
-- - 置き場所は画面の上部。上端は上部の戦況（兵数・士気・時間）の帯のすぐ下、左端は画面の端の余白、右端はミニマップの左。
--   本人の画像（986×681 で x 13〜693・y 46〜172）の位置関係を基準にし、座標は固定せず画面の大きさと部品の位置から決める
-- - 右端は、画面の幅の MigiWariai（本人の白枠の右端の割合）まで。そこまでの幅が HabaMin に足りない画面はミニマップの左へ
--   向けて広げ、広い画面は HabaMax で止める
-- - タッチの配置では、左上の撃破数と秘計の枚（hidariue。押すボタン）を覆わないよう、その右に置き、幅が狭いので割合で止めずに
--   ミニマップの左まで使う。右に HabaSaishou の幅も取れない画面だけ、その下へ回す（shita。移動の指のある左下へは戻さない）
-- - 勝利の会話の間の右上のスキップのボタン（migiue）に横が掛かる画面では、その下へ下げる
-- - 本文の文字は画面の高さの MojiWariai 倍を MojiMin〜MojiMax に収めた大きさ（986×681 で 26）。狭い画面でも MojiMin より
--   小さくしない。顔は文字の KaoBai 倍で、本文の1行に MojiRetsu 文字が入らなければ顔を先に小さくする（KaoMin まで）
-- - 話者の名前は本文と同じ大きさで、本文と同じ幅に1行で出す。入らない長い名前（英語の「Allied Commander Hayate」など。#162）は
--   名前だけを NamaeMin まで小さくし、それでも入らなければ NamaeMin のまま2行に折り返して名前の行を2行ぶんにする
--   （namaeAwaseOf。枠の外へはみ出させない。本文の文字と幅は変えない）
-- - 枠の上端は動かさず、下の余白（yohakuShita）だけを上と左右より詰める（PM判断 2026-11-10 22:42。本人「15%ぐらい高さを低く。位置は
--   top を維持」）。本文の文字は小さくしない
-- - 枠の高さは文の行数で決める（takasaOf。少なくとも GyoMin 行ぶん）。画面の高さの TakasaWariai 倍を超える長い文は、呼ぶ側が
--   文字を MojiMin まで小さくして収め、それでも超えるなら枠を伸ばす（文字を読めない大きさまで縮めない）
-- - スマホの小さい画面のタッチの配置（Input の sumaho）は、右上へ小さく置く（sumahoOf。#125・#126 の PM判断 2026-11-12 17:21。本人
--   「右上のセリフや状況領域が大きすぎて視認性が悪い」。画像の位置関係は 2048×945 で x 1356〜2022・y 8〜214）。
--   置き場所は、上部の戦況の帯の右・ミニマップの上で、上端は Roblox のトップバーの空きの中（basho が Ue）。幅は帯の右から
--   ミニマップの右端まで。高さは名前の行と本文 SumahoGyo 行で固定し、下へ伸ばさない（gyoMax。収まらない文は呼ぶ側が
--   KaiwaBunkatsu で分けて順に出す）。本文の文字は MojiMin のまま、余白を SumahoYohaku に詰め、顔は本文の1行に SumahoMojiRetsu
--   文字を残して SumahoKaoMin 以上で置けるときだけ出す（kaoNashi）。右上のスキップのボタンを出している間（勝利の会話）と、
--   トップバーの空きが足りない・固定札が右上にある画面は、同じ小さい枠を戦況の帯の下・ミニマップとスキップの左へ右寄せで置く
--   （basho が Yoko）。それも SumahoHabaMin に足りなければ今までの置き方。PC・タブレット・スマホにゲームパッドの配置は変えない
-- - 値は Config.luau の KaiwaWaku 節（比較を始める仮の値。実機で読んで詰める）

local Config = require("./Config")

local KaiwaWaku = {}

export type Rect = {
	x: number,
	y: number,
	width: number,
	height: number,
}

-- 置き場所を決める材料。どれも安全な範囲の座標の実際のピクセル
export type Input = {
	-- 安全な範囲の大きさ
	width: number,
	height: number,
	-- 上部の戦況の帯
	jokyo: Rect,
	-- ミニマップ
	minimap: Rect,
	-- タッチの配置の左上の撃破数と秘計の枚を囲む範囲（無ければ nil）
	hidariue: Rect?,
	-- 右上のスキップのボタン（出していなければ nil）
	migiue: Rect?,
	-- 画面の端の余白
	hashi: number,
	-- スマホの小さい画面のタッチの配置か（右上へ小さく置く。省くと今までの置き方）
	sumaho: boolean?,
	-- Roblox のトップバーの空き（安全な範囲の座標。height は安全な範囲より上の高さ、left と right は使ってよい横の範囲）
	topbar: { height: number, left: number, right: number }?,
	-- 右上に置くときに掛けられない、ほかの部品（中にいる拠点の固定札）
	yokeru: { Rect }?,
}

-- 枠の置き場所の名前。Moto は今までの置き方（戦況の帯の下・ミニマップの左）、Ue はスマホの右上（ミニマップの上）、
-- Yoko はスマホの小さい枠を戦況の帯の下へ右寄せで置いた形
export type Basho = "Moto" | "Ue" | "Yoko"

export type Waku = {
	-- 枠の左上と幅
	x: number,
	y: number,
	width: number,
	-- 本文と名前の文字の大きさ、本文の文字の下限
	moji: number,
	namae: number,
	mojiMin: number,
	-- 名前の行の高さと、名前を折り返すか（kihonOf は1行ぶんで折り返さない。長い名前は namaeAwaseOf が替える）
	namaeTakasa: number,
	namaeOri: boolean,
	-- 顔の一辺と、枠の内側の余白
	kao: number,
	yohaku: number,
	-- 枠の下の余白（上と左右より詰める）
	yohakuShita: number,
	-- 文字を小さくしてでも収めたい枠の高さの上限
	takasaMax: number,
	-- 左上の部品の下へ回したか
	shita: boolean,
	-- 置き場所の名前（省くと Moto）
	basho: Basho?,
	-- 本文の行数の上限（スマホの小さい枠。枠を下へ伸ばさず、収まらない文は分けて出す）。nil なら文に合わせて枠を伸ばす
	gyoMax: number?,
	-- 顔を出さないか（スマホの小さい枠で、顔を置く幅が無い）
	kaoNashi: boolean?,
}

local function bottomOf(r: Rect): number
	return r.y + r.height
end

local function rightOf(r: Rect): number
	return r.x + r.width
end

local function kasanaru(a: Rect, b: Rect, aida: number): boolean
	return a.x < rightOf(b) + aida and b.x < rightOf(a) + aida and a.y < bottomOf(b) + aida and b.y < bottomOf(a) + aida
end

-- スマホの小さい枠（置き場所 x・y・幅 width）の文字・余白・顔
local function sumahoWakuOf(
	input: Input,
	p: Config.KaiwaWakuSection,
	x: number,
	y: number,
	width: number,
	basho: Basho
): Waku
	local moji = math.clamp(math.round(input.height * p.MojiWariai), p.MojiMin, p.MojiMax)
	local yohaku = p.SumahoYohaku
	local yohakuShita = math.round(yohaku * p.YohakuShitaBai)
	local namaeTakasa = math.round(moji * p.NamaeTakasa)
	-- 顔は、本文の1行に SumahoMojiRetsu 文字を残して置けるときだけ（枠の中の高さと、今までの顔の大きさまで）
	local naka = namaeTakasa + p.NamaeAida + math.ceil(moji * p.GyoTakasa) * p.SumahoGyo
	local kao = math.min(math.floor(width - yohaku * 3 - moji * p.SumahoMojiRetsu), naka, math.round(moji * p.KaoBai))
	local kaoNashi = kao < p.SumahoKaoMin
	return {
		x = x,
		y = y,
		width = width,
		moji = moji,
		namae = moji,
		mojiMin = p.MojiMin,
		namaeTakasa = namaeTakasa,
		namaeOri = false,
		kao = if kaoNashi then 0 else kao,
		yohaku = yohaku,
		yohakuShita = yohakuShita,
		takasaMax = input.height * p.TakasaWariai,
		shita = false,
		basho = basho,
		gyoMax = p.SumahoGyo,
		kaoNashi = kaoNashi,
	}
end

-- スマホの小さい画面のタッチの配置の枠。右上（Ue）に置けなければ戦況の帯の下へ右寄せ（Yoko）、それも置けなければ nil
local function sumahoOf(input: Input, p: Config.KaiwaWakuSection): Waku?
	local habaMax = math.max(input.width * p.SumahoHabaWariai, p.SumahoHabaMin)
	local bar = input.topbar
	-- 右上。スキップのボタンを出している間は、同じ場所なので置かない
	if bar and not input.migiue then
		local y = p.SumahoUe - bar.height
		local right = math.min(rightOf(input.minimap), input.width - input.hashi, bar.right)
		local left = math.max(rightOf(input.jokyo) + p.Aida, bar.left, right - habaMax)
		local waku = sumahoWakuOf(input, p, left, y, right - left, "Ue")
		local takasa = KaiwaWaku.takasaOf(waku, 0, waku.moji, false, p)
		local rect = { x = left, y = y, width = right - left, height = takasa }
		-- 上端はトップバーの空きの中（空きの上端より上へ出さない）、下端はミニマップの上。空きの高さが足りない端末は、下端が
		-- ミニマップに届くので置かない（下の戦況の帯の下へ）
		local ok = right - left >= p.SumahoHabaMin and y >= -bar.height and y + takasa <= input.minimap.y - p.Aida
		if ok and input.yokeru then
			for _, buhin in input.yokeru do
				if kasanaru(rect, buhin, 0) then
					ok = false
					break
				end
			end
		end
		if ok then
			return waku
		end
	end
	-- 戦況の帯の下。ミニマップとスキップのボタンの左へ右寄せで、左上の撃破数と秘計の枚に掛けない
	local y = math.max(bottomOf(input.jokyo) + p.Aida, p.Aida)
	local right = input.minimap.x - p.Aida
	local migiue = input.migiue
	if migiue then
		right = math.min(right, migiue.x - p.Aida)
	end
	local left = input.hashi
	local hidariue = input.hidariue
	if hidariue and bottomOf(hidariue) + p.Aida > y then
		left = math.max(left, rightOf(hidariue) + p.Aida)
	end
	left = math.max(left, right - habaMax)
	if right - left < p.SumahoHabaMin then
		return nil
	end
	return sumahoWakuOf(input, p, left, y, right - left, "Yoko")
end

-- 枠の置き場所と文字と顔の大きさ
function KaiwaWaku.kihonOf(input: Input, params: Config.KaiwaWakuSection?): Waku
	local p = params or Config.KaiwaWaku
	if input.sumaho then
		local waku = sumahoOf(input, p)
		if waku then
			return waku
		end
	end
	local y = math.max(bottomOf(input.jokyo) + p.Aida, p.Aida)
	local x = input.hashi
	local migi = input.minimap.x - p.Aida
	local shita = false
	local hidariue = input.hidariue
	if hidariue and bottomOf(hidariue) + p.Aida > y then
		if migi - (rightOf(hidariue) + p.Aida) >= p.HabaSaishou then
			x = rightOf(hidariue) + p.Aida
		else
			y = bottomOf(hidariue) + p.Aida
			shita = true
		end
	end
	-- 左上の部品の右に置いた画面は幅が狭いので、割合で止めずにミニマップの左まで使う
	local right = if x > input.hashi
		then math.min(migi, x + p.HabaMax)
		else math.min(migi, x + p.HabaMax, math.max(input.width * p.MigiWariai, x + p.HabaMin))
	local migiue = input.migiue
	if migiue and migiue.x < right and rightOf(migiue) > x and bottomOf(migiue) + p.Aida > y then
		y = bottomOf(migiue) + p.Aida
	end
	-- 枠を低くする倍率（MotoBai。#159 の本人の決定 2026-11-24「枠を低く」。どのステージも共通）を文字へ掛ける。顔と余白は
	-- 文字から決まるので、そろって小さくなる。文字は下限より小さくしない。幅にも同じ倍率を掛けるのは、PC の置き方
	-- （左上の部品 hidariue の無い画面）だけ。タッチの配置（タブレットと、端末の判断を渡さない配置）は、幅が隣の部品で
	-- 決まっていて狭いので、幅は変えない（文字が下限の画面では、枠は今までと同じ）。スマホの右上の小さい枠
	-- （上の sumahoOf）には掛けない
	local bai = math.clamp(p.MotoBai, 0, 1)
	local moto = math.max(right - x, 0)
	local width = if hidariue then moto else math.max(moto * bai, math.min(moto, p.HabaSaishou))
	local moji = math.clamp(math.round(input.height * p.MojiWariai * bai), p.MojiMin, p.MojiMax)
	local yohaku = math.clamp(math.round(moji * p.YohakuBai), p.YohakuMin, p.YohakuMax)
	-- 本文の1行に MojiRetsu 文字が入るよう、顔を先に小さくする
	local kao = math.round(moji * p.KaoBai)
	local nokori = width - yohaku * 3 - moji * p.MojiRetsu
	kao = math.max(math.min(kao, math.floor(nokori)), p.KaoMin)
	return {
		x = x,
		y = y,
		width = width,
		moji = moji,
		namae = moji,
		mojiMin = p.MojiMin,
		namaeTakasa = math.round(moji * p.NamaeTakasa),
		namaeOri = false,
		kao = kao,
		yohaku = yohaku,
		yohakuShita = math.round(yohaku * p.YohakuShitaBai),
		takasaMax = input.height * p.TakasaWariai,
		shita = shita,
	}
end

-- 本文の幅。顔のある話者は顔の右、無い話者は枠の左から
function KaiwaWaku.honbunHabaOf(waku: Waku, kaoAri: boolean): number
	local hidari = KaiwaWaku.honbunHidariOf(waku, kaoAri)
	return math.max(waku.width - hidari - waku.yohaku, 0)
end

-- 本文の左端（枠の中の x）
function KaiwaWaku.honbunHidariOf(waku: Waku, kaoAri: boolean): number
	return if kaoAri and not waku.kaoNashi then waku.yohaku * 2 + waku.kao else waku.yohaku
end

-- 名前の行の高さ
function KaiwaWaku.namaeTakasaOf(waku: Waku): number
	return waku.namaeTakasa
end

-- 話者の名前 name に合わせた枠（waku は変えずに写しを返す）。名前は本文と同じ幅（honbunHabaOf）に、本文と同じ大きさで1行に出す。
-- 入らなければ名前だけを NamaeMin まで小さくし（本文の文字と幅、名前の行の高さは変えない）、それでも入らなければ NamaeMin の
-- まま2行に折り返して、名前の行の高さを2行ぶんにする（枠が下へ伸びる）。measure は文字の大きさ size で測った文の幅
function KaiwaWaku.namaeAwaseOf(
	waku: Waku,
	name: string,
	kaoAri: boolean,
	measure: (string, number) -> number,
	params: Config.KaiwaWakuSection?
): Waku
	local p = params or Config.KaiwaWaku
	local awase = table.clone(waku)
	local haba = KaiwaWaku.honbunHabaOf(waku, kaoAri)
	local size = waku.namae
	local width = measure(name, size)
	if width <= haba or width <= 0 or haba <= 0 then
		return awase
	end
	local min = math.min(p.NamaeMin, size)
	size = math.max(math.floor(size * haba / width), min)
	-- 文の幅は文字の大きさにきっちり比例しないので、入るまで 1 ずつ下げる
	while size > min and measure(name, size) > haba do
		size -= 1
	end
	awase.namae = size
	if measure(name, size) > haba then
		awase.namaeOri = true
		awase.namaeTakasa = math.max(waku.namaeTakasa, math.ceil(size * p.GyoTakasa) * 2)
	end
	return awase
end

-- 本文の高さ honbun（文字の大きさ moji で折り返した高さ）の文を出す枠の高さ。少なくとも GyoMin 行ぶんと、顔の高さぶん
function KaiwaWaku.takasaOf(
	waku: Waku,
	honbun: number,
	moji: number,
	kaoAri: boolean,
	params: Config.KaiwaWakuSection?
): number
	local p = params or Config.KaiwaWaku
	local gyoTakasa = math.ceil(moji * p.GyoTakasa)
	-- 行数の上限のある枠（スマホの小さい枠）は、文によらず上限の行数ぶんの高さ
	local gyo = if waku.gyoMax then gyoTakasa * waku.gyoMax else math.max(honbun, gyoTakasa * p.GyoMin)
	local naka = KaiwaWaku.namaeTakasaOf(waku) + p.NamaeAida + gyo
	if kaoAri and not waku.kaoNashi then
		naka = math.max(naka, waku.kao)
	end
	return math.ceil(naka + waku.yohaku + waku.yohakuShita)
end

-- 行数の上限のある枠（スマホの小さい枠）の本文の欄の高さ（文字の大きさ moji）。上限が無ければ nil
function KaiwaWaku.honbunTakasaOf(waku: Waku, moji: number, params: Config.KaiwaWakuSection?): number?
	local p = params or Config.KaiwaWaku
	local gyoMax = waku.gyoMax
	return if gyoMax then math.ceil(moji * p.GyoTakasa) * gyoMax else nil
end

-- 枠 waku を高さ takasa で出したときの範囲
function KaiwaWaku.rectOf(waku: Waku, takasa: number): Rect
	return { x = waku.x, y = waku.y, width = waku.width, height = takasa }
end

-- 会話の枠 kaiwa を出している間、範囲 buhin の部品を下へ寄せる高さ（実際のピクセル）。横が掛からないか、枠より上か下にあって
-- 掛からない部品は寄せない（0）。寄せた後は枠の下に Aida あく
function KaiwaWaku.oshiOf(kaiwa: Rect?, buhin: Rect, params: Config.KaiwaWakuSection?): number
	if not kaiwa then
		return 0
	end
	local p = params or Config.KaiwaWaku
	if buhin.x >= rightOf(kaiwa) or rightOf(buhin) <= kaiwa.x or bottomOf(buhin) <= kaiwa.y then
		return 0
	end
	return math.max(bottomOf(kaiwa) + p.Aida - buhin.y, 0)
end

return KaiwaWaku
