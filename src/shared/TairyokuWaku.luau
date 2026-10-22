--!strict
-- 左下の体力と奥義の枠（HUDController の Status）の中の並び（#178・#182）。人物の丸い絵（#182 の PM判断 2026-10-22 09:45 の
-- 原案比較で見比べた A「墨斬り」の左下の顔）を出すかと、見出し・ゲージの左端とゲージの長さを決める。Roblox の API は使わない
-- （クライアントの HUDController が読み、並びの収まりを Lune で確かめる）。
--
-- - 枠の大きさ（WIDTH×HEIGHT）は TouchLayout の STATUS_WIDTH・STATUS_HEIGHT と同じで、絵を出しても変えない。絵は枠の中に置くので、
--   タッチの配置の計算と固定札の置き場所、保護の表示と操作の案内の位置は動かない
-- - 絵は枠の内側の左上（左は HudKankaku.WakuYoko、上下は WakuTate）に、枠の高さから上下の余白を除いた直径（KAO_SIZE）の丸で置く。
--   見出し（体力・奥義）は絵の右に HudKankaku.Retsu あけて置き、その右にゲージを置く。体力の数の欄（SUU_WIDTH）と、体力の数と
--   ストックの丸の右端（右の余白。#178）は変えず、ゲージを縮める（GAUGE_MIN を下回るなら絵を出さない）
-- - 顔は顔グラフィックの登録表（KaoGraphic）の、操作キャラクターの通常の表情。登録の無いキャラクターは絵を出さず、絵の無い並び
--   （前の並び）にする
-- - タッチの配置で枠を縮め、画面の上で丸が KAO_MIN より小さくなる画面（一番小さいスマホ）では絵を出さず、ゲージを長くした絵の
--   無い並びにする（小さすぎる顔より、体力のゲージを読みやすくする）
-- - 丸の中は、見本の A の切り方（100×100 の絵を直径 80 の丸の左 -10・上 -6 に置き、頭と顔を大きく見せる）と同じ範囲を、
--   画像の範囲（ImageRectOffset・ImageRectSize）で切り出す（kiriOf）

local HudKankaku = require("./HudKankaku")
local KaoGraphic = require("./KaoGraphic")

export type Rect = {
	x: number,
	y: number,
	width: number,
	height: number,
}

export type Narabi = {
	-- 人物の丸い絵（出さないなら nil）
	kao: Rect?,
	-- 見出し（体力・奥義）の左端
	midashiX: number,
	-- 体力と奥義のゲージの左端と長さ
	gaugeX: number,
	gaugeWidth: number,
	-- 体力の数とストックの丸の右端（枠の右の余白の内）
	migi: number,
}

-- 画像の中の切り出す範囲（画像のピクセル）
export type Kiri = {
	x: number,
	y: number,
	size: number,
}

local TairyokuWaku = {}

-- 枠の大きさ（HUDController の PANEL_WIDTH・PANEL_HEIGHT。TouchLayout の STATUS_WIDTH・STATUS_HEIGHT と同じ値）
TairyokuWaku.WIDTH = 460
TairyokuWaku.HEIGHT = 84
-- 見出し（体力・奥義）の文字の大きさ（Ui.TextSize.Small）と、欄の幅（2字ぶん）
TairyokuWaku.MIDASHI_SIZE = 14
TairyokuWaku.MIDASHI_WIDTH = TairyokuWaku.MIDASHI_SIZE * 2
-- 体力の数の欄の幅（「360 / 360」が右の余白の内に入る幅。HUDController の HEALTH_TEXT_WIDTH）
TairyokuWaku.SUU_WIDTH = 96
-- ストックの丸の大きさと間（HUDController の PIP_SIZE・PIP_GAP）
TairyokuWaku.MARU = 18
TairyokuWaku.MARU_KAN = 6
-- 人物の丸い絵の直径。枠の高さから上下の余白を除いた大きさ（見本の A は枠の高さ 98 に 80）
TairyokuWaku.KAO_SIZE = TairyokuWaku.HEIGHT - HudKankaku.WakuTate * 2
-- 画面の上で丸がこれより小さくなる画面では絵を出さない（顔の見分けがつく大きさの下限。タッチの配置の倍率で縮めたとき）
TairyokuWaku.KAO_MIN = 32
-- 絵を出したときのゲージの長さの下限（見本の A のゲージの長さ 170）
TairyokuWaku.GAUGE_MIN = 170
-- 丸の中に写す画像の範囲の割合（見本の A の 100×100 の絵を直径 80 の丸の左 -10・上 -6 に置いた範囲。左右は 10〜90%、上下は 6〜86%）
TairyokuWaku.KAO_KIRI = { x = 0.1, y = 0.06, size = 0.8 }

-- 枠の中の、体力の数とストックの丸の右端（右の余白の内）
local MIGI = TairyokuWaku.WIDTH - HudKankaku.WakuYoko

-- 操作キャラクター characterId（Player の Attribute の CharacterId）の通常の表情の顔の画像。登録の無いキャラクターと、
-- まだ決まっていない（文字でない）ときは nil
function TairyokuWaku.kaoOf(characterId: unknown): string?
	if type(characterId) ~= "string" then
		return nil
	end
	return KaoGraphic.imageOf(characterId, "Tsujo")
end

-- 枠の中の並び。kao は人物の丸い絵を出すか
function TairyokuWaku.narabiOf(kao: boolean): Narabi
	local left = HudKankaku.WakuYoko
	local maru: Rect? = nil
	if kao then
		maru = { x = left, y = HudKankaku.WakuTate, width = TairyokuWaku.KAO_SIZE, height = TairyokuWaku.KAO_SIZE }
		left += TairyokuWaku.KAO_SIZE + HudKankaku.Retsu
	end
	local gaugeX = left + TairyokuWaku.MIDASHI_WIDTH + HudKankaku.Kumi
	return {
		kao = maru,
		midashiX = left,
		gaugeX = gaugeX,
		gaugeWidth = MIGI - TairyokuWaku.SUU_WIDTH - HudKankaku.Retsu - gaugeX,
		migi = MIGI,
	}
end

-- 人物の丸い絵を出すか。image は顔の画像（kaoOf）、scale は枠を縮める倍率（タッチの配置の倍率。PC は 1）
function TairyokuWaku.kaoMieruOf(image: string?, scale: number): boolean
	if image == nil then
		return false
	end
	if TairyokuWaku.KAO_SIZE * scale < TairyokuWaku.KAO_MIN - 1e-9 then
		return false
	end
	return TairyokuWaku.narabiOf(true).gaugeWidth >= TairyokuWaku.GAUGE_MIN
end

-- ストックの丸の並びの幅（丸が maxStock 個）
function TairyokuWaku.stockWidthOf(maxStock: number): number
	return TairyokuWaku.MARU * maxStock + TairyokuWaku.MARU_KAN * math.max(maxStock - 1, 0)
end

-- 丸の中に写す、顔の画像（1辺 KaoGraphic.SIZE）の範囲（ImageRectOffset と ImageRectSize に入れる）
function TairyokuWaku.kiriOf(): Kiri
	local size = KaoGraphic.SIZE
	local kiri = TairyokuWaku.KAO_KIRI
	return {
		x = math.floor(size * kiri.x + 0.5),
		y = math.floor(size * kiri.y + 0.5),
		size = math.floor(size * kiri.size + 0.5),
	}
end

return TairyokuWaku
