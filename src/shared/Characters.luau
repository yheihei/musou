--!strict
-- キャラクターの定義表。ID は NINJAMCP の英名、奥義の ID は NINJAMCP の忍術の英名、
-- 武器の ID は NINJAMCP の武器の英名（武器のモデルの名前。Buki.luau）を使う。
-- 酉花の DokuShuriken だけは、NINJAMCP の手裏剣を毒の見た目と武器種にした本作の ID（#141 の PM判断 2026-11-01 16:07）。
-- 能力値は Config.luau にキャラクター ID ごとに置く。
-- NPC の上忍と首領は、ステージの人選が決まったら足す。
-- 本作の試験用の NPC（試験用ステージで使い、伊賀第1ステージの仮版も人選の確定まで流用する）は、
-- ID を Shiken で始め、shiken を true にする。武器は下忍と同じ忍者刀（体は軍の下忍の型紙。JoninKarada.luau。#143）。
-- 戦場の上忍と首領の名前（senjoNameOf。#119）は、上忍は名前だけで出し（「カルマ」。軍は赤と青の色で分かる。#119 の PM判断 2026-11-04 12:27）、
-- 首領は軍と役目の短い表記を頭に付ける（「味方首領 ハヤテ」）。表記は実際の軍（ステージの首領の軍）から決め、クランや番号から推し量らない。
-- プレイヤーの名前・操作キャラクターの名札・台詞の話者・出撃前の画面は、表示名（displayName）のまま出す。

local Gun = require("./Gun")
local Moji = require("./Moji")

-- NeNoKuni（根の国）は敵軍にだけ使うクラン（#587）。ストーリーも操作キャラクターも持たない
export type ClanId = "Iga" | "Koga" | "Fuma" | "Saika" | "NeNoKuni"
export type Bukishu = "Shuriken" | "Katana" | "Doku" | "Zanbato" | "Makimono" | "Gofu" | "Efude" | "Taikyoku"
-- 将として倒れた時の見た目の種類（#588。描くのは server/Combat/Vfx.luau の taore）
export type Taore = "Maruta"

export type Character = {
	id: string,
	displayName: string,
	clan: ClanId,
	-- 操作キャラクターかどうか。false は NPC としてだけ登場する
	playable: boolean,
	-- 武器種・武器・奥義は操作キャラクターには必ず持たせる
	bukishu: Bukishu?,
	buki: string?,
	ougi: string?,
	-- 右手に持つ武器のモデル（teBukiOf）。省くと buki。false は何も持たない。手裏剣は手に持つと腕に刺さって見えるので、
	-- 刃はクナイ（2026-10-30 の本人の感想「刃の腕に手裏剣が刺さってる」と #47 の PM判断、#141 の PM判断 2026-11-02 16:12）、
	-- 酉花は何も持たない（同じ PM判断）。武器種・武器・技と、投げた手裏剣の見た目は変わらない
	teBuki: (string | false)?,
	-- 左手に持つ武器のモデル（hidariBukiOf）。省くと持たない
	hidariBuki: string?,
	-- 試験用ステージにだけ出る試験用の NPC か
	shiken: boolean?,
	-- 本番の体（型紙）がまだ無い人物の仮の役か（#159 の灰箱）。体は試験用の NPC と同じく軍の下忍の型紙を借りる（JoninKarada.luau）。
	-- 戦場の名前は試験用の NPC のように縮めず、表示名（「狐白」）のまま出す。表示名に「仮」は付けない（#195。画面に出るのは
	-- 人物の名前だけで、仮の素材かどうかはこの旗と docs/map/iga-2.md に残す）
	kari: boolean?,
	-- 同じ人物の別の出会いとして ID を分けた仮の役の、最初の出会いの ID（#195。KariGanziAto の honnin は KariGanzi）。
	-- 同じ戦場で名前が重なってよいのは、同じ人物（honninOf が同じ）の出会いどうしだけ
	honnin: string?,
	-- ミニマップで上忍と首領に添える頭文字。省くと表示名の1文字目
	initial: string?,
	-- 試験用の NPC の番号。戦場の名前で「試験の上忍」を縮めた「上忍」へすぐ続けて書く（「上忍1」）。
	-- 首領に使う試験用の NPC は持たない（表記だけの「敵首領」）
	bango: string?,
	-- 首領の格の人物か（#215 の本人の判断 2026-12-02「伊賀1 と伊賀2 で同じアトザの止まりやすさを同じにする」、#243 の PM判断
	-- 2026-12-03 17:10 の do 2）。true の人物の将の体は、役目が首領でなくても（付いてくる人物・部隊の将）、体の反応の入れ物
	-- （Combat/ShoUke の newBody）へ首領の個体と同じく shuryo = true を渡す。のけぞりの窓が Hirumi 節の Shuryo になり、無双の
	-- 最終段の吹き飛びの倍率の種類（MusouFuttobi 節の Shuryo・Jonin）も首領の個体と同じになる。人物ごとの 1 つの源で、
	-- 付いてくる人物（Tsuiju.shuryoKakuKa）と上忍・首領の個体（Jonin.shuryoKakuKa）が同じ欄を読む（shuryoKakuKa）。
	-- 役目（首領として本陣にとどまる・型の表・能力値・名前の表記）は変えない。書かない人物は、役目が首領の時だけ首領の格
	shuryoKaku: boolean?,
	-- 名前の無い役で呼ぶ上忍・首領か（#483。試験の上忍・加勢の上忍・護衛・追手・搦手番・水門番・窮地の頭・鉄砲頭・灯を壊しに
	-- 来る隊の頭・影分身など）。敵軍の上忍と首領のうち、true でない人物にだけ、強さの組の既定（Config.luau の Stats 節の
	-- TsuyosaKihon）を掛ける（Jonin.kihonTsuyosaOf）。書かない人物は名前のある将
	yaku: boolean?,
	-- 将として倒れた時の見た目（#588。Taore の種類の名前）。書くと、倒れる体を寝かせて残す代わりに、その見た目を出して体を
	-- すぐ消す（Maruta は煙と丸太。変わり身）。撃破の数え方・知らせ・段の進みは変えない（JoninKotaiService が見た目だけ
	-- 差し替える）。出会いの ID ごとに書くので、同じ人物の別の出会いは変わらない。省くと今までどおり倒れる
	taore: Taore?,
}

local Characters = {}

-- ストーリーを持つクラン（出撃前の画面の札の順）。敵軍だけのクラン（NeNoKuni）は入れない
Characters.clanIds = { "Iga", "Koga", "Fuma", "Saika" } :: { ClanId }

-- クランの画面に出す名前
Characters.clanNames = {
	Iga = "伊賀",
	Koga = "甲賀",
	Fuma = "風魔",
	Saika = "雑賀",
	NeNoKuni = "根の国",
} :: { [ClanId]: string }

-- 奥義（忍術）の画面に出す名前。キャラクター定義の ougi の ID で引く
Characters.ougiNames = {
	Katon = "火遁",
	PoisonShuriken = "毒手裏剣",
	MutoDori = "大典太乱舞", -- 公式の刀の名前（NINJAMCP #038）から。周りを半球状に斬り刻む奥義で、公式の忍術の無刀取りは奥義の名前に合わない（本人の 2026-11-03）
	Kinton = "金遁",
	-- 於兎の口寄せ（将の於兎の乱舞と同じ名前。公式の忍術の「口寄せ」は 4 人が持つので、本作の ID にする。#596）
	Hyakutoso = "口寄せ・百兎走",
	-- 宇迦の九尾の焔（将の宇迦の乱舞と同じ名前。PM仮。#597）
	KyubiNoHomura = "九尾の焔",
	-- ネムの動植綵絵（公式の忍術の名前。#600）
	DoshokuSaie = "動植綵絵",
	RiriKuchiyose = "リーリーの口寄せ",
} :: { [string]: string }

-- キャラクターを選ぶ前のプレイヤーが使うキャラクター
Characters.DEFAULT_ID = "Jin"

local definitions: { [string]: Character } = {
	Jin = {
		id = "Jin",
		displayName = "刃",
		clan = "Iga",
		playable = true,
		bukishu = "Shuriken",
		buki = "Shuriken",
		ougi = "Katon",
		teBuki = "Kunai",
	},
	Torika = {
		id = "Torika",
		displayName = "酉花",
		clan = "Iga",
		playable = true,
		bukishu = "Doku",
		buki = "DokuShuriken",
		ougi = "PoisonShuriken",
		teBuki = false,
	},
	Sekishusai = {
		id = "Sekishusai",
		displayName = "石舟斎",
		clan = "Iga",
		playable = true,
		bukishu = "Katana",
		buki = "Oodenta",
		ougi = "MutoDori",
	},
	KanaOni = {
		id = "KanaOni",
		displayName = "金鬼",
		clan = "Iga",
		playable = true,
		bukishu = "Zanbato",
		buki = "Gyuto",
		ougi = "Kinton",
	},
	-- 甲賀の操作キャラクター（#596・#597）。将として出る同じ人物の ID（honnin）とは分け、体の型紙・顔・軌跡の色・構えは元の人物の行を
	-- 読む。技（武器種）・能力値・動きの表（Ugoki.SOSA）だけを操作用に持つ
	Oto = {
		id = "Oto",
		displayName = "於兎",
		honnin = "KariOto",
		clan = "Koga",
		playable = true,
		bukishu = "Makimono",
		buki = "Makimono",
		ougi = "Hyakutoso",
		initial = "兎",
	},
	Uka = {
		id = "Uka",
		displayName = "宇迦",
		honnin = "KariUka",
		clan = "Koga",
		playable = true,
		bukishu = "Gofu",
		buki = "Gofu",
		ougi = "KyubiNoHomura",
		initial = "宇",
	},
	-- ネム（#598。NINJAMCP #026）。将としては出ないので、体の型紙（assets/karada/Nemu.rbxmx）・顔・色・構えも自分の ID の行を持つ。
	-- 相棒のピヨチとウサピは Config.luau の Otomo 節
	Nemu = {
		id = "Nemu",
		displayName = "ネム",
		clan = "Koga",
		playable = true,
		bukishu = "Efude",
		buki = "Efude",
		ougi = "DoshokuSaie",
		initial = "ネ",
	},
	-- シャオラン（#599。NINJAMCP #028）。ネムと同じく自分の ID の行を持つ（体の型紙は assets/karada/Shaoran.rbxmx）。太極拳なので手には何も
	-- 持たない。相棒のパンダのリーリーは Config.luau の Otomo 節
	Shaoran = {
		id = "Shaoran",
		displayName = "シャオラン",
		clan = "Koga",
		playable = true,
		bukishu = "Taikyoku",
		teBuki = false,
		ougi = "RiriKuchiyose",
		initial = "シ",
	},
	Hayate = {
		id = "Hayate",
		displayName = "ハヤテ",
		clan = "Iga",
		playable = false,
	},
	-- カルマ（NINJAMCP #024 Karma。武器 鎖鎌）。伊賀第1ステージの敵軍の上忍（役は #143 の仮）。公式の絵のとおり左手に鎌、右手に分銅
	-- （#108 の PM判断 2026-11-02 23:00）。体は #143 の候補を取り込んだ型紙（assets/karada/Karma.rbxmx。頭は 0.60 倍、胴 0.78 倍、腕と脚 0.70 倍。採用は未決）
	Karma = {
		id = "Karma",
		displayName = "カルマ",
		clan = "Fuma",
		playable = false,
		buki = "Kama",
		teBuki = "Fundo",
		hidariBuki = "Kama",
	},
	-- アウン（NINJAMCP #029 Aum。武器 棍棒。アトザの弟）。伊賀第1ステージの敵軍の上忍（役は #143 の仮）。体を大きくして叩きつける
	-- 巨人の一撃を持つ（#108。カルマの次の1体）。体は #143 の候補を取り込んだ型紙（assets/karada/Aun.rbxmx。目の高さ 4.0、全高 5.50。
	-- 頭は 0.675 倍、胴と手足は 0.878 倍。採用は未決）
	Aun = {
		id = "Aun",
		displayName = "アウン",
		clan = "Fuma",
		playable = false,
		buki = "Club",
		initial = "ウ",
	},
	-- アトザ（NINJAMCP #013 Atoza。武器 棍棒。アウンの兄）。伊賀第1ステージの敵軍の首領（役は #143 の仮）。体は #143 の候補を取り込んだ
	-- 型紙（assets/karada/Atoza.rbxmx。目の高さ 4.0、全高 5.05。頭は 0.72 倍、胴と手足は 0.85 倍。採用は未決）
	Atoza = {
		id = "Atoza",
		displayName = "アトザ",
		clan = "Fuma",
		playable = false,
		buki = "Club",
		initial = "ト",
		-- 伊賀1 では敵軍の首領なので、付いてくる時（伊賀2）と味方の部隊の将の時（伊賀3）も首領の格（#215・#243）
		shuryoKaku = true,
	},
	-- 試験用ステージの敵軍の首領と上忍、味方軍の上忍。表示名の1文字目がそろって「試」になるので、ミニマップの頭文字を分ける。
	-- 戦場の名前は「試験の上忍」を縮めて「上忍1」「上忍3」、首領は「敵首領」（仮の名前。人選の確定で替える）
	ShikenShuryo = {
		id = "ShikenShuryo",
		displayName = "試験の首領",
		clan = "Fuma",
		playable = false,
		buki = "Ninjato",
		shiken = true,
		initial = "首",
		yaku = true,
	},
	ShikenJonin1 = {
		id = "ShikenJonin1",
		displayName = "試験の上忍1",
		clan = "Fuma",
		playable = false,
		buki = "Ninjato",
		shiken = true,
		initial = "一",
		bango = "1",
		yaku = true,
	},
	ShikenJonin2 = {
		id = "ShikenJonin2",
		displayName = "試験の上忍2",
		clan = "Fuma",
		playable = false,
		buki = "Ninjato",
		shiken = true,
		initial = "二",
		bango = "2",
		yaku = true,
	},
	ShikenJonin3 = {
		id = "ShikenJonin3",
		displayName = "試験の上忍3",
		clan = "Iga",
		playable = false,
		buki = "Ninjato",
		shiken = true,
		initial = "三",
		bango = "3",
		yaku = true,
	},
	-- 伊賀1 の崖上の部隊（Haichi の Teki6。#117）と、伊賀1・敗北確認（Stages.luau の Iga1Haiboku。#134）の崖下と川上の部隊を率いる敵軍の上忍
	ShikenJonin4 = {
		id = "ShikenJonin4",
		displayName = "試験の上忍4",
		clan = "Fuma",
		playable = false,
		buki = "Ninjato",
		shiken = true,
		initial = "四",
		bango = "4",
		yaku = true,
	},
	ShikenJonin5 = {
		id = "ShikenJonin5",
		displayName = "試験の上忍5",
		clan = "Fuma",
		playable = false,
		buki = "Ninjato",
		shiken = true,
		initial = "五",
		bango = "5",
		yaku = true,
	},
	-- 伊賀1の左に足す味方の上忍（#117 の PM判断 2026-11-04 09:02 の仮配役。固有名と台詞は本人のシナリオ待ち）
	ShikenJonin6 = {
		id = "ShikenJonin6",
		displayName = "試験の上忍6",
		clan = "Iga",
		playable = false,
		buki = "Ninjato",
		shiken = true,
		initial = "六",
		bango = "6",
		yaku = true,
	},
	-- 加勢の上忍（#134 の PM判断 2026-11-11。KaseiJonin.luau）。出撃した人数に応じて敵軍の拠点へ足す、物語を持たない汎用の上忍。
	-- 固有名と自分だけの台詞は持たず（倒れた時は名の無い上忍の組の台詞。#219）、試験の上忍と同じ扱い（shiken。体は軍の下忍の型紙、戦場の名前は「上忍7」）で、番号を続ける。
	-- ステージの NPC の表（Stages.luau の npcs）と配置の表（Haichi.luau）には書かない
	KaseiJonin1 = {
		id = "KaseiJonin1",
		displayName = "加勢の上忍1",
		clan = "Fuma",
		playable = false,
		buki = "Ninjato",
		shiken = true,
		initial = "七",
		bango = "7",
		yaku = true,
	},
	KaseiJonin2 = {
		id = "KaseiJonin2",
		displayName = "加勢の上忍2",
		clan = "Fuma",
		playable = false,
		buki = "Ninjato",
		shiken = true,
		initial = "八",
		bango = "8",
		yaku = true,
	},
	KaseiJonin3 = {
		id = "KaseiJonin3",
		displayName = "加勢の上忍3",
		clan = "Fuma",
		playable = false,
		buki = "Ninjato",
		shiken = true,
		initial = "九",
		bango = "9",
		yaku = true,
	},
	-- 伊賀2「伊賀の城 炎上」の灰箱（#159 の PM判断 2026-11-17 17:48「Use existing stand-ins only」「clearly marked placeholders」）の
	-- 仮の役。本番の体（#193）とモーション（#194）ができるまで、軍の下忍の型紙を借りて名前だけを付ける（kari）。本番の人物の ID
	-- （Kohaku・Ganzi・Sakuya）は体ができたときに足し、この 3 つは消す。
	-- 表示名は人物の名前そのまま（#195 の本人の試遊 2026-11-23「仮を外す」。前は頭に「仮」を付けた 3 文字だった）。首領の表記を
	-- 付けた「敵首領 岩爺」は、今の一番長い名前「味方首領 石舟斎」より短い。仮の役であることは kari の旗に残す。
	-- クランは灰箱の敵軍のクランに合わせた値（1つの軍は1クラン。Haichi.validate）。敵軍のクランは風魔（本人 2026-11-27）。
	-- 公式は、狐白が風魔、岩爺と咲耶が甲賀。最後に助けに来るアトザ（風魔）は、配置の部隊の将にせず、付いてくる人物
	-- （Dankai.luau の tsuiju）として伊賀の側に付く（2026-11-27）
	KariKohaku = {
		id = "KariKohaku",
		displayName = "狐白",
		clan = "Fuma",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "狐",
	},
	KariGanzi = {
		id = "KariGanzi",
		displayName = "岩爺",
		clan = "Fuma",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "岩",
	},
	KariSakuya = {
		id = "KariSakuya",
		displayName = "咲耶",
		clan = "Fuma",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "咲",
	},
	-- 伊賀2 の新しい配置の灰箱（Stages.luau の Iga2Shin。#159 の PM判断 2026-11-20）の仮の役。同じ人物が段ごとに別の出会いとして
	-- 出るので、出会いごとに ID を分ける（撃破の記録を出会いで分ける。Dankai.luau）。2 度目の出会いも表示名は同じ
	--   人物の名前で（#195。前は末尾に「二」を付けた）、honnin に最初の出会いの ID を書く。ミニマップの頭文字（initial）は出会いで分けたまま。
	-- - KariGanzi（五の砦）と KariGanziAto・KariSakuyaAto・KariKohakuAto（七の砦）
	-- - KariGanziGen1〜3 は十一の砦の罠で 3 人同時に出る岩爺（幻術。本人の指示 2026-11-27「岩爺が3人出てくる形」）。
	--   七の砦の岩爺（KariGanziAto）の写しで、表示名も同じ。ミニマップの頭文字だけ分ける
	-- - KariGoei1・2 は五の砦で岩爺に付く上忍、KariOite1〜3 は一の砦から湧く追手の上忍（名前の無い上忍。役で呼ぶ「護衛」「近習」「追手甲」〜「追手丙」）
	-- - KariRei・KariYui・KariAnne・KariShion は、助けた後にリーダーへ付いてくる伊賀の 4 人（TsuijuService。体力を持ち、近くの下忍を斬る仮の姿）
	KariGanziAto = {
		id = "KariGanziAto",
		displayName = "岩爺",
		honnin = "KariGanzi",
		clan = "Fuma",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "爺",
	},
	KariGanziGen1 = {
		id = "KariGanziGen1",
		displayName = "岩爺",
		honnin = "KariGanzi",
		clan = "Fuma",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "幻",
	},
	KariGanziGen2 = {
		id = "KariGanziGen2",
		displayName = "岩爺",
		honnin = "KariGanzi",
		clan = "Fuma",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "影",
	},
	KariGanziGen3 = {
		id = "KariGanziGen3",
		displayName = "岩爺",
		honnin = "KariGanzi",
		clan = "Fuma",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "朧",
	},
	KariSakuyaAto = {
		id = "KariSakuyaAto",
		displayName = "咲耶",
		honnin = "KariSakuya",
		clan = "Fuma",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "耶",
	},
	KariKohakuAto = {
		id = "KariKohakuAto",
		displayName = "狐白",
		honnin = "KariKohaku",
		clan = "Fuma",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "白",
	},
	KariGoei1 = {
		id = "KariGoei1",
		displayName = "護衛",
		clan = "Fuma",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "護",
		yaku = true,
	},
	KariGoei2 = {
		id = "KariGoei2",
		displayName = "近習",
		clan = "Fuma",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "近",
		yaku = true,
	},
	KariOite1 = {
		id = "KariOite1",
		displayName = "追手甲",
		clan = "Fuma",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "甲",
		yaku = true,
	},
	KariOite2 = {
		id = "KariOite2",
		displayName = "追手乙",
		clan = "Fuma",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "乙",
		yaku = true,
	},
	KariOite3 = {
		id = "KariOite3",
		displayName = "追手丙",
		clan = "Fuma",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "丙",
		yaku = true,
	},
	-- 無限の追手（#212。本人の依頼 2026-11-29「1分間に一回左側の敵拠点から、追手の上忍が無限にわいて来る」。Dankai.luau の
	-- oiteMugen）の名の無い上忍の枠（追手甲〜丙と同じ体・型）。倒されたら同じ ID で出し直すので、同時に出る数だけ持つ。
	-- 五の砦の岩爺を倒した後に出る咲耶と狐白は、最初の出会いの ID（KariSakuya・KariKohaku）をそのまま出し直す
	KariMugen1 = {
		id = "KariMugen1",
		displayName = "追手丁",
		clan = "Fuma",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "丁",
		yaku = true,
	},
	KariMugen2 = {
		id = "KariMugen2",
		displayName = "追手戊",
		clan = "Fuma",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "戊",
		yaku = true,
	},
	KariRei = {
		id = "KariRei",
		displayName = "令",
		clan = "Iga",
		playable = false,
		buki = "Ninjato",
		-- 右手に逆手で持つ匕首（#210。付いてくる人物の体に付ける。Config の Tsuiju 節の Kata の Buki）
		teBuki = "Aikuchi",
		kari = true,
		initial = "令",
	},
	KariYui = {
		id = "KariYui",
		displayName = "結",
		clan = "Iga",
		playable = false,
		buki = "Ninjato",
		-- 右手に扇子を持つ（#208。付いてくる人物の体に付ける。Tsuiju 節の Kata の Buki）
		teBuki = "Sensu",
		kari = true,
		initial = "結",
	},
	KariAnne = {
		id = "KariAnne",
		displayName = "餡音",
		clan = "Iga",
		playable = false,
		buki = "Ninjato",
		-- 右手に団子の串を持つ（#207。付いてくる人物の体に付ける。Config の Tsuiju 節の Kata の Buki）
		teBuki = "Dango",
		kari = true,
		initial = "餡",
	},
	KariShion = {
		id = "KariShion",
		displayName = "紫苑",
		clan = "Iga",
		playable = false,
		buki = "Ninjato",
		-- 両手の鉤爪（#209。付いてくる人物の体に付ける。Config の Tsuiju 節の Kata の Buki）
		teBuki = "Kagizume",
		hidariBuki = "Kagizume",
		kari = true,
		initial = "紫",
	},
	-- 伊賀3「甲賀の城 総攻め」の骨組み（Stages.luau の Iga3。#159 の PM判断 2026-12-03 14:20）の敵軍（甲賀）の仮の役。
	-- 1つの軍は1クラン（Haichi.validate）なので、甲賀軍の部隊の将には甲賀の ID が要る（今までの Kari* は伊賀2 の敵軍に
	-- 合わせた風魔）。岩爺と咲耶は伊賀2 と同じ人物の別の出会い（honnin。顔・退避の台詞の組は人物で引く。体・型・動きは
	-- ID で引く表に行を足してある: Stages.luau の karada、Config.luau の Kata 節の Kojin・Hamari・Kari、Ugoki.luau の HITO）。
	-- 公式のクランは 2 人とも甲賀
	-- - KariGanziJo は本丸の総大将（最後の段で倒す相手）、KariSakuyaJo は東曲輪の将
	-- - KariOto・KariUka は 2 段の奇襲の将（本人の確定 2026-12-03「西に於兎の伏兵、東に宇迦の油の火」）。KariKogaBan1〜3 は
	--   3 段の搦手門・大手門・水門の前の将（於兎・宇迦のほかの新しい敵将 3 人の場所。誰をどの門に置くかは未決なので、
	--   名前は役で呼ぶ）。於兎・宇迦は伊賀3 で自分の型紙を着る（#250。Stages.luau の karada）。大手番は伊賀3 でコンガの型紙、二丸番はイズナの型紙を着る（#250。コンガの門は仮の割り当て）。搦手番と水門番は甲賀の下忍の型紙を借りる（JoninKarada.kariKaradaOf）。本番の顔・武器・型は
	--   確定の「分ける作業」の 8・9 で作り、この 5 つは消す
	KariGanziJo = {
		id = "KariGanziJo",
		displayName = "岩爺",
		honnin = "KariGanzi",
		clan = "Koga",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "翁",
	},
	KariSakuyaJo = {
		id = "KariSakuyaJo",
		displayName = "咲耶",
		honnin = "KariSakuya",
		clan = "Koga",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "姫",
	},
	KariOto = {
		id = "KariOto",
		displayName = "於兎",
		clan = "Koga",
		playable = false,
		buki = "Ninjato",
		teBuki = "Makimono",
		kari = true,
		initial = "兎",
	},
	-- おえん（#270 の PM判断 2026-12-04 13:20。体は #250 で 2026-12-04 に自分の型紙にした）。伊賀3 の 5 段の奥曲輪の大伏兵の
	-- 罠の主（#343。Dankai.luau の窮地の行の nushi。大伏兵が発動した時に中の櫓台に出て、倒すと囲まれている将が全員自由に
	-- なる）。前は大手曲輪の奥で、生きている間は敵の罠を掛け直した（Wana.luau。#342 で外した）
	KariOen = {
		id = "KariOen",
		displayName = "おえん",
		clan = "Koga",
		playable = false,
		buki = "Ninjato",
		teBuki = "OiIto",
		kari = true,
		initial = "艶",
	},
	KariUka = {
		id = "KariUka",
		displayName = "宇迦",
		clan = "Koga",
		playable = false,
		buki = "Ninjato",
		teBuki = "Gofu",
		kari = true,
		initial = "宇",
	},
	KariKogaBan1 = {
		id = "KariKogaBan1",
		displayName = "搦手番",
		clan = "Koga",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "搦",
		yaku = true,
	},
	KariKogaBan2 = {
		id = "KariKogaBan2",
		displayName = "コンガ",
		clan = "Koga",
		playable = false,
		buki = "Ninjato",
		teBuki = false,
		kari = true,
		initial = "剛",
	},
	KariKogaBan3 = {
		id = "KariKogaBan3",
		displayName = "水門番",
		clan = "Koga",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "水",
		yaku = true,
	},
	-- 伊賀3 の 4 段の倒せない強敵「狐白でない者」（#249。狐白の体と型。正体と決着は伊賀4）。敵軍は甲賀で、この人物は風魔
	-- なので、伊賀3 の敵軍の連合のクラン（Stages.luau の rengo.tekigun）に風魔を書いて部隊の将にしている
	KariKohakuJo = {
		id = "KariKohakuJo",
		displayName = "狐白",
		honnin = "KariKohaku",
		clan = "Fuma",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "偽",
	},
	-- 二の丸門の番の将（#245。イズナ。6 段で倒すと二の丸門が開く。本人 2026-12-28）
	KariKogaBan4 = {
		id = "KariKogaBan4",
		displayName = "イズナ",
		clan = "Koga",
		playable = false,
		buki = "Ninjato",
		teBuki = false,
		kari = true,
		initial = "管",
	},
	-- 窮地（#339。Kyuchi.luau）で味方の将を囲む伏兵の頭（名の無い甲賀の上忍）。西は於兎の伏兵、東は宇迦の伏兵（狐火）。
	-- 体は甲賀の下忍の型紙を借り、型は名の無い上忍の共通の型。倒すと残った伏兵は敗走し、囲まれた将が自由になる。
	-- 同じ戦場に 2 人出るので名前を分ける（名前が重なってよいのは同じ人物の出会いどうしだけ）
	KariKakomi1 = {
		id = "KariKakomi1",
		displayName = "伏兵頭",
		clan = "Koga",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "伏",
		yaku = true,
	},
	KariKakomi2 = {
		id = "KariKakomi2",
		displayName = "狐火頭",
		clan = "Koga",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "火",
		yaku = true,
	},
	-- 奥曲輪の大伏兵（#343。おえんの糸）で、3 つの戦線の将を 1 人ずつ囲む伏兵の頭（名の無い甲賀の上忍。上の 2 人と同じ扱い）。
	-- 同じ戦場に 3 人出るので名前と頭文字を分ける（名前は 3 字まで。会話の枠の名前の幅 KaiwaWaku.spec）。おえんを倒すと、
	-- 囲んでいる頭は幻として消える（Kyuchi.luau の罠の主）
	KariKakomi3 = {
		id = "KariKakomi3",
		displayName = "西糸頭",
		clan = "Koga",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "西",
		yaku = true,
	},
	KariKakomi4 = {
		id = "KariKakomi4",
		displayName = "中糸頭",
		clan = "Koga",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "中",
		yaku = true,
	},
	KariKakomi5 = {
		id = "KariKakomi5",
		displayName = "東糸頭",
		clan = "Koga",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "東",
		yaku = true,
	},
	-- 伊賀4「雑賀の山の決戦」（#398 #399。Stages.luau の Iga4）の仮の役。
	-- - KariGanziRen・KariSakuyaRen は、連合軍の味方の将として出る岩爺と咲耶（伊賀2・3 と同じ人物の別の出会い。honnin。
	--   顔・退避の台詞の組は人物で引く。体・型・動きは ID で引く表に、同じ表を指す行を足してある: Stages.luau の karada、
	--   Config.luau の終わりの Kata 節の Kojin・Hamari・Kari、Ugoki.luau の HITO。型の表は写さない）。公式のクランは 2 人とも
	--   甲賀で、伊賀4 の味方軍の連合のクラン（Stages.luau の rengo.mikatagun）に甲賀を書いて部隊の将にしている。岩爺は
	--   アトザと同じ首領の格の人物（shuryoKaku。docs/map/iga-4.md）
	-- - KariKohakuSai は、雑賀の副将として東の山に陣を張る狐白（伊賀2・3 と同じ体・型・動き。同じ表を指す行を足してある）。
	--   敵軍は雑賀で、この人物は風魔なので、敵軍の連合のクラン（Stages.luau の rengo.tekigun）に風魔を書いている
	-- - 雑賀の敵将（総大将の孫市・弁天・凪紗・イチヤ・久遠・瀬織）は、名前と拠点だけ先に置いた仮の役（#399）。体は伊賀4 で
	--   自分の型紙（#408。Stages.luau の karada）。型紙を組めていない間は雑賀の下忍の型紙を借りる（Config.luau の
	--   Appearance 節の KariKaradaClan）。持ち物は公式の武器（docs/story/roster.md）の見た目（#408。Buki.luau の mitame）:
	--   孫市は両手に拳銃、弁天は右手に撥・左手に三味線、凪紗（と影分身）は巻物、イチヤは筆、瀬織は木槌。久遠は何も持たない
	--   （両手に鬼火をまとう。#463 の動き）。武器種（buki）は仮の忍者刀のまま。顔・型は #409〜#414・#460・#463
	-- - KariTeppo1〜8 は鉄砲頭（柵 3・尾根 2・本山 2・狐白の陣 1 の鉄砲隊を率いる。名の無い雑賀の上忍で、体は 8 人で 1 つの
	--   鉄砲頭の型紙（#408）、型は共通の型）。同じ戦場に 8 人出るので、名前と頭文字を持ち場で分ける（名前は 3 字まで）。鉄砲の能力は #402
	KariGanziRen = {
		id = "KariGanziRen",
		displayName = "岩爺",
		honnin = "KariGanzi",
		clan = "Koga",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "老",
		shuryoKaku = true,
	},
	KariSakuyaRen = {
		id = "KariSakuyaRen",
		displayName = "咲耶",
		honnin = "KariSakuya",
		clan = "Koga",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "華",
	},
	KariKohakuSai = {
		id = "KariKohakuSai",
		displayName = "狐白",
		honnin = "KariKohaku",
		clan = "Fuma",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "副",
	},
	-- 甲賀1「消えた咲耶」（#586。Stages.luau の Koga1）の出会いの ID。どれも過去のステージに出た人物の別の出会い（honnin）で、
	-- 体・型・動きは元の人物と同じ表を指す（Config.luau の末尾・Ugoki.HITO・Stages の karada。表は写さない）。
	-- - KariSakuyaKo は味方軍（甲賀）の首領の咲耶（奥の砦で囲まれている）
	-- - KariOtoKo・KariUkaKo・KariKongaKo は味方の上忍の於兎・宇迦・コンガ（伊賀3 では敵将）
	-- - KariKohakuKo は 3 段で奥の砦に出る狐白、KariKohakuBun は東の陣の狐白の分身（名前の表示も「狐白」）。敵軍は根の国で、
	--   この人物は風魔なので、甲賀1 の敵軍の連合のクラン（Stages.luau の rengo.tekigun）に風魔を書いて部隊の将にしている
	KariSakuyaKo = {
		id = "KariSakuyaKo",
		displayName = "咲耶",
		honnin = "KariSakuya",
		clan = "Koga",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "咲",
	},
	KariOtoKo = {
		id = "KariOtoKo",
		displayName = "於兎",
		honnin = "KariOto",
		clan = "Koga",
		playable = false,
		buki = "Ninjato",
		teBuki = "Makimono",
		kari = true,
		initial = "兎",
	},
	KariUkaKo = {
		id = "KariUkaKo",
		displayName = "宇迦",
		honnin = "KariUka",
		clan = "Koga",
		playable = false,
		buki = "Ninjato",
		teBuki = "Gofu",
		kari = true,
		initial = "宇",
	},
	-- 甲賀3 の味方の上忍のイズナ（伊賀3 では二の丸門の番の将 KariKogaBan4。#707）
	KariIzunaKo = {
		id = "KariIzunaKo",
		displayName = "イズナ",
		honnin = "KariKogaBan4",
		clan = "Koga",
		playable = false,
		buki = "Ninjato",
		teBuki = false,
		kari = true,
		initial = "管",
	},
	KariKongaKo = {
		id = "KariKongaKo",
		displayName = "コンガ",
		honnin = "KariKogaBan2",
		clan = "Koga",
		playable = false,
		buki = "Ninjato",
		teBuki = false,
		kari = true,
		initial = "剛",
	},
	KariKohakuKo = {
		id = "KariKohakuKo",
		displayName = "狐白",
		honnin = "KariKohaku",
		clan = "Fuma",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "狐",
	},
	KariKohakuBun = {
		id = "KariKohakuBun",
		displayName = "狐白",
		honnin = "KariKohaku",
		clan = "Fuma",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "東",
		-- 分身は、倒すと煙を残して丸太に変わる（#588。狐白の忍術は変わり身）
		taore = "Maruta",
	},
	-- 操作キャラクターに選ばれた味方の将の代わりに、その隊を率いる名前の無い上忍（#595。KawariJonin.luau）。役で呼び、体はクランの
	-- 下忍の型紙を借りる。ステージの NPC の表（Stages.luau の npcs）と配置の表（Haichi.luau）には書かない
	KawariKoga1 = {
		id = "KawariKoga1",
		displayName = "一番隊頭",
		clan = "Koga",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "一",
		yaku = true,
	},
	KawariKoga2 = {
		id = "KawariKoga2",
		displayName = "二番隊頭",
		clan = "Koga",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "二",
		yaku = true,
	},
	-- ゴコウ（#585。NINJAMCP #040 の百足の忍。根の国）。甲賀1 の西の陣の将。名乗らないので名前の表示は「？？？」（PM仮）。
	-- 体は自分の型紙（#589。Stages.luau の karada）で、両手に小刀。型は自分の型（#591。Config.luau の Kata 節の Kojin）
	KariGoko = {
		id = "KariGoko",
		displayName = "？？？",
		clan = "NeNoKuni",
		playable = false,
		buki = "Ninjato",
		teBuki = "Kogatana",
		hidariBuki = "Kogatana",
		kari = true,
		initial = "？",
	},
	-- 甲賀2「岩爺の追撃」（#658。Stages.luau の Koga2）の出会いの ID。岩爺・咲耶・狐白は過去のステージに出た人物の別の出会いで
	-- （honnin）、体・型・動きは ID で引く表に同じ表を指す行を足してある。於兎・宇迦・コンガ・ゴコウは甲賀1 と同じ ID
	-- - KariGanziKo: 味方軍（甲賀）の首領。首領の格の人物（shuryoKaku）
	-- - KariSakuyaNe・KariKohakuNe: 船待ちの残り 1 分半に出る、倒せない咲耶と倒せる狐白（Dankai.luau の kyoteki）。敵軍は根の国で、2 人は
	--   風魔の人物なので、敵軍の連合のクラン（Stages.luau の rengo）に風魔を書く
	-- - KariShinra: シンラ（NINJAMCP #041。根の国の発明家）。名乗らないので名前の表示は「？？？」（#656 の PM仮）。手には何も
	--   持たず、右の肩の上に鬼兜が浮く（#661。Config.luau の Otomo 節）。型は自分の型（#662。Config.luau の Kata 節の Kojin）
	-- - KariNe*: 名の無い根の国の上忍。中の陣の番頭 2 人・大軍の陣頭 4 人・於兎と宇迦を囲む伏兵の頭 2 人・谷の奥の追手の頭 3 人。
	--   同じ戦場に出るので名前と頭文字を分ける（名前は 3 字まで）
	-- - KariKohakuBunNe1・2: コンガを囲む狐白の分身 2 体（#665。体・型・強さの組は甲賀1 の分身と同じ）
	-- - KariGokoSai・KariShinraSai: 船へ向かう道の関で待つ、2 度目のゴコウとシンラ（#678）。撃破は番の前でも覚えるので、始めの
	--   戦いと同じ ID にすると、関の段が始まった時に済んでしまう。手の武器は honnin へ読み替わらないので、本人と同じ欄を書く
	KariGanziKo = {
		id = "KariGanziKo",
		displayName = "岩爺",
		honnin = "KariGanzi",
		clan = "Koga",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "岩",
		shuryoKaku = true,
	},
	KariSakuyaNe = {
		id = "KariSakuyaNe",
		displayName = "咲耶",
		honnin = "KariSakuya",
		clan = "Fuma",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "咲",
	},
	KariKohakuNe = {
		id = "KariKohakuNe",
		displayName = "狐白",
		honnin = "KariKohaku",
		clan = "Fuma",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "狐",
	},
	KariShinra = {
		id = "KariShinra",
		displayName = "？？？",
		clan = "NeNoKuni",
		playable = false,
		buki = "Ninjato",
		teBuki = false,
		kari = true,
		initial = "？",
	},
	KariGokoSai = {
		id = "KariGokoSai",
		displayName = "？？？",
		honnin = "KariGoko",
		clan = "NeNoKuni",
		playable = false,
		buki = "Ninjato",
		teBuki = "Kogatana",
		hidariBuki = "Kogatana",
		kari = true,
		initial = "？",
	},
	KariShinraSai = {
		id = "KariShinraSai",
		displayName = "？？？",
		honnin = "KariShinra",
		clan = "NeNoKuni",
		playable = false,
		buki = "Ninjato",
		teBuki = false,
		kari = true,
		initial = "？",
	},
	KariNeHira1 = {
		id = "KariNeHira1",
		displayName = "東番頭",
		clan = "NeNoKuni",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "東",
		yaku = true,
	},
	KariNeHira2 = {
		id = "KariNeHira2",
		displayName = "西番頭",
		clan = "NeNoKuni",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "西",
		yaku = true,
	},
	KariNeJin1 = {
		id = "KariNeJin1",
		displayName = "先陣頭",
		clan = "NeNoKuni",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "先",
		yaku = true,
	},
	KariNeJin2 = {
		id = "KariNeJin2",
		displayName = "二陣頭",
		clan = "NeNoKuni",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "二",
		yaku = true,
	},
	KariNeJin3 = {
		id = "KariNeJin3",
		displayName = "三陣頭",
		clan = "NeNoKuni",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "三",
		yaku = true,
	},
	KariNeJin4 = {
		id = "KariNeJin4",
		displayName = "四陣頭",
		clan = "NeNoKuni",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "四",
		yaku = true,
	},
	KariNeFuse1 = {
		id = "KariNeFuse1",
		displayName = "東伏頭",
		clan = "NeNoKuni",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "伏",
		yaku = true,
	},
	KariNeFuse2 = {
		id = "KariNeFuse2",
		displayName = "西伏頭",
		clan = "NeNoKuni",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "潜",
		yaku = true,
	},
	KariNeFuse3 = {
		id = "KariNeFuse3",
		displayName = "東追頭",
		clan = "NeNoKuni",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "追",
		yaku = true,
	},
	KariNeFuse4 = {
		id = "KariNeFuse4",
		displayName = "西追頭",
		clan = "NeNoKuni",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "駆",
		yaku = true,
	},
	KariNeFuse5 = {
		id = "KariNeFuse5",
		displayName = "中追頭",
		clan = "NeNoKuni",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "迫",
		yaku = true,
	},
	KariKohakuBunNe1 = {
		id = "KariKohakuBunNe1",
		displayName = "狐白",
		honnin = "KariKohaku",
		clan = "Fuma",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "影",
		-- 甲賀1 の分身と同じく、倒すと煙を残して丸太に変わる（#588）
		taore = "Maruta",
	},
	KariKohakuBunNe2 = {
		id = "KariKohakuBunNe2",
		displayName = "狐白",
		honnin = "KariKohaku",
		clan = "Fuma",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "幻",
		-- 甲賀1 の分身と同じく、倒すと煙を残して丸太に変わる（#588）
		taore = "Maruta",
	},
	-- 9 段の裏切り（#415）で絵巻蔵に現れる狐白（狐白の陣の狐白 KariKohakuSai とは別の出会いの ID。体・型・動きは同じ表を指す）
	KariKohakuUra = {
		id = "KariKohakuUra",
		displayName = "狐白",
		honnin = "KariKohaku",
		clan = "Fuma",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "裏",
	},
	KariMagoichi = {
		id = "KariMagoichi",
		displayName = "孫市",
		clan = "Saika",
		playable = false,
		buki = "Ninjato",
		teBuki = "Kenju",
		hidariBuki = "Kenju",
		kari = true,
		initial = "孫",
	},
	KariBenten = {
		id = "KariBenten",
		displayName = "弁天",
		clan = "Saika",
		playable = false,
		buki = "Ninjato",
		teBuki = "Bachi",
		hidariBuki = "Shamisen",
		kari = true,
		initial = "弁",
	},
	KariNagisa = {
		id = "KariNagisa",
		displayName = "凪紗",
		clan = "Saika",
		playable = false,
		buki = "Ninjato",
		teBuki = "NagisaMakimono",
		kari = true,
		initial = "凪",
	},
	KariIchiya = {
		id = "KariIchiya",
		displayName = "イチヤ",
		clan = "Saika",
		playable = false,
		buki = "Ninjato",
		teBuki = "Fude",
		kari = true,
		initial = "伝",
	},
	-- 最後の祈り（#505）で祭壇へ鉄砲隊を率いて来るイチヤ（中の柵のイチヤ KariIchiya とは別の出会いの ID。体・型・動きは同じ表を指す）
	KariIchiyaInori = {
		id = "KariIchiyaInori",
		displayName = "イチヤ",
		honnin = "KariIchiya",
		clan = "Saika",
		playable = false,
		buki = "Ninjato",
		teBuki = "Fude",
		kari = true,
		initial = "伝",
	},
	KariKuon = {
		id = "KariKuon",
		displayName = "久遠",
		clan = "Saika",
		playable = false,
		buki = "Ninjato",
		teBuki = false,
		kari = true,
		initial = "久",
	},
	KariSeori = {
		id = "KariSeori",
		displayName = "瀬織",
		clan = "Saika",
		playable = false,
		buki = "Ninjato",
		teBuki = "Kizuchi",
		kari = true,
		initial = "瀬",
	},
	KariTeppo1 = {
		id = "KariTeppo1",
		displayName = "西柵頭",
		clan = "Saika",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "西",
		yaku = true,
	},
	KariTeppo2 = {
		id = "KariTeppo2",
		displayName = "中柵頭",
		clan = "Saika",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "中",
		yaku = true,
	},
	KariTeppo3 = {
		id = "KariTeppo3",
		displayName = "東柵頭",
		clan = "Saika",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "東",
		yaku = true,
	},
	KariTeppo4 = {
		id = "KariTeppo4",
		displayName = "尾口頭",
		clan = "Saika",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "口",
		yaku = true,
	},
	KariTeppo5 = {
		id = "KariTeppo5",
		displayName = "尾根頭",
		clan = "Saika",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "尾",
		yaku = true,
	},
	KariTeppo6 = {
		id = "KariTeppo6",
		displayName = "櫓頭",
		clan = "Saika",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "櫓",
		yaku = true,
	},
	KariTeppo8 = {
		id = "KariTeppo8",
		displayName = "東山頭",
		clan = "Saika",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "山",
		yaku = true,
	},
	-- 伊賀4 の雨乞いの祭壇の灯を壊しに来る隊の将（#405。段の効果で祭壇のそばに出る待つ部隊。どれも名の無い雑賀の上忍で、体は
	-- 雑賀の下忍の型紙、型は共通の型。仮の役）。KariFuse は伏せ鉄砲の頭（物見の策を落とした時だけ、雨乞いがばれて
	-- 送られて来る。名前は #491 で伏撃頭から急襲頭）、KariBetsu は
	-- 尾根の鉄砲隊の別働の頭（陽動の策を落とした時だけ出る）、KariYobi はイチヤが呼ぶ鉄砲隊の頭、KariKage1・2 は凪紗の
	-- 影分身（体は伊賀4 で凪紗の型紙。#408。型は #411。同じ戦場に 2 人出るので、名前と頭文字を分ける）
	KariFuse = {
		id = "KariFuse",
		displayName = "急襲頭",
		clan = "Saika",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "急",
		yaku = true,
	},
	KariBetsu = {
		id = "KariBetsu",
		displayName = "別働頭",
		clan = "Saika",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "別",
		yaku = true,
	},
	KariYobi = {
		id = "KariYobi",
		displayName = "増援頭",
		clan = "Saika",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "増",
		yaku = true,
	},
	-- 最後の祈り（#505）でイチヤと一緒に祭壇へ押し寄せる鉄砲隊の頭（名の無い雑賀の上忍。体は雑賀の下忍の型紙、型は共通の型）
	KariYosete = {
		id = "KariYosete",
		displayName = "寄手頭",
		clan = "Saika",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "寄",
		yaku = true,
	},
	-- 最後の祈り（#532。本人 2026-12-13「足して」）で、鉄砲隊の前を祭壇へ斬り込む刀の隊 2 つの頭（寄手頭と同じ作り）
	KariKirikomi = {
		id = "KariKirikomi",
		displayName = "切込頭",
		clan = "Saika",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "切",
		yaku = true,
	},
	KariTotsugeki = {
		id = "KariTotsugeki",
		displayName = "突撃頭",
		clan = "Saika",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "突",
		yaku = true,
	},
	KariKage1 = {
		id = "KariKage1",
		displayName = "影の壱",
		clan = "Saika",
		playable = false,
		buki = "Ninjato",
		teBuki = "NagisaMakimono",
		kari = true,
		initial = "壱",
		yaku = true,
	},
	KariKage2 = {
		id = "KariKage2",
		displayName = "影の弐",
		clan = "Saika",
		playable = false,
		buki = "Ninjato",
		teBuki = "NagisaMakimono",
		kari = true,
		initial = "弐",
		yaku = true,
	},
	-- 伊賀4 の罠（#407）の窮地の伏兵の頭（Dankai.luau の Iga4 の kyuchi の行の、囲む待つ部隊の将。どれも名の無い雑賀の上忍で、
	-- 体は雑賀の下忍の型紙、型は共通の型。仮の役）。KariFuseKusa・KariFuseSawa は 2 段の伏せ鉄砲の鉄砲頭（西の物見台への
	-- 草むら・東の沢）、KariKuonFuse1〜3 は 3 段の久遠の伏兵の頭（陽動のアトザ・アウン・カルマを 1 人ずつ囲む）
	KariFuseKusa = {
		id = "KariFuseKusa",
		displayName = "草伏頭",
		clan = "Saika",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "草",
		yaku = true,
	},
	KariFuseSawa = {
		id = "KariFuseSawa",
		displayName = "沢伏頭",
		clan = "Saika",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "沢",
		yaku = true,
	},
	KariKuonFuse1 = {
		id = "KariKuonFuse1",
		displayName = "伏の甲",
		clan = "Saika",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "甲",
		yaku = true,
	},
	KariKuonFuse2 = {
		id = "KariKuonFuse2",
		displayName = "伏の乙",
		clan = "Saika",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "乙",
		yaku = true,
	},
	KariKuonFuse3 = {
		id = "KariKuonFuse3",
		displayName = "伏の丙",
		clan = "Saika",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "丙",
		yaku = true,
	},
	-- 甲賀3「望まぬ進軍」（#694。Stages.luau の Koga3）の出会いの ID。敵軍は伊賀で、令が首領。4 人と金鬼は過去のステージ（金鬼は操作
	-- キャラクター）と同じ人物なので、体・型・動きは元の人物の同じ表を使う
	KariReiIga = {
		id = "KariReiIga",
		displayName = "令",
		honnin = "KariRei",
		clan = "Iga",
		playable = false,
		buki = "Ninjato",
		teBuki = "Aikuchi",
		kari = true,
		initial = "令",
	},
	KariYuiIga = {
		id = "KariYuiIga",
		displayName = "結",
		honnin = "KariYui",
		clan = "Iga",
		playable = false,
		buki = "Ninjato",
		teBuki = "Sensu",
		kari = true,
		initial = "結",
	},
	KariAnneIga = {
		id = "KariAnneIga",
		displayName = "餡音",
		honnin = "KariAnne",
		clan = "Iga",
		playable = false,
		buki = "Ninjato",
		teBuki = "Dango",
		kari = true,
		initial = "餡",
	},
	KariShionIga = {
		id = "KariShionIga",
		displayName = "紫苑",
		honnin = "KariShion",
		clan = "Iga",
		playable = false,
		buki = "Ninjato",
		teBuki = "Kagizume",
		hidariBuki = "Kagizume",
		kari = true,
		initial = "紫",
	},
	KariKanaOniIga = {
		id = "KariKanaOniIga",
		displayName = "金鬼",
		honnin = "KanaOni",
		clan = "Iga",
		playable = false,
		buki = "Gyuto",
		kari = true,
		initial = "金",
	},
	-- 石舟斎（#708。五の砦。体と武器は操作キャラクターの石舟斎と同じ）
	KariSekishusaiIga = {
		id = "KariSekishusaiIga",
		displayName = "石舟斎",
		honnin = "Sekishusai",
		clan = "Iga",
		playable = false,
		buki = "Oodenta",
		kari = true,
		initial = "石",
	},
	-- 名の無い伊賀の上忍。城の外の陣 3・一の砦・六の砦・火をつける所 3（体はクランの下忍の型紙。Appearance 節の KariKaradaClan）
	KariIgaNishi = {
		id = "KariIgaNishi",
		displayName = "西林頭",
		clan = "Iga",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "林",
		yaku = true,
	},
	KariIgaMae = {
		id = "KariIgaMae",
		displayName = "前陣頭",
		clan = "Iga",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "前",
		yaku = true,
	},
	KariIgaHigashi = {
		id = "KariIgaHigashi",
		displayName = "東野頭",
		clan = "Iga",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "野",
		yaku = true,
	},
	KariIgaOte = {
		id = "KariIgaOte",
		displayName = "大手頭",
		clan = "Iga",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "大",
		yaku = true,
	},
	KariIgaRoku = {
		id = "KariIgaRoku",
		displayName = "六砦頭",
		clan = "Iga",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "六",
		yaku = true,
	},
	KariIgaHi1 = {
		id = "KariIgaHi1",
		displayName = "櫓番頭",
		clan = "Iga",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "櫓",
		yaku = true,
	},
	KariIgaHi2 = {
		id = "KariIgaHi2",
		displayName = "二重番頭",
		clan = "Iga",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "重",
		yaku = true,
	},
	KariIgaHi3 = {
		id = "KariIgaHi3",
		displayName = "長屋番頭",
		clan = "Iga",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "長",
		yaku = true,
	},
	-- 取り返した拠点 6 つを守る主力の先手。名札はどれも「ハヤテ隊」（#690 の本人 2026-12-31）。同じ戦場で名前が重なってよいのは同じ人物の
	-- 出会いどうしなので、2 人目からは honnin を 1 人目にする
	KariHayateTai1 = {
		id = "KariHayateTai1",
		displayName = "ハヤテ隊",
		clan = "Iga",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "疾",
		yaku = true,
	},
	KariHayateTai2 = {
		id = "KariHayateTai2",
		displayName = "ハヤテ隊",
		honnin = "KariHayateTai1",
		clan = "Iga",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "疾",
		yaku = true,
	},
	KariHayateTai3 = {
		id = "KariHayateTai3",
		displayName = "ハヤテ隊",
		honnin = "KariHayateTai1",
		clan = "Iga",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "疾",
		yaku = true,
	},
	KariHayateTai4 = {
		id = "KariHayateTai4",
		displayName = "ハヤテ隊",
		honnin = "KariHayateTai1",
		clan = "Iga",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "疾",
		yaku = true,
	},
	KariHayateTai5 = {
		id = "KariHayateTai5",
		displayName = "ハヤテ隊",
		honnin = "KariHayateTai1",
		clan = "Iga",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "疾",
		yaku = true,
	},
	KariHayateTai6 = {
		id = "KariHayateTai6",
		displayName = "ハヤテ隊",
		honnin = "KariHayateTai1",
		clan = "Iga",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "疾",
		yaku = true,
	},
	-- 敵軍が伊賀のステージの加勢の上忍（#134 の人数ぶんの加勢。KaseiJonin.luau の clanIds。#694）。KaseiJonin1〜3 は風魔なので、伊賀の
	-- 旗・体にそろえる。体は伊賀の下忍の型紙（Appearance 節の KariKaradaClan）。Stages.luau の npcs と Haichi.luau には書かない。名前は仮
	KaseiIga1 = {
		id = "KaseiIga1",
		displayName = "一番加勢頭",
		clan = "Iga",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "加",
		yaku = true,
	},
	KaseiIga2 = {
		id = "KaseiIga2",
		displayName = "二番加勢頭",
		clan = "Iga",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "加",
		yaku = true,
	},
	KaseiIga3 = {
		id = "KaseiIga3",
		displayName = "三番加勢頭",
		clan = "Iga",
		playable = false,
		buki = "Ninjato",
		kari = true,
		initial = "加",
		yaku = true,
	},
}

Characters.definitions = definitions

function Characters.get(id: string): Character?
	return definitions[id]
end

-- キャラクター id が首領の格の人物か（定義の shuryoKaku。定義表に無い ID は false）
function Characters.shuryoKakuKa(id: string): boolean
	local character = definitions[id]
	return character ~= nil and character.shuryoKaku == true
end

-- キャラクター id が将として倒れた時の見た目（定義の taore。#588）。書いていない人物と定義表に無い ID は nil（ふつうに倒れる）
function Characters.taoreOf(id: string): Taore?
	local character = definitions[id]
	return if character then character.taore else nil
end

-- キャラクター id が名前の無い役で呼ぶ人物か（定義の yaku。定義表に無い ID は false）
function Characters.yakuKa(id: string): boolean
	local character = definitions[id]
	return character ~= nil and character.yaku == true
end

-- キャラクター id が名前のある将か（定義表にあり、名前の無い役 yaku でも試験用の NPC shiken でもない）
function Characters.namaeAriKa(id: string): boolean
	local character = definitions[id]
	return character ~= nil and character.yaku ~= true and character.shiken ~= true
end

-- クランの操作キャラクターを ID の順に返す
function Characters.playableOf(clan: ClanId): { Character }
	local result = {}
	for _, character in definitions do
		if character.playable and character.clan == clan then
			table.insert(result, character)
		end
	end
	table.sort(result, function(a, b)
		return a.id < b.id
	end)
	return result
end

-- 画面に出すキャラクターの名前（今の言語。文字の表の Character.<id>.Name）。表に行が無ければ定義の displayName、
-- 定義に無い ID は ID。定義の displayName は日本語の名前で、サーバーのログと窓口の返り値が読む（#392）
function Characters.nameOf(id: string): string
	local character = definitions[id]
	return Moji.namae(`Character.{id}.Name`, if character then character.displayName else id)
end

-- 同じ名前の符号（サーバーが Attribute・Remote で送り、クライアントが Moji.toku で今の言語の名前にする）
function Characters.nameFugoOf(id: string): string
	local character = definitions[id]
	return Moji.namaeFugo(`Character.{id}.Name`, if character then character.displayName else id)
end

-- 画面に出すクランの名前（今の言語。文字の表の Clan.<id>.Name）
function Characters.clanNameOf(clan: string): string
	return Moji.namae(`Clan.{clan}.Name`, (Characters.clanNames :: { [string]: string })[clan] or clan)
end

-- 画面に出す奥義の名前（今の言語。文字の表の Ougi.<id>.Name）
function Characters.ougiNameOf(ougi: string): string
	return Moji.namae(`Ougi.{ougi}.Name`, Characters.ougiNames[ougi] or ougi)
end

-- ミニマップで上忍と首領に添える頭文字（今の言語。文字の表の Character.<id>.Initial）。定義に initial が無ければ
-- 名前（Characters.nameOf）の1文字目、定義に無い ID は ID の1文字目
function Characters.initialOf(id: string): string
	local character = definitions[id]
	if character and character.initial then
		return Moji.namae(`Character.{id}.Initial`, character.initial)
	end
	local name = Characters.nameOf(id)
	local second = utf8.offset(name, 2)
	return if second then string.sub(name, 1, second - 1) else name
end

-- 戦場の首領の名前の頭に付ける、軍と役目の短い表記（#119 の PM判断 10/21 19:42）。上忍には付けない（#119 の PM判断 2026-11-04 12:27）
Characters.SHURYO_HYOKI = {
	Mikatagun = "味方首領",
	Tekigun = "敵首領",
} :: { [Gun.Gun]: string }

-- 試験用の上忍の戦場の名前の頭（「上忍1」）。空欄や裸の数字にしない仮の名前で、人選の確定で替える
local SHIKEN_JONIN = "上忍"

-- 戦場の上忍と首領の名前（#119）。名札・ミニマップの詳細・交戦の相手・秘計の知らせなど、NPC の名前を出す表示はこれにそろえる。
-- gun は実際の軍（首領の表記で使う）、shuryo は首領か。上忍は名前だけ（「カルマ」）で、軍は色で見分ける。
-- 首領は表記の後ろに半角の空白で区切って正式な名前を残す（「味方首領 ハヤテ」）。
-- 試験用の NPC は「試験の上忍」を縮めて番号（bango）を続け（「上忍1」）、首領は表記に続ける（番号が無ければ表記だけの「敵首領」）。
-- 定義に無い ID は ID を名前にする。表記を足すのはここで1回だけで、出来上がった名前に重ねて足さない
-- 文は文字の表（Senjo.*）から今の言語で引く。サーバーとテストは日本語（今までと同じ文）
function Characters.senjoNameOf(id: string, gun: Gun.Gun, shuryo: boolean): string
	return Moji.toku(Characters.senjoFugoOf(id, gun, shuryo))
end

-- 戦場の名前の符号（サーバーが Attribute・Remote で送り、クライアントが Moji.toku で今の言語の名前にする。#392）。
-- 組み立ては senjoNameOf の決まりと同じ
function Characters.senjoFugoOf(id: string, gun: Gun.Gun, shuryo: boolean): string
	local hyoki = Moji.namaeFugo(`Senjo.Hyoki.{gun}.Shuryo`, Characters.SHURYO_HYOKI[gun])
	local character = definitions[id]
	if character and character.shiken then
		local bango = character.bango or ""
		if shuryo then
			return if bango == "" then hyoki else Moji.fugo("Senjo.ShuryoBango", { hyoki = hyoki, bango = bango })
		end
		return Moji.fugo("Senjo.NameBango", { bango = bango, kawari = SHIKEN_JONIN .. bango })
	end
	local name = Characters.nameFugoOf(id)
	return if shuryo then Moji.fugo("Senjo.Name", { hyoki = hyoki, name = name }) else name
end

-- 台詞の話者の欄（戦闘中の台詞の枠）に出す名前の符号（#393 の PM判断 2026-12-08）。名前のある首領は話者の行
-- （Senjo.Washa.<軍>.Shuryo。日本語・英語とも名前だけの「ハヤテ」。#515。言語の違いは
-- 表の行にあり、ここでは分けない）、ほか（上忍と、名前の無い試験用の首領）は戦場の名前と同じ符号。
-- 名札・ミニマップの詳細・知らせは senjoFugoOf のまま
function Characters.washaFugoOf(id: string, gun: Gun.Gun, shuryo: boolean): string
	local character = definitions[id]
	if not shuryo or (character ~= nil and character.shiken) then
		return Characters.senjoFugoOf(id, gun, shuryo)
	end
	return Moji.fugo(`Senjo.Washa.{gun}.Shuryo`, { name = Characters.nameFugoOf(id) })
end

-- 同じ人物かを見分ける ID（#195）。別の出会いとして ID を分けた仮の役は最初の出会いの ID（honnin）、ほかは自分の ID。定義に無い ID はそのまま
function Characters.honninOf(id: string): string
	local character = definitions[id]
	return if character and character.honnin then character.honnin else id
end

-- キャラクター id が右手に持つ武器のモデルの ID。持たなければ nil
function Characters.teBukiOf(id: string): string?
	local character = Characters.get(id)
	if not character then
		return nil
	end
	if character.teBuki == nil then
		return character.buki
	end
	return character.teBuki or nil
end

-- キャラクター id が左手に持つ武器のモデルの ID。持たなければ nil
function Characters.hidariBukiOf(id: string): string?
	local character = Characters.get(id)
	return if character then character.hidariBuki else nil
end

return Characters
