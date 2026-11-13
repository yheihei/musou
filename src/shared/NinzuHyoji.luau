--!strict
-- 募集の組の人数の見せ方（#191 の PM判断 2026-11-12）。設定人数がそろうまで出撃できない検査（Config.Boshu.SoroiYukou、
-- 窓口の SetNinzuSoroi。PartyState の soroi）が有効な間だけ使う。検査が無効な間は、どの関数も今までの表示のままを返す。
--
-- - 設定人数（リーダーが選ぶ組の上限）・現在の人数（在籍）・準備できた人数を、別の数として出す（kazuOf）
-- - 人数の欄には、設定できる最大の人数ぶんの枠を並べる（wakuOf）。在籍の人が入った枠、空いている枠、閉じた枠で、
--   設定人数を増やすと閉じた枠が空きになって人が入れることを、配置で見せる
-- - 在籍の人数が設定人数と同じ組は満員（maninOf。人数の欄の Attribute）。募集エリアの札の満員は検査の旗と別で、
--   Boshu.manin が決める（#191 の PM判断 2026-11-13）
-- - 設定人数に足りない間は、ソロの初回死亡敗北の説明（Shohai.SOLO_SHIBO_SETSUMEI）を出さず、あと何人を待っているかを出す（annaiOf）。
--   設定人数 1 の組と、そろった後に 1 人で出撃する組（ほかの人が待機中）は、ソロの説明のまま
-- Roblox の API は使わない。画面は src/client/Selection の NinzuSection と ShutsugekiBar、札の印の文（MANIN）は src/server/Services/BoshuService

local NinzuHyoji = {}

-- 人数の欄の 3 つの数の名前
NinzuHyoji.SETTEI = "設定"
NinzuHyoji.GENZAI = "現在"
NinzuHyoji.JUNBI = "準備"
-- 空いている枠の文
NinzuHyoji.AKI = "空き"
-- 満員の組の札の印
NinzuHyoji.MANIN = "満員"

-- 組のメンバーのうち、数えるのに要る項目（RemoteSchema.MemberState の一部）
export type Member = {
	waiting: boolean,
	character: string?,
}

export type Kazu = {
	-- 設定人数
	settei: number,
	-- 現在の人数（在籍）
	genzai: number,
	-- 準備できた人数（キャラクターを選んだ人と、待機中の人）
	junbi: number,
}

-- 枠の様子。Junbi は準備できた人、Sentaku はまだ選んでいる人、Aki は空き（人が入れる）、Toji は閉じている（設定人数を増やすと空く）
export type Waku = "Junbi" | "Sentaku" | "Aki" | "Toji"

-- 準備できたか。出撃の検査（SelectionRules.checkShutsugeki の ready）と同じで、待機中の人は準備できた人に数える
function NinzuHyoji.junbiOf(member: Member): boolean
	return member.waiting or member.character ~= nil
end

function NinzuHyoji.kazuOf(jogen: number, members: { Member }): Kazu
	local junbi = 0
	for _, member in members do
		if NinzuHyoji.junbiOf(member) then
			junbi += 1
		end
	end
	return { settei = jogen, genzai = #members, junbi = junbi }
end

-- 数の文（「設定 2」）。namae は SETTEI・GENZAI・JUNBI
function NinzuHyoji.kazuText(namae: string, kazu: number): string
	return `{namae} {kazu}`
end

-- 枠の並び。saidai は設定できる最大の人数（Config.Party.MaxMembers）。メンバーは入った順に前の枠から入る
function NinzuHyoji.wakuOf(jogen: number, members: { Member }, saidai: number): { Waku }
	local waku: { Waku } = {}
	for index = 1, saidai do
		local member = members[index]
		if member then
			table.insert(waku, if NinzuHyoji.junbiOf(member) then "Junbi" else "Sentaku")
		elseif index <= jogen then
			table.insert(waku, "Aki")
		else
			table.insert(waku, "Toji")
		end
	end
	return waku
end

-- 人数の欄で、満員（これ以上は人が入れない）として見せるか。検査が無効な間はいつも false
function NinzuHyoji.maninOf(soroi: boolean, ninzu: number, jogen: number): boolean
	return soroi and ninzu >= jogen
end

-- 設定人数まで、あと何人か。そろっていれば 0
function NinzuHyoji.fusokuOf(ninzu: number, jogen: number): number
	return math.max(jogen - ninzu, 0)
end

-- 設定人数に足りない間の案内
function NinzuHyoji.machiText(fusoku: number): string
	return `あと{fusoku}人を待っています`
end

-- 出撃の帯の、メンバーの行の下の案内。solo は今までの決まりで出すソロの説明（Shohai.soloShiboSetsumeiOf。出さなければ nil）。
-- 返すのは、出すソロの説明と、そろうのを待つ案内（どちらも出さなければ nil。両方は出さない）。
-- 検査が無効か、主のパーティー（jogen が無い）なら、solo をそのまま返す
function NinzuHyoji.annaiOf(soroi: boolean, jogen: number?, ninzu: number, solo: string?): (string?, string?)
	if not soroi or not jogen then
		return solo, nil
	end
	local fusoku = NinzuHyoji.fusokuOf(ninzu, jogen)
	if fusoku > 0 then
		return nil, NinzuHyoji.machiText(fusoku)
	end
	return solo, nil
end

return NinzuHyoji
