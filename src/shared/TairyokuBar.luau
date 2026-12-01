--!strict
-- 頭上の体力バーの中身の幅の決め方（#214 の PM判断 2026-12-01 17:30）。頭上のバーはどれも同じ関数を通す。
-- 値は Config.luau の TairyokuBar 節にある。Roblox の API は使わない。
--
-- - 通すのは、上忍と首領の個体（両軍。追手も同じ）と付いてくる人物のバー（Appearance.setHealthBar）と、ほかのプレイヤーの
--   バー（NakamaTairyokuController の残りと残像）。下忍の個体には頭上のバーが無い。画面の左下の自分の体力は通さない
-- - 体力が 0 より上なら、中身を NakamiSaisho（バーの長さに対する割合）より短くしない。体力 0.17 / 600 で止まった将のバーが
--   空に見え、「倒したのに消えない」と読めたため。残りが見えれば、とどめを刺せと読める
-- - 体力 0 は幅 0。NakamiSaisho より長い時は割合のまま（1 を超えた分は 1）
-- - 変えるのは見せる幅だけ。体力の値・止まる体力・確認用に読む割合は変えない

local Config = require("./Config")

local TairyokuBar = {}

export type Params = typeof(Config.TairyokuBar)

-- 残りの割合 wariai（体力 / 体力の最大）のバーの中身の幅（バーの長さに対する割合。0〜1）
function TairyokuBar.nakamiOf(wariai: number, params: Params?): number
	local p = params or Config.TairyokuBar
	-- 数でない値（NaN）は比べると偽になるので、0 と同じく幅 0
	if not (wariai > 0) then
		return 0
	end
	local saisho = p.NakamiSaisho
	if wariai < saisho then
		return saisho
	end
	return math.min(wariai, 1)
end

return TairyokuBar
