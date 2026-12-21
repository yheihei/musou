--!strict
-- 名前を持つ上忍と首領のデータ。上忍は部隊を率いて部隊とともに動き、首領は本陣にとどまる。
-- 開始時の顔ぶれは、配置の構成（Haichi.luau の部隊の上忍）とステージの定義（Stages.luau の両軍の首領）から決める。
-- 画面に出す名前は、戦場の名前（Characters.senjoNameOf。「カルマ」「上忍1」「味方首領 ハヤテ」。#119）。
-- 能力値は Config.luau の Stats 節（上忍は Jonin、首領は Shuryo。キャラクターごとの倍率 NpcBairitsu を掛ける）に、補正を Stats.compute で足して求める。
-- 味方軍の上忍と首領は、体力・攻撃・防御に Stats 節の MikatagunScale を掛けて敵軍よりやや弱くする。
-- 強さの組（#232。配置の部隊の tsuyosa か、出し直す側が渡す組。首領はステージの shuryoTsuyosa。#228。どれも無い敵軍の
-- 名前のある将は既定の組 Stats 節の TsuyosaKihon。#483）のある上忍と首領は、組の倍率（Stats 節の TsuyosaKumi）を基本の値に掛ける
-- （setTsuyosa。組は置き換えるので、出し直しても重ならない）。
-- 自分の軍の支配エリアの中では、攻撃と防御が上がる（ShihaiArea.modifiersOf）。
-- 自軍の兵站切断の区域の中では、体力以外の4つが下がる（HeitanSetsudan.modifiersOf。#101 の PM判断 2026-11-04 20:49。1つの状態で足し外しする）。
-- 秘計の効果（鬼神化など）と将の弱体（#372）の補正は、キーごとに setHosei で足し外しする（秘計は setHikeiHosei でも同じ）。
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
	-- 率いる部隊の強さの組（Haichi.luau の部隊の tsuyosa。#232）。首領はステージの組（Stages.luau の shuryoTsuyosa。#228）。
	-- 無ければ既定の組（kihonTsuyosaOf。敵軍の名前のある将だけ。#483）、それも無ければ nil
	tsuyosa: string?,
}

export type Jonin = {
	-- キャラクター ID
	id: string,
	-- 画面に出す名前。戦場の名前（Characters.senjoNameOf。「カルマ」「上忍1」「味方首領 ハヤテ」。#119）。
	-- 名札・ミニマップの詳細・秘計の知らせなど、上忍と首領の名前を出す表示は、この値をそのまま出す（表記を重ねて足さない）
	displayName: string,
	-- 同じ名前の符号（Characters.senjoFugoOf。#392）。クライアントへ送る名前（Attribute・Remote・名札）はこの値で、受けた画面が
	-- 今の言語の名前にする（Moji.toku）。displayName は日本語の名前のままで、サーバーのログと窓口の返り値が読む
	displayFugo: string,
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
	-- 今の強さの組（#232。Stats 節の TsuyosaKumi の組の名前。無ければ nil で 1 倍）と、配置の部隊の組（出撃のたびに戻す先）。
	-- 今の組は、出撃（戦場に着く・再起・出し直し）のたびに setTsuyosa で決め直す
	tsuyosa: string?,
	tsuyosaHaichi: string?,
}

local Jonin = {}

-- 部隊にもステージにも強さの組が書かれていない、軍 gun の人物 id の組（#483）。敵軍の名前のある将と首領（キャラクターの
-- 定義表の yaku でない人物）は既定の組（Stats 節の TsuyosaKihon）、味方軍と名前の無い役は nil（1 倍）
function Jonin.kihonTsuyosaOf(id: string, gun: Gun.Gun): string?
	if gun ~= "Tekigun" or Characters.yakuKa(id) then
		return nil
	end
	return Config.Stats.TsuyosaKihon
end

-- 配置の構成とステージの定義から、開始時の上忍と首領を並べる。上忍は構成の部隊の順、首領は味方軍・敵軍の順。
-- 本陣の無い軍の首領と、ステージに首領の決まっていない軍は入れない。強さの組は、上忍は部隊から、首領はステージから引き、
-- どちらにも無ければ既定の組（kihonTsuyosaOf）
function Jonin.entriesOf(haichi: Haichi.Haichi, stage: Stages.Stage): { Entry }
	local entries: { Entry } = {}
	for _, butai in haichi.butai do
		local jonin = butai.jonin
		if jonin then
			table.insert(entries, {
				id = jonin,
				gun = butai.gun,
				butai = butai.id,
				shuryo = false,
				kyoten = butai.kyoten,
				tsuyosa = butai.tsuyosa or Jonin.kihonTsuyosaOf(jonin, butai.gun),
			})
		end
	end
	for _, gun in Gun.list do
		local shuryo = if gun == "Mikatagun" then stage.shuryo.mikatagun else stage.shuryo.tekigun
		local kumi = stage.shuryoTsuyosa
		local kaita = if not kumi then nil elseif gun == "Mikatagun" then kumi.mikatagun else kumi.tekigun
		-- 首領は本陣（ステージの shuryoIbasho を書いた軍はその拠点。#586）から出す
		local honjin = Haichi.shuryoKyotenOf(haichi, stage, gun)
		if shuryo and honjin then
			local tsuyosa = kaita or Jonin.kihonTsuyosaOf(shuryo, gun)
			table.insert(
				entries,
				{ id = shuryo, gun = gun, butai = nil, shuryo = true, kyoten = honjin, tsuyosa = tsuyosa }
			)
		end
	end
	return entries
end

-- 上忍か首領 jonin が首領の格か（体の反応の入れ物 Combat/ShoUke の newBody の shuryo と、のけぞりの窓 ShoUke.hirumiOf に渡す。
-- #243 の PM判断 2026-12-03 17:10 の do 2）。役目が首領（shuryo）か、人物が首領の格（キャラクターの定義表の shuryoKaku。
-- 付いてくる人物の Tsuiju.shuryoKakuKa と同じ欄）。部隊を率いる将でも、首領の格の人物（伊賀3 のアトザ）は首領の窓になる。
-- 役目の shuryo（本陣にとどまる・型の表・能力値・名前の表記・ガードの階級）は変えない
function Jonin.shuryoKakuKa(jonin: { id: string, shuryo: boolean }): boolean
	return jonin.shuryo or Characters.shuryoKakuKa(jonin.id)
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
-- setsudan は自軍の兵站切断の区域の中か、hikeiHosei は秘計の効果の補正（秘計 ID の順に足す）、tsuyosa は強さの組（#232）
local function statsOf(
	characterId: string,
	shuryo: boolean,
	modifiers: { Stats.Modifier },
	shihaiArea: boolean,
	setsudan: boolean,
	hikeiHosei: { [string]: { Stats.Modifier } },
	tsuyosa: string?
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
	return Stats.compute(Stats.npcBaseOf(shuryo, characterId, tsuyosa), list)
end

-- 上忍か首領 jonin の今の様子（支配エリア・兵站切断・秘計の補正・強さの組）から、能力値を求め直す
local function motomeNaosu(jonin: Jonin)
	jonin.stats = statsOf(
		jonin.id,
		jonin.shuryo,
		jonin.modifiers,
		jonin.shihaiArea,
		jonin.heitanSetsudan,
		jonin.hikeiHosei,
		jonin.tsuyosa
	)
end

-- 支配エリア・兵站切断・秘計の補正を除いた能力値（基本の値に、強さの組と、軍の補正と人数による調整だけを掛けた値。
-- 兵站切断の画面と窓口が、切断の前の値として出す）
function Jonin.kihonOf(jonin: Jonin): Stats.Values
	return Stats.compute(Stats.npcBaseOf(jonin.shuryo, jonin.id, jonin.tsuyosa), jonin.modifiers)
end

-- 開始時の上忍か首領を作る。体力は最大の体力から始める。支配エリアの外にいるものとして作る。
-- partySize は出撃したときのパーティーの人数（省くと 1）。敵軍は人数で体力の最大を上げる。
-- 名前は顔ぶれの軍と首領かで決める（Characters.senjoNameOf。再起しても変えない）
function Jonin.new(entry: Entry, position: Point, partySize: number?): Jonin
	local modifiers = Jonin.modifiersOf(entry.gun)
	for _, modifier in PartySize.modifiersOf(entry.gun, partySize or 1) do
		table.insert(modifiers, modifier)
	end
	local stats = statsOf(entry.id, entry.shuryo, modifiers, false, false, {}, entry.tsuyosa)
	return {
		id = entry.id,
		displayName = Characters.senjoNameOf(entry.id, entry.gun, entry.shuryo),
		displayFugo = Characters.senjoFugoOf(entry.id, entry.gun, entry.shuryo),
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
		tsuyosa = entry.tsuyosa,
		tsuyosaHaichi = entry.tsuyosa,
	}
end

-- 強さの組を、この出撃の組 tsuyosa（省くと配置の部隊の組）に置き換え、能力値を求め直す（#232）。出撃（戦場に着く・再起・
-- 出し直し）のたびに呼ぶ。組は置き換えるので、同じ組で何度出し直しても倍率は重ならず、追手として出し直した上忍が次に
-- 追手でない形で出れば、配置の組（無ければ 1 倍）に戻る。体力の最大が変わるので、今の体力は新しい最大までに収める
-- （増えた分は足さない。呼ぶ側が、求め直した最大から体力を決める）
function Jonin.setTsuyosa(jonin: Jonin, tsuyosa: string?)
	jonin.tsuyosa = tsuyosa or jonin.tsuyosaHaichi
	motomeNaosu(jonin)
	jonin.health = math.min(jonin.health, jonin.stats.MaxHealth)
end

-- 将の軍を引く順（台詞の話者の名前の色。#182 の PM判断 2026-11-28、#216 の PM判断 2026-12-01）。戦場の上忍・首領の軍 jonin →
-- 上忍と首領でない将（付いてくる人物。JoninService.setHitoGun で登録した軍）hito → プレイヤーが使っているキャラクターの軍
-- player → 分からなければ nil（戦場にいない NPC）。同じ ID の上忍か首領がいる出撃では、人物の登録より上忍・首領の軍が先
function Jonin.gunJunOf(jonin: Gun.Gun?, hito: Gun.Gun?, player: Gun.Gun?): Gun.Gun?
	return jonin or hito or player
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
	motomeNaosu(jonin)
	return true
end

-- 自軍の兵站切断の区域の中かを書き換え、能力値を求め直す（#101）。変わったら true。
-- 補正は基本値から求め直すので累積せず、体力の最大を変えないので今の体力はそのまま
function Jonin.setHeitanSetsudan(jonin: Jonin, setsudan: boolean): boolean
	if jonin.heitanSetsudan == setsudan then
		return false
	end
	jonin.heitanSetsudan = setsudan
	motomeNaosu(jonin)
	return true
end

-- キー key の補正を足すか（modifiers を渡す）、外す（nil を渡す）。能力値を求め直す。秘計の効果（鬼神化など。キーは秘計 ID）と
-- 将の弱体（#372。キーは Jakutai.keyOf）が同じ表に足す。同じキーは置き換えるので重ならず、ほかのキー・兵站切断とは掛け算で
-- 重なる（Stats.compute）。体力の最大を変える補正は渡さない（今の体力はそのまま）
function Jonin.setHosei(jonin: Jonin, key: string, modifiers: { Stats.Modifier }?)
	jonin.hikeiHosei[key] = if modifiers then table.clone(modifiers) else nil
	motomeNaosu(jonin)
end

-- 秘計 hikeiId の効果の補正を足すか外す（setHosei のキーを秘計 ID にした呼び方）
function Jonin.setHikeiHosei(jonin: Jonin, hikeiId: string, modifiers: { Stats.Modifier }?)
	Jonin.setHosei(jonin, hikeiId, modifiers)
end

-- キー key の補正が今の能力値に掛けている倍率（能力値ごとに、今の値 ÷ その補正だけを除いた値。基本の値が 0 の能力値と、補正の
-- 無い時は 1）。確認用の窓口が読む（#372。支配エリア・兵站切断・ほかの補正の分は入らない）
function Jonin.hoseiBaiOf(jonin: Jonin, key: string): { [string]: number }
	local nozoku = table.clone(jonin.hikeiHosei)
	nozoku[key] = nil
	local nashi =
		statsOf(jonin.id, jonin.shuryo, jonin.modifiers, jonin.shihaiArea, jonin.heitanSetsudan, nozoku, jonin.tsuyosa)
	local ima: { [string]: number } = jonin.stats :: any
	local moto: { [string]: number } = nashi :: any
	local bai: { [string]: number } = {}
	for _, name in Stats.names do
		bai[name] = if moto[name] > 0 then ima[name] / moto[name] else 1
	end
	return bai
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
