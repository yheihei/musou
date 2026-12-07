--!strict
-- 奥義を出せるかの判定。奥義ゲージのストックの本数・中身があるか・今の行動・空中にいるか・倒れた体かから決める。
-- Roblox の API は使わない。
--
-- - 倒れた体（体力 0）では出せない（Dead）。奥義の最中に先行入力した次の奥義が、その奥義の最中に倒れた（奈落・窓口）後に
--   始まって、出し直した後へ持ち越すストックを1本使わないように（入力の受け付けは前から倒れた体の入力を捨てている）
-- - ストックが1本も無ければ出せない（NoStock）。中身の無い奥義も出せない（NoOugi）
-- - 被弾の反応のうち、地上ののけぞり（Flinch）とガードで受けた硬直（GuardHit）の最中は、割り込んで出せる
--   （#117 の PM判断で #65 の決まりを変えた仮採用。囲まれたときに、ストックを使って抜け出す手段にする）
-- - ダウン（Down）と起き上がり（GetUp）の最中は出せない。空中でのけぞっている間も出せない（AirFlinch）
-- - 気絶（Kizetsu。カルマの瞳術。#108）の最中も出せない。のけぞりと違い、当たったら動けないことを読み合いにする型なので（仮の判断）。
--   ストックで抜けられるようにするなら WARIKOMI へ移す
-- - ガードを割られた隙（GuardWare。#402 の鉄砲）の最中も出せない（大きな隙を奥義で消さない。PM の仮の判断）
-- - 1本の消費・威力・射程・無敵の時間・奥義の命中でゲージが溜まらないことは、割り込んだときも変えない

export type Reason = "Dead" | "NoStock" | "NoOugi" | "Down" | "GetUp" | "AirFlinch" | "Kizetsu" | "GuardWare"

local OugiHatsudo = {}

-- 最中は奥義を出せない被弾の反応
local KINSHI: { [string]: Reason } = {
	Down = "Down",
	GetUp = "GetUp",
	Kizetsu = "Kizetsu",
	GuardWare = "GuardWare",
}

-- 奥義で割り込める被弾の反応
local WARIKOMI: { [string]: boolean } = {
	Flinch = true,
	GuardHit = true,
}

-- 奥義を出せない理由。出せるなら nil。
-- stock はストックの本数、hasOugi は中身があるか、action は今の行動（待機は nil）、airborne は空中にいるか、
-- dead は倒れた体か（省くと倒れていない）
function OugiHatsudo.rejectReason(
	stock: number,
	hasOugi: boolean,
	action: string?,
	airborne: boolean,
	dead: boolean?
): Reason?
	if dead then
		return "Dead"
	end
	if stock < 1 then
		return "NoStock"
	end
	if not hasOugi then
		return "NoOugi"
	end
	if action == nil then
		return nil
	end
	local kinshi = KINSHI[action]
	if kinshi then
		return kinshi
	end
	if action == "Flinch" and airborne then
		return "AirFlinch"
	end
	return nil
end

-- 今の行動に割り込んで出す奥義か（地上ののけぞりとガードで受けた硬直）
function OugiHatsudo.isWarikomi(action: string?): boolean
	return action ~= nil and WARIKOMI[action] == true
end

return OugiHatsudo
