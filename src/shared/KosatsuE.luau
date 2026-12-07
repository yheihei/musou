--!strict
-- ロビーの高札の絵を、画面の文字の言語で替える決まり（#394）。Roblox の API は使わない。
--
-- - 高札はプレースの Workspace.Lobby にある（Git の外。ADR 0006）。Kosatsu（操作。#277）は板 Ita の SurfaceGui「E」に
--   ImageLabel の Hidari・Migi、Kosatsu2（チャージ攻撃と守り。#335）は E1〜E4。プレースに入っている絵は日本語の札
-- - 日本語の人には、プレースに入っている絵（moto）をそのまま出す。日本語の絵の ID はここに持たない（プレースの絵を
--   替えたら、そのまま日本語の人に出る）
-- - それ以外の言語の人には、下の表の絵（英語の札）を出す。表に行の無い札・絵はプレースの絵のまま
-- - 絵を作る道具は assets/kosatsu/kosatsu.py・kosatsu2.py の `--gengo en`。割り当てや文を変えたら作り直して upload_image で
--   上げ、下の表の ID を替える（src/shared/InputMap.luau の頭の決まり）
-- - 言語を決めるのは Moji・GengoKanri（#391）。ここでは言語を決めず、ステージや画面でも分けない

local KosatsuE = {}

-- 高札がある所（Workspace の子）と、板・絵の入れ物の名前
KosatsuE.LOBBY = "Lobby"
KosatsuE.ITA = "Ita"
KosatsuE.GUI = "E"

-- 言語ごとの絵。札の Model の名前 → ImageLabel の名前 → 言語 → 絵の ID。ja の行は持たない（プレースの絵）
-- 2026-12-07 に assets/kosatsu/out の kosatsu_hidari_en.png・kosatsu_migi_en.png・kosatsu2_1_en.png〜kosatsu2_4_en.png を上げた
KosatsuE.HYO = {
	Kosatsu = {
		Hidari = { en = "rbxassetid://101035631993607" },
		Migi = { en = "rbxassetid://112339891037029" },
	},
	Kosatsu2 = {
		E1 = { en = "rbxassetid://115878345250293" },
		E2 = { en = "rbxassetid://101972650972186" },
		E3 = { en = "rbxassetid://90096229840898" },
		E4 = { en = "rbxassetid://99909708703699" },
	},
} :: { [string]: { [string]: { [string]: string } } }

-- 札 fuda の絵 mai に、言語 gengo の人へ出す絵の ID。moto はプレースに入っている絵（日本語の札）。
-- 表にその言語の絵があればそれ、無ければ moto
function KosatsuE.sakiOf(gengo: string, fuda: string, mai: string, moto: string): string
	local gyo = KosatsuE.HYO[fuda]
	local e = if gyo then gyo[mai] else nil
	return (if e then e[gengo] else nil) or moto
end

return KosatsuE
