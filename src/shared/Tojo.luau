--!strict
-- 将の登場の印（#336。本人 2026-12-05「ぱっと出てくると変なので拠点兵の補充の時みたいに煙がでてから出現みたいにしたい」）。
-- Roblox の API は使わない。
--
-- 将が戦場に「登場」した時（JoninService.tochaku = 初めて出る、JoninService.saiki = 倒れた将を戻す）だけ、JoninService が
-- 印を立てる。体を出し入れする側（JoninKotaiService）は、体を出す所でこの印を見て、煙（Vfx.smoke。拠点兵の煙と同じ）を
-- 先に出し、Okure 秒の後に体を見せる。段・追手・再起・兵器の側は印を知らなくてよい（tochaku・saiki を呼ぶだけ）。
-- ステージ ID・人物 ID では分けない。
--
-- 印は、体を出し入れする側が最初に見た時に行き先が決まる（経過の秒では決めない）
-- - 見える所（実体化圏の中）に出るなら、煙を出して待ち、Okure 秒の後に体を出す（Kemuri → Matsu → Dasu）
-- - 見える所でなければ、印を捨てる（Suteru）。後で近づいて体が出る時は、印が無いので煙を挟まない
-- - 倒れた体がまだ残っている間（再起が倒れてすぐの時）は、体が消えるまで持ち越す（Horyu）
-- 印の無い将（近づいたので出す・奈落から戻す）は今までどおりすぐ出す（Sonomama）。幻として消える紫の煙は別の道（Vfx.maboroshiKemuri）
--
-- 体を見せるまでの間も、データの上の将はもう戦場にいる（段・撃破・兵数・位置は印を見ない）。遅らせるのは体だけ
--
-- 現れの演出（#331。強敵の狐火の柱など）は同じ印に載せる（araware。印を立てる時に JoninService が、将の見た目の欄から写す）。
-- 煙を出す時（Kemuri）に、体を出し入れする側が印の araware を読んで一緒に出す

local Config = require("./Config")

export type Params = Config.TojoSection

-- 登場の種類。Tochaku は初めて出る（段の効果・無限の追手の初回・途中で着く将）、Saiki は倒れた将を戻す（追手の出し直し・
-- 軍団の再起・兵器を壊しに来る隊の出し直し）
export type Shurui = "Tochaku" | "Saiki"

-- 印 1 つ。at は登場の時刻、kemuriAt は煙を出した時刻（まだなら nil）、araware は現れの演出の種類（無ければ nil）
export type Shirushi = {
	at: number,
	shurui: Shurui,
	kemuriAt: number?,
	araware: string?,
}

-- 体を出す所の判断
-- - Sonomama: 印が無い。今までどおり（出すならすぐ出す）
-- - Horyu: 印はあるが、倒れた体が残っている。何もせず持ち越す
-- - Suteru: 見える所でないので印を捨てた。今までどおり（出さない）
-- - Kemuri: 煙を出す。体はまだ出さない
-- - Matsu: 煙の後の待ち。体はまだ出さない
-- - Dasu: 体を出す（印は外した）
export type Handan = "Sonomama" | "Horyu" | "Suteru" | "Kemuri" | "Matsu" | "Dasu"

-- 出撃ごとの印の表。shirushi は将の ID → 印、saigo は将の ID → 最後の出来事（確認用。窓口の DumpJonin の tojo。
-- 「<種類>:<出来事>」。出来事は Tatsu 印が立った・Kemuri・Dasu・Suteru）
export type Hyo = {
	shirushi: { [string]: Shirushi },
	saigo: { [string]: string },
}

local Tojo = {}

Tojo.shuruiList = { "Tochaku", "Saiki" } :: { Shurui }

function Tojo.new(): Hyo
	return { shirushi = {}, saigo = {} }
end

function Tojo.clear(hyo: Hyo)
	table.clear(hyo.shirushi)
	table.clear(hyo.saigo)
end

-- 将 id が登場した（now は時刻）。前の印が残っていれば置き換える。araware は現れの演出の種類（無ければ省く）
function Tojo.tateru(hyo: Hyo, id: string, shurui: Shurui, now: number, araware: string?)
	hyo.shirushi[id] = { at = now, shurui = shurui, kemuriAt = nil, araware = araware }
	hyo.saigo[id] = `{shurui}:Tatsu`
end

-- 将 id の印を外す（幻として消えた・倒れた）。最後の出来事は残す
function Tojo.hazusu(hyo: Hyo, id: string)
	hyo.shirushi[id] = nil
end

-- 印 shirushi の、今の判断（表は書き換えない）。appear は体を出す所か（実体化圏の中。Jittaikaken.shouldAppear）、
-- karada は体がもうあるか（倒れて消えるのを待つ体）
function Tojo.handan(shirushi: Shirushi?, now: number, appear: boolean, karada: boolean, params: Params?): Handan
	if not shirushi then
		return "Sonomama"
	end
	if karada then
		return "Horyu"
	end
	if not appear then
		return "Suteru"
	end
	local kemuriAt = shirushi.kemuriAt
	if not kemuriAt then
		return "Kemuri"
	end
	local p = params or Config.Tojo
	return if now - kemuriAt >= p.Okure then "Dasu" else "Matsu"
end

-- 将 id の印を 1 回ぶん進め、判断を返す（体を出し入れする側が、出し入れを確かめるたびに呼ぶ）。Kemuri なら煙を出した
-- 時刻を書き、Suteru・Dasu なら印を外す
function Tojo.susumeru(hyo: Hyo, id: string, now: number, appear: boolean, karada: boolean, params: Params?): Handan
	local shirushi = hyo.shirushi[id]
	local handan = Tojo.handan(shirushi, now, appear, karada, params)
	if not shirushi then
		return handan
	end
	if handan == "Kemuri" then
		shirushi.kemuriAt = now
		hyo.saigo[id] = `{shirushi.shurui}:Kemuri`
	elseif handan == "Suteru" or handan == "Dasu" then
		hyo.shirushi[id] = nil
		hyo.saigo[id] = `{shirushi.shurui}:{handan}`
	end
	return handan
end

-- 判断 handan の時、体を今は出さずに待つか（煙を出した回と、煙の後の待ち）
function Tojo.matsuKa(handan: Handan): boolean
	return handan == "Kemuri" or handan == "Matsu"
end

return Tojo
