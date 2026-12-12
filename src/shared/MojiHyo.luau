--!strict
-- 画面の文字の表（言語 → キー → 文）。引くのは Moji だけ（#391）。
--
-- 行は領域ごとのファイルに分けて書き、ここで 1 つの表にまとめる（#392）。領域のファイルは「{ キー, 日本語, 英語 }」の並びを返す。
--
-- | ファイル | 中身 | 対訳の下書き |
-- |---|---|---|
-- | MojiHyoTitleLobby | タイトル・ロビー・サーバーを移る間の表示 | docs/i18n/title-lobby.md |
-- | MojiHyoSelection | 出撃前の画面と拒否の理由 | docs/i18n/selection.md |
-- | MojiHyoHikeiTokugi | 秘計・系統と熟練度・特技・能力値 | docs/i18n/hikei-tokugi.md |
-- | MojiHyoHud | 戦闘中の HUD・ミニマップ・知らせ・名札・決着 | docs/i18n/hud.md |
-- | MojiHyoResult | リザルト | docs/i18n/result.md |
-- | MojiHyoNames | キャラクター・クラン・奥義・武器・ステージ・拠点の名前 | docs/i18n/names.md |
-- | MojiHyoSerifu | 台詞（伊賀1 の 48 行 #393、伊賀2 の 35 行 #419、伊賀3 の 67 行 #421、伊賀4 の 30 行 #416） | docs/i18n/serifu-iga1.md〜serifu-iga4.md |
--
-- - 領域を足す時は、同じ形のファイルを 1 つ足し、下の RYOIKI に 1 行足す
-- - キーは docs/i18n の「ID（仮）」の形（`画面.部品` か `データ.ID.項目`）。同じキーを 2 つの行に書かない（読み込みで止める）
-- - ja の文は、移す前の直書きと 1 文字も変えない（全角の空白もそのまま）。en の文は docs/i18n の英訳案
-- - 差込は `{name}` の形。ja と en で同じ名前を使う（並ぶ順は違ってよい。Moji.spec が見張る）

-- 領域のファイルの 1 行（キー・日本語・英語）
export type Gyo = { string }

local RYOIKI: { { Gyo } } = {
	require("./MojiHyoTitleLobby"),
	require("./MojiHyoSelection"),
	require("./MojiHyoHikeiTokugi"),
	require("./MojiHyoHud"),
	require("./MojiHyoResult"),
	require("./MojiHyoNames"),
	require("./MojiHyoSerifu"),
}

local ja: { [string]: string } = {}
local en: { [string]: string } = {}

for _, ryoiki in RYOIKI do
	for _, gyo in ryoiki do
		local key = gyo[1]
		if #gyo ~= 3 then
			error(`MojiHyo: {tostring(key)} の行が「キー・日本語・英語」の 3 つでない`)
		end
		if ja[key] ~= nil then
			error(`MojiHyo: {key} が 2 つの行にある`)
		end
		ja[key] = gyo[2]
		en[key] = gyo[3]
	end
end

local hyo: { [string]: { [string]: string } } = {
	ja = ja,
	en = en,
}

return hyo
