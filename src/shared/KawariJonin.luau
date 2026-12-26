--!strict
-- 操作キャラクターに選ばれた人物の代わりに、味方の隊を率いる名前の無い上忍（#595。わいへい 2026-12-22「おとうかは1で」）。
-- Roblox の API は使わない。
--
-- - 味方軍の将と同じ人物（Characters.honninOf が同じ）を操作キャラクターに選んで出撃すると、その将は戦場に出さず、その隊は
--   名前の無い上忍（役で呼ぶ。下の ids）が率いる。部隊の ID・配置・方針・兵数は変えない。何人が選んでも、選ばれた人物の
--   将をみな出さない
-- - 台詞とイベントシーンは変えない（話し手と役者は、その人物の将の ID のまま）
-- - 代わりにできるのは、味方軍の部隊を率いる将で、同じクランの名前の無い上忍を用意してある人物だけ。ほかの NPC（敵軍の将・
--   部隊を持たない人物・首領）と同じ人物は、今までどおり選べない（SelectionRules.checkCharacter が kawareruKa で見る）
-- - 出撃した時に表（将の ID → 代わりの上忍の ID）を 1 回だけ作り（StageService の StartInfo の kawari）、将・部隊・軍団の帳簿・
--   方針は、どれも KaseiJonin.haichiOf にこの表を渡した同じ顔ぶれを読む。配置の表（Haichi.luau の定義）は書き換えない
-- - ステージ ID・人物 ID では分けない

local Characters = require("./Characters")
local Haichi = require("./Haichi")

-- 将のキャラクター ID → 代わりに率いる上忍のキャラクター ID
export type Hyo = { [string]: string }

local KawariJonin = {}

-- クランごとの、代わりに率いる名前の無い上忍（使う順）。人数は、そのクランの操作キャラクターのうち味方の将でもある人の数まで
KawariJonin.ids = {
	Koga = { "KawariKoga1", "KawariKoga2" },
} :: { [Characters.ClanId]: { string } }

local function idsOf(joninId: string): { string }
	local character = Characters.get(joninId)
	return if character then KawariJonin.ids[character.clan] or {} else {}
end

-- 配置 haichi の将 joninId を、名前の無い上忍に代えられるか（味方軍の部隊を率いていて、代わりの上忍がいるか）
function KawariJonin.kawareruKa(haichi: Haichi.Haichi?, joninId: string): boolean
	for _, butai in if haichi then haichi.butai else {} do
		if butai.jonin == joninId then
			return butai.gun == "Mikatagun" and #idsOf(joninId) > 0
		end
	end
	return false
end

-- 操作キャラクター sosa（出撃するメンバーが使うキャラクターの ID）で出撃した時の、代える将の表。代える将がいなければ空。
-- 部隊の並びの順に、将と同じクランの上忍を前から 1 人ずつ使う（足りなければ、その将は代えない）
function KawariJonin.hyoOf(haichi: Haichi.Haichi?, sosa: { string }): Hyo
	local erabareta: { [string]: boolean } = {}
	for _, id in sosa do
		erabareta[Characters.honninOf(id)] = true
	end
	local tsukatta: { [string]: boolean } = {}
	local result: Hyo = {}
	for _, butai in if haichi then haichi.butai else {} do
		local jonin = butai.jonin
		if butai.gun ~= "Mikatagun" or not jonin or not erabareta[Characters.honninOf(jonin)] then
			continue
		end
		for _, id in idsOf(jonin) do
			if not tsukatta[id] then
				tsukatta[id] = true
				result[jonin] = id
				break
			end
		end
	end
	return result
end

-- 将のキャラクター ID の並びを、表 hyo のとおりに代わりの上忍へ読み替えた新しい並び（代えていない将はそのまま）。段の表の欄は
-- 本人の ID で書き、動かす側がこれを通す（#656）
function KawariJonin.yomikae(ids: { string }, hyo: Hyo?): { string }
	local result: { string } = {}
	for _, id in ids do
		table.insert(result, if hyo then hyo[id] or id else id)
	end
	return result
end

-- 配置 haichi の部隊を率いる将を、表 hyo のとおりに代えた配置。代える部隊が無ければ、渡した配置をそのまま返す。代える時は部隊の
-- 並びと代える部隊だけを写し、渡した配置は書き換えない
function KawariJonin.haichiOf(haichi: Haichi.Haichi, hyo: Hyo?): Haichi.Haichi
	if not hyo or next(hyo) == nil then
		return haichi
	end
	local butaiList: { Haichi.Butai } = {}
	for _, butai in haichi.butai do
		local kawari = if butai.jonin then hyo[butai.jonin] else nil
		if kawari then
			local utsushi = table.clone(butai)
			utsushi.jonin = kawari
			table.insert(butaiList, utsushi)
		else
			table.insert(butaiList, butai)
		end
	end
	local result = table.clone(haichi)
	result.butai = butaiList
	return result
end

return KawariJonin
