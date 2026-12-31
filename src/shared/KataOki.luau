--!strict
-- 置く当たり（#413。久遠の猫の目と鬼火。型の欄 Oki。Config.luau の KataOkiDef）の決まり。Roblox の API は使わない。
-- 動かすのはサーバーの KataOkiService。
--
-- - Yomi（猫の目）: 型を出し始めた時の相手の位置と水平の速さから、byo 秒後（型の予備動作の秒）にいる所を読む。将から Made より
--   遠ければ、将から読んだ所へ向けて Made の所（yomiOf）
-- - Oi（鬼火）: 火の玉は 1 コマごとに相手の方へ Hayasa × 秒だけ進む（追い越さない。oiSusumu）。相手に Chikaku まで寄るか、
--   放ってから Oi 秒経つか、将から Made 離れたら止まる（oiTomaru）。止まってから Kotei 秒で落ちる
-- - Ashimoto（続けて置く当たり。#693）: 相手の今の足元（Made まで。速さは読まない）に印を置き、Kotei 秒で落ちる。これを
--   Repeat 回くり返す。置く時刻は okuTimesOf

local Config = require("./Config")
local KataHayasa = require("./KataHayasa")

export type Def = Config.KataOkiDef

local KataOki = {}

-- Kind の名前
KataOki.YOMI = "Yomi"
KataOki.OI = "Oi"
KataOki.ASHIMOTO = "Ashimoto"

local function kyoriOf(ax: number, az: number, bx: number, bz: number): number
	local dx, dz = bx - ax, bz - az
	return math.sqrt(dx * dx + dz * dz)
end

-- 猫の目で置く所。将の位置（kx, kz）・相手の位置（ax, az）と水平の速さ（vx, vz）・当たるまでの秒 byo
function KataOki.yomiOf(
	def: Def,
	kx: number,
	kz: number,
	ax: number,
	az: number,
	vx: number,
	vz: number,
	byo: number
): (number, number)
	local t = math.max(byo, 0)
	local px, pz = ax + vx * t, az + vz * t
	local kyori = kyoriOf(kx, kz, px, pz)
	if kyori > def.Made and kyori > 1e-6 then
		local wari = def.Made / kyori
		return kx + (px - kx) * wari, kz + (pz - kz) * wari
	end
	return px, pz
end

-- 鬼火の火の玉（bx, bz）を、相手（ax, az）の方へ dt 秒だけ進めた水平の位置。相手を追い越さない
function KataOki.oiSusumu(def: Def, bx: number, bz: number, ax: number, az: number, dt: number): (number, number)
	local kyori = kyoriOf(bx, bz, ax, az)
	local susumu = math.min((def.Hayasa or 0) * math.max(dt, 0), kyori)
	if kyori <= 1e-6 or susumu <= 0 then
		return bx, bz
	end
	return bx + (ax - bx) / kyori * susumu, bz + (az - bz) / kyori * susumu
end

-- 鬼火の火の玉（bx, bz）が止まるか。相手（ax, az）に Chikaku まで寄った・放ってから keika 秒が Oi 以上・将（kx, kz）から
-- Made 以上離れた、のどれか
function KataOki.oiTomaru(
	def: Def,
	bx: number,
	bz: number,
	ax: number,
	az: number,
	keika: number,
	kx: number,
	kz: number
): boolean
	return kyoriOf(bx, bz, ax, az) <= (def.Chikaku or 0)
		or keika >= (def.Oi or 0)
		or kyoriOf(bx, bz, kx, kz) >= def.Made
end

-- 続けて置く当たり（Ashimoto。#693）の、印を置く時刻（型を出し始めてからの秒）の並び。予備動作の終わりから Delay 秒後に 1 つ目、
-- その後は Interval 秒ごとに Repeat 個。攻撃の速さ attackSpeed（型の Tosoku なら割らない）と型の速さの写し utsushi
-- （Kata.utsushiOf）で、判定（Hits）と同じに縮む。Ashimoto でない型は空
function KataOki.okuTimesOf(kata: Config.KataDef, attackSpeed: number, utsushi: KataHayasa.Utsushi?): { number }
	local list: { number } = {}
	local def = kata.Oki
	if not def or def.Kind ~= KataOki.ASHIMOTO then
		return list
	end
	local bai = if kata.Tosoku then 1 else attackSpeed
	local hajime, aida = kata.YobiDosa + (def.Delay or 0), def.Interval or 0
	for ban = 1, def.Repeat or 1 do
		table.insert(list, KataHayasa.jitsuOf(utsushi, (hajime + (ban - 1) * aida) / bai))
	end
	return list
end

-- 鬼火と続けて置く当たりの、印を出してから落ちるまでの秒
function KataOki.koteiOf(def: Def): number
	return math.max(def.Kotei or 0, 0)
end

-- 当てる判定の威力（防御で軽減する前）。Atari の Power × 将の攻撃
function KataOki.iryokuOf(def: Def, attack: number): number
	return def.Atari.Power * attack
end

return KataOki
