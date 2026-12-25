--!strict
-- 募集の組の人数の見せ方（#191 の PM判断 2026-11-12）。設定人数がそろうまで出撃できない検査（Config.Boshu.SoroiYukou、
-- 窓口の SetNinzuSoroi。PartyState の soroi）が有効な間だけ使う。検査が無効な間は、どの関数も今までの表示のままを返す。
--
-- - 設定人数（リーダーが選ぶ組の上限）・現在の人数（在籍）・準備できた人数を、別の数として数える（kazuOf。欄の Attribute）
-- - 出撃前の画面の下の帯には、設定人数ぶんの枠を並べる（wakuOf）。在籍の人が入った枠と、空いている枠で、あと何人入れるかを
--   配置で見せる。1 人の時は枠を出さない（#607）
-- - 在籍の人数が設定人数と同じ組は満員（maninOf。人数の欄の Attribute）。募集エリアの札の満員は検査の旗と別で、
--   Boshu.manin が決める（#191 の PM判断 2026-11-13）
-- - 設定人数に足りない間は、あと何人を待っているかを出す（fusokuOf・machiText。出撃の帯の待ちの文は SentakuMaki.machiOf）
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

-- 枠の様子。Junbi は準備できた人、Sentaku はまだ選んでいる人、Aki は空き（人が入れる）
export type Waku = "Junbi" | "Sentaku" | "Aki"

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

-- 枠の並び。jogen は設定人数（決めていない組は nil で、いる人の枠だけ）。メンバーは入った順に前の枠から入る。
-- 1 人の時は、人数を見せる相手がいないので空
function NinzuHyoji.wakuOf(jogen: number?, members: { Member }): { Waku }
	local kazu = math.max(jogen or 0, #members)
	local waku: { Waku } = {}
	if kazu <= 1 then
		return waku
	end
	for index = 1, kazu do
		local member = members[index]
		table.insert(waku, if not member then "Aki" elseif NinzuHyoji.junbiOf(member) then "Junbi" else "Sentaku")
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
