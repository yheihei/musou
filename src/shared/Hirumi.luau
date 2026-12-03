--!strict
-- 上忍と首領の個体ののけぞりの窓（#99 の PM判断 2026-10-30 本人プレイフィードバック「敵がひるまない。ひるむようにしてほしい、
-- 戦いにくい」）。地上で通常の当たり（のけぞりの攻撃）を受けた上忍と首領が、のけぞるか（いつまでか）・踏ん張るかと、踏ん張る間の
-- 更新を決める。体を動かすのは Combat/Hanno で、ここは時刻と状態だけを扱い、Roblox の API は使わない。
-- 数値は Config.luau の Hirumi 節（通常の上忍は Jonin、首領は Shuryo）。
--
-- - のけぞりの攻撃を受けたら Byo 秒のけぞる（動かず、出している型もやめる。型をやめるのは JoninKotaiService）。
--   のけぞりの最中に受けたら、受けた時刻から Byo 秒へ延ばす（縮めない）
-- - 1つの連なりの中でのけぞった秒数の合計（tsumi）が Gendo 以上になったら、その当たりののけぞりは最後まで通し、明けてから
--   Taisei 秒はのけぞらずに踏ん張る（taisei。殴り続けても同じのけぞりを延ばし続けない。プレイヤーの FlinchImmunity と同じ考え）。
--   合計は、のけぞりが延びた分だけ足す（同じ時刻の多段の当たりは1回分）
-- - 連なりは、最後の反応（のけぞり、吹き飛び・打ち上げの後の起き上がり）が明けてから Tsunagi 秒の中に次ののけぞりを受けたら続き、
--   それより後なら合計を数え直す
-- - 踏ん張る間に吹き飛ばされるか打ち上げられたら、倒れていた間（飛び始めから起き上がりが明けるまで）は踏ん張る間を減らさず、
--   起き上がりが明けてから残りの秒を踏ん張る（taoreta・aketa。6段目の吹き飛ばしで倒れている間に踏ん張る間が尽き、起き上がって
--   出した型をすぐのけぞりで止められて、連撃のくり返しで止め続けられた。2026-10-30 の Studio）
-- - 踏ん張る間に入ったら、のけぞりが明けてから Kaeshi 秒で次の型を選べるようにする（tsugiKata。反撃の機会を残す）。
--   踏ん張る間に出し始めた型は、踏ん張る間が先に切れても、判定の終わりまで踏ん張る（kataTaeruMade）
-- - 明示的に耐える型（Config.luau の Kata 節の Taeru。首領の大地割りと衝撃波）は、予備動作から判定の終わりまで踏ん張る
--   （Taeru。合計は増やさない）
-- - 鬼神化（のけぞらない状態）は Hanno が先に踏ん張らせるので、ここには来ない。吹き飛び・打ち上げと空中の浮かせ直しは
--   ここで決めない（今までどおり Trajectory）

local Config = require("./Config")

export type Params = Config.HirumiDef

-- 当たりの決め方。Hirumu はのけぞる、Taisei は踏ん張る間（連なりの合計を使い切った後）で踏ん張る、
-- Taeru は明示的に耐える間（耐える型）で踏ん張る
export type Kimekata = "Hirumu" | "Taisei" | "Taeru"

-- 個体ごとののけぞりの窓の状態。kimeru は書き換えずに新しい状態を返す
export type Jotai = {
	-- 今の連なりで、のけぞった秒数の合計
	tsumi: number,
	-- 今の連なりで、のけぞった回数（確認用）
	kaisu: number,
	-- 最後の反応（のけぞり・起き上がり）が明ける時刻。まだ無ければ -math.huge
	akeru: number,
	-- 踏ん張る間が切れる時刻
	taiseiMade: number,
	-- 吹き飛ぶか打ち上げられて倒れ始めた時刻（起き上がりが明けるまで。倒れていなければ nil）
	taoreHajime: number?,
}

export type Kekka = {
	kimekata: Kimekata,
	-- のけぞりが明ける時刻（Hirumu のとき。踏ん張ったら nil）
	akeru: number?,
	-- この当たりで踏ん張る間に入ったか（Hirumu のときだけ true になりうる）
	taiseiHajime: boolean,
	-- 当たりを受けた後の状態
	jotai: Jotai,
}

local Hirumi = {}

-- 境目ちょうどの合計を、使い切ったとみなす（時刻の足し算の丸めの誤差）
local EPSILON = 1e-9

-- 首領の格か上忍の格かで引く、のけぞりの窓の値（Config.luau の Hirumi 節）。体の持ち主は、格を決めてここで引く:
-- 上忍と首領の個体は、役目が首領か人物が首領の格か（Jonin.shuryoKakuKa）、付いてくる人物は人物が首領の格か
-- （Tsuiju.shuryoKakuKa）。人物の格はどちらもキャラクターの定義表の shuryoKaku（Characters.shuryoKakuKa）から引くので、
-- 同じ人が別のステージで別の役目でも同じ窓になる（#215・#243）
function Hirumi.madoOf(shuryo: boolean): Params
	return if shuryo then Config.Hirumi.Shuryo else Config.Hirumi.Jonin
end

-- まだ当たりを受けていない状態
function Hirumi.new(): Jotai
	return { tsumi = 0, kaisu = 0, akeru = -math.huge, taiseiMade = -math.huge, taoreHajime = nil }
end

-- 時刻 now に踏ん張る間（連なりの合計を使い切った後）か
function Hirumi.taiseiChu(jotai: Jotai, now: number): boolean
	return now < jotai.taiseiMade
end

-- 時刻 now に、連なりが続いているか（最後の反応が明けてから Tsunagi 秒の中か、のけぞりの最中）
function Hirumi.tsuzuku(params: Params, jotai: Jotai, now: number): boolean
	return now - jotai.akeru <= params.Tsunagi
end

-- 時刻 now に地上でのけぞりの攻撃を受けたときの決め方。taeru は明示的に耐える間（耐える型・踏ん張る間に出し始めた型）か
function Hirumi.kimeru(params: Params, jotai: Jotai, now: number, taeru: boolean, tsuranuku: boolean?): Kekka
	local tsugi = table.clone(jotai)
	if taeru then
		return { kimekata = "Taeru", akeru = nil, taiseiHajime = false, jotai = tsugi }
	end
	-- 踏ん張る間を貫く攻撃（無双。#108）は、踏ん張る間でものけぞらせる。耐える型（taeru）は貫かない
	if Hirumi.taiseiChu(jotai, now) and not tsuranuku then
		return { kimekata = "Taisei", akeru = nil, taiseiHajime = false, jotai = tsugi }
	end
	if not Hirumi.tsuzuku(params, jotai, now) then
		tsugi.tsumi = 0
		tsugi.kaisu = 0
	end
	-- のけぞりの最中なら今の明ける時刻から、そうでなければ受けた時刻から、延びた分だけ合計に足す
	local kara = math.max(jotai.akeru, now)
	local akeru = math.max(jotai.akeru, now + params.Byo)
	tsugi.tsumi += akeru - kara
	tsugi.kaisu += 1
	tsugi.akeru = akeru
	local hajime = false
	if tsugi.tsumi >= params.Gendo - EPSILON then
		-- 合計を使い切った。こののけぞりは通し、明けてから Taisei 秒は踏ん張る。次の連なりは数え直す
		tsugi.taiseiMade = akeru + params.Taisei
		tsugi.tsumi = 0
		tsugi.kaisu = 0
		hajime = true
	end
	return { kimekata = "Hirumu", akeru = akeru, taiseiHajime = hajime, jotai = tsugi }
end

-- 時刻 now に吹き飛ぶか打ち上げられたときの状態。倒れている間に飛ばし直されたら、最初に倒れ始めた時刻のまま
function Hirumi.taoreta(jotai: Jotai, now: number): Jotai
	local tsugi = table.clone(jotai)
	if tsugi.taoreHajime == nil then
		tsugi.taoreHajime = now
	end
	return tsugi
end

-- 吹き飛び・打ち上げの後の起き上がりが時刻 now に明けたときの状態（連なりの続きを、ここから Tsunagi 秒の中で見る）。
-- 倒れ始めたときに踏ん張る間だったら、そのときの残りの秒を、明けた時刻から踏ん張る
function Hirumi.aketa(jotai: Jotai, now: number): Jotai
	local tsugi = table.clone(jotai)
	tsugi.akeru = math.max(jotai.akeru, now)
	local hajime = jotai.taoreHajime
	if hajime and Hirumi.taiseiChu(jotai, hajime) and now > hajime then
		tsugi.taiseiMade = math.max(jotai.taiseiMade, now + (jotai.taiseiMade - hajime))
	end
	tsugi.taoreHajime = nil
	return tsugi
end

-- 当たりの決め方 kekka を受けた後の、次に型を選べる時刻。踏ん張る間に入ったら、のけぞりが明けてから Kaeshi 秒より遅くしない
-- （反撃の機会を残す）。nextKataAt は今の次に型を選べる時刻
function Hirumi.tsugiKata(params: Params, nextKataAt: number, kekka: Kekka): number
	local akeru = kekka.akeru
	if kekka.taiseiHajime and akeru then
		return math.min(nextKataAt, akeru + params.Kaeshi)
	end
	return nextKataAt
end

-- 時刻 now に型を出し始めるときの、踏ん張る間が切れる時刻（型を出し始めてからでなく、時刻）。明示的に耐える型 taeruKata か、
-- 踏ん張る間に出し始めた型は、判定の終わり（出し始めてから hanteiOwari 秒）まで踏ん張る。どちらでもなければ nil
function Hirumi.kataTaeruMade(jotai: Jotai, now: number, taeruKata: boolean, hanteiOwari: number): number?
	if taeruKata or Hirumi.taiseiChu(jotai, now) then
		return now + hanteiOwari
	end
	return nil
end

return Hirumi
