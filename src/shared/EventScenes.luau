--!strict
-- イベントシーンの定義表。ID と台本（カメラ、役者の出し入れと移動、台詞、待ち）を持つ。
-- ステージの前後にどのシーンを流すかは Stages.luau の eventScenes にある。
-- 長さが過ぎるか、シーンを見ている出撃メンバー全員がスキップを押すと、サーバーが次のフェーズへ進める。
-- 試験用のシーン（shiken）はストーリーのステージに登録せず、窓口の StartEventScene で流す。
-- Roblox の API は使わない。
--
-- 台本は手順を順に並べる。手順の始まる時刻は schedule が決め、全クライアントが同じ時刻に同じ手順を始める。
--
-- | 手順 | 中身 | 次の手順を待たせる秒数 |
-- |---|---|---|
-- | Camera | 目印のショット（shot）へカメラを動かす。time 秒かけて動かし、省くと切り替える。fov（度）で画角を決め（省くといつもの画角）、noru に置物の名前を書くと、その置物（船）に据えて一緒に動かす（#687。目印は置物が元の所にある時の位置で置く） | 0 |
-- | Appear | 役者（yakusha）を目印の立ち位置に出す。x・z（立ち位置から見て右・前のスタッド）でずらし、muki（度。左回り）で回し、taoreta を true にすると仰向けに倒れた姿で出す（#590）。sude を true にすると手の武器を消す（#687）。hata にクランを書くと背にその紋の幟を立て、motsu に武器のモデルの名前を書くと左手に持たせる（#699） | 0 |
-- | Exit | 役者を下げる。kemuri を true にすると、煙に消える（#590） | 0 |
-- | Move | 役者を、立ち位置から見て右へ x・前へ z スタッドの位置へ time 秒で歩かせる。hashiru を true にすると走る（#590）。mei を書くと、歩きのモーションの代わりに芝居の動きを流す（#687。距離と秒は動きの表とそろえる） | 0 |
-- | Shibai | 役者に芝居の動き mei（Ugoki.luau の SHIBAI）を流す。動きの長さが過ぎると待機の構えへ戻るので、次の動きまで残す姿は長めに書くか、くり返す動きにする（#687） | 0 |
-- | Muku | 役者を、立ち位置の向きから左へ muki 度の向きへ、time 秒でその場で回す（#687） | 0 |
-- | Okiru | 倒れた姿で出した役者を、time 秒で起き上がらせる（#590） | 0 |
-- | MeHikari | 役者の両目を time 秒だけ赤く光らせる（#590）。bai で玉の大きさを変える（顔の寄りでは小さくする。#687）。人物ごとの目の位置と片目だけの人物は Config.luau の EventSceneDogu 節の MeIchi（#701） | 0 |
-- | Tsukamu | 役者が相手（aite）の手を取る。二人の近い側の腕を time 秒で互いの間へ伸ばし、どちらかが下がるまで続ける（#590） | 0 |
-- | UdeOrosu | 役者が右腕（武器の手）を time 秒で体の横へ下ろし、下がるまで続ける。構えの武器が顔に重なる人物の顔を見せる（#611） | 0 |
-- | Serifu | 会話窓に話者（speaker）・表情（hyojo）・文（text。出す文は hyojiOf が今の言語の表から引く） | 文を送るまで（Serifu.lineTime。どの言語でも台本の文の長さ）。time を書くとその秒数。tojiru を true にすると、済んだ時に会話窓を閉じる（#687） |
-- | Wait | 待つ。sento を true にすると、戦闘の画面で流す開始の会話（KaishiKaiwa.luau の Sento）でも同じ秒数を空ける | time |
-- | Narukami | 鷹ナルカミを役者（yakusha）の腕に止める（dousa = Tomaru）か、太陽の方へ飛び立たせる（Tobitatsu）。#184 | 0 |
-- | Kuzusu | 区画の置物（mono。橋など）を爆発と一緒に time 秒で落とす。待機中に戻るまで落ちたまま（#660） | 0 |
-- | Hakobu | 区画の置物（mono。船など）を東へ x・南へ z、time 秒で動かす。kasoku 秒で動き出し、後は同じ速さ（省くと終わりまで速くなり続ける）。time を省くとすぐ移す（#671・#687） | 0 |
-- | Oto | 効果音 oto（Sounds.luau の名前）を鳴らす。onryo で音量を決める（省くと Config.luau の値）。シーンを終えると止まる（#687） | 0 |
-- | Kyoku | 曲を time 秒で bai 倍（0〜1）へ絞る。シーンを終えると戻る（#687） | 0 |
-- | Anten | 画面の全面を time 秒で黒へ（暗転。#415）。シーンを終えるまで黒のまま。ake を true にすると、黒から time 秒で明ける（#701） | time |
--
-- - 役者の名前は、NPC はキャラクター ID、出撃したプレイヤーは出撃した順に Player1〜Player4（ADR 0006 の目印の名前）
-- - シーンの hei に役者の名前とクランを書くと、その役者は下忍の体（Genin<クラン>）で出る（#699）。何人でも、どのステージでも出せる
-- - 位置とカメラの向きは、区画の目印（<区画>.Mejirushi.EventScene.<シーン ID> の Camera と Yakusha）から引く
-- - 台本に出る役者のうち出撃した人数より後ろのプレイヤーは出さず、その台詞は会話窓に出さない
-- - 手順に shutsugeki・zaisen・taijo を置くと、出撃しているキャラクターと最終離脱した上忍（Joken）で流すかが決まる（#184）。
--   流さない手順は時刻にも数えない。サーバーが Joken を決めて PlayEventScene に添え、全クライアントが同じ順で進める
-- - shotBasho・yakushaBasho は、目印がまだ無いショットと役者を、指定の拠点のそばに出す（目印があれば目印が先。#184）
-- - yori を書いたシーンは、目印の無いショット（shotBasho）のカメラを、役者が画の高さの yori の割合（1/3 なら約 3 分の 1）に
--   写る距離まで、拠点の中心（役者の立ち位置）へ寄せる（#415 の side④。距離は yoriOf、値は Config.luau の EventSceneYori 節）。
--   省くと今までの引いたショット。目印のあるショットは変えない
-- - tsugi を書いたシーンは、終わった時（長さが過ぎたか全員がスキップした）に、同じフェーズのまま続けて tsugi のシーンを流す
--   （#415。伊賀4 の勝った後のシーン → エンディング。続けたシーンもスキップできる）

local Buki = require("./Buki")
local Config = require("./Config")
local Kamon = require("./Kamon")
local Karada = require("./Karada")
local Moji = require("./Moji")
local RemoteSchema = require("./RemoteSchema")
local Serifu = require("./Serifu")

export type StepKind =
	"Camera"
	| "Appear"
	| "Exit"
	| "Move"
	| "Serifu"
	| "Wait"
	| "Narukami"
	| "Anten"
	| "Okiru"
	| "MeHikari"
	| "Tsukamu"
	| "UdeOrosu"
	| "Kuzusu"
	| "Hakobu"
	| "Shibai"
	| "Muku"
	| "Oto"
	| "Kyoku"

export type Step = {
	kind: StepKind,
	-- Camera のショットの名前（目印の Camera の下のパーツの名前）
	shot: string?,
	-- Camera の画角（度。縦）
	fov: number?,
	-- Appear・Exit・Move・Okiru・MeHikari・Tsukamu・UdeOrosu・Shibai・Muku の役者の名前
	yakusha: string?,
	-- Move で歩く先と、Appear でずらす先。役者の立ち位置から見て右へ x、前へ z スタッド。Hakobu では、置物を東へ x、南へ z
	x: number?,
	z: number?,
	-- Appear・Muku で立ち位置の向きから左へ回す角度（度）
	muki: number?,
	-- Appear で、仰向けに倒れた姿で出すか（骨の体だけ。Okiru で起き上がる）
	taoreta: boolean?,
	-- Appear で、手の武器を消して出すか
	sude: boolean?,
	-- Appear で、背に立てる幟の紋のクランと、左手に持たせる物（Buki.luau のモデルの名前。#699）。どちらも次の Appear で書かなければ外れる
	hata: string?,
	motsu: string?,
	-- Exit で、煙に消えるか
	kemuri: boolean?,
	-- Move で、歩く代わりに走るか
	hashiru: boolean?,
	-- Shibai・Move で流す芝居の動きの名前（Ugoki.luau の SHIBAI）
	mei: string?,
	-- Tsukamu で手を取る相手の役者の名前
	aite: string?,
	-- Camera・Move・Okiru・Tsukamu・UdeOrosu にかける秒数、Wait で待つ秒数、Anten で黒になるまでの秒数、MeHikari で光る秒数、
	-- Kuzusu で落ちきるまでの秒数、Hakobu で動ききるまでの秒数、Muku で回る秒数、Serifu を出す秒数、Kyoku で絞る秒数
	time: number?,
	-- Serifu の話者（役者の名前）・表情・文
	speaker: string?,
	hyojo: RemoteSchema.Hyojo?,
	text: string?,
	-- Serifu で、出す秒数が過ぎたら会話窓を閉じるか
	tojiru: boolean?,
	-- Kuzusu で落とす・Hakobu で動かす置物の名前（区画のフォルダの中の Model か部品）
	mono: string?,
	-- Appear で、立ち位置の代わりに船の上に出す（#671。noru は船の置物の名前、za は立ち位置の番号。Fune.zaOf）。muki は船の
	-- 舳先からの向き。Hakobu で船を動かすと、乗せた役者も一緒に動く。Camera の noru は、カメラを据える置物の名前
	noru: string?,
	za: number?,
	-- Hakobu で動き出すまでの秒数
	kasoku: number?,
	-- Oto の効果音の名前と音量
	oto: string?,
	onryo: number?,
	-- Anten で、黒くする代わりに黒から明けるか
	ake: boolean?,
	-- Kyoku で曲に掛ける倍率（0〜1）、MeHikari の玉の大きさの倍率
	bai: number?,
	-- Narukami の動作
	dousa: ("Tomaru" | "Tobitatsu")?,
	-- 台本の ID（docs/story のシーンの表の行。EventScenes.spec が照合する）
	id: string?,
	-- このキャラクターで出撃している人がいるときだけ流す
	shutsugeki: string?,
	-- この上忍が最終離脱していないときだけ流す
	zaisen: string?,
	-- この上忍が最終離脱した後だけ流す
	taijo: string?,
	-- Wait で true なら、台本の間（ま）として、開始の会話を戦闘の画面で流すとき（Sento。KaishiKaiwa.planOf）にも空ける。
	-- 省いた Wait はカメラや役者の動きを待つだけなので、Sento では数えない
	sento: boolean?,
}

-- 手順を流すかを決める条件。サーバーが決めて PlayEventScene に添える
export type Joken = {
	-- 出撃しているキャラクター ID
	sortied: { [string]: boolean },
	-- 最終離脱した上忍のキャラクター ID
	taijo: { [string]: boolean },
}

export type EventScene = {
	id: string,
	-- 長さ（秒）。省くと台本の長さ（lengthOf）
	duration: number?,
	-- 試験用のシーンか
	shiken: boolean?,
	-- 戦闘画面のまま会話窓だけで流す会話か（決着の演出の中で流す。カメラと役者の手順は持てない。#126）
	senjo: boolean?,
	-- 台本。無ければ何も映さず、長さだけ流す
	steps: { Step }?,
	-- 目印の無いショットを映す拠点（ショットの名前から拠点 ID を引く）
	shotBasho: { [string]: string }?,
	-- 目印の無い役者を出す拠点（役者の名前から拠点 ID を引く）
	yakushaBasho: { [string]: string }?,
	-- このシーンが終わった時に、同じフェーズのまま続けて流すシーンの ID（#415）。省くと続けない
	tsugi: string?,
	-- 目印の無いショットで、役者が画の高さに占める割合（0 より大きく 1 より小さい。#415 の side④）。省くと寄せない
	yori: number?,
	-- 流す間、戦闘の曲を小さく続けるか（決着の演出の中の会話と同じ。Config.luau の Ketchaku 節の KaiwaBgm・KaiwaBgmRate）。
	-- 省くとイベントシーンの曲
	sentoBgm: boolean?,
	-- 役者の名札を出さないか（#687。話者の名前は会話窓に出る）
	nafudaNashi: boolean?,
	-- 最初のカットに切り替えるまで、画面を黒で隠すか（#687。省くと、出撃の暗転の後と、前のシーンが黒で終わった時だけ隠す）
	kuroHajime: boolean?,
	-- カメラのそばから弱い明かりを当てて、暗い空の下でも顔を読ませるか（#687。Config.luau の EventSceneDogu 節の Hojo）
	hojo: boolean?,
	-- 下忍の体で出す役者（役者の名前 → クラン。#699）。武器は下忍の刀、名札は無し。芝居の動きは Ugoki.SHIBAI の Genin<クラン> から引く
	hei: { [string]: string }?,
}

-- 寄せたショット（yoriOf）の、役者の立ち位置の中心からのカメラの水平の距離と、足元からのカメラの高さ・見る先の高さ・
-- カメラを地面から離す高さの下限（スタッド）
export type Yori = {
	kyori: number,
	takasa: number,
	miru: number,
	jimen: number,
}

-- 始める時刻（シーンの開始からの秒）を付けた手順
export type Scheduled = {
	step: Step,
	at: number,
}

local EventScenes = {}

-- 出撃したプレイヤーの役者の名前の頭
local PLAYER_PREFIX = "Player"
-- 台本の無いシーンの長さ（秒）
local DEFAULT_DURATION = 5

EventScenes.stepKinds = {
	"Camera",
	"Appear",
	"Exit",
	"Move",
	"Serifu",
	"Wait",
	"Narukami",
	"Anten",
	"Okiru",
	"MeHikari",
	"Tsukamu",
	"UdeOrosu",
	"Kuzusu",
	"Hakobu",
	"Shibai",
	"Muku",
	"Oto",
	"Kyoku",
} :: { StepKind }

-- 秒数（time）が要る、出ている役者の動作の手順（#590）
local SHIGUSA: { [string]: boolean } = { Okiru = true, MeHikari = true, Tsukamu = true, UdeOrosu = true, Muku = true }

local definitions: { [string]: EventScene } = {
	-- 伊賀第1ステージの開始（#184。本人の台本 docs/story/iga-1.md の S 行）。目印と蔵が置かれるまでカメラと役者は拠点のそばに出す
	Iga1Start = {
		id = "Iga1Start",
		shotBasho = { Honjin = "FumaHonjin", Fumoto = "Fumoto", IgaHonjin = "IgaHonjin" },
		yakushaBasho = { Aun = "FumaHonjin", Karma = "FumaHonjin", Hayate = "IgaHonjin" },
		steps = {
			{ kind = "Camera", shot = "Honjin" },
			{ kind = "Appear", yakusha = "Aun" },
			{ kind = "Appear", yakusha = "Karma" },
			{
				kind = "Serifu",
				id = "S01",
				speaker = "Karma",
				hyojo = "Tsujo",
				text = "アウン様、アトザ様のお許しはまだです。絵巻の件も噂にすぎません",
			},
			{
				kind = "Serifu",
				id = "S02",
				speaker = "Aun",
				hyojo = "Ikari",
				text = "兄者に言えば止められる。滅びの術の絵巻だぞ、伊賀が奪ったに決まってる！",
			},
			{
				kind = "Serifu",
				id = "S04",
				speaker = "Aun",
				hyojo = "Ikari",
				text = "全軍、峠を下りろ！ 伊賀の拠点を落とし絵巻を探せ！",
			},
			{ kind = "Camera", shot = "Fumoto", time = 1.2 },
			-- 原稿の「(2s ウェイト)」。Sento（戦闘の画面で流す通常出撃）でも S04 を出しきってから同じ秒数を空ける
			-- （sento。KaishiKaiwa.planOf。#184 の PM判断 2026-11-12 17:51）
			{ kind = "Wait", time = Config.Kaishi.Iga1ShingunMachi, sento = true },
			{ kind = "Camera", shot = "IgaHonjin" },
			{ kind = "Appear", yakusha = "Hayate" },
			{ kind = "Narukami", yakusha = "Hayate", dousa = "Tomaru" },
			{
				kind = "Serifu",
				id = "S05",
				speaker = "Hayate",
				hyojo = "Odoroki",
				text = "風魔が攻めてきている...？ バカな...！ 何の利がある",
			},
			{
				kind = "Serifu",
				id = "S06",
				speaker = "Aun",
				hyojo = "Ikari",
				text = "聞け、伊賀の者ども！ 風魔の絵巻を返しやがれ！",
			},
			-- 前の版の S03・S12・S13 と、出撃したキャラクターの言葉（S07〜S10）は、本人の最新の原稿（#184 の PM判断
			-- 2026-11-12 17:51）に無いので外した（ID は詰めていない）
			{
				kind = "Serifu",
				id = "S11",
				speaker = "Hayate",
				hyojo = "Ikari",
				text = "なにを血迷ったことを...言いがかりだ！ そんなものは知らん！",
			},
		},
	},
	-- 伊賀第1ステージの勝利（敵本陣の陥落かアトザの撃破。#184。台本の E 行）。決着の演出の中で、勝敗の表示の前に戦闘画面と
	-- 通常のカメラのまま会話窓で流す（#184 の PM判断 2026-11-10 の 2。Stages.luau の kachiKaiwa と Ketchaku.luau）。
	-- E01 がアトザのやられ・退却の一言で、冒頭に 1 回だけ出る。出撃したキャラクターの差し込み（旧 E04〜E07）は、本人の確定原稿
	-- （#184 の PM判断 2026-11-11）に無いので外した。E02 は最新の原稿（PM判断 2026-11-12 17:51）で E02 と E09 の 2 行に分かれ、計 5 行
	Iga1Victory = {
		id = "Iga1Victory",
		senjo = true,
		steps = {
			{
				kind = "Serifu",
				id = "E01",
				speaker = "Atoza",
				hyojo = "Kumon",
				text = "ここまでか…。全軍、峠の向こうまで引け！",
			},
			{
				kind = "Serifu",
				id = "E02",
				speaker = "Hayate",
				hyojo = "Tsujo",
				text = "みな、追うな。これ以上の戦は無用！",
			},
			-- 前の版の E02 の後ろ半分。最新の原稿で別の行になった（ID は足した順で、流す順は並びの順）
			{
				kind = "Serifu",
				id = "E09",
				speaker = "Hayate",
				hyojo = "Tsujo",
				text = "...風魔の首領、伊賀は絵巻を奪っていない",
			},
			{
				kind = "Serifu",
				id = "E03",
				speaker = "Atoza",
				hyojo = "Tsujo",
				text = "だろうな。弟の不始末の借りは、いずれ返す",
			},
			{
				kind = "Serifu",
				id = "E08",
				speaker = "Hayate",
				hyojo = "Tsujo",
				text = "奪った者は別にいる。ナルカミ、飛べ",
			},
		},
	},
	-- 伊賀第1ステージの敗北（味方本陣の陥落かハヤテの撃破。#184。台本の L 行）。アウンの生死で次の言葉が分かれる
	Iga1Defeat = {
		id = "Iga1Defeat",
		shotBasho = { IgaHonjin = "IgaHonjin" },
		yakushaBasho = { Hayate = "IgaHonjin", Aun = "IgaHonjin", Atoza = "IgaHonjin" },
		steps = {
			{ kind = "Camera", shot = "IgaHonjin" },
			{ kind = "Appear", yakusha = "Hayate" },
			{
				kind = "Serifu",
				id = "L01",
				speaker = "Hayate",
				hyojo = "Kumon",
				text = "無念…。皆、里まで退け…",
			},
			{ kind = "Appear", yakusha = "Aun", zaisen = "Aun" },
			{
				kind = "Serifu",
				id = "L02",
				zaisen = "Aun",
				speaker = "Aun",
				hyojo = "Ikari",
				text = "絵巻がねえ…？ そんなはずがあるか！",
			},
			{ kind = "Appear", yakusha = "Atoza", taijo = "Aun" },
			{
				kind = "Serifu",
				id = "L03",
				taijo = "Aun",
				speaker = "Atoza",
				hyojo = "Tsujo",
				text = "伊賀は無実だ。勝っても絵巻は戻らん。…帰るぞ",
			},
			{ kind = "Wait", time = 1.5 },
		},
	},
	-- 伊賀第4ステージの勝利の会話（#415。孫市を倒した時）。決着の演出の中で、勝敗の表示の前に戦闘画面のまま流す
	-- （Stages.luau の kachiKaiwa。伊賀1 の Iga1Victory と同じ形）。文は docs/map/iga-4.md の原稿（#415 の本文の文）
	Iga4KachiKaiwa = {
		id = "Iga4KachiKaiwa",
		senjo = true,
		steps = {
			{
				kind = "Serifu",
				id = "K01",
				speaker = "KariMagoichi",
				hyojo = "Tsujo",
				text = "…どうやら、てめえらの言うことがホントだったみてえだな",
			},
			{
				kind = "Serifu",
				id = "K02",
				speaker = "KariMagoichi",
				hyojo = "Tsujo",
				text = "…チッ、絵巻取り返すまでだ。鉄砲、貸してやるよ",
			},
		},
	},
	-- 伊賀第4ステージの勝った後のシーン（#415。戦場の外で会話と演出だけ。Stages.luau の victory）。孫市とアトザが話して、
	-- 「風魔が攻めてくる」は狐白の流言だったと分かる → 祭壇へ戻ると結がいない。狐白が結を伊賀の絵巻ごと連れ去った。
	-- 戦いの最中には起きないので、プレイヤーが守れなかった失敗にはしない（本人 2026-12-07）。目印はまだ無いので、カメラと
	-- 役者は拠点のそば（shotBasho・yakushaBasho）。終わるとエンディング（tsugi）を続けて流す。文は docs/map/iga-4.md の原稿
	Iga4Kachi = {
		id = "Iga4Kachi",
		shotBasho = { Honjin = "SaikaHonjin", Saidan = "Saidan" },
		yakushaBasho = {
			KariMagoichi = "SaikaHonjin",
			Atoza = "SaikaHonjin",
			KariGanziRen = "Saidan",
			KariRei = "Saidan",
		},
		tsugi = "Iga4Ending",
		-- 孫市を倒した後の会話は、伊賀1 の勝利の会話と同じく戦闘の曲を小さく続ける（本人 2026-12-17。エンディングはそのまま）
		sentoBgm = true,
		-- 役者が画の高さの約 3 分の 1 に写るまで寄せる（#415 の side④）
		yori = 1 / 3,
		steps = {
			{ kind = "Camera", shot = "Honjin" },
			{ kind = "Appear", yakusha = "KariMagoichi" },
			{ kind = "Appear", yakusha = "Atoza" },
			{ kind = "Wait", time = 1 },
			{
				kind = "Serifu",
				id = "K01",
				speaker = "KariMagoichi",
				hyojo = "Kumon",
				text = "風魔が攻めてくるってのは、狐白のガセだったのかよ",
			},
			{
				kind = "Serifu",
				id = "K02",
				speaker = "Atoza",
				hyojo = "Tsujo",
				text = "そうだ。我らも狐白…いや、狐白に扮した何者かに絵巻を奪われたのだ",
			},
			{ kind = "Exit", yakusha = "KariMagoichi" },
			{ kind = "Exit", yakusha = "Atoza" },
			{ kind = "Camera", shot = "Saidan" },
			{ kind = "Appear", yakusha = "KariGanziRen" },
			{ kind = "Appear", yakusha = "KariRei" },
			{ kind = "Wait", time = 1 },
			{
				kind = "Serifu",
				id = "K03",
				speaker = "KariRei",
				hyojo = "Odoroki",
				text = "結…？ 結がいないわ！",
			},
			{
				kind = "Serifu",
				id = "K04",
				speaker = "KariGanziRen",
				hyojo = "Ikari",
				text = "狐白め…結を、伊賀の絵巻ごと連れ去ったか",
			},
			{
				kind = "Serifu",
				id = "K05",
				speaker = "Atoza",
				hyojo = "Kumon",
				text = "連合を雑賀へ呼べば、絵巻を持った結も付いてくる。…初めから、それが狙いか",
			},
		},
	},
	-- 伊賀第4ステージのエンディング（#415。勝った後のシーンに続けて流す）。風魔（伊賀1 で盗まれた）・甲賀（伊賀3）・雑賀
	-- （9 段）・伊賀（勝った後）の 4 巻が狐白にそろい、「滅びの術」を開く気配で幕。岩爺「結…」で暗転。裏ステージは開かない
	-- （次の解放は出さない。Stages.luau の next は無いまま）。狐白は東の山（狐白の陣）のそばに出す
	Iga4Ending = {
		id = "Iga4Ending",
		shotBasho = { Higashi = "KohakuJin", Saidan = "Saidan" },
		yakushaBasho = { KariKohakuSai = "KohakuJin", KariGanziRen = "Saidan" },
		yori = 1 / 3,
		steps = {
			{ kind = "Camera", shot = "Higashi" },
			{ kind = "Appear", yakusha = "KariKohakuSai" },
			{ kind = "Wait", time = 1.5 },
			{
				kind = "Serifu",
				id = "N01",
				speaker = "KariKohakuSai",
				hyojo = "Tsujo",
				text = "…風魔、甲賀、雑賀、伊賀。四つの絵巻がそろった。これで滅びの術を使うことができる",
			},
			{
				kind = "Serifu",
				id = "N02",
				speaker = "KariKohakuSai",
				hyojo = "Tsujo",
				text = "これで根の国の天下というわけだ…",
			},
			{ kind = "Wait", time = 2 },
			{ kind = "Exit", yakusha = "KariKohakuSai" },
			{ kind = "Camera", shot = "Saidan" },
			{ kind = "Appear", yakusha = "KariGanziRen" },
			{ kind = "Wait", time = 1 },
			{
				kind = "Serifu",
				id = "N03",
				speaker = "KariGanziRen",
				hyojo = "Kumon",
				text = "結…狐白…",
			},
			{ kind = "Anten", time = 2.5 },
			{ kind = "Wait", time = 1.5 },
		},
	},
	-- 甲賀第1ステージの勝った後のシーン（#590。文は親 #585 の「台詞」の表のまま。Stages.luau の victory）。奥の砦で倒れた狐白に
	-- 咲耶が駆け寄る → 狐白の目が赤く光って起き上がり、咲耶の手をつかんで二人とも煙に消える → 残った於兎とコンガ。
	-- 目印は無いので、カメラと役者は奥の砦のそば。立ち位置は出る順に画面の左から 7 スタッドおき（EventSceneService）なので、
	-- Appear の x・z で寄せる（役者の右 = 画面の左）。画面の左から、コンガ・於兎・狐白・咲耶
	Koga1Kachi = {
		id = "Koga1Kachi",
		shotBasho = { Toride = "OkuToride" },
		yakushaBasho = {
			KariKongaKo = "OkuToride",
			KariOtoKo = "OkuToride",
			KariKohakuKo = "OkuToride",
			KariSakuyaKo = "OkuToride",
		},
		sentoBgm = true,
		yori = 1 / 3,
		steps = {
			{ kind = "Camera", shot = "Toride" },
			{ kind = "Appear", yakusha = "KariKongaKo", x = -2, z = -2, muki = 35 },
			{ kind = "Appear", yakusha = "KariOtoKo", x = 1.5, z = -0.5, muki = 35 },
			-- 於兎の構えは巻物を顔の前に立てるので、下ろして表情を見せる
			{ kind = "UdeOrosu", yakusha = "KariOtoKo" },
			{ kind = "Appear", yakusha = "KariKohakuKo", x = 3, muki = 90, taoreta = true },
			{ kind = "Appear", yakusha = "KariSakuyaKo", x = -6, muki = -90 },
			{ kind = "Wait", time = 0.8 },
			{ kind = "Move", yakusha = "KariSakuyaKo", x = 0, z = 12, time = 1, hashiru = true },
			{ kind = "Wait", time = 1 },
			{
				kind = "Serifu",
				id = "K01",
				speaker = "KariSakuyaKo",
				hyojo = "Odoroki",
				text = "狐白！ しっかりして！",
			},
			{ kind = "MeHikari", yakusha = "KariKohakuKo", time = 4 },
			{ kind = "Wait", time = 0.8 },
			{
				kind = "Serifu",
				id = "K02",
				speaker = "KariKohakuKo",
				hyojo = "Tsujo",
				text = "…かかったわね",
			},
			{ kind = "Okiru", yakusha = "KariKohakuKo", time = 0.7 },
			{ kind = "Wait", time = 0.7 },
			{ kind = "Move", yakusha = "KariKohakuKo", x = 0, z = 0.9, time = 0.25, hashiru = true },
			{ kind = "Tsukamu", yakusha = "KariKohakuKo", aite = "KariSakuyaKo", time = 0.25 },
			{ kind = "Wait", time = 1 },
			{ kind = "Exit", yakusha = "KariKohakuKo", kemuri = true },
			{ kind = "Exit", yakusha = "KariSakuyaKo", kemuri = true },
			{ kind = "Wait", time = 1 },
			{
				kind = "Serifu",
				id = "K03",
				speaker = "KariOtoKo",
				hyojo = "Odoroki",
				text = "咲耶！？ うそ…",
			},
			{
				kind = "Serifu",
				id = "K04",
				speaker = "KariKongaKo",
				hyojo = "Kumon",
				text = "…頭領に知らせなきゃ。急ごう",
			},
			{ kind = "Wait", time = 0.5 },
		},
	},
	-- 甲賀2「岩爺の追撃」の勝った後のシーン（#671・#687。文と流れは親 #656 の「勝った後のシーン」）。橋は 4 段で落ちたまま。皆を乗せた
	-- 船が岸を離れ、岩爺が追手の前に残る。操られた咲耶へ手を差し出した所で、後ろから狐白に捕まる。船から見る岸には、もう誰もいない。
	-- 船の者には、捕まる所は見えていない（味方に「捕まった」と言わせない）。位置とカメラは配置の目印（Haichi.luau の Koga2 の
	-- eventScene）、体の動きは芝居の表（Ugoki.luau の SHIBAI。キーは hito_shibai.py）
	Koga2Kachi = {
		id = "Koga2Kachi",
		sentoBgm = true,
		nafudaNashi = true,
		kuroHajime = true,
		hojo = true,
		steps = {
			-- 1. 船の上のコンガの肩越しに、岸の岩爺。手を振り下ろして、先へ行かせる
			{ kind = "Hakobu", mono = "Fune", x = 50, z = 16 },
			{ kind = "Camera", shot = "Funade", noru = "Fune", fov = 24 },
			{ kind = "Appear", yakusha = "KariKongaKo", noru = "Fune", za = 1, muki = 134 },
			{ kind = "Appear", yakusha = "KariOtoKo", noru = "Fune", za = 4, muki = 134 },
			{ kind = "Appear", yakusha = "KariUkaKo", noru = "Fune", za = 3, muki = 134 },
			{ kind = "Appear", yakusha = "KariGanziKo", muki = -135 },
			{ kind = "Shibai", yakusha = "KariKongaKo", mei = "Kogu" },
			{ kind = "Shibai", yakusha = "KariOtoKo", mei = "Miru" },
			{ kind = "Shibai", yakusha = "KariUkaKo", mei = "Miru" },
			{ kind = "Shibai", yakusha = "KariGanziKo", mei = "Okuru" },
			{ kind = "Oto", oto = "NiwaMizu", onryo = 0.3 },
			{ kind = "Hakobu", mono = "Fune", x = 14, z = 1, time = 6, kasoku = 1 },
			{ kind = "Wait", time = 4 },
			-- 2. うなずく岩爺。後ろに足音がして、追手へ向き直る
			{ kind = "Camera", shot = "Miokuru", fov = 46 },
			{ kind = "Shibai", yakusha = "KariGanziKo", mei = "Unazuku" },
			{ kind = "Appear", yakusha = "KariNeJin1" },
			{ kind = "Appear", yakusha = "KariNeJin2" },
			{ kind = "Appear", yakusha = "KariNeJin3" },
			{ kind = "Wait", time = 1.5 },
			{ kind = "Oto", oto = "AshiKakekomi" },
			{ kind = "Move", yakusha = "KariNeJin1", x = 0, z = 21.5, time = 1.35, hashiru = true },
			{ kind = "Move", yakusha = "KariNeJin2", x = 0, z = 22, time = 1.5, hashiru = true },
			{ kind = "Move", yakusha = "KariNeJin3", x = 0, z = 21.5, time = 1.65, hashiru = true },
			{ kind = "Wait", time = 0.6 },
			{ kind = "Muku", yakusha = "KariGanziKo", muki = 0, time = 0.9 },
			{ kind = "Wait", time = 0.75 },
			{ kind = "Shibai", yakusha = "KariNeJin1", mei = "Tomaru" },
			{ kind = "Wait", time = 0.15 },
			{ kind = "Shibai", yakusha = "KariNeJin2", mei = "Tomaru" },
			{ kind = "Wait", time = 0.15 },
			{ kind = "Shibai", yakusha = "KariNeJin3", mei = "Tomaru" },
			-- 咲耶は、岩爺の背に隠れる所へ先に出しておく。画角へ入ったばかりの体は、0.2 秒ほど粗い形で描かれる
			{ kind = "Appear", yakusha = "KariSakuyaNe", x = 4.4 },
			{ kind = "Shibai", yakusha = "KariSakuyaNe", mei = "Matsu" },
			{ kind = "Wait", time = 0.85 },
			-- 3. 追手が刀を下げて道を開け、奥から咲耶が一人で歩いてくる
			{ kind = "Camera", shot = "Michi", fov = 32 },
			{ kind = "Shibai", yakusha = "KariGanziKo", mei = "Mukau" },
			{ kind = "Appear", yakusha = "KariSakuyaNe" },
			{ kind = "Move", yakusha = "KariSakuyaNe", x = 0, z = 9.82, time = 5.4, mei = "Aruku" },
			{ kind = "Camera", shot = "MichiYoru", fov = 32, time = 3.2 },
			{ kind = "Kyoku", bai = 0.3, time = 1.6 },
			{ kind = "Wait", time = 0.5 },
			{ kind = "Shibai", yakusha = "KariNeJin2", mei = "Akeru" },
			{ kind = "Muku", yakusha = "KariNeJin2", muki = 100, time = 0.8 },
			{ kind = "Oto", oto = "KatanaSageru" },
			-- 咲耶の足は 0.6 秒ごとに着く
			{ kind = "Wait", time = 0.1 },
			{ kind = "Oto", oto = "AshiShizuka1", onryo = 0.02 },
			{ kind = "Wait", time = 0.05 },
			{ kind = "Shibai", yakusha = "KariNeJin1", mei = "Akeru" },
			{ kind = "Wait", time = 0.15 },
			{ kind = "Shibai", yakusha = "KariNeJin3", mei = "Akeru" },
			{ kind = "Wait", time = 0.4 },
			{ kind = "Oto", oto = "AshiShizuka2", onryo = 0.02 },
			{ kind = "Wait", time = 0.6 },
			{ kind = "Oto", oto = "AshiShizuka1", onryo = 0.025 },
			{ kind = "Wait", time = 0.6 },
			{ kind = "Oto", oto = "AshiShizuka2", onryo = 0.03 },
			{ kind = "Wait", time = 0.6 },
			{ kind = "Oto", oto = "AshiShizuka1", onryo = 0.035 },
			{ kind = "Wait", time = 0.2 },
			-- 4. 頭を垂れて歩く咲耶
			{ kind = "Camera", shot = "Ayumi", fov = 46 },
			{ kind = "Camera", shot = "AyumiYoru", fov = 46, time = 1.8 },
			{ kind = "Wait", time = 0.4 },
			{ kind = "Oto", oto = "AshiShizuka2", onryo = 0.045 },
			{ kind = "Wait", time = 0.6 },
			{ kind = "Oto", oto = "AshiShizuka1", onryo = 0.045 },
			{ kind = "Wait", time = 0.6 },
			{ kind = "Oto", oto = "AshiShizuka2", onryo = 0.045 },
			{ kind = "Wait", time = 0.2 },
			-- 5. 岩爺が気づき、構えを解く
			{ kind = "Camera", shot = "GanziKao", fov = 44 },
			{ kind = "Shibai", yakusha = "KariGanziKo", mei = "Kizuku" },
			{ kind = "Wait", time = 0.4 },
			{ kind = "Oto", oto = "AshiShizuka1", onryo = 0.035 },
			{ kind = "Wait", time = 1.5 },
			-- 6. 手を差し出す
			{ kind = "Camera", shot = "Te", fov = 42 },
			-- この先の 2 カットの右端に半分だけ写る追手を、画の外にいる間に下げる
			{ kind = "Exit", yakusha = "KariNeJin1" },
			{ kind = "Exit", yakusha = "KariNeJin2" },
			{ kind = "Shibai", yakusha = "KariGanziKo", mei = "Sashidasu" },
			{ kind = "Wait", time = 0.4 },
			{
				kind = "Serifu",
				id = "K01",
				speaker = "KariGanziKo",
				hyojo = "Tsujo",
				text = "咲耶。わしじゃ。帰ろう",
				time = 3.2,
				tojiru = true,
			},
			-- 7. 咲耶の顔だけが上がる
			{ kind = "Camera", shot = "SakuyaKao", fov = 44 },
			{ kind = "Shibai", yakusha = "KariSakuyaNe", mei = "Miageru" },
			{ kind = "Wait", time = 0.8 },
			-- 狐白は、カメラの後ろへ先に出しておく。次のカットの頭で出すと、1 コマだけ待機の姿が写る
			{ kind = "Appear", yakusha = "KariKohakuNe", sude = true },
			{ kind = "Shibai", yakusha = "KariKohakuNe", mei = "Matsu" },
			{
				kind = "Serifu",
				id = "K02",
				speaker = "KariSakuyaNe",
				hyojo = "Tsujo",
				text = "…",
				time = 1.3,
				tojiru = true,
			},
			-- 8. もう少し伸ばした手が止まる。背の右手を、後ろから狐白がつかんでいる
			{ kind = "Camera", shot = "Tomaru", fov = 41 },
			{ kind = "Shibai", yakusha = "KariGanziKo", mei = "Tomaru" },
			{ kind = "Shibai", yakusha = "KariKohakuNe", mei = "Tsukamu" },
			{ kind = "Kyoku", bai = 0, time = 0.9 },
			{ kind = "Wait", time = 1.15 },
			{ kind = "Oto", oto = "UdeTsukamu" },
			{ kind = "Wait", time = 1.45 },
			-- 9. 肩の後ろに狐の面
			{ kind = "Camera", shot = "Tsukamaru", fov = 46 },
			{ kind = "Shibai", yakusha = "KariGanziKo", mei = "Ukagau" },
			{ kind = "Shibai", yakusha = "KariKohakuNe", mei = "Nozoku" },
			{ kind = "Wait", time = 0.9 },
			{ kind = "Oto", oto = "KyotekiDeru", onryo = 0.5 },
			{ kind = "Wait", time = 0.4 },
			{ kind = "MeHikari", yakusha = "KariKohakuNe", time = 2.4, bai = 0.5 },
			{
				kind = "Serifu",
				id = "K03",
				speaker = "KariKohakuNe",
				hyojo = "Tsujo",
				text = "…つかまえた",
				time = 1.8,
				tojiru = true,
			},
			{ kind = "Exit", yakusha = "KariGanziKo", kemuri = true },
			{ kind = "Exit", yakusha = "KariKohakuNe", kemuri = true },
			{ kind = "Exit", yakusha = "KariSakuyaNe", kemuri = true },
			{ kind = "Exit", yakusha = "KariNeJin3" },
			{ kind = "Wait", time = 0.55 },
			-- 10. 始めと同じ船の上。岸には誰もいない。コンガが岸へ叫ぶ
			{ kind = "Camera", shot = "Funade", noru = "Fune", fov = 24 },
			{ kind = "Hakobu", mono = "Fune", x = 25, z = 1, time = 15.4, kasoku = 0 },
			{ kind = "Shibai", yakusha = "KariKongaKo", mei = "Tomeru" },
			{ kind = "Wait", time = 1.5 },
			{
				kind = "Serifu",
				id = "K04",
				speaker = "KariKongaKo",
				hyojo = "Kumon",
				text = "頭領！！ 頭領〜〜〜！",
				time = 2.4,
				tojiru = true,
			},
			{ kind = "Wait", time = 0.3 },
			-- 11. コンガの声が落ちる
			{ kind = "Camera", shot = "Fune", noru = "Fune", fov = 42 },
			{ kind = "Shibai", yakusha = "KariKongaKo", mei = "Unadareru" },
			{ kind = "Wait", time = 0.5 },
			{
				kind = "Serifu",
				id = "K05",
				speaker = "KariKongaKo",
				hyojo = "Kumon",
				text = "誰ひとり欠けるなって言ったのは頭領なのに、その頭領がいなくなっちゃ…だめでしょ…",
				time = 5.6,
			},
			{ kind = "Shibai", yakusha = "KariOtoKo", mei = "Fuseru" },
			{ kind = "Wait", time = 0.4 },
			{ kind = "Shibai", yakusha = "KariUkaKo", mei = "Fuseru" },
			{ kind = "Wait", time = 1.8 },
			{ kind = "Anten", time = 1.2 },
		},
	},
	-- 甲賀3の始まりのシーン（#701）。読ませるのは「岩爺と咲耶が帰ってきた」「2 人の様子がおかしい」「それでも 3 人は付いていく」の 3 つ。
	-- 咲耶は一度も顔を上げず、岩爺は一度も 3 人の顔を見ない（赤く光る目は、画を見ている人だけが知る）
	Koga3Start = {
		id = "Koga3Start",
		nafudaNashi = true,
		kuroHajime = true,
		hojo = true,
		steps = {
			-- 1. 夕暮れの甲賀の陣。道の先を見続けるコンガと、篝火のそばでうつむく於兎と宇迦
			{ kind = "Camera", shot = "Machi", fov = 40 },
			{ kind = "Appear", yakusha = "KariKongaKo", x = -37.5, z = 4.4, muki = -136, sude = true },
			{ kind = "Appear", yakusha = "KariOtoKo", x = -43, z = 2, muki = -75, sude = true },
			{ kind = "Appear", yakusha = "KariUkaKo", x = -41.7, z = 2.3, muki = -110, sude = true },
			{ kind = "Appear", yakusha = "KariGanziKo", x = -1, z = -50, sude = true },
			{ kind = "Appear", yakusha = "KariSakuyaKo", x = -0.1, z = -51.75, sude = true },
			-- 岩爺と咲耶は、切り通しの奥で手をつないだ姿にしておく（次のカットの頭で構えから移る所を見せない）
			{ kind = "Shibai", yakusha = "KariGanziKo", mei = "TeHikuTomaru" },
			{ kind = "Shibai", yakusha = "KariSakuyaKo", mei = "TeHikareruTomaru" },
			{ kind = "Shibai", yakusha = "KariKongaKo", mei = "MichiMiru" },
			{ kind = "Shibai", yakusha = "KariOtoKo", mei = "HiSoba" },
			{ kind = "Shibai", yakusha = "KariUkaKo", mei = "HiSoba" },
			{ kind = "Camera", shot = "MachiYoru", fov = 40, time = 3.8 },
			{ kind = "Wait", time = 3.8 },
			-- 2. 道の先に、影がふたつ。岩爺が咲耶の手を引いて歩いてくる（1 歩 0.48 秒。距離と秒は TeHiku・TeHikareru の歩数とそろえる）
			{ kind = "Camera", shot = "Michi", fov = 24 },
			{ kind = "Move", yakusha = "KariGanziKo", x = 0, z = 9, time = 4.32, mei = "TeHiku" },
			{ kind = "Move", yakusha = "KariSakuyaKo", x = 0, z = 9, time = 4.32, mei = "TeHikareru" },
			{ kind = "Wait", time = 0.38 },
			-- 次のカットで走る 3 人。芝居の動きが残っていると走りのモーションが出ないので、一度下げてから、走り出す所に置いておく
			{ kind = "Exit", yakusha = "KariKongaKo" },
			{ kind = "Exit", yakusha = "KariOtoKo" },
			{ kind = "Exit", yakusha = "KariUkaKo" },
			{ kind = "Appear", yakusha = "KariKongaKo", x = -14.3, z = -0.4, muki = -97, sude = true },
			{ kind = "Appear", yakusha = "KariOtoKo", x = -14.8, z = 0, muki = -96, sude = true },
			{ kind = "Appear", yakusha = "KariUkaKo", x = -18.8, z = 1.4, muki = -97, sude = true },
			{ kind = "Oto", oto = "AshiShizuka1", onryo = 0.03 },
			{ kind = "Wait", time = 0.48 },
			{ kind = "Oto", oto = "AshiShizuka2", onryo = 0.03 },
			{ kind = "Wait", time = 0.48 },
			{ kind = "Oto", oto = "AshiShizuka1", onryo = 0.035 },
			{ kind = "Wait", time = 0.48 },
			{ kind = "Oto", oto = "AshiShizuka2", onryo = 0.035 },
			{ kind = "Wait", time = 0.48 },
			{ kind = "Oto", oto = "AshiShizuka1", onryo = 0.04 },
			{ kind = "Wait", time = 0.48 },
			{ kind = "Oto", oto = "AshiShizuka2", onryo = 0.04 },
			{ kind = "Wait", time = 0.42 },
			-- 3. 2 人が止まり、コンガが駆け寄る。於兎と宇迦も続く
			{ kind = "Camera", shot = "Kakeyoru", fov = 42 },
			{ kind = "Appear", yakusha = "KariGanziKo", x = 0, z = -3, sude = true },
			{ kind = "Appear", yakusha = "KariSakuyaKo", x = 0.9, z = -4.75, sude = true },
			{ kind = "Move", yakusha = "KariGanziKo", x = 0, z = 3, time = 1.44, mei = "TeHikuTomaru" },
			{ kind = "Move", yakusha = "KariSakuyaKo", x = 0, z = 3, time = 1.44, mei = "TeHikareruTomaru" },
			{ kind = "Move", yakusha = "KariKongaKo", x = 0, z = 13, time = 0.85, hashiru = true },
			{ kind = "Move", yakusha = "KariOtoKo", x = 0, z = 15.5, time = 1, hashiru = true },
			{ kind = "Move", yakusha = "KariUkaKo", x = 0, z = 17.5, time = 1.15, hashiru = true },
			{ kind = "Oto", oto = "AshiKakekomi" },
			{ kind = "Wait", time = 0.85 },
			{ kind = "Shibai", yakusha = "KariKongaKo", mei = "KakeTsuke" },
			{ kind = "Muku", yakusha = "KariKongaKo", muki = -110, time = 0.4 },
			{ kind = "Wait", time = 0.15 },
			{ kind = "Shibai", yakusha = "KariOtoKo", mei = "KakeTsuke" },
			{ kind = "Wait", time = 0.15 },
			{ kind = "Shibai", yakusha = "KariUkaKo", mei = "KakeTsuke" },
			{ kind = "Muku", yakusha = "KariUkaKo", muki = -105, time = 0.4 },
			{
				kind = "Serifu",
				id = "K01",
				speaker = "KariKongaKo",
				hyojo = "Yorokobi",
				text = "頭領！ 咲耶も…！ 本当に、連れて帰ってきてくれたんだね",
				time = 4.3,
				tojiru = true,
			},
			-- 4. 於兎が咲耶の手を取り、のぞき込む。咲耶は顔を上げず、返事もしない
			{ kind = "Camera", shot = "Te", fov = 42 },
			{ kind = "Appear", yakusha = "KariGanziKo", x = 1.8, sude = true },
			{ kind = "Appear", yakusha = "KariSakuyaKo", sude = true },
			{ kind = "Appear", yakusha = "KariOtoKo", muki = -95, sude = true },
			{ kind = "Appear", yakusha = "KariKongaKo", x = -3, z = 2, muki = -131, sude = true },
			{ kind = "Appear", yakusha = "KariUkaKo", x = -2, z = 2.4, muki = -115, sude = true },
			{ kind = "Shibai", yakusha = "KariKongaKo", mei = "MiMamoru" },
			{ kind = "Shibai", yakusha = "KariUkaKo", mei = "MiMamoru" },
			{ kind = "Shibai", yakusha = "KariGanziKo", mei = "TookuMiru" },
			{ kind = "Shibai", yakusha = "KariSakuyaKo", mei = "TeTorareru" },
			{ kind = "Shibai", yakusha = "KariOtoKo", mei = "TeToru" },
			{ kind = "Wait", time = 0.5 },
			{
				kind = "Serifu",
				id = "K02",
				speaker = "KariOtoKo",
				hyojo = "Yorokobi",
				text = "咲耶、おかえり！ …咲耶？",
				time = 3.2,
				tojiru = true,
			},
			{ kind = "Kyoku", bai = 0.4, time = 1 },
			{ kind = "Wait", time = 0.5 },
			{
				kind = "Serifu",
				id = "K03",
				speaker = "KariSakuyaKo",
				hyojo = "Tsujo",
				text = "…",
				time = 1.3,
				tojiru = true,
			},
			-- 5. 岩爺が、首だけで咲耶を見下ろして言う
			{ kind = "Camera", shot = "Miorosu", fov = 42 },
			{ kind = "Appear", yakusha = "KariGanziKo", sude = true },
			{ kind = "Shibai", yakusha = "KariGanziKo", mei = "Miorosu" },
			{ kind = "Wait", time = 0.3 },
			{
				kind = "Serifu",
				id = "K04",
				speaker = "KariGanziKo",
				hyojo = "Tsujo",
				text = "咲耶も、まだこの調子じゃ。狐白ともども、伊賀に操られておる",
				time = 4.4,
				tojiru = true,
			},
			-- 6. 於兎が聞き返し、3 人が顔を見合わせる
			{ kind = "Camera", shot = "Sannin", fov = 40 },
			{ kind = "Appear", yakusha = "KariOtoKo", muki = -60, sude = true },
			{ kind = "Appear", yakusha = "KariKongaKo", muki = -131, sude = true },
			{ kind = "Appear", yakusha = "KariUkaKo", muki = -115, sude = true },
			{ kind = "Appear", yakusha = "KariGanziKo", x = 0.8, z = -1.6, sude = true },
			{ kind = "Appear", yakusha = "KariSakuyaKo", x = 1.6, z = -1.6, sude = true },
			{ kind = "Shibai", yakusha = "KariSakuyaKo", mei = "Utsumuku" },
			{ kind = "Shibai", yakusha = "KariGanziKo", mei = "TookuMiru" },
			{ kind = "Shibai", yakusha = "KariOtoKo", mei = "KikiKaesu" },
			{ kind = "Shibai", yakusha = "KariKongaKo", mei = "KaoMiru" },
			{ kind = "Shibai", yakusha = "KariUkaKo", mei = "KaoMiru" },
			{ kind = "Wait", time = 0.25 },
			{
				kind = "Serifu",
				id = "K05",
				speaker = "KariOtoKo",
				hyojo = "Odoroki",
				text = "伊賀が…？ うそ、なんでそんなこと…",
				time = 3.5,
				tojiru = true,
			},
			{ kind = "Wait", time = 0.2 },
			-- 7. 岩爺は、3 人の顔を見ない
			{ kind = "Camera", shot = "Tooku", fov = 30 },
			{ kind = "Appear", yakusha = "KariGanziKo", sude = true },
			{ kind = "Appear", yakusha = "KariSakuyaKo", sude = true },
			{ kind = "Shibai", yakusha = "KariSakuyaKo", mei = "Utsumuku" },
			{ kind = "Shibai", yakusha = "KariGanziKo", mei = "TookuMiru" },
			{ kind = "Shibai", yakusha = "KariOtoKo", mei = "MiMamoru" },
			{ kind = "Shibai", yakusha = "KariUkaKo", mei = "MiMamoru" },
			{ kind = "Wait", time = 0.2 },
			{
				kind = "Serifu",
				id = "K06",
				speaker = "KariGanziKo",
				hyojo = "Tsujo",
				text = "放っておけば、次は里の者じゃ。その前に、伊賀の城を落とす",
				time = 4.3,
				tojiru = true,
			},
			-- 8. コンガが、思わず前へ出る
			{ kind = "Camera", shot = "Tomeru", fov = 42 },
			{ kind = "Appear", yakusha = "KariSakuyaKo", x = 1, z = -1.6, sude = true },
			{ kind = "Shibai", yakusha = "KariSakuyaKo", mei = "Utsumuku" },
			{ kind = "Appear", yakusha = "KariUkaKo", x = 0.3, z = 3.1, muki = -115, sude = true },
			{ kind = "Shibai", yakusha = "KariUkaKo", mei = "MiMamoru" },
			{ kind = "Move", yakusha = "KariKongaKo", x = 0, z = 1.5, time = 0.5, mei = "Nadameru" },
			{ kind = "Wait", time = 0.15 },
			{
				kind = "Serifu",
				id = "K07",
				speaker = "KariKongaKo",
				hyojo = "Odoroki",
				text = "落とす…！？ いや、そんな過激な…。まずは話を聞こうよ",
				time = 4.2,
				tojiru = true,
			},
			-- 9. 岩爺が腕を払ってさえぎる。3 人が息をのむ
			{ kind = "Camera", shot = "Saegiru", fov = 46 },
			{ kind = "Shibai", yakusha = "KariGanziKo", mei = "Saegiru" },
			{ kind = "Shibai", yakusha = "KariKongaKo", mei = "IkiNomu" },
			{ kind = "Shibai", yakusha = "KariOtoKo", mei = "IkiNomu" },
			{ kind = "Shibai", yakusha = "KariUkaKo", mei = "IkiNomu" },
			{ kind = "Kyoku", bai = 0.1, time = 0.2 },
			{ kind = "Wait", time = 0.3 },
			{
				kind = "Serifu",
				id = "K08",
				speaker = "KariGanziKo",
				hyojo = "Ikari",
				text = "生ぬるい。伊賀の忍など、ひとり残らず叩き潰せ",
				time = 3.9,
				tojiru = true,
			},
			{ kind = "Move", yakusha = "KariGanziKo", x = 0, z = 13.8, time = 5.52, mei = "SakiYuku" },
			{ kind = "Wait", time = 0.5 },
			-- 10. 立ち止まらない岩爺の背を見て、宇迦が小声で言う
			{ kind = "Camera", shot = "Kosogoe", fov = 38 },
			{ kind = "Appear", yakusha = "KariGanziKo", x = -0.8, z = 5, sude = true },
			{ kind = "Appear", yakusha = "KariKongaKo", muki = -25, sude = true },
			{ kind = "Appear", yakusha = "KariSakuyaKo", x = -1.3, z = -0.8, sude = true },
			{ kind = "Shibai", yakusha = "KariSakuyaKo", mei = "Utsumuku" },
			{ kind = "Appear", yakusha = "KariUkaKo", x = 0.6, z = 1.5, muki = -40, sude = true },
			{ kind = "Move", yakusha = "KariGanziKo", x = 0, z = 13.8, time = 5.52, mei = "SakiYuku" },
			{ kind = "Shibai", yakusha = "KariKongaKo", mei = "SeMiru" },
			{ kind = "Shibai", yakusha = "KariUkaKo", mei = "Kosogoe" },
			{ kind = "Shibai", yakusha = "KariOtoKo", mei = "MiMamoru" },
			{ kind = "Wait", time = 0.4 },
			{ kind = "Camera", shot = "KosogoeYoru", fov = 38, time = 1.4 },
			{ kind = "Wait", time = 0.4 },
			{
				kind = "Serifu",
				id = "K09",
				speaker = "KariUkaKo",
				hyojo = "Kumon",
				text = "…ねえ。頭領、いつもと雰囲気が違わない？",
				time = 3.7,
				tojiru = true,
			},
			-- 11. コンガが、うつむいたままの咲耶を見て、拳を握る
			{ kind = "Camera", shot = "Kimeru", fov = 40 },
			{ kind = "Appear", yakusha = "KariKongaKo", x = 1.1, z = -1, muki = -109, sude = true },
			{ kind = "Appear", yakusha = "KariSakuyaKo", x = -0.6, z = -0.3, sude = true },
			{ kind = "Appear", yakusha = "KariOtoKo", x = -1.8, z = 1.6, muki = -110, sude = true },
			{ kind = "Shibai", yakusha = "KariOtoKo", mei = "MiMamoru" },
			{ kind = "Shibai", yakusha = "KariSakuyaKo", mei = "Utsumuku" },
			{ kind = "Shibai", yakusha = "KariKongaKo", mei = "Kimeru" },
			{ kind = "Shibai", yakusha = "KariUkaKo", mei = "MiMamoru" },
			{ kind = "Shibai", yakusha = "KariGanziKo", mei = "TookuMiru" },
			{ kind = "Wait", time = 0.45 },
			{
				kind = "Serifu",
				id = "K10",
				speaker = "KariKongaKo",
				hyojo = "Kumon",
				text = "うん…。でも、咲耶をこのままにはできないよ。行こう",
				time = 4.1,
				tojiru = true,
			},
			{ kind = "Wait", time = 0.35 },
			-- 12. 先を行く岩爺の目が、赤く光る。後ろの 3 人には見えない
			{ kind = "Camera", shot = "Me", fov = 34 },
			{ kind = "Appear", yakusha = "KariGanziKo", x = -0.6, z = 20.5, sude = true },
			{ kind = "Move", yakusha = "KariGanziKo", x = 0, z = 13.8, time = 5.52, mei = "SakiYuku" },
			{ kind = "Kyoku", bai = 0, time = 0.5 },
			{ kind = "Wait", time = 0.9 },
			{ kind = "Oto", oto = "KyotekiDeru", onryo = 0.5 },
			{ kind = "MeHikari", yakusha = "KariGanziKo", time = 1.9, bai = 0.5 },
			{ kind = "Wait", time = 1.6 },
			-- 13. 暗転のあと、伊賀の城。そのまま開戦へ
			{ kind = "Anten", time = 0.35 },
			{ kind = "Camera", shot = "Shiro", fov = 30 },
			{ kind = "Exit", yakusha = "KariGanziKo" },
			{ kind = "Exit", yakusha = "KariSakuyaKo" },
			{ kind = "Exit", yakusha = "KariKongaKo" },
			{ kind = "Exit", yakusha = "KariOtoKo" },
			{ kind = "Exit", yakusha = "KariUkaKo" },
			{ kind = "Wait", time = 0.25 },
			{ kind = "Camera", shot = "ShiroYoru", fov = 30, time = 2.5 },
			{ kind = "Anten", time = 0.6, ake = true },
			{ kind = "Wait", time = 1.9 },
		},
	},
	-- 甲賀3「望まぬ進軍」の勝った後のシーン（#699。文と流れは親 #690 の「勝った後のムービー」）。令が膝をついた所へ、南から伊賀、北から
	-- 風魔が着き、灯に囲まれる。狐白が令の巻物へ手を伸ばすが、アトザの棍棒に止められて煙と消える。岩爺は倒れた兵をまたいで逃げ、
	-- 3 人は兵のもとへ戻る。大勢は遠くの大軍（Taigun.luau の scene の列）、位置とカメラは配置の目印（Haichi.luau の Koga3 の
	-- eventScene）、体の動きは芝居の表（Ugoki.luau の SHIBAI。キーは hito_shibai.py）
	Koga3Kachi = {
		id = "Koga3Kachi",
		sentoBgm = true,
		nafudaNashi = true,
		kuroHajime = true,
		hojo = true,
		hei = {
			KogaHei1 = "Koga",
			KogaHei2 = "Koga",
			IgaHata1 = "Iga",
			IgaHata2 = "Iga",
			FumaHata1 = "Fuma",
			FumaHata2 = "Fuma",
		},
		steps = {
			-- 1. 令が膝をつく。地鳴りのような鬨の声に、皆が南（左）を向く
			{ kind = "Camera", shot = "Hiza", fov = 40 },
			{ kind = "Appear", yakusha = "KariReiIga", sude = true, motsu = "NagisaMakimono" },
			{ kind = "Appear", yakusha = "KariGanziKo", muki = -16, sude = true },
			{ kind = "Appear", yakusha = "KariOtoKo", muki = 16, sude = true },
			{ kind = "Appear", yakusha = "KariUkaKo", muki = -24, sude = true },
			{ kind = "Appear", yakusha = "KariKongaKo", muki = 0 },
			{ kind = "Appear", yakusha = "KogaHei1", x = 20, z = -0.4, muki = 100, sude = true },
			{ kind = "Appear", yakusha = "KogaHei2", x = 22, z = -5.5, muki = 60, sude = true },
			{ kind = "Shibai", yakusha = "KariReiIga", mei = "Hizamazuku" },
			{ kind = "Shibai", yakusha = "KariGanziKo", mei = "HizaMiorosu" },
			{ kind = "Shibai", yakusha = "KariOtoKo", mei = "Kiku" },
			{ kind = "Shibai", yakusha = "KariUkaKo", mei = "Kiku" },
			{ kind = "Shibai", yakusha = "KariKongaKo", mei = "Kiku" },
			{ kind = "Shibai", yakusha = "KogaHei1", mei = "Suwaru" },
			{ kind = "Shibai", yakusha = "KogaHei2", mei = "Yorokeru" },
			{ kind = "Wait", time = 1.7 },
			{ kind = "Oto", oto = "TokiNoKoe", onryo = 0.45 },
			{ kind = "Kyoku", bai = 0.35, time = 1 },
			{ kind = "Wait", time = 0.5 },
			{ kind = "Shibai", yakusha = "KariOtoKo", mei = "Furimuku" },
			{ kind = "Muku", yakusha = "KariOtoKo", muki = 165, time = 0.5 },
			{ kind = "Wait", time = 0.1 },
			{ kind = "Shibai", yakusha = "KariKongaKo", mei = "Furimuku" },
			{ kind = "Muku", yakusha = "KariKongaKo", muki = -170, time = 0.55 },
			{ kind = "Shibai", yakusha = "KariGanziKo", mei = "Furimuku" },
			{ kind = "Muku", yakusha = "KariGanziKo", muki = -140, time = 0.6 },
			{ kind = "Wait", time = 0.12 },
			{ kind = "Shibai", yakusha = "KariUkaKo", mei = "Furimuku" },
			{ kind = "Muku", yakusha = "KariUkaKo", muki = -160, time = 0.5 },
			{ kind = "Wait", time = 1.05 },
			-- 次に写る役者は、前のカットの終わりに、写っている役者の陰へ先に出しておく（初めの約 0.2 秒、体が透けて見えるため）
			{ kind = "Appear", yakusha = "IgaHata1", x = -6.2, z = 29.2, muki = 0, sude = true },
			{ kind = "Shibai", yakusha = "IgaHata1", mei = "Kakageru" },
			{ kind = "Appear", yakusha = "IgaHata2", x = -19.6, z = 30.2, muki = 0, sude = true },
			{ kind = "Shibai", yakusha = "IgaHata2", mei = "Kakageru" },
			{ kind = "Appear", yakusha = "Hayate", x = -17.2, z = 41.2, muki = 0, sude = true },
			{ kind = "Shibai", yakusha = "Hayate", mei = "Tsuku" },
			{ kind = "Wait", time = 0.35 },
			-- 2. 門までを埋める灯と旗。先頭のハヤテが駆け込む
			{ kind = "Camera", shot = "Minami", fov = 44 },
			{ kind = "Appear", yakusha = "Hayate" },
			{ kind = "Appear", yakusha = "IgaHata1", hata = "Iga", sude = true },
			{ kind = "Appear", yakusha = "IgaHata2", hata = "Iga", sude = true },
			{ kind = "Shibai", yakusha = "IgaHata1", mei = "Kakageru" },
			{ kind = "Shibai", yakusha = "IgaHata2", mei = "Kakageru" },
			{ kind = "Oto", oto = "AshiKakekomi" },
			{ kind = "Move", yakusha = "Hayate", x = 0, z = 16.8, time = 1.1, hashiru = true },
			{ kind = "Wait", time = 1.1 },
			{ kind = "Shibai", yakusha = "Hayate", mei = "Tsuku" },
			{ kind = "Wait", time = 0.45 },
			{
				kind = "Serifu",
				id = "K01",
				speaker = "Hayate",
				hyojo = "Tsujo",
				text = "令さま！ 今、戻りました！",
				time = 2.3,
				tojiru = true,
			},
			{ kind = "Appear", yakusha = "Atoza", x = 8.7, z = 57.4, muki = 0, sude = true },
			{ kind = "Shibai", yakusha = "Atoza", mei = "Tsueru" },
			{ kind = "Appear", yakusha = "FumaHata1", x = 6.8, z = 65.1, muki = 0, sude = true },
			{ kind = "Shibai", yakusha = "FumaHata1", mei = "Kakageru" },
			{ kind = "Appear", yakusha = "FumaHata2", x = -3.6, z = 61.5, muki = 0, sude = true },
			{ kind = "Shibai", yakusha = "FumaHata2", mei = "Kakageru" },
			{ kind = "Wait", time = 0.3 },
			-- 3. 北の塀の上にも灯と風魔の旗。先頭のアトザが棍棒を突き立てる。振ると、灯の輪の真ん中に 3 人と兵
			{ kind = "Camera", shot = "Kita", fov = 42 },
			{ kind = "Appear", yakusha = "Atoza" },
			{ kind = "Appear", yakusha = "FumaHata1", hata = "Fuma", sude = true },
			{ kind = "Appear", yakusha = "FumaHata2", hata = "Fuma", sude = true },
			{ kind = "Shibai", yakusha = "Atoza", mei = "Nanoru" },
			{ kind = "Shibai", yakusha = "FumaHata1", mei = "Kakageru" },
			{ kind = "Shibai", yakusha = "FumaHata2", mei = "Kakageru" },
			{ kind = "Oto", oto = "MeichuOmoi2", onryo = 0.3 },
			{ kind = "Wait", time = 0.7 },
			{
				kind = "Serifu",
				id = "K02",
				speaker = "Atoza",
				hyojo = "Tsujo",
				text = "風魔のアトザだ！ 伊賀に加勢する！",
				time = 2.6,
				tojiru = true,
			},
			{ kind = "Appear", yakusha = "KariOtoKo", x = 11.5, z = 5.5, muki = -20, sude = true },
			{ kind = "Appear", yakusha = "KariUkaKo", x = 5.5, z = 15.5, muki = -50, sude = true },
			{ kind = "Appear", yakusha = "KariKongaKo", x = 4.2, z = 14.6, muki = -60 },
			{ kind = "Appear", yakusha = "KariGanziKo", x = -1.5, z = 7, muki = -70, sude = true },
			{ kind = "Shibai", yakusha = "Atoza", mei = "Tsueru" },
			{ kind = "Shibai", yakusha = "KariGanziKo", mei = "Ukagau" },
			{ kind = "Shibai", yakusha = "KariOtoKo", mei = "Odoroku" },
			{ kind = "Shibai", yakusha = "KariUkaKo", mei = "Odoroku" },
			{ kind = "Shibai", yakusha = "KariKongaKo", mei = "Odoroku" },
			{ kind = "Shibai", yakusha = "KariReiIga", mei = "MiruKita" },
			{ kind = "Camera", shot = "Wa", fov = 46, time = 1 },
			{ kind = "Wait", time = 0.9 },
			{
				kind = "Serifu",
				id = "K03",
				speaker = "KariOtoKo",
				hyojo = "Odoroki",
				text = "風魔まで…！？ 南も北も、灯だらけ…！",
				time = 3.2,
				tojiru = true,
			},
			{ kind = "Appear", yakusha = "KariKohakuNe", sude = true },
			{ kind = "Shibai", yakusha = "KariKohakuNe", mei = "Nobasu" },
			{ kind = "Wait", time = 0.3 },
			-- 4. 皆がよそを見ている間に、狐白の手が令の巻物へ伸びる
			{ kind = "Camera", shot = "Te", fov = 42 },
			{ kind = "Shibai", yakusha = "KariKohakuNe", mei = "Nobasu" },
			{ kind = "Shibai", yakusha = "KariReiIga", mei = "KitaWoMita" },
			{ kind = "Exit", yakusha = "KariGanziKo" },
			{ kind = "Exit", yakusha = "KariOtoKo" },
			{ kind = "Exit", yakusha = "KariUkaKo" },
			{ kind = "Exit", yakusha = "KariKongaKo" },
			{ kind = "Exit", yakusha = "KogaHei1" },
			{ kind = "Exit", yakusha = "KogaHei2" },
			{ kind = "Kyoku", bai = 0, time = 0.8 },
			{ kind = "Exit", yakusha = "Atoza" },
			{ kind = "Exit", yakusha = "FumaHata1" },
			{ kind = "Exit", yakusha = "FumaHata2" },
			{ kind = "Wait", time = 2.45 },
			{ kind = "Appear", yakusha = "Atoza", x = 4.7, z = 13, muki = 0, sude = true },
			{ kind = "Shibai", yakusha = "Atoza", mei = "Tsueru" },
			{ kind = "Wait", time = 0.35 },
			-- 5. 手と巻物の間に、アトザの棍棒が落ちる
			{ kind = "Camera", shot = "Konbo", fov = 47 },
			{ kind = "Appear", yakusha = "Atoza", x = 5.4, z = 16.4, muki = 85 },
			{ kind = "Shibai", yakusha = "Atoza", mei = "Furiorosu" },
			{ kind = "Shibai", yakusha = "KariKohakuNe", mei = "Hikkomeru" },
			{ kind = "Shibai", yakusha = "KariReiIga", mei = "Kakaeru" },
			{ kind = "Wait", time = 0.3 },
			{ kind = "Oto", oto = "MeichuOmoi1", onryo = 0.5 },
			{ kind = "Wait", time = 0.7 },
			{
				kind = "Serifu",
				id = "K04",
				speaker = "Atoza",
				hyojo = "Ikari",
				text = "狐白！ 勝手な真似をするな！ 伊賀と争えなどと、命じた覚えはない！",
				time = 4.6,
				tojiru = true,
			},
			-- 6. 狐白が跳びのき、煙と消える。巻物は令の腕の中
			{ kind = "Camera", shot = "Nigeru", fov = 44 },
			{ kind = "Shibai", yakusha = "KariReiIga", mei = "Kakaeta" },
			{ kind = "Shibai", yakusha = "Atoza", mei = "Niramu" },
			{ kind = "Appear", yakusha = "KariKohakuNe", x = 0, z = -2.5, sude = true },
			{ kind = "Shibai", yakusha = "KariKohakuNe", mei = "Tobinoku" },
			{ kind = "Wait", time = 0.8 },
			{
				kind = "Serifu",
				id = "K05",
				speaker = "KariKohakuNe",
				hyojo = "Tsujo",
				text = "…巻物は、必ずもらう。",
				time = 2.2,
				tojiru = true,
			},
			{ kind = "Exit", yakusha = "KariKohakuNe", kemuri = true },
			{ kind = "Wait", time = 0.5 },
			{ kind = "Camera", shot = "Makimono", fov = 42, time = 0.9 },
			{ kind = "Shibai", yakusha = "KariReiIga", mei = "Dakishimeru" },
			{ kind = "Wait", time = 1.35 },
			{ kind = "Appear", yakusha = "KariGanziKo", x = -3.2, z = 7.7, muki = 0, sude = true },
			{ kind = "Shibai", yakusha = "KariGanziKo", mei = "Miorosu" },
			{ kind = "Appear", yakusha = "KogaHei1", x = 20.2, z = -5.4, muki = 0, sude = true },
			{ kind = "Shibai", yakusha = "KogaHei1", mei = "Suwaru" },
			{ kind = "Appear", yakusha = "FumaHata1", x = 7.1, z = 12.5, muki = 0, sude = true },
			{ kind = "Shibai", yakusha = "FumaHata1", mei = "Kakageru" },
			{ kind = "Appear", yakusha = "FumaHata2", x = 17.7, z = 10, muki = 0, sude = true },
			{ kind = "Shibai", yakusha = "FumaHata2", mei = "Kakageru" },
			{ kind = "Wait", time = 0.35 },
			-- 7. 岩爺が、倒れた兵の伸ばした手をまたいで逃げる
			{ kind = "Camera", shot = "Matagu", fov = 44 },
			{ kind = "Exit", yakusha = "KariReiIga" },
			{ kind = "Exit", yakusha = "Atoza" },
			{ kind = "Appear", yakusha = "FumaHata1", hata = "Fuma", sude = true },
			{ kind = "Appear", yakusha = "FumaHata2", hata = "Fuma", sude = true },
			{ kind = "Shibai", yakusha = "FumaHata1", mei = "Kakageru" },
			{ kind = "Shibai", yakusha = "FumaHata2", mei = "Kakageru" },
			{ kind = "Appear", yakusha = "KogaHei1", x = 0, z = 0, muki = -90, sude = true },
			{ kind = "Appear", yakusha = "KariGanziKo", x = 7.39, z = 2.5, muki = -90, sude = true },
			{ kind = "Kyoku", bai = 0.35, time = 1 },
			{ kind = "Move", yakusha = "KariGanziKo", x = 0, z = 3.43, time = 1.2, mei = "Kuru" },
			{ kind = "Shibai", yakusha = "KogaHei1", mei = "TeNobasu" },
			{ kind = "Wait", time = 0.36 },
			{ kind = "Oto", oto = "AshiShizuka1", onryo = 0.035 },
			{ kind = "Wait", time = 0.4 },
			{ kind = "Oto", oto = "AshiShizuka2", onryo = 0.04 },
			{ kind = "Wait", time = 0.4 },
			{ kind = "Oto", oto = "AshiShizuka1", onryo = 0.045 },
			{ kind = "Wait", time = 0.04 },
			{ kind = "Shibai", yakusha = "KariGanziKo", mei = "Mikudasu" },
			{ kind = "Wait", time = 0.5 },
			{
				kind = "Serifu",
				id = "K06",
				speaker = "KariGanziKo",
				hyojo = "Tsujo",
				text = "…退く。遅れる者は捨て置け",
				time = 2.6,
				tojiru = true,
			},
			{ kind = "Camera", shot = "Ashi", fov = 44, time = 0.7 },
			{ kind = "Move", yakusha = "KariGanziKo", x = 0, z = 9.15, time = 1.76, mei = "Matagu" },
			{ kind = "Wait", time = 0.4 },
			{ kind = "Oto", oto = "AshiShizuka2", onryo = 0.045 },
			{ kind = "Wait", time = 0.44 },
			{ kind = "Oto", oto = "AshiShizuka1", onryo = 0.045 },
			{ kind = "Wait", time = 0.44 },
			{ kind = "Oto", oto = "AshiShizuka2", onryo = 0.035 },
			{ kind = "Wait", time = 0.16 },
			{ kind = "Appear", yakusha = "KariUkaKo", x = 27.2, z = 15.9, muki = 0, sude = true },
			{ kind = "Shibai", yakusha = "KariUkaKo", mei = "Kiku" },
			{ kind = "Appear", yakusha = "KariOtoKo", x = 25.5, z = 16.9, muki = 0, sude = true },
			{ kind = "Shibai", yakusha = "KariOtoKo", mei = "Kiku" },
			{ kind = "Appear", yakusha = "KariKongaKo", x = 30.3, z = 19.6, muki = 0 },
			{ kind = "Shibai", yakusha = "KariKongaKo", mei = "Kiku" },
			{ kind = "Wait", time = 0.28 },
			{ kind = "Oto", oto = "AshiShizuka1", onryo = 0.025 },
			{ kind = "Wait", time = 0.04 },
			-- 8. 逃げる岩爺の背へは行かず、3 人は兵のもとへ駆け戻る
			{ kind = "Camera", shot = "Modoru", fov = 40 },
			{ kind = "Appear", yakusha = "KogaHei1", x = 0, z = 0, muki = 180, sude = true },
			{ kind = "Shibai", yakusha = "KogaHei1", mei = "Taoreta" },
			{ kind = "Appear", yakusha = "KariOtoKo", x = 33.9, z = 4.1, muki = 90, sude = true },
			{ kind = "Appear", yakusha = "KariUkaKo", x = 37.6, z = 12.4, muki = 90, sude = true },
			{ kind = "Appear", yakusha = "KariKongaKo", x = 38.8, z = 6.7, muki = 90 },
			{ kind = "Appear", yakusha = "KariGanziKo", x = 20, z = -3.2, muki = -135, sude = true },
			{ kind = "Move", yakusha = "KariGanziKo", x = 0, z = 45, time = 3.8, hashiru = true },
			{ kind = "Move", yakusha = "KariKongaKo", x = 0, z = 16, time = 1.2, hashiru = true },
			{ kind = "Move", yakusha = "KariOtoKo", x = 0, z = 14, time = 1.25, hashiru = true },
			{ kind = "Move", yakusha = "KariUkaKo", x = 0, z = 14, time = 1.35, hashiru = true },
			{ kind = "Oto", oto = "AshiKakekomi" },
			{ kind = "Wait", time = 1.2 },
			{ kind = "Shibai", yakusha = "KariKongaKo", mei = "Hizamazuku" },
			{ kind = "Wait", time = 0.05 },
			{ kind = "Shibai", yakusha = "KariOtoKo", mei = "Kagamu" },
			{ kind = "Wait", time = 0.1 },
			{ kind = "Shibai", yakusha = "KariUkaKo", mei = "Kagamu" },
			{ kind = "Wait", time = 0.8 },
			{ kind = "Camera", shot = "Yoru", fov = 40, time = 3.2 },
			{
				kind = "Serifu",
				id = "K07",
				speaker = "KariKongaKo",
				hyojo = "Kumon",
				text = "誰ひとり欠けるなって、言ったのに…",
				time = 3.4,
			},
			{ kind = "Wait", time = 0.4 },
			{ kind = "Anten", time = 1.2 },
		},
	},
	-- 試験用のシーン。試験用ステージ（Test）の区画で、カメラの切り替えと移動、役者の出し入れと移動、
	-- NPC と出撃したプレイヤーの台詞を確かめる。目印の位置は Haichi.luau の試験用ステージにある
	Shiken = {
		id = "Shiken",
		shiken = true,
		steps = {
			{ kind = "Camera", shot = "Zenkei" },
			{ kind = "Appear", yakusha = "Hayate" },
			{ kind = "Appear", yakusha = "Player1" },
			{ kind = "Appear", yakusha = "ShikenJonin1" },
			{ kind = "Wait", time = 1.5 },
			{ kind = "Camera", shot = "Hayate", time = 1.5 },
			{
				kind = "Serifu",
				speaker = "Hayate",
				hyojo = "Tsujo",
				text = "試験の寸劇を始める。カメラと役者の動きを確かめる。",
			},
			{ kind = "Camera", shot = "Teki", time = 1 },
			{ kind = "Move", yakusha = "ShikenJonin1", x = 0, z = 12, time = 2.5 },
			{ kind = "Wait", time = 2.5 },
			{
				kind = "Serifu",
				speaker = "ShikenJonin1",
				hyojo = "Ikari",
				text = "風魔の試験の上忍、参る！",
			},
			{ kind = "Camera", shot = "Player", time = 1 },
			{
				kind = "Serifu",
				speaker = "Player1",
				hyojo = "Tsujo",
				text = "出撃した一人目も役者になる。",
			},
			{ kind = "Exit", yakusha = "ShikenJonin1" },
			{ kind = "Camera", shot = "Zenkei", time = 1.5 },
			{ kind = "Wait", time = 2 },
		},
	},
}

EventScenes.definitions = definitions

-- シーンの定義。ID が nil か定義が無ければ nil
function EventScenes.get(id: string?): EventScene?
	if id == nil then
		return nil
	end
	return definitions[id]
end

-- シーン sceneId の台詞の手順 step の、画面に出す文。台本の ID のある行は、言語ごとの表（MojiHyoSerifu。キーは
-- 「シーン ID.台本の ID」の台詞 ID。Serifu.hyojiOf）からその言語（省くと今の言語）の文を引き、表に行が無ければ台本の文のまま。
-- 台本の ID の無い行（試験用のシーン）は台本の文のまま。時間（schedule・lengthOf）は、どの言語でも台本の文で決める
function EventScenes.hyojiOf(sceneId: string, step: Step, gengo: Moji.Gengo?): string
	local text = step.text or ""
	if not step.id then
		return text
	end
	return Serifu.hyojiOf(`{sceneId}{Serifu.SCENE_KUGIRI}{step.id}`, text, gengo)
end

-- 出撃した順番（1から）のプレイヤーの役者の名前
function EventScenes.playerYakusha(index: number): string
	return `{PLAYER_PREFIX}{index}`
end

-- プレイヤーの役者の名前なら出撃した順番、NPC の名前なら nil
function EventScenes.playerIndexOf(name: string): number?
	local digits = string.match(name, `^{PLAYER_PREFIX}([1-9]%d*)$`)
	return if digits then tonumber(digits) else nil
end

-- 台詞の手順 step を出す秒数。time があればその秒、無ければ台本の文の長さで決める
function EventScenes.serifuTimeOf(step: Step): number
	return step.time or Serifu.lineTime(step.text or "")
end

-- 手順が始まってから、その手順の動きや台詞が終わるまでの秒数
local function spanOf(step: Step): number
	if step.kind == "Serifu" then
		return EventScenes.serifuTimeOf(step)
	elseif
		step.kind == "Wait"
		or step.kind == "Camera"
		or step.kind == "Move"
		or step.kind == "Anten"
		or SHIGUSA[step.kind]
	then
		return math.max(step.time or 0, 0)
	end
	return 0
end

-- 手順が次の手順を待たせる秒数
local function holdOf(step: Step): number
	if step.kind == "Serifu" or step.kind == "Wait" or step.kind == "Anten" then
		return spanOf(step)
	end
	return 0
end

-- 条件 joken で流す手順か（joken を省くと、出撃の条件と taijo の手順は流さず、zaisen の手順は流す）
local function nagasu(step: Step, joken: Joken?): boolean
	local sortied = if joken then joken.sortied else {}
	local taijo = if joken then joken.taijo else {}
	if step.shutsugeki and not sortied[step.shutsugeki] then
		return false
	end
	if step.zaisen and taijo[step.zaisen] then
		return false
	end
	if step.taijo and not taijo[step.taijo] then
		return false
	end
	return true
end

-- 条件 joken で流す手順
function EventScenes.stepsOf(scene: EventScene, joken: Joken?): { Step }
	local result = {}
	for _, step in scene.steps or {} do
		if nagasu(step, joken) then
			table.insert(result, step)
		end
	end
	return result
end

-- 台本の手順を、始める時刻（シーンの開始からの秒）とともに順に並べる
function EventScenes.schedule(scene: EventScene, joken: Joken?): { Scheduled }
	local result: { Scheduled } = {}
	local at = 0
	for _, step in EventScenes.stepsOf(scene, joken) do
		table.insert(result, { step = step, at = at })
		at += holdOf(step)
	end
	return result
end

-- 台本が終わるまでの秒数。どの手順の動きと台詞も終わる時刻
function EventScenes.lengthOf(scene: EventScene, joken: Joken?): number
	local length = 0
	for _, item in EventScenes.schedule(scene, joken) do
		length = math.max(length, item.at + spanOf(item.step))
	end
	return length
end

-- サーバーがシーンを流す長さ（秒）。duration があればそれ、無ければ台本の長さ（台本も無ければ既定の秒数）
function EventScenes.durationOf(scene: EventScene, joken: Joken?): number
	if scene.duration then
		return scene.duration
	end
	if scene.steps then
		return EventScenes.lengthOf(scene, joken)
	end
	return DEFAULT_DURATION
end

-- 台本で姿を出す役者の名前（初めて出る順）。台詞だけの話者は入れない
function EventScenes.yakushaOf(scene: EventScene, joken: Joken?): { string }
	local result = {}
	for _, step in EventScenes.stepsOf(scene, joken) do
		local name = step.yakusha
		if name and not table.find(result, name) then
			table.insert(result, name)
		end
	end
	return result
end

-- NPC の役者 name の雛形の ID（ReplicatedStorage.Yakusha の下の名前で、体の CharacterId）。下忍の体で出す役者（hei。#699）は
-- クランの下忍の型紙の ID、ほかはキャラクター ID と同じ役者の名前
function EventScenes.hinagataOf(scene: EventScene, name: string): string
	local clan = scene.hei and scene.hei[name]
	return if clan then Karada.geninIdOf(clan) else name
end

-- 役者 name が最初に出る手順が、倒れた姿（taoreta。#590）か
function EventScenes.taoreteDeru(scene: EventScene, name: string): boolean
	for _, step in scene.steps or {} do
		if step.kind == "Appear" and step.yakusha == name then
			return step.taoreta == true
		end
	end
	return false
end

-- 台本が使うカメラのショットの名前（初めて使う順）
function EventScenes.shotsOf(scene: EventScene): { string }
	local result = {}
	for _, step in scene.steps or {} do
		if step.kind == "Camera" and step.shot and not table.find(result, step.shot) then
			table.insert(result, step.shot)
		end
	end
	return result
end

-- 台本の誤りを並べる。誤りが無ければ空
-- シーン scene の寄せたショットの距離と高さ（#415 の side④）。yori を書いていなければ nil。距離は、縦の視野角 Fov で役者の
-- 全高 YakushaTakasa が画の高さの yori の割合になる d = 全高 / (yori × 2 × tan(Fov / 2))（Fov 70・全高 5・1/3 で約 10.7）
function EventScenes.yoriOf(scene: EventScene): Yori?
	local wari = scene.yori
	if wari == nil or wari <= 0 or wari >= 1 then
		return nil
	end
	local c = Config.EventSceneYori
	return {
		kyori = c.YakushaTakasa / (wari * 2 * math.tan(math.rad(c.Fov / 2))),
		takasa = c.MeTakasa,
		miru = c.MiruTakasa,
		jimen = c.JimenYoyu,
	}
end

function EventScenes.check(scene: EventScene): { string }
	local problems = {}
	local appeared: { [string]: boolean } = {}
	-- 倒れた姿で出て、まだ起き上がっていない役者
	local taoreteiru: { [string]: boolean } = {}
	for index, step in scene.steps or {} do
		local where = `{scene.id} の {index} 番目の {step.kind}`
		if scene.senjo and step.kind ~= "Serifu" and step.kind ~= "Wait" then
			table.insert(problems, `{where} は戦闘画面のまま流す会話に置けない`)
		end
		if scene.senjo and step.speaker and EventScenes.playerIndexOf(step.speaker) then
			table.insert(
				problems,
				`{where} の話者は、戦闘画面のまま流す会話ではキャラクター ID で書く`
			)
		end
		if step.ake and step.kind ~= "Anten" then
			table.insert(problems, `{where} の ake は、暗転の手順（Anten）にしか書けない`)
		end
		if not table.find(EventScenes.stepKinds, step.kind) then
			table.insert(problems, `{where} は手順の種類に無い`)
		elseif step.kind == "Camera" then
			if not step.shot then
				table.insert(problems, `{where} にショットが無い`)
			end
		elseif step.kind == "Appear" or step.kind == "Exit" or step.kind == "Move" then
			local name = step.yakusha
			if not name then
				table.insert(problems, `{where} に役者が無い`)
			elseif step.kind == "Appear" then
				appeared[name] = true
			elseif not appeared[name] then
				table.insert(problems, `{where} の役者 {name} は出ていない`)
			elseif step.kind == "Exit" then
				appeared[name] = nil
			end
			if step.kind == "Move" and (step.x == nil or step.z == nil or (step.time or 0) <= 0) then
				table.insert(problems, `{where} に歩く先か秒数が無い`)
			end
			if step.mei and step.kind ~= "Move" then
				table.insert(problems, `{where} の mei は、歩かせる手順（Move）にしか書けない`)
			end
			if (step.noru ~= nil or step.za ~= nil) and (step.kind ~= "Appear" or not step.noru or not step.za) then
				table.insert(problems, `{where} の noru と za は、出す手順（Appear）に 2 つとも書く`)
			end
			if step.taoreta and step.kind ~= "Appear" then
				table.insert(problems, `{where} の taoreta は、出す手順（Appear）にしか書けない`)
			end
			if step.sude and step.kind ~= "Appear" then
				table.insert(problems, `{where} の sude は、出す手順（Appear）にしか書けない`)
			end
			if (step.hata or step.motsu) and step.kind ~= "Appear" then
				table.insert(problems, `{where} の hata と motsu は、出す手順（Appear）にしか書けない`)
			end
			if step.hata and not Kamon.aru(step.hata) then
				table.insert(problems, `{where} の幟のクラン {step.hata} の紋が無い`)
			end
			if step.motsu and not Buki.boneHidari[step.motsu] then
				table.insert(problems, `{where} の {step.motsu} は左手の握りが無い（Buki.boneHidari）`)
			end
			if step.kemuri and step.kind ~= "Exit" then
				table.insert(problems, `{where} の kemuri は、下げる手順（Exit）にしか書けない`)
			end
			if step.hashiru and step.kind ~= "Move" then
				table.insert(problems, `{where} の hashiru は、歩かせる手順（Move）にしか書けない`)
			end
			if name and (step.kind == "Exit" or (step.kind == "Appear" and not step.taoreta)) then
				taoreteiru[name] = nil
			elseif name and step.kind == "Appear" then
				taoreteiru[name] = true
			end
		elseif SHIGUSA[step.kind] then
			local name = step.yakusha
			if not name then
				table.insert(problems, `{where} に役者が無い`)
			elseif not appeared[name] then
				table.insert(problems, `{where} の役者 {name} は出ていない`)
			elseif step.kind == "Okiru" then
				if not taoreteiru[name] then
					table.insert(problems, `{where} の役者 {name} は倒れた姿で出ていない`)
				end
				taoreteiru[name] = nil
			end
			if step.kind == "Tsukamu" then
				local aite = step.aite
				if not aite or not appeared[aite] or aite == name then
					table.insert(problems, `{where} の相手 {tostring(aite)} は出ていない`)
				end
			end
			if step.kind == "Muku" and not step.muki then
				table.insert(problems, `{where} に向きが無い`)
			end
			-- 腕を下ろす（UdeOrosu）は、秒数を省くとすぐ下ろす
			if (step.time or 0) <= 0 and step.kind ~= "UdeOrosu" then
				table.insert(problems, `{where} に秒数が無い`)
			end
		elseif step.kind == "Hakobu" then
			if not step.mono then
				table.insert(problems, `{where} に動かす物が無い`)
			end
		elseif step.kind == "Shibai" then
			if not step.mei then
				table.insert(problems, `{where} に動きの名前が無い`)
			end
			if not step.yakusha or not appeared[step.yakusha] then
				table.insert(problems, `{where} の役者 {tostring(step.yakusha)} は出ていない`)
			end
		elseif step.kind == "Oto" then
			if not step.oto then
				table.insert(problems, `{where} に効果音の名前が無い`)
			end
		elseif step.kind == "Kuzusu" or step.kind == "Kyoku" then
			if step.kind == "Kuzusu" and not step.mono then
				table.insert(problems, `{where} に落とす物が無い`)
			end
			local bai = step.bai
			if step.kind == "Kyoku" and not (bai and bai >= 0 and bai <= 1) then
				table.insert(problems, `{where} の倍率は 0〜1 にする`)
			end
			if (step.time or 0) <= 0 then
				table.insert(problems, `{where} に秒数が無い`)
			end
		elseif step.kind == "Serifu" then
			if not step.speaker or not step.text or #step.text == 0 then
				table.insert(problems, `{where} に話者か文が無い`)
			end
			if not table.find(RemoteSchema.hyojo, step.hyojo :: any) then
				table.insert(problems, `{where} の表情 {tostring(step.hyojo)} は無い`)
			end
		elseif step.kind == "Wait" or step.kind == "Anten" then
			if (step.time or 0) <= 0 then
				table.insert(problems, `{where} に秒数が無い`)
			end
		end
	end
	-- 寄せたショット（#415 の side④）は、目印の無いショットを拠点のそばに出すシーンだけで、割合は 0 と 1 の間
	local yori = scene.yori
	if yori ~= nil then
		if yori <= 0 or yori >= 1 then
			table.insert(problems, `{scene.id} の寄せる割合 {yori} は 0 と 1 の間でない`)
		end
		if not scene.shotBasho or next(scene.shotBasho) == nil then
			table.insert(
				problems,
				`{scene.id} は寄せる割合を書いたが、拠点のそばに出すショットが無い`
			)
		end
	end
	-- 続けて流すシーン（#415）は表にあり、戦闘画面のまま流す会話でない。自分へは続けない
	local tsugi = scene.tsugi
	if tsugi ~= nil then
		local next = definitions[tsugi]
		if not next then
			table.insert(problems, `{scene.id} の続けて流すシーン {tsugi} が無い`)
		elseif next.senjo or scene.senjo then
			table.insert(
				problems,
				`{scene.id} の続けて流すシーン {tsugi} は戦闘画面のまま流す会話にできない`
			)
		elseif tsugi == scene.id then
			table.insert(problems, `{scene.id} が自分へ続けている`)
		end
	end
	return problems
end

return EventScenes
