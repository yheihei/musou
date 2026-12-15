--!strict
-- 士気の計算。軍全体の士気を軍ごとに1本持ち、部隊の士気はそれを基準に近くの出来事で上下させる。
-- 出来事は上忍の撃破・秘計の発動の2種類で（拠点の制圧では士気を動かさない。#550、本人 2026-12-15）、種類・位置・得をする軍・起きた時刻を持つ。
--
-- - 出来事が起きると、軍全体の士気は得をする軍が上がり、相手の軍が下がる（applyToGun）
-- - 部隊の士気 = 軍全体の士気 + 部隊ごとの補正（率いる上忍を失ったときの下げ幅）+ 出来事の補正の和
--   − 大喝による動揺の下げ幅（ofButai）
-- - 出来事の補正は、得をする軍の部隊では上げ、相手の軍の部隊では下げる。
--   出来事の位置で最大になり、距離に比例して減って Radius で 0 になり、時間に比例して減って Duration で消える
-- - 軍全体の士気と部隊の士気は Min から Max までに収める
-- - 開始時の軍全体の士気は、ステージと軍から引く（shokiOf。#235、本人の依頼 2026-12-01「伊賀2は、敵は最初から士気が少し高めに」）。
--   Config.luau の Shiki 節の StageInitial にあればその値、無ければ Initial。開始時の値を読む所はどれもこの関数を通す
-- - 士気が下がる量には、下がる側の軍の倍率（SageBairitsu。味方軍 1・敵軍 0.5）を掛ける（sageRyo。#233、本人の依頼 2026-12-01
--   「敵の士気が落ちすぎ。落ち方を全ステージ半減」）。軍全体（applyToGun の相手の軍）と部隊（hosei の相手の軍の部隊、Butai.luau の
--   lowerShiki・loseJonin・setDoyo）の、下げる入口のどれもがこの関数を1回だけ通す。出来事の種類やステージでは分けない
-- - 士気が上がる量には、上がる側の軍の倍率を掛ける（ageRyo。#517、本人の依頼 2026-12-11「伊賀4は味方の士気が増えやすすぎる。
--   増え方2/3ぐらいに」）。倍率は Shiki 節の StageAgeBairitsu にステージと軍の値があればその値、無ければ AgeBairitsu（両軍 1）。
--   上げる入口（applyToGun の得をする軍、hosei の得をする軍の部隊、ageru、tochakuKobu の増えた分）のどれもがこの関数を1回だけ
--   通す。ステージ ID の分岐は書かない（shokiOf と同じく表から引く）。stageId を省くと既定の倍率
-- - 途中で着く将（#184。伊賀1はアトザ）が戦場に着くと、その将の軍全体の士気に、その時点の値へ TochakuBairitsu を1回だけ掛ける
--   （tochakuKobu。#184 の PM判断追記 2026-11-10）。掛けた後も Min から Max までに収め、Max を超えた分は切り捨てる。
--   掛けるのは軍全体の値だけで、部隊の士気は上の式のまま追従する（部隊の値には掛けない）。相手の軍の士気は変えない。
--   到着を起こした出来事（上忍の撃破）の applyToGun を先に済ませてから掛ける（順はサーバーが守る）。
--   戦闘の間に、出撃ごとに1回だけ（KobuJotai）
--
-- 上下の量・距離・時間は Config.luau の Shiki 節にある。時刻は引数で受け取る。Roblox の API は使わない。

local Characters = require("./Characters")
local Config = require("./Config")
local Gun = require("./Gun")

export type Params = Config.ShikiSection

-- 出来事の種類。上忍の撃破、秘計の発動
export type Kind = "JoninGekiha" | "Hikei"

-- 水平の位置。x は東、z は南が +（ワールドの座標）
export type Point = { x: number, z: number }

export type Dekigoto = {
	kind: Kind,
	position: Point,
	-- 得をする軍
	gun: Gun.Gun,
	-- 起きた時刻
	at: number,
}

-- 軍全体の士気。軍ごとに1本
export type GunShiki = { Mikatagun: number, Tekigun: number }

-- 士気を求める部隊。Butai.luau の部隊をそのまま渡せる
export type ButaiInput = {
	gun: Gun.Gun,
	position: Point,
	-- 部隊ごとの補正。軍全体の士気に足す
	shikiHosei: number,
	-- 大喝で動揺している間、士気から引く量（Butai.setDoyo が sageRyo を通した後の量）。動揺していなければ nil
	doyo: number?,
}

-- 途中で着いた将の鼓舞で、軍全体の士気がどうなったか。上がった・上限のままで増えない・増えない（0 のままなど）
export type KobuYosu = "Josho" | "Saikocho" | "Kawarazu"

-- 途中で着いた将の鼓舞の結果。掛ける前と後の軍全体の士気
export type Kobu = { gun: Gun.Gun, mae: number, ato: number, yosu: KobuYosu }

-- 途中で着いた将の鼓舞を、この出撃で済ませたか
export type KobuJotai = { zumi: boolean }

local Shiki = {}

Shiki.kinds = { "JoninGekiha", "Hikei" } :: { Kind }

-- 人物 id の将が倒れた時に士気を動かすか（#551。本人 2026-12-15「非ネームドの武将が倒されても士気の増減なし。敵味方ともに」）。
-- 名前の無い役（Characters の yaku）は動かさない。軍全体・近くの部隊の出来事（JoninGekiha）と、率いていた部隊の下げ
-- （Butai.loseJonin）と、窮地の倒された時の合計（Kyuchi.utaretaTashiOf に渡す共通の上下）のどれもがこの関数で決める
function Shiki.gekihaUgokasuKa(id: string): boolean
	return not Characters.yakuKa(id)
end

function Shiki.isKind(value: unknown): boolean
	return table.find(Shiki.kinds, value :: any) ~= nil
end

local function clamp(value: number, p: Params): number
	return math.clamp(value, p.Min, p.Max)
end

-- 軍 gun の士気（軍全体でも部隊でも）を下げる量。元の量 ryo に、下がる側の軍の倍率を掛ける（#233。本人の依頼 2026-12-01）。
-- 士気を下げる入口はどれも、下げる前にこの関数を1回だけ通す（出来事ごとに倍率を書かない）。下げない量（0 以下）はそのまま返す
function Shiki.sageRyo(gun: Gun.Gun, ryo: number, params: Params?): number
	if ryo <= 0 then
		return ryo
	end
	local p = params or Config.Shiki
	return ryo * p.SageBairitsu[gun]
end

-- ステージ stageId の軍 gun の士気が上がる量に掛ける倍率（#517）。StageAgeBairitsu にステージと軍の値があればその値、
-- 無ければ（ステージが nil のときも）AgeBairitsu
function Shiki.ageBairitsuOf(stageId: string?, gun: Gun.Gun, params: Params?): number
	local p = params or Config.Shiki
	local stage = if stageId then p.StageAgeBairitsu[stageId] else nil
	local value = if stage then stage[gun] else nil
	return value or p.AgeBairitsu[gun]
end

-- 軍 gun の士気（軍全体でも部隊でも）を上げる量。元の量 ryo に、ステージ stageId の上がる側の軍の倍率を掛ける（#517）。
-- 士気を上げる入口はどれも、上げる前にこの関数を1回だけ通す（出来事ごとに倍率を書かない）。上げない量（0 以下）はそのまま返す
function Shiki.ageRyo(gun: Gun.Gun, ryo: number, stageId: string?, params: Params?): number
	if ryo <= 0 then
		return ryo
	end
	return ryo * Shiki.ageBairitsuOf(stageId, gun, params)
end

-- ステージ stageId の軍 gun の、開始時の士気（#235。本人の依頼 2026-12-01）。ステージと軍の値が StageInitial にあればその値、
-- 無ければ（ステージが nil のときも）Initial。下限と上限に収める。開始時の値を読む所（軍全体の初期化と、士気を引く関数が
-- 無いときの部隊・単騎の上忍）はどれもここを通し、ステージ ID の分岐を書かない
function Shiki.shokiOf(stageId: string?, gun: Gun.Gun, params: Params?): number
	local p = params or Config.Shiki
	local stage = if stageId then p.StageInitial[stageId] else nil
	local value = if stage then stage[gun] else nil
	return clamp(value or p.Initial, p)
end

-- 開始時の軍全体の士気。stageId は出撃するステージ（省くと、どの軍も Initial）
function Shiki.newGun(params: Params?, stageId: string?): GunShiki
	local p = params or Config.Shiki
	return { Mikatagun = Shiki.shokiOf(stageId, "Mikatagun", p), Tekigun = Shiki.shokiOf(stageId, "Tekigun", p) }
end

-- 出来事を軍全体の士気に反映する。得をする軍は上がり（上がる量は ageRyo）、相手の軍は下がる（下がる量は sageRyo）。
-- stageId は出撃しているステージ。gunShiki を書き換える
function Shiki.applyToGun(gunShiki: GunShiki, kind: Kind, gun: Gun.Gun, params: Params?, stageId: string?)
	local p = params or Config.Shiki
	local amount = p.Dekigoto[kind].Gun
	local opponent = Gun.opponentOf(gun)
	gunShiki[gun] = clamp(gunShiki[gun] + Shiki.ageRyo(gun, amount, stageId, p), p)
	gunShiki[opponent] = clamp(gunShiki[opponent] - Shiki.sageRyo(opponent, amount, p), p)
end

-- 軍 gun の軍全体の士気に ryo を足し、下限と上限に収める（#202。段の効果 ShikiAgeru。相手の軍は下げない）。足す量は
-- ステージ stageId の上がる側の軍の倍率（ageRyo）を 1 回通す。gunShiki を書き換え、結果を返す（鼓舞と同じ形。値が増えれば
-- Josho、上限のままなら Saikocho、ほかは Kawarazu）
function Shiki.ageru(gunShiki: GunShiki, gun: Gun.Gun, ryo: number, params: Params?, stageId: string?): Kobu
	local p = params or Config.Shiki
	local mae = gunShiki[gun]
	local ato = clamp(mae + Shiki.ageRyo(gun, ryo, stageId, p), p)
	gunShiki[gun] = ato
	local yosu: KobuYosu = if ato > mae then "Josho" elseif ato >= p.Max then "Saikocho" else "Kawarazu"
	return { gun = gun, mae = mae, ato = ato, yosu = yosu }
end

-- 軍 gun の軍全体の士気を ryo だけ下げ、下限と上限に収める（#244。攻城兵器の働き ShikiSageru。相手の軍は上げない）。下げる量は
-- ほかの下げる入口と同じく、下がる側の軍の倍率（sageRyo）を 1 回通す。gunShiki を書き換え、下げる前と後の値を返す
function Shiki.sageru(gunShiki: GunShiki, gun: Gun.Gun, ryo: number, params: Params?): (number, number)
	local p = params or Config.Shiki
	local mae = gunShiki[gun]
	local sage = Shiki.sageRyo(gun, ryo, p)
	local ato = clamp(mae - (if sage > 0 then sage else 0), p)
	gunShiki[gun] = ato
	return mae, ato
end

-- 出撃ごとの、途中で着いた将の鼓舞の記憶（まだ済ませていない）
function Shiki.newKobu(): KobuJotai
	return { zumi = false }
end

-- 途中で着いた将の鼓舞。軍 gun の軍全体の士気に TochakuBairitsu を掛け、下限と上限に収める（上限を超えた分は切り捨てる）。
-- gunShiki と jotai を書き換え、結果を返す。sentochu（戦闘のフェーズの間か）でないときと、この出撃で済ませていたら何もせず nil
-- （到着の条件が同時に2つ起きても、再実体化・再接近・再送でも重ねない。決着の後は掛けない）。
-- 値が増えなければ上昇とはしない（上限のままなら Saikocho、ほかは Kawarazu）。増えた分（掛けた後 − 掛ける前）にだけ、
-- ステージ stageId の上がる側の軍の倍率（ageRyo）を 1 回通す
function Shiki.tochakuKobu(
	jotai: KobuJotai,
	gunShiki: GunShiki,
	gun: Gun.Gun,
	sentochu: boolean,
	params: Params?,
	stageId: string?
): Kobu?
	if jotai.zumi or not sentochu then
		return nil
	end
	local p = params or Config.Shiki
	jotai.zumi = true
	local mae = gunShiki[gun]
	local ato = clamp(mae + Shiki.ageRyo(gun, mae * p.TochakuBairitsu - mae, stageId, p), p)
	gunShiki[gun] = ato
	local yosu: KobuYosu = if ato > mae then "Josho" elseif ato >= p.Max then "Saikocho" else "Kawarazu"
	return { gun = gun, mae = mae, ato = ato, yosu = yosu }
end

-- 1つの出来事が、gun の軍の位置 position にいる部隊の士気に足す補正。得をする軍の部隊を上げる量はステージ stageId の
-- ageRyo を、相手の軍の部隊を下げる量は sageRyo を通す
function Shiki.hosei(
	dekigoto: Dekigoto,
	gun: Gun.Gun,
	position: Point,
	now: number,
	params: Params?,
	stageId: string?
): number
	local p = params or Config.Shiki
	local age = math.max(now - dekigoto.at, 0)
	if age >= p.Duration then
		return 0
	end
	local dx, dz = position.x - dekigoto.position.x, position.z - dekigoto.position.z
	local distance = math.sqrt(dx * dx + dz * dz)
	if distance >= p.Radius then
		return 0
	end
	local amount = p.Dekigoto[dekigoto.kind].Butai * (1 - distance / p.Radius) * (1 - age / p.Duration)
	return if dekigoto.gun == gun then Shiki.ageRyo(gun, amount, stageId, p) else -Shiki.sageRyo(gun, amount, p)
end

-- 部隊の士気。軍全体の士気に、部隊ごとの補正と出来事の補正の和を足し、動揺の下げ幅を引いて、下限と上限に収める。
-- stageId は出撃しているステージ（出来事の補正の上がる量の倍率。hosei）
function Shiki.ofButai(
	gunShiki: GunShiki,
	butai: ButaiInput,
	dekigotoList: { Dekigoto },
	now: number,
	params: Params?,
	stageId: string?
): number
	local p = params or Config.Shiki
	local total = gunShiki[butai.gun] + butai.shikiHosei - (butai.doyo or 0)
	for _, dekigoto in dekigotoList do
		total += Shiki.hosei(dekigoto, butai.gun, butai.position, now, p, stageId)
	end
	return clamp(total, p)
end

-- 補正の消えた（起きてから Duration 秒たった）出来事を一覧から外し、外した数を返す。dekigotoList を書き換える
function Shiki.prune(dekigotoList: { Dekigoto }, now: number, params: Params?): number
	local p = params or Config.Shiki
	local removed = 0
	for index = #dekigotoList, 1, -1 do
		if now - dekigotoList[index].at >= p.Duration then
			table.remove(dekigotoList, index)
			removed += 1
		end
	end
	return removed
end

return Shiki
