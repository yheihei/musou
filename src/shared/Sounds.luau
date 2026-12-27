--!strict
-- 効果音の登録表と、拠点の制圧で鳴らす場面の判断。場面の名前から、Roblox のアセット ID と配布元と使用条件を引く。
-- 鳴らすのは SoundPlayer.luau、音量は Config.luau の Sound 節にある。Roblox の API は使わない。
--
-- - M1 は仮の効果音。M2 で開発者が選び直す（#138）。差し替えはこの表の ID を直すだけで済む
-- - ガード以降の場面（#138 で足した）も仮の効果音。Creator Store の名前・説明・タグから選んだ。まだ誰も聞いていない
-- - 素材は、Roblox が Pro Sound Effects と契約して Creator Store で配布しているものだけを使う。天気の音（#404）だけは、
--   Creator Store の作成者が Roblox（公式。creator id 1）の音を使う（roblox）。出撃の幕（#605）は、計算で作った音（jisaku）
-- - 名前（name）は Creator Store の名前のまま書く（同じ名前で ID の違う素材があるので、ID で見分ける）
-- - 拠点の制圧の音は kyotenSceneFor が、拠点の軍の変化と自分の軍から決める
-- - 素材の途中から鳴らす効果音は、鳴らし始めの位置を Config.luau の Sound 節の Hajime に置く（hajimeOf。SoundPlayer が使う）
-- - 祝賀・良報の短い歓声（OtoLogic の素材）はこの表に入れず、Kanki.luau と Config.luau の Kanki 節に置く
-- - 攻撃の振りの音は武器種ごとに替える（#138。#141 の PM判断 2026-11-01 16:07）。武器種から音の名前を引くのは bukishuOtoOf。
--   表に無い武器種（刃の手裏剣）は今までの音のまま。上忍と首領は武器種を問わず今までの音を鳴らす
-- - プレイヤーの攻撃が敵に当たった音は Meichu で始まる 9 本（自作。軽い刃物・軽い打撃・重い、の別テイク 3 本ずつ）。選び方は MeichuOto.luau
-- - 環境音（#338）は、BGM の場面（Bgm.luau の Scene）ごとの表 kankyo に、登録表の名前で置く。その場面の間だけ本人の画面で
--   鳴らす（鳴らし続ける音と、時々鳴らす音。SoundPlayer.setKankyo。場面はクライアントの BgmController が BGM と同じ判断で
--   渡す）。場所には依らない。今はロビーの庭の水・鳥・鹿威しだけ。アセット ID が 0 の効果音は、欄だけあって鳴らさない（aruKa）
-- - 天気の環境音（#404）は、天気（Tenki.luau の天気の名前）ごとの表 tenkiKankyo に置く（今は雨の音だけ）。出撃した区画の
--   範囲の中で、その天気の間だけ本人の画面で鳴らす（SoundPlayer.setKankyoTenki。クライアントの TenkiController が渡す）。
--   場面の環境音とは別の表で、場面の環境音の鳴り方は変えない。雨へ切り替わる時の雷は、光と同じ時刻に TenkiController が
--   画面の音として鳴らす（Config.luau の Tenki 節の Kaminari.Oto）

local Config = require("./Config")
local Gun = require("./Gun")

export type Definition = {
	id: number,
	-- Creator Store の素材の名前
	name: string,
	-- 長さ（秒）。読み込んだ Sound の TimeLength の値。鳴らし終えた Sound を消す時刻に使う。武器種ごとの攻撃の音は、まだ読み込んで
	-- 測っていないので Creator Store の説明の Duration の値（今までの素材では TimeLength と同じか長い）
	duration: number,
	-- 配布元
	source: string,
	-- 使用条件
	license: string,
}

local Sounds = {}

local PRO_SOUND_EFFECTS = "Pro Sound Effects（Roblox の Creator Store、作成者 ProSoundEffects）"
local PRO_SOUND_EFFECTS_LICENSE =
	"Roblox が Pro Sound Effects と契約して配布する効果音。Roblox の体験の中でだけ無料で使える"

local function proSoundEffects(id: number, name: string, duration: number): Definition
	return {
		id = id,
		name = name,
		duration = duration,
		source = PRO_SOUND_EFFECTS,
		license = PRO_SOUND_EFFECTS_LICENSE,
	}
end

local ROBLOX = "Roblox（Creator Store、作成者 Roblox。creator id 1）"
local ROBLOX_LICENSE = "Roblox が Creator Store で配布する音。Roblox の体験の中で無料で使える"

local function roblox(id: number, name: string, duration: number): Definition
	return {
		id = id,
		name = name,
		duration = duration,
		source = ROBLOX,
		license = ROBLOX_LICENSE,
	}
end

-- 素材を使わずに計算で作った音（作り方は assets/oto の中）
local function jisaku(id: number, name: string, duration: number): Definition
	return {
		id = id,
		name = name,
		duration = duration,
		source = "自作（計算で合成。assets/oto）",
		license = "このゲームのために作った音",
	}
end

local definitions: { [string]: Definition } = {
	-- 攻撃の空振り（通常攻撃を出したとき）
	Swing = proSoundEffects(9126013776, "Swish Med High End Sharp Swords Fast Punches (SFX)", 0.44),
	-- 上忍の攻撃が下忍に当たったとき
	Hit = proSoundEffects(9113520887, "Body Hit With Rubber Glove 7 (SFX)", 0.45),
	-- チャージ攻撃を出したとき
	ChargeKogeki = proSoundEffects(9120728815, "Whoosh Heavy Punches 1 (SFX)", 0.67),
	-- 奥義を出したとき
	Ougi = proSoundEffects(9117984812, "Pyro Fire Ball Burst 1 (SFX)", 3),
	-- プレイヤーが攻撃を受けたとき
	Hurt = proSoundEffects(9114739086, "Gut Hit 7 (SFX)", 0.48),
	-- 画面の決定
	Confirm = proSoundEffects(9126035527, "Switch Tones Single Percussive Hits Hard Att (SFX)", 0.36),
	-- 画面の取り消し
	Cancel = proSoundEffects(9119976843, "Temple Blocks Impact Single Soft Strikes 11 (SFX)", 0.74),
	-- プレイヤーがガードで攻撃を受けたとき（盾を剣で打つ金属音）
	Guard = proSoundEffects(9119072660, "Shield Clang As Hit Metal Sword Hubcap 1 (SFX)", 0.74),
	-- ガードカウンターの成功を確定したとき（#56 の PM判断 2026-11-09「シュピーン」。短く澄んだ刃物の金属音。名前と説明から選んだ。まだ誰も聞いていない）
	GuardCounterSeiko = proSoundEffects(9116197039, "Knife Shing 4 (SFX)", 0.6),
	-- 閃きの案の成功音の代役（#56 の PM判断 2026-11-10 22:42。本人「音が聞こえないのでもっと大きくて長い音にしたい」）。上の
	-- Knife Shing 4 は Studio で測ると実際の長さ 0.36 秒・聞こえるのは 0.05 秒ほどで、同じ時に鳴るガードの金属音の 1/4 ほどの大きさ
	-- だった。長く響く刃物の音に替える（測った長さ 1.77 秒、鳴り始め 0.15 秒・山 0.22 秒・0.5 秒ほどまで聞こえる。同じ音量での
	-- 山は Knife Shing 4 の約 2.5 倍）。名前と測った値から選んだ。まだ誰も聞いていない。本人が選んだ OtoLogic「俊敏13」を
	-- 登録するまでの代役
	GuardCounterSeikoNagai = proSoundEffects(9119076600, "Shing Ringy 2 (SFX)", 1.77),
	-- プレイヤーが緊急回避を出したとき（短い風切り）
	KinkyuKaihi = proSoundEffects(9120704940, "Whooshes Fast Wipes Quick Airy Slices 1 (SFX)", 0.35),
	-- プレイヤーがダウンしたとき（土の上に倒れる音）
	Down = proSoundEffects(9113469796, "Body Fall Dirt 4 (SFX)", 2.66),
	-- 自分の軍が拠点を制圧したとき（法螺貝）。右上の戦況報告の良報にも使い回す（#138。HokokuOto.luau）。歓声の素材を登録したら、
	-- どちらも歓声に替わる（Kanki.luau）
	Seiatsu = proSoundEffects(9113890073, "Conch Shell Long Notes Steady Blows 10 (SFX)", 2.88),
	-- 自分の軍の拠点が陥落したとき（太鼓の一打）。右上の戦況報告の悪報にも使い回す（#138。HokokuOto.luau）
	Kanraku = proSoundEffects(9125514393, "Drum Tom Tom Single Hits Bent Drum Head Stri (SFX)", 2.48),
	-- 秘計の発動の知らせ（銅鑼のような金属音の風切り）
	HikeiHatsudo = proSoundEffects(9114631053, "Gong Whoosh 2 (SFX)", 3.63),
	-- 画面のカーソル移動。ゲームパッドやキーの操作で、選んでいる部品が移ったとき（スイッチを押す音）
	Cursor = proSoundEffects(9119717523, "Switch Click On Or Off Toggle Button 2 (SFX)", 0.23),
	-- 出撃の一枚絵の幕（#605。本人 2026-12-22「ベベンみたいな三味線の音」）。太鼓の一打と三味線の「ベベン」で 1 本
	Shutsujin = jisaku(85540085274529, "shutsujin don beben", 2.7),
	-- 障子が閉まる音（0.4 秒で戸が当たる）と、開く音
	ShojiShimaru = jisaku(71746882305880, "shoji shimaru", 1.2),
	ShojiHiraku = jisaku(120257580497495, "shoji hiraku", 1.2),
	-- プレイヤーの攻撃が敵に当たった音（MeichuOto.luau。assets/oto/meichu）。軽い刃物・軽い打撃・重い、の別テイク 3 本ずつ
	MeichuKaruiKiri1 = jisaku(92614047158433, "karui kiri 1", 0.2),
	MeichuKaruiKiri2 = jisaku(131904665955559, "karui kiri 2", 0.2),
	MeichuKaruiKiri3 = jisaku(105224948395265, "karui kiri 3", 0.2),
	MeichuKaruiUchi1 = jisaku(123913390946062, "karui uchi 1", 0.2),
	MeichuKaruiUchi2 = jisaku(104257072494192, "karui uchi 2", 0.2),
	MeichuKaruiUchi3 = jisaku(116441866339868, "karui uchi 3", 0.2),
	MeichuOmoi1 = jisaku(121097696992341, "omoi 1", 0.45),
	MeichuOmoi2 = jisaku(115331751406698, "omoi 2", 0.45),
	MeichuOmoi3 = jisaku(138644141826512, "omoi 3", 0.45),
	-- 見せ場の音（#638。本人 2026-12-25「もし音作ることあったら、codexに頼むと良いよ」。assets/oto/miseba）
	-- 奥義がたまった鍔鳴りと、満タンの抜刀の響き（HokokuOto.luau の Ougi）、最後の一撃に重ねる圧と風
	OugiTama = jisaku(105895496665757, "ougi tama", 0.26),
	OugiMantan = jisaku(120232210967949, "ougi mantan", 1),
	OugiShime = jisaku(131157086528871, "ougi shime", 0.9),
	-- 敵将の討ち取りのカットイン（UchitoriEnshutsu）。0.30 秒の一閃と、0.44 秒の「討ち取り」の叩き付けを 1 本にしてある
	UchitoriIssen = jisaku(121839671389599, "uchitori", 1.16),
	-- 結果の画面（KekkaNarabi.otoOf）。墨の幕・珠で数え上げる・拍子木・項目の木駒・評価の印・絵札
	KekkaMaku = jisaku(81943193569063, "kekka maku", 0.34),
	KekkaKazoe = jisaku(95676778481170, "kekka kazoe", 0.84),
	KekkaTome = jisaku(140551237935672, "kekka tome", 0.52),
	KekkaKomoku = jisaku(133581043798897, "kekka komoku", 0.13),
	KekkaHanko = jisaku(73915725941175, "kekka hanko", 0.64),
	KekkaFuda = jisaku(127388697497036, "kekka fuda", 0.37),
	-- 疾走の踏み込みと、走っている間くり返す風
	ShissouHajime = jisaku(122413762658321, "shissou hajime", 0.47),
	ShissouKaze = jisaku(118716205889782, "shissou kaze", 4),
	-- 人物ごとの奥義の音（#638。assets/oto/ougi。ougiOtoOf）。奥義を出した瞬間に頭から鳴らす。溜めで膨らみ、音の山が技の当たりの
	-- 時刻に来るように作ってあるので、Config.luau の Ougi 節の Timelines を変えたら作り直す
	OugiKaton = jisaku(80785163836877, "ougi katon", 1.9),
	OugiDokushuriken = jisaku(90274549851170, "ougi dokushuriken", 1.5),
	OugiOdenta = jisaku(83505145598042, "ougi odenta", 2.1),
	OugiKinton = jisaku(130388573984480, "ougi kinton", 2.1),
	OugiHyakutoso = jisaku(111066717894997, "ougi hyakutoso", 2.1),
	OugiKyubi = jisaku(129056487162325, "ougi kyubi", 2.3),
	OugiDoshoku = jisaku(132536218662429, "ougi doshoku", 2.5),
	OugiRiri = jisaku(134235522154889, "ougi riri", 2.7),
	-- 武器種ごとの振りと、チャージの出だし（#638。assets/oto/ougi）。巻物・護符・絵筆・太極拳は、前は毒の手裏剣の音を使っていた。刃の
	-- 振り（Swing）と刀のチャージは、素材がほとんど無音だった（PlaybackLoudness が 14 と 40。ほかは 280 前後）
	ShurikenSwing = jisaku(86570765390282, "furi shuriken", 0.2),
	-- 刃のチャージ攻撃の溜め（山は 0.45 秒）と、放つ振り（山は 0.07 秒）。鳴らす時刻は tameOtoOf（assets/oto/tame。2026-12-27 の試作）
	ShurikenTame1 = jisaku(85956388369821, "jin tame 1", 0.62),
	ShurikenTame2 = jisaku(86162805848785, "jin tame 2", 0.62),
	ShurikenTame3 = jisaku(88233463192528, "jin tame 3", 0.62),
	ShurikenHanatsu1 = jisaku(85653459284310, "jin hanatsu 1", 0.4),
	ShurikenHanatsu2 = jisaku(103564242339409, "jin hanatsu 2", 0.4),
	-- ほかの武器種のチャージ攻撃の溜め（山は 0.5 秒。assets/oto/tame の tame7.py）。放つ音は、武器種のチャージの音（ChargeKogeki）を使う
	KatanaTame1 = jisaku(136267723617799, "tame katana 1", 0.66),
	KatanaTame2 = jisaku(92917375562109, "tame katana 2", 0.66),
	ZanbatoTame1 = jisaku(103811390665382, "tame zanbato 1", 0.66),
	ZanbatoTame2 = jisaku(88731952190990, "tame zanbato 2", 0.66),
	DokuTame1 = jisaku(120449486772031, "tame doku 1", 0.66),
	DokuTame2 = jisaku(108469321620460, "tame doku 2", 0.66),
	MakimonoTame1 = jisaku(130334018021523, "tame makimono 1", 0.66),
	MakimonoTame2 = jisaku(85417493600652, "tame makimono 2", 0.66),
	GofuTame1 = jisaku(107744855904982, "tame gofu 1", 0.66),
	GofuTame2 = jisaku(90167728134341, "tame gofu 2", 0.66),
	EfudeTame1 = jisaku(125912168912571, "tame efude 1", 0.66),
	EfudeTame2 = jisaku(133240237213324, "tame efude 2", 0.66),
	TaikyokuTame1 = jisaku(117383748233000, "tame ken 1", 0.66),
	TaikyokuTame2 = jisaku(105131688037070, "tame ken 2", 0.66),
	KatanaChargeKogeki = jisaku(74190609319695, "furi katana c", 0.6),
	MakimonoSwing = jisaku(84035706984097, "furi makimono", 0.28),
	MakimonoChargeKogeki = jisaku(135560144091750, "furi makimono c", 0.6),
	GofuSwing = jisaku(125399349964535, "furi gofu", 0.22),
	GofuChargeKogeki = jisaku(137833941759330, "furi gofu c", 0.6),
	EfudeSwing = jisaku(137506436174779, "furi efude", 0.3),
	EfudeChargeKogeki = jisaku(112004034937863, "furi efude c", 0.65),
	TaikyokuSwing = jisaku(84456880288404, "furi ken", 0.24),
	TaikyokuChargeKogeki = jisaku(79192494706992, "furi ken c", 0.55),
	-- 酉花の振りとチャージ（#646。本人 2026-12-25「とりかがちょっと変かなあ」）。湿った布を払う「シュパッ」と、蹴りにも合う風圧の
	-- 「ブワッ」。前は、細い筒の「ピュー」に近い風切り（DokuSwing）と、1.9 秒続く酸を吹く音だった
	DokuFuri = jisaku(102114410649369, "furi doku", 0.21),
	DokuFuriOo = jisaku(82600958444984, "furi doku c", 0.45),
	-- 武器種ごとの攻撃の音（#138）。名前と説明から選んだ。まだ誰も聞いていない
	-- 刀の振り（鋭く空気を切る）
	KatanaSwing = proSoundEffects(9119750447, "Sword Swishes 9 (SFX)", 0.6),
	-- 刀の命中（刃が肉に入る）
	KatanaHit = proSoundEffects(9114483731, "Flesh Slash 10 (SFX)", 0.5),
	-- 斬馬刀の振り（重い風切り）
	ZanbatoSwing = proSoundEffects(9126229715, "Whoosh By Fast Airy Swooshing Whipping Thuds (SFX)", 1),
	-- 投石機が石を放つ音（素材は斬馬刀の振りと同じ。音量を別に決めるため名前を分ける）
	TousekiHanatsu = proSoundEffects(9126229715, "Whoosh By Fast Airy Swooshing Whipping Thuds (SFX)", 1),
	-- 斬馬刀のチャージ攻撃（巨大な物が通る低い唸り）
	ZanbatoChargeKogeki = proSoundEffects(9120727623, "Whoosh Giant Swish By 6 (SFX)", 1.8),
	-- 斬馬刀の命中（低い打撃の後に響きが残る）
	ZanbatoHit = proSoundEffects(9113551901, "Boom Thump Rattling Impacts Light Crunch 3 (SFX)", 1.2),
	-- 門が開く音（#675。assets/oto/kukyo）。閂と蝶番の軋みの後、0.9 秒で重い扉が止まる
	MonHiraku = jisaku(73927443286251, "kanmon hiraku", 1.35),
	-- 橋の爆破の見せ場の音（#674。assets/oto/kukyo。鳴らす時刻は Config.luau の HashiOchi 節の Miseba.Oto）。導火線は終わりの 0.12 秒が
	-- 無音、爆発の山は 0.005・0.256・0.46 秒
	HashiDoukasen = jisaku(73791657024099, "hashi doukasen", 2.2),
	HashiBakuhatsu = jisaku(92352267638775, "hashi bakuhatsu", 2.02),
	HashiOreru = jisaku(85854078291698, "hashi oreru", 1.29),
	HashiMizu = jisaku(108485731317304, "hashi mizu", 1.56),
	-- 遠くの大軍の鬨の声（山は 1.53 秒）
	TokiNoKoe = jisaku(112856706100797, "toki no koe", 3.56),
	-- 倒せない強敵が現れる音（低い息から 0.5 秒で狐火が立つ。段の表の強敵の欄 deruOto）と、強敵が当たりを弾く音の別テイク 2 本（#673）
	KyotekiDeru = jisaku(77508613267051, "kyoteki deru", 1.51),
	Hajiku1 = jisaku(79410877729425, "hajiku 1", 0.3),
	Hajiku2 = jisaku(123892309129652, "hajiku 2", 0.32),
	-- 毒の手裏剣の振り（細い筒のような風切りとシューという音）。敵将カルマの瞳術の閃きに使う（酉花の振りは DokuFuri）
	DokuSwing = proSoundEffects(9125647857, "Magic Zoom Up Sharp Tubular Whoosh Fast Hiss (SFX)", 0.7),
	-- 毒の手裏剣の命中（小さい水音）
	DokuHit = proSoundEffects(9119294004, "Small Splat 4 (SFX)", 0.7),
	-- ロビーの庭の環境音（#338。本人 2026-12-05「屋敷の庭園みたいな」）。Creator Store の名前と説明から選んだ。まだ誰も聞いて
	-- いない。長さは Creator Store の説明の Duration の値
	-- 池へ注ぐ水（近くで録った、細い流れのせせらぎ。説明は Stream Babble, CU, Water Trickle）
	NiwaMizu = proSoundEffects(9119645884, "Stream Babble 1 (SFX)", 56),
	-- 鳥の声（さえずりだけ。説明は Morning Birds, Active, Chirping。犬・車の入る素材は外した）
	NiwaTori = proSoundEffects(9116969794, "Morning Birds 5 (SFX)", 73.7),
	-- 鹿威しの一打（竹が石を打つ「コン」の代役。Pro Sound Effects に鹿威し・竹を打つ音の素材は無く、柔らかく響く木の一打で
	-- 代える。説明は Soft Impacts on Temple Blocks, Soft Resonant Clunks）
	NiwaShishiodoshi = proSoundEffects(9120917438, "Wood Impacts Soft Impacts On Temple Blocks 1 (SFX)", 0.6),
	-- 天気の音（#404）。Creator Store の検索（作成者 Roblox）の名前とタグから選んだ。まだ誰も聞いていない。長さは
	-- Creator Store の duration の値
	-- 雨（降っている間ずっと鳴らす。作成者 Roblox の rain の音はこの 1 つ）
	TenkiAme = roblox(1516791621, "Rain Effect", 59),
	-- 雷（雨へ切り替わる時に、光と同じ時刻に鳴らす。タグは Thunderstorm・Thunder）
	TenkiKaminari = roblox(12222030, "HalloweenThunder.wav", 4),
}

Sounds.definitions = definitions

-- 武器種ごとの攻撃の音の名前。読み替える前の名前（Swing・ChargeKogeki）から、その武器種の音の名前を引く
local bukishuOto: { [string]: { [string]: string } } = {
	Shuriken = { Swing = "ShurikenSwing" },
	Katana = { Swing = "KatanaSwing", ChargeKogeki = "KatanaChargeKogeki" },
	Zanbato = { Swing = "ZanbatoSwing", ChargeKogeki = "ZanbatoChargeKogeki" },
	Doku = { Swing = "DokuFuri", ChargeKogeki = "DokuFuriOo" },
	Makimono = { Swing = "MakimonoSwing", ChargeKogeki = "MakimonoChargeKogeki" },
	Gofu = { Swing = "GofuSwing", ChargeKogeki = "GofuChargeKogeki" },
	Efude = { Swing = "EfudeSwing", ChargeKogeki = "EfudeChargeKogeki" },
	Taikyoku = { Swing = "TaikyokuSwing", ChargeKogeki = "TaikyokuChargeKogeki" },
}

Sounds.bukishuOto = bukishuOto

-- 奥義の ID（Config.luau の Ougi 節の Timelines）ごとの音の名前（#638）
local ougiOto: { [string]: string } = {
	Katon = "OugiKaton",
	PoisonShuriken = "OugiDokushuriken",
	MutoDori = "OugiOdenta",
	Kinton = "OugiKinton",
	Hyakutoso = "OugiHyakutoso",
	KyubiNoHomura = "OugiKyubi",
	DoshokuSaie = "OugiDoshoku",
	RiriKuchiyose = "OugiRiri",
}

-- 環境音 1 つ。name は登録表の名前。loop は鳴らし続けるか（false は時々鳴らす。間隔は Config.luau の Sound 節の Kankyo.Kankaku）
export type Kankyo = { name: string, loop: boolean }

-- 場面（Bgm.luau の Scene）ごとの環境音（#338）。表に無い場面は環境音なし
local kankyo: { [string]: { Kankyo } } = {
	-- ロビー（屋敷の庭）。池へ注ぐ水と鳥の声が鳴り続け、鹿威しが時々鳴る
	Lobby = {
		{ name = "NiwaMizu", loop = true },
		{ name = "NiwaTori", loop = true },
		{ name = "NiwaShishiodoshi", loop = false },
	},
}

Sounds.kankyo = kankyo

-- 天気（Tenki.luau の天気の名前）ごとの環境音（#404）。表に無い天気は環境音なし。鳴らし続ける音だけを置く（loop は true）
local tenkiKankyo: { [string]: { Kankyo } } = {
	Ame = {
		{ name = "TenkiAme", loop = true },
	},
}

Sounds.tenkiKankyo = tenkiKankyo

function Sounds.get(name: string): Definition?
	return definitions[name]
end

-- 効果音 name に鳴らせる素材があるか（登録表にあり、アセット ID が 0 より大きい）。素材をまだ決めていない効果音は、
-- ID を 0 にして欄だけ置ける（鳴らさず、読み込まず、警告も出さない）
function Sounds.aruKa(name: string): boolean
	local definition = definitions[name]
	return definition ~= nil and definition.id > 0
end

-- 場面 scene（Bgm.luau の Scene。BgmController が今流している場面）の間に鳴らす環境音（#338）。表に無い場面・名前でない値は
-- 空。鳴らせる素材の無い効果音（aruKa）は外す
function Sounds.kankyoOf(scene: unknown): { Kankyo }
	local result: { Kankyo } = {}
	if type(scene) ~= "string" then
		return result
	end
	for _, item in kankyo[scene] or {} do
		if Sounds.aruKa(item.name) then
			table.insert(result, item)
		end
	end
	return result
end

-- 天気 tenki（Tenki.luau の天気の名前。無ければ nil）の間に鳴らす環境音（#404）。表に無い天気・名前でない値は空。
-- 鳴らせる素材の無い効果音（aruKa）は外す
function Sounds.tenkiKankyoOf(tenki: unknown): { Kankyo }
	local result: { Kankyo } = {}
	if type(tenki) ~= "string" then
		return result
	end
	for _, item in tenkiKankyo[tenki] or {} do
		if Sounds.aruKa(item.name) then
			table.insert(result, item)
		end
	end
	return result
end

-- 時々鳴らす環境音 name を、次に鳴らすまでの秒。rand は 0〜1 の乱数。hyo（省くと Config.luau の Sound 節の Kankyo.Kankaku）の
-- 下限と上限の間。表に無い名前は nil（鳴らさない）
function Sounds.kankyoKankakuOf(name: string, rand: number, hyo: { [string]: { number } }?): number?
	local haba = (hyo or Config.Sound.Kankyo.Kankaku)[name]
	if not haba then
		return nil
	end
	local shita, ue = math.min(haba[1], haba[2]), math.max(haba[1], haba[2])
	return shita + (ue - shita) * math.clamp(rand, 0, 1)
end

-- 効果音 name を鳴らし始める位置（素材の先頭からの秒）。hyo（省くと Config.luau の Sound 節の Hajime）にある登録表の名前だけ、
-- 0 より大きければ素材の長さまでに収めて返す。ほかは 0（先頭から鳴らす）
function Sounds.hajimeOf(name: string, hyo: { [string]: number }?): number
	local definition = definitions[name]
	local value = (hyo or Config.Sound.Hajime)[name]
	if not definition or type(value) ~= "number" or value <= 0 then
		return 0
	end
	return math.min(value, definition.duration)
end

-- 武器種 bukishu のキャラクターが鳴らす攻撃の音の名前。oto は読み替える前の名前。表に無い武器種と音（手裏剣のチャージなど）は
-- oto のまま
function Sounds.bukishuOtoOf(bukishu: string, oto: string): string
	local hyo = bukishuOto[bukishu]
	return hyo and hyo[oto] or oto
end

-- 奥義 ougi（ID）を出した瞬間に鳴らす音の名前。表に無い奥義は nil
function Sounds.ougiOtoOf(ougi: string): string?
	return ougiOto[ougi]
end

-- 武器種 bukishu の技の音 oto（読み替える前の名前）を、行動の始めから何秒待って鳴らすか。振り音（Swing・ChargeKogeki）を、最初の
-- 判定の時刻 firstAt（行動の始めからの秒）の Config.luau の Sound 節の FuriMae 秒前に鳴らす（#141）。FuriMae の無い武器種とほかの音は 0
function Sounds.furiOtoMachiOf(bukishu: string, oto: string, firstAt: number?): number
	local mae = Config.Sound.FuriMae[bukishu]
	if not mae or not firstAt or (oto ~= "Swing" and oto ~= "ChargeKogeki") then
		return 0
	end
	return math.max(firstAt - mae, 0)
end

-- 武器種 bukishu のチャージ攻撃の段 step（C の番号）の、溜めと放つ音（Config.luau の Sound 節の Tame。行の無い武器種は nil で、
-- 今までの音を鳴らす）。溜めの音は行動の始めに、山が最初の判定の時刻 firstAt に来る所（kara 秒）から鳴らし、放つ音は山が firstAt に
-- 来るよう machi 秒後に鳴らす。溜めが素材の山より長ければ頭から鳴らす
function Sounds.tameOtoOf(
	bukishu: string,
	oto: string,
	firstAt: number?,
	step: number?
): { tame: string, kara: number, hanatsu: string, machi: number }?
	local hyo = Config.Sound.Tame[bukishu]
	if not hyo or oto ~= "ChargeKogeki" or not firstAt then
		return nil
	end
	local ban = (step or 1) - 1
	return {
		tame = hyo.Tame[ban % #hyo.Tame + 1],
		kara = math.max(hyo.TameYama - firstAt, 0),
		hanatsu = hyo.Hanatsu[ban % #hyo.Hanatsu + 1],
		machi = math.max(firstAt - hyo.HanatsuYama, 0),
	}
end

-- 拠点の軍が before から after に変わったときに、mine の軍の人の画面で鳴らす効果音の名前。
-- mine の軍が制圧したら Seiatsu、mine の軍の拠点が陥落したら Kanraku。
-- 軍が変わっていないときと、どちらかが軍の値でないとき（拠点を作って最初に軍が届いたときなど）は nil
function Sounds.kyotenSceneFor(before: unknown, after: unknown, mine: Gun.Gun): string?
	if not Gun.isGun(before) or not Gun.isGun(after) or before == after then
		return nil
	elseif after == mine then
		return "Seiatsu"
	elseif before == mine then
		return "Kanraku"
	end
	return nil
end

-- 登録した効果音の名前を名前の順に返す
function Sounds.names(): { string }
	local names = {}
	for name in definitions do
		table.insert(names, name)
	end
	table.sort(names)
	return names
end

return Sounds
