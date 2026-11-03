--!strict
-- 叩きつける型で、棍棒の先を判定の時刻に地面へ届かせる度合い（#108 の PM判断 2026-11-04 07:34「叩きつけは武器が地面へ届く瞬間と判定/衝撃/音を一致」）。
-- 描くのはクライアントの SettchiController、値は Config.luau の Settchi 節。Roblox の API は使わない。
--
-- - クリップの一番下のコマの棍棒の先の高さは体によって違う（2026-11-04 の Studio でアトザは地面から約 0.3、アウンは約 1.6、巨人の一撃は約 3）ので、
--   判定の少し前から手首を回して、先を地面の高さへ合わせる
-- - 度合いは判定の時刻に 1 になり、Ato 秒保って、Modori 秒で戻す

local Config = require("./Config")

local Settchi = {}

-- 型の判定の時刻からの秒 t の度合い（0〜1）
function Settchi.omomiOf(t: number): number
	local c = Config.Settchi
	if t <= -c.Mae or t >= c.Ato + c.Modori then
		return 0
	elseif t < 0 then
		return 1 + t / c.Mae
	elseif t <= c.Ato then
		return 1
	end
	return 1 - (t - c.Ato) / c.Modori
end

-- 手首から棍棒の先への向き（水平の長さ yoko、高さの差 y）を、長さを保って高さの差を mokuhyoY にしたときの水平の長さの倍率と、高さの差。
-- 届かない高さは棍棒の長さの中へ縮める
function Settchi.mukiOf(yoko: number, y: number, mokuhyoY: number): (number, number)
	local nagasa = math.sqrt(yoko * yoko + y * y)
	local takasa = math.clamp(mokuhyoY, -nagasa, nagasa)
	if yoko < 1e-4 then
		return 1, y
	end
	return math.sqrt(math.max(nagasa * nagasa - takasa * takasa, 0)) / yoko, takasa
end

return Settchi
