--!strict
-- ストーリーとステージの定義表。ステージ選択・キャラクター選択・進行の保存が共通で引く。
-- ストーリーはクランごとに1本なので、クラン ID で表す。首領はこの表にだけ持つ。
-- イベントシーンの ID は、各シーンを作る issue で登録する。
-- 試験用ステージ（shiken）はストーリーに属さず、順番を 0 にする。進行（開放とクリア）には出さない。
-- 出撃前の画面には、SHIKEN_ENTRY の間だけ「開発確認用」として出す（#117。ストーリーのステージとは分けて並べる）。

local Characters = require("./Characters")
local Gun = require("./Gun")
local Moji = require("./Moji")

export type ClanId = Characters.ClanId

export type EventScenes = {
	-- 開始のイベントシーン
	start: string?,
	-- 勝利時の終了のイベントシーン
	victory: string?,
	-- 勝利の決着の演出の中で、勝敗の表示の前に戦闘画面のまま流す会話（EventScenes.luau の senjo のシーン。#126）。
	-- 流す秒数と順序は Ketchaku.luau が決める
	kachiKaiwa: string?,
	-- 敗北時のイベントシーン。無ければリザルトへ直行する
	defeat: string?,
	-- 敗北時のイベントシーンを流す勝敗の理由。省くとどの敗北でも流す（台本に書かれた敗北だけ流すステージ用。#184）
	defeatRiyu: { [string]: boolean }?,
}

-- 戦の途中で戦場へ着く将（#184）。開始時は配置の位置に出さず（どの処理からも戦場にいない扱い）、条件のどれかが起きたら本陣に現れる
export type Tochaku = {
	-- 着く将のキャラクター ID
	jonin: string,
	-- 味方軍が敵軍の本陣の隣の拠点を制圧したら着くか
	tonari: boolean?,
	-- この将の最終離脱で着く（キャラクター ID）
	taijo: string?,
}

export type Stage = {
	id: string,
	-- 選択画面に出す名前
	displayName: string,
	-- 選択画面の絵と影絵（StageEyecatch.luau）。指定しないステージは従来の塗りのまま
	eyecatch: ("Invasion" | "BurningCastle" | "Siege" | "MountainStorm" | "MistyFort" | "SunsetBridge" | "DuskGate")?,
	-- 旧配置は記録・復元用に定義だけを残し、出撃や自動生成から外す
	archived: boolean?,
	-- どのクランのストーリーか
	clan: ClanId,
	-- ストーリーの中の順番（1から）。試験用ステージは 0
	order: number,
	-- 次のステージ ID。ストーリーの最後は nil
	next: string?,
	-- 敵軍のクラン
	tekigun: ClanId,
	-- 敵軍の名を伏せる（#587）。画面に敵軍のクランの名を出す所（負けの副題）が「謎の軍」になる。省くとクランの名のまま
	tekigunFuseru: boolean?,
	-- 両軍の首領のキャラクター ID。人選の確定前は nil
	shuryo: {
		mikatagun: string?,
		tekigun: string?,
	},
	-- 首領以外に NPC として登場するキャラクター ID。操作キャラクターとしては選べない
	npcs: { string },
	-- 区画名（Workspace.Stages の下のフォルダ名）
	kukaku: string,
	eventScenes: EventScenes,
	-- 試験用ステージか。ストーリーに属さず、進行に出さない。出撃前の画面には並べない（本人 2026-12-17。下の shikenSentaku を除く）
	shiken: boolean?,
	-- 試験用ステージのうち、開発確認用の欄を出している間（SHIKEN_ENTRY。Studio）だけ出撃前の画面に並べて選べるステージか
	-- （#586。本人 2026-12-21「Studio起動時にだけ選べるようにし、公開しても本番環境には出ないように」。本編に入れる前の
	-- ステージに書く）。試験用ステージ（shiken）にだけ書ける。省くと並べない（出撃は窓口の Shutsugeki から）
	shikenSentaku: boolean?,
	-- 勝った時に結果の画面へ出す理由の、文字の表のキー。省くと勝ち方ごとの共通の文（ResultMessage.riyuOf）
	shoriRiyu: string?,
	-- 首領がとどまる拠点（#586。拠点 ID）。省いた軍の首領は本陣から出して本陣にとどまる（今までどおり）。書くと、その軍の
	-- 首領は本陣の代わりにこの拠点から出てとどまる（Haichi.shuryoKyotenOf。開始時にその軍の拠点であること）。倒れた時の
	-- 勝ち負け・本陣の陥落の決まりは変えない
	shuryoIbasho: { mikatagun: string?, tekigun: string? }?,
	-- このステージで、キャラクター ID の人物に着せる本番の体の型紙の ID（assets/karada の型紙。#193 の PM判断 2026-11-21、
	-- 本人「キャラクターモデルもどんどん本物のモデル置いて」）。体だけをステージ単位で替える（同じ仮の役の ID を使うほかの
	-- ステージ・出会いの ID・戦闘の能力・装備・モーションの決まりは変えない）。窓口 SetKaradaDaiyaku の代役が先で、型紙を
	-- 組めていなければ今までの体（軍の下忍の型紙）。省くと替えない
	karada: { [string]: string }?,
	-- 味方軍の首領が本陣にとどまらず、パーティのリーダーに付いて行くか（#159 の PM判断 2026-11-21、本人「ハヤテも一緒に救出に
	-- 同行」）。首領のまま（倒れたら味方軍の首領の撃破で敗北のまま）で、とどまる範囲がリーダーの近くへ動く。本陣の守備の
	-- 部隊は本陣に残る。壁と閉じた門を越えては動かさない（TsuijuService が進める）
	shuryoDoko: boolean?,
	-- 首領の強さの組（Config.luau の Stats 節の TsuyosaKumi の組の名前。#228）。部隊の tsuyosa（Haichi.luau）と同じ仕組みで、
	-- このステージに出る首領の基本の能力値に組の倍率が掛かる（Jonin.entriesOf）。人物でなくステージに書くので、同じ人物の
	-- ほかのステージの値は変わらない。省いた軍は、敵軍の名前のある首領なら既定の組（Stats 節の TsuyosaKihon。#483）、ほかは 1 倍
	shuryoTsuyosa: { mikatagun: string?, tekigun: string? }?,
	-- 敵軍の将を再出撃させないか（#159 の PM判断 2026-11-21、本人「敵の兵力はかなり多くしつつ、イベント以外で
	-- 再出撃しない」）。true のステージでは、敵軍の上忍の軍団は開始時も段の効果で出たときも、加勢の上忍も、再起させない軍団
	-- （Haichi.luau の部隊の saikiNashi と同じ）になる。予備兵は持ってよく、増援は来る（#536 の本人の決定 2026-12-13
	-- 「予備兵で増援」。前は予備兵も 0 だった。倍率は Config.luau の Gundan 節の YobiheiRateStage）。
	-- 拠点の守備は伊賀1 と同じく無償で補充される（本人 2026-11-21 夜「無限に出てほしい。じゃないと落とせない」）。
	-- 味方軍は今までどおり
	tekiSaikiNashi: boolean?,
	-- 付いてくる人物（Dankai.luau の tsuiju）それぞれに、有限の味方軍の部隊を付けるか（#159 の PM判断 2026-11-21 18:58、
	-- 本人「レイ、あんね、ゆい、しおんにも兵力」）。部隊は将なし・帳簿の外で、兵数と交戦の範囲は Config.luau の Tsuiju 節の
	-- Butai。出撃メンバーが近くにいる間だけ交戦し、拠点の攻め手・守り手には数えない（TsuijuService が足して動かす）
	goeiButai: boolean?,
	-- 窓口と spec だけで使う内部の試験用ステージか（#117 の PM判断 2026-11-21。本人「テスト用の伊賀1のステージとかは消しといて」）。
	-- 開発確認用の欄に並べず、通常の選択（選び直し・出撃・古い ID の切符）も断る。定義と配置は残し、
	-- 窓口の Shutsugeki <名前> <ステージ ID> では出られる
	naibu: boolean?,
	-- 型の間、戦場を闇にする人物と型（#299。キャラクター ID → 型 ID。岩爺の幻術 漆黒が本丸を闇にする）。見た目だけで、判定には
	-- 関係しない。その人物がその型を出している間、近くのプレイヤーの画面が暗くなり、区画の城の天守が光る（値は Config.luau の
	-- Kata 節の YamiMitame、計算は Yami.luau、描くのは YamiController）。同じ人物のほかのステージの出会い（別のキャラクター ID）は
	-- 闇にならない。省くと闇にしない
	kataYami: { [string]: string }?,
	-- 道の障壁（#129 の可逆の試験。MichiShohekiService）を出撃の間だけ置くか。通れる範囲（拠点の広場・つながりの道・
	-- 出撃と退避の足場）の外側に岩壁と柵を置き、プレイヤーも両軍の NPC も道の外を横切れなくする。省くと置かない。
	-- 窓口の SetMichiShoheki で上書きできる。正式な地形（#37）ができたら、地形で通れなくしてこの項目を外す
	michiShoheki: boolean?,
	-- 道の障壁の壁を見えなくするか（当たりと範囲の決まりはそのまま）。プレースの区画に、壁の線に沿う土手・崖・低い石積みと
	-- 拠点の柵を置いた区画で入にする（本人 2026-12-15「伊賀1 を伊賀4 ぐらいのクオリティのマップに。見た目の話」。高さ 17 の
	-- 石垣が道の両側の景色を隠していた）。落石地点の狭めの岩は見せたまま。省くと今までどおり壁を見せる
	michiShohekiKakusu: boolean?,
	-- 道の障壁の岩壁を、区画の一部でだけ見えなくする帯（区画の中心からの z。当たりと範囲の決まりはそのまま）。部品の両端が
	-- 帯に入る岩壁だけを見えなくし、木の柵と帯の外の岩壁は見せる。城の外の野は区画の地形の土手と林が縁を見せ、城の中は
	-- 石垣と塀の間の壁を見せたままにする区画で使う（本人 2026-12-15「伊賀2,3 を伊賀4 ぐらいのクオリティのマップに。見た目の話」。
	-- 帯は景色の地形の野と同じ。Iga3Chikei.luau・Iga2ShinChikei.luau）。省くと帯なし
	michiShohekiKakusuHani: { { minZ: number, maxZ: number } }?,
	-- 道の障壁の壁（柵と岩壁）を、見た目だけ低くする四角（MichiShoheki の四角の ID。当たりの高さと範囲の決まりはそのまま）。takasa は
	-- 見た目の上の端の、地面からの高さ。塀の向こうの遠景を見せたい所で使う（#710。甲賀3 の七の砦から見る松明の列）。省くと無し
	michiShohekiHikui: { takasa: number, shikaku: { string } }?,
	-- 拠点の範囲に軍の色の板と、拠点の名前と耐久の名札を出すか（建物の無い区画で、拠点を見て分かるように）。
	-- 名札は全部をいつも出さず、各自の画面で近くのものと注目しているものを選んで出す（LabelSentaku.luau）
	kyotenBan: boolean?,
	-- 戦況の台詞の発火の表（SenkyoSerifu.luau）を引くステージ ID。省くとこのステージの ID で引く。
	-- 同じ区画と拠点で配置だけを変えた試験用の設定が、元のステージの台詞を出すのに使う
	senkyoSerifu: string?,
	-- 軍団の帳簿（Gundan.luau。#181）を使うか。使うステージでは、守備の補充・伏兵・上忍の撃破と再起を
	-- 軍団の有限の兵で回し、両軍の総兵力と差を複製する（GundanService）。省くと帳簿を使わない（無償の補充で、撃破された
	-- 上忍は戻らない）。2026-10-21 20:14 の PM判断で全ステージの共通の仕様にしたので、今のステージはどれも true にする
	-- （ステージの違いは配置・敵の数・目的だけにする。Stages.spec で確かめる）
	gundan: boolean?,
	-- 戦の途中で着く将（#184）。省くと全員が開始時に戦場にいる
	tochaku: Tochaku?,
	-- このステージで一言も喋らせない人物のキャラクター ID（#159 の PM判断 2026-11-20「咲耶と狐白は開始では完全に無言」）。
	-- 倒れた本人の一時退避・最終離脱の台詞（TaihiSerifu.luau）を出さず、戦況の台詞の表（SenkyoSerifu.luau）と決着の締め台詞
	-- （Ketchaku.luau）の話者にも置けない（mugonKa。検査は SenkyoSerifu.check と Ketchaku.spec）。台本に書かれた無言の字幕
	-- （文が「...」だけの行。Serifu.isMugonJimaku）と台本が書いた一言（Serifu.mugonGaIeru）だけは置ける。
	-- 出会いごとの ID で書く（同じ人物の別の出会いは黙らせない。#224 の PM判断 2026-11-30）。退避・撤退の札は
	-- tettaiFudaNashi で別に決める。省くと誰も黙らせない。
	-- 今書いているのは甲賀3 の令だけ（#698。勝った後のシーンへ黙ってつなぐ）。伊賀2 の新しい配置の咲耶・狐白は #229 で外した
	mugon: { string }?,
	-- 軍団の知らせのうち、退避・撤退の札（一時退避・予備兵なしの一時退避・撤退）を出さない人物（本人の依頼 2026-11-23
	-- 「岩爺、咲耶、狐白の撤退メッセージだけなし」。GundanNotice.damaruOf）。人物で書く（Characters.honninOf。同じ人物の
	-- 別の出会いとして ID を分けた役も同じ扱いになるので、出会いを足しても書き足さない。#224 の PM判断 2026-11-30
	-- 「黙らせるのは撤退の札だけ。表は人物で書く」。tettaiFudaNashiKa）。倒れた本人の台詞・敵将の撃破の札「〜を撃破！」・
	-- 再出撃の札・撃破の歓声、退避の動き・撃破の判定・段の進みは変えない。省くと誰の札も止めない
	tettaiFudaNashi: { string }?,
	-- このステージでは、プレイヤーに兵站切断（HeitanSetsudan.luau。能力値 0.8 と青い縁取り）を掛けないか（#159 の PM判断
	-- 2026-11-20 09:45「do not make the intended in-castle rescue route start under continuous player supply penalty…
	-- narrow stage-local exemption」）。道筋が切断の区域を通るしかないステージで使う。拠点の区分・兵站線・部隊と上忍の切断・
	-- 攻略と帰還の判断は変えない（プレイヤーへの反映だけを外す。HeitanSetsudanService）。省くと今までどおり掛ける
	playerSetsudanNashi: boolean?,
	koritsuNashi: boolean?, -- どの拠点も孤立として扱わないか（#212。両軍・出撃の間ずっと。HeitanSetsudan.luau の「常時の免除」）
	-- 区画に組む城の見た目（#154）の部品の表の名前（登録簿 ShiroHyo.luau の名前。#159 の PM判断 2026-12-02）。サーバーは
	-- 灰箱の区画を作ったステージにこの欄があれば、その表で城の見た目を組んで重ねる（KukakuService.tsukuruShiro）。ここには
	-- 名前だけを書き、部品の表のモジュールは読まない（クライアントに読ませない）。省くと組まない
	shiro: string?,
	-- 軍の部隊の将に、軍のクランのほかに認めるクラン（#159 の伊賀3「甲賀の城 総攻め」。本人 2026-12-02「風魔が伊賀に手を貸す形」。
	-- 連合軍の首領はハヤテ）。「部隊の将のクランは軍のクランと同じ」の検査（Haichi.validate）で、ここに書いたクランの人物も
	-- その軍の部隊の将にできる（joninClanKa）。人物の ID・体・型・動きはそのまま使い、援軍用の別の ID を作らない。配下の兵の
	-- 体・軍の色・軍の名前・首領は軍のクランのまま。省くと軍のクランだけ
	rengo: { mikatagun: { ClanId }?, tekigun: { ClanId }? }?,
	-- ステージの始めの天気（#404。Tenki.luau の天気の名前）。省くと晴れ（今までどおり）。戦いの途中の切り替えは、策の側が
	-- TenkiService.set で書く（ここには始めの値だけ）
	tenki: ("Hare" | "Kumori" | "Ame")?,
}

local Stages = {}

-- 伊賀第1ステージのイベントシーン（#184。本人のシナリオ。台本は docs/story/iga-1.md）。敗北のシーンは台本にある味方本陣の陥落と
-- ハヤテの撃破だけ流し、ソロで倒れた・兵力0・時間切れはリザルトへ直行する（決着の締め台詞は Ketchaku.luau）。
-- 勝利の会話（台本の E 行）は別のシーンへ切り替えず、決着の演出の中で「伊賀軍勝利」の前に戦闘画面のまま流す
-- （#184 の PM判断 2026-11-10 の 2）
local IGA1_SCENES: EventScenes = {
	start = "Iga1Start",
	kachiKaiwa = "Iga1Victory",
	defeat = "Iga1Defeat",
	defeatRiyu = { MikatagunHonjinKanraku = true, MikatagunShuryoGekiha = true },
}

-- 首領アトザは戦の途中で駆けつける（#184）。敵軍の本陣の隣の拠点の陥落か、アウンの最終離脱で着く
local IGA1_TOCHAKU: Tochaku = { jonin = "Atoza", tonari = true, taijo = "Aun" }

local definitions: { [string]: Stage } = {
	Iga1 = {
		id = "Iga1",
		eyecatch = "Invasion",
		-- 台本の下書き（docs/story/iga-1.md）の題。確定版（#14）で変わったら直す
		displayName = "風魔襲来",
		clan = "Iga",
		order = 1,
		next = "Iga2Shin",
		tekigun = "Fuma",
		-- 仮版（#179）は敵軍の首領をアトザに（#108）、味方軍の上忍は試験用ステージから流用する。人選の確定（#14）で正式な首領と NPC に替える
		shuryo = {
			mikatagun = "Hayate",
			tekigun = "Atoza",
		},
		-- アトザの体力を 1000 に（Config の Stats 節の TsuyosaKumi の Iga1Shuryo。2026-12-18 の本人の依頼）
		shuryoTsuyosa = { tekigun = "Iga1Shuryo" },
		-- カルマを遊べる1体にしてからアウンへ（#108 の PM判断 2026-11-02 23:00）。ほかの上忍は人選の確定（#14）まで試験の上忍のまま
		npcs = { "Aun", "Karma", "ShikenJonin3", "ShikenJonin4", "ShikenJonin6" },
		kukaku = "Iga1",
		eventScenes = IGA1_SCENES,
		tochaku = IGA1_TOCHAKU,
		-- 道の障壁は、本人の「とりあえず既定ONにしてみてよ。テストするから」（2026-10-21）で入にした（#129）。
		-- 閉じ込めや進軍できない場所が出たら切に戻す（窓口の SetMichiShoheki off でも外せる）。同じ区画の
		-- Iga1Haiboku・Iga1Gundan もそろえる
		michiShoheki = true,
		-- 壁は見せず、プレースの土手・崖・石積みと拠点の柵で縁を見せる（tools/place/iga1_keshiki.luau）。同じ区画の
		-- Iga1Haiboku・Iga1Gundan もそろえる
		michiShohekiKakusu = true,
		-- 仮版の区画は平らな床と最小の装飾だけなので、拠点の範囲を板で見せる（建物ができたら外す）
		kyotenBan = true,
		gundan = true,
	},
	-- 伊賀1・敗北確認（#134）。伊賀第1ステージの仮版と同じ区画・拠点・つながりで、敵軍の上忍を4人にして攻めさせる
	-- 試験用の設定（配置は Haichi.luau の Iga1Haiboku）。負ける流れとリザルトからの戻りを確かめるために、
	-- 窓口の Shutsugeki から出る（naibu。開発確認用の欄には出さない）。試験用ステージなので、勝っても進行（開放とクリア）に記録しない。
	-- 戦況の台詞は伊賀第1ステージの表をそのまま出す
	Iga1Haiboku = {
		id = "Iga1Haiboku",
		displayName = "伊賀1・敗北確認（敵上忍4）",
		clan = "Iga",
		order = 0,
		next = nil,
		tekigun = "Fuma",
		shuryo = {
			mikatagun = "Hayate",
			tekigun = "ShikenShuryo",
		},
		npcs = { "ShikenJonin1", "ShikenJonin2", "ShikenJonin3", "ShikenJonin4", "ShikenJonin5" },
		kukaku = "Iga1",
		eventScenes = {},
		shiken = true,
		naibu = true,
		michiShoheki = true,
		michiShohekiKakusu = true,
		kyotenBan = true,
		senkyoSerifu = "Iga1",
		gundan = true,
	},
	-- 伊賀1・軍団の帳簿（#181 の試作で作った比較用の定義）。伊賀第1ステージの仮版と同じ区画・拠点・つながり・部隊・兵数で、
	-- 軍団の帳簿（gundan）を使う（配置は Haichi.luau の Iga1Gundan）。2026-10-21 20:14 の PM判断で通常の伊賀1も帳簿を使う
	-- ようになったので、決まりは伊賀1と同じ（比較の記録の入口として残す）。試験用ステージなので、勝っても進行に記録しない
	Iga1Gundan = {
		id = "Iga1Gundan",
		displayName = "伊賀1・軍団の帳簿（試作）",
		clan = "Iga",
		order = 0,
		next = nil,
		tekigun = "Fuma",
		shuryo = {
			mikatagun = "Hayate",
			tekigun = "Atoza",
		},
		npcs = { "Aun", "Karma", "ShikenJonin3", "ShikenJonin4", "ShikenJonin6" },
		kukaku = "Iga1",
		eventScenes = IGA1_SCENES,
		tochaku = IGA1_TOCHAKU,
		shiken = true,
		naibu = true,
		michiShoheki = true,
		michiShohekiKakusu = true,
		kyotenBan = true,
		senkyoSerifu = "Iga1",
		gundan = true,
	},
	-- 伊賀2「伊賀の城 炎上」の新しい配置の灰箱（#159・#154 の PM判断 2026-11-20。本人の手描きの地図の写し）。
	-- - 外のハヤテの陣から一の門をくぐり、味方拠点で令を助け、四の砦を落として二の門 → 五の砦（結を助ける）→
	--   三の門 → 六の砦 → 七の砦 → 最後の門 → 九の砦（紫苑を助ける）→ 十の砦（餡音を助ける）→ 五の門 → 十一の砦（罠。岩爺が
	--   3 人出る幻術）→ 六の門 → 外の脱出地点とたどる（九の砦から先は本人の指示 2026-11-27 の延長。4 人を別々の拠点に散らした
	--   のは同じ日の #199。六の門は、罠の将を 1 人倒すと外のアトザが開ける）。
	--   段と門は Dankai.luau・Haichi.luau の mon
	-- - 敵軍のクランは風魔（本人 2026-11-27）
	-- - 敵軍の首領は置かない（岩爺は五の砦と七の砦で、部隊を率いる将として 2 回出る。勝ちは脱出だけ）
	-- - 区画は 2026-11-21 からプレースにある（床・外周の壁・範囲・城の見た目。tools/place/iga2shin_kukaku.luau。#154）。
	--   プレースに無いときだけ、サーバーが起動のたびに灰箱の区画を作る。
	Iga2Shin = {
		id = "Iga2Shin",
		eyecatch = "BurningCastle",
		displayName = "伊賀の城 炎上",
		clan = "Iga",
		-- 伊賀1 の次の本編（本人 2026-11-27）。次は伊賀3（#319。勝つと伊賀3 が開く）
		order = 2,
		next = "Iga3",
		tekigun = "Fuma",
		shuryo = {
			mikatagun = "Hayate",
			tekigun = nil,
		},
		npcs = {
			"KariKohaku",
			"KariSakuya",
			"KariOite1",
			"KariOite2",
			"KariOite3",
			"KariGanzi",
			"KariGoei1",
			"KariGoei2",
			"KariGanziAto",
			"KariSakuyaAto",
			"KariKohakuAto",
			"KariGanziGen1",
			"KariGanziGen2",
			"KariGanziGen3",
			-- 無限の追手（#212。Dankai.luau の oiteMugen）の名の無い上忍の枠
			"KariMugen1",
			"KariMugen2",
		},
		kukaku = "Iga2Shin",
		eventScenes = {},
		kyotenBan = true,
		gundan = true,
		-- 道の障壁（#154 の PM判断 2026-11-21、本人「伊賀1みたいに通路は通路以外通れないように塀をたてて」「だだっ広くてちょっと
		-- やりにくい」）。拠点の広場とつながりの道の外側に、出撃の間だけ柵と石垣を置く（伊賀1 と同じ仕組み・同じ値）。
		-- 兵站だけのつながりは道ではないので、通路にならない
		michiShoheki = true,
		-- 城の外の野（一の門より南と、本丸の北の脱出路）は、岩壁を見せず、区画の地形の土手と林で縁を見せる
		-- （Iga2ShinChikei.luau の NAKA と同じ帯）
		michiShohekiKakusuHani = { { minZ = 446, maxZ = 1000 }, { minZ = -1000, maxZ = -474 } },
		-- 敵軍の将は倒したら戻らない（予備兵からの増援は来る。#536）。拠点の守備は伊賀1 と同じく無償で補充される。
		-- 例外のイベントは、八の砦から出る無限の追手だけ（#212 の本人の依頼 2026-11-29。Dankai.luau の oiteMugen）
		tekiSaikiNashi = true,
		-- 首領ハヤテは本陣にとどまらず、リーダーに付いて救出へ行く
		shuryoDoko = true,
		-- 同行するハヤテの体力の上限は、付いてくる 4 人（600）より少し上（#228。倍率は Config.luau の Stats 節の TsuyosaKumi）
		shuryoTsuyosa = { mikatagun = "Doko" },
		-- 付いてくる 4 人（令・結・餡音・紫苑）と、終盤に加わるアトザに、兵 40 ずつの部隊を付ける（補充なし。プレイヤーが
		-- 近くにいる間だけ戦う）。アトザの部隊は、アトザが付くまで両軍総兵力に数えない（Tsuiju.debanMaeKa。#200）
		goeiButai = true,
		-- 黙らせる人物（mugon）は置かない（#229 の PM判断 2026-12-01。本人の依頼 2026-12-01「二人とも、元気なく『一時撤退
		-- する...』って言わせてね」「こはくも、撃破時のセリフ変えて」が新しい）。咲耶・狐白・岩爺は、どの出会いでも（最初・
		-- 七の砦・十一の砦の罠・無限の追手）、倒れた時に自分の人物の組の台詞を言う（TaihiSerifu.luau）。前は最初の出会いの
		-- 咲耶・狐白をここで黙らせていた（#159 の PM判断 2026-11-20「咲耶と狐白は開始では完全に無言」。#224 より前は 9 つの ID）
		-- 咲耶・狐白・岩爺は、どの出会いでも退避・撤退の札を出さない（本人の依頼 2026-11-23「岩爺、咲耶、狐白の撤退
		-- メッセージだけなし」。人物で書くので、七の砦の 2 度目と十一の砦の罠の岩爺 3 人も同じ扱い）。岩爺の護衛と追手は
		-- 今までどおり出す
		tettaiFudaNashi = { "KariSakuya", "KariKohaku", "KariGanzi" },
		-- 取り込み済みの本番の体 7 体を既定で着せる（#193 の PM判断 2026-11-21）。最初の出会いの咲耶・狐白、五の砦の岩爺、
		-- 七の砦の 3 人、付いてくる 4 人（付く前も後も）。岩爺の護衛 2 人と追手 3 人は下忍の体のまま
		karada = {
			KariSakuya = "Sakuya",
			KariSakuyaAto = "Sakuya",
			KariKohaku = "Kohaku",
			KariKohakuAto = "Kohaku",
			KariGanzi = "Ganzi",
			KariGanziAto = "Ganzi",
			KariGanziGen1 = "Ganzi",
			KariGanziGen2 = "Ganzi",
			KariGanziGen3 = "Ganzi",
			KariRei = "Rei",
			KariYui = "Yui",
			KariAnne = "Anne",
			KariShion = "Shion",
		},
		-- 城の中の味方拠点は外のハヤテの陣から切れていて、救出の道筋はずっと切断の区域を通る。一の砦・二の砦を落とすことを
		-- 隠れた前提にしないよう、プレイヤーには切断を掛けない（通常のプレイの後に見直す）
		playerSetsudanNashi = true,
		koritsuNashi = true, -- 孤立なし（#212。本人 2026-11-29「拠点の孤立オフ」「敵拠点も孤立なし」）
		-- 城の見た目は、伊賀2 の城の部品の表（Iga2ShinShiro.luau。#154）
		shiro = "Iga2ShinShiro",
	},
	-- 伊賀3「甲賀の城 総攻め」の骨組み（#159 の PM判断 2026-12-03 14:20。本人の確定 2026-12-03。地図は docs/map/iga-3.md）。
	-- 連合軍（伊賀と、手を貸す風魔）が南の本陣から 3 つの戦線（西の手・大手・東の手）で甲賀の城を攻め、本丸の岩爺を倒す。
	-- - 伊賀2 の次の本編（#319。本人 2026-12-02「伊賀3、伊賀4までを今年中に作って、本公開したい」）。伊賀2 を勝つと開き、
	--   選択画面のストーリーの 3 枚目に並ぶ（開放・クリアの記録・札の「第3ステージ」は伊賀1・伊賀2 と同じ決まり。ステージ ID で
	--   分ける所は無い）。伊賀2 を前にクリアした人の保存済みの進行でも、読んだ時に開く（Progress.normalize）。2026-12-05 までは
	--   試験用ステージ（shiken。開発確認用の欄）だった。本番のサーバーは灰箱の区画を作らないので、プレースに区画
	--   （Workspace.Stages.Iga3。#240）が無いと出撃を KukakuMissing で断る（伊賀2 と同じ。Haichi.kariKukakuWake）
	-- - 敵軍は甲賀（本人 2026-12-03）。敵軍の首領は岩爺（#265 の PM判断 2026-12-03 20:15。伊賀1 のアトザと同じ役目で、
	--   開始時から敵軍の本陣の本丸にとどまる。能力値・のけぞりの窓・ガードの階級・名前の表記は首領の決まり）。最後の段の
	--   対象で、倒すと段の表の勝ちの理由「敵軍の首領を討ち取った」で勝つ（Dankai.luau。前は本丸の部隊を率いる将だった）
	-- - 味方の 7 人（西の手 = カルマ・令・結、大手 = アトザ、東の手 = アウン・餡音・紫苑）は、配置の部隊の将として各自の
	--   戦線の目標へ進む（付いてくる人物にしない）。首領ハヤテは本陣にとどまる。風魔のアトザ・アウン・カルマは連合（rengo）
	-- - 段と門は Dankai.luau・Haichi.luau の mon。区画は、プレースに置く（#240。道具 tools/place/iga3_kukaku.luau）までは
	--   Studio でサーバーが作る灰箱。城の見た目（shiro）は、甲賀の城の部品の表（Iga3Shiro.luau。骨組み）。同じ線に並ぶ
	--   搦手門・大手門・水門は、1 枚の壁に口が並ぶ（Mon.hashiOf と同じ決まり。伊賀2 の炎上する城の表は使わない）
	-- - 道の障壁・景色・イベントシーン・戦況の台詞はまだ無い（骨組み）
	Iga3 = {
		id = "Iga3",
		eyecatch = "Siege",
		displayName = "甲賀の城 総攻め",
		clan = "Iga",
		-- 伊賀2 の次の本編（#319）。次は伊賀4（#458。勝つと伊賀4 が開く）
		order = 3,
		next = "Iga4",
		tekigun = "Koga",
		shuryo = {
			mikatagun = "Hayate",
			tekigun = "KariGanziJo",
		},
		npcs = {
			"Atoza",
			"Aun",
			"Karma",
			"KariRei",
			"KariYui",
			"KariAnne",
			"KariShion",
			"KariSakuyaJo",
			"KariOto",
			"KariUka",
			"KariOen",
			"KariKogaBan1",
			"KariKogaBan2",
			"KariKogaBan3",
			"KariKogaBan4",
			"KariKohakuJo",
			"KariKakomi1",
			"KariKakomi2",
			"KariKakomi3",
			"KariKakomi4",
			"KariKakomi5",
		},
		kukaku = "Iga3",
		eventScenes = {},
		kyotenBan = true,
		gundan = true,
		-- 敵軍の連合の風魔は、4 段の倒せない強敵「狐白でない者」（#249。狐白の体）のため。部隊の上忍のクランの検査を欄で通す
		rengo = { mikatagun = { "Fuma" }, tekigun = { "Fuma" } },
		-- 取り込み済みの本番の体を着せる（伊賀2 と同じ型紙）。於兎・宇迦・おえんは自分の型紙（#250。2026-12-04 に取り込んだ。
		-- 頭 0.90 倍、目の高さ 4.0）。コンガとイズナの体も同じ日に取り込み、役で呼ぶ仮の将に着せる（#250）: イズナは
		-- 二の丸門の番の将（KariKogaBan4）、コンガは大手門の前の将
		-- （KariKogaBan2。どの門に置くかは未決で、拳の将を正面に置く仮の割り当て）。搦手門と水門の前の将は、甲賀の下忍の
		-- 型紙を借りる（書かない。JoninKarada.kariKaradaOf）。アトザ・アウン・カルマは自分の型紙
		karada = {
			KariGanziJo = "Ganzi",
			KariSakuyaJo = "Sakuya",
			KariKohakuJo = "Kohaku",
			KariRei = "Rei",
			KariYui = "Yui",
			KariAnne = "Anne",
			KariShion = "Shion",
			KariOto = "KariOto",
			KariUka = "KariUka",
			KariOen = "KariOen",
			KariKogaBan2 = "Konga",
			KariKogaBan4 = "Izuna",
			-- 宇迦の伏兵の頭の狐火頭は、兵（Haichi.luau の TekiKyuchi2 の heiKarada）と同じ狐火の型紙を大きく着る（#383。倍率は
			-- Config.luau の Appearance 節の KashiraKaradaScale）。型紙を組めていない間は、今までどおり甲賀の下忍の型紙を借りる
			KariKakomi2 = "KitsuneBi",
		},
		-- 城の見た目は、甲賀の城の部品の表（Iga3Shiro.luau。#240）
		shiro = "Iga3Shiro",
		-- 総大将の岩爺の乱舞（幻術 漆黒）の間、本丸を闇にして天守を紫に光らせる（#299。伊賀2 の岩爺は別の ID なので闇にならない）
		kataYami = { KariGanziJo = "GanziShikkoku" },
		-- 城の見た目には当たりが無いので、伊賀2 と同じ道の障壁で、通れる範囲（拠点・道・足場）の外の天守・櫓・袖へ入れなくする（#282）。
		-- 投石機・罠の置物・ずれて出る将は、拠点と道の外でも足場で範囲に入る（Okiba.luau。Okiba.spec.luau）
		michiShoheki = true,
		-- 城の外の野（外の門より南）は、岩壁を見せず、区画の地形の土手と林で縁を見せる（Iga3Chikei.luau の NAKA と同じ帯）
		michiShohekiKakusuHani = { { minZ = 120, maxZ = 500 } },
	},
	-- 伊賀4「雑賀の山の決戦」の土台（#398 の本人の確定 2026-12-07。#399。地図は docs/map/iga-4.md）。前の骨組み（#362）を
	-- 置き換えた。出撃して 1〜3 段まで進める形だけを先に置く（地形・景色・鉄砲・雨・新しい体は別の Issue）。
	-- - 伊賀3 の次の本編（#458。#417 の 1・2 項目）。伊賀3 を勝つと開き、選択画面のストーリーの 4 枚目に「第4ステージ」で並ぶ
	--   （開放・クリアの記録・札は伊賀1〜3 と同じ決まり。ステージ ID で分ける所は無い）。伊賀3 を前にクリアした人の保存済みの
	--   進行でも、読んだ時に開く（Progress.normalize）。2026-12-09 までは内部の試験用ステージ（shiken と naibu）で、出撃は
	--   窓口の Shutsugeki だけだった。本番のサーバーは灰箱の区画を作らないので、プレースに区画（Workspace.Stages.Iga4）が
	--   無いと出撃を KukakuMissing で断る（伊賀2・伊賀3 と同じ。Haichi.kariKukakuWake）
	-- - 連合軍（伊賀と、手を貸す風魔・甲賀）が南の本陣から、平野を三方の山（北の本山・西の尾根・東の山）に囲まれた雑賀へ
	--   攻め上がる。筋は 本陣 = ハヤテ、祭壇 = 岩爺・結、西（陽動）= アトザ・アウン・カルマ、中 = 令・餡音、東 = 咲耶・紫苑。
	--   首領ハヤテは本陣にとどまる。岩爺と咲耶は、伊賀2・3 と同じ人物の別の出会いの ID（KariGanziRen・KariSakuyaRen。
	--   体・型・動きは同じ表）
	-- - 敵軍は雑賀。総大将の孫市が敵軍の首領（伊賀3 の岩爺と同じ役目で、雑賀の本陣にとどまる）、副将の狐白は東の山の
	--   狐白の陣（風魔の人物なので、敵軍の連合のクランに風魔を書く）。弁天・凪紗・イチヤ・久遠・瀬織と鉄砲頭 7 人（#501）は、名前と
	--   拠点だけ先に置いた仮の役。体は自分の型紙（#408。下の karada）。狐白は今の体
	-- - 段は 1〜10（Dankai.luau。docs/map/iga-4.md）。区画は、プレースに置く（道具 tools/place/iga4_kukaku.luau）
	--   までは Studio でサーバーが作る灰箱（Haichi.luau の shikenMejirushi）。勝った時は勝利の会話・勝った後のシーン・
	--   エンディング（#415。目印が無い間は拠点のそばに映す）
	Iga4 = {
		id = "Iga4",
		displayName = "雑賀の山の決戦",
		-- 選択画面の絵は「雑賀の山の決戦」（#461。StageEyecatch.luau）。伊賀3 の城攻めを借りない
		eyecatch = "MountainStorm",
		clan = "Iga",
		-- 伊賀3 の次の本編（#458）。次のステージはまだ無い
		order = 4,
		next = nil,
		tekigun = "Saika",
		shuryo = {
			mikatagun = "Hayate",
			tekigun = "KariMagoichi",
		},
		npcs = {
			"Atoza",
			"Aun",
			"Karma",
			"KariRei",
			"KariYui",
			"KariAnne",
			"KariShion",
			"KariGanziRen",
			"KariSakuyaRen",
			"KariKohakuSai",
			"KariKohakuUra",
			"KariBenten",
			"KariNagisa",
			"KariIchiya",
			"KariIchiyaInori",
			"KariKuon",
			"KariSeori",
			"KariTeppo1",
			"KariTeppo2",
			"KariTeppo3",
			"KariTeppo4",
			"KariTeppo5",
			"KariTeppo6",
			"KariTeppo8",
			"KariFuse",
			"KariBetsu",
			"KariYobi",
			"KariYosete",
			"KariKirikomi",
			"KariTotsugeki",
			"KariKage1",
			"KariKage2",
			"KariFuseKusa",
			"KariFuseSawa",
			"KariKuonFuse1",
			"KariKuonFuse2",
			"KariKuonFuse3",
		},
		kukaku = "Iga4",
		-- 勝った時（#415）: 孫市の一言を決着の演出の中で流し（kachiKaiwa）、勝った後のシーンとエンディングを続けて流す
		-- （victory。Iga4Kachi の tsugi が Iga4Ending）。開始と負けのシーンは無い
		eventScenes = { kachiKaiwa = "Iga4KachiKaiwa", victory = "Iga4Kachi" },
		kyotenBan = true,
		gundan = true,
		rengo = { mikatagun = { "Fuma", "Koga" }, tekigun = { "Fuma" } },
		-- 取り込み済みの本番の体を着せる（伊賀2・3 と同じ型紙）。アトザ・アウン・カルマは自分の型紙。雑賀の敵将 6 人と鉄砲頭は
		-- 自分の型紙（#408。2026-12-10 に取り込んだ。目の高さ 4.0）。鉄砲頭 7 人は 1 つの共通の体、凪紗の影分身 2 人は凪紗の体。
		-- 瀬織は Meshy の画面のリグで作り直した体（2026-12-10）。祭壇の灯を壊しに来る隊の頭・久遠の伏兵の頭は、雑賀の下忍の型紙を
		-- 借りる（書かない。JoninKarada.kariKaradaOf）
		karada = {
			KariGanziRen = "Ganzi",
			KariSakuyaRen = "Sakuya",
			KariKohakuSai = "Kohaku",
			KariKohakuUra = "Kohaku",
			KariRei = "Rei",
			KariYui = "Yui",
			KariAnne = "Anne",
			KariShion = "Shion",
			KariMagoichi = "Magoichi",
			KariBenten = "Benten",
			KariNagisa = "Nagisa",
			KariKage1 = "Nagisa",
			KariKage2 = "Nagisa",
			KariIchiya = "Ichiya",
			KariIchiyaInori = "Ichiya",
			KariKuon = "Kuon",
			KariSeori = "Seori",
			KariTeppo1 = "Teppogashira",
			KariTeppo2 = "Teppogashira",
			KariTeppo3 = "Teppogashira",
			KariTeppo4 = "Teppogashira",
			KariTeppo5 = "Teppogashira",
			KariTeppo6 = "Teppogashira",
			KariTeppo8 = "Teppogashira",
		},
	},
	-- 甲賀1「消えた咲耶」の骨組み（#586。親 #585。配置図は docs/map/koga-1.md）。甲賀の山あいの砦で、狐白に襲われた咲耶を
	-- 於兎・宇迦・コンガと救いに行く。味方軍は甲賀、敵軍は根の国（名は伏せる。#587）。
	-- - 本編に入れるまでは試験用ステージで、Studio でだけ出撃前の画面から選べる（shikenSentaku）。進行には入れない
	-- - 首領の咲耶は本陣（谷の入口）でなく奥の砦にとどまる（shuryoIbasho）。倒れると負け。奥の砦は開始時から敵の陣に
	--   囲まれて本陣とつながらないので、どの拠点も孤立として扱わない（koritsuNashi。#559 の「狙われて当たった時だけ減らす」）
	-- - 敵軍の首領は置かない。4 段の狐白（3 段で奥の砦に出る部隊の将）を倒すと勝ち（Dankai.luau）。狐白の分身とゴコウは、
	--   倒れた後に 1 回だけ再出撃する（Haichi.luau の saikiKaisu。#652）
	-- - 狐白と狐白の分身は風魔の人物なので、敵軍の連合のクランに風魔を書く（rengo）
	Koga1 = {
		id = "Koga1",
		displayName = "消えた咲耶",
		eyecatch = "MistyFort",
		clan = "Koga",
		order = 0,
		next = nil,
		tekigun = "NeNoKuni",
		tekigunFuseru = true,
		shuryo = {
			mikatagun = "KariSakuyaKo",
			tekigun = nil,
		},
		shuryoIbasho = { mikatagun = "OkuToride" },
		npcs = { "KariOtoKo", "KariUkaKo", "KariKongaKo", "KariKohakuKo", "KariKohakuBun", "KariGoko" },
		kukaku = "Koga1",
		-- 勝った後のシーン（#590。狐白が咲耶を連れて煙に消える）。開始と負けのシーンは無い（開始は戦闘中の台詞、負けは締めの一言）
		eventScenes = { victory = "Koga1Kachi" },
		-- 狐白の分身は、倒れても狐白本人の退避・撃破の台詞を言わない（出会いの ID で見る。本人の KariKohakuKo は言う。#590）
		mugon = { "KariKohakuBun" },
		shiken = true,
		shikenSentaku = true,
		rengo = { tekigun = { "Fuma" } },
		-- 取り込み済みの本番の体を着せる（伊賀2・3 と同じ型紙。ゴコウは #589）
		karada = {
			KariSakuyaKo = "Sakuya",
			KariOtoKo = "KariOto",
			KariUkaKo = "KariUka",
			KariKongaKo = "Konga",
			KariKohakuKo = "Kohaku",
			KariKohakuBun = "Kohaku",
			KariGoko = "Goko",
		},
		koritsuNashi = true,
		-- 拠点の範囲の薄い板と、拠点の名前・耐久の名札（この欄を外すと名札も出ない。建物のある伊賀1〜4 と同じく出す。#592）
		kyotenBan = true,
		gundan = true,
	},
	-- 甲賀2「岩爺の追撃」（#656・#658。配置と座標の決め方は docs/map/koga-2.md）。行きは追い詰め、帰りは逃がす撤退戦
	-- - 甲賀1 と同じく、本編に入れるまでは試験用ステージで、Studio でだけ出撃前の画面から選べる（本編入りは #593）
	-- - 首領の岩爺は本陣（甲賀の岸）にいて、2 段の後に橋向こうの陣へ進む（段の効果 ShuryoIdo）。倒れると負け。2 段の後は、
	--   於兎・宇迦・コンガの誰が倒れても負け（Dankai.luau の taoretaraMake）
	-- - 敵軍の首領は置かない。敵の本陣を落としても勝ちにならず、最後の段で船に乗ると勝つ（Dankai.luau の shori）
	-- - 橋が落ちると、谷の拠点が本陣と切れるので、どの拠点も孤立として扱わない（koritsuNashi）
	-- - 敵の将は再出撃しない（tekiSaikiNashi。倒したゴコウの後にすぐ罠が開く）。隊の兵は予備兵で補う（Config.luau）
	Koga2 = {
		id = "Koga2",
		displayName = "岩爺の追撃",
		eyecatch = "SunsetBridge",
		shoriRiyu = "Result.Reason.Koga2",
		clan = "Koga",
		order = 0,
		next = nil,
		tekigun = "NeNoKuni",
		tekigunFuseru = true,
		shuryo = {
			mikatagun = "KariGanziKo",
			tekigun = nil,
		},
		npcs = {
			"KariOtoKo",
			"KariUkaKo",
			"KariKongaKo",
			"KariGoko",
			"KariShinra",
			"KariSakuyaNe",
			"KariKohakuNe",
			"KariNeHira1",
			"KariNeHira2",
			"KariNeJin1",
			"KariNeJin2",
			"KariNeJin3",
			"KariNeJin4",
			"KariNeFuse1",
			"KariNeFuse2",
			"KariNeFuse3",
			"KariNeFuse4",
			"KariNeFuse5",
			"KariKohakuBunNe1",
			"KariKohakuBunNe2",
			"KariGokoSai",
			"KariShinraSai",
		},
		-- 分身は何も言わない（甲賀1 と同じ）
		mugon = { "KariKohakuBunNe1", "KariKohakuBunNe2" },
		kukaku = "Koga2",
		eventScenes = { victory = "Koga2Kachi" },
		shiken = true,
		shikenSentaku = true,
		rengo = { tekigun = { "Fuma" } },
		karada = {
			KariGanziKo = "Ganzi",
			KariOtoKo = "KariOto",
			KariUkaKo = "KariUka",
			KariKongaKo = "Konga",
			KariGoko = "Goko",
			KariShinra = "Shinra",
			KariSakuyaNe = "Sakuya",
			KariKohakuNe = "Kohaku",
			KariKohakuBunNe1 = "Kohaku",
			KariKohakuBunNe2 = "Kohaku",
			KariGokoSai = "Goko",
			KariShinraSai = "Shinra",
		},
		koritsuNashi = true,
		kyotenBan = true,
		tekiSaikiNashi = true,
		gundan = true,
	},
	-- 甲賀3「望まぬ進軍」（#694）。伊賀2 の城を南から攻め上がり、令を倒す。敵の軍は伊賀で、名を伏せない（tekigunFuseru を書かない）。
	-- 令のほかの将は再出撃する（tekiSaikiNashi を書かない）
	Koga3 = {
		id = "Koga3",
		displayName = "望まぬ進軍",
		shoriRiyu = "Result.Reason.Koga3",
		clan = "Koga",
		order = 0,
		next = nil,
		tekigun = "Iga",
		shuryo = {
			mikatagun = "KariGanziKo",
			tekigun = "KariReiIga",
		},
		npcs = {
			"KariOtoKo",
			"KariUkaKo",
			"KariIzunaKo",
			"KariKongaKo",
			"KariYuiIga",
			"KariAnneIga",
			"KariShionIga",
			"KariKanaOniIga",
			"KariSekishusaiIga",
			"KariIgaNishi",
			"KariIgaMae",
			"KariIgaHigashi",
			"KariIgaOte",
			"KariIgaRoku",
			"KariIgaHi1",
			"KariIgaHi2",
			"KariIgaHi3",
			"KariHayateTai1",
			"KariHayateTai2",
			"KariHayateTai3",
			"KariHayateTai4",
			"KariHayateTai5",
			"KariHayateTai6",
		},
		kukaku = "Koga3",
		eyecatch = "DuskGate",
		eventScenes = { start = "Koga3Start", victory = "Koga3Kachi" },
		shiken = true,
		shikenSentaku = true,
		karada = {
			KariGanziKo = "Ganzi",
			-- 戦場には出ない。始まりのシーン（Koga3Start）の役者
			KariSakuyaKo = "Sakuya",
			KariOtoKo = "KariOto",
			KariUkaKo = "KariUka",
			KariIzunaKo = "Izuna",
			KariKongaKo = "Konga",
			KariReiIga = "Rei",
			KariYuiIga = "Yui",
			KariAnneIga = "Anne",
			KariShionIga = "Shion",
			KariKanaOniIga = "KanaOni",
			KariSekishusaiIga = "Sekishusai",
		},
		koritsuNashi = true,
		kyotenBan = true,
		gundan = true,
		-- 道沿いの塀（#710。本人 2027-01-02「城内に入った後、伊賀2では道に沿って塀があった」「基本的に道に沿って進めるようにしたい」）。
		-- 範囲は拠点・道と、配置の欄 hiroba の平地。城の外と北の塀の裏は、伊賀2 と同じく岩壁を見せず、地形の土手と林で縁を見せる
		-- （Koga3Chikei.dote）
		michiShoheki = true,
		michiShohekiKakusuHani = { { minZ = 440, maxZ = 1000 }, { minZ = -1000, maxZ = -474 } },
		-- 七の砦と、その南の道からは、南の山の松明の列（Taigun.luau）を見せる。高い塀のままだと、砦の南半分で灯が塀に隠れる
		michiShohekiHikui = {
			takasa = 8,
			shikaku = { "Kyoten:Toride7", "Michi:Toride7-Toride8:2", "Michi:Toride7-Toride8:3" },
		},
		-- 令は、倒れた時に黙って勝った後のシーンへつなぐ（#698。台本の 3 行は Serifu.luau の MUGON_NO_HITOKOTO）
		mugon = { "KariReiIga" },
	},
	-- 試験用ステージ。拠点5つの小さな戦場で、配置と出撃地点は Haichi.luau にある。
	-- 出撃前の画面の開発確認用の欄（SHIKEN_ENTRY）か、窓口の Shutsugeki で出撃する
	Test = {
		id = "Test",
		displayName = "試験用ステージ",
		clan = "Iga",
		order = 0,
		next = nil,
		tekigun = "Fuma",
		shuryo = {
			mikatagun = "Hayate",
			tekigun = "ShikenShuryo",
		},
		npcs = { "ShikenJonin1", "ShikenJonin2", "ShikenJonin3" },
		kukaku = "Test",
		eventScenes = {},
		shiken = true,
		-- 区画は平らな床だけなので、拠点の範囲を板で見せる
		kyotenBan = true,
		gundan = true,
	},
}

Stages.definitions = definitions

-- 出撃前の画面に、試験用ステージを「開発確認用」として出すか（#117）。
-- 配置の準備ができたストーリーのステージが無い間、敵と拠点のある戦場へ通常の入口から出られるようにする。
-- 選べるのはリーダーで、開放の有無を問わない。一般公開（#163）の前に false にする。
-- 起動のときに kimeruShikenEntry が、Studio か本番かで決め直す（Lune のテストと、決め直す前は true）
Stages.SHIKEN_ENTRY = true

-- 本番のサーバーでも開発確認用の欄を出すか（#185。本人 2026-11-13「テスト用のステージとかはいったん本番用は非表示に」）。
-- false の間、本番では試験用ステージを画面に並べず、選択も断る。定義と窓口の Shutsugeki <名前> <ステージ ID> は残す
Stages.SHIKEN_HONBAN = false

-- Studio か本番かで、開発確認用の欄を出すかを返す
function Stages.shikenEntryOf(isStudio: boolean): boolean
	return isStudio or Stages.SHIKEN_HONBAN
end

-- 起動のときに、サーバーとクライアントの入口が1回ずつ呼ぶ（Roblox の API を使わないよう、Studio かは引数でもらう）
function Stages.kimeruShikenEntry(isStudio: boolean)
	Stages.SHIKEN_ENTRY = Stages.shikenEntryOf(isStudio)
end

-- 画面に出すステージの名前（今の言語。文字の表の Stage.<id>.Name）。表に行が無ければ定義の displayName、定義に無い ID は ID（#392）
function Stages.nameOf(id: string): string
	local stage = definitions[id]
	return Moji.namae(`Stage.{id}.Name`, if stage then stage.displayName else id)
end

function Stages.get(id: string): Stage?
	return definitions[id]
end

-- 記録用の定義は get で引けるが、選択・出撃や灰箱の自動生成に使わない。
function Stages.isAvailable(id: string): boolean
	local stage = definitions[id]
	return stage ~= nil and not stage.archived
end

-- ステージ stageId でキャラクターに着せる本番の体の型紙の表（キャラクター ID → 型紙の ID）。無ければ空
function Stages.karadaOf(stageId: string?): { [string]: string }
	local stage = if stageId then definitions[stageId] else nil
	return if stage and stage.karada then stage.karada else {}
end

-- ステージ stageId の城の見た目の部品の表の名前（ステージの定義の shiro。登録簿は ShiroHyo.luau）。欄かステージが無ければ nil
-- キャラクター characterId が型 kataId を出している間、戦場を闇にするステージ（#299。kataYami）。無ければ nil。
-- キャラクター ID はステージの出会いごとに別なので、今のステージを知らないクライアントも ID と型から引ける
function Stages.kataYamiOf(characterId: string, kataId: string): Stage?
	for _, stage in definitions do
		local yami = stage.kataYami
		if yami and yami[characterId] == kataId then
			return stage
		end
	end
	return nil
end

function Stages.shiroOf(stageId: string?): string?
	local stage = if stageId then definitions[stageId] else nil
	return if stage then stage.shiro else nil
end

-- ステージ stageId の始めの天気の欄（ステージの定義の tenki。#404）。欄かステージが無ければ nil（晴れ。Tenki.hajimeOf）
function Stages.tenkiOf(stageId: string?): string?
	local stage = if stageId then definitions[stageId] else nil
	return if stage then stage.tenki else nil
end

-- キャラクター characterId が、ステージ stageId で一言も喋らせない人物か（ステージの定義の mugon）。ステージが無ければ false
function Stages.mugonKa(stageId: string?, characterId: string): boolean
	local stage = if stageId then definitions[stageId] else nil
	local mugon = if stage then stage.mugon else nil
	return mugon ~= nil and table.find(mugon, characterId) ~= nil
end

-- キャラクター characterId が、ステージ stageId で退避・撤退の札を出さない人物か（ステージの定義の tettaiFudaNashi。
-- 人物で見る。同じ人物の別の出会いの ID も true）。ステージが無ければ false
function Stages.tettaiFudaNashiKa(stageId: string?, characterId: string): boolean
	local stage = if stageId then definitions[stageId] else nil
	local hito = if stage then stage.tettaiFudaNashi else nil
	return hito ~= nil and table.find(hito, Characters.honninOf(characterId)) ~= nil
end

-- ステージ stageId が、味方軍の首領がリーダーに付いて行くステージか（ステージの定義の shuryoDoko）。ステージが無ければ false
function Stages.shuryoDokoKa(stageId: string?): boolean
	local stage = if stageId then definitions[stageId] else nil
	return stage ~= nil and stage.shuryoDoko == true
end

-- ステージ stageId が、付いてくる人物に部隊を付けるステージか（ステージの定義の goeiButai）。ステージが無ければ false
function Stages.goeiButaiKa(stageId: string?): boolean
	local stage = if stageId then definitions[stageId] else nil
	return stage ~= nil and stage.goeiButai == true
end

-- ステージ stageId が、敵軍の将を再出撃させないステージか（ステージの定義の tekiSaikiNashi）。ステージが無ければ false
function Stages.tekiSaikiNashiKa(stageId: string?): boolean
	local stage = if stageId then definitions[stageId] else nil
	return stage ~= nil and stage.tekiSaikiNashi == true
end

-- ステージ stageId が、プレイヤーに兵站切断を掛けないステージか（ステージの定義の playerSetsudanNashi）。ステージが無ければ
-- （戦闘の外を含む）false
function Stages.playerSetsudanNashiKa(stageId: string?): boolean
	local stage = if stageId then definitions[stageId] else nil
	return stage ~= nil and stage.playerSetsudanNashi == true
end

-- ステージの軍のクラン。味方軍はストーリーのクラン、敵軍は敵軍のクラン
function Stages.clanOf(stage: Stage, gun: Gun.Gun): ClanId
	return if gun == "Mikatagun" then stage.clan else stage.tekigun
end

-- クラン clan の人物を、ステージ stage の軍 gun の部隊の将にできるか。軍のクランか、連合のクラン（ステージの定義の rengo）
function Stages.joninClanKa(stage: Stage, gun: Gun.Gun, clan: ClanId): boolean
	if clan == Stages.clanOf(stage, gun) then
		return true
	end
	local rengo = stage.rengo
	local list = if not rengo then nil elseif gun == "Mikatagun" then rengo.mikatagun else rengo.tekigun
	return list ~= nil and table.find(list, clan) ~= nil
end

-- クランのストーリーの最初のステージ
function Stages.firstOf(clan: ClanId): Stage?
	for _, stage in definitions do
		if stage.clan == clan and stage.order == 1 and not stage.shiken then
			return stage
		end
	end
	return nil
end

-- クランのストーリーのステージを順番に返す。試験用ステージは入れない
function Stages.storyOf(clan: ClanId): { Stage }
	local result = {}
	for _, stage in definitions do
		if stage.clan == clan and not stage.shiken and not stage.archived then
			table.insert(result, stage)
		end
	end
	table.sort(result, function(a, b)
		return a.order < b.order
	end)
	return result
end

-- クランの試験用ステージ（出撃前の画面の開発確認用の欄に、そのクランのストーリーと一緒に出す）。ID の順。
-- 内部の試験用ステージ（naibu）と旧配置は並べない
function Stages.shikenOf(clan: ClanId): { Stage }
	local result = {}
	for _, stage in definitions do
		if stage.clan == clan and stage.shiken and not stage.naibu and not stage.archived then
			table.insert(result, stage)
		end
	end
	table.sort(result, function(a, b)
		return a.id < b.id
	end)
	return result
end

-- 出撃前の画面で、クランのストーリーに 1 枚ずつ送って見せるステージ（#159）。ストーリーの順だけ。
-- 試験用ステージは Studio でも並べない（本人 2026-12-17「外しといて」。出撃は窓口の Shutsugeki から）。
-- 例外は、選べる試験用ステージ（shikenSentaku。#586）: 開発確認用の欄を出している間（SHIKEN_ENTRY。Studio）だけ、
-- ストーリーの後に ID の順で並べる
function Stages.sentakuOf(clan: ClanId): { Stage }
	local result = Stages.storyOf(clan)
	if Stages.SHIKEN_ENTRY then
		for _, stage in Stages.shikenOf(clan) do
			if stage.shikenSentaku then
				table.insert(result, stage)
			end
		end
	end
	return result
end

-- 試験用ステージ stage を、今、出撃前の画面から選べるか（#586。選べる試験用ステージで、開発確認用の欄を出している間）
function Stages.shikenSentakuKa(stage: Stage): boolean
	return stage.shiken == true and stage.shikenSentaku == true and Stages.SHIKEN_ENTRY
end

-- 次のステージ。ストーリーの最後のステージと存在しない ID では nil
function Stages.nextOf(id: string): Stage?
	local stage = definitions[id]
	if not stage or not stage.next then
		return nil
	end
	return definitions[stage.next]
end

-- シーン ID がどれかのステージの開始のイベントシーンか
function Stages.isStartScene(sceneId: string): boolean
	for _, stage in definitions do
		if stage.eventScenes.start == sceneId then
			return true
		end
	end
	return false
end

return Stages
