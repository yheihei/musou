--!strict
-- 会話の帯の置き場所と大きさ。Roblox の API は使わない。
-- #515（2026-12-11）から、戦闘中の台詞は左下の立ち絵と細い帯（KaiwaTachie.luau）に出す。この帯は勝利の会話と、細い帯を
-- 置けない画面の戦闘中の台詞だけ。下の「戦闘中の台詞を」は #515 の前の決まり
-- #182 の PM判断 2026-11-28（本人「会話が目に付く場所になく、展開がわかりにくい」「この案で実装」）。
--
-- - 戦闘中の台詞を、自キャラの足元に横長の帯 1 本で出す。帯の下端は左下の体力の枠の上端の
--   すぐ上（Aida あける。再出撃の保護の表示を出している間は、その高さ lift だけ上）、横は画面の中央
-- - タッチの配置（スマホ・タブレット）も同じ決まりで同じ帯に出す（#182 の PM判断 2026-11-29 17:15。本人「スマホとタブレット
--   表示時、会話と情報が右上とかにでたりしてる。下の真ん中中央に統一したい」「パソコンと同じ配置でいいからね」）。材料は
--   touchInputOf がタッチの配置の実際の画面から作る。サムスティック・操作ボタン・秘計の枚に重なっても、位置と大きさは変えない
-- - 幅は画面の幅の HabaWariai 倍を HabaMax で止める。その幅が HabaMin に足りない狭い画面は HabaMin まで広げる（本人
--   2026-11-30「右上にも中央下にも情報がでる」「中央下に統一してほしい」。幅 700 未満のスマホも同じ帯にする。体力の枠の
--   左端より外へは広げない）。帯の高さの範囲に掛かる右下の部品（秘計の枚・撃破数。狭い窓は右下に積む）が
--   あれば、中央のまま幅を詰めてよける。よけた幅が HabaMin に足りない画面は帯にしない（okibaOf が nil。呼ぶ側は今までの
--   上部の枠 KaiwaWaku で出す。右下に部品を積む PC の狭い窓だけ）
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
local TouchLayout = require("./TouchLayout")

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
	-- よける部品（右下の秘計の枚・撃破数）
	yokeru: { Rect },
	-- 体力の枠の上に出している再出撃の保護の表示の高さ（出していなければ 0 か nil）
	lift: number?,
	-- 自キャラの足元が映る高さ（安全な範囲の座標。ashiOf から安全な範囲の上端の高さを引いた値。省くと帯を下げない）
	ashi: number?,
	-- 端末の種類（Ui.isSumaho・Ui.isTablet から。KaiwaTachie の立ち絵の置き方を使うかを Config.KaiwaTachie.Tsukau で決める。
	-- 省くと使う。#518）
	tanmatsu: Tanmatsu?,
}

export type Tanmatsu = "Pc" | "Tablet" | "Sumaho"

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

-- タッチの配置 layout（TouchLayout.compute の結果）の画面の、置き場所を決める材料。PC と同じ okibaOf にそのまま渡す。
-- - 画面の大きさと左下の体力の枠は、タッチの配置の実際のピクセル（設計の大きさに戦闘の画面の倍率を掛けた値。体力の枠は
--   外向きに、保護の表示の高さは切り上げて整数にする。帯の下端を半端なピクセルに置かない）
-- - よける部品は入れない（PC でよける秘計の枚・撃破数は、タッチの配置では右下に無い）。サムスティックの範囲・
--   操作ボタン・左上の秘計の枚はよけない（重なっても、帯の位置と大きさを PC の決まりから変えない）
-- - lift は体力の枠の上の再出撃の保護の表示の高さ（縮める前のピクセル。Ui.hudLift）で、倍率を掛ける
-- - 文字と顔の大きさ・幅の割合と上限と下限は PC と同じ値（戦闘の画面の倍率で縮めない）。幅 700 未満の画面（667×375 など）
--   も、幅を HabaMin まで広げて同じ帯にする（2026-11-30。okibaOf）
-- ashi（足元が映る高さ）は入れない。呼ぶ側が PC と同じに足す
function KaiwaObi.touchInputOf(layout: TouchLayout.Layout, lift: number?): Input
	local s = layout.scale
	local status = TouchLayout.screensOf(layout.width, layout.height, nil, s).Status
	local hidari, ue = math.floor(status.x * s), math.floor(status.y * s)
	return {
		width = math.round(layout.width * s),
		height = math.round(layout.height * s),
		tairyoku = {
			x = hidari,
			y = ue,
			width = math.ceil((status.x + status.width) * s) - hidari,
			height = math.ceil((status.y + status.height) * s) - ue,
		},
		yokeru = {},
		lift = math.ceil(math.max(lift or 0, 0) * s),
	}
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
		-- 画面の幅の割合が HabaMin に足りない狭い画面は、HabaMin まで広げる（よけた幅 hanbun は超えない）
		local nozomi = math.max(input.width * p.HabaWariai, p.HabaMin)
		return math.floor(math.min(hanbun * 2, nozomi, p.HabaMax))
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
