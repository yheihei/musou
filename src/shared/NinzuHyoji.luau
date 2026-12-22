--!strict
-- 募集の組の人数の見せ方（#191 の PM判断 2026-11-12）。設定人数がそろうまで出撃できない検査（Config.Boshu.SoroiYukou、
-- 窓口の SetNinzuSoroi。PartyState の soroi）が有効な間だけ使う。検査が無効な間は、どの関数も今までの表示のままを返す。
--
-- - 設定人数（リーダーが選ぶ組の上限）・現在の人数（在籍）・準備できた人数を、別の数として数える（kazuOf。欄の Attribute）
-- - 人数の欄には、設定できる最大の人数ぶんの枠を並べる（wakuOf）。在籍の人が入った枠、空いている枠、閉じた枠で、
--   設定人数を増やすと閉じた枠が空きになって人が入れることを、配置で見せる
-- - 在籍の人数が設定人数と同じ組は満員（maninOf。人数の欄の Attribute）。募集エリアの札の満員は検査の旗と別で、
--   Boshu.manin が決める（#191 の PM判断 2026-11-13）
-- - 設定人数に足りない間は、あと何人を待っているかを出す（fusokuOf・machiText。出撃の面の待ちの文は SentakuMaki.machiOf）
-- Roblox の API は使わない。画面は src/client/Selection の MakiObi（席）と MakiShutsugeki（待ちの文）、札の印の文（MANIN）は src/server/Services/BoshuService

local Moji = require("./Moji")

local NinzuHyoji = {}

-- 満員の組の札の印
NinzuHyoji.MANIN = "満員"
-- 同じ印の符号（サーバーが札の Attribute に書き、クライアントが今の言語で出す。MojiFuda）
NinzuHyoji.MANIN_FUGO = Moji.fugo("Boshu.Fuda.Manin")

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
	return Moji.get("Selection.Shutsugeki.SoroiMachi", { n = fusoku })
end

return NinzuHyoji
