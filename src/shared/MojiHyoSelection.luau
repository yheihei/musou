--!strict
-- 画面の文字の表の領域: 出撃前の画面と拒否の理由（docs/i18n/selection.md）。
-- 1 行は「{ キー, 日本語, 英語 }」。まとめるのは MojiHyo、引くのは Moji（書き方の決まりは MojiHyo の頭）。

local gyo: { { string } } = {
	-- 戦闘のサーバーのロビーに残った人の「公開ロビーへ戻る」
	{ "Selection.Kikan.Modoru", "公開ロビーへ戻る", "Return to Public Lobby" },
	{ "Selection.Kikan.LeaderDake", "リーダーだけが戻せます", "Only the leader can return" },
	{ "Selection.Kikan.Zenin", "出撃メンバー全員で戻ります", "All deployed members return together" },
	{ "Selection.Kikan.Jibun", "自分だけが戻ります", "Only you will return" },
	-- 閉じた後の入口のボタン
	{ "Selection.Iriguchi.Hiraku", "出撃の準備", "Prepare to Deploy" },
	-- 窓の閉じる（LobbyWindow）
	{ "LobbyWindow.Close", "閉じる", "Close" },
	-- タブ（小さい画面）。3 つ目は選んだ秘計の数を添える
	{ "SelectionV2.Tab.NinzuStage", "人数・ステージ", "Party & Stage" },
	{ "SelectionV2.Tab.Character", "キャラクター", "Character" },
	{ "SelectionV2.Tab.Hikei", "秘計 {n}/{max}", "Stratagems {n}/{max}" },
	-- 人数の欄
	{ "Selection.Ninzu.Title", "人数", "Party Size" },
	{ "SelectionV2.Ninzu.LeaderFuda", "リーダー", "Leader" },
	{ "Selection.Shutsugeki.Waiting", "待機中", "Waiting" },
	{ "SelectionV2.Ninzu.Soe", "{character}　秘計 {n}", "{character}  Stratagems {n}" },
	{ "Selection.Shutsugeki.HikeiNashi", "秘計なし", "No stratagem" },
	-- ストーリーとステージの欄
	{ "Selection.Stage.Title", "ストーリーとステージ", "Story & Stage" },
	{ "Selection.Stage.Closed.StoryNotReady", "準備中", "Coming soon" },
	{ "Selection.Stage.Closed.StoryLocked", "未開放", "Locked" },
	{ "Selection.Stage.Closed.StageLocked", "未開放", "Locked" },
	{ "Selection.Stage.Closed.StageNotReady", "準備中", "Coming soon" },
	{ "SelectionV2.Stage.Ord", "第{order}ステージ", "Stage {order}" },
	{ "Selection.Stage.LeaderFallback", "リーダー", "Leader" },
	{
		"SelectionV2.Stage.HintMember",
		"人数とステージはリーダーの {leader} が決める",
		"Leader {leader} sets the party size and stage",
	},
	{
		"Selection.Stage.HintUnsaved",
		"クリアの記録を保存できていない",
		"Your stage clears aren't saved yet",
	},
	{ "SelectionV2.Stage.ShikenOrd", "開発確認用", "Dev Test" },
	-- キャラクターの欄
	{ "Selection.Character.Title", "キャラクター", "Character" },
	{ "Selection.Character.Reason.Shuryo", "首領", "Commander" },
	{ "Selection.Character.Reason.NpcInStage", "NPC で登場", "NPC here" },
	{ "Selection.Character.Reason.OtherClan", "別のクラン", "Other clan" },
	{ "Selection.Character.Reason.NotPlayable", "選べない", "Unavailable" },
	{ "Selection.Character.Reason.UnknownCharacter", "選べない", "Unavailable" },
	-- 秘計の欄の見出し
	{ "Selection.Hikei.Title", "秘計", "Stratagems" },
	-- 下の帯
	{ "SelectionV2.Obi.Cancel", "キャンセル", "Cancel" },
	{ "Selection.Shutsugeki.Button", "出撃", "Deploy" },
	{ "SelectionV2.Obi.NinzuChip", "{n}人", "Party {n}" },
	{ "SelectionV2.Obi.HikeiChip", "秘計 {n}", "Stratagems {n}" },
	{ "Selection.Shutsugeki.WaitLeader", "リーダーの出撃を待つ", "Waiting for the leader to deploy" },
	{ "Selection.Shutsugeki.SoroiMachi", "あと{n}人を待っています", "Waiting for {n} more" },
	-- 拒否の理由（RemoteSchema.RejectReason → RejectMessage.of。キーは Reject.<理由>）
	{ "Reject.NotLobby", "ロビーにいる間だけ選べます", "You can only choose this in the lobby" },
	{ "Reject.NotLeader", "リーダーだけができます", "Only the leader can do this" },
	{
		"Reject.Waiting",
		"待機中は選べません。ステージが終わるまで待ってください",
		"You can't choose while waiting. Please wait until the stage ends",
	},
	{ "Reject.UnknownStory", "そのストーリーはありません", "That story doesn't exist" },
	{ "Reject.StoryNotReady", "このストーリーはまだ準備中です", "This story is coming soon" },
	{
		"Reject.StoryLocked",
		"リーダーがまだ開放していないストーリーです",
		"The leader hasn't unlocked this story yet",
	},
	{ "Reject.UnknownStage", "そのステージはありません", "That stage doesn't exist" },
	{
		"Reject.StageLocked",
		"リーダーがまだ開放していないステージです",
		"The leader hasn't unlocked this stage yet",
	},
	{
		"Reject.StageNotReady",
		"このステージは拠点と部隊の配置が準備中です",
		"Bases and units for this stage aren't ready yet",
	},
	{
		"Reject.StageNotSelected",
		"先にリーダーがステージを選びます",
		"The leader needs to choose a stage first",
	},
	{ "Reject.UnknownCharacter", "そのキャラクターはいません", "That character doesn't exist" },
	{ "Reject.NotPlayable", "このキャラクターは選べません", "You can't choose this character" },
	{
		"Reject.OtherClan",
		"このストーリーのクランのキャラクターではありません",
		"This character isn't from this story's clan",
	},
	{
		"Reject.NpcInStage",
		"このステージに NPC として登場するので選べません",
		"This character appears as an NPC in this stage, so you can't choose them",
	},
	{ "Reject.Shuryo", "首領は選べません", "You can't choose the commander" },
	{ "Reject.CharacterTaken", "ほかのメンバーが選んでいます", "Another member has already chosen this" },
	{ "Reject.UnknownHikei", "その秘計はありません", "That stratagem doesn't exist" },
	{ "Reject.HikeiDuplicate", "同じ秘計は2枚持ち込めません", "You can't bring the same stratagem twice" },
	{ "Reject.HikeiTaken", "ほかのメンバーが選んでいます", "Another member has already chosen this" },
	{ "Reject.HikeiLimit", "秘計は {max} 枚まで持ち込めます", "You can bring up to {max} stratagems" },
	{
		"Reject.HikeiNotLoaded",
		"秘計の記録を読み込んでいます。少し待ってください",
		"Loading your stratagem records. Please wait a moment",
	},
	{ "Reject.HikeiNotLearned", "まだ覚えていない秘計です", "You haven't learned this stratagem yet" },
	{
		"Reject.MembersNotReady",
		"キャラクターを選んでいないメンバーがいます",
		"Some members haven't chosen a character",
	},
	{
		"Reject.KukakuMissing",
		"このステージの場所がまだプレースにありません",
		"This stage's area isn't in the place yet",
	},
	{
		"Reject.TokugiNotLoaded",
		"特技の記録を読み込んでいます。少し待ってください",
		"Loading your skill records. Please wait a moment",
	},
	{ "Reject.TokugiYomenai", "特技の記録を読み込めませんでした", "Couldn't load your skill records" },
	{ "Reject.UnknownTokugi", "その特技はありません", "That skill doesn't exist" },
	{ "Reject.TokugiLearned", "その特技はもう覚えています", "You've already learned this skill" },
	{ "Reject.TokugiZentei", "先に前提の特技を覚えてください", "Learn the prerequisite skills first" },
	{ "Reject.MakimonoShort", "巻物が足りません", "Not enough scrolls" },
	{
		"Reject.IdoShippai",
		"戦場へ移動できませんでした。もう一度出撃してください",
		"Couldn't move to the battlefield. Please deploy again",
	},
	{
		"Reject.NinzuChoka",
		"今の人数より少なくはできません",
		"Party size can't be lower than the current number of members",
	},
	{ "Reject.NinzuFusoku", "設定した人数がそろっていません", "The party hasn't reached its set size" },
	{
		"Reject.TochakuChushi",
		"全員がそろわなかったため、ここでは出撃できません。公開ロビーへ戻ってください",
		"Not everyone arrived, so you can't deploy here. Return to the public lobby",
	},
	{ "Reject.TochakuMachi", "メンバーの到着を待っています", "Waiting for your party to arrive" },
	{ "Reject.KikanFuka", "今は公開ロビーへ戻れません", "You can't return to the public lobby right now" },
	-- 読み込めていない本人に、この戦いは特技が効かないと伝える文（Tokugi.nashiText。今は出す画面が無い）
	{ "Selection.Shutsugeki.TokugiNashi", "特技なし", "No skills" },
}

return gyo
