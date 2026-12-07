--!strict
-- 画面の文字の表の領域: タイトル・ロビー・サーバーを移る間の表示（docs/i18n/title-lobby.md）。
-- 1 行は「{ キー, 日本語, 英語 }」。まとめるのは MojiHyo、引くのは Moji（書き方の決まりは MojiHyo の頭）。

local gyo: { { string } } = {
	-- タイトル画面
	{ "Title.Name", "クリプト忍者バトルロイヤル", "CryptoNinja: 1000 Slash" },
	-- 題の下の副題。題と同じ文になる言語では出さない（Title.fukudai）
	{ "Title.Subtitle", "CryptoNinja: 1000 Slash", "CryptoNinja: 1000 Slash" },
	{ "Title.Hajimeru", "はじめる", "Start" },
	{ "Title.HajimeruKey", "はじめる　{key}", "Start  {key}" },
	{
		"Title.Credit",
		"効果音：OtoLogic（CC BY 4.0）／一部編集",
		"Sound effects: OtoLogic (CC BY 4.0) / Partially edited",
	},
	-- 非公式の表記と待機中の表示
	{ "Notice.Unofficial.Title", "非公式ファンゲーム", "Unofficial Fan Game" },
	{
		"Notice.Unofficial.Line1",
		"このゲームは CryptoNinja のファンが作った非公式のゲームです。",
		"This is an unofficial game made by CryptoNinja fans.",
	},
	{
		"Notice.Unofficial.Line2",
		"CryptoNinja 公式とは関係ありません。",
		"It is not affiliated with the official CryptoNinja project.",
	},
	{
		"Notice.Unofficial.Line3",
		"物語と設定は、公式と異なるパラレル設定です。",
		"The story and setting are an alternate version that differs from the official one.",
	},
	{ "Notice.Waiting.Title", "待機中", "Waiting" },
	{
		"Notice.Waiting.Body",
		"パーティーが出撃中です。ステージが終わるとロビーで合流できます。",
		"Your party is currently deployed. You can join them in the lobby when the stage ends.",
	},
	-- サーバーが満員のとき（Roblox の切断の画面。サーバーが本人の言語で組む）
	{
		"Party.ServerFull",
		"このサーバーは満員です（{max}人まで）",
		"This server is full (up to {max} players)",
	},
	-- 募集エリアの札と、定員で断られた人への案内
	{ "Boshu.Fuda.Manin", "満員", "Full" },
	{ "Boshu.Fuda.Aki", "出陣", "Deploy" },
	{ "Boshu.Annai.Manin", "満員です", "This party is full" },
	{ "Boshu.Annai.Fuyaseru", "リーダーが人数を増やせます", "The leader can increase the party size" },
	-- サーバーを移る間の読み込み表示
	{ "Ido.Midashi.Shutsugeki", "戦場へ移動中", "Heading to the battlefield" },
	{ "Ido.Midashi.Kikan", "ロビーへ帰還中", "Returning to the lobby" },
	{ "Ido.Jotai.Oshita", "受付を待っています", "Waiting for the server" },
	{ "Ido.Jotai.Hozon", "記録を保存しています", "Saving your progress" },
	{ "Ido.Jotai.Yomikomi", "記録を読み込んでいます", "Loading your progress" },
	{ "Ido.Jotai.Setsuzoku", "サーバーへ接続しています", "Connecting to the server" },
	{ "Ido.Jotai.Yarinaoshi", "接続をやり直しています", "Retrying the connection" },
	{ "Ido.Jotai.JunbiShutsugeki", "戦場を準備しています", "Preparing the battlefield" },
	{ "Ido.Jotai.JunbiKikan", "ロビーを準備しています", "Preparing the lobby" },
	{
		"Ido.Riyu.Hozon",
		"記録を保存できなかったため、移動をやめました",
		"Your progress couldn't be saved, so the move was canceled",
	},
	{
		"Ido.Riyu.Yomikomi",
		"記録を読み込めるまで、公開ロビーへは戻れません",
		"You can't return to the public lobby until your progress loads",
	},
	{
		"Ido.KobetsuRiyu.Yomikomi",
		"記録を読み込めるまで、公開ロビーへは戻れません。もう一度お試しください",
		"You can't return to the public lobby until your progress loads. Please try again",
	},
	{
		"Ido.KobetsuRiyu.Setsuzoku",
		"サーバーへ接続できなかったため、公開ロビーへ戻れませんでした",
		"Couldn't return to the public lobby because the server connection failed",
	},
	{ "Ido.Riyu.Shutsugeki", "戦場へ移動できませんでした", "Couldn't move to the battlefield" },
	{ "Ido.Riyu.Kikan", "公開ロビーへ帰還できませんでした", "Couldn't return to the public lobby" },
	{ "Ido.Riyu.OutoNashi", "サーバーから応答がありませんでした", "No response from the server" },
	{ "Ido.Riyu.HyojiKigen", "移動が終わりませんでした", "The move didn't finish" },
	{ "Ido.Riyu.Junbi", "出撃の準備ができませんでした", "Couldn't get the deployment ready" },
	{
		"Ido.Riyu.Chushi",
		"全員がそろわなかったため、出撃を中止しました",
		"Not everyone arrived, so the deployment was canceled",
	},
	{
		"Ido.Basho.Lobby",
		"ロビーにいます。もう一度出撃できます",
		"You're in the lobby. You can deploy again",
	},
	{ "Ido.Basho.Koko", "このサーバーで出撃します", "Deploying on this server" },
	{ "Ido.Basho.ImaLobby", "今のサーバーのロビーにいます", "You're in this server's lobby" },
	{ "Ido.Basho.Ima", "今の場所のままです", "You're still where you were" },
	{ "Ido.Shippai", "{riyu}。{basho}", "{riyu}. {basho}" },
}

return gyo
