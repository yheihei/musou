--!strict
-- 斬る・蹴る技の手足の軌跡（#49 の PM判断 2026-10-30 15:45 の4「斬撃/蹴りは動きの方向を短い軌跡で」）と、振り抜きの弧と手元の光
-- （#49 の PM判断 2026-10-30 の本人の近接演出要望）。プレイヤー全員（自分とほかの人）のキャラクターで、判定に見た目 Kiseki
-- （Config.luau）が付いた技の間だけ、技の手足（Kiseki.luau）の先に短く細い Trail を引き、手足の先に短く小さい光を出し、判定の時刻に
-- 判定の原点から判定の届く所まで広がる薄い弧を出す（形と予定は Furinuki.luau）。どれも自分の画面だけで（サーバーとほかの
-- クライアントへは複製しない）、判定と命中は変えない。空振りでも出す。
--
-- - サーバーが行動の始めに書くキャラクターの Attribute（Action・ActionStep・ActionDuration・ActionStartedAt）から、サーバーと
--   同じタイムライン（KogekiYotei）で出す間を求め（Kiseki.of）、サーバーの時間軸（GetServerTimeNow − ActionStartedAt）で
--   出し入れする。行動を知るのが遅れたら残りの間だけ出し、出す間を過ぎてから知った技は出さない。行動が変わったらすぐ止める
-- - 帯の両端は根元の部品（HumanoidRootPart）に付けた2つの Attachment で、出している間は Heartbeat ごとに、手足の関節の今の
--   位置（R15 の体は前腕・すねの部品の関節の Attachment の WorldPosition、骨の体は関節の骨の TransformedWorldCFrame）から
--   Kiseki.hashiOf の所へ動かす。骨を Trail の端に直接使える（Bone は Attachment の仲間）かを Studio で確かめていないので、
--   R15 の体と同じ形にした。背面の Studio でも値を確かめられるよう、描画のたびでなく Heartbeat で回す
-- - 関節が見つからない手足（作りの違う体と、読み込みの途中の体）には引かない。次の行動で探し直す。体が替わったら（再出現）、
--   新しい体で作り直す
-- - StreamingEnabled なので、離れたほかの人の体は HumanoidRootPart が読み込まれていないことがある。誰の体を見るかは Heartbeat
--   ごとに見回り、読み込まれたら見始め、読み込みから外れたら片付ける（出現したときの1回だけで探すと、離れた所で出現した人の
--   軌跡・弧・手元の光が、近づいても次に出現するまで出ない。#49・#175）
-- - その体がその技で手足を動かすモーションを流さないとき（Kiseki.ugokuOf。今は R15 の体の手裏剣セットで、酉花など）は、軌跡も
--   弧も手元の光も出さない。手足が止まったままで軌跡では技が見えないので、サーバーが仮の板を出す（#49 の PM判断 2026-10-30
--   17:45 の1。二重に出さない）。
--   引かなかった技は、workspace の Folder の Kiseki（自分の画面にだけある）の Attribute に、回数（Kari）と最後の技（KariWaza）を書く
-- - 手元の光は、手足の先（軌跡の帯の先の端）に置く小さな光る玉で、Furinuki.auraOf の濃さで大きさと透明度を変える。
--   弧は、判定1回ごとに、判定の向き（体の正面を判定の Yaw だけ右へ回した向き）の CFrame で Furinuki.tenOf の点に Attachment を
--   並べ、隣どうしをカメラへ向けた Beam でつなぐ（節）。節ごとに Furinuki.setsuJotaiOf の透明度で出し入れし、払いは端から順に、
--   突きは内から外へ広げる。弧は出している間も体の位置と向きについて行く（判定は体の位置と向きから出る）。
--   出し始める時刻を過ぎてから知った弧は残りだけを出し、消え終わる時刻を過ぎてから知った弧は出さない。行動が変わったら、変わった
--   時刻（新しい ActionStartedAt）より後の判定の弧はすぐ消す（サーバーもその判定を出さない）。前の判定の弧は消え終わるまで残す
-- - 確かめるために、Trail（名前は TRAIL_PREFIX と手足。根元の部品の子）の Attribute に、出した回数（Kaisu）、知るのが遅れて
--   出せなかった回数（Miokuri）、最後の技（Waza。行動と段）、予定の間（Yotei。行動の開始からの秒の「始め-終わり」）、その技を
--   知った時と、最後に出し始めた時と止めた時の行動の開始からの秒（Shitta・Hajime・Owari）を書く。手元の光と弧は workspace の
--   Folder の Kiseki に置き、手元の光（Aura と手足の名前の Part）の Attribute に出した回数（Kaisu）・技（Waza）・出し始めた時と
--   消した時の行動の開始からの秒（Hajime・Owari）を、弧（Furinuki の Folder。消え終わったら消す）の Attribute に技（Waza）・判定の
--   番号（Hit）・判定の時刻（At）・出し始める予定（Yotei）・出した時の行動の開始からの秒（Dashita）・形（Men・Ugoki・Hankei・
--   Kara・Made・Setsu）を書く。Folder の Attribute には、出した弧の数（Ko）・知るのが遅れて出さなかった数（KoMiokuri）・行動が
--   変わって消した数（KoTorikeshi）と、最後の弧の技（KoWaza）・出した時と消え終わった時の行動の開始からの秒（KoDashita・KoOwari）を
--   書く。サーバーへは複製しないので、Studio の execute_luau の Client で読む
-- - 派手な見た目（#49 の PM判断 2026-10-30 23:32。workspace の Attribute KisekiHade が false でないとき。値は Config の Furinuki
--   節の Hade。窓口の SetKisekiHade で切り替え、行動の始めに読む）では、弧を外の柔らかい太い光と明るく細い芯の2層の Beam にし、
--   点ごとの濃さを Beam の Transparency の両端に、太さを Width0・Width1 に入れて、振り抜く先が明るく太く、通った後ろへ細く
--   薄れる尾を引く（Furinuki.hadeTenOf）。節の Beam は両端の点の線の向きへ曲げて円弧に沿わせ（点の Attachment の向きを線の
--   向きにし、CurveSize0・CurveSize1 を Furinuki.obiOf の長さに）、つなぎ目の刻みを出さない。芯の明るさ（Brightness）は判定の
--   時刻に上げる。締めの弧（6段目・C1・C2・C3 の最後の追い打ち）は太く白く明るく紫にし、軌跡（Trail）も締めの技（C3 は締めの
--   弧を出したとき）から白から紫へ長く残す。手元の光は判定の時刻の前後に膨らませる（Furinuki.hadeAuraOf）。
--   false なら今までの見た目のまま描く（軌跡は今までの値に戻す）。Folder の Kiseki の Attribute に、最後に読んだ見た目（Hade）・
--   派手な見た目で出した弧の数（KoHade）・締めの弧の数（KoShime）・弧の Beam の今の数（Obi）と一番多かった数（ObiSaidai）を、
--   弧の Folder の Attribute に見た目（Hade）・締めか（Shime）・外の光と芯の太さ（Haba・Shin）・Beam の数（Obi）・面の回しと
--   倒し（Mawashi・Taoshi）を、軌跡（Trail）の Attribute に今の見た目（Mitame。Mae・Ren・Shime・Kaeshi）を書く
-- - ガードカウンター（#56 の PM判断 2026-10-31 09:24）は、派手な見た目では弧と軌跡と手元の光を返しの役目（金の太い光と白い芯、
--   Config の Furinuki 節の Hade の Yaku の Kaeshi）で描き、返しの判定の前に、体の前の受け止めた所へ受けの集中光（金の暈を縮めて
--   白い芯を膨らませ、判定の時刻から速く消す Neon の玉2つ。Furinuki.ukeOf）を出す。成り立った反撃の行動の間だけで、外れた試行や
--   ガードには出さない。空振りでも出し、当たりの火花はサーバーが出す。Folder の Kiseki の Attribute に、返しの弧の数（KoKaeshi）・
--   受けの集中光を出した数（Uke）・最後の技と出した時の行動の開始からの秒（UkeWaza・UkeDashita）を書く
-- - ガードカウンターの演出の案が閃きの案（GuardCounterEnshutsu の Hirameki。#56 の PM判断 2026-11-10 の作り直し。本人「変な丸い円の
--   光が出るのだけどおかしい」。既定）なら、受けの集中光と手元の光（どちらも光る玉）を出さない。成功を確定した時刻に、受けた手の先の
--   少し前へ斜めの細い線（先の尖った Beam 2本）を一瞬伸ばして消し、少しの火花（細い棒）を散らす（GuardCounterEnshutsu の senOf・
--   chiriOf。手足を動かすモーションの無い体にも出す。知るのが遅れた画面でも、出した時から数えて始めから見せる）。溜めの間は、技の手足の軌跡を細く薄く出し（tameOf）、振り出しの時刻から
--   武器種ごとの返しの見た目（Config の GuardCounter 節の Hirameki の Yaku。弧も同じ値）にする。行動が変わったらすぐ消す。
--   Folder の Kiseki の Attribute に、最後に読んだ演出の案（Enshutsu）、閃きを出した数と知るのが遅れて出さなかった数（Hirameki・
--   HiramekiMiokuri）、最後の技と出した時の秒（HiramekiWaza・HiramekiDashita）、溜めの残光を出した数と時（Tame・TameWaza・
--   TameDashita）、返しの見た目に替えた時（FuriDashita）を書き、閃きの Folder（Hirameki）に出した所（Ichi）・手の先に出せたか（Te）・
--   火花の数（Chiri）を書く。どの案でも、最後のガードカウンターで出した効果の種類と時刻（行動の開始からの秒）を出した順に
--   CounterKiroku に書く（「体の名前: Hirameki@0.03 Tame@0.16 Furi@0.75 Ko@0.97」の形。ほかの案は Uke と Ko）

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Appearance = require(ReplicatedStorage.Shared.Appearance)
local Characters = require(ReplicatedStorage.Shared.Characters)
local Config = require(ReplicatedStorage.Shared.Config)
local Furinuki = require(ReplicatedStorage.Shared.Furinuki)
local GuardCounter = require(ReplicatedStorage.Shared.GuardCounter)
local GuardCounterEnshutsu = require(ReplicatedStorage.Shared.GuardCounterEnshutsu)
local Kiseki = require(ReplicatedStorage.Shared.Kiseki)
local MotionPlayer = require(ReplicatedStorage.Shared.MotionPlayer)

local KisekiController = {}

-- Trail の名前の頭（後ろに手足の名前）と、帯の両端の Attachment の名前の後ろ
local TRAIL_PREFIX = "Kiseki"
local UCHI_SUFFIX = "Uchi"
local SOTO_SUFFIX = "Soto"
-- 確かめる値を書き、手元の光と弧を置く Folder の名前（workspace の子。自分の画面にだけある）
local FOLDER_NAME = "Kiseki"
-- 手元の光の Part の名前の頭（後ろに手足の名前）、弧の Folder の名前、弧の点の Attachment を付ける台の Part の名前
local AURA_PREFIX = "Aura"
local KO_NAME = "Furinuki"
local KO_DAI = "Dai"
-- 軌跡の色・透明度（出た所から消える所へ）・帯の幅の倍率（同じ）・残る秒数・長さの上限と、新しい節を足す最短の動き
-- （スタッド）・光り方。白く細く短くして、敵や予兆を覆わない
local TRAIL_COLOR = ColorSequence.new(Color3.fromRGB(240, 244, 255))
local TRAIL_TRANSPARENCY = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0.3),
	NumberSequenceKeypoint.new(1, 1),
})
local TRAIL_WIDTH = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1),
	NumberSequenceKeypoint.new(1, 0.25),
})
local TRAIL_LIFETIME = 0.15
local TRAIL_MAX_LENGTH = 6
local TRAIL_MIN_LENGTH = 0.05
local TRAIL_LIGHT_EMISSION = 0.5
-- 派手な見た目の軌跡の透明度と帯の幅の倍率（出た所から消える所へ）。出た所は透けずに、尾は細く鋭く消える。
-- 色・残る秒数・明るさは役目ごと（Config の Furinuki 節の Hade の Yaku）。見た目の値で、画面で確かめた値ではない
local TRAIL_HADE_TRANSPARENCY = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0),
	NumberSequenceKeypoint.new(0.35, 0.35),
	NumberSequenceKeypoint.new(1, 1),
})
local TRAIL_HADE_WIDTH = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1),
	NumberSequenceKeypoint.new(1, 0.05),
})
-- 手元の光の大きさの、出始めの割合（満ちると Okisa）
local AURA_CHIISA = 0.6
-- 派手な見た目の弧の、曲げた節の Beam を描く細かさ（Beam の Segments）
local KO_HADE_SEGMENTS = 6

local FURINUKI = Config.Furinuki
local function iroOf(iro: { number }): Color3
	return Color3.fromRGB(iro[1], iro[2], iro[3])
end
local KO_COLOR = ColorSequence.new(iroOf(FURINUKI.Iro))
local AURA_COLOR = iroOf(FURINUKI.Aura.Iro)

-- 軌跡の見た目。name は確かめる値に書く名前（今までの見た目は Mae、派手な見た目は役目の Ren・Shime）
type KisekiMitame = {
	name: string,
	color: ColorSequence,
	transparency: NumberSequence,
	width: NumberSequence,
	lifetime: number,
	lightEmission: number,
	brightness: number,
}

local KISEKI_MAE: KisekiMitame = {
	name = "Mae",
	color = TRAIL_COLOR,
	transparency = TRAIL_TRANSPARENCY,
	width = TRAIL_WIDTH,
	lifetime = TRAIL_LIFETIME,
	lightEmission = TRAIL_LIGHT_EMISSION,
	brightness = 1,
}

-- 派手な見た目の軌跡。出た所は芯の色、尾は外の光の色
local function kisekiHadeOf(name: string, yaku: Config.FurinukiHadeYakuSection): KisekiMitame
	return {
		name = name,
		color = ColorSequence.new(iroOf(yaku.ShinIro), iroOf(yaku.Iro)),
		transparency = TRAIL_HADE_TRANSPARENCY,
		width = TRAIL_HADE_WIDTH,
		lifetime = yaku.Kiseki.Nokori,
		lightEmission = 1,
		brightness = yaku.Kiseki.Akarusa,
	}
end
local KISEKI_REN = kisekiHadeOf("Ren", FURINUKI.Hade.Yaku.Ren)
local KISEKI_SHIME = kisekiHadeOf("Shime", FURINUKI.Hade.Yaku.Shime)
local KISEKI_KAESHI = kisekiHadeOf("Kaeshi", FURINUKI.Hade.Yaku.Kaeshi)

-- 派手な見た目の弧の、役目ごとの外の光と芯の色と、手元の光の色
local KO_HADE_COLOR = {
	Ren = {
		kasa = ColorSequence.new(iroOf(FURINUKI.Hade.Yaku.Ren.Iro)),
		shin = ColorSequence.new(iroOf(FURINUKI.Hade.Yaku.Ren.ShinIro)),
	},
	Shime = {
		kasa = ColorSequence.new(iroOf(FURINUKI.Hade.Yaku.Shime.Iro)),
		shin = ColorSequence.new(iroOf(FURINUKI.Hade.Yaku.Shime.ShinIro)),
	},
	Kaeshi = {
		kasa = ColorSequence.new(iroOf(FURINUKI.Hade.Yaku.Kaeshi.Iro)),
		shin = ColorSequence.new(iroOf(FURINUKI.Hade.Yaku.Kaeshi.ShinIro)),
	},
}
local AURA_HADE_COLOR = {
	Ren = iroOf(FURINUKI.Hade.Yaku.Ren.AuraIro),
	Shime = iroOf(FURINUKI.Hade.Yaku.Shime.AuraIro),
	Kaeshi = iroOf(FURINUKI.Hade.Yaku.Kaeshi.AuraIro),
}
-- 武器種ごとの役目の色の差し替え（Config の Furinuki 節の Hade の BukishuIro。#141）。無い武器種は上の表のまま
type IroSet = {
	kiseki: { [string]: KisekiMitame },
	ko: { [string]: { kasa: ColorSequence, shin: ColorSequence } },
	aura: { [string]: Color3 },
}
local IRO_HYOJUN: IroSet = {
	kiseki = { Ren = KISEKI_REN, Shime = KISEKI_SHIME, Kaeshi = KISEKI_KAESHI },
	ko = KO_HADE_COLOR,
	aura = AURA_HADE_COLOR,
}
local IRO_BUKISHU: { [string]: IroSet } = {}
for bukishu, yakuIro in FURINUKI.Hade.BukishuIro do
	local set: IroSet = { kiseki = {}, ko = {}, aura = {} }
	for name, base in IRO_HYOJUN.kiseki do
		local iro = yakuIro[name]
		local yaku = (FURINUKI.Hade.Yaku :: any)[name] :: Config.FurinukiHadeYakuSection
		set.kiseki[name] = if iro
			then kisekiHadeOf(
				name,
				table.freeze({
					Iro = iro.Iro,
					ShinIro = iro.ShinIro,
					Kiseki = yaku.Kiseki,
				}) :: any
			)
			else base
		set.ko[name] = if iro
			then { kasa = ColorSequence.new(iroOf(iro.Iro)), shin = ColorSequence.new(iroOf(iro.ShinIro)) }
			else IRO_HYOJUN.ko[name]
		set.aura[name] = if iro then iroOf(iro.AuraIro) else IRO_HYOJUN.aura[name]
	end
	IRO_BUKISHU[bukishu] = set
end
-- ガードカウンターの閃きの案（#56）。返しの役目の色を武器種ごとの値（Config の GuardCounter 節の Hirameki の Yaku）に替えた色と、
-- 溜めの間の細い残光の軌跡の見た目（芯の色から外の光の色へ、細く薄く短く）
local HIRAMEKI = Config.GuardCounter.Hirameki
local HIRAMEKI_NAME = "Hirameki"
local IRO_HIRAMEKI: { [string]: IroSet } = {}
local KISEKI_TAME: { [string]: KisekiMitame } = {}
for bukishu, yaku in HIRAMEKI.Yaku do
	local moto = IRO_BUKISHU[bukishu] or IRO_HYOJUN
	local set: IroSet = { kiseki = table.clone(moto.kiseki), ko = table.clone(moto.ko), aura = table.clone(moto.aura) }
	set.kiseki.Kaeshi = kisekiHadeOf(HIRAMEKI_NAME, yaku)
	set.ko.Kaeshi = { kasa = ColorSequence.new(iroOf(yaku.Iro)), shin = ColorSequence.new(iroOf(yaku.ShinIro)) }
	set.aura.Kaeshi = iroOf(yaku.AuraIro)
	IRO_HIRAMEKI[bukishu] = set
	KISEKI_TAME[bukishu] = {
		name = "Tame",
		color = ColorSequence.new(iroOf(yaku.ShinIro), iroOf(yaku.Iro)),
		transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, HIRAMEKI.Tame.Toumei),
			NumberSequenceKeypoint.new(1, 1),
		}),
		width = NumberSequence.new({
			NumberSequenceKeypoint.new(0, HIRAMEKI.Tame.Haba),
			NumberSequenceKeypoint.new(1, 0.05),
		}),
		lifetime = HIRAMEKI.Tame.Nokori,
		lightEmission = 1,
		brightness = HIRAMEKI.Tame.Akarusa,
	}
end
-- 受けの集中光の暈と芯の Part の名前と色
local UKE_KASA = "UkeKasa"
local UKE_SHIN = "UkeShin"
local UKE_KASA_COLOR = iroOf(FURINUKI.Hade.Uke.KasaIro)
local UKE_SHIN_COLOR = iroOf(FURINUKI.Hade.Uke.ShinIro)

-- 手足1つの軌跡。uchi と soto は関節（R15 の体は Attachment、骨の体は Bone）、uchiHashi と sotoHashi は帯の両端
type Te = {
	trail: Trail,
	uchiHashi: Attachment,
	sotoHashi: Attachment,
	uchi: Instance,
	soto: Instance,
	kansetsu: Kiseki.Kansetsu,
	kaisu: number,
	miokuri: number,
	-- 手元の光（初めて出すときに作る）と、出しているか・出した回数
	aura: Part?,
	auraDeteiru: boolean,
	auraKaisu: number,
}

-- 出している成功の合図の閃き（ガードカウンターの閃きの案。#56）。kijun は出した所（向きは体の正面）、ten は線の端・真ん中・端、
-- sen は線の Beam（端から真ん中、真ん中から端）、chiri は火花の棒、hajime は出した時の行動の開始からの秒
type Hirameki = {
	folder: Folder,
	kijun: CFrame,
	hajime: number,
	ten: { Attachment },
	sen: { Beam },
	chiri: { BasePart },
}

-- キャラクター1体。te は手足ごとの軌跡（関節が見つかった手足だけ）。yotei は今の行動の手足と出す間（無ければ出さない）、
-- dashita は今の行動で軌跡を出したか。furinuki は今の行動の弧と手元の光（無ければ出さない）、koZumi は出した（か、遅れて
-- 出さなかった）弧の番号、auraTeashi は手元の光を出す手足、waza は今の行動の技（確かめる値に書く）。hade は今の行動を
-- 派手な見た目で描くか、shime と kaeshi は軌跡を締めと返しの見た目にしたか。ukeKasa と ukeShin は受けの集中光の暈と芯
-- （初めて出すときに作る）、ukeDeteiru は出しているか
type Rig = {
	player: Player,
	character: Model,
	root: BasePart,
	te: { [string]: Te },
	yotei: Kiseki.Yotei?,
	startedAt: number,
	dashita: boolean,
	furinuki: Furinuki.Yotei?,
	koZumi: { [number]: boolean },
	auraTeashi: { Kiseki.Teashi },
	waza: string,
	hade: boolean,
	shime: boolean,
	kaeshi: boolean,
	-- 今の行動のキャラクターの武器種の色
	iro: IroSet,
	ukeKasa: Part?,
	ukeShin: Part?,
	ukeDeteiru: boolean,
	-- ガードカウンターの閃きの案（#56）。hiramekiMado は成功の合図の閃きを出す間（出し終えたら nil）、hiramekiTeashi は閃きを出す
	-- 手足、hirameki は出している閃き。tame は溜めの間の細い残光を出す間、tameMitame はその軌跡の見た目、tameChu は軌跡が今
	-- その見た目か（まだ決めていなければ nil）
	hiramekiMado: GuardCounterEnshutsu.Mado?,
	hiramekiTeashi: Kiseki.Teashi?,
	hirameki: Hirameki?,
	tame: GuardCounterEnshutsu.Mado?,
	tameMitame: KisekiMitame?,
	tameChu: boolean?,
	-- 今の行動がガードカウンターなら、出した効果の種類と時刻を書き足していく文字（CounterKiroku。ほかの行動は nil）
	kiroku: string?,
	connection: RBXScriptConnection,
}

-- 出している弧1つ。startedAt はその弧の行動の ActionStartedAt、n は節の数、ten は節の端の点（n + 1 個）、obi は節の Beam。
-- 派手な見た目の弧だけ、ten と obi は外の光で、shinTen と shin は芯の点と Beam、kasaObi と shinObi は判定の原点から見た帯の線
-- （払いは出したときに決め、突きは nil で広がりに合わせて毎回決める）、kasaHaba と shinHaba は点ごとの太さ、hosen は面の法線
-- （今までの見た目は shinTen と shin が空）
type Yumi = {
	character: Model,
	root: BasePart,
	startedAt: number,
	ko: Furinuki.Ko,
	n: number,
	folder: Folder,
	ten: { Attachment },
	obi: { Beam },
	shinTen: { Attachment },
	shin: { Beam },
	kasaObi: Furinuki.Obi?,
	shinObi: Furinuki.Obi?,
	kasaHaba: { number },
	shinHaba: { number },
	hosen: Vector3,
}

local rigs: { [Model]: Rig } = {}
local yumis: { Yumi } = {}
local container: Folder? = nil
-- 手足を動かすモーションが無くて引かなかった技の数
local kariKaisu = 0
-- 出した弧・知るのが遅れて出さなかった弧・行動が変わって消した弧の数
local koKaisu, koMiokuri, koTorikeshi = 0, 0, 0
-- 派手な見た目で出した弧と、締めの弧と、返しの弧の数。受けの集中光を出した数。弧の Beam の今の数と、一番多かった数
local koHade, koShime, koKaeshi = 0, 0, 0
local ukeKaisu = 0
-- 成功の合図の閃きを出した数と、知るのが遅れて出さなかった数。溜めの間の細い残光を出した数
local hiramekiKaisu, hiramekiMiokuri = 0, 0
local tameKaisu = 0
local obiIma, obiSaidai = 0, 0

-- キャラクターの ID。見た目を当てた後はキャラクターの Attribute に、その前は Player の Attribute にある
local function characterIdOf(character: Model, player: Player): string
	for _, source in { character, player } :: { Instance } do
		local id = source:GetAttribute("CharacterId")
		if type(id) == "string" and Characters.get(id) then
			return id
		end
	end
	return Characters.DEFAULT_ID
end

local function numberAttribute(instance: Instance, name: string): number?
	local value = instance:GetAttribute(name)
	return if type(value) == "number" then value else nil
end

-- 体の関節 joint（R15 の関節の名前）。骨の体は骨、R15 の体は部品 partName の中の Attachment。無ければ nil
local function kansetsuOf(character: Model, boneBody: boolean, partName: string, joint: string): Instance?
	if boneBody then
		local name = Kiseki.boneOf(joint)
		if not name then
			return nil
		end
		for _, descendant in character:GetDescendants() do
			if descendant:IsA("Bone") and descendant.Name == name then
				return descendant
			end
		end
		return nil
	end
	local part = character:FindFirstChild(partName)
	local attachment = part and part:FindFirstChild(Kiseki.r15AttachmentOf(joint))
	return if attachment and attachment:IsA("Attachment") then attachment else nil
end

-- 関節の今の位置。骨は描画するモーションの姿の位置
local function positionOf(joint: Instance): Vector3
	if joint:IsA("Bone") then
		return joint.TransformedWorldCFrame.Position
	end
	return (joint :: Attachment).WorldPosition
end

-- 手足 teashi の軌跡。初めてなら関節を探して作る。関節が見つからなければ nil
local function teOf(rig: Rig, teashi: Kiseki.Teashi): Te?
	local known = rig.te[teashi]
	if known then
		return known
	end
	local kansetsu = Kiseki.KANSETSU[teashi]
	local boneBody = Appearance.isBoneBody(rig.character)
	local uchi = kansetsuOf(rig.character, boneBody, kansetsu.part, kansetsu.uchi)
	local soto = kansetsuOf(rig.character, boneBody, kansetsu.part, kansetsu.soto)
	if not uchi or not soto then
		return nil
	end
	local name = `{TRAIL_PREFIX}{teashi}`
	local uchiHashi = Instance.new("Attachment")
	uchiHashi.Name = name .. UCHI_SUFFIX
	uchiHashi.Parent = rig.root
	local sotoHashi = Instance.new("Attachment")
	sotoHashi.Name = name .. SOTO_SUFFIX
	sotoHashi.Parent = rig.root
	local trail = Instance.new("Trail")
	trail.Name = name
	trail.Attachment0 = uchiHashi
	trail.Attachment1 = sotoHashi
	trail.Color = TRAIL_COLOR
	trail.Transparency = TRAIL_TRANSPARENCY
	trail.WidthScale = TRAIL_WIDTH
	trail.Lifetime = TRAIL_LIFETIME
	trail.MaxLength = TRAIL_MAX_LENGTH
	trail.MinLength = TRAIL_MIN_LENGTH
	trail.LightEmission = TRAIL_LIGHT_EMISSION
	trail.LightInfluence = 0
	trail.FaceCamera = false
	trail.Enabled = false
	trail:SetAttribute("Kaisu", 0)
	trail:SetAttribute("Miokuri", 0)
	trail:SetAttribute("Karada", if boneBody then "Bone" else "R15")
	trail.Parent = rig.root
	local te: Te = {
		trail = trail,
		uchiHashi = uchiHashi,
		sotoHashi = sotoHashi,
		uchi = uchi,
		soto = soto,
		kansetsu = kansetsu,
		kaisu = 0,
		miokuri = 0,
		aura = nil,
		auraDeteiru = false,
		auraKaisu = 0,
	}
	rig.te[teashi] = te
	return te
end

-- 帯の両端を、手足の関節の今の位置へ動かす
local function ugokasu(te: Te)
	local uchi, soto = Kiseki.hashiOf(positionOf(te.uchi), positionOf(te.soto), te.kansetsu)
	te.uchiHashi.WorldPosition = uchi
	te.sotoHashi.WorldPosition = soto
end

-- 出している軌跡を止める（出た分は Lifetime で消える）。keika は止めた時の行動の開始からの秒
local function tomeru(rig: Rig, keika: number)
	for _, te in rig.te do
		if te.trail.Enabled then
			te.trail.Enabled = false
			te.trail:SetAttribute("Owari", keika)
		end
	end
end

-- 軌跡 trail の見た目を mitame にする（出た分にも効く）
local function kisekiWoSoroeru(trail: Trail, mitame: KisekiMitame)
	trail.Color = mitame.color
	trail.Transparency = mitame.transparency
	trail.WidthScale = mitame.width
	trail.Lifetime = mitame.lifetime
	trail.LightEmission = mitame.lightEmission
	trail.Brightness = mitame.brightness
	trail:SetAttribute("Mitame", mitame.name)
end

-- キャラクター rig の今の行動の手足の軌跡の見た目を、今の見た目と役目（kaeshi が真なら返し、shime が真なら締め）にする
local function kisekiNoMitame(rig: Rig, shime: boolean, kaeshi: boolean?)
	rig.shime = shime
	rig.kaeshi = kaeshi == true
	local mitame = if not rig.hade
		then KISEKI_MAE
		elseif kaeshi then rig.iro.kiseki.Kaeshi
		elseif shime then rig.iro.kiseki.Shime
		else rig.iro.kiseki.Ren
	for _, teashi in rig.auraTeashi do
		local te = rig.te[teashi]
		if te then
			kisekiWoSoroeru(te.trail, mitame)
		end
	end
end

-- 確かめる値を書き、手元の光と弧を置く Folder（無ければ作る）
local function folderOf(): Folder
	local folder = container
	if folder and folder.Parent then
		return folder
	end
	local created = Instance.new("Folder")
	created.Name = FOLDER_NAME
	created:SetAttribute("Kari", kariKaisu)
	created:SetAttribute("Ko", koKaisu)
	created:SetAttribute("KoMiokuri", koMiokuri)
	created:SetAttribute("KoTorikeshi", koTorikeshi)
	created:SetAttribute("KoHade", koHade)
	created:SetAttribute("KoShime", koShime)
	created:SetAttribute("KoKaeshi", koKaeshi)
	created:SetAttribute("Uke", ukeKaisu)
	created:SetAttribute("Hirameki", hiramekiKaisu)
	created:SetAttribute("HiramekiMiokuri", hiramekiMiokuri)
	created:SetAttribute("Tame", tameKaisu)
	created:SetAttribute("Obi", obiIma)
	created:SetAttribute("ObiSaidai", obiSaidai)
	created.Parent = workspace
	container = created
	return created
end

-- 見た目だけの部品の決まり（固定し、当たり判定・接触・空間クエリ（カメラの寄りを含む）・影から外す）
local function mitameBuhin(part: BasePart)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
end

-- 手足 te の手元の光（初めてなら作る）
local function auraOf(te: Te, teashi: string): Part
	local known = te.aura
	if known and known.Parent then
		return known
	end
	local part = Instance.new("Part")
	part.Name = `{AURA_PREFIX}{teashi}`
	part.Shape = Enum.PartType.Ball
	part.Material = Enum.Material.Neon
	part.Color = AURA_COLOR
	part.Transparency = 1
	part.Size = Vector3.one * FURINUKI.Aura.Okisa
	mitameBuhin(part)
	part:SetAttribute("Kaisu", te.auraKaisu)
	part.Parent = folderOf()
	te.aura = part
	return part
end

-- 出している手元の光を消す。keika は消した時の行動の開始からの秒
local function auraWoKesu(rig: Rig, keika: number)
	for _, te in rig.te do
		if te.auraDeteiru then
			te.auraDeteiru = false
			local aura = te.aura
			if aura then
				aura.Transparency = 1
				aura:SetAttribute("Owari", keika)
			end
		end
	end
end

-- 受けの集中光の玉（暈か芯。初めてなら作る）
local function ukeTamaOf(rig: Rig, name: string, color: Color3): Part
	local known = if name == UKE_KASA then rig.ukeKasa else rig.ukeShin
	if known and known.Parent then
		return known
	end
	local part = Instance.new("Part")
	part.Name = name
	part.Shape = Enum.PartType.Ball
	part.Material = Enum.Material.Neon
	part.Color = color
	part.Transparency = 1
	mitameBuhin(part)
	part.Parent = folderOf()
	if name == UKE_KASA then
		rig.ukeKasa = part
	else
		rig.ukeShin = part
	end
	return part
end

-- 出している受けの集中光を消す
local function ukeWoKesu(rig: Rig)
	if not rig.ukeDeteiru then
		return
	end
	rig.ukeDeteiru = false
	for _, part in { rig.ukeKasa, rig.ukeShin } do
		if part then
			part.Transparency = 1
		end
	end
end

-- 判定の向きの CFrame。体の位置と、体の正面の水平の向きを判定の Yaw 度だけ右へ回した向き（HitShape.rotate と同じ向き）
local function kijunOf(root: BasePart, yaw: number): CFrame
	local look = root.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	local forward = if flat.Magnitude > 1e-6 then flat.Unit else Vector3.new(0, 0, -1)
	local position = root.Position
	return CFrame.lookAt(position, position + forward) * CFrame.Angles(0, -math.rad(yaw), 0)
end

-- 今のガードカウンターで出した効果の種類 shurui と時刻 keika（行動の開始からの秒）を、Folder の Attribute の CounterKiroku に
-- 書き足す。ガードカウンターでない行動では書かない
local function kirokuSuru(rig: Rig, shurui: string, keika: number)
	local kiroku = rig.kiroku
	if not kiroku then
		return
	end
	kiroku = string.format("%s %s@%.2f", kiroku, shurui, keika)
	rig.kiroku = kiroku
	folderOf():SetAttribute("CounterKiroku", `{rig.character.Name}:{kiroku}`)
end

-- 出している成功の合図の閃きを消す
local function hiramekiWoKesu(rig: Rig)
	local hirameki = rig.hirameki
	if hirameki then
		rig.hirameki = nil
		hirameki.folder:Destroy()
	end
end

-- 成功の合図の閃き（ガードカウンターの閃きの案。#56）を作る。受けた手の先の少し前（手が見つからない体は根元の部品の前）に、
-- 線の点と Beam と火花の棒を置く。keika は出した時の行動の開始からの秒
local function hiramekiWoDasu(rig: Rig, keika: number): Hirameki
	local sen = HIRAMEKI.Sen
	local chiri = HIRAMEKI.Chiri
	local muki = kijunOf(rig.root, 0)
	local ichi = muki:PointToWorldSpace(Vector3.new(0, sen.Takasa, -sen.Mae))
	local teashi = rig.hiramekiTeashi
	local te = if teashi then teOf(rig, teashi) else nil
	if te then
		ugokasu(te)
		ichi = te.sotoHashi.WorldPosition + muki.LookVector * sen.TeMae
	end
	local folder = Instance.new("Folder")
	folder.Name = HIRAMEKI_NAME
	folder:SetAttribute("Waza", `{rig.character.Name} {rig.waza}`)
	folder:SetAttribute("Dashita", keika)
	folder:SetAttribute("Ichi", ichi)
	folder:SetAttribute("Te", te ~= nil)
	folder:SetAttribute("Chiri", chiri.Kazu)
	-- 点の Attachment を付ける台。世界の原点に置き、Attachment の位置をそのまま世界の位置にする
	local dai = Instance.new("Part")
	dai.Name = KO_DAI
	dai.Size = Vector3.one * 0.05
	dai.CFrame = CFrame.identity
	dai.Transparency = 1
	mitameBuhin(dai)
	dai.Parent = folder
	local ten: { Attachment } = {}
	for _ = 1, 3 do
		local attachment = Instance.new("Attachment")
		attachment.Position = ichi
		attachment.Parent = dai
		table.insert(ten, attachment)
	end
	-- 端から真ん中へ太く、真ん中から端へ細くして、両端の尖った線にする
	local senColor = ColorSequence.new(iroOf(sen.Iro))
	local beams: { Beam } = {}
	for index = 1, 2 do
		local beam = Instance.new("Beam")
		beam.Attachment0 = ten[index]
		beam.Attachment1 = ten[index + 1]
		beam.Width0 = if index == 1 then 0 else sen.Haba
		beam.Width1 = if index == 1 then sen.Haba else 0
		beam.Color = senColor
		beam.LightEmission = 1
		beam.LightInfluence = 0
		beam.Brightness = sen.Akarusa
		beam.FaceCamera = true
		beam.Segments = 1
		beam.Enabled = false
		beam.Parent = folder
		table.insert(beams, beam)
	end
	local chiriColor = iroOf(chiri.Iro)
	local bou: { BasePart } = {}
	for _ = 1, chiri.Kazu do
		local part = Instance.new("Part")
		part.Name = "Chiri"
		part.Size = Vector3.new(chiri.Futosa, chiri.Futosa, chiri.Nagasa)
		part.Material = Enum.Material.Neon
		part.Color = chiriColor
		part.Transparency = 1
		part.CFrame = CFrame.new(ichi)
		mitameBuhin(part)
		part.Parent = folder
		table.insert(bou, part)
	end
	local hirameki: Hirameki = {
		folder = folder,
		kijun = muki.Rotation + ichi,
		hajime = keika,
		ten = ten,
		sen = beams,
		chiri = bou,
	}
	rig.hirameki = hirameki
	local kiseki = folderOf()
	folder.Parent = kiseki
	hiramekiKaisu += 1
	kiseki:SetAttribute("Hirameki", hiramekiKaisu)
	kiseki:SetAttribute("HiramekiWaza", `{rig.character.Name} {rig.waza}`)
	kiseki:SetAttribute("HiramekiDashita", keika)
	kirokuSuru(rig, HIRAMEKI_NAME, keika)
	return hirameki
end

-- 成功の合図の閃きを、出し始められる間 mado の中で出し、出した時から伸ばして消し、火花を散らす。keika は行動の開始からの秒。
-- 出した時から数えるので、成功の確定を知るのが遅れた画面でも始めから見える。mado を過ぎてから知った閃きは出さずに数える
local function hiramekiWoSusumeru(rig: Rig, mado: GuardCounterEnshutsu.Mado, keika: number)
	local hirameki = rig.hirameki
	if not hirameki then
		if keika < mado.from then
			return
		end
		if keika >= mado.to then
			hiramekiMiokuri += 1
			folderOf():SetAttribute("HiramekiMiokuri", hiramekiMiokuri)
			rig.hiramekiMado = nil
			return
		end
		hirameki = hiramekiWoDasu(rig, keika)
	end
	local t = keika - hirameki.hajime
	if t >= GuardCounterEnshutsu.hiramekiNagasaOf() then
		hiramekiWoKesu(rig)
		rig.hiramekiMado = nil
		return
	end
	local sen = HIRAMEKI.Sen
	local kijun = hirameki.kijun
	local nagasa, koi = GuardCounterEnshutsu.senOf(t)
	local hashi = GuardCounterEnshutsu.senMukiOf() * (nagasa / 2)
	hirameki.ten[1].WorldPosition = kijun:PointToWorldSpace(-hashi)
	hirameki.ten[3].WorldPosition = kijun:PointToWorldSpace(hashi)
	-- 消えるにつれて細くする
	local haba = sen.Haba * (0.4 + 0.6 * koi)
	local toumei = NumberSequence.new(1 - (1 - sen.Toumei) * koi)
	hirameki.sen[1].Width1 = haba
	hirameki.sen[2].Width0 = haba
	for _, beam in hirameki.sen do
		beam.Transparency = toumei
		beam.Enabled = koi > 0
	end
	for index, part in hirameki.chiri do
		local ichi, muki, chiriKoi = GuardCounterEnshutsu.chiriOf(index, t)
		if ichi and muki then
			local position = kijun:PointToWorldSpace(ichi)
			part.CFrame = CFrame.lookAt(position, position + kijun:VectorToWorldSpace(muki))
			part.Transparency = 1 - chiriKoi
		else
			part.Transparency = 1
		end
	end
end

-- ガードカウンターの閃きの案（#56）の軌跡を、溜めの間の細い残光（chu が真）か、振り出しからの返しの見た目にする。
-- keika は替えた時の行動の開始からの秒
local function tameNoMitame(rig: Rig, chu: boolean, keika: number)
	local folder = folderOf()
	local mitame = rig.tameMitame
	if chu and mitame then
		for _, teashi in rig.auraTeashi do
			local te = rig.te[teashi]
			if te then
				kisekiWoSoroeru(te.trail, mitame)
			end
		end
		tameKaisu += 1
		folder:SetAttribute("Tame", tameKaisu)
		folder:SetAttribute("TameWaza", `{rig.character.Name} {rig.waza}`)
		folder:SetAttribute("TameDashita", keika)
		kirokuSuru(rig, "Tame", keika)
	else
		kisekiNoMitame(rig, rig.shime, rig.kaeshi)
		folder:SetAttribute("FuriDashita", keika)
		kirokuSuru(rig, "Furi", keika)
	end
end

-- 派手な見た目の弧の点 ten を、判定の原点から見た帯の線 obi の所へ、線の向きを Attachment の向き（X の軸）にして置く。
-- kijun は判定の向きの CFrame、hosen は世界の向きの面の法線（線の向きに直交する）
local function tenWoOku(ten: { Attachment }, obi: Furinuki.Obi, kijun: CFrame, hosen: Vector3)
	for index, attachment in ten do
		local position = kijun:PointToWorldSpace(obi.ten[index])
		local sessen = kijun:VectorToWorldSpace(obi.sessen[index])
		attachment.CFrame = CFrame.fromMatrix(position, sessen, hosen)
	end
end

-- 派手な見た目の弧 yumi の点を体について動かし、節の濃さ・太さ・曲がり・芯の明るさを変える。keika は行動の開始からの秒
local function hadeYumiWoUgokasu(yumi: Yumi, keika: number)
	local ko = yumi.ko
	local katachi = ko.katachi
	local n = yumi.n
	local kijun = kijunOf(yumi.root, ko.yaw)
	local hosen = kijun:VectorToWorldSpace(yumi.hosen)
	local kasaObi = yumi.kasaObi
	local shinObi = yumi.shinObi
	if not kasaObi or not shinObi then
		-- 突きは広がりに合わせて決め直す
		local scale = Furinuki.scaleOf(ko, keika)
		kasaObi = Furinuki.obiOf(katachi, "Kasa", n, scale)
		shinObi = Furinuki.obiOf(katachi, "Shin", n, scale)
	end
	tenWoOku(yumi.ten, kasaObi, kijun, hosen)
	tenWoOku(yumi.shinTen, shinObi, kijun, hosen)
	local hade = FURINUKI.Hade
	local yaku = Furinuki.koYakuOf(ko)
	-- 点ごとの濃さと太さ。まだ届いていない点は振り抜く先と同じ（届いた点から先の節を、届く前に描き終える）
	local sakiKoi, sakiFutosa = Furinuki.tsutsumiOf(ko, keika)
	local koi: { number } = table.create(n + 1, 0)
	local futosa: { number } = table.create(n + 1, 0)
	local todoita: { boolean } = table.create(n + 1, false)
	for v = 0, n do
		local a, w = Furinuki.hadeTenOf(ko, v, n, keika)
		if a then
			koi[v + 1], futosa[v + 1], todoita[v + 1] = a, w, true
		else
			koi[v + 1], futosa[v + 1] = sakiKoi, sakiFutosa
		end
	end
	local akarusa = Furinuki.akarusaOf(ko, keika)
	for i = 1, n do
		local kasa, shin = yumi.obi[i], yumi.shin[i]
		local a0, a1 = koi[i], koi[i + 1]
		if not todoita[i] or (a0 <= 0 and a1 <= 0) then
			kasa.Enabled = false
			shin.Enabled = false
			continue
		end
		local w0, w1 = futosa[i], futosa[i + 1]
		kasa.Width0 = yumi.kasaHaba[i] * w0
		kasa.Width1 = yumi.kasaHaba[i + 1] * w1
		kasa.CurveSize0 = kasaObi.kyoku[i]
		kasa.CurveSize1 = kasaObi.kyoku[i]
		kasa.Transparency = NumberSequence.new(1 - (1 - yaku.Toumei) * a0, 1 - (1 - yaku.Toumei) * a1)
		kasa.Enabled = true
		local s0, s1 = a0 ^ hade.ShinKiekata, a1 ^ hade.ShinKiekata
		shin.Width0 = yumi.shinHaba[i] * w0
		shin.Width1 = yumi.shinHaba[i + 1] * w1
		shin.CurveSize0 = shinObi.kyoku[i]
		shin.CurveSize1 = shinObi.kyoku[i]
		shin.Transparency = NumberSequence.new(1 - (1 - yaku.ShinToumei) * s0, 1 - (1 - yaku.ShinToumei) * s1)
		shin.Brightness = akarusa
		shin.Enabled = true
	end
end

-- 弧 yumi の点を体について動かし、節を出し入れする。消え終わったか体が無くなったら false
local function yumiWoUgokasu(yumi: Yumi, now: number): boolean
	local keika = now - yumi.startedAt
	local ko = yumi.ko
	if keika >= Furinuki.owariOf(ko) or yumi.root.Parent == nil then
		return false
	end
	if ko.hade then
		hadeYumiWoUgokasu(yumi, keika)
		return true
	end
	local kijun = kijunOf(yumi.root, ko.yaw)
	-- 突きは全部の節が同じ半径の倍率なので、1つ目の節の倍率で点を置く（払いは 1）
	local _, scale = Furinuki.setsuJotaiOf(ko, 1, yumi.n, keika)
	for index, ten in yumi.ten do
		ten.WorldPosition = kijun:PointToWorldSpace(Furinuki.tenOf(ko.katachi, (index - 1) / yumi.n, scale))
	end
	for index, obi in yumi.obi do
		local toumei = Furinuki.setsuJotaiOf(ko, index, yumi.n, keika)
		if toumei then
			obi.Transparency = NumberSequence.new(toumei)
			obi.Enabled = true
		else
			obi.Enabled = false
		end
	end
	return true
end

-- キャラクター rig の今の行動の弧 ko（bango 番目）を出す。keika は出した時の行動の開始からの秒
local function yumiWoDasu(rig: Rig, ko: Furinuki.Ko, bango: number, keika: number)
	local katachi = ko.katachi
	local n = Furinuki.setsuOf(katachi)
	local folder = Instance.new("Folder")
	folder.Name = KO_NAME
	folder:SetAttribute("Waza", `{rig.character.Name} {rig.waza}`)
	folder:SetAttribute("Hit", ko.hit)
	folder:SetAttribute("At", ko.at)
	folder:SetAttribute("Yotei", ko.hajime)
	folder:SetAttribute("Dashita", keika)
	folder:SetAttribute("Men", katachi.men)
	folder:SetAttribute("Ugoki", katachi.ugoki)
	folder:SetAttribute("Hankei", katachi.hankei)
	folder:SetAttribute("Kara", katachi.kara)
	folder:SetAttribute("Made", katachi.made)
	folder:SetAttribute("Setsu", n)
	folder:SetAttribute("Hade", ko.hade == true)
	-- 点の Attachment を付ける台。世界の原点に置き、Attachment の位置をそのまま世界の位置にする
	local dai = Instance.new("Part")
	dai.Name = KO_DAI
	dai.Size = Vector3.one * 0.05
	dai.CFrame = CFrame.identity
	dai.Transparency = 1
	mitameBuhin(dai)
	dai.Parent = folder
	local function tenWoTsukuru(): { Attachment }
		local list: { Attachment } = {}
		for _ = 1, n + 1 do
			local attachment = Instance.new("Attachment")
			attachment.Parent = dai
			table.insert(list, attachment)
		end
		return list
	end
	local ten = tenWoTsukuru()
	local obi: { Beam } = {}
	local shinTen: { Attachment } = {}
	local shin: { Beam } = {}
	local kasaHaba: { number } = {}
	local shinHaba: { number } = {}
	local kasaObi: Furinuki.Obi? = nil
	local shinObi: Furinuki.Obi? = nil
	if ko.hade then
		-- 外の光と芯の2層。曲げた節を、点の線の向きの Attachment の間に張る
		local iro = if ko.kaeshi then rig.iro.ko.Kaeshi elseif ko.shime then rig.iro.ko.Shime else rig.iro.ko.Ren
		shinTen = tenWoTsukuru()
		for v = 0, n do
			table.insert(kasaHaba, Furinuki.habaOf(katachi, v / n))
			table.insert(shinHaba, Furinuki.shinHabaOf(katachi, v / n))
		end
		local function obiWoTsukuru(hashi: { Attachment }, color: ColorSequence): { Beam }
			local list: { Beam } = {}
			for i = 1, n do
				local beam = Instance.new("Beam")
				beam.Attachment0 = hashi[i]
				beam.Attachment1 = hashi[i + 1]
				beam.Color = color
				beam.LightEmission = 1
				beam.LightInfluence = 0
				beam.FaceCamera = true
				beam.Segments = KO_HADE_SEGMENTS
				beam.Enabled = false
				beam.Parent = folder
				table.insert(list, beam)
			end
			return list
		end
		obi = obiWoTsukuru(ten, iro.kasa)
		shin = obiWoTsukuru(shinTen, iro.shin)
		if katachi.ugoki ~= "Tsuki" then
			kasaObi = Furinuki.obiOf(katachi, "Kasa", n, 1)
			shinObi = Furinuki.obiOf(katachi, "Shin", n, 1)
		end
		folder:SetAttribute("Shime", ko.shime == true)
		folder:SetAttribute("Kaeshi", ko.kaeshi == true)
		folder:SetAttribute("Haba", katachi.haba)
		folder:SetAttribute("Shin", katachi.shin)
		folder:SetAttribute("Mawashi", katachi.mawashi)
		folder:SetAttribute("Taoshi", katachi.taoshi)
		-- 役目の値を差し替えた弧か（ガードカウンターの閃きの案の武器種ごとの値。#56）
		folder:SetAttribute("YakuKae", ko.yaku ~= nil)
	else
		for i = 1, n do
			local beam = Instance.new("Beam")
			beam.Attachment0 = ten[i]
			beam.Attachment1 = ten[i + 1]
			beam.Width0 = Furinuki.habaOf(katachi, (i - 1) / n)
			beam.Width1 = Furinuki.habaOf(katachi, i / n)
			beam.Color = KO_COLOR
			beam.LightEmission = FURINUKI.Hikari
			beam.LightInfluence = 0
			beam.FaceCamera = true
			beam.Segments = 1
			beam.Enabled = false
			beam.Parent = folder
			table.insert(obi, beam)
		end
	end
	folder:SetAttribute("Obi", #obi + #shin)
	local yumi: Yumi = {
		character = rig.character,
		root = rig.root,
		startedAt = rig.startedAt,
		ko = ko,
		n = n,
		folder = folder,
		ten = ten,
		obi = obi,
		shinTen = shinTen,
		shin = shin,
		kasaObi = kasaObi,
		shinObi = shinObi,
		kasaHaba = kasaHaba,
		shinHaba = shinHaba,
		hosen = Furinuki.hosenOf(katachi),
	}
	-- 点を置いてから見せる（原点から線を引かない）
	yumiWoUgokasu(yumi, rig.startedAt + keika)
	local kiseki = folderOf()
	folder.Parent = kiseki
	table.insert(yumis, yumi)
	koKaisu += 1
	kiseki:SetAttribute("KoWaza", `{rig.character.Name} {rig.waza} {bango}`)
	kiseki:SetAttribute("KoDashita", keika)
	kiseki:SetAttribute("Ko", koKaisu)
	if ko.hade then
		koHade += 1
		kiseki:SetAttribute("KoHade", koHade)
		if ko.shime then
			koShime += 1
			kiseki:SetAttribute("KoShime", koShime)
		end
		if ko.kaeshi then
			koKaeshi += 1
			kiseki:SetAttribute("KoKaeshi", koKaeshi)
		end
	end
	kirokuSuru(rig, "Ko", keika)
end

-- 行動が変わったとき、キャラクター character の弧のうち、変わった時刻 kawatta（サーバーの時刻）より後の判定の弧を消す
local function yumiWoTorikesu(character: Model, kawatta: number)
	local index = 1
	while index <= #yumis do
		local yumi = yumis[index]
		if yumi.character == character and yumi.startedAt + yumi.ko.at > kawatta then
			yumi.folder:Destroy()
			table.remove(yumis, index)
			koTorikeshi += 1
			folderOf():SetAttribute("KoTorikeshi", koTorikeshi)
		else
			index += 1
		end
	end
end

-- 行動が変わったら、前の行動の軌跡・手元の光と、変わった後の判定の弧を止め、今の行動で軌跡を引く手足と出す間、弧と手元の光の
-- 予定を読み直す
local function yominaosu(rig: Rig)
	local character = rig.character
	local now = workspace:GetServerTimeNow()
	tomeru(rig, now - rig.startedAt)
	auraWoKesu(rig, now - rig.startedAt)
	ukeWoKesu(rig)
	hiramekiWoKesu(rig)
	yumiWoTorikesu(character, numberAttribute(character, "ActionStartedAt") or now)
	rig.yotei = nil
	rig.furinuki = nil
	rig.hiramekiMado = nil
	rig.hiramekiTeashi = nil
	rig.tame = nil
	rig.tameMitame = nil
	rig.tameChu = nil
	rig.kiroku = nil
	local action = character:GetAttribute("Action")
	local startedAt = numberAttribute(character, "ActionStartedAt")
	if type(action) ~= "string" or not startedAt then
		return
	end
	local step = numberAttribute(character, "ActionStep")
	local characterId = characterIdOf(character, rig.player)
	local definition = Characters.get(characterId)
	rig.iro = definition and definition.bukishu and IRO_BUKISHU[definition.bukishu] or IRO_HYOJUN
	local yotei = Kiseki.of(characterId, action, step, numberAttribute(character, "ActionDuration"))
	if not yotei then
		return
	end
	local waza = if step then `{action}{step}` else action
	-- ガードカウンターの演出の案（#56。窓口の SetGuardCounterEnshutsu）は行動の始めに読む。閃きの案の成功の合図の閃きは、手足を
	-- 動かすモーションの無い体にも出す
	local counter = action == GuardCounter.ACTION
	local enshutsu = GuardCounterEnshutsu.of(workspace:GetAttribute(GuardCounterEnshutsu.ATTRIBUTE))
	if counter then
		folderOf():SetAttribute("Enshutsu", enshutsu)
		rig.startedAt = startedAt
		rig.waza = waza
		rig.kiroku = ""
		rig.hiramekiMado = GuardCounterEnshutsu.hiramekiMadoOf(enshutsu)
		rig.hiramekiTeashi = yotei.teashi[1]
	end
	-- 手足を動かすモーションの無い体は、サーバーが仮の板を出すので、軌跡も弧も手元の光も出さない
	if not Kiseki.ugokuOf(MotionPlayer.tests(), characterId, action, step, Appearance.motionBodyOf(character)) then
		kariKaisu += 1
		local folder = folderOf()
		folder:SetAttribute("KariWaza", `{character.Name} {waza}`)
		folder:SetAttribute("Kari", kariKaisu)
		return
	end
	-- 見た目は行動の始めに読む（行動の途中で切り替えても、その行動は始めの見た目のまま）
	local hade = Furinuki.hadeOf(workspace:GetAttribute(Furinuki.HADE_ATTRIBUTE))
	folderOf():SetAttribute("Hade", hade)
	-- 閃きの案のガードカウンターは、溜めの間から軌跡を細く薄く出し（出す間を前へ延ばす）、返しの色を武器種ごとの色にする
	local duration = numberAttribute(character, "ActionDuration")
	local tame = if counter then GuardCounterEnshutsu.tameOf(enshutsu, duration) else nil
	local bukishu = definition and definition.bukishu
	if tame then
		yotei = { teashi = yotei.teashi, mado = { from = math.min(tame.from, yotei.mado.from), to = yotei.mado.to } }
		rig.tame = tame
		rig.tameMitame = if bukishu then KISEKI_TAME[bukishu] else nil
		rig.iro = bukishu and IRO_HIRAMEKI[bukishu] or rig.iro
	end
	rig.yotei = yotei
	rig.startedAt = startedAt
	rig.dashita = false
	rig.hade = hade
	rig.furinuki = Furinuki.of(characterId, action, step, duration, hade, enshutsu)
	rig.koZumi = {}
	rig.auraTeashi = yotei.teashi
	rig.waza = waza
	local mado = string.format("%.3f-%.3f", yotei.mado.from, yotei.mado.to)
	local shitta = workspace:GetServerTimeNow() - startedAt
	for _, teashi in yotei.teashi do
		local te = teOf(rig, teashi)
		if te then
			te.trail:SetAttribute("Waza", waza)
			te.trail:SetAttribute("Yotei", mado)
			te.trail:SetAttribute("Shitta", shitta)
		end
	end
	-- 軌跡は最初の弧の役目の見た目から（C3 は締めの弧を出したときに締めへ替える）
	local furinuki = rig.furinuki
	local saisho = if furinuki then furinuki.ko[1] else nil
	kisekiNoMitame(rig, saisho ~= nil and saisho.shime == true, saisho ~= nil and saisho.kaeshi == true)
end

-- 出す間を過ぎてから知った（一度も出せなかった）技を数える
local function miokuru(rig: Rig, yotei: Kiseki.Yotei)
	for _, teashi in yotei.teashi do
		local te = rig.te[teashi]
		if te then
			te.miokuri += 1
			te.trail:SetAttribute("Miokuri", te.miokuri)
		end
	end
end

local function hazusu(character: Model)
	local rig = rigs[character]
	if rig then
		rig.connection:Disconnect()
		rigs[character] = nil
		-- 読み込みから外れた根元の部品は、同じ部品のまま戻ることがある。軌跡と両端を残すと、見直したときに二重に付く
		for _, te in rig.te do
			te.trail:Destroy()
			te.uchiHashi:Destroy()
			te.sotoHashi:Destroy()
			if te.aura then
				te.aura:Destroy()
			end
		end
		for _, part in { rig.ukeKasa, rig.ukeShin } do
			if part then
				part:Destroy()
			end
		end
		hiramekiWoKesu(rig)
	end
end

-- 体 character を見始める。HumanoidRootPart が読み込まれていなければ何もしない（読み込まれるまで mawaru が毎回呼ぶ）
local function miHajimeru(player: Player, character: Model)
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") or character.Parent == nil then
		return
	end
	local rig: Rig = {
		player = player,
		character = character,
		root = root,
		te = {},
		yotei = nil,
		startedAt = 0,
		dashita = false,
		furinuki = nil,
		koZumi = {},
		auraTeashi = {},
		waza = "",
		hade = true,
		shime = false,
		kaeshi = false,
		iro = IRO_HYOJUN,
		ukeKasa = nil,
		ukeShin = nil,
		ukeDeteiru = false,
		hiramekiMado = nil,
		hiramekiTeashi = nil,
		hirameki = nil,
		tame = nil,
		tameMitame = nil,
		tameChu = nil,
		kiroku = nil,
		-- 待機に戻ったとき（Action が nil になったとき）も ActionStartedAt は変わる
		connection = character:GetAttributeChangedSignal("ActionStartedAt"):Connect(function()
			local current = rigs[character]
			if current then
				yominaosu(current)
			end
		end),
	}
	rigs[character] = rig
	yominaosu(rig)
end

-- 出す間の軌跡を出し入れし、出している軌跡の両端を手足へ動かす。keika は行動の開始からの秒
local function kisekiWoSusumeru(rig: Rig, yotei: Kiseki.Yotei, keika: number)
	if keika > yotei.mado.to then
		tomeru(rig, keika)
		if not rig.dashita then
			miokuru(rig, yotei)
		end
		rig.yotei = nil
		return
	end
	if keika < yotei.mado.from then
		return
	end
	-- ガードカウンターの閃きの案は、振り出しの時刻まで細い残光、そこから返しの見た目
	local tame = rig.tame
	if tame then
		local chu = keika < tame.to
		if chu ~= rig.tameChu then
			rig.tameChu = chu
			tameNoMitame(rig, chu, keika)
		end
	end
	for _, teashi in yotei.teashi do
		local te = rig.te[teashi]
		if not te then
			continue
		end
		ugokasu(te)
		rig.dashita = true
		local trail = te.trail
		if not trail.Enabled then
			-- 前に出した所から線を引かないよう、消してから出す
			trail:Clear()
			trail.Enabled = true
			te.kaisu += 1
			trail:SetAttribute("Kaisu", te.kaisu)
			trail:SetAttribute("Hajime", keika)
			trail:SetAttribute("Owari", nil)
		end
	end
end

-- 受けの集中光を、体の前の受け止めた所へ動かして大きさと濃さを変える。keika は行動の開始からの秒
local function ukeWoSusumeru(rig: Rig, uke: Furinuki.UkeMado, keika: number)
	local kasa, kasaKoi, shin, shinKoi = Furinuki.ukeOf(uke, keika)
	if shinKoi <= 0 and kasaKoi <= 0 then
		ukeWoKesu(rig)
		return
	end
	local section = FURINUKI.Hade.Uke
	local cframe = kijunOf(rig.root, 0) * CFrame.new(0, section.Takasa, -section.Mae)
	local kasaTama = ukeTamaOf(rig, UKE_KASA, UKE_KASA_COLOR)
	local shinTama = ukeTamaOf(rig, UKE_SHIN, UKE_SHIN_COLOR)
	kasaTama.CFrame = cframe
	kasaTama.Size = Vector3.one * math.max(kasa, 0.05)
	kasaTama.Transparency = 1 - (1 - section.KasaToumei) * kasaKoi
	shinTama.CFrame = cframe
	shinTama.Size = Vector3.one * math.max(shin, 0.05)
	shinTama.Transparency = 1 - (1 - section.ShinToumei) * shinKoi
	if not rig.ukeDeteiru then
		rig.ukeDeteiru = true
		ukeKaisu += 1
		local folder = folderOf()
		folder:SetAttribute("Uke", ukeKaisu)
		folder:SetAttribute("UkeWaza", `{rig.character.Name} {rig.waza}`)
		folder:SetAttribute("UkeDashita", keika)
		kirokuSuru(rig, "Uke", keika)
	end
end

-- 手元の光を手足の先へ動かして濃さを変え、出し始める時刻になった弧を出す。光が消えて弧を全部出したら、この行動の分は終わり
local function furinukiWoSusumeru(rig: Rig, furinuki: Furinuki.Yotei, keika: number)
	local koi, yama, auraShime, auraKaeshi = Furinuki.auraOf(furinuki.aura, keika), 0, false, false
	if furinuki.hade then
		koi, yama, auraShime, auraKaeshi = Furinuki.hadeAuraOf(furinuki, keika)
	end
	-- ガードカウンターの閃きの案は、手元の光（光る玉）を出さない
	if furinuki.auraNashi then
		koi = 0
	end
	for _, teashi in rig.auraTeashi do
		local te = rig.te[teashi]
		if not te then
			continue
		end
		if koi > 0 then
			ugokasu(te)
			local aura = auraOf(te, teashi)
			aura.CFrame = CFrame.new(te.sotoHashi.WorldPosition)
			if furinuki.hade then
				-- 満ちた後は抑え、判定の時刻の前後に膨らませて濃くする
				local hadeAura = FURINUKI.Hade.Aura
				local fukurami = Furinuki.yakuOf(auraShime, auraKaeshi).AuraFukurami
				local toumei = hadeAura.Toumei + (hadeAura.YamaToumei - hadeAura.Toumei) * yama
				aura.Color = if auraKaeshi
					then rig.iro.aura.Kaeshi
					elseif auraShime then rig.iro.aura.Shime
					else rig.iro.aura.Ren
				aura.Size = Vector3.one
					* (hadeAura.Okisa * (AURA_CHIISA + (1 - AURA_CHIISA) * koi) * (1 + fukurami * yama))
				aura.Transparency = 1 - (1 - toumei) * koi
			else
				aura.Color = AURA_COLOR
				aura.Size = Vector3.one * (FURINUKI.Aura.Okisa * (AURA_CHIISA + (1 - AURA_CHIISA) * koi))
				aura.Transparency = 1 - (1 - FURINUKI.Aura.Toumei) * koi
			end
			if not te.auraDeteiru then
				te.auraDeteiru = true
				te.auraKaisu += 1
				aura:SetAttribute("Kaisu", te.auraKaisu)
				aura:SetAttribute("Waza", rig.waza)
				aura:SetAttribute("Hajime", keika)
				aura:SetAttribute("Owari", nil)
			end
		elseif te.auraDeteiru then
			te.auraDeteiru = false
			local aura = te.aura
			if aura then
				aura.Transparency = 1
				aura:SetAttribute("Owari", keika)
			end
		end
	end
	local machi = false
	for bango, ko in furinuki.ko do
		if rig.koZumi[bango] then
			continue
		end
		if keika >= Furinuki.owariOf(ko) then
			-- 消え終わる時刻を過ぎてから知った弧は出さない
			rig.koZumi[bango] = true
			koMiokuri += 1
			folderOf():SetAttribute("KoMiokuri", koMiokuri)
		elseif keika >= ko.hajime then
			rig.koZumi[bango] = true
			yumiWoDasu(rig, ko, bango, keika)
			if ko.shime and not rig.shime then
				kisekiNoMitame(rig, true)
			end
		else
			machi = true
		end
	end
	local uke = furinuki.uke
	if uke then
		ukeWoSusumeru(rig, uke, keika)
	end
	if not machi and keika > furinuki.aura.to and (not uke or keika >= uke.to) then
		auraWoKesu(rig, keika)
		ukeWoKesu(rig)
		rig.furinuki = nil
	end
end

local function mawaru()
	local now = workspace:GetServerTimeNow()
	for _, player in Players:GetPlayers() do
		local character = player.Character
		if character and not rigs[character] then
			miHajimeru(player, character)
		end
	end
	for character, rig in rigs do
		-- 体が消えたか、根元の部品が読み込みから外れた
		if character.Parent == nil or rig.root.Parent ~= character then
			hazusu(character)
			continue
		end
		local keika = now - rig.startedAt
		local hiramekiMado = rig.hiramekiMado
		if hiramekiMado then
			hiramekiWoSusumeru(rig, hiramekiMado, keika)
		end
		local yotei = rig.yotei
		if yotei then
			kisekiWoSusumeru(rig, yotei, keika)
		end
		local furinuki = rig.furinuki
		if furinuki then
			furinukiWoSusumeru(rig, furinuki, keika)
		end
	end
	local index = 1
	local obiKazu = 0
	while index <= #yumis do
		local yumi = yumis[index]
		if yumiWoUgokasu(yumi, now) then
			obiKazu += #yumi.obi + #yumi.shin
			index += 1
		else
			folderOf():SetAttribute("KoOwari", now - yumi.startedAt)
			yumi.folder:Destroy()
			table.remove(yumis, index)
		end
	end
	-- 弧の Beam の今の数と、一番多かった数
	if obiKazu ~= obiIma then
		obiIma = obiKazu
		folderOf():SetAttribute("Obi", obiIma)
	end
	if obiKazu > obiSaidai then
		obiSaidai = obiKazu
		folderOf():SetAttribute("ObiSaidai", obiSaidai)
	end
end

function KisekiController.start()
	folderOf()
	-- 誰の体を見るかは mawaru が毎回見回る（CharacterAdded では拾わない。離れた人の体は後から読み込まれる）
	RunService.Heartbeat:Connect(mawaru)
end

return KisekiController
