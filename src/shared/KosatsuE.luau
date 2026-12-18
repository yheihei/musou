--!strict
-- ロビーの高札の絵を、画面の文字の言語で替える決まり（#394）。Roblox の API は使わない。
--
-- - 高札はプレースの Workspace.Lobby にある（Git の外。ADR 0006）。置く道具（tools/place/lobby_kosatsu_oku.luau）が置いた高札の
--   Model には Attribute の SHIRUSHI（置いた版）があり、板 Ita の SurfaceGui「E」に絵の ImageLabel が並ぶ。高札が何枚でも、
--   1 枚に絵が何枚でも、同じ読み方（#422。KosatsuController は SHIRUSHI のある Model を全部読む）
-- - 絵は ImageLabel の名前で見分ける（高札をまたいで 1 つの名前）。コントローラーの図解は Pad1・Pad2、キーボード・マウスは Kb
--   （2026-12-18 に操作の高札 #277 の Hidari・Migi から分けた）、チャージ攻撃と守り（#335）は E1〜E4。どの絵をどの高札に載せるかは置く道具の表（FUDA_HYO）が決め、ここには持たない。プレースに入っている絵は日本語の札
-- - 日本語の人には、プレースに入っている絵（moto）をそのまま出す。日本語の絵の ID はここに持たない（プレースの絵を
--   替えたら、そのまま日本語の人に出る）
-- - それ以外の言語の人には、下の表の絵（英語の札）を出す。表に行の無い絵はプレースの絵のまま
-- - 絵を作る道具は assets/kosatsu/kosatsu_pad.py・kosatsu_kb.py・kosatsu2.py の `--gengo en`。割り当てや文を変えたら作り直して upload_image で
--   上げ、下の表の ID を替える（src/shared/InputMap.luau の頭の決まり）
-- - 言語を決めるのは Moji・GengoKanri（#391）。ここでは言語を決めず、ステージや画面でも分けない

local KosatsuE = {}

-- 高札がある所（Workspace の子）と、板・絵の入れ物の名前
KosatsuE.LOBBY = "Lobby"
KosatsuE.ITA = "Ita"
KosatsuE.GUI = "E"

-- 高札の Model の目印（置く道具が書く Attribute。値は置いた版の文字。tools/place/lobby_kosatsu_oku.luau の HAN と同じ名前）
KosatsuE.SHIRUSHI = "OkuHan"

-- 言語ごとの絵。絵の名前（ImageLabel の名前）→ 言語 → 絵の ID。ja の行は持たない（プレースの絵）
-- 2026-12-18 に assets/kosatsu/out の kosatsu_pad_hidari_en.png・kosatsu_pad_migi_en.png・kosatsu_kb_en.png と、ボタンの名前を
-- 操作の名前の札（攻撃・チャージ）にした kosatsu2_1_en.png〜kosatsu2_4_en.png を上げた
KosatsuE.HYO = {
	Pad1 = { en = "rbxassetid://108108377070393" },
	Pad2 = { en = "rbxassetid://131392005892412" },
	Kb = { en = "rbxassetid://134114889093180" },
	E1 = { en = "rbxassetid://100155968478236" },
	E2 = { en = "rbxassetid://123404001672518" },
	E3 = { en = "rbxassetid://71083079358131" },
	E4 = { en = "rbxassetid://89435832581199" },
} :: { [string]: { [string]: string } }

-- 絵 mai（ImageLabel の名前）に、言語 gengo の人へ出す絵の ID。moto はプレースに入っている絵（日本語の札）。
-- 表にその言語の絵があればそれ、無ければ moto
function KosatsuE.sakiOf(gengo: string, mai: string, moto: string): string
	local e = KosatsuE.HYO[mai]
	return (if e then e[gengo] else nil) or moto
end

return KosatsuE
