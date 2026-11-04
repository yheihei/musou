--!strict
-- ガードで防いだ当たりの押し戻しの距離と秒（#56 の PM判断 2026-11-04 20:47、#108 の PM判断 2026-11-04 20:48）。プレイヤー（DamageService と
-- Combat/Push）と、敵軍の上忍・首領の個体（JoninKotaiService と Combat/Hanno）が共通に使う。値は Config.luau の Guard 節の Oshi。
-- 体を動かす側が、壁と足元の床の端の手前で距離だけを打ち切る。時刻は引数で受け取り、Roblox の API は使わない。
--
-- - 反応が吹き飛びか打ち上げの当たりは強打（Kyoda）、ほかは通常（Tsujo）
-- - 同じ攻撃元から Doji 秒の中に届いた当たりは同じ命中として1回に数え、重複は動かさない（choufuku。同じ時刻の判定がいくつあっても1回）
-- - 窓（Mado 秒）の中で押し戻す距離の合計が Joshi を超えないよう、距離を打ち切る（uchikiri）。重なった多段で瞬間ワープしない。
--   打ち切っても速さは変えない（距離に合わせて秒も縮める）
-- - 関数は状態を書き換えず、新しい状態を返す

local Config = require("./Config")

export type Params = Config.GuardOshiDef

export type Jotai = {
	-- 窓の中で押し戻した距離
	rireki: { { at: number, kyori: number } },
	-- 最後に数えた命中の時刻と攻撃元
	saigoAt: number?,
	saigoMoto: vector?,
}

export type Kekka = {
	-- 押し戻す距離（スタッド）と秒。動かさないなら 0
	kyori: number,
	byo: number,
	-- 強打か
	kyoda: boolean,
	-- 同じ命中の重複か（動かさず、数えない）
	choufuku: boolean,
	-- 窓の上限で距離を打ち切ったか
	uchikiri: boolean,
}

local GuardOshi = {}

-- 同じ攻撃元とみなす距離（スタッド）
local DOJI_ICHI = 0.01
-- これより短い距離は動かさない（スタッド）
local EPSILON = 1e-3

function GuardOshi.new(): Jotai
	return { rireki = {}, saigoAt = nil, saigoMoto = nil }
end

-- 反応 reaction の当たりが強打か（吹き飛びか打ち上げ）
function GuardOshi.isKyoda(reaction: Config.Reaction): boolean
	return reaction == "Knockback" or reaction == "Launch"
end

-- 時刻 now に窓の中に残っている履歴と距離の合計
local function nokoriOf(params: Params, jotai: Jotai, now: number): ({ { at: number, kyori: number } }, number)
	local rireki = {}
	local sum = 0
	for _, item in jotai.rireki do
		if now - item.at < params.Mado then
			table.insert(rireki, item)
			sum += item.kyori
		end
	end
	return rireki, sum
end

-- 時刻 now の窓の中で押し戻した距離の合計（窓口の確認用）
function GuardOshi.gokei(params: Params, jotai: Jotai, now: number): number
	local _, sum = nokoriOf(params, jotai, now)
	return sum
end

-- 時刻 now に攻撃元 origin の反応 reaction の当たりを防いだときの、新しい状態と押し戻し
function GuardOshi.kimeru(
	params: Params,
	jotai: Jotai,
	now: number,
	origin: vector,
	reaction: Config.Reaction
): (Jotai, Kekka)
	local kyoda = GuardOshi.isKyoda(reaction)
	local rireki, sum = nokoriOf(params, jotai, now)
	local saigoAt, saigoMoto = jotai.saigoAt, jotai.saigoMoto
	if saigoAt and saigoMoto and now - saigoAt <= params.Doji and vector.magnitude(origin - saigoMoto) <= DOJI_ICHI then
		return { rireki = rireki, saigoAt = saigoAt, saigoMoto = saigoMoto }, {
			kyori = 0,
			byo = 0,
			kyoda = kyoda,
			choufuku = true,
			uchikiri = false,
		}
	end
	local def = if kyoda then params.Kyoda else params.Tsujo
	local kyori = math.clamp(def.Kyori, 0, math.max(params.Joshi - sum, 0))
	local uchikiri = kyori < def.Kyori
	if kyori < EPSILON then
		kyori = 0
	end
	if kyori > 0 then
		table.insert(rireki, { at = now, kyori = kyori })
	end
	local byo = if def.Kyori > 0 then def.Byo * kyori / def.Kyori else 0
	return { rireki = rireki, saigoAt = now, saigoMoto = origin }, {
		kyori = kyori,
		byo = byo,
		kyoda = kyoda,
		choufuku = false,
		uchikiri = uchikiri,
	}
end

return GuardOshi
