--!strict
-- ゲームパッドで選んでいる部品（GuiService.SelectedObject）を、そのままにするか・選び直すか・外すかを決める（#640）。
-- 見張って実際に選ぶのはクライアントの SentakuMamori。ここは計算だけを持つ

local SentakuFukki = {}

-- 決定（A）を押したままの間、選び直しを待つ秒数の上限（押しっぱなしの A が、選び直したボタンを押さないように）
SentakuFukki.HANASU_MACHI = 3
-- 開いたばかりの画面で最初のボタンを選ぶまでに、A を押さずにいてほしい秒数（前の画面で連打した A が、次の画面のボタンを押さない
-- ように。#148）と、連打し続けている人を待つ秒数の上限（押したままの人は HANASU_MACHI）
SentakuFukki.RENDA_AKI = 0.4
SentakuFukki.RENDA_MACHI = 1.5
-- 選び直してから、もう一度選び直すまであける秒数（Roblox が受け付けない部品を、毎コマ選ぼうとしない）
SentakuFukki.AIDA = 0.3

export type Yousu = {
	-- ボタンを選んでよい画面が開いているか
	gamen: boolean,
	-- 今の選択。"Nashi" は何も選んでいない、"Yoi" は一番上の画面の見えて選べる部品、"Dame" はそれ以外
	-- （閉じた画面・下の画面・隠れた部品・選べない部品）
	sentaku: "Nashi" | "Yoi" | "Dame",
	-- 選んでいる部品が画面に見えているか
	mieru: boolean,
	-- ゲームパッドで操作しているか
	pad: boolean,
	-- 決定（A）を押したままか
	osaeru: boolean,
	-- 画面が出てから、まだ一度も選べていないか
	hajime: boolean,
	-- 決定（A）を最後に押していた時からの秒
	hanashite: number,
	-- 選択を失ってからの秒と、前に選び直してからの秒
	matta: number,
	mae: number,
}

function SentakuFukki.kimeru(y: Yousu): "Sonomama" | "Erabu" | "Hazusu"
	if not y.gamen then
		-- 閉じた画面の部品を選んだままだと、戦闘の A と移動をその部品に取られる
		return if y.sentaku ~= "Nashi" and not y.mieru then "Hazusu" else "Sonomama"
	end
	if not y.pad or y.sentaku == "Yoi" then
		return "Sonomama"
	end
	if y.osaeru and y.matta < SentakuFukki.HANASU_MACHI then
		return "Sonomama"
	end
	if y.hajime and y.hanashite < SentakuFukki.RENDA_AKI and y.matta < SentakuFukki.RENDA_MACHI then
		return "Sonomama"
	end
	return if y.mae < SentakuFukki.AIDA then "Sonomama" else "Erabu"
end

return SentakuFukki
