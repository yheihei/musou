--!strict
-- 刃の攻撃の見た目の派手な版（#49 の PM判断 2026-10-30 23:32「刃の軌跡を、さらに派手でスタイリッシュに仕上げる」）の決め方。
-- 値は Config.luau の HibanaHade 節。描くのはサーバーの Combat/Vfx（命中の光・C4 の煙玉の炸裂・C6 の締めの衝撃）と、
-- クライアントの HibanaController（命中の波紋）と NageShurikenController（投げた手裏剣の残光）。判定・威力・攻撃回数・発生は
-- 変えない。Roblox の API は使わない
--
-- - workspace の Attribute の KisekiHade が false なら今までの見た目、nil か true なら派手な版（hadeOf）
-- - 締めの判定は、Config の ShimeWaza にある技（武器種・行動・段）の、一番遅い時刻の判定（同じ時刻の判定はどれも）。
--   今はどの武器種も6段目と C1〜C6（C3 は追い打ちの3回目、C5 は手裏剣セットが3回目の8方向でほかは締めの払い、
--   C6 は締めの球）と、ガードカウンターの返し（段は GuardCounter.STEP。#56 の PM判断 2026-10-31 09:24「確定命中火花」）。時刻はサーバーとクライアントが
--   それぞれ攻撃の速さで伸び縮みさせたタイムラインの中で比べる（shimeOf・isShime）
-- - 命中は光（芯と暈）と波紋（カメラへ向けた細い輪）で見せ、棒の線（前の命中の筋・一閃、C4 の芯から散る筋、C6 の一閃）は
--   出さない（#49 の PM判断 2026-11-01 09:40。本人「敵に攻撃を与えた時の、線みたいなのが不自然」「光るのはいい」）。締めは
--   同じ技の1回の締めで最初の1体だけ強く光らせ、ほかの体は少し大きい光にする（akusentoOf・hibanaOf・hamonKeyOf）。波紋は
--   減速しながら広がり、細くなって消える（hamonOf）。カメラから見てプレイヤーより手前の波紋は、プレイヤーの所に出したときの
--   画面の大きさまで縮め、手前の敵の輪が画面を横切らないようにする（hamonChikaOf）
-- - 輪と煙は判定の半径の中に収め（shogekiOf・kemuriOf）、見た目で判定の外まで届くように見せない
-- - 投げた手裏剣の残光は、投げた所より後ろへ延ばさない（zankoOf）
-- - C4 の煙玉と C4 の締めの火花は、workspace の Attribute の KemuriChosei が false なら重なりを抑える前の版（Config の
--   KemuriKyu）、nil か true なら抑えた版（Kemuri）。抑えた版は刃の体の周りに玉の縁を入れず、C4 の締めの火花の芯と暈を替える
--   （#49 の PM判断 2026-10-31 11:45。choseiOf・kemuriDefOf・hibanaOf）

local ActionState = require("./ActionState")
local Config = require("./Config")
local GuardCounter = require("./GuardCounter")

local HibanaHade = {}

-- 派手な版かを決める workspace の Attribute（窓口の SetKisekiHade が書く）
HibanaHade.ATTRIBUTE = "KisekiHade"
-- C4 の煙玉と締めの火花の重なりを抑えた版かを決める workspace の Attribute（窓口の SetKemuriChosei が書く）
HibanaHade.CHOSEI_ATTRIBUTE = "KemuriChosei"

-- 判定の時刻を同じとみなす差（秒）
local SAME_TIME = 1e-6

-- Attribute の値 value から、派手な版を出すか。false のときだけ今までの見た目
function HibanaHade.hadeOf(value: unknown): boolean
	return value ~= false
end

-- Attribute の KemuriChosei の値 value から、C4 の煙玉と締めの火花を重なりを抑えた版にするか。false のときだけ抑える前の版
function HibanaHade.choseiOf(value: unknown): boolean
	return value ~= false
end

-- C4 の煙玉の値。chosei（choseiOf）なら重なりを抑えた版、でなければ抑える前の版
function HibanaHade.kemuriDefOf(chosei: boolean): Config.KemuriHadeDef
	return if chosei then Config.HibanaHade.Kemuri else Config.HibanaHade.KemuriKyu
end

-- 締めの火花を C4 用に替えたもの（替える元の表ごとに1つ作って使い回す）
local kemuriHibana: { [Config.KemuriHibanaDef]: Config.HibanaHadeDef } = {}

-- 締めの判定の当たり（shime）が、強い当たり（同じ技の1回の締めの最初の1体）か。zumi はその締めでもう強い当たりを出したか。
-- C4 の煙玉（mitame が Kemuri）と刃の爆煙（Bakuen。#579）は芯の炸裂と大きな波紋を強い当たりにするので、当たった体には出さない
function HibanaHade.akusentoOf(shime: boolean, mitame: string?, zumi: boolean): boolean
	return shime and mitame ~= "Kemuri" and mitame ~= "Bakuen" and not zumi
end

-- 当てた判定の光の値。締め（shime）でなければ通常の光。締めなら、強い当たり（akusento。akusentoOf）は締めの光（Shime）、
-- ほかの体は少し大きい光（ShimeKo）。判定の見た目 mitame が C4 の煙玉（Kemuri）なら、煙玉の値（kemuriDefOf(chosei)）の Hibana で
-- 締めの光の芯と暈を替え（色は締めのまま）、Hibana の無い抑える前の版は締めの光のまま
function HibanaHade.hibanaOf(shime: boolean, mitame: string?, chosei: boolean, akusento: boolean): Config.HibanaHadeDef
	local section = Config.HibanaHade
	if not shime then
		return section.Tsujo
	end
	if mitame ~= "Kemuri" and mitame ~= "Bakuen" then
		return if akusento then section.Shime else section.ShimeKo
	end
	local kae = HibanaHade.kemuriDefOf(chosei).Hibana
	if not kae then
		return section.Shime
	end
	local def = kemuriHibana[kae]
	if not def then
		local created = table.clone(section.Shime)
		created.Shin = kae.Shin
		created.ShinNokori = kae.ShinNokori
		created.Kasa = kae.Kasa
		kemuriHibana[kae] = created
		def = created
	end
	return def
end

-- 命中の波紋の種類（Config の HibanaHade.Hamon のキー）。締めでなければ Tsujo、強い当たりなら Akusento、ほかの締めは Shime
function HibanaHade.hamonKeyOf(shime: boolean, akusento: boolean): string
	if not shime then
		return "Tsujo"
	end
	return if akusento then "Akusento" else "Shime"
end

-- 波紋 def の、出してからの秒の割合 u（0〜1）の、輪の半径（スタッド）・線の太さ（ピクセル）・輪の透明度・輪の中の透明度。
-- 半径は始めが速く減速しながら Hajime から Owari まで広がり、太さは細り、輪の透明度は終わりへ向けて 1 へ上がる。輪の中は
-- Naka から NakaNokori の割合までに 1 へ上がる
function HibanaHade.hamonOf(def: Config.HamonDef, u: number): (number, number, number, number)
	local t = math.clamp(u, 0, 1)
	local hirogari = 1 - (1 - t) ^ 3
	local naka = math.clamp(t / math.max(def.NakaNokori, 1e-6), 0, 1)
	return def.Hajime + (def.Owari - def.Hajime) * hirogari,
		def.Futosa * (1 - t),
		t * t,
		def.Naka + (1 - def.Naka) * naka
end

-- 波紋の種類 key（hamonKeyOf）の値。無い種類なら nil
function HibanaHade.hamonDefOf(key: string): Config.HamonDef?
	return (Config.HibanaHade.Hamon :: any)[key]
end

-- カメラから kyori の所に出す波紋の半径 hankei を、カメラからプレイヤーまでの距離 kijun より手前なら、プレイヤーの所に出したときの
-- 画面の大きさになるよう縮めた半径。プレイヤーより奥の波紋と、kijun が分からない（0 以下）ときはそのまま
function HibanaHade.hamonChikaOf(hankei: number, kyori: number, kijun: number): number
	if kijun <= 0 or kyori >= kijun then
		return hankei
	end
	return hankei * math.max(kyori, 0) / kijun
end

-- 武器種 bukishu の行動 action（段か C の番号 step）が、締めの判定を持つ技か
-- （ガードカウンターは段 GuardCounter.STEP で引く）
function HibanaHade.shimeWazaOf(bukishu: string, action: string, step: number?): boolean
	local dan = GuardCounter.stepOf(action, step)
	if type(dan) ~= "number" then
		return false
	end
	local set = Config.HibanaHade.ShimeWaza[bukishu]
	local steps = set and set[action]
	return steps ~= nil and steps[dan] == true
end

-- タイムライン timeline の一番遅い判定の時刻（行動の開始からの秒）。判定が無ければ nil
function HibanaHade.shimeAtOf(timeline: ActionState.Timeline): number?
	local latest: number? = nil
	for _, scheduled in ActionState.hits(timeline) do
		if latest == nil or scheduled.at > latest then
			latest = scheduled.at
		end
	end
	return latest
end

-- 武器種 bukishu の行動 action（step）の、伸び縮みさせたタイムライン timeline の締めの時刻。締めを持たない技は nil
function HibanaHade.shimeOf(bukishu: string, action: string, step: number?, timeline: ActionState.Timeline): number?
	if not HibanaHade.shimeWazaOf(bukishu, action, step) then
		return nil
	end
	return HibanaHade.shimeAtOf(timeline)
end

-- 時刻 at の判定が締めか（shimeAt は shimeOf の時刻）
function HibanaHade.isShime(at: number, shimeAt: number?): boolean
	return shimeAt ~= nil and math.abs(at - shimeAt) <= SAME_TIME
end

-- C6 の締めの衝撃の、判定の半径 radius に対する、地面の輪の終わりの棒の中心の半径・後を追う輪の終わりの棒の中心の半径
-- （どちらもスタッド）。輪は外の縁（中心の半径 + 幅の半分）が半径を超えない
function HibanaHade.shogekiOf(radius: number): (number, number)
	local def = Config.HibanaHade.Shogeki
	local wa = math.max(radius - def.Haba / 2, 0)
	local nami = math.max(radius * def.NamiSoto - def.NamiHaba / 2, 0)
	return wa, nami
end

-- C4 の煙玉の、判定の半径 radius に対する大きさ（スタッド）。hajime は外と内の玉の出し始めの中心の距離、hajimeOkisa はその直径、
-- soto と uchi は外と内の玉の終わりの中心の距離、sotoOkisa と uchiOkisa はその直径、shin は芯の終わりの直径。
-- 玉の中心の距離は、縁が中心から Nuke より内へ入らない所まで外へずらす（出し始めと終わりの間は距離と直径を同じ割合で
-- 動かすので、両端で入らなければ途中も入らない）
export type KemuriOkisa = {
	hajime: number,
	hajimeOkisa: number,
	soto: number,
	sotoOkisa: number,
	uchi: number,
	uchiOkisa: number,
	shin: number,
}

-- 煙玉の値 def（省くと重なりを抑えた版）で、判定の半径 radius の大きさを決める
function HibanaHade.kemuriOf(radius: number, def: Config.KemuriHadeDef?): KemuriOkisa
	local d = def or Config.HibanaHade.Kemuri
	-- Nuke が 0 ならずらさない（中心に重ねてよい。抑える前の版）
	local function kyoriOf(kyori: number, okisa: number): number
		if d.Nuke <= 0 then
			return kyori
		end
		return math.max(kyori, d.Nuke + okisa / 2)
	end
	local sotoOkisa = radius * d.Okisa
	local uchiOkisa = radius * d.UchiOkisa
	return {
		hajime = kyoriOf(radius * d.Hajime, d.HajimeOkisa),
		hajimeOkisa = d.HajimeOkisa,
		soto = kyoriOf(radius * d.Kyori, sotoOkisa),
		sotoOkisa = sotoOkisa,
		uchi = kyoriOf(radius * d.UchiKyori, uchiOkisa),
		uchiOkisa = uchiOkisa,
		shin = radius * d.Shin,
	}
end

-- 投げてから kyori だけ進んだ手裏剣の残光の長さ。nagasa まで、投げた所より後ろへは延ばさない
function HibanaHade.zankoOf(kyori: number, nagasa: number): number
	return math.clamp(math.min(kyori, nagasa), 0, math.max(nagasa, 0))
end

return HibanaHade
