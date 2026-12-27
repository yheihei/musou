--!strict
-- プレイヤーの攻撃の中身。通常攻撃・チャージ攻撃・奥義のタイムラインと判定を ActionService に登録する。
-- 入力の受け取りと行動の状態遷移は ActionService が持ち、コンボの段数と当たり判定はここで決める。
--
-- - 通常攻撃の段とチャージ攻撃 C1〜C6 は武器種ごとに Config.luau の Bukishu 節にあり、キャラクターの武器種から引く
-- - Attribute の ActionStep には、通常攻撃は段、チャージ攻撃は C の番号を書く
-- - 時間はキャラクターの攻撃の速さで伸び縮みさせる（ActionState.scale）
-- - 判定はタイムラインの Hits の時刻に出し、それまでに行動が変わっていたら出さない
-- - 前進量は、発生から持続の終わりまでにサーバーの拘束で前へ動かす
-- - 地上の攻撃（通常攻撃の段とチャージ攻撃）は、前進の拘束に向きの補正と横の調整の値を添えて置く（Push.steer。#99 の
--   PM判断 2026-10-23）。その間はクライアントが入力の方向へ小さく向きを補正し、前進をその向きへ進め、横に少し動かす。
--   値は武器種の Steer（段の Steer があればそれ）で、その場で止まる段（InPlace）は横に動かさない（KogekiHosei.steerOf）。
--   最中は歩きと向きの変更を止めるので（ActionService）、前進と補正のほかでは動かない
-- - 段の始めの向きは、攻撃の入力に添えた方向（ActionService.kogekiDirectionOf）からサーバーが決め、前進の拘束の向きと
--   Attribute の Base に書く（クライアントはその向きへ向き直る）。方向を入れずに出した段は今の向きのまま。
--   クライアントの補正は遅れて届くので、地上の攻撃の段の当たりの向きは、届いた向きが段の始めの向きから
--   TurnBefore + TurnAfter 度の中ならそれを、外なら段の始めの向きを使う（KogekiHosei.hitYaw。開発の判断 2026-10-23）
-- - 攻撃を当てる相手は、敵軍の下忍の個体と窓口で出した敵（EnemyService）と、敵軍の上忍・首領の個体（JoninKotaiService）。
--   味方軍の下忍・上忍・首領の個体とほかのプレイヤーには当てない（どちらも getTargets に敵軍を渡して引く）
-- - 与ダメージは Stats.damage（技の倍率 × 攻撃）。下忍の個体はまだ防御を持たない。
--   上忍と首領は被ダメージの受け口（JoninService.damage）が防御で軽減し、倒したら撃破数に数える。敵軍の個体が構えの正面で防いだら
--   （#108 の PM判断 2026-11-04 20:48）0 が返るので、当たらなかったものとして扱う（奥義ゲージ・当たりの音・火花・カメラの揺れ・毒を出さない）。
--   防げるかは当たりの種類（Style の kogeki。Config.luau の TekiGuard 節の Fusegu）で決まる
-- - 奥義はキャラクター定義の ougi から、registerOugi で登録した中身と Config.luau の Ougi 節の技を引く。
--   ストックを1本使い、発動中は無敵（Damage.luau が行動から判定する）。奥義の命中では奥義ゲージは溜まらない
-- - 奥義は、地上ののけぞりとガードで受けた硬直の最中にも割り込んで出せる。ダウンと起き上がりの最中と、倒れた体
--   （奥義の最中に先行入力した次の奥義を含む）では出さない
--   （判定は ReplicatedStorage.Shared.OugiHatsudo。#117 の仮採用）。奥義の入力の結果（出したか、出せなかった理由と
--   そのときの行動・本数）はプレイヤーごとに OUGI_LOG_MAX 件まで覚え、窓口の DumpOugi で返す
-- - 奥義は刃の火遁、酉花の毒手裏剣、石舟斎の大典太乱舞（識別子は MutoDori）、金鬼の金遁。毒手裏剣は、当てた敵を毒にする
--   （下忍の個体は EnemyService.poison、上忍と首領は JoninService.poison）
-- - 大典太乱舞の判定は足もとの半球で、原点は判定を出すたびに体の足もとへ下げる（Hitbox.originFor）。判定の見た目 Hankyu は
--   クライアントの MutoDoriController が描くので、ここは連斬の振りの音だけを鳴らす（#141 #106 の PM判断 2026-11-02 17:53）
-- - 金遁の見た目（包丁と大きな牛刀）はクライアントの KintonController が描くので、ここは描かず、金属の音だけ鳴らす（#107 #141）
-- - 判定の見た目は技の仮エフェクト（Vfx.shape など）で描く。判定に見た目（Config.luau の判定の Mitame）があれば、代わりに
--   Vfx.mitame で出す（#49 の PM判断 2026-10-30。今は手裏剣セットの手裏剣を投げる直線（3段目・5段目・C5・C6）で、判定1つにつき
--   武器の手裏剣のモデルが1枚、判定の直線に沿って飛ぶ）。見た目だけで、判定の時刻・形・速さ・ダメージ・反応は変えない。
--   手裏剣はサーバーでは描かず（Vfx.mitame は仮エフェクトだけを止める）、クライアントの NageShurikenController が、行動の
--   Attribute とサーバーの時間軸（ActionStartedAt + 判定の時刻）から描く（PM判断 2026-10-30 15:45 の3）。判定と命中はここだけが決める
-- - 斬る・蹴る判定（見た目 Kiseki）は、クライアントの KisekiController が技の手足に軌跡を引くので仮エフェクトを出さない。ただし
--   プレイヤーの体がその技で手足を動かすモーションを流さないとき（Kiseki.ugokuOf。今は R15 の体の手裏剣セットで、酉花など）は、
--   クライアントも軌跡を引かないので、今までどおり技の仮エフェクト（仮の板）を出す（#49 の PM判断 2026-10-30 17:45 の1）。
--   決めるのは行動の始め（perform）で、窓口の SetMotion の差し替えも含める
-- - 効果音は、技を出したときに技の音（通常攻撃は Swing、チャージ攻撃は ChargeKogeki、
--   奥義は Ougi）を鳴らす。Swing・ChargeKogeki は、キャラクターの武器種の音に読み替える（Sounds.bukishuOtoOf。#138。
--   ガードカウンターの Swing も。刃の手裏剣は読み替えず今までの音のまま）
--   当てたときの音（通常は軽く、締めは重く）は、判定ごとに当てた人の Attribute で知らせ、クライアントの MeichuOtoController が
--   鳴らす（決め方は MeichuOto.luau）
--   振りかぶりの長い武器種（Config の Sound 節の FuriMae にある武器種）の Swing・ChargeKogeki は、最初の判定の手前まで待って鳴らし、
--   それまでに別の行動へ移ったら鳴らさない（#141。Sounds.furiOtoMachiOf）
-- - 当てたと決まった体には、白い光（Vfx.hit）に重ねて、攻撃元の側に短い火花（Vfx.hibana）を出す（#49 の PM判断 2026-10-30
--   15:45 の4。空振りには出さない）。火花は1人の攻撃につき Config.Hibana.Interval 秒の中で Max 回まで（Hibana.luau）。
--   火花の派手な版（#49 の PM判断 2026-10-30 23:32。Config.HibanaHade）では、締めの判定（6段目と C1〜C6 の一番遅い判定。
--   HibanaHade.shimeOf。行動の始めに、伸び縮みさせたタイムラインから決める）の当たりの火花を、通常の段より強く出す。
--   火花に判定の形と原点と技と武器種を渡し（Vfx.Hantei）、締めは同じ技の1回の締めで最初の1体だけ強く見せる（kumi。#49 の
--   PM判断 2026-11-01 09:40）。絵は筆の飛沫と筆の輪で、クライアントの HibanaController が描く（#632）
-- - 負荷の記録の間だけ（#76。KotaiFukaService が setHanteiListener で登録する）、判定1つごとに、技・行動を始めた時刻・
--   当てた数・倒した下忍の数を知らせる（遅れて届く当たりは、届き終えてから知らせる。当たり方は変えない）
-- - ガードカウンター（#56 の PM判断 2026-10-24 13:34）は、ガードを押している間のチャージ攻撃がガードの成功の受付の窓に
--   入ったら ActionService が始める。手裏剣・刀で共通の技（Config.luau の GuardCounter 節の Timeline。前方の扇を通常攻撃1発の
--   倍率で吹き飛ばす）を、攻撃の速さで伸び縮みさせずにその場で出し、出した後はコンボが途切れる。当て方・ダメージ・撃破の帰属・
--   反応（Combat/Hanno。壁と落石の岩を抜けない）は通常の攻撃と同じ。下忍ははっきり吹き飛び、上忍と首領は反応を弱める倍率の
--   まま短く飛ぶ。上忍と首領を反撃で吹き飛ばしてから JoninKankaku 秒の中と、飛んでいる・倒れている・起き上がる間の反撃は、
--   ダメージだけを通して反応を延ばさない（プレイヤーを問わず上忍ごとに数える。GuardCounter.joninHanno）。
--   判定の見た目は斬る技と同じ Kiseki で、手足を動かすモーションを流す体（骨の体）にはクライアントの KisekiController が受けの
--   集中光・返しの弧・手足の軌跡を出し、ここは仮エフェクトを出さない（#56 の PM判断 2026-10-31 09:24。二重に出さない）。
--   当たりの火花は締めの火花（HibanaHade の ShimeWaza）。流さない体（R15 の体）は今までどおり
--   扇の仮エフェクトと短い斬撃（Vfx.slash）を出す（kisekiKariOf）。音は技の Swing（ガードで受けた音は DamageService が鳴らす）。
--   最後の1回の結果は窓口の DumpGuardCounter で、受付の状態と一緒に返す。
--   演出の案（GuardCounterEnshutsu。窓口の SetGuardCounterEnshutsu）が閃きの案（既定。#56 の PM判断 2026-11-10 の作り直し）なら、
--   成功音（本人が選んだ音を登録するまでは登録済みの音）→ 振りの音 → 当てたときだけ命中の音と、当てた体を武器種の色で光らせる
--   命中の光（芯・暈・波紋の丸い光は出さない）、判定の時刻に刃の正面の爪痕（#428。空振りでも出す）と金鬼の地面の短い破片を出す

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ActionState = require(ReplicatedStorage.Shared.ActionState)
local Actions = require(ReplicatedStorage.Shared.Actions)
local Appearance = require(ReplicatedStorage.Shared.Appearance)
local Characters = require(ReplicatedStorage.Shared.Characters)
local Combo = require(ReplicatedStorage.Shared.Combo)
local Config = require(ReplicatedStorage.Shared.Config)
local GuardCounter = require(ReplicatedStorage.Shared.GuardCounter)
local GuardCounterEnshutsu = require(ReplicatedStorage.Shared.GuardCounterEnshutsu)
local GuardCounterJikan = require(ReplicatedStorage.Shared.GuardCounterJikan)
local Gun = require(ReplicatedStorage.Shared.Gun)
local Hibana = require(ReplicatedStorage.Shared.Hibana)
local HibanaHade = require(ReplicatedStorage.Shared.HibanaHade)
local HitShape = require(ReplicatedStorage.Shared.HitShape)
local Kanki = require(ReplicatedStorage.Shared.Kanki)
local MusouOto = require(ReplicatedStorage.Shared.MusouOto)
local Kiseki = require(ReplicatedStorage.Shared.Kiseki)
local KintonMitame = require(ReplicatedStorage.Shared.KintonMitame)
local MeichuOto = require(ReplicatedStorage.Shared.MeichuOto)
local KogekiHosei = require(ReplicatedStorage.Shared.KogekiHosei)
local MotionPlayer = require(ReplicatedStorage.Shared.MotionPlayer)
local MutoDoriMitame = require(ReplicatedStorage.Shared.MutoDoriMitame)
local OugiHatsudo = require(ReplicatedStorage.Shared.OugiHatsudo)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local Sounds = require(ReplicatedStorage.Shared.Sounds)
local Stats = require(ReplicatedStorage.Shared.Stats)
local Tegotae = require(ReplicatedStorage.Shared.Tegotae)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local ActionService = require(script.Parent.ActionService)
local EnemyService = require(script.Parent.EnemyService)
local JoninKotaiService = require(script.Parent.JoninKotaiService)
local JoninService = require(script.Parent.JoninService)
local PlayerService = require(script.Parent.PlayerService)
local Hitbox = require(script.Parent.Parent.Combat.Hitbox)
local Push = require(script.Parent.Parent.Combat.Push)
local Vfx = require(script.Parent.Parent.Combat.Vfx)

-- 判定の形の仮エフェクトの描き方
export type Draw = (shape: HitShape.Shape, origin: HitShape.Origin) -> ()

-- 当てた敵に付ける追加の中身（毒など）
export type OnHit = (player: Player, model: Model) -> ()

-- 奥義の中身。仮エフェクトの描き方と、判定のほかに出す中身（追撃など）と、当てた敵に付ける中身（毒など）。
-- saigoShime なら一番遅い判定を締めにする（命中の光を強くする。カメラの揺れと画角は、どの奥義も最後の一段で強くする。Tegotae）
export type OugiEntry = {
	draw: Draw,
	perform: ((player: Player, t: number, timeline: ActionState.Timeline) -> ())?,
	onHit: OnHit?,
	saigoShime: boolean?,
}

-- 技の見せ方。仮エフェクトの描き方、当てたときに奥義ゲージを溜めるか、出したときに鳴らす効果音、当てた敵に付ける中身。
-- joninHanno を渡すと、上忍と首領に当てるときの反応をそれで決め直す（ガードカウンターで反応を延ばさない。#56）。
-- saigoShime なら、武器種の締めの技の表（HibanaHade.shimeOf）によらず一番遅い判定を締めにする（奥義の OugiEntry）
type Style = {
	draw: Draw,
	gauge: boolean,
	sound: string?,
	-- 判定を出すときに呼ぶ（t は行動を始めた時刻、root は判定を出す体）
	onHantei: ((player: Player, t: number, root: BasePart) -> ())?,
	onHit: OnHit?,
	saigoShime: boolean?,
	-- 当てた体を光らせる色と秒の差し替え（hajime は行動を始めた時刻。あれば命中の芯・暈・波紋を出さない。#56）
	meichuHikari: ((player: Player, hajime: number) -> Config.GuardCounterMeichuDef?)?,
	joninHanno: ((player: Player, id: string, reaction: Config.Reaction) -> Config.Reaction)?,
	-- 当たりの種類（敵のガードで防げるかを決める。#108）
	kogeki: string,
}

-- 判定1つの結果を知らせる関数（負荷の記録の間だけ KotaiFukaService が登録する。#76）。waza は技（Attack・ChargeKogeki・
-- Ougi）、hajime は行動を始めた時刻（同じ行動の判定を1回の技にまとめる）、ateta は当てた数（下忍・上忍・首領）、
-- taoshita はその判定で倒した下忍の数
export type HanteiListener = (player: Player, waza: string, hajime: number, ateta: number, taoshita: number) -> ()

local CombatService = {}

-- 判定1つの結果を知らせる関数（負荷の記録の間だけ登録される）
local hanteiListener: HanteiListener? = nil
-- 武器種に Fumikomi がある段の前進に掛ける倍率（窓口の SetFumikomiBai）と、技ごとの押し戻しの倍率（HitDef の Oshi）を使うか
-- （窓口の SetOshi）。#141 の試しを遊んで比べる用
local fumikomiBai = 1
local oshiYuko = true

-- プレイヤー（味方軍）の攻撃を当てる体の軍（下忍の個体と窓口で出した敵、上忍と首領の個体）
local AITE_GUN: Gun.Gun = "Tekigun"

local combos: { [Player]: Combo.State } = {}
-- 当たりの音の覚え（MeichuOto.luau）と、Attribute に書いた番号。1人ごと
local meichuOtoJotai: { [Player]: { oto: MeichuOto.State, bango: number } } = {}
-- 命中の火花を出した数（Hibana.luau。1人の攻撃ごと）
local hibanaJotai: { [Player]: Hibana.State } = {}
-- 当たりの手応えの合図（Tegotae.luau）に書いた番号。1人ごと
local tegotaeBango: { [Player]: number } = {}
-- 奥義の ID（キャラクター定義の ougi）から引く中身
local ougiEntries: { [string]: OugiEntry } = {}

-- 奥義の入力の結果を覚えておく件数（プレイヤーごと）
local OUGI_LOG_MAX = 20

-- 奥義の入力の結果1件。Started は出した、Rejected は出せなかった（reason が理由）。
-- from はそのときの行動（待機は Idle）、stock は出す前の本数、after は出した後の本数
type OugiLog = {
	at: number,
	result: "Started" | "Rejected",
	reason: OugiHatsudo.Reason?,
	from: string,
	stock: number,
	after: number?,
	airborne: boolean,
}

-- 奥義の入力の結果（古い順）
local ougiLogs: { [Player]: { OugiLog } } = {}
-- 奥義を受け付けたときの行動。始めたときの記録（begin）で、割り込んだ行動として書く
local ougiFrom: { [Player]: string } = {}

local function colored(color: Color3): Draw
	return function(shape, origin)
		Vfx.shape(shape, origin, color)
	end
end

-- 毒手裏剣と無刀取りの仮エフェクトの色（無刀取りの仮エフェクトは、判定の見た目 Hankyu を出せない形のときだけ）
local POISON_COLOR = Color3.fromRGB(150, 230, 90)
local MUTODORI_COLOR = Color3.fromRGB(220, 235, 255)

local SLASH: Style =
	{ draw = colored(Color3.fromRGB(255, 230, 150)), gauge = true, sound = "Swing", kogeki = Actions.Attack }
local CHARGE_KOGEKI: Style = {
	draw = colored(Color3.fromRGB(120, 200, 255)),
	gauge = true,
	sound = "ChargeKogeki",
	kogeki = Actions.ChargeKogeki,
}

-- ガードカウンター（#56）の仮エフェクトの色
local GUARD_COUNTER_COLOR = Color3.fromRGB(255, 250, 225)

-- 上忍と首領を最後にガードカウンターで吹き飛ばした時刻（os.clock。キャラクター ID ごとで、プレイヤーを問わない）
local counterFukitobashi: { [string]: number } = {}

-- ガードカウンターの最後の1回の結果（窓口の DumpGuardCounter）。at は始めた時刻（os.clock）、hajime は行動を始めた時刻
-- （ActionService.now）、an は案、ateta は当てた数、hantei は判定を出した時刻の行動の開始からの秒（出していなければ nil）、
-- oto は成功の音を鳴らした回数、jonin は当てた上忍と首領ごとの反応（Knockback か、反応を延ばさずダメージだけにした None）。
-- enshutsu は演出の案（#56 の PM判断 2026-11-10。GuardCounterEnshutsu）で、furiOto は返しの音、meichuOto は命中の締めの音を
-- 鳴らした回数、koka は判定の時刻に前へ出した効果（出していなければ nil）。seikoOto は鳴らした成功音（登録表の名前か、
-- 本人が選んだ音の「id:アセット ID」）、meichuHikari は当てた体を武器種の色で光らせた回数（閃きの案）、kiroku は出した効果と音の
-- 種類と時刻（行動の開始からの秒。出した順）
type CounterKekka = {
	at: number,
	hajime: number,
	an: string,
	enshutsu: GuardCounterEnshutsu.Enshutsu,
	ateta: number,
	hantei: number?,
	oto: number,
	furiOto: number,
	meichuOto: number,
	koka: string?,
	seikoOto: string?,
	meichuHikari: number,
	kiroku: { { shurui: string, at: number } },
	jonin: { [string]: Config.Reaction },
}
local counterKekka: { [Player]: CounterKekka } = {}

-- 反撃の結果 kekka に、出した効果か音の種類 shurui と時刻（行動の開始からの秒）を書き足す
local function counterKiroku(kekka: CounterKekka, shurui: string)
	table.insert(kekka.kiroku, { shurui = shurui, at = math.round((ActionService.now() - kekka.hajime) * 1000) / 1000 })
end

-- 使うキャラクターの武器種の名前（下の bukishuNameOf と同じ。ガードカウンターの見せ方が先に使う）
local function counterBukishuOf(player: Player): string
	local character = Characters.get(PlayerService.getCharacterId(player))
	return character and character.bukishu or "Shuriken"
end

-- C4 参考案の効果（#56 の PM判断 2026-11-10）を、判定を出す体 root の前に出す。武器種ごとの煙玉の炸裂か地面の衝撃の輪を、判定の扇に
-- 内接する円の中に出し（GuardCounterEnshutsu.kokaEnOf）、後ろと横へ広げない（周り一周の判定は体を中心に判定の半径）。現行の案と、効果の無い武器種は何も出さない。
-- 閃きの案は、丸い効果の代わりに、刃の正面の爪痕（Vfx.tsumeato。#428）か前への鋭い炸裂（Vfx.sakuretsu）か金鬼の地面の短い破片
-- （Vfx.hahen）を判定の扇の中に出す。判定を出す時に呼ぶので、空振りでも出る
local function counterKoka(player: Player, root: BasePart, kekka: CounterKekka)
	local bukishu = counterBukishuOf(player)
	local koka = GuardCounterEnshutsu.kokaOf(bukishu, kekka.enshutsu)
	-- 判定と同じ口から、その武器種の扇を引く（#428。扇を変えたら効果の大きさも付いてくる）
	local def = GuardCounterJikan.hanteiOf(bukishu)
	if not koka or def.Kind ~= "Sector" then
		return
	end
	local look = root.CFrame.LookVector
	local mae = Vector3.new(look.X, 0, look.Z)
	if mae.Magnitude < 1e-3 then
		return
	end
	mae = mae.Unit
	local dashita = false
	if
		koka == GuardCounterEnshutsu.TSUMEATO
		or koka == GuardCounterEnshutsu.SAKURETSU
		or koka == GuardCounterEnshutsu.HAHEN
	then
		local moto: HitShape.Origin = { position = root.Position, look = mae }
		if koka == GuardCounterEnshutsu.TSUMEATO then
			dashita = Vfx.tsumeato(moto, GuardCounterEnshutsu.tsumeatoOf(def.Radius or 0, def.Angle or 0))
		elseif koka == GuardCounterEnshutsu.SAKURETSU then
			dashita = Vfx.sakuretsu(moto, GuardCounterEnshutsu.sakuretsuOf(def.Radius or 0, def.Angle or 0))
		else
			dashita = Vfx.hahen(moto, GuardCounterEnshutsu.hahenOf(def.Radius or 0, def.Angle or 0))
		end
	else
		local oku, hankei = GuardCounterEnshutsu.kokaEnOf(def.Radius or 0, def.Angle or 0)
		if hankei <= 0 then
			return
		end
		local shape = HitShape.fromDef({ Kind = "Sphere", Radius = hankei }, Config.Hitbox.Height)
		local origin: HitShape.Origin = { position = root.Position + mae * oku, look = mae }
		dashita = Vfx.mitame(koka :: Config.Mitame, shape, origin, bukishu == "Doku")
	end
	if dashita then
		kekka.koka = koka
		counterKiroku(kekka, `Koka:{koka}`)
	end
end

-- ガードカウンターの技の見せ方。手足を動かすモーションの無い体には扇の仮エフェクトに短い斬撃を重ね（ある体は判定の見た目
-- Kiseki でクライアントが描く）、上忍と首領には反応を延ばさない決まりを当てる
local GUARD_COUNTER: Style = {
	draw = function(shape: HitShape.Shape, origin: HitShape.Origin)
		Vfx.shape(shape, origin, GUARD_COUNTER_COLOR)
		Vfx.slash(origin.position, origin.look)
	end,
	gauge = true,
	kogeki = GuardCounter.ACTION,
	onHantei = function(player: Player, t: number, root: BasePart)
		local kekka = counterKekka[player]
		if kekka and kekka.hajime == t then
			kekka.hantei = ActionService.now() - t
			counterKiroku(kekka, "Hantei")
			counterKoka(player, root, kekka)
		end
	end,
	onHit = function(player: Player, model: Model)
		local kekka = counterKekka[player]
		if kekka then
			kekka.ateta += 1
			local bukishu = counterBukishuOf(player)
			-- 命中の光（閃きの案。当てた体を武器種の色で光らせる）は、実際に当てた体でだけ
			if GuardCounterEnshutsu.meichuOf(bukishu, kekka.enshutsu) then
				kekka.meichuHikari += 1
				if kekka.ateta == 1 then
					counterKiroku(kekka, "MeichuHikari")
				end
			end
			-- 命中の締めの音は、実際に当てた最初の1体でだけ鳴らす（空振りでは鳴らさない）
			local name = GuardCounterEnshutsu.meichuOtoOf(bukishu, kekka.enshutsu, kekka.ateta)
			if name then
				SoundPlayer.playAt(name, model:GetPivot().Position, GuardCounterEnshutsu.meichuOnryoOf(kekka.enshutsu))
				kekka.meichuOto += 1
				counterKiroku(kekka, `MeichuOto:{name}`)
			end
		end
	end,
	meichuHikari = function(player: Player, hajime: number): Config.GuardCounterMeichuDef?
		local kekka = counterKekka[player]
		if not kekka or kekka.hajime ~= hajime then
			return nil
		end
		return GuardCounterEnshutsu.meichuOf(counterBukishuOf(player), kekka.enshutsu)
	end,
	joninHanno = function(player: Player, id: string, reaction: Config.Reaction): Config.Reaction
		local now = os.clock()
		local okosu = GuardCounter.joninHanno(
			counterFukitobashi[id],
			now,
			Config.GuardCounter.JoninKankaku,
			JoninKotaiService.hannoOf(id)
		)
		if okosu then
			counterFukitobashi[id] = now
		end
		local chosen: Config.Reaction = if okosu then reaction else "None"
		local kekka = counterKekka[player]
		if kekka then
			kekka.jonin[id] = chosen
		end
		return chosen
	end,
}

local function getRoot(player: Player): BasePart?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return nil
	end
	return character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function comboOf(player: Player): Combo.State
	return combos[player] or Combo.new()
end

-- 使うキャラクターの武器種の名前
local function bukishuNameOf(player: Player): string
	local character = Characters.get(PlayerService.getCharacterId(player))
	return character and character.bukishu or "Shuriken"
end

-- 使うキャラクターの武器種の技
local function bukishuOf(player: Player): Config.BukishuDef
	return Config.Bukishu[bukishuNameOf(player)]
end

-- 攻撃の速さの倍率で伸び縮みさせたタイムライン
local function scaled(player: Player, timeline: ActionState.Timeline): ActionState.Timeline
	return ActionState.scale(timeline, PlayerService.getStats(player).AttackSpeed)
end

-- 判定 1 つで kazu 体に当てた音を、当てた人の Attribute で知らせる（鳴らすのはクライアントの MeichuOtoController）。waza は 1 回の技を
-- 見分ける文字列、shime は締めの当たりか
local function shiraseruMeichuOto(player: Player, waza: string, shime: boolean, ougi: boolean, kazu: number)
	local jotai = meichuOtoJotai[player]
	if not jotai then
		jotai = { oto = MeichuOto.new(), bango = 0 }
		meichuOtoJotai[player] = jotai
	end
	local omosa = MeichuOto.omosaOf(jotai.oto, os.clock(), shime, waza, ougi)
	if not omosa then
		return
	end
	jotai.bango += 1
	player:SetAttribute(
		MeichuOto.ATTRIBUTE,
		MeichuOto.kaku(
			jotai.bango,
			MeichuOto.shuruiOf(bukishuNameOf(player), omosa),
			MeichuOto.bairitsuOf(omosa, kazu, ougi)
		)
	)
end

-- 当てた体 model を毒にする（酉花の奥義と C4〜C6。下忍の個体は EnemyService.poison、上忍と首領は JoninService.poison）
local function dokuWoTsukeru(player: Player, model: Model)
	local joninId = JoninKotaiService.idOf(model)
	if joninId then
		JoninService.poison(joninId, player)
	else
		EnemyService.poison(model, player)
	end
end

-- 当てた体 model に、攻撃元 origin の側の火花を出す（#49）。まとめて当てたときは、1人の攻撃につき Config.Hibana の数まで。
-- hantei は当てた判定（派手な版の火花の強さと向き）
local function showHibana(player: Player, origin: Vector3, model: Model, hantei: Vfx.Hantei)
	local state = hibanaJotai[player]
	if not state then
		state = Hibana.new()
		hibanaJotai[player] = state
	end
	if Hibana.yurusu(state, os.clock(), Config.Hibana.Max, Config.Hibana.Interval) then
		Vfx.hibana(model, origin, hantei)
	else
		Vfx.osaeta(hantei)
	end
end

-- 行動 1 回の手応えの覚え。ateta は 1 体でも当てたか、shime は締めを知らせたか（Tomenai は体を止めない合図だけ）、machi は済んで
-- いない締めの数（まだ出していない締めの判定と、放って届いていない締めの当たり）
type TegotaeOboe = { ateta: boolean, shime: ("Tometa" | "Tomenai")?, machi: number }

-- 判定 1 つで当てた手応え（体の動きの止め・カメラの揺れ・画角。#633）を、当てた人の Attribute で 1 回だけ知らせる
-- （動かすのはクライアントの TegotaeController）
local function shiraseruTegotae(player: Player, aizu: Tegotae.Aizu)
	local bango = (tegotaeBango[player] or 0) + 1
	tegotaeBango[player] = bango
	player:SetAttribute(Tegotae.ATTRIBUTE, Tegotae.kaku(bango, aizu))
end

-- 攻撃を1体に当てる。attack は攻撃したプレイヤーの攻撃の能力値、hantei は当てる判定（命中の火花に渡す）。
-- 当てたか、下忍をこれで倒したか、当てた相手が上忍か首領かを返す
local function hitOne(
	player: Player,
	origin: Vector3,
	model: Model,
	attack: number,
	hit: Config.HitDef,
	style: Style,
	hantei: Vfx.Hantei
): (boolean, boolean, boolean)
	-- 吹き飛びと打ち上げの軌道は、下忍の個体と上忍・首領の個体が、技の吹き飛ばす強さから決める（Combat/Hanno）
	local joninId = JoninKotaiService.idOf(model)
	local hanno = hit.Reaction
	local joninHanno = style.joninHanno
	if joninId and joninHanno then
		hanno = joninHanno(player, joninId, hanno)
	end
	local reaction = {
		reaction = hanno,
		origin = origin,
		force = hit.Knockback,
		oshi = if oshiYuko then hit.Oshi else nil,
		tsuranuku = hit.Tsuranuku,
		futtobi = hit.Futtobi,
		muki = if hit.MaeHe then hantei.origin.look :: any else nil,
		kogeki = style.kogeki,
	}
	local landed
	local killed = false
	if joninId then
		-- 上忍と首領は、威力（技の倍率 × 攻撃）を被ダメージの受け口が防御で軽減する。倒せない強敵は、体力が減らなくても当たったと
		-- 返せば（表の欄 tegotae。#681）、普通の将と同じ光・音・火花・手応えを出す
		local amount, _, _, atatta = JoninService.damage(joninId, hit.Power * attack, player, reaction)
		landed = amount > 0 or atatta == true
	else
		landed = EnemyService.damage(model, Stats.damage(hit.Power, attack, 0), player, reaction)
		killed = landed and not EnemyService.isAlive(model)
	end
	if landed then
		Vfx.hit(model, hantei.hikari, player, hantei.omosa)
		showHibana(player, origin, model, hantei)
		if style.gauge then
			PlayerService.addOugiGauge(player, Config.Ougi.GainPerHit)
		end
		local onHit = style.onHit
		if onHit then
			onHit(player, model)
		end
		if hit.Doku then
			dokuWoTsukeru(player, model)
		end
	end
	return landed, killed, joninId ~= nil
end

-- 技の判定を1つ出し、形に入った敵に当てる。飛び道具のように時間差のある当たりは、その秒数だけ遅らせる
-- （届くまでに下忍の個体の体が使い回されたら当てない）。
-- once を渡すと、そこに入っている敵には当てず、当てた敵を入れる（同じ時刻の判定を1体に1回だけ当てる技）。
-- waza は技、hajime は行動を始めた時刻で、負荷の記録の間は判定の当てた数と倒した下忍の数を知らせる。
-- look を渡すと、root の向きの代わりにその水平の向きへ出す（地上の攻撃の段。hitLookOf）。
-- kisekiKari なら、斬る・蹴る判定（見た目 Kiseki）にも技の仮エフェクトを出す（手足を動かすモーションの無い体。kisekiKariOf）。
-- shime はこの判定が締めか（HibanaHade.isShime）、label は記録に書く技（命中の火花の強さと記録。Vfx.Hantei）、
-- otoShime は重い当たりの音を鳴らす判定か、tegotae は手応えの重さ（Tegotae.omosaOf。nil は手応えを知らせない）、oboe は行動 1 回の
-- 手応えの覚え
local function doHit(
	player: Player,
	root: BasePart,
	hit: Config.HitDef,
	style: Style,
	once: { [Model]: boolean }?,
	waza: string,
	hajime: number,
	look: Vector3?,
	kisekiKari: boolean?,
	shime: boolean?,
	label: string?,
	otoShime: boolean?,
	tegotae: Tegotae.Omosa?,
	oboe: TegotaeOboe
)
	local shape = HitShape.fromDef(hit.Shape, Config.Hitbox.Height)
	local base = Hitbox.originFor(shape, root)
	if look then
		base = { position = base.position, look = look }
	end
	local origin = HitShape.rotate(base, hit.Yaw or 0)
	-- 締めの判定は、同じ技の1回の締め（C5 の8方向など、同じ時刻の判定がいくつあっても）で強い当たりを1つにまとめる組（kumi）
	local kumi = if shime then `{player.UserId}:{hajime}:{waza}` else nil
	local meichuHikari = style.meichuHikari
	local bukishu = bukishuNameOf(player)
	local hantei: Vfx.Hantei = {
		shape = shape,
		origin = origin,
		shime = shime == true,
		waza = label or waza,
		mitame = hit.Mitame,
		kumi = kumi,
		doku = bukishu == "Doku",
		bukishu = bukishu,
		iro = hit.AtariIro,
		hikari = if meichuHikari then meichuHikari(player, hajime) else nil,
		omosa = tegotae,
	}
	-- 判定に見た目（Mitame。#49）があれば技の仮エフェクトの代わりにそれを出し、出せなければ仮エフェクトを出す（二重に出さない）。
	-- 斬る・蹴る判定は、クライアントが軌跡を引かない体なら仮エフェクトを出す
	local mitame = hit.Mitame
	if mitame == Kiseki.MITAME and kisekiKari then
		mitame = nil
	end
	if not (mitame and Vfx.mitame(mitame, shape, origin, hantei.doku)) then
		style.draw(shape, origin)
	end
	-- 影分身（#411）の写しに届いたら写しを、本体に届いたら全部を消す（写しは見た目だけで、当てた数に数えない）。
	-- このファイルの頭の require を増やさないよう、その場に書く
	require(script.Parent.KagebunshinService).utsu(shape, origin)
	-- 当たりの音は、すぐに当たったぶんを 1 回にまとめ、後から届いたぶん（飛び道具）は届くたびに知らせる
	local kazoechu, sugu = true, 0
	-- 締めの手応えを、行動ごとに 1 回だけ知らせる。tomeru は体を止める合図か（止めない合図の後に、同じ締めがすぐ当たったら出し直す）
	local function shimeTegotae(tomeru: boolean, kazu: number, taoshita: number, sho: boolean)
		if not tegotae or oboe.shime == "Tometa" or (oboe.shime == "Tomenai" and not tomeru) then
			return
		end
		oboe.shime = if tomeru then "Tometa" else "Tomenai"
		shiraseruTegotae(player, {
			omosa = tegotae,
			kazu = kazu,
			taoshita = taoshita,
			sho = sho,
			hajime = if tomeru then hajime else Tegotae.TOMENAI,
		})
	end
	-- 締めが sumi 個済んだ。締めの判定も飛んでいる締めの当たりも残っていなければ、最後の一段に相手がいなかった技（途中の当たりで
	-- 全員を倒した・届く前に倒れた）の締めを知らせる
	local function shimeOwari(sumi: number)
		if otoShime then
			oboe.machi -= sumi
			if oboe.machi == 0 and oboe.ateta then
				shimeTegotae(false, 0, 0, false)
			end
		end
	end
	local function atariOto(kazu: number)
		if kazu > 0 then
			shiraseruMeichuOto(player, `{waza}:{hajime}`, otoShime == true, style.kogeki == Actions.Ougi, kazu)
		end
	end
	local function atatta()
		oboe.ateta = true
		if kazoechu then
			sugu += 1
		else
			atariOto(1)
		end
	end
	local attack = PlayerService.getStats(player).Attack
	-- 壊せる物（#565。罠の置物）にも同じ形と向きで当てる（撃破数・奥義のゲージには数えない。HitOnce は once で 1 回）。
	-- 上の影分身と同じく、このファイルの頭の require を増やさないよう、その場に書く。当たった時は、下忍を斬った時と同じ火花と
	-- 音を出す（#568。揺れは KowasemonoService が Attribute で知らせ、クライアントが描く）
	require(script.Parent.KowasemonoService).kogeki(
		player,
		AITE_GUN,
		shape,
		origin,
		hit.Power,
		attack,
		once,
		function(model: Model)
			showHibana(player, origin.position, model, hantei)
			atatta()
		end
	)
	local position: Vector3 = origin.position
	local targets = EnemyService.getTargets(AITE_GUN)
	for _, target in JoninKotaiService.getTargets(AITE_GUN) do
		table.insert(targets, target)
	end
	-- この判定で当てた数と倒した下忍の数、まだ届いていない当たりの数
	local ateta, taoshita, pending = 0, 0, 0
	local shoNiAtatta = false
	local function count(landed: boolean, killed: boolean, sho: boolean)
		if landed then
			ateta += 1
			shoNiAtatta = shoNiAtatta or sho
			atatta()
			if not kazoechu and tegotae ~= "Karui" then
				shimeTegotae(false, 1, if killed then 1 else 0, sho)
			end
		end
		if killed then
			taoshita += 1
		end
	end
	-- 届いていない当たりが無くなったら、負荷の記録に知らせる
	local function report()
		local listener = hanteiListener
		if listener and pending == 0 then
			local ok, err = pcall(listener, player, waza, hajime, ateta, taoshita)
			if not ok then
				warn(`CombatService: 判定の結果を負荷の記録に知らせられなかった: {err}`)
			end
		end
	end
	for _, target in Hitbox.query(shape, origin, targets) do
		if once then
			if once[target.ref] then
				continue
			end
			once[target.ref] = true
		end
		if target.delay > 0 then
			-- 届くまでに体が使い回されたら（下忍の個体を部隊へ戻し、同じ体を別の場所に出し直していたら）当てない
			local use = EnemyService.useOf(target.ref)
			pending += 1
			task.delay(target.delay, function()
				if EnemyService.useOf(target.ref) == use then
					count(hitOne(player, position, target.ref, attack, hit, style, hantei))
				end
				pending -= 1
				shimeOwari(1)
				report()
			end)
		else
			count(hitOne(player, position, target.ref, attack, hit, style, hantei))
		end
	end
	kazoechu = false
	atariOto(sugu)
	if tegotae == "Karui" then
		if sugu > 0 then
			shiraseruTegotae(player, {
				omosa = tegotae,
				kazu = sugu,
				taoshita = taoshita,
				sho = shoNiAtatta,
				-- 奥義の途中は、続けて振る体を止めない
				hajime = if style.kogeki == Actions.Ougi then Tegotae.TOMENAI else hajime,
			})
		end
	elseif sugu > 0 then
		shimeTegotae(true, sugu, taoshita, shoNiAtatta)
	end
	shimeOwari(1 - pending)
	report()
end

-- 段の始めの向き（yaw、度。#99）。攻撃の入力に添えた方向から決める。窓口の SetKogekiHoseiInput で段の始めにも使う向き
-- （tochu でない）を決めていれば、それを使う。方向を入れていなければ nil（今の向きのまま）
local function baseYawOf(player: Player): number?
	local test = player:GetAttribute(KogekiHosei.INPUT_ATTRIBUTE)
	local direction: Vector3? = ActionService.kogekiDirectionOf(player)
	if typeof(test) == "Vector3" and player:GetAttribute(KogekiHosei.INPUT_TOCHU_ATTRIBUTE) ~= true then
		direction = test
	end
	if not direction then
		return nil
	end
	return KogekiHosei.inputYawOf({ x = direction.X, z = direction.Z })
end

-- 地上の攻撃の段の当たりの水平の向き（#99）。届いた向きが段の始めの向きから TurnBefore + TurnAfter 度の中ならそれを、
-- 外なら段の始めの向きを使う（KogekiHosei.hitYaw）。段の始めの向きが無ければ nil（root の向きのまま）
local function hitLookOf(root: BasePart, steer: Push.Steer): Vector3?
	if steer.base == nil then
		return nil
	end
	local current = root.CFrame.LookVector
	local yaw =
		KogekiHosei.hitYaw(steer.base, KogekiHosei.yawOf(current.X, current.Z), steer.turnBefore + steer.turnAfter)
	local x, z = KogekiHosei.lookOf(yaw)
	return Vector3.new(x, 0, z)
end

-- 地上の攻撃の段の向きの補正と横の調整（#99）。label は記録に書く技の名前
local function steerOf(player: Player, timeline: ActionState.Timeline, label: string): Push.Steer
	local steer = KogekiHosei.steerOf(bukishuOf(player), timeline)
	local fumikomi = bukishuOf(player).Fumikomi
	return {
		startup = timeline.Startup,
		advanceFrom = timeline.AdvanceFrom,
		tomari = fumikomi and fumikomi.Tomari,
		haba = fumikomi and fumikomi.Haba,
		base = baseYawOf(player),
		turnBefore = steer.TurnBefore,
		turnAfter = steer.TurnAfter,
		turnSpeed = steer.TurnSpeed,
		side = steer.Side,
		label = label,
	}
end

-- 斬る・蹴る判定（見た目 Kiseki）に技の仮エフェクトを出すか。プレイヤーの体が行動 action（段 step）で手足を動かすモーションを
-- 流さなければ、クライアントの KisekiController が軌跡を引かないので true（同じ Kiseki.ugokuOf で決める。#49 の PM判断
-- 2026-10-30 17:45 の1）。体が無ければ判定も出ないので false
local function kisekiKariOf(player: Player, action: string, step: number?): boolean
	local character = player.Character
	if not character then
		return false
	end
	local characterId = PlayerService.getCharacterId(player)
	local body = Appearance.motionBodyOf(character)
	return not Kiseki.ugokuOf(MotionPlayer.tests(), characterId, action, step, body)
end

-- 地上の攻撃の段の前進の量（#141）。武器種に Fumikomi があれば、窓口の SetFumikomiBai の倍率を掛ける
local function advanceOf(player: Player, timeline: ActionState.Timeline): number
	return if bukishuOf(player).Fumikomi then timeline.Advance * fumikomiBai else timeline.Advance
end

-- 時刻 t に始めたチャージ攻撃の、溜めの音と放つ音（Sounds.tameOtoOf）を鳴らす。最初の判定の時刻 firstAt までに行動が替わるか倒れたら、
-- 溜めの音を止める。放つ音は、鳴らす時刻に同じ行動が続いている時だけ鳴らす
local function narasuTame(
	player: Player,
	t: number,
	root: BasePart,
	firstAt: number,
	oto: { tame: string, kara: number, hanatsu: string, machi: number }
)
	local sound = SoundPlayer.playAt(oto.tame, root, nil, oto.kara)
	local character = root.Parent
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	if sound and character and humanoid then
		-- 倒れた時は行動の始めの時刻が変わらないので、Died も受ける
		local uketes = {
			character:GetAttributeChangedSignal("ActionStartedAt"):Connect(function()
				local _, startedAt = ActionService.current(player)
				if startedAt ~= t then
					sound:Stop()
				end
			end),
			humanoid.Died:Connect(function()
				sound:Stop()
			end),
		}
		task.delay(firstAt, function()
			for _, ukete in uketes do
				ukete:Disconnect()
			end
		end)
	end
	task.delay(oto.machi, function()
		local _, startedAt = ActionService.current(player)
		local current = getRoot(player)
		if startedAt == t and current then
			SoundPlayer.playAt(oto.hanatsu, current)
		end
	end)
end

-- 時刻 t に始めた行動 waza の前進と判定を出し、技の効果音を鳴らす。判定の時刻までに別の行動に変わっていたら出さない。
-- steer を渡すと（地上の攻撃の段）、前進が 0 でも拘束を置き、クライアントが向きの補正と横の調整をする。
-- step は通常攻撃の段とチャージ攻撃の C の番号（斬る・蹴る判定の見た目を決める。kisekiKariOf）
local function perform(
	player: Player,
	t: number,
	timeline: ActionState.Timeline,
	style: Style,
	waza: string,
	steer: Push.Steer?,
	step: number?
)
	local root = getRoot(player)
	local styleSound = style.sound
	if root and styleSound then
		local bukishu = bukishuNameOf(player)
		local name = Sounds.bukishuOtoOf(bukishu, styleSound)
		local first = ActionState.hits(timeline)[1]
		local firstAt = if first then first.at else nil
		local tame = Sounds.tameOtoOf(bukishu, styleSound, firstAt, step)
		local machi = Sounds.furiOtoMachiOf(bukishu, styleSound, firstAt)
		if tame and firstAt then
			narasuTame(player, t, root, firstAt, tame)
		elseif machi > 0 then
			task.delay(machi, function()
				local _, startedAt = ActionService.current(player)
				local current = getRoot(player)
				if startedAt == t and current then
					SoundPlayer.playAt(name, current)
				end
			end)
		else
			SoundPlayer.playAt(name, root)
		end
	end
	if root and steer then
		local direction = root.CFrame.LookVector
		local base = steer.base
		if base then
			local x, z = KogekiHosei.lookOf(base)
			direction = Vector3.new(x, 0, z)
		end
		Push.steer(root, direction, advanceOf(player, timeline), timeline.Startup + timeline.Active, steer)
	elseif root then
		-- 地上の攻撃に割り込んだ奥義などは、前の段の前進と補正を引き継がない
		Push.stopSteer(root)
		if timeline.Advance > 0 then
			Push.move(root, root.CFrame.LookVector, timeline.Advance, timeline.Startup + timeline.Active)
		end
	end
	-- 同じ時刻の判定を1体に1回だけ当てる技（HitOnce）は、時刻ごとに当てた敵を覚える
	local hitOnce: { [number]: { [Model]: boolean } }? = if timeline.HitOnce then {} else nil
	local kisekiKari = kisekiKariOf(player, waza, step)
	-- 締めの判定の時刻（6段目と C1〜C6 の一番遅い判定。命中の火花を強くする。#49 の PM判断 2026-10-30 23:32）と記録に書く技
	local shimeAt = if style.saigoShime
		then HibanaHade.shimeAtOf(timeline)
		else HibanaHade.shimeOf(bukishuNameOf(player), waza, step, timeline)
	local label = if step then `{waza} {step}` else waza
	-- 重い当たりの音は、どの奥義も最後の一段で鳴らす（見た目の締めを持たない奥義も）
	local otoShimeAt = if style.kogeki == Actions.Ougi then HibanaHade.shimeAtOf(timeline) else shimeAt
	-- 奥義の時刻は、攻撃の速さで割らない
	local ougi = style.kogeki == Actions.Ougi
	local hayasa = if ougi then 1 else PlayerService.getStats(player).AttackSpeed
	-- 締めの重さ。溜めて放つチャージは、通常の 6 段目と返しより重い
	local shimeOmosa: Tegotae.Omosa = if ougi
		then "Ougi"
		elseif style.kogeki == Actions.ChargeKogeki then "Tame"
		else "Shime"
	local oboe: TegotaeOboe = { ateta = false, machi = 0 }
	local hits = ActionState.hits(timeline)
	local times = table.create(#hits) :: { number }
	for _, scheduled in hits do
		table.insert(times, scheduled.at)
		if HibanaHade.isShime(scheduled.at, otoShimeAt) then
			oboe.machi += 1
		end
	end
	for _, scheduled in hits do
		local once: { [Model]: boolean }? = nil
		if hitOnce then
			once = hitOnce[scheduled.at] or {}
			hitOnce[scheduled.at] = once
		end
		local function fire()
			local _, startedAt = ActionService.current(player)
			local current = getRoot(player)
			if startedAt == t and current then
				local onHantei = style.onHantei
				if onHantei then
					onHantei(player, t, current)
				end
				local look = if steer then hitLookOf(current, steer) else nil
				local shime = HibanaHade.isShime(scheduled.at, shimeAt)
				local otoShime = HibanaHade.isShime(scheduled.at, otoShimeAt)
				-- 手応えの重さ（#633）。奥義はどれも最後の一段だけ
				local tegotae = Tegotae.omosaOf(times, scheduled.at, otoShimeAt, shimeOmosa, hayasa)
				doHit(
					player,
					current,
					scheduled.hit,
					style,
					once,
					waza,
					t,
					look,
					kisekiKari,
					shime,
					label,
					otoShime,
					tegotae,
					oboe
				)
			end
		end
		if scheduled.at <= 0 then
			fire()
		else
			task.delay(scheduled.at, fire)
		end
	end
end

-- 判定1つの結果を知らせる関数を登録する（nil で外す。負荷の記録の間だけ KotaiFukaService が登録する）
function CombatService.setHanteiListener(listener: HanteiListener?)
	hanteiListener = listener
end

-- 奥義の中身を登録する。id はキャラクター定義の ougi（忍術の英名）で、技は Config.luau の Ougi 節の Timelines に置く
function CombatService.registerOugi(id: string, entry: OugiEntry)
	assert(ougiEntries[id] == nil, `CombatService: 奥義 {id} は登録済み`)
	ougiEntries[id] = entry
end

-- 無刀取りの連斬の振りの音を、時刻 t に始めた行動の決まった判定の時刻に鳴らす。それまでに別の行動へ移っていたら鳴らさない
local function mutoDoriOto(player: Player, t: number, timeline: ActionState.Timeline)
	local name = Sounds.bukishuOtoOf(bukishuNameOf(player), "Swing")
	for _, at in MutoDoriMitame.otoOf(timeline) do
		task.delay(at, function()
			local _, startedAt = ActionService.current(player)
			local root = getRoot(player)
			if startedAt == t and root then
				SoundPlayer.playAt(name, root)
			end
		end)
	end
end

-- 使うキャラクターの奥義の ID とタイムライン。中身か技の無い奥義は nil
local function ougiOf(player: Player): (string?, ActionState.Timeline?)
	local character = Characters.get(PlayerService.getCharacterId(player))
	local id = character and character.ougi
	if not id or not ougiEntries[id] then
		return nil, nil
	end
	return id, Config.Ougi.Timelines[id]
end

-- 奥義の入力の結果を覚える。古いものから捨てて OUGI_LOG_MAX 件にする
local function logOugi(player: Player, entry: OugiLog)
	local list = ougiLogs[player]
	if not list then
		list = {}
		ougiLogs[player] = list
	end
	table.insert(list, entry)
	while #list > OUGI_LOG_MAX do
		table.remove(list, 1)
	end
end

local function registerActions()
	-- 通常攻撃。武器種の段を1段目から順に出す
	ActionService.register(Actions.Attack, {
		timeline = function(player, t)
			local steps = bukishuOf(player).Attack
			return scaled(player, steps[Combo.count(comboOf(player), t, #steps) + 1])
		end,
		begin = function(player, t, timeline)
			local steps = bukishuOf(player).Attack
			local step = Combo.count(comboOf(player), t, #steps) + 1
			combos[player] = Combo.advance(step, t, timeline.CancelFrom)
			perform(player, t, timeline, SLASH, Actions.Attack, steerOf(player, timeline, `Attack {step}`), step)
			return step
		end,
	})

	-- チャージ攻撃。それまでに出した通常攻撃の段数で C1〜C6 に分かれ、出した後はコンボが途切れる
	ActionService.register(Actions.ChargeKogeki, {
		timeline = function(player, t)
			local set = bukishuOf(player)
			return scaled(player, set.ChargeKogeki[Combo.chargeIndex(comboOf(player), t, #set.Attack)])
		end,
		begin = function(player, t, timeline)
			local set = bukishuOf(player)
			local index = Combo.chargeIndex(comboOf(player), t, #set.Attack)
			combos[player] = Combo.new()
			perform(
				player,
				t,
				timeline,
				CHARGE_KOGEKI,
				Actions.ChargeKogeki,
				steerOf(player, timeline, `ChargeKogeki {index}`),
				index
			)
			return index
		end,
	})

	-- ガードカウンター（#56 の PM判断 2026-10-24 13:34）。ActionService がガードかガードで受けた硬直から始める（どちらも地上）。
	-- 手裏剣・刀で共通の技を、攻撃の速さで伸び縮みさせずにその場で出す。出した後はコンボが途切れる。
	-- 時間は今選んでいる案（#56 の PM判断 2026-11-09）。成功の音は成功を確定した瞬間（行動の開始）に1回だけ鳴らし、振りの音は鳴らさない。
	-- 判定の扇は使うキャラクターの武器種の形（#428。GuardCounterJikan.hanteiOf）
	ActionService.register(ActionService.GuardCounter, {
		timeline = function(player)
			return GuardCounterJikan.timelineOf(ActionService.counterAn(), counterBukishuOf(player))
		end,
		begin = function(player, t, timeline)
			combos[player] = Combo.new()
			local enshutsu = GuardCounterEnshutsu.of(workspace:GetAttribute(GuardCounterEnshutsu.ATTRIBUTE))
			counterKekka[player] = {
				at = os.clock(),
				hajime = t,
				an = GuardCounterJikan.anOfDuration(ActionState.duration(timeline)),
				enshutsu = enshutsu,
				ateta = 0,
				hantei = nil,
				oto = 0,
				furiOto = 0,
				meichuOto = 0,
				koka = nil,
				seikoOto = nil,
				meichuHikari = 0,
				kiroku = {},
				jonin = {},
			}
			local root = getRoot(player)
			if root then
				-- 成功音。閃きの案は、本人が選んだ音を登録してあればその音、無ければ登録済みの音（GuardCounterEnshutsu.seikoOtoOf）
				local seiko = GuardCounterEnshutsu.seikoOtoOf(enshutsu, counterKekka[player].an)
				local narashita = SoundPlayer.playSeiko(seiko, root)
				counterKekka[player].oto += 1
				counterKekka[player].seikoOto = narashita
				counterKiroku(counterKekka[player], `SeikoOto:{narashita}`)
			end
			-- C4 参考案と閃きの案の返しの音（武器種のチャージ攻撃の音）を、判定の時刻の少し前に鳴らす。行動が変わっていたら鳴らさない
			-- （奥義の割り込み・死亡・イベントで音を残さない）
			local bukishu = bukishuNameOf(player)
			local machi = GuardCounterEnshutsu.furiOtoMachiOf(enshutsu, timeline.Startup, Config.Sound.FuriMae[bukishu])
			local furiOto = GuardCounterEnshutsu.furiOtoOf(enshutsu)
			if machi and furiOto then
				task.delay(machi, function()
					local _, startedAt = ActionService.current(player)
					local current = getRoot(player)
					local kekka = counterKekka[player]
					if startedAt == t and current and kekka and kekka.hajime == t then
						local name = Sounds.bukishuOtoOf(bukishu, furiOto)
						SoundPlayer.playAt(name, current)
						kekka.furiOto += 1
						counterKiroku(kekka, `FuriOto:{name}`)
					end
				end)
			end
			perform(player, t, timeline, GUARD_COUNTER, ActionService.GuardCounter)
			return nil
		end,
	})

	-- 奥義。ストックが1本以上あり、中身を登録した奥義のときだけ出せる。地上ののけぞりとガードで受けた硬直の最中は
	-- 割り込んで出せ、ダウンと起き上がりの最中は出せない（OugiHatsudo）。出せないときは理由を覚えて入力を捨てる。
	-- 倒れた体（ActionService.isAlive。ほかの入口と同じ判定）でも出さない。奥義の最中に先行入力した次の奥義を、その奥義の
	-- 最中に倒れた（奈落・窓口）後に始めて、出し直した後へ持ち越すストックを使わないように
	ActionService.register(Actions.Ougi, {
		timeline = function(player)
			local action = ActionService.current(player)
			local stock = PlayerService.getOugi(player).stock
			local airborne = ActionService.isAirborne(player)
			local dead = not ActionService.isAlive(player)
			local id, timeline = ougiOf(player)
			local reason = OugiHatsudo.rejectReason(stock, id ~= nil and timeline ~= nil, action, airborne, dead)
			if reason then
				logOugi(player, {
					at = os.clock(),
					result = "Rejected",
					reason = reason,
					from = action or "Idle",
					stock = stock,
					airborne = airborne,
				})
				return nil
			end
			ougiFrom[player] = action or "Idle"
			return timeline
		end,
		begin = function(player, t, timeline)
			combos[player] = Combo.new()
			-- 奥義ゲージは入力を受け付けた時点で1本使う
			local stock = PlayerService.getOugi(player).stock
			PlayerService.consumeOugiStock(player)
			logOugi(player, {
				at = os.clock(),
				result = "Started",
				from = ougiFrom[player] or "Idle",
				stock = stock,
				after = PlayerService.getOugi(player).stock,
				airborne = ActionService.isAirborne(player),
			})
			ougiFrom[player] = nil
			local id = ougiOf(player)
			local entry = if id then ougiEntries[id] else nil
			if entry then
				-- 無双乱舞の発動音の素材があれば、今までの奥義の音に代えて 1 回鳴らす（#138）
				local root = getRoot(player)
				local hatsudo = root ~= nil and SoundPlayer.playMusouHatsudo(root)
				-- 技そのものの音（炎・刃の群れ・足音など。#638）。発動音に重ねて頭から鳴らす
				local oto = if id then Sounds.ougiOtoOf(id) else nil
				if root and oto then
					SoundPlayer.playAt(oto, root)
				end
				perform(player, t, timeline, {
					draw = entry.draw,
					gauge = false,
					sound = if hatsudo then nil else "Ougi",
					onHit = entry.onHit,
					saigoShime = entry.saigoShime,
					kogeki = Actions.Ougi,
				}, Actions.Ougi)
				if entry.perform then
					entry.perform(player, t, timeline)
				end
			end
			return nil
		end,
	})
end

-- 金遁の金属の音を、輪と払い始めと締めの時刻に鳴らす（#107 #141。KintonMitame.otoOf）。行動が変わっていたら鳴らさない
local function kintonNoOto(player: Player, t: number, timeline: ActionState.Timeline)
	for _, oto in KintonMitame.otoOf(timeline) do
		task.delay(oto.at, function()
			local _, startedAt = ActionService.current(player)
			local current = getRoot(player)
			if startedAt == t and current then
				SoundPlayer.playAt(oto.name, current, oto.volume)
			end
		end)
	end
end

function CombatService.start()
	registerActions()
	-- 刃の火遁。前方の扇に炎を吐く。見た目はクライアントの WazaEgakuController（WazaEgaku/Katon）が描く（#579。前は Vfx.flame の光る玉）
	CombatService.registerOugi("Katon", { draw = function() end, saigoShime = true })
	-- 酉花の毒手裏剣。周りへ毒手裏剣を撒き、当たった敵を毒にする
	CombatService.registerOugi("PoisonShuriken", {
		draw = colored(POISON_COLOR),
		onHit = dokuWoTsukeru,
		saigoShime = true,
	})
	-- 石舟斎の大典太乱舞。足もとの半球の中をその場で刀を振り回して斬り刻み、最後に吹き飛ばす
	CombatService.registerOugi("MutoDori", { draw = colored(MUTODORI_COLOR), perform = mutoDoriOto, saigoShime = true })
	-- 金鬼の金遁。地面から包丁を突き出す輪を外へ広げ、大きな牛刀の大振りで締める。見た目はクライアントの KintonController が描く
	CombatService.registerOugi(KintonMitame.OUGI, {
		draw = function() end,
		perform = kintonNoOto,
		saigoShime = true,
	})
	-- 於兎の口寄せ・百兎走（#596）。兎の群れが足もとから外へ走り、大兎の着地で締める。見た目はクライアントの WazaEgaku/KataWaza が描く
	CombatService.registerOugi("Hyakutoso", { draw = function() end, saigoShime = true })
	-- 宇迦の九尾の焔（#597）。前の扇へ尾を 3 回振り下ろして火柱を立てる。見た目は同じく WazaEgaku/KataWaza が描く
	CombatService.registerOugi("KyubiNoHomura", { draw = function() end, saigoShime = true })
	-- ネムの動植綵絵（#623）。描いた動植物が幅いっぱいの波になって前へ飛ぶ。見た目は同じく WazaEgaku/KataWaza が描く
	CombatService.registerOugi("DoshokuSaie", { draw = function() end, saigoShime = true })
	-- シャオランのリーリーの口寄せ（#601）。大きくなった相棒が玉になって前へ転がる。見た目は同じく WazaEgaku/KataWaza が描く
	CombatService.registerOugi("RiriKuchiyose", { draw = function() end, saigoShime = true })

	DebugCommand.register(
		"PlaySound",
		"<効果音の名前> <プレイヤー名>",
		"効果音をプレイヤーの位置で鳴らす（登録表は ReplicatedStorage.Shared.Sounds）",
		function(name, playerName)
			local player = DebugCommand.findPlayer(playerName)
			if type(name) ~= "string" or not Sounds.get(name) then
				error(`効果音は {table.concat(Sounds.names(), "、")} のどれか（{tostring(name)}）`, 0)
			end
			local root = getRoot(player)
			if not root then
				return `{player.Name} のキャラクターがいない`
			end
			SoundPlayer.playAt(name, root)
			return `{player.Name} の位置で {name} を鳴らした`
		end
	)
	DebugCommand.register(
		"SetTegotae",
		"<Tome|Yure|Gakaku|all> <倍率|off>",
		"当たりの手応え（体の動きの止め・カメラの揺れ・画角の一押し。#633）の倍率を変える（確かめる用。0 は出さない、1 か off で元の値）",
		function(shurui, value)
			local bai = if value == "off" or value == nil then nil else tonumber(value)
			if value ~= "off" and value ~= nil and (bai == nil or bai < 0) then
				error("倍率は 0 以上の数か off", 0)
			end
			local kaeta: { string } = {}
			for name, attribute in Tegotae.BAI do
				if shurui == "all" or shurui == name then
					workspace:SetAttribute(attribute, bai)
					table.insert(kaeta, name)
				end
			end
			if #kaeta == 0 then
				error("手応えの種類は Tome・Yure・Gakaku・all のどれか", 0)
			end
			table.sort(kaeta)
			return `{table.concat(kaeta, "・")} の倍率を {tostring(bai or 1)} にした`
		end
	)
	DebugCommand.register(
		"LogSound",
		"<true|false>",
		"鳴らした効果音（名前・鳴らした側・時刻・場所）を、サーバーとクライアントのコンソールに [Sound] の行で出すかを切り替える（確認用）",
		function(value)
			local on = value == true or value == "true"
			SoundPlayer.setLogging(on)
			return `鳴らした効果音の表示を{if on then "オン" else "オフ"}にした`
		end
	)
	DebugCommand.register(
		"SetKankiShiken",
		"<アセット ID|off>",
		"祝賀・良報の短い歓声の代わりに、登録済みの別の音を試す（歓声の素材を登録する前に、区間・フェード・まとめとタイトルの"
			.. "クレジットを確かめる用。区間は Config.luau の Kanki 節の場面の値を、その音の長さの中に収めて使う）。off で試すのを"
			.. "やめる（テストプレイを止めれば消える）",
		function(value)
			local module = ReplicatedStorage.Shared.Kanki
			local id = tonumber(value)
			if value == "off" or value == false or id == 0 then
				module:SetAttribute(Kanki.SHIKEN_ATTRIBUTE, nil)
				return `歓声の代わりの音をやめた（歓声の素材 {tostring(Config.Kanki.Id)}）`
			end
			if not Kanki.isAssetId(id) then
				error("アセット ID は 1 以上の整数か off で指定する", 0)
			end
			module:SetAttribute(Kanki.SHIKEN_ATTRIBUTE, id)
			return `歓声の代わりに {id} を鳴らす（クライアントの PlayerScripts.Client.KankiKanri の Attribute で確かめる）`
		end
	)
	DebugCommand.register(
		"SetMusouOtoShiken",
		"<アセット ID|off>",
		"無双乱舞の発動音の代わりに、登録済みの別の音を試す（発動音の素材を登録する前に、鳴る時と回数を確かめる用。"
			.. "LogSound true で [Sound] MusouHatsudo の行が出る）。off で試すのをやめる（テストプレイを止めれば消える）",
		function(value)
			local module = ReplicatedStorage.Shared.MusouOto
			local id = tonumber(value)
			if value == "off" or value == false or id == 0 then
				module:SetAttribute(MusouOto.SHIKEN_ATTRIBUTE, nil)
				return `発動音の代わりの音をやめた（発動音の素材 {tostring(Config.MusouOto.Id)}）`
			end
			if not Kanki.isAssetId(id) then
				error("アセット ID は 1 以上の整数か off で指定する", 0)
			end
			module:SetAttribute(MusouOto.SHIKEN_ATTRIBUTE, id)
			return `無双乱舞の発動音の代わりに {id} を鳴らす`
		end
	)
	DebugCommand.register(
		"DumpOugi",
		"<プレイヤー名>",
		`奥義ゲージ（本数と次の1本までの量）・今の行動と、奥義の入力の結果（新しい順に {OUGI_LOG_MAX} 件まで）を JSON で返す。`
			.. "result は Started（出した）か Rejected（出せなかった）、reason は出せなかった理由（Dead（倒れた体）・NoStock・NoOugi・Down・GetUp・AirFlinch・Kizetsu・GuardWare）、"
			.. "from はそのときの行動（Idle・Flinch・GuardHit など）、stock は出す前の本数、after は出した後の本数、ago は入力からの秒数",
		function(name)
			local player = DebugCommand.findPlayer(name)
			local now = os.clock()
			local list = {}
			local entries = ougiLogs[player] or {}
			for index = #entries, 1, -1 do
				local entry = entries[index]
				table.insert(list, {
					ago = math.round((now - entry.at) * 100) / 100,
					result = entry.result,
					reason = entry.reason,
					from = entry.from,
					stock = entry.stock,
					after = entry.after,
					airborne = entry.airborne,
				})
			end
			local ougi = PlayerService.getOugi(player)
			return HttpService:JSONEncode({
				stock = ougi.stock,
				gauge = ougi.gauge,
				action = ActionService.current(player),
				log = list,
			})
		end
	)
	DebugCommand.register(
		"DumpGuardCounter",
		"<プレイヤー名>",
		"ガードカウンター（#56）の受付を JSON で返す。guardHeld はガードを押しているか、action は今の行動、machi は先行の試行が"
			.. "ガードの成功を待っているか、guard は後の入力で使えるガードの成功があるか、kankaku は次の反撃を出せるまでの秒、"
			.. "oshita は最後にチャージ攻撃を押してからの秒。an は今選んでいる案、jikan はその案の時間割（行動の開始からの秒。furidashi は"
			.. "振り出し、hantei は判定の出る時刻、hanteiOwari は判定の終わり、muteki は無敵の終わり、owari は行動の終わり、saihatsudo は"
			.. "次の反撃を出せる時刻）。ima は反撃の最中の値（keika は開始からの秒、dan は段階、muteki は今無敵か、mutekiNokori は無敵の"
			.. "残りの秒）。log は試行（Press）とガードの成功（Guard）の結果（新しい順に 20 件。"
			.. "result は Hatsudo（反撃を出した）・Machi（先行の試行として待つ）・Renda（前の押下に近すぎて試行にしない）・"
			.. "Kankaku（反撃の後の間隔の中）・Kiroku（後の入力のために覚えた）、ago は秒、action はそのときの行動）。"
			.. "last は最後の反撃の結果（ago 秒前、an は案、当てた数 ateta、hantei は判定を出した時刻の開始からの秒（出ていなければ省く）、"
			.. "oto は成功の音を鳴らした回数、上忍と首領ごとの反応 jonin。None は反応を延ばさずダメージだけ。enshutsu は演出の案、"
			.. "furiOto は返しの音、meichuOto は命中の締めの音を鳴らした回数、koka は前へ出した効果、seikoOto は鳴らした成功音、"
			.. "meichuHikari は当てた体を武器種の色で光らせた回数、kiroku は出した効果と音の種類と開始からの秒）、enshutsu は今選んでいる演出の案、"
			.. "hantei は使うキャラクターの武器種の判定の扇（#428。bukishu は武器種、radius は半径、angle は開きの度）、"
			.. "fukitobashi は上忍と首領を最後に反撃で吹き飛ばしてからの秒（確認用）",
		function(name)
			local player = DebugCommand.findPlayer(name)
			local state, logs = ActionService.guardCounterOf(player)
			local an = ActionService.counterAn()
			local params = GuardCounterJikan.paramsOf(an)
			local now = ActionService.now()
			local clock = os.clock()
			local function round(value: number): number
				return math.round(value * 100) / 100
			end
			local function round3(value: number): number
				return math.round(value * 1000) / 1000
			end
			local list = {}
			for index = #logs, 1, -1 do
				local entry = logs[index]
				table.insert(list, {
					kind = entry.kind,
					result = entry.result,
					ago = round(now - entry.at),
					action = entry.action or "Idle",
				})
			end
			local hatsudoAt = state.hatsudoAt
			local oshitaAt = state.oshitaAt
			local kekka = counterKekka[player]
			local fukitobashi = {}
			for id, at in counterFukitobashi do
				fukitobashi[id] = round(clock - at)
			end
			local timeline = GuardCounterJikan.timelineOf(an)
			local kugiri = GuardCounterJikan.kugiriOf(an)
			local bukishu = counterBukishuOf(player)
			local hantei = GuardCounterJikan.hanteiOf(bukishu)
			local ima: { [string]: any }? = nil
			local action, startedAt = ActionService.current(player)
			local genzai = ActionService.timelineOf(player)
			if action == ActionService.GuardCounter and genzai then
				local keika = now - startedAt
				local hajimeAn = GuardCounterJikan.anOfDuration(ActionState.duration(genzai))
				local muteki = GuardCounterJikan.mutekiOf(genzai)
				ima = {
					keika = round3(keika),
					dan = GuardCounterJikan.danOf(GuardCounterJikan.kugiriOf(hajimeAn), keika),
					muteki = GuardCounterJikan.isMuteki(genzai, keika),
					mutekiNokori = round3(math.max(muteki - keika, 0)),
				}
			end
			return HttpService:JSONEncode({
				guardHeld = ActionService.isGuardHeld(player),
				action = action or "Idle",
				machi = GuardCounter.isMachi(state, now, params),
				guard = GuardCounter.hasGuard(state, now, params),
				kankaku = if hatsudoAt then round(math.max(params.Kankaku - (now - hatsudoAt), 0)) else 0,
				oshita = if oshitaAt then round(now - oshitaAt) else nil,
				an = an,
				enshutsu = GuardCounterEnshutsu.of(workspace:GetAttribute(GuardCounterEnshutsu.ATTRIBUTE)),
				hantei = { bukishu = bukishu, radius = hantei.Radius, angle = hantei.Angle },
				jikan = {
					furidashi = round3(kugiri.Furi),
					hantei = round3(kugiri.Hantei),
					hanteiOwari = round3(kugiri.Fukki),
					muteki = round3(GuardCounterJikan.mutekiOf(timeline)),
					owari = round3(kugiri.Owari),
					saihatsudo = round3(GuardCounterJikan.saihatsudoOf(timeline)),
				},
				ima = ima,
				log = list,
				last = if kekka
					then {
						ago = round(clock - kekka.at),
						an = kekka.an,
						enshutsu = kekka.enshutsu,
						ateta = kekka.ateta,
						hantei = if kekka.hantei then round3(kekka.hantei) else nil,
						oto = kekka.oto,
						furiOto = kekka.furiOto,
						meichuOto = kekka.meichuOto,
						koka = kekka.koka,
						seikoOto = kekka.seikoOto,
						meichuHikari = kekka.meichuHikari,
						kiroku = kekka.kiroku,
						jonin = kekka.jonin,
					}
					else nil,
				fukitobashi = fukitobashi,
			})
		end
	)
	DebugCommand.register(
		"SetGuardCounterAn",
		`<{table.concat(GuardCounterJikan.ANS, "|")}>`,
		"ガードカウンターの時間の案を替える（#56 の PM判断 2026-11-09 の比較用）。Ichibyo は成功から約1秒で判定（既定）、Tanshuku は"
			.. "動作全体で約1秒。次に始める反撃から効き、workspace の Attribute の GuardCounterAn に書く（テストプレイを止めれば消える）",
		function(value)
			if not GuardCounterJikan.isAn(value) then
				error(`案は {table.concat(GuardCounterJikan.ANS, "、")} のどれか（{tostring(value)}）`, 0)
			end
			workspace:SetAttribute(GuardCounterJikan.AN_ATTRIBUTE, value)
			local timeline = GuardCounterJikan.timelineOf(value)
			return string.format(
				"ガードカウンターの案を %s にした（判定 %.2f 秒、無敵の終わり %.2f 秒、行動の終わり %.2f 秒）",
				value,
				timeline.Startup,
				GuardCounterJikan.mutekiOf(timeline),
				ActionState.duration(timeline)
			)
		end
	)
	DebugCommand.register(
		"SetGuardCounterEnshutsu",
		`<{table.concat(GuardCounterEnshutsu.ENSHUTSUS, "|")}>`,
		"ガードカウンターの演出の案を替える（#56 の PM判断 2026-11-10 の比較用。時間の案 SetGuardCounterAn とは別の軸）。Hirameki は"
			.. "丸い光を出さず、手元の斜めの閃きと火花と成功音 → 腕の細い残光 → 武器種ごとの弧（刃は正面の爪痕、金鬼は地面の破片）→ "
			.. "当てたときだけ命中の光と音（既定）、C4 は各キャラクターの C4 の動き・弧・前の扇に収めた煙玉と輪・返しと命中の音、"
			.. "Genko は今までの受け→溜め→突きの弧。判定・威力・無敵・時間はどれも同じ。次に始める反撃から効き、workspace の "
			.. "Attribute の GuardCounterEnshutsu に書く（テストプレイを止めれば消える）",
		function(value)
			if not GuardCounterEnshutsu.isEnshutsu(value) then
				error(
					`案は {table.concat(GuardCounterEnshutsu.ENSHUTSUS, "、")} のどれか（{tostring(value)}）`,
					0
				)
			end
			workspace:SetAttribute(GuardCounterEnshutsu.ATTRIBUTE, value)
			return `ガードカウンターの演出の案を {value} にした`
		end
	)
	DebugCommand.register(
		"SetFumikomiBai",
		"<倍率>",
		"攻撃の前進（#141 の試し。武器種に Fumikomi がある段）に掛ける倍率を決める。1 が Config の値で、金鬼は 0.17 で"
			.. "前の約 0.5 スタッド。テストプレイを止めれば消える",
		function(value)
			local bai = DebugCommand.toNumber(value, "倍率")
			if bai < 0 then
				error("倍率は 0 以上にする", 0)
			end
			fumikomiBai = bai
			return `攻撃の前進の倍率を {bai} にした`
		end
	)
	DebugCommand.register(
		"SetOshi",
		"<on|off>",
		"技ごとの押し戻しの倍率（#141 の試し。HitDef の Oshi）を使うかを決める。off で下忍 0.5・上忍と首領 0.25 スタッドの前の値。"
			.. "テストプレイを止めれば消える",
		function(value)
			local text = string.lower(tostring(value))
			if text ~= "on" and text ~= "off" then
				error("on か off を指定する", 0)
			end
			oshiYuko = text == "on"
			return `技ごとの押し戻しを {text} にした`
		end
	)
	DebugCommand.register(
		"SetKogekiHoseiInput",
		"<プレイヤー名> <x> <z> [tochu] | <プレイヤー名> off",
		"地上の攻撃の向きの補正と横の調整（#99）に、方向の入力の代わりにワールドの水平の向き (x, z) を使わせる（大きさは 1 まで。"
			.. `{KogekiHosei.INPUT_MIN} 未満は入れていない扱い）。tochu を付けると段の途中の補正にだけ使い、段の始めの選び直しは`
			.. "実際の入力のまま（上限まで回るかを見る用）。off で実際の入力に戻す。歩きには効かない。結果はクライアントの "
			.. `LocalPlayer の Attribute の {KogekiHosei.LOG_ATTRIBUTE} で読む（確認用。テストプレイを止めれば消える）`,
		function(name, first, second, third)
			local player = DebugCommand.findPlayer(name)
			if type(first) == "string" and string.lower(first) == "off" then
				player:SetAttribute(KogekiHosei.INPUT_ATTRIBUTE, nil)
				player:SetAttribute(KogekiHosei.INPUT_TOCHU_ATTRIBUTE, nil)
				return `{player.Name} の攻撃の向きの補正を実際の入力に戻した`
			end
			local direction = Vector3.new(DebugCommand.toNumber(first, "x"), 0, DebugCommand.toNumber(second, "z"))
			if direction.Magnitude > 1 then
				direction = direction.Unit
			end
			if third ~= nil and third ~= "tochu" then
				error(`3つ目は tochu か省く（{tostring(third)}）`, 0)
			end
			local tochu = third == "tochu"
			player:SetAttribute(KogekiHosei.INPUT_ATTRIBUTE, direction)
			player:SetAttribute(KogekiHosei.INPUT_TOCHU_ATTRIBUTE, if tochu then true else nil)
			local x, z = string.format("%.2f", direction.X), string.format("%.2f", direction.Z)
			local kind = if tochu then "段の途中だけ" else "段の始めと途中"
			return `{player.Name} の攻撃の向きの補正の入力を ({x}, {z}) にした（{kind}）`
		end
	)
	DebugCommand.register(
		"ShowHitbox",
		"<true|false> [残す秒数]",
		"攻撃判定の形のデバッグ表示を切り替える",
		function(value, lifetime)
			local on = value == true or value == "true"
			local seconds = if lifetime ~= nil then DebugCommand.toNumber(lifetime, "残す秒数") else nil
			Hitbox.setShowShapes(on, seconds)
			return `攻撃判定の形の表示を{if on then "オン" else "オフ"}にした`
		end
	)

	-- 無双の最終段と C4 の飛び方を、同じ平地で技を出さずに比べる（#108 の PM判断 2026-11-04 21:04。結果は DumpMusouFuttobi）
	DebugCommand.register(
		"ApplyFuttobi",
		"<プレイヤー名> <強さ> [true|false] [半径] [Tekigun|Mikatagun]",
		"プレイヤーから半径（既定 30）の中の軍（既定 Tekigun）の個体（下忍・上忍・首領）へ、攻撃元をプレイヤーの位置にして、"
			.. "強さ（技の Knockback）の吹き飛びを威力 1 で 1 回当てる。true なら無双の最終段（Futtobi）、省くか false なら C4 と同じ普通の吹き飛び",
		function(name, force, futtobi, radius, gun)
			local player = DebugCommand.findPlayer(name)
			local root = getRoot(player)
			if not root then
				return `{player.Name} のキャラクターがいない`
			end
			local hankei = if radius ~= nil then DebugCommand.toNumber(radius, "半径") else 30
			local kind: Gun.Gun = if gun == "Mikatagun" then "Mikatagun" else "Tekigun"
			local hit = {
				reaction = "Knockback" :: Config.Reaction,
				origin = root.Position,
				force = DebugCommand.toNumber(force, "強さ"),
				futtobi = futtobi == true or futtobi == "true",
			}
			local targets = EnemyService.getTargets(kind)
			for _, target in JoninKotaiService.getTargets(kind) do
				table.insert(targets, target)
			end
			local names = {}
			for _, target in targets do
				local at: Vector3 = target.position
				if Vector3.new(at.X - root.Position.X, 0, at.Z - root.Position.Z).Magnitude > hankei then
					continue
				end
				local joninId = JoninKotaiService.idOf(target.ref)
				local landed
				if joninId then
					local amount, _, _, atatta = JoninService.damage(joninId, 1, player, hit, "Sonota:Madoguchi")
					landed = amount > 0 or atatta == true
				else
					landed = EnemyService.damage(target.ref, 1, player, hit)
				end
				if landed then
					table.insert(names, target.ref.Name)
				end
			end
			return `{#names} 体に当てた（{table.concat(names, "、")}）`
		end
	)

	-- 被弾の反応で行動が途切れたら、前進を止め、通常攻撃の段を1段目に戻す
	ActionService.started:Connect(function(player: Player, action: string)
		if ActionService.isReaction(action) then
			combos[player] = Combo.new()
			local root = getRoot(player)
			-- ガードで受け直した硬直では、動いているガードの押し戻しを止めない（同じ瞬間の重複で硬直を始め直しても押し戻しを落とさない。
			-- 2026-11-04 の Studio で移動 0 だった。次の押し戻しは自分で置き換わる。#56）
			if root and not (action == "GuardHit" and Push.isGuardOshi(root)) then
				Push.stop(root)
			end
		end
	end)

	-- 出現し直したら1段目から始める
	local function track(player: Player)
		player.CharacterAdded:Connect(function()
			combos[player] = Combo.new()
		end)
		if player.Character then
			combos[player] = Combo.new()
		end
	end
	Players.PlayerAdded:Connect(track)
	for _, player in Players:GetPlayers() do
		track(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		combos[player] = nil
		meichuOtoJotai[player] = nil
		hibanaJotai[player] = nil
		tegotaeBango[player] = nil
		ougiLogs[player] = nil
		ougiFrom[player] = nil
		counterKekka[player] = nil
	end)
end

return CombatService
