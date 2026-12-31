--!strict
-- BGM の登録表と、流す場面の判断。場面の名前から、Roblox のアセット ID と配布元と使用条件を引く。
-- 流すのはクライアントの BgmController、音量とフェードの長さは Config.luau の Bgm 節にある。
-- Roblox の API は使わない。
--
-- - M1 は仮の曲。M2 で開発者が選び直す（#138）。差し替えはこの表の ID を直すだけで済む
-- - 曲は、Roblox が APM Music と契約して Creator Store で配布しているものか、本人が購入した素材を使う
-- - 曲は Creator Store の題名・アルバム・説明・タグから選んだ。まだ誰も聞いていない
-- - 名前・アーティスト・アルバム・長さは、Creator Store の素材の詳細のまま書く
-- - 流す場面は sceneFor が、PartyState のフェーズと本人が待機中かと StageResult の勝敗から決める
-- - 戦闘の曲だけはステージごとに替えられる（battleOf。伊賀1〜4・甲賀1・甲賀2 は購入した素材の曲）
-- - 戦闘の曲は、段階の目標の段ごとにも替えられる（battleByDan・danKyokuOf。#675）

local Config = require("./Config")
local RemoteSchema = require("./RemoteSchema")

-- BGM を流す場面
export type Scene = "Lobby" | "EventScene" | "Battle" | "Victory" | "Defeat"
-- 決着の演出の間は BGM を止める（Ketchaku。登録表の曲は無く、ジングルは KetchakuController が鳴らす。#126）
export type SceneOrSilence = Scene | "Ketchaku"

export type Definition = {
	id: number,
	-- Creator Store の素材の名前
	name: string,
	-- Creator Store の Artist（作曲者か演奏者の名義）
	artist: string,
	-- Creator Store の Album
	album: string,
	-- 長さ（秒）。Creator Store の素材の詳細の値
	duration: number,
	-- 配布元
	source: string,
	-- 使用条件
	license: string,
}

local Bgm = {}

-- 場面の一覧
Bgm.scenes = { "Lobby", "EventScene", "Battle", "Victory", "Defeat" } :: { Scene }

local APM_MUSIC = "APM Music（Roblox の Creator Store、作成者 APMOfficial）"
local APM_MUSIC_LICENSE =
	"Roblox が APM Music と契約して配布する曲。Roblox の体験の中でだけ無料で使える"

local function apmMusic(id: number, name: string, artist: string, album: string, duration: number): Definition
	return {
		id = id,
		name = name,
		artist = artist,
		album = album,
		duration = duration,
		source = APM_MUSIC,
		license = APM_MUSIC_LICENSE,
	}
end

local definitions: { [string]: Definition } = {
	-- ロビー。箏の曲（Creator Store のタグは Zither）
	Lobby = apmMusic(1845854732, "Plum Blossoms", "Tadao Sawai", "Authentic Japan", 165),
	-- イベントシーン。笛の曲（タグは Flute）
	EventScene = apmMusic(1845854778, "Gathering Clouds", "Seizan Ishigaki", "Authentic Japan", 207),
	-- 戦闘。太鼓の合奏（Creator Store の説明から）
	Battle = apmMusic(9038213241, "Gekido", "Seventh Sense", "Taikoso", 139),
	-- 勝利。戦闘と同じ太鼓のアルバムの曲
	Victory = apmMusic(9038213244, "Shori", "Seventh Sense", "Taikoso", 141),
	-- 敗北。尺八のアルバムの曲
	Defeat = apmMusic(1838864669, "Kioku", "Yoofu", "Japanese Shakuhachi", 83),
}

Bgm.definitions = definitions

-- ステージごとの戦闘の曲。無いステージは登録表の Battle を流す。
-- 本人が購入した素材集の曲を、終わりの締めを除いて小節の頭でつながるように切り出し、mp3 にして上げた（2026-12-06）
local KOUNYU = "福袋 EMOTION（本人が購入した BGM 素材集）"
local KOUNYU_LICENSE = "本人が購入した素材。ループ用に切り出して使う"

local function kounyu(id: number, name: string, duration: number): Definition
	return {
		id = id,
		name = name,
		artist = "福袋 EMOTION",
		album = "福袋 EMOTION",
		duration = duration,
		source = KOUNYU,
		license = KOUNYU_LICENSE,
	}
end

local battleByStage: { [string]: Definition } = {
	Iga1 = kounyu(
		105555587347695,
		"45457 パワフルで攻撃的なマイナーヘヴィロック（ループ）",
		51.5
	),
	Iga2Shin = kounyu(
		105649753369816,
		"49671 怒りを感じるパワフルなハードロック（ループ）",
		39.0
	),
	Iga3 = kounyu(114302495345023, "43459 ハードスポーツ、挑戦物タイトル（ループ）", 126.9),
	-- 2026-12-10 本人の依頼。前置き約 6 秒と締めを除いて切り出した
	Iga4 = kounyu(105963325467049, "51501 重厚、闘志、スポーツ、挑戦、力強い（ループ）", 201.2),
	-- 2026-12-23 本人の依頼。最後の一打の後に曲の頭のドラム 1 小節を重ねてつないだ（66 小節）
	Koga1 = kounyu(
		82624556765431,
		"51682 スポーツ、ワイルド、挑戦、闘志、スリル（ループ）",
		79.2
	),
	-- 2026-12-28 本人の依頼。橋が落ちるまでの曲（後は battleByDan）。前置きと締めを除いた 32 小節。3 回目の A の頭から始め、ギターの
	-- 切れ目で 1 回目の A へ移して、終わりと始めが元の曲のままつながるようにした
	Koga2 = kounyu(80066301380030, "51722 スリル、追跡、挑戦、ワイルド、重厚（ループ）", 62),
	-- PM仮（#698）。今ある曲から選んだ。伊賀3（甲賀の城を攻める）と同じ、城を攻める時の曲。本丸からは battleByDan
	Koga3 = kounyu(114302495345023, "43459 ハードスポーツ、挑戦物タイトル（ループ）", 126.9),
}

Bgm.battleByStage = battleByStage

-- 段で替わる戦闘の曲（#675）。ステージ ID → 段 ID（Dankai.luau）→ 曲。書いた段の番から、次に書いた段までその曲を流す。
-- 書かないステージと、最初に書いた段より前は、ステージの曲のまま。段の並びに無い ID の行は使われない
export type DanKyoku = {
	-- 流す曲。battleByStage のステージ ID か、登録表の既定の戦闘の曲（Bgm.KITEI）。音量もその曲の値になる（volumeOf）
	kyoku: string,
	-- 前の曲を下げきる秒。省くと Config.luau の Bgm 節の DanSageTime
	sage: number?,
	-- 前の曲が切れてから、次の曲を頭から鳴らすまでの無音の秒。省くと 0
	muon: number?,
}

-- 登録表の既定の戦闘の曲を指す鍵
Bgm.KITEI = "Battle"

local battleByDan: { [string]: { [string]: DanKyoku } } = {
	-- PM仮（#675）。本人が聴いて決める
	Koga2 = {
		-- 船待ち。前の曲は橋が爆ぜる 0.8 秒前に切れ、次の曲の頭は爆ぜた 2.2 秒後（爆ぜるのは段 Goryu の効果 HashiOchi の
		-- okure 5.5 秒。段の Attribute は serifuSaki で 0.2 秒遅れて替わる）
		Funamachi = { kyoku = "Iga2Shin", sage = 4.5, muon = 3 },
		-- 咲耶と狐白が来ても、関が開いても替えず、最後までこの曲（本人 2026-12-28）
	},
	-- PM仮（#698）。本人が聴いて決める
	Koga3 = {
		-- 奥の門が開き、コンガとハヤテの声で伊賀の主力が戻ると分かった所から。伊賀2（同じ城で、外から攻められる側）の曲に替え、
		-- 急ぐ場面に入ったと分からせる。令の段では替えない（着いてから討つまでが短い）
		Honmaru = { kyoku = "Iga2Shin" },
	},
}

Bgm.battleByDan = battleByDan

-- 段 danId の番に流す曲の行。hyo はステージの段ごとの曲（battleByDan の 1 つ。無ければ nil）、narabi は段の ID の並び。
-- danId までに書いた行のうち一番後ろを返す（途中参加でも同じ曲になる）。まだ無ければ nil（ステージの曲）。
-- 段が分からない時（空の文字列 = 決着の後、並びに無い ID）は、前の値 mae のまま
function Bgm.danKyokuOf(hyo: { [string]: DanKyoku }?, narabi: { string }, danId: unknown, mae: DanKyoku?): DanKyoku?
	if not hyo then
		return nil
	end
	local kyoku: DanKyoku? = nil
	for _, id in narabi do
		kyoku = hyo[id] or kyoku
		if id == danId then
			return kyoku
		end
	end
	return mae
end

-- 出撃したステージの ID を置く workspace の Attribute。サーバーの StageService が、出撃のフェーズに変える前に書く
-- （窓口の Shutsugeki でステージを渡したときは、PartyState の stage が出撃したステージと違うことがあるため）
Bgm.STAGE_ATTRIBUTE = "ShutsugekiStage"

-- stage（出撃したステージ。無ければ PartyState の stage。段で替わる曲は、その行の kyoku）で流す戦闘の曲
function Bgm.battleOf(stage: string?): Definition
	return (if stage then battleByStage[stage] else nil) or definitions.Battle
end

-- 場面 scene の曲の音量。戦闘の曲だけは、出撃したステージ stage の値（Config.luau の Bgm 節の BattleByStage）があればそれを使う。
-- 曲の無い場面は 0
function Bgm.volumeOf(scene: string, stage: string?): number
	local section = Config.Bgm
	local jibun = if scene == "Battle" and stage then section.BattleByStage[stage] else nil
	return jibun or section.Volume[scene] or 0
end

-- 決着の演出のジングル（#126）。曲と同じく APM Music の素材。題名とタグから選んだ。まだ誰も聞いていない
local jingles: { [string]: Definition } = {
	Victory = apmMusic(9047072748, "Japanese Tradition Sting 1", "APM Music", "", 8),
	Defeat = apmMusic(9040233517, "Sad Orchestral Transition 05", "APM Music", "", 7),
}

Bgm.jingles = jingles

function Bgm.jingleOf(victory: boolean): Definition
	return if victory then jingles.Victory else jingles.Defeat
end

function Bgm.get(scene: string): Definition?
	return definitions[scene]
end

-- 本人の画面で流す場面を返す。nil なら今の曲を続ける。
-- phase は PartyState のフェーズ（届く前は nil）。
-- waiting は本人がロビーで待っているか（出撃中に入った人と、パーティーにいない人）。
-- victory は最後に届いた StageResult の勝敗（届いていなければ nil）。
-- サーバーはリザルトのフェーズの PartyState を StageResult より先に送るので、
-- 勝敗が届くまでは前の曲（終了のイベントシーンか戦闘の曲）を続ける。
-- kaiwa は決着の演出の中の会話の間に流す場面（Ketchaku.kaiwaBgmSceneOf。#126 の PM判断 2026-11-10 10:58）。無ければ決着の演出は無音。
-- イベントシーンのフェーズでも、kaiwa があればイベントシーンの曲の代わりに流す（sentoBgm のシーン。伊賀4 の孫市を倒した後）
function Bgm.sceneFor(phase: RemoteSchema.Phase?, waiting: boolean, victory: boolean?, kaiwa: Scene?): SceneOrSilence?
	if waiting or phase == nil or phase == "Lobby" then
		return "Lobby"
	elseif phase == "EventScene" then
		return kaiwa or "EventScene"
	elseif phase == "Battle" then
		return "Battle"
	elseif phase == "Ketchaku" then
		return kaiwa or "Ketchaku"
	elseif victory == nil then
		return nil
	end
	return if victory then "Victory" else "Defeat"
end

return Bgm
