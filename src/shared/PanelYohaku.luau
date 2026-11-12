--!strict
-- パネルの上下の余白を、見た目でそろえる計算（#127）。
-- UIPadding の上下を同じ値にしても、先頭や末尾の部品の中に空きがあると見た目はそろわない
-- （文字は行の枠より内側に描かれる。勝利のリザルトでは、見出しの字が枠の上端から 36px、ボタンが下端から 20px だった）。
-- 先頭の部品の「枠の上端から見える上端まで」と、末尾の部品の「見える下端から枠の下端まで」を引いて余白を決める

local PanelYohaku = {}

-- 文字の大きさに対する、文字の枠の上端から字の見える上端まで・字の見える下端から枠の下端までの割合。
-- 2026-11-12 に Studio で測った値（太字の見出し「勝利」64px で上 12.6px・下 9.4px、字の高さ 42px）
PanelYohaku.JI_UE = 0.2
PanelYohaku.JI_SHITA = 0.15

-- 高さ frameHeight の行の中央に置いた大きさ textSize の文字の、行の上端から字の見える上端までの空き
function PanelYohaku.jiUeOf(frameHeight: number, textSize: number): number
	return math.max(0, (frameHeight - textSize) / 2) + textSize * PanelYohaku.JI_UE
end

-- 同じ文字の、字の見える下端から行の下端までの空き
function PanelYohaku.jiShitaOf(frameHeight: number, textSize: number): number
	return math.max(0, (frameHeight - textSize) / 2) + textSize * PanelYohaku.JI_SHITA
end

-- 上下の余白。padding は今までの上下の余白（同じ値）、ueAki は先頭の部品の中の上の空き、shitaAki は末尾の部品の中の下の空き。
-- 上下の余白の合計は padding * 2 のまま（パネルの高さを変えない）で、見た目の上（上の余白 + ueAki）と
-- 見た目の下（下の余白 + shitaAki）をそろえる。空きの差が大きくて余白が負になるときは 0 で止める
function PanelYohaku.jogeOf(padding: number, ueAki: number, shitaAki: number): (number, number)
	local total = math.max(0, padding) * 2
	local ue = math.clamp(math.round(padding + (shitaAki - ueAki) / 2), 0, total)
	return ue, total - ue
end

return PanelYohaku
