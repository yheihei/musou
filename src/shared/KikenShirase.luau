--!strict
-- 味方の将の体力が危ない時の知らせ「<名前>が危ない！ 救援を」を、出すかどうかの判断（#675）。Roblox の API は使わない。
-- 対象と割合は段の表の欄 taoretaraMake の kikenWariai（Dankai.luau）、間隔は Config.luau の Kyuchi 節の KikenKankaku、
-- 出すのは TaoretaraMakeService。
--
-- - 体力が減って、最大の割合 wariai より下にいる時に 1 回出す。割合以上へ戻るまでは、もう出さない
-- - 1 人について kankaku 秒は続けて出さない。間隔の中や、囲まれている間（matsu。別の知らせがある）に下へ切った時は、その後に
--   また減った時に出す

local KikenShirase = {}

-- 1 人ぶんの記録。deta は下にいる間にもう出したか、at は最後に出した時刻（まだなら nil）
export type Jotai = { deta: boolean, at: number? }

function KikenShirase.new(): Jotai
	return { deta = false, at = nil }
end

-- 体力が mae から ato（最大 max）へ変わった時に、知らせを出すか。出すなら記録も進める
function KikenShirase.susumeru(
	jotai: Jotai,
	mae: number,
	ato: number,
	max: number,
	wariai: number,
	kankaku: number,
	now: number,
	matsu: boolean
): boolean
	if ato >= max * wariai then
		jotai.deta = false
		return false
	end
	local at = jotai.at
	if ato <= 0 or ato >= mae or jotai.deta or matsu or (at and now - at < kankaku) then
		return false
	end
	jotai.deta = true
	jotai.at = now
	return true
end

return KikenShirase
