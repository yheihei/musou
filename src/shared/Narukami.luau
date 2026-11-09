--!strict
-- 味方首領ハヤテの相棒の鷹ナルカミ（#143）の、動きの計算。見た目だけで、判定・AI・体力・撃破には触れない。
-- 描くのはクライアントの NarukamiController で、値は Config.luau の Narukami 節にある。Roblox の API は使わない。
--
-- - 普段（Mawaru）はハヤテの上で輪を描いて羽ばたく（mawariOf）
-- - ハヤテが型を出すと（判定の時刻 hanteiAt）、判定の時刻に合わせて、ハヤテの狙う向きの先へ急降下し（Kyuko）、
--   そのまま抜けて輪へ戻る（Kaeru）。型を知るのが遅れたら短い急降下にし、判定の時刻を過ぎて間に合わない型には飛ばない
-- - ハヤテが止まって戦っていない間（shizukaOf）は、左の前腕へ降りて（Oriru）止まる（Tomaru）。動くか型を出すと飛び立つ（Kaeru）
-- - 位置は状態ごとの2次ベジェで、状態の変わり目でつながる（ichiOf）。羽ばたきの角度は状態で決まる（haneOf）

local Config = require("./Config")

export type Params = Config.NarukamiSection

-- ワールドの位置か向き
export type Point = { x: number, y: number, z: number }

-- 鷹の状態。輪を描く・急降下・輪へ戻る・腕へ降りる・腕に止まる
export type Kind = "Mawaru" | "Kyuko" | "Kaeru" | "Oriru" | "Tomaru"

-- 今の状態。時刻はどれも同じ時間軸（サーバーの時刻）。Mawaru と Tomaru の終わりは無い（math.huge）
export type Jotai = {
	kind: Kind,
	hajime: number,
	owari: number,
	-- 動き始めの位置
	kara: Point,
	-- 急降下の先（Kyuko）
	saki: Point?,
	-- 急降下を抜ける水平の向き（急降下の後の Kaeru）
	muki: Point?,
	-- 読み終えた型の判定の時刻（同じ型で2回飛ばない）
	yonda: number?,
}

-- 1フレームの入力
export type Nyuryoku = {
	now: number,
	-- 今の型の判定の時刻（個体の Attribute の KataHanteiAt）。出していなければ nil
	hanteiAt: number?,
	-- 止まって戦っていないか（shizukaOf）
	shizuka: boolean,
	-- 止まれる腕があるか
	ude: boolean,
	-- 鷹の今の位置
	ichi: Point,
	-- 今急降下するなら向かう先（kyukoSakiOf）
	saki: Point,
}

-- 片方の翼の角度（度）。ue は肩で翼の先を上げる角度、ushiro は肩で後ろへ流す角度、hineri は前の縁を上げる捻り、
-- hiji は肘で外の板を上げる角度
export type Hane = {
	ue: number,
	ushiro: number,
	hineri: number,
	hiji: number,
}

local Narukami = {}

local TAU = 2 * math.pi

local function bezier(a: Point, c: Point, b: Point, u: number): Point
	local v = 1 - u
	return {
		x = v * v * a.x + 2 * v * u * c.x + u * u * b.x,
		y = v * v * a.y + 2 * v * u * c.y + u * u * b.y,
		z = v * v * a.z + 2 * v * u * c.z + u * u * b.z,
	}
end

-- (x, z) を長さ 1 に。長さが無ければ nil
local function flatUnit(x: number, z: number): (number?, number?)
	local length = math.sqrt(x * x + z * z)
	if length < 1e-6 then
		return nil, nil
	end
	return x / length, z / length
end

-- 輪の上の位置。(x, y, z) はハヤテの根元の部品の位置、t は時刻（秒）
function Narukami.mawariOf(x: number, y: number, z: number, t: number, params: Params?): Point
	local m = (params or Config.Narukami).Mawari
	local angle = TAU * t / m.Shuki
	return {
		x = x + math.cos(angle) * m.Radius,
		y = y + m.Height + math.sin(TAU * t / m.YureShuki) * m.Yure,
		z = z + math.sin(angle) * m.Radius,
	}
end

-- 急降下の先。(x, y, z) はハヤテの根元の部品の位置、(lookX, lookZ) はハヤテの正面の水平の向き（狙う相手の方を向いて型を出す）。
-- 向きが無ければ -Z を正面にする
function Narukami.kyukoSakiOf(x: number, y: number, z: number, lookX: number, lookZ: number, params: Params?): Point
	local k = (params or Config.Narukami).Kyuko
	local ux, uz = flatUnit(lookX, lookZ)
	return {
		x = x + (ux or 0) * k.Kyori,
		y = y + k.Takasa,
		z = z + (uz or -1) * k.Kyori,
	}
end

-- 止まって戦っていないか。now は今の時刻、ugoitaAt はハヤテが最後に動いた時刻、hanteiAt は最後の型の判定の時刻（まだ先の
-- 時刻なら型を出している最中）。どちらからも Tomaru 節の Machi 秒たっていれば true
function Narukami.shizukaOf(now: number, ugoitaAt: number, hanteiAt: number?, params: Params?): boolean
	local machi = (params or Config.Narukami).Tomaru.Machi
	return now - ugoitaAt >= machi and (hanteiAt == nil or now - hanteiAt >= machi)
end

-- 出たばかりの鷹の状態。yonda は今の型の判定の時刻（出る前の型には飛ばない）
function Narukami.newJotai(now: number, ichi: Point, yonda: number?): Jotai
	return { kind = "Mawaru", hajime = now, owari = math.huge, kara = ichi, yonda = yonda }
end

-- 次の状態。変わらなければ同じ表を返す
function Narukami.tsugi(jotai: Jotai, input: Nyuryoku, params: Params?): Jotai
	local p = params or Config.Narukami
	local now = input.now
	local hanteiAt = input.hanteiAt
	local yonda = jotai.yonda
	if hanteiAt ~= nil and hanteiAt ~= yonda then
		if now >= hanteiAt + p.Kyuko.Okure then
			-- 間に合わない型には飛ばない
			yonda = hanteiAt
			jotai = {
				kind = jotai.kind,
				hajime = jotai.hajime,
				owari = jotai.owari,
				kara = jotai.kara,
				saki = jotai.saki,
				muki = jotai.muki,
				yonda = yonda,
			}
		elseif now >= hanteiAt - p.Kyuko.Jikan then
			return {
				kind = "Kyuko",
				hajime = now,
				owari = math.max(hanteiAt, now + p.Kyuko.MinJikan),
				kara = input.ichi,
				saki = input.saki,
				yonda = hanteiAt,
			}
		end
	end
	local kind = jotai.kind
	local tomareru = input.shizuka and input.ude
	if kind == "Kyuko" then
		if now >= jotai.owari then
			local saki = jotai.saki or input.ichi
			local ux, uz = flatUnit(saki.x - jotai.kara.x, saki.z - jotai.kara.z)
			return {
				kind = "Kaeru",
				hajime = now,
				owari = now + p.Kyuko.Modori,
				kara = saki,
				muki = if ux and uz then { x = ux, y = 0, z = uz } else nil,
				yonda = yonda,
			}
		end
	elseif kind == "Kaeru" then
		if now >= jotai.owari then
			return { kind = "Mawaru", hajime = now, owari = math.huge, kara = input.ichi, yonda = yonda }
		end
	elseif kind == "Mawaru" then
		if tomareru then
			return {
				kind = "Oriru",
				hajime = now,
				owari = now + p.Tomaru.Oriru,
				kara = input.ichi,
				yonda = yonda,
			}
		end
	elseif kind == "Oriru" then
		if not tomareru then
			return { kind = "Kaeru", hajime = now, owari = now + p.Kyuko.Modori, kara = input.ichi, yonda = yonda }
		elseif now >= jotai.owari then
			return { kind = "Tomaru", hajime = now, owari = math.huge, kara = input.ichi, yonda = yonda }
		end
	elseif not tomareru then
		-- Tomaru から飛び立つ
		return { kind = "Kaeru", hajime = now, owari = now + p.Kyuko.Modori, kara = input.ichi, yonda = yonda }
	end
	return jotai
end

-- 状態 jotai の時刻 now の鷹の位置。mawari は今の輪の上の位置、ude は今の腕の上の位置（無ければ nil で輪の上の位置）
function Narukami.ichiOf(jotai: Jotai, now: number, mawari: Point, ude: Point?, params: Params?): Point
	local p = params or Config.Narukami
	local kind = jotai.kind
	if kind == "Mawaru" then
		return mawari
	elseif kind == "Tomaru" then
		return ude or mawari
	end
	local span = jotai.owari - jotai.hajime
	local u = if span > 0 then math.clamp((now - jotai.hajime) / span, 0, 1) else 1
	local kara = jotai.kara
	if kind == "Kyuko" then
		-- 高さを保って先の手前まで来てから落ちる。だんだん速く
		local saki = jotai.saki or mawari
		local mae = p.Kyuko.Mae
		local control = { x = kara.x + (saki.x - kara.x) * mae, y = kara.y, z = kara.z + (saki.z - kara.z) * mae }
		return bezier(kara, control, saki, u * u)
	end
	local yuru = 1 - (1 - u) * (1 - u)
	if kind == "Oriru" then
		-- 腕の上から降りる。だんだん遅く
		local saki = ude or mawari
		local control = { x = saki.x, y = saki.y + p.Tomaru.Takasa, z = saki.z }
		return bezier(kara, control, saki, yuru)
	end
	-- Kaeru。急降下の後は抜ける向きへ進みながら上がり、ほかは真ん中を輪の高さにして戻る
	local muki = jotai.muki
	local control = if muki
		then {
			x = kara.x + muki.x * p.Kyuko.Nukeru,
			y = kara.y + p.Kyuko.Agari,
			z = kara.z + muki.z * p.Kyuko.Nukeru,
		}
		else { x = (kara.x + mawari.x) / 2, y = mawari.y, z = (kara.z + mawari.z) / 2 }
	return bezier(kara, control, mawari, yuru)
end

-- 飛び立つ向き。太陽の方角を水平に保ち、上向きを Noboru 以上にした単位の向き（#184）
function Narukami.tobitatsuHoukouOf(sun: Point, params: Params?): Point
	local s = (params or Config.Narukami).Scene
	local flat = math.sqrt(sun.x * sun.x + sun.z * sun.z)
	local x, z = 0, -1
	if flat > 1e-3 then
		x, z = sun.x / flat, sun.z / flat
	end
	local y = math.max(if flat > 1e-3 then sun.y / flat else 0, s.Noboru)
	local length = math.sqrt(1 + y * y)
	return { x = x / length, y = y / length, z = z / length }
end

-- 飛び立って t 秒の位置。はじめの Tame 秒は Joshou で跳ね上がりながら Sokudo へ加速する（#184）
function Narukami.tobitatsuOf(start: Point, houkou: Point, t: number, params: Params?): Point
	local s = (params or Config.Narukami).Scene
	local kyori = if t > 0 then s.Sokudo * t * t / (t + s.Tame) else 0
	local ue = s.Joshou * math.clamp(t, 0, s.Tame)
	return {
		x = start.x + houkou.x * kyori,
		y = start.y + houkou.y * kyori + ue,
		z = start.z + houkou.z * kyori,
	}
end

-- 状態 kind の時刻 t の翼の角度
function Narukami.haneOf(kind: Kind, t: number, params: Params?): Hane
	local p = params or Config.Narukami
	local h = p.Habataki[kind]
	local phase = TAU * t / h.Shuki
	return {
		ue = h.Ue + h.Haba * math.sin(phase),
		ushiro = h.Ushiro,
		hineri = h.Hineri,
		hiji = h.Hiji + h.HijiHaba * math.sin(phase - math.rad(p.HijiOkure)),
	}
end

-- 値 from を to へ、dt 秒ぶん寄せる（毎秒 rate の指数。フレームの長さで寄り方が変わらない）
function Narukami.yoseOf(from: number, to: number, dt: number, rate: number): number
	return to + (from - to) * math.exp(-rate * math.max(dt, 0))
end

-- 動いた量 (dx, dy, dz) から、鷹の前の向き（長さ 1）。上下は MaxPitch 度まで（真上や真下を向くと左右が決まらない）。
-- 動きが MinIdo より小さいか、ほぼ真上か真下なら nil（前の向きのまま）
function Narukami.mukiOf(dx: number, dy: number, dz: number, params: Params?): Point?
	local p = params or Config.Narukami
	local flat = math.sqrt(dx * dx + dz * dz)
	if flat < 1e-6 or math.sqrt(flat * flat + dy * dy) < p.MinIdo then
		return nil
	end
	local pitch = math.clamp(math.atan2(dy, flat), -math.rad(p.MaxPitch), math.rad(p.MaxPitch))
	local c = math.cos(pitch)
	return { x = dx / flat * c, y = math.sin(pitch), z = dz / flat * c }
end

-- 前の向きが水平に (fromX, fromZ) から (toX, toZ) へ dt 秒で変わるときの、体を傾ける角度（度）。左へ曲がるとき正
-- （左の翼を下げる）。Bank 倍して MaxBank 度までにする
function Narukami.bankOf(fromX: number, fromZ: number, toX: number, toZ: number, dt: number, params: Params?): number
	if dt <= 0 then
		return 0
	end
	local p = params or Config.Narukami
	local diff = math.atan2(-toX, -toZ) - math.atan2(-fromX, -fromZ)
	diff = (diff + math.pi) % TAU - math.pi
	return math.clamp(math.deg(diff) / dt * p.Bank, -p.MaxBank, p.MaxBank)
end

return Narukami
