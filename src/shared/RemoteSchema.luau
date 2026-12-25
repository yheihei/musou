--!strict
-- ロビー・選択・特技・秘計の熟練度・イベントシーン・台詞・結果・秘計の知らせ・上忍の軍団の知らせ・視界で使う Remote の引数の型と検証関数。
-- RemoteEvent は default.project.json の ReplicatedStorage.Remotes に宣言する。
-- ハンドラは各機能で実装する。ここは型と、クライアントから届く値の検証だけを持つ。
--
-- | Remote | 向き | 引数 |
-- |---|---|---|
-- | SelectStory | C→S | ClanId（ストーリー） |
-- | SelectStage | C→S | StageId |
-- | SelectCharacter | C→S | CharacterId |
-- | SelectHikei | C→S | HikeiId、選ぶなら true・外すなら false |
-- | LearnTokugi | C→S | CharacterId、TokugiId（そのキャラクターの特技ツリーの特技） |
-- | SetKumiJogen | C→S | 募集の組の人数の上限（1〜MAX_JOGEN の整数。組のリーダーだけ有効。#191） |
-- | TaishutsuKumi | C→S | なし（募集の組から本人だけ退出する。出撃前の画面の × と最上位の戻る。#185） |
-- | Shutsugeki・Retry・ReturnToLobby | C→S | なし（リーダーだけ有効） |
-- | KobetsuKikan | C→S | なし（着いた戦闘のサーバーが出撃を中止した後に、本人だけ公開ロビーへ帰る。#190） |
-- | SkipEventScene | C→S | なし |
-- | Onboarding | C→S | 最初の数分の段（Funnel.CLIENT_DAN の "Title"・"Junbi"。タイトルを抜けた・出撃の準備の画面が出た。ファネルの記録だけに使う。#441） |
-- | PartyState | S→C | PartyState |
-- | SelectionRejected | S→C | RejectReason |
-- | PlayEventScene | S→C | EventSceneId、役者とカメラの位置と流す手順の条件（EventSceneService.Setting。作れなければ nil） |
-- | SkipCount | S→C | スキップした人数、全体の人数 |
-- | PlaySerifu | S→C | CharacterId、Hyojo、SerifuId、話者の名前の符号（Serifu.speakerFugoOf。クライアントが Moji.toku で今の言語の名前に組む）、話者の軍（Gun。分からなければ nil）、出しておく秒（省ける。0 より大きい数。Serifu.isDashiByo。#365） |
-- | StageResult | S→C | StageResult |
-- | KetchakuEnshutsu | S→C | KetchakuEnshutsu（決着の演出。勝敗・表示の文・秒数。敵の首領の撃破の勝ちなら、理由・首領・倒した人を載せる。#635。出撃メンバーに） |
-- | NotifyHikei | S→C | HikeiNotice.Notice（秘計の発動・打ち消し・期限切れ・失敗。受け取る人ごとに dare・sousa・eikyo を載せる） |
-- | NotifyHikeiHakka | S→C | HikeiHakka.Hakka（伏兵の奇襲・爆破罠の爆発。仕掛けた本人にだけ） |
-- | NotifyBakuhatsu | S→C | BakuhatsuEnshutsu.Bakuhatsu（爆破罠の爆発の現地の演出。爆発の中心と輪の半径。出撃メンバー全員に） |
-- | NotifyGundan | S→C | GundanNotice.Notice（上忍の一時退避・再出撃・予備兵なしの一時退避・撤退・補充の帰還・敵将の撃破・強敵の現れ・窮地の「囲まれた」「敗走」。出来事の位置 ichi は省ける。#561）。敵の将が倒された合図は、1 つ目を nil、2 つ目を GundanNotice.GEKIHA_AIZU、3 つ目をその撃破で札を送ったか（boolean。#381）、4 つ目を撃破の中身（GekihaShosai。倒した人・将・種類。省ける。#635）にして、撃破の札の後に送る（札を送らなかった撃破だけ、届いた時に歓声）。自分の軍の拠点の制圧の合図（#225）は、1 つ目を nil、2 つ目を GundanNotice.SEIATSU_AIZU、3 つ目を拠点 ID |
-- | NotifyShiki | S→C | ShikiNotice.Notice（途中で着いた将の鼓舞で、軍全体の士気が上がった・上限のまま・増えない。出来事の位置 ichi は省ける。#561） |
-- | TokugiState | S→C | Tokugi.State（本人のキャラクターごとの巻物と覚えた特技） |
-- | JukurendoState | S→C | Jukurendo.State（本人の系統ごとの熟練度と覚えた秘計） |
-- | ReportCameraView | C→S | カメラの位置（Vector3）、向き（Vector3）、縦の画角（度）、画面の横と縦の比。検証は CameraView.validate。5 つ目は端末の種類（"Touch"・"Pc"。Tanmatsu.parse。種類だけを知らせるときは前の 4 つを nil にする。#204）。6 つ目は画面が明けて戦場が見えるようになった知らせ（"Aketa"。CameraView.gamenAketaOf。前の 5 つは nil。サーバーは CameraViewService.gamenAketa で配り、StageService が出撃の幕開けに使う。#358） |

local Characters = require("./Characters")
local Funnel = require("./Funnel")

local RemoteSchema = {}

-- クライアントから届く ID の長さの上限
RemoteSchema.MAX_ID_LENGTH = 64
-- 募集の組の人数の上限として受け取る最大の値。パーティーの最大人数（Config の Party 節）より大きい値は PartyDaicho が断る
RemoteSchema.MAX_JOGEN = 8

-- ストーリーはクランごとに1本なので、クラン ID で表す
export type ClanId = Characters.ClanId
export type StageId = string
export type CharacterId = string
export type HikeiId = string
export type TokugiId = string
export type EventSceneId = string
export type SerifuId = string

export type Phase = "Lobby" | "EventScene" | "Battle" | "Ketchaku" | "Result"
RemoteSchema.phases = { "Lobby", "EventScene", "Battle", "Ketchaku", "Result" } :: { Phase }

export type Hyojo = "Tsujo" | "Ikari" | "Odoroki" | "Yorokobi" | "Kumon"
RemoteSchema.hyojo = { "Tsujo", "Ikari", "Odoroki", "Yorokobi", "Kumon" } :: { Hyojo }

-- 選択と特技の習得を拒否した理由。制限ごとに別の値にする
export type RejectReason =
	"NotLobby" -- ロビーのフェーズ以外での選択
	| "NotLeader" -- リーダーだけができる操作
	| "Waiting" -- 待機中のプレイヤーの操作
	| "UnknownStory" -- 存在しないストーリー（4つのクランのどれでもない）
	| "StoryNotReady" -- ステージがまだ無いストーリー（準備中）
	| "StoryLocked" -- リーダーが開放したステージの無いストーリー
	| "UnknownStage" -- 存在しないステージ
	| "StageLocked" -- リーダーが開放していないステージ
	| "StageNotReady" -- 拠点と部隊の配置がまだ無いステージ（出撃しても空の戦場になる）
	| "StageNotSelected" -- ステージを選ぶ前の選択
	| "UnknownCharacter" -- 存在しないキャラクター
	| "NotPlayable" -- 操作キャラクターではない
	| "OtherClan" -- ストーリーのクランに属さない
	| "NpcInStage" -- そのステージに NPC として登場する
	| "Shuryo" -- 首領
	| "CharacterTaken" -- パーティーの他のメンバーが選んでいる
	| "UnknownHikei" -- 存在しない秘計
	| "HikeiDuplicate" -- 同じ秘計を2枚持ち込もうとしている
	| "HikeiTaken" -- パーティーの他のメンバーが選んでいる
	| "HikeiLimit" -- 持ち込みの上限を超える
	| "HikeiNotLoaded" -- 秘計の熟練度の記録をまだ読み込んでいない
	| "HikeiNotLearned" -- まだ覚えていない秘計
	| "MembersNotReady" -- キャラクターを選んでいないメンバーがいる
	| "KukakuMissing" -- ステージの区画か出撃地点がプレースに無い
	| "TokugiNotLoaded" -- 特技の記録をまだ読み込めていない
	| "TokugiYomenai" -- 特技の記録を読み込めなかった
	| "UnknownTokugi" -- そのキャラクターの特技ツリーに無い特技
	| "TokugiLearned" -- もう覚えている特技
	| "TokugiZentei" -- 前提の特技をまだ覚えていない
	| "MakimonoShort" -- 巻物が足りない
	| "IdoShippai" -- 出撃する組を戦闘のサーバーへ送れなかった（#190）
	| "NinzuChoka" -- 募集の組の人数の上限を、今の人数より少なくしようとした（#191）
	| "NinzuFusoku" -- 募集の組の在籍の人数が、設定人数にそろっていない（#185。Config の Boshu 節の SoroiYukou が有効な間だけ）
	| "TochakuChushi" -- 着いた戦闘のサーバーが、期待メンバーがそろわずに出撃を中止した後の出撃（#190）
	| "TochakuMachi" -- 着いた戦闘のサーバーが、期待メンバーの到着を待っている間の出撃（#190）
	| "KikanFuka" -- 本人だけの公開ロビーへの帰還を受け付けなかった（中止の状態でない、前の試行が終わった直後など。#190）
RemoteSchema.rejectReasons = {
	"NotLobby",
	"NotLeader",
	"Waiting",
	"UnknownStory",
	"StoryNotReady",
	"StoryLocked",
	"UnknownStage",
	"StageLocked",
	"StageNotReady",
	"StageNotSelected",
	"UnknownCharacter",
	"NotPlayable",
	"OtherClan",
	"NpcInStage",
	"Shuryo",
	"CharacterTaken",
	"UnknownHikei",
	"HikeiDuplicate",
	"HikeiTaken",
	"HikeiLimit",
	"HikeiNotLoaded",
	"HikeiNotLearned",
	"MembersNotReady",
	"KukakuMissing",
	"TokugiNotLoaded",
	"TokugiYomenai",
	"UnknownTokugi",
	"TokugiLearned",
	"TokugiZentei",
	"MakimonoShort",
	"IdoShippai",
	"NinzuChoka",
	"NinzuFusoku",
	"TochakuChushi",
	"TochakuMachi",
	"KikanFuka",
} :: { RejectReason }

-- パーティーのメンバーごとの写し
export type MemberState = {
	userId: number,
	name: string,
	-- サーバーに入った順（1から）
	joinOrder: number,
	-- 出撃中に入り、ロビーで待っているか
	waiting: boolean,
	character: CharacterId?,
	-- 選んだ順の秘計。まだ手を付けていない人は、今のまま出撃すると配られる枚
	hikei: { HikeiId },
	-- 上の hikei が、まだ手を付けていない人の仮の枚か（#603。仮のときだけ true。ほかの人も選べる）
	hikeiKari: boolean?,
	-- 今のまま出撃すると秘計が 0 枚になるときの理由（Hikei.fusokuOf。#97）。0 枚にならなければ nil
	hikeiFusoku: ("Nokori" | "Oboe")?,
}

-- パーティー全体の写し
export type PartyState = {
	phase: Phase,
	-- リーダーの UserId。誰もいないときは nil
	leader: number?,
	-- リーダーが選んでいるストーリー
	story: ClanId?,
	-- リーダーが選んでいるステージ
	stage: StageId?,
	-- リーダーが開放済みのステージ
	unlockedStages: { StageId },
	-- リーダーがクリア済みのステージ
	clearedStages: { StageId },
	members: { MemberState },
	-- 募集の組の人数の上限（#191）。主のパーティー（1サーバー1パーティー）には無い
	jogen: number?,
	-- 募集の組の出撃に、在籍の人数が jogen とそろうことが要るか（#185。要るときだけ true）。主のパーティーには無い
	soroi: boolean?,
}

-- 勝敗の理由
export type ResultReason =
	"TekigunShuryoGekiha" -- 勝利。敵軍の首領の撃破
	| "TekigunHonjinSeiatsu" -- 勝利。敵軍の本陣の制圧
	| "Dasshutsu" -- 勝利。段階の目標（Dankai.luau。#159）の最後の脱出
	| "MikatagunHonjinKanraku" -- 敗北。味方軍の本陣の陥落
	| "MikatagunShuryoGekiha" -- 敗北。味方軍の首領の撃破
	| "SoloShibo" -- 敗北。ソロ（1人で出撃した戦い）で、戦闘中にプレイヤーが倒れた
	| "GoeiShibo" -- 敗北。守る人物（付いてくる人物。TsuijuService。#159）の誰か 1 人の体力が 0 になった
	| "HeiryokuZero" -- 敗北。兵力0の状態でプレイヤーが倒れた
	| "TimeUp" -- 敗北。時間切れ
RemoteSchema.resultReasons = {
	"TekigunShuryoGekiha",
	"TekigunHonjinSeiatsu",
	"Dasshutsu",
	"MikatagunHonjinKanraku",
	"MikatagunShuryoGekiha",
	"SoloShibo",
	"GoeiShibo",
	"HeiryokuZero",
	"TimeUp",
} :: { ResultReason }

export type MemberResult = {
	userId: number,
	name: string,
	gekihasu: number,
	-- このステージの制圧数と救援数
	seiatsusu: number,
	kyuensu: number,
	-- このクリアで新しく開放したステージ
	newlyUnlocked: { StageId },
	-- true なら、保存済みの進行を読めていない間のクリアで、newlyUnlocked は新規の進行と比べた分（前から開放していたかは未確認。#150）
	unlockedMikakunin: boolean?,
	-- 決着したときに使っていたキャラクター（巻物を渡したキャラクター）
	character: CharacterId,
	-- このステージで得た巻物の数
	makimono: number,
	-- このステージで上がった熟練度（系統 ID から引く）
	jukurendo: { [string]: number },
	-- このステージで新しく覚えた秘計（設計の表の順）
	newlyLearned: { HikeiId },
	-- 自分が討ち取った敵将の数と、受けた傷の合計（#636）。省ける（無い形の結果でも画面は出す）
	taishosu: number?,
	hidan: number?,
	-- 出撃の評価の印（Hyoka.luau の In）。勝った時だけある
	hyoka: string?,
}

export type StageResult = {
	victory: boolean,
	reason: ResultReason,
	-- 戦闘のフェーズの経過時間（秒）
	elapsed: number,
	members: { MemberResult },
}

-- 敵の将が倒された合図（NotifyGundan）に添える、撃破の種類（#635）。Saishu は最終撃破（「{名前}を撃破！」の札を送った撃破と、
-- 軍団の帳簿に無い上忍の撃破）、Taihi は一時退避、Shuryo は敵の首領（決着の演出で見せる）
export type GekihaShurui = "Saishu" | "Taihi" | "Shuryo"
RemoteSchema.gekihaShurui = { "Saishu", "Taihi", "Shuryo" } :: { GekihaShurui }

export type GekihaShosai = {
	shurui: GekihaShurui,
	-- 倒された将のキャラクター ID
	jonin: string,
	-- 倒した人の UserId。人が倒していなければ nil
	by: number?,
}

-- 決着の演出で見せる、倒された敵の首領（#635）
export type KetchakuShuryo = {
	-- キャラクター ID
	id: string,
	-- 名前の符号（クライアントが Moji.toku で今の言語の名前に解く）
	name: string,
	-- 倒した人の UserId。人が倒していなければ nil
	by: number?,
}

-- 決着の演出（#126）。勝敗の表示の文と、決着から表示までの秒数、表示からリザルトまでの秒数
export type KetchakuEnshutsu = {
	victory: boolean,
	title: string,
	sub: string?,
	serifuSeconds: number,
	yoinSeconds: number,
	-- 勝敗の表示の前に戦闘画面のまま流す会話（EventScenes.luau のシーン ID）と、流す手順を決める条件（EventScenes.Joken）、
	-- 届いてから最初の手順までの秒数と、会話を流す秒数。無ければ流さない
	kaiwa: string?,
	kaiwaJoken: { sortied: { [string]: boolean }, taijo: { [string]: boolean } }?,
	kaiwaMae: number?,
	kaiwaSeconds: number?,
	-- 会話か締めの台詞を全員がスキップして送り直したものか（景色の朝日は最初の 1 回だけ進め始める）
	tobashi: boolean?,
	-- 勝敗の理由
	reason: ResultReason?,
	-- 倒された敵の首領（敵の首領の撃破の勝ちだけ。最後の一撃を大きく見せる。#635）
	shuryo: KetchakuShuryo?,
	-- 会話の無い締めの台詞があるか（全員でスキップできる。#635）
	shime: boolean?,
}

-- ReplicatedStorage.Remotes に宣言する RemoteEvent の名前（Action は Actions.luau が扱う）
RemoteSchema.clientToServer = {
	"SelectStory",
	"SelectStage",
	"SelectCharacter",
	"SelectHikei",
	"LearnTokugi",
	"SetKumiJogen",
	"TaishutsuKumi",
	"Shutsugeki",
	"Retry",
	"ReturnToLobby",
	"KobetsuKikan",
	"SkipEventScene",
	"Onboarding",
}
RemoteSchema.serverToClient = {
	"PartyState",
	"SelectionRejected",
	"PlayEventScene",
	"SkipCount",
	"PlaySerifu",
	"StageResult",
	"KetchakuEnshutsu",
	"NotifyHikei",
	"NotifyHikeiHakka",
	"NotifyBakuhatsu",
	"NotifyGundan",
	"NotifyShiki",
	"TokugiState",
	"JukurendoState",
}

-- クライアントから届いた ID を受け付けるか。英数字と _ だけで、長さは1から上限まで
function RemoteSchema.isId(value: unknown): boolean
	return type(value) == "string"
		and #value > 0
		and #value <= RemoteSchema.MAX_ID_LENGTH
		and string.match(value, "^[%w_]+$") ~= nil
end

-- 届いた値（NotifyGundan の 4 つ目の値）が撃破の中身ならその値。省いた値（古い形）と、形の違う値は nil
function RemoteSchema.gekihaShosaiOf(value: unknown): GekihaShosai?
	if type(value) ~= "table" then
		return nil
	end
	local shosai = value :: { [string]: unknown }
	if not table.find(RemoteSchema.gekihaShurui, shosai.shurui :: any) or not RemoteSchema.isId(shosai.jonin) then
		return nil
	end
	return if shosai.by == nil or type(shosai.by) == "number" then value :: any else nil
end

-- 決着の演出で、最後の一撃を大きく見せる敵の首領（#635）。敵の首領の撃破の勝ちで、飛ばして送り直したものでない時だけ。
-- ほかの決着（脱出・本陣の制圧・時間切れ・敗北）と、欄の無い古い形は nil
function RemoteSchema.ketchakuShuryoOf(enshutsu: KetchakuEnshutsu): KetchakuShuryo?
	local shuryo: any = enshutsu.shuryo
	if
		not enshutsu.victory
		or enshutsu.tobashi
		or enshutsu.reason ~= "TekigunShuryoGekiha"
		or type(shuryo) ~= "table"
	then
		return nil
	end
	if not RemoteSchema.isId(shuryo.id) or type(shuryo.name) ~= "string" or shuryo.name == "" then
		return nil
	end
	return if shuryo.by == nil or type(shuryo.by) == "number" then shuryo else nil
end

local function noArguments(): boolean
	return true
end

-- C→S の Remote ごとの検証関数。受け付けるなら true
RemoteSchema.validate = {
	SelectStory = function(clanId: unknown): boolean
		return RemoteSchema.isId(clanId)
	end,
	SelectStage = function(stageId: unknown): boolean
		return RemoteSchema.isId(stageId)
	end,
	SelectCharacter = function(characterId: unknown): boolean
		return RemoteSchema.isId(characterId)
	end,
	SelectHikei = function(hikeiId: unknown, selected: unknown): boolean
		return RemoteSchema.isId(hikeiId) and type(selected) == "boolean"
	end,
	LearnTokugi = function(characterId: unknown, tokugiId: unknown): boolean
		return RemoteSchema.isId(characterId) and RemoteSchema.isId(tokugiId)
	end,
	SetKumiJogen = function(jogen: unknown): boolean
		return type(jogen) == "number" and jogen % 1 == 0 and jogen >= 1 and jogen <= RemoteSchema.MAX_JOGEN
	end,
	TaishutsuKumi = noArguments,
	Shutsugeki = noArguments,
	Retry = noArguments,
	ReturnToLobby = noArguments,
	KobetsuKikan = noArguments,
	SkipEventScene = noArguments,
	Onboarding = function(dan: unknown): boolean
		return Funnel.isClientDan(dan)
	end,
}

return RemoteSchema
