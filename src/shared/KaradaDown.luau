--!strict
-- 骨の体（#139）が生きたままダウンして起き上がる間の、寝姿を地面に埋めずに見せる量の計算（クライアントの KaradaDownController が使う）。
-- プレイヤーのダウンは体を飛ばさず、Humanoid が立った高さ（HipHeight）のまま HumanoidRootPart を保ち、寝姿はダウンのモーション
-- （刃は id190 の区間 0.5〜2.4 を行動の 0.8 秒で流す）だけで作る。そのモーションの寝姿は、腰・背骨・頭の骨（体の中心）が地面の
-- 0.07〜0.26 下まで下がり、床を透かして横から見ると、胴の背は地面の約 0.56 下、大きな頭の後ろは約 1.7 下まで地面に入っていた
-- （2026-10-31 の Studio の試験用ステージ。本人の報告「ダウン時 刃 が地面に埋まっていた」と同じ、胴の隠れた姿）。
-- 頭が胴より深く沈むので、持ち上げるだけでは胴と脚が浮く。そこで、生きたままのダウンと起き上がりの間だけ、腰の骨（骨の根元）を
-- 体の寝ている度合いに合わせて持ち上げ、腰を軸に頭の側を起こして、頭を枕にして背と足が地面に着く姿にする
-- （Config.luau の Appearance 節の BoneDownMochiage・BoneDownOkoshi）。寝ている度合いは、腰の骨から頭の骨への向きの
-- 上下の成分（立っていれば 1 に近く、寝ていれば 0 に近い）を BoneDownNeru から BoneDownOkiru の間で 1 から 0 へ読み替え、
-- かける度合いは BoneDownYure 秒かけて寄せる。
-- 倒れた体（体力 0）は KaradaService の持ち上げのまま、ここでは直さない。
-- Roblox の API は使わない（行動はキャラクターの Attribute の Action の文字列で受け取る）。

local Config = require("./Config")

local KaradaDown = {}

-- 直す行動（キャラクターの Attribute の Action）。攻撃の宙返りや跳び蹴りで体が横になっても直さない
local TAISHO: { [string]: boolean } = {
	Down = true,
	GetUp = true,
}

-- 直すか。action はキャラクターの今の行動（無ければ nil）、health は体力
function KaradaDown.taishoka(action: string?, health: number): boolean
	return health > 0 and action ~= nil and TAISHO[action] == true
end

-- 寝ている度合い（0〜1）。tate は腰の骨から頭の骨への向き（長さ 1）の上下の成分
function KaradaDown.omomiOf(tate: number): number
	local def = Config.Appearance
	local neru, okiru = def.BoneDownNeru, def.BoneDownOkiru
	if okiru <= neru then
		return if tate <= neru then 1 else 0
	end
	return math.clamp((okiru - tate) / (okiru - neru), 0, 1)
end

-- かけている度合い mae を、目標の度合い mokuhyo へ dt 秒ぶん寄せた度合い。Appearance 節の BoneDownYure 秒で 0 から 1 まで動く。
-- 起き上がりのモーションは速く（刃は 1.867 秒の区間を 0.5 秒で流す）、姿だけで決めると度合いが1フレームで 1 から 0 に落ち、
-- 起き上がる途中で腰が約 0.25 下がった（2026-10-31 の Studio、15 fps）ので、一気に変えない
function KaradaDown.yoseOf(mae: number, mokuhyo: number, dt: number): number
	local yure = Config.Appearance.BoneDownYure
	if yure <= 0 then
		return mokuhyo
	end
	local step = math.max(dt, 0) / yure
	return mae + math.clamp(mokuhyo - mae, -step, step)
end

-- 寝ている度合い omomi のときの、腰の骨を持ち上げる高さ（スタッド）と、腰を軸に頭の側を起こす角度（度）
function KaradaDown.hoseiOf(omomi: number): (number, number)
	local def = Config.Appearance
	local w = math.clamp(omomi, 0, 1)
	return def.BoneDownMochiage * w, def.BoneDownOkoshi * w
end

return KaradaDown
