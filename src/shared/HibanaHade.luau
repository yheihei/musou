--!strict
-- 刃の攻撃の見た目の派手な版（#49 の PM判断 2026-10-30 23:32「刃の軌跡を、さらに派手でスタイリッシュに仕上げる」）の決め方。
-- 値は Config.luau の HibanaHade 節。描くのはサーバーの Combat/Vfx（命中の火花・締めの一閃・C4 の煙玉の炸裂・C6 の締めの衝撃）と、
-- クライアントの NageShurikenController（投げた手裏剣の残光）。判定・威力・攻撃回数・発生は変えない。Roblox の API は使わない
--
-- - workspace の Attribute の KisekiHade が false なら今までの見た目、nil か true なら派手な版（hadeOf）
-- - 締めの判定は、Config の ShimeWaza にある技（武器種・行動・段）の、一番遅い時刻の判定（同じ時刻の判定はどれも）。
--   今は手裏剣セットの6段目と C1〜C6（C3 は追い打ちの3回目、C5 は3回目の8方向、C6 は締めの球）と、ガードカウンターの返し
--   （段は GuardCounter.STEP。#56 の PM判断 2026-10-31 09:24「確定命中火花」）。時刻はサーバーとクライアントが
--   それぞれ攻撃の速さで伸び縮みさせたタイムラインの中で比べる（shimeOf・isShime）
-- - 攻撃の向きは、箱と直線は判定の向き、扇・球・輪は攻撃元から当たった体への水平の向き（mukiOf）。火花の筋はこの向きへ散らす
-- - 締めの一閃は当たった体を横切る線で、判定の形の中だけに引く（issenOf）。輪と煙と C6 の一閃も判定の半径の中に収め
--   （shogekiOf・kemuriOf）、見た目で判定の外まで届くように見せない
-- - 投げた手裏剣の残光は、投げた所より後ろへ延ばさない（zankoOf）
-- - C4 の煙玉と C4 の締めの火花は、workspace の Attribute の KemuriChosei が false なら重なりを抑える前の版（Config の
--   KemuriKyu）、nil か true なら抑えた版（Kemuri）。抑えた版は刃の体の周りに玉の縁を入れず、C4 の締めの火花の芯と暈を替える
--   （#49 の PM判断 2026-10-31 11:45。choseiOf・kemuriDefOf・hibanaOf）
-- - 命中の線の版は、workspace の Attribute の HibanaKata（kataOf。#49 の PM判断 2026-11-01 08:58「敵に攻撃を与えた時の、線みたいなのが
--   不自然」）。Suji は今までの派手な版。Hikari（既定）は命中の筋と一閃・C4 の芯から散る筋・C6 の一閃を出さず光だけにし、締めの判定は
--   判定ごとの最初の1体だけ締めの芯と暈を出す（kataHibanaOf・akusentoOf）。Tobichiri は Hikari に、外へ飛んで細りながら消える短い
--   火花を足す（tobichiriKeyOf・tobichiriMukiOf・tobichiriOf。描くのはクライアントの HibanaController）

local ActionState = require("./ActionState")
local Config = require("./Config")
local GuardCounter = require("./GuardCounter")
local HitShape = require("./HitShape")

local HibanaHade = {}

-- 派手な版かを決める workspace の Attribute（窓口の SetKisekiHade が書く）
HibanaHade.ATTRIBUTE = "KisekiHade"
-- C4 の煙玉と締めの火花の重なりを抑えた版かを決める workspace の Attribute（窓口の SetKemuriChosei が書く）
HibanaHade.CHOSEI_ATTRIBUTE = "KemuriChosei"

-- 判定の時刻を同じとみなす差（秒）
local SAME_TIME = 1e-6
-- 一閃を判定の形で切るときに、体から外へ進める刻み（スタッド）
local KIZAMI = 0.1
-- 筋の上下の角度（度）と長さの割合（0 が SujiMijikai、1 が SujiNagai）を、筋の順に繰り返す
local SUJI_AGE = { 22, -14, 32, -24, 8, -6, 28, -18 }
local SUJI_NAGASA = { 1, 0.35, 0.8, 0.15, 0.6, 0.95, 0.3, 0.7 }

-- 命中の線の版を決める workspace の Attribute（窓口の SetHibanaKata が書く）と、版の並びと既定の版
HibanaHade.KATA_ATTRIBUTE = "HibanaKata"
export type Kata = "Suji" | "Hikari" | "Tobichiri"
HibanaHade.KATA = { "Suji", "Hikari", "Tobichiri" } :: { Kata }
HibanaHade.KATA_KITEI = "Hikari" :: Kata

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

-- 当てた判定の火花の値。締め（shime）でなければ通常の火花、締めなら締めの火花で、判定の見た目 mitame が C4 の煙玉（Kemuri）なら
-- 煙玉の値（kemuriDefOf(chosei)）の Hibana で芯と暈だけを替える（筋・一閃・色は締めのまま）
function HibanaHade.hibanaOf(shime: boolean, mitame: string?, chosei: boolean): Config.HibanaHadeDef
	local section = Config.HibanaHade
	if not shime then
		return section.Tsujo
	end
	local kae = if mitame == "Kemuri" then HibanaHade.kemuriDefOf(chosei).Hibana else nil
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

-- Attribute の HibanaKata の値 value から、命中の線の版。版の名前でなければ既定の版
function HibanaHade.kataOf(value: unknown): Kata
	for _, kata in HibanaHade.KATA do
		if value == kata then
			return kata
		end
	end
	return HibanaHade.KATA_KITEI
end

-- 締めの判定の当たり（shime）が、判定ごとの最初の1体の強い当たりか。zumi はその判定でもう強い当たりを出したか。
-- C4 の煙玉（mitame が Kemuri）は芯の炸裂を強い当たりにするので、当たった体には出さない
function HibanaHade.akusentoOf(shime: boolean, mitame: string?, zumi: boolean): boolean
	return shime and mitame ~= "Kemuri" and not zumi
end

-- 線の版に合わせた火花の値（替える元の表と、光だけか締めの小さい光かごとに1つ作って使い回す）
local kataHibana: { [Config.HibanaHadeDef]: { [string]: Config.HibanaHadeDef } } = {}

-- 命中の火花の値 def（hibanaOf）を線の版 kata に合わせる。Suji なら def のまま。Hikari と Tobichiri は筋と一閃を出さず
-- （数と長さと秒を 0）、締めの当たり（shime）で強い当たり（akusento）でなければ、芯を Config の Hikari の ShimeShin・
-- ShimeShinNokori まで小さく短くして暈を出さない。通常の段と強い当たりは def の芯と暈のまま
function HibanaHade.kataHibanaOf(
	def: Config.HibanaHadeDef,
	kata: Kata,
	shime: boolean,
	akusento: boolean
): Config.HibanaHadeDef
	if kata == "Suji" then
		return def
	end
	local key = if shime and not akusento then "Ko" else "Hikari"
	local cache = kataHibana[def]
	if not cache then
		cache = {}
		kataHibana[def] = cache
	end
	local made = cache[key]
	if not made then
		local created = table.clone(def)
		created.Suji = 0
		created.SujiNokori = 0
		created.Issen = 0
		created.IssenNokori = 0
		if key == "Ko" then
			local hikari = Config.HibanaHade.Hikari
			created.Shin = math.min(def.Shin, hikari.ShimeShin)
			created.ShinNokori = math.min(def.ShinNokori, hikari.ShimeShinNokori)
			created.Kasa = 0
			created.KasaNokori = 0
		end
		cache[key] = created
		made = created
	end
	return made
end

-- 飛び散る火花（Tobichiri）の種類の名前（Config の HibanaHade.Tobichiri のキー）。締めでなければ Tsujo、強い当たりなら Akusento
function HibanaHade.tobichiriKeyOf(shime: boolean, akusento: boolean): string
	if not shime then
		return "Tsujo"
	end
	return if akusento then "Akusento" else "Shime"
end

-- 減速しながら進む割合（0 から 1。始めが速い）
local function genso(u: number): number
	return 1 - (1 - u) ^ 3
end

-- 飛び散る火花 def の、飛ばしてからの秒の割合 u（0〜1）の、先の端と後ろの端の進んだ割合（飛ぶ距離に対して）・先の幅・透明度。
-- 後ろの端は全体の Okure の割合だけ遅れて同じ減速で追い、u = 1 で先に追いつく（長さ 0）。幅は細り、透明度は 1 へ上がる
function HibanaHade.tobichiriOf(def: Config.TobichiriDef, u: number): (number, number, number, number)
	local t = math.clamp(u, 0, 1)
	local okure = math.clamp(def.Okure, 0, 0.99)
	local saki = genso(t)
	local ato = genso(math.clamp((t - okure) / (1 - okure), 0, 1))
	return saki, ato, def.Futosa * (1 - t), t * t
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

-- 水平の単位ベクトル。水平の成分が無ければ nil
local function suihei(v: vector): vector?
	local flat = vector.create(v.x, 0, v.z)
	if vector.magnitude(flat) < 1e-6 then
		return nil
	end
	return vector.normalize(flat)
end

-- 攻撃の向き（水平の単位ベクトル）。判定の形の種類 kind が箱か直線なら判定の向き look、扇・球・輪なら攻撃元 moto から当たった
-- 体の中心 center への向き。向きが決まらなければ look、それも無ければ -Z
function HibanaHade.mukiOf(kind: string, look: vector, moto: vector, center: vector): vector
	if kind ~= "Box" and kind ~= "Line" then
		local radial = suihei(center - moto)
		if radial then
			return radial
		end
	end
	return suihei(look) or vector.create(0, 0, -1)
end

-- 攻撃の向き muki（水平にして使う。無ければ -Z）を、上から見て右回りに yaw 度、上へ age 度回した単位ベクトル（飛び散る火花の向き）
function HibanaHade.tobichiriMukiOf(muki: vector, yaw: number, age: number): vector
	local flat = suihei(muki) or vector.create(0, 0, -1)
	local y = math.rad(yaw)
	local x = flat.x * math.cos(y) - flat.z * math.sin(y)
	local z = flat.x * math.sin(y) + flat.z * math.cos(y)
	local a = math.rad(age)
	return vector.create(x * math.cos(a), math.sin(a), z * math.cos(a))
end

-- count 本の筋の index 本目の、攻撃の向きからの左右の角度（度。-hiraki から hiraki まで均等に並べる）と上下の角度（度）と
-- 長さの割合（0〜1）
function HibanaHade.sujiOf(index: number, count: number, hiraki: number): (number, number, number)
	local yaw = if count <= 1 then 0 else -hiraki + 2 * hiraki * (index - 1) / (count - 1)
	local kurikaeshi = (index - 1) % #SUJI_AGE + 1
	return yaw, SUJI_AGE[kurikaeshi], SUJI_NAGASA[kurikaeshi]
end

-- 攻撃の向き muki（水平の単位ベクトル）に直交する水平の右向きを、muki の軸の周りに katamuki 度だけ回した一閃の向き
-- （正で右の端が上がる）
function HibanaHade.senOf(muki: vector, katamuki: number): vector
	local migi = vector.normalize(vector.cross(muki, vector.create(0, 1, 0)))
	local ue = vector.cross(migi, muki)
	local radians = math.rad(katamuki)
	return migi * math.cos(radians) + ue * math.sin(radians)
end

-- 点 center を通り、向き sen（単位ベクトル）に沿う一閃の、center から後ろ（-sen）と前（+sen）への長さ。
-- 判定の形 shape（原点 origin）の中にある所だけにし、両側でそれぞれ nagasa の半分まで。center が形の外か、形の中が saisho より
-- 短ければ、center を真ん中に saisho（nagasa まで）の長さにする（当たった体の上だけに引く）
function HibanaHade.issenOf(
	shape: HitShape.Shape,
	origin: HitShape.Origin,
	center: vector,
	sen: vector,
	nagasa: number,
	saisho: number
): (number, number)
	local half = math.max(nagasa, 0) / 2
	local function nobasu(sign: number): number
		local d = 0
		while d + KIZAMI <= half + 1e-9 do
			if not HitShape.test(shape, origin, center + sen * (sign * (d + KIZAMI)), 0) then
				break
			end
			d += KIZAMI
		end
		return d
	end
	local ushiro, mae = 0, 0
	if HitShape.test(shape, origin, center, 0) then
		ushiro, mae = nobasu(-1), nobasu(1)
	end
	if ushiro + mae < saisho then
		local s = math.min(saisho, math.max(nagasa, 0)) / 2
		return s, s
	end
	return ushiro, mae
end

-- C6 の締めの衝撃の、判定の半径 radius に対する、地面の輪の終わりの棒の中心の半径・後を追う輪の終わりの棒の中心の半径・
-- 一閃の片側の長さ（どれもスタッド）。輪は外の縁（中心の半径 + 幅の半分）が半径を超えない
function HibanaHade.shogekiOf(radius: number): (number, number, number)
	local def = Config.HibanaHade.Shogeki
	local wa = math.max(radius - def.Haba / 2, 0)
	local nami = math.max(radius * def.NamiSoto - def.NamiHaba / 2, 0)
	return wa, nami, radius * def.Issen
end

-- C4 の煙玉の、判定の半径 radius に対する大きさ（スタッド）。hajime は外と内の玉の出し始めの中心の距離、hajimeOkisa はその直径、
-- soto と uchi は外と内の玉の終わりの中心の距離、sotoOkisa と uchiOkisa はその直径、shin は芯の終わりの直径、suji は筋の長さ。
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
	suji: number,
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
		suji = radius * d.SujiNagasa,
	}
end

-- 投げてから kyori だけ進んだ手裏剣の残光の長さ。nagasa まで、投げた所より後ろへは延ばさない
function HibanaHade.zankoOf(kyori: number, nagasa: number): number
	return math.clamp(math.min(kyori, nagasa), 0, math.max(nagasa, 0))
end

return HibanaHade
