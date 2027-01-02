--!strict
-- 戦況の台詞（戦闘中に、戦況の変化をきっかけに画面の端に出す台詞）の発火の表と、出す台詞を選ぶ計算。
-- 文は Serifu.luau の表に台詞 ID で置き、ここには台詞 ID・きっかけ（kikkake）と条件・話者・表情をステージごとに置く。
-- サーバーの SenkyoSerifuService が戦況の変化を Henka にして pick に渡し、選んだ台詞を SerifuService.play で出す。
-- 数値は Config.luau の SenkyoSerifu 節にある。Roblox の API は使わない。
--
-- - どの台詞も1回のステージで1回だけ出す（played）
-- - 話者が操作キャラクターの台詞（差し込み）は、そのキャラクターで出撃している人がいるときだけ出す
-- - 1つの変化に複数の台詞が合えば、表の順にすべて出す（画面は順番待ちで1本ずつ出す）
-- - 倒れた上忍本人の台詞はここに置かない。一時退避と最終離脱で分けて TaihiSerifu.luau が選ぶ（#125 の PM判断 2026-11-05 21:22）
-- - 直接の最終撃破で討ち取りの台詞が出る撃破では、その撃破の Gekiha の台詞を出さずに出したことにする（dasu。判断は
--   Uchitori.habuku。#125 の PM判断 2026-11-05 22:59）。habukanai を true にした行だけは、その撃破でも出す（#590。倒した時に
--   分かることを言う物語の行。甲賀1 の、分身が丸太だったと気付く 2 行）
-- - ステージの定義に senkyoSerifu（Stages.luau）があるステージは、そのステージの表を引く
--   （伊賀1・敗北確認と伊賀1・軍団の帳簿（試作）は伊賀第1ステージの台詞を出す）。表の台詞がそのステージにも出せるかは
--   check で確かめる
--
-- | kikkake | 戦況の変化 | 条件に使うフィールド |
-- |---|---|---|
-- | Kaishi | 戦闘のフェーズが始まった（開始のイベントシーンを見終えたか、スキップした後） | なし |
-- | Seiatsu | 軍 gun が拠点を制圧した | gun、kyoten（省くとどの拠点でも） |
-- | Koritsu | 軍 gun の拠点が孤立した | gun |
-- | Sekkin | 相手の軍の部隊が、軍 gun の拠点に近づいた（中心から SekkinRange 以内） | gun、honjin か shubi か kyoten、butaiJonin（省くとどの部隊でも） |
-- | TaikyuHanbun | 軍 gun の拠点の耐久が上限の HanbunRate を切った | gun、honjin か shubi か kyoten |
-- | Oshi | 上忍 jonin が率いる部隊が交戦で押されている（交戦の損害が相手より OshiMargin 以上多い） | jonin |
-- | Hikei | 上忍か首領 jonin が秘計 hikei を使った | jonin、hikei |
-- | Kishu | 上忍か首領 jonin の伏兵部隊が奇襲した | jonin |
-- | Gekiha | 上忍か首領 jonin が倒れた。jonin の代わりに gun を置くと、軍 gun の上忍（首領を除く）が倒れたとき | jonin か gun、by（省くと倒した人によらない） |
-- | Shutsugen | 上忍か首領 jonin が個体として姿を現した | jonin |
-- | Saigo | 上忍 jonin の最終離脱が確定した（倒れた本人の台詞は TaihiSerifu.luau。ここはそれを受ける別の人の台詞） | jonin |
-- | Tochaku | 途中で着く将 jonin が戦場に着いた（Stages.luau の tochaku） | jonin |
-- | Soguu | 出撃メンバーの誰かが、個体として出ている上忍か首領 jonin に SoguuKyori 以内まで近づいた（遭遇。#184 の PM判断（4））。着いただけ・個体が出ただけ（Shutsugen）では合わない。jonin の代わりに tsuyosa を置くと、その強さの組（Haichi.luau の部隊と Dankai.luau の oiteMugen の tsuyosa。追手の組など。#232）で出ている上忍の誰か | jonin か tsuyosa |
-- | Sesshoku | 出撃メンバーの誰かが、付いてくる人物 hito（Dankai.luau の tsuiju）の体に SesshokuKyori 以内まで近づいた（接触。本人の依頼 2026-11-24 の初接触の礼の一言） | hito |
-- | TairyokuHanbun | 上忍か首領 jonin か、付いてくる人物 hito（Dankai.luau の tsuiju。#199 の苦戦の一言）の体力が上限の HanbunRate を切った（倒れたときは除く） | jonin か hito |
-- | Nokori | 戦闘の残り時間が seconds 秒を切った | seconds |
-- | Heiryoku | 兵力が value まで減った | value |
-- | Dankai | 段階の目標（Dankai.luau）の段 dan が済んだ（効果を起こした後。最後の段は、すぐ決着に入って戦闘中の台詞が捨てられるので置かない。締めは Ketchaku.luau の stageShime） | dan |
-- | Heiki | 攻城兵器（Heiki.luau）に出来事 dekigoto（Deta 出た・Hataraita 守り切って働いた・Kowasareta 壊された）が起きた。heiki を置くとその兵器だけ（省くとどの兵器でも）。出し直しの Deta でも合うが、行は 1 出撃 1 回（#252） | dekigoto |
-- | Sokogeki | 軍 gun が総攻撃（Sokogeki.luau）を始めると決まった（攻め上がりと知らせの札の Config の Sokogeki 節の SerifuMachi 秒前。首領の一言） | gun |
-- | Kyuchi | 味方の将が伏兵に囲まれた知らせ（「{名前}が伏兵に囲まれた！」。Kyuchi.luau）を出した。まとめて囲まれた組は 1 回（#660） | なし |
--
-- - 拠点は、honjin を true にすると軍 gun の本陣、shubi に上忍のキャラクター ID を置くと、配置でその上忍の部隊が始まる拠点
--   （担当の拠点。令の守る拠点など）、kyoten に拠点 ID を置くとその拠点を指す
-- - 遭遇（Soguu）の行は、kurikaeshi を true にすると、1 回のステージで何度でも出す（#232。played に書かない。近づいた将の
--   1 回の出撃につき 1 回、前に出してから Config の KurikaeshiMachi 秒は出さない。絞るのは KurikaeshiSerifu.luau）。
--   何度も出る行なので、物語の行（Serifu.luau の monogatariIds）にしない（check）
-- - どのきっかけでも、zaisen に上忍のキャラクター ID を置くと、その上忍が最終離脱していないときだけ流れる（一時退避の間は
--   戦場にいる扱い）。taijo に置くと、その上忍が最終離脱した後だけ流れる（アウンの生死で分かれる台詞。#184）
-- - どのきっかけでも、kyotenGun に「拠点 ID = 軍」を置くと、発火したときに、置いた拠点の全部をその軍が持っているときだけ
--   流れる（#159 の PM判断「救出の呼びかけは今の進みに合わせる」。伊賀2 の新しい配置の、襲来の段が済んだときの結の行に
--   使っていたが、その行は下の tsuiju へ替えた。仕組みは残す）。
--   今の持ち主が分からない拠点（変化に今の持ち主の表が無い・表にその拠点が無い）の行は流さない（古い行き先を言うより黙る。
--   kyotenGunMatches）。拠点は配置（Haichi.luau）の拠点（check）
-- - どのきっかけでも、tsuiju に「付いてくる人物のキャラクター ID = 付いたか（true・false）」を置くと、発火したときに、置いた人物の
--   全部がその状態のときだけ流れる（#159 の PM判断 2026-11-20 11:45。救出の呼びかけは、今の持ち主だけで決めず、付いてくる
--   人物と同じ状態で決める。伊賀2 の新しい配置の、襲来の段が済んだときの結の行）。付いたかは TsuijuService の付いてくる状態
--   そのもので、1 度付いたら、砦を敵軍に取り返されても戻らない。状態が分からない人物（変化に状態の表が無い・表にその人物が
--   無い）の行は流さない（tsuijuMatches）。人物は段階の目標の付いてくる人物（Dankai.luau の tsuiju。check）
-- - by は、倒した出撃メンバーが使っているキャラクターの ID。操作キャラクターの差し込み（刃が敵の上忍を倒したなど）に使う
-- - どのきっかけでも、kaishiGo を true にした行は、開始の会話の途中に発火したら、開始の行を送り終えた後へ回す
--   （#184 の PM判断 2026-11-13 09:42。伊賀1の B25・B26。開始の問答と台本の待ちへ割り込ませない。atoHeMawasu）。
--   門前の危機・瞳術の警告など判断に要る行と、討ち取りには付けない（遅らせない）。待たせる並びと破棄は Mokuhyo.luau の
--   「後へ回す台詞の順番待ち」
-- - 話者にできるのは、ステージの NPC（首領と npcs）、そのストーリーのクランの操作キャラクター、段階の目標の付いてくる人物
--   （Dankai.luau の tsuiju。伊賀2 の新しい配置の令・結・餡音・紫苑の仮の姿）。ステージで黙らせる人物（Stages.luau の mugon）は
--   話者にできない。ただし台本に書かれた無言の字幕（文が「...」だけの行）と、台本が書いた一言（Serifu.mugonGaIeru）は置ける（check）

local Characters = require("./Characters")
local Config = require("./Config")
local Dankai = require("./Dankai")
local Gun = require("./Gun")
local Haichi = require("./Haichi")
local Hikei = require("./Hikei")
local RemoteSchema = require("./RemoteSchema")
local Serifu = require("./Serifu")
local Stages = require("./Stages")

export type Kikkake =
	"Kaishi"
	| "Seiatsu"
	| "Koritsu"
	| "Sekkin"
	| "TaikyuHanbun"
	| "Oshi"
	| "Hikei"
	| "Kishu"
	| "Gekiha"
	| "Shutsugen"
	| "Saigo"
	| "Tochaku"
	| "Soguu"
	| "Sesshoku"
	| "TairyokuHanbun"
	| "Nokori"
	| "Heiryoku"
	| "Dankai"
	| "Heiki"
	| "Sokogeki"
	| "Kyuchi"

-- 発火の表の1行
export type Entry = {
	-- 台詞 ID（Serifu.luau の表の ID）
	id: string,
	kikkake: Kikkake,
	-- 話者のキャラクター ID と表情
	speaker: string,
	hyojo: RemoteSchema.Hyojo,
	-- 条件（kikkake ごとに使うものだけを置く。上の表）
	gun: Gun.Gun?,
	honjin: boolean?,
	shubi: string?,
	kyoten: string?,
	butaiJonin: string?,
	jonin: string?,
	-- 近づいた上忍の強さの組（Soguu。jonin の代わりに置く。Config.luau の Stats 節の TsuyosaKumi の組の名前。#232）
	tsuyosa: string?,
	-- true なら、繰り返し出す行（Soguu。#232。上のコメント）
	kurikaeshi: boolean?,
	-- 近づかれた付いてくる人物のキャラクター ID（Sesshoku）、体力が半分を切った付いてくる人物のキャラクター ID（TairyokuHanbun）
	hito: string?,
	-- この上忍が最終離脱していないときだけ流れる（キャラクター ID）
	zaisen: string?,
	-- この上忍が最終離脱した後だけ流れる（キャラクター ID）
	taijo: string?,
	-- 今、この拠点をこの軍が持っているときだけ流れる（拠点 ID から引く軍。置いた拠点の全部が合うとき）
	kyotenGun: { [string]: Gun.Gun }?,
	-- この付いてくる人物がこの状態（true は付いた、false はまだ付いていない）のときだけ流れる（キャラクター ID から引く。
	-- 置いた人物の全部が合うとき）
	tsuiju: { [string]: boolean }?,
	hikei: string?,
	by: string?,
	seconds: number?,
	value: number?,
	-- 済んだ段の ID（Dankai。Dankai.luau の段の id）
	dan: string?,
	-- 攻城兵器の ID と出来事（Heiki。Heiki.luau のそのステージの表の id と Heiki.Dekigoto）
	heiki: string?,
	dekigoto: string?,
	-- 開始のイベントシーン（Stages.luau の eventScenes の start）がこの ID のステージでだけ流れる行（シーンの続きの言葉）
	kaishiScene: string?,
	-- true なら、jonin と zaisen と taijo の将が出るステージでだけ流れる行。表を引くステージにその将がいなくても誤りにしない（伊賀1の敵将の台詞。#108）
	shoGaDeruToki: boolean?,
	-- true なら、本人の台本（docs/story）にまだ無い仮の行（本人未承認の案。台本との照合から外す）
	kari: boolean?,
	-- true なら、討ち取りの台詞が出る直接の最終撃破でも省かない行（Gekiha。#590。dasu）
	habukanai: boolean?,
	-- true なら、話者が最終離脱した後でも声だけで出す行（#698。省くと、話者の最終離脱で捨てる。SerifuMujun.luau の izonOf）。
	-- 出ないと次の出来事のわけが分からなくなる物語の行にだけ付ける
	ridatsuDemo: boolean?,
	-- true なら、敵将 jonin の登場の台詞（#560。きっかけは Shutsugen か Soguu）。順番待ちの先頭寄りへ入り（TaihiSerifu.ichi）、
	-- 出る前にその将が倒れたら（一時退避も）捨てる（SerifuMujun の Taoreta）
	-- true なら、開始の会話の途中（開始の行を送り終える前）に発火したとき、開始の行を送り終えた後へ回す行（人物紹介・
	-- 交戦会話。#184 の PM判断 2026-11-13 09:42。atoHeMawasu）。発火（1回だけの記録）は遅らせず、送るのだけを待たせる
	kaishiGo: boolean?,
}

-- 水平の位置。x は東、z は南が +（ワールドの座標）
export type Point = { x: number, z: number }

-- 戦況の変化。サーバーが拾って pick に渡す
export type Henka = {
	kikkake: Kikkake,
	-- 変化の軍。Seiatsu は制圧した軍、Koritsu・Sekkin・TaikyuHanbun は拠点の軍、Gekiha は倒れた上忍の軍
	gun: Gun.Gun?,
	-- 拠点が本陣か（Sekkin・TaikyuHanbun）
	honjin: boolean?,
	-- 拠点を担当する上忍（配置でその拠点から始まる部隊を率いる上忍）のキャラクター ID（Sekkin・TaikyuHanbun）
	shubi: { string }?,
	-- 拠点 ID（Sekkin・TaikyuHanbun・Seiatsu）
	kyoten: string?,
	-- 済んだ段の ID（Dankai）
	dan: string?,
	-- 攻城兵器の ID と出来事（Heiki）
	heiki: string?,
	dekigoto: string?,
	-- 近づいた部隊を率いる上忍（Sekkin）。率いる上忍のいない部隊は nil
	butaiJonin: string?,
	-- 上忍か首領のキャラクター ID（Oshi・Hikei・Kishu・Gekiha・Shutsugen・TairyokuHanbun）
	jonin: string?,
	-- 近づいた上忍の今の強さの組（Soguu。組の行を見るときだけ入れる。#232）
	tsuyosa: string?,
	-- 倒れたのが首領か（Gekiha）
	shuryo: boolean?,
	-- 秘計 ID（Hikei）
	hikei: string?,
	-- 倒した出撃メンバーのキャラクター ID（Gekiha）。プレイヤーが倒していなければ nil
	by: string?,
	-- 最終離脱した上忍のキャラクター ID（どのきっかけでも。zaisen と taijo の判断に使う。#184）
	taijo: { [string]: boolean }?,
	-- 拠点 ID から引く、今その拠点を持っている軍（どのきっかけでも。kyotenGun の判断に使う。#159）
	kyotenGun: { [string]: Gun.Gun }?,
	-- 付いてくる人物のキャラクター ID から引く、付いたか（どのきっかけでも。tsuiju の判断に使う。#159）。ステージの
	-- 付いてくる人物の全員を、付いていない人物は false で入れる
	tsuiju: { [string]: boolean }?,
	-- 近づかれた付いてくる人物のキャラクター ID（Sesshoku）、体力が半分を切った付いてくる人物のキャラクター ID（TairyokuHanbun）
	hito: string?,
	-- 将の個体（Soguu）か付いてくる人物の体（Sesshoku）から、いちばん近い出撃メンバーまでの水平の距離
	kyori: number?,
	-- 交戦を始めてからの、自分の部隊と相手の部隊の交戦の損害（Oshi）
	songai: number?,
	aiteSongai: number?,
	-- 変わる前と後の値（TaikyuHanbun は耐久、TairyokuHanbun は体力、Nokori は残り秒数、Heiryoku は兵力）と、上限
	before: number?,
	after: number?,
	max: number?,
}

export type Params = Config.SenkyoSerifuSection

local SenkyoSerifu = {}

SenkyoSerifu.kikkakeList = {
	"Kaishi",
	"Seiatsu",
	"Koritsu",
	"Sekkin",
	"TaikyuHanbun",
	"Oshi",
	"Hikei",
	"Kishu",
	"Gekiha",
	"Shutsugen",
	"Saigo",
	"Tochaku",
	"Soguu",
	"Sesshoku",
	"TairyokuHanbun",
	"Nokori",
	"Heiryoku",
	"Dankai",
	"Heiki",
	"Sokogeki",
	"Kyuchi",
} :: { Kikkake }

local definitions: { [string]: { Entry } } = {
	-- 伊賀第1ステージ（#184。本人の台本 docs/story/iga-1.md）。何度も遊ぶので台本にある行だけを置く。
	-- アウン・カルマの最終離脱の本人の言葉は TaihiSerifu.luau（Iga1B12・Iga1B13）
	Iga1 = {
		-- 開始の、出撃しているキャラクターの言葉（前の版の Iga1S07〜Iga1S10。きっかけ Kaishi）は、本人の最新の原稿（#184 の
		-- PM判断 2026-11-12 17:51）に無いので外した。Kaishi の行と kaishiScene の仕組みは残す（試験用ステージの ShikenKaishi）
		{
			id = "Iga1B25",
			shoGaDeruToki = true,
			kaishiGo = true,
			kikkake = "Shutsugen",
			jonin = "Aun",
			speaker = "Aun",
			hyojo = "Ikari",
		},
		{
			id = "Iga1B26",
			shoGaDeruToki = true,
			kaishiGo = true,
			kikkake = "Shutsugen",
			jonin = "Karma",
			speaker = "Karma",
			hyojo = "Tsujo",
		},
		{
			id = "Iga1B27",
			shoGaDeruToki = true,
			kikkake = "Shutsugen",
			jonin = "Karma",
			speaker = "Hayate",
			hyojo = "Odoroki",
		},
		-- アウンの最終離脱の本人の言葉の後に、ハヤテが続ける
		{
			id = "Iga1B28",
			shoGaDeruToki = true,
			kikkake = "Saigo",
			jonin = "Aun",
			speaker = "Hayate",
			hyojo = "Tsujo",
		},
		-- アトザの到着。アウンが戦場にいるときと最終離脱した後で分かれ、最後にハヤテが受ける
		{
			id = "Iga1B31",
			shoGaDeruToki = true,
			kikkake = "Tochaku",
			jonin = "Atoza",
			zaisen = "Aun",
			speaker = "Atoza",
			hyojo = "Kumon",
		},
		{
			id = "Iga1B32",
			shoGaDeruToki = true,
			kikkake = "Tochaku",
			jonin = "Atoza",
			zaisen = "Aun",
			speaker = "Atoza",
			hyojo = "Ikari",
		},
		{
			id = "Iga1B33",
			shoGaDeruToki = true,
			kikkake = "Tochaku",
			jonin = "Atoza",
			taijo = "Aun",
			speaker = "Atoza",
			hyojo = "Kumon",
		},
		{
			id = "Iga1B34",
			shoGaDeruToki = true,
			kikkake = "Tochaku",
			jonin = "Atoza",
			taijo = "Aun",
			speaker = "Atoza",
			hyojo = "Ikari",
		},
		{
			id = "Iga1B35",
			shoGaDeruToki = true,
			kikkake = "Tochaku",
			jonin = "Atoza",
			speaker = "Hayate",
			hyojo = "Odoroki",
		},
		-- アトザとの初めての遭遇の仮の行（Soguu）は、本人の確定原稿（#184 の PM判断 2026-11-11）に無いので外した。
		-- 到着の3行の後は、目標の指示「アトザを撃破せよ！」を出す（Mokuhyo.luau）
		-- 門前まで攻め入られて、アウンが戦場にいるとき
		{
			id = "Iga1B41",
			shoGaDeruToki = true,
			kikkake = "Sekkin",
			gun = "Mikatagun",
			kyoten = "Monzen",
			zaisen = "Aun",
			speaker = "Hayate",
			hyojo = "Odoroki",
		},
		{
			id = "Iga1B42",
			shoGaDeruToki = true,
			kikkake = "Sekkin",
			gun = "Mikatagun",
			kyoten = "Monzen",
			zaisen = "Aun",
			speaker = "Aun",
			hyojo = "Yorokobi",
		},
	},
	-- 伊賀2 の新しい配置（#159）。#199 の本人の依頼（2026-11-27「セリフを最低限に絞る」）で、1 回の遊びで出るのは 17 本ほど
	-- （前は最大 34 本。後から足した行で、今は最大 21 本。2026-11-28 の見直しの 2 行と、#231 の七の砦のハヤテの 1 行）。文は Serifu.luau、写しは docs/map/iga-2.md。話者はハヤテと、付いてくる 4 人とアトザ（Dankai.luau の tsuiju）
	-- - 咲耶・狐白・岩爺の行でここに置くのは、台本が書いた狐白の一言（開始の行と、初遭遇の「邪魔。どいて。」）だけ。倒れた時は、
	--   3 人とも自分の人物の組の台詞を言う（TaihiSerifu.luau。#229・#230。前は Stages.luau の mugon で黙らせていた）。
	--   無言の字幕（「...」）は #199 で外した
	-- - 開始は、ハヤテ → 狐白の一言 → ハヤテ。続けて最初の段の目標の指示が出る（DankaiService が後から送るので、
	--   順番待ちの末尾に並ぶ）
	-- - 4 人は別々の拠点で囲まれている（令は味方拠点、結は五の砦、紫苑は九の砦、餡音は十の砦）。それぞれ、助けられる前に
	--   体力が半分を切ったら苦戦の一言を 1 回（TairyokuHanbun の hito。tsuiju が false の間だけ。早く助ければ出ない）、
	--   助けたときに一言を 1 回（令は襲来の段、結は五の砦の 3 人を倒した段、紫苑と餡音はそれぞれの砦の制圧）
	-- - 脱出の成功の一言は、最後の段が済むとすぐ決着に入るのでここに置かない（Ketchaku.luau の stageShime の Iga2ShinDasshutsu）
	-- - 目標は知らせの並びに残して出ている（Dankai.luau）
	Iga2Shin = {
		-- 開始: 城が攻められ、4 人があちこちで囲まれている
		{ id = "Iga2ShinKaishi2", kikkake = "Kaishi", speaker = "Hayate", hyojo = "Ikari" },
		{ id = "Iga2ShinKaishi3", kikkake = "Kaishi", speaker = "KariKohaku", hyojo = "Tsujo" },
		{ id = "Iga2ShinKaishi7", kikkake = "Kaishi", speaker = "Hayate", hyojo = "Ikari" },
		-- 最初の狐白に近づいた
		{
			id = "Iga2ShinKohakuSoguu",
			kikkake = "Soguu",
			jonin = "KariKohaku",
			speaker = "KariKohaku",
			hyojo = "Tsujo",
		},
		-- 令（味方拠点）: 苦戦の一言と、助けた後（襲来の段が済んだ）の一言
		{
			id = "Iga2ShinKusenRei",
			kikkake = "TairyokuHanbun",
			hito = "KariRei",
			tsuiju = { KariRei = false },
			speaker = "KariRei",
			hyojo = "Kumon",
		},
		{
			id = "Iga2ShinShurai2",
			kikkake = "Dankai",
			dan = "Shurai",
			speaker = "KariRei",
			hyojo = "Kumon",
		},
		-- 次に四の砦を落とす理由（二の門を開ける）と、後ろから追手が出たことをハヤテが言う（#199 の PM判断 2026-11-27 22:30
		-- のセリフの見直し。本人「削りすぎて情報が分かんなくなってるところがあった気がする」。目標の文「四の砦を落とせ！」
		-- だけでは、結のいる五の砦へ向かわずに四の砦を落とす理由が伝わらない。開発の仮の文）
		{
			id = "Iga2ShinShurai4",
			kikkake = "Dankai",
			dan = "Shurai",
			speaker = "Hayate",
			hyojo = "Ikari",
			kari = true,
		},
		-- 五の砦へ入った（岩爺と上忍 2 人が出る）: 令が父の様子に気づく
		{
			id = "Iga2ShinGoban2",
			kikkake = "Dankai",
			dan = "Goban",
			speaker = "KariRei",
			hyojo = "Odoroki",
		},
		{
			id = "Iga2ShinGoban4",
			kikkake = "Dankai",
			dan = "Goban",
			speaker = "KariRei",
			hyojo = "Kumon",
		},
		-- 結（五の砦）: 苦戦の一言と、助けた後（五の砦の 3 人を倒した。三の門が開く）の一言
		{
			id = "Iga2ShinKusenYui",
			kikkake = "TairyokuHanbun",
			hito = "KariYui",
			tsuiju = { KariYui = false },
			speaker = "KariYui",
			hyojo = "Kumon",
		},
		{
			id = "Iga2ShinGobanGekiha",
			kikkake = "Dankai",
			dan = "GobanGekiha",
			speaker = "KariYui",
			hyojo = "Ikari",
		},
		-- 七の砦へ入った（岩爺・咲耶・狐白が出る）。3 人が同時に出たことをハヤテが言い（#231 の PM判断 2026-12-01。本人の
		-- 依頼 2026-12-01「『三人同時』『しつこい』みたいなのを誰かに言わせて」。開発の仮の文）、結が咲耶の様子に気づく。
		-- 敵の 3 人の行はここに置かない（倒れた時の台詞は TaihiSerifu.luau）
		{
			id = "Iga2ShinNanaban1",
			kikkake = "Dankai",
			dan = "Nanaban",
			speaker = "Hayate",
			hyojo = "Ikari",
			kari = true,
		},
		{
			id = "Iga2ShinNanaban2",
			kikkake = "Dankai",
			dan = "Nanaban",
			speaker = "KariYui",
			hyojo = "Odoroki",
		},
		-- 紫苑（九の砦）: 苦戦の一言と、助けた後（味方軍が九の砦を制圧した）の一言
		{
			id = "Iga2ShinKusenShion",
			kikkake = "TairyokuHanbun",
			hito = "KariShion",
			tsuiju = { KariShion = false },
			speaker = "KariShion",
			hyojo = "Kumon",
		},
		{
			id = "Iga2ShinKyushutsuShion",
			kikkake = "Seiatsu",
			gun = "Mikatagun",
			kyoten = "Toride9",
			speaker = "KariShion",
			hyojo = "Yorokobi",
		},
		-- 餡音（十の砦）: 苦戦の一言と、助けた後（味方軍が十の砦を制圧した）の一言
		{
			id = "Iga2ShinKusenAnne",
			kikkake = "TairyokuHanbun",
			hito = "KariAnne",
			tsuiju = { KariAnne = false },
			speaker = "KariAnne",
			hyojo = "Kumon",
		},
		{
			id = "Iga2ShinKyushutsuAnne",
			kikkake = "Seiatsu",
			gun = "Mikatagun",
			kyoten = "Toride10",
			speaker = "KariAnne",
			hyojo = "Yorokobi",
		},
		-- 救出の段が済んだ（九の砦と十の砦を両方落とした。五の門が開く）: 4 人がそろい、ここから脱出へ向かう区切り
		-- （#199 で外した行を、セリフの見直しで戻した。文は本人の清書のまま）
		{
			id = "Iga2ShinKyushutsu",
			kikkake = "Dankai",
			dan = "Kyushutsu",
			speaker = "KariYui",
			hyojo = "Yorokobi",
		},
		-- 終盤の延長（本人の指示 2026-11-27）。文は本人が承認した仮の文
		-- 十一の砦へ入った（五の門が閉じ、岩爺が 3 人出る。幻術）
		{
			id = "Iga2ShinWana2",
			kikkake = "Dankai",
			dan = "Wana",
			speaker = "KariRei",
			hyojo = "Ikari",
		},
		-- 岩爺が 3 人出た時に、アトザが外から六の門を開けて駆けつける（#202 の本人の依頼 2026-11-27。前は罠の将を 1 人倒した後。
		-- 令の一言の後に並ぶ）
		{
			id = "Iga2ShinAtoza1",
			kikkake = "Dankai",
			dan = "Wana",
			speaker = "Atoza",
			hyojo = "Ikari",
		},
		{
			id = "Iga2ShinAtoza3",
			kikkake = "Dankai",
			dan = "Wana",
			speaker = "Atoza",
			hyojo = "Ikari",
		},
		-- 追手の強さの組の将（一の砦の追手・無限の追手。出し直した回の咲耶と狐白も）に近づいた（#232 の本人の依頼 2026-12-01
		-- 「敵追手とプレイヤーが出会った場合、ハヤテ『追手にかまうな。逃げるぞ！』って言わせて」）。追手の出撃 1 回につき 1 回で、
		-- 前のこの行から 45 秒（Config の KurikaeshiMachi）は出さない。何度も出るので物語の行ではなく、
		-- 物語の順の並びの後ろに置く
		{
			id = "Iga2ShinOiteSoguu",
			kikkake = "Soguu",
			tsuyosa = "Oite",
			kurikaeshi = true,
			speaker = "Hayate",
			hyojo = "Ikari",
		},
	},
	-- 伊賀4（#416。文は Serifu.luau、原稿は docs/map/iga-4.md の「台詞」）
	-- - 開始は 3 行（#416 の PM判断 2026-12-09 17:10）: 対面のアトザ → 孫市、続けて孫市の「撃て！」。最初の段の目標が続く
	-- - 段の始めの一言: 3 段（陽動）の始めに尾根口の久遠、6 段の始め（最後の祈りが済んで柵が開いた時。#501）に中の柵の弁天
	--   （前の段が済んだ時）。
	--   段の済んだ時の行は Dankai.luau の段の効果 Serifu
	-- - 狐白の陣の狐白（#406）は攻めて来ず、倒せない強敵のまま（Dankai.luau の Iga4 の kyoteki）。近づくと一言
	--   （何度も出る行。狐白の 1 回の出撃につき 1 回、前のこの行から KurikaeshiMachi 秒は出さない）
	-- - 雑賀の名前つきの将 5 人（久遠・弁天・瀬織・イチヤ・凪紗）は、初めて近づいた時に一言（#502。1 出撃 1 回の物語の行）
	Iga4 = {
		{ id = "Iga4Kaishi1", kikkake = "Kaishi", speaker = "Atoza", hyojo = "Tsujo" },
		{ id = "Iga4Kaishi2", kikkake = "Kaishi", speaker = "KariMagoichi", hyojo = "Ikari" },
		{ id = "Iga4Kaishi3", kikkake = "Kaishi", speaker = "KariMagoichi", hyojo = "Ikari" },
		-- 総攻撃の前の首領の一言（本人 2026-12-19「総攻撃する前に、各ステージの首領から一言欲しい」。開発の仮の文）
		{
			id = "Iga4Sokogeki",
			kikkake = "Sokogeki",
			gun = "Tekigun",
			speaker = "KariMagoichi",
			hyojo = "Ikari",
			kari = true,
		},
		{ id = "Iga4Kuon", kikkake = "Dankai", dan = "Monomi", speaker = "KariKuon", hyojo = "Tsujo" },
		{ id = "Iga4BentenKohaku", kikkake = "Dankai", dan = "Inori", speaker = "KariBenten", hyojo = "Kumon" },
		{
			id = "Iga4KohakuSoguu",
			kikkake = "Soguu",
			jonin = "KariKohakuSai",
			kurikaeshi = true,
			speaker = "KariKohakuSai",
			hyojo = "Tsujo",
		},
		{
			id = "Iga4KuonSoguu",
			toujo = true,
			kikkake = "Soguu",
			jonin = "KariKuon",
			speaker = "KariKuon",
			hyojo = "Tsujo",
		},
		{
			id = "Iga4BentenSoguu",
			toujo = true,
			kikkake = "Soguu",
			jonin = "KariBenten",
			speaker = "KariBenten",
			hyojo = "Tsujo",
		},
		{
			id = "Iga4SeoriSoguu",
			toujo = true,
			kikkake = "Soguu",
			jonin = "KariSeori",
			speaker = "KariSeori",
			hyojo = "Tsujo",
		},
		{
			id = "Iga4IchiyaSoguu",
			toujo = true,
			kikkake = "Soguu",
			jonin = "KariIchiya",
			speaker = "KariIchiya",
			hyojo = "Tsujo",
		},
		{
			id = "Iga4NagisaSoguu",
			toujo = true,
			kikkake = "Soguu",
			jonin = "KariNagisa",
			speaker = "KariNagisa",
			hyojo = "Tsujo",
		},
	},
	-- 甲賀1「消えた咲耶」（#590。文は親 #585 の「台詞」の表のまま。Serifu.luau）
	-- - 開始の 4 行 → 谷口の陣に味方の隊が近づいた時（初めて敵に当たる所）にコンガ
	-- - 西の陣のゴコウに初めて近づいた時にゴコウと宇迦。ゴコウが倒れた時の一言は本人の台詞なので TaihiSerifu.luau の組 Goko
	-- - 東の陣の狐白の分身を倒した時に於兎と宇迦（討ち取りの台詞が出る撃破でも省かない。habukanai）。分身は黙らせる人物
	--   （Stages.luau の mugon）なので、狐白本人の退避・撃破の台詞は出ない
	-- - 3 段（合流）が済んで砦の中に狐白が出る時に、咲耶が 2 行と狐白が 1 行
	-- - 於兎・宇迦・コンガは味方の将（NPC）の ID で書く。操作キャラクターの於兎・宇迦で出撃していても、将の台詞として出る
	Koga1 = {
		{ id = "Koga1Kaishi1", kikkake = "Kaishi", speaker = "KariKongaKo", hyojo = "Kumon" },
		{ id = "Koga1Kaishi2", kikkake = "Kaishi", speaker = "KariOtoKo", hyojo = "Odoroki" },
		{ id = "Koga1Kaishi3", kikkake = "Kaishi", speaker = "KariUkaKo", hyojo = "Tsujo" },
		{ id = "Koga1Kaishi4", kikkake = "Kaishi", speaker = "KariKongaKo", hyojo = "Kumon" },
		{
			id = "Koga1Teki",
			kikkake = "Sekkin",
			gun = "Tekigun",
			kyoten = "TaniguchiJin",
			kaishiGo = true,
			speaker = "KariKongaKo",
			hyojo = "Tsujo",
		},
		{
			id = "Koga1Goko1",
			toujo = true,
			kikkake = "Soguu",
			jonin = "KariGoko",
			speaker = "KariGoko",
			hyojo = "Yorokobi",
		},
		{
			id = "Koga1Goko2",
			toujo = true,
			kikkake = "Soguu",
			jonin = "KariGoko",
			speaker = "KariUkaKo",
			hyojo = "Odoroki",
		},
		{
			id = "Koga1Bunshin1",
			kikkake = "Gekiha",
			jonin = "KariKohakuBun",
			habukanai = true,
			speaker = "KariOtoKo",
			hyojo = "Odoroki",
		},
		{
			id = "Koga1Bunshin2",
			kikkake = "Gekiha",
			jonin = "KariKohakuBun",
			habukanai = true,
			speaker = "KariUkaKo",
			hyojo = "Tsujo",
		},
		-- 砦の中で狐白と戦い続けている咲耶（配置の ikkiuchi。#654）が押され始めた時。続けて「咲耶が危ない！ 救援を」の知らせが出る
		{
			id = "Koga1Kusen",
			kikkake = "TairyokuHanbun",
			jonin = "KariSakuyaKo",
			speaker = "KariSakuyaKo",
			hyojo = "Kumon",
		},
		{ id = "Koga1Goryu1", kikkake = "Dankai", dan = "Goryu", speaker = "KariSakuyaKo", hyojo = "Yorokobi" },
		{ id = "Koga1Goryu2", kikkake = "Dankai", dan = "Goryu", speaker = "KariSakuyaKo", hyojo = "Kumon" },
		{ id = "Koga1Goryu3", kikkake = "Dankai", dan = "Goryu", speaker = "KariKohakuKo", hyojo = "Tsujo" },
	},
	-- 甲賀2「岩爺の追撃」（#671。文は親 #656 の「台詞」の表のままで、橋の封鎖の行は #678。Serifu.luau）
	-- - 段の始まりの行は、前の段が済んだ時（Dankai）に置く。橋を渡ろうとする時から先（4 段が済んだ時から）は、秒をずらして並べるので
	--   段の効果 Serifu（Dankai.luau）に置く
	-- - ゴコウが倒れた時の一言（罠が開く合図）は本人の台詞なので TaihiSerifu.luau の組 GokoKoga2。関で待つ 2 度目のゴコウと
	--   シンラが倒れた時は、組 GokoSaiKoga2・ShinraSaiKoga2
	-- - 囲まれた時の一言は Kyuchi.luau の FUKAKU、救った時のお礼は OREI
	-- - 岩爺が捕まったことは、味方の誰も言わない（甲賀3 につながる。#656）
	Koga2 = {
		{ id = "Koga2Kaishi1", kikkake = "Kaishi", speaker = "KariUkaKo", hyojo = "Kumon" },
		{ id = "Koga2Kaishi2", kikkake = "Kaishi", speaker = "KariGanziKo", hyojo = "Tsujo" },
		{ id = "Koga2Kaishi3", kikkake = "Kaishi", speaker = "KariKongaKo", hyojo = "Tsujo" },
		{ id = "Koga2Toka1", dan = "Toka", kikkake = "Dankai", speaker = "KariOtoKo", hyojo = "Yorokobi" },
		{ id = "Koga2Toka2", dan = "Toka", kikkake = "Dankai", speaker = "KariUkaKo", hyojo = "Kumon" },
		{ id = "Koga2Hashi0", dan = "Toka", kikkake = "Dankai", speaker = "KariGanziKo", hyojo = "Ikari" },
		{
			id = "Koga2Goko",
			toujo = true,
			jonin = "KariGoko",
			kikkake = "Soguu",
			speaker = "KariGoko",
			hyojo = "Yorokobi",
		},
		{ id = "Koga2Wana1", dan = "Tsuigeki", kikkake = "Dankai", speaker = "KariKongaKo", hyojo = "Odoroki" },
		{ id = "Koga2Wana2", dan = "Tsuigeki", kikkake = "Dankai", speaker = "KariGanziKo", hyojo = "Ikari" },
	},
	-- 甲賀3「望まぬ進軍」（#698。文は親 #690 の「台詞」の表のままで、抜け穴を探す 2 行と門が開いた 1 行は #704、留守を突かれた
	-- 令と結の 2 行と、宇迦とイズナの 2 行は #707、石舟斎の 1 行は #708。Serifu.luau）
	-- - 開戦の行は、始まりのムービーを見た人にも飛ばした人にも出すので、kaishiScene を書かない
	-- - 段の始めの行は、前の段が済んだ時（Dankai）に置く。結の「もたない」は中の砦が落ちた時（倒しても戻ってくるので、撃破では言わせない）
	-- - コンガの行に続くハヤテの行は、戦場にいない人物なので、段の効果 Serifu（Dankai.luau の 5 段）に置く
	-- - 金鬼と石舟斎（#708）が倒れた時の一言は TaihiSerifu.luau の組 KanaOni・Sekishusai。令は倒れた時に黙る（Stages.luau の mugon）
	Koga3 = {
		{ id = "Koga3Kaishi", kikkake = "Kaishi", speaker = "KariGanziKo", hyojo = "Ikari" },
		-- ハヤテたちの留守を突かれた、令と結のやりとり（#707）
		{ id = "Koga3Rusu1", kikkake = "Kaishi", speaker = "KariReiIga", hyojo = "Odoroki" },
		{ id = "Koga3Rusu2", kikkake = "Kaishi", speaker = "KariYuiIga", hyojo = "Kumon" },
		-- 最初の 1 つを落とした時。門と地下道が閉じているので、始めに落とせるのは外の陣だけ
		{ id = "Koga3SotoJin", kikkake = "Seiatsu", gun = "Mikatagun", speaker = "KariOtoKo", hyojo = "Yorokobi" },
		{ id = "Koga3Shinobi", dan = "SotoJin", kikkake = "Dankai", speaker = "KariReiIga", hyojo = "Ikari" },
		-- 忍び込む所を尋ねて答える 2 行。片方だけが残らないよう、2 行とも話者が離脱していても出す
		{
			id = "Koga3Doko1",
			dan = "SotoJin",
			kikkake = "Dankai",
			speaker = "KariOtoKo",
			hyojo = "Odoroki",
			ridatsuDemo = true,
		},
		{
			id = "Koga3Doko2",
			dan = "SotoJin",
			kikkake = "Dankai",
			speaker = "KariUkaKo",
			hyojo = "Tsujo",
			ridatsuDemo = true,
		},
		-- 三つの門のどれか 1 つが最初に開いた時（2 段は、門を開ける拠点のどれか 1 つで済む）
		{
			id = "Koga3MonAki",
			dan = "Shinobi",
			kikkake = "Dankai",
			speaker = "KariOtoKo",
			hyojo = "Yorokobi",
			ridatsuDemo = true,
		},
		{
			id = "Koga3Shion",
			toujo = true,
			jonin = "KariShionIga",
			kikkake = "Soguu",
			speaker = "KariShionIga",
			hyojo = "Kumon",
		},
		{
			id = "Koga3Yui",
			toujo = true,
			jonin = "KariYuiIga",
			kikkake = "Soguu",
			speaker = "KariYuiIga",
			hyojo = "Odoroki",
		},
		{
			id = "Koga3Anne",
			toujo = true,
			jonin = "KariAnneIga",
			kikkake = "Soguu",
			speaker = "KariAnneIga",
			hyojo = "Yorokobi",
		},
		{
			id = "Koga3NakaToride",
			kikkake = "Seiatsu",
			gun = "Mikatagun",
			kyoten = "NakaToride",
			speaker = "KariYuiIga",
			hyojo = "Kumon",
		},
		{ id = "Koga3Kakei", dan = "Sannomaru", kikkake = "Dankai", speaker = "KariGanziKo", hyojo = "Ikari" },
		-- 城を焼く命に、宇迦が姉のイズナへ尋ねて答える 2 行（#707）。片方だけが残らないよう、2 行とも話者が離脱していても出す
		{
			id = "Koga3Shimai1",
			dan = "Sannomaru",
			kikkake = "Dankai",
			speaker = "KariUkaKo",
			hyojo = "Kumon",
			ridatsuDemo = true,
		},
		{
			id = "Koga3Shimai2",
			dan = "Sannomaru",
			kikkake = "Dankai",
			speaker = "KariIzunaKo",
			hyojo = "Tsujo",
			ridatsuDemo = true,
		},
		{ id = "Koga3Enjo", dan = "Kakei", kikkake = "Dankai", speaker = "KariReiIga", hyojo = "Odoroki" },
		{
			id = "Koga3KanaOni",
			toujo = true,
			jonin = "KariKanaOniIga",
			kikkake = "Soguu",
			speaker = "KariKanaOniIga",
			hyojo = "Ikari",
		},
		{
			id = "Koga3Sekishusai",
			toujo = true,
			jonin = "KariSekishusaiIga",
			kikkake = "Soguu",
			speaker = "KariSekishusaiIga",
			hyojo = "Ikari",
		},
		-- 誰が取り返しに来るかを先に伝える行なので、コンガが離脱していても出す（コンガは 1 度倒れると戻らない）
		{
			id = "Koga3Taimatsu",
			dan = "Ninomaru",
			kikkake = "Dankai",
			speaker = "KariKongaKo",
			hyojo = "Odoroki",
			ridatsuDemo = true,
		},
		{
			id = "Koga3Rei",
			toujo = true,
			jonin = "KariReiIga",
			kikkake = "Soguu",
			speaker = "KariReiIga",
			hyojo = "Ikari",
		},
	},
	-- 試験用ステージ。どのきっかけも1本ずつ確かめられるよう、伊賀第1ステージの台本のきっかけを試験用の上忍と首領に置き換えた。
	-- 味方軍は首領ハヤテと上忍3（西の Mikata1）、敵軍は首領と上忍1（中央の Teki1）・上忍2（東の Teki2）
	-- 伊賀3「甲賀の城 総攻め」（#252 の PM判断 2026-12-04 13:20。案の表を仮の文として入れた。文は Serifu.luau）。
	-- - 開始は、ハヤテ → アトザ → 令。続けて最初の段の目標が出る
	-- - 段の行は、前の段が済んだ時（次の段の目標と一緒）に 1 本。5 段（奥曲輪。#340）の始めはハヤテ、7 段（二の丸）の
	--   始め（6 段でイズナを倒して二の丸門が開いた時）は令の「二の丸が開いた」と結（援軍の門。#247）
	-- - 兵器の行は、その兵器の戦線の将が、出た時と守り切った時に 1 出撃 1 回。壊された時はハヤテが 1 出撃 1 回。
	--   「兵器が危ない」は今の札「<名前>が危ない！ 救援を」と重なるので置かない
	-- - 岩爺が個体として出た時に令とハヤテ。倒れた時と勝利は決着に入るので Ketchaku.luau の stageShime
	-- - 4 段の強敵の 2 行は Dankai.luau の kyoteki（#249）
	Iga3 = {
		{ id = "Iga3Kaishi1", kikkake = "Kaishi", speaker = "Hayate", hyojo = "Ikari" },
		{ id = "Iga3Kaishi2", kikkake = "Kaishi", speaker = "Atoza", hyojo = "Tsujo", kari = true },
		{ id = "Iga3Kaishi3", kikkake = "Kaishi", speaker = "KariRei", hyojo = "Kumon", kari = true },
		{ id = "Iga3Kishu", kikkake = "Dankai", dan = "Kaisen", speaker = "Karma", hyojo = "Tsujo" },
		{ id = "Iga3Kojo", kikkake = "Dankai", dan = "Kishu", speaker = "Hayate", hyojo = "Ikari", kari = true },
		{ id = "Iga3Sannomaru", kikkake = "Dankai", dan = "Kojo", speaker = "Hayate", hyojo = "Ikari", kari = true },
		-- 5 段の奥曲輪の始め（三の丸の 3 曲輪を落とした時。#340）
		{
			id = "Iga3Okukuruwa",
			kikkake = "Dankai",
			dan = "Sannomaru",
			speaker = "Hayate",
			hyojo = "Ikari",
			kari = true,
		},
		-- 7 段（二の丸）の始め = 6 段の門番のイズナを倒して二の丸門が開いた時（本人 2026-12-28。前は衝車が働いた時）
		{
			id = "Iga3Ninomaru1",
			kikkake = "Dankai",
			dan = "Monban",
			speaker = "KariRei",
			hyojo = "Odoroki",
			kari = true,
		},
		-- 援軍の門の行。援軍は 7 段（二の丸）の番から来る
		{
			id = "Iga3Ninomaru2",
			kikkake = "Dankai",
			dan = "Monban",
			speaker = "KariYui",
			hyojo = "Odoroki",
			kari = true,
		},
		{ id = "Iga3Honmaru", kikkake = "Dankai", dan = "Ninomaru", speaker = "Hayate", hyojo = "Ikari", kari = true },
		{
			id = "Iga3DetaTosekiki",
			kikkake = "Heiki",
			heiki = "Tosekiki",
			dekigoto = "Deta",
			speaker = "KariYui",
			hyojo = "Tsujo",
			kari = true,
		},
		{
			id = "Iga3DetaShosha",
			kikkake = "Heiki",
			heiki = "Shosha",
			dekigoto = "Deta",
			speaker = "Atoza",
			hyojo = "Ikari",
			kari = true,
		},
		{
			id = "Iga3DetaHiyadai",
			kikkake = "Heiki",
			heiki = "Hiyadai",
			dekigoto = "Deta",
			speaker = "KariAnne",
			hyojo = "Yorokobi",
			kari = true,
		},
		{
			id = "Iga3HataraitaTosekiki",
			kikkake = "Heiki",
			heiki = "Tosekiki",
			dekigoto = "Hataraita",
			speaker = "Karma",
			hyojo = "Tsujo",
		},
		{
			id = "Iga3HataraitaShosha",
			kikkake = "Heiki",
			heiki = "Shosha",
			dekigoto = "Hataraita",
			speaker = "Atoza",
			hyojo = "Ikari",
			kari = true,
		},
		{
			id = "Iga3HataraitaHiyadai",
			kikkake = "Heiki",
			heiki = "Hiyadai",
			dekigoto = "Hataraita",
			speaker = "Aun",
			hyojo = "Yorokobi",
		},
		{
			id = "Iga3Kowasareta",
			kikkake = "Heiki",
			dekigoto = "Kowasareta",
			speaker = "Hayate",
			hyojo = "Kumon",
			kari = true,
		},
		-- 甲賀の敵将 5 人が姿を現した時の、本人の一言（#324。岩爺の命で不本意ながら戦っている。大手番 KariKogaBan2 は
		-- コンガ、二丸番 KariKogaBan4 はイズナ。出し直しでまた出ても 1 回だけ）
		{
			id = "Iga3OtoDeru",
			toujo = true,
			kikkake = "Shutsugen",
			jonin = "KariOto",
			speaker = "KariOto",
			hyojo = "Kumon",
		},
		{
			id = "Iga3UkaDeru",
			toujo = true,
			kikkake = "Shutsugen",
			jonin = "KariUka",
			speaker = "KariUka",
			hyojo = "Kumon",
			kari = true,
		},
		{
			id = "Iga3OenDeru",
			toujo = true,
			kikkake = "Shutsugen",
			jonin = "KariOen",
			speaker = "KariOen",
			hyojo = "Tsujo",
			kari = true,
		},
		{
			id = "Iga3KongaDeru",
			toujo = true,
			kikkake = "Shutsugen",
			jonin = "KariKogaBan2",
			speaker = "KariKogaBan2",
			-- 気が進まない困り顔（5 種の中で近い Kumon。#590。前は Ikari）
			hyojo = "Kumon",
			kari = true,
		},
		{
			id = "Iga3IzunaDeru",
			toujo = true,
			kikkake = "Shutsugen",
			jonin = "KariKogaBan4",
			speaker = "KariKogaBan4",
			hyojo = "Tsujo",
			kari = true,
		},
		{
			id = "Iga3GanziDeru1",
			toujo = true,
			kikkake = "Shutsugen",
			jonin = "KariGanziJo",
			speaker = "KariRei",
			hyojo = "Odoroki",
			kari = true,
		},
		{
			id = "Iga3GanziDeru2",
			toujo = true,
			kikkake = "Shutsugen",
			jonin = "KariGanziJo",
			speaker = "Hayate",
			hyojo = "Ikari",
			kari = true,
		},
		-- 総攻撃の前の首領の一言（本人 2026-12-19「総攻撃する前に、各ステージの首領から一言欲しい」。文は本人
		-- （Serifu.luau）。岩爺は心を奪われたまま命じる。台本 docs/story にはまだ無いので kari のまま）
		{
			id = "Iga3Sokogeki",
			kikkake = "Sokogeki",
			gun = "Tekigun",
			speaker = "KariGanziJo",
			hyojo = "Tsujo",
			kari = true,
		},
	},
	Test = {
		{ id = "ShikenKaishi", kikkake = "Kaishi", speaker = "Hayate", hyojo = "Tsujo" },
		{ id = "ShikenSeiatsuTeki", kikkake = "Seiatsu", gun = "Tekigun", speaker = "Hayate", hyojo = "Ikari" },
		{
			id = "ShikenSeiatsuMikata",
			kikkake = "Seiatsu",
			gun = "Mikatagun",
			speaker = "ShikenJonin3",
			hyojo = "Yorokobi",
		},
		{
			id = "ShikenRakuseki",
			kikkake = "Hikei",
			jonin = "ShikenJonin1",
			hikei = "Rakuseki",
			speaker = "ShikenJonin1",
			hyojo = "Yorokobi",
		},
		{ id = "ShikenKoritsu", kikkake = "Koritsu", gun = "Mikatagun", speaker = "Hayate", hyojo = "Odoroki" },
		{
			id = "ShikenSekkinNishi",
			kikkake = "Sekkin",
			gun = "Mikatagun",
			shubi = "ShikenJonin3",
			butaiJonin = "ShikenJonin1",
			speaker = "ShikenJonin1",
			hyojo = "Ikari",
		},
		{
			id = "ShikenTaikyuNishi",
			kikkake = "TaikyuHanbun",
			gun = "Mikatagun",
			shubi = "ShikenJonin3",
			speaker = "ShikenJonin3",
			hyojo = "Kumon",
		},
		{ id = "ShikenOshi", kikkake = "Oshi", jonin = "ShikenJonin3", speaker = "Hayate", hyojo = "Odoroki" },
		{ id = "ShikenGekihaTeki", kikkake = "Gekiha", gun = "Tekigun", speaker = "Hayate", hyojo = "Yorokobi" },
		{ id = "ShikenSaigo", kikkake = "Saigo", jonin = "ShikenJonin1", speaker = "Hayate", hyojo = "Tsujo" },
		{
			id = "ShikenShutsugen",
			kikkake = "Shutsugen",
			jonin = "ShikenShuryo",
			speaker = "ShikenShuryo",
			hyojo = "Ikari",
		},
		{
			id = "ShikenShuryoHanbun",
			kikkake = "TairyokuHanbun",
			jonin = "ShikenShuryo",
			speaker = "ShikenShuryo",
			hyojo = "Odoroki",
		},
		{
			id = "ShikenKishinka",
			kikkake = "Hikei",
			jonin = "ShikenShuryo",
			hikei = "Kishinka",
			speaker = "ShikenShuryo",
			hyojo = "Ikari",
		},
		{
			id = "ShikenKishu",
			kikkake = "Kishu",
			jonin = "ShikenShuryo",
			speaker = "ShikenShuryo",
			hyojo = "Tsujo",
		},
		{
			id = "ShikenSekkinHonjin",
			kikkake = "Sekkin",
			gun = "Mikatagun",
			honjin = true,
			speaker = "Hayate",
			hyojo = "Odoroki",
		},
		{
			id = "ShikenHayateHanbun",
			kikkake = "TairyokuHanbun",
			jonin = "Hayate",
			speaker = "Hayate",
			hyojo = "Kumon",
		},
		{ id = "ShikenNokori10", kikkake = "Nokori", seconds = 600, speaker = "Hayate", hyojo = "Tsujo" },
		{ id = "ShikenNokori5", kikkake = "Nokori", seconds = 300, speaker = "Hayate", hyojo = "Ikari" },
		{ id = "ShikenHeiryoku", kikkake = "Heiryoku", value = 1, speaker = "Hayate", hyojo = "Kumon" },
		{ id = "ShikenGekihaJin", kikkake = "Gekiha", gun = "Tekigun", by = "Jin", speaker = "Jin", hyojo = "Tsujo" },
		{
			id = "ShikenGekihaTorika",
			kikkake = "Gekiha",
			gun = "Tekigun",
			by = "Torika",
			speaker = "Torika",
			hyojo = "Tsujo",
		},
		{
			id = "ShikenGekihaSekishusai",
			kikkake = "Gekiha",
			gun = "Tekigun",
			by = "Sekishusai",
			speaker = "Sekishusai",
			hyojo = "Yorokobi",
		},
		{
			id = "ShikenGekihaKanaOni",
			kikkake = "Gekiha",
			gun = "Tekigun",
			by = "KanaOni",
			speaker = "KanaOni",
			hyojo = "Yorokobi",
		},
	},
}

SenkyoSerifu.definitions = definitions

-- 登場の台詞（toujo。#560）の台詞 ID から、登場する将のキャラクター ID を引く表
local TOUJO: { [string]: string } = {}
for _, list in definitions do
	for _, entry in list do
		if entry.toujo and entry.jonin then
			TOUJO[entry.id] = entry.jonin
		end
	end
end

-- 台詞 id が敵将の登場の台詞（toujo）なら、登場する将のキャラクター ID。ほかは nil
function SenkyoSerifu.toujoJoninOf(id: string): string?
	return TOUJO[id]
end

-- ステージの発火の表。ステージの定義に senkyoSerifu があれば、そのステージの表を引く。表の無いステージは空
function SenkyoSerifu.entriesOf(stageId: string?): { Entry }
	if stageId == nil then
		return {}
	end
	local stage = Stages.get(stageId)
	local source = if stage and stage.senkyoSerifu then stage.senkyoSerifu else stageId
	return definitions[source] or {}
end

-- 値が before から after へ変わる間に、境 threshold を上から下へ越えたか（before は境以上、after は境より小さい）
function SenkyoSerifu.crossedBelow(before: number?, after: number?, threshold: number): boolean
	if before == nil or after == nil then
		return false
	end
	return before >= threshold and after < threshold
end

-- 拠点の条件（本陣か、担当の上忍の拠点か）が変化の拠点に合うか
local function kyotenMatches(entry: Entry, henka: Henka): boolean
	if entry.kyoten then
		return entry.kyoten == henka.kyoten
	end
	if entry.honjin then
		return henka.honjin == true
	end
	local shubi = entry.shubi
	return shubi ~= nil and henka.shubi ~= nil and table.find(henka.shubi, shubi) ~= nil
end

-- 表の行 entry の拠点の持ち主の条件（kyotenGun）が、今の持ち主 ima（拠点 ID から引く軍）に合うか。条件の無い行は合う。
-- 条件のある行は、置いた拠点の全部を、置いた軍が今持っているときだけ合う。ima が無い・ima にその拠点が無いときは合わない
function SenkyoSerifu.kyotenGunMatches(entry: Entry, ima: { [string]: Gun.Gun }?): boolean
	local joken = entry.kyotenGun
	if joken == nil then
		return true
	end
	if ima == nil then
		return false
	end
	for kyotenId, gun in joken do
		if ima[kyotenId] ~= gun then
			return false
		end
	end
	return true
end

-- 表の行 entry の付いてくる人物の条件（tsuiju）が、今の状態 ima（キャラクター ID から引く、付いたか）に合うか。条件の無い行は
-- 合う。条件のある行は、置いた人物の全部が、置いた状態のときだけ合う。ima が無い・ima にその人物が無いときは合わない
function SenkyoSerifu.tsuijuMatches(entry: Entry, ima: { [string]: boolean }?): boolean
	local joken = entry.tsuiju
	if joken == nil then
		return true
	end
	if ima == nil then
		return false
	end
	for hitoId, tsuita in joken do
		if ima[hitoId] ~= tsuita then
			return false
		end
	end
	return true
end

-- 発火の表の1行が、変化に合うか
function SenkyoSerifu.matches(entry: Entry, henka: Henka, params: Params?): boolean
	local p = params or Config.SenkyoSerifu
	local kikkake = entry.kikkake
	if kikkake ~= henka.kikkake then
		return false
	end
	local taijo = henka.taijo
	if entry.zaisen and taijo and taijo[entry.zaisen] then
		return false
	end
	if entry.taijo and not (taijo and taijo[entry.taijo]) then
		return false
	end
	if not SenkyoSerifu.kyotenGunMatches(entry, henka.kyotenGun) then
		return false
	end
	if not SenkyoSerifu.tsuijuMatches(entry, henka.tsuiju) then
		return false
	end
	if kikkake == "Kaishi" then
		return true
	elseif kikkake == "Seiatsu" then
		return entry.gun == henka.gun and (entry.kyoten == nil or entry.kyoten == henka.kyoten)
	elseif kikkake == "Koritsu" then
		return entry.gun == henka.gun
	elseif kikkake == "Sekkin" then
		if entry.gun ~= henka.gun or not kyotenMatches(entry, henka) then
			return false
		end
		return entry.butaiJonin == nil or entry.butaiJonin == henka.butaiJonin
	elseif kikkake == "TaikyuHanbun" then
		if entry.gun ~= henka.gun or not kyotenMatches(entry, henka) or henka.max == nil then
			return false
		end
		return SenkyoSerifu.crossedBelow(henka.before, henka.after, henka.max * p.HanbunRate)
	elseif kikkake == "Oshi" then
		local songai, aiteSongai = henka.songai, henka.aiteSongai
		if entry.jonin ~= henka.jonin or songai == nil or aiteSongai == nil then
			return false
		end
		return songai - aiteSongai >= p.OshiMargin
	elseif kikkake == "Hikei" then
		return entry.jonin == henka.jonin and entry.hikei == henka.hikei
	elseif kikkake == "Kishu" or kikkake == "Shutsugen" or kikkake == "Saigo" or kikkake == "Tochaku" then
		return entry.jonin == henka.jonin
	elseif kikkake == "Soguu" then
		local kyori = henka.kyori
		-- 将の行は jonin、強さの組の行は tsuyosa で合わせる（片方だけを置く。#232）
		local au = if entry.tsuyosa ~= nil
			then entry.jonin == nil and entry.tsuyosa == henka.tsuyosa
			else entry.jonin == henka.jonin
		return au and kyori ~= nil and kyori <= p.SoguuKyori
	elseif kikkake == "Sesshoku" then
		local kyori = henka.kyori
		return entry.hito ~= nil and entry.hito == henka.hito and kyori ~= nil and kyori <= p.SesshokuKyori
	elseif kikkake == "Gekiha" then
		if entry.by ~= nil and entry.by ~= henka.by then
			return false
		end
		if entry.jonin ~= nil then
			return entry.jonin == henka.jonin
		end
		return entry.gun ~= nil and entry.gun == henka.gun and henka.shuryo ~= true
	elseif kikkake == "TairyokuHanbun" then
		local after = henka.after
		-- 上忍・首領の行は jonin、付いてくる人物の行は hito で合わせる（片方だけを置く。互いの変化には合わない）
		local au = if entry.hito ~= nil
			then entry.jonin == nil and entry.hito == henka.hito
			else entry.jonin ~= nil and entry.jonin == henka.jonin
		if not au or henka.max == nil or after == nil or after <= 0 then
			return false
		end
		return SenkyoSerifu.crossedBelow(henka.before, after, henka.max * p.HanbunRate)
	elseif kikkake == "Nokori" then
		local seconds = entry.seconds
		return seconds ~= nil and SenkyoSerifu.crossedBelow(henka.before, henka.after, seconds)
	elseif kikkake == "Heiryoku" then
		local value, before = entry.value, henka.before
		return value ~= nil and before ~= nil and before > value and henka.after == value
	elseif kikkake == "Dankai" then
		return entry.dan ~= nil and entry.dan == henka.dan
	elseif kikkake == "Heiki" then
		return entry.dekigoto ~= nil
			and entry.dekigoto == henka.dekigoto
			and (entry.heiki == nil or entry.heiki == henka.heiki)
	elseif kikkake == "Sokogeki" then
		return entry.gun ~= nil and entry.gun == henka.gun
	elseif kikkake == "Kyuchi" then
		return true
	end
	return false
end

-- 位置 jonin の将の個体から、位置 players の出撃メンバーのうちいちばん近い人までの水平の距離。誰もいなければ nil
function SenkyoSerifu.saitanKyori(jonin: Point, players: { Point }): number?
	local saitan: number? = nil
	for _, player in players do
		local dx, dz = player.x - jonin.x, player.z - jonin.z
		local kyori = math.sqrt(dx * dx + dz * dz)
		if saitan == nil or kyori < saitan then
			saitan = kyori
		end
	end
	return saitan
end

-- 台詞を出してよいか。このステージでまだ出しておらず、話者が操作キャラクターなら、そのキャラクターで出撃した人がいる
function SenkyoSerifu.canPlay(entry: Entry, played: { [string]: boolean }, sortied: { [string]: boolean }): boolean
	if played[entry.id] then
		return false
	end
	local speaker = Characters.get(entry.speaker)
	if speaker and speaker.playable then
		return sortied[entry.speaker] == true
	end
	return true
end

-- 変化に合い、出してよい台詞を表の順に返す。played は書き換えない
function SenkyoSerifu.pick(
	entries: { Entry },
	henka: Henka,
	played: { [string]: boolean },
	sortied: { [string]: boolean },
	params: Params?
): { Entry }
	local result = {}
	for _, entry in entries do
		if SenkyoSerifu.matches(entry, henka, params) and SenkyoSerifu.canPlay(entry, played, sortied) then
			table.insert(result, entry)
		end
	end
	return result
end

-- pick で選んだ台詞 picked を出したことにして（played を書き換える）、送る台詞を返す。habuku なら（直接の最終撃破で討ち取りの
-- 台詞が出る撃破の Gekiha。Uchitori.habuku）、省かない印の行（habukanai。#590）のほかは送らない。出したことにするので、
-- 省いた台詞は後の撃破でも出ない
-- 繰り返し出す行（kurikaeshi。#232）は played に書かない（次に出せるかは KurikaeshiSerifu.luau が決める）
function SenkyoSerifu.dasu(picked: { Entry }, played: { [string]: boolean }, habuku: boolean?): { Entry }
	for _, entry in picked do
		if not entry.kurikaeshi then
			played[entry.id] = true
		end
	end
	if not habuku then
		return picked
	end
	local nokori = {}
	for _, entry in picked do
		if entry.habukanai then
			table.insert(nokori, entry)
		end
	end
	return nokori
end

-- 選んだ行 entry を、開始の行を送り終えた後へ回すか。kaishiGo の印のある行で、開始の段階がまだ済んでいない
-- （kaishiSunda が false。開始の行が出ている・待っている・これから届く）ときだけ true。開始の段階が済んだ後と、開始の
-- 行の無いステージ（戦闘のフェーズの始まりで済む）と、開始のイベントシーンを見終えたかスキップした後は、今までどおりすぐ送る
function SenkyoSerifu.atoHeMawasu(entry: Entry, kaishiSunda: boolean): boolean
	return entry.kaishiGo == true and not kaishiSunda
end

-- 表の kikkake の台詞のうち、まだ出していないものがあるか（見回りで確かめるきっかけを省くのに使う）
function SenkyoSerifu.hasPending(entries: { Entry }, kikkake: Kikkake, played: { [string]: boolean }): boolean
	for _, entry in entries do
		if entry.kikkake == kikkake and not played[entry.id] then
			return true
		end
	end
	return false
end

-- kikkake ごとに、置かなければならない条件
local REQUIRED: { [Kikkake]: { string } } = {
	Kaishi = {},
	Seiatsu = { "gun" },
	Koritsu = { "gun" },
	Sekkin = { "gun" },
	TaikyuHanbun = { "gun" },
	Oshi = { "jonin" },
	Hikei = { "jonin", "hikei" },
	Kishu = { "jonin" },
	Gekiha = {},
	Shutsugen = { "jonin" },
	Saigo = { "jonin" },
	Tochaku = { "jonin" },
	Soguu = {},
	Sesshoku = { "hito" },
	TairyokuHanbun = {},
	Nokori = { "seconds" },
	Heiryoku = { "value" },
	Dankai = { "dan" },
	Heiki = { "dekigoto" },
	Sokogeki = { "gun" },
	Kyuchi = {},
}

-- ステージの、段階の目標の付いてくる人物（Dankai.luau の tsuiju）のキャラクター ID。戦場に仮の姿で出て、台詞の話者になれる
local function tsuijuOf(stage: Stages.Stage): { [string]: boolean }
	local result: { [string]: boolean } = {}
	local teigi = Dankai.get(stage.id)
	for _, hito in if teigi then teigi.tsuiju or {} else {} do
		result[hito.id] = true
	end
	return result
end

-- ステージの NPC（首領と NPC の上忍）のキャラクター ID
local function npcsOf(stage: Stages.Stage): { [string]: boolean }
	local result: { [string]: boolean } = {}
	for _, id in stage.npcs do
		result[id] = true
	end
	if stage.shuryo.mikatagun then
		result[stage.shuryo.mikatagun] = true
	end
	if stage.shuryo.tekigun then
		result[stage.shuryo.tekigun] = true
	end
	return result
end

-- 発火の表 entries を、ステージ stage で出す台詞として確かめ、誤りを problems に足す。label は誤りの文の頭に付ける表の名前。
-- 台詞 ID の重なりは見ない（表をまたいで check が見る）
local function checkEntries(label: string, stage: Stages.Stage, entries: { Entry }, problems: { string })
	local npcs = npcsOf(stage)
	local tsuiju = tsuijuOf(stage)
	-- ステージの配置の拠点 ID（kyotenGun の拠点を確かめる）
	local haichiKyoten: { [string]: boolean } = {}
	local haichi = Haichi.get(stage.id)
	for _, kyoten in if haichi then haichi.kyoten else {} do
		haichiKyoten[kyoten.id] = true
	end
	-- ステージで上忍が出る強さの組（配置の部隊の組と、無限の追手が出し直す組。tsuyosa の組を確かめる。#232）
	local tsuyosaAru: { [string]: boolean } = {}
	for _, butai in if haichi then haichi.butai else {} do
		if butai.tsuyosa then
			tsuyosaAru[butai.tsuyosa] = true
		end
	end
	local dankai = Dankai.get(stage.id)
	local oiteMugen = if dankai then dankai.oiteMugen else nil
	if oiteMugen and oiteMugen.tsuyosa then
		tsuyosaAru[oiteMugen.tsuyosa] = true
	end
	-- ステージに出る人（NPC と、ストーリーのクランの操作キャラクターと、付いてくる人物）か
	local function appears(id: string): boolean
		local character = Characters.get(id)
		if not character then
			return false
		end
		return npcs[id] == true or tsuiju[id] == true or (character.playable and character.clan == stage.clan)
	end
	for index, entry in entries do
		local where = `{label} の {index} 行目（{entry.id}）`
		if not Serifu.textOf(entry.id) then
			table.insert(problems, `{where} の文が Serifu.luau に無い`)
		end
		if not table.find(SenkyoSerifu.kikkakeList, entry.kikkake) then
			table.insert(problems, `{where} のきっかけ {tostring(entry.kikkake)} は無い`)
			continue
		end
		if not appears(entry.speaker) then
			table.insert(problems, `{where} の話者 {entry.speaker} はこのステージに出ない`)
		end
		if Stages.mugonKa(stage.id, entry.speaker) and not Serifu.mugonGaIeru(entry.id) then
			table.insert(
				problems,
				`{where} の話者 {entry.speaker} は、このステージで黙らせている（Stages.luau の mugon。置けるのは無言の字幕と台本の一言だけ）`
			)
		end
		if entry.dan ~= nil and not Dankai.danOf(stage.id, entry.dan) then
			table.insert(problems, `{where} の段 {entry.dan} はこのステージの段階の目標に無い`)
		end
		if not table.find(RemoteSchema.hyojo, entry.hyojo) then
			table.insert(problems, `{where} の表情 {tostring(entry.hyojo)} は無い`)
		end
		for _, field in REQUIRED[entry.kikkake] do
			if (entry :: any)[field] == nil then
				table.insert(problems, `{where} に {field} が無い`)
			end
		end
		if entry.gun ~= nil and not table.find(Gun.list, entry.gun) then
			table.insert(problems, `{where} の軍 {tostring(entry.gun)} は無い`)
		end
		if
			(entry.kikkake == "Sekkin" or entry.kikkake == "TaikyuHanbun")
			and not entry.honjin
			and not entry.shubi
			and not entry.kyoten
		then
			table.insert(problems, `{where} に拠点の条件（honjin か shubi か kyoten）が無い`)
		end
		if entry.kikkake == "TairyokuHanbun" and (entry.jonin == nil) == (entry.hito == nil) then
			table.insert(
				problems,
				`{where} に体力を見る人の条件（jonin か hito のどちらか 1 つ）が無い`
			)
		end
		if entry.kikkake == "Gekiha" and entry.jonin == nil and entry.gun == nil then
			table.insert(problems, `{where} に倒れる上忍の条件（jonin か gun）が無い`)
		end
		if entry.kikkake == "Soguu" and (entry.jonin == nil) == (entry.tsuyosa == nil) then
			table.insert(
				problems,
				`{where} に近づく相手の条件（jonin か tsuyosa のどちらか 1 つ）が無い`
			)
		end
		if entry.kikkake ~= "Soguu" and (entry.tsuyosa ~= nil or entry.kurikaeshi ~= nil) then
			table.insert(
				problems,
				`{where} の tsuyosa と kurikaeshi は、遭遇（Soguu）の行にしか書けない`
			)
		end
		if entry.tsuyosa ~= nil and not tsuyosaAru[entry.tsuyosa] then
			table.insert(
				problems,
				`{where} の強さの組 {entry.tsuyosa} で出る部隊が、このステージに無い（Haichi.luau の部隊か Dankai.luau の oiteMugen の tsuyosa）`
			)
		end
		if
			entry.toujo
			and (entry.jonin == nil or entry.kurikaeshi or (entry.kikkake ~= "Shutsugen" and entry.kikkake ~= "Soguu"))
		then
			table.insert(
				problems,
				`{where} の toujo（登場の台詞）は、jonin のある 1 回だけの出現（Shutsugen）か遭遇（Soguu）の行にしか書けない`
			)
		end
		if entry.kurikaeshi and Serifu.isMonogatari(entry.id) then
			table.insert(
				problems,
				`{where} は繰り返し出す行なのに、物語の行（Serifu.luau の monogatariIds）になっている`
			)
		end
		if entry.habukanai and entry.kikkake ~= "Gekiha" then
			table.insert(problems, `{where} の habukanai は、撃破（Gekiha）の行にしか書けない`)
		end
		if
			entry.ridatsuDemo
			and (entry.speaker == entry.jonin or entry.speaker == entry.butaiJonin or entry.speaker == entry.zaisen)
		then
			table.insert(
				problems,
				`{where} の ridatsuDemo は、話者が戦場にいることが条件（jonin・butaiJonin・zaisen）の行には書けない`
			)
		end
		if entry.hito ~= nil and not tsuiju[entry.hito] then
			table.insert(
				problems,
				`{where} の hito {entry.hito} はこのステージの付いてくる人物に無い`
			)
		end
		for _, field in { "jonin", "shubi", "butaiJonin", "zaisen", "taijo" } do
			local id = (entry :: any)[field]
			if id ~= nil and not npcs[id] then
				table.insert(problems, `{where} の {field} {id} はこのステージの NPC に無い`)
			end
		end
		if entry.by ~= nil then
			local character = Characters.get(entry.by)
			if not character or not character.playable or character.clan ~= stage.clan then
				table.insert(
					problems,
					`{where} の by {entry.by} はこのストーリーの操作キャラクターでない`
				)
			end
		end
		if entry.hikei ~= nil and not Hikei.get(entry.hikei) then
			table.insert(problems, `{where} の秘計 {entry.hikei} は無い`)
		end
		local kyotenGun = entry.kyotenGun
		if kyotenGun ~= nil then
			-- 誤りの文の順を決めるため、拠点 ID の順に見る
			local kyotenIds = {}
			for kyotenId in kyotenGun do
				table.insert(kyotenIds, kyotenId)
			end
			table.sort(kyotenIds)
			if #kyotenIds == 0 then
				table.insert(problems, `{where} の kyotenGun に拠点が無い`)
			end
			for _, kyotenId in kyotenIds do
				if not haichiKyoten[kyotenId] then
					table.insert(
						problems,
						`{where} の kyotenGun の拠点 {kyotenId} はこのステージの配置に無い`
					)
				end
				local gun = kyotenGun[kyotenId]
				if not table.find(Gun.list, gun) then
					table.insert(
						problems,
						`{where} の kyotenGun の拠点 {kyotenId} の軍 {tostring(gun)} は無い`
					)
				end
			end
		end
		local tsuijuJoken = entry.tsuiju :: { [string]: any }?
		if tsuijuJoken ~= nil then
			-- 誤りの文の順を決めるため、キャラクター ID の順に見る
			local hitoIds = {}
			for hitoId in tsuijuJoken do
				table.insert(hitoIds, hitoId)
			end
			table.sort(hitoIds)
			if #hitoIds == 0 then
				table.insert(problems, `{where} の tsuiju に人物が無い`)
			end
			for _, hitoId in hitoIds do
				if not tsuiju[hitoId] then
					table.insert(
						problems,
						`{where} の tsuiju の人物 {hitoId} はこのステージの付いてくる人物に無い`
					)
				end
				local tsuita = tsuijuJoken[hitoId]
				if type(tsuita) ~= "boolean" then
					table.insert(
						problems,
						`{where} の tsuiju の人物 {hitoId} の状態 {tostring(tsuita)} は true か false でない`
					)
				end
			end
		end
	end
end

-- 表の行が、ステージ stage（NPC は npcs）の戦場で流れるか（kaishiScene の行は、開始のイベントシーンがその ID のときだけ。
-- shoGaDeruToki の行は、jonin と zaisen と taijo の将がステージにいるときだけ）
local function nagareruGyo(entry: Entry, npcs: { [string]: boolean }, stage: Stages.Stage): boolean
	if entry.kaishiScene and stage.eventScenes.start ~= entry.kaishiScene then
		return false
	end
	if not entry.shoGaDeruToki then
		return true
	end
	for _, id in { entry.jonin or "", entry.zaisen or "", entry.taijo or "" } do
		if id ~= "" and not npcs[id] then
			return false
		end
	end
	return true
end

-- ステージで実際に流れる行（entriesOf から、出ない将の行を除く）
function SenkyoSerifu.nagareruOf(stageId: string?): { Entry }
	local entries = SenkyoSerifu.entriesOf(stageId)
	local stage = if stageId then Stages.get(stageId) else nil
	if not stage then
		return entries
	end
	local npcs = npcsOf(stage)
	local result = {}
	for _, entry in entries do
		if nagareruGyo(entry, npcs, stage) then
			table.insert(result, entry)
		end
	end
	return result
end

-- 発火の表の誤りを並べる。誤りが無ければ空。
-- ほかのステージの表を引くステージ（Stages.luau の senkyoSerifu）は、その表の台詞がそのステージにも出せるかを確かめる
function SenkyoSerifu.check(): { string }
	local problems = {}
	local seen: { [string]: string } = {}
	for stageId, entries in definitions do
		local stage = Stages.get(stageId)
		if not stage then
			table.insert(problems, `ステージ {stageId} は Stages.luau に無い`)
			continue
		end
		for index, entry in entries do
			if seen[entry.id] then
				table.insert(
					problems,
					`{stageId} の {index} 行目（{entry.id}） の台詞 ID は {seen[entry.id]} と重なる`
				)
			end
			seen[entry.id] = stageId
		end
		checkEntries(stageId, stage, entries, problems)
	end
	for stageId, stage in Stages.definitions do
		local source = stage.senkyoSerifu
		if source == nil then
			continue
		end
		if definitions[stageId] then
			table.insert(
				problems,
				`ステージ {stageId} の表は、senkyoSerifu で {source} の表を引くので使われない`
			)
		end
		local entries = definitions[source]
		if not entries then
			table.insert(problems, `ステージ {stageId} の senkyoSerifu が指す {source} の表が無い`)
			continue
		end
		local npcs = npcsOf(stage)
		local nagareru = {}
		for _, entry in entries do
			if nagareruGyo(entry, npcs, stage) then
				table.insert(nagareru, entry)
			end
		end
		checkEntries(`{stageId}（{source} の表）`, stage, nagareru, problems)
	end
	return problems
end

return SenkyoSerifu
