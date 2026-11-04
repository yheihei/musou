--!strict
-- 名前を持つ上忍と首領のデータ。上忍は部隊を率いて部隊とともに動き、首領は本陣にとどまる。
-- 開始時の顔ぶれは、配置の構成（Haichi.luau の部隊の上忍）とステージの定義（Stages.luau の両軍の首領）から決める。
-- 画面に出す名前は、戦場の名前（Characters.senjoNameOf。「カルマ」「上忍1」「味方首領 ハヤテ」。#119）。
-- 能力値は Config.luau の Stats 節（上忍は Jonin、首領は Shuryo。キャラクターごとの倍率 NpcBairitsu を掛ける）に、補正を Stats.compute で足して求める。
-- 味方軍の上忍と首領は、体力・攻撃・防御に Stats 節の MikatagunScale を掛けて敵軍よりやや弱くする。
-- 自分の軍の支配エリアの中では、攻撃と防御が上がる（ShihaiArea.modifiersOf）。
-- 自軍の兵站切断の区域の中では、体力以外の4つが下がる（HeitanSetsudan.modifiersOf。#101 の PM判断 2026-11-04 20:49。1つの状態で足し外しする）。
-- 秘計の効果（鬼神化など）の補正は、秘計 ID ごとに setHikeiHosei で足し外しする。
-- 敵軍の上忍と首領の体力は、出撃したときのパーティーの人数で上げる（PartySize.modifiersOf）。
-- 攻撃で減る体力（与えたダメージ）は、威力を防御で軽減し、今の体力で切った値（damageOf）。
-- 体力が 0 になると倒れる。率いていた部隊は残し、士気だけを下げる（Butai.loseJonin）。
-- 部隊を離れて歩く上忍（秘計の挑発で誘い出された上忍など）は、approach で目的地へ進める。
-- 位置は水平の (x, z) で持つ。Roblox の API は使わない。

local Characters = require("./Characters")
local Config = require("./Config")
local Gun = require("./Gun")
local Haichi = require("./Haichi")
local HeitanSetsudan = require("./HeitanSetsudan")
local PartySize = require("./PartySize")
local ShihaiArea = require("./ShihaiArea")
local Stages = require("./Stages")
local Stats = require("./Stats")

export type Point = { x: number, z: number }

-- 開始時の上忍か首領の顔ぶれ
export type Entry = {
	-- キャラクター ID
	id: string,
	gun: Gun.Gun,
	-- 率いる部隊の ID。首領は nil
	butai: string?,
	shuryo: boolean,
	-- 開始時にいる拠点（首領は本陣）
	kyoten: string,
}

export type Jonin = {
	-- キャラクター ID
	id: string,
	-- 画面に出す名前。戦場の名前（Characters.senjoNameOf。「カルマ」「上忍1」「味方首領 ハヤテ」。#119）。
	-- 名札・ミニマップの詳細・秘計の知らせなど、上忍と首領の名前を出す表示は、この値をそのまま出す（表記を重ねて足さない）
	displayName: string,
	gun: Gun.Gun,
	-- 今の能力値。軍の補正と人数による調整に、支配エリアの中なら支配エリアの補正と、秘計の効果の補正を足したもの
	stats: Stats.Values,
	-- 支配エリアの補正を除いた補正（軍の補正と人数による調整）
	modifiers: { Stats.Modifier },
	-- 自分の軍の支配エリアの中か
	shihaiArea: boolean,
	-- 自軍の兵站切断の区域の中か（#101）
	heitanSetsudan: boolean,
	-- 秘計の効果の補正。秘計 ID から引く（鬼神化など）
	hikeiHosei: { [string]: { Stats.Modifier } },
	-- 今の体力。0 なら倒れている
	health: number,
	-- 率いる部隊の ID。首領と、部隊を失った上忍は nil
	butai: string?,
	shuryo: boolean,
	-- 開始時にいた拠点（首領がとどまる本陣）
	kyoten: string,
	position: Point,
}

local Jonin = {}

-- 配置の構成とステージの定義から、開始時の上忍と首領を並べる。上忍は構成の部隊の順、首領は味方軍・敵軍の順。
-- 本陣の無い軍の首領と、ステージに首領の決まっていない軍は入れない
function Jonin.entriesOf(haichi: Haichi.Haichi, stage: Stages.Stage): { Entry }
	local entries: { Entry } = {}
	for _, butai in haichi.butai do
		local jonin = butai.jonin
		if jonin then
			table.insert(
				entries,
				{ id = jonin, gun = butai.gun, butai = butai.id, shuryo = false, kyoten = butai.kyoten }
			)
		end
	end
	for _, gun in Gun.list do
		local shuryo = if gun == "Mikatagun" then stage.shuryo.mikatagun else stage.shuryo.tekigun
		local honjin = Haichi.honjinOf(haichi, gun)
		if shuryo and honjin then
			table.insert(entries, { id = shuryo, gun = gun, butai = nil, shuryo = true, kyoten = honjin })
		end
	end
	return entries
end

-- 軍ごとの能力値の補正。味方軍は体力・攻撃・防御に MikatagunScale を掛ける
function Jonin.modifiersOf(gun: Gun.Gun): { Stats.Modifier }
	if gun ~= "Mikatagun" then
		return {}
	end
	local scale = Config.Stats.MikatagunScale
	return {
		{ stat = "MaxHealth", multiply = scale },
		{ stat = "Attack", multiply = scale },
		{ stat = "Defense", multiply = scale },
	}
end

-- 能力値。characterId はキャラクター ID、modifiers は支配エリアの補正を除いた補正、shihaiArea は自分の軍の支配エリアの中か、
-- setsudan は自軍の兵站切断の区域の中か、hikeiHosei は秘計の効果の補正（秘計 ID の順に足す）
local function statsOf(
	characterId: string,
	shuryo: boolean,
	modifiers: { Stats.Modifier },
	shihaiArea: boolean,
	setsudan: boolean,
	hikeiHosei: { [string]: { Stats.Modifier } }
): Stats.Values
	local list = table.clone(modifiers)
	for _, modifier in ShihaiArea.modifiersOf(shihaiArea) do
		table.insert(list, modifier)
	end
	for _, modifier in HeitanSetsudan.modifiersOf(setsudan) do
		table.insert(list, modifier)
	end
	local ids = {}
	for id in hikeiHosei do
		table.insert(ids, id)
	end
	table.sort(ids)
	for _, id in ids do
		for _, modifier in hikeiHosei[id] do
			table.insert(list, modifier)
		end
	end
	return Stats.compute(Stats.npcBaseOf(shuryo, characterId), list)
end

-- 開始時の上忍か首領を作る。体力は最大の体力から始める。支配エリアの外にいるものとして作る。
-- partySize は出撃したときのパーティーの人数（省くと 1）。敵軍は人数で体力の最大を上げる。
-- 名前は顔ぶれの軍と首領かで決める（Characters.senjoNameOf。再起しても変えない）
function Jonin.new(entry: Entry, position: Point, partySize: number?): Jonin
	local modifiers = Jonin.modifiersOf(entry.gun)
	for _, modifier in PartySize.modifiersOf(entry.gun, partySize or 1) do
		table.insert(modifiers, modifier)
	end
	local stats = statsOf(entry.id, entry.shuryo, modifiers, false, false, {})
	return {
		id = entry.id,
		displayName = Characters.senjoNameOf(entry.id, entry.gun, entry.shuryo),
		gun = entry.gun,
		stats = stats,
		modifiers = modifiers,
		shihaiArea = false,
		heitanSetsudan = false,
		hikeiHosei = {},
		health = stats.MaxHealth,
		butai = entry.butai,
		shuryo = entry.shuryo,
		kyoten = entry.kyoten,
		position = { x = position.x, z = position.z },
	}
end

function Jonin.isDefeated(jonin: Jonin): boolean
	return jonin.health <= 0
end

-- 体力を value にする（0 から最大の体力までに収める）。これで倒れたら true（倒れていた上忍は false）
function Jonin.setHealth(jonin: Jonin, value: number): boolean
	local wasDefeated = Jonin.isDefeated(jonin)
	jonin.health = math.clamp(value, 0, jonin.stats.MaxHealth)
	return not wasDefeated and Jonin.isDefeated(jonin)
end

-- 威力 power（防御で軽減する前の値）の攻撃で、jonin の体力が実際に減る量（与えたダメージ）。防御で軽減し（Stats.damage）、
-- 今の体力で切る（止めの一撃の、体力を超えた分は数えない）。倒れているか、威力が 0 以下なら 0
function Jonin.damageOf(jonin: Jonin, power: number): number
	if Jonin.isDefeated(jonin) or power <= 0 then
		return 0
	end
	return math.min(Stats.damage(1, power, jonin.stats.Defense), jonin.health)
end

-- 自分の軍の支配エリアの中かを書き換え、能力値を求め直す。変わったら true。
-- 支配エリアの補正は体力の最大を変えないので、今の体力はそのまま
function Jonin.setShihaiArea(jonin: Jonin, inside: boolean): boolean
	if jonin.shihaiArea == inside then
		return false
	end
	jonin.shihaiArea = inside
	jonin.stats = statsOf(jonin.id, jonin.shuryo, jonin.modifiers, inside, jonin.heitanSetsudan, jonin.hikeiHosei)
	return true
end

-- 自軍の兵站切断の区域の中かを書き換え、能力値を求め直す（#101）。変わったら true。
-- 補正は基本値から求め直すので累積せず、体力の最大を変えないので今の体力はそのまま
function Jonin.setHeitanSetsudan(jonin: Jonin, setsudan: boolean): boolean
	if jonin.heitanSetsudan == setsudan then
		return false
	end
	jonin.heitanSetsudan = setsudan
	jonin.stats = statsOf(jonin.id, jonin.shuryo, jonin.modifiers, jonin.shihaiArea, setsudan, jonin.hikeiHosei)
	return true
end

-- 秘計 hikeiId の効果の補正を足すか（modifiers を渡す）、外す（nil を渡す）。能力値を求め直す。
-- 体力の最大を変える補正は渡さない（今の体力はそのまま）
function Jonin.setHikeiHosei(jonin: Jonin, hikeiId: string, modifiers: { Stats.Modifier }?)
	jonin.hikeiHosei[hikeiId] = if modifiers then table.clone(modifiers) else nil
	jonin.stats =
		statsOf(jonin.id, jonin.shuryo, jonin.modifiers, jonin.shihaiArea, jonin.heitanSetsudan, jonin.hikeiHosei)
end

-- position から target へまっすぐ distance だけ歩いた位置と、target から stopDistance 以内に着いたかを返す。
-- target から stopDistance の距離で止まり、もうその内にいれば動かない（個体が出ていない上忍をデータのまま歩かせる）
function Jonin.approach(position: Point, target: Point, distance: number, stopDistance: number): (Point, boolean)
	local dx, dz = target.x - position.x, target.z - position.z
	local gap = math.sqrt(dx * dx + dz * dz)
	local remaining = gap - stopDistance
	if remaining <= 0 then
		return { x = position.x, z = position.z }, true
	end
	local step = math.max(distance, 0)
	local arrived = step >= remaining
	if arrived then
		step = remaining
	end
	return { x = position.x + dx / gap * step, z = position.z + dz / gap * step }, arrived
end

return Jonin
