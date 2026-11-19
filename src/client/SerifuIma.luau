--!strict
-- 戦闘中の台詞の枠（PlayerGui.BattleSerifu）に今出している 1 本（#159 の PM判断 2026-11-19 09:45）。
-- SerifuController が出すときと消すときに書き、知らせの並び（HikeiNoticeController）が「会話の枠が退避を説明しているか」
-- （ReplicatedStorage.Shared.Dankai の taihiSetsumeiOf）を決めるために読む。勝利の会話（Dialogue）は入れない。

local SerifuIma = {}

export type Ima = {
	-- 台詞 ID
	id: string,
	-- 枠に出している話者の表示名
	name: string,
}

local ima: Ima? = nil
local event = Instance.new("BindableEvent")

-- 出している台詞が替わった・消えた
SerifuIma.kawatta = event.Event

-- 今出している台詞。出していなければ nil
function SerifuIma.get(): Ima?
	return ima
end

-- SerifuController だけが呼ぶ。台詞を出した
function SerifuIma.dasu(id: string, name: string)
	ima = { id = id, name = name }
	event:Fire()
end

-- SerifuController だけが呼ぶ。枠を消した
function SerifuIma.kesu()
	if ima then
		ima = nil
		event:Fire()
	end
end

return SerifuIma
