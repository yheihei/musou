--!strict
-- クライアント側エントリーポイント

local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

-- 着いた所の読み込みを待つ間（StreamingIntegrityMode が体を止める間）に、出撃の暗転の上へ出る Roblox 標準の英語の窓
-- 「Gameplay Paused」を出さない（#639）。止まること自体は変わらない
game:GetService("GuiService"):SetGameplayPausedNotificationEnabled(false)

-- 開発確認用の欄（試験用ステージ）を出すかを、ほかのモジュールが読む前に決める（#185。本番では出さない）
local Stages = require(ReplicatedStorage.Shared.Stages)
Stages.kimeruShikenEntry(RunService:IsStudio())
-- 画面の文字の言語を、画面のモジュールが読まれる前に決める（読み込んだ時に決まる。#391）
require(script:WaitForChild("GengoKanri"))

local Motions = require(ReplicatedStorage.Shared.Motions)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)

local Controllers = script:WaitForChild("Controllers")

local IdoClient = require(script:WaitForChild("IdoClient"))
-- 切符を持って着いた人の読み込み表示を、ほかの読み込みより先に出す（#187）
IdoClient.hayai()
local AntenClient = require(script:WaitForChild("AntenClient"))
-- 出撃の切符を持って着いた人は、起動したときから暗転を覆いの下に置く（覆いが外れても、組み上がる途中の戦場を見せない。#352）
do
	local kippu = IdoClient.kippu()
	AntenClient.hayai(kippu ~= nil and kippu.shurui == "Shutsugeki")
end
local ShutsujinMaku = require(script:WaitForChild("ShutsujinMaku"))
local InputLog = require(script:WaitForChild("InputLog"))
local KaoSakiyomi = require(script:WaitForChild("KaoSakiyomi"))
local PartyClient = require(script:WaitForChild("PartyClient"))
local TokugiClient = require(script:WaitForChild("TokugiClient"))
local JukurendoClient = require(script:WaitForChild("JukurendoClient"))
local TitleController = require(Controllers:WaitForChild("TitleController"))
local InputController = require(Controllers:WaitForChild("InputController"))
local HUDController = require(Controllers:WaitForChild("HUDController"))
local BattleStatusController = require(Controllers:WaitForChild("BattleStatusController"))
local MinimapController = require(Controllers:WaitForChild("MinimapController"))
local NoticeController = require(Controllers:WaitForChild("NoticeController"))
local BoshuAnnaiController = require(Controllers:WaitForChild("BoshuAnnaiController"))
local BoshuHikariController = require(Controllers:WaitForChild("BoshuHikariController"))
local SelectionZenmenController = require(Controllers:WaitForChild("SelectionZenmenController"))
local ResultController = require(Controllers:WaitForChild("ResultController"))
local SerifuController = require(Controllers:WaitForChild("SerifuController"))
local KetchakuController = require(Controllers:WaitForChild("KetchakuController"))
local EventSceneController = require(Controllers:WaitForChild("EventSceneController"))
local SkipController = require(Controllers:WaitForChild("SkipController"))
local PushController = require(Controllers:WaitForChild("PushController"))
local KaradaIdoController = require(Controllers:WaitForChild("KaradaIdoController"))
local KaradaDownController = require(Controllers:WaitForChild("KaradaDownController"))
local MotionController = require(Controllers:WaitForChild("MotionController"))
local KamaeController = require(Controllers:WaitForChild("KamaeController"))
local KuchuUdeController = require(Controllers:WaitForChild("KuchuUdeController"))
local KaradaKaoController = require(Controllers:WaitForChild("KaradaKaoController"))
local TaikiController = require(Controllers:WaitForChild("TaikiController"))
local SettchiController = require(Controllers:WaitForChild("SettchiController"))
local KusariController = require(Controllers:WaitForChild("KusariController"))
local JakutaiController = require(Controllers:WaitForChild("JakutaiController"))
local UgokiController = require(Controllers:WaitForChild("UgokiController"))
local KemonoController = require(Controllers:WaitForChild("KemonoController"))
local KyojinController = require(Controllers:WaitForChild("KyojinController"))
local BunshinController = require(Controllers:WaitForChild("BunshinController"))
local OmagatokiController = require(Controllers:WaitForChild("OmagatokiController"))
local KeshikiController = require(Controllers:WaitForChild("KeshikiController"))
local KisekiController = require(Controllers:WaitForChild("KisekiController"))
local HikeiMejirushiController = require(Controllers:WaitForChild("HikeiMejirushiController"))
local LabelSentakuController = require(Controllers:WaitForChild("LabelSentakuController"))
local NafudaZurashiController = require(Controllers:WaitForChild("NafudaZurashiController"))
local NarukamiController = require(Controllers:WaitForChild("NarukamiController"))
local OtomoController = require(Controllers:WaitForChild("OtomoController"))
local NakamaTairyokuController = require(Controllers:WaitForChild("NakamaTairyokuController"))
local HikeiNoticeController = require(Controllers:WaitForChild("HikeiNoticeController"))
local MokuhyoHikariController = require(Controllers:WaitForChild("MokuhyoHikariController"))
local HikeiHakkaController = require(Controllers:WaitForChild("HikeiHakkaController"))
local BakuhatsuController = require(Controllers:WaitForChild("BakuhatsuController"))
local HashiOchiController = require(Controllers:WaitForChild("HashiOchiController"))
local TouchControlsController = require(Controllers:WaitForChild("TouchControlsController"))
local BgmController = require(Controllers:WaitForChild("BgmController"))
local CameraViewController = require(Controllers:WaitForChild("CameraViewController"))
local SpawnCameraController = require(Controllers:WaitForChild("SpawnCameraController"))
local GuardCameraController = require(Controllers:WaitForChild("GuardCameraController"))
local KotaiFukaController = require(Controllers:WaitForChild("KotaiFukaController"))
local NageShurikenController = require(Controllers:WaitForChild("NageShurikenController"))
local MutoDoriController = require(Controllers:WaitForChild("MutoDoriController"))
local HibanaController = require(Controllers:WaitForChild("HibanaController"))
local KataEnshutsuController = require(Controllers:WaitForChild("KataEnshutsuController"))
local YamiController = require(Controllers:WaitForChild("YamiController"))
local HanabiraController = require(Controllers:WaitForChild("HanabiraController"))
local ChushiController = require(Controllers:WaitForChild("ChushiController"))
local MokuhyoGyoController = require(Controllers:WaitForChild("MokuhyoGyoController"))
local KintonController = require(Controllers:WaitForChild("KintonController"))
local TemaeTomeiController = require(Controllers:WaitForChild("TemaeTomeiController"))
local KuraSukashiController = require(Controllers:WaitForChild("KuraSukashiController"))
local AuraController = require(Controllers:WaitForChild("AuraController"))

-- 入室直後の PartyState と特技と秘計の熟練度の記録を受け取るため、画面より先に始める
PartyClient.start()
-- 出撃が決まったら、一枚絵の幕を流す（#605。ShutsujinMaku）。移動の覆いと暗転は、何が流れるかを知らない
do
	local function stage(): string?
		local party = PartyClient.get()
		return if party then party.stage else nil
	end
	IdoClient.shutsujin = function()
		ShutsujinMaku.ido(stage())
	end
	AntenClient.shutsujin = function()
		ShutsujinMaku.phase(stage())
	end
	PartyClient.changed:Connect(function()
		ShutsujinMaku.yomu(stage())
	end)
	ShutsujinMaku.yomu(stage())
end
-- 戦場へ出るときの暗転（#352）。自分のフェーズと体の出現を見て黒にし、組み上がったらフェードで明ける。
-- 着いた後の準備が戦場に出ないまま終わったら（出撃の中止・あきらめ・期限）、起動したときに置いた黒を明ける
AntenClient.start()
-- 暗転が明け始めて戦場が見えるようになったら、サーバーへ知らせる（#358。サーバーは出撃の幕開けとして、開始の会話を
-- ここから始める。暗転の側は会話を知らない）
AntenClient.mieta:Connect(CameraViewController.gamenAketa)
IdoClient.changed:Connect(function()
	if not IdoClient.busy() then
		AntenClient.yameru()
	end
end)
-- サーバーを移る間の読み込み表示を始める（切符は読み込みの最初に読んである。タイトル画面と出撃前の画面より先に。#187）
IdoClient.start()
if not IdoClient.busy() then
	AntenClient.yameru()
end
TokugiClient.start()
JukurendoClient.start()
-- 入室したらタイトル画面を出す。出撃前の画面と待機中の表示は、タイトル画面を閉じるまで出さないので、それらより先に始める
TitleController.start()
InputController.start()
-- ゲームパッドの入力と、画面の操作が受けた入力を記録する（#148 の確認用。LocalPlayer の Attribute の GamepadLog）
InputLog.start(function()
	return TitleController.isOpen(), InputController.isActive()
end)
-- ゲームパッドの選択が外れたら、開いている画面のボタンを選び直す（#640）。ローカル変数を増やさないよう、その場で読む
require(script:WaitForChild("SentakuMamori")).start()
HUDController.start()
BattleStatusController.start()
MinimapController.start()
NoticeController.start()
-- 募集の組に入ろうとして定員で断られた本人への、満員の案内（#191）
BoshuAnnaiController.start()
-- 募集エリア（出陣の庭）の金色の光の柱と足元の縁の明滅（#368。エリアの一覧があるサーバーだけ。自分の画面でだけ）
BoshuHikariController.start()
-- 出撃前の画面（全画面の配置の 1 つだけ。本番と Studio で同じ。#242）
SelectionZenmenController.start()
ResultController.start()
SerifuController.start()
-- 敵将の討ち取りのカットインと、敵の首領の最後の一撃（#635。自分の画面でだけ）
require(script:WaitForChild("UchitoriEnshutsu")).start()
KetchakuController.start()
EventSceneController.start()
SkipController.start()
PushController.start()
KaradaIdoController.start()
-- 骨の体が生きたままダウンして起き上がる間、寝姿が地面に埋まらないよう腰の骨を直す（プレイヤー全員。自分の画面でだけ。#139）
KaradaDownController.start()
MotionController.start()
-- 石舟斎の中段と金鬼の担ぎを、行動のない間に重ねる（#141）
KamaeController.start()
KuchuUdeController.start()
-- 骨の体の顔を少し上げる（本人の 2026-11-03）
KaradaKaoController.start()
SettchiController.start()
KusariController.start()
JakutaiController.start()
-- 人物ごとの動きを骨に書く（#194）
UgokiController.start()
-- 待機の姿は、人物ごとの動きの下に敷く（#689）。PreSimulation は後からつないだ方が先に呼ばれるので、骨へ書くほかの仕組みより後につなぐ
TaikiController.start()
-- 狐火・管狐の獣の体の動きを骨に書く（#383 #384）
KemonoController.start()
KyojinController.start()
-- 分身の出る型の間、将の体の写しを左右に並べる（#293。そのコマのモーションと人物ごとの動きが骨に書かれた後に写す）
BunshinController.start()
OmagatokiController.start()
-- 出撃した区画の景色（空・光・霧・色・漂う粒）を、範囲の中にいる本人の画面にだけ当てる（伊賀1は夜明け前から朝日へ）
KeshikiController.start()
-- 斬る・蹴る技の間だけ、技の手足の先に短い軌跡を引く（プレイヤー全員のキャラクター。自分の画面でだけ作る。#49）
KisekiController.start()
HikeiMejirushiController.start()
-- 拠点と秘計の地点の名札は、近くのものと注目しているものだけを、自分の画面で選んで出す（#180）
LabelSentakuController.start()
-- 上忍・首領とプレイヤーの頭上の名前が画面の上で重なるときだけ、名前を上へずらすか文字を抑える（#119）
NafudaZurashiController.start()
-- 味方首領ハヤテの相棒の鷹ナルカミを、個体の周りに自分の画面でだけ描く（#143）
NarukamiController.start()
-- 操作キャラクターに付いてくる相棒（ネムのピヨチとウサピ）を、自分の画面でだけ描く（#598）
OtomoController.start()
-- 疾走の画角の広がり・足もとの筆の煙・上体の前傾（#639 #643。速さと判定はサーバー）。ローカル変数を増やさないよう、その場で読む
require(Controllers:WaitForChild("ShissouController")).start()
-- 同じパーティーで出撃しているほかのプレイヤーの名札の下に、細い体力バーを自分の画面でだけ出す（自分の頭上には出さない。#183）
NakamaTairyokuController.start()
HikeiNoticeController.start()
-- 今の目標のまだ済んでいない対象（拠点・将・脱出地点）を、戦場の光の柱で示す（自分の画面でだけ。済むまで光らせ続ける。#201）
MokuhyoHikariController.start()
-- 伏兵の奇襲と爆破罠の爆発（遅れて効く秘計の実発火）の墨帯のカットイン。仕掛けた本人にだけ届く（HUDController が帯を作った後）
HikeiHakkaController.start()
-- 爆破罠の爆発の現地の演出（爆発の中心の閃光・広がる輪・墨の煙）。爆発した瞬間に出撃メンバー全員に届き、戦場の中にだけ描く
BakuhatsuController.start()
-- 戦闘中に落ちる橋（#666）の火花・崩れ方・爆発。爆発の輪を BakuhatsuController に頼むので、その後に始める
HashiOchiController.start()
-- スマホの戦闘の操作ボタン。出している間と、画面が小さい人の戦闘の画面はタッチの配置にする（Ui.setTouchLayout）
TouchControlsController.start()
-- BGM は PartyState と StageResult から場面を決めて流す。曲の読み込みは BgmController が別スレッドで行う
BgmController.start()
-- 戦闘の間、カメラをサーバーへ送る。サーバーは下忍を視界の外に出す
CameraViewController.start()
-- 出撃地点と再出撃の拠点に出たら、カメラを体の後ろへ戻す（敵の側を向いて戦場に出る）
SpawnCameraController.start()
-- ガードを始めたら、カメラの水平の向きを体の正面へ短く回してそろえる（体の向きは変えない）
GuardCameraController.start()
-- 負荷の記録（#76）の間だけ、描画のフレーム時間と入力の反応を数える（サーバーの StartKotaiFuka で始まる）
KotaiFukaController.start()
-- 手裏剣セットの投げた手裏剣（判定の見た目 Shuriken）を、行動の Attribute とサーバーの時間軸から自分の画面で飛ばす（#49）。
-- 自分とほかのプレイヤーの分を描く。判定はサーバーだけが決める
NageShurikenController.start()
-- 石舟斎の無刀取り（判定の見た目 Hankyu）のドームと斬撃の弧を、行動の Attribute とサーバーの時間軸から自分の画面で描く（#141 #106）
MutoDoriController.start()
-- 金鬼の金遁の包丁と大きな牛刀を、行動の Attribute とサーバーの時間軸から自分の画面で描く（#107 #141）。
-- 自分とほかのプレイヤーの分を描く。判定はサーバーだけが決める
KintonController.start()
-- 刃の C4 の爆煙と火遁（#579。WazaEgaku の描き手）を、行動の Attribute とサーバーの時間軸から自分の画面で描く。
-- ローカル変数を増やさないよう、その場で読む
require(Controllers:WaitForChild("WazaEgakuController")).start()
-- サーバーの命中の光と C4 の煙玉に書いた種類と位置から、命中の波紋（カメラへ向けた細い輪）を自分の画面で出す（#49）
HibanaController.start()
-- 自分の攻撃が当たった手応え（体の動きの止め・カメラの揺れ・画角の一押し。#633）。ローカル変数を増やさないよう、その場で読む
require(Controllers:WaitForChild("TegotaeController")).start()
-- 自分の攻撃が当たった体の震えと、締めの一瞬の留め（#633）
require(Controllers:WaitForChild("AtariFurueController")).start()
-- 大きい攻撃を受けて倒された・気絶した瞬間の、画面の色の沈みと揺れ（#633）
require(Controllers:WaitForChild("UketaController")).start()
-- 拠点の所属が替わった瞬間に、床を新しい軍の色の光が走る（#637）
require(Controllers:WaitForChild("SeiatsuHikariController")).start()
-- とどめで吹き飛んだ下忍が落ちた所の土けむり（#633）
require(Controllers:WaitForChild("ChakuchiController")).start()
-- 兵と将の出入り・影分身・変わり身の、筆の煙（#76 #632）
require(Controllers:WaitForChild("KemuriController")).start()
-- 自分の奥義の発動の見せ場（溜めの画角・曲の下げ・最後の一撃の直前の沈みと光。#634 #642）
require(Controllers:WaitForChild("OugiMisebaController")).start()
-- 攻撃が敵に当たった音（通常は軽く、締めは重く）。ローカル変数を増やさないよう、その場で読む
require(Controllers:WaitForChild("MeichuOtoController")).start()
KataEnshutsuController.start()
YamiController.start()
-- 闇の間と、区画の景色の行に欄がある間、足元の予兆の線を太く明るくする（#318）。ローカル変数を増やさないよう、その場で読む
require(Controllers:WaitForChild("YochoMitameController")).start()
-- 結の花吹雪の花びら（サーバーの合図から、花びらの形の部品を自分の画面でだけ舞わせる。#208）
HanabiraController.start()
-- 部隊の飛び道具の射線の帯（#402）。予兆の線を太くする YochoMitameController の後に始める
require(Controllers:WaitForChild("ShasenController")).start()
-- 遠くから撃たれた時の、画面の端の向きの印（#476）。ローカル変数を増やさないよう、その場で読む
require(Controllers:WaitForChild("UtaretaMukiController")).start()
-- 兵の組（鉄砲の組）の構える・狙う・撃つ・込め直しの姿と持ち物（#403）。飛び道具の隊の合図を読む。ローカル変数を増やさないよう、
-- その場で読む
require(Controllers:WaitForChild("HeiKumiController")).start()
-- 天気の雨の粒・雷・雨の音（#404）。体が出撃した区画の中かを KeshikiController から読むので、その後に始める
require(Controllers:WaitForChild("TenkiController")).start()
-- 城の炎の形の光る部品を揺らす（#273）。ローカル変数を増やさないよう、その場で読む
require(Controllers:WaitForChild("ShiroHonooController")).start()
-- 遠くに見える敵の大軍（#675）。ローカル変数を増やさないよう、その場で読む
require(Controllers:WaitForChild("TaigunController")).start()
-- サーバーが置く置物（攻城兵器・櫓・罠の置物）を、部品の模型と働く動きで自分の画面に描く（#303 #304）。ローカル変数を増やさないよう、その場で読む
-- 門の扉の開く動きと衝車の揺れ（#371）
require(Controllers:WaitForChild("MonEgakuController")).start()
require(Controllers:WaitForChild("OkimonoEgakuController")).start()
-- ロビーの高札の絵を、言語に合わせて自分の画面でだけ替える（#394。日本語の人にはプレースの絵のまま）
require(Controllers:WaitForChild("KosatsuController")).start()
ChushiController.start()
MokuhyoGyoController.start()
-- カメラのすぐ手前の下忍と、自分の体に重なる味方を、自分の画面でだけ薄くする（TemaeTomei.luau）
TemaeTomeiController.start()
-- カメラから自分の体を遮る蔵の部品を自分の画面でだけ透かす（KuraSukashi.luau。#184）
KuraSukashiController.start()
-- 兵站切断の体の足元の沈んだ色と下へ落ちる粒と短い文を自分の画面で出す（#101。判定はサーバーだけが決める）
AuraController.start()
-- 効果音を先に読み込み、最初に鳴らすときの遅れを無くす
task.spawn(SoundPlayer.preload)
-- 選んだ・出撃したステージで話す人物の顔と立ち絵を先に読み込む（#527）
KaoSakiyomi.start()
-- 倒れるモーションを先に読み込む。読み込む前は、最初に倒したときに約 0.3 秒だけ基本の姿（両腕を広げて立つ姿）が見える（#142）
task.spawn(function()
	local animation = Instance.new("Animation")
	animation.AnimationId = Motions.geninContentOf("Taore", "Bone") :: string
	ContentProvider:PreloadAsync({ animation })
end)
