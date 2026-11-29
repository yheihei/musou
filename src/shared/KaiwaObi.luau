--!strict
-- 会話の帯の置き場所と大きさ。Roblox の API は使わない。
-- #182 の PM判断 2026-11-28（本人「会話が目に付く場所になく、展開がわかりにくい」「この案で実装」）。
--
-- - PC（タッチの配置でない画面）の戦闘中の台詞を、自キャラの足元に横長の帯 1 本で出す。帯の下端は左下の体力の枠の上端の
--   すぐ上（Aida あける。再出撃の保護の表示を出している間は、その高さ lift だけ上）、横は画面の中央
-- - 幅は画面の幅の HabaWariai 倍を HabaMax で止める。帯の高さの範囲に掛かる右下の部品（秘計の枚・撃破数・連続撃破の帯。
--   狭い窓は右下に積む）があれば、中央のまま幅を詰めてよける。HabaMin に足りない画面は帯にしない（okibaOf が nil。呼ぶ側は
--   今までの上部の枠 KaiwaWaku で出す）
-- - 帯の左右の HashiWariai は地が薄れていく部分で、顔・話者の名前・本文はその内側に横に並べて中央へ寄せる（narabiOf）
-- - 本文の文字は画面の高さの MojiWariai 倍を MojiMin〜MojiMax に収めた大きさ。顔は文字の KaoBai 倍で、本文が 1 行なら
--   帯の高さは顔の一辺。本文は GyoMax 行までで、帯は上へ伸びる（takasaOf）。超える文は呼ぶ側が KaiwaBunkatsu で分ける
-- - 帯は自キャラの体に掛けない（#182 の PM判断 2026-11-29「PC 16:9 で被るなら帯を下げる」）。既定の戦闘のカメラで足元が
--   映る高さ（ashiOf。見込み）を input.ashi で受け取り、いちばん高い帯の上端が足元より AshiAida 以上下になるまで、帯を
--   画面の下の余白まで下げる。下げるのは、下げても帯の幅が変わらない窓だけ（下げた帯は左下の体力の枠の高さに掛かるので、
--   体力の枠も右下の部品と同じようによける。よけて幅が狭まる窓は、台詞の読みやすさを優先して、下げずに今までの場所＝
--   体力の枠の上端のすぐ上に置く。仮の決まり）。Obi.sageta が下げた高さ、Obi.ashiKakari が足元に掛かったまま残る高さ
--   （確認用。1920×1080 は 11 下げて掛からない。1366×768 は体力の枠が帯の真下にあって下げられず、見込みで 42 残る）
-- - 値は Config.luau の KaiwaObi 節

local Config = require("./Config")
local HikeiNoticeShikai = require("./HikeiNoticeShikai")

local KaiwaObi = {}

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
	-- 左下の体力の枠
	tairyoku: Rect,
	-- よける部品（右下の秘計の枚・撃破数・連続撃破の帯）
	yokeru: { Rect },
	-- 体力の枠の上に出している再出撃の保護の表示の高さ（出していなければ 0 か nil）
	lift: number?,
	-- 自キャラの足元が映る高さ（安全な範囲の座標。ashiOf から安全な範囲の上端の高さを引いた値。省くと帯を下げない）
	ashi: number?,
}

export type Obi = {
	-- 帯の左端・幅・下端
	x: number,
	width: number,
	shita: number,
	-- 本文と名前の文字の大きさ、顔の一辺
	moji: number,
	namae: number,
	kao: number,
	-- 左右の、地が薄れていく部分の幅
	hashi: number,
	-- 顔と名前、名前と本文の間
	aida: number,
	-- 本文の行数の上限と、その行数のときの帯の高さの見積もり（部品をよけるのに使った高さ）
	gyoMax: number,
	takasaMax: number,
	-- 足元をよけて下げた高さ（下げていなければ 0）と、いちばん高い帯が足元（と AshiAida）に掛かったまま残る高さ
	-- （掛かっていなければ 0。ashi を渡さなければどちらも 0）
	sageta: number,
	ashiKakari: number,
}

-- 顔・名前・本文の、帯の左上からの位置
export type Narabi = {
	kaoX: number,
	kaoY: number,
	namaeX: number,
	honbunX: number,
}

-- 部品をよけるときに見積もる、本文の 1 行の高さの文字の大きさに対する割合（実際の高さは呼ぶ側が測る）
local GYO_MITSUMORI = 1.25

local function tateYohakuOf(moji: number, p: Config.KaiwaObiSection): number
	return math.ceil(moji * p.TateYohakuBai)
end

-- Roblox の標準のカメラが見る位置の、体の中心（HumanoidRootPart）からの高さ（スタッド。頭の高さ）
local ATAMA = 1.5

-- 既定の戦闘のカメラで、自キャラの足元が映る高さ（画面の上端からのピクセル。見込み）。takasa は 3D を描く画面の高さ
-- （安全な範囲の高さにトップバーの高さを足した値）。カメラは、体の中心から ATAMA + ChushiUe 上の注視点を、後ろ AshiKyori
-- スタッドから SpawnPitch 度見下ろす（出撃した時の向き。カメラの距離と角度はプレイヤーが変えられるので、実測ではない）
function KaiwaObi.ashiOf(takasa: number, params: Config.KaiwaObiSection?, camera: Config.CameraViewSection?): number
	local p = params or Config.KaiwaObi
	local c = camera or Config.CameraView
	local shita = p.AshiTakasa + ATAMA + c.ChushiUe
	local kaku = math.rad(c.SpawnPitch)
	local ten = { x = 0, y = -shita * math.cos(kaku), z = -(p.AshiKyori + shita * math.sin(kaku)) }
	local _, y = HikeiNoticeShikai.toeiOf(ten, c.FallbackFov, takasa * c.FallbackAspect, takasa)
	return y
end

-- 今の画面の帯の置き場所。帯にできない狭い画面は nil
function KaiwaObi.okibaOf(input: Input, params: Config.KaiwaObiSection?): Obi?
	local p = params or Config.KaiwaObi
	local moji = math.clamp(math.round(input.height * p.MojiWariai), p.MojiMin, p.MojiMax)
	local namae = math.min(math.max(math.round(moji * p.NamaeBai), p.NamaeMin), moji)
	local kao = math.round(moji * p.KaoBai)
	local lift = input.lift or 0
	if lift < 0 then
		lift = 0
	end
	local moto = input.tairyoku.y - p.Aida - lift
	local takasaMax = math.max(kao, math.ceil(moji * GYO_MITSUMORI * p.GyoMax) + 2 * tateYohakuOf(moji, p))
	if moto - takasaMax < 0 then
		return nil
	end
	local chuo = input.width / 2
	-- 下端を shita に置いた帯の幅（帯の高さの範囲に掛かる部品をよける。体力の枠より下げた帯は、体力の枠もよける）
	local function habaOf(shita: number): number
		local ue = shita - takasaMax
		local hidari = input.tairyoku.x
		local migi = input.width - input.tairyoku.x
		local yokeru = table.clone(input.yokeru)
		if shita > moto then
			table.insert(yokeru, input.tairyoku)
		end
		for _, r in yokeru do
			-- 帯の高さの範囲に（Aida を含めて）掛かる部品だけをよける
			if r.y < shita + p.Aida and r.y + r.height > ue - p.Aida then
				if r.x + r.width / 2 >= chuo then
					migi = math.min(migi, r.x - p.Aida)
				else
					hidari = math.max(hidari, r.x + r.width + p.Aida)
				end
			end
		end
		local hanbun = math.min(chuo - hidari, migi - chuo)
		return math.floor(math.min(hanbun * 2, input.width * p.HabaWariai, p.HabaMax))
	end
	local shita = moto
	local haba = habaOf(moto)
	local ashi = input.ashi
	local jogen = if ashi then math.ceil(ashi + p.AshiAida) else nil
	if jogen and moto - takasaMax < jogen then
		-- 足元に掛かる。画面の下の余白まで下げる（下げた先で体力の枠をよけて幅が狭まるなら、下げない）
		local sageta = math.min(jogen + takasaMax, input.height - p.Aida)
		if sageta > moto and haba >= p.HabaMin and habaOf(sageta) >= haba then
			shita = sageta
		end
	end
	if haba < p.HabaMin then
		return nil
	end
	return {
		x = math.floor(chuo - haba / 2),
		width = haba,
		shita = shita,
		moji = moji,
		namae = namae,
		kao = kao,
		hashi = math.floor(haba * p.HashiWariai),
		aida = p.NakaAida,
		gyoMax = p.GyoMax,
		takasaMax = takasaMax,
		sageta = shita - moto,
		ashiKakari = if jogen then math.max(jogen - (shita - takasaMax), 0) else 0,
	}
end

-- 本文に使える幅の上限。kaoAri は顔を出すか、namaeHaba は 1 行に出した名前の幅
function KaiwaObi.honbunMaxOf(obi: Obi, kaoAri: boolean, namaeHaba: number): number
	local naka = obi.width - obi.hashi * 2
	if kaoAri then
		naka -= obi.kao + obi.aida
	end
	return math.max(math.floor(naka - namaeHaba - obi.aida), 0)
end

-- 本文の高さ honbun（折り返した後の実際の高さ）の文を出す帯の高さ。1 行なら顔の一辺
function KaiwaObi.takasaOf(obi: Obi, honbun: number, params: Config.KaiwaObiSection?): number
	local p = params or Config.KaiwaObi
	return math.max(obi.kao, math.ceil(honbun) + 2 * tateYohakuOf(obi.moji, p))
end

-- 顔・名前・本文を横に並べて帯の中央へ寄せた位置。honbunHaba は本文の実際の幅（折り返した後のいちばん長い行）、
-- takasa は帯の高さ
function KaiwaObi.narabiOf(obi: Obi, kaoAri: boolean, namaeHaba: number, honbunHaba: number, takasa: number): Narabi
	local kaoHaba = if kaoAri then obi.kao + obi.aida else 0
	local zentai = kaoHaba + namaeHaba + obi.aida + honbunHaba
	local hajime = math.max(math.floor((obi.width - zentai) / 2), 0)
	return {
		kaoX = hajime,
		kaoY = math.floor((takasa - obi.kao) / 2),
		namaeX = hajime + kaoHaba,
		honbunX = hajime + kaoHaba + namaeHaba + obi.aida,
	}
end

-- 帯 obi を高さ takasa で出したときの範囲（下端は動かさず、上へ伸びる）
function KaiwaObi.rectOf(obi: Obi, takasa: number): Rect
	return { x = obi.x, y = obi.shita - takasa, width = obi.width, height = takasa }
end

return KaiwaObi
