--!strict
-- 秘計の伏兵。発動者の足元に味方の部隊（伏兵部隊）を潜ませ、近づいた相手の部隊・上忍か首領・プレイヤーを奇襲して士気を下げる。
-- 伏兵部隊は部隊のデータ（ButaiService）で持ち、潜んでいる間は印（Butai.fukuhei）を付ける。
-- 奇襲の判定は ReplicatedStorage.Shared.Fukuhei、兵数と距離は Config.luau の Fukuhei 節にある。潜んでいられる時間の期限は無い
-- （#113 の PM判断 2026-10-24。前は Hikei 節の Duration.Fukuhei の 120 秒）。発動の入口・使用記録・効果の管理は HikeiService にある。
--
-- - 設計の表の「指定地点」は、発動者の足元とする。道の障壁を置いている間は、部隊を作るとき（ButaiService.add）と同じく
--   範囲の中へ寄せた点（secchiIchiOf）で、設置を断るかの判定・部隊・×・最後にいた拠点をそろえる。置いた位置が拠点の範囲の
--   中なら、その拠点を最後にいた拠点として持つ
-- - 設置地点の SecchiKinshiRadius 以内に生きている相手がいれば、兵を引き出す前と部隊を作る前に断り、理由（NearTeki）を返す
--   （#113 の PM判断 2026-10-24 14:51「敵の目の前では伏兵を設置できない」。敵味方共通。判定は Fukuhei.secchiFukaOf）。
--   使用回数・予備兵を消費せず、部隊・見た目・カットインも作らない。相手の部隊はデータの中心と出ている下忍の個体の位置
--   （EnemyService の生きている体）、上忍と首領の本人は個体が出ていれば個体の位置、出ていなければデータの位置で見る。
--   設置地点（範囲の中へ寄せた後の点）から落石の岩か道の障壁の壁に隔てられた相手は数えない（#114 の PM判断 2026-10-27 13:51 の2
--   「近くで見通せる相手がいれば従来どおり禁止し、岩・壁で隔てられた相手だけなら禁止対象から除く。設置点への補正後の位置で判定」。
--   見方は奇襲の判定と同じ mitooshiOf）。断った記録と、隔てられて除いた相手は窓口の DumpFukuheiSecchi で見る。置いた後に相手が
--   来たら今までどおり奇襲する（隔てられていた相手も、岩が消えるなどで見通せれば奇襲の判定で奇襲する）
-- - 潜んでいる間は、交戦の相手を決める対象（ButaiService）にも、方針の迎え撃つ相手（HoshinService）にも、
--   拠点の守備と攻める軍（KyotenService）にもならない。方針で動かさないので、その場から動かない
-- - 部隊を進める間隔（Config.luau の Butai 節の MoveInterval）ごとに、潜んでいる伏兵部隊の KishuRadius 以内に
--   相手の部隊の中心か、相手がプレイヤーの軍ならプレイヤーが来たかを確かめ、来たら奇襲する。味方軍の伏兵部隊は、倒れていない
--   敵軍の上忍か首領の本人が JoninKishuRadius 以内に来ても奇襲する（#113 の PM判断 2026-10-21 19:57）。本人の位置は、個体が
--   出ていれば個体の位置（JoninKotaiService のモデルの HumanoidRootPart）、出ていなければデータの位置（JoninService）
-- - 伏兵部隊からの間を落石の岩か道の障壁の壁が隔てる相手は、半径の中でもきっかけにしない（#114 の PM判断 2026-10-27 11:46
--   「岩・道の障壁の壁を挟んだ相手は伏兵の奇襲の引き金にしない…置いた伏兵は待機を続け、壁越しの相手だけで姿を現したり士気低下・
--   将の隙を発生させたりしない。両軍共通」）。上忍と首領の本人・部隊の中心・プレイヤーのどれも同じに除き、残りの相手から今までの
--   順と距離で選ぶ（Fukuhei.kishuOf の mitooshi）。岩は、交戦の始まり（ButaiService.startKosen）と同じく伏兵部隊の軍か相手の軍を
--   止める岩の並び（ButaiService.iwaOf）を、縁ちょうどまで横切れば隔てるとみなす（Rakuseki.mitooshiOf）。壁は道の障壁を置いている
--   間だけ、2点の間に壁が無いか（MichiShohekiService.mitooshi）で見る。判定は部隊を進める間隔ごとに岩と壁を引き直すので、岩が
--   消えたら次の間隔で奇襲する。除いた相手は窓口の DumpFukuhei の senpuku と kishu の saegirare で見る
-- - 上忍の本人がきっかけのときは、交戦と士気の相手にする率いる部隊の中心も伏兵部隊から見通せることを見て、隔てられていればその
--   上忍をきっかけにしない（#114 の PM判断 2026-10-27 13:51 の1「上忍本人がきっかけでも、率いる部隊を伏兵の交戦相手・士気低下の
--   対象にする前に…隔てられていないか確認する」「交戦相手がいない場合は空振りで使用済みにならない形」。Fukuhei.kishuOf）。
--   ほかの見通せる相手で奇襲し、いなければ潜み続ける。部隊を失った上忍と首領は今までどおり本人だけを見る。奇襲で交戦を始める
--   相手は見通せる部隊だけになるので、道の障壁の壁越しに交戦を始めない（ButaiService.startKosen も岩越し・壁越しは断る。#114 の
--   PM判断 2026-10-28 朝）
-- - 合流する前の増援の部隊（ButaiService.zoenOf がある部隊。将へ走る・岩の手前で待つ・その場で待つ・帰還中のどれも）の中心は、
--   半径の中でもきっかけにしない（#113 の PM判断 2026-10-27 17:48「合流途上の増援部隊を伏兵の奇襲対象から一時的に外し、伏兵は
--   潜伏を維持する」「敵味方共通」）。前は増援で奇襲すると、姿を現して士気を下げても ButaiService.startKosen が増援との交戦を断るので、
--   交戦も追撃も隙も無いまま攻略に移る空振りになった。増援だけを除き、ほかの相手（上忍と首領の本人・ほかの部隊の中心・プレイヤー）
--   から今までの順と距離で選び、増援しかいなければ潜み続ける（使用済みにせず、姿も×もそのまま、士気も下げない）。合流して増援の
--   部隊が外れた後と、上忍が撃破されて増援の印が外れた後（ButaiService.setZoen）は、今までどおりの相手。判定は Fukuhei.kishuOf で、
--   増援かは unitOf が部隊ごとに渡す。設置を断る判定（secchiFukaOf）は今までどおり増援の部隊も数える。半径の中で外した増援は
--   窓口の DumpFukuhei の senpuku と kishu の zoen で見る
-- - 奇襲すると姿を現し（ButaiService.reveal）、相手の部隊があればその士気を KishuShiki だけずっと下げてから、すぐ交戦を始める
--   （ButaiService.startKosen）。上忍か首領の本人で奇襲したら、その上忍が率いる部隊が相手（中心が遠くても）。首領と部隊を
--   失った上忍なら、相手の部隊は無く士気も下げない。相手がほかの部隊と交戦中でも、待たずにその交戦に加わる（#89 の PM判断
--   2026-10-22 18:41「発動後の伏兵が実際に参戦できる」。前は相手が空くまで交戦を始められなかった）。奇襲は伏兵部隊ごとに1回で、
--   兵を足しも使い直しもしない
-- - 奇襲した伏兵部隊は効果を終え、普通の部隊として残る。味方軍の伏兵部隊は、奇襲した位置に一番近い自分の軍の拠点を担当の拠点に
--   して攻略の方針に1回だけ入れ（HoshinService.addHoshin。#113 の PM判断 2026-10-21 19:41）、交戦が終われば次の判断で
--   道に沿って次の相手の拠点へ向かう（孤立・撤退も配置の部隊と同じ判断）。敵軍の伏兵部隊は今までどおり方針を持たず、
--   その場にとどまる。奇襲したことは kishu で知らせ、きっかけ・距離・交戦・方針を記録に残す（窓口の DumpFukuhei）
-- - 追撃（#113 の PM判断 2026-10-24 00:40「伏兵は発動のきっかけとなった敵将を初期優先標的にし、その将が近くに生存しているのに他拠点へ
--   攻略移動しない。敵将が単騎・兵0でも本人へ接近して攻撃する」）。奇襲した味方軍の伏兵部隊は、きっかけの敵将（Fukuhei.tsuigekiSakiOf。
--   首領は除く）をキャラクター ID で持って追う。追う間は方針の判断を止め（HoshinService.setTsuigeki）、部隊を進める間隔ごとに
--   Fukuhei.tsuigekiOf で追い方を決める。将が兵数のある部隊を率いていればその部隊と交戦し（ButaiService.startKosen。ほかの部隊と
--   交戦中の部隊でも加わる。随伴の兵が全滅して増援の部隊を率い直したら、その部隊と交戦し直す）、率いていなければ将の本人の位置へ
--   まっすぐ向かう（道の障壁を置いている間は ButaiService が範囲の中を回り込む。理由は迎え撃ちの Geigeki、ミニマップの行き先は将の
--   名前）。本人が交戦の距離の内に来たら JoninService がデータの上で将を攻めさせ（JoninService.setTsuigeki。間を岩か道の障壁の壁が
--   隔てる間は削らず、距離の内でも接していると数えないので、隔てられたままなら 15 秒で攻略に戻る。#114 の PM判断
--   2026-10-27 15:48）、見えている所では伏兵部隊の下忍の個体が単騎の将の個体へ斬りかかる（EnemyService の単騎の上忍への
--   斬りかかり。追う将は EnemyService.setTsuigekiProvider で渡し、伏兵部隊の個体はその将の斬りかかる枠へほかの部隊の個体より
--   先に入り、枠に入った個体は個体戦の相手を新しく持たずに
--   斬り続ける。個体戦の相手を持つ伏兵の個体も、枠に空きがあれば組を外して枠へ回る。#113 の PM判断 2026-10-24 朝「画面内の伏兵個体の
--   接近・斬りかかり」）。将が倒れるか戦場にいない・離れた・岩の手前で止められた・接しない間が続いたら、追うのをやめて攻略の方針の
--   判断に戻す（個体も枠を先に取らなくなる）。追った記録と最後の攻める相手・向かう先・追う将を斬っている伏兵の個体の数は
--   窓口の DumpFukuhei で見る。将の部隊が伏兵部隊から岩か道の障壁の壁に隔てられている間は、その部隊との交戦を始めない（#114 の
--   PM判断 2026-10-27 13:51 の1「壁越しの交戦・追撃を成立させず」。増援を率い直した部隊が壁の向こうにいるときなど。岩越しと
--   壁越しは startKosen も断る）。動かずに待ち、接しない間が続けば攻略に戻る。見方は奇襲の判定と同じ（mitooshiOf）
-- - きっかけの敵将の隙（#113 の PM判断 2026-10-24 本人プレイFB「発動の引き金になった敵武将は、発動時点から30秒間、攻撃せず、
--   その場の近くで極めてゆっくり後ずさる」）。味方軍の伏兵部隊が奇襲したら、きっかけの敵将の本人（Atozusari.taishoOf。上忍と首領。
--   部隊がきっかけならその部隊を率いる上忍のうち、奇襲したときに伏兵部隊から TsuigekiRadius 以内の将だけ。#113 の PM判断
--   2026-10-27。さらに伏兵部隊から本人を見通せる将だけ。#114 の PM判断 2026-10-27 13:51 の2。見方は奇襲の判定と同じ mitooshiOf）の
--   隙を JoninService.startAtozusari で始める。隔てられて始めなかったことは記録の honninSaegirare で見る。隙の間の攻撃の止め方と
--   後ずさりは JoninService と JoninKotaiService、秒と速さと距離は Config.luau の Fukuhei 節の Atozusari*。追撃とは別に数え、
--   追うのをやめても伏兵部隊が減っても隙は短くしない
-- - 奇襲の戦いの間（きっかけの敵将を追う間か、奇襲で交戦を始めた相手とまだ交戦している間。kishuChuOf）の伏兵部隊は、
--   GeninKotaiService.setKishuProvider で知らせ、下忍の個体の目標と出す順を増援と同じく先にさせ、味方軍の伏兵なら味方軍の枠の
--   共用枠を使わせる（#181 の PM判断 2026-10-24 09:52 の見直し条件「発動した伏兵が枠待ちで攻撃できない」。ほかの味方の部隊の
--   見えている兵が味方軍の枠を押さえて、伏兵の兵が出なかった）。交戦が終わって攻略の方針に戻った後は、ほかの部隊と同じ
-- - 奇襲は伏兵の実発火として HikeiService.hakka に渡し、伏兵を使ったプレイヤーの本人に秘計の墨帯のカットインを出させる
--   （#182 の PM判断 2026-10-22 18:47。本人がその場を離れていても届く。上忍と首領の伏兵は送らない）。潜んだまま撤去されたときと
--   ステージの終わりでは渡さない
-- - 潜む時間の期限は無く、その戦闘で奇襲するまで潜む（#113 の PM判断 2026-10-24。敵軍の伏兵部隊も同じ。戦闘をまたいで残さない）。
--   奇襲せずにステージが終わったら、伏兵部隊は消える（兵数の減少には数えない）
-- - 世界には置物も札も出さない（#113 の PM判断 2026-10-24。前は味方軍の伏兵部隊の足元に草むらと「伏兵 N」の札を置いていた）。
--   味方軍の伏兵部隊の場所は、ミニマップに×だけを出す（MinimapService.setShikake。敵軍の伏兵部隊は出さない。潜んでいる伏兵部隊は
--   どちらの軍でも ReplicatedStorage.Butai にも置かない（ButaiService））。×は、奇襲したとき・兵が 0 になって消えたなどで
--   撤去したとき（部隊を進める間隔ごとに確かめる）・ステージが終わったときに外す（MinimapService.removeShikake）
-- - 軍団の帳簿を使うステージ（#181。今は全ステージ）の間だけ、GundanService が setHeisuProvider で伏兵部隊の兵数を出所の軍団の
--   予備兵から決める。0 兵なら発動せず、理由（NoYobihei）を返す（使用回数を消費しない）。戦闘中に潜んだまま外す伏兵部隊
--   （置いた直後に効果を作れなかった・効果が潜んだまま終わった）は、返却（ButaiService.remove の Henkyaku）で外し、生き残りを
--   同じ軍団の予備兵へ戻す。潜んだまま決着した伏兵部隊は帳簿へ返さない（決着の受け手は ButaiService・HikeiService・
--   GundanService の順で、効果を終える前に ButaiService が部隊を片付けているので、返却で外す部隊がもう無い）。帳簿の予備兵は
--   決着の時の数のままで、次の出撃で作り直す（#181 の PM判断 2026-10-27「決着処理順を組み替えず現状を採用」。戦闘をまたいで
--   兵を持ち越さない）。登録していなければ今までどおり

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Atozusari = require(ReplicatedStorage.Shared.Atozusari)
local Butai = require(ReplicatedStorage.Shared.Butai)
local Config = require(ReplicatedStorage.Shared.Config)
local Fukuhei = require(ReplicatedStorage.Shared.Fukuhei)
local Gun = require(ReplicatedStorage.Shared.Gun)
local Hikei = require(ReplicatedStorage.Shared.Hikei)
local Jonin = require(ReplicatedStorage.Shared.Jonin)
local Rakuseki = require(ReplicatedStorage.Shared.Rakuseki)
local Shikake = require(ReplicatedStorage.Shared.Shikake)
local StagePhase = require(ReplicatedStorage.Shared.StagePhase)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local ButaiService = require(script.Parent.ButaiService)
local EnemyService = require(script.Parent.EnemyService)
local GeninKotaiService = require(script.Parent.GeninKotaiService)
local HikeiService = require(script.Parent.HikeiService)
local HoshinService = require(script.Parent.HoshinService)
local JoninKotaiService = require(script.Parent.JoninKotaiService)
local JoninService = require(script.Parent.JoninService)
local KyotenService = require(script.Parent.KyotenService)
local MichiShohekiService = require(script.Parent.MichiShohekiService)
local MinimapService = require(script.Parent.MinimapService)
local StageService = require(script.Parent.StageService)

local FukuheiService = {}

local HIKEI_ID: Shikake.HikeiId = "Fukuhei"

local kishuEvent = Instance.new("BindableEvent")
-- 伏兵部隊が奇襲したときに、伏兵を使った人の ID（プレイヤーは UserId の文字列、上忍と首領はその ID）・その軍・
-- 伏兵部隊の ID・奇襲した相手の部隊の ID（プレイヤーを奇襲したなら nil）で発火する（戦況の台詞が受ける）
FukuheiService.kishu = kishuEvent.Event

-- 潜んでいる伏兵部隊
type Entry = {
	effect: Hikei.Effect,
	butai: string,
}

-- 伏兵部隊の兵数を決める関数。発動の中身・作る伏兵部隊の ID・欲しい兵数を受け取り、出す兵数と、0 のときの理由を返す
export type HeisuProvider = (
	context: HikeiService.Context,
	butaiId: string,
	want: number
) -> (number, Hikei.UseFailure?)

-- 窓口の DumpFukuhei に出す、岩か道の障壁の壁に隔てられて奇襲のきっかけから除いた相手1つ（きっかけの種類 kikkake・部隊か上忍と
-- 首領の ID id（プレイヤーは無い）・伏兵部隊からの距離 kyori・本人は見通せるが率いる部隊が隔てられて除いた上忍なら、その部隊
-- butai。#114 の PM判断 2026-10-27 13:51 の1）
type SaegirareJson = { kikkake: Fukuhei.Kikkake, id: string?, kyori: number, butai: string? }

-- 窓口の DumpFukuhei に出す、半径の中に中心があるが合流する前の増援の部隊なので奇襲のきっかけから外した部隊1つ（部隊 ID id・
-- 伏兵部隊からの距離 kyori・合流する上忍 jonin。#113 の PM判断 2026-10-27 17:48）
type ZoenHazushiJson = { id: string, kyori: number, jonin: string }

-- 奇襲の記録（窓口の DumpFukuhei で見る）。距離は伏兵部隊の位置からの水平の距離
type Kiroku = {
	butai: string,
	gun: Gun.Gun,
	-- 置いてから奇襲するまでの秒
	byo: number,
	kikkake: Fukuhei.Kikkake,
	-- きっかけまでの距離（Butai は部隊の中心、Jonin は本人、Player はプレイヤーまで）
	kyori: number,
	-- 交戦の相手の部隊と、その中心までの距離
	aite: string?,
	aiteKyori: number?,
	-- 上忍か首領（きっかけの本人か、相手の部隊を率いる上忍）と、その本人までの距離と、本人の位置を個体から読んだかと、本人が
	-- 岩か道の障壁の壁に隔てられていたか（隔てられていれば true。#114 の PM判断 2026-10-27 13:51 の2。部隊がきっかけで隔てられた
	-- 率いる上忍は隙にしない）
	jonin: string?,
	honninKyori: number?,
	kotai: boolean?,
	honninSaegirare: boolean?,
	-- 交戦を始めたか。始められなかったときに、相手が交戦していた部隊
	kosen: boolean,
	aiteKosen: string?,
	-- 入れた方針と担当の拠点（味方軍の伏兵部隊だけ）
	hoshin: string?,
	tanto: string?,
	-- 追い始めた将（味方軍の伏兵部隊だけ。#113 の PM判断 2026-10-24 00:40）
	tsuigeki: string?,
	-- 隙を始めた将（味方軍の伏兵部隊だけ。部隊がきっかけで率いる上忍が TsuigekiRadius より遠いか、岩か壁に隔てられていれば nil。
	-- #113 の PM判断 2026-10-27・#114 の PM判断 2026-10-27 13:51 の2）
	atozusari: string?,
	-- 奇襲したときに、半径の中にいたが岩か道の障壁の壁に隔てられて除いた相手（#114 の PM判断 2026-10-27 11:46。無ければ nil）
	saegirare: { SaegirareJson }?,
	-- 奇襲したときに、半径の中にいたが合流する前の増援の部隊なので外した部隊（#113 の PM判断 2026-10-27 17:48。無ければ nil）
	zoen: { ZoenHazushiJson }?,
}

-- 奇襲の記録を残す数（出撃ごとに空にする）
local KIROKU_MAX = 20

-- 将を追っている伏兵部隊（#113 の PM判断 2026-10-24 00:40）。時刻は HikeiService.now
type Tsuigeki = {
	-- 追う将のキャラクター ID
	jonin: string,
	-- 追い始めた時刻と、最後に接した（将の部隊と交戦したか、本人が交戦の距離の内にいたか、ほかの部隊と交戦していた）時刻
	kaishiAt: number,
	sesshokuAt: number,
	-- 最後の間隔の追い方・攻める相手（Butai は将の部隊 ID、Honnin は将のキャラクター ID）・向かう位置・将の本人までの距離
	kind: Fukuhei.TsuigekiKind?,
	aite: string?,
	ikisaki: Fukuhei.Point?,
	kyori: number?,
	-- 最後の間隔で、将の部隊が岩か道の障壁の壁に隔てられて交戦を始めなかったか（#114 の PM判断 2026-10-27 13:51 の1）
	saegirare: boolean?,
}

-- 追うのをやめた理由。Fukuhei.TsuigekiOwari と、伏兵部隊が全滅したか外された（Zenmetsu）
type OwariRiyu = Fukuhei.TsuigekiOwari | "Zenmetsu"

-- 追うのをやめた記録（窓口の DumpFukuhei の owari）。byo は追った秒、kyori は最後の将の本人までの距離
type OwariKiroku = {
	butai: string,
	jonin: string,
	riyu: OwariRiyu,
	byo: number,
	kyori: number?,
}

-- 本人の位置へ向かう伏兵部隊の目的地を、将がこの距離（スタッド）より動いたら置き直す
local SAKI_ZURE = 3

-- 伏兵部隊の ID から引く、潜んでいる伏兵部隊
local hidden: { [string]: Entry } = {}
-- 伏兵部隊の兵数を決める関数（軍団の帳簿を使う間だけ GundanService が渡す）
local heisuProvider: HeisuProvider? = nil
-- 伏兵部隊に振る番号
local nextNumber = 1
-- 奇襲の記録（古い順）
local kirokuList: { Kiroku } = {}
-- 伏兵部隊の ID から引く、将を追っている様子と、追うのをやめた記録（古い順。KIROKU_MAX まで）
local tsuigekiOf: { [string]: Tsuigeki } = {}
local owariList: { OwariKiroku } = {}
-- 伏兵部隊の ID から引く、奇襲で交戦を始めた相手の部隊の ID（その相手と交戦している間は奇襲の戦いの間。kishuChuOf）。
-- 交戦が終わったら、部隊を進める間隔ごとに外す（同じ相手とまた交戦しても、奇襲の戦いには数えない）
local kishuAiteOf: { [string]: string } = {}

-- 伏兵部隊 butaiId のミニマップの×を、理由 riyu で外す（×が無ければ何もしない）
local function removeBatsu(butaiId: string, riyu: Shikake.Riyu)
	MinimapService.removeShikake(HIKEI_ID, butaiId, riyu)
end

local function newButaiId(): string
	while ButaiService.get(`Fukuhei{nextNumber}`) do
		nextNumber += 1
	end
	local id = `Fukuhei{nextNumber}`
	nextNumber += 1
	return id
end

-- 伏兵部隊の兵数を決める関数を登録する（nil で外して、今までどおり Config.luau の Fukuhei 節の Heisu を出す）
function FukuheiService.setHeisuProvider(provider: HeisuProvider?)
	heisuProvider = provider
end

-- 伏兵の設置を断った記録（窓口の DumpFukuheiSecchi。#113 の PM判断 2026-10-24 14:51）。時刻は HikeiService.now
type Kotowari = {
	-- 使った人の ID（プレイヤーは UserId の文字列、上忍と首領はキャラクター ID）と画面の名前と軍
	user: string,
	name: string,
	gun: Gun.Gun,
	-- 設置地点と、一番近い近すぎた相手
	position: Fukuhei.Point,
	aite: Fukuhei.SecchiAite,
	at: number,
}

-- 断った記録（古い順。KOTOWARI_MAX まで。出撃ごとに空にする）
local KOTOWARI_MAX = 20
local kotowariList: { Kotowari } = {}

local function addKotowari(context: HikeiService.Context, position: Fukuhei.Point, aite: Fukuhei.SecchiAite)
	table.insert(kotowariList, {
		user = context.user,
		name = context.userName,
		gun = context.gun,
		position = position,
		aite = aite,
		at = context.now,
	})
	while #kotowariList > KOTOWARI_MAX do
		table.remove(kotowariList, 1)
	end
end

local function activate(context: HikeiService.Context): (boolean, Hikei.UseFailure?)
	local point = FukuheiService.secchiIchiOf({ x = context.position.X, z = context.position.Z })
	-- 設置地点の近くに生きている相手がいれば、兵を引き出す前に断る（使用回数・予備兵・部隊番号を使わない）
	local aite = FukuheiService.secchiFukaOf(point, context.gun)
	if aite then
		addKotowari(context, point, aite)
		return false, "NearTeki"
	end
	local id = newButaiId()
	local heisu = Config.Fukuhei.Heisu
	local provider = heisuProvider
	if provider then
		local amount, failure = provider(context, id, heisu)
		if amount <= 0 then
			return false, failure or "NoYobihei"
		end
		heisu = amount
	end
	local butai = ButaiService.add({
		id = id,
		gun = context.gun,
		heisu = heisu,
		position = point,
		jonin = nil,
		-- 置いた位置が拠点の範囲の中なら、その拠点を最後にいた拠点にする（攻略に入った後、その拠点から道をたどる）
		kyoten = KyotenService.kyotenAt(point),
		fukuhei = true,
	})
	if not butai then
		return false, "NoTarget"
	end
	local effect = HikeiService.addEffect({
		hikei = HIKEI_ID,
		user = context.user,
		gun = context.gun,
		target = butai.id,
		targetGun = context.gun,
		now = context.now,
		-- 期限は無い（Config.luau の Hikei 節の Duration に伏兵を置かない。#113 の PM判断 2026-10-24）
		duration = nil,
	})
	if not effect then
		ButaiService.remove(butai.id, "Henkyaku")
		return false, "NoTarget"
	end
	hidden[butai.id] = { effect = effect, butai = butai.id }
	-- 世界には何も置かず、ミニマップに×だけを出す。位置は伏兵部隊のデータの位置（道の障壁の範囲へ寄せた後）。
	-- 敵軍の伏兵部隊は MinimapService が出さない
	MinimapService.setShikake(HIKEI_ID, butai.id, context.gun, butai.position.x, butai.position.z)
	return true, nil
end

-- 効果が終わったらミニマップの×を外し、潜んだままなら伏兵部隊を消す（奇襲した伏兵部隊は残す）。×は奇襲で先に外している。
-- ステージの終わりのほかは、伏兵部隊が兵 0 で消えたなどで撤去したとき（watch。期限は無い）。ステージの終わりでは、
-- ButaiService が先に部隊を片付けているので、返却で外す部隊は無い（帳簿へ返さない。冒頭）
local function finish(effect: Hikei.Effect, reason: HikeiService.FinishReason)
	local butaiId = effect.target
	removeBatsu(butaiId, if reason == "StageEnd" then "StageEnd" else "Tekkyo")
	local entry = hidden[butaiId]
	if not entry or entry.effect ~= effect then
		return
	end
	hidden[butaiId] = nil
	-- 戦闘中に潜んだまま消える伏兵部隊の残りは、出所へ返す（軍団の帳簿を使う間。使わなければ外し方は問わない）
	ButaiService.remove(butaiId, "Henkyaku")
end

local function round(value: number): number
	return math.round(value * 10) / 10
end

-- 部隊 butai の、伏兵の判定に渡す形。合流する前の増援の部隊なら、合流する上忍（ButaiService.zoenOf）を添える（奇襲のきっかけに
-- しない。#113 の PM判断 2026-10-27 17:48）
local function unitOf(butai: Butai.Butai): Fukuhei.Unit
	return {
		id = butai.id,
		gun = butai.gun,
		position = butai.position,
		heisu = butai.heisu,
		fukuhei = butai.fukuhei,
		zoen = ButaiService.zoenOf(butai.id),
	}
end

-- 軍 gun の伏兵部隊から相手を見通せるかを確かめる関数（#114 の PM判断 2026-10-27 11:46「岩・道の障壁の壁を挟んだ相手は伏兵の奇襲の
-- 引き金にしない」）。落石の岩は、交戦の始まり（ButaiService.startKosen の岩の隔て）と同じく、伏兵部隊の軍か相手の軍を止める岩の
-- 並びを縁ちょうどまで横切れば隔てるとみなす（Rakuseki.mitooshiOf。岩は両軍を止めるので、今はどの岩も。プレイヤーを止めるのも
-- どの岩も）。道の障壁を置いている間は、2点の間に壁が無いか（MichiShohekiService.mitooshi）も見る。岩も障壁も無ければ nil
-- （距離だけで判定する）
local function mitooshiOf(gun: Gun.Gun): Fukuhei.Mitooshi?
	local iwa = table.clone(ButaiService.iwaOf(gun))
	for _, narabi in ButaiService.iwaOf(Gun.opponentOf(gun)) do
		table.insert(iwa, narabi)
	end
	local kabe = if MichiShohekiService.isActive() then MichiShohekiService.mitooshi else nil
	return Rakuseki.mitooshiOf(iwa, kabe)
end

-- 岩か道の障壁の壁に隔てられて奇襲のきっかけから除いた相手（Fukuhei.saegirareOf）を、窓口に出す形にする。無ければ nil
local function saegirareJson(list: { Fukuhei.Saegirare }): { SaegirareJson }?
	if #list == 0 then
		return nil
	end
	local result: { SaegirareJson } = {}
	for _, item in list do
		table.insert(result, { kikkake = item.kikkake, id = item.id, kyori = round(item.distance), butai = item.butai })
	end
	return result
end

-- 合流する前の増援の部隊なので奇襲のきっかけから外した部隊（Fukuhei.zoenHazushiOf）を、窓口に出す形にする。無ければ nil
local function zoenHazushiJson(list: { Fukuhei.ZoenHazushi }): { ZoenHazushiJson }?
	if #list == 0 then
		return nil
	end
	local result: { ZoenHazushiJson } = {}
	for _, item in list do
		table.insert(result, { id = item.id, kyori = round(item.distance), jonin = item.zoen })
	end
	return result
end

-- 上忍か首領の本人。位置は、個体が出ていれば個体の位置（モデルの HumanoidRootPart）、出ていなければデータの位置。
-- 個体の位置を読んだら kotaiIds（渡していれば）にキャラクター ID を入れる
local function honninOf(jonin: Jonin.Jonin, kotaiIds: { [string]: boolean }?): Fukuhei.Jonin
	local position = { x = jonin.position.x, z = jonin.position.z }
	local model = JoninKotaiService.modelOf(jonin.id)
	local root = if model then model:FindFirstChild("HumanoidRootPart") else nil
	if root and root:IsA("BasePart") then
		position = { x = root.Position.X, z = root.Position.Z }
		if kotaiIds then
			kotaiIds[jonin.id] = true
		end
	end
	return {
		id = jonin.id,
		gun = jonin.gun,
		position = position,
		butai = jonin.butai,
		defeated = Jonin.isDefeated(jonin),
		shuryo = jonin.shuryo,
	}
end

-- 上忍と首領の本人（倒れた上忍と首領も入れる。判定が外す）。kotaiIds に、個体の位置を読んだ上忍と首領のキャラクター ID を入れる
local function joninsOf(kotaiIds: { [string]: boolean }): { Fukuhei.Jonin }
	local result: { Fukuhei.Jonin } = {}
	for _, jonin in JoninService.list() do
		table.insert(result, honninOf(jonin, kotaiIds))
	end
	return result
end

-- 奇襲した味方軍の伏兵部隊を、奇襲した位置に一番近い自分の軍の拠点を担当の拠点にして攻略の方針に入れる
-- （HoshinService.addHoshin。1回だけ）。入れたら担当の拠点を返す
local function joinKoryaku(butai: Butai.Butai): string?
	local kyotenList: { Fukuhei.Kyoten } = {}
	for _, kyoten in KyotenService.list() do
		local center = KyotenService.centerOf(kyoten.id)
		if center then
			table.insert(kyotenList, { id = kyoten.id, gun = kyoten.gun, x = center.x, z = center.z })
		end
	end
	local tanto = Fukuhei.tantoOf(butai.position, butai.gun, kyotenList)
	if tanto and HoshinService.addHoshin(butai.id, "Koryaku", tanto) then
		return tanto
	end
	return nil
end

-- 奇襲の記録を足す。KIROKU_MAX を超えたら古いものから捨てる
local function addKiroku(kiroku: Kiroku)
	table.insert(kirokuList, kiroku)
	while #kirokuList > KIROKU_MAX do
		table.remove(kirokuList, 1)
	end
end

-- 伏兵部隊 butaiId が将を追うのをやめる。方針の判断に戻し（HoshinService.setTsuigeki。その場で止まり、次の判断から攻略）、
-- データの上で将を攻めるのもやめさせ、記録に残す。追っていなければ何もしない
local function endTsuigeki(butaiId: string, riyu: OwariRiyu, now: number)
	local tsuigeki = tsuigekiOf[butaiId]
	if not tsuigeki then
		return
	end
	tsuigekiOf[butaiId] = nil
	JoninService.setTsuigeki(butaiId, nil)
	HoshinService.setTsuigeki(butaiId, false)
	table.insert(owariList, {
		butai = butaiId,
		jonin = tsuigeki.jonin,
		riyu = riyu,
		byo = round(now - tsuigeki.kaishiAt),
		kyori = if tsuigeki.kyori then round(tsuigeki.kyori) else nil,
	})
	while #owariList > KIROKU_MAX do
		table.remove(owariList, 1)
	end
end

-- 将を追う伏兵部隊の、この間隔の追い方を決めて動かす（Fukuhei.tsuigekiOf。決まりは冒頭）
local function stepTsuigeki(butaiId: string, tsuigeki: Tsuigeki, now: number)
	local butai = ButaiService.get(butaiId)
	if not butai then
		endTsuigeki(butaiId, "Zenmetsu", now)
		return
	end
	local jonin = JoninService.get(tsuigeki.jonin)
	local honnin = if jonin then honninOf(jonin, nil) else nil
	-- 将が率いる兵数のある部隊（随伴の兵が全滅したら無く、増援を率い直したらその部隊）
	local led = if jonin and jonin.butai then ButaiService.get(jonin.butai) else nil
	local joninButai = if led and led.heisu > 0 and led.gun ~= butai.gun and not led.fukuhei then led.id else nil
	local aiteList = ButaiService.aiteListOf(butaiId)
	-- 将の部隊が伏兵部隊から岩か道の障壁の壁に隔てられているか（#114 の PM判断 2026-10-27 13:51 の1。奇襲の判定と同じ見方）
	local mitooshi = mitooshiOf(butai.gun)
	local saegirare = false
	if led and joninButai then
		saegirare = mitooshi ~= nil and not mitooshi(butai.position.x, butai.position.z, led.position.x, led.position.z)
	end
	-- 部隊を率いない将の本人が伏兵部隊から岩か壁に隔てられているか（#114 の PM判断 2026-10-27 15:48。隔てられている間は
	-- JoninService がデータの上で削らないので、距離の内でも接していると数えず、15 秒の期限を進める。削る判定と同じ見方と距離）
	local honninSaegirare = honnin ~= nil
		and joninButai == nil
		and mitooshi ~= nil
		and not mitooshi(butai.position.x, butai.position.z, honnin.position.x, honnin.position.z)
	local result = Fukuhei.tsuigekiOf({
		position = butai.position,
		aiteList = aiteList,
		iwaTomari = ButaiService.isIwaTomari(butaiId),
		jonin = honnin,
		joninButai = joninButai,
		hanareByo = now - tsuigeki.sesshokuAt,
		saegirare = saegirare,
		honninSaegirare = honninSaegirare,
	})
	tsuigeki.kyori = result.kyori
	tsuigeki.saegirare = if result.kind == "Butai" and saegirare then true else nil
	local owari = result.owari
	if owari then
		endTsuigeki(butaiId, owari, now)
		return
	end
	if result.sesshoku or #aiteList > 0 then
		tsuigeki.sesshokuAt = now
	end
	tsuigeki.kind = result.kind
	if result.kind == "Butai" then
		-- 将の部隊と交戦する（ほかの部隊と交戦中の部隊でも加わる）。交戦している間は動かない。岩か壁に隔てられていれば交戦を
		-- 始めずに待つ（#114 の PM判断 2026-10-27 13:51 の1）
		local aite = result.butai :: string
		tsuigeki.aite = aite
		tsuigeki.ikisaki = nil
		if result.hajimeru then
			ButaiService.startKosen(butaiId, aite)
		end
		if butai.mokutekichi then
			ButaiService.setMokutekichi(butaiId, nil)
		end
	else
		-- 将の本人の位置へ向かう。ほかの部隊と交戦している間は動かず、交戦が終わったら向かう
		local position = result.position :: Fukuhei.Point
		tsuigeki.aite = tsuigeki.jonin
		tsuigeki.ikisaki = position
		local current = butai.mokutekichi
		if
			Butai.distance(butai.position, position) > SAKI_ZURE
			and (not current or Butai.distance(current, position) > SAKI_ZURE)
		then
			ButaiService.setMokutekichi(butaiId, position, nil, nil, tsuigeki.jonin)
		end
	end
	ButaiService.setRiyu(butaiId, "Geigeki", nil)
end

-- 奇襲した伏兵部隊 butaiId に将 joninId を追わせ始める（方針の判断を止め、データの上で将を攻めさせ、すぐ1回動かす）
local function startTsuigeki(butaiId: string, joninId: string)
	local now = HikeiService.now()
	local tsuigeki: Tsuigeki = {
		jonin = joninId,
		kaishiAt = now,
		sesshokuAt = now,
		kind = nil,
		aite = nil,
		ikisaki = nil,
		kyori = nil,
		saegirare = nil,
	}
	tsuigekiOf[butaiId] = tsuigeki
	HoshinService.setTsuigeki(butaiId, true)
	JoninService.setTsuigeki(butaiId, joninId)
	stepTsuigeki(butaiId, tsuigeki, now)
end

-- 奇襲する。姿を現し、相手の部隊がいれば士気を下げてから交戦を始め、効果を終える。味方軍の伏兵部隊は攻略の方針に入れ、
-- きっかけの敵将がいれば先にその将を追わせる（#113 の PM判断 2026-10-24 00:40）。
-- 相手の部隊がほかの部隊と交戦中でも、待たずにその交戦に加わる（記録の aiteKosen に、相手が交戦していた部隊を残す）。
-- jonins は判定に渡した上忍と首領の本人、kotaiIds は本人の位置を個体から読んだ上忍と首領、saegirare は判定で岩か壁に隔てられて
-- 除いた相手（記録に使う）、mitooshi は判定に渡した見通しの関数（隙の対象にも使う）、zoen は判定で合流する前の増援なので外した
-- 部隊（記録に使う。#113 の PM判断 2026-10-27 17:48）
local function kishu(
	entry: Entry,
	butai: Butai.Butai,
	result: Fukuhei.Kishu,
	jonins: { Fukuhei.Jonin },
	kotaiIds: { [string]: boolean },
	saegirare: { SaegirareJson }?,
	mitooshi: Fukuhei.Mitooshi?,
	zoen: { ZoenHazushiJson }?
)
	hidden[entry.butai] = nil
	ButaiService.reveal(entry.butai)
	removeBatsu(entry.butai, "Kishu")
	local target = result.target
	local aite = if target then ButaiService.get(target) else nil
	local aiteKosen = if target then ButaiService.aiteOf(target) else nil
	local kosen = false
	if target then
		ButaiService.lowerShiki(target, Config.Fukuhei.KishuShiki, "Kishu")
		kosen = ButaiService.startKosen(entry.butai, target)
		if kosen then
			kishuAiteOf[entry.butai] = target
		end
	end
	HikeiService.finishEffect(entry.effect, "Ended")
	local tanto = if entry.effect.gun == Fukuhei.PLAYER_GUN then joinKoryaku(butai) else nil
	-- きっかけの敵将（きっかけの上忍か、きっかけの部隊を率いる上忍。首領は除く）を追わせる。攻略の方針は追うのをやめてから
	local tsuigeki = Fukuhei.tsuigekiSakiOf(unitOf(butai), result, jonins)
	if tsuigeki then
		startTsuigeki(entry.butai, tsuigeki)
	end
	-- きっかけの敵将の本人（首領も含む）は、奇襲から攻撃せずに伏兵部隊から離れる向きへ後ずさる（#113 の PM判断 2026-10-24 本人プレイFB）。
	-- 部隊がきっかけなら、伏兵部隊から TsuigekiRadius 以内にいて、岩か壁に隔てられていない率いる上忍だけ（#113 の PM判断 2026-10-27・
	-- #114 の PM判断 2026-10-27 13:51 の2）
	local atozusari = Atozusari.taishoOf(unitOf(butai), result, jonins, nil, mitooshi)
	if atozusari then
		local honninIchi: Fukuhei.Point? = nil
		for _, jonin in jonins do
			if jonin.id == atozusari then
				honninIchi = jonin.position
				break
			end
		end
		JoninService.startAtozusari(atozusari, entry.butai, butai.position, honninIchi)
	end
	-- 記録の上忍か首領は、きっかけの本人か、相手の部隊を率いる上忍
	local joninId = result.jonin or (if aite then aite.jonin else nil)
	local honnin: Fukuhei.Jonin? = nil
	for _, jonin in jonins do
		if jonin.id == joninId then
			honnin = jonin
			break
		end
	end
	addKiroku({
		butai = entry.butai,
		gun = entry.effect.gun,
		byo = round(HikeiService.now() - entry.effect.startedAt),
		kikkake = result.kikkake,
		kyori = round(result.distance),
		aite = target,
		aiteKyori = if aite then round(Butai.distance(butai.position, aite.position)) else nil,
		jonin = joninId,
		honninKyori = if honnin then round(Butai.distance(butai.position, honnin.position)) else nil,
		kotai = if joninId then kotaiIds[joninId] == true else nil,
		honninSaegirare = if honnin
				and mitooshi
				and not mitooshi(butai.position.x, butai.position.z, honnin.position.x, honnin.position.z)
			then true
			else nil,
		kosen = kosen,
		aiteKosen = aiteKosen,
		hoshin = if tanto then "Koryaku" else nil,
		tanto = tanto,
		tsuigeki = tsuigeki,
		atozusari = atozusari,
		saegirare = saegirare,
		zoen = zoen,
	})
	kishuEvent:Fire(entry.effect.user, entry.effect.gun, entry.butai, target)
	-- 伏兵の実発火（奇襲した瞬間）。使用回数・兵・交戦には触れず、設置した本人へ知らせるだけ
	HikeiService.hakka(entry.effect, "Kishu")
end

-- 生きている出撃メンバーの位置
local function playerPositions(): { Fukuhei.Point }
	local result = {}
	for _, member in StageService.getMembers() do
		local character = member.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if humanoid and root and humanoid.Health > 0 then
			table.insert(result, { x = root.Position.X, z = root.Position.Z })
		end
	end
	return result
end

-- 発動者の足元 position に伏兵を置くときの、伏兵部隊を置く地点。道の障壁を置いている間は、部隊を作るとき（ButaiService.add）と
-- 同じく範囲の中へ寄せる（柵の上などに立って使っても、断るかの判定を部隊を置く地点で行う）
function FukuheiService.secchiIchiOf(position: Fukuhei.Point): Fukuhei.Point
	if MichiShohekiService.isActive() then
		local x, z = MichiShohekiService.clamp(position.x, position.z, 0)
		return { x = x, z = z }
	end
	return { x = position.x, z = position.z }
end

-- 軍 gun が発動者の足元 position に伏兵を置くときの、伏兵の設置の判定の入力（Fukuhei.secchiAiteOf。#113 の PM判断 2026-10-24 14:51）。
-- 地点は伏兵部隊を置く地点（secchiIchiOf）。部隊はデータの中心、下忍の個体は生きている体の位置（部隊に属さない窓口の敵も）、
-- 上忍と首領の本人は個体が出ていれば個体の位置、プレイヤーは生きている出撃メンバー。見通しは奇襲の判定と同じく軍 gun の
-- mitooshiOf（#114 の PM判断 2026-10-27 13:51 の2。設置地点から岩か壁に隔てられた相手を除く）
local function secchiInputOf(position: Fukuhei.Point, gun: Gun.Gun): Fukuhei.SecchiInput
	position = FukuheiService.secchiIchiOf(position)
	local opponent = Gun.opponentOf(gun)
	local units: { Fukuhei.Unit } = {}
	for _, butai in ButaiService.list() do
		table.insert(units, unitOf(butai))
	end
	local kotai: { Fukuhei.Kotai } = {}
	for _, target in EnemyService.getTargets(opponent) do
		table.insert(kotai, {
			gun = opponent,
			position = { x = target.position.X, z = target.position.Z },
			butai = EnemyService.butaiOf(target.ref),
		})
	end
	return {
		position = position,
		gun = gun,
		units = units,
		kotai = kotai,
		joninList = joninsOf({}),
		players = playerPositions(),
		mitooshi = mitooshiOf(gun),
	}
end

-- 軍 gun が発動者の足元 position に伏兵を置くときの、伏兵部隊を置く地点（secchiIchiOf）の SecchiKinshiRadius 以内にいて、その地点から
-- 見通せる相手の一覧（近い順。Fukuhei.secchiAiteOf。#113 の PM判断 2026-10-24 14:51・#114 の PM判断 2026-10-27 13:51 の2）
function FukuheiService.secchiAiteOf(position: Fukuhei.Point, gun: Gun.Gun): { Fukuhei.SecchiAite }
	return Fukuhei.secchiAiteOf(secchiInputOf(position, gun))
end

-- 軍 gun が地点 position に伏兵を置けないときの、一番近い相手。置けるなら nil（発動の activate と、敵軍の秘計の判断
-- HikeiHandanService が同じ判定で使う）
function FukuheiService.secchiFukaOf(position: Fukuhei.Point, gun: Gun.Gun): Fukuhei.SecchiAite?
	return FukuheiService.secchiAiteOf(position, gun)[1]
end

-- 伏兵部隊 butaiId が奇襲の戦いの間か（#181 の PM判断 2026-10-24 09:52 の見直し条件の共用枠。GeninKotaiService.setKishuProvider）。
-- きっかけの敵将を追っている間か、奇襲で交戦を始めた相手の部隊とまだ交戦している間
function FukuheiService.kishuChuOf(butaiId: string): boolean
	if tsuigekiOf[butaiId] then
		return true
	end
	local aite = kishuAiteOf[butaiId]
	return aite ~= nil and table.find(ButaiService.aiteListOf(butaiId), aite) ~= nil
end

-- 将を追う伏兵部隊を動かしてから、潜んでいる伏兵部隊ごとに、近づいた相手がいれば奇襲する
local function watch()
	if StageService.getPhase() ~= "Battle" then
		return
	end
	local now = HikeiService.now()
	local butaiIds: { string } = {}
	for butaiId in tsuigekiOf do
		table.insert(butaiIds, butaiId)
	end
	table.sort(butaiIds)
	for _, butaiId in butaiIds do
		local tsuigeki = tsuigekiOf[butaiId]
		if tsuigeki then
			stepTsuigeki(butaiId, tsuigeki, now)
		end
	end
	-- 奇襲で交戦を始めた相手との交戦が終わった（部隊が消えたか、相手が替わった）伏兵部隊は、奇襲の戦いの間から外す
	for butaiId, aite in table.clone(kishuAiteOf) do
		if not table.find(ButaiService.aiteListOf(butaiId), aite) then
			kishuAiteOf[butaiId] = nil
		end
	end
	if next(hidden) == nil then
		return
	end
	local units: { Fukuhei.Unit } = {}
	for _, butai in ButaiService.list() do
		table.insert(units, unitOf(butai))
	end
	local players = playerPositions()
	local kotaiIds: { [string]: boolean } = {}
	local jonins = joninsOf(kotaiIds)
	-- 岩と壁は間隔ごとに引き直す（岩が消えたら次の間隔で奇襲する）
	local mitooshiByGun: { [Gun.Gun]: Fukuhei.Mitooshi? } = {}
	for _, gun in Gun.list do
		mitooshiByGun[gun] = mitooshiOf(gun)
	end
	for id, entry in table.clone(hidden) do
		local butai = ButaiService.get(id)
		if not butai then
			-- 窓口などで外された
			hidden[id] = nil
			HikeiService.finishEffect(entry.effect, "Ended")
			continue
		end
		-- 窓口などで動かされたら、ミニマップの×も動かす（ふだん潜んでいる伏兵部隊は動かない）
		MinimapService.moveShikake(HIKEI_ID, id, butai.position.x, butai.position.z)
		-- 岩か道の障壁の壁に隔てられた相手は、きっかけにしない（#114 の PM判断 2026-10-27 11:46。両軍共通）。合流する前の増援の
		-- 部隊もきっかけにしない（#113 の PM判断 2026-10-27 17:48。両軍共通。増援しかいなければ潜み続ける）
		local mitooshi = mitooshiByGun[butai.gun]
		local unit = unitOf(butai)
		local result = Fukuhei.kishuOf(unit, units, players, nil, jonins, mitooshi)
		if result then
			local saegirare = saegirareJson(Fukuhei.saegirareOf(unit, units, players, nil, jonins, mitooshi))
			local zoen = zoenHazushiJson(Fukuhei.zoenHazushiOf(unit, units))
			kishu(entry, butai, result, jonins, kotaiIds, saegirare, mitooshi, zoen)
		end
	end
end

-- 潜んでいる伏兵部隊の ID（窓口で見る）
function FukuheiService.hiddenList(): { string }
	local ids = {}
	for id in hidden do
		table.insert(ids, id)
	end
	table.sort(ids)
	return ids
end

-- 潜んでいる伏兵部隊ごとの置いてからの秒と、一番近い相手の部隊の中心までの距離、味方軍の伏兵部隊なら一番近い倒れていない相手の
-- 上忍か首領の本人とその上忍の部隊の中心までの距離、敵軍の伏兵部隊なら一番近いプレイヤーまでの距離（窓口の DumpFukuhei。奇襲の内と
-- 外を確かめる）と、その相手が岩か道の障壁の壁に隔てられているか（saegirare）と、半径の中で隔てられて除いている相手の一覧
-- （#114 の PM判断 2026-10-27 11:46）と、半径の中で合流する前の増援なので外している部隊の一覧（zoen。#113 の PM判断 2026-10-27
-- 17:48。一番近い相手の部隊 butai には増援も入る）と、奇襲の記録
local function describe(): { [string]: any }
	local now = HikeiService.now()
	local kotaiIds: { [string]: boolean } = {}
	local jonins = joninsOf(kotaiIds)
	local butaiList = ButaiService.list()
	local units: { Fukuhei.Unit } = {}
	for _, butai in butaiList do
		table.insert(units, unitOf(butai))
	end
	local players = playerPositions()
	local senpuku = {}
	for _, id in FukuheiService.hiddenList() do
		local entry = hidden[id]
		local butai = ButaiService.get(id)
		if not butai then
			continue
		end
		local opponent = Gun.opponentOf(butai.gun)
		local mitooshi = mitooshiOf(butai.gun)
		-- 伏兵部隊から位置 position の相手が、岩か道の障壁の壁に隔てられているか（隔てられていれば true、見通せれば nil）
		local function saegirareAt(position: Fukuhei.Point): boolean?
			if mitooshi and not mitooshi(butai.position.x, butai.position.z, position.x, position.z) then
				return true
			end
			return nil
		end
		local nearButai: { [string]: any }? = nil
		local nearButaiKyori = math.huge
		for _, other in butaiList do
			if other.gun == opponent and other.heisu > 0 and not other.fukuhei then
				local gap = Butai.distance(butai.position, other.position)
				if gap < nearButaiKyori then
					nearButaiKyori = gap
					nearButai = { id = other.id, kyori = round(gap), saegirare = saegirareAt(other.position) }
				end
			end
		end
		local nearJonin: { [string]: any }? = nil
		local nearJoninKyori = math.huge
		if butai.gun == Fukuhei.PLAYER_GUN then
			for _, jonin in jonins do
				if jonin.gun == opponent and not jonin.defeated then
					local gap = Butai.distance(butai.position, jonin.position)
					if gap < nearJoninKyori then
						nearJoninKyori = gap
						local led = if jonin.butai then ButaiService.get(jonin.butai) else nil
						nearJonin = {
							id = jonin.id,
							honnin = round(gap),
							butaiKyori = if led then round(Butai.distance(butai.position, led.position)) else nil,
							kotai = kotaiIds[jonin.id] == true,
							saegirare = saegirareAt(jonin.position),
						}
					end
				end
			end
		end
		-- 敵軍の伏兵部隊は、一番近いプレイヤー（味方軍の伏兵部隊はプレイヤーで奇襲しない）
		local nearPlayer: { [string]: any }? = nil
		if opponent == Fukuhei.PLAYER_GUN then
			local nearPlayerKyori = math.huge
			for _, position in players do
				local gap = Butai.distance(butai.position, position)
				if gap < nearPlayerKyori then
					nearPlayerKyori = gap
					nearPlayer = { kyori = round(gap), saegirare = saegirareAt(position) }
				end
			end
		end
		table.insert(senpuku, {
			id = id,
			gun = butai.gun,
			heisu = butai.heisu,
			kyoten = butai.kyoten,
			position = { round(butai.position.x), round(butai.position.z) },
			-- 置いてからの秒（期限は無い。#113 の PM判断 2026-10-24。前は残りの秒 nokori）
			byo = round(now - entry.effect.startedAt),
			butai = nearButai,
			jonin = nearJonin,
			player = nearPlayer,
			-- 半径の中にいるが、岩か道の障壁の壁に隔てられて奇襲のきっかけから除いている相手（#114 の PM判断 2026-10-27 11:46）
			saegirare = saegirareJson(Fukuhei.saegirareOf(unitOf(butai), units, players, nil, jonins, mitooshi)),
			-- 半径の中に中心があるが、合流する前の増援の部隊なので奇襲のきっかけから外している部隊（#113 の PM判断 2026-10-27 17:48）
			zoen = zoenHazushiJson(Fukuhei.zoenHazushiOf(unitOf(butai), units)),
		})
	end
	-- 将を追っている伏兵部隊（#113 の PM判断 2026-10-24 00:40）。追い方 kind・攻める相手 aite・向かう位置 ikisaki・将の本人までの距離 kyori・
	-- 追った秒 byo・最後に接してからの秒 hanare・交戦の相手 kosen・将の部隊が岩か壁に隔てられて交戦を始めなかったか saegirare（#114 の
	-- PM判断 2026-10-27 13:51 の1）・最後の間隔にデータの上で攻めた将 kogeki（岩か壁に隔てられて削らなかったなら saegirare。#114 の
	-- PM判断 2026-10-27 15:48。加勢の押す力から除いた個体戦の担当の兵の数 kirikomi。#102）・伏兵部隊の下忍の個体の様子
	-- kotai（出ている数 de・追う将へ斬りかかっている数 seme とそのうち届く距離の数 todoku・ほかの将へ hoka・個体戦の相手を持つ数 kosen・
	-- この戦闘で個体戦の組を外して追う将へ回った数 kosenKara。#113 の PM判断 2026-10-24 朝）
	local tsuigekiList = {}
	local tsuigekiIds: { string } = {}
	for butaiId in tsuigekiOf do
		table.insert(tsuigekiIds, butaiId)
	end
	table.sort(tsuigekiIds)
	for _, butaiId in tsuigekiIds do
		local tsuigeki = tsuigekiOf[butaiId]
		local ikisaki = tsuigeki.ikisaki
		local kogeki = JoninService.tsuigekiKogekiOf(butaiId)
		local kotai = EnemyService.semeKazuOfButai(butaiId, tsuigeki.jonin)
		table.insert(tsuigekiList, {
			butai = butaiId,
			jonin = tsuigeki.jonin,
			kind = tsuigeki.kind,
			aite = tsuigeki.aite,
			ikisaki = if ikisaki then { round(ikisaki.x), round(ikisaki.z) } else nil,
			kyori = if tsuigeki.kyori then round(tsuigeki.kyori) else nil,
			byo = round(now - tsuigeki.kaishiAt),
			hanare = round(now - tsuigeki.sesshokuAt),
			kosen = ButaiService.aiteListOf(butaiId),
			saegirare = tsuigeki.saegirare,
			kogeki = if kogeki
				then {
					jonin = kogeki.jonin,
					kasei = kogeki.kasei,
					damage = if kogeki.damage then round(kogeki.damage) else nil,
					-- 交戦の距離の内なのに岩か道の障壁の壁に隔てられて攻めなかったなら、隔てたもの（Iwa・Kabe。#114 の PM判断
					-- 2026-10-27 15:48）
					saegirare = kogeki.saegirare,
					-- 加勢の押す力から除いた、伏兵部隊の兵のうち個体戦の担当の数（除いたときだけ。#102 の PM判断 2026-10-28 13:45）
					kirikomi = kogeki.kirikomi,
				}
				else nil,
			kotai = kotai,
		})
	end
	-- 奇襲した伏兵部隊の今の動き（戦場に残っているもの。追う間も攻略に戻った後も）。交戦の相手 kosen・向かう位置 mokutekichi と
	-- 拠点 mokutekiKyoten・理由 riyu（部隊の Attribute）・追っている将 tsuigeki・奇襲の戦いの間か kishuChu
	local butaiFolder = ReplicatedStorage:FindFirstChild(ButaiService.FOLDER)
	local ugoki = {}
	local seen: { [string]: boolean } = {}
	for _, kiroku in kirokuList do
		local butai = if seen[kiroku.butai] then nil else ButaiService.get(kiroku.butai)
		seen[kiroku.butai] = true
		if not butai then
			continue
		end
		local config = if butaiFolder then butaiFolder:FindFirstChild(butai.id) else nil
		local mokutekichi = butai.mokutekichi
		local tsuigeki = tsuigekiOf[butai.id]
		table.insert(ugoki, {
			id = butai.id,
			gun = butai.gun,
			heisu = butai.heisu,
			position = { round(butai.position.x), round(butai.position.z) },
			kosen = ButaiService.aiteListOf(butai.id),
			mokutekichi = if mokutekichi then { round(mokutekichi.x), round(mokutekichi.z) } else nil,
			mokutekiKyoten = butai.mokutekiKyoten,
			riyu = if config then config:GetAttribute("Riyu") else nil,
			tsuigeki = if tsuigeki then tsuigeki.jonin else nil,
			-- 奇襲の戦いの間か（下忍の個体の目標と出す順を先にし、味方軍の共用枠を使う。#181・#113）
			kishuChu = if FukuheiService.kishuChuOf(butai.id) then true else nil,
		})
	end
	return { senpuku = senpuku, kishu = kirokuList, tsuigeki = tsuigekiList, owari = owariList, butai = ugoki }
end

-- 窓口の DumpFukuheiSecchi に出す、近すぎる相手1つ（種類 kind・部隊か上忍と首領の ID id・距離 kyori）
local function secchiAiteJson(aite: Fukuhei.SecchiAite): { [string]: any }
	return { kind = aite.kind, id = aite.id, kyori = round(aite.distance) }
end

-- 窓口の DumpFukuheiSecchi に一覧で出す、近すぎる相手の数の上限（近い順）
local SECCHI_LIST_MAX = 12

-- 窓口の DumpFukuheiSecchi の中身。who（プレイヤー名かキャラクター ID）を渡せば、その人が今の位置で伏兵を置けるか
local function describeSecchi(who: unknown): { [string]: any } | string
	local now = HikeiService.now()
	local result: { [string]: any } = { kyori = Config.Fukuhei.SecchiKinshiRadius }
	if who ~= nil then
		local name = tostring(who)
		local gun: Gun.Gun = Fukuhei.PLAYER_GUN
		local position: Fukuhei.Point? = nil
		local player = if type(who) == "string" then game:GetService("Players"):FindFirstChild(who) else nil
		local jonin = if type(who) == "string" then JoninService.get(who) else nil
		if player and player:IsA("Player") then
			-- 発動の入口と同じく、キャラクターの位置
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if root and root:IsA("BasePart") then
				position = { x = root.Position.X, z = root.Position.Z }
			end
		elseif jonin then
			-- 発動の入口と同じく、データの位置
			name = jonin.displayName
			gun = jonin.gun
			position = { x = jonin.position.x, z = jonin.position.z }
		else
			return `{name} はプレイヤーにも出撃したステージの上忍と首領にもいない`
		end
		if not position then
			return `{name} のキャラクターがいない`
		end
		local input = secchiInputOf(position, gun)
		local list = Fukuhei.secchiAiteOf(input)
		local chikai = {}
		local kazu: { [string]: number } = {}
		for index, aite in list do
			kazu[aite.kind] = (kazu[aite.kind] or 0) + 1
			if index <= SECCHI_LIST_MAX then
				table.insert(chikai, secchiAiteJson(aite))
			end
		end
		-- 距離の内にいるが、設置地点から岩か道の障壁の壁に隔てられて数えない相手（#114 の PM判断 2026-10-27 13:51 の2）
		local saegirare = {}
		for index, aite in Fukuhei.secchiSaegirareOf(input) do
			if index <= SECCHI_LIST_MAX then
				table.insert(saegirare, secchiAiteJson(aite))
			end
		end
		result.dare = {
			name = name,
			gun = gun,
			position = { round(position.x), round(position.z) },
			-- 判定に使った設置地点（道の障壁の範囲の中へ寄せた後。#114 の PM判断 2026-10-27 13:51 の2「設置点への補正後の位置で判定」）
			secchiIchi = { round(input.position.x), round(input.position.z) },
			oku = #list == 0,
			aite = if list[1] then secchiAiteJson(list[1]) else nil,
			chikai = chikai,
			kazu = kazu,
			saegirare = saegirare,
		}
	end
	local kotowari = {}
	for _, item in kotowariList do
		local aite = secchiAiteJson(item.aite)
		aite.name = item.name
		aite.user = item.user
		aite.gun = item.gun
		aite.position = { round(item.position.x), round(item.position.z) }
		aite.ago = round(now - item.at)
		table.insert(kotowari, aite)
	end
	result.kotowari = kotowari
	return result
end

-- 伏兵の設置の判定の窓口と、断った記録の片付け（#113 の PM判断 2026-10-24 14:51）
local function startSecchi()
	StageService.started:Connect(function()
		table.clear(kotowariList)
	end)
	StageService.phaseChanged:Connect(function(nextPhase: StagePhase.Phase)
		if nextPhase == "Lobby" then
			table.clear(kotowariList)
		end
	end)
	DebugCommand.register(
		"DumpFukuheiSecchi",
		"[プレイヤー名かキャラクター ID]",
		"伏兵の設置の判定（#113 の PM判断 2026-10-24 14:51「敵の目の前では伏兵を設置できない」）を JSON で返す。kyori は断る距離"
			.. "（Fukuhei 節の SecchiKinshiRadius）。名前を渡すと dare に、その人が今の位置（プレイヤーはキャラクター、上忍と首領は"
			.. "データの位置。発動の入口と同じ）で伏兵を置けるか oku と、置けなければ一番近い相手 aite（種類 kind は Butai 部隊の中心・"
			.. "Kotai 下忍の個体・Jonin 上忍か首領の本人・Player プレイヤー、id は部隊か上忍と首領の ID、距離 kyori）、"
			.. `距離の内の相手を近い順に {SECCHI_LIST_MAX} まで chikai と種類ごとの数 kazu、距離の内にいるが設置地点から岩か道の障壁の`
			.. `壁に隔てられて数えない相手を近い順に {SECCHI_LIST_MAX} まで saegirare（#114 の PM判断 2026-10-27 13:51 の2）を出す。`
			.. "判定の地点は伏兵部隊を置く地点（道の障壁の範囲の中へ寄せた後）で、dare.secchiIchi に出す。kotowari はこの出撃で断った記録"
			.. "（使った人 name・user・軍 gun・設置地点 position・一番近い相手 kind・id・kyori・何秒前か ago。新しい 20 件）",
		function(who)
			local result = describeSecchi(who)
			return if type(result) == "string" then result else HttpService:JSONEncode(result)
		end
	)
end

function FukuheiService.start()
	HikeiService.register(HIKEI_ID, { activate = activate, finish = finish })
	-- 将を追う伏兵部隊の個体は、追う将の斬りかかる枠へほかの部隊の個体より先に入る（#113 の PM判断 2026-10-24 朝）
	EnemyService.setTsuigekiProvider(function(butaiId: string): string?
		local tsuigeki = tsuigekiOf[butaiId]
		return if tsuigeki then tsuigeki.jonin else nil
	end)
	-- 奇襲の戦いの間の伏兵部隊は、下忍の個体の目標と出す順を先にし、味方軍なら共用枠を使う（#181 の PM判断 2026-10-24 09:52 の見直し条件）
	GeninKotaiService.setKishuProvider(FukuheiService.kishuChuOf)
	-- 伏兵部隊が追う将のミニマップの行き先の名前（「迎撃 → 上忍1」）
	ButaiService.setAiteNameProvider(function(id: string): string?
		local jonin = JoninService.get(id)
		return if jonin then jonin.displayName else nil
	end)
	StageService.started:Connect(function()
		table.clear(kirokuList)
		table.clear(tsuigekiOf)
		table.clear(owariList)
		table.clear(kishuAiteOf)
	end)
	StageService.phaseChanged:Connect(function(nextPhase: StagePhase.Phase)
		-- 次の出撃の伏兵部隊は 1 から数え直す（部隊は ButaiService が片付ける）
		if nextPhase == "Lobby" then
			table.clear(hidden)
			table.clear(kirokuList)
			table.clear(tsuigekiOf)
			table.clear(owariList)
			table.clear(kishuAiteOf)
			nextNumber = 1
		end
	end)
	DebugCommand.register(
		"DumpFukuhei",
		"",
		"潜んでいる伏兵部隊（senpuku。置いてからの秒 byo（期限は無い）と、一番近い相手の部隊の中心までの距離 butai、味方軍なら"
			.. "一番近い敵軍の上忍か"
			.. "首領の本人までの距離 jonin.honnin とその上忍の部隊の中心までの距離 jonin.butaiKyori、本人の位置を個体から読んだか jonin.kotai、"
			.. "敵軍なら一番近いプレイヤーまでの距離 player.kyori。butai・jonin・player の saegirare は、その相手との間を岩か道の障壁の壁が"
			.. "隔てるか。saegirare は奇襲の半径の中にいるが隔てられてきっかけから除いている相手（きっかけの種類 kikkake・id・距離 kyori、"
			.. "本人は見通せるが率いる部隊が隔てられて除いた上忍ならその部隊 butai。#114 の PM判断 2026-10-27 11:46・13:51）。"
			.. "zoen は奇襲の半径の中に中心があるが、合流する前の増援の部隊なのできっかけから外している部隊（部隊 id・距離 kyori・"
			.. "合流する上忍 jonin。岩や壁の隔ては問わず、saegirare には出さない。一番近い相手の部隊 butai には増援も入る。#113 の "
			.. "PM判断 2026-10-27 17:48））"
			.. "と、この出撃の奇襲の記録（kishu。きっかけ kikkake・その距離 kyori・交戦の相手 aite と中心までの距離 aiteKyori・"
			.. "上忍か首領 jonin と本人までの距離 honninKyori と本人が岩か道の障壁の壁に隔てられていたか honninSaegirare・"
			.. "交戦を始めたか kosen・相手が交戦していた部隊 aiteKosen・"
			.. "入れた方針 hoshin と担当の拠点 tanto・追い始めた将 tsuigeki・隙を始めた将 atozusari・奇襲したときに隔てられて除いた相手 "
			.. "saegirare・奇襲したときに増援なので外した部隊 zoen。新しい 20 件）、"
			.. "きっかけの敵将を追っている伏兵部隊"
			.. "（tsuigeki。追う将 jonin・追い方 kind（Butai 将の部隊と交戦／Honnin 本人へ向かう）・攻める相手 aite・向かう位置 ikisaki・"
			.. "将の本人までの距離 kyori・追った秒 byo・最後に接してからの秒 hanare・交戦の相手 kosen・将の部隊が岩か道の障壁の壁に"
			.. "隔てられて交戦を始めなかったか saegirare・最後の間隔にデータの上で攻めた将 "
			.. "kogeki（将が選んだ相手でない加勢か kasei と、加勢で削った体力 damage。将が選んだ相手なら互いに戦う単騎の戦いの中で、"
			.. "damage は無い。交戦の距離の内なのに将の本人との間を落石の岩か道の障壁の壁が隔てて削らなかったなら、隔てたもの "
			.. "saegirare（Iwa・Kabe。#114 の PM判断 2026-10-27 15:48）。加勢の押す力から伏兵部隊の個体戦の担当の兵を除いたなら、"
			.. "その数 kirikomi（#102 の PM判断 2026-10-28 13:45））・伏兵部隊の下忍の個体 kotai（出ている数 de・"
			.. "追う将の個体へ斬りかかっている数 seme とそのうち攻撃が届く"
			.. "距離の数 todoku・ほかの単騎の将へ斬りかかっている数 hoka・個体戦の相手を持つ数 kosen・この戦闘で個体戦の組を外して"
			.. "追う将へ回った数 kosenKara））、追うのをやめた記録（owari。"
			.. "理由 riyu は Gekiha 将が倒れた・"
			.. "Hanare 離れた・Iwa 岩の手前で止められた・Jikan 接しない間が続いた・Zenmetsu 伏兵部隊が消えた、追った秒 byo・最後の距離 kyori。"
			.. "新しい 20 件）と、奇襲した伏兵部隊の今の動き（butai。交戦の相手 kosen・向かう位置 mokutekichi と拠点 mokutekiKyoten・"
			.. "理由 riyu・追っている将 tsuigeki・奇襲の戦いの間で下忍の個体を先に出し味方軍の共用枠を使うか kishuChu。#181 の PM判断 "
			.. "2026-10-24 09:52 の見直し条件）を JSON で返す（#113 の確認用）",
		function()
			return HttpService:JSONEncode(describe())
		end
	)
	startSecchi()

	task.spawn(function()
		while true do
			task.wait(Config.Butai.MoveInterval)
			-- 1回の失敗で奇襲の確かめが止まらないよう、失敗は警告にして次の間隔で続ける
			local ok, err = pcall(watch)
			if not ok then
				warn(`FukuheiService: 伏兵部隊の奇襲を確かめられなかった: {err}`)
			end
		end
	end)
end

return FukuheiService
