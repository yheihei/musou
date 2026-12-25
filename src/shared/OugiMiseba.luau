--!strict
-- 自分の奥義の発動の見せ場の決め方（#634 の PM判断 2026-12-25。本人「より爽快により派手に」）。どの版で出すか・時刻ごとの帯の見え方・
-- 溜めの画角の秒・ゲージの合図を決める。出した本人の画面だけの見た目で、判定・威力・技の長さはサーバーが決めて変えない。
-- 値は Config.luau の OugiMiseba 節。Roblox の API は使わない。
-- 帯はクライアントの OugiObi、画面の色・画角・曲・光は OugiMisebaController、ゲージの合図は OugiAizu が出す。
--
-- - ゲームは止めず、奥義の溜め（最初の当たりまでの 0.2〜0.95 秒）に重ねる。技の時刻は Config.Ougi.Timelines から読み、人物で分けない
-- - 版は 3 つ（hanOf）。Nagai は墨帯・立ち絵・名前と、画面の色・溜めの画角・曲の下げ。Mijikai は名前だけで、続けて出した奥義と、危機・
--   演出の軽減の間。Nashi は、上の大演出（秘計・敵将の討ち取り）が出ている間で、帯を出さない
-- - 最後の一撃の光は、どの版でも、実際に当たった時だけ 1 回の奥義に 1 回出す（空振りでは出さない）

local ActionState = require("./ActionState")
local Config = require("./Config")
local Sumiobi = require("./Sumiobi")
local TouchLayout = require("./TouchLayout")

local OugiMiseba = {}

local P = Config.OugiMiseba

export type Han = "Nagai" | "Mijikai" | "Nashi"
export type Tachie = Config.OugiMisebaTachie

-- 1 回の奥義の当たりの時刻（発動からの秒）。saisho は最初、saigo は最後の一撃
export type Yotei = {
	saisho: number,
	saigo: number,
}

-- 帯の見え方。koi は全体の濃さ、obi は墨の帯が走った割合、tachie は立ち絵の濃さ、tachieX は立ち絵の横のずれ、mei は名前の濃さ、
-- meiBai は名前の倍率、hikari は名前の白さ（1 で真っ白、0 で白から金）、zureX は消え際の右への動き（ずれは見本のピクセル）
export type Jotai = {
	mieru: boolean,
	koi: number,
	obi: number,
	tachie: number,
	tachieX: number,
	mei: number,
	meiBai: number,
	hikari: number,
	zureX: number,
}

local function clamp01(value: number): number
	return math.clamp(value, 0, 1)
end

-- 0 から 1 へ、少し行き過ぎてから戻る動き（iki は行き過ぎの強さ）
local function ikisugiru(u: number, iki: number): number
	local v = clamp01(u) - 1
	return 1 + (iki + 1) * v ^ 3 + iki * v ^ 2
end

-- 今の発動をどの版で出すか。maeKara は前の奥義の発動からの秒（無ければ nil）、kiki は危機か、keigen は演出の軽減の間か、ue は上の大演出
-- （秘計・敵将の討ち取り）が出ているか
function OugiMiseba.hanOf(maeKara: number?, kiki: boolean, keigen: boolean, ue: boolean): Han
	if ue then
		return "Nashi"
	end
	if kiki or keigen or (maeKara ~= nil and maeKara < P.Aida) then
		return "Mijikai"
	end
	return "Nagai"
end

-- 出しておく秒（薄くし始めるまで）と、消えきるまでの秒
function OugiMiseba.jikanOf(han: Han): (number, number)
	if han == "Nagai" then
		local hold = Config.DaiEnshutsu.OugiTime
		return hold, hold + P.Kieru
	end
	return P.Mijikai.Jikan - P.Mijikai.Kieru, P.Mijikai.Jikan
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

-- 帯の、出し始めてから t 秒の見え方。keigen は演出の軽減の間か（名前を動かさずに薄く出し入れするだけにする）
function OugiMiseba.jotaiOf(han: Han, t: number, keigen: boolean): Jotai
	local hold, total = OugiMiseba.jikanOf(han)
	local nagai = han == "Nagai"
	local u = clamp01((t - hold) / (total - hold))
	local jotai: Jotai = {
		mieru = t >= 0 and t < total,
		koi = 1 - u,
		obi = 0,
		tachie = 0,
		tachieX = 0,
		mei = 0,
		meiBai = 1,
		hikari = 0,
		zureX = 0,
	}
	if keigen then
		jotai.mei = clamp01(t / Config.Sumiobi.KeigenIn)
		return jotai
	end
	local m = P.Mei
	if nagai then
		local e = P.Tachie
		jotai.obi = Sumiobi.easeOut(t / P.Obi.In)
		jotai.tachie = clamp01((t - e.At) / e.Fade)
		jotai.tachieX = -e.Zure * (1 - ikisugiru((t - e.At) / e.In, e.Iki))
		jotai.zureX = P.Zure * u ^ 2
	end
	-- 名前は速さを増しながら着く（叩き付ける）
	local tm = t - (if nagai then m.At else 0)
	jotai.mei = clamp01(tm / m.Fade)
	jotai.meiBai = 1 + (m.Bai - 1) * (1 - clamp01(tm / m.In) ^ 2)
	jotai.hikari = 1 - clamp01((tm - m.In) / m.Hikari)
	return jotai
end

-- 帯の長さ（見本のピクセル）。秘計の帯と同じ置き場所 okiba で、ミニマップ（画面のピクセル。無ければ nil）に掛かる幅の狭い窓だけ、
-- その左 aida ピクセルで終わらせる
function OugiMiseba.nagasaOf(okiba: Sumiobi.Okiba, minimap: Sumiobi.Rect?, aida: number): number
	if not minimap or not TouchLayout.overlaps(Sumiobi.obiOf("Hikei", okiba), minimap, aida) then
		return okiba.nagasa
	end
	return math.max((minimap.x - aida - okiba.x) / okiba.scale, 0)
end

-- 立ち絵の大きさ。大きい立ち絵（帯の上へはみ出す）は、上の真ん中の戦況の左端 jokyoX（画面のピクセル。操作ボタンを出している配置では
-- nil）に掛からない時だけ使う
function OugiMiseba.tachieOf(okiba: Sumiobi.Okiba, jokyoX: number?): Tachie
	local oo = P.Tachie.Oo
	if jokyoX and okiba.x + (oo.X + oo.Okisa * P.Tachie.Migi) * okiba.scale <= jokyoX then
		return oo
	end
	return P.Tachie.Chiisai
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
