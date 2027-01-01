--!strict
-- 戦場の部隊をデータで持つ（ADR 0003）。出撃したステージの配置（HaichiService）から部隊を作り、
-- 戦闘のフェーズの間、目的地へ向けて経由点をたどって位置だけを進める。下忍の個体は GeninKotaiService が部隊から出す。
-- 移動の計算は ReplicatedStorage.Shared.Butai、速さ・間隔・士気の初期値は Config.luau の Butai 節にある。
--
-- - 出撃（StageService.started）で、配置の部隊を開始時の拠点の中心に作る。配置の構成が無いステージでは作らない。
--   目的地は HoshinService が配置の方針に沿って決める
-- - 決着（StageService.finished）とロビーのフェーズへの戻りで片付ける
-- - 部隊ごとに ReplicatedStorage.Butai の下へ部隊 ID の名前で Configuration を置き、Attribute で
--   位置（Position。Vector2 の X と Y にワールドの X と Z）・軍（Gun）・兵数（Heisu）・士気（Shiki）・
--   率いる上忍（Jonin）をクライアントへ複製する
-- - 士気は ShikiService が setShikiProvider で渡す関数で、部隊を進める間隔ごとに交戦の計算の前で求め直す。
--   関数が無ければ、Config.luau の Shiki 節の開始時の値のまま（率いる上忍を失うと下がる）
-- - 窓口の ShowButai で、部隊の位置に軍の色の柱と、部隊 ID と兵数を出す（確認用）
-- - 敵味方の部隊が Config.luau の Kosen 節の StartDistance まで近づくと交戦を始め、両部隊はその場で止まる。
--   ただし、相手の拠点へ攻め込む部隊は、交戦の相手がその拠点の範囲の中にいる間、一番近い相手の手前 SemekomiTomaru まで進みながら戦う
--   （#644。semekomuKa）。
--   交戦していない部隊は一番近い敵の部隊と交戦を始め、その敵が交戦中なら手前で待たずにその交戦に加わる（組み方は
--   ReplicatedStorage.Shared.Kosen の match。#89 の PM判断 2026-10-22 18:41「複数軍団同時に戦ってほしい」。前は相手を1部隊ずつに
--   して、交戦中の敵の部隊に近づいた部隊を手前で待たせていた）。1つの部隊が同時にいくつもの組に入る（組と部隊ごとの様子の帳簿は
--   ReplicatedStorage.Shared.KosenKumi）。交戦中は部隊を進める間隔ごとに、交戦中の全部隊をまとめて Kotaisen.senjoStep で押し合わせて
--   兵数を減らす（部隊の押す力は1回だけ求めて相手の兵数の比で分け、損害は部隊ごとに1回だけ受ける）。同じ部隊が単騎の上忍も
--   削っていれば（JoninService が setTankiSuProvider で渡す関数で数を引く）、押す力を相手の部隊と将の数で等しく分けた残りを
--   相手の部隊へ向ける（Kosen.Side の tankiSu。#102 の PM判断 2026-10-28 11:45「同じ部隊の同じ時間分の攻撃能力を複製しない」。
--   将の側の数は kosenAiteSuOf で JoninService へ渡す。将を削る力から除く個体戦の担当の兵の数は kirikomiOf。#102 の PM判断
--   2026-10-28 13:45）。兵数 0 の部隊の組は決着にし、
--   その部隊は消す。相手の残る部隊は交戦を続け、相手が1つも残らなくなった部隊は目的地へ向けて動き出す。
--   交戦の最初の相手（組を始めた順で一番前）は Attribute の Kosen（相手の部隊 ID）で複製する
-- - 交戦中の部隊の出ている下忍の個体のうち、相手の部隊の個体と斬り合っている個体（個体戦の相手を持つ個体。#89 の PM判断
--   2026-10-21。数は setKotaiProvider で登録した関数で引く）は、Kosen.step に入れず、ほかの兵（計算の担当）どうしだけを
--   押し合わせる（Kotaisen.senjoStep）。相手の部隊に出ている個体がいる間は、相手を持たない個体も入れず、出ていない兵どうしだけに
--   する（#644。見えている兵が、斬られていないのに倒れない）。斬り合っている個体の兵数は、個体どうしの攻撃で倒れたときだけ減る（GeninKotaiService が
--   changeHeisu で減らし、noteKotaisen で交戦の損害に数える）。計算の損害は出ていない兵から先に受け、受けきれない分だけ
--   相手を持たない出ている個体を倒れさせる。受け持ちの分け方と二重に減らさない決まりは ReplicatedStorage.Shared.Kotaisen にある
-- - 兵数が減ったら（交戦と changeHeisu）、heisuLost で部隊 ID・軍・減った兵数・その時の部隊の位置を知らせる。
--   下忍の個体が倒れて減ったとき（changeHeisu に倒れた位置を渡したとき）は、倒れた位置も添える。
--   減少の出どころ（KyotenJufuku.Dedokoro。交戦の計算は Kosen、ほかは changeHeisu に渡されたもの。#102）も添える。
--   拠点の耐久（KyotenService）はこれを受けて、倒れた位置か部隊の位置で減る（#134）
-- - 交戦の計算で減った兵数のうち、出ていない兵で受けきれずに出ている個体が受ける分は、個体の撃破・秘計・changeHeisu の
--   減少と分けて、addKosenLostListener で登録した関数を兵数を減らした同じ処理の中で呼んで知らせる（GeninKotaiService が
--   出ている個体をその数だけ倒れさせる）。交戦ごとに、交戦を始めてからの交戦の損害（交戦の計算の損害と、個体戦で倒れた個体の数）
--   の合計を持つ（kosenLoss。窓口の DumpKosen の songai）
-- - 潜んでいる伏兵部隊（Butai.fukuhei）は、交戦の相手を決める対象にしない。姿を現したら（reveal）対象にする。
--   潜んでいる間は、どちらの軍の伏兵部隊も ReplicatedStorage.Butai に置かない（#113 の PM判断 2026-10-24。敵軍の潜伏場所を
--   クライアントへ出さない。味方軍の伏兵部隊の場所は、MinimapService がミニマップの×で出す）。姿を現したら置く
-- - 大喝で動揺している部隊は、動揺の間だけ士気を下げる（setDoyo。Butai.doyo）。動揺の間は Attribute の Doyo を true にする
-- - 交戦の押す力には、部隊のいる地点の支配エリアの倍率を掛ける。倍率は ShihaiAreaService が
--   setShihaiAreaProvider で渡す関数で引き、関数が無ければ 1
-- - 部隊のいる地点が自軍の兵站切断の区域なら、交戦の押す力と個体の1撃と進む速さを下げる（#101 の PM判断 2026-11-04 20:49。
--   HeitanSetsudan.luau。ShihaiAreaService が setHeitanSetsudanProvider で渡す関数で引く。兵数と士気は変えない）
-- - ミニマップに出す部隊の状態（#119。判断は ReplicatedStorage.Shared.ButaiJotai）も Attribute で複製する。
--   表示名（DisplayName）・状態（Jotai。Shingun・Kosen・Taiki）・
--   進軍の向き（Muki。北から時計回りの度）・行き先の名前（Ikisaki）と、それが迎え撃つ相手の部隊か（Geigeki）・
--   苦戦の基準（KosenHeisu。交戦を始めたときの兵数）・苦戦か（Kusen）・最後の交戦が終わった時刻（KosenOwari。
--   workspace:GetServerTimeNow()）。苦戦の基準は兵数を書くたびに決め直し、相手が替わったら取り直す
-- - 表示名は足したときに決める（ButaiJotai.nameOf）。拠点の守備の部隊（AddSpec の shubi。配置で方針が防衛の
--   上忍のいない部隊と、KyotenService の補充の部隊）は、拠点の名前（Haichi.luau の name。無ければ拠点 ID）を使う。
--   上忍が率いる部隊は、上忍のデータと同じ戦場の名前（Characters.senjoFugoOf）の「カルマ」「上忍1」にする（#119）。
--   どの名前も名前の符号で書き、読む画面が今の言語の名前にする（#392）
-- - 待つか動く理由（#102・#119。コードは Hoshin.luau の Riyu）を Attribute の Riyu で複製する。潜んでいる伏兵部隊は Senpuku
--   （複製はしないが、窓口の記録には出す）、
--   ほかは方針の判断（HoshinService が setRiyu で渡す）。交戦中の敵の手前で待つこと（Junban・Attribute の Junban）は、#89 の
--   PM判断 2026-10-22 18:41 で交戦に加わるようにしたので、もう出さない。判断で動かさない守備の部隊が
--   目的地を持たなければ Shubi。どれでもなければ無し。交戦中も判断の理由（攻略・突破など）を残す。
--   判断が目指す拠点の名前を Attribute の Mokuhyo で複製する（再接続・撤退・突破の行き先など。次に向かう拠点の Ikisaki と別）
-- - 撤退する部隊は、ridatsu で交戦から離れる（#102。その部隊の組をすべて外す。相手の部隊は、ほかの組が残れば交戦を続ける）。
--   離れた相手とは RidatsuTime の間、交戦を始めない（Kosen.match の apart）。ほかの相手（帰り道を塞ぐ相手）とはふだんどおり交戦する。
--   撤退か突破で動く間は、HoshinService が keepRidatsu で離れたままの間を判断ごとに延ばす（今の交戦はやめさせない）
-- - 部隊を外す前に、setRemoveHook で登録した関数を、外す前の部隊と外し方（戦闘中に潜んだまま外す伏兵は Henkyaku、
--   ほかは Haiso）で呼ぶ。決着とロビーへの戻りでは部隊を片付けるだけで、この関数を呼ばない
--   （軍団の帳簿を使うステージ（今は全ステージ）の間だけ GundanService が登録する。#181。登録していなければ帳簿の外のまま）
-- - 拠点の守備の部隊がとどまる位置を、拠点の中心から差し替えられる（setShubiIchi。#134 の本陣の守備と首領を離す比較で
--   HonjinBunriService が使う）。差し替えている拠点へ守備の部隊を向かわせるとき（moveToKyoten）はその位置を目指し、
--   補充で作る守備の部隊もその位置に作る（KyotenService が shubiIchiOf で引く）。決着とロビーへの戻りで外す
-- - 道の障壁（#129 の可逆の試験。MichiShohekiService）を置いている間は、目的地と経由点（setMokutekichi・moveToKyoten）を
--   通れる範囲の中だけを通る道筋に直し（範囲の外の点は中へ寄せ、まっすぐ行けない区間は壁を回り込む）、足す部隊の位置
--   （add。伏兵部隊も）を範囲の中へ寄せる。部隊のデータが壁を越えて、近くの個体と壁を挟んで食い違わないようにする。
--   障壁を置いたとき（MichiShohekiService.changed）は、今の道筋を直し直し、範囲の外で止まっている部隊を範囲の中へ向かわせる
-- - 秘計の落石の岩（#99 の PM判断 2026-10-23 15:45）。部隊を進める一歩がその軍を止める岩の並び（RakusekiService が setIwaProvider で
--   渡す。岩は両軍の移動を止めるので、今はどの軍でもすべての岩）を横切るか並びの中へ入るなら、その間隔は進めずに岩の手前で止め、
--   目的地は残す（方針の部隊は次の判断が、増援は ZoenService が次の間隔で、岩を越えずに今いる側から行ける道筋へ向かい直させる。
--   isIwaTomari）。#114 の PM判断 2026-10-24「近くでは止まるのに離れると抜ける状態にしない」から、目的地の差し替え・再編中断・
--   窓口で動かす部隊も止める（前は止めずに進めて横切った回数を数えていた）。向かい直す判断の無い部隊は、目的地が替わるまで岩の
--   手前で待つ（岩を横切る直線で代わりに進めない）。止めた回数は窓口の DumpButai の iwaTomari。
--   岩を挟んだ敵味方の部隊は、交戦の距離の内でも交戦を始めない（Rakuseki.hedateOf を Kosen.match の apart に足す。#114 の
--   PM判断 2026-10-24。個体は岩を越えて斬り合えないので、データだけが岩越しに押し合わない）。もう交戦している組の間に岩が
--   来たら、その組を解いて通常の再探索へ戻す（hanasu。岩を落としたときと部隊を進める間隔ごと。#114 の PM判断 2026-10-24
--   15:45「岩を挟んだまま相互ダメージを継続しない」。伏兵の奇襲の startKosen も岩越しには始めない）。解いた組の数は窓口の
--   DumpButai の iwaHanare・iwaHanareAite。
--   道の障壁を置いている間は、壁（落石地点の狭めの岩を含む）を挟んだ敵味方の部隊も同じに扱う（#114 の PM判断 2026-10-28 朝
--   「軍団同士も壁越しに新規交戦・ダメージが成立しない方向で整合」。matchAll・startKosen は壁越しに交戦を始めず、交戦中の組の間に
--   壁が来たら（障壁を置いたときなど）hanasu が解く。障壁を外せば今までどおり交戦する）。見方は単騎の上忍と伏兵と同じ
--   （saegiruOf・Rakuseki.saegiriOf。壁は MichiShohekiService.mitooshi で、角をかすめるだけの線は隔てない）。壁で解いた組の数は
--   DumpButai の kabeHanare・kabeHanareAite。
--   道の途中から拠点へ向かい直すときは、通り過ぎた経由点へ戻らない（moveToKyoten。Butai.keiyutenAhead）
-- - 増援の部隊（AddSpec の zoen。#181 の PM判断 2026-10-23 00:38「補充へ帰らず、増援が将へ駆けつける」。GundanService の ZoenService が
--   足す）は、合流するまで将のもとへ走る部隊で、交戦の相手を決める対象にしない（潜んでいる伏兵部隊と同じ。将へ走るのを交戦で止めない。
--   合流する前に倒されるのは、出ている下忍の個体と、単騎で戦う相手の上忍と、秘計で）。交戦を始められないので、相手の伏兵の奇襲の
--   きっかけにもしない（#113 の PM判断 2026-10-27 17:48。FukuheiService が zoenOf で見る）。表示名は「{上忍の名前}の増援」。
--   部隊ごとの速さ（AddSpec の speed）で進め、印は setZoen で外せる（上忍が撃破されて、上忍なしの部隊として残すとき）

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Butai = require(ReplicatedStorage.Shared.Butai)
local ButaiJotai = require(ReplicatedStorage.Shared.ButaiJotai)
local Characters = require(ReplicatedStorage.Shared.Characters)
local Colors = require(ReplicatedStorage.Shared.Colors)
local Config = require(ReplicatedStorage.Shared.Config)
local Ground = require(ReplicatedStorage.Shared.Ground)
local Gun = require(ReplicatedStorage.Shared.Gun)
local Haichi = require(ReplicatedStorage.Shared.Haichi)
local KaseiJonin = require(ReplicatedStorage.Shared.KaseiJonin)
local HeitanSetsudan = require(ReplicatedStorage.Shared.HeitanSetsudan)
local Kosen = require(ReplicatedStorage.Shared.Kosen)
local KosenKumi = require(ReplicatedStorage.Shared.KosenKumi)
local KotaiNarabi = require(ReplicatedStorage.Shared.KotaiNarabi)
local Enkei = require(ReplicatedStorage.Shared.Enkei)
local Kotaisen = require(ReplicatedStorage.Shared.Kotaisen)
local KyotenJufuku = require(ReplicatedStorage.Shared.KyotenJufuku)
local Minimap = require(ReplicatedStorage.Shared.Minimap)
local Moji = require(ReplicatedStorage.Shared.Moji)
local Rakuseki = require(ReplicatedStorage.Shared.Rakuseki)
local Shiki = require(ReplicatedStorage.Shared.Shiki)
local StagePhase = require(ReplicatedStorage.Shared.StagePhase)
local Stages = require(ReplicatedStorage.Shared.Stages)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local SentoTomari = require(script.Parent.Parent.SentoTomari)
local HaichiService = require(script.Parent.HaichiService)
local MichiShohekiService = require(script.Parent.MichiShohekiService)
local StageService = require(script.Parent.StageService)

-- 段の効果で後から出す部隊（Haichi.luau の machi）で、まだ出していないもの。部隊 ID から引く
local machiOf: { [string]: { entry: Haichi.Butai, stageId: string, partySize: number } } = {}
-- 拠点ごとの、待つ部隊を出した数（位置をずらすのに使う）
local machiDashita: { [string]: number } = {}

-- 部隊を足すときの中身
export type AddSpec = {
	-- 部隊 ID。省くと Tsuika1、Tsuika2… を振る
	id: string?,
	gun: Gun.Gun,
	heisu: number,
	position: Butai.Point,
	jonin: string?,
	-- 今いる拠点
	kyoten: string?,
	-- 潜んでいる伏兵部隊として足すか
	fukuhei: boolean?,
	-- 拠点 kyoten の守備の部隊か（表示名を「{拠点の名前}の守備」にする。率いる上忍がいれば上忍の名前が先）
	shubi: boolean?,
	-- 増援の部隊なら、合流する上忍のキャラクター ID（#181。交戦の相手を決める対象にせず、表示名を「{上忍の名前}の増援」にする）
	zoen: string?,
	-- 目的地へ進む速さ（スタッド/秒）。省くと Config.luau の Butai 節の Speed
	speed: number?,
	-- 付いてくる人物の部隊なら、その人物のキャラクター ID（#159 の PM判断 2026-11-21 18:58。表示名を「{人物の名前}の隊」にし、
	-- 交戦を待つ状態（setKosenMachi）で足す。拠点の攻め手・守り手と帳簿の照合には数えない）
	goei: string?,
	-- 付いてくる人物の部隊で、人物がまだ戦場に出ていない（出番の前）か（Tsuiju.debanMaeKa。#200）。true の間は両軍総兵力に
	-- 数えない（setDebanMae で切り替える。省くと数える）
	debanMae: boolean?,
}

-- 部隊の交戦の様子（窓口の DumpKosenKotai の確認用。kosenDetail）
export type KosenDetail = {
	-- 交戦を始めたときの兵数
	kaishi: number,
	-- 交戦を始めてからの、交戦の計算で減った兵数と、個体戦で相手の個体に倒された個体の数
	shukei: number,
	kotaisen: number,
	-- 最後の計算の、出ている個体の数と、そのうち個体戦の相手を持つ数
	kotai: number,
	kirikomi: number,
}

-- 交戦の計算の損害のうち、出ている個体が受ける分を受ける関数。部隊 ID・軍・個体が受ける数・交戦の相手の部隊 ID を受け取る
export type KosenLostListener = (id: string, gun: Gun.Gun, loss: number, aite: string) -> ()

-- 部隊を外すときの残りの扱い。敗走（Haiso。兵数 0・陥落・窓口）か、返却（Henkyaku。戦闘中に潜んだまま外す伏兵部隊・増援の
-- 取り消し・窓口。伏兵の期限は #113 の PM判断 2026-10-24 で撤廃した）
export type RemoveMode = "Haiso" | "Henkyaku"

-- 部隊を外す前に呼ぶ関数。外す前の部隊と外し方を受け取る
export type RemoveHook = (butai: Butai.Butai, mode: RemoveMode) -> ()

local ButaiService = {}

-- 部隊の Attribute を置くフォルダ（ReplicatedStorage の下）の名前
ButaiService.FOLDER = "Butai"

-- 確認用の柱の大きさ（スタッド）
local MARKER_HEIGHT = 14
local MARKER_WIDTH = 6
-- 士気をこれ未満しか変えないときは複製し直さない
local SHIKI_EPSILON = 0.01

-- 足した順の部隊
local butaiList: { Butai.Butai } = {}
-- 出撃したステージの配置。拠点の中心とつながりの経由点を引く
local haichi: HaichiService.Loaded? = nil
local folder: Folder
local markerFolder: Folder? = nil
local showMarkers = false
-- 窓口で足す部隊に振る番号
local nextTsuika = 1
-- 加勢の上忍の部隊（#134）をずらして置く位置に、壁や建物が無いかを確かめる箱の大きさ（上忍の体が入る大きさ。地面の 1 上から）
local KASEI_HAKO = Vector3.new(5, 6, 5)
-- 交戦中の組と、交戦中の部隊ごとの様子（交戦の相手・端数・損害・交戦を始めたときの兵数。時刻は os.clock）
local kumiState: KosenKumi.State = KosenKumi.new()
-- 部隊の今の士気を返す関数（ShikiService が渡す）
local shikiProvider: ((Butai.Butai) -> number)? = nil
-- 部隊ごとの士気の補正が動いたら呼ぶ関数（ShikiService が渡す。士気の記録 #281。ryo は動いた量）
local shikiKirokuHook: ((Butai.Butai, string, number) -> ())? = nil
-- 部隊の交戦の押す力に掛ける支配エリアの倍率を返す関数（ShihaiAreaService が渡す）
local shihaiAreaProvider: ((Butai.Butai) -> number)? = nil
-- 部隊のいる地点が自軍の兵站切断の区域かを返す関数（ShihaiAreaService が渡す。#101）
local heitanSetsudanProvider: ((Butai.Butai) -> boolean)? = nil
-- 交戦の計算の損害を出ている個体が受けるときに呼ぶ関数（GeninKotaiService が登録する）
local kosenLostListeners: { KosenLostListener } = {}
-- 部隊 ID から、出ている下忍の個体の数と、そのうち個体戦の相手を持つ数を引く関数（GeninKotaiService が登録する）。無ければ 0
local kotaiProvider: ((butaiId: string) -> Kotaisen.Kotai)? = nil
-- 部隊 ID から、最後の間隔にその部隊が削った単騎の上忍の数を引く関数（JoninService が登録する。#102）。無ければ 0
local tankiSuProvider: ((butaiId: string) -> number)? = nil
-- 部隊 ID から、その部隊が遠くの計算で押す力を向けている壊せる物の数を引く関数（KowasemonoService が登録する。#564）。無ければ 0
local monoSuProvider: ((butaiId: string) -> number)? = nil
-- 部隊を外す前に呼ぶ関数（軍団の帳簿を使う間だけ GundanService が登録する）
local removeHook: RemoveHook? = nil
-- 部隊 ID から引く表示名。部隊を外しても残し（迎え撃ちの行き先がしばらく名前で引く）、片付けで消す。
-- 名前の符号（ButaiJotai.nameFugoOf。#392）で持ち、Attribute に書く。ログと窓口へは Moji.toku で日本語の名前にして出す
local displayNames: { [string]: string } = {}
-- 出撃したステージの拠点 ID から引く、拠点の名前の符号（Haichi.kyotenFugoOf。名前が無ければ拠点 ID）
local kyotenNames: { [string]: string } = {}
-- 部隊 ID から引く、苦戦の基準（今の交戦の相手と、その相手との交戦を始めたときの兵数）
local kijunOf: { [string]: ButaiJotai.Kijun } = {}
-- 部隊 ID から引く、最後の交戦が終わった時刻（workspace:GetServerTimeNow()）
local owariAt: { [string]: number } = {}
-- 部隊 ID から引く、迎え撃ちに向かっている相手の部隊 ID（方針の判断が setMokutekichi で渡す。伏兵部隊がきっかけの敵将を追う間は
-- 将のキャラクター ID。#113。担当の拠点へ道に沿って向かう防衛の部隊の迎え撃ちは setGeigekiAite。#102）
local geigekiOf: { [string]: string } = {}
-- 迎え撃ちに向かっている相手が部隊でないとき（将のキャラクター ID）に名前を引く関数（FukuheiService が渡す。#113）
local aiteNameProvider: ((id: string) -> string?)? = nil
-- 部隊 ID から引く、方針の判断の待つか動く理由と、判断が目指す拠点 ID（HoshinService が setRiyu で渡す。#102）
local riyuOf: { [string]: string } = {}
local mokuhyoOf: { [string]: string } = {}
-- 拠点の守備の部隊として足した部隊（AddSpec の shubi）。判断の理由が無くて目的地も無ければ、理由を Shubi にする
local shubiOf: { [string]: boolean } = {}
-- 守備の部隊として足した部隊 ID から引く、守る拠点 ID（AddSpec の kyoten）
local shubiKyotenOf: { [string]: string } = {}
-- 拠点 ID から引く、守備の部隊がとどまる位置の差し替え（setShubiIchi。無ければ拠点の中心）
local shubiIchi: { [string]: Butai.Point } = {}
-- 部隊 ID から引く、撤退で交戦と順番待ちから離れている間の終わりの時刻（os.clock）と、離れた相手の部隊 ID（#102）
type Ridatsu = {
	untilTime: number,
	aite: { [string]: boolean },
}
local ridatsuOf: { [string]: Ridatsu } = {}
-- 増援の部隊 ID から引く、合流する上忍のキャラクター ID（AddSpec の zoen。#181）
local zoenOf: { [string]: string } = {}
-- 付いてくる人物の部隊（#159）の、部隊 ID から引く人物のキャラクター ID と、交戦を待っている部隊（true の間は交戦の相手を
-- 決める対象にしない。TsuijuService が、出撃メンバーが近くにいる間だけ外す）
local goeiOf: { [string]: string } = {}
local kosenMachi: { [string]: boolean } = {}
-- 人物がまだ戦場に出ていない（出番の前の）部隊（#200。true の間は両軍総兵力に数えない。TsuijuService が人物が付いた時に外す）
local debanMae: { [string]: boolean } = {}
-- 部隊 ID から引く、兵数の下限（囲まれている人物の部隊。交戦でも個体の撃破でも、これより下へ減らさない。TsuijuService が
-- 助けられる前だけ置く。#159 の PM判断 2026-11-27 17:10 の do 2）
local heisuKagen: { [string]: number } = {}
-- 部隊 ID から引く、目的地へ進む速さ（AddSpec の speed。無ければ Butai 節の Speed）
local speedOf: { [string]: number } = {}
-- 部隊 ID から引く、出ている下忍の個体の歩く速さ（setSpeed の kotai。#682。読むのは個体を出す側 GeninKotaiService）。無い部隊は
-- 種類の速さのまま
local kotaiSpeedOf: { [string]: number } = {}
-- 部隊 ID から引く、個体の並び方（#356。KotaiNarabi.luau）と、枠の優先（その部隊の個体を先に出す数）。どちらも省ける欄で、
-- 読むのは個体を出す側（GeninKotaiService）。無い部隊は今までどおり
local narabiOf: { [string]: KotaiNarabi.Narabi } = {}
local wakuSakiOf: { [string]: number } = {}
-- 軍を受け、その軍を止める落石の岩の並びを返す関数（RakusekiService が登録する。#99）
local iwaProvider: ((gun: Gun.Gun) -> { Rakuseki.Narabi })? = nil
-- 拠点が軍 gun の相手の軍のもので、位置がその範囲の中か（KyotenService が渡す。#644）
local semekomiProvider: ((kyotenId: string, gun: Gun.Gun, position: Butai.Point) -> boolean)? = nil
-- 部隊 ID から引く、この出撃で進む一歩が岩を横切るので止めた回数（窓口の確かめ用。#99）。最後の間隔で岩の手前で止めたか
local iwaTomariOf: { [string]: number } = {}
local iwaTomattaOf: { [string]: boolean } = {}
-- 部隊 ID から引く、この出撃で間に落石の岩が来たので解いた交戦の組の数と、最後に解いた相手の部隊 ID（窓口の確かめ用。#114 の
-- PM判断 2026-10-24 15:45）
local iwaHanareOf: { [string]: number } = {}
local iwaHanareAiteOf: { [string]: string } = {}
-- 部隊 ID から引く、この出撃で間に道の障壁の壁が来たので解いた交戦の組の数と、最後に解いた相手の部隊 ID（窓口の確かめ用。#114 の
-- PM判断 2026-10-28 朝。障壁を置いたときなど）
local kabeHanareOf: { [string]: number } = {}
local kabeHanareAiteOf: { [string]: string } = {}

local kosenStartedEvent = Instance.new("BindableEvent")
-- 交戦を始めたときに、2つの部隊 ID で発火する
ButaiService.kosenStarted = kosenStartedEvent.Event
local kosenSettledEvent = Instance.new("BindableEvent")
-- 交戦が決着したときに、2つの部隊 ID と勝者（Kosen.Winner の A・B・Draw）で発火する。
-- 兵数 0 の部隊は同じ間隔のうちに消すので、受け取った時点で ButaiService.get が nil を返すことがある
ButaiService.kosenSettled = kosenSettledEvent.Event
local heisuLostEvent = Instance.new("BindableEvent")
-- 部隊の兵数が減ったときに、部隊 ID・軍・減った兵数・減ったときの部隊の位置（Butai.Point）と、下忍の個体が倒れて
-- 減ったときは倒れた位置（Butai.Point。それ以外は nil）で発火する。
-- 兵数 0 になった部隊は同じ間隔のうちに消すので、受け取った時点で ButaiService.get が nil を返すことがある
ButaiService.heisuLost = heisuLostEvent.Event

local function find(id: string): (Butai.Butai?, number?)
	for index, butai in butaiList do
		if butai.id == id then
			return butai, index
		end
	end
	return nil, nil
end

local function pointOf(position: Vector3): Butai.Point
	return { x = position.X, z = position.Z }
end

-- 拠点の中心。出撃したステージの配置に無ければ nil
function ButaiService.kyotenPosition(kyotenId: string): Butai.Point?
	local loaded = haichi
	if not loaded then
		return nil
	end
	for _, kyoten in loaded.kyoten do
		if kyoten.id == kyotenId then
			return pointOf(kyoten.cframe.Position)
		end
	end
	return nil
end

-- 出撃したステージのつながりを、経由点を Butai.Point にして返す
local function tsunagariList(): { Butai.Tsunagari }
	local result = {}
	local loaded = haichi
	if loaded then
		for _, tsunagari in loaded.tsunagari do
			local keiyuten = {}
			for _, point in tsunagari.keiyuten do
				table.insert(keiyuten, pointOf(point))
			end
			table.insert(result, { kyotenA = tsunagari.kyotenA, kyotenB = tsunagari.kyotenB, keiyuten = keiyuten })
		end
	end
	return result
end

local function updateMarker(butai: Butai.Butai)
	local container = markerFolder
	if not container then
		return
	end
	local marker = container:FindFirstChild(butai.id) :: Part?
	if not marker then
		local created = Instance.new("Part")
		created.Name = butai.id
		created.Anchored = true
		created.CanCollide = false
		created.CanTouch = false
		created.CanQuery = false
		created.CastShadow = false
		created.Material = Enum.Material.Neon
		created.Transparency = 0.3
		created.Size = Vector3.new(MARKER_WIDTH, MARKER_HEIGHT, MARKER_WIDTH)
		created.Color = Colors.Gun[butai.gun]
		local billboard = Instance.new("BillboardGui")
		billboard.Name = "Label"
		billboard.Size = UDim2.fromOffset(160, 40)
		billboard.StudsOffsetWorldSpace = Vector3.new(0, MARKER_HEIGHT / 2 + 3, 0)
		billboard.AlwaysOnTop = true
		local label = Instance.new("TextLabel")
		label.Name = "Text"
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.GothamBold
		label.TextScaled = true
		label.TextColor3 = Color3.new(1, 1, 1)
		label.TextStrokeTransparency = 0.3
		label.Parent = billboard
		billboard.Parent = created
		created.Parent = container
		marker = created
	end
	local part = marker :: Part
	local y = Ground.heightAt(butai.position.x, butai.position.z) or 0
	-- 回さずに立てる（BillboardGui の StudsOffsetWorldSpace をパーツの向きに左右されないようにする）
	part.CFrame = CFrame.new(butai.position.x, y + MARKER_HEIGHT / 2, butai.position.z)
	local label = part:FindFirstChild("Label")
	local text = label and label:FindFirstChild("Text")
	if text and text:IsA("TextLabel") then
		text.Text = `{butai.id} {butai.heisu}`
	end
end

-- 部隊の今の状態（進軍・交戦・待機）。交戦中の敵の手前で待つこと（順番待ち）は、#89 の PM判断 2026-10-22 18:41 で交戦に
-- 加わるようにしたので無い
local function jotaiOf(butai: Butai.Butai): ButaiJotai.Jotai
	return ButaiJotai.jotaiOf(KosenKumi.isKosen(kumiState, butai.id), false, butai.mokutekichi ~= nil)
end

-- 部隊の行き先の名前と、それが迎え撃つ相手の部隊か。目的地が無いか、名前の無い位置へ向かっていれば nil。
-- 迎え撃つ相手がいれば、拠点へ道に沿って向かっている間（setGeigekiAite）も相手の名前にする
local function ikisakiOf(butai: Butai.Butai): (string?, boolean)
	if not butai.mokutekichi then
		return nil, false
	end
	local target = geigekiOf[butai.id]
	if target then
		local provider = aiteNameProvider
		local name = displayNames[target] or (if provider then provider(target) else nil)
		return name or target, true
	end
	local kyoten = butai.mokutekiKyoten
	if kyoten then
		return kyotenNames[kyoten] or kyoten, false
	end
	return nil, false
end

-- 迎え撃ちに向かっている相手が部隊でないとき（伏兵部隊が追う将のキャラクター ID。#113）に、ミニマップの行き先に出す名前を引く
-- 関数を登録する（FukuheiService が渡す）
function ButaiService.setAiteNameProvider(provider: ((id: string) -> string?)?)
	aiteNameProvider = provider
end

-- 部隊の待つか動く理由（Hoshin.luau の Riyu のコード）。潜伏・方針の判断の理由・守備の順に見る。無ければ nil
local function riyuOfButai(butai: Butai.Butai): string?
	if butai.fukuhei then
		return "Senpuku"
	end
	local riyu = riyuOf[butai.id]
	if riyu then
		return riyu
	end
	if shubiOf[butai.id] and not butai.mokutekichi then
		return "Shubi"
	end
	return nil
end

-- 苦戦の基準を今の交戦の相手と兵数で決め直す。交戦が終わったら、終わった時刻を残す
local function refreshKijun(butai: Butai.Butai): ButaiJotai.Kijun?
	local before = kijunOf[butai.id]
	local kijun = ButaiJotai.updateKijun(before, KosenKumi.aiteOf(kumiState, butai.id), butai.heisu)
	kijunOf[butai.id] = kijun
	if kijun then
		owariAt[butai.id] = nil
	elseif before then
		owariAt[butai.id] = workspace:GetServerTimeNow()
	end
	return kijun
end

-- 部隊の今の状態を Attribute に書いてクライアントへ複製する。確認用の柱を出していれば動かす。
-- 潜んでいる伏兵部隊は、どちらの軍でも複製しない（置いていれば外す。#113 の PM判断 2026-10-24）
local function publish(butai: Butai.Butai)
	if butai.fukuhei then
		local hidden = folder:FindFirstChild(butai.id)
		if hidden then
			hidden:Destroy()
		end
		if showMarkers then
			updateMarker(butai)
		end
		return
	end
	local state = folder:FindFirstChild(butai.id)
	if not state then
		local created = Instance.new("Configuration")
		created.Name = butai.id
		created.Parent = folder
		state = created
	end
	local instance = state :: Instance
	instance:SetAttribute("Gun", butai.gun)
	instance:SetAttribute("Position", Vector2.new(butai.position.x, butai.position.z))
	instance:SetAttribute("Heisu", butai.heisu)
	instance:SetAttribute("Shiki", butai.shiki)
	instance:SetAttribute("Jonin", butai.jonin)
	instance:SetAttribute("Kosen", KosenKumi.aiteOf(kumiState, butai.id))
	instance:SetAttribute("Doyo", if butai.doyo then true else nil)
	-- ミニマップに出す部隊の状態
	local kijun = refreshKijun(butai)
	local jotai = jotaiOf(butai)
	local ikisaki, geigeki = ikisakiOf(butai)
	-- 進軍の向きは、次にたどる経由点（無ければ目的地）への向き
	local nextPoint = butai.keiyuten[1] or butai.mokutekichi
	local muki = if jotai == "Shingun" and nextPoint
		then math.round(Minimap.facingOf(nextPoint.x - butai.position.x, nextPoint.z - butai.position.z))
		else nil
	instance:SetAttribute("DisplayName", displayNames[butai.id] or butai.id)
	instance:SetAttribute("Jotai", jotai)
	instance:SetAttribute("Muki", muki)
	instance:SetAttribute("Ikisaki", ikisaki)
	instance:SetAttribute("Geigeki", if geigeki then true else nil)
	instance:SetAttribute("KosenHeisu", if kijun then kijun.heisu else nil)
	instance:SetAttribute(
		"Kusen",
		if ButaiJotai.isKusen(jotai, butai.heisu, if kijun then kijun.heisu else nil) then true else nil
	)
	instance:SetAttribute("KosenOwari", owariAt[butai.id])
	instance:SetAttribute("Riyu", riyuOfButai(butai))
	local mokuhyo = mokuhyoOf[butai.id]
	instance:SetAttribute("Mokuhyo", if mokuhyo then kyotenNames[mokuhyo] or mokuhyo else nil)
	if showMarkers then
		updateMarker(butai)
	end
end

local function unpublish(id: string)
	local state = folder:FindFirstChild(id)
	if state then
		state:Destroy()
	end
	local container = markerFolder
	local marker = container and container:FindFirstChild(id)
	if marker then
		marker:Destroy()
	end
end

-- 部隊を足す。同じ ID の部隊がいれば足さずに nil を返す
function ButaiService.add(spec: AddSpec): Butai.Butai?
	local id = spec.id
	if not id then
		while find(`Tsuika{nextTsuika}`) do
			nextTsuika += 1
		end
		id = `Tsuika{nextTsuika}`
		nextTsuika += 1
	end
	local butaiId = id :: string
	if find(butaiId) then
		warn(`ButaiService: 部隊 {butaiId} はすでにいる`)
		return nil
	end
	-- 道の障壁を置いている間は、範囲の中へ寄せる（伏兵部隊や守備の部隊を壁の外に作らない）
	local x, z = spec.position.x, spec.position.z
	if MichiShohekiService.isActive() then
		x, z = MichiShohekiService.clamp(x, z, 0)
	end
	local butai: Butai.Butai = {
		id = butaiId,
		gun = spec.gun,
		position = { x = x, z = z },
		heisu = math.max(math.floor(spec.heisu), 0),
		-- 士気を引く関数が無いときだけ使う値。出撃しているステージと軍の開始時の値（Shiki.shokiOf。#235）
		shiki = Shiki.shokiOf(StageService.getStage(), spec.gun),
		shikiHosei = 0,
		jonin = spec.jonin,
		mokutekichi = nil,
		keiyuten = {},
		kyoten = spec.kyoten,
		mokutekiKyoten = nil,
		fukuhei = if spec.fukuhei then true else nil,
	}
	local provider = shikiProvider
	if provider then
		butai.shiki = provider(butai)
	end
	-- 率いる上忍の名前は、上忍のデータと同じ戦場の名前（首領は部隊を率いない）
	-- 名前は名前の符号で持ち（#392）、Attribute の DisplayName・Ikisaki・Mokuhyo に書く。読む画面が今の言語の名前にする
	local joninName = if spec.jonin then Characters.senjoFugoOf(spec.jonin, spec.gun, false) else nil
	local shubiKyoten = if spec.shubi and spec.kyoten then kyotenNames[spec.kyoten] or spec.kyoten else nil
	displayNames[butaiId] = ButaiJotai.nameFugoOf(butaiId, joninName, spec.fukuhei == true, shubiKyoten)
	local zoen = spec.zoen
	if zoen then
		displayNames[butaiId] = ButaiJotai.zoenNameFugoOf(Characters.senjoFugoOf(zoen, spec.gun, false))
	end
	shubiOf[butaiId] = if spec.shubi then true else nil
	shubiKyotenOf[butaiId] = if spec.shubi then spec.kyoten else nil
	zoenOf[butaiId] = zoen
	local goei = spec.goei
	if goei then
		displayNames[butaiId] = ButaiJotai.goeiNameFugoOf(Characters.nameFugoOf(goei))
		goeiOf[butaiId] = goei
		kosenMachi[butaiId] = true
		debanMae[butaiId] = if spec.debanMae then true else nil
	end
	speedOf[butaiId] = spec.speed
	kotaiSpeedOf[butaiId] = nil
	table.insert(butaiList, butai)
	publish(butai)
	return butai
end

-- 部隊の今の士気を返す関数を登録する。部隊を進める間隔ごとに、交戦の計算の前で全部隊の士気を求め直す
function ButaiService.setShikiProvider(provider: (Butai.Butai) -> number)
	shikiProvider = provider
end

-- 部隊の交戦の押す力に掛ける支配エリアの倍率を返す関数を登録する
function ButaiService.setShihaiAreaProvider(provider: (Butai.Butai) -> number)
	shihaiAreaProvider = provider
end

-- 部隊の交戦の押す力に掛ける支配エリアの倍率。関数が無ければ 1
function ButaiService.shihaiAreaOf(butai: Butai.Butai): number
	local provider = shihaiAreaProvider
	return if provider then provider(butai) else 1
end

-- 部隊のいる地点が自軍の兵站切断の区域かを返す関数を登録する（#101）
function ButaiService.setHeitanSetsudanProvider(provider: (Butai.Butai) -> boolean)
	heitanSetsudanProvider = provider
end

-- 部隊のいる地点が自軍の兵站切断の区域か（#101 の PM判断 2026-11-04 20:49）。部隊の位置で決め、交戦の計算の押す力・個体の1撃（Kosen.Side の
-- setsudan）・進む速さ（idoSpeedOf）・個体の攻撃の間隔と歩く速さ（EnemyService.syncHeitanSetsudan）に1度ずつ使う。関数が無ければ切断でない
function ButaiService.heitanSetsudanOf(butai: Butai.Butai): boolean
	local provider = heitanSetsudanProvider
	return if provider then provider(butai) else false
end

-- 部隊が目的地へ進む速さ。部隊ごとの速さ（AddSpec の speed。無ければ Butai 節の Speed）に兵站切断の倍率を掛ける（#101）。
-- 守る人物の部隊（goei）には掛けない（本人の依頼 2026-11-24「実際の移動速度は刃が基準、結・餡音は同程度、令・紫苑は少し遅く」。
-- 伊賀2 の新しい配置の味方軍はずっと兵站切断の中にいて、2026-11-24 の Studio では部隊と歩く結・餡音が毎秒約 20、紫苑が
-- 約 18 だった。人物は自分の部隊の位置を陣にして歩くので、部隊の速さがそのまま人物の速さになる。同じステージのプレイヤーの
-- 歩く速さにも兵站切断を掛けていない）。交戦の押す力と個体の 1 撃・歩く速さは今までどおり
function ButaiService.idoSpeedOf(butai: Butai.Butai): number
	local speed = speedOf[butai.id] or Config.Butai.Speed
	if goeiOf[butai.id] ~= nil then
		return speed
	end
	return speed * HeitanSetsudan.idoOf(ButaiService.heitanSetsudanOf(butai))
end

-- 部隊 ID の交戦をやめさせる（その部隊の組をすべて外す）。相手の部隊は、ほかの組が残れば交戦を続け、残らなければ交戦して
-- いない状態に戻す
local function stopKosen(id: string)
	for _, otherId in KosenKumi.stop(kumiState, id) do
		local other = find(otherId)
		if other then
			publish(other)
		end
	end
end

-- 部隊を外す前に呼ぶ関数を登録する（nil で外す）
function ButaiService.setRemoveHook(hook: RemoveHook?)
	removeHook = hook
end

-- 部隊を外す。交戦中なら組を外す（相手の部隊は、ほかの組が残れば交戦を続ける）。mode は外し方（省くと敗走）。いなければ false
function ButaiService.remove(id: string, mode: RemoveMode?): boolean
	local butai, index = find(id)
	if not butai or not index then
		return false
	end
	local hook = removeHook
	if hook then
		-- 帳簿の失敗で、部隊を外す処理を止めない
		local ok, err = pcall(hook, butai, mode or "Haiso")
		if not ok then
			warn(`ButaiService: 部隊 {id} を外す前の関数が失敗した: {err}`)
		end
	end
	table.remove(butaiList, index)
	stopKosen(id)
	unpublish(id)
	kijunOf[id] = nil
	owariAt[id] = nil
	geigekiOf[id] = nil
	riyuOf[id] = nil
	mokuhyoOf[id] = nil
	shubiOf[id] = nil
	shubiKyotenOf[id] = nil
	ridatsuOf[id] = nil
	zoenOf[id] = nil
	goeiOf[id] = nil
	kosenMachi[id] = nil
	debanMae[id] = nil
	heisuKagen[id] = nil
	speedOf[id] = nil
	kotaiSpeedOf[id] = nil
	narabiOf[id] = nil
	wakuSakiOf[id] = nil
	-- 岩の手前で止めた回数と横切った回数は、窓口で読めるよう出撃の終わりまで残す（同じ部隊 ID で作り直す部隊は続けて数える）
	iwaTomattaOf[id] = nil
	return true
end

-- 増援の部隊が合流する上忍のキャラクター ID（#181）。増援の部隊でなければ nil
function ButaiService.zoenOf(id: string): string?
	return zoenOf[id]
end

-- 付いてくる人物の部隊（#159）なら、その人物のキャラクター ID。ほかの部隊は nil
function ButaiService.goeiOf(id: string): string?
	return goeiOf[id]
end

-- 部隊が交戦を待っているか（付いてくる人物の部隊で、出撃メンバーが近くにいない間。#159）
function ButaiService.kosenMachiOf(id: string): boolean
	return kosenMachi[id] == true
end

-- 部隊の交戦を待たせる（machi が true）か、待ちを解く。待たせると今の交戦をやめさせ、交戦の相手を決める対象・単騎の将の相手・
-- 迎え撃つ候補から外れる（兵数は交戦では減らない。個体が倒されれば減る）。部隊がいなければ false
function ButaiService.setKosenMachi(id: string, machi: boolean): boolean
	local butai = find(id)
	if not butai then
		return false
	end
	if (kosenMachi[id] == true) == machi then
		return true
	end
	kosenMachi[id] = if machi then true else nil
	if machi then
		stopKosen(id)
	end
	publish(butai)
	return true
end

-- 部隊の人物がまだ戦場に出ていない（出番の前）か（#200。付いてくる人物の部隊だけ。ほかの部隊は false）
function ButaiService.debanMaeOf(id: string): boolean
	return debanMae[id] == true
end

-- 部隊の人物が出番の前か（mae が true）を置く。true の間は、両軍総兵力に数えない（GundanService.sotoHei）。部隊がいなければ false
function ButaiService.setDebanMae(id: string, mae: boolean): boolean
	if not find(id) then
		return false
	end
	debanMae[id] = if mae then true else nil
	return true
end

-- 部隊の兵数の下限を置く（nil・0 以下で外す）。置いている間は、交戦の損害でも changeHeisu でも下限より下へ減らない
-- （Butai.kagenDeTomeru。増やしはしない）。部隊がいなければ false
function ButaiService.setHeisuKagen(id: string, kagen: number?): boolean
	local butai = find(id)
	if not butai then
		return false
	end
	local atai = if kagen and kagen > 0 then kagen else nil
	if heisuKagen[id] ~= atai then
		heisuKagen[id] = atai
		publish(butai)
	end
	return true
end

-- 部隊の進む速さ（スタッド/秒）を差し替える。nil で Butai 節の Speed に戻す。kotai を渡すと、出ている下忍の個体の歩く速さも
-- その値にする（省くと種類の速さに戻す。#682。GeninKotaiService が出し入れの間隔ごとに当てる）。部隊がいなければ false
function ButaiService.setSpeed(id: string, speed: number?, kotai: number?): boolean
	if not find(id) then
		return false
	end
	speedOf[id] = speed
	kotaiSpeedOf[id] = kotai
	return true
end

-- 部隊の出ている下忍の個体の歩く速さ（setSpeed の kotai）。差し替えていない部隊は nil（種類の速さのまま）
function ButaiService.kotaiSpeedOf(id: string): number?
	return kotaiSpeedOf[id]
end

-- 部隊の差し替えた進む速さ（setSpeed。窓口用）。差し替えていない部隊は nil（Butai 節の Speed のまま）
function ButaiService.hayasaOf(id: string): number?
	return speedOf[id]
end

-- 部隊の個体の並び方（#356。KotaiNarabi.luau の輪など）。欄の無い部隊は nil
function ButaiService.narabiOf(id: string): KotaiNarabi.Narabi?
	return narabiOf[id]
end

-- 部隊の個体の並び方を付ける（narabi が nil で外す）。付けている間、個体を出す側（GeninKotaiService）は、その部隊の個体を
-- 並び方の席から先に出し、戦う相手がいない個体を席へ戻す。部隊のデータ（位置・兵数・交戦）は変えない。部隊がいなければ false
function ButaiService.setNarabi(id: string, narabi: KotaiNarabi.Narabi?): boolean
	if not find(id) then
		return false
	end
	narabiOf[id] = narabi
	return true
end

-- 部隊の枠の優先（その部隊の個体を先に出す数。#356。GeninKotai.luau の「先に出す数」）。欄の無い部隊は nil
function ButaiService.wakuSakiOf(id: string): number?
	return wakuSakiOf[id]
end

-- 部隊の枠の優先を付ける（kazu が nil・1 より小さい数で外す）。個体の上限・まとまりの枠・味方軍の割合は変えず、その部隊の
-- 目標と出す順を、この数まで先にする。部隊がいなければ false
function ButaiService.setWakuSaki(id: string, kazu: number?): boolean
	if not find(id) then
		return false
	end
	wakuSakiOf[id] = if kazu and kazu >= 1 then math.floor(kazu) else nil
	return true
end

-- 増援の部隊の印を外す（joninId が nil）か付け直す（上忍が撃破されて、合流する前の増援を上忍なしの部隊として残すとき。#181）。
-- 外すと交戦の相手を決める対象に戻り、速さも Butai 節の Speed に戻す（表示名は変えない）。部隊がいなければ false
function ButaiService.setZoen(id: string, joninId: string?): boolean
	local butai = find(id)
	if not butai then
		return false
	end
	zoenOf[id] = joninId
	if not joninId then
		speedOf[id] = nil
		kotaiSpeedOf[id] = nil
	end
	publish(butai)
	return true
end

-- 交戦の最初の相手の部隊 ID（相手がいくつもあれば、組を始めた順で一番前）。交戦していなければ nil
function ButaiService.aiteOf(id: string): string?
	return KosenKumi.aiteOf(kumiState, id)
end

-- 交戦の相手の部隊 ID（組を始めた順の写し）。交戦していなければ空（#89 の PM判断 2026-10-22 18:41。相手は同時にいくつもある）
function ButaiService.aiteListOf(id: string): { string }
	return KosenKumi.aiteListOf(kumiState, id)
end

-- 交戦中の組（部隊 ID の組を始めた順の写し。窓口の確認用）
function ButaiService.kumiList(): { Kosen.Pair }
	local list: { Kosen.Pair } = {}
	for _, kumi in kumiState.kumi do
		table.insert(list, { a = kumi.a, b = kumi.b })
	end
	return list
end

-- 部隊の表示名の符号（ButaiJotai.nameFugoOf。Attribute に書く値。#392）。足したことの無い部隊 ID なら nil
function ButaiService.displayNameOf(id: string): string?
	return displayNames[id]
end

-- 部隊の表示名（日本語。ログと窓口の返り値に使う）。足したことの無い部隊 ID なら nil
function ButaiService.displayNameJaOf(id: string): string?
	return Moji.tokuMoshi(displayNames[id], Moji.KITEI)
end

-- 部隊の今の交戦で、交戦を始めてからの交戦の損害（交戦の計算で減った兵数と、個体戦で相手の個体に倒された個体の数）の合計。
-- 相手がいくつもあっても部隊ごとに1つ（相手が加わる・外れるときは数え直さない）。交戦していなければ nil
function ButaiService.kosenLoss(id: string): number?
	local sento = kumiState.sento[id]
	if not sento then
		return nil
	end
	return sento.loss + sento.kotaiLoss
end

-- 部隊の今の交戦の様子（窓口の確認用）。交戦していなければ nil
function ButaiService.kosenDetail(id: string): KosenDetail?
	local sento = kumiState.sento[id]
	if not sento then
		return nil
	end
	return {
		kaishi = sento.kaishi,
		shukei = sento.loss,
		kotaisen = sento.kotaiLoss,
		kotai = sento.kotai.deteiru,
		kirikomi = sento.kotai.kirikomi,
	}
end

-- 交戦中の部隊の個体が、個体戦で相手の個体に倒されたことを、交戦の損害に数える（兵数は changeHeisu で減らし済み。
-- GeninKotaiService が呼ぶ）。交戦していなければ false
function ButaiService.noteKotaisen(id: string): boolean
	local sento = kumiState.sento[id]
	if not sento then
		return false
	end
	sento.kotaiLoss += 1
	return true
end

-- 交戦中の部隊へ戻した個体が受けていたダメージの割合（0〜1）を、交戦の計算の端数に足す（出ていない兵へ体力の減りを
-- 引き継ぐ。GeninKotaiService が個体を部隊へ戻すときに呼ぶ。端数は部隊ごとに1つ）。交戦していなければ false
function ButaiService.addKosenFraction(id: string, amount: number): boolean
	local sento = kumiState.sento[id]
	if not sento or amount <= 0 then
		return false
	end
	sento.fraction += amount
	return true
end

-- 部隊 ID から、出ている下忍の個体の数と、そのうち個体戦の相手を持つ数を引く関数を登録する。交戦の計算は、個体戦の相手を
-- 持つ個体を入れない
function ButaiService.setKotaiProvider(provider: (butaiId: string) -> Kotaisen.Kotai)
	kotaiProvider = provider
end

-- 部隊 ID から、最後の間隔にその部隊が削った単騎の上忍の数（単騎の戦いでその部隊を選んだ上忍と、伏兵の追撃で加勢した将）を
-- 引く関数を登録する（JoninService が登録する）。交戦の計算は、押す力のうち将へ向けた分を除いて相手の部隊へ向ける（#102 の
-- PM判断 2026-10-28 11:45。Kosen.Side の tankiSu）
function ButaiService.setTankiSuProvider(provider: (butaiId: string) -> number)
	tankiSuProvider = provider
end

-- 部隊 ID から、その部隊が遠くの計算で押す力を向けている壊せる物（兵器・灯・罠の置物）の数を引く関数を登録する
-- （KowasemonoService が登録する。#564）。交戦の計算は、押す力を相手の部隊・将・物の数で等しく分ける（物も将と同じ 1 つに数える）
function ButaiService.setMonoSuProvider(provider: ((butaiId: string) -> number)?)
	monoSuProvider = provider
end

-- 交戦の計算の損害を、出ていない兵で受けきれずに出ている個体が受けるときに呼ぶ関数を登録する。部隊 ID・軍・個体が受ける数・
-- 交戦の最初の相手の部隊 ID（計算の前の）を受け取る。個体の撃破・秘計・changeHeisu の減少では呼ばない。決着した交戦の最後の
-- 損害でも呼ぶ（相手が1つも残らなければ aiteOf は nil で、兵数 0 の部隊もまだ消していない）。
-- BindableEvent ではなく兵数を減らした同じ処理の中で呼ぶ。知らせが後の再開に回ると、その間に個体の出し入れが、減った兵数と
-- まだ倒れていない個体の数を比べて、多い分の個体を部隊へ戻してしまうため
function ButaiService.addKosenLostListener(listener: KosenLostListener)
	table.insert(kosenLostListeners, listener)
end

function ButaiService.get(id: string): Butai.Butai?
	return (find(id))
end

-- 足した順の部隊の一覧（表は写し。部隊の表はそのもの）
function ButaiService.list(): { Butai.Butai }
	return table.clone(butaiList)
end

-- 兵数が減ったことを知らせる。shibo は下忍の個体が倒れた位置（個体の撃破で減ったときだけ）、dedokoro は減少の出どころ
-- （#102。拠点の耐久の重なりの記録と比較に KyotenService が使う。添えなければそのほか）
local function notifyLost(butai: Butai.Butai, loss: number, shibo: Butai.Point?, dedokoro: KyotenJufuku.Dedokoro?)
	if loss > 0 then
		heisuLostEvent:Fire(butai.id, butai.gun, loss, { x = butai.position.x, z = butai.position.z }, shibo, dedokoro)
	end
end

-- 交戦の損害で兵数が減ったことを、登録した関数に知らせる。1つの関数の失敗で、ほかの関数と交戦の処理を止めない
local function notifyKosenLost(butai: Butai.Butai, loss: number, aite: string)
	if loss <= 0 then
		return
	end
	for _, listener in kosenLostListeners do
		local ok, err = pcall(listener, butai.id, butai.gun, loss, aite)
		if not ok then
			warn(`ButaiService: 部隊 {butai.id} の交戦の損害を知らせられなかった: {err}`)
		end
	end
end

-- 兵数を delta だけ増減する。増減した後の兵数を返す。部隊がいなければ nil。減ったら heisuLost で知らせる。
-- silent なら heisuLost で知らせない（拠点の耐久に数えない。爆破罠の爆発）。
-- shibo は下忍の個体が倒れて減ったときの倒れた位置（GeninKotaiService が渡す）。heisuLost に添え、拠点の耐久を倒れた位置で
-- 数えさせる（#134）。渡さなければ部隊の位置だけ（個体の出ていない分を減らす秘計など）。dedokoro は減少の出どころ（#102。
-- heisuLost に添える。個体の撃破は GeninKotaiService、単騎の将とのデータの戦いは JoninService が渡す）
function ButaiService.changeHeisu(
	id: string,
	delta: number,
	silent: boolean?,
	shibo: Butai.Point?,
	dedokoro: KyotenJufuku.Dedokoro?
): number?
	local butai = find(id)
	if not butai then
		return nil
	end
	local before = butai.heisu
	local heisu = Butai.kagenDeTomeru(before, Butai.changeHeisu(butai, delta), heisuKagen[id])
	butai.heisu = heisu
	publish(butai)
	if not silent then
		notifyLost(butai, before - heisu, shibo, dedokoro)
	end
	return heisu
end

-- 率いる上忍を失わせる。部隊は残し、士気だけを Config.luau の Butai 節の JoninGekihaShiki 下げる（実際に下がる量は、部隊の軍の
-- 倍率を掛けたもの。Butai.lowerShiki。#233）。shikiUgokasu が false（名前の無い役の将。Shiki.gekihaUgokasuKa。#551）なら
-- 士気は下げず、上忍を外すだけ。部隊がいなければ false
function ButaiService.loseJonin(id: string, shikiUgokasu: boolean?): boolean
	local butai = find(id)
	if not butai then
		return false
	end
	if shikiUgokasu == false then
		Butai.loseJonin(butai, 0)
		publish(butai)
		return true
	end
	local mae = butai.shikiHosei
	Butai.loseJonin(butai, Config.Butai.JoninGekihaShiki)
	if shikiKirokuHook then
		shikiKirokuHook(butai, "JoninUshinau", butai.shikiHosei - mae)
	end
	publish(butai)
	return true
end

-- 士気を amount だけずっと下げる（奇襲されたときなど。実際に下がる量は、部隊の軍の倍率を掛けたもの。Butai.lowerShiki。#233）。
-- 部隊がいなければ false。kind は士気の記録（#281）の種類（省くと "LowerShiki"）
-- 部隊ごとの士気の補正が動いたら呼ぶ関数を渡す（ShikiService。#281）
function ButaiService.setShikiKirokuHook(hook: (Butai.Butai, string, number) -> ())
	shikiKirokuHook = hook
end

function ButaiService.lowerShiki(id: string, amount: number, kind: string?): boolean
	local butai = find(id)
	if not butai then
		return false
	end
	local ryo = Butai.lowerShiki(butai, amount)
	if shikiKirokuHook then
		shikiKirokuHook(butai, kind or "LowerShiki", -ryo)
	end
	publish(butai)
	return true
end

-- 大喝で動揺させる（amount だけ士気を下げる。実際に下がる量は、部隊の軍の倍率を掛けたもの。Butai.setDoyo。#233）か、動揺を解く
-- （nil を渡す）。士気はすぐ求め直す。部隊がいなければ false
function ButaiService.setDoyo(id: string, amount: number?): boolean
	local butai = find(id)
	if not butai then
		return false
	end
	local mae = butai.doyo or 0
	Butai.setDoyo(butai, amount)
	if shikiKirokuHook then
		shikiKirokuHook(butai, "Doyo", mae - (butai.doyo or 0))
	end
	local provider = shikiProvider
	if provider then
		butai.shiki = provider(butai)
	end
	publish(butai)
	return true
end

-- 潜んでいる伏兵部隊を姿を現した部隊にし、交戦の相手を決める対象に戻す。部隊がいないか、潜んでいなければ false
function ButaiService.reveal(id: string): boolean
	local butai = find(id)
	if not butai or not butai.fukuhei then
		return false
	end
	butai.fukuhei = nil
	publish(butai)
	return true
end

-- 道の障壁を置いている間、部隊の目的地と経由点を、今の位置から通れる範囲の中だけを通る道筋に直す（MichiShohekiService.route）。
-- 置いていなければそのまま返す。ukai が true なら、部隊の軍を止める落石の岩にかかる区間を迂回路に替える（#334）
local function michiOf(
	butai: Butai.Butai,
	mokutekichi: Butai.Point?,
	keiyuten: { Butai.Point }?,
	ukai: boolean?
): (Butai.Point?, { Butai.Point }?)
	if not mokutekichi or not MichiShohekiService.isActive() then
		return mokutekichi, keiyuten
	end
	local points = table.clone(keiyuten or {})
	table.insert(points, mokutekichi)
	local route = MichiShohekiService.route(butai.position.x, butai.position.z, points, if ukai then butai.gun else nil)
	local last = table.remove(route)
	if not last then
		return mokutekichi, keiyuten
	end
	return last, route
end

-- 目的地を差し替える。mokutekichi を nil にすると、その場で止まる。aite は迎え撃ちに向かう相手の部隊 ID
-- （ミニマップの行き先に出す）。ukai が true なら、道の障壁を置いている間、部隊の軍を止める落石の岩にかかる道筋を、岩の
-- 並びを除いた迂回路に替える（#334。省くと今までどおり、岩の手前で止まる道筋のまま）。部隊がいなければ false
function ButaiService.setMokutekichi(
	id: string,
	mokutekichi: Butai.Point?,
	keiyuten: { Butai.Point }?,
	kyoten: string?,
	aite: string?,
	ukai: boolean?
): boolean
	local butai = find(id)
	if not butai then
		return false
	end
	local michiMokutekichi, michiKeiyuten = michiOf(butai, mokutekichi, keiyuten, ukai)
	Butai.setMokutekichi(butai, michiMokutekichi, michiKeiyuten, kyoten)
	geigekiOf[id] = if mokutekichi then aite else nil
	publish(butai)
	return true
end

-- 拠点へ向かわせる。今いる拠点とつながりで結ばれていれば道の経由点をたどり、結ばれていなければまっすぐ向かう。
-- 道の途中から向かい直すときは、通り過ぎた経由点へ戻らずに、今の位置より先の経由点からたどる（Butai.keiyutenAhead。#99。
-- 戻ると、後ろに落とされた落石の岩を横切る）。michizoi を渡すと、その経由点をたどる（道に沿って進む隊。今いる道の途中から先。
-- Butai.michizoiOf。#682）。部隊がいないか、拠点が出撃したステージの配置に無ければ false
function ButaiService.moveToKyoten(id: string, kyotenId: string, michizoi: { Butai.Point }?): boolean
	local butai = find(id)
	local target = ButaiService.kyotenPosition(kyotenId)
	if not butai or not target then
		return false
	end
	-- 守る拠点の守備の部隊は、とどまる位置を差し替えていればその位置へ向かう（#134）
	local ichi = if shubiKyotenOf[id] == kyotenId then shubiIchi[kyotenId] else nil
	if ichi then
		target = { x = ichi.x, z = ichi.z }
	end
	local keiyuten = michizoi
		or (if butai.kyoten then Butai.keiyutenBetween(tsunagariList(), butai.kyoten, kyotenId) else nil)
	local start = if butai.kyoten and not michizoi then ButaiService.kyotenPosition(butai.kyoten) else nil
	if keiyuten and #keiyuten > 0 and start then
		keiyuten = Butai.keiyutenAhead(start, keiyuten, target, butai.position)
	end
	local michiTarget, michiKeiyuten = michiOf(butai, target, keiyuten or {})
	Butai.setMokutekichi(butai, michiTarget, michiKeiyuten or {}, kyotenId)
	geigekiOf[id] = nil
	publish(butai)
	return true
end

-- 拠点へ向かわせた部隊の、ミニマップの行き先に出す迎え撃つ相手の部隊 aite を書いて複製する（nil で外す。目的地を差し替えるか
-- 拠点へ向かわせ直すと外れる）。担当の拠点から離れた防衛の部隊が、担当の拠点へ道に沿って向かう迎え撃ちの間（#102 の PM判断
-- 2026-10-28 09:45 の3）に、行き先を拠点でなく相手の部隊の名前にする（「迎撃 → {相手}」。増援を待つ防衛の上忍と同じ）。
-- 部隊がいなければ false
function ButaiService.setGeigekiAite(id: string, aite: string?): boolean
	local butai = find(id)
	if not butai then
		return false
	end
	if geigekiOf[id] ~= aite then
		geigekiOf[id] = aite
		publish(butai)
	end
	return true
end

-- 方針の判断の待つか動く理由（Hoshin.luau の Riyu のコード）と、判断が目指す拠点 ID（無ければ nil）を書いて複製する。
-- nil で外す。部隊がいなければ false
function ButaiService.setRiyu(id: string, riyu: string?, mokuhyo: string?): boolean
	local butai = find(id)
	if not butai then
		return false
	end
	if riyuOf[id] ~= riyu or mokuhyoOf[id] ~= mokuhyo then
		riyuOf[id] = riyu
		mokuhyoOf[id] = mokuhyo
		publish(butai)
	end
	return true
end

-- 部隊 id が aite の部隊と seconds 秒、交戦を始めないようにする（前の離れた相手は aite に置き換える）
local function setRidatsu(id: string, seconds: number, aite: { string })
	local set: { [string]: boolean } = {}
	for _, aiteId in aite do
		set[aiteId] = true
	end
	ridatsuOf[id] = { untilTime = os.clock() + seconds, aite = set }
end

-- 撤退する部隊を、交戦から離す（#102）。今の交戦をやめさせ（その部隊の組をすべて外す。相手は、ほかの組が残れば交戦を続け、
-- 残らなければ交戦していない状態に戻す）、aite の部隊とは seconds 秒、交戦を始めない（その間は目的地へ進む）。
-- ほかの相手とはふだんどおり交戦する。
-- 兵数・体力は変えない。部隊がいなければ false
function ButaiService.ridatsu(id: string, seconds: number, aite: { string }): boolean
	local butai = find(id)
	if not butai then
		return false
	end
	stopKosen(id)
	setRidatsu(id, seconds, aite)
	publish(butai)
	return true
end

-- 撤退か突破で動く間、離れた相手 aite とは、今から seconds 秒は交戦を始めないままにする（#102 の
-- PM判断 2026-10-21 19:51。HoshinService が判断ごとに延ばし、元の交戦の相手に捕まり直さない）。ridatsu と違い、今の交戦は
-- やめさせない（帰り道を塞ぐ前の相手との交戦は続ける）。兵数・体力は変えない。部隊がいなければ false
function ButaiService.keepRidatsu(id: string, seconds: number, aite: { string }): boolean
	if not find(id) then
		return false
	end
	setRidatsu(id, seconds, aite)
	return true
end

-- 交戦から離れている残りの秒数。離れていなければ nil
function ButaiService.ridatsuRemaining(id: string): number?
	local ridatsu = ridatsuOf[id]
	if not ridatsu then
		return nil
	end
	local remaining = ridatsu.untilTime - os.clock()
	return if remaining > 0 then remaining else nil
end

-- 部隊を拠点の中心へ移し、その拠点に着いたことにする（目的地を外し、交戦をやめさせる。確認用の窓口が使う）。
-- 部隊がいないか、拠点が出撃したステージの配置に無ければ false
function ButaiService.placeAt(id: string, kyotenId: string): boolean
	local center = ButaiService.kyotenPosition(kyotenId)
	return center ~= nil and ButaiService.utsusu(id, center, kyotenId)
end

-- 部隊を point へ移し、拠点 kyotenId に着いたことにする（交戦をやめさせ、目的地を外す。橋が落ちた時に、岸の
-- 隊を陣へ移すのに使う。#666）。部隊がいなければ false
function ButaiService.utsusu(id: string, point: Butai.Point, kyotenId: string): boolean
	local butai = find(id)
	if not butai then
		return false
	end
	stopKosen(id)
	ridatsuOf[id] = nil
	butai.position = { x = point.x, z = point.z }
	butai.kyoten = kyotenId
	Butai.setMokutekichi(butai, nil)
	geigekiOf[id] = nil
	publish(butai)
	return true
end

-- 部隊が最後に着いた拠点を kyotenId に替える（位置・交戦・目的地は変えない。橋が落ちて、川の向こうの拠点を覚えている部隊の
-- 直し。#666）。部隊がいなければ false
function ButaiService.setKyoten(id: string, kyotenId: string): boolean
	local butai = find(id)
	if not butai then
		return false
	end
	butai.kyoten = kyotenId
	publish(butai)
	return true
end

-- 拠点 kyotenId の守備の部隊がとどまる位置を point に差し替える（nil で外し、拠点の中心に戻す。#134 の比較）。
-- その拠点に着いてとどまっている守備の部隊（交戦・目的地の無いもの）は、データの位置をすぐ移す
-- （出ている下忍の個体は、部隊の位置の周りの自分の位置へ歩いて移る）。移した部隊 ID を返す。拠点が配置に無ければ空
function ButaiService.setShubiIchi(kyotenId: string, point: Butai.Point?): { string }
	local center = ButaiService.kyotenPosition(kyotenId)
	if not center then
		return {}
	end
	shubiIchi[kyotenId] = if point then { x = point.x, z = point.z } else nil
	local target = point or center
	local moved: { string } = {}
	for _, butai in butaiList do
		local staying = butai.kyoten == kyotenId
			and not butai.mokutekichi
			and not KosenKumi.isKosen(kumiState, butai.id)
			and not butai.fukuhei
		if shubiKyotenOf[butai.id] == kyotenId and staying then
			butai.position = { x = target.x, z = target.z }
			publish(butai)
			table.insert(moved, butai.id)
		end
	end
	return moved
end

-- 拠点の守備の部隊として足した部隊（AddSpec の shubi）が守る拠点 ID。守備の部隊でなければ nil
function ButaiService.shubiKyotenOf(id: string): string?
	return shubiKyotenOf[id]
end

-- 将のいない守備の部隊を別の拠点へ向かわせた時に、表示名を行き先の守備（「中の砦の守備」）に替える（#707）。守る拠点の印
-- （shubiKyotenOf）は替えない。将のいる部隊と、守備でない部隊には何もしない
function ButaiService.setShubiNoNa(id: string, kyotenId: string)
	local butai = ButaiService.get(id)
	if not butai or butai.jonin or not shubiKyotenOf[id] then
		return
	end
	displayNames[id] = ButaiJotai.nameFugoOf(id, nil, false, kyotenNames[kyotenId] or kyotenId)
	publish(butai)
end

-- 拠点 kyotenId の守備の部隊がとどまる位置の差し替え。差し替えていなければ nil
function ButaiService.shubiIchiOf(kyotenId: string): Butai.Point?
	local ichi = shubiIchi[kyotenId]
	return if ichi then { x = ichi.x, z = ichi.z } else nil
end

-- 部隊をすべて片付ける
local function clear()
	table.clear(butaiList)
	KosenKumi.clear(kumiState)
	table.clear(displayNames)
	table.clear(kyotenNames)
	table.clear(kijunOf)
	table.clear(owariAt)
	table.clear(geigekiOf)
	table.clear(riyuOf)
	table.clear(mokuhyoOf)
	table.clear(shubiOf)
	table.clear(shubiKyotenOf)
	table.clear(shubiIchi)
	table.clear(ridatsuOf)
	table.clear(zoenOf)
	table.clear(goeiOf)
	table.clear(kosenMachi)
	table.clear(debanMae)
	table.clear(speedOf)
	table.clear(kotaiSpeedOf)
	table.clear(narabiOf)
	table.clear(wakuSakiOf)
	table.clear(iwaTomariOf)
	table.clear(iwaTomattaOf)
	table.clear(iwaHanareOf)
	table.clear(iwaHanareAiteOf)
	table.clear(kabeHanareOf)
	table.clear(kabeHanareAiteOf)
	folder:ClearAllChildren()
	local container = markerFolder
	if container then
		container:ClearAllChildren()
	end
	haichi = nil
	nextTsuika = 1
end

-- 加勢の上忍の部隊（#134）を置く位置。拠点に先に将がいなければ拠点の中心 center。いれば、体が重ならないよう中心からずらした
-- 位置のうち、真下に地面があり、体の入る箱に当たり判定のある部品（壁・建物）が無く、先に置いた加勢の部隊 oita から離れた
-- 最初の位置（KaseiJonin.ichiOf）。どこも駄目なら中心。体を出すときは、今までどおり JoninKotaiService が通れる範囲と地面へ寄せる
-- 同じ拠点から始まる将の率いる部隊の 2 隊目から（#196。KaseiJonin.motoNarabiOf）も、同じ決まりでずらして置く
local function kaseiIchiOf(
	loaded: HaichiService.Loaded,
	butaiId: string,
	kyotenId: string,
	narabi: number,
	center: Butai.Point,
	oita: { Butai.Point }
): Butai.Point
	local sizeX, sizeZ = 0, 0
	for _, kyoten in loaded.kyoten do
		if kyoten.id == kyotenId then
			sizeX, sizeZ = kyoten.size.X, kyoten.size.Z
			break
		end
	end
	local hanare = Config.KaseiJonin.Zure / 2
	local position, erabi = KaseiJonin.ichiOf(center, sizeX, sizeZ, narabi, function(point: KaseiJonin.Point): boolean
		for _, other in oita do
			if Butai.distance(other, point) < hanare then
				return false
			end
		end
		local height = if Ground.hasGroundAt(point.x, point.z) then Ground.heightAt(point.x, point.z) else nil
		if not height then
			return false
		end
		return Ground.isClear(CFrame.new(point.x, height + KASEI_HAKO.Y / 2 + 1, point.z), KASEI_HAKO)
	end)
	if narabi > 0 and erabi == 0 then
		warn(
			`ButaiService: 将の率いる部隊 {butaiId} を拠点 {kyotenId} の中心からずらして置ける所が無いので、中心に置く`
		)
	end
	return position
end

-- 待っている部隊 id（Haichi.luau の machi。#159 の PM判断 2026-11-20）を、配置の拠点に出す。待っていなければ nil。
-- 同じ拠点に続けて出す部隊が重ならないよう、出すたびに中心から少しずらす。出る場所のずれ（配置の deruZure。#244 の PM判断
-- 2026-12-03 20:15）のある部隊は、拠点の中心からそのずれの場所に出す（続けて出す部隊のずらしは掛けず、数にも入れない）。
-- ichi（ワールドの位置）を渡すと、拠点の中心でなくその場所に出す（#339 の窮地の伏兵。囲む将のそばに出す。ずらしは掛けず、
-- 数にも入れない。所属の拠点は配置のまま）
function ButaiService.dasuMachi(id: string, ichi: Butai.Point?): Butai.Butai?
	local machi = machiOf[id]
	if not machi then
		return nil
	end
	local entry = machi.entry
	local center = ButaiService.kyotenPosition(entry.kyoten)
	local heisu = Haichi.heisuOf(machi.stageId, entry.id, machi.partySize)
	if not center or not heisu or heisu <= 0 then
		warn(`ButaiService: 待つ部隊 {id} の拠点 {entry.kyoten} の目印か兵数が無いので出さない`)
		return nil
	end
	local zure = Config.Dankai.ShutsugenZure
	local bango = machiDashita[entry.kyoten] or 0
	local deruZure = entry.deruZure
	-- 0 番は中心、1 番からは東西へ交互に zure ずつ
	local dx = if bango == 0 then 0 else (if bango % 2 == 1 then 1 else -1) * math.ceil(bango / 2) * zure
	local position = if ichi
		then { x = ichi.x, z = ichi.z }
		elseif deruZure then { x = center.x + deruZure.x, z = center.z + deruZure.z }
		else { x = center.x + dx, z = center.z }
	local butai = ButaiService.add({
		id = entry.id,
		gun = entry.gun,
		heisu = heisu,
		position = position,
		jonin = entry.jonin,
		kyoten = entry.kyoten,
		shubi = entry.hoshin == "Boei",
	})
	-- 足せたときだけ、待ちから外す（足せなければ、次にもう 1 度出せる）
	if butai then
		machiOf[id] = nil
		if not deruZure and not ichi then
			machiDashita[entry.kyoten] = bango + 1
		end
	end
	return butai
end

-- まだ出していない待つ部隊の ID（順は決めない）
function ButaiService.machiList(): { string }
	local result = {}
	for id in machiOf do
		table.insert(result, id)
	end
	table.sort(result)
	return result
end

-- 出撃したステージの配置から部隊を作る。配置の構成が無いステージでは作らない
local function onStarted(info: StageService.StartInfo)
	clear()
	table.clear(machiOf)
	table.clear(machiDashita)
	local definition = Haichi.get(info.stageId)
	if not definition then
		return
	end
	-- 部隊の並びに、出撃したときの人数ぶんの加勢の上忍の部隊を足す（#134。KaseiJonin.luau）
	local loaded = HaichiService.load(info.stageId, info.partySize, info.kawari)
	if not loaded then
		return
	end
	haichi = loaded
	for _, kyoten in definition.kyoten do
		kyotenNames[kyoten.id] = Haichi.kyotenFugoOf(kyoten)
	end
	local kaseiOf: { [string]: KaseiJonin.Hensei } = {}
	for _, hensei in KaseiJonin.henseiOfStage(info.stageId, info.partySize) do
		kaseiOf[hensei.butai.id] = hensei
	end
	local kaseiIchi: { Butai.Point } = {}
	-- 同じ拠点から始まる将の率いる部隊は、2 隊目から拠点の中心からずらして置く（#196。率いる将の体が同じ点に重なって出ない）
	local motoNarabi = KaseiJonin.motoNarabiOf(definition, Stages.get(info.stageId))
	for _, entry in loaded.butai do
		-- 段の効果で後から出す部隊（Haichi.luau の machi。#159）は、出るまで作らない（dasuMachi）
		if entry.machi then
			machiOf[entry.id] = { entry = entry, stageId = info.stageId, partySize = info.partySize }
			continue
		end
		local position = ButaiService.kyotenPosition(entry.kyoten)
		if not position then
			warn(
				`ButaiService: 部隊 {entry.id} の開始時の拠点 {entry.kyoten} の目印が無いので出さない`
			)
			continue
		end
		local kasei = kaseiOf[entry.id]
		local narabi = if kasei then kasei.narabi else motoNarabi[entry.id]
		-- 持ち場のずれのある部隊（配置の mochiba と deruZure。#367）は、拠点の中心でなく持ち場から始める（待つ部隊の出る場所と
		-- 同じ決め方。dasuMachi。同じ拠点の並びのずらしは掛けない）
		local mochibaZure = entry.deruZure
		if mochibaZure then
			position = { x = position.x + mochibaZure.x, z = position.z + mochibaZure.z }
		elseif kasei or (narabi and narabi > 0) then
			position = kaseiIchiOf(loaded, entry.id, entry.kyoten, narabi or 0, position, kaseiIchi)
			table.insert(kaseiIchi, position)
		end
		local heisu = Haichi.heisuOf(info.stageId, entry.id, info.partySize)
		if not heisu or heisu <= 0 then
			warn(`ButaiService: 部隊 {entry.id} の兵数が Config.Butai.Heisu に無いので出さない`)
			continue
		end
		ButaiService.add({
			id = entry.id,
			gun = entry.gun,
			heisu = heisu,
			position = position,
			jonin = entry.jonin,
			kyoten = entry.kyoten,
			-- 方針が防衛の部隊は、始まる拠点の守備の部隊として名付ける
			shubi = entry.hoshin == "Boei",
		})
	end
end

-- 部隊が最後の間隔に削った単騎の上忍の数（関数が無いか、失敗したら 0。#102）
local function tankiSuOf(id: string): number
	local provider = tankiSuProvider
	if provider then
		local ok, result = pcall(provider, id)
		if ok then
			return result
		end
	end
	return 0
end

-- 部隊が遠くの計算で押す力を向けている壊せる物の数（関数が無いか、失敗したら 0。#564）
function ButaiService.monoSuOf(id: string): number
	local provider = monoSuProvider
	if provider then
		local ok, result = pcall(provider, id)
		if ok and type(result) == "number" then
			return result
		end
	end
	return 0
end

-- 部隊が最後の間隔に削った単騎の上忍の数（#102。KowasemonoService が、押す力のうち物へ向ける割合を決めるのに使う。#564）
function ButaiService.tankiSuOf(id: string): number
	return tankiSuOf(id)
end

-- 交戦の計算に渡す部隊の片側の様子。軍の強さは交戦の計算の倍率（Kosen 節の GunStrength。味方軍 0.9）で、近くで斬り合う
-- 個体どうしの1撃の倍率（Zensen 節の GunStrength。GeninKotaiService）とは別。tankiSu は、押す力のうち単騎の上忍へ向けた分を
-- 除くための、その部隊が削った将の数（#102）に、遠くの計算で押す力を向けている壊せる物の数を足したもの（#564。物も 1 つに数える）
local function sideOf(butai: Butai.Butai, fraction: number): Kosen.Side
	return {
		heisu = butai.heisu,
		fraction = fraction,
		shiki = butai.shiki,
		strength = Config.Kosen.GunStrength[butai.gun],
		shihaiArea = ButaiService.shihaiAreaOf(butai),
		setsudan = ButaiService.heitanSetsudanOf(butai),
		tankiSu = tankiSuOf(butai.id) + ButaiService.monoSuOf(butai.id),
	}
end

-- 部隊の出ている下忍の個体の数と、そのうち個体戦の相手を持つ数（関数が無ければ 0）
local function kotaiOf(id: string): Kotaisen.Kotai
	local provider = kotaiProvider
	if provider then
		local ok, result = pcall(provider, id)
		if ok then
			return result
		end
	end
	return { deteiru = 0, kirikomi = 0 }
end

-- 部隊の兵のうち、個体戦の担当の兵の数（出ている下忍の個体のうち、個体戦の相手を持つ個体・加勢する個体・単騎の上忍の個体へ斬りかかる個体。
-- 兵数から計算の担当 Kotaisen.tantoOf を引いた数。交戦していない部隊でも数える）。JoninService が、部隊が単騎の上忍をデータの上で
-- 削る力から除くのに使う（#102 の PM判断 2026-10-28 13:45。Kosen.Side の kirikomi）。部隊がいなければ 0
function ButaiService.kirikomiOf(id: string): number
	local butai = find(id)
	if not butai then
		return 0
	end
	return math.max(math.floor(butai.heisu), 0) - Kotaisen.tantoOf(butai.heisu, kotaiOf(id))
end

-- 部隊の、部隊どうしの交戦の計算の担当の兵数（Kotaisen.senjoStep と同じ数え方。#644 の、交戦の相手に出ている個体がいるかを
-- 見る）。部隊がいなければ 0
function ButaiService.tantoOf(id: string): number
	local butai = find(id)
	if not butai then
		return 0
	end
	local mieru = false
	for _, aiteId in KosenKumi.aiteListOf(kumiState, id) do
		local aite = find(aiteId)
		if aite and Kotaisen.deteiruOf(aite.heisu, kotaiOf(aiteId)) > 0 then
			mieru = true
			break
		end
	end
	return Kotaisen.tantoOf(butai.heisu, kotaiOf(id), mieru)
end

-- 部隊が今の部隊どうしの交戦で押す力を向けている相手の部隊の数。自分と相手の計算の担当（tantoOf）がどちらも 1 以上の相手（Kosen.senjoPush が押す力を分ける相手）。交戦していないか、自分の計算の担当が 0 なら 0。
-- JoninService が、部隊の押す力のうち単騎の上忍へ向ける割合を決めるのに使う（#102 の PM判断 2026-10-28 11:45。Kosen.wariaiOf）。
-- 遠くの計算で押す力を向けている壊せる物（#564。monoSuOf）も、相手の 1 つに数えて足す（将へ向ける分が物の分だけ減る）
function ButaiService.kosenAiteSuOf(id: string): number
	if ButaiService.tantoOf(id) < 1 then
		return 0
	end
	local count = 0
	for _, aiteId in KosenKumi.aiteListOf(kumiState, id) do
		if ButaiService.tantoOf(aiteId) >= 1 then
			count += 1
		end
	end
	return count + ButaiService.monoSuOf(id)
end

-- 出撃して残っているメンバーの水平の位置（遠くの交戦の倍率 Enkei.baiAt に渡す。#563）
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

-- 交戦中の全部隊を組でまとめて dt 秒押し合わせ、兵数に反映する（Kotaisen.senjoStep。部隊の押す力は1回だけ求めて相手の兵数の
-- 比で分け、損害は部隊ごとに1回だけ受ける。#89 の PM判断 2026-10-22 18:41）。個体戦の相手を持つ個体（相手の部隊に
-- 出ている個体がいる間は、出ている個体の全部。#644）は交戦の計算に入れない
-- （その個体は個体どうしの攻撃で倒れた分だけ兵数を減らすので、二重に減らさない）。兵数 0 の部隊の組は決着として外し（相手の残る
-- 部隊は交戦を続ける）、兵数の減少（heisuLost と、出ている個体が受ける交戦の損害）と決着は全部隊を回し終えてから知らせる
local function fightAll(dt: number)
	local sides: { [string]: Kosen.Side } = {}
	local kotai: { [string]: Kotaisen.Kotai } = {}
	local kumi: { Kosen.Pair } = {}
	for _, item in kumiState.kumi do
		local a, b = find(item.a), find(item.b)
		if not a or not b then
			continue
		end
		for _, butai in { a, b } do
			local sento = kumiState.sento[butai.id]
			if sento and not sides[butai.id] then
				sides[butai.id] = sideOf(butai, sento.fraction)
				kotai[butai.id] = kotaiOf(butai.id)
			end
		end
		table.insert(kumi, { a = a.id, b = b.id })
	end
	if #kumi == 0 then
		return
	end
	-- 遠くの交戦は損害を小さくする（#563。受ける側の部隊の位置で）
	local points = enkeiPoints()
	for id, side in sides do
		local butai = find(id)
		if butai then
			side.songaiBai = Enkei.baiAt(butai.position, points)
		end
	end
	local result = Kotaisen.senjoStep(sides, kotai, kumi, dt)
	-- 部隊の順に反映する。知らせる相手は計算の前の最初の相手（決着で組を外す前に引く）
	local losses: { { butai: Butai.Butai, loss: number, kotai: number, aite: string } } = {}
	local fought: { Butai.Butai } = {}
	for _, butai in butaiList do
		local item = result[butai.id]
		local sento = kumiState.sento[butai.id]
		if not item or not sento then
			continue
		end
		-- 兵数の下限のある部隊は、下限より下へ減らさない。損害と、出ている個体が受ける数も、実際に減った分までにする
		local before = butai.heisu
		butai.heisu = Butai.kagenDeTomeru(before, item.heisu, heisuKagen[butai.id])
		local hetta = math.max(before - butai.heisu, 0)
		local loss = if heisuKagen[butai.id] then math.min(item.loss, hetta) else item.loss
		local kotaiLoss = if heisuKagen[butai.id] then math.min(item.kotai, hetta) else item.kotai
		sento.fraction = item.fraction
		sento.loss += loss
		sento.kotai = kotai[butai.id]
		table.insert(losses, { butai = butai, loss = loss, kotai = kotaiLoss, aite = sento.aite[1] })
		table.insert(fought, butai)
	end
	local settled = KosenKumi.settle(kumiState, function(id: string): number?
		local butai = find(id)
		return if butai then butai.heisu else nil
	end)
	for _, butai in fought do
		publish(butai)
	end
	for _, item in losses do
		notifyLost(item.butai, item.loss, nil, { shurui = "Kosen" })
		notifyKosenLost(item.butai, item.kotai, item.aite)
	end
	for _, item in settled do
		kosenSettledEvent:Fire(item.a, item.b, item.winner)
	end
end

-- 兵数 0 の部隊を消す
local function removeDefeated()
	local defeated = {}
	for _, butai in butaiList do
		if butai.heisu <= 0 then
			table.insert(defeated, butai.id)
		end
	end
	for _, id in defeated do
		ButaiService.remove(id)
	end
end

-- 全部隊の士気を求め直し、変わった部隊を複製する。進める間隔ごとのほか、軍全体の士気を開始時の値に戻したときに
-- ShikiService がすぐ呼ぶ（ButaiService.refreshShiki。#235）
local function refreshShiki()
	local provider = shikiProvider
	if not provider then
		return
	end
	for _, butai in butaiList do
		local shiki = provider(butai)
		if math.abs(shiki - butai.shiki) >= SHIKI_EPSILON then
			butai.shiki = shiki
			publish(butai)
		end
	end
end

ButaiService.refreshShiki = refreshShiki

-- 2つの部隊の組を始める。交戦中の部隊は、今の交戦の様子のまま相手を足す（交戦に加わる）。もう組なら何もせず false
local function beginKosen(a: Butai.Butai, b: Butai.Butai): boolean
	if not KosenKumi.begin(kumiState, a.id, a.heisu, b.id, b.heisu, os.clock()) then
		return false
	end
	publish(a)
	publish(b)
	kosenStartedEvent:Fire(a.id, b.id)
	return true
end

-- 部隊どうしの間を隔てる、落石の岩の並び（どちらかの軍を止める岩。岩は両軍を止めるので、今はどの岩も）と、道の障壁の壁を
-- 見通す関数（置いている間だけ MichiShohekiService.mitooshi。置いていなければ nil）。単騎の上忍の相手選び・伏兵の追撃
-- （JoninService の saegiruOf）と伏兵の奇襲（FukuheiService の mitooshiOf）と同じ見方（#114 の PM判断 2026-10-28 朝「遮蔽範囲を
-- 整合」「既存判定を再利用する最小変更」。隔てるかは Rakuseki.saegiriOf）
local function saegiruOf(): ({ Rakuseki.Narabi }, Rakuseki.Mitooshi?)
	local iwa: { Rakuseki.Narabi } = {}
	local provider = iwaProvider
	if provider then
		for _, gun in Gun.list do
			for _, narabi in provider(gun) do
				table.insert(iwa, narabi)
			end
		end
	end
	return iwa, if MichiShohekiService.isActive() then MichiShohekiService.mitooshi else nil
end

-- 距離に関係なく、2つの部隊にすぐ交戦を始めさせる（伏兵の奇襲）。相手がほかの部隊と交戦中でも、その交戦に加わる（#89 の
-- PM判断 2026-10-22 18:41「発動後の伏兵が実際に参戦できる」。前は相手が空くまで始められなかった）。敵味方でないか、
-- どちらかが潜んでいるか、もう組か、間を落石の岩か道の障壁の壁が隔てるか（#114 の PM判断 2026-10-24 15:45・2026-10-28 朝。
-- 岩越し・壁越しに交戦しない。saegiruOf）、部隊がいなければ false
function ButaiService.startKosen(idA: string, idB: string): boolean
	local a, b = find(idA), find(idB)
	if not a or not b or a.gun == b.gun or a.fukuhei or b.fukuhei or zoenOf[idA] or zoenOf[idB] then
		return false
	end
	if kosenMachi[idA] or kosenMachi[idB] then
		return false
	end
	local iwa, kabe = saegiruOf()
	if Rakuseki.saegiriOf(iwa, kabe, a.position.x, a.position.z, b.position.x, b.position.z) then
		return false
	end
	return beginKosen(a, b)
end

-- 交戦中の組のうち、両部隊の位置の間をどちらかの軍を止める落石の岩の並びか、道の障壁の壁（置いている間だけ）が隔てる組を解く
-- （#114 の PM判断 2026-10-24 15:45「既に交戦中の軍団/単独武将間へ岩が落ちた場合は、岩を挟んだまま相互ダメージを継続しないよう
-- 交戦を解消し、通常の再探索へ戻す」・2026-10-28 朝「軍団同士も壁越しに新規交戦・ダメージが成立しない方向で整合」。
-- Rakuseki.hedateKumiOf。見方は saegiruOf）。組だけを外し（KosenKumi.unlink）、相手の残る部隊は交戦を続け、相手の無くなった部隊は
-- 交戦を終えて目的地へ動き出す（方針の部隊は次の判断で行き先を決め直す。岩越し・壁越しに交戦を始め直さないのは matchAll の
-- hedateOf）。交戦の組から引く個体戦の相手・上忍同士の戦いも、同じ組が無くなるので止まる。岩を落としたとき（RakusekiService）と、
-- 部隊を進める間隔ごとに呼ぶ（障壁を置いたときと、窓口で部隊を移したときの壁越しの組は、次の間隔で解く）。解いた組の数を、岩が
-- 隔てた組と壁だけが隔てた組に分けて返す（両方が隔てれば岩に数える）
function ButaiService.hanasu(): (number, number)
	if #kumiState.kumi == 0 then
		return 0, 0
	end
	local iwa, kabe = saegiruOf()
	if #iwa == 0 and not kabe then
		return 0, 0
	end
	local positions: { [string]: Butai.Point } = {}
	for _, butai in butaiList do
		positions[butai.id] = butai.position
	end
	local hanashita: { Butai.Butai } = {}
	local iwaCount, kabeCount = 0, 0
	for _, item in Rakuseki.hedateKumiOf(kumiState.kumi, positions, iwa, kabe) do
		if KosenKumi.unlink(kumiState, item.a, item.b) then
			local count = if item.saegiri == "Iwa" then iwaHanareOf else kabeHanareOf
			local aite = if item.saegiri == "Iwa" then iwaHanareAiteOf else kabeHanareAiteOf
			if item.saegiri == "Iwa" then
				iwaCount += 1
			else
				kabeCount += 1
			end
			for _, pair in { { item.a, item.b }, { item.b, item.a } } do
				local butai = find(pair[1])
				if butai then
					count[butai.id] = (count[butai.id] or 0) + 1
					aite[butai.id] = pair[2]
					table.insert(hanashita, butai)
				end
			end
		end
	end
	for _, butai in hanashita do
		publish(butai)
	end
	return iwaCount, kabeCount
end

-- 交戦していない部隊に、近づいた一番近い敵の部隊と交戦を始めさせる（敵が交戦中なら、その交戦に加わる）。
-- 潜んでいる伏兵部隊は数えない。間を落石の岩か道の障壁の壁（置いている間だけ）が隔てる敵味方の部隊は、交戦を始めない
-- （Rakuseki.hedateOf。#114 の PM判断 2026-10-24・2026-10-28 朝。どちらかの軍を止める岩か壁が隔てれば、その組は離れているとみなす。
-- 見方は saegiruOf）
local function matchAll()
	local units: { Kosen.Unit } = {}
	local engaged: { [string]: boolean } = {}
	-- 撤退で交戦から離れている部隊と、離れた相手の組（過ぎたものは外す）
	local now = os.clock()
	local apart: { [string]: { [string]: boolean } } = {}
	for id, ridatsu in ridatsuOf do
		if now < ridatsu.untilTime then
			apart[id] = ridatsu.aite
		else
			ridatsuOf[id] = nil
		end
	end
	for _, butai in butaiList do
		-- 潜んでいる伏兵部隊と、将へ走る増援の部隊（#181）と、交戦を待つ付いてくる人物の部隊（#159）は数えない
		if butai.fukuhei or zoenOf[butai.id] or kosenMachi[butai.id] then
			continue
		end
		table.insert(units, { id = butai.id, gun = butai.gun, position = butai.position })
		if KosenKumi.isKosen(kumiState, butai.id) then
			engaged[butai.id] = true
		end
	end
	local iwa, kabe = saegiruOf()
	for id, aite in Rakuseki.hedateOf(units, iwa, Config.Kosen.StartDistance, kabe) do
		local list = table.clone(apart[id] or {})
		for aiteId in aite do
			list[aiteId] = true
		end
		apart[id] = list
	end
	local match = Kosen.match(units, engaged, Config.Kosen.StartDistance, apart)
	for _, pair in match.pairs do
		local a, b = find(pair.a), find(pair.b)
		if a and b then
			beginKosen(a, b)
		end
	end
end

-- 部隊を進める一歩（Butai.stepPath）が、その軍を止める落石の岩の並びを横切るか並びの外から中へ入るか（#99。並びの縁に
-- 触れるだけ・並びの中から今いる側へ動くのは数えない。Rakuseki.yokogiruMichi）。岩の並びを渡す関数が無いか、その軍を止める岩が
-- 無ければ false
local function stepIwa(butai: Butai.Butai, speed: number, dt: number): boolean
	local provider = iwaProvider
	if not provider then
		return false
	end
	local list = provider(butai.gun)
	if #list == 0 then
		return false
	end
	local path = Butai.stepPath(butai, speed, dt)
	if #path == 0 then
		return false
	end
	return Rakuseki.yokogiruMichi(list, butai.position.x, butai.position.z, path, 0, true)
end

-- 交戦中の部隊が、目指す相手の拠点の中へ進み続けるか（#644。Butai.semekomuKa）
local function semekomuKa(butai: Butai.Butai): boolean
	local provider, kyotenId = semekomiProvider, butai.mokutekiKyoten
	if not provider or not kyotenId then
		return false
	end
	local aite = {}
	for _, id in KosenKumi.aiteListOf(kumiState, butai.id) do
		local aiteButai = find(id)
		if aiteButai then
			local position = aiteButai.position
			table.insert(aite, { position = position, naka = provider(kyotenId, butai.gun, position) })
		end
	end
	return Butai.semekomuKa(butai.position, aite, Config.Kosen.SemekomiTomaru)
end

-- 戦闘のフェーズの間、交戦を進め、交戦していない部隊を目的地へ進める。相手の拠点を攻める部隊は、守備との交戦が始まっても、守備の
-- 手前まで中へ進みながら戦う（semekomuKa。交戦の組と損害は変えない）。進む一歩がその軍を止める落石の岩を横切るか岩の並びの中へ
-- 入る部隊は、その間隔は進めずに岩の手前で止める（目的地は残し、方針の部隊は次の判断で、増援は ZoenService が道筋を決め直す。
-- #99 の PM判断 2026-10-23 15:45・17:45。#114 の PM判断 2026-10-24 から、差し替え・窓口で動かす部隊も止める）
local function tick(dt: number)
	if StageService.getPhase() ~= "Battle" then
		return
	end
	-- 見せ場で戦場を止めている間（#680）は進めない
	if SentoTomari.chuKa() then
		return
	end
	refreshShiki()
	ButaiService.hanasu()
	fightAll(dt)
	removeDefeated()
	matchAll()
	for _, butai in butaiList do
		local speed = ButaiService.idoSpeedOf(butai)
		if KosenKumi.isKosen(kumiState, butai.id) and not semekomuKa(butai) then
			continue
		end
		if stepIwa(butai, speed, dt) then
			iwaTomariOf[butai.id] = (iwaTomariOf[butai.id] or 0) + 1
			iwaTomattaOf[butai.id] = true
			continue
		end
		iwaTomattaOf[butai.id] = nil
		if Butai.step(butai, speed, dt) then
			publish(butai)
		end
	end
end

-- 拠点 ID・軍・位置を受け、その拠点が相手の軍のもので位置が範囲の中かを返す関数を登録する（KyotenService が登録する。#644）
function ButaiService.setSemekomiProvider(
	provider: ((kyotenId: string, gun: Gun.Gun, position: Butai.Point) -> boolean)?
)
	semekomiProvider = provider
end

-- 軍を受け、その軍を止める落石の岩の並びを返す関数を登録する（RakusekiService が登録する。#99）
function ButaiService.setIwaProvider(provider: ((gun: Gun.Gun) -> { Rakuseki.Narabi })?)
	iwaProvider = provider
end

-- 軍 gun を止める落石の岩の並び（登録した関数で引く。無ければ空）。単騎の上忍が岩越しに戦わないのに使う（JoninService。#114 の
-- PM判断 2026-10-24 15:45）
function ButaiService.iwaOf(gun: Gun.Gun): { Rakuseki.Narabi }
	local provider = iwaProvider
	return if provider then provider(gun) else {}
end

-- 部隊が最後の間隔で、進む一歩が自分の軍を止める落石の岩を横切るので止められたか（HoshinService が、同じ拠点へ向かう判断でも
-- 道筋を決め直す。#99）
function ButaiService.isIwaTomari(id: string): boolean
	return iwaTomattaOf[id] == true
end

local function round(value: number): number
	return math.round(value * 10) / 10
end

local function describe(butai: Butai.Butai): { [string]: any }
	local mokutekichi = butai.mokutekichi
	local shihaiArea = ButaiService.shihaiAreaOf(butai)
	local kijun = kijunOf[butai.id]
	local jotai = jotaiOf(butai)
	local aiteList = KosenKumi.aiteListOf(kumiState, butai.id)
	local ridatsu = ButaiService.ridatsuRemaining(butai.id)
	local ridatsuAite: { string }? = nil
	local entry = ridatsuOf[butai.id]
	if ridatsu and entry then
		local list = {}
		for aiteId in entry.aite do
			table.insert(list, aiteId)
		end
		table.sort(list)
		ridatsuAite = list
	end
	return {
		id = butai.id,
		name = ButaiService.displayNameJaOf(butai.id),
		gun = butai.gun,
		-- ミニマップに出す状態と、苦戦の基準（交戦を始めたときの兵数）と苦戦か
		jotai = jotai,
		kijun = if kijun then kijun.heisu else nil,
		kusen = if ButaiJotai.isKusen(jotai, butai.heisu, if kijun then kijun.heisu else nil) then true else nil,
		heisu = butai.heisu,
		shiki = round(butai.shiki),
		shikiHosei = butai.shikiHosei,
		jonin = butai.jonin,
		position = { round(butai.position.x), round(butai.position.z) },
		kyoten = butai.kyoten,
		mokutekiKyoten = butai.mokutekiKyoten,
		mokutekichi = if mokutekichi then { round(mokutekichi.x), round(mokutekichi.z) } else nil,
		keiyuten = #butai.keiyuten,
		-- 交戦の最初の相手と、相手がいくつもあればその全部（組を始めた順）
		kosen = KosenKumi.aiteOf(kumiState, butai.id),
		kosenAite = if #aiteList > 1 then aiteList else nil,
		-- 交戦の押す力に掛ける支配エリアの倍率。1 のときは出さない
		shihaiArea = if shihaiArea ~= 1 then round(shihaiArea) else nil,
		-- 自軍の兵站切断の区域か（#101）。切断でなければ出さない
		heitanSetsudan = if ButaiService.heitanSetsudanOf(butai) then true else nil,
		fukuhei = butai.fukuhei,
		doyo = butai.doyo,
		-- 増援の部隊なら合流する上忍（#181）と、部隊ごとの速さ
		zoen = zoenOf[butai.id],
		-- 付いてくる人物の部隊（#159）の人物と、交戦を待っているか
		goei = goeiOf[butai.id],
		kosenMachi = if kosenMachi[butai.id] then true else nil,
		-- 人物が出番の前で、両軍総兵力に数えていないか（#200）
		debanMae = if debanMae[butai.id] then true else nil,
		heisuKagen = heisuKagen[butai.id],
		speed = speedOf[butai.id],
		-- 下忍の個体の歩く速さ（将の歩く速さで進めている間だけ。#682）
		kotaiSpeed = kotaiSpeedOf[butai.id],
		-- 待つか動く理由（Attribute の Riyu）と判断が目指す拠点、撤退で交戦から離れている残りの秒数と離れた相手
		riyu = riyuOfButai(butai),
		-- 護衛の判断（#346）は守る兵器の名前の符号なので、日本語の名前にして返す（拠点は ID のまま）
		mokuhyo = Moji.tokuMoshi(mokuhyoOf[butai.id], Moji.KITEI),
		ridatsu = if ridatsu then round(ridatsu) else nil,
		ridatsuAite = ridatsuAite,
		-- この出撃で、進む一歩が自分の軍を止める落石の岩を横切るので止めた回数（#99。#114 の PM判断 2026-10-24 からどの部隊も
		-- 止めるので、岩を横切って進んだ回数 iwaGoshi はやめた）。無ければ出さない
		iwaTomari = iwaTomariOf[butai.id],
		-- この出撃で、間に落石の岩が来たので解いた交戦の組の数と、最後に解いた相手の部隊 ID（#114 の PM判断 2026-10-24 15:45）。
		-- 無ければ出さない
		iwaHanare = iwaHanareOf[butai.id],
		iwaHanareAite = iwaHanareAiteOf[butai.id],
		-- この出撃で、間に道の障壁の壁が来たので解いた交戦の組の数と、最後に解いた相手の部隊 ID（#114 の PM判断 2026-10-28 朝。
		-- 岩と壁の両方が隔てた組は iwaHanare に数える）。無ければ出さない
		kabeHanare = kabeHanareOf[butai.id],
		kabeHanareAite = kabeHanareAiteOf[butai.id],
	}
end

local function registerDebugCommands()
	DebugCommand.register(
		"AddButai",
		"<Mikatagun|Tekigun> <兵数> <拠点 ID> [目的地の拠点 ID]",
		"出撃したステージの拠点の中心に部隊を足す。目的地を渡すと、その拠点へ向かわせる（確認用）",
		function(gun, heisu, kyotenId, mokutekiKyoten)
			if not Gun.isGun(gun) then
				error("軍は Mikatagun か Tekigun で指定する", 0)
			end
			local count = DebugCommand.toNumber(heisu, "兵数")
			local position = if type(kyotenId) == "string" then ButaiService.kyotenPosition(kyotenId) else nil
			if not position then
				return `拠点 {tostring(kyotenId)} が出撃したステージの配置に無い（出撃してから足す）`
			end
			local butai = ButaiService.add({ gun = gun, heisu = count, position = position, kyoten = kyotenId })
			if not butai then
				return "部隊を足せなかった（警告を見る）"
			end
			if mokutekiKyoten ~= nil then
				if type(mokutekiKyoten) ~= "string" or not ButaiService.moveToKyoten(butai.id, mokutekiKyoten) then
					return `部隊 {butai.id} を足したが、目的地の拠点 {tostring(mokutekiKyoten)} が配置に無い`
				end
				return `部隊 {butai.id} を {kyotenId} に足し、{mokutekiKyoten} へ向かわせた`
			end
			return `部隊 {butai.id} を {kyotenId} に足した`
		end
	)
	DebugCommand.register(
		"SetButaiPosition",
		"<部隊 ID> <x> <z>",
		"部隊をワールドの (x, z) へ移し、目的地を外してその場で止める。率いる上忍も次の間隔で付いてくる（秘計の確認用。方針で動く部隊は SetHoshinAI false で判断を止めてから使う）",
		function(id, x, z)
			local butai = if type(id) == "string" then find(id) else nil
			if not butai then
				return `部隊 {tostring(id)} がいない`
			end
			butai.position = { x = DebugCommand.toNumber(x, "x"), z = DebugCommand.toNumber(z, "z") }
			Butai.setMokutekichi(butai, nil)
			geigekiOf[butai.id] = nil
			publish(butai)
			return `部隊 {butai.id} を ({round(butai.position.x)}, {round(butai.position.z)}) へ移した`
		end
	)
	DebugCommand.register(
		"MoveButai",
		"<部隊 ID> <目的地の拠点 ID>",
		"部隊を拠点へ向かわせる。今いる拠点とつながっていれば道の経由点をたどる（確認用）",
		function(id, kyotenId)
			if type(id) ~= "string" or not ButaiService.get(id) then
				return `部隊 {tostring(id)} がいない`
			end
			if type(kyotenId) ~= "string" or not ButaiService.moveToKyoten(id, kyotenId) then
				return `拠点 {tostring(kyotenId)} が出撃したステージの配置に無い`
			end
			return `部隊 {id} を {kyotenId} へ向かわせた`
		end
	)
	DebugCommand.register(
		"DumpKosen",
		"",
		"交戦中の組（kosen。両部隊の ID・兵数、その組で互いに向ける計算の担当の押す力 push、経過秒数。組ごとの端数・損害などは"
			.. "部隊ごとの値）と、交戦中の部隊（sento。部隊 ID・交戦の相手 aite（組を始めた順）・兵数・端数・交戦を始めてからの"
			.. "交戦の損害の合計 songai と、その内訳の交戦の計算の損害 shukei・個体戦で倒された個体の数 kotaisen、交戦を始めたときの"
			.. "兵数 kaishi、最後の計算の出ている個体の数 kotai とそのうち個体戦の担当の数 kirikomi（加勢 #645 も数える。DumpKosenKotai の kirikomi は数えない）、相手ごとに分けた押す力の和 push、"
			.. "支配エリアの倍率、交戦を始めてからの秒数、同じ部隊が削った単騎の上忍の数 tanki）を JSON で返す。部隊の押す力は1回だけ求めて"
			.. "相手の兵数の比で分け（単騎の上忍も削る部隊は、相手の部隊と将の数で等しく分けた残りを相手の部隊へ向ける。#102）、損害は部隊ごとに"
			.. "1回だけ受ける（#89）",
		function()
			local now = os.clock()
			-- 計算の担当（tantoOf）の、相手ごとに分けた押す力
			local sides: { [string]: Kosen.Side } = {}
			local kumi: { Kosen.Pair } = {}
			for _, item in kumiState.kumi do
				for _, id in { item.a, item.b } do
					local butai = find(id)
					local sento = kumiState.sento[id]
					if butai and sento and not sides[id] then
						local side = sideOf(butai, sento.fraction)
						side.heisu = ButaiService.tantoOf(id)
						sides[id] = side
					end
				end
				table.insert(kumi, { a = item.a, b = item.b })
			end
			local push = Kosen.senjoPush(sides, kumi)
			local function sentoValue(id: string, key: string): any
				local sento = kumiState.sento[id]
				if not sento then
					return nil
				end
				if key == "songai" then
					return sento.loss + sento.kotaiLoss
				elseif key == "fraction" then
					return round(sento.fraction)
				elseif key == "kotai" then
					return sento.kotai.deteiru
				elseif key == "kirikomi" then
					return sento.kotai.kirikomi
				elseif key == "shukei" then
					return sento.loss
				elseif key == "kotaisen" then
					return sento.kotaiLoss
				end
				return sento.kaishi
			end
			local list = {}
			for _, item in kumiState.kumi do
				local a, b = find(item.a), find(item.b)
				local pushA = push[item.a]
				local pushB = push[item.b]
				local entry: { [string]: any } = {
					a = item.a,
					b = item.b,
					heisu = { if a then a.heisu else 0, if b then b.heisu else 0 },
					push = {
						round(if pushA then pushA[item.b] or 0 else 0),
						round(if pushB then pushB[item.a] or 0 else 0),
					},
					shihaiArea = {
						round(if sides[item.a] then sides[item.a].shihaiArea or 1 else 1),
						round(if sides[item.b] then sides[item.b].shihaiArea or 1 else 1),
					},
					elapsed = round(now - item.startedAt),
				}
				-- 前の形（組ごと）の項目は、部隊ごとの値を両側に並べて残す（相手がいくつもある部隊は、どの組にも同じ値が出る）
				for _, key in { "fraction", "songai", "shukei", "kotaisen", "kaishi", "kotai", "kirikomi" } do
					entry[key] = { sentoValue(item.a, key), sentoValue(item.b, key) }
				end
				table.insert(list, entry)
			end
			local sentoList = {}
			for _, butai in butaiList do
				local sento = kumiState.sento[butai.id]
				if not sento then
					continue
				end
				local total = 0
				for _, amount in push[butai.id] or {} do
					total += amount
				end
				table.insert(sentoList, {
					id = butai.id,
					aite = table.clone(sento.aite),
					heisu = butai.heisu,
					fraction = round(sento.fraction),
					songai = sento.loss + sento.kotaiLoss,
					shukei = sento.loss,
					kotaisen = sento.kotaiLoss,
					kaishi = sento.kaishi,
					kotai = sento.kotai.deteiru,
					kirikomi = sento.kotai.kirikomi,
					push = round(total),
					-- 押す力から将へ向けた分を除いた、その部隊が削った単騎の上忍の数（#102。0 なら出さない）
					tanki = if sides[butai.id] and (sides[butai.id].tankiSu or 0) > 0
						then sides[butai.id].tankiSu
						else nil,
					shihaiArea = round(ButaiService.shihaiAreaOf(butai)),
					elapsed = round(now - sento.startedAt),
				})
			end
			return HttpService:JSONEncode({ kosen = list, sento = sentoList })
		end
	)
	DebugCommand.register(
		"Ridatsu",
		"<部隊 ID> [秒数]",
		"部隊を今の交戦の相手すべてから離す（撤退の ridatsu と同じ。その部隊の組をすべて外し、離れた相手とは秒数（省くと "
			.. "Hoshin 節の RidatsuTime）の間、交戦を始めない）。相手の部隊は、ほかの組が残れば交戦を続ける。部隊の目的地は"
			.. "変えないので、止まっている部隊は SetButaiPosition か MoveButai で離す（援軍の途中撤退の確認用。#89）",
		function(id, seconds)
			if type(id) ~= "string" or not find(id) then
				return `部隊 {tostring(id)} がいない`
			end
			local duration = if seconds ~= nil
				then DebugCommand.toNumber(seconds, "秒数")
				else Config.Hoshin.RidatsuTime
			local aite = KosenKumi.aiteListOf(kumiState, id)
			if #aite == 0 then
				return `部隊 {id} は交戦していない`
			end
			ButaiService.ridatsu(id, duration, aite)
			local nokori = {}
			for _, aiteId in aite do
				local rest = KosenKumi.aiteListOf(kumiState, aiteId)
				table.insert(
					nokori,
					if #rest > 0
						then `{aiteId} は {table.concat(rest, "・")} と交戦を続ける`
						else `{aiteId} は交戦を終えた`
				)
			end
			return `部隊 {id} を {table.concat(aite, "・")} から {round(duration)} 秒離した（{table.concat(
				nokori,
				"、"
			)}）`
		end
	)
	DebugCommand.register(
		"RemoveButai",
		"<部隊 ID>",
		"部隊を外す。兵数の減少には数えないので、拠点の耐久は変わらない（確認用）",
		function(id)
			if type(id) ~= "string" or not ButaiService.remove(id) then
				return `部隊 {tostring(id)} がいない`
			end
			return `部隊 {id} を外した`
		end
	)
	DebugCommand.register(
		"DamageButai",
		"<部隊 ID> <兵数>",
		"部隊の兵数を、兵数だけ戦闘で減らす（#134 の拠点兵の欠員を作る確認用。拠点の耐久には数えない。軍団の帳簿の損耗は次の"
			.. "間隔の douki で数え、減った兵数より多く出ている個体は部隊へ戻す）",
		function(id, value)
			if type(id) ~= "string" or not find(id) then
				return `部隊 {tostring(id)} がいない`
			end
			local amount = math.max(math.floor(DebugCommand.toNumber(value, "兵数")), 0)
			-- 拠点の耐久には数えない（確認用。DamageZoen と同じ）
			local heisu = ButaiService.changeHeisu(id, -amount, true) or 0
			return `部隊 {id} の兵数を {heisu} にした（{amount} 減らした）`
		end
	)
	DebugCommand.register("DumpButai", "", "部隊の一覧を JSON で返す", function()
		local result = {}
		for _, butai in butaiList do
			table.insert(result, describe(butai))
		end
		return HttpService:JSONEncode(result)
	end)
	DebugCommand.register(
		"ShowButai",
		"<true|false>",
		"部隊の位置に軍の色の柱と、部隊 ID と兵数を出すか、消すかを切り替える",
		function(value)
			showMarkers = value == true or value == "true"
			if showMarkers then
				if not markerFolder then
					local created = Instance.new("Folder")
					created.Name = "ButaiMarkers"
					created.Parent = workspace
					markerFolder = created
				end
				for _, butai in butaiList do
					updateMarker(butai)
				end
				return `部隊 {#butaiList} 個の柱を出した`
			end
			local container = markerFolder
			if container then
				container:Destroy()
				markerFolder = nil
			end
			return "部隊の柱を消した"
		end
	)
end

function ButaiService.start()
	local created = Instance.new("Folder")
	created.Name = ButaiService.FOLDER
	created.Parent = ReplicatedStorage
	folder = created

	StageService.started:Connect(onStarted)
	StageService.finished:Connect(clear)
	StageService.phaseChanged:Connect(function(next: StagePhase.Phase)
		if next == "Lobby" then
			clear()
		end
	end)
	-- 道の障壁を置いたら、今の部隊の道筋を範囲の中だけを通るように直し、範囲の外で止まっている部隊は範囲の中へ向かわせる
	MichiShohekiService.changed:Connect(function()
		if not MichiShohekiService.isActive() then
			return
		end
		for _, butai in butaiList do
			local mokutekichi = butai.mokutekichi
			if mokutekichi then
				local michiMokutekichi, michiKeiyuten = michiOf(butai, mokutekichi, butai.keiyuten)
				Butai.setMokutekichi(butai, michiMokutekichi, michiKeiyuten, butai.mokutekiKyoten)
				publish(butai)
			elseif not MichiShohekiService.contains(butai.position.x, butai.position.z, 0) then
				local x, z = MichiShohekiService.clamp(butai.position.x, butai.position.z, 0)
				Butai.setMokutekichi(butai, { x = x, z = z }, {}, nil)
				publish(butai)
			end
		end
	end)
	registerDebugCommands()

	task.spawn(function()
		local last = os.clock()
		while true do
			task.wait(Config.Butai.MoveInterval)
			local now = os.clock()
			-- 1回の失敗で部隊が止まらないよう、失敗は警告にして次の間隔で続ける
			local ok, err = pcall(tick, now - last)
			if not ok then
				warn(`ButaiService: 部隊を進められなかった: {err}`)
			end
			last = now
		end
	end)
end

return ButaiService
