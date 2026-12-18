--!strict
-- 能力値の計算。基本値に補正（秘計、支配エリア、特技など）を足して能力値を求め、
-- 技の倍率・攻撃・防御から与ダメージを求める。プレイヤーと上忍・首領で共通に使う。
-- 基本値と係数は Config.luau の Stats 節にある。Roblox の API は使わない。

local Config = require("./Config")
local Moji = require("./Moji")

export type Values = Config.StatValues
export type StatName = "MaxHealth" | "Attack" | "Defense" | "WalkSpeed" | "AttackSpeed"

-- 能力値の補正。基本値に add を足してから multiply を掛ける
export type Modifier = {
	stat: StatName,
	add: number?,
	multiply: number?,
}

local Stats = {}

Stats.names = { "MaxHealth", "Attack", "Defense", "WalkSpeed", "AttackSpeed" } :: { StatName }

-- 能力値の画面に出す名前。文は文字の表（MojiHyoHikeiTokugi の Stat.*）にあり、読むたびに今の言語で引く（Moji.hyoOf。#392）
Stats.displayNames = Moji.hyoOf({
	MaxHealth = "Stat.MaxHealth.Name",
	Attack = "Stat.Attack.Name",
	Defense = "Stat.Defense.Name",
	WalkSpeed = "Stat.WalkSpeed.Name",
	AttackSpeed = "Stat.AttackSpeed.Name",
}) :: { [StatName]: string }

-- 能力値の名前（Stats.names のどれか）か
function Stats.isName(value: unknown): boolean
	return type(value) == "string" and table.find(Stats.names, value :: StatName) ~= nil
end

-- キャラクターの基本の能力値。定義が無ければ nil
function Stats.baseOf(characterId: string): Values?
	return Config.Stats.Characters[characterId]
end

-- 強さの組 tsuyosa の、項目ごとの倍率（Stats 節の TsuyosaKumi。#232）。組が無い（nil）・表に無い組は nil（1 倍）
function Stats.tsuyosaOf(tsuyosa: string?): { [string]: number }?
	return if tsuyosa then Config.Stats.TsuyosaKumi[tsuyosa] else nil
end

export type HitoHayasa = { WalkSpeed: number, AttackSpeed: number, KataHayasa: number }

-- 人物 characterId の標準の速さ（Stats 節の HitoHayasa の段 HayasaDan。歩く速さ・攻撃の速さ・型の速さ）。同じ人物の別の出会いの
-- ID（HitoHayasaOnaji）は元の ID の値。無ければ nil。ステージや立場によらず同じ値
function Stats.hitoHayasaOf(characterId: string): HitoHayasa?
	local p = Config.Stats
	local hito = p.HitoHayasa[p.HitoHayasaOnaji[characterId] or characterId]
	local dan = if hito then p.HayasaDan[hito.Dan] else nil
	if not hito or not dan then
		return nil
	end
	return {
		WalkSpeed = dan.WalkSpeed,
		AttackSpeed = hito.AttackSpeed or dan.AttackSpeed,
		KataHayasa = hito.KataHayasa or dan.KataHayasa,
	}
end

-- 人物 characterId の標準の歩く速さ（HitoHayasa の WalkSpeed）。無ければ nil
function Stats.hitoWalkSpeedOf(characterId: string): number?
	local hito = Stats.hitoHayasaOf(characterId)
	return if hito then hito.WalkSpeed else nil
end

-- 上忍か首領（NPC）の基本の能力値。役目（首領か）の値に、キャラクター characterId の倍率（NpcBairitsu）を 5 項目すべてへ掛け、
-- その後に項目ごとの倍率（NpcKomoku。#202。書いた項目だけ）と、強さの組 tsuyosa の項目ごとの倍率（TsuyosaKumi。#232。
-- 人物でなく、率いる部隊と出方で決まる組。省くと 1 倍）を掛ける。組の中で人物ごとに上書きする倍率（TsuyosaKumiHito）があれば、
-- 書いた項目はその値を組の倍率に代えて使う。
-- 標準の速さ（HitoHayasa）を持つ人物は、歩く速さと攻撃の速さを倍率を掛けずにその値にする（役目・軍・組によらず同じ速さ）。
-- 補正はこの値に足す（Stats.compute）ので、能力値を求め直しても倍率は重ならない
function Stats.npcBaseOf(shuryo: boolean, characterId: string, tsuyosa: string?): Values
	local yakume = if shuryo then Config.Stats.Shuryo else Config.Stats.Jonin
	local bairitsu = Config.Stats.NpcBairitsu[characterId]
	local komoku = Config.Stats.NpcKomoku[characterId]
	local kumi = Stats.tsuyosaOf(tsuyosa)
	local kumiHito = if tsuyosa then Config.Stats.TsuyosaKumiHito[tsuyosa] else nil
	local uwagaki = if kumiHito then kumiHito[characterId] else nil
	local hito = Stats.hitoHayasaOf(characterId)
	if not bairitsu and not komoku and not kumi and not hito then
		return yakume
	end
	local source: { [string]: number } = yakume :: any
	local result: { [string]: number } = table.clone(source)
	for _, name in Stats.names do
		local komokuBai = if komoku then komoku[name] or 1 else 1
		local kumiUwagaki = if uwagaki then uwagaki[name] else nil
		local kumiBai = kumiUwagaki or (if kumi then kumi[name] or 1 else 1)
		result[name] = source[name] * (bairitsu or 1) * komokuBai * kumiBai
	end
	if hito then
		result.WalkSpeed = hito.WalkSpeed
		result.AttackSpeed = hito.AttackSpeed
	end
	return result :: any
end

-- 基本値に補正を足した能力値を返す。
-- 能力値ごとに (基本値 + add の合計) × multiply の積 を求め、0 未満にはしない
function Stats.compute(base: Values, modifiers: { Modifier }): Values
	local adds: { [string]: number } = {}
	local multiplies: { [string]: number } = {}
	for _, modifier in modifiers do
		adds[modifier.stat] = (adds[modifier.stat] or 0) + (modifier.add or 0)
		multiplies[modifier.stat] = (multiplies[modifier.stat] or 1) * (modifier.multiply or 1)
	end
	local source: { [string]: number } = base :: any
	local result: { [string]: number } = table.clone(source)
	for _, name in Stats.names do
		local value = (source[name] + (adds[name] or 0)) * (multiplies[name] or 1)
		result[name] = math.max(value, 0)
	end
	return result :: any
end

-- 与ダメージ。技の倍率 × 攻撃 を、防御が高いほど小さくする。
-- 防御が DefenseHalf のとき半分になり、下限は MinDamage
function Stats.damage(multiplier: number, attack: number, defense: number, params: Config.StatsSection?): number
	local p = params or Config.Stats
	local reduction = p.DefenseHalf / (p.DefenseHalf + math.max(defense, 0))
	return math.max(multiplier * attack * reduction, p.MinDamage)
end

return Stats
