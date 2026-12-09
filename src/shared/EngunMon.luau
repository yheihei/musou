--!strict
-- 援軍の門（#247 の PM判断 2026-12-03 20:15。伊賀3 の二の丸西・二の丸東。本人の確定「閉じるまで敵が補充される」）。
-- 配置の拠点の欄 engunMon（Haichi.luau）に書く。門の拠点が開始時の軍のものの間、欄の段の番から後、欄の送り先の拠点の
-- 守備の部隊へ、Config.luau の EngunMon 節の間隔ごとに兵を足す（送り先も同じ軍のものの間だけ）。相手の軍が門の拠点を取ると
-- （門を閉じると）その門の補充が止まり、取り返されたら戻る。動かすのは EngunMonService。ステージ ID では分けない
-- （欄のあるステージだけ動く）。欄に将 jonin を書いた門は、その将が戦場にいて倒れていない間だけ補充する（#406。伊賀4 の
-- イチヤの伝令。倒すと止まる）。その将が持ち場を行き来する将（部隊の欄 ikiki。#452。Ikiki.luau）なら、門は Interval ごとでなく、
-- 将が門の拠点に着いた時に 1 回だけ TsukuHeisu 人を足す（着いた時も上の決まりはそのまま。将が倒れていれば足さない）。
-- Roblox に依存しない

local Config = require("./Config")
local Haichi = require("./Haichi")

export type Params = Config.EngunMonSection

-- 配置の欄から引いた門 1 つ。mon は門の拠点、gun は門を持つ軍（拠点の開始時の軍）、dan は補充が始まる段、saki は送り先の拠点、
-- jonin は補充を運ぶ将（#406。省くと将を見ない）
export type Mon = { mon: string, gun: string, dan: string, saki: string, jonin: string? }

-- 今の様子。hajimatta は欄の段の番か、その後か。monGun・sakiGun は今の持ち主（拠点が無ければ nil）。heisu は送り先の守備の
-- 部隊の今の兵数（部隊がいなければ nil）、moto はその部隊の配置の兵数（無ければ nil）。joninIru は欄の将が戦場にいて倒れて
-- いないか（#406。将の欄の無い門は見ない）
export type Yosu = {
	hajimatta: boolean,
	joninIru: boolean?,
	monGun: string?,
	sakiGun: string?,
	heisu: number?,
	moto: number?,
}

-- Mae は段の番の前、Inai は欄の将が戦場にいないか倒れている（#406）、Tojita は門の拠点が相手の軍のもの（閉じた）、SakiNashi は
-- 送り先が相手の軍のものか守備の部隊がいない、Ippai は送り先の守備が上限まで来ている、Dasu は補充する
export type Handan = "Mae" | "Inai" | "Tojita" | "SakiNashi" | "Ippai" | "Dasu"

local EngunMon = {}

-- 配置 haichi の援軍の門（拠点の並びの順）。欄の無い配置は空
function EngunMon.listOf(haichi: Haichi.Haichi?): { Mon }
	local list: { Mon } = {}
	for _, kyoten in if haichi then haichi.kyoten else {} do
		local ran = kyoten.engunMon
		if ran then
			table.insert(list, { mon = kyoten.id, gun = kyoten.gun, dan = ran.dan, saki = ran.saki, jonin = ran.jonin })
		end
	end
	return list
end

-- 段の並び danIds（番の順）で、今の番 ima が段 dan の番か、その後か。ima が nil（全部済んだ）なら後。dan が並びに無ければ false
function EngunMon.hajimattaKa(danIds: { string }, ima: string?, dan: string): boolean
	local hajimari = table.find(danIds, dan)
	if not hajimari then
		return false
	end
	if ima == nil then
		return true
	end
	local ban = table.find(danIds, ima)
	return ban ~= nil and ban >= hajimari
end

-- 送り先の守備の上限（配置の兵数 × Jogen。切り上げ）
function EngunMon.jogenOf(moto: number, params: Params?): number
	local p = params or Config.EngunMon
	return math.ceil(moto * p.Jogen)
end

function EngunMon.handanOf(mon: Mon, yosu: Yosu, params: Params?): Handan
	if not yosu.hajimatta then
		return "Mae"
	end
	if mon.jonin ~= nil and yosu.joninIru ~= true then
		return "Inai"
	end
	if yosu.monGun ~= mon.gun then
		return "Tojita"
	end
	if yosu.sakiGun ~= mon.gun or yosu.heisu == nil or yosu.moto == nil then
		return "SakiNashi"
	end
	if yosu.heisu >= EngunMon.jogenOf(yosu.moto, params) then
		return "Ippai"
	end
	return "Dasu"
end

-- 1 回に足す兵数（Heisu。将が着いた時の 1 回は tsuku で TsukuHeisu。上限までの残りより多くは足さない）。補充しない様子なら 0
function EngunMon.ryoOf(mon: Mon, yosu: Yosu, params: Params?, tsuku: boolean?): number
	local p = params or Config.EngunMon
	if EngunMon.handanOf(mon, yosu, p) ~= "Dasu" then
		return 0
	end
	local nokori = EngunMon.jogenOf(yosu.moto :: number, p) - (yosu.heisu :: number)
	local heisu = if tsuku then p.TsukuHeisu else p.Heisu
	return math.max(math.min(heisu, nokori), 0)
end

-- 門 mon が、Interval ごとでなく将が着いた時に足す門か（#452。補充を運ぶ将が、持ち場を行き来する将 ikikiJonin の中にいる）
function EngunMon.tsukuKa(mon: Mon, ikikiJonin: { [string]: boolean }): boolean
	return mon.jonin ~= nil and ikikiJonin[mon.jonin] == true
end

-- 将 jonin が拠点 kyoten に着いた時に 1 回足す門（#452。門の拠点が kyoten で、補充を運ぶ将が jonin の門。門の並びの順）
function EngunMon.tsukuMonOf(list: { Mon }, kyoten: string, jonin: string): { Mon }
	local result: { Mon } = {}
	for _, mon in list do
		if mon.mon == kyoten and mon.jonin == jonin then
			table.insert(result, mon)
		end
	end
	return result
end

-- 欄の誤りを日本語の文で返す。danIds は配置のステージの段の並び（段階の目標が無ければ nil）
function EngunMon.check(haichi: Haichi.Haichi, danIds: { string }?): { string }
	local problems = {}
	local gunOf: { [string]: string } = {}
	for _, kyoten in haichi.kyoten do
		gunOf[kyoten.id] = kyoten.gun
	end
	for _, mon in EngunMon.listOf(haichi) do
		if not danIds or not table.find(danIds, mon.dan) then
			table.insert(problems, `{haichi.stageId} の援軍の門 {mon.mon} の段 {mon.dan} が無い`)
		end
		if not gunOf[mon.saki] then
			table.insert(
				problems,
				`{haichi.stageId} の援軍の門 {mon.mon} の送り先 {mon.saki} が配置に無い`
			)
		elseif gunOf[mon.saki] ~= mon.gun then
			table.insert(
				problems,
				`{haichi.stageId} の援軍の門 {mon.mon} の送り先 {mon.saki} は開始時の軍が違う`
			)
		end
		-- 補充を運ぶ将（#406）は、配置の部隊の上忍で、門と同じ軍
		if mon.jonin ~= nil then
			local gun: string? = nil
			for _, butai in haichi.butai do
				if butai.jonin == mon.jonin then
					gun = butai.gun
				end
			end
			if gun == nil then
				table.insert(
					problems,
					`{haichi.stageId} の援軍の門 {mon.mon} の将 {mon.jonin} が配置の部隊の上忍に無い`
				)
			elseif gun ~= mon.gun then
				table.insert(
					problems,
					`{haichi.stageId} の援軍の門 {mon.mon} の将 {mon.jonin} は門と軍が違う`
				)
			end
		end
		if mon.saki == mon.mon then
			table.insert(problems, `{haichi.stageId} の援軍の門 {mon.mon} の送り先が自分である`)
		end
		local tsunagaru = false
		for _, tsunagari in haichi.tsunagari do
			if Haichi.pairKey(tsunagari.kyotenA, tsunagari.kyotenB) == Haichi.pairKey(mon.mon, mon.saki) then
				tsunagaru = true
			end
		end
		if not tsunagaru then
			table.insert(
				problems,
				`{haichi.stageId} の援軍の門 {mon.mon} と送り先 {mon.saki} がつながっていない`
			)
		end
	end
	return problems
end

return EngunMon
