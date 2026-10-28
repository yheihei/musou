--!strict
-- 単騎の戦いの1回の間隔（#181 の PM判断 2026-10-22 18:42・#102 の PM判断 2026-10-28 09:45 の4）。データの上で戦う単騎の上忍
-- （呼ぶ側の JoninService が Tanki.fightsInData で絞り、上忍の並びの順に渡す）のそれぞれが戦う相手を1つ選び、部隊の兵と上忍の
-- 体力の減りを攻撃1つにつき1回ずつ数える。部隊との戦いと相手の選び方は Tanki、上忍同士は Kosen、隙の間の将は Atozusari の計算の
-- まま。Roblox の API は使わない。
--
-- - 上忍ごとに、交戦の距離の内で一番近い相手の部隊か、相手の軍の単騎の上忍を1つ選ぶ（Tanki.aiteOf。間を岩か壁が隔てる相手は
--   選ばない）。ほかの上忍が選んだ相手には左右されない（上忍の並びの順で選ぶ相手が変わらない）。部隊と戦っている上忍も、相手の
--   単騎の上忍に選ばれる（部隊と戦っている間だけ将からの攻撃を受けない抜け道を作らない）。撤退か突破で行き先へ歩く上忍と、
--   その上忍が戦いから離れた相手は、どちらからも選ばない（Jonin の hanare。#102 の PM判断 2026-10-28 09:45 の2）
-- - 部隊を選んだ上忍は、その部隊と互いに削り合う（Tanki.step。隙の間なら Atozusari.tankiStep で削られるだけ）。損害の端数は、
--   前の間隔と同じ部隊と戦う間だけ持ち越す。同じ部隊を2人が選べば、上忍の並びの順に、前の上忍が減らした後の兵数で戦い、
--   兵が尽きた部隊は後の上忍の候補に入れない（その部隊を選んでいた後の上忍は選び直す）
-- - 部隊が上忍を削る力は、部隊の押す力を、この間隔に部隊が削る相手（部隊どうしの交戦の相手の部隊 kosenSu 個と、その部隊を
--   選んだ上忍、伏兵の追撃で追う将 oikake）の数で等しく分けた1つ分（Kosen.wariaiOf。#102 の PM判断 2026-10-28 11:45「同じ部隊の
--   同じ時間分の攻撃能力を複製しない」）。数えるために、先に全員の相手を間隔の始めの兵数で選んでから戦わせる（選び直した上忍は、
--   選び直した部隊の数に足す。その部隊がこの上忍を追う伏兵部隊なら、追う将としてもう数えているので足さない）。部隊どうしの交戦の側は、同じ数を Kosen.Side の tankiSu で受け取って残りを相手の部隊へ向ける。
--   部隊1つ対上忍1人は今までと同じ値。上忍が部隊に与える損害は分けない（上忍の攻撃は選んだ相手へだけ向く）
-- - 部隊が上忍を削る押す力は、部隊の兵のうち個体戦の担当（Butai の side の kirikomi。ほかの相手と個体どうしで斬り合う兵）を除いた
--   計算の担当から求める（Tanki.hidanRate。#102 の PM判断 2026-10-28 13:45）。同じ部隊を2人が選び、前の上忍が兵を減らしても、
--   個体戦の担当の数は変えない（損害は出ていない兵から先に受ける）
-- - 上忍を選んだ上忍は、その上忍へ片方向に1回だけ攻撃する（Kosen.joninSenjoStep。#89 の PM判断 2026-10-23「攻撃する側は1更新
--   1回、攻められる側の人数制限なし」と同じ）。攻められた上忍は自分が選んだ相手とだけ戦い、攻めてきた上忍へ反撃しない（相手の
--   記録も替えない）。互いに選び合えば、前の上忍同士の戦い（Kosen.joninStep）と同じ値。隙の間の上忍は攻撃しない（Atozusari.neraiOf）
-- - 上忍の体力は、間隔の始めの体力から、選んだ部隊に削られた分と、攻めてきた上忍の攻撃の和を引いて1回だけ減らす（0 で止める）

local Atozusari = require("./Atozusari")
local Gun = require("./Gun")
local Kosen = require("./Kosen")
local Rakuseki = require("./Rakuseki")
local Tanki = require("./Tanki")

-- 単騎で戦っている相手の記録（部隊 ID か、単騎の上忍のキャラクター ID）と、部隊に与える損害の端数（相手が替わったら 0 から）
export type Kiroku = { kind: "Butai" | "Jonin", id: string, fraction: number }

-- データの上で戦う単騎の上忍
export type Jonin = {
	-- キャラクター ID
	id: string,
	-- 間隔の始めの体力・攻撃・防御・士気（軍全体の士気）と軍
	side: Tanki.JoninSide,
	position: { x: number, z: number },
	-- 前の間隔の相手の記録（無ければ nil）
	mae: Kiroku?,
	-- 伏兵の奇襲のきっかけの隙の間か（相手を削らない。#113）
	tomaru: boolean?,
	-- 相手との間を隔てる落石の岩の並びと、道の障壁の壁を見通す関数（Tanki.aiteOf）
	iwa: { Rakuseki.Narabi }?,
	kabe: Tanki.Mitooshi?,
	-- 相手（部隊 ID か上忍のキャラクター ID）と戦いから離れているか（撤退か突破で行き先へ歩く単騎の上忍。#102 の PM判断
	-- 2026-10-28 09:45 の2。呼ぶ側が Hoshin.hanareteiru で作る。どちらの側が離れても true）。離れた相手は候補に入れない
	hanare: ((aiteId: string) -> boolean)?,
}

-- 相手に選べる部隊（呼ぶ側が、兵がいて潜んでいない部隊に絞る）。side の fraction は使わない（端数は上忍ごとの記録 mae）。
-- side の kirikomi は個体戦の担当の兵の数（ButaiService.kirikomiOf。部隊が上忍を削る力から除く）
export type Butai = {
	id: string,
	gun: Gun.Gun,
	position: { x: number, z: number },
	side: Kosen.Side,
	-- 部隊どうしの交戦で押す力を向けている相手の部隊の数（ButaiService.kosenAiteSuOf。Kosen.senjoPush が分ける相手）。無ければ 0
	kosenSu: number?,
	-- 伏兵の追撃でこの部隊が追い、この間隔にデータの上で攻める将のキャラクター ID（その将がこの部隊を選んでいなければ加勢の
	-- Tanki.kaseiDamage。呼ぶ側が削る）。押す力を分ける数に入れる。無ければ nil
	oikake: string?,
}

export type Result = {
	-- 上忍ごとの、この間隔に戦った相手の記録（相手のいない上忍は入らない）
	aite: { [string]: Kiroku },
	-- 上忍ごとの、交戦の距離の内にいたのに岩か壁に隔てられて選ばなかった相手（Tanki.aiteOf の2つ目の値。無ければ入らない）
	saegirare: { [string]: { Tanki.Saegirare } },
	-- 体力が変わった上忍の、計算後の体力
	health: { [string]: number },
	-- 兵が減った部隊の、減った兵数
	loss: { [string]: number },
	-- 上忍ごとの、この間隔に攻撃してきた単騎の上忍（並びの順。互いに選び合った相手も入る。隙の間で攻撃しなかった上忍は入らない）
	kogekisha: { [string]: { string } },
	-- 部隊と戦った上忍ごとの、部隊の押す力のうち自分へ向いた割合（Kosen.wariaiOf の2つ目。1 なら入らない）
	wariai: { [string]: number },
	-- 部隊と戦った上忍ごとの、部隊が上忍を削る力から除いた個体戦の担当の兵の数（Tanki.kirikomiOf。0 なら入らない）
	kirikomi: { [string]: number },
}

local TankiSenjo = {}

-- 部隊 butaiId がこの間隔に削る単騎の上忍の数。上忍ごとの相手の記録 aite でその部隊を選んだ上忍と、伏兵の追撃で追う将 oikake
-- （その部隊を選んでいなければ加勢で削るので1人に数え、選んでいれば重ねない）。部隊どうしの交戦の押す力を分ける Kosen.Side の
-- tankiSu と、上忍へ向ける割合（Kosen.wariaiOf）に使う（#102 の PM判断 2026-10-28 11:45）
function TankiSenjo.kazuOf(aite: { [string]: Kiroku }, butaiId: string, oikake: string?): number
	local count = 0
	local oikakeErabu = false
	for joninId, kiroku in aite do
		if kiroku.kind == "Butai" and kiroku.id == butaiId then
			count += 1
			oikakeErabu = oikakeErabu or joninId == oikake
		end
	end
	return if oikake ~= nil and not oikakeErabu then count + 1 else count
end

-- 単騎の上忍 list（上忍の並びの順）と相手に選べる部隊 butaiList が dt 秒戦った後を返す。distance は交戦の距離（Kosen 節の
-- StartDistance）。引数の表は書き換えない
function TankiSenjo.step(
	list: { Jonin },
	butaiList: { Butai },
	dt: number,
	distance: number,
	params: Tanki.Params?
): Result
	local result: Result =
		{ aite = {}, saegirare = {}, health = {}, loss = {}, kogekisha = {}, wariai = {}, kirikomi = {} }
	if dt <= 0 then
		return result
	end
	-- 前の上忍が減らした後の部隊の兵数
	local heisu: { [string]: number } = {}
	local butaiOf: { [string]: Butai } = {}
	for _, butai in butaiList do
		heisu[butai.id] = math.max(math.floor(butai.side.heisu), 0)
		butaiOf[butai.id] = butai
	end
	local sides: { [string]: Tanki.JoninSide } = {}
	local tomaruOf: { [string]: boolean } = {}
	for _, jonin in list do
		sides[jonin.id] = jonin.side
		tomaruOf[jonin.id] = jonin.tomaru == true
	end
	-- 上忍 jonin が今の兵数で戦う相手（Tanki.aiteOf。兵が尽きた部隊は候補に入れない）と、隔てられて選ばなかった相手
	local function erabu(jonin: Jonin): (Tanki.Aite?, { Tanki.Saegirare })
		local opponent = Gun.opponentOf(jonin.side.gun)
		local candidates: { Tanki.Aite } = {}
		local hanare = jonin.hanare
		for _, butai in butaiList do
			if butai.gun == opponent and heisu[butai.id] > 0 and not (hanare and hanare(butai.id)) then
				table.insert(candidates, { kind = "Butai", id = butai.id, position = butai.position })
			end
		end
		for _, other in list do
			if other.side.gun == opponent and not (hanare and hanare(other.id)) then
				table.insert(candidates, { kind = "Jonin", id = other.id, position = other.position })
			end
		end
		return Tanki.aiteOf(jonin.position, candidates, distance, jonin.iwa, jonin.kabe)
	end
	-- 先に全員の相手を間隔の始めの兵数で選び、部隊ごとに削る上忍の数を数える（押す力を分ける数。kazuOf）
	local sentaku: { [string]: Tanki.Aite } = {}
	local saegirareOf: { [string]: { Tanki.Saegirare } } = {}
	local erabi: { [string]: Kiroku } = {}
	for _, jonin in list do
		local aite, saegirare = erabu(jonin)
		saegirareOf[jonin.id] = saegirare
		if aite then
			sentaku[jonin.id] = aite
			erabi[jonin.id] = { kind = aite.kind, id = aite.id, fraction = 0 }
		end
	end
	local kazu: { [string]: number } = {}
	for _, butai in butaiList do
		kazu[butai.id] = TankiSenjo.kazuOf(erabi, butai.id, butai.oikake)
	end
	-- 部隊と戦った上忍の、部隊に削られた後の体力（Tanki.step）
	local stepHealth: { [string]: number } = {}
	local nerai: { Kosen.Pair } = {}
	for _, jonin in list do
		local aite = sentaku[jonin.id]
		if aite and aite.kind == "Butai" and heisu[aite.id] <= 0 then
			-- 前の上忍が兵を尽きさせた部隊を選んでいたら、今の兵数で選び直し、選び直した部隊の数に足す。選び直した部隊がこの上忍を
			-- 追う伏兵部隊なら、kazuOf が追う将として数えているので重ねない（#102・#113）
			aite, saegirareOf[jonin.id] = erabu(jonin)
			if aite and aite.kind == "Butai" and butaiOf[aite.id].oikake ~= jonin.id then
				kazu[aite.id] += 1
			end
		end
		if #saegirareOf[jonin.id] > 0 then
			result.saegirare[jonin.id] = saegirareOf[jonin.id]
		end
		if not aite then
			continue
		end
		local mae = jonin.mae
		local fraction = if mae and mae.kind == aite.kind and mae.id == aite.id then mae.fraction else 0
		if aite.kind == "Butai" then
			local butai = butaiOf[aite.id]
			local side = table.clone(butai.side)
			side.heisu = heisu[aite.id]
			side.fraction = fraction
			-- 部隊の押す力のうち、この上忍へ向ける割合（部隊どうしの交戦の相手と、削るほかの上忍で分ける）
			local _, wariai = Kosen.wariaiOf(butai.kosenSu or 0, kazu[aite.id])
			local step = Atozusari.tankiStep(jonin.side, side, dt, tomaruOf[jonin.id], params, wariai)
			result.aite[jonin.id] = { kind = "Butai", id = aite.id, fraction = step.fraction }
			heisu[aite.id] = step.heisu
			if step.loss > 0 then
				result.loss[aite.id] = (result.loss[aite.id] or 0) + step.loss
			end
			if wariai < 1 then
				result.wariai[jonin.id] = wariai
			end
			local kirikomi = Tanki.kirikomiOf(side)
			if kirikomi > 0 then
				result.kirikomi[jonin.id] = kirikomi
			end
			stepHealth[jonin.id] = step.health
		else
			result.aite[jonin.id] = { kind = "Jonin", id = aite.id, fraction = 0 }
			table.insert(nerai, { a = jonin.id, b = aite.id })
		end
	end
	-- 上忍同士は片方向の攻撃を1回ずつ、間隔の始めの攻撃・防御・士気で一度に数える
	local kogeki = Atozusari.neraiOf(nerai, function(id: string): boolean
		return tomaruOf[id]
	end)
	local senjoHealth = Kosen.joninSenjoStep(sides, kogeki, dt)
	for _, pair in kogeki do
		local kogekisha = result.kogekisha[pair.b] or {}
		table.insert(kogekisha, pair.a)
		result.kogekisha[pair.b] = kogekisha
	end
	for _, jonin in list do
		local health = stepHealth[jonin.id]
		local senjo = senjoHealth[jonin.id]
		if senjo then
			-- 部隊にも削られていれば、上忍の攻撃の分（始めの体力からの減り）を足して引く
			health = if health then math.max(health - (math.max(jonin.side.health, 0) - senjo), 0) else senjo
		end
		if health and health ~= jonin.side.health then
			result.health[jonin.id] = health
		end
	end
	return result
end

return TankiSenjo
