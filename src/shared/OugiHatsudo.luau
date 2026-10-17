--!strict
-- 奥義を出せるかの判定。奥義ゲージのストックの本数・中身があるか・今の行動・空中にいるかから決める。
-- Roblox の API は使わない。
--
-- - ストックが1本も無ければ出せない（NoStock）。中身の無い奥義も出せない（NoOugi）
-- - 被弾の反応のうち、地上ののけぞり（Flinch）とガードで受けた硬直（GuardHit）の最中は、割り込んで出せる
--   （#117 の PM判断で #65 の決まりを変えた仮採用。囲まれたときに、ストックを使って抜け出す手段にする）
-- - ダウン（Down）と起き上がり（GetUp）の最中は出せない。空中でのけぞっている間も出せない（AirFlinch）
-- - 1本の消費・威力・射程・無敵の時間・奥義の命中でゲージが溜まらないことは、割り込んだときも変えない

export type Reason = "NoStock" | "NoOugi" | "Down" | "GetUp" | "AirFlinch"

local OugiHatsudo = {}

-- 最中は奥義を出せない被弾の反応
local KINSHI: { [string]: Reason } = {
	Down = "Down",
	GetUp = "GetUp",
}

-- 奥義で割り込める被弾の反応
local WARIKOMI: { [string]: boolean } = {
	Flinch = true,
	GuardHit = true,
}

-- 奥義を出せない理由。出せるなら nil。
-- stock はストックの本数、hasOugi は中身があるか、action は今の行動（待機は nil）、airborne は空中にいるか
function OugiHatsudo.rejectReason(stock: number, hasOugi: boolean, action: string?, airborne: boolean): Reason?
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
