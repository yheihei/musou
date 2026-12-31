--!strict
-- 助けた人物がパーティのリーダーへ付いてくる（#159 の PM判断 2026-11-20。段の表 Dankai.luau の tsuiju）。
-- 決まりの計算は ReplicatedStorage.Shared.Tsuiju、数値は Config.luau の Tsuiju 節。挙動は仮（リーダーの切断は未定）。
--
-- - 出撃（StageService.started）で、ステージの段の表に tsuiju があれば人物の記録を作り、体を「付いてくる前の拠点」の中心の近くに
--   立たせる（同じ拠点の人物は横へずらす）。ロビーへ戻ったら片付ける。記録は出撃の中で待たずに作り、体は間隔ごとの見直しで
--   出す（拠点がまだ読めない・地面が無い・型紙を組んでいる途中なら次の見直しで試す）ので、きっかけが体より先に来ても取りこぼさない
-- - きっかけは、段が済む（DankaiService.sunda）か、拠点が味方軍に制圧される（KyotenService.seiatsu）。付いてくる状態は、体の
--   Attribute の Tsuiju（true・false）にも書く（クライアントや台詞が読む）
-- - 体は、本番の体が無い仮の役（Characters.luau の kari）なので、上忍の個体と同じく味方軍の下忍の型紙を借りる
--   （JoninKarada.kariKaradaOf・scaleOf、KaradaService.readyBodyOf・scaleBody）。武器は持たせず、頭上に表示名の名札を付ける
--   （Appearance.attachNameTag）。型紙を組めていなければ R15 の仮の見た目（Appearance.createModel）
-- - 型で戦う人物（Config.luau の Kata 節の Kojin か MikataKojin に ID のある人物。Tsuiju.kataListOf。#206・#207・#332）は、
--   下の単発の攻撃の代わりにその型を出す（kataGakari。予兆の足元の範囲・当たりの形・のけぞりと吹き飛ばし・型のモーション）。
--   型の表は上忍の個体と同じ口（Kata.listOf）から読み、ここには持たない。アトザは伊賀1 の首領と
--   同じ型・同じモーションで、右手に同じ棍棒を持つ（Tsuiju 節の Kata の Buki。#206 の本人の依頼 2026-11-29）
-- - 近くの敵軍の下忍の個体を間隔ごとに攻撃する（kogeki。Config.luau の Tsuiju 節の Kogeki。#159 の PM判断 2026-11-20 の
--   「立っているだけにしない」の最初の形。助けられる前は上忍・首領を狙わず、助けた後の独立した軍団の人物は将の個体も
--   小さい威力（Shinro の ShoDamage）で攻撃する）。体は workspace.Tsuiju に置き、EnemyService・CombatService の
--   体の表には入れず、軍の Attribute（Gun）も付けないので、プレイヤーと味方軍の攻撃・秘計の当たり判定の対象にはならない
--   （味方の誤射なし）。衝突は味方軍の個体のグループ（CollisionGroups.MIKATAGUN）で、プレイヤーにも両軍の個体にもぶつからない
--   （落石の岩には止まる）
-- - 体力を持つ（#159 の PM判断 2026-11-21。本人「レイ、ゆい、あんね、しおんのどれかが体力ゼロになったら敗北」。Tsuiju 節の
--   Tairyoku）。付いてくる前（拠点で戦っている間）も後も、敵軍の攻撃で減る。入口は ukeru の 1 つだけ
--   - 敵軍の下忍の個体は、単騎の上忍の個体と同じ的（EnemyService.setGoeiProvider）として斬りかかる（プレイヤーも個体戦の相手も
--     持たない個体が、1 人へ Tanki 節の Kogekisha 体まで）。下忍の個体はプレイヤーの近くにしか出ないので、画面の外では減らない
--   - 敵軍の上忍と首領は、この 4 人を狙わない。プレイヤーや味方軍の下忍を狙った型の範囲に入ったときだけ当たる
--     （JoninKotaiService.setGoeiAite）
-- - 攻撃を受けた反応とガードは、上忍と首領の個体と同じ部品を使う（本人の依頼 2026-11-29「普通の敵味方軍団と同じくのけぞったり
--   吹っ飛んでほしい。ガードしたり、伊賀1 の上忍みたいに動いて。特別扱いの処理はやめて共通化して」。前は体力が減るだけだった）
--   - 反応（Combat/ShoUke と Combat/Hanno。hannoSuru）: 敵軍の将の型の当たりは、判定のとおりにのけぞる（のけぞりの窓。Hirumi 節の
--     Jonin。首領の格の人物 = キャラクターの定義表の shuryoKaku のアトザは Shuryo。#215）・吹き飛ぶ・打ち上がる・倒れて起き上がる。下忍の体の斬りは、単騎の上忍の個体と同じく押し戻すだけ（飛んでいる・
--     倒れている間はダメージだけ）。反応の最中は歩かず、型も攻撃も出さず、出している型はやめる。骨の体は被弾の反応の
--     モーションを流す。飛ばされて奈落へ落ちた体は消して出し直す
--   - ガード（Combat/Kamae。onTekiKata）: 敵軍の将の個体が型を出し始めたとき、届く距離にいて将の方を向いている人物が 1 回引き
--     （壁や岩の向こうの将には引かない。Kamae.kikaiKa。#215）、当たったら構えて、正面の型の当たりを被ダメージ 0・反応なしで
--     防ぐ（率は TekiGuard 節の Ritsu の Mikata、秒も TekiGuard 節。無双は防げない。Kata.kogekiOf）。構えの間は歩かず型も出さない。
--     1 回でも防いで解いたら、次の判断で型の間隔を待たずにチャージの型（TekiGuard 節の Charge）で反撃する（kataGakari.kogeki。
--     2026-12-15 の本人「ガードして反撃行動取ってほしい」。前は 2026-12-02 の本人の判断で反撃しなかった）
--   - 自分の攻撃が当たった相手の見え方も、上忍と首領の個体と同じ当て方へ通す（#215。JoninKotaiService の hitKarada・
--     shoWoUtsu）。下忍の体も敵軍の将の個体も、判定の反応（のけぞり・吹き飛び・打ち上げ。将は #685 で、首領と強敵は押し戻すだけ）と白い光と命中の音。
--     与えるダメージ・間隔・とどめを刺さない決まり（Tsuiju.shoHeDamageOf。#214）は変えない
--   - 上忍と首領の個体と違うまま残す 4 つ（#215 の本人の判断 2026-12-02「今のまま残す」。理由は差のある所に書く）:
--     ガードの後の反撃を出さない（kamaeYado）/ 受けるダメージは防御 0・下忍の斬りは固定値（ukeYado の ataru・hit）/
--     敵の無双をガードできない（onTekiKata）/ 敵の大火計・爆破罠を受けない（下の行）
--   - 敵の大火計・爆破罠は受けない。残す（本人 2026-12-02）: DaikakeiService・BakuhawanaService に人物を対象にする処理が無く、
--     人物の体力は記録に持つ別の入口（ukeru）。人物のいるステージでは敵が秘計を持ち込まないので、今は見え方に差が出ない
--   - 体力は記録に持ち、体には持たせない（奈落へ落ちて体を出し直しても戻らない。救出・追従の開始でも回復しない）。体の
--     Attribute の Tairyoku・TairyokuMax と、名札の下の体力バーに写す
--   - 上限の HinshiRate 以下になったら、1 人 1 回だけ、フォルダの Attribute（Tsuiju.HINSHI_ATTRIBUTE）に連番と人物を書く
--     （クライアントが「<名前>が危ない！ 救援を」を出す）
--   - 誰か 1 人が 0 になったら、その人を倒れた状態（歩かない・攻撃しない・的にならない。体の Attribute の Taoreta）にし、
--     将の個体と同じくその場に寝かせて（nekaseru。#215）、守る人物の敗北（ShohaiService.hokoku の GoeiShibo）を、
--     その人の ID を添えて 1 回だけ知らせる。決着の後は減らない
--   - 囲まれている人物（段の表の kakomare。#199 の本人の依頼 2026-11-27）は、助けられる前、見直しのたびに時間で減る
--     （出どころ Kakomare。Tsuiju 節の Kakomare の HeruByo）。助けられる前は、時間の減りでも敵の攻撃でも下限（KagenRate）で
--     止まり、0 にならない（負けにならない）。助けた後は時間では減らず、今までどおり 0 で敗北。減る速さは人ごと
--     （Kakomare の HitoHeruByo）。助けた時に体力が少なければ、決まった割合（TasukeModoshiRate）まで戻す
--   - 体力が変わるたびに TsuijuService.tairyokuKawatta（置いてあれば）を呼ぶ（SenkyoSerifuService が、半分を切ったときの
--     苦戦の一言に使う）
-- - 部隊を付けるステージ（Stages.luau の goeiButai）の人物は、自分の部隊を率いて戦う（#197。butaiSusumeru・hitoSusumeru。
--   決まりは Tsuiju.luau）。部隊が役割と行き先を選び、人物は部隊の位置を陣にして、近くの敵軍の下忍へ自分から近づく。
--   付いてくる状態を切り替えても、体力・部隊・兵数はそのまま持ち越す（部隊は 1 回だけ足す）
-- - 段ごとの目標の表（Dankai.luau の gunMokuhyo）のあるステージ（伊賀2 の新しい配置だけ）では、助けた後の人物はリーダーを
--   追わない（#197 の本人の依頼 2026-11-24「護衛兵みたいな扱いではなく、一個の軍団として、ストーリーに沿った動きをしてほしい。
--   プレイヤーに付き従う必要はない」。mokuhyoOf）。今の段の目標の拠点の自分の持ち場へ、自分の部隊と歩く。部隊は自分の近くへ
--   来た敵軍の部隊と戦い（役割は今までと同じ Kasei・Shugo）、人物はいつも部隊の位置を陣にする。リーダーの近くへ直接移さない
--   （utsushita は増えない）。落ちて出し直すときも自分の部隊の位置へ置く。リーダーから離れても交戦をやめない。
--   助けられる前（自分の拠点を守る）、体力、部隊と兵数、交戦は出撃メンバーが SentoHani 以内の間だけ、閉じた門を越えない、
--   守る人物の敗北は変えていない
-- - 目指す先は進路（本人の依頼 2026-11-24「脱出につながる敵拠点を順に狙う。途中で交戦可能な敵将がいれば足を止めて戦い、
--   撃破または撤退後には再進軍。閉門なら手前で待機。最終拠点を取っても生存敵将がいれば棒立ちにならない」。Tsuiju.shinroOf）。
--   段ごとの並びの先頭からまだ落としていない拠点、近くに個体として出ている敵軍の将、閉じた門の手前、落とした砦に残った将の
--   どれかを、見直しのたびに選び直す。助けた後の人物は、敵軍の将の個体へも近づいて攻撃する（威力は Shinro の ShoDamage。
--   攻撃した人を渡さないので、誰の撃破数にも討ち取りにも数えない。助けられる前も将を狙う。2026-12-15）。
--   同行する首領（ハヤテ）も、リーダーを追わずに同じ決まりで進む（dokoSusumeru。とどまる範囲の中心を歩く速さで進める。
--   個体が出ていない間は、データの位置も歩く速さで進める。直接は移さない）。首領の戦う相手（敵軍の下忍の体だけ）と、
--   首領が倒れたときの敗北は変えていない
-- - 人物の歩く速さと部隊の進む速さは、人物ごと（Tsuiju 節の HitoSpeed。刃の 24 が基準）
-- - 落とされた落石の岩にかかる道筋は、岩を除いた迂回路にする（#334 の PM判断 2026-12-05 13:20 の do 2。岩を落とした後、
--   岩の手前で止まり続けない）。人物と首領の歩く次の点は MichiShohekiService.nextPointUkai、人物の部隊と首領の直属の部隊の
--   道筋は ButaiService.setMokutekichi の ukai（無限の追手と同じ口。MichiShoheki.route の岩の並び）。岩が無い・道筋が岩に
--   かからない間は今までと同じ値。敵へ近づいている間の人物と、敵軍の部隊へ向かっている間の部隊は今までどおり（岩の向こうの
--   相手へ遠回りしない）。岩の並びが変わったら（落ちた・消えた）、部隊へ渡した行き先を忘れて道筋を引き直す
-- - 追う相手はパーティのリーダー（出撃メンバーの中にいて、生きている）。いない・倒れている間は生きている出撃メンバーの先頭。
--   誰もいなければその場で待つ。間隔ごとに、相手の後ろの人物ごとの位置へ Humanoid:MoveTo で歩く。離れすぎ・高さの違いすぎ・
--   遅れたままのときは、相手の近くへ直接移す
-- - NPC の体では Animate が動かないので、骨の体には待機と走りをサーバーが流し、歩きの加速と減速を寄せる（上忍の個体と同じ。
--   JoninKarada.idoOf・yoseSakiOf、KaradaIdo.yose）
-- - 奈落へ落ちた体は消して、次の見直しで出し直す
-- - ミニマップと詳細には、味方軍の将と同じ形で載せる（#216 の PM判断 2026-12-01「味方の将と同じ決まりでミニマップに出す。
--   人物専用の描き方を足さず、将の入口に人物を通す」）。見直しのたびに、上忍と首領と同じ ReplicatedStorage.Jonin へ位置・
--   体力・軍・率いる部隊を書く（noseSho。決まりは Tsuiju.shoOf、置き場は JoninService.noseru）。クライアントは上忍と同じ丸と
--   頭文字（Characters.initialOf）で描く。出番の前（付く前のアトザ）は載せず、倒れた人物は体力 0 で将と同じく印が消える。
--   ステージ ID では分けない。台詞の名前の色も将と同じ入口（JoninService.gunOf）から引けるよう、軍は出撃の時点で登録する
--   （setHitoGun。出番の前でまだ載せていない人物も。付いた直後の台詞に味方軍の色が付く）
--
-- 窓口
-- - DumpTsuiju で、人物ごとの状態・位置・追っている相手・直接移した回数・体力と被ダメージの出どころを JSON で返す
-- - SetTsuiju で、付いてくる状態を手で切り替える
-- - DamageTsuiju で、敵の攻撃と同じ入口から体力を減らす。SetTsuijuTairyoku で、倒れていない人の体力を決まった値にする
-- - HitTsuiju で、体力を減らさずに当たりの反応（Flinch・Knockback・Launch）だけを体に始める
-- - WarpTsuiju で、人物の体と部隊（all なら同行する首領の中心も）を決まった位置へ移し、DumpTsuijuIchi で位置だけを
--   短い 1 行で読む（#334。落石の岩の後の歩きの確認用）

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ActionState = require(ReplicatedStorage.Shared.ActionState)
local Appearance = require(ReplicatedStorage.Shared.Appearance)
local Characters = require(ReplicatedStorage.Shared.Characters)
local Colors = require(ReplicatedStorage.Shared.Colors)
local Config = require(ReplicatedStorage.Shared.Config)
local Dankai = require(ReplicatedStorage.Shared.Dankai)
local Haichi = require(ReplicatedStorage.Shared.Haichi)
local HitShape = require(ReplicatedStorage.Shared.HitShape)
local KogekiYotei = require(ReplicatedStorage.Shared.KogekiYotei)
local Stats = require(ReplicatedStorage.Shared.Stats)
local Ground = require(ReplicatedStorage.Shared.Ground)
local GuardOshi = require(ReplicatedStorage.Shared.GuardOshi)
local Hirumi = require(ReplicatedStorage.Shared.Hirumi)
local JoninKarada = require(ReplicatedStorage.Shared.JoninKarada)
local KaradaIdo = require(ReplicatedStorage.Shared.KaradaIdo)
local Mon = require(ReplicatedStorage.Shared.Mon)
local MotionPlayer = require(ReplicatedStorage.Shared.MotionPlayer)
local Motions = require(ReplicatedStorage.Shared.Motions)
local Shissou = require(ReplicatedStorage.Shared.Shissou)
local StagePhase = require(ReplicatedStorage.Shared.StagePhase)
local Stages = require(ReplicatedStorage.Shared.Stages)
local Kata = require(ReplicatedStorage.Shared.Kata)
local Kusari = require(ReplicatedStorage.Shared.Kusari)
local TekiGuard = require(ReplicatedStorage.Shared.TekiGuard)
local Tsuiju = require(ReplicatedStorage.Shared.Tsuiju)
local Ugoki = require(ReplicatedStorage.Shared.Ugoki)
local CollisionGroups = require(script.Parent.Parent.CollisionGroups)
local Kasanari = require(script.Parent.Parent.Kasanari)
local Hanno = require(script.Parent.Parent.Combat.Hanno)
local Hitbox = require(script.Parent.Parent.Combat.Hitbox)
local Kamae = require(script.Parent.Parent.Combat.Kamae)
local ShoUke = require(script.Parent.Parent.Combat.ShoUke)
local Vfx = require(script.Parent.Parent.Combat.Vfx)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local SentoTomari = require(script.Parent.Parent.SentoTomari)
local ButaiService = require(script.Parent.ButaiService)
local DankaiService = require(script.Parent.DankaiService)
local EnemyService = require(script.Parent.EnemyService)
local JoninKotaiService = require(script.Parent.JoninKotaiService)
local JoninService = require(script.Parent.JoninService)
local KaradaService = require(script.Parent.KaradaService)
local KukakuService = require(script.Parent.KukakuService)
local KyotenService = require(script.Parent.KyotenService)
local MichiShohekiService = require(script.Parent.MichiShohekiService)
local MonService = require(script.Parent.MonService)
local PartyService = require(script.Parent.PartyService)
local ShohaiService = require(script.Parent.ShohaiService)
local StageService = require(script.Parent.StageService)

local TsuijuService = {}

-- 体を置くフォルダ（workspace の下）
TsuijuService.FOLDER = Tsuiju.FOLDER
-- 人物の体力が変わるたびに呼ぶ関数（キャラクター ID・前・後・上限。SenkyoSerifuService が start で置く。#199 の苦戦の一言）
TsuijuService.tairyokuKawatta = nil :: ((id: string, before: number, after: number, max: number) -> ())?
-- 体の Attribute。付いてくる状態か（true・false）
TsuijuService.ATTRIBUTE = "Tsuiju"
-- 前の見直しで見た、味方軍を止める落石の岩の並びの鍵（MichiShohekiService.iwaKagi。岩が無ければ空。#334）。変わったら、
-- 部隊へ渡した行き先を忘れて道筋を引き直させる。トップレベルのローカルを増やさず、モジュールの表に持つ
TsuijuService.iwaKagi = ""

-- 借りる下忍の型紙の軍（付いてくる人物は味方軍）
local GUN = "Mikatagun"
-- 攻撃判定で使う体の水平の半径（スタッド。プレイヤーと同じ）
local KARADA_RADIUS = 1.5

-- 出している体。ガードの構えの欄（Combat/Kamae の Mi。id・radius・tekiGuard から hangeki まで）も持つ
type Karada = {
	id: string,
	model: Model,
	humanoid: Humanoid,
	root: BasePart,
	radius: number,
	-- ガードの状態と、構えのモーション・光・連番、防いだときの押し戻しの状態、反撃するか（上忍の個体と同じ欄）
	tekiGuard: TekiGuard.Jotai?,
	kamaeTrack: AnimationTrack?,
	kamaeHikari: Instance?,
	kamaeBan: number,
	guardOshi: GuardOshi.Jotai,
	hangeki: boolean?,
	-- 最後にガードを引かせた敵軍の将の個体の ID（反撃をその将へ向ける。onTekiKata）
	hangekiSho: string?,
	-- 骨の体か（待機と走りを流し、歩きを寄せる）
	hone: boolean,
	-- 着ている骨の体の型紙の ID（R15 の仮の見た目は nil）。もっと先の順の体を組み終えたら、その体へ出し直すのに照らす
	honeKarada: string?,
	-- 攻撃を受けた反応の入れ物（のけぞり・吹き飛び・ダウン・起き上がり。将の体の共通の作り Combat/ShoUke）と、骨の体が
	-- 流している被弾の反応のモーション
	body: Hanno.Body,
	hanno: ShoUke.HannoMotion,
	tracks: { [string]: AnimationTrack },
	-- 流している待機と移動のモーションの項目（Idle・Run）とそのトラック
	ido: string?,
	idoTrack: AnimationTrack?,
	stillSince: number?,
}

-- 出している型。look は狙いを固定した向き、areas は予備動作の足元の範囲の部品、shoAteta は当てた将（1 つの型で 1 回まで）。
-- 踏み込みか追従のある型（アトザ。#206）は、dosa に踏み込みの様子、plan に踏み込みの計画、allowed に打ち切った後の踏み込める距離、
-- timeline・startedAt（os.clock）・groundY に足元の範囲を描き直すための値を持つ
type KataRun = {
	entry: Kata.Entry,
	look: Vector3,
	areas: { BasePart },
	shoAteta: { [string]: boolean },
	timeline: ActionState.Timeline,
	-- 型の速さの写し（Kata.utsushiOf。等倍なら nil）。踏み込みの区間と向き直りの速さに使う
	utsushi: Kata.Utsushi?,
	startedAt: number,
	groundY: number,
	plan: any,
	allowed: number,
	dosa: any?,
	-- 流している型のモーション（公開したクリップのある人物だけ。型をやめるときに止める）
	track: AnimationTrack?,
	-- 明示的に耐える型と、踏ん張る間に出し始めた型が、判定の終わりまで踏ん張る時刻（os.clock。上忍の個体と同じ Hirumi.kataTaeruMade）
	taeruMade: number?,
}

type Kiroku = {
	hito: Tsuiju.Hito,
	-- 付いてくる状態か
	tsuiju: boolean,
	-- 付いてくる状態にした理由（Dan・Seiatsu・Madoguchi）
	riyu: string?,
	karada: Karada?,
	-- 体を出せなかった時刻（間を空けて試す）
	shippaiAt: number?,
	-- 追っている相手の名前
	aite: string?,
	-- 向かう位置と、それを決めたときの相手の位置
	saki: Vector3?,
	sakiMoto: Vector3?,
	-- 向かう位置から遅れ始めた時刻
	okureSince: number?,
	-- 相手の近くへ直接移した回数と、体を出し直した回数
	utsushita: number,
	dashinaoshi: number,
	-- 前に攻撃を始めた時刻と、攻撃を始めた回数・当てた回数・とどめを刺した数
	kogekiAt: number?,
	kogekiKazu: number,
	atari: number,
	gekiha: number,
	-- 体力（体ではなくここに持つ。体を出し直しても戻らない）と、0 になって倒れたか、瀕死の合図を出したか
	health: number,
	taoreta: boolean,
	hinshi: boolean,
	-- 受けた回数と、出どころ（TekiHei 敵軍の下忍・Sho 敵軍の上忍と首領・Madoguchi 窓口・Kakomare 囲まれている間の時間の
	-- 減り）ごとの減った量。時間の減りは受けた回数に数えない
	ukeKazu: number,
	hidame: { [string]: number },
	-- 受けた当たりの反応の数（確認用。DumpTsuiju）。将の型の当たりの種類（Flinch・Knockback・Launch）ごとの数、押し戻すだけの
	-- 下忍の斬りの数 Oshi、飛んでいる・倒れている・起き上がる間に届いてダメージだけにした下忍の斬りの数 dake、反応でやめた型の数
	-- kataYame。のけぞった数（のけぞりの窓で踏ん張った分を除く）は、のけぞりの窓の記録（hirumi の kazu の Hirumu）
	hannoKazu: { [string]: number },
	-- 囲まれている間の時間の減りの、持ち越しの端数と、前に進めた時刻（#199）
	kakomareTame: number,
	kakomareAt: number?,
	-- 助けた時（付いてくる状態にした時）の体力の、戻す前と後（Tsuiju.tasuketaTairyokuOf。まだ助けていなければ nil。#199）
	tasuketaMae: number?,
	tasuketaAto: number?,
	-- 人物の部隊（Stages.luau の goeiButai。#159）。足した部隊の ID（足す前は nil）、最後に部隊へ渡した行き先、名札に書く
	-- 残りの兵数（部隊を足す前と、部隊を付けないステージでは nil。全滅したら 0）
	butai: string?,
	butaiSaki: Vector3?,
	-- 最後に渡した行き先で、落石の岩を迂回させたか（#334）
	butaiUkai: boolean?,
	heisu: number?,
	-- 部隊の役割（#197。Tsuiju.Yakuwari）と向かっている相手の部隊、人物の陣が部隊の位置か、敵へ近づいているか
	yakuwari: string?,
	butaiAite: string?,
	jinButai: boolean?,
	semeru: boolean?,
	-- 近づいている相手が敵軍の将の個体のときの理由（#361。Engun.Nerai。Dochu 陣から SemeHani 以内・AiteNashi ほかに戦う
	-- 相手がいないので向かった。下忍へ近づいている間と相手なしは nil）
	shoNerai: string?,
	-- 近づいている敵軍の将の ID（shoNerai のある間だけ。次の判断で、ほかに戦う相手がいなくて向かっている将 = Tsuiju.Mato の
	-- mukatteiru を決めるのに読む。#361 の PM判断 2026-12-06 03:20 の side 1）
	shoSaki: string?,
	-- 最後に歩く先を決めた時（Tsuiju.hitoSakiOf）に渡した値と結果（#361 の確認用。DumpTsuiju の shoHandan が窓口の形に
	-- する）。at 決めた時刻・jin 陣・jinButai・mato 的の数・handan（Tsuiju.HitoHandan）・shoIdOf（的の番号 → 将の ID）
	shoHandan: { [string]: any }?,
	-- 独立した軍団として動いている間の、今目指している拠点の ID（Dankai.luau の gunMokuhyo のステージだけ。#197 の本人の依頼
	-- 2026-11-24）。リーダーを追う間と、助けられる前は nil
	mokuhyo: string?,
	-- 進路の種類（Sho 敵軍の将・Kyoten 拠点・Mon 閉じた門の手前）と、向かっている将、最後に決めた持ち場
	shinro: string?,
	shinroSho: string?,
	mokuhyoIchi: Tsuiju.Point?,
	-- 体が最後にいた位置（体を出し直すときに、持ち場ではなくここへ置く。門を越えて置かない）
	saigoIchi: Tsuiju.Point?,
	-- R15 の仮の見た目を骨の体へ替えるときの、仮の体がいた位置（出し直す体をここへ置く。置いたら消す）
	irekaeIchi: Vector3?,
	-- 敵軍の将の個体に当てた回数と、与えたダメージの合計
	shoAtari: number,
	shoDamage: number,
	-- 型で戦う人物（Tsuiju.kataListOf。#206・#207）の、出している型（出していなければ nil）、次に型を選べる時刻、型ごとの
	-- 次に選べる時刻（Machi・HajimeMachi）、出した型の数、最後に出した型の ID
	kata: KataRun?,
	kataTsugiAt: number,
	kataMachi: { [string]: number }?,
	kataKazu: number,
	kataSaigo: string?,
}

-- 出撃した時刻（os.clock）。人物の部隊は、ButaiService が出撃の配置を読み終えてから足す（BUTAI_MACHI 秒は待つ）
local startedAt = 0
local BUTAI_MACHI = 1
local stageId: string? = nil
local kirokuList: { Kiroku } = {}
-- 瀕死の合図を出した回数（フォルダの Attribute の連番。サーバーが動いている間、戻さない）
local hinshiKaisu = 0
-- 出撃の通し番号（待つ間に次の出撃へ移った処理を捨てる）
local kai = 0
local folder: Folder? = nil
-- 体のアニメーションの ID からトラックを引く（下で決める）
local trackOf: (karada: Karada, content: string) -> AnimationTrack
-- 倒れた人物の体を寝かせる（下で決める。出している型をやめさせるので、型の作りの後に置く）
local nekaseru: (kiroku: Kiroku, karada: Karada) -> ()

local function folderOf(): Folder
	local current = folder
	if current and current.Parent == workspace then
		return current
	end
	local created = Instance.new("Folder")
	created.Name = TsuijuService.FOLDER
	created.Parent = workspace
	folder = created
	-- 反応の光線を、人物の体どうしには当てない（上忍の個体のフォルダと同じ）
	Hanno.excludeFolder(created)
	return created
end

-- 「<名前>が危ない！ 救援を」の知らせを出す（守る人物の瀕死と、一騎打ちの首領の苦戦 = IkkiuchiService。#654）。id はキャラクター ID
function TsuijuService.shiraseHinshi(id: string)
	hinshiKaisu += 1
	folderOf():SetAttribute(Tsuiju.HINSHI_ATTRIBUTE, Tsuiju.hinshiTextOf(hinshiKaisu, id))
end

local function kesu(kiroku: Kiroku)
	local karada = kiroku.karada
	kiroku.karada = nil
	if karada then
		Kamae.yameru(karada, os.clock())
		Hanno.forget(karada.body)
		karada.model:Destroy()
	end
end

-- 全員の体を消して、記録を空にする（将と同じ形で載せた分も外す）
local function katazukeru()
	for _, kiroku in kirokuList do
		kesu(kiroku)
		JoninService.orosu(kiroku.hito.id)
	end
	kirokuList = {}
	stageId = nil
end

-- 体力を体の Attribute と名札の下の体力バーに写す（体が無ければ何もしない。出したときにも呼ぶ）
local function utsusuTairyoku(kiroku: Kiroku)
	local karada = kiroku.karada
	if not karada then
		return
	end
	local max = Config.Tsuiju.Tairyoku.Max
	karada.model:SetAttribute("Tairyoku", kiroku.health)
	karada.model:SetAttribute("TairyokuMax", max)
	karada.model:SetAttribute("Taoreta", kiroku.taoreta)
	Appearance.setHealthBar(karada.model, kiroku.health / max)
end

-- 人物 kiroku が、出どころ moto の ryo のダメージを受ける（体力を減らす入口はここだけ）。戦闘のフェーズの外・倒れた後・
-- 0 以下の量では減らさず false。瀕死になったら合図を 1 回出し、0 になったら倒れた状態にして敗北を 1 回だけ知らせる。
-- 囲まれている人物は、助けられる前は下限より下へ減らない（Tsuiju.kagenOf。0 にならないので敗北も知らせない。#199）
local function ukeru(kiroku: Kiroku, ryo: number, moto: string): boolean
	if StageService.getPhase() ~= "Battle" or kiroku.taoreta then
		return false
	end
	local mae = kiroku.health
	local nokori, hetta = Tsuiju.ukeru(mae, ryo, Tsuiju.kagenOf(kiroku.hito.teigi.kakomare, kiroku.tsuiju))
	if hetta <= 0 then
		return false
	end
	kiroku.health = nokori
	if moto ~= "Kakomare" then
		kiroku.ukeKazu += 1
	end
	kiroku.hidame[moto] = (kiroku.hidame[moto] or 0) + hetta
	local id = kiroku.hito.id
	local kawatta = TsuijuService.tairyokuKawatta
	if kawatta then
		task.spawn(kawatta, id, mae, nokori, Config.Tsuiju.Tairyoku.Max)
	end
	if nokori <= 0 then
		kiroku.taoreta = true
		local karada = kiroku.karada
		if karada then
			-- その場で止まって寝る（歩かない・攻撃しない・的にならない。上忍と首領の個体が倒れたときと同じ）
			nekaseru(kiroku, karada)
		end
		utsusuTairyoku(kiroku)
		print(
			`[Tsuiju] {id} の体力が 0 になった（出どころ {moto}）。守る人物の敗北を知らせる`
		)
		ShohaiService.hokoku("GoeiShibo", id)
		return true
	end
	utsusuTairyoku(kiroku)
	if not kiroku.hinshi and Tsuiju.hinshiKa(nokori) then
		kiroku.hinshi = true
		TsuijuService.shiraseHinshi(id)
	end
	return true
end

-- 付いてくる状態を切り替え、体の Attribute に書く
local function kirikaeru(kiroku: Kiroku, tsuiju: boolean, riyu: string?)
	if kiroku.tsuiju == tsuiju then
		return
	end
	kiroku.tsuiju = tsuiju
	kiroku.riyu = if tsuiju then riyu else nil
	kiroku.saki = nil
	kiroku.sakiMoto = nil
	kiroku.okureSince = nil
	kiroku.aite = nil
	-- 部隊の行き先と向かう相手は選び直す（#197。部隊そのもの・兵数・人物の体力はそのまま持ち越す）
	kiroku.butaiSaki = nil
	kiroku.butaiAite = nil
	-- 出番の前だった人物の部隊は、付いた時から両軍総兵力に数える（#200。見直しを待たずに切り替える）
	if kiroku.butai then
		ButaiService.setDebanMae(kiroku.butai, Tsuiju.debanMaeKa(kiroku.hito.teigi.kakomare, tsuiju))
	end
	-- 囲まれていた人物は、助けた時に体力が少なければ決まった割合まで戻す（#199 の PM判断 2026-11-27 17:10。瀕死の合図は
	-- 出し直さない。倒れた人は戻さない）
	if tsuiju and not kiroku.taoreta then
		local mae = kiroku.health
		local ato = Tsuiju.tasuketaTairyokuOf(mae, kiroku.hito.teigi.kakomare)
		kiroku.tasuketaMae = mae
		kiroku.tasuketaAto = ato
		if ato > mae then
			kiroku.health = ato
			utsusuTairyoku(kiroku)
			print(`[Tsuiju] {kiroku.hito.id} を助けた。体力を {mae} から {ato} へ戻した`)
		end
	end
	local karada = kiroku.karada
	if karada then
		karada.model:SetAttribute(TsuijuService.ATTRIBUTE, tsuiju)
		if not tsuiju then
			-- その場で待つ
			karada.humanoid:MoveTo(karada.root.Position)
		end
	end
end

-- 体のモデルを作る。骨の体（組んだ体の写し。2 つ目の値は着せた体の型紙の ID）か、組めていなければ R15 の仮の見た目（nil）。
-- R15 の作成は待つことがあり、失敗することもある（呼び出し側が pcall で包む）
-- 人物 id に着せる、組み終えた骨の体（ステージの本番の体・自分の型紙・仮の体の順）。組めていなければ nil
local function honeKaradaOf(id: string): Model?
	local kari = JoninKarada.kariKaradaOf(id, GUN)
	return KaradaService.readyBodyOf(id) or (if kari then KaradaService.readyBodyOf(kari) else nil)
end

local function tsukuru(id: string): (Model, string?)
	local body = honeKaradaOf(id)
	if not body then
		-- R15 の仮の見た目にも、名札があれば体力バーを付ける
		local r15 = Appearance.createModel(id)
		Appearance.attachHealthBar(r15, Colors.Gun[GUN])
		return r15, nil
	end
	local model = body:Clone()
	model.Name = id
	model:SetAttribute("CharacterId", id)
	-- 本番の体（ステージの体の表・代役）は大きくしない（#193）
	local scale = JoninKarada.scaleOf(id, body.Name)
	if scale ~= 1 then
		KaradaService.scaleBody(model, scale)
	end
	-- 武器を持たせる人物（Tsuiju 節の Kata の Buki。アトザは伊賀1 と同じ棍棒。#206）は、上忍の個体と同じく右手に付ける
	if Config.Tsuiju.Kata.Buki[id] then
		Appearance.attachBuki(model, id)
	end
	-- 名札は大きくした後に付ける（JoninKotaiService の雛形と同じ）。その下に体力バー（#159）
	Appearance.attachNameTag(model, id)
	Appearance.attachHealthBar(model, Colors.Gun[GUN])
	return model, body.Name
end

-- ステージ id の、個体に塞がっている門（閉じているか、プレイヤーだけが通れる門。MonService.kotaiFusagaruKa）の、ワールドの
-- 壁の線（Mon.sekaiOf）
local function tojitaMon(id: string): { Tsuiju.ShinroMon }
	local result: { Tsuiju.ShinroMon } = {}
	local stage = Stages.get(id)
	local haichi = Haichi.get(id)
	local mejirushi = if haichi then haichi.shikenMejirushi else nil
	local bounds = if stage then KukakuService.bounds(stage.kukaku) else nil
	if mejirushi and mejirushi.mon and bounds then
		for _, mon in mejirushi.mon do
			if MonService.kotaiFusagaruKa(mon.id) then
				table.insert(result, Mon.sekaiOf(mon, bounds.Position.X, bounds.Position.Z))
			end
		end
	end
	return result
end

-- 生きている敵軍の上忍と首領（まだ出ていない、待つ部隊の将は除く）。kotai は個体として出ているか
local function tekiShoList(): { Tsuiju.ShinroSho }
	local result: { Tsuiju.ShinroSho } = {}
	for _, jonin in JoninService.list() do
		if jonin.gun ~= GUN and jonin.health > 0 and not JoninService.isTochakuMachi(jonin.id) then
			table.insert(result, {
				id = jonin.id,
				x = jonin.position.x,
				z = jonin.position.z,
				kotai = JoninService.isKotai(jonin.id),
			})
		end
	end
	return result
end

-- 今の位置 ima の軍が、並び narabi（拠点 ID の順）で向かう先（Tsuiju.shinroOf）。済んだ拠点は、味方軍が 1 度落とした拠点
-- （DankaiService.seiatsuZumi。取り返されても済んだまま。2026-11-24 の Studio で、助けた後に敵軍に取り返された四の砦へ、
-- 令が 1 人で戻って行った）
local function shinroFor(ima: Tsuiju.Point, narabi: { string }, mae: string?, monMae: number): Tsuiju.Shinro?
	local id = stageId
	if not id then
		return nil
	end
	local kyoten: { Tsuiju.ShinroKyoten } = {}
	for _, kyotenId in narabi do
		local center = KyotenService.centerOf(kyotenId)
		if center then
			table.insert(
				kyoten,
				{ id = kyotenId, x = center.x, z = center.z, sunda = DankaiService.seiatsuZumi(kyotenId) }
			)
		end
	end
	return Tsuiju.shinroOf(ima, kyoten, tekiShoList(), tojitaMon(id), mae, monMae)
end

-- 独立した軍団として動く人物の、今の持ち場（#197 の本人の依頼 2026-11-24「護衛兵みたいな扱いではなく、一個の軍団として、
-- ストーリーに沿った動きをしてほしい。プレイヤーに付き従う必要はない」）。段ごとの目標の表（Dankai.luau の gunMokuhyo）のある
-- ステージで、助けた後の人物だけ。今の段（DankaiService.imaOf）の並びと、軍の今の位置（自分の部隊。全滅していれば体、
-- 体も無ければ最後にいた位置）から進路（shinroFor）を毎回決め、その先の周りの自分の持ち場（Tsuiju.shinroIchiOf）を返す。
-- 表の無いステージと、助けられる前は nil（今までどおりリーダーを追うか、自分の拠点を守る）。全部の段が済んだ後と、
-- 位置が分からない間は、前の持ち場のまま
local function mokuhyoOf(kiroku: Kiroku): Tsuiju.Point?
	local teigi = Dankai.get(stageId)
	local hyo = if teigi then teigi.gunMokuhyo else nil
	if not hyo or not kiroku.tsuiju then
		kiroku.mokuhyo = nil
		kiroku.shinro = nil
		kiroku.shinroSho = nil
		kiroku.mokuhyoIchi = nil
		return nil
	end
	local danId = DankaiService.imaOf()
	local narabi = Tsuiju.shinroNarabiOf(if danId then hyo[danId] else nil, kiroku.hito.id)
	local butai = if kiroku.butai then ButaiService.get(kiroku.butai) else nil
	local karada = kiroku.karada
	local ima: Tsuiju.Point? = if butai
		then { x = butai.position.x, z = butai.position.z }
		elseif karada and karada.root.Parent == karada.model then {
			x = karada.root.Position.X,
			z = karada.root.Position.Z,
		}
		else kiroku.saigoIchi
	local shinro = if narabi and ima then shinroFor(ima, narabi, kiroku.shinroSho, Config.Tsuiju.Shinro.MonMae) else nil
	if not shinro then
		return kiroku.mokuhyoIchi
	end
	kiroku.mokuhyo = shinro.id or shinro.shurui
	kiroku.shinro = shinro.shurui
	kiroku.shinroSho = if shinro.shurui == "Sho" then shinro.id else nil
	local x, z = Tsuiju.shinroIchiOf(shinro, kiroku.hito.ban, #kirokuList)
	x, z = MichiShohekiService.clamp(x, z)
	local ichi = { x = x, z = z }
	kiroku.mokuhyoIchi = ichi
	return ichi
end

-- 人物が独立した軍団として動く間か（段ごとの目標の表のあるステージで、助けた後）。この間は、目標の持ち場が決まらないとき
-- （決着の後で拠点を片付けた後など）も、リーダーを追う決まりへ戻さない（リーダーの近くへ直接移さない。2026-11-24 の Studio で、
-- プレイヤーが倒れて戦闘が終わった後に 4 人がプレイヤーの横へ移った）
local function jiritsuKa(kiroku: Kiroku): boolean
	local teigi = Dankai.get(stageId)
	return kiroku.tsuiju and teigi ~= nil and teigi.gunMokuhyo ~= nil
end

-- 出す位置に model を置く。付いてくる人物は相手 aite の近く、ほかは拠点の中心の近く。置けなければ false。
-- 独立した軍団として動く人物（mokuhyoOf）は、リーダーの近くへは置かない。落ちて出し直すときも、自分の部隊の位置（部隊が
-- いなければ体が最後にいた位置。それも無ければ持ち場）へ置く。持ち場へは歩いて向かう（閉じた門の向こうへ置かない）
local function oku(kiroku: Kiroku, model: Model, aite: BasePart?): boolean
	-- 仮の見た目を骨の体へ替えるときは、仮の体がいた所へ置く
	local irekae = kiroku.irekaeIchi
	kiroku.irekaeIchi = nil
	if
		irekae
		and Ground.placeCharacterNear(
			model,
			irekae.X,
			irekae.Z,
			irekae.Y,
			Config.Stage.SaishutsugekiAshibaStep,
			Config.Tsuiju.UtsusuTakasa
		)
	then
		return true
	end
	local mokuhyo = mokuhyoOf(kiroku)
	if mokuhyo then
		local butai = if kiroku.butai then ButaiService.get(kiroku.butai) else nil
		local ichi = if butai then butai.position else (kiroku.saigoIchi or mokuhyo)
		return Ground.placeCharacter(model, ichi.x, ichi.z) or Ground.placeCharacter(model, mokuhyo.x, mokuhyo.z)
	end
	if kiroku.tsuiju and aite and not jiritsuKa(kiroku) then
		local here = aite.Position
		local look = aite.CFrame.LookVector
		local x, z = Tsuiju.sakiOf(here.X, here.Z, look.X, look.Z, kiroku.hito.ban)
		-- 道の障壁の間は、範囲の中へ寄せる（壁の外へ出さない。#154）
		x, z = MichiShohekiService.clamp(x, z)
		-- 相手の足もとの高さの近くの地面にだけ置く（真上の門や屋根の上に置かない。再出撃の足場と同じ幅）
		local ue = Config.Stage.SaishutsugekiAshibaStep
		local shita = Config.Tsuiju.UtsusuTakasa
		return Ground.placeCharacterNear(model, x, z, here.Y, ue, shita)
			or Ground.placeCharacterNear(model, here.X, here.Z, here.Y, ue, shita)
	end
	local center = KyotenService.centerOf(kiroku.hito.teigi.kyoten)
	if not center then
		return false
	end
	local x, z = Tsuiju.tachiOf(center.x, center.z, kiroku.hito.tachiBan, kiroku.hito.tachiKazu)
	return Ground.placeCharacter(model, x, z) or Ground.placeCharacter(model, center.x, center.z)
end

-- 体が無ければ出す。出せなければ、間を空けて次の見直しで試す
local function dasu(kiroku: Kiroku, aite: BasePart?, now: number)
	if kiroku.karada then
		return
	end
	local shippaiAt = kiroku.shippaiAt
	if shippaiAt and now - shippaiAt < Config.Tsuiju.YarinaoshiMachi then
		return
	end
	local ban = kai
	local id = kiroku.hito.id
	local ok, model, hone = pcall(tsukuru, id)
	if not ok then
		warn(`TsuijuService: {id} の体を作れなかった: {model}`)
		kiroku.shippaiAt = os.clock()
		return
	end
	-- 作る間に次の出撃へ移ったか、片付けた
	if ban ~= kai or kiroku.karada or not table.find(kirokuList, kiroku) then
		model:Destroy()
		return
	end
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local root = model:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or not root:IsA("BasePart") or not oku(kiroku, model, aite) then
		model:Destroy()
		kiroku.shippaiAt = os.clock()
		return
	end
	kiroku.shippaiAt = nil
	humanoid.WalkSpeed = Tsuiju.speedOf(id)
	humanoid.BreakJointsOnDeath = false
	-- Humanoid の体力は使わない（体力は記録に持つ。落下などで Humanoid が倒れた状態にもしない）
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
	model:SetAttribute(TsuijuService.ATTRIBUTE, kiroku.tsuiju)
	CollisionGroups.apply(model, CollisionGroups.MIKATAGUN)
	model.Parent = folderOf()
	-- 歩きと直接の移動はサーバーが決める
	root:SetNetworkOwner(nil)
	-- 歩いて向かう先を今の位置にする（決めないと WalkToPoint が原点のままで、骨の体の歩きの寄せが原点へ引く）
	humanoid:MoveTo(root.Position)
	local karada: Karada
	karada = {
		id = id,
		model = model,
		humanoid = humanoid,
		root = root,
		radius = KARADA_RADIUS,
		tekiGuard = TekiGuard.new(),
		kamaeTrack = nil,
		kamaeHikari = nil,
		kamaeBan = 0,
		guardOshi = GuardOshi.new(),
		hangeki = nil,
		hangekiSho = nil,
		hone = hone ~= nil,
		honeKarada = hone,
		-- 攻撃を受けた反応は、上忍の個体と同じ入れ物（のけぞりの窓・吹き飛び・ダウン・起き上がり。Combat/ShoUke）。
		-- 首領の格か（のけぞりの窓が首領の窓か上忍の窓か）は、人物の欄（キャラクターの定義表の shuryoKaku）から決める（Tsuiju.shuryoKakuKa。#215）
		body = ShoUke.newBody(model, humanoid, root, {
			shuryo = Tsuiju.shuryoKakuKa(kiroku.hito.teigi),
			hone = hone,
			hankei = KARADA_RADIUS,
			-- 飛ばされて奈落へ落ちた体は消す（次の見直しが出し直す。体力は記録のまま）。
			-- 下忍とプレイヤーは奈落で倒れ、将は無傷で戻る（JoninKotaiService の onFell）。奈落の扱いの 3 通りの差は残す
			-- （PM の仮の判断 2026-12-01 #226。将を落として倒す近道を作らない）
			onFell = function()
				model:Destroy()
			end,
			-- 骨の体は、反応の状態が変わったら被弾の反応のモーションを流す（上忍の個体と同じ）
			onStateChanged = if hone
				then function(state: Hanno.State?, previous: Hanno.State?)
					if kiroku.karada == karada then
						ShoUke.honeMotion(karada.hanno, function(content: string): AnimationTrack
							return trackOf(karada, content)
						end, state, previous, model)
					end
				end
				else nil,
		}),
		hanno = { hannoItem = nil, hannoTrack = nil },
		tracks = {},
		ido = nil,
		idoTrack = nil,
		stillSince = nil,
	}
	kiroku.karada = karada
	kiroku.saki = nil
	kiroku.sakiMoto = nil
	kiroku.okureSince = nil
	-- 体力は記録のまま写す（出し直しても回復しない）
	utsusuTairyoku(kiroku)
	-- 倒れた人の体を出し直したら、立たせずに寝かせる
	if kiroku.taoreta then
		nekaseru(kiroku, karada)
	end
end

-- 奈落へ落ちたか、エンジンに外された体か（JoninKotaiService の ochita と同じ決まり）
local function ochita(karada: Karada): boolean
	return karada.root.Parent ~= karada.model
		or karada.humanoid.Parent ~= karada.model
		or not karada.model:IsDescendantOf(workspace)
		or karada.root.Position.Y < workspace.FallenPartsDestroyHeight
end

-- ガードの反応の猶予の間か、構えの間か（歩かず、型も出さない。上忍の個体と同じ TekiGuard.ugokanai）
local function kamaeChu(karada: Karada): boolean
	local jotai = karada.tekiGuard
	return jotai ~= nil and TekiGuard.ugokanai(jotai)
end

-- 追う相手の HumanoidRootPart と名前。リーダー（出撃メンバーの中にいて生きている）、いなければ生きている出撃メンバーの先頭
local function aiteOf(): (BasePart?, string?)
	local members = StageService.getMembers()
	local first = members[1]
	if not first then
		return nil, nil
	end
	local leader = PartyService.leaderOf(PartyService.scopeOf(first) or PartyService.MAIN)
	local kouho: { Tsuiju.Kouho } = {}
	local roots: { BasePart? } = {}
	for index, player in members do
		local character = player.Character
		local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
		local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
		local ikiteiru = player.Parent ~= nil
			and humanoid ~= nil
			and humanoid.Health > 0
			and root ~= nil
			and root:IsA("BasePart")
		kouho[index] = { leader = player == leader, ikiteiru = ikiteiru }
		roots[index] = if ikiteiru then root :: BasePart else nil
	end
	local index = Tsuiju.aiteOf(kouho)
	if not index then
		return nil, nil
	end
	return roots[index], members[index].Name
end

-- 相手の近く（向かう位置。置けなければ相手の位置）へ直接移す
local function utsusu(kiroku: Kiroku, karada: Karada, aite: BasePart, saki: Vector3)
	local here = aite.Position
	-- 相手の足もとの高さの近くの地面にだけ置く（真上の門や屋根の上に置かない）
	local ue = Config.Stage.SaishutsugekiAshibaStep
	local shita = Config.Tsuiju.UtsusuTakasa
	local ok = Ground.placeCharacterNear(karada.model, saki.X, saki.Z, here.Y, ue, shita)
		or Ground.placeCharacterNear(karada.model, here.X, here.Z, here.Y, ue, shita)
	if not ok then
		return
	end
	karada.root.AssemblyLinearVelocity = Vector3.zero
	karada.root.AssemblyAngularVelocity = Vector3.zero
	karada.humanoid:MoveTo(karada.root.Position)
	kiroku.utsushita += 1
	kiroku.okureSince = nil
end

-- 歩く速さを、リーダーを追っている間（oiKa）で、リーダーが疾走していれば（体の Attribute。#639）上げ、そうでなければ元へ戻す。
-- 攻撃や反応の最中と、追うのをやめた後も見直すので、上げたままにならない。走りのモーションを流す速さも合わせる
local function oiSpeedAteru(kiroku: Kiroku, karada: Karada, aite: BasePart?, oiKa: boolean)
	local character = if oiKa and aite then aite.Parent else nil
	local shissou = character ~= nil and character:GetAttribute(Shissou.ATTRIBUTE) == true
	local speed = Tsuiju.oiSpeedOf(kiroku.hito.id, shissou)
	if math.abs(karada.humanoid.WalkSpeed - speed) < 0.01 then
		return
	end
	karada.humanoid.WalkSpeed = speed
	local track = karada.idoTrack
	if track and karada.ido == "Run" then
		track:AdjustSpeed(Motions.geninRunPlaybackOf(speed, Config.Appearance.BoneKotaiIdo.RunSpeed))
	end
end

-- 付いてくる人物を 1 回進める。相手の後ろの位置へ歩くか、直接移す
local function ou(kiroku: Kiroku, karada: Karada, aite: BasePart?, aiteName: string?, now: number)
	kiroku.aite = aiteName
	if not aite then
		-- 追う相手がいない間はその場で待つ
		if kiroku.saki then
			karada.humanoid:MoveTo(karada.root.Position)
		end
		kiroku.saki = nil
		kiroku.sakiMoto = nil
		kiroku.okureSince = nil
		return
	end
	local there = aite.Position
	local moto = kiroku.sakiMoto
	local saki = kiroku.saki
	if not saki or not moto or Tsuiju.torinaosuka(there.X - moto.X, there.Z - moto.Z) then
		local look = aite.CFrame.LookVector
		local x, z = Tsuiju.sakiOf(there.X, there.Z, look.X, look.Z, kiroku.hito.ban)
		-- 道の障壁の間は、向かう位置を範囲の中へ寄せる（通路では並びが道の幅に収まる。#154）
		x, z = MichiShohekiService.clamp(x, z)
		saki = Vector3.new(x, there.Y, z)
		kiroku.saki = saki
		kiroku.sakiMoto = there
	end
	local here = karada.root.Position
	-- 道の障壁の範囲の外へ出た体（押し出された・壁の向こうに残った）は、相手の近くへ直接移す
	if MichiShohekiService.isOutside(here.X, here.Z) then
		utsusu(kiroku, karada, aite, saki)
		return
	end
	local dx, dz = saki.X - here.X, saki.Z - here.Z
	local okure = math.sqrt(dx * dx + dz * dz)
	if not Tsuiju.okureteiru(okure) then
		kiroku.okureSince = nil
	elseif not kiroku.okureSince then
		kiroku.okureSince = now
	end
	local okureSince = kiroku.okureSince
	local ax, az = there.X - here.X, there.Z - here.Z
	if Tsuiju.utsusuka(math.sqrt(ax * ax + az * az), there.Y - here.Y, if okureSince then now - okureSince else 0) then
		utsusu(kiroku, karada, aite, saki)
	elseif Tsuiju.arukuka(dx, dz) then
		-- 道の障壁の間は、壁を回り込む次の点へ歩く（置いていなければ向かう位置そのまま）。落とされた落石の岩にかかる道筋は、
		-- 岩を除いた迂回路の次の点にする（#334。岩の手前で止まり続けない。岩が無い・かからない間は今までと同じ点）
		local nx, nz = MichiShohekiService.nextPointUkai(here.X, here.Z, saki.X, saki.Z, GUN)
		karada.humanoid:MoveTo(Vector3.new(nx, here.Y, nz))
	end
end

-- 人物が近づいて攻撃する相手。敵軍の下忍の個体と、敵軍の上忍と首領の個体（本人の依頼 2026-11-24「途中で交戦可能な敵将がいれば
-- 足を止めて戦い」）。sho は将のキャラクター ID（下忍は nil）。助けられる前の人物も、味方軍の将と同じ基準で将を狙う（2026-12-15 の
-- 本人「普通の軍団と同じ基準でターゲット決めたい」「助ける前も狙わせる」。前は助けた後だけ。将へのとどめは Tsuiju.shoHeDamageOf
-- で刺さないので、囲んでいる咲耶と狐白を令と結が自分で倒すことはない）
type Aite = { ref: Model, position: Vector3, radius: number, sho: string? }

local function aiteList(): { Aite }
	local list: { Aite } = {}
	for _, target in EnemyService.getTargets("Tekigun") do
		table.insert(list, { ref = target.ref, position = target.position, radius = target.radius, sho = nil })
	end
	for _, target in JoninKotaiService.getTargets("Tekigun") do
		local id = JoninKotaiService.idOf(target.ref)
		if id then
			table.insert(list, { ref = target.ref, position = target.position, radius = target.radius, sho = id })
		end
	end
	return list
end

-- 型で戦う人物の型（#206・#207。Tsuiju 節の Kata）。上忍の個体の型（JoninKotaiService の fight・startRun・fireHit）と同じ
-- 決まりを、付いてくる人物の体で出す: 一番近い相手との距離で型を選び（Kata.choose。Machi・HajimeMachi・MaaiUchi も同じ）、
-- 相手へ向いて、予備動作の間は足元に範囲を描き（味方軍の色）、判定の時刻ごとに形の中の敵軍の下忍の個体へ威力 × 攻撃力を
-- 当て（のけぞり・吹き飛ばしも型のまま。当て方は上忍の個体と同じ JoninKotaiService.hitKarada）、後隙が明けたら続きの型
-- （Tsugi）か、Kata 節の Interval の後の次の型へ。
-- 型の間は歩かない（minaosu が進めない）。踏み込み（Fumikomi）と追従（Tsuibi）のある型（アトザの通常の 3 段。#206 の PM判断
-- 2026-11-29 13:10「踏み込みと追従は伊賀1 の値で入れる」）は、上忍の個体と同じ FumikomiDosa で、予備動作の前半だけ相手の方へ
-- 向き直り、判定の前に相手の方へ踏み込む（壁・道の障壁の手前と、相手の体へ食い込む手前で止まる）。波（Nami）は使わない。
-- 敵軍の将（独立した軍団として動く人物だけ）へは、1 つの型で形の中の一番近い 1 人に 1 回、いつもの小さい威力（Shinro の ShoDamage）だけを当て、
-- 残りの体力を 1 より下へ減らさない（Tsuiju.shoHeDamageOf。とどめはプレイヤーに残す）。撃破はプレイヤーの撃破数に数えない
local kataGakari = {}

-- 踏み込みの計算と体の動かし方（上忍の個体と同じもの。トップレベルのローカルを増やさないよう、ここで読む）
kataGakari.Fumikomi = require(ReplicatedStorage.Shared.Fumikomi)
kataGakari.FumikomiDosa = require(script.Parent.Parent.Combat.FumikomiDosa)
-- 踏み込んだ型の数と、最後の踏み込みの距離（確かめ用。DumpTsuiju）
kataGakari.fumikomiKazu = 0
kataGakari.fumikomiSaigo = 0

-- 窓口の SetTsuijuKata で替えた、型で戦うか（nil なら Config.luau の Tsuiju 節の Kata の Suru。比べる確認用）
kataGakari.kirikae = nil :: boolean?

-- 人物 id が今、型で戦うか（型を持ち、窓口で切っていない）
function kataGakari.surukaOf(id: string): boolean
	return kataGakari.kirikae ~= false and Tsuiju.kataMotsuka(id)
end

-- 予備動作の足元の範囲を描く（描き直す）。踏み込む型は、踏み込める距離 allowed の分だけ判定の原点を前へ出し、届く先を伸ばす
-- （上忍の個体の drawAreas と同じ決まり。Fumikomi.haniOf）
function kataGakari.egaku(karada: Karada, run: KataRun, look: Vector3, allowed: number)
	for _, area in run.areas do
		area:Destroy()
	end
	table.clear(run.areas)
	local lifetime = run.startedAt + run.timeline.Startup - os.clock()
	if lifetime <= 0 then
		return
	end
	local position = karada.root.Position
	local times = Kata.hitTimesOf(run.timeline)
	for index, hit in run.entry.def.Hits do
		local hani = kataGakari.Fumikomi.haniOf(run.plan, times[index] or {}, allowed)
		local shape = HitShape.fromDef(hit.Shape, Config.Hitbox.Height)
		if hani.extend > 0 then
			if shape.kind == "Box" then
				shape.range += hani.extend
			elseif shape.kind == "Line" then
				shape.length += hani.extend
			end
		end
		local origin = HitShape.rotate({ position = position + look * hani.offset, look = look }, hit.Yaw or 0)
		for _, part in Vfx.area(shape, origin, run.groundY, Colors.Gun[GUN], lifetime, false) do
			table.insert(run.areas, part)
		end
	end
end

-- 踏み込みか追従のある型なら、相手 aite の体の方へ踏み込みを始める（上忍の個体の startRun と同じ決まり）
function kataGakari.fumikomu(kiroku: Kiroku, karada: Karada, run: KataRun, aite: Instance?, stamp: number)
	local def = run.entry.def
	-- 型の速さの写しがあれば、踏み込む距離は同じで区間だけが縮み、向き直りはその分だけ速くなる（上忍の個体の startRun と同じ）
	local plan, lockAt, tsuibiBai = Kata.fumikomiOf(def, run.timeline, nil, run.utsushi)
	local tsuibi = def.Tsuibi or 0
	run.plan = plan
	if #plan == 0 and not (tsuibi > 0 and lockAt > 0) then
		return
	end
	local target: BasePart? = nil
	if aite and aite:IsA("Model") then
		local root = aite:FindFirstChild("HumanoidRootPart")
		target = if root and root:IsA("BasePart") then root else aite.PrimaryPart
	end
	local dosa = kataGakari.FumikomiDosa.start({
		root = karada.root,
		radius = KARADA_RADIUS,
		standHeight = karada.humanoid.HipHeight + karada.root.Size.Y / 2,
		group = CollisionGroups.MIKATAGUN,
		look = run.look,
		startedAt = run.startedAt,
		plan = plan,
		aite = target,
		tsuibi = tsuibi,
		tsuibiSokudo = Config.Kata.TsuibiSokudo * tsuibiBai,
		lockAt = lockAt,
		passable = if MichiShohekiService.isActive()
			then function(x: number, z: number): boolean
				return MichiShohekiService.contains(x, z)
			end
			else nil,
		alive = function(): boolean
			return kiroku.kata == run and stamp == kai and kiroku.karada == karada and not kiroku.taoreta
		end,
		onAim = function(newLook: Vector3, allowed: number?)
			if kiroku.kata ~= run then
				return
			end
			run.look = newLook
			if allowed ~= nil then
				run.allowed = allowed
			end
			kataGakari.egaku(karada, run, newLook, run.allowed)
		end,
	})
	run.dosa = dosa
	run.look = dosa.look
	run.allowed = dosa.allowed
	if #plan > 0 then
		kataGakari.fumikomiKazu += 1
	end
end

function kataGakari.owaru(kiroku: Kiroku, karada: Karada, run: KataRun)
	if kiroku.kata ~= run then
		return
	end
	kiroku.kata = nil
	karada.model:SetAttribute(Kusari.AT, nil)
	local dosa = run.dosa
	if dosa then
		kataGakari.fumikomiSaigo = dosa.moved
		kataGakari.FumikomiDosa.stop(dosa)
	end
	for _, area in run.areas do
		area:Destroy()
	end
	Ugoki.kesu(karada.model)
end

-- 出している型を途中でやめる（のけぞった・飛ばされた。上忍の個体の cancelRun と同じ）。予兆の範囲・踏み込み・人物ごとの動きを
-- 片付け、流している型のモーションを止め、Kata 節の Interval の後に次の型を選べるようにする。まだ出していない判定は当たらない
-- （ateru が出している型かを見る）。やめたら true
function kataGakari.yameru(kiroku: Kiroku, karada: Karada, now: number): boolean
	local run = kiroku.kata
	if not run then
		return false
	end
	kataGakari.owaru(kiroku, karada, run)
	local track = run.track
	if track then
		track:Stop(Config.GeninMotion.ActionFade)
	end
	kiroku.kataTsugiAt = Kata.nextTime(now, math.random())
	return true
end

function kataGakari.ateru(kiroku: Kiroku, karada: Karada, run: KataRun, hit: Config.HitDef, stamp: number)
	if
		stamp ~= kai
		or kiroku.karada ~= karada
		or kiroku.kata ~= run
		or kiroku.taoreta
		or ochita(karada)
		or StageService.getPhase() ~= "Battle"
	then
		return
	end
	local id = kiroku.hito.id
	-- 判定は、この判定までの踏み込みを済ませた位置から出す（上忍の個体と同じ）
	if run.dosa then
		kataGakari.FumikomiDosa.settle(run.dosa, os.clock())
	end
	local shape = HitShape.fromDef(hit.Shape, Config.Hitbox.Height)
	local origin = HitShape.rotate({ position = karada.root.Position, look = run.look }, hit.Yaw or 0)
	-- 人物の型の見た目のある型は、クライアントが描くので仮の光の箱を出さない（上忍の個体の ateru と同じ。#575）
	if not (hit.Mitame and Vfx.mitame(hit.Mitame, shape, origin)) and not run.entry.def.Enshutsu then
		Vfx.shape(shape, origin, Colors.Gun[GUN], 0.82)
	end
	local power = hit.Power * Tsuiju.kataKogekiOf(id)
	local targets: { HitShape.Target<Model> } = {}
	for _, target in aiteList() do
		if not target.sho then
			table.insert(targets, { ref = target.ref, position = target.position, radius = target.radius })
		end
	end
	-- 下忍の体へは、上忍と首領の個体の型と同じ当て方（JoninKotaiService.hitKarada。威力のままのダメージ・判定の反応・白い光・
	-- 命中の音）で当てる
	for _, target in Hitbox.query(shape, origin, targets) do
		if JoninKotaiService.hitKarada(target.ref, origin.position, power, hit, id) then
			kiroku.atari += 1
			if not EnemyService.isAlive(target.ref) then
				kiroku.gekiha += 1
			end
		end
	end
	-- 敵軍の将の個体。味方軍の将の加勢の型と同じ当て方（JoninKotaiService.shoWoUtsu。
	-- 判定の反応・白い光・命中の音。#215・#685）で当て、とどめは刺さない。1 つの型で当てる将は、形の中の
	-- 一番近い 1 人だけ・1 回だけ（#206 の PM判断 2026-11-29 13:10 の線。型の範囲に将が 3 人入ると 3 人に当たり、味方だけの将への
	-- 合計が単発の攻撃の 1.5 倍を超えた = 2026-11-29 の Studio の罠の段で 60 秒に 164 回。#197「味方の強さは今のまま」）
	if next(run.shoAteta) == nil then
		local shoTargets: { HitShape.Target<Model> } = {}
		for _, target in aiteList() do
			if target.sho then
				table.insert(shoTargets, { ref = target.ref, position = target.position, radius = target.radius })
			end
		end
		-- 当たりは原点に近い順に返る（Hitbox.query）ので、先頭が一番近い将
		local chikai = Hitbox.query(shape, origin, shoTargets)[1]
		local sho = if chikai then JoninKotaiService.idOf(chikai.ref) else nil
		local jonin = if sho then JoninService.get(sho) else nil
		if sho and jonin then
			local ryo = Tsuiju.shoHeDamageOf(jonin.health, Config.Tsuiju.Shinro.ShoDamage)
			run.shoAteta[sho] = true
			if ryo > 0 then
				local kogekiShurui = Kata.kogekiOf(run.entry.def)
				local ataeta = JoninKotaiService.shoWoUtsu(sho, ryo, origin.position, "Hito:" .. id, hit, kogekiShurui)
				if ataeta > 0 then
					kiroku.atari += 1
					kiroku.shoAtari += 1
					kiroku.shoDamage += ataeta
				end
			end
		end
	end
end

function kataGakari.dasu(kiroku: Kiroku, karada: Karada, entry: Kata.Entry, look: Vector3, now: number, aite: Instance?)
	local id = kiroku.hito.id
	local def = entry.def
	-- 型の速さ（人物の標準の速さ。Kata.hitoHayasaOf）は上忍の個体と同じく写しを体に書き、骨の動きと型の見た目が同じ秒で引く
	local hayasa = Kata.hitoHayasaOf(id, nil)
	local timeline = Kata.timelineOf(def, Tsuiju.kataHayasaOf(id), hayasa)
	local utsushi = Kata.utsushiOf(def, Tsuiju.kataHayasaOf(id), hayasa)
	require(ReplicatedStorage.Shared.KataHayasa).kaku(karada.model, utsushi)
	local duration = ActionState.duration(timeline)
	local run: KataRun = {
		entry = entry,
		look = look,
		areas = {},
		shoAteta = {},
		timeline = timeline,
		utsushi = utsushi,
		startedAt = os.clock(),
		groundY = 0,
		plan = {},
		allowed = 0,
		track = nil,
		-- 明示的に耐える型と、踏ん張る間に出し始めた型は、判定の終わりまで踏ん張る（上忍の個体の startRun と同じ）
		taeruMade = Hirumi.kataTaeruMade(
			Hanno.hirumiJotaiOf(karada.body),
			os.clock(),
			def.Taeru == true,
			timeline.Startup + timeline.Active
		),
	}
	local stamp = kai
	kiroku.kata = run
	-- 人物の型の見た目（Enshutsu）か派手さの層（KataHade）のある型は、上忍の個体と同じ Attribute を体に書き、クライアントの
	-- KataEnshutsuController が同じ描き手で描く（#575。攻撃の速さは付いてくる人物の型の速さ）
	if def.Enshutsu or require(ReplicatedStorage.Shared.KataHade).jinbutsuOf(entry.id) ~= nil then
		karada.model:SetAttribute(Kusari.KATA, entry.id)
		karada.model:SetAttribute(Kusari.BAI, Tsuiju.kataHayasaOf(id))
		karada.model:SetAttribute(Kusari.AT, workspace:GetServerTimeNow())
	else
		karada.model:SetAttribute(Kusari.AT, nil)
	end
	kiroku.kataKazu += 1
	kiroku.kataSaigo = entry.id
	kiroku.kogekiAt = now
	kiroku.kogekiKazu += 1
	local machi = Kata.machiByoOf(def, id)
	if machi then
		local hyo = kiroku.kataMachi or {}
		hyo[entry.id] = now + duration + machi
		kiroku.kataMachi = hyo
	end
	-- 相手へ向いて、その場で止まる
	local here = karada.root.Position
	if not karada.root.Anchored then
		karada.root.CFrame = CFrame.lookAt(here, here + look)
	end
	karada.humanoid:MoveTo(here)
	-- 踏み込みと、予備動作の前半の追従（型に Fumikomi・Tsuibi のある型だけ。#206）
	run.groundY = here.Y - karada.humanoid.HipHeight - karada.root.Size.Y / 2
	kataGakari.fumikomu(kiroku, karada, run, aite, stamp)
	-- 予備動作の足元の範囲（味方軍の色。予備動作が明けるまで。踏み込む型は踏み込む分だけ前へ伸ばす）
	kataGakari.egaku(karada, run, run.look, run.allowed)
	-- 型のモーション。公開したクリップのある人物（アトザ）はそれを流し、人物ごとの骨の動き（Ugoki.luau）のある型はそれを書く
	-- どちらも無い型は、人物の攻撃の動き（Ugoki の Kogeki）で代える
	local content, source = Motions.chooseKata(MotionPlayer.tests(), id, entry.id, "Bone")
	local ima = workspace:GetServerTimeNow()
	local bai = if def.Tosoku then nil else Tsuiju.kataHayasaOf(id)
	if
		Ugoki.kataWo(karada.model, id, entry.id, ima, bai) or (not content and Ugoki.kogekiWo(karada.model, id, ima))
	then
		content = nil
	end
	if content then
		local track = trackOf(karada, content)
		track.Priority = Enum.AnimationPriority.Action
		MotionPlayer.play(track, {
			source = source,
			duration = duration,
			fade = Config.GeninMotion.ActionFade,
			looped = false,
			hold = false,
			times = if Motions.ownKataOf(id, entry.id, "Bone") then KogekiYotei.timesOf(timeline) else nil,
		})
		run.track = track
	end
	for _, scheduled in ActionState.hits(timeline) do
		task.delay(scheduled.at, kataGakari.ateru, kiroku, karada, run, scheduled.hit, stamp)
	end
	task.delay(duration, function()
		if kiroku.kata ~= run then
			return
		end
		kataGakari.owaru(kiroku, karada, run)
		if stamp ~= kai or kiroku.karada ~= karada or kiroku.taoreta or ochita(karada) then
			return
		end
		-- 続きのある型（Tsugi）は、相手がまだ間合いにいれば続けて出す。無ければ Kata 節の Interval の後に次の型
		local owari = os.clock()
		local position = karada.root.Position
		local mato: { Tsuiju.Mato } = {}
		local aiteRetsu = aiteList()
		for index, target in aiteRetsu do
			mato[index] = { x = target.position.X, z = target.position.Z, radius = target.radius }
		end
		local ban, kyori = Tsuiju.kataAiteOf(position.X, position.Z, mato)
		local tsugi = if ban and StageService.getPhase() == "Battle" then Tsuiju.kataTsugiOf(id, def, kyori) else nil
		if ban and tsugi then
			local item = mato[ban]
			local muki = Vector3.new(item.x - position.X, 0, item.z - position.Z)
			kataGakari.dasu(
				kiroku,
				karada,
				tsugi,
				if muki.Magnitude > 0.1 then muki.Unit else run.look,
				owari,
				aiteRetsu[ban].ref
			)
		else
			kiroku.kataTsugiAt = Kata.nextTime(owari, math.random())
		end
	end)
end

function kataGakari.kogeki(kiroku: Kiroku, karada: Karada, now: number)
	-- 防いで構えを解く判断の後（Kamae の hangeki）は、構えのままでも型の間隔を待たずに反撃を選ぶ（上忍の個体の fight と同じ）
	-- 印は読んだらすぐ消す（のけぞり・倒れた・型の最中で出せなければ、その反撃は無くなる。上忍の個体と同じ）
	local hangeki = karada.hangeki == true
	karada.hangeki = nil
	if
		kiroku.taoreta
		or kiroku.kata
		or (not hangeki and (now < kiroku.kataTsugiAt or kamaeChu(karada)))
		or StageService.getPhase() ~= "Battle"
		or Hanno.busy(karada.body, now)
	then
		return
	end
	local id = kiroku.hito.id
	local here = karada.root.Position
	local targets = aiteList()
	local mato: { Tsuiju.Mato } = {}
	for index, target in targets do
		mato[index] = { x = target.position.X, z = target.position.Z, radius = target.radius }
	end
	local ban, kyori = Tsuiju.kataAiteOf(here.X, here.Z, mato)
	local saki: Vector3? = if ban then targets[ban].position else nil
	local aiteRef: Instance? = if ban then targets[ban].ref else nil
	-- 反撃は、防いだ型を出した敵軍の将へ向ける
	local shoModel = if hangeki and karada.hangekiSho then JoninKotaiService.modelOf(karada.hangekiSho) else nil
	local shoRoot = if shoModel then shoModel:FindFirstChild("HumanoidRootPart") else nil
	if shoModel and shoRoot and shoRoot:IsA("BasePart") then
		saki = shoRoot.Position
		aiteRef = shoModel
		-- 将の体の幅は人物の体と同じ程度とみなして、体の縁までの距離にする（kataAiteOf と同じ測り方）
		kyori = math.max(
			Vector3.new(shoRoot.Position.X - here.X, 0, shoRoot.Position.Z - here.Z).Magnitude - KARADA_RADIUS,
			0
		)
	end
	if not saki then
		return
	end
	local entries = Tsuiju.kataListOf(id)
	-- 出てから初めて選べるまでの秒数（HajimeMachi）は、最初に相手を見つけた時から数える
	local machi = kiroku.kataMachi
	if not machi then
		machi = Kata.machiOf(entries, now, id)
		kiroku.kataMachi = machi
	end
	-- 反撃は届くチャージの型から選ぶ（型ごとの待ちは縮めない）。届く型が無ければ、ふだんの決まりのまま下で選ぶ
	local kataId = if hangeki
		then Kata.choose(TekiGuard.chargeOf(Config.TekiGuard, entries), kyori, math.random(), machi, now)
		else nil
	local kazu = Kamae.kazuOf(id)
	if hangeki then
		kazu.saigoHangeki = kataId or "Nashi"
		if kataId then
			kazu.hangeki[kataId] = (kazu.hangeki[kataId] or 0) + 1
			Kamae.yameru(karada, now)
		else
			kazu.hangekiNashi += 1
			if now < kiroku.kataTsugiAt or kamaeChu(karada) then
				return
			end
		end
	end
	kataId = kataId or Kata.choose(entries, kyori, math.random(), machi, now)
	local entry: Kata.Entry? = nil
	for _, kouho in entries do
		if kouho.id == kataId then
			entry = kouho
		end
	end
	if not entry then
		return
	end
	local muki = Vector3.new(saki.X - here.X, 0, saki.Z - here.Z)
	kataGakari.dasu(
		kiroku,
		karada,
		entry,
		if muki.Magnitude > 0.1 then muki.Unit else karada.root.CFrame.LookVector,
		now,
		aiteRef
	)
	-- 反撃の型は判定の終わりまで通常の当たりでのけぞらない（上忍の個体の反撃と同じ）
	local run = kiroku.kata
	if hangeki and run and run.entry == entry then
		run.taeruMade = run.startedAt + Kata.hanteiOwariOf(entry.def, run.timeline, Tsuiju.kataHayasaOf(id))
	end
end

-- 体 karada の持ち主の記録（出し直した後の古い体と、片付けた後は nil）
local function kirokuOf(karada: Karada): Kiroku?
	for _, kiroku in kirokuList do
		if kiroku.karada == karada then
			return kiroku
		end
	end
	return nil
end

-- ガードの構えの動き（Combat/Kamae。上忍の個体と同じ部品）に渡す、人物の体の側の決まり。型を出している間と倒れた後は
-- 構えない（型をキャンセルして構えない。上忍の個体と同じ）。
-- 1 回でも防いで解いたら反撃する（2026-12-15 の本人の依頼。前は 2026-12-02 の判断で出さなかった）。選ぶのは kataGakari.kogeki で、
-- TekiGuard 節の Charge の型だけ（はめの見張りの固有の無双は無い）。型で戦わない人物は、ふだんの単発の攻撃のまま
local kamaeYado: Kamae.Yado = {
	iru = function(mi: Kamae.Mi): boolean
		local kiroku = kirokuOf(mi :: any)
		return kiroku ~= nil and not kiroku.taoreta and not ochita(mi :: any)
	end,
	riyu = function(mi: Kamae.Mi, now: number): string?
		local kiroku = kirokuOf(mi :: any)
		if not kiroku or kiroku.taoreta or ochita(mi :: any) then
			return "Taore"
		end
		return Kamae.riyuOf(mi, now, kiroku.kata ~= nil, nil)
	end,
	yamesaseru = function(_mi: Kamae.Mi, _now: number, _kamaeru: boolean) end,
	trackOf = function(mi: Kamae.Mi, content: string): AnimationTrack
		return trackOf(mi :: any, content)
	end,
	-- 反撃を出すのは型で戦う骨の体だけ（kataGakari.kogeki が印を読む。ほかの体は解く前の Tsunagi も待たない）
	hangekiSuru = function(mi: Kamae.Mi): boolean
		local karada = mi :: any
		return karada.hone == true and kataGakari.surukaOf(karada.id)
	end,
	fuseida = nil,
}

-- 体力が 0 になった人物の体を、その場に寝かせる（上忍と首領の個体が倒れたときと同じ。JoninKotaiService の onDefeated。#215。
-- 前は立ったまま止まった）。出している型とガードの構えをやめ、Humanoid の体力を 0 にして、骨の体はその場で倒れる
-- モーションで倒して寝たまま残す（Hanno.nekasu。飛んでいる・倒れている間なら、着地して寝たまま残る）。Humanoid の体力は
-- ここでだけ書く（倒れた体の印。反応の部品 Combat/Hanno と構え Combat/Kamae が読む。Dead の状態は切ってあるので、
-- エンジンは倒れた扱いにしない。人物の体力は記録のまま）。R15 の仮の見た目は、Dead の状態にしないので立ったまま止まる
function nekaseru(kiroku: Kiroku, karada: Karada)
	local now = os.clock()
	kataGakari.yameru(kiroku, karada, now)
	Kamae.yameru(karada, now)
	karada.humanoid:MoveTo(karada.root.Position)
	karada.humanoid.Health = 0
	if karada.hone then
		Hanno.nekasu(karada.body, now)
	end
end

-- 敵軍の将の個体 shoId が型 kataId を出し始めた（JoninKotaiService.kataStarted）。その型が届く距離にいて、将の方を向いている
-- 人物は、ガードを 1 回引く（機会の決まりと率は、敵軍の将がプレイヤーの攻撃の段の開始で引くのと同じ TekiGuard.kikai・
-- Kamae.ritsuOf。#108）。防げない種類の型（無双）は機会にしない
local function onTekiKata(shoId: string, kataId: string)
	local params = Config.TekiGuard
	local entry = Kata.get(kataId)
	local jonin = JoninService.get(shoId)
	local model = JoninKotaiService.modelOf(shoId)
	local shoRoot = if model then model:FindFirstChild("HumanoidRootPart") else nil
	if
		not entry
		or not jonin
		or jonin.gun == GUN
		or not shoRoot
		or not shoRoot:IsA("BasePart")
		or StageService.getPhase() ~= "Battle"
		-- 敵の無双はガードできない（TekiGuard 節の Fusegu の Musou が false）。残す（本人 2026-12-02）: 上忍と首領の個体が
		-- プレイヤーの奥義を防がないのと同じ表を読む。プレイヤーのガードとは別の決まり
		or not TekiGuard.fusegeru(params, Kata.kogekiOf(entry.def))
	then
		return
	end
	-- 将の型の速さ（強さの組の欄 KataHayasa。#426）も、将の個体が出す秒と同じに掛ける
	local timeline = Kata.timelineOf(entry.def, jonin.stats.AttackSpeed, Kata.hitoHayasaOf(jonin.id, jonin.tsuyosa))
	local aite = shoRoot.Position
	local muki = shoRoot.CFrame.LookVector
	local mitooshi = JoninKotaiService.mitooshiOf(GUN)
	local now = os.clock()
	for _, kiroku in kirokuList do
		local karada = kiroku.karada
		if not karada or kiroku.taoreta or ochita(karada) then
			continue
		end
		-- 届く距離で向き合っていて、壁や岩の向こうでない将だけが機会（Kamae.kikaiKa。見通しは味方軍の将の個体と同じ。#215）
		if Kamae.kikaiKa(karada, timeline, aite, muki, mitooshi) then
			karada.hangekiSho = shoId
			Kamae.hiku(kamaeYado, karada, now, Kamae.ritsuOf(karada.id, false, true), math.random())
		end
	end
end

-- 人物の体が、当たり hit の反応を始める（のけぞり・吹き飛び・打ち上げ・ダウン・起き上がり）。決まりは上忍の個体と同じ
-- （Combat/ShoUke。JoninKotaiService の onDamaged）: 下忍の体の斬りは、飛んでいる・倒れている・起き上がる間はダメージだけ、
-- 立っていれば押し戻すだけ。ほかの当たりは、のけぞりの窓でのけぞるか踏ん張るかを決め、吹き飛ばしと打ち上げは飛ぶ。
-- 反応の最中になったら出している型をやめ、のけぞりの窓が踏ん張る間に入ったら次の型を選べる時刻を早める。
-- 倒れた人（体力 0）と、体を出し直した後の古い体には何もしない
local function hannoSuru(kiroku: Kiroku, karada: Karada, hit: ShoUke.Hit)
	if kiroku.karada ~= karada or kiroku.taoreta or ochita(karada) then
		return
	end
	local body = karada.body
	local kazu = kiroku.hannoKazu
	if not ShoUke.hannoSuru(body, hit) then
		kazu.dake = (kazu.dake or 0) + 1
		return
	end
	-- 下忍の斬り（押し戻すだけ）は Oshi に数え、のけぞりの攻撃（Flinch）と分ける
	local shurui = if hit.dakeIfBusy then "Oshi" else hit.reaction
	kazu[shurui] = (kazu[shurui] or 0) + 1
	local now = os.clock()
	local run = kiroku.kata
	local taeruMade = if run then run.taeruMade else nil
	local kekka = ShoUke.react(body, hit, now, false, taeruMade ~= nil and now < taeruMade)
	if Hanno.busy(body, now) then
		if kataGakari.yameru(kiroku, karada, now) then
			kazu.kataYame = (kazu.kataYame or 0) + 1
		end
		-- のけぞればガードの構えは解ける（上忍の個体と同じ）
		Kamae.yameru(karada, now)
	end
	if kekka then
		-- 踏ん張る間に入った後に次の型を選べるまでの秒も、体の入れ物と同じ窓から引く
		kiroku.kataTsugiAt =
			Hirumi.tsugiKata(ShoUke.hirumiOf(Tsuiju.shuryoKakuKa(kiroku.hito.teigi)), kiroku.kataTsugiAt, kekka)
	end
end

-- 近くの敵軍の個体を攻撃する（Config.luau の Tsuiju 節の Kogeki。決まりは Tsuiju.luau）。付いてくる前（拠点に立つ間）も
-- 後も、間隔が空いていれば一番近い個体へ向き、下忍の攻撃のモーションを流して、斬る瞬間にまだ届けばダメージを与える。
-- 攻撃した人を渡さないので、プレイヤーの撃破数には数えない。歩いている間は向きを変えない（歩く向きのまま振る）。
-- 相手は aiteList（敵軍の下忍と将の個体）。将への威力は Shinro の ShoDamage で、将の防御で
-- 軽減する（JoninService.damage）。当たった下忍と将の反応・白い光・命中の音は、上忍と首領の個体と同じ当て方
-- （JoninKotaiService の hitKarada・shoWoUtsu。#215）。型と同じく、将の残りの体力を 1 より下へ減らさない
-- （Tsuiju.shoHeDamageOf。とどめはプレイヤーに残す。#214）
local function kogeki(kiroku: Kiroku, karada: Karada, now: number)
	-- 型で戦う人物（骨の体だけ。型のモーションは骨の体のもの）は、単発の攻撃の代わりに型を出す（#206・#207）
	if karada.hone and kataGakari.surukaOf(kiroku.hito.id) then
		kataGakari.kogeki(kiroku, karada, now)
		return
	end
	if
		kiroku.taoreta
		or not Tsuiju.kogekiDekiruka(kiroku.kogekiAt, now)
		or StageService.getPhase() ~= "Battle"
		or Hanno.busy(karada.body, now)
		or kamaeChu(karada)
	then
		return
	end
	local here = karada.root.Position
	local targets = aiteList()
	local mato: { Tsuiju.Mato } = {}
	for index, target in targets do
		mato[index] = { x = target.position.X, z = target.position.Z, radius = target.radius }
	end
	local ban = Tsuiju.kogekiAiteOf(here.X, here.Z, mato)
	if not ban then
		return
	end
	local target = targets[ban]
	kiroku.kogekiAt = now
	kiroku.kogekiKazu += 1
	if karada.humanoid.MoveDirection.Magnitude < 0.1 and not karada.root.Anchored then
		local saki = Vector3.new(target.position.X, here.Y, target.position.Z)
		if (saki - here).Magnitude > 0.1 then
			karada.root.CFrame = CFrame.lookAt(here, saki)
		end
	end
	local body: Motions.Body? = if karada.hone then "Bone" else nil
	local content = Motions.geninContentOf("Attack", body)
	local source = Motions.geninSourceOf("Attack", body)
	-- 骨の体の人物は、人物ごとの攻撃の動き（#194。Ugoki.luau。その人物のために作った骨の動き）にする。公開したクリップは
	-- 流さず、動きの名前と始めた時刻を体に書いて、全員の画面の UgokiController が骨に書く。当たりは変えない
	if karada.hone and Ugoki.kogekiWo(karada.model, kiroku.hito.id, workspace:GetServerTimeNow()) then
		content = nil
	end
	if content then
		local track = trackOf(karada, content)
		track.Priority = Enum.AnimationPriority.Action
		MotionPlayer.play(track, {
			source = source,
			fade = Config.GeninMotion.ActionFade,
			endFade = Config.GeninMotion.AttackEndFade,
			looped = false,
			hold = false,
		})
	end
	local stamp = kai
	local model = target.ref
	local radius = target.radius
	local sho = target.sho
	task.delay(Config.Tsuiju.Kogeki.KiruMa, function()
		if
			stamp ~= kai
			or kiroku.karada ~= karada
			or ochita(karada)
			or kiroku.taoreta
			or Hanno.busy(karada.body, os.clock())
		then
			return
		end
		local now2 = karada.root.Position
		if sho then
			-- 敵軍の将の個体（出ているモデルが同じで、まだ届く間だけ）
			local root = if JoninKotaiService.modelOf(sho) == model
				then model:FindFirstChild("HumanoidRootPart")
				else nil
			if not root or not root:IsA("BasePart") then
				return
			end
			local there = root.Position
			if not Tsuiju.todokuka(there.X - now2.X, there.Z - now2.Z, radius) then
				return
			end
			-- とどめは刺さない（型と同じ決まり。斬る瞬間の体力で決める。残りが 1 以下なら当てない）
			local jonin = JoninService.get(sho)
			local ryo = if jonin then Tsuiju.shoHeDamageOf(jonin.health, Config.Tsuiju.Shinro.ShoDamage) else 0
			if ryo <= 0 then
				return
			end
			local kogekiDef = Config.Tsuiju.Kogeki
			local amount = JoninKotaiService.shoWoUtsu(
				sho,
				ryo,
				now2,
				"Hito:" .. kiroku.hito.id,
				{ Reaction = kogekiDef.Reaction, Knockback = kogekiDef.Knockback },
				Kata.kogekiOf(nil)
			)
			if amount > 0 then
				kiroku.atari += 1
				kiroku.shoAtari += 1
				kiroku.shoDamage += amount
			end
			return
		end
		local there = EnemyService.positionOf(model)
		if not there then
			return
		end
		if not Tsuiju.todokuka(there.X - now2.X, there.Z - now2.Z, radius) then
			return
		end
		-- 型と同じく、上忍と首領の個体の当て方で当てる（反応・白い光・命中の音。#215）。威力は Damage のまま（防御 0 なので
		-- 与ダメージも同じ）、反応は Kogeki の Reaction・Knockback。将の ID は添えない（兵数の減少の出どころは今までどおり）
		local params = Config.Tsuiju.Kogeki
		local atari = { Reaction = params.Reaction, Knockback = params.Knockback }
		if JoninKotaiService.hitKarada(model, now2, params.Damage, atari, nil) then
			kiroku.atari += 1
			if not EnemyService.isAlive(model) then
				kiroku.gekiha += 1
			end
		end
	end)
end

-- 同行する首領（Stages.luau の shuryoDoko。#159）を 1 回進める。首領のとどまる範囲の中心を、相手 aite の後ろの並びの位置
-- （Tsuiju 節の Doko の Ban。道の障壁の範囲の中へ寄せる）へ移す。相手との間に閉じた門の壁の線がある間は動かさない
-- （門を越えて移さない。門が開くか、相手が同じ側へ来るまで、首領は今の範囲にとどまる）。回数を数える
local dokoKazu = { susunda = 0, mon = 0, butai = 0, butaiSusunda = 0 }
-- 独立した軍団のステージで首領を進める間の、とどまる範囲の中心・前に進めた時刻・進路の種類と先・向かっている将
local dokoJotai: {
	ichi: Tsuiju.Point?,
	at: number?,
	shinro: string?,
	mokuhyo: string?,
	sho: string?,
	-- 首領の直属の部隊（足した部隊の ID。足す前は nil）・残りの兵数・向かっている敵軍の部隊・最後に渡した行き先
	butai: string?,
	heisu: number?,
	butaiAite: string?,
	butaiSaki: Vector3?,
	-- 最後に渡した行き先で、落石の岩を迂回させたか（#334）
	butaiUkai: boolean?,
} =
	{}

-- 倒れていない出撃メンバーの位置
local function memberPoints(): { { x: number, z: number } }
	local points = {}
	for _, player in StageService.getMembers() do
		local character = player.Character
		local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
		local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
		if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then
			table.insert(points, { x = root.Position.X, z = root.Position.Z })
		end
	end
	return points
end

-- 人物の部隊（Stages.luau の goeiButai。#159 の PM判断 2026-11-21 18:58）を 1 回進める。まだ無ければ、付いてくる前に立つ位置へ
-- 兵 Tsuiju 節の Butai の Heisu の部隊を足す（将なし・帳簿の外。1 回だけで、全滅しても足し直さない。付いてくる状態を
-- 切り替えても、同じ部隊のまま兵数を持ち越す）。出撃メンバー points の誰かが範囲にいる間だけ交戦させる（離れている間は
-- 兵が減らない）。
-- 部隊は役割と行き先を自分で選ぶ（#197。Tsuiju.butaiYakuwariOf）。付いてくる前は立つ位置の近くの敵軍の部隊へ向かい、
-- いなければ立つ位置を守る。付いてきてからは、追う相手 aite の近くの敵軍の部隊へ加勢し、いなければ相手の後ろの並びの位置へ
-- 集まる。追う相手が遠くへ離れたら、交戦をやめて追う。部隊と行き先の間に閉じた門の壁の線 kabe があれば動かさない
-- （門を越えて移さない）。門の向こう・潜んでいる伏兵・増援の部隊は相手にしない。回数を数える
local butaiKazu = { tashita = 0, susunda = 0, mon = 0, ridatsu = 0, kasei = 0 }
local function butaiSusumeru(
	kiroku: Kiroku,
	points: { { x: number, z: number } },
	kabe: { number },
	aite: BasePart?,
	now: number
)
	local params = Config.Tsuiju.Butai
	local hito = kiroku.hito
	local butaiId = kiroku.butai
	local center = KyotenService.centerOf(hito.teigi.kyoten)
	if not butaiId then
		if now - startedAt < BUTAI_MACHI or #ButaiService.list() == 0 then
			return
		end
		if not center then
			return
		end
		local x, z = Tsuiju.tachiOf(center.x, center.z, hito.tachiBan, hito.tachiKazu)
		local added = ButaiService.add({
			id = Tsuiju.butaiIdOf(hito.id),
			gun = GUN,
			heisu = params.Heisu,
			position = { x = x, z = z },
			goei = hito.id,
			speed = Tsuiju.butaiSpeedOf(hito.id),
			-- まだ戦場に出ていない人物の部隊は、付くまで両軍総兵力に数えない（#200）
			debanMae = Tsuiju.debanMaeKa(hito.teigi.kakomare, kiroku.tsuiju),
		})
		if added then
			kiroku.butai = added.id
			kiroku.heisu = added.heisu
			butaiKazu.tashita += 1
			ButaiService.setHeisuKagen(added.id, Tsuiju.heisuKagenOf(hito.teigi.kakomare, kiroku.tsuiju))
		end
		return
	end
	local butai = ButaiService.get(butaiId)
	if not butai then
		-- 全滅して外れた（足し直さない）
		kiroku.heisu = 0
		kiroku.yakuwari = nil
		kiroku.butaiAite = nil
		return
	end
	kiroku.heisu = butai.heisu
	-- 囲まれている人物の部隊は、助けられる前は兵数も下限で止める（助けた後は外す。#159 の PM判断 2026-11-27 17:10 の do 2）
	ButaiService.setHeisuKagen(butaiId, Tsuiju.heisuKagenOf(hito.teigi.kakomare, kiroku.tsuiju))
	ButaiService.setDebanMae(butaiId, Tsuiju.debanMaeKa(hito.teigi.kakomare, kiroku.tsuiju))
	local ichi = butai.position
	local tatakau = not kiroku.taoreta and Tsuiju.chikaiKa(ichi.x, ichi.z, points, params.SentoHani)
	ButaiService.setKosenMachi(butaiId, not tatakau)
	if kiroku.taoreta then
		return
	end
	-- 相手を探す中心と、相手がいないときの行き先
	local moto: Tsuiju.Point
	local modori: Tsuiju.Point
	-- 独立した軍団として動く部隊（#197 の本人の依頼 2026-11-24）は、リーダーを追わない。今の段の目標の持ち場へ進み、
	-- 自分の近く（KaseiHani）へ来た敵軍の部隊と戦う。リーダーから離れても交戦をやめて追わない
	local mokuhyo = mokuhyoOf(kiroku)
	if mokuhyo then
		moto = { x = ichi.x, z = ichi.z }
		modori = mokuhyo
	elseif jiritsuKa(kiroku) then
		-- 目標の持ち場が決まらない間は動かさない（リーダーを追わない）
		return
	elseif kiroku.tsuiju then
		if not aite then
			return
		end
		local there = aite.Position
		local look = aite.CFrame.LookVector
		local x, z = Tsuiju.sakiOf(there.X, there.Z, look.X, look.Z, hito.ban)
		x, z = MichiShohekiService.clamp(x, z)
		moto = { x = there.X, z = there.Z }
		modori = { x = x, z = z }
	else
		if not center then
			return
		end
		local x, z = Tsuiju.tachiOf(center.x, center.z, hito.tachiBan, hito.tachiKazu)
		moto = { x = x, z = z }
		modori = moto
	end
	-- 交戦させている間だけ、近くの敵軍の部隊を相手にする（離れている間は、見えない所へ戦いに出ない）
	local teki: { Tsuiju.Teki } = {}
	if tatakau then
		for _, other in ButaiService.list() do
			if
				other.gun ~= GUN
				and other.heisu > 0
				and not other.fukuhei
				and ButaiService.zoenOf(other.id) == nil
				and not Tsuiju.hedateKa(moto.x, moto.z, other.position.x, other.position.z, kabe)
				and not Tsuiju.hedateKa(ichi.x, ichi.z, other.position.x, other.position.z, kabe)
			then
				table.insert(teki, { id = other.id, x = other.position.x, z = other.position.z })
			end
		end
	end
	local yakuwari, saki, aiteId =
		Tsuiju.butaiYakuwariOf(kiroku.tsuiju, moto, modori, ichi, teki, kiroku.butaiAite, butai.heisu)
	-- 追う相手が遠くへ離れたら、交戦をやめて追う
	local hx, hz = moto.x - ichi.x, moto.z - ichi.z
	if not mokuhyo and Tsuiju.ridatsuKa(kiroku.tsuiju, math.sqrt(hx * hx + hz * hz)) then
		local kosenAite = ButaiService.aiteListOf(butaiId)
		if #kosenAite > 0 and ButaiService.ridatsu(butaiId, params.RidatsuByo, kosenAite) then
			butaiKazu.ridatsu += 1
		end
		yakuwari, saki, aiteId = "Shugo", modori, nil
	end
	if yakuwari == "Kasei" and kiroku.yakuwari ~= "Kasei" then
		butaiKazu.kasei += 1
	end
	kiroku.yakuwari = yakuwari
	kiroku.butaiAite = aiteId
	if Tsuiju.hedateKa(ichi.x, ichi.z, saki.x, saki.z, kabe) then
		butaiKazu.mon += 1
		return
	end
	local sakiV = Vector3.new(saki.x, 0, saki.z)
	-- 持ち場・並びの位置へ進む間（向かう相手の部隊がいない間）は、落とされた落石の岩にかかる道筋を、岩を除いた迂回路に
	-- 替えさせる（#334。無限の追手と同じ口。岩の手前で止まり続けない）。敵軍の部隊へ向かう間は今までどおり
	local ukai = aiteId == nil
	local mae = kiroku.butaiSaki
	-- 岩がある間は、行き先が近くても、迂回させるかが前に渡した時と違えば渡し直す（敵軍の部隊へ向かった道筋のまま、
	-- すぐ近くの持ち場へ岩越しに進もうとしない）。岩が無い間は今までどおり
	if
		mae
		and (sakiV - mae).Magnitude <= params.Torinaoshi
		and (TsuijuService.iwaKagi == "" or kiroku.butaiUkai == ukai)
	then
		return
	end
	if ButaiService.setMokutekichi(butaiId, saki, nil, nil, aiteId, ukai) then
		kiroku.butaiSaki = sakiV
		kiroku.butaiUkai = ukai
		butaiKazu.susunda += 1
	end
end

-- 同行する首領の直属の部隊（本人の指示 2026-11-27「直属隊を持たせる」。#159 の PM判断 2026-11-21）を 1 回進める。人物の部隊と
-- 同じ形（兵 Tsuiju 節の Butai の Heisu・将なし・帳簿の外・補充なし・全滅しても足し直さない・出撃メンバーが範囲にいる間だけ
-- 交戦）で、首領のとどまる範囲の中心 chushin へ進み、自分の近く（KaseiHani）へ来た敵軍の部隊と戦う。閉じた門の壁の線は越えない
local function dokoButaiSusumeru(shuryo: string, chushin: Tsuiju.Point, speed: number, kabe: { number }, now: number)
	local params = Config.Tsuiju.Butai
	local butaiId = dokoJotai.butai
	if not butaiId then
		if now - startedAt < BUTAI_MACHI or #ButaiService.list() == 0 then
			return
		end
		local added = ButaiService.add({
			id = Tsuiju.butaiIdOf(shuryo),
			gun = GUN,
			heisu = params.Heisu,
			position = { x = chushin.x, z = chushin.z },
			goei = shuryo,
			speed = speed,
		})
		if added then
			dokoJotai.butai = added.id
			dokoJotai.heisu = added.heisu
			dokoKazu.butai += 1
		end
		return
	end
	local butai = ButaiService.get(butaiId)
	if not butai then
		dokoJotai.heisu = 0
		dokoJotai.butaiAite = nil
		return
	end
	dokoJotai.heisu = butai.heisu
	local ichi = butai.position
	local tatakau = Tsuiju.chikaiKa(ichi.x, ichi.z, memberPoints(), params.SentoHani)
	ButaiService.setKosenMachi(butaiId, not tatakau)
	local teki: { Tsuiju.Teki } = {}
	if tatakau then
		for _, other in ButaiService.list() do
			if
				other.gun ~= GUN
				and other.heisu > 0
				and not other.fukuhei
				and ButaiService.zoenOf(other.id) == nil
				and not Tsuiju.hedateKa(ichi.x, ichi.z, other.position.x, other.position.z, kabe)
			then
				table.insert(teki, { id = other.id, x = other.position.x, z = other.position.z })
			end
		end
	end
	local _, saki, aiteId =
		Tsuiju.butaiYakuwariOf(true, { x = ichi.x, z = ichi.z }, chushin, ichi, teki, dokoJotai.butaiAite, butai.heisu)
	dokoJotai.butaiAite = aiteId
	if Tsuiju.hedateKa(ichi.x, ichi.z, saki.x, saki.z, kabe) then
		return
	end
	local sakiV = Vector3.new(saki.x, 0, saki.z)
	-- 人物の部隊と同じく、首領のとどまる範囲の中心へ進む間は、岩にかかる道筋を迂回路に替えさせる（#334）
	local ukai = aiteId == nil
	local mae = dokoJotai.butaiSaki
	if
		mae
		and (sakiV - mae).Magnitude <= params.Torinaoshi
		and (TsuijuService.iwaKagi == "" or dokoJotai.butaiUkai == ukai)
	then
		return
	end
	if ButaiService.setMokutekichi(butaiId, saki, nil, nil, aiteId, ukai) then
		dokoJotai.butaiSaki = sakiV
		dokoJotai.butaiUkai = ukai
		dokoKazu.butaiSusunda += 1
	end
end

-- 部隊を率いる人物（Stages.luau の goeiButai のステージ）を 1 回進める（#197）。人物は自分の部隊の位置を陣にして、その周りの
-- 敵軍の下忍へ自分から近づいて戦い、相手がいなければ陣の自分の位置に立つ（Tsuiju.jinOf・hitoSakiOf）。部隊が全滅・門の向こう・
-- 追う相手から遠い間は、今までどおり追う相手の後ろの並びの位置（付いてくる前は立つ位置）が陣。
-- 付いてきている間の、追う相手の近くへ直接移す決まり（離れすぎ・高さの違いすぎ・並びの位置から遅れたまま）は今までと同じ。
-- 歩く先は、ほかの将・人物・プレイヤーの体と重なった分だけよける（#196。Kasanari.luau）
local function hitoSusumeru(
	kiroku: Kiroku,
	karada: Karada,
	aite: BasePart?,
	aiteName: string?,
	kabe: { number },
	now: number
)
	local hito = kiroku.hito
	local here = karada.root.Position
	kiroku.saigoIchi = { x = here.X, z = here.Z }
	local narabi: Tsuiju.Point
	-- 独立した軍団として動く人物（#197 の本人の依頼 2026-11-24）は、リーダーを追わず、直接も移さない。今の段の目標の持ち場が
	-- 並びの位置で、いつも自分の部隊の位置を陣にして部隊と歩く（部隊が全滅していれば、持ち場へ 1 人で歩く）
	local mokuhyo = mokuhyoOf(kiroku)
	if mokuhyo then
		kiroku.aite = nil
		kiroku.saki = nil
		kiroku.sakiMoto = nil
		kiroku.okureSince = nil
		narabi = mokuhyo
	elseif jiritsuKa(kiroku) then
		-- 目標の持ち場が決まらない間はその場で待つ（リーダーを追わず、直接も移さない）
		karada.humanoid:MoveTo(here)
		kiroku.aite = nil
		kiroku.saki = nil
		kiroku.sakiMoto = nil
		kiroku.okureSince = nil
		return
	elseif kiroku.tsuiju then
		kiroku.aite = aiteName
		if not aite then
			-- 追う相手がいない間はその場で待つ
			if kiroku.saki then
				karada.humanoid:MoveTo(here)
			end
			kiroku.saki = nil
			kiroku.sakiMoto = nil
			kiroku.okureSince = nil
			return
		end
		local there = aite.Position
		local moto = kiroku.sakiMoto
		local saki = kiroku.saki
		if not saki or not moto or Tsuiju.torinaosuka(there.X - moto.X, there.Z - moto.Z) then
			local look = aite.CFrame.LookVector
			local x, z = Tsuiju.sakiOf(there.X, there.Z, look.X, look.Z, hito.ban)
			x, z = MichiShohekiService.clamp(x, z)
			saki = Vector3.new(x, there.Y, z)
			kiroku.saki = saki
			kiroku.sakiMoto = there
		end
		-- 道の障壁の範囲の外へ出た体は、相手の近くへ直接移す
		if MichiShohekiService.isOutside(here.X, here.Z) then
			utsusu(kiroku, karada, aite, saki)
			return
		end
		narabi = { x = saki.X, z = saki.Z }
	else
		local center = KyotenService.centerOf(hito.teigi.kyoten)
		if not center then
			return
		end
		local x, z = Tsuiju.tachiOf(center.x, center.z, hito.tachiBan, hito.tachiKazu)
		narabi = { x = x, z = z }
	end
	-- 付いてきていて部隊が集まり直している間（Shugo）は、人物は追う相手の後ろの並びの位置を陣にして先に立ち、部隊がそこへ
	-- 集まる（直接移された人物が、後ろの部隊へ歩いて戻らない）。加勢の間（Kasei）と付いてくる前は、部隊の位置が陣
	-- 独立した軍団の人物が敵軍の将へ向かっている間（進路が Sho）は、部隊の位置ではなく将の位置を陣にして、将の個体へ自分から
	-- 近づく（2026-11-24 の Studio で、部隊が将の部隊と交戦を始める距離で止まり、人物も部隊の位置にとどまって、将から 30 ほど
	-- 離れた所で下忍とだけ戦っていた。「途中で交戦可能な敵将がいれば足を止めて戦い」）。瀕死の間は近づかない（hitoSakiOf）
	local shoHe = mokuhyo ~= nil and kiroku.shinro == "Sho"
	local butai = if kiroku.butai then ButaiService.get(kiroku.butai) else nil
	local butaiIchi: Tsuiju.Point? = if butai
			and not shoHe
			and (mokuhyo ~= nil or not (kiroku.tsuiju and kiroku.yakuwari ~= "Kasei"))
		then butai.position
		else nil
	local hedate = butaiIchi ~= nil and Tsuiju.hedateKa(butaiIchi.x, butaiIchi.z, here.X, here.Z, kabe)
	local aiteKyori: number? = nil
	if butaiIchi and kiroku.tsuiju and aite and not mokuhyo then
		local dx, dz = aite.Position.X - butaiIchi.x, aite.Position.Z - butaiIchi.z
		aiteKyori = math.sqrt(dx * dx + dz * dz)
	end
	local jin, jinButai = Tsuiju.jinOf(butaiIchi, hedate, aiteKyori, narabi)
	-- 近づく相手。敵軍の下忍と将の個体（aiteList。助けられる前も）。将へ近づくかは、味方軍の上忍と首領の
	-- 個体と同じ決まり（Engun.handanOf。#361。ほかに戦う相手 = 陣の近くの敵軍の下忍がいなければ、陣からの距離で切らない）。
	-- 将の的には、前の判断でほかに戦う相手がいなくて向かっていた将か（mukatteiru。その将より近い下忍が出るまで替えない）と、
	-- 人物から見て閉じた門の壁の線の向こうか・見通せないか（saegi。Tsuiju.shoSaegiOf。見通しは上忍と首領の個体が相手を
	-- 選ぶ時と同じ JoninKotaiService.mitooshiOf、門は進路と同じ Tsuiju.hedateKa）を書く（#361 の PM判断 2026-12-06 03:20）
	local mato: { Tsuiju.Mato } = {}
	local shoIdOf: { [number]: string } = {}
	if StageService.getPhase() == "Battle" then
		local mitooshi = JoninKotaiService.mitooshiOf(GUN)
		for index, target in aiteList() do
			local at = target.position
			local item: Tsuiju.Mato = { x = at.X, z = at.Z, radius = target.radius, sho = target.sho ~= nil }
			local sho = target.sho
			if sho then
				shoIdOf[index] = sho
				item.mukatteiru = kiroku.shoSaki == sho and kiroku.shoNerai == "AiteNashi"
				item.saegi = Tsuiju.shoSaegiOf(here.X, here.Z, at.X, at.Z, kabe, mitooshi(here.X, here.Z, at.X, at.Z))
			end
			mato[index] = item
		end
	end
	local saki, semeAite, shoNerai, handan = Tsuiju.hitoSakiOf(
		{ x = here.X, z = here.Z },
		jin,
		jinButai,
		hito.ban,
		mato,
		Tsuiju.hinshiKa(kiroku.health),
		if kataGakari.surukaOf(hito.id) then Config.Tsuiju.Kata.SemeHani else nil
	)
	kiroku.jinButai = jinButai
	kiroku.semeru = semeAite ~= nil
	kiroku.shoNerai = shoNerai
	kiroku.shoSaki = if semeAite and shoNerai then shoIdOf[semeAite] else nil
	-- 確認用（DumpTsuiju の shoHandan）: hitoSakiOf へ渡した陣・的の数と、将ごとの判断の訳・人物からの距離
	kiroku.shoHandan = { at = now, jin = jin, jinButai = jinButai, mato = #mato, handan = handan, shoIdOf = shoIdOf }
	local dx, dz = saki.x - here.X, saki.z - here.Z
	if kiroku.tsuiju and aite and not mokuhyo then
		-- 遅れは、追う相手の後ろの並びの位置へ向かっている間だけ数える（陣で戦っている間は、離れすぎと高さだけを見る）
		if jinButai or semeAite or not Tsuiju.okureteiru(math.sqrt(dx * dx + dz * dz)) then
			kiroku.okureSince = nil
		elseif not kiroku.okureSince then
			kiroku.okureSince = now
		end
		local okureSince = kiroku.okureSince
		local there = aite.Position
		local ax, az = there.X - here.X, there.Z - here.Z
		local okure = if okureSince then now - okureSince else 0
		if Tsuiju.utsusuka(math.sqrt(ax * ax + az * az), there.Y - here.Y, okure) then
			utsusu(kiroku, karada, aite, kiroku.saki or there)
			return
		end
	end
	local sx, sz = MichiShohekiService.clamp(saki.x, saki.z)
	-- 道の障壁の間は、壁を回り込む次の点へ歩く。陣・持ち場へ歩く間（近づく相手がいない間）は、落とされた落石の岩にかかる
	-- 道筋を、岩を除いた迂回路の次の点にする（#334。岩の手前で止まり続けない。岩が無い・かからない間は今までと同じ点）。
	-- 敵へ近づいている間は今までどおり（岩の向こうの相手へ、遠回りして陣から離れない。将の個体の攻めの歩きと同じ）
	local nx: number, nz: number
	if semeAite then
		nx, nz = MichiShohekiService.nextPoint(here.X, here.Z, sx, sz)
	else
		nx, nz = MichiShohekiService.nextPointUkai(here.X, here.Z, sx, sz, GUN)
	end
	local yoke, aruku = Kasanari.shoModoriSaki(
		karada.model,
		{ x = here.X, z = here.Z },
		KARADA_RADIUS,
		{ x = sx, z = sz },
		Config.Tsuiju.Tochaku,
		{ x = nx, z = nz }
	)
	if aruku then
		if yoke.x ~= nx or yoke.z ~= nz then
			nx, nz = MichiShohekiService.clamp(yoke.x, yoke.z)
		end
		karada.humanoid:MoveTo(Vector3.new(nx, here.Y, nz))
	end
end

-- 名札の文を表示名に合わせ（#200。兵数は書かない）、部隊の残りの兵数を体の Attribute の Heisu に書く（体を出し直した後も）
local function nafuda(kiroku: Kiroku, karada: Karada)
	local heisu = kiroku.heisu
	if heisu == nil then
		return
	end
	local character = Characters.get(kiroku.hito.id)
	local text = Tsuiju.nameTagOf(if character then character.displayName else kiroku.hito.id)
	if Appearance.nameTagTextOf(karada.model) ~= text then
		-- 名札は名前の符号で書く（見る画面が今の言語の名前にする。#392）。サーバーの Text は日本語の名前（上の text と同じ）
		Appearance.setNameTagText(karada.model, Tsuiju.nameTagOf(Characters.nameFugoOf(kiroku.hito.id)))
	end
	if karada.model:GetAttribute("Heisu") ~= heisu then
		karada.model:SetAttribute("Heisu", heisu)
	end
end

-- 人物を、味方軍の将と同じ形でミニマップと詳細へ載せる（#216。載せるかと値は Tsuiju.shoOf、置き場は上忍と首領と同じ
-- JoninService）。位置は体の今の位置（体が無ければ最後にいた位置）、率いる部隊は残っている間だけ。載せない間は外す
local function noseSho(kiroku: Kiroku)
	local id = kiroku.hito.id
	-- 軍は、載せる前（出番の前の人物）から登録しておく（付いた直後の台詞の名前にも軍の色が付く。JoninService.gunOf）
	JoninService.setHitoGun(id, GUN)
	local karada = kiroku.karada
	local ichi = kiroku.saigoIchi
	if karada then
		local position = karada.root.Position
		ichi = { x = position.X, z = position.Z }
	end
	local butaiId = kiroku.butai
	local sho = Tsuiju.shoOf(
		kiroku.hito.teigi.kakomare,
		kiroku.tsuiju,
		kiroku.taoreta,
		kiroku.health,
		ichi,
		if butaiId and ButaiService.get(butaiId) then butaiId else nil
	)
	if not sho then
		JoninService.orosu(id)
		return
	end
	-- 名前は名前の符号で載せる（Attribute の DisplayName。読む画面が今の言語の名前にする。#392）
	JoninService.noseru(id, {
		displayName = Tsuiju.nameTagOf(Characters.nameFugoOf(id)),
		gun = GUN,
		position = { x = sho.x, z = sho.z },
		health = sho.health,
		maxHealth = sho.maxHealth,
		butai = sho.butai,
	})
end

local function dokoSusumeru(aite: BasePart?, now: number)
	local id = stageId
	if not id or not Stages.shuryoDokoKa(id) or StageService.getPhase() ~= "Battle" then
		return
	end
	local stage = Stages.get(id)
	local shuryo = if stage then stage.shuryo.mikatagun else nil
	local jonin = if shuryo then JoninService.get(shuryo) else nil
	if not stage or not shuryo or not jonin then
		return
	end
	local teigi = Dankai.get(id)
	local hyo = if teigi then teigi.gunMokuhyo else nil
	if hyo then
		-- 独立した軍団のステージでは、首領もリーダーを追わない（本人の依頼 2026-11-24「令・結・餡音・紫苑＋ハヤテは
		-- プレイヤーへの護衛追従ではなく、脱出につながる敵拠点を順に狙う」）。とどまる範囲の中心を、進路の先
		-- （Tsuiju.shinroOf。人物と同じ決まり）へ、首領の歩く速さで進める。範囲の中の敵軍の下忍とは今までどおり個体が戦い、
		-- 相手がいなければ個体は中心へ歩いて戻る。敵軍の将が近くにいれば、中心は将の位置で止まる（首領の個体は、体から Engun 節の
		-- KohoHani 以内で実戦の最中の将へ加勢し、それ以外は将の周りの下忍と戦う。JoninKotaiService の aiteOf）。個体が出ていない間は、データの位置も歩く速さで中心へ進める
		-- （直接は移さない）。閉じた門の壁の線は越えない
		local mae = dokoJotai.at
		dokoJotai.at = now
		local dt = if mae then math.clamp(now - mae, 0, 1) else 0
		if jonin.health <= 0 then
			return
		end
		local ima = dokoJotai.ichi or { x = jonin.position.x, z = jonin.position.z }
		local danId = DankaiService.imaOf()
		local narabi = Tsuiju.shinroNarabiOf(if danId then hyo[danId] else nil, nil)
		local shinro = if narabi then shinroFor(ima, narabi, dokoJotai.sho, Config.Tsuiju.Shinro.ShuryoMonMae) else nil
		local tsugi = ima
		local kabe = tojitaMon(id)
		local speed = jonin.stats.WalkSpeed
		if shinro then
			dokoJotai.shinro = shinro.shurui
			dokoJotai.mokuhyo = shinro.id
			dokoJotai.sho = if shinro.shurui == "Sho" then shinro.id else nil
			local gx, gz = MichiShohekiService.clamp(shinro.x, shinro.z)
			-- 落とされた落石の岩にかかる道筋は、岩を除いた迂回路の次の点にする（#334。人物の歩きと同じ口）
			local nx, nz = MichiShohekiService.nextPointUkai(ima.x, ima.z, gx, gz, GUN)
			tsugi = Tsuiju.susumuIchiOf(ima, { x = nx, z = nz }, speed, dt)
			if Tsuiju.hedateKa(ima.x, ima.z, tsugi.x, tsugi.z, kabe) then
				dokoKazu.mon += 1
				tsugi = ima
			end
		end
		dokoJotai.ichi = tsugi
		if Stages.goeiButaiKa(id) then
			dokoButaiSusumeru(shuryo, tsugi, speed, kabe, now)
		end
		if JoninService.setDoko(shuryo, tsugi, Config.Tsuiju.Doko.Hani) and (tsugi.x ~= ima.x or tsugi.z ~= ima.z) then
			dokoKazu.susunda += 1
		end
		if not JoninService.isKotai(shuryo) then
			local here = { x = jonin.position.x, z = jonin.position.z }
			local px, pz = MichiShohekiService.nextPointUkai(here.x, here.z, tsugi.x, tsugi.z, GUN)
			local saki = Tsuiju.susumuIchiOf(here, { x = px, z = pz }, speed, dt)
			if not Tsuiju.hedateKa(here.x, here.z, saki.x, saki.z, kabe) then
				JoninService.setPosition(shuryo, saki)
			end
		end
		return
	end
	if not aite then
		return
	end
	local there = aite.Position
	local look = aite.CFrame.LookVector
	local x, z = Tsuiju.sakiOf(there.X, there.Z, look.X, look.Z, Config.Tsuiju.Doko.Ban)
	x, z = MichiShohekiService.clamp(x, z)
	-- 閉じた門の壁の線が、首領と行き先の間にあるか
	if Tsuiju.hedateKa(jonin.position.x, jonin.position.z, x, z, tojitaMon(id)) then
		dokoKazu.mon += 1
		return
	end
	if JoninService.setDoko(shuryo, { x = x, z = z }, Config.Tsuiju.Doko.Hani) then
		dokoKazu.susunda += 1
	end
end

-- 間隔ごとの見直し。体を出し、落ちた体を消し、付いてくる人物を進める（片付けはロビーへ戻った知らせで行う）
local function minaosu(now: number)
	-- 見せ場で戦場を止めている間（#680）は進めない。前に見た時刻だけを進め、戻った時に、止めていた秒の分をまとめて減らさない・
	-- 歩かせない
	if SentoTomari.chuKa() then
		if dokoJotai.at then
			dokoJotai.at = now
		end
		for _, kiroku in kirokuList do
			if kiroku.kakomareAt then
				kiroku.kakomareAt = now
			end
		end
		return
	end
	-- 落石の岩の並びが変わったら（落ちた・消えた）、部隊へ渡した行き先を忘れて、この見直しで道筋を引き直させる（#334。
	-- 行き先が変わらない間は渡し直さないので、忘れないと、岩が落ちる前の道筋のまま岩の手前で止まる）
	local iwaKagi = MichiShohekiService.iwaKagi(GUN)
	if iwaKagi ~= TsuijuService.iwaKagi then
		TsuijuService.iwaKagi = iwaKagi
		dokoJotai.butaiSaki = nil
		for _, kiroku in kirokuList do
			kiroku.butaiSaki = nil
		end
	end
	local aite, aiteName = aiteOf()
	dokoSusumeru(aite, now)
	if #kirokuList == 0 then
		return
	end
	local id = stageId
	local butaiAri = id ~= nil and Stages.goeiButaiKa(id) and StageService.getPhase() == "Battle"
	local points = if butaiAri then memberPoints() else {}
	local kabe = if butaiAri and id then tojitaMon(id) else {}
	for _, kiroku in kirokuList do
		local karada = kiroku.karada
		if karada and ochita(karada) then
			kesu(kiroku)
			kiroku.dashinaoshi += 1
			karada = nil
		end
		-- 出した時に着せたい骨の体を組み終えていなくて、R15 の仮の見た目か、先に組み終えた借りる下忍の体で出た人物は、
		-- 組み終えたらその場でその体に出し直す（新しいサーバーですぐ出撃すると、伊賀2 のアトザ・令・結・餡音が仮の見た目や
		-- 下忍の体のままだった。体力は記録のまま）。今着せる体の型紙が、着ている体の型紙と違う時だけ
		local imaKarada = if karada and not kiroku.taoreta then honeKaradaOf(kiroku.hito.id) else nil
		if karada and imaKarada and imaKarada.Name ~= karada.honeKarada then
			kiroku.irekaeIchi = karada.root.Position
			kesu(kiroku)
			karada = nil
		end
		if not karada then
			dasu(kiroku, aite, now)
			karada = kiroku.karada
		end
		-- 囲まれている人物は、助けられるまで時間で体力が減る（#199。戦闘のフェーズの間だけ進める。下限は ukeru が守る）
		if kiroku.hito.teigi.kakomare and not kiroku.tsuiju and StageService.getPhase() == "Battle" then
			local heri, tame =
				Tsuiju.kakomareHeriOf(kiroku.kakomareTame, now - (kiroku.kakomareAt or now), kiroku.hito.id)
			kiroku.kakomareTame = tame
			if heri > 0 then
				ukeru(kiroku, heri, "Kakomare")
			end
			kiroku.kakomareAt = now
		else
			kiroku.kakomareAt = nil
		end
		-- 部隊を先に進めて、人物はその位置を陣にする（#197）。部隊を付けないステージの人物は、今までどおり追う相手の後ろへ歩く
		if butaiAri then
			butaiSusumeru(kiroku, points, kabe, aite, now)
		end
		-- 独立した軍団として動く人物は、決着の後（部隊を進めない間）もリーダーを追わず、その場に残る（2026-11-24 の Studio で、
		-- プレイヤーが倒れた後に 4 人がプレイヤーの横へ直接移った）
		local oiKa = not butaiAri and kiroku.tsuiju and not jiritsuKa(kiroku)
		if karada then
			oiSpeedAteru(kiroku, karada, aite, oiKa)
		end
		-- 型を出している間（予備動作から後隙まで。kataGakari）と、攻撃を受けた反応の最中（のけぞり・飛んでいる・倒れている・
		-- 起き上がる間）と、ガードの構えの間は歩かず、直接も移さない
		if
			karada
			and not kiroku.taoreta
			and not kiroku.kata
			and not Hanno.busy(karada.body, now)
			and not kamaeChu(karada)
		then
			if butaiAri then
				hitoSusumeru(kiroku, karada, aite, aiteName, kabe, now)
			elseif oiKa then
				ou(kiroku, karada, aite, aiteName, now)
			end
		end
		if karada then
			kogeki(kiroku, karada, now)
		end
		if karada then
			nafuda(kiroku, karada)
		end
		noseSho(kiroku)
	end
end

function trackOf(karada: Karada, content: string): AnimationTrack
	local track = karada.tracks[content]
	if track then
		return track
	end
	local animator = karada.humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		local created = Instance.new("Animator")
		created.Parent = karada.humanoid
		animator = created
	end
	local animation = Instance.new("Animation")
	animation.AnimationId = content
	local loaded = (animator :: Animator):LoadAnimation(animation)
	karada.tracks[content] = loaded
	return loaded
end

-- 骨の体に、待機か移動のモーション item（Idle・Run）をくり返し流す（JoninKotaiService の setIdo と同じ）
local function setIdo(karada: Karada, item: string)
	if karada.ido == item then
		return
	end
	local params = Config.Appearance.BoneKotaiIdo
	local previous = karada.idoTrack
	karada.ido = item
	karada.idoTrack = nil
	if previous then
		previous:Stop(params.Fade)
	end
	local content = Motions.locomotionContentOf(item, nil)
	if not content then
		return
	end
	local track = trackOf(karada, content)
	track.Priority = if item == "Run" then Enum.AnimationPriority.Movement else Enum.AnimationPriority.Idle
	track.Looped = true
	local speed = if item == "Run" then Motions.geninRunPlaybackOf(karada.humanoid.WalkSpeed, params.RunSpeed) else 1
	track:Play(params.Fade, 1, speed)
	karada.idoTrack = track
end

-- 骨の体を、物理を進める前に 1 フレーム進める。歩きの加速と減速を寄せ、体の水平の速さで待機と走りを選び直す
-- （JoninKotaiService の honeStep と同じ決まり。反応の最中は、寄せる先の速さを 0 にして、待機のままにする）
local function honeStep(karada: Karada, dt: number, now: number)
	local humanoid, root = karada.humanoid, karada.root
	local params = Config.Appearance.BoneKotaiIdo
	-- 明けたのけぞりは、見直しの間隔を待たずにここで外す（被弾の反応のモーションを残さない）
	Hanno.busy(karada.body, now)
	local kind = Hanno.kindOf(karada.body)
	local speed = 0
	if not root.Anchored then
		local velocity = root.AssemblyLinearVelocity
		if KaradaIdo.yoseruka(humanoid:GetState().Name, humanoid.Health, false) then
			local here = root.Position
			local walkTo = humanoid.WalkToPoint
			local move = humanoid.MoveDirection
			local tx, tz = JoninKarada.yoseSakiOf(
				move.X,
				move.Z,
				humanoid.WalkSpeed,
				kind ~= nil,
				walkTo.X - here.X,
				walkTo.Z - here.Z,
				params.Tochaku
			)
			local x, z = KaradaIdo.yose(velocity.X, velocity.Z, tx, tz, Config.Appearance.BoneIdoKasoku * dt)
			velocity = Vector3.new(x, velocity.Y, z)
			root.AssemblyLinearVelocity = velocity
		end
		speed = math.sqrt(velocity.X * velocity.X + velocity.Z * velocity.Z)
	end
	if speed > params.MoveThreshold then
		karada.stillSince = nil
	elseif not karada.stillSince then
		karada.stillSince = now
	end
	local stillSince = karada.stillSince
	local stillFor = if stillSince then now - stillSince else 0
	setIdo(karada, JoninKarada.idoOf(karada.ido, kind, true, speed, stillFor, params.MoveThreshold, params.IdleDelay))
end

local function honeStepAll(dt: number)
	local now = os.clock()
	for _, kiroku in kirokuList do
		local karada = kiroku.karada
		if karada and karada.hone and not ochita(karada) then
			honeStep(karada, dt, now)
		end
	end
end

local function find(id: unknown): Kiroku?
	for _, kiroku in kirokuList do
		if kiroku.hito.id == id then
			return kiroku
		end
	end
	return nil
end

-- 出撃。前の出撃の体を片付け、段の表の tsuiju から人物の記録を作る（待たない。体は見直しで出す）
local function onStarted(info: StageService.StartInfo)
	katazukeru()
	kai += 1
	stageId = info.stageId
	startedAt = os.clock()
	dokoKazu = { susunda = 0, mon = 0, butai = 0, butaiSusunda = 0 }
	dokoJotai = {}
	butaiKazu = { tashita = 0, susunda = 0, mon = 0, ridatsu = 0, kasei = 0 }
	local teigi = Dankai.get(info.stageId)
	for _, hito in Tsuiju.narabu(if teigi then teigi.tsuiju else nil) do
		-- 軍は出撃の時点で登録する（台詞の名前の色。JoninService の出撃の処理より先に呼ばれても、見直しの noseSho が登録し直す）
		JoninService.setHitoGun(hito.id, GUN)
		table.insert(kirokuList, {
			hito = hito,
			tsuiju = false,
			riyu = nil,
			karada = nil,
			shippaiAt = nil,
			aite = nil,
			saki = nil,
			sakiMoto = nil,
			okureSince = nil,
			utsushita = 0,
			dashinaoshi = 0,
			kogekiAt = nil,
			kogekiKazu = 0,
			atari = 0,
			gekiha = 0,
			health = Config.Tsuiju.Tairyoku.Max,
			taoreta = false,
			hinshi = false,
			ukeKazu = 0,
			hidame = {},
			hannoKazu = {},
			kakomareTame = 0,
			kakomareAt = nil,
			tasuketaMae = nil,
			tasuketaAto = nil,
			butai = nil,
			butaiSaki = nil,
			heisu = nil,
			yakuwari = nil,
			butaiAite = nil,
			jinButai = nil,
			semeru = nil,
			shoNerai = nil,
			shoSaki = nil,
			shoHandan = nil,
			mokuhyo = nil,
			shinro = nil,
			shinroSho = nil,
			mokuhyoIchi = nil,
			saigoIchi = nil,
			irekaeIchi = nil,
			shoAtari = 0,
			shoDamage = 0,
			kata = nil,
			kataTsugiAt = 0,
			kataMachi = nil,
			kataKazu = 0,
			kataSaigo = nil,
		})
	end
	-- 前の出撃の瀕死の合図を消す（クライアントは値の変化を見る。空への変化では出さない）
	local current = folder
	if current then
		current:SetAttribute(Tsuiju.HINSHI_ATTRIBUTE, nil)
	end
end

-- 斬りかかられる守る人物の体の一覧（EnemyService.setGoeiProvider に渡す）。戦闘のフェーズの、体が出ていて倒れていない人だけ
local function matoList(): { EnemyService.TankiMato }
	local list: { EnemyService.TankiMato } = {}
	if StageService.getPhase() ~= "Battle" then
		return list
	end
	for _, kiroku in kirokuList do
		local karada = kiroku.karada
		if karada and not kiroku.taoreta and not ochita(karada) then
			table.insert(list, {
				id = kiroku.hito.id,
				gun = GUN,
				root = karada.root,
				radius = KARADA_RADIUS,
				-- 下忍の体の斬り。単騎の上忍の個体が受けるのと同じ当たり（のけぞりの攻撃・強さ 0・飛んでいる間はダメージだけ。
				-- JoninKotaiService の semeAtaru）で、体力を減らしてから反応を始める。囲まれている人物が下限で減らないときも、
				-- 斬られた反応は起こす
				ataru = function(_butaiId: string, origin: Vector3, _model: Model): boolean
					if kiroku.karada ~= karada or kiroku.taoreta or StageService.getPhase() ~= "Battle" then
						return false
					end
					-- 下忍の斬りは固定値（防御・士気を掛けない）。残す（本人 2026-12-02）: 人物の体力は守る対象の持ち時間として
					-- 記録に持つ値で、将の Stats（防御・士気）を持たない。減り方は Tsuiju 節の Tairyoku で決める
					ukeru(kiroku, Config.Tsuiju.Tairyoku.TekiHeiDamage, "TekiHei")
					Vfx.hit(karada.model)
					hannoSuru(kiroku, karada, { reaction = "Flinch", origin = origin, force = 0, dakeIfBusy = true })
					return true
				end,
			})
		end
	end
	return list
end

-- 敵軍の上忍と首領の型の判定を当てる相手（JoninKotaiService.setGoeiAite に渡す）。当て方は、個体が戦う相手（Aite）と同じ形に、
-- 出している型の ID を足したもの（防げる種類かを決める）
local GOEI_AITE: JoninKotaiService.GoeiAite = {
	list = function()
		local targets = {}
		for _, mato in matoList() do
			local kiroku = nil
			for _, each in kirokuList do
				if each.hito.id == mato.id then
					kiroku = each
				end
			end
			local karada = if kiroku then kiroku.karada else nil
			if karada then
				table.insert(
					targets,
					{ ref = karada.model :: Instance, position = karada.root.Position, radius = mato.radius }
				)
			end
		end
		return targets
	end,
	-- 敵軍の将の型の当たり。威力は防御で軽減せず（下忍の体と同じ Stats.damage の防御 0）、守る人物への倍率（Tsuiju.shoDamageOf）を
	-- 掛けて体力を減らし（防御 0 は残す。本人 2026-12-02: 上の下忍の斬りと同じ理由で、人物は将の Stats を持たない）、判定の反応（のけぞり・吹き飛ばし・打ち上げ）をそのまま体に始める。囲まれている人物が下限で減らない
	-- ときも、反応は起こす
	hit = function(
		ref: Instance,
		origin: Vector3,
		power: number,
		hit: Config.HitDef,
		_sho: string?,
		kataId: string?
	): JoninKotaiService.HitResult?
		if StageService.getPhase() ~= "Battle" then
			return nil
		end
		for _, kiroku in kirokuList do
			local karada = kiroku.karada
			if karada and karada.model == ref then
				if kiroku.taoreta then
					return nil
				end
				-- ガードの構えの正面で受けた型の当たりは、ダメージ 0・反応なしで防ぐ（音と輪と押し戻しは Kamae.ukeru）
				local entry = if kataId then Kata.get(kataId) else nil
				local uke = {
					kogeki = Kata.kogekiOf(if entry then entry.def else nil),
					origin = origin,
					reaction = hit.Reaction,
				}
				if Kamae.ukeru(kamaeYado, karada, uke, nil) then
					return { result = "Guard", amount = 0, health = kiroku.health }
				end
				local amount = Stats.damage(1, power, 0)
				local mae = kiroku.health
				ukeru(kiroku, Tsuiju.shoDamageOf(amount), "Sho")
				hannoSuru(kiroku, karada, {
					reaction = hit.Reaction,
					origin = origin,
					force = hit.Knockback,
					oshi = hit.Oshi,
					tsuranuku = hit.Tsuranuku,
					futtobi = hit.Futtobi,
				})
				return { result = "Hit", amount = mae - kiroku.health, health = kiroku.health }
			end
		end
		return nil
	end,
}

-- 人物 characterId が付いてくる状態か。出撃していないか、付いてくる人物でなければ false
function TsuijuService.isTsuiju(characterId: string): boolean
	local kiroku = find(characterId)
	return kiroku ~= nil and kiroku.tsuiju
end

-- 出撃したステージの付いてくる人物の全員の、キャラクター ID から引く付いてくる状態か（付いていない人物は false）。出撃して
-- いないか、付いてくる人物のいないステージでは空。戦況の台詞が、救出の呼びかけを付いてくる状態と同じもので決めるのに読む
-- （SenkyoSerifuService。#159 の PM判断 2026-11-20 11:45）。きっかけの拠点を敵軍に取り返されても true のまま
function TsuijuService.jotaiOf(): { [string]: boolean }
	local result: { [string]: boolean } = {}
	for _, kiroku in kirokuList do
		result[kiroku.hito.id] = kiroku.tsuiju
	end
	return result
end

-- 秘計の全軍補給（#524。PM判断 2026-12-12 05:10「付いてくる人物も、体力を持つなら対象に入れる」）で体力を戻す候補: 戦闘中の、
-- 倒れていない・出番の前でない人物のキャラクター ID・体力・上限。軍はいつも味方軍
function TsuijuService.kaifukuKohoOf(): { { id: string, health: number, maxHealth: number } }
	local result = {}
	if StageService.getPhase() ~= "Battle" then
		return result
	end
	for _, kiroku in kirokuList do
		if not kiroku.taoreta and not Tsuiju.debanMaeKa(kiroku.hito.teigi.kakomare, kiroku.tsuiju) then
			table.insert(
				result,
				{ id = kiroku.hito.id, health = kiroku.health, maxHealth = Config.Tsuiju.Tairyoku.Max }
			)
		end
	end
	return result
end

-- 倒れていない人物 characterId の体力を health へ戻す（全軍補給。上限で止め、今より下げない）。戻したか
function TsuijuService.kaifuku(characterId: string, health: number): boolean
	local kiroku = find(characterId)
	if not kiroku or kiroku.taoreta then
		return false
	end
	local ato = math.min(health, Config.Tsuiju.Tairyoku.Max)
	if ato <= kiroku.health then
		return false
	end
	kiroku.health = ato
	utsusuTairyoku(kiroku)
	return true
end

-- 人物 characterId の体。出ていなければ nil
function TsuijuService.modelOf(characterId: string): Model?
	local kiroku = find(characterId)
	local karada = if kiroku then kiroku.karada else nil
	return if karada then karada.model else nil
end

local function maru(value: number): number
	return math.round(value * 10) / 10
end

-- 人物の部隊（#159）の窓口用の中身。部隊を足していなければ nil。全滅した後は heisu 0 と zenmetsu だけ
local function butaiOf(kiroku: Kiroku): { [string]: any }?
	local butaiId = kiroku.butai
	if not butaiId then
		return nil
	end
	local butai = ButaiService.get(butaiId)
	if not butai then
		return { id = butaiId, heisu = 0, zenmetsu = true }
	end
	return {
		id = butaiId,
		heisu = butai.heisu,
		-- 今の兵数の下限（囲まれている人物の、助けられる前だけ。助けた後は 0）
		kagen = Tsuiju.heisuKagenOf(kiroku.hito.teigi.kakomare, kiroku.tsuiju),
		-- 人物が出番の前で、両軍総兵力に数えていないか（#200）
		debanMae = ButaiService.debanMaeOf(butaiId),
		machi = ButaiService.kosenMachiOf(butaiId),
		kosen = ButaiService.aiteOf(butaiId),
		ichi = { x = maru(butai.position.x), z = maru(butai.position.z) },
		-- 部隊の役割と向かっている相手、人物の陣が部隊の位置か、人物が敵へ近づいているか（#197）
		yakuwari = kiroku.yakuwari,
		aite = kiroku.butaiAite,
		jin = kiroku.jinButai,
		semeru = kiroku.semeru,
	}
end

local function registerDebugCommands()
	-- 人物が最後に歩く先を決めた時の判断（#361 の確認用。DumpTsuiju の shoHandan。hitoSusumeru が書いた kiroku.shoHandan を
	-- 窓口の形にする）。まだ決めていなければ nil
	local function shoHandanOf(kiroku: Kiroku): { [string]: any }?
		local kaita = kiroku.shoHandan
		if not kaita then
			return nil
		end
		local handan: Tsuiju.HitoHandan = kaita.handan
		local sho: { [string]: any } = {}
		for index, each in handan.sho do
			sho[kaita.shoIdOf[index]] = { handan = each.handan, kyori = maru(each.kyori) }
		end
		return {
			mae = maru(os.clock() - kaita.at),
			jin = { x = maru(kaita.jin.x), z = maru(kaita.jin.z) },
			jinButai = kaita.jinButai,
			mato = kaita.mato,
			aiteAri = handan.aiteAri,
			geninKyori = if handan.geninKyori then maru(handan.geninKyori) else nil,
			sho = sho,
		}
	end

	DebugCommand.register(
		"SetTsuijuKata",
		"<on|off|default>",
		"付いてくる人物が型で戦うかを替える（#206・#207 の比べる設定。off は前の単発の攻撃（2 秒おきに 1 体）と前の近づく距離、"
			.. "on・default は Config.luau の Tsuiju 節の Kata のとおり）。出している型は最後まで出す。武器のモデルは変えない。"
			.. "様子は DumpTsuiju の kataKazu・kataSaigo・gekiha。テストプレイを止めれば消える",
		function(value)
			local text = string.lower(tostring(value))
			if text == "off" then
				kataGakari.kirikae = false
			elseif text == "on" or text == "default" then
				kataGakari.kirikae = nil
			else
				error("on か off か default を指定する", 0)
			end
			return `付いてくる人物の型: {if kataGakari.kirikae == false
				then "off（単発の攻撃）"
				else "on"}`
		end
	)

	DebugCommand.register(
		"DumpTsuijuKata",
		"[キャラクター ID]",
		"付いてくる人物が出す型の ID を「KariRei=ReiKaeshi,ReiMawari,ReiNagi」の形で返す（Tsuiju.kataListOf。型 ID の順。#332 の確認用）。"
			.. "ID を省くと、出撃したステージの付いてくる人物の全員を空白で区切って並べる。型で戦わない人物は -。"
			.. "SetTsuijuKata の切り替えは見ない（Config.luau のとおりの一覧）",
		function(characterId)
			local ids: { string } = {}
			if characterId ~= nil then
				table.insert(ids, tostring(characterId))
			else
				for _, kiroku in kirokuList do
					table.insert(ids, kiroku.hito.id)
				end
			end
			local lines = {}
			for _, id in ids do
				local kata = {}
				for _, entry in Tsuiju.kataListOf(id) do
					table.insert(kata, entry.id)
				end
				table.insert(lines, `{id}={if #kata > 0 then table.concat(kata, ",") else "-"}`)
			end
			return if #lines > 0 then table.concat(lines, " ") else "付いてくる人物がいない"
		end
	)

	DebugCommand.register(
		"DumpTsuiju",
		"",
		"助けた後にリーダーへ付いてくる人物（#159）を JSON で返す。ステージ stage、今の追う相手 aite、人物ごとに"
			.. "キャラクター ID id・表示名 name・付いてくる状態か tsuiju・その理由 riyu（Dan・Seiatsu・Madoguchi）・付いてくる前の"
			.. "拠点 kyoten・きっかけの段 dan か拠点 seiatsu・体の種類 karada（Bone・R15。出ていなければ無い）・位置 ichi・"
			.. "追っている相手 aite・独立した軍団として動いている間の今目指している拠点 mokuhyo（その間は aite と saki が無く、"
			.. "utsushita は増えない）・近づいている相手が敵軍の将の個体のときの理由 shoNerai（#361。Dochu 陣から SemeHani 以内・"
			.. "AiteNashi ほかに戦う相手 = 陣の近くの敵軍の下忍がいないので向かった。DumpJoninKotai の engun の nerai と同じ決まり）・"
			.. "その将の ID shoSaki・最後に歩く先を決めた時の判断 shoHandan（#361。Tsuiju.hitoSakiOf へ渡した値と結果: 何秒前か mae・"
			.. "陣 jin と陣が部隊の位置か jinButai・的の数 mato（下忍と将）・ほかに戦う相手がいたか aiteAri・その下忍のうち一番近い"
			.. "体までの距離 geninKyori・敵軍の将の ID ごとの sho = 人物からの距離 kyori と判断の訳 handan。訳は Engun.Handan: "
			.. "Dochu・AiteNashi・MukauMama 向かっている将をそのまま、は近づく。Hinshi 瀕死・MonNoMuko 閉じた門の向こう・Mienai "
			.. "道の障壁か岩で見通せない・ChikaiGenin 向かっていた将より近い下忍が出た・Nashi 遠いか、陣の近くに下忍がいて陣の外、"
			.. "は近づかない。sho が空なら、的に将が 1 人も入っていない = 個体として出ている敵軍の将がいないか、独立した軍団として"
			.. "動いていない）・"
			.. "向かう位置 saki・相手までの水平の距離 kyori・流しているモーション ido・相手の近くへ直接移した"
			.. "回数 utsushita・体を出し直した回数 dashinaoshi・攻撃を始めた回数 kogeki・当てた回数 atari・とどめの数 gekiha・"
			.. "体力 health と上限 maxHealth・倒れたか taoreta・瀕死の合図を出したか hinshi・受けた回数 uke・出どころごとの"
			.. "減った量 hidame（TekiHei 敵軍の下忍・Sho 敵軍の上忍と首領・Madoguchi 窓口・Kakomare 囲まれている間の時間の減り）・"
			.. "囲まれている人物か kakomare と今の体力の下限 kagen（助けられる前だけ。助けた後は 0）・囲まれている間に 1 秒に減る量 "
			.. "heruByo・助けた時の体力の戻す前 tasuketaMae と後 tasuketaAto（助ける前は無い）・今斬りかかっている下忍の数 seme・"
			.. "今の反応の種類 hanno（Flinch・Air・Down・GetUp。無ければ反応の外）・受けた当たりの種類ごとの数 hannoKazu・"
			.. "のけぞりの窓の記録 hirumi・ガードの構えの間か kamae とガードの数 guard（DumpTekiGuard の kazu と同じ欄）",
		function()
			local aite, aiteName = aiteOf()
			local hitobito = {}
			for _, kiroku in kirokuList do
				local karada = kiroku.karada
				local here = if karada and not ochita(karada) then karada.root.Position else nil
				local saki = kiroku.saki
				local character = Characters.get(kiroku.hito.id)
				local kyori: number? = nil
				if here and aite then
					local dx, dz = aite.Position.X - here.X, aite.Position.Z - here.Z
					kyori = maru(math.sqrt(dx * dx + dz * dz))
				end
				table.insert(hitobito, {
					id = kiroku.hito.id,
					name = if character then character.displayName else nil,
					tsuiju = kiroku.tsuiju,
					riyu = kiroku.riyu,
					kyoten = kiroku.hito.teigi.kyoten,
					dan = kiroku.hito.teigi.dan,
					seiatsu = kiroku.hito.teigi.seiatsu,
					karada = if karada then (if karada.hone then "Bone" else "R15") else nil,
					ichi = if here then { x = maru(here.X), y = maru(here.Y), z = maru(here.Z) } else nil,
					aite = kiroku.aite,
					-- 独立した軍団として動いている間の、今目指している拠点（#197 の本人の依頼 2026-11-24。その間は aite と saki は nil）
					mokuhyo = kiroku.mokuhyo,
					-- 進路の種類（Sho・Kyoten・Mon）、歩く速さ、敵軍の将の個体に当てた回数と与えたダメージ
					shinro = kiroku.shinro,
					speed = if karada then maru(karada.humanoid.WalkSpeed) else Tsuiju.speedOf(kiroku.hito.id),
					shoAtari = kiroku.shoAtari,
					shoDamage = maru(kiroku.shoDamage),
					-- 近づいている相手が敵軍の将の個体のときの理由（#361。Dochu・AiteNashi。上忍と首領の個体の engun の nerai と同じ）
					shoNerai = kiroku.shoNerai,
					-- 近づいている敵軍の将の ID と、最後に歩く先を決めた時の判断（#361）
					shoSaki = kiroku.shoSaki,
					shoHandan = shoHandanOf(kiroku),
					saki = if saki then { x = maru(saki.X), z = maru(saki.Z) } else nil,
					kyori = kyori,
					ido = if karada then karada.ido else nil,
					utsushita = kiroku.utsushita,
					dashinaoshi = kiroku.dashinaoshi,
					kogeki = kiroku.kogekiKazu,
					atari = kiroku.atari,
					gekiha = kiroku.gekiha,
					-- 型で戦う人物（#206・#207）: 出した型の数、最後に出した型、今出している型、右手の武器のモデルがあるか
					kataKazu = kiroku.kataKazu,
					kataSaigo = kiroku.kataSaigo,
					kataIma = if kiroku.kata then kiroku.kata.entry.id else nil,
					buki = if kiroku.karada then kiroku.karada.model:FindFirstChild("Buki", true) ~= nil else nil,
					health = kiroku.health,
					maxHealth = Config.Tsuiju.Tairyoku.Max,
					taoreta = kiroku.taoreta,
					hinshi = kiroku.hinshi,
					uke = kiroku.ukeKazu,
					hidame = kiroku.hidame,
					-- 攻撃を受けた反応: 今の反応の種類、受けた当たりの種類ごとの数（Oshi は押し戻すだけの下忍の斬り、dake は
					-- 飛んでいる間などでダメージだけにした下忍の斬り、kataYame は反応でやめた型）、のけぞりの窓の記録
					hanno = if karada then Hanno.kindOf(karada.body) else nil,
					hannoKazu = kiroku.hannoKazu,
					hirumi = if karada then Hanno.hirumiKirokuOf(karada.body, os.clock()) else nil,
					-- ガード: 構えの間か、数（引いた kikai・当たった ataru・構えた kamae・防いだ fuseida・構えられなかった理由 dekinai）
					kamae = if karada then kamaeChu(karada) else nil,
					guard = Kamae.kazu[kiroku.hito.id],
					kakomare = kiroku.hito.teigi.kakomare == true,
					kagen = Tsuiju.kagenOf(kiroku.hito.teigi.kakomare, kiroku.tsuiju),
					heruByo = if kiroku.hito.teigi.kakomare then Tsuiju.heruByoOf(kiroku.hito.id) else 0,
					tasuketaMae = kiroku.tasuketaMae,
					tasuketaAto = kiroku.tasuketaAto,
					seme = EnemyService.semeKazuOf(kiroku.hito.id),
					butai = butaiOf(kiroku),
				})
			end
			-- 同行する首領（#159）。位置・体力・個体が出ているか・範囲を動かした回数・閉じた門で止めた回数
			local doko = nil
			local stage = if stageId then Stages.get(stageId) else nil
			local shuryo = if stage and Stages.shuryoDokoKa(stageId) then stage.shuryo.mikatagun else nil
			local jonin = if shuryo then JoninService.get(shuryo) else nil
			if jonin then
				local hani = JoninService.dokoHaniOf(jonin.id)
				local kyori: number? = nil
				if aite then
					local dx, dz = aite.Position.X - jonin.position.x, aite.Position.Z - jonin.position.z
					kyori = maru(math.sqrt(dx * dx + dz * dz))
				end
				doko = {
					id = jonin.id,
					ichi = { x = maru(jonin.position.x), z = maru(jonin.position.z) },
					chushin = if hani
						then { x = maru(hani.cframe.Position.X), z = maru(hani.cframe.Position.Z) }
						else nil,
					kyori = kyori,
					health = jonin.health,
					susunda = dokoKazu.susunda,
					mon = dokoKazu.mon,
					-- 独立した軍団のステージでの進路の種類と先（拠点 ID か将の ID。門の手前は無い）、個体が出ているか
					shinro = dokoJotai.shinro,
					mokuhyo = dokoJotai.mokuhyo,
					-- 直属の部隊（足していなければ nil）。兵数・向かっている敵軍の部隊・足した回数・行き先を渡した回数
					butai = if dokoJotai.butai
						then {
							id = dokoJotai.butai,
							heisu = dokoJotai.heisu,
							aite = dokoJotai.butaiAite,
							tashita = dokoKazu.butai,
							susunda = dokoKazu.butaiSusunda,
						}
						else nil,
					kotai = JoninService.isKotai(jonin.id),
				}
			end
			return HttpService:JSONEncode({
				stage = stageId,
				-- 踏み込んだ型の数と、最後の踏み込みで動いた距離（スタッド。#206）
				fumikomi = kataGakari.fumikomiKazu,
				fumikomiSaigo = maru(kataGakari.fumikomiSaigo),
				aite = aiteName,
				hito = hitobito,
				doko = doko,
				butai = if Stages.goeiButaiKa(stageId) then butaiKazu else nil,
			})
		end
	)

	DebugCommand.register(
		"SetTsuiju",
		"<キャラクター ID> <true|false>",
		"助けた後にリーダーへ付いてくる人物（#159）の付いてくる状態を手で切り替える（true で付いてくる、false でその場で待つ）",
		function(characterId, value)
			local kiroku = find(characterId)
			if not kiroku then
				local ids = {}
				for _, other in kirokuList do
					table.insert(ids, other.hito.id)
				end
				error(
					`付いてくる人物 {tostring(characterId)} がいない（いるのは {table.concat(ids, "、")}）`,
					0
				)
			end
			local tsuiju: boolean
			if value == true or value == "true" then
				tsuiju = true
			elseif value == false or value == "false" then
				tsuiju = false
			else
				error(`状態は true か false で指定する（{tostring(value)}）`, 0)
			end
			kirikaeru(kiroku :: Kiroku, tsuiju, "Madoguchi")
			return `{(kiroku :: Kiroku).hito.id} を{if tsuiju then "付いてくる" else "待つ"}状態にした`
		end
	)

	-- 人物を引く。いなければ、いる人物を並べた誤りにする
	local function motomeru(characterId: unknown): Kiroku
		local kiroku = find(characterId)
		if not kiroku then
			local ids = {}
			for _, other in kirokuList do
				table.insert(ids, other.hito.id)
			end
			error(
				`付いてくる人物 {tostring(characterId)} がいない（いるのは {table.concat(ids, "、")}）`,
				0
			)
		end
		return kiroku :: Kiroku
	end

	DebugCommand.register(
		"DamageTsuiju",
		"<キャラクター ID> <量>",
		"付いてくる人物（#159）に、敵の攻撃と同じ入口からダメージを与える（出どころは Madoguchi）。戦闘のフェーズの外と、"
			.. "倒れた後は減らない。0 になると守る人物の敗北（GoeiShibo）になる",
		function(characterId, ryo)
			local kiroku = motomeru(characterId)
			local amount = tonumber(ryo)
			if not amount or amount <= 0 then
				error(`量は正の数で指定する（{tostring(ryo)}）`, 0)
			end
			local mae = kiroku.health
			if not ukeru(kiroku, amount, "Madoguchi") then
				return `{kiroku.hito.id} は減らなかった（体力 {kiroku.health}、倒れた {tostring(
					kiroku.taoreta
				)}、フェーズ {StageService.getPhase()}）`
			end
			return `{kiroku.hito.id} の体力 {mae} → {kiroku.health}（上限 {Config.Tsuiju.Tairyoku.Max}、倒れた {tostring(
				kiroku.taoreta
			)}、瀕死の合図 {tostring(kiroku.hinshi)}）`
		end
	)

	DebugCommand.register(
		"HitTsuiju",
		"<キャラクター ID> <Flinch|Knockback|Launch> [強さ]",
		"付いてくる人物（#159）の体に、体力を減らさずに当たりの反応だけを始める（確認用。攻撃元は体の正面 4 スタッド。"
			.. "敵軍の将の型の当たりと同じ入口）。強さは吹き飛ばしと打ち上げの Knockback（省くと 60）。様子は DumpTsuiju の "
			.. "hanno・hannoKazu・hirumi",
		function(characterId, shurui, tsuyosa)
			local kiroku = motomeru(characterId)
			local karada = kiroku.karada
			if not karada or ochita(karada) then
				error(`{kiroku.hito.id} の体が出ていない`, 0)
			end
			if shurui ~= "Flinch" and shurui ~= "Knockback" and shurui ~= "Launch" then
				error("当たりの種類は Flinch か Knockback か Launch で指定する", 0)
			end
			local root = karada.root
			hannoSuru(kiroku, karada, {
				reaction = shurui :: Config.Reaction,
				origin = root.Position + root.CFrame.LookVector * 4,
				force = tonumber(tsuyosa) or 60,
			})
			return `{kiroku.hito.id} に {shurui} の当たりを渡した（反応 {tostring(Hanno.kindOf(karada.body))}）`
		end
	)

	DebugCommand.register(
		"WarpTsuiju",
		"<キャラクター ID|all> <x> <z>",
		"付いてくる人物の体と、その部隊を、ワールドの (x, z)（道の障壁の範囲の中へ寄せる）へ移す（#334 の歩きの確認用。"
			.. "落石の岩を落とした後、岩の手前で止まらずに回るかを見る場面作り）。all は、体の出ている倒れていない人物の全員と、"
			.. "同行する首領（とどまる範囲の中心・データの位置・直属の部隊。個体として出ている首領の体は動かさない）。"
			.. "移した ID を「ok KariRei,KariYui x=60 z=-4600」の形で返す（誰も移せなければ none）。歩きの様子は DumpTsuijuIchi",
		function(characterId, x, z)
			local wx, wz = MichiShohekiService.clamp(DebugCommand.toNumber(x, "x"), DebugCommand.toNumber(z, "z"))
			local zenbu = characterId == "all"
			local moved: { string } = {}
			for _, kiroku in kirokuList do
				local karada = kiroku.karada
				if
					(zenbu or kiroku.hito.id == characterId)
					and karada
					and not ochita(karada)
					and not kiroku.taoreta
					and Ground.placeCharacter(karada.model, wx, wz)
				then
					karada.root.AssemblyLinearVelocity = Vector3.zero
					karada.root.AssemblyAngularVelocity = Vector3.zero
					karada.humanoid:MoveTo(karada.root.Position)
					kiroku.saki = nil
					kiroku.sakiMoto = nil
					kiroku.okureSince = nil
					local butaiId = kiroku.butai
					if butaiId and ButaiService.get(butaiId) then
						DebugCommand.invoke("SetButaiPosition", butaiId, wx, wz)
						kiroku.butaiSaki = nil
					end
					table.insert(moved, kiroku.hito.id)
				end
			end
			local stage = if stageId then Stages.get(stageId) else nil
			local shuryo = if stage and Stages.shuryoDokoKa(stageId) then stage.shuryo.mikatagun else nil
			if shuryo and (zenbu or shuryo == characterId) and JoninService.get(shuryo) then
				dokoJotai.ichi = { x = wx, z = wz }
				JoninService.setDoko(shuryo, { x = wx, z = wz }, Config.Tsuiju.Doko.Hani)
				JoninService.setPosition(shuryo, { x = wx, z = wz })
				local butaiId = dokoJotai.butai
				if butaiId and ButaiService.get(butaiId) then
					DebugCommand.invoke("SetButaiPosition", butaiId, wx, wz)
					dokoJotai.butaiSaki = nil
				end
				table.insert(moved, shuryo)
			end
			if #moved == 0 then
				return "none"
			end
			return `ok {table.concat(moved, ",")} x={math.round(wx)} z={math.round(wz)}`
		end
	)

	DebugCommand.register(
		"TsukuruShoBamen",
		"<プレイヤー名> <人物 ID> <敵将 ID> [距離] [門 ID]",
		"付いてくる人物が、ほかに戦う相手がいなくて敵軍の将へ向かう場面を作る（#361 の確認用。独立した軍団として動くステージ = "
			.. "伊賀2 で、助けた後の人物に使う）。下忍の個体の出し入れを止めて片付け（SetSpawning false・ClearEnemies。敵軍の下忍の"
			.. "体を 0 にする。将の部隊は残すので、将は退場しない）、人物の体と部隊を敵軍の将の南（+z）へ距離（既定 30）だけ"
			.. "離して置き（WarpTsuiju）、プレイヤーを将のそばへ移して個体を出させる（WarpToJonin）。期待: DumpTsuiju のその人物の "
			.. "shoNerai が AiteNashi、shoAtari が増える。門 ID（閉じている門）を渡すと、将とその部隊を門の壁の線から今いる側へ"
			.. "距離の半分、人物を反対側へ距離の半分の所に置く（方針の判断を止める = SetHoshinAI false。部隊を率いる将に使う）。"
			.. "期待: 人物は門の向こうの将へ歩かず、shoHandan の sho のその将が MonNoMuko。返り値は「ok hito=<ID> <x>,<z> "
			.. "sho=<ID> <x>,<z> kyori=<人物から将> mon=<門 ID か -> hedate=<閉じた門に隔てられるか> mieru=<見通せるか> "
			.. "kotai=<将の個体が出ているか>」。戻すのは SetSpawning true（門を渡したら SetHoshinAI true も）",
		function(name, characterId, shoId, kyoriArg, monId)
			local player = DebugCommand.findPlayer(name)
			local kiroku = motomeru(characterId)
			local karada = kiroku.karada
			if not karada or ochita(karada) or kiroku.taoreta then
				error(`{kiroku.hito.id} の体が出ていないか、倒れている`, 0)
			end
			if not kiroku.tsuiju then
				error(
					`{kiroku.hito.id} はまだ助けられていない（SetTsuiju {kiroku.hito.id} true か、きっかけの段を進める）`,
					0
				)
			end
			local jonin = if type(shoId) == "string" then JoninService.get(shoId) else nil
			if not jonin or jonin.gun == GUN or jonin.health <= 0 or JoninService.isTochakuMachi(jonin.id) then
				error(`{tostring(shoId)} は、出ていて倒れていない敵軍の上忍か首領でない`, 0)
			end
			local kyori = if kyoriArg == nil then 30 else math.clamp(DebugCommand.toNumber(kyoriArg, "距離"), 6, 200)
			local id = stageId
			DebugCommand.invoke("SetSpawning", false)
			DebugCommand.invoke("ClearEnemies")
			local sx, sz = jonin.position.x, jonin.position.z
			local hx, hz = sx, sz + kyori
			local monText = "-"
			if monId ~= nil then
				local stage = if id then Stages.get(id) else nil
				local haichi = if id then Haichi.get(id) else nil
				local mejirushi = if haichi then haichi.shikenMejirushi else nil
				local bounds = if stage then KukakuService.bounds(stage.kukaku) else nil
				local kabe: Mon.Kabe? = nil
				if mejirushi and mejirushi.mon and bounds then
					for _, mon in mejirushi.mon do
						if mon.id == monId then
							kabe = Mon.sekaiOf(mon, bounds.Position.X, bounds.Position.Z)
						end
					end
				end
				if not kabe then
					error(`門 {tostring(monId)} が、出撃したステージの配置に無い`, 0)
				end
				if MonService.isAki(monId) ~= false then
					error(
						`門 {monId} は開いている（閉じている門を渡すか、SetMon {monId} false で閉じる）`,
						0
					)
				end
				-- 将は今いる側のまま、門の壁の線の近くへ。人物は反対側
				hx, hz = Mon.temaeOf(kabe, sx, sz, -kyori / 2)
				sx, sz = MichiShohekiService.clamp(Mon.temaeOf(kabe, sx, sz, kyori / 2))
				DebugCommand.invoke("SetHoshinAI", false)
				local butaiId = jonin.butai
				if butaiId and ButaiService.get(butaiId) then
					DebugCommand.invoke("SetButaiPosition", butaiId, sx, sz)
				end
				JoninService.setPosition(jonin.id, { x = sx, z = sz })
				local model = JoninKotaiService.modelOf(jonin.id)
				if model then
					Ground.placeCharacter(model, sx, sz)
				end
				monText = monId
			end
			DebugCommand.invoke("WarpTsuiju", kiroku.hito.id, hx, hz)
			DebugCommand.invoke("WarpToJonin", player.Name, jonin.id)
			local here = karada.root.Position
			local dx, dz = sx - here.X, sz - here.Z
			local hedate = id ~= nil and Tsuiju.hedateKa(here.X, here.Z, sx, sz, tojitaMon(id))
			local mieru = JoninKotaiService.mitooshiOf(GUN)(here.X, here.Z, sx, sz)
			local kotai = JoninKotaiService.modelOf(jonin.id) ~= nil
			local hitoIchi = `{math.round(here.X)},{math.round(here.Z)}`
			local shoIchi = `{math.round(sx)},{math.round(sz)}`
			local hanare = math.round(math.sqrt(dx * dx + dz * dz))
			return `ok hito={kiroku.hito.id} {hitoIchi} sho={jonin.id} {shoIchi} kyori={hanare} mon={monText} `
				.. `hedate={hedate} mieru={mieru} kotai={kotai}`
		end
	)

	DebugCommand.register(
		"DumpTsuijuIchi",
		"",
		"付いてくる人物と同行する首領の今の位置を、短い 1 行で返す（#334 の歩きの確認用。DumpTsuiju の位置だけ）。"
			.. "「iwa=<味方軍を止める落石の岩の並びの鍵。無ければ -> | <人物 ID> <x>,<z> mok=<目指す拠点か将> butai=<部隊の x>,<z> | …"
			.. " | <首領 ID> c=<とどまる範囲の中心> p=<データの位置> butai=<直属の部隊の位置>」。体の出ていない人物は位置が -",
		function()
			local function ten(x: number, z: number): string
				return `{math.round(x)},{math.round(z)}`
			end
			local iwa = MichiShohekiService.iwaKagi(GUN)
			local parts = { `iwa={if iwa == "" then "-" else iwa}` }
			for _, kiroku in kirokuList do
				local karada = kiroku.karada
				local here = if karada and not ochita(karada) then karada.root.Position else nil
				local butai = if kiroku.butai then ButaiService.get(kiroku.butai) else nil
				table.insert(
					parts,
					`{kiroku.hito.id} {if here then ten(here.X, here.Z) else "-"} mok={kiroku.mokuhyo or "-"} butai={if butai
						then ten(butai.position.x, butai.position.z)
						else "-"}`
				)
			end
			local stage = if stageId then Stages.get(stageId) else nil
			local shuryo = if stage and Stages.shuryoDokoKa(stageId) then stage.shuryo.mikatagun else nil
			local jonin = if shuryo then JoninService.get(shuryo) else nil
			if jonin then
				local chushin = dokoJotai.ichi
				local butai = if dokoJotai.butai then ButaiService.get(dokoJotai.butai) else nil
				table.insert(
					parts,
					`{jonin.id} c={if chushin then ten(chushin.x, chushin.z) else "-"} p={ten(
						jonin.position.x,
						jonin.position.z
					)} butai={if butai then ten(butai.position.x, butai.position.z) else "-"}`
				)
			end
			return table.concat(parts, " | ")
		end
	)

	DebugCommand.register(
		"SetTsuijuTairyoku",
		"<キャラクター ID> <体力>",
		"付いてくる人物（#159）の体力を、1 から上限までの決まった値にする（確認用。倒れた人は戻さない。瀕死の合図は出さない）",
		function(characterId, value)
			local kiroku = motomeru(characterId)
			local max = Config.Tsuiju.Tairyoku.Max
			local health = tonumber(value)
			if not health or health < 1 or health > max then
				error(`体力は 1 から {max} で指定する（{tostring(value)}）`, 0)
			end
			if kiroku.taoreta then
				return `{kiroku.hito.id} は倒れているので変えない`
			end
			kiroku.health = health
			utsusuTairyoku(kiroku)
			return `{kiroku.hito.id} の体力を {health} にした（上限 {max}）`
		end
	)
end

function TsuijuService.start()
	-- フォルダは起動の時に作っておく。画面は最初に見た Attribute の値を出さないので、守る人物のいないステージで、危ない知らせ
	-- （shiraseHinshi）と同時に作ると、最初の知らせが出ない（#654）
	folderOf()
	-- 体の重なりをよける計算（#196。Kasanari.luau）に、倒れていない人物の体を渡す（下忍と上忍がよける）
	Kasanari.register("Goei", function(): { Kasanari.Karada }
		local list = {}
		for _, kiroku in kirokuList do
			local karada = kiroku.karada
			if karada and not kiroku.taoreta then
				local p = karada.root.Position
				table.insert(list, { key = karada.model, x = p.X, z = p.Z, radius = KARADA_RADIUS })
			end
		end
		return list
	end)
	StageService.started:Connect(onStarted)
	StageService.phaseChanged:Connect(function(next: StagePhase.Phase)
		if next == "Lobby" then
			katazukeru()
		end
	end)
	DankaiService.sunda:Connect(function(sundaStage: string, danId: string)
		if sundaStage ~= stageId then
			return
		end
		for _, kiroku in kirokuList do
			if Tsuiju.danDeTsuku(kiroku.hito.teigi, danId) then
				kirikaeru(kiroku, true, "Dan")
			end
		end
	end)
	KyotenService.seiatsu:Connect(function(kyotenId: string, gun: string)
		for _, kiroku in kirokuList do
			if Tsuiju.seiatsuDeTsuku(kiroku.hito.teigi, kyotenId, gun) then
				kirikaeru(kiroku, true, "Seiatsu")
			end
		end
	end)

	-- 見せ場で戦場を止める始めに、歩いている人物をその場で止める（#680）
	SentoTomari.onHajime(function()
		for _, kiroku in kirokuList do
			local karada = kiroku.karada
			if karada and not kiroku.taoreta then
				Hanno.stopWalking(karada.body)
			end
		end
	end)

	-- 間隔ごとに見直す（1回の失敗で止まらないよう、失敗は警告にする）
	task.spawn(function()
		while true do
			task.wait(Config.Tsuiju.Kankaku)
			local ok, err = pcall(minaosu, os.clock())
			if not ok then
				warn(`TsuijuService: 付いてくる人物を進められなかった: {err}`)
			end
		end
	end)

	-- 骨の体の歩きの速さを、物理を進める前に毎フレーム寄せる
	RunService.PreSimulation:Connect(honeStepAll)

	-- 敵軍の攻撃の的に入れる（#159）。下忍の個体の斬りかかりと、上忍と首領の型の当たり
	EnemyService.setGoeiProvider(matoList)
	JoninKotaiService.setGoeiAite(GOEI_AITE)
	-- 敵軍の将が型を出し始めたら、届く人物がガードを引く
	JoninKotaiService.kataStarted:Connect(onTekiKata)

	registerDebugCommands()
end

return TsuijuService
