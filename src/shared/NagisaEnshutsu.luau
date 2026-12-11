--!strict
-- 凪紗（KariNagisa。雑賀の密偵、武器は巻物）の型の見た目の計算（#470。わいへい 2026-12-10「主要敵キャラの攻撃時のエフェクトが
-- まだなさそう」）。型の判定の形（Config.luau の Kata 節の Hits の Shape）と型の Enshutsu から、巻物の通り道の光の帯・巻き打ちの
-- 巻物の帯・影縫いの影の線と噴き上がる影の位置を決める。描くのはクライアントの描き手（KataEgaku/Nagisa.luau）。判定には
-- 関わらない（サーバーは読まない）。Roblox の API は使わない。
--
-- - 位置と帯の形は狐白の斬撃の弧（KohakuZan.luau）と同じ読み方（体の向きを前とした足もとからの前・右・高さ。点の折れ線の上に、
--   tatsu の向きに立てた外と内の 2 枚の帯）。濃さ・走る速さ・帯の細りも KohakuZan の口を使う
-- - どの帯・線も判定の形の中に収める（帯の高さ・厚み・重ねの分を含む。NagisaEnshutsu.spec.luau が HitShape で確かめる）
-- - 巻物打ち（NagisaUchi。箱）: 右の腰から体の前へ寄りながら、箱の先まで突き出す水平の帯
-- - 巻物払い（NagisaHarai。扇）: 扇の縁の内側を、右の端から左の端へ薙ぐ水平の帯
-- - 巻き打ち（NagisaMakiuchi。細い箱）: 体の前から箱の先へ、紙のように波打って伸びる平たい巻物の帯（細らせない）
-- - 影縫い（NagisaKagenui。円）: 予備動作の間、足元から外へ影の線が Kazu 本伸びる（KohakuZan.tameOf の sen）。当たりで、
--   線の上に影が噴き上がる（togeOf）
-- - 乱舞（NagisaRanbu。円）: 当たりごとに体の周りを右から左へ薙ぐ水平の帯（回るたびに向きを替える）。締めは頭の上から前の
--   地面へ叩き付ける縦の帯
-- - 秒は持たない。帯の走る速さと残る長さは型の Enshutsu の Nobi・Nokori（KohakuZan.miseruOf・kosaOf）

local Config = require("./Config")
local KohakuZan = require("./KohakuZan")

local NagisaEnshutsu = {}

export type Def = Config.KataEnshutsuDef
export type Ten = KohakuZan.Ten
export type Obi = KohakuZan.Obi

-- 帯。ten は通る順の点（節の数 + 1 個）、tatsu は帯の立つ向き、hosoru なら両端を細らせる
export type Ko = { ten: { Ten }, tatsu: Ten, obi: Obi, hosoru: boolean }

-- 影縫いの影の線 1 本（足元の moto から外の saki へ。高さ 0。描き手が地面から少し浮かせる）
export type Sen = { moto: Ten, saki: Ten }

-- 種類（型の Enshutsu の Kind。型 ID と同じ名前）
NagisaEnshutsu.UCHI = "NagisaUchi"
NagisaEnshutsu.HARAI = "NagisaHarai"
NagisaEnshutsu.MAKIUCHI = "NagisaMakiuchi"
NagisaEnshutsu.KAGENUI = "NagisaKagenui"
NagisaEnshutsu.RANBU = "NagisaRanbu"

local UE: Ten = { mae = 0, migi = 0, takasa = 1 }
local MIGI: Ten = { mae = 0, migi = 1, takasa = 0 }

-- 巻物打ち: 根元の前への距離と右へのずれの上限、箱の先と横から内へ空ける幅、高さ
local UCHI_MOTO = 1.4
local UCHI_YOKO = 1.8
local UCHI_SAKI_YOHAKU = 0.5
local UCHI_YOKO_YOHAKU = 0.8
local UCHI_TAKASA = 3.9
local UCHI_OBI: Obi = { sotoTakasa = 1.5, uchiTakasa = 0.5, sotoAtsusa = 0.3, uchiAtsusa = 0.36 }

-- 巻物払い: 扇の縁から内へ空ける幅と、両端から内へ空ける角度（度）、高さ
local HARAI_FUCHI_YOHAKU = 0.5
local HARAI_HASHI_YOHAKU = 4
local HARAI_TAKASA = 4.3
local HARAI_OBI: Obi = { sotoTakasa = 2.2, uchiTakasa = 0.7, sotoAtsusa = 0.34, uchiAtsusa = 0.4 }

-- 巻き打ち: 根元の前への距離、箱の先から内へ空ける幅、高さと波の幅・波の数（帯の端から端までに）
local MAKI_MOTO = 1.2
local MAKI_SAKI_YOHAKU = 0.5
local MAKI_TAKASA = 3.9
local MAKI_NAMI = 0.25
local MAKI_NAMI_KAZU = 1.5
-- 平たい帯（tatsu は右。帯の高さが紙の幅）。外は水色の光で広く、内は紙で狭い
local MAKI_OBI: Obi = { sotoTakasa = 1.8, uchiTakasa = 1.2, sotoAtsusa = 0.1, uchiAtsusa = 0.14 }

-- 影縫い: 影の線の根元の距離、円の縁から内へ空ける幅、線の数の下限と上限、噴き上がる影の位置（線の長さに対する割合）と高さ・太さ
local KAGE_MOTO = 1.2
local KAGE_FUCHI_YOHAKU = 0.5
local KAGE_MIN = 3
local KAGE_MAX = 10
local TOGE_ICHI = 0.6
NagisaEnshutsu.TOGE_TAKASA = 4.6
NagisaEnshutsu.TOGE_FUTOSA = 0.5
-- 影の線の太さ（細い線。予兆の円を覆わない）
NagisaEnshutsu.SEN_FUTOSA = 0.22

-- 乱舞: 薙ぐ帯の半径（判定の半径に対する割合）、片側の開き（度）、回るたびに替える向き（度）、高さ（交互）
local RANBU_HANKEI = 0.5
local RANBU_HIRAKI = 100
local RANBU_MAWARU = 144
local RANBU_TAKASA = { 4, 4.8 }
local RANBU_OBI: Obi = { sotoTakasa = 2.4, uchiTakasa = 0.8, sotoAtsusa = 0.36, uchiAtsusa = 0.42 }
-- 乱舞の締め: 叩き付ける先（判定の半径に対する割合）、弧の中心の前への距離（叩き付ける先に対する割合）、頭の上と叩き付けた先の
-- 高さ、振り始めの角度（頭の真上より後ろ。度）
local SHIME_CHAKUCHI = 0.4
local SHIME_CHUSHIN = 0.35
local SHIME_UE = 6.6
local SHIME_SHITA = 0.5
local SHIME_HAJIME = -15
local SHIME_OBI: Obi = { sotoTakasa = 1.6, uchiTakasa = 0.55, sotoAtsusa = 0.36, uchiAtsusa = 0.42 }

local function lerp(a: number, b: number, u: number): number
	return a + (b - a) * u
end

-- 弧・帯の節の数（狐白の弧と同じ下限と上限）
function NagisaEnshutsu.fushiOf(kazu: number): number
	return KohakuZan.fushiOf(kazu)
end

-- 影縫いの影の線の数
function NagisaEnshutsu.kageKazuOf(kazu: number): number
	return math.clamp(math.floor(kazu), KAGE_MIN, KAGE_MAX)
end

-- 巻物打ち。右の腰から体の前へ寄りながら箱の先まで（水平）
local function uchiNoKo(shape: Config.ShapeDef, fushi: number): Ko?
	local range, width = shape.Range, shape.Width
	if not range or not width then
		return nil
	end
	local saki = math.max(range - UCHI_SAKI_YOHAKU, UCHI_MOTO + 1)
	local yoko = math.clamp(width / 2 - UCHI_YOKO_YOHAKU, 0, UCHI_YOKO)
	local ten: { Ten } = {}
	for index = 0, fushi do
		local u = index / fushi
		ten[index + 1] = { mae = lerp(UCHI_MOTO, saki, u), migi = yoko * (1 - u) ^ 2, takasa = UCHI_TAKASA }
	end
	return { ten = ten, tatsu = UE, obi = UCHI_OBI, hosoru = true }
end

-- 巻物払い。扇の縁の内側を右の端から左の端へ（水平）
local function haraiNoKo(shape: Config.ShapeDef, fushi: number): Ko?
	local radius, angle = shape.Radius, shape.Angle
	if not radius or not angle then
		return nil
	end
	local hankei = math.max(radius - HARAI_FUCHI_YOHAKU, 0.5)
	local hiraki = math.rad(math.clamp(angle / 2 - HARAI_HASHI_YOHAKU, 1, 176))
	local ten: { Ten } = {}
	for index = 0, fushi do
		local kakudo = lerp(hiraki, -hiraki, index / fushi)
		ten[index + 1] = { mae = hankei * math.cos(kakudo), migi = hankei * math.sin(kakudo), takasa = HARAI_TAKASA }
	end
	return { ten = ten, tatsu = UE, obi = HARAI_OBI, hosoru = true }
end

-- 巻き打ち。体の前から箱の先へ、上下に波打つ平たい帯（体の真ん中の縦の面の中）
local function makiNoKo(shape: Config.ShapeDef, fushi: number): Ko?
	local range = shape.Range
	if not range then
		return nil
	end
	local saki = math.max(range - MAKI_SAKI_YOHAKU, MAKI_MOTO + 1)
	local ten: { Ten } = {}
	for index = 0, fushi do
		local u = index / fushi
		ten[index + 1] = {
			mae = lerp(MAKI_MOTO, saki, u),
			migi = 0,
			takasa = MAKI_TAKASA + MAKI_NAMI * math.sin(2 * math.pi * MAKI_NAMI_KAZU * u),
		}
	end
	return { ten = ten, tatsu = MIGI, obi = MAKI_OBI, hosoru = false }
end

-- 乱舞の ban 回目（締めでない）の薙ぎ。体の周りを右から左へ。回るたびに真ん中の向きを RANBU_MAWARU 度ずつ替える
local function ranbuNoKo(shape: Config.ShapeDef, fushi: number, ban: number): Ko?
	local radius = shape.Radius or shape.Range
	if not radius then
		return nil
	end
	local hankei = radius * RANBU_HANKEI
	local naka = math.rad((ban - 1) * RANBU_MAWARU)
	local hiraki = math.rad(RANBU_HIRAKI)
	local takasa = RANBU_TAKASA[(ban - 1) % #RANBU_TAKASA + 1]
	local ten: { Ten } = {}
	for index = 0, fushi do
		local kakudo = naka + lerp(hiraki, -hiraki, index / fushi)
		ten[index + 1] = { mae = hankei * math.cos(kakudo), migi = hankei * math.sin(kakudo), takasa = takasa }
	end
	return { ten = ten, tatsu = UE, obi = RANBU_OBI, hosoru = true }
end

-- 乱舞の締め。頭の上（少し後ろ）から前の地面へ叩き付ける縦の帯（帯は横に立てる）
local function shimeNoKo(shape: Config.ShapeDef, fushi: number): Ko?
	local radius = shape.Radius or shape.Range
	if not radius then
		return nil
	end
	local chakuchi = radius * SHIME_CHAKUCHI
	local chushin = chakuchi * SHIME_CHUSHIN
	local ten: { Ten } = {}
	for index = 0, fushi do
		local kakudo = lerp(math.rad(SHIME_HAJIME), math.pi / 2, index / fushi)
		ten[index + 1] = {
			mae = chushin + (chakuchi - chushin) * math.sin(kakudo),
			migi = 0,
			takasa = SHIME_SHITA + (SHIME_UE - SHIME_SHITA) * math.cos(kakudo),
		}
	end
	return { ten = ten, tatsu = MIGI, obi = SHIME_OBI, hosoru = true }
end

-- 種類 kind の帯。shape は型の判定の形、kazu は型の Enshutsu の Kazu（節の数）、ban は何回目の当たりか、kazuAtari は全部の
-- 当たりの数（乱舞の ban == kazuAtari が締め）。影縫い・ほかの種類と、形の合わない判定は nil
function NagisaEnshutsu.koOf(kind: string, shape: Config.ShapeDef, kazu: number, ban: number, kazuAtari: number): Ko?
	local fushi = NagisaEnshutsu.fushiOf(kazu)
	if kind == NagisaEnshutsu.UCHI then
		return uchiNoKo(shape, fushi)
	elseif kind == NagisaEnshutsu.HARAI then
		return haraiNoKo(shape, fushi)
	elseif kind == NagisaEnshutsu.MAKIUCHI then
		return makiNoKo(shape, fushi)
	elseif kind == NagisaEnshutsu.RANBU then
		return if ban >= kazuAtari then shimeNoKo(shape, fushi) else ranbuNoKo(shape, fushi, ban)
	end
	return nil
end

-- 影縫いの影の線。足元から外へ、前を 1 本目に等しい角度で Kazu 本（形の合わない判定は空）
function NagisaEnshutsu.senOf(shape: Config.ShapeDef, kazu: number): { Sen }
	local radius = shape.Radius
	if not radius then
		return {}
	end
	local soto = math.max(radius - KAGE_FUCHI_YOHAKU, KAGE_MOTO + 0.5)
	local hon = NagisaEnshutsu.kageKazuOf(kazu)
	local list: { Sen } = {}
	for index = 1, hon do
		local kakudo = 2 * math.pi * (index - 1) / hon
		local c, s = math.cos(kakudo), math.sin(kakudo)
		list[index] = {
			moto = { mae = KAGE_MOTO * c, migi = KAGE_MOTO * s, takasa = 0 },
			saki = { mae = soto * c, migi = soto * s, takasa = 0 },
		}
	end
	return list
end

-- 影縫いの当たりで影が噴き上がる所（線ごとに 1 つ。地面の上の位置）
function NagisaEnshutsu.togeOf(sen: Sen): Ten
	return {
		mae = lerp(sen.moto.mae, sen.saki.mae, TOGE_ICHI),
		migi = lerp(sen.moto.migi, sen.saki.migi, TOGE_ICHI),
		takasa = 0,
	}
end

-- 地面に広がる輪（dogu.hirogaruWa）の部品の数（KataEnshutsuController の WA_KAZU）
NagisaEnshutsu.WA_BUHIN = 24

-- 描き手が 1 つの型の 1 回の当たりで作る部品（dogu.buhin）のいちばん多い数。帯 2 枚 × 節の数、火花・煙を散らす元 1 つ（巻物打ち・
-- 巻き打ち・影縫い・乱舞の締め）、広がる輪（影縫い・乱舞の締め）。影縫いは帯の代わりに影の線と噴き上がる影が 1 本ずつ
-- （描き手 KataEgaku/Nagisa.luau を変えたら合わせる。Studio の実測は workspace.KataOmosa）
function NagisaEnshutsu.buhinKazuOf(kind: string, kazu: number): number
	if kind == NagisaEnshutsu.KAGENUI then
		return NagisaEnshutsu.kageKazuOf(kazu) * 2 + 1 + NagisaEnshutsu.WA_BUHIN
	end
	local obi = NagisaEnshutsu.fushiOf(kazu) * 2
	if kind == NagisaEnshutsu.HARAI then
		return obi
	elseif kind == NagisaEnshutsu.RANBU then
		return obi + 1 + NagisaEnshutsu.WA_BUHIN
	end
	return obi + 1
end

-- 当たりから t 秒の、帯の見えている範囲（0〜1。始めの端から）と濃さ（狐白の弧と同じ）
function NagisaEnshutsu.miseruOf(def: Def, t: number): number
	return KohakuZan.miseruOf(def, t)
end

function NagisaEnshutsu.kosaOf(def: Def, t: number): number
	return KohakuZan.kosaOf(def, t)
end

-- 当たりから t 秒の、噴き上がる影の高さの割合（0〜1。Nobi 秒で伸びきる。始めが速い）
function NagisaEnshutsu.nobiOf(def: Def, t: number): number
	local a = math.clamp(t / def.Nobi, 0, 1)
	return 1 - (1 - a) ^ 2
end

return NagisaEnshutsu
