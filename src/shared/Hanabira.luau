--!strict
-- 花吹雪の花びらの舞い方（#208 の本人の試遊 2026-11-29「花びらがもう少しちゃんとして派手に」）。結の型の判定（扇形・輪）の
-- 原点から、花びらの形の薄い部品を判定の端まで舞わせて落とす。ここは 1 枚ごとの道筋だけを決める（Roblox の API は使わない）。
-- 描くのは各端末の HanabiraController、合図はサーバーの Combat/Vfx.hanafubuki、値は Config.luau の Kata 節の Hanafubuki の Hanabira
--
-- - 花びらは原点（扇の前）から、扇形の開きの中（輪は全周）の向きへ出て、始めは速く、端へ近づくほど遅くなる
-- - 届く先は判定の端の Uchi 倍〜1 倍。端へ寄るほど多い（判定の端まで花びらが舞って見えるように）
-- - 高さは出した高さから前半でふわりと浮き、ひらひらと足もとの近くまで落ちる。進む向きの横へ揺れ、ずっと回り続ける
-- - 出る時刻は Dasu 秒の中にばらし、終わりの Kie の割合で薄くして消す

local Hanabira = {}

-- 浮き終わる時点（舞いの割合）と、消える時の足もとからの高さ
local UKI_MADE = 0.55
local NOKORI_TAKASA = 0.25

-- 舞い方の値（Config.luau の Kata 節の Hanafubuki の Hanabira と同じ欄）
export type Def = {
	Jumyo: number,
	Dasu: number,
	Uchi: number,
	Uki: number,
	Yure: number,
	Kie: number,
	Mawari: number,
}

-- 1 枚の花びら。kaku は判定の正面から右への角度（ラジアン）、todoku は届く先までの水平の距離、okure は出るまでの秒、
-- jumyo は出てから消えるまでの秒、takasa は出す高さ（足もとから）、uki は浮く高さ、yure・yureHayasa・yureIso は横揺れの幅と
-- 速さ（1 回の舞いの間の往復の数）と位相、mawari は軸ごとの回る速さ（ラジアン/秒）、iso は軸ごとの始めの角度、iro は色の混ぜ具合
-- （0 で始めの色、1 で終わりの色）、okisa は大きさの倍率
export type Tane = {
	kaku: number,
	todoku: number,
	okure: number,
	jumyo: number,
	takasa: number,
	uki: number,
	yure: number,
	yureHayasa: number,
	yureIso: number,
	mawari: vector,
	iso: vector,
	iro: number,
	okisa: number,
}

-- ある時刻の花びら。migi・ue・mae は判定の原点の足もとから見た位置（右・上・前）、kaiten は軸ごとの角度（ラジアン）、
-- toumei は透明度（0 で見える、1 で見えない）
export type Jotai = {
	migi: number,
	ue: number,
	mae: number,
	kaiten: vector,
	toumei: number,
}

-- 花びら 1 枚の種を作る。rand は 0 以上 1 未満の数を返す関数。hirogari は扇形の開きの半分（度。輪は 180）、todoku は判定の端までの
-- 距離、takasa は出す高さ
function Hanabira.tane(rand: () -> number, hirogari: number, todoku: number, takasa: number, def: Def): Tane
	local haba = math.rad(math.clamp(hirogari, 0, 180))
	local function furi(): number
		return rand() * 2 - 1
	end
	return {
		kaku = furi() * haba,
		-- 端へ寄るほど多い（平方根）
		todoku = todoku * (def.Uchi + (1 - def.Uchi) * math.sqrt(rand())),
		okure = rand() * def.Dasu,
		jumyo = def.Jumyo * (0.75 + 0.25 * rand()),
		takasa = math.max(0.5, takasa + furi() * 1.2),
		uki = def.Uki * (0.3 + 0.7 * rand()),
		yure = def.Yure * (0.4 + 0.6 * rand()),
		yureHayasa = 1 + rand() * 1.5,
		yureIso = rand() * math.pi * 2,
		mawari = vector.create(furi() * def.Mawari, furi() * def.Mawari, furi() * def.Mawari),
		iso = vector.create(rand() * math.pi * 2, rand() * math.pi * 2, rand() * math.pi * 2),
		iro = rand(),
		okisa = 0.7 + 0.6 * rand(),
	}
end

-- 合図からの秒 t の花びら。まだ出ていない（okure の前）か、消えた後なら nil
function Hanabira.jotaiOf(tane: Tane, t: number, def: Def): Jotai?
	local keika = t - tane.okure
	if keika < 0 or keika >= tane.jumyo then
		return nil
	end
	local wari = keika / tane.jumyo
	-- 始めは速く、端へ近づくほど遅く
	local susumi = 1 - (1 - wari) ^ 2.4
	local kyori = tane.todoku * susumi
	local yoko = tane.yure * wari * math.sin(tane.yureIso + wari * tane.yureHayasa * math.pi * 2)
	local sin, cos = math.sin(tane.kaku), math.cos(tane.kaku)
	-- 前半でふわりと浮き（UKI_MADE まで）、出した高さから足もとの近くまで落ちる
	local uki = if wari < UKI_MADE then tane.uki * math.sin(math.pi * wari / UKI_MADE) else 0
	local ue = tane.takasa * (1 - wari ^ 1.6) + NOKORI_TAKASA + uki
	local toumei = if wari > 1 - def.Kie then (wari - (1 - def.Kie)) / def.Kie else 0
	return {
		migi = sin * kyori + cos * yoko,
		ue = ue,
		mae = cos * kyori - sin * yoko,
		kaiten = tane.iso + tane.mawari * keika,
		toumei = math.clamp(toumei, 0, 1),
	}
end

-- 全部の花びらが消えるまでの秒（合図から）
function Hanabira.owariOf(def: Def): number
	return def.Dasu + def.Jumyo
end

-- 出す枚数。moto は元の枚数、bai は端末の倍率（タッチの端末は軽くする）。1 枚は出す
function Hanabira.kazuOf(moto: number, bai: number): number
	return math.max(1, math.floor(moto * bai + 0.5))
end

return Hanabira
