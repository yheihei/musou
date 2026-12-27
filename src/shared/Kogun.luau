--!strict
-- 行軍の歩調。将の体が、動いている部隊について歩く時の歩く速さを決める（2026-12-19 本人の依頼「一定時間走った後ちょっと
-- 止まってまた走る」「カクついてるように見える」）。
--
-- 部隊の位置は Butai 節の Speed で進み、将の体はその位置へ歩いて、近くへ着くと止まる。将の歩く速さ（Stats 節の HayasaDan）が
-- 部隊より速いと、追いついて止まり、部隊が先へ進むとまた走る、を繰り返した。部隊が動いている間は、部隊の位置の後ろ Kyori の
-- 所で部隊と同じ速さになるよう、離れているほど速く・近いほど遅く歩かせる（遠ければ自分の速さのまま）。部隊と兵の速さは
-- 変えない。戦う・追う時の速さも変えない（呼ぶ側が、戻る位置へ歩く時だけ使う）。ステージと軍で分けない。
-- 部隊を将の歩く速さで進める隊（段の効果 TaiIdo の hashiru と、追手の oikake。#682）は、将と部隊がちょうど同じ速さになる。部隊の
-- 位置は間隔ごとに跳ぶので、将を自分の速さのまま歩かせると、追いついて止まり、離れて走る、に戻る。同じ速さでも近ければ遅く歩かせる
local Config = require("./Config")

local Kogun = {}

-- 同じ速さとみなす差（スタッド/秒。兵站切断の倍率の割り戻しの端数）
local ONAJI = 0.01

export type Params = Config.KogunSection

-- 戻る位置が動いているか。最後に動いたのを見た時刻 ugoitaAt（見ていなければ nil）から UgokiByo 秒の内なら動いている
function Kogun.ugoiteiruKa(ugoitaAt: number?, now: number, params: Params?): boolean
	local p = params or Config.Kogun
	return ugoitaAt ~= nil and now - ugoitaAt <= p.UgokiByo
end

-- 動いている戻る位置まで水平の距離 kyori の将が歩く速さ。jibun は将の歩く速さ、butai は部隊の進む速さ（どちらもスタッド/秒）。
-- 将が部隊より遅ければ jibun のまま。同じか速ければ、距離が Kyori の所で butai、1 スタッド離れるごとに Yose ずつ速く
-- （上は jibun まで）、近いごとに遅く（下は butai × Shita まで。止まらずに部隊が先へ出るのを待つ）
function Kogun.hayasaOf(kyori: number, jibun: number, butai: number, params: Params?): number
	if jibun < butai - ONAJI then
		return jibun
	end
	local p = params or Config.Kogun
	local shita = math.min(butai * p.Shita, jibun)
	return math.clamp(butai + (kyori - p.Kyori) * p.Yose, shita, jibun)
end

return Kogun
