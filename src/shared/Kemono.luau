--!strict
-- 獣の体（#383 #384。宇迦の伏兵の狐火、イズナの隊の管狐、狐火頭）の動き。Meshy の四つ足のリグの 7 つのクリップを、リポジトリの中の
-- 表（Kemono<型紙の ID>.luau。tools/kemono/kemono_clips.py の生成物）から読み、全員の画面の KemonoController が骨の
-- Bone.Transform に書く（公開したアニメーションの ID は使わない。Transform は複製されない）。Roblox の API は使わない
-- （体へ Attribute を書く関数は、渡された体の SetAttribute を呼ぶだけ）。数値は Config.luau の Kemono 節。
--
-- - 獣の体は型紙の Attribute の Kemono（値は表の ID。Karada.KEMONO_ATTRIBUTE）で見分ける。組んだ体と写しにも残る
-- - 待機（Taiki）と走り（Hashiru）は、合図なしに体の水平の速さで選ぶ（下忍の Motions.geninLocomotionOf と同じ境。
--   Config.luau の GeninMotion 節）。走りは、体の速さとクリップの足の速さ（表の hashiru に体の縮尺を掛けたもの）の比で流す
-- - 攻撃と被弾の反応の動きは、サーバーが体の Attribute に、動きの名前（MEI）・始めた時刻（AT。サーバーの時刻）・決めの姿までの
--   秒（UTSU）を書く（kaku）。消すと（kesu）Modori 秒で待機と走りへ戻す。攻撃は下忍の斬り（EnemyService。斬る瞬間 KiruMa）と
--   将の型（JoninKotaiService。型の判定の時刻）で、反応は Motions.geninReactionOf の項目から引く（hannoMeiOf）
-- - 動きは、決めの姿（クリップの utsu）が UTSU の秒に来るよう、始めから決めの姿までを縮めて（伸ばして）流す（jikanOf）。
--   決めの姿の後は等速。倒れる動き（hold）は終わりの姿で止まる
-- - 当たり・判定の時刻・半径・ダメージは変えない（見た目だけ）
-- - 表の値は骨ごとの Transform の回転（x・y・z・w）と、根の骨（hone の最初）の位置（GLB の長さ。体の縮尺を掛ける）

local Config = require("./Config")
local Karada = require("./Karada")
local KemonoKitsuneBi = require("./KemonoKitsuneBi")
local KemonoKudagitsune = require("./KemonoKudagitsune")
local Motions = require("./Motions")

local Kemono = {}

-- 獣の体の印（値は表の ID）と、動きの名前・始めた時刻（workspace:GetServerTimeNow()）・決めの姿までの秒を書く体の Attribute
Kemono.ATTRIBUTE = Karada.KEMONO_ATTRIBUTE
Kemono.MEI = "KemonoMei"
Kemono.AT = "KemonoAt"
Kemono.UTSU = "KemonoUtsu"

-- 動きの名前
Kemono.TAIKI = "Taiki"
Kemono.HASHIRU = "Hashiru"
Kemono.KAMITSUKI = "Kamitsuki"
Kemono.TOTSUGEKI = "Totsugeki"
Kemono.SHIPPO = "Shippo"
Kemono.HIRUMU = "Hirumu"
Kemono.TAORERU = "Taoreru"

-- 攻撃の動き（決めの姿の後に体が歩き出したら、終わりを待たずに戻す）
Kemono.KOGEKI = {
	Kamitsuki = true,
	Totsugeki = true,
	Shippo = true,
} :: { [string]: boolean }

-- 動き。fps は 1 秒のコマ数、length は秒、loop はくり返すか、hold は終わりの姿で止めるか、utsu は決めの姿の秒、
-- furi は尻尾の炎を出す間（始めと終わりの秒）、koma は 1 コマ 1 行の文字列
export type Clip = {
	fps: number,
	length: number,
	loop: boolean,
	hold: boolean?,
	utsu: number?,
	furi: { number }?,
	koma: { string },
}

-- 型紙ごとの表。hone は値を書く骨の並び（最初が根の骨）、hashiru は走りを等速で流したときの足の速さ（GLB の長さ/秒）
export type Hyo = {
	hone: { string },
	hashiru: number,
	clips: { [string]: Clip },
}

Kemono.HYO = {
	KitsuneBi = KemonoKitsuneBi,
	Kudagitsune = KemonoKudagitsune,
} :: { [string]: Hyo }

-- 文字から値へ（0〜61）。kemono_clips.py の ALPHA と同じ並び
local ALPHA = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz"
local KIZAMI = 1900
local ICHI_HABA = 8
local ICHI_KIZAMI = 10000
local atai: { [number]: number } = {}
for index = 1, #ALPHA do
	atai[string.byte(ALPHA, index)] = index - 1
end

-- 読んだコマ（動き → コマの番号 → 値の列）。1 回読めば使い回す
local yonda: { [Clip]: { [number]: { number } } } = {}

-- 体 model（の Attribute）の表の ID。獣の体でなければ nil
function Kemono.idOf(model: any): string?
	local id = model:GetAttribute(Kemono.ATTRIBUTE)
	return if type(id) == "string" and Kemono.HYO[id] then id else nil
end

-- 体 model の表。獣の体でなければ nil
function Kemono.hyoOf(model: any): Hyo?
	local id = Kemono.idOf(model)
	return if id then Kemono.HYO[id] else nil
end

-- 表 hyo の 1 コマの値の数（回転 4 つ × 骨の数と、根の骨の位置 3 つ）
function Kemono.ataiKazuOf(hyo: Hyo): number
	return #hyo.hone * 4 + 3
end

-- 表 hyo の動き clip の番号 index（1 から）のコマの値の列。回転（x・y・z・w）が骨の順に並び、最後の 3 つが根の骨の位置
function Kemono.komaOf(hyo: Hyo, clip: Clip, index: number): { number }
	local list = yonda[clip]
	if not list then
		list = {}
		yonda[clip] = list
	end
	local koma = list[index]
	if koma then
		return koma
	end
	local text = clip.koma[index]
	local kaiten = #hyo.hone * 4
	local values = table.create(kaiten + 3, 0)
	for i = 1, kaiten do
		local hi, lo = string.byte(text, i * 2 - 1, i * 2)
		values[i] = (atai[hi] * 62 + atai[lo]) / KIZAMI - 1
	end
	for i = 1, 3 do
		local at = kaiten * 2 + (i - 1) * 3
		local a, b, c = string.byte(text, at + 1, at + 3)
		values[kaiten + i] = (atai[a] * 3844 + atai[b] * 62 + atai[c]) / ICHI_KIZAMI - ICHI_HABA
	end
	list[index] = values
	return values
end

-- 動き clip の秒 t の、前後のコマの番号と混ぜる割合（0 で前、1 で後）。くり返す動きは長さで折り返し、くり返さない動きは端で止まる
function Kemono.ichiOf(clip: Clip, t: number): (number, number, number)
	local kazu = #clip.koma
	if clip.loop then
		t %= clip.length
	else
		t = math.clamp(t, 0, clip.length)
	end
	if not clip.loop and t >= clip.length then
		return kazu, kazu, 0
	end
	local at = t * clip.fps
	local mae = math.floor(at)
	local wari = at - mae
	if mae >= kazu - 1 then
		if clip.loop then
			return kazu, 1, wari
		end
		return kazu, kazu, 0
	end
	return mae + 1, mae + 2, wari
end

-- 値の列 a と b を割合 w（0 で a、1 で b）で混ぜて out に書く（komaOf と同じ並び。回転は近い側の向きで混ぜて長さ 1 に直す）
function Kemono.mazeru(hyo: Hyo, a: { number }, b: { number }, w: number, out: { number })
	local kaiten = #hyo.hone * 4
	for i = 1, kaiten, 4 do
		local ax, ay, az, aw = a[i], a[i + 1], a[i + 2], a[i + 3]
		local bx, by, bz, bw = b[i], b[i + 1], b[i + 2], b[i + 3]
		if ax * bx + ay * by + az * bz + aw * bw < 0 then
			bx, by, bz, bw = -bx, -by, -bz, -bw
		end
		local x, y, z, ww = ax + (bx - ax) * w, ay + (by - ay) * w, az + (bz - az) * w, aw + (bw - aw) * w
		local nagasa = math.sqrt(x * x + y * y + z * z + ww * ww)
		if nagasa < 1e-6 then
			x, y, z, ww, nagasa = 0, 0, 0, 1, 1
		end
		out[i], out[i + 1], out[i + 2], out[i + 3] = x / nagasa, y / nagasa, z / nagasa, ww / nagasa
	end
	for i = kaiten + 1, kaiten + 3 do
		out[i] = a[i] + (b[i] - a[i]) * w
	end
end

-- 表 hyo の動き clip の秒 t の姿を out に書く（komaOf と同じ並び）
function Kemono.yomu(hyo: Hyo, clip: Clip, t: number, out: { number })
	local mae, ato, wari = Kemono.ichiOf(clip, t)
	Kemono.mazeru(hyo, Kemono.komaOf(hyo, clip, mae), Kemono.komaOf(hyo, clip, ato), wari, out)
end

-- 動きを始めてから t 秒の、クリップの秒。clipUtsu はクリップの決めの姿の秒、utsu はそれを合わせる秒（始めてから。nil なら合わせず
-- 等速）。始めから決めの姿までは clipUtsu ÷ utsu の速さ（Config.luau の Kemono 節の MaeHayasa の下限と上限で抑える）で流し、
-- 上限で抑えたときは始めの溜めを飛ばして始め、下限で抑えたときは始めの姿で待つ。決めの姿の後は等速
function Kemono.jikanOf(clipUtsu: number?, utsu: number?, t: number): number
	if clipUtsu == nil or utsu == nil then
		return t
	end
	if t >= utsu then
		return clipUtsu + (t - utsu)
	end
	local params = Config.Kemono.MaeHayasa
	local hayasa = if utsu > 0 then math.clamp(clipUtsu / utsu, params.Min, params.Max) else params.Max
	local tobasu = math.max(clipUtsu - utsu * hayasa, 0)
	local matsu = math.max(utsu - (clipUtsu - tobasu) / hayasa, 0)
	return tobasu + math.max(t - matsu, 0) * hayasa
end

-- 動き clip を始めてから t 秒（クリップの秒は clipT）の重み（0〜1）。Iri 秒で入り、くり返さず止めない動きは終わりの De 秒で抜ける。
-- 止める動き（hold）は終わった後も 1、ほかは終わった後は 0
function Kemono.omomiOf(clip: Clip, t: number, clipT: number): number
	local params = Config.Kemono
	if t < 0 then
		return 0
	end
	local iri = if params.Iri > 0 then math.clamp(t / params.Iri, 0, 1) else 1
	if clip.loop or clip.hold then
		return iri
	end
	if clipT >= clip.length then
		return 0
	end
	local de = if params.De > 0 then math.clamp((clip.length - clipT) / params.De, 0, 1) else 1
	return math.min(iri, de)
end

-- 動き clip のクリップの秒 clipT が、尻尾の炎を出す間（furi）の中か
function Kemono.furiChuka(clip: Clip, clipT: number): boolean
	local furi = clip.furi
	return furi ~= nil and clipT >= furi[1] and clipT <= furi[2]
end

-- 待機と走りのどちらを流すか（Taiki か Hashiru）。current は今の動き、speed は体の水平の速さ、stillFor は止まってからの秒
function Kemono.idoOf(current: string?, speed: number, stillFor: number): string
	local params = Config.GeninMotion
	local ima = if current == Kemono.HASHIRU then "Run" else "Idle"
	local tsugi = Motions.geninLocomotionOf(ima, speed, stillFor, params.MoveThreshold, params.IdleDelay)
	return if tsugi == "Run" then Kemono.HASHIRU else Kemono.TAIKI
end

-- 表 hyo の走りを流す速さの倍率。speed は体の水平の速さ（スタッド/秒）、scale は体の縮尺（Model:GetScale()）
function Kemono.hashiruBaiOf(hyo: Hyo, speed: number, scale: number): number
	local params = Config.Kemono.HashiruBai
	local ashi = hyo.hashiru * scale
	if ashi <= 0 then
		return 1
	end
	return math.clamp(speed / ashi, params.Min, params.Max)
end

-- 下忍の個体の攻撃で流す動き（Config.luau の Kemono 節の Kogeki の重みで引く）。r は 0 以上 1 未満の乱数
function Kemono.kogekiMeiOf(r: number): string
	local names: { string } = {}
	local goukei = 0
	for name, omomi in Config.Kemono.Kogeki do
		if omomi > 0 then
			table.insert(names, name)
			goukei += omomi
		end
	end
	table.sort(names)
	local kijun = r * goukei
	for _, name in names do
		kijun -= Config.Kemono.Kogeki[name]
		if kijun < 0 then
			return name
		end
	end
	return names[#names] or Kemono.KAMITSUKI
end

-- 将の型 kataId で流す動き。Kobetsu の型 ID が先、ほかは無双乱舞の型（musou）・チャージの型（charge）・それ以外の順
function Kemono.kataMeiOf(kataId: string, charge: boolean, musou: boolean): string
	local params = Config.Kemono.Kata
	local kobetsu = params.Kobetsu[kataId]
	if kobetsu then
		return kobetsu
	end
	if musou then
		return params.Musou
	elseif charge then
		return params.Charge
	end
	return params.Futsu
end

-- 被弾の反応のモーションの項目 item（Motions.geninReactionOf）で流す動き。流さない項目（起き上がり）と nil は nil
function Kemono.hannoMeiOf(item: string?): string?
	return if item then Config.Kemono.Hanno[item] else nil
end

-- 獣の体の寝姿（Combat/Hanno の lieHeight と liePitch）。倒れても体（HumanoidRootPart）は立った高さのまま回さず、倒れる姿は
-- 動き（Taoreru）で見せる。hipHeight は Humanoid.HipHeight、rootHeight は HumanoidRootPart の高さ
function Kemono.neOf(hipHeight: number, rootHeight: number): (number, number)
	return hipHeight + rootHeight / 2, -90
end

-- 体 model に、動き mei を時刻 now（サーバーの時刻）に始めたと書く。utsu は決めの姿までの秒（省くと等速）
function Kemono.kaku(model: any, mei: string, now: number, utsu: number?)
	model:SetAttribute(Kemono.MEI, mei)
	model:SetAttribute(Kemono.UTSU, utsu)
	model:SetAttribute(Kemono.AT, now)
end

-- 体 model の動きをやめる（Modori 秒で待機と走りへ戻る）
function Kemono.kesu(model: any)
	model:SetAttribute(Kemono.AT, nil)
end

-- 体 model の攻撃の動きだけをやめる（型をやめた。後から書いた被弾の反応の動きは残す）
function Kemono.kogekiWoKesu(model: any)
	local mei = model:GetAttribute(Kemono.MEI)
	if type(mei) == "string" and Kemono.KOGEKI[mei] then
		Kemono.kesu(model)
	end
end

-- 体 model の被弾の反応の項目 item（Motions.geninReactionOf。nil なら反応の外）の動きを時刻 now に書く。流さない項目と
-- 反応の外は、今の動きをやめる
function Kemono.hannoWo(model: any, item: string?, now: number)
	local mei = Kemono.hannoMeiOf(item)
	if mei then
		Kemono.kaku(model, mei, now, Config.Kemono.HannoUtsu[mei])
	else
		Kemono.kesu(model)
	end
end

return Kemono
