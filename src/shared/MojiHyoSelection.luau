--!strict
-- 画面の文字の表の領域: 出撃前の画面と拒否の理由（docs/i18n/selection.md）。
-- 1 行は「{ キー, 日本語, 英語 }」。まとめるのは MojiHyo、引くのは Moji（書き方の決まりは MojiHyo の頭）。

local gyo: { { string } } = {
	-- 戦闘のサーバーのロビーに残った人の「公開ロビーへ戻る」
	{ "Selection.Kikan.Modoru", "公開ロビーへ戻る", "Return to Public Lobby" },
	{ "Selection.Kikan.LeaderDake", "リーダーだけが戻せます", "Only the leader can return" },
	{ "Selection.Kikan.Zenin", "出撃メンバー全員で戻ります", "All deployed members return together" },
	{ "Selection.Kikan.Jibun", "自分だけが戻ります", "Only you will return" },
}

return gyo
