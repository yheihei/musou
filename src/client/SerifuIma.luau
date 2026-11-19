--!strict
-- 戦闘中の台詞の枠（PlayerGui.BattleSerifu）に今出している 1 本と、順番を待っている台詞（#159 の PM判断 2026-11-19 09:45・
-- 11:45）。SerifuController が出すとき・順番待ちが変わったとき・消すときに書き、知らせの並び（HikeiNoticeController）が
-- 「会話の枠が退避を説明しているか」「その退避の台詞が順番を待っているか」（ReplicatedStorage.Shared.Dankai の
-- taihiSetsumeiOf・taihiMotsuOf）を決めるために読む。勝利の会話（Dialogue）は入れない。
-- 出している 1 本と順番待ちは同時に書き換える（順番待ちから取り出して枠に出すまでの間、どちらにも無い時を作らない）。

local SerifuIma = {}

export type Ima = {
	-- 台詞 ID
	id: string,
	-- 枠に出す話者の表示名
	name: string,
}

-- 順番を待っている台詞
export type Machi = {
	id: string,
	name: string,
	-- 届いた時刻（os.clock。待っている一時退避の台詞は TaihiSerifu.kigenGire の秒を過ぎると出ない）
	at: number,
}

local ima: Ima? = nil
local machi: { Machi } = {}
local event = Instance.new("BindableEvent")

-- 出している台詞が替わった・消えた・順番待ちが変わった
SerifuIma.kawatta = event.Event

-- 今出している台詞。出していなければ nil
function SerifuIma.get(): Ima?
	return ima
end

-- 順番を待っている台詞（先に出るものから）
function SerifuIma.machi(): { Machi }
	return machi
end

-- SerifuController だけが呼ぶ。台詞を出した（narabi は、その台詞を取り出した後の順番待ち）
function SerifuIma.dasu(id: string, name: string, narabi: { Machi })
	ima = { id = id, name = name }
	machi = narabi
	event:Fire()
end

-- SerifuController だけが呼ぶ。出している台詞はそのままで、順番待ちが変わった
function SerifuIma.narabu(narabi: { Machi })
	machi = narabi
	event:Fire()
end

-- SerifuController だけが呼ぶ。枠を消した（順番待ちも空）
function SerifuIma.kesu()
	if ima or #machi > 0 then
		ima = nil
		machi = {}
		event:Fire()
	end
end

return SerifuIma
