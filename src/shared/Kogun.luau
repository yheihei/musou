--!strict
-- 行軍の歩調。将の体が、動いている部隊について歩く時の歩く速さを決める（2026-12-19 本人の依頼「一定時間走った後ちょっと
-- 止まってまた走る」「カクついてるように見える」）。
--
-- 部隊の位置は Butai 節の Speed で進み、将の体はその位置へ歩いて、近くへ着くと止まる。将の歩く速さ（Stats 節の HayasaDan）が
-- 部隊より速いと、追いついて止まり、部隊が先へ進むとまた走る、を繰り返した。部隊が動いている間は、部隊の位置の後ろ Kyori の
-- 所で部隊と同じ速さになるよう、離れているほど速く・近いほど遅く歩かせる（遠ければ自分の速さのまま）。部隊と兵の速さは
-- 変えない。戦う・追う時の速さも変えない（呼ぶ側が、戻る位置へ歩く時だけ使う）。ステージと軍で分けない
local Config = require("./Config")

local Kogun = {}

export type Params = Config.KogunSection

-- 戻る位置が動いているか。最後に動いたのを見た時刻 ugoitaAt（見ていなければ nil）から UgokiByo 秒の内なら動いている
function Kogun.ugoiteiruKa(ugoitaAt: number?, now: number, params: Params?): boolean
	local p = params or Config.Kogun
	return ugoitaAt ~= nil and now - ugoitaAt <= p.UgokiByo
end

-- 動いている戻る位置まで水平の距離 kyori の将が歩く速さ。jibun は将の歩く速さ、butai は部隊の進む速さ（どちらもスタッド/秒）。
-- 将が部隊より速くなければ jibun のまま。速ければ、距離が Kyori の所で butai、1 スタッド離れるごとに Yose ずつ速く
-- （上は jibun まで）、近いごとに遅く（下は butai × Shita まで。止まらずに部隊が先へ出るのを待つ）
function Kogun.hayasaOf(kyori: number, jibun: number, butai: number, params: Params?): number
	if jibun <= butai then
		return jibun
	end
	local p = params or Config.Kogun
	local shita = math.min(butai * p.Shita, jibun)
	return math.clamp(butai + (kyori - p.Kyori) * p.Yose, shita, jibun)
end

return Kogun
