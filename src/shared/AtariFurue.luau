--!strict
-- 自分の攻撃が当たった体の震えと留めの計算（#633 の PM判断 2026-12-25。桜井氏の動画 #047「受けた側を大きく震わせる。やられ判定は
-- 動かさず、見た目だけ」）。サーバーの Vfx.hit が当てた体の光（Highlight）に印と Attribute を付け、当てた本人の画面の
-- AtariFurueController が読んで体をずらす。値は Config.luau の AtariFurue 節。Roblox の API は使わない

local Config = require("./Config")

local AtariFurue = {}

-- プレイヤーの当たりの光に付ける印（CollectionService のタグ）と、その Attribute。DARE は当てた人の UserId、OMOSA は手応えの重さ
-- （Tegotae.Omosa。知らせない判定は Karui）
AtariFurue.TAG = "AtariHikari"
AtariFurue.DARE = "Dare"
AtariFurue.OMOSA = "Omosa"

-- 手応えの重さ omosa の形
function AtariFurue.kataOf(omosa: unknown): Config.AtariFurueKata
	local params = Config.AtariFurue
	return if omosa == "Shime"
		then params.Shime
		elseif omosa == "Tame" then params.Tame
		elseif omosa == "Ougi" then params.Ougi
		else params.Karui
end

-- 当たってから keika 秒の、横のずれ（スタッド。左右を入れ替えながら小さく収まる）。kyori はカメラからの距離で、遠いほど大きく
-- 震わせて、画面の中の幅を近い体とそろえる
function AtariFurue.zureOf(kata: Config.AtariFurueKata, keika: number, kyori: number): number
	if keika < 0 or keika >= kata.Byo then
		return 0
	end
	local params = Config.AtariFurue
	local nokori = 1 - keika / kata.Byo
	local muki = if math.floor(keika / params.Kirikae) % 2 == 0 then 1 else -1
	return kata.Haba * nokori * nokori * muki * math.clamp(kyori / params.Kijun, 1, params.Enkin)
end

-- 当たってから keika 秒に、当たった所に留めておく度合い（1 で留めたまま、0 で本当の位置）。Tome 秒の後は、弾けるように離れる
function AtariFurue.tomeOf(kata: Config.AtariFurueKata, keika: number): number
	if keika < kata.Tome then
		return 1
	end
	if kata.Oitsuki <= 0 or keika >= kata.Tome + kata.Oitsuki then
		return 0
	end
	local nokori = 1 - (keika - kata.Tome) / kata.Oitsuki
	return nokori * nokori
end

-- 震えも留めも終わったか
function AtariFurue.owattaKa(kata: Config.AtariFurueKata, keika: number): boolean
	return keika >= math.max(kata.Byo, kata.Tome + kata.Oitsuki)
end

return AtariFurue
