--!strict
-- モーションの一覧。待機と移動は Roblox 公式の Ninja アニメーションパッケージを使い、
-- 攻撃・ガード・被弾・奥義のモーションは武器種ごとに、下忍のモーションは下忍の項目に置く。
-- ID が 0 の項目はまだモーションが無く、再生しない。Roblox の API は使わない。
--
-- - 待機と移動は、仮の見た目の HumanoidDescription に入れて当てる（Appearance.luau）。
--   アバターの読み込みを止めているので、アバターのモーションの設定には左右されない
-- - 行動のモーションは、クライアントの MotionController が行動の Attribute を見て、行動の長さに合わせた速さで再生する
-- - 上忍と首領の型（Config.luau の Kata 節）は、武器種の行動のモーションを型ごとに行動と段で引いて流用する（forKata）。
--   武器種の決まっていない NPC は KATA_BUKISHU の武器種から引く。骨の体でキャラクターごとの型（BoneKata。#143 のハヤテの素手）が
--   あれば、その項目と区間を先に使う（ownKataOf）。サーバーの JoninKotaiService が個体に再生する
-- - ガードカウンター（行動 GuardCounter。#56）は、武器種ごとの専用の項目（GuardCounter）を持つ。骨の体は受け・溜め・返し・復帰を
--   公開済みのクリップの区間の列で流す（BoneCounterRenzoku。区切りは GuardCounterJikan の案の時間割。#56 の PM判断 2026-11-09）
-- - 下忍のモーションは、サーバーの EnemyService が下忍の個体に再生する（#88）。待機と移動は体の速さで選び（geninLocomotionOf）、
--   被弾の反応は反応（Hanno）の状態から引く（geninReactionOf）
-- - 攻撃判定のタイミングと移動量は Config.luau に置く。モーションを差し替えても判定は変わらない
-- - 攻撃・ガード・被弾・奥義と下忍の攻撃・被弾の反応のモーションの取得元（Meshy のモーションライブラリのクリップと区間）は
--   MeshySources に置く（#67・#68・#120・#121・#88）。窓口の DumpMotions で、公開するクリップと項目ごとの ID を確かめる
-- - クリップは切らずに丸ごと公開し、項目の区間だけを流す（segmentOf）。流すのは MotionPlayer.luau で、
--   MotionController・JoninKotaiService・EnemyService が使う
-- - 武器種の行動と奥義の ID は、流す体（Body）ごとに分ける（#16 の PM判断 2026-10-29 17:45）。R15 の体は Bukishu・Ougi
--   （縮尺を掛けた写し）、骨の体は BoneBukishu・BoneOugi（縮尺を掛けない元クリップの写し）から引き、0 の項目はもう一方の体の
--   ID に代えない。体の決め方は Appearance.motionBodyOf、選ぶのは chooseAction・chooseKata（MotionController と
--   JoninKotaiService が使う）

local Characters = require("./Characters")
local GuardCounterEnshutsu = require("./GuardCounterEnshutsu")
local GuardCounterJikan = require("./GuardCounterJikan")

-- 待機と移動。HumanoidDescription の *Animation に入れるカタログのアセット ID
export type Locomotion = {
	Idle: number,
	Walk: number,
	Run: number,
	Jump: number,
	Fall: number,
	Climb: number,
	Swim: number,
}

-- 武器種1つぶんの行動のモーション（アニメーションのアセット ID）
export type BukishuMotions = {
	-- 通常攻撃の1〜6段
	Attack: { number },
	-- チャージ攻撃の C1〜C6
	ChargeKogeki: { number },
	Guard: number,
	GuardHit: number,
	-- ガードカウンターの専用のモーション（窓口の差し替えの基準と読み込みの先回り。骨の体は BoneCounterRenzoku の列で流す）
	GuardCounter: number,
	KinkyuKaihi: number,
	Flinch: number,
	Down: number,
	GetUp: number,
}

-- 上忍と首領の型で流用する、武器種の行動のモーションの項目（行動と、通常攻撃とチャージ攻撃の段）
export type KataMotion = {
	action: string,
	step: number?,
}

-- 上忍か首領の骨の体の型のモーションを、キャラクターごとに替える項目（BoneKata）。id は公開済みの ID、source はその区間と打つコマ
export type OwnKata = {
	id: number,
	source: MeshySource,
}

-- 下忍のモーション（アニメーションのアセット ID）
export type GeninMotions = {
	-- 待機と移動。くり返し流す
	Idle: number,
	Run: number,
	-- 攻撃
	Attack: number,
	-- 被弾の反応。のけぞり・吹き飛び・打ち上げ・ダウン・起き上がり
	Flinch: number,
	Knockback: number,
	Launch: number,
	Down: number,
	GetUp: number,
}

-- 下忍のモーションを重ねる優先度（Enum.AnimationPriority の名前）
export type GeninPriority = "Idle" | "Movement" | "Action" | "Action2"

-- 下忍の待機と移動のモーションの流し方。体の速さで選ぶ・待機にする・流さない
export type GeninLocomotionMode = "Speed" | "Idle" | "None"

-- Meshy のモーションライブラリのクリップ。表の鍵は Meshy の番号（action_id、0〜696）。length はクリップの長さ（秒）
export type MeshyClip = {
	name: string,
	length: number,
}

-- 腰（Hips）の移動の抜き方。公開するクリップを作るときに当てる（検証用のプレースの MeshyRig.stripRoot と同じ）。
-- xz は水平の移動、all は移動をすべて、pose は移動と回転を抜く。ゲームが動かす向き（前進・回避・吹き飛び・落下）の
-- 腰の移動を抜き、見た目と判定をそろえる（#67・#68・#120・#121・#88）
export type Strip = "xz" | "all" | "pose"

-- 項目に使う Meshy のクリップの番号と、行動に合う区間（クリップの頭からの秒）と、腰の移動の抜き方。
-- utsu は打つ・斬る・蹴る・手を離すコマ（クリップの頭からの秒）を早い順に並べたもの。i 番目のコマが、技の i 番目の判定の
-- 時刻（同じ時刻の判定はまとめる。KogekiYotei.timesOf）に来るよう、区間を判定の時刻で区切って流す（segmentOf の折れ線。
-- #49 の PM判断 2026-10-30 15:45。判定の時刻と入力の応答は変えず、準備・打つ所・戻りの区切りごとに流す速さを変える）。
-- 判定の数より少なくてよく、残りの判定は最後の打つコマから to までの区切りの中に来る。
-- kamae は振りかぶり切ったコマで、そこから最初の打つコマまでを等速で振る（予備動作の長い型で、準備だけを引き伸ばす。#108）。
-- zan は振り抜き切ったコマで、最後の打つコマからそこまでを等速で振り抜き、残りを残りの時間で戻す（#108）。
-- hari は構えに入ったコマで、kamae と一緒に書く。最初の判定の時刻の TSUKU の割合でそこへ早く着き、kamae まではゆっくり張りつめる
-- （チャージの溜め。溜めの姿がクリップの中にある、両手で柄を握る武器で使う）
export type MeshySource = {
	clip: number,
	from: number,
	to: number,
	strip: Strip,
	utsu: { number }?,
	kamae: number?,
	hari: number?,
	zan: number?,
}

-- 奥義を区間の列で流す1区間（Motions.BoneOugiRenzoku）
export type RenzokuKoma = {
	source: MeshySource,
	hajime: number,
	owari: number,
	utsuAt: { number }?,
	-- この区間へ重ねて移る秒数。省くと MotionController の RENZOKU_FADE
	fade: number?,
}

-- 武器種1つぶんの取得元（BukishuMotions と同じ項目）
export type BukishuSources = {
	Attack: { MeshySource },
	ChargeKogeki: { MeshySource },
	Guard: MeshySource,
	GuardHit: MeshySource,
	GuardCounter: MeshySource,
	KinkyuKaihi: MeshySource,
	Flinch: MeshySource,
	Down: MeshySource,
	GetUp: MeshySource,
}

export type MeshySourceSection = {
	Bukishu: { [string]: BukishuSources },
	-- 奥義の ID（Motions.Ougi と同じ）ごと
	Ougi: { [string]: MeshySource },
	-- 下忍の項目（待機と移動を除く）ごと
	Genin: { [string]: MeshySource },
}

-- 取得元の項目1つ。group は武器種（Shuriken・Katana・Zanbato）か Ougi か Genin、item は行動・奥義・下忍の項目の名前、
-- step は通常攻撃とチャージ攻撃の段。id は今入っている R15 の体の Roblox のアニメーション ID（0 はまだ公開していない）、
-- boneId は骨の体の ID（下忍の項目は骨の体で流さないので nil）
export type MeshySlot = {
	group: string,
	item: string,
	step: number?,
	source: MeshySource,
	id: number,
	boneId: number?,
}

-- モーションを流す体の種類（#16 の PM判断 2026-10-29 17:45）。R15 は標準の R15 の体（下忍の個体と、今の仮の見た目の
-- 操作キャラクター・上忍・首領）、Bone は骨の体（Meshy 製のモデルの骨のまま流す体。#139 の刃）。
-- Meshy のクリップは、R15 の体には取り込み縮尺を掛けた写しを、骨の体には縮尺を掛けない元クリップの写しを流す（どちらも腰の
-- 移動は strip のとおり抜く。下の MeshySources の経路）。
-- 骨の体に写しを流すと移動が2回縮み、R15 の体に元クリップを流すと床の下へ沈むので、項目の ID を体ごとに分ける
export type Body = "R15" | "Bone"

-- 区間の折れ線の節。行動の時刻 at（行動の開始からの秒）に、クリップの clip（クリップの頭からの秒）が来る
export type Knot = {
	at: number,
	clip: number,
}

-- 区間で流すときの、流し始めの位置（start）と止める位置（stop。どちらもクリップの頭からの秒）と、その間を流す速さ（speed）。
-- whole はクリップを頭から終わりまで丸ごと流すとき。
-- knots は打つコマを判定の時刻に合わせる折れ線の節（頭の (0, start) と終わりの (行動の長さ, stop) を含む）。あれば節の間ごとに
-- 速さを変えて流し（segmentPiece）、speed は区間全体の平均になる。nil は区間全体を speed の等速で流す
export type Segment = {
	start: number,
	stop: number,
	speed: number,
	whole: boolean,
	knots: { Knot }?,
}

-- 窓口の SetMotion で差し替えた行動のモーション1つ。id は公開済みのアニメーション ID、content は一時 ID
-- （KeyframeSequenceProvider:RegisterKeyframeSequence が返す文字列。あれば id より先に使う。#139）。
-- from と to があればその区間を流し、無ければ丸ごと流す
export type MotionTest = {
	id: number,
	content: string?,
	from: number?,
	to: number?,
	utsu: { number }?,
}

local Motions = {}

-- Ninja アニメーションパッケージ（バンドル 75）のカタログのアセット ID
Motions.Locomotion = {
	Idle = 658832408,
	Walk = 658831143,
	Run = 658830056,
	Jump = 658832070,
	Fall = 658831500,
	Climb = 658833139,
	Swim = 658832807,
} :: Locomotion

-- Locomotion のアセットに入っているアニメーションの ID。再生中のモーションを確かめるときに使う
Motions.LocomotionAnimations = {
	Idle = { 10921155160, 10921155867 },
	Walk = { 10921162768 },
	Run = { 10921157929 },
	Jump = { 10921160088 },
	Fall = { 10921159222 },
	Climb = { 10921154678 },
	Swim = { 10921161002, 10922757002 },
} :: { [string]: { number } }

-- 項目がどれも 0 の武器種のモーション
local function emptyBukishu(): BukishuMotions
	return {
		Attack = { 0, 0, 0, 0, 0, 0 },
		ChargeKogeki = { 0, 0, 0, 0, 0, 0 },
		Guard = 0,
		GuardHit = 0,
		GuardCounter = 0,
		KinkyuKaihi = 0,
		Flinch = 0,
		Down = 0,
		GetUp = 0,
	}
end

-- 武器種ごとの行動のモーション。モーションセット（手裏剣セット・刀セット・斬馬刀セット）にあたる。
-- R15 の体で流す ID（Meshy のクリップなら、取り込み縮尺を掛けた写しを公開した ID）を入れる
Motions.Bukishu = {
	Shuriken = emptyBukishu(),
	Katana = emptyBukishu(),
	Doku = emptyBukishu(),
	Zanbato = emptyBukishu(),
	Makimono = emptyBukishu(),
	Gofu = emptyBukishu(),
	Efude = emptyBukishu(),
	Taikyoku = emptyBukishu(),
} :: { [string]: BukishuMotions }

-- 奥義のモーション。キャラクター定義の ougi（忍術の英名）ごとに置く。R15 の体で流す ID を入れる
Motions.Ougi = {
	Katon = 0,
	PoisonShuriken = 0,
	MutoDori = 0,
	Kinton = 0,
	Hyakutoso = 0,
	KyubiNoHomura = 0,
	DoshokuSaie = 0,
	RiriKuchiyose = 0,
} :: { [string]: number }

-- 骨の体で流す、武器種ごとの行動のモーションと奥義のモーション（項目は Bukishu・Ougi と同じ）。
-- クリップ編集で読み込んだ元クリップの写しを丸ごと公開した ID を入れる。写しは縮尺を掛けず、腰の移動だけを MeshySources の
-- strip のとおり MeshyRig.stripRoot で抜いたもの。0 の項目は骨の体では流さず、R15 の体の ID に代えない
-- （#16 の PM判断 2026-10-29 17:45）。刃の手裏剣セットと火遁は 2026-10-30 に本人のアカウントで公開した（#139。
-- 名前は Jin_Bone_idNNN_…。kensho/meshy-rig/README.md）。刀セットと奥義の 17 本は 2026-11-01 に公開した（#141）。同じクリップの項目には同じ ID を入れる。
-- 骨はどの体も同じ名前の 24 本なので、公開した写しは石舟斎と金鬼の骨の体にもそのまま流せる。刀セットと斬馬刀セットの ID は、
-- 取得元の行のクリップから MeshySources の後で引く（boneMotionsOf。行と ID を食い違わせない）
Motions.BoneBukishu = {
	Shuriken = {
		Attack = {
			90499071884960, -- id219
			129623564187308, -- id240
			78255828474738, -- id393
			102184450908120, -- id216
			81932335635513, -- id133
			87894644651004, -- id397
		},
		ChargeKogeki = {
			77113267913567, -- id206
			101161871524901, -- id218
			72988271987070, -- id422
			97281595401092, -- id127
			119621813074345, -- id238
			121482684551763, -- id200
		},
		Guard = 83282513615268, -- id138
		GuardHit = 78867051143299, -- id140
		GuardCounter = 121482684551763, -- id200（C6 と同じクリップの写し）
		KinkyuKaihi = 131749452150575, -- id384
		Flinch = 85903419247934, -- id179
		Down = 113638869551575, -- id190
		GetUp = 107799197551386, -- id003
	},
} :: { [string]: BukishuMotions }

-- 酉花の毒の武器種（#141 の PM判断 2026-11-01 16:07）。公開済みの手裏剣セットの写しを、腕で振り撒く並びに組み替えたもの。
-- 区間は MeshySources.Bukishu.Doku。新しいクリップを公開できたら差し替える
do
	local s = Motions.BoneBukishu.Shuriken
	Motions.BoneBukishu.Doku = {
		Attack = {
			s.Attack[2], -- id240
			s.Attack[5], -- id133
			s.Attack[1], -- id219
			s.Attack[2], -- id240
			95026332545386, -- id132（火遁と同じ写し）
			s.ChargeKogeki[5], -- id238
		},
		ChargeKogeki = {
			s.Attack[4], -- id216
			s.ChargeKogeki[3], -- id422
			s.Attack[6], -- id397
			s.Attack[3], -- id393
			s.KinkyuKaihi, -- id384
			s.ChargeKogeki[4], -- id127
		},
		Guard = s.Guard,
		GuardHit = s.GuardHit,
		GuardCounter = s.Attack[5], -- id133（返しの横の払い。#56 の PM判断 2026-11-09）
		KinkyuKaihi = s.KinkyuKaihi,
		Flinch = s.Flinch,
		Down = s.Down,
		GetUp = s.GetUp,
	}
	-- 巻物（於兎。#596）・護符（宇迦。#597）・絵筆（ネム。#600）・太極拳（シャオラン。#601）の武器種。通常攻撃・チャージ攻撃・奥義は公開したクリップを使わず、骨の動きの表
	-- （Ugoki.actionClipOf）を UgokiController が流す。ガード・返し・回避・反応だけ、公開済みの写しを使う
	-- （シャオランのガード・返しの出だし・のけぞりは骨の動きの表が先）
	for _, bukishu in { "Makimono", "Gofu", "Efude", "Taikyoku" } do
		Motions.BoneBukishu[bukishu] = {
			Attack = { 0, 0, 0, 0, 0, 0 },
			ChargeKogeki = { 0, 0, 0, 0, 0, 0 },
			Guard = s.Guard,
			GuardHit = s.GuardHit,
			GuardCounter = s.Attack[5], -- id133
			KinkyuKaihi = s.KinkyuKaihi,
			Flinch = s.Flinch,
			Down = s.Down,
			GetUp = s.GetUp,
		}
	end
end

Motions.BoneOugi = {
	Katon = 95026332545386, -- id132
	PoisonShuriken = 99317155113461, -- id091
	MutoDori = 134314220315585, -- 石舟斎の C5（下の BoneOugiRenzoku で流す。窓口の差し替えの基準）
	Kinton = 79297112154727, -- id125
	Hyakutoso = 0, -- 骨の動きの表（Ugoki.actionClipOf）で流す（#596）
	KyubiNoHomura = 0, -- 同じ（#597）
	DoshokuSaie = 0, -- 同じ（#600）
	RiriKuchiyose = 0, -- 骨の動きの表で流す（#601）
} :: { [string]: number }

-- 骨の体の写しを公開したクリップの ID（Meshy の番号ごと。2026-10-30 に公開した 20 本で、BoneBukishu.Shuriken と BoneOugi.Katon の
-- 値と同じ）。どれも水平の移動だけを抜いた写し。
-- 2026-11-01 に公開した刀セットと奥義の 17 本も入れた（#141。取得元の行は docs/adr/0007 の本来の表）
Motions.BoneClips = {
	[3] = 107799197551386,
	[4] = 110459143936476,
	[91] = 99317155113461,
	[97] = 128056119888542,
	[99] = 138845170170243,
	[102] = 105851122617297,
	[105] = 121561380941731,
	[125] = 79297112154727,
	[127] = 97281595401092,
	[128] = 99038457614314,
	[132] = 95026332545386,
	[133] = 81932335635513,
	[138] = 83282513615268,
	[140] = 78867051143299,
	[148] = 96295102912754,
	[149] = 98553658907080,
	[157] = 98116576823376,
	[178] = 70508506815853,
	[179] = 85903419247934,
	[189] = 104677605943963,
	[190] = 113638869551575,
	[200] = 121482684551763,
	[202] = 87109319566535,
	[206] = 77113267913567,
	[216] = 102184450908120,
	[218] = 101161871524901,
	[219] = 90499071884960,
	[221] = 80293612350358,
	[238] = 119621813074345,
	[240] = 129623564187308,
	[241] = 97783311569653,
	[242] = 97672653537279,
	[384] = 131749452150575,
	[393] = 78255828474738,
	[397] = 87894644651004,
	[422] = 72988271987070,
	-- 手で作ったクリップ（#141。2026-11-01 に公開。1100 番台が石舟斎、1200 番台が金鬼）
	[1101] = 139036239939845,
	[1102] = 111451948360880,
	[1103] = 105532858601156,
	[1104] = 72267428554899,
	[1105] = 78196942583681,
	[1106] = 76563147869783,
	[1111] = 91360557619509,
	[1112] = 105301040746563,
	[1113] = 135154310185237,
	[1114] = 104320347676785,
	[1115] = 134314220315585,
	[1116] = 78010687152437,
	[1122] = 135809123009038,
	[1123] = 120529021891888,
	[1124] = 73151336963666,
	[1126] = 90142510056369,
	[1201] = 137597136292728,
	[1202] = 106889529065254,
	[1203] = 99089046047369,
	[1204] = 83820729917310,
	[1205] = 95919043417513,
	[1206] = 138611379998123,
	[1211] = 139695003487858,
	[1212] = 80202491440386,
	[1213] = 93697681142501,
	[1214] = 109677459986773,
	[1215] = 137227846439654,
	[1216] = 89821211087403,
	[1222] = 70764623911751,
	[1223] = 81824066225329,
	[1224] = 101516295147975,
	[1225] = 127725607548384,
	[1227] = 89029046536007,
	[1228] = 116270039547729,
} :: { [number]: number }

-- 体の並び（窓口と検証で体を確かめるときに使う）
Motions.BODIES = { "R15", "Bone" } :: { Body }

-- 体 body（省くと R15）の武器種の行動のモーションの一覧と、奥義のモーションの一覧
local function bukishuListOf(body: Body?): { [string]: BukishuMotions }
	return if body == "Bone" then Motions.BoneBukishu else Motions.Bukishu
end

local function ougiListOf(body: Body?): { [string]: number }
	return if body == "Bone" then Motions.BoneOugi else Motions.Ougi
end

-- 上忍と首領の型のモーション。型 ID（Config.luau の Kata 節）ごとに、流用する武器種の行動の項目を置く。
-- 行の終わりは、試験用の上忍と首領が使う刀セットの技
Motions.Kata = {
	Kesagiri = { action = "Attack", step = 1 }, -- 刀セットは正面打ち
	Renzan = { action = "ChargeKogeki", step = 5 }, -- 乱れ斬りの後に斬り払う
	Senpu = { action = "ChargeKogeki", step = 4 }, -- 回転斬り
	Shurikenuchi = { action = "Attack", step = 3 }, -- 胴（手裏剣セットは手裏剣を投げる段）
	Daichiwari = { action = "ChargeKogeki", step = 6 }, -- 大上段から斬り下ろす
	Shogekiha = { action = "ChargeKogeki", step = 1 }, -- 溜めてから飛び込んで斬る
} :: { [string]: KataMotion }

-- 武器種の決まっていない NPC（試験用の上忍と首領など）が、型のモーションを引く武器種
Motions.KATA_BUKISHU = "Katana"

-- 行動 action と段 step のモーションを引く、武器種の行動の項目。ガードカウンターは専用の項目（段は無い）。ほかはそのまま
local function itemOf(action: string, step: number?): (string, number?)
	-- 気絶はのけぞりのモーションを、行動の長さまで伸ばしてゆっくり流す（#108）
	if action == "Kizetsu" then
		return "Flinch", nil
	end
	-- ガードを割られた隙（#402）も、専用のモーションができるまで、のけぞりのモーションを行動の長さまで伸ばして流す
	if action == "GuardWare" then
		return "Flinch", nil
	end
	if action == "GuardCounter" then
		return "GuardCounter", nil
	end
	return action, step
end

-- 下忍の共通のモーション（#88）。ID が 0 の項目は再生しない。
-- - 待機と移動は Ninja アニメーションパッケージのアニメーション（LocomotionAnimations）を使う。持ち主が Roblox なので、
--   どの体験でも再生できる。待機は Locomotion_Ninja_Idle（見回す IdleAlt は混ぜない）
-- - 移動は Locomotion_Ninja_Walk でなく Locomotion_Ninja_Run にする。下忍の歩く速さ（Config.luau の Genin 節の WalkSpeed、
--   12 スタッド/秒）はプレイヤー（22〜26）の半分ほどで、歩きには速く、走りには遅い。斬り込んでくる下忍には走る姿が
--   合うので走りにし、歩く速さに合わせて遅めに流す（Config.luau の GeninMotion 節の RunSpeed との比）
-- - 攻撃と被弾の反応は、下忍の体が骨の体なので Motions.BoneGenin で流す。下の 6 項目は R15 の体の下忍（型紙が組めなかったときと
--   窓口の R15 の体）だけが使い、0 なので流さない。R15 用の写し（Pose の移動に刃の取り込み縮尺 1/34 を掛けたもの）の公開は
--   待たず、受け入れは今の骨の体で行う（#88 の PM判断 2026-11-07 07:30）
Motions.Genin = {
	Idle = 10921155160,
	Run = 10921157929,
	Attack = 0,
	Flinch = 0,
	Knockback = 0,
	Launch = 0,
	Down = 0,
	GetUp = 0,
} :: GeninMotions

-- 骨の体の下忍（#142）で流す、攻撃と被弾の反応のモーション（項目は Motions.Genin と同じ。待機と移動は Motions.Genin のまま）。
-- 下忍の項目のクリップのうち、刃の骨の体の写しを公開してあるもの（BoneBukishu.Shuriken）を入れる。骨の体はどれも刃と同じ
-- 名前の 24 本の骨なので（4クランの下忍も同じ。2026-11-01 に GLB で照合）、そのまま流せる。区間は BoneGeninSources。
-- R15 の写しは無いので、R15 の体の下忍は今までどおり流さない
-- - 攻撃は id219（区間は BoneGeninSources）、のけぞりは id179（区間は BoneGeninSources）、起き上がりは id003（取得元と同じ区間。公開した写しは
--   腰の水平の移動だけを抜いたもの）
-- - 吹き飛び（id182）・打ち上げ（id7）の骨の体の写しは無い。倒れている間（id189）の写しは公開済み（Taore）だが腰の回転が入っていて、
--   Hanno が体ごと横に倒すのと二重に倒れるので Down には使わない（#88 2026-11-02）。骨の体は何も流さないと両腕を水平に
--   広げた Meshy のリグの基本の姿になり、飛んでいる間も倒れている間もその姿だった（2026-11-01 の Studio）ので、
--   のけぞりの id179 で代える。飛んでいる間は頭から流し、倒れている間は終わりの姿（反り返って腕を胸の前に曲げた姿）で止める
Motions.BoneGenin = {
	Attack = Motions.BoneBukishu.Shuriken.Attack[1],
	Flinch = Motions.BoneBukishu.Shuriken.Flinch,
	Knockback = Motions.BoneBukishu.Shuriken.Flinch,
	Launch = Motions.BoneBukishu.Shuriken.Flinch,
	Down = Motions.BoneBukishu.Shuriken.Flinch,
	GetUp = Motions.BoneBukishu.Shuriken.GetUp,
	-- 倒された体を倒す（刀セットのダウンの公開済みの写し）。生きてダウンする体は今までどおり Down
	Taore = Motions.BoneClips[189],
	TaoreChakuchi = Motions.BoneClips[189],
} :: { [string]: number }

-- 兵の組のモーション（#403。下忍の共通のモーション Motions.Genin の横に足す組。今は鉄砲の組だけ）。飛び道具の欄のある部隊の
-- 下忍の個体が、撃てる間、持ち場で隊の合図（狙う・斉射・込め直し）に合わせて流す。どの組を使うかは部隊のデータ（飛び道具の
-- 種類の行の Kumi。Config.luau の Tobidogu 節）で選び、欄の無い部隊は Motions.Genin だけで今までどおり動く（HeiKumi.luau）。
-- 値は項目ごとの公開済みのアニメーション ID。0 の項目は、公開なしの骨の表（HeiKumi<組>.luau。Ugoki と同じ作り方の仮の動き）を
-- 流す。骨の表とクリップのどちらを流すかは、ここの 1 か所で決まる（Meshy のクリップを取って公開したら、ID を書くだけで
-- その項目が差し替わる。体は下忍の骨の体。流すのは HeiKumiController）。ID のクリップは、項目の姿の秒に合わせて位置を進める
-- - Kamae: 持ち場の構え（くり返す） - Nerai: 狙う（終わりの姿で止まる） - Utsu: 撃つ - Komenaoshi: 込め直し
Motions.HeiKumi = {
	Teppo = {
		Kamae = 0,
		Nerai = 0,
		Utsu = 0,
		Komenaoshi = 0,
	},
} :: { [string]: { [string]: number } }

-- 下忍のモーションの項目の並び（Motions.Genin の項目と同じ。窓口で項目を確かめて並べるときに使う）
Motions.GENIN_ITEMS = { "Idle", "Run", "Attack", "Flinch", "Knockback", "Launch", "Down", "GetUp" } :: { string }

-- 下忍のモーションの項目ごとの優先度。待機と移動（Idle・Movement）の上に攻撃（Action）を重ね、
-- 被弾の反応は攻撃より上（Action2）にする（プレイヤーの行動のモーションと同じ順）
local GENIN_PRIORITIES: { [string]: GeninPriority } = {
	Idle = "Idle",
	Run = "Movement",
	Attack = "Action",
	Flinch = "Action2",
	Knockback = "Action2",
	Launch = "Action2",
	Down = "Action2",
	GetUp = "Action2",
	Taore = "Action2",
	TaoreChakuchi = "Action2",
}

-- 使う Meshy のモーションライブラリのクリップ。名前と長さは、fal の rigging/multi-animation の応答の GLB から読んだ値（2026-10-13）
Motions.MeshyClips = {
	[3] = { name = "Arise", length = 1.867 },
	[7] = { name = "BeHit_FlyUp", length = 1.533 },
	[91] = { name = "Double_Blade_Spin", length = 5.7 },
	[125] = { name = "Charged_Spell_Cast", length = 2.7 },
	[127] = { name = "Charged_Ground_Slam", length = 3.033 },
	[132] = { name = "mage_soell_cast_3", length = 3.367 },
	[133] = { name = "mage_soell_cast_4", length = 2.233 },
	[138] = { name = "Block1", length = 3.5 },
	[140] = { name = "Block3", length = 1.533 },
	[157] = { name = "Stand_Dodge_1", length = 1.3 },
	[178] = { name = "Hit_Reaction", length = 1.667 },
	[179] = { name = "Hit_Reaction_1", length = 1.233 },
	[182] = { name = "Shot_and_Blown_Back", length = 2.7 },
	[189] = { name = "dying_backwards", length = 2.233 },
	[190] = { name = "Knock_Down_1", length = 3.3 },
	[200] = { name = "Punch_Combo_1", length = 2.233 },
	[206] = { name = "Spartan_Kick", length = 1.433 },
	[216] = { name = "Lunge_Spin_Kick", length = 1.667 },
	[218] = { name = "Step_in_High_Kick", length = 1.333 },
	[219] = { name = "Right_Hand_Sword_Slash", length = 1.533 },
	[238] = { name = "Axe_Spin_Attack", length = 2.533 },
	[240] = { name = "Thrust_Slash", length = 3.033 },
	[384] = { name = "Quick_Step_and_Spin_Dodge", length = 1.2 },
	[393] = { name = "baseball_pitching", length = 4 },
	[397] = { name = "360_Power_Spin_Jump", length = 3.067 },
	[422] = { name = "Rising_Flying_Kick", length = 1.533 },
	[1101] = { name = "Sekishusai_A1", length = 0.5 },
	[1102] = { name = "Sekishusai_A2", length = 0.48 },
	[1103] = { name = "Sekishusai_A3", length = 0.5 },
	[1104] = { name = "Sekishusai_A4", length = 0.54 },
	[1105] = { name = "Sekishusai_A5", length = 0.56 },
	[1106] = { name = "Sekishusai_A6", length = 0.94 },
	[1111] = { name = "Sekishusai_C1", length = 0.93 },
	[1112] = { name = "Sekishusai_C2", length = 0.88 },
	[1113] = { name = "Sekishusai_C3", length = 1.3 },
	[1114] = { name = "Sekishusai_C4", length = 0.94 },
	[1115] = { name = "Sekishusai_C5", length = 1.4 },
	[1116] = { name = "Sekishusai_C6", length = 1.32 },
	[1122] = { name = "Sekishusai_Guard", length = 1.2 },
	[1123] = { name = "Sekishusai_GuardHit", length = 0.6 },
	[1201] = { name = "KanaOni_A1", length = 1.05 },
	[1202] = { name = "KanaOni_A2", length = 0.875 },
	[1203] = { name = "KanaOni_A3", length = 1.1 },
	[1204] = { name = "KanaOni_A4", length = 0.9 },
	[1205] = { name = "KanaOni_A5", length = 1 },
	[1206] = { name = "KanaOni_A6", length = 1.6 },
	[1211] = { name = "KanaOni_C1", length = 1.4 },
	[1212] = { name = "KanaOni_C2", length = 1.3125 },
	[1213] = { name = "KanaOni_C3", length = 1.7 },
	[1214] = { name = "KanaOni_C4", length = 1.375 },
	[1215] = { name = "KanaOni_C5", length = 1.85 },
	[1216] = { name = "KanaOni_C6", length = 2 },
	[1222] = { name = "KanaOni_Guard", length = 1.2 },
	[1223] = { name = "KanaOni_GuardHit", length = 0.75 },
	[1224] = { name = "KanaOni_GC", length = 0.4375 },
} :: { [number]: MeshyClip }

-- 抜き方の並び（窓口と検証で抜き方を確かめるときに使う）
Motions.STRIPS = { "xz", "all", "pose" } :: { Strip }

-- strip を省くと xz（水平の移動だけを抜く）
local function meshy(clip: number, from: number, to: number, strip: Strip?, utsu: { number }?): MeshySource
	return { clip = clip, from = from, to = to, strip = strip or "xz", utsu = utsu }
end

-- 手で作ったクリップの項目（#141）。丸ごと流す。腰の水平の動きは小さく作ってあり、公開するときも抜かない。clip は 1100 番台が石舟斎、1200 番台が金鬼
local function ugoki(clip: number, length: number, utsu: { number }?): MeshySource
	return { clip = clip, from = 0, to = length, strip = "xz", utsu = utsu }
end

-- 手で作ったクリップの、溜めのあるチャージ攻撃（hari・kamae・utsu の順に進む）
local function tameUgoki(clip: number, length: number, utsu: { number }, hari: number, kamae: number): MeshySource
	return { clip = clip, from = 0, to = length, strip = "xz", utsu = utsu, hari = hari, kamae = kamae }
end

-- 項目ごとの取得元（Meshy のクリップと区間）。区間は Meshy のプレビューを見て決めた目安で、公開したモーションを Studio で見て詰める。
-- - クリップは fal で刃のモデルにリグを入れて付けた。Meshy のリグの動きを R15 で流す経路は、#16 の PM判断（2026-10-29 15:45）で
--   案 A を暫定の経路にした。クリップ編集で読み込んだクリップ（元クリップ）は残し、R15 の体（下忍の個体と、今の仮の見た目の
--   操作キャラクター・上忍・首領）で流すものだけ、写しの Pose の移動に、そのクリップを読み込んだモデルの取り込み縮尺
--   （刃は Model.Scale 0.0294、1/34）を掛けて公開する（検証用のプレースの MeshyRig.scaleMoves。腰の移動は、縮尺を掛けた写しから strip のとおり抜く）。
--   縮尺はモデルごとで、全部を一律 1/34 にはしない。刃自身（骨の体。#139）は縮尺を掛けず（刃が流すと縮尺が掛かる）、元クリップの
--   写しの腰の移動だけを strip のとおり MeshyRig.stripRoot で抜いて公開する（2026-10-30。最初のコマにそろえると体が根元からずれた）。
--   刃を縮めずに取り込み直す案 B と、全クリップの作り直しは既定にしない。写しにも合成した骨と同じ程度の差（最大約 46 度）が
--   残るので、完全に同じ動きとは扱わず、R15 で使う動作に実際の破綻が出たときだけ、そのクリップの接地・腕・切り替えを確かめる
-- - FBX の取り込み（クリップ編集）と Roblox への公開は、Studio の画面操作と別の許可が要る。刃の手裏剣セットと火遁は、骨の体の写しを
--   2026-10-30 に公開して BoneBukishu・BoneOugi に入れた。R15 の写しの公開はまだ（Bukishu・Ougi の ID は 0）。
--   同じ項目を骨の体と R15 の体の両方で流すとき（手裏剣セットの刃と酉花、型で流用する上忍と首領）は、写しの ID を
--   Bukishu・Ougi に、元クリップの ID を BoneBukishu・BoneOugi に入れ、流す体で選ぶ（#16 の PM判断 2026-10-29 17:45）
-- - Roblox へはクリップを切らずに丸ごと公開し、同じクリップを使う項目には同じ ID を入れる。区間はコードで切り出して流す
--   （MotionPlayer.luau。項目の ID が入れば、その項目の区間を行動の長さに合わせて流す）
-- - 項目に入れる ID は、ここのクリップを丸ごと公開したものにする。切って公開したものや別のモーションを入れるときは、
--   区間もその長さに合わせて直す（丸ごと流すなら from 0、to にそのモーションの長さ）
-- - 下忍の待機と移動は Ninja パックなので、ここには無い
-- - 腰の移動の抜き方（strip）は PM判断（2026-10-17。#67・#88）。操作キャラクターは、ゲームの前進・回避と重なる水平の移動を
--   抜き（xz）、縦の移動と回転は残す（屈む・跳ぶ・倒れる演技と、足が床に着いたままになる）。地上で跳ぶ技（手裏剣 C3・刀 C3 など）は、ゲームが上下に
--   動かさないので縦を残す。下忍は Hanno が根元の部品を動かして回すので、吹き飛び・打ち上げ・起き上がりは all、ダウンは pose。
--   比べた値は kensho/meshy-rig/tools/hikaku_player.py（操作キャラクター）と MeshyRig.hikaku（下忍）で出す
-- - 打つコマ（utsu）を書いた項目は、区間を判定の時刻で区切った折れ線で流す（#49 の PM判断 2026-10-30 15:45）。
--   from から1つ目の打つコマまでを最初の判定の時刻までに（準備）、打つコマの間を判定の時刻の間に、最後の打つコマから to までを
--   残りの時間に（戻り）流す。判定の時刻（Startup）は変えないので、準備は速め（通常攻撃は Startup が 0.05〜0.08 秒しかない）、
--   戻りは等速に近くなる。from は振りかぶり・溜め・構えが残る所、to は振り抜いた後か戻り切って手足が止まる所にする。
--   速さ（クリップの秒 ÷ 行動の秒）の目安は、準備と打つコマの間が 5 以下、戻りが 0.6〜3（Motions.spec.luau で確かめる）。
--   流すのは自分の行動（MotionController が KogekiYotei の判定の時刻を渡す）と、キャラクターごとの型（BoneKata。JoninKotaiService が
--   判定の時刻を渡す。武器種の決まっていない上忍と首領の BoneKataKatana も）で、ほかの上忍と首領の型は今までどおり等速
-- - 武器を持つ体の打つコマ（#141）は、手足の先でなく切っ先（手の骨から Buki.boneNigiri の向きへ刃の長さ）が正面を通るコマ
--   見積もる。払いでは切っ先が手より遅れて正面を通る（id219 は手が 0.57、刀の切っ先が 0.62）
Motions.MeshySources = {
	Bukishu = {
		-- 手裏剣セット（刃・酉花）。#67（攻撃）・#120（防御・被弾）
		Shuriken = {
			-- 12 項目とも打つコマを書いた（#49 の PM判断 2026-10-30 15:45）。打つコマは GLB の手足の位置と速さ（刃のリグ、
			-- 30 コマ/秒）で、手足が正面を払う・前へ伸び切る・手を離す・地面を叩くコマ。1・3・5段目は 2026-10-30 に Studio の
			-- 止めた姿でも確かめた。前は区間を等速で流し、4段目・6段目・C1〜C4 は打つコマが判定より 0.17〜0.26 秒遅れていた。
			-- ガードカウンターの専用の項目にも打つコマを書いた（#56）
			Attack = {
				-- 斬り払い。右手を後ろへ引いた所から、正面を斬り（0.57）、左へ振り抜いて手が止まるまで（その後に右手をもう一度
				-- 前へ振る動きは流さない）
				meshy(219, 0.4, 0.8, nil, { 0.57 }),
				-- 斬り返し。突きの後の手を止めた所から、逆手で正面を払い（1.42）、右上へ振り上げて止まるまで（3段目の振りかぶりへ続く）
				meshy(240, 1.3, 1.83, nil, { 1.42 }),
				-- 手裏剣を1枚投げる。頭の上に振りかぶった所から、手を離し（1.62）、振り抜いて手が下で止まるまで
				meshy(393, 1.39, 1.93, nil, { 1.62 }),
				-- 回し蹴り。回り始めた所（腰の向きが3段目の終わりに近い）から、左足が正面を払い（1.3）、着地して構えるまで
				meshy(216, 1, 1.6, nil, { 1.3 }),
				-- 手裏剣を3枚、扇に投げる。右手を頭の右上へ上げた所から、腕を横に払って正面で離し（0.64）、左へ振り抜いて止まるまで
				-- （その後に両手を右へ払い戻す動きは流さない）
				meshy(133, 0.37, 1.07, nil, { 0.64 }),
				-- 宙返りして周りを斬る。左腕を上げ始める所から、跳びながら右手と右足が回って周りを払い（1.25）、
				-- 宙返りして着地し、体が起きて止まるまで
				meshy(397, 0.66, 2.73, nil, { 1.25 }),
			},
			ChargeKogeki = {
				-- どれも kamae（振りかぶり切ったコマ）から等速で振る。溜めの間（2026-12-27）は Ugoki.TAME の姿を上に重ねるので、
				-- 重ねが抜ける当たりの約 0.1 秒前からの振りだけが見える
				-- C1 前蹴り。踏み込み始めから、右膝を上げ（0.45）、右足が前へ伸びて当たり（0.6）、足を戻して止まるまで
				{ clip = 206, from = 0.2, to = 1.2, strip = "xz", utsu = { 0.6 }, kamae = 0.45 },
				-- C2 蹴り上げて打ち上げる。踏み出しから、左足が正面を蹴り上げ（0.45）、足を下ろして構えに戻るまで
				{ clip = 218, from = 0.1, to = 1.16, strip = "xz", utsu = { 0.45 }, kamae = 0.3 },
				-- C3 跳び上がって蹴る。踏み切りから、宙で左足を前へ伸ばして当て（0.33。最初の判定）、追い打ちの3回は伸ばした足を
				-- 宙で保つ間に出て、着地して足を戻すまで
				{ clip = 422, from = 0, to = 1.03, strip = "xz", utsu = { 0.33 }, kamae = 0.1 },
				-- C4 煙玉を地面に叩きつける。右手を頭の上に上げて溜めた所から、膝をついて地面を叩き（1.8）、立ち上がるまで
				{ clip = 127, from = 1.4, to = 2.8, strip = "xz", utsu = { 1.8 }, kamae = 1.6 },
				-- C5 回って八方へ撒く。回り始めから、右腕を大きく1回払う間に3回続けて撒き（0.77・0.9・1.03。払い始め・半ば・
				-- 振り抜き）、正面を向いて止まるまで
				{ clip = 238, from = 0.2, to = 1.6, strip = "xz", utsu = { 0.77, 0.9, 1.03 }, kamae = 0.6 },
				-- C6 手裏剣の雨。構えから、両手を交互に4回突き出す。3回の手裏剣は1〜3回目の突き（0.62・0.88・1.12）、
				-- 締めは4回目の突き（1.37）で出て、構えに戻るまで
				{ clip = 200, from = 0.4, to = 2, strip = "xz", utsu = { 0.62, 0.88, 1.12, 1.37 }, kamae = 0.5 },
			},
			Guard = meshy(138, 0, 3.5), -- 両腕を上げた構え（くり返す）
			GuardHit = meshy(140, 0.4, 1.1), -- 構えたまま受けてのけぞる
			-- ガードカウンター（#56 の PM判断 2026-10-31 09:24・2026-11-09）の返し。C6 と同じ Punch_Combo_1 の4発目の右の突きだけを流す。
			-- 3発目の左の突きを引きながら右手を顎の右に構えた所（1.2）から、右手を正面のやや右へ顎の高さで突き出して
			-- 伸び切り（1.37）、引いて構えに戻り手が止まるまで（1.9）。受けと溜めは BoneCounterRenzoku の列で前に流す
			GuardCounter = meshy(200, 1.2, 1.9, nil, { 1.37 }),
			KinkyuKaihi = meshy(384, 0, 1.2), -- 素早く踏み出して回る（向きを変えずに方向へ動くので転がらない）
			Flinch = meshy(179, 0, 0.8),
			Down = meshy(190, 0.5, 2.4), -- 蹴られて仰向けに倒れる
			GetUp = meshy(3, 0, 1.867), -- 仰向けから起き上がる
		},
		-- 毒の武器種（酉花。#141 の PM判断 2026-11-01 16:07）。判定は手裏剣セットと同じで、蹴りより腕で振り撒く動きを前に出し、
		-- 3段目は横の手首の返し、5段目は両手の押し出し、C4 は投げつける毒の煙玉、C5 は素早い回り、C6 は上げた手の雨から叩きつける。
		-- 打つコマは GLB の手足の速さ（刃のリグ、15 コマ/秒で読んだ）で、1段目は右手が正面へ伸び切るコマ
		Doku = {
			Attack = {
				meshy(240, 0.6, 1, nil, { 0.8 }), -- 踏み込んで右手を前へ突く
				meshy(133, 0.4, 0.93, nil, { 0.6 }), -- 右から左へ腕を払って撒く
				meshy(219, 0.4, 0.8, nil, { 0.57 }), -- 手首を返して横から投げる
				meshy(240, 1.3, 1.83, nil, { 1.47 }), -- 左から右へ上がりながら返す
				meshy(132, 0.8, 1.2, nil, { 0.97 }), -- 両手を前へ押し出して3枚放つ
				meshy(238, 0.4, 1.6, nil, { 0.93 }), -- 回りながら膝の高さを大きく払う
			},
			ChargeKogeki = {
				-- どれも kamae（振りかぶり切ったコマ）から等速で振る。溜めの間は刃と同じく Ugoki.TAME の姿を上に重ねる
				-- C1 踏み込んで回し蹴り
				{ clip = 216, from = 1, to = 1.6, strip = "xz", utsu = { 1.3 }, kamae = 1.15 },
				-- C2 跳び上がって蹴り上げる
				{ clip = 422, from = 0, to = 1.03, strip = "xz", utsu = { 0.33 }, kamae = 0.18 },
				-- C3 跳んで回って周りを払い、宙で追い打つ
				{ clip = 397, from = 0.66, to = 2.73, strip = "xz", utsu = { 1.25 }, kamae = 1.1 },
				-- C4 頭の上から毒の煙玉を足もとへ投げつける
				{ clip = 393, from = 1.39, to = 2, strip = "xz", utsu = { 1.62 }, kamae = 1.47 },
				-- C5 素早く回りながら八方へ3回撒く
				{ clip = 384, from = 0, to = 1.2, strip = "xz", utsu = { 0.4, 0.6, 0.8 }, kamae = 0.26 },
				-- C6 上げた手から毒の手裏剣の雨を3回降らせ、手を下ろして地面を叩く
				{ clip = 127, from = 1.2, to = 3.033, strip = "xz", utsu = { 1.33, 1.47, 1.6, 1.8 }, kamae = 1.22 },
			},
			Guard = meshy(138, 0, 3.5),
			GuardHit = meshy(140, 0.4, 1.1),
			-- ガードカウンターの溜めと返し（#56 の PM判断 2026-11-09）。腕を横に開いて後ろへ引き（0〜0.4）、右から前へ払って（0.64）、
			-- 左へ振り抜いて止まるまで（1.07。2段目と同じ id133）
			GuardCounter = { clip = 133, from = 0, to = 1.07, strip = "xz", utsu = { 0.64 }, kamae = 0.4 },
			KinkyuKaihi = meshy(384, 0, 1.2),
			Flinch = meshy(179, 0, 0.8),
			Down = meshy(190, 0.5, 2.4),
			GetUp = meshy(3, 0, 1.867),
		},
		-- 巻物（於兎。#596）。攻撃は骨の動きの表（Ugoki.actionClipOf）なので、取得元は無い
		Makimono = {
			Attack = {},
			ChargeKogeki = {},
			Guard = meshy(138, 0, 3.5),
			GuardHit = meshy(140, 0.4, 1.1),
			GuardCounter = { clip = 133, from = 0, to = 1.07, strip = "xz", utsu = { 0.64 }, kamae = 0.4 },
			KinkyuKaihi = meshy(384, 0, 1.2),
			Flinch = meshy(179, 0, 0.8),
			Down = meshy(190, 0.5, 2.4),
			GetUp = meshy(3, 0, 1.867),
		},
		-- 護符（宇迦。#597）。巻物と同じ
		Gofu = {
			Attack = {},
			ChargeKogeki = {},
			Guard = meshy(138, 0, 3.5),
			GuardHit = meshy(140, 0.4, 1.1),
			GuardCounter = { clip = 133, from = 0, to = 1.07, strip = "xz", utsu = { 0.64 }, kamae = 0.4 },
			KinkyuKaihi = meshy(384, 0, 1.2),
			Flinch = meshy(179, 0, 0.8),
			Down = meshy(190, 0.5, 2.4),
			GetUp = meshy(3, 0, 1.867),
		},
		-- 絵筆（ネム。#600）。巻物と同じ
		Efude = {
			Attack = {},
			ChargeKogeki = {},
			Guard = meshy(138, 0, 3.5),
			GuardHit = meshy(140, 0.4, 1.1),
			GuardCounter = { clip = 133, from = 0, to = 1.07, strip = "xz", utsu = { 0.64 }, kamae = 0.4 },
			KinkyuKaihi = meshy(384, 0, 1.2),
			Flinch = meshy(179, 0, 0.8),
			Down = meshy(190, 0.5, 2.4),
			GetUp = meshy(3, 0, 1.867),
		},
		-- 太極拳（シャオラン。#601）。巻物と同じ
		Taikyoku = {
			Attack = {},
			ChargeKogeki = {},
			Guard = meshy(138, 0, 3.5),
			GuardHit = meshy(140, 0.4, 1.1),
			GuardCounter = { clip = 133, from = 0, to = 1.07, strip = "xz", utsu = { 0.64 }, kamae = 0.4 },
			KinkyuKaihi = meshy(384, 0, 1.2),
			Flinch = meshy(179, 0, 0.8),
			Down = meshy(190, 0.5, 2.4),
			GetUp = meshy(3, 0, 1.867),
		},
		-- 刀セット（石舟斎）。#141 の本人の感想（2026-11-01「剣道ベースで全面的に直した方がいい」）で、手で作ったクリップにした
		-- （kensho/meshy-rig/tools/ugoki/sekishusai.py）。両手で柄を持ち（回転斬りと乱れ斬りは片手）、打つコマは判定の時刻（Startup）と同じ
		Katana = {
			Attack = {
				ugoki(1101, 0.5, { 0.2 }), -- 正面打ち
				ugoki(1102, 0.48, { 0.18 }), -- 袈裟斬り
				ugoki(1103, 0.5, { 0.18 }), -- 胴
				ugoki(1104, 0.54, { 0.22 }), -- 諸手突き
				ugoki(1105, 0.56, { 0.18 }), -- 回転斬り
				ugoki(1106, 0.94, { 0.34 }), -- 唐竹割り
			},
			ChargeKogeki = {
				ugoki(1111, 0.93, { 0.38 }), -- C1 脇構えに溜めて一文字に斬る
				tameUgoki(1112, 0.88, { 0.28 }, 0.15, 0.17), -- C2 下段から斬り上げる
				tameUgoki(1113, 1.3, { 0.24, 0.44, 0.66, 0.88 }, 0.11, 0.13), -- C3 斬り上げてから、右袈裟、左袈裟、面
				tameUgoki(1114, 0.94, { 0.32 }, 0.2, 0.23), -- C4 深く沈んで大きく一周する
				tameUgoki(1115, 1.4, { 0.2, 0.33, 0.46, 0.59, 0.72, 0.95 }, 0.1, 0.12), -- C5 片手の乱れ斬りの後に、両手で横へ払う
				ugoki(1116, 1.32, { 0.52, 0.62 }), -- C6 大上段に溜めて床まで斬り下ろす
			},
			Guard = ugoki(1122, 1.2), -- 刀を顔の前で横にして受ける
			GuardHit = ugoki(1123, 0.6), -- 受けて押し下がる
			-- ガードカウンターの溜めと返し（#56 の PM判断 2026-11-09）。C1 の脇構えに沈んで溜め（0.3）、踏み留まって一文字に斬り（0.38）、
			-- 振り抜いて止まるまで（0.93）
			GuardCounter = { clip = 1111, from = 0, to = 0.93, strip = "xz", utsu = { 0.38 }, kamae = 0.3 },
			KinkyuKaihi = meshy(157, 0, 1.3), -- 横へ踏み出してかわす
			Flinch = meshy(178, 0, 0.9),
			Down = meshy(189, 0.3, 2.2), -- 後ろへ倒れて仰向けになる
			GetUp = meshy(3, 0, 1.867), -- 仰向けから起き上がる
		},
		-- 斬馬刀セット（金鬼）。#141 の本人の感想（2026-11-01「振りかぶって攻撃という意識」「めっちゃ重い」）で、手で作ったクリップにした
		-- （kensho/meshy-rig/tools/ugoki/kanaoni.py）。打つコマは判定の時刻（Startup ÷ 攻撃の速さ 0.8）と同じ
		Zanbato = {
			Attack = {
				ugoki(1201, 1.05, { 0.5 }), -- 右の後ろへ引き絞り、左へ大きく払う
				ugoki(1202, 0.875, { 0.375 }), -- 流れた刃を引き戻し、右へ返す
				ugoki(1203, 1.1, { 0.5 }), -- 担ぎ上げて地面へ叩きつける
				ugoki(1204, 0.9, { 0.35 }), -- 地面から引き抜き、右上へ払い上げる
				ugoki(1205, 1, { 0.375 }), -- 刃の勢いに乗って一周する
				ugoki(1206, 1.6, { 0.5625, 0.625 }), -- 跳んで叩き下ろし、着地の衝撃を出す
			},
			ChargeKogeki = {
				ugoki(1211, 1.4, { 0.65 }), -- C1 深く引き絞って溜め、踏み込んで払い飛ばす
				tameUgoki(1212, 1.3125, { 0.5 }, 0.26, 0.42), -- C2 屈んで溜め、真上へ斬り上げる
				tameUgoki(1213, 1.7, { 0.45, 0.75, 1.05 }, 0.28, 0.38), -- C3 払ってから2回叩きつける
				tameUgoki(1214, 1.375, { 0.575 }, 0.4, 0.5), -- C4 大きく捻って一周する
				tameUgoki(1215, 1.85, { 0.425, 0.825, 1.275 }, 0.3, 0.37), -- C5 左右へ重く払い、払い飛ばす
				ugoki(1216, 2, { 0.875, 1 }), -- C6 ゆっくり担ぎ上げて、渾身の力で叩きつける
			},
			Guard = ugoki(1222, 1.2), -- 幅の広い刃を立てて盾にする
			GuardHit = ugoki(1223, 0.75), -- 受けて押し下がる
			-- ガードカウンターの返し（#56 の PM判断 2026-11-09）。立てた刃を叩き落とす。打つコマは刃が床へ届く所（0.12）。
			-- 振りかぶりは BoneCounterRenzoku の列で前に流す
			GuardCounter = ugoki(1224, 0.4375, { 0.12 }),
			KinkyuKaihi = meshy(157, 0, 1.3), -- 横へ踏み出してかわす
			Flinch = meshy(178, 0, 0.9),
			Down = meshy(189, 0.3, 2.2), -- 後ろへ倒れて仰向けになる
			GetUp = meshy(3, 0, 1.867), -- 仰向けから起き上がる
		},
	},
	-- 奥義。#120（火遁・毒手裏剣）・#121（無刀取り・金遁）
	Ougi = {
		Katon = meshy(132, 0.6, 2.6), -- 踏み込んで両手を前へ突き出したまま保つ（炎を吐く間）
		PoisonShuriken = meshy(91, 1.5, 4.9), -- 屈んで回りながら 12 方向へ撒く（#141）
		-- 片手の乱れ斬りの後に、両手で横へ払う。骨の体は BoneOugiRenzoku の区間の列で流す（#141 #106）
		MutoDori = ugoki(1115, 1.4, { 0.2, 0.33, 0.46, 0.59, 0.72, 0.95 }),
		Kinton = meshy(125, 0, 2.7), -- 屈んで溜めてから両腕を上げる（地面から刃が出る。#141）
	},
	-- 下忍（#88）。被弾の反応は反応の状態の間だけ等速で流れる（のけぞり 0.8 秒、ダウン 1 秒、起き上がり 0.5 秒）。
	-- 吹き飛びと起き上がりの区間は、その状態の長さに収まる所を選んだ（2026-10-17、検証用のプレースの MeshyRig.hikaku で確かめた）。
	-- この 6 本は R15 の体の下忍の取得元（Pose の移動に刃の取り込み縮尺 1/34 を掛けた写し。上の経路。#16 の PM判断
	-- 2026-10-29 15:45）。今の下忍の体は骨の体で、攻撃と被弾の反応は Motions.BoneGenin（区間は BoneGeninSources）で流すので、
	-- R15 用の写しの公開は待たない（Motions.Genin の 6 項目は 0 のまま。#88 の PM判断 2026-11-07 07:30）。刃のクリップ編集に
	-- 読み込んであるのは 182・189・3 と、写しの meshy-rig-torikomi.rbxl だけにある 219・179（2026-10-29 夜）で、7 は
	-- 読み込んでいない
	Genin = {
		Attack = meshy(219, 0, 1.533), -- 右手で踏み込んで斬る（攻撃の間隔 1.5 秒に収まる長さ）
		Flinch = meshy(179, 0, 0.6),
		Knockback = meshy(182, 0.95, 1.25, "all"), -- 後ろへ倒れていく所（C1 の軌道は 0.26 秒で着地する）
		Launch = meshy(7, 0, 1, "all"), -- 打ち上げられて回る
		Down = meshy(189, 1.4, 2.233, "pose"), -- 仰向けに倒れている終わりの部分（仰向けの向きは Hanno）
		GetUp = meshy(3, 1.2, 1.7, "all"), -- しゃがんだ所から立つ所（仰向けから座る前半は起き上がりの 0.5 秒に入らない）
	},
} :: MeshySourceSection

-- 武器種の構え（#141）。行動のない間に、骨の体へ重ねて流す。Tachi は止まっている間（足まで）、Hashiri は走る間と空中（腕だけ）。
-- 石舟斎の Hashiri は、刃と同じ Ninja の走りに右腕だけを重ねて、刀を片手で後ろへ流す
-- 無い武器種は待機と移動のまま。KamaeController が流す
export type Kamae = {
	Tachi: number,
	Hashiri: number,
	-- 待機の構えと走りの構えの間に通す姿。2つの刃の向きが逆で、そのまま合成すると刃が大回りする武器種だけ
	Naka: number?,
}

Motions.KamaeClips = {
	Katana = { Tachi = 1124, Hashiri = 1126 },
	Zanbato = { Tachi = 1225, Hashiri = 1227, Naka = 1228 },
} :: { [string]: Kamae }

-- 骨の体の空中の腕（#141 の PM判断 2026-11-02 17:42。KuchuUdeController）。武器種ごとの体の横へ向ける腕。標準のジャンプと落下は
-- 手が頭の高さから背中へ回り、着地で胴を通って戻る。石舟斎の右腕は走りの構えが上にある（本人の褒めた形）。
-- 表に無い武器種（金鬼。本人の確認で腕に問題なし。#141 の PM判断 2026-11-02 17:45）は標準のまま
Motions.KuchuUde = {
	Shuriken = { "Left", "Right" },
	Doku = { "Left", "Right" },
	Makimono = { "Left", "Right" },
	Gofu = { "Left", "Right" },
	Efude = { "Left", "Right" },
	Taikyoku = { "Left", "Right" },
	Katana = { "Left" },
} :: { [string]: { string } }

-- キャラクター characterId の体の横へ向ける腕（"Left" か "Right"）の一覧。武器種の無い人と表に無い武器種は nil
function Motions.kuchuUdeOf(characterId: string): { string }?
	local character = Characters.get(characterId)
	local bukishu = if character then character.bukishu else nil
	return if bukishu then Motions.KuchuUde[bukishu] else nil
end

-- 流れているアニメーション animationId（数字の文字列）が標準のジャンプか落下か
function Motions.isKuchuAnimation(animationId: string): boolean
	for _, kind in { "Jump", "Fall" } do
		for _, id in Motions.LocomotionAnimations[kind] do
			if tostring(id) == animationId then
				return true
			end
		end
	end
	return false
end

-- 腕を体の横へ向ける重み（0〜1）。jump はジャンプと落下の重みの和、action は行動のモーションの重みの和、bai は jump に掛ける倍率。
-- 行動のモーション（吹き飛びやダウンなど）が流れている間は、その腕を上書きしない
function Motions.kuchuUdeOmomiOf(jump: number, action: number, bai: number): number
	return math.clamp(jump * bai, 0, 1) * (1 - math.clamp(action, 0, 1))
end

-- 武器種の取得元 sources の行のクリップから、骨の体の ID の一覧を作る。公開していないクリップの項目は 0
local function boneMotionsOf(sources: BukishuSources): BukishuMotions
	local function idOf(source: MeshySource): number
		return Motions.BoneClips[source.clip] or 0
	end
	local function listOf(list: { MeshySource }): { number }
		local ids = {}
		for index, source in list do
			ids[index] = idOf(source)
		end
		return ids
	end
	return {
		Attack = listOf(sources.Attack),
		ChargeKogeki = listOf(sources.ChargeKogeki),
		Guard = idOf(sources.Guard),
		GuardHit = idOf(sources.GuardHit),
		GuardCounter = idOf(sources.GuardCounter),
		KinkyuKaihi = idOf(sources.KinkyuKaihi),
		Flinch = idOf(sources.Flinch),
		Down = idOf(sources.Down),
		GetUp = idOf(sources.GetUp),
	}
end

Motions.BoneBukishu.Katana = boneMotionsOf(Motions.MeshySources.Bukishu.Katana)
Motions.BoneBukishu.Zanbato = boneMotionsOf(Motions.MeshySources.Bukishu.Zanbato)

-- 骨の体の下忍の項目（Motions.BoneGenin）を流す区間。公開済みの刃の骨の体の写しの区間で、新しく公開するものは無い
-- （DumpMotions の取得元の一覧には入れない）
Motions.BoneGeninSources = {
	-- 持った刃が見えるので、斬る瞬間（Config の Genin 節の KiruMa 0.3 秒）に右手が前を払うように切る（id219 の右手が
	-- 一番速いのは 0.53〜0.57 秒なので頭の 0.25 秒を飛ばす）。手が頭のそばを上がる 0.8 秒より後は流さない（刃が頭に重なる）
	Attack = meshy(219, 0.25, 0.8),
	-- 丸ごと渡し、のけぞり（Config の NOKEZORI 0.8 秒）が明けた所で構えへ戻す。のけぞりより短く切ると、残りが固まって見える
	Flinch = meshy(179, 0, 1.2),
	Knockback = meshy(179, 0, 0.6), -- のけぞりで代える（Motions.BoneGenin）
	Launch = meshy(179, 0, 0.6),
	Down = meshy(179, 0.5, 0.6), -- のけぞりの終わりの姿で止める
	-- 後ろへ倒れて仰向けになる（刀セットのダウンと同じ区間。#142 の PM判断 2026-11-02 16:12）。よろけて膝が折れ（〜1.0）、一気に倒れる（〜1.3）
	Taore = meshy(189, 0.3, 2.2),
	TaoreChakuchi = meshy(189, 0.9, 2.2), -- 飛んで着地したら、立ち直らずによろけの終わりから倒れる
	GetUp = meshy(3, 1.2, 1.7), -- 下忍の取得元と同じ区間（写しは水平だけ抜いたもの）
} :: { [string]: MeshySource }

-- 骨の体の型のモーションをキャラクターごとに替える表（型 ID ごと。#143）。ここに無いキャラクターと R15 の体は、今までどおり
-- 武器種の行動の項目を流用する（forKata）。ID は公開済みの写し（同じクリップの ID）だけを使い、新しく公開するものは無いので、
-- DumpMotions の取得元の一覧には入れない。打つコマを判定の時刻に合わせて流す（区切りの速さの目安は Motions.spec.luau。
-- 準備 0.5〜5・戻り 0.6〜3）。打つコマと区間の端は GLB の手足の位置と速さ（刃のリグ。kensho/meshy-rig/tools/hikaku_player.py の pose_at）で決めた
do
	local s = Motions.BoneBukishu.Shuriken
	-- ハヤテは武器を持たない（公式の画は左の前腕に籠手で素手。相棒の鷹ナルカミは NarukamiController）。刀セットの型では手に何も
	-- 持たずに剣を振ることになるので、拳と蹴りと手で放つ動きを流す。判定の形と時間は Config の Kata 節のまま
	Motions.BoneKata = {
		Hayate = {
			-- 前蹴り。踏み込みから右足を前へ伸ばして当て（0.6）、足を戻して立つまで
			Kesagiri = { id = s.ChargeKogeki[1], source = meshy(206, 0.1, 1.4, nil, { 0.6 }) }, -- id206
			-- 連打。構えから左（0.62）・右（0.88）と打ち、続く左を挟んで締めの右の突き（1.37）で吹き飛ばし、構えに戻るまで
			Renzan = { id = s.ChargeKogeki[6], source = meshy(200, 0.2, 1.9, nil, { 0.62, 0.88, 1.37 }) }, -- id200
			-- 手で投げる。左足を踏み出して腕を頭の上へ振りかぶり、手を離し（1.58。手が一番前に出る所）、振り抜いて両足で立ち腕が下りるまで
			Shurikenuchi = { id = s.Attack[3], source = meshy(393, 1, 3.1, nil, { 1.58 }) }, -- id393
			-- チャージの Senpu・Daichiwari・Shogekiha は項目を置かず、人物ごとの骨の動き（Ugoki.luau の UgokiHayate。#572）で動かす
		},
		-- カルマ（#108 の PM判断 2026-11-02 23:00）。左手に鎌、右手に分銅。薙ぎ（KarmaNage）と回し（KarmaMawashi）と瞳術（KarmaHitomi）と
		-- 無双（KarmaMusou）は項目を置かず、待機のまま KusariController が腕と胸と頭の骨を書く（2026-11-03 10:00 の PM判断で、薙ぎの投げと
		-- 瞳術の両手の突きをやめた）
		Karma = {
			-- 構えから左の拳を出す区間（0.62）。左手の鎌で引っ掛ける形になる
			KarmaKama = { id = s.ChargeKogeki[6], source = meshy(200, 0.2, 0.86, nil, { 0.62 }) }, -- id200
			-- 前蹴り。ハヤテの Kesagiri と同じ区間（0.6）
			KarmaKeri = { id = s.ChargeKogeki[1], source = meshy(206, 0.1, 1.4, nil, { 0.6 }) }, -- id206
		},
	} :: { [string]: { [string]: OwnKata } }
	-- 武器種の決まっていない上忍と首領（試験の上忍と首領）の型（#108 の PM判断 2026-11-01）。公開済みの手で作った刀のクリップから、
	-- 型の形に合う区間を選ぶ（kensho/meshy-rig/tools/ugoki/sekishusai.py のキー）。予備動作の間は振りかぶり切るまでを伸ばして流し、
	-- 振りかぶり切ったコマから判定の時刻に打つコマへ等速で振って、等速で振り抜く
	local k = Motions.BoneBukishu.Katana
	local function kata(
		id: number,
		clip: number,
		from: number,
		to: number,
		kamae: number,
		utsu: { number },
		zan: number
	): OwnKata
		return {
			id = id,
			source = { clip = clip, from = from, to = to, strip = "xz", utsu = utsu, kamae = kamae, zan = zan },
		}
	end
	Motions.BoneKataKatana = {
		-- 右肩の上へ捻り上げ（0.09）、左下へ斬り（0.18）、振り抜く（0.26）
		Kesagiri = kata(k.Attack[2], 1102, 0, 0.48, 0.09, { 0.18 }, 0.26),
		-- 斬り上げの後の八相から（0.38）、右袈裟（0.44）・左袈裟（0.66）・面（0.88）の3回。斬り上げは流さない（判定が3回なので）
		Renzan = kata(k.ChargeKogeki[3], 1113, 0.24, 1.3, 0.38, { 0.44, 0.66, 0.88 }, 0.96),
		-- 深く沈んで捻り（0.23）、正面を払い（0.32）、低く一周する（0.66）
		Senpu = kata(k.ChargeKogeki[4], 1114, 0, 0.94, 0.23, { 0.32 }, 0.66),
		-- 手で投げる（刀を持ったまま）。ハヤテと同じ区間で、振りかぶって手を離す（1.58）まで等速に近い
		Shurikenuchi = { id = s.Attack[3], source = meshy(393, 1, 3.1, nil, { 1.58 }) }, -- id393
		-- 大きく反って溜め（0.44）、床まで斬り下ろし（0.62）、止まる（1.0）。0.52 は判定にしない
		Daichiwari = kata(k.ChargeKogeki[6], 1116, 0, 1.32, 0.44, { 0.62 }, 1),
		-- 脇構えに沈んで溜め（0.3）、飛び込みながら一文字に斬り（0.38）、片手で振り抜く（0.7）
		Shogekiha = kata(k.ChargeKogeki[1], 1111, 0, 0.93, 0.3, { 0.38 }, 0.7),
	} :: { [string]: OwnKata }
	-- 叩きつける型の打つコマは、棍棒の先が一番下へ届くコマにする（#108 の PM判断 2026-11-04 07:34。2026-11-04 の Studio でクリップを止めて先の高さを測った。判定・衝撃・音がこの時刻）。
	-- アウンの棍棒（#108）。金鬼の牛刀の重いクリップから型の形に合うものを流す。予備動作の間は担ぎ上げ切るまでを伸ばして流し、
	-- 担ぎ上げ切ったコマから判定の時刻に打つコマへ等速で振る（kensho/meshy-rig/tools/ugoki/kanaoni.py のキー）。新しい公開はない
	local z = Motions.BoneBukishu.Zanbato
	Motions.BoneKata.Aun = {
		-- 右の後ろへ引き絞り（0.36）、右から左へ払い（0.5）、振り抜く（0.7）
		AunHarai = kata(z.Attack[1], 1201, 0, 1.05, 0.36, { 0.5 }, 0.7),
		-- 引き戻し（0.3）、左から右へ返し（0.375）、振り抜く（0.6）
		AunKaeshi = kata(z.Attack[2], 1202, 0, 0.875, 0.3, { 0.375 }, 0.6),
		-- 頭の上へ担ぎ上げ（0.4）、棍棒の先が地面に届くコマで叩きつけ（0.54）、止まる（0.8）
		AunTataki = kata(z.Attack[3], 1203, 0, 1.1, 0.4, { 0.54 }, 0.8),
		-- チャージ（AunSenpu）は項目を置かず、人物ごとの骨の動き（Ugoki.luau の UgokiAun。#572）で動かす
		-- ゆっくり担ぎ上げ（0.8）、棍棒の先が地面に届くコマで叩き（0.94）、深く沈んで止まる（1）。大きな体のまま後隙の間に起きる
		AunKyojin = kata(z.ChargeKogeki[6], 1216, 0, 2, 0.8, { 0.94 }, 1),
	}
	-- アトザの棍棒（#108）。アウンと同じく金鬼の牛刀のクリップで、新しい公開はない
	Motions.BoneKata.Atoza = {
		-- 深く引き絞り（0.58）、踏み込んで払い（0.65）、振り抜く（0.95）
		AtozaHarai = kata(z.ChargeKogeki[1], 1211, 0, 1.4, 0.58, { 0.65 }, 0.84),
		-- 屈んで溜め（0.42）、床から振り上げ（0.5）、頭の上まで（0.82）
		AtozaKachiage = kata(z.ChargeKogeki[2], 1212, 0, 1.3125, 0.42, { 0.5 }, 0.66),
		-- 跳んで担ぎ（0.5）、棍棒の先が地面に届くコマで叩き下ろし（0.62）、沈んで止まる（1）
		AtozaTataki = kata(z.Attack[6], 1206, 0, 1.6, 0.5, { 0.62 }, 1),
		-- チャージ（AtozaJiwari・AtozaShogeki）は項目を置かず、人物ごとの骨の動き（Ugoki.luau の UgokiAtoza。#572）で動かす
		-- ゆっくり担ぎ上げ（0.8）、最初の輪の時刻に棍棒の先が地面に届き（0.94）、深く沈んだまま輪が広がるのを待つ（1）。判定は3回でも打つコマは1回
		AtozaOmagatoki = kata(z.ChargeKogeki[6], 1216, 0, 2, 0.8, { 0.94 }, 1),
	}
end

-- 伊賀2 の襲来側 3 人の人物の型（咲耶の投げと口寄せ・岩爺の術・狐白の変わり身。Config.luau の Kata 節の Kari）と、付いてくる
-- 4 人（令・結・餡音・紫苑）の攻撃は、ここに項目を持たない（#194 の PM追記 2026-11-23、本人の試遊「共通モーションを割り当てた
-- だけでなく、人物ごとの個別モーションを実際に組み込む」）。前は公開済みの写し（BoneClips）の区間を人物ごとに選び分けていたが、
-- 人物ごとに新しく作った骨の動き（Ugoki.luau。公開したアニメーションの ID を使わず、全員の画面の UgokiController が骨に書く）に
-- 替えた。型 ID は今の型（Motions.Kata・BoneKata・BoneKataKatana）のどれとも重ならないので、forKata は 0、chooseKata は nil を返し、
-- サーバーはアニメーションを流さない。付いてくる人物のうち Ugoki に動きの無い人物と R15 の体は、下忍の攻撃（geninContentOf の Attack）

-- キャラクター characterId の骨の体の構えの Animation.AnimationId の文字列（kind は Tachi か Hashiri か Naka）。無ければ nil。
-- 差し替え "<武器種> Kamae<kind>@Bone" の content（一時 ID）を先に使う。窓口の SetMotion は構えの項目を断るので、
-- 差し替えは試す道具（kensho/meshy-rig/tools/ugoki/testplay.py）が Attribute へ直に書く
function Motions.kamaeContentOf(
	tests: { [string]: MotionTest }?,
	characterId: string,
	kind: "Tachi" | "Hashiri" | "Naka"
): string?
	local character = Characters.get(characterId)
	local bukishu = if character then character.bukishu else nil
	local clips = if bukishu then Motions.KamaeClips[bukishu] else nil
	if not bukishu or not clips then
		return nil
	end
	local test = if tests then tests[Motions.testKeyOf(`{bukishu} Kamae{kind}`, "Bone")] else nil
	return Motions.contentOf(Motions.BoneClips[clips[kind] or 0] or 0, if test then test.content else nil)
end

-- 骨の体の奥義を、公開済みのクリップの区間を並べて流す振付（#141 #106 の PM判断 2026-11-02 17:53。本人のイメージは「その場で周囲を
-- 猛烈に斬り刻む」。新しいクリップを公開せず、そのキャラクターの攻撃のクリップから作る。読み込みは武器種の項目と同じ本で済む）。
-- hajime と owari はその区間を流す行動の秒で、行動の長さに合わせて伸び縮みさせる（renzokuScaleOf）。utsuAt は取得元の打つコマ（utsu）を
-- 合わせる行動の秒で、省くと区間を等速で流す。次の区間へは重ねて移る（MotionController）。クリップの腰の水平の動きは小さく（ugoki）、
-- 足の位置は Clip の adv を引いて解いてあるので、前進 0 のこの奥義では足が少しずれる（画面で確かめる）。振付は開発の仮で、遊んで確かめていない
Motions.BoneOugiRenzoku = {
	MutoDori = {
		-- 深く沈んで片手で低く一周する（C4）。一周の途中の 0.32 が最初の判定（打ち上げ）に来る
		{ source = ugoki(1114, 0.54), hajime = 0, owari = 0.33 },
		-- 片手で右へ左へ5回斬り交わす（C5）。0.13 ごとの斬りが連斬の判定の 0.11 秒ごとに来る
		{ source = { clip = 1115, from = 0.2, to = 0.79, strip = "xz" }, hajime = 0.33, owari = 0.83 },
		-- 回転斬りでもう一周する（5段目）。0.18 の斬りが連斬の6回目に来る
		{ source = { clip = 1105, from = 0.12, to = 0.45, strip = "xz" }, hajime = 0.83, owari = 1.16 },
		-- 両手に戻して左の後ろへ引き、最後の一撃で右へ大きく払う（C5 の終わり）
		{
			source = { clip = 1115, from = 0.79, to = 1.3, strip = "xz", utsu = { 0.95 } },
			hajime = 1.16,
			owari = 1.75,
			utsuAt = { 1.4 },
		},
	},
} :: { [string]: { RenzokuKoma } }

-- ガードカウンターの区間の列の1区間（BoneCounterRenzoku）。始めと終わりは段階と割合（GuardCounterJikan.tokiOf）で書き、案ごとの
-- 時間割に合わせる。source に打つコマがある区間は、打つコマが判定の時刻に来る（kamae から打つコマまでは等速で振る）
type CounterKoma = {
	source: MeshySource,
	karaDan: GuardCounterJikan.Dan,
	kara: number,
	madeDan: GuardCounterJikan.Dan,
	made: number,
	fade: number,
}

-- 骨の体のガードカウンターの区間の列（武器種ごと。#56 の PM判断 2026-11-09「各々モーション」）。受け→溜め→返し→復帰が読めるよう、
-- 公開済みのクリップから区間を選んで並べる（新しい公開はない）。どの列も姿と軌道が違い、判定の時刻と無敵は共通。
-- クリップの中で区切りの姿を選んだ値（手と腰の位置は GLB から読んだ）で、Studio で見て詰める。受けの姿と溜めの姿は専用のクリップが
-- 無いものは既存の区間の代用（fallback）なので、完成扱いにせず、足りない動作を issue に書く
do
	local function koma(
		source: MeshySource,
		karaDan: GuardCounterJikan.Dan,
		kara: number,
		madeDan: GuardCounterJikan.Dan,
		made: number,
		fade: number
	): CounterKoma
		return { source = source, karaDan = karaDan, kara = kara, madeDan = madeDan, made = made, fade = fade }
	end
	local sources = Motions.MeshySources.Bukishu
	Motions.BoneCounterRenzoku = {
		-- 刃。低く受けて、右の鋭い突き返し
		Shuriken = {
			-- 受け（id140。構えたまま受け、右手を引き始める）
			koma(meshy(140, 0.4, 0.6), "Tame", 0, "Tame", 0.35, 0.1),
			-- 溜め（fallback）。腰を落として左手を前に、右の拳を脇へ引いた低い姿（id127 の頭。C4 の溜めの前）をゆっくり流す。
			-- 低く受ける専用のクリップは無い
			koma(meshy(127, 0, 0.15), "Tame", 0.35, "Furi", 0.32, 0.1),
			-- 返しと復帰。脇の拳を顎の右へ運び、右の突きで伸び切る
			koma(sources.Shuriken.GuardCounter, "Furi", 0.32, "Owari", 0, 0.08),
		},
		-- 酉花。腕を横に開いて前へ払い返す軽やかな動き
		Doku = {
			-- 受け（fallback。手裏剣セットと同じ id140。袖で受ける専用のクリップは無い）
			koma(meshy(140, 0.4, 0.62), "Tame", 0, "Tame", 0.4, 0.1),
			-- 溜め・返し・復帰。腕を横に開いて後ろへ引き、右から前へ払って振り抜く（id133）
			koma(sources.Doku.GuardCounter, "Tame", 0.4, "Owari", 0, 0.1),
		},
		-- 石舟斎。両手の刀で受け流して一閃
		Katana = {
			-- 受け（fallback。受けて押し下がる GuardHit の前半。受け流す専用のクリップは無い）
			koma(ugoki(1123, 0.3), "Tame", 0, "Tame", 0.4, 0.1),
			-- 溜め・返し・復帰。脇構えに沈んで溜め、踏み留まって一文字に斬る（C1 と同じ 1111）
			koma(sources.Katana.GuardCounter, "Tame", 0.4, "Owari", 0, 0.1),
		},
		-- 金鬼。大きな刃で受けて担ぎ上げ、重く叩き落とす
		Zanbato = {
			-- 受け（幅の広い刃を立てて受けて押し下がる GuardHit の前半）
			koma(ugoki(1223, 0.3), "Tame", 0, "Tame", 0.4, 0.1),
			-- 溜めと振りかぶり（fallback）。右の低い所から頭の上へ担ぎ上げ切るまで（3段目の 1203。受けた姿から担ぐ専用のクリップは無い）
			koma(meshy(1203, 0.18, 0.46), "Tame", 0.4, "Furi", 0.6, 0.1),
			-- 叩き落としと復帰（専用の 1224）
			koma(sources.Zanbato.GuardCounter, "Furi", 0.6, "Owari", 0, 0.05),
		},
	} :: { [string]: { CounterKoma } }
	-- C4 参考案の区間の列（#56 の PM判断 2026-11-10。本人「C4の動きと効果を出したら丁度いい」）。受けの後に、各キャラクターの C4 の
	-- クリップを、溜め（振りかぶり）を引き伸ばし、打つコマが反撃の判定の時刻に来るように流す（新しい公開はない）。C4 の技そのものの
	-- 時間（溜め 0.2 秒）より溜めが長いので、溜めの姿はクリップの溜めの所をゆっくり流す代用（fallback）。回転斬りの2人は、判定の後も
	-- 体が一周して戻る（弧と効果は前の扇の中だけ。GuardCounterEnshutsu）。Studio で見て詰める
	--
	-- 振りかぶりの後の攻撃の所は、通常の C4 と同じ速さで流す（#56 の PM判断 2026-11-10 22:42。本人「振りかぶりモーションはあれでいい。
	-- 反撃の攻撃が出るときは C4 で」）。前は復帰の秒（0.35）に C4 の終わりまでを収めていて、打った後が C4 の 1.2〜1.8 倍の速さ
	-- だった。通常の C4 の速さ（クリップの秒 / 行動の秒）は刃 2.0・酉花は打つまで 1.15 で打った後 0.63・石舟斎 1.0・金鬼 1.25。
	-- 判定の時刻と行動の長さは変えないので、C4 の終わりまでは入らない。刃と酉花は復帰の終わりの所で切り（to）、回転斬りの
	-- 2人は打ってから 0.2 秒を C4 の速さで流し、残りの一周を復帰の終わりまでに速めて前へ向き直る
	Motions.BoneCounterRenzokuC4 = {
		-- 刃。受けて、煙玉を頭の上に構え、膝をついて前の地面へ叩きつける（id127）
		Shuriken = {
			koma(meshy(140, 0.4, 0.6), "Tame", 0, "Tame", 0.3, 0.1),
			-- 溜め（fallback）。右手を頭の上に上げた姿をゆっくり流す
			koma(meshy(127, 1.2, 1.4), "Tame", 0.3, "Furi", 0.2, 0.1),
			-- 叩きつけ（1.8）と立ち上がり。C4 と同じ速さ（2.0）で流し、復帰の終わりに来る所（2.52。立ち上がる途中）で切る
			koma(meshy(127, 1.4, 2.52, nil, { 1.8 }), "Furi", 0.2, "Owari", 0, 0.08),
		},
		-- 酉花。受けて、毒の煙玉を頭の上に振りかぶり、前の足もとへ投げつける（id393）
		Doku = {
			koma(meshy(140, 0.4, 0.62), "Tame", 0, "Tame", 0.35, 0.1),
			-- 溜め（fallback）。振りかぶり切る手前をゆっくり流す
			koma(meshy(393, 1.2, 1.39), "Tame", 0.35, "Furi", 0.2, 0.1),
			-- 投げつけ（1.62）と振り抜き。C4 と同じ速さ（打つまで 1.15、打った後 0.63）で流し、復帰の終わりに来る所（1.84）で切る
			koma(meshy(393, 1.39, 1.84, nil, { 1.62 }), "Furi", 0.2, "Owari", 0, 0.08),
		},
		-- 石舟斎。受けて、深く沈んで捻り（0.23）、低い回転斬りが前を通る所（0.32）で斬る（1114）。斬ってから 0.2 秒（zan 0.52）までは
		-- C4 と同じ速さ（1.0）
		Katana = {
			koma(ugoki(1123, 0.3), "Tame", 0, "Tame", 0.4, 0.1),
			koma(
				{ clip = 1114, from = 0, to = 0.94, strip = "xz", utsu = { 0.32 }, kamae = 0.23, zan = 0.52 },
				"Tame",
				0.4,
				"Owari",
				0,
				0.1
			),
		},
		-- 金鬼。受けて、大きく捻って溜め（0.4）、重い一周斬りが前を通る所（0.575）で斬る（1214）。溜めの終わりから斬って 0.2 秒
		-- （0.825）までは C4 と同じ速さ（1.25）で流し、残りを速めて、一周し終えて向き直る所（1.1）まで
		Zanbato = {
			koma(ugoki(1223, 0.3), "Tame", 0, "Tame", 0.4, 0.1),
			koma({ clip = 1214, from = 0, to = 0.4, strip = "xz" }, "Tame", 0.4, "Furi", 0.44, 0.1),
			koma(
				{ clip = 1214, from = 0.4, to = 0.825, strip = "xz", utsu = { 0.575 } },
				"Furi",
				0.44,
				"Fukki",
				0.444,
				0.05
			),
			koma({ clip = 1214, from = 0.825, to = 1.1, strip = "xz" }, "Fukki", 0.444, "Owari", 0, 0.05),
		},
	} :: { [string]: { CounterKoma } }
end

-- 取得元を並べる順。武器種の項目、奥義、下忍の項目（待機と移動を除く）
local MESHY_BUKISHU = { "Shuriken", "Katana", "Doku", "Zanbato", "Makimono", "Gofu", "Efude", "Taikyoku" }
local BUKISHU_ITEMS = {
	"Attack",
	"ChargeKogeki",
	"Guard",
	"GuardHit",
	"GuardCounter",
	"KinkyuKaihi",
	"Flinch",
	"Down",
	"GetUp",
}
local MESHY_OUGI = { "Katon", "PoisonShuriken", "MutoDori", "Kinton" }
local MESHY_GENIN = { "Attack", "Flinch", "Knockback", "Launch", "Down", "GetUp" }

-- 体 body（省くと R15）の行動のモーションの ID。通常攻撃とチャージ攻撃は step（段か C の番号）で引く。無ければ 0
function Motions.actionOf(bukishu: string, action: string, step: number?, body: Body?): number
	local motions = bukishuListOf(body)[bukishu]
	if not motions then
		return 0
	end
	local value = (motions :: any)[action]
	if type(value) == "table" then
		return value[step or 1] or 0
	end
	return if type(value) == "number" then value else 0
end

-- 行動のモーションを重ねる優先度（Enum.AnimationPriority の名前）。
-- 待機と移動（Animate の Idle・Movement）より上にし、被弾の反応は攻撃より上にする
export type Priority = "Action" | "Action2"

-- 被弾の反応の行動
local REACTIONS = { Flinch = true, Kizetsu = true, Down = true, GetUp = true, GuardHit = true, GuardWare = true }
-- 行動が続く間くり返すモーション。ガードは離すまで続く
local LOOPED = { Guard = true }

-- キャラクターの体 body（省くと R15）の行動で再生するモーションの ID。奥義（Ougi）はキャラクターの奥義の項目から、
-- ほかはキャラクターの武器種の項目から step で引く（ガードカウンターは専用の項目か GUARD_COUNTER の項目。itemOf）。無ければ 0
function Motions.forAction(characterId: string, action: string, step: number?, body: Body?): number
	local character = Characters.get(characterId)
	if not character then
		return 0
	end
	if action == "Ougi" then
		return if character.ougi then ougiListOf(body)[character.ougi] or 0 else 0
	end
	if not character.bukishu then
		return 0
	end
	local item, itemStep = itemOf(action, step)
	return Motions.actionOf(character.bukishu, item, itemStep, body)
end

-- 上忍か首領の型のモーションを引く武器種。キャラクターの武器種（無ければ KATA_BUKISHU）
local function kataBukishuOf(characterId: string): string
	local character = Characters.get(characterId)
	return if character and character.bukishu then character.bukishu else Motions.KATA_BUKISHU
end

-- 上忍か首領 characterId の体 body のキャラクターごとの型の項目（BoneKata。武器種の決まっていない NPC は BoneKataKatana）。
-- 骨の体だけで、無ければ nil。仮の役の人物の型（Config.luau の Kata 節の Kari。#194）は項目を持たない（動きは Ugoki.luau）
function Motions.ownKataOf(characterId: string, kataId: string, body: Body?): OwnKata?
	if body ~= "Bone" then
		return nil
	end
	local list = Motions.BoneKata[characterId]
	if not list then
		local character = Characters.get(characterId)
		list = if character and character.bukishu then nil else Motions.BoneKataKatana
	end
	return if list then list[kataId] else nil
end

-- 敵のガードの構え（#108 の PM判断 2026-11-04 20:48）で、上忍か首領 characterId の体 body（省くと R15）に流すモーションと区間。
-- プレイヤーのガードの項目を、キャラクターの武器種（無ければ KATA_BUKISHU）から引いて流用する。ID が 0 の体は nil（流さない）
function Motions.kamaeOf(characterId: string, body: Body?): (string?, MeshySource?)
	local bukishu = kataBukishuOf(characterId)
	return Motions.contentOf(Motions.actionOf(bukishu, "Guard", nil, body)), Motions.sourceOf(bukishu, "Guard")
end

-- 上忍か首領の体 body（省くと R15）の型で再生するモーションの ID。キャラクターごとの型（ownKataOf）があればその ID、
-- 無ければキャラクターの武器種（無ければ KATA_BUKISHU）の行動の項目から、型の行動と段で引く。項目の無い型は 0
function Motions.forKata(characterId: string, kataId: string, body: Body?): number
	local own = Motions.ownKataOf(characterId, kataId, body)
	if own then
		return own.id
	end
	local entry = Motions.Kata[kataId]
	if not entry then
		return 0
	end
	return Motions.actionOf(kataBukishuOf(characterId), entry.action, entry.step, body)
end

-- 武器種の行動の項目の取得元（区間）。通常攻撃とチャージ攻撃は step（段か C の番号。省くと1）で引く。無ければ nil
function Motions.sourceOf(bukishu: string, action: string, step: number?): MeshySource?
	local sources = Motions.MeshySources.Bukishu[bukishu]
	local value = if sources then (sources :: any)[action] else nil
	if type(value) ~= "table" then
		return nil
	end
	if value.clip == nil then
		return value[step or 1]
	end
	return value
end

-- キャラクターの行動のモーションの取得元。forAction と同じ項目（奥義はキャラクターの奥義、ほかは武器種の項目）を引く。無ければ nil
function Motions.sourceForAction(characterId: string, action: string, step: number?): MeshySource?
	local character = Characters.get(characterId)
	if not character then
		return nil
	end
	if action == "Ougi" then
		return if character.ougi then Motions.MeshySources.Ougi[character.ougi] else nil
	end
	if not character.bukishu then
		return nil
	end
	return Motions.sourceOf(character.bukishu, itemOf(action, step))
end

-- 骨の体の上忍と首領の型で流すモーションの ID を、重なりなく小さい順に返す（クライアントの読み込みの先回りに使う。#108）
function Motions.kataIds(): { number }
	local found: { [number]: boolean } = {}
	for _, list in Motions.BoneKata do
		for _, entry in list do
			found[entry.id] = true
		end
	end
	for _, entry in Motions.BoneKataKatana do
		found[entry.id] = true
	end
	local ids: { number } = {}
	for id in found do
		if id > 0 then
			table.insert(ids, id)
		end
	end
	table.sort(ids)
	return ids
end

-- 上忍か首領の体 body（省くと R15）の型のモーションの取得元。forKata と同じ項目（キャラクターごとの型か、流用する武器種の
-- 行動の項目）を引く。無ければ nil
function Motions.sourceForKata(characterId: string, kataId: string, body: Body?): MeshySource?
	local own = Motions.ownKataOf(characterId, kataId, body)
	if own then
		return own.source
	end
	local entry = Motions.Kata[kataId]
	if not entry then
		return nil
	end
	return Motions.sourceOf(kataBukishuOf(characterId), entry.action, entry.step)
end

-- 武器種の行動の項目の名前（取得元の項目の名前と同じ。"Shuriken Attack 1"・"Katana Guard"）。
-- 通常攻撃とチャージ攻撃は段（省くと1）を付ける。項目が無ければ nil
function Motions.labelOf(bukishu: string, action: string, step: number?): string?
	local sources = Motions.MeshySources.Bukishu[bukishu]
	local value = if sources then (sources :: any)[action] else nil
	if type(value) ~= "table" then
		return nil
	end
	if value.clip == nil then
		local index = step or 1
		return if value[index] then `{bukishu} {action} {index}` else nil
	end
	return `{bukishu} {action}`
end

-- キャラクターの行動の項目の名前。奥義は "Ougi <奥義の ID>"、ほかは武器種の項目の名前（labelOf）。項目が無ければ nil
function Motions.actionLabelOf(characterId: string, action: string, step: number?): string?
	local character = Characters.get(characterId)
	if not character then
		return nil
	end
	if action == "Ougi" then
		local ougi = character.ougi
		return if ougi and Motions.MeshySources.Ougi[ougi] then `Ougi {ougi}` else nil
	end
	if not character.bukishu then
		return nil
	end
	return Motions.labelOf(character.bukishu, itemOf(action, step))
end

-- 上忍か首領の型が流用する、武器種の行動の項目の名前（窓口の SetMotion の差し替えの鍵。キャラクターごとの型も、差し替えるときは
-- この名前で当たる）。項目の無い型は nil
function Motions.kataLabelOf(characterId: string, kataId: string): string?
	local entry = Motions.Kata[kataId]
	if not entry then
		return nil
	end
	return Motions.labelOf(kataBukishuOf(characterId), entry.action, entry.step)
end

-- 窓口の SetMotion の差し替え tests の鍵。R15 の体（省いたとき）は項目の名前のまま、骨の体は "<項目の名前>@Bone"。
-- 体ごとに別の差し替えにし、一方の体の差し替えをもう一方の体では使わない（#16 の PM判断 2026-10-29 17:45）
function Motions.testKeyOf(label: string, body: Body?): string
	return if body == "Bone" then `{label}@Bone` else label
end

-- 窓口の SetMotion で差し替えた行動のモーション tests を、体 body（省くと R15）の項目 label の ID id と取得元 source に当てる。
-- 差し替えた項目なら差し替えの ID と区間（from と to が無ければ丸ごとの nil）と一時 ID（無ければ nil）を返し、
-- ほかの項目はそのまま返す
function Motions.withTest(
	tests: { [string]: MotionTest }?,
	label: string?,
	id: number,
	source: MeshySource?,
	body: Body?
): (number, MeshySource?, string?)
	local test = if tests and label then tests[Motions.testKeyOf(label, body)] else nil
	if not test then
		return id, source, nil
	end
	local content = if Motions.isTempContent(test.content) then test.content else nil
	local from, to = test.from, test.to
	if from and to then
		return test.id,
			{ clip = 0, from = from, to = to, strip = if source then source.strip else "xz", utsu = test.utsu },
			content
	end
	return test.id, nil, content
end

-- Animation.AnimationId に入れる文字列。一時 ID temp があればそれ、無ければ ID の rbxassetid://。ID が 0 以下なら nil（流さない）
function Motions.contentOf(id: number, temp: string?): string?
	if temp then
		return temp
	end
	return if id > 0 then `rbxassetid://{id}` else nil
end

-- 待機と移動の項目 kind（LocomotionAnimations の鍵。Idle・Walk など）の、Animation.AnimationId に入れる文字列。
-- 体の Animate にある ID animateId があればそれ、無ければ（骨の体には Animate が無い。#139）Ninja パックの中のアニメーション
-- （LocomotionAnimations の1つ目）。骨の体は HumanoidRigDescription で R15 のモーションを骨へ移すので、同じ ID を流せる。
-- イベントシーンの役者が使う。項目に無い kind は nil
function Motions.locomotionContentOf(kind: string, animateId: string?): string?
	if animateId and animateId ~= "" then
		return animateId
	end
	local ids = Motions.LocomotionAnimations[kind]
	return if ids and ids[1] then Motions.contentOf(ids[1]) else nil
end

-- キャラクター characterId の体 body の行動 action（段 step）で流すモーションと区間を選ぶ。窓口の差し替え tests を当て、
-- Animation.AnimationId に入れる文字列（流さなければ nil）と取得元の区間（nil は丸ごと）を返す。
-- 体の ID が 0 の項目は、もう一方の体の ID に代えずに流さない（MotionController が使う）
function Motions.chooseAction(
	tests: { [string]: MotionTest }?,
	characterId: string,
	action: string,
	step: number?,
	body: Body
): (string?, MeshySource?)
	local id, source, temp = Motions.withTest(
		tests,
		Motions.actionLabelOf(characterId, action, step),
		Motions.forAction(characterId, action, step, body),
		Motions.sourceForAction(characterId, action, step),
		body
	)
	return Motions.contentOf(id, temp), source
end

-- 上忍か首領 characterId の体 body の型 kataId で流すモーションと区間を選ぶ（chooseAction と同じ選び方。JoninKotaiService が使う）
function Motions.chooseKata(
	tests: { [string]: MotionTest }?,
	characterId: string,
	kataId: string,
	body: Body
): (string?, MeshySource?)
	local id, source, temp = Motions.withTest(
		tests,
		Motions.kataLabelOf(characterId, kataId),
		Motions.forKata(characterId, kataId, body),
		Motions.sourceForKata(characterId, kataId, body),
		body
	)
	return Motions.contentOf(id, temp), source
end

-- 武器種 bukishu のガードカウンターの区間の列を、行動の長さ duration の案の時間割で秒に直す（無ければ nil）。
-- 演出の案 enshutsu が C4 参考案か閃きの案（動きは C4 参考案と同じ。GuardCounterEnshutsu.ugokiOf）なら BoneCounterRenzokuC4
-- （その武器種に無ければ現行の列）、省くと現行の列
local function counterRenzokuOf(
	bukishu: string,
	duration: number?,
	enshutsu: GuardCounterEnshutsu.Enshutsu?
): { RenzokuKoma }?
	local list = (if GuardCounterEnshutsu.ugokiOf(enshutsu) == "C4" then Motions.BoneCounterRenzokuC4[bukishu] else nil)
		or Motions.BoneCounterRenzoku[bukishu]
	if not list then
		return nil
	end
	local kugiri = GuardCounterJikan.kugiriOf(GuardCounterJikan.anOfDuration(duration))
	local renzoku: { RenzokuKoma } = {}
	for index, koma in list do
		renzoku[index] = {
			source = koma.source,
			hajime = GuardCounterJikan.tokiOf(kugiri, koma.karaDan, koma.kara),
			owari = GuardCounterJikan.tokiOf(kugiri, koma.madeDan, koma.made),
			utsuAt = if koma.source.utsu then { kugiri.Hantei } else nil,
			fade = koma.fade,
		}
	end
	return renzoku
end

-- キャラクター characterId の体 body の行動 action を区間の列で流すときの列（奥義は BoneOugiRenzoku、ガードカウンターは
-- BoneCounterRenzoku を行動の長さ duration の案に合わせたもの。演出の案 enshutsu が C4 参考案なら BoneCounterRenzokuC4、省くと現行）。
-- 列の無い行動と、窓口の SetMotion で差し替えた項目は nil（1本の区間で流す。MotionController が使う）
function Motions.renzokuOf(
	tests: { [string]: MotionTest }?,
	characterId: string,
	action: string,
	body: Body,
	duration: number?,
	enshutsu: GuardCounterEnshutsu.Enshutsu?
): { RenzokuKoma }?
	if body ~= "Bone" then
		return nil
	end
	local character = Characters.get(characterId)
	local list: { RenzokuKoma }? = nil
	if action == "Ougi" then
		list = if character and character.ougi then Motions.BoneOugiRenzoku[character.ougi] else nil
	elseif action == "GuardCounter" then
		list = if character and character.bukishu then counterRenzokuOf(character.bukishu, duration, enshutsu) else nil
	end
	if not list then
		return nil
	end
	local label = Motions.actionLabelOf(characterId, action, nil)
	if tests and label and tests[Motions.testKeyOf(label, body)] then
		return nil
	end
	return list
end

-- 区間の列 list を長さ duration の行動に合わせる倍率（列の秒に掛ける）。長さが分からなければ 1
function Motions.renzokuScaleOf(list: { RenzokuKoma }, duration: number?): number
	local base = list[#list].owari
	if not duration or duration <= 0 or duration == math.huge or base <= 0 then
		return 1
	end
	return duration / base
end

-- 区間の列 list（秒に倍率 scale を掛ける）を、行動を始めてから elapsed 秒たって流し始めるときの予定。終わった区間は入れず（経過の分を
-- 飛ばす）、流している途中の区間は machi が 0 以下（その分だけ進めた位置から流す）、これからの区間は machi 秒待ってから流す
export type RenzokuYotei = {
	item: RenzokuKoma,
	machi: number,
}

function Motions.renzokuYoteiOf(list: { RenzokuKoma }, scale: number, elapsed: number): { RenzokuYotei }
	local yotei: { RenzokuYotei } = {}
	for _, item in list do
		if item.owari * scale > elapsed then
			table.insert(yotei, { item = item, machi = item.hajime * scale - elapsed })
		end
	end
	return yotei
end

-- キャラクターが体 body（省くと R15）の行動で使うモーションの ID を、重なりなく小さい順に返す（読み込みの先回りに使う）
function Motions.idsOf(characterId: string, body: Body?): { number }
	local character = Characters.get(characterId)
	local found: { [number]: boolean } = {}
	local function add(id: number?)
		if id and id > 0 then
			found[id] = true
		end
	end
	if character and character.bukishu then
		for _, value in (bukishuListOf(body)[character.bukishu] or {}) :: any do
			if type(value) == "table" then
				for _, id in value do
					add(id)
				end
			else
				add(value)
			end
		end
	end
	if character and character.ougi then
		add(ougiListOf(body)[character.ougi])
	end
	local ids = {}
	for id in found do
		table.insert(ids, id)
	end
	table.sort(ids)
	return ids
end

-- 行動のモーションを流すトラックを、そのモーションの ID で読み込んだトラック loaded から選ぶ。前の行動のトラック previous
-- （重ねて移りながら止める）でも、まだ止めきっていないトラック（nokotteiru が true。前の前の行動のトラックが重みを残して
-- 消えかけている間）でもない1本目を返し、無ければ nil（呼び出し側がもう1本読み込む）。同じクリップを使う項目の行動が
-- 続くとき（刀の通常攻撃の1段目と2段目、ガードで受け直した硬直）に
-- 1本のトラックのままだと、前の行動の姿から重ねて移れず、次の区間の頭へ跳ぶので、同じ ID の2本を代わる代わる使う。
-- 間に別のクリップの行動を挟んでも、消えかけのトラックは選ばない（手裏剣セットの C6 の直後にガードから反撃すると、C6 と
-- 反撃は同じクリップなので、C6 の消えかけの姿が反撃の区間の頭へ跳ぶ。#56）
function Motions.reusableTrackOf<T>(loaded: { T }, previous: T?, nokotteiru: ((track: T) -> boolean)?): T?
	for _, track in loaded do
		if track ~= previous and not (nokotteiru and nokotteiru(track)) then
			return track
		end
	end
	return nil
end

function Motions.priorityOf(action: string): Priority
	return if REACTIONS[action] then "Action2" else "Action"
end

function Motions.isLooped(action: string): boolean
	return LOOPED[action] == true
end

-- 長さ length（秒）のモーションを、長さ duration（秒）の行動に合わせる再生の速さ。
-- 長さの分からないモーションと、終わりの決まっていない行動（ガード）は 1
function Motions.playbackSpeed(length: number, duration: number?): number
	if length <= 0 or duration == nil or duration <= 0 or duration == math.huge then
		return 1
	end
	return length / duration
end

-- 区間の端（クリップの頭と終わり）とみなす幅（秒）。取得元の長さ（Meshy の GLB から読んだ値）と、
-- Roblox に公開したトラックの長さのずれを吸収する
local SEGMENT_EDGE = 0.05

-- 構えに入ったコマ（hari）に着く時刻（最初の判定の時刻に対する割合）。溜めの姿の表（hito_jin_tame.py の TSUKU）と同じ
local TSUKU = 0.38

-- 打つコマ utsu（クリップの秒）を判定の時刻 times（行動の秒）に順に合わせた、区間 start〜stop の折れ線の節。
-- 頭の (0, start) と終わりの (duration, stop) を含む。行動の時刻とクリップの秒がどちらも前の節より進み、行動の終わりと区間の
-- 終わりより手前の打つコマだけを使う（使えない打つコマは飛ばし、次の打つコマはそのまま次の判定の時刻に合わせる）。
-- 打つコマか判定の時刻が無いか、行動の長さが分からないか終わりが無い、使える打つコマが無いときは nil（等速）
local function knotsOf(
	source: MeshySource,
	times: { number }?,
	start: number,
	stop: number,
	duration: number?
): { Knot }?
	local utsu = source.utsu
	if not utsu or not times or duration == nil or duration <= 0 or duration == math.huge then
		return nil
	end
	local knots: { Knot } = { { at = 0, clip = start } }
	-- 振りかぶり切ったコマから最初の打つコマまでは等速。その前を準備に引き伸ばす
	local kamae, first, firstAt = source.kamae, utsu[1], times[1]
	if kamae and first and firstAt and kamae > start and kamae < first and firstAt - (first - kamae) > 0 then
		local furu = firstAt - (first - kamae)
		local hari = source.hari
		if hari and hari > start and hari < kamae and firstAt * TSUKU < furu then
			table.insert(knots, { at = firstAt * TSUKU, clip = hari })
		end
		table.insert(knots, { at = furu, clip = kamae })
	end
	for index, clip in utsu do
		local at = times[index]
		if at == nil then
			break
		end
		local last = knots[#knots]
		if at > last.at and at < duration and clip > last.clip and clip < stop then
			table.insert(knots, { at = at, clip = clip })
		end
	end
	if #knots == 1 then
		return nil
	end
	-- 最後の打つコマから振り抜き切るコマまでは等速。その後を残りの時間で戻す
	local zan, last = source.zan, knots[#knots]
	if zan and zan > last.clip and zan < stop and last.at + (zan - last.clip) < duration then
		table.insert(knots, { at = last.at + (zan - last.clip), clip = zan })
	end
	table.insert(knots, { at = duration, clip = stop })
	return knots
end

-- 長さ length（秒）のトラックを、取得元の区間 source（nil は丸ごと）で、長さ duration（秒）の行動に合わせて流すときの区間と速さ。
-- 区間はトラックの長さに収め、端から SEGMENT_EDGE 以内はクリップの端にそろえる。区間の長さが 0 になれば丸ごとにする。
-- 速さは区間の長さを行動の長さで割ったもの（playbackSpeed。行動の長さが分からないときと終わりの無い行動は等速）。
-- 長さの分からないトラック（読み込みの前）は丸ごとの等速とし、長さが分かってから決め直す。
-- 判定の時刻 times（行動の開始からの秒。早い順。KogekiYotei.timesOf）を渡し、取得元に打つコマ（utsu）があれば、打つコマが
-- 判定の時刻に来る折れ線の節（knots）を付ける（knotsOf）。times を渡さなければ今までどおり等速（上忍と首領の型・下忍）
function Motions.segmentOf(source: MeshySource?, length: number, duration: number?, times: { number }?): Segment
	if length <= 0 then
		return { start = 0, stop = 0, speed = 1, whole = true }
	end
	local start, stop = 0, length
	if source then
		start = math.clamp(source.from, 0, length)
		stop = math.clamp(source.to, start, length)
		if start <= SEGMENT_EDGE then
			start = 0
		end
		if stop >= length - SEGMENT_EDGE then
			stop = length
		end
		if stop <= start then
			start, stop = 0, length
		end
	end
	local knots = if source then knotsOf(source, times, start, stop, duration) else nil
	return {
		start = start,
		stop = stop,
		speed = Motions.playbackSpeed(stop - start, duration),
		whole = start == 0 and stop == length and knots == nil,
		knots = knots,
	}
end

-- 区間 segment を流し始めてから elapsed 秒（実時間。行動の開始からの秒）たった位置（クリップの頭からの秒）。
-- 区間の頭から速さの分だけ進め、終わりで止める。折れ線（knots）なら、elapsed を挟む節の間で比べて求める
function Motions.segmentPosition(segment: Segment, elapsed: number): number
	local knots = segment.knots
	if not knots then
		return math.min(segment.start + math.max(elapsed, 0) * segment.speed, segment.stop)
	end
	local at = math.max(elapsed, 0)
	for index = 2, #knots do
		local before, after = knots[index - 1], knots[index]
		if at < after.at then
			return before.clip + (at - before.at) * (after.clip - before.clip) / (after.at - before.at)
		end
	end
	return segment.stop
end

-- 区間 segment を流し始めてから elapsed 秒たったときに流す速さ（クリップの秒 ÷ 行動の秒）と、次に速さを変える行動の時刻。
-- 等速の区間と、折れ線の最後の区切り（最後の打つコマから区間の終わりまで）に入った後は、次の時刻が nil
function Motions.segmentPiece(segment: Segment, elapsed: number): (number, number?)
	local knots = segment.knots
	if not knots then
		return segment.speed, nil
	end
	local at = math.max(elapsed, 0)
	for index = 2, #knots - 1 do
		local after = knots[index]
		if at < after.at then
			local before = knots[index - 1]
			return (after.clip - before.clip) / (after.at - before.at), after.at
		end
	end
	local before, after = knots[#knots - 1], knots[#knots]
	return (after.clip - before.clip) / (after.at - before.at), nil
end

-- 折れ線の区間 segment を、経過 elapsed のフレームで置き直すときの位置と、dt 秒後（次のフレーム）の位置へちょうど着く速さ。
-- 節をまたぐフレームは、またいだ先の位置までの平均の速さにする（前の区切りの速さのまま節を通り過ぎ、次のフレームで
-- 置き直して戻ることが無いように。2026-10-30 の Studio で C5 の1回目が 0.06 秒ほど戻った）。
-- last は最後の区切り（最後の打つコマから区間の終わりまで）か等速の区間に入ったか（入ったらその速さのまま流してよい）
function Motions.segmentStep(segment: Segment, elapsed: number, dt: number): (number, number, boolean)
	local position = Motions.segmentPosition(segment, elapsed)
	local speed, nextAt = Motions.segmentPiece(segment, elapsed)
	if nextAt == nil then
		return position, speed, true
	end
	if dt > 0 and elapsed + dt > nextAt then
		speed = (Motions.segmentPosition(segment, elapsed + dt) - position) / dt
	end
	return position, speed, false
end

-- 打つコマを書いた技で、重ねて移る秒数の下限（秒）。60 fps の2コマ。1コマで前の姿から跳ばないように残す
Motions.STRIKE_FADE_MIN = 1 / 30

-- 行動のモーションを、行動の開始から elapsed 秒たって流し始めるときに重ねて移る秒数（前の行動のトラックを止めるときも同じ秒数）。
-- 取得元 source に打つコマがあり、判定の時刻 times があれば、最初の判定の時刻に打つ姿の重みが満ちるよう、そこまでの残り
-- （times[1] − elapsed）に縮める。下限は STRIKE_FADE_MIN（判定の時刻を過ぎてから知った攻撃も、今の姿へ2コマで移る）、
-- 上限は fade。打つコマの無い項目と判定の無い行動は fade のまま
function Motions.fadeOf(source: MeshySource?, times: { number }?, elapsed: number?, fade: number): number
	if not source or not source.utsu or #source.utsu == 0 or not times or not times[1] then
		return fade
	end
	return math.clamp(times[1] - (elapsed or 0), math.min(Motions.STRIKE_FADE_MIN, fade), fade)
end

-- 下忍のモーションの項目か
function Motions.isGeninItem(item: unknown): boolean
	return type(item) == "string" and table.find(Motions.GENIN_ITEMS, item) ~= nil
end

-- 下忍のモーションの項目の、体 body（省くと R15）で流す ID。項目でなければ 0。骨の体の攻撃と被弾の反応は Motions.BoneGenin から
-- 引く。ただし窓口の SetGeninMotion で差し替えた項目は、骨の体にも差し替えた ID を流す（候補を骨の体でも試せるように）
function Motions.geninIdOf(item: string, body: Body?): number
	-- 倒れる項目は骨の体だけにある（R15 の体は物理で倒れ込む。窓口の差し替えの項目にも入れない）
	if item == "Taore" or item == "TaoreChakuchi" then
		return if body == "Bone" then Motions.BoneGenin[item] else 0
	end
	if not Motions.isGeninItem(item) then
		return 0
	end
	local bone = body == "Bone" and not Motions.isGeninLocomotion(item) and Motions.GeninTests[item] == nil
	local id = if bone then Motions.BoneGenin[item] else (Motions.Genin :: any)[item]
	return if type(id) == "number" then id else 0
end

-- 窓口の SetGeninMotion で差し替えた下忍の項目の区間（項目ごと）。false は丸ごと流す。
-- 差し替えていない項目は取得元（MeshySources.Genin）の区間で流す
Motions.GeninTests = {} :: { [string]: MeshySource | false }

-- 窓口の SetGeninMotion で一時 ID に差し替えた下忍の項目（項目ごと）。公開していないクリップを
-- KeyframeSequenceProvider:RegisterKeyframeSequence で登録した一時 ID で試す用。あれば項目の ID より先に使う
Motions.GeninTestContents = {} :: { [string]: string }

-- 下忍のモーションの項目の ID を差し替える（窓口の SetGeninMotion。サーバーを止めるまで続く）。
-- 差し替えた項目は区間 source（省くと丸ごと）で流し、一時 ID の差し替えは外す。項目でなければ false
function Motions.setGeninId(item: string, id: number, source: MeshySource?): boolean
	if not Motions.isGeninItem(item) then
		return false
	end
	(Motions.Genin :: any)[item] = id
	Motions.GeninTestContents[item] = nil
	Motions.GeninTests[item] = if source then source else false
	return true
end

-- 一時 ID か。RegisterKeyframeSequence が返す 32 桁の16進の文字列（2026-10-17 の Studio）と、rbxtemp:// と数字の形を受け付ける
function Motions.isTempContent(value: unknown): boolean
	if type(value) ~= "string" then
		return false
	end
	return (#value == 32 and string.match(value, "^%x+$") ~= nil) or string.match(value, "^rbxtemp://%d+$") ~= nil
end

-- 下忍のモーションの項目を一時 ID content に差し替える（窓口の SetGeninMotion。サーバーを止めるまで続く）。
-- 区間 source（省くと丸ごと）で流す。項目でないか一時 ID でなければ false
function Motions.setGeninContent(item: string, content: string, source: MeshySource?): boolean
	if not Motions.isGeninItem(item) or not Motions.isTempContent(content) then
		return false
	end
	Motions.GeninTestContents[item] = content
	Motions.GeninTests[item] = if source then source else false
	return true
end

-- 下忍のモーションの項目の、体 body（省くと R15）で Animation.AnimationId に入れる文字列。一時 ID に差し替えた項目は
-- どちらの体もその一時 ID、ほかは項目の ID（rbxassetid://。geninIdOf）。ID が 0 か項目でなければ nil
function Motions.geninContentOf(item: string, body: Body?): string?
	local temp = Motions.GeninTestContents[item]
	if temp then
		return temp
	end
	local id = Motions.geninIdOf(item, body)
	return if id > 0 then `rbxassetid://{id}` else nil
end

-- 下忍のモーションの項目の、体 body（省くと R15）で流す取得元（区間）。窓口で差し替えた項目は、どちらの体も差し替えの区間
-- （丸ごとなら nil）。骨の体は Motions.BoneGeninSources。待機と移動（Ninja パック）と、項目でなければ nil
function Motions.geninSourceOf(item: string, body: Body?): MeshySource?
	local test = Motions.GeninTests[item]
	if test ~= nil then
		return if test then test else nil
	end
	if body == "Bone" then
		return Motions.BoneGeninSources[item]
	end
	return Motions.MeshySources.Genin[item]
end

-- 下忍のモーションの項目を重ねる優先度
function Motions.geninPriorityOf(item: string): GeninPriority
	return GENIN_PRIORITIES[item] or "Action"
end

-- 待機と移動の項目か（くり返し流す）
function Motions.isGeninLocomotion(item: string): boolean
	return item == "Idle" or item == "Run"
end

-- 下忍の体に流す待機か移動の項目。今流している項目 current（止めていれば nil）と、体の水平の速さ speed（スタッド/秒）、
-- 止まってからの秒数 stillFor で決める。speed が threshold を超えたら移動にする。超えなければ待機にするが、移動を流している体は、
-- 止まってから delay 秒たつまで移動のままにする（考える間隔ごとの歩き直しの間の短い止まりで、走りを流し直さないように）
function Motions.geninLocomotionOf(
	current: string?,
	speed: number,
	stillFor: number,
	threshold: number,
	delay: number
): string
	if speed > threshold then
		return "Run"
	end
	if current == "Run" and stillFor < delay then
		return "Run"
	end
	return "Idle"
end

-- 移動のモーションを流す速さ。体の歩く速さ walkSpeed を、モーションを等速で流したときに見合う速さ runSpeed で割る。
-- どちらかが 0 以下なら等速
function Motions.geninRunPlaybackOf(walkSpeed: number, runSpeed: number): number
	if walkSpeed <= 0 or runSpeed <= 0 then
		return 1
	end
	return walkSpeed / runSpeed
end

-- 反応（Hanno）の状態の種類 kind（Flinch・Air・Down・GetUp。反応の最中でなければ nil）と、飛んでいる間の反応 reaction
-- （Config.luau の Reaction）、倒している倒れるモーションの項目 taore から引く、下忍の被弾の反応のモーションの項目。打ち上げで
-- 飛んでいれば Launch、ほかの飛び方は Knockback。反応の最中でなければ nil
function Motions.geninReactionOf(kind: string?, reaction: string?, taore: string?): string?
	if kind == "Flinch" then
		return "Flinch"
	elseif kind == "Air" then
		return if reaction == "Launch" then "Launch" else "Knockback"
	elseif kind == "Down" then
		return taore or "Down"
	elseif kind == "GetUp" then
		return "GetUp"
	end
	return nil
end

-- 反応の状態の種類が previousKind から kind に変わったときに、被弾の反応のモーションを流し直すか。
-- のけぞりと飛んでいる間は、状態が変わるたび（攻撃を受けるたび）に流し直す。ダウン・起き上がり・反応の終わりは、
-- 種類が変わったときだけにする（倒れている間に倒されて倒れたまま残すときは、ダウンのモーションを続ける）
function Motions.geninReactionRestarts(previousKind: string?, kind: string?): boolean
	if kind == "Flinch" or kind == "Air" then
		return true
	end
	return kind ~= previousKind
end

-- 被弾の反応のモーションを、流している項目 previous（流していなければ nil）から item（止めるなら nil）へ移すときに
-- 重ねる秒数。吹き飛び・打ち上げからダウンへ移るときだけ landFade、ほかは actionFade（#88）。
-- Hanno は着地の瞬間に根元の部品を仰向けに回すので、重ねている間は飛ぶ反り（胴 39〜76 度）が仰向けの 90 度に足され、
-- 胴が回りすぎて床へ沈む見込み（2026-10-17 の測定）。重ねずに切り替えて比べる（PM判断 2026-10-17）
function Motions.geninReactionFadeOf(previous: string?, item: string?, actionFade: number, landFade: number): number
	if item == "Down" and (previous == "Knockback" or previous == "Launch") then
		return landFade
	end
	return actionFade
end

-- 反応の状態の種類 kind のときの、待機と移動のモーションの流し方。反応の最中でなければ体の速さで選ぶ（Speed）。
-- のけぞりと起き上がりの間は、その場で止めているので待機にする（Idle）。飛んでいる間と倒れている間は流さない（None）
function Motions.geninLocomotionMode(kind: string?): GeninLocomotionMode
	if kind == nil then
		return "Speed"
	elseif kind == "Air" or kind == "Down" then
		return "None"
	end
	return "Idle"
end

-- 取得元の項目を、武器種（MESHY_BUKISHU の順）の行動の項目と段、奥義、下忍の項目の順に並べて返す。
-- group（武器種の名前・Ougi・Genin）を渡すとその項目だけにする（知らない名前なら空）。id は今の一覧（Bukishu・Ougi・Genin）の
-- R15 の体の ID、boneId は骨の体の一覧（BoneBukishu・BoneOugi）の ID（下忍は nil）
function Motions.meshySlots(group: string?): { MeshySlot }
	local slots: { MeshySlot } = {}
	local function add(
		slotGroup: string,
		item: string,
		step: number?,
		source: MeshySource?,
		id: number,
		boneId: number?
	)
		if source and (group == nil or group == slotGroup) then
			table.insert(
				slots,
				{ group = slotGroup, item = item, step = step, source = source, id = id, boneId = boneId }
			)
		end
	end
	for _, bukishu in MESHY_BUKISHU do
		local sources = Motions.MeshySources.Bukishu[bukishu]
		if not sources then
			continue
		end
		for _, item in BUKISHU_ITEMS do
			local value = (sources :: any)[item]
			if type(value) == "table" and value.clip == nil then
				-- 通常攻撃とチャージ攻撃は段ごと
				for step, source in value do
					add(
						bukishu,
						item,
						step,
						source,
						Motions.actionOf(bukishu, item, step),
						Motions.actionOf(bukishu, item, step, "Bone")
					)
				end
			else
				add(
					bukishu,
					item,
					nil,
					value,
					Motions.actionOf(bukishu, item),
					Motions.actionOf(bukishu, item, nil, "Bone")
				)
			end
		end
	end
	for _, ougi in MESHY_OUGI do
		add("Ougi", ougi, nil, Motions.MeshySources.Ougi[ougi], Motions.Ougi[ougi] or 0, Motions.BoneOugi[ougi] or 0)
	end
	for _, item in MESHY_GENIN do
		add("Genin", item, nil, Motions.MeshySources.Genin[item], Motions.geninIdOf(item))
	end
	return slots
end

-- 取得元の項目の名前（"Shuriken Attack 1"・"Ougi Katon"・"Genin Down"）
function Motions.meshySlotLabel(slot: MeshySlot): string
	local label = `{slot.group} {slot.item}`
	return if slot.step then `{label} {slot.step}` else label
end

-- 窓口の SetMotion で差し替えられる項目の名前か。武器種の行動の項目と奥義（下忍の項目は SetGeninMotion で差し替える）
function Motions.isTestLabel(label: unknown): boolean
	if type(label) ~= "string" then
		return false
	end
	for _, slot in Motions.meshySlots() do
		if slot.group ~= "Genin" and Motions.meshySlotLabel(slot) == label then
			return true
		end
	end
	return false
end

-- 取得元で使う Meshy のクリップの番号を、重なりなく小さい順に返す（Roblox へ公開するクリップの一覧）
function Motions.meshyClipIds(): { number }
	local found: { [number]: boolean } = {}
	for _, slot in Motions.meshySlots() do
		found[slot.source.clip] = true
	end
	local ids = {}
	for id in found do
		table.insert(ids, id)
	end
	table.sort(ids)
	return ids
end

return Motions
