--!strict
-- 持ち場を行き来する将（Ikiki.luau。#452）の個体の、閉じた自軍の門の跳び越え（#467 の PM判断。伊賀4 のイチヤが本山の木戸の
-- 前で止まった）。止まりの判定・越える門と着地点・跳ぶ軌道を求める。Roblox に依存しない。数値は Config.luau の IkikiTobi 節、
-- 動かすのは IkikiService（JoninKotaiService が戻る位置へ歩くたびに知らせる）。人物・ステージ ID では分けない。
--
-- - 止まり: 個体が戻る位置（率いる部隊の位置）へ歩こうとしている間に、TomariKyori より動かないまま TomariByo 秒たったら
--   止まっている。歩こうとしている知らせが KireByo 秒より空いたら（型・反応・待ち）数え直す
-- - 越える門: 閉じている門のうち、口の両側の拠点（kyotenA・kyotenB）がどちらも将の軍のもので、閉じている間に止める軍
--   （tojiTomeru）に将の軍が入っていない門（自軍の門。データの部隊は抜けている）。個体が門の線から ChikaKyori の内・口の端から
--   YokoKyori の内にいて、戻る位置が門の線の向こう側にあるもの（近いものから）
-- - 着地点: 門の線から戻る位置の側へ ChakuchiKyori。東西は口の端から Fuchi の内に寄せる（扉は上が平らなので地面の高さに
--   数えられる。扉の上に降りない）
-- - 軌道: 跳んだ所から着地点へ水平はまっすぐ、高さは両端の間の直線に放物線を足す。門の線を越える時に足が扉の上
--   （門の ue）から Yoyu の上にあるよう、放物線の高さを決める（Takasa より低くしない）
-- - 越える向きは、門の口を抜ける向き（Mon.luau。ふつうの門は南北、tate の門は東西）

local Config = require("./Config")
local Gun = require("./Gun")
local Mon = require("./Mon")

export type Params = Config.IkikiTobiSection

-- 止まりを数える様子。x・z・at は動かずにいる所とそこに来た時刻、last は最後に歩こうとしていた時刻
export type Tomari = { x: number, z: number, at: number, last: number? }

-- 閉じている門（ワールドの座標。MonService が渡す）。ue は扉の上の高さ（Y）
export type Mon = {
	id: string,
	x: number,
	z: number,
	haba: number,
	tate: boolean?,
	kabeHani: Mon.KabeHani?,
	kyotenA: string,
	kyotenB: string,
	tojiTomeru: { Gun.Gun }?,
	ue: number,
}

-- 跳ぶ軌道。始まり（x0, y0, z0）から着地（x1, y1, z1）へ、byo 秒で。takasa は両端の直線に足す放物線の頂の高さ
export type Kido = {
	x0: number,
	y0: number,
	z0: number,
	x1: number,
	y1: number,
	z1: number,
	takasa: number,
	byo: number,
}

local IkikiTobi = {}

function IkikiTobi.newTomari(x: number, z: number, now: number): Tomari
	return { x = x, z = z, at = now, last = nil }
end

-- 個体が (x, z) で戻る位置へ歩こうとしている（時刻 now）。止まって TomariByo 秒たったら true
function IkikiTobi.tomaru(tomari: Tomari, x: number, z: number, now: number, params: Params?): boolean
	local p = params or Config.IkikiTobi
	local dx, dz = x - tomari.x, z - tomari.z
	local last = tomari.last
	if last == nil or now - last > p.KireByo or dx * dx + dz * dz > p.TomariKyori * p.TomariKyori then
		tomari.x, tomari.z, tomari.at = x, z, now
	end
	tomari.last = now
	return now - tomari.at >= p.TomariByo
end

-- 数え直す（跳んだ後など）
function IkikiTobi.naosu(tomari: Tomari, x: number, z: number, now: number)
	tomari.x, tomari.z, tomari.at, tomari.last = x, z, now, nil
end

local function jibunNoMon(mon: Mon, gun: string, jibun: (string) -> boolean): boolean
	for _, tomeru in mon.tojiTomeru or {} do
		if tomeru == gun then
			return false
		end
	end
	return jibun(mon.kyotenA) and jibun(mon.kyotenB)
end

-- 個体の位置 ichi で止まった将（軍 gun、jibun(拠点 ID) は将の軍の拠点か。戻る位置 home）が越える閉じた門と着地点。歩こうと
-- している先 saki（戻る位置か、狙う相手へ寄る位置）も戻る位置と同じ向こう側にある時だけ越える（追う範囲の外の相手へ向かって
-- 戻る位置の側から跳び戻らない）。越える門が無ければ nil
function IkikiTobi.koeruOf(
	ichi: { x: number, z: number },
	home: { x: number, z: number },
	saki: { x: number, z: number },
	tojita: { Mon },
	gun: string,
	jibun: (string) -> boolean,
	params: Params?
): (Mon?, number, number)
	local p = params or Config.IkikiTobi
	local hanAtsusa = Config.Mon.Atsusa / 2
	local best: Mon? = nil
	local bestKyori = math.huge
	for _, mon in tojita do
		local mae = Mon.senKaraOf(mon, ichi.x, ichi.z)
		local modoru = Mon.senKaraOf(mon, home.x, home.z)
		local muko = Mon.senKaraOf(mon, saki.x, saki.z)
		-- 戻る位置と歩く先が門の線の向こう（扉の厚みの外）にあって、個体はこちら側
		if math.abs(modoru) <= hanAtsusa or mae * modoru >= 0 or math.abs(muko) <= hanAtsusa or mae * muko >= 0 then
			continue
		end
		local yoko = math.abs(Mon.kyokuOf(mon, ichi.x, ichi.z) - Mon.kyokuOf(mon, mon.x, mon.z))
		if math.abs(mae) > p.ChikaKyori or yoko > mon.haba / 2 + p.YokoKyori then
			continue
		end
		if not jibunNoMon(mon, gun, jibun) then
			continue
		end
		local kyori = math.abs(mae) + yoko
		if kyori < bestKyori then
			best, bestKyori = mon, kyori
		end
	end
	if not best then
		return nil, 0, 0
	end
	local uchi = math.max(best.haba / 2 - p.Fuchi, 0)
	local ichiSou, sou = Mon.kyokuOf(best, ichi.x, ichi.z), Mon.kyokuOf(best, best.x, best.z)
	local _, sen = Mon.kyokuOf(best, best.x, best.z)
	local muki = if Mon.senKaraOf(best, home.x, home.z) > 0 then 1 else -1
	local x, z = Mon.kukakuOf(best, sou + math.clamp(ichiSou - sou, -uchi, uchi), sen + muki * p.ChakuchiKyori)
	return best, x, z
end

-- 跳ぶ軌道。始まり hajime と着地 chakuchi は HumanoidRootPart の中心、ashi はその足から中心までの高さ、mon は越える門
function IkikiTobi.kidoOf(
	hajime: { x: number, y: number, z: number },
	chakuchi: { x: number, y: number, z: number },
	ashi: number,
	mon: Mon,
	params: Params?
): Kido
	local p = params or Config.IkikiTobi
	local _, mae = Mon.kyokuOf(mon, hajime.x, hajime.z)
	local _, ato = Mon.kyokuOf(mon, chakuchi.x, chakuchi.z)
	local _, sen = Mon.kyokuOf(mon, mon.x, mon.z)
	local zenbu = ato - mae
	-- 門の線を越える時の割合（端に寄りすぎると放物線が高くなりすぎるので 0.1〜0.9）
	local f = if zenbu ~= 0 then math.clamp((sen - mae) / zenbu, 0.1, 0.9) else 0.5
	local hitsuyo = mon.ue + p.Yoyu + ashi
	local suji = hajime.y + (chakuchi.y - hajime.y) * f
	local takasa = math.max(p.Takasa, (hitsuyo - suji) / (4 * f * (1 - f)))
	return {
		x0 = hajime.x,
		y0 = hajime.y,
		z0 = hajime.z,
		x1 = chakuchi.x,
		y1 = chakuchi.y,
		z1 = chakuchi.z,
		takasa = takasa,
		byo = p.Byo,
	}
end

-- 軌道 kido の、跳んでから t 秒の位置（byo を過ぎたら着地点）
function IkikiTobi.ichiOf(kido: Kido, t: number): (number, number, number)
	local w = math.clamp(if kido.byo > 0 then t / kido.byo else 1, 0, 1)
	local x = kido.x0 + (kido.x1 - kido.x0) * w
	local z = kido.z0 + (kido.z1 - kido.z0) * w
	local y = kido.y0 + (kido.y1 - kido.y0) * w + 4 * kido.takasa * w * (1 - w)
	return x, y, z
end

return IkikiTobi
