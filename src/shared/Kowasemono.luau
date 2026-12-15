--!strict
-- 壊せる物を攻撃の的にする計算（#564。全ステージ共通。兵器・灯と、罠の置物 #565 が同じ決まりを使う）。Roblox の API は使わない。
-- 物の登録と当てる所は KowasemonoService、値は Config.luau の Heiki 節（KogekiKyori・OshiBairitsu・DojiKiru・TeppoIryoku・
-- TeppoKijunHeisu）。親 #559 の決まり「体力と耐久は、狙われて攻撃が当たった時だけ減る。時間や近くにいる人数では減らない」
--
-- - 近く（壊しに来る隊の下忍の個体が出ている。tookuKa が false）: 個体が物へ斬りかかり（同時に DojiKiru 体まで）、斬りが
--   当たった時だけ ichigekiOf だけ減る。誰も斬れていなければ減らない（データの計算へ戻さない）
-- - 遠く（個体が出ていない）: 物から KogekiKyori 以内の壊しに来る隊が、押す力のうち物へ向いた分（oshiOf）で減る。押す力は
--   交戦の相手の部隊・単騎の将・物の数で等しく分ける（wariaiOf。Kosen.wariaiOf と同じ分け方）。個体戦の担当の兵は除く
--   （Tanki.hidanRate と同じ）。遠くの交戦の損害の倍率（Enkei）は掛けない
-- - 鉄砲: 1 隊の 1 斉射で 1 回まで teppoOf だけ減る
-- - 1 撃は、全部当たった時に遠くの毎秒とそろう（隊の毎秒 × 平均の攻撃の間 ÷ DojiKiru）

local Config = require("./Config")
local Kosen = require("./Kosen")

export type Params = Config.HeikiSection

local Kowasemono = {}

-- 部隊 side（Kosen.Side。kirikomi の兵は除く）が、士気 aiteShiki の軍の物へ向ける毎秒の威力（耐久）。wariai は押す力のうち
-- その物へ向ける割合（wariaiOf。省くと 1。0〜1 に収める）
function Kowasemono.oshiOf(side: Kosen.Side, aiteShiki: number, wariai: number?, params: Params?): number
	local p = params or Config.Heiki
	local heisu = math.max(math.floor(side.heisu), 0)
	local kirikomi = math.clamp(math.floor(side.kirikomi or 0), 0, heisu)
	local tanto = table.clone(side)
	tanto.heisu = heisu - kirikomi
	local push = Kosen.push(tanto, { heisu = 0, shiki = aiteShiki })
	local bai = math.clamp(wariai or 1, 0, 1)
	return push * Config.Kosen.LossRate * Config.Genin.MaxHealth * p.OshiBairitsu * bai
end

-- 押す力を向ける相手が、部隊 kosenSu・単騎の将 tankiSu・物 monoSu のとき、物 1 つへ向ける割合（物が無ければ 0）
function Kowasemono.wariaiOf(kosenSu: number, tankiSu: number, monoSu: number): number
	local mono = math.max(math.floor(monoSu), 0)
	if mono < 1 then
		return 0
	end
	local _, hitotsu = Kosen.wariaiOf(kosenSu, math.max(math.floor(tankiSu), 0) + mono)
	return hitotsu
end

-- 下忍の個体の平均の攻撃の間（秒。Zensen 節の間隔 + 乱数の秒の半分。EnemyService の nextSwingTime と同じ）
function Kowasemono.kankakuOf(zensen: Config.ZensenSection?): number
	local z = zensen or Config.Zensen
	return z.AttackInterval + z.AttackRandom / 2
end

-- 部隊 side の下忍の個体が物へ当てる 1 撃（隊全体の毎秒 × 平均の攻撃の間 ÷ 同時に斬れる数。個体戦の担当も数える）
function Kowasemono.ichigekiOf(
	side: Kosen.Side,
	aiteShiki: number,
	params: Params?,
	zensen: Config.ZensenSection?
): number
	local p = params or Config.Heiki
	local zentai = table.clone(side)
	zentai.kirikomi = nil
	return Kowasemono.oshiOf(zentai, aiteShiki, 1, p) * Kowasemono.kankakuOf(zensen) / math.max(p.DojiKiru, 1)
end

-- 兵 heisu の鉄砲の隊の 1 斉射の対物の威力（基準の兵数を下回れば比例して落とす）
function Kowasemono.teppoOf(heisu: number, params: Params?): number
	local p = params or Config.Heiki
	if heisu <= 0 then
		return 0
	end
	if p.TeppoKijunHeisu <= 0 then
		return p.TeppoIryoku
	end
	return p.TeppoIryoku * math.min(heisu / p.TeppoKijunHeisu, 1)
end

-- 隊と物の組を遠くの計算で数えるか。deteiru は隊の出ている下忍の個体の数、kyori は隊から物までの水平の距離。
-- 個体が出ていれば近く（個体の斬りだけで数える）
function Kowasemono.tookuKa(deteiru: number, kyori: number, params: Params?): boolean
	local p = params or Config.Heiki
	return deteiru <= 0 and kyori <= p.KogekiKyori
end

return Kowasemono
