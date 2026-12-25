--!strict
-- 自分の奥義の発動の見せ場の決め方（#634 #642。本人 2026-12-25「奥義は頻繁に出すので帯にしない方がいいかも」「奥義に特別感を出すのは
-- 賛成」）。溜めの間に画面を沈めるか・溜めの秒・ゲージの合図を決める。出した本人の画面だけの見た目で、判定・威力・技の長さはサーバーが
-- 決めて変えない。値は Config.luau の OugiMiseba 節。Roblox の API は使わない。
-- 画面の色・自分に当てる光・画角・曲は OugiMisebaController、ゲージの合図は OugiAizu が出す。
--
-- - 帯・立ち絵・名前は出さない（技の当たりと重なって見る所が 2 つになる）。帯は回数の少ない討ち取り・秘計・節目に残す
-- - ゲームは止めず、奥義の溜め（最初の当たりまでの 0.2〜0.95 秒）に重ねる。画面を沈め、自分にだけ光を当てて寄り、最初の当たりで開く。技の時刻は
--   Config.Ougi.Timelines から読み、人物で分けない
-- - 続けて出した奥義と、危機・演出の軽減・上の大演出（秘計・敵将の討ち取り）の間は沈めない。音と技の絵と最後の一撃だけにする
-- - 最後の一撃の光は、沈めたかによらず、実際に当たった時だけ 1 回の奥義に 1 回出す（空振りでは出さない）

local ActionState = require("./ActionState")
local Config = require("./Config")

local OugiMiseba = {}

local P = Config.OugiMiseba

-- 1 回の奥義の当たりの時刻（発動からの秒）。saisho は最初、saigo は最後の一撃
export type Yotei = {
	saisho: number,
	saigo: number,
}

-- 今の発動で、溜めの間に画面を沈めるか。maeKara は前の奥義の発動からの秒（無ければ nil）、kiki は危機か、keigen は演出の軽減の間か、
-- ue は上の大演出（秘計・敵将の討ち取り）が出ているか
function OugiMiseba.shizumeruKa(maeKara: number?, kiki: boolean, keigen: boolean, ue: boolean): boolean
	return not (ue or kiki or keigen) and (maeKara == nil or maeKara >= P.Aida)
end

-- 奥義のタイムライン（攻撃の速さで伸び縮みさせたもの）の当たりの時刻。判定が無ければ nil
function OugiMiseba.yoteiOf(timeline: ActionState.Timeline): Yotei?
	local yotei: Yotei? = nil
	for _, scheduled in ActionState.hits(timeline) do
		if yotei then
			yotei.saisho = math.min(yotei.saisho, scheduled.at)
			yotei.saigo = math.max(yotei.saigo, scheduled.at)
		else
			yotei = { saisho = scheduled.at, saigo = scheduled.at }
		end
	end
	return yotei
end

-- 溜めの画角を寄せる秒と、寄せたまま保つ秒。最初の当たり saisho の少し前に戻し始める。okure は発動の知らせが届くまでに過ぎた秒。
-- 寄せる秒がほとんど残っていなければ nil（寄らない）
function OugiMiseba.yoseOf(saisho: number, okure: number): (number?, number)
	local g = P.Gakaku
	local nokori = saisho - g.Mae - okure
	if nokori < g.IriMin then
		return nil, 0
	end
	local iri = math.min(g.Iri, nokori)
	return iri, nokori - iri
end

-- 夜の場面か（溜めの間に画面を沈める強さを弱める）。jikoku は画面の時刻（0〜24）、yami は岩爺の闇の濃さ（0〜1）
function OugiMiseba.yoruKa(jikoku: number, yami: number): boolean
	return jikoku < P.Yoru.Asa or jikoku >= P.Yoru.Ban or yami > P.Yoru.Yami
end

-- 奥義の本数が mae から ima に変わった時の合図。maru は光らせる丸の番号（一度に何本増えても一番新しい 1 つだけ。増えていなければ nil）、
-- manten はちょうど上限 jogen に届いたか。mae が nil（戦闘に入った時の本数）なら、基準にするだけで合図を出さない
function OugiMiseba.aizuOf(mae: number?, ima: number, jogen: number): (number?, boolean)
	if mae == nil or ima <= mae then
		return nil, false
	end
	return ima, ima >= jogen
end

return OugiMiseba
