--!strict
-- 撃たれた向きの印（#476。わいへい 2026-12-10「どこから撃たれてるかよくわからないのが違和感なのかもしれない」）。遠くからの
-- 当たり（Damage.Attack の tooku。部隊の飛び道具・狙撃）で体力が減った時、画面の端に、撃たれた向きを指す印を短く出す。
-- 共通の口なので、ほかの遠くからの攻撃も tooku を立てれば同じ印が出る（攻撃・ステージ・人物では分けない）。
-- ここは知らせの文字列の形と、印を置く位置の計算だけを持つ。数値は Config.luau の UtaretaMuki 節、知らせを書くのはサーバーの
-- DamageService、描くのはクライアントの UtaretaMukiController。Roblox の API は使わない。
--
-- - 知らせ: サーバーが当たりの時に、受けた Player の Attribute（ATTRIBUTE）へ「連番:時刻:x:z」を書く（textOf。新しい Remote は
--   足さない）。連番で同じ出どころからの続けての当たりも気づける。時刻（workspace:GetServerTimeNow）が古い知らせ（途中参加・
--   出現し直しで読んだ前の値）は画面が出さない
-- - 向き: カメラの見る向きから見た、出どころへの水平の向き（kakudoOf。0 が画面の上 = 前、時計回りに正のラジアン）
-- - 位置: 画面（安全な範囲。左上が (0, 0) のピクセル）の真ん中から向きへ伸ばした線が、端から Hashi + 印の半分だけ内側の
--   四角に当たる所（ichiOf）。タッチの操作ボタン（sakeruOf。TouchLayout の配置の範囲）に Aida より近ければ、同じ線の上を
--   Kizami ずつ画面の真ん中へ寄せる（端の上を滑らせない。印の指す向きを変えない）

local Config = require("./Config")
local TouchLayout = require("./TouchLayout")

export type Params = Config.UtaretaMukiSection
export type Rect = TouchLayout.Rect

-- 知らせを読んだ値。kaisu は連番、at は当たった時刻（サーバーの時刻）、(x, z) は出どころの点
export type Shirase = { kaisu: number, at: number, x: number, z: number }

-- 印を置く位置。(x, y) は印の真ん中（ピクセル）、kakudo は印の向き（ラジアン。0 が上）
export type Ichi = { x: number, y: number, kakudo: number }

local UtaretaMuki = {}

-- サーバーが受けた Player に書く Attribute の名前
UtaretaMuki.ATTRIBUTE = "UtaretaMuki"

local function paramsOf(params: Params?): Params
	return params or Config.UtaretaMuki
end

-- 知らせの文字列
function UtaretaMuki.textOf(kaisu: number, at: number, x: number, z: number): string
	return string.format("%d:%.2f:%.1f:%.1f", kaisu, at, x, z)
end

-- 知らせの文字列を読む。形が違えば nil
function UtaretaMuki.shiraseOf(text: unknown): Shirase?
	if type(text) ~= "string" then
		return nil
	end
	local kaisu, at, x, z = string.match(text, "^(%d+):([%d%.%-]+):([%d%.%-]+):([%d%.%-]+)$")
	local n, t, px, pz = tonumber(kaisu), tonumber(at), tonumber(x), tonumber(z)
	if not n or not t or not px or not pz then
		return nil
	end
	return { kaisu = n, at = t, x = px, z = pz }
end

-- 知らせを今（サーバーの時刻 ima）出すか。当たりから Furusa 秒より後に知った知らせは出さない
function UtaretaMuki.dasuKa(shirase: Shirase, ima: number, params: Params?): boolean
	return ima - shirase.at <= paramsOf(params).Furusa
end

-- カメラの見る向き (lookX, lookZ) から見た、出どころへの水平の向き (dx, dz) の角度（ラジアン。0 が画面の上 = 前、右が正。
-- -π〜π）。どちらかの長さが無ければ 0（前）
function UtaretaMuki.kakudoOf(lookX: number, lookZ: number, dx: number, dz: number): number
	local lookNagasa = math.sqrt(lookX * lookX + lookZ * lookZ)
	local nagasa = math.sqrt(dx * dx + dz * dz)
	if lookNagasa < 1e-6 or nagasa < 1e-6 then
		return 0
	end
	local fx, fz = lookX / lookNagasa, lookZ / lookNagasa
	-- 画面の右の向き（見る向き × 上）
	local rx, rz = -fz, fx
	local mae = dx * fx + dz * fz
	local migi = dx * rx + dz * rz
	return math.atan2(migi, mae)
end

-- タッチの配置（TouchLayout.compute の結果。範囲は設計の大きさ）の、印が避ける操作ボタンの範囲（実際の画面のピクセル）。
-- 通常攻撃・チャージ攻撃・ガード・奥義・ジャンプと、秘計の枚
function UtaretaMuki.sakeruOf(layout: TouchLayout.Layout): { Rect }
	local scale = layout.scale
	local result: { Rect } = {}
	local function tasu(rect: Rect)
		table.insert(result, {
			x = rect.x * scale,
			y = rect.y * scale,
			width = rect.width * scale,
			height = rect.height * scale,
		})
	end
	for _, rect in { layout.attack, layout.chargeKogeki, layout.guard, layout.ougi, layout.jump } do
		tasu(rect)
	end
	for _, rect in layout.hikei do
		tasu(rect)
	end
	return result
end

-- 印の四角（真ん中 (x, y)、一辺 ookisa）が、避ける範囲のどれかと aida より近いか
local function kakaru(x: number, y: number, ookisa: number, sakeru: { Rect }, aida: number): boolean
	local shikaku: Rect = { x = x - ookisa / 2, y = y - ookisa / 2, width = ookisa, height = ookisa }
	for _, rect in sakeru do
		if TouchLayout.overlaps(shikaku, rect, aida) then
			return true
		end
	end
	return false
end

-- 幅 width・高さ height の画面に、向き kakudo の印を置く位置。端の四角の上に置き、避ける範囲 sakeru に掛かれば同じ線の上を
-- 真ん中へ寄せる。真ん中まで寄せても掛かるなら、端の位置に置く（ふつうは起きない。UtaretaMuki.spec）
function UtaretaMuki.ichiOf(width: number, height: number, kakudo: number, sakeru: { Rect }?, params: Params?): Ichi
	local p = paramsOf(params)
	local cx, cy = width / 2, height / 2
	local vx, vy = math.sin(kakudo), -math.cos(kakudo)
	local hanbun = p.Ookisa / 2
	local hx = math.max(cx - p.Hashi - hanbun, 0)
	local hy = math.max(cy - p.Hashi - hanbun, 0)
	-- 真ん中から向きへ伸ばした線が、内側の四角に当たるまでの長さ
	local tx = if math.abs(vx) > 1e-6 then hx / math.abs(vx) else math.huge
	local ty = if math.abs(vy) > 1e-6 then hy / math.abs(vy) else math.huge
	local hashi = math.min(tx, ty)
	local list = sakeru or {}
	local kizami = math.max(p.Kizami, 1)
	local t = hashi
	while t > 0 do
		local x, y = cx + vx * t, cy + vy * t
		if not kakaru(x, y, p.Ookisa, list, p.Aida) then
			return { x = x, y = y, kakudo = kakudo }
		end
		t -= kizami
	end
	return { x = cx + vx * hashi, y = cy + vy * hashi, kakudo = kakudo }
end

-- 印が出てから t 秒の透明度の割合（0 が濃い、1 が消えた）。Byo を過ぎたら nil（片付ける）
function UtaretaMuki.toumeiOf(t: number, params: Params?): number?
	local p = paramsOf(params)
	if t < 0 or t >= p.Byo then
		return nil
	end
	local kieru = math.max(p.Kieru, 0)
	if kieru <= 0 or t < p.Byo - kieru then
		return 0
	end
	return math.clamp((t - (p.Byo - kieru)) / kieru, 0, 1)
end

return UtaretaMuki
