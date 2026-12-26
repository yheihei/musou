--!strict
-- 部隊の飛び道具（#402。伊賀4 の鉄砲隊。弓や投石にも使える形）。配置の部隊の省ける欄 tobidogu（Haichi.luau）に種類の ID を
-- 書いた部隊に、狙う → 一斉に撃つ → 込め直す、をくり返させる。周期・帯の並べ方・帯の中か・遮りの計算は
-- ReplicatedStorage.Shared.Tobidogu、数値は Config.luau の Tobidogu 節にある。ステージ ID では分けない（欄のある部隊だけが通る）。
--
-- - 戦闘のフェーズ（Battle）の間だけ、Kankaku 秒ごとに全部の隊の周期を進める。欄の無い部隊は何もしない（今までどおり）。
--   配置に欄のある部隊が 1 つも無いステージ（伊賀1〜3）では、周期を回さない（窓口の SetTobidogu で付けた時だけ回す）
-- - 狙う相手は、隊の位置から射程の内の、相手の軍のプレイヤー → 将（上忍・首領）→ 部隊の順（壁と岩の向こうは狙わない）。
--   狙い始めに帯の位置と向きを決め、撃つ瞬間に帯の中にいる相手へ当てる（帯から出ていれば当たらない）。弾の物体は出さない
-- - 当て方は爆破罠（BakuhawanaService）と同じ受け口: プレイヤーは DamageService.damage（行の GuardWaru ならガードを割る当たり。
--   緊急回避の無敵は今までどおり効く）、将は JoninService.damage、下忍の個体は EnemyService.damage、部隊の個体として
--   出ていない兵は ButaiService.changeHeisu（帯 1 本ごとに行の HeisuSongai。見せない隊のデータの斉射は 1 回の合計を行の
--   DataSongai まで。#504）。1 回の斉射で同じ相手に 2 度は当てない（部隊を除く）
-- - 遮り: 遮る物の目印（<区画>.Mejirushi.Saegiri。竹束・土塁）は、帯を手前で切り、隊と相手の間にあれば当てない。時間で消える
--   領域（Combat/Saegiri。結の花吹雪）と、道の障壁の壁・落石の岩（将の型の見通しと同じ）も、間にあれば当てない
-- - 射線の帯は、ReplicatedStorage.Tobidogu（Folder）の Attribute の Shasen に、全部の隊の分を 1 つの文字列で書く（Tobidogu.
--   obiTextOf。新しい Remote は足さない。途中参加の画面にも届く）。描くのはクライアントの ShasenController。帯は全部で ObiMax
--   本までで、枠が無い隊は空くまで狙い始めない（見えない帯で撃たない）。出撃メンバーが ObiKyori の内にいない隊は、帯を
--   出さずにデータの上だけで撃ち、枠を使わない。見せる隊が狙い始める時は、残りの枠を、その隊と、すぐ後（その隊の狙う秒の
--   内）に狙える見せる隊とで分けて配る（#504。Tobidogu.haibunOf。1 隊に最低 1 本、構えた人数まで。隊 ID では分けない）。
--   狙い始めた後に初めて相手を見つけた隊は、帯が空くまで（狙う秒 1 つぶんまで）待つ
-- - 率いる将（鉄砲頭）を倒された隊は、行の Midare 秒乱れて撃たない（狙っている途中ならやめる）。将と隊の結び付きは撃破の
--   合図の前に切れる（JoninService.setHealth）ので、将 → 軍団の対応をここで持つ（kashiraOf）。再編・増援で作り直した部隊も
--   軍団で引く
-- - 倍率（込め直しの秒・予兆の秒）とミニマップに射線を出すかは、策の側（#405）が setKomenaoshiBairitsu・setNeraiBairitsu・
--   setMinimap で書き、ここが読む。出撃とロビーへ戻る時に戻す。策の側の入口は、段の効果 TobidoguKae（Dankai.luau。
--   DankaiService.setKokaUke で受ける。倍率は量の名前で Config.luau の Dankai 節の Ryo から引く）
-- - 段の効果 TobidoguKarauchi（#405 の PM判断 2026-12-08 09:10。伊賀4 の最初の一斉射撃の、柵の列の煙と音）も同じ受け口で
--   受ける: 効果に書いた隊（その軍団の、再編・増援で作り直した部隊も）が、斉射の時と同じ音と煙を 1 隊に 1 つ出す
--   （karauchi。選び方は Tobidogu.karauchiOf）。射線の帯は出さず、誰にも当てず、周期も変えない。出撃メンバーが近くに
--   いなくても出す（段の演出なので、見ている人がいるかで分けない）
-- - 天気（#404）が雨の間は撃たない。屋根の下の印（配置の tobidogu の yane）がある隊だけは雨でも撃てる（Tobidogu.uteru）。
--   雨かを読むのは下の ameKa の 1 か所だけ（天気の状態 TenkiService.ameKa。窓口の SetTobidoguAme は、天気を変えずに
--   飛び道具だけ雨として試す値）。戦闘の中で雨が降り出した（降っていない → 降っている）時は、雨で撃てなくなる隊の将が
--   一言を言う（種類の行の AmeSerifu。鉄砲は「火縄が…！」。選び方は Tobidogu.ameWashaOf。将のいない隊だけなら言わない）
-- - 撃てる間（様子が Ame でない間）、隊の下忍の個体は持ち場（隊の位置 = 帯の出どころの周りの自分の位置）で構えて撃ち、
--   近づいて斬りに来ない（#403 の PM判断 2026-12-08 07:15）。EnemyService.setMochibaProvider に mochibaOf を登録し、止まった
--   体は最後に狙った向きへ向く。雨で撃てない間（Ame）は何も返さないので、今までどおり刀で斬りに来る。乱れている間（Midare）は
--   持ち場で構えたまま撃たない。飛び道具の欄の無い部隊には何も返さない（伊賀1〜3 の下人は今までどおり）
-- - 組に並べ方の行（Config.luau の Tobidogu 節の Kumi の Narabi。#425。HeiKumiNarabi.luau）がある隊は、狙い始めるたびに
--   並びの向きを見直し（狙う向きが MukiKae 度より大きく外れた時だけ替える）、持ち場の様子に並び（narabi）を添える。個体は
--   帯の元の後ろに、並びの向きと直角の横の列で並ぶ（席を配るのは EnemyService）。まだ狙ったことの無い隊と、行の無い組の隊には
--   添えない（今までどおり隊の位置の周りの円）
-- - 種類の行に Kumi（モーションの組。HeiKumi.luau）がある隊のうち個体を出している隊の、今の様子と時刻を、同じ Folder の
--   Attribute の HeiKumi に 1 つの文字列で書く（HeiKumi.aizuTextOf。1 隊に 1 つの合図。中身が変わった時だけ）。込め直しの
--   始まりは撃つ時刻（狙う様子の終わる時刻。帯の utsuAt）で書くので、端末の撃つ姿は帯が光るのと同じ時に始まる
-- - 狙撃（#405。段の表 Dankai.luau の欄 sogeki の行。伊賀4 の最後の祈りの、孫市の狙撃）: 行の段の番の間（DankaiService.imaOf）、
--   種類の行（Tobidogu 節の Sogeki）の秒で 1 発ずつ狙って撃つ。狙う間は、狙う将の手前に射線の帯を出す（部隊の帯と同じ
--   Attribute に、先頭に並べて書く。帯の枠 ObiMax にも数える）。撃つ瞬間に、帯の中へ割って入っているプレイヤーのうち帯の元に
--   いちばん近い 1 人が受け（DamageService.damage。ガードを割る当たり。緊急回避の無敵で受けても、割って入ったことになる）、
--   狙う間は、帯を狙う将の今の位置へ合わせ直す（将が迎え撃ちに動いても、撃つ瞬間まで追う。一発必中）。
--   誰もいなければ狙う将が体力の上限の MatoWariai を失う（JoninService.setHealth）。遮る物の目印と花吹雪が射線を遮って
--   いれば誰にも当たらない。撃つ将か狙う将が倒れている発は撃たない。飛び道具の欄のある部隊が無いステージでも動く
--   行の欄 shirase があれば、1 発を狙い始めるたびに 1 回、狙い始めの知らせ（#478。「射線に入って受けろ！」）を Folder の
--   Attribute（Tobidogu.SOGEKI_SHIRASE_ATTRIBUTE）に書く。画面（HikeiNoticeController）が足元の帯の札に出す
-- - 狙撃の型（#409。孫市の一発必中。型の欄 Sogeki）: JoninKotaiService が型を出し始めた時に kataSogekiNerau で、撃つ将から
--   型の相手まで、上と同じ種類の行の帯を出させ、型の予備動作の終わりに上と同じ撃ち方で撃つ。帯は相手（プレイヤーか体）を
--   追い、撃つ前の行の Kotei 秒だけ止まる。帯の中の、帯の元にいちばん近いプレイヤーが受け、誰もいなければ外れ（将を狙う
--   行と違って、狙う相手の体力は減らさない）。型をやめたら（kataSogekiYameru）狙いもやめる。段の番は見ない。
--   種類の行に光る字（欄 Moji。#412 のイチヤの忍びいろは）があれば、狙う間は撃つ将の頭の上に字を書いて光らせ、撃つ時に
--   帯の先へ飛ばす（Combat/SogekiMoji。見た目だけ）
-- - 同じ将の狙撃の帯は同時に 1 本まで（#409 の PM判断 2026-12-10 08:45。段・人物で分けない）: 段の表の行が狙っている間と、狙撃の
--   型の狙う秒の内に行が狙い始める間は、その将は狙撃の型を選ばない（kataSogekiEraberuKa。Tobidogu.sogekiKakaruKa）。それでも
--   重なる時（窓口で出した時）は段の表の行を先にする: 行が狙っている将の型は狙わず（Fusagari）、行が狙い始めた将の型の狙いは
--   捨てる（Yuzutta）
-- - 銃の帯（#476。種類の行の Juko）は、知らせる帯の 9 つ目の値で銃と知らせる（Tobidogu.obiTextOf）。画面（ShasenController）が
--   狙う間の銃口のきらめき・撃つ瞬間の火と弾の筋を出す。煙と音は今までどおりここが帯の始め +3 に出す。プレイヤーへの当たりは
--   遠くからの当たり（Damage.Attack の tooku）として渡し、体力が減れば撃たれた向きの印が出る（DamageService・UtaretaMuki）。
--   種類の行に銃口の位置（JukoIchi）がある狙撃の型は、帯に銃口の位置（Obi の moto）を添え、煙と音もそこから出す（帯の始めは
--   体の真ん中で、相手が Nagasa より離れると撃つ将からも離れる）。狙撃の当たりの出どころは、撃つ将の体の位置（銃口にすると、
--   将のすぐ前にいる人には後ろから撃たれた向きになる）
-- - 撃ち手（#503。何もない所から撃たない）: 帯を出す隊（出撃メンバーが ObiKyori の内にいて、下忍の個体を出せる距離の隊。#567）の帯は、構えた下忍の体
--   （EnemyService.kamaeOf）から 1 本ずつ出す（Tobidogu.obiNoMoto。帯の数は体の数まで）。配置の欄 uchiguchi（建物の撃ち口。
--   鉄砲櫓の胸壁の狭間）の点から UchiguchiHankei の内に体が立っていれば、その口の点から出す。構えた体が 1 人もいない隊は
--   狙い始めず、個体の枠の優先（ButaiService.setWakuSaki。UteYobu 体まで）で体を先に出させる（すでに優先のある部隊は替えない。
--   体が出たか、誰も近くにいなくなったら外す）。狙っている間に体が全部倒れたら撃たない。撃つ瞬間の遮りと当たりの向き・煙と
--   音も帯の元（体の位置）から測る。帯を出さない遠くの隊は、今までどおり隊の位置からデータの上だけで撃つ
-- - 先に狙う将（#505。配置の欄 saki）: 射程の内にいれば、プレイヤーより先にその将を狙う（kohoOf の jun 0）。射線に割って
--   入ったプレイヤー（帯の中の、帯の元にいちばん近い遮られていない人。Tobidogu.kabauOf）より奥の将には当てない（どの隊の
--   帯でも同じ。プレイヤーは今までどおり受ける。記録の kabau）。率いる将のほかに隊を乱す将（配置の欄 kashira）を倒すと、
--   その隊も行の Midare 秒乱れる
-- - 撃ち手（#532。本人 2026-12-13）: 見せる隊の帯の元の体は、狙い始めてから撃つ姿が終わるまでその場を動かない
--   （EnemyService.setUchite。並び直しは撃ち終わってから）。撃つ前に倒れた・のけぞった・いなくなった撃ち手の帯は、その場で
--   消して撃たない（残りの撃ち手は撃つ）。撃ち手でない体は、斉射の間は狙う・撃つ姿をしない
-- - 組の並べ方の行に個体の数の上限（KotaiJogen。#532）がある隊は、一度に出す下忍の個体をその数までにする
--   （GeninKotaiService.setJogenProvider）。席の体が倒れた席は SekiMachi 秒空けたままで（EnemyService）、その間は帯が減る
-- - 窓口: DumpTobidogu・SetHeiKumiJogen・SetTobidogu・SetTobidoguBairitsu・SetTobidoguMinimap・SetTobidoguAme・MidasuTobidogu・SaegiruTobidogu・
--   SogekiNerau・KarauchiTobidogu

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Butai = require(ReplicatedStorage.Shared.Butai)
local Config = require(ReplicatedStorage.Shared.Config)
local Dankai = require(ReplicatedStorage.Shared.Dankai)
local Ground = require(ReplicatedStorage.Shared.Ground)
local Gun = require(ReplicatedStorage.Shared.Gun)
local Haichi = require(ReplicatedStorage.Shared.Haichi)
local HeiKumi = require(ReplicatedStorage.Shared.HeiKumi)
local HeiKumiNarabi = require(ReplicatedStorage.Shared.HeiKumiNarabi)
local Jonin = require(ReplicatedStorage.Shared.Jonin)
local Mejirushi = require(ReplicatedStorage.Shared.Mejirushi)
local Rakuseki = require(ReplicatedStorage.Shared.Rakuseki)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local Sounds = require(ReplicatedStorage.Shared.Sounds)
local Stages = require(ReplicatedStorage.Shared.Stages)
local Stats = require(ReplicatedStorage.Shared.Stats)
local Tobidogu = require(ReplicatedStorage.Shared.Tobidogu)
local Enkei = require(ReplicatedStorage.Shared.Enkei)
local Saegiri = require(script.Parent.Parent.Combat.Saegiri)
local SogekiMoji = require(script.Parent.Parent.Combat.SogekiMoji)
local Vfx = require(script.Parent.Parent.Combat.Vfx)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local ButaiService = require(script.Parent.ButaiService)
local DamageService = require(script.Parent.DamageService)
local DankaiService = require(script.Parent.DankaiService)
local EnemyService = require(script.Parent.EnemyService)
local GeninKotaiService = require(script.Parent.GeninKotaiService)
local GundanService = require(script.Parent.GundanService)
local JoninService = require(script.Parent.JoninService)
local KowasemonoService = require(script.Parent.KowasemonoService)
local KukakuService = require(script.Parent.KukakuService)
local KyotenService = require(script.Parent.KyotenService)
local MichiShohekiService = require(script.Parent.MichiShohekiService)
local SerifuService = require(script.Parent.SerifuService)
local StageService = require(script.Parent.StageService)
local TenkiService = require(script.Parent.TenkiService)

-- 部隊の飛び道具の設定（配置の欄か、窓口の SetTobidogu）。shikaku は席を配る四角（#425。配置の欄。拠点の中心から）、
-- shikakuSekai はそれを世界の位置へ直した覚え（拠点の目印を読めた時に mochibaOf が書く）
type Setsu = {
	shuruiId: string,
	shurui: Tobidogu.Shurui,
	yane: boolean,
	shikaku: { Haichi.SekiShikaku }?,
	shikakuSekai: { HeiKumiNarabi.Shikaku }?,
	-- 建物の撃ち口（#503。配置の欄。拠点の中心から）と、それを世界の位置へ直した覚え
	uchiguchi: { Haichi.UchiguchiTen }?,
	uchiguchiSekai: { Tobidogu.Ten }?,
	-- 先に狙う将（#505。配置の欄 saki。キャラクター ID）
	saki: string?,
}

-- 隊の周期と、狙っている帯
type Tai = {
	tai: Tobidogu.Tai,
	-- 狙い始めた時の隊の位置（帯の元）
	ox: number,
	oz: number,
	-- 狙っている帯（遮る物と壁の手前で切った後）と、切る前の帯（同じ並び。遮られたかの記録に使う）
	sen: { Tobidogu.Sen },
	moto: { Tobidogu.Sen },
	-- クライアントへ出している帯（出していなければ空）
	obi: { Tobidogu.Obi },
	-- 帯ごとの、撃ち手の体と、クライアントへ出している帯（#532。鍵は sen の中の帯。見せない隊は空）
	karada: { [Tobidogu.Sen]: Model },
	obiNo: { [Tobidogu.Sen]: Tobidogu.Obi },
	-- 帯を出した斉射の撃ち終わる時刻（os.clock。撃つ姿の終わりまで。#532）。狙うのをやめたら nil
	isseiMade: number?,
	-- 撃った回数と、撃つ前に撃ち手が倒れた・崩れたので取り消した帯の数（#532）
	utta: number,
	torikeshi: number,
	-- 狙っている斉射が、帯を出した（撃ち手の体から引いた）斉射か（#503。撃つ瞬間に撃ち手が残っているかを見る）
	miseta: boolean?,
	-- 今の様子（狙う・込め直し）が始まった時刻と終わる時刻（workspace:GetServerTimeNow の秒。隊の合図に書く。#403）
	hajimeS: number,
	madeS: number,
	-- 最後に狙った向き（水平。長さ 1。持ち場の体が向く。まだ狙っていなければ nil。#403）
	mukiX: number?,
	mukiZ: number?,
	-- 個体の並びの向き（水平。長さ 1。#425。組に並べ方の行がある隊だけ。狙う向きが大きく外れた時だけ替える。まだ無ければ nil）
	retsuX: number?,
	retsuZ: number?,
}

-- 周期を進める前に集める、隊 1 つの様子（#504。帯の枠を、狙い始める隊とすぐ後に狙える隊で分けるため）。mato は狙える
-- 相手（待っている隊だけ）、miseru は帯を出す隊か、uchite は構えた撃ち手の点、kibo は欲しい帯の数（見せる隊の、構えた人数
-- まで）、hajimaru は狙い始められる時刻（os.clock。狙えない隊は math.huge）
type Junbi = {
	butai: Butai.Butai,
	setsu: Setsu,
	tai: Tai,
	yurusu: boolean,
	mato: { Tobidogu.Ten },
	miseru: boolean,
	uchite: { Tobidogu.Ten },
	-- uchite と同じ並びの体（#532）
	karada: { Model },
	kibo: number,
	hajimaru: number,
}

-- 1 回の斉射の結果（確認用）
type Kekka = {
	butai: string,
	-- 出撃からの秒
	t: number,
	-- 帯の数と、そのうちクライアントへ出した数
	hon: number,
	obi: number,
	-- プレイヤーの名前 → 結果（Hit・Guard・GuardWare・Invulnerable・Saegiri（遮られた）・Nashi（受けなかった））
	player: { [string]: string },
	-- 帯の中にいたが遮られた相手の数（プレイヤーを含む）
	saegi: number,
	-- 当てた下忍の個体・将の数と、減らした部隊の兵数
	kotai: number,
	sho: number,
	heisu: number,
	-- 帯の中のプレイヤーが前で受けたので当たらなかった将と壊せる物の数（#505・#564）
	kabau: number,
	-- 当てた壊せる物（兵器・灯。#564）の ID と減らした量
	mono: { [string]: number },
}

-- 狙撃（#405）の行の、この出撃の進み
type Sogeki = {
	teigi: Dankai.Sogeki,
	shurui: Tobidogu.SogekiShurui,
	-- 行の段の番が来た時刻（os.clock。番が来るまで nil）
	banAt: number?,
	-- 狙い始めた（か、撃てずに飛ばした）発の数
	sunda: number,
	-- 狙っている発（狙っていなければ nil）。utsuAt は撃つ時刻（os.clock）
	nerai: { sen: Tobidogu.Sen, obi: Tobidogu.Obi, utsuAt: number }?,
	-- 窓口の SogekiNerau で、段の番でなくても狙わせている発か
	kyosei: boolean,
	-- 発ごとの結果（確認用）
	kiroku: { { [string]: any } },
	-- 狙撃の型（#409）が狙う相手（プレイヤーか体）。段の表の行は nil（teigi.mato の将を狙う）
	matoRef: Instance?,
	-- 狙撃の型で、帯を相手へ合わせ直すのをやめる時刻（os.clock）
	kotei: number?,
	-- 狙撃の型で、撃つ将の体の根元（#476。銃口の位置を今の体の向きから出す）
	iteRoot: BasePart?,
	-- 狙撃の型の光る字（#412。種類の行の欄 Moji。Combat/SogekiMoji）。撃つ時に飛ばし、撃たずに終わったら消す
	moji: Model?,
}

local TobidoguService = {}

-- 遮る物の板（建物の無い区画のステージで見せる）を置くフォルダの名前（workspace の下）と、板の高さ（スタッド）・色
local ITA_FOLDER = "TobidoguSaegiri"
local ITA_TAKASA = 5
local ITA_IRO = Color3.fromRGB(150, 140, 80)
-- 確認用の記録に残す斉射の数
local KIROKU_MAX = 30
-- 狙撃（#405）の帯を、狙う将の動きに合わせて引き直す、帯の両端のずれの合計（スタッド）
local SOGEKI_OU = 0.5

-- クライアントへ知らせる Folder（start で作る）
local folder: Folder? = nil
-- 部隊 ID → 周期
local taiOf: { [string]: Tai } = {}
-- 部隊 ID → 配置から引いた設定（無ければ false）。出撃のたびに捨てる
local setsuCache: { [string]: Setsu | false } = {}
-- 部隊 ID → 窓口の SetTobidogu で決めた設定（false は「撃たない」）
local kariSetsu: { [string]: Setsu | false } = {}
-- 将のキャラクター ID → 率いる隊の軍団の ID（軍団の帳簿に無い部隊は部隊 ID）と、乱れる秒
local kashiraOf: { [string]: { key: string, byo: number } } = {}
-- 将のキャラクター ID → 率いる隊のほかに、倒されると乱れる隊（#505。配置の欄 kashira）の部隊 ID と乱れる秒
local kashiraHokaOf: { [string]: { { butai: string, byo: number } } } = {}
-- 軍団の ID（軍団の帳簿に無い部隊は部隊 ID）→ 乱れが明ける時刻（os.clock）
local midareMade: { [string]: number } = {}
-- 策の側が書く状態
local bairitsu: Tobidogu.Bairitsu = Tobidogu.newBairitsu()
-- 出撃したステージの遮る物の箱
local hako: { Tobidogu.Hako } = {}
-- 出撃したステージの配置に、飛び道具の欄のある部隊があるか
local haichiNiAru = false
-- 出撃したステージの狙撃の行（#405。段の表の欄 sogeki。無いステージは空）
local sogekiList: { Sogeki } = {}
-- 狙撃の型（#409）で狙っている発（撃つ将のキャラクター ID → 発）と、発ごとの結果（確認用。全部の将でまとめる）
local kataSogekiOf: { [string]: Sogeki } = {}
local kataSogekiKiroku: { { [string]: any } } = {}
-- 狙撃の行の知らせ（#478。Tobidogu.SOGEKI_SHIRASE_ATTRIBUTE）を書いた回数。値が前と同じだと画面が気づかないので、出撃を
-- またいでも戻さない
local sogekiShiraseKaisu = 0
-- 段の表の狙撃と重なるので、狙撃の型を選ばせなかった回数（#409。確認用）
local kataSogekiFusagi = 0
-- 祝詞の型（#410）で最後に光らせた時（出撃からの秒 t と、光らせた隊の数 kazu と、粒を付けた体の数 karada。確認用）
local hagemashi: { t: number, kazu: number, karada: number }? = nil
-- 窓口の SetTobidoguAme の値（天気を変えずに、飛び道具だけ雨として試す）
local ameShiken = false
-- 前の周期に雨だったか（戦闘の外・出撃の直後は nil。雨が降り出した瞬間を見つける）
local maeAme: boolean? = nil
-- 雨が降り出した時の一言を出した回数（確認用）
local ameSerifuKazu = 0
-- 撃ち手の体を先に出させている部隊（#503。ButaiService.setWakuSaki をここで書いた部隊）
local yobuOf: { [string]: boolean } = {}
-- Attribute を書き換えた回数
local ban = 0
-- 隊の合図（#403。Attribute の HeiKumi）を書き換えた回数と、今書いてある中身（番号を除いた文字列）
local kumiBan = 0
local kumiNakami = ""
-- 出撃した時刻（os.clock）と、斉射の記録
local hajime = 0
local kiroku: { Kekka } = {}
-- 部隊ごとに、遠くの倍率を掛けた鉄砲の兵の損害の持ち越した端数（#569）
local heisuHasuOf: { [string]: number } = {}

-- 天気が雨か（#404）。天気の状態（TenkiService。雨へ切り替わって降り出した後）を読む。読む口はここだけで、雨で撃てるかの
-- 決まりは Tobidogu.uteru。窓口の SetTobidoguAme が true の間も雨として扱う
local function ameKa(): boolean
	return ameShiken or TenkiService.ameKa()
end

-- 部隊の軍団の ID（乱れと将の対応の鍵）。軍団の帳簿に無い部隊は部隊 ID
local function keyOf(butaiId: string): string
	return GundanService.gundanIdOf(butaiId) or butaiId
end

local function setsuOfRan(ran: Haichi.Tobidogu?): Setsu | false
	local shurui = if ran then Tobidogu.shuruiOf(ran.shurui) else nil
	if not ran or not shurui then
		return false
	end
	return {
		shuruiId = ran.shurui,
		shurui = shurui,
		yane = ran.yane == true,
		shikaku = ran.shikaku,
		uchiguchi = ran.uchiguchi,
		saki = ran.saki,
	}
end

-- 体の行き先を道の障壁の通れる範囲へ寄せる（EnemyService の michiPoint と同じ寄せ方）
local function yoseruMichi(x: number, z: number): (number, number)
	return MichiShohekiService.clamp(x, z)
end

-- 設定の席を配る四角（#425）の世界の位置（拠点の中心 + 四角のずれ）。四角が無ければ nil。拠点の目印を読めない四角は入れず、
-- 覚えない（次に読み直す）
local function shikakuSekaiOf(setsu: Setsu): { HeiKumiNarabi.Shikaku }?
	local shikaku = setsu.shikaku
	if not shikaku or #shikaku == 0 then
		return nil
	end
	local oboe = setsu.shikakuSekai
	if oboe then
		return oboe
	end
	local list: { HeiKumiNarabi.Shikaku } = {}
	for _, item in shikaku do
		local center = ButaiService.kyotenPosition(item.kyoten)
		if center then
			table.insert(list, { x = center.x + item.x, z = center.z + item.z, sizeX = item.sizeX, sizeZ = item.sizeZ })
		end
	end
	if #list == #shikaku then
		setsu.shikakuSekai = list
	end
	return list
end

-- 設定の建物の撃ち口（#503）の世界の位置（拠点の中心 + 点のずれ）。口が無ければ空。拠点の目印を読めない間は覚えない
local function uchiguchiSekaiOf(setsu: Setsu): { Tobidogu.Ten }
	local uchiguchi = setsu.uchiguchi
	if not uchiguchi or #uchiguchi == 0 then
		return {}
	end
	local oboe = setsu.uchiguchiSekai
	if oboe then
		return oboe
	end
	local list: { Tobidogu.Ten } = {}
	for _, item in uchiguchi do
		local center = ButaiService.kyotenPosition(item.kyoten)
		if center then
			table.insert(list, { x = center.x + item.x, z = center.z + item.z })
		end
	end
	if #list == #uchiguchi then
		setsu.uchiguchiSekai = list
	end
	return list
end

-- 隊 butaiId の撃ち手の点（#503）: 構えた下忍の体（EnemyService.kamaeOf）の位置。建物の撃ち口の点から UchiguchiHankei の内に
-- 立つ体は、いちばん近い（まだ使っていない）口の点に替える。構えた体がいなければ空。2 つ目の返り値は同じ並びの体（#532）
local function uchiteOf(butaiId: string, setsu: Setsu): ({ Tobidogu.Ten }, { Model })
	local kuchi = uchiguchiSekaiOf(setsu)
	local hankei = Config.Tobidogu.UchiguchiHankei
	local tsukatta: { [number]: boolean } = {}
	local result: { Tobidogu.Ten } = {}
	local ichi, karada = EnemyService.kamaeOf(butaiId)
	for _, position in ichi do
		local erabi: number? = nil
		local erabiKyori = hankei * hankei
		for bango, ten in kuchi do
			local kyori = (ten.x - position.X) ^ 2 + (ten.z - position.Z) ^ 2
			if not tsukatta[bango] and kyori <= erabiKyori then
				erabi, erabiKyori = bango, kyori
			end
		end
		if erabi then
			tsukatta[erabi] = true
			table.insert(result, { x = kuchi[erabi].x, z = kuchi[erabi].z })
		else
			table.insert(result, { x = position.X, z = position.Z })
		end
	end
	return result, karada
end

-- 部隊の飛び道具の設定。欄の無い部隊は nil（何もしない）
local function setsuOf(butaiId: string): Setsu?
	local kari = kariSetsu[butaiId]
	if kari ~= nil then
		return if kari then kari else nil
	end
	local cached = setsuCache[butaiId]
	if cached == nil then
		-- 配置を読み終える前は決めない（覚えない）
		local haichi = KyotenService.getHaichi()
		if not haichi then
			return nil
		end
		cached = setsuOfRan(Haichi.tobidoguOf(haichi.butai, butaiId, GundanService.gundanIdOf(butaiId)))
		setsuCache[butaiId] = cached
	end
	return if cached then cached else nil
end

-- 今クライアントへ出している帯の数
local function dashiteiruKazu(): number
	local kazu = 0
	for _, tai in taiOf do
		kazu += #tai.obi
	end
	-- 狙撃の帯も枠に数える（#405。型の狙撃 #409 も）
	for _, sogeki in sogekiList do
		if sogeki.nerai then
			kazu += 1
		end
	end
	for _, sogeki in kataSogekiOf do
		if sogeki.nerai then
			kazu += 1
		end
	end
	return kazu
end

-- 出している帯を Attribute に書く
local function publish()
	local target = folder
	if not target then
		return
	end
	local obi: { Tobidogu.Obi } = {}
	-- 狙撃の帯（#405）を先に並べる（帯は ObiMax 本までなので、部隊の帯より先に書く）
	for _, sogeki in sogekiList do
		if sogeki.nerai then
			table.insert(obi, sogeki.nerai.obi)
		end
	end
	for _, sogeki in kataSogekiOf do
		if sogeki.nerai then
			table.insert(obi, sogeki.nerai.obi)
		end
	end
	for _, tai in taiOf do
		for _, item in tai.obi do
			table.insert(obi, item)
		end
	end
	ban += 1
	target:SetAttribute(Tobidogu.SHASEN_ATTRIBUTE, Tobidogu.obiTextOf(ban, obi))
end

-- 隊の合図（#403）を Attribute に書く。種類の行にモーションの組があり、持ち場で構えていて、個体を出している隊の分だけ。
-- 中身が前と同じなら書かない。kesu が true なら空にする（戦闘の外・出撃の前）
local function publishKumi(kesu: boolean)
	local target = folder
	if not target then
		return
	end
	local aizu: { [string]: HeiKumi.Aizu } = {}
	if not kesu then
		for _, butai in ButaiService.list() do
			local kumi = TobidoguService.kumiOf(butai.id)
			if kumi and TobidoguService.mochibaOf(butai.id) and GeninKotaiService.countOf(butai.id) > 0 then
				local tai = taiOf[butai.id]
				local jotai = TobidoguService.jotaiOf(butai.id) or "Machi"
				local ugoku = tai ~= nil and (jotai == "Nerai" or jotai == "Komenaoshi")
				aizu[butai.id] = {
					kumi = kumi,
					jotai = jotai,
					hajime = if tai and ugoku then tai.hajimeS else 0,
					made = if tai and ugoku then tai.madeS else 0,
				}
			end
		end
	end
	local nakami = string.sub(HeiKumi.aizuTextOf(0, aizu), 2)
	if nakami == kumiNakami and target:GetAttribute(HeiKumi.ATTRIBUTE) ~= nil then
		return
	end
	kumiNakami = nakami
	kumiBan += 1
	target:SetAttribute(HeiKumi.ATTRIBUTE, HeiKumi.aizuTextOf(kumiBan, aizu))
end

local function publishMinimap()
	local target = folder
	if target then
		target:SetAttribute(Tobidogu.MINIMAP_ATTRIBUTE, bairitsu.minimap)
	end
end

-- 出撃して残っているメンバーの水平の位置（遠くの倍率 Enkei.baiAt に渡す。#569。JoninService・ButaiService と同じ）
local function enkeiPoints(): { Enkei.Point }
	local points = {}
	for _, member in StageService.getMembers() do
		local root = member.Character and member.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			table.insert(points, { x = root.Position.X, z = root.Position.Z })
		end
	end
	return points
end

-- 倒れていない出撃メンバーと、その体の根元
local function ikiteiruMembers(): { { player: Player, root: BasePart } }
	local result = {}
	for _, member in StageService.getMembers() do
		local character = member.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then
			table.insert(result, { player = member, root = root })
		end
	end
	return result
end

-- 軍 gun の隊が、2 点の間を見通せるかを確かめる関数（道の障壁の壁と、その軍を止める落石の岩。将の型と同じ見通し）
local function mitooshiOf(gun: Gun.Gun): Tobidogu.Mitooshi
	return Rakuseki.mitooshiOf(ButaiService.iwaOf(gun), MichiShohekiService.mitooshi) or MichiShohekiService.mitooshi
end

-- (x, z) の地面の高さ。地面が無ければ kawari
local function jimenOf(x: number, z: number, kawari: number): number
	if not Ground.hasGroundAt(x, z) then
		return kawari
	end
	return Ground.heightAt(x, z) or kawari
end

-- 隊 butai が狙う相手の候補（相手の軍のプレイヤー・将・部隊。壁と岩の向こうは入れない）。先に狙う将 saki（#505）と、この隊が
-- 壊しに来た壊せる物（#564。配置の欄 heiki の兵器・灯。KowasemonoService.teppoMatoOf）は、プレイヤーより先（jun 0）
local function kohoOf(butai: Butai.Butai, mitooshi: Tobidogu.Mitooshi, saki: string?): { Tobidogu.Koho }
	local aite = Gun.opponentOf(butai.gun)
	local ox, oz = butai.position.x, butai.position.z
	local koho: { Tobidogu.Koho } = {}
	local function tasu(x: number, z: number, jun: number)
		if mitooshi(ox, oz, x, z) then
			table.insert(koho, { x = x, z = z, jun = jun })
		end
	end
	if aite == "Mikatagun" then
		for _, member in ikiteiruMembers() do
			tasu(member.root.Position.X, member.root.Position.Z, 1)
		end
	end
	for _, jonin in JoninService.list() do
		if
			jonin.gun == aite
			and not Jonin.isDefeated(jonin)
			and not JoninService.isKieta(jonin.id)
			-- 船に乗る・戦場を離れる将（#668）は狙わない
			and not JoninService.isRidatsu(jonin.id)
		then
			tasu(jonin.position.x, jonin.position.z, if jonin.id == saki then 0 else 2)
		end
	end
	for _, other in ButaiService.list() do
		if other.gun == aite and not other.fukuhei and other.heisu > 0 then
			tasu(other.position.x, other.position.z, 3)
		end
	end
	for _, mono in KowasemonoService.teppoMatoOf(butai) do
		tasu(mono.x, mono.z, 0)
	end
	return koho
end

-- 隊の位置 (ox, oz) から ObiKyori の内に出撃メンバーがいるか（帯を出して見せる隊か）
local function miseruKa(ox: number, oz: number): boolean
	local kyori = Config.Tobidogu.ObiKyori
	for _, member in StageService.getMembers() do
		local character = member.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			local dx, dz = root.Position.X - ox, root.Position.Z - oz
			if dx * dx + dz * dz <= kyori * kyori then
				return true
			end
		end
	end
	return false
end

-- 隊 butai が帯を出して見せる隊か（#503 の撃ち手の決まりを使う隊か）。ObiKyori の内に出撃メンバーがいて、かつ、この隊の下忍の
-- 個体が出ているか、出せる距離（GeninKotaiService.daseruKyoriKa。AppearRadius の内）の時だけ（#567）。
-- ObiKyori の内でも個体の出ない距離の隊は、構えた撃ち手が出ないので、帯を出さない遠くの隊と同じくデータの上だけで撃つ
-- （帯・煙・音は出ない。前は撃ち手を待ったまま撃たなかった）
local function miseruButaiKa(butai: Butai.Butai): boolean
	local ox, oz = butai.position.x, butai.position.z
	return miseruKa(ox, oz) and GeninKotaiService.daseruKyoriKa(butai.id, ox, oz)
end

-- 隊の帯を消す。hanasu なら撃ち手の体も放す（狙うのをやめた時。撃った時は放さず、撃つ姿の終わりまで止めておく。#532）
local function taiNoObiWoKesu(tai: Tai, hanasu: boolean): boolean
	local deteita = #tai.obi > 0
	if hanasu then
		for _, karada in tai.karada do
			EnemyService.hanasuUchite(karada)
		end
		tai.isseiMade = nil
	end
	tai.sen = {}
	tai.moto = {}
	tai.obi = {}
	tai.karada = {}
	tai.obiNo = {}
	return deteita
end

-- 狙っている隊 butaiId の帯のうち、撃ち手が倒れた・のけぞった・いなくなった帯を取り消す（#532。本人 2026-12-13「打ち終わる前に
-- いなくなったら普通の武将のチャージ攻撃みたいにキャンセルされないとおかしい」）。出していた帯が減ったら true
local function kuzuretaObiWoKesu(butaiId: string, tai: Tai): boolean
	local kawatta = false
	for index = #tai.sen, 1, -1 do
		local sen = tai.sen[index]
		local karada = tai.karada[sen]
		if karada and not EnemyService.uchiteKa(karada, butaiId) then
			table.remove(tai.sen, index)
			table.remove(tai.moto, index)
			local obi = tai.obiNo[sen]
			local basho = if obi then table.find(tai.obi, obi) else nil
			if basho then
				table.remove(tai.obi, basho)
				kawatta = true
			end
			tai.karada[sen] = nil
			tai.obiNo[sen] = nil
			tai.torikeshi += 1
		end
	end
	return kawatta
end

-- 狙い始める。帯を並べ、遮る物と壁の手前で切り、見せる隊ならクライアントへ出す。見せる隊の帯は、撃ち手の点 uchite
-- （#503。構えた体か建物の撃ち口）から 1 本ずつ引き、その体 karada を撃ち終わるまで止める（#532）
local function nerau(
	butai: Butai.Butai,
	setsu: Setsu,
	tai: Tai,
	mato: { Tobidogu.Ten },
	hon: number,
	miseru: boolean,
	uchite: { Tobidogu.Ten },
	karada: { Model }
)
	local shurui = setsu.shurui
	local ox, oz = butai.position.x, butai.position.z
	local mitooshi = mitooshiOf(butai.gun)
	taiNoObiWoKesu(tai, true)
	tai.miseta = miseru
	local narabe = Tobidogu.obiNarabe(ox, oz, mato, shurui, hon)
	local saisho = narabe[1]
	if saisho then
		-- 1 本目の帯（1 人目の相手）の隊の位置からの向きを、持ち場の体が向く向きにする（#403。撃ち手の体から引き直す前の
		-- 向き。体の位置から測ると、並びの向き → 席 → 体の位置 → 向き、と回って揺れる）
		local mukiX, mukiZ = (saisho.x2 - ox) / shurui.Nagasa, (saisho.z2 - oz) / shurui.Nagasa
		tai.mukiX, tai.mukiZ = mukiX, mukiZ
		-- 組に並べ方の行がある隊は、並びの向きを見直す（#425）
		local narabi = HeiKumiNarabi.paramsOf(TobidoguService.kumiOf(butai.id))
		if narabi then
			tai.retsuX, tai.retsuZ = HeiKumiNarabi.mukiOf(tai.retsuX, tai.retsuZ, mukiX, mukiZ, narabi)
		end
	end
	local bango: { number } = {}
	-- 撃ち終わる時刻（撃つ時刻 + 撃つ姿の長さ。#532）
	local isseiMade = 0
	if miseru then
		narabe, bango = Tobidogu.obiNoMoto(narabe, mato, uchite, shurui.Nagasa)
		isseiMade = tai.tai.made + HeiKumi.nagasaOf(shurui.Kumi or "", HeiKumi.UTSU)
		tai.isseiMade = isseiMade
	end
	tai.ox, tai.oz = ox, oz
	if narabe[1] then
		tai.ox, tai.oz = narabe[1].x1, narabe[1].z1
	end
	for index, sen in narabe do
		table.insert(tai.moto, table.clone(sen))
		local sx, sz = sen.x1, sen.z1
		local dx, dz = (sen.x2 - sx) / shurui.Nagasa, (sen.z2 - sz) / shurui.Nagasa
		local made = Tobidogu.hakoMade(hako, sx, sz, dx, dz, shurui.Nagasa)
		made = Tobidogu.mitooshiMade(mitooshi, sx, sz, dx, dz, made)
		sen.x2, sen.z2 = sx + dx * made, sz + dz * made
		table.insert(tai.sen, sen)
		local ite = karada[bango[index]]
		if ite then
			tai.karada[sen] = ite
			EnemyService.setUchite(ite, butai.id, dx, dz, isseiMade)
		end
	end
	if not miseru then
		return
	end
	local utsuAt = workspace:GetServerTimeNow() + (tai.tai.made - os.clock())
	for _, sen in tai.sen do
		-- 切って長さの無くなった帯は出さない
		if math.abs(sen.x2 - sen.x1) + math.abs(sen.z2 - sen.z1) > 0.5 then
			local oy = jimenOf(sen.x1, sen.z1, 0)
			local obi: Tobidogu.Obi = {
				x1 = sen.x1,
				y1 = oy,
				z1 = sen.z1,
				x2 = sen.x2,
				y2 = jimenOf(sen.x2, sen.z2, oy),
				z2 = sen.z2,
				haba = sen.haba,
				utsuAt = utsuAt,
				juko = shurui.Juko,
			}
			tai.obiNo[sen] = obi
			table.insert(tai.obi, obi)
		end
	end
end

-- 撃つ。狙い始めに決めた帯の中に今いる相手へ当てる
local function utsu(butai: Butai.Butai, setsu: Setsu, tai: Tai)
	local shurui = setsu.shurui
	local params = Config.Tobidogu
	-- 煙と音は 1 隊に 1 つ、1 本目の帯の元に出す。遮りと当たりの向きは、帯ごとの元（撃ち手）から測る（#503）
	-- 1 本目の撃ち手が崩れて取り消されていれば、残った帯のうち最初の帯の元（#532）
	local nokoriSen = if tai.miseta then tai.sen[1] else nil
	local ox, oz = if nokoriSen then nokoriSen.x1 else tai.ox, if nokoriSen then nokoriSen.z1 else tai.oz
	local moto = Vector3.new(ox, jimenOf(ox, oz, 0) + 3, oz)
	local aite = Gun.opponentOf(butai.gun)
	local mitooshi = mitooshiOf(butai.gun)
	local kekka: Kekka = {
		butai = butai.id,
		t = math.round((os.clock() - hajime) * 10) / 10,
		hon = #tai.sen,
		obi = #tai.obi,
		player = {},
		saegi = 0,
		kotai = 0,
		sho = 0,
		heisu = 0,
		kabau = 0,
		mono = {},
	}
	-- 帯の元 (sx, sz) と相手 (x, z) の間が遮られているか（遮る物の箱・花吹雪などの領域・壁と岩）
	local function saegiruKa(sx: number, sz: number, x: number, z: number): boolean
		return Tobidogu.hakoSaegiru(hako, sx, sz, x, z) or Saegiri.saegiru(sx, sz, x, z) or not mitooshi(sx, sz, x, z)
	end
	-- 上と同じで、遮られた数を記録に数える
	local function saegirareru(sx: number, sz: number, x: number, z: number): boolean
		local saegi = saegiruKa(sx, sz, x, z)
		if saegi then
			kekka.saegi += 1
		end
		return saegi
	end
	local members = if aite == "Mikatagun" then ikiteiruMembers() else {}
	-- 射線に割って入ったプレイヤー（#505）を探す位置
	local hito: { Tobidogu.Ten } = {}
	for _, member in members do
		table.insert(hito, { x = member.root.Position.X, z = member.root.Position.Z })
	end
	local kotai = EnemyService.getTargets(aite)
	local sho = JoninService.list()
	local butaiList = ButaiService.list()
	-- この隊が壊しに来た壊せる物（#564。1 斉射に 1 回まで）
	local monoList = KowasemonoService.teppoMatoOf(butai)
	local amount = Stats.damage(1, shurui.Iryoku, 0)
	-- 1 回の斉射で同じ相手に 2 度は当てない（重なった帯）
	local sumi: { [any]: boolean } = {}
	-- 出ていない兵へまだ与えられる損害。見せない隊のデータの斉射は合計 DataSongai まで（#504。帯の本数で強さが変わらない）
	local songaiNokori = if tai.miseta then math.huge else shurui.DataSongai
	-- 遠くの将と部隊への損害の倍率（#569。受ける側の位置。個体の出る距離は 1）
	local points = enkeiPoints()
	for index, sen in tai.sen do
		-- プレイヤーは、切る前の帯の中にいて当たらなかった時も、遮られたと記録する（帯は遮る物の手前で切ってある）
		local motoSen = tai.moto[index] or sen
		local sx, sz = sen.x1, sen.z1
		local senMoto = Vector3.new(sx, jimenOf(sx, sz, 0) + 3, sz)
		-- 帯の中の、帯の元にいちばん近いプレイヤー（遮られていない人）より奥の将には当てない（#505。射線に割って入って将を
		-- 守る。プレイヤーは当たりの決まりどおり受ける）。前で受けた人の、帯の元からの距離
		local kabauMae = math.huge
		local senDx, senDz = sen.x2 - sx, sen.z2 - sz
		local senNagasa = math.sqrt(senDx * senDx + senDz * senDz)
		local kabau = Tobidogu.kabauOf(sen, hito, params.PlayerHankei)
		if kabau and senNagasa > 1e-6 and not saegiruKa(sx, sz, hito[kabau].x, hito[kabau].z) then
			kabauMae = ((hito[kabau].x - sx) * senDx + (hito[kabau].z - sz) * senDz) / senNagasa
		end
		for _, member in members do
			local position = member.root.Position
			local name = member.player.Name
			if not sumi[member.player] and Tobidogu.obiNoNaka(motoSen, position.X, position.Z, params.PlayerHankei) then
				if not Tobidogu.obiNoNaka(sen, position.X, position.Z, params.PlayerHankei) then
					kekka.saegi += 1
					kekka.player[name] = "Saegiri"
				elseif saegirareru(sx, sz, position.X, position.Z) then
					kekka.player[name] = "Saegiri"
				else
					sumi[member.player] = true
					local outcome = DamageService.damage(member.player, {
						origin = senMoto,
						power = shurui.Iryoku,
						reaction = shurui.Reaction,
						guardWaru = shurui.GuardWaru,
						tooku = true,
						moto = `Tobidogu:{butai.id}`,
					})
					kekka.player[name] = if outcome then outcome.result else "Nashi"
				end
			end
		end
		for _, target in kotai do
			local position: Vector3 = target.position
			if not sumi[target.ref] and Tobidogu.obiNoNaka(sen, position.X, position.Z, target.radius) then
				sumi[target.ref] = true
				if
					not saegirareru(sx, sz, position.X, position.Z)
					and EnemyService.damage(target.ref, amount, nil, {
						reaction = shurui.Reaction,
						origin = senMoto,
						force = 0,
					})
				then
					kekka.kotai += 1
				end
			end
		end
		for _, jonin in sho do
			if
				jonin.gun == aite
				and not sumi[jonin.id]
				and not Jonin.isDefeated(jonin)
				and not JoninService.isKieta(jonin.id)
				and not JoninService.isRidatsu(jonin.id)
				and Tobidogu.obiNoNaka(sen, jonin.position.x, jonin.position.z, params.ShoHankei)
			then
				sumi[jonin.id] = true
				local joninMae = if senNagasa > 1e-6
					then ((jonin.position.x - sx) * senDx + (jonin.position.z - sz) * senDz) / senNagasa
					else 0
				if joninMae > kabauMae then
					kekka.kabau += 1
				elseif not saegirareru(sx, sz, jonin.position.x, jonin.position.z) then
					local ataeta = JoninService.damage(jonin.id, shurui.Iryoku, nil, {
						reaction = shurui.Reaction,
						origin = senMoto,
						force = 0,
						songaiBai = Enkei.baiAt(jonin.position, points),
					}, `Tobidogu:{butai.id}`)
					if ataeta > 0 then
						kekka.sho += 1
					end
				end
			end
		end
		-- 壊せる物（#564）。将と同じく、射線に割って入ったプレイヤーより奥には当てない
		for _, mono in monoList do
			if not sumi[mono.id] and Tobidogu.obiNoNaka(sen, mono.x, mono.z, mono.hankei) then
				sumi[mono.id] = true
				local monoMae = if senNagasa > 1e-6
					then ((mono.x - sx) * senDx + (mono.z - sz) * senDz) / senNagasa
					else 0
				if monoMae > kabauMae then
					kekka.kabau += 1
				elseif not saegirareru(sx, sz, mono.x, mono.z) then
					local ryo = KowasemonoService.teppo(mono.id, butai)
					if ryo > 0 then
						kekka.mono[mono.id] = math.round(ryo * 10) / 10
					end
				end
			end
		end
		-- 部隊の個体として出ていない兵（帯 1 本ごとに。出ている個体は上で 1 体ずつ当てる）
		for _, other in butaiList do
			if
				other.gun == aite
				and not other.fukuhei
				and other.heisu > 0
				and Tobidogu.obiNoNaka(sen, other.position.x, other.position.z, params.ButaiHankei)
				and not saegirareru(sx, sz, other.position.x, other.position.z)
			then
				-- 斉射の上限は掛ける前の量で数え、減らす兵は遠くの倍率を掛けて端数を部隊ごとに持ち越す（#569）
				local songai =
					Tobidogu.heisuSongai(shurui, other.heisu - GeninKotaiService.countOf(other.id), songaiNokori)
				if songai > 0 then
					songaiNokori -= songai
					local loss
					loss, heisuHasuOf[other.id] =
						Enkei.heisuOf(songai, Enkei.baiAt(other.position, points), heisuHasuOf[other.id])
					if loss > 0 and ButaiService.changeHeisu(other.id, -loss) then
						kekka.heisu += loss
					end
				end
			end
		end
	end
	-- 撃つ音と煙（弾の物体は出さない）。誰も見ていない隊は出さない
	if #tai.obi > 0 then
		if Sounds.aruKa(shurui.Oto) then
			SoundPlayer.playAt(shurui.Oto, moto)
		end
		Vfx.smoke(moto)
	end
	tai.utta += 1
	table.insert(kiroku, kekka)
	while #kiroku > KIROKU_MAX do
		table.remove(kiroku, 1)
	end
end

-- 段の効果 TobidoguKarauchi（#405）: 効果に書いた部隊 shitei のうち、戦場にいて撃てる隊（Tobidogu.karauchiOf）が、斉射の
-- 時と同じ音と煙を 1 隊に 1 つ出す（射線の帯は出さず、誰にも当てず、周期も変えない）。出した隊の ID を返す
local function karauchi(shitei: { string }): { string }
	local koho: { Tobidogu.KarauchiKoho } = {}
	local butaiOf: { [string]: Butai.Butai } = {}
	for _, butai in ButaiService.list() do
		if butai.fukuhei then
			continue
		end
		local setsu = setsuOf(butai.id)
		butaiOf[butai.id] = butai
		table.insert(koho, {
			id = butai.id,
			heisu = butai.heisu,
			gundan = GundanService.gundanIdOf(butai.id),
			setsu = setsu ~= nil,
			yane = setsu ~= nil and setsu.yane,
		})
	end
	local dashita = Tobidogu.karauchiOf(shitei, koho, ameKa())
	for _, id in dashita do
		local butai = butaiOf[id]
		local setsu = setsuOf(id)
		if butai and setsu then
			local x, z = butai.position.x, butai.position.z
			local moto = Vector3.new(x, jimenOf(x, z, 0) + 3, z)
			if Sounds.aruKa(setsu.shurui.Oto) then
				SoundPlayer.playAt(setsu.shurui.Oto, moto)
			end
			Vfx.smoke(moto)
		end
	end
	return dashita
end

-- 狙撃（#405）の帯を、今の撃つ将と狙う将の位置から引く。どちらかが戦場にいないか倒れていれば nil
local function sogekiSenIma(sogeki: Sogeki): Tobidogu.Sen?
	local ite = JoninService.get(sogeki.teigi.ite)
	-- 狙撃の型（#409）は、型の相手（プレイヤーか体）の今の位置へ引く
	local matoRef = sogeki.matoRef
	if matoRef then
		if not ite or Jonin.isDefeated(ite) or JoninService.isKieta(ite.id) then
			return nil
		end
		local ichi: Vector3? = nil
		if matoRef:IsA("Player") then
			local character = (matoRef :: Player).Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			ichi = if root and root:IsA("BasePart") then root.Position else nil
		elseif matoRef:IsA("Model") and matoRef.Parent then
			ichi = (matoRef :: Model):GetPivot().Position
		end
		if not ichi then
			return nil
		end
		return Tobidogu.sogekiSenOf(sogeki.shurui, ite.position.x, ite.position.z, ichi.X, ichi.Z)
	end
	local mato = JoninService.get(sogeki.teigi.mato)
	if
		not ite
		or not mato
		or Jonin.isDefeated(ite)
		or Jonin.isDefeated(mato)
		or JoninService.isKieta(ite.id)
		or JoninService.isKieta(mato.id)
	then
		return nil
	end
	return Tobidogu.sogekiSenOf(sogeki.shurui, ite.position.x, ite.position.z, mato.position.x, mato.position.z)
end

-- 狙撃 sogeki の帯 sen を、クライアントへ知らせる帯にする（両端の地面の高さを足す）。utsuAt は撃つ時刻（サーバーの時刻）。
-- 銃の帯か（#476。種類の行の Juko）と、狙撃の型なら銃口の位置（種類の行の JukoIchi）も添える
local function sogekiObiOf(sogeki: Sogeki, sen: Tobidogu.Sen, utsuAt: number): Tobidogu.Obi
	local y2 = jimenOf(sen.x2, sen.z2, 0)
	local root = sogeki.iteRoot
	local moto: Tobidogu.Ichi? = nil
	if root then
		local ichi, look = root.Position, root.CFrame.LookVector
		moto = Tobidogu.jukoIchiOf(sogeki.shurui, { x = ichi.X, y = ichi.Y, z = ichi.Z }, look.X, look.Z)
	end
	return {
		x1 = sen.x1,
		y1 = jimenOf(sen.x1, sen.z1, y2),
		z1 = sen.z1,
		x2 = sen.x2,
		y2 = y2,
		z2 = sen.z2,
		haba = sen.haba,
		utsuAt = utsuAt,
		juko = sogeki.shurui.Juko,
		moto = moto,
	}
end

-- 狙撃（#405）の 1 発を狙い始める。撃つ将と狙う将が戦場にいて倒れていなければ、帯を決めて true。撃てなければ false。
-- 行に知らせの欄 shirase があれば、狙い始めの知らせ（#478）を 1 回書く（帯を合わせ直す sogekiOu では書かない）。狙う将の
-- 軍を添え、画面は自分の軍の将の時だけ出す
local function sogekiNerau(sogeki: Sogeki, now: number): boolean
	local sen = sogekiSenIma(sogeki)
	if not sen then
		return false
	end
	local nerai = sogeki.shurui.Nerai
	sogeki.nerai = {
		sen = sen,
		utsuAt = now + nerai,
		obi = sogekiObiOf(sogeki, sen, workspace:GetServerTimeNow() + nerai),
	}
	local shirase = sogeki.teigi.shirase
	local mato = JoninService.get(sogeki.teigi.mato)
	local target = folder
	if shirase and mato and target then
		sogekiShiraseKaisu += 1
		target:SetAttribute(
			Tobidogu.SOGEKI_SHIRASE_ATTRIBUTE,
			Tobidogu.sogekiShiraseTextOf(sogekiShiraseKaisu, mato.gun, shirase)
		)
	end
	return true
end

-- 狙っている間、帯を今の 2 人の位置へ合わせ直す（狙う将が迎え撃ちに動いても、撃つ瞬間まで追う。撃つ時刻は変えない）。
-- 帯が SOGEKI_OU 以上ずれた時だけ引き直して true（クライアントへ書き直す）。どちらかがいなくなった時は、前の帯のまま
local function sogekiOu(sogeki: Sogeki): boolean
	local nerai = sogeki.nerai
	-- 狙撃の型（#409）は、撃つ前の Kotei 秒は帯を止める（横へ出て避ける間）
	local kotei = sogeki.kotei
	if kotei and os.clock() >= kotei then
		return false
	end
	local sen = if nerai then sogekiSenIma(sogeki) else nil
	if not nerai or not sen then
		return false
	end
	local mae = nerai.sen
	local zure = math.abs(sen.x1 - mae.x1)
		+ math.abs(sen.z1 - mae.z1)
		+ math.abs(sen.x2 - mae.x2)
		+ math.abs(sen.z2 - mae.z2)
	if zure < SOGEKI_OU then
		return false
	end
	nerai.sen = sen
	nerai.obi = sogekiObiOf(sogeki, sen, nerai.obi.utsuAt)
	return true
end

-- 狙撃の結果を確認用の記録に残す
local function sogekiNokosu(sogeki: Sogeki, kekka: { [string]: any })
	kekka.n = sogeki.sunda
	kekka.t = math.round((os.clock() - hajime) * 10) / 10
	table.insert(sogeki.kiroku, kekka)
	while #sogeki.kiroku > KIROKU_MAX do
		table.remove(sogeki.kiroku, 1)
	end
end

-- 狙っていた狙撃の 1 発を撃つ。帯の中へ割って入っているプレイヤーのうち、帯の元にいちばん近い 1 人が受ける。誰もいなければ
-- 狙う将が受ける
-- 将 iteId が撃つ段の表の狙撃の行が、今から byo 秒の間に狙っている時が掛かるか（#409。同じ将の狙撃の帯は同時に 1 本まで。
-- Tobidogu.sogekiKakaruKa）。番の外の行は、狙っている発（窓口の SogekiNerau）だけを見る
local function danNoSogekiGaKakaru(iteId: string, byo: number): boolean
	local ima = if StageService.getPhase() == "Battle" then DankaiService.imaOf() else nil
	local now = os.clock()
	for _, sogeki in sogekiList do
		if sogeki.teigi.ite == iteId then
			local keika = if ima == sogeki.teigi.dan then now - (sogeki.banAt or now) else nil
			if Tobidogu.sogekiKakaruKa(sogeki.shurui, keika, sogeki.sunda, sogeki.nerai ~= nil, byo) then
				return true
			end
		end
	end
	return false
end

-- 段の表の行 sogeki が狙い始めた: 同じ将の狙撃の型の狙いを捨てる（#409。段の発を先にする。最後の祈りの 30 秒の内に 3 発を
-- 収める）。ふつうは型を選ぶ側（kataSogekiEraberuKa）が重ならないように選ぶので、窓口で出した時だけ起きる
local function kataWoYuzuraseru(sogeki: Sogeki)
	local kata = kataSogekiOf[sogeki.teigi.ite]
	if not kata then
		return
	end
	kataSogekiOf[sogeki.teigi.ite] = nil
	SogekiMoji.kesu(kata.moji)
	kata.moji = nil
	sogekiNokosu(kata, { kekka = "Yuzutta" })
end

local function sogekiUtsu(sogeki: Sogeki)
	local nerai = sogeki.nerai
	if not nerai then
		return
	end
	sogeki.nerai = nil
	sogeki.kyosei = false
	local shurui = sogeki.shurui
	local sen = nerai.sen
	-- 光る字（#412）は、撃つ時に帯の先へ飛ぶ（当たりは下の帯で決める）
	local moji = sogeki.moji
	if moji and shurui.Moji then
		sogeki.moji = nil
		SogekiMoji.tobasu(moji, Vector3.new(sen.x2, nerai.obi.y2, sen.z2), shurui.Moji)
	end
	-- 煙と音は銃口（#476。無ければ帯の始めの上）から
	local jukoIchi = nerai.obi.moto
	local moto = if jukoIchi
		then Vector3.new(jukoIchi.x, jukoIchi.y, jukoIchi.z)
		else Vector3.new(sen.x1, nerai.obi.y1 + 3, sen.z1)
	if Sounds.aruKa(shurui.Oto) then
		SoundPlayer.playAt(shurui.Oto, moto)
	end
	Vfx.smoke(moto)
	-- 遮る物の目印（竹束・土塁）か、時間で消える領域（結の花吹雪）が射線を遮っていれば、誰にも当たらない
	if
		Tobidogu.hakoSaegiru(hako, sen.x1, sen.z1, sen.x2, sen.z2) or Saegiri.saegiru(sen.x1, sen.z1, sen.x2, sen.z2)
	then
		sogekiNokosu(sogeki, { kekka = "Saegiri" })
		return
	end
	local members = ikiteiruMembers()
	local hito: { Tobidogu.Ten } = {}
	for _, member in members do
		table.insert(hito, { x = member.root.Position.X, z = member.root.Position.Z })
	end
	local index = Tobidogu.kabauOf(sen, hito, Config.Tobidogu.PlayerHankei)
	if index then
		local player = members[index].player
		-- 当たりの出どころは撃つ将の体の位置（#476。撃たれた向きの印が撃つ将を指す）
		local ite = JoninService.get(sogeki.teigi.ite)
		local outcome = DamageService.damage(player, {
			origin = if ite then Vector3.new(ite.position.x, moto.Y, ite.position.z) else moto,
			power = shurui.Iryoku,
			reaction = shurui.Reaction,
			guardWaru = shurui.GuardWaru,
			tooku = true,
			moto = `Sogeki:{sogeki.teigi.id}`,
		})
		sogekiNokosu(
			sogeki,
			{ kekka = "Kabau", player = player.Name, uke = if outcome then outcome.result else "Nashi" }
		)
		return
	end
	-- 狙撃の型（#409）は、帯の中に誰もいなければ外れ（相手が横へ出て避けた）
	if sogeki.matoRef then
		sogekiNokosu(sogeki, { kekka = "Hazure" })
		return
	end
	local mato = JoninService.get(sogeki.teigi.mato)
	if
		not mato
		or Jonin.isDefeated(mato)
		or not Tobidogu.sogekiAtaruKa(sen, mato.position.x, mato.position.z, Config.Tobidogu.ShoHankei)
	then
		-- 狙った将が倒れたか、狙い始めにいた所から離れていた
		sogekiNokosu(sogeki, { kekka = "Hazure" })
		return
	end
	local mae = mato.health
	-- 遠くの将への損害の倍率（#569）
	local damage = Tobidogu.sogekiDamageOf(shurui, mato.stats.MaxHealth) * Enkei.baiAt(mato.position, enkeiPoints())
	JoninService.setHealth(mato.id, mae - damage, nil, `Sogeki:{sogeki.teigi.id}`)
	sogekiNokosu(sogeki, {
		kekka = "Mato",
		mae = math.round(mae * 10) / 10,
		ato = math.round(mato.health * 10) / 10,
		max = math.round(mato.stats.MaxHealth * 10) / 10,
	})
end

-- 狙撃の行（#405）を 1 回進める。行の段の番の間だけ、種類の行の秒で狙い始めて撃つ。番でない間（戦闘の外も）は、狙って
-- いる発をやめる（窓口の SogekiNerau で狙わせた発は、戦闘の間なら番でなくても撃つ）
local function tickSogeki()
	if #sogekiList == 0 and next(kataSogekiOf) == nil then
		return
	end
	local battle = StageService.getPhase() == "Battle"
	local ima = if battle then DankaiService.imaOf() else nil
	local now = os.clock()
	local kawatta = false
	-- 狙撃の型（#409）: 段の番は見ず、戦闘の間、撃つ時刻まで相手を追って撃つ。撃つ将が倒れたか相手がいなくなったらやめる
	for iteId, sogeki in kataSogekiOf do
		local nerai = sogeki.nerai
		if not battle or not nerai or not sogekiSenIma(sogeki) then
			if battle and nerai then
				sogekiNokosu(sogeki, { kekka = "Nashi" })
			end
			SogekiMoji.kesu(sogeki.moji)
			kataSogekiOf[iteId] = nil
			kawatta = true
			continue
		end
		kawatta = sogekiOu(sogeki) or kawatta
		if now >= nerai.utsuAt then
			kataSogekiOf[iteId] = nil
			sogekiUtsu(sogeki)
			kawatta = true
		end
	end
	for _, sogeki in sogekiList do
		local banNoAida = ima == sogeki.teigi.dan
		local nerai = sogeki.nerai
		if nerai and (banNoAida or (battle and sogeki.kyosei)) then
			-- 撃つ瞬間まで、狙う将を追う（帯を今の位置へ合わせ直してから撃つ）
			kawatta = sogekiOu(sogeki) or kawatta
			if now >= nerai.utsuAt then
				sogekiUtsu(sogeki)
				kawatta = true
			end
		elseif nerai then
			sogeki.nerai = nil
			sogeki.kyosei = false
			kawatta = true
		elseif banNoAida then
			local banAt = sogeki.banAt or now
			sogeki.banAt = banAt
			if Tobidogu.sogekiHajimeruKa(sogeki.shurui, now - banAt, sogeki.sunda) then
				sogeki.sunda += 1
				if sogekiNerau(sogeki, now) then
					kataWoYuzuraseru(sogeki)
					kawatta = true
				else
					-- 撃つ将か狙う将が倒れていて撃てない発は飛ばす
					sogekiNokosu(sogeki, { kekka = "Nashi" })
				end
			end
		end
	end
	if kawatta then
		publish()
	end
end

-- 雨が降り出した: 雨で撃てなくなる隊の将が一言を言う（#404。鉄砲は「火縄が…！」。SerifuMachi 秒の後。その時に戦闘でない・
-- 雨でない・出撃が替わっていたら言わない）
local function ameSerifu()
	local koho: { Tobidogu.AmeKoho } = {}
	for _, butai in ButaiService.list() do
		local setsu = setsuOf(butai.id)
		if setsu and not butai.fukuhei then
			local jonin = if butai.jonin then JoninService.get(butai.jonin) else nil
			table.insert(koho, {
				jonin = butai.jonin,
				serifu = setsu.shurui.AmeSerifu,
				yane = setsu.yane,
				heisu = butai.heisu,
				hanaseru = jonin ~= nil and not Jonin.isDefeated(jonin),
				chikai = miseruKa(butai.position.x, butai.position.z),
			})
		end
	end
	local washa, serifu = Tobidogu.ameWashaOf(koho)
	if not washa or not serifu then
		return
	end
	local shutsugeki = hajime
	task.delay(Config.Tenki.SerifuMachi, function()
		if shutsugeki ~= hajime or StageService.getPhase() ~= "Battle" or not ameKa() then
			return
		end
		if SerifuService.play(washa, "Odoroki", serifu, StageService.getMembers()) then
			ameSerifuKazu += 1
		end
	end)
end

-- 全部の隊の周期を 1 回進める
local function tick()
	-- 飛び道具のある部隊が無いステージでは何もしない
	if not haichiNiAru and next(kariSetsu) == nil then
		return
	end
	if StageService.getPhase() ~= "Battle" then
		-- 戦闘でない間（イベントシーン・決着）は撃たず、出していた帯を消す
		maeAme = nil
		local kawatta = false
		for _, tai in taiOf do
			if tai.tai.jotai == "Nerai" then
				tai.tai.jotai = "Machi"
			end
			kawatta = taiNoObiWoKesu(tai, true) or kawatta
		end
		if kawatta then
			publish()
		end
		publishKumi(true)
		return
	end
	local now = os.clock()
	local ame = ameKa()
	if ame and maeAme == false then
		ameSerifu()
	end
	maeAme = ame
	local kawatta = false
	local iru: { [string]: boolean } = {}
	-- 1 周目: 隊ごとに、撃ってよいか・狙える相手・見せるか・構えた撃ち手を集める（2 周目で帯の枠を分けて配る。#504）
	local junbi: { Junbi } = {}
	for _, butai in ButaiService.list() do
		local setsu = setsuOf(butai.id)
		if setsu and not butai.fukuhei then
			iru[butai.id] = true
			local shurui = setsu.shurui
			local key = keyOf(butai.id)
			local kashira = if butai.jonin then kashiraOf[butai.jonin] else nil
			if butai.jonin and (not kashira or kashira.key ~= key or kashira.byo ~= shurui.Midare) then
				kashiraOf[butai.jonin] = { key = key, byo = shurui.Midare }
			end
			local tai = taiOf[butai.id]
			if not tai then
				tai = {
					tai = Tobidogu.newTai(),
					ox = 0,
					oz = 0,
					sen = {},
					moto = {},
					obi = {},
					karada = {},
					obiNo = {},
					utta = 0,
					torikeshi = 0,
					hajimeS = 0,
					madeS = 0,
				}
				taiOf[butai.id] = tai
			end
			local midare = (midareMade[key] or 0) > now
			local yurusu = not midare and butai.heisu > 0 and Tobidogu.uteru(ame, setsu.yane)
			local item: Junbi = {
				butai = butai,
				setsu = setsu,
				tai = tai,
				yurusu = yurusu,
				mato = {},
				miseru = false,
				uchite = {},
				karada = {},
				kibo = 0,
				hajimaru = math.huge,
			}
			-- 待っている（込め直しが明けた）隊だけ、狙える相手を見る。見せる隊は、構えた撃ち手の体の数までしか帯を出さない
			-- （#503）。込め直しの途中の見せる隊も、すぐ後に狙えるかもしれないので、構えた撃ち手と込め直しの明ける時刻を見る
			-- （ほかの隊が狙い始める時に、枠を分けておく。#504）
			local jotai = tai.tai.jotai
			local ox, oz = butai.position.x, butai.position.z
			if yurusu and (jotai == "Machi" or (jotai == "Komenaoshi" and now >= tai.tai.made)) then
				item.mato = Tobidogu.matoErabu(
					ox,
					oz,
					kohoOf(butai, mitooshiOf(butai.gun), setsu.saki),
					shurui.Shatei,
					shurui.Hon
				)
				if #item.mato > 0 then
					item.miseru = miseruButaiKa(butai)
					item.hajimaru = now
				end
			elseif yurusu and jotai == "Komenaoshi" and tai.miseta then
				item.miseru = miseruButaiKa(butai)
				item.hajimaru = tai.tai.made
			end
			if item.miseru then
				item.uchite, item.karada = uchiteOf(butai.id, setsu)
				item.kibo = math.min(shurui.Hon, #item.uchite)
			end
			table.insert(junbi, item)
		end
	end
	-- 帯の枠を分ける相手の順（隊 ID の順。余りを前の隊から配る順を決めるだけ）
	table.sort(junbi, function(a: Junbi, b: Junbi): boolean
		return a.butai.id < b.butai.id
	end)
	-- 2 周目: 周期を進める
	for _, item in junbi do
		local butai, setsu, tai = item.butai, item.setsu, item.tai
		local shurui = setsu.shurui
		local neraiByo = Tobidogu.neraiByoOf(shurui, bairitsu)
		local hon = 0
		if #item.mato > 0 then
			if item.miseru then
				-- 残りの枠を、この隊と、この隊の狙う秒の内に狙える見せる隊（まだ帯を出していない、構えた撃ち手のいる隊）で
				-- 分けて、この隊の分を取る（#504。1 隊に最低 1 本、構えた人数まで）
				local kibo = { item.kibo }
				for _, other in junbi do
					if
						other ~= item
						and other.miseru
						and other.kibo > 0
						and other.tai.tai.jotai ~= "Nerai"
						and other.hajimaru <= now + neraiByo
					then
						table.insert(kibo, other.kibo)
					end
				end
				hon = Tobidogu.haibunOf(Tobidogu.wakuOf(dashiteiruKazu()), kibo)[1]
				-- 構えた撃ち手が 1 人もいなければ狙わず、体を先に出させる（#503）
				if #item.uchite == 0 and not yobuOf[butai.id] and ButaiService.wakuSakiOf(butai.id) == nil then
					if ButaiService.setWakuSaki(butai.id, Config.Tobidogu.UteYobu) then
						yobuOf[butai.id] = true
					end
				end
			else
				hon = shurui.Hon
			end
		end
		-- 撃つ前に撃ち手が崩れた帯を取り消してから、周期を進める（#532）
		if tai.tai.jotai == "Nerai" then
			kawatta = kuzuretaObiWoKesu(butai.id, tai) or kawatta
		end
		local susumi =
			Tobidogu.susumu(tai.tai, now, item.yurusu, hon > 0, neraiByo, Tobidogu.komenaoshiByoOf(shurui, bairitsu))
		if susumi == "Nerau" then
			-- 隊の合図の時刻（#403）。狙う様子は今から撃つ時刻まで
			local serverNow = workspace:GetServerTimeNow()
			tai.hajimeS = serverNow
			tai.madeS = serverNow + (tai.tai.made - now)
			nerau(butai, setsu, tai, item.mato, hon, item.miseru, item.uchite, item.karada)
			kawatta = #tai.obi > 0 or kawatta
		elseif susumi == "Utsu" then
			-- 込め直しの始まりは、撃つ時刻（狙う様子の終わる時刻）で書く（端末の撃つ姿が、合図の前後で飛ばない）
			tai.hajimeS = tai.madeS
			tai.madeS = workspace:GetServerTimeNow() + (tai.tai.made - now)
			-- 帯を出した斉射は、撃ち手が全部崩れていれば撃たない（#503・#532。崩れた撃ち手の帯は上で取り消した）
			if not tai.miseta or #tai.sen > 0 then
				utsu(butai, setsu, tai)
			end
			kawatta = taiNoObiWoKesu(tai, false) or kawatta
		elseif susumi == "Yameru" then
			kawatta = taiNoObiWoKesu(tai, true) or kawatta
		end
	end
	-- いなくなった部隊（撃破・再編）の周期と帯を捨てる
	for id, tai in taiOf do
		if not iru[id] then
			kawatta = taiNoObiWoKesu(tai, true) or kawatta
			taiOf[id] = nil
		end
	end
	-- 撃ち手の体を先に出させていた部隊（#503）は、体が出たか、部隊がいなくなったか、近くに誰もいなくなったら優先を外す
	for id in yobuOf do
		local butai = ButaiService.get(id)
		if not butai or #EnemyService.kamaeOf(id) > 0 or not miseruButaiKa(butai) then
			yobuOf[id] = nil
			ButaiService.setWakuSaki(id, nil)
		end
	end
	if kawatta then
		publish()
	end
	publishKumi(false)
end

-- 出撃したステージの遮る物の目印を読み、建物の無い区画のステージ（Stages.luau の kyotenBan）では板で見せる
local function yomuHako(stageId: string)
	hako = {}
	local old = workspace:FindFirstChild(ITA_FOLDER)
	if old then
		old:Destroy()
	end
	local stage = Stages.get(stageId)
	if not stage then
		return
	end
	local kukaku = KukakuService.get(stage.kukaku)
	local mejirushi = kukaku and kukaku:FindFirstChild(Mejirushi.FOLDER)
	local saegiri = mejirushi and mejirushi:FindFirstChild(Mejirushi.SAEGIRI)
	if not saegiri then
		return
	end
	local ita: Folder? = nil
	if stage.kyotenBan then
		local created = Instance.new("Folder")
		created.Name = ITA_FOLDER
		created.Parent = workspace
		ita = created
	end
	for _, child in saegiri:GetChildren() do
		if child:IsA("BasePart") then
			local migi = child.CFrame.RightVector
			local nagasa = math.sqrt(migi.X * migi.X + migi.Z * migi.Z)
			if nagasa > 1e-3 then
				table.insert(hako, {
					x = child.Position.X,
					z = child.Position.Z,
					ux = migi.X / nagasa,
					uz = migi.Z / nagasa,
					hx = child.Size.X / 2,
					hz = child.Size.Z / 2,
				})
				if ita then
					local y = jimenOf(child.Position.X, child.Position.Z, child.Position.Y)
					local part = Instance.new("Part")
					part.Name = child.Name
					part.Anchored = true
					part.CanCollide = false
					part.CanTouch = false
					part.CanQuery = false
					part.Size = Vector3.new(child.Size.X, ITA_TAKASA, child.Size.Z)
					part.CFrame = child.CFrame.Rotation
						+ Vector3.new(child.Position.X, y + ITA_TAKASA / 2, child.Position.Z)
					part.Color = ITA_IRO
					part.Material = Enum.Material.WoodPlanks
					part.Parent = ita
				end
			end
		end
	end
end

-- 状態を出撃の前に戻す。stageId を渡すと、そのステージの遮る物を読む
local function reset(stageId: string?)
	table.clear(taiOf)
	table.clear(setsuCache)
	table.clear(kariSetsu)
	table.clear(kashiraOf)
	table.clear(kashiraHokaOf)
	table.clear(midareMade)
	table.clear(kiroku)
	table.clear(heisuHasuOf)
	table.clear(sogekiList)
	for _, sogeki in kataSogekiOf do
		SogekiMoji.kesu(sogeki.moji)
	end
	table.clear(kataSogekiOf)
	table.clear(kataSogekiKiroku)
	kataSogekiFusagi = 0
	hagemashi = nil
	bairitsu = Tobidogu.newBairitsu()
	ameShiken = false
	maeAme = nil
	ameSerifuKazu = 0
	table.clear(yobuOf)
	hajime = os.clock()
	haichiNiAru = false
	Saegiri.kesu()
	publish()
	publishKumi(true)
	publishMinimap()
	if stageId then
		-- 狙撃の行（#405。段の表の欄 sogeki）
		for _, teigi in Dankai.sogekiOf(stageId) do
			local shurui = Tobidogu.sogekiShuruiOf(teigi.shurui)
			if shurui then
				table.insert(
					sogekiList,
					{ teigi = teigi, shurui = shurui, banAt = nil, sunda = 0, nerai = nil, kyosei = false, kiroku = {} }
				)
			end
		end
		yomuHako(stageId)
		-- 配置の隊を率いる将（まだ戦場に出ていない待つ部隊の将も）
		local haichi = Haichi.get(stageId)
		for _, ran in if haichi then haichi.butai else {} do
			local setsu = setsuOfRan(ran.tobidogu)
			if setsu then
				haichiNiAru = true
			end
			if setsu and ran.jonin then
				kashiraOf[ran.jonin] = { key = ran.id, byo = setsu.shurui.Midare }
			end
			local hoka = if setsu and ran.tobidogu then ran.tobidogu.kashira else nil
			if setsu and hoka and hoka ~= ran.jonin then
				local list = kashiraHokaOf[hoka] or {}
				kashiraHokaOf[hoka] = list
				table.insert(list, { butai = ran.id, byo = setsu.shurui.Midare })
			end
		end
	else
		hako = {}
		local old = workspace:FindFirstChild(ITA_FOLDER)
		if old then
			old:Destroy()
		end
	end
end

-- 込め直しの秒の倍率を決める（策の側が書く。#405。火薬蔵を落とすと 6 / 3.5、雨乞いの失敗で 1.5 / 3.5）。次の込め直しから効く
function TobidoguService.setKomenaoshiBairitsu(bai: number)
	bairitsu.komenaoshi = math.max(bai, 0)
end

-- 予兆（狙う秒）の倍率を決める（策の側が書く。#405。物見の策で 1.6 / 1.2）。次に狙い始める時から効く
function TobidoguService.setNeraiBairitsu(bai: number)
	bairitsu.nerai = math.max(bai, 0)
end

-- 射線をミニマップに出すかを決める（策の側が書く。#405。物見の策）
function TobidoguService.setMinimap(dasu: boolean)
	bairitsu.minimap = dasu
	publishMinimap()
end

-- 今の倍率とミニマップに出すか（写し）
function TobidoguService.bairitsu(): Tobidogu.Bairitsu
	return table.clone(bairitsu)
end

-- 部隊 butaiId の隊（同じ軍団の隊）を byo 秒（省くと種類の行の Midare）乱れさせる。飛び道具の無い部隊は false
function TobidoguService.midasu(butaiId: string, byo: number?): boolean
	local setsu = setsuOf(butaiId)
	if not setsu then
		return false
	end
	midareMade[keyOf(butaiId)] = os.clock() + (byo or setsu.shurui.Midare)
	return true
end

-- 部隊 butaiId の今の様子。Midare（乱れている）・Ame（雨で撃てない）・Nerai（狙っている）・Komenaoshi（込め直している）・
-- Machi（相手を待っている）。飛び道具の無い部隊は nil（#403 の構えて撃つモーションが読む）
-- 狙撃の型（#409。型の欄 Sogeki）を出し始めた将 iteId に、型の相手 mato（プレイヤーか体）を種類の行 shuruiId で狙わせる。
-- neraiByo 秒後（型の予備動作の終わり）に撃つ。帯は相手を追い、撃つ前の行の Kotei 秒だけ止まる。戦闘の外・行が無い・
-- 相手がいない時は狙わずに false。同じ将の前の狙いは捨てる（型は 1 つずつしか出さない）。
-- iteRoot は撃つ将の体の根元（#476。種類の行に JukoIchi があれば、銃口の位置を体の向きから出す）
function TobidoguService.kataSogekiNerau(
	iteId: string,
	kataId: string,
	mato: Instance?,
	shuruiId: string,
	neraiByo: number,
	iteRoot: BasePart
): boolean
	local mae = kataSogekiOf[iteId]
	if mae then
		SogekiMoji.kesu(mae.moji)
	end
	kataSogekiOf[iteId] = nil
	local shurui = Tobidogu.sogekiShuruiOf(shuruiId)
	if StageService.getPhase() ~= "Battle" or not shurui or not mato then
		return false
	end
	local now = os.clock()
	local sogeki: Sogeki = {
		teigi = { id = `{iteId}:{kataId}`, dan = "", ite = iteId, mato = mato.Name, shurui = shuruiId },
		shurui = shurui,
		banAt = now,
		sunda = 1,
		nerai = nil,
		kyosei = false,
		kiroku = kataSogekiKiroku,
		matoRef = mato,
		kotei = now + math.max(neraiByo - (shurui.Kotei or 0), 0),
		iteRoot = iteRoot,
	}
	-- 同じ将の段の表の狙撃の行が狙っている間は狙わない（#409。帯は同時に 1 本まで。行を先にする）
	if danNoSogekiGaKakaru(iteId, 0) then
		sogekiNokosu(sogeki, { kekka = "Fusagari" })
		return false
	end
	local sen = sogekiSenIma(sogeki)
	if not sen then
		return false
	end
	local obi = sogekiObiOf(sogeki, sen, workspace:GetServerTimeNow() + neraiByo)
	sogeki.nerai = { sen = sen, utsuAt = now + neraiByo, obi = obi }
	-- 光る字（#412。種類の行の欄 Moji）: 撃つ将の頭の上に、狙う秒で書いて光らせる
	local moji = shurui.Moji
	if moji then
		sogeki.moji =
			SogekiMoji.kaku(Vector3.new(sen.x1, obi.y1, sen.z1), Vector3.new(sen.x2, obi.y2, sen.z2), moji, neraiByo)
	end
	kataSogekiOf[iteId] = sogeki
	publish()
	return true
end

-- 将 iteId が今、狙う秒 byo の狙撃の型を選べるか（#409。同じ将の狙撃の帯は同時に 1 本まで）。iteId が撃つ段の表の狙撃の行が
-- 狙っている間と、byo 秒の内に狙い始める間は false（JoninKotaiService が抽選から狙撃の型を除く）
function TobidoguService.kataSogekiEraberuKa(iteId: string, byo: number): boolean
	if danNoSogekiGaKakaru(iteId, byo) then
		kataSogekiFusagi += 1
		return false
	end
	return true
end

-- 祝詞の型（#410。弁天。型の欄 Norito）の見た目: 軍 gun の飛び道具の隊のうち、隊の位置が (x, z) から norito.Hankei の内の
-- 持ち場で構えている隊の、出ている体の頭の上へ norito.Iro の光の粒を byo 秒昇らせる（Vfx.noboruHikari。1 隊で
-- NoboruHikari.KaradaMax の体まで。地面に範囲は描かない。#410 の PM判断 2026-12-10 08:45。鉄砲隊が強まる見た目で、撃ち方は
-- 変えない）。体の出ていない隊（誰も近くにいない）は数えるだけ。光らせた隊の数を返す
function TobidoguService.hagemasu(
	gun: string,
	x: number,
	z: number,
	norito: { Hankei: number, Iro: { number } },
	byo: number
): number
	local iro = Color3.fromRGB(norito.Iro[1], norito.Iro[2], norito.Iro[3])
	local tai: { [string]: number } = {}
	local kazu = 0
	for _, butai in ButaiService.list() do
		local dx, dz = butai.position.x - x, butai.position.z - z
		-- 持ち場で構えている隊だけ（伏兵の伏せ鉄砲・兵の尽きた隊・雨で撃てない隊は光らせない。mochibaOf と同じ決まり）
		if
			butai.gun == gun
			and dx * dx + dz * dz <= norito.Hankei * norito.Hankei
			and TobidoguService.mochibaOf(butai.id)
		then
			tai[butai.id] = 0
			kazu += 1
		end
	end
	local karada = 0
	local jogen = Config.Kata.NoboruHikari.KaradaMax
	for _, target in EnemyService.getTargets(gun :: Gun.Gun) do
		local model = target.ref
		local butaiId = EnemyService.butaiOf(model)
		local tsuketa = if butaiId then tai[butaiId] else nil
		-- 体の芯は EnemyService と同じ HumanoidRootPart（PrimaryPart は体によって別の部品のことがある）
		local root = model:FindFirstChild("HumanoidRootPart")
		if butaiId and tsuketa and tsuketa < jogen and root and root:IsA("BasePart") then
			Vfx.noboruHikari(root, iro, byo)
			tai[butaiId] = tsuketa + 1
			karada += 1
		end
	end
	hagemashi = { t = math.round((os.clock() - hajime) * 10) / 10, kazu = kazu, karada = karada }
	return kazu
end

-- 将 iteId の狙撃の型の狙いをやめる（型をやめた・のけぞった・倒れた。#409）。狙っていなければ何もしない
function TobidoguService.kataSogekiYameru(iteId: string)
	local sogeki = kataSogekiOf[iteId]
	if not sogeki then
		return
	end
	kataSogekiOf[iteId] = nil
	SogekiMoji.kesu(sogeki.moji)
	sogeki.moji = nil
	sogekiNokosu(sogeki, { kekka = "Yameta" })
	publish()
end

function TobidoguService.jotaiOf(butaiId: string): string?
	local setsu = setsuOf(butaiId)
	if not setsu then
		return nil
	end
	if (midareMade[keyOf(butaiId)] or 0) > os.clock() then
		return "Midare"
	end
	if not Tobidogu.uteru(ameKa(), setsu.yane) then
		return "Ame"
	end
	local tai = taiOf[butaiId]
	return if tai then tai.tai.jotai else "Machi"
end

-- 部隊 butaiId の下忍の個体が持ち場で流すモーションの組（#403。種類の行の Kumi。HeiKumi.luau）。飛び道具の無い部隊と、
-- 行に組の無い種類・知らない組は nil（下忍の共通のモーションのまま）
function TobidoguService.kumiOf(butaiId: string): string?
	local setsu = setsuOf(butaiId)
	local kumi = if setsu then setsu.shurui.Kumi else nil
	return if kumi and HeiKumi.aruKa(kumi) then kumi else nil
end

-- 部隊 butaiId の下忍の個体が、持ち場で構える様子（#403。EnemyService.setMochibaProvider に登録する）。戦闘の間の、飛び道具の
-- ある部隊（伏兵でなく兵が残っている）で、雨で撃てなくなっていない間だけ返す（待つ・狙う・込め直す・乱れている間）。向きは
-- 最後に狙った向き。返さない部隊の個体は、今までどおり近づいて斬る
function TobidoguService.mochibaOf(butaiId: string): EnemyService.MochibaInfo?
	if StageService.getPhase() ~= "Battle" then
		return nil
	end
	local jotai = TobidoguService.jotaiOf(butaiId)
	if not jotai or jotai == "Ame" then
		return nil
	end
	local butai = ButaiService.get(butaiId)
	if not butai or butai.fukuhei or butai.heisu <= 0 then
		return nil
	end
	local tai = taiOf[butaiId]
	local yosu: EnemyService.MochibaInfo = {
		mukiX = if tai then tai.mukiX else nil,
		mukiZ = if tai then tai.mukiZ else nil,
		isseiMade = if tai then tai.isseiMade else nil,
	}
	-- 並びの向きが決まっている隊は、個体の並びを添える（#425。組に並べ方の行がある隊だけが向きを持つ）
	local retsuX, retsuZ = if tai then tai.retsuX else nil, if tai then tai.retsuZ else nil
	local narabi = if retsuX and retsuZ then HeiKumiNarabi.paramsOf(TobidoguService.kumiOf(butaiId)) else nil
	if narabi and retsuX and retsuZ then
		-- 遮る物の箱（竹束・土塁）に掛かる席は配らせない。席を配る四角（#425。本山の鉄砲櫓の屋根の下）のある隊は、四角の
		-- 中だけに配る
		local setsu = setsuOf(butaiId)
		yosu.narabi = {
			mukiX = retsuX,
			mukiZ = retsuZ,
			params = narabi,
			hako = hako,
			shikaku = if setsu then shikakuSekaiOf(setsu) else nil,
			-- 四角の席は、体の行き先と同じく道の障壁の通れる範囲へ寄せて置く（寄って重なる席は配らない）
			yoseru = if MichiShohekiService.isActive() then yoseruMichi else nil,
		}
	end
	return yosu
end

local function toBool(value: unknown): boolean
	return value == true or value == "true" or value == "on" or value == 1 or value == "1"
end

local function round1(value: number): number
	return math.round(value * 10) / 10
end

-- 部隊 butaiId の個体が今流す姿の名前（#403 の確認用。端末と同じ計算 HeiKumi.sugataOf を骨の表の長さで引く）。
-- 持ち場で構えていない・組が無ければ nil
local function sugataOf(butaiId: string): string?
	local kumi = TobidoguService.kumiOf(butaiId)
	if not kumi or not TobidoguService.mochibaOf(butaiId) then
		return nil
	end
	local tai = taiOf[butaiId]
	local sugata = HeiKumi.sugataOf({
		kumi = kumi,
		jotai = TobidoguService.jotaiOf(butaiId) or "Machi",
		hajime = if tai then tai.hajimeS else 0,
		made = if tai then tai.madeS else 0,
	}, workspace:GetServerTimeNow(), HeiKumi.nagasaOf(kumi, HeiKumi.UTSU), HeiKumi.nagasaOf(kumi, HeiKumi.KOMENAOSHI))
	return sugata
end

local function registerDebugCommands()
	DebugCommand.register(
		"DumpTobidogu",
		"",
		"部隊の飛び道具（#402）の様子を JSON で返す。tai は飛び道具のある部隊ごとの種類 shurui・様子 jotai（Machi・Nerai・"
			.. "Komenaoshi・Midare・Ame）・今の状態の残り秒 nokori・乱れの残り秒 midare・屋根の下か yane・狙っている帯の数 sen・"
			.. "クライアントへ出している帯の数 obi・撃った回数 utta・撃つ前に撃ち手が"
			.. "崩れて取り消した帯の数 torikeshi（#532）・隊の位置と、持ち場で構える様子（#403）: モーションの組 kumi・"
			.. "個体が今流す姿 sugata（Kamae・Nerai・Utsu・Komenaoshi。構えていなければ false）・持ち場で構えているか mochiba"
			.. "（雨で撃てない間は false = 刀で斬りに来る）・体が向く向き muki・個体の並びの向き narabi（#425。横の列はこの向きと"
			.. "直角。並びが無ければ false）・個体の数 kotai（生きている kotai・持ち場の印の"
			.. "付いた shirushi・自分の位置に着いて止まっている tsuita・並びの席をもらった seki・列ごとの数 retsu（前の列から）・"
			.. "席に着いた体の席からの距離の最大 hazure・帯の元から見た並びの向きへの距離 maeMin〜maeMax（負は後ろ）と横の幅 "
			.. "yokoMin〜yokoMax・席に着いていない体の内訳 mada（反応の最中 hanno・席が将の穴か遮る物に掛かっている kakari・"
			.. "止まったまま着いていない tsumari・歩いている aruki。全員が着いていれば無い）・席をもらえずに後ろで待つ machi・"
			.. "席の四角（本山の鉄砲櫓の屋根の下）のある隊は四角の中に立つ体の数 shikaku）。"
			.. "撃ち手（#503）: 構えた体の数 uchite・そのうち建物の撃ち口に立つ数 kuchi・体を先に出させているか yobu・"
			.. "一度に出す個体の数の上限 jogen（#532）・kotai の中の、倒れて空けて待っている席の数 akete・"
			.. "狙っている帯の元 moto（[x, z] の並び）。"
			.. "kumi は端末へ知らせている隊の合図の文字列"
			.. "（個体を出している隊だけ）、obi は出している帯の合計（上限は obiMax）、"
			.. "bairitsu は込め直しと予兆の倍率とミニマップに出すか、ame は雨か、hako は遮る物の箱の数、en は時間で消える"
			.. "遮る領域（花吹雪）の数、kiroku は最近の斉射（部隊・出撃からの秒 t・帯の数 hon・出した帯 obi・プレイヤーごとの"
			.. "結果 player（Hit・Guard・GuardWare・Invulnerable・Saegiri・Nashi）・遮られた数 saegi・当てた下忍の個体 kotai・"
			.. "将 sho・減らした兵数 heisu・前のプレイヤーが受けたので当たらなかった将 kabau（#505））。sogeki は狙撃の行（#405。段の表の欄 sogeki）ごとの、段 dan・撃つ将 ite・狙う将 mato・"
			.. "番が来てからの秒 keika（番の前は無い）・狙い始めた発の数 sunda と回数 kaisu・狙っているか nerai・撃つまでの秒 "
			.. "nokori・発ごとの結果 kiroku（発の番号 n・出撃からの秒 t・kekka は Kabau（割って入った。player と受け方 uke）・"
			.. "Mato（狙う将が受けた。体力 mae → ato と上限 max）・Saegiri（遮られた）・Hazure（将が帯の外）・Nashi（撃てなかった））。"
			.. "kataSogeki は狙撃の型（#409。孫市の一発必中）の、狙っている発 nerai（撃つ将 → 相手 mato・撃つまでの秒 nokori・"
			.. "帯が止まるまでの秒 kotei）と、最近の発の結果 kiroku（上の kekka に、型をやめた Yameta。Hazure は相手が帯の外。#409 の"
			.. "帯は同時に 1 本まで: 同じ将の段の表の行が狙っていたので狙わなかった Fusagari・行が狙い始めたので捨てた Yuzutta）と、"
			.. "段の表の行と重なるので狙撃の型を選ばせなかった回数 fusagi。hagemashi は祝詞の型（#410）で最後に光らせた時の、"
			.. "出撃からの秒 t・光らせた隊の数 kazu・頭の上に光の粒を付けた体の数 karada（まだ無ければ false）",
		function()
			local now = os.clock()
			local sogeki = {}
			local kataNerai = {}
			for iteId, item in kataSogekiOf do
				local nerai = item.nerai
				kataNerai[iteId] = {
					mato = item.teigi.mato,
					nokori = if nerai then round1(math.max(nerai.utsuAt - now, 0)) else nil,
					kotei = if item.kotei then round1(math.max(item.kotei - now, 0)) else nil,
				}
			end
			local kataSogeki = { nerai = kataNerai, kiroku = kataSogekiKiroku, fusagi = kataSogekiFusagi }
			for _, item in sogekiList do
				local banAt = item.banAt
				local nerai = item.nerai
				table.insert(sogeki, {
					id = item.teigi.id,
					dan = item.teigi.dan,
					ite = item.teigi.ite,
					mato = item.teigi.mato,
					keika = if banAt then round1(now - banAt) else nil,
					sunda = item.sunda,
					kaisu = item.shurui.Kaisu,
					nerai = nerai ~= nil,
					nokori = if nerai then round1(math.max(nerai.utsuAt - now, 0)) else nil,
					kiroku = item.kiroku,
					-- 狙い始めの知らせ（#478）の文のキーと、知らせを書いた回数（全部の行の合計）
					shirase = item.teigi.shirase,
					shiraseKaisu = sogekiShiraseKaisu,
				})
			end
			local tai = {}
			for _, butai in ButaiService.list() do
				local setsu = setsuOf(butai.id)
				if setsu then
					local item = taiOf[butai.id]
					tai[butai.id] = {
						shurui = setsu.shuruiId,
						jotai = TobidoguService.jotaiOf(butai.id),
						nokori = if item and item.tai.jotai ~= "Machi"
							then round1(math.max(item.tai.made - now, 0))
							else 0,
						midare = round1(math.max((midareMade[keyOf(butai.id)] or 0) - now, 0)),
						yane = setsu.yane,
						sen = if item then #item.sen else 0,
						obi = if item then #item.obi else 0,
						utta = if item then item.utta else 0,
						torikeshi = if item then item.torikeshi else 0,
						x = round1(butai.position.x),
						z = round1(butai.position.z),
						jonin = butai.jonin or false,
						heisu = butai.heisu,
						-- 持ち場で構える組と今の姿（#403）
						kumi = TobidoguService.kumiOf(butai.id) or false,
						sugata = sugataOf(butai.id) or false,
						mochiba = TobidoguService.mochibaOf(butai.id) ~= nil,
						muki = if item
								and item.mukiX
								and item.mukiZ
							then { math.round(item.mukiX * 100) / 100, math.round(item.mukiZ * 100) / 100 }
							else false,
						narabi = if item
								and item.retsuX
								and item.retsuZ
							then { math.round(item.retsuX * 100) / 100, math.round(item.retsuZ * 100) / 100 }
							else false,
						kotai = EnemyService.mochibaYosuOf(butai.id),
						-- 撃ち手（#503）: 構えた体の数 uchite と、そのうち建物の撃ち口に立つ数 kuchi、体を先に出させているか
						-- yobu、狙っている帯の元 moto（{ x, z } の並び。帯が無ければ空）
						uchite = #EnemyService.kamaeOf(butai.id),
						kuchi = (function(): number
							local kazu = 0
							local kuchiList = uchiguchiSekaiOf(setsu)
							for _, ten in uchiteOf(butai.id, setsu) do
								for _, k in kuchiList do
									if k.x == ten.x and k.z == ten.z then
										kazu += 1
										break
									end
								end
							end
							return kazu
						end)(),
						yobu = yobuOf[butai.id] == true,
						-- 一度に出す個体の数の上限（#532。無ければ false）
						jogen = HeiKumiNarabi.kotaiJogenOf(TobidoguService.kumiOf(butai.id)) or false,
						moto = (function(): { { number } }
							local list = {}
							for _, sen in if item then item.sen else {} do
								table.insert(list, { round1(sen.x1), round1(sen.z1) })
							end
							return list
						end)(),
					}
				end
			end
			return HttpService:JSONEncode({
				tai = tai,
				kumi = folder and folder:GetAttribute(HeiKumi.ATTRIBUTE) or "",
				obi = dashiteiruKazu(),
				obiMax = Config.Tobidogu.ObiMax,
				bairitsu = bairitsu,
				ame = ameKa(),
				ameSerifu = ameSerifuKazu,
				hako = #hako,
				en = #Saegiri.list(),
				kiroku = kiroku,
				sogeki = sogeki,
				kataSogeki = kataSogeki,
				hagemashi = hagemashi or false,
			})
		end
	)
	DebugCommand.register(
		"SetHeiKumiJogen",
		"<組の ID> <1 隊の個体の数の上限か off> [席の体が倒れてから空けておく秒]",
		"兵の組（#403。Teppo）の、1 つの隊が一度に場に出す下忍の個体の数の上限と、席の体が倒れた席を空けておく秒（#532。Config.luau の "
			.. "Tobidogu 節の Kumi の Narabi の KotaiJogen・SekiMachi）を替える（前と比べるための確認用。off で上限なし、秒を 0 で"
			.. "すぐ席を埋める = 前の動き。テストプレイを止めれば戻る）。Set:<上限>:<秒> を返す。組が無ければ NoKumi、値が違えば NoValue",
		function(kumi: unknown, jogen: unknown, machi: unknown)
			local params = HeiKumiNarabi.paramsOf(kumi)
			if not params then
				return "NoKumi"
			end
			local kazu = tonumber(jogen)
			local byo = if machi == nil then params.SekiMachi else tonumber(machi)
			if (jogen ~= "off" and not (kazu and kazu >= 1)) or not (byo and byo >= 0) then
				return "NoValue"
			end
			params.KotaiJogen = if jogen == "off" then nil else kazu
			params.SekiMachi = byo
			return `Set:{if params.KotaiJogen then params.KotaiJogen else "off"}:{byo}`
		end
	)
	DebugCommand.register(
		"SogekiNerau",
		"<狙撃の行の ID>",
		"狙撃の行（#405。段の表の欄 sogeki。今は使っているステージが無い。#505 で伊賀4 の行をやめた）に、段の番を待たずに 1 発を今から狙わせる（確認用。狙う秒の後に"
			.. "撃つ。回数には数えない）。狙い始めたら Nerai:<撃つまでの秒>、もう狙っていれば Neratteiru、撃つ将か狙う将が"
			.. "いなければ Nashi、行が無ければ NoSogeki、戦闘の外は NotBattle を返す",
		function(id: unknown)
			if StageService.getPhase() ~= "Battle" then
				return "NotBattle"
			end
			for _, item in sogekiList do
				if item.teigi.id == id then
					if item.nerai then
						return "Neratteiru"
					end
					if not sogekiNerau(item, os.clock()) then
						return "Nashi"
					end
					kataWoYuzuraseru(item)
					item.kyosei = true
					publish()
					return `Nerai:{item.shurui.Nerai}`
				end
			end
			return "NoSogeki"
		end
	)
	DebugCommand.register(
		"KarauchiTobidogu",
		"<部隊 ID> [部隊 ID…]",
		"飛び道具の隊（#402）に、斉射の音と煙だけを 1 回出させる（#405。段の効果 TobidoguKarauchi と同じ口。確認用。射線の帯は"
			.. "出さず、誰にも当てない）。出した隊の数と ID を「3:TekiTeppo1,TekiTeppo2,TekiTeppo3」の形で返す（戦場にいない隊・"
			.. "飛び道具の欄の無い隊・雨で撃てない隊は入らない）。戦闘の外は NotBattle",
		function(...: unknown)
			if StageService.getPhase() ~= "Battle" then
				return "NotBattle"
			end
			local shitei: { string } = {}
			for _, id in { ... } do
				if type(id) == "string" then
					table.insert(shitei, id)
				end
			end
			local dashita = karauchi(shitei)
			return `{#dashita}:{table.concat(dashita, ",")}`
		end
	)
	DebugCommand.register(
		"SetTobidogu",
		"<部隊 ID> <種類の ID か off> [屋根の下か]",
		"部隊の飛び道具（#402）を、配置の欄の代わりに決める（確認用。どの部隊にも付けられる）。種類は Config.luau の Tobidogu 節の "
			.. "Shurui の行（Teppo）。off で撃たない部隊にする。決めたら Set:<種類>、外したら Off、部隊が無ければ NoButai、"
			.. "種類が無ければ NoShurui を返す",
		function(id: unknown, shuruiId: unknown, yane: unknown)
			if type(id) ~= "string" or not ButaiService.get(id) then
				return "NoButai"
			end
			local mae = taiOf[id]
			if mae and taiNoObiWoKesu(mae, true) then
				publish()
			end
			taiOf[id] = nil
			if shuruiId == "off" or shuruiId == false then
				kariSetsu[id] = false
				return "Off"
			end
			local setsu = if type(shuruiId) == "string"
				then setsuOfRan({ shurui = shuruiId, yane = toBool(yane) })
				else false
			if not setsu then
				return "NoShurui"
			end
			kariSetsu[id] = setsu
			return `Set:{setsu.shuruiId}`
		end
	)
	DebugCommand.register(
		"SetTobidoguBairitsu",
		"<込め直しの倍率> <予兆の倍率>",
		"飛び道具の込め直しの秒と予兆（狙う秒）の倍率を決める（策の側が書く状態の確認用。#402。1 で行の秒。鉄砲は込め直し "
			.. "3.5 秒・予兆 1.2 秒なので、6 秒にするなら 1.714、1.6 秒にするなら 1.333）。決めた後の込め直しの秒と予兆の秒"
			.. "（鉄砲の行）を返す",
		function(komenaoshi: unknown, nerai: unknown)
			TobidoguService.setKomenaoshiBairitsu(DebugCommand.toNumber(komenaoshi, "込め直しの倍率"))
			TobidoguService.setNeraiBairitsu(DebugCommand.toNumber(nerai, "予兆の倍率"))
			local teppo = Config.Tobidogu.Shurui.Teppo
			return string.format(
				"Komenaoshi:%.2f Nerai:%.2f",
				Tobidogu.komenaoshiByoOf(teppo, bairitsu),
				Tobidogu.neraiByoOf(teppo, bairitsu)
			)
		end
	)
	DebugCommand.register(
		"SetTobidoguMinimap",
		"<true か false>",
		"飛び道具の射線をミニマップに出すかを決める（策の側が書く状態の確認用。#402）。決めた値を返す",
		function(dasu: unknown)
			TobidoguService.setMinimap(toBool(dasu))
			return `Minimap:{bairitsu.minimap}`
		end
	)
	DebugCommand.register(
		"SetTobidoguAme",
		"<true か false>",
		"天気（#404。SetTenki）を変えずに、飛び道具から見た天気だけを雨にする（#402 の確認用）。雨の間は、屋根の下の印の"
			.. "無い隊は撃たない。決めた値を返す",
		function(ame: unknown)
			ameShiken = toBool(ame)
			return `Ame:{ameShiken}`
		end
	)
	DebugCommand.register(
		"SaegiruTobidogu",
		"<プレイヤー名> [半径] [秒]",
		"プレイヤーの今の位置に、飛び道具の射線を遮る領域（結の花吹雪と同じ窓口 Combat/Saegiri。全周）を登録する（結のいない"
			.. "ステージでの確認用。#402）。半径を省くと 16、秒を省くと Tobidogu 節の HanafubukiSaegiri。登録したら "
			.. "Saegiri:<半径>:<秒>、キャラクターが無ければ NoCharacter を返す",
		function(name: unknown, hankei: unknown, byo: unknown)
			local player = DebugCommand.findPlayer(name)
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if not root or not root:IsA("BasePart") then
				return "NoCharacter"
			end
			local r = if hankei ~= nil then DebugCommand.toNumber(hankei, "半径") else 16
			local seconds = if byo ~= nil then DebugCommand.toNumber(byo, "秒") else Config.Tobidogu.HanafubukiSaegiri
			Saegiri.toroku({ x = root.Position.X, z = root.Position.Z, hankei = r }, seconds)
			return `Saegiri:{r}:{seconds}`
		end
	)
	DebugCommand.register(
		"MidasuTobidogu",
		"<部隊 ID> [秒]",
		"飛び道具のある部隊を乱れさせる（率いる将を倒された時と同じ。#402）。秒を省くと種類の行の Midare（鉄砲は 20）。"
			.. "乱れさせたら Midare:<秒>、飛び道具の無い部隊は NoTobidogu を返す",
		function(id: unknown, byo: unknown)
			if type(id) ~= "string" then
				return "NoTobidogu"
			end
			local seconds = if byo ~= nil then DebugCommand.toNumber(byo, "秒") else nil
			if not TobidoguService.midasu(id, seconds) then
				return "NoTobidogu"
			end
			return `Midare:{round1(math.max((midareMade[keyOf(id)] or 0) - os.clock(), 0))}`
		end
	)
end

function TobidoguService.start()
	-- 撃てる隊（構えて斉射する。雨で撃てない間は刀の隊）は、壊せる物を遠くの押す力で削らない（#564）
	KowasemonoService.setUteruProvider(function(butaiId: string): boolean
		local jotai = TobidoguService.jotaiOf(butaiId)
		return jotai ~= nil and jotai ~= "Ame"
	end)
	local created = Instance.new("Folder")
	created.Name = Tobidogu.FOLDER
	created.Parent = ReplicatedStorage
	folder = created
	publish()
	publishKumi(true)
	publishMinimap()

	StageService.started:Connect(function(info: StageService.StartInfo)
		reset(info.stageId)
	end)
	StageService.phaseChanged:Connect(function(next: string)
		if next == "Lobby" then
			reset(nil)
		end
	end)
	-- 率いる将（鉄砲頭）を倒された隊は乱れる
	JoninService.defeated:Connect(function(id: string)
		local kashira = kashiraOf[id]
		if kashira then
			midareMade[kashira.key] = os.clock() + kashira.byo
		end
		-- 率いる隊のほかに、この将が倒されると乱れる隊（#505。配置の欄 kashira。再編・増援で作り直しても軍団で引く）
		for _, hoka in kashiraHokaOf[id] or {} do
			midareMade[keyOf(hoka.butai)] = os.clock() + hoka.byo
		end
	end)
	-- 撃てる間、隊の下忍の個体を持ち場で構えさせる（#403）
	EnemyService.setMochibaProvider(TobidoguService.mochibaOf)
	-- 組に個体の数の上限のある隊（#532）は、一度に出す下忍の個体をその数までにする
	GeninKotaiService.setJogenProvider(function(butaiId: string): number?
		return HeiKumiNarabi.kotaiJogenOf(TobidoguService.kumiOf(butaiId))
	end)
	registerDebugCommands()
	-- 段の効果 TobidoguKarauchi（#405）を受ける: 書いてある隊が、斉射の音と煙だけを出す。記録は「出した数:部隊 ID」
	DankaiService.setKokaUke("TobidoguKarauchi", function(koka): string?
		local dashita = karauchi(koka.butai or {})
		return `{#dashita}:{table.concat(dashita, ",")}`
	end)
	-- 段の効果 TobidoguKae（#405）を受ける: 書いてある欄だけ、ステージ全体の倍率とミニマップの表示を替える。欄 kakeru（#406）が
	-- あれば、置き換えずに今の倍率へ掛ける
	DankaiService.setKokaUke("TobidoguKae", function(koka, stageId): string?
		local komenaoshi = if koka.komenaoshi then Dankai.ryoOf(stageId, koka.komenaoshi) else nil
		local nerai = if koka.nerai then Dankai.ryoOf(stageId, koka.nerai) else nil
		local kakeru = koka.kakeru == true
		if komenaoshi then
			TobidoguService.setKomenaoshiBairitsu(if kakeru then bairitsu.komenaoshi * komenaoshi else komenaoshi)
		end
		if nerai then
			TobidoguService.setNeraiBairitsu(if kakeru then bairitsu.nerai * nerai else nerai)
		end
		if koka.minimap ~= nil then
			TobidoguService.setMinimap(koka.minimap)
		end
		return string.format(
			"Komenaoshi:%.3f Nerai:%.3f Minimap:%s",
			bairitsu.komenaoshi,
			bairitsu.nerai,
			tostring(bairitsu.minimap)
		)
	end)

	task.spawn(function()
		while true do
			task.wait(Config.Tobidogu.Kankaku)
			local ok, message = pcall(tick)
			if not ok then
				warn(`TobidoguService: 周期を進められなかった: {message}`)
			end
			-- 狙撃（#405）は、飛び道具の欄のある部隊が無いステージでも進める
			local okSogeki, messageSogeki = pcall(tickSogeki)
			if not okSogeki then
				warn(`TobidoguService: 狙撃を進められなかった: {messageSogeki}`)
			end
		end
	end)
end

return TobidoguService
