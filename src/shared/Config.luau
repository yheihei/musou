--!strict
-- ゲームバランス調整用の定数。数値チューニングはこのファイルだけで完結させる。
--
-- 節の足し方
-- 1. 機能ごとに節を1つ足す。節名は CONTEXT.md の語の識別子（ADR 0005）にし、
--    CONTEXT.md に無い機能は英語にする（Stats、Combo など）
-- 2. 節の型を `export type <節名>Section` で公開し、`Config` 型に同じ名前で足す
-- 3. 節の前に見出しのコメントを置き、何に使う値かを書く
-- 4. 値は数値・文字列・真偽値と、それらの表だけにする
--    Color3・Vector3・Enum など Roblox の型は、使う側のモジュールに置く（Lune のテストで読むため）
-- 5. Config.spec.luau は、節の整理で値が変わっていないことを確かめるスナップショットを持つ
--    値を調整したときは、同じ変更でスナップショットも直す

-- キャラクター1人の能力値
export type StatValues = {
	MaxHealth: number,
	Attack: number,
	Defense: number,
	WalkSpeed: number,
	AttackSpeed: number,
}

export type StatsSection = {
	Characters: { [string]: StatValues },
	Jonin: StatValues,
	Shuryo: StatValues,
	NpcBairitsu: { [string]: number },
	-- 速さの段。WalkSpeed・AttackSpeed は役目の値の代わり、KataHayasa は強さの組の型の速さの代わり
	HayasaDan: { [string]: { WalkSpeed: number, AttackSpeed: number, KataHayasa: number } },
	-- 人物ごとの標準の速さ（段の名前。AttackSpeed・KataHayasa を書けばその値が段より先。Stats.hitoHayasaOf）
	HitoHayasa: { [string]: { Dan: string, AttackSpeed: number?, KataHayasa: number? } },
	-- 同じ人物の別の出会いの ID → 標準の速さを書いた ID
	HitoHayasaOnaji: { [string]: string },
	NpcKomoku: { [string]: { [string]: number } },
	-- 強さの組ごとの倍率。項目は能力値の名前（Stats.names）と、型の間隔の倍率 KataKankaku（#331。省くと 1）
	TsuyosaKumi: { [string]: { [string]: number } },
	-- 組の中で、人物ごとに倍率を上書きする（組 → キャラクター ID → 項目。書いた項目だけ組の倍率に代える。Stats.npcBaseOf）
	TsuyosaKumiHito: { [string]: { [string]: { [string]: number } } },
	-- 敵軍の名前のある将と首領の既定の組（TsuyosaKumi の組の名前。#483）
	TsuyosaKihon: string,
	KataOmomi: { [string]: { [string]: number } },
	MikatagunScale: number,
	DefenseHalf: number,
	MinDamage: number,
	Shizenkaifuku: { Ritsu: number, Kankaku: number },
}

-- 特技1つ。覚えると、そのキャラクターで出撃したときに能力値（Stat。Stats.luau の StatName）へ補正を足す。
-- 補正は Stats.luau と同じく、基本値に Add を足してから Multiply を掛ける。
-- Makimono は覚えるのに使う巻物の数、Zentei は先に覚えておく特技（同じツリーの ID）
export type TokugiDef = {
	Id: string,
	Stat: string,
	Add: number?,
	Multiply: number?,
	Makimono: number,
	Zentei: { string }?,
}

-- 特技ツリーによる成長。キャラクターごとの特技ツリーと、巻物の得かた
export type TokugiSection = {
	Trees: { [string]: { TokugiDef } },
	Makimono: {
		Gekihasu: number,
		GekihasuMax: number,
		Shori: number,
	},
	YomikomiMachi: number,
}

-- プレイヤーの記録の保存（PlayerStore）
export type PlayerStoreSection = {
	KakinaoshiMachi: number,
	TojiruMachi: number,
	RirekiKensu: number,
}

-- 出撃と帰還でサーバーを移る経路（ShutsugekiIdo、IdoService）
export type IdoSection = {
	Yukou: boolean,
	YukouStudio: boolean,
	Yarinaoshi: number,
	YarinaoshiMachi: number,
	IdoKigen: number,
	TochakuKigen: number,
	ErabiKigen: number,
	ErabiMachi: number,
	HozonMachi: number,
	OutoMachi: number,
	HyojiYoyu: number,
	KikanJunbiKigen: number,
	ShippaiHyoji: number,
	TenShuki: number,
	UketsukeTomei: number,
}

-- 戦場へ出るときの暗転（Anten、AntenClient。#352）
export type AntenSection = {
	Jogen: number,
	Saitei: number,
	Fade: number,
	MadoByo: number,
	OchitsukiKosu: number,
	OchitsukiKaisu: number,
	YomikomiNokori: number,
	AshimotoFukasa: number,
	MatsuJogen: number,
}

-- 出撃前の画面（#647）
export type SentakuMakiSection = {
	SaishoMoji: number,
	SaishoOsu: number,
}

-- ロビーの募集（複数の組と募集エリア。Boshu、PartyService、BoshuService）
export type BoshuSection = {
	Yukou: boolean,
	YukouStudio: boolean,
	KiteiJogen: number,
	SoroiYukou: boolean,
	SoroiKiteiJogen: number,
	Kankaku: number,
	DeruYohaku: number,
	Kari: {
		Kazu: number,
		Hen: number,
		Kyori: number,
		Aida: number,
	},
	Hikari: {
		Kankaku: number,
		Takasa: number,
		Futosa: number,
		ChikaKyori: number,
		ChikaHaba: number,
		WakuHaba: number,
		WakuUki: number,
	},
}

-- 毒。酉花の奥義「毒手裏剣」で敵に付ける
export type PoisonSection = {
	Interval: number,
	Damage: number,
	Duration: number,
}

export type ComboSection = {
	ComboResetTime: number,
}

export type OugiSection = {
	PerStock: number,
	MaxStock: number,
	InitialStock: number,
	GainPerHit: number,
	GainPerDamageTaken: number,
	-- 奥義の技。キャラクター定義の ougi（忍術の英名）ごとに置く
	Timelines: { [string]: ActionTimeline },
}

-- 攻撃を受けた側の反応。None は中断しない、Flinch はのけぞり、Knockback は吹き飛び、Launch は打ち上げ、
-- Kizetsu は気絶（プレイヤーだけ。カルマの瞳術。#108。Damage.luau）
export type Reaction = "None" | "Flinch" | "Knockback" | "Launch" | "Kizetsu"

-- 攻撃判定の形。HitShape.luau の形に直して使う。Kind ごとに使う寸法（スタッド）が違う
-- Box は Range・Width・Height、Sector は Radius・Angle（度）・Height、Sphere は Radius、
-- Line は Length・Width・Speed（スタッド/秒。Height を書くと、断面が四角で、真横には当たらない幅の広い波。#623）、Ring は Inner（内側の半径。省くと 0）・Radius（外側の半径）・Height、
-- Hemisphere は Radius（足もとを平らな面の中心にした半球）。Line のほかは、Height を省くと Hitbox 節の Height を使う
export type ShapeDef = {
	Kind: "Box" | "Sector" | "Sphere" | "Line" | "Ring" | "Hemisphere",
	Range: number?,
	Width: number?,
	Height: number?,
	Radius: number?,
	Inner: number?,
	Angle: number?,
	Length: number?,
	Speed: number?,
}

-- 判定の見た目（#49 の PM判断 2026-10-30）。Shuriken は武器の手裏剣のモデルを判定の直線に沿って飛ばす（直線だけ。
-- 位置と回転は ShurikenMitame.luau、描くのはクライアントの NageShurikenController で、サーバーは描かない）
-- Kiseki は斬る・蹴る判定で、サーバーは何も描かず、クライアントが技の手足に短い軌跡を引き、手足の先の光と判定の届く所までの
-- 振り抜きの弧を出す（手足と出す間は Kiseki.luau、弧と光は Furinuki.luau と Furinuki 節、描くのは KisekiController）。
-- 手足を動かすモーションの無い体（Kiseki.ugokuOf）には出さず、サーバーが仮エフェクトを出す。
-- Kemuri は煙玉の炸裂（球だけ）、Shogeki は地面に広がる衝撃の輪（球だけ）で、どちらもサーバーの Combat/Vfx が判定の半径に
-- 合わせて描く（#49 の PM判断 2026-10-30 15:45 の4）。
-- Hankyu は足もとの半球（半球と、敵将の大技の輪だけ）で、サーバーは何も描かず、クライアントが判定の半径のドームと判定の時刻に走る斬撃の弧を描く
-- （形と予定は MutoDoriMitame.luau と MutoDoriMitame 節、描くのは MutoDoriController。#141 #106 の PM判断 2026-11-02 17:53）
-- Funshutsu は地面から噴き上がる衝撃（輪と箱だけ。サーバーの Combat/Vfx.funshutsu が判定の面に合わせて描く。アトザの型。#108）。
-- Hanafubuki は花吹雪（扇形と輪だけ。サーバーの Combat/Vfx.hanafubuki が判定の面へ花びらの粒を散らす。結の型。#208）。
-- Kitsunebi は狐火の光る玉（直線だけ。#293）。Shuriken と同じ経路で判定の直線に沿って飛び、飛ぶ物だけが青白い玉と光と尾に替わる
-- （部品だけで組む。値は Kata 節の Kitsunebi、飛ぶ物の Mitame の決まりは ShurikenMitame.luau、描くのは NageShurikenController）
-- Otonami は三味線の音の波（直線だけ。#488）。狐火と同じ経路で飛び、飛ぶ物が大きな音符の絵と筆の弧に替わる（#649）。大きさは判定の
-- 直線の Width（値は Kata 節の Otonami。弧は幅が Kijun の時の大きさで、ほかの幅は幅に比べて大きくする。ShurikenMitame.okisaOf）
-- Moji は宙に書いた漢字一字（直線だけ。#487。イチヤのチャージ）。狐火と同じ経路で判定の直線に沿って飛び、飛ぶ物が字の画に替わる
-- （字は判定の欄 Ji、形は MojiKaku.luau の表、大きさ・置き場所・色は Kata 節の Moji。描くのは NageShurikenController）
-- Hibashira は当たりの所に立つ火柱（内の穴の無い輪と球だけ。#544）。サーバーの Combat/Vfx.hibashira が中心の地面に目印を置き、
-- クライアントの Hibashira が判定の半径の内に柱を立てる（色は判定の欄 MitameIro、ほかの値は Kata 節の Hibashira）
-- Waza はプレイヤーの技ごとの見た目（#596）。サーバーは何も描かず、クライアントの WazaEgaku/KataWaza が WazaMitame 節の層を描く
export type Mitame =
	"Shuriken"
	| "Kiseki"
	| "Kemuri"
	| "Bakuen"
	| "Shogeki"
	| "Hankyu"
	| "Funshutsu"
	| "Hanafubuki"
	| "Kitsunebi"
	| "Otonami"
	| "Moji"
	| "Hibashira"
	| "Waza"

-- 技の判定1つ。発生（Startup）から Delay 秒後に出て、Repeat 回を Interval 秒ごとに繰り返す
export type HitDef = {
	Shape: ShapeDef,
	-- 判定の向きを右へ回す角度（度）
	Yaw: number?,
	-- 判定の中心を、判定の向き（Yaw で回した後）の前へずらす距離（スタッド。#662 の地面に置いた仕掛け）。省くと体の中心。当たる向き
	-- （ガードの正面・飛ばす向き）と見通しは、ずらさずに体の位置から決める。上忍・首領の型の判定と予兆だけが読む（HitShape.gentenOf）
	Mae: number?,
	-- 技の倍率。与ダメージは 倍率 × 攻撃 を、受ける側の防御で軽減したもの
	Power: number,
	Reaction: Reaction,
	-- のけぞりの押し戻しの倍率（#141）。体の押し戻す距離（EnemyReaction 節の FlinchPush・JoninFlinchPush）に掛ける。省くと 1
	Oshi: number?,
	-- 吹き飛ばす強さ。吹き飛びと打ち上げの初速を決める（Trajectory.luau、EnemyReaction 節）
	Knockback: number,
	Delay: number?,
	Repeat: number?,
	Interval: number?,
	-- 判定の見た目。付けると技の仮エフェクト（Combat/Vfx.shape）の代わりにこれを出す。判定は変えない。省くと仮エフェクト
	Mitame: Mitame?,
	-- 見た目 Moji（#487）で飛ぶ字（MojiKaku.luau の表の字）。英語の表示でも漢字のまま
	Ji: string?,
	-- 見た目 Hibashira（#544）の柱の色（RGB）。省くと Kata 節の Hibashira の Iro
	MitameIro: { number }?,
	-- 当たりの印（HibanaHade 節の Hamon。#632）の色（RGB）。省くと攻め手の武器種の軌跡の色。プレイヤーの技だけが読む（刃の炎の技）
	AtariIro: { number }?,
	-- 当てた敵を毒にする（Poison 節。#141 の酉花の C4〜C6）
	Doku: boolean?,
	-- のけぞりの攻撃が、のけぞらない間（プレイヤーの Damage 節の FlinchImmunity と、上忍・首領の Hirumi 節の踏ん張る間）を貫く
	-- （#108 の PM判断 2026-11-04 07:34。連撃の 2 段目と無双）。無敵・ガード・鬼神化・耐える型は貫かない
	Tsuranuku: boolean?,
	-- Repeat の最後の 1 回だけ反応を替える（無双の最終段の吹き飛び。#108）。Tsuranuku も外す（ActionState.hits）
	Saigo: { Reaction: Reaction, Knockback: number, Futtobi: boolean? }?,
	-- 吹き飛ばす当たり（#108 の PM判断 2026-11-04 21:04 の無双の最終段と、22:45 の敵キャラの 3 段目とチャージ）。上忍と首領は JoninScale の代わりに
	-- MusouFuttobi 節の倍率で飛び、プレイヤーはその場に倒れず体ごと飛ぶ（MusouFuttobi.luau）。多段の型は締めにだけ付ける（途中で飛ばすと続きが空振りになる）
	Futtobi: boolean?,
	-- 飛ばす向きを、攻撃元から離れる向きでなく、判定の前へそろえるか（#623。横いっぱいの波が、横の端の敵も前へ運ぶ）。プレイヤーの技だけが読む
	MaeHe: boolean?,
	-- 同心円の衝撃波（#108 の PM判断 2026-11-05 18:40。アトザの逢魔刻）。形は足元の輪（Inner 0）で、判定の時刻から型の Active 秒で外周まで広がり、
	-- 届いた瞬間に 1 人 1 回だけ当たる（Nami.luau）
	Nami: NamiDef?,
	-- まともに当たった（ガード・無敵でない）操作キャラへ、罠の呪いの行（Wana 節の Noroi の名前）を掛ける（#414。瀬織の呪いの釘。
	-- 伊賀4 の段 4 の呪いの釘の罠と同じ行と同じ掛け方。WanaService.kataNoroi）。上忍・首領の型の判定だけが読む
	Noroi: string?,
	-- 順に出る予兆（#693）。書いた判定の足元の範囲は、型の始めに一度に描かず、最初に当たる時刻のこの秒前から、最後に当たる時刻まで
	-- 描く（KataOugi.yochoOf）。避けるための秒なので、攻撃の速さ・型の速さで割らない。型の YochoNokoru で薄くもしない。省くと、
	-- 今までどおり型の始めから予備動作の終わりまで。上忍・首領の個体の型だけが読む（付いてくる人物の型は、書いても一度に描く）
	YochoMae: number?,
	-- true を書いた判定どうしは、1 回の型で同じ相手に 1 回だけ当てる（#703。隣り合う輪の境目に立つ人へ、体の幅で 2 つ当たるのを
	-- 防ぐ）。形に入った時に決め、ガード・無敵で効かなくても 2 つ目は当てない（衝撃波 Nami と同じ）。省くと判定ごとに当てる。
	-- 上忍・首領の個体の型だけが読む（KataOugi.hajimeteKa）
	HitoriIchido: boolean?,
}

-- 同心円の衝撃波の見た目。Haba は Mitame の輪を描く幅（波の先がその幅の真ん中に来た時に描く）。判定には関係しない
export type NamiDef = {
	Haba: number,
}

-- プレイヤーの地上の攻撃（通常攻撃の段とチャージ攻撃）の、入力の方向への向きの補正と横の調整（#99 の PM判断 2026-10-23。
-- 値は仮）。段の前進（Advance）と同じく、発生から持続の終わりまでの間だけ効く。計算は KogekiHosei.luau
export type SteerDef = {
	-- 発生の前（Startup の間）に、段の始めの向きから回せる角度（度、左右それぞれ）
	TurnBefore: number,
	-- 振り始めてから（Active の間）に、振り始めたときの向きからさらに回せる角度（度、左右それぞれ）
	TurnAfter: number,
	-- 回す速さ（度/秒）
	TurnSpeed: number,
	-- 横の入力で動かせる量の、1段の合計（スタッド）
	Side: number,
}

-- 行動1回ぶんのタイムライン（秒）と前進量（スタッド）
export type ActionTimeline = {
	Startup: number,
	Active: number,
	Recovery: number,
	CancelFrom: number,
	-- 前進量（スタッド）。発生から持続の終わりまでに、向いている方へ動く
	Advance: number,
	-- 前進を始める時刻（段の始めからの秒。攻撃の速さで割る前の値）。ここから持続の終わりまでで Advance 動く。省くと 0
	-- （段の始めから等速）。プレイヤーの地上の攻撃で使う
	AdvanceFrom: number?,
	-- その場で止まる段（#99）。手裏剣を投げる段と、その場で溜める・回る技。Advance を 0 にし、横の調整もしない
	-- （向きの補正は残す）。プレイヤーの地上の攻撃で使う
	InPlace: boolean?,
	-- この段だけの向きの補正と横の調整（#99）。省くと武器種の Steer を使う
	Steer: SteerDef?,
	Interrupt: boolean?,
	-- この行動が終わったときに続けて始める行動
	Next: string?,
	-- 同じ時刻に出る判定を、1体に1回だけ当てるか（放射状に重なる直線の多重の命中を防ぐ）
	HitOnce: boolean?,
	-- 攻撃の判定。攻撃でない行動には無い
	Hits: { HitDef }?,
}

-- 武器種1つぶんの技
export type BukishuDef = {
	-- 踏み込みを狙う相手の手前で止める（#141）。省くと止めない。Tomari は相手の体の手前に残す距離、Haba は前の道の左右の幅
	-- （どちらもスタッド）。計算は KogekiHosei.fumikomiOf
	Fumikomi: { Tomari: number, Haba: number }?,
	-- 通常攻撃の段。1段目から順に並べる
	Attack: { ActionTimeline },
	-- チャージ攻撃。C1 から順に並べる。通常攻撃を n 段出した後は C(n+1) になる
	ChargeKogeki: { ActionTimeline },
	-- 地上の攻撃（通常攻撃の段とチャージ攻撃）の向きの補正と横の調整（#99）。段の Steer で段ごとに替えられる
	Steer: SteerDef,
}

export type BukishuSection = {
	Shuriken: BukishuDef,
	Katana: BukishuDef,
	Doku: BukishuDef,
	Zanbato: BukishuDef,
	Makimono: BukishuDef,
	Gofu: BukishuDef,
	Efude: BukishuDef,
	Taikyoku: BukishuDef,
}

-- 体の後ろに開く尾の見た目の置き方（#612。今は宇迦の九尾。操作キャラの真後ろから見る普段のカメラで、体を隠さないため）。
-- Ne は尾の付け根の高さ（足もとから）、Ushiro は後ろへの離れ、Uchi は付け根から空ける半径（尾は、この輪の外から始まる）、
-- Hiraki は真上から左右へ開く角度（度）、Toumei はいちばん濃い時の透明度、Nagasa は尾の長さ、Haba は長さに対する幅（尾の絵は
-- 縦:横 = 2:1。#634）
export type OMitameDef = {
	Ne: number,
	Ushiro: number,
	Uchi: number,
	Hiraki: number,
	Toumei: number,
	Nagasa: number,
	Haba: number,
}

-- プレイヤーの技の見た目の層 1 つ（判定の見た目 Waza。#596）。層は合わせる判定の時刻に出し、判定の範囲の中に収める。
-- 向きは体の前が 0 度で、Yoko（水平の面）は右が正、Tate（縦の面）は上が正
-- 相棒が転がった先で跳ね上がり、宙で開いて腹から落ちる動き（Ugoki の Haneru）。転がるのは Korogaru と同じで、Nobi は落ちるまでの秒
export type AibouHaneruDef = {
	-- 宙で開いた後の相棒のメッシュと高さ（スタッド）
	E: string,
	Haba: number,
	-- 転がる速さ（スタッド/秒）と、玉の前の端がここまで来たら踏み切る離れ
	Hayasa: number,
	Fumikiri: number,
	-- 頂点の体の真ん中の高さ（頭が画面の上へ切れる時は、その分だけ低く跳ぶ）と、落ちる所の離れ、落ちた所から手前と奥へ土けむりが走る速さ（スタッド/秒）
	Agari: number,
	Ochiru: number,
	Nami: number,
}

export type WazaMitameSoDef = {
	-- Kata の描き手が体の後ろに開く尾の置き方（KataEnshutsuDef の O と同じ。省くと描き手の値。#612）
	O: OMitameDef?,
	-- Kata の描き手に、筆と巻物の絵で描かせる（KataEnshutsuDef の Fude と同じ。#634）
	Fude: boolean?,
	-- 合わせる判定（ActionState.hits の並びの番号。1 から）
	Hit: number,
	-- 種類。Fude は筆の跡の弧の帯、Obi は前へまっすぐ伸びる紙の帯、Kami は体の周りで回って広がる紙の輪、Usagi・Kitsune・Doku・
	-- Hinoko は前の地面から跳ね上がる兎・狐火・毒の雫・火の粉の粒、Fuda は体から Kara〜Made の向きへ並んで飛ぶ呪符、Honoo は Kara〜Made の扇か輪の中を内から外へ
	-- 噴き上がる炎（Haba は炎の大きさ）、Kata は敵将の型の見た目（Kata の種類の描き手。KataEnshutsuDef の Kind）をそのまま使う
	-- Shime は締めの一撃（WazaShime.luau。#649）: 芯の絵 E（Bakuhatsu・Doku・Kemuri。省くと出さない）を大きさ Senko で開き、幅 Haba の
	-- 衝撃の帯を Kara〜Made（省くと一周）の縁 Hankei まで Nobi 秒で走らせ、縁に大きさ Kemuri の煙を Kazu 個、Nokori 秒残す。
	-- 煙は火や爆発の芯 E のある技だけに出す。Kemuri を省くと煙を出さず、縁に墨の跡を Nokori 秒残す
	Shu: "Fude"
		| "Obi"
		| "Kami"
		| "Usagi"
		| "Kitsune"
		| "Doku"
		| "Hinoko"
		| "Fuda"
		| "Honoo"
		| "Ikimono"
		| "Kata"
		| "Shime",
	Kemuri: number?,
	-- Fude の面。Mae は体の前に立てた面で、上が 0 度・右が正（#600）
	Men: ("Yoko" | "Tate" | "Mae")?,
	-- Ikimono（描いた生き物。#600。WazaIkimono.luau）の、絵の名前（Koi・Sakana・Kotori・Botan・Tora・Hoo・Taikyoku）か相棒のメッシュ
	-- （Otomo 節の Mesh。WazaAibou.luau）と、動き、昇る・跳ぶ高さ（スタッド）、画面で傾ける上限（度）、しぶきの色の並び。Haba は生き物の
	-- 大きさ。Korogaru（転がる）・Otosu（落ちて尻もち）・Haneru（転がった先で跳ね上がり、腹から落ちる）は相棒だけ
	E: string?,
	Ugoki: ("Tobu" | "Noboru" | "Mawaru" | "Saku" | "Narabu" | "Sakinami" | "Korogaru" | "Otosu" | "Haneru")?,
	Haneru: AibouHaneruDef?,
	-- 相棒（#601）の、出た時の高さ（省くと Haba のまま）と、そこから Haba まで大きくなる秒、終わりに元の大きさへ縮んで消える秒、
	-- 前から右へ向きを回す角度（度。180 でカメラの側）、土けむりの濃さ（1 か所の粒の数）、着いた時に技を出した本人の画面を揺らす強さ
	HabaKara: number?,
	Fukuramu: number?,
	Kie: number?,
	Muki: number?,
	Tsuchi: number?,
	Yure: number?,
	-- 帯の光の足し込み（Fude・Obi・Kami。省くと描き手の値。墨は 0 にする。足し込むと黒が透けて薄く見える）
	Hikari: number?,
	-- 爪の本数（Fude の Yoko と Tate。#614）。太い筆と添えの代わりに、太さ Haba の細い払いをこの本数、弧の面と垂直の向きへ離して
	-- 並べる
	Tsume: number?,
	-- 前へ走る波（Narabu・Sakinami。#623）の、横の幅（スタッド）と、横に並べる花の数（Sakinami）。Hankei を Nobi 秒で走り切る一定の
	-- 速さなので、合わせる判定（Line）の Length と Speed にそろえる。Neru は絵を地面に寝かせて飛ばす時の、坂から前を起こす角度（度）
	Yoko: number?,
	Retsu: number?,
	Neru: number?,
	Agari: number?,
	Kaku: number?,
	Niji: { { number } }?,
	-- 体から前への始まりの離れ（Fude・Obi・Ikimono。スタッド）と、Obi を上へ向ける角度（度）
	Zenpo: number?,
	Ue: number?,
	-- Obi を節で分ける数（竹。下の節から順に伸びる。省くと 1 本の帯）
	Fushi: number?,
	-- 当たりより何秒早く描き始めるか（構えの間に描く線。省くと当たりの時）
	Hayame: number?,
	Kara: number?,
	Made: number?,
	-- 弧の面の傾き（度。正で終わりの側が上がる）と、足もとからの高さ・半径（輪は広がりきった半径）・帯の幅（スタッド）
	Katamuki: number?,
	Takasa: number?,
	Hankei: number?,
	Haba: number?,
	-- 当たりの前に頭の上で回す輪の半径（Kami。省くと出さない）
	Mae: number?,
	-- 帯の先に出す閃光の幅（省くと出さない）
	Senko: number?,
	-- 数（Usagi・Kitsune の粒、Fuda の札、Honoo の噴く所）、Kata の描き手へ渡す数
	Kazu: number?,
	-- Kata の種類と、重ねる種類、向きを右へ回す角度（度）、輪の波が広がりきるまでの秒
	Kata: string?,
	Kasane: string?,
	Yaw: number?,
	NamiByo: number?,
	-- Kata の描き手へ、合わせる判定 1 つでなく技の判定を全部渡し、当たりのたびに描かせる（回ごとに見た目の変わる乱舞。Hit は 1）
	Subete: boolean?,
	-- Kata の描き手が体の後ろへずらして置く物の離れ（スタッド。負なら前。省くと描き手の値）
	Ushiro: number?,
	-- Kata の描き手に、締めの光る粒と煙を出させない（KataEnshutsuDef の ShimeBetsu と同じ。締めは Shime の層で描く。#649）
	ShimeBetsu: boolean?,
	-- 色（省くと組の色）
	Iro: { number }?,
	Iro2: { number }?,
	-- 帯が走りきる秒と、その後に消えるまでの秒
	Nobi: number,
	Nokori: number,
}

-- チャージ攻撃の溜めの合図（2026-12-27。クライアントの WazaEgaku/Tame が描く）。押した時から最初の判定の Owari 秒前まで、筆の線が Kazu 本、
-- 体の周りの Kyori（スタッド）離れた所から、その段の骨 Hone（段ごとに 1 つ以上。線が順に分かれて向かう）へ吸い込まれる。Nami 回に
-- 分けて出す。Haba は太さ、Hashiru は 1 本が走る秒（溜めの全体に対する割合）
export type WazaTameDef = {
	Hone: { { string } },
	Kazu: number,
	Nami: number,
	Kyori: number,
	Haba: number,
	Hashiru: number,
	Owari: number,
}

export type WazaMitameKumiDef = {
	Iro: { number },
	Iro2: { number },
	-- 筆の一筆（Fude・Obi）の絵。重い武器の刷毛 Omoi、刀の細い筆 Yaiba。省くと並の筆（#649）
	Hito: ("Omoi" | "Yaiba")?,
	Attack: { { WazaMitameSoDef } }?,
	ChargeKogeki: { { WazaMitameSoDef } }?,
	-- チャージ攻撃の溜めの合図（省くと出さない）
	Tame: WazaTameDef?,
	-- ガードカウンター（判定は 1 つなので Hit は 1）。書いた武器種は、返しの弧（GuardCounter 節の C4.Ko）を持たず、この層だけを描く
	GuardCounter: { WazaMitameSoDef }?,
	Ougi: { WazaMitameSoDef }?,
}

-- Bukishu は武器種ごと（通常攻撃とチャージ攻撃の段ごと）、Ougi は奥義の ID ごと
export type WazaMitameSection = {
	Bukishu: { [string]: WazaMitameKumiDef },
	Ougi: { [string]: WazaMitameKumiDef },
}

export type ActionSection = {
	BufferTime: number,
	Flinch: ActionTimeline,
	Kizetsu: ActionTimeline,
	Down: ActionTimeline,
	GetUp: ActionTimeline,
	GuardHit: ActionTimeline,
	GuardWare: ActionTimeline,
}

-- ガードで防いだ当たりの押し戻し（#56 の PM判断 2026-11-04 20:47。#108 の敵のガードと共通）。計算は GuardOshi.luau
export type GuardOshiDef = {
	-- 通常の当たりと、強打（反応が吹き飛びか打ち上げ）の距離（スタッド）と秒
	Tsujo: { Kyori: number, Byo: number },
	Kyoda: { Kyori: number, Byo: number },
	-- 重なった当たりの距離を合計する窓（秒）と、窓の中で押し戻す距離の上限（スタッド）
	Mado: number,
	Joshi: number,
	-- 同じ攻撃元からこの秒の中に届いた当たりは、同じ命中として1回に数える
	Doji: number,
	-- プレイヤーだけ。拘束を外した後に滑る距離（動かす距離から引く）と、足元の床の端に残す距離（スタッド）
	Suberi: number,
	Hashi: number,
}

export type GuardSection = {
	Angle: number,
	WareDamage: number,
	Oshi: GuardOshiDef,
}

-- ガードカウンター（#56 の PM判断 2026-10-24 13:34・2026-11-09）。受付の判断は GuardCounter.luau、時刻の計算は GuardCounterJikan.luau
export type GuardCounterTanshukuDef = {
	Furidashi: number,
	Startup: number,
	Active: number,
	Recovery: number,
	CancelFrom: number,
}

-- C4 参考案の演出（#56 の PM判断 2026-11-10。決め方は GuardCounterEnshutsu.luau）。Wariai は効果を収める円の半径の割合、OtoMae は
-- 返しの音を判定の時刻の何秒前に鳴らすか、MeichuOnryo は命中の締めの音の音量。武器種ごとに、Koka はサーバーが判定の時刻に前へ出す
-- 効果（判定の見た目と同じ名前。無ければ出さない）、MeichuOto は最初に当てた1体で鳴らす音（Sounds の名前。無ければ鳴らさない）、
-- Ko は返しの弧の決め方
export type GuardCounterC4Def = {
	Wariai: number,
	OtoMae: number,
	MeichuOnryo: number,
	Koka: { [string]: Mitame },
	MeichuOto: { [string]: string },
	Ko: { [string]: { FurinukiKoDef } },
}

-- 閃きの案の演出（#56 の PM判断 2026-11-10 の作り直し。決め方は GuardCounterEnshutsu.luau）。丸い光（受けの集中光・手元の光・煙玉・輪・
-- 命中の芯と暈と波紋）を出さず、成功の合図を手元の斜めの閃きと少しの火花と成功音にする。
-- SeikoOto は成功音。Id は本人が選んだ音を Roblox に登録したアセット ID（時間の案ごと。nil の間は Daiyaku の登録済みの音）、Volume は
-- その音量、Hajime は素材の頭を飛ばす秒、Nagasa は素材の長さ（鳴らし終えた Sound を消す時刻に使う）
export type GuardCounterSeikoOtoDef = {
	Id: number?,
	Volume: number,
	Hajime: number,
	Nagasa: number,
}

-- 成功の合図の閃き（斜めの細い線）。TeMae は手の先から前へずらす距離、Mae と Takasa は手が見つからない体で根元の部品から前と上へ
-- ずらす距離、Katamuki は水平から起こす角度（度）、Nagasa は伸び切った長さ、Hajime は出始めの長さの割合、Haba は真ん中の太さ、
-- Nobi は伸び切るまでの秒、Nokori は消えるまでの秒、Toumei は出始めの透明度、Akarusa は明るさ（Beam の Brightness）、
-- Okure は成功の確定を知るのが遅れた画面でも出し始める限りの秒（過ぎてから知ったら出さない。出した画面では出した時から数える）
export type GuardCounterSenDef = {
	TeMae: number,
	Mae: number,
	Takasa: number,
	Katamuki: number,
	Nagasa: number,
	Hajime: number,
	Haba: number,
	Nobi: number,
	Nokori: number,
	Toumei: number,
	Iro: { number },
	Akarusa: number,
	Okure: number,
}

-- 閃きから散る金属の火花（細い棒）。Kazu は数、Kara と Made は散る向きの範囲（体の正面に直交する面の中の角度。0 が右、90 が上）、
-- Mae は前への成分、Hayasa は速さ（スタッド/秒）、Juryoku は落ちる加速、Nagasa と Futosa は棒の長さと太さ、Nokori は消えるまでの秒
export type GuardCounterChiriDef = {
	Kazu: number,
	Kara: number,
	Made: number,
	Mae: number,
	Hayasa: number,
	Juryoku: number,
	Nagasa: number,
	Futosa: number,
	Nokori: number,
	Iro: { number },
}

-- 溜めの間の腕の細い残光（手足の軌跡を細く薄く出す）。Kara は出し始める秒（行動の開始から）、Haba は帯の幅の倍率、Toumei は
-- 出た所の透明度、Nokori は残る秒、Akarusa は明るさ
export type GuardCounterTameDef = {
	Kara: number,
	Haba: number,
	Toumei: number,
	Nokori: number,
	Akarusa: number,
}

-- 刃の前への鋭い炸裂（先の尖った細い光の筋）。Kazu は筋の数、Hirogari は判定の扇の半分の開きのうち筋を広げる割合、Moto は筋の
-- 根元（叩きつけた所）の体からの距離、Kara は根元からの出始めの距離、Made と MadeHashi は真ん中と端の筋の長さ（届く限りの割合）、
-- Uki は地面から浮かせる高さ、Agari は先を上げる角度（度）、Haba は根元の太さ、Nobi は伸び切るまでの秒、Nokori は消えるまでの秒
export type GuardCounterSakuretsuDef = {
	Kazu: number,
	Hirogari: number,
	Moto: number,
	Kara: number,
	Made: number,
	MadeHashi: number,
	Uki: number,
	Agari: number,
	Haba: number,
	Nobi: number,
	Nokori: number,
	Toumei: number,
	Iro: { number },
	ShinIro: { number },
}

-- 刃の爪痕（#428 の PM判断 2026-12-08。正面の地面から胸の高さへ、斜めの太い裂け目を平行に並べる。位置は
-- GuardCounterEnshutsu.tsumeatoOf が判定の扇から決める）。Kazu は裂け目の数、Naname は裂け目の向き（体の正面からの角度。度。右が正）、
-- Kara と Made は一番手前と一番奥の裂け目の線の体からの距離（Kara は判定の半径の割合、Made は効果を収める円の半径の割合）、
-- Mijikai は出す裂け目の一番短い長さ（扇に収めてこれより短ければ出さない）、Uki は手前の端の地面からの高さ、Takasa は奥の端の
-- 地面からの高さ（胸）、Haba は真ん中の太さ（両端は尖る）、Tamotsu は太さを保つ秒、Nokori は消えるまでの秒、Toumei は透明度
export type GuardCounterTsumeatoDef = {
	Kazu: number,
	Naname: number,
	Kara: number,
	Made: number,
	Mijikai: number,
	Uki: number,
	Takasa: number,
	Haba: number,
	Tamotsu: number,
	Nokori: number,
	Toumei: number,
	Iro: { number },
	ShinIro: { number },
}

-- 金鬼の地面の短い破片（小さい石の欠片）。Kazu は数、Hirogari は判定の扇の半分の開きのうち散らす割合、Kara と Made は体からの
-- 距離（判定の半径の割合）、Okisa と OkisaSaisho は欠片の大きさ、Agari は跳ね上がる高さ、Tobi は外へ動く距離、Kaiten は回る角度（度）、
-- Nokori は消えるまでの秒
export type GuardCounterHahenDef = {
	Kazu: number,
	Hirogari: number,
	Kara: number,
	Made: number,
	Okisa: number,
	OkisaSaisho: number,
	Agari: number,
	Tobi: number,
	Kaiten: number,
	Nokori: number,
	Iro: { number },
}

-- 命中の光（当てた体を武器種の色で一瞬光らせる。球・輪・線は出さない）。Toumei は塗りの透明度、Nokori は消えるまでの秒
export type GuardCounterMeichuDef = {
	Iro: { number },
	Toumei: number,
	Nokori: number,
}

-- Wariai・OtoMae・MeichuOnryo・MeichuOto は C4 参考案と同じ意味。FuriOto は振りの音（武器種ごとに読み替える前の名前）、
-- Yaku は武器種ごとの返しの弧と軌跡の見た目（弧の形は C4 参考案の Ko のまま）、Koka はサーバーが判定の時刻に前へ出す効果
-- （Tsumeato か Sakuretsu か Hahen。無ければ弧だけ）、Meichu は武器種ごとの命中の光
export type GuardCounterHiramekiDef = {
	Wariai: number,
	OtoMae: number,
	FuriOto: string,
	MeichuOnryo: number,
	SeikoOto: { Daiyaku: string, An: { [string]: GuardCounterSeikoOtoDef } },
	Sen: GuardCounterSenDef,
	Chiri: GuardCounterChiriDef,
	Tame: GuardCounterTameDef,
	Yaku: { [string]: FurinukiHadeYakuSection },
	Koka: { [string]: string },
	Sakuretsu: GuardCounterSakuretsuDef,
	Tsumeato: GuardCounterTsumeatoDef,
	Hahen: GuardCounterHahenDef,
	Meichu: { [string]: GuardCounterMeichuDef },
	MeichuOto: { [string]: string },
}

-- 武器種ごとの判定の扇の上書き（#428。引く口は GuardCounterJikan.hanteiOf）。書いた欄だけを Timeline の判定の形に重ねる
export type GuardCounterHanteiDef = {
	Radius: number?,
	Angle: number?,
}

export type GuardCounterSection = {
	Senko: number,
	Ato: number,
	Renda: number,
	Saihatsudo: number,
	HogoAto: number,
	JoninKankaku: number,
	Furidashi: number,
	Timeline: ActionTimeline,
	Hantei: { [string]: GuardCounterHanteiDef },
	Tanshuku: GuardCounterTanshukuDef,
	C4: GuardCounterC4Def,
	Hirameki: GuardCounterHiramekiDef,
}

export type KinkyuKaihiSection = {
	Distance: number,
	Duration: number,
	Invulnerable: number,
	Recovery: number,
	RecoveryPerChain: number,
	MaxRecovery: number,
	ChainDecay: number,
}

export type JumpSection = {
	Height: number,
	AirMargin: number,
}

-- 疾走（#639 #643）。Hairu と Tatakai は入る条件、Toku は解ける条件（Shissou.luau）、Gakaku は自分の画面の画角、Zenkei は上体の傾き、
-- Hajime は入った瞬間の煙、Kemuri は走っている間の足もとの煙
export type ShissouSection = {
	Yuko: boolean,
	Bai: number,
	Kankaku: number,
	Hairu: { Wariai: number, Byo: number },
	Tatakai: { Kyori: number, Byo: number },
	Toku: { Wariai: number, Byo: number, Ashidome: number },
	Gakaku: { Do: number, Iri: number, Modoshi: number },
	Zenkei: { Do: number, Iri: number, Modoshi: number },
	Hajime: {
		Kazu: number,
		Byo: number,
		Hayasa: { number },
		Ookisa: { { number } },
		Toumei: { { number } },
		Iro: { number },
	},
	Kemuri: {
		Kankaku: number,
		Kazu: number,
		Todoku: number,
		Byo: number,
		Hayasa: { number },
		Ookisa: { { number } },
		Toumei: { { number } },
		Iro: { number },
	},
}

export type DamageSection = {
	FlinchImmunity: number,
	KizetsuImmunity: number,
	GetUpInvulnerable: number,
}

-- 派手な版の C4 の煙玉の炸裂（#49）。外の玉（Tama 個）は判定の半径の Hajime 倍の距離から Kyori 倍まで広がり、直径は
-- HajimeOkisa スタッドから半径の Okisa 倍まで膨らむ。内の濃い玉（Uchi 個）は UchiKyori 倍まで、直径は UchiOkisa 倍まで。
-- どの玉も、縁が中心（刃の体）から Nuke スタッドより内へ入らない距離に置く（足りなければ外へずらす）。
-- 芯は地面から ShinTakasa の所の閃光で、直径 ShinHajime スタッドから半径の Shin 倍まで膨らんで ShinNokori 秒で消える。
-- 外の玉は Nokori 秒、内の玉は UchiNokori 秒で消える（芯から散る筋は #49 の PM判断 2026-11-01 09:40 で消した）
export type KemuriHadeDef = {
	Tama: number,
	Hajime: number,
	HajimeOkisa: number,
	Kyori: number,
	Okisa: number,
	Toumei: number,
	Iro: { number },
	Uchi: number,
	UchiKyori: number,
	UchiOkisa: number,
	UchiToumei: number,
	UchiIro: { number },
	UchiNokori: number,
	Nokori: number,
	Nuke: number,
	Shin: number,
	ShinHajime: number,
	ShinTakasa: number,
	ShinNokori: number,
	ShinIro: { number },
}

-- 派手な版の C6 の締めの衝撃（#49）。地面の輪（Wa 本の棒、径の向きの幅 Haba・厚み Atsumi）は判定の半径の Hajime 倍から、
-- 外の縁が判定の半径に来るまで Nokori 秒で広がって消える。後を追う細い輪（Nami 本、幅 NamiHaba）は NamiOkure 秒遅れて、
-- 外の縁が半径の NamiSoto 倍まで（体の中心の高さの一閃は #49 の PM判断 2026-11-01 09:40 で消した）
export type ShogekiHadeDef = {
	Wa: number,
	Haba: number,
	Atsumi: number,
	Hajime: number,
	Toumei: number,
	Iro: { number },
	Nokori: number,
	Nami: number,
	NamiHaba: number,
	NamiSoto: number,
	NamiToumei: number,
	NamiIro: { number },
	NamiOkure: number,
}

-- 派手な版の投げた手裏剣の残光（#49）。手裏剣の後ろへ Nagasa スタッド（締めの判定の手裏剣は ShimeNagasa）まで延び、
-- 投げた所より後ろへは延ばさない。手裏剣の側の幅 Haba・透明度 Toumei から、後ろの端で幅 0・透明にする。Hikari は光り方（LightEmission）
export type ZankoDef = {
	Nagasa: number,
	ShimeNagasa: number,
	Haba: number,
	Toumei: number,
	Hikari: number,
	Iro: { number },
	ShimeIro: { number },
}

-- 命中の印1種（#632。前は光の玉と細い円の線で、武器の筆の軌跡と絵柄が合わなかった）。当たった所に、カメラへ向けた筆の絵を
-- 出し、Nokori 秒で広がりながら消す（HibanaHade.hamonOf）。Shibuki は飛び散る飛沫（攻め手から遠ざかる向きへ長く跳ねる）、
-- Enso は筆の輪で、値はどちらも直径の始めと終わり（スタッド。省くと出さない）。Akarusa は光の強さ（BillboardGui の
-- Brightness）、Iro は色（省くと攻め手の武器種の軌跡の色。WazaMitame.Bukishu の Iro と Iro2）。描くのはクライアントの
-- HibanaController
export type HamonDef = {
	Shibuki: { number }?,
	Enso: { number }?,
	Nokori: number,
	Akarusa: number,
	Iro: { number }?,
}

-- 酉花の毒の見た目の色（#141）。毒の煙玉の外と内と芯、投げた手裏剣の残光
export type DokuHadeDef = {
	KemuriIro: { number },
	KemuriUchiIro: { number },
	KemuriShinIro: { number },
	ZankoIro: { number },
	ZankoShimeIro: { number },
}

-- 刃の攻撃の派手な版の見た目（#49）。ShimeWaza は締めの判定を持つ技（武器種・行動・段）。KemuriKyu は C4 の煙玉の重なりを
-- 抑える前の版（見比べに残す）。Hamon は命中の印の種類（Tsujo は通常の段、Shime は締め、Akusento は同じ技の1回の締めの最初の
-- 1体、Kemuri は煙玉の炸裂、Funbari は上忍・首領の踏ん張り、TekiGuard は敵のガード）
export type HibanaHadeSection = {
	ShimeWaza: { [string]: { [string]: { [number]: boolean } } },
	Doku: DokuHadeDef,
	Kemuri: KemuriHadeDef,
	KemuriKyu: KemuriHadeDef,
	Shogeki: ShogekiHadeDef,
	Zanko: ZankoDef,
	Hamon: {
		Tsujo: HamonDef,
		Shime: HamonDef,
		Akusento: HamonDef,
		Kemuri: HamonDef,
		Funbari: HamonDef,
		TekiGuard: HamonDef,
	},
}

export type HitboxSection = {
	Height: number,
	ShowShapes: boolean,
	ShapeLifetime: number,
}

-- 命中の火花の数の上限（#49）
export type HibanaSection = {
	Max: number,
	Interval: number,
}

-- 攻撃を当てたときのカメラの揺れ（#141）
export type KameraYureDef = {
	Tsujo: number,
	Shime: number,
	Tame: number,
	Ougi: number,
}

-- 当たりの手応え（#633）。重さごとの止める秒
export type TegotaeTomeDef = {
	Karui: number,
	Shime: number,
	Tame: number,
	Ougi: number,
}

-- 画角の一押し（度。負で寄る）と、寄る秒・保つ秒・戻す秒
export type GakakuOshiDef = {
	Do: number,
	Iri: number,
	Tamotsu: number,
	Modoshi: number,
}

export type TegotaeSection = {
	Aida: number,
	Tome: {
		Susumi: number,
		Oitsuki: number,
		Jogen: number,
		Kihon: TegotaeTomeDef,
		Bukishu: { [string]: TegotaeTomeDef },
		Ninzu: { Kazu: number, Tasu: number },
	},
	Gakaku: { Shime: GakakuOshiDef, Ougi: GakakuOshiDef },
}

export type GamenIroSection = {
	Haba: { Akarusa: number, Kontorasuto: number, Saido: number },
	Keigen: number,
	Hikari: {
		Kontorasuto: number,
		Modoshi: number,
		Shizumi: { Akarusa: number, Kontorasuto: number, Iri: number, Tamotsu: number, Modoshi: number },
	},
}

-- 大きい攻撃を受けた時の画面の手応え（UketaController）。Yure はカメラの揺れの強さ、Iro は画面の色の動き、Iri・Tamotsu・Modoshi は
-- その入り・保ち・戻しの秒
export type SeiatsuHikariSection = {
	Kyori: number,
	Waku: { Haba: number, Shiro: number, Toumei: number, Uki: number, Hirogaru: number },
	Fuchi: number,
	Tsubu: {
		PerStud: number,
		Jogen: number,
		Ookisa: number,
		Hiroge: number,
		Teikou: number,
		Hayasa: { Min: number, Max: number },
		Byo: { Min: number, Max: number },
	},
}
type UketaDef = {
	Yure: number,
	Iro: { Akarusa: number, Kontorasuto: number, Saido: number },
	Iri: number,
	Tamotsu: number,
	Modoshi: number,
}

-- 当てた体の白い光（Vfx.hit）の透明度と秒
export type AtariHikariDef = {
	Toumei: number,
	Nokori: number,
}

-- 当たった体の震えと留め（#633）。Haba は横の震えの幅（スタッド）、Byo は震えの秒、Tome は当たった所に留める秒、Oitsuki は
-- 本当の位置へ追い付く秒
export type AtariFurueKata = {
	Haba: number,
	Byo: number,
	Tome: number,
	Oitsuki: number,
}
export type AtariFurueSection = {
	Jogen: number,
	Kirikae: number,
	Kijun: number,
	Enkin: number,
	Karui: AtariFurueKata,
	Shime: AtariFurueKata,
	Tame: AtariFurueKata,
	Ougi: AtariFurueKata,
}

-- 武器種の構え（#141。KamaeController）。MoveSpeed より速くなると腕だけの構えへ替え、StopSpeed より遅くなると足までの構えへ戻す。
-- FadeTachi は止まって構えへ移る秒で、後ろの刀を右側から回して前へ持ってくる間。FadeHashiri は走り出す秒で、すぐ動く手応えを残す
export type KamaeSection = {
	FadeTachi: number,
	FadeHashiri: number,
	MoveSpeed: number,
	StopSpeed: number,
}

-- 空中の腕（KuchuUdeController。#141）。上腕と前腕を向ける向き（体の向きで、1 下がる間に Soto 外へ、Mae 前へ）と、
-- 標準のジャンプと落下の重みに掛ける倍率
export type KuchuUdeSection = {
	UdeSoto: number,
	UdeMae: number,
	HijiSoto: number,
	HijiMae: number,
	OmomiBai: number,
}

export type TemaeTomeiSection = {
	Yuko: boolean,
	Kin: number,
	En: number,
	Mae: number,
	Tomeido: number,
	Hayasa: number,
	Kankaku: number,
	Kie: number,
	Mikata: { Tomeido: number, Naka: number, Soto: number, Tate: number, Mae: number },
}

export type TairyokuZanzoSection = {
	Iro: { number },
	Toumei: number,
	Hazumu: number,
	Hazumi: number,
	HazumiByo: number,
}

export type KuraSukashiSection = {
	Yuko: boolean,
	Tomeido: number,
	Hayasa: number,
	ModoshiMachi: number,
	Kankaku: number,
	SotoYoyu: number,
	Ten: { { Yoko: number, Takasa: number } },
	TekiHani: number,
	TekiKazu: number,
	MakuNuno: string,
	MakuSoe: { string },
}

-- 無刀取りの見た目の弧の種類ごとの値。Haba は芯の太さ、KasaHaba は外の光の太さ（どちらもスタッド）、Nokori は走り出してから消えるまでの秒
export type MutoDoriKoDef = {
	Haba: number,
	KasaHaba: number,
	Nokori: number,
}

export type MutoDoriMitameSection = {
	Mune: number,
	WaAge: number,
	Hashiri: number,
	Okure: number,
	KoMax: number,
	OtoKankaku: number,
	Chikai: number,
	ChikaiHaba: number,
	ShinIro: { number },
	KasaIro: { number },
	ShinToumei: number,
	Ren: MutoDoriKoDef & {
		Kazu: number,
		Kaikaku: number,
		Kaiten: number,
		Hankei: { number },
		Keisha: { number },
	},
	Uchiage: MutoDoriKoDef & {
		WaKazu: number,
		NoboriKazu: number,
		NoboriKakudo: number,
	},
	Shime: MutoDoriKoDef & {
		Kiri: { { Muki: number, Keisha: number } },
	},
	Rinkaku: {
		Bun: number,
		Hajime: number,
		Akarusa: number,
		AkarusaByo: number,
		Kie: number,
	},
	Ken: {
		Kaiten: number,
		Nami: number,
		Hiku: number,
		Taka: number,
		UdeKakudo: number,
		Mae: number,
		Ato: number,
		Ire: number,
		Tsuba: number,
		Nagasa: number,
		Haba: number,
		KasaHaba: number,
		KasaToumei: number,
		Ato2: number,
		AtoToumei: number,
	},
}

-- 金鬼の金遁の見た目（#107 #141。KintonController）。輪1つの包丁の数と全長（スタッド）
export type KintonWaDef = {
	Kazu: number,
	Nagasa: number,
}

export type KintonMitameSection = {
	Iro: { [string]: { number } },
	Wa: { KintonWaDef },
	Katamuki: number,
	Retsu: number,
	Saisho: number,
	Zure: number,
	Men: number,
	Temae: { Haba: number, Toumei: number, Kin: number },
	Agari: number,
	Hane: number,
	Uki: number,
	Same: number,
	Nokori: number,
	Shizumi: number,
	Tobi: { Byo: number, Takasa: number, Kaiten: number },
	Ware: {
		Okisa: number,
		Saidai: number,
		Byo: number,
		Toumei: number,
		Hikari: number,
		Hibana: number,
		Tsuchi: number,
	},
	Netsu: { Kara: number, Hankei: number, Toumei: number, Kie: number },
	Okina: {
		Hankei: number,
		Katamuki: number,
		Kamae: number,
		KamaeKaku: number,
		DeruMae: number,
		HaraiMae: number,
		Kire: number,
		Taoshi: number,
		Yoin: number,
		YoinKatamuki: number,
		YoinByo: number,
		Kieru: number,
		KieruByo: number,
		Kiseki: { Toumei: number, UchiToumei: number, Nokori: number, Hikari: number, Iro: { number } },
		Hibana: number,
		HibanaRate: number,
		Kirari: { Okisa: number, Byo: number, Mae: number },
	},
	JimenSage: number,
	Oto: { Wa: string, Harai: string, Shime: string, KinzokuVolume: number },
	BuhinJogen: number,
}

export type KameraYureSection = {
	Bukishu: { [string]: KameraYureDef },
	Nagasa: number,
	Shindo: number,
	Yoko: number,
	Aida: number,
	Ninzu: { Kazu: number, Bai: number },
	Jogen: number,
	Yowai: { Made: number, Nagasa: number, Yoko: number },
}

-- 敵将の技を派手にする共通の層（#506）の、技の重さ（通常・チャージ・乱舞）ごとの値。KataHade 節の Dan
export type KataHadeDanDef = {
	Aura: number,
	AuraOkisa: number,
	Atsume: number,
	Hikari: number,
	Tsuzuku: number,
	Senko: number,
	SenkoMae: number,
	-- 閃光と当たりの光を、玉でなく放射の絵の札で出す時の、カメラから見て体の奥へずらすスタッド（#555。無ければ玉）
	SenkoOku: number?,
	Wa: number,
	Tsuchi: number,
	Hibana: number,
	HibanaOkisa: number,
	Yure: number,
	Hatsudo: { Sound: string, Volume: number },
	Atari: { Sound: string, Volume: number },
	-- 当たりの光の色（人物の行の DanBetsu で使う。省けば人物の Iro。#649）
	Iro: { number }?,
}

-- 武器の軌跡（UgokiController の Trail）の人物ごとの見た目（#555）。E は筋の絵（KataKazari.E の名前。無ければ無地）、Iro・Iro2 は
-- 帯の始めと終わりの色、Jumyo は帯の残る秒、Nagasa は絵 1 枚ぶんの帯の長さ（スタッド）、Futosa は帯の終わりの太さの割合、
-- Haba は帯の幅に掛ける倍率（武器の両端の間が狭い木槌・撥・巻物は、そのままだと細い線になる。無ければ 1）
export type KataHadeKisekiDef = {
	E: string?,
	Iro: { number },
	Iro2: { number },
	Jumyo: number,
	Nagasa: number,
	Futosa: number,
	Haba: number?,
	-- 動きの名前（Ugoki.actionMeiOf）ごとの帯の色（#600。段ごとに筆の色が替わる）。行の無い動きは Iro・Iro2 のまま
	Dan: { [string]: { number } }?,
}

-- 人物ごとの行。Iro は色の並び（1 つなら単色、いくつもなら当たりごとに順に回し、粒は並びの色を移ろう）、Tsuyosa は大きさと
-- 粒の数に掛ける倍率
export type KataHadeJinbutsuDef = {
	Iro: { { number } },
	Tsuyosa: number,
	Kiseki: KataHadeKisekiDef?,
	-- 体の奥に出す閃光の絵（KataKazari.E の名前。#555。無ければ放射の SHOGEKI）
	Senko: string?,
	-- 真なら、乱舞（MusouHatsudo の型）にはこの層を足さない（乱舞の見た目を別に作ってある人物。#557）
	RanbuNashi: boolean?,
	-- 真なら、チャージの型ではこの層の発動と当たりの音を鳴らさない（見た目はそのまま。型の Oto・既定の振りの音は今までどおり）
	ChargeOtoNashi: boolean?,
	-- 技の重さごとの、この人物だけの値（省いた重さと判定の無い型は Dan の共通の値。#649。Senko・Wa・Tsuchi・Hibana は 0 なら
	-- 出さない）
	DanBetsu: { [string]: KataHadeDanDef }?,
}

export type KataHadeSection = {
	Dan: { Tsujo: KataHadeDanDef, Charge: KataHadeDanDef, Ranbu: KataHadeDanDef },
	Jinbutsu: { [string]: KataHadeJinbutsuDef },
	AtsumeHankei: number,
	HankeiKitei: number,
	TsuchiIro: { number },
	SenkoByo: number,
	WaByo: number,
	HibanaByo: number,
	HikariByo: number,
	HikariToumei: number,
	YureKyori: number,
	AtariMax: number,
	AtariAida: number,
	OtoAida: number,
}

-- 派手な見た目でだけ替える弧の決め方（省いた値は今までの見た目の決め方のまま）。Mawashi は弧の面を、弧の中心を通る上の軸の
-- 周りに回す角度（度。右が正）、Taoshi は横の軸の周りに倒す角度（度。前の縁が上がる向きが正）。前と上の縦の面は後ろのカメラから
-- 真横に見えて細い柱に潰れる（2026-10-30 の Studio の撮影。6段目と C3 の追い打ち）ので、面を回すか倒して後ろからも弧に見せる
export type FurinukiKoHadeDef = {
	Men: ("Yoko" | "Tate")?,
	Ugoki: ("Harai" | "Tsuki")?,
	Kara: number?,
	Made: number?,
	Katamuki: number?,
	Takasa: number?,
	Mawashi: number?,
	Taoshi: number?,
}

-- 振り抜きの弧1つの決め方（#49。形の決め方は Furinuki.luau）。技の Hits の Hit 番目の判定の時刻に出す（繰り返す判定は回数だけ）。
-- Men は弧を描く面で、Yoko は水平の面を前の軸の周りに Katamuki 度（右が上がる向きが正）だけ傾けた面、Tate は前と上の縦の面。
-- Ugoki は出し方で、Harai は Kara の端から Made の端へ順に出して払い、Tsuki は全体を内から外へ広げる。
-- Kara と Made は判定の向きからの角度（度。Yoko は右が正、Tate は上が正で 90 が真上・180 が真後ろ）。判定の中に収まらない分は
-- Furinuki.koOf が真ん中の側へ縮める。Takasa は判定の原点（体の中心）からの高さ（スタッド）。
-- Shime が真なら、その判定の最後の回（繰り返さない判定はその1回）を締めの一閃にする。Kaeshi が真なら、ガードカウンターの返しの
-- 弧にする（役目 Kaeshi。#56）。Futosa は帯の太さの倍率（省くと 1。牛刀の幅広の刃。#141）。Hade は派手な見た目でだけ替える値
-- （どれも派手な見た目の Furinuki 節の Hade でだけ見て、今までの見た目は見ない）
export type FurinukiKoDef = {
	Hit: number,
	Men: "Yoko" | "Tate",
	Ugoki: "Harai" | "Tsuki",
	Kara: number,
	Made: number,
	Katamuki: number?,
	Takasa: number?,
	Shime: boolean?,
	Kaeshi: boolean?,
	Futosa: number?,
	Hade: FurinukiKoHadeDef?,
}

-- 手足の先の短い光（オーラ。Neon の小さな玉）。Okisa は満ちたときの直径（スタッド）、Toumei は満ちたときの透明度、Iro は色
-- （0〜255 の赤・緑・青）。見た目 Kiseki の一番早い判定の Mae 秒前に出始めて判定の時刻に満ち、最後の判定の Ato 秒後に消える
export type FurinukiAuraSection = {
	Okisa: number,
	Toumei: number,
	Iro: { number },
	Mae: number,
	Ato: number,
}

-- 派手な見た目の、役目（連撃の Ren、締めの Shime、ガードカウンターの返しの Kaeshi）ごとの値。Saki・Hirogari・Nokori は弧の秒（今までの見た目と同じ意味）、
-- Haba は外の光の帯の真ん中の太さ、Shin は芯の帯の真ん中の太さ（スタッド）、Toumei と ShinToumei は満ちたときの外の光と芯の
-- 透明度、Iro と ShinIro は外の光と芯の色、Akarusa は判定の時刻の芯の明るさ（Beam の Brightness）。
-- Kiseki は手足の軌跡（Trail）の残る秒（Nokori）と明るさ（Akarusa）。AuraIro は手元の光の色、AuraFukurami は判定の時刻に
-- 手元の光を膨らませる割合
export type FurinukiHadeKisekiSection = {
	Nokori: number,
	Akarusa: number,
}

export type FurinukiHadeYakuSection = {
	Saki: number,
	Hirogari: number,
	Nokori: number,
	Haba: number,
	Shin: number,
	Toumei: number,
	ShinToumei: number,
	Iro: { number },
	ShinIro: { number },
	Akarusa: number,
	Kiseki: FurinukiHadeKisekiSection,
	AuraIro: { number },
	AuraFukurami: number,
}

-- 派手な見た目の手元の光。Okisa は満ちたときの直径、Toumei は満ちたときの透明度、YamaToumei は判定の時刻の透明度、YamaMa は
-- 判定の時刻の前後に膨らませる秒、Mae と Ato は今までの見た目の Aura と同じ
export type FurinukiHadeAuraSection = {
	Okisa: number,
	Toumei: number,
	YamaToumei: number,
	YamaMa: number,
	Mae: number,
	Ato: number,
}

-- 受けの集中光（ガードカウンターの返しの前。#56 の PM判断 2026-10-31 09:24）。Mae と Takasa は判定の原点（体の中心）から
-- 前と上へのずれ（スタッド）、Kasa は出したときの金の暈の直径、ShinHajime・ShinMitsu・ShinOwari は白い芯の出したとき・
-- 返しの判定の時刻・消えるときの直径、KasaToumei と ShinToumei は満ちたときの透明度、KasaIro と ShinIro は色、
-- Nokori は返しの判定の時刻から消えるまでの秒（攻撃の速さ 1 のとき）
export type FurinukiUkeSection = {
	Mae: number,
	Takasa: number,
	Kasa: number,
	KasaToumei: number,
	KasaIro: { number },
	ShinHajime: number,
	ShinMitsu: number,
	ShinOwari: number,
	ShinToumei: number,
	ShinIro: { number },
	Nokori: number,
}

export type FurinukiBukishuIroDef = {
	Iro: { number },
	ShinIro: { number },
	AuraIro: { number },
}

-- 派手な見た目の振り抜きの弧と手元の光（#49 の PM判断 2026-10-30 23:32）
export type FurinukiHadeSection = {
	HabaSaisho: number,
	Yama: number,
	Zure: number,
	SetsuKakudo: number,
	TsukiKara: number,
	MaeKoi: number,
	MaeHaba: number,
	Kiekata: number,
	ShinKiekata: number,
	Hosoru: number,
	PikaNokori: number,
	Aura: FurinukiHadeAuraSection,
	Uke: FurinukiUkeSection,
	Yaku: {
		Ren: FurinukiHadeYakuSection,
		Shime: FurinukiHadeYakuSection,
		Kaeshi: FurinukiHadeYakuSection,
	},
	-- 武器種ごとの役目の色の差し替え（Yaku の Iro・ShinIro・AuraIro）。無い武器種は Yaku の色のまま
	BukishuIro: { [string]: { [string]: FurinukiBukishuIroDef } },
}

-- 振り抜きの弧と手元の光（#49）
export type FurinukiSection = {
	HankeiWariai: number,
	Haba: number,
	HabaSaisho: number,
	SetsuKakudo: number,
	Saki: number,
	Hirogari: number,
	Nokori: number,
	TsukiKara: number,
	Toumei: number,
	Hikari: number,
	Iro: { number },
	Aura: FurinukiAuraSection,
	Hade: FurinukiHadeSection,
	Waza: { [string]: { [string]: { [number]: { FurinukiKoDef } } } },
}

-- 下忍と上忍で共通の敵の能力値
export type EnemySection = {
	DisplayName: string,
	MaxHealth: number,
	WalkSpeed: number,
	Damage: number,
	AttackRange: number,
	AttackCooldown: number,
	-- 斬り（#99）。攻撃を始めてから斬る（届くかを確かめて当てる）までの秒、斬る前に踏み込む秒と距離（スタッド）、
	-- 当てる扇の開き（度）
	KiruMa: number,
	FumikomiJikan: number,
	Fumikomi: number,
	KiruKakudo: number,
	-- 攻撃を受けたプレイヤーの反応
	Reaction: Reaction,
	Scale: number,
}

-- 敵が攻撃を受けたときの反応（のけぞり・地上の押し戻し・吹き飛び・打ち上げ・ダウン・起き上がり）
-- とどめの吹き飛び（#633。Shitome.luau）
export type ShitomeSection = {
	-- 倒した当たりの反応ごとの初速（スタッド/秒）。Yoko は水平、Ue は上向き
	Nokezori: { Yoko: number, Ue: number },
	Fukitobi: { YokoBai: number, YokoJogen: number, UeBai: number, UeJogen: number },
	Uchiage: { YokoBai: number, YokoKagen: number, UeBai: number, UeJogen: number, Chuugaeri: number },
	Tome: number,
	Nami: number,
	OkureJogen: number,
	Sori: { number },
	SoriByo: number,
	Hineri: number,
	Katamuki: number,
	KaitenJogen: number,
	Barake: { Hayasa: number, Muki: number },
	Hane: { Saitei: number, Yoko: number, Ue: number },
	Suberi: { Kyori: number, Byo: number },
	Ne: { Takasa: number, Katamuki: number },
	Kemuri: { Kankaku: number, Kazu: number, Saitei: number, Todoku: number },
	Seiatsu: { Reaction: Reaction, Tsuyosa: number },
	-- 将の体の、水平と上向きの初速の幅（下限と上限）と、当たった姿で止める秒
	Sho: { Yoko: { number }, Ue: { number }, Tome: number },
}

export type EnemyReactionSection = {
	Gravity: number,
	KnockbackLift: number,
	LaunchLift: number,
	LaunchDrift: number,
	AirLift: number,
	AirDrift: number,
	Flinch: number,
	Down: number,
	GetUp: number,
	TaoreByo: { [string]: number },
	TaoreAge: number,
	TaoreAgeByo: number,
	Seni: {
		SoraKakudo: number,
		SoraSokudo: number,
		NeruByo: number,
		OkiruByo: number,
		TakasaKyoku: number,
		Ne: { [string]: { Takasa: number, Katamuki: number } },
	},
	JoninScale: number,
	FlinchPush: number,
	JoninFlinchPush: number,
	FlinchPushTime: number,
	RockSlideOff: number,
	Shitome: ShitomeSection,
}

-- 無双の最終段の吹き飛び（#108 の PM判断 2026-11-04 21:04。MusouFuttobi.luau）
export type MusouFuttobiSection = {
	Genin: number,
	Jonin: number,
	Shuryo: number,
	Player: number,
	Jotai: string,
	Chikara: number,
	Saidai: number,
	Okure: number,
	ChakuchiDown: number,
	HoldMax: number,
}

-- 上忍と首領の個体ののけぞりの窓（#99 の PM判断 2026-10-30）。のけぞる秒、のけぞりの合計の上限、上限の後に踏ん張る秒、
-- 連なりを続ける間、踏ん張る間に入った後に次の型を選べるまでの秒。決め方は Hirumi.luau
export type HirumiDef = {
	Byo: number,
	Gendo: number,
	Taisei: number,
	Tsunagi: number,
	Kaeshi: number,
}

export type HirumiSection = {
	Jonin: HirumiDef,
	Shuryo: HirumiDef,
}

-- 敵軍の上忍と首領の個体のガード（#108 の PM判断 2026-11-04 20:48）。決め方は TekiGuard.luau
export type TekiGuardSection = {
	-- 目視できる攻撃の機会ごとの開始率（階級ごと）
	-- Namae は名前のある将（Characters.namaeAriKa）、Ippan は名前の無い役と試験用の NPC。Mikata は味方軍の名前のある将と付いてくる人物
	Ritsu: { Ippan: number, Namae: number, Shuryo: number, Mikata: number },
	-- ステージ ID ごとに、敵軍の階級の率を上書きする（書いた階級だけ。Kamae.ritsuOf）
	StageRitsu: { [string]: { [string]: number } },
	-- 当たってから構えるまでの反応の猶予（秒）、当たりが来ないまま解くまでの秒、解いてから次に引けるまでの間隔（秒）
	Hanno: number,
	Keizoku: number,
	Kankaku: number,
	-- 防いだら残りをこの秒まで延ばす秒と、構えを始めてからの上限の秒
	Iji: number,
	Tsunagi: number,
	Joshi: number,
	-- 構えを解いて反撃に出すチャージの型の ID
	Charge: { [string]: boolean },
	-- 正面の角度（度）と、攻撃がこちらへ向いているとみなす角度（度）
	Kakudo: number,
	MukiKakudo: number,
	-- 届く距離に足す余裕と、機会にする距離の上限（スタッド）
	TodokuYoyu: number,
	TodokuJoshi: number,
	-- 防げる当たりの種類（Attack・ChargeKogeki・GuardCounter・Ougi・Hikei）
	Fusegu: { [string]: boolean },
	-- 実際に防いだ当たりの数で、はめの見張りの用意を始める回数と、数える窓（秒）。Hamari.luau
	Hamari: { Kaisu: number, Mado: number },
}

-- 下忍の体（実体化圏の両軍の下忍の個体と、窓口で出した敵）の動き
export type EnemyAISection = {
	AggroRange: number,
	AITickInterval: number,
	CorpseLifetime: number,
	PlayerGap: number,
}

-- 実体化圏の下忍の個体。サーバー全体の上限と、まとまりの取り分のうち味方軍に回す割合と、味方軍の枠のうち増援・奇襲中の伏兵の
-- 共用枠と、枠の返却の求めの増やし方と、出し入れの間隔と位置
export type GeninKotaiSection = {
	MaxKotai: number,
	TouchBairitsu: number,
	MaxKotaiStage: { [string]: number }?,
	MaxPerTickStage: { [string]: number }?,
	HojuTomeNokoriStage: { [string]: boolean }?,
	MikataRate: number,
	MikataRateStage: { [string]: number }?,
	KyoyoWaku: number,
	KyoyoWariai: number,
	MikataReclaimStep: number,
	Interval: number,
	MaxPerTick: number,
	TekiShutsugenJogen: { Byo: number, Kazu: number },
	Spread: number,
	WideSpread: number,
	PopDistance: number,
	ViewMargin: number,
	HomeRadius: number,
	KaramachiWait: number,
	KaramachiMinDistance: number,
}

-- 下忍の個体の体のプール。出撃したときに先に作る体の数と、プールに置ける体の数の上限（軍ごと。ひな形ごとに数える）
export type KotaiPoolSection = {
	Prewarm: {
		Mikatagun: number,
		Tekigun: number,
	},
	MaxIdle: {
		Mikatagun: number,
		Tekigun: number,
	},
	PrewarmPerFrame: number,
}

-- 下忍の個体の上限を比べる負荷の記録（#76）。数える間隔、攻撃の届く範囲と近くの距離、空白に数える秒数、記録の上限の秒数、警戒線
export type KotaiFukaSection = {
	Interval: number,
	MemoryInterval: number,
	KogekiKyori: number,
	ChikakuKyori: number,
	KuhakuMin: number,
	MaxByo: number,
	KeikaiHeartbeat: number,
	KeikaiFrame: number,
	KeikaiAkka: number,
	IdouSokudo: number,
	GekihaGo: number,
	JuyoShikii: { number },
	BamenJuyo: number,
	BamenMax: number,
	KanbikiWariai: number,
	HannouKankaku: number,
	HannouSaidai: number,
}

-- 攻撃トークン。1人のプレイヤーを同時に攻撃できる下忍の数と、渡し方
export type KogekiTokenSection = {
	PerPlayer: number,
	Range: number,
	Interval: number,
	Rest: number,
	MaxHold: number,
	WaitGap: number,
}

-- プレイヤーの視界。クライアントがカメラを送る間隔と、下忍を視界の外に出すときの判定
export type CameraViewSection = {
	Interval: number,
	Stale: number,
	Margin: number,
	FarDistance: number,
	MaxDistance: number,
	FallbackHeight: number,
	FallbackFov: number,
	FallbackAspect: number,
	SpawnPitch: number,
	ChushiUe: number,
}

-- ガードを始めたときに、カメラの水平の向きをキャラクターの正面へそろえる速さ（#56）
export type GuardCameraSection = {
	Duration: number,
	MinAngle: number,
}

-- 下忍の個体の枠の配分。近いプレイヤーのまとまりにする距離
export type KotaiHaibunSection = {
	GroupDistance: number,
}

-- 実体化圏。プレイヤーの周りで、上忍と首領を個体として出す範囲と、個体の動き
export type KasanariSection = {
	PlayerHankei: number,
	ShoYoyu: number,
	HeiYoyu: number,
	MinZure: number,
	MaxZure: number,
	Mae: number,
	SaikiHanare: number,
	Kioku: number,
	ShoAna: number,
	ShoAnaMiru: number,
	DoshinZure: number,
	DoshinHanare: number,
	SemeAida: number,
	SemeNebari: number,
}

-- 近くの味方への短い加勢（#102。Engun.luau）
export type EngunSection = {
	Tomaranai: { Shuryo: boolean, Kyoteki: boolean },
	KohoHani: number,
	RidatsuHani: number,
	ShoWaku: number,
	HeiWaku: number,
	Kioku: number,
	ShoBairitsu: number,
	AiteNashiHani: number,
}

-- 将の登場の煙（#336）。決まりは Tojo.luau
export type TojoSection = {
	Okure: number,
	Takasa: number,
	Kasane: boolean,
}

-- 拠点の守備の補充を拠点の中央と四隅から出す（#482 #631）。決まりは ShubiChuo.luau
export type ShubiChuoSection = {
	Enabled: boolean,
	SagasuHankei: number,
	SagasuKizami: number,
	TakasaSa: number,
	KaradaHaba: number,
	KaradaTakasa: number,
	Hankei: number,
	Kigen: number,
	Chirasu: boolean,
	SumiWariai: number,
	SumiSagasu: number,
	KatamariMin: number,
	KatamariMax: number,
	KatamariHankei: number,
	MatsuNokori: number,
	MemberHanare: number,
}

export type EventSceneDoguSection = {
	Kuzusu: { Okure: number, Omosa: number, Fukasa: number, Mawari: number, Hankei: number },
	Hakobu: { Joge: number, Katamuki: number, Shuki: number },
	Hojo: {
		Iro: { number },
		Hikari: number,
		Todoku: number,
		Yoko: number,
		Ue: number,
		Akarusa: number,
		Kontorasuto: number,
	},
	Kyoku: { Modoshi: number },
	MeIchi: { [string]: { { number } } },
}

-- 戦闘中に橋が落ちる段の効果（#666。HashiOchi.luau・HashiService・HashiOchiController）
export type HashiOchiSection = {
	Yokoku: number,
	Kuzureru: number,
	OkuKyori: number,
	PlayerWa: number,
	ShoWa: number,
	TaiWa: number,
	KishiYohaku: number,
	Oto: string,
	Hibana: { Kazu: number, Rate: number, Hayasa: { number }, Okisa: number, Byo: { number } },
	Tome: {
		Kankaku: number,
		Atsusa: number,
		Kasane: number,
		Shita: number,
		Takasa: number,
		Yohaku: number,
		Kuchi: number,
		Dogu: { { Na: string, Yoko: number } },
		Kui: { Takasa: number, Futosa: number },
		Nawa: { Takasa: { number }, Futosa: number, Tarumi: number },
		Kemuri: number,
	},
	Miseba: {
		Mae: number,
		Ato: number,
		Erabu: number,
		HogoAto: number,
		Kuroobi: number,
		Camera: { Yoko: number, Oku: number, Takasa: number, Yori: number, Mato: number },
		Yure: { Katachi: { Nagasa: number, Yoko: number } },
		Kakusu: number,
		Nokosu: { string },
		Suimen: number,
		Kyoku: { Mae: number, Bai: number, Iri: number, Ma: number, Modoshi: number },
		Oto: { { Okure: number, Na: string, Onryo: number } },
		Hi: {
			Mae: number,
			Owari: number,
			Suji: { number },
			Futosa: number,
			Tama: number,
			Uki: number,
			Rate: number,
			Okisa: number,
			Iro: { number },
			Kogeta: { number },
		},
		Bakuhatsu: { { Okure: number, Naga: number, Yure: number, Hikari: number } },
		Hinotama: { Kazu: number, Okisa: { number }, Nobiru: number, Kieru: number, Chiru: number },
		Kemuri: {
			Kazu: number,
			Okisa: { number },
			Okure: number,
			Nobiru: number,
			Usureru: number,
			Kieru: number,
			Agaru: number,
			Chiru: number,
			Iro: { number },
		},
		Hibana: number,
		Haneru: {
			Kazu: number,
			Ookisa: { number },
			Yoko: { number },
			Ue: { number },
			Naga: number,
			Mawari: number,
			Omosa: number,
			Rankan: number,
		},
		Oreru: { Hajime: number, Byo: number, Kakudo: number, Omosa: number },
		Mizu: {
			Okure: number,
			Futosa: number,
			Takasa: number,
			Nokori: number,
			Shibuki: number,
			Iro: { number },
			Hamon: { number },
			HamonByo: number,
			HamonHaba: number,
		},
		Zangai: {
			Hajime: number,
			Ukabu: number,
			Maruta: { { Yoko: number, Naga: number, Nagasa: number, Futosa: number, Muki: number } },
			Yure: { Takasa: number, Kakudo: number, Byo: number },
			Mieru: number,
			Kemuri: { Byo: number, Rate: number, Okisa: { number }, Ikiru: number, Hayasa: number },
		},
	},
}

export type EventSceneMachiSection = {
	Jogen: number,
	Koma: number,
	Ireru: number,
	Takasa: number,
	Hajimari: number,
}

export type EventSceneYoriSection = {
	Fov: number,
	YakushaTakasa: number,
	MeTakasa: number,
	MiruTakasa: number,
	JimenYoyu: number,
}

-- 遠くの交戦の損害の倍率（#563。Enkei.luau）。Bai は遠く（Toi より遠いか出撃メンバーがいない）の倍率、Chikai 以内は 1、
-- その間は直線でつなぐ
export type EnkeiSection = {
	Bai: number,
	Chikai: number,
	Toi: number,
}

export type JittaikakenSection = {
	AppearRadius: number,
	DisappearRadius: number,
	Interval: number,
	HomeRadius: number,
	CorpseLifetime: number,
}

-- 行軍の歩調（Kogun.luau）
export type KogunSection = {
	Kyori: number,
	Yose: number,
	Shita: number,
	UgokiByo: number,
}

-- 上忍と首領の型1つ。予備動作（YobiDosa 秒）の後に判定を出し（Active 秒）、後隙（Recovery 秒）の間は動かない。
-- 判定は予備動作の後 Delay 秒で出る。形・威力・反応の書き方はプレイヤーの技の判定と同じで、威力は 倍率 × 上忍の攻撃
-- 敵将の型の音 1 つ。Sound は Sounds.luau の登録表の名前で、Volume はこの型で鳴らす音量（新しい素材を足さずに流用する）
export type KataOtoItem = {
	Sound: string,
	Volume: number,
}

-- 敵将の型の振りと当たりの音。Saigo は最後の判定の時刻の振りの音。判定の無い型（Hits が空）は、予備動作の終わりに 1 回だけ振りの音を鳴らす
export type KataOtoDef = {
	Furi: KataOtoItem,
	Atari: KataOtoItem?,
	Saigo: KataOtoItem?,
}

-- 型の間に体を横へずらす短い移動（#194 の PM判断 2026-11-20 13:45。狐白の変わり身の候補だけ。計算は Kawarimi.luau、体を動かすのは
-- JoninKotaiService と Combat/FumikomiDosa）。型を出し始めて Hajime 秒後から Jikan 秒で、相手の方を向いたまま横へ Kyori スタッド
-- 動く。壁・門・道の障壁・足元の端の手前で距離だけを打ち切り、動ける距離が Saitei スタッドより短い側へは動かない
export type KawashiDef = {
	Kyori: number,
	Hajime: number,
	Jikan: number,
	Saitei: number,
}

-- 人物の型の見た目（#194 の本人の依頼 2026-11-24「無双に各人らしい明瞭な軌跡・飛翔体。岩爺チャージは幻術だと分かる派手な表現。
-- 通常カメラで攻撃予兆・当たりを見失わないこと、判定・ダメージは維持、既存素材優先。新規アップロード禁止」）。
-- 大きさは判定の半径（最初の判定の形の Radius）から決め、判定の範囲の外へは描かない。素材は、エンジンの組み込みの粒の絵と
-- 部品の色だけ（新しい画像・音・メッシュは無い）。
-- Kind は種類。Zangeki は刀の軌跡と、当たりごとの斬撃の弧（狐白）。Shuriken は当たりごとに放射に飛ぶ手裏剣と残光（咲耶）。
-- Shikkoku は体にまとう闇と、当たりごとに広がる闇の輪と柱（岩爺の無双）。Genjutsu は予備動作の間に広がる陣と巡る鬼火、
-- 当たりの閃光（岩爺の術）。この 4 つは KataEnshutsuController が描く。
-- 伊賀3 の甲賀の敵将 5 人（#294〜#298）の種類は、人物の名前で始まる名前にし（例 OtoUsagi）、人物ごとの描き手
-- （src/client/KataEgaku/<人物>.luau）が描く（描き手の形は src/client/KataEgakuDogu.luau。Kazu の意味は描き手ごと）。
-- Iro は主の色、Iro2 は副の色（{ r, g, b }。0〜255）。Kazu は種類ごとの数（Zangeki は弧の開きの度、Shuriken は 1 回に飛ぶ枚数、
-- Shikkoku は 1 回に立つ柱の数、Genjutsu は鬼火の数）。Nobi は当たりの見た目が判定の半径まで届く秒数（判定の間隔より短く）、
-- Nokori はその後に消えるまでの秒数。Gamen は締めの当たりで近くのプレイヤーの画面の色を替える強さ（0〜1。0 は替えない）、
-- GamenByo はその秒数。Yure は締めの当たりのカメラの揺れの強さ（0 は揺らさない）
export type KataEnshutsuDef = {
	Kind: string,
	Iro: { number },
	Iro2: { number },
	Kazu: number,
	Nobi: number,
	Nokori: number,
	Gamen: number,
	GamenByo: number,
	Yure: number,
	-- 糸の網の見た目（#306。計算は AmiEnshutsu.luau）。Shime は締まりきった網の、判定の半径に対する倍率（無ければ 1 = 締まらない）。
	-- ShimeMachi は最後の判定から網が締まり始めるまでの秒（無ければ 0）。最後の判定の瞬間まで、網は判定の半径いっぱいに張ったまま
	Shime: number?,
	ShimeMachi: number?,
	-- 宙に書く字の見た目（#486。計算は IchiyaEnshutsu.luau、字の形は MojiKaku.luau の表）。Ji は書く字（当たりごとに順に回す）、
	-- IroNami は画の色の並び（画ごとに順に回す）
	Ji: { string }?,
	IroNami: { { number } }?,
	-- 締めの光る粒と煙を減らし、操作キャラの後ろのカメラ向けに置き直す（操作キャラの奥義だけ。締めの衝撃は WazaMitame の Shime の
	-- 層が描く。今は宇迦と於兎。#649）
	ShimeBetsu: boolean?,
	-- 上に重ねる見た目の種類（#552）。Kind の見た目はそのままで、この種類の描き手（KataEgaku）も同じ時刻に呼ぶ。2 つ以上重ねるなら
	-- 並びで書く（#697。書いた順に呼ぶ）
	Kasane: (string | { string })?,
	-- 体の後ろへずらして置く物の離れ（スタッド。負なら前。省くと描き手の値。今は於兎の乱舞の大兎）
	Ushiro: number?,
	-- 体の後ろに開く尾の置き方（#612。省くと描き手の値。今は宇迦の九尾）
	O: OMitameDef?,
	-- 光る部品の輪と線の代わりに、筆と巻物の絵で描く（操作キャラの奥義だけ。今は於兎の陣と紙の輪。#634）
	Fude: boolean?,
	-- 筆の層の並び（Kind が FudeSo の時。#614）。操作キャラの技（WazaMitame 節）と同じ層で、使える種類 Shu は Fude・Obi・Kami。
	-- 秒・数は層ごとに書き、上の Kazu・Nobi・Nokori は使わない。色は、層に無ければ上の Iro・Iro2
	So: { WazaMitameSoDef }?,
}

export type KataDef = {
	-- 型を出し始める、狙う相手の中心までの水平の距離の上限（間合い。スタッド）
	Maai: number,
	-- 型を選ぶ重み。間合いに入っている型の重みの合計に対する割合が、選ぶ確率になる
	Weight: number,
	YobiDosa: number,
	Active: number,
	Recovery: number,
	Hits: { HitDef },
	-- 判定の時刻ごとの1打の踏み込み（スタッド。#99）。無ければ踏み込まない
	Fumikomi: number?,
	-- 予備動作の前半に狙う相手の方へ向き直れる、始めの向きからの左右の上限（度。#99）。無ければ始めから狙いを固定する
	Tsuibi: number?,
	-- true なら、岩と道の障壁の壁に遮られる型（#91）。判定を出す位置から見通せない相手（狙う相手を選ぶときと同じ見通し）には
	-- 当たらない。無ければ形に入った相手すべてに当たる
	Saegirareru: boolean?,
	-- true なら、明示的に耐える型（#99 の PM判断 2026-10-30）。予備動作から判定の終わり（Active の終わり）まで、のけぞりの攻撃で
	-- のけぞらずに踏ん張る（Hirumi.luau）。無ければ、のけぞりの攻撃でのけぞり、型をやめる
	Taeru: boolean?,
	-- この距離より近い相手には、この型を選ばない（スタッド。#108）。Tsugi で続けて出すときは見ない
	MaaiUchi: number?,
	-- 型を終えたら、続けてこの型を出す（型 ID。#108）。次の型の間合いに相手がいなければ続けない。のけぞったら続かない
	Tsugi: string?,
	-- この型を出してから、次に選べるまでの秒数（#108）
	Machi: number?,
	-- 個体が出てから、この型を初めて選べるまでの秒数（#108）
	HajimeMachi: number?,
	-- true なら、足元の範囲を予備動作の間だけでなく判定の終わりまで残す（#108。続けて当たる型の、当たる範囲を見せ続ける）
	YochoNokoru: boolean?,
	-- 分銅の動き（#108。描くのはクライアントの KusariController。計算は Kusari.luau）
	Kusari: KusariDef?,
	-- true なら、予備動作の間、目を光らせる（カルマの瞳術。#108。描くのは KusariController）
	Hitomi: boolean?,
	-- 型の間に体を大きくする（アウンの巨人の一撃。#108。描くのはクライアントの KyojinController。計算は Kyojin.luau）
	Kyojin: KyojinDef?,
	-- true なら、型の出し始めに無双乱舞の発動音を 1 回鳴らす（MusouOto.luau。#138）
	MusouHatsudo: boolean?,
	-- true なら、最初の判定の時刻に棍棒の接地音を 1 回鳴らす（TatakiOto.luau。#138）
	Settchi: boolean?,
	-- 振りと当たりの音（KataOto.luau。#138）。省くと振りは Swing だけ
	Oto: KataOtoDef?,
	-- true なら、型の間、近くのプレイヤーの画面を夕闇の色にする（アトザの逢魔刻。#108。描くのは OmagatokiController。計算は Omagatoki.luau）
	Omagatoki: boolean?,
	-- チャージ扱いの型（#108 の PM判断 2026-11-04 22:45）。成立した命中で吹き飛ばす（締めの判定に Futtobi。瞳術だけ飛ばさない。#108 の PM判断 2026-11-05 18:38）。
	-- 敵のガードの反撃が選ぶのにも使う
	Charge: boolean?,
	-- true なら、型の秒を攻撃の速さで割らない（#194 の試験用の型。クリップを本来の速さで流すので、首領や兵站切断でも同じ長さ。Kata.timelineOf）
	Tosoku: boolean?,
	-- 型の間に体を横へずらす短い移動（#194 の狐白の変わり身の候補だけ。判定も無敵も足さない）。無ければ動かない
	Kawashi: KawashiDef?,
	-- 人物らしい軌跡・飛翔体・術の見た目（#194 の本人の依頼 2026-11-24。伊賀2 の岩爺・咲耶・狐白の無双と、岩爺の術）。
	-- 見た目だけで、判定の形・秒・威力には関わらない。描くのはクライアントの KataEnshutsuController、計算は KataEnshutsu.luau
	Enshutsu: KataEnshutsuDef?,
	-- 判定の出ている間（Active）だけ、体の左右に半透明の体の写しを並べる（分身。#293）。見た目だけで、判定の形・秒・威力には
	-- 関わらない。描くのはクライアントの BunshinController、計算は Bunshin.luau
	Bunshin: BunshinDef?,
	-- 狙撃の型（#409。孫市の一発必中）。Tobidogu 節の Sogeki の行の名前。判定（Hits）は持たず、予備動作の間 TobidoguService が
	-- 撃つ将から狙う相手まで射線の帯を出し、予備動作の終わりに行の値で 1 発撃つ（段の表の欄 sogeki の狙撃と同じ口）。
	-- 予備動作の秒は行の Nerai（Config の終わりで YobiDosa へ写す）。型をやめたら（のけぞり・倒れた）狙いもやめる
	Sogeki: string?,
	-- 祝詞の型（#410。弁天）の見た目。型の間、個体から Hankei の内の同じ軍の飛び道具の隊の足元に、色 Iro（RGB）の輪（半径 Wa）を
	-- 出す（鉄砲隊が強まる見た目。見た目だけ。描くのは TobidoguService.hagemasu）。段の表の shikiJonin の行の欄 kata で出す
	Norito: { Hankei: number, Iro: { number } }?,
	-- 影分身の術（#411。凪紗）。型の予備動作が明けた時に、見た目だけの写しを並べて残す（KagebunshinDef。判定は持たない）。
	-- 持つのはサーバーの KagebunshinService、描くのはクライアントの BunshinController、決まりは Kagebunshin.luau
	Kagebunshin: KagebunshinDef?,
	-- 置く当たり（#413。久遠の猫の目と鬼火）。型は判定（Hits）を持たず、KataOkiService が相手の近くの地面に判定を 1 つ置き、
	-- 印を見せてから当てる（KataOkiDef。決まりは KataOki.luau）。型をやめたら（のけぞり・倒れた）、置く前なら置かない。
	-- 判定（Hits）と同じ型に書いてよい（#693。それぞれの時刻に別々に出る）
	Oki: KataOkiDef?,
	-- 代償（#693。甲賀3 の令の奥義）。判定の終わり（Active の終わり。乱舞の無敵が解ける時）に、自分の最大体力のこの割合を失う。
	-- 1 は残し、代償だけで倒れない（KataOugi.daishoNoAto）。判定の終わりより前に型をやめたら失わない
	Daisho: number?,
}

-- 影分身（#411）。予備動作の終わりに、体の右・左・右…の順に Yoko ずつ離した所へ Kazu 体の写し（透明度 Tomei）を並べ、
-- Nokoru 秒残す。並べる向きは出した時の体の右で止め、位置は本体に付いて動く。写しは見た目だけで本体の姿と動きをなぞり、
-- 判定も予兆も持たない。プレイヤーの攻撃の判定が写し（半径 Hankei）に届くと、その写しは煙になって消え、本体に届くと全部
-- 消える（見破った）。本体が倒れたか個体が消えた時も消える。写しのある間、本体の足元にだけ色 Iro（RGB）の輪（半径 Wa）の印を出す
export type KagebunshinDef = {
	Kazu: number,
	Yoko: number,
	Tomei: number,
	Nokoru: number,
	Hankei: number,
	Wa: number,
	Iro: { number },
}

-- 置く当たり（#413）。Atari は置く判定（足元の輪の形だけ。繰り返し・Saigo は使わない）で、威力は Power × 将の攻撃。
-- 当てるのはプレイヤーだけ（孫市の狙撃と同じ。味方の将・兵には当てない）。
-- - Yomi（猫の目）: 型を出し始めた時に、相手の今の位置と水平の速さから予備動作の終わりにいる所を読み（将から Made より遠ければ
--   Made の所）、予備動作の間そこへ印を出し、予備動作の終わりに当てる（秒は型の予備動作で、攻撃の速さで割った秒）
-- - Oi（鬼火）: 予備動作の終わりに、将の前から火の玉（大きさ Tama.Ookisa・色 Tama.Iro）を放つ。火の玉は Hayasa（スタッド/秒）で
--   相手を追い、相手に Chikaku まで寄るか Oi 秒経つか、将から Made 離れたら止まる。止まった所の足元に印を出し、Kotei 秒後に
--   落ちて当てる。放った後の秒は飛ぶ物なので攻撃の速さで割らず、将が別の型を出しても飛ぶ（将が倒れたら消える）
-- - Ashimoto（続けて置く当たり。#693）: 予備動作の終わりから Delay 秒後（省くと 0）に、相手の今の足元（将から Made より遠ければ
--   Made の所）へ印を出し、Kotei 秒後に落ちて当てる。これを Interval 秒ごとに Repeat 回（省くと 1）くり返す。相手の先は読まない
--   ので、走り続ける人には当たらず、止まった人に当たる。置く時刻は判定（Hits）の Delay・Repeat・Interval と同じ数え方で、
--   攻撃の速さと型の速さで縮む（Kotei は避けるための秒なので縮めない）。型をやめたら、残りを置かず、出ている印も消す。
--   乱舞の無敵・代償・型の終わりは落ち切るのを待たないので、型の Active を Delay + (Repeat - 1) × Interval + Kotei 以上に書く
--   （型の速さが上がっても Kotei は縮まないので、余りを持たせる。1.2 倍で Kotei の 2 割）
export type KataOkiDef = {
	Kind: "Yomi" | "Oi" | "Ashimoto",
	Atari: HitDef,
	Made: number,
	-- Ashimoto の、置く時刻と回数
	Delay: number?,
	Repeat: number?,
	Interval: number?,
	Hayasa: number?,
	Oi: number?,
	Chikaku: number?,
	Kotei: number?,
	Tama: { Ookisa: number, Iro: { number } }?,
	-- Ashimoto の、印の所へ上から落ちる物の見た目（#696。省くと今までどおり、当たった所に爆発の見た目を出す）
	Ochiru: KataOchiruDef?,
}

-- 続けて置く当たりの、落ちる物の見た目（#696。決まりは OchiruMitame.luau、描くのは client の OchiruMono。当たりは変えない）。Kind は形
-- （DangoGushi = 三色団子の大串）、Ookisa は物の長さ（スタッド）、Byo は落ち始めてから地面に届くまでの秒（印の Kotei より短く）、
-- Oto は刺さった時の音
export type KataOchiruDef = {
	Kind: "DangoGushi",
	Ookisa: number,
	Byo: number,
	Oto: KataOtoItem?,
}

-- 分身の見た目（#293）。Kazu は写しの数（右・左・右…の順に並べる）、Yoko は隣との横の間隔（スタッド）、Tomei は写しの透明度
export type BunshinDef = {
	Kazu: number,
	Yoko: number,
	Tomei: number,
}

-- 仮の役の試験用の型（#194 の PM判断 2026-11-20 11:45）。Yaku は仮の役のキャラクター ID → 人物、Kata は人物ごとの型（型 ID は
-- Jonin・Shuryo・Kojin と重ねない）。既定では誰も出さず、窓口 SetKariKata on の間だけ仮の役が今の型に加えて出す（Kata.listOf の kari）
export type KariKataSection = {
	Yaku: { [string]: string },
	Kata: { [string]: { [string]: KataDef } },
	-- 試験用の型を入れている間、右手の武器を見えなくする人物（#194 の PM判断 2026-11-20 13:45。Kata.kariBukiNashi）
	BukiNashi: { [string]: boolean }?,
	-- 試験用の型を、出撃したときから入れておくステージ（#194 の PM追記 2026-11-23。ステージ ID → true）
	Stage: { [string]: boolean }?,
}

-- 逢魔刻の夕闇の色（#108）。見た目だけ。Iro は画面に掛ける色（RGB）、Akarusa・Kontorasuto・Azayaka は ColorCorrectionEffect の Brightness・Contrast・
-- Saturation、Nobi は型の始めから色が付き切るまでの秒、Modori は型の終わりの前から戻す秒、YameModori は型がやめられたか離れたときに戻す秒、
-- Todoku は色が付く、個体からの距離（Kata 節の AggroRange と同じ）
export type OmagatokiMitameDef = {
	Iro: { number },
	Akarusa: number,
	Kontorasuto: number,
	Azayaka: number,
	Nobi: number,
	Modori: number,
	YameModori: number,
	Todoku: number,
}

-- 型の間、戦場を闇にする見た目（#299。岩爺の幻術 漆黒が本丸を闇にする）。見た目だけで、判定には関係しない。どの人物のどの型で
-- 闇にするかはステージの定義（Stages.luau の kataYami）、計算は Yami.luau、描くのはクライアントの YamiController（自分の画面だけ）。
-- Iro は画面に掛ける色（RGB）、Akarusa・Kontorasuto・Azayaka は ColorCorrectionEffect の Brightness・Contrast・Saturation
-- （いちばん暗い時の値）、Nobi は型の始めから闇が付き切るまでの秒（溜めの間に暗くなる）、Modori は締めの当たりの後に晴れる秒、
-- YameModori は型がやめられたか離れたときに戻す秒、Todoku は闇が掛かる、個体からの距離。
-- HerasuBai は、動きを減らす設定（GuiService.ReducedMotionEnabled）の端末で闇の強さに掛ける倍率。
-- Jibun は自分のキャラクターの周りに残す明かり（PointLight。足もとと予兆を見失わないため）で、Hikari は明るさ、Todoku は届く距離。
-- Tenshu は城の天守（区画の Shiro の Tenshu）の光で、Iro は色、Nuri は塗りの透明度（いちばん光った時）、Hikari は明かりの明るさ、
-- Todoku は明かりの届く距離
export type YamiMitameDef = {
	Iro: { number },
	Akarusa: number,
	Kontorasuto: number,
	Azayaka: number,
	Nobi: number,
	Modori: number,
	YameModori: number,
	Todoku: number,
	HerasuBai: number,
	Jibun: { Iro: { number }, Hikari: number, Todoku: number },
	Tenshu: {
		Iro: { number },
		Nuri: number,
		Hikari: number,
		Todoku: number,
		-- 天守の上から空へ立つ光の柱（#305）。Takasa は高さ、Haba は根元の幅、Tomei はいちばん濃い時の透明度
		Hashira: { Takasa: number, Haba: number, Tomei: number },
		-- 天守の上から、闇にしている将の頭上へ注ぐ光の帯（#305。将のそばで戦う本人の通常のカメラに必ず入る）。Takasa は将の
		-- 足もとからの高さ、MotoHaba・SakiHaba は天守の側と将の側の幅、Tomei はいちばん濃い時の透明度
		Obi: { Takasa: number, MotoHaba: number, SakiHaba: number, Tomei: number },
	},
	-- 闇の間、足元の予兆（型の範囲・罠の枠）を読みやすくする倍率（#318。いちばん濃い時の値。闇の外では 1 倍）。Futosa は線の
	-- 太さ、Akarusa は線の明るさ、Fuchi は足す縁の濃さ（0〜1）。計算は YochoMitame.luau、縁と上限は Kata 節の YochoMitame
	Yocho: { Futosa: number, Akarusa: number, Fuchi: number },
}

-- 足元の予兆（上忍・首領・付いてくる人物の型の範囲と、罠の地域の枠）を、闇（YamiMitame の Yocho）と区画の景色（Keshiki 節の行の
-- Yocho）で読みやすくする共通の入口の値（#318。計算は YochoMitame.luau、当てるのはクライアントの YochoMitameController）。
-- 見た目だけで、判定には関係しない。人物・ステージ・型では分けない。
-- Jogen は倍率の上限（闇と景色のどちらから来ても、これを越えない）、Kizami は倍率を丸める刻みの数（1 を何等分するか。
-- 闇が付く間、毎フレーム書き直さない）。Fuchi は予兆の外周の内側に足す縁で、Iro は色（闇の紫と重ならない黄白）、Haba は幅
-- （スタッド。太さの倍率も掛かる）、Tomei はいちばん濃い時の透明度、BoMaze は扇の棒（縁を足さない）の色へ混ぜる割合
export type YochoMitameDef = {
	Jogen: { Futosa: number, Akarusa: number },
	Kizami: number,
	Fuchi: { Iro: { number }, Haba: number, Tomei: number, BoMaze: number },
}

-- 地面から噴き上がる衝撃の見た目（#108）。判定は変わらない。Takasa は板の伸びる高さ、Kankaku は板の間隔の目安、Kazu は列ごとの板の数の上限、
-- RetsuHaba は輪の幅がこれより広いと2列にする幅、Ume は列の幅に板が占める割合、Nokori は消えるまでの秒、Okure は箱の根元から先までの遅れの秒、
-- Iro は色（RGB）、Toumei は始めの透明度
-- 花吹雪の見た目（#208）。Kazu・WaKazu は扇形と輪の 1 回の粒の数、Jumyo は粒の残る秒、Okisa は粒の大きさ、Takasa は出す高さ、
-- Ochiru は落ちる速さ（下向きの加速）、Iro・Iro2 は粒の色（始めと終わり）
export type HanafubukiDef = {
	Kazu: number,
	WaKazu: number,
	Jumyo: number,
	Okisa: number,
	Takasa: number,
	Ochiru: number,
	Iro: { number },
	Iro2: { number },
	Hanabira: HanabiraDef,
}

-- 狐火の光る玉の見た目（#293）。部品だけで組む（画像は上げない）。Shin は芯の玉の直径（スタッド）、Soto は芯を包む薄い光の玉の直径、
-- ShinIro・SotoIro は色（RGB）、SotoTomei は包む玉の透明度。Hikari は玉の光（PointLight）の色・明るさ・届く距離。
-- O は尾（Trail）で、Haba は根元の幅、Byo は残る秒、Iro・SakiIro は根元と先の色、Tomei は根元の透明度（先は消える）。
-- Kona は玉からこぼれる火の粉（ParticleEmitter）で、Rate は 1 秒の粒の数、Jumyo は残る秒（下限と上限）、Hayasa は散る速さ
-- （下限と上限）、Okisa は出たときの大きさ（消えるまでに 0 へ）、Iro は色、Tomei は出たときの透明度
-- 体の頭の上へ光の粒が昇る見た目（#410。Vfx.noboruHikari。描くのは各端末で、サーバーは体の芯に発生器を付けるだけ）。地面に範囲を
-- 描かないので、攻撃の予兆（足元の範囲）と見分けられる。Takasa は体の芯（HumanoidRootPart）から粒の出る所までの高さ（頭の上）、
-- Rate は 1 秒の粒の数、Jumyo は粒の残る秒（下限と上限）、Hayasa は昇る速さ（下限と上限）、Okisa は出たときの大きさ（消えるまでに
-- 0 へ）、Hirogari は出る所の広がり（度）、KaradaMax は 1 隊で粒を付ける体の数の上限（多い隊でも発生器を増やしすぎない）
export type NoboruHikariDef = {
	Takasa: number,
	Rate: number,
	Jumyo: { number },
	Hayasa: { number },
	Okisa: number,
	Hirogari: number,
	KaradaMax: number,
}

-- 宙に書いて飛ばす漢字一字の見た目（#487。判定の Mitame の Moji）。Okisa は字の大きさ、Futosa は画の太さ（スタッド）、
-- Mae・Ue は字を書く所（体の真ん中から前へ Mae・上へ Ue。飛ぶ字はここから判定の直線に沿って水平に飛ぶ）、KakuHajime・KakuByo は
-- 型を出し始めてから書き始める秒と、全部の画を書く秒、Tomei は画の透明度、IroNami は画の色の並び（画ごとに順に回す）
-- Shotai は字の書体（フォントのアセット。飛ぶ字はこの書体の字の札で見せる。色は IroNami を左から右へ並べる。#555）
export type MojiDef = {
	Okisa: number,
	Futosa: number,
	Mae: number,
	Ue: number,
	KakuHajime: number,
	KakuByo: number,
	Tomei: number,
	IroNami: { { number } },
	Shotai: string,
}

export type KitsunebiDef = {
	Shin: number,
	Soto: number,
	ShinIro: { number },
	SotoIro: { number },
	SotoTomei: number,
	Hikari: { Iro: { number }, Akarusa: number, Todoku: number },
	O: { Haba: number, Byo: number, Iro: { number }, SakiIro: { number }, Tomei: number },
	Kona: { Rate: number, Jumyo: { number }, Hayasa: { number }, Okisa: number, Iro: { number }, Tomei: number },
}

-- 三味線の音の波の見た目（#488 #649。弁天の通常 3 段・チャージ）。描くのはクライアントの Otonami.luau。芯は大きな音符の絵の札、脇は
-- 後ろの筆の弧。値は見た目だけで、判定には関係しない。
-- - Hado（筆の弧）: 判定の直線の幅が Kijun の時の大きさで、ほかの幅は 幅 / Kijun 倍（ShurikenMitame.okisaOf）。Hiraki は両端の間の、
--   判定の幅に対する割合（端の筆の太さの分だけ 1 より小さくして、幅の外へ出さない）、Takasa・Sori は真ん中が上・前へ張り出す長さ、Sage は両端が波の真ん中より下がる幅、Futosa は筆の
--   太さ、Toumei は濃い所の透明度、Hikari は光の足し込み。Kasane は重ねる弧（Bai は大きさの倍率、Aida は後ろへの離れ）、Shita は
--   それぞれの下に敷く濃い筆（Haba は太さの倍率）
-- - Onpu（音符の札）: Kumi から、幅が Haba 以上の最後の組を選ぶ。Okisa は幅が Haba の時の札の一辺（スタッド）で、幅に比べて大きくする。
--   Narabi は札ごとの、絵のコマ Koma（1 四分・2 八分・3 連桁・4 連桁 2 本）、判定の幅の内での横の位置 Yoko（-1〜1。1 は撃つ人の右の縁で、
--   向き合うカメラでは左）、高さ Ue（Okisa の倍率）、傾き Katamuki（度。時計回り）、朱か Shu、大きさの倍率 Bai。Mae は弧より前へ出す離れ
-- - Hiraku は出てから広がりきる秒、Hajime は出た時の大きさの割合、Kie は飛ぶ秒の終わりの、薄れて消える割合
-- - Temae は操作キャラの手前に重なった所をいちばん透かした時の割合。重なりは、弧は点ごとに TemaeHaba、札は絵の半分の幅の TemaeHaba 倍で
--   見る。Chikai は、カメラからこの距離で消え、2 つ目の距離で全部見える
export type OtonamiOnpuDef = {
	Koma: number,
	Yoko: number,
	Ue: number,
	Katamuki: number,
	Shu: boolean?,
	Bai: number?,
}
export type OtonamiDef = {
	Kijun: number,
	Hiraku: number,
	Hajime: number,
	Kie: number,
	Temae: number,
	Hado: {
		Hiraki: number,
		Takasa: number,
		Sori: number,
		Sage: number,
		Futosa: number,
		Toumei: number,
		Hikari: number,
		Kasane: { { Bai: number, Aida: number, Iro: { number } } },
		Shita: { Haba: number, Iro: { number }, Toumei: number },
		TemaeHaba: number,
		Chikai: { number },
	},
	Onpu: {
		Mae: number,
		Iro: { number },
		Iro2: { number },
		Kumi: { { Haba: number, Okisa: number, Narabi: { OtonamiOnpuDef } } },
		TemaeHaba: number,
		Chikai: { number },
	},
}

-- 花吹雪の花びら（#208 の追加分。花びらの形の薄い部品を各端末が舞わせる。舞い方は Hanabira.luau）。Kazu・WaKazu は扇形と輪の
-- 1 回の枚数、TouchBai は重い端末（スマホ・タブレット。Tanmatsu.omoiOf）で枚数に掛ける倍率、Jumyo は 1 枚の舞う秒（枚ごとに 0.75〜1 倍）、Dasu は出る時刻を
-- ばらす秒、Uchi は届く先の内側の端（判定の端までの割合）、Uki は浮く高さ、Yure は横揺れの幅、Kie は終わりに薄くする割合、
-- Mawari は回る速さ（ラジアン/秒）、Nagasa・Haba・Atsumi は 1 枚の長さ・幅・厚み（スタッド。枚ごとに 0.7〜1.3 倍）、
-- Saidai は 1 つの画面で同時に舞わせる枚数の上限（超えた分は出さない）、Iro・Iro2 は花びらの色（枚ごとにこの間の色。夜の戦場でも
-- 桃色に見えるよう光る材質にするので、白へ寄せすぎない）、Usui は舞っている間の透明度
export type HanabiraDef = {
	Kazu: number,
	WaKazu: number,
	TouchBai: number,
	Jumyo: number,
	Dasu: number,
	Uchi: number,
	Uki: number,
	Yure: number,
	Kie: number,
	Mawari: number,
	Nagasa: number,
	Haba: number,
	Atsumi: number,
	Saidai: number,
	Iro: { number },
	Iro2: { number },
	Usui: number,
}

export type FunshutsuDef = {
	Takasa: number,
	Kankaku: number,
	Kazu: number,
	RetsuHaba: number,
	Ume: number,
	Nokori: number,
	Okure: number,
	Iro: { number },
	Toumei: number,
}

-- 当たりの所に立つ火柱（#544。判定の見た目 Hibashira）。太さ（Futosa 真ん中・MawariFutosa 周り）と周りの柱までの距離 MawariKyori は
-- 判定の半径に対する割合、高さはスタッド。Kazu は周りの本数、Okure は周りが立ち始めるまでの秒、Nokori は立ってから消えるまでの秒、
-- Kona は火の粉の数、Mejirushi はサーバーの目印を残す秒
export type HibashiraDef = {
	Futosa: number,
	Takasa: number,
	Kazu: number,
	MawariFutosa: number,
	MawariTakasa: number,
	MawariKyori: number,
	Okure: number,
	Nokori: number,
	Kona: number,
	Iro: { number },
	Shin: { number },
	Mejirushi: number,
}

-- 型の間の体の大きさ（#108）。見た目だけで、当たりと判定は変わらない。Bai は大きくなった倍率、Nobi は型の始めから大きくなり切るまでの秒、
-- Modori は型の終わりの前から元の大きさへ戻す秒
export type KyojinDef = {
	Bai: number,
	Nobi: number,
	Modori: number,
}

-- はめの見張り（#108 の PM判断 2026-11-03 07:30）。Kata は抜け出す型の ID、Genkai は用意を始める動けない秒の合計、Kaiho は合計を
-- 0 に戻す続けて動ける秒、Kigen は用意が切れる秒、Todoku は型を出す相手の距離の上限。決め方は Hamari.luau
export type HamariDef = {
	Kata: string,
	Genkai: number,
	Kaiho: number,
	Kigen: number,
	Todoku: number,
}

-- 体力で出す型の行（#693。甲賀3 の令の奥義）。体力が上限の Wariai（0〜1）を切ったら、次の技として型 Kata を、1 回の出撃に 1 度だけ
-- 出す。のけぞり・倒れの途中でも、はめ抜け（Hamari）と同じ抜け方で立って出す。Todoku は、見通せるプレイヤーがこの距離の中にいる
-- 時だけ出す上限（いない間は普段どおり戦い、入ったら出す）。普段の抽選と敵のガードの反撃では、この将は Kata を選ばない。
-- Kata は、ほかの乱舞と同じく MusouHatsudo と Taeru を書いた型にする（判定の終わりまで無敵で、止まらない）。
-- 決め方は KataOugi.luau
export type TairyokuWazaDef = {
	Kata: string,
	Wariai: number,
	Todoku: number,
}

-- 鎖鎌の分銅の動き（#108）。Harai は判定の時刻を真ん中に扇を薙ぐ。Mawashi は体の周りで回す。
-- Hankei は判定の Radius と同じにする（Config.spec.luau。見た目と当たりをそろえる）
export type KusariDef = {
	Kind: "Harai" | "Mawashi",
	Hankei: number,
	-- 分銅が手へ戻る秒数
	Modori: number,
	-- Harai: 薙ぐ角度（度）と、判定の時刻の前後それぞれの秒数
	Kakudo: number?,
	Nobi: number?,
	-- 回る速さ（回/秒）と、Mawashi は判定の前の、Harai は薙ぎ始める前のこの秒数だけ頭の上で回して見せる
	Kaiten: number?,
	Tame: number?,
	-- true なら、分銅を出している間、分銅と鎖に炎をまとわせる（カルマの無双だけ。#108 の追加要件 2026-11-06。見た目だけで判定は変えない。
	-- 描くのは KusariController）
	Honoo: boolean?,
}

-- 将が追う境界（#159 の PM判断 2026-11-20 15:45。計算は OiKyokai.luau）。Yuko は既定で効かせるか（窓口 SetOiKyokai で切り替える）。
-- Deru は、軸の距離（moto の拠点の中心から saki の拠点の中心へ向かう軸の上で、プレイヤーの位置を射影した距離。スタッド）が
-- これを超えたプレイヤーを狙う相手の候補から外す値、Modoru は、外した相手を候補へ戻す値（これを下回るまで外したまま）
export type OiKyokaiSection = {
	Yuko: boolean,
	Deru: number,
	Modoru: number,
}

-- 上忍と首領の個体の戦い方。狙う相手を選んで間合いまで近づき、型を出す
export type KataSection = {
	AggroRange: number,
	ChaseRadius: number,
	TomeruOi: number,
	AttackerMemory: number,
	SwitchMargin: number,
	Maai: number,
	Interval: number,
	IntervalRandom: number,
	-- 踏み込みと狙いの固定（#99）。1打の踏み込みの秒、狙いを固定する最初の判定の前の秒、向き直る速さの上限（度/秒）
	FumikomiJikan: number,
	NeraiKotei: number,
	TsuibiSokudo: number,
	-- 判定を出したときの仮エフェクトの色（軍ごと。0〜255 の赤・緑・青。Kata.hanteiIroOf。#332）
	HanteiIro: { Mikatagun: { number }, Tekigun: { number } },
	-- 上忍と首領が出す型。型 ID ごとに置く
	Jonin: { [string]: KataDef },
	-- 首領だけが出す型。型 ID は Jonin と重ねない
	Shuryo: { [string]: KataDef },
	-- キャラクターごとの、型の待ち（Machi・HajimeMachi）に掛ける倍率（#202）。無いキャラクターは 1
	MachiBairitsu: { [string]: number }?,
	-- 大技（MusouHatsudo の型）の予兆の記録を残す件数（#202 の計測用。YochoRireki.luau）
	YochoRirekiMax: number?,
	-- キャラクターごとの型（#108）。ここに置いたキャラクターは Jonin と Shuryo の型の代わりにこの型だけを出す。型 ID は重ねない
	Kojin: { [string]: { [string]: KataDef } }?,
	-- 味方の人物の型（令・結・餡音・紫苑。#207・#332）。Kojin と同じく、ここに置いたキャラクターはこの型だけを出す
	-- （付いてくる人物も部隊の将も。Kata.kojinOf）。はめの見張り（Hamari）は持たない。型 ID は重ねない
	MikataKojin: { [string]: { [string]: KataDef } }?,
	-- 仮の役の試験用の型（#194。既定では出さない）
	Kari: KariKataSection?,
	-- 将が追う境界（#159。OiKyokai.luau）。配置の部隊の oiKyokai（Haichi.luau）を持つ将だけに効く
	OiKyokai: OiKyokaiSection?,
	-- はめの見張りを持つキャラクター（#108）。Hamari.luau
	Hamari: { [string]: HamariDef }?,
	-- 体力で 1 度だけ出す型を持つキャラクター（#693）。はめの見張り（Hamari）の行が無くても働く。KataOugi.luau
	TairyokuWaza: { [string]: TairyokuWazaDef }?,
	-- 逢魔刻の夕闇の色と、噴き上がる衝撃の見た目（#108）
	OmagatokiMitame: OmagatokiMitameDef,
	-- 型の間、戦場を闇にする見た目（#299）
	YamiMitame: YamiMitameDef,
	-- 足元の予兆を闇と景色で読みやすくする共通の値（#318）
	YochoMitame: YochoMitameDef,
	Funshutsu: FunshutsuDef,
	Hibashira: HibashiraDef,
	Hanafubuki: HanafubukiDef,
	-- 狐火の光る玉の見た目（#293）
	Kitsunebi: KitsunebiDef,
	-- 三味線の音の波の見た目（#488）
	Otonami: OtonamiDef,
	-- 宙に書いて飛ばす漢字一字の見た目（#487）
	Moji: MojiDef,
	-- 体の頭の上へ光の粒が昇る見た目（#410。祝詞の間の鉄砲隊。Vfx.noboruHikari）
	NoboruHikari: NoboruHikariDef,
}

-- 部隊の交戦で上忍どうしが戦う間の、個体の見た目だけの型（KosenFuri.luau。#102）
export type KosenFuriSection = {
	Enabled: boolean,
	Ma: number,
	MaRandom: number,
	ShomenKakudo: number,
}

export type KosenSection = {
	StartDistance: number,
	SemekomiTomaru: number,
	Zensenhaba: number,
	ReserveWeight: number,
	ShikiEffect: number,
	ShikiHoseiMin: number,
	ShikiHoseiMax: number,
	LossRate: number,
	MaxStep: number,
	GunStrength: {
		Mikatagun: number,
		Tekigun: number,
	},
	JoninPower: number,
	JoninShikiThreshold: number,
}

-- 交戦中の部隊の下忍の個体どうしの戦い（個体戦）。相手を探す距離と続ける距離、相手を替えるまでの秒数、1体の相手を
-- 狙える数、1回の攻撃のダメージと軍ごとの強さの倍率と攻撃の間隔、プレイヤーを狙う距離
export type ZensenSection = {
	SearchRange: number,
	KeepRange: number,
	GiveUp: number,
	MaxPerAite: number,
	KaseiPerAite: number,
	KaseiOmomi: number,
	HikaeKogekiMax: number,
	Damage: number,
	GunStrength: {
		Mikatagun: number,
		Tekigun: number,
	},
	AttackInterval: number,
	AttackRandom: number,
	AggroRange: number,
}

-- 下忍の個体のモーションの再生。待機と移動を選ぶ間隔と速さ、移動のモーションの速さ、モーションを重ねて移る秒数
export type GeninMotionSection = {
	Interval: number,
	MoveThreshold: number,
	IdleDelay: number,
	RunSpeed: number,
	LocomotionFade: number,
	ActionFade: number,
	AttackEndFade: number,
	LandFade: number,
}

export type ButaiSection = {
	-- 部隊の開始時の兵数。ステージ ID と部隊 ID（Haichi.luau の構成）で引く
	Heisu: { [string]: { [string]: number } },
	-- 開始時の兵力の倍率（#134）。ステージ ID と軍の名前で引き、無ければ 1
	HeisuBairitsu: { [string]: { [string]: number } },
	Speed: number,
	MoveInterval: number,
	JoninGekihaShiki: number,
}

-- 上忍が部隊を率いて方針（攻略・防衛・救援）に沿って動くときの間隔と距離。孤立・撤退・部隊を失った上忍の合流の値（#102）
export type HoshinSection = {
	Interval: number,
	OkimonoTemae: number,
	-- 攻城兵器を護衛する部隊（#346）がとどまる、兵器からの半径と、兵器からこの距離の内に来た相手の部隊と交戦する距離（スタッド）
	GoeiHankei: number,
	GoeiAiteKyori: number,
	GeigekiDistance: number,
	-- 持ち場で待つ部隊（#367）が迎え撃つ相手の部隊の、持ち場からの距離の上限
	MochibaGeigeki: number,
	KyuenRate: number,
	SaisetsuzokuRate: number,
	AnzenDistance: number,
	RidatsuTime: number,
	-- 待たずに攻める部隊が、行き先の拠点の外で組んだ遠くの交戦を切り上げるまでの秒数（Hoshin.kiriageOf。#704）
	KiriageTime: number,
	-- 待たずに攻める部隊が、閉じた門の前で待つ、壁の線からの距離と、後ろに並ぶ隊の間（スタッド。MonMae.listOf。#705）
	MonMaeKyori: number,
	MonMaeKan: number,
	-- 攻め先（相手の本陣か通常拠点）の後方を失ったら撤退する軍（軍の名前から引く）
	TettaiGun: { [string]: boolean },
	-- 戦線の並びのある攻略の部隊が、段の目標の将へ向かう距離（スタッド。#274）。将と部隊の両方が戦線の今の拠点の中心から
	-- この距離の中にいれば、将へまっすぐ向かう
	ShoMokuhyoDistance: number,
	ShoMokuhyoHeiHi: number,
	-- 道に沿って進む隊（段の効果 TaiIdo の hashiru と、直行 ChokkoService。#682）と、追手の oikake の、道の上にいるとみなす離れの
	-- 上限（スタッド）
	MichiHanare: number,
}

-- 拠点の耐久の減りの、個体の撃破と交戦の計算の重なりを個体側へ寄せる比較（#102 の PM判断 2026-11-15 15:45。計算は KyotenJufuku.luau）
export type KyotenJufukuSection = {
	-- 寄せるか（切の間も重なりの量は記録する）
	Enabled: boolean,
	-- 個体の側で数えた撃破を、計算の側の損害から引ける秒数
	Mado: number,
}

-- 近方の将の拠点の攻撃（#134 の PM判断 2026-10-24 朝。計算は KyotenKogeki.luau）
export type JoninKogekiSection = {
	-- 型の判定1回で減る耐久
	Gensho: number,
	-- 拠点の中心からこの距離（スタッド）まで寄って構える
	Maai: number,
	-- 中心へ寄る間、この秒数のあいだ近づけなければその場で構える
	TsumariByo: number,
}

export type KyotenSection = {
	-- 区画の飾りの床（当たり判定の無い板）を出撃のときに下げる高さ（スタッド）。飾りのフォルダの子のフォルダの名前で引く（#86）
	YukaSage: { [string]: number },
	-- 耐久の上限。今の所属の軍の名前で引き、通常拠点と本陣で分ける（全部のステージで同じ。#134）
	Taikyu: { [string]: { Kyoten: number, Honjin: number } },
	-- 試験のためにステージと今の所属の軍で替える耐久の上限（#134）。ステージ ID と軍の名前で引き、無ければ Taikyu
	StageTaikyu: { [string]: { [string]: { Kyoten: number, Honjin: number, ById: { [string]: number }? } } },
	-- 拠点の範囲に敷く軍の色の板の透け具合。Kitei が全ステージの値で、Stage はステージ ID から引く上書き（Kyoten.banToumeiOf）
	BanToumei: { Kitei: number, Stage: { [string]: number } },
	-- 板の四辺の線の幅（スタッド）と透け具合
	BanFuchi: { Haba: number, Toumei: number },
	-- 制圧した直後の耐久の、制圧した軍の上限に対する割合
	SeiatsuRate: number,
	GeninGekiha: number,
	-- 守備の兵数の上限。通常拠点と本陣で分ける
	Shubi: {
		Kyoten: number,
		Honjin: number,
	},
	-- 守備の目標の兵数（両軍・通常拠点と本陣で同じ。守備の上限を超えない。#134）
	ShubiMokuhyo: number,
	-- 守備の目標の上書き（ステージ ID → 今の所属の軍 → 拠点 ID → 兵数。無ければ ShubiMokuhyo。#705）
	StageShubiMokuhyo: { [string]: { [string]: { [string]: number } } },
	HojuMachi: number,
	MushubiGensho: number,
	TickInterval: number,
	MushubiKankaku: number,
	-- 下忍の個体の撃破を、個体が倒れた位置で拠点の耐久に数えるか（#134）。false は部隊の位置で数える（#134 の前と同じ。比べる用）
	ShiboIchi: boolean,
	-- 個体の撃破と交戦の計算の重なりを個体側へ寄せる比較（#102）
	Jufuku: KyotenJufukuSection,
	-- 近方の将の拠点の攻撃（#134 の PM判断 2026-10-24 朝）
	JoninKogeki: JoninKogekiSection,
}

-- B と C を効かせる拠点（対象）。Zenbu は本陣も含む全部の拠点、Kyoten は本陣を除く通常拠点だけ（#134）
export type HojuTempoTaisho = "Zenbu" | "Kyoten"

-- 攻めている拠点の補充（B）と守備のいない拠点の制圧の加速（C）の比較（#134 の本人の補充テンポFB）と、補充のテンポの記録
export type HojuTempoSection = {
	Kogeki: {
		Enabled: boolean,
		Interval: number,
		Heisu: number,
		Taisho: HojuTempoTaisho,
	},
	Mushubi: {
		Enabled: boolean,
		Gensho: number,
		Taisho: HojuTempoTaisho,
	},
	KumiawaseTaisho: HojuTempoTaisho,
	Kyori: number,
	IdouSokudo: number,
	Interval: number,
	SettekiLimit: number,
	ListMax: number,
}

-- 軍団の帳簿（#181。全ステージの共通の仕様）。開始時の予備兵の倍率と、上忍の再編・再起の仮の値
export type GundanSection = {
	YobiheiRate: number,
	YobiheiRateStage: { [string]: { [string]: number } },
	KyotenHojuMugen: boolean,
	SaihenInterval: number,
	SaihenHeisu: number,
	SaikiDelay: number,
	GekihaSonmo: number,
	SaikiHealth: number,
	ChudanKikenTime: number,
	IdoKyori: number,
	-- 相手の制圧で切れた後の再接続（比べる設定）を既定で使うか
	SeiatsuSaisetsuzoku: {
		Enabled: boolean,
	},
}

-- 単騎（#181 の PM判断 2026-10-22 18:42。率いる兵の無い上忍が自分で戦う）の交戦の値
export type TankiSection = {
	Power: number,
	Kogekisha: number,
	SemeBairitsu: number,
}

-- 敵将の戦闘の補充兵を兵站の側から出す（#181）。切り替え、戦闘中とみなす距離、向きと扇、道の上の候補、代わりの決まり、記録の上限
export type HeitanHojuSection = {
	Enabled: boolean,
	SentoKyori: number,
	MukiKyori: number,
	OugiKakudo: number,
	YokoKakudo: number,
	MichiMin: number,
	MichiMax: number,
	MichiKizami: number,
	MichiHaba: number,
	MichiMagari: number,
	MichiTameshi: number,
	KawariMinKyori: number,
	MichiKankaku: number,
	KirokuMax: number,
}

-- 増援（#181 の PM判断 2026-10-23 00:38「補充へ帰らず、増援が将へ駆けつける」）の便の兵数・間隔・出す距離・合流の距離・走る速さ
export type ZoenSection = {
	Heisu: number,
	Interval: number,
	FirstDelay: number,
	Kyori: number,
	MinKyori: number,
	GouryuKyori: number,
	Speed: number,
	AshiatoKyori: number,
	KotaiGouryuKyori: number,
	KotaiMachi: number,
	MonYohaku: number,
}

-- 本陣の守備と首領を離す比較（#134 の B 案）。既定で離すか、離す距離、範囲の縁から空ける距離、足場が無いときに縮める幅と、
-- B を土台にした比べる設定（守備の追跡と戻り、首領の迎え撃ち）
export type HonjinBunriSection = {
	Enabled: boolean,
	Kyori: number,
	Fuchi: number,
	Step: number,
	Tsuiseki: {
		Enabled: boolean,
		Hani: number,
		Haba: number,
	},
	Geigeki: {
		Enabled: boolean,
	},
}

-- 首領戦の記録（#134 の比べる記録）。首領と戦う間・近くに敵がいるとみなす距離、移動とみなす速さ、位置を調べる間隔、
-- 体力と耐久の推移を残す間隔、守備の下忍が担当の位置から離れた・首領のそばにいるとみなす距離
export type ShuryosenSection = {
	Kyori: number,
	TekiKyori: number,
	IdouSokudo: number,
	Interval: number,
	SuiiInterval: number,
	HanareKyori: number,
	SobaKyori: number,
}

-- 拠点と秘計の地点（落石地点・大火計地域）の名札を、クライアントごとに選んで出すときの件数・距離・角度・猶予と、
-- 中にいる拠点を出す固定札を出すか・猶予・間隔
export type LabelSentakuSection = {
	MaxCount: number,
	NearDistance: number,
	NearMargin: number,
	FocusAngle: number,
	FocusKeepAngle: number,
	FocusDelay: number,
	HoldTime: number,
	StickyDistance: number,
	ScreenMargin: number,
	OverlapMargin: number,
	UpdateInterval: number,
	KoteiFuda: boolean,
	KoteiHoldTime: number,
	KoteiStickyDistance: number,
	KoteiGap: number,
}

export type AppearanceSection = {
	GeninBukiIchi: { number },
	GeninBukiMuki: { number },
	BoneHeadLift: number,
	BoneHipHeight: number,
	BoneRootSize: { number },
	MaxSlopeAngle: number,
	BoneFallMargin: number,
	BoneIdoKasoku: number,
	BoneDownMochiage: number,
	BoneDownOkoshi: number,
	BoneDownNeru: number,
	BoneDownOkiru: number,
	BoneDownYure: number,
	BoneKaoUchi: { Kyara: { [string]: boolean }, Mae: number, Ato: number, Modori: number, Fuse: number },
	BoneKaoAge: {
		Kakudo: { [string]: number },
		Neru: number,
		Tatsu: number,
		Byo: number,
	},
	BoneAshiYose: { [string]: { Mata: number, Hiza: number } },
	ShikenKarada: { [string]: string },
	KariKaradaClan: { [string]: string },
	ShikenKaradaScale: number,
	KashiraKaradaScale: { [string]: number },
	BukiNashiKarada: { [string]: boolean },
	BoneKotaiIdo: {
		MoveThreshold: number,
		IdleDelay: number,
		RunSpeed: number,
		Fade: number,
		Tochaku: number,
	},
}

-- 獣の体（#383 #384。狐火・管狐）の立ち方と動き（決まりは Kemono.luau）
export type KemonoSection = {
	HipHeight: number,
	AtamaHone: string,
	Kogeki: { [string]: number },
	Kata: { Futsu: string, Charge: string, Musou: string, Kobetsu: { [string]: string } },
	Hanno: { [string]: string },
	HannoUtsu: { [string]: number },
	MaeHayasa: { Min: number, Max: number },
	Iri: number,
	De: number,
	Modori: number,
	IdoFade: number,
	HashiruBai: { Min: number, Max: number },
	Kankaku: { Chikai: number, Naka: number, Tooi: number, NakaKoma: number, TooiKoma: number, SotoKoma: number },
	Honoo: {
		Hone: { [string]: { string } },
		Iro: { { number } },
		Jumyo: number,
		Hikari: number,
		Toumei: number,
	},
}

-- 出来事1種類ぶんの士気の上下の量
export type DekigotoShiki = {
	-- 軍全体の士気。得をする軍は上がり、相手の軍は下がる
	Gun: number,
	-- 近くの部隊の士気に足す補正の最大値。出来事の位置で最大になり、距離と時間で減る
	Butai: number,
}

-- 支配エリアの中で、その軍の部隊と上忍・首領に掛ける倍率
export type ShihaiAreaSection = {
	Radius: number,
	Push: number,
	Attack: number,
	Defense: number,
}

-- 兵站切断（#101）。切断の区分（前線の先と孤立）にいる者の、体力以外の能力値の倍率と、プレイヤーと下忍の個体を見回る間隔
-- 全身のオーラの種類 1 つ（#331。決まりは Aura.luau、描くのは AuraController）。
-- Tag は体に付けるタグ、Yusen は 1 つの体に 2 種類が付いた時に出す順（大きいほうを出す）、Saki は全身の縁取り（Highlight）の
-- 枠を自分・将より先に取るか、Muki は流れる向き（Shita は頭から足元へ落ちる、Ue は足元から頭の上へ立ちのぼる）、UeNobi は
-- 帯の上端を頭頂より上へ伸ばす長さ（スタッド）。色は { 赤, 緑, 青 }（0〜255）。Hikari・Fuchi は縁取りの塗りと縁、Obi は帯
-- （Moyo は模様 1 つの長さ、Hayasa は流す速さ、Hikari は LightEmission、Mae はカメラへ寄せる量）、Tsubu は粒（Rate は 1 秒の
-- 数、RateHikui は低い画質と重い端末での数、IroSaki は消える時の色、SizeSaki は消える時の大きさ、Tomei は { 寿命の割合, 透明度 }
-- の折れ線）。省ける欄（帯の幅と透明度の折れ線・粒の大きさと速さと寿命と広がりと加速）は、省くと HeitanSetsudan 節の同じ名前の値。
-- ObiKasane・Wa・Akari は主役（プレイヤーと将）だけに足す強いオーラの部品で、省くと出さない（兵站切断は書かない。#331 の
-- PM判断 2026-12-05 13:20）。どれも粒でないので、低い画質でも残る
export type AuraShurui = {
	Tag: string,
	Yusen: number,
	Saki: boolean,
	Muki: string,
	UeNobi: number,
	HikariIro: { number },
	HikariTomei: number,
	FuchiIro: { number },
	FuchiTomei: number,
	ObiIro: { number },
	ObiMoyo: number,
	ObiHayasa: number,
	ObiHikari: number,
	ObiMaeShuyaku: number,
	ObiMaeGenin: number,
	ObiHabaUe: number?,
	ObiHabaShita: number?,
	ObiTomeiShuyaku: { { number } }?,
	ObiTomeiGenin: { { number } }?,
	TsubuTexture: string,
	TsubuIro: { number },
	TsubuIroSaki: { number }?,
	TsubuHikari: number,
	TsubuRate: number,
	TsubuRateHikui: number,
	TsubuTomei: { { number } },
	TsubuSizeSaki: number,
	TsubuSize: number?,
	TsubuSpeedMin: number?,
	TsubuSpeedMax: number?,
	TsubuLifeMin: number?,
	TsubuLifeMax: number?,
	TsubuSpread: number?,
	TsubuGravity: number?,
	ObiKasane: { AuraKasane }?,
	Wa: AuraWa?,
	Akari: AuraAkari?,
	-- 帯の分け方と明るさ（#331。省ける。無ければ 1）。ObiBunkatsu は Beam.Segments（透明度の折れ線は分けた点でだけ読まれる。
	-- 1 だと上端と下端の値だけになり、途中の濃い所が出ない）、ObiAkarusa は Beam.Brightness。重ねる帯にも同じ値を使う
	ObiBunkatsu: number?,
	ObiAkarusa: number?,
}

-- 主役の帯に重ねる帯 1 枚（#331。同じ上端と足元の間に張り、太さ・模様・速さをずらして濃くする。白い芯もここに書く）。
-- Iro は色、HabaUe・HabaShita は上端と下端の幅（体の高さに掛ける割合）、Moyo は模様 1 つの長さ、Hayasa は流す速さ（向きは
-- 種類の Muki）、Hikari は LightEmission、Tomei は透明度の折れ線（{ 上端からの割合, 透明度 }）
export type AuraKasane = {
	Iro: { number },
	HabaUe: number,
	HabaShita: number,
	Moyo: number,
	Hayasa: number,
	Hikari: number,
	Tomei: { { number } },
}

-- 足元の輪（#331。穴のある円柱の面を寝かせて体に付ける）。Iro は色、Tomei は透明度、Hankei は外側の半径（スタッド）、
-- Futosa は輪の幅（内側の半径は Hankei − Futosa）、Uki は足の裏から浮かせる高さ（地面と重ねない）
export type AuraWa = {
	Iro: { number },
	Tomei: number,
	Hankei: number,
	Futosa: number,
	Uki: number,
}

-- 体のまわりの明かり（#331。体の中心の PointLight。影は落とさない）。Iro は色、Akarusa は明るさ（Brightness）、Todoku は
-- 届く距離（Range。スタッド。Roblox の上限 60）
export type AuraAkari = {
	Iro: { number },
	Akarusa: number,
	Todoku: number,
}

-- 現れの演出の種類 1 つ（#331。将が登場した所に短く立つ柱と輪と粒と音。登場の印 Tojo に載せ、描くのは AuraController）。
-- Byo は消えるまでの秒、Takasa・Haba は柱の高さと太さ、Shin・Soto は柱の芯と外側の色と透明度、WaHankei は足元の輪が広がる
-- 半径、TsubuTexture・TsubuKazu は舞い上がる粒の模様と数（Hikui は低い画質と重い端末）、Oto は Sounds.luau の登録表の名前、
-- OtoOkisa は音量
export type AuraAraware = {
	Byo: number,
	Takasa: number,
	Haba: number,
	ShinIro: { number },
	ShinTomei: number,
	SotoIro: { number },
	SotoTomei: number,
	WaHankei: number,
	TsubuTexture: string,
	TsubuKazu: number,
	TsubuKazuHikui: number,
	Oto: string,
	OtoOkisa: number,
}

export type AuraSection = {
	HikuiGashitsu: number,
	ArawareNokoru: number,
	Shurui: { [string]: AuraShurui },
	Araware: { [string]: AuraAraware },
}

export type HeitanSetsudanSection = {
	Attack: number,
	Defense: number,
	WalkSpeed: number,
	AttackSpeed: number,
	Interval: number,
	HikariMax: number,
	HikariMaxSumaho: number,
	HikariIji: number,
	ObiKyori: number,
	AuraTakasaMax: number,
	KaoWariai: number,
	ObiHabaUe: number,
	ObiHabaShita: number,
	ObiTomeiShuyaku: { { number } },
	ObiTomeiGenin: { { number } },
	TsubuSize: number,
	TsubuSpeedMin: number,
	TsubuSpeedMax: number,
	TsubuLifeMin: number,
	TsubuLifeMax: number,
	TsubuSpread: number,
	TsubuGravity: number,
}

-- 道の障壁（#129 の可逆の試験）。通れる範囲の幅と、壁の大きさ、範囲の外へ出た人と個体を戻す決まり
export type MichiShohekiSection = {
	MichiHaba: number,
	KyotenYoyu: number,
	AshibaYoyu: number,
	AshibaHaba: number,
	SebameHaba: number,
	SebameAtsusa: number,
	Takasa: number,
	Atsusa: number,
	Shizumi: number,
	KabeNagasa: number,
	SotoYoyu: number,
	FukkiMachi: number,
	FukkiFuchi: number,
	KotaiFuchi: number,
	Kankaku: number,
}

export type ShikiSection = {
	Initial: number,
	Min: number,
	Max: number,
	SageBairitsu: { Mikatagun: number, Tekigun: number },
	AgeBairitsu: { Mikatagun: number, Tekigun: number },
	StageAgeBairitsu: { [string]: { [string]: number } },
	StageInitial: { [string]: { [string]: number } },
	Radius: number,
	Duration: number,
	Dekigoto: {
		JoninGekiha: DekigotoShiki,
		Hikei: DekigotoShiki,
	},
	TochakuBairitsu: number,
}

export type HikeiSection = {
	Duration: { [string]: number },
	TargetRange: { [string]: number },
	TickInterval: number,
	NoticeTime: number,
	TekiYochoByo: { [string]: number },
}

-- 秘計の伏兵。潜ませる伏兵部隊の兵数と奇襲
export type FukuheiSection = {
	Heisu: number,
	KishuRadius: number,
	JoninKishuRadius: number,
	KishuShiki: number,
	TsuigekiRadius: number,
	TsuigekiTimeout: number,
	SecchiKinshiRadius: number,
	AtozusariTime: number,
	AtozusariSpeed: number,
	AtozusariRange: number,
}

-- 秘計の鬼神化。効果中の発動者の能力値に掛ける倍率
export type KishinkaSection = {
	Attack: number,
	Defense: number,
}

-- 秘計の大喝。周りの相手の強化の秘計を打ち消し、動揺させる
export type DaikatsuSection = {
	Radius: number,
	Attack: number,
	Defense: number,
	Shiki: number,
}

-- 秘計の全軍補給（#524）。使った人の軍の将とプレイヤーの体力を、最大体力の割合だけ戻す
export type ZengunhokyuSection = {
	Rate: number,
}

-- 秘計の大火計。大火計地域の中の相手に与えるダメージ
export type DaikakeiSection = {
	Power: number,
	HeisuRate: number,
	FireTime: number,
}

-- 火をつける所（#702。段の条件 HiTsuke）。篝火の当たりと、倒れた篝火の炎
export type HiTsukeSection = {
	Hankei: number,
	KogekiBairitsu: number,
	Honoo: number,
}

-- 秘計の落石の岩を試合の終わりまで残す比較（#114）。既定で残すかと、区画ごとの残さない落石地点（#223。書いていない地点は残す）
export type RakusekiSection = {
	Eizoku: {
		Enabled: boolean,
		Hazusu: { [string]: { string } },
	},
	Iwa: {
		Takasa: number,
		Shizumi: number,
	},
}

-- 秘計の爆破罠。拠点の耐久が割合を下回ったときの爆発
export type BakuhawanaSection = {
	Rate: number,
	Power: number,
	HeisuRate: number,
	Knockback: number,
	Enshutsu: BakuhawanaEnshutsu,
}

-- 秘計の爆破罠の、爆発した瞬間の現地の演出（閃光の玉と柱・広がる輪・墨の煙）の秒と大きさ
export type BakuhawanaEnshutsu = {
	SenkoTime: number,
	SenkoOkisa: number,
	SenkoTakasa: number,
	HashiraTime: number,
	HashiraTakasa: number,
	HashiraFuto: number,
	WaTime: number,
	WaHaba: number,
	WaHankei: number,
	WaUsusa: number,
	KemuriTime: number,
	KemuriKazu: number,
	KemuriKyori: number,
	KemuriAgari: number,
	KemuriHajime: number,
	KemuriOkisa: number,
	KemuriUsusa: number,
}

-- 秘計の挑発。発動者の周りの相手の上忍を、発動者のもとへ誘い出す
export type ChohatsuSection = {
	Radius: number,
}

-- 秘計の判断。敵軍の上忍と首領が秘計を使うかを決める間隔と条件
export type HikeiHandanSection = {
	Interval: number,
	UseInterval: number,
	RetryInterval: number,
	ShuryoHealthRate: number,
	BakuhawanaRadius: number,
	FukuheiDistance: number,
	DaikakeiAite: number,
}

-- 系統の秘計1つ。熟練度が Jukurendo に達すると覚える（0 なら最初から覚えている）
export type KeitoHikeiDef = {
	Id: string,
	Jukurendo: number,
}

-- 秘計の系統1つ。Hikei は覚える順の秘計。決着したときに、熟練度を上げる戦い方の数に Rate を掛けて切り捨て、
-- Max までを熟練度に足す
export type KeitoDef = {
	Hikei: { KeitoHikeiDef },
	Rate: number,
	Max: number,
}

-- 秘計の系統と熟練度。系統 ID（Jukurendo.luau の keitoList）ごとに置く
export type JukurendoSection = {
	Keito: { [string]: KeitoDef },
}

export type PartySection = {
	MaxMembers: number,
}

-- 人数による調整。パーティーの人数ごとの倍率（Heiryoku は回数）を、1人から順に並べる
export type PartySizeSection = {
	JoninHealth: { number },
	JoninHeisu: { number },
	Heiryoku: { number },
}

-- 加勢の上忍（#134）。出撃したときのパーティーの人数に応じて、敵軍の拠点へ足す汎用の上忍
export type KaseiJoninSection = {
	Ninzu: { number },
	Heisu: number,
	HeisuStage: { [string]: number },
	YobiheiRate: number,
	Hoshin: "Koryaku" | "Boei" | "Kyuen",
	Zure: number,
	ZureKazu: number,
	ZureWariai: number,
}

export type StageSection = {
	TimeLimit: number,
	SoloShiboHaiboku: boolean,
	SaishutsugekiDelay: number,
	SaishutsugekiSpacing: number,
	SaishutsugekiKiken: number,
	SaishutsugekiButaiKiken: number,
	SaishutsugekiTaihiMargin: number,
	SaishutsugekiTaihiSearch: number,
	SaishutsugekiHogo: number,
	SaishutsugekiAshibaSlope: number,
	SaishutsugekiAshibaHeight: number,
	SaishutsugekiAshibaWidth: number,
	SaishutsugekiAshibaStep: number,
	SaishutsugekiAshibaExitDistance: number,
	SaishutsugekiAshibaExitMin: number,
}

-- 会話窓と戦闘中の台詞を見せておく時間の値の組（Serifu.luau の lineTime・battleTime が使う）
export type SerifuJikan = {
	HoldTime: number,
	HoldPerChar: number,
	BattleTime: number,
	BattleKijunMoji: number,
	BattlePerChar: number,
	BattleTimeMax: number,
	BattleIsogiMachi: number,
	BattleIsogiTime: number,
}

export type SerifuSection = SerifuJikan & {
	CharInterval: number,
	BattleQueueMax: number,
	SakiKiriageByo: number,
	Mae: SerifuJikan,
	Ma: { [string]: number },
}

export type KetchakuSection = {
	SerifuSeconds: number,
	SerifuDelay: number,
	NoSerifuSeconds: number,
	YoinSeconds: number,
	ObiMin: number,
	JingleVolume: number,
	JingleFade: number,
	TitleIn: number,
}

-- 出撃の評価の境目（Hyoka.luau）
export type HyokaKijun = {
	Bu: { number },
	SaishoByo: number,
	ShoNinzu: number,
	ShoWariai: number,
	Soku: { number },
	Kizu: { number },
	S: number,
	A: number,
	B: number,
}

export type HyokaSection = HyokaKijun & {
	Stage: { [string]: { [string]: any } },
}

-- 結果の画面の、配置の型ごとの寸法（組む大きさのピクセル。KekkaNarabi.luau）
export type KekkaSunpo = {
	Hidari: number,
	Joge: number,
	Men: number,
	MenAida: number,
	Midashi: number,
	MidashiTakasa: number,
	Riyu: number,
	RiyuTakasa: number,
	RiyuShita: number,
	Gekiha: number,
	GekihaShita: number,
	Na: number,
	NaTakasa: number,
	Kazu: number,
	KazuTakasa: number,
	KazuShita: number,
	Hanko: number,
	Gyo: { Haba: number, Takasa: number, Aida: number, Na: number, Kazu: number },
	Fuda: { Haba: number, Aida: number, Dai: number, DaiTakasa: number, Ban: number, Na: number },
	Tachie: number,
	TachieMax: number,
	Botan: { Haba: number, Takasa: number, Migi: number, Shita: number, Ji: number },
	Machi: number,
}

export type KekkaSection = {
	Jikan: {
		Maku: number,
		Midashi: number,
		Kazoe: number,
		Aida: number,
		Deru: number,
		Hanko: number,
		Hikari: number,
	},
	MidashiBai: number,
	KazuBai: number,
	KomokuBai: number,
	HankoBai: number,
	Yure: number,
	RetsuBai: number,
	FudaSaisho: number,
	Pc: KekkaSunpo,
	Tab: KekkaSunpo,
}

export type KaishiSection = {
	KaiwaKata: string,
	StageKata: { [string]: string },
	SentoSakiokuri: number,
	Iga1ShingunMachi: number,
}

export type MokuhyoSection = {
	MaruShuki: number,
	MaruBairitsu: { number },
	MaruFutosa: number,
	-- 目標の文を見せておく秒数と、目標の対象を戦場で示す光（#201）
	BunByo: number,
	Hikari: {
		Kankaku: number,
		Takasa: number,
		Futosa: number,
		ShoTakasa: number,
		ShoFutosa: number,
		ShoUe: number,
		ShoKoshi: number,
		Toumei: number,
		ToumeiUe: number,
		Hakko: number,
		EnHankei: number,
		EnAtsumi: number,
		EnUki: number,
		EnToumei: { number },
		MeimetsuShuki: number,
		ChikaKyori: number,
		ChikaHaba: number,
		ChikaToumei: number,
		EnkeiFutosa: number,
		FutosaMax: number,
		ToiKara: number,
		ToiMade: number,
		ToiFutosa: number,
		ToiTakasa: number,
		ShoKyotenHirosa: number,
		ShoKyotenByo: number,
		ShoKyotenYoyu: number,
	},
}

export type DankaiSection = {
	Interval: number,
	TotatsuHankei: number,
	TaihiYuzuriByo: number,
	TaihiMachiByo: number,
	-- 段が済んだときの効果 ShikiAgeru で、軍全体の士気に足す量（ステージ ID → 段 ID → 量。#202。引くのは Dankai.shikiAgeOf）
	ShikiAge: { [string]: { [string]: number } }?,
	-- 段の効果が名前で引く量（ステージ ID → 量の名前 → 値。#405。引くのは Dankai.ryoOf）
	Ryo: { [string]: { [string]: number } }?,
	-- 制限時間のある段（#473）の残りの秒を、この秒数以下で SeigenKikenIro（R・G・B）の色にする
	SeigenKiken: number,
	SeigenKikenIro: { number },
}

export type WanaSection = {
	Taikyu: number,
	KogekiBairitsu: number,
	ModoruByo: number,
	ShikiHazusu: number,
	ShikiKakaru: number,
	YochoByo: number,
	AtariOkure: { [string]: number },
	ShiraseChikaku: number,
	IshiPower: number,
	IshiHeisuRate: number,
	IshiKazu: number,
	-- 呪いの行（#407。罠の行の欄 noroi が名前で引く。値の説明は下の Wana 節）
	Noroi: { [string]: WanaNoroi }?,
}

-- 罠の呪い 1 つ（#407）。Byo は掛かっている秒、Hosei は能力値ごとの倍率（体力の最大は書かない）、Serifu は発動した時に掛け手が
-- 言う台詞の ID（Serifu.luau。省くと言わない）、Iro は掛かった体と地域に出す光の色（RGB）
export type WanaNoroi = {
	Byo: number,
	Hosei: { [string]: number },
	Serifu: string?,
	Iro: { number },
}

-- 窮地（#339）の伏兵の強さの組 1 つ。KogekiBai は、伏兵の頭の攻撃に掛ける倍率（#562。囲まれた将は通常の将どうしの計算で
-- 減るので、救う順の差はこの倍率で付ける）
export type KyuchiTsuyosa = {
	KogekiBai: number,
}

-- 窮地の士気の上下の組 1 つ。Tasuketa は救えた時に味方軍へ足す量。Utareta・UtaretaTeki は、囲まれた将が倒された時の
-- 味方軍の下がりと敵軍の上がりの合計（将が倒れた時の共通の上下 = Shiki 節の Dekigoto の JoninGekiha の Gun を含む）
export type KyuchiShiki = {
	Tasuketa: number,
	Utareta: number,
	UtaretaTeki: number,
}

-- 窮地の見た目の種類 1 つ。Araware は、予兆と伏兵の頭の現れに出す演出（Aura 節の Araware の種類）。Jakutai は、この見た目の
-- 罠に囲まれた将に掛ける弱体（Jakutai 節の名前。#372。省くと弱体なし）
export type KyuchiMitame = {
	Araware: string,
	Jakutai: string?,
}

-- 囲みの間に立てる煙の柱（#665。行の欄 kemuri）。Zure は柱の、囲まれた将からの距離（スタッド）、NokoruByo は止めてから部品を
-- 片付けるまでの秒（出た粒が消えるまで）、ほかは煙の作り（ShiroHonoo.luau の Kemuri と同じ欄）
export type KyuchiKemuri = {
	Zure: number,
	NokoruByo: number,
	Iro: { number },
	Rate: number,
	Jumyo: { number },
	Hayasa: { number },
	Okisa: { number },
	Toumei: number,
	Tamotsu: number,
	Kaze: { number },
	Hirogari: number,
}

-- 将の弱体 1 つ（#372）。Na は知らせの名前（「{名前}が{Na}で弱体化！」）、Hosei は能力値ごとの倍率（体力の最大は書かない）、
-- Mitame は体に出す見た目の種類（クライアントの描き手の表の名前）、Tokeru は解ける時（Nushi = 罠の主が 1 度倒れた時）
export type JakutaiTeigi = {
	Na: string,
	Hosei: { [string]: number },
	Mitame: string,
	Tokeru: "Nushi",
}

-- 体に出す糸の見た目（#372）。Kazu・KazuHikui は 1 人の体に巻く糸の本数（低い画質と重い端末は少ないほう）、Futosa は糸の
-- 太さ（スタッド）、Iro はおえんの糸の色（KataEnshutsu の Oen の Iro と同じ）、Yure は震えの大きさ（スタッド）と間隔（秒）、
-- KireByo は解けた時に糸が切れて落ちる秒
export type JakutaiItoMitame = {
	Kazu: number,
	KazuHikui: number,
	Futosa: number,
	Iro: { number },
	Toumei: number,
	Hikari: number,
	Yure: number,
	YureKankaku: number,
	KireByo: number,
}

export type JakutaiSection = {
	Teigi: { [string]: JakutaiTeigi },
	Ito: JakutaiItoMitame,
}

export type KyuchiSection = {
	Interval: number,
	YochoByo: number,
	SukueMaByo: number,
	KikenKankaku: number,
	YochoKazu: number,
	YochoHankei: number,
	KashiraZure: number,
	NushiZure: number,
	DojiJogen: number,
	KasanenaiByo: number,
	WaHankei: number,
	WaKazu: number,
	Tsuyosa: { [string]: KyuchiTsuyosa },
	Shiki: { [string]: KyuchiShiki },
	Mitame: { [string]: KyuchiMitame },
	Kemuri: KyuchiKemuri,
}

export type IkkiuchiSection = {
	Interval: number,
	Bai: number,
	ShitaRate: number,
}

export type KyotekiSection = {
	Byo: number,
	ShikiSage: number,
	OiKankaku: number,
	MutekiYoyu: number,
}

export type EngunMonSection = {
	Interval: number,
	Heisu: number,
	Jogen: number,
	TsukuHeisu: number,
}

export type IkikiSection = {
	TsukuHankei: number,
	TsumariByo: number,
}

export type IkikiTobiSection = {
	TomariByo: number,
	TomariKyori: number,
	KireByo: number,
	ChikaKyori: number,
	YokoKyori: number,
	ChakuchiKyori: number,
	Fuchi: number,
	Takasa: number,
	Yoyu: number,
	Byo: number,
	SagasuUe: number,
	SagasuShita: number,
}

export type HeikiSection = {
	Interval: number,
	MamoruByo: number,
	DashiNaoshiByo: number,
	DashiNaoshiTaiRate: number,
	MaxTaikyu: number,
	KogekiKyori: number,
	OshiBairitsu: number,
	DojiKiru: number,
	TeppoIryoku: number,
	TeppoKijunHeisu: number,
	KikiRate: number,
	UtsuKnockback: number,
	UtsuYoseMin: number,
	UtsuTodoku: number,
	ShikiMamotta: number,
	ShikiKowasareta: number,
	YaguraShikiSage: number,
	-- 働き ShikiSageru で下げる量（ステージ ID → 兵器 ID → 量。引くのは Heiki.shikiSageOf）
	HatarakiShikiSage: { [string]: { [string]: number } },
	-- 値の組（#405。組の名前 → 上書きする値。兵器の表の行の欄 kumi と段の効果 HeikiKae が引く。Heiki.paramsOf）
	Kumi: { [string]: HeikiKumi }?,
}

-- 攻城兵器の値の組（#405）。書いた値だけ、Heiki 節の同じ名前の値の代わりに使う
export type HeikiKumi = {
	MamoruByo: number?,
	DashiNaoshiByo: number?,
	MaxTaikyu: number?,
	ShikiMamotta: number?,
	ShikiKowasareta: number?,
}

-- 置物の見た目の動き（#303。種類ごと。形は OkimonoMitame.luau）
export type OkimonoMitameUgoki = {
	KamaeHaba: number,
	KamaeShuki: number,
	IchidoByo: number,
	TobuHajime: number,
	TobuKankaku: number,
	TobuByo: number,
	TobuTakasa: number,
	Okure: number,
	SusumuHayasa: number,
	YoseByo: number,
	TobuOkisa: number,
	TobuO: number,
	UtsuMae: number,
	UtsuTobuByo: number,
	UtsuTakasa: number,
	MukiByo: number,
}

export type OkimonoMitameSection = { [string]: OkimonoMitameUgoki }

export type OiteMugenSection = {
	Kankaku: number,
	MumeiMax: number,
	-- 枠の部隊を出すときの兵数（ステージ ID → 部隊 ID → 兵数。無いステージ・無い枠は Butai 節の Heisu。引くのは
	-- OiteMugen.heisuOf）
	Heisu: { [string]: { [string]: number } },
	Yobihei: { [string]: number },
	AkiMachi: number,
	OiKankaku: number,
	OiNaoshi: number,
	MonMae: number,
	TankiOu: boolean,
	TankiKireMachi: number,
	-- 道をたどって追う行（段の表の oikake。#682。計算は Oikake.luau）
	OiHanare: number,
	OiModori: number,
	KadoHanare: number,
	DeruHanare: number,
}

export type RaishuSection = {
	SerifuMachiMax: number,
}

export type SokogekiSection = {
	Dasu: boolean,
	CheckInterval: number,
	HeiryokuRate: number,
	Shiki: number,
	Tsuzuku: number,
	SerifuMachi: number,
	ShubiMoDeru: boolean,
	Taisho: { [string]: string },
}

export type KyotenKikiSection = {
	Dasu: boolean,
	CheckInterval: number,
	Tsuzuku: number,
	TaikyuRate: number,
	SerifuMachi: number,
	Matomeru: boolean,
	MatomeMachi: number,
	Taisho: { [string]: { string } },
}

export type SenkyoSerifuSection = {
	CheckInterval: number,
	SekkinRange: number,
	SekkinTokeTime: number,
	HanbunRate: number,
	OshiMargin: number,
	SoguuKyori: number,
	SesshokuKyori: number,
	KurikaeshiMachi: number,
}

export type TaihiSerifuSection = {
	MachiMax: number,
}

-- 会話の枠（KaiwaWaku.luau）
export type KaiwaWakuSection = {
	MotoBai: number,
	Aida: number,
	MigiWariai: number,
	HabaMin: number,
	HabaMax: number,
	HabaSaishou: number,
	MojiWariai: number,
	MojiMin: number,
	MojiMax: number,
	MojiRetsu: number,
	GyoTakasa: number,
	GyoMin: number,
	NamaeTakasa: number,
	NamaeMin: number,
	NamaeAida: number,
	KaoBai: number,
	KaoMin: number,
	YohakuBai: number,
	YohakuMin: number,
	YohakuMax: number,
	YohakuShitaBai: number,
	TakasaWariai: number,
	JiTomei: number,
	SumahoUe: number,
	SumahoHabaWariai: number,
	SumahoHabaMin: number,
	SumahoGyo: number,
	SumahoYohaku: number,
	SumahoMojiRetsu: number,
	SumahoKaoMin: number,
	BubunJikan: number,
	BubunPerChar: number,
}

-- 会話の帯（KaiwaObi.luau。戦闘中の台詞を自キャラの足元に 1 本で出す。#182 の PM判断 2026-11-28。タッチの配置も同じ帯）
export type KaiwaObiSection = {
	Aida: number,
	HabaWariai: number,
	HabaMax: number,
	HabaMin: number,
	HashiWariai: number,
	MojiWariai: number,
	MojiMin: number,
	MojiMax: number,
	NamaeBai: number,
	NamaeMin: number,
	KaoBai: number,
	NakaAida: number,
	TateYohakuBai: number,
	GyoMax: number,
	JiTomei: number,
	SenTomei: number,
	ShiraseAida: number,
	ShiraseMax: number,
	ShiraseMachiKazu: number,
	ShiraseMachiMax: number,
	ShiraseWarikomiByo: number,
	SakuKiriageByo: number,
	SakuFudaMachiByo: number,
	SerifuMachiMax: number,
	OwariUchitoriByo: number,
	OwariMachiMax: number,
	AshiKyori: number,
	AshiTakasa: number,
	AshiAida: number,
}

-- 知らせの帯の色（RGB）。Ue・Shita は地の上端と下端、Sen は上下の線、Fuchi は字の縁、Ji は字
export type ShiraseObiIro = {
	Ue: { number },
	Shita: { number },
	Tomei: number,
	Sen: { number },
	Fuchi: { number },
	Ji: { number },
}

-- 知らせの帯（ShiraseObi.luau・ShiraseObiHyoji.luau。画面の左右いっぱいの 1 行）
export type ShiraseObiSection = {
	TakasaWariai: number,
	TakasaMin: number,
	TakasaMax: number,
	HosoiBai: number,
	HosoiMin: number,
	HosoiMieru: { number },
	MojiBai: number,
	MojiMin: number,
	FuchiBai: number,
	SenBai: number,
	HankakuHaba: number,
	StickWariai: number,
	Yohaku: number,
	Aida: number,
	Iro: { [string]: ShiraseObiIro },
	NamaeIro: { [string]: string },
	HirakuByo: number,
	JiMachiByo: number,
	JiByo: number,
	JiZure: number,
	HikariMachiByo: number,
	HikariByo: number,
	HikariHaba: number,
	HikariTomei: number,
	MatatakiByo: number,
	MatatakiTomei: number,
	KieruByo: number,
}

-- 戦闘中の台詞の左下の立ち絵と細い会話帯（KaiwaTachie.luau。#515）
export type KaiwaTachieSection = {
	Aida: number,
	KaoWariai: number,
	KaoSemaiWariai: number,
	HamidashiWariai: number,
	UsureWariai: number,
	KasaneWariai: number,
	HabaWariai: number,
	TateYohakuBai: number,
	YokoYohakuBai: number,
	JiIro: { number },
	JiTomei: number,
	FuchiIro: { number },
	FuchiTomei: number,
	Kado: number,
	NamaeIro: { [string]: { number } },
	HonbunIro: { number },
	Tsukau: { Pc: boolean, Tablet: boolean, Sumaho: boolean },
}

-- 区画の景色の1つの姿（Keshiki.luau）。色は RGB（0〜255）。Kiri は Atmosphere、Iro は ColorCorrectionEffect、
-- Kumo は Terrain の Clouds の値
export type KeshikiSugata = {
	ClockTime: number,
	GeographicLatitude: number,
	Brightness: number,
	ExposureCompensation: number,
	Ambient: { number },
	OutdoorAmbient: { number },
	EnvironmentDiffuseScale: number,
	EnvironmentSpecularScale: number,
	Kiri: { Density: number, Offset: number, Color: { number }, Decay: { number }, Glare: number, Haze: number },
	Iro: { Brightness: number, Contrast: number, Saturation: number, TintColor: { number } },
	Bloom: { Intensity: number, Size: number, Threshold: number },
	SunRays: { Intensity: number, Spread: number },
	Kumo: { Cover: number, Density: number, Color: { number } },
}

-- カメラのまわりに漂わせる粒（火の粉・灰・霧）。Haba・Takasa は粒を出す箱の大きさ、Ue は箱の中心のカメラからの高さ、
-- Okisa・Toumei は粒の始めと終わり、Jumyo・Hayasa は下限と上限、Kaze は粒に掛ける加速（スタッド/秒²）
export type KeshikiTadayoi = {
	Name: string,
	Texture: string,
	Rate: number,
	Haba: number,
	Takasa: number,
	Ue: number,
	Iro: { number },
	Okisa: { number },
	Toumei: { number },
	Jumyo: { number },
	Hayasa: { number },
	Kaze: { number },
	Hikari: number,
	Kaiten: number,
	-- Owari の姿のときの Rate（省くと Rate のまま。景色の進みで Rate からこの値へ混ぜる。昼は出さず夕暮れに舞う火の粉。#341）
	RateOwari: number?,
	-- 景色の進みがここに届くまでは Rate のままで、ここから 1 までで RateOwari へ変える（#695。省くと 0 から。城に火がつくまで火の粉を
	-- 舞わせない）
	RateKara: number?,
}

-- その区画の空の下で、炎を空から浮かせて見せる基準（#341。城の炎 #348・火矢 #345 など、区画の中に炎を描く物が読む。
-- Keshiki.honooOf）。Shin・Naka・Saki は炎の粒の生まれた時・中ほど・消える時の色、Hinoko は火の粉、Kata は炎の形の光る
-- 部品（Neon の舌）の色の並び。Terikaeshi は炎の周りの壁・地面を照らす PointLight（Range は大きさ 0 の炎の届く距離、
-- RangeOkisa は炎の大きさ 1 ごとに足す距離。Roblox の上限 60 までに収めて使う。Keshiki.terikaeshiOf）
export type KeshikiHonoo = {
	Shin: { number },
	Naka: { number },
	Saki: { number },
	Hinoko: { number },
	Kata: { { number } },
	Terikaeshi: { Color: { number }, Range: number, RangeOkisa: number, Brightness: number },
}

-- その区画の景色の下で、足元の予兆を読みやすくする倍率（#318。闇と同じ入口へ掛ける。YochoMitame.keshikiOf）。景色の進みが
-- Kara までは 1 倍（今までどおり）、Made で Futosa（線の太さ）・Akarusa（線の明るさ）・Fuchi（足す縁の濃さ 0〜1）になり、
-- その間はまっすぐ混ぜる（段で進む区画なら、DanSusumi のその段の値を Made に書く）
export type KeshikiYocho = {
	Kara: number,
	Made: number,
	Futosa: number,
	Akarusa: number,
	Fuchi: number,
}

export type KeshikiDef = {
	Hajime: KeshikiSugata, -- 出撃したとき（夜明け前）
	Owari: KeshikiSugata, -- 勝ったとき（朝日）
	JikanSusumi: number, -- 制限時間をすべて使ったときに、Hajime から Owari へどこまで進むか（0〜1）
	KattaByo: number, -- 勝ちが決まってから Owari になるまでの秒
	Kirikae: number, -- 区画に入る・出るときに、元の景色と入れ替える秒
	Tadayoi: { KeshikiTadayoi },
	-- 景色の進みの元（#341。Keshiki.susumiMotoOf）。省くか "Jikan" なら戦闘の時間（JikanSusumi）、"Dan" なら段階の目標の
	-- 今の段（DanSusumi）。どちらも、勝つと KattaByo 秒で Owari まで進む
	SusumiMoto: string?,
	-- 進みの元が段のときの、段の ID（Dankai.luau のその区画のステージの段）から引く進み（0〜1）。段の順に減らない
	DanSusumi: { [string]: number }?,
	-- 進みが変わったときに、今の進みを目標へ寄せる速さ（0 から 1 まで動くのに掛かる秒。省くと 3）
	SusumiByo: number?,
	-- true なら、この景色の間は、ほかの区画の遠景（山並みの身代わり。どの遠景も遠くから見える）を隠す。省くと見せる（#659）
	HokaEnkeiKakusu: boolean?,
	-- 炎の見え方の基準（省くと無し。炎を描く物は自分の今までの色を使う）
	Honoo: KeshikiHonoo?,
	-- 足元の予兆の倍率（#318。省くと 1 倍で、今までどおりの見た目）
	Yocho: KeshikiYocho?,
	-- 天気（#404。Tenki.luau の天気の名前）ごとの、この区画の空・霧・光の変え方。省いた行・省いた天気は、Tenki 節の Kae の
	-- 共通の変え方（Keshiki.tenkiKaeOf）。晴れは書かない（晴れは行の姿のまま）
	Tenki: { [string]: TenkiKae }?,
}

export type KeshikiSection = { [string]: KeshikiDef }

export type SoundSection = {
	Volume: { [string]: number },
	Hajime: { [string]: number },
	-- 効果音ごとの鳴らす速さ（無い名前は 1。小さいほど低く長い）と、小さくなり始める距離・聞こえなくなる距離（無い名前は
	-- RollOffMinDistance・RollOffMaxDistance）
	Todoku: { [string]: { number } },
	RollOffMinDistance: number,
	RollOffMaxDistance: number,
	HitInterval: number,
	-- プレイヤーの攻撃が敵に当たった音（MeichuOto.luau）
	Meichu: {
		Karui: number,
		Omoi: number,
		HokaKarui: number,
		HokaOmoi: number,
		HokaKankaku: number,
		Kankaku: number,
		KankakuOugi: number,
		OmoiNoAto: number,
		OugiDb: number,
		Ninzu: { { Kazu: number, Db: number } },
		HayasaYure: { Karui: number, Omoi: number },
		Uchi: { [string]: boolean },
	},
	FuriMae: { [string]: number },
	-- チャージ攻撃の溜め（全部の武器種で共通）と放つ音（武器種ごと）（Sounds.tameOtoOf）。登録表の名前の並び（段ごとに順に使う）と、素材の山の秒
	Tame: { Oto: { string }, Yama: number, Hanatsu: { [string]: { Oto: { string }, Yama: number } } },
	HokokuKankaku: number,
	-- 環境音（#338。Sounds.luau の kankyo の表）。Fade は場面が変わったときに上げきる・下げきる秒、Kankaku は時々鳴らす
	-- 効果音の、次に鳴らすまでの秒の下限と上限（登録表の名前ごと）
	Kankyo: { Fade: number, Kankaku: { [string]: { number } } },
}

-- 撃破の演出で鳴らす音1つ。Sounds.luau の登録表の名前、再生の速さ（1 より大きいと高い音）、音量
export type GekihaOto = {
	Sound: string,
	Speed: number,
	Volume: number,
}

-- 再起できない敵将の最終撃破（討ち取り）の演出（#138 の PM判断 2026-10-23 20:10）
export type UchitoriSection = {
	Oto: GekihaOto,
	SerifuDelay: number,
	SerifuMatome: number,
}

-- 祝賀・良報の歓声の場面1つ。素材の中の鳴らし始めの位置・鳴らす長さ・末尾のフェード（秒）と音量
export type KankiBamen = {
	Hajime: number,
	Nagasa: number,
	Fade: number,
	Volume: number,
}

-- 祝賀・良報の短い歓声（#138 の PM判断 2026-10-30）
export type MusouOtoSection = {
	Id: number?,
	Volume: number,
}

-- 待機の姿の腕（体から見た向き { 右, 上, 前 }。Buki は握る武器の切っ先の向き）
export type TaikiUde = {
	Ude: { number },
	Hiji: { number },
	Te: { number },
	Buki: { number }?,
}

-- 待機の姿の足（Oku は足首を置く位置 { 右, 前 }、Tsumasaki は足先を外へ開く角度（度）、Hiza は膝の向きを右へ振る量）
export type TaikiAshi = {
	Oku: { number },
	Tsumasaki: number,
	Hiza: number?,
}

-- 待機の姿。Koshi は腰の骨をずらす量 { 右, 上, 前 }、回転は { 前後（+ で反る）, 左右, 傾き } の度
export type TaikiPose = {
	Koshi: { number },
	KoshiKaiten: { number },
	Mune: { number },
	Atama: { number },
	Hidari: TaikiUde,
	Migi: TaikiUde,
	HidariAshi: TaikiAshi,
	MigiAshi: TaikiAshi,
}

-- 待機の姿（#143 の PM判断 2026-11-04 07:34。Taiki.luau）
export type TaikiSection = {
	Byo: number,
	Hayasa: number,
	ActionGendo: number,
	Iki: { Haba: number, Shuki: number },
	Hone: { string },
	Poses: { [string]: TaikiPose },
}

-- 棍棒の接地音（#138 の PM判断 2026-11-04 07:34）
export type TatakiOtoSection = {
	Id: number?,
	Volume: number,
	Hajime: number,
	Daiyaku: string,
}

-- 敵将の型の音の間隔（#138）
export type KataOtoSection = {
	AtariKankaku: number,
}

export type KankiSection = {
	Id: number?,
	Bamen: { [string]: KankiBamen },
	Yomikomi: { Kaisu: number, Aida: number },
	OkureMax: number,
}

export type GekihaEnshutsuSection = {
	Matome: number,
	Punch: number,
	MatomePunch: number,
	MatomeFull: number,
	LandingMin: number,
	LandingMax: number,
	FushimeInterval: number,
	FushimeStrong: number,
	FushimeMax: number,
	FushimeTime: { number },
	FushimePunch: { number },
	KasanIdo: number,
	KasanSaidai: number,
	KasanOo: number,
	DaiEnshutsuMax: number,
	KasanMax: number,
	SoshokuMax: number,
	OtoInterval: number,
	OtoMax: number,
	OtoMatome: number,
	Oto: {
		Matome: GekihaOto,
		MatomeOo: GekihaOto,
		Fushime: { { GekihaOto } },
	},
}

export type DaiEnshutsuSection = {
	Kieru: number,
	HikeiTime: number,
	SeiatsuTime: number,
	KikiTime: number,
	UchitoriTime: number,
}

-- 画角・鮮やかさ・曲の一押し（Atai は増減か倍率、Iri・Tamotsu・Modoshi は入る・保つ・戻す秒）
export type UchitoriOshi = { Atai: number, Iri: number, Tamotsu: number, Modoshi: number }

-- 討ち取りのカットインの大きさと、画面の動き（ふだんの討ち取りと、首領の最後の一撃）
export type UchitoriKata = {
	Bairitsu: number,
	Gakaku: UchitoriOshi,
	Saido: UchitoriOshi,
	Kyoku: UchitoriOshi,
	Hikari: { Tsuyosa: number, Byo: number },
	Yure: number,
}

export type UchitoriEnshutsuSection = {
	MatomeByo: number,
	TodomeByo: number,
	MijikaiTime: number,
	MijikaiHayasa: number,
	KikiModoshi: number,
	SerifuOsaeByo: number,
	KankiAida: number,
	ShuryoSerifuDelay: number,
	Chushin: number,
	Haba: number,
	NagasaMin: number,
	KaradaUe: number,
	KaradaHaba: number,
	Takasa: number,
	ObiUe: number,
	ObiTakasa: number,
	ObiKoi: number,
	KaoX: number,
	KaoSize: number,
	KaoKiri: number,
	KaoWare: number,
	MojiX: number,
	MojiXNashi: number,
	MojiMigi: number,
	NaY: number,
	NaSize: number,
	NaMin: number,
	MidashiY: number,
	MidashiSize: number,
	ObiIn: number,
	KaoAt: number,
	KaoIn: number,
	KaoZure: number,
	IssenAt: number,
	IssenByo: number,
	IssenKaku: number,
	IssenNagasa: number,
	IssenFutosa: number,
	WareByo: number,
	WareZure: number,
	WareKieru: number,
	MidashiAt: number,
	MidashiIn: number,
	MidashiScale: number,
	NaAt: number,
	NaIn: number,
	Futsu: UchitoriKata,
	Shuryo: UchitoriKata,
}

export type SumiobiFushime = {
	Chushin: number,
	Haba: number,
	Takasa: number,
	ObiUe: number,
	ObiTakasa: number,
	MojiSize: number,
	Kaku: { number },
	ObiIn: number,
	MojiAt: number,
	MojiIn: number,
	MojiScale: number,
	MojiScaleTime: number,
	ShibukiAt: number,
	ShibukiTime: number,
	ShibukiScale: { number },
	Zure: number,
}

export type SumiobiHikei = {
	Chushin: number,
	Haba: number,
	Takasa: number,
	ObiUe: number,
	ObiTakasa: number,
	ObiKoi: number,
	KaoX: number,
	KaoSize: number,
	KaoKiri: number,
	MeiX: number,
	MeiY: number,
	MeiTakasa: number,
	MeiSize: number,
	Kan: number,
	FudaSize: number,
	FudaShita: number,
	SetsumeiY: number,
	SetsumeiSize: number,
	SetsumeiHaba: number,
	SetsumeiShita: number,
	ButtonAida: number,
	ObiIn: number,
	KaoAt: number,
	KaoFade: number,
	KaoSlide: number,
	KaoZure: number,
	MeiAt: number,
	MeiIn: number,
	SetsumeiAt: number,
	SetsumeiFade: number,
	Zure: number,
}

export type SumiobiSection = {
	MihonWidth: number,
	MihonHeight: number,
	ScaleMax: number,
	Soko: number,
	NagasaMin: number,
	Chijimi: number,
	TouchMojiMin: number,
	KeigenIn: number,
	Uchikiri: number,
	Fushime: SumiobiFushime,
	Hikei: SumiobiHikei,
}

export type OugiMisebaSection = {
	Aida: number,
	Yameru: number,
	Iro: {
		Akarusa: number,
		Saido: number,
		Kontorasuto: number,
		Iri: number,
		Modoshi: number,
		Yoru: number,
	},
	Akari: { Akarusa: number, Kaku: number, Takasa: number, Temae: number, Todoku: number, Iro: { number } },
	Yoru: { Asa: number, Ban: number, Yami: number },
	Gakaku: { Do: number, Iri: number, IriMin: number, Mae: number, Modoshi: number },
	Hikari: { Tsuyosa: number, Byo: number },
	Kyoku: { Bai: number, Iri: number, Ato: number, Modoshi: number },
	Gauge: {
		MaruBai: number,
		MaruByo: number,
		WaBai: number,
		WaBaiBotan: number,
		WaByo: number,
		HashiruByo: number,
		MeimetsuByo: number,
		Meimetsu: { number },
		Machi: number,
	},
}

export type BgmSection = {
	Volume: { [string]: number },
	-- 戦闘の曲の、ステージごとの音量（素材の大きさの差を消す）。無いステージは Volume の Battle
	BattleByStage: { [string]: number },
	FadeTime: number,
	-- 段で曲を替える時（Bgm.luau の battleByDan）に、前の曲を下げきる秒。行の sage があればそちら
	DanSageTime: number,
}

export type BattleStatusSection = {
	TimeWarning: number,
	TimeDanger: number,
	ManMin: number,
	Ichidan: boolean,
}

export type MinimapSection = {
	UpdateInterval: number,
	-- 苦戦の判断と、部隊の詳細に添える印（ButaiJotai.luau）
	KusenRate: number,
	KusenBlink: number,
	KosenOwariTime: number,
	-- 詳細を出す、見ている味方部隊の選び方（Minimap.luau）
	ChumokuAngle: number,
	ChumokuMinDistance: number,
	ChumokuDelay: number,
	ChumokuNearAngle: number,
	ChumokuNearMin: number,
	ChumokuNearDelay: number,
	-- 詳細の2段の注目にする武将の、自分からの距離（ChumokuNidan.luau）
	ChumokuMaxDistance: number,
	ChumokuKeepDistance: number,
	-- 見ている対象のワールドの印（MinimapController）
	ChumokuMarkHeight: number,
	ChumokuMarkMaxDistance: number,
	-- 仕掛けた秘計の×の強調（Shikake.luau）
	ShikakeKyochoTime: number,
	ShikakeKyochoScale: number,
	-- 文字を絞る画面の札と印（MinimapMoji.luau）
	MojiFudaMax: number,
	MojiFudaYohaku: number,
	MemberMinScale: number,
	SenMinHaba: number,
	MemberHishi: boolean,
	MemberHishiHen: number,
}

export type TouchControlsSection = {
	DesignWidth: number,
	DesignHeight: number,
	Margin: number,
	Gap: number,
	AttackSize: number,
	ChargeKogekiSize: number,
	GuardSize: number,
	OugiSize: number,
	HikeiWidth: number,
	HikeiHeight: number,
	TabletHikeiWidth: number,
	TabletHikeiHeight: number,
	TabletBotanGap: number,
	TabletAttackSize: number,
	TabletChargeKogekiSize: number,
	TabletGuardSize: number,
	TabletOugiSize: number,
	TabletJumpSize: number,
	OugiTapMoveMax: number,
	OugiTapTimeMax: number,
	HikeiNoticeMax: number,
	HikeiNoticeShiboriGyoMax: number,
	HikeiNoticeHojiMax: number,
	HikeiNoticeHoryuMax: number,
	HikeiNoticeEKoho: boolean,
	HikeiNoticeFKoho: boolean,
	HikeiNoticeFTekiKyori: number,
	HikeiNoticeJumpHoshu: boolean,
	HikeiNoticeJumpHoshuSize: number,
	HikeiNoticeBunrui: boolean,
	HikeiNoticeSousaYokushi: boolean,
	HikeiNoticeFudaKoho: string,
	HikeiNoticeFudaMieruDake: boolean,
	HikeiNoticeKeizokuSage: boolean,
	HikeiNoticeSousaMamoru: boolean,
	HikeiNoticeYusenJun: boolean,
	HikeiNoticeKomaShindan: boolean,
	HikeiNoticeKeizokuMamoru: boolean,
	HikeiNoticeShippaiTanbun: boolean,
}

export type SmallScreenSection = {
	Width: number,
	Height: number,
	SumahoShortSide: number,
	Margin: number,
	Gap: number,
	MinTextSize: number,
	MinTouchSize: number,
	PanelMinWidth: number,
	PanelMaxWidth: number,
	DialogueHeight: number,
	DialogueFaceSize: number,
	SkipWidth: number,
	SkipHeight: number,
}

-- 鷹ナルカミ（#143）の胴の部品
export type NarukamiBuhinDef = {
	Name: string,
	Kata: string,
	Size: { number },
	Ichi: { number },
	Iro: { number },
	Yaw: number?,
}

-- 鷹ナルカミの翼の板
export type NarukamiItaDef = {
	Span: number,
	Chord: number,
	Atsusa: number,
	Mae: number,
	Shita: number,
	Iro: { number },
}

-- 鷹ナルカミの状態ごとの翼の角度
export type NarukamiHabatakiDef = {
	Ue: number,
	Haba: number,
	Shuki: number,
	Hiji: number,
	HijiHaba: number,
	Ushiro: number,
	Hineri: number,
}

-- 地面を走る相棒の走り方（#599。動かすのは client の OtomoHashiri。メッシュに骨が要る）。Migi・Mae は主の足もとから右と前への離れ、
-- Hajimeru はそこからこれより離れたら走り出す距離、Tomaru は止まる距離、Yose は寄る速さ（1/秒）、Saidai は走る速さの上限（スタッド/秒）、
-- Yokeru は主の体から離しておく半径、MukiYose は向きの寄る速さ（1/秒）。姿は Hayasa（スタッド/秒）で一番大きくなり、HoSukunai〜HoOoi は
-- 1 秒の歩数、Haneru は 1 歩で跳ねる高さ、Ashi・Ude は足と腕を前後へ振る角度、Furu は体を左右へ振る角度、Maenomeri は前への傾き（度）
-- Hayasa より速い間（主の疾走。#639）は、足が滑らないよう、歩数を速さに合わせて HoSaidai まで増やす（姿の大きさは変えない）
-- Hanare は、これより離れたら走らずに主の横へ移す距離（スタッド。遠くへ出た技の後も、走って戻る）
export type OtomoHashiruDef = {
	Migi: number,
	Mae: number,
	Hajimeru: number,
	Tomaru: number,
	Yose: number,
	Saidai: number,
	Hanare: number,
	Yokeru: number,
	MukiYose: number,
	Hayasa: number,
	HoSukunai: number,
	HoOoi: number,
	HoSaidai: number,
	Haneru: number,
	Ashi: number,
	Ude: number,
	Furu: number,
	Maenomeri: number,
}

-- 操作キャラクターに付いてくる相棒 1 体（#598）。Mesh は KataMesh の名前、Nagasa は高さ（スタッド）、Migi・Mae は体の右と前への離れ、
-- Ue は足もとから中心までの高さ、Zure は上下の揺れの始まりのずれ（0〜1。2 体が同じ動きにならないように）。Sugata は、同じ相棒の別の姿の
-- 時に、元の姿の Mesh（#599。技が頼んでいる間だけ出し、その間は元の姿を消す）。Hashiru があれば、ふだんは地面を走って付いてきて、
-- Migi・Mae・Ue の場所には相棒の出る技の間だけ飛び乗る
export type OtomoDef = {
	Mesh: string,
	Sugata: string?,
	Hashiru: OtomoHashiruDef?,
	Nagasa: number,
	Migi: number,
	Mae: number,
	Ue: number,
	Zure: number,
}

-- 相棒の付いてき方（描くのは client の Otomo）。Yose・MukiYose は居場所と向きへ寄る速さ（1/秒）、Hanare はこれより離れたら飛び越えて
-- 追い付く距離、YureHaba・YureByo は上下の揺れの幅と 1 往復の秒、YureKaku は揺れに合わせた傾き（度）、HashiriKaku は走る時に前へ倒す
-- 角度（度。HashiriHayasa で最大）、Mieru はカメラからこの距離まで描く
export type OtomoSection = {
	Yose: number,
	MukiYose: number,
	Hanare: number,
	YureHaba: number,
	YureByo: number,
	YureKaku: number,
	HashiriKaku: number,
	HashiriHayasa: number,
	Mieru: number,
	Hito: { [string]: { OtomoDef } },
}

export type NarukamiSection = {
	Scale: number,
	Buhin: { NarukamiBuhinDef },
	Hane: {
		Kata: { number },
		Uchi: NarukamiItaDef,
		Obi: NarukamiItaDef,
		Soto: NarukamiItaDef,
		Hashi: NarukamiItaDef,
	},
	Mawari: {
		Height: number,
		Radius: number,
		Shuki: number,
		Yure: number,
		YureShuki: number,
	},
	Kyuko: {
		Jikan: number,
		MinJikan: number,
		Okure: number,
		Kyori: number,
		Takasa: number,
		Mae: number,
		Modori: number,
		Nukeru: number,
		Agari: number,
	},
	Tomaru: {
		Yuko: boolean,
		Machi: number,
		UgokiSokudo: number,
		Oriru: number,
		Ude: number,
		Ue: number,
		Yoko: number,
		Pitch: number,
		Takasa: number,
	},
	Habataki: { [string]: NarukamiHabatakiDef },
	HijiOkure: number,
	HaneYose: number,
	MukiYose: number,
	MinIdo: number,
	Scene: {
		Ue: number,
		Yoko: number,
		Pitch: number,
		Sokudo: number,
		Tame: number,
		Joshou: number,
		Noboru: number,
		Byo: number,
	},
	MaxPitch: number,
	Bank: number,
	MaxBank: number,
}

-- 助けた後にリーダーへ付いてくる人物（TsuijuService。値の説明は下の Tsuiju 節）
export type TsuijuSection = {
	Kankaku: number,
	WalkSpeed: number,
	TachiKankaku: number,
	Narabi: { { Ushiro: number, Yoko: number } },
	Retsu: number,
	Torinaoshi: number,
	Tochaku: number,
	UtsusuKyori: number,
	UtsusuTakasa: number,
	OkureKyori: number,
	OkureByo: number,
	YarinaoshiMachi: number,
	Kogeki: {
		Suru: boolean,
		Hani: number,
		Todoku: number,
		Kankaku: number,
		KiruMa: number,
		Damage: number,
		Reaction: Reaction,
		Knockback: number,
	},
	Kata: {
		Suru: boolean,
		KogekiKitei: number,
		Kogeki: { [string]: number },
		Hayasa: { [string]: number },
		Nerau: number,
		SemeHani: number,
		Buki: { [string]: boolean },
	},
	Tairyoku: {
		Max: number,
		HinshiRate: number,
		TekiHeiDamage: number,
		ShoBairitsu: number,
	},
	Kakomare: {
		KagenRate: number,
		HeruByo: number,
		HitoHeruByo: { [string]: number },
		TasukeModoshiRate: number,
		HeisuKagenRate: number,
	},
	Doko: {
		Ban: number,
		Hani: number,
	},
	ShuryoOkure: number,
	HitoSpeed: { [string]: number },
	Shinro: {
		ShoHani: number,
		OiHani: number,
		KirikaeSa: number,
		MonMae: number,
		ShuryoMonMae: number,
		ShoDamage: number,
		GoeiHeiShoDamage: number,
	},
	Butai: {
		Heisu: number,
		SentoHani: number,
		Speed: number,
		KotaiSpeed: number,
		Torinaoshi: number,
		MamoriHani: number,
		KaseiHani: number,
		KaseiMinHeisu: number,
		KirikaeSa: number,
		RidatsuKyori: number,
		RidatsuByo: number,
		SemeHani: number,
		SemeMaai: number,
		JinZure: number,
	},
}

-- 頭上の体力バーの中身の幅（TairyokuBar.luau。値の説明は下の TairyokuBar 節）
export type TairyokuBarSection = {
	NakamiSaisho: number,
}

-- 見た目を作る重さの上限（Omosa.luau。値の説明は下の Omosa 節）
export type OmosaSection = {
	Ms: number,
	Buhin: number,
	KakuByo: number,
	OkimonoKumu: number,
}

-- 遠くに見える敵の大軍（Taigun.luau。値の説明は下の Taigun 節）
export type TaigunShurui = {
	Mure: number,
	Yari: number,
	Hata: number,
	Taimatsu: number,
	Tsuchikemuri: boolean,
	Futosa: number,
	TaimatsuBai: number?,
}

export type TaigunSection = {
	Chikai: number,
	Yoyu: number,
	Tooi: number,
	RetsuJogen: number,
	GokeiJogen: number,
	FadeByo: number,
	Koma: number,
	Shurui: { [string]: TaigunShurui },
	Mure: { Takasa: number, Oku: number, Iro: { number } },
	Hei: { Takasa: number, Haba: number, Iro: { number } },
	Yari: { Takasa: number, Haba: number, Iro: { number } },
	Hata: {
		Takasa: number,
		Sao: number,
		NunoTakasa: number,
		NunoHaba: number,
		Iro: { { number } },
		IroKumi: { [string]: { { number } } },
		Yure: number,
		YureByo: number,
	},
	Taimatsu: { Takasa: number, Nagasa: number, Haba: number, Iro: { number } },
	Tsuchikemuri: {
		Rate: number,
		Jumyo: { number },
		Okisa: { number },
		Hayasa: { number },
		Toumei: number,
		Iro: { number },
	},
}

-- 置物の当たり（OkimonoAtariService。値の説明は下の OkimonoAtari 節）
export type ShogaiSection = {
	Yuko: boolean,
	Kukaku: { string },
	KabeKotai: boolean,
	Takasa: number,
	Shita: number,
	AtsusaMin: number,
	MikiMin: number,
	Hankei: number,
	Yoyu: number,
	Mae: number,
	Masu: number,
	Tsunagu: number,
	Tatemono: { { string } },
	TatemonoChikasa: number,
	Miki: { [string]: { r: number, x: number, z: number } },
}

export type OkimonoAtariSection = {
	Yuko: boolean,
	Hazusu: { string },
	KatamukiMax: number,
	ChitenYoyu: number,
	Saku: {
		Kizami: number,
		MiruKyori: number,
		SotoMax: number,
		MonHaba: number,
		NagasaMin: number,
		AtsusaMin: number,
		TakasaMin: number,
		Kiru: boolean,
	},
}

-- 部隊の飛び道具の種類の行（#402。計算は Tobidogu.luau、動かすのは TobidoguService。値の説明は下の Tobidogu 節）
export type TobidoguShurui = {
	Nerai: number,
	Komenaoshi: number,
	Midare: number,
	Shatei: number,
	Nagasa: number,
	Haba: number,
	Hon: number,
	Hirogari: number,
	Iryoku: number,
	Reaction: Reaction,
	GuardWaru: boolean,
	HeisuSongai: number,
	DataSongai: number,
	Oto: string,
	-- 雨が降り出して撃てなくなった時に、隊の将が言う台詞の ID（Serifu.luau。#404）。省くと何も言わない
	AmeSerifu: string?,
	-- 隊の下忍の個体が、持ち場で構えて流すモーションの組（#403。HeiKumi.luau・Motions.luau の HeiKumi）。省くと、持ち場には
	-- 留まるが、下忍の共通のモーションのまま
	Kumi: string?,
	-- 銃か（#476）。true の種類の帯は、狙う間に出どころに銃口のきらめき、撃つ瞬間に火と弾の筋を出す（下の Tobidogu 節の Juko。
	-- 描くのは ShasenController）。省くと出さない
	Juko: boolean?,
}

-- 兵の組（#403。値の説明は下の Tobidogu 節の Kumi）
export type TobidoguKumi = {
	Utsuri: number,
	UtsuUtsuri: number,
	Iri: number,
	MukiYurumi: number,
	KakuKyori: number,
	-- 組ごとの並べ方（#425。組の ID → 行。HeiKumiNarabi.luau）。省いた組は、今までどおり部隊の位置の周りの円の中の自分の位置
	Narabi: { [string]: TobidoguKumiNarabi }?,
	-- 組ごとの銃口の火（#425。組の ID → 行。HeiKumi.luau の hi〜）。省いた組は出さない
	Hi: { [string]: TobidoguKumiHi }?,
}

-- 兵の組の並べ方の行（#425。値の説明は下の Tobidogu 節の Kumi の Narabi）
export type TobidoguKumiNarabi = {
	Retsu: number,
	Yoko: number,
	Aida: number,
	RetsuAida: number,
	Chidori: number,
	Ushiro: number,
	Yurumi: number,
	MukiKae: number,
	AnaYoyu: number,
	HakoYoyu: number,
	AnaMachi: number,
	MachiUshiro: number,
	-- 省くと上限なし
	KotaiJogen: number?,
	SekiMachi: number,
}

-- 兵の組の銃口の火の行（#425。値の説明は下の Tobidogu 節の Kumi の Hi）
export type TobidoguKumiHi = {
	Max: number,
	Byo: number,
	Okure: number,
	Nagasa: number,
	Futosa: number,
	Toumei: number,
	Iro: { number },
}

-- 部隊の飛び道具（#402。値の説明は下の Tobidogu 節）
export type TobidoguSection = {
	Kankaku: number,
	ObiMax: number,
	ObiKyori: number,
	UteYobu: number,
	UchiguchiHankei: number,
	PlayerHankei: number,
	ShoHankei: number,
	ButaiHankei: number,
	HanafubukiSaegiri: number,
	Obi: {
		Atsumi: number,
		Uki: number,
		Toumei: number,
		Iro: { number },
		SenIro: { number },
		Hikari: number,
		MinimapIro: { number },
	},
	Shurui: { [string]: TobidoguShurui },
	Kumi: TobidoguKumi,
	-- 銃の帯の見た目（#476。種類の行の Juko が true の帯。値の説明は下の Tobidogu 節の Juko）
	Juko: TobidoguJuko,
	-- 狙撃の種類（#405。段の表の欄 sogeki の行が名前で引く。Tobidogu.sogekiShuruiOf）
	Sogeki: { [string]: TobidoguSogeki }?,
}

-- 狙撃の種類の行（#405。値の説明は下の Tobidogu 節の Sogeki）
export type TobidoguSogeki = {
	Hajime: number,
	Kankaku: number,
	Kaisu: number,
	Nerai: number,
	Nagasa: number,
	Haba: number,
	Iryoku: number,
	Reaction: Reaction,
	GuardWaru: boolean,
	MatoWariai: number,
	Oto: string,
	-- プレイヤーを狙う狙撃の型（#409。KataDef の Sogeki）で、撃つ前のこの秒は帯を相手へ合わせ直さない（横へ出て避ける間）。
	-- 将を狙う段の表の狙撃は撃つ瞬間まで追う（見ない）
	Kotei: number?,
	-- 狙う間、撃つ将の頭の上に書く光る字（#412。イチヤの忍びいろは）。省くと字は出さない（弾の物体は飛ばさない）
	Moji: TobidoguMoji?,
	-- 銃か（#476。部隊の種類の行の Juko と同じ）。省くと出さない
	Juko: boolean?,
	-- 狙撃の型（#409）で狙う姿の、撃つ将の銃口の位置（#476。体の真ん中（HumanoidRootPart）から、体の向きの前 Mae・右 Migi・
	-- 上 Ue。スタッド）。書くと、きらめき・火・弾の筋・煙・音をここから出す。省くと帯の始めから
	JukoIchi: { Mae: number, Migi: number, Ue: number }?,
}

-- 銃の帯の見た目（#476。値の説明は下の Tobidogu 節の Juko）
export type TobidoguJuko = {
	Kirameki: { Takasa: number, Ookisa: number, Kankaku: number, Iro: { number }, Toumei: number },
	Hi: {
		Byo: number,
		Nagasa: number,
		Futosa: number,
		Iro: { number },
		Toumei: number,
		Hikari: number,
		Ookisa: number,
	},
	Tama: { Hayasa: number, Nagasa: number, Futosa: number, Iro: { number }, Toumei: number, Takasa: number },
}

-- 撃たれた向きの印（#476。値の説明は下の UtaretaMuki 節。計算は UtaretaMuki.luau）
export type UtaretaMukiSection = {
	Byo: number,
	Kieru: number,
	Ookisa: number,
	Hashi: number,
	Aida: number,
	Kizami: number,
	Max: number,
	Furusa: number,
	Iro: { number },
}

-- 狙撃の型の光る字（#412。描くのは TobidoguService）。撃つ将の足元から Takasa 上に、高さ Okisa の字を、狙う秒の前半で 1 画ずつ
-- 書いて光らせ、撃つ時に帯の元から帯の先へ Hayasa（スタッド/秒）で飛ばす。色は Iro（RGB の並び）を 1 字ごとに順に使う（虹色）。
-- 見た目だけで、当たりは帯で決める（撃つ瞬間に帯の中にいる人。鉄砲と同じ）
export type TobidoguMoji = {
	Takasa: number,
	Okisa: number,
	Hayasa: number,
	Iro: { { number } },
}

-- 天気が景色の姿（KeshikiSugata）に掛ける変え方（#404。Keshiki.tenkiKakeru）。行の姿に掛ける形なので、どの区画の行にも、
-- 行の無い区画の元の景色にも、進み（夜明け前 → 朝日）の途中にも同じに効く。日の向き（ClockTime・GeographicLatitude）は
-- 変えない（切り替わりの間に日が空を走らない）。色は RGB（0〜255）
export type TenkiKae = {
	Akarusa: number, -- Brightness（日の光）に掛ける倍率
	Roshutsu: number, -- ExposureCompensation に足す値
	Ambient: number, -- Ambient・OutdoorAmbient に掛ける倍率
	Kankyo: number, -- EnvironmentDiffuseScale・EnvironmentSpecularScale に掛ける倍率
	KiriDensity: number, -- 霧（Atmosphere）の Density に足す値（0〜1 に収める）
	KiriHaze: number, -- 霧の Haze に足す値
	KiriGlare: number, -- 霧の Glare に掛ける倍率
	KiriIro: { number }, -- 霧の色（Color・Decay）を寄せる先の色
	KiriMaze: number, -- 霧の色を寄せる割合（0〜1）
	Saido: number, -- 色の補正の Saturation に足す値
	Contrast: number, -- 色の補正の Contrast に足す値
	Tint: { number }, -- 色の補正の TintColor を寄せる先の色
	TintMaze: number, -- TintColor を寄せる割合（0〜1）
	Bloom: number, -- Bloom の Intensity に掛ける倍率
	SunRays: number, -- SunRays の Intensity に掛ける倍率
	KumoCover: number, -- 雲の Cover の下限（今の値より小さければ今の値のまま）
	KumoDensity: number, -- 雲の Density の下限
	KumoIro: { number }, -- 雲の色を寄せる先の色
	KumoMaze: number, -- 雲の色を寄せる割合（0〜1）
}

-- 天気（#404。値の説明は下の Tenki 節）
export type TenkiSection = {
	Kirikae: number,
	Ame: { FuriMachi: number, FuriByo: number, YamiByo: number },
	Kaminari: { At: { number }, Hikari: number, HikariYowai: number, Byo: number, Oto: string },
	Tsubu: {
		Texture: string,
		Rate: number,
		OmoiBai: number,
		ChiisaiBai: number,
		Haba: number,
		Takasa: number,
		Ue: number,
		Mae: number,
		Jumyo: { number },
		Hayasa: { number },
		Kaze: { number },
		Okisa: number,
		Nobashi: number,
		Toumei: number,
		-- 小さい画面（Tanmatsu.chiisaiOf）の粒の太さと透明度（#401。省くと Okisa・Toumei のまま。Tenki.tsubuMitameOf）
		ChiisaiOkisa: number?,
		ChiisaiToumei: number?,
		Iro: { number },
		Hikari: number,
	},
	SerifuMachi: number,
	Kae: { [string]: TenkiKae },
}

export type Config = {
	Tsuiju: TsuijuSection,
	Party: PartySection,
	PartySize: PartySizeSection,
	KaseiJonin: KaseiJoninSection,
	Stage: StageSection,
	Stats: StatsSection,
	Tokugi: TokugiSection,
	PlayerStore: PlayerStoreSection,
	Ido: IdoSection,
	Anten: AntenSection,
	Boshu: BoshuSection,
	SentakuMaki: SentakuMakiSection,
	Combo: ComboSection,
	Bukishu: BukishuSection,
	Ougi: OugiSection,
	WazaMitame: WazaMitameSection,
	Otomo: OtomoSection,
	Poison: PoisonSection,
	Action: ActionSection,
	Jump: JumpSection,
	Shissou: ShissouSection,
	Guard: GuardSection,
	GuardCounter: GuardCounterSection,
	KinkyuKaihi: KinkyuKaihiSection,
	Damage: DamageSection,
	HibanaHade: HibanaHadeSection,
	Hitbox: HitboxSection,
	Hibana: HibanaSection,
	MatoYure: { Haba: number, Kaisu: number, Kankaku: number },
	KameraYure: KameraYureSection,
	Tegotae: TegotaeSection,
	AtariHikari: { Jibun: AtariHikariDef, Hoka: AtariHikariDef },
	AtariFurue: AtariFurueSection,
	Gakaku: { Haba: { number }, Chiisai: number },
	GamenIro: GamenIroSection,
	Uketa: { [string]: UketaDef },
	Shindo: { [string]: { { Ms: number, Tsuyosa: number } } },
	SeiatsuHikari: SeiatsuHikariSection,
	KataHade: KataHadeSection,
	MutoDoriMitame: MutoDoriMitameSection,
	KintonMitame: KintonMitameSection,
	TemaeTomei: TemaeTomeiSection,
	TairyokuZanzo: TairyokuZanzoSection,
	KuraSukashi: KuraSukashiSection,
	Kamae: KamaeSection,
	KuchuUde: KuchuUdeSection,
	Furinuki: FurinukiSection,
	Genin: EnemySection,
	Jonin: EnemySection,
	EnemyReaction: EnemyReactionSection,
	MusouFuttobi: MusouFuttobiSection,
	Hirumi: HirumiSection,
	TekiGuard: TekiGuardSection,
	EnemyAI: EnemyAISection,
	KogekiToken: KogekiTokenSection,
	CameraView: CameraViewSection,
	GuardCamera: GuardCameraSection,
	KotaiHaibun: KotaiHaibunSection,
	GeninKotai: GeninKotaiSection,
	KotaiPool: KotaiPoolSection,
	KotaiFuka: KotaiFukaSection,
	Kasanari: KasanariSection,
	Engun: EngunSection,
	Tojo: TojoSection,
	ShubiChuo: ShubiChuoSection,
	EventSceneMachi: EventSceneMachiSection,
	EventSceneDogu: EventSceneDoguSection,
	HashiOchi: HashiOchiSection,
	EventSceneYori: EventSceneYoriSection,
	Jittaikaken: JittaikakenSection,
	Kogun: KogunSection,
	Enkei: EnkeiSection,
	Kata: KataSection,
	Kosen: KosenSection,
	KosenFuri: KosenFuriSection,
	Zensen: ZensenSection,
	GeninMotion: GeninMotionSection,
	Butai: ButaiSection,
	Hoshin: HoshinSection,
	Kyoten: KyotenSection,
	HojuTempo: HojuTempoSection,
	Gundan: GundanSection,
	Tanki: TankiSection,
	Zoen: ZoenSection,
	HeitanHoju: HeitanHojuSection,
	HonjinBunri: HonjinBunriSection,
	Shuryosen: ShuryosenSection,
	LabelSentaku: LabelSentakuSection,
	Appearance: AppearanceSection,
	Kemono: KemonoSection,
	ShihaiArea: ShihaiAreaSection,
	Aura: AuraSection,
	HeitanSetsudan: HeitanSetsudanSection,
	MichiShoheki: MichiShohekiSection,
	ShiroHari: { [string]: number },
	Shiki: ShikiSection,
	Hikei: HikeiSection,
	Fukuhei: FukuheiSection,
	Kishinka: KishinkaSection,
	Daikatsu: DaikatsuSection,
	Zengunhokyu: ZengunhokyuSection,
	Daikakei: DaikakeiSection,
	HiTsuke: HiTsukeSection,
	Rakuseki: RakusekiSection,
	Bakuhawana: BakuhawanaSection,
	Chohatsu: ChohatsuSection,
	HikeiHandan: HikeiHandanSection,
	Jukurendo: JukurendoSection,
	Serifu: SerifuSection,
	Ketchaku: KetchakuSection,
	Hyoka: HyokaSection,
	Kekka: KekkaSection,
	Kaishi: KaishiSection,
	Mokuhyo: MokuhyoSection,
	Dankai: DankaiSection,
	Heiki: HeikiSection,
	OkimonoMitame: OkimonoMitameSection,
	EngunMon: EngunMonSection,
	Ikiki: IkikiSection,
	IkikiTobi: IkikiTobiSection,
	Kyoteki: KyotekiSection,
	Wana: WanaSection,
	Kyuchi: KyuchiSection,
	Ikkiuchi: IkkiuchiSection,
	Jakutai: JakutaiSection,
	OiteMugen: OiteMugenSection,
	Raishu: RaishuSection,
	Sokogeki: SokogekiSection,
	KyotenKiki: KyotenKikiSection,
	SenkyoSerifu: SenkyoSerifuSection,
	TaihiSerifu: TaihiSerifuSection,
	Keshiki: KeshikiSection,
	KaiwaWaku: KaiwaWakuSection,
	KaiwaObi: KaiwaObiSection,
	KaiwaTachie: KaiwaTachieSection,
	ShiraseObi: ShiraseObiSection,
	Sound: SoundSection,
	Uchitori: UchitoriSection,
	Kanki: KankiSection,
	MusouOto: MusouOtoSection,
	TatakiOto: TatakiOtoSection,
	KataOto: KataOtoSection,
	Taiki: TaikiSection,
	Settchi: { Mae: number, Ato: number, Modori: number, Uki: number },
	GekihaEnshutsu: GekihaEnshutsuSection,
	DaiEnshutsu: DaiEnshutsuSection,
	UchitoriEnshutsu: UchitoriEnshutsuSection,
	Sumiobi: SumiobiSection,
	OugiMiseba: OugiMisebaSection,
	Bgm: BgmSection,
	BattleStatus: BattleStatusSection,
	Minimap: MinimapSection,
	TouchControls: TouchControlsSection,
	SmallScreen: SmallScreenSection,
	Narukami: NarukamiSection,
	OkimonoAtari: OkimonoAtariSection,
	Shogai: ShogaiSection,
	TairyokuBar: TairyokuBarSection,
	Omosa: OmosaSection,
	Taigun: TaigunSection,
	Tobidogu: TobidoguSection,
	UtaretaMuki: UtaretaMukiSection,
	Tenki: TenkiSection,
}

-- ロビーの景色の姿（Keshiki 節の Lobby。#338）。秋の昼下がり。日は南西へ少し傾き（ClockTime 15.2）、暖かい色の日差しと
-- 薄い霞。紅葉の赤と松の緑が沈まないよう、彩度を少し上げる
local LOBBY_SUGATA: KeshikiSugata = {
	ClockTime = 15.2,
	GeographicLatitude = 45,
	Brightness = 2.8,
	ExposureCompensation = 0.1,
	Ambient = { 104, 94, 86 },
	OutdoorAmbient = { 168, 154, 140 },
	EnvironmentDiffuseScale = 0.9,
	EnvironmentSpecularScale = 0.6,
	Kiri = {
		Density = 0.22,
		Offset = 0.2,
		Color = { 226, 208, 184 },
		Decay = { 206, 160, 120 },
		Glare = 0.5,
		Haze = 1.3,
	},
	Iro = { Brightness = 0.01, Contrast = 0.08, Saturation = 0.14, TintColor = { 255, 244, 228 } },
	Bloom = { Intensity = 0.55, Size = 26, Threshold = 1.2 },
	SunRays = { Intensity = 0.08, Spread = 0.7 },
	Kumo = { Cover = 0.42, Density = 0.4, Color = { 255, 246, 232 } },
}

-- 宙に書く字の七色（#486。イチヤの型の画。忍びいろはの字 Tobidogu 節の Sogeki の Iroha の Moji の Iro と同じ並び）
local MOJI_NIJI = {
	{ 255, 90, 90 },
	{ 255, 170, 70 },
	{ 255, 230, 90 },
	{ 110, 230, 120 },
	{ 90, 200, 255 },
	{ 120, 130, 255 },
	{ 200, 120, 255 },
}

-- ネムの絵筆の 6 色（#600。桃・橙・黄・緑・青・紫。通常の 6 段で 1 色ずつ積み上がる）。Usu は筆の入り、Koi は止め
local EFUDE = {
	Momo = { Usu = { 230, 136, 158 }, Koi = { 196, 66, 104 } },
	Daidai = { Usu = { 232, 150, 92 }, Koi = { 206, 94, 38 } },
	Ki = { Usu = { 234, 204, 122 }, Koi = { 204, 156, 52 } },
	Midori = { Usu = { 116, 176, 126 }, Koi = { 38, 108, 72 } },
	Ao = { Usu = { 108, 156, 192 }, Koi = { 32, 88, 140 } },
	Murasaki = { Usu = { 172, 126, 186 }, Koi = { 110, 58, 134 } },
}
local EFUDE_NIJI =
	{ EFUDE.Momo.Koi, EFUDE.Daidai.Koi, EFUDE.Ki.Koi, EFUDE.Midori.Koi, EFUDE.Ao.Koi, EFUDE.Murasaki.Koi }

-- ネムの奥義「動植綵絵」の前へ走る波（#623 の PM判断 2026-12-24）。届く長さと幅（スタッド）、牡丹・魚と小鳥・鳳凰の速さ（スタッド/秒）。
-- 判定（Ougi 節）と見た目（WazaMitame 節）が同じ値を読み、絵が届いた時に当たる
local DOSHOKU = { Nagasa = 48, Haba = 26, Botan = 60, Mure = 80, Hoo = 96 }

-- シャオランの太極拳の色（#601）。墨と黄。Usu は入り、Koi は止め
local TAIKYOKU = {
	Sumi = { Usu = { 74, 68, 66 }, Koi = { 30, 27, 32 } },
	Ki = { Usu = { 246, 214, 120 }, Koi = { 214, 154, 36 } },
	Tsuchi = { Usu = { 222, 202, 164 }, Koi = { 150, 122, 88 } },
}
-- 玉になったリーリーが前へ転がる道（C3 と奥義。#601）。届く長さと幅（スタッド）、玉の速さ、奥義の締めの波の速さ（スタッド/秒）。
-- 判定と見た目が同じ値を読み、絵が届いた時に当たる。奥義の Shime は、転がり出してから腹で落ちるまでの秒
local RIRI_KOROGARI = { Nagasa = 24, Haba = 9, Hayasa = 48 }
local RIRI_OUGI = { Nagasa = 40, Haba = 24, Hayasa = 50, Nami = 200, Shime = 1.2 }

-- 自分の絵が主役のチャージ（KataHade.Jinbutsu の DanBetsu。#649）。全員に掛かる層の体の光・十字の閃光・輪・土煙・火花を出さず、
-- 当たりの光だけを色 iro で小さく残す（白い光と、判定の外まで出る輪が技の絵を食っていた）。音と揺れは共通のチャージと同じ
local function eShuyaku(iro: { number }): KataHadeDanDef
	return {
		Aura = 0,
		AuraOkisa = 3.4,
		Atsume = 0,
		Hikari = 0,
		Tsuzuku = 0,
		Senko = 0,
		SenkoMae = 0,
		SenkoOku = 4,
		Wa = 0,
		Tsuchi = 0,
		Hibana = 0,
		HibanaOkisa = 1,
		Yure = 0.25,
		Hatsudo = { Sound = "ZanbatoChargeKogeki", Volume = 0.6 },
		Atari = { Sound = "ZanbatoHit", Volume = 0.7 },
		Iro = iro,
	}
end

-- 同じく、通常の段（音は共通の通常と同じ。揺れは無し）
local function eShuyakuTsujo(iro: { number }): KataHadeDanDef
	return {
		Aura = 0,
		AuraOkisa = 2.4,
		Atsume = 0,
		Hikari = 0,
		Tsuzuku = 0,
		Senko = 0,
		SenkoMae = -2.5,
		SenkoOku = 3,
		Wa = 0,
		Tsuchi = 0,
		Hibana = 0,
		HibanaOkisa = 0.8,
		Yure = 0,
		Hatsudo = { Sound = "KatanaSwing", Volume = 0.35 },
		Atari = { Sound = "Hit", Volume = 0.45 },
		Iro = iro,
	}
end

-- 敵将の金鬼の金遁（#703）の、内から外へ広がる輪 1 つの判定。uchi・soto は輪の内と外の半径、okure は 1 つ目からの秒。
-- 当たると吹き飛ばさず、締めのなぎ払いまで続けて受ける（ほかの将の乱舞の途中の当たりと同じ）
local function kintonNoWa(uchi: number, soto: number, okure: number): HitDef
	return {
		Shape = { Kind = "Ring", Inner = uchi, Radius = soto, Height = 10 },
		Delay = okure,
		Power = 1.2,
		Reaction = "Flinch",
		Tsuranuku = true,
		Knockback = 4,
		YochoMae = 0.8,
		HitoriIchido = true,
	}
end

-- シンラの乱舞（#662）で、鬼兜が体当たりする体の前の弧の 1 か所の判定。yaw は弧の上の向き（度。右が正）、okure は 1 つ目からの秒
local function shinraRanbuNoTama(yaw: number, okure: number): HitDef
	return {
		Shape = { Kind = "Ring", Inner = 0, Radius = 3.5, Height = 8 },
		Yaw = yaw,
		Mae = 8,
		Delay = okure,
		Power = 0.5,
		Reaction = "Flinch",
		Tsuranuku = true,
		Knockback = 4,
	}
end

-- 奥義の当たりの並び（#696。親 #690 の「4 人の奥義」の表）。人物によらず、型の表の Hits と Oki に入れて使う（紫苑・結・餡音が
-- 1 つずつ、令は 3 つを 1 つの型に並べる）。okure は、型の予備動作の終わりから並びの 1 つ目までの秒、iryoku は 1 回の威力。
-- のけぞりを貫く印（Tsuranuku）は付けない（避け損ねても、次の当たりまでに動ける間を残す）。値はどれも仮

-- 棘の花（TogeBana）: 体の近くから外へ 4 つの波で咲く。1 つ目は足元に 1 輪、後は前・右・後ろ・左の 4 方向に並び、最後の波は
-- 1 方向に 2 輪ずつ。斜めの 4 方向は最後まで花の咲かない道になる（道の半分の幅は、距離 7 で 5.4、13 で 9.8、19.5 で 10.8 から花の
-- 半径を引いた残り）。相手へは前の花の列が向くので、立ち止まると当たる。1 輪ごとの予兆は咲く YochoMae 秒前に出る
local function togeBanaNoNarabi(okure: number, iryoku: number): { HitDef }
	local MA = 0.8 -- 波から次の波までの秒
	local YOCHO = 1.2 -- 1 輪の予兆の秒
	local list: { HitDef } = {}
	local function saku(nami: number, yaw: number, mae: number, hankei: number)
		local shime = nami == 3
		table.insert(list, {
			Shape = { Kind = "Ring", Inner = 0, Radius = hankei, Height = 8 },
			Yaw = yaw,
			Mae = mae,
			Delay = okure + nami * MA,
			YochoMae = YOCHO,
			Power = if shime then iryoku * 1.5 else iryoku,
			Reaction = if shime then "Knockback" else "Flinch",
			Knockback = if shime then 55 else 4,
			Futtobi = if shime then true else nil,
		})
	end
	saku(0, 0, 0, 4.5)
	for muki = 0, 270, 90 do
		saku(1, muki, 7, 2.7)
		saku(2, muki, 13, 3.6)
		saku(3, muki - 11.5, 19.5, 4)
		saku(3, muki + 11.5, 19.5, 4)
	end
	return list
end

-- 花の渦（HanaUzu）: 自分のまわりを回る輪を MA 秒ごとに kaisu 回当て、最後は吹き飛ばす。Inner の内側（渦の目）は当たらない。体の
-- 半径 1.5 を引いて中心から 7.5 までが、人の立てる目。外の半径は、型の間合いの中から見て外へ歩くと 1 つ目に間に合わない広さ。
-- yocho は予兆の秒（省くと 1.2。別の当たりを避けて遠くにいる人へ続けて出す時に延ばす。令の #697）
local function hanaUzuNoWa(okure: number, iryoku: number, kaisu: number, yocho: number?): HitDef
	return {
		Shape = { Kind = "Ring", Inner = 9, Radius = 30, Height = 8 },
		Delay = okure,
		Repeat = kaisu,
		Interval = 1.2,
		YochoMae = yocho or 1.2,
		Power = iryoku,
		Reaction = "Flinch",
		Knockback = 4,
		Saigo = { Reaction = "Knockback", Knockback = 55, Futtobi = true },
	}
end

-- 当たりの並び a の後ろに b をつないだ、新しい並び（2 つ以上の当たりを 1 つの型に並べる時）
local function tsunageru(a: { HitDef }, b: { HitDef }): { HitDef }
	local list = table.clone(a)
	table.move(b, 1, #b, #list + 1, list)
	return list
end

-- 降る団子の串（KushiNoAme）: 相手の足元に影が出て、Kotei 秒後に串が落ちる。これを 0.8 秒ごとに kaisu 回。動き続ければ当たらない。
-- 型の Active は okure + (kaisu - 1) × 0.8 + Kotei × 1.2 以上に書く（KataOkiDef の Ashimoto の決まり）
local function kushiNoAme(okure: number, iryoku: number, kaisu: number): KataOkiDef
	return {
		Kind = "Ashimoto",
		Made = 30,
		Delay = okure,
		Repeat = kaisu,
		Interval = 0.8,
		Kotei = 0.85,
		Atari = {
			Shape = { Kind = "Ring", Inner = 0, Radius = 3, Height = 10 },
			Power = iryoku,
			Reaction = "Flinch",
			Knockback = 4,
		},
		Ochiru = { Kind = "DangoGushi", Ookisa = 11, Byo = 0.28, Oto = { Sound = "ZanbatoHit", Volume = 0.4 } },
	}
end

-- 敵味方の下忍・上忍・首領がのけぞる秒数の標準値（2026-12-27 本人「のけぞりの標準値を決めて、通常から溜めに確実に繋がるよう標準化しよう」
-- 「下忍同士とか妙な条件付与はやめて」）。誰の攻撃でも同じ。48 コマ（60 コマ/秒）。操作キャラが受けるのけぞりは Action 節の Flinch
-- 真・三國無双4 Special の実測は 31〜56 コマで、重い武器は 43 コマ固定。通常の速さで全員の通常 → チャージ（一番遅い C6 で 0.72 秒）が
-- つながる短い値にした。つながらない技が出たら、この値でなく技の側を速くする（Hirumi.spec が見張る）
local NOKEZORI = 0.8

local Config: Config = {
	-- パーティー。1サーバーが1パーティーにあたる。Roblox のサーバーの最大人数も同じ値にする
	Party = {
		MaxMembers = 4,
	},

	-- 人数による調整。出撃したときのパーティーの人数で、敵軍の上忍と首領の体力と兵力を増やす。計算は PartySize.luau にある。
	-- 倍率は1人から上限人数まで人数の順に並べる。味方軍の上忍と首領には掛けない
	PartySize = {
		JoninHealth = { 1, 1.5, 2, 2.5 }, -- 敵軍の上忍と首領の体力の倍率
		-- 敵将（敵軍の上忍。配置の上忍と加勢の上忍）が率いる部隊の開始時の兵数の倍率（本人 2026-11-15「プレイヤーが増えるごとに、
		-- 敵将が持っている兵数を増やしてほしい。2人プレイだと1.2倍、3人プレイだと1.5倍、4人プレイだと2倍に」）。
		-- Butai 節の HeisuBairitsu と一緒に掛けて 1 回だけ四捨五入する（Haichi.heisuOf。伊賀1の 45 は 68・81・101・135）。
		-- 増援の定員と予備兵（兵数 × YobiheiRate）も、この兵数から出るので同じ割合で増える。首領の配下と守備、味方軍は変えない
		JoninHeisu = { 1, 1.2, 1.5, 2 },
		-- 兵力（パーティーで共有する再出撃の残り回数）。倍率ではなく、人数ごとの回数をそのまま並べる（本人 2026-12-04「再出撃は総数で
		-- 2 にしようか。4人プレイ時は3に。」#276）。1人の値は、ソロの初回死亡敗北（Stage 節の SoloShiboHaiboku）を切った戦いでだけ使う
		Heiryoku = { 10, 2, 2, 3 },
	},

	-- 加勢の上忍（#134 の PM判断 2026-11-11）。出撃したときのパーティーの人数（PartySize 節と同じ人数。窓口の SetPartySize の
	-- 上書きも同じ）に応じて、物語を持たない汎用の敵軍の上忍（Characters.luau の KaseiJonin1〜3）と、その率いる部隊
	-- （TekiKasei1〜3）を、開始時の敵軍の拠点へ足す。計算は KaseiJonin.luau にある。配置の表（Haichi.luau）は書き換えず、
	-- 出撃のたびに元の配置から作り直す（再出撃で積み重ならない）。途中で抜けても消さない。味方軍の編成は変えない。
	-- 置く拠点は、敵軍の通常拠点のうち将の少ない拠点から別々に選び、足りなければ敵軍の本陣、それでも足りなければ同じ順でもう一度使う
	KaseiJonin = {
		-- 足す人数。1人から上限人数まで人数の順に並べる（出撃人数 N に N−1 人）。人数は 1 から表の長さまでに収め、
		-- 用意した上忍の数（KaseiJonin.luau の joninIds の 3）を超えない
		Ninzu = { 0, 1, 2, 3 },
		-- 率いる部隊の開始時の兵数。既存の通常の上忍の部隊と同じ値（伊賀1の Teki1・2・6 は 45）で、Butai 節の HeisuBairitsu を
		-- 同じく掛ける（伊賀1の敵軍は 1.5 で 68。Haichi.heisuOf）
		Heisu = 45,
		-- ステージ ID ごとの兵数（上の Heisu の代わり）。試験用ステージと伊賀1・敗北確認は、そのステージの上忍の部隊と同じ 30
		HeisuStage = { Iga1Haiboku = 30, Test = 30 },
		-- 開始時の予備兵の、上の兵数（倍率を掛けた後）に対する割合。通常の上忍の軍団（Gundan 節の YobiheiRate）と同じ 2 で、
		-- 加勢の上忍の軍団だけに使う（Gundan.fromHaichi）。Gundan 節の YobiheiRateStage に行のあるステージでは、その倍率を使う
		-- （伊賀1 の加勢は敵軍。2 人出撃なら 81 人に倍率 5 で予備 405。#534）
		YobiheiRate = 2,
		-- 方針。置いた拠点から攻めに出る（Hoshin.luau の攻略。本人 2026-11-15「加勢も攻めさせる」。前は Boei で、置いた拠点を
		-- 担当して守った）
		Hoshin = "Koryaku",
		-- 同じ拠点に先に将（配置の上忍・首領・先に置いた加勢の上忍）がいるときに、体が重ならないよう拠点の中心からずらす
		-- 距離（スタッド）。1周に ZureKazu 人ずつ並べ、拠点の範囲の短い辺 × ZureWariai を超えない。
		-- 先に将のいない拠点では中心に置く
		Zure = 12,
		ZureKazu = 6,
		ZureWariai = 0.35,
	},

	-- ステージの進行。戦闘のフェーズの制限時間と、倒れたプレイヤーの再出撃
	Stage = {
		TimeLimit = 2400, -- 戦闘のフェーズの制限時間（秒）。過ぎると時間切れで負ける
		-- ソロの初回死亡敗北（#109 の PM判断 2026-10-20 の仮採用。判断は Shohai.luau）。true なら、1人で出撃した戦いで
		-- 戦闘のフェーズ中に倒れたら、その場で負けにする（兵力を持たず、戦闘中の再出撃もしない）。2人以上のパーティーは変えない。
		-- false で、1人でも今までの兵力と再出撃に戻す。窓口の SetSoloShibo で次の出撃から上書きできる
		SoloShiboHaiboku = true,
		SaishutsugekiDelay = 5, -- 倒れてから再出撃するまでの秒数
		SaishutsugekiSpacing = 6, -- 拠点から再出撃するときに、出撃した順に横へ並べる間隔（スタッド）
		-- 再出撃する拠点の安全（#117 の仮採用。計算は Saishutsugeki.luau）。交戦中の拠点と、次の距離の中に敵がいる拠点は選ばない
		SaishutsugekiKiken = 80, -- 拠点の中心からこの距離（スタッド）の中に敵の体がいたら危険（敵軍の体が狙う距離 EnemyAI 節の AggroRange と同じ）
		SaishutsugekiButaiKiken = 90, -- 敵の部隊と上忍・首領のデータがこの距離の中なら危険（AggroRange に部隊の広がり GeninKotai 節の Spread を足した値）
		SaishutsugekiTaihiMargin = 4, -- 候補がすべて危険で本陣の退避側へ出るときに、範囲の縁から内側へ離す距離（スタッド）
		SaishutsugekiTaihiSearch = 200, -- 退避側を決めるときに数える敵の、本陣の中心からの距離（スタッド）
		SaishutsugekiHogo = 3, -- 退避へ出た人が被ダメージと被弾の反応を受けない秒数。攻撃・奥義・秘計を使うと（サーバーが受け付けた時点で）切れる
		-- 再出撃で立たせる場所（足場）の検査（#117。計算は Saishutsugeki.luau の ashibaOf）。屋根・柵の上や、物に埋まる場所に出さない
		SaishutsugekiAshibaSlope = 40, -- 立てる面の傾きの上限（度）
		SaishutsugekiAshibaHeight = 5.5, -- 面の上に要る空きの高さ（体の高さ。スタッド）
		SaishutsugekiAshibaWidth = 2, -- 面の上に要る空きの幅（スタッド）
		SaishutsugekiAshibaStep = 3, -- 周りへ歩いて出られるとみなす段差（上りと下り。スタッド）
		SaishutsugekiAshibaExitDistance = 8, -- 周りへ出られるかを見る距離（スタッド）。8方向に見る
		SaishutsugekiAshibaExitMin = 3, -- 周りへ出られる向きの数の下限。斜めの屋根は棟に沿った2方向しか出られないので外れる
	},

	-- 能力値と与ダメージの計算。能力値の補正は Stats.luau が足す
	Stats = {
		-- 操作キャラクターの基本の能力値。キャラクター ID ごとに置く
		-- AttackSpeed は攻撃の速さの倍率で、1 が標準、小さいほど遅い
		Characters = {
			Jin = { MaxHealth = 300, Attack = 12, Defense = 10, WalkSpeed = 24, AttackSpeed = 1 },
			Torika = { MaxHealth = 270, Attack = 11, Defense = 8, WalkSpeed = 26, AttackSpeed = 1.1 },
			Sekishusai = { MaxHealth = 320, Attack = 13, Defense = 12, WalkSpeed = 23, AttackSpeed = 1.1 },
			-- 金鬼は重く遅い。攻撃の速さを落とし、威力を上げる
			KanaOni = { MaxHealth = 360, Attack = 16, Defense = 14, WalkSpeed = 22, AttackSpeed = 0.96 },
			-- 於兎は巻物で広く薙ぐ。軽く、守りは薄め（#596。仮の値）
			Oto = { MaxHealth = 280, Attack = 12, Defense = 8, WalkSpeed = 26, AttackSpeed = 1.05 },
			-- 宇迦（#597）。離れて札を打つので、体力と防御は一番低く、攻撃は高め。遊んで確かめる前の仮の値
			Uka = { MaxHealth = 260, Attack = 13, Defense = 7, WalkSpeed = 25, AttackSpeed = 1 },
			-- ネム（#600 の PM判断）。体力は低めで、足と手数が速い
			Nemu = { MaxHealth = 260, Attack = 12, Defense = 8, WalkSpeed = 27, AttackSpeed = 1.1 },
			-- シャオラン（#601 の PM判断）。間合いが短いので、体力と防御で踏み込む
			Shaoran = { MaxHealth = 300, Attack = 12, Defense = 10, WalkSpeed = 25, AttackSpeed = 1.05 },
		},
		-- 上忍と首領（NPC）の基本の能力値。役目で決める
		Jonin = { MaxHealth = 600, Attack = 14, Defense = 12, WalkSpeed = 14, AttackSpeed = 1 },
		-- 首領は、名前ありの将の基準（カルマ。上忍の 1.2 倍）のさらに 1.2 倍（本人の「首領は名前あり武将のさらに1.2倍」。#108 の PM判断
		-- 2026-11-04 20:48）。攻撃 14×1.44、防御 12×1.44、移動 14×1.44、攻撃の速さ 1×1.44。体力だけは本人の「HP 1500」（21:04）で、掛け算の 864 に
		-- しない。前は 1200/16/16/14/1。軍・人数・支配エリア・秘計の補正はこの値の後に掛かる。
		-- 型の秒は攻撃の速さで割るので、見てから避ける型の予兆は Kata 節で割った後の長さを保つ（Kata.spec.luau が確かめる）
		Shuryo = { MaxHealth = 1500, Attack = 20.16, Defense = 17.28, WalkSpeed = 20.16, AttackSpeed = 1.44 },
		-- キャラクターごとの基本の能力値の倍率。役目の値の 5 項目すべてに掛ける（軍の補正・人数・支配エリア・秘計の前）。
		-- カルマは本人の「全てのステータスを上忍の1.2倍」（#108 の PM判断 2026-11-03 15:03）
		NpcBairitsu = { Karma = 1.2 },
		-- 人物ごとの標準の速さ（Stats.hitoHayasaOf）。ステージや立場（付いてくる人物・味方軍・敵軍の上忍・首領）によらず、
		-- その人物の速さはこの値。新しいステージに出すときも、ここに書いた人物は書き足さずにこの速さで出る。
		-- - 速さは段（HayasaDan）で決める。WalkSpeed は歩く速さ（スタッド/秒）。AttackSpeed は攻撃の速さ（型の秒を割る）。
		--   上忍・首領では、役目（Jonin・Shuryo）の値と NpcBairitsu・NpcKomoku・TsuyosaKumi の倍率に代えてこの値を使う
		--   （兵站切断・秘計・弱体などの補正はこの後に掛かる）
		-- - KataHayasa は型の速さ（KataHayasa.luau。Kata.hitoHayasaOf）。強さの組の KataHayasa に代えて使う。型の間隔（組の
		--   KataKankaku）は人物で決めず、組のまま
		-- - 付いてくる人物（Tsuiju）では、体と部隊の歩く速さ・型の攻撃の速さ・型の速さ
		-- 段の基準は伊賀1 の 3 人（2026-12-17 の本人の依頼「伊賀1を正として」「型の速さも合わせて」。伊賀1 の敵軍の将の既定の組
		-- Binsoku（移動 1.2 倍・型の速さ 1.2）まで掛けた値）。超速い（Chosoku）＝アトザ（首領 20.16 × 1.2、攻撃は首領の 1.44）、
		-- 速い（Hayai）＝カルマ（上忍 14 × NpcBairitsu 1.2 × 1.2、攻撃 1 × 1.2）、遅い（Osoi）＝アウン（上忍 14 × 1.2、攻撃 1）。
		-- 普通（Futsu）は速いと遅いの間（PM判断 2026-12-17）
		HayasaDan = {
			Chosoku = { WalkSpeed = 24.192, AttackSpeed = 1.44, KataHayasa = 1.2 },
			Hayai = { WalkSpeed = 20.16, AttackSpeed = 1.2, KataHayasa = 1.2 },
			Futsu = { WalkSpeed = 18.48, AttackSpeed = 1.1, KataHayasa = 1.2 },
			Osoi = { WalkSpeed = 16.8, AttackSpeed = 1, KataHayasa = 1.2 },
		},
		-- 人物ごとの段（2026-12-17 の本人の依頼）。狐白は人物の段を持たず、出方の強さの組（伊賀3 の強敵 Kyoteki ほか）のまま。
		-- 結・餡音・令・紫苑は「早すぎるので若干弱体化」（伊賀2 の 24・22 から下げた）で、歩く速さだけを段にし、攻撃と型の速さは
		-- 前の伊賀2 と同じ等倍（本人の選択）
		HitoHayasa = {
			Atoza = { Dan = "Chosoku" },
			Karma = { Dan = "Hayai" },
			Aun = { Dan = "Osoi" },
			KariYui = { Dan = "Hayai", AttackSpeed = 1, KataHayasa = 1 },
			KariAnne = { Dan = "Hayai", AttackSpeed = 1, KataHayasa = 1 },
			KariRei = { Dan = "Futsu", AttackSpeed = 1, KataHayasa = 1 },
			KariShion = { Dan = "Futsu", AttackSpeed = 1, KataHayasa = 1 },
			KariSakuya = { Dan = "Hayai" }, -- 咲耶
			KariOto = { Dan = "Chosoku" }, -- 於兎
			KariUka = { Dan = "Futsu" }, -- 宇迦
			KariOen = { Dan = "Osoi" }, -- おえん
			KariKogaBan2 = { Dan = "Hayai" }, -- コンガ
			KariKogaBan4 = { Dan = "Chosoku" }, -- イズナ
			KariBenten = { Dan = "Hayai" }, -- 弁天
			KariNagisa = { Dan = "Chosoku" }, -- 凪紗
			KariIchiya = { Dan = "Futsu" }, -- イチヤ
			KariKuon = { Dan = "Futsu" }, -- 久遠
			KariSeori = { Dan = "Futsu" }, -- 瀬織
			KariGanzi = { Dan = "Hayai" }, -- 岩爺
			KariGoko = { Dan = "Hayai" }, -- ゴコウ
			-- シンラ（#662）。余裕を見せる発明家なので、型の秒は表のまま（予兆を読めるように縮めない）
			KariShinra = { Dan = "Futsu", AttackSpeed = 1, KataHayasa = 1 },
			-- 金鬼（#703）。大きな包丁を担いで歩くので遅い段。型の秒は表のまま（重い振りの予兆を縮めない）
			KariKanaOniIga = { Dan = "Osoi", AttackSpeed = 1, KataHayasa = 1 },
			-- 石舟斎。型の秒は表のまま（予兆を縮めない）
			KariSekishusaiIga = { Dan = "Futsu", AttackSpeed = 1, KataHayasa = 1 },
			-- 甲賀編の代わりの上忍（操作する人物の代わりに立つ。KawariJonin.luau）。歩く速さだけを宇迦と同じ段にする（#682。上忍の
			-- 14 のままだと、甲賀2 の退き道で 1 人だけ置いていかれる）。仮の値
			KawariKoga1 = { Dan = "Futsu", AttackSpeed = 1, KataHayasa = 1 },
			KawariKoga2 = { Dan = "Futsu", AttackSpeed = 1, KataHayasa = 1 },
		},
		-- 同じ人物の別の出会いの ID。元の ID の段を使う（新しい出会いの ID を作ったらここに足す）
		HitoHayasaOnaji = {
			KariSakuyaAto = "KariSakuya",
			KariSakuyaJo = "KariSakuya",
			KariSakuyaRen = "KariSakuya",
			KariSakuyaKo = "KariSakuya",
			KariOtoKo = "KariOto",
			KariUkaKo = "KariUka",
			KariKongaKo = "KariKogaBan2",
			KariIzunaKo = "KariKogaBan4",
			KariIchiyaInori = "KariIchiya",
			KariGanziAto = "KariGanzi",
			KariGanziGen1 = "KariGanzi",
			KariGanziGen2 = "KariGanzi",
			KariGanziGen3 = "KariGanzi",
			-- 伊賀3 の首領の岩爺（KariGanziJo）は段に入れず、首領と既定の組の速さのまま（本人 2026-12-17「伊賀3だけ今のままに
			-- しといて。強い感じに」）
			KariGanziRen = "KariGanzi",
			KariGanziKo = "KariGanzi",
			-- 甲賀2 の倒せない咲耶（KariSakuyaNe）は段に入れず、組 KyotekiOu の速さ（下の TsuyosaKumiHito。#681 の本人 2026-12-27
			-- 「速さをあげて強さを際立たせる方向にしよう」）
			KariReiIga = "KariRei",
			KariYuiIga = "KariYui",
			KariAnneIga = "KariAnne",
			KariShionIga = "KariShion",
			KariGokoSai = "KariGoko",
			KariShinraSai = "KariShinra",
		},
		-- キャラクターごとの、項目ごとの倍率（NpcBairitsu の後に、書いた項目にだけ掛ける。攻撃・移動・攻撃の速さは変えない）。
		-- 伊賀2 の十一の砦の罠の岩爺 3 人（#202 の本人の依頼 2026-11-27「ガンジー自体もやたら強い（無双乱舞を結構撃ってくるとか、
		-- 硬くてなかなか倒されない）くらいに」）。体力 600 → 900、防御 12 → 24（受けるダメージ 0.89 倍 → 0.81 倍）。3 人とも倒す
		-- （2026-11-28）ので、3 人合わせた硬さは前の 1 人撃破の約 5 倍。操作ループの後半のみの 2 走は戦い 88 秒・125 秒で敗北したが、
		-- 本人が 2026-11-28 に「強い値で」と決めた（操作ループは予兆を避けないので、難しさの根拠にしない）。弱める候補は
		-- 体力 1・防御 1.5・MachiBairitsu 0.5。本人の試遊で決める。大技の間隔は Kata 節の MachiBairitsu、士気は Dankai 節の ShikiAge
		-- 体力は 2026-12-18 の本人の依頼「HP 700にしよっか」で 900 → 700（600 × 7/6）。防御は 24 のまま
		NpcKomoku = {
			KariGanziGen1 = { MaxHealth = 7 / 6, Defense = 2 },
			KariGanziGen2 = { MaxHealth = 7 / 6, Defense = 2 },
			KariGanziGen3 = { MaxHealth = 7 / 6, Defense = 2 },
		},
		-- 強さの組ごとの、項目ごとの倍率（NpcKomoku と同じ所で、書いた項目にだけ掛ける。Stats.npcBaseOf）。組は人物でなく部隊に
		-- 書く（Haichi.luau の部隊の tsuyosa と、Dankai.luau の oiteMugen の tsuyosa。首領はステージに書く。Stages.luau の
		-- shuryoTsuyosa。書かない敵軍の将は既定の TsuyosaKihon）。同じ人物でも、出方で強さを変えられる。
		-- Oite は追手として出た部隊の将（#232 の本人の依頼 2026-12-01「敵追手のキャラは1.5倍強くして」。PM判断で攻撃と体力。
		-- 一の砦の追手 3 隊・無限の追手の名の無い 2 隊・無限の追手として出し直した回の咲耶と狐白。兵数は変えない）
		-- Doko は同行する味方軍の首領（伊賀2 のハヤテ。Stages.luau の shuryoTsuyosa。本人 2026-12-02「ハヤテのHPの方を調整しようか。
		-- レイたちよりちょっと強いぐらいに」#228）。体力の上限 1500 × 0.56 × MikatagunScale 0.9 = 756（令たち 600 の 1.26 倍）
		-- Kyoteki は倒せない強敵（#331 の本人の依頼 2026-12-05「めっちゃオーラ出して素早くして、いかにも強敵みたいにして」。
		-- 伊賀3 の「狐白でない者」の部隊 TekiNise。移動 14 → 22.4、攻撃の速さ 1 → 1.4。仮の値で、遊んで決める）。攻撃の速さは、
		-- 秒を攻撃の速さで割らない型（Tosoku。人物ごとに作った骨の動きの型）の予兆・判定・後隙を縮めない
		-- KataKankaku は能力値でなく、型の間隔（Kata 節の Interval + IntervalRandom の乱数。型を出し終えてから次の型を選ぶまでの
		-- 秒）に掛ける倍率（#331 の PM判断 2026-12-05 13:20。Kata.kankakuBairitsuOf・Kata.nextTime。省くと 1）。強敵は 0.7
		-- （= 1/1.4。1.2〜2.0 秒 → 0.84〜1.4 秒）で攻めの手数だけを増やす。予兆・判定・後隙と、型ごとの待ち（Machi・HajimeMachi）は
		-- 縮めない
		-- Binsoku は全体に 1.2 倍速い将（#426 の本人の依頼 2026-12-08「伊賀3の名前付きの敵武将、全体的な速度を今の1.2倍にして。
		-- ちょっとトロくて」）。移動 1.2 倍、型の速さ 1.2 倍、型の間隔 1/1.2。仮の値で、遊んで決める。体力・攻撃・防御は変えない。
		-- 敵軍の名前のある将と首領の既定の組（下の TsuyosaKihon。#483 の本人の依頼 2026-12-10「敵将のスピードとかそういうの、
		-- 基本的にこの設定が通常になるようにしようか」）
		-- KataHayasa は能力値でなく、型の速さ（KataHayasa.luau。Kata.hayasaOf・Kata.timelineOf。省くと 1）。攻撃の速さで割らない型
		-- （Tosoku）にも掛かり、判定の秒・骨の動きの流す速さ・型の演出の秒が同じ写しで速くなる。大技（無双乱舞 MusouHatsudo と
		-- チャージ Charge）は予兆（予備動作）を縮めず、その後の判定と後隙だけを速くする。型の表の秒・踏み込む距離・飛ぶ物の
		-- 速さ・型ごとの待ち（Machi・HajimeMachi）は変えない
		TsuyosaKumi = {
			Oite = { MaxHealth = 1.5, Attack = 1.5 },
			Doko = { MaxHealth = 0.56 },
			Kyoteki = { WalkSpeed = 1.6, AttackSpeed = 1.4, KataKankaku = 0.7 },
			Binsoku = { WalkSpeed = 1.2, KataHayasa = 1.2, KataKankaku = 1 / 1.2 },
			-- 伊賀1 の首領のアトザ（Stages.luau の shuryoTsuyosa）。体力 1500 → 1000（2026-12-18 の本人の依頼「アトザのHPを1000に」
			-- 「伊賀1だけ」）。組は 1 将に 1 つなので、ほかの欄は既定の Binsoku と同じ
			Iga1Shuryo = { MaxHealth = 1000 / 1500, WalkSpeed = 1.2, KataHayasa = 1.2, KataKankaku = 1 / 1.2 },
			-- 分身（甲賀1 の東の陣の狐白の分身。#585「体力は本人より低く」）。体力 600 → 400。ほかの欄は既定の Binsoku と同じ
			Bunshin = { MaxHealth = 2 / 3, WalkSpeed = 1.2, KataHayasa = 1.2, KataKankaku = 1 / 1.2 },
			-- 窮地（Kyuchi 節）の伏兵の頭（#651 の本人の依頼 2026-12-26「伏兵系は全員強くしよか。伊賀3, 4両方」）。体力 600 → 1200 と、
			-- 移動・型の速さ 1.2 倍、型の間隔 0.7 倍。仮の値で、遊んで決める。攻撃は上げない（遠くの計算は攻撃に比例し、上げると
			-- 囲まれた将が倒れるまでが短くなって、最速で向かわないと救えなくなる。救う順の差は Kyuchi 節の KogekiBai）
			Fukuhei = { MaxHealth = 2, WalkSpeed = 1.2, KataHayasa = 1.2, KataKankaku = 0.7 },
			-- 体力だけ 2 倍（甲賀2 のゴコウ。#656 の本人の依頼 2026-12-27「ゴコウはHP2倍にしといて」）。体力 600 → 1200。ほかの欄は既定の
			-- Binsoku と同じ。甲賀2 のシンラは 2 回ともこの組、ゴコウは 1 度目だけ（#681 の本人の依頼 2026-12-27「シンラのHPが低すぎるので
			-- ゴコウと同じく2倍に」）
			TairyokuNibai = { MaxHealth = 2, WalkSpeed = 1.2, KataHayasa = 1.2, KataKankaku = 1 / 1.2 },
			-- ずっと追って来る将（甲賀2 の咲耶と狐白。#673・#681 の本人の依頼 2026-12-27「速さをあげて強さを際立たせる方向にしよう」）。
			-- 型の間隔は 0.6 倍、型の速さは 1.4 倍。甲賀2 の 2 人の足・攻撃・体力は、下の TsuyosaKumiHito の値が勝つ
			KyotekiOu = { WalkSpeed = 30 / 14, KataHayasa = 1.4, KataKankaku = 0.6 },
			-- 逃げる相手を追う名の無い将（甲賀2 の船待ちと退き道の追手。#682 の本人の依頼 2026-12-27「なんか追ってくるのが遅かった」）。足だけ
			-- 16.8 → 22。ほかの欄は既定の Binsoku と同じ。仮の値
			Oiashi = { WalkSpeed = 22 / 14, KataHayasa = 1.2, KataKankaku = 1 / 1.2 },
		},
		-- 組の中で人物ごとに上書きする倍率（書いた項目だけ）。伊賀2 の無限の追手で出し直した咲耶と狐白（Oite の組で出るのは
		-- この回だけ）は、体力 900 → 700（2026-12-18 の本人の依頼「HP 700にしよっか」。600 × 7/6）。攻撃は組の 1.5 倍のまま。
		-- 一の砦の追手と無限の追手の名の無い将は組のまま 900
		TsuyosaKumiHito = {
			Oite = {
				KariSakuya = { MaxHealth = 7 / 6 },
				KariKohaku = { MaxHealth = 7 / 6 },
			},
			-- 甲賀2 の咲耶と狐白（#656 の本人の依頼 2026-12-28「咲耶、コハクが強すぎた。咲耶の速さを25、コハクを23ぐらいにして。通常3段は
			-- 二人とも8%ぐらいで。ずっとついてくる分攻撃は弱め」「コハクは倒せるようにして。HP1000ぐらいで」）。攻撃は、体力 300・防御 10 の
			-- 操作キャラが通常 3 段（威力の合計は咲耶 3.1、狐白 3.6）を全部受けて 24 減る値（敵の支配エリアの中では ShihaiArea の 1.2 倍で 29）
			KyotekiOu = {
				KariSakuyaNe = { WalkSpeed = 25 / 14, Attack = 8.5 / 14 },
				KariKohakuNe = { WalkSpeed = 23 / 14, Attack = 7.3 / 14, MaxHealth = 1000 / 600 },
			},
		},
		-- 敵軍の上忍と首領で、部隊（Haichi.luau の tsuyosa）にもステージ（Stages.luau の shuryoTsuyosa）にも組が書かれていない時の
		-- 組（#483。Jonin.kihonTsuyosaOf）。名前の無い役（Characters.luau の yaku）と味方軍の将には掛けない。違う組を書いた部隊・
		-- ステージは、その組に置き換わる（組は 1 将に 1 つ）
		TsuyosaKihon = "Binsoku",
		-- 強さの組ごとの、型の抽選の重みに掛ける倍率（#331。KataOmomi.luau。型の表は写さず、抽選の時だけ掛ける。組の無い将と
		-- 表に無い組は 1 倍）。Kawashi は横へ抜ける動きを持つ型（型の Kawashi。狐白の変わり身）で、強敵は多く選んで動き回る
		-- （間合いの中の抽選で、変わり身 4/14 → 8/18）。仮の値
		KataOmomi = {
			Kyoteki = { Kawashi = 2 },
		},
		-- 味方軍の将を敵軍の将より弱くする差は残す（#217 の PM判断 2026-11-30（本人 2026-11-30「おすすめですすめていいよ」）。理由は
		-- 「プレイヤーが主役」。味方の将が強いと、プレイヤーが戦わなくても戦況が進む）
		MikatagunScale = 0.9, -- 味方軍の上忍と首領の体力・攻撃・防御に掛ける倍率。味方軍は敵軍よりやや弱くする
		DefenseHalf = 100, -- 防御がこの値のとき、受けるダメージが半分になる
		MinDamage = 1, -- 与ダメージの下限
		-- プレイヤーの体力の自然回復（#136）。Roblox の既定の Health スクリプトと同じ値で、Kankaku 秒ごとに
		-- 最大体力 × Ritsu × 秒だけ戻す（刃の最大 312 で約 3.1/秒）。Ritsu を 0 にすると回復しない。
		-- 動かすのは PlayerService（既定の Health スクリプトは外す）、計算は Shizenkaifuku.luau
		Shizenkaifuku = { Ritsu = 0.01, Kankaku = 1 },
	},

	-- 特技ツリーによる成長。キャラクターごとの特技ツリーの特技を、そのキャラクターの巻物を使って覚える。計算は Tokugi.luau にある。
	-- 覚えた特技の補正は、出撃したときにそのキャラクターの分を固定して能力値に足し、ロビーに戻るまで変えない
	Tokugi = {
		-- キャラクター ID ごとの特技ツリー。並びは画面の段（前提の深さ）の中の順。特技の名前は Tokugi.luau にある。
		-- 4人とも同じ形（攻撃、体力と防御、移動と攻撃の速さの3本と、3本の先の極意）を使い回し、極意だけを持ち味に合わせる。
		-- 補正は掛け算（防御だけ足し算）なので、全部覚えてもキャラクターごとの基本値の差（金鬼は重く遅い）は残る。
		-- 1つで数％にし、全部覚えても基本値の 1.2 倍まで（防御は +5 まで）に収める
		Trees = {
			-- 刃。極意は攻撃
			Jin = {
				{ Id = "Goriki1", Stat = "Attack", Multiply = 1.03, Makimono = 1 },
				{ Id = "Ganken1", Stat = "MaxHealth", Multiply = 1.04, Makimono = 1 },
				{ Id = "Kenkyaku1", Stat = "WalkSpeed", Multiply = 1.03, Makimono = 1 },
				{ Id = "Goriki2", Stat = "Attack", Multiply = 1.03, Makimono = 2, Zentei = { "Goriki1" } },
				{ Id = "Teppeki1", Stat = "Defense", Add = 2, Makimono = 2, Zentei = { "Ganken1" } },
				{ Id = "Hayawaza1", Stat = "AttackSpeed", Multiply = 1.03, Makimono = 2, Zentei = { "Kenkyaku1" } },
				{ Id = "Goriki3", Stat = "Attack", Multiply = 1.04, Makimono = 3, Zentei = { "Goriki2" } },
				{ Id = "Ganken2", Stat = "MaxHealth", Multiply = 1.06, Makimono = 3, Zentei = { "Teppeki1" } },
				{ Id = "Hayawaza2", Stat = "AttackSpeed", Multiply = 1.03, Makimono = 3, Zentei = { "Hayawaza1" } },
				{
					Id = "Gokui",
					Stat = "Attack",
					Multiply = 1.04,
					Makimono = 5,
					Zentei = { "Goriki3", "Ganken2", "Hayawaza2" },
				},
			},
			-- 酉花。軽く速いので、極意は攻撃の速さ
			Torika = {
				{ Id = "Goriki1", Stat = "Attack", Multiply = 1.03, Makimono = 1 },
				{ Id = "Ganken1", Stat = "MaxHealth", Multiply = 1.04, Makimono = 1 },
				{ Id = "Kenkyaku1", Stat = "WalkSpeed", Multiply = 1.03, Makimono = 1 },
				{ Id = "Goriki2", Stat = "Attack", Multiply = 1.03, Makimono = 2, Zentei = { "Goriki1" } },
				{ Id = "Teppeki1", Stat = "Defense", Add = 2, Makimono = 2, Zentei = { "Ganken1" } },
				{ Id = "Hayawaza1", Stat = "AttackSpeed", Multiply = 1.03, Makimono = 2, Zentei = { "Kenkyaku1" } },
				{ Id = "Goriki3", Stat = "Attack", Multiply = 1.04, Makimono = 3, Zentei = { "Goriki2" } },
				{ Id = "Ganken2", Stat = "MaxHealth", Multiply = 1.06, Makimono = 3, Zentei = { "Teppeki1" } },
				{ Id = "Hayawaza2", Stat = "AttackSpeed", Multiply = 1.03, Makimono = 3, Zentei = { "Hayawaza1" } },
				{
					Id = "Gokui",
					Stat = "AttackSpeed",
					Multiply = 1.04,
					Makimono = 5,
					Zentei = { "Goriki3", "Ganken2", "Hayawaza2" },
				},
			},
			-- 石舟斎。守りの剣なので、極意は防御
			Sekishusai = {
				{ Id = "Goriki1", Stat = "Attack", Multiply = 1.03, Makimono = 1 },
				{ Id = "Ganken1", Stat = "MaxHealth", Multiply = 1.04, Makimono = 1 },
				{ Id = "Kenkyaku1", Stat = "WalkSpeed", Multiply = 1.03, Makimono = 1 },
				{ Id = "Goriki2", Stat = "Attack", Multiply = 1.03, Makimono = 2, Zentei = { "Goriki1" } },
				{ Id = "Teppeki1", Stat = "Defense", Add = 2, Makimono = 2, Zentei = { "Ganken1" } },
				{ Id = "Hayawaza1", Stat = "AttackSpeed", Multiply = 1.03, Makimono = 2, Zentei = { "Kenkyaku1" } },
				{ Id = "Goriki3", Stat = "Attack", Multiply = 1.04, Makimono = 3, Zentei = { "Goriki2" } },
				{ Id = "Ganken2", Stat = "MaxHealth", Multiply = 1.06, Makimono = 3, Zentei = { "Teppeki1" } },
				{ Id = "Hayawaza2", Stat = "AttackSpeed", Multiply = 1.03, Makimono = 3, Zentei = { "Hayawaza1" } },
				{
					Id = "Gokui",
					Stat = "Defense",
					Add = 3,
					Makimono = 5,
					Zentei = { "Goriki3", "Ganken2", "Hayawaza2" },
				},
			},
			-- 金鬼。重く遅い分、打たれ強いので、極意は体力
			KanaOni = {
				{ Id = "Goriki1", Stat = "Attack", Multiply = 1.03, Makimono = 1 },
				{ Id = "Ganken1", Stat = "MaxHealth", Multiply = 1.04, Makimono = 1 },
				{ Id = "Kenkyaku1", Stat = "WalkSpeed", Multiply = 1.03, Makimono = 1 },
				{ Id = "Goriki2", Stat = "Attack", Multiply = 1.03, Makimono = 2, Zentei = { "Goriki1" } },
				{ Id = "Teppeki1", Stat = "Defense", Add = 2, Makimono = 2, Zentei = { "Ganken1" } },
				{ Id = "Hayawaza1", Stat = "AttackSpeed", Multiply = 1.03, Makimono = 2, Zentei = { "Kenkyaku1" } },
				{ Id = "Goriki3", Stat = "Attack", Multiply = 1.04, Makimono = 3, Zentei = { "Goriki2" } },
				{ Id = "Ganken2", Stat = "MaxHealth", Multiply = 1.06, Makimono = 3, Zentei = { "Teppeki1" } },
				{ Id = "Hayawaza2", Stat = "AttackSpeed", Multiply = 1.03, Makimono = 3, Zentei = { "Hayawaza1" } },
				{
					Id = "Gokui",
					Stat = "MaxHealth",
					Multiply = 1.05,
					Makimono = 5,
					Zentei = { "Goriki3", "Ganken2", "Hayawaza2" },
				},
			},
			-- 於兎。群れを薙ぐので、極意は攻撃
			Oto = {
				{ Id = "Goriki1", Stat = "Attack", Multiply = 1.03, Makimono = 1 },
				{ Id = "Ganken1", Stat = "MaxHealth", Multiply = 1.04, Makimono = 1 },
				{ Id = "Kenkyaku1", Stat = "WalkSpeed", Multiply = 1.03, Makimono = 1 },
				{ Id = "Goriki2", Stat = "Attack", Multiply = 1.03, Makimono = 2, Zentei = { "Goriki1" } },
				{ Id = "Teppeki1", Stat = "Defense", Add = 2, Makimono = 2, Zentei = { "Ganken1" } },
				{ Id = "Hayawaza1", Stat = "AttackSpeed", Multiply = 1.03, Makimono = 2, Zentei = { "Kenkyaku1" } },
				{ Id = "Goriki3", Stat = "Attack", Multiply = 1.04, Makimono = 3, Zentei = { "Goriki2" } },
				{ Id = "Ganken2", Stat = "MaxHealth", Multiply = 1.06, Makimono = 3, Zentei = { "Teppeki1" } },
				{ Id = "Hayawaza2", Stat = "AttackSpeed", Multiply = 1.03, Makimono = 3, Zentei = { "Hayawaza1" } },
				{
					Id = "Gokui",
					Stat = "Attack",
					Multiply = 1.04,
					Makimono = 5,
					Zentei = { "Goriki3", "Ganken2", "Hayawaza2" },
				},
			},
			-- 宇迦。離れて大群を焼くので、極意は攻撃
			Uka = {
				{ Id = "Goriki1", Stat = "Attack", Multiply = 1.03, Makimono = 1 },
				{ Id = "Ganken1", Stat = "MaxHealth", Multiply = 1.04, Makimono = 1 },
				{ Id = "Kenkyaku1", Stat = "WalkSpeed", Multiply = 1.03, Makimono = 1 },
				{ Id = "Goriki2", Stat = "Attack", Multiply = 1.03, Makimono = 2, Zentei = { "Goriki1" } },
				{ Id = "Teppeki1", Stat = "Defense", Add = 2, Makimono = 2, Zentei = { "Ganken1" } },
				{ Id = "Hayawaza1", Stat = "AttackSpeed", Multiply = 1.03, Makimono = 2, Zentei = { "Kenkyaku1" } },
				{ Id = "Goriki3", Stat = "Attack", Multiply = 1.04, Makimono = 3, Zentei = { "Goriki2" } },
				{ Id = "Ganken2", Stat = "MaxHealth", Multiply = 1.06, Makimono = 3, Zentei = { "Teppeki1" } },
				{ Id = "Hayawaza2", Stat = "AttackSpeed", Multiply = 1.03, Makimono = 3, Zentei = { "Hayawaza1" } },
				{
					Id = "Gokui",
					Stat = "Attack",
					Multiply = 1.04,
					Makimono = 5,
					Zentei = { "Goriki3", "Ganken2", "Hayawaza2" },
				},
			},
			-- ネム。手数で描くので、極意は攻撃の速さ
			Nemu = {
				{ Id = "Goriki1", Stat = "Attack", Multiply = 1.03, Makimono = 1 },
				{ Id = "Ganken1", Stat = "MaxHealth", Multiply = 1.04, Makimono = 1 },
				{ Id = "Kenkyaku1", Stat = "WalkSpeed", Multiply = 1.03, Makimono = 1 },
				{ Id = "Goriki2", Stat = "Attack", Multiply = 1.03, Makimono = 2, Zentei = { "Goriki1" } },
				{ Id = "Teppeki1", Stat = "Defense", Add = 2, Makimono = 2, Zentei = { "Ganken1" } },
				{ Id = "Hayawaza1", Stat = "AttackSpeed", Multiply = 1.03, Makimono = 2, Zentei = { "Kenkyaku1" } },
				{ Id = "Goriki3", Stat = "Attack", Multiply = 1.04, Makimono = 3, Zentei = { "Goriki2" } },
				{ Id = "Ganken2", Stat = "MaxHealth", Multiply = 1.06, Makimono = 3, Zentei = { "Teppeki1" } },
				{ Id = "Hayawaza2", Stat = "AttackSpeed", Multiply = 1.03, Makimono = 3, Zentei = { "Hayawaza1" } },
				{
					Id = "Gokui",
					Stat = "AttackSpeed",
					Multiply = 1.03,
					Makimono = 5,
					Zentei = { "Goriki3", "Ganken2", "Hayawaza2" },
				},
			},
			-- シャオラン。受けて押し返すので、極意は体力
			Shaoran = {
				{ Id = "Goriki1", Stat = "Attack", Multiply = 1.03, Makimono = 1 },
				{ Id = "Ganken1", Stat = "MaxHealth", Multiply = 1.04, Makimono = 1 },
				{ Id = "Kenkyaku1", Stat = "WalkSpeed", Multiply = 1.03, Makimono = 1 },
				{ Id = "Goriki2", Stat = "Attack", Multiply = 1.03, Makimono = 2, Zentei = { "Goriki1" } },
				{ Id = "Teppeki1", Stat = "Defense", Add = 2, Makimono = 2, Zentei = { "Ganken1" } },
				{ Id = "Hayawaza1", Stat = "AttackSpeed", Multiply = 1.03, Makimono = 2, Zentei = { "Kenkyaku1" } },
				{ Id = "Goriki3", Stat = "Attack", Multiply = 1.04, Makimono = 3, Zentei = { "Goriki2" } },
				{ Id = "Ganken2", Stat = "MaxHealth", Multiply = 1.06, Makimono = 3, Zentei = { "Teppeki1" } },
				{ Id = "Hayawaza2", Stat = "AttackSpeed", Multiply = 1.03, Makimono = 3, Zentei = { "Hayawaza1" } },
				{
					Id = "Gokui",
					Stat = "MaxHealth",
					Multiply = 1.06,
					Makimono = 5,
					Zentei = { "Goriki3", "Ganken2", "Hayawaza2" },
				},
			},
		},
		-- 巻物の得かた。ステージが決着したとき（勝ちも負けも）に、出撃して残っている人へ、そのとき使っているキャラクターの巻物を渡す。
		-- 試験用ステージでも渡す（確認のため。試験用ステージは選択画面に出さないので、遊ぶ人は得られない）。
		-- ツリーを全部覚えるには 23 本要る
		Makimono = {
			Gekihasu = 100, -- 撃破数この数ごとに1本渡す（端数は切り捨て）
			GekihasuMax = 5, -- 撃破数で渡す数の上限
			Shori = 3, -- 勝ったときに上乗せする数
		},
		-- 記録を読んでいる間はキャラクターを選べない（Tokugi.checkYomikomi）。読み込みが返らなくても、入室からこの秒を過ぎたら選べる
		YomikomiMachi = 10,
	},

	-- プレイヤーの記録の保存（src/server/PlayerStore.luau）
	PlayerStore = {
		KakinaoshiMachi = 30, -- 変更を書けなかったときに、書き直すまでの秒。在室中も退室後も、サーバーがある間くり返す
		TojiruMachi = 25, -- サーバーを閉じるときに保存を待つ上限の秒（Roblox は BindToClose を 30 秒で打ち切る）
		RirekiKensu = 8, -- 同じ変更を一度だけ当てるために保存データに残す、最近書いた入室の数（HozonRireki）
	},

	-- 出撃と帰還でサーバーを移る経路（#185 の案2、#187）。出撃する組を同じ Place の予約サーバーへ送り、結果の後に公開サーバーへ帰す。
	-- 計算は ShutsugekiIdo.luau、送る・読むのは IdoService
	Ido = {
		Yukou = true, -- 本番のサーバーで経路を使うか。false なら同じサーバーの中で戦う（本人 2026-11-12。2 人以上の移動は本番で未確認のまま有効にした）
		YukouStudio = false, -- Studio のテストで経路を使うか。移った先は同期した直後のコードを持たないので無効（窓口の SetYoyakuIdo で試せる）
		Yarinaoshi = 2, -- 移動の初期化に失敗したとき（TeleportInitFailed）にやり直す回数。使い切ったら同じサーバーの中の動きへ落とす
		YarinaoshiMachi = 1, -- やり直すまでの秒
		IdoKigen = 30, -- 送ってからこの秒が過ぎてもサーバーに残っていたら、同じサーバーの中の動きへ落とす
		TochakuKigen = 20, -- 着いたサーバーが、切符のメンバーの到着を待つ上限の秒。過ぎてもそろっていなければ出撃を中止する（着いた人だけでは始めない。#190 の PM判断 2026-11-14）
		ErabiKigen = 40, -- 着いたサーバーが、選び直しと出撃をくり返す上限の秒（記録の読み込み待ち）。過ぎたらロビーの画面に任せる
		ErabiMachi = 0.5, -- 選び直しをくり返す間隔の秒
		HozonMachi = 5, -- 送る前に、送る人の記録の書き込みが済むのを待つ上限の秒。過ぎても書けていなければ送らない（着いた先が古い記録で始めるのを避ける。#192）
		-- ここから下は、移る間の読み込み表示（#187 の PM判断 2026-11-12 08:50。決まりは IdoHyoji.luau）。どれも待たせる秒ではなく、表示と操作の止めを外す上限
		OutoMachi = 5, -- 出撃か帰還を押してから、サーバーの返事（知らせ・拒否・フェーズの変化）を待つ上限の秒。過ぎたら覆いを外して押し直せるようにする
		HyojiYoyu = 15, -- サーバーの失敗の知らせが届かないときに覆いを外すまでの、HozonMachi + IdoKigen に足す秒（移動の呼び出しそのものに掛かる時間の分）
		KikanJunbiKigen = 15, -- 帰還して着いた公開ロビーで、準備（PartyState と自分のキャラクター）を待つ上限の秒。過ぎたら覆いを外す
		ShippaiHyoji = 8, -- 移れなかった理由と今いる場所の文を出しておく秒
		ModoruMachi = 2, -- 帰還の試行が終わってから、戦闘のサーバーのロビーの「公開ロビーへ戻る」を受け付けない秒（すぐ失敗する送り先への連打で試行を重ねない。サーバーとボタンの両方で見る）
		TenShuki = 1.2, -- 覆いの 3 つの点が 1 巡りする秒
		UketsukeTomei = 0.35, -- 押した直後（サーバーの返事の前）の覆いの透明度。返事が来たら 0（すぐ断られたときに画面が真っ黒に点滅しないように）
	},

	-- 戦場へ出るときの暗転（#352）。出撃・再出撃・途中参加で自分の体が戦場に現れるとき、組み上がる途中の戦場を黒で隠し、
	-- 組み上がったらフェードで明ける。伊賀1〜3 とどの入り方でも同じ値。決まりは Anten.luau、画面は AntenClient。
	-- どれも Studio と本番で見て直す仮の値（明けた理由と黒だった秒は LocalPlayer の Attribute の AntenGamen に残る）
	Anten = {
		Jogen = 12, -- 黒にしてからこの秒が過ぎたら、ほかの条件を見ずに必ず明ける（黒のまま残さない）
		Saitei = 0.4, -- 黒にしてから明け始めるまでの最低の秒（すぐ揃ったときに点滅させない）
		Fade = 0.8, -- 明けるフェードの秒
		MadoByo = 0.25, -- 区画に届く部品の勢いを数える窓の秒
		OchitsukiKosu = 6, -- 窓の間に区画へ届いた部品がこの数以下なら、落ち着いた窓に数える
		OchitsukiKaisu = 2, -- 落ち着いた窓がこの回数続いたら、読み込みが落ち着いたとみなす
		YomikomiNokori = 8, -- 模型と画像の読み込みの残り（ContentProvider.RequestQueueSize）がこの数以下の窓だけを、落ち着いた窓に数える
		AshimotoFukasa = 30, -- 体の中心から真下へ地面を探す長さ（スタッド）
		MatsuJogen = 5, -- 見た目を組む部品の「待って」（AntenClient.matsu）が効く上限の秒。外し忘れても、これを過ぎた分は数えない
	},

	-- 出撃の一枚絵の幕（#605。ShutsujinMaku）。秒は幕を出してから。どれも Studio で見て直す仮の値
	Shutsujin = {
		Don = 0.15, -- 大きい絵が縮んで止まるまで。音（Sounds の Shutsujin）はここで鳴らす
		Bai = 1.35, -- 絵の始めの倍率
		Yoru = 0.05, -- 止まった後に、絵がゆっくり寄る倍率
		HikariByo = 0.3, -- 止まったコマの白い光が消えるまで
		Yure = 0.012, -- 止まった時の揺れの幅（画面の高さに対する割合）
		YureByo = 0.28,
		-- 音の頭から、三味線の「ベ」と「ベン」まで（assets/oto/shutsujin の oto.py の時刻）
		Be = 0.5,
		Ben = 0.68,
		Shimeru = 1.55, -- 障子が閉まり始める
		ShimeruByo = 0.4, -- 閉まり切るまで（ShojiShimaru の、戸が当たる時刻と同じ）
		Hane = 0.008, -- 当たって跳ね返る幅
		HaneByo = 0.1,
		Tame = 0.2, -- 閉まってから、下の覆いか暗転へ渡すまで。サーバーを移る出撃は、ここまで（Shimeru + ShimeruByo + Tame）待ってから送る（#606）
		HirakuByo = 0.7, -- 移れずに終わった時に、障子を開いて元の画面へ戻す秒（戦場で開く秒は Anten 節の Fade）
		MojiMachi = 3, -- 戦場の用意に時間がかかる時に、障子の上へ文を出すまで
		MitaKigen = 60, -- 移る出撃で流した後、この秒の内のフェーズの変化では流さない（移れずに、同じサーバーで始まった）
	},

	-- ロビーの募集（#185 の分割案 1・2、#188）。ロビーのサーバーが複数の組（パーティー）を持ち、募集エリア（四角）に入った人を
	-- そのエリアの組に入れる。組の出撃は予約サーバーへ送る（Ido 節）。計算は Boshu.luau と PartyDaicho.luau
	Boshu = {
		Yukou = true, -- 本番のサーバーで募集を使うか。false なら入室した人が1つのパーティーに入る（本人 2026-11-12。2 人以上の移動は本番で未確認のまま有効にした）
		YukouStudio = false, -- Studio のテストで募集を使うか。複数クライアントのテストは移動を断られて戦えなくなるので無効（窓口の SetBoshu で試せる）
		KiteiJogen = 1, -- 募集エリアに入って作る組の人数の上限の初期値（1〜Party 節の MaxMembers。本人 2026-11-13「デフォルト配置は1人」。2 人目からはリーダーが人数の欄で増やす）
		SoroiYukou = false, -- 募集の組の出撃を、在籍の人数が設定人数（上限）とそろうまで断るか（#185 の PM判断 2026-11-12。窓口の SetNinzuSoroi で試せる）
		SoroiKiteiJogen = 1, -- SoroiYukou が有効な間に、募集エリアに入って作る組の設定人数（初案。1 なら 1 人ですぐ出撃でき、2 人目はリーダーが増やすまで入れない）
		Kankaku = 0.25, -- 募集エリアへの出入りを見る間隔（秒）
		DeruYohaku = 2, -- 募集エリアを出たとみなす、エリアの外側の余白（スタッド）。境界の上での出入りのくり返しを防ぐ
		-- プレースに募集エリアの目印（Workspace.Lobby.Boshu）が無い間の、仮のエリア。ロビーの出現位置の前に横一列に並べる
		Kari = {
			Kazu = 3, -- 仮のエリアの数
			Hen = 14, -- 一辺（スタッド）
			Kyori = 26, -- ロビーの出現位置からエリアの列までの距離（スタッド）
			Aida = 20, -- 隣のエリアとの中心の間隔（スタッド）
		},
		-- 募集エリア（出陣の庭）の真ん中の金色の光の柱と、足元の四角の縁の明滅（#368 の PM判断 2026-12-06。戦場の目標の光と同じ
		-- 部品 HikariHashira で描き、色・透明度・発光・明滅は Mokuhyo 節の Hikari のまま。描くのは BoshuHikariController）。
		-- 見た目だけの仮の値
		Hikari = {
			Kankaku = 0.25, -- エリアの一覧（ReplicatedStorage.BoshuArea）を読み直す間隔（秒）
			Takasa = 40, -- 柱の高さ（スタッド。戦場の拠点は 260。庭に合う低さで、表門の屋根より少し上）
			Futosa = 4, -- 柱の太さ（スタッド）
			-- カメラか自分の体が柱の軸から水平に ChikaKyori スタッド以内なら見えなくし、そこから ChikaHaba 離れる間に元の濃さへ
			-- 戻す（Mokuhyo.hikariToumeiOf。エリアの中に立つと柱がカメラを覆わない。14 × 14 のエリアの角まで 9.9）。戦場の値
			-- （40・30）のままだと、出た場所から 30〜50 スタッド先の 3 本が見えないか透明度 0.7 より薄くなる
			ChikaKyori = 10,
			ChikaHaba = 10,
			-- 足元の四角の縁。エリアの四角の内側に沿う線の幅と、エリアの地面（目印の上の面）から浮かせる高さ（スタッド）
			WakuHaba = 0.6,
			WakuUki = 0.12,
		},
	},

	-- 出撃前の画面（#647。本人 2026-12-25 の採用案）。人数・シナリオ・ステージ・キャラを 1 画面ずつ選ぶ。
	-- 大きい画面と小さい画面で寸法の表を分け、配置の計算は SentakuMaki.luau
	SentakuMaki = {
		SaishoMoji = 12, -- 大きい画面の寸法を縮めてよい下限の、いちばん小さい文字（基準 14）の大きさ。下回る画面は小さい画面の寸法にする
		SaishoOsu = 44, -- タッチで大きい画面の寸法を使ってよい下限の、いちばん小さい押せる部品（基準 44）の大きさ
	},

	-- 通常攻撃のコンボ。1段ずつ順に出て、前の段のキャンセル受付が始まってから
	-- ComboResetTime 秒以内に次を押すと繋がる。段の中身は Bukishu 節にある
	Combo = {
		ComboResetTime = 0.5,
	},

	-- 武器種ごとの技（通常攻撃6段、チャージ攻撃 C1〜C6）。同じ武器種のキャラクターで共有する（ADR 0004）。
	-- 行動のタイムラインに判定（Hits）を足したもの。時間はキャラクターの攻撃の速さ（Stats 節の AttackSpeed）で割る。
	-- 地上の攻撃の最中は歩かず、段の前進（Advance）と、入力の方向への小さな向きの補正と横の調整（Steer）だけで動く（#99）。
	-- その場で止まる段（InPlace）は前進も横の調整もしない
	Bukishu = {
		-- 手裏剣セット（刃・酉花）。近くを斬り、ときどき手裏剣を投げる
		Shuriken = {
			-- 地上の攻撃（通常攻撃の段とチャージ攻撃）の向きの補正と横の調整（#99 の PM判断 2026-10-23 の仮値）。
			-- 発生の前は段の始めの向きから ±20 度、振り始めてからさらに ±10 度まで 400 度/秒で回し、横の入力で1段に 0.5 スタッドまで動く
			-- 踏み込みが相手を通り越さない（#141）
			Fumikomi = { Tomari = 1.5, Haba = 1 },
			Steer = { TurnBefore = 20, TurnAfter = 10, TurnSpeed = 400, Side = 0.5 },
			Attack = {
				-- 1段目 斬り払い。右手の軌跡で見せる（#49）
				{
					Startup = 0.05,
					Active = 0.08,
					Recovery = 0.17,
					CancelFrom = 0.26,
					Advance = 1.5,
					Hits = {
						{
							Shape = { Kind = "Box", Range = 7, Width = 8 },
							Power = 1,
							Reaction = "Flinch",
							Oshi = 1.5,
							Knockback = 8,
							Mitame = "Waza",
						},
					},
				},
				-- 2段目 斬り返し。右手の軌跡で見せる（#49）
				{
					Startup = 0.05,
					Active = 0.08,
					Recovery = 0.17,
					CancelFrom = 0.26,
					Advance = 1.5,
					Hits = {
						{
							Shape = { Kind = "Box", Range = 7, Width = 8 },
							Power = 1,
							Reaction = "Flinch",
							Oshi = 1.5,
							Knockback = 8,
							Mitame = "Waza",
						},
					},
				},
				-- 3段目 手裏剣を1枚投げる。その場で止まって投げる。投げた手裏剣は武器の手裏剣のモデルで見せる（#49）
				{
					Startup = 0.08,
					Active = 0.1,
					Recovery = 0.17,
					CancelFrom = 0.3,
					Advance = 0,
					InPlace = true,
					Hits = {
						{
							Shape = { Kind = "Line", Length = 30, Width = 3, Speed = 120 },
							Power = 0.9,
							Reaction = "Flinch",
							Knockback = 6,
							Mitame = "Shuriken",
						},
					},
				},
				-- 4段目 回し蹴り。左足の軌跡で見せる（#49）
				{
					Startup = 0.06,
					Active = 0.1,
					Recovery = 0.2,
					CancelFrom = 0.32,
					Advance = 1.5,
					Hits = {
						{
							Shape = { Kind = "Sector", Radius = 8, Angle = 180 },
							Power = 1.1,
							Reaction = "Flinch",
							Oshi = 1.5,
							Knockback = 10,
							Mitame = "Waza",
						},
					},
				},
				-- 5段目 手裏剣を3枚、扇に投げる。その場で止まって投げる。投げた手裏剣は武器の手裏剣のモデルで見せる（#49）
				{
					Startup = 0.08,
					Active = 0.1,
					Recovery = 0.22,
					CancelFrom = 0.36,
					Advance = 0,
					InPlace = true,
					Hits = {
						{
							Shape = { Kind = "Line", Length = 28, Width = 3, Speed = 120 },
							Yaw = -15,
							Power = 0.8,
							Reaction = "Flinch",
							Knockback = 6,
							Mitame = "Shuriken",
						},
						{
							Shape = { Kind = "Line", Length = 28, Width = 3, Speed = 120 },
							Power = 0.8,
							Reaction = "Flinch",
							Knockback = 6,
							Mitame = "Shuriken",
						},
						{
							Shape = { Kind = "Line", Length = 28, Width = 3, Speed = 120 },
							Yaw = 15,
							Power = 0.8,
							Reaction = "Flinch",
							Knockback = 6,
							Mitame = "Shuriken",
						},
					},
				},
				-- 6段目 宙返りして周りを斬る。締めで吹き飛ばす。両手の軌跡で見せる（#49）
				{
					Startup = 0.12,
					Active = 0.12,
					Recovery = 0.46,
					CancelFrom = 0.68,
					Advance = 2.5,
					Hits = {
						{
							Shape = { Kind = "Sphere", Radius = 9 },
							Power = 2.2,
							Reaction = "Knockback",
							Knockback = 45,
							Mitame = "Waza",
						},
					},
				},
			},
			ChargeKogeki = {
				-- 発生（Startup）は溜め（2026-12-27 本人「発生前に溜めがあったり」「一旦刃で試してみて」。試作）。前は C1 から順に 0.18・0.14・
				-- 0.14・0.2・0.12・0.15 秒で、延ばした分だけ戻り（Recovery）を縮め、技の長さと CancelFrom は変えない。溜めの姿は
				-- Ugoki.TAME、合図は WazaMitame 節の Tame、音は Sound 節の Tame。C1・C2 は溜めの間は進まず、振り始めから出る
				-- C1 踏み込んで蹴り飛ばす。右足の軌跡で見せる（#49）
				{
					Startup = 0.36,
					Active = 0.1,
					Recovery = 0.24,
					CancelFrom = 0.7,
					Advance = 2.5,
					AdvanceFrom = 0.26,
					Hits = {
						{
							Shape = { Kind = "Box", Range = 9, Width = 8 },
							Power = 2,
							Reaction = "Knockback",
							Knockback = 40,
							Mitame = "Waza",
						},
					},
				},
				-- C2 蹴り上げて打ち上げる。左足の軌跡で見せる（#49）
				{
					Startup = 0.32,
					Active = 0.1,
					Recovery = 0.28,
					CancelFrom = 0.7,
					Advance = 1.5,
					AdvanceFrom = 0.22,
					Hits = {
						{
							Shape = { Kind = "Sector", Radius = 8, Angle = 120 },
							Power = 1.6,
							Reaction = "Launch",
							Knockback = 50,
							Mitame = "Waza",
						},
					},
				},
				-- C3 蹴り上げてから跳んで追い打ちする。その場で蹴り上げて跳ぶ。両足の軌跡で見せる（#49）
				{
					Startup = 0.32,
					Active = 0.5,
					Recovery = 0.22,
					CancelFrom = 1.04,
					Advance = 0,
					InPlace = true,
					Hits = {
						{
							Shape = { Kind = "Box", Range = 8, Width = 8 },
							Power = 1.2,
							Reaction = "Launch",
							Knockback = 45,
							Mitame = "Waza",
						},
						{
							Shape = { Kind = "Box", Range = 10, Width = 8, Height = 18 },
							Delay = 0.12,
							Repeat = 3,
							Interval = 0.12,
							Power = 0.5,
							Reaction = "Launch",
							Knockback = 20,
							Mitame = "Waza",
						},
					},
				},
				-- C4 煙玉を炸裂させて周りを吹き飛ばす。その場で溜めて炸裂させる。判定の半径に広がる煙で見せる（#49）。
				-- 半径は 11 から 14 へ（2026-12-20 本人「チャージ4の範囲を少し大きめに」。酉花の毒の C4 は 11 のまま）
				{
					Startup = 0.42,
					Active = 0.1,
					Recovery = 0.28,
					CancelFrom = 0.8,
					Advance = 0,
					InPlace = true,
					Hits = {
						{
							Shape = { Kind = "Sphere", Radius = 14 },
							Power = 2.7,
							Reaction = "Knockback",
							Knockback = 55,
							-- 爆煙はクライアントの WazaEgakuController（WazaEgaku/Bakuen）が描く（#579。前はサーバーの煙玉 Kemuri）
							Mitame = "Bakuen",
							AtariIro = { 255, 165, 55 },
						},
					},
				},
				-- C5 八方へ手裏剣を3回撒く。その場で止まって撒く。撒いた手裏剣は武器の手裏剣のモデルで見せる（#49）
				{
					Startup = 0.32,
					Active = 0.45,
					Recovery = 0.2,
					CancelFrom = 0.97,
					Advance = 0,
					InPlace = true,
					Hits = {
						{
							Shape = { Kind = "Line", Length = 26, Width = 3, Speed = 120 },
							Yaw = 0,
							Repeat = 3,
							Interval = 0.15,
							Power = 0.5,
							Reaction = "Flinch",
							Knockback = 6,
							Mitame = "Shuriken",
						},
						{
							Shape = { Kind = "Line", Length = 26, Width = 3, Speed = 120 },
							Yaw = 45,
							Repeat = 3,
							Interval = 0.15,
							Power = 0.5,
							Reaction = "Flinch",
							Knockback = 6,
							Mitame = "Shuriken",
						},
						{
							Shape = { Kind = "Line", Length = 26, Width = 3, Speed = 120 },
							Yaw = 90,
							Repeat = 3,
							Interval = 0.15,
							Power = 0.5,
							Reaction = "Flinch",
							Knockback = 6,
							Mitame = "Shuriken",
						},
						{
							Shape = { Kind = "Line", Length = 26, Width = 3, Speed = 120 },
							Yaw = 135,
							Repeat = 3,
							Interval = 0.15,
							Power = 0.5,
							Reaction = "Flinch",
							Knockback = 6,
							Mitame = "Shuriken",
						},
						{
							Shape = { Kind = "Line", Length = 26, Width = 3, Speed = 120 },
							Yaw = 180,
							Repeat = 3,
							Interval = 0.15,
							Power = 0.5,
							Reaction = "Flinch",
							Knockback = 6,
							Mitame = "Shuriken",
						},
						{
							Shape = { Kind = "Line", Length = 26, Width = 3, Speed = 120 },
							Yaw = 225,
							Repeat = 3,
							Interval = 0.15,
							Power = 0.5,
							Reaction = "Flinch",
							Knockback = 6,
							Mitame = "Shuriken",
						},
						{
							Shape = { Kind = "Line", Length = 26, Width = 3, Speed = 120 },
							Yaw = 270,
							Repeat = 3,
							Interval = 0.15,
							Power = 0.5,
							Reaction = "Flinch",
							Knockback = 6,
							Mitame = "Shuriken",
						},
						{
							Shape = { Kind = "Line", Length = 26, Width = 3, Speed = 120 },
							Yaw = 315,
							Repeat = 3,
							Interval = 0.15,
							Power = 0.5,
							Reaction = "Flinch",
							Knockback = 6,
							Mitame = "Shuriken",
						},
					},
				},
				-- C6 手裏剣の雨を前へ浴びせ、最後に周りを吹き飛ばす。その場で止まって投げる。投げた手裏剣は武器の手裏剣のモデルで見せる（#49）
				{
					Startup = 0.42,
					Active = 0.6,
					Recovery = 0.28,
					CancelFrom = 1.3,
					Advance = 0,
					InPlace = true,
					Hits = {
						{
							Shape = { Kind = "Line", Length = 34, Width = 3, Speed = 120 },
							Yaw = -30,
							Repeat = 3,
							Interval = 0.1,
							Power = 0.7,
							Reaction = "Flinch",
							Knockback = 8,
							Mitame = "Shuriken",
						},
						{
							Shape = { Kind = "Line", Length = 34, Width = 3, Speed = 120 },
							Yaw = -15,
							Repeat = 3,
							Interval = 0.1,
							Power = 0.7,
							Reaction = "Flinch",
							Knockback = 8,
							Mitame = "Shuriken",
						},
						{
							Shape = { Kind = "Line", Length = 34, Width = 3, Speed = 120 },
							Yaw = 0,
							Repeat = 3,
							Interval = 0.1,
							Power = 0.7,
							Reaction = "Flinch",
							Knockback = 8,
							Mitame = "Shuriken",
						},
						{
							Shape = { Kind = "Line", Length = 34, Width = 3, Speed = 120 },
							Yaw = 15,
							Repeat = 3,
							Interval = 0.1,
							Power = 0.7,
							Reaction = "Flinch",
							Knockback = 8,
							Mitame = "Shuriken",
						},
						{
							Shape = { Kind = "Line", Length = 34, Width = 3, Speed = 120 },
							Yaw = 30,
							Repeat = 3,
							Interval = 0.1,
							Power = 0.7,
							Reaction = "Flinch",
							Knockback = 8,
							Mitame = "Shuriken",
						},
						{
							Shape = { Kind = "Sphere", Radius = 12 },
							Delay = 0.5,
							Power = 3,
							Reaction = "Knockback",
							Knockback = 60,
							Mitame = "Waza",
						},
					},
				},
			},
		},
		-- 刀セット（石舟斎）。判定の奥行きは刃より長く金鬼より短い 10〜13（本人の感想 2026-11-01）。前方の箱と扇で斬る。斬る判定は右手の軌跡と判定の届く所までの弧で見せ（見た目 Kiseki。Kiseki.luau・Furinuki.luau）、
		-- 地面を叩く球は衝撃の輪で見せる（見た目 Shogeki）。モーションは Motions.luau の MeshySources（公開済みのクリップの暫定の表）
		Katana = {
			-- 地上の攻撃（通常攻撃の段とチャージ攻撃）の向きの補正と横の調整（#99 の PM判断 2026-10-23 の仮値）。
			-- 発生の前は段の始めの向きから ±20 度、振り始めてからさらに ±10 度まで 400 度/秒で回し、横の入力で1段に 0.5 スタッドまで動く
			-- 踏み込みが相手を通り越さない（#141）
			Fumikomi = { Tomari = 2, Haba = 1.5 },
			Steer = { TurnBefore = 20, TurnAfter = 10, TurnSpeed = 400, Side = 0.5 },
			Attack = {
				-- 1段目 正面打ち。振りかぶって真っ向を打ち、右足で踏み込む
				{
					Startup = 0.185,
					Active = 0.074,
					Recovery = 0.204,
					CancelFrom = 0.389,
					Advance = 2.2,
					Hits = {
						{
							Shape = { Kind = "Box", Range = 10, Width = 9, Height = 16 },
							Power = 1.25,
							Reaction = "Flinch",
							Oshi = 2,
							Knockback = 8,
							Mitame = "Waza",
						},
					},
				},
				-- 2段目 袈裟斬り。右肩の上へ振りかぶり、左下へ斬り抜ける
				{
					Startup = 0.167,
					Active = 0.074,
					Recovery = 0.204,
					CancelFrom = 0.37,
					Advance = 2.2,
					Hits = {
						{
							Shape = { Kind = "Box", Range = 10, Width = 10 },
							Power = 1.25,
							Reaction = "Flinch",
							Oshi = 2,
							Knockback = 8,
							Mitame = "Waza",
						},
					},
				},
				-- 3段目 胴。左の後ろへ引いた刀を右へ水平に払う
				{
					Startup = 0.167,
					Active = 0.093,
					Recovery = 0.204,
					CancelFrom = 0.389,
					Advance = 1.65,
					Hits = {
						{
							Shape = { Kind = "Sector", Radius = 11, Angle = 140 },
							Power = 1.35,
							Reaction = "Flinch",
							Oshi = 2,
							Knockback = 10,
							Mitame = "Waza",
						},
					},
				},
				-- 4段目 諸手突き。脇へ引いてから体ごと飛び込む
				{
					Startup = 0.204,
					Active = 0.074,
					Recovery = 0.222,
					CancelFrom = 0.426,
					Advance = 3.3,
					Hits = {
						{
							Shape = { Kind = "Box", Range = 13, Width = 4 },
							Power = 1.5,
							Reaction = "Flinch",
							Oshi = 2,
							Knockback = 12,
							Mitame = "Waza",
						},
					},
				},
				-- 5段目 回転斬り
				{
					Startup = 0.167,
					Active = 0.13,
					Recovery = 0.222,
					CancelFrom = 0.463,
					Advance = 1.65,
					Hits = {
						{
							Shape = { Kind = "Sector", Radius = 11, Angle = 360 },
							Power = 1.5,
							Reaction = "Flinch",
							Oshi = 2,
							Knockback = 12,
							Mitame = "Waza",
						},
					},
				},
				-- 6段目 唐竹割り。締めで吹き飛ばす。縦の弧が見えるよう、箱の高さを上げた
				{
					Startup = 0.315,
					Active = 0.093,
					Recovery = 0.463,
					CancelFrom = 0.852,
					Advance = 2.75,
					Hits = {
						{
							Shape = { Kind = "Box", Range = 12, Width = 11, Height = 16 },
							Power = 2.8,
							Reaction = "Knockback",
							Knockback = 45,
							Mitame = "Waza",
						},
					},
				},
			},
			ChargeKogeki = {
				-- C1 脇構えに溜め、飛び込みながら一文字に斬る。判定は斬る弧に合わせた前の扇（#141 の PM判断 2026-11-02。届く距離は前の箱と同じ 13）
				{
					Startup = 0.352,
					Active = 0.093,
					Recovery = 0.417,
					CancelFrom = 0.861,
					Advance = 4.4,
					Hits = {
						{
							Shape = { Kind = "Sector", Radius = 13, Angle = 140 },
							Power = 2.5,
							Reaction = "Knockback",
							Knockback = 45,
							Mitame = "Waza",
						},
					},
				},
				-- C2 斬り上げて打ち上げる
				{
					Startup = 0.34,
					Active = 0.093,
					Recovery = 0.382,
					CancelFrom = 0.815,
					Advance = 2.2,
					AdvanceFrom = 0.219,
					Hits = {
						{
							Shape = { Kind = "Sector", Radius = 11, Angle = 100, Height = 20 },
							Power = 1.9,
							Reaction = "Launch",
							Knockback = 55,
							Mitame = "Waza",
						},
					},
				},
				-- C3 斬り上げてから、右袈裟、左袈裟、面と踏み込みながら打つ（1回ずつ振りかぶるので間を空ける）
				{
					Startup = 0.34,
					Active = 0.611,
					Recovery = 0.252,
					CancelFrom = 1.204,
					Advance = 2.2,
					AdvanceFrom = 0.219,
					Hits = {
						{
							Shape = { Kind = "Box", Range = 10, Width = 9 },
							Power = 1.5,
							Reaction = "Launch",
							Knockback = 45,
							Mitame = "Waza",
						},
						{
							Shape = { Kind = "Box", Range = 11, Width = 10, Height = 18 },
							Delay = 0.185,
							Power = 0.7,
							Reaction = "Launch",
							Knockback = 20,
							Mitame = "Waza",
						},
						{
							Shape = { Kind = "Box", Range = 11, Width = 10, Height = 18 },
							Delay = 0.389,
							Power = 0.7,
							Reaction = "Launch",
							Knockback = 20,
							Mitame = "Waza",
						},
						{
							Shape = { Kind = "Box", Range = 11, Width = 10, Height = 18 },
							Delay = 0.593,
							Power = 0.9,
							Reaction = "Launch",
							Knockback = 30,
							Mitame = "Waza",
						},
					},
				},
				-- C4 回転斬りで周りを吹き飛ばす。その場で溜めて回る
				{
					Startup = 0.44,
					Active = 0.111,
					Recovery = 0.319,
					CancelFrom = 0.87,
					Advance = 0,
					InPlace = true,
					Hits = {
						{
							Shape = { Kind = "Sector", Radius = 13, Angle = 360 },
							Power = 2.5,
							Reaction = "Knockback",
							Knockback = 55,
							Mitame = "Waza",
						},
					},
				},
				-- C5 左手を離し、片手で右へ左へ大きく斬り交わしてから、両手に戻して横へ払う（1回ずつ体を振るので間を空ける）
				{
					Startup = 0.34,
					Active = 0.741,
					Recovery = 0.215,
					CancelFrom = 1.296,
					Advance = 2.2,
					AdvanceFrom = 0.252,
					Hits = {
						{
							Shape = { Kind = "Box", Range = 12, Width = 10 },
							Power = 0.7,
							Reaction = "Flinch",
							Knockback = 5,
							Mitame = "Waza",
						},
						{
							Shape = { Kind = "Box", Range = 12, Width = 10 },
							Delay = 0.12,
							Power = 0.7,
							Reaction = "Flinch",
							Knockback = 5,
							Mitame = "Waza",
						},
						{
							Shape = { Kind = "Box", Range = 12, Width = 10 },
							Delay = 0.241,
							Power = 0.7,
							Reaction = "Flinch",
							Knockback = 5,
							Mitame = "Waza",
						},
						{
							Shape = { Kind = "Box", Range = 12, Width = 10 },
							Delay = 0.361,
							Power = 0.7,
							Reaction = "Flinch",
							Knockback = 5,
							Mitame = "Waza",
						},
						{
							Shape = { Kind = "Box", Range = 12, Width = 10 },
							Delay = 0.482,
							Power = 0.7,
							Reaction = "Flinch",
							Knockback = 5,
							Mitame = "Waza",
						},
						{
							-- 最後の払いは斬る弧に合わせた前の扇（本人の判断 2026-11-02。届く距離は片手の斬りの箱と同じ 12）
							Shape = { Kind = "Sector", Radius = 12, Angle = 140 },
							Delay = 0.695,
							Power = 1.9,
							Reaction = "Knockback",
							Knockback = 45,
							Mitame = "Waza",
						},
					},
				},
				-- C6 大上段から斬り下ろし、衝撃波で周りも吹き飛ばす。斬り下ろしは縦の弧、衝撃波は地面の輪で見せる
				{
					Startup = 0.482,
					Active = 0.185,
					Recovery = 0.556,
					CancelFrom = 1.222,
					Advance = 3.3,
					Hits = {
						{
							Shape = { Kind = "Box", Range = 13, Width = 12, Height = 24 },
							Power = 3.6,
							Reaction = "Knockback",
							Knockback = 65,
							Mitame = "Waza",
						},
						{
							Shape = { Kind = "Sphere", Radius = 13 },
							Delay = 0.093,
							Power = 1.7,
							Reaction = "Knockback",
							Knockback = 50,
							Mitame = "Waza",
						},
					},
				},
			},
		},
		-- 斬馬刀セット（金鬼。#141 の PM判断 2026-11-01 16:07）。とても広い間合いで群れをまとめて払う。発生は刀より少し長く、
		-- 受付は刀より少し後（金鬼の攻撃の速さ 0.96 でさらに約 1.04 倍）。倍率は刀と同じ程度（金鬼は攻撃力が高い）。
		-- 判定は牛刀の切っ先（体から約 9 スタッド）と、その先の弧の届く所に合わせた。
		-- 前進（#141 の PM判断 2026-11-02 13:31）は構えの間は止まり、踏み出す足に合わせて打つ所へ一気に出る（AdvanceFrom）。
		-- 連撃を通した秒あたりの前進が刃と刀と同じくらいになるよう、1歩を 2〜5 スタッドにした。C4 の一周だけその場。遊んで確かめた値ではない。
		-- クリップの足の位置は前の前進で計算してあるので、公開し直すまでは足が地面を少し滑る
		-- 斬る判定は右手の軌跡と判定の届く所までの弧で、地面を叩く球は衝撃の輪で見せる。値は GLB からの見積もりで、画面で詰める
		Zanbato = {
			-- 入力への応答（#141 の PM判断 2026-11-02 13:31「あまり動かなくて攻撃調整がしにくい」。振りかぶりが長いので
			-- 発生の前の向きと横の調整を刃と刀より広げた。遊んで確かめた値ではない）
			Steer = { TurnBefore = 35, TurnAfter = 10, TurnSpeed = 400, Side = 1.5 },
			-- 踏み込みが相手を通り越さない（#141）
			Fumikomi = { Tomari = 2.5, Haba = 1.5 },
			Attack = {
				-- 1段目 右の後ろへ引き絞り、腰から回して左へ大きく払う
				{
					Startup = 0.314,
					Active = 0.078,
					Recovery = 0.267,
					CancelFrom = 0.549,
					Advance = 3,
					AdvanceFrom = 0.188,
					Hits = {
						{
							Shape = { Kind = "Sector", Radius = 13, Angle = 200 },
							Power = 1.4,
							Reaction = "Flinch",
							Oshi = 4,
							Knockback = 10,
							Mitame = "Waza",
						},
					},
				},
				-- 2段目 流れた刃を引き戻し、左から右へ返す
				{
					Startup = 0.235,
					Active = 0.078,
					Recovery = 0.235,
					CancelFrom = 0.455,
					Advance = 3,
					AdvanceFrom = 0.125,
					Hits = {
						{
							Shape = { Kind = "Sector", Radius = 13, Angle = 200 },
							Power = 1.4,
							Reaction = "Flinch",
							Oshi = 4,
							Knockback = 10,
							Mitame = "Waza",
						},
					},
				},
				-- 3段目 頭の上まで担ぎ上げ、地面へ叩きつける
				{
					Startup = 0.314,
					Active = 0.078,
					Recovery = 0.298,
					CancelFrom = 0.58,
					Advance = 3.5,
					AdvanceFrom = 0.204,
					Hits = {
						{
							Shape = { Kind = "Box", Range = 14, Width = 14, Height = 20 },
							Power = 1.7,
							Reaction = "Flinch",
							Oshi = 5,
							Knockback = 14,
							Mitame = "Waza",
						},
					},
				},
				-- 4段目 地面から引き抜き、左下から右上へ大きく払い上げる
				{
					Startup = 0.22,
					Active = 0.094,
					Recovery = 0.251,
					CancelFrom = 0.47,
					Advance = 3.5,
					AdvanceFrom = 0.125,
					Hits = {
						{
							Shape = { Kind = "Sector", Radius = 14, Angle = 220 },
							Power = 1.6,
							Reaction = "Flinch",
							Oshi = 4,
							Knockback = 12,
							Mitame = "Waza",
						},
					},
				},
				-- 5段目 刃の勢いに乗って一周する
				{
					Startup = 0.235,
					Active = 0.141,
					Recovery = 0.251,
					CancelFrom = 0.533,
					Advance = 3,
					AdvanceFrom = 0.125,
					Hits = {
						{
							Shape = { Kind = "Sector", Radius = 14, Angle = 360 },
							Power = 1.6,
							Reaction = "Flinch",
							Oshi = 4,
							Knockback = 12,
							Mitame = "Waza",
						},
					},
				},
				-- 6段目 跳んで右前へ叩き下ろし、着地の衝撃で周りを吹き飛ばす
				{
					Startup = 0.353,
					Active = 0.078,
					Recovery = 0.572,
					CancelFrom = 0.941,
					Advance = 5,
					AdvanceFrom = 0.196,
					Hits = {
						{
							Shape = { Kind = "Box", Range = 14, Width = 14, Height = 20 },
							Power = 2.4,
							Reaction = "Knockback",
							Knockback = 45,
							Mitame = "Waza",
						},
						{
							Shape = { Kind = "Sphere", Radius = 13 },
							Delay = 0.039,
							Power = 0.7,
							Reaction = "Knockback",
							Knockback = 40,
							Mitame = "Waza",
						},
					},
				},
			},
			ChargeKogeki = {
				-- C1 深く引き絞って溜め、踏み込んで前の群れを払い飛ばす
				{
					Startup = 0.408,
					Active = 0.078,
					Recovery = 0.392,
					CancelFrom = 0.878,
					Advance = 4,
					AdvanceFrom = 0.267,
					Hits = {
						{
							Shape = { Kind = "Sector", Radius = 14, Angle = 200 },
							Power = 2.8,
							Reaction = "Knockback",
							Knockback = 50,
							Mitame = "Waza",
						},
					},
				},
				-- C2 屈んで溜め、地面から真上へ斬り上げて打ち上げる
				{
					Startup = 0.36,
					Active = 0.078,
					Recovery = 0.385,
					CancelFrom = 0.823,
					Advance = 2,
					AdvanceFrom = 0.283,
					Hits = {
						{
							Shape = { Kind = "Sector", Radius = 13, Angle = 140, Height = 20 },
							Power = 2.2,
							Reaction = "Launch",
							Knockback = 55,
							Mitame = "Waza",
						},
					},
				},
				-- C3 払って打ち上げ、頭の上へ担ぎ上げて2回叩きつける
				{
					Startup = 0.36,
					Active = 0.47,
					Recovery = 0.236,
					CancelFrom = 1.066,
					Advance = 3,
					AdvanceFrom = 0.293,
					Hits = {
						{
							Shape = { Kind = "Sector", Radius = 13, Angle = 200 },
							Power = 1.7,
							Reaction = "Launch",
							Knockback = 45,
							Mitame = "Waza",
						},
						{
							Shape = { Kind = "Box", Range = 13, Width = 14, Height = 20 },
							Delay = 0.188,
							Repeat = 2,
							Interval = 0.188,
							Power = 0.9,
							Reaction = "Launch",
							Knockback = 20,
							Mitame = "Waza",
						},
					},
				},
				-- C4 大きく捻って溜め、一周して周りを吹き飛ばす
				{
					Startup = 0.42,
					Active = 0.094,
					Recovery = 0.349,
					CancelFrom = 0.862,
					Advance = 0,
					InPlace = true,
					Hits = {
						{
							Shape = { Kind = "Sector", Radius = 15, Angle = 360 },
							Power = 2.5,
							Reaction = "Knockback",
							Knockback = 55,
							Mitame = "Waza",
						},
					},
				},
				-- C5 左右へ重く2回払い、深く引き絞ってから払い飛ばす（1回ごとに刃を引き戻すので間を空ける）
				{
					Startup = 0.36,
					Active = 0.564,
					Recovery = 0.236,
					CancelFrom = 1.16,
					Advance = 4,
					AdvanceFrom = 0.307,
					Hits = {
						{
							Shape = { Kind = "Sector", Radius = 14, Angle = 200 },
							Power = 1.1,
							Reaction = "Flinch",
							Oshi = 2,
							Knockback = 6,
							Mitame = "Waza",
						},
						{
							Shape = { Kind = "Sector", Radius = 14, Angle = 200 },
							Delay = 0.251,
							Power = 1.1,
							Reaction = "Flinch",
							Oshi = 2,
							Knockback = 6,
							Mitame = "Waza",
						},
						{
							Shape = { Kind = "Sector", Radius = 15, Angle = 240 },
							Delay = 0.533,
							Power = 2,
							Reaction = "Knockback",
							Knockback = 50,
							Mitame = "Waza",
						},
					},
				},
				-- C6 ゆっくり担ぎ上げて溜め、渾身の力で地面へ叩きつけ、衝撃で周りも吹き飛ばす
				-- （溜めは 0.549 → 0.39 秒。のけぞりの標準値 0.8 秒の中に、5 段目から通常の速さで余裕を持って届く長さ。2026-12-27 本人「あまりに遅ければかなおに側を調整」「速くしよか」）
				{
					Startup = 0.39,
					Active = 0.157,
					Recovery = 0.549,
					CancelFrom = 1.095,
					Advance = 5,
					AdvanceFrom = 0.278,
					Hits = {
						{
							Shape = { Kind = "Box", Range = 14, Width = 14, Height = 24 },
							Power = 3.6,
							Reaction = "Knockback",
							Knockback = 65,
							Mitame = "Waza",
						},
						{
							Shape = { Kind = "Sphere", Radius = 15 },
							Delay = 0.078,
							Power = 1.8,
							Reaction = "Knockback",
							Knockback = 55,
							Mitame = "Waza",
						},
					},
				},
			},
		},
		-- 毒の武器種（酉花。#141 の PM判断 2026-11-01 16:07）。手裏剣セットと同じ判定の写しに、C4〜C6 の毒を足す（ファイルの終わりで作る）
		Doku = nil :: any,
		-- 巻物（於兎。#596。PM判断 2026-12-22）。開いた紙で広く薙ぎ、転がし、兎を呼ぶ。段の役目は手裏剣・刀・斬馬刀と同じ並び
		-- （6 段目が締め、C1 突き飛ばし・C2 打ち上げ・C3 追い打ち・C4 周り・C5 連撃・C6 大技）で、威力と範囲は 3 つの間に置く。
		-- 骨の動きは Ugoki.luau の SOSA、見た目は WazaMitame 節。遊んで確かめる前の仮の値
		Makimono = {
			Fumikomi = { Tomari = 1.5, Haba = 1 },
			Steer = { TurnBefore = 20, TurnAfter = 10, TurnSpeed = 400, Side = 0.5 },
			Attack = {
				-- 1段目 巻物払い。左の腰から右の上へ、開いた巻物で前を薙ぐ
				{
					Startup = 0.15,
					Active = 0.08,
					Recovery = 0.2,
					CancelFrom = 0.34,
					Advance = 2,
					Hits = {
						{
							Shape = { Kind = "Box", Range = 9, Width = 9 },
							Power = 1.25,
							Reaction = "Flinch",
							Oshi = 1.5,
							Knockback = 8,
							Mitame = "Waza",
						},
					},
				},
				-- 2段目 返し払い。右の上から左の下へ、体を返して薙ぎ戻す
				{
					Startup = 0.14,
					Active = 0.08,
					Recovery = 0.2,
					CancelFrom = 0.33,
					Advance = 1.8,
					Hits = {
						{
							Shape = { Kind = "Box", Range = 9, Width = 9 },
							Power = 1.25,
							Reaction = "Flinch",
							Oshi = 1.5,
							Knockback = 8,
							Mitame = "Waza",
						},
					},
				},
				-- 3段目 両手で巻物を前へ繰り出し、紙の帯を突き通す。細く遠い
				{
					Startup = 0.16,
					Active = 0.08,
					Recovery = 0.22,
					CancelFrom = 0.36,
					Advance = 2.2,
					Hits = {
						{
							Shape = { Kind = "Box", Range = 12, Width = 5 },
							Power = 1.35,
							Reaction = "Flinch",
							Oshi = 1.5,
							Knockback = 8,
							Mitame = "Waza",
						},
					},
				},
				-- 4段目 兎跳びの叩きつけ。小さく跳ね、頭の上から前の地面へ巻物を振り下ろす
				{
					Startup = 0.2,
					Active = 0.08,
					Recovery = 0.24,
					CancelFrom = 0.42,
					Advance = 2.5,
					Hits = {
						{
							Shape = { Kind = "Box", Range = 10, Width = 8 },
							Power = 1.6,
							Reaction = "Flinch",
							Oshi = 1.5,
							Knockback = 10,
							Mitame = "Waza",
						},
					},
				},
				-- 5段目 回し払い。低く回りながら、周りを一回り薙ぐ
				{
					Startup = 0.18,
					Active = 0.13,
					Recovery = 0.22,
					CancelFrom = 0.42,
					Advance = 1.5,
					Hits = {
						{
							Shape = { Kind = "Sector", Radius = 10, Angle = 360 },
							Power = 1.4,
							Reaction = "Flinch",
							Oshi = 1.5,
							Knockback = 10,
							Mitame = "Waza",
						},
					},
				},
				-- 6段目 転がし大巻。担いだ巻物を前へ投げ転がし、群れを轢いて吹き飛ばす。連撃の締め
				{
					Startup = 0.28,
					Active = 0.1,
					Recovery = 0.45,
					CancelFrom = 0.8,
					Advance = 2.4,
					Hits = {
						{
							Shape = { Kind = "Box", Range = 12, Width = 11, Height = 16 },
							Power = 2.8,
							Reaction = "Knockback",
							Knockback = 45,
							Mitame = "Waza",
						},
					},
				},
			},
			ChargeKogeki = {
				-- C1 開き打ち。引き絞った巻物を両手で一気に開き、紙の面で前を突き飛ばす
				{
					Startup = 0.36,
					Active = 0.1,
					Recovery = 0.38,
					CancelFrom = 0.82,
					Advance = 3.5,
					AdvanceFrom = 0.04,
					Hits = {
						{
							Shape = { Kind = "Sector", Radius = 12, Angle = 140 },
							Power = 2.5,
							Reaction = "Knockback",
							Knockback = 45,
							Mitame = "Waza",
						},
					},
				},
				-- C2 掬い上げ。沈んだ所から、巻物を縦に振り上げて打ち上げる
				{
					Startup = 0.34,
					Active = 0.1,
					Recovery = 0.36,
					CancelFrom = 0.8,
					Advance = 2,
					AdvanceFrom = 0.1,
					Hits = {
						{
							Shape = { Kind = "Sector", Radius = 11, Angle = 110, Height = 20 },
							Power = 2,
							Reaction = "Launch",
							Knockback = 55,
							Mitame = "Waza",
						},
					},
				},
				-- C3 前へ掬い上げ、巻物から跳ね出る兎が 3 回、浮いた敵を追い打つ
				{
					Startup = 0.34,
					Active = 0.5,
					Recovery = 0.26,
					CancelFrom = 1.1,
					Advance = 2,
					AdvanceFrom = 0.14,
					Hits = {
						{
							Shape = { Kind = "Box", Range = 9, Width = 9 },
							Power = 1.6,
							Reaction = "Launch",
							Knockback = 45,
							Mitame = "Waza",
						},
						{
							Shape = { Kind = "Box", Range = 11, Width = 10, Height = 18 },
							Delay = 0.14,
							Repeat = 3,
							Interval = 0.12,
							Power = 0.7,
							Reaction = "Launch",
							Knockback = 20,
							Mitame = "Waza",
						},
					},
				},
				-- C4 巻物を頭の上で回し、広げた紙の輪で周りをまとめて弾き飛ばす。その場で回る
				{
					Startup = 0.44,
					Active = 0.1,
					Recovery = 0.32,
					CancelFrom = 0.86,
					Advance = 0,
					InPlace = true,
					Hits = {
						{
							Shape = { Kind = "Sphere", Radius = 13 },
							Power = 2.7,
							Reaction = "Knockback",
							Knockback = 55,
							Mitame = "Waza",
						},
					},
				},
				-- C5 右・左・真ん中へ巻物を続けて転がし、最後に紙を大きく薙いで吹き飛ばす
				{
					Startup = 0.34,
					Active = 0.6,
					Recovery = 0.26,
					CancelFrom = 1.2,
					Advance = 2,
					AdvanceFrom = 0.14,
					Hits = {
						{
							Shape = { Kind = "Line", Length = 24, Width = 6, Speed = 60 },
							Yaw = 18,
							Power = 1.1,
							Reaction = "Flinch",
							Knockback = 6,
							Mitame = "Waza",
						},
						{
							Shape = { Kind = "Line", Length = 24, Width = 6, Speed = 60 },
							Yaw = -18,
							Delay = 0.18,
							Power = 1.1,
							Reaction = "Flinch",
							Knockback = 6,
							Mitame = "Waza",
						},
						{
							Shape = { Kind = "Line", Length = 24, Width = 6, Speed = 60 },
							Delay = 0.36,
							Power = 1.1,
							Reaction = "Flinch",
							Knockback = 6,
							Mitame = "Waza",
						},
						{
							Shape = { Kind = "Sector", Radius = 12, Angle = 140 },
							Delay = 0.55,
							Power = 2,
							Reaction = "Knockback",
							Knockback = 45,
							Mitame = "Waza",
						},
					},
				},
				-- C6 口寄せ・跳ね兎。開いた巻物の陣から大兎を前へ跳ばし、着地の衝撃で周りも吹き飛ばす
				{
					Startup = 0.5,
					Active = 0.18,
					Recovery = 0.55,
					CancelFrom = 1.23,
					Advance = 1.5,
					Hits = {
						{
							Shape = { Kind = "Box", Range = 14, Width = 13, Height = 24 },
							Power = 3.6,
							Reaction = "Knockback",
							Knockback = 65,
							Mitame = "Waza",
						},
						{
							Shape = { Kind = "Sphere", Radius = 13 },
							Delay = 0.08,
							Power = 1.7,
							Reaction = "Knockback",
							Knockback = 50,
							Mitame = "Waza",
						},
					},
				},
			},
		},
		-- 護符（宇迦。#597。PM判断 2026-12-23）。札を投げ、貼り、撒いて、狐火で燃やす。段の役目は巻物と同じ並びで、巻物より細く遠くへ
		-- 届く。骨の動きは Ugoki.luau の SOSA、見た目は WazaMitame 節。遊んで確かめる前の仮の値
		Gofu = {
			Fumikomi = { Tomari = 1.5, Haba = 1 },
			Steer = { TurnBefore = 20, TurnAfter = 10, TurnSpeed = 400, Side = 0.5 },
			Attack = {
				-- 1段目 札打ち。右の頭の横から、手首を返して前へ 1 枚を打ち下ろす。通常攻撃の中で一番遠くまで届く
				{
					Startup = 0.16,
					Active = 0.08,
					Recovery = 0.2,
					CancelFrom = 0.35,
					Advance = 1.8,
					Hits = {
						{
							Shape = { Kind = "Box", Range = 11, Width = 7 },
							Power = 1.2,
							Reaction = "Flinch",
							Oshi = 1.5,
							Knockback = 8,
							Mitame = "Waza",
						},
					},
				},
				-- 2段目 裏札。引いておいた左手の甲で、左の腰から右の上へ 3 枚を撒いて薙ぐ
				{
					Startup = 0.15,
					Active = 0.08,
					Recovery = 0.2,
					CancelFrom = 0.34,
					Advance = 1.6,
					Hits = {
						{
							Shape = { Kind = "Sector", Radius = 10, Angle = 130 },
							Power = 1.2,
							Reaction = "Flinch",
							Oshi = 1.5,
							Knockback = 8,
							Mitame = "Waza",
						},
					},
				},
				-- 3段目 二枚返し。胸の前で交差させた両手を左右へ開いて、2 枚を斜めに切る
				{
					Startup = 0.18,
					Active = 0.08,
					Recovery = 0.22,
					CancelFrom = 0.38,
					Advance = 2,
					Hits = {
						{
							Shape = { Kind = "Box", Range = 10, Width = 12 },
							Power = 1.35,
							Reaction = "Flinch",
							Oshi = 1.5,
							Knockback = 8,
							Mitame = "Waza",
						},
					},
				},
				-- 4段目 伏せ火。片膝をついて前の地面へ札を貼り、火を前へ走らせる。細く遠い
				{
					Startup = 0.22,
					Active = 0.08,
					Recovery = 0.26,
					CancelFrom = 0.45,
					Advance = 2.2,
					Hits = {
						{
							Shape = { Kind = "Box", Range = 13, Width = 6 },
							Power = 1.6,
							Reaction = "Flinch",
							Oshi = 1.5,
							Knockback = 10,
							Mitame = "Waza",
						},
					},
				},
				-- 5段目 狐の輪。跳ね起きて回り、周りへ札を一回り撒く
				{
					Startup = 0.2,
					Active = 0.13,
					Recovery = 0.24,
					CancelFrom = 0.45,
					Advance = 1.4,
					Hits = {
						{
							Shape = { Kind = "Sector", Radius = 10.5, Angle = 360 },
							Power = 1.4,
							Reaction = "Flinch",
							Oshi = 1.5,
							Knockback = 10,
							Mitame = "Waza",
						},
					},
				},
				-- 6段目 焔札の大扇。片手拝みで溜め、右の上から左の下へ大きく払って、前の扇を燃やして吹き飛ばす。連撃の締め
				{
					Startup = 0.3,
					Active = 0.1,
					Recovery = 0.45,
					CancelFrom = 0.82,
					Advance = 2.4,
					Hits = {
						{
							Shape = { Kind = "Sector", Radius = 13, Angle = 130, Height = 16 },
							Power = 2.9,
							Reaction = "Knockback",
							Knockback = 45,
							Mitame = "Waza",
						},
					},
				},
			},
			ChargeKogeki = {
				-- C1 焔札・押し。印を結んで札を 5 枚浮かべ、両の掌を突き出して前の扇へ一斉に放つ
				{
					Startup = 0.36,
					Active = 0.1,
					Recovery = 0.42,
					CancelFrom = 0.86,
					Advance = 3.2,
					Hits = {
						{
							Shape = { Kind = "Sector", Radius = 13, Angle = 110 },
							Power = 2.6,
							Reaction = "Knockback",
							Knockback = 45,
							Mitame = "Waza",
						},
					},
				},
				-- C2 狐火の昇り。低い所から札を振り上げ、前に火の柱を立てて打ち上げる
				{
					Startup = 0.32,
					Active = 0.1,
					Recovery = 0.38,
					CancelFrom = 0.8,
					Advance = 1.6,
					AdvanceFrom = 0.06,
					Hits = {
						{
							Shape = { Kind = "Box", Range = 12, Width = 10, Height = 20 },
							Power = 2.1,
							Reaction = "Launch",
							Knockback = 55,
							Mitame = "Waza",
						},
					},
				},
				-- C3 前へ打ち上げ、地面から跳ね出る狐火が 3 回、浮いた敵を追い打つ
				{
					Startup = 0.32,
					Active = 0.5,
					Recovery = 0.28,
					CancelFrom = 1.1,
					Advance = 2,
					AdvanceFrom = 0.1,
					Hits = {
						{
							Shape = { Kind = "Box", Range = 10, Width = 10 },
							Power = 1.5,
							Reaction = "Launch",
							Knockback = 45,
							Mitame = "Waza",
						},
						{
							Shape = { Kind = "Box", Range = 12, Width = 10, Height = 18 },
							Delay = 0.14,
							Repeat = 3,
							Interval = 0.12,
							Power = 0.7,
							Reaction = "Launch",
							Knockback = 20,
							Mitame = "Waza",
						},
					},
				},
				-- C4 九枚札の陣。両手の札を足もとの左右へ打ち下ろし、周りへ 9 枚と火の輪を広げて弾き飛ばす。その場で動かない
				{
					Startup = 0.42,
					Active = 0.1,
					Recovery = 0.34,
					CancelFrom = 0.86,
					Advance = 0,
					InPlace = true,
					Hits = {
						{
							Shape = { Kind = "Sphere", Radius = 13 },
							Power = 2.5,
							Reaction = "Knockback",
							Knockback = 55,
							Mitame = "Waza",
						},
					},
				},
				-- C5 札の乱れ打ち。右・左・真ん中へ遠くまで札を打ち、最後に両手で大きく払って吹き飛ばす
				{
					Startup = 0.32,
					Active = 0.6,
					Recovery = 0.28,
					CancelFrom = 1.2,
					Advance = 2,
					AdvanceFrom = 0.12,
					Hits = {
						{
							Shape = { Kind = "Line", Length = 26, Width = 6, Speed = 75 },
							Yaw = 16,
							Power = 1.1,
							Reaction = "Flinch",
							Knockback = 6,
							Mitame = "Waza",
						},
						{
							Shape = { Kind = "Line", Length = 26, Width = 6, Speed = 75 },
							Yaw = -16,
							Delay = 0.17,
							Power = 1.1,
							Reaction = "Flinch",
							Knockback = 6,
							Mitame = "Waza",
						},
						{
							Shape = { Kind = "Line", Length = 26, Width = 6, Speed = 75 },
							Delay = 0.34,
							Power = 1.1,
							Reaction = "Flinch",
							Knockback = 6,
							Mitame = "Waza",
						},
						{
							Shape = { Kind = "Sector", Radius = 12, Angle = 140 },
							Delay = 0.55,
							Power = 2.1,
							Reaction = "Knockback",
							Knockback = 45,
							Mitame = "Waza",
						},
					},
				},
				-- C6 狐の大火。片足で伸び上がって溜め、前の地面へ両手を叩きつけて火を 3 筋走らせ、周りも吹き飛ばす
				{
					Startup = 0.47,
					Active = 0.18,
					Recovery = 0.55,
					CancelFrom = 1.2,
					Advance = 1.5,
					Hits = {
						{
							Shape = { Kind = "Box", Range = 15, Width = 14, Height = 24 },
							Power = 3.7,
							Reaction = "Knockback",
							Knockback = 65,
							Mitame = "Waza",
						},
						{
							Shape = { Kind = "Sphere", Radius = 12 },
							Delay = 0.08,
							Power = 1.8,
							Reaction = "Knockback",
							Knockback = 50,
							Mitame = "Waza",
						},
					},
				},
			},
		},
		-- 絵筆（ネム。#600。PM判断 2026-12-23）。1 段ごとに色を替えて（桃・橙・黄・緑・青・紫）描き、描いた生き物が動いて当たる。段の役目は
		-- 巻物と同じ並びで、於兎より軽く速い。骨の動きは Ugoki.luau の SOSA、見た目は WazaMitame 節。遊んで確かめる前の仮の値
		Efude = {
			Fumikomi = { Tomari = 1.5, Haba = 1 },
			Steer = { TurnBefore = 20, TurnAfter = 10, TurnSpeed = 400, Side = 0.5 },
			Attack = {
				-- 1段目 桃の一筆。右の肩の高さから左へ、横に大きく一筆
				{
					Startup = 0.15,
					Active = 0.08,
					Recovery = 0.19,
					CancelFrom = 0.33,
					Advance = 1.8,
					Hits = {
						{
							Shape = { Kind = "Sector", Radius = 9.5, Angle = 140 },
							Power = 1.2,
							Reaction = "Flinch",
							Oshi = 1.5,
							Knockback = 8,
							Mitame = "Waza",
						},
					},
				},
				-- 2段目 橙の返し。左の下から右の上へ、跳ねながら筆を返す
				{
					Startup = 0.14,
					Active = 0.08,
					Recovery = 0.19,
					CancelFrom = 0.32,
					Advance = 1.7,
					Hits = {
						{
							Shape = { Kind = "Sector", Radius = 9.5, Angle = 140 },
							Power = 1.2,
							Reaction = "Flinch",
							Oshi = 1.5,
							Knockback = 8,
							Mitame = "Waza",
						},
					},
				},
				-- 3段目 ピヨチの突進。筆の先で前を指すと、ピヨチが前へ突っ込む。細く遠い
				{
					Startup = 0.16,
					Active = 0.08,
					Recovery = 0.21,
					CancelFrom = 0.36,
					Advance = 2.0,
					Hits = {
						{
							Shape = { Kind = "Box", Range = 13, Width = 6 },
							Power = 1.4,
							Reaction = "Flinch",
							Oshi = 1.5,
							Knockback = 10,
							Mitame = "Waza",
						},
					},
				},
				-- 4段目 緑の描き上げ。低く沈んだ所から頭の上まで縦に描き上げ、若竹が伸びる
				{
					Startup = 0.18,
					Active = 0.08,
					Recovery = 0.22,
					CancelFrom = 0.39,
					Advance = 2.0,
					Hits = {
						{
							Shape = { Kind = "Box", Range = 10, Width = 8, Height = 14 },
							Power = 1.5,
							Reaction = "Flinch",
							Oshi = 1.5,
							Knockback = 10,
							Mitame = "Waza",
						},
					},
				},
				-- 5段目 青い輪。片足でくるりと回って足もとに輪を描き、魚の群れが回る。周り
				{
					Startup = 0.18,
					Active = 0.13,
					Recovery = 0.22,
					CancelFrom = 0.42,
					Advance = 1.4,
					Hits = {
						{
							Shape = { Kind = "Sector", Radius = 10, Angle = 360 },
							Power = 1.35,
							Reaction = "Flinch",
							Oshi = 1.5,
							Knockback = 10,
							Mitame = "Waza",
						},
					},
				},
				-- 6段目 紫の牡丹。跳び上がって大筆を叩き付け、前へ大きな牡丹を咲かせて吹き飛ばす。連撃の締め
				{
					Startup = 0.3,
					Active = 0.1,
					Recovery = 0.43,
					CancelFrom = 0.8,
					Advance = 2.6,
					Hits = {
						{
							Shape = { Kind = "Sector", Radius = 12.5, Angle = 120, Height = 16 },
							Power = 2.8,
							Reaction = "Knockback",
							Knockback = 45,
							Mitame = "Waza",
						},
					},
				},
			},
			ChargeKogeki = {
				-- C1 ウサピの頭突き。目の前に丸を描いて両手で押し、丸から大きくなったウサピが飛び出して突き飛ばす
				{
					Startup = 0.4,
					Active = 0.1,
					Recovery = 0.34,
					CancelFrom = 0.82,
					Advance = 3.2,
					AdvanceFrom = 0.06,
					Hits = {
						{
							Shape = { Kind = "Sector", Radius = 12, Angle = 110 },
							Power = 2.5,
							Reaction = "Knockback",
							Knockback = 45,
							Mitame = "Waza",
						},
					},
				},
				-- C2 鯉の滝登り。低くためて縦に描き上げ、鯉が水から跳ね上がって打ち上げる
				{
					Startup = 0.34,
					Active = 0.1,
					Recovery = 0.36,
					CancelFrom = 0.8,
					Advance = 1.8,
					AdvanceFrom = 0.08,
					Hits = {
						{
							Shape = { Kind = "Box", Range = 11, Width = 10, Height = 20 },
							Power = 2.1,
							Reaction = "Launch",
							Knockback = 55,
							Mitame = "Waza",
						},
					},
				},
				-- C3 横へ長く描いて打ち上げ、描いた線から小鳥の群れが 4 回、前へ飛んで追い打つ
				{
					Startup = 0.34,
					Active = 0.5,
					Recovery = 0.26,
					CancelFrom = 1.08,
					Advance = 2.0,
					AdvanceFrom = 0.12,
					Hits = {
						{
							Shape = { Kind = "Sector", Radius = 10, Angle = 120 },
							Power = 1.5,
							Reaction = "Launch",
							Knockback = 45,
							Mitame = "Waza",
						},
						{
							Shape = { Kind = "Box", Range = 15, Width = 9, Height = 18 },
							Power = 0.55,
							Reaction = "Launch",
							Knockback = 16,
							Delay = 0.14,
							Repeat = 4,
							Interval = 0.1,
							Mitame = "Waza",
						},
					},
				},
				-- C4 牡丹の輪。筆を引いて片足で一回転し、足もとに開いた牡丹の輪で周りを弾き飛ばす。その場で動かない
				{
					Startup = 0.44,
					Active = 0.1,
					Recovery = 0.32,
					CancelFrom = 0.86,
					Advance = 0,
					InPlace = true,
					Hits = {
						{
							Shape = { Kind = "Sphere", Radius = 13 },
							Power = 2.7,
							Reaction = "Knockback",
							Knockback = 55,
							Mitame = "Waza",
						},
					},
				},
				-- C5 落書き。6 色で描きなぐり、ピヨチとウサピが左右から交互に体当たりして、最後の大きな一筆で吹き飛ばす
				{
					Startup = 0.34,
					Active = 0.66,
					Recovery = 0.24,
					CancelFrom = 1.22,
					Advance = 2.2,
					AdvanceFrom = 0.16,
					Hits = {
						{
							Shape = { Kind = "Sector", Radius = 10, Angle = 130 },
							Power = 0.7,
							Reaction = "Flinch",
							Knockback = 5,
							Repeat = 5,
							Interval = 0.11,
							Mitame = "Waza",
						},
						{
							Shape = { Kind = "Sector", Radius = 12, Angle = 140 },
							Power = 2.0,
							Reaction = "Knockback",
							Knockback = 45,
							Delay = 0.62,
							Mitame = "Waza",
						},
					},
				},
				-- C6 虎の屏風。大きく虎を描いて前を指し、虎が前へ跳んで、着いた所から大きく薙ぎ払う
				{
					Startup = 0.5,
					Active = 0.2,
					Recovery = 0.54,
					CancelFrom = 1.22,
					Advance = 1.6,
					Hits = {
						{
							Shape = { Kind = "Box", Range = 16, Width = 13, Height = 24 },
							Power = 3.7,
							Reaction = "Knockback",
							Knockback = 65,
							Mitame = "Waza",
						},
						{
							Shape = { Kind = "Sector", Radius = 15, Angle = 150, Height = 16 },
							Power = 1.7,
							Reaction = "Knockback",
							Knockback = 50,
							Delay = 0.1,
							Mitame = "Waza",
						},
					},
				},
			},
		},
		-- 太極拳（シャオラン。#601。PM判断 2026-12-24）。円で受け流して押し出し、相棒のリーリーが出るたびに大きくなる。間合いは於兎より短く、
		-- 踏み込みで補う。段の役目は巻物と同じ並び。骨の動きは Ugoki.luau の SOSA、見た目は WazaMitame 節。遊んで確かめる前の仮の値
		Taikyoku = {
			Fumikomi = { Tomari = 1.5, Haba = 1 },
			Steer = { TurnBefore = 20, TurnAfter = 10, TurnSpeed = 400, Side = 0.5 },
			Attack = {
				-- 1段目 突き。一歩踏み込んで右の掌で押す
				{
					Startup = 0.15,
					Active = 0.08,
					Recovery = 0.2,
					CancelFrom = 0.34,
					Advance = 2.4,
					Hits = {
						{
							Shape = { Kind = "Box", Range = 8.5, Width = 6 },
							Power = 1.25,
							Reaction = "Flinch",
							Oshi = 1.5,
							Knockback = 8,
							Mitame = "Waza",
						},
					},
				},
				-- 2段目 左の回し蹴り。左脚を左の低い所から右の上へ振り抜く。横に広い
				{
					Startup = 0.15,
					Active = 0.08,
					Recovery = 0.2,
					CancelFrom = 0.33,
					Advance = 1.8,
					Hits = {
						{
							Shape = { Kind = "Sector", Radius = 8.5, Angle = 170 },
							Power = 1.25,
							Reaction = "Flinch",
							Oshi = 1.5,
							Knockback = 8,
							Mitame = "Waza",
						},
					},
				},
				-- 3段目 右の後ろ回し蹴り。背中から回り、右の踵を頭の高さで左から右へ払う。左右に広い
				{
					Startup = 0.17,
					Active = 0.08,
					Recovery = 0.22,
					CancelFrom = 0.37,
					Advance = 2.0,
					Hits = {
						{
							Shape = { Kind = "Sector", Radius = 8.5, Angle = 190 },
							Power = 1.35,
							Reaction = "Flinch",
							Oshi = 1.5,
							Knockback = 10,
							Mitame = "Waza",
						},
					},
				},
				-- 4段目 靠。肩から体ごと当たる。一番踏み込む
				{
					Startup = 0.18,
					Active = 0.1,
					Recovery = 0.24,
					CancelFrom = 0.42,
					Advance = 3.4,
					Hits = {
						{
							Shape = { Kind = "Box", Range = 9, Width = 7 },
							Power = 1.7,
							Reaction = "Flinch",
							Oshi = 1.5,
							Knockback = 12,
							Mitame = "Waza",
						},
					},
				},
				-- 5段目 大円。両手で大きな円を回す。周り
				{
					Startup = 0.19,
					Active = 0.13,
					Recovery = 0.23,
					CancelFrom = 0.44,
					Advance = 1.4,
					Hits = {
						{
							Shape = { Kind = "Sector", Radius = 9, Angle = 360 },
							Power = 1.45,
							Reaction = "Flinch",
							Oshi = 1.5,
							Knockback = 10,
							Mitame = "Waza",
						},
					},
				},
				-- 6段目 双掌。沈んでから両掌を突き出し、太極の紋で吹き飛ばす。連撃の締め
				{
					Startup = 0.32,
					Active = 0.1,
					Recovery = 0.44,
					CancelFrom = 0.82,
					Advance = 2.8,
					Hits = {
						{
							Shape = { Kind = "Sector", Radius = 12, Angle = 110, Height = 14 },
							Power = 2.9,
							Reaction = "Knockback",
							Knockback = 45,
							Mitame = "Waza",
						},
					},
				},
			},
			ChargeKogeki = {
				-- C1 突き飛ばし。肩のリーリーを前へ送り出し、頭突きさせる
				{
					Startup = 0.36,
					Active = 0.1,
					Recovery = 0.38,
					CancelFrom = 0.8,
					Advance = 3.0,
					AdvanceFrom = 0.04,
					Hits = {
						{
							Shape = { Kind = "Sector", Radius = 11, Angle = 110 },
							Power = 2.6,
							Reaction = "Knockback",
							Knockback = 45,
							Mitame = "Waza",
						},
					},
				},
				-- C2 打ち上げ。低く沈んで両手ですくい上げ、下からリーリーが跳ね上がる
				{
					Startup = 0.34,
					Active = 0.08,
					Recovery = 0.38,
					CancelFrom = 0.78,
					Advance = 1.8,
					AdvanceFrom = 0.08,
					Hits = {
						{
							Shape = { Kind = "Box", Range = 10, Width = 10, Height = 20 },
							Power = 2.3,
							Reaction = "Launch",
							Knockback = 55,
							Mitame = "Waza",
						},
					},
				},
				-- C3 追い打ち。円を描いて押し出し、玉になったリーリーが前へ長く転がって続けて当たる
				{
					Startup = 0.36,
					Active = 0.5,
					Recovery = 0.3,
					CancelFrom = 1.1,
					Advance = 2.2,
					AdvanceFrom = 0.06,
					Hits = {
						{
							Shape = {
								Kind = "Line",
								Length = RIRI_KOROGARI.Nagasa,
								Width = RIRI_KOROGARI.Haba,
								Height = 14,
								Speed = RIRI_KOROGARI.Hayasa,
							},
							Power = 1.5,
							Reaction = "Launch",
							Knockback = 45,
							MaeHe = true,
							Mitame = "Waza",
						},
						{
							Shape = {
								Kind = "Line",
								Length = RIRI_KOROGARI.Nagasa,
								Width = RIRI_KOROGARI.Haba,
								Height = 14,
								Speed = RIRI_KOROGARI.Hayasa,
							},
							Power = 0.7,
							Reaction = "Launch",
							Knockback = 16,
							Delay = 0.1,
							Repeat = 3,
							Interval = 0.1,
							MaeHe = true,
							Mitame = "Waza",
						},
					},
				},
				-- C4 周り。リーリーの手を取って一回転し、振り回して全周を吹き飛ばす。その場で動かない
				{
					Startup = 0.44,
					Active = 0.12,
					Recovery = 0.32,
					CancelFrom = 0.86,
					Advance = 0,
					InPlace = true,
					Hits = {
						{
							Shape = { Kind = "Sphere", Radius = 12 },
							Power = 2.6,
							Reaction = "Knockback",
							Knockback = 55,
							Mitame = "Waza",
						},
					},
				},
				-- C5 連撃。掌を連ねて打ち、左右からリーリーが交互に体当たりして、最後に両掌で吹き飛ばす
				{
					Startup = 0.34,
					Active = 0.68,
					Recovery = 0.22,
					CancelFrom = 1.2,
					Advance = 2.4,
					AdvanceFrom = 0.16,
					Hits = {
						{
							Shape = { Kind = "Sector", Radius = 9.5, Angle = 130 },
							Power = 0.75,
							Reaction = "Flinch",
							Knockback = 5,
							Repeat = 5,
							Interval = 0.11,
							Mitame = "Waza",
						},
						{
							Shape = { Kind = "Sector", Radius = 11.5, Angle = 140 },
							Power = 2.1,
							Reaction = "Knockback",
							Knockback = 45,
							Delay = 0.64,
							Mitame = "Waza",
						},
					},
				},
				-- C6 大技。真上へ放り投げて下を指し、大きくなったリーリーが前へ落ちて尻もちをつく
				{
					Startup = 0.49,
					Active = 0.2,
					Recovery = 0.52,
					CancelFrom = 1.17,
					Advance = 1.6,
					Hits = {
						{
							Shape = { Kind = "Box", Range = 17, Width = 14, Height = 24 },
							Power = 3.9,
							Reaction = "Knockback",
							Knockback = 65,
							Mitame = "Waza",
						},
						{
							Shape = { Kind = "Sector", Radius = 15, Angle = 150, Height = 16 },
							Power = 1.8,
							Reaction = "Knockback",
							Knockback = 50,
							Delay = 0.1,
							Mitame = "Waza",
						},
					},
				},
			},
		},
	},

	-- 奥義（Q）と奥義ゲージ。ストック1本で1回発動し、発動中は無敵。本数の計算は OugiGauge.luau にある
	Ougi = {
		PerStock = 100, -- 1本分の量
		MaxStock = 4, -- 本数の上限
		InitialStock = 1, -- 最初に持っている本数
		GainPerHit = 2, -- 奥義以外の攻撃を1体に当てるたびに溜まる量
		GainPerDamageTaken = 0.5,
		-- 奥義の技。攻撃の速さでは伸び縮みさせない。Interrupt で攻撃の硬直にも割り込める
		Timelines = {
			-- 刃の火遁。前方の扇に炎を6回吐き、最後に大きな炎で吹き飛ばす
			Katon = {
				Startup = 0.25,
				Active = 1.15,
				Recovery = 0.3,
				CancelFrom = 1.7,
				Advance = 0,
				Interrupt = true,
				Hits = {
					{
						Shape = { Kind = "Sector", Radius = 16, Angle = 90, Height = 10 },
						Repeat = 6,
						Interval = 0.15,
						Power = 2,
						Reaction = "Flinch",
						Tsuranuku = true,
						Knockback = 5,
						AtariIro = { 255, 165, 55 },
					},
					{
						Shape = { Kind = "Sector", Radius = 18, Angle = 100, Height = 10 },
						Delay = 1,
						Power = 5,
						Reaction = "Knockback",
						Knockback = 60,
						Futtobi = true,
						AtariIro = { 255, 165, 55 },
					},
				},
			},
			-- 酉花の毒手裏剣。周りの12方向へ毒手裏剣を3回撒き、当たった敵を毒にする（毒は Poison 節）。
			-- 近くでは直線が重なるので、1回の撒き（同じ時刻の12本）は1体に1回だけ当てる。
			-- 3回目の撒きは吹き飛ばす（Saigo。無双の最終段。#108 の PM判断 2026-11-04 07:34。強さは 21:04 に C4 と同じ 55 へ）
			PoisonShuriken = {
				Startup = 0.2,
				Active = 0.8,
				Recovery = 0.3,
				CancelFrom = 1.3,
				Advance = 0,
				Interrupt = true,
				HitOnce = true,
				Hits = {
					{
						Shape = { Kind = "Line", Length = 30, Width = 3, Speed = 120 },
						Yaw = 0,
						Repeat = 3,
						Interval = 0.3,
						Power = 1.2,
						Reaction = "Flinch",
						Tsuranuku = true,
						Knockback = 6,
						Saigo = { Reaction = "Knockback", Knockback = 55, Futtobi = true },
						Mitame = "Shuriken",
					},
					{
						Shape = { Kind = "Line", Length = 30, Width = 3, Speed = 120 },
						Yaw = 30,
						Repeat = 3,
						Interval = 0.3,
						Power = 1.2,
						Reaction = "Flinch",
						Tsuranuku = true,
						Knockback = 6,
						Saigo = { Reaction = "Knockback", Knockback = 55, Futtobi = true },
						Mitame = "Shuriken",
					},
					{
						Shape = { Kind = "Line", Length = 30, Width = 3, Speed = 120 },
						Yaw = 60,
						Repeat = 3,
						Interval = 0.3,
						Power = 1.2,
						Reaction = "Flinch",
						Tsuranuku = true,
						Knockback = 6,
						Saigo = { Reaction = "Knockback", Knockback = 55, Futtobi = true },
						Mitame = "Shuriken",
					},
					{
						Shape = { Kind = "Line", Length = 30, Width = 3, Speed = 120 },
						Yaw = 90,
						Repeat = 3,
						Interval = 0.3,
						Power = 1.2,
						Reaction = "Flinch",
						Tsuranuku = true,
						Knockback = 6,
						Saigo = { Reaction = "Knockback", Knockback = 55, Futtobi = true },
						Mitame = "Shuriken",
					},
					{
						Shape = { Kind = "Line", Length = 30, Width = 3, Speed = 120 },
						Yaw = 120,
						Repeat = 3,
						Interval = 0.3,
						Power = 1.2,
						Reaction = "Flinch",
						Tsuranuku = true,
						Knockback = 6,
						Saigo = { Reaction = "Knockback", Knockback = 55, Futtobi = true },
						Mitame = "Shuriken",
					},
					{
						Shape = { Kind = "Line", Length = 30, Width = 3, Speed = 120 },
						Yaw = 150,
						Repeat = 3,
						Interval = 0.3,
						Power = 1.2,
						Reaction = "Flinch",
						Tsuranuku = true,
						Knockback = 6,
						Saigo = { Reaction = "Knockback", Knockback = 55, Futtobi = true },
						Mitame = "Shuriken",
					},
					{
						Shape = { Kind = "Line", Length = 30, Width = 3, Speed = 120 },
						Yaw = 180,
						Repeat = 3,
						Interval = 0.3,
						Power = 1.2,
						Reaction = "Flinch",
						Tsuranuku = true,
						Knockback = 6,
						Saigo = { Reaction = "Knockback", Knockback = 55, Futtobi = true },
						Mitame = "Shuriken",
					},
					{
						Shape = { Kind = "Line", Length = 30, Width = 3, Speed = 120 },
						Yaw = 210,
						Repeat = 3,
						Interval = 0.3,
						Power = 1.2,
						Reaction = "Flinch",
						Tsuranuku = true,
						Knockback = 6,
						Saigo = { Reaction = "Knockback", Knockback = 55, Futtobi = true },
						Mitame = "Shuriken",
					},
					{
						Shape = { Kind = "Line", Length = 30, Width = 3, Speed = 120 },
						Yaw = 240,
						Repeat = 3,
						Interval = 0.3,
						Power = 1.2,
						Reaction = "Flinch",
						Tsuranuku = true,
						Knockback = 6,
						Saigo = { Reaction = "Knockback", Knockback = 55, Futtobi = true },
						Mitame = "Shuriken",
					},
					{
						Shape = { Kind = "Line", Length = 30, Width = 3, Speed = 120 },
						Yaw = 270,
						Repeat = 3,
						Interval = 0.3,
						Power = 1.2,
						Reaction = "Flinch",
						Tsuranuku = true,
						Knockback = 6,
						Saigo = { Reaction = "Knockback", Knockback = 55, Futtobi = true },
						Mitame = "Shuriken",
					},
					{
						Shape = { Kind = "Line", Length = 30, Width = 3, Speed = 120 },
						Yaw = 300,
						Repeat = 3,
						Interval = 0.3,
						Power = 1.2,
						Reaction = "Flinch",
						Tsuranuku = true,
						Knockback = 6,
						Saigo = { Reaction = "Knockback", Knockback = 55, Futtobi = true },
						Mitame = "Shuriken",
					},
					{
						Shape = { Kind = "Line", Length = 30, Width = 3, Speed = 120 },
						Yaw = 330,
						Repeat = 3,
						Interval = 0.3,
						Power = 1.2,
						Reaction = "Flinch",
						Tsuranuku = true,
						Knockback = 6,
						Saigo = { Reaction = "Knockback", Knockback = 55, Futtobi = true },
						Mitame = "Shuriken",
					},
				},
			},
			-- 石舟斎の無刀取り。その場で周りを斬り刻む足もとの半球（#141 #106 の PM判断 2026-11-02 17:53。本人のイメージは「大きめの
			-- 半球状の範囲を、その場で猛烈に斬り刻む」。値は開発の仮の値で、遊んで確かめた値ではない）。見た目の半球の輪郭は判定の半径
			-- そのもの（MutoDoriMitame.luau）。倍率の合計 12 と全体の 1.75 秒は前の円柱の版と同じ（上忍と首領への総ダメージは変えない）。
			-- 半径は前の円柱の 18 より大きい 24（金遁の締めの 26 の少し内）で、下忍は打ち上げの内なら 2 回目（0.33 秒）、外でも 3 回目
			-- （0.55 秒）で倒れる（体力 30・攻撃 13。前は 0.55 秒と 0.69 秒）。
			-- 1つ目は打ち上げ。周りの内側（半径 15）だけを打ち上げる。打ち上げの横の初速は 30 × LaunchDrift = 4.5、空中の連斬の
			-- 浮かせ直し（AirLift 16・AirDrift 3）で 0.11 秒ごとに約 1.03 上がり 0.33 外へ流れるので、最後の一撃の時に打ち上げた敵は
			-- 元の位置から外へ約 3.8、足もとから高さ約 15 に来る。半径 24 の中に残る元の水平の距離は √(24² − 15²) − 3.8 ≒ 14.9 で、
			-- 半径 15 の内（足もとからの距離で測るので水平は 14.7 まで）が収まる。打ち上げをドーム全部に広げると縁の敵は外へ抜けるので、
			-- 外側（半径 15〜24）の敵は打ち上げず、Oshi 0 で押し戻さずに地上でのけぞらせて斬り続ける（Trajectory.spec.luau で確かめる）。
			-- 2つ目は連斬。ドーム全部へ 0.11 秒ごとに当て、判定ごとに弧が走る。3つ目は最後の一撃で、少し間を空けて全部を吹き飛ばす
			MutoDori = {
				Startup = 0.2,
				Active = 1.25,
				Recovery = 0.3,
				CancelFrom = 1.75,
				Advance = 0,
				Interrupt = true,
				Hits = {
					{
						Shape = { Kind = "Hemisphere", Radius = 15 },
						Power = 1.6,
						Reaction = "Launch",
						Knockback = 30,
						Mitame = "Hankyu",
					},
					{
						Shape = { Kind = "Hemisphere", Radius = 24 },
						Delay = 0.13,
						Repeat = 9,
						Interval = 0.11,
						Power = 0.8,
						Reaction = "Flinch",
						Tsuranuku = true,
						Oshi = 0,
						Knockback = 5,
						Mitame = "Hankyu",
					},
					{
						Shape = { Kind = "Hemisphere", Radius = 24 },
						Delay = 1.2,
						Power = 3.2,
						Reaction = "Knockback",
						Knockback = 60,
						Futtobi = true,
						Mitame = "Hankyu",
					},
				},
			},
			-- 金鬼の金遁。長く溜めてから、地面から包丁を突き出す輪を内側から外へ広げて打ち上げ、
			-- 最後の輪（周り全体）を大きな牛刀の大振りにして吹き飛ばす。輪は 0.15 秒おきに 6 スタッドずつ外へ広がる。
			-- 見た目は KintonMitame 節で、この時刻と半径から決める（#107 #141）
			Kinton = {
				Startup = 0.6,
				Active = 0.9,
				Recovery = 0.4,
				CancelFrom = 1.9,
				Advance = 0,
				Interrupt = true,
				Hits = {
					{
						Shape = { Kind = "Ring", Inner = 0, Radius = 6, Height = 10 },
						Power = 3,
						Reaction = "Launch",
						Knockback = 45,
					},
					{
						Shape = { Kind = "Ring", Inner = 6, Radius = 12, Height = 10 },
						Delay = 0.15,
						Power = 3,
						Reaction = "Launch",
						Knockback = 45,
					},
					{
						Shape = { Kind = "Ring", Inner = 12, Radius = 18, Height = 10 },
						Delay = 0.3,
						Power = 3,
						Reaction = "Launch",
						Knockback = 45,
					},
					{
						Shape = { Kind = "Ring", Inner = 18, Radius = 24, Height = 10 },
						Delay = 0.45,
						Power = 3,
						Reaction = "Launch",
						Knockback = 45,
					},
					{
						Shape = { Kind = "Ring", Inner = 0, Radius = 26, Height = 30 },
						Delay = 0.8,
						Power = 4,
						Reaction = "Knockback",
						Knockback = 70,
						Futtobi = true,
					},
				},
			},
			-- 於兎の口寄せ・百兎走（#596。見た目と名前は今の乱舞のまま。PM仮）。両の掌を陣へ叩きつけ、足もとから外へ兎の群れが走り、
			-- 最後に大兎が落ちて吹き飛ばす。輪は兎の走りに合わせて内から外へ順に当たる
			Hyakutoso = {
				Startup = 0.6,
				Active = 1,
				Recovery = 0.4,
				CancelFrom = 2,
				Advance = 0,
				Interrupt = true,
				Hits = {
					{
						Shape = { Kind = "Ring", Inner = 0, Radius = 6, Height = 10 },
						Power = 3.5,
						Reaction = "Launch",
						Knockback = 45,
					},
					{
						Shape = { Kind = "Ring", Inner = 6, Radius = 12, Height = 10 },
						Delay = 0.2,
						Power = 3.5,
						Reaction = "Launch",
						Knockback = 45,
					},
					{
						Shape = { Kind = "Ring", Inner = 12, Radius = 18, Height = 10 },
						Delay = 0.4,
						Power = 3.5,
						Reaction = "Launch",
						Knockback = 45,
					},
					{
						Shape = { Kind = "Ring", Inner = 18, Radius = 24, Height = 10 },
						Delay = 0.6,
						Power = 3.5,
						Reaction = "Launch",
						Knockback = 45,
					},
					{
						Shape = { Kind = "Ring", Inner = 0, Radius = 24, Height = 30 },
						Delay = 0.9,
						Power = 5.5,
						Reaction = "Knockback",
						Knockback = 60,
						Futtobi = true,
					},
				},
			},
			-- 宇迦の九尾の焔（#597。見た目と名前は今の乱舞のまま。PM仮）。印を結んで背に九本の尾を開き、前の扇へ 3 本ずつ 3 回振り下ろす。
			-- 前の 2 回で打ち上げ、締めの火柱で吹き飛ばす。溜めは将より短く、扇は将より広い
			KyubiNoHomura = {
				Startup = 0.95,
				Active = 0.75,
				Recovery = 0.5,
				CancelFrom = 2.2,
				Advance = 0,
				Interrupt = true,
				Hits = {
					{
						Shape = { Kind = "Sector", Radius = 22, Angle = 120, Height = 20 },
						Repeat = 2,
						Interval = 0.32,
						Power = 3,
						Reaction = "Launch",
						Knockback = 40,
					},
					{
						Shape = { Kind = "Sector", Radius = 22, Angle = 120, Height = 30 },
						Delay = 0.68,
						Power = 6,
						Reaction = "Knockback",
						Knockback = 60,
						Futtobi = true,
					},
				},
			},
			-- ネムの動植綵絵（#623。PM判断 2026-12-24）。大筆を横へ薙いで牡丹を前へ咲き進ませ、返す筆で魚と小鳥の群れを放ち、振り下ろして
			-- 鳳凰を奥まで飛ばす。3 回とも前への直線で、近い敵から順に当たる。後ろと真横には当たらない。威力は 1 体が受ける合計を、
			-- 前の円の形（3 つに分かれた輪のどれか 3 ＋ 1.5 ＋ 5.5）と同じ 10 にする
			DoshokuSaie = {
				Startup = 0.7,
				Active = 1.15,
				Recovery = 0.45,
				CancelFrom = 2.3,
				Advance = 0,
				Interrupt = true,
				Hits = {
					{
						Shape = {
							Kind = "Line",
							Length = DOSHOKU.Nagasa,
							Width = DOSHOKU.Haba,
							Height = DOSHOKU.Haba,
							Speed = DOSHOKU.Botan,
						},
						Power = 3,
						Reaction = "Launch",
						Knockback = 36,
						MaeHe = true,
					},
					{
						Shape = {
							Kind = "Line",
							Length = DOSHOKU.Nagasa,
							Width = DOSHOKU.Haba,
							Height = DOSHOKU.Haba,
							Speed = DOSHOKU.Mure,
						},
						Delay = 0.6,
						Power = 1.5,
						Reaction = "Launch",
						Knockback = 30,
						MaeHe = true,
					},
					{
						Shape = {
							Kind = "Line",
							Length = DOSHOKU.Nagasa,
							Width = DOSHOKU.Haba,
							Height = DOSHOKU.Haba,
							Speed = DOSHOKU.Hoo,
						},
						Delay = 1.05,
						Power = 5.5,
						Reaction = "Knockback",
						Knockback = 60,
						Futtobi = true,
						MaeHe = true,
					},
				},
			},
			-- シャオランのリーリーの口寄せ（#601。PM判断 2026-12-24）。6 倍になったリーリーが玉になって大群を轢きながら前へ転がり、そのまま
			-- 跳ね上がって、腹から落ちる。どれも前への直線で、近い敵から順に当たる。後ろと真横には当たらない。1 体が受ける威力の合計は 10
			RiriKuchiyose = {
				Startup = 0.75,
				Active = RIRI_OUGI.Shime + 0.1,
				Recovery = 0.6,
				CancelFrom = 2.55,
				Advance = 0,
				Interrupt = true,
				Hits = {
					{
						Shape = {
							Kind = "Line",
							Length = RIRI_OUGI.Nagasa,
							Width = RIRI_OUGI.Haba,
							Height = RIRI_OUGI.Haba,
							Speed = RIRI_OUGI.Hayasa,
						},
						Power = 2.5,
						Reaction = "Launch",
						Knockback = 36,
						MaeHe = true,
					},
					{
						Shape = {
							Kind = "Line",
							Length = RIRI_OUGI.Nagasa,
							Width = RIRI_OUGI.Haba,
							Height = RIRI_OUGI.Haba,
							Speed = RIRI_OUGI.Hayasa,
						},
						Power = 1.0,
						Reaction = "Launch",
						Knockback = 24,
						Delay = 0.2,
						Repeat = 2,
						Interval = 0.2,
						MaeHe = true,
					},
					{
						Shape = {
							Kind = "Line",
							Length = RIRI_OUGI.Nagasa,
							Width = RIRI_OUGI.Haba,
							Height = RIRI_OUGI.Haba,
							Speed = RIRI_OUGI.Nami,
						},
						Power = 5.5,
						Reaction = "Knockback",
						Knockback = 60,
						Futtobi = true,
						Delay = RIRI_OUGI.Shime,
						MaeHe = true,
					},
				},
			},
		},
	},

	-- プレイヤーの技の見た目（判定の見た目 Waza。#596）。描くのはクライアントの WazaEgaku/KataWaza で、判定には関わらない。
	-- 種類 Kata は敵将の型の描き手（KataEgaku）をそのまま呼ぶ。色は紙と桃色で、将の於兎の技とそろえる
	WazaMitame = {
		Bukishu = {
			Makimono = {
				Iro = { 255, 244, 214 },
				Iro2 = { 255, 150, 190 },
				Attack = {
					{
						{
							Hit = 1,
							Shu = "Fude",
							Men = "Yoko",
							Kara = -62,
							Made = 62,
							Katamuki = 12,
							Takasa = 3.2,
							Hankei = 7.8,
							Haba = 2.2,
							Nobi = 0.1,
							Nokori = 0.16,
						},
					},
					{
						{
							Hit = 1,
							Shu = "Fude",
							Men = "Yoko",
							Kara = 62,
							Made = -62,
							Katamuki = -12,
							Takasa = 3.6,
							Hankei = 7.8,
							Haba = 2.2,
							Nobi = 0.1,
							Nokori = 0.16,
						},
					},
					{
						{
							Hit = 1,
							Shu = "Obi",
							Takasa = 3,
							Hankei = 12,
							Haba = 2.4,
							Senko = 3.6,
							Nobi = 0.09,
							Nokori = 0.18,
						},
					},
					{
						{
							Hit = 1,
							Shu = "Fude",
							Men = "Tate",
							Kara = 105,
							Made = -12,
							Katamuki = 30,
							Takasa = 1.6,
							Hankei = 7.6,
							Haba = 2.6,
							Senko = 5,
							Nobi = 0.1,
							Nokori = 0.2,
						},
					},
					{
						{
							Hit = 1,
							Shu = "Fude",
							Men = "Yoko",
							Kara = -50,
							Made = -410,
							Katamuki = 6,
							Takasa = 2,
							Hankei = 8.6,
							Haba = 2.2,
							Nobi = 0.16,
							Nokori = 0.18,
						},
					},
					{ { Hit = 1, Shu = "Kata", Kata = "OtoKorogashi", Nobi = 0.2, Nokori = 0.3 } },
				},
				ChargeKogeki = {
					{
						{
							Hit = 1,
							Shu = "Fude",
							Men = "Yoko",
							Kara = -66,
							Made = 66,
							Takasa = 3.2,
							Hankei = 10.4,
							Haba = 3.4,
							Nobi = 0.1,
							Nokori = 0.24,
						},
						{
							Hit = 1,
							Shu = "Obi",
							Takasa = 3.2,
							Hankei = 11,
							Haba = 3.6,
							Senko = 6,
							Nobi = 0.08,
							Nokori = 0.2,
						},
					},
					{
						{
							Hit = 1,
							Shu = "Fude",
							Men = "Tate",
							Kara = -12,
							Made = 100,
							Katamuki = 30,
							Takasa = 1.4,
							Hankei = 8.6,
							Haba = 3.2,
							Senko = 5,
							Nobi = 0.13,
							Nokori = 0.26,
						},
					},
					{
						{
							Hit = 1,
							Shu = "Fude",
							Men = "Tate",
							Kara = -10,
							Made = 85,
							Katamuki = 30,
							Takasa = 1.4,
							Hankei = 7.6,
							Haba = 2.6,
							Nobi = 0.11,
							Nokori = 0.2,
						},
						{ Hit = 2, Shu = "Usagi", Hankei = 6, Haba = 6, Kazu = 4, Nobi = 0.1, Nokori = 0.7 },
						{ Hit = 3, Shu = "Usagi", Hankei = 6, Haba = 6, Kazu = 4, Nobi = 0.1, Nokori = 0.7 },
						{ Hit = 4, Shu = "Usagi", Hankei = 6, Haba = 6, Kazu = 6, Senko = 5, Nobi = 0.1, Nokori = 0.7 },
					},
					{
						{
							Hit = 1,
							Shu = "Kami",
							Takasa = 2.4,
							Hankei = 12,
							Haba = 2.6,
							Mae = 2.6,
							Nobi = 0.18,
							Nokori = 0.3,
						},
					},
					{
						{ Hit = 1, Shu = "Kata", Kata = "OtoKorogashi", Yaw = 18, Nobi = 0.3, Nokori = 0.25 },
						{ Hit = 2, Shu = "Kata", Kata = "OtoKorogashi", Yaw = -18, Nobi = 0.3, Nokori = 0.25 },
						{ Hit = 3, Shu = "Kata", Kata = "OtoKorogashi", Nobi = 0.3, Nokori = 0.25 },
						{
							Hit = 4,
							Shu = "Fude",
							Men = "Yoko",
							Kara = 68,
							Made = -68,
							Katamuki = 10,
							Takasa = 3.4,
							Hankei = 10.4,
							Haba = 3.2,
							Senko = 5,
							Nobi = 0.12,
							Nokori = 0.24,
						},
					},
					{
						{
							Hit = 1,
							Shu = "Kata",
							Kata = "OtoHaneUsagi",
							Iro = { 255, 150, 190 },
							Iro2 = { 255, 255, 255 },
							Nobi = 0.2,
							Nokori = 0.35,
						},
						{ Hit = 2, Shu = "Kami", Takasa = 1, Hankei = 12, Haba = 1.8, Nobi = 0.2, Nokori = 0.3 },
					},
				},
				-- 返し 兎跳ね返し。張った紙が真ん中から左右へ開き、前に並んだ兎が跳ね上がる
				GuardCounter = {
					{
						Hit = 1,
						Shu = "Fude",
						Men = "Yoko",
						Kara = 0,
						Made = 68,
						Katamuki = 6,
						Takasa = 2.8,
						Hankei = 7.8,
						Haba = 3.2,
						Hayame = 0.04,
						Nobi = 0.09,
						Nokori = 0.26,
					},
					{
						Hit = 1,
						Shu = "Fude",
						Men = "Yoko",
						Kara = 0,
						Made = -68,
						Katamuki = 6,
						Takasa = 2.8,
						Hankei = 7.8,
						Haba = 3.2,
						Hayame = 0.04,
						Nobi = 0.09,
						Nokori = 0.26,
					},
					{ Hit = 1, Shu = "Usagi", Yaw = -56, Hankei = 6.6, Haba = 0.6, Kazu = 1, Nobi = 0.1, Nokori = 0.7 },
					{ Hit = 1, Shu = "Usagi", Yaw = -28, Hankei = 6.6, Haba = 0.6, Kazu = 1, Nobi = 0.1, Nokori = 0.7 },
					{ Hit = 1, Shu = "Usagi", Senko = 4, Hankei = 6.6, Haba = 0.6, Kazu = 1, Nobi = 0.1, Nokori = 0.7 },
					{ Hit = 1, Shu = "Usagi", Yaw = 28, Hankei = 6.6, Haba = 0.6, Kazu = 1, Nobi = 0.1, Nokori = 0.7 },
					{ Hit = 1, Shu = "Usagi", Yaw = 56, Hankei = 6.6, Haba = 0.6, Kazu = 1, Nobi = 0.1, Nokori = 0.7 },
				},
			},
			-- 護符（宇迦。#597）。紙の白から狐火の橙へ。飛ぶ札・貼った札の火は将の宇迦の描き手を呼ぶ。縦の筆の傾き（Katamuki の 28）は、
			-- 真後ろのカメラで柱に見えないための仮の値（#609）
			Gofu = {
				Iro = { 255, 244, 222 },
				Iro2 = { 255, 138, 36 },
				Attack = {
					-- 札打ち
					{
						{
							Hit = 1,
							Shu = "Fude",
							Men = "Yoko",
							Kara = 36,
							Made = -35,
							Katamuki = -26,
							Takasa = 3.6,
							Hankei = 6,
							Haba = 1.6,
							Nobi = 0.09,
							Nokori = 0.14,
						},
						{
							Hit = 1,
							Shu = "Kata",
							Kata = "UkaFuda",
							Hankei = 11,
							Iro = { 255, 244, 222 },
							Iro2 = { 236, 70, 34 },
							Nobi = 0.18,
							Nokori = 0.12,
						},
					},
					-- 裏札
					{
						{
							Hit = 1,
							Shu = "Fude",
							Men = "Yoko",
							Kara = -62,
							Made = 62,
							Katamuki = 16,
							Takasa = 3.4,
							Hankei = 7.8,
							Haba = 2,
							Nobi = 0.1,
							Nokori = 0.16,
						},
						{
							Hit = 1,
							Shu = "Fuda",
							Kazu = 3,
							Kara = -40,
							Made = 40,
							Takasa = 3.6,
							Hankei = 9.6,
							Nobi = 0.13,
							Nokori = 0.12,
						},
					},
					-- 二枚返し
					{
						{
							Hit = 1,
							Shu = "Fude",
							Men = "Yoko",
							Kara = -18,
							Made = 56,
							Katamuki = 22,
							Takasa = 3.4,
							Hankei = 7.2,
							Haba = 1.9,
							Nobi = 0.09,
							Nokori = 0.16,
						},
						{
							Hit = 1,
							Shu = "Fude",
							Men = "Yoko",
							Kara = 18,
							Made = -56,
							Katamuki = -18,
							Takasa = 3,
							Hankei = 7.2,
							Haba = 1.9,
							Nobi = 0.09,
							Nokori = 0.16,
						},
						{
							Hit = 1,
							Shu = "Kata",
							Kata = "UkaNimai",
							Yaw = 16,
							Hankei = 10,
							Iro = { 255, 244, 222 },
							Iro2 = { 236, 70, 34 },
							Nobi = 0.17,
							Nokori = 0.12,
						},
						{
							Hit = 1,
							Shu = "Kata",
							Kata = "UkaNimai",
							Yaw = -16,
							Hankei = 10,
							Iro = { 255, 244, 222 },
							Iro2 = { 236, 70, 34 },
							Nobi = 0.17,
							Nokori = 0.12,
						},
					},
					-- 伏せ火
					{
						{
							Hit = 1,
							Shu = "Fude",
							Men = "Tate",
							Kara = 100,
							Made = -8,
							Katamuki = 30,
							Takasa = 1.6,
							Hankei = 6,
							Haba = 1.8,
							Nobi = 0.09,
							Nokori = 0.16,
						},
						{
							Hit = 1,
							Shu = "Kata",
							Kata = "UkaKitsunebi",
							Kazu = 4,
							Hankei = 13,
							Iro = { 255, 138, 36 },
							Iro2 = { 255, 244, 222 },
							Nobi = 0.14,
							Nokori = 0.22,
						},
					},
					-- 狐の輪
					{
						{
							Hit = 1,
							Shu = "Fude",
							Men = "Yoko",
							Kara = -40,
							Made = -400,
							Katamuki = 5,
							Takasa = 2.4,
							Hankei = 8.2,
							Haba = 1.8,
							Nobi = 0.16,
							Nokori = 0.16,
						},
						{
							Hit = 1,
							Shu = "Fuda",
							Kazu = 8,
							Kara = 0,
							Made = -360,
							Takasa = 3.4,
							Hankei = 10,
							Nobi = 0.15,
							Nokori = 0.14,
						},
					},
					-- 焔札の大扇
					{
						{
							Hit = 1,
							Shu = "Fude",
							Men = "Yoko",
							Kara = 64,
							Made = -64,
							Katamuki = -20,
							Takasa = 3.6,
							Hankei = 10.4,
							Haba = 3.4,
							Senko = 5,
							Nobi = 0.11,
							Nokori = 0.24,
						},
						{
							Hit = 1,
							Shu = "Honoo",
							Kazu = 16,
							Kara = 56,
							Made = -56,
							Hankei = 11.6,
							Haba = 3.2,
							Nobi = 0.16,
							Nokori = 0.5,
						},
					},
				},
				ChargeKogeki = {
					-- C1 焔札・押し
					{
						{
							Hit = 1,
							Shu = "Kata",
							Kata = "UkaHomuraOgi",
							Kazu = 5,
							Hankei = 13,
							Iro = { 255, 138, 36 },
							Iro2 = { 255, 244, 222 },
							Nobi = 0.16,
							Nokori = 0.34,
						},
					},
					-- C2 狐火の昇り
					{
						{
							Hit = 1,
							Shu = "Fude",
							Men = "Tate",
							Kara = -12,
							Made = 100,
							Katamuki = 30,
							Takasa = 1.4,
							Hankei = 8.4,
							Haba = 3,
							Senko = 5,
							Nobi = 0.13,
							Nokori = 0.26,
						},
						{
							Hit = 1,
							Shu = "Honoo",
							Kazu = 10,
							Kara = -28,
							Made = 28,
							Hankei = 10.4,
							Haba = 4.4,
							Nobi = 0.12,
							Nokori = 0.6,
						},
					},
					-- C3 追い狐火
					{
						{
							Hit = 1,
							Shu = "Fude",
							Men = "Tate",
							Kara = -10,
							Made = 85,
							Katamuki = 30,
							Takasa = 1.4,
							Hankei = 7.4,
							Haba = 2.4,
							Nobi = 0.11,
							Nokori = 0.2,
						},
						{ Hit = 2, Shu = "Kitsune", Kazu = 4, Hankei = 6, Haba = 6, Nobi = 0.1, Nokori = 0.7 },
						{ Hit = 3, Shu = "Kitsune", Kazu = 4, Hankei = 6, Haba = 6, Nobi = 0.1, Nokori = 0.7 },
						{
							Hit = 4,
							Shu = "Kitsune",
							Kazu = 6,
							Hankei = 6,
							Haba = 6,
							Senko = 5,
							Nobi = 0.1,
							Nokori = 0.7,
						},
					},
					-- C4 九枚札の陣
					{
						{
							Hit = 1,
							Shu = "Kami",
							Takasa = 2,
							Hankei = 12,
							Haba = 2.2,
							Mae = 2.4,
							Nobi = 0.18,
							Nokori = 0.26,
						},
						{
							Hit = 1,
							Shu = "Fuda",
							Kazu = 9,
							Kara = 0,
							Made = 360,
							Takasa = 2.8,
							Hankei = 11.6,
							Nobi = 0.16,
							Nokori = 0.16,
						},
						{
							Hit = 1,
							Shu = "Honoo",
							Kazu = 14,
							Kara = 0,
							Made = 360,
							Hankei = 11.6,
							Haba = 2.8,
							Nobi = 0.18,
							Nokori = 0.5,
						},
					},
					-- C5 札の乱れ打ち
					{
						{
							Hit = 1,
							Shu = "Kata",
							Kata = "UkaNimai",
							Iro = { 255, 244, 222 },
							Iro2 = { 236, 70, 34 },
							Nobi = 0.35,
							Nokori = 0.14,
						},
						{
							Hit = 2,
							Shu = "Kata",
							Kata = "UkaNimai",
							Iro = { 255, 244, 222 },
							Iro2 = { 236, 70, 34 },
							Nobi = 0.35,
							Nokori = 0.14,
						},
						{
							Hit = 3,
							Shu = "Kata",
							Kata = "UkaNimai",
							Iro = { 255, 244, 222 },
							Iro2 = { 236, 70, 34 },
							Nobi = 0.35,
							Nokori = 0.14,
						},
						{
							Hit = 4,
							Shu = "Fude",
							Men = "Yoko",
							Kara = -68,
							Made = 68,
							Katamuki = -8,
							Takasa = 3.4,
							Hankei = 9.8,
							Haba = 3,
							Senko = 5,
							Nobi = 0.12,
							Nokori = 0.24,
						},
						{
							Hit = 4,
							Shu = "Fuda",
							Kazu = 5,
							Kara = -56,
							Made = 56,
							Takasa = 3.6,
							Hankei = 11.4,
							Nobi = 0.15,
							Nokori = 0.16,
						},
					},
					-- C6 狐の大火
					{
						{
							Hit = 1,
							Shu = "Kata",
							Kata = "UkaKitsunebi",
							Kazu = 4,
							Yaw = -22,
							Hankei = 14.6,
							Iro = { 255, 138, 36 },
							Iro2 = { 255, 244, 222 },
							Nobi = 0.16,
							Nokori = 0.36,
						},
						{
							Hit = 1,
							Shu = "Kata",
							Kata = "UkaKitsunebi",
							Kazu = 4,
							Hankei = 14.6,
							Iro = { 255, 138, 36 },
							Iro2 = { 255, 244, 222 },
							Nobi = 0.16,
							Nokori = 0.36,
						},
						{
							Hit = 1,
							Shu = "Kata",
							Kata = "UkaKitsunebi",
							Kazu = 4,
							Yaw = 22,
							Hankei = 14.6,
							Iro = { 255, 138, 36 },
							Iro2 = { 255, 244, 222 },
							Nobi = 0.16,
							Nokori = 0.36,
						},
						{
							Hit = 1,
							Shu = "Kitsune",
							Kazu = 5,
							Hankei = 8,
							Haba = 7,
							Senko = 6,
							Nobi = 0.1,
							Nokori = 0.75,
						},
						{
							Hit = 2,
							Shu = "Honoo",
							Kazu = 14,
							Kara = 0,
							Made = 360,
							Hankei = 10.8,
							Haba = 3,
							Nobi = 0.16,
							Nokori = 0.5,
						},
					},
				},
				-- 返し 狐の尾。裏返した札から、火の尾が左から右へ 6 本開き、左右から狐火が跳ねる
				GuardCounter = {
					{
						Hit = 1,
						Shu = "Obi",
						Iro = { 255, 138, 36 },
						Iro2 = { 255, 244, 222 },
						Yaw = -64,
						Zenpo = 1.6,
						Ue = 6,
						Takasa = 2.4,
						Hankei = 8,
						Haba = 2.4,
						Hayame = 0.06,
						Nobi = 0.11,
						Nokori = 0.3,
					},
					{
						Hit = 1,
						Shu = "Obi",
						Iro = { 255, 138, 36 },
						Iro2 = { 255, 244, 222 },
						Yaw = -40,
						Zenpo = 1.6,
						Ue = 18,
						Takasa = 2.4,
						Hankei = 8,
						Haba = 2.4,
						Hayame = 0.048,
						Nobi = 0.11,
						Nokori = 0.3,
					},
					{
						Hit = 1,
						Shu = "Obi",
						Iro = { 255, 138, 36 },
						Iro2 = { 255, 244, 222 },
						Yaw = -15,
						Zenpo = 1.6,
						Ue = 28,
						Takasa = 2.4,
						Hankei = 8,
						Haba = 2.4,
						Hayame = 0.036,
						Nobi = 0.11,
						Nokori = 0.3,
					},
					{
						Hit = 1,
						Shu = "Obi",
						Iro = { 255, 138, 36 },
						Iro2 = { 255, 244, 222 },
						Yaw = 15,
						Zenpo = 1.6,
						Ue = 28,
						Takasa = 2.4,
						Hankei = 8,
						Haba = 2.4,
						Hayame = 0.024,
						Nobi = 0.11,
						Nokori = 0.3,
					},
					{
						Hit = 1,
						Shu = "Obi",
						Iro = { 255, 138, 36 },
						Iro2 = { 255, 244, 222 },
						Yaw = 40,
						Zenpo = 1.6,
						Ue = 18,
						Takasa = 2.4,
						Hankei = 8,
						Haba = 2.4,
						Hayame = 0.012,
						Nobi = 0.11,
						Nokori = 0.3,
					},
					{
						Hit = 1,
						Shu = "Obi",
						Iro = { 255, 138, 36 },
						Iro2 = { 255, 244, 222 },
						Yaw = 64,
						Zenpo = 1.6,
						Ue = 6,
						Takasa = 2.4,
						Hankei = 8,
						Haba = 2.4,
						Hayame = 0.0,
						Nobi = 0.11,
						Nokori = 0.3,
					},
					{
						Hit = 1,
						Shu = "Kitsune",
						Yaw = -46,
						Kazu = 2,
						Hankei = 6.4,
						Haba = 2.4,
						Nobi = 0.1,
						Nokori = 0.6,
					},
					{
						Hit = 1,
						Shu = "Kitsune",
						Yaw = 46,
						Kazu = 2,
						Hankei = 6.4,
						Haba = 2.4,
						Nobi = 0.1,
						Nokori = 0.6,
					},
				},
			},
			-- 絵筆（ネム。#600。PM判断 2026-12-23 の表）。段ごとに筆の色が替わり（桃・橙・黄・緑・青・紫）、描いた生き物が動いて当たる
			Efude = {
				Iro = EFUDE.Momo.Usu,
				Iro2 = EFUDE.Murasaki.Koi,
				Attack = {
					-- 桃の一筆
					{
						{
							Hit = 1,
							Shu = "Fude",
							Iro = EFUDE.Momo.Usu,
							Iro2 = EFUDE.Momo.Koi,
							Men = "Yoko",
							Kara = 64,
							Made = -64,
							Katamuki = -8,
							Takasa = 3.4,
							Hankei = 7.8,
							Haba = 2.6,
							Nobi = 0.1,
							Nokori = 0.16,
						},
					},
					-- 橙の返し
					{
						{
							Hit = 1,
							Shu = "Fude",
							Iro = EFUDE.Daidai.Usu,
							Iro2 = EFUDE.Daidai.Koi,
							Men = "Yoko",
							Kara = -64,
							Made = 64,
							Katamuki = 18,
							Takasa = 3.4,
							Hankei = 7.8,
							Haba = 2.6,
							Nobi = 0.1,
							Nokori = 0.16,
						},
					},
					-- 黄の筋とピヨチの突進
					{
						{
							Hit = 1,
							Shu = "Obi",
							Iro = EFUDE.Ki.Usu,
							Iro2 = EFUDE.Ki.Koi,
							Takasa = 4,
							Hankei = 12.5,
							Haba = 2.4,
							Senko = 3.2,
							Nobi = 0.09,
							Nokori = 0.16,
						},
						{
							Hit = 1,
							Shu = "Obi",
							Iro = EFUDE.Ki.Usu,
							Iro2 = EFUDE.Ki.Koi,
							Takasa = 3.2,
							Yaw = -11,
							Hankei = 11,
							Haba = 1.1,
							Nobi = 0.1,
							Nokori = 0.14,
						},
						{
							Hit = 1,
							Shu = "Obi",
							Iro = EFUDE.Ki.Usu,
							Iro2 = EFUDE.Ki.Koi,
							Takasa = 3.2,
							Yaw = 11,
							Hankei = 11,
							Haba = 1.1,
							Nobi = 0.1,
							Nokori = 0.14,
						},
						{
							Hit = 1,
							Shu = "Ikimono",
							Iro = EFUDE.Ki.Usu,
							Iro2 = EFUDE.Ki.Koi,
							E = "Piyochi",
							Ugoki = "Tobu",
							Takasa = 4.2,
							Hankei = 12,
							Haba = 2.6,
							Agari = 0.6,
							Nobi = 0.12,
							Nokori = 0.1,
						},
					},
					-- 緑の描き上げと、伸びる若竹
					{
						{
							Hit = 1,
							Shu = "Fude",
							Iro = EFUDE.Midori.Usu,
							Iro2 = EFUDE.Midori.Koi,
							Men = "Tate",
							Kara = -12,
							Made = 105,
							Katamuki = 28,
							Takasa = 1.6,
							Hankei = 7.6,
							Haba = 2.8,
							Nobi = 0.1,
							Nokori = 0.18,
						},
						{
							Hit = 1,
							Shu = "Obi",
							Iro = EFUDE.Midori.Usu,
							Iro2 = EFUDE.Midori.Koi,
							Takasa = 0.2,
							Zenpo = 6,
							Ue = 80,
							Yaw = -24,
							Hankei = 13,
							Haba = 1.5,
							Fushi = 4,
							Nobi = 0.14,
							Nokori = 0.18,
						},
						{
							Hit = 1,
							Shu = "Obi",
							Iro = EFUDE.Midori.Usu,
							Iro2 = EFUDE.Midori.Koi,
							Takasa = 0.2,
							Zenpo = 7.5,
							Ue = 86,
							Yaw = 0,
							Hankei = 16,
							Haba = 1.5,
							Fushi = 4,
							Nobi = 0.14,
							Nokori = 0.18,
						},
						{
							Hit = 1,
							Shu = "Obi",
							Iro = EFUDE.Midori.Usu,
							Iro2 = EFUDE.Midori.Koi,
							Takasa = 0.2,
							Zenpo = 6,
							Ue = 80,
							Yaw = 24,
							Hankei = 13,
							Haba = 1.5,
							Fushi = 4,
							Nobi = 0.14,
							Nokori = 0.18,
						},
					},
					-- 青い輪の上を魚の群れが回る
					{
						{
							Hit = 1,
							Shu = "Kami",
							Iro = EFUDE.Ao.Usu,
							Iro2 = EFUDE.Ao.Koi,
							Takasa = 0.8,
							Hankei = 9.6,
							Haba = 2.6,
							Nobi = 0.16,
							Nokori = 0.18,
						},
						{
							Hit = 1,
							Shu = "Ikimono",
							Iro = EFUDE.Ao.Usu,
							Iro2 = EFUDE.Ao.Koi,
							E = "Sakana",
							Ugoki = "Mawaru",
							Kara = 40,
							Made = -120,
							Takasa = 2,
							Hankei = 8,
							Haba = 3,
							Kazu = 6,
							Nobi = 0.18,
							Nokori = 0.18,
						},
					},
					-- 紫の牡丹と 6 色のしぶき
					{
						{
							Hit = 1,
							Shu = "Fude",
							Iro = EFUDE.Murasaki.Usu,
							Iro2 = EFUDE.Murasaki.Koi,
							Men = "Tate",
							Kara = 110,
							Made = -10,
							Katamuki = 30,
							Takasa = 2,
							Hankei = 7.4,
							Haba = 3,
							Nobi = 0.08,
							Nokori = 0.16,
						},
						{
							Hit = 1,
							Shu = "Ikimono",
							Iro = EFUDE.Murasaki.Usu,
							Iro2 = EFUDE.Murasaki.Koi,
							E = "Botan",
							Ugoki = "Saku",
							Takasa = 3.6,
							Hankei = 7.5,
							Haba = 9.5,
							Niji = EFUDE_NIJI,
							Nobi = 0.12,
							Nokori = 0.24,
						},
						{
							Hit = 1,
							Shu = "Kami",
							Iro = EFUDE.Murasaki.Usu,
							Iro2 = EFUDE.Murasaki.Koi,
							Takasa = 0.5,
							Hankei = 11,
							Haba = 2.4,
							Nobi = 0.16,
							Nokori = 0.16,
						},
					},
				},
				ChargeKogeki = {
					-- C1 桃の丸を描き、丸から大きくなったウサピが飛び出す
					{
						{
							Hit = 1,
							Shu = "Fude",
							Iro = EFUDE.Momo.Usu,
							Iro2 = EFUDE.Momo.Koi,
							Men = "Mae",
							Kara = 20,
							Made = 380,
							Zenpo = 3,
							Takasa = 3.2,
							Hankei = 2.3,
							Haba = 1.1,
							Hayame = 0.29,
							Nobi = 0.15,
							Nokori = 0.16,
						},
						{
							Hit = 1,
							Shu = "Ikimono",
							Iro = EFUDE.Momo.Usu,
							Iro2 = EFUDE.Momo.Koi,
							E = "Usapi",
							Ugoki = "Tobu",
							Takasa = 2.6,
							Hankei = 10,
							Haba = 6.5,
							Nobi = 0.12,
							Nokori = 0.14,
						},
						{
							Hit = 1,
							Shu = "Fude",
							Iro = EFUDE.Momo.Usu,
							Iro2 = EFUDE.Momo.Koi,
							Men = "Mae",
							Kara = 20,
							Made = 380,
							Zenpo = 8,
							Takasa = 3.6,
							Hankei = 4,
							Haba = 1.5,
							Nobi = 0.1,
							Nokori = 0.16,
						},
					},
					-- C2 青い水を割って鯉が跳ね上がる
					{
						{
							Hit = 1,
							Shu = "Fude",
							Iro = EFUDE.Ao.Usu,
							Iro2 = EFUDE.Ao.Koi,
							Men = "Tate",
							Kara = -20,
							Made = 100,
							Katamuki = -24,
							Takasa = 1.6,
							Hankei = 7.4,
							Haba = 2.8,
							Nobi = 0.1,
							Nokori = 0.18,
						},
						{
							Hit = 1,
							Shu = "Obi",
							Iro = EFUDE.Ao.Usu,
							Iro2 = EFUDE.Ao.Koi,
							Takasa = 0.2,
							Zenpo = 5.5,
							Ue = 72,
							Yaw = -26,
							Hankei = 12,
							Haba = 1.6,
							Nobi = 0.12,
							Nokori = 0.18,
						},
						{
							Hit = 1,
							Shu = "Obi",
							Iro = EFUDE.Ao.Usu,
							Iro2 = EFUDE.Ao.Koi,
							Takasa = 0.2,
							Zenpo = 5.5,
							Ue = 72,
							Yaw = 26,
							Hankei = 12,
							Haba = 1.6,
							Nobi = 0.12,
							Nokori = 0.18,
						},
						{
							Hit = 1,
							Shu = "Ikimono",
							Iro = EFUDE.Ao.Usu,
							Iro2 = EFUDE.Ao.Koi,
							E = "Koi",
							Ugoki = "Noboru",
							Zenpo = 5.5,
							Takasa = 1,
							Hankei = 7.5,
							Haba = 7.5,
							Agari = 8.5,
							Kaku = 20,
							Nobi = 0.26,
							Nokori = 0.16,
						},
					},
					-- C3 緑の長い線から、小鳥の群れが 4 回飛び立つ
					{
						{
							Hit = 1,
							Shu = "Fude",
							Iro = EFUDE.Midori.Usu,
							Iro2 = EFUDE.Midori.Koi,
							Men = "Yoko",
							Kara = 72,
							Made = -72,
							Katamuki = 16,
							Takasa = 3.2,
							Hankei = 8.4,
							Haba = 2.8,
							Nobi = 0.1,
							Nokori = 0.16,
						},
						{
							Hit = 2,
							Shu = "Ikimono",
							Iro = EFUDE.Midori.Usu,
							Iro2 = EFUDE.Midori.Koi,
							E = "Kotori",
							Ugoki = "Tobu",
							Kara = -16,
							Made = 16,
							Zenpo = 2.5,
							Takasa = 3.6,
							Hankei = 14.5,
							Haba = 2.7,
							Agari = 1.4,
							Kazu = 3,
							Nobi = 0.2,
							Nokori = 0.1,
						},
						{
							Hit = 3,
							Shu = "Ikimono",
							Iro = EFUDE.Midori.Usu,
							Iro2 = EFUDE.Midori.Koi,
							E = "Kotori",
							Ugoki = "Tobu",
							Kara = -11,
							Made = 21,
							Zenpo = 2.5,
							Takasa = 5,
							Hankei = 14.5,
							Haba = 2.7,
							Agari = 1.4,
							Kazu = 3,
							Nobi = 0.2,
							Nokori = 0.1,
						},
						{
							Hit = 4,
							Shu = "Ikimono",
							Iro = EFUDE.Midori.Usu,
							Iro2 = EFUDE.Midori.Koi,
							E = "Kotori",
							Ugoki = "Tobu",
							Kara = -21,
							Made = 11,
							Zenpo = 2.5,
							Takasa = 4,
							Hankei = 14.5,
							Haba = 2.7,
							Agari = 1.4,
							Kazu = 3,
							Nobi = 0.2,
							Nokori = 0.1,
						},
						{
							Hit = 5,
							Shu = "Ikimono",
							Iro = EFUDE.Midori.Usu,
							Iro2 = EFUDE.Midori.Koi,
							E = "Kotori",
							Ugoki = "Tobu",
							Kara = -16,
							Made = 16,
							Zenpo = 2.5,
							Takasa = 5.4,
							Hankei = 14.5,
							Haba = 2.7,
							Agari = 1.4,
							Kazu = 3,
							Nobi = 0.2,
							Nokori = 0.1,
						},
					},
					-- C4 足もとに牡丹の輪が開く
					{
						{
							Hit = 1,
							Shu = "Kami",
							Iro = EFUDE.Momo.Usu,
							Iro2 = EFUDE.Murasaki.Koi,
							Takasa = 0.6,
							Hankei = 12.4,
							Haba = 3.2,
							Nobi = 0.16,
							Nokori = 0.2,
						},
						{
							Hit = 1,
							Shu = "Ikimono",
							Iro = EFUDE.Murasaki.Usu,
							Iro2 = EFUDE.Murasaki.Koi,
							E = "Botan",
							Ugoki = "Saku",
							Kara = 0,
							Made = 360,
							Takasa = 1.9,
							Hankei = 8.6,
							Haba = 5.2,
							Kazu = 8,
							Niji = EFUDE_NIJI,
							Nobi = 0.14,
							Nokori = 0.24,
						},
					},
					-- C5 6 色の乱れ描きと、ピヨチとウサピの体当たり
					{
						{
							Hit = 1,
							Shu = "Fude",
							Iro = EFUDE.Momo.Usu,
							Iro2 = EFUDE.Momo.Koi,
							Men = "Yoko",
							Kara = 56,
							Made = -56,
							Katamuki = -26,
							Takasa = 3.2,
							Hankei = 7.8,
							Haba = 2.4,
							Nobi = 0.07,
							Nokori = 0.15,
						},
						{
							Hit = 2,
							Shu = "Fude",
							Iro = EFUDE.Daidai.Usu,
							Iro2 = EFUDE.Daidai.Koi,
							Men = "Yoko",
							Kara = -56,
							Made = 56,
							Katamuki = 26,
							Takasa = 3.2,
							Hankei = 7.8,
							Haba = 2.4,
							Nobi = 0.07,
							Nokori = 0.15,
						},
						{
							Hit = 3,
							Shu = "Fude",
							Iro = EFUDE.Ki.Usu,
							Iro2 = EFUDE.Ki.Koi,
							Men = "Yoko",
							Kara = 56,
							Made = -56,
							Katamuki = -14,
							Takasa = 3.2,
							Hankei = 7.8,
							Haba = 2.4,
							Nobi = 0.07,
							Nokori = 0.15,
						},
						{
							Hit = 4,
							Shu = "Fude",
							Iro = EFUDE.Midori.Usu,
							Iro2 = EFUDE.Midori.Koi,
							Men = "Yoko",
							Kara = -56,
							Made = 56,
							Katamuki = -26,
							Takasa = 3.2,
							Hankei = 7.8,
							Haba = 2.4,
							Nobi = 0.07,
							Nokori = 0.15,
						},
						{
							Hit = 5,
							Shu = "Fude",
							Iro = EFUDE.Ao.Usu,
							Iro2 = EFUDE.Ao.Koi,
							Men = "Yoko",
							Kara = 56,
							Made = -56,
							Katamuki = 26,
							Takasa = 3.2,
							Hankei = 7.8,
							Haba = 2.4,
							Nobi = 0.07,
							Nokori = 0.15,
						},
						{
							Hit = 6,
							Shu = "Fude",
							Iro = EFUDE.Murasaki.Usu,
							Iro2 = EFUDE.Murasaki.Koi,
							Men = "Yoko",
							Kara = 74,
							Made = -74,
							Katamuki = 12,
							Takasa = 3.2,
							Hankei = 10.4,
							Haba = 3.8,
							Nobi = 0.1,
							Nokori = 0.2,
						},
						{
							Hit = 2,
							Shu = "Ikimono",
							Iro = EFUDE.Ki.Usu,
							Iro2 = EFUDE.Ki.Koi,
							E = "Piyochi",
							Ugoki = "Tobu",
							Kara = 34,
							Takasa = 2.6,
							Hankei = 8.5,
							Haba = 2.6,
							Nobi = 0.09,
							Nokori = 0.05,
						},
						{
							Hit = 3,
							Shu = "Ikimono",
							Iro = EFUDE.Momo.Usu,
							Iro2 = EFUDE.Momo.Koi,
							E = "Usapi",
							Ugoki = "Tobu",
							Kara = -34,
							Takasa = 2.6,
							Hankei = 8.5,
							Haba = 3.4,
							Nobi = 0.09,
							Nokori = 0.05,
						},
						{
							Hit = 4,
							Shu = "Ikimono",
							Iro = EFUDE.Ki.Usu,
							Iro2 = EFUDE.Ki.Koi,
							E = "Piyochi",
							Ugoki = "Tobu",
							Kara = 14,
							Takasa = 2.6,
							Hankei = 8.5,
							Haba = 2.6,
							Nobi = 0.09,
							Nokori = 0.05,
						},
						{
							Hit = 5,
							Shu = "Ikimono",
							Iro = EFUDE.Momo.Usu,
							Iro2 = EFUDE.Momo.Koi,
							E = "Usapi",
							Ugoki = "Tobu",
							Kara = -14,
							Takasa = 2.6,
							Hankei = 8.5,
							Haba = 3.4,
							Nobi = 0.09,
							Nokori = 0.05,
						},
					},
					-- C6 前に描いた虎が跳んで薙ぎ払う
					{
						{
							Hit = 1,
							Shu = "Fude",
							Iro = EFUDE.Daidai.Usu,
							Iro2 = EFUDE.Daidai.Koi,
							Men = "Mae",
							Kara = 70,
							Made = -70,
							Zenpo = 3.4,
							Takasa = 3.2,
							Hankei = 3,
							Haba = 1.4,
							Hayame = 0.42,
							Nobi = 0.12,
							Nokori = 0.24,
						},
						{
							Hit = 1,
							Shu = "Fude",
							Iro = EFUDE.Ki.Usu,
							Iro2 = EFUDE.Ki.Koi,
							Men = "Mae",
							Kara = 250,
							Made = 110,
							Zenpo = 3.4,
							Takasa = 3.2,
							Hankei = 3,
							Haba = 1.4,
							Hayame = 0.27,
							Nobi = 0.12,
							Nokori = 0.2,
						},
						{
							Hit = 1,
							Shu = "Ikimono",
							Iro = EFUDE.Daidai.Usu,
							Iro2 = EFUDE.Daidai.Koi,
							E = "Tora",
							Ugoki = "Tobu",
							Zenpo = 3,
							Takasa = 3.6,
							Hankei = 12.5,
							Haba = 9.5,
							Agari = 3,
							Kaku = 14,
							Nobi = 0.2,
							Nokori = 0.22,
						},
						{
							Hit = 2,
							Shu = "Fude",
							Iro = EFUDE.Ki.Usu,
							Iro2 = EFUDE.Daidai.Koi,
							Men = "Yoko",
							Kara = 78,
							Made = -78,
							Katamuki = 10,
							Takasa = 3,
							Hankei = 13,
							Haba = 4,
							Nobi = 0.12,
							Nokori = 0.2,
						},
					},
				},
				-- 返し バツ返し。桃と青の二筆で大きなバツを描き、ピヨチとウサピが左右から頭突きで飛び出す
				GuardCounter = {
					{
						Hit = 1,
						Shu = "Fude",
						Iro = EFUDE.Momo.Koi,
						Iro2 = EFUDE.Momo.Koi,
						Hikari = 0.15,
						Men = "Yoko",
						Kara = 64,
						Made = -64,
						Katamuki = -28,
						Takasa = 3.8,
						Hankei = 7.4,
						Haba = 3.4,
						Hayame = 0.21,
						Nobi = 0.09,
						Nokori = 0.5,
					},
					{
						Hit = 1,
						Shu = "Fude",
						Iro = EFUDE.Ao.Koi,
						Iro2 = EFUDE.Ao.Koi,
						Hikari = 0.15,
						Men = "Yoko",
						Kara = -64,
						Made = 64,
						Katamuki = -28,
						Takasa = 3.8,
						Hankei = 7.4,
						Haba = 3.6,
						Senko = 4.5,
						Hayame = 0.03,
						Nobi = 0.08,
						Nokori = 0.32,
					},
					{
						Hit = 1,
						Shu = "Ikimono",
						Iro = EFUDE.Ki.Usu,
						Iro2 = EFUDE.Ki.Koi,
						E = "Piyochi",
						Ugoki = "Tobu",
						Kara = 30,
						Made = 30,
						Takasa = 3,
						Hankei = 8,
						Haba = 2.6,
						Nobi = 0.14,
						Nokori = 0.2,
					},
					{
						Hit = 1,
						Shu = "Ikimono",
						Iro = EFUDE.Momo.Usu,
						Iro2 = EFUDE.Momo.Koi,
						E = "Usapi",
						Ugoki = "Tobu",
						Kara = -30,
						Made = -30,
						Takasa = 3,
						Hankei = 8,
						Haba = 2.8,
						Nobi = 0.14,
						Nokori = 0.2,
					},
				},
			},
			-- 太極拳（シャオラン。#601 の表）。墨と黄の円と、出るたびに大きくなるリーリー（等倍 1.6 → 1.5 倍 → 2 倍 → 2.5 倍 → 4 倍 → 奥義 6 倍）
			Taikyoku = {
				Iro = TAIKYOKU.Ki.Usu,
				Iro2 = TAIKYOKU.Ki.Koi,
				Attack = {
					-- 掌の風
					{
						{
							Hit = 1,
							Shu = "Obi",
							Iro = TAIKYOKU.Ki.Usu,
							Iro2 = TAIKYOKU.Ki.Koi,
							Takasa = 3.4,
							Zenpo = 2.2,
							Hankei = 8,
							Haba = 2,
							Senko = 2.8,
							Nobi = 0.08,
							Nokori = 0.14,
						},
						{
							Hit = 1,
							Shu = "Fude",
							Iro = TAIKYOKU.Sumi.Usu,
							Iro2 = TAIKYOKU.Sumi.Koi,
							Hikari = 0,
							Men = "Mae",
							Kara = 30,
							Made = 390,
							Zenpo = 5,
							Takasa = 3.4,
							Hankei = 1.6,
							Haba = 0.8,
							Nobi = 0.1,
							Nokori = 0.14,
						},
					},
					-- 左の回し蹴りの墨の弧。左の下から右の上へ
					{
						{
							Hit = 1,
							Shu = "Fude",
							Iro = TAIKYOKU.Sumi.Usu,
							Iro2 = TAIKYOKU.Sumi.Koi,
							Hikari = 0,
							Men = "Yoko",
							Kara = -95,
							Made = 95,
							Katamuki = 8,
							Takasa = 3,
							Hankei = 7.2,
							Haba = 2.6,
							Nobi = 0.1,
							Nokori = 0.17,
						},
					},
					-- 後ろ回し蹴りの黄の弧。足の高さで左から右へ
					{
						{
							Hit = 1,
							Shu = "Fude",
							Iro = TAIKYOKU.Ki.Usu,
							Iro2 = TAIKYOKU.Ki.Koi,
							Men = "Yoko",
							Kara = -95,
							Made = 95,
							Takasa = 3.4,
							Hankei = 7.4,
							Haba = 2.4,
							Nobi = 0.1,
							Nokori = 0.17,
						},
					},
					-- 太く短い風
					{
						{
							Hit = 1,
							Shu = "Obi",
							Iro = TAIKYOKU.Ki.Usu,
							Iro2 = TAIKYOKU.Ki.Koi,
							Takasa = 2.8,
							Zenpo = 2.5,
							Hankei = 8.8,
							Haba = 4,
							Senko = 4,
							Nobi = 0.08,
							Nokori = 0.16,
						},
						{
							Hit = 1,
							Shu = "Fude",
							Iro = TAIKYOKU.Sumi.Usu,
							Iro2 = TAIKYOKU.Sumi.Koi,
							Hikari = 0,
							Men = "Mae",
							Kara = 20,
							Made = 380,
							Zenpo = 6,
							Takasa = 2.9,
							Hankei = 2.4,
							Haba = 1.2,
							Nobi = 0.09,
							Nokori = 0.16,
						},
					},
					-- 墨と黄の輪
					{
						{
							Hit = 1,
							Shu = "Kami",
							Iro = TAIKYOKU.Sumi.Koi,
							Iro2 = TAIKYOKU.Ki.Koi,
							Hikari = 0,
							Takasa = 2.2,
							Hankei = 9,
							Haba = 2.4,
							Nobi = 0.15,
							Nokori = 0.2,
						},
						{
							Hit = 1,
							Shu = "Fude",
							Iro = TAIKYOKU.Ki.Usu,
							Iro2 = TAIKYOKU.Ki.Koi,
							Men = "Yoko",
							Kara = 70,
							Made = -250,
							Katamuki = 8,
							Takasa = 3.6,
							Hankei = 6,
							Haba = 1.8,
							Nobi = 0.14,
							Nokori = 0.16,
						},
					},
					-- 太極の紋が前へ開く
					{
						{
							Hit = 1,
							Shu = "Ikimono",
							Iro = TAIKYOKU.Ki.Usu,
							Iro2 = TAIKYOKU.Ki.Koi,
							E = "Taikyoku",
							Ugoki = "Saku",
							Takasa = 3.8,
							Hankei = 7.2,
							Haba = 8.6,
							Nobi = 0.12,
							Nokori = 0.26,
						},
						{
							Hit = 1,
							Shu = "Obi",
							Iro = TAIKYOKU.Ki.Usu,
							Iro2 = TAIKYOKU.Ki.Koi,
							Takasa = 3,
							Yaw = -20,
							Hankei = 11.5,
							Haba = 2.4,
							Nobi = 0.1,
							Nokori = 0.18,
						},
						{
							Hit = 1,
							Shu = "Obi",
							Iro = TAIKYOKU.Ki.Usu,
							Iro2 = TAIKYOKU.Ki.Koi,
							Takasa = 3,
							Yaw = 20,
							Hankei = 11.5,
							Haba = 2.4,
							Nobi = 0.1,
							Nokori = 0.18,
						},
						{
							Hit = 1,
							Shu = "Kami",
							Iro = TAIKYOKU.Sumi.Koi,
							Iro2 = TAIKYOKU.Ki.Koi,
							Hikari = 0,
							Takasa = 0.6,
							Hankei = 10.5,
							Haba = 2.2,
							Nobi = 0.16,
							Nokori = 0.16,
						},
					},
				},
				ChargeKogeki = {
					-- C1 等倍のリーリーの頭突き
					{
						{
							Hit = 1,
							Shu = "Ikimono",
							Iro = TAIKYOKU.Ki.Usu,
							Iro2 = TAIKYOKU.Ki.Koi,
							E = "Riri",
							Ugoki = "Tobu",
							Kara = 0,
							Takasa = 3,
							Hankei = 9.5,
							Haba = 1.6,
							Agari = 0.5,
							Nobi = 0.12,
							Nokori = 0.16,
						},
						{
							Hit = 1,
							Shu = "Obi",
							Iro = TAIKYOKU.Ki.Usu,
							Iro2 = TAIKYOKU.Ki.Koi,
							Takasa = 3,
							Hankei = 10,
							Haba = 2.6,
							Senko = 5,
							Nobi = 0.1,
							Nokori = 0.18,
						},
						{
							Hit = 1,
							Shu = "Fude",
							Iro = TAIKYOKU.Sumi.Usu,
							Iro2 = TAIKYOKU.Sumi.Koi,
							Hikari = 0,
							Men = "Mae",
							Kara = 20,
							Made = 380,
							Zenpo = 7.5,
							Takasa = 3.2,
							Hankei = 3.2,
							Haba = 1.3,
							Nobi = 0.1,
							Nokori = 0.18,
						},
					},
					-- C2 1.5 倍のリーリーが下から跳ね上がる
					{
						{
							Hit = 1,
							Shu = "Ikimono",
							Iro = TAIKYOKU.Tsuchi.Usu,
							Iro2 = TAIKYOKU.Ki.Koi,
							E = "Riri",
							Ugoki = "Noboru",
							HabaKara = 1.6,
							Fukuramu = 0.12,
							Zenpo = 4,
							Hankei = 6.5,
							Haba = 2.4,
							Agari = 9,
							Kaku = 360,
							Hayame = 0.12,
							Tsuchi = 1,
							Nobi = 0.42,
							Nokori = 0.2,
						},
						{
							Hit = 1,
							Shu = "Fude",
							Iro = TAIKYOKU.Sumi.Usu,
							Iro2 = TAIKYOKU.Sumi.Koi,
							Hikari = 0,
							Men = "Tate",
							Kara = -25,
							Made = 105,
							Katamuki = 28,
							Takasa = 1.6,
							Hankei = 7.2,
							Haba = 2.6,
							Nobi = 0.1,
							Nokori = 0.18,
						},
						{
							Hit = 1,
							Shu = "Obi",
							Iro = TAIKYOKU.Ki.Usu,
							Iro2 = TAIKYOKU.Ki.Koi,
							Takasa = 0.2,
							Zenpo = 5,
							Ue = 74,
							Yaw = -22,
							Hankei = 12,
							Haba = 1.5,
							Nobi = 0.12,
							Nokori = 0.18,
						},
						{
							Hit = 1,
							Shu = "Obi",
							Iro = TAIKYOKU.Ki.Usu,
							Iro2 = TAIKYOKU.Ki.Koi,
							Takasa = 0.2,
							Zenpo = 5,
							Ue = 74,
							Yaw = 22,
							Hankei = 12,
							Haba = 1.5,
							Nobi = 0.12,
							Nokori = 0.18,
						},
					},
					-- C3 玉になった 2 倍のリーリーが前へ長く転がる
					{
						{
							Hit = 1,
							Shu = "Fude",
							Iro = TAIKYOKU.Ki.Usu,
							Iro2 = TAIKYOKU.Ki.Koi,
							Men = "Mae",
							Kara = 20,
							Made = 380,
							Zenpo = 3,
							Takasa = 3.2,
							Hankei = 2.3,
							Haba = 1.1,
							Hayame = 0.2,
							Nobi = 0.16,
							Nokori = 0.16,
						},
						{
							Hit = 1,
							Shu = "Ikimono",
							Iro = TAIKYOKU.Tsuchi.Usu,
							Iro2 = TAIKYOKU.Ki.Koi,
							E = "RiriTama",
							Ugoki = "Korogaru",
							HabaKara = 1.6,
							Fukuramu = 0.2,
							Zenpo = 3,
							Hankei = RIRI_KOROGARI.Nagasa,
							Yoko = RIRI_KOROGARI.Haba,
							Haba = 3.2,
							Hayame = 0.14,
							Tsuchi = 1,
							Kie = 0.14,
							Nobi = 0.14 + RIRI_KOROGARI.Nagasa / RIRI_KOROGARI.Hayasa,
							Nokori = 0.2,
						},
					},
					-- C4 振り回された 2 倍のリーリーが全周を吹き飛ばす
					{
						{
							Hit = 1,
							Shu = "Ikimono",
							Iro = TAIKYOKU.Tsuchi.Usu,
							Iro2 = TAIKYOKU.Ki.Koi,
							E = "Riri",
							Ugoki = "Mawaru",
							HabaKara = 1.6,
							Fukuramu = 0.1,
							Kara = -20,
							Made = -360,
							Takasa = 2.6,
							Hankei = 5.8,
							Haba = 3.2,
							Hayame = 0.17,
							Tsuchi = 1,
							Kie = 0.12,
							Nobi = 0.24,
							Nokori = 0.16,
						},
						{
							Hit = 1,
							Shu = "Fude",
							Iro = TAIKYOKU.Sumi.Usu,
							Iro2 = TAIKYOKU.Sumi.Koi,
							Hikari = 0,
							Men = "Yoko",
							Kara = 20,
							Made = -320,
							Takasa = 2.6,
							Hankei = 8.4,
							Haba = 2.6,
							Hayame = 0.06,
							Nobi = 0.14,
							Nokori = 0.2,
						},
						{
							Hit = 1,
							Shu = "Kami",
							Iro = TAIKYOKU.Ki.Usu,
							Iro2 = TAIKYOKU.Ki.Koi,
							Takasa = 0.8,
							Hankei = 11.5,
							Haba = 2.4,
							Nobi = 0.16,
							Nokori = 0.2,
						},
					},
					-- C5 2.5 倍のリーリーが左右から交互に入る
					{
						{
							Hit = 1,
							Shu = "Ikimono",
							Iro = TAIKYOKU.Ki.Usu,
							Iro2 = TAIKYOKU.Ki.Koi,
							E = "Riri",
							Ugoki = "Tobu",
							Kara = -26,
							Takasa = 2.8,
							Hankei = 8,
							Haba = 4,
							Nobi = 0.07,
							Nokori = 0.03,
						},
						{
							Hit = 1,
							Shu = "Obi",
							Iro = TAIKYOKU.Ki.Usu,
							Iro2 = TAIKYOKU.Ki.Koi,
							Takasa = 3.3,
							Yaw = -16,
							Zenpo = 2.5,
							Hankei = 8.5,
							Haba = 1.7,
							Nobi = 0.06,
							Nokori = 0.12,
						},
						{
							Hit = 2,
							Shu = "Ikimono",
							Iro = TAIKYOKU.Ki.Usu,
							Iro2 = TAIKYOKU.Ki.Koi,
							E = "Riri",
							Ugoki = "Tobu",
							Kara = 26,
							Takasa = 2.8,
							Hankei = 8,
							Haba = 4,
							Nobi = 0.07,
							Nokori = 0.03,
						},
						{
							Hit = 2,
							Shu = "Obi",
							Iro = TAIKYOKU.Ki.Usu,
							Iro2 = TAIKYOKU.Ki.Koi,
							Takasa = 3.3,
							Yaw = 16,
							Zenpo = 2.5,
							Hankei = 8.5,
							Haba = 1.7,
							Nobi = 0.06,
							Nokori = 0.12,
						},
						{
							Hit = 3,
							Shu = "Ikimono",
							Iro = TAIKYOKU.Ki.Usu,
							Iro2 = TAIKYOKU.Ki.Koi,
							E = "Riri",
							Ugoki = "Tobu",
							Kara = -26,
							Takasa = 2.8,
							Hankei = 8,
							Haba = 4,
							Nobi = 0.07,
							Nokori = 0.03,
						},
						{
							Hit = 3,
							Shu = "Obi",
							Iro = TAIKYOKU.Ki.Usu,
							Iro2 = TAIKYOKU.Ki.Koi,
							Takasa = 3.3,
							Yaw = -16,
							Zenpo = 2.5,
							Hankei = 8.5,
							Haba = 1.7,
							Nobi = 0.06,
							Nokori = 0.12,
						},
						{
							Hit = 4,
							Shu = "Ikimono",
							Iro = TAIKYOKU.Ki.Usu,
							Iro2 = TAIKYOKU.Ki.Koi,
							E = "Riri",
							Ugoki = "Tobu",
							Kara = 26,
							Takasa = 2.8,
							Hankei = 8,
							Haba = 4,
							Nobi = 0.07,
							Nokori = 0.03,
						},
						{
							Hit = 4,
							Shu = "Obi",
							Iro = TAIKYOKU.Ki.Usu,
							Iro2 = TAIKYOKU.Ki.Koi,
							Takasa = 3.3,
							Yaw = 16,
							Zenpo = 2.5,
							Hankei = 8.5,
							Haba = 1.7,
							Nobi = 0.06,
							Nokori = 0.12,
						},
						{
							Hit = 5,
							Shu = "Ikimono",
							Iro = TAIKYOKU.Ki.Usu,
							Iro2 = TAIKYOKU.Ki.Koi,
							E = "Riri",
							Ugoki = "Tobu",
							Kara = -26,
							Takasa = 2.8,
							Hankei = 8,
							Haba = 4,
							Nobi = 0.07,
							Nokori = 0.03,
						},
						{
							Hit = 5,
							Shu = "Obi",
							Iro = TAIKYOKU.Ki.Usu,
							Iro2 = TAIKYOKU.Ki.Koi,
							Takasa = 3.3,
							Yaw = -16,
							Zenpo = 2.5,
							Hankei = 8.5,
							Haba = 1.7,
							Nobi = 0.06,
							Nokori = 0.12,
						},
						{
							Hit = 6,
							Shu = "Ikimono",
							Iro = TAIKYOKU.Ki.Usu,
							Iro2 = TAIKYOKU.Ki.Koi,
							E = "Riri",
							Ugoki = "Tobu",
							Kara = 0,
							Takasa = 2.8,
							Hankei = 9.5,
							Haba = 4,
							Kie = 0.14,
							Nobi = 0.1,
							Nokori = 0.24,
						},
						{
							Hit = 6,
							Shu = "Fude",
							Iro = TAIKYOKU.Sumi.Usu,
							Iro2 = TAIKYOKU.Sumi.Koi,
							Hikari = 0,
							Men = "Mae",
							Kara = 20,
							Made = 380,
							Zenpo = 8,
							Takasa = 3.4,
							Hankei = 3.8,
							Haba = 1.5,
							Nobi = 0.1,
							Nokori = 0.18,
						},
						{
							Hit = 6,
							Shu = "Obi",
							Iro = TAIKYOKU.Ki.Usu,
							Iro2 = TAIKYOKU.Ki.Koi,
							Takasa = 3,
							Hankei = 11,
							Haba = 3,
							Senko = 5,
							Nobi = 0.1,
							Nokori = 0.18,
						},
					},
					-- C6 4 倍のリーリーが前へ落ちて尻もちをつく
					{
						{
							Hit = 1,
							Shu = "Ikimono",
							Iro = TAIKYOKU.Tsuchi.Usu,
							Iro2 = TAIKYOKU.Ki.Koi,
							E = "Riri",
							Ugoki = "Otosu",
							HabaKara = 1.6,
							Fukuramu = 0.3,
							Hankei = 11.5,
							Haba = 6.4,
							Agari = 15,
							Muki = 160,
							Hayame = 0.34,
							Tsuchi = 1.4,
							Yure = 0.3,
							Kie = 0.14,
							Nobi = 0.34,
							Nokori = 0.52,
						},
						{
							Hit = 2,
							Shu = "Kami",
							Iro = TAIKYOKU.Sumi.Koi,
							Iro2 = TAIKYOKU.Ki.Koi,
							Hikari = 0,
							Takasa = 0.6,
							Hankei = 14.5,
							Haba = 2.8,
							Nobi = 0.16,
							Nokori = 0.22,
						},
					},
				},
				-- 返し 左の後ろ回し蹴り。墨の太い弧と黄の弧が、踵の高さで右から左へ走る
				GuardCounter = {
					{
						Hit = 1,
						Shu = "Fude",
						Iro = TAIKYOKU.Sumi.Usu,
						Iro2 = TAIKYOKU.Sumi.Koi,
						Hikari = 0,
						Men = "Yoko",
						Kara = 70,
						Made = -70,
						Katamuki = 6,
						Takasa = 3.4,
						Hankei = 7.8,
						Haba = 4,
						Hayame = 0.02,
						Nobi = 0.1,
						Nokori = 0.3,
					},
					{
						Hit = 1,
						Shu = "Fude",
						Iro = TAIKYOKU.Ki.Usu,
						Iro2 = TAIKYOKU.Ki.Koi,
						Men = "Yoko",
						Kara = 70,
						Made = -70,
						Katamuki = 6,
						Takasa = 3.9,
						Hankei = 6.4,
						Haba = 2,
						Senko = 5,
						Hayame = 0.02,
						Nobi = 0.1,
						Nokori = 0.24,
					},
				},
			},
			-- 太極拳ここまで
		},
		Ougi = {
			-- 伊賀の 4 人の奥義は専用の描き手（WazaEgaku/Katon・DokuShuriken、MutoDoriController、KintonController）が描き、ここには
			-- 最後の一撃に足す締めの層だけを書く（#649）
			Katon = {
				Iro = { 255, 180, 96 },
				Iro2 = { 96, 80, 76 },
				Ougi = {
					{
						Hit = 7,
						Shu = "Shime",
						E = "Bakuhatsu",
						Senko = 14,
						Hankei = 18,
						Kara = -50,
						Made = 50,
						Haba = 2.8,
						Kazu = 5,
						Kemuri = 10,
						Nobi = 0.17,
						Nokori = 1,
					},
				},
			},
			Kinton = {
				Iro = { 255, 170, 90 },
				Iro2 = { 128, 104, 78 },
				Ougi = {
					{
						Hit = 5,
						Shu = "Shime",
						Hankei = 26,
						Haba = 4.4,
						Nobi = 0.18,
						Nokori = 0.6,
					},
				},
			},
			MutoDori = {
				Hito = "Yaiba",
				Iro = { 226, 234, 245 },
				Iro2 = { 128, 136, 158 },
				Ougi = {
					{
						Hit = 11,
						Shu = "Shime",
						Hankei = 24,
						Haba = 4,
						Nobi = 0.18,
						Nokori = 0.6,
					},
				},
			},
			Hyakutoso = {
				Iro = { 255, 150, 190 },
				Iro2 = { 255, 255, 255 },
				-- 立体の兎は敵将の 14 匹より減らす（1 人で何度も出すので、スマホの重さを抑える）
				Ougi = {
					{
						Hit = 1,
						Shu = "Kata",
						Kata = "OtoUsagi",
						Kasane = "OtoArashi",
						Kazu = 10,
						Hankei = 23,
						NamiByo = 0.9,
						-- 締めの大兎は体の前へ落とす（後ろだと、普段のカメラと体の間に立って体を隠す）
						Ushiro = -12,
						ShimeBetsu = true,
						Fude = true,
						Nobi = 0.8,
						Nokori = 0.3,
					},
					-- 大兎が落ちた所から広がる衝撃（群れの走り切る NamiByo 秒後）
					{
						Hit = 1,
						Shu = "Shime",
						Iro2 = { 150, 62, 104 },
						Hayame = -0.9,
						Zenpo = 12,
						Hankei = 11,
						Haba = 3.4,
						Nobi = 0.16,
						Nokori = 0.5,
					},
				},
			},
			-- 九尾の焔（#597）。背の尾 9 本を、当たり 3 回で 3 本ずつ振り下ろす。締めは体の前で狐火も跳ねさせる（描き手の狐の頭は
			-- 体の後ろに出るので、普段のカメラでは手前に重なって薄くなる）
			KyubiNoHomura = {
				Iro = { 255, 138, 36 },
				Iro2 = { 255, 222, 120 },
				Ougi = {
					{
						Hit = 1,
						Shu = "Kata",
						Kata = "UkaKyubi",
						Kasane = "UkaArashi",
						Subete = true,
						ShimeBetsu = true,
						Kazu = 9,
						Hankei = 22,
						-- 尾は、体の周りの輪の外から開く（根が腰だと、真後ろのカメラと体の間に扇が立って体を隠す。#612）
						O = { Ne = 3, Ushiro = 0.4, Uchi = 2.4, Hiraki = 84, Toumei = 0.06, Nagasa = 7.2, Haba = 0.5 },
						Nobi = 0.2,
						Nokori = 0.45,
					},
					{ Hit = 3, Shu = "Kitsune", Kazu = 8, Hankei = 10, Haba = 12, Senko = 8, Nobi = 0.1, Nokori = 0.8 },
					{
						Hit = 3,
						Shu = "Shime",
						Iro = { 255, 176, 92 },
						Iro2 = { 96, 44, 34 },
						Hankei = 22,
						Kara = -50,
						Made = 50,
						Haba = 3.2,
						Nobi = 0.18,
						Nokori = 0.6,
					},
				},
			},
			-- 動植綵絵（#623）。薙いだ筆の跡から牡丹が前へ帯になって咲き進み、返した筆の跡から魚と小鳥が横いっぱいに並んで突き抜け、
			-- 振り下ろした筆の先から、幅いっぱいの鳳凰が地面すれすれを奥まで飛び抜ける
			DoshokuSaie = {
				Iro = EFUDE.Momo.Usu,
				Iro2 = EFUDE.Murasaki.Koi,
				Ougi = {
					{
						Hit = 1,
						Shu = "Fude",
						Iro = EFUDE.Momo.Usu,
						Iro2 = EFUDE.Daidai.Koi,
						Men = "Yoko",
						Kara = 125,
						Made = -125,
						Takasa = 2.6,
						Hankei = 6,
						Haba = 3.2,
						Hayame = 0.07,
						Nobi = 0.13,
						Nokori = 0.3,
					},
					{
						Hit = 1,
						Shu = "Fude",
						Iro = EFUDE.Ki.Usu,
						Iro2 = EFUDE.Ki.Koi,
						Men = "Yoko",
						Kara = 110,
						Made = -110,
						Takasa = 2.2,
						Hankei = 9.5,
						Haba = 2.4,
						Hayame = 0.05,
						Nobi = 0.14,
						Nokori = 0.26,
					},
					{
						Hit = 1,
						Shu = "Ikimono",
						Iro = EFUDE.Momo.Usu,
						Iro2 = EFUDE.Momo.Koi,
						E = "Botan",
						Ugoki = "Sakinami",
						Yoko = DOSHOKU.Haba,
						Retsu = 4,
						Takasa = 2.4,
						Hankei = DOSHOKU.Nagasa,
						Haba = 7,
						Kazu = 24,
						Nobi = DOSHOKU.Nagasa / DOSHOKU.Botan,
						Nokori = 0.36,
					},
					{
						Hit = 2,
						Shu = "Fude",
						Iro = EFUDE.Ao.Usu,
						Iro2 = EFUDE.Midori.Koi,
						Men = "Yoko",
						Kara = -125,
						Made = 125,
						Katamuki = 14,
						Takasa = 2.8,
						Hankei = 6.5,
						Haba = 3.2,
						Hayame = 0.07,
						Nobi = 0.13,
						Nokori = 0.3,
					},
					{
						Hit = 2,
						Shu = "Ikimono",
						Iro = EFUDE.Ao.Usu,
						Iro2 = EFUDE.Ao.Koi,
						E = "Sakana",
						Ugoki = "Narabu",
						Yoko = DOSHOKU.Haba,
						Takasa = 2.2,
						Hankei = DOSHOKU.Nagasa,
						Haba = 5.4,
						Agari = 1.5,
						Kaku = 60,
						Kazu = 6,
						Nobi = DOSHOKU.Nagasa / DOSHOKU.Mure,
						Nokori = 0.14,
					},
					{
						Hit = 2,
						Shu = "Ikimono",
						Iro = EFUDE.Midori.Usu,
						Iro2 = EFUDE.Midori.Koi,
						E = "Kotori",
						Ugoki = "Narabu",
						Yoko = DOSHOKU.Haba,
						Takasa = 5,
						Hankei = DOSHOKU.Nagasa,
						Haba = 5,
						Agari = 3,
						Kaku = 80,
						Kazu = 7,
						Nobi = DOSHOKU.Nagasa / DOSHOKU.Mure,
						Nokori = 0.14,
					},
					{
						Hit = 3,
						Shu = "Fude",
						Iro = EFUDE.Murasaki.Usu,
						Iro2 = EFUDE.Momo.Koi,
						Men = "Tate",
						Kara = 120,
						Made = -20,
						Katamuki = 30,
						Takasa = 3,
						Hankei = 6.5,
						Haba = 3.2,
						Hayame = 0.07,
						Nobi = 0.12,
						Nokori = 0.3,
					},
					{
						Hit = 3,
						Shu = "Ikimono",
						Iro = EFUDE.Murasaki.Usu,
						Iro2 = EFUDE.Murasaki.Koi,
						E = "Hoo",
						Ugoki = "Narabu",
						Neru = 24,
						Takasa = 2.4,
						Hankei = DOSHOKU.Nagasa,
						Haba = DOSHOKU.Haba,
						Nobi = DOSHOKU.Nagasa / DOSHOKU.Hoo,
						Nokori = 0.22,
					},
				},
			},
			-- リーリーの口寄せ（#601）。どれも前の直線の判定と同じ長さ・幅・速さを読む
			RiriKuchiyose = {
				Iro = TAIKYOKU.Ki.Usu,
				Iro2 = TAIKYOKU.Ki.Koi,
				Ougi = {
					-- 両掌で送り出す風
					{
						Hit = 1,
						Shu = "Fude",
						Iro = TAIKYOKU.Ki.Usu,
						Iro2 = TAIKYOKU.Ki.Koi,
						Men = "Mae",
						Kara = 20,
						Made = 380,
						Zenpo = 3,
						Takasa = 3.2,
						Hankei = 3,
						Haba = 1.4,
						Hayame = 0.18,
						Nobi = 0.16,
						Nokori = 0.24,
					},
					{
						Hit = 1,
						Shu = "Obi",
						Iro = TAIKYOKU.Sumi.Usu,
						Iro2 = TAIKYOKU.Sumi.Koi,
						Hikari = 0,
						Takasa = 2.6,
						Yaw = -34,
						Zenpo = 2,
						Hankei = 15,
						Haba = 3.4,
						Nobi = 0.14,
						Nokori = 0.3,
					},
					{
						Hit = 1,
						Shu = "Obi",
						Iro = TAIKYOKU.Sumi.Usu,
						Iro2 = TAIKYOKU.Sumi.Koi,
						Hikari = 0,
						Takasa = 2.6,
						Yaw = 34,
						Zenpo = 2,
						Hankei = 15,
						Haba = 3.4,
						Nobi = 0.14,
						Nokori = 0.3,
					},
					-- 6 倍の玉が大群を轢いて転がり、奥で潰れて跳ね上がり、宙でさらに大きく開いて、大群の真ん中へ腹から落ちる。
					-- 転がる間も落ちた時も、判定の幅と長さまで土けむりで埋める
					{
						Hit = 1,
						Shu = "Ikimono",
						Iro = TAIKYOKU.Tsuchi.Usu,
						Iro2 = TAIKYOKU.Ki.Koi,
						E = "RiriTama",
						Ugoki = "Haneru",
						HabaKara = 1.6,
						Fukuramu = 0.18 + 18 / RIRI_OUGI.Hayasa,
						Zenpo = 3,
						Hankei = RIRI_OUGI.Nagasa,
						Yoko = RIRI_OUGI.Haba,
						Haba = 9.6,
						Hayame = 0.18,
						Muki = 180,
						Haneru = {
							E = "Riri",
							Haba = 12,
							Hayasa = RIRI_OUGI.Hayasa,
							Fumikiri = 30,
							Agari = 11.5,
							Ochiru = 23,
							Nami = RIRI_OUGI.Nami,
						},
						Tsuchi = 1.5,
						Yure = 0.45,
						Kie = 0.18,
						Nobi = 0.18 + RIRI_OUGI.Shime,
						Nokori = 0.55,
					},
					{
						Hit = 4,
						Shu = "Kami",
						Iro = TAIKYOKU.Sumi.Koi,
						Iro2 = TAIKYOKU.Ki.Koi,
						Hikari = 0,
						Takasa = 0.6,
						Hankei = 10,
						Haba = 2.4,
						Nobi = 0.16,
						Nokori = 0.2,
					},
				},
			},
			-- リーリーの口寄せここまで
		},
	},

	-- 毒。酉花の奥義「毒手裏剣」が当たった敵に付け、毒の間は Interval 秒ごとに Damage を与える（防御で軽減しない）。
	-- 毒の間にもう一度当たると、残りの時間を Duration に戻す。毒でのとどめは毒を付けたプレイヤーの撃破に数える
	Poison = {
		Interval = 1, -- 毒のダメージを与える間隔（秒）
		Damage = 8, -- 1回の毒のダメージ
		Duration = 8, -- 毒が続く秒数
	},

	-- 行動のタイムライン。状態遷移は ActionState.luau が計算する
	-- Startup は判定が出るまで、Active は判定が出ている間、Recovery はその後の硬直の秒数。
	-- 開始から CancelFrom 秒たつと次の行動を受け付ける。Advance は発生と持続の間に前へ進む量。
	-- Interrupt の行動は、受付の前でも今の行動に割り込める。
	-- 通常攻撃・チャージ攻撃は Bukishu 節、奥義は Ougi 節の Timelines にある
	Action = {
		BufferTime = 0.4, -- 受け付けられなかった入力を先行入力として持っておく秒数
		-- 被弾の反応。吹き飛びと打ち上げはダウンにし、ダウンの後は起き上がりを続ける
		Flinch = { Startup = 0, Active = 0, Recovery = 0.35, CancelFrom = 0.35, Advance = 0 },
		-- 気絶（カルマの瞳術。#108 の PM判断 2026-11-02 23:00。仮の値）。動けないが、攻撃を受けたら起きる（Damage.luau）。
		-- 3 秒は放置したときの上限（#108 の PM判断 2026-11-05 18:38。前は 1.5 秒）。カルマが後隙の後に歩いて着けば、その次の攻撃で起こされる
		Kizetsu = { Startup = 0, Active = 0, Recovery = 3, CancelFrom = 3, Advance = 0 },
		Down = { Startup = 0, Active = 0, Recovery = 0.8, CancelFrom = 0.8, Advance = 0, Next = "GetUp" },
		GetUp = { Startup = 0, Active = 0, Recovery = 0.5, CancelFrom = 0.5, Advance = 0 },
		-- ガードで受けたときの短い硬直。ガードは続いていて、押したままならガードに戻る
		GuardHit = { Startup = 0, Active = 0, Recovery = 0.25, CancelFrom = 0.25, Advance = 0, Next = "Guard" },
		-- ガードを割られた後の大きな隙（#402。本人 2026-12-07「鉄砲は一発でガードが割れ、大きな隙ができる」。秒は PM の仮の値）。
		-- ガードを割る当たり（Damage.luau の guardWaru）を正面のガードで受けると始まる。動けず、ガードも緊急回避も奥義も
		-- 出せず、この間の当たりは防げない（ガードへは戻らない）
		GuardWare = { Startup = 0, Active = 0, Recovery = 1.5, CancelFrom = 1.5, Advance = 0 },
	},

	-- ジャンプ。操作は Roblox 標準の Space と A
	Jump = {
		Height = 7.2, -- ジャンプの高さ（スタッド）。攻撃・ガード・奥義・被弾の最中は 0 にして跳べなくする
		-- 足の下のこの距離（スタッド）に地面があれば、落ちている途中でも地上とみなす（ActionService.isAirborne。下り坂の一瞬と着地の直前）
		AirMargin = 1,
	},

	-- 疾走（#639 の PM判断 2026-12-25。出撃から最初の敵までの長い道を同じ速さで走らせない）。走り続けると歩く速さが Bai 倍になり、
	-- 攻める・守る・当てられる・止まるで解ける。操作は足さない。計算は Shissou.luau、判定は ShissouService（サーバー）、見た目は
	-- ShissouController（クライアント）。どれも仮の値で、遊んで決める
	Shissou = {
		Yuko = true, -- false なら今までの速さ（窓口の SetShissou で切り替えて比べる）
		-- 歩く速さに掛ける倍率。兵站切断（0.8）・罠の呪い（0.5）・特技（1.03。#150 から付かない）とは掛け合わせになる。刃は 24 → 36、
		-- 一番遅い金鬼は 22 → 33、一番速いネムは 27 → 40.5
		Bai = 1.5,
		Kankaku = 0.1, -- 体の速さを見回る間隔（秒）
		-- 今の歩く速さの Wariai 倍以上で Byo 秒続けて走ると入る（#643）。自分の画面で走り出しから 2 秒（本人 2026-12-25）になる値。
		-- サーバーが体の速さを見るのは走り出しの約 0.4 秒後（Studio で実測）なので、その分を引いてある
		Hairu = { Wariai = 0.8, Byo = 1.6 },
		-- 戦いのそば（#643）。相手の軍の体が Kyori スタッドより近い間は、入る前の秒を数え直す（相手の軍の拠点の中も）。最後の攻撃・被弾
		-- （ガードで受けた時も。受けていないガードと緊急回避は数えない）から Byo 秒は、走った秒は数えるが入るのを待つ。30 は部隊が交戦に入る距離（Kosen 節の StartDistance）と同じ
		Tatakai = { Kyori = 30, Byo = 3 },
		-- 今の歩く速さの Wariai 倍より遅いのが Byo 秒続くと解ける。入った直後は、上がった歩く速さが本人の画面へ届くまで体が前の
		-- 速さのまま（上がった後の 0.53 倍 = Hairu.Wariai / Bai まである）なので、Wariai はそれより小さくする。Ashidome は、
		-- 疾走の間に歩く速さそのものがこの割合より下がったら足止めとみなす境（兵站切断の 0.8 では続き、罠の呪いの 0.5 で解ける）
		Toku = { Wariai = 0.45, Byo = 0.15, Ashidome = 0.7 },
		-- 自分の画面の画角を広げる度と、広げる秒・戻す秒（Gakaku.oku。小さい画面の倍率は Gakaku 節の Chiisai）
		Gakaku = { Do = 10, Iri = 0.35, Modoshi = 0.2 },
		-- 踏み込みの音を続けて鳴らす最短の秒と、風の音を上げる秒・下げる秒（音量は Sound 節の Volume。#638）
		Oto = { Kankaku = 4, Iri = 0.6, Modoshi = 0.3 },
		-- 走る姿（#643。本人 2026-12-25「それとわかるエフェクトつけてほしい」）。上体を Do 度だけ前へ倒す。Iri と Modoshi は倒す秒と起こす秒
		Zenkei = { Do = 14, Iri = 0.2, Modoshi = 0.1 },
		-- 入った瞬間に足もとで上がる筆の煙（#643）。Kazu 個を後ろへ飛ばす。ほかは Kemuri と同じ
		Hajime = {
			Kazu = 4,
			Byo = 0.5,
			Hayasa = { 5, 11 },
			Ookisa = { { 0, 1.3 }, { 0.3, 2.6 }, { 1, 3.2 } },
			Toumei = { { 0, 0.15 }, { 0.45, 0.45 }, { 1, 1 } },
			Iro = { 214, 204, 184 },
		},
		-- 走っている間の筆の煙（#643 で薄い土煙から）。Kankaku 秒ごとに（重い端末と低い画質では倍の間隔で）左右の足から交互に Kazu 個、
		-- カメラから Todoku スタッドまでの体だけに出す。Byo は消えるまでの秒、Hayasa は出た時の速さの幅、Ookisa と Toumei は
		-- {時（0〜1）, 値} の並び。後ろのカメラでは体より手前に出るので、敵を隠さない小ささにする（#629）
		Kemuri = {
			Kankaku = 0.1,
			Kazu = 1,
			Todoku = 90,
			Byo = 0.4,
			Hayasa = { 2, 4 },
			Ookisa = { { 0, 0.9 }, { 0.35, 1.8 }, { 1, 2.3 } },
			Toumei = { { 0, 0.15 }, { 0.45, 0.4 }, { 1, 1 } },
			Iro = { 206, 194, 170 },
		},
	},

	-- ガード（Shift / L1）。押している間は動けず、向きも変わらない。正面の判定は Guard.luau が計算する
	Guard = {
		Angle = 140, -- 正面とみなす角度（度）。この内からの攻撃は被ダメージ 0 になる
		-- ガードを割る当たり（Damage.luau の guardWaru。#402）を正面のガードで受けた時に通すダメージの割合。0 なら通さず、
		-- 割れて大きな隙（Action 節の GuardWare）ができるだけ（PM の仮の値）
		WareDamage = 0,
		-- 防いだ当たりの押し戻し（#56 の PM判断 2026-11-04 20:47。値は PM の仮案）。攻撃元から離れる水平の向きへ動かすだけで、
		-- 向きは変えない。移動した先で次の当たりの正面を測り直すので、斜めや複数の方向から受けると側面や背面に回られる。
		-- 窓の上限は、重なった多段で瞬間ワープしないためで、距離だけを打ち切る。秒はガードで受けた硬直（Action 節の GuardHit）より
		-- 短くする（押し戻しの間に解除や回避の入力を止めない。GuardOshi.spec.luau）。敵のガード（TekiGuard 節）も同じ値を使う
		Oshi = {
			Tsujo = { Kyori = 0.6, Byo = 0.12 },
			Kyoda = { Kyori = 1.2, Byo = 0.16 },
			Mado = 0.5,
			Joshi = 1.8,
			Doji = 0.03,
			-- 2026-11-04 の Studio（60fps）で、拘束を外した後に 0.15 スタッド前後滑った
			Suberi = 0.15,
			Hashi = 0.25,
		},
	},

	-- ガードカウンター（#56 の PM判断 2026-10-24 13:34・2026-11-09。値は PM の仮案で、原作の実測値ではない）。ガードを押している間に、
	-- 正面からの攻撃をガードで受ける瞬間にチャージ攻撃を押すと、成功を確定して受け・溜めの後に前方の敵を吹き飛ばす反撃を出す。
	-- ガードを押している間のチャージ攻撃は反撃の試行だけで、外したらガードのまま。受付の判断は GuardCounter.luau
	GuardCounter = {
		Senko = 0.15, -- ガードの成功より前に押した入力を待つ秒数（先行）
		Ato = 0.25, -- ガードの成功の後に押した入力を受け付ける秒数（ガードで受けた硬直の間も受け付ける）
		Renda = 0.35, -- 前の押下からこの秒数の中の押し直しは試行にしない（窓を延ばさない）
		-- 反撃の技が終わってから、次の反撃を出せるまでの秒数（#56 の PM判断 2026-11-09）。始めた時刻から数えるので
		-- （GuardCounterJikan.saihatsudoOf）、奥義などで早く終えても待ちは縮まない
		Saihatsudo = 0.5,
		-- 判定の時刻（命中）から無敵が切れるまでの秒数。成功を確定した時刻（行動の開始）から命中の HogoAto 秒後まで無敵で、
		-- 最後の復帰は無敵の外（外れた試行では無敵にしない）
		HogoAto = 0.2,
		-- 上忍と首領を反撃で吹き飛ばしてから、次の反撃で反応を起こすまでの秒数（開発の仮の値）。その間と、上忍と首領が飛んでいる・
		-- 倒れている・起き上がる間の反撃はダメージだけを通し、反応を延ばさない（複数のプレイヤーの交互の反撃で拘束し続けない）。
		-- 反撃の吹き飛びから起き上がるまで（約 1.7 秒）より長くし、起き上がった後に型を出せる間を残す
		JoninKankaku = 2.5,
		-- 振り出しを始める時刻（行動の開始からの秒）。受けて溜める間と、最後の鋭い振りを分ける（モーションの区切り。Motions.BoneCounterRenzoku）
		Furidashi = 0.75,
		-- 反撃の技。武器種で共通（判定の扇だけは、下の Hantei で武器種ごとに上書きする。#428）。
		-- 前方 140 度・半径 8 スタッドの扇を、通常攻撃1発（手裏剣の1段目と同じ倍率 1）で
		-- 吹き飛ばす（初速 45 を比べる起点）。その場で出し、攻撃の速さで伸び縮みさせない。終わったときにガードを押したままなら
		-- ガードへ戻る。モーションは Motions.luau の BoneCounterRenzoku（武器種ごと）。
		-- 判定の見た目は斬る技と同じ Kiseki で、手足を動かすモーションを流す体（骨の体）にはクライアントが受けの集中光・返しの弧・
		-- 手足の軌跡を出し（Furinuki 節の Hade の Uke・Yaku の Kaeshi と Waza の GuardCounter。#56 の PM判断 2026-10-31 09:24）、
		-- サーバーは扇の仮の板を出さない。流さない体（R15 の体）は今までどおり仮の板と短い斬撃。
		-- 時間は #56 の PM判断 2026-11-09 の「約1秒かけて発動」の案（本人の望む手触りの仮値で、原作の実測値ではない）。
		-- 成功の確定を 0 に、受けと溜め 0〜0.75・振り出し 0.75〜1.0・判定 1.0〜1.08・復帰 1.08〜1.35。
		-- キャンセルの受付は今までと同じ、行動の終わりの 0.05 秒前
		Timeline = {
			Startup = 1,
			Active = 0.08,
			Recovery = 0.27,
			CancelFrom = 1.3,
			Advance = 0,
			Next = "Guard",
			Hits = {
				{
					Shape = { Kind = "Sector", Radius = 8, Angle = 140 },
					Power = 1,
					Reaction = "Knockback",
					Knockback = 45,
					Mitame = "Kiseki",
				},
			},
		},
		-- 武器種ごとの判定の扇の上書き（#428 の PM判断 2026-12-08。本人「範囲も広めにして」）。書いた欄だけを上の Timeline の判定の
		-- 形に重ね、無い武器種は共通の形のまま。手裏剣セット（刃）だけ半径 12（刃のチャージ攻撃の扇 11〜13 と同じくらい）で、開きは
		-- ガードの正面の 140 度のまま。判定・敵のガードの機会・返しの弧・前へ出す効果は、GuardCounterJikan.hanteiOf と timelineOf
		-- から同じ形を引く
		-- 石舟斎と金鬼はチャージ4（回転斬り）と同じ周り一周（刀 13・斬馬刀 15。本人 2026-12-17「チャージ4と同じぐらいに」）
		Hantei = {
			Shuriken = { Radius = 12 },
			Katana = { Radius = 13, Angle = 360 },
			Zanbato = { Radius = 15, Angle = 360 },
		},
		-- 短縮案（#56 の PM判断 2026-11-09 の比較用。動作全体で約 1 秒）。Timeline の時間だけを替える。窓口の SetGuardCounterAn で選ぶ
		Tanshuku = {
			Furidashi = 0.45,
			Startup = 0.65,
			Active = 0.1,
			Recovery = 0.25,
			CancelFrom = 0.95,
		},
		-- C4 参考案の演出（#56 の PM判断 2026-11-10。本人「C4の動きと効果を出したら丁度いい」「効果音もちょっと欲しい」）。現行（Genko）と
		-- 窓口の SetGuardCounterEnshutsu で比べる（時間の案とは別の軸。既定は C4）。判定・威力・無敵・時間は変えず、動き（Motions の
		-- BoneCounterRenzokuC4）・弧・効果・音だけを替える。C4 は全周の判定だが、反撃は前の扇だけなので、効果は扇に内接する円
		-- （GuardCounterEnshutsu.naisetsuOf）の Wariai 倍の中に出し、後ろと横へ広げない（自分の体も煙で隠さない）。
		-- 値は見た目と音の仮の値で、画面と音で確かめていない
		C4 = {
			Wariai = 0.9,
			-- 返しの音（武器種のチャージ攻撃の音）を判定の時刻の何秒前に鳴らすか（Sound 節の FuriMae のある武器種はそちら）
			OtoMae = 0.1,
			MeichuOnryo = 0.7,
			-- 刃は煙玉の炸裂、酉花は毒の煙、金鬼は地面の衝撃の輪。石舟斎は斬撃の弧だけ
			Koka = { Shuriken = "Kemuri", Doku = "Kemuri", Katana = "Shogeki", Zanbato = "Shogeki" },
			-- 最初に当てた1体で鳴らす低い打撃（空振りでは鳴らさない）。金鬼は命中の音が同じ素材なので重ねない
			MeichuOto = {
				Shuriken = "ZanbatoHit",
				Doku = "ZanbatoHit",
				Katana = "ZanbatoHit",
				Makimono = "ZanbatoHit",
				Gofu = "ZanbatoHit",
				Efude = "ZanbatoHit",
				Taikyoku = "ZanbatoHit",
			},
			Ko = {
				-- 刃。頭の上から前の地面へ煙玉を叩きつける縦の弧（id127）
				Shuriken = {
					{
						Hit = 1,
						Men = "Tate",
						Ugoki = "Harai",
						Kara = 65,
						Made = -15,
						Takasa = -0.5,
						Kaeshi = true,
						Hade = { Mawashi = -20 },
					},
				},
				-- 酉花。頭の上から前の足もとへ投げつける縦の弧（id393）。刃と逆へ面を回す
				Doku = {
					{
						Hit = 1,
						Men = "Tate",
						Ugoki = "Harai",
						Kara = 65,
						Made = -15,
						Takasa = -0.5,
						Kaeshi = true,
						Hade = { Mawashi = 25 },
					},
				},
				-- 石舟斎。低い回転斬りが前を右から左へ通る所だけの水平の払い（1114）
				Katana = {
					{ Hit = 1, Men = "Yoko", Ugoki = "Harai", Kara = 90, Made = -90, Takasa = 0, Kaeshi = true },
				},
				-- 金鬼。重い一周斬りが前を右から左へ通る所だけの太い払い（1214）
				Zanbato = {
					{
						Hit = 1,
						Men = "Yoko",
						Ugoki = "Harai",
						Kara = 90,
						Made = -90,
						Katamuki = -8,
						Takasa = 0.2,
						Kaeshi = true,
						Futosa = 1.5,
					},
				},
			},
		},
		-- 閃きの案の演出（#56 の PM判断 2026-11-10 の作り直し。本人「カウンター、変な丸い円の光が出るのだけどおかしい」
		-- 「カウンター成功するとシュイーンって音が鳴ってから反撃発動って感じ」）。窓口の SetGuardCounterEnshutsu の Hirameki（既定）。
		-- 動きと弧の形は C4 参考案のまま、反撃の間に出る丸い効果（受けの集中光の玉・手元の光の玉・煙玉と炸裂の芯・地面の輪・命中の芯と
		-- 暈と波紋）を出さない。成功の確定に手元の斜めの閃きと少しの火花と成功音、溜めは腕の細い残光だけ、振り出しから命中は武器種ごと
		-- （刃は正面の爪痕、酉花は薄い毒の軌跡、石舟斎は細く切れる斬撃、金鬼は重い刃の軌道と地面の短い破片）、命中の光と音は
		-- 当てたときだけ。前へ出す効果は、その武器種の判定の扇（前方 140 度・半径 8。刃は半径 12。GuardCounterJikan.hanteiOf）の中
		-- （GuardCounterEnshutsu.spec.luau で確かめる）。
		-- 判定・威力・無敵・時間は変えない。値は見た目と音の仮の値で、画面と音で確かめていない
		Hirameki = {
			Wariai = 0.9,
			-- 振りの音（武器種のチャージ攻撃の音）を判定の時刻の何秒前に鳴らすか（Sound 節の FuriMae のある武器種はそちら）
			OtoMae = 0.1,
			FuriOto = "ChargeKogeki",
			MeichuOnryo = 0.7,
			-- 成功音。本人が選んだ音は OtoLogic「俊敏13」（Motion-Agility13。https://otologic.jp/free/se/motion-agility01.html 、
			-- CC BY 4.0。採用するときは README のクレジットに出典とライセンスを書く）で、まだ Roblox に登録していない（登録は別承認）。
			-- 登録したら Id にアセット ID を入れる（1 秒案 Ichibyo の第一候補は Mid＝Motion-Agility13-1(Mid).mp3、短縮案 Tanshuku の
			-- 第一候補は Short＝Motion-Agility13-2(Short).mp3。Long は命中と重なるかを比べる候補。#56 の PM判断 2026-11-10）。
			-- Id が nil の間は Daiyaku の登録済みの音（長く響く代役 GuardCounterSeikoNagai。Sounds.luau）を Sound 節の音量で鳴らす。Nagasa は PM が測った添付のファイルの長さ（Mid 約 1.829 秒、
			-- Short 約 1.776 秒）で、Volume と Hajime は仮の値（まだ誰も聞いていない。頭に約 0.1 秒の無音がある）
			SeikoOto = {
				Daiyaku = "GuardCounterSeikoNagai",
				An = {
					Ichibyo = { Id = nil, Volume = 0.8, Hajime = 0, Nagasa = 1.829 },
					Tanshuku = { Id = nil, Volume = 0.8, Hajime = 0, Nagasa = 1.776 },
				},
			},
			-- 成功の合図の閃き。受けた手の先の少し前に、斜めの細い線を一瞬伸ばして消す（体と顔を覆わない太さ）
			Sen = {
				TeMae = 0.3,
				Mae = 0.9,
				Takasa = 0.1,
				Katamuki = 55,
				Nagasa = 4.2,
				Hajime = 0.35,
				Haba = 0.5,
				Nobi = 0.04,
				Nokori = 0.16,
				Toumei = 0.05,
				Iro = { 255, 250, 235 },
				Akarusa = 3,
				Okure = 0.2,
			},
			-- 閃きから上と横へ散って落ちる少しの金属の火花
			Chiri = {
				Kazu = 5,
				Kara = 20,
				Made = 160,
				Mae = 0.35,
				Hayasa = 11,
				Juryoku = 30,
				Nagasa = 0.55,
				Futosa = 0.07,
				Nokori = 0.2,
				Iro = { 255, 225, 170 },
			},
			-- 溜めの間は、閃きが消える頃から振り出しまで、腕の軌跡を細く薄く出すだけ
			Tame = {
				Kara = 0.16,
				Haba = 0.4,
				Toumei = 0.55,
				Nokori = 0.1,
				Akarusa = 1,
			},
			Yaku = {
				-- 刃。水色の細く鋭い弧（頭の上から前の地面へ）
				Shuriken = {
					Saki = 0.03,
					Hirogari = 0.04,
					Nokori = 0.12,
					Haba = 1.4,
					Shin = 0.4,
					Toumei = 0.4,
					ShinToumei = 0,
					Iro = { 70, 175, 255 },
					ShinIro = { 235, 248, 255 },
					Akarusa = 4,
					Kiseki = { Nokori = 0.18, Akarusa = 2.2 },
					AuraIro = { 170, 225, 255 },
					AuraFukurami = 0,
				},
				-- 酉花。紫に毒の緑の芯の、薄く細い弧を長めに残す（毒の軌跡）
				Doku = {
					Saki = 0.03,
					Hirogari = 0.06,
					Nokori = 0.3,
					Haba = 1.2,
					Shin = 0.3,
					Toumei = 0.6,
					ShinToumei = 0.25,
					Iro = { 140, 65, 225 },
					ShinIro = { 200, 255, 160 },
					Akarusa = 2.2,
					Kiseki = { Nokori = 0.3, Akarusa = 1.6 },
					AuraIro = { 175, 245, 130 },
					AuraFukurami = 0,
				},
				-- 巻物。紙の白い芯に桃色の、太めの弧
				Makimono = {
					Saki = 0.03,
					Hirogari = 0.05,
					Nokori = 0.18,
					Haba = 1.8,
					Shin = 0.7,
					Toumei = 0.35,
					ShinToumei = 0.05,
					Iro = { 255, 150, 190 },
					ShinIro = { 255, 244, 214 },
					Akarusa = 2.4,
					Kiseki = { Nokori = 0.2, Akarusa = 1.6 },
					AuraIro = { 255, 200, 220 },
					AuraFukurami = 0,
				},
				-- 護符。紙の白い芯に狐火の橙
				Gofu = {
					Saki = 0.03,
					Hirogari = 0.05,
					Nokori = 0.18,
					Haba = 1.8,
					Shin = 0.7,
					Toumei = 0.35,
					ShinToumei = 0.05,
					Iro = { 255, 138, 36 },
					ShinIro = { 255, 244, 214 },
					Akarusa = 2.4,
					Kiseki = { Nokori = 0.2, Akarusa = 1.6 },
					AuraIro = { 255, 190, 120 },
					AuraFukurami = 0,
				},
				-- 絵筆。紙の白い芯に紫
				Efude = {
					Saki = 0.03,
					Hirogari = 0.05,
					Nokori = 0.18,
					Haba = 1.8,
					Shin = 0.7,
					Toumei = 0.35,
					ShinToumei = 0.05,
					Iro = { 170, 90, 255 },
					ShinIro = { 255, 244, 214 },
					Akarusa = 2.4,
					Kiseki = { Nokori = 0.2, Akarusa = 1.6 },
					AuraIro = { 215, 180, 255 },
					AuraFukurami = 0,
				},
				-- 太極拳。白い芯に黄
				Taikyoku = {
					Saki = 0.03,
					Hirogari = 0.05,
					Nokori = 0.18,
					Haba = 1.8,
					Shin = 0.7,
					Toumei = 0.35,
					ShinToumei = 0.05,
					Iro = { 226, 164, 40 },
					ShinIro = { 255, 244, 214 },
					Akarusa = 2.4,
					Kiseki = { Nokori = 0.2, Akarusa = 1.6 },
					AuraIro = { 250, 224, 150 },
					AuraFukurami = 0,
				},
				-- 石舟斎。白く細い弧を速く広げてすぐ消す（細く切れる斬撃）
				Katana = {
					Saki = 0.02,
					Hirogari = 0.03,
					Nokori = 0.09,
					Haba = 0.9,
					Shin = 0.3,
					Toumei = 0.35,
					ShinToumei = 0,
					Iro = { 200, 225, 255 },
					ShinIro = { 255, 255, 255 },
					Akarusa = 5,
					Kiseki = { Nokori = 0.14, Akarusa = 2.6 },
					AuraIro = { 235, 245, 255 },
					AuraFukurami = 0,
				},
				-- 金鬼。焼けた鉄の色の太い弧を長めに残す（重い刃の軌道。C4 参考案の Ko の Futosa 1.5 倍が掛かる）
				Zanbato = {
					Saki = 0.04,
					Hirogari = 0.06,
					Nokori = 0.2,
					Haba = 1.9,
					Shin = 0.55,
					Toumei = 0.3,
					ShinToumei = 0.05,
					Iro = { 255, 120, 50 },
					ShinIro = { 255, 235, 200 },
					Akarusa = 3.5,
					Kiseki = { Nokori = 0.24, Akarusa = 2.2 },
					AuraIro = { 255, 200, 150 },
					AuraFukurami = 0,
				},
			},
			-- 刃は正面の爪痕（#428 の PM判断 2026-12-08。本人「地味なので正面に爪痕みたいなエフェクトが武器を振った時にばんって出て」。
			-- 前への鋭い炸裂 Sakuretsu から置き換えた。Sakuretsu は選べる種類として残す）。石舟斎と金鬼は周り一周の判定に合わせた地面の
			-- 衝撃の輪（2026-12-17。金鬼の地面の破片 Hahen から置き換えた）。酉花は弧だけ
			Koka = { Shuriken = "Tsumeato", Katana = "Shogeki", Zanbato = "Shogeki" },
			Sakuretsu = {
				Kazu = 5,
				Hirogari = 0.7,
				Moto = 2,
				Kara = 0.6,
				Made = 1,
				MadeHashi = 0.7,
				Uki = 0.4,
				Agari = 12,
				Haba = 0.7,
				Nobi = 0.06,
				Nokori = 0.16,
				Toumei = 0.1,
				Iro = { 70, 175, 255 },
				ShinIro = { 240, 250, 255 },
			},
			-- 爪痕。判定の時刻に、太い裂け目 4 本を扇の幅いっぱいに斜めに並べて一度に出し、少し保ってから細らせて消す。
			-- 刃の青白い色（真ん中が白く、尖った両端が水色）。空振りでも出す。値は見た目の仮の値で、画面で確かめていない
			Tsumeato = {
				Kazu = 4,
				Naname = 65,
				Kara = 0.25,
				Made = 0.8,
				Mijikai = 2,
				Uki = 0.3,
				Takasa = 3.2,
				Haba = 1.5,
				Tamotsu = 0.1,
				Nokori = 0.32,
				Toumei = 0.05,
				Iro = { 70, 175, 255 },
				ShinIro = { 235, 248, 255 },
			},
			Hahen = {
				Kazu = 6,
				Hirogari = 0.7,
				Kara = 0.45,
				Made = 0.8,
				Okisa = 0.7,
				OkisaSaisho = 0.35,
				Agari = 1.6,
				Tobi = 0.8,
				Kaiten = 140,
				Nokori = 0.32,
				Iro = { 92, 84, 76 },
			},
			-- 命中の光。当てた体を武器種の色で一瞬光らせる（敵の予兆の光を長く隠さない秒）
			Meichu = {
				Shuriken = { Iro = { 150, 215, 255 }, Toumei = 0.25, Nokori = 0.1 },
				Doku = { Iro = { 150, 255, 110 }, Toumei = 0.3, Nokori = 0.12 },
				Katana = { Iro = { 255, 255, 255 }, Toumei = 0.2, Nokori = 0.08 },
				Zanbato = { Iro = { 255, 170, 90 }, Toumei = 0.25, Nokori = 0.12 },
				Makimono = { Iro = { 255, 190, 215 }, Toumei = 0.25, Nokori = 0.1 },
				Gofu = { Iro = { 255, 180, 100 }, Toumei = 0.25, Nokori = 0.1 },
				Efude = { Iro = { 215, 180, 255 }, Toumei = 0.25, Nokori = 0.1 },
				Taikyoku = { Iro = { 250, 214, 120 }, Toumei = 0.25, Nokori = 0.1 },
			},
			-- 最初に当てた1体で重ねる音。刃だけ低い炸裂を足す（ほかは武器種の命中の音だけ。4 人とも違う音になる）
			MeichuOto = { Shuriken = "ZanbatoHit" },
		},
	},

	-- 緊急回避。ガード中に方向を入れて出す。後隙の計算は KinkyuKaihi.luau にある
	KinkyuKaihi = {
		Distance = 14, -- 動く距離（スタッド）
		Duration = 0.3, -- 動いている秒数
		Invulnerable = 0.3, -- 始めてから無敵の秒数
		Recovery = 0.1, -- 1回目の後隙（秒）
		RecoveryPerChain = 0.15, -- 続けて出すたびに後隙へ足す秒数
		MaxRecovery = 0.55, -- 後隙の上限（秒）
		ChainDecay = 0.6, -- 続けた回数が1つ減るまでの秒数（前の回避を始めてから数える）
	},

	-- プレイヤーの被ダメージ。無敵・反応・防御の軽減・押し戻す向きの判定は Damage.luau が計算する
	Damage = {
		FlinchImmunity = 1, -- のけぞりが明けてから、次の攻撃でのけぞらない秒数（囲まれての連続ののけぞりを防ぐ）
		-- 気絶が明けてから（起こされてからも）、次の気絶を受けない秒数（#108。気絶のつなぎ合わせで動けないままにしない。仮の値）。
		-- この間に受けた気絶の攻撃はのけぞりの扱いになる
		KizetsuImmunity = 8,
		GetUpInvulnerable = 0.8, -- 起き上がった後の無敵の秒数。ダウンと起き上がりの間も無敵
		-- 地上でのけぞったときに、攻撃した側から離れる向きへ押し戻す距離（スタッド）と秒数（#99 の PM判断 2026-10-23 の仮値）。
		-- のけぞりを始めた当たりだけで押す（のけぞらない間・鬼神化・ガード・無敵では押さない）。秒数はのけぞり（Action 節の
		-- Flinch）より短くし、動けない時間を延ばさない
		OshimodoshiDistance = 0.5,
		OshimodoshiDuration = 0.12,
	},

	-- 刃の攻撃の見た目の派手な版（#49 の PM判断 2026-10-30 23:32「刃の軌跡を、さらに派手でスタイリッシュに仕上げる」）。
	-- サーバーが出す C4 の煙玉の炸裂の芯・C6 の締めの衝撃の輪（Combat/Vfx）と、クライアントが出す命中の印（HibanaController）と
	-- 投げた手裏剣の残光（NageShurikenController）。workspace の Attribute の KisekiHade が false なら今までの見た目に戻す（決め方は
	-- HibanaHade.luau。印の数の上限は Hibana 節のまま）。C4 の煙玉は、Attribute の KemuriChosei が false なら重なりを抑える前の版
	-- （KemuriKyu）にする。命中の印は、通常の段が小さい筆の飛沫、締めは同じ技の1回の締めで最初の1体だけ大きな飛沫と筆の輪、
	-- ほかの体は少し大きい飛沫にして、連撃と締めの対比を付けつつ、群れを薙いだときに当たった体ごとの強い光で刃を覆わない。
	-- 命中の筋と一閃（棒の線）は出さない（#49 の PM判断 2026-11-01 09:40。本人「敵に攻撃を与えた時の、線みたいなのが不自然」
	-- 「光るのはいい」）。ShimeWaza は締めの判定を持つ技（武器種・行動・段）で、その技の一番遅い時刻の判定（同じ時刻の判定は
	-- どれも）を締めにする（6段目、C1〜C6。C3 は追い打ちの3回目、C5 は3回目の8方向、C6 は締めの球）。衝撃の輪と煙は判定の
	-- 半径の中に収める。秒は命中してから出すので攻撃の速さで伸び縮みさせない
	HibanaHade = {
		ShimeWaza = {
			Shuriken = {
				Attack = { [6] = true },
				ChargeKogeki = { [1] = true, [2] = true, [3] = true, [4] = true, [5] = true, [6] = true },
				-- ガードカウンターの返し（#56 の PM判断 2026-10-31 09:24「確定命中火花」。段は GuardCounter.STEP）
				GuardCounter = { [1] = true },
			},
			-- 酉花。判定は手裏剣セットと同じなので締めも同じ
			Doku = {
				Attack = { [6] = true },
				ChargeKogeki = { [1] = true, [2] = true, [3] = true, [4] = true, [5] = true, [6] = true },
				GuardCounter = { [1] = true },
			},
			-- 刀セットと斬馬刀セットも同じ並びで締める（#141）
			Katana = {
				Attack = { [6] = true },
				ChargeKogeki = { [1] = true, [2] = true, [3] = true, [4] = true, [5] = true, [6] = true },
				GuardCounter = { [1] = true },
			},
			Zanbato = {
				Attack = { [6] = true },
				ChargeKogeki = { [1] = true, [2] = true, [3] = true, [4] = true, [5] = true, [6] = true },
				GuardCounter = { [1] = true },
			},
			Makimono = {
				Attack = { [6] = true },
				ChargeKogeki = { [1] = true, [2] = true, [3] = true, [4] = true, [5] = true, [6] = true },
				GuardCounter = { [1] = true },
			},
			Gofu = {
				Attack = { [6] = true },
				ChargeKogeki = { [1] = true, [2] = true, [3] = true, [4] = true, [5] = true, [6] = true },
				GuardCounter = { [1] = true },
			},
			Efude = {
				Attack = { [6] = true },
				ChargeKogeki = { [1] = true, [2] = true, [3] = true, [4] = true, [5] = true, [6] = true },
				GuardCounter = { [1] = true },
			},
			Taikyoku = {
				Attack = { [6] = true },
				ChargeKogeki = { [1] = true, [2] = true, [3] = true, [4] = true, [5] = true, [6] = true },
				GuardCounter = { [1] = true },
			},
		},
		-- 酉花の毒の見た目の色（#141 の PM判断 2026-11-01 16:07。トリカブトの紫と毒の緑。見た目の値で、画面で確かめて詰める）
		Doku = {
			KemuriIro = { 105, 190, 80 },
			KemuriUchiIro = { 90, 45, 135 },
			KemuriShinIro = { 200, 255, 140 },
			ZankoIro = { 125, 235, 95 },
			ZankoShimeIro = { 190, 110, 255 },
		},
		-- C4 の煙玉。今までの灰色の玉より濃く始め、中に暗い玉を足して炸裂の芯（閃光）を見せる。外の玉の消える秒は今までと同じ。
		-- #49 の PM判断 2026-10-31 11:45「C4の近いカメラで重なる不透明な芯／煙の密度だけを比較調整」で、2026-10-31 の Studio の
		-- 止めた画（下忍 8 体、0.29 秒）で刃の体全体を覆っていた所だけを絞った（前の値は KemuriKyu）。刃の体の周り 2 スタッドに
		-- 玉の縁を入れない（前は外と内の玉が中心から 1.32 の所に直径 3 で出て、内の暗い玉は直径 4.84 で 3.3 まで広がり、刃の足と腰に
		-- 重なった。今は中心から 3.52 に出し、内の玉は直径 3.96 で 4.18 まで）。外の玉を透明度 0.15 から 0.3、内の暗い玉を 0.1 から
		-- 0.35 にして、内の玉は 0.45 から 0.25 秒で消し、炸裂の芯は 0.14 から 0.09 秒で消す。
		-- 外の玉の縁が届く所（判定の半径の 0.96 倍）・炸裂の芯の
		-- 出始め（直径 2 の不透明）は変えない。芯から散る金の筋 8 本は #49 の PM判断 2026-11-01 09:40 で消し、代わりに芯から大きな
		-- 筆の輪（Hamon.Kemuri）を広げる
		Kemuri = {
			Tama = 12,
			Hajime = 0.32,
			HajimeOkisa = 3,
			Kyori = 0.66,
			Okisa = 0.6,
			Toumei = 0.3,
			Iro = { 215, 215, 222 },
			Uchi = 5,
			UchiKyori = 0.38,
			UchiOkisa = 0.36,
			UchiToumei = 0.35,
			UchiIro = { 112, 110, 124 },
			UchiNokori = 0.25,
			Nokori = 0.45,
			Nuke = 2,
			Shin = 0.7,
			ShinHajime = 2,
			ShinTakasa = 2,
			ShinNokori = 0.09,
			ShinIro = { 255, 228, 175 },
		},
		-- 重なりを抑える前の C4 の煙玉（ac4ff88 の値）。workspace の Attribute の KemuriChosei が false のときだけ使う
		-- （窓口の SetKemuriChosei）。見比べのために残す
		KemuriKyu = {
			Tama = 12,
			Hajime = 0.12,
			HajimeOkisa = 3,
			Kyori = 0.66,
			Okisa = 0.6,
			Toumei = 0.15,
			Iro = { 215, 215, 222 },
			Uchi = 5,
			UchiKyori = 0.3,
			UchiOkisa = 0.44,
			UchiToumei = 0.1,
			UchiIro = { 112, 110, 124 },
			UchiNokori = 0.45,
			Nokori = 0.45,
			Nuke = 0,
			Shin = 0.7,
			ShinHajime = 2,
			ShinTakasa = 2,
			ShinNokori = 0.14,
			ShinIro = { 255, 228, 175 },
		},
		-- C6 の締めの衝撃。今までの細い白い輪を、太い金の輪と後を追う白い細い輪にする
		Shogeki = {
			Wa = 16,
			Haba = 1.1,
			Atsumi = 0.25,
			Hajime = 0.2,
			Toumei = 0.05,
			Iro = { 255, 228, 150 },
			Nokori = 0.25,
			Nami = 12,
			NamiHaba = 0.4,
			NamiSoto = 0.8,
			NamiToumei = 0.3,
			NamiIro = { 255, 255, 255 },
			NamiOkure = 0.04,
		},
		-- 投げた手裏剣の残光。120 スタッド/秒で 5 スタッドは約 0.04 秒分。締めの判定の手裏剣（C5 の3回目）は金で長く
		Zanko = {
			Nagasa = 5,
			ShimeNagasa = 7,
			Haba = 0.9,
			Toumei = 0.25,
			Hikari = 1,
			Iro = { 190, 225, 255 },
			ShimeIro = { 255, 205, 110 },
		},
		-- 命中の印（#632）。筆の飛沫で当たりを、飛沫と筆の輪で締めを見せる。白く光り、武器種の色になって、濃い色が残って消える。
		-- 通常の段は小さく、締めの最初の1体は大きく、ほかの締めの体はその間。敵を隠さないよう、飛沫は下忍の体（高さ 5）より
		-- 小さくし、大きく広がるのは中の空いた輪だけにする。Funbari は上忍・首領が押し戻されずに耐えた時（琥珀）、TekiGuard は
		-- 敵がガードで防いだ時（青白）の筆の輪
		Hamon = {
			Tsujo = { Shibuki = { 1.6, 3.2 }, Nokori = 0.15, Akarusa = 1.25 },
			Shime = { Shibuki = { 2, 4.2 }, Nokori = 0.17, Akarusa = 1.25 },
			Akusento = { Shibuki = { 2.6, 5 }, Enso = { 2, 6.8 }, Nokori = 0.22, Akarusa = 1.25 },
			Kemuri = { Enso = { 3, 16 }, Nokori = 0.26, Akarusa = 2, Iro = { 255, 210, 120 } },
			Funbari = { Enso = { 1.4, 4.8 }, Nokori = 0.2, Akarusa = 1.25, Iro = { 255, 205, 90 } },
			TekiGuard = { Enso = { 1.8, 5 }, Nokori = 0.2, Akarusa = 1.25, Iro = { 185, 225, 255 } },
		},
	},

	-- 攻撃判定の形。形の計算は HitShape.luau にある
	Hitbox = {
		Height = 8, -- 通常攻撃の箱の高さ（スタッド）
		ShowShapes = false, -- 判定の形をデバッグ表示するか。窓口の ShowHitbox でも切り替えられる
		ShapeLifetime = 0.3, -- デバッグ表示を残す秒数
	},

	-- 命中の火花（#49 の PM判断 2026-10-30 15:45 の4）。プレイヤーの攻撃が当たったと決まった体の、攻撃元の側に短い火花を出す
	-- （空振りには出さない。描くのは Combat/Vfx.hibana）。まとめて当てたときに部品と複製が増えすぎないよう、1人の攻撃につき
	-- Interval 秒の中で Max 回まで出す（数え方は Hibana.luau）。見た目の値で、遊んで確かめた値ではない
	Hibana = {
		Max = 4,
		Interval = 0.1,
	},

	-- 壊せる物（#564 の的。兵器・灯・罠の置物）に攻撃が当たった時の揺れ（#568）。描くのは OkimonoEgakuController。当たるたびに
	-- 模型を Haba スタッドの横ずれで Kaisu 回、Kankaku 秒ごとに揺らして元へ戻す。見た目の値で、遊んで確かめた値ではない
	MatoYure = {
		Haba = 0.35,
		Kaisu = 4,
		Kankaku = 0.035,
	},

	-- 骨の体の待機の姿（#143 の PM判断 2026-11-04 07:34。Taiki.luau と TaikiController）。新しいアニメの公開なしで、止まっている間だけ骨を書いて姿を作る。
	-- Byo は度合いを寄せる秒、Hayasa はこれより速いと待機にしない速さ（スタッド/秒）、ActionGendo はこれより重い行動のモーションが流れていたら待機にしない重み、
	-- Iki は腰の上下の幅（スタッド）と周期（秒）、Hone は書く骨の名前（無い体には描かない）。姿はどれも画面で決めた見た目の仮の値で、判定には関係しない。
	-- カルマは足をそろえ気味に立ち、顔を少し上げて傾け、鎌は手の中で前へ寝かせる。アウンとアトザは足を開いて膝を少しだけ曲げ、棍棒を右手で低く前へ下げる。
	-- 酉花は半身に構え、左手を前へ、手裏剣の右手を腰の横に引く
	Taiki = {
		Byo = 0.18,
		Hayasa = 1.2,
		ActionGendo = 0.05,
		Iki = { Haba = 0.018, Shuki = 2.8 },
		Hone = {
			"Hips",
			"Spine02",
			"Spine01",
			"Spine",
			"neck",
			"Head",
			"LeftShoulder",
			"LeftArm",
			"LeftForeArm",
			"LeftHand",
			"RightShoulder",
			"RightArm",
			"RightForeArm",
			"RightHand",
			"LeftUpLeg",
			"LeftLeg",
			"LeftFoot",
			"LeftToeBase",
			"RightUpLeg",
			"RightLeg",
			"RightFoot",
			"RightToeBase",
		},
		Poses = {
			Karma = {
				Koshi = { 0, -0.05, 0 },
				KoshiKaiten = { 2, -10, -2 },
				Mune = { 0, 4, 0 },
				Atama = { 7, 12, -5 },
				Hidari = {
					Ude = { -0.3, -0.95, 0 },
					Hiji = { -0.22, -0.9, 0.35 },
					Te = { -0.15, -0.9, -0.1 },
					Buki = { -0.12, -0.3, 0.95 },
				},
				Migi = { Ude = { 0.28, -0.96, 0 }, Hiji = { 0.14, -0.96, 0.22 }, Te = { 0.1, -0.97, 0.2 } },
				HidariAshi = { Oku = { -0.3, 0.18 }, Tsumasaki = -12 },
				MigiAshi = { Oku = { 0.42, -0.12 }, Tsumasaki = 20 },
			},
			Torika = {
				Koshi = { 0, -0.26, 0 },
				KoshiKaiten = { -3, -24, 2 },
				Mune = { -2, 7, 0 },
				Atama = { 3, 6, -3 },
				Hidari = { Ude = { -0.5, -0.72, 0.48 }, Hiji = { 0.1, 0.35, 0.93 }, Te = { 0.12, 0.45, 0.88 } },
				Migi = { Ude = { 0.55, -0.72, -0.42 }, Hiji = { -0.1, -0.25, 0.96 }, Te = { -0.15, -0.1, 0.98 } },
				HidariAshi = { Oku = { -0.2, 0.48 }, Tsumasaki = -8, Hiza = 0.15 },
				MigiAshi = { Oku = { 0.42, -0.4 }, Tsumasaki = 38 },
			},
			Aun = {
				Koshi = { 0, -0.16, 0 },
				KoshiKaiten = { 5, 0, 0 },
				Mune = { -1, 0, 0 },
				Atama = { 0, 0, 0 },
				Hidari = { Ude = { -0.55, -0.83, 0.05 }, Hiji = { -0.25, -0.9, 0.35 }, Te = { -0.15, -0.9, 0.4 } },
				Migi = {
					Ude = { 0.42, -0.9, 0 },
					Hiji = { 0.25, -0.9, 0.35 },
					Te = { 0.25, -0.9, 0.3 },
					Buki = { 0.42, -0.22, 0.88 },
				},
				HidariAshi = { Oku = { -0.62, 0.28 }, Tsumasaki = -18 },
				MigiAshi = { Oku = { 0.62, -0.2 }, Tsumasaki = 22 },
			},
			Atoza = {
				Koshi = { 0, -0.16, 0 },
				KoshiKaiten = { 5, 0, 0 },
				Mune = { -1, 0, 0 },
				Atama = { 0, 0, 0 },
				Hidari = { Ude = { -0.55, -0.83, 0.05 }, Hiji = { -0.25, -0.9, 0.35 }, Te = { -0.15, -0.9, 0.4 } },
				Migi = {
					Ude = { 0.42, -0.9, 0 },
					Hiji = { 0.25, -0.9, 0.35 },
					Te = { 0.25, -0.9, 0.3 },
					Buki = { 0.42, -0.22, 0.88 },
				},
				HidariAshi = { Oku = { -0.62, 0.28 }, Tsumasaki = -18 },
				MigiAshi = { Oku = { 0.62, -0.2 }, Tsumasaki = 22 },
			},
		},
	},

	-- 石舟斎と金鬼の構え（KamaeController。#141）。待機の構えと走りの構えへ移る秒（中継の姿のある武器種は、中継まで半分、そこから半分）と、走りの構えに入る速さと戻す速さ（スタッド/秒）
	Kamae = {
		FadeTachi = 0.28,
		FadeHashiri = 0.15,
		MoveSpeed = 3,
		StopSpeed = 1.5,
	},

	-- 空中の腕（#141 の PM判断 2026-11-02 17:42。腕は体の横へ、足と胴は標準のジャンプのまま）。画と値で決めた見た目の値で、遊んで
	-- 確かめた値ではない。OmomiBai は 2 なので、標準の落下が待機へ半分移るまで腕は体の横のまま
	KuchuUde = {
		UdeSoto = 0.42,
		UdeMae = -0.05,
		HijiSoto = 0.28,
		HijiMae = -0.25,
		OmomiBai = 2,
	},

	-- カメラのすぐ手前の下忍を自分の画面でだけ薄くする（#179。TemaeTomei.luau）。カメラはプレイヤーから約 13.4 スタッド。
	-- プレイヤーより Mae 以上手前で、カメラから Kin で Tomeido まで、En で 0 まで薄い。Hayasa は 1 秒に変わる薄さ、Kankaku は
	-- 探し直す秒。画で決めた見た目の値で、遊んで確かめた値ではない
	TemaeTomei = {
		Yuko = true,
		Kin = 7,
		En = 12.5,
		Mae = 2,
		Tomeido = 0.8,
		Hayasa = 4,
		Kankaku = 0.1,
		Kie = 0.35, -- 倒れた体を、サーバーが消すこの秒だけ前から薄れさせる
		-- 画面の上で自分の体に重なる、手前の味方（下忍・将・付いてくる人物）の薄さ（#641）。横のずれが Naka スタッドまでは Tomeido、Soto で 0。
		-- 上下は Tate まで、自分より Mae 以上手前の体だけ
		Mikata = { Tomeido = 0.7, Naka = 1, Soto = 2, Tate = 4, Mae = 0.5 },
	},

	-- 自分の体力のゲージの、減った分の残像と数の弾み（TairyokuZanzo。#637 の PM判断 2026-12-25）。Iro と Toumei は残像の色と透け具合、
	-- Hazumu は数を弾ませる、一度に減った割合の下限、Hazumi と HazumiByo は弾みの大きさと、元へ戻る秒
	TairyokuZanzo = {
		Iro = { 255, 230, 168 },
		Toumei = 0.1,
		Hazumu = 0.08,
		Hazumi = 1.25,
		HazumiByo = 0.22,
	},

	-- カメラから自分の体を遮る蔵の部品を、本人の画面でだけ透かす（#184 の PM判断 2026-11-11 の案 B。切れば元に戻る比較。
	-- KuraSukashi.luau）。Tomeido は透かしたときの薄さ、Hayasa は 1 秒に変わる薄さ、ModoshiMachi は遮らなくなってから戻し始める
	-- までの秒、Kankaku は判定し直す秒、SotoYoyu は 1 棟をまとめた箱を外へ広げるスタッド（先に絞るためだけの値）。
	-- Ten は体の点（Yoko はカメラから見た右、Takasa は体の中心からの高さ。カメラからこの点への線分を部品が遮るかを見る）。
	-- 体は全高 5 で、頭・胴・足元と両肩を見る。画を見る前に置いた値で、遊んで確かめた値ではない
	-- TekiHani は、蔵の中の敵も見えるように透かす、自分の体からの水平の距離（#239。0 は敵を見ない）。TekiKazu は 1 棟で見る敵の数の上限
	-- MakuNuno は陣幕の布の部品の名前、MakuSoe は布と一緒に透かす部品の名前（#616。末尾の数字は除いて比べる。どの区画でも同じ）
	KuraSukashi = {
		Yuko = true,
		Tomeido = 0.75,
		Hayasa = 4,
		ModoshiMachi = 0.3,
		Kankaku = 0.1,
		SotoYoyu = 1,
		Ten = {
			{ Yoko = 0, Takasa = 2 },
			{ Yoko = 0, Takasa = 0 },
			{ Yoko = 0, Takasa = -2 },
			{ Yoko = 1, Takasa = 0.5 },
			{ Yoko = -1, Takasa = 0.5 },
		},
		TekiHani = 20,
		TekiKazu = 8,
		MakuNuno = "Maku",
		MakuSoe = { "MakuObi", "MakuMon", "MakuKushi", "Suji", "Mon" },
	},

	-- 石舟斎の奥義の見た目（#141 #106 の PM判断 2026-11-02 17:53。形と予定は MutoDoriMitame.luau、描くのはクライアントの MutoDoriController）。
	-- 足もとの半球の判定と同じ半径の輪郭（地際の輪と奥側の薄い弧）を出し、判定ごとにその内側を斬撃の弧が走る。どれも自分の画面だけの部品で、複製しない。
	-- 弧は芯と外の光の2層（Haba と KasaHaba は判定の半径に収める太さ）で、連斬の弧の円の中心は足もとから Mune の高さ、地面を回る輪は WaAge の高さ。走り出してから Hashiri 秒で先が端へ着き、尾が Okure 秒遅れて
	-- 追い、消えるまで細くなる。部品は1回の奥義で先に作って使い回し、同時に走る弧は KoMax まで。カメラから Chikai より近い弧は
	-- 太さを ChikaiHaba 倍まで細くする（手前の弧が画面を塞がない）。OtoKankaku は連斬の振りの音を鳴らす判定の間隔（回）。
	-- ShinIro・KasaIro・ShinToumei は光の刃（Ken）の芯と外の光の色と、芯の透明度（斬撃の弧の色は MutoDoriController の頭の定数）。
	-- Ren は連斬の弧で、判定ごとに Kazu 本を、Kaikaku 度開いて、Kaiten 度ずつ向きを回して（黄金角。周りに偏らない）、判定の半径に
	-- 対する Hankei の割合の半径と、Keisha の度の傾きを順に使う。割合の上限は Mune と外の光の太さの半分を足して半径に収まる所まで。
	-- Uchiage は打ち上げの弧で、打ち上げの半径の縁の地面を回る WaKazu 本と、下から斬り上げる NoboriKazu 本（NoboriKakudo 度まで）。
	-- Shime は最後の一撃の弧で、半球の中心を通る大きな円の上半分を、Kiri の向き（Muki 度）と傾き（Keisha 度。0 が縦）ごとに一斉に走らせる
	-- （#582。交わる所が一瞬光る）。本数は KoMax まで。
	-- Rinkaku は輪郭（#582。前の水色の半透明の面・足もとの板・骨組みの線は外した）で、地際の輪を Bun 本の弧に分けて描く。発生の間に大きさを
	-- Hajime の割合から広げ、判定のたびに Akarusa の明るさから AkarusaByo 秒で戻し、最後の一撃から Kie 秒で切れて消える。
	-- 輪郭と斬撃の色・太さ・札・粒の値は MutoDoriController の頭の定数。値は見た目の値で、画面で確かめた値ではない
	MutoDoriMitame = {
		Mune = 3.5,
		WaAge = 0.4,
		Hashiri = 0.07,
		Okure = 0.03,
		KoMax = 16,
		OtoKankaku = 2,
		Chikai = 12,
		ChikaiHaba = 0.2,
		ShinIro = { 245, 252, 255 },
		-- 銀の筆の下に敷く墨藍（#649。明るい空と草の上でも縁が読める）。前は水色 { 90, 215, 225 }、銀白 { 200, 215, 238 }
		KasaIro = { 44, 50, 74 },
		ShinToumei = 0.05,
		Ren = {
			Kazu = 3,
			Kaikaku = 150,
			Kaiten = 137.5,
			Hankei = { 0.8, 0.55, 0.7, 0.45 },
			Keisha = { 18, 64, 36, 80, 26, 52 },
			Haba = 0.9,
			KasaHaba = 2,
			Nokori = 0.17,
		},
		Uchiage = {
			WaKazu = 4,
			NoboriKazu = 4,
			NoboriKakudo = 75,
			Haba = 1.2,
			KasaHaba = 3,
			Nokori = 0.2,
		},
		Shime = {
			Kiri = {
				-- 12 本を同時に走らせると白い線の束に見えたので、6 本を少しずつ遅らせる（#649。最後の 1 本が一番太い）
				{ Muki = 15, Keisha = 0 },
				{ Muki = 125, Keisha = 15 },
				{ Muki = 215, Keisha = 25 },
				{ Muki = 310, Keisha = 8 },
				-- 敵のいる高さを横切る低い斬撃（Keisha 0 が垂直）。Codex の講評「締めが連斬の続きに見える」で足した
				{ Muki = 45, Keisha = 82 },
				{ Muki = 0, Keisha = 78 },
			},
			Haba = 2.6,
			KasaHaba = 4,
			Nokori = 0.42,
		},
		Rinkaku = {
			Bun = 6,
			Hajime = 0.35,
			Akarusa = 2,
			AkarusaByo = 0.09,
			Kie = 0.3,
		},
		-- 刀を半球状に振り回す（本人の 2026-11-03「剣を半球状に振り回すやつ」）。連斬の間に体を Kaiten 回まわし、刀の仰角を Hiku〜Taka 度の間で
		-- Nami 回上げ下げして、切っ先の光で半球をなぞる。Mae は最初の判定の何秒前から、Ato は連斬の最後の判定の何秒後まで回すか。
		-- UdeKakudo は体の正面から刀までの水平の角度（度）。Ire は腕を書く重みを入れる秒と抜く秒。Tsuba と Nagasa は手から剣気の根元と先までの
		-- 距離（#649。前は半球の面まで伸びる光の棒で、線に見えた）、Haba・KasaHaba は銀の筆と下に敷く墨藍の筆の幅、KasaToumei は墨藍の
		-- 透明度。Ato2 は剣気が通った跡の残る秒で、AtoToumei は跡の透明度。どれも見た目の値
		Ken = {
			Kaiten = 3,
			Nami = 5,
			Hiku = 5,
			Taka = 80,
			UdeKakudo = 60,
			Mae = 0.1,
			Ato = 0.09,
			Ire = 0.1,
			Tsuba = 3,
			Nagasa = 11,
			Haba = 1.1,
			KasaHaba = 1.5,
			KasaToumei = 0.45,
			Ato2 = 0.12,
			AtoToumei = 0.45,
		},
	},

	-- 敵将の技を派手にする共通の層（#506。わいへい 2026-12-11「伊賀4の敵武将の攻撃エフェクト、もっと派手にして。シンプル過ぎる」）。
	-- 人物ごとの型の見た目（Enshutsu）の上に、Jinbutsu に行のある人物（キャラクター ID。型は Kata 節の Kojin・MikataKojin から引く）の
	-- 型だけに足す。行の無い人物は今までどおり。計算は KataHade.luau、描くのはクライアントの KataHadeKaki.luau（型の見た目と同じ
	-- KataEnshutsuController から呼ぶ）、当たりの印はサーバーの Combat/KataHadeAtari.luau。判定・威力・型の秒・人物の型の形は変えない。
	-- 型の Enshutsu の無い型（狙撃・祝詞など）には出ない。どれも見た目の仮の値で、遊んで確かめた値ではない。
	-- Dan は技の重さ（型の Charge がチャージ、MusouHatsudo が乱舞、ほかは通常）ごとの値:
	-- - 予兆（予備動作の間）: Aura は体から昇る光の粒の 1 秒の数、AuraOkisa はその大きさ、Atsume は体へ集まる粒の 1 秒の数（予備動作の
	--   終わりへ向けて増える）、Hikari は体の明かりの明るさ、Tsuzuku は当たりの間も残す光の粒の割合（0 なら発動で止める）
	-- - 発動（予備動作の明け）: Senko は体の閃光の玉の直径、SenkoMae は玉の中心を胸から体の前へずらす距離（負は背中の
	--   側。通常の型は、当たった瞬間の振りを玉で隠さないよう背中の側で光らせる。2026-12-14 本人の「広げて、光の玉もずらす」。
	--   相手の側 +3 は、プレイヤーの後ろから見る普段のカメラで胴に重なった）、Wa は地面に広がる衝撃の輪の、判定の半径に対する割合（判定の外へは
	--   描かない）、Tsuchi は土煙の粒の数
	-- - 当たり（サーバーが当てたと決めた当たりだけ）: Hibana は火花の粒の数、HibanaOkisa はその大きさ。当たった体は HikariByo 秒だけ
	--   人物の色に光る（透明度 HikariToumei）
	-- - Yure は当たりのカメラの揺れの強さ（スタッド。KameraYure 節と同じ形・OS の「動きを減らす」で止まる）。当たった本人は
	--   そのまま、近くのプレイヤーは YureKyori までの距離で 0 へ落とす。今の揺れより弱ければ揺らし直さない
	-- - Hatsudo と Atari は発動と当たりの音（Sounds.luau の登録済みの音。型の Oto の音は今までどおり鳴る）
	-- AtsumeHankei は集まる粒の出る球の半径、HankeiKitei は当たりの形（Hits）の無い型（弾・分身・狙撃で当てる型）の発動の輪の
	-- 半径（#506）、TsuchiIro は土煙の色、SenkoByo・WaByo・HibanaByo は閃光・輪・火花の玉の秒。
	-- AtariMax・AtariAida は 1 体の将が AtariAida 秒の窓の中で出す当たりの印の上限（群れにまとめて当てても数を増やさない）、
	-- OtoAida は当たりの音を鳴らし直さない秒
	KataHade = {
		Dan = {
			Tsujo = {
				Aura = 6,
				AuraOkisa = 2.4,
				Atsume = 8,
				Hikari = 1.5,
				Tsuzuku = 0,
				Senko = 4,
				SenkoMae = -2.5,
				SenkoOku = 3,
				Wa = 0.6,
				Tsuchi = 3,
				Hibana = 5,
				HibanaOkisa = 1.1,
				Yure = 0,
				Hatsudo = { Sound = "KatanaSwing", Volume = 0.35 },
				Atari = { Sound = "Hit", Volume = 0.45 },
			},
			Charge = {
				Aura = 12,
				AuraOkisa = 3.4,
				Atsume = 16,
				Hikari = 3,
				Tsuzuku = 0,
				Senko = 7,
				SenkoMae = 0,
				SenkoOku = 4,
				Wa = 0.85,
				Tsuchi = 6,
				Hibana = 8,
				HibanaOkisa = 1.6,
				Yure = 0.25,
				Hatsudo = { Sound = "ZanbatoChargeKogeki", Volume = 0.6 },
				Atari = { Sound = "ZanbatoHit", Volume = 0.7 },
			},
			Ranbu = {
				Aura = 18,
				AuraOkisa = 4.4,
				Atsume = 24,
				Hikari = 5,
				Tsuzuku = 0.4,
				Senko = 10,
				SenkoMae = 0,
				Wa = 1,
				Tsuchi = 9,
				Hibana = 12,
				HibanaOkisa = 2,
				Yure = 0.35,
				Hatsudo = { Sound = "Ougi", Volume = 0.7 },
				Atari = { Sound = "ZanbatoHit", Volume = 1 },
			},
		},
		-- 伊賀4 の敵将 6 人（#506 の色）。伊賀1〜3 の将は、行を足すと同じ層が効く。Kiseki は武器の軌跡の見た目（#555。無い人物は
		-- 白い帯のまま。孫市の短銃は振らず、久遠は武器を持たないので無い）。Senko は体の奥に出す
		-- 閃光の絵（瀬織と久遠は太い放射、弁天は波紋、イチヤは細かい飛沫、孫市と凪紗は長い十字）
		Jinbutsu = {
			-- 伊賀1〜3 の敵将 11 人（#557。わいへい 2026-12-15「1〜3 にも広げる」）。乱舞は #549・#552・#553 で作った見た目のまま
			-- （RanbuNashi）。同じ人物の別の出会い（Ato・Jo・Gen・Ren・Sai・Ura）は型の表が同じなので、行は最初の出会いの ID に
			-- だけ書く。咲耶の閃光は十字にしない（本人「白いばってん…ダサい」）
			-- カルマの紫
			Karma = {
				Iro = { { 190, 90, 255 }, { 240, 190, 255 } },
				Tsuyosa = 1,
				Senko = "SHOGEKI_HOSO",
				RanbuNashi = true,
			},
			-- アウンの赤橙
			Aun = { Iro = { { 255, 110, 50 }, { 255, 200, 120 } }, Tsuyosa = 1, RanbuNashi = true },
			-- アトザの青白
			Atoza = { Iro = { { 150, 200, 255 }, { 235, 245, 255 } }, Tsuyosa = 1, Senko = "HAMON", RanbuNashi = true },
			-- 咲耶の桜色。チャージ（口寄せ）には、この層の重い発動と当たりの音を足さない（わいへい 2026-12-15「コハクとさくやの
			-- チャージ攻撃、音なしにしてほしいな。あってなかった」）
			KariSakuya = {
				Iro = { { 255, 150, 190 }, { 255, 225, 235 } },
				Tsuyosa = 1,
				Senko = "HAMON",
				RanbuNashi = true,
				ChargeOtoNashi = true,
			},
			-- 狐白の青白い刃。チャージ（抜き打ち）の音は咲耶と同じ
			KariKohaku = {
				Iro = { { 170, 215, 255 }, { 240, 250, 255 } },
				Tsuyosa = 1,
				Senko = "JUKO",
				RanbuNashi = true,
				ChargeOtoNashi = true,
			},
			-- 岩爺の紫の念
			KariGanzi = {
				Iro = { { 160, 90, 230 }, { 215, 180, 255 } },
				Tsuyosa = 1,
				Senko = "SHOGEKI_HOSO",
				RanbuNashi = true,
			},
			-- 於兎の桃色
			KariOto = {
				Iro = { { 240, 110, 155 }, { 255, 235, 215 } },
				Tsuyosa = 1,
				Senko = "SHOGEKI_HOSO",
				RanbuNashi = true,
				Kiseki = {
					E = "KASURE",
					Iro = { 255, 240, 225 },
					Iro2 = { 235, 105, 150 },
					Jumyo = 0.4,
					Nagasa = 6,
					Futosa = 0.8,
					Haba = 2.4,
				},
			},
			-- 宇迦の狐火の橙と朱
			KariUka = { Iro = { { 255, 150, 40 }, { 236, 70, 34 } }, Tsuyosa = 1, RanbuNashi = true },
			-- 操作キャラクターのネム（#600）。使うのは筆の軌跡だけで、段ごとに WazaMitame 節の筆と同じ色にする
			Nemu = {
				Iro = EFUDE_NIJI,
				Tsuyosa = 1,
				RanbuNashi = true,
				Kiseki = {
					Iro = EFUDE.Momo.Koi,
					Iro2 = EFUDE.Murasaki.Koi,
					Jumyo = 0.14,
					Nagasa = 5,
					Futosa = 0.5,
					Dan = {
						Attack1 = EFUDE.Momo.Koi,
						Attack2 = EFUDE.Daidai.Koi,
						Attack3 = EFUDE.Ki.Koi,
						Attack4 = EFUDE.Midori.Koi,
						Attack5 = EFUDE.Ao.Koi,
						Attack6 = EFUDE.Murasaki.Koi,
						ChargeKogeki1 = EFUDE.Momo.Koi,
						ChargeKogeki2 = EFUDE.Ao.Koi,
						ChargeKogeki3 = EFUDE.Midori.Koi,
						ChargeKogeki4 = EFUDE.Murasaki.Koi,
						ChargeKogeki5 = EFUDE.Daidai.Koi,
						ChargeKogeki6 = EFUDE.Daidai.Koi,
					},
				},
			},
			-- おえんの糸の白金
			KariOen = {
				Iro = { { 255, 225, 150 }, { 255, 250, 235 } },
				Tsuyosa = 1,
				Senko = "HAMON",
				RanbuNashi = true,
				Kiseki = {
					E = "GEN",
					Iro = { 255, 252, 240 },
					Iro2 = { 255, 215, 130 },
					Jumyo = 0.38,
					Nagasa = 5,
					Futosa = 0.8,
				},
			},
			-- コンガの土の橙
			KariKogaBan2 = { Iro = { { 240, 150, 70 }, { 255, 215, 150 } }, Tsuyosa = 1, RanbuNashi = true },
			-- イズナの青い狐火
			KariKogaBan4 = {
				Iro = { { 90, 170, 255 }, { 190, 230, 255 } },
				Tsuyosa = 1,
				Senko = "HAMON",
				RanbuNashi = true,
			},
			-- 孫市の橙
			KariMagoichi = {
				Iro = { { 255, 150, 40 }, { 255, 220, 120 } },
				Tsuyosa = 1,
				Senko = "JUKO",
				DanBetsu = { Tsujo = eShuyakuTsujo({ 255, 170, 90 }), Charge = eShuyaku({ 255, 170, 80 }) },
			},
			-- 弁天の金と朱
			KariBenten = {
				Iro = { { 255, 205, 70 }, { 235, 60, 40 } },
				Tsuyosa = 1,
				DanBetsu = { Tsujo = eShuyakuTsujo({ 255, 205, 96 }), Charge = eShuyaku({ 255, 190, 90 }) },
				Senko = "HAMON",
				Kiseki = {
					E = "GEN",
					Iro = { 255, 240, 190 },
					Iro2 = { 255, 170, 40 },
					Jumyo = 0.38,
					Nagasa = 5,
					Futosa = 0.8,
					Haba = 2.4,
				},
			},
			-- 久遠の青い鬼火
			KariKuon = {
				Iro = { { 80, 150, 255 }, { 170, 220, 255 } },
				Tsuyosa = 1,
				DanBetsu = { Tsujo = eShuyakuTsujo({ 120, 180, 255 }), Charge = eShuyaku({ 120, 180, 255 }) },
			},
			-- 瀬織の紫
			KariSeori = {
				Iro = { { 170, 80, 255 }, { 220, 170, 255 } },
				Tsuyosa = 1,
				DanBetsu = { Tsujo = eShuyakuTsujo({ 190, 150, 240 }), Charge = eShuyaku({ 200, 140, 255 }) },
				Kiseki = {
					E = "OMOI",
					Iro = { 240, 215, 255 },
					Iro2 = { 150, 50, 240 },
					Jumyo = 0.42,
					Nagasa = 7,
					Futosa = 0.9,
					Haba = 3,
				},
			},
			-- ゴコウの橙と黄（#591。公式の絵の服と百足の色）
			KariGoko = {
				Iro = { { 255, 112, 20 }, { 255, 190, 60 } },
				Tsuyosa = 1,
				Senko = "SHOGEKI_HOSO",
				Kiseki = {
					E = "KASURE",
					Iro = { 255, 240, 180 },
					Iro2 = { 255, 110, 20 },
					Jumyo = 0.3,
					Nagasa = 5,
					Futosa = 0.7,
					Haba = 1.6,
				},
			},
			-- シンラの鬼兜の赤と、火の芯の黄（#662）。攻撃するのは鬼兜なので、本人の体に光・輪を出さない（乱舞は足さない）
			KariShinra = {
				Iro = { { 232, 44, 24 }, { 255, 214, 110 } },
				Tsuyosa = 1,
				DanBetsu = { Tsujo = eShuyakuTsujo({ 255, 150, 70 }), Charge = eShuyaku({ 255, 150, 70 }) },
				RanbuNashi = true,
			},
			-- 敵将の金鬼の、炉の橙（#703）。操作の金鬼（KanaOni）の見た目には効かない。通常とチャージは筆を主役にし、体の光・輪を出さない。
			-- 金遁は包丁の輪が主役なので、乱舞の光も足さない
			KariKanaOniIga = {
				Iro = { { 255, 158, 84 }, { 255, 214, 140 } },
				Tsuyosa = 1,
				DanBetsu = { Tsujo = eShuyakuTsujo({ 255, 170, 90 }), Charge = eShuyaku({ 255, 160, 80 }) },
				RanbuNashi = true,
			},
			-- 敵将の石舟斎の、銀白と石舟斎の色の青緑。操作の石舟斎（Sekishusai）の見た目には効かない。通常とチャージは筆を主役にし、体の
			-- 光・輪を出さない。無刀取りは音も型の Oto だけ（ChargeOtoNashi）。大典太乱舞は光の刃が主役なので、乱舞の光も足さない
			KariSekishusaiIga = {
				Iro = { { 245, 252, 255 }, { 120, 205, 212 } },
				Tsuyosa = 1,
				DanBetsu = { Tsujo = eShuyakuTsujo({ 200, 225, 235 }), Charge = eShuyaku({ 120, 205, 212 }) },
				ChargeOtoNashi = true,
				RanbuNashi = true,
			},
			-- イチヤの七色
			KariIchiya = {
				Iro = {
					{ 255, 70, 70 },
					{ 255, 160, 50 },
					{ 255, 235, 80 },
					{ 90, 230, 110 },
					{ 80, 200, 255 },
					{ 90, 110, 255 },
					{ 190, 100, 255 },
				},
				Tsuyosa = 1,
				DanBetsu = { Tsujo = eShuyakuTsujo({ 210, 190, 235 }), Charge = eShuyaku({ 210, 190, 235 }) },
				Senko = "SHOGEKI_HOSO",
				Kiseki = {
					E = "KASURE",
					Iro = { 255, 250, 235 },
					Iro2 = { 255, 120, 200 },
					Jumyo = 0.42,
					Nagasa = 6,
					Futosa = 0.8,
				},
			},
			-- 凪紗の水色
			-- 通常とチャージは、巻物の紙と墨の影（KataEgaku/Nagisa.luau）を主役にするので、体の光・十字の閃光・輪・土煙・
			-- 火花を出さず、当たりの光も墨の色で小さくする（#649。白い光と水色の輪・粒が影より目立っていた）
			KariNagisa = {
				Iro = { { 120, 220, 255 }, { 220, 250, 255 } },
				Tsuyosa = 1,
				Senko = "JUKO",
				DanBetsu = {
					Tsujo = eShuyakuTsujo({ 186, 180, 240 }),
					Charge = eShuyaku({ 170, 150, 240 }),
				},
				Kiseki = {
					E = "KASURE",
					Iro = { 215, 245, 255 },
					Iro2 = { 70, 60, 150 },
					Jumyo = 0.4,
					Nagasa = 6,
					Futosa = 0.7,
					Haba = 3.6,
				},
			},
		},
		AtsumeHankei = 4.5,
		HankeiKitei = 8,
		TsuchiIro = { 165, 145, 120 },
		SenkoByo = 0.22,
		WaByo = 0.45,
		HibanaByo = 0.16,
		HikariByo = 0.12,
		HikariToumei = 0.35,
		YureKyori = 30,
		AtariMax = 2,
		AtariAida = 0.15,
		OtoAida = 0.08,
	},

	-- 攻撃を当てたときのカメラの揺れ（#141 の PM判断 2026-11-01 16:07「金鬼は重さ」。締めを全部の武器種へ広げたのは #633 の
	-- PM判断 2026-12-25）。当てた本人の画面だけで、形は KameraYure.luau。Bukishu は武器種ごとの強さ（スタッド。Tsujo は通常の
	-- 当たり、Shime は通常の 6 段目と返し、Tame はチャージの締め、Ougi は奥義の最後の一段。0 は揺らさない）で、表に無い武器種は揺らさない。通常の当たりで揺れるのは
	-- 斬馬刀だけで、重さの違いに残す。シャオランの奥義は相棒の層（WazaAibou の Yure）が揺らすので 0。
	-- Nagasa は揺れの秒、Shindo は1秒の揺れの回数、Yoko は横の幅の倍率（重さは縦で出す）、Aida はまとめて当てても
	-- 揺らし直さない秒。Ninzu は判定 1 つで Kazu 体以上に当てたときに締めと奥義の強さに掛ける倍率、Jogen はその後の上限。
	-- Yowai は Made スタッドより弱い当たりの揺れの秒と横の倍率（弱い揺れは縦だけの短い揺れにして、強い揺れと形を変える）。
	-- 見た目の値で、遊んで確かめた値ではない
	KameraYure = {
		Bukishu = {
			Shuriken = { Tsujo = 0, Shime = 0.1, Tame = 0.22, Ougi = 0.32 },
			Doku = { Tsujo = 0, Shime = 0.1, Tame = 0.22, Ougi = 0.32 },
			Katana = { Tsujo = 0, Shime = 0.14, Tame = 0.24, Ougi = 0.35 },
			Zanbato = { Tsujo = 0.12, Shime = 0.32, Tame = 0.36, Ougi = 0.45 },
			Gofu = { Tsujo = 0, Shime = 0.12, Tame = 0.22, Ougi = 0.35 },
			Makimono = { Tsujo = 0, Shime = 0.12, Tame = 0.22, Ougi = 0.35 },
			Efude = { Tsujo = 0, Shime = 0.1, Tame = 0.22, Ougi = 0.32 },
			Taikyoku = { Tsujo = 0, Shime = 0.18, Tame = 0.26, Ougi = 0 },
		},
		Nagasa = 0.28,
		Shindo = 14,
		Yoko = 0.5,
		Aida = 0.12,
		Ninzu = { Kazu = 10, Bai = 1.2 },
		Jogen = 0.45,
		Yowai = { Made = 0.2, Nagasa = 0.18, Yoko = 0 },
	},

	-- 当たりの手応え（#633 の PM判断 2026-12-25。本人「より爽快により派手に」）。当てた本人の画面の見た目だけで、判定・行動の長さ・
	-- 受付は変えない。合図は Tegotae.luau、止めの計算は AtariTome.luau、画角は Gakaku（クライアント）。
	-- Aida は、次の判定がこの秒より早く来る途中の当たりを知らせない秒。
	-- Tome は体の動きの止め（秒）。Karui は通常の 1〜5 段目とチャージの途中、Shime は通常の 6 段目と返し、Tame は溜めて放つ
	-- チャージの締め（溜めの隙に見合う重さ。6 段目より重く、奥義より軽い）、Ougi は奥義の最後の一段。Kihon は表に無い
	-- 武器種の値。Ninzu は判定 1 つで Kazu 体以上に当てた、Karui のほかの当たりに足す秒。Susumi は止めの間に進める割合、Oitsuki は止めの後に
	-- 追い付く速さの倍率、Jogen は遅れの上限の秒。0 にすれば止めない。
	-- Gakaku は画角の一押し（度。負で寄り、正で開く）と、動く秒・保つ秒・戻す秒。締めは寄り、奥義の最後の一撃は、溜めで寄せた画面
	-- （OugiMiseba 節の Gakaku）と逆に、すぐ開いてゆっくり戻す（#634）。どれも見た目の値で、遊んで確かめた値ではない
	Tegotae = {
		Aida = 0.12,
		Tome = {
			Susumi = 0.08,
			Oitsuki = 1.5,
			Jogen = 0.13,
			Kihon = { Karui = 0.034, Shime = 0.07, Tame = 0.095, Ougi = 0.1 },
			Bukishu = {
				Katana = { Karui = 0.034, Shime = 0.084, Tame = 0.098, Ougi = 0.1 },
				Zanbato = { Karui = 0.05, Shime = 0.1, Tame = 0.115, Ougi = 0.12 },
				Taikyoku = { Karui = 0.05, Shime = 0.084, Tame = 0.105, Ougi = 0.12 },
			},
			Ninzu = { Kazu = 5, Tasu = 0.017 },
		},
		Gakaku = {
			Shime = { Do = -1.8, Iri = 0.03, Tamotsu = 0.05, Modoshi = 0.2 },
			Ougi = { Do = 5, Iri = 0.03, Tamotsu = 0.06, Modoshi = 0.45 },
		},
	},

	-- 当てた体を一瞬白く光らせる光（Vfx.hit。サーバー）。Jibun はプレイヤーの当たり、Hoka は兵どうし・将・付いてくる人物の当たり
	-- （#633 の PM判断 2026-12-25。同じ強さで光ると、自分の一撃がどれか分からない）。Hoka は手前の体に隠れたら見せない
	AtariHikari = {
		Jibun = { Toumei = 0.3, Nokori = 0.08 },
		Hoka = { Toumei = 0.72, Nokori = 0.06 },
	},

	-- 自分の攻撃が当たった体の震えと留め（クライアントの AtariFurueController。計算は AtariFurue.luau。#633 の PM判断 2026-12-25）。
	-- 判定と位置は変えず、当てた本人の画面でだけ体をずらす。Kirikae は左右を入れ替える秒、Kijun はこの距離（カメラから。スタッド）より
	-- 遠い体を、距離に比例して Enkin 倍まで大きく震わせる、Jogen は同時に動かす体の上限。締めと奥義の最後の一段は、自分の体の止め
	-- （Tegotae 節の Tome）より少し短い間だけ当たった所に留め、Oitsuki 秒で吹き飛びに追い付かせる
	AtariFurue = {
		Jogen = 40,
		Kirikae = 0.033,
		Kijun = 14,
		Enkin = 1.8,
		Karui = { Haba = 0.18, Byo = 0.1, Tome = 0, Oitsuki = 0 },
		Shime = { Haba = 0.34, Byo = 0.16, Tome = 0.06, Oitsuki = 0.09 },
		Tame = { Haba = 0.38, Byo = 0.18, Tome = 0.075, Oitsuki = 0.09 },
		Ougi = { Haba = 0.42, Byo = 0.2, Tome = 0.08, Oitsuki = 0.1 },
	},

	-- カメラの画角（クライアントの Gakaku.luau が、名前ごとの増減を足して書く唯一の口。#633）。Haba は増減の合計の下限と上限（度）、
	-- Chiisai は小さい画面（Ui.isSmallScreen）で掛ける倍率（同じ動きが大きく感じる）
	Gakaku = {
		Haba = { -16, 10 },
		Chiisai = 0.6,
	},

	-- 画面全体の短い色の動き（クライアントの GamenIro.luau が書く唯一の口。#632）。Haba は重なった合計の上限（Akarusa は明るさ、
	-- Kontorasuto はコントラスト、Saido は鮮やかさ）、Keigen は演出の軽減の間の倍率。Hikari は一瞬の光の形で、Kontorasuto は光の
	-- 強さに対するコントラスト、Modoshi は光が引く秒、Shizumi は光った直後の沈み（光の強さに対する割合と秒）
	GamenIro = {
		Haba = { Akarusa = 0.35, Kontorasuto = 0.4, Saido = 0.9 },
		Keigen = 0.5,
		Hikari = {
			Kontorasuto = 0.6,
			Modoshi = 0.05,
			Shizumi = { Akarusa = 0.45, Kontorasuto = 0.4, Iri = 0.03, Tamotsu = 0.03, Modoshi = 0.16 },
		},
	},

	-- 大きい攻撃を受けた時の、自分の画面の手応え（クライアントの UketaController。行動の名前ごと。#633 の PM判断 2026-12-25）。色を
	-- 沈めて、光や赤は足さない（赤は撃たれた向きの印と危険の知らせに使う）
	Uketa = {
		Down = {
			Yure = 0.3,
			Iro = { Akarusa = -0.07, Kontorasuto = 0.12, Saido = -0.5 },
			Iri = 0.03,
			Tamotsu = 0.08,
			Modoshi = 0.4,
		},
		Kizetsu = {
			Yure = 0.22,
			Iro = { Akarusa = -0.05, Kontorasuto = 0.08, Saido = -0.6 },
			Iri = 0.04,
			Tamotsu = 0.25,
			Modoshi = 0.6,
		},
	},

	-- 手元の振動の波形（ゲームパッドとスマホ。Shindo.luau。#633 の PM判断 2026-12-25）。Ms はミリ秒、Tsuyosa は 0〜1。打った瞬間を一番
	-- 強くして短く切る。体の止め（Tegotae 節の Tome）と同じ長さで主な震えが終わる
	Shindo = {
		Shime = { { Ms = 0, Tsuyosa = 0.55 }, { Ms = 50, Tsuyosa = 0.35 }, { Ms = 90, Tsuyosa = 0 } },
		Ougi = { { Ms = 0, Tsuyosa = 0.9 }, { Ms = 80, Tsuyosa = 0.6 }, { Ms = 190, Tsuyosa = 0 } },
		Uchitori = {
			{ Ms = 0, Tsuyosa = 0.9 },
			{ Ms = 60, Tsuyosa = 0.3 },
			{ Ms = 140, Tsuyosa = 0.7 },
			{ Ms = 260, Tsuyosa = 0 },
		},
		Down = { { Ms = 0, Tsuyosa = 0.8 }, { Ms = 60, Tsuyosa = 0.5 }, { Ms = 170, Tsuyosa = 0 } },
		Kizetsu = { { Ms = 0, Tsuyosa = 0.6 }, { Ms = 120, Tsuyosa = 0.35 }, { Ms = 260, Tsuyosa = 0 } },
	},

	-- 拠点の所属が替わった瞬間に床を走る光（SeiatsuHikariController。#637 の PM判断 2026-12-25）。Kyori はカメラからこの距離（スタッド）
	-- より遠い拠点では出さない。Waku は中心から広がる枠（Haba は枠の太さ、Shiro は白へ寄せる割合、Hirogaru は四辺へ届く秒）、Fuchi は
	-- 四辺の線が白から軍の色へ戻る秒、Tsubu は線から立つ粒（PerStud は線 1 スタッドあたりの数、Jogen は 1 本の線の上限）
	SeiatsuHikari = {
		Kyori = 220,
		Waku = { Haba = 2.4, Shiro = 0.3, Toumei = 0.35, Uki = 0.05, Hirogaru = 0.36 },
		Fuchi = 0.9,
		Tsubu = {
			PerStud = 0.3,
			Jogen = 16,
			Ookisa = 1.1,
			Hiroge = 12,
			Teikou = 2,
			Hayasa = { Min = 9, Max = 17 },
			Byo = { Min = 0.5, Max = 0.85 },
		},
	},

	-- 金鬼の金遁の見た目（#107 #141 の PM判断 2026-11-02 17:53「今の周囲の棒状のものではなく、包丁と読める形・演出」。金鬼は伝説の
	-- 鍛冶職人）。判定（Ougi 節の Timelines の Kinton）は変えず、判定の時刻と半径に合わせて描く。描くのはクライアントの KintonController、
	-- 計算は KintonMitame.luau で、サーバーは描かず複製しない。どの値も見た目の値で、画面で確かめた値ではない。秒は攻撃の速さ 1 のとき。
	-- 包丁と牛刀は Meshy のメッシュ（KataMesh の HOCHO・GYUTO。#583）で、形と色はメッシュの貼り絵。柄尻から -Z が切っ先、+Y が峰、-Y が刃。
	-- Iro は色。Atsui が抜けた瞬間の焼けた鉄（赤橙）、Daidai が冷める途中の濃い橙、Akai が冷め切る前の暗い赤（Same 秒で Atsui →
	-- Daidai → Akai と移りながら透けて、貼り絵の鋼に戻る。鍛冶の焼き入れ）、Ware が地割れの光、Tsuchi が土くれ、Kirari が牛刀の
	-- 切っ先の星、Hibana と HibanaSaki が火花の出始めと終わり。
	-- Wa は判定の輪ごとの包丁（内から外の順で、数と全長）。外の輪ほど大きく、1人の奥義で 28 本。
	-- Katamuki は包丁を外へ倒す角度（度。カメラの側の面を上へ向ける）。切っ先が輪の外の半径に届く所に根元を置くので、見た目の届く
	-- 半径と判定の半径が一致する。偶数番の包丁は切っ先を輪の幅の Retsu 倍だけ内へ下げて、輪の幅を埋める。Saisho は根元の半径の下限
	-- （体に刺さらない）、Zure は輪ごとに並びをずらす角度（度。外の輪が内の輪の隙間から見える）、Men は刃の面を輪の内側の向きから
	-- カメラの向きへ寄せる割合（横の包丁が細い線に潰れない。寄せた分だけ刃の角は判定の半径から多くて約 1 スタッド外へ出る）。
	-- Temae はカメラとプレイヤーの間の包丁で、Haba スタッドより視線に近ければ Toumei の濃さで透かし（敵と足元を隠さない）、カメラからの
	-- 奥行きが Kin スタッドより近ければ隠す（カメラは体から約 13.5 スタッド後ろで、3 つ目の輪の根元がレンズの前に来る）。
	-- Agari は地面から抜ける秒、Hane は抜けた勢いの行き過ぎの強さ（Back の係数）、Uki は柄尻を地面から浮かせる高さ（スタッド。柄まで
	-- 見せて包丁と読ませる）、Nokori は抜け始めから沈み始めまでの秒、Shizumi は沈む秒（内の 2 つの輪は締めの判定までに沈み、外の 2 つの輪は立ったまま打ち上がる）。
	-- Tobi は締めの判定の時刻に立っている包丁の打ち上げで、秒と高さ（スタッド）と回る速さ（度/秒）。真上へ飛ぶので判定の半径の外へ出ない。
	-- Ware は包丁の根元の地割れの絵（ArashiDogu.KINTON_WARE を地面に寝かせた板）で、1 辺は全長の Okisa 倍（Saidai スタッドまで）、
	-- Byo 秒で Toumei の透明度から消え、Hikari は絵の明るさ（SurfaceGui の Brightness）。抜ける所に火花を Hibana 個、土くれ
	-- （ArashiDogu.TSUCHI の粒）を Tsuchi 個散らす。
	-- Netsu は溜めで足元の地面が焼ける地割れの絵で、Kara 秒（手を地面へ振り下ろし始める）から最初の輪の時刻までに半径 Hankei まで
	-- 広がり、Kie 秒で消える。
	-- Okina は締めの大きな牛刀の大振り。Hankei は柄尻の半径、Katamuki は払う間に切っ先を水平から上げる角度（度。向こう側の面をカメラへ
	-- 見せる）で、全長はこの傾きで切っ先の水平の距離が締めの判定の半径になる長さにする（KintonMitame.okinaNagasaOf）。Kamae は構えの
	-- 傾き（度）、KamaeKaku は構える向き（カメラの向きからの角度（度）。向こう側に出して刃の全面を見せる）。DeruMae と HaraiMae は締めの
	-- 判定の何秒前に地面から出て、何秒前に払い始めるか。払いは1周で、締めの判定の時刻に回り切り、Kire 乗で加速する。Taoshi は払いの
	-- 割合のどこまでで構えの傾きから払いの傾きへ倒すか。回り切った後は Yoin 度だけ YoinByo 秒で減速しながら進み、切っ先を YoinKatamuki
	-- 度まで上げて（腕を上げ切るモーションの高さと合う）、形を見せて、締めの判定の Kieru 秒後から KieruByo 秒で消える。Kiseki は払いの
	-- 帯（Trail。判定の円を塗る）で、刃の先の側（切っ先まで）は Toumei、内の側は UchiToumei の透明度（刃先を強く、内を薄く）。Hibana は
	-- 締めの判定の時刻に切っ先から散らす火花の数、HibanaRate は払う間に切っ先から出し続ける火花（毎秒）、Kirari は払う直前（Mae 秒前）と
	-- 余韻の終わりに切っ先で光る星の大きさと秒。
	-- JimenSage は地面が見つからないときに体の高さから下げる量（スタッド）、Oto は鳴らす音の名前（Sounds.luau。輪ごと・払い始め・締め。
	-- どれも登録済みの音で、まだ誰も聞いていない）、BuhinJogen は同時に出す部品の数の上限（1人の奥義は KintonMitame.buhinKazuOf の数）
	KintonMitame = {
		Iro = {
			Atsui = { 255, 85, 12 },
			Daidai = { 230, 70, 18 },
			Akai = { 175, 20, 5 },
			Ware = { 255, 140, 45 },
			Tsuchi = { 120, 92, 66 },
			Kirari = { 255, 252, 240 },
			Hibana = { 255, 170, 60 },
			HibanaSaki = { 255, 235, 150 },
		},
		Wa = {
			{ Kazu = 4, Nagasa = 9 },
			{ Kazu = 6, Nagasa = 12 },
			{ Kazu = 8, Nagasa = 15 },
			{ Kazu = 10, Nagasa = 18 },
		},
		Katamuki = 12,
		Retsu = 0.35,
		Saisho = 3,
		Zure = 37,
		Men = 0.5,
		Temae = { Haba = 9, Toumei = 0.88, Kin = 10 },
		Agari = 0.1,
		Hane = 1.7,
		Uki = 0.4,
		Same = 0.55,
		Nokori = 0.55,
		Shizumi = 0.1,
		Tobi = { Byo = 0.3, Takasa = 14, Kaiten = 900 },
		Ware = { Okisa = 0.5, Saidai = 8, Byo = 0.45, Toumei = 0.05, Hikari = 2, Hibana = 8, Tsuchi = 5 },
		Netsu = { Kara = 0.35, Hankei = 4, Toumei = 0.1, Kie = 0.25 },
		Okina = {
			Hankei = 1.5,
			Katamuki = 10,
			Kamae = 45,
			KamaeKaku = -50,
			DeruMae = 0.35,
			HaraiMae = 0.2,
			Kire = 1.7,
			Taoshi = 0.3,
			Yoin = 30,
			YoinKatamuki = 55,
			YoinByo = 0.25,
			Kieru = 0.2,
			KieruByo = 0.12,
			Kiseki = { Toumei = 0.45, UchiToumei = 0.92, Nokori = 0.09, Hikari = 0.45, Iro = { 255, 200, 120 } },
			Hibana = 40,
			HibanaRate = 90,
			Kirari = { Okisa = 7, Byo = 0.22, Mae = 0.04 },
		},
		JimenSage = 3,
		-- KinzokuVolume は輪と締めの金属の音の音量（#638。ガードの音量 0.6 のままだと、重い当たりの倍を超えて技の音も隠した）
		Oto = { Wa = "Guard", Harai = "ZanbatoChargeKogeki", Shime = "Guard", KinzokuVolume = 0.16 },
		BuhinJogen = 480,
	},

	-- 斬る・蹴る技（判定の見た目 Kiseki）の振り抜きの弧と手元の光（#49 の PM判断 2026-10-30 の本人の近接演出要望）。
	-- 手足の軌跡（KisekiController の Trail）に添えて、手足の先に短く小さい光を出し、判定の時刻に、判定の原点から判定の届く所まで
	-- 広がる薄い弧を出す（形と予定は Furinuki.luau、描くのは KisekiController）。弧は帯の外の縁が判定の届く距離の HankeiWariai 倍の
	-- 所に来る半径で、太さ（真ん中が Haba スタッド、両端は HabaSaisho 倍）まで含めて判定の形の中に収まる角度に縮める。
	-- 節は SetsuKakudo 度ごと。判定の時刻の Saki 秒前に出し始め、Hirogari 秒で広げ（突きは TsukiKara 倍の半径から広げる）、
	-- 1つの節は満ちてから Nokori 秒で消す。Toumei は満ちたときの透明度、Iro は色（0〜255 の赤・緑・青）、Hikari は光り方
	-- （LightEmission）。秒は攻撃の速さ 1 のときで、タイムラインと同じ倍率で伸び縮みさせる。
	-- Waza は武器種・行動・段ごとの弧の決め方。向きと高さは刃のクリップ（~/musou-work/characters/jin/motions）の打つコマの前後の
	-- 手足の先の位置から選んだ（2026-10-30。1段目は右手が右から左へ、2段目は左から右へ上がりながら、4段目は左足が右から左へ
	-- 高く、6段目は両手が頭上から前の下へ、C1 と C3 の最初は足が前へ突き出し、C2 は左足が左の下から前の上へ、C3 の追い打ちは
	-- 伸ばした足の前の高い所まで）。見た目の値で、画面で確かめた値ではない
	Furinuki = {
		HankeiWariai = 0.92,
		Haba = 1,
		HabaSaisho = 0.2,
		SetsuKakudo = 12,
		Saki = 0.03,
		Hirogari = 0.07,
		Nokori = 0.14,
		TsukiKara = 0.45,
		Toumei = 0.4,
		Hikari = 0.6,
		Iro = { 215, 235, 255 },
		Aura = {
			Okisa = 1.2,
			Toumei = 0.45,
			Iro = { 255, 240, 205 },
			Mae = 0.12,
			Ato = 0.08,
		},
		-- 派手な見た目（#49 の PM判断 2026-10-30 23:32「さらに派手でスタイリッシュに」）。workspace の Attribute KisekiHade が
		-- false でなければ（nil を含む）こちらで描き、false なら上の値で今までどおり描く（窓口の SetKisekiHade で切り替えて比べる）。
		-- 弧は2層で、外の柔らかい太い光と、その中の明るく細い芯（外の縁の側へ、2つの太さの差の半分の Zure 倍だけ寄せる）。
		-- 太さは両端が HabaSaisho 倍の鋭い三日月で、払いは太さの山を Yama（0 が払い始め、1 が払い終わり）へ寄せて振り抜く先を
		-- 太くし、突きは真ん中。節は SetsuKakudo 度ごとで、節の Beam を両端の点の線の向きへ曲げて円弧に沿わせ、つなぎ目の
		-- 刻み（今までの見た目の、まっすぐな節の境目の外側の切れ目。2026-10-30 の Studio の撮影）を出さない。突きは TsukiKara 倍の
		-- 半径から広げる。6段目は面を左へ 30 度回して頭の前の上（65 度）から前の下へ、C3 の追い打ちは水平の面を前の縁が上がる向きに
		-- 30 度倒した突きにして、後ろのカメラからも弧に見せる（決め方の Hade）。
		-- 時間は、判定の時刻の役目の Saki 秒前に MaeKoi の濃さ・MaeHaba の太さで出し始めて判定の時刻に満ち、点ごとに、届いて
		-- （突きは広がり終わって）から役目の Nokori 秒で、濃さは（1 − 経過の割合）の Kiekata 乗、太さは Hosoru 倍まで細って消える。
		-- 払いは先に届いた点から薄れるので、振り抜く先が一番明るく太く、通った後ろへ細い尾を引く。芯の濃さは外の光の濃さの
		-- ShinKiekata 乗で、尾では外の光より早く消える。芯の明るさ（Beam の Brightness）は出し始めの 1 から判定の時刻に役目の
		-- Akarusa まで上がり、PikaNokori 秒で 1 に戻る。
		-- 役目は連撃（Ren）と締め（Shime。Waza の決め方の Shime が真の判定の最後の回で、6段目・C1・C2 と C3 の最後の追い打ち）。
		-- 締めは外の光と芯を太く、芯を白く明るく、色を紫にして長く残す。弧は外の光の太さまで含めて判定の形の中に収まる角度に
		-- 縮める（Furinuki.koOf。外の縁は今までと同じ届く距離の HankeiWariai 倍で、太い分は内側へ広がる）。
		-- 手元の光は、満ちたとき Toumei の透明度で抑え、判定の時刻の前後 YamaMa 秒に役目の AuraFukurami の割合だけ膨らませて
		-- YamaToumei まで濃くする。どれも見た目の値で、画面で確かめた値ではない
		Hade = {
			HabaSaisho = 0.06,
			Yama = 0.65,
			Zure = 0.5,
			SetsuKakudo = 20,
			TsukiKara = 0.35,
			MaeKoi = 0.4,
			MaeHaba = 0.55,
			Kiekata = 1.7,
			ShinKiekata = 1.5,
			Hosoru = 0.3,
			PikaNokori = 0.08,
			Aura = {
				Okisa = 0.9,
				Toumei = 0.55,
				YamaToumei = 0.1,
				YamaMa = 0.05,
				Mae = 0.12,
				Ato = 0.06,
			},
			-- 受けの集中光（ガードカウンター。#56 の PM判断 2026-10-31 09:24「受け止めた位置に短い集中光」）。反撃を始めた時刻に、
			-- 体の前の受け止めた所へ金の暈と白い芯を出し、返しの判定の時刻へ暈を芯の大きさまで縮めて（集める）芯を膨らませて
			-- 濃くし、判定の時刻から Nokori 秒で芯を広げながら消す（暈は判定の時刻で消す）。受け止めた所は、刃のガードの構えの
			-- 両手（2026-10-31 の Studio で、根元の部品から前 0.8・高さ ±0.1。刃の頭の高さ）の少し前の上。両手の高さでは後ろの
			-- カメラ（ほぼ水平）から刃の大きな頭に隠れて縁しか見えず、上 0.5 でも大半が隠れたので（2026-10-31 の Studio）、
			-- 頭の上へ半分ほど出る高さと大きさにし、反撃を知るのが遅れた画面
			-- （Studio でも約 0.035 秒）でも消える前に見えるよう Nokori を延ばした。返しの弧はここから突き出す
			Uke = {
				Mae = 1,
				Takasa = 0.9,
				Kasa = 4.6,
				KasaToumei = 0.4,
				KasaIro = { 255, 195, 70 },
				ShinHajime = 0.6,
				ShinMitsu = 2,
				ShinOwari = 3.4,
				ShinToumei = 0,
				ShinIro = { 255, 255, 255 },
				Nokori = 0.1,
			},
			Yaku = {
				-- 連撃（1・2・4段目、C3 の蹴り出しと最初の2回の追い打ち）。水色の光に白い芯で、短く鋭く消える
				Ren = {
					Saki = 0.04,
					Hirogari = 0.06,
					Nokori = 0.12,
					Haba = 1.6,
					Shin = 0.35,
					Toumei = 0.45,
					ShinToumei = 0.05,
					Iro = { 70, 175, 255 },
					ShinIro = { 220, 245, 255 },
					Akarusa = 1.8,
					Kiseki = { Nokori = 0.18, Akarusa = 1.4 },
					AuraIro = { 170, 225, 255 },
					AuraFukurami = 0.6,
				},
				-- 締め（6段目、C1、C2、C3 の最後の追い打ち）。紫の太い光に真っ白な太い芯で、明るく長く残す
				Shime = {
					Saki = 0.05,
					Hirogari = 0.07,
					Nokori = 0.2,
					Haba = 2.6,
					Shin = 0.75,
					Toumei = 0.3,
					ShinToumei = 0,
					Iro = { 155, 95, 255 },
					ShinIro = { 255, 255, 255 },
					Akarusa = 3.5,
					Kiseki = { Nokori = 0.26, Akarusa = 2.2 },
					AuraIro = { 215, 190, 255 },
					AuraFukurami = 1.1,
				},
				-- 返し（ガードカウンター。#56 の PM判断 2026-10-31 09:24「受け止めて鋭く返す太い大弧」「白い芯・金の瞬間ピーク」）。
				-- 金の締めより太い光に真っ白な芯で、連撃より速く広げて（一発の切れ）判定の時刻に一番明るくし、締めより短く消す
				Kaeshi = {
					Saki = 0.03,
					Hirogari = 0.04,
					Nokori = 0.14,
					Haba = 3,
					Shin = 0.9,
					Toumei = 0.25,
					ShinToumei = 0,
					Iro = { 255, 180, 45 },
					ShinIro = { 255, 255, 255 },
					Akarusa = 5,
					Kiseki = { Nokori = 0.2, Akarusa = 2.6 },
					AuraIro = { 255, 225, 150 },
					AuraFukurami = 1.4,
				},
			},
			-- 武器種ごとの色の差し替え（#141 の PM判断 2026-11-01 16:07）。酉花は紫の光に毒の緑の芯、締めは緑の光に薄い芯
			BukishuIro = {
				Doku = {
					Ren = { Iro = { 140, 65, 225 }, ShinIro = { 200, 255, 160 }, AuraIro = { 175, 245, 130 } },
					Shime = { Iro = { 95, 215, 85 }, ShinIro = { 240, 255, 225 }, AuraIro = { 205, 150, 255 } },
					Kaeshi = { Iro = { 165, 80, 245 }, ShinIro = { 235, 255, 215 }, AuraIro = { 215, 170, 255 } },
				},
				-- 巻物は紙の白と桃色
				Makimono = {
					Ren = { Iro = { 255, 170, 200 }, ShinIro = { 255, 244, 214 }, AuraIro = { 255, 205, 225 } },
					Shime = { Iro = { 255, 130, 180 }, ShinIro = { 255, 250, 235 }, AuraIro = { 255, 190, 215 } },
					Kaeshi = { Iro = { 255, 140, 190 }, ShinIro = { 255, 250, 235 }, AuraIro = { 255, 200, 220 } },
				},
				-- 護符は紙の白と狐火の橙。締めは朱
				Gofu = {
					Ren = { Iro = { 255, 160, 70 }, ShinIro = { 255, 244, 214 }, AuraIro = { 255, 200, 140 } },
					Shime = { Iro = { 255, 110, 40 }, ShinIro = { 255, 244, 200 }, AuraIro = { 255, 170, 90 } },
					Kaeshi = { Iro = { 255, 138, 36 }, ShinIro = { 255, 250, 235 }, AuraIro = { 255, 190, 120 } },
				},
				-- 絵筆は紙の白と紫
				Efude = {
					Ren = { Iro = { 190, 120, 255 }, ShinIro = { 255, 244, 214 }, AuraIro = { 220, 190, 255 } },
					Shime = { Iro = { 165, 80, 255 }, ShinIro = { 255, 244, 200 }, AuraIro = { 205, 160, 255 } },
					Kaeshi = { Iro = { 175, 95, 255 }, ShinIro = { 255, 250, 235 }, AuraIro = { 215, 180, 255 } },
				},
				-- 太極拳は白と黄
				Taikyoku = {
					Ren = { Iro = { 236, 180, 60 }, ShinIro = { 255, 244, 214 }, AuraIro = { 250, 226, 160 } },
					Shime = { Iro = { 222, 150, 30 }, ShinIro = { 255, 244, 200 }, AuraIro = { 246, 208, 120 } },
					Kaeshi = { Iro = { 230, 168, 44 }, ShinIro = { 255, 250, 235 }, AuraIro = { 248, 220, 146 } },
				},
			},
		},
		Waza = {
			Shuriken = {
				-- ガードカウンター（段は GuardCounter.STEP）。溜めた構えから右の拳を顎の高さで前へ突き出す（Motions の id200 の4発目）
				-- のに合わせ、前の扇（140 度の中に縮める）を内から外へ一気に広げる衝撃
				GuardCounter = {
					[1] = {
						{ Hit = 1, Men = "Yoko", Ugoki = "Tsuki", Kara = -90, Made = 90, Takasa = 0, Kaeshi = true },
					},
				},
			},
			-- 酉花（#141）。腕で振り撒く動きに合わせる（Motions.luau の Doku）
			Doku = {
				-- ガードカウンター。返しの衝撃は手裏剣セットと同じ（モーションは腕を横に開いて前へ払う id133）
				GuardCounter = {
					[1] = {
						{ Hit = 1, Men = "Yoko", Ugoki = "Tsuki", Kara = -90, Made = 90, Takasa = 0, Kaeshi = true },
					},
				},
			},
			-- 刀セット（石舟斎。#141）。弧は切っ先の通る向きに合わせた（Motions.luau の打つコマの所の切っ先。GLB からの見積もり）
			Katana = {
				-- ガードカウンター（段は GuardCounter.STEP）。受け流した構えからの一閃（C1 と同じ 1111）に合わせ、前の扇を内から外へ広げる
				GuardCounter = {
					[1] = {
						{ Hit = 1, Men = "Yoko", Ugoki = "Tsuki", Kara = -90, Made = 90, Takasa = 0, Kaeshi = true },
					},
				},
			},
			-- 斬馬刀セット（金鬼。#141）。弧を判定の半径まで広げ、太さ（Futosa）で牛刀の幅と重さを見せる
			Zanbato = {
				-- ガードカウンター（段は GuardCounter.STEP）。判定は武器種で共通の前の扇で、担ぎ上げた刃の叩き落とし（1224）に合わせる
				GuardCounter = {
					[1] = {
						{ Hit = 1, Men = "Yoko", Ugoki = "Tsuki", Kara = -90, Made = 90, Takasa = 0, Kaeshi = true },
					},
				},
			},
		},
	},

	-- 下忍。色は EnemyService に置く
	Genin = {
		DisplayName = "下忍",
		MaxHealth = 30,
		WalkSpeed = 12,
		Damage = 6,
		AttackRange = 4.5,
		AttackCooldown = 1.5,
		-- 斬り（#99 の PM判断 2026-10-23。仮の値）。攻撃を始めてから KiruMa 秒の斬る瞬間に、届く相手にだけ当てる（モーションの
		-- 頭では当てない）。斬る前の FumikomiJikan 秒で、始めに向いた相手の方向へ Fumikomi スタッド踏み込む（壁・道の障壁・
		-- 落石の岩の手前で打ち切る）。届くのは、斬る瞬間の位置から AttackRange 以内で、正面から左右 KiruKakudo / 2 度の中の相手
		-- （向きは始めに固定するので、避けた相手へ向き直って当てない）。骨の体の攻撃のモーションは、斬る瞬間に右手が前を払う
		-- ように区間を切ってある（Motions.luau の BoneGeninSources。#142）。KiruMa を変えたら区間も直す
		KiruMa = 0.3,
		FumikomiJikan = 0.15,
		Fumikomi = 0.5,
		KiruKakudo = 120,
		Reaction = "Flinch",
		Scale = 1,
	},

	-- 上忍。色は EnemyService に置く
	Jonin = {
		DisplayName = "上忍",
		MaxHealth = 600,
		WalkSpeed = 14,
		Damage = 20,
		AttackRange = 6,
		AttackCooldown = 1.8,
		-- 斬り（#99）。下忍と同じ決まりで、踏み込みは将の仮の値（1打 1 スタッド）
		KiruMa = 0.3,
		FumikomiJikan = 0.15,
		Fumikomi = 1,
		KiruKakudo = 120,
		Reaction = "Knockback",
		Scale = 1.4,
	},

	-- 敵が攻撃を受けたときの反応。吹き飛びと打ち上げは物理演算に任せず、初速と重力から軌道を決める（Trajectory.luau）。
	-- 着地したらダウンし、しばらくして起き上がる。上忍は反応を弱める倍率で短く飛ぶ。上忍と首領ののけぞりは Hirumi 節。
	-- 地上ののけぞりの攻撃では、攻撃元から離れる向きへ小さく押し戻す（下忍より上忍・首領を短く）
	EnemyReaction = {
		Gravity = 120, -- 吹き飛びと打ち上げで落ちる加速度（スタッド/秒²）
		KnockbackLift = 0.4, -- 吹き飛びの上向きの初速。技の吹き飛ばす強さ（Knockback）に掛ける
		LaunchLift = 1, -- 打ち上げの上向きの初速。技の Knockback に掛ける
		LaunchDrift = 0.15, -- 打ち上げの横向きの初速。技の Knockback に掛ける
		AirLift = 16, -- 空中でのけぞりの攻撃を受けたときに浮かせ直す上向きの初速（スタッド/秒）。追撃で浮かせ続ける
		AirDrift = 3, -- 空中でのけぞりの攻撃を受けたときの横向きの初速（スタッド/秒）
		Flinch = NOKEZORI, -- 下忍が地上でのけぞって、動けず攻撃もしない秒数（上忍と首領の Hirumi 節の Byo と同じ標準値）
		Down = 1, -- 着地してから起き上がり始めるまでの秒数
		GetUp = 0.5, -- 起き上がりの秒数
		-- 倒された骨の体を倒れるモーション（Motions.BoneGeninSources の Taore・TaoreChakuchi）で倒す秒数（項目ごと。#142 の PM判断
		-- 2026-11-02 16:12。撃破数は倒した瞬間に増えるので体だけの長さ。よろけて膝が折れてから、頭が立った高さから地面まで約 0.15 秒で落ちる）。
		-- モーションの寝姿は腰と頭の骨が地面の約 0.37 下、足が約 0.6 下へ入るので（2026-11-02 の Studio）、TaoreAgeByo 秒で、
		-- 立っているときの高さの TaoreAge の割合だけ体を上げる
		TaoreByo = { Taore = 0.9, TaoreChakuchi = 0.7 },
		TaoreAge = 0.25,
		TaoreAgeByo = 0.4,
		-- 骨の体の上忍と首領が生きたまま倒れて起きるときの姿勢の遷移（#143 の PM判断 2026-11-04 07:34。Combat/Hanno。見た目の仮の値で、判定には関係しない）。
		-- 飛んでいる間は SoraKakudo 度まで SoraSokudo 度/秒で後ろへ傾ける。着地から寝姿まで NeruByo 秒、寝姿から立つ姿まで OkiruByo 秒。
		-- 倒れている間（Down）と起き上がり（GetUp）の秒の中で動かす
		-- Ne は型紙ごとの寝姿（#143 の PM判断 2026-11-04 10:37、本人「ダウン時若干地面から浮いてる」）。Takasa は地面から HumanoidRootPart の中心までの
		-- 高さ、Katamuki は仰向けの 90 度に足す度（頭の側が下がる）。同じダウンのモーションでも体の比率で地面との隙間が違う。今までの高さ 1・傾き 0 の値は
		-- 一番低い所が地面から カルマ 0.19・アウン 0.46・アトザ 0.18、胴が 0.53・0.63・0.51（FBX の頂点を Studio の骨で動かした計算）。
		-- 頭と胴と右脚が地面に着く値にした。ここに無い型紙は高さ 1・傾き 0 のまま。
		-- ハヤテと仮の上忍（下忍の型紙を 1.2 倍で借りる。#143 の PM判断 2026-11-04 13:44）も同じ計算で足した。今までは一番低い所が ハヤテ 0.26・仮の上忍 0.04、
		-- 胴が 0.50・0.63。伊賀と風魔は形が同じで同じ値。仮の上忍は腰が反った姿で、胴は向きと高さだけでは 0.34 より下がらない
		Seni = {
			SoraKakudo = 45,
			SoraSokudo = 240,
			NeruByo = 0.28,
			OkiruByo = 0.25,
			-- 寝姿へ寄せる間の高さの曲がり方（JoninKarada.seniTakasaOf）。1 で向きと同じ進み方。寝姿を低くした分、向きと同じに下げると倒れる途中で脚が地面の 0.3 下へ入る
			TakasaKyoku = 1.5,
			Ne = {
				Karma = { Takasa = 0.45, Katamuki = 7 },
				Aun = { Takasa = 0.4, Katamuki = 4 },
				Atoza = { Takasa = 0.46, Katamuki = 9 },
				Hayate = { Takasa = 0.42, Katamuki = 10 },
				GeninIga = { Takasa = 0.68, Katamuki = 10 },
				GeninFuma = { Takasa = 0.68, Katamuki = 10 },
				-- 雑賀の下忍の型紙も伊賀・風魔・甲賀と同じ骨と形（#142 の 4 クランの共通形状とリグ。#399 で敵軍として出る）
				GeninSaika = { Takasa = 0.68, Katamuki = 10 },
				GeninTeki = { Takasa = 0.68, Katamuki = 10 }, -- 敵軍の下忍の赤い体（#578）は伊賀の下忍と同じメッシュ・骨で絵だけ違う
				GeninNeNoKuni = { Takasa = 0.68, Katamuki = 10 }, -- 根の国の下忍の暗い赤の体（#587）も同じメッシュ・骨で絵だけ違う
				GeninKoga = { Takasa = 0.68, Katamuki = 10 }, -- 甲賀の下忍の型紙は伊賀・風魔と同じ骨・同じメッシュ（#325。頭 0.60・胴 0.86・手足 0.70 の体に甲賀の絵）
				-- 咲耶と、咲耶の体を借りる狐白（#193）。頭を 0.84 倍にした体（2026-12-29）の写しを横から撮って測った。背・腰・かかとが地面に着く値
				Sakuya = { Takasa = 0.2, Katamuki = 4 },
				Kohaku = { Takasa = 0.2, Katamuki = 4 },
				Rei = { Takasa = 0.42, Katamuki = 5 }, -- 令も同じ日に頭を 0.84 倍にした体で測った
				-- 伊賀3 の甲賀の敵将 5 人（#286）。寝姿の写しを横から撮り、輪郭の一番下と地面の差を測って決めた（頭の後ろ・背・
				-- かかとが地面に着く値。体の軸の回る所が肩の近くなので、傾きを増やすと脚だけが浮く。於兎とイズナは脚を下げる向きに −3 度。
				-- イズナは腰の下の尾が地面へ 0.13 入る）
				-- 於兎・宇迦・おえんは #326 で頭身を咲耶に寄せた体（脚の骨を 0.70〜0.75 倍、取り込み縮尺が 1.15〜1.20 倍）に替えた。
				-- 高さは前の測った値（0.45・0.47・0.47）に縮尺の比を掛けた見込みで、新しい体の写しではまだ測っていない
				KariOto = { Takasa = 0.54, Katamuki = -3 },
				KariUka = { Takasa = 0.55, Katamuki = 0 },
				KariOen = { Takasa = 0.53, Katamuki = 0 },
				Konga = { Takasa = 0.73, Katamuki = 0 },
				Izuna = { Takasa = 0.55, Katamuki = -3 },
				-- 伊賀4 の敵将（#530）。打ち上げ後の寝姿を横から測定。久遠は後頭部と尾、瀬織は背と足が接地する角度。
				Magoichi = { Takasa = 0.32, Katamuki = 3 },
				Benten = { Takasa = 0.29, Katamuki = 0 },
				Nagisa = { Takasa = 0.46, Katamuki = 2 },
				Kuon = { Takasa = 0.73, Katamuki = 8 },
				Seori = { Takasa = 0.81, Katamuki = -6 },
				Ichiya = { Takasa = 0.43, Katamuki = 3 },
				-- 甲賀1 のゴコウ（#589。同じ測り方）。頭の後ろ・背・かかとが同じ高さで着く傾き
				Goko = { Takasa = 0.35, Katamuki = 3 },
				-- 甲賀2 のシンラ（#661。同じ測り方）
				Shinra = { Takasa = 0.45, Katamuki = 6 },
			},
		},
		JoninScale = 0.5, -- 上忍の吹き飛び・打ち上げ・浮かせ直しの初速に掛ける倍率（飛ぶ距離は下忍の 0.25 倍）
		-- 地上でのけぞりの攻撃（通常の当たり）を受けたときの押し戻し（#99 の PM判断 2026-10-23。PM の未検証の仮の値）。
		-- 攻撃元から離れる向きへ FlinchPushTime 秒で動かす（Oshimodoshi.luau）。動かすだけで、攻撃の中断は下忍は Flinch、
		-- 上忍と首領は Hirumi 節が決める。のけぞらない状態（鬼神化）と、上忍と首領が踏ん張る間は押し戻さずに踏ん張る
		FlinchPush = 0.5, -- 下忍（両軍の下忍の個体と窓口で出した下忍）を押し戻す距離（スタッド）
		JoninFlinchPush = 0.25, -- 上忍と首領（と窓口で出した上忍）を押し戻す距離（スタッド）
		FlinchPushTime = 0.12, -- 押し戻す秒数
		-- 吹き飛び・打ち上げで飛んでいる体が、自分の軍を止める落石の岩の頂（上を向いた面）に当たったときの、岩から離れる水平の
		-- 速さの下限（スタッド/秒）。岩は上に足場の無い作りなので、頂に乗って止まらずに岩の外へ滑り落ちる（#99 の PM判断
		-- 2026-10-23「永続落石を抜けない」。開発の仮の値）。切り立った面では、体の半径だけ岩から離して面に沿って落とす
		RockSlideOff = 10,
		-- とどめの吹き飛び（#633 の PM判断 2026-12-25。本人「より爽快により派手に」。Shitome.luau と Combat/Hanno）。プレイヤーか将の
		-- 攻撃で下忍を倒した時だけ使う。兵どうしの斬り合い・毒・交戦の計算の損害で倒れた体と、生きている敵の飛び方は変えない。
		-- 平らな地面での距離と高さは、のけぞりで倒した時が約 11・1.7、C4（55）が約 36・5、打ち上げ（50）が約 17・11 スタッド
		Shitome = {
			-- のけぞりの当たり（通常の 1〜5 段目）で倒した時の初速。ほかの反応もこれより低くは飛ばさない
			Nokezori = { Yoko = 28, Ue = 20 },
			-- 吹き飛びで倒した時は、技の Knockback に掛ける。横を伸ばしすぎると画面の外へ出るので、上へ振る
			Fukitobi = { YokoBai = 1, YokoJogen = 55, UeBai = 0.65, UeJogen = 38 },
			-- 打ち上げで倒した時。Chuugaeri は後ろへ宙返りする体の割合
			Uchiage = { YokoBai = 0.4, YokoKagen = 12, UeBai = 1.05, UeJogen = 55, Chuugaeri = 0.5 },
			-- 当たった姿で止める秒と、近い体から順に飛ばす波の速さ（スタッド/秒）、合わせた上限
			Tome = 0.05,
			Nami = 140,
			OkureJogen = 0.18,
			-- 空中で後ろへ反る角度の幅（度）と、そこへ寄せる秒。ひねりと横の傾きの幅（度。±）
			Sori = { 60, 80 },
			SoriByo = 0.18,
			Hineri = 35,
			Katamuki = 20,
			-- 宙返りの速さの上限（度/秒）。短い飛びで回すと、複製の間隔で粗く見える
			KaitenJogen = 480,
			-- 1 体ごとのばらつき。Hayasa は初速の割合（±）、Muki は向き（度。±）
			Barake = { Hayasa = 0.2, Muki = 14 },
			-- 着地で 1 回だけ跳ねる、落ちる速さの下限と、水平・上向きに残す割合
			Hane = { Saitei = 20, Yoko = 0.4, Ue = 0.3 },
			-- 最後に背中で滑る距離（スタッド）と秒
			Suberi = { Kyori = 1.5, Byo = 0.22 },
			-- 仰向けの姿の、地面から中心までの高さと、90 度に足す度（頭の側が下がる）
			Ne = { Takasa = 0.52, Katamuki = 10 },
			-- 着地の土けむり。Kankaku 秒ごとに Kazu 体まで、落ちる速さが Saitei 以上の着地だけ、カメラから Todoku スタッドまで
			Kemuri = { Kankaku = 0.1, Kazu = 6, Saitei = 15, Todoku = 110 },
			-- 制圧された拠点に残っていた兵を、拠点の中心から外へ飛ばす時の反応と技の強さ（EnemyService.chirasu。#637）
			Seiatsu = { Reaction = "Knockback", Tsuyosa = 46 },
			-- 将の最期（#635 の PM判断 2026-12-25。それまでは、通常の当たりで倒すとその場に静かに寝た）。技の強さは JoninScale を掛けてから
			-- この幅に収める。Studio で測ると、通常の当たりが約 16・高さ 4、無双の最終段が約 22・高さ 5 スタッド（遠くへ飛ばしすぎず、誰を
			-- 討ち取ったかが見えるようにする）。止める秒は下忍より長くして、討ち取った当たりの姿を見せる
			Sho = { Yoko = { 18, 36 }, Ue = { 32, 38 }, Tome = 0.12 },
		},
	},

	-- 無双の最終段の吹き飛び（#108 の PM判断 2026-11-04 21:04、本人「無双乱舞食らった時、その場でダウンというよりはぶっ飛んで欲しい。
	-- 下忍がプレイヤーのC4食らった時ぐらいぶっ飛んで」。値は 2026-11-04 の Studio で測った）。基準はプレイヤーの C4（Knockback 55）を受けた下忍で、
	-- 水平 約 20 スタッド・最高点 約 2・滞空 約 0.37 秒（MusouFuttobi.spec.luau）。C4 や通常攻撃、全部の攻撃の JoninScale は変えない。
	-- 判定の Futtobi の当たり（無双の最終段と、22:45 の PM判断の敵キャラの 3 段目とチャージの締め）だけ、技の Knockback にここの倍率を掛ける（Genin・Jonin・Shuryo は Combat/Hanno の JoninScale の代わり、
	-- Player は体を飛ばす初速。Knockback の差は残すので共通の固定距離にはしない）。窓口の SetMusouFuttobi でテストプレイの間だけ替えられる。
	-- プレイヤーの体はクライアントが物理の持ち主なので、拘束の速さを毎フレーム軌道どおりに書いて飛ばす（Combat/Push.tobi と PushController）。
	-- Jotai は飛んでいる間の Humanoid の扱い（Mama は何もしない、PlatformStand、Physics）。2026-11-04 の Studio で 3 つとも水平の速さ 55 を保ち、飛び方は同じだったので、状態を触らない Mama にした。
	-- Chikara は拘束の力の上限（Combat/Push の前進の拘束と同じ。重力と Humanoid の力に勝てる大きさで、体を浮かせられなければ上げて比べる）。
	-- Saidai は拘束で飛ばす秒の上限で、過ぎたら Roblox の物理に任せて落とす（段差や奈落）。
	-- Okure はサーバーが一度も空中を見なくても着地とみなす、平地の滞空の後の秒（クライアントの飛びが届くまでの遅れより長く）。
	-- ChakuchiDown は着地から起き上がりまで残すダウンの秒の下限で、サーバーが着地を見るまでの遅れ（2026-11-04 の Studio の 2 人のテストで約 0.2 秒）を足しても平地は今までのダウンの長さに収める（滞空 0.37 + 遅れ 0.2 + 0.2）。
	-- HoldMax は着地を待ってダウンを延ばす上限（ダウンの始めから。復帰できなくならないように）
	MusouFuttobi = {
		Genin = 1,
		Jonin = 1,
		Shuryo = 1,
		Player = 1,
		Jotai = "Mama",
		Chikara = 20000,
		Saidai = 1.2,
		Okure = 0.4,
		ChakuchiDown = 0.2,
		HoldMax = 5,
	},

	-- 上忍と首領の個体（と窓口で出した上忍）ののけぞりの窓（#99 の PM判断 2026-10-30 本人プレイフィードバック「敵がひるまない。
	-- ひるむようにしてほしい、戦いにくい」。開発の仮の値）。決め方は Hirumi.luau、体を動かすのは Combat/Hanno。
	-- 地上でのけぞりの攻撃を受けたら Byo 秒のけぞり（動かず、出している型をやめる。最中に受けたら受けた時刻から Byo 秒へ延ばす）、
	-- 1つの連なりでのけぞった秒数の合計が Gendo 以上になったら、明けてから Taisei 秒はのけぞらずに踏ん張る（足元の輪と火花。
	-- 殴り続けても同じのけぞりを延ばし続けない）。連なりは、最後の反応（のけぞり・起き上がり）が明けてから Tsunagi 秒の中に
	-- 次ののけぞりを受けたら続く。踏ん張る間に入ったら、のけぞりが明けてから Kaeshi 秒で次の型を選べ、踏ん張る間に出し始めた型と
	-- 明示的に耐える型（Kata 節の Taeru）は判定の終わりまで踏ん張る（反撃の機会を残す）。鬼神化はいつも踏ん張る。
	-- 吹き飛び・打ち上げはいつでも受ける。下忍の体の斬り（単騎の上忍。#102）は今までどおり押し戻すだけで、のけぞらせない。
	-- Byo と Gendo は上忍と首領で同じ（2026-12-27 本人の指示で標準化。前は Byo 0.3・0.25、Gendo 1.5・0.8 で、どの武器種もチャージの前に
	-- 動けた）。Gendo は、一番遅い連撃（金鬼）の 5 段目までの合計 2.9 秒より長くし、5 段目 → C6 まで 1 回は必ず通す。
	-- 首領の手強さは、踏ん張る間の長さと反撃の早さで付ける
	Hirumi = {
		Jonin = {
			Byo = NOKEZORI, -- のけぞる秒数
			Gendo = 3.5, -- 1つの連なりでのけぞれる秒数の合計（通常 5 段 → C6 が 1 回通る）
			Taisei = 2, -- 合計を使い切った後に踏ん張る秒数（袈裟斬り1回 1.2 秒が出し切れる長さ）
			Tsunagi = 1, -- 最後の反応が明けてから、この秒数の中に次ののけぞりを受けたら連なりを続ける
			Kaeshi = 0.3, -- 踏ん張る間に入ったら、のけぞりが明けてからこの秒数で次の型を選べる
		},
		Shuryo = {
			Byo = NOKEZORI,
			Gendo = 3.5,
			Taisei = 3,
			Tsunagi = 1.5,
			Kaeshi = 0.1,
		},
	},

	-- 敵軍の上忍と首領の個体のガード（#108 の PM判断 2026-11-04 20:48。率は PM の仮案で、秒は開発の仮の値）。プレイヤーの攻撃の段の開始ごとに
	-- 1回引き、当たったら Hanno 秒の後に構えて、正面の当たりを被ダメージ 0・反応なしで防ぎ、Guard 節の Oshi で押し戻される。
	-- 構えの間は型を選ばず歩かないので、回り込みと、型の後隙で崩せる。当たりが来なければ Keizoku 秒で解き、解いてから Kankaku 秒は引かない。
	-- 一度構えたら後の段で引き直さず、防ぐたびに残りを Iji 秒まで延ばし、始めてから Joshi 秒で打ち切る（#108 の PM判断 2026-11-04 22:45。可逆の初期案）。
	-- 1 回でも防いでいたら、解いた後に反撃する。はめの見張りの条件を満たせば固有の無双、そうでなければ Charge のチャージの型（予兆つき。待ちは縮めない）、どちらも
	-- 出せなければふだんの型を選ぶ。反撃の型は判定の終わりまで通常の当たりでのけぞらない。Charge は反撃の中で読む表で、飛ばす範囲（#108 の P2 の対応表）とは別に持つ。
	-- 名前のある将の開始率はアトザと同じ（同じ PM判断でカルマとアウン。旧 0.45。本人「アトザのガード比率が良い」。2026-12-15 から名前のある将の全員）。
	-- Hanno より発生の早い段（手裏剣の1段目は 0.05 秒）の最初の当たりは防げない（完全反応にしない）。名前の文字列は階級の判定に使わず、
	-- 人物の定義（Characters.namaeAriKa）と役目（首領か）で決める。Fusegu は防げる当たりの種類で、奥義と秘計は防がない（爽快感の軸の案。可逆なのでここで切り替える）。
	-- 反撃（GuardCounter）も防がない（防いだときの反応の間隔 CombatService の joninHanno を数え直していない）
	TekiGuard = {
		-- 敵軍の名前のある将は、伊賀1 の首領のアトザと同じ率（2026-12-15 の本人「伊賀1,2,3,4 共通の仕様として、
		-- ネームドの武将は伊賀1のアトザぐらいしっかりガード」。前はカルマ・アウン・アトザの表だけで、ほかの人物は Ippan）。
		-- Ippan は名前の無い役（護衛・追手・頭など）と試験用の NPC。
		-- Mikata は味方軍の名前のある将と付いてくる人物の率で、敵軍の将が型を出し始めたときに引く（2026-12-15 の本人「味方の将はガード率50%」）
		Ritsu = { Ippan = 0.15, Namae = 0.65, Shuryo = 0.65, Mikata = 0.5 },
		-- 伊賀1 だけ、アトザ・カルマ・アウンを 0.6 に（2026-12-18 の本人の依頼「全員のガード率を0.6に」「伊賀1だけ」）
		StageRitsu = {
			Iga1 = { Namae = 0.6, Shuryo = 0.6 },
		},
		Hanno = 0.1,
		Keizoku = 1.2,
		Kankaku = 0.6,
		Iji = 0.9,
		Tsunagi = 0.3, -- 構えを解くときに反撃するなら、次の判断（Jittaikaken 節の Interval 0.25 秒）まで構えたまま正面を防ぐ上限の秒。1 回の構えは最大 Joshi + Tsunagi 秒（#108 の PM判断 2026-11-05 07:30 で暫定採用）
		Joshi = 3,
		-- 通常の 3 連撃・袈裟斬り・連斬・手裏剣打ちと無双は入れない
		Charge = {
			Senpu = true,
			Daichiwari = true,
			Shogekiha = true,
			KarmaMawashi = true,
			KarmaHitomi = true,
			AunSenpu = true,
			AtozaJiwari = true,
			AtozaShogeki = true,
			-- 伊賀2 の襲来側 3 人（#194 の本人の試遊 2026-11-24）。狐白の抜き打ちと、Kari 節に残した咲耶の口寄せ・岩爺の術
			-- （入れている間だけ一覧に入る。JoninKotaiService）
			KohakuIai = true,
			KariSakuyaKuchiyose = true,
			KariGanziJutsu = true,
		},
		Kakudo = 140,
		MukiKakudo = 180,
		TodokuYoyu = 2,
		TodokuJoshi = 20,
		-- Kata と Musou は、敵軍の将の型が味方の人物の体に当たるときの種類（Kata.kogekiOf。本人の依頼 2026-11-29）。通常とチャージの
		-- 型は防げて、無双は防げない（プレイヤーの奥義を敵が防げないのと同じ線）
		Fusegu = {
			Attack = true,
			ChargeKogeki = true,
			GuardCounter = false,
			Ougi = false,
			Hikei = false,
			Kata = true,
			Musou = false,
		},
		-- 実際に防いだ当たりが Mado 秒の中に Kaisu 回に達したら、はめの見張りの用意を始める（#108 の PM判断 2026-11-04 20:48「連続ガード時も不意に無双乱舞」。
		-- PM の仮閾値は 8 回。2026-11-04 の Studio の連打（構えは 1 回 1.2 秒で、のけぞりと型の間は構えない）では 6 秒の最大が手裏剣 4〜6 回（一度だけ 15 回）・刀 2〜4 回で 8 回に届かず、
		-- 不意の無双が来なかったので 4 回にした。Mado は Kata 節の Hamari の Kigen と同じ 6 秒を起点にした別の値）。Kata 節の Hamari を持つキャラクターだけ。予兆・回避猶予・隙・待ちは今のまま
		Hamari = { Kaisu = 4, Mado = 6 },
	},

	-- 下忍の体（実体化圏の両軍の下忍の個体と、窓口で出した敵）の動き。敵軍の体は近くのプレイヤーへ近づいて攻撃する。
	-- 味方軍の下忍の個体はプレイヤーを狙わず、部隊について歩く
	EnemyAI = {
		AggroRange = 80, -- 敵軍の体は、この距離（スタッド）までのプレイヤーを狙う。狙う相手がいなければ、下忍の個体は部隊へ戻る
		AITickInterval = 0.25, -- 考える間隔（秒）
		-- 下忍 2 秒・将 3 秒（Jittaikaken 節の CorpseLifetime）の差は残す（PM の仮の判断 2026-12-01 #226。理由は未記録、値は変えない）
		CorpseLifetime = 2, -- 倒れた体を見せておく秒数。過ぎたら体をプール（KotaiPool 節）へ返す
		-- 敵がプレイヤーの手前で止まるときの、敵の体の縁からプレイヤーの中心までの距離（スタッド）。
		-- 敵はプレイヤーと重ならずに周りを囲む（攻撃が届く距離より手前で止まる）
		PlayerGap = 2,
	},

	-- 攻撃トークン。1人のプレイヤーを同時に攻撃できる下忍を絞り、攻撃トークンを持たない下忍は周りを囲んで待つ。
	-- 対象は敵軍の下忍だけ（上忍と首領は攻撃トークンなしで攻撃する。味方軍の下忍は攻撃しない）。計算は KogekiToken.luau にある
	KogekiToken = {
		PerPlayer = 3, -- 1人のプレイヤーを同時に攻撃できる下忍の数（攻撃トークンの数）
		Range = 20, -- プレイヤーからこの距離（スタッド）より近い下忍だけが受け取る。持っている下忍が離れたら返す
		Interval = 1.5, -- 攻撃して返された攻撃トークンを、次の下忍へ渡すまでの秒数
		Rest = 2, -- 攻撃して攻撃トークンを返した下忍が、次に受け取れるまでの秒数
		MaxHold = 4, -- 受け取ってからこの秒数たっても攻撃しない下忍は返す（のけぞらされ続けた、近づけない）
		WaitGap = 5, -- 攻撃トークンを持たない下忍が囲んで待つ位置。攻撃する下忍が止まる位置より、この距離（スタッド）だけ外
	},

	-- プレイヤーの視界。クライアントがカメラの位置・向き・画角を送り、サーバーは下忍を出撃メンバーの視界の外に出す。
	-- 判定は CameraView.luau にある
	CameraView = {
		Interval = 0.5, -- クライアントがカメラを送る間隔（秒）。サーバーはこれより短い間隔で届いた分を捨てる
		Stale = 3, -- 最後に届いてからこの秒数を過ぎたカメラは使わず、キャラクターの向きで代える
		Margin = 14, -- 下忍の部隊を出す位置の周りのこの半径（スタッド）が視界に少しでもかかれば、見えているとみなす（部隊の広がり ±8 と体の大きさ）
		FarDistance = 250, -- カメラからこの距離（スタッド）より遠い位置は、見えないとみなす
		MaxDistance = 200, -- キャラクターからこの距離（スタッド）より遠いカメラは受け付けない
		FallbackHeight = 2, -- カメラが届いていないときに見る位置の、キャラクターの中心からの高さ（スタッド）
		FallbackFov = 70, -- カメラが届いていないときの縦の画角（度）
		FallbackAspect = 1.78, -- カメラが届いていないときの画面の横と縦の比（16:9）
		-- 出撃地点や再出撃の拠点に出現し直したときに、カメラを体の後ろへ戻して見下ろす角度（度）。
		-- Roblox 標準のカメラが出現したときに付く角度と同じ（SpawnCameraController）
		SpawnPitch = 15,
		-- カメラからこの距離（スタッド）より先へ出現し直すときは、体が届くより先にカメラを行かせる（SpawnCameraController。#592）
		SakiDistance = 1000,
		-- そのとき、サーバーが行き先を知らせてから体を出すまで待つ秒数。待たないと、行き先と体が同じ時に届く
		SakiMachi = 0.4,
		-- 戦闘の間、カメラの注視点を体の真上へ寄せる高さ（スタッド。Humanoid.CameraOffset の Y。#159 の本人の決定
		-- 2026-11-24「D 注視点を上へ」。どのステージも共通）。体が画面の下へ下がり、その分だけ奥（上部の HUD の下）が見える。
		-- 上へ寄せるだけなので、振り向いても画面は揺れない。ロビー・イベントシーン・決着・リザルトでは 0（ChushiController）
		-- 2026-11-28 に 1.5 → 2.0（#182。本人「少しだけカメラの中央を下に下げてプレイヤーの前方の視認性をあげて」。体をもう少し
		-- 下げて奥を見せる向きと読んだ仮の値）
		ChushiUe = 2.0,
	},

	-- ガードを始めたときに、キャラクターの向きは変えず、カメラの水平の向きだけをキャラクターの正面へ短く回してそろえる
	-- （#56 の PM判断 2026-10-24 13:27。押している間は固定しない。敵へは向けない）。ズームの距離と上下の角度は今のまま。
	-- 計算は GuardCamera.luau、カメラを動かすのは GuardCameraController
	GuardCamera = {
		Duration = 0.18, -- 正面へそろえ終わるまでの秒数（仮の値。PM判断の 0.15〜0.2 秒の間）
		MinAngle = 3, -- カメラとキャラクターの正面の水平の角度の差がこの度数より小さければ、回さない
	},

	-- 下忍の個体の枠の配分。個体として出せる下忍の上限（GeninKotai 節の MaxKotai）を、
	-- 近いプレイヤーのまとまりごとに人数の比で分ける。計算は KotaiHaibun.luau にある
	KotaiHaibun = {
		GroupDistance = 80, -- この距離（スタッド）以内のプレイヤーをたどってつなぎ、1つのまとまりにする
	},

	-- 実体化圏の下忍の個体。出撃メンバーの近くに入った両軍の部隊から、下忍を個体として出し、離れたら部隊に戻す。
	-- 出す・消すの半径は Jittaikaken 節、上限の配分は KotaiHaibun 節、数の計算は GeninKotai.luau にある
	GeninKotai = {
		-- サーバー全体で個体として出す下忍の上限（両軍とパーティー全体の合計。1人あたりでも敵軍だけでもない）。
		-- #76 の PM判断（2026-10-21 15:49、本人の指示）で 40 から 60 に、2026-10-24 09:38 の PM判断（本人の指示「全体60もあれだな。
		-- 80ぐらいにしてみよか」）で 60 から 80 にした。測るときと戻すときは窓口の SetMaxKotai で 60・40 などに替える
		-- （テストプレイを止めれば消える）。既定を戻すときは KotaiPool 節の Prewarm・MaxIdle も戻す。
		-- 2026-11-27 の本人の指示（「一画面に表示できる兵数制限…2倍ぐらいにしといて。多分大丈夫なので」）で 80 から 160 にした
		MaxKotai = 160,
		-- 出撃メンバーに 1 人でもタッチの端末（スマホ・タブレット）がいる戦場の、個体の上限に掛ける倍率（GeninKotai.capOf。
		-- #204 の本人の依頼 2026-11-29「タブレットとスマホで重いので、7掛けぐらいにできる？」）。160 → 112（1 人の味方軍の枠は
		-- 40 → 28）。全ステージ共通で、PC だけの戦場は変わらない。1 で端末を問わず同じ（前の動き）。プールの先読みと置ける数も
		-- この上限に合わせる（GeninKotai.poolOf）。実機の重さは本人が見る。まだ重くても、本人に聞くまでこれより下げない
		TouchBairitsu = 0.7,
		-- ステージごとの個体の上限（書いたステージだけ、MaxKotai の代わりに使う。GeninKotai.maxKotaiOf）。今は書いたステージが無い。
		-- 伊賀2 の新しい配置は 2026-11-28 に 200 にしたが（#203）、#205 の本人の言葉 2026-11-29「伊賀1と違う点があればやめて
		-- ほしい」で消し、伊賀1 と同じ 160 に戻した。個体のプールの用意（KotaiPool 節の Prewarm・MaxIdle）は、出撃のときに
		-- この上限の倍率で増やす（GeninKotai.poolOf。200 なら敵軍 200・味方軍 50 を先に作る）
		MaxKotaiStage = {},
		-- MaxKotai を出撃メンバーのまとまりごとに人数の比で分けた取り分のうち、味方軍の個体に回す割合の上限。
		-- 1人なら 160 × 0.25 = 40 体、離れた2人なら 80 体ずつのうち 20 体ずつ（切り捨て）。敵軍はまとまりの枠の残りを使う
		MikataRate = 0.25,
		-- ステージごとの、味方軍の個体に回す割合の上限（書いたステージだけ、MikataRate の代わりに使う。GeninKotai.mikataRateOf。
		-- #704）。合計の上限は変わらないので、味方軍が増えた分だけ敵軍が減る。味方軍のプールの用意もこの割合に合わせる
		-- （GeninKotai.poolOf）。値はステージごとの節に書く
		MikataRateStage = {},
		-- まとまりの味方軍の上限のうち、将へ走る増援の部隊と奇襲の戦いの間の伏兵部隊だけが使える共用枠の数。
		-- min(KyoyoWaku, floor(味方軍の上限 × KyoyoWariai)) で、1人（味方軍の上限 20）なら 4、離れた2人（10 ずつ）なら 2 ずつ、
		-- 3人（6 ずつ）と4人（5 ずつ）なら 1 ずつ。ほかの味方軍の部隊の目標の合計は、味方軍の上限 − 共用枠まで（1人なら 16）。
		-- この人数ごとの数は MaxKotai 80 のときの値。2026-11-27 からの 160 では、1人なら味方軍の上限 40・共用枠 4・ほかの部隊 36。
		-- 増援・伏兵の部隊が先に取るのは合わせてこの共用枠の数まで（1人なら 4）で、残りの兵はほかの部隊と同じく、味方軍の上限 −
		-- 共用枠の中で兵数の比で分ける（#181・#113 の PM判断 2026-10-24 11:52「先取りは共用枠分まで（1人なら合計4体）、残りは
		-- 通常配分」。前は先に兵数まで分けていて、兵 20 の伏兵が奇襲するとほかの味方の部隊の目標が 0 になった）。使われていない間の
		-- 空きは敵軍の目標へ回るので、両軍の合計と味方軍の上限は変わらない。空きにほかの部隊の目標より多く見えている個体が入った分
		-- （はみ出し）は、味方軍の予算と需要に数え、増援・伏兵の先取りから二重に引かない（#181 の PM判断 2026-10-24 15:45）。
		-- #181 の PM判断 2026-10-24 09:52 の見直し条件
		-- （20枠でも伏兵が枠待ちで出ない）による仮の値。開発者の Studio（試験用ステージ・上限 80）で、味方の部隊 Tsuika1 の見えている個体が味方軍の枠 20 を押さえ
		-- （DumpKotaiHaibun の mikataCap 20・held 20・mikataKotai 20）、発動した伏兵 Fukuhei1（兵 20）の個体が 24 秒のあいだ出ず
		-- （21 秒目から 3 体）、#181 の増援も 10 便のうち 1 便が見えないまま合流した。比べるときは窓口の SetKyoyoWaku で替える
		KyoyoWaku = 4,
		KyoyoWariai = 0.2,
		-- 味方軍の個体を出すために、敵軍の個体に枠の返却を求める数を、前の返却が済むたびにこの数ずつ増やす（少しずつ返させる）。
		-- 1回の判断で返すのはおよそこの数（味方軍の目標 20 なら 2 体ずつ 10 回）
		MikataReclaimStep = 2,
		Interval = 0.5, -- 出し入れを決める間隔（秒）
		MaxPerTick = 8, -- 1回の判断で出す個体の上限（まとめて出して負荷の山を作らないように）
		-- ステージごとの、1回の判断で出す個体の上限（書いたステージだけ、MaxPerTick の代わりに使う。GeninKotai.maxPerTickOf）。
		-- 今は書いたステージが無い。伊賀2 の新しい配置は 2026-11-28 に 16 にしたが（#203。1 秒に 16 体 → 32 体）、#205 の
		-- 本人の言葉 2026-11-29（砦に近づくと湧きすぎる）で消し、伊賀1 と同じ 8 に戻した。比べるときは窓口の SetMaxPerTick
		MaxPerTickStage = {},
		-- 味方軍の部隊が返却を求めている間（敵軍の補充を止めている間）も、味方軍の目標の分を残した枠の空きは敵軍へ出すステージ
		-- （GeninKotai.fill の tomeNokori。#203 の PM判断 2026-11-28）。書かないステージは今までどおり、求めがある間は敵軍へ
		-- 1 体も出さない。2026-11-28 の Studio（伊賀2 の味方拠点。上限 200）で、味方軍の個体が 43/46 で足りない間、枠が 70 以上
		-- 空いているのに敵軍が 82 → 96（5 秒）しか増えなかった。交戦で味方軍の個体が倒れ続けると、求めが毎回立って補充が止まり続ける。
		-- 敵軍が出るのは 枠 − max(味方軍の目標の合計 + はみ出し, 味方軍が押さえている数) までなので、空いた枠は今までどおり
		-- 味方軍に先に回る。比べるときは窓口の SetHojuTomeNokori。
		-- 今は書いたステージが無い（伊賀2 の新しい配置は #205 の本人の言葉 2026-11-29 で消し、伊賀1 と同じに戻した）
		HojuTomeNokoriStage = {},
		-- 敵軍の個体を出す速さの上限（#481。本人 2026-12-10「兵の湧きはどこも一定にしてほしいね。伊賀3ぐらいがいいのよ」）。
		-- 出撃メンバーのまとまり（DumpKotaiHaibun の group）ごとに、直近 Byo 秒に新しく出した敵軍の個体（倒された分の補充も、
		-- 新しい部隊の出現も、出し直しも数える。味方軍は数えない）を Kazu × まとまりの出撃メンバー数の体までにする（#481 の
		-- PM判断 2026-12-10 20:10。Kazu は 1 人あたり）。全ステージで同じ値（計算は
		-- TekiShutsugenJogen.luau）。数はメンバーごとに持ち、まとまりの数はメンバーの和（まとまりが分かれても続く）。
		-- Kazu は伊賀3 の測った数（窓口の DumpTekiShutsugen の madoSaidai。2026-12-10 の Studio、1 人で通常攻撃を続けて 60 秒:
		-- 前線の陣 265・奥曲輪の中 421・敵本陣の入口 484）の最大を丸めた 490。同じ測り方で伊賀4（#480 の後）は 209・378・514 で、
		-- 敵本陣の入口だけが上限に当たる。比べるときは窓口の SetTekiShutsugenJogen
		TekiShutsugenJogen = { Byo = 60, Kazu = 490 },
		Spread = 10, -- 部隊の位置からこの半径（スタッド）の中に個体を出し、戦う相手がいない個体はこの中へ戻る
		-- 部隊の位置の周り（Spread）に出し入れしてよい位置が無いとき（出撃メンバーの近くで、視界の中）、部隊の位置から
		-- Spread〜この半径（スタッド）の輪の中の、視界の外の位置に出す。出た個体は相手か部隊の位置へ歩く（#76）
		WideSpread = 40,
		PopDistance = 100, -- 出撃メンバー全員からこの距離（スタッド）より遠い位置なら、視界の中でも出し入れしてよい
		ViewMargin = 3, -- 個体を出し入れする位置の周りのこの半径（スタッド。体の大きさ）が視界にかかれば、見えているとみなす
		HomeRadius = 4, -- 戦う相手がいない個体は、部隊の中の自分の位置からこの距離（スタッド）より離れたら歩いて戻る
		-- 空待ち（敵軍の拠点の範囲の中に出撃メンバーがいて、その拠点の敵軍の部隊に兵数が残るのに、個体が1体も出ていない）が
		-- この秒数続いたら、その拠点の敵軍の部隊の個体を、視界の中でも煙玉の見た目を添えて出す（#76）。
		-- 2026-10-21 15:52 の #134 の PM判断で 1.5 から縮めた。守備が 0 になって補充した拠点では、補充の待ち（Kyoten 節の
		-- HojuMachi）をこの待ちに数え、補充の待ちとこの待ちを重ねない（補充した時に待ちを HojuMachi 秒たったところから数える）
		KaramachiWait = 0.5,
		-- 空待ちで視界の中に出すときは、出撃メンバー全員からこの距離（スタッド）より離れた位置に出す（目の前には出さない）
		KaramachiMinDistance = 15,
	},

	-- 下忍の個体の体のプール（#83）。使い終えた体を壊さずに、ひな形（種類・軍・色）ごとのプールへ返して使い回す。
	-- 数え方は KotaiPool.luau、体の出し入れは EnemyService にある
	KotaiPool = {
		-- 先読みの数。出撃したときに先に作っておく体の数（そのステージの軍のひな形ごと）。個体の上限と同数にする
		-- （敵軍は GeninKotai 節の MaxKotai、味方軍は MaxKotai × MikataRate の切り捨て。近くに味方軍の部隊がいなければ、
		-- 敵軍は MaxKotai まで出す）
		-- GeninKotai 節の MaxKotaiStage に書いたステージは、先読みの数と下の MaxIdle を、そのステージの上限 ÷ MaxKotai の
		-- 倍率で増やす（切り上げ。GeninKotai.poolOf。#203）。MikataRateStage に書いたステージは、味方軍だけその割合 ÷ MikataRate の
		-- 倍率も掛ける（#704）。ここの数は既定の上限（MaxKotai）と割合（MikataRate）のステージの値
		Prewarm = {
			Mikatagun = 40,
			Tekigun = 160,
		},
		-- プールに置ける体の数の上限（ひな形ごと）。超えて返された体は壊す。倒れた体を見せている間に出し直した分を
		-- 作り直さずに済むよう、先読みの数より多くする（先読みの 1.5 倍。味方軍は切り上げ）
		MaxIdle = {
			Mikatagun = 60,
			Tekigun = 240,
		},
		PrewarmPerFrame = 2, -- 先読みで1フレームに作る体の数（まとめて作って負荷の山を作らないように）
	},

	-- 下忍の個体の上限を比べる負荷の記録（#76 の PM判断 2026-10-21。窓口の StartKotaiFuka・DumpKotaiFuka）。10/21 に上限
	-- MaxKotai を 40 → 48 → 60 で比べ、15:49 の判断で既定を 60 に、2026-10-24 09:38 の判断（本人の指示）で 80 にした。
	-- 2026-11-27 の本人の指示で既定は 160。
	-- 上限を替えて比べるのは窓口の SetMaxKotai（GeninKotaiService）。数え方は KotaiFuka.luau、記録を取るのは KotaiFukaService。
	-- ゲームの動きは変えない。比べるための仮の値
	KotaiFuka = {
		Interval = 0.25, -- 個体の数と出撃メンバーの周りの敵軍の下忍を数える間隔（秒）
		MemoryInterval = 1, -- メモリと Instance の数を調べる間隔（秒）
		-- プレイヤーの攻撃の届く範囲とみなす、出撃メンバーからの水平の距離（スタッド）。通常攻撃の斬り（箱の奥行き 7・扇の半径 8）に
		-- 下忍の体の半径を足した仮の値
		KogekiKyori = 10,
		-- 近くとみなす距離。数歩で攻撃しに行ける距離（手裏剣の届く 28〜30 と同じくらい）の仮の値。空白の判定にも使う
		ChikakuKyori = 30,
		-- 近くに攻撃できる敵軍の下忍がいない間が、この秒数以上続いたら空白の1回に数える（数える間隔 0.25 秒の 4 回分）
		KuhakuMin = 1,
		MaxByo = 900, -- 記録を続ける上限の秒数。過ぎたら止める（標本を増やし続けない）
		-- 警戒線（#76 の PM判断の、未検証の仮の比較基準）。サーバーの Heartbeat の間隔の p95 がこのミリ秒を超えたら印を付ける
		KeikaiHeartbeat = 20,
		-- クライアントの描画のフレーム時間の p95 の警戒線（ミリ秒）と、直前の既定（80 体なら 60 体。#76 の PM判断 2026-10-24 11:52）と比べて p95 が悪いとみなす割合（測る道具が使う）
		KeikaiFrame = 33.3,
		KeikaiAkka = 0.2,
		-- 時間の内訳（#76 の PM判断 2026-10-21 11:50。移動と、攻撃できる範囲に敵がいない待ちを分ける）。攻撃の届く範囲に
		-- 下忍も上忍・首領もいない間、この速さ（スタッド/秒）より速く動いていれば移動、遅ければ手待ち（HojuTempo 節と同じ値）
		IdouSokudo = 2,
		-- 出撃メンバーが近くの下忍を倒してから、この秒数の内に近くの下忍がいなくなった空白を撃破の後（増援の再出現を待つ間）とみなす
		-- （数える間隔 0.25 秒の 4 回分）
		GekihaGo = 1,
		-- 需要の山。出し入れの判断の需要がこの値以上だった回数を数える（10/21 に比べた上限の 40・48・60（旧既定の 40 と、
		-- 10/24 までの既定の 60）と、2026-10-24 09:38 の #76 の PM判断からの既定の 80、2026-11-27 からの今の既定の 160）
		JuyoShikii = { 40, 48, 60, 80, 160 },
		-- 需要がこの値を超えた判断の続きを場面として一覧に残す。一覧はこの件数まで（超えた分は数だけ）。
		-- 旧既定の上限 40 のまま（10/21 の記録と比べる値）。今の上限に届いたかは、上限の滞在（todoita）で数える
		BamenJuyo = 40,
		BamenMax = 20,
		-- クライアントの同時記録（KotaiFukaController）。RenderStepped の回数が Heartbeat のこの割合より少なければ、描画を
		-- 間引いているとみなす（Studio の窓が前面でないと 15 fps に落ちる。15 / 60 は 0.25）
		KanbikiWariai = 0.9,
		-- 入力の反応は、待機の間に前の送信からこの秒数以上空けて送った行動を測り、この秒数の内に行動の始まりが届かなければ
		-- 届かなかったに数える
		HannouKankaku = 0.5,
		HannouSaidai = 1,
	},

	-- 体の重なりをよける（#196 の本人の試遊 2026-11-23「咲耶と狐白が重なって登場する」「敵武将同士、敵兵同士、敵武将と敵兵、
	-- プレイヤーとそれぞれの敵が重ならないように。全ステージ共通」）。体は互いにぶつからない（CollisionGroups.luau）ので、歩く先を
	-- 重なった分だけずらす（EnemySpacing.luau の zure・modoriSaki、サーバーの Kasanari.luau）。兵数・同時に出す個体の上限・
	-- 散らばりの半径（GeninKotai 節）は変えない
	Kasanari = {
		-- プレイヤーの体の半径（スタッド）。下忍・上忍・付いてくる人物が、狙っていないプレイヤーの体をよけるのに使う
		PlayerHankei = 1.5,
		-- 上忍と首領・付いてくる人物が、ほかの将・人物・プレイヤーの体の縁からあける余分な間（スタッド）。
		-- 止まる位置の幅（0.75）より大きくして、止まったときに体の縁が触れないようにする
		ShoYoyu = 1,
		-- 下忍が、上忍と首領・付いてくる人物・プレイヤーの体の縁からあける余分な間（スタッド。下忍どうしには足さない）
		HeiYoyu = 0.5,
		-- 重なりがこれ（スタッド）より小さければ、立っている体はよけない（小刻みに動かない）
		MinZure = 0.3,
		-- 戻る位置へ歩く体が、1 回の判断でずらす量の上限（スタッド）。大勢に囲まれても戻る位置から遠くへ弾き出さない
		MaxZure = 6,
		-- 戻る位置へ歩く体が重なっているときに、歩く向きのこの距離（スタッド）先の点をずらす。1 回の判断で歩く距離
		-- （上忍 14 × 0.25 秒 = 3.5）より長くして、次の判断まで歩き続けられるようにする
		Mae = 6,
		-- 再起した上忍を、再起先の中心からこの距離（スタッド）より近くにほかの将がいるときに、中心からずらす（ずらす並べ方は
		-- 同じ拠点から始まる将の率いる部隊と同じで、加勢の上忍の KaseiJonin 節の Zure・ZureKazu・ZureWariai。KaseiJonin.zureOf）
		SaikiHanare = 6,
		-- 近くの体の一覧を作り直す間隔（秒）。判断の刻み（EnemyAI 節の AITickInterval 0.25 秒）より短くする
		Kioku = 0.1,
		-- 将の体の周りの穴（#196 の PM判断 2026-11-28 20:20。伊賀1 の通常操作で、移動中の敵将といちばん近い下忍の体の間が
		-- 1 未満の標本が 1〜3 割あった。戻る位置へ歩く下忍が、同じ列を歩く将の体を通り抜けていた）。狙う相手のいない下忍
		-- （戻る位置へ歩く・立っている）は、上忍と首領・付いてくる人物の体の中心から「将の体の半径 + 下忍の体の半径 + ShoAna」
		-- （スタッド）の円の中を戻る位置にせず、歩く線が円を横切るなら横を回り、中にいれば外へ出る（EnemySpacing.anaSoto・
		-- anaYoke）。プレイヤーを狙う・個体戦・将へ斬りかかる下忍と、プレイヤーの体には使わない。0 で穴をあけない（前と同じ動き）。
		-- 仮の値で、遊んで確かめた値ではない
		ShoAna = 1,
		-- 歩く線が穴を横切るかを、この距離（スタッド）先まで見る。1 回の判断で歩く距離（下忍 12 × 0.25 秒 = 3）より長くする
		ShoAnaMiru = 8,
		-- 同じ位置（中心の間が DoshinHanare スタッド以内）の部隊を率いる同じ軍の将が 2 人以上いるとき（拠点に着いた 2 隊は中心が
		-- そろい、同じ道を同じ速さで進む）、ID の順の 2 人目からの体の戻る位置を、部隊の位置からこの距離（スタッド）ずらす
		-- （並べ方は加勢の上忍と同じで、北から時計回りに 1 周 KaseiJonin 節の ZureKazu 人。KaseiJonin.doshinZureOf）。部隊の
		-- データの位置・経由点・速さは変えない（ずらすのは体の戻る位置だけ）。0 でずらさない（前と同じ動き）
		DoshinZure = 5,
		DoshinHanare = 2,
		-- 同じ相手（プレイヤー・付いてくる人物・味方軍の将）を狙う敵軍の将が 2 人以上いるとき、相手の周りで止まる位置どうしを
		-- あける間（スタッド。#196 の PM判断 2026-11-29 17:15。同じ相手を狙って止まった将どうしが同じ位置に重なり、予兆の
		-- 出どころが読めなかった）。変えるのは相手の周りの角度だけで、相手からの距離（Kata 節の Maai）・型・踏み込み・狙う相手は
		-- 変えない（EnemySpacing.semeNarabi、Kasanari.shoSemeSaki）。将は止まる位置の幅（0.75）の手前で止まるので、止まった
		-- 2 人の間を 3 以上にするために 3 + 0.75 × 2 にしている。1 人だけで狙っている間は使わない。0 でずらさない（前と同じ動き）。
		-- 相手の周りの輪に空きが残る人数（5 人まで）では、この値より体の間（体の半径 2 × 2 + ShoYoyu 1 = 5）が広いので体の間で
		-- 並べ、将どうしにも重なった分のずらしを一緒に掛ける（PM判断 2026-11-29 20:11。EnemySpacing.semeAidaOf）。この値の
		-- ままで並べるのは、それより多い人数のときだけ
		SemeAida = 4.5,
		-- 前の判断でずらした側と逆の側のほうが、あける角度のこの割合より近くなるまで、ずらす側を替えない（同じ将は同じ側。
		-- 2 人が同じ向きに重なったときに、わずかな位置の揺れで左右が入れ替わらないように）
		SemeNebari = 0.5,
	},

	-- 近くの味方への短い加勢（#102 の PM判断 2026-11-21・2026-11-27。本人「敵武将と戦ってる」「味方武将や味方兵が10m先で
	-- 棒立ち」）。味方軍の上忍と首領は、持ち場（率いる部隊の位置の周りの追いかける範囲。Kata 節の ChaseRadius）を守りながら、
	-- 近くで実戦の最中の敵軍の将へ短く加勢し、相手がいなくなれば今までどおり持ち場へ戻る。味方軍の下忍の体は、部隊を率いる
	-- 敵軍の将にも少数だけ斬りかかる（単騎の将への斬りかかりと同じ仕組み。Tanki.semeOf）。判断は Engun.luau。値は PM の仮の枠
	Engun = {
		-- 味方の将の当たりで止まらない敵軍の将の役どころ（#685 の本人の指示 2026-12-28）。true の役どころの将は、味方の将の当たりでは
		-- のけぞらず吹き飛ばず、ダメージと軽い押しだけになる。Shuryo は首領の格（Jonin.shuryoKakuKa）、Kyoteki は強敵（段の表
		-- Dankai.luau の kyoteki の行の将）。人物・ステージでは分けない。プレイヤーの攻撃の効き方は変わらない
		Tomaranai = { Shuryo = true, Kyoteki = true },
		-- 加勢に入る距離（スタッド）。加勢する味方軍の将から、実戦の最中の敵軍の将までがこの内
		KohoHani = 25,
		-- 加勢を続ける距離（スタッド）。いったん入った相手がこれより離れたら手放す（KohoHani より長くして、縁で出入りしない）
		RidatsuHani = 35,
		-- 敵軍の将 1 人へ加勢に入れる味方軍の将の数（全軍で囲まない）
		ShoWaku = 1,
		-- 部隊を率いる敵軍の将 1 人へ斬りかかる味方軍の下忍の体の数（単騎の将は Tanki 節の Kogekisha のまま）
		HeiWaku = 2,
		-- 敵軍の将が最後に攻撃を受けてから、実戦の最中とみなす秒数（狙う相手を持つ間は、この秒数によらず実戦の最中）
		Kioku = 5,
		-- 味方軍の将の型が敵軍の将へ与える威力の倍率（型の威力に掛けて、将への正規の被ダメージの受け口へ渡す）。
		-- 味方だけで敵将を片付けないよう小さくする（付いてくる人物の 1 撃は Tsuiju 節の Shinro の ShoDamage 3）。
		-- 同じ敵軍の将へ向かっている味方軍の将が 2 人以上いる間は、この 1 人分を人数で割る（#361。Engun.iryokuOf）
		ShoBairitsu = 0.5,
		-- ほかに戦う相手（狙える敵軍の下忍の体）のいない味方の将（上忍と首領の個体・付いてくる人物）が、敵軍の将へ向かう
		-- 距離の上限（スタッド。味方の将から敵軍の将まで。#361 の PM判断 2026-12-05 20:21「狙える敵の下忍の体がいない将は、
		-- 近くの敵将へ向かう」。Engun.neraiOf）。この間は ShoWaku・KohoHani・実戦の最中・付いてくる人物の陣からの距離
		-- （Tsuiju 節の SemeHani）を見ない。Kata 節の AggroRange・Tsuiju 節の Shinro の ShoHani と同じ 50（将がこちらを
		-- 狙い始める距離）。上忍と首領の個体は、持ち場からの上限（追いかける範囲）が今までどおり先に効く。仮の値
		AiteNashiHani = 50,
	},

	-- 将の登場の煙（#336。本人 2026-12-05「ぱっと出てくると変なので拠点兵の補充の時みたいに煙がでてから出現みたいにしたい」）。
	-- 将が登場した時（JoninService.tochaku・saiki）だけ、体を出す前に拠点兵と同じ煙（Vfx.smoke）を出す。決まりは Tojo.luau、
	-- 出すのは JoninKotaiService。どれも仮の値で、遊んで決める
	Tojo = {
		-- 煙を出してから体を見せるまでの秒（目安 0.2〜0.3 秒）。体の出し入れは Jittaikaken 節の Interval（0.25 秒）ごとに
		-- 確かめるので、Interval 以下なら次の回（0.25 秒後）に体が出る
		Okure = 0.2,
		Takasa = 2.5, -- 煙の中心の、地面からの高さ（スタッド。全高 5 の体の中ほど）
		-- 体を見せる瞬間にも同じ煙をもう 1 回重ねるか（煙は 0.62 秒で消え、0.25 秒後には薄れ始めているので、体が煙の中から
		-- 現れるように重ねる。false にすると最初の 1 回だけ）
		Kasane = true,
	},

	-- 拠点の守備の補充を拠点の中央と四隅から出す（#482 #631。本人 2026-12-10「入口で敵拠点兵を倒したあと、拠点の外の背後から敵拠点兵が
	-- 補充される。敵拠点の中央から湧くように全ステージ一律」）。両軍の拠点の守備の部隊の個体を、部隊が拠点の範囲の
	-- 中にいる間は、拠点の中央（に一番近い歩ける点）の周りと四隅に出す。視界の中なら、将の登場と同じ煙（Tojo 節の Okure・Takasa・Kasane）を
	-- 先に出してから体を出す。決まりは ShubiChuo.luau、出すのは GeninKotaiService。どれも仮の値
	ShubiChuo = {
		Enabled = true,
		SagasuHankei = 48, -- 中央から歩ける点を探す半径（スタッド）。この中に無ければ今までの決まり（部隊の周りの視界の外）で出す
		SagasuKizami = 4, -- 歩ける点を探す格子の間隔（スタッド）
		-- 歩ける点の地面の高さと、拠点の目印の下の面（地面の高さ）の差の上限（スタッド）。これより高い所（屋根・櫓の上）は選ばない
		TakasaSa = 6,
		KaradaHaba = 3, -- 歩ける点の上に空いていてほしい体の箱の幅（スタッド。下忍の体の幅と少しの余り）
		KaradaTakasa = 5, -- 同じく高さ（スタッド。全高 5）
		Hankei = 8, -- 歩ける点からこの半径の中に個体を出す（体が重ならない広さ）
		-- 煙を出してから体を出すまでを待つ上限の秒。これを過ぎた煙の予約は捨てて、出し直すときに煙から出し直す
		Kigen = 2,
		-- 中央と四隅の 5 か所から、2〜3 体のかたまりで出す（#631。本人 2026-12-25「必ず真ん中から出るので単調」「2,3人かたまりずつで
		-- 拠点の真ん中、四隅のどこからか出る」）。false で中央だけ（窓口の SetShubiChirasu で比べる）
		Chirasu = true,
		SumiWariai = 0.6, -- 四隅の点の、中心から範囲の縁までの割合（80 四方なら中心から東西・南北へ 24 ずつ）
		SumiSagasu = 12, -- 隅の点から歩ける点を探す半径（スタッド）。この中に無ければその隅は使わない
		KatamariMin = 2, -- 足りない数がこれより少ない間は、下の MatsuNokori まで待つ（敵軍だけ）
		KatamariMax = 3, -- 1 つのかたまりの体の数の上限
		KatamariHankei = 4, -- かたまりを出す半径（スタッド。体の幅 3 が 3 体並ぶ広さ）
		MatsuNokori = 4, -- 待つのは、場に出ている体がこの数より多い間だけ（少なければ 1 体でもすぐ出す）
		MemberHanare = 20, -- 出撃メンバーからこの距離（スタッド）の内の場所からは出さない
	},

	-- イベントシーンでカメラを切り替える前に、新しく出す役者の体が見える状態になるのを待つ決まり（#521。EventSceneController）。
	-- どちらも Studio の録画で見て直す仮の値（カットごとの待った秒は出力の [SceneKeisoku]）
	EventSceneMachi = {
		Jogen = 0.8, -- 待つ上限の秒。過ぎたら体が見えていなくても切り替える（次の手順の時刻が先なら、そこまで）
		Koma = 3, -- 体の素材を読み終えてから切り替えるまでに描くコマ数
		Ireru = 0.5, -- 役者を workspace に入れてから、骨の体が描かれるまでに待つ秒（録画で、0.3 秒では空のコマが残り、0.5 秒では無い）
		Takasa = 600, -- 出番の前の役者を待たせる、立ち位置からの高さ（スタッド。カメラに写らない上空）
		Hajimari = 3, -- 出撃の幕開けの後、開始のシーンが届くまで黒で待つ上限の秒。届かなければ黒を外す（#701）
	},

	-- イベントシーンの場の仕掛け（#660。ShiinDogu）
	EventSceneDogu = {
		-- 置物を落とす（手順 Kuzusu）。Okure は端の部品が落ち始めるまでの秒の、手順の秒に対する割合、Omosa は落ちる速さの増え方
		-- （スタッド/秒²）、Fukasa はこの深さまで落ちたら見えなくするスタッド、Mawari は回る速さの上限（度/秒）、Hankei は爆発の輪の半径
		Kuzusu = { Okure = 0.5, Omosa = 60, Fukasa = 30, Mawari = 70, Hankei = 26 },
		-- 置物を動かす間の波の揺れ（手順 Hakobu。#687）。上下のスタッド、左右の傾き（度）、1 往復の秒
		Hakobu = { Joge = 0.14, Katamuki = 0.8, Shuki = 3.4 },
		-- カメラのそばから当てる明かり（EventScene の hojo。#687）。色・明るさ・届く距離、カメラから右・上へずらす距離、画面に足す
		-- 明るさとコントラスト
		Hojo = {
			Iro = { 255, 226, 196 },
			Hikari = 0.45,
			Todoku = 24,
			Yoko = -2.5,
			Ue = 2,
			Akarusa = 0.04,
			Kontorasuto = 0.06,
		},
		-- 役者の背に立てる幟（手順 Appear の hata。#699）。Yoko・Ushiro は体の真ん中から竿までの右と後ろ、Shita は地面から竿の下の端、
		-- Sao は竿の長さと太さ、Nuno は布の幅・丈・厚み、NunoShita は竿の先から布の上の端まで、Mon は紋の一辺と、布の上の端から
		-- 紋の真ん中まで（スタッド）。布の色は遠くの大軍の旗（Taigun.Hata.IroKumi）と同じ
		Hata = {
			Yoko = 0.75,
			Ushiro = 0.6,
			Shita = 1.2,
			Sao = { 8.4, 0.16 },
			Nuno = { 2.1, 4.2, 0.08 },
			NunoShita = 0.25,
			Mon = { 1.7, 1.45 },
			SaoIro = { 58, 44, 34 },
		},
		-- 絞った曲を、シーンの後に戻す秒（手順 Kyoku。#687）
		Kyoku = { Modoshi = 0.8 },
		-- 目の光（手順 MeHikari）の、人物（キャラクター ID）ごとの目の位置（#701）。頭の骨から見て右・上・後ろへのスタッド（前は負）で、
		-- 光らせる目だけを書く。書いていない人物は、両目を YakushaShigusa.luau の決まった位置で光らせる。
		-- 岩爺の体の左の目は眼帯なので、右の目だけ。位置は体のモデルと貼り絵の瞳から計算した
		MeIchi = {
			KariGanziKo = { { 0.29, 0.67, -0.67 } },
		},
	},

	-- 見せ場の間、サーバーの戦場を止める（#680。本人 2026-12-27。SentoTomari）。止める秒は見せ場の側が渡し（橋の爆破は HashiOchi 節の
	-- Miseba の Mae から Ato まで）、ここは必ず戻すための秒だけを持つ
	SentoTome = {
		Jogen = 6, -- 1 回に止める秒の上限（渡した秒がこれより長くても、ここで戻る）
		Yobun = 0.5, -- 終える予約が失敗した時に、期限からこの秒で戻る
	},

	-- 戦闘中に橋が落ちる段の効果 HashiOchi（#666）。落ち方と爆発の輪は、イベントシーンと同じ EventSceneDogu.Kuzusu
	HashiOchi = {
		Yokoku = 2, -- 爆ぜる何秒前から、橋に火花を出すか
		Kuzureru = 1.8, -- 落とす手順の秒（勝った後のシーンの Kuzusu の time と同じ）
		OkuKyori = 25, -- 敵を移す所の、橋向こうの陣の範囲の縁から奥への距離（スタッド）
		PlayerWa = 9, -- 陣へ移すプレイヤーを並べる輪の半径
		ShoWa = 18, -- 陣へ移す隊（将と兵）を並べる輪の半径
		TaiWa = 30, -- 陣の奥へ移す敵の隊を並べる輪の半径
		KishiYohaku = 12, -- 増援の道筋を切る所の、川の縁からの距離（兵が出る輪が川へ掛からない）
		Oto = "OugiKaton", -- 爆ぜる音（Sounds.luau の名前）
		-- 火花の予兆。Kazu は火花を出す所の数、Rate は 1 か所の 1 秒の粒の数、Hayasa は飛ぶ速さ、Okisa は粒の大きさ、Byo は残る秒
		Hibana = { Kazu = 6, Rate = 45, Hayasa = { 10, 22 }, Okisa = 0.55, Byo = { 0.35, 0.8 } },
		-- 橋の封鎖（段の欄 hashiTome。#674）。板は橋の口の、向こう岸の縁に置く。Kankaku は見回りの間（秒）、Atsusa は板の厚み、
		-- Kasane は川の壁へ重ねる幅、Shita・Takasa は橋の面から下と上へ伸ばす長さ、Yohaku は縁から橋の側へこれより出た人を
		-- 移す（スタッド）
		Tome = {
			Kankaku = 0.5,
			Atsusa = 4,
			Kasane = 2,
			Shita = 14,
			Takasa = 60,
			Yohaku = 1.5,
			-- 真ん中の口の幅（将と兵が通る。縄を張る）と、口の両側に並べる置物（Iga3Komono の DOGU の名前）。Yoko は橋の真ん中から
			-- の距離で、左右に 1 つずつ置く。篝火のほかは人の胸までの物だけにする（向こう岸と夕陽を隠さない）
			Kuchi = 8,
			Dogu = {
				{ Na = "Tawara2", Yoko = 6.1 },
				{ Na = "Sakamogi", Yoko = 11.2 },
				{ Na = "Tawara2", Yoko = 16.3 },
				{ Na = "KagaribiHi", Yoko = 19.4 },
			},
			-- 口の両側の杭と、杭に渡す縄（Takasa は橋の面からの高さの並び、Tarumi は真ん中のたるみ）
			Kui = { Takasa = 3.1, Futosa = 0.5 },
			Nawa = { Takasa = { 1.5, 2.5 }, Futosa = 0.22, Tarumi = 0.35 },
			Kemuri = 4, -- 出る時の土煙を並べる数
		},
		-- 橋が爆ぜる見せ場（段の効果 HashiOchi の欄 miseba。#674）。カメラを、爆ぜる Mae 秒前から Ato 秒後まで奪い（本人が了承した
		-- 上限の 3 秒）、その間は戦場も止める（#680）。奪う人は、始まる Erabu 秒前にサーバーが選ぶ（知らせが届く間）。戻ってからも
		-- HogoAto 秒は当たりを通さない
		Miseba = {
			Mae = 0.8,
			Ato = 2.2,
			Erabu = 0.5,
			HogoAto = 1,
			Kuroobi = 0.11, -- 上下の黒帯の高さ（画面の割合。イベントシーンと同じ）
			-- カメラの置き場所。橋の口の向こう岸の縁の真ん中から、縁に沿って Yoko（向こう岸を向いて右が正。甲賀 2 では東）、
			-- 岸の奥へ Oku、橋の面から Takasa。橋の真ん中（面から Mato 上）を見て、間に Yori だけ寄る（スタッド）
			Camera = { Yoko = 62, Oku = 14, Takasa = 5, Yori = 5, Mato = 3 },
			-- 揺れの形（KameraYure.zureOf。始めが一番強く、Nagasa 秒で収まる）
			Yure = { Katachi = { Nagasa = 0.8, Yoko = 0.6 } },
			Kakusu = 2.4, -- 落ちた橋の部品をサーバーが透明にする時刻（爆ぜてからの秒。それまでは各自の画面で飛ばして落とす）
			Nokosu = { "Ishi" }, -- 落とさず、透明にもしない部品の名前（両岸の石の橋台）
			Suimen = -2.65, -- 水面の高さ（橋の面から。スタッド）
			-- 曲。爆ぜる Mae 秒前から Bai 倍へ Iri 秒で下げ、カメラが替わる時（Miseba.Mae）に Ma 秒で切り、Ato で Modoshi 秒で戻す
			Kyoku = { Mae = 5.5, Bai = 0.35, Iri = 0.8, Ma = 0.15, Modoshi = 0.25 },
			-- 音（Okure は爆ぜてからの秒、Onryo は音量）。導火線の終わりの 0.12 秒の無音の後に爆ぜ、折れる音・水柱・敵の大軍の鬨の声と続く
			Oto = {
				{ Okure = -2.2, Na = "HashiDoukasen", Onryo = 0.3 },
				{ Okure = 0, Na = "HashiBakuhatsu", Onryo = 1 },
				{ Okure = 0.3, Na = "HashiOreru", Onryo = 0.5 },
				{ Okure = 0.6, Na = "HashiMizu", Onryo = 0.55 },
				{ Okure = 1.9, Na = "TokiNoKoe", Onryo = 0.5 },
			},
			-- 導火線の火。封鎖の俵（橋の口）から橋の上を、爆ぜる Mae 秒前に走り始め、Owari 秒前に一番遠い橋脚へ着く。Suji は橋の
			-- 真ん中からの横のずれ（火の筋の数）、Futosa は焼けた筋の幅、Tama は火の玉の大きさ、Uki は橋の面からの高さ、
			-- Rate と Okisa は火花の数（1 秒に）と大きさ、Kogeta は焼けた筋の色
			Hi = {
				Mae = 2.5,
				Owari = 0.15,
				Suji = { -7, 7 },
				Futosa = 0.5,
				Tama = 1.5,
				Uki = 0.4,
				Rate = 90,
				Okisa = 1,
				Iro = { 255, 176, 72 },
				Kogeta = { 255, 96, 28 },
			},
			-- 爆発 3 つ（Naga は橋の真ん中から向こう岸へのずれ。橋脚の列の所。Yure は揺れ、Hikari は画面の光の強さ）
			Bakuhatsu = {
				{ Okure = 0, Naga = 21, Yure = 2.2, Hikari = 0.3 },
				{ Okure = 0.25, Naga = 0, Yure = 1.4, Hikari = 0.18 },
				{ Okure = 0.46, Naga = -21, Yure = 1.3, Hikari = 0.18 },
			},
			-- 爆発 1 つの火球の札（Okisa は始めと一番大きい時のスタッド、Nobiru はそこまでの秒、Kieru は消える秒、Chiru は散らす幅）
			Hinotama = { Kazu = 3, Okisa = { 10, 34 }, Nobiru = 0.26, Kieru = 0.75, Chiru = 9 },
			-- 爆発 1 つの黒い煙の札。Okure 秒後に出て Nobiru 秒で広がり、Usureru から薄れて Kieru で消える。Agaru だけ昇る
			Kemuri = {
				Kazu = 3,
				Okisa = { 14, 40 },
				Okure = 0.14,
				Nobiru = 0.8,
				Usureru = 1.2,
				Kieru = 2.7,
				Agaru = 22,
				Chiru = 13,
				Iro = { 46, 40, 36 },
			},
			Hibana = 26, -- 爆発 1 つの火花の粒の数
			-- 外へ跳ねて回る板（爆発 1 つに Kazu 枚。Ookisa は厚み・幅・長さ）と欄干（爆発から橋の長さの向きに Rankan 以内）。
			-- Yoko・Ue は横と上の速さ（1 秒のスタッド）、Naga は橋の長さの向きの速さ、Mawari は回る速さ（1 秒のラジアン）
			Haneru = {
				Kazu = 8,
				Ookisa = { 0.5, 1.7, 7.5 },
				Yoko = { 7, 18 },
				Ue = { 28, 50 },
				Naga = 9,
				Mawari = 8,
				Omosa = 64,
				Rankan = 11,
			},
			-- 残りの橋は、Hajime 秒から Byo 秒かけて真ん中から折れ（両岸の端を軸に Kakudo 度まで）、その後は Omosa で沈む
			Oreru = { Hajime = 0.3, Byo = 0.95, Kakudo = 21, Omosa = 30 },
			-- 水柱（爆発ごとに 1 本。Okure は爆発からの秒）と、しぶきの札の大きさ、広がる波紋（始めと終わりの半径・秒・帯の幅）
			Mizu = {
				Okure = 0.35,
				Futosa = 7,
				Takasa = 30,
				Nokori = 0.8,
				Shibuki = 24,
				Iro = { 206, 226, 236 },
				Hamon = { 4, 36 },
				HamonByo = 1.5,
				HamonHaba = 5,
			},
			-- 落ちた後の残骸（クライアントだけ。途中参加の人にも出す）。Hajime 秒から Ukabu 秒かけて水の下から浮く。Maruta は橋の
			-- 真ん中からの横のずれ・向こう岸へのずれ・長さ・太さ・向き（度）。Mieru より遠いカメラでは揺らさない
			Zangai = {
				Hajime = 1.4,
				Ukabu = 1.2,
				Maruta = {
					{ Yoko = -17, Naga = 24, Nagasa = 11, Futosa = 1.7, Muki = 24 },
					{ Yoko = -4, Naga = 19, Nagasa = 8, Futosa = 1.3, Muki = -52 },
					{ Yoko = 15, Naga = 22, Nagasa = 12, Futosa = 1.6, Muki = 68 },
					{ Yoko = 24, Naga = 9, Nagasa = 7, Futosa = 1.2, Muki = -14 },
					{ Yoko = 6, Naga = 5, Nagasa = 13, Futosa = 1.8, Muki = 12 },
					{ Yoko = -13, Naga = 2, Nagasa = 9, Futosa = 1.4, Muki = -71 },
					{ Yoko = -26, Naga = -8, Nagasa = 8, Futosa = 1.3, Muki = 38 },
					{ Yoko = 18, Naga = -12, Nagasa = 10, Futosa = 1.6, Muki = -33 },
					{ Yoko = 1, Naga = -17, Nagasa = 11, Futosa = 1.5, Muki = 55 },
					{ Yoko = -16, Naga = -25, Nagasa = 9, Futosa = 1.4, Muki = -8 },
				},
				Yure = { Takasa = 0.22, Kakudo = 4, Byo = 3.4 },
				Mieru = 260,
				-- 残骸から昇る細い黒煙（爆ぜてから Byo 秒まで。Rate は 1 秒の粒の数、Ikiru は粒の秒）
				Kemuri = { Byo = 75, Rate = 3, Okisa = { 2.5, 9 }, Ikiru = 6, Hayasa = 6 },
			},
		},
	},

	-- イベントシーンの寄せたショット（#415 の PM判断 2026-12-09 17:10 の side④。シーンの欄 yori。EventScenes.yoriOf）。
	-- 目印の無いショット（shotBasho）のカメラを、役者が画の高さの yori の割合に写る距離まで役者の立ち位置へ寄せる
	EventSceneYori = {
		Fov = 70, -- シーンのカメラの縦の視野角（度。EventSceneController は変えないので Roblox の既定の 70）
		YakushaTakasa = 5, -- 役者の全高（スタッド。体の全高は 5 にそろえてある）
		MeTakasa = 4, -- カメラの、役者の足元からの高さ（目の高さ。少し見下ろす）
		MiruTakasa = 2.5, -- 見る先の、役者の足元からの高さ（体の中ほど。役者が画の上下の真ん中に来る）
		JimenYoyu = 2, -- カメラの下が坂で高い時に、カメラを地面から離す高さの下限
	},

	-- 実体化圏。プレイヤーの周りに入った上忍と首領（両軍）と両軍の部隊の下忍を個体として出し、全員のプレイヤーから離れたら
	-- データに戻す。出現と消滅の半径に差を付け、縁を行き来しても出入りを繰り返さない。判定は Jittaikaken.luau にある
	Jittaikaken = {
		AppearRadius = 120, -- プレイヤーからこの距離（スタッド）まで近づいた上忍と首領を個体で出す
		DisappearRadius = 160, -- 全員のプレイヤーからこの距離より離れた個体を消す。体力はデータに残る
		Interval = 0.25, -- 出し入れを確かめ、個体の位置をデータへ写し、上忍と首領が考える（Kata 節の戦い方と秘計の判断）間隔（秒）
		HomeRadius = 6, -- 個体が戻る位置（率いる部隊の位置、首領は本陣）からこの距離（スタッド）より離れたら歩いて戻る
		-- 将 3 秒・下忍 2 秒（EnemyAI 節の CorpseLifetime）の差は残す（PM の仮の判断 2026-12-01 #226。理由は未記録、値は変えない）
		CorpseLifetime = 3, -- 倒れた個体を消すまでの秒数
	},

	-- 行軍の歩調（2026-12-19 本人の依頼）。将の体が、動いている部隊について歩く時の歩く速さ。将が部隊より速い時だけ効き、
	-- 部隊と兵の速さ・戦う時の速さは変えない。計算は Kogun.luau にある
	Kogun = {
		Kyori = 8, -- 部隊の位置からこの距離（スタッド）の所で、将は部隊と同じ速さで歩く
		Yose = 0.5, -- Kyori より 1 スタッド離れるごとに足す速さ（スタッド/秒。近いごとに引く。上は将の歩く速さまで）
		Shita = 0.5, -- 近すぎる時の速さの下の限り（部隊の進む速さに掛ける）
		UgokiByo = 1, -- 部隊の位置が最後に動いてからこの秒数の内は、動いていると見る（Butai 節の MoveInterval より長く）
	},

	-- 遠くの交戦の損害の倍率（#563。本人 2026-12-15「現状の30%ぐらいの速さで進行しても良い」）。部隊どうしの兵の減り・将どうしの
	-- 体力の減り・単騎の将と部隊（両向き）の損害に、損害を受ける側の位置といちばん近い出撃メンバーとの距離で掛ける。
	-- 拠点の耐久・補充・増援・再起・段の時間・兵器・鉄砲・個体どうしの当たり・行軍には掛けない。1 にすると前と同じ
	Enkei = {
		Bai = 0.3, -- 遠くの倍率（本人が 0.3 に決めた。2026-12-16）
		Chikai = 120, -- この距離以内は 1（個体が出る距離 Jittaikaken.AppearRadius）
		Toi = 160, -- この距離より遠くは Bai（個体が消える距離 Jittaikaken.DisappearRadius）
	},

	-- 上忍と首領の個体の戦い方（敵軍は出撃メンバー、味方軍は敵軍の下忍を狙う）。狙う相手を選んで間合いまで近づき、型を出す。
	-- 判断は Kata.luau にある。
	-- 型は予備動作（足元に判定の範囲が出て、体が光る）の後に判定を出し、後隙の間は動かない。時間は上忍の攻撃の速さで割る。
	-- 考える間隔は Jittaikaken 節の Interval
	Kata = {
		AggroRange = 50, -- 個体からこの距離（スタッド）までの相手を狙う
		-- 上忍が戻る位置（率いる部隊の位置）から、追いかけて離れてよい距離（スタッド）。首領は本陣の範囲の中を追いかける
		ChaseRadius = 40,
		-- 持ち場に留めている将（#447。耐える段の条件の欄 tomeru。Dankai.tomeruOf）が追いかけてよい距離の、留める半径に対する
		-- 割合（Kata.tomeruHaniOf）。型の踏み込みと止まる位置のずれで縁を越えても、留める半径の中に収まる余りを取る
		-- （半径 8 なら持ち場から 6 まで追う。仮の値）
		TomeruOi = 0.75,
		-- 将が追う境界（#159 の PM判断 2026-11-20 15:45「E7-only boss pursuit boundary at the E6/E7 approach」。計算は OiKyokai.luau）。
		-- 配置の部隊の oiKyokai（Haichi.luau。今は Iga2Shin の七の砦の 3 部隊だけ）を持つ将は、moto の拠点の中心から saki の拠点の
		-- 中心へ向かう軸の上で、射影した距離が Deru を超えたプレイヤーを狙う相手の候補から外し、Modoru を下回るまで外したままにする
		-- （行き来のばたつき止め）。saki の側だけを切る（円にしない）。体力・のけぞり・ダメージ・型・再起・段は変えない。
		-- 外の相手でも、その将を AttackerMemory 秒以内に攻撃していれば狙う（OiKyokai.hazusu。外から一方的に攻撃されない）。
		-- 持ち場（率いる部隊の位置）が moto の拠点の中心にある間は、ChaseRadius + Maai（45）が先に効いて境界まで追わない。
		-- 境界が効くのは、部隊が saki の側へ出ている間（2026-11-20 の Studio）。
		-- Iga2Shin の灰箱では、七の砦（中心）から六の砦（中心）まで約 234、七の砦の東の辺が軸の上で約 53、六の砦の西の辺が
		-- 軸の上で約 186（一番手前の北西の角は約 176。OiKyokai.spec.luau が確かめる）。仮の値で、遊んで確かめた値ではない。
		-- Yuko は既定で効かせるか（窓口 SetOiKyokai on|off|default で切り替える。off の間は前と同じ動き）
		OiKyokai = { Yuko = true, Deru = 120, Modoru = 105 },
		AttackerMemory = 5, -- 最後に攻撃してきた相手を、ほかの相手より先に狙う秒数
		SwitchMargin = 6, -- 狙っている相手より、この距離（スタッド）以上近い相手がいたら狙いを替える
		Maai = 5, -- 狙う相手の中心からこの距離（スタッド）の位置まで近づいて止まる。型の Maai はこれより長くする
		Interval = 1.2, -- 型を出し終えてから、次の型を選ぶまでの秒数
		IntervalRandom = 0.8, -- 次の型を選ぶまでの秒数に、0 からこの秒数までを乱数で足す（型を出す拍子を読ませない）
		-- 踏み込みと狙いの固定（#99 の PM判断 2026-10-23。仮の値。計算は Fumikomi.luau）。型の Fumikomi（1打の踏み込み、スタッド）は、
		-- 判定の時刻に終わる FumikomiJikan 秒で前へ進む（判定は踏み込んだ後の位置から出る。壁・道の障壁・落石の岩の手前で
		-- 打ち切る）。型の Tsuibi（度）は、予備動作の前半に相手の方へ向き直れる始めの向きからの左右の上限で、最初の判定の
		-- NeraiKotei 秒前から狙いを固定する（避けた相手へ急に向き直らない）。向き直る速さは TsuibiSokudo 度/秒まで。
		-- 予備動作の足元の範囲は、踏み込んだ後の判定の位置に描く
		FumikomiJikan = 0.12,
		NeraiKotei = 0.3,
		TsuibiSokudo = 120,
		-- 判定を出したときの仮エフェクト（見た目 Mitame の無い判定に一瞬出す半透明の板）の色（#332 の PM判断 2026-12-05 13:20）。
		-- 軍で分ける。味方軍は軍の色（Colors.luau の Colors.Gun.Mikatagun と同じ値。伊賀2 の付いてくる人物の仮エフェクトと同じ色。
		-- Kata.spec.luau が同じ値かを確かめる）、敵軍は今までの橙。味方軍の将の判定が敵の予兆（赤・橙）に見えないようにする。
		-- 新しい色は作らず、前からある 2 つの値を置いた。引くのは Kata.hanteiIroOf（上忍と首領の個体。JoninKotaiService）
		HanteiIro = { Mikatagun = { 60, 130, 230 }, Tekigun = { 255, 160, 80 } },
		-- 上忍と首領が出す型
		Jonin = {
			-- 袈裟斬り。素早く前を斬る。1 スタッド踏み込んで斬る
			Kesagiri = {
				Maai = 7,
				Weight = 4,
				YobiDosa = 0.5,
				Active = 0.1,
				Recovery = 0.6,
				Fumikomi = 1,
				Tsuibi = 20,
				Hits = {
					{
						Shape = { Kind = "Box", Range = 8, Width = 7 },
						Power = 1.2,
						Reaction = "Flinch",
						Knockback = 8,
					},
				},
			},
			-- 連斬。前を2回斬り、3回目で吹き飛ばす。1回ごとに 1 スタッド踏み込む。3回目は敵の通常の3段目と同じ強さ（Futtobi。#108 の PM判断 2026-11-04 22:45）
			Renzan = {
				Maai = 7,
				Weight = 3,
				YobiDosa = 0.6,
				Active = 0.5,
				Recovery = 0.7,
				Fumikomi = 1,
				Tsuibi = 20,
				Hits = {
					{
						Shape = { Kind = "Box", Range = 8, Width = 8 },
						Repeat = 2,
						Interval = 0.2,
						Power = 0.8,
						Reaction = "Flinch",
						Knockback = 6,
					},
					{
						Shape = { Kind = "Box", Range = 9, Width = 9 },
						Delay = 0.45,
						Power = 1.5,
						Reaction = "Knockback",
						Knockback = 55,
						Futtobi = true,
					},
				},
			},
			-- 旋風。長く構えてから周りを斬って吹き飛ばす
			Senpu = {
				Charge = true,
				Maai = 6,
				Weight = 2,
				YobiDosa = 0.9,
				Active = 0.1,
				Recovery = 0.8,
				Hits = {
					{
						Shape = { Kind = "Sector", Radius = 9, Angle = 360 },
						Power = 1.8,
						Reaction = "Knockback",
						Knockback = 55,
						Futtobi = true,
					},
				},
			},
			-- 手裏剣打ち。離れた相手へ手裏剣を1枚投げる。岩と道の障壁の壁の向こうの相手には当たらない（#91 の PM判断 2026-10-29 朝）
			Shurikenuchi = {
				Maai = 24,
				Weight = 2,
				YobiDosa = 0.6,
				Active = 0.1,
				Recovery = 0.6,
				Saegirareru = true,
				Hits = {
					{
						Shape = { Kind = "Line", Length = 30, Width = 3, Speed = 90 },
						Power = 1,
						Reaction = "Flinch",
						Knockback = 6,
						-- 手元から飛ぶ手裏剣を描く（#108。描くのはクライアントの NageShurikenController）
						Mitame = "Shuriken",
					},
				},
			},
		},
		-- 首領だけが出す型
		Shuryo = {
			-- 首領の型の秒は攻撃の速さ 1.44 で割る前の値（Stats 節の Shuryo）。見てから避ける大地割り 1.2 秒と衝撃波 0.9 秒の予兆は、割った後の長さを
			-- 今までどおり保つ（#108 の PM判断 2026-11-04 20:48「公平な最短予兆は保つ」）。後隙は攻撃の速さのぶん短くなる
			-- 大地割り。長く構えてから地面を割り、周りをまとめて打ち上げる。構えから判定の終わりまで踏ん張る（#99 の PM判断 2026-10-30
			-- 「首領の強攻撃」。避けて後隙を突けばのけぞる）
			Daichiwari = {
				Charge = true,
				Maai = 8,
				Weight = 3,
				YobiDosa = 1.728,
				Active = 0.1,
				Recovery = 1,
				Taeru = true,
				Hits = {
					{
						Shape = { Kind = "Sector", Radius = 14, Angle = 360, Height = 10 },
						Power = 2.2,
						-- 打ち上げず吹き飛ばす（#108 の PM判断 2026-11-04 22:45。前は Launch 50）
						Reaction = "Knockback",
						Knockback = 55,
						Futtobi = true,
					},
				},
			},
			-- 衝撃波。前へ遠くまで届く衝撃波で吹き飛ばす。岩と道の障壁の壁の向こうの相手には当たらない（#91 の PM判断 2026-10-29 朝）。
			-- 構えから判定の終わりまで踏ん張る（#99 の PM判断 2026-10-30「首領の強攻撃」）
			Shogekiha = {
				Charge = true,
				Maai = 18,
				Weight = 2,
				YobiDosa = 1.296,
				Active = 0.2,
				Recovery = 0.9,
				Saegirareru = true,
				Taeru = true,
				Hits = {
					{
						Shape = { Kind = "Box", Range = 22, Width = 6 },
						Power = 2,
						Reaction = "Knockback",
						Knockback = 55,
						Futtobi = true,
					},
				},
			},
		},
		-- キャラクターごとの型（#108 の PM判断 2026-11-02 23:00。値はすべて仮で、本人の実プレイで直す）。
		-- カルマ。左手に鎌、右手に分銅（公式の絵のとおり。Characters.luau）。通常は 鎌→蹴り→鎖の薙ぎ払いの3段で、
		-- 回し（C1）・瞳術（C2）を混ぜる。無双はたまに出し、はめられたら抜け出すためにも出す（下の Hamari 節）。大きい型は当たる前に足元へ予兆を出し、
		-- 後隙を長く取って反撃の機会を残す
		Kojin = {
			Karma = {
				-- 1段目。左手の鎌で引っ掛ける。素早く前だけ
				KarmaKama = {
					-- 見た目（#573。KataEgaku の描き手。鎌の爪痕 3 本）
					Enshutsu = {
						Kind = "KarmaKama",
						Iro = { 190, 90, 255 },
						Iro2 = { 90, 40, 140 },
						Kazu = 3,
						Nobi = 0.12,
						Nokori = 0.2,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0,
					},
					Oto = {
						Furi = { Sound = "KatanaSwing", Volume = 0.4 },
						Atari = { Sound = "KatanaHit", Volume = 0.45 },
					},
					Maai = 7,
					Weight = 5,
					YobiDosa = 0.45,
					Active = 0.1,
					Recovery = 0.2,
					Fumikomi = 1.5,
					Tsuibi = 20,
					Tsugi = "KarmaKeri",
					Hits = {
						{
							Shape = { Kind = "Box", Range = 8, Width = 6.5 },
							Power = 1,
							Reaction = "Flinch",
							Knockback = 6,
						},
					},
				},
				-- 2段目。前蹴り。続きだけで出す（Weight 0）。のけぞった相手が立て直す前に届くよう踏み込む。
				-- 1段目ののけぞりの後の FlinchImmunity を貫いて、当たったらのけぞらせる（Tsuranuku。#108 の PM判断 2026-11-04 07:34）。
				-- 3段目の薙ぎは Knockback なので、もともとのけぞらない間に関わらず飛ぶ
				KarmaKeri = {
					-- 見た目（#573。KataEgaku の描き手。蹴りの衝撃の筋）
					Enshutsu = {
						Kind = "KarmaKeri",
						Iro = { 190, 90, 255 },
						Iro2 = { 90, 40, 140 },
						Kazu = 1,
						Nobi = 0.12,
						Nokori = 0.2,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0,
					},
					Oto = { Furi = { Sound = "Swing", Volume = 0.4 }, Atari = { Sound = "Hit", Volume = 0.5 } },
					Maai = 9,
					Weight = 0,
					YobiDosa = 0.35,
					Active = 0.1,
					Recovery = 0.2,
					Fumikomi = 2,
					Tsuibi = 20,
					Tsugi = "KarmaNage",
					Hits = {
						{
							Shape = { Kind = "Box", Range = 7, Width = 6 },
							Power = 1,
							Reaction = "Flinch",
							Tsuranuku = true,
							Knockback = 8,
						},
					},
				},
				-- 3段目。頭の上で分銅を回して、鎖を伸ばして前を広く薙ぐ（投げの形はやめた。#108 の PM判断 2026-11-03 10:00）。離れた相手へも
				-- 単独で出す（MaaiUchi より遠いとき）。薙ぐ扇が足元に出る。
				-- カルマの型の秒は攻撃の速さ 1.2 で割る前の値（Stats 節の NpcBairitsu）。予兆の長い 4 つの型は、割った後の予備動作で書く。
				-- 予備動作 1.2 秒（割って 1 秒）は、足元の扇を見てから扇の外（半径 16。プレイヤーの歩く速さ 22〜26）へ出られる長さ（2026-11-03 の
				-- テストプレイの自動操作で、金鬼は 0.85 秒・反応 0.3 秒では 10 スタッド先から出られなかった）。
				-- 後隙 1.1 秒（割って約 0.92 秒）の間に近づいて反撃できる。岩と道の障壁の壁の向こうへは届かない
				KarmaNage = {
					Oto = {
						Furi = { Sound = "ChargeKogeki", Volume = 0.5 },
						Atari = { Sound = "ZanbatoHit", Volume = 0.45 },
					},
					Maai = 16,
					MaaiUchi = 8,
					Weight = 2,
					YobiDosa = 1.2,
					Active = 0.2,
					Recovery = 1.1,
					Tsuibi = 30,
					Saegirareru = true,
					Kusari = {
						Kind = "Harai",
						Hankei = 16,
						Kakudo = 140,
						Nobi = 0.18,
						Modori = 0.35,
						Kaiten = 2,
						Tame = 0.7,
					},
					Hits = {
						{
							Shape = { Kind = "Sector", Radius = 16, Angle = 140 },
							Power = 1.6,
							Reaction = "Knockback",
							Knockback = 55,
							Futtobi = true,
						},
					},
				},
				-- C1。頭の上で分銅を回し、周りへ近づかせない。予兆の円は判定の終わりまで残る。回す間はのけぞらないが、割って 1.25 秒で止まり、
				-- 後隙（割って約 1.08 秒）が反撃の機会（「短い緩急、長時間棒立ちで待たせない」）。予備動作 1.2 秒（割って 1 秒）は、間合い 5 スタッドの
				-- 相手が見てから円の外（半径 12）へ歩いて出られる長さ（2026-11-03 のテストプレイで 0.8 秒では 7 スタッド先から出られなかった）。
				-- 10 秒に1回まで。Kaiten は割った後の判定の間隔で 1 周。
				-- 途中で飛ばすと続きが空振りになるので、前の回はのけぞりにして締めで吹き飛ばす（Saigo。#108 の PM判断 2026-11-04 22:45）。今までは 1 回目で
				-- ダウンして残りが無敵に消え、プレイヤーの被害は 1 回分の 0.6 だったので、合計を 0.6 のまま 4 回へ配る
				KarmaMawashi = {
					Charge = true,
					Oto = { Furi = { Sound = "KinkyuKaihi", Volume = 0.25 } },
					Maai = 11,
					Weight = 3,
					Machi = 10,
					HajimeMachi = 4,
					YobiDosa = 1.2,
					Active = 1.5,
					Recovery = 1.3,
					Taeru = true,
					YochoNokoru = true,
					Kusari = { Kind = "Mawashi", Hankei = 12, Kaiten = 3, Tame = 0.5, Modori = 0.3 },
					Hits = {
						{
							Shape = { Kind = "Sector", Radius = 12, Angle = 360, Height = 8 },
							Delay = 0.1,
							Repeat = 4,
							Interval = 0.4,
							Power = 0.15,
							Reaction = "Flinch",
							Tsuranuku = true,
							Knockback = 5,
							Saigo = { Reaction = "Knockback", Knockback = 55, Futtobi = true },
						},
					},
				},
				-- C2。瞳術。両腕を下ろして頭を伏せ、顔を上げて前の細い扇を見据え、目が閃くと当たって気絶（Action 節の Kizetsu）。手は使わない
				-- （#108 の PM判断 2026-11-03 10:00。姿と光は Kusari.hitomiOf と KusariController）。予備動作 1.2 秒（割って 1 秒）は横へ出るには十分な長さ。
				-- 当てても威力は小さく、後隙 1.1 秒（割って約 0.92 秒）の後に歩いて近づく（MaaiUchi より近い相手へは出さない）。気絶は起こされるか明けた後
				-- KizetsuImmunity 秒は重ならず、攻撃を受ければ起きる。13 秒に1回まで。
				-- 飛ばさず、その場で気絶させる（#108 の PM判断 2026-11-05 18:38、本人「その場でピヨった方が焦る」。チャージ扱いは敵のガードの反撃が選ぶためだけに残す）。
				-- 鬼神化の相手は被害だけで踏ん張る（Damage.luau）。NPC に気絶は無いので被害だけ
				KarmaHitomi = {
					Charge = true,
					Oto = { Furi = { Sound = "DokuSwing", Volume = 0.4 } },
					Maai = 20,
					MaaiUchi = 8,
					Weight = 2.5,
					Machi = 13,
					HajimeMachi = 8,
					YobiDosa = 1.2,
					Active = 0.1,
					Recovery = 1.1,
					Taeru = true,
					Saegirareru = true,
					Hitomi = true,
					Hits = {
						{
							Shape = { Kind = "Sector", Radius = 20, Angle = 55 },
							Power = 0.4,
							Reaction = "Kizetsu",
							Knockback = 0,
						},
					},
				},
				-- 無双。長い鎖を大きく回し、広い円の中へ続けて当てる。普段は抽選でたまに出し（本人 2026-11-03）、はめられたら抜け出すためにも出す
				-- （下の Hamari 節）。出撃から 30 秒は選ばず、出したら 45 秒は選ばない。Weight・Machi・HajimeMachi はアウンとアトザの大技と同じ。
				-- 予備動作 2.88 秒（割って 2.4 秒）は、攻撃の残りと反応の後に円の中心の近くからでも最初の当たりの前に円の外（半径 28）へ歩いて出られる
				-- 長さ（#108 の PM判断 2026-11-03 09:06 の仮説。1.6 秒では金鬼の 2.28 秒に足りなかった）。当たるたびにのけぞり（Tsuranuku）、最後の 1 回は
				-- 吹き飛ばしてダウンさせる（Saigo。#108 の PM判断 2026-11-04 07:34。強さは 21:04 に C4 と同じ 55 へ）。回る速さは割った後の判定の間隔（0.275 秒）で 1 周。
				-- 後隙（割って約 1.83 秒）が大きな反撃の機会
				KarmaMusou = {
					-- 円を埋め尽くす見た目（#552。描き手は KataEgaku/KarmaArashi.luau）
					Enshutsu = {
						Kind = "KarmaArashi",
						Iro = { 255, 140, 40 },
						Iro2 = { 255, 225, 130 },
						Kazu = 8,
						Nobi = 0.2,
						Nokori = 0.3,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0.3,
					},
					Oto = {
						Furi = { Sound = "KinkyuKaihi", Volume = 0.25 },
						Saigo = { Sound = "ChargeKogeki", Volume = 0.5 },
					},
					Maai = 18,
					Weight = 1.5,
					Machi = 45,
					HajimeMachi = 30,
					YobiDosa = 2.88,
					Active = 3,
					Recovery = 2.2,
					Taeru = true,
					YochoNokoru = true,
					MusouHatsudo = true,
					Kusari = { Kind = "Mawashi", Hankei = 28, Kaiten = 3.64, Tame = 1.6, Modori = 0.4, Honoo = true },
					Hits = {
						{
							Shape = { Kind = "Sector", Radius = 28, Angle = 360, Height = 8 },
							Delay = 0.1,
							Repeat = 9,
							Interval = 0.33,
							Power = 0.6,
							Reaction = "Flinch",
							Tsuranuku = true,
							Knockback = 5,
							Saigo = { Reaction = "Knockback", Knockback = 55, Futtobi = true },
						},
					},
				},
			},
			-- アウン（#108。カルマの次の1体。本人の「カルマ1体を遊べる見本にしてから他2人へ」2026-11-02 22:58）。棍棒で、振りは刃物より重い。
			-- 通常は 払い→返し→叩きつけの3段で、のけぞらせれば続きが止まる。周りを払う大振り（C1）を混ぜる。体を大きくして叩きつける巨人の一撃
			-- （NINJAMCP の忍術 A Titan's Blow）はたまに出し、はめられたら抜け出すためにも出す（下の Hamari 節）。大きい型は当たる前に足元へ予兆を出し、後隙を長く取って反撃の機会を残す
			Aun = {
				-- 1段目。右から左へ大きく払う
				AunHarai = {
					-- 見た目（#573。KataEgaku の描き手。右から左への弧（開き 120 度まで））
					Enshutsu = {
						Kind = "AunHarai",
						Iro = { 255, 120, 60 },
						Iro2 = { 150, 96, 52 },
						Kazu = 120,
						Nobi = 0.12,
						Nokori = 0.3,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0,
					},
					Maai = 8,
					Weight = 5,
					YobiDosa = 0.6,
					Active = 0.1,
					Recovery = 0.25,
					Fumikomi = 1.5,
					Tsuibi = 20,
					Tsugi = "AunKaeshi",
					Hits = {
						{
							Shape = { Kind = "Box", Range = 9, Width = 8 },
							Power = 1.1,
							Reaction = "Flinch",
							Knockback = 6,
						},
					},
				},
				-- 2段目。流れた棍棒を引き戻して左から右へ返す。続きだけで出す（Weight 0）
				AunKaeshi = {
					-- 見た目（#573。KataEgaku の描き手。左から右への弧）
					Enshutsu = {
						Kind = "AunKaeshi",
						Iro = { 255, 120, 60 },
						Iro2 = { 150, 96, 52 },
						Kazu = 120,
						Nobi = 0.12,
						Nokori = 0.3,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0,
					},
					Maai = 10,
					Weight = 0,
					YobiDosa = 0.45,
					Active = 0.1,
					Recovery = 0.25,
					Fumikomi = 1.5,
					Tsuibi = 20,
					Tsugi = "AunTataki",
					Hits = {
						{
							Shape = { Kind = "Box", Range = 9, Width = 8 },
							Power = 1.1,
							Reaction = "Flinch",
							Tsuranuku = true,
							Knockback = 8,
						},
					},
				},
				-- 3段目。担ぎ上げて前の地面へ叩きつけ、吹き飛ばす。少し離れた相手へも単独で出す（MaaiUchi より遠いとき）。
				-- 細長い範囲なので、横へ歩いて避ける。後隙 1 秒の間に近づいて反撃できる
				AunTataki = {
					-- 見た目（#573。KataEgaku の描き手。前へ走る地割れ 3 本）
					Enshutsu = {
						Kind = "AunTataki",
						Iro = { 255, 120, 60 },
						Iro2 = { 150, 96, 52 },
						Kazu = 3,
						Nobi = 0.16,
						Nokori = 0.45,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0.2,
					},
					Settchi = true,
					Maai = 12,
					MaaiUchi = 6,
					Weight = 2,
					YobiDosa = 0.85,
					Active = 0.1,
					Recovery = 1,
					Fumikomi = 2,
					Tsuibi = 25,
					Hits = {
						{
							Shape = { Kind = "Box", Range = 12, Width = 7 },
							Power = 1.7,
							Reaction = "Knockback",
							Knockback = 55,
							Futtobi = true,
						},
					},
				},
				-- C1。大きく捻って一周し、周りを吹き飛ばす。予備動作 0.95 秒は、間合い 5 スタッドの相手が見てから円の外（半径 11）へ歩いて出られる長さ。
				-- 後隙 1.2 秒が反撃の機会。10 秒に1回まで
				AunSenpu = {
					-- 見た目（#573。KataEgaku の描き手。一周する弧 3 本と縁の土煙）
					Enshutsu = {
						Kind = "AunSenpu",
						Iro = { 255, 120, 60 },
						Iro2 = { 150, 96, 52 },
						Kazu = 3,
						Nobi = 0.24,
						Nokori = 0.4,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0.25,
					},
					Charge = true,
					Maai = 8,
					Weight = 3,
					Machi = 10,
					HajimeMachi = 4,
					YobiDosa = 0.95,
					Active = 0.1,
					Recovery = 1.2,
					Taeru = true,
					Hits = {
						{
							Shape = { Kind = "Sector", Radius = 11, Angle = 360, Height = 8 },
							Power = 1.4,
							Reaction = "Knockback",
							Knockback = 55,
							Futtobi = true,
						},
					},
				},
				-- 巨人の一撃。体が倍の大きさになって棍棒を担ぎ上げ、渾身の力で地面を叩く。地面に広がる衝撃が足元の円の中へ当たって打ち上げる。
				-- 予備動作 2 秒は、攻撃の残り 0.5 秒と反応 0.3 秒の後に、中心の近くからでも円の外（半径 20）へ歩いて出られる長さ（Kata.spec.luau）。
				-- 大きいまま膝をつく後隙 2.2 秒が大きな反撃の機会で、終わりの 0.5 秒で元の大きさへ戻る。カルマの無双と同じく、普段は抽選でたまに出し（本人 2026-11-03）、
				-- はめられたら抜け出すためにも出す（下の Hamari 節）。出撃から 30 秒は選ばず、出したら 45 秒は選ばない。
				-- 無双の最終段なので、当たったら打ち上げず吹き飛ばす（Futtobi。#108 の PM判断 2026-11-04 21:04。前は Launch 55）
				AunKyojin = {
					-- 円を埋め尽くす見た目（#552。描き手は KataEgaku/AunArashi.luau）
					Enshutsu = {
						Kind = "AunArashi",
						Iro = { 168, 142, 112 },
						Iro2 = { 90, 76, 62 },
						Kazu = 8,
						Nobi = 0.14,
						Nokori = 0.4,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0.35,
					},
					Settchi = true,
					Maai = 14,
					Weight = 1.5,
					Machi = 45,
					HajimeMachi = 30,
					YobiDosa = 2,
					Active = 0.1,
					Recovery = 2.2,
					Taeru = true,
					MusouHatsudo = true,
					Kyojin = { Bai = 2, Nobi = 0.9, Modori = 0.5 },
					Hits = {
						{
							Shape = { Kind = "Sphere", Radius = 20 },
							Power = 3,
							Reaction = "Knockback",
							Knockback = 55,
							Futtobi = true,
							Mitame = "Shogeki",
						},
					},
				},
			},
			-- アトザの型の秒は攻撃の速さ 1.44 で割る前の値（Stats 節の Shuryo）。下の説明の秒は割った後で、見てから避ける型の予兆と逢魔刻の予兆と後隙は
			-- 11/04 の能力の変更の前と同じ長さになるよう 1.44 を掛けて書く。払いと振り上げと後隙は攻撃の速さのぶん速くなる（#108 の PM判断 2026-11-04 20:48）
			-- アトザ（#108。アウンの次の1体）。風魔の首領で、棍棒で戦う。振りはアウンより重くて遅く、当たりは広い。通常は 払い→斬り上げ→跳んで叩き下ろす3段で、
			-- のけぞらせれば続きが止まる（首領は Hirumi 節の Shuryo で踏ん張りやすい）。周りを打ち上げる地割り（C1）と、前へ遠く届く衝撃を混ぜる。
			-- 忍術 逢魔刻（NINJAMCP の Time for Disasters）はたまに出し、はめられたら抜け出すためにも出す（下の Hamari 節）。大きい型は当たる前に足元へ予兆を出し、後隙を長く取って反撃の機会を残す
			Atoza = {
				-- 1段目。深く引き絞って、踏み込んで払う
				AtozaHarai = {
					-- 見た目（#573。KataEgaku の描き手。右から左への弧）
					Enshutsu = {
						Kind = "AtozaHarai",
						Iro = { 160, 205, 255 },
						Iro2 = { 150, 96, 52 },
						Kazu = 120,
						Nobi = 0.12,
						Nokori = 0.3,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0,
					},
					Maai = 9,
					Weight = 5,
					YobiDosa = 0.7,
					Active = 0.1,
					Recovery = 0.45,
					Fumikomi = 2,
					Tsuibi = 20,
					Tsugi = "AtozaKachiage",
					Hits = {
						{
							Shape = { Kind = "Box", Range = 10, Width = 9 },
							Power = 1.3,
							Reaction = "Flinch",
							Knockback = 8,
						},
					},
				},
				-- 2段目。屈んで床から真上へ振り上げる。続きだけで出す（Weight 0）
				AtozaKachiage = {
					-- 見た目（#573。KataEgaku の描き手。下から上への縦の弧）
					Enshutsu = {
						Kind = "AtozaKachiage",
						Iro = { 160, 205, 255 },
						Iro2 = { 150, 96, 52 },
						Kazu = 1,
						Nobi = 0.12,
						Nokori = 0.2,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0,
					},
					Maai = 11,
					Weight = 0,
					YobiDosa = 0.5,
					Active = 0.1,
					Recovery = 0.45,
					Fumikomi = 1.5,
					Tsuibi = 20,
					Tsugi = "AtozaTataki",
					Hits = {
						{
							Shape = { Kind = "Box", Range = 9, Width = 8 },
							Power = 1.2,
							Reaction = "Flinch",
							Tsuranuku = true,
							Knockback = 8,
						},
					},
				},
				-- 3段目。跳んで前の地面へ叩き下ろす。地面から衝撃が噴き上がって吹き飛ばす。少し離れた相手へも単独で出す（MaaiUchi より遠いとき）。
				-- 幅 9 の細長い範囲なので、横へ歩いて避ける。後隙 1.1 秒の間に近づいて反撃できる
				AtozaTataki = {
					-- 見た目（#573。KataEgaku の描き手。前へ走る地割れ 3 本）
					Enshutsu = {
						Kind = "AtozaTataki",
						Iro = { 160, 205, 255 },
						Iro2 = { 150, 96, 52 },
						Kazu = 3,
						Nobi = 0.16,
						Nokori = 0.45,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0.25,
					},
					Settchi = true,
					Maai = 13,
					MaaiUchi = 6,
					Weight = 2,
					YobiDosa = 1.44,
					Active = 0.1,
					Recovery = 1.1,
					Fumikomi = 2,
					Tsuibi = 25,
					Hits = {
						{
							Shape = { Kind = "Box", Range = 13, Width = 9 },
							Power = 2,
							Reaction = "Knockback",
							Knockback = 55,
							Futtobi = true,
						},
					},
				},
				-- C1。地割り。頭の上へ担いで地面を叩き、周りをまとめて打ち上げる。予備動作 1.2 秒は、間合い 5 スタッドの相手が見てから円の外（半径 14）へ
				-- 歩いて出られる長さ。後隙 1.2 秒が反撃の機会。9 秒に1回まで
				AtozaJiwari = {
					-- 見た目（#573。KataEgaku の描き手。放射の地割れ 8 本と広がる輪）
					Enshutsu = {
						Kind = "AtozaJiwari",
						Iro = { 160, 205, 255 },
						Iro2 = { 150, 96, 52 },
						Kazu = 8,
						Nobi = 0.3,
						Nokori = 0.5,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0.35,
					},
					Charge = true,
					Settchi = true,
					Maai = 9,
					Weight = 3,
					Machi = 9,
					HajimeMachi = 3,
					YobiDosa = 1.728,
					Active = 0.1,
					Recovery = 1.2,
					Taeru = true,
					Hits = {
						{
							Shape = { Kind = "Ring", Inner = 0, Radius = 14, Height = 10 },
							Power = 2,
							-- 打ち上げず吹き飛ばす（#108 の PM判断 2026-11-04 22:45。前は Launch 50）
							Reaction = "Knockback",
							Knockback = 55,
							Futtobi = true,
						},
					},
				},
				-- 離れた相手へ、前へ遠く届く衝撃で吹き飛ばす。岩と道の障壁の壁の向こうの相手には当たらない（#91 の PM判断 2026-10-29 朝）。
				-- 幅 6 なので、横へ歩いて避ける。予備動作 1 秒、後隙 1.1 秒
				AtozaShogeki = {
					-- 見た目（#573。KataEgaku の描き手。前へ走る地割れ 3 本と追う土煙）
					Enshutsu = {
						Kind = "AtozaShogeki",
						Iro = { 160, 205, 255 },
						Iro2 = { 150, 96, 52 },
						Kazu = 3,
						Nobi = 0.3,
						Nokori = 0.5,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0.3,
					},
					Charge = true,
					Settchi = true,
					Maai = 20,
					MaaiUchi = 8,
					Weight = 2.5,
					Machi = 8,
					HajimeMachi = 2,
					YobiDosa = 1.44,
					Active = 0.1,
					Recovery = 1.1,
					Saegirareru = true,
					Taeru = true,
					Hits = {
						{
							Shape = { Kind = "Box", Range = 24, Width = 6 },
							Power = 1.8,
							Reaction = "Knockback",
							Knockback = 55,
							Futtobi = true,
						},
					},
				},
				-- 逢魔刻。空が夕闇に変わり（OmagatokiMitame）、棍棒を地面へ叩きつけると、足元から外周へ同心円の衝撃波が素早く 1 回広がる（#108 の PM判断 2026-11-05 18:40、
				-- 本人「1段目で衝撃波が発生し、円の外周まで同心円状に素早く広がってぶっ飛ばされる」）。波が届いた瞬間に、1 人 1 回だけ被害を受けて吹き飛ぶ（Nami.luau）。
				-- Active が波の速さの値で、波が外周へ着く秒（割って 0.6 秒。半径 36 を 60 スタッド/秒）。波が通った内側へは戻らない。
				-- 予備動作 1.8 秒（割った秒）と波の秒は、攻撃の残りと反応の後に近くからでも歩いて外周の外へ出られる長さ（Nami.spec.luau）。後隙 2 秒が大きな反撃の機会。カルマの無双と同じく、
				-- 普段は抽選でたまに出し（本人 2026-11-03）、はめられたら抜け出すためにも出す（下の Hamari 節）。出撃から 30 秒は選ばず、出したら 45 秒は選ばない。
				-- 威力 2.4 は前の 3 段の合計 1.2 の 2 倍。波が届いた時に見通せない相手（岩と道の障壁の壁の向こう）は当たらず、後からも当たらない（Saegirareru）
				AtozaOmagatoki = {
					-- 円を埋め尽くす見た目（#552。描き手は KataEgaku/AtozaArashi.luau）
					Enshutsu = {
						Kind = "AtozaArashi",
						Iro = { 210, 30, 30 },
						Iro2 = { 60, 0, 14 },
						Kazu = 8,
						Nobi = 0.2,
						Nokori = 0.4,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0.3,
					},
					Settchi = true,
					Saegirareru = true,
					Maai = 20,
					Weight = 1.5,
					Machi = 45,
					HajimeMachi = 30,
					YobiDosa = 2.592,
					Active = 0.864,
					Recovery = 2.88,
					Taeru = true,
					YochoNokoru = true,
					MusouHatsudo = true,
					Omagatoki = true,
					Hits = {
						{
							Shape = { Kind = "Ring", Inner = 0, Radius = 36, Height = 10 },
							Power = 2.4,
							Reaction = "Knockback",
							Knockback = 55,
							Futtobi = true,
							-- 噴き上がる板（Mitame の Funshutsu）は、円を埋める見た目（#552）に替えた
							Nami = { Haba = 6 },
						},
					},
				},
			},
			-- 伊賀2 の襲来側 3 人（咲耶・狐白・岩爺。#194 の本人の試遊 2026-11-24「無双乱舞を撃ってこない。伊賀1のカルマたちと同じような
			-- ロジックで無双乱舞打ってきてほしい」「通常攻撃とチャージが既製品のままだったので独自のものに変えてほしい」）。カルマたちと同じく、
			-- 上忍の共通の型（袈裟斬り・連斬・旋風・手裏剣打ち。首領は大地割り・衝撃波）の代わりにこの型だけを出し、乱舞は普段の抽選でたまに出して
			-- はめられたら抜け出すためにも出す（下の Hamari 節。重み・待ち・出撃からの待ちはカルマの無双と同じ 1.5・45 秒・30 秒）。
			-- 通常は 3 段で、のけぞらせれば続きが止まる。前に作った人物の型（下の Kari 節の投げ・口寄せ・術・変わり身）は Kari 節に残り、
			-- 伊賀2 の新しい配置ではこの型に加えて出す。動きはどれも人物のリグで新しく作った骨の動き（Ugoki.luau。公開したクリップは流さない）で、
			-- 秒は攻撃の速さで割らない（Tosoku。動きの長さは 3 つの秒の合計、打つ姿は判定の時刻。Ugoki.spec.luau が確かめる）。
			-- 七の砦の 2 度目の出会い（KariSakuyaAto・KariKohakuAto・KariGanziAto）は同じ表を使う（このファイルの終わりで写す）。
			-- 当たりの形・威力・秒は開発の仮の値で、本人の実プレイで直す。技の効果（召喚獣・漆黒の闇）と持ち物（手裏剣の束・数珠）の見た目は無い
			-- 咲耶（手裏剣）。離れた所から打つ。1 段目は直打ち、2 段目は返しの手、3 段目は跳んで打ち下ろして吹き飛ばす。手裏剣は岩と道の障壁の壁に遮られる
			KariSakuya = {
				-- 1 段目。右手を頭の横へ振りかぶり、上から前へ打つ。向きは始めに固定する（手裏剣の見た目の向きを型の始めに書く）
				SakuyaUchi = {
					Tosoku = true,
					-- 通常 3 段の見た目（#430。描くのは src/client/KataEgaku/Sakuya.luau、計算は SakuyaEnshutsu.luau）。乱舞と同じ桃で、
					-- 手元の桜の粒（Kazu 個）、飛ぶ手裏剣の後ろの残光の帯。3 段目は手裏剣の届いた所に花びら（Kazu 枚）の輪。
					-- Nobi は輪が広がりきる秒、Nokori は消えるまでの秒（帯は Nokori 秒ぶんの長さ）。飛ぶ手裏剣（Mitame）は今のまま
					Enshutsu = {
						Kind = "SakuyaUchi",
						Iro = { 255, 214, 232 },
						Iro2 = { 255, 120, 170 },
						Kazu = 5,
						Nobi = 0.1,
						Nokori = 0.16,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0,
					},
					Maai = 20,
					Weight = 5,
					YobiDosa = 0.4,
					Active = 0.1,
					Recovery = 0.25,
					Saegirareru = true,
					Tsugi = "SakuyaKaeshi",
					Hits = {
						{
							Shape = { Kind = "Line", Length = 26, Width = 3, Speed = 90 },
							Power = 0.8,
							Reaction = "Flinch",
							Knockback = 6,
							Mitame = "Shuriken",
						},
					},
				},
				-- 2 段目。返す体で、左手を右肩の前から水平に払って打つ。続きだけで出す（Weight 0）
				SakuyaKaeshi = {
					Tosoku = true,
					Enshutsu = {
						Kind = "SakuyaKaeshi",
						Iro = { 255, 214, 232 },
						Iro2 = { 255, 120, 170 },
						Kazu = 5,
						Nobi = 0.1,
						Nokori = 0.16,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0,
					},
					Maai = 22,
					Weight = 0,
					YobiDosa = 0.3,
					Active = 0.1,
					Recovery = 0.25,
					Saegirareru = true,
					Tsugi = "SakuyaTobi",
					Hits = {
						{
							Shape = { Kind = "Line", Length = 26, Width = 3, Speed = 90 },
							Power = 0.8,
							Reaction = "Flinch",
							Tsuranuku = true,
							Knockback = 6,
							Mitame = "Shuriken",
						},
					},
				},
				-- 3 段目。跳び上がって上から打ち下ろし、吹き飛ばす。続きだけで出す（離れた相手へ単独で打つのは Kari 節の投げ）。
				-- 着地の後隙 0.8 秒が反撃の機会
				SakuyaTobi = {
					Tosoku = true,
					Enshutsu = {
						Kind = "SakuyaTobi",
						Iro = { 255, 214, 232 },
						Iro2 = { 255, 120, 170 },
						Kazu = 5,
						Nobi = 0.14,
						Nokori = 0.22,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0,
					},
					Maai = 24,
					Weight = 0,
					YobiDosa = 0.5,
					Active = 0.1,
					Recovery = 0.8,
					Saegirareru = true,
					Hits = {
						{
							Shape = { Kind = "Line", Length = 30, Width = 3, Speed = 90 },
							Power = 1.5,
							Reaction = "Knockback",
							Knockback = 55,
							Futtobi = true,
							Mitame = "Shuriken",
						},
					},
				},
				-- 乱舞。印を結んで溜め、回りながら左右の手で撒き続け、最後に両腕を広げて一斉に放つ。予備動作 2 秒は、アウンの巨人の一撃（半径 20・2 秒）と
				-- 同じく円の外へ歩いて出られる長さ。当たるたびにのけぞり、最後の 1 回で吹き飛ばす。片膝をつく後隙 2 秒が大きな反撃の機会
				SakuyaRanbu = {
					Tosoku = true,
					Enshutsu = {
						Kind = "Shuriken",
						Kasane = "SakuyaArashi",
						Iro = { 255, 214, 232 },
						Iro2 = { 255, 120, 170 },
						Kazu = 8,
						Nobi = 0.22,
						Nokori = 0.14,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0.25,
					},
					Oto = {
						Furi = { Sound = "KinkyuKaihi", Volume = 0.25 },
						Saigo = { Sound = "ChargeKogeki", Volume = 0.5 },
					},
					Maai = 14,
					Weight = 1.5,
					Machi = 45,
					HajimeMachi = 30,
					YobiDosa = 2,
					Active = 1.8,
					Recovery = 2,
					Taeru = true,
					YochoNokoru = true,
					MusouHatsudo = true,
					Hits = {
						{
							Shape = { Kind = "Sector", Radius = 20, Angle = 360, Height = 8 },
							Delay = 0.1,
							Repeat = 6,
							Interval = 0.3,
							Power = 0.4,
							Reaction = "Flinch",
							Tsuranuku = true,
							Knockback = 5,
							Saigo = { Reaction = "Knockback", Knockback = 55, Futtobi = true },
						},
					},
				},
			},
			-- 狐白（刀）。通常は 袈裟→横薙ぎ→真っ向の斬り下ろしの 3 段。溜めてから前を広く抜き打つチャージを混ぜる。
			-- 通常 3 段と抜き打ちの見た目（Enshutsu。#431）は、乱舞と同じ白い刃の光（Iro）に狐火の浅葱（Iro2）を少し。種類は型と同じ
			-- 名前で、描くのは人物ごとの描き手（src/client/KataEgaku/Kohaku.luau。形の計算は KohakuZan.luau）。Kazu は弧の節の数、
			-- Nobi は弧が走って濃いままの秒、Nokori は消えるまでの秒。判定・威力・秒・動きは変えていない
			KariKohaku = {
				-- 1 段目。右肩の上から左下へ袈裟に斬る
				KohakuKesa = {
					Tosoku = true,
					Enshutsu = {
						Kind = "KohakuKesa",
						Iro = { 236, 246, 255 },
						Iro2 = { 96, 214, 220 },
						Kazu = 7,
						Nobi = 0.1,
						Nokori = 0.2,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0,
					},
					Maai = 7,
					Weight = 5,
					YobiDosa = 0.4,
					Active = 0.1,
					Recovery = 0.2,
					Fumikomi = 1.5,
					Tsuibi = 20,
					Tsugi = "KohakuNagi",
					Hits = {
						{
							Shape = { Kind = "Box", Range = 8, Width = 7 },
							Power = 1,
							Reaction = "Flinch",
							Knockback = 6,
						},
					},
				},
				-- 2 段目。左の腰へ流れた刀を返し、左から右へ水平に薙ぐ。続きだけで出す（Weight 0）
				KohakuNagi = {
					Tosoku = true,
					Enshutsu = {
						Kind = "KohakuNagi",
						Iro = { 236, 246, 255 },
						Iro2 = { 96, 214, 220 },
						Kazu = 7,
						Nobi = 0.1,
						Nokori = 0.2,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0,
					},
					Maai = 9,
					Weight = 0,
					YobiDosa = 0.3,
					Active = 0.1,
					Recovery = 0.2,
					Fumikomi = 1.5,
					Tsuibi = 20,
					Tsugi = "KohakuOroshi",
					Hits = {
						{
							Shape = { Kind = "Box", Range = 8, Width = 8 },
							Power = 1,
							Reaction = "Flinch",
							Tsuranuku = true,
							Knockback = 8,
						},
					},
				},
				-- 3 段目。頭の上へ掲げ、大きく踏み込んで真っ向から斬り下ろし、吹き飛ばす。少し離れた相手へも単独で出す（MaaiUchi より遠いとき）。
				-- 幅 5 の細長い範囲なので、横へ歩いて避ける。低く残る後隙 0.9 秒の間に反撃できる
				KohakuOroshi = {
					Tosoku = true,
					Enshutsu = {
						Kind = "KohakuOroshi",
						Iro = { 236, 246, 255 },
						Iro2 = { 96, 214, 220 },
						Kazu = 6,
						Nobi = 0.12,
						Nokori = 0.3,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0.15,
					},
					Maai = 12,
					MaaiUchi = 6,
					Weight = 2,
					YobiDosa = 0.6,
					Active = 0.1,
					Recovery = 0.9,
					Fumikomi = 3,
					Tsuibi = 25,
					Hits = {
						{
							Shape = { Kind = "Box", Range = 12, Width = 5 },
							Power = 1.6,
							Reaction = "Knockback",
							Knockback = 55,
							Futtobi = true,
						},
					},
				},
				-- チャージ。刀を左の腰へ納めて低く沈み、溜めてから、前の広い扇を左から右へ抜き打つ。予備動作 0.95 秒はアウンの大振り（半径 11 の円）と
				-- 同じ長さで、扇（半径 12・160 度）の横か後ろへ出て避ける。残心の後隙 1.15 秒が反撃の機会。10 秒に 1 回まで
				KohakuIai = {
					Tosoku = true,
					Enshutsu = {
						Kind = "KohakuIai",
						Iro = { 236, 246, 255 },
						Iro2 = { 96, 214, 220 },
						Kazu = 12,
						Nobi = 0.12,
						Nokori = 0.32,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0.2,
					},
					Charge = true,
					Maai = 9,
					Weight = 3,
					Machi = 10,
					HajimeMachi = 4,
					YobiDosa = 0.95,
					Active = 0.1,
					Recovery = 1.15,
					Taeru = true,
					Hits = {
						{
							Shape = { Kind = "Sector", Radius = 12, Angle = 160 },
							Power = 1.5,
							Reaction = "Knockback",
							Knockback = 55,
							Futtobi = true,
						},
					},
				},
				-- 乱舞。片手の印を結び、刀を脇へ引いて低く溜め、刀を水平に伸ばして回りながら斬り続け、最後に正面で真っ向から斬り下ろす。
				-- 半径 16 の円へ 0.3 秒おきに 6 回。当たるたびにのけぞり、最後の 1 回で吹き飛ばす。片膝をつく後隙 2 秒が大きな反撃の機会
				KohakuRanbu = {
					Tosoku = true,
					Enshutsu = {
						Kind = "Zangeki",
						Kasane = "KohakuArashi",
						Iro = { 236, 246, 255 },
						Iro2 = { 110, 190, 255 },
						Kazu = 220,
						Nobi = 0.14,
						Nokori = 0.24,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0.25,
					},
					Oto = {
						Furi = { Sound = "KinkyuKaihi", Volume = 0.25 },
						Saigo = { Sound = "ChargeKogeki", Volume = 0.5 },
					},
					Maai = 12,
					Weight = 1.5,
					Machi = 45,
					HajimeMachi = 30,
					YobiDosa = 2,
					Active = 1.8,
					Recovery = 2,
					Taeru = true,
					YochoNokoru = true,
					MusouHatsudo = true,
					Hits = {
						{
							Shape = { Kind = "Sector", Radius = 16, Angle = 360, Height = 8 },
							Delay = 0.1,
							Repeat = 6,
							Interval = 0.3,
							Power = 0.4,
							Reaction = "Flinch",
							Tsuranuku = true,
							Knockback = 5,
							Saigo = { Reaction = "Knockback", Knockback = 55, Futtobi = true },
						},
					},
				},
			},
			-- 岩爺（数珠・幻術 漆黒）。通常は、右手に下げた数珠の 払い→打ち返し→両の掌を突き出す喝 の 3 段。左手は片手拝みのまま動かさない
			-- 通常 3 段の見た目（#429。紫の念の弧と珠の残光、喝の念の筋・気の粒・衝撃の波）は Client の KataEgaku/Ganzi が描く
			-- （位置の計算は GanziEnshutsu.luau。判定の箱の中に収める）。Enshutsu の Kazu は、1・2 段目が珠の数、3 段目が気の粒の数
			KariGanzi = {
				-- 1 段目。背の右手を外へ大きく引き、数珠を右から左へ水平に払う
				GanziHarai = {
					Tosoku = true,
					Enshutsu = {
						Kind = "GanziHarai",
						Iro = { 170, 90, 255 },
						Iro2 = { 226, 196, 255 },
						Kazu = 5,
						Nobi = 0.12,
						Nokori = 0.22,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0,
					},
					Maai = 8,
					Weight = 5,
					YobiDosa = 0.55,
					Active = 0.1,
					Recovery = 0.25,
					Fumikomi = 1.5,
					Tsuibi = 20,
					Tsugi = "GanziKaeshi",
					Hits = {
						{
							Shape = { Kind = "Box", Range = 9, Width = 8 },
							Power = 1.1,
							Reaction = "Flinch",
							Knockback = 6,
						},
					},
				},
				-- 2 段目。左肩の前へ流れた数珠を、手の甲から左から右へ打ち返す。続きだけで出す（Weight 0）
				GanziKaeshi = {
					Tosoku = true,
					Enshutsu = {
						Kind = "GanziKaeshi",
						Iro = { 170, 90, 255 },
						Iro2 = { 226, 196, 255 },
						Kazu = 5,
						Nobi = 0.12,
						Nokori = 0.22,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0,
					},
					Maai = 10,
					Weight = 0,
					YobiDosa = 0.4,
					Active = 0.1,
					Recovery = 0.25,
					Fumikomi = 1.5,
					Tsuibi = 20,
					Tsugi = "GanziKatsu",
					Hits = {
						{
							Shape = { Kind = "Box", Range = 9, Width = 8 },
							Power = 1.1,
							Reaction = "Flinch",
							Tsuranuku = true,
							Knockback = 8,
						},
					},
				},
				-- 3 段目。両手を腰の脇へ引いて息を吸い、踏み込んで両の掌を前へ突き出して吹き飛ばす（喝）。少し離れた相手へも単独で出す
				-- （MaaiUchi より遠いとき）。幅 7 の範囲なので、横へ歩いて避ける。後隙 1 秒の間に反撃できる
				GanziKatsu = {
					Tosoku = true,
					Enshutsu = {
						Kind = "GanziKatsu",
						Iro = { 170, 90, 255 },
						Iro2 = { 226, 196, 255 },
						Kazu = 6,
						Nobi = 0.16,
						Nokori = 0.3,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0.2,
					},
					Maai = 12,
					MaaiUchi = 6,
					Weight = 2,
					YobiDosa = 0.8,
					Active = 0.1,
					Recovery = 1,
					Fumikomi = 2,
					Tsuibi = 25,
					Hits = {
						{
							Shape = { Kind = "Box", Range = 12, Width = 7 },
							Power = 1.7,
							Reaction = "Knockback",
							Knockback = 55,
							Futtobi = true,
						},
					},
				},
				-- 乱舞（幻術 漆黒の身振り。闇の画面の効果は無い）。合掌して数珠を擦りながら深く念じ、数珠を頭の上へ掲げ、両腕を左右へ払い下ろしては
				-- 掲げ直し、最後に両手を前で打ち合わせる。半径 20 の円へ 0.35 秒おきに 5 回。予備動作 2.2 秒は円の外へ歩いて出られる長さ。
				-- 当たるたびにのけぞり、最後の 1 回で吹き飛ばす。合掌のまま肩で息をする後隙 2.1 秒が大きな反撃の機会
				GanziShikkoku = {
					Tosoku = true,
					Enshutsu = {
						Kind = "Shikkoku",
						Kasane = "GanziArashi",
						Iro = { 170, 90, 255 },
						Iro2 = { 36, 16, 60 },
						Kazu = 5,
						Nobi = 0.24,
						Nokori = 0.3,
						Gamen = 0.5,
						GamenByo = 0.7,
						Yure = 0.35,
					},
					Oto = {
						Furi = { Sound = "KinkyuKaihi", Volume = 0.25 },
						Saigo = { Sound = "ChargeKogeki", Volume = 0.5 },
					},
					Maai = 14,
					Weight = 1.5,
					Machi = 45,
					HajimeMachi = 30,
					YobiDosa = 2.2,
					Active = 1.7,
					Recovery = 2.1,
					Taeru = true,
					YochoNokoru = true,
					MusouHatsudo = true,
					Hits = {
						{
							Shape = { Kind = "Sector", Radius = 20, Angle = 360, Height = 10 },
							Delay = 0.1,
							Repeat = 5,
							Interval = 0.35,
							Power = 0.5,
							Reaction = "Flinch",
							Tsuranuku = true,
							Knockback = 5,
							Saigo = { Reaction = "Knockback", Knockback = 55, Futtobi = true },
						},
					},
				},
			},
			-- 伊賀3 の甲賀の敵将 5 人（於兎・宇迦・おえん・コンガ・イズナ。#251・#279 の大技が乱舞の土台）。通常の 3 段・チャージ・乱舞を
			-- 人物の型で持ち、上忍の共通の型（Jonin）は出さない（#294〜#298。2026-12-05）。乱舞は予兆（足元の範囲）から当たりまで見える形で、
			-- 秒・形・威力は開発の仮の値（本人が遊んで直す）。見た目は型の Enshutsu（描くのは Client の KataEgaku の人物ごとの描き手）
			-- 於兎・宇迦・おえんの 3 段目は、単独で出したら Machi 秒は抽選で選ばない（#315。離れて立つ相手へ同じ型を続けず、待ちの間に
			-- 歩いて近づいて 1 段目かチャージへつなぐ。間合いは人物の持ち味なのでそろえない）。3 段の続き（Tsugi）は待ちを見ないので、
			-- 1・2 段目からは今までどおり続く。12 秒は仮の値。近づくだけなら 4.1 秒より長ければ足りる（型 1.7〜2.1 秒 + 次の抽選まで
			-- 1.2〜2.0 秒。その間に上忍は移動 14 で 16 スタッド以上歩く）。相手が離れ続けても単独では 70 秒に 6 回まで（前は於兎が 14 回）で、
			-- 単独 1 回 + 3 段ひと回し（間隔込みで 9.0〜9.75 秒）より長い値にした。待ちを持つこと・次の抽選より長いこと・待ちの間に
			-- 歩いて届くことは Kata.spec.luau が確かめる
			-- 於兎（巻物・口寄せ。兎を呼ぶ。#294）。通常は、巻物の 払い上げ→跳ねて叩きつけ→地面へ投げ転がす の 3 段。巻物を開いて大兎を
			-- 前へ跳ばすチャージを混ぜる。見た目（紙の帯・兎・陣）は Client の KataEgaku/Oto が描く
			KariOto = {
				-- 1 段目（巻物払い）。巻物を左の腰の前へ低く引き付け、踏み込んで左下から右上へ斜めに払い上げる。紙の帯が前を左から右へ走る
				OtoHarai = {
					Tosoku = true,
					Enshutsu = {
						Kind = "OtoHarai",
						Iro = { 255, 244, 214 },
						Iro2 = { 255, 150, 190 },
						Kazu = 1,
						Nobi = 0.12,
						Nokori = 0.2,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0,
					},
					Maai = 8,
					Weight = 5,
					YobiDosa = 0.45,
					Active = 0.1,
					Recovery = 0.25,
					Fumikomi = 1.5,
					Tsuibi = 20,
					Tsugi = "OtoKaeshi",
					Hits = {
						{
							Shape = { Kind = "Box", Range = 9, Width = 8 },
							Power = 1,
							Reaction = "Flinch",
							Knockback = 6,
						},
					},
				},
				-- 2 段目（巻物返し）。右の頭上へ抜けた巻物を担いで跳ね、着地しながら前へ叩きつける。紙の帯が頭の上から前の地面へ落ちる。
				-- 続きだけで出す（Weight 0）
				OtoKaeshi = {
					Tosoku = true,
					Enshutsu = {
						Kind = "OtoKaeshi",
						Iro = { 255, 244, 214 },
						Iro2 = { 255, 150, 190 },
						Kazu = 1,
						Nobi = 0.12,
						Nokori = 0.22,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0,
					},
					Maai = 10,
					Weight = 0,
					YobiDosa = 0.35,
					Active = 0.1,
					Recovery = 0.35,
					Fumikomi = 1.5,
					Tsuibi = 20,
					Tsugi = "OtoKorogashi",
					Hits = {
						{
							Shape = { Kind = "Box", Range = 9, Width = 8 },
							Power = 1.1,
							Reaction = "Flinch",
							Tsuranuku = true,
							Knockback = 8,
						},
					},
				},
				-- 3 段目（転がし巻）。左膝を上げて巻物を振りかぶり、大きく踏み込んで低く沈み、前の地面へ投げ転がす。開いていく巻物が前の直線
				-- （長さ 24・幅 4）を 0.4 秒で走り、届いた相手を吹き飛ばす。離れた相手へも単独で出す（MaaiUchi より遠いとき）。細い直線なので、
				-- 予兆 0.7 秒の間に横へ歩いて避ける。低く伸び切った後隙 0.9 秒の間に反撃できる。岩と道の障壁の向こうには当たらない
				OtoKorogashi = {
					Tosoku = true,
					Enshutsu = {
						Kind = "OtoKorogashi",
						Iro = { 255, 244, 214 },
						Iro2 = { 255, 150, 190 },
						Kazu = 12,
						Nobi = 0.4,
						Nokori = 0.3,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0.15,
					},
					Oto = {
						Furi = { Sound = "KinkyuKaihi", Volume = 0.25 },
					},
					Maai = 20,
					MaaiUchi = 6,
					Weight = 2,
					Machi = 12,
					YobiDosa = 0.7,
					Active = 0.1,
					Recovery = 0.9,
					Tsuibi = 25,
					Saegirareru = true,
					Hits = {
						{
							Shape = { Kind = "Line", Length = 24, Width = 4, Speed = 60 },
							Power = 1.6,
							Reaction = "Knockback",
							Knockback = 55,
							Futtobi = true,
						},
					},
				},
				-- チャージ（口寄せ・跳ね兎）。巻物を両手で左右へ大きく引き開き、開いた面を足もとへ向けて深くしゃがむ（足もとに小さな陣）。
				-- 溜め切ると陣から大兎が前へ弧を描いて跳び、着地で前の箱（長さ 16・幅 9）を吹き飛ばす。予備動作 1.1 秒の間に箱の横へ出て避ける。
				-- 前を指して胸を張る後隙 1.1 秒が反撃の機会。10 秒に 1 回まで。敵のガードの反撃にも選ぶ
				OtoHaneUsagi = {
					Tosoku = true,
					Charge = true,
					Enshutsu = {
						Kind = "OtoHaneUsagi",
						Iro = { 255, 150, 190 },
						Iro2 = { 255, 255, 255 },
						Kazu = 1,
						Nobi = 0.2,
						Nokori = 0.35,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0.25,
					},
					Oto = {
						Furi = { Sound = "ChargeKogeki", Volume = 0.5 },
					},
					Maai = 13,
					Weight = 3,
					Machi = 10,
					HajimeMachi = 4,
					YobiDosa = 1.1,
					Active = 0.1,
					Recovery = 1.1,
					Tsuibi = 20,
					Taeru = true,
					Hits = {
						{
							Shape = { Kind = "Box", Range = 16, Width = 9 },
							Power = 1.5,
							Reaction = "Knockback",
							Knockback = 55,
							Futtobi = true,
						},
					},
				},
				-- 乱舞（口寄せ・百兎走。#251 の大技。判定の形と秒は土台のまま）。巻物を両手で頭の上へ掲げて大きく開き（宙に紙の輪、足もとに
				-- 半径 20 の陣）、高く跳ねて両の掌を陣へ叩きつける。約 1 秒後に陣の中心から外へ兎の群れが走り出る（輪の衝撃波 Nami。外へ歩けば
				-- 遅れて届き、陣の外へ出れば当たらない）。群れが走り切る頃に大兎が中心へ落ちる。跳ね起きて決め、膝に手をついて息をする
				-- 後隙 1.6 秒が大きな反撃の機会
				OtoUsagi = {
					Tosoku = true,
					Enshutsu = {
						Kind = "OtoUsagi",
						Kasane = "OtoArashi",
						Iro = { 255, 150, 190 },
						Iro2 = { 255, 255, 255 },
						Kazu = 14,
						Nobi = 0.8,
						Nokori = 0.3,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0.35,
					},
					Oto = {
						Furi = { Sound = "KinkyuKaihi", Volume = 0.25 },
						Saigo = { Sound = "ChargeKogeki", Volume = 0.5 },
					},
					Maai = 16,
					Weight = 1.5,
					Machi = 45,
					HajimeMachi = 30,
					YobiDosa = 1.0,
					Active = 0.8,
					Recovery = 1.6,
					Taeru = true,
					YochoNokoru = true,
					MusouHatsudo = true,
					Hits = {
						{
							Shape = { Kind = "Ring", Inner = 0, Radius = 20, Height = 8 },
							Power = 1.6,
							Reaction = "Knockback",
							Knockback = 55,
							Futtobi = true,
							-- 噴き上がる板（Mitame の Funshutsu）は、円を埋める見た目（#552）に替えた
							Nami = { Haba = 5 },
						},
					},
				},
			},
			-- 宇迦（護符・九尾の焔。#295。NINJAMCP #015「狐を使役して戦う」）。少し離れた所から護符を投げる。通常は 札打ち → 二枚返し →
			-- 狐火の札 の 3 段、溜めてから前の扇へ 5 枚を放つチャージ（焔札・扇）、背に九本の尾を開いて火柱を立てる乱舞（九尾の焔）。
			-- 上忍の共通の型は出さない（このファイルの終わりで写さなくなる）。動きは人物のリグで作った骨の動き（UgokiUka.luau）で、秒は
			-- 攻撃の速さで割らない（Tosoku）。飛ぶ護符・地面の札・火の線・尾・火柱は、型の Enshutsu を人物の描き手（Client の KataEgaku の Uka）が
			-- 描く（判定に Mitame は付けない。手裏剣のモデルも青白い狐火の玉も飛ばさない）。色は橙・朱・金（姉のイズナの青白い狐火と分ける）。
			-- 当たりの形・威力・秒は開発の仮の値
			KariUka = {
				-- 1 段目（札打ち）。護符を指に挟んで右の頭の横へ振りかぶり、手首を返して 1 枚を前へ打つ。護符は直線を飛び（速さ 60）、
				-- 届いた相手をのけぞらせる。幅 3 の細い直線なので、横へ動いて避ける。岩と道の障壁の壁に遮られる
				UkaFudaUchi = {
					Tosoku = true,
					Enshutsu = {
						Kind = "UkaFuda",
						Iro = { 255, 244, 222 },
						Iro2 = { 236, 70, 34 },
						Kazu = 1,
						Nobi = 0.3,
						Nokori = 0.16,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0,
					},
					Maai = 12,
					Weight = 5,
					YobiDosa = 0.45,
					Active = 0.1,
					Recovery = 0.25,
					Fumikomi = 1,
					Tsuibi = 20,
					Saegirareru = true,
					Tsugi = "UkaNimai",
					Hits = {
						{
							Shape = { Kind = "Line", Length = 18, Width = 3, Speed = 60 },
							Power = 1,
							Reaction = "Flinch",
							Knockback = 6,
						},
					},
				},
				-- 2 段目（二枚返し）。返す手で 2 枚を左右へ開いて打つ（正面から左右へ 14 度ずつ開いた 2 本の直線）。続きだけで出す（Weight 0）。
				-- 2 本の間（離れるほど広い）か外へ動いて避ける。体のすぐ前では 2 本が重なる。のけぞらない間を貫く
				UkaNimai = {
					Tosoku = true,
					Enshutsu = {
						Kind = "UkaNimai",
						Iro = { 255, 244, 222 },
						Iro2 = { 236, 70, 34 },
						Kazu = 2,
						Nobi = 0.33,
						Nokori = 0.16,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0,
					},
					Maai = 14,
					Weight = 0,
					YobiDosa = 0.35,
					Active = 0.1,
					Recovery = 0.35,
					Fumikomi = 1,
					Tsuibi = 20,
					Saegirareru = true,
					Tsugi = "UkaKitsunebi",
					Hits = {
						{
							Shape = { Kind = "Line", Length = 20, Width = 3, Speed = 60 },
							Yaw = -14,
							Power = 0.7,
							Reaction = "Flinch",
							Tsuranuku = true,
							Knockback = 6,
						},
						{
							Shape = { Kind = "Line", Length = 20, Width = 3, Speed = 60 },
							Yaw = 14,
							Power = 0.7,
							Reaction = "Flinch",
							Tsuranuku = true,
							Knockback = 6,
						},
					},
				},
				-- 3 段目（狐火の札）。片膝をついて前の地面に札を貼る。札から前へ細い朱の筋が伸び、0.7 秒後に筋の上を狐火が走って燃え上がり、
				-- 吹き飛ばす。少し離れた相手へも単独で出す（MaaiUchi より遠いとき）。体から前へ伸びる幅 6 の帯なので、横へ歩いて避ける。
				-- 地面に手をついたまま残る後隙 0.9 秒の間に反撃できる
				UkaKitsunebi = {
					Tosoku = true,
					Enshutsu = {
						Kind = "UkaKitsunebi",
						Iro = { 255, 138, 36 },
						Iro2 = { 255, 244, 214 },
						Kazu = 5,
						Nobi = 0.14,
						Nokori = 0.4,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0.15,
					},
					Maai = 15,
					MaaiUchi = 6,
					Weight = 2,
					Machi = 12,
					YobiDosa = 0.7,
					Active = 0.1,
					Recovery = 0.9,
					Tsuibi = 25,
					Hits = {
						{
							Shape = { Kind = "Box", Range = 16, Width = 6 },
							Power = 1.6,
							Reaction = "Knockback",
							Knockback = 55,
							Futtobi = true,
						},
					},
				},
				-- チャージ（焔札・扇）。護符を 5 枚の扇に広げて頭の上へ掲げ、前の扇（半径 16・110 度）の地面に細い火の線が 5 本伸びる。
				-- 1.1 秒後に振り下ろし、札が線に沿って燃えながら飛んで吹き飛ばす。扇の横か後ろへ出て避ける。振り抜いた姿の後隙 1.1 秒が
				-- 反撃の機会。10 秒に 1 回まで。敵のガードの反撃にも選ぶ（このファイルの終わりで TekiGuard 節の Charge に入る）
				UkaHomuraOgi = {
					Tosoku = true,
					Charge = true,
					Enshutsu = {
						Kind = "UkaHomuraOgi",
						Iro = { 255, 138, 36 },
						Iro2 = { 255, 244, 222 },
						Kazu = 5,
						Nobi = 0.18,
						Nokori = 0.4,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0.2,
					},
					Maai = 12,
					Weight = 3,
					Machi = 10,
					HajimeMachi = 4,
					YobiDosa = 1.1,
					Active = 0.1,
					Recovery = 1.1,
					Taeru = true,
					Hits = {
						{
							Shape = { Kind = "Sector", Radius = 16, Angle = 110 },
							Power = 1.5,
							Reaction = "Knockback",
							Knockback = 55,
							Futtobi = true,
						},
					},
				},
				-- 乱舞（九尾の焔。#251 の大技。予兆の形と秒・判定の回数と間隔は土台のまま）。印を結んで尾を呼び、溜めの間に背へ狐火の色の尾が
				-- 1 本ずつ開いて 9 本になる。前の扇形（半径 22・100 度）の地面が赤く光り、約 1.4 秒後から 0.35 秒おきに 3 回、腕を振り下ろす
				-- たびに尾が 3 本ずつ前へ落ちて扇の中に火柱が立つ。当たるたびにのけぞり、最後の 1 回で吹き飛ばす。扇の外（横か後ろ）へ出れば
				-- 当たらない。片膝で息を整える後隙 1.8 秒が大きな反撃の機会
				UkaKyubi = {
					Tosoku = true,
					Enshutsu = {
						Kind = "UkaKyubi",
						Kasane = "UkaArashi",
						Iro = { 255, 138, 36 },
						Iro2 = { 255, 222, 120 },
						Kazu = 9,
						Nobi = 0.2,
						Nokori = 0.4,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0.35,
					},
					Oto = {
						Furi = { Sound = "KinkyuKaihi", Volume = 0.25 },
						Saigo = { Sound = "ChargeKogeki", Volume = 0.5 },
					},
					Maai = 18,
					Weight = 1.5,
					Machi = 45,
					HajimeMachi = 30,
					YobiDosa = 1.4,
					Active = 0.9,
					Recovery = 1.8,
					Taeru = true,
					YochoNokoru = true,
					MusouHatsudo = true,
					Hits = {
						{
							Shape = { Kind = "Sector", Radius = 22, Angle = 100, Height = 10 },
							Delay = 0,
							Repeat = 3,
							Interval = 0.35,
							Power = 0.7,
							Reaction = "Flinch",
							Tsuranuku = true,
							Knockback = 4,
							Saigo = { Reaction = "Knockback", Knockback = 55, Futtobi = true },
						},
					},
				},
			},
			-- おえん（笈の糸・糸脈。#296）。通常は、笈から引き出した光る糸の 鞭打ち→打ち返し→絡め取り の 3 段。足元に糸の網を張って
			-- 締める糸罠（チャージ）を混ぜ、乱舞は広い糸の網（糸脈・千筋）。どの型も人物の動きの秒に合わせる（Tosoku）
			KariOen = {
				-- 1 段目（糸鞭）。右手の糸を右肩の後ろへ高く引き出し、右上から左下へ斜めに鞭打つ。前の細長い範囲（長さ 11・幅 6）なので、
				-- 正面から外れれば当たらない
				OenItomuchi = {
					Tosoku = true,
					Enshutsu = {
						Kind = "OenMuchi",
						Iro = { 236, 242, 255 },
						Iro2 = { 255, 220, 140 },
						Kazu = 1,
						Nobi = 0.1,
						Nokori = 0.18,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0,
					},
					Maai = 9,
					Weight = 5,
					YobiDosa = 0.45,
					Active = 0.1,
					Recovery = 0.25,
					Fumikomi = 1.5,
					Tsuibi = 20,
					Tsugi = "OenKaeshi",
					Hits = {
						{
							Shape = { Kind = "Box", Range = 11, Width = 6 },
							Power = 1,
							Reaction = "Flinch",
							Knockback = 6,
						},
					},
				},
				-- 2 段目（返し糸）。左の腰へ流れた糸を、手首を返して左下から右上へ打ち返す。続きだけで出す（Weight 0）
				OenKaeshi = {
					Tosoku = true,
					Enshutsu = {
						Kind = "OenKaeshi",
						Iro = { 236, 242, 255 },
						Iro2 = { 255, 220, 140 },
						Kazu = 1,
						Nobi = 0.1,
						Nokori = 0.18,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0,
					},
					Maai = 11,
					Weight = 0,
					YobiDosa = 0.35,
					Active = 0.1,
					Recovery = 0.3,
					Fumikomi = 1.5,
					Tsuibi = 20,
					Tsugi = "OenKarame",
					Hits = {
						{
							Shape = { Kind = "Box", Range = 11, Width = 7 },
							Power = 1.1,
							Reaction = "Flinch",
							Tsuranuku = true,
							Knockback = 8,
						},
					},
				},
				-- 3 段目（絡め取り）。糸を前へまっすぐ投げ、当たった相手を手前へ引き寄せて（のけぞり。負の Oshi = 引き寄せ。乱舞と同じ道）、
				-- 0.4 秒後に両手で手繰った糸を横へ打ち払って吹き飛ばす。少し離れた相手へも単独で出す（MaaiUchi より遠いとき）。
				-- 投げる糸は幅 4 の細い直線（長さ 18）なので、横へ歩いて避ける。引き寄せは操作キャラと下忍が 0.5 × 24 = 12 スタッド、
				-- 将が 0.25 × 24 = 6 スタッド（攻撃元の手前 4 で止まる）で、長さ 18 の端で当たっても締めの範囲（長さ 12）に入る。
				-- 判定が 2 つあるので踏み込まない（Fumikomi は判定の時刻ごとに踏む）。締めの箱は投げる糸の直線より幅が広いので、足元の
				-- 範囲を締めの判定まで残す（YochoNokoru）。振り抜いたままの後隙 0.9 秒の間に反撃できる
				OenKarame = {
					Tosoku = true,
					Enshutsu = {
						Kind = "OenKarame",
						Iro = { 236, 242, 255 },
						Iro2 = { 255, 220, 140 },
						Kazu = 3,
						Nobi = 0.12,
						Nokori = 0.22,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0.15,
					},
					Maai = 16,
					MaaiUchi = 6,
					Weight = 2,
					Machi = 12,
					YobiDosa = 0.7,
					Active = 0.5,
					Recovery = 0.9,
					Tsuibi = 25,
					YochoNokoru = true,
					Hits = {
						{
							Shape = { Kind = "Box", Range = 18, Width = 4 },
							Power = 0.5,
							Reaction = "Flinch",
							Oshi = -24,
							Tsuranuku = true,
							Knockback = 0,
						},
						{
							Shape = { Kind = "Box", Range = 12, Width = 6 },
							Delay = 0.4,
							Power = 1.2,
							Reaction = "Knockback",
							Knockback = 55,
							Futtobi = true,
						},
					},
				},
				-- チャージ（糸罠）。片膝をついて地面に右手をつき、足元から光る糸の網（半径 12 の円）を張る。予備動作 1.3 秒の間に網が外へ
				-- 張られていき、立ち上がりながら両手で引き絞ると網が締まって上の者を弾き飛ばす。網の外へ出れば当たらない。
				-- 引き絞った姿の後隙 1.1 秒が反撃の機会。10 秒に 1 回まで。敵のガードの反撃にも選ばれる
				OenItowana = {
					Tosoku = true,
					Charge = true,
					Enshutsu = {
						Kind = "OenWana",
						Iro = { 236, 242, 255 },
						Iro2 = { 255, 220, 140 },
						Kazu = 10,
						Nobi = 0.14,
						Nokori = 0.3,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0.25,
						Shime = 0.34,
					},
					Maai = 9,
					Weight = 3,
					Machi = 10,
					HajimeMachi = 4,
					YobiDosa = 1.3,
					Active = 0.1,
					Recovery = 1.1,
					Taeru = true,
					Hits = {
						{
							Shape = { Kind = "Ring", Inner = 0, Radius = 12, Height = 8 },
							Power = 1.5,
							Reaction = "Knockback",
							Knockback = 55,
							Futtobi = true,
						},
					},
				},
				-- 乱舞（糸脈・千筋。#251 の大技）。両手を広げて糸を地面へ走らせ、足元から光る糸が放射に伸びて広い円（半径 22）の網になる。
				-- 約 1.5 秒後に両手を握って引き絞ると網が締まって、円の中の相手を中心へ引き寄せて止め（のけぞり）、0.3 秒後に両腕を開いて
				-- 糸を弾けさせ、吹き飛ばす（無双の締めは吹き飛ばす決まり）。網が張り切る前に円の外へ出れば当たらない。
				-- 判定の形・予兆の秒・回数と間隔は #251 のまま（見た目 Enshutsu と音と Tosoku だけを足した）。
				-- 網の見た目は、2 回目（最後）の判定の瞬間まで半径いっぱいに張ったまま（引き絞る合図は糸の光と太さ）。最後の判定から
				-- ShimeMachi 秒おいて、弾けながら Shime 倍へ締まる（#306。2 回目も半径 22 で当たるので、網の外に見える所で当てない）
				OenIto = {
					Tosoku = true,
					Enshutsu = {
						Kind = "OenSensuji",
						Kasane = "OenArashi",
						Iro = { 236, 242, 255 },
						Iro2 = { 255, 220, 140 },
						Kazu = 14,
						Nobi = 0.16,
						Nokori = 0.3,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0.35,
						Shime = 0.34,
						ShimeMachi = 0.08,
					},
					Oto = {
						Furi = { Sound = "KinkyuKaihi", Volume = 0.25 },
						Saigo = { Sound = "ChargeKogeki", Volume = 0.5 },
					},
					Maai = 18,
					Weight = 1.5,
					Machi = 45,
					HajimeMachi = 30,
					YobiDosa = 1.5,
					Active = 0.4,
					Recovery = 1.6,
					Taeru = true,
					YochoNokoru = true,
					MusouHatsudo = true,
					Hits = {
						{
							Shape = { Kind = "Ring", Inner = 0, Radius = 22, Height = 8 },
							Delay = 0,
							Repeat = 2,
							Interval = 0.3,
							Power = 0.8,
							-- 1 回目は円の中心へ引き寄せる（押し戻しの向きを逆に。負の倍率 = 引き寄せ。Oshimodoshi.oshiOf）、締めで弾く
							-- （無双の決まり）。操作キャラと下忍は 0.5 × 16 = 8 スタッド、将は 0.25 × 16 = 4 スタッド寄る（仮。#251）
							Reaction = "Flinch",
							Oshi = -16,
							Tsuranuku = true,
							Knockback = 0,
							-- 噴き上がる板（Mitame の Funshutsu）は、円を埋める見た目（#552）に替えた
							Saigo = { Reaction = "Knockback", Knockback = 55, Futtobi = true },
						},
					},
				},
			},
			-- コンガ（#279・#297。伊賀3 の大手番 KariKogaBan2 の体と型。拳・影分身。甲賀のくのいちを指導するコーチで、ゴリラの体）。
			-- 通常は 剛拳 → 返し拳 → 叩き割り の 3 段（素手。重く大きく振る）。胸を叩いて吼えてから両の拳で地面を叩くチャージ（地響き）を
			-- 混ぜ、大技は影分身の突進。見た目は拳の衝撃と地割れ（明るい紫と紫紺、土の茶）
			KariKogaBan2 = {
				-- 1 段目（剛拳）。右の拳を耳の後ろまで大きく引いて踏み込み、真っすぐ打つ。前の箱 8×6 なので、正面から外れて避ける
				KongaGoken = {
					Tosoku = true,
					Enshutsu = {
						Kind = "KongaKenatsu",
						Iro = { 196, 140, 255 },
						Iro2 = { 84, 50, 150 },
						Kazu = 3,
						Nobi = 0.12,
						Nokori = 0.2,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0,
					},
					Oto = {
						Furi = { Sound = "ZanbatoSwing", Volume = 0.4 },
						Atari = { Sound = "ZanbatoHit", Volume = 0.45 },
					},
					Maai = 7,
					Weight = 5,
					YobiDosa = 0.45,
					Active = 0.1,
					Recovery = 0.25,
					Fumikomi = 2,
					Tsuibi = 20,
					Tsugi = "KongaKaeshi",
					Hits = {
						{
							Shape = { Kind = "Box", Range = 8, Width = 6 },
							Power = 1.1,
							Reaction = "Flinch",
							Knockback = 6,
						},
					},
				},
				-- 2 段目（返し拳）。打った体を返し、左の拳を外から横へ大きく振り抜く。続きだけで出す（Weight 0）。前の扇（半径 8・140 度）
				-- なので、横へ回っても当たる。後ろへ下がって避ける
				KongaKaeshi = {
					Tosoku = true,
					Enshutsu = {
						Kind = "KongaKenko",
						Iro = { 196, 140, 255 },
						Iro2 = { 84, 50, 150 },
						Kazu = 140,
						Nobi = 0.12,
						Nokori = 0.2,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0,
					},
					Oto = {
						Furi = { Sound = "ZanbatoSwing", Volume = 0.4 },
						Atari = { Sound = "ZanbatoHit", Volume = 0.45 },
					},
					Maai = 9,
					Weight = 0,
					YobiDosa = 0.35,
					Active = 0.1,
					Recovery = 0.3,
					Fumikomi = 1.5,
					Tsuibi = 20,
					Tsugi = "KongaTatakiwari",
					Hits = {
						{
							Shape = { Kind = "Sector", Radius = 8, Angle = 140 },
							Power = 1.1,
							Reaction = "Flinch",
							Tsuranuku = true,
							Knockback = 8,
						},
					},
				},
				-- 3 段目（叩き割り）。両の拳を頭の上で組んで伸び上がり、踏み込んで地面へ叩きつける。叩いた所から前へ地割れが走り、吹き飛ばす。
				-- 少し離れた相手へも単独で出す（MaaiUchi より遠いとき）。前の箱 11×6 なので、横へ歩いて避ける。拳を地面についたまま残る後隙
				-- 1 秒の間に反撃できる
				KongaTatakiwari = {
					Tosoku = true,
					Enshutsu = {
						Kind = "KongaJiware",
						Iro = { 206, 150, 255 },
						Iro2 = { 150, 96, 52 },
						Kazu = 3,
						Nobi = 0.16,
						Nokori = 0.45,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0.2,
					},
					Oto = {
						Furi = { Sound = "ZanbatoChargeKogeki", Volume = 0.5 },
						Atari = { Sound = "ZanbatoHit", Volume = 0.5 },
					},
					Maai = 11,
					MaaiUchi = 6,
					Weight = 2,
					YobiDosa = 0.7,
					Active = 0.1,
					Recovery = 1,
					Fumikomi = 2.5,
					Tsuibi = 25,
					Hits = {
						{
							Shape = { Kind = "Box", Range = 11, Width = 6 },
							Power = 1.7,
							Reaction = "Knockback",
							Knockback = 55,
							Futtobi = true,
						},
					},
				},
				-- チャージ（地響き）。胸を両の拳で交互に叩いて吼え、両の拳を頭の上へ掲げて溜めてから、足元の地面を叩く。衝撃の輪が足元から
				-- 外へ走り（Nami。0.4 秒で半径 14 の外周へ = 35 スタッド/秒）、届いた相手を 1 回だけ吹き飛ばす。予備動作 1.3 秒の間に
				-- 円の外へ出て避ける（胸を叩き始めたら離れる）。拳を地面についたまま残る後隙 1.1 秒が反撃の機会。10 秒に 1 回まで。
				-- 敵のガードの反撃にも選ぶ（このファイルの終わりで TekiGuard 節の Charge に入る）
				KongaJihibiki = {
					Tosoku = true,
					Charge = true,
					Enshutsu = {
						Kind = "KongaJihibiki",
						Iro = { 206, 150, 255 },
						Iro2 = { 150, 96, 52 },
						Kazu = 8,
						Nobi = 0.4,
						Nokori = 0.5,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0.3,
					},
					Oto = { Furi = { Sound = "ZanbatoChargeKogeki", Volume = 0.55 } },
					Maai = 10,
					Weight = 3,
					Machi = 10,
					HajimeMachi = 4,
					YobiDosa = 1.3,
					Active = 0.4,
					Recovery = 1.1,
					Taeru = true,
					YochoNokoru = true,
					Hits = {
						{
							Shape = { Kind = "Ring", Inner = 0, Radius = 14, Height = 8 },
							Power = 1.5,
							Reaction = "Knockback",
							Knockback = 55,
							Futtobi = true,
							Mitame = "Funshutsu",
							Nami = { Haba = 4 },
						},
					},
				},
				-- 乱舞（影分身・百烈突進。#279 の大技。形・予兆の秒・判定の回数と間隔は前のまま）。片方の拳を地面について低く構えて溜め、
				-- 前へ幅の広い帯（分身 3 体が並ぶ幅）が赤く光り、約 1.2 秒後に帯の上を突進する（判定 3 回で 1 回ごとに踏み込む）。帯の外（横）へ
				-- 出れば当たらない。溜めの間は体の両脇に影が湧き、突進の間（Active）だけ、体の左右に半透明の体の写しが 1 体ずつ並んで
				-- 付いてくる（Bunshin。#293。見た目だけで、帯の幅 9 の中に収まる）。締めの 1 回で吹き飛ばす。肩で息をする後隙 1.6 秒が反撃の機会
				KongaTosshin = {
					Tosoku = true,
					Enshutsu = {
						Kind = "KongaKagebunshin",
						Kasane = "KongaArashi",
						Iro = { 186, 128, 255 },
						Iro2 = { 70, 42, 128 },
						Kazu = 3,
						Nobi = 0.12,
						Nokori = 0.24,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0.35,
					},
					Oto = {
						Furi = { Sound = "KinkyuKaihi", Volume = 0.25 },
						Saigo = { Sound = "ChargeKogeki", Volume = 0.5 },
					},
					Maai = 20,
					Weight = 1.5,
					Machi = 45,
					HajimeMachi = 30,
					YobiDosa = 1.2,
					Active = 0.5,
					Recovery = 1.6,
					Fumikomi = 6,
					Taeru = true,
					YochoNokoru = true,
					MusouHatsudo = true,
					Bunshin = { Kazu = 2, Yoko = 3, Tomei = 0.6 },
					Hits = {
						{
							Shape = { Kind = "Box", Range = 26, Width = 9 },
							Delay = 0,
							Repeat = 3,
							Interval = 0.15,
							Power = 0.8,
							Reaction = "Flinch",
							Tsuranuku = true,
							Knockback = 4,
							Saigo = { Reaction = "Knockback", Knockback = 55, Futtobi = true },
						},
					},
				},
			},
			-- イズナ（#279・#298。伊賀3 の二丸番 KariKogaBan4 の体と型）。飯綱の法 = 管狐（竹筒に入る細長い小さな狐の使い魔）と狐火を
			-- 印と袖と掌で操る、武器を持たない術者。通常は 管狐噛み→二匹走り→狐火の 3 段で、近くは袖から飛び出す管狐、3 段目だけ
			-- 遠くへ狐火を投げる。自分の周りに狐火を巡らせて弾けさせるチャージを混ぜる。見た目は青白い光と白く細長い管狐
			-- （描き手は src/client/KataEgaku/Izuna.luau。妹の宇迦の橙・朱・金の火と色で分ける）
			KariKogaBan4 = {
				-- 1 段目。管狐噛み。左手で印を立て、右の袖を振りかぶって前へしならせると、袖から管狐が飛び出して前を噛む。
				-- 幅 5 の細長い箱なので、正面から外れれば当たらない
				IzunaKami = {
					Tosoku = true,
					Enshutsu = {
						Kind = "IzunaKami",
						Iro = { 235, 246, 255 },
						Iro2 = { 110, 180, 255 },
						Kazu = 1,
						Nobi = 0.12,
						Nokori = 0.2,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0,
					},
					Maai = 9,
					Weight = 5,
					YobiDosa = 0.45,
					Active = 0.1,
					Recovery = 0.35,
					Fumikomi = 1.5,
					Tsuibi = 20,
					Tsugi = "IzunaNihiki",
					Hits = {
						{
							Shape = { Kind = "Box", Range = 10, Width = 5 },
							Power = 1,
							Reaction = "Flinch",
							Knockback = 6,
						},
					},
				},
				-- 2 段目。二匹走り。両の袖を胸の前で交差させ、踏み込んで左右へ払って開くと、両の袖から管狐が 2 匹、左右へ弧を描いて走る。
				-- 前の扇（半径 10・130 度）なので、横か後ろへ出る。続きだけで出す（Weight 0）
				IzunaNihiki = {
					Tosoku = true,
					Enshutsu = {
						Kind = "IzunaNihiki",
						Iro = { 235, 246, 255 },
						Iro2 = { 110, 180, 255 },
						Kazu = 2,
						Nobi = 0.14,
						Nokori = 0.22,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0,
					},
					Maai = 10,
					Weight = 0,
					YobiDosa = 0.35,
					Active = 0.1,
					Recovery = 0.35,
					Fumikomi = 1.5,
					Tsuibi = 20,
					Tsugi = "IzunaKitsunebi",
					Hits = {
						{
							Shape = { Kind = "Sector", Radius = 10, Angle = 130 },
							Power = 1,
							Reaction = "Flinch",
							Tsuranuku = true,
							Knockback = 8,
						},
					},
				},
				-- 3 段目。狐火。右の掌に狐火を灯して頭の横へ掲げ、踏み込んで掌を押し出して投げる（飛ぶ物は狐火の光る玉。Mitame の
				-- Kitsunebi。#293）。狙う相手へ向いた直線（長さ 28・幅 4）を速さ 65 で飛び、当たれば吹き飛ばす。少し離れた相手へも
				-- 単独で出す（MaaiUchi より遠いとき）。掌に火が灯ってから投げるまで 0.7 秒あるので、直線の横へ歩いて避ける。
				-- 押し出した姿の残る後隙 0.9 秒の間に反撃できる。岩と道の障壁の壁に遮られる。
				-- 単独で出す間合いは狐白の振り下ろし・岩爺の喝と同じ 6〜12（#298 の PM判断 2026-12-05 07:09。前は 24 で、離れた相手へ
				-- 近づかずに狐火だけを続けて投げた。12 より遠い相手へは近づいてから 3 段・チャージ・狐火を選ぶ。直線の長さ 28 は変えない）
				IzunaKitsunebi = {
					Tosoku = true,
					Enshutsu = {
						Kind = "IzunaKitsunebi",
						Iro = { 200, 236, 255 },
						Iro2 = { 70, 150, 255 },
						Kazu = 1,
						Nobi = 0.16,
						Nokori = 0.24,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0,
					},
					Maai = 12,
					MaaiUchi = 6,
					Weight = 2,
					YobiDosa = 0.7,
					Active = 0.1,
					Recovery = 0.9,
					Tsuibi = 25,
					Saegirareru = true,
					Hits = {
						{
							Shape = { Kind = "Line", Length = 28, Width = 4, Speed = 65 },
							Power = 1.6,
							Reaction = "Knockback",
							Knockback = 55,
							Futtobi = true,
							Mitame = "Kitsunebi",
						},
					},
				},
				-- チャージ。飯綱・惑い火。両の掌で狐火をすくい、腕を広げてひと回り舞うと、体の周りを狐火 6 つが尾を引いてだんだん速く
				-- 外へ巡る。両腕を天へ掲げて止め、払い下ろすと狐火が外へ弾けて爆ぜる。予備動作 1.1 秒の間に、半径 11 の円の外へ出て
				-- 避ける。払った姿の残る後隙 1.1 秒が反撃の機会。10 秒に 1 回まで。敵のガードの反撃にも選ばれる
				IzunaMadoibi = {
					Tosoku = true,
					Charge = true,
					Enshutsu = {
						Kind = "IzunaMadoibi",
						Iro = { 200, 236, 255 },
						Iro2 = { 70, 150, 255 },
						Kazu = 6,
						Nobi = 0.2,
						Nokori = 0.3,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0.2,
					},
					Maai = 9,
					Weight = 3,
					Machi = 10,
					HajimeMachi = 4,
					YobiDosa = 1.1,
					Active = 0.1,
					Recovery = 1.1,
					Taeru = true,
					Hits = {
						{
							Shape = { Kind = "Sector", Radius = 11, Angle = 360 },
							Power = 1.5,
							Reaction = "Knockback",
							Knockback = 55,
							Futtobi = true,
						},
					},
				},
				-- 乱舞。飯綱の法・管狐乱舞。両手で印を結んで天を指すと、管狐 3 匹が頭上を輪になって回り、狙う相手へ向いた直線が
				-- 予兆で光る。約 1.2 秒後から、指で相手を指すたびに管狐 1 匹が狐火の玉になって 0.3 秒おきに 3 発、直線に沿って飛ぶ
				-- （飛ぶ物は狐火の光る玉。Mitame の Kitsunebi。#293）。当たるたびにのけぞり、最後の 1 発で吹き飛ばす。
				-- 直線の外（横）へ動けば当たらない。息を整える後隙 1.4 秒が反撃の機会。
				-- 近すぎる相手へ選ばない距離（MaaiUchi）は書かない（#298。前は 6 で、将が止まる距離 Config.Kata.Maai = 5 より
				-- 長く、近接で戦う間は 1 回も候補に入らなかった。ほかの人物の乱舞と同じ決まり = Kata.spec.luau）
				IzunaKudagitsune = {
					Tosoku = true,
					Enshutsu = {
						Kind = "IzunaKudagitsune",
						Kasane = "IzunaArashi",
						Iro = { 200, 236, 255 },
						Iro2 = { 70, 150, 255 },
						Kazu = 3,
						Nobi = 0.2,
						Nokori = 0.25,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0.25,
					},
					Oto = {
						Furi = { Sound = "KinkyuKaihi", Volume = 0.25 },
						Saigo = { Sound = "ChargeKogeki", Volume = 0.5 },
					},
					Maai = 30,
					Weight = 1.5,
					Machi = 45,
					HajimeMachi = 30,
					YobiDosa = 1.2,
					Active = 0.9,
					Recovery = 1.4,
					Tsuibi = 30,
					Taeru = true,
					YochoNokoru = true,
					MusouHatsudo = true,
					Saegirareru = true,
					Hits = {
						{
							Shape = { Kind = "Line", Length = 36, Width = 4, Speed = 70 },
							Delay = 0,
							Repeat = 3,
							Interval = 0.3,
							Power = 0.8,
							Reaction = "Flinch",
							Tsuranuku = true,
							Knockback = 4,
							Mitame = "Kitsunebi",
							Saigo = { Reaction = "Knockback", Knockback = 55, Futtobi = true },
						},
					},
				},
			},
			-- イチヤ（#412。伊賀4 の中の柵を守る雑賀の伝令。忍術は忍びいろは、武器は筆。NINJAMCP #025「筆で綴る虹色の文字が空を
			-- 舞い、離れた場所へメッセージを届ける」）。通常は 筆払い → 撥ね筆 → 一筆書き の 3 段。チャージは大筆で地を走る太い
			-- 一文字、忍術の忍びいろは（IchiyaIroha）は空に書いた虹色の字が光ってから相手へ飛ぶ弾（Tobidogu 節の Sogeki の
			-- Iroha の行を、孫市の狙撃と同じ口で読む。字の見た目は行の Moji）。大技は周りを七色の字で埋めるいろは歌。
			-- 人物の動き（Ugoki。UgokiIchiya.luau。#463）は型 ID と同じ名前で、秒は動きに合わせて攻撃の速さで割らない（Tosoku。
			-- 忍びいろはは前から行の秒で割らない）。当たりの形・威力・秒は開発の仮の値。
			-- 見た目（Enshutsu。#486）は、筆で宙に書く字の画（字 Ji の画を IroNami の七色で。形は MojiKaku.luau の表、置き場所は
			-- IchiyaEnshutsu.luau、描くのは src/client/KataEgaku/Ichiya.luau）。通常の画は筆の絵の帯、チャージは字の奥の墨の飛沫（#649）。
			-- Iro は墨（筆の下敷き・切れ端・飛沫。乱舞は散る粒）、Iro2 は乱舞のきらめき、Kazu は墨の切れ端の枚数（乱舞は粒の数）、
			-- Nobi は画を書く秒（3 段目は走る字の着くまで）、Nokori は薄れる秒。判定・威力・秒・動きは変えていない
			KariIchiya = {
				-- 1 段目（筆払い）。筆を振りかぶって、踏み込んで前へ払う。前の箱 8×6 なので、正面から外れて避ける
				IchiyaHarai = {
					Tosoku = true,
					Enshutsu = {
						Kind = "IchiyaHarai",
						Iro = { 30, 24, 36 },
						Iro2 = { 255, 245, 220 },
						Kazu = 4,
						Nobi = 0.08,
						Nokori = 0.35,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0,
						Ji = { "力" },
						IroNami = MOJI_NIJI,
					},
					Maai = 8,
					Weight = 5,
					YobiDosa = 0.4,
					Active = 0.1,
					Recovery = 0.25,
					Fumikomi = 1.5,
					Tsuibi = 20,
					Tsugi = "IchiyaHane",
					Hits = {
						{
							Shape = { Kind = "Box", Range = 8, Width = 6 },
							Power = 1,
							Reaction = "Flinch",
							Knockback = 6,
						},
					},
				},
				-- 2 段目（撥ね筆）。筆を返して右から左へ撥ね、墨を扇に飛ばす。前の扇（半径 10・100 度）なので、背後へ回って避ける。
				-- 続きだけで出す
				IchiyaHane = {
					Tosoku = true,
					Enshutsu = {
						Kind = "IchiyaHane",
						Iro = { 30, 24, 36 },
						Iro2 = { 255, 245, 220 },
						Kazu = 4,
						Nobi = 0.08,
						Nokori = 0.35,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0,
						Ji = { "力" },
						IroNami = MOJI_NIJI,
					},
					Maai = 10,
					Weight = 0,
					YobiDosa = 0.35,
					Active = 0.1,
					Recovery = 0.3,
					Fumikomi = 1,
					Tsuibi = 20,
					Tsugi = "IchiyaHitofude",
					Hits = {
						{
							Shape = { Kind = "Sector", Radius = 10, Angle = 100 },
							Power = 1.1,
							Reaction = "Flinch",
							Tsuranuku = true,
							Knockback = 8,
						},
					},
				},
				-- 3 段目（一筆書き）。筆を大きく引いて、前へ墨の一筆（直線 長さ 18・幅 4）を走らせて吹き飛ばす。予兆の 0.6 秒で
				-- 線の横へ出る。後隙 0.9 秒が反撃の機会
				IchiyaHitofude = {
					Tosoku = true,
					Enshutsu = {
						Kind = "IchiyaHitofude",
						Iro = { 30, 24, 36 },
						Iro2 = { 255, 245, 220 },
						Kazu = 4,
						Nobi = 0.13,
						Nokori = 0.35,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0,
						Ji = { "力" },
						IroNami = MOJI_NIJI,
					},
					Maai = 14,
					Weight = 0,
					YobiDosa = 0.6,
					Active = 0.1,
					Recovery = 0.9,
					Tsuibi = 20,
					Saegirareru = true,
					Hits = {
						{
							Shape = { Kind = "Line", Length = 18, Width = 4, Speed = 120 },
							Power = 1.2,
							Reaction = "Knockback",
							Knockback = 55,
							Futtobi = true,
						},
					},
				},
				-- チャージ（大筆の一文字）。前の宙へ漢字一字（判定の Ji の「伝」）を素早く書き、筆を頭上に構えて墨を溜め（予兆の直線
				-- 長さ 28・幅 7 が 1.2 秒）、書いた字を直線に沿って飛ばして吹き飛ばす（判定の Mitame の Moji。#487）。耐える。直線の横へ出て避け、後隙 1.1 秒に反撃する。10 秒に 1 回まで。敵のガードの反撃にも
				-- 選ばれる
				IchiyaOmoji = {
					Tosoku = true,
					Enshutsu = {
						Kind = "IchiyaOmoji",
						Iro = { 30, 24, 36 },
						Iro2 = { 255, 245, 220 },
						Kazu = 6,
						Nobi = 0.1,
						Nokori = 0.3,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0.2,
						IroNami = MOJI_NIJI,
					},
					Charge = true,
					Maai = 16,
					Weight = 3,
					Machi = 10,
					HajimeMachi = 4,
					YobiDosa = 1.2,
					Active = 0.1,
					Recovery = 1.1,
					Tsuibi = 25,
					Taeru = true,
					Saegirareru = true,
					Hits = {
						{
							Shape = { Kind = "Line", Length = 28, Width = 7, Speed = 140 },
							Power = 1.5,
							Reaction = "Knockback",
							Knockback = 55,
							Futtobi = true,
							Mitame = "Moji",
							Ji = "伝",
						},
					},
				},
				-- 忍びいろは（イチヤの忍術。#412 の PM判断 2026-12-10 08:34）。筆で空に虹色の字を書き（予備動作の間、イチヤの頭の
				-- 上で字が 1 画ずつ光る）、書き終えた字が相手へ飛ぶ。弾は孫市の狙撃と同じ口（Tobidogu 節の Sogeki の Iroha の行。
				-- 型の欄 Sogeki。帯・撃ち方は TobidoguService）。予備動作の間、イチヤから相手まで帯を出し、帯は相手を追って、
				-- 飛ぶ前の行の Kotei 秒は止まる。飛ぶ時に帯の中の、イチヤにいちばん近いプレイヤーが受ける（ガードで防げる）。
				-- 予備動作の秒は行の Nerai（このファイルの終わりで写す）で、攻撃の速さで割らない。離れた相手にだけ出す（MaaiUchi
				-- より遠いとき）。書いている間にのけぞらせれば飛ばない（耐えない型）。竹束・土塁・花吹雪の陰でも当たらない
				IchiyaIroha = {
					Tosoku = true,
					Sogeki = "Iroha",
					Maai = 34,
					MaaiUchi = 12,
					Weight = 2,
					Machi = 12,
					HajimeMachi = 5,
					YobiDosa = 0,
					Active = 0.1,
					Recovery = 0.8,
					Hits = {},
				},
				-- 乱舞（いろは歌）。筆を天へ掲げて溜め（予兆の円 半径 18 が 2 秒）、回りながら七色の字を周りへ書き散らして 0.3 秒
				-- おきに 6 回当て、最後の一筆で吹き飛ばす（無双の締めは吹き飛ばす決まり）。予兆の 2 秒のうちに円の外へ出る。
				-- 判定の終わりまで無敵。書き終えた後隙 2 秒が反撃の機会。見た目は、いろは歌の字の竜巻が円いっぱいに
				-- 巻き上がる（#549）のと、当たりごとに書く七色の「い」「ろ」「は」と、締めの前の大きな字と地面の輪（#470）
				IchiyaRanbu = {
					Tosoku = true,
					Enshutsu = {
						Kind = "IchiyaRanbu",
						Iro = { 30, 24, 36 },
						Iro2 = { 255, 245, 220 },
						Kazu = 8,
						Nobi = 0.12,
						Nokori = 0.4,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0.3,
						Ji = { "い", "ろ", "は" },
						IroNami = MOJI_NIJI,
					},
					Oto = {
						Furi = { Sound = "KinkyuKaihi", Volume = 0.25 },
						Saigo = { Sound = "ChargeKogeki", Volume = 0.5 },
					},
					Maai = 16,
					Weight = 1.5,
					Machi = 45,
					HajimeMachi = 30,
					YobiDosa = 2,
					Active = 1.8,
					Recovery = 2,
					Taeru = true,
					YochoNokoru = true,
					MusouHatsudo = true,
					Hits = {
						{
							Shape = { Kind = "Ring", Inner = 0, Radius = 18, Height = 8 },
							Delay = 0,
							Repeat = 6,
							Interval = 0.3,
							Power = 0.7,
							Reaction = "Flinch",
							Tsuranuku = true,
							Knockback = 4,
							Saigo = { Reaction = "Knockback", Knockback = 55, Futtobi = true },
						},
					},
				},
			},
			-- 瀬織（#414。伊賀4 の西の火薬蔵を守る雑賀の呪い師。忍術は丑の刻参り、武器は木槌。パートナーの「ミタマ」を伴う。
			-- NINJAMCP #032）。通常は 木槌打ち → 横薙ぎ → 杭打ち の 3 段。チャージは大きく振りかぶった祓え打ち、忍術の呪いの釘
			-- （SeoriKugi）は藁人形に釘を打ち、周りの円の中でまともに受けたプレイヤーの足を鈍らせる（段 4 の呪いの釘の罠と同じ
			-- Wana 節の Noroi の Kugi の行を、判定の欄 Noroi で読み、同じ WanaService の口で掛ける）。大技は丑三つの乱れ打ち。
			-- ミタマ（瀬織の横に浮かぶ霊）は乱舞の見た目だけに出す（描くのは #408 の体と一緒）。人物の動き（Ugoki。UgokiSeori.luau。
			-- #463）は型 ID と同じ名前で、秒は動きに合わせて攻撃の速さで割らない（Tosoku）。当たりの形・威力・秒は開発の仮の値。
			-- 見た目（Enshutsu。#471・#649）は、呪符と濃い紫の墨。木槌打ち・杭打ち・祓え打ちは打った所の墨の飛沫と、箱・円の内の地面に
			-- 突き立つ札（祓え打ちは溜めの間に頭上で扇を開き、箱の先まで順に刺さる）、横薙ぎは扇の内を走る太い筆の弧。この 4 つの
			-- Iro は上の墨、Iro2 は下に敷く濃い墨、Kazu は札の枚数（横薙ぎは使わない）、Nobi は最後の札が刺さるまで（横薙ぎは
			-- 弧が走りきるまで）、Nokori はそれから消えるまで。呪いの釘は胸の前で釘を打つ火花と、当たりで輪の内へ飛ぶ釘
			-- （Iro が釘の色。呪いの紫は WanaService のまま）、乱舞は輪の内へ打ち込まれる釘（Iro2 が釘の色）と締めの衝撃の輪。
			-- 呪いの釘の Kazu は飛ぶ釘の数、乱舞は土煙の粒の数。描き手は src/client/KataEgaku/Seori.luau、形の計算は
			-- SeoriEnshutsu.luau。判定・威力・秒・動きは変えていない
			KariSeori = {
				-- 1 段目（木槌打ち）。木槌を振りかぶって、踏み込んで前へ打ち下ろす。前の箱 7×6 なので、正面から外れて避ける
				SeoriUchi = {
					Tosoku = true,
					Enshutsu = {
						Kind = "SeoriUchi",
						Iro = { 112, 44, 172 },
						Iro2 = { 26, 8, 44 },
						Kazu = 3,
						Nobi = 0.12,
						Nokori = 0.36,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0.1,
					},
					Maai = 7,
					Weight = 5,
					YobiDosa = 0.45,
					Active = 0.1,
					Recovery = 0.25,
					Fumikomi = 1.5,
					Tsuibi = 20,
					Tsugi = "SeoriNagi",
					Hits = {
						{
							Shape = { Kind = "Box", Range = 7, Width = 6 },
							Power = 1.1,
							Reaction = "Flinch",
							Knockback = 6,
						},
					},
				},
				-- 2 段目（横薙ぎ）。木槌を返して左から右へ薙ぐ。前の扇（半径 9・140 度）なので、背後へ回って避ける。続きだけで出す
				SeoriNagi = {
					Tosoku = true,
					Enshutsu = {
						Kind = "SeoriNagi",
						Iro = { 112, 44, 172 },
						Iro2 = { 26, 8, 44 },
						Kazu = 1,
						Nobi = 0.1,
						Nokori = 0.28,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0,
					},
					Maai = 9,
					Weight = 0,
					YobiDosa = 0.35,
					Active = 0.1,
					Recovery = 0.3,
					Fumikomi = 1,
					Tsuibi = 20,
					Tsugi = "SeoriKuiuchi",
					Hits = {
						{
							Shape = { Kind = "Sector", Radius = 9, Angle = 140 },
							Power = 1.1,
							Reaction = "Flinch",
							Tsuranuku = true,
							Knockback = 8,
						},
					},
				},
				-- 3 段目（杭打ち）。木槌を両手で頭上へ上げ、足元の地面を打って、足元の円（半径 8）で吹き飛ばす。予兆の 0.6 秒で
				-- 円の外へ下がる。後隙 0.9 秒が反撃の機会
				SeoriKuiuchi = {
					Tosoku = true,
					Enshutsu = {
						Kind = "SeoriKuiuchi",
						Iro = { 112, 44, 172 },
						Iro2 = { 26, 8, 44 },
						Kazu = 4,
						Nobi = 0.15,
						Nokori = 0.6,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0.2,
					},
					Maai = 8,
					Weight = 0,
					YobiDosa = 0.6,
					Active = 0.1,
					Recovery = 0.9,
					Hits = {
						{
							Shape = { Kind = "Ring", Inner = 0, Radius = 8, Height = 8 },
							Power = 1.2,
							Reaction = "Knockback",
							Knockback = 55,
							Futtobi = true,
						},
					},
				},
				-- チャージ（祓え打ち）。木槌を背まで振りかぶって溜め（予兆の箱 前へ 14・幅 8 が 1.2 秒）、踏み込んで叩きつけて
				-- 吹き飛ばす。耐える。箱の横へ出て避け、後隙 1.1 秒に反撃する。10 秒に 1 回まで。敵のガードの反撃にも選ばれる
				SeoriHarae = {
					Tosoku = true,
					Enshutsu = {
						Kind = "SeoriHarae",
						Iro = { 112, 44, 172 },
						Iro2 = { 26, 8, 44 },
						Kazu = 8,
						Nobi = 0.14,
						Nokori = 0.78,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0.25,
					},
					Charge = true,
					Maai = 12,
					Weight = 3,
					Machi = 10,
					HajimeMachi = 4,
					YobiDosa = 1.2,
					Active = 0.1,
					Recovery = 1.1,
					Fumikomi = 2,
					Tsuibi = 25,
					Taeru = true,
					Hits = {
						{
							Shape = { Kind = "Box", Range = 14, Width = 8 },
							Power = 1.5,
							Reaction = "Knockback",
							Knockback = 55,
							Futtobi = true,
						},
					},
				},
				-- 呪いの釘（瀬織の忍術、丑の刻参り。#414 の PM判断 2026-12-10 08:34）。藁人形を胸の前に掲げ、木槌で釘を 3 度打つ
				-- （予備動作 1.5 秒。足元の円 半径 11 が出る）。円の中でまともに受けたプレイヤー（ガード・回避の無敵では掛からない）
				-- は、段 4 の呪いの釘の罠と同じ呪い（Wana 節の Noroi の Kugi の行。歩く速さが半分・12 秒）を受ける（判定の欄 Noroi。
				-- 掛けるのは WanaService.kataNoroi）。当たりは軽いのけぞり。耐えない型なので、打っている間に攻撃してのけぞらせれば
				-- 呪いは出ない。円の外へ出るか、ガードで避ける
				SeoriKugi = {
					Tosoku = true,
					Enshutsu = {
						Kind = "SeoriKugi",
						Iro = { 225, 230, 240 },
						Iro2 = { 200, 185, 160 },
						Kazu = 8,
						Nobi = 0.15,
						Nokori = 0.35,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0,
					},
					Maai = 10,
					Weight = 2,
					Machi = 14,
					HajimeMachi = 5,
					YobiDosa = 1.5,
					Active = 0.1,
					Recovery = 1,
					Hits = {
						{
							Shape = { Kind = "Ring", Inner = 0, Radius = 11, Height = 8 },
							Power = 0.6,
							Reaction = "Flinch",
							Knockback = 4,
							Noroi = "Kugi",
						},
					},
				},
				-- 乱舞（丑三つの乱れ打ち）。木槌を天へ掲げて溜め（予兆の円 半径 18 が 2 秒）、回りながら周りの地面へ釘を打ち込んで
				-- 0.3 秒おきに 6 回当て、最後の大槌で吹き飛ばす（無双の締めは吹き飛ばす決まり）。予兆の 2 秒のうちに円の外へ出る。
				-- 判定の終わりまで無敵。打ち終えた後隙 2 秒が反撃の機会。ミタマはこの乱舞の見た目だけに出す（まだ描いていない。#408 の体と一緒に）。
				-- 見た目（#549）は、頭上に並んだ大釘が上から次々と打ち込まれて円を埋め、締めで頭まで叩き込まれる
				SeoriRanbu = {
					Tosoku = true,
					Enshutsu = {
						Kind = "SeoriRanbu",
						Iro = { 255, 236, 200 },
						Iro2 = { 225, 230, 240 },
						Kazu = 8,
						Nobi = 0.12,
						Nokori = 0.15,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0.3,
					},
					Oto = {
						Furi = { Sound = "ZanbatoHit", Volume = 0.3 },
						Saigo = { Sound = "ChargeKogeki", Volume = 0.5 },
					},
					Maai = 16,
					Weight = 1.5,
					Machi = 45,
					HajimeMachi = 30,
					YobiDosa = 2,
					Active = 1.8,
					Recovery = 2,
					Taeru = true,
					YochoNokoru = true,
					MusouHatsudo = true,
					Hits = {
						{
							Shape = { Kind = "Ring", Inner = 0, Radius = 18, Height = 8 },
							Delay = 0,
							Repeat = 6,
							Interval = 0.3,
							Power = 0.7,
							Reaction = "Flinch",
							Tsuranuku = true,
							Knockback = 4,
							Saigo = { Reaction = "Knockback", Knockback = 55, Futtobi = true },
						},
					},
				},
			},
			-- ゴコウ（#591。甲賀1 の西の陣の将。根の国の百足の忍。NINJAMCP #040）。両手の小刀で手数を出す、ノリノリの悪ガキ。
			-- 通常は 右左の二連 → 独楽 → 飛びかかり の 3 段で、1・2 段目は 1 段で 2 度当てる。チャージの百足走りは地面すれすれを走り抜けて
			-- 5 度斬る。乱舞の千本百足は、刃の脚を持つ百足を体の左右の地面へ走らせる。人物の動き（UgokiGoko.luau）は型 ID と同じ名前で、
			-- 秒は動きに合わせて攻撃の速さで割らない（Tosoku）。見た目の描き手は src/client/KataEgaku/Goko.luau、置き場所の計算は
			-- GokoEnshutsu.luau。当たりの形・威力・秒は開発の仮の値（本人が遊んで直す）
			KariGoko = {
				-- 1 段目（右左の二連）。左足を踏み込んで右の刃、右足を踏み込んで左の刃。前の箱 8×7 なので、正面から外れて避ける
				GokoKiri = {
					Tosoku = true,
					Enshutsu = {
						Kind = "GokoKiri",
						Iro = { 255, 222, 130 },
						Iro2 = { 255, 112, 20 },
						Kazu = 2,
						Nobi = 0.08,
						Nokori = 0.18,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0,
					},
					Maai = 8,
					Weight = 5,
					YobiDosa = 0.35,
					Active = 0.2,
					Recovery = 0.2,
					Fumikomi = 0.8,
					Tsuibi = 20,
					Tsugi = "GokoKoma",
					Hits = {
						{
							Shape = { Kind = "Box", Range = 8, Width = 7 },
							Delay = 0,
							Repeat = 2,
							Interval = 0.12,
							Power = 0.55,
							Reaction = "Flinch",
							Knockback = 4,
						},
					},
				},
				-- 2 段目（独楽）。跳ねてひと回りし、右の刃、左の刃の順に周りを薙ぐ。足元の円（半径 7）なので、背後へ回っても当たる。
				-- 離れるかガードで避ける。続きだけで出す
				GokoKoma = {
					Tosoku = true,
					Enshutsu = {
						Kind = "GokoKoma",
						Iro = { 255, 222, 130 },
						Iro2 = { 255, 112, 20 },
						Kazu = 2,
						Nobi = 0.12,
						Nokori = 0.18,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0,
					},
					Maai = 9,
					Weight = 0,
					YobiDosa = 0.3,
					Active = 0.2,
					Recovery = 0.3,
					Tsugi = "GokoTobi",
					Hits = {
						{
							Shape = { Kind = "Ring", Inner = 0, Radius = 7, Height = 8 },
							Delay = 0,
							Repeat = 2,
							Interval = 0.12,
							Power = 0.5,
							Reaction = "Flinch",
							Tsuranuku = true,
							Knockback = 5,
						},
					},
				},
				-- 3 段目（飛びかかり）。高く跳んで前へ 3 スタッド飛びかかり、両の刃を交差させて叩き落とす。前の箱 7×7。跳んだのを見て横へ
				-- 出る。着地の後に胸を反らして笑う後隙 0.9 秒が反撃の機会
				GokoTobi = {
					Tosoku = true,
					Enshutsu = {
						Kind = "GokoTobi",
						Iro = { 255, 222, 130 },
						Iro2 = { 255, 112, 20 },
						Kazu = 2,
						Nobi = 0.1,
						Nokori = 0.3,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0.2,
					},
					Maai = 11,
					Weight = 0,
					YobiDosa = 0.5,
					Active = 0.1,
					Recovery = 0.9,
					Fumikomi = 3,
					Tsuibi = 20,
					Hits = {
						{
							Shape = { Kind = "Box", Range = 7, Width = 7 },
							Power = 1.2,
							Reaction = "Knockback",
							Knockback = 55,
							Futtobi = true,
						},
					},
				},
				-- チャージ（百足走り）。ひと跳ねして地面へ伏せ、体をくねらせて溜め（予兆の細長い箱が 1.1 秒）、伏せたまま 1 度の当たりごとに
				-- 3 スタッド走り抜けて左右の刃で 5 度斬り、締めで吹き飛ばす。予兆の箱は走り抜けた先まで伸びる（踏み込みは相手の体の手前で
				-- 止まる共通の決まりのまま）。耐える。箱の横へ出て避け、後隙 1.1 秒に反撃する。10 秒に 1 回まで。敵のガードの反撃にも選ばれる
				GokoMukade = {
					Tosoku = true,
					Enshutsu = {
						Kind = "GokoMukade",
						Iro = { 255, 222, 130 },
						Iro2 = { 255, 112, 20 },
						Kazu = 5,
						Nobi = 0.08,
						Nokori = 0.2,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0.25,
					},
					Charge = true,
					Maai = 16,
					Weight = 3,
					Machi = 10,
					HajimeMachi = 4,
					YobiDosa = 1.1,
					Active = 0.6,
					Recovery = 1.1,
					Fumikomi = 3,
					Tsuibi = 25,
					Taeru = true,
					YochoNokoru = true,
					Hits = {
						{
							Shape = { Kind = "Box", Range = 8, Width = 6.5 },
							Delay = 0,
							Repeat = 5,
							Interval = 0.12,
							Power = 0.4,
							Reaction = "Flinch",
							Tsuranuku = true,
							Knockback = 3,
							Saigo = { Reaction = "Knockback", Knockback = 55, Futtobi = true },
						},
					},
				},
				-- 乱舞（千本百足）。両腕を開いて笑い、頭の上で両の刃を擦り合わせて溜め（予兆の円 半径 18 が 2 秒）、跳んで足元へ突き立てると、
				-- 刃の脚の百足が体の左右の地面を走る。0.3 秒おきに 6 回当て、締めで全部の刃が立ち上がって吹き飛ばす（無双の締めは吹き飛ばす
				-- 決まり）。予兆の 2 秒のうちに円の外へ出る。判定の終わりまで無敵。笑い終えるまでの後隙 2 秒が反撃の機会
				GokoRanbu = {
					Tosoku = true,
					Enshutsu = {
						Kind = "GokoRanbu",
						Iro = { 255, 222, 130 },
						Iro2 = { 255, 112, 20 },
						Kazu = 10,
						Nobi = 0.12,
						Nokori = 0.2,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0.35,
					},
					Oto = {
						Furi = { Sound = "KinkyuKaihi", Volume = 0.3 },
						Saigo = { Sound = "ChargeKogeki", Volume = 0.5 },
					},
					Maai = 16,
					Weight = 1.5,
					Machi = 45,
					HajimeMachi = 30,
					YobiDosa = 2,
					Active = 1.8,
					Recovery = 2,
					Taeru = true,
					YochoNokoru = true,
					MusouHatsudo = true,
					Hits = {
						{
							Shape = { Kind = "Ring", Inner = 0, Radius = 18, Height = 8 },
							Delay = 0,
							Repeat = 6,
							Interval = 0.3,
							Power = 0.7,
							Reaction = "Flinch",
							Tsuranuku = true,
							Knockback = 4,
							Saigo = { Reaction = "Knockback", Knockback = 55, Futtobi = true },
						},
					},
				},
			},
			-- シンラ（#662。甲賀2 の橋を爆破する将。根の国の発明家）。本人は指図するだけで、攻撃は全部、肩に浮いている鬼兜がする（本人
			-- 2026-12-27「シンラは理系のひ弱キャラなので、自分は何もやらず、全部をカブトで攻撃した方がいいんじゃないかなあ？」）。だから
			-- どの型も踏み込まない（Fumikomi なし）。通常は 頭突き → 角の薙ぎ → 落とし の 3 段。チャージは、鬼兜が火薬を運んで置き、点火して
			-- 自分も吹き飛ぶ。乱舞は、鬼兜が火を噴きながら前の弧の 5 か所へ体当たりし、最後は大きくなって真ん中へ落ちる。
			-- 鬼兜が出払っている間は本人ががら空きになる: 落とし・火薬・乱舞の当たりは体の前へずらした円（判定の Mae）で、背中の側と横へ
			-- 抜ければ当たらず、後隙の終わりは鬼兜が肩へ戻る秒に合わせてある。宇迦・於兎・岩爺を守る場面に出るので、ゴコウより狭く、軽い。
			-- 本人の動き（UgokiShinra.luau）は型 ID と同じ名前、鬼兜の動きは ShinraEnshutsu.luau の秒ごとの表で、どちらもこの秒に合わせて
			-- あるので攻撃の速さで割らない（Tosoku）。見た目の描き手は src/client/KataEgaku/Shinra.luau。当たりの形・威力・秒は開発の仮の
			-- 値（本人が遊んで直す）
			KariShinra = {
				-- 1 段目（頭突き）。「行け」と指をさすと、鬼兜が少し下がってからまっすぐ飛ぶ。前の箱 9×4 と細長いので、横へ一歩で避けられる
				ShinraZutsuki = {
					Tosoku = true,
					Enshutsu = {
						Kind = "ShinraZutsuki",
						Iro = { 232, 44, 24 },
						Iro2 = { 52, 8, 10 },
						Kazu = 1,
						Nobi = 0.05,
						Nokori = 0.2,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0,
					},
					Maai = 8,
					Weight = 5,
					YobiDosa = 0.45,
					Active = 0.1,
					Recovery = 0.25,
					Tsuibi = 20,
					Tsugi = "ShinraNagi",
					Hits = {
						{
							Shape = { Kind = "Box", Range = 9, Width = 4 },
							Power = 0.75,
							Reaction = "Flinch",
							Knockback = 4,
						},
					},
				},
				-- 2 段目（角の薙ぎ）。手で払うと、鬼兜が横倒しになって右の後ろから左へ、角で薙ぐ。前の扇（半径 8・140 度）なので、後ろへ回るか
				-- 離れて避ける。続きだけで出す
				ShinraNagi = {
					Tosoku = true,
					Enshutsu = {
						Kind = "ShinraNagi",
						Iro = { 232, 44, 24 },
						Iro2 = { 52, 8, 10 },
						Kazu = 1,
						Nobi = 0.07,
						Nokori = 0.22,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0,
					},
					Maai = 9,
					Weight = 0,
					YobiDosa = 0.4,
					Active = 0.1,
					Recovery = 0.3,
					Tsuibi = 20,
					Tsugi = "ShinraOtoshi",
					Hits = {
						{
							Shape = { Kind = "Sector", Radius = 8, Angle = 140 },
							Power = 0.8,
							Reaction = "Flinch",
							Tsuranuku = true,
							Knockback = 5,
						},
					},
				},
				-- 3 段目（落とし）。指を上から下へ振ると、鬼兜が高く上がり、逆さになって前の地面へ角から落ちる。前 6.5 の円（半径 4.5）。上がったら
				-- 円から出る。角が刺さって抜けない後隙 1 秒が反撃の機会
				ShinraOtoshi = {
					Tosoku = true,
					Enshutsu = {
						Kind = "ShinraOtoshi",
						Iro = { 232, 44, 24 },
						Iro2 = { 52, 8, 10 },
						Kazu = 6,
						Nobi = 0.1,
						Nokori = 0.35,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0.18,
					},
					Maai = 10,
					Weight = 0,
					YobiDosa = 0.6,
					Active = 0.1,
					Recovery = 1,
					Tsuibi = 20,
					Hits = {
						{
							Shape = { Kind = "Ring", Inner = 0, Radius = 4.5, Height = 8 },
							Mae = 6.5,
							Power = 1.2,
							Reaction = "Knockback",
							Knockback = 55,
							Futtobi = true,
						},
					},
				},
				-- チャージ（置き火薬）。鬼兜が火薬を前 8 スタッドへ運んで置き、頭の炎で点火し、逃げ遅れて自分も吹き飛ぶ。本人は知らん顔で
				-- ヘッドホンに手を当てている。予兆の円（半径 5）が 1.8 秒出るので、円から出て避ける。置いた火薬と円がずれないように、向き直りは
				-- 付けない（Tsuibi なし）。耐える。12 秒に 1 回まで。敵のガードの反撃にも選ばれる
				ShinraKayaku = {
					Tosoku = true,
					Enshutsu = {
						Kind = "ShinraKayaku",
						Iro = { 232, 44, 24 },
						Iro2 = { 52, 8, 10 },
						Kazu = 1,
						Nobi = 0.1,
						Nokori = 0.6,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0.35,
					},
					Charge = true,
					Maai = 13,
					Weight = 3,
					Machi = 12,
					HajimeMachi = 6,
					YobiDosa = 1.8,
					Active = 0.1,
					Recovery = 1,
					Taeru = true,
					YochoNokoru = true,
					Hits = {
						{
							Shape = { Kind = "Ring", Inner = 0, Radius = 5, Height = 8 },
							Mae = 8,
							Power = 1.4,
							Reaction = "Knockback",
							Knockback = 55,
							Futtobi = true,
						},
					},
				},
				-- 乱舞（指揮）。指揮者のように手を振ると、鬼兜が火を噴きながら、前の弧（半径 8）の 5 か所へ左から右へ跳ねて体当たりする（2.0 秒
				-- から、間がだんだん詰まる）。0.84 秒おいて、見上げるほど大きくなった鬼兜が真ん中へ落ち、吹き飛ばす（無双の締めは吹き飛ばす
				-- 決まり）。本人は大きすぎると気づいて頭を抱える。予兆の 2 秒のうちに前の円の外へ出る。後ろと横には当たらない。判定の終わり
				-- まで無敵。後隙 1.7 秒が反撃の機会
				ShinraRanbu = {
					Tosoku = true,
					Enshutsu = {
						Kind = "ShinraRanbu",
						Iro = { 232, 44, 24 },
						Iro2 = { 52, 8, 10 },
						Kazu = 6,
						Nobi = 0.14,
						Nokori = 0.6,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0.45,
					},
					Oto = {
						Furi = { Sound = "ZanbatoHit", Volume = 0.35 },
						Saigo = { Sound = "ChargeKogeki", Volume = 0.6 },
					},
					Maai = 14,
					Weight = 1.5,
					Machi = 45,
					HajimeMachi = 25,
					YobiDosa = 2,
					Active = 1.9,
					Recovery = 1.7,
					Taeru = true,
					YochoNokoru = true,
					MusouHatsudo = true,
					Hits = {
						shinraRanbuNoTama(-64, 0),
						shinraRanbuNoTama(-32, 0.3),
						shinraRanbuNoTama(0, 0.56),
						shinraRanbuNoTama(32, 0.78),
						shinraRanbuNoTama(64, 0.96),
						{
							Shape = { Kind = "Ring", Inner = 0, Radius = 8.5, Height = 8 },
							Mae = 8,
							Delay = 1.8,
							Power = 1,
							Reaction = "Knockback",
							Knockback = 55,
							Futtobi = true,
						},
					},
				},
			},
			-- 金鬼（#703。甲賀3 の八の砦の敵将。鬼の面をかぶった鍛冶師で、武器は大きな包丁 Gyuto。操作キャラクターの金鬼と同じ人物）。
			-- 通常は刀づくりの手順の 3 段（槌打ち → 焼き入れ → 研ぎ上げ）、チャージは鍛え直し、大技は操作の金鬼と同じ金遁。人物の動き
			-- （Ugoki。UgokiKanaOni.luau）は敵将だけの物で、操作の動き（UgokiKanaOniSosa.luau）とは別。包丁の担ぎ方は同じにする。
			-- 重い武器なので予兆は長めで、後隙に乙女の仕草（面に手をやる・顔を背ける）が入る。秒は動きに合わせて攻撃の速さで割らない
			-- （Tosoku）。見た目（Enshutsu）は操作の金鬼と同じ色と太さの筆（KataEgaku/FudeSo）で、弧の角度は骨の動きの切っ先の通り道に
			-- 合わせる。鍛冶の火の粉は重ねる描き手（KataEgaku/KanaOni）。当たりの形・威力・秒は仮の値
			KariKanaOniIga = {
				-- 1 段目（槌打ち）。右の肩の上から、包丁の腹を金床の槌のように、前の地面へ短く打ち下ろす。前の箱 8×5 と細いので、横へ
				-- 外れて避ける
				KanaOniTsuchiuchi = {
					Tosoku = true,
					Enshutsu = {
						Kind = "FudeSo",
						Kasane = "KanaOniHinoko",
						Iro = { 255, 158, 84 },
						Iro2 = { 205, 70, 35 },
						Kazu = 8,
						Nobi = 0.1,
						Nokori = 0.18,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0.1,
						So = {
							{
								Hit = 1,
								Shu = "Fude",
								Men = "Tate",
								Kara = 97,
								Made = -10,
								Katamuki = 2,
								Takasa = 1.7,
								Hankei = 8.1,
								Haba = 2.6,
								Hayame = 0.075,
								Nobi = 0.08,
								Nokori = 0.18,
							},
						},
					},
					Oto = { Furi = { Sound = "ZanbatoSwing", Volume = 0.4 } },
					Maai = 8,
					Weight = 5,
					YobiDosa = 0.65,
					Active = 0.1,
					Recovery = 0.3,
					Fumikomi = 1.2,
					Tsuibi = 20,
					Tsugi = "KanaOniYakiire",
					Hits = {
						{
							Shape = { Kind = "Box", Range = 8, Width = 5 },
							Power = 1.1,
							Reaction = "Flinch",
							Knockback = 6,
						},
					},
				},
				-- 2 段目（焼き入れ）。刃を水桶へ沈めて引くように、左の下から右へ深い弧で薙ぐ。前の扇（半径 9・110 度）なので、
				-- 背後へ回るか下がって避ける。続きだけで出す
				KanaOniYakiire = {
					Tosoku = true,
					Enshutsu = {
						Kind = "FudeSo",
						Kasane = "KanaOniHinoko",
						Iro = { 255, 158, 84 },
						Iro2 = { 205, 70, 35 },
						Kazu = 6,
						Nobi = 0.13,
						Nokori = 0.18,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0,
						So = {
							{
								Hit = 1,
								Shu = "Fude",
								Men = "Yoko",
								Kara = -80,
								Made = 112,
								Katamuki = 8,
								Takasa = 1.4,
								Hankei = 7.4,
								Haba = 2.6,
								Hayame = 0.07,
								Nobi = 0.18,
								Nokori = 0.18,
							},
						},
					},
					Oto = { Furi = { Sound = "ZanbatoSwing", Volume = 0.4 } },
					Maai = 10,
					Weight = 0,
					YobiDosa = 0.55,
					Active = 0.1,
					Recovery = 0.35,
					Fumikomi = 1.4,
					Tsuibi = 20,
					Tsugi = "KanaOniTogiage",
					Hits = {
						{
							Shape = { Kind = "Sector", Radius = 9, Angle = 110 },
							Power = 1.1,
							Reaction = "Flinch",
							Tsuranuku = true,
							Knockback = 6,
						},
					},
				},
				-- 3 段目（研ぎ上げ）。砥石に刃を滑らせるように、右の下から前を通して左の上へ大きく薙ぎ上げて吹き飛ばす。前の扇（半径 10・
				-- 140 度）。予兆の 0.75 秒で背後へ回るか下がる。後隙 1.2 秒が反撃の機会（かざした刃の出来を見て、見られていると気づいて
				-- 面を押さえる）
				KanaOniTogiage = {
					Tosoku = true,
					Enshutsu = {
						Kind = "FudeSo",
						Kasane = "KanaOniHinoko",
						Iro = { 255, 158, 84 },
						Iro2 = { 205, 70, 35 },
						Kazu = 12,
						Nobi = 0.15,
						Nokori = 0.24,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0.15,
						So = {
							{
								Hit = 1,
								Shu = "Fude",
								Men = "Yoko",
								Kara = 100,
								Made = -100,
								Katamuki = 17,
								Takasa = 3.4,
								Hankei = 7.7,
								Haba = 3,
								Senko = 5,
								Hayame = 0.075,
								Nobi = 0.185,
								Nokori = 0.24,
							},
						},
					},
					Oto = { Furi = { Sound = "ZanbatoSwing", Volume = 0.55 } },
					Maai = 11,
					Weight = 0,
					YobiDosa = 0.75,
					Active = 0.1,
					Recovery = 1.2,
					Fumikomi = 1.6,
					Tsuibi = 20,
					Hits = {
						{
							Shape = { Kind = "Sector", Radius = 10, Angle = 140 },
							Power = 1.3,
							Reaction = "Knockback",
							Knockback = 55,
							Futtobi = true,
						},
					},
				},
				-- チャージ（鍛え直し）。右足に深く乗って両手で高く振りかぶり、左足を踏み鳴らして、前の地面へ体の重さごと打ち込む。
				-- 前 5 の円（半径 9）が 1.4 秒出るので、円から出て避ける。耐える。後隙 1.4 秒が反撃の機会（ずれた面を慌てて直す）。
				-- 12 秒に 1 回まで。敵のガードの反撃にも選ばれる
				KanaOniKitaenaoshi = {
					Tosoku = true,
					Enshutsu = {
						Kind = "FudeSo",
						Kasane = "KanaOniHinoko",
						Iro = { 255, 158, 84 },
						Iro2 = { 205, 70, 35 },
						Kazu = 26,
						Nobi = 0.13,
						Nokori = 0.28,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0.35,
						So = {
							{
								Hit = 1,
								Shu = "Fude",
								Men = "Tate",
								Kara = 78,
								Made = -11,
								Katamuki = 1,
								Takasa = 1.4,
								Hankei = 8.5,
								Haba = 3.3,
								Senko = 7,
								Hayame = 0.085,
								Nobi = 0.08,
								Nokori = 0.28,
							},
						},
					},
					Oto = { Furi = { Sound = "ZanbatoHit", Volume = 0.6 } },
					Charge = true,
					Maai = 13,
					Weight = 3,
					Machi = 12,
					HajimeMachi = 6,
					YobiDosa = 1.4,
					Active = 0.1,
					Recovery = 1.4,
					Fumikomi = 2,
					Tsuibi = 25,
					Taeru = true,
					YochoNokoru = true,
					Hits = {
						{
							Shape = { Kind = "Ring", Inner = 0, Radius = 9, Height = 8 },
							Mae = 5,
							Power = 1.6,
							Reaction = "Knockback",
							Knockback = 55,
							Futtobi = true,
						},
					},
				},
				-- 金遁。操作の金鬼の奥義（Ougi 節の Kinton）と同じ輪の広がりと締めのなぎ払いで、見た目も同じ描き手（KintonController）が
				-- 描く。敵将だけ、溜めの前に構えを 1.4 秒足して予備動作を 2 秒にする。外の円（26）は予備動作の始めから、内の輪は 1 つずつ
				-- 当たる 0.8 秒前から予兆を出す。兵站切断で遅くても、反応に 0.5 秒かけて真ん中から外へ歩いて出られる秒（#703 の計算は
				-- docs/sekkei-memo/sho.md）。判定の終わりまで無敵。後隙 2 秒が反撃の機会。輪は 1 人に 1 つしか当てない
				-- （HitoriIchido。境目に立っても同じ）ので、締めと合わせた威力をアウンの巨人の一撃とそろえる
				KanaOniKinton = {
					Tosoku = true,
					Enshutsu = {
						Kind = "Kinton",
						Iro = { 255, 158, 84 },
						Iro2 = { 205, 70, 35 },
						Kazu = 0,
						Nobi = 0.15,
						Nokori = 0.4,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0.45,
					},
					Oto = {
						Furi = { Sound = "ZanbatoHit", Volume = 0.35 },
						Saigo = { Sound = "ZanbatoChargeKogeki", Volume = 0.6 },
					},
					Maai = 18,
					Weight = 1.5,
					Machi = 45,
					HajimeMachi = 30,
					YobiDosa = 2,
					Active = 0.9,
					Recovery = 2,
					Taeru = true,
					YochoNokoru = true,
					MusouHatsudo = true,
					Hits = {
						kintonNoWa(0, 6, 0),
						kintonNoWa(6, 12, 0.15),
						kintonNoWa(12, 18, 0.3),
						kintonNoWa(18, 24, 0.45),
						{
							Shape = { Kind = "Ring", Inner = 0, Radius = 26, Height = 30 },
							Delay = 0.8,
							Power = 1.8,
							Reaction = "Knockback",
							Knockback = 55,
							Futtobi = true,
						},
					},
				},
			},
			-- 石舟斎（甲賀3 の五の砦の敵将。伊賀の剣士で、武器は太刀の大典太 Oodenta。操作キャラクターの石舟斎と同じ人物）。相手に先に打たせて
			-- 受け流す剣士で、通常は 浮かし → 転 → 片手突き の 3 段、チャージは公式の忍術の無刀取り（素手で掴んで止め、掌底で飛ばす）、
			-- 大技は操作の石舟斎と同じ大典太乱舞。人物の動き（Ugoki。UgokiSekishusai.luau）は敵将だけの物で、操作の動き
			-- （UgokiSekishusaiSosa.luau）とは別。技ごとに、止める時の太刀の向きが違う（1 右の真横・2 左の肩の上・3 相手へ水平・チャージは
			-- 体の後ろへ隠す・乱舞は正面に立てる）。避け方は 横 → 後ろ → 横 と替わる。秒は動きに合わせて攻撃の速さで割らない（Tosoku）。
			-- 当たりの形・威力・秒は仮の値
			KariSekishusaiIga = {
				-- 1 段目（浮かし）。下げていた太刀を右の真横へ引いて止め、右足で踏み込みながら下から真上へ斬り上げる。前の箱 8×4.5 と細いので、
				-- 横へ外れて避ける
				SekishusaiUkashi = {
					Tosoku = true,
					Enshutsu = {
						Kind = "FudeSo",
						Iro = { 245, 252, 255 },
						Iro2 = { 44, 50, 74 },
						Kazu = 0,
						Nobi = 0.08,
						Nokori = 0.15,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0,
						So = {
							{
								Hit = 1,
								Shu = "Fude",
								Men = "Tate",
								Kara = -15,
								Made = 75,
								Katamuki = 6,
								Takasa = 2,
								Hankei = 7.6,
								Haba = 1.6,
								Hayame = 0.05,
								Nobi = 0.08,
								Nokori = 0.15,
							},
						},
					},
					Oto = { Furi = { Sound = "KatanaSwing", Volume = 0.35 }, Atari = { Sound = "KatanaHit" } },
					Maai = 8,
					Weight = 5,
					YobiDosa = 0.65,
					Active = 0.1,
					Recovery = 0.3,
					Fumikomi = 1,
					Tsuibi = 20,
					Tsugi = "SekishusaiMarobashi",
					Hits = {
						{
							Shape = { Kind = "Box", Range = 8, Width = 4.5 },
							Power = 1,
							Reaction = "Flinch",
							Knockback = 6,
						},
					},
				},
				-- 2 段目（転）。左の肩の上で太刀を立てて止め、右足を引きながら、左の上から右の下へ引き斬る。前の扇（半径 8・110 度）。後ろへ
				-- 下がって避けるか、正面のガードで防ぐ
				SekishusaiMarobashi = {
					Tosoku = true,
					Enshutsu = {
						Kind = "FudeSo",
						Iro = { 245, 252, 255 },
						Iro2 = { 44, 50, 74 },
						Kazu = 0,
						Nobi = 0.1,
						Nokori = 0.16,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0,
						So = {
							{
								Hit = 1,
								Shu = "Fude",
								Men = "Yoko",
								Kara = -45,
								Made = 70,
								Katamuki = -36,
								Takasa = 4.6,
								Hankei = 7.3,
								Haba = 1.6,
								Hayame = 0.05,
								Nobi = 0.1,
								Nokori = 0.16,
							},
						},
					},
					Oto = { Furi = { Sound = "KatanaSwing", Volume = 0.4 }, Atari = { Sound = "KatanaHit" } },
					Maai = 10,
					Weight = 0,
					YobiDosa = 0.7,
					Active = 0.1,
					Recovery = 0.3,
					Fumikomi = 1,
					Tsuibi = 20,
					Tsugi = "SekishusaiKatatezuki",
					Hits = {
						{
							Shape = { Kind = "Sector", Radius = 8, Angle = 110 },
							Power = 1.1,
							Reaction = "Flinch",
							Tsuranuku = true,
							Knockback = 6,
						},
					},
				},
				-- 3 段目（片手突き）。太刀を右の胸の横へ水平に引き、左手を柄から離して切っ先の下へ添えて止め、右足で飛び込んで片手で突き抜く。
				-- 前の箱 13×4 と長くて細い。下がっても届くので、横へ外れて避ける。突き切って止まる後隙 1.1 秒が反撃の機会
				SekishusaiKatatezuki = {
					Tosoku = true,
					Enshutsu = {
						Kind = "FudeSo",
						Iro = { 245, 252, 255 },
						Iro2 = { 44, 50, 74 },
						Kazu = 0,
						Nobi = 0.06,
						Nokori = 0.16,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0.12,
						So = {
							{
								Hit = 1,
								Shu = "Obi",
								Zenpo = 1,
								Ue = -2,
								Takasa = 2.9,
								Hankei = 13,
								Haba = 1,
								Senko = 4,
								Hayame = 0.03,
								Nobi = 0.06,
								Nokori = 0.16,
							},
						},
					},
					Oto = { Furi = { Sound = "KatanaSwing", Volume = 0.45 }, Atari = { Sound = "KatanaHit" } },
					Maai = 13,
					Weight = 0,
					YobiDosa = 0.85,
					Active = 0.1,
					Recovery = 1.1,
					Fumikomi = 2,
					Tsuibi = 10,
					Hits = {
						{
							Shape = { Kind = "Box", Range = 13, Width = 4 },
							Power = 1.4,
							Reaction = "Knockback",
							Knockback = 55,
							Futtobi = true,
						},
					},
				},
				-- チャージ（無刀取り。公式の忍術）。太刀を腰の後ろへ隠し、空いた左の掌を前へ見せて沈む。1.2 秒耐えた後、踏み込んで左手で掴み、
				-- 0.3 秒後に左の掌底で吹き飛ばす。掴みは引き寄せの倍率（Oshi が負。おえんの絡め取りと同じ）だが、手前 4 で止まる決まりなので、
				-- 近くの相手はその場に止まり、離れて当たった相手だけが寄る。踏み込みは 2 つの判定で 2 度。手を止めて横へ回るか、正面のガードで
				-- 2 つとも防ぐ。打ち終えた後隙 1.4 秒が反撃の機会。12 秒に 1 回まで。敵のガードの反撃にも選ばれる
				SekishusaiMutodori = {
					Tosoku = true,
					Enshutsu = {
						Kind = "FudeSo",
						Iro = { 43, 138, 150 },
						Iro2 = { 44, 50, 74 },
						Kazu = 0,
						Nobi = 0.08,
						Nokori = 0.2,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0.25,
						So = {
							{
								Hit = 1,
								Shu = "Fude",
								Men = "Yoko",
								Kara = 20,
								Made = -45,
								Katamuki = -25,
								Takasa = 2.5,
								Hankei = 3.4,
								Haba = 0.9,
								Hayame = 0.05,
								Nobi = 0.1,
								Nokori = 0.14,
							},
							{
								Hit = 2,
								Shu = "Obi",
								Zenpo = 1,
								Takasa = 2.4,
								Hankei = 6.5,
								Haba = 2.2,
								Senko = 5,
								Hayame = 0.03,
								Nobi = 0.07,
								Nokori = 0.2,
							},
						},
					},
					Oto = {
						Furi = { Sound = "KinkyuKaihi", Volume = 0.3 },
						Saigo = { Sound = "ChargeKogeki", Volume = 0.5 },
					},
					Charge = true,
					Maai = 7,
					Weight = 3,
					Machi = 12,
					HajimeMachi = 6,
					YobiDosa = 1.2,
					Active = 0.4,
					Recovery = 1.4,
					Fumikomi = 1.6,
					Tsuibi = 25,
					Taeru = true,
					YochoNokoru = true,
					Hits = {
						{
							Shape = { Kind = "Box", Range = 6, Width = 5 },
							Power = 0.3,
							Reaction = "Flinch",
							Oshi = -8,
							Tsuranuku = true,
							Knockback = 0,
						},
						{
							Shape = { Kind = "Box", Range = 6, Width = 5 },
							Delay = 0.3,
							Power = 1.3,
							Reaction = "Knockback",
							Knockback = 55,
							Futtobi = true,
						},
					},
				},
				-- 大典太乱舞。操作の石舟斎の奥義（Ougi 節の MutoDori）と同じ間隔の 11 回の斬撃で、見た目も同じ描き手（MutoDoriController）が描く。
				-- 敵将だけ、両手で太刀を正面に立てる構えを足して予備動作を 2.3 秒にする。判定は体の真ん中を原点にした輪（Inner 0）で、操作の
				-- 足もとの半球は使わない（将の判定の原点は腰なので、低い所の相手に当たらなくなる）。外の円（24）は予備動作の始めから、内の円と
				-- 締めは当たる 0.8 秒前から予兆を出す。判定の終わりまで無敵。後隙 2 秒が反撃の機会
				SekishusaiOdentaRanbu = {
					Tosoku = true,
					Enshutsu = {
						Kind = "MutoDori",
						Iro = { 245, 252, 255 },
						Iro2 = { 44, 50, 74 },
						Kazu = 0,
						Nobi = 0.1,
						Nokori = 0.42,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0.45,
					},
					Oto = {
						Furi = { Sound = "KatanaSwing", Volume = 0.2 },
						Saigo = { Sound = "KatanaChargeKogeki", Volume = 0.6 },
						Atari = { Sound = "KatanaHit" },
					},
					Maai = 18,
					Weight = 6,
					Machi = 40,
					HajimeMachi = 15,
					YobiDosa = 2.3,
					Active = 1.25,
					Recovery = 2,
					Taeru = true,
					YochoNokoru = true,
					MusouHatsudo = true,
					Hits = {
						{
							Shape = { Kind = "Ring", Inner = 0, Radius = 15, Height = 30 },
							Power = 0.4,
							Reaction = "Flinch",
							Oshi = 0,
							Knockback = 0,
							YochoMae = 0.8,
							Mitame = "Hankyu",
						},
						{
							Shape = { Kind = "Ring", Inner = 0, Radius = 24, Height = 30 },
							Delay = 0.13,
							Repeat = 9,
							Interval = 0.11,
							Power = 0.15,
							Reaction = "Flinch",
							Tsuranuku = true,
							Oshi = 0,
							Knockback = 5,
							Mitame = "Hankyu",
						},
						{
							Shape = { Kind = "Ring", Inner = 0, Radius = 24, Height = 30 },
							Delay = 1.2,
							Power = 1.25,
							Reaction = "Knockback",
							Knockback = 55,
							Futtobi = true,
							YochoMae = 0.8,
							Mitame = "Hankyu",
						},
					},
				},
			},
			-- 孫市（#409。伊賀4 の総大将、敵軍の首領。雑賀の首領で銃の名手。忍術は一発必中、武器は回転式の拳銃 2 丁。NINJAMCP #034）。
			-- 通常は 銃床打ち → 二丁撃ち → 乱れ撃ち の 3 段。離れた相手へは一発必中の狙撃（MagoichiSogeki。伊賀4 の最後の祈りの
			-- 狙撃と同じ Tobidogu 節の Sogeki の Ippatsu の行を読む）と、溜めて太い 1 発の込め撃ち（チャージ）を混ぜ、大技は全方位の
			-- 乱射。人物の動き（Ugoki）は #408 の体が入ってから同じ型 ID で足す。それまでは仮の体のまま、足元の予兆と体の光と当たりの
			-- 見た目だけで出す。秒は人物の型の決まりで攻撃の速さで割らない（Tosoku。#409 の PM判断 2026-12-10 08:45。首領の 1.44 倍
			-- でも表の秒。動きは後からこの秒に合わせる）。当たりの形・威力・秒は開発の仮の値。
			-- 見た目（Enshutsu。#469・#649）の描き手は src/client/KataEgaku/Magoichi.luau（撃つ手と向きの計算は
			-- MagoichiEnshutsu.luau）。銃床打ちと込め撃ちは Iro が筆・Iro2 が下に敷く濃い筆で、筆は Nobi 秒で走り Nokori 秒で薄れる
			-- （込め撃ちの筆は弾の速さで走る。Nobi は銃口の火の秒、Kazu は煙の筋の数）。二丁撃ちと乱れ撃ちは Nobi + Nokori が 1 発の火の
			-- 秒（炎は絵の色のまま）。乱舞は Iro が銃口の火、Iro2 が弾の筋ときらめき、Kazu が締めの弾の雨の数。狙撃（MagoichiSogeki）は
			-- 判定を持たないので、見た目は射線の帯（Tobidogu 節の Sogeki の Ippatsu の Juko。#476）が出す
			KariMagoichi = {
				-- 1 段目（銃床打ち）。右の拳銃をくるりと返し、踏み込んで銃床で横に殴る。前の箱 8×7 なので、正面から外れて避ける
				MagoichiJudai = {
					Tosoku = true,
					Enshutsu = {
						Kind = "MagoichiJudai",
						Iro = { 255, 150, 44 },
						Iro2 = { 30, 18, 14 },
						Kazu = 1,
						Nobi = 0.08,
						Nokori = 0.18,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0,
					},
					Maai = 8,
					Weight = 5,
					YobiDosa = 0.45,
					Active = 0.1,
					Recovery = 0.25,
					Fumikomi = 1.5,
					Tsuibi = 20,
					Tsugi = "MagoichiNicho",
					Hits = {
						{
							Shape = { Kind = "Box", Range = 8, Width = 7 },
							Power = 1,
							Reaction = "Flinch",
							Knockback = 6,
						},
					},
				},
				-- 2 段目（二丁撃ち）。左右の拳銃を前へそろえて、0.15 秒おきに 2 発。細い直線（長さ 22・幅 3）なので、横へ出て避ける。
				-- 続きだけで出す（Weight 0）
				MagoichiNicho = {
					Tosoku = true,
					Enshutsu = {
						Kind = "MagoichiNicho",
						Iro = { 255, 140, 50 },
						Iro2 = { 96, 44, 16 },
						Kazu = 1,
						Nobi = 0.06,
						Nokori = 0.08,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0,
					},
					Maai = 12,
					Weight = 0,
					YobiDosa = 0.35,
					Active = 0.2,
					Recovery = 0.3,
					Tsuibi = 20,
					Saegirareru = true,
					Tsugi = "MagoichiRensha",
					Hits = {
						{
							Shape = { Kind = "Line", Length = 22, Width = 3, Speed = 140 },
							Repeat = 2,
							Interval = 0.15,
							Power = 0.6,
							Reaction = "Flinch",
							Tsuranuku = true,
							Knockback = 4,
						},
					},
				},
				-- 3 段目（乱れ撃ち）。二丁を左右へ振りながら前の扇（半径 14・90 度）へ 0.12 秒おきに 4 回撃ち、締めの 1 回で吹き飛ばす。
				-- 扇は締めまで足元に残す（YochoNokoru）。扇の外（横か背後）へ回って避け、撃ち終えた後隙 0.9 秒に反撃する
				MagoichiRensha = {
					Tosoku = true,
					Enshutsu = {
						Kind = "MagoichiRensha",
						Iro = { 255, 140, 50 },
						Iro2 = { 96, 44, 16 },
						Kazu = 1,
						Nobi = 0.05,
						Nokori = 0.06,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0.15,
					},
					Maai = 12,
					Weight = 0,
					YobiDosa = 0.6,
					Active = 0.45,
					Recovery = 0.9,
					Tsuibi = 20,
					YochoNokoru = true,
					Hits = {
						{
							Shape = { Kind = "Sector", Radius = 14, Angle = 90 },
							Repeat = 4,
							Interval = 0.12,
							Power = 0.5,
							Reaction = "Flinch",
							Tsuranuku = true,
							Knockback = 4,
							Saigo = { Reaction = "Knockback", Knockback = 55, Futtobi = true },
						},
					},
				},
				-- チャージ（込め撃ち）。二丁を胸の前で交差して溜め、両方の銃口をそろえて太い 1 発（長さ 30・幅 6 の直線）を撃ち、
				-- 吹き飛ばす。予備動作 1.2 秒の間に横へ出て避ける。撃った後の後隙 1.1 秒が反撃の機会。10 秒に 1 回まで。敵の
				-- ガードの反撃にも選ばれる
				MagoichiKomeuchi = {
					Tosoku = true,
					Enshutsu = {
						Kind = "MagoichiKomeuchi",
						Iro = { 255, 150, 44 },
						Iro2 = { 30, 18, 14 },
						Kazu = 2,
						Nobi = 0.15,
						Nokori = 0.3,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0.25,
					},
					Charge = true,
					Maai = 14,
					Weight = 3,
					Machi = 10,
					HajimeMachi = 4,
					YobiDosa = 1.2,
					Active = 0.1,
					Recovery = 1.1,
					Tsuibi = 25,
					Taeru = true,
					Saegirareru = true,
					Hits = {
						{
							Shape = { Kind = "Line", Length = 30, Width = 6, Speed = 160 },
							Power = 1.5,
							Reaction = "Knockback",
							Knockback = 55,
							Futtobi = true,
						},
					},
				},
				-- 一発必中の狙撃（孫市の忍術。#409 の PM判断 2026-12-09 20:15）。伊賀4 の最後の祈りで岩爺を撃つ狙撃（#405。段の表の
				-- 欄 sogeki）と同じ Tobidogu 節の Sogeki の行（Sogeki に行の名前）を読み、同じ TobidoguService が撃つ。予備動作の間、
				-- 孫市から狙う相手まで赤い射線の帯を出し（帯の長さ・幅・撃つ音・威力・ガード割りは行の値。判定の Hits は持たない）、
				-- 予備動作の終わりに 1 発撃つ。帯は相手を追い、撃つ前の行の Kotei 秒だけ止まる（そこで横へ出れば外れる）。
				-- 予備動作の秒（YobiDosa）は行の Nerai（このファイルの終わりで写す）。離れた相手にだけ出す（MaaiUchi より遠いとき）。
				-- 狙っている間に孫市をのけぞらせれば撃たない（耐えない型）。遮る物（竹束・土塁・結の花吹雪）の陰でも当たらない
				MagoichiSogeki = {
					-- 秒は狙撃の行の値なので、攻撃の速さで割らない（首領の 1.44 倍でも、段の表の狙撃と同じ 3 秒）
					Tosoku = true,
					Sogeki = "Ippatsu",
					Maai = 40,
					MaaiUchi = 14,
					Weight = 2,
					Machi = 15,
					HajimeMachi = 6,
					YobiDosa = 0,
					Active = 0.1,
					Recovery = 1,
					Hits = {},
				},
				-- 乱舞（雑賀の銃雨）。二丁を頭上で交差して溜め（予兆の円 半径 20 が 2 秒）、両腕を広げて回りながら全方位へ 0.3 秒おきに
				-- 6 回撃ちまくり、最後に天へ撃った弾が降り注いで吹き飛ばす（無双の締めは吹き飛ばす決まり）。予兆の 2 秒のうちに円の
				-- 外へ出る。判定の終わりまで無敵。撃ち終えた後隙 2 秒が反撃の機会
				MagoichiRanbu = {
					Tosoku = true,
					Enshutsu = {
						Kind = "MagoichiRanbu",
						Kasane = "MagoichiArashi",
						Iro = { 255, 190, 90 },
						Iro2 = { 255, 240, 190 },
						Kazu = 10,
						Nobi = 0.08,
						Nokori = 0.14,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0.3,
					},
					Oto = {
						Furi = { Sound = "ZanbatoHit", Volume = 0.3 },
						Saigo = { Sound = "ChargeKogeki", Volume = 0.5 },
					},
					Maai = 18,
					Weight = 1.5,
					Machi = 45,
					HajimeMachi = 30,
					YobiDosa = 2,
					Active = 1.8,
					Recovery = 2,
					Taeru = true,
					YochoNokoru = true,
					MusouHatsudo = true,
					Hits = {
						{
							Shape = { Kind = "Ring", Inner = 0, Radius = 20, Height = 8 },
							Delay = 0,
							Repeat = 6,
							Interval = 0.3,
							Power = 0.7,
							Reaction = "Flinch",
							Tsuranuku = true,
							Knockback = 4,
							Saigo = { Reaction = "Knockback", Knockback = 55, Futtobi = true },
						},
					},
				},
			},
			-- 弁天（#410。伊賀4 の中の柵の副将（#501）。孫市から雑賀の里を任されている。忍術は祝詞、武器は三味線。NINJAMCP #023）。
			-- 通常は 撥打ち → 返し撥 → 弦音 の 3 段（右手の撥と三味線の音）。チャージは弦をかき鳴らして足元から音の輪を広げる弦波、
			-- 大技は三味線の乱れ弾き。祝詞（BentenNorito）は抽選に出さず、段の表の欄 shikiJonin の行（#406。40 秒ごとに雑賀の
			-- 士気 +2、65 まで）が士気を上げる時に出す（行の欄 kata）。祝詞の間は周りの雑賀の鉄砲隊の頭の上へ金の光の粒が昇る（Norito）。
			-- 人物の動き（Ugoki）は #408 の体が入ってから同じ型 ID で足す。それまでは仮の体のまま、足元の予兆と体の光と当たりの
			-- 見た目だけで出す。秒は人物の型の決まりで攻撃の速さで割らない（Tosoku。#410 の PM判断 2026-12-10 08:45）。当たりの形・
			-- 威力・秒は開発の仮の値。
			-- 通常 3 段は三味線を弾いた音が飛ぶ当たり（#488。わいへい 2026-12-10「楽器を弾いてそのおとが飛んでくる感じで」）。
			-- 1・2 段目は細い音の波、3 段目は太い波で、どれも前への直線（予兆は帯）を判定の見た目 Otonami（Kata 節の Otonami。
			-- 大きさは直線の幅）が飛ぶ。間合いは中距離（12。単独で出せる型で待ちを持たない上限）。壁に遮られる（Saegirareru）。
			-- 弾く手元の飛沫と昇る音符（Enshutsu）は src/client/KataEgaku/Benten.luau（計算は BentenEnshutsu.luau）
			KariBenten = {
				-- 1 段目（撥打ち）。撥を振り下ろして一撥弾くと、細い音の波が前へ飛ぶ（直線 長さ 16・幅 3.5・速さ 80）。帯の横へ出て避ける
				BentenBachi = {
					Tosoku = true,
					Enshutsu = {
						Kind = "BentenBachi",
						Iro = { 255, 214, 120 },
						Iro2 = { 255, 96, 70 },
						Kazu = 6,
						Nobi = 0.1,
						Nokori = 0.2,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0,
					},
					Maai = 12,
					Weight = 5,
					YobiDosa = 0.4,
					Active = 0.1,
					Recovery = 0.25,
					Fumikomi = 1.5,
					Tsuibi = 20,
					Tsugi = "BentenKaeshi",
					Saegirareru = true,
					Hits = {
						{
							Shape = { Kind = "Line", Length = 16, Width = 3.5, Speed = 80 },
							Power = 1,
							Reaction = "Flinch",
							Knockback = 6,
							Mitame = "Otonami",
						},
					},
				},
				-- 2 段目（返し撥）。撥を返して払い、もう一撥弾くと、細い音の波がもう 1 発飛ぶ（1 段目と同じ直線）。続きだけで出す
				BentenKaeshi = {
					Tosoku = true,
					Enshutsu = {
						Kind = "BentenKaeshi",
						Iro = { 255, 214, 120 },
						Iro2 = { 255, 96, 70 },
						Kazu = 6,
						Nobi = 0.1,
						Nokori = 0.2,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0,
					},
					Maai = 12,
					Weight = 0,
					YobiDosa = 0.35,
					Active = 0.1,
					Recovery = 0.3,
					Fumikomi = 1,
					Tsuibi = 20,
					Tsugi = "BentenTsurune",
					Saegirareru = true,
					Hits = {
						{
							Shape = { Kind = "Line", Length = 16, Width = 3.5, Speed = 80 },
							Power = 1.1,
							Reaction = "Flinch",
							Tsuranuku = true,
							Knockback = 8,
							Mitame = "Otonami",
						},
					},
				},
				-- 3 段目（弦音）。三味線を胸の前へ構え直し、一撥強くかき鳴らして、太い音の波（直線 長さ 18・幅 5・速さ 75）を飛ばし、
				-- 当たると吹き飛ばす。予兆の 0.6 秒で帯の横へ出る。後隙 0.9 秒が反撃の機会
				BentenTsurune = {
					Tosoku = true,
					Enshutsu = {
						Kind = "BentenTsurune",
						Iro = { 255, 214, 120 },
						Iro2 = { 255, 96, 70 },
						Kazu = 10,
						Nobi = 0.12,
						Nokori = 0.25,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0.15,
					},
					Maai = 12,
					Weight = 0,
					YobiDosa = 0.6,
					Active = 0.1,
					Recovery = 0.9,
					Saegirareru = true,
					Hits = {
						{
							Shape = { Kind = "Line", Length = 18, Width = 5, Speed = 75 },
							Power = 1.2,
							Reaction = "Knockback",
							Knockback = 55,
							Futtobi = true,
							Mitame = "Otonami",
						},
					},
				},
				-- チャージ（弦波）。片膝をついて三味線をかき鳴らし続け（予兆は前への帯 長さ 26・幅 8 が 1.2 秒。#489）、締めの一撥で
				-- 大きな音の波（Otonami。幅 8 なので細い波の約 2.3 倍）が帯に沿って速さ 65 で飛び、当たると吹き飛ばす。耐える。帯の横へ
				-- 出て避け、後隙 1.1 秒に反撃する。10 秒に 1 回まで。敵のガードの反撃にも選ばれる。かき鳴らす間に昇る音符は Enshutsu
				BentenGenha = {
					Tosoku = true,
					Charge = true,
					Enshutsu = {
						Kind = "BentenGenha",
						Iro = { 255, 214, 120 },
						Iro2 = { 255, 96, 70 },
						Kazu = 14,
						Nobi = 0.14,
						Nokori = 0.3,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0.2,
					},
					Maai = 10,
					Weight = 3,
					Machi = 10,
					HajimeMachi = 4,
					YobiDosa = 1.2,
					Active = 0.1,
					Recovery = 1.1,
					Taeru = true,
					Saegirareru = true,
					Hits = {
						{
							Shape = { Kind = "Line", Length = 26, Width = 8, Speed = 65 },
							Power = 1.5,
							Reaction = "Knockback",
							Knockback = 55,
							Futtobi = true,
							Mitame = "Otonami",
						},
					},
				},
				-- 祝詞（弁天の忍術。#410 の PM判断 2026-12-09 20:15）。三味線を奏でながら祝詞を唱える（予備動作 2 秒の間、体が光る）。
				-- 判定は持たない。抽選に出さず（Weight 0）、段の表の shikiJonin の行（#406）が士気を上げる時に、行の欄 kata で
				-- 出す（型を出している最中・のけぞりの最中は出さない。士気は型を出せなくても上がる）。型の間、弁天から Hankei の内の
				-- 同じ軍の飛び道具の隊（鉄砲隊）の体の頭の上へ、Iro の光の粒を昇らせる（強まる見た目。Kata 節の NoboruHikari。見た目
				-- だけで、撃ち方は変えない。#410 の PM判断 2026-12-10 08:45: 地面に範囲を描かず、攻撃の予兆と見分ける）。
				-- 粒は型の秒（予備動作・判定・後隙の和）の間出し、のけぞらせても止めない（止める口は無い）
				BentenNorito = {
					Tosoku = true,
					Maai = 50,
					Weight = 0,
					YobiDosa = 2,
					Active = 0.1,
					Recovery = 0.5,
					Hits = {},
					Norito = { Hankei = 60, Iro = { 255, 205, 110 } },
				},
				-- 乱舞（弁財天の調べ）。三味線を頭上へ掲げて溜め（予兆の円 半径 20 が 2 秒）、乱れ弾きの音の波を 0.3 秒おきに 6 回
				-- 広げ、最後の一撥で吹き飛ばす（無双の締めは吹き飛ばす決まり）。予兆の 2 秒のうちに円の外へ出る。判定の終わりまで
				-- 無敵。弾き終えた後隙 2 秒が反撃の機会。
				-- 見た目（#490。わいへい 2026-12-10「無双乱舞時は激しく弾いてすごい感じに」）は、当たりごとに足元から金（Iro）と
				-- 朱（Iro2）の音の輪が交互に広がり、音符が四方八方へ嵐のように飛んで円を埋め（#549）、撥の手が光って軌跡を残す。締めは大きな輪と
				-- 光の柱、カメラの揺れ（Yure はほかの人物の乱舞と同じ 0.25〜0.35 の内）。Kazu は当たりごとに手元に散らす粒の数。
				-- 当たり・秒・予兆は変えない（描き手は src/client/KataEgaku/Benten.luau）
				BentenRanbu = {
					Tosoku = true,
					Enshutsu = {
						Kind = "BentenRanbu",
						Iro = { 255, 214, 120 },
						Iro2 = { 255, 96, 70 },
						Kazu = 8,
						Nobi = 0.22,
						Nokori = 0.3,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0.3,
					},
					Oto = {
						Furi = { Sound = "KinkyuKaihi", Volume = 0.25 },
						Saigo = { Sound = "ChargeKogeki", Volume = 0.5 },
					},
					Maai = 18,
					Weight = 1.5,
					Machi = 45,
					HajimeMachi = 30,
					YobiDosa = 2,
					Active = 1.8,
					Recovery = 2,
					Taeru = true,
					YochoNokoru = true,
					MusouHatsudo = true,
					Hits = {
						{
							Shape = { Kind = "Ring", Inner = 0, Radius = 20, Height = 8 },
							Delay = 0,
							Repeat = 6,
							Interval = 0.3,
							Power = 0.7,
							Reaction = "Flinch",
							Tsuranuku = true,
							Knockback = 4,
							Saigo = { Reaction = "Knockback", Knockback = 55, Futtobi = true },
						},
					},
				},
			},
			-- 凪紗（#411。伊賀4 の東の麓の雑賀の将。口数の少ない内気な密偵。忍術は影分身、武器は巻物。NINJAMCP #008）。
			-- 通常は 巻物打ち → 巻物払い → 巻き打ち の 3 段。チャージは巻物を地に広げて影を噴き上げる影縫い、大技は分身と並んで
			-- 巻物を振るう乱舞。影分身の術（NagisaKagebunshin）は判定を持たず、予備動作の後に見た目だけの写しを 3 体並べて
			-- 12 秒残す（Kagebunshin）。写しは本体の動きをなぞるが当たらず、攻撃が届くと消え、本体に届くと全部消える。本体の
			-- 足元にだけ印が出る。段 5 の灯を狙う影分身の隊（段の表の行）は別の物で、ここでは作らない。
			-- 人物の動き（Ugoki。UgokiNagisa.luau。#463）は型 ID と同じ名前で、秒は動きに合わせて攻撃の速さで割らない（Tosoku）。
			-- 当たりの形・威力・秒は開発の仮の値。
			-- 見た目（Enshutsu。#470・#649）は、巻物の紙と墨。巻物打ちは墨の一筆（Iro は筆、Iro2 は下に敷く濃い筆の元の色）、巻物払いと
			-- 巻き打ちは巻物の紙（Iro が紙の色）、影縫いは足元の巻物から縁へ走る墨の筋（Iro）と噴き上がる影の穂、縁の輪と縫い目（Iro2）。
			-- 乱舞は光の帯（Iro は芯、Iro2 は影分身の印と同じ水色の縁）と巨大な巻物。描き手は
			-- src/client/KataEgaku/Nagisa.luau、形の計算は NagisaEnshutsu.luau。Kazu は弧・帯の節の数（影縫いは影の線の数）。
			-- 影分身の術は判定を持たないので見た目の欄を持たない（写しの出る瞬間の煙は BunshinController）。判定・威力・秒・動きは
			-- 変えていない
			KariNagisa = {
				-- 1 段目（巻物打ち）。巻いたままの巻物で、踏み込んで前へ打つ。前の箱 8×6 なので、正面から外れて避ける
				NagisaUchi = {
					Tosoku = true,
					Enshutsu = {
						Kind = "NagisaUchi",
						Iro = { 170, 160, 246 },
						Iro2 = { 84, 70, 160 },
						Kazu = 6,
						Nobi = 0.08,
						Nokori = 0.22,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0,
					},
					Maai = 8,
					Weight = 5,
					YobiDosa = 0.4,
					Active = 0.1,
					Recovery = 0.25,
					Fumikomi = 1.5,
					Tsuibi = 20,
					Tsugi = "NagisaHarai",
					Hits = {
						{
							Shape = { Kind = "Box", Range = 8, Width = 6 },
							Power = 1,
							Reaction = "Flinch",
							Knockback = 6,
						},
					},
				},
				-- 2 段目（巻物払い）。巻物をほどいて広げ、右から左へ薙ぐ。前の扇（半径 10・140 度）なので、背後へ回って避ける。
				-- 続きだけで出す
				NagisaHarai = {
					Tosoku = true,
					Enshutsu = {
						Kind = "NagisaHarai",
						Iro = { 255, 255, 255 },
						Iro2 = { 84, 70, 160 },
						Kazu = 9,
						Nobi = 0.12,
						Nokori = 0.3,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0,
					},
					Maai = 10,
					Weight = 0,
					YobiDosa = 0.35,
					Active = 0.1,
					Recovery = 0.3,
					Fumikomi = 1,
					Tsuibi = 20,
					Tsugi = "NagisaMakiuchi",
					Hits = {
						{
							Shape = { Kind = "Sector", Radius = 10, Angle = 140 },
							Power = 1.1,
							Reaction = "Flinch",
							Tsuranuku = true,
							Knockback = 8,
						},
					},
				},
				-- 3 段目（巻き打ち）。広げた巻物を巻き戻す勢いで、前へまっすぐ打ち出す（前の細い箱 13×4）。吹き飛ばす。
				-- 予兆の 0.6 秒で横へ出る。後隙 0.9 秒が反撃の機会
				NagisaMakiuchi = {
					Tosoku = true,
					Enshutsu = {
						Kind = "NagisaMakiuchi",
						Iro = { 255, 255, 255 },
						Iro2 = { 84, 70, 160 },
						Kazu = 8,
						Nobi = 0.12,
						Nokori = 0.4,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0.15,
					},
					Maai = 12,
					Weight = 0,
					YobiDosa = 0.6,
					Active = 0.1,
					Recovery = 0.9,
					Tsuibi = 20,
					Hits = {
						{
							Shape = { Kind = "Box", Range = 13, Width = 4 },
							Power = 1.2,
							Reaction = "Knockback",
							Knockback = 55,
							Futtobi = true,
						},
					},
				},
				-- チャージ（影縫い）。巻物を足元へ広げて印を結び（予兆の円 半径 12 が 1.2 秒）、巻物から影が噴き上がって円の中を
				-- 吹き飛ばす。耐える。円の外へ出て避け、後隙 1.1 秒に反撃する。10 秒に 1 回まで。敵のガードの反撃にも選ばれる
				NagisaKagenui = {
					Tosoku = true,
					Enshutsu = {
						Kind = "NagisaKagenui",
						Iro = { 92, 74, 176 },
						Iro2 = { 150, 134, 236 },
						Kazu = 5,
						Nobi = 0.12,
						Nokori = 0.78,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0.2,
					},
					Charge = true,
					Maai = 10,
					Weight = 3,
					Machi = 10,
					HajimeMachi = 4,
					YobiDosa = 1.2,
					Active = 0.1,
					Recovery = 1.1,
					Taeru = true,
					Hits = {
						{
							Shape = { Kind = "Ring", Inner = 0, Radius = 12, Height = 8 },
							Power = 1.5,
							Reaction = "Knockback",
							Knockback = 55,
							Futtobi = true,
						},
					},
				},
				-- 影分身の術（凪紗の忍術。#411 の PM判断 2026-12-10 08:34）。巻物を口にくわえて印を結び（予備動作 1 秒、体が光る）、
				-- 予備動作の終わりに体の右・左・右へ 6 ずつ離れた所に写しを 3 体出す。判定は持たない。写しは 12 秒残り、本体の
				-- 姿と動きをなぞる（並べる向きは出した時の体の右で止める）が、当たらず予兆も出ない。プレイヤーの攻撃が届いた写しは
				-- 煙になって消え、本体に届くと全部消える。本体の足元にだけ青い輪の印が出る。予備動作の間にのけぞらせれば出ない。
				-- 20 秒に 1 回まで
				NagisaKagebunshin = {
					Tosoku = true,
					Maai = 30,
					Weight = 3,
					Machi = 20,
					HajimeMachi = 3,
					YobiDosa = 1,
					Active = 0.1,
					Recovery = 0.5,
					Hits = {},
					Kagebunshin = {
						Kazu = 3,
						Yoko = 6,
						Tomei = 0.25,
						Nokoru = 12,
						Hankei = 2,
						Wa = 3,
						Iro = { 120, 200, 255 },
					},
				},
				-- 乱舞（影分身・巻物乱舞）。分身を左右に 4 体並べて巻物を頭上で回し（予兆の円 半径 20 が 2 秒）、分身と一緒に巻物を
				-- 0.3 秒おきに 6 回振るい、最後に巻物を叩き付けて吹き飛ばす（無双の締めは吹き飛ばす決まり）。分身（Bunshin）は判定の
				-- 出ている間だけの見た目。予兆の 2 秒のうちに円の外へ出る。判定の終わりまで無敵。後隙 2 秒が反撃の機会
				NagisaRanbu = {
					Tosoku = true,
					Enshutsu = {
						Kind = "NagisaRanbu",
						Kasane = "NagisaArashi",
						Iro = { 240, 248, 255 },
						Iro2 = { 120, 200, 255 },
						Kazu = 8,
						Nobi = 0.08,
						Nokori = 0.18,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0.25,
					},
					Oto = {
						Furi = { Sound = "KinkyuKaihi", Volume = 0.25 },
						Saigo = { Sound = "ChargeKogeki", Volume = 0.5 },
					},
					Bunshin = { Kazu = 4, Yoko = 4, Tomei = 0.5 },
					Maai = 18,
					Weight = 1.5,
					Machi = 45,
					HajimeMachi = 30,
					YobiDosa = 2,
					Active = 1.8,
					Recovery = 2,
					Taeru = true,
					YochoNokoru = true,
					MusouHatsudo = true,
					Hits = {
						{
							Shape = { Kind = "Ring", Inner = 0, Radius = 20, Height = 8 },
							Delay = 0,
							Repeat = 6,
							Interval = 0.3,
							Power = 0.7,
							Reaction = "Flinch",
							Tsuranuku = true,
							Knockback = 4,
							Saigo = { Reaction = "Knockback", Knockback = 55, Futtobi = true },
						},
					},
				},
			},
			-- 久遠（#413。伊賀4 の尾根口の雑賀の将。猫又と同郷で年上、神出鬼没。「幸福な未来」を選び取る。忍術は猫の目の選択、
			-- 武器は鬼火。NINJAMCP #033）。通常は 猫の爪 → 鬼火払い → 鬼火爆ぜ の 3 段。チャージは体の周りの鬼火を弾く鬼火の輪、
			-- 大技は鬼火の乱舞。猫の目（KuonNekonome）は相手の動く先を読んで印を置き、そこへ鬼火の柱を立てる。鬼火（KuonOnibi）は
			-- ゆっくり追う火の玉を放ち、止まった所の足元に印を出してから落とす。どちらも判定は型に持たず、KataOkiService が型の
			-- 欄 Oki の Atari で当てる（プレイヤーだけ）。段 3 の伏兵（KariKuonFuse1〜3）は別の人物で、ここでは変えない。
			-- 人物の動き（Ugoki。UgokiKuon.luau。#463）は型 ID と同じ名前で、秒は動きに合わせて攻撃の速さで割らない（Tosoku。
			-- 鬼火を放った後の追う秒・止まる秒は飛ぶ物なので前から割らない）。当たりの形・威力・秒は開発の仮の値。
			-- 見た目（Enshutsu。#471。通常とチャージは #649 で炎の絵と筆に描き直し）は、青い炎の札と、濃い藍（Iro2）を下に敷いた青い筆
			-- （Iro）。猫の爪は箱の中の太い三本の爪痕、鬼火払いは扇の内の筆の弧とその上に点く炎、鬼火爆ぜは足もとへ落とした所から
			-- 噴き上がる炎、鬼火の輪は体の周りを巡って外へ弾ける炎。乱舞は頭上の鬼火と輪の内へ降る鬼火（Iro2 は白い芯）。描き手は
			-- src/client/KataEgaku/Kuon.luau、形の計算は KuonEnshutsu.luau。Kazu は払いの弧に点く炎・爆ぜる炎・巡る鬼火・頭上の鬼火の数
			-- （払いは 4、爆ぜは 5 まで。猫の爪では使わない）。猫の目と鬼火は判定を持たないので見た目の欄を持たない（印・火の玉・
			-- 落ちた所の炎は KataOkiService）。判定・威力・秒・動きは変えていない
			KariKuon = {
				-- 1 段目（猫の爪）。鬼火をまとった手で、踏み込んで引っ掻く。前の箱 8×6 なので、正面から外れて避ける
				KuonTsume = {
					Tosoku = true,
					Enshutsu = {
						Kind = "KuonTsume",
						Iro = { 90, 170, 255 },
						Iro2 = { 10, 18, 76 },
						Kazu = 3,
						Nobi = 0.08,
						Nokori = 0.22,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0,
					},
					Maai = 8,
					Weight = 5,
					YobiDosa = 0.4,
					Active = 0.1,
					Recovery = 0.25,
					Fumikomi = 1.5,
					Tsuibi = 20,
					Tsugi = "KuonHarai",
					Hits = {
						{
							Shape = { Kind = "Box", Range = 8, Width = 6 },
							Power = 1,
							Reaction = "Flinch",
							Knockback = 6,
						},
					},
				},
				-- 2 段目（鬼火払い）。手の鬼火を左から右へ払う。前の扇（半径 10・120 度）なので、背後へ回って避ける。続きだけで出す
				KuonHarai = {
					Tosoku = true,
					Enshutsu = {
						Kind = "KuonHarai",
						Iro = { 80, 150, 255 },
						Iro2 = { 12, 22, 84 },
						Kazu = 4,
						Nobi = 0.12,
						Nokori = 0.34,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0,
					},
					Maai = 10,
					Weight = 0,
					YobiDosa = 0.35,
					Active = 0.1,
					Recovery = 0.3,
					Fumikomi = 1,
					Tsuibi = 20,
					Tsugi = "KuonHaze",
					Hits = {
						{
							Shape = { Kind = "Sector", Radius = 10, Angle = 120 },
							Power = 1.1,
							Reaction = "Flinch",
							Tsuranuku = true,
							Knockback = 8,
						},
					},
				},
				-- 3 段目（鬼火爆ぜ）。鬼火を足元へ落として爆ぜさせ、足元の円（半径 9）を吹き飛ばす。予兆の 0.6 秒で円の外へ下がる。
				-- 後隙 0.9 秒が反撃の機会
				KuonHaze = {
					Tosoku = true,
					Enshutsu = {
						Kind = "KuonHaze",
						Iro = { 80, 150, 255 },
						Iro2 = { 12, 22, 84 },
						Kazu = 5,
						Nobi = 0.12,
						Nokori = 0.5,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0.15,
					},
					Maai = 9,
					Weight = 0,
					YobiDosa = 0.6,
					Active = 0.1,
					Recovery = 0.9,
					Hits = {
						{
							Shape = { Kind = "Ring", Inner = 0, Radius = 9, Height = 8 },
							Power = 1.2,
							Reaction = "Knockback",
							Knockback = 55,
							Futtobi = true,
						},
					},
				},
				-- チャージ（鬼火の輪）。鬼火を体の周りに集めて巡らせ（予兆の円 半径 12 が 1.2 秒）、外へ弾いて円の中を吹き飛ばす。
				-- 耐える。円の外へ出て避け、後隙 1.1 秒に反撃する。10 秒に 1 回まで。敵のガードの反撃にも選ばれる
				KuonOnibiWa = {
					Tosoku = true,
					Enshutsu = {
						Kind = "KuonOnibiWa",
						Iro = { 80, 150, 255 },
						Iro2 = { 12, 22, 84 },
						Kazu = 6,
						Nobi = 0.18,
						Nokori = 0.5,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0.2,
					},
					Charge = true,
					Maai = 10,
					Weight = 3,
					Machi = 10,
					HajimeMachi = 4,
					YobiDosa = 1.2,
					Active = 0.1,
					Recovery = 1.1,
					Taeru = true,
					Hits = {
						{
							Shape = { Kind = "Ring", Inner = 0, Radius = 12, Height = 8 },
							Power = 1.5,
							Reaction = "Knockback",
							Knockback = 55,
							Futtobi = true,
						},
					},
				},
				-- 猫の目の選択（久遠の忍術。#413 の PM判断 2026-12-10 08:34）。目を細めて相手の行く末を読み（予備動作 1.2 秒、体が
				-- 光る）、型を出し始めた時の相手の位置と速さから、予備動作の終わりに相手がいる所（30 より遠ければ 30 の所）へ赤い
				-- 円（半径 6）の印を置く。予備動作の終わりに円から鬼火の柱が噴き上がって吹き飛ばす。走り続ければ円に入り、止まって
				-- いれば足元に置かれるので、印を見て向きを変えるか円の外へ出る。予備動作の間にのけぞらせれば置かない。12 秒に 1 回
				KuonNekonome = {
					Tosoku = true,
					Maai = 30,
					Weight = 2,
					Machi = 12,
					HajimeMachi = 5,
					YobiDosa = 1.2,
					Active = 0.1,
					Recovery = 0.8,
					Hits = {},
					Oki = {
						Kind = "Yomi",
						Made = 30,
						Atari = {
							Shape = { Kind = "Ring", Inner = 0, Radius = 6, Height = 10 },
							Power = 1.4,
							-- 着弾の所に青白い火柱（#544。鬼火の玉より青くして、草の上で緑に見えないようにする）
							Mitame = "Hibashira",
							MitameIro = { 90, 165, 255 },
							Reaction = "Knockback",
							Knockback = 55,
							Futtobi = true,
						},
					},
				},
				-- 鬼火（久遠の武器。#413 の PM判断 2026-12-10 08:34）。掌に青白い鬼火を灯して放つ（予備動作 0.8 秒）。鬼火は 10/秒
				-- （プレイヤーの歩きより遅い）で相手を追い、相手に 2 まで寄るか放ってから 4 秒経つと止まり、その足元に赤い円（半径 6）
				-- の印を出して 1 秒後に落ちて爆ぜ、吹き飛ばす。放った後は久遠が別の型を出しても飛び続ける（久遠が倒れたら消える）。
				-- 追われている間は走って引き離し、印が出たら円の外へ出る。10 より近い相手には出さない。14 秒に 1 回
				KuonOnibi = {
					Tosoku = true,
					Maai = 40,
					MaaiUchi = 10,
					Weight = 2,
					Machi = 14,
					HajimeMachi = 6,
					YobiDosa = 0.8,
					Active = 0.1,
					Recovery = 0.6,
					Hits = {},
					Oki = {
						Kind = "Oi",
						Made = 60,
						Hayasa = 10,
						Oi = 4,
						Chikaku = 2,
						Kotei = 1,
						Tama = { Ookisa = 2, Iro = { 140, 210, 255 } },
						Atari = {
							Shape = { Kind = "Ring", Inner = 0, Radius = 6, Height = 10 },
							Power = 1.2,
							-- 着弾の所に青白い火柱（#544。鬼火の玉より青くして、草の上で緑に見えないようにする）
							Mitame = "Hibashira",
							MitameIro = { 90, 165, 255 },
							Reaction = "Knockback",
							Knockback = 55,
							Futtobi = true,
						},
					},
				},
				-- 乱舞（百鬼の鬼火）。鬼火を頭上に幾つも灯して溜め（予兆の円 半径 20 が 2 秒）、鬼火の群れを周りへ 0.3 秒おきに
				-- 6 回降らせ、最後に一斉に爆ぜて吹き飛ばす（無双の締めは吹き飛ばす決まり）。予兆の 2 秒のうちに円の外へ出る。
				-- 判定の終わりまで無敵。後隙 2 秒が反撃の機会。見た目（#549）は、青い炎の玉が空から絶え間なく降り、火柱が立つ
				KuonRanbu = {
					Tosoku = true,
					Enshutsu = {
						Kind = "KuonRanbu",
						-- 空から降る炎の色（#549。前の 140,210,255 は草の上で白く抜けた）
						Iro = { 80, 160, 255 },
						Iro2 = { 235, 250, 255 },
						Kazu = 6,
						Nobi = 0.12,
						Nokori = 0.15,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0.25,
					},
					Oto = {
						Furi = { Sound = "KinkyuKaihi", Volume = 0.25 },
						Saigo = { Sound = "ChargeKogeki", Volume = 0.5 },
					},
					Maai = 18,
					Weight = 1.5,
					Machi = 45,
					HajimeMachi = 30,
					YobiDosa = 2,
					Active = 1.8,
					Recovery = 2,
					Taeru = true,
					YochoNokoru = true,
					MusouHatsudo = true,
					Hits = {
						{
							Shape = { Kind = "Ring", Inner = 0, Radius = 20, Height = 8 },
							Delay = 0,
							Repeat = 6,
							Interval = 0.3,
							Power = 0.7,
							Reaction = "Flinch",
							Tsuranuku = true,
							Knockback = 4,
							Saigo = { Reaction = "Knockback", Knockback = 55, Futtobi = true },
						},
					},
				},
			},
		},
		-- キャラクターごとの、型の待ち（Machi と HajimeMachi）に掛ける倍率（#202）。型の表は岩爺（KariGanzi）と同じものを使い、
		-- 待ちだけを短くする（型 ID は増やさない。五の砦と七の砦の岩爺は変えない）。十一の砦の罠の岩爺 3 人は、乱舞（GanziShikkoku）を
		-- 45 秒おき → 18 秒おき、出てから最初の 1 回まで 30 秒 → 12 秒（3 人で 6 秒に 1 回ほど）。予兆 2.2 秒と当たりは変えない。
		-- 本人が 2026-11-28 に「強い値で」と決めた値（弱める候補は 0.5）
		MachiBairitsu = { KariGanziGen1 = 0.4, KariGanziGen2 = 0.4, KariGanziGen3 = 0.4 },
		-- 大技（MusouHatsudo の型）の予兆の記録を残す件数（#202 の計測用。窓口の DumpYochoRireki。3 人が 6 秒に 1 回ほど出して
		-- 約 6 分ぶん）。記録するだけで、型の抽選・待ち・予兆・当たりは変えない
		YochoRirekiMax = 60,
		-- 味方の人物の型（令・結・餡音・紫苑。#207・#332）。Kojin と同じく、ここに ID のある人物は Jonin と Shuryo の型の代わりに
		-- この型だけを出す（Kata.kojinOf・Kata.listOf・Kata.get）。人物ごとの型の定義はここ 1 つだけで、伊賀2 の付いてくる人物
		-- （TsuijuService → Tsuiju.kataListOf）も、伊賀3 の部隊の将（JoninKotaiService）も、同じ口（Kata.listOf）からこの表を読む
		-- （#332 の本人の依頼 2026-12-05「伊賀2と同じモーションにしてね」。表を写さない。前は Tsuiju 節の Kata の Kojin にあり、
		-- 付いてくる人物だけが読んでいた）。上の Kojin は敵軍の将の型の入れ物（はめ抜けの無双 Hamari・上忍どうしの見た目の型などの
		-- 決まりが掛かる。Hamari.spec.luau）なので、味方で出る人物の型は分けて置く。無双乱舞（MusouHatsudo。#696）もここに書くが、
		-- 味方で出る間は出さない（抽選は Kata.musouNashi を通り、出せるのは Hamari の表に出会いの ID のある敵の将だけ）。敵のガードの
		-- 反撃が選ぶ型の表（TekiGuard 節の Charge）にも入れない。型 ID は Jonin・Shuryo・Kojin・Kari と重ねない（MikataKojin.spec.luau）
		MikataKojin = {
			-- 伊賀2 の味方の 4 人（令・結・餡音・紫苑。#207 の本人の感想 2026-11-29「レイ、ゆい、あんね、しおんがあまり攻撃しない。
			-- ハヤテぐらい頑張ってほしい。モーションもしょぼい」）。人物ごとに、通常の 2 段（1 段目から Tsugi で続く）と、範囲のある
			-- チャージ（Charge。出したら Machi 秒は選ばない）を持つ。甲賀3 で敵の将として出す無双乱舞も持つ（#696・#697。
			-- 名前は …Ranbu。当たりはこのファイルの始めの togeBanaNoNarabi・kushiNoAme・hanaUzuNoWa）。
			-- 秒は書いたまま（Tosoku）で、モーション（Ugoki.luau の人物ごとの骨の動き）の長さと当たる時刻をこれに合わせる。
			-- 威力に掛ける攻撃力と当てる相手は、出す側が決める（型の表は同じ）。付いてくる人物（伊賀2。TsuijuService の kataGakari）は
			-- Tsuiju 節の Kata の KogekiKitei（10。威力 1 で下忍は 3 回）を掛け、敵軍の将へは型の威力を渡さず小さい威力のまま
			-- （Tsuiju.shoHeDamageOf。とどめはプレイヤー）。部隊の将（伊賀3。JoninKotaiService）は、ほかの上忍の個体と同じく将の
			-- Stats の Attack を掛ける。値はどれも仮
			-- 令・餡音・紫苑の見た目（Enshutsu。#614）は、操作キャラの技と同じ筆の層で描く（KataEgaku/FudeSo）。弧の角度・高さと描き始めは
			-- 骨の動きの刃の通り道に合わせる。濃さは操作キャラの筆と同じ（KataFude の TOUMEI）。普段のカメラの人混みの前でも読めるように、弧の
			-- 横の端は判定の箱より少し（1.5 スタッドまで）外へ出る（箱の中に収めた細い筆は、群れに隠れて読めなかった）。結は花吹雪（判定の Mitame）
			-- 令: 逆手の匕首。横に薙いで返し、チャージは回って周りを払う
			KariRei = {
				ReiNagi = {
					Tosoku = true,
					-- 見た目（#614。筆の層）。匕首の銀の一筆。右の上から左の下へ
					Enshutsu = {
						Kind = "FudeSo",
						Iro = { 238, 234, 255 },
						Iro2 = { 150, 118, 214 },
						Kazu = 1,
						Nobi = 0.09,
						Nokori = 0.16,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0,
						So = {
							{
								Hit = 1,
								Shu = "Fude",
								Men = "Yoko",
								Kara = 60,
								Made = -60,
								Katamuki = -26,
								Takasa = 3.6,
								Hankei = 6.8,
								Haba = 2,
								Hayame = 0.04,
								Nobi = 0.09,
								Nokori = 0.16,
							},
						},
					},
					Maai = 8,
					Weight = 5,
					YobiDosa = 0.3,
					Active = 0.1,
					Recovery = 0.2,
					Tsugi = "ReiKaeshi",
					Hits = {
						{
							Shape = { Kind = "Box", Range = 9, Width = 8 },
							Power = 1,
							Reaction = "Flinch",
							Knockback = 6,
						},
					},
				},
				ReiKaeshi = {
					Tosoku = true,
					-- 見た目（#614。筆の層）。左の下から右の上へ斬り返す
					Enshutsu = {
						Kind = "FudeSo",
						Iro = { 238, 234, 255 },
						Iro2 = { 150, 118, 214 },
						Kazu = 1,
						Nobi = 0.1,
						Nokori = 0.17,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0,
						So = {
							{
								Hit = 1,
								Shu = "Fude",
								Men = "Yoko",
								Kara = -60,
								Made = 60,
								Katamuki = 28,
								Takasa = 3.6,
								Hankei = 6.8,
								Haba = 2,
								Hayame = 0.05,
								Nobi = 0.1,
								Nokori = 0.17,
							},
						},
					},
					Maai = 10,
					Weight = 0,
					YobiDosa = 0.25,
					Active = 0.1,
					Recovery = 0.35,
					Hits = {
						{
							Shape = { Kind = "Box", Range = 9, Width = 9 },
							Power = 1.2,
							Reaction = "Flinch",
							Knockback = 10,
						},
					},
				},
				ReiMawari = {
					Tosoku = true,
					-- 見た目（#614。筆の層）。左回りに一周する
					Enshutsu = {
						Kind = "FudeSo",
						Iro = { 238, 234, 255 },
						Iro2 = { 150, 118, 214 },
						Kazu = 1,
						Nobi = 0.3,
						Nokori = 0.22,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0,
						So = {
							{
								Hit = 1,
								Shu = "Fude",
								Men = "Yoko",
								Kara = 50,
								Made = -310,
								Katamuki = -8,
								Takasa = 3.2,
								Hankei = 8.4,
								Haba = 2.2,
								Hayame = 0.1,
								Nobi = 0.3,
								Nokori = 0.22,
							},
						},
					},
					Charge = true,
					Maai = 8,
					Weight = 3,
					Machi = 6,
					HajimeMachi = 2,
					YobiDosa = 0.6,
					Active = 0.1,
					Recovery = 0.6,
					Hits = {
						{
							Shape = { Kind = "Ring", Inner = 0, Radius = 11, Height = 10 },
							Power = 1.8,
							Reaction = "Knockback",
							Knockback = 40,
							Futtobi = true,
						},
					},
				},
				-- 無双乱舞の人身御供（#697）。匕首を捧げて祈り、棘の花（離れる）・降る串（走り続ける）・花の渦（懐へ入る）を続けて呼び、
				-- 判定の終わりに自分の体力を最大の 1 割失って膝をつく（膝をついている後隙が、反撃の間）。抽選では出さない（Weight 0）。
				-- 出すのは TairyokuWaza の行のある出会いだけ。
				-- 当たりの時刻（予備動作の終わりから。秒）: 棘 0・0.8・1.6・2.4、串の影 2.8・3.6・4.4（0.85 後に落ちる）、渦 6.9・8.1。
				-- 避け方を切り替える間は、棘の終わりから 1 本目の串まで 1.25、最後の串から渦まで 1.65。渦の予兆は 1.5 で、最後の串が落ちて
				-- から出る（赤い輪の中では、足元の影が読めない）。動き（Ugoki の ReiRanbu）は同じ時刻に合わせてある
				ReiRanbu = {
					Tosoku = true,
					Enshutsu = {
						Kind = "TogeBana",
						Kasane = { "KushiAge", "HanaUzu", "Inori" },
						Iro = { 255, 244, 226 },
						Iro2 = { 214, 34, 54 },
						Kazu = 1,
						Nobi = 0.12,
						Nokori = 0.35,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0.25,
					},
					Oto = {
						Furi = { Sound = "KinkyuKaihi", Volume = 0.25 },
						Saigo = { Sound = "ChargeKogeki", Volume = 0.5 },
					},
					Maai = 22,
					Weight = 0,
					YobiDosa = 2.4,
					Active = 8.3,
					Recovery = 2.2,
					Taeru = true,
					MusouHatsudo = true,
					Daisho = 0.1,
					Hits = tsunageru(togeBanaNoNarabi(0, 1.2), { hanaUzuNoWa(6.9, 1.2, 2, 1.5) }),
					Oki = kushiNoAme(2.8, 0.9, 3),
				},
			},
			-- 結: 扇子であおいで花吹雪を前へ放つ（#208 の本人の依頼 2026-11-29「扇子をつかって花吹雪で攻撃する感じ。範囲大きめで」）。
			-- 通常は前方の広い扇形（半径 16・18）、チャージは全周の花吹雪（半径 20。咲耶の乱舞と同じ広さ）
			KariYui = {
				YuiAogi = {
					Tosoku = true,
					Maai = 14,
					Weight = 5,
					YobiDosa = 0.4,
					Active = 0.1,
					Recovery = 0.4,
					Tsugi = "YuiKaeshi",
					Hits = {
						{
							Shape = { Kind = "Sector", Radius = 16, Angle = 100 },
							Power = 1,
							Reaction = "Flinch",
							Knockback = 10,
							Mitame = "Hanafubuki",
						},
					},
				},
				YuiKaeshi = {
					Tosoku = true,
					Maai = 16,
					Weight = 0,
					YobiDosa = 0.35,
					Active = 0.1,
					Recovery = 0.45,
					Hits = {
						{
							Shape = { Kind = "Sector", Radius = 18, Angle = 120 },
							Power = 1.2,
							Reaction = "Flinch",
							Knockback = 14,
							Mitame = "Hanafubuki",
						},
					},
				},
				YuiHanafubuki = {
					Tosoku = true,
					Charge = true,
					Maai = 16,
					Weight = 3,
					Machi = 7,
					HajimeMachi = 2,
					YobiDosa = 0.8,
					Active = 0.1,
					Recovery = 0.7,
					Hits = {
						{
							Shape = { Kind = "Ring", Inner = 0, Radius = 20, Height = 10 },
							Power = 2,
							Reaction = "Knockback",
							Knockback = 45,
							Mitame = "Hanafubuki",
							Futtobi = true,
						},
					},
				},
				-- 無双乱舞（#696）。扇子を振るい、自分のまわりに花の渦を 3 回回す。渦の目（中心から 9 まで）には花が無い。間合いは目の外で
				-- 出し始める近さ（12 から外へ歩いても 1 つ目に間に合わず、懐へは 0.2 秒ほどで入れる）
				YuiRanbu = {
					Tosoku = true,
					Enshutsu = {
						Kind = "HanaUzu",
						Iro = { 255, 250, 235 },
						Iro2 = { 255, 190, 90 },
						Kazu = 1,
						Nobi = 0.12,
						Nokori = 0.3,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0.2,
					},
					Oto = {
						Furi = { Sound = "KinkyuKaihi", Volume = 0.3 },
						Saigo = { Sound = "ChargeKogeki", Volume = 0.5 },
					},
					Maai = 13,
					-- 3 人とも 6。1.5 では 1 回の抽選で約 16% しか選ばれず、45 秒戦っても約 3 割の人が見ないまま砦を落とす（#696）
					Weight = 6,
					Machi = 40,
					HajimeMachi = 15,
					YobiDosa = 1.8,
					Active = 2.6,
					Recovery = 1.8,
					Taeru = true,
					MusouHatsudo = true,
					Hits = { hanaUzuNoWa(0, 1.2, 3) },
				},
			},
			-- 餡音: 団子の串。突いて払い、チャージは串を足もとへ打ちつける影縫い（周りを払う）
			KariAnne = {
				AnneTsuki = {
					Tosoku = true,
					-- 見た目（#614。筆の層）。串の突きの筋。団子の白と緑
					Enshutsu = {
						Kind = "FudeSo",
						Iro = { 226, 244, 178 },
						Iro2 = { 116, 178, 78 },
						Kazu = 1,
						Nobi = 0.08,
						Nokori = 0.17,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0,
						So = {
							{
								Hit = 1,
								Shu = "Obi",
								Zenpo = 2,
								Takasa = 3.7,
								Ue = 4,
								Hankei = 10.6,
								Haba = 2.2,
								Senko = 2.8,
								Hayame = 0.03,
								Nobi = 0.08,
								Nokori = 0.17,
							},
						},
					},
					Maai = 9,
					Weight = 5,
					YobiDosa = 0.3,
					Active = 0.1,
					Recovery = 0.2,
					Tsugi = "AnneHarai",
					Hits = {
						{
							Shape = { Kind = "Box", Range = 11, Width = 6 },
							Power = 1,
							Reaction = "Flinch",
							Knockback = 6,
						},
					},
				},
				AnneHarai = {
					Tosoku = true,
					-- 見た目（#614。筆の層）。左の下から右の上へ払う
					Enshutsu = {
						Kind = "FudeSo",
						Iro = { 226, 244, 178 },
						Iro2 = { 116, 178, 78 },
						Kazu = 1,
						Nobi = 0.1,
						Nokori = 0.17,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0,
						So = {
							{
								Hit = 1,
								Shu = "Fude",
								Men = "Yoko",
								Kara = -62,
								Made = 62,
								Katamuki = 24,
								Takasa = 3.6,
								Hankei = 7,
								Haba = 2.1,
								Hayame = 0.05,
								Nobi = 0.1,
								Nokori = 0.17,
							},
						},
					},
					Maai = 10,
					Weight = 0,
					YobiDosa = 0.25,
					Active = 0.1,
					Recovery = 0.35,
					Hits = {
						{
							Shape = { Kind = "Box", Range = 9, Width = 10 },
							Power = 1.2,
							Reaction = "Flinch",
							Knockback = 10,
						},
					},
				},
				AnneKagenui = {
					Tosoku = true,
					-- 見た目（#614。筆の層）。頭の上から、串の刺さる前の地面へ。終わりの色は、足もとに広がる影の輪（Ugoki.KAGE_WA）の縁の紫
					Enshutsu = {
						Kind = "FudeSo",
						Iro = { 236, 226, 255 },
						Iro2 = { 120, 80, 190 },
						Kazu = 1,
						Nobi = 0.13,
						Nokori = 0.2,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0,
						So = {
							{
								Hit = 1,
								Shu = "Fude",
								Men = "Tate",
								Kara = 105,
								Made = -20,
								Katamuki = 30,
								Yaw = 10,
								Takasa = 1.8,
								Hankei = 6.4,
								Haba = 2.2,
								Hayame = 0.1,
								Nobi = 0.13,
								Nokori = 0.2,
							},
						},
					},
					Charge = true,
					Maai = 12,
					Weight = 3,
					Machi = 6,
					HajimeMachi = 2,
					YobiDosa = 0.6,
					Active = 0.1,
					Recovery = 0.6,
					Hits = {
						{
							Shape = { Kind = "Ring", Inner = 0, Radius = 12, Height = 10 },
							Power = 1.6,
							Reaction = "Knockback",
							Knockback = 30,
							Futtobi = true,
						},
					},
				},
				-- 無双乱舞（#696）。担いだ串を天へ突き上げ、相手の頭の上から団子の串を 5 本降らせる。当たりは続けて置く当たり（Oki）だけ
				AnneRanbu = {
					Tosoku = true,
					-- 溜めの終わりに串が空へ飛ぶ絵。降る串と影は Oki の Ochiru が描く
					Enshutsu = {
						Kind = "KushiAge",
						Iro = { 255, 226, 160 },
						Iro2 = { 255, 150, 178 },
						Kazu = 3,
						Nobi = 0.12,
						Nokori = 0.3,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0,
					},
					Oto = { Furi = { Sound = "KinkyuKaihi", Volume = 0.25 } },
					Maai = 20,
					-- 結の YuiRanbu と同じ理由（#696）
					Weight = 6,
					Machi = 40,
					HajimeMachi = 15,
					YobiDosa = 1.5,
					Active = 4.3,
					Recovery = 1.8,
					Taeru = true,
					MusouHatsudo = true,
					Hits = {},
					Oki = kushiNoAme(0, 0.9, 5),
				},
			},
			-- 紫苑: 鉤爪。右薙・左薙・両腕を交差させて左右へ開く薙ぎの 3 段。チャージは回りながら周りを掻き払う（野アザミ）。
			-- 通常は #602（わいへい 2026-12-22「通常は右薙、左薙、クロスして薙ぎみたいに」）で 2 段から 3 段にした。段の秒と型の間隔
			-- （Interval と IntervalRandom の半分）を合わせた時間あたりの威力は、2 段の時と同じ（2.0 ÷ 2.8 秒 → 2.7 ÷ 3.8 秒）
			KariShion = {
				ShionKaki = {
					Tosoku = true,
					-- 見た目（#614。筆の層）。右の爪の 3 本の跡。右から左へ
					Enshutsu = {
						Kind = "FudeSo",
						Iro = { 240, 240, 252 },
						Iro2 = { 116, 70, 170 },
						Kazu = 1,
						Nobi = 0.11,
						Nokori = 0.17,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0,
						So = {
							{
								Hit = 1,
								Shu = "Fude",
								Men = "Yoko",
								Kara = 58,
								Made = -58,
								Katamuki = -18,
								Takasa = 3.5,
								Hankei = 6.4,
								Haba = 1,
								Tsume = 3,
								Hayame = 0.04,
								Nobi = 0.11,
								Nokori = 0.17,
							},
						},
					},
					Maai = 7,
					Weight = 5,
					YobiDosa = 0.3,
					Active = 0.1,
					Recovery = 0.2,
					Fumikomi = 1,
					Tsugi = "ShionKaeshi",
					Hits = {
						{
							Shape = { Kind = "Box", Range = 8, Width = 8 },
							Power = 0.8,
							Reaction = "Flinch",
							Knockback = 6,
						},
					},
				},
				ShionKaeshi = {
					Tosoku = true,
					-- 見た目（#614。筆の層）。左の爪の 3 本の跡。左から右へ
					Enshutsu = {
						Kind = "FudeSo",
						Iro = { 240, 240, 252 },
						Iro2 = { 116, 70, 170 },
						Kazu = 1,
						Nobi = 0.11,
						Nokori = 0.17,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0,
						So = {
							{
								Hit = 1,
								Shu = "Fude",
								Men = "Yoko",
								Kara = -58,
								Made = 58,
								Katamuki = 14,
								Takasa = 3.4,
								Hankei = 6.4,
								Haba = 1,
								Tsume = 3,
								Hayame = 0.04,
								Nobi = 0.11,
								Nokori = 0.17,
							},
						},
					},
					Maai = 9,
					Weight = 0,
					YobiDosa = 0.3,
					Active = 0.1,
					Recovery = 0.2,
					Fumikomi = 1,
					Tsugi = "ShionKosa",
					Hits = {
						{
							Shape = { Kind = "Box", Range = 8, Width = 8 },
							Power = 0.8,
							Reaction = "Flinch",
							Knockback = 6,
						},
					},
				},
				ShionKosa = {
					Tosoku = true,
					-- 見た目（#614。筆の層）。前で交わった両の爪を、左右の上へ開く
					Enshutsu = {
						Kind = "FudeSo",
						Iro = { 240, 240, 252 },
						Iro2 = { 116, 70, 170 },
						Kazu = 1,
						Nobi = 0.11,
						Nokori = 0.2,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0,
						So = {
							{
								Hit = 1,
								Shu = "Fude",
								Men = "Yoko",
								Kara = -36,
								Made = 62,
								Katamuki = 22,
								Takasa = 3.6,
								Hankei = 6.4,
								Haba = 1,
								Tsume = 3,
								Hayame = 0.05,
								Nobi = 0.11,
								Nokori = 0.2,
							},
							{
								Hit = 1,
								Shu = "Fude",
								Men = "Yoko",
								Kara = 36,
								Made = -62,
								Katamuki = 22,
								Takasa = 3.6,
								Hankei = 6.4,
								Haba = 1,
								Tsume = 3,
								Hayame = 0.05,
								Nobi = 0.11,
								Nokori = 0.2,
							},
						},
					},
					Maai = 9,
					Weight = 0,
					YobiDosa = 0.4,
					Active = 0.1,
					Recovery = 0.5,
					Fumikomi = 1.5,
					Hits = {
						{
							Shape = { Kind = "Box", Range = 8, Width = 10 },
							Power = 1.1,
							Reaction = "Flinch",
							Knockback = 8,
						},
					},
				},
				ShionAzami = {
					Tosoku = true,
					-- 見た目（#614。筆の層）。両の爪を頭の上から前の地面へ掻き下ろす跡と、当たりの届く所まで広がる輪
					Enshutsu = {
						Kind = "FudeSo",
						Iro = { 240, 240, 252 },
						Iro2 = { 116, 70, 170 },
						Kazu = 1,
						Nobi = 0.12,
						Nokori = 0.2,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0,
						So = {
							{
								Hit = 1,
								Shu = "Fude",
								Men = "Tate",
								Kara = 100,
								Made = -20,
								Katamuki = 16,
								Yaw = 20,
								Takasa = 1.8,
								Hankei = 6,
								Haba = 1,
								Tsume = 3,
								Hayame = 0.1,
								Nobi = 0.12,
								Nokori = 0.2,
							},
							{
								Hit = 1,
								Shu = "Fude",
								Men = "Tate",
								Kara = 100,
								Made = -20,
								Katamuki = -16,
								Yaw = -20,
								Takasa = 1.8,
								Hankei = 6,
								Haba = 1,
								Tsume = 3,
								Hayame = 0.1,
								Nobi = 0.12,
								Nokori = 0.2,
							},
							{
								Hit = 1,
								Shu = "Kami",
								Takasa = 1.2,
								Hankei = 10,
								Haba = 2,
								Nobi = 0.16,
								Nokori = 0.22,
							},
						},
					},
					Charge = true,
					Maai = 8,
					Weight = 3,
					Machi = 6,
					HajimeMachi = 2,
					YobiDosa = 0.55,
					Active = 0.1,
					Recovery = 0.6,
					Hits = {
						{
							Shape = { Kind = "Ring", Inner = 0, Radius = 10, Height = 10 },
							Power = 1.8,
							Reaction = "Knockback",
							Knockback = 40,
							Futtobi = true,
						},
					},
				},
				-- 無双乱舞（#696）。両の爪を地面へ突き立て、棘の花を体の近くから外へ順に咲かせる。斜めの 4 方向は花の咲かない道
				ShionRanbu = {
					Tosoku = true,
					Enshutsu = {
						Kind = "TogeBana",
						Iro = { 170, 110, 225 },
						Iro2 = { 96, 44, 150 },
						Kazu = 1,
						Nobi = 0.12,
						Nokori = 0.35,
						Gamen = 0,
						GamenByo = 0,
						Yure = 0.25,
					},
					Oto = {
						Furi = { Sound = "KinkyuKaihi", Volume = 0.25 },
						Saigo = { Sound = "ChargeKogeki", Volume = 0.5 },
					},
					Maai = 18,
					-- 結の YuiRanbu と同じ理由（#696）
					Weight = 6,
					Machi = 40,
					HajimeMachi = 15,
					YobiDosa = 2,
					Active = 2.6,
					Recovery = 1.8,
					Taeru = true,
					MusouHatsudo = true,
					Hits = togeBanaNoNarabi(0, 1.2),
				},
			},
		},
		-- 仮の役の試験用の型（#194 の PM判断 2026-11-20 11:45。伊賀2 の襲来側 3 人の「その人らしい動き」の候補を、元に戻せる形で見る）。
		-- 既定では誰も出さない。窓口 SetKariKata on の間だけ、Yaku の仮の役が今の型（2026-11-24 からは上の Kojin の人物の通常・チャージ・乱舞。
		-- 前は Jonin の共通の型）に加えて抽選と敵のガードの反撃で出す。UseKata では切ったままでもその仮の役に 1 回ずつ出せる。
		-- ここの 4 つは Kojin へ移していない（Kojin は予備動作のある型と、はめの無双 1 つの決まり。Hamari.spec.luau。変わり身は予備動作 0 秒）。
		-- - 秒は攻撃の速さで割らない（Tosoku）。動きは人物ごとに作った骨の動き（Ugoki.luau。2026-11-23。前は公開済みの写しの区間）で、
		--   動きの長さは 3 つの秒の合計、当たる時刻は YobiDosa に合わせて作ってある（Ugoki.spec.luau が確かめる）
		-- - 予兆・当たりの形・威力・間合い・重みは今の型からの借り物で、新しい当たりの値は無い（借りた元と同じ値。Kata.spec.luau が
		--   確かめる）。効果もその人の技の効果ではない（召喚獣・数珠・変わり身の効果はまだ無い）。新しい値は、狐白の変わり身の候補の
		--   横への移動（Kawashi。判定も無敵も無い位置取りだけ。PM判断 2026-11-20 13:45）の 4 つ
		Kari = {
			Yaku = {
				KariSakuya = "Sakuya",
				KariSakuyaAto = "Sakuya",
				KariGanzi = "Ganzi",
				KariGanziAto = "Ganzi",
				KariGanziGen1 = "Ganzi",
				KariGanziGen2 = "Ganzi",
				KariGanziGen3 = "Ganzi",
				KariKohaku = "Kohaku",
				KariKohakuAto = "Kohaku",
				-- 伊賀3 の甲賀軍の岩爺と咲耶（同じ人物の別の出会い。#159）
				KariGanziJo = "Ganzi",
				KariSakuyaJo = "Sakuya",
				-- 伊賀3 の 4 段の倒せない強敵（狐白の体。#249）
				KariKohakuJo = "Kohaku",
			},
			-- 入れている間、咲耶と岩爺の仮の役は右手の代役の忍者刀を見えなくする（#194 の PM判断 2026-11-20 13:45。投げと術の
			-- 振りかぶりで刀が頭の上に上がって見えた）。切ると元に戻す。見た目だけで、今の刀の型（袈裟斬りなど）も刀なしで振る。
			-- 狐白は刀の人物なので持ったまま
			BukiNashi = { Sakuya = true, Ganzi = true },
			-- 出撃したときから入れておくステージ（#194 の PM追記 2026-11-23、本人の試遊「共通モーションを割り当てただけでなく、
			-- 人物ごとの個別モーションを実際に組み込む」）。伊賀2 の新しい配置では、咲耶の投げと口寄せ・岩爺の術・狐白の変わり身を
			-- 通常の出撃で抽選に入れる。型の秒・予兆・当たり・間合い・重み・変わり身の距離は変えていない（咲耶の口寄せの予兆
			-- 0.9 秒と変わり身の 10 スタッド・0.4 秒は、人の操作での確認待ちのまま）。窓口 SetKariKata off で前の型だけに戻せる
			-- 伊賀3 の甲賀の城の岩爺と咲耶（#159）も、伊賀2 と同じ人物の型を出す
			Stage = { Iga2Shin = true, Iga3 = true },
			Kata = {
				Sakuya = {
					-- 投げ（動きは Ugoki.luau の咲耶の Nage。2.1 秒）。右手を離す 0.62 秒に手裏剣を 1 枚飛ばす。秒は前に借りていた
					-- 公開済みの写し（id393 の 1.0〜3.1 秒）のままで、新しい動きをこの秒に合わせて作った。
					-- 借りた元は Jonin の Shurikenuchi（飛び道具・間合い・重み・壁に遮られる。秒だけクリップに合わせた）
					KariSakuyaNage = {
						Tosoku = true,
						Maai = 24,
						Weight = 2,
						YobiDosa = 0.62,
						Active = 0.1,
						Recovery = 1.38,
						Saegirareru = true,
						Hits = {
							{
								Shape = { Kind = "Line", Length = 30, Width = 3, Speed = 90 },
								Power = 1,
								Reaction = "Flinch",
								Knockback = 6,
								Mitame = "Shuriken",
							},
						},
					},
					-- 口寄せの候補（動きは Ugoki.luau の咲耶の Kuchiyose。1.87 秒。秒は前に借りていた id127 の 0.93〜2.8 秒のまま）。
					-- 手が地面に着く 0.9 秒に自分の周りの円。身振りとタイミングを
					-- 見るだけで、召喚獣は出ない。借りた元は Jonin の Senpu（円・威力・間合い・重み）。
					-- 予兆は、手を上げた溜めの途中から叩くまでの 0.9 秒（旋風と同じ。#194 の PM判断 2026-11-20 13:45 の仮説 0.8〜0.9 秒。
					-- 前は 0.4 秒で避ける間が無かった）。後隙は、立ち上がる途中で切って 0.87 秒（前は 1.133 秒。旋風は 0.8 秒）。Motions.luau
					KariSakuyaKuchiyose = {
						Tosoku = true,
						-- 足もとから舞い上がる桜の花びらと、当たりで広がる筆の輪（#557。描き手は KataEgaku/SakuyaKuchiyose.luau）
						Enshutsu = {
							Kind = "SakuyaKuchiyose",
							Iro = { 255, 170, 205 },
							Iro2 = { 255, 215, 230 },
							Kazu = 0,
							Nobi = 0.2,
							Nokori = 0.5,
							Gamen = 0,
							GamenByo = 0,
							Yure = 0,
						},
						Charge = true,
						Maai = 6,
						Weight = 2,
						YobiDosa = 0.9,
						Active = 0.1,
						Recovery = 0.87,
						Hits = {
							{
								Shape = { Kind = "Sector", Radius = 9, Angle = 360 },
								Power = 1.8,
								Reaction = "Knockback",
								Knockback = 55,
								Futtobi = true,
							},
						},
					},
				},
				Ganzi = {
					-- 術の候補（動きは Ugoki.luau の岩爺の Jutsu。2.7 秒。秒は前に借りていた id125 の 0〜2.7 秒のまま）。
					-- 両手を合わせて念じ、両腕を広げ切る 1.87 秒に自分の周りの円。
					-- 数珠と最終の効果はまだ無い。借りた元は Shuryo の Daichiwari（円・威力・間合い・重み・判定の終わりまで踏ん張る）。
					-- 帯（Shogekiha）でなく円にしたのは、溜めが 1.87 秒あり、半径 14 の円の外へ歩いて出られる長さ（大地割りは割って 1.2 秒）だから
					KariGanziJutsu = {
						Tosoku = true,
						Enshutsu = {
							Kind = "Genjutsu",
							Iro = { 255, 120, 255 },
							Iro2 = { 120, 80, 255 },
							Kazu = 6,
							Nobi = 0.2,
							Nokori = 0.35,
							Gamen = 0.8,
							GamenByo = 0.8,
							Yure = 0.35,
						},
						Charge = true,
						Maai = 8,
						Weight = 3,
						YobiDosa = 1.87,
						Active = 0.1,
						Recovery = 0.73,
						Taeru = true,
						Hits = {
							{
								Shape = { Kind = "Sector", Radius = 14, Angle = 360, Height = 10 },
								Power = 2.2,
								Reaction = "Knockback",
								Knockback = 55,
								Futtobi = true,
							},
						},
					},
				},
				Kohaku = {
					-- 変わり身の短い動作の候補（動きは Ugoki.luau の狐白の Kawarimi。1.2 秒。秒は前に借りていた id384 の 0〜1.2 秒のまま）。
					-- 片手の印を結び、沈んで横へ抜けるだけで、判定・予兆・
					-- 無敵は無い（予備動作 0 秒で体も光らせない）。間合いと重みは Jonin の Kesagiri と同じ（近い相手の前で出す）。
					-- 横への移動（Kawashi。#194 の PM判断 2026-11-20 13:45「短く見える横への回避・位置取り」。前はその場で回るだけに見えた）は、
					-- 踏み出すコマ（0.25 秒。クリップの腰が動き始める）から 0.4 秒で 10 スタッド（秒速 25。上忍の歩き 14 より速く、
					-- 袈裟斬りの箱の幅 7 の外へ出る長さ）。向きは相手の方を向いた体の左（クリップの足の運びが左前）で、左に動ける距離が
					-- Saitei より短ければ右、右も短ければ動かない（Kawarimi.luau）。壁・門・道の障壁・足元の端は越えない（FumikomiDosa.reach）
					KariKohakuKawarimi = {
						Tosoku = true,
						Maai = 7,
						Weight = 4,
						YobiDosa = 0,
						Active = 0,
						Recovery = 1.2,
						Kawashi = { Kyori = 10, Hajime = 0.25, Jikan = 0.4, Saitei = 4 },
						Hits = {},
					},
				},
				-- 奥義の共通の仕組み（#693）を 1 つの型で確かめる試験用の型。人物でないので役（Yaku）に結び付けず、窓口の
				-- SetTairyokuWaza で持たせた将だけが出す。順に出る予兆の輪 3 つ（内から外へ）→ 続けて置く当たり 5 つ → 中が安全な輪
				-- （YochoMae）→ 代償 1 割。人物の見た目と動きは無く、威力は弱い
				Shiken = {
					KariOugiShiken = {
						Tosoku = true,
						Maai = 20,
						Weight = 0,
						YobiDosa = 1.5,
						Active = 6,
						Recovery = 2,
						Taeru = true,
						MusouHatsudo = true,
						Daisho = 0.1,
						Hits = {
							{
								Shape = { Kind = "Ring", Inner = 0, Radius = 6, Height = 8 },
								YochoMae = 1,
								Power = 0.2,
								Reaction = "Flinch",
								Knockback = 4,
							},
							{
								Shape = { Kind = "Ring", Inner = 6, Radius = 12, Height = 8 },
								Delay = 0.6,
								YochoMae = 1,
								Power = 0.2,
								Reaction = "Flinch",
								Knockback = 4,
							},
							{
								Shape = { Kind = "Ring", Inner = 12, Radius = 18, Height = 8 },
								Delay = 1.2,
								YochoMae = 1,
								Power = 0.2,
								Reaction = "Flinch",
								Knockback = 4,
							},
							{
								Shape = { Kind = "Ring", Inner = 8, Radius = 20, Height = 8 },
								Delay = 5.7,
								YochoMae = 1.2,
								Power = 0.2,
								Reaction = "Knockback",
								Knockback = 55,
								Futtobi = true,
							},
						},
						Oki = {
							Kind = "Ashimoto",
							Made = 30,
							Delay = 2,
							Repeat = 5,
							Interval = 0.5,
							Kotei = 0.8,
							Atari = {
								Shape = { Kind = "Ring", Inner = 0, Radius = 4, Height = 10 },
								Power = 0.2,
								Reaction = "Flinch",
								Knockback = 4,
							},
						},
					},
				},
			},
		},
		-- はめの見張り（#108 の PM判断 2026-11-03 07:30。値は PM の試しの仮説で、本人の実プレイで直す。決まりは Hamari.luau）。
		-- プレイヤーの攻撃の反応で動けない秒の合計が Genkai に達し、前にはめで出してから型の Machi 秒たっていたら、Kata を1回用意する
		-- （普段の抽選で出した分は数えない）。用意の間は飛ばされ直さず、
		-- 倒れていても今すぐ立って出し、判定の終わりまで無敵（本人 2026-11-03）。続けて Kaiho 秒動けたら合計を 0 に戻す（通常のコンボは
		-- Hirumi 節の踏ん張りで解放されて、ここに来ない）。Kigen は、用意から切れるまでの秒（飛んでいる間と、相手の気絶が明けるのを待つ間より長く）。
		-- Todoku は、相手がこの距離より離れていたら出さずに用意をやめる距離（判定の一番外の半径。Hamari.spec.luau）。
		-- 型（Kojin）を持つキャラクターは全員ここにも書く（Hamari.spec.luau が確かめる）
		Hamari = {
			Karma = { Kata = "KarmaMusou", Genkai = 8, Kaiho = 0.75, Kigen = 6, Todoku = 28 },
			Aun = { Kata = "AunKyojin", Genkai = 8, Kaiho = 0.75, Kigen = 6, Todoku = 20 },
			Atoza = { Kata = "AtozaOmagatoki", Genkai = 8, Kaiho = 0.75, Kigen = 6, Todoku = 36 },
			-- 伊賀2 の襲来側 3 人（#194 の本人の試遊 2026-11-24）。見張りの値はカルマと同じで、Todoku は乱舞の円の半径。
			-- 七の砦の 2 度目の出会い（…Ato）は同じ値を使う（このファイルの終わりで写す）
			KariSakuya = { Kata = "SakuyaRanbu", Genkai = 8, Kaiho = 0.75, Kigen = 6, Todoku = 20 },
			KariKohaku = { Kata = "KohakuRanbu", Genkai = 8, Kaiho = 0.75, Kigen = 6, Todoku = 16 },
			KariGanzi = { Kata = "GanziShikkoku", Genkai = 8, Kaiho = 0.75, Kigen = 6, Todoku = 20 },
			-- 伊賀3 の甲賀の敵将（#251）。Todoku は大技の円・扇の半径
			KariOto = { Kata = "OtoUsagi", Genkai = 8, Kaiho = 0.75, Kigen = 6, Todoku = 20 },
			KariUka = { Kata = "UkaKyubi", Genkai = 8, Kaiho = 0.75, Kigen = 6, Todoku = 22 },
			KariOen = { Kata = "OenIto", Genkai = 8, Kaiho = 0.75, Kigen = 6, Todoku = 22 },
			-- コンガ・イズナ（#279）。Todoku は帯・直線の長さ
			KariKogaBan2 = { Kata = "KongaTosshin", Genkai = 8, Kaiho = 0.75, Kigen = 6, Todoku = 26 },
			KariKogaBan4 = { Kata = "IzunaKudagitsune", Genkai = 8, Kaiho = 0.75, Kigen = 6, Todoku = 36 },
			-- 伊賀4 のイチヤ（#412）。Todoku は乱舞の円の半径
			KariIchiya = { Kata = "IchiyaRanbu", Genkai = 8, Kaiho = 0.75, Kigen = 6, Todoku = 18 },
			-- 伊賀4 の瀬織（#414）。Todoku は乱舞の円の半径
			KariSeori = { Kata = "SeoriRanbu", Genkai = 8, Kaiho = 0.75, Kigen = 6, Todoku = 18 },
			-- 伊賀4 の孫市（#409）。Todoku は乱舞の円の半径
			KariMagoichi = { Kata = "MagoichiRanbu", Genkai = 8, Kaiho = 0.75, Kigen = 6, Todoku = 20 },
			-- 伊賀4 の弁天（#410）。Todoku は乱舞の円の半径
			KariBenten = { Kata = "BentenRanbu", Genkai = 8, Kaiho = 0.75, Kigen = 6, Todoku = 20 },
			-- 伊賀4 の凪紗（#411）・久遠（#413）。Todoku は乱舞の円の半径
			KariNagisa = { Kata = "NagisaRanbu", Genkai = 8, Kaiho = 0.75, Kigen = 6, Todoku = 20 },
			KariKuon = { Kata = "KuonRanbu", Genkai = 8, Kaiho = 0.75, Kigen = 6, Todoku = 20 },
			-- 甲賀1 のゴコウ（#591）。Todoku は乱舞の円の半径
			KariGoko = { Kata = "GokoRanbu", Genkai = 8, Kaiho = 0.75, Kigen = 6, Todoku = 18 },
			-- 甲賀2 のシンラ（#662）。Todoku は締めの円の、体の前の一番遠い所
			KariShinra = { Kata = "ShinraRanbu", Genkai = 8, Kaiho = 0.75, Kigen = 6, Todoku = 16.5 },
			-- 甲賀3 の敵の紫苑・餡音・結（#696）。出会いの ID だけに書く（味方で出る KariShion・KariAnne・KariYui には書かない。行の無い
			-- 将は乱舞を抽選しない）
			KariShionIga = { Kata = "ShionRanbu", Genkai = 8, Kaiho = 0.75, Kigen = 6, Todoku = 22 },
			KariAnneIga = { Kata = "AnneRanbu", Genkai = 8, Kaiho = 0.75, Kigen = 6, Todoku = 26 },
			KariYuiIga = { Kata = "YuiRanbu", Genkai = 8, Kaiho = 0.75, Kigen = 6, Todoku = 26 },
			-- 甲賀3 の金鬼（#703）。Todoku は金遁の締めの円の半径
			KariKanaOniIga = { Kata = "KanaOniKinton", Genkai = 8, Kaiho = 0.75, Kigen = 6, Todoku = 26 },
			-- 甲賀3 の石舟斎。Todoku は大典太乱舞の外の円の半径
			KariSekishusaiIga = { Kata = "SekishusaiOdentaRanbu", Genkai = 8, Kaiho = 0.75, Kigen = 6, Todoku = 24 },
		},
		-- 体力で 1 度だけ出す型（#693。決まりは KataOugi.luau）。キーは出会いのキャラクター ID で、同じ人物の同じ型の表を使う別の
		-- 出会い（味方で出るステージなど）には効かない。行の無い ID は今までどおり
		TairyokuWaza = {
			-- 甲賀3 の令（#697）。敵で出る出会いの ID だけに書く（味方で出る KariRei は撃たない）。令には Hamari の行を書かない（一度きりの型
			-- なので、はめの抜けには使えない）。Todoku は棘の届く所（23.5）の少し内
			KariReiIga = { Kata = "ReiRanbu", Wariai = 0.3, Todoku = 22 },
		},
		-- 逢魔刻の夕闇の色。値は見た目の仮で、判定には関係しない。Todoku は AggroRange と同じ（狙われる距離で色が付く）
		OmagatokiMitame = {
			Iro = { 255, 165, 125 },
			Akarusa = -0.12,
			Kontorasuto = 0.12,
			Azayaka = -0.15,
			Nobi = 0.8,
			Modori = 0.8,
			YameModori = 0.3,
			Todoku = 50,
		},
		-- 岩爺の幻術 漆黒が本丸を闇にする見た目（#299。伊賀3 の総大将の岩爺の乱舞だけ。Stages.luau の kataYami）。溜め 2.2 秒の
		-- うち 1.6 秒で暗くなり、締めの当たりの後 1.2 秒で晴れる。予兆の円（光る部品）と自分の周りは読める暗さに留める
		-- （値は見た目の仮。本人が遊んで直す）
		YamiMitame = {
			Iro = { 150, 120, 215 },
			-- 明るさ −0.3・コントラスト 0.2 では、普段の戦い（下忍と味方の将がいる本丸）で、壁と自分の明かりの外の体が黒く
			-- つぶれて輪郭が読めなかった（#305 の Studio 2026-12-05）。色を掛けて暗くするのは残し、つぶれない値へ
			Akarusa = -0.16,
			Kontorasuto = 0.1,
			Azayaka = -0.45,
			Nobi = 1.6,
			Modori = 1.2,
			YameModori = 0.5,
			Todoku = 140,
			HerasuBai = 0.5,
			-- 自分の周りの明かりは、足もとの予兆の円（半径 20 前後）とそばの下忍・味方の将まで届かせる（#305。前は 1.4・30）
			Jibun = { Iro = { 225, 205, 255 }, Hikari = 2.2, Todoku = 44 },
			-- 天守の光は、塗りと明かりだけでは北向きの通常のカメラの端に写るだけだった（#299 の画）。天守の上から空へ立つ柱
			-- （Hashira）と、天守から闇にしている将の頭上へ注ぐ帯（Obi）を足す（#305。値は見た目の仮）
			Tenshu = {
				Iro = { 170, 90, 255 },
				Nuri = 0.35,
				Hikari = 6,
				Todoku = 60,
				Hashira = { Takasa = 320, Haba = 16, Tomei = 0.25 },
				-- 帯の先は将の頭のすぐ上（26 では、将のそばで戦う通常のカメラの上の外に出て、帯が画面に入らなかった）
				Obi = { Takasa = 9, MotoHaba = 14, SakiHaba = 5, Tomei = 0.3 },
			},
			-- 闇の間は、足元の予兆の線を太く明るくして縁を足す（#318。紫に染まった地面と下忍の群れの中で、紫がかった細い線が
			-- 沈んでいた）。闇の明るさ（上の値）は変えない。値は見た目の仮（画面で合わせる前）
			Yocho = { Futosa = 2, Akarusa = 1.5, Fuchi = 1 },
		},
		-- 足元の予兆を闇と景色で読みやすくする共通の値（#318。YochoMitame.luau）。縁は予備動作の体の光と同じ黄白で、低い画質でも
		-- 読めるよう光のにじみに頼らず色と幅で見せる。値は見た目の仮（画面で合わせる前）
		YochoMitame = {
			Jogen = { Futosa = 3, Akarusa = 2 },
			Kizami = 10,
			Fuchi = { Iro = { 255, 240, 170 }, Haba = 0.5, Tomei = 0.1, BoMaze = 0.5 },
		},
		-- 結の花吹雪の見た目（#208 の本人の依頼 2026-11-29「扇子をつかって花吹雪で攻撃する感じ。範囲大きめで」）。判定の扇形・輪の
		-- 端まで、花びらが舞って落ちる。値は見た目の仮で、判定には関係しない。
		-- 花びら（Hanabira）は、花びらの形の薄い部品を各端末が舞わせる（本人の試遊 2026-11-29「花びらがもう少しちゃんとして派手に」。
		-- 画像は上げない。HanabiraController）。きらめきの粒（Kazu・WaKazu。Combat/Vfx.hanafubuki の発生器 1 つ）は、花びらの間の
		-- 光として少しだけ残す。スマホで重ければ Hanabira の Kazu・WaKazu・TouchBai を減らす（実機は本人が見る）
		Hanafubuki = {
			Kazu = 14,
			WaKazu = 28,
			Jumyo = 0.8,
			Okisa = 0.9,
			Takasa = 3,
			Ochiru = 10,
			Iro = { 255, 150, 190 },
			Iro2 = { 255, 225, 235 },
			Hanabira = {
				Kazu = 70,
				WaKazu = 130,
				TouchBai = 0.6,
				Jumyo = 1.7,
				Dasu = 0.25,
				Uchi = 0.35,
				Uki = 2.6,
				Yure = 1.6,
				Kie = 0.3,
				Mawari = 7,
				Nagasa = 0.95,
				Haba = 0.62,
				Atsumi = 0.07,
				Saidai = 420,
				Iro = { 255, 95, 165 },
				Iro2 = { 255, 165, 205 },
				Usui = 0.15,
			},
		},
		-- 体の頭の上へ光の粒が昇る見た目（#410。祝詞の間の鉄砲隊。Vfx.noboruHikari）。頭の少し上から細く昇って消える金の粒で、
		-- 地面には何も描かない。値は見た目の仮（画面で合わせる前）
		NoboruHikari = {
			Takasa = 3.2,
			Rate = 12,
			Jumyo = { 0.8, 1.3 },
			Hayasa = { 3, 5 },
			Okisa = 0.45,
			Hirogari = 20,
			KaradaMax = 12,
		},
		-- 狐火の光る玉の見た目（#293。イズナの管狐の弾）。青白い芯の玉を薄い光の玉で包み、光と尾と火の粉を付ける。芯は判定の直線の
		-- 太さ（4）より細くして、玉が通る所の外では当たらないように見せる。値は見た目の仮で、判定には関係しない
		Kitsunebi = {
			Shin = 1.5,
			Soto = 2.6,
			ShinIro = { 215, 240, 255 },
			SotoIro = { 90, 170, 255 },
			SotoTomei = 0.6,
			Hikari = { Iro = { 120, 190, 255 }, Akarusa = 3, Todoku = 14 },
			O = { Haba = 1.4, Byo = 0.22, Iro = { 190, 230, 255 }, SakiIro = { 60, 120, 255 }, Tomei = 0.15 },
			Kona = {
				Rate = 60,
				Jumyo = { 0.25, 0.45 },
				Hayasa = { 1, 4 },
				Okisa = 0.9,
				Iro = { 130, 195, 255 },
				Tomei = 0.25,
			},
		},
		-- 三味線の音の波の見た目（#488 #649。弁天の通常 1・2 段目は幅 3.5、3 段目は 5、チャージは 8）。大きな音符の絵が、金と朱の筆の弧を
		-- 引き連れて飛ぶ。音符は後ろのカメラで操作キャラの左右と頭の上を抜ける所に置く。値は見た目の仮で、判定には関係しない
		Otonami = {
			Kijun = 3.5,
			Hiraku = 0.06,
			Hajime = 0.45,
			Kie = 0.2,
			Temae = 0.85,
			Hado = {
				Hiraki = 0.8,
				Takasa = 2,
				Sori = 0.6,
				Sage = 0.6,
				Futosa = 0.55,
				Toumei = 0.05,
				Hikari = 0.1,
				Kasane = {
					{ Bai = 1, Aida = 0, Iro = { 235, 165, 50 } },
					{ Bai = 0.66, Aida = 0.5, Iro = { 215, 60, 38 } },
				},
				Shita = { Haba = 1.45, Iro = { 52, 26, 14 }, Toumei = 0.3 },
				TemaeHaba = 0.9,
				Chikai = { 8, 13 },
			},
			Onpu = {
				Mae = 0.8,
				Iro = { 255, 186, 48 },
				Iro2 = { 255, 84, 52 },
				Kumi = {
					{
						Haba = 3.5,
						Okisa = 2.5,
						Narabi = {
							{ Koma = 1, Yoko = -1, Ue = 0.5, Katamuki = 10 },
							{ Koma = 2, Yoko = 1, Ue = 0.6, Katamuki = -10, Shu = true },
						},
					},
					{
						Haba = 5,
						Okisa = 3,
						Narabi = {
							{ Koma = 3, Yoko = -1, Ue = 0.35, Katamuki = 8 },
							{ Koma = 2, Yoko = 1, Ue = 0.45, Katamuki = -10, Shu = true },
							{ Koma = 1, Yoko = 0.1, Ue = 1.05, Katamuki = -4, Bai = 0.9 },
						},
					},
					{
						Haba = 8,
						Okisa = 4.5,
						Narabi = {
							{ Koma = 3, Yoko = -1, Ue = 0.25, Katamuki = 8 },
							{ Koma = 2, Yoko = 1, Ue = 0.35, Katamuki = -10, Shu = true },
							{ Koma = 1, Yoko = -0.3, Ue = 0.95, Katamuki = 6, Shu = true, Bai = 0.9 },
							{ Koma = 4, Yoko = 0.6, Ue = 1, Katamuki = -6, Bai = 0.9 },
						},
					},
				},
				TemaeHaba = 0.65,
				Chikai = { 7, 11 },
			},
		},
		-- 宙に書いて飛ばす漢字一字の見た目（#487。イチヤのチャージ）。字の横の広がり（大きさ 4 で 2 ほど）は判定の直線の幅 7 の
		-- 半分より狭い。書くのは予備動作 1.2 秒の始めの 0.12〜0.65 秒（動き UgokiIchiya の IchiyaOmoji の書く手と同じ秒）。値は見た目の仮で、
		-- 判定には関係しない
		Moji = {
			Okisa = 4,
			Futosa = 0.5,
			Mae = 3,
			Ue = 1.5,
			KakuHajime = 0.12,
			KakuByo = 0.53,
			Tomei = 0.05,
			IroNami = MOJI_NIJI,
			-- 明朝体（Roblox の Noto Serif JP。わいへい 2026-12-15「「伝」の時は明朝体にしたほうがいい」）
			Shotai = "rbxassetid://12187369639",
		},
		-- 地面から噴き上がる衝撃の見た目。値は見た目の仮で、判定には関係しない。1回の板は列ごとに Kazu 枚まで（輪は2列まで）
		Funshutsu = {
			Takasa = 12,
			Kankaku = 5,
			Kazu = 12,
			RetsuHaba = 8,
			Ume = 0.7,
			Nokori = 0.5,
			Okure = 0.15,
			Iro = { 255, 120, 60 },
			-- 体と周りを隠さない濃さ（#108 の PM判断 2026-11-04 07:34。前の 0.25 は画面を覆った）
			Toumei = 0.55,
		},
		-- 当たりの所に立つ火柱の見た目（#544）。値は見た目の仮で、判定には関係しない。部品は 1 回 12（柱 6 本 × 外と芯）
		Hibashira = {
			Futosa = 0.6,
			Takasa = 12,
			Kazu = 5,
			MawariFutosa = 0.34,
			MawariTakasa = 7.5,
			MawariKyori = 0.62,
			Okure = 0.05,
			Nokori = 0.5,
			Kona = 16,
			Iro = { 255, 140, 60 },
			Shin = { 255, 255, 255 },
			Mejirushi = 1.5,
		},
	},

	-- 交戦。部隊どうしの押し合いの損害を Kosen.luau で計算する
	Kosen = {
		StartDistance = 30, -- 敵味方の部隊がこの距離（スタッド）まで近づくと交戦を始める
		-- 相手の拠点を攻める部隊は、交戦が始まっても、一番近い守備の部隊までこの距離（スタッド）になるまで中へ進みながら戦う（#644）
		SemekomiTomaru = 10,
		Zensenhaba = 10, -- 一度に刃を交えられる兵数の上限
		ReserveWeight = 0.3, -- 前線の後ろに控える兵1人が押す力に加わる割合
		ShikiEffect = 0.01, -- 士気の差 1 あたりの押す力の増減の割合
		ShikiHoseiMin = 0.3, -- 士気の差による押す力の倍率の下限
		ShikiHoseiMax = 2, -- 士気の差による押す力の倍率の上限
		LossRate = 0.02, -- 押す力 1 が相手に与える 1 秒あたりの損害（兵数）
		MaxStep = 0.5, -- 1 回に進める時間の上限（秒）。長い経過時間はこの幅に刻んで計算する
		-- 軍ごとの強さの倍率。味方軍は敵軍よりやや弱くする。交戦の計算（遠くの交戦と、近くの交戦の出ていない兵どうし）の
		-- 押す力に掛ける。近くで斬り合う個体どうしの1撃には掛けない（Zensen 節の GunStrength）。
		-- この差は残す（#217 の PM判断 2026-11-30（本人 2026-11-30「おすすめですすめていいよ」）。理由は「プレイヤーが主役」）
		GunStrength = {
			Mikatagun = 0.9,
			Tekigun = 1,
		},
		-- 両軍の上忍がいる部隊どうしの交戦では、上忍同士も戦う。攻撃される将の体が出ている間は数えない（#650。Kosen.joninDataNerai）
		JoninPower = 0.6, -- 上忍同士の戦いで、1秒あたりに与えるダメージの技の倍率（攻撃を相手の防御で軽減し、士気の差の倍率を掛ける）
		JoninShikiThreshold = 20, -- 味方軍の上忍が敵の上忍を削れる、部隊の士気の差の下限。敵軍の上忍に条件は無い
	},

	-- 部隊の交戦で上忍どうしが戦う間の、個体の見た目だけの型（#102 の PM判断 2026-11-12 22:54。決まりは KosenFuri.luau）。
	-- プレイヤーを相手にしていない個体が、上忍同士の戦いの相手の個体が今の体の向きの正面（ShomenKakudo）にいて、今までの型の
	-- 間合いに入っていれば、近くで振る型を 1 動作ずつ見た目だけ出す。相手の方へは向き直さない（体の向きは敵のガードの正面の判定が
	-- 読むので、見た目のために書かない。#102 の PM判断 2026-11-13 09:42）。損害・待ち・位置・向きは変えない（PM の未検証の仮の値）
	KosenFuri = {
		Enabled = false, -- 出すか（窓口の SetKosenFuri on で切り替えて見比べる。描画での見比べが済むまで既定は無効）
		Ma = 1, -- 1 動作を出し終えてから、次を出すまでの秒数
		MaRandom = 1, -- 次を出すまでの秒数に、0 からこの秒数までを乱数で足す（全員が同時に振らない）
		ShomenKakudo = 30, -- 今の体の向きから左右この角度（度）の内に相手がいるときだけ振る（向き直さない）
	},

	-- 交戦中の部隊の下忍の個体どうしの戦い（個体戦。#89 の PM判断 2026-10-21）。出ている個体は、交戦の相手の部隊の近くの
	-- 個体へ歩いて斬り合い、相手が倒れたら次の相手へ移る。見えている個体は交戦の計算（Kosen 節）に入れず、個体どうしの攻撃で
	-- 倒れた分だけ兵数を減らす。相手の選び方と受け持ちの分け方は Kotaisen.luau にある
	Zensen = {
		-- 個体が攻める相手を探す距離（スタッド）。交戦を始める距離（Kosen 節の StartDistance 30）と下忍の広がり
		-- （GeninKotai 節の Spread 10）の和
		SearchRange = 40,
		KeepRange = 50, -- 選んだ相手がこの距離（スタッド）より離れたら選び直す（追いかけ回さない）
		-- 選んでから（最後に攻撃が届く距離に入ってから）この秒数のあいだ届く距離に入れなければ、その相手を外して選び直す
		GiveUp = 6,
		-- 1体の相手を同時に狙える個体の数（自分を狙う相手でも同じ）。1 なら1対1の斬り合いの組を作る。組に入れなかった個体は加勢する
		MaxPerAite = 1,
		-- 加勢（#645。本人 2026-12-25「余ってるやつもターゲット持って1対多で戦って多い方が有利な方に」）。1体の相手に、斬り合いの相手と
		-- 加勢とプレイヤーを合わせて KaseiPerAite まで付く。狙われている数 1 につき KaseiOmomi スタッド遠い相手とみなして選ぶ（近くの、
		-- まだ少ない相手へ散る）
		KaseiPerAite = 3,
		KaseiOmomi = 12,
		-- 兵数の割に、斬り合える見えている兵が相手より少ない側の1撃に掛ける倍率の上限（#645。倍率は Kotaisen.hikaeBai）。6 倍で1撃が 18 になり、
		-- 下忍を 2 回で倒す
		HikaeKogekiMax = 6,
		-- 個体どうしの1回の攻撃のダメージ。下の GunStrength と、交戦の押す力と同じ支配エリア・士気の差の倍率と、上の
		-- HikaeKogekiMax までの倍率を掛ける。下忍の体力（Genin 節の MaxHealth 30）なら、どの倍率も 1 の時は両軍とも 10 回（20 秒ほど）で倒れる（交戦の計算の
		-- 前線の兵1人より速く倒すが、プレイヤーより目立たない）
		Damage = 3,
		-- 個体どうしの1撃に掛ける軍ごとの強さの倍率。#89 の PM判断 2026-10-22 09:45 で、交戦の計算の倍率（Kosen 節の
		-- GunStrength。味方軍 0.9）を使わず両軍 1 で試す。味方軍 0.9 だと1撃が 2.7 で、下忍を倒す回数が敵軍 10 回・味方軍 12 回に
		-- 開き、同じ条件の1対1でも敵軍がほぼ勝つため（模擬で 200 回中 199 回）。士気・支配エリアの倍率は今までどおり掛ける。
		-- 遠くの交戦（交戦の計算）は味方軍 0.9 のまま
		GunStrength = {
			Mikatagun = 1,
			Tekigun = 1,
		},
		AttackInterval = 1.5, -- 個体どうしの攻撃の間隔（秒）
		AttackRandom = 1, -- 攻撃の間隔に、0 からこの秒数までを乱数で足す（個体がそろって振らないように）
		-- 交戦中の敵軍の個体は、この距離（スタッド。個体の位置から測る）までのプレイヤーを狙う（攻撃トークンに従う）。
		-- 追ってくる個体からこの距離より離れると、個体どうしの戦いへ戻る。攻撃トークンを受け取れる距離（KogekiToken 節の Range）
		-- 以下にする
		AggroRange = 15,
	},

	-- 下忍の個体のモーションの再生（#88）。モーションの ID は Motions.luau の Genin にあり、EnemyService が個体の Animator で流す。
	-- 待機と移動は体の水平の速さで選び、攻撃と被弾の反応はその上に重ねる
	GeninMotion = {
		Interval = 0.1, -- 待機と移動のモーションを、体の水平の速さで選び直す間隔（秒）
		MoveThreshold = 1, -- 体の水平の速さ（スタッド/秒）がこれを超えたら移動のモーションにする（Roblox 標準の Animate は 0.75）
		-- 移動のモーションの体が止まってから、待機のモーションに移るまでの秒数。考える間隔（EnemyAI 節の AITickInterval）ごとの
		-- 歩き直しの間の短い止まりで、走りを流し直さないよう、考える間隔より長くする
		IdleDelay = 0.3,
		-- 移動のモーション（Ninja パックの走り）を等速で流したときに、足の運びが合う歩く速さ（スタッド/秒）。歩く速さとこの値の
		-- 比の速さで流す（下忍の歩く速さ 12 なら 0.75 倍）。Roblox 標準の Animate が移動の速さを割る値 16 から始め、
		-- 足が滑って見えたら合わせる
		RunSpeed = 16,
		LocomotionFade = 0.2, -- 待機と移動のモーションを切り替えるときに、重ねて移る秒数（Roblox 標準の Animate と同じ）
		ActionFade = 0.1, -- 攻撃と被弾の反応のモーションを始めるときと止めるときに、重ねて移る秒数
		AttackEndFade = 0.25, -- 攻撃のモーションの区間の終わりから待機と移動へ戻るときに、重ねて移る秒数（骨の体の斬りは振り切った所で止めるので、すぐ戻すと腕が跳ねる）
		-- 吹き飛び・打ち上げのモーションからダウンのモーションへ移るときに、重ねて移る秒数（ほかの移り方は ActionFade）。
		-- 重ねると、着地で仰向けに回した体に飛ぶ反りが足される見込み（Motions.geninReactionFadeOf）。0.1 と比べる仮の値
		LandFade = 0,
	},

	-- 部隊。配置の構成（拠点・つながり・部隊）は Haichi.luau にあり、移動の計算は Butai.luau にある
	Butai = {
		Speed = 12, -- 部隊が目的地へ進む速さ（スタッド/秒）。下忍の歩く速さに合わせる
		MoveInterval = 0.5, -- 部隊の位置を進める間隔（秒）
		JoninGekihaShiki = 15, -- 率いる上忍が倒されたときに、残った部隊の士気をずっと下げる量
		Heisu = {
			-- 伊賀第1ステージの仮版（#179）。将が率いる兵力は、本人の「敵の武将の兵数を1.5倍。味方の武将の兵数を1.2倍」（#117 の
			-- PM判断 2026-11-04 09:02）で、前の実効値（敵 45・60、味方 30・40）に1度だけ掛けた数にする（敵 45 は 67.5 で 68）。
			-- 敵軍の数は下の HeisuBairitsu を掛ける前の値で、Teki1・2・6 は 68、本陣の首領の配下 Teki3 は 90、将のいない守備
			-- Teki4・5・7・8・9 は据え置きの 45 で始まる。味方軍は Mikata1・3 が 36、本陣の首領の配下 Mikata2 が 48
			Iga1 = {
				Mikata1 = 36,
				Mikata2 = 48,
				Mikata3 = 36, -- 左（竹林）に足した将
				Teki1 = 45,
				Teki2 = 45,
				Teki3 = 60,
				Teki4 = 30,
				Teki5 = 30,
				Teki6 = 45, -- 左（崖上）に足した将
				Teki7 = 30, -- 左の崖上の守備
				Teki8 = 30, -- 中央の峠の中腹の守備
				Teki9 = 30, -- 右の水源の守備
			},
			-- 伊賀1・敗北確認（#134）。兵数は伊賀第1ステージの仮版の前の値（将の増量と HeisuBairitsu の前）のままにし、上忍を足して
			-- 攻めさせるだけにする。負けの確かめ方に合わせて伊賀第1ステージとは別に直せるよう、表を分ける
			Iga1Haiboku = {
				Mikata1 = 30,
				Mikata2 = 40,
				Teki1 = 30,
				Teki2 = 30,
				Teki3 = 40,
				Teki4 = 30,
				Teki5 = 30,
			},
			-- 伊賀1・軍団の帳簿（#181 の試作で作った比較用の定義）。通常の伊賀1と比べるため、兵数は伊賀第1ステージの仮版と同じ
			-- （伊賀1の敵軍の HeisuBairitsu は掛けない）
			Iga1Gundan = {
				Mikata1 = 36,
				Mikata2 = 48,
				Mikata3 = 36,
				Teki1 = 45,
				Teki2 = 45,
				Teki3 = 60,
				Teki4 = 30,
				Teki5 = 30,
				Teki6 = 45,
				Teki7 = 30,
				Teki8 = 30,
				Teki9 = 30,
			},
			-- 伊賀2 の新しい配置の灰箱（#159 の PM判断 2026-11-20。Haichi.luau の Iga2Shin）。仮の数で、通しで遊んでから決め直す。
			-- 味方拠点を攻める咲耶・狐白（各 120）は、味方拠点の開始時の守備（120）以上にする
			-- （孤立した攻略の部隊は、兵数が守備の兵数以上でないと攻めに出ず「戦力不足」で待つ。Hoshin.luau の再接続。
			-- 2026-11-20 の Studio で、30 対 守備 40 のとき二の砦から動かなかった）
			-- 敵軍の将は再出撃しない（Stages.luau の tekiSaikiNashi。#159 の PM判断 2026-11-21、本人「敵の兵力はかなり
			-- 多くしつつ、イベント以外で再出撃しない」）。予備兵はここに置いた数と同じだけ持ち、増援で合流する（#536。
			-- Gundan 節の YobiheiRateStage）。2026-12-13 までは予備兵 0 で、その前は将に兵数の 2 倍の予備兵（再起と
			-- 増援）があった。砦の守備は、伊賀1 と同じく耐久が 0 になるまで無償で補充される（本人 2026-11-21 夜「無限に出て
			-- ほしい。じゃないと落とせない」。同じ日の夕方に補充を止めたのを戻した）。
			-- 両軍の開始時の兵と段の効果で出る兵を、どれも 2 倍にした（#159 の PM判断 2026-11-22、本人「敵味方、兵力二倍に
			-- しといて」。この表の数は 2 倍にした後の値で、重ねて掛けない。HeisuBairitsu は使わない）。敵軍は開始時 1100
			-- （前は 550。うち将の咲耶・狐白は 240）、段の効果で +300・+240・+280（前は +150・+120・+140）。味方軍の守備は
			-- ハヤテの陣 40・味方拠点 120（前は 20・60）。付いてくる 4 人の部隊は Tsuiju 節の Butai の Heisu（40。前は 20）。
			-- 個体の上限・味方軍の枠（GeninKotai 節）、守備の補充（Kyoten 節の Shubi・ShubiMokuhyo・HojuMachi）、砦の耐久、
			-- 人数で足す加勢の上忍の兵（KaseiJonin 節）は変えていない
			-- 砦の耐久（80。本陣 300。五の砦は Kyoten 節の StageTaikyu で 200）は、範囲の中で敵の下忍が 1 人倒れるたびに 1 減る。
			-- 2 倍にしてからは、開始時の守備（80〜120。七の砦 160）だけで耐久に届き、五の砦（守備 100 + 出会い 240）と七の砦
			-- （守備 160 + 出会い 280）は、出会いの兵が尽きる前に落ちうる（落ちると範囲の中の敵軍の部隊は敗走で消え、将は残る。
			-- 門は将の撃破で開くので進行は変わらない）。耐久は PM判断で据え置き。値はどれも仮
			-- 砦の守備（Teki1〜Teki11）は、2026-11-28 に 1.5 倍にした（#203 の本人の依頼 2026-11-27「敵兵は結構多めにしてください」。
			-- 薙ぎ倒す相手としての数で、下忍 1 人の強さは変えない）。前の値は 80・80・120・120・100・120・160・80・100・100・120
			-- （合計 1180 → 1770）。将の部隊（咲耶・狐白・追手・岩爺たち）は変えていない（将のいる砦は個体の上限で頭打ちで、
			-- 増やしても見える数は変わらず、味方軍の部隊との交戦だけが重くなる）。個体の上限は GeninKotai 節の MaxKotaiStage で
			-- このステージだけ 200。砦の耐久（80。範囲の中の下忍 1 人で 1 減る）は据え置きなので、砦が落ちるまでの撃破の数は同じ
			-- 2026-11-29 に、砦の守備（Teki1〜Teki11）をどれも 45 にした（#205 の本人の言葉「敵拠点に行ったときにやたら
			-- 敵拠点兵がでてきて気持ちが悪い」「伊賀1と違う点があればやめてほしい」。伊賀1 の将のいない守備 30 × 1.5 と同じ数）。
			-- 前の値は 120・120・180・180・150・180・240・120・150・150・180（合計 1770 → 495）。個体の上限も 160 に戻した。
			-- 将の部隊・段の効果で出る兵・味方軍の兵・砦の耐久・補充の決まりは変えていない。上の行の 2 倍・1.5 倍は砦の守備には
			-- もう掛かっていない
			Iga2Shin = {
				Mikata1 = 40,
				Mikata2 = 120,
				TekiSakuya = 120,
				TekiKohaku = 120,
				Teki1 = 45,
				Teki2 = 45,
				Teki3 = 45,
				Teki4 = 45,
				Teki5 = 45,
				Teki6 = 45,
				Teki7 = 45,
				Teki8 = 45,
				-- 終盤の延長（2026-11-27）の九・十・十一の砦の守備と、十一の砦の罠の 3 人。守備は七の砦までの並びに
				-- 合わせた仮の値、罠の 3 人（岩爺が 3 人。幻術）は七の砦の岩爺（TekiGanziAto）と同じ
				Teki9 = 45,
				Teki10 = 45,
				Teki11 = 45,
				TekiOite1 = 100,
				TekiOite2 = 100,
				TekiOite3 = 100,
				TekiGanzi = 120,
				TekiGoei1 = 60,
				TekiGoei2 = 60,
				TekiGanziAto = 120,
				TekiSakuyaAto = 80,
				TekiKohakuAto = 80,
				TekiWana1 = 120,
				TekiWana2 = 120,
				TekiWana3 = 120,
				-- 無限の追手（#212。Dankai.luau の oiteMugen）の名の無い上忍の枠。追手（TekiOite1〜3）と同じ 100。出るたびに
				-- この数（出し直しも同じ）。咲耶と狐白の出し直しの兵数は OiteMugen 節の Heisu
				TekiMugen1 = 100,
				TekiMugen2 = 100,
			},
			-- 伊賀3「甲賀の城 総攻め」の骨組み（#159 の PM判断 2026-12-03 14:20。Haichi.luau の Iga3）。どれも仮の数で、遊んで決める。
			-- 味方軍は本人の確定（2026-12-03）の仮の値: ハヤテ直属 200（本陣の守備。首領ハヤテは本陣にとどまる）・カルマ 150・
			-- 令 200・結 150（西の手）・アトザ 400（大手）・アウン 250・餡音 150・紫苑 100（東の手）で、合計 1600。
			-- 将の部隊には、この数の 2 倍の予備兵が付く（Gundan 節の YobiheiRate。伊賀1 と同じ決まり）。
			-- 敵軍（甲賀）は開発の仮の数（本人・PM の指定なし）。開始時は拠点の守備 13（奥曲輪の 3 つ +260 を含む。#340）と咲耶の
			-- 部隊と本丸の守備の 2 隊目（TekiGanziJo。首領の岩爺が率いていた兵。#265）で 1320、段の効果で
			-- 出る兵が +160（於兎・宇迦）・+300（門の前の将 3 人）、窮地の伏兵が +500（2 段の 2 隊 #339 と、5 段の奥曲輪の
			-- 大伏兵の 3 隊 #343）、大伏兵で出るおえんが +60（前は開始時から大手曲輪にいた）。
			-- 将のいない拠点の守備 13 隊（TekiZensen〜TekiHonmaru）は、下の HeisuBairitsu の 2 倍の後で伊賀1・伊賀2 と同じ 45 に
			-- なるよう 22.5 にした（#388。本人 2026-12-07「兵力はふやしていいのだが、湧き方は増やさないほうがいいかも」。前は 60〜100 で
			-- 2 倍の後 120〜200、合計 2040。近づくと画面の上限まで湧き続けた）。将の部隊・TekiGanziJo・段で出る隊・窮地の伏兵は 2 倍のまま。
			-- 「将のいない守備は 45」を共通の 1 か所の決まりにしなかったのは、同じ形（敵軍・上忍なし・防衛・拠点の所属）の部隊に
			-- 伊賀1 の本陣の首領の配下（Teki3 の 90）・伊賀4・試験用ステージの守備も入り、ステージごとの印が要って表と変わらないから
			Iga3 = {
				MikataHonjin = 200,
				MikataKarma = 150,
				MikataRei = 200,
				MikataYui = 150,
				MikataAtoza = 400,
				MikataAun = 250,
				MikataAnne = 150,
				MikataShion = 100,
				TekiZensen = 22.5,
				TekiChikurin = 22.5,
				TekiSawa = 22.5,
				TekiNishi = 22.5,
				TekiOte = 22.5,
				TekiHigashi = 22.5,
				-- 奥曲輪の守備（#340。曲輪と同じ。#388 で 45 に）
				TekiOkuNishi = 22.5,
				TekiOkuNaka = 22.5,
				TekiOkuHigashi = 22.5,
				TekiNinomaru = 22.5,
				TekiNinomaruNishi = 22.5,
				TekiNinomaruHigashi = 22.5,
				TekiHonmaru = 22.5,
				TekiSakuyaJo = 120,
				TekiGanziJo = 180,
				TekiOto = 80,
				TekiUka = 80,
				TekiOen = 60, -- おえん（#270 の PM判断「兵 60」）
				TekiBan1 = 100,
				TekiBan2 = 100,
				TekiBan3 = 100,
				TekiBan4 = 100,
				TekiNise = 40,
				-- 窮地（#339）の伏兵の頭の部隊（囲む伏兵の兵数。敵軍の倍率で 2 倍になり、西も東も 200）。同じ手の味方の
				-- 3 部隊がそろって伏兵と交戦しても（データの計算）、将が倒れる前に伏兵が尽きない数に
				-- する（操作キャラが救いに行かなければ救えなかったになる。50・40 では 3 部隊が 48 秒で伏兵を倒し切った。
				-- Kyuchi.spec.luau）。仮の値
				-- 近くで体が見えている間は、囲む兵の多くが味方の将の技で倒れるとみられ、兵を増やしても延びない（#651 の実測。操作
				-- キャラが 80 離れて見ているだけで、兵 200 は 61 秒、400 は 66 秒で尽きて救えたになった）
				TekiKyuchi1 = 100,
				TekiKyuchi2 = 100,
				-- 5 段（奥曲輪）の大伏兵（#343）の伏兵の頭の部隊（2 段の 2 つと同じ数。倍率で 200 ずつ）。仮の値
				TekiKyuchi3 = 100,
				TekiKyuchi4 = 100,
				TekiKyuchi5 = 100,
			},
			-- 試験用ステージ。率いる上忍のいる部隊は 30、本陣の守備は 40
			Test = {
				Mikata1 = 30,
				Mikata2 = 40,
				Teki1 = 30,
				Teki2 = 30,
				Teki3 = 40,
			},
		},
		-- 開始時の兵力の倍率（#134 の PM判断 2026-10-24・本人の追加の感想「第一ステージの敵兵力を1.5倍」）。ステージ ID と軍の名前で
		-- 引き、無いステージと軍は 1。上の Heisu の部隊の兵数（配置兵）に掛けて四捨五入し（Haichi.heisuOf。配置・帳簿・増援の定員が
		-- 同じ数を使う）、予備兵はその兵数から Gundan 節の YobiheiRate で出す（予備兵にもう一度掛けない）。部隊の無い守備の軍団の
		-- 予備兵（守備の上限 × (1 + YobiheiRate)）にも掛ける（Gundan.fromHaichi）。守備の上限と目標（Kyoten 節の Shubi・
		-- ShubiMokuhyo）・増援の便（Zoen 節）・敵将・拠点の耐久・再出撃の兵力（PartySize 節の Heiryoku）には掛けない
		HeisuBairitsu = {
			-- 伊賀第1ステージの敵軍だけ。開始時の敵軍の帳簿は配置 519・予備 1173 の 1692（予備兵の倍率 2 の時の数。
			-- #534 で倍率 5 になり、合計 3384。上の Heisu に掛けた数と、その 2 倍の予備兵、
			-- 峠のふもとの部隊の無い守備の予備兵 135）
			Iga1 = { Tekigun = 1.5 },
			-- 伊賀3 の敵軍は 2 倍（#321 の本人の依頼 2026-12-05「敵兵力、今の2倍ぐらいにして良い」）。部隊の兵数は 1720 → 3440
			-- （開始時 1120 → 2240、段で出る隊 600 → 1200。後から足した窮地の伏兵 200 → 400 は数えていない。#339）。門の前の将の隊は 100 → 200。
			-- 画面に出る下忍の数の上限（GeninKotai 節の MaxKotai）は変えない
			Iga3 = { Tekigun = 2 },
		},
	},

	-- 方針。上忍が部隊を率いて、配置で決めた方針（攻略・防衛・救援）に沿って目的地を決める。判断は Hoshin.luau にある
	Hoshin = {
		Interval = 2, -- 方針を判断し直す間隔（秒）
		-- 置物（攻城兵器・罠の置物）へ向かう部隊が止まる、置物の中心からの距離（スタッド。#291）。兵器の箱（10 × 10）に将の体が
		-- 埋まらない広さで、壊せる物を遠くで押す力が届く距離（Heiki 節の KogekiKyori 30）より近い
		OkimonoTemae = 12,
		-- 攻城兵器を護衛する部隊（守りに来る隊。#346 の本人の依頼 2026-12-05「アトザが衝車を護衛しつつ、コンガと戦うように」）が
		-- とどまる、兵器からの半径（スタッド）。この外にいる間は交戦を切り上げて兵器へ向かい、内に着いてから戦う。止まる場所
		-- （OkimonoTemae 12）より広い。仮の値
		GoeiHankei = 25,
		-- 護衛する部隊が兵器のそばにいる間、兵器からこの距離（スタッド）の内に来た相手の部隊と交戦を始める（交戦を始める距離
		-- Kosen 節の StartDistance 30 の外でも。兵器を削る距離 Heiki 節の KogekiKyori 30 と同じ）。仮の値
		GoeiAiteKyori = 30,
		-- 迎え撃つ防衛の部隊が、担当の拠点の中心からこの距離（スタッド）の内にいれば相手へまっすぐ、外なら担当の拠点へ道に沿って向かう。
		-- 迎え撃つ相手は、この距離でなく拠点の範囲の中に入った部隊（#644）
		GeigekiDistance = 120,
		-- 持ち場で待つ部隊（配置の mochiba。#367）が迎え撃つ相手の部隊の、持ち場からの距離の上限（スタッド）。交戦を始める
		-- 距離（Kosen 節の StartDistance 30）より少し広いだけにする: 持ち場は味方の待つ拠点の
		-- そば（伊賀3 の搦手番は竹林の中心から約 96）なので、待つ間に拠点の中心まで出て行かない。仮の値
		MochibaGeigeki = 40,
		ShoMokuhyoDistance = 160, -- 戦線の部隊が段の目標の将へ向かう、戦線の今の拠点の中心からの距離（スタッド。#274。仮）
		-- 段の目標の将へ向かうのは、将の部隊の兵が、自分の戦線の部隊の兵の合計にこの値を掛けた数より少ない時だけ（#274 の PM判断
		-- 2026-12-04 20:05。仮。部隊を失った将へはいつも向かう）
		ShoMokuhyoHeiHi = 1.0,
		-- 道に沿って進む隊と、追手の oikake（Oikake.luau。#682）は、つながりの道（拠点の中心と経由点を結んだ線）からこの距離
		-- （スタッド）の内にいれば道の上とみなす。甲賀2 の退き道の谷の半幅 56 より広く、1 列目の東の谷の縁から退き道までの約 85 より狭い
		-- （隣の谷を道の上と取り違えない）。仮の値
		MichiHanare = 75,
		-- 救援が要る拠点（攻める軍がいる自分の軍の拠点）の、耐久の上限に対する割合の上限。
		-- 救援の部隊が向かう拠点と、プレイヤーの救援数を数える拠点に使う
		KyuenRate = 0.8,
		-- 孤立・撤退・部隊を失った上忍（#102 の PM判断 10/20。判断の順は Hoshin.luau の冒頭）。見直す仮の値
		-- - 孤立した攻略の部隊: つなぎ直す相手の拠点を攻める → 足りなければ担当か近い自分の軍の拠点へ下がって待つ → その場で待つ
		-- - 攻め先（相手の本陣か通常拠点）の後方を失った部隊: 迂回路で撤退 → 帰り道を開く最初の相手の拠点を突破（戦力は比べない。
		--   中にいる攻め先は突破の拠点にならない） → その場で待つ
		-- - 部隊を失った上忍: 本陣からの道のりが近い安全な通常拠点 → 安全な本陣 → その場で待つ
		-- 孤立した攻略の部隊が、つなぎ直すための相手の拠点を攻めるのは、兵数がその拠点の守備の兵数のこの倍以上のとき。
		-- 1 なら同数で攻める（守備の補充は孤立した側に無く、相手は補充されうる。撤退ばかりなら下げ、無謀に全滅するなら上げる）
		SaisetsuzokuRate = 1,
		-- 部隊を失った上忍が合流する拠点を安全とみなす、相手の部隊のデータからの距離（スタッド）。攻める軍が範囲の中にいる拠点も
		-- 危険。再出撃の危険の距離（Stage 節の SaishutsugekiButaiKiken）と同じ値から始める
		AnzenDistance = 90,
		-- 撤退か突破で動き出した部隊が交戦と順番待ちから離れた後、離れた相手（交戦の相手・手前の交戦中の相手・元の攻め先の中の
		-- 相手）と交戦を始めない秒数。部隊の速さ（Butai 節の Speed 12）で 72 スタッド。ほかの相手とはふだんどおり交戦する。
		-- 行き先へ動いている間は、方針の判断の間隔（Interval 2）ごとにこの秒数を延ばすので切れない（元の交戦の相手に捕まり直さない。
		-- #102 の PM判断 2026-10-21 19:51）。着いた後・経路なしで待つ間・突破の拠点の中で攻める間は延ばさず、この秒数で切れる
		RidatsuTime = 6,
		-- 待たずに攻める部隊（配置の matanai。#704）が、行き先の拠点の外で敵の部隊と組み、出撃メンバーが遠くにいる（体の出る距離
		-- Jittaikaken.DisappearRadius より遠い）まま、この秒数が過ぎたら、交戦を切り上げて行き先へ進む。遠くの交戦は兵の減りが
		-- 遅く（Enkei.Bai）、増援も来るので決着しない（通しの記録で、於兎の隊が一の砦のそばに約 290 秒いた）。仮の値
		KiriageTime = 15,
		-- 待たずに攻める部隊（matanai。#705）が、閉じた門の前で開くのを待つ、壁の線からの距離と、後ろに並ぶ隊の間（スタッド）。門の内で
		-- 戦う出撃メンバーから、体の出る距離（Jittaikaken.AppearRadius 120）に先頭の隊が入り、開いた時に走り込む所が見える。水路の口の
		-- 岩（壁から南へ約 22）と篝火（約 33）に、横へ移る隊が掛からない。仮の値
		MonMaeKyori = 40,
		MonMaeKan = 24,
		-- 攻め先（相手の本陣か通常拠点）の後方を失ったら撤退する軍。敵軍の攻略の部隊だけ（味方軍へは広げない。#102 の PM判断 10/20 の
		-- 範囲。通常拠点を攻める間は 2026-10-21 19:51 の PM判断で足し、範囲は本陣攻めと同じにそろえた）
		TettaiGun = {
			Tekigun = true,
		},
	},

	-- 拠点の耐久と制圧。範囲の中でその拠点の軍の下忍が倒れると耐久が減り、0 で相手の軍に制圧される。計算は Kyoten.luau にある
	Kyoten = {
		-- 伊賀1の仮版の道（上面 0.1）と広場（上面 0.15）の板を、0.03 と 0.05 へ下げる。体は当たり判定のある床（0）に立つので、
		-- 板の分だけ足が埋まって見えた（#86 の PM判断 2026-11-02 17:42。全員・全拠点で同じ）。プレースの板は置いたままにする
		YukaSage = {
			Michi = 0.07,
			Hiroba = 0.1,
		},
		-- 耐久の上限。今の所属の軍の名前で引く。全部のステージ（試験用ステージ Test も）で同じ（#134 の PM判断 2026-10-22 15:36）。
		-- 10/21 19:45 の PM判断（本人の通常プレイの後の「耐久力80ぐらい。本陣はもっと多く。敵がサクサク倒せるようになった」）で
		-- 伊賀1系の敵軍の拠点だけにしていた 80・120 を、味方軍の拠点とほかのステージにも広げた（前は 30・50）。
		-- 味方軍の通常拠点だけは、10/22 18:41 ごろの PM判断（本人の満耐久化の後のプレイの「味方拠点、ちょっと80は強すぎた。
		-- 60ぐらいにしよか」）で 60 にした。敵軍の通常拠点 80 と味方軍の本陣 120 は変えない。
		-- 味方軍の本陣は敵軍の通常拠点の 1.5 倍から試す仮の値
		Taikyu = {
			Mikatagun = {
				-- 味方軍の通常拠点の耐久の上限。放っておいても安泰になりすぎないよう、敵軍の拠点より低い
				Kyoten = 60,
				Honjin = 120, -- 味方軍の本陣の耐久の上限
			},
			Tekigun = {
				-- 敵軍の通常拠点の耐久の上限。守備（上限 30）を倒しきっても耐久が残り、補充の群れも倒すか、補充できない拠点を
				-- 空にすると制圧できる
				Kyoten = 80,
				-- 敵軍の本陣の耐久の上限。本人の「敵本陣の耐久力を300に」（#86 の PM判断 2026-11-04 20:47）。最後の攻防として強める。前は 120
				Honjin = 300,
			},
		},
		-- 試験のためにステージと今の所属の軍で替える耐久の上限。ステージ ID と軍の名前で引き、無いステージと軍は Taikyu。
		-- 今は無い（10/21 19:45 からの伊賀1系の敵軍の 80・120 は、10/22 15:36 の判断で Taikyu にまとめた。味方軍の通常拠点の
		-- 60 も Taikyu に書き、ここには書かない）。
		-- 試験で上限を替えるときだけ、そのステージを書いて理由を添える
		-- 伊賀2 の新しい配置（#159）: 五の砦は守備 50 に出会いの 3 人の兵 120 が加わるので、兵が尽きる前に砦が落ちて
		-- 出会いが流れないよう、五の砦だけ敵軍の耐久を 200 にする（ById。拠点 ID から引く上限。ほかの砦は Taikyu と同じ 80 で、
		-- 兵は 60 以下。耐久の残りは守備のいない減りで落ちる）
		-- 伊賀4 の関の陣（#405）は、伊賀4 の値のまとまり（このファイルの末尾）で足す
		-- 伊賀3（#323 の本人の依頼 2026-12-05「城内の敵拠点の耐久度、2倍ぐらいにして。落とすのにかなり苦労する感じで」）:
		-- 外の門 3 つの内側の拠点だけ 2 倍。曲輪 3 つと二の丸 3 つは 80 → 160（ById）、本丸（本陣）は 300 → 600。奥曲輪の
		-- 3 拠点（#340）も城内なので 160。
		-- 城の外（前線の陣・西の竹林・東の沢）は 80 のまま。守備のいない減り毎秒 3 で 160 は約 53 秒、600 は 200 秒
		StageTaikyu = {
			Iga2Shin = { Tekigun = { Kyoten = 80, Honjin = 300, ById = { Toride5 = 200 } } },
			Iga3 = {
				Tekigun = {
					Kyoten = 80,
					Honjin = 600,
					ById = {
						NishiKuruwa = 160,
						OteKuruwa = 160,
						HigashiKuruwa = 160,
						OkuNishi = 160,
						OkuNaka = 160,
						OkuHigashi = 160,
						Ninomaru = 160,
						NinoNishi = 160,
						NinoHigashi = 160,
					},
				},
			},
		},
		-- 拠点の範囲の軍の色の板（Neon）の透け具合。値はここだけに置く（前は既定の 0.85 が KyotenService の定数だった）。
		-- 2026-12-07 に本人の「まだ色が濃い。今の半分くらいの薄さに」で、不透明度（1 − 透け具合）を半分にした（#389。
		-- 既定 0.85 → 0.925、伊賀2 0.93 → 0.965）。
		-- Stage の Iga2Shin: 夜の景色（Keshiki 節の Iga2Shin）では光る板が床より明るく浮くので、既定より薄くする（#154 で 0.93 に
		-- 画面で合わせた。0.93 で赤と青が分かり、床の模様も残った）
		-- 2026-12-25 に、範囲と所属を四辺の線（BanFuchi）で見せて、塗りはさらに半分にした。光る板をやめて景色の暗さに従わせる（#637。
		-- 既定 0.925 → 0.965、伊賀2 0.965 → 0.98）
		BanToumei = { Kitei = 0.965, Stage = { Iga2Shin = 0.98 } },
		BanFuchi = { Haba = 0.8, Toumei = 0.6 },
		-- 制圧した直後の耐久。制圧した軍の上限に掛ける割合。1 は満耐久で、制圧した直後と取り返した直後は新しい所属の上限から
		-- 始まる（#134 の PM判断 2026-10-22 15:36・本人の「占領直後に取り返される往復でテンポが悪い」。前は 0.5）。
		-- 守備の補充では耐久を戻さない
		SeiatsuRate = 1,
		GeninGekiha = 1, -- 範囲の中でその拠点の軍の下忍が1人倒れたときに減る耐久
		-- 守備の補充（#134 の PM判断 2026-10-24 JST・本人の最新プレイFB「拠点守備は目標10兵、1人欠けた時点から速やかに不足分を
		-- 補充する」）。耐久が残る間、守備の兵数（データ）が ShubiMokuhyo を下回ったら、HojuMachi 秒待って、目標までの不足分を
		-- まとめて守備の部隊へ足す（目標より多い間は足さない）。交戦の様子・首領の有無・本陣かで分けず、両軍の全部の拠点で同じ。
		-- 補充では耐久を戻さない。軍団の移動の増援（Zoen 節）とは別の拠点の守備。前の「守備が 0 になってから 0.5 秒で最大 6 兵」
		-- （2026-10-21 15:52）を置き換えた。仮の値
		Shubi = {
			-- 守備の兵数の上限。補充は目標（ShubiMokuhyo）までなので、上限まで足すのは比べる設定の B（HojuTempo 節の Kogeki）だけ。
			-- 開始時の守備（Butai 節の Heisu。伊賀1の上忍のいない守備 30。敵軍は Butai 節の HeisuBairitsu で 45。将のいる本陣は将の兵数の行）は
			-- 目標より多いまま始まり（上限を超えていても切り落とさない）、目標を下回ってから補充する
			Kyoten = 30, -- 通常拠点の守備の兵数の上限
			Honjin = 40, -- 本陣の守備の兵数の上限
		},
		-- 守備の目標の兵数。両軍・通常拠点と本陣で同じ（守備の上限を超えない）。全体の個体の上限（GeninKotai 節の MaxKotai 160・
		-- 味方軍の割合）は変えないので、画面に 10 体を同時に出す保証ではない
		ShubiMokuhyo = 10,
		-- 守備の目標の上書き。ステージ ID・今の所属の軍・拠点 ID から引き、無ければ ShubiMokuhyo（Kyoten.hojuParamsOf。#705）
		StageShubiMokuhyo = {},
		HojuMachi = 0.5, -- 守備の兵数が目標を下回ってから補充するまでの秒数
		-- 孤立した（兵站線が本陣から切れた）拠点も、両軍とも、つながっている拠点と同じ決まりで補充する（本人 2026-11-29「孤立時も
		-- 敵拠点からは敵兵が通常通り出る」「孤立のデメリットは弱体化のみ」「味方拠点も同じにして」）。孤立で変わるのは
		-- HeitanSetsudan 節の倍率と、支配エリアを持たないことだけで、補充に孤立の値や軍ごとの枝は無い
		-- 守備のいない拠点で、攻める軍が範囲の中にいる間に1秒あたり減る耐久（A）。既定は HojuTempo 節の C（Mushubi.Gensho 3）で、
		-- この値は C の効かない間（範囲の中に守る者（拠点の軍の倒れていない上忍・首領と、味方軍の拠点では生きている出撃した
		-- プレイヤー。#134 の PM判断 2026-10-24 朝で足した）がいる間）と、窓口で C を切って比べるときに使う。守る者がいても
		-- この減りは続く（存在だけで拠点を無敵にしない）
		MushubiGensho = 1,
		-- 補充と守備のいない拠点の減少を進める間隔（秒）。補充の待ち（HojuMachi）をこの細かさで数える
		TickInterval = 0.1,
		-- 守備のいない拠点の減りを、まとめて耐久に書く間隔（秒）。TickInterval ごとに積み、この間隔ごと・減りが止まったとき・
		-- 耐久を減らしきるときに書く（耐久の書き換えと複製を TickInterval ごとにしない。前の TickInterval と同じ 0.5）
		MushubiKankaku = 0.5,
		-- 下忍の個体の撃破は、個体が倒れた位置が範囲の中の拠点の耐久を減らす（docs/design.md の「範囲内で倒れたとき」。#134）。
		-- 個体の出ていない兵数の減少（遠い交戦・秘計）は部隊の位置で数える。false で部隊の位置に戻す（窓口の SetShiboIchi で比べる）
		ShiboIchi = true,
		-- 個体の撃破と交戦の計算の重なりを個体側へ寄せる比較（#102 の PM判断 2026-11-15 15:45。既定は切。計算は KyotenJufuku.luau、
		-- 窓口は SetKyotenJufuku）。実体化圏の味方軍の拠点では、同じ攻め手と守り手の攻防が、個体の撃破（守備の個体が相手の個体か
		-- 相手を率いる将に倒された分）と部隊どうしの交戦の計算の損害の両方で耐久を減らす（圏外の 1.3〜1.7 倍）。入の間は、個体の側で
		-- 数えた兵数だけ、同じ守備の部隊の計算の損害を数えない。切の間も重なりの量は DumpGensho の jufuku に出す
		Jufuku = {
			Enabled = false,
			-- 個体の側で数えた撃破を、計算の側の損害から引ける秒数（仮の値）。計算の損害は約 2 秒に 1 人（0.4〜0.5 人/秒）なので、
			-- 2〜3 回分。個体の撃破が止まれば、この秒数の内に計算の損害を全部数える形へ戻る
			Mado = 5,
		},
		-- 近方の将の拠点の攻撃（#134 の PM判断 2026-10-24 朝「近方では将が実際に拠点へ攻撃し、その攻撃に対応して耐久が減る形を
		-- 優先」。計算は KyotenKogeki.luau）。個体として出ている、部隊を率いない上忍（単騎を含む。首領は除く）が、守備のいない相手の
		-- 拠点の範囲の中で、ほかに戦う相手がいない間、拠点の中心へ寄って型で攻撃し、型の判定が出るたびに耐久を Gensho 減らす。
		-- 構えて攻撃している間は、その拠点の時間に比例した減り（守備のいない減り。上の MushubiGensho と HojuTempo 節の C）に数えない
		-- （二重に数えない）。遠く（個体の無いデータの将）と、近くでも拠点を攻撃していない間（寄っている間・ほかの相手と戦う間）は
		-- 今までどおり時間の減り。部隊・プレイヤーの攻めも今までどおり
		JoninKogeki = {
			-- 型の判定1回で減る耐久（仮の値）。攻城の倍率を上乗せせず、今の C（毎秒 3）と平均の速さが大きく変わらないように、将の
			-- 攻撃の拍子から決めた。上忍の型（Kata 節の Jonin。重みは袈裟斬り 4・連斬 3・旋風 2・手裏剣打ち 2）を重みで選ぶと、
			-- 1回の型の判定は平均約 1.55 回（連斬は 3 回）、型の長さは平均約 1.49 秒（攻撃の速さ 1）で、次の型を選ぶまでの秒
			-- （Interval 1.2 と IntervalRandom の平均 0.4）と考える間隔の半分（0.125）を足した1回あたりは約 3.2 秒。判定は毎秒
			-- 約 0.48 回なので、6 で毎秒約 2.9（味方軍の通常拠点 60 を約 21 秒、敵軍の通常拠点 80 を約 28 秒、味方軍の本陣 120 を約 42 秒、敵軍の本陣 300 を約 104 秒。
			-- KyotenKogeki.heikinGensho）
			Gensho = 6,
			Maai = 5, -- 拠点の中心からこの距離（スタッド）まで寄って構える（Kata 節の Maai と同じ）
			-- 中心へ寄る間、この秒数のあいだ近づけなければ（建物などに阻まれた）、その場で構える（寄り切れずに、攻撃も時間の減りも
			-- 止まったままにならないように）
			TsumariByo = 2,
		},
	},

	-- 攻めている拠点の補充（B）と守備のいない拠点の制圧の加速（C）の比較（#134 の PM判断 2026-10-21・本人の補充テンポFB。
	-- 一時の設定）。A は今の補充（Kyoten 節の、守備が目標 ShubiMokuhyo 10 を下回ってから HojuMachi 0.5 秒で目標までの不足分。
	-- 2026-10-24 JST の PM判断で、2026-10-21 15:52 の「守備が 0 になってから 0.5 秒で最大 6 兵」から替えた）と守備のいない減り
	-- （MushubiGensho 毎秒 1）。
	-- C は 2026-10-24 JST の PM判断（守る者のいない拠点の即制圧の撤回）で既定にした（B は既定で切のまま）。
	-- 判断と記録の数え方は HojuTempo.luau、つなぐのは HojuTempoService（窓口の SetHojuTempo・SetMushubiKasoku・
	-- SetHojuKumiawase・DumpHojuTempo）。B と C は別々に切り替えて比べ、組み合わせるときは本陣を外す（KumiawaseTaisho）。
	-- テストプレイを止めれば既定（B は切、C は入）に戻る。実測と本人のプレイで見直す仮の値
	HojuTempo = {
		-- B 攻めている拠点の補充（窓口の SetHojuTempo）。範囲の中に攻める側（拠点の軍の相手の部隊と、敵軍の拠点では倒れていない
		-- 出撃メンバー）がいる拠点だけ、守備が目標以上でも間隔ごとに、この兵数まで（目標を超えて守備の上限まで）補充する。
		-- 目標を下回ったときは A と同じく HojuMachi 秒で目標までの不足分を足す。攻められていない拠点は A のまま。
		-- 守備の上限（Kyoten 節の Shubi）・軍団の帳簿（同じ軍団の予備兵から移すだけ）と、個体の出し入れ
		-- （GeninKotai 節の MaxKotai・MikataRate・視界の外）は変えない。帰還した上忍の再編（Gundan 節の Saihen）とは別の値
		Kogeki = {
			Enabled = false, -- 既定で使うか。false は A（どの拠点も守備が目標を下回ってから HojuMachi 秒で目標まで）
			Interval = 3, -- 攻めている拠点を補充する間隔（秒）
			Heisu = 6, -- 攻めている拠点に1回に補充する兵数の上限
			-- B を効かせる拠点（対象）。Zenbu は本陣も含む全部（10/21 朝の A・B・C の比較と同じ）、Kyoten は本陣を除く
			-- 通常拠点だけ（両軍の本陣は A のまま）。窓口で SetHojuTempo on 3 6 Kyoten のように替えられる
			Taisho = "Zenbu",
		},
		-- C 守備のいない拠点の制圧の加速（窓口の SetMushubiKasoku）。攻める側が範囲の中にいて、データの守備の兵数が 0 で、
		-- 範囲の中に守る者（拠点の軍の倒れていない上忍・首領と、味方軍の拠点では生きている出撃したプレイヤー。#134 の PM判断
		-- 2026-10-24 朝で足した）がいない間だけ、守備のいない減りをこの値にする。守る者が残る間は A。
		-- 守備の到着（帰還・増援）・補充と、攻める側がいなくなったときは、次の TickInterval で今までどおり減りが止まる。
		-- 2026-10-24 JST の PM判断（守る者のいない拠点を次の更新で制圧する決まりの撤回。「無守備でも近くの攻撃・遠方の戦闘が残耐久を
		-- 減らして落城する」「毎秒 1 固定の 60〜120 秒の棒立ち待ちにしない」）で既定にした。守る者も補充も無い拠点は、この減りで落ちる。
		-- 部隊のデータの戦い（Kosen 節）や単騎の上忍の攻撃（Tanki 節）の速さで数えると、兵 30 の部隊で毎秒約 0.3、単騎の上忍で
		-- 毎秒約 0.6 になり、通常拠点 60 を落とすのに 100〜200 秒かかるので、既にある C の値を使う
		Mushubi = {
			Enabled = true, -- 既定で使うか。false は A（MushubiGensho）
			-- 加速の間に1秒あたり減る耐久。Kyoten 節の Taikyu の敵軍の通常拠点の耐久 80 を約 27 秒、味方軍の通常拠点の 60 を
			-- 20 秒、味方軍の本陣の 120 を 40 秒、敵軍の本陣の 300 を 100 秒で減らしきる（前の通常拠点の耐久 30 を 10 秒で減らしきる速さとして決めた値。#134 の
			-- 10/22 15:36 の耐久の統一と、その後の味方軍の通常拠点の 60 と、2026-10-24 JST に既定にしたときも変えていない）
			Gensho = 3,
			Taisho = "Zenbu", -- C を効かせる拠点（Kogeki の Taisho と同じ。窓口で SetMushubiKasoku on 3 Kyoten）
		},
		-- B と C の組合せ（窓口の SetHojuKumiawase。2026-10-21 09:50 の PM判断の戻せる組合せの試験）で、B と C を効かせる拠点。
		-- 本陣の B で首領と戦う間が縮んだので、本陣を除く通常拠点だけにし、両軍の本陣は A のままにする。
		-- 間隔・兵数・毎秒の減りは Kogeki と Mushubi の値（窓口で替えられる）
		KumiawaseTaisho = "Kyoten",
		-- 補充のテンポの記録（窓口の DumpHojuTempo。A・B・C のどれでも数える）
		-- 出撃メンバーからこの距離（スタッド）の内に倒れていない敵軍の下忍の個体がいれば、攻撃できる下忍がいるとみなす
		-- （攻撃トークンを受け取る距離 KogekiToken 節の Range と、首領戦の記録の TekiKyori と同じ）
		Kyori = 20,
		IdouSokudo = 2, -- 攻撃できる下忍がいない間、この速さ（スタッド/秒）より速く動いていれば移動、遅ければ手待ちとみなす
		Interval = 0.25, -- 出撃メンバーの位置と下忍の個体を調べる間隔（秒）
		SettekiLimit = 60, -- 補充から接敵を待つ秒数の上限。過ぎたら接敵なしとして追うのをやめる
		ListMax = 60, -- 窓口に返す下忍待ちと補充の一覧の件数の上限（新しいものを残す。集計は全部で数える）
	},

	-- 軍団の帳簿（#181）。軍団ごとに有限の兵（現在兵と予備兵）を持ち、補充と再編は同じ軍団の予備兵からだけ出す。
	-- 計算は Gundan.luau にある。ゲームでは全部のステージ（Stages.luau の gundan）で使う（GundanService。2026-10-21 20:14 の
	-- PM判断で、伊賀1・軍団の帳簿だけの試作から、今の全4ステージの共通の仕様にした）。本人のプレイで見直す仮の値
	-- （軍団の間の融通と無償の増兵はしない）
	Gundan = {
		-- 開始時の予備兵。軍団の部隊の開始時の兵数に掛ける倍率。部隊の無い守備の軍団は、守備の上限（Kyoten 節の Shubi）に
		-- 1 + 倍率を掛ける（上限まで埋める分を足す）。2 は通常版の守備の補充（10 秒に 2）で 5 分減らされ続けた分（60）に当たる。
		-- ステージの倍率（Butai 節の HeisuBairitsu）は、部隊の開始時の兵数と部隊の無い守備の軍団の予備兵に掛かる
		YobiheiRate = 2,
		-- ステージ ID と軍ごとの、上の倍率の代わり（Gundan.yobiheiRateOf。行の無いステージと軍は YobiheiRate。加勢の上忍の軍団も、
		-- 行があれば KaseiJonin 節の割合の代わりにこれを使う）。戦場の部隊の兵数・定員・増援の間隔と量は変えずに、軍団の残兵力
		-- だけを変える口（湧き方は変わらない）
		-- #534 の本人の依頼 2026-12-13「伊賀1,2 の兵力をそれぞれ2倍にしようか。兵士の湧き方は変えないでね」: 現在兵 h の軍団の
		-- 残兵力は h × (1 + 倍率) なので、2 → 5 で 3h → 6h の 2 倍になる（部隊の無い守備の軍団も同じ）
		YobiheiRateStage = {
			-- 伊賀1 の味方軍は 5 → 8 で残兵力をさらに 1.5 倍にする（6h → 9h。#541）
			Iga1 = { Mikatagun = 8, Tekigun = 5 },
			-- 伊賀2 の敵軍は、予備兵を開始時の現在兵と同じ数だけ持つ（0 → 1 倍で、残兵力が 2 倍。#536 の本人の決定 2026-12-13
			-- 「予備兵で増援」）。将は再出撃しない（Stages.luau の tekiSaikiNashi）。無限の追手の枠は持たない（Haichi.luau の
			-- yobiheiNashi）
			Iga2Shin = { Mikatagun = 5, Tekigun = 1 },
		},
		-- 拠点の兵を帳簿の予備兵から切り離すか（本人 2026-11-14「そもそも拠点は無限に兵が出て良い」・2026-11-15「拠点は防衛力が0に
		-- なるまで無限に兵士は出る。補充兵という概念がない」「総兵力は拠点の兵士数を入れない形に」）。true なら、拠点の補充と守備の
		-- 部隊は予備兵を使わずに無償で出し（Gundan.kyotenHoju・kyotenShubi）、総兵力は上忍の軍団だけを数える（首領と守備の軍団は
		-- 入れない）。孤立した拠点も両軍とも補充する（2026-11-29）。増援・再起・伏兵は予備兵からだけ。
		-- false なら前の「予備兵の分まで補充し、総兵力は全軍団」
		KyotenHojuMugen = true,
		-- 再編で、予備兵から率いる部隊へ兵を移す間隔（秒）と1回に移す兵数。30 の部隊を 30 秒で立て直す。今の帳簿は再編に入らないので
		-- 使われない（#181 の PM判断 2026-10-23 00:38 で補充の帰還を、2026-10-23 20:00 で再起の後の再編をやめ、どちらも Zoen 節の
		-- 増援で立て直す。旧仕様の窓口と記録の互換のために残す）
		SaihenInterval = 5,
		SaihenHeisu = 5,
		SaikiDelay = 45, -- 上忍が撃破されてから再起できるまでの秒数（再起待ち）
		-- 上忍が撃破されるたびに軍団が失う兵数（#533。本人 2026-12-13「やっぱ100人固定で減る感じにしよか」。両軍・全ステージ共通。
		-- 予備兵から先に引き、足りなければ残った部隊から引く。それも足りなければ残り全部で、軍団は退場する）。再起では減らさない
		GekihaSonmo = 100,
		-- 再起した上忍の体力。体力の上限に掛ける割合。2026-10-21 20:14 の PM判断（本人の「HP100%で再出撃」）で 0.5 から 1 にした。
		-- 体力だけで、兵数は満たさない（兵は同じ軍団の予備兵から増援で送る。#181 の PM判断 2026-10-23 20:00）
		SaikiHealth = 1,
		-- 再編中（再編先へ向かう帰還・再編・防備）の再編先の範囲に、相手の部隊（敵軍の拠点では出撃したプレイヤーも）が続けて
		-- この秒数いたら、危険として再編を中断し、安全な拠点を選び直す（再編中断。失った・孤立したときはすぐ中断する）。
		-- 通り過ぎる相手で動かないよう、方針の判断の間隔（Hoshin 節の Interval 2）の 5 回分から始める
		ChudanKikenTime = 10,
		-- 経路なしの待ち（向かえる再編先が無く待つ間）の記録で、待ちの後に再編先を選んでから実際に動き出したとみなす、
		-- 選んだ時の位置からの距離（スタッド）。部隊の速さ（Butai 節の Speed 12）の 0.5 秒の移動より小さくし、個体の小さな揺れは数えない
		IdoKyori = 2,
		-- 相手の制圧で切れた後の再接続（#181 の PM判断 2026-10-21 09:52・占領切断後の再接続試験。比べる設定で、窓口の
		-- SetSeiatsuSaisetsuzoku で切り替え、テストプレイを止めれば既定に戻る）。再編中断で上忍が率いる部隊が、相手の制圧で
		-- 向かえる再編先を失って待つ間、率いる兵が残っていれば、#102 の孤立した攻略の部隊と同じく、つなぎ直す相手の通常拠点を
		-- 兵数が守備の Hoshin 節の SaisetsuzokuRate 倍以上なら取り返しに向かい、足りなければたどれる自分の軍の拠点へ下がって待つ
		-- （Hoshin.decideSeiatsuSaisetsuzoku）。通れない道・候補が全部危険・両方・候補なし・上忍だけは今のまま待つ。
		-- 帳簿を使うステージ（今は全ステージ）だけに効き、2026-10-21 20:14 の PM判断で帳簿を共通の仕様にした後も既定は切のまま。
		-- しきい値・危険の秒数・損耗・再起の時間は変えない
		SeiatsuSaisetsuzoku = {
			Enabled = false, -- 既定で使うか。false は今の動き（向かえる再編先が戻るまでその場で待つ）
		},
	},

	-- 単騎（#181 の PM判断 2026-10-22 18:42「兵力が尽きた生存将は戦い続ける」）。率いる兵の無い上忍のうち、突撃（率いる兵も
	-- 予備兵も無い）と突破（予備兵はあるが帰る道が無い）の上忍が、交戦の距離（Kosen 節の StartDistance）に入った相手の部隊か、
	-- 同じく単騎の相手の上忍と、今の体力・攻撃・防御のまま戦う。計算は Tanki.luau。
	-- 上忍が部隊に与える損害（1秒あたりの兵数）は、Power を技の倍率にした与ダメージ（下忍は防御を持たない）を下忍の体力
	-- （Genin 節の MaxHealth）で割り、士気の差の補正を掛けたもの。部隊が上忍に与えるダメージは、部隊どうしの交戦の損害
	-- （Kosen 節の LossRate）を下忍の体力で上忍の体力に直し、上忍の防御で軽減したもの（新しい値は持たない）。
	-- 上忍同士の戦いは今の Kosen 節の JoninPower のまま
	Tanki = {
		-- 上忍が部隊に与える損害の技の倍率（仮の値）。敵軍の上忍（攻撃 14）で1秒に約 0.58 人、味方軍の上忍（0.9 倍）で約 0.53 人。
		-- #102 の PM判断 2026-10-23 17:45 で 0.5 → 1.25。0.5（1秒に約 0.23 人）では、10/23 の Studio（試験用ステージ、同じ将・
		-- 士気 50・兵 30・予備兵 0・プレイヤーは攻撃しない）で、遠く（データの戦い）の将は約 78 秒で倒れて兵が 11〜13 残り、近く
		-- （見えている所の斬り合い）の将は兵 30 を 42〜55 秒（毎秒 0.54〜0.71 人）で倒して残った。見に行くだけで勝敗が逆になるので、
		-- 遠くを近くの速さにそろえる（近くの型と打撃感は弱めない。首領・部隊を率いる将・プレイヤーには使わない）。式は Power に
		-- 比例する。単騎のまま続けて部隊を容易に全滅させる・プレイヤーの救援の価値が消えるなら見直す（兵の反撃の倍率は上げない）
		Power = 1.25,
		-- 単騎の上忍の個体へ同時に斬りかかれる相手の軍の下忍の個体の数（#102 の PM判断 2026-10-23 13:45。仮の値。囲んだ兵の数
		-- だけで将を瞬殺しない。1対1の組の制限ではない）。残りの個体は部隊について歩く
		Kogekisha = 4,
		-- 下忍の個体が単騎の上忍の個体へ当てる1撃に掛ける倍率（#102。仮の値）。個体どうしの1撃（Zensen 節の Damage 3。上忍の
		-- 防御 12 で約 2.7）のままだと、10/23 の Studio（試験用ステージ、兵 30 の部隊と敵軍の単騎の上忍だけ）で、上忍の型に
		-- 飛ばされ倒されて斬りかかる4体が当てられたのは毎秒約 0.7 回、上忍の体力は毎秒約 2.2 しか減らず、上忍は毎秒約 0.45 人を
		-- 倒した（体力 52 で兵 17 人）。遠くのデータの戦い（上の Power。毎秒 0.23 人を倒し、兵 30 の部隊から毎秒約 7 削られて
		-- 20〜24 人で倒れる）より、見えている所の上忍が 3〜4 倍強く、1人で部隊を壊滅させた。4 倍にして、倒すまでに失う兵の数を
		-- データの戦いと同じくらいにする（視界の出入りで上忍を無敵にしない）
		SemeBairitsu = 4,
	},

	-- 増援（#181 の PM判断 2026-10-23 00:38「補充へ帰らず、増援が将へ駆けつける」。調整してよい PM の仮の値）。部隊を率いる上忍
	-- （部隊を失って生きている上忍と、再起した上忍も。再起は 2026-10-23 20:00 の PM判断「再起後も自然増援へ統一」）の率いる兵が
	-- 部隊の定員（再編の上限。開始時の部隊の兵数）より少なく、同じ軍団に予備兵が
	-- あれば、予備兵から増援の部隊を将の後方寄りの道の上に出し、将まで道に沿って走らせて、着いたら将の部隊に合流させる。
	-- 判断は Zoen.luau（便の数と間隔・出す位置・合流）と Hoshin.luau の zoenMichi（将から本陣へ戻る道筋と孤立）、
	-- 帳簿は Gundan.luau、戦場は ZoenService。増援が追いつかない・群れの空白が長い・湧きが唐突・兵が急に減って戦場が空く
	-- ときは、まずこの値（人数・間隔・距離）を見直す（PM判断の見直し条件）
	Zoen = {
		Heisu = 5, -- 1便に出す兵数の上限（定員の空き・予備兵・合流中の兵を差し引いた数を超えない）
		Interval = 5, -- 便の間隔（秒）。足りなくなってから最初の便まで・前の便から次の便までの秒
		-- 率いる兵と合流中の増援がどちらも 0 になってから、最初の便を出すまでの秒（仮）。将を補充待ちで止めない
		FirstDelay = 0.5,
		-- 増援を出す位置の、将（率いる部隊があれば部隊）から本陣へ戻る道筋に沿った道のり（スタッド）。PM判断の目安の約 15m を、
		-- Roblox の 1 スタッド = 0.28 m（下忍の個体は既定の大きさの体。Genin 節の Scale 1）で直した 54。部隊の広がり
		-- （GeninKotai 節の Spread 10）と、個体を視界の外に出す輪（WideSpread 40）と、交戦を始める距離（Kosen 節の
		-- StartDistance 30）より遠く、将の群れと離れた別の群れに見え、実体化圏（Jittaikaken 節の AppearRadius 120）と
		-- 敵の体が狙う距離（EnemyAI 節の AggroRange 80）の内に収まる。拠点（試験用ステージの通常拠点は 80 四方）の中心にいる将なら、
		-- 拠点の縁（40）を少し出た道の上になる
		Kyori = 54,
		-- 将からまっすぐの距離がこれより近い位置には出さない（足元に湧かせない）。合流の距離の倍より遠くし、出してすぐ合流させない
		MinKyori = 30,
		-- 増援の部隊が将（率いる部隊があれば部隊）のデータの位置にこの距離（スタッド）まで近づいたら合流する。部隊の広がり
		-- （GeninKotai 節の Spread 10）に少し足した値（合流した後の個体は、将の部隊の周りの自分の位置へ歩いて入る）
		GouryuKyori = 12,
		-- 増援の部隊が走る速さ（スタッド/秒）。部隊の速さ（Butai 節の Speed 12）と上忍の歩く速さ（14）より速くし、進む将に
		-- 追いつく。走る間の個体の歩く速さも同じにし、合流したら下忍の速さに戻す（走りのモーションは RunSpeed との比の 1.5 倍で流す）。
		-- #181 の PM判断 2026-10-23 15:45 で 16 → 24（仮の値）。出す距離 54 から合流の距離 12 まで、止まる将に約 1.8 秒・進む将に
		-- 約 3.5 秒・歩く将に約 4.2 秒（16 では 2.6・10.5・21 秒。Lune の見積もりで未実測）。足滑りや追い越し・壁の詰まり・時間切れの
		-- 合流が目立てば見直す
		Speed = 24,
		-- 増援の部隊が将の通った跡をたどるときに、将の位置を経由点として残す間隔（スタッド）。合流の距離より短くする
		AshiatoKyori = 4,
		-- 見えている兵（増援の部隊の下忍の個体）が近づくまで合流を待つ（#181 の PM判断 2026-10-23 朝「増援が本当に駆けつける」）。
		-- 増援の部隊のデータが GouryuKyori の内に入っても、出ている個体のどれかが将（率いる部隊があれば部隊）の位置からこの距離
		-- （スタッド）より遠ければ合流しない。合流の距離に部隊の広がり（GeninKotai 節の Spread 10）を足した値（合流した後の個体の
		-- 戻る位置の広がり）。個体が出ていなければ今までどおりデータの位置だけで合流する
		KotaiGouryuKyori = 22,
		-- 個体を待つ秒数の上限。データが合流の距離に入ってからこの秒数たったら、遠い個体が残っていても合流する（攻撃を受けてのけぞり
		-- 続ける個体や、物に阻まれた個体で合流を止め続けない。詰まりの対策で、自然な合流には数えない。走る間の個体はプレイヤーも個体戦の
		-- 相手も狙わない。#181 の PM判断 2026-10-23 11:45）。進む将を走って追う個体（増援の個体の速さは Speed にそろえる）が、
		-- 速さの差で 20 スタッドほど詰める秒数から決めた（Speed 16 の差 2〜4 スタッド/秒で約 5〜10 秒）。Speed 24 では差が 10〜12
		-- スタッド/秒で約 2 秒になるが、PM判断 2026-10-23 15:45 は速さだけを替えるので、この秒は変えない
		KotaiMachi = 6,
		-- 閉じた門の手前に増援を出す時（配置の門の zoenMae。#694）の、道筋を切る所の門の壁の線からの距離（兵が出る輪が扉へ
		-- 掛からない。HashiOchi 節の KishiYohaku と同じ）
		MonYohaku = 12,
	},

	-- 敵将の戦闘の補充兵を兵站の側から出す（#181 の PM判断 2026-11-01 17:04。本人の「敵の兵站側から補充されてほしい」。可逆の試験で、
	-- 値はどれも仮）。判断は HeitanHoju.luau、出す処理は GeninKotaiService。窓口の SetHeitanHoju で今までの全周と比べ、
	-- DumpHojuShutsugen で読む。補充が地形や視界で詰まる・代わりの全周や背後への湧きが増える・密度や撃破のテンポが落ちるときは、
	-- まずこの値を見直す（PM判断の見直し条件）
	HeitanHoju = {
		Enabled = true, -- 兵站の側から出すか。false なら今までの全周
		-- メンバーが部隊のデータの位置からこの距離（スタッド）の内なら、敵将の部隊は戦闘中（敵の体が狙う距離 EnemyAI 節の AggroRange と同じ）。
		-- 外なら通常の個体化で、今までの全周のまま
		SentoKyori = 80,
		-- 兵站の側の向きを測る道のり（スタッド）。将の足元の短い折れ曲がりで向きが振れないように、部隊の広がりより先まで見る。
		-- 増援を出す道のり（Zoen 節の Kyori 54）より短く、輪（GeninKotai 節の WideSpread 40）のあたりの道の向きにする
		MukiKyori = 30,
		-- 兵站の側の扇の、中心から左右それぞれの角度（度）。120 度の扇
		OugiKakudo = 60,
		-- 扇が視界の中のときに広げる角度（度）。カメラの画角の外へ届き、反対の側の 140 度は残す（プレイヤーの背後へ戻さない）
		YokoKakudo = 110,
		-- 道の上の候補の道のり（スタッド）。輪の外から、メンバーから PopDistance（100）より遠い点が見つかるまで探す範囲。上は
		-- プレイヤーが兵站の側の SentoKyori（80）にいても、その先の PopDistance に届く長さ。将を見ているプレイヤーの多くはここに
		-- 出るので、部隊まで下忍の速さ（Genin 節の WalkSpeed 12）で約 8 秒かかる（今までの輪は約 2 秒。Lune の見積もりで未実測）。
		-- 密度や撃破のテンポが落ちれば見直す
		MichiMin = 40,
		MichiMax = 200,
		MichiKizami = 20,
		MichiHaba = 6, -- 道の点からばらつかせる半径（スタッド）
		-- 道のりがまっすぐの距離のこの倍より長い点は使わない（個体は部隊へまっすぐ歩くので、折れた道の先に出さない）
		MichiMagari = 1.3,
		MichiTameshi = 2, -- 道の上の候補を、1回に試す数（遠い点の近いほうから）
		-- 代わりの全周の位置は、メンバー全員からこの距離（スタッド）より離す（空待ちの煙玉の 15 より遠く、輪の 40 より内）
		KawariMinKyori = 25,
		MichiKankaku = 1, -- 将ごとの兵站の道を求め直す間隔（秒）。出すときだけ求める
		KirokuMax = 120, -- 窓口で読む個体の記録の上限（古いものから消す）
	},

	-- 本陣の守備と首領を離す比較（#134 の PM判断 2026-10-21 の B 案。一時の設定）。敵軍の本陣の守備の部隊を入口側へ、首領を奥側へ、
	-- 本陣の中心を通る入口の向きの線の上に、中心から半分ずつ反対向きに離して置く（初期の位置と戻る位置）。
	-- 計算は HonjinBunri.luau、置くのは HonjinBunriService。窓口の SetHonjinBunri で切り替え、テストプレイを止めれば既定に戻る。
	-- 恒久の配置（Haichi.luau の構成とプレースの目印）は変えない。通常の伊賀1で今の配置（A）と比べる仮の値
	HonjinBunri = {
		Enabled = false, -- 既定で離すか。false は今の配置（A。守備の部隊も首領も本陣の中心）
		Kyori = 60, -- 守備の部隊と首領を離す距離（スタッド）。比べる起点の仮の値
		Fuchi = 10, -- 本陣の範囲の縁から内側へ空ける距離。部隊の広がり（GeninKotai 節の Spread）と同じにし、出す個体を範囲に収める
		Step = 5, -- 置く位置に立てる足場が無いとき、中心からの距離をこの幅（スタッド）ずつ縮めて選び直す
		-- B を土台にした比べる設定（#134 の PM判断 2026-10-21 の次段階）。どちらも B の間（守備と首領を離して置いた出撃）の
		-- 敵軍の本陣だけに効き、1つずつ切り替えて比べる。判断は HonjinBunri.luau にある
		-- 守備の追跡と戻り（窓口の SetHonjinShubiTsuiseki）。敵軍の本陣の守備の部隊（配置の防衛の部隊と補充で作る守備の部隊）の
		-- 下忍の個体が追うプレイヤーを、担当の位置（守備の部隊の位置。とどまっている間は入口側の点）からの距離で絞る。
		-- 下忍が狙う距離（EnemyAI 節の AggroRange）とプレイヤーの攻撃の範囲は変えない
		Tsuiseki = {
			Enabled = false, -- 既定で絞るか。false は今までどおり（AggroRange までのプレイヤーを追う）
			-- 担当の位置からこの距離（スタッド）の内のプレイヤーだけを追い始める。入口側の点は入口の縁から 25 ほど内なので、
			-- 縁の 15 外まで来たプレイヤーに群がる。首領の 5 手前（入口側の点から 55）で戦うプレイヤーは追い始めない
			Hani = 40,
			-- 追っているプレイヤーは、追う範囲よりこの幅だけ遠く（担当の位置から Hani + Haba = 50）まで追い続け、それより遠くへ出たら
			-- 担当の位置へ戻り始める。戻る間は追う範囲の内に入ったプレイヤーだけを追い直す（追う・戻るを行き来させない）
			Haba = 10,
		},
		-- 首領の迎え撃ち（窓口の SetShuryoGeigeki）。本陣の範囲の中に守備の下忍（部隊の兵数と出ている個体）がいなくなり、
		-- 出撃メンバーが範囲の中にいる間、敵軍の首領は範囲の中の出撃メンバーを Kata 節の AggroRange より遠くても狙い、
		-- 範囲の中を歩いて向かって今までの型で戦う（範囲の外へは追わない。瞬間移動・無敵・耐久の減りの停止は無い）
		Geigeki = {
			Enabled = false, -- 既定で迎え撃つか。false は今までどおり（AggroRange までの相手を狙う）
		},
	},

	-- 首領戦の記録（#134 の比べる記録。窓口の DumpShuryosen）。数え方は Shuryosen.luau、出来事を受けるのは HonjinBunriService
	Shuryosen = {
		Kyori = 20, -- 首領からこの距離（スタッド）の内に出撃メンバーがいる間を、首領と戦う間とみなす（巻き添えを数える間）
		TekiKyori = 20, -- 出撃メンバーからこの距離の内に敵軍の体（下忍の個体・上忍と首領の個体）がいなければ、近くに敵がいない
		IdouSokudo = 2, -- 近くに敵がいない間、この速さ（スタッド/秒）より速く動いていれば移動、遅ければ空待ちとみなす
		Interval = 0.25, -- 出撃メンバーの位置を調べる間隔（秒）
		SuiiInterval = 1, -- 首領の体力と本陣の耐久の推移を残す間隔（秒）。区切りごとに最後の値だけを残す
		-- 敵軍の本陣の守備の下忍の個体が、担当の位置（守備の部隊の位置）からこの距離（スタッド）より遠くにいたら、離れた個体に数える
		-- （守備の追跡の比べる記録。HonjinBunri 節の Tsuiseki の追う範囲と同じ距離から始める）
		HanareKyori = 40,
		-- 首領と戦う間に、首領からこの距離（スタッド）の内にいる守備の下忍の個体を、首領のそばの守備に数える（密度の比べる記録）
		SobaKyori = 20,
	},

	-- 拠点と秘計の地点（落石地点・大火計地域）の名札。全部をいつも出さず、クライアントごとに、中にいる拠点・注目の拠点・
	-- 今使える秘計の地点・近くのものから、画面の上で重ならないように選んで出す（#180）。選び方は LabelSentaku.luau にある。
	-- 本人のプレイと狭い画面で見直す仮の値
	LabelSentaku = {
		MaxCount = 3, -- 一度に出す名札の数の上限（拠点と秘計の地点の合計）
		NearDistance = 200, -- 近くのものとして名札を出す、プレイヤーからの水平の距離（スタッド）
		NearMargin = 20, -- 出している名札を残す距離の上乗せ（NearDistance + NearMargin まで残す）
		FocusAngle = 10, -- 注目の拠点にする、カメラの水平の向きからの左右の角度（度）
		FocusKeepAngle = 15, -- 注目の拠点を注目のまま残す、カメラの水平の向きからの左右の角度（度）
		FocusDelay = 0.3, -- 別の拠点が続けて一番になってから、注目を移すまでの秒数（カメラを振る間に次々と出さない）
		HoldTime = 0.5, -- 出す理由が無くなった名札を、出したまま残す秒数
		StickyDistance = 30, -- 近い順に並べるとき、出している名札をこの距離（スタッド）だけ近いとみなす（順の入れ替わりを抑える）
		ScreenMargin = 24, -- 新しく出す名札の中心を、画面の縁から離す幅（ピクセル）
		OverlapMargin = 8, -- 新しく出す名札を、置いた名札から離す幅（ピクセル）
		UpdateInterval = 0.1, -- 名札を選び直す間隔（秒）
		-- 固定札。中にいる拠点1つの名前・所属・耐久を、カメラの向きによらず画面の決まった位置に出す札（#180 の PM判断 10/19）。
		-- 置き場所は TouchLayout.luau が画面の大きさから決め、置けない画面では今までどおり中にいる拠点をワールドの名札で出す。
		-- 配置が成り立つかを確かめる仮の値
		KoteiFuda = true, -- 固定札を出すか（false なら固定札だけを止め、名札は今までどおり。窓口の SetKoteiFuda で人ごとに変えられる）
		KoteiHoldTime = 0.5, -- 範囲を出た後も、固定札を出したまま残す秒数（範囲の縁で出入りを繰り返しても点滅させない）
		KoteiStickyDistance = 10, -- 中にいる拠点が2つ以上のとき、固定札に出している拠点をこの距離（スタッド）だけ中心に近いとみなす
		KoteiGap = 6, -- PC の窓で、固定札とほかの画面の部品の間をあける幅（ピクセル。タッチの配置では TouchControls 節の Gap）
	},

	-- キャラクターの見た目（Appearance.luau）。骨の体（Meshy 製の本番キャラクター。#139）は頭の部品の代わりに頭の骨（Head）へ
	-- 名札と動揺の札を付ける。頭の骨は頭の付け根にあるので、R15 の頭の部品（頭の中心）に付けたときの高さ（名札 2.4・動揺 2.5）に
	-- この高さを足す
	Appearance = {
		-- 足す高さ（スタッド）。R15 の頭の中心が首の継ぎ目から上がる高さ（頭の高さ約 1 の半分）として決めた推測の仮の値。
		-- 刃の頭の骨の高さは測っていない
		BoneHeadLift = 0.5,
		-- 骨の体（KaradaService が型紙から組む体）の Humanoid.HipHeight と、HumanoidRootPart の大きさ（幅・高さ・奥行き。スタッド）。
		-- 高さ 5 の刃が床に足を着けて立つ値（2026-10-29 のテストプレイで、HipHeight 2 なら Running で足が床に着いた）
		BoneHipHeight = 2,
		BoneRootSize = { 2, 2, 1 },
		-- 体が登れる斜面の角度の上限（度。Humanoid.MaxSlopeAngle。既定の 89 だと山肌を登れる）。伊賀4 の道・拠点・坂は 25 度
		-- まで（道の傾きの上限 0.3 は 17 度）、道の脇の山肌は 40〜67 度で、その間に置いて山肌を壁にする。体の当たりは根の箱だけで
		-- 脚に当たりが無いので、山肌に乗ると脚が斜面に埋まって見えた（2026-12-10 本人。西と南西の道）。どの体にも同じ値
		MaxSlopeAngle = 35,
		-- 落ちた骨の体を倒れたことにする高さの余裕（スタッド）。HumanoidRootPart が体の消える高さ
		-- （workspace.FallenPartsDestroyHeight）のこれだけ上まで来たら体力を 0 にする（KaradaService）。
		-- 2026-10-30 の Studio で、余裕 100 なら消える前にサーバーが気づいて（体の消える高さ -500 に対して -406 で）倒れた
		BoneFallMargin = 100,
		-- 骨の体の自分のキャラクターの、歩きの加速と減速（スタッド/秒²。KaradaIdo.luau）。骨の体はモデルの縮尺（刃は 1/34）で
		-- Humanoid の加速と減速が毎秒約 24.5 に弱まるので、水平の速さを目標の速さへこの量で寄せる。2026-10-30 の Studio で
		-- R15 の体（酉花）は1フレーム目に 16.3、2フレームで全速（26）になり、離して2フレームで止まった。60 fps で1フレームに
		-- 約 16.7 寄せ、R15 の体と同じく2フレームで全速・止まるように決めた仮の値
		BoneIdoKasoku = 1000,
		-- 骨の体が生きたままダウンして起き上がる間の寝姿の直し（KaradaDown.luau。#139 の PM判断 2026-10-31 10:45
		-- 「生存中の刃のダウン時の埋まりを直す」）。寝ている度合いが満ちたとき、腰の骨を BoneDownMochiage（スタッド）持ち上げ、
		-- 腰を軸に頭の側を BoneDownOkoshi（度）起こす。2026-10-31 の Studio で刃の寝姿（ダウンの 0.6 秒）を止めた写しを床を透かして
		-- 横から見て、持ち上げだけ 1.2 では胴と脚が約 0.7 浮いても頭の後ろが約 0.3 地面に入り、0.7 と 18 度で頭の後ろと足が
		-- 地面に着き胴が地面の上に出たので決めた仮の値。寝ている度合いは、腰の骨から頭の骨への向き（長さ 1）の上下の成分が
		-- BoneDownNeru 以下で 1、BoneDownOkiru 以上で 0、その間はまっすぐ読み替える（立った刃は約 1、寝姿は約 0）
		BoneDownMochiage = 0.7,
		BoneDownOkoshi = 18,
		BoneDownNeru = 0.2,
		BoneDownOkiru = 0.6,
		-- かける度合いを 0 から 1 まで動かす秒数（一気に変えない）。起き上がり（0.5 秒）の途中で腰が落ちないよう決めた仮の値
		BoneDownYure = 0.12,
		-- 骨の体の顔を少し上げる（決まりは KaradaKao。本人の 2026-11-03）。Kakudo はキャラクターごとの上げる角度（度。20 で顔の向きが
		-- 水平から 10 度下くらい）、Neru と Tatsu は頭の骨の +Y の高さ成分で、Neru 以下は上げず Tatsu 以上は全部上げる、Byo は 0 から 1 まで
		-- 寄せる秒。カルマと刃、同じく顔が髪に隠れるアウンとアトザで試す仮の値
		BoneKaoAge = { Kakudo = { Karma = 20, Jin = 20, Aun = 20, Atoza = 20 }, Neru = 0.3, Tatsu = 0.6, Byo = 0.15 },
		-- 型紙の骨の立ち姿の脚の開きを、R15 のモーション（待機・走り・型）を骨へ移すときだけ内へ寄せる角度（度。型紙 ID で引く。#387。
		-- 本人 2026-12-07「カルマの走り方がガニ股でカッコ悪い」）。Mata は股、Hiza は膝で、HumanoidRigDescription の T ポーズの
		-- 調整（LeftHipTposeAdjustment など。体の前後の軸まわり、左右で向きを逆）に入れる（Karada.ashiYoseOf・KaradaService）。
		-- 行の無い型紙は今のまま。カルマは 10 で、走りの足の幅 ÷ 頭の高さが 0.63 → 0.46（ハヤテ 0.45・刃 0.38）、腿の傾き 37 → 22 度
		BoneAshiYose = { Karma = { Mata = 10, Hiza = 0 } },
		-- 打つ瞬間から型の終わりまで顔を前へ向ける（#108 の PM判断 2026-11-04 07:34。KaradaKao.uchiOf。振りかぶりで上を向くのはそのまま）。Mae は判定のこの秒前から向け始める秒、
		-- Ato は型をやめて終わりの時刻が無いときに判定の後に保つ秒、Modori は型が終わってから戻す秒、Fuse は水平から下へ向ける角度（度）。アウンとアトザの見た目の仮の値
		BoneKaoUchi = { Kyara = { Aun = true, Atoza = true }, Mae = 0.18, Ato = 0.35, Modori = 0.2, Fuse = 6 },
		-- 試験の上忍と首領（Characters の shiken。人選が決まるまでの仮。#143）の骨の体（決まりは JoninKarada.luau）。
		-- ShikenKarada は軍ごとに借りる下忍の型紙の ID（同じキャラクターがステージによって別の軍に付くので、軍で決める）。
		-- ShikenKaradaScale は、下忍の群れに紛れないよう見た目を大きくする倍率（KaradaService.scaleBody）。目安 1.15〜1.25 の
		-- 真ん中で決めた仮の値で、Studio で未確認
		ShikenKarada = { Tekigun = "GeninFuma", Mikatagun = "GeninIga" },
		-- 仮の役（Characters の kari）が、自分のクランで借りる下忍の型紙の ID（#159 の伊賀3。敵軍が甲賀のステージの仮の将を、
		-- 風魔の下忍でなく甲賀の下忍の体で出す）。行のあるクランの仮の役は、軍の型紙（ShikenKarada）より先にこれを借りる。
		-- 大きくする倍率は同じ。試験の上忍と加勢の上忍（shiken。どの軍にも付く）は今までどおり軍で決める
		-- 雑賀の行は伊賀4 の雑賀の敵将と鉄砲頭（#399。新しい体ができるまで、雑賀の下忍の体で出す）
		-- 根の国の行は、自分の型紙の無い根の国の仮の将（#586。甲賀1 のゴコウは #589 で自分の体になった）
		KariKaradaClan = { Koga = "GeninKoga", Saika = "GeninSaika", NeNoKuni = "GeninNeNoKuni", Iga = "GeninIga" },
		ShikenKaradaScale = 1.2,
		-- 部隊の兵の体（Haichi.luau の heiKarada。#383 #384）の型紙を、その部隊の将（仮の役）にも着せるときの見た目の倍率
		-- （JoninKarada.scaleOf。ShikenKaradaScale の代わり）。群れの中で頭とひと目で分かる大きさにする仮の値
		KashiraKaradaScale = { KitsuneBi = 1.5 },
		-- 武器を持たない体の型紙（#383 #384。狐火・管狐）。この型紙の体の下忍の個体と将には武器を付けない（Karada.bukiNashiKa）
		BukiNashiKarada = { KitsuneBi = true, Kudagitsune = true },
		-- 骨の体の上忍と首領の個体（JoninKotaiService。#143）の待機と移動のモーションと歩き（決まりは JoninKarada.luau）。
		-- NPC の体では Animate が動かないので、サーバーが Ninja パックの待機と走りを体の水平の速さで選んで流す。
		-- MoveThreshold（この速さ（スタッド/秒）を超えたら走り）と RunSpeed（走りを等速で流したときに見合う歩く速さ）は
		-- Roblox 標準の Animate の 0.75・16、IdleDelay（止まってから待機に移るまでの秒数）は下忍の GeninMotion 節と同じ 0.3、
		-- Fade（切り替えで重ねて移る秒数）は標準の Animate と同じ 0.2 にした仮の値。
		-- 歩きの加速と減速は自分のキャラクターと同じ BoneIdoKasoku で寄せる。Tochaku は、歩いて向かう先（Humanoid.WalkToPoint）まで
		-- この距離（スタッド）より近ければ着いたとみなして速さを 0 へ寄せる距離で、個体が歩かずに止まる距離
		-- （JoninKotaiService の STOP_TOLERANCE 0.75）より短くした仮の値
		BoneKotaiIdo = {
			MoveThreshold = 0.75,
			IdleDelay = 0.3,
			RunSpeed = 16,
			Fade = 0.2,
			Tochaku = 0.5,
		},
		-- 骨の体の下忍の忍者刀（assets/weapons/Ninjato。#142）を握る位置と向き。右手の骨から見た位置（スタッド）と、
		-- CFrame.Angles に渡す角度（度。X・Y・Z の順）。下忍の4クランは同じ骨なので同じ値。見た目だけで、判定には関わらない。
		-- 両腕を広げた休息の姿で、Grip が手首から指先へ 0.30・手のひらの側へ 0.06 の手のひらの中に来て、刃先が親指の側から
		-- 指先へ 25 度寄り、峰が手首を向くように、型紙の右手の骨の向きから求めた。刃の攻撃（id219）とのけぞり（id179）の GLB を
		-- 下忍の骨へ流して計算し、25 度と刃の長さ 1.3 は、のけぞりで手が顎の前に来ても刃先が頭の反対へ抜けない所で選んだ仮の値
		-- （攻撃の振り終わりの約 0.25 秒は、手が頭のそばを通るので刃が頭に重なる）。Studio で未確認
		GeninBukiIchi = { 0.06, 0.3, 0 },
		GeninBukiMuki = { 37, 30, 160 },
	},

	-- 獣の体（#383 #384。宇迦の伏兵の狐火、イズナの隊の管狐、狐火頭。決まりは Kemono.luau、組むのは KaradaService）。
	-- 動きは見た目だけで、当たり・判定の時刻・半径・ダメージには関わらない。Studio で未確認の仮の値
	Kemono = {
		-- Humanoid.HipHeight（スタッド）。HumanoidRootPart は Appearance 節の BoneRootSize。人の骨の体と同じ値にして、立つ高さ
		-- （Hanno の standHeight）・踏み込み・飛ぶ高さを下忍と同じにする（体の足もとは KaradaService が地面に着ける）
		HipHeight = 2,
		-- 頭上の表示（名札・体力バー）を付ける頭の骨（Appearance.headOf）
		AtamaHone = "head",
		-- 下忍の個体の攻撃で流す動きの重み（抽選。EnemyService）。斬る瞬間（EnemyAI 節の KiruMa）に決めの姿が来るよう流す
		Kogeki = { Kamitsuki = 3, Totsugeki = 1 },
		-- 将の型で流す動き（JoninKotaiService.ugokiWo）。Kobetsu は型 ID ごと（全周を払う旋風は尻尾振り、連斬は飛びかかり）。
		-- ほかは無双乱舞の型（MusouHatsudo）が Musou、チャージの型（Charge）が Charge、残りが Futsu。決めの姿は型の判定の時刻に合わせる
		Kata = {
			Futsu = "Kamitsuki",
			Charge = "Totsugeki",
			Musou = "Shippo",
			Kobetsu = { Senpu = "Shippo", Renzan = "Totsugeki" },
		},
		-- 被弾の反応（Motions.geninReactionOf の項目）で流す動き。表に無い項目（起き上がり GetUp）は流さず、Modori 秒で戻す
		Hanno = {
			Flinch = "Hirumu",
			Knockback = "Hirumu",
			Launch = "Hirumu",
			Down = "Taoreru",
			Taore = "Taoreru",
			TaoreChakuchi = "Taoreru",
		},
		-- 反応を始めてから動きの決めの姿（縮こまりきる・地面に倒れきる）までの秒
		HannoUtsu = { Hirumu = 0.15, Taoreru = 0.5 },
		-- 決めの姿までを縮めて（伸ばして）流す速さの下限と上限（Kemono.jikanOf）。上限を超えるときは始めの溜めを飛ばし、
		-- 下限を下回るときは始めの姿で待つ
		MaeHayasa = { Min = 0.6, Max = 1.6 },
		Iri = 0.1, -- 動きへ入る秒
		De = 0.25, -- 動きの終わりで待機と走りへ戻す秒（決めの姿の後に歩き出した攻撃も）
		Modori = 0.35, -- 合図が消えた（反応が終わった・起き上がった・型をやめた）ときに戻す秒
		IdoFade = 0.2, -- 待機と走りを切り替えるときに重ねる秒
		-- 走りの速さの倍率（体の水平の速さ ÷ クリップの足の速さに体の縮尺を掛けたもの）の下限と上限
		HashiruBai = { Min = 0.5, Max = 2 },
		-- 骨を書く間隔（KemonoController）。カメラからの距離（スタッド）が Chikai までは毎コマ、Naka までは NakaKoma コマごと、
		-- Tooi までは TooiKoma コマごと。その先とカメラの後ろは SotoKoma コマごと
		Kankaku = { Chikai = 50, Naka = 110, Tooi = 220, NakaKoma = 2, TooiKoma = 4, SotoKoma = 10 },
		-- 尻尾振り（Shippo）の炎の帯（KemonoController。自分の画面にだけ作る）。Hone は型紙ごとの帯の根元と先の骨（無い型紙は出さない）、
		-- Iro は根元と先の色（RGB）、Jumyo は帯の残る秒、Hikari は光の強さ、Toumei は始めの透明度。動きの furi の間だけ出す
		Honoo = {
			Hone = { KitsuneBi = { "tail1", "tail_05" } },
			Iro = { { 255, 220, 110 }, { 255, 70, 20 } },
			Jumyo = 0.3,
			Hikari = 1,
			Toumei = 0.1,
		},
	},

	-- 頭上の名札（上忍・首領の個体とプレイヤーのキャラクターの名前）が画面の上で重なるときだけ、名前の文字を上へずらし、
	-- 収まらない名前の文字を一時的に抑える（#119 の PM判断 10/21 21:18）。決め方は NafudaZurashi.luau。
	-- 名札の文字は 18 ピクセル（Appearance.luau）。Step は文字の高さ + Margin + ReturnMargin 以上にして、重なった2人を
	-- 1段ずらすだけで読めるようにする。仮の値
	NafudaZurashi = {
		Step = 24, -- 1段ずらす高さ（ピクセル。上へ）
		MaxDan = 2, -- ずらす段の上限（個体から遠い位置へ逃がさない。これより多く重なる名前は文字を抑える）
		Margin = 2, -- 名前の文字の枠の間をあける幅（ピクセル）。これより狭いと重なるとみなす
		ReturnMargin = 4, -- ずらした名前を低い段へ戻すときに、余分に空いていることを求める幅（ピクセル。境目で行き来させない）
		StickyDistance = 10, -- 決める順で、前に文字を出していた名札をこの距離（スタッド）だけ近いとみなす
	},

	-- 仲間の頭上の体力バー（#183 の PM判断 2026-10-24。本人の実2人プレイの後の要望）。同じパーティーで出撃しているほかの
	-- プレイヤーの名札の名前の下に、細い明るい青のバーを各自の画面で出す（自分の頭上には出さない）。決め方は NakamaTairyoku.luau。
	-- 上忍と首領の個体の体力バー（Appearance.luau。幅 100・高さ 8 の軍の色）より細く短くして見分ける。
	-- 名札の文字（見せる距離 120）と同じく画面のピクセルの大きさなので、名札より手前の距離で消し、遠いほど短くする。
	-- 本人の2人プレイと狭い画面で見直す仮の値
	-- 操作キャラクターと将の相棒（#598・#661。キャラクター ID ごと）。ネムは右にピヨチ、左にウサピ（公式の絵と同じ側）。Studio で見て直す仮の値
	Otomo = {
		Yose = 18,
		MukiYose = 8,
		Hanare = 14,
		YureHaba = 0.2,
		YureByo = 1.6,
		YureKaku = 7,
		HashiriKaku = 16,
		HashiriHayasa = 26,
		Mieru = 220,
		Hito = {
			Nemu = {
				{ Mesh = "Piyochi", Nagasa = 1.15, Migi = 1.9, Mae = -0.35, Ue = 3.5, Zure = 0 },
				{ Mesh = "Usapi", Nagasa = 1.45, Migi = -1.9, Mae = -0.35, Ue = 3.6, Zure = 0.45 },
			},
			-- 甲賀2 の敵将シンラ（#661）の鬼兜。原画と同じ右の側で、頭と同じくらいの大きさ。腕に当たらない高さへ上げる
			KariShinra = {
				{ Mesh = "OniKabuto", Nagasa = 1.9, Migi = 2.05, Mae = -0.3, Ue = 4.1, Zure = 0 },
			},
			-- ふだんは左の横を走り（本人 2026-12-24）、技では左肩の後ろへ飛び乗ってから出る
			Shaoran = {
				{
					Mesh = "RiriHone",
					Nagasa = 1.6,
					Migi = -1.15,
					Mae = -0.75,
					Ue = 3.7,
					Zure = 0,
					Hashiru = {
						Migi = -2.8,
						Mae = 0.4,
						Hajimeru = 1.2,
						Tomaru = 0.3,
						Yose = 12,
						Saidai = 48,
						Hanare = 60,
						Yokeru = 1.8,
						MukiYose = 12,
						Hayasa = 25,
						HoSukunai = 3.5,
						HoOoi = 5.5,
						HoSaidai = 8.5,
						Haneru = 0.45,
						Ashi = 62,
						Ude = 45,
						Furu = 9,
						Maenomeri = 16,
					},
				},
				{ Mesh = "Riri", Sugata = "RiriHone", Nagasa = 1.6, Migi = -1.15, Mae = -0.75, Ue = 3.7, Zure = 0 },
				{ Mesh = "RiriTama", Sugata = "RiriHone", Nagasa = 1.5, Migi = -1.15, Mae = -0.75, Ue = 3.7, Zure = 0 },
			},
		},
	},
	-- 味方首領ハヤテの相棒の鷹ナルカミ（#143）。クライアントの NarukamiController が Part を組んで自分の画面にだけ描く見た目で、判定・AI・
	-- 体力・撃破には触れない。動きの計算は Narukami.luau。形と動きは Studio で見て直す仮の値
	Narukami = {
		Scale = 1, -- 鷹全体の大きさの倍率。1 で長さ約 3、両翼の幅 6.7（背丈 5 スタッドの体より翼が広く、遠目に読める。公式の画も体の半分ほど）
		-- 胴の部品。Kata は Block か Wedge（くさび。厚い側が +Z、薄い側が -Z の下）。Size は幅・高さ・長さ、Ichi は胴の中心からの位置
		-- （x は右、y は上、z は後ろ）、Iro は色（0〜255。公式の画の茶の背、灰の腹、濃い翼、黄のくちばしと目）、Yaw は Y 軸の回し（度）
		Buhin = {
			{
				Name = "Do",
				Kata = "Block",
				Size = { 0.66, 0.54, 0.96 },
				Ichi = { 0, 0.01, -0.09 },
				Iro = { 112, 76, 50 },
			},
			{
				Name = "Hara",
				Kata = "Block",
				Size = { 0.56, 0.16, 0.76 },
				Ichi = { 0, -0.3, -0.15 },
				Iro = { 178, 168, 150 },
			},
			{
				Name = "Koshi",
				Kata = "Wedge",
				Size = { 0.58, 0.44, 0.58 },
				Ichi = { 0, -0.05, 0.67 },
				Iro = { 100, 68, 46 },
				Yaw = 180,
			},
			{ Name = "O", Kata = "Block", Size = { 0.86, 0.08, 0.72 }, Ichi = { 0, -0.2, 1.22 }, Iro = { 96, 66, 44 } },
			{
				Name = "OSaki",
				Kata = "Block",
				Size = { 0.92, 0.09, 0.18 },
				Ichi = { 0, -0.2, 1.67 },
				Iro = { 46, 36, 30 },
			},
			{
				Name = "Atama",
				Kata = "Block",
				Size = { 0.44, 0.42, 0.48 },
				Ichi = { 0, 0.26, -0.72 },
				Iro = { 96, 66, 44 },
			},
			{
				Name = "Kuchibashi",
				Kata = "Wedge",
				Size = { 0.2, 0.2, 0.3 },
				Ichi = { 0, 0.2, -1.11 },
				Iro = { 236, 190, 62 },
			},
			{
				Name = "MeMigi",
				Kata = "Block",
				Size = { 0.06, 0.09, 0.1 },
				Ichi = { 0.225, 0.31, -0.84 },
				Iro = { 245, 205, 60 },
			},
			{
				Name = "MeHidari",
				Kata = "Block",
				Size = { 0.06, 0.09, 0.1 },
				Ichi = { -0.225, 0.31, -0.84 },
				Iro = { 245, 205, 60 },
			},
		},
		-- 翼（左右対称）。棒に見えないよう、幅（Chord）の広い厚みのある板を肩から順に並べる（真横から見ても線にならないよう、飛ぶ間は Habataki の Hineri で捻る）。Kata は肩の位置（胴の中心から。x は右の翼の値）。
		-- Uchi は肩から肘までの板、Obi はその後ろ縁の濃い帯、Soto は肘から先の板、Hashi は先の三角（前の縁がまっすぐで後ろ縁が細る）。
		-- Span は長さ、Chord は幅、Atsusa は厚み、Mae は板の中心の後ろへのずれ、Shita は下へのずれ
		Hane = {
			Kata = { 0.3, 0.15, -0.2 },
			Uchi = { Span = 1.2, Chord = 1.05, Atsusa = 0.14, Mae = 0.05, Shita = 0, Iro = { 92, 62, 42 } },
			Obi = { Span = 1.2, Chord = 0.32, Atsusa = 0.09, Mae = 0.67, Shita = 0.02, Iro = { 58, 44, 36 } },
			Soto = { Span = 1, Chord = 0.95, Atsusa = 0.11, Mae = 0.05, Shita = 0, Iro = { 70, 52, 40 } },
			Hashi = { Span = 0.85, Chord = 0.95, Atsusa = 0.09, Mae = 0.05, Shita = 0, Iro = { 40, 32, 28 } },
		},
		-- 普段の輪。根元の部品の Height 上（背丈 5 の体の頭から約 8 上）を半径 Radius、周期 Shuki 秒で回り、上下に Yure を周期 YureShuki 秒で揺れる
		Mawari = {
			Height = 10,
			Radius = 7,
			Shuki = 5,
			Yure = 0.5,
			YureShuki = 3,
		},
		-- 型の急降下。判定の時刻に着くよう Jikan 秒前に飛び出し（知るのが遅れたら最短 MinJikan 秒。判定から Okure 秒より遅れて知った
		-- 型には飛ばない）、正面の Kyori 先の根元の部品から Takasa 上へ着く。Mae は高さを保って先へ寄る割合。Modori 秒で輪へ戻り、
		-- 戻り始めは向きの先へ Nukeru 進みながら Agari 上がる曲線
		Kyuko = {
			Jikan = 0.4,
			MinJikan = 0.2,
			Okure = 0.25,
			Kyori = 12,
			Takasa = 0.5,
			Mae = 0.7,
			Modori = 0.9,
			Nukeru = 8,
			Agari = 2,
		},
		-- 左の前腕に止まる。Yuko が false なら輪を描くだけ。止まってから（水平の速さ UgokiSokudo スタッド/秒以下）と型の判定から
		-- Machi 秒たったら Oriru 秒かけて降りる（腕の Takasa 上から）。止まる位置は肘から手首へ Ude の割合の所の Ue 上で、体の外（左）へ
		-- Yoko。体を Pitch 度起こす。腕の骨の姿に合うかは Studio で見る仮の値
		-- 今は切ってある（2026-11-01 の Studio で、たたんだ翼の大きな板が顔と胴に重なった）
		Tomaru = {
			Yuko = false,
			Machi = 6,
			UgokiSokudo = 1,
			Oriru = 1.2,
			Ude = 0.6,
			Ue = 0.75,
			Yoko = 0.35,
			Pitch = 55,
			Takasa = 3,
		},
		-- 状態ごとの翼の角度（度）。Ue は肩で上げる角度と Haba の振れ（周期 Shuki 秒）、Hiji は肘と HijiHaba の振れ、Ushiro は後ろへ流す角度、
		-- Hineri は前の縁を上げる捻り
		Habataki = {
			Mawaru = { Ue = 6, Haba = 20, Shuki = 0.8, Hiji = -6, HijiHaba = 14, Ushiro = 6, Hineri = 14 },
			Kyuko = { Ue = 18, Haba = 0, Shuki = 1, Hiji = -30, HijiHaba = 0, Ushiro = 50, Hineri = 8 },
			Kaeru = { Ue = 12, Haba = 30, Shuki = 0.35, Hiji = -8, HijiHaba = 20, Ushiro = 0, Hineri = 18 },
			Oriru = { Ue = 28, Haba = 22, Shuki = 0.3, Hiji = -12, HijiHaba = 12, Ushiro = -8, Hineri = -18 },
			Tomaru = { Ue = -6, Haba = 0, Shuki = 1, Hiji = 0, HijiHaba = 0, Ushiro = 80, Hineri = 72 },
		},
		HijiOkure = 50, -- 肘の振れが肩より遅れる位相（度）
		HaneYose = 14, -- 翼の角度を目標へ寄せる速さ（毎秒の指数）。状態が変わっても跳ねないように
		MukiYose = 8, -- 体の向きと傾きを目標へ寄せる速さ（毎秒の指数）
		MinIdo = 0.002, -- 1フレームにこれより動かなければ、前の向きのまま（スタッド）
		-- イベントシーンの鷹（#184）。腕の上では体の外へ Yoko・上へ Ue だけ離す（戦闘中の止まり方は翼が顔と胴に重なったので Yuko false。ecfcf23）。
		-- 飛び立つときは太陽の方（上向きは Noboru 以上）へ Sokudo まで加速し、はじめの Tame 秒は Joshou で跳ね上がる。Byo 秒で消す
		Scene = { Ue = 0.9, Yoko = 1.05, Pitch = 14, Sokudo = 52, Tame = 0.35, Joshou = 3, Noboru = 0.3, Byo = 2.4 },
		MaxPitch = 65, -- 飛ぶ向きの上下の傾きの上限（度）
		Bank = 0.35, -- 曲がる速さ（度/秒）に掛けて体を傾ける倍率
		MaxBank = 35, -- 体の傾きの上限（度）
	},

	NakamaTairyoku = {
		Haba = 64, -- KinKyori までのバーの幅（ピクセル）
		SaishoHaba = 40, -- MaxDistance でのバーの幅（ピクセル）
		Takasa = 4, -- バーの高さ（ピクセル）
		Sukima = 2, -- 名札の名前の行の下端とバーの間（ピクセル。上忍と首領の個体の体力バーと同じ）
		KinKyori = 20, -- バーを Haba のまま出す、カメラから相手の頭までの距離（スタッド）
		MaxDistance = 100, -- 新しくバーを出す、カメラから相手の頭までの距離の上限（スタッド）
		KyoriYoyu = 5, -- 出しているバーを残す距離の上乗せ（MaxDistance + KyoriYoyu まで残す。縁で点滅させない）
		ZanzoMachi = 0.5, -- 減った分の残像を、縮め始めるまで残す秒数（続けて減ったら取り直す）
		ZanzoHayasa = 1, -- 残像を今の残りまで縮める速さ（バーの長さに対する割合/秒）
		-- バーを、名札の中心からカメラへ向かう線の上でカメラの側へ寄せる距離（スタッド。画面の上の位置と大きさは変わらない）。
		-- 名札と同じ奥行きのままだと、約 50 より遠くでバーが頭と肩の上にかかり、手前の頭と体と武器に隠れるため。
		-- カメラまでの距離の半分を超えては寄せない
		Temae = 2,
	},

	-- 頭上の体力バーの中身の幅（#214 の PM判断 2026-12-01 17:30）。決め方は TairyokuBar.luau。上忍と首領の個体・付いてくる人物の
	-- バー（Appearance.luau。幅 100）と、仲間のバー（上の NakamaTairyoku 節。幅 64〜40）が同じ値を使う
	TairyokuBar = {
		-- 体力が 0 より上の時に残す中身の最小の幅（バーの長さに対する割合）。体力 0 は幅 0、これより長い時は割合のまま。
		-- 幅 100 のバーで 4 ピクセル、仲間のバーで 2.6〜1.6 ピクセル（細い線 1 本）。Studio の画では未確認の仮の値
		NakamiSaisho = 0.04,
	},

	-- 支配エリア。兵站線でつながった拠点の周りは、その拠点の軍の支配エリアになり、その軍の部隊と上忍・首領の能力が上がる。
	-- 判定は ShihaiArea.luau にある
	ShihaiArea = {
		Radius = 120, -- 拠点の中心からこの距離（スタッド）までが、その拠点の軍の支配エリア
		Push = 1.2, -- 支配エリアの中の部隊の、交戦の押す力の倍率（Kosen.luau の押す力に掛ける）
		Attack = 1.2, -- 支配エリアの中の上忍と首領の攻撃の倍率
		Defense = 1.2, -- 支配エリアの中の上忍と首領の防御の倍率
	},

	-- 全身のオーラ（#331 の本人の依頼 2026-12-05。兵站切断の全身オーラ #101 を共通の部品にして、種類を表で持つ）。どの体に
	-- どの種類を出すかは、サーバーが体にタグ（種類の Tag）を付けて渡す。決まりは Aura.luau、描くのは AuraController。
	-- 枠の数（HikariMax など）と体の形（AuraTakasaMax・KaoWariai）は下の HeitanSetsudan 節のまま、どの種類も同じ値を使う
	Aura = {
		-- 画質の設定（UserGameSettings.SavedQualityLevel の 1〜10。0 は自動）がこの値以下の間と、重い端末（スマホ・タブレット）
		-- では、粒を少ないほうの数（TsubuRateHikui・TsubuKazuHikui）にする。帯と縁取りと柱は粒でないので、低い画質でも残る
		HikuiGashitsu = 3,
		ArawareNokoru = 3, -- 現れの演出の目印（サーバーが置く見えない部品）を残す秒
		Shurui = {
			-- 兵站切断（#101）。くすんだ青灰が頭から足元へ流れ落ちる弱いオーラ。帯の幅・粒の形は HeitanSetsudan 節
			HeitanSetsudan = {
				Tag = "HeitanSetsudan",
				Yusen = 1,
				Saki = false,
				Muki = "Shita",
				UeNobi = 0,
				HikariIro = { 84, 100, 150 },
				-- #510（本人 2026-12-11「今の3割ぐらいに」）: 見えている量（1 − 透明度）・光・粒の数を前の 3 割にした。
				-- 前は塗り 0.45・縁 0・帯の光と粒の光 0.25・粒 18・粒の透明度 0.35/0.45、帯は HeitanSetsudan 節の折れ線。
				-- 帯の折れ線はほかの種類が省いた時の既定なので、節は変えずにここで持つ
				HikariTomei = 0.84,
				FuchiIro = { 178, 192, 235 },
				FuchiTomei = 0.7,
				ObiIro = { 150, 165, 215 },
				ObiMoyo = 2.2,
				ObiHayasa = 0.9,
				ObiHikari = 0.075,
				ObiMaeShuyaku = 3,
				ObiMaeGenin = 1,
				ObiTomeiShuyaku = { { 0, 1 }, { 0.33, 0.964 }, { 0.45, 0.88 }, { 0.85, 0.88 }, { 1, 0.985 } },
				ObiTomeiGenin = { { 0, 1 }, { 0.33, 0.955 }, { 0.42, 0.865 }, { 0.8, 0.88 }, { 1, 0.985 } },
				TsubuTexture = "rbxasset://textures/particles/smoke_main.dds",
				TsubuIro = { 165, 180, 230 },
				TsubuHikari = 0.075,
				TsubuRate = 5,
				TsubuRateHikui = 5,
				TsubuTomei = { { 0, 1 }, { 0.2, 0.805 }, { 0.7, 0.835 }, { 1, 1 } },
				TsubuSizeSaki = 0.2,
			},
			-- 倒せない強敵（#331。伊賀3 の「狐白でない者」）。狐の面の白を芯に、隈取りの浅葱を縁にした、足元から頭の上へ
			-- 立ちのぼる強いオーラ（兵站切断の「下へ落ちる弱いオーラ」と逆の向き）。縁取りの枠は自分・将より先に取る。
			-- 鬼神化の赤・毒の緑・敵味方の赤と青・兵站切断の青灰・風魔の下忍の紫を避ける。どれも仮の値で、画で確かめて決める。
			-- 2026-12-05 13:20 の PM判断で強めた（前は、昼の明るい地面と緑の下忍の群れの中で、細い縁取りと足元の粒しか
			-- 読めなかった。docs/shots/331/2026-12-05-aura-q21-q01.jpg）:
			-- - 帯は頭の上 5 まで（全高 5 の体で長さ 10。前は 1.5）。足元の幅 6.5・上端 4（前は 5・2.5）。前は白に近い色を
			--   ほぼ足し算（ObiHikari 0.85）で重ねていて明るい背景に溶けたので、浅葱を濃くして足し算を少し弱める（0.7）
			-- - 頭の上の柱を一番濃くし（群れの頭越しに見える）、体の間は動きが読める濃さに留める
			-- - 同じ帯を 1 枚（模様と速さをずらす）と白い芯 1 枚を重ねる（ObiKasane）。足元に浅葱の輪（Wa）、体のまわりに
			--   明かり（Akari。地面と近くの下忍が浅葱に照る）
			-- - 粒の数は前のまま（TsubuRate 32・低い画質と重い端末は 12）。帯・輪・縁取りは粒でないので、低い画質でも残る
			-- 2026-12-06 に抑えた（#363 の本人の依頼「光りすぎてちょっとよくわからないのでもう少し演出を抑えて」。そばに来た
			-- 強敵の体が白い影になり、顔・衣装・刃の動きが読めなかった。docs/shots/331/2026-12-05-aura-chikaku.jpg）。どれも仮の
			-- 値で、Studio の画で詰める。上の 13:20・14:50 の数字は前の値:
			-- - 体の塗りをごく薄く（HikariTomei 0.55 → 0.92）。浅葱の縁取り（FuchiTomei 0）は残す
			-- - 明かりを弱く（Akari の Akarusa 4 → 1・Todoku 18 → 10。そばに来ても画面が浅葱に寄らない）
			-- - 帯は頭の上の柱（上端からの割合 0.1〜0.42）を前のまま残し、頭頂（0.5）から足元を薄く（主の帯 0.82〜0.91・
			--   2 枚目の浅葱 0.91〜0.95・白い芯 0.88〜0.982。前は 0.15〜0.6・0.2〜0.7・0.3〜0.85）。明るさ ObiAkarusa は 3 のまま
			--   （1.75 に下げると 40 先で頭の上の柱が沈んだ。体の間の濃さは 1.75 の時の値と同じになる透明度にした）
			-- - 粒を減らす（TsubuRate 32 → 16・TsubuHikari 0.9 → 0.5）。低い画質と重い端末の数（12）は前のまま
			-- - 足元の輪（Wa）・頭の上の柱・色・向き・速さ・現れの演出（Araware の Kitsunebi）は変えていない
			Kyoteki = {
				Tag = "AuraKyoteki",
				Yusen = 2,
				Saki = true,
				Muki = "Ue",
				UeNobi = 5,
				HikariIro = { 235, 252, 250 },
				HikariTomei = 0.92,
				FuchiIro = { 64, 201, 204 },
				FuchiTomei = 0,
				ObiIro = { 80, 215, 220 },
				ObiMoyo = 3.2,
				ObiHayasa = 3.2,
				ObiHikari = 0.7,
				-- 2026-12-05 14:50 の Studio の画: 帯の分け方が 1 だと透明度が上端 1 → 下端 0.6 の直線になり、頭の上の柱が
				-- 写らなかった。12 に分けて折れ線を効かせ、明るさ 3・足し算 0.7 で昼の地面と緑の群れの上でも柱が読める。
				-- 明るさは 3 のまま（#363 で 1.75 に下げると 40 先で頭の上の柱が沈んだ。Studio 2026-12-06。体の間は透明度で薄くする）
				ObiBunkatsu = 12,
				ObiAkarusa = 3,
				ObiMaeShuyaku = 3,
				ObiMaeGenin = 1,
				ObiHabaUe = 0.8,
				ObiHabaShita = 1.3,
				-- { 上端からの割合, 透明度 }。全高 5 の体では 0.5 が頭頂、0.6 が目の高さ。上端で消え、頭の上の柱（0.1〜0.42）が
				-- 一番濃い。頭頂から足元（0.5〜1）は兵站切断（0.6）より薄く、顔・衣装・刃の動きを隠さない（#363。前は 0.5 が
				-- 0.15、体の間 0.4、足元 0.6）。帯は 12 に分けた点（1/12 ごと）でだけ読まれるので、柱は 0.42 と 0.5 の間で薄れる
				ObiTomeiShuyaku = {
					{ 0, 1 },
					{ 0.1, 0.45 },
					{ 0.3, 0.1 },
					{ 0.42, 0.2 },
					{ 0.5, 0.82 },
					{ 0.6, 0.88 },
					{ 0.9, 0.88 },
					{ 1, 0.91 },
				},
				ObiTomeiGenin = {
					{ 0, 1 },
					{ 0.1, 0.45 },
					{ 0.3, 0.1 },
					{ 0.42, 0.2 },
					{ 0.5, 0.82 },
					{ 0.6, 0.88 },
					{ 0.9, 0.88 },
					{ 1, 0.91 },
				},
				ObiKasane = {
					-- 2 枚目の浅葱。少し細く、模様を短く速くして、1 枚目の模様のすき間を埋める。#363 で頭頂から足元を薄くした
					-- （柱は前のまま。前は 0.5 が 0.2、体の間 0.5、足元 0.7）
					{
						Iro = { 64, 201, 204 },
						HabaUe = 0.55,
						HabaShita = 1,
						Moyo = 2.1,
						Hayasa = 4.4,
						Hikari = 0.5,
						Tomei = {
							{ 0, 1 },
							{ 0.15, 0.4 },
							{ 0.35, 0.1 },
							{ 0.42, 0.25 },
							{ 0.5, 0.91 },
							{ 0.6, 0.94 },
							{ 0.9, 0.94 },
							{ 1, 0.95 },
						},
					},
					-- 白い芯。細く速い。頭の上で一番濃く、頭頂から足元はほぼ消す（顔と体を白く塗りつぶさない。#363。前は 0.5 が
					-- 0.3、0.6 が 0.75、足元 0.85）
					{
						Iro = { 245, 255, 255 },
						HabaUe = 0.2,
						HabaShita = 0.5,
						Moyo = 1.8,
						Hayasa = 5.5,
						Hikari = 0.9,
						Tomei = { { 0, 1 }, { 0.2, 0.5 }, { 0.4, 0.15 }, { 0.5, 0.88 }, { 0.6, 0.977 }, { 1, 0.982 } },
					},
				},
				-- 足元の輪（Wa）は書かない（#427 の本人の依頼 2026-12-08「こはくが倒れると円形のエフェクトも倒れるんだよね。変だから
				-- 無くしておいて。立ち上るオーラはいい感じなのでそのままで良い」。輪は体の根に付くので、倒れると一緒に傾いた。前は
				-- 浅葱の { 64, 201, 204 }・半径 3.5・幅 0.6）。欄の仕組み（Aura.waKeiOf・waDasuKa）は他の種類のために残す
				-- 体のまわりの浅葱の明かり。足元の地面に色が乗るだけの弱さにする（#363。前は明るさ 4・届く 18 で、そばに来ると
				-- 地面・操作キャラ・画面全体が浅葱に寄った）
				Akari = { Iro = { 120, 235, 235 }, Akarusa = 1, Todoku = 10 },
				-- 狐火の粒。白く出て、浅葱になって消える
				TsubuTexture = "rbxasset://textures/particles/sparkles_main.dds",
				TsubuIro = { 245, 255, 255 },
				TsubuIroSaki = { 64, 201, 204 },
				TsubuHikari = 0.5,
				TsubuRate = 16,
				TsubuRateHikui = 12,
				TsubuTomei = { { 0, 0.1 }, { 0.6, 0.3 }, { 1, 1 } },
				TsubuSizeSaki = 0.1,
				TsubuSize = 0.7,
				TsubuSpeedMin = 3,
				TsubuSpeedMax = 5,
				TsubuLifeMin = 0.9,
				TsubuLifeMax = 1.3,
				TsubuSpread = 30,
				TsubuGravity = 2,
			},
		},
		Araware = {
			-- 狐火の柱（#331）。白い芯と浅葱の外側の柱が立って細く消え、足元に輪が広がり、狐火の粒が舞い上がる。音は重い
			-- 打撃（斬馬刀の命中の流用。新しい素材は足さない）。画面全体の効果は出さない。仮の値
			Kitsunebi = {
				Byo = 0.9,
				Takasa = 16,
				Haba = 4.5,
				ShinIro = { 245, 255, 255 },
				ShinTomei = 0.15,
				SotoIro = { 64, 201, 204 },
				SotoTomei = 0.55,
				WaHankei = 9,
				TsubuTexture = "rbxasset://textures/particles/sparkles_main.dds",
				TsubuKazu = 28,
				TsubuKazuHikui = 10,
				Oto = "ZanbatoHit",
				OtoOkisa = 1,
			},
			-- 土煙（#339 の窮地の予兆と、伏兵の頭の現れ）。低く太い土色の柱が立って消え、足元に輪が広がり、土の粒が舞う。
			-- 音は斬馬刀の振り（地面を蹴る音の代わり。新しい素材は足さない）。予兆では将の周りに何本か並ぶので音は小さめ。仮の値
			Tsuchikemuri = {
				Byo = 1,
				Takasa = 7,
				Haba = 6,
				ShinIro = { 214, 196, 160 },
				ShinTomei = 0.45,
				SotoIro = { 150, 124, 88 },
				SotoTomei = 0.6,
				WaHankei = 8,
				TsubuTexture = "rbxasset://textures/particles/smoke_main.dds",
				TsubuKazu = 20,
				TsubuKazuHikui = 8,
				Oto = "ZanbatoSwing",
				OtoOkisa = 0.6,
			},
			-- 白い糸（#339 の窮地の見た目の種類「糸」）。細く高い白の柱が何本か立つ。音は刀の振り。仮の値
			Kumoito = {
				Byo = 1,
				Takasa = 14,
				Haba = 1.6,
				ShinIro = { 255, 255, 255 },
				ShinTomei = 0.1,
				SotoIro = { 214, 222, 232 },
				SotoTomei = 0.5,
				WaHankei = 6,
				TsubuTexture = "rbxasset://textures/particles/sparkles_main.dds",
				TsubuKazu = 14,
				TsubuKazuHikui = 6,
				Oto = "KatanaSwing",
				OtoOkisa = 0.6,
			},
		},
	},

	-- 兵站切断（#101 の PM判断 2026-11-04 20:49。本人の「兵站が切れた場所で戦っているとHP以外の能力値が0.8倍」「敵も同じ」）。
	-- 交差拠点を越えた前線の先と、自軍の孤立した拠点にいるプレイヤー・上忍・首領・部隊の下忍の能力値に1度だけ掛ける（PM判断 2026-11-05 18:30）。
	-- 分類と適用の決まりは HeitanSetsudan.luau（固定の距離は持たない）。体力の最大と今の体力は変えない。下の倍率は Stats の補正の multiply で、
	-- AttackSpeed は攻撃の速さの倍率（秒数は既存の割る経路でだけ伸びる）。Defense は防御の値の低下で、被ダメージの倍率ではない
	HeitanSetsudan = {
		Attack = 0.8,
		Defense = 0.8,
		WalkSpeed = 0.8,
		AttackSpeed = 0.8,
		Interval = 0.25, -- プレイヤーと部隊の下忍の個体を見回る間隔（秒）。上忍と首領は部隊を進める間隔（Butai 節の MoveInterval）
		-- 全身のオーラの負荷（PM判断 2026-11-05 18:29。出し方は AuraController）。全身の縁取り（Highlight）を一度に出す数。Roblox の同時数の
		-- 上限 31 のうち、将の予兆・鬼神化・構え・当たりの光の分を残す。自分、ほかのプレイヤー、将、カメラに近い下忍の順に渡す
		HikariMax = 14,
		-- 重い端末（スマホ・タブレット。Tanmatsu.omoiOf。#204 の下忍の個体の上限と同じ条件。#222 の PM判断 2026-12-02。前は
		-- スマホの小さい画面だけで、タブレットは HikariMax だった）
		HikariMaxSumaho = 8,
		HikariIji = 12, -- 今持っている下忍をこの距離（スタッド）だけ近いとみなす（距離の小さな差で持ち主を替えない）
		ObiKyori = 160, -- 下忍に流れ落ちる帯を出す、カメラからの距離（スタッド）の上限
		-- 全身のオーラの形（PM判断 2026-11-05 21:22「頭上の煙だけ除去、全身オーラは維持」。計算は HeitanSetsudan.auraKeiOf・tsubuSaijoOf）。
		-- 帯は足の裏から頭頂まで、粒は顔より下から出して、頭より上に煙を立てない
		AuraTakasaMax = 9, -- 体の高さ（足の裏から頭頂）の上限（スタッド）
		KaoWariai = 0.33, -- 頭頂から体の高さのこの割合までを顔とみなす（全高 5 で 1.65。目の高さ 3.54〜4.07 のあごの下）。帯を薄くし、粒はこの下から出す
		ObiHabaUe = 0.7, -- 帯の上端の幅（体の高さに掛ける割合）
		ObiHabaShita = 0.8, -- 帯の下端の幅（体の高さに掛ける割合）
		-- 帯の透明度の折れ線（{ 頭頂からの割合, 透明度 }）。頭頂で消え、顔の間は薄い
		ObiTomeiShuyaku = { { 0, 1 }, { 0.33, 0.88 }, { 0.45, 0.6 }, { 0.85, 0.6 }, { 1, 0.95 } },
		ObiTomeiGenin = { { 0, 1 }, { 0.33, 0.85 }, { 0.42, 0.55 }, { 0.8, 0.6 }, { 1, 0.95 } },
		TsubuSize = 0.6, -- 粒の出始めの大きさ（スタッド）
		TsubuSpeedMin = 2, -- 粒の出る速さ（スタッド毎秒。下向き）
		TsubuSpeedMax = 3,
		TsubuLifeMin = 0.6, -- 粒の寿命（秒）。あごの下から足元へ届く長さ
		TsubuLifeMax = 0.9,
		TsubuSpread = 35, -- 粒の広がり（度。下向きからの傾き。X と Y の両方）
		TsubuGravity = 3, -- 粒の下向きの加速（スタッド毎秒毎秒）
	},

	-- 道の障壁（#129 の PM判断 2026-10-21 20:08 の可逆の試験。本人の「そろそろ道以外は通れないようにしてみるか。プレイヤー含め」）。
	-- 伊賀1の仮版で、出撃の間だけ、通れる範囲（拠点の広場・つながりの道・出撃と退避の足場）の外側に岩壁と柵を置き、
	-- プレイヤーも両軍の NPC も道の外を横切れなくする。範囲の計算は MichiShoheki.luau、置き方は MichiShohekiService。
	-- 使うかはステージの定義（Stages.luau の michiShoheki）と窓口の SetMichiShoheki で決める。
	-- 正式な地形（#37）ができたら、地形で通れなくしてこの仕組みを外す。詰まるなら敵の数や補充を下げずに、先に幅を広げる
	MichiShoheki = {
		-- 道の通れる幅（スタッド）。見た目の道（幅 16）の両側に 12 ずつ。交戦で斬り合う両軍の個体と、部隊の下忍の広がり
		-- （GeninKotai 節の Spread 10 の円）が入る幅
		MichiHaba = 40,
		KyotenYoyu = 2, -- 拠点の範囲の縁から柵までの余裕。拠点の中の戦う広さ（通常拠点 80 × 80・本陣 110 × 110）は削らない
		AshibaYoyu = 8, -- 出撃地点と退避地点の周りの足場の、地点から縁までの距離
		AshibaHaba = 24, -- 拠点と道に重ならない足場（伊賀1では本陣の外の退避地点）を、拠点か道へつなぐ通路の幅
		-- 落石地点で道を狭める幅。落石の岩の並び（RakusekiService。真ん中の岩と左右の岩で、地面の高さで約 31）より狭くし、
		-- 岩で道を塞げるようにする。0 なら狭めない
		SebameHaba = 28,
		SebameAtsusa = 8, -- 狭める岩の、道に沿った厚み
		-- 壁（柵と、岩壁の一番低い部品）の切り立った面の地面からの高さ。上に壁の厚みと同じ直径の丸い頂を寝かせて載せるので、
		-- 上の端はこれに Atsusa の半分を足した高さ（MichiShoheki.kabeBuhinOf）。プレイヤーのジャンプ（Jump 節の Height 7.2）と、
		-- ほかのプレイヤーの頭の上からのジャンプより高く。10/22 の Studio で、高さ 5 の台（ほかのプレイヤーの頭の代わり）の上から
		-- 跳ぶと、上が平らな 13 の柵は 20 回とも上に乗り、PM判断（#129、2026-10-22 11:45）の仮案の 15 と丸い頂でも 20 回中 11 回
		-- 体が頂に乗り上げた（体の下の端が面より上へ出ると、丸い頂を坂のように登る）。16 と 17 は 20 回とも越えなかったが、
		-- 台の上から跳んだ体の中心の一番上は 16.99 で、16 では体の下の端と面の差が 0.05 しか無いので 17 にする（地面からは 15 でも
		-- 10 回とも越えず、体の中心の一番上は 12.45）。落石の岩（Rakuseki 節の Iwa.Takasa）より低くしない
		Takasa = 17,
		Atsusa = 4, -- 壁の厚み。丸い頂の直径も同じ
		Shizumi = 3, -- 壁を地面の下へ沈める深さ（地面の凹凸で、壁の下に隙間を作らない）
		KabeNagasa = 24, -- 壁を置く部品の1つの長さの上限（部品ごとに見た目の高さを少し変える）
		SotoYoyu = 1.5, -- 範囲の外とみなす、範囲の縁からの距離（体が壁に触れているだけでは外とみなさない）
		FukkiMachi = 1, -- 倒れていないプレイヤーが範囲の外にこの秒数いたら、範囲の中へ戻す（閉じ込めを解く。体力と兵力は変えない）
		FukkiFuchi = 4, -- 範囲の中へ戻すときに、範囲の縁からこの距離だけ内側に立たせる
		KotaiFuchi = 2, -- NPC の個体を出す位置・歩く先を、範囲の縁からこの距離より内側にする
		Kankaku = 0.5, -- プレイヤーが範囲の外にいないかを確かめる間隔（秒）
	},

	-- 城の見た目の部品に貼る画像（#373。組み立て Iga2ShinShiroKumitate.luau が、部品の欄 hari の名前で引いて Decal を貼る）。
	-- 値は Roblox に登録した画像の ID。0 の間は Decal を作らない（部品の板は置く）
	ShiroHari = {
		Kumonosu = 90968357304617, -- 縦に張った蜘蛛の巣（円網）。白の透過画像（Decal 131200836094725 の画像）
		KumonosuMidare = 108053354211555, -- 乱れた古い巣（地面の網と柵の角の巣）。白の透過画像（Decal 134855908202938 の画像）
	},

	-- 士気。軍全体の士気を軍ごとに1本持ち、部隊の士気はそれに近くの出来事の補正を足して決める。計算は Shiki.luau にある。
	-- 交戦の押し合いは部隊どうしの士気の差で決まる（Kosen 節の ShikiEffect）
	Shiki = {
		Initial = 50, -- 軍全体の士気の開始時の値。部隊の士気も同じ値から始まる
		-- ステージと軍で替える開始時の値（#235。本人の依頼 2026-12-01「伊賀2は、敵は最初から士気が少し高めにしてほしい」）。
		-- ステージ ID と軍の名前で引き、書いていないステージと軍は Initial（Shiki.shokiOf。Kyoten 節の StageTaikyu と同じ持ち方で、
		-- コードにステージ ID の分岐を書かない）。軍全体の値で、部隊の士気は軍全体の値から求めるので、開始時の部隊は同じ値から
		-- 始まり、戦闘の途中で出る部隊（追手・罠・出し直し）は、その時点の軍全体の士気（この値から上下した後の値）から始まる。
		-- 60 は仮で、手応えは本人が遊んで決める
		-- 伊賀3 は敵 80・味方 50（#159 の本人の確定 2026-12-03 の仮の値「開始 敵80・味方50」。味方の 50 は Initial と同じ値だが、
		-- 確定の値として書いておく）
		StageInitial = { Iga2Shin = { Tekigun = 60 }, Iga3 = { Tekigun = 80, Mikatagun = 50 } },
		Min = 0, -- 軍全体と部隊の士気の下限
		Max = 100, -- 軍全体と部隊の士気の上限
		-- 士気が下がる量に掛ける、下がる側の軍ごとの倍率（#233。本人の依頼 2026-12-01「敵の士気が落ちすぎ。落ち方を全ステージ半減」）。
		-- 軍全体にも部隊にも、どの出来事にも同じ倍率を、下げる入口（Shiki.sageRyo）で1回だけ掛ける: 下の Dekigoto の Gun・Butai、
		-- 率いる上忍を失った部隊（Butai 節の JoninGekihaShiki）、伏兵の奇襲（Fukuhei 節の KishuShiki）、大喝の動揺（Daikatsu 節の
		-- Shiki）。それぞれの量は元のまま書いておき、上がる量には掛けない。敵軍 0.5 は仮で、落ち方の感じは本人が遊んで決める
		SageBairitsu = { Mikatagun = 1, Tekigun = 0.5 },
		-- 士気が上がる量に掛ける、上がる側の軍ごとの倍率（#517。本人の依頼 2026-12-11「伊賀4は味方の士気が増えやすすぎる。
		-- 増え方2/3ぐらいに」）。全ステージの既定は AgeBairitsu、ステージと軍で替える値は StageAgeBairitsu（StageInitial と同じ
		-- 持ち方。書いていないステージと軍は AgeBairitsu）。上げる入口（Shiki.ageRyo）で1回だけ掛ける: 下の Dekigoto の Gun・
		-- Butai、段の効果 ShikiAgeru・窮地の Tasuketa・罠の ShikiHazusu・兵器の ShikiMamotta（Shiki.ageru）、途中で着く将の鼓舞の
		-- 増えた分。それぞれの量は元のまま書いておく。ステージの値は末尾のステージのまとまりに書く
		AgeBairitsu = { Mikatagun = 1, Tekigun = 1 },
		StageAgeBairitsu = {},
		Radius = 150, -- 出来事の補正が届く距離（スタッド）。出来事の位置で最大、この距離で 0 になる
		Duration = 60, -- 出来事の補正が消えるまでの秒数。同じ速さで 0 へ戻る
		-- 出来事の種類ごとの上下の量
		Dekigoto = {
			JoninGekiha = { Gun = 5, Butai = 15 }, -- 上忍の撃破。得をするのは倒した側の軍
			Hikei = { Gun = 2, Butai = 10 }, -- 秘計の発動。得をするのは使った側の軍
		},
		-- 途中で着く将（#184。伊賀1はアトザ）が戦場に着いたとき、その将の軍全体の士気に1回だけ掛ける倍率（本人の指定 2026-11-10）。
		-- 掛けた後も Min〜Max に収め、Max を超えた分は切り捨てる（50→75、60→90、80→100）
		TochakuBairitsu = 1.5,
	},

	-- 秘計。持ち込みの上限枚数はボタンの数に合わせた仕様値なので Hikei.luau に置く
	Hikei = {
		-- 効果時間（秒）。ここに無い秘計の効果は期限なし（兵糧庫と爆破罠は拠点を失うまで残り、伏兵はその戦闘で奇襲するまで潜む。
		-- 伏兵の 120 秒は #113 の PM判断 2026-10-24 で撤廃した）
		Duration = {
			Rakuseki = 90, -- 岩が道を塞いでいる時間
			Chohatsu = 15, -- 相手の上忍を誘い出す時間
			Kishinka = 60,
			Daikatsu = 30, -- 動揺させる時間
		},
		-- 発動者から対象の地点までの距離の上限（スタッド）。これより遠い地点しか無ければ発動できない
		TargetRange = {
			Rakuseki = 60, -- 落石地点まで
			Daikakei = 60, -- 大火計地域の縁まで（中にいれば 0）
		},
		TickInterval = 0.5, -- 効果の期限切れを確かめる間隔（秒）
		-- 知らせを画面に出しておく秒数。知らせの帯（ShiraseObi 節）では上限で、短い文は早く消す（ShiraseObi.byoOf）
		NoticeTime = 4,
		-- 敵軍が使った秘計の、発動（知らせ）から効果までの予兆の秒（#269。仮の値）。ここに無い秘計と味方軍の秘計は 0 で、
		-- 今までどおり発動と同時に効く。予兆の間は対象の地点の地面の枠が点滅する（大火計）
		TekiYochoByo = {
			Daikakei = 2,
		},
	},

	-- 秘計の伏兵。発動者の足元に潜ませる伏兵部隊と、近づいた相手への奇襲。判定は Fukuhei.luau にある。
	-- 潜んでいられる時間の期限は無く、その戦闘で奇襲するまで潜む（#113 の PM判断 2026-10-24。前は Hikei 節の Duration.Fukuhei の
	-- 120 秒）。奇襲した味方軍の伏兵部隊は攻略の方針に入る（#113）。きっかけの敵将が近くにいる間は、先にその将を追って攻める
	-- （#113 の PM判断 2026-10-24 00:40）
	Fukuhei = {
		Heisu = 20, -- 伏兵部隊の兵数
		KishuRadius = 40, -- 相手の部隊の中心かプレイヤーがこの距離（スタッド）まで近づくと奇襲する
		-- 味方軍の伏兵部隊は、相手の上忍か首領の本人（個体が出ていれば個体の位置）がこの距離（スタッド）まで近づいても奇襲する
		-- （#113 の PM判断 2026-10-21 19:57。部隊の中心・兵数・交戦中か・攻め先は問わない。体験に合わなければこの範囲だけを変える）
		JoninKishuRadius = 40,
		KishuShiki = 15, -- 奇襲された相手の部隊の士気をずっと下げる量
		-- 味方軍の伏兵部隊が奇襲のきっかけの敵将（上忍。首領は除く）を追う間（#113 の PM判断 2026-10-24 00:40。仮の値。逃げる将を
		-- 延々追って止まる・無関係な守備に吸われるなら、この2つの離脱の条件だけを調整する）。
		-- 伏兵部隊から将の本人までがこの距離（スタッド）より離れたら追うのをやめ、攻略の方針に戻る。奇襲の距離 40 の倍。
		-- 部隊がきっかけの奇襲で隙（Atozusari*）にする率いる上忍も、奇襲したときに伏兵部隊からこの距離以内（境界を含む）の将だけ
		-- （#113 の PM判断 2026-10-27。暫定の基準で、隙の距離だけを変えるなら別の値に分ける）
		TsuigekiRadius = 80,
		-- 将に接しない（将の部隊と交戦せず、将の本人が交戦を始める距離（Kosen 節の StartDistance）の外か、距離の内でも落石の岩か
		-- 道の障壁の壁に隔てられていて（#114 の PM判断 2026-10-27 15:48）、ほかの部隊とも交戦していない）間がこの秒数続いたら、
		-- 追うのをやめる。部隊の速さ（Butai 節の Speed 12）で 180 スタッド
		TsuigekiTimeout = 15,
		-- 設置地点からこの距離（スタッド。境界を含む）の内に生きている相手（部隊の中心・下忍の個体・上忍と首領の本人・
		-- 相手のプレイヤー）がいれば、伏兵を置かない（#113 の PM判断 2026-10-24 14:51「敵の目の前では伏兵を設置できない」。敵味方共通）。
		-- 仮採用。KishuRadius・JoninKishuRadius と同じ 40 にし、置いた直後に近くの相手で奇襲する状態を防ぐ（奇襲の距離より狭めると
		-- 置いた直後の奇襲が残る）。仕込む場所がほとんど取れなければ、この距離だけを調整する
		SecchiKinshiRadius = 40,
		-- 味方軍の伏兵部隊の奇襲のきっかけの敵将（上忍と首領の本人。部隊がきっかけならその部隊を率いる上忍）の隙（#113 の PM判断
		-- 2026-10-24 本人プレイFB）。判定は Atozusari.luau。奇襲からこの秒数のあいだ攻撃せず（30 は本人の指定。追撃の
		-- TsuigekiTimeout とは別に数え、伏兵が先に減っても短くしない）、伏兵部隊から離れる向きへゆっくり後ずさる
		AtozusariTime = 30,
		-- 後ずさる速さ（スタッド/秒）と、後ずさる距離の上限（スタッド）。仮の値。上忍の歩く速さ（Stats 節の WalkSpeed 14）の
		-- 50 分の 1 ほどで、30 秒で 9 スタッドぶん進む速さを 8 で止める（ほぼ 30 秒のあいだ、体1つ半ほどの短い範囲でじりじり下がる）
		AtozusariSpeed = 0.3,
		AtozusariRange = 8,
	},

	-- 秘計の鬼神化。効果中は発動者の攻撃と防御が上がり、のけぞらない（吹き飛びと打ち上げのダウンは受ける）。
	-- 効果時間は Hikei 節の Duration.Kishinka。補正は Kishinka.luau が作る
	Kishinka = {
		Attack = 1.5, -- 攻撃の倍率
		Defense = 1.5, -- 防御の倍率。今の防御の値（10 前後）では、受けるダメージは 5% ほどしか減らない
	},

	-- 秘計の大喝。発動者から Radius 以内の相手の強化の秘計（鬼神化）を打ち消し、相手の上忍・首領・プレイヤー・部隊を動揺させる。
	-- 動揺の時間は Hikei 節の Duration.Daikatsu。対象の選び方と補正は Daikatsu.luau にある
	Daikatsu = {
		Radius = 40, -- 発動者からこの距離（スタッド）までの相手が対象
		Attack = 0.7, -- 動揺した上忍・首領・プレイヤーの攻撃の倍率
		Defense = 0.7, -- 動揺した上忍・首領・プレイヤーの防御の倍率
		Shiki = 15, -- 動揺した部隊の士気を下げる量（動揺の間だけ）
	},

	-- 秘計の全軍補給（#524）。使った人の軍の、戦場にいて倒れていない上忍・首領と、倒れていない出撃メンバーのプレイヤーの体力を、
	-- 最大体力の Rate の割合だけ戻す（上限は最大体力）。即時で効果時間は無い。計算は Zengunhokyu.luau にある
	Zengunhokyu = {
		Rate = 0.5, -- 戻す体力の、最大体力に対する割合（本人の指示 2026-12-17 で 0.3→0.5）
	},

	-- 秘計の大火計。発動者から Hikei 節の TargetRange.Daikakei 以内で一番近い大火計地域に火を放ち、
	-- 地域の中の相手の上忍・首領・プレイヤー・下忍にダメージを与え、部隊の兵数を減らす。計算は Daikakei.luau にある
	Daikakei = {
		Power = 120, -- 上忍・首領・プレイヤー・下忍の個体に与えるダメージの威力（受ける側の防御で軽減する前）
		HeisuRate = 0.5, -- 地域の中の部隊の兵数を減らす割合（端数は切り上げる）
		FireTime = 3, -- 地域に炎の仮の見た目を出しておく秒数
	},

	-- 火をつける所（#702。段の条件 HiTsuke。表は HiTsuke.luau、動かすのは HiTsukeService）。篝火は操作キャラの攻撃が 1 回当たれば
	-- 倒れ、焼ける範囲の敵を大火計と同じ計算（上の Daikakei 節の Power・HeisuRate）で 1 度だけ焼く
	HiTsuke = {
		Hankei = 3, -- 篝火の当たりの水平の半径（スタッド。篝火の脚の広がり 2.9 に合わせる）
		KogekiBairitsu = 1, -- 当たった量の倍率（量は窓口の DumpKowasemono の記録だけに使う。0 にすると倒せない）
		Honoo = 9, -- 倒れた篝火の所で燃え続ける炎の大きさ（Fire の Size）
	},

	-- 秘計の落石の岩を試合の終わり（決着・出撃し直し・ロビーへの戻り）まで残す設定（#114 の PM判断 2026-10-21 20:03 の比較を、
	-- 22:25 の PM判断で既定の入にした）。窓口の SetRakusekiEizoku で切り替えられる。切なら Hikei 節の Duration.Rakuseki の秒で
	-- 岩が消えて道が戻る。残すのは、どの区画のどの地点の岩でも（Hazusu に書いた地点のほか全部）、塞いでも区間の両端がほかの
	-- つながりでつながるときに限る（判断は Rakuseki.luau。残さない岩は今までの秒で消える）
	Rakuseki = {
		Eizoku = {
			-- 既定で残すか（本人の「落石も既定ON」。勝利や帰還の道が閉じる置き場所が見つかったら、その地点を Hazusu に書く）
			Enabled = true,
			-- 残さない落石地点（区画名から引く地点 ID。#223 の PM判断 2026-12-01「どの区画でも有効。外す所だけ書く」。前は
			-- 残してよい地点を区画ごとに書く表 Chiten で、書き忘れた新しい区画の岩は残らなかった）。書くのは、道の形では迂回
			-- できるのに、勝利や帰還の道が閉じる・閉じ込められると分かった地点だけで、理由を横に書く。一本道（試験用ステージの
			-- R1 など）と、残している岩と合わせた分断は、Rakuseki.luau が岩ごとに確かめて残さないので、ここには書かない
			Hazusu = {},
		},
		-- 落石の岩の形（#114 の PM判断 2026-10-22 朝「プレイヤーの通常ジャンプでも越せない岩の形にする」）。岩は切り立った縦の柱の上に
		-- 同じ太さの丸い頂を載せる（RakusekiService）。柱の面には足場が無いので、跳んでも岩に乗れない。岩の太さと並びの幅は変えない
		Iwa = {
			-- 切り立った面の地面からの高さ。プレイヤーのジャンプ（Jump 節の Height 7.2）と、ほかのプレイヤーの頭の上からのジャンプより
			-- 高く。10/22 の Studio で、高さ 5 の台の上から跳ぶと、13 では頂に乗って越え、14 では 4 回に 1 回越え、15 では 9 回とも
			-- 越えなかった（地面からは 13 でも越えない）。頂の上の端は、これに岩の半径（真ん中 7・左右 5）を足した高さ
			Takasa = 15,
			Shizumi = 3, -- 柱を地面の下へ沈める深さ（地面の凹凸で、岩の下に隙間を作らない）
		},
	},

	-- 秘計の爆破罠。発動者が中にいる自分の軍の拠点に仕掛け、耐久が上限の Rate を上から下へ越えた瞬間に1回だけ爆発して、
	-- 拠点の中の相手の上忍・首領・プレイヤー・下忍を吹き飛ばし、部隊の兵数を減らす。計算は Bakuhawana.luau にある
	Bakuhawana = {
		Rate = 1 / 3, -- 爆発する耐久の、耐久の上限に対する割合
		Power = 80, -- 上忍・首領・プレイヤー・下忍の個体に与えるダメージの威力（受ける側の防御で軽減する前）
		HeisuRate = 0.5, -- 拠点の中の相手の部隊の兵数を減らす割合（端数は切り上げる）
		Knockback = 60, -- 下忍の個体を吹き飛ばす強さ（技の Knockback と同じ。EnemyReaction 節で軌道にする）
		-- 爆発した瞬間の現地の演出（#116 の PM判断 2026-10-24「爆発地点を中心に現地の閃光・煙・広がる輪などの短い演出を出し、
		-- どこで炸裂したか分かるようにする」。画面を覆う長いフラッシュにせず、中心の位置が追える短い演出にする）。
		-- 拠点の中心の地面に、閃光の玉と細い縦の柱を一瞬出し、輪を拠点の範囲の端まで広げ、墨の煙を中心の周りに低く膨らませる。
		-- 見え方の計算は BakuhatsuEnshutsu.luau、描くのは BakuhatsuController。どれも仮の値
		Enshutsu = {
			SenkoTime = 0.25, -- 閃光の玉が膨らみながら消えきる秒
			SenkoOkisa = 8, -- 閃光の玉の膨らみきった直径（スタッド）
			SenkoTakasa = 3, -- 閃光の玉の中心の、地面からの高さ（スタッド）
			HashiraTime = 0.4, -- 縦の柱が伸びながら細くなって消えきる秒（離れていても中心が分かる細い光）
			HashiraTakasa = 30, -- 縦の柱の伸びきった高さ（スタッド）
			HashiraFuto = 1.5, -- 縦の柱の出し始めの太さ（スタッド）
			WaTime = 0.55, -- 輪が拠点の範囲の端まで広がりながら消えきる秒
			WaHaba = 1.6, -- 輪の幅（スタッド）
			WaHankei = 24, -- 拠点の範囲の大きさが分からないときの、輪が広がりきる半径（スタッド）
			WaUsusa = 0.1, -- 輪の出し始めの透明度
			KemuriTime = 0.9, -- 墨の煙が膨らみながら消えきる秒
			KemuriKazu = 6, -- 墨の煙の玉の数（中心の周りに等しい間で並べる）
			KemuriKyori = 8, -- 墨の煙の玉が離れきる、中心からの距離（スタッド。出し始めはその半分）
			KemuriAgari = 2, -- 墨の煙の玉が上がる高さ（スタッド）
			KemuriHajime = 3, -- 墨の煙の玉の出し始めの直径（スタッド）
			KemuriOkisa = 8, -- 墨の煙の玉の膨らみきった直径（スタッド）
			KemuriUsusa = 0.4, -- 墨の煙の出し始めの透明度
		},
	},

	-- 秘計の挑発。発動者から Radius 以内の相手の上忍（首領は除く）を、効果時間の間、発動者のもとへ誘い出す。
	-- 誘い出す時間は Hikei 節の Duration.Chohatsu。対象の選び方は Chohatsu.luau にある。
	-- 誘い出された上忍は、上忍の歩く速さ（Stats 節の WalkSpeed）で発動者へ向かい、
	-- Jittaikaken 節の HomeRadius の距離で止まる
	Chohatsu = {
		Radius = 100, -- 発動者からこの距離（スタッド）までの相手の上忍が対象（実体化圏の AppearRadius より内）
	},

	-- 秘計の判断。敵軍の上忍と首領が、考える間隔（Jittaikaken 節の Interval）ごとに秘計を使うかを決める。
	-- 判断は HikeiHandan.luau にある。鬼神化は率いる部隊が交戦中か首領の体力が減ったとき、
	-- 大喝は Daikatsu 節の Radius 以内に強化の秘計の効果中の相手がいるとき、
	-- 挑発は Chohatsu 節の Radius 以内に誘い出されていない相手の上忍がいるときに使う。
	-- 伏兵は中にいる拠点に相手が FukuheiDistance まで迫ったとき、落石は一番近い落石地点の区間が相手の軍の兵站線にあるとき、
	-- 大火計は一番近い大火計地域の中の相手が DaikakeiAite 以上のときに使う（地点と地域を選ぶ距離は Hikei 節の TargetRange）
	HikeiHandan = {
		Interval = 1, -- 上忍と首領ごとに、秘計を使うかを判断する間隔（秒）。考える間隔ごとに呼ばれるのを間引く
		UseInterval = 30, -- 敵軍のだれかが秘計を使ってから、敵軍のだれかが次の秘計を使えるまでの秒数（敵軍全体の使用間隔）
		RetryInterval = 10, -- 発動できなかった秘計を、同じ上忍か首領が試し直すまでの秒数
		ShuryoHealthRate = 0.5, -- 首領が鬼神化を使う、体力の上限に対する割合の上限（これ以下で使う）
		-- 爆破罠は、中にいる自分の軍の拠点の中心からこの距離（スタッド）以内にプレイヤーが来たら使う。
		-- 本陣（110 × 110）の隅（約 78）より遠くし、プレイヤーが拠点に入る前に仕掛ける
		BakuhawanaRadius = 100,
		-- 伏兵を使う、中にいる自分の軍の拠点に迫った相手（部隊かプレイヤー）の、拠点の中心からの距離の上限（スタッド）。
		-- 伏兵部隊が奇襲する距離（Fukuhei 節の KishuRadius）より遠くで潜ませる
		FukuheiDistance = 100,
		-- 大火計を使う、一番近い大火計地域の中の相手の数の下限（これ以上で使う）。
		-- プレイヤー・上忍・首領・部隊を1つずつ数える（上忍が率いる部隊は、上忍と部隊で2つ）
		DaikakeiAite = 3,
	},

	-- 秘計の系統と熟練度。プレイヤーは系統ごとに熟練度を持ち、覚える値に達した系統の秘計を順に覚える。
	-- 出撃前に選べるのは覚えた秘計だけ。計算は Jukurendo.luau にある。
	-- 熟練度を上げる戦い方は、武勇（Buyu）が撃破数、知略（Chiryaku）が制圧数、堅牢（Kenro）が救援数。
	-- ステージが決着したとき（勝ちも負けも）に、出撃して残っている人へ足す。試験用ステージでも足す（確認のため）。
	-- 覚える値が 0 の秘計（各系統の最初の1枚）は最初から覚えている。新規の人も持ち込みの上限まで選べる数にする。
	-- 1回のステージで上限（Max）まで上げると、2枚目は1回、3枚目は4回で覚える
	Jukurendo = {
		Keito = {
			-- 武勇。自分で戦う秘計
			Buyu = {
				Hikei = {
					{ Id = "Kishinka", Jukurendo = 0 },
					{ Id = "Daikatsu", Jukurendo = 30 },
					{ Id = "Chohatsu", Jukurendo = 100 },
				},
				Rate = 0.1, -- 撃破数1あたりの熟練度（撃破数 10 で 1）
				Max = 30, -- 1回のステージで足す熟練度の上限（撃破数 300）
			},
			-- 知略。相手の拠点と兵站線を攻める秘計
			Chiryaku = {
				Hikei = {
					{ Id = "Rakuseki", Jukurendo = 0 },
					{ Id = "Daikakei", Jukurendo = 30 },
					-- 3 枚目に足した（#524）。堅牢に 4 枚目として置くと出撃前の画面の秘計の札が全部 4 行の高さに縮むので、2 枚の知略へ
					-- （PM判断 2026-12-12。熟練度の習得は #151 で止まっていて、系統は札の列を決めるだけ）
					{ Id = "Zengunhokyu", Jukurendo = 60 },
				},
				Rate = 10, -- 制圧数1あたりの熟練度
				Max = 30, -- 1回のステージで足す熟練度の上限（制圧数 3）
			},
			-- 堅牢。味方の拠点と軍を守る秘計
			Kenro = {
				Hikei = {
					{ Id = "Fukuhei", Jukurendo = 0 },
					{ Id = "Hyoroko", Jukurendo = 30 },
					{ Id = "Bakuhawana", Jukurendo = 100 },
				},
				Rate = 1, -- 救援数1あたりの熟練度
				Max = 30, -- 1回のステージで足す熟練度の上限（救援数 30）
			},
		},
	},

	-- 台詞。イベントシーンの会話窓と、戦闘中に画面の端へ出す台詞。台詞の文は Serifu.luau にある
	Serifu = {
		-- 会話窓は全員が同じ進行で見るよう、ボタンでなく時間で送る
		CharInterval = 0.04, -- 会話窓に1文字ずつ出す間隔（秒）
		-- 見せておく時間は #184 の PM判断（1）の比較開始の仮の値（本人が短文と長文を通常の速さで読んで詰める）
		HoldTime = 2.5, -- 全部出し終えてから次の台詞へ送るまでの秒数
		HoldPerChar = 0.05, -- 長い台詞ほど長く見せるため、1文字ごとに送るまでの秒数へ足す秒数
		-- 戦闘中の台詞を1本出しておく秒数（Serifu.battleTime）。BattleKijunMoji 文字までは BattleTime、超えた1文字ごとに
		-- BattlePerChar を足し、BattleTimeMax で止める
		BattleTime = 5.5,
		BattleKijunMoji = 20,
		BattlePerChar = 0.1,
		BattleTimeMax = 8,
		-- 出し始めるときに後ろで待っている台詞が BattleIsogiMachi 本以上なら、文の長さによらず BattleIsogiTime 秒で送る
		-- （台詞が重なったときに、延ばした分だけ古い戦況が後ろへ残らないよう、今までの 4 秒の進みに戻す）。
		-- 開始の会話と物語の行（Serifu.isMonogatari）は、待ちが重なっても短くしない（#125 の PM判断 2026-11-10）
		BattleIsogiMachi = 3,
		BattleIsogiTime = 4,
		-- 延ばす前の値（2026-11-10 まで。会話窓 1.5 + 0.03/字、戦闘中は一律 4 秒）。窓口の SetSerifuJikan Mae で読み比べる
		Mae = {
			HoldTime = 1.5,
			HoldPerChar = 0.03,
			BattleTime = 4,
			BattleKijunMoji = 20,
			BattlePerChar = 0,
			BattleTimeMax = 4,
			BattleIsogiMachi = 3,
			BattleIsogiTime = 4,
		},
		BattleQueueMax = 8, -- 戦闘中の台詞の順番待ちの上限。超えたら古い台詞から捨てる（伊賀1で門前→アウン最終離脱→アトザ到着の台本の行が重なると 7 本続くので、一番古い行が落ちないよう 8。#184）
		-- 「先に出す」台詞（Serifu.isSakidashi。#365 の窮地の不覚の台詞）が順番待ちの先頭で待っている時に、出している一般の
		-- 台詞を切り上げるまでの、最短の表示秒（出してからこの秒は見せる。TaihiSerifu.kiriageOf）。仮の値で、遊んで決める
		SakiKiriageByo = 1.0,
		-- 台本の「間」（戦闘中の台詞の順番待ちに並べる、何も出さない行。台詞 ID → 枠を空けておく秒数。Serifu.maOf）。
		-- 今は無い（伊賀2 の新しい配置の開始の 2 秒の間 Iga2ShinKaishiMa は、台詞を絞った #199 で外した。仕組みは残す）
		Ma = {},
	},

	-- 決着の演出（#126 の PM判断 2026-11-05 21:24。秒は PM の仮値の範囲。通常の速さで見て詰める）
	Ketchaku = {
		SerifuSeconds = 3.5, -- 決着から勝敗の表示まで（敵軍の首領の締め台詞を読む間）
		SerifuDelay = 0.25, -- 決着から締め台詞を送るまで（クライアントが戦闘中の台詞を捨てた後に届くように）
		NoSerifuSeconds = 0.6, -- 締め台詞の無い首領のときの、決着から勝敗の表示までの間
		-- 勝敗の表示とジングルからリザルトまでの余韻（#635 の PM判断 2026-12-25。5 秒は長く、次の一戦へ進むのが遅れた）
		YoinSeconds = 3.5,
		-- 撃破の知らせ・討ち取りのカットインを待って勝敗の表示が遅れても、最低この秒は表示を見せる（待つのをここで切り上げる）
		ObiMin = 2,
		-- 勝敗の表示の前に戦闘画面のまま流す勝利の会話（#184 の PM判断 2026-11-10 の 2。仮の値。通常の速さで見て詰める）
		KaiwaMae = 0.6, -- 決着から会話の最初の台詞まで
		KaiwaAto = 0.5, -- 会話の最後の台詞を閉じてから（全員がスキップしたときは押しきってから）勝敗の表示まで
		KaiwaMax = 60, -- 会話を流す秒数の上限。過ぎたら打ち切って勝敗の表示へ進む
		-- 会話の間の戦闘 HUD（#126 の PM判断 2026-11-10 10:58）。Taihi は会話の間だけ左下の体力枠と右上の撃破数を隠す（会話窓と
		-- スキップに重なるため）。Mae は隠さない前の形。窓口の SetKetchakuKaiwa Hud で見比べる
		KaiwaHud = "Taihi",
		-- 会話の間の BGM（同じ PM判断。聞き比べる前の仮）。Sento は戦闘の曲を小さく続ける、Scene はイベントシーンの曲、Muon は無音（前の形）。
		-- 窓口の SetKetchakuKaiwa Bgm で聞き比べる。会話が終わったらどれも下げて止め、ジングルを鳴らす
		KaiwaBgm = "Sento",
		KaiwaBgmRate = 0.5, -- Sento のときの、戦闘の曲の音量（Bgm 節の Volume.Battle）に掛ける割合
		JingleVolume = 0.5, -- ジングルの音量（Sound.Volume）。聞いて合わせる前の仮の値
		JingleFade = 0.5, -- リザルトへ進むときにジングルを下げきる秒数
		TitleIn = 0.25, -- 勝敗の表示が大きな文字から収まる秒数
	},

	-- 出撃の評価「S・A・B・C」（#636。全部仮の値で、遊んで決める）。計算は Hyoka.luau。
	-- 境目の表は、1 つ届くごとに 1 点。空なら点を付けない。
	-- 2026-12-29 の本人の指示で、敵将（2 点）と傷（3 点）を中心にした。撃破は 1 点、時間は点にしない
	Hyoka = {
		Bu = { 60 }, -- 武。1 分あたりの撃破数がこの数以上
		SaishoByo = 60, -- 1 分あたりの撃破数を求める時の、かかった時間の下限（秒）。1 分に満たない決着は 1 分かかったとみなす
		ShoNinzu = 1, -- 将。自分が討ち取った敵将がこの人数以上で 1 点
		ShoWariai = 0.5, -- 将。戦場に出た敵将の、この割合以上で 2 点
		Soku = {}, -- 速。かかった時間 ÷ 制限時間がこの割合以下。今は点にしない
		Kizu = { 5, 3, 1 }, -- 傷。受けた傷の合計 ÷ 体力の最大がこの数以下
		S = 6, -- 合計がこの点以上で S。満点（将 2・傷 3・武 1）だけに付ける（2026-12-29 の本人の指示）。上の表の点を増減したら合わせる
		A = 3, -- 合計がこの点以上で A
		B = 2, -- 合計がこの点以上で B。届かなければ C
		-- ステージごとの上書き（ステージ ID → 上の値のうち替えるもの）。今は無い
		Stage = {},
	},

	-- 結果の画面（#636 の PM判断 2026-12-25。全部仮の値で、遊んで決める）。並びと時刻は KekkaNarabi.luau、描くのは
	-- クライアントの KekkaGamen.luau
	Kekka = {
		-- 順に出す秒。始めから終わりまで 2.4 秒以内（出すものがいちばん多い、将と印と絵札のある勝利で 2.4）
		Jikan = {
			Maku = 0.2, -- 墨の幕が掛かりきるまで
			Midashi = 0.2, -- 勝敗の見出しが縮んで収まるまで
			Kazoe = 0.8, -- 撃破数を 0 から数え上げる間。0 体の時は数えず、Aida だけ置く
			Aida = 0.3, -- 敵将・時間と傷・評価の印・絵札を、続けて出す間隔
			Deru = 0.15, -- 項目・絵札・ボタンが 1 つ収まるまで。ボタンは絵札のこの秒の後に出す
			Hanko = 0.12, -- 評価の印が捺されるまで
			Hikari = 0.25, -- 数え終わりと印の、光・飛沫・揺れが引くまで
		},
		MidashiBai = 1.3, -- 出た時の倍率（1 倍へ縮んで収まる）。勝敗の見出し
		KazuBai = 1.12, -- 数え終わった時に弾む撃破数
		KomokuBai = 1.2, -- 敵将・時間・傷と、撃破の組
		HankoBai = 1.8, -- 評価の印
		Yure = 6, -- 印が捺された時に、左の列が揺れる幅（組む大きさのピクセル）
		RetsuBai = 1.35, -- 出すものが少なくて縦が空く時に、左の列を拡大する上限
		FudaSaisho = 0.6, -- 左の列を拡大する時に、絵札をこの割合（下の Fuda.Haba に対して）より細くしない
		-- 寸法（組む大きさのピクセル。基準は SentakuMaki の PC 1366×710 と TAB 740×360）。Midashi などは字の大きさ、
		-- …Takasa はその行の高さ、…Shita は次の段までの間、Gekiha は右上の撃破数の枠（GekihaEnshutsu.wakuOf）に掛ける倍率
		Pc = {
			Hidari = 56, -- 左の余白
			Joge = 40, -- 上下の余白の下限
			Men = 600, -- 右の、人物の面の幅
			MenAida = 24, -- 左の列と人物の面の間
			Midashi = 96,
			MidashiTakasa = 104,
			Riyu = 24,
			RiyuTakasa = 32,
			RiyuShita = 10,
			Gekiha = 1.6,
			GekihaShita = 20,
			Na = 22, -- 敵将・時間・傷の名前
			NaTakasa = 26,
			Kazu = 48, -- 敵将・時間・傷の数
			KazuTakasa = 50,
			KazuShita = 28,
			Hanko = 168, -- 評価の印の一辺
			Gyo = { Haba = 340, Takasa = 42, Aida = 6, Na = 20, Kazu = 28 }, -- 仲間の行
			Fuda = { Haba = 228, Aida = 16, Dai = 20, DaiTakasa = 28, Ban = 36, Na = 20 }, -- 開放した戦の絵札（Dai は上の見出し、Ban は番号）
			Tachie = 660, -- 立ち絵の一辺（基準の高さの時。画面が高いほど TachieMax まで大きくする）
			TachieMax = 700,
			Botan = { Haba = 280, Takasa = 64, Migi = 40, Shita = 26, Ji = 26 }, -- ロビーへ戻る（出撃前の画面の決定と同じ場所）
			Machi = 20, -- リーダー以外の待ちの文
		},
		Tab = {
			Hidari = 16,
			Joge = 16,
			Men = 268,
			MenAida = 12,
			Midashi = 46,
			MidashiTakasa = 50,
			Riyu = 14,
			RiyuTakasa = 18,
			RiyuShita = 4,
			Gekiha = 0.8,
			GekihaShita = 8,
			Na = 13,
			NaTakasa = 16,
			Kazu = 28,
			KazuTakasa = 29,
			KazuShita = 10,
			Hanko = 92,
			Gyo = { Haba = 200, Takasa = 28, Aida = 4, Na = 13, Kazu = 18 },
			Fuda = { Haba = 150, Aida = 10, Dai = 13, DaiTakasa = 18, Ban = 24, Na = 13 },
			Tachie = 300,
			TachieMax = 330,
			Botan = { Haba = 164, Takasa = 50, Migi = 10, Shita = 12, Ji = 19 },
			Machi = 14,
		},
	},

	-- 出撃した直後の開始の会話（#87 の PM判断 2026-11-10。伊賀1の通常出撃は戦闘画面で流す）
	Kaishi = {
		-- 開始の会話の流し方の、全体の既定。Scene は開始のイベントシーン（専用のカメラ・操作不可・スキップ可）で流し、戦闘の画面に
		-- なってから出撃しているキャラクターが一言言う。Sento はイベントシーンを流さずにすぐ戦闘を始め、同じ行を戦闘中の台詞で
		-- 1本ずつ流す（KaishiKaiwa.luau）。窓口の SetKaishiKaiwa の上書きは、どの既定よりも先に使う
		KaiwaKata = "Scene",
		-- ステージごとの既定（ステージ ID → 型）。ここに無いステージは KaiwaKata。伊賀第1ステージは本人の指定で Sento
		StageKata = { Iga1 = "Sento" },
		-- Sento で、2本目からの行を、前の行を出しきる時刻よりどれだけ早く送るか（秒）。届くのが遅れても、前の行を出しきった
		-- 枠が一瞬消えてから次の行が出ることがないよう、クライアントの順番待ちに先に並べる（出る時刻は変わらない）
		SentoSakiokuri = 0.3,
		-- 伊賀第1ステージの開始で、アウンの進軍の号令（S04）を出しきってから、ハヤテの S05 を出すまで空ける秒数（本人の原稿の
		-- 「(2s ウェイト)」。#184 の PM判断 2026-11-12 17:51）。開始のイベントシーンの Wait と、戦闘の画面で流す Sento の計画の両方が読む
		Iga1ShingunMachi = 2,
	},

	-- 目標の指示（#184 の PM判断 2026-11-11。「アウンを撃破せよ！」「アトザを撃破せよ！」。表と判断は Mokuhyo.luau）。
	-- ミニマップの対象の印（将の丸・拠点の四角）に重ねる丸い強調の値。仮の値で、通常の速さで見て詰める。出しておく秒数は
	-- 持たない（対象の目標が済むまで出し続ける。本人の依頼 2026-12-01、#234。前は MaruTime = 6 秒で消していた）
	Mokuhyo = {
		-- 段の指示・「取り返せ！」の合図の目標の音を、前に鳴らしてからこの秒の内は鳴らし直さない（#314。段の頭に指示と合図が
		-- 続けて届いた時に 1 回）
		OtoKasaneByo = 1.5,
		MaruShuki = 1.2, -- 輪が1回広がって消えるまでの秒数（対象の目標が済むまでくり返す）
		MaruBairitsu = { 1, 3.4 }, -- 輪の大きさ（将の丸に対する倍率。広がり始めと終わり）
		MaruFutosa = 2, -- 輪の線の太さ（ピクセル）
		-- 目標の文（知らせの並びの「〜せよ！」）を見せておく秒数（#201 の本人の依頼 2026-11-27「出っ放しで見づらい」。仮の値）。
		-- 段の無いステージの一時の文は出してからこの秒数で消し、段のあるステージの残す枠は、実際に見えていた秒の合計が
		-- この秒数に達したら消す（Dankai.bunNokoriOf）。段が替わった時と今の段の指示が届いた時に、またこの秒数だけ見せる
		BunByo = 5,
		-- 今の目標の対象（拠点・将・脱出地点）を戦場で示す光（#201 の本人の依頼 2026-11-27。済むまで光らせ続ける。
		-- 対象は Mokuhyo.hikariTaishoOf、描くのは MokuhyoHikariController）。見た目だけの仮の値で、通常の速さで見て詰める
		Hikari = {
			Kankaku = 0.15, -- 対象の一覧と、個体の出ていない将の位置を調べ直す間隔（秒）
			-- 拠点の光の柱（地面から上へ。上へ行くほど薄れる）の高さと太さ（スタッド）
			Takasa = 260,
			Futosa = 6,
			-- 将の光の柱。将の位置（体の中心）から ShoUe スタッド上（頭と名札の上）を下の端にして、上へ伸ばす（体を隠さない）
			ShoTakasa = 180,
			ShoFutosa = 2.4,
			ShoUe = 8,
			-- 個体の出ていない将（遠くにいる）の、地面から体の中心までの高さ（スタッド）
			ShoKoshi = 3,
			-- 柱の下の端と上の端の透明度（最初は 0.3 と 1。伊賀1 の明るい空の前で、110 スタッド先の柱がほとんど見えなかった。
			-- 2026-11-28 の Studio）
			Toumei = 0.12,
			ToumeiUe = 0.8,
			Hakko = 0.35, -- 柱の発光の強さ（Beam の LightEmission。1 は加算だけになり、明るい空の前で見えにくい。最初は 0.6）
			-- 拠点の地面の円の半径・厚み・地面から浮かせる高さ（スタッド）
			EnHankei = 14,
			EnAtsumi = 0.2,
			EnUki = 0.15,
			EnToumei = { 0.5, 0.82 }, -- 円の透明度（明滅の濃い時と薄い時）
			MeimetsuShuki = 2.4, -- 円が 1 回明滅する秒数
			-- カメラか自分の体が、光の軸から水平に ChikaKyori スタッド以内なら ChikaToumei まで薄くする（戦闘の邪魔にしない）。
			-- そこから ChikaHaba スタッド離れる間に元の濃さへ戻す
			ChikaKyori = 40,
			ChikaHaba = 30,
			-- 1 で、近くでは見えなくする（0.9 だと、拠点の中でカメラの前に薄い板が立って見えた。2026-11-28 の Studio）
			ChikaToumei = 1,
			-- 遠くの柱を太くする割合（カメラからの水平の距離 1 スタッドあたりの太さ。0.04 で、画面の高さ 700px なら約 20px）と、
			-- 太さの上限（スタッド）。元の太さより細くはしない（Mokuhyo.hikariFutosaOf）
			EnkeiFutosa = 0.04,
			FutosaMax = 64, -- 最初は 40（ToiFutosa を掛けた太さが 1000 スタッド先まで伸びるように上げた。2026-11-28）
			-- 遠くの柱だけを太く・高くする（#201 の PM判断 2026-11-28 13:20「読めなければ遠い時の太さ・高さだけ上げる」。
			-- 伊賀2 の出撃直後の立ち位置から 440 スタッド先の柱は、下の濃い所が門と建物に隠れ、上の薄い所しか見えなかった）。
			-- カメラからの水平の距離が ToiKara までは今までどおり（170・110 の見え方は変えない）、ToiMade から先は太さを
			-- ToiFutosa 倍・高さを ToiTakasa 倍にし、その間はなめらかにつなぐ（Mokuhyo.hikariToiOf）。高くすると上へ薄れる
			-- 幅も伸びて、建物の上に出ている所が濃くなる。色と透明度の値は変えない。仮の値
			ToiKara = 200,
			ToiMade = 440,
			ToiFutosa = 1.5,
			ToiTakasa = 2.5,
			-- 対象の将がとどまっている拠点にも、拠点の柱と円を出す（#201 の PM判断 2026-11-28 13:20。Mokuhyo.hikariShoKyotenOf）。
			-- とどまっている拠点の範囲は、拠点の範囲の縁から ShoKyotenHirosa スタッド外まで。拠点を攻める将の部隊は、守備と
			-- 交戦を始めても範囲の中へ進む（#644）が、着くまでと、範囲の外の部隊と戦う間は縁の外にいる。重なる所は、将と違う軍の拠点を先に選ぶ
			ShoKyotenHirosa = 30,
			-- 将が同じ拠点の広げた範囲の中に、進軍の途中でなく ShoKyotenByo 秒続けていたら出す（通り抜ける拠点と、出撃の直後に
			-- 動き出す前の拠点を光らせない。Hoshin 節の Interval の 2 秒より長くする）。出した後は、将が広げた範囲のさらに
			-- ShoKyotenYoyu スタッド外へ出るまで出し続ける（縁の上を行き来する将で明滅させない）。仮の値
			ShoKyotenByo = 3,
			ShoKyotenYoyu = 8,
		},
	},

	-- 段階の目標（#159。伊賀2「伊賀の城 炎上」の襲来 → 救出 → 脱出。表と判断は Dankai.luau）。灰箱の仮の値
	Dankai = {
		Interval = 0.5, -- 到達の段を調べる間隔（秒）
		-- 到達の段で、拠点の中心からこの距離（スタッド）以内に出撃メンバーの誰かがいたら済む。通常拠点の内寸（80 × 80）に
		-- 収まり、拠点の縁を通っただけでは済まない
		TotatsuHankei = 30,
		-- 残す目標の枠ともう 1 段が入らないタッチの配置で、段が進んでからこの秒数までは、会話の枠が説明している相手の軍の
		-- 上忍の一時退避の知らせを出さず、新しい目標を先に見せる（#159 の PM判断 2026-11-19 09:45。Dankai.taihiYuzuruOf）。
		-- 退避の知らせが出ている秒（4.4）より長く、退避の台詞 1 本を読む間。遊んで決めた値でない
		TaihiYuzuriByo = 6,
		-- 目標を残して出しているタッチの配置で、相手の軍の上忍の一時退避の知らせを出すのを待つ秒。段の進み（Attribute）が
		-- 知らせの次のコマに届くことがあるので、ゆずるかを決めてから出す（2026-11-19 の Studio で 1 コマ後。遊んで決めた値でない）
		TaihiMachiByo = 0.2,
		-- 段が済んだときの効果 ShikiAgeru（Dankai.luau）で、効果の軍の軍全体の士気に足す量（ステージ ID → 段 ID ごと。相手の軍は
		-- 下げない。同じ段 ID でも、ステージごとに別の量を置ける）。
		-- 伊賀2 の十一の砦で岩爺 3 人が出た時（段 Wana が済んだ時）に、敵軍の士気を 50 → 80 へ（#202 の本人の依頼 2026-11-27
		-- 「ガンジーが3体出たときは敵の士気が大きく上がって」）。仮の値
		-- 伊賀3 の 2 段の奇襲（於兎・宇迦）を返り討ちにして段が済んだ時に、味方軍の士気を +8（#248 の本文。仮の値）
		ShikiAge = { Iga2Shin = { Wana = 30 }, Iga3 = { Kishu = 8 } },
		-- 段の効果が名前で引く量（ステージ ID → 量の名前 → 値。#405。効果の欄 ryo・komenaoshi・nerai。引くのは Dankai.ryoOf）。
		-- 士気の量・兵数の損害の割合・飛び道具の倍率を、表（Dankai.luau）に数値で書かずにここへ置く。伊賀4 の行は下の
		-- 「伊賀4」のまとまりで足す
		Ryo = {},
		-- 段の効果で同じ拠点へ続けて出す部隊（Haichi.luau の machi）を、中心から東西へずらす幅（スタッド。#159 の
		-- PM判断 2026-11-20。五の砦と七の砦に 3 隊ずつ出るので、将が 1 点に重ならないように）。遊んで決めた値でない
		ShutsugenZure = 14,
		-- 制限時間のある段（段の欄 seigenByo。#473）で目標の行の右に出す残りの秒を、残りがこの秒数以下になったら
		-- SeigenKikenIro（R・G・B。暗い地の上で読める薄い赤。左下の危険の体力の数と同じ）にする（#473 の PM判断
		-- 2026-12-11 21:20「残り 30 秒で色を変える」）
		SeigenKiken = 30,
		SeigenKikenIro = { 255, 156, 140 },
	},

	-- 攻城兵器（#244 の PM判断 2026-12-03 17:10。伊賀3 の 3 段の投石機・衝車・火矢台。どこに何を出すか・働きは Heiki.luau の表、
	-- 動かすのは HeikiService）。どれも仮の値で、遊んで決める
	Heiki = {
		Interval = 1, -- 兵器を進める間隔（秒。ダメージと残り秒をこの間隔で数える）
		MamoruByo = 60, -- 出てからこの秒数だけ耐久が残れば働く（本文「約 60 秒守り切ると働く」）
		DashiNaoshiByo = 60, -- 壊されてから、同じ場所へ出し直すまでの秒（本文「約 60 秒後に出し直して守り直す」）
		-- 兵器を出し直した時に、壊しに来る隊を出し直す兵数の倍率（配置の兵数に、壊された回数だけ重ねて掛ける。1 回目 0.6、
		-- 2 回目 0.36。#267 の PM判断 2026-12-04 09:15。仮の値）
		DashiNaoshiTaiRate = 0.6,
		-- 出た時の耐久。前の 1000 の 3/4（#322 の本人の依頼 2026-12-05「兵器のHPもあと3/4ぐらいにして壊されやすく」）。
		-- 危ないの札（KikiRate）は割合なので 375 で出る
		MaxTaikyu = 750,
		-- 壊せる物を攻撃の的にする（#564。Kowasemono.luau・KowasemonoService。兵器・灯と罠の置物 #565 で同じ値。仮の値で、遊んで
		-- 決める）。耐久は、狙われて攻撃が当たった時だけ減る（親 #559）。近くに立つだけ・時間では減らない。
		-- - 遠く（壊しに来る隊の下忍の個体が出ていない）: 物から KogekiKyori 以内の壊しに来る隊が、押す力のうち物へ向いた分で減らす
		--   （毎秒 = 押す力 × Kosen 節の LossRate × Genin 節の MaxHealth × OshiBairitsu × 物へ向ける割合。割合は交戦の相手の部隊・
		--   単騎の将・物の数で等しく分ける。遠くの交戦の損害の倍率（Enkei 節）は掛けない）
		-- - 近く（個体が出ている）: 個体が物へ斬りかかり（同時に DojiKiru 体まで）、当たった時だけ 1 撃ぶん減る。1 撃 = 隊の毎秒の
		--   威力 × 平均の攻撃の間（Zensen 節）÷ DojiKiru（全部当たると遠くと同じ毎秒）。斬れていない間は減らない
		-- - 鉄砲の隊: 1 隊の 1 斉射で 1 回まで TeppoIryoku（兵が TeppoKijunHeisu を下回れば残りの兵に比例して落とす）
		-- 前の「30 以内の隊の兵数 × DamagePerHei 0.15 × 秒」と「護衛と交戦中は 0.5 倍（GoeiChuBairitsu）」は #564 で消した。
		-- 机上（士気の差 0）: 伊賀3 兵 200 で約 31 秒、伊賀4 の影分身 32 人で約 100 秒、鉄砲 40 人で 1 斉射 30
		KogekiKyori = 30,
		OshiBairitsu = 0.6,
		DojiKiru = 4,
		TeppoIryoku = 30,
		TeppoKijunHeisu = 40,
		-- 耐久が上限のこの割合以下になったら、出るたびに 1 回だけ「<名前>が危ない！ 救援を」の札を出す
		KikiRate = 0.5,
		-- 守っている間に撃ち続ける兵器（#345。兵器の表の行の欄 utsu。投石機と火矢台）の着弾で、吹き飛ぶ当たり（欄 futtobi）の
		-- 敵の下忍の個体を、着弾の中心から吹き飛ばす強さ（爆破罠の Knockback 45 より弱く。仮の値）。撃つ間隔・着弾の場所・
		-- 当たりの半径・1 発で倒す数は行の欄、飛ぶ秒は OkimonoMitame 節
		UtsuKnockback = 30,
		-- 撃ち続ける兵器の着く所を、撃つたびに敵へ寄せる（#345 の PM判断 2026-12-06。Heiki.yoseOf。仮の値）: 兵器から
		-- UtsuYoseMin 以上・UtsuTodoku 以内（行の欄 todoku で兵器ごとに替えられる）にいる敵の下忍の個体のうち、いちばん
		-- 固まっている所へ落とす。いなければ行の場所。前は行の決まった 1 点で、60 秒で火矢台 15 回 0 体・投石機 10 発 4 体
		-- だった（下忍の個体は操作キャラの近くにしか出ず、壊しに来る隊は兵器のそば 12 にいる）
		UtsuYoseMin = 10,
		UtsuTodoku = 45,
		ShikiMamotta = 15, -- 守り切って働いた時に、味方軍の軍全体の士気に足す量（相手の軍は下げない）
		ShikiKowasareta = 25, -- 壊された時に、敵軍の軍全体の士気に足す量（相手の軍は下げない）
		-- 櫓（Heiki.luau の櫓の表。#245）を 1 つ崩した時に、敵軍の軍全体の士気を下げる量（本人の確定「櫓を 1 つ崩す 敵 −8」）。
		-- 下がる側の軍の倍率（Shiki 節の SageBairitsu。敵軍 0.5）が掛かるので、実際には 1 つにつき 4 下がる
		YaguraShikiSage = 8,
		-- 働き ShikiSageru（Heiki.luau）で、働きの軍の軍全体の士気を下げる量（ステージ ID → 兵器 ID ごと）。下がる側の軍の倍率
		-- （Shiki 節の SageBairitsu。敵軍 0.5）が掛かるので、伊賀3 の火矢台は敵軍の士気を実際には 10 下げる
		HatarakiShikiSage = { Iga3 = { Hiyadai = 20 } },
		-- 値の組（#405。組の名前 → 上書きする値。兵器の表の行の欄 kumi と、段の効果 HeikiKae が引く。Heiki.paramsOf）。
		-- 書いた値だけ、この節の同じ名前の値の代わりに使う。伊賀4 の祭壇の灯の組は下の「伊賀4」のまとまりで足す
		Kumi = {},
	},

	-- 置物の見た目の動き（#303。攻城兵器の模型の、守っている間の小さな動きと、働いた時の一度きりの動き。見た目の種類
	-- （Heiki.luau の欄 mitame）ごと。形と節は OkimonoMitame.luau、描くのは OkimonoEgakuController。見た目だけで、判定は無い）
	-- - KamaeHaba: 守っている間の節の振れ幅の倍率（1 で形の表の幅。0 で止める）。KamaeShuki: その周期（秒）
	-- - IchidoByo: 働いた時の一度きりの節の動き（丸太が打つ・腕が振れる）の長さ（秒）
	-- - 飛ぶ物（石・火矢・矢）: TobuHajime は一度きりの動きの始めから最初の 1 つが出るまでの秒、TobuKankaku は 1 つごとの
	--   遅れ、TobuByo は飛ぶ秒、TobuTakasa は弧の高さ（スタッド）。飛ぶ物の無い種類は 0
	-- - Okure: 状態の変わり目を見てから、見た目を替えて一度きりの動きを始めるまでの秒
	-- - 門の前まで進んで打つ種類（#312。形の表の欄 susumu。今は衝車）: SusumuHayasa は進む速さ（スタッド/秒。進む秒 = 門の前の
	--   止まる所までの距離 ÷ この値。0 は進まない）、YoseByo は打ち終えてから門の脇へ寄せる秒。門が開くのは最後の一打の時で、
	--   サーバー（HeikiService）が同じ計算（OkimonoMitame.susumuJikokuOf）の秒だけ待ってから門を開ける
	-- - 飛ぶ物の見やすさ（#345 の PM判断 2026-12-05 20:20「飛ぶ石は小さい黒い点で、帯の上では読みにくい。石を大きくし、尾を
	--   付ける」）: TobuOkisa は形の表の大きさに掛ける倍率、TobuO は後ろに引く尾（Trail）の長さ（秒。0 は付けない）。働いた時の
	--   一度きりの飛ぶ物にも、守っている間に撃ち続ける飛ぶ物にも掛かる
	-- - 守っている間に撃ち続ける種類（#345。形の表の欄 utsu。投石機と火矢台。撃つ間隔と着弾の場所は兵器の表 Heiki.luau の
	--   行の欄 utsu）: UtsuMae は放す時の何秒前から節の撃つ動き（腕を振る）を始めるか、UtsuTobuByo は放してから着くまでの秒
	--   （サーバーの HeikiService も、この秒で着弾の当たりを出す）、UtsuTakasa は弧の高さ。撃ち続けない種類は 0
	-- - MukiByo: 守っている間は撃ち続ける先を向き、働いた時に、狙う先（Muki）へこの秒で向きを変えてから一度きりの動きを
	--   始める（0 は向きを変えない）
	OkimonoMitame = {
		-- 衝車: 働いたら門の前まで進み（大手門まで 44 スタッドを 4.9 秒、二の丸門まで 27 スタッドを 3 秒）、丸太を引いて打つのを
		-- 3 回（IchidoByo の 0.27・0.52・0.77。最後の一打は止まってから 2.31 秒）、3 秒で門の脇へ寄せる
		Shosha = {
			KamaeHaba = 1,
			KamaeShuki = 2.6,
			IchidoByo = 3,
			TobuHajime = 0,
			TobuKankaku = 0,
			TobuByo = 0,
			TobuTakasa = 0,
			Okure = 0,
			SusumuHayasa = 9,
			YoseByo = 3,
			TobuOkisa = 1,
			TobuO = 0,
			UtsuMae = 0,
			UtsuTobuByo = 0,
			UtsuTakasa = 0,
			MukiByo = 0,
		},
		-- 投石機: 腕が振れて 0.3 秒で石を放し、石は 2.6 秒で櫓へ着く（搦手門の櫓まで約 64・大手門の櫓まで約 207 スタッド）。
		-- 守っている間（#345）は、門の前（撃ち続ける先。約 32 スタッド）を向いて 6 秒ごとに石を投げ（腕を振り始めて 0.3 秒で
		-- 放し、2 秒で着く。弧の高さ 10）、働いた時に 0.8 秒で櫓のほうへ向きを変えてから最後の石を放す。石は形の表の 1.7 倍
		-- （直径約 4）にして、土の色の尾を 0.45 秒ぶん引く
		-- 弧の高さ（2 点を結ぶ線から上へ）は、弧の頂点が櫓門の屋根の棟（44.7）を越えない高さ（#311 の PM判断 2026-12-05 17:15
		-- 「石の弧の頂点は門の屋根の高さまで」。出る所 18・着く所 33.6 で、頂点は 43.7。前は 70 で、通常のカメラの画の上へ出た）
		Tosekiki = {
			KamaeHaba = 1,
			KamaeShuki = 3.4,
			IchidoByo = 3,
			TobuHajime = 0.3,
			TobuKankaku = 0,
			TobuByo = 2.6,
			TobuTakasa = 17,
			Okure = 0,
			SusumuHayasa = 0,
			YoseByo = 0,
			TobuOkisa = 1.7,
			TobuO = 0.45,
			UtsuMae = 0.3,
			UtsuTobuByo = 2,
			UtsuTakasa = 10,
			MukiByo = 0.8,
		},
		-- 火矢台: 火矢 10 本を 0.06 秒おきに放つ。守っている間（#345）は、4 秒ごとに火矢の束（6 本）を放ち、1.4 秒で着く
		-- （弧の高さ 14）。火の色の短い尾を引く
		Hiyadai = {
			KamaeHaba = 1,
			KamaeShuki = 2.2,
			IchidoByo = 1.2,
			TobuHajime = 0.2,
			TobuKankaku = 0.06,
			TobuByo = 1.8,
			TobuTakasa = 28,
			Okure = 0,
			SusumuHayasa = 0,
			YoseByo = 0,
			TobuOkisa = 1,
			TobuO = 0.2,
			UtsuMae = 0.2,
			UtsuTobuByo = 1.4,
			UtsuTakasa = 14,
			MukiByo = 0,
		},
		-- 井楼: 上の兵が矢 8 本を 0.12 秒おきに射る
		Seiro = {
			KamaeHaba = 1,
			KamaeShuki = 1.5,
			IchidoByo = 2,
			TobuHajime = 0.1,
			TobuKankaku = 0.12,
			TobuByo = 1,
			TobuTakasa = 6,
			Okure = 0,
			SusumuHayasa = 0,
			YoseByo = 0,
			TobuOkisa = 1,
			TobuO = 0,
			UtsuMae = 0,
			UtsuTobuByo = 0,
			UtsuTakasa = 0,
			MukiByo = 0,
		},
		-- 櫓（#304）: 崩れる変わり目を見てから、投石機の石が着く（向きを変える MukiByo 0.8 + TobuHajime 0.3 + TobuByo 2.6。
		-- #345 で向きを変える秒を足した。検査 OkimonoMitame.spec.luau が、投石機の値の和と同じことを確かめる）まで立った姿で
		-- 待ち、土煙を 1.2 秒の間に 3 回出す
		Sumiyagura = {
			KamaeHaba = 0,
			KamaeShuki = 1,
			IchidoByo = 1.2,
			TobuHajime = 0,
			TobuKankaku = 0,
			TobuByo = 0,
			TobuTakasa = 0,
			Okure = 3.7,
			SusumuHayasa = 0,
			YoseByo = 0,
			TobuOkisa = 1,
			TobuO = 0,
			UtsuMae = 0,
			UtsuTobuByo = 0,
			UtsuTakasa = 0,
			MukiByo = 0,
		},
		-- 壁の上の櫓（#311。伊賀3 の櫓の表が使う形）: 待つ秒と土煙は Sumiyagura と同じ
		Kabeyagura = {
			KamaeHaba = 0,
			KamaeShuki = 1,
			IchidoByo = 1.2,
			TobuHajime = 0,
			TobuKankaku = 0,
			TobuByo = 0,
			TobuTakasa = 0,
			Okure = 3.7,
			SusumuHayasa = 0,
			YoseByo = 0,
			TobuOkisa = 1,
			TobuO = 0,
			UtsuMae = 0,
			UtsuTobuByo = 0,
			UtsuTakasa = 0,
			MukiByo = 0,
		},
	},

	-- 倒せない強敵（#249 の PM判断 2026-12-04 09:25。伊賀3 の 4 段の「狐白でない者」。誰が強敵か・足止めする部隊は
	-- Dankai.luau の段の表の kyoteki、動かすのは KyotekiService）。どれも仮の値で、遊んで決める
	Kyoteki = {
		-- 現れてから去るまでの秒。この間は無敵（体力の帯が減らない）。#364 の本人の依頼 2026-12-06「3分ぐらい滞在して
		-- くれない？」で 60 → 180（前は #249 の本文「約 60 秒で去る」）。無敵は Byo + MutekiYoyu で 190 秒
		Byo = 180,
		ShikiSage = 10, -- 現れた時に、味方軍の軍全体の士気を下げる量（本人の確定「狐白でない者が現れる 味方 −10」）
		OiKankaku = 3, -- 足止めする部隊の行き先（強敵の今の位置）を見直す間隔（秒）
		-- 秒で去る強敵の無敵（強敵の理由。Kyoteki.mutekiByoOf）に足す余り（秒。去る見直しが遅れても、去る前に無敵が切れない。
		-- #310 で Kyoteki.luau の MUTEKI_YOYU から移した。値は同じ）
		MutekiYoyu = 10,
	},

	-- 首領との一騎打ち（#654 の本人の依頼 2026-12-26。Ikkiuchi.luau・IkkiuchiService）。どれも仮の値で、遊んで決める
	Ikkiuchi = {
		Interval = 0.5, -- 首領の体力を進める間隔（秒）
		-- 将どうしの式（Kosen.joninDamage）に掛ける倍率。甲賀1 の狐白と咲耶（1350）は、士気が同じなら 1 秒に約 4.8 減り、開始から
		-- 約 140 秒で半分（苦戦の台詞）、約 195 秒で下限に着く
		Bai = 0.66,
		ShitaRate = 0.3, -- 見ていない所の戦いと、門が閉じている間の、体力の下限（上限に対する割合）
	},

	-- 渡し船と、戦場を離れる・船に乗る将（#668。Fune.luau・FuneService）。どれも仮の値で、遊んで決める
	Fune = {
		Kankaku = 0.1, -- 将の様子を見る間隔（秒）
		Nagasa = 36, -- 船の長さ
		Haba = 12, -- 船の幅
		KishiSuki = 6, -- 川の見えない壁から船べりまで（甲賀2 の水際は、見えない壁から約 5 内側）
		MizuSagari = 2.5, -- 川の水の板が見つからない時の、岸の地面から水面までの深さ
		Kuru = 90, -- 来る船が見え始める所から着く所まで
		MatsuByo = 0.5, -- 船と将を出してから動き出すまで（将の体は出してから 0.3〜0.4 秒描かれない）
		TsukuByo = 5, -- 動き出してから着くまで
		HashiriByo = 8, -- 離れる将が走る秒の上限（着けなくても、その場で消える）
		NoruByo = 12, -- 乗る将が岸へ走る秒の上限（着けなくても、船の上へ移る）
		TsuitaKyori = 10, -- 目指す点に着いたとみなす距離
	},

	-- 窮地（#339 の本人の依頼 2026-12-05「罠が発動 -> 味方将を救え -> 救えないと士気が下がる」。表は Kyuchi.luau、動かすのは
	-- KyuchiService）。制限時間は無く、囲まれた将が伏兵に倒されるかどうかで決まる（本人 2026-12-05 12:03）。どれも仮の値で、
	-- 遊んで決める。伏兵の兵数は Butai 節の Heisu の伏兵の頭の部隊の行
	Kyuchi = {
		Interval = 0.5, -- 見回る間隔（秒）
		YochoByo = 1, -- 予兆（土煙と音）から伏兵が出るまでの秒（本文「出る 1 秒前」）
		-- 囲まれる将が不覚の台詞（Kyuchi.luau の FUKAKU）を言った時に、予兆から知らせ「囲まれた！」と目標「{名前}を救え！」を
		-- 出すまでの秒（#365。予兆の YochoByo を含む。囲み・体力の減り・交戦は今までどおり YochoByo 秒後に始まり、見せ方だけ
		-- 遅らせる。台詞を言わない将は囲んだらすぐ出す）。戦闘の台詞は 1 本 5.5 秒出るので、台詞の途中で「救え」が並ぶ。仮の値で、
		-- 遊んで決める（短ければ 3、もたつくなら 2）
		SukueMaByo = 2.5,
		-- 倒れたら負けになる味方の将と首領の「<名前>が危ない！ 救援を」（#675）を、同じ人について続けて出さない秒
		KikenKankaku = 40,
		YochoKazu = 4, -- 予兆を出す点の数（囲まれる将の周りに等しい角度で並べる）
		YochoHankei = 9, -- 予兆を出す点の、将からの距離（スタッド。下忍の広がり GeninKotai 節の Spread 10 の内）
		KashiraZure = 7, -- 伏兵の頭の部隊を出す場所の、将からの距離（スタッド。将から見て地域の中心の側）
		-- 伏兵の場所に出る罠の主（行の欄 nushiSoba。#500）の部隊を出す場所の、最初に囲まれる将からの距離（スタッド。将から見て
		-- 地域の中心の側。伏兵の頭の KashiraZure より先で、交戦を始める距離 Kosen 節の StartDistance 30 の内）。仮の値
		NushiZure = 18,
		DojiJogen = 3, -- 同時に窮地にできる将の数（本文「3 人まで」。予兆の間の将も数える）
		-- 行の欄 kasanenai（ほかの窮地と重ねない）を書いた罠が、同じ段のほかの窮地が済んでから発動するまでに空ける秒
		-- （#339 の PM判断 2026-12-05 17:15「2 段は救えを 1 つずつ見せて覚える所」。仮の値）
		KasanenaiByo = 10,
		-- 囲んでいる間の、伏兵の個体の輪（#356。囲む部隊に付ける並び方の欄と枠の優先の欄の値。KotaiNarabi.luau・GeninKotai.luau の
		-- 「先に出す数」）。囲まれた将を中心に、半径 WaHankei の円の上へ WaKazu 体を等しい角度で並べ、その数までは伏兵の個体を
		-- 先に出す。隣どうしの体の中心の間は 4.45（下忍の体の幅 = 腕まで 4 に、すき間 0.45。重なりをよける下限 Kasanari 節の
		-- MinZure 0.3 より広く、一周がつながって見える）。半径は、予兆の点（YochoHankei 9）と下忍の広がり（GeninKotai 節の
		-- Spread 10）に合わせ、将の体の周りの穴（将 2 + 下忍 2 + ShoAna 1 = 5）の外。個体の上限は変えない（1 人・PC で敵軍の
		-- 枠は 120 前後、タッチで 84 前後、離れた 4 人でも 1 人あたり 21 以上）。仮の値
		WaHankei = 10,
		WaKazu = 14,
		-- 伏兵の強さの組（行の tsuyosa）。囲まれた将の体力は、伏兵の頭との通常の将どうしの計算で減る（#562。本人 2026-12-15
		-- 「伏兵の固定式での体力減少はまじでやめたい」）。Hayai・Naka・Osoi は、同時に何人も囲む山場（#343。伊賀3 の奥曲輪の
		-- 大伏兵）で、将ごとに減りへ差を付ける組（救う順を選べるようにずらす。順が入れ替わることは許す）。仮の値で、遊んで決める
		Tsuyosa = {
			-- 伏兵の頭の攻撃の倍率（#562 の PM判断の仮の値。前は将が倒れる秒 60・70・75・80 の固定の式）
			Futsu = { KogekiBai = 1 },
			Hayai = { KogekiBai = 1.2 },
			Naka = { KogekiBai = 1 },
			Osoi = { KogekiBai = 0.85 },
			-- 広い戦場で何本も離れた谷を順に救う行（#665 #656。甲賀2 の作り直し）。仮の値で、近くで見ている時の減りを測って決める
			Yowai = { KogekiBai = 0.6 },
		},
		-- 士気の上下の組（行の shiki）。本文の仮の値「救えた +8、倒された 味方 −15・敵 +10」
		-- Karui は、救えなくても勝ち目が残る軽い組（#540。本人 2026-12-13「実質伏兵を救えなかっただけで士気がどんどんおちる」。
		-- 伊賀4 の窮地の行が使う。仮の値）
		Shiki = {
			Futsu = { Tasuketa = 8, Utareta = 15, UtaretaTeki = 10 },
			Karui = { Tasuketa = 8, Utareta = 8, UtaretaTeki = 5 },
		},
		-- 見た目の種類（行の mitame。見た目だけ違って流れは同じ）。伏兵は土煙、糸は白い糸、狐火は狐火の柱（#331 と同じ）
		Mitame = {
			Fukuhei = { Araware = "Tsuchikemuri" },
			-- 糸の罠に囲まれた将は糸脈で弱体化する（#372。Jakutai 節）
			Ito = { Araware = "Kumoito", Jakutai = "Shimyaku" },
			Kitsunebi = { Araware = "Kitsunebi" },
			-- 甲賀2 の 3 本の谷の災難（#665）。落石と大火計は秘計（行の hikei）が一緒に起き、分身は狐火の柱で 2 人出る。演出は今ある
			-- 種類を使い、不覚の台詞の表 Kyuchi.luau の FUKAKU を分けるための行
			Rakuseki = { Araware = "Tsuchikemuri" },
			Hinote = { Araware = "Tsuchikemuri" },
			Bunshin = { Araware = "Kitsunebi" },
		},
		-- 煙の柱（#665。行の欄 kemuri）。1 本の粒は Rate × 寿命 = 40 個前後で、高さは速さ × 寿命 = 110〜160。輪（WaHankei）の外に立てる
		Kemuri = {
			Zure = 18,
			NokoruByo = 10,
			Iro = { 62, 58, 56 },
			Rate = 4.5,
			Jumyo = { 8, 10 },
			Hayasa = { 14, 16 },
			Okisa = { 8, 34 },
			Toumei = 0.2,
			Tamotsu = 0.45,
			Kaze = { 0, 0.5, 1 },
			Hirogari = 5,
		},
	},

	-- 将の弱体（#372 の本人の依頼 2026-12-06「おえんの罠にかかったキャラは糸で弱体化し、おえんを倒すまで弱体化が続く」）。
	-- 窮地の見た目の種類（Kyuchi 節の Mitame の Jakutai）から引く。掛け外しの決まりは Jakutai.luau、動かすのは KyuchiService。
	-- 倍率は将のキー付きの補正（Jonin.setHosei）で、兵站切断の 0.8 とは掛け算で重なる。どれも仮の値で、遊んで決める
	Jakutai = {
		Teigi = {
			Shimyaku = {
				Na = "糸脈",
				Hosei = { Attack = 0.7, Defense = 0.8, WalkSpeed = 0.75, AttackSpeed = 0.8 },
				Mitame = "Ito",
				Tokeru = "Nushi",
			},
		},
		-- 体に巻き付く糸（胴・両腕・両脚。Beam）。色はおえんの糸と同じ白銀
		Ito = {
			Kazu = 6,
			KazuHikui = 3,
			Futosa = 0.12,
			Iro = { 236, 242, 255 },
			Toumei = 0.15,
			Hikari = 2,
			Yure = 0.12,
			YureKankaku = 0.7,
			KireByo = 0.5,
		},
	},

	-- 敵の罠（#270 の PM判断 2026-12-04 13:20。表は Wana.luau、動かすのは WanaService）。どれも仮の値で、遊んで決める
	Wana = {
		Taikyu = 100, -- 罠の置物の耐久。0 で外れる
		-- 操作キャラの攻撃が置物に当たった時の倍率（#565。1 撃 = 判定の威力 × 攻撃 × これ。撃破数・奥義のゲージは増えない）。
		-- 標準（刃。攻撃 12・速さ 1・手裏剣セット）の通常攻撃を 4 秒続けた威力の合計 17.2（段の CancelFrom ごとにつなぎ、6 段の後は
		-- 1 段目へ。ActionState.hits で数えた。刀セット 12.15・斬馬刀セット 10.8）から 100 ÷ (17.2 × 12) ≒ 0.48 で、約 4 秒（2 人なら
		-- 約 2 秒）。部隊の斬り・遠くの押す力は兵器と同じ Heiki 節の値（KowasemonoService）。前の「近くに立つだけで減る」
		-- KowasuKyori・DamagePerHei・DamagePerPlayer は #565 で消した。
		-- 0.48 では押しっぱなしの通常で 7.4 秒（Studio で測った値。机上の 4 秒の見積もりより遅い）だったので、PM判断
		-- 2026-12-16 07:10 で 4 秒前後へ 0.9 に上げた
		KogekiBairitsu = 0.9,
		ModoruByo = 45, -- おえんが生きている間、外した・発動した罠が掛け直されるまでの秒
		ShikiHazusu = 5, -- 罠を外した時に上がる味方軍の士気
		ShikiKakaru = 10, -- 罠にかかった時に下がる味方軍の士気
		YochoByo = 2, -- かかってから効果が始まるまでの予兆の秒（地域の枠の点滅。#275。どの秘計も同じ）
		-- 予兆の後、効果が始まってから当たるまでの秒（秘計 ID ごと。無い秘計は 0 = 予兆の終わりに当たる。#292）。落石は石が落ちる
		-- 間。当たりまでの秒（YochoByo + これ。Wana.atariByoOf）の間、近くの受け手の知らせの帯を順番待ちから守る
		AtariOkure = { Rakuseki = 0.5 },
		-- 発動の知らせに当たりまでの秒（yocho）を載せる、地域の中心からの水平の距離（#287。この中にいる受け手の帯は当たるまで
		-- 押し出さず先に出す）
		ShiraseChikaku = 40,
		IshiPower = 40, -- 落石の罠（道を塞がない落石。#275）の石が地域の中の相手に与える威力
		IshiHeisuRate = 0.1, -- 落石の罠の石が、地域の中の相手の部隊の兵数（個体で出ていない分）を減らす割合
		IshiKazu = 8, -- 落石の罠で地域へ落とす石の数（見た目）
		-- 呪い（#407。罠の行の欄 noroi。秘計の代わりに、予兆の後で地域の中の味方の操作キャラと将に掛ける）。仮の値で、遊んで決める
		Noroi = {
			-- 呪いの釘（伊賀4 の瀬織の罠）: 12 秒、足が半分の速さになる（歩く速さだけ。攻撃・防御は変えない）
			Kugi = { Byo = 12, Hosei = { WalkSpeed = 0.5 }, Serifu = "Iga4NoroiKugi", Iro = { 150, 90, 210 } },
		},
	},

	-- 援軍の門（#247 の PM判断 2026-12-03 20:15。伊賀3 の二の丸西・二の丸東。どの拠点が門かは Haichi.luau の拠点の欄 engunMon、
	-- 判断は EngunMon.luau、動かすのは EngunMonService）。どれも仮の値で、遊んで決める
	EngunMon = {
		Interval = 10, -- 門 1 つが、送り先の守備へ兵を足す間隔（秒）
		Heisu = 10, -- 1 回に足す兵数（門 1 つにつき）
		Jogen = 1.5, -- 送り先の守備の上限（配置の兵数に掛ける。ここまで来たら足さない）
		-- 補充を運ぶ将（門の欄 jonin）が持ち場を行き来する門（#452。将の部隊の欄 ikiki）で、将が門の拠点に着いた時に 1 回に
		-- 足す兵数。その門は Interval ごとには足さない。門 1 つは往復ごとに 1 回で、往復は 35 秒ほど（中心の間 200 を部隊の速さ
		-- 12 で。測っていない）なので、前の 10 秒ごとに 10 人（毎分 60 人）と同じくらいにした。仮の値
		TsukuHeisu = 30,
	},

	-- 持ち場を行き来する将（#452。伊賀4 のイチヤの伝令。どの将がどの拠点の間を回るかは Haichi.luau の部隊の欄 ikiki、決まりは
	-- Ikiki.luau、動かすのは IkikiService）
	Ikiki = {
		-- 行き先の拠点の中心からこの距離（スタッド）の内に将が入ったら「着いた」。拠点の範囲の縁（中の柵は中心から 45）で
		-- 折り返さず、中心まで来る（2〜5 段に柵の手前のプレイヤーから見える所まで寄る）。同じ拠点の将の個体のずらしより広い。仮の値
		TsukuHankei = 20,
		-- 行き先へ向かい始めてから、この秒数たっても着かなければ（道で止まった・扉に当たった・長い交戦）、着いたとせずに次の
		-- 行き先へ向かう（着いた時の補充は流さない）。中の柵と鉄砲櫓の中心の間は 200（部隊の速さ 12 で 17 秒ほど。測っていない）
		-- なので、その 3 倍ほど。仮の値
		TsumariByo = 60,
	},

	-- 行き来する将の個体の、閉じた自軍の門の跳び越え（#467 の PM判断。伊賀4 のイチヤが本山の木戸の前で止まった。決まりは
	-- IkikiTobi.luau、動かすのは IkikiService）。どれも仮の値
	IkikiTobi = {
		-- 戻る位置へ歩こうとしながら、TomariKyori（スタッド）より動かずにこの秒数たったら止まっている。完了条件の「2 秒より長く
		-- 止まらない」に、考える間隔（0.25 秒）と跳び始めの分を残して 2 秒より短くする
		TomariByo = 1.5,
		TomariKyori = 2,
		-- 歩こうとしている知らせ（JoninKotaiService の考える間隔 0.25 秒ごと）がこの秒数より空いたら、止まりを数え直す
		-- （型・反応・待ちの間は数えない）
		KireByo = 0.75,
		-- 門の線からこの距離の内、口の端から YokoKyori の内で止まっていたら、門の前で止まっている
		ChikaKyori = 12,
		YokoKyori = 20,
		-- 着地点は門の線から ChakuchiKyori 先。東西は口の端から Fuchi の内（扉の厚み 4 の半分と体の幅より先に降りる）
		ChakuchiKyori = 12,
		Fuchi = 4,
		-- 放物線の頂の高さの下限（両端の直線から）と、門の線を越える時の足と扉の上（Mon 節の Takasa 24）の間
		Takasa = 8,
		Yoyu = 4,
		-- 跳んでから着地までの秒
		Byo = 1,
		-- 着地点の地面は、跳ぶ所の足もとから上 SagasuUe・下 SagasuShita の間で探す（門の屋根や扉の上に降りない）
		SagasuUe = 16,
		SagasuShita = 40,
	},

	-- 無限の追手（#212。本人の依頼 2026-11-29「もう少し敵に追われる感じを出したい。1分間に一回左側の敵拠点から、追手の
	-- 上忍が無限にわいて来る」「重複出撃はなし」。どの拠点から・どの段の後から・誰を出すかは Dankai.luau の oiteMugen、判断は
	-- OiteMugen.luau、動かすのは OiteMugenService）。兵数は Butai 節の Heisu（名の無い上忍 100、咲耶と狐白 80）。どれも仮の値
	OiteMugen = {
		-- 出撃の間隔（秒）。始まりの段が済んでから数え、出しても見送ってもこの秒数だけ次を待つ（本人「1分間に1回」）
		Kankaku = 60,
		-- 名の無い上忍が同時に戦場にいる数の上限。届いていれば、その回は出さない（次の間隔へ）。枠（Dankai.luau の
		-- oiteMugen の mumei）の数もこの数にそろえる。将 1 人に個体の AI 1 体と兵 100 の部隊が付くので、五の砦の戦い
		-- （岩爺・護衛 2 人・最初の追手 3 隊）に重なっても将が 8 人を超えない数。遊んで決めた値でない
		MumeiMax = 2,
		-- 枠の部隊を出すときの兵数（ステージ ID → 部隊 ID ごと。敵軍の倍率と出撃人数の倍率は Butai 節の Heisu と同じく掛ける。
		-- 同じ部隊 ID でも、ステージごとに別の数を置ける）。無いステージ・無い枠は Butai 節の Heisu（伊賀2 の名の無い上忍
		-- TekiMugen1・2 の 100）。伊賀2 の咲耶と狐白は最初の出会いの部隊を出し直すので、最初の出会いの 120 でなく、七の砦の
		-- 2 度目（TekiSakuyaAto・TekiKohakuAto）と同じ 80 をここに置く
		Heisu = { Iga2Shin = { TekiSakuya = 80, TekiKohaku = 80 } },
		-- 枠を出すたびに、その軍団に足す予備兵の数（ステージ ID ごと。倍率は掛けない）。率いる兵が減ると、増援（Zoen 節。5 秒ごとに
		-- 5 人まで）で将の後ろから駆けつける。無いステージは 0（伊賀2 は、兵が尽きたら将だけが追う今までの動き）
		Yobihei = {} :: { [string]: number },
		-- 部隊を外した枠（将が倒れて残りの兵が敗走した・出す前に残っていた兵を片付けた）を、出し直せるようになるまでの秒。
		-- 外した部隊の下忍の個体が消える（GeninKotaiService の次の判断。GeninKotai 節の Interval）前と、倒れた将の体が
		-- 消える（Jittaikaken 節の CorpseLifetime の 3 秒）前に、同じ部隊 ID・同じ将で作り直さない。この間に番が来たら、
		-- この秒数だけ待ってもう 1 度判断する
		AkiMachi = 5,
		-- 追う先（いちばん近い出撃メンバーの今の位置）を見直す間隔（秒）。方針の判断の間隔（Hoshin 節の Interval）と同じ
		OiKankaku = 2,
		-- 追う先を書き直すのは、前に書いた先からこの距離（スタッド）以上動いたときだけ（道筋の引き直しを減らす）
		OiNaoshi = 8,
		-- 閉じた門の手前で待つ位置の、門の壁の線からの距離（スタッド。Tsuiju 節の Shinro の MonMae と同じ）
		MonMae = 16,
		-- 兵を失って単騎になった追手の将にも、出撃メンバーを追わせるか。部隊は兵が 0 になると消えるので、兵を倒しきると
		-- 将だけが残る。追わせないと、その将は今までの単騎の判断（味方軍の拠点へ向かう。咲耶と狐白は味方拠点にとどまる）で
		-- プレイヤーから離れ、生きている間は枠を空けないので、次の出撃が止まる。追わせる間は、上忍の目的地を差し替える
		-- 秘計の挑発と同じ仕組み（JoninService.overrideMokutekichi）を使うので、ミニマップの理由は「挑発」と出る
		TankiOu = true,
		-- 単騎になった追手の将が、落石の岩で道を切られて、どの出撃メンバーへも歩いて行けない（回り道の途中の拠点が相手の軍。
		-- 上忍は相手の拠点を通り抜けない）まま、この秒数続いたら退かせる（#334 の PM判断 2026-12-05 13:20。将は幻として消え、
		-- 枠が空いて次の番でまた出る。とどまる将が枠をふさいで、岩を落としたら次の追手が出なくなるのを防ぐ）。追う先の見直し
		-- （OiKankaku 2 秒）の 2 回ぶん（1 回だけの食い違いでは退かせない）。遊んで決めた値でない
		TankiKireMachi = 4,
		-- ここから下は、道をたどって追う行（段の表の oikake。#682。Oikake.luau）だけが使う。どれも仮の値（スタッド）
		-- 近い相手をまっすぐ追っている将が、相手がこれより離れたら、途中で戦わない直行に替える。体が相手を狙う距離（Kata 節の
		-- AggroRange 80）の内に収め、1 度替わったら OiModori まで詰めないと戻らない（境で行ったり来たりしない）
		OiHanare = 75,
		OiModori = 60,
		-- 閉じた関の手前や最後の拠点の先で、道の曲がり角をたどって追う時に、これより近い角は着いたとみなして次へ向かう
		KadoHanare = 48,
		-- 追手を出す拠点を選ぶ時に、出撃メンバーがこの中にいる拠点を外す（見えている所に湧かせない。兵の体が出る距離 120 より広い）。
		-- 出せる拠点が無ければ、離れるまで待つ
		DeruHanare = 160,
	},

	-- 増援の来襲の知らせ（#330。本人の依頼 2026-12-05。「八の砦から増援が来襲！」と悪報の太鼓。文と決まりは
	-- RaishuNotice.luau、送るのは GundanService.raishuAizu、出すのは HikeiNoticeController）
	Raishu = {
		-- 出撃に付けた台詞（無限の追手の狐白の一言）の後に出す知らせを、その台詞が順番を待っている間、持っておく秒数の上限。
		-- 超えたら台詞を待たずに出す（出撃の知らせを古くしすぎない）。戦闘中の台詞 1 本は 4〜6 秒なので、前に 3 本ほど
		-- 並んでいても台詞の後に出る長さ。出撃の間隔（OiteMugen 節の Kankaku 60）より短く。仮の値
		SerifuMachiMax = 20,
	},

	-- 総攻撃（本人の依頼 2026-12-19「形勢が完全に悪くなったら向こうが総攻撃してくるようにしたい」「狙いは負けの後押し」）。
	-- 相手の軍の形勢が悪いままの時間が続いたら、その軍の首領を除く将の部隊が、防衛・救援の方針をやめて相手の本陣へ
	-- 拠点を落としながら攻め上がる。一度始まったら、その出撃の間は終わらない。判定は Sokogeki.luau、見回りと知らせは
	-- SokogekiService、方針の読み替えは HoshinService。数はどれも仮（本人が遊んで決める）
	Sokogeki = {
		Dasu = true, -- 判定をするか（窓口の SetSokogeki で切り替える。切っている間は条件を数えない）
		CheckInterval = 1, -- 形勢を見る間隔（秒）
		-- 形勢が悪いとみなす条件。相手の軍の総兵力が、この出撃で見たいちばん多い時のこの割合以下で、かつ相手の軍全体の
		-- 士気がこの値以下（総兵力は画面上部の帯と同じ数。GundanService の Attribute）。士気は 100 で、絞らない
		-- （味方の軍団が崩れても、プレイヤーが敵将を倒していると味方の士気は高いままで、狙いの場面で始まらないため。
		-- 上忍の撃破 1 回で動く軍全体の士気は 5）
		HeiryokuRate = 0.2, -- 本人 2026-12-19「トリガーの兵力は2割にしようか」（前は 0.3）
		Shiki = 100,
		Tsuzuku = 60, -- 条件がこの秒数続いたら始める。切れたら 0 から数え直す
		-- 始める前に首領が一言言ってから、攻め上がりと知らせの札までの秒（本人 2026-12-19「総攻撃する前に、各ステージの
		-- 首領から一言欲しい」。行は SenkyoSerifu.luau の Sokogeki のきっかけ。行の無いステージでも同じだけ待つ）
		SerifuMachi = 4,
		-- 将のいない守備の部隊も攻め上がるか（既定は将のいる部隊だけ。守備の部隊が出ると拠点が空く）
		ShubiMoDeru = false,
		-- ステージ ID から引く、総攻撃をかける軍。表に無いステージは判定しない
		Taisho = {
			Iga3 = "Tekigun",
			Iga4 = "Tekigun",
		},
	},

	-- 門（#159 の PM判断 2026-11-20。伊賀2 の新しい配置の区画を仕切る壁と扉。位置は Haichi.luau の mon、計算は Mon.luau、
	-- 置くのは MonService）。灰箱の仮の値
	Mon = {
		-- 壁と扉の地面からの高さ。上が平らなので、プレイヤーのジャンプ（Jump 節の Height 7.2）と、ほかのプレイヤーの頭の上からの
		-- ジャンプ（MichiShoheki 節の Takasa の記録で、体の中心の一番上が 16.99）で上に乗れない高さにする
		Takasa = 24,
		Atsusa = 4, -- 壁と扉の厚み（南北）
		Shizumi = 3, -- 壁と扉を地面の下へ沈める深さ
		KabeColor = { 96, 96, 104 }, -- 壁の色
		TobiraShimeColor = { 170, 60, 40 }, -- 閉じた扉の色（赤。遠目に壁と見分ける）
		TobiraAkiColor = { 90, 210, 120 }, -- 開いた扉の色（緑。薄く透かして、通れる口を見せる）
		TobiraAkiTransparency = 0.8, -- 開いた扉の透かし（閉じた扉は 0）
		IwaColor = { 74, 70, 68 }, -- 穴をふさぐ岩（門の見た目の種類 Iwa。#704）の色
		Kankaku = 0.5, -- 後から閉じた門の外に残った出撃メンバーを調べる間隔（秒）
		-- 門の線からこの距離より先（kyotenB の側）にいなければ、kyotenA の側とみなす（扉の厚みの半分に足す余裕。扉に
		-- 埋まった人も移す。扉の内側の面に体を付けて立つ人（体の中心は面から約 1）は移さない）
		GawaYoyu = 0.5,
		UtsusuKyori = 10, -- 移す先の、門の線から kyotenB の側への距離（スタッド）
		UtsusuKankaku = 5, -- 移す先を、出撃の順番ごとに東西へずらす間隔（プレイヤーどうしはぶつかるので重ねない）
		UtsusuFuchi = 4, -- 移す先を、口の端からこの距離より内側にする
		KirokuMax = 20, -- 移した記録を残す件数（古いものから捨てる）
		-- 門扉（#371 の PM判断 2026-12-06 13:45。本人「兵器でやぶる門がただの赤い壁になってる。門扉にしようか」）。#154 の伊賀2 の
		-- 木戸を広げ、門のあるステージ全部の既定にした。見た目の種類は門の配置の欄 mitame（Haichi.luau。省くと Kitei）で、
		-- 門扉にしない門は mitame = "Ita"（今までの赤い板・緑の透かし。今は使う門が無い）か "Iwa"（穴をふさぐ岩。開くと消える。#704）。形の計算は Mon.monpiOf、
		-- 置くのは MonService、開く動きと衝車の揺れはクライアントの MonEgakuController
		-- - 閉じている間: 当たりの扉（<門 ID>Tobira）を濃い木の板目にして扉板に見せ、両開きの扉 2 枚の飾り（鉄の帯・赤い帯・
		--   乳鋲・合わせ目）と閂を重ねる。飾りは扉の両面から Deppari だけ出る。陣営の赤は帯で残す（#154 の決まり）
		-- - 開いた時: 当たりの扉を消し、扉 2 枚（板と飾り）が B の側（城の内側）へ AkuKakudo 度開いた姿にする。蝶番は口の端の
		--   A の側の面なので、開いた扉は口の外（壁の側）に収まり、通り道をふさがない。閂は外れて消える
		-- - 部品は全部、当たり・光線・接触なし（地面の高さの計算と道の障壁に掛からない）。門 1 つの部品は 30 以下。
		--   既定 22・縦材付き 28。影を落とすのは扉板だけ（スマホに軽く）
		Monpi = {
			Kitei = "Monpi", -- 配置の mitame を省いた門の見た目（Monpi = 門扉、Ita = 赤い板、Iwa = 岩）
			-- 配置の zai で選ぶ縦材。扉の両面から鉄帯より浅く出す。乳鋲を減らして部品数を抑える。
			Zai = {
				Maruta = { Color = { 156, 99, 53 }, Kazu = 5, ByoKazu = 2, Deppari = 0.24, Suki = 0 },
				Tateita = { Color = { 124, 78, 46 }, Kazu = 5, ByoKazu = 2, Deppari = 0.14, Suki = 0.17 },
			},
			Color = { 62, 42, 30 }, -- 扉板の木の色（城の濃い木と同じ。閉じた当たりの扉も同じ色の板目）
			Deppari = 0.3, -- 帯・合わせ目を扉の面から出す厚み（片面）
			ObiTakasa = 15, -- 赤い帯（陣営の色。TobiraShimeColor）の中心の地面からの高さ
			ObiHaba = 2.5, -- 赤い帯の縦の幅
			TetsuTakasa = { 5, 21 }, -- 鉄の帯の中心の地面からの高さ（乳鋲もこの帯に並べる）
			TetsuHaba = 1.2, -- 鉄の帯の縦の幅
			TetsuColor = { 30, 30, 34 }, -- 鉄の帯の色
			ByoKazu = 3, -- 乳鋲の数（扉 1 枚の鉄の帯 1 本あたり）
			ByoOkisa = 0.9, -- 乳鋲の直径
			ByoDeppari = 0.6, -- 乳鋲を扉の面から出す厚み（片面。帯より出す）
			ByoColor = { 96, 90, 78 }, -- 乳鋲の色
			AwaseHaba = 0.6, -- 合わせ目（西の扉の中央の端の縦の線）の幅
			AwaseColor = { 22, 16, 12 }, -- 合わせ目の色
			KannukiTakasa = 10, -- 閂（B の側の面に渡す横木）の中心の地面からの高さ
			KannukiHaba = 1.6, -- 閂の縦の幅
			KannukiAtsusa = 1.2, -- 閂の厚み（B の側の面から出す）
			KannukiNagasa = 0.6, -- 閂の長さ（口の幅に掛ける）
			KannukiColor = { 44, 30, 22 }, -- 閂の色
			AkuKakudo = 90, -- 開いた扉の角度（度。90 で口の端の内側に沿う）
			AkuByo = 0.9, -- 開く動きの秒（クライアントの見た目だけ。開くのは門が開いた時。衝車は最後の一打。#312）
		},
	},

	-- 味方軍の前線の拠点の危機の案内（#134 の PM判断 2026-11-15 11:45。判断と文は KyotenKiki.luau）。陥落の前に、右上の知らせの
	-- 並びへ「{拠点}が危ない！ 救援を」を拠点ごとに1回だけ出す。既存の表示と比べるための案で、値は遊んで決めた値でない
	KyotenKiki = {
		Dasu = false, -- 案内を出すか（既定は出さない。窓口の SetKyotenKiki で切り替える。判断と記録は出さない間も続ける）
		CheckInterval = 0.5, -- 拠点を見る間隔（秒）
		-- 危険（攻める軍が範囲の中にいて、耐久が TaikyuRate 以下）がこの秒数続いたら出す。切れたら 0 から数え直す
		Tsuzuku = 4,
		TaikyuRate = 0.75, -- 危険とみなす、耐久の上限に対する割合（味方軍の通常拠点は上限 60 で 45 以下）
		-- 味方軍の拠点への接近の台詞（伊賀1は門前の B41・B42）を出してからこの秒数は、案内を保留する（2本分の BattleTime）
		SerifuMachi = 11,
		-- 短い間隔で危険になった拠点を1件の案内（「竹林・川辺が危ない！ 救援を」）にまとめるか（#134 の PM判断 2026-11-15 13:45 の
		-- 比較案。既定はまとめない。窓口の SetKyotenKiki matome で切り替える）
		Matomeru = false,
		-- まとめるとき、1件目が出せるようになってから、危険の数え中のほかの拠点を待つ上限（秒。仮）。数え中の拠点がこの秒数の
		-- 中に続く秒へ届かないなら待たない（実測の2件の差は 2.1 秒、見る間隔は 0.5 秒）
		MatomeMachi = 2.5,
		-- ステージ ID から引く、対象の拠点 ID。表に無いステージは出さない（伊賀1は右筋の前線の竹林と川辺だけ）
		Taisho = {
			Iga1 = { "Chikurin", "Kawabe" },
		},
	},

	-- 戦況の台詞。戦況の変化をきっかけに戦闘中の台詞を出す（発火の表は SenkyoSerifu.luau、文は Serifu.luau）
	SenkyoSerifu = {
		CheckInterval = 1, -- 部隊の接近・交戦の押され方・残り時間・兵力を見回る間隔（秒）
		SekkinRange = 80, -- 相手の部隊が拠点に近づいたとみなす、拠点の中心からの水平の距離（スタッド）
		-- 出した接近の台詞の危機が解けたとみなす、接近が続けて成り立たない秒数（待っている古い危機の行を捨てる。SerifuMujun.luau。
		-- #184 の PM判断 2026-11-13。仮の値。境目の行き来で捨てないよう、見回りの間隔 CheckInterval より長く）
		SekkinTokeTime = 3,
		HanbunRate = 0.5, -- 拠点の耐久と上忍・首領の体力が「半分を切った」とみなす、上限に対する割合
		OshiMargin = 5, -- 交戦で押されているとみなす、交戦を始めてからの交戦の損害の相手との差（兵数）
		-- 出撃メンバーが将の個体に遭遇したとみなす水平の距離（スタッド。#184 の PM判断（4）。仮の値）。個体が出る距離
		-- （Jittaikaken 節の AppearRadius）より短くして、個体が出ただけでは遭遇にしない。将が狙い始める距離（Kata 節の AggroRange）の少し内側
		SoguuKyori = 40,
		-- 出撃メンバーが、付いてくる人物（Dankai.luau の tsuiju）に初めて接触したとみなす水平の距離（スタッド。本人の依頼
		-- 2026-11-24 の初接触の礼の一言。仮の値）。砦の範囲の半分（45）より内側で、遭遇（SoguuKyori）より近い
		SesshokuKyori = 35,
		-- 繰り返し出す行（SenkyoSerifu.luau の表の kurikaeshi。#232 の本人の依頼 2026-12-01 の、追手の将に近づいた時のハヤテの
		-- 「追手にかまうな。逃げるぞ！」）を、前に出してから次に出すまで空ける秒数（PM判断 2026-12-01 の 45。同じ相手には
		-- 1 回の出撃につき 1 回。KurikaeshiSerifu.luau）。無限の追手の出撃の間隔（OiteMugen 節の Kankaku 60）より短い
		KurikaeshiMachi = 45,
	},

	-- 倒れた上忍本人の台詞（TaihiSerifu.luau。#125 の PM判断 2026-11-05 21:22）
	TaihiSerifu = {
		-- 一時退避の台詞が順番待ちで待てる秒数。過ぎたら出さない（仮の値。遊んで決めた値でない）。
		-- #213 の PM判断 2026-12-02 09:55 で 8.5 → 16。将を倒した時の帯の順は 札「〜を撃破！」→ 討ち取りの台詞 →
		-- 倒された将の本人の台詞（ObiJun.SHO_GEKIHA_JUN）で、本人の一時退避は、出ている 1 本の残り（BattleTime 5.5 秒まで）
		-- + 札 4.3 秒（Hikei 節の NoticeTime 4 秒と消える間 0.3 秒）+ 討ち取り 5.5 秒 = 15.3 秒待つ。前の 8.5 秒
		-- （一番長い 1 本の BattleTimeMax 8 秒より長く、BattleTime の 2 本分より短い値）では、帯が空でも 9.8 秒後で出ずに
		-- 捨てられた（2026-12-01 の Studio。3 場面）。BattleTime の 3 本分 16.5 秒より短いので、同時に倒れた将の一時退避は
		-- 3 本目まで出て、4 本目からは期限で出ない（前は 2 本目まで）
		MachiMax = 16,
	},

	-- 会話の枠（戦闘中の台詞と、戦闘画面のまま流す勝利の会話。KaiwaWaku.luau）。#125・#126 の PM判断 2026-11-10 18:03（本人「白い枠の
	-- ところに大きく出してほしい。左下の会話の枠は廃止」）。画面の上部の、上部の戦況の帯の下・ミニマップの左に出す。値は本人の画像
	-- （986×681 で x 13〜693・y 46〜172、本文 24〜28）から起こした比較を始める仮の値で、実機（スマホ・タブレット）で読んで詰める
	KaiwaWaku = {
		-- PC・タブレットの置き方（Moto）の枠を低くする倍率（#159 の本人の決定 2026-11-24「B 枠を低く」。同じ台詞・同じ
		-- 構図の 6 案の比較 docs/shots/159/2026-11-24-camera-hikaku-pc.jpg から。どのステージも共通）。文字に掛け、顔と余白は
		-- 文字から決まるのでそろって小さくなる。文字は MojiMin より小さくしない。幅にも掛けるのは PC の置き方だけ
		-- （タッチの配置の幅は隣の部品で決まるので変えない）。左上の位置は変えない。スマホの右上の小さい枠には掛けない
		MotoBai = 0.78,
		Aida = 8, -- 上部の戦況の帯・ミニマップ・左上の部品・スキップとの間と、枠を出している間に下へ寄せる部品との間（ピクセル）
		MigiWariai = 0.7, -- 枠の右端を置く、画面の幅に対する割合（本人の白枠の 693 / 986）
		HabaMin = 360, -- 枠の幅がこれに足りなければ、ミニマップの左まで広げる
		HabaMax = 1040, -- 広い画面で枠の幅を止める値
		HabaSaishou = 280, -- タッチの配置で、左上の撃破数と秘計の枚の右にこの幅も取れなければ、その下へ回す
		MojiWariai = 0.038, -- 本文の文字の大きさの、画面の高さに対する割合（986×681 で 26）
		MojiMin = 20, -- 本文の文字の下限（狭い画面でも、長い文でもこれより小さくしない）
		MojiMax = 36, -- 本文の文字の上限
		MojiRetsu = 14, -- 本文の1行に入れたい文字の数。入らなければ顔を先に小さくする
		-- 枠の高さは、#125・#126 の PM判断 2026-11-10 22:42（本人「ややでかい。もう少し下を削ってほしい。15%ぐらい高さを低く。位置は top を
		-- 維持」）で、上端と本文の文字を変えずに約 85% へ詰めた（PC 1366×763 相当の本文 29 で 137 → 116）。詰めたのは短い文に取っておく
		-- 行の高さ（GyoTakasa 1.25 → 1.05。実際の1行は文字の大きさの 1.0 倍）、名前の行（1.2 → NamaeTakasa 1.1）、名前と本文の間
		-- （4 → 2）、枠の下の余白（YohakuShitaBai）、顔（KaoBai 3.6 → 3.3）。3行以上の文は行の取り置きが効かず、減るのは余白の分だけ
		GyoTakasa = 1.05, -- 短い文に取っておく1行の高さの、文字の大きさに対する割合
		GyoMin = 2, -- 短い文でも枠に取っておく本文の行数（文ごとに枠の高さが変わりすぎないように）
		NamaeTakasa = 1.1, -- 名前の行の高さの、本文の文字の大きさに対する割合
		-- 話者の名前の文字の下限。名前は本文と同じ大きさで1行に出し、本文の幅に入らない長い名前（英語の「Allied Commander Hayate」など。
		-- #162）だけをここまで小さくする。それでも入らなければ、この大きさのまま2行に折り返す（本文の下限より極端に小さくしない）
		NamaeMin = 16,
		NamaeAida = 2, -- 名前と本文の間
		KaoBai = 3.3, -- 顔の一辺の、本文の文字の大きさに対する割合
		KaoMin = 48, -- 顔の一辺の下限
		YohakuBai = 0.4, -- 枠の内側の余白の、本文の文字の大きさに対する割合
		YohakuMin = 6,
		YohakuMax = 14,
		YohakuShitaBai = 0.67, -- 枠の下の余白の、内側の余白（上と左右）に対する割合
		TakasaWariai = 0.42, -- 文字を MojiMin まで小さくしてでも収めたい枠の高さの、画面の高さに対する割合
		JiTomei = 0.2, -- 枠の地（墨）の透明度。戦場の上でも本文が読める濃さ
		-- スマホの小さい画面のタッチの配置の枠（#125・#126 の PM判断 2026-11-12 17:21。本人「右上のセリフや状況領域が大きすぎて視認性が
		-- 悪い」）。上部の戦況の帯の右・ミニマップの上（上端は Roblox のトップバーの空きの中）へ小さく置く。画像の位置関係（2048×945 で
		-- x 1356〜2022・y 8〜214）から起こした比較を始める仮の値で、実機で読んで詰める。本文の文字は MojiMin のまま
		SumahoUe = 6, -- 画面の上端（トップバーの空きの上端）から枠の上端まで
		SumahoHabaWariai = 0.34, -- 枠の幅の上限の、画面の幅に対する割合（画像の白枠は幅の約 1/3）
		SumahoHabaMin = 170, -- 枠の幅の下限（本文の1行に 8 文字前後）。足りなければ戦況の帯の下、それも足りなければ今までの置き方
		SumahoGyo = 2, -- 本文の行数（枠の高さは名前の行とこの行数で固定。収まらない文は分けて順に出す）
		SumahoYohaku = 6, -- 枠の内側の余白
		SumahoMojiRetsu = 12, -- 顔を出すときに本文の1行に残す文字の数。残せなければ顔を出さない
		SumahoKaoMin = 36, -- 顔の一辺の下限。これより小さくなるなら顔を出さない
		-- 枠に収まらず分けた文（KaiwaBunkatsu.luau）の、部分1つを読む秒数の目安（BubunJikan + 文字の数 × BubunPerChar）。文を出して
		-- おく秒数をこの比で部分へ分け、戦闘中の台詞は目安に足りなければ目安まで延ばす（勝利の会話は台本の秒数のまま）
		BubunJikan = 1.6,
		BubunPerChar = 0.08,
	},

	-- 戦闘中の台詞（#515）と勝利の会話（#542）で共通。この帯はスマホと KaiwaTachie の細い帯を置けない画面だけ（文字の大きさ・
	-- 行数・幅の下限と上限・名前と本文の間・知らせの決まりは細い帯も使う）
	-- 会話の帯（KaiwaObi.luau）。戦闘中の台詞を、自キャラの足元（左下の体力の枠の行のすぐ上、
	-- 画面の中央）に横長の帯 1 本で出す（#182 の PM判断 2026-11-28。本人「会話が目に付く場所になく、展開がわかりにくい」
	-- 「この案で実装」。#125 の 2026-11-10 の上部の枠は戦闘中の台詞だけ替える。勝利の会話も 2026-11-30 から同じ帯。本人「中央下に統一してほしい」）。
	-- タッチの配置（スマホ・タブレット）も同じ値で同じ帯に出す（#182 の PM判断 2026-11-29 17:15。本人「下の真ん中中央に
	-- 統一したい」「パソコンと同じ配置でいいからね」。タッチの配置だけの値は足さない。KaiwaObi.touchInputOf）。
	-- 顔・話者の名前・本文を横に並べて帯の中央に寄せ、本文は GyoMax 行まで。超える文は KaiwaBunkatsu で分けて順に出す。
	-- 値は見本（1468×780 で幅 880・本文 24・顔 58）から起こした仮の値
	KaiwaObi = {
		Aida = 8, -- 体力の枠・右下の部品との間（ピクセル）
		HabaWariai = 0.6, -- 帯の幅の、画面の幅に対する割合
		HabaMax = 880, -- 広い画面で帯の幅を止める値
		HabaMin = 420, -- 帯の幅の下限。画面の幅の HabaWariai 倍がこれに足りない狭い画面（幅 700 未満のスマホ）は、ここまで広げる（本人 2026-11-30「中央下に統一してほしい」）。右下の部品をよけた幅がこれに足りない PC の狭い窓だけ、帯にせず今までの上部の枠（KaiwaWaku）で出す
		HashiWariai = 0.12, -- 帯の左右の、地が薄れていく部分の幅の、帯の幅に対する割合（顔と文字はこの内側に置く）
		MojiWariai = 0.031, -- 本文の文字の大きさの、画面の高さに対する割合（780 で 24）
		MojiMin = 20, -- 本文の文字の下限（KaiwaWaku と同じ）
		MojiMax = 30, -- 本文の文字の上限
		NamaeBai = 0.75, -- 話者の名前の文字の大きさの、本文に対する割合
		NamaeMin = 16, -- 話者の名前の文字の下限
		KaoBai = 2.4, -- 顔の一辺の、本文の文字の大きさに対する割合（1 行のときの帯の高さ）
		NakaAida = 14, -- 顔と名前、名前と本文の間
		TateYohakuBai = 0.35, -- 本文が顔より高いときの、本文の上下の余白の、文字の大きさに対する割合
		GyoMax = 2, -- 本文の行数の上限（自キャラへ帯が上りすぎないように。超える文は分けて順に出す）
		JiTomei = 0.26, -- 帯の地（墨）の、いちばん濃い所の透明度
		SenTomei = 0.15, -- 帯の上の縁の細い線（金属の色）の透明度
		-- 知らせの並び（撃破・秘計・士気・制圧・目標の指示。HikeiNoticeController）も、右上でなく帯の場所に下から積む
		-- （本人「軍団の撃破や指令表示が右上にあり、目に入ってこない」）。帯を出していなければ帯の下端にそろえ、出している間は
		-- 帯の上に ShiraseAida あけて積む（#144 の会話の枠との間 8 より少し広く）。自キャラを覆いすぎないよう ShiraseMax 件まで
		-- 2026-11-29 の PM判断（#182）で「帯は 1 本・1 つずつ」。帯の場所に出す知らせは ShiraseMax = 1 件にし（2 → 1）、
		-- 台詞を出している・台詞が順番を待っている間と、ほかの知らせが出ている間は、新しい知らせを待たせる（ObiJun.luau）。
		-- 帯の上に積むのは、台詞が待ちきれずに出たとき（SerifuMachiMax）だけ
		ShiraseAida = 10,
		ShiraseMax = 1,
		-- 待たせておく知らせの件数の上限（仮の値）。超えたら 士気 → 制圧 → 軍団 → 危機 の順に、同じ種類は古いものから
		-- 捨てる。目標の指示・秘計の知らせ・敵の将の撃破の知らせ（「狐白を撃破！」）は捨てない（ObiJun.SUTERU_JUN・
		-- sutenaiOf。秘計は #144 の全文必須、撃破は #182 の PM判断 2026-11-29 13:10「撃破の手応えが最優先」）
		ShiraseMachiKazu = 4,
		-- 知らせを待たせておける秒数（仮の値。過ぎたら出さずに捨てる。古い戦況を後から出さない。目標の指示・秘計の知らせ・
		-- 敵の将の撃破の知らせは捨てない）
		ShiraseMachiMax = 15,
		-- 台詞が続くとき、この秒数より長く待った知らせを、次の台詞の前に 1 件だけ出す（仮の値。知らせ 1 件の NoticeTime 4 秒と
		-- 同じ。危機は待たずに次の台詞の前に、目標の指示は台詞の順番待ちのその番で出す。ObiJun.warikomuOf）
		ShiraseWarikomiByo = 4,
		-- 策の成否の札（「物見 成功」。#472）が、出している一般の台詞を切り上げるまでに待つ秒（TaihiSerifu.kiriageOf）。
		-- PM の完了条件「段が済んでから札が見えるまで 5 秒以内」と、札 4.3 秒 + 成否の台詞 約 7 秒の後の見返りの一言を
		-- 15 秒以内（#477）に収める仮の値
		SakuKiriageByo = 3,
		-- 成否の台詞が、届いてから札（workspace の Attribute）を待つ秒（#472。Attribute が台詞より後のコマに届いても、札を
		-- 先に出す。値は Dankai 節の TaihiMachiByo と同じ見込み）。札がもう出ていれば、この秒は札の後ろに隠れる
		SakuFudaMachiByo = 0.2,
		-- 台詞が、出ている知らせの消えるのを待つ秒数の上限（仮の値。知らせは NoticeTime 4 秒、目標は BunByo 5 秒で消える。
		-- 消えない知らせで台詞を止めないための安全の値で、過ぎたら帯の上に知らせを積んだまま台詞を出す）
		SerifuMachiMax = 8,
		-- 戦闘が決着で終わった時の、敵の将の撃破の知らせ（#182 の PM判断 2026-11-29 13:10。ObiJun.owari・ObiKanri.owari）。
		-- 待っていた撃破の知らせは捨てずに、決着の演出（勝敗の表示・勝利の会話）が画面を使う前に、1 件ずつ OwariUchitoriByo 秒
		-- ずつ出す（出ていた撃破の知らせも、残りをこの秒数までに縮める。ふだんの NoticeTime 4 秒より短く。仮の値）
		OwariUchitoriByo = 1.5,
		-- 戦闘の終わりから、撃破の知らせを出しておける秒数の上限（仮の値）。出し切れない分は出さずに捨て、勝敗の表示は、
		-- 撃破の知らせが出ている・待っている間だけ、この秒数まで待つ（余韻 Ketchaku 節の YoinSeconds がその分だけ縮む）。
		-- 締め台詞のある決着（SerifuSeconds 3.5 秒）の勝敗の表示を遅らせない値にする（ObiJun.spec.luau が確かめる）
		OwariMachiMax = 3.5,
		-- 帯が自キャラの体に掛からないかを見積もる、既定の戦闘のカメラの値（KaiwaObi.ashiOf。仮の値。カメラの距離と上下の角度は
		-- プレイヤーが変えられるので、実測でなく見込み）。AshiKyori は注視点からカメラまでの距離（Roblox の既定のズーム 12.5
		-- スタッド）、AshiTakasa は足元から体の中心（HumanoidRootPart）までの高さ（スタッド）。見下ろす角度・画角・注視点を
		-- 上へ寄せる高さは CameraView 節の SpawnPitch・FallbackFov・ChushiUe を使う。AshiAida は足元と帯の上端の間（ピクセル）
		AshiKyori = 12.5,
		AshiTakasa = 3,
		AshiAida = 8,
	},

	-- 知らせの帯（ShiraseObi.luau・ShiraseObiHyoji.luau。本人 2026-12-25「左下の情報のカード、目立たない」「色で良い情報
	-- 悪い情報分けてね」「この形で入れて」）。撃破・制圧・危機・士気・秘計・目標の知らせを、体力の枠のすぐ上に、画面の左右
	-- いっぱいの 1 行の帯で出す。秒と割合は見本で決めた値
	ShiraseObi = {
		TakasaWariai = 0.075, -- 帯の高さの、画面の高さに対する割合と、下限・上限（ピクセル）
		TakasaMin = 33,
		TakasaMax = 60,
		HosoiBai = 0.67, -- 軽い知らせの細い帯の高さの、太い帯に対する割合と、下限
		HosoiMin = 26,
		HosoiMieru = { 0.2, 0.38 }, -- 細い帯の地が見え始める所と、濃くなりきる所（画面の幅に対する割合。右は裏返し）
		MojiBai = 0.6, -- 字の大きさの、帯の高さに対する割合と、下限
		MojiMin = 13,
		FuchiBai = 0.075, -- 字の縁の太さの、帯の高さに対する割合
		SenBai = 0.045, -- 上下の線の太さの、帯の高さに対する割合
		HankakuHaba = 0.55, -- 英数字 1 字の幅の、漢字 1 字に対する割合（読む秒と、測り終えるまでの幅の見込み）
		StickWariai = 0.18, -- 操作ボタンを出している画面で、字を置かない左端（スティックの場所）の、画面の幅に対する割合
		Yohaku = 10, -- 字と、画面の端・操作ボタンの間
		Aida = 4, -- 帯を 2 本出す時の間
		Iro = {
			Yoi = {
				Ue = { 36, 82, 184 },
				Shita = { 14, 36, 102 },
				Tomei = 0.05,
				Sen = { 181, 208, 255 },
				Fuchi = { 10, 23, 64 },
				Ji = { 255, 255, 255 },
			},
			Warui = {
				Ue = { 190, 34, 24 },
				Shita = { 98, 10, 10 },
				Tomei = 0.05,
				Sen = { 255, 194, 180 },
				Fuchi = { 60, 4, 4 },
				Ji = { 255, 255, 255 },
			},
			Mokuhyo = {
				Ue = { 38, 31, 22 },
				Shita = { 14, 11, 8 },
				Tomei = 0.08,
				Sen = { 255, 200, 80 },
				Fuchi = { 18, 12, 6 },
				Ji = { 255, 227, 156 },
			},
			Futsu = {
				Ue = { 38, 34, 29 },
				Shita = { 14, 12, 10 },
				Tomei = 0.12,
				Sen = { 141, 132, 112 },
				Fuchi = { 18, 12, 6 },
				Ji = { 239, 232, 218 },
			},
		},
		-- 名前の色（味方は青・敵は赤）。TekigunWarui は、朱の帯の上の敵の名前
		NamaeIro = { Mikatagun = "#a5ccff", Tekigun = "#ffa294", TekigunWarui = "#ffc0b0" },
		HirakuByo = 0.14, -- 帯が縦に開く秒
		JiMachiByo = 0.07, -- 字が左から滑り込むまでの間・秒・ずれ（字の大きさに対する割合）
		JiByo = 0.2,
		JiZure = 1.6,
		HikariMachiByo = 0.16, -- 良い知らせの帯を光が左から右へ走るまでの間・秒・幅（画面の幅に対する割合）・濃い所の透明度
		HikariByo = 0.5,
		HikariHaba = 0.26,
		HikariTomei = 0.5,
		MatatakiByo = 0.42, -- 悪い知らせの帯が開いた後に 2 回またたく秒と、明るい時の透明度
		MatatakiTomei = 0.62,
		KieruByo = 0.25, -- 薄れながら縦に縮んで消える秒
	},

	-- 戦闘中の台詞の、左下の大きな立ち絵（背景抜きの顔）と右下の細い会話帯（KaiwaTachie.luau。#515。本人 2026-12-11
	-- 「顔が見にくくてキャラが立たない」「会話ウィンドウはもう少し透明度を上げて戦闘のじゃまにならないように」「もう少し会話
	-- ウィンドウ細くし、顔は少しだけ左に」）。割合は画面（安全な範囲）の高さに対する値。文字の大きさ・行数の上限・帯の幅の下限と
	-- 上限・名前と本文の間は KaiwaObi 節の値を使う。勝利の会話にも同じ Tsukau を使う（#542）
	KaiwaTachie = {
		Aida = 6, -- 帯の下端と体力の枠の上端の間（ピクセル）
		KaoWariai = 0.38, -- 立ち絵の一辺
		KaoSemaiWariai = 0.3, -- 帯の幅の下限（KaiwaObi.HabaMin）が入らない狭い画面だけ、立ち絵をここまで縮める（仮の値）
		HamidashiWariai = 0.046, -- 立ち絵が画面の左の外へはみ出す幅
		UsureWariai = 0.16, -- 立ち絵の下の、透明へ薄れていく部分の、一辺に対する割合（胸の切れ目を見せない）
		KasaneWariai = 0.23, -- 帯が立ち絵の右側に重なる幅の、一辺に対する割合（帯が手前）
		HabaWariai = 0.69, -- 帯の幅（955 の高さで約 660）
		TateYohakuBai = 0.45, -- 本文の上下の余白の、文字の大きさに対する割合（1 行の帯の高さ。955 で約 58）
		YokoYohakuBai = 0.5, -- 帯の中の左右の余白の、文字の大きさに対する割合
		-- 帯の地（一様な半透明の墨）と 1px の明るい縁、角の丸み。明るい地にするなら JiIro = { 232, 222, 196 }・JiTomei = 0.28、
		-- 名前は濃い赤、本文は濃い茶（遊んでから決める。#515）
		JiIro = { 16, 13, 10 },
		JiTomei = 0.5,
		FuchiIro = { 214, 204, 178 },
		FuchiTomei = 0.55,
		Kado = 3,
		-- 名前の色（軍の色。分からない話者は Ui.Color.Accent）と本文の色
		NamaeIro = { Mikatagun = { 143, 186, 255 }, Tekigun = { 255, 147, 138 } },
		HonbunIro = { 255, 255, 255 },
		-- 端末の種類ごとに、この置き方を使うか。使わない種類は今までの足元の帯（KaiwaObi）。スマホは左手の操作の範囲に
		-- 立ち絵が重なるので #515 の前の足元の帯に戻す（本人 2026-12-11。#518）。タブレットはスマホ扱いしない
		Tsukau = { Pc = true, Tablet = true, Sumaho = false },
	},

	-- 区画の景色（Keshiki.luau。空・光・霧・色・漂う粒）。KeshikiController が出撃した区画の中にいる本人の画面にだけ当てる。
	-- 値は見た目の仮で、判定には関係しない。伊賀1は台本の「夜明け前で、谷に霧が残っている」から始め、時間で少しずつ白み、
	-- 勝つと朝日になる（docs/story/iga-1.md）。日の出の向きは GeographicLatitude で北東へ寄せ、北の峠（風魔の本陣）の側を明るくする
	Keshiki = {
		-- ロビー（屋敷の庭。#338。本人 2026-12-05「屋敷の庭園みたいな」、季節は秋の紅葉）。出撃した区画の範囲の外にいる間の
		-- 景色（Keshiki.LOBBY）。秋の昼下がり: 少し傾いた暖かい日差しと薄い霞。時間でも勝ちでも進めないので、始めと終わりは
		-- 同じ姿（下の LOBBY_SUGATA）。光の効果は区画の行と同じ種類だけで、漂う粒は出さない（スマホで重くしない）。値は見た目の仮
		Lobby = {
			Hajime = LOBBY_SUGATA,
			Owari = LOBBY_SUGATA,
			JikanSusumi = 0,
			KattaByo = 10,
			Kirikae = 1.2,
			Tadayoi = {},
		},
		Iga1 = {
			-- 夜明け前。北東（峠の向こう）の空だけが白み、谷は青く沈む。篝火と灯籠の火が映える明るさ。暗すぎたので露出と
			-- 環境光を上げた（本人 2026-12-17「もう少し明るく」。始めも終わりも同じだけ）
			Hajime = {
				ClockTime = 5.98,
				GeographicLatitude = -25,
				Brightness = 2.6,
				ExposureCompensation = 0.7,
				Ambient = { 98, 96, 118 },
				OutdoorAmbient = { 162, 162, 186 },
				EnvironmentDiffuseScale = 0.8,
				EnvironmentSpecularScale = 0.5,
				Kiri = {
					Density = 0.3,
					Offset = 0.08,
					Color = { 176, 170, 196 },
					Decay = { 160, 108, 118 },
					Glare = 0.4,
					Haze = 1.7,
				},
				Iro = { Brightness = 0.04, Contrast = 0.1, Saturation = 0.05, TintColor = { 242, 240, 255 } },
				Bloom = { Intensity = 0.8, Size = 28, Threshold = 1.1 },
				SunRays = { Intensity = 0.04, Spread = 0.5 },
				Kumo = { Cover = 0.58, Density = 0.55, Color = { 128, 116, 146 } },
			},
			-- 朝日。峠の向こうから日が昇り、霧が金色に晴れる
			Owari = {
				ClockTime = 6.55,
				GeographicLatitude = -25,
				Brightness = 3,
				ExposureCompensation = 0.5,
				Ambient = { 120, 108, 106 },
				OutdoorAmbient = { 194, 174, 164 },
				EnvironmentDiffuseScale = 0.9,
				EnvironmentSpecularScale = 0.6,
				Kiri = {
					Density = 0.26,
					Offset = 0.15,
					Color = { 230, 196, 170 },
					Decay = { 220, 146, 100 },
					Glare = 1,
					Haze = 1.3,
				},
				Iro = { Brightness = 0.06, Contrast = 0.1, Saturation = 0.12, TintColor = { 255, 240, 226 } },
				Bloom = { Intensity = 0.9, Size = 30, Threshold = 1 },
				SunRays = { Intensity = 0.1, Spread = 0.6 },
				Kumo = { Cover = 0.5, Density = 0.5, Color = { 255, 200, 170 } },
			},
			JikanSusumi = 0.45,
			KattaByo = 10,
			Kirikae = 1.2,
			Tadayoi = {
				-- 戦の火の粉。北（風魔の側）からの風で南へ流れる
				{
					Name = "Hinoko",
					Texture = "rbxasset://textures/particles/sparkles_main.dds",
					Rate = 6,
					Haba = 90,
					Takasa = 30,
					Ue = 4,
					Iro = { 255, 150, 70 },
					Okisa = { 0.35, 0 },
					Toumei = { 0.1, 1 },
					Jumyo = { 4, 7 },
					Hayasa = { 1, 3 },
					Kaze = { 0, 1.2, 2.5 },
					Hikari = 1,
					Kaiten = 90,
				},
				-- 谷に残る朝の霧。足元を隠さない薄さで、地面の近くを流れる
				{
					Name = "Kiri",
					Texture = "rbxasset://textures/particles/smoke_main.dds",
					Rate = 1.5,
					Haba = 140,
					Takasa = 6,
					Ue = -6,
					Iro = { 190, 200, 225 },
					Okisa = { 26, 40 },
					Toumei = { 0.93, 1 },
					Jumyo = { 14, 20 },
					Hayasa = { 0.5, 1.5 },
					Kaze = { 0, 0, 0.6 },
					Hikari = 0,
					Kaiten = 8,
				},
			},
		},
		-- 伊賀2 の新しい配置（「伊賀の城 炎上」。#154 の PM判断 2026-11-21、本人「夜にして炎上をはっきり」）。夜の攻城戦。
		-- 青い月明かりで道・門・敵味方が読める明るさを残し（OutdoorAmbient を高めに）、城の火（部品の PointLight と炎）の赤が
		-- 映えるよう Bloom のしきい値を下げる。時間では進めず、脱出で勝つと夜明け前の薄明かりへ進む。値は見た目の仮
		Iga2Shin = {
			-- 夜。月は高く、空は煙で濁った紺。地平は城の火で赤い。暗すぎたので露出と環境光を上げた（本人 2026-12-17
			-- 「もう少し明るく」。始めも終わりも同じだけ）
			Hajime = {
				ClockTime = 0.4,
				GeographicLatitude = 20,
				Brightness = 2,
				ExposureCompensation = 0.9,
				Ambient = { 96, 104, 146 },
				OutdoorAmbient = { 146, 160, 212 },
				EnvironmentDiffuseScale = 0.6,
				EnvironmentSpecularScale = 0.4,
				Kiri = {
					Density = 0.27,
					Offset = 0.12,
					Color = { 78, 84, 122 },
					Decay = { 170, 78, 52 },
					Glare = 0.1,
					Haze = 1.6,
				},
				Iro = { Brightness = 0.06, Contrast = 0.16, Saturation = 0.08, TintColor = { 214, 224, 255 } },
				-- しきいを上げて、月明かりの当たる漆喰や石垣がにじまず、炎と窓の灯りだけがにじむようにする
				Bloom = { Intensity = 0.7, Size = 20, Threshold = 1.1 },
				SunRays = { Intensity = 0, Spread = 0.5 },
				Kumo = { Cover = 0.6, Density = 0.6, Color = { 86, 70, 84 } },
			},
			-- 脱出の後。東が白みはじめ、火の赤が引く
			Owari = {
				ClockTime = 5.3,
				GeographicLatitude = 20,
				Brightness = 2.2,
				ExposureCompensation = 0.9,
				Ambient = { 98, 100, 130 },
				OutdoorAmbient = { 158, 164, 202 },
				EnvironmentDiffuseScale = 0.7,
				EnvironmentSpecularScale = 0.45,
				Kiri = {
					Density = 0.28,
					Offset = 0.12,
					Color = { 120, 122, 156 },
					Decay = { 170, 110, 96 },
					Glare = 0.2,
					Haze = 1.5,
				},
				Iro = { Brightness = 0.06, Contrast = 0.12, Saturation = 0.06, TintColor = { 230, 232, 255 } },
				Bloom = { Intensity = 0.9, Size = 30, Threshold = 1 },
				SunRays = { Intensity = 0.02, Spread = 0.5 },
				Kumo = { Cover = 0.55, Density = 0.55, Color = { 120, 104, 124 } },
			},
			JikanSusumi = 0,
			KattaByo = 12,
			Kirikae = 1.2,
			Tadayoi = {
				-- 城から舞う火の粉。北（燃える本丸）から南へ流れる
				{
					Name = "Hinoko",
					Texture = "rbxasset://textures/particles/sparkles_main.dds",
					Rate = 12,
					Haba = 100,
					Takasa = 34,
					Ue = 6,
					Iro = { 255, 140, 60 },
					Okisa = { 0.4, 0 },
					Toumei = { 0.05, 1 },
					Jumyo = { 4, 8 },
					Hayasa = { 1, 3.5 },
					Kaze = { 0, 1.4, 2.8 },
					Hikari = 1,
					Kaiten = 90,
				},
				-- 降る灰。頭より上をゆっくり落ちる（足元と戦いを隠さない薄さ）
				{
					Name = "Hai",
					Texture = "rbxasset://textures/particles/smoke_main.dds",
					Rate = 5,
					Haba = 110,
					Takasa = 26,
					Ue = 12,
					Iro = { 170, 164, 160 },
					Okisa = { 0.5, 0.3 },
					Toumei = { 0.55, 1 },
					Jumyo = { 6, 10 },
					Hayasa = { 0.6, 1.6 },
					Kaze = { 0, -0.8, 1.2 },
					Hikari = 0,
					Kaiten = 30,
				},
			},
		},
		-- 伊賀3「甲賀の城 総攻め」（#341。本人 2026-12-05「昼から夕暮れ」）。昼に始まり、段が進むほど日が傾き、本丸の段で夕暮れ、
		-- 勝つと夕焼けの残光。進みの元は段（DanSusumi）で、時間では進まない。値は見た目の仮（画面で合わせる前）
		-- - 日の向き: GeographicLatitude を北半球の高めにして、日を南（本陣の側）から西へ回す。南の本陣から北の城を見ると、
		--   天守・櫓・石垣の南と西の面に日が当たり、影は北東へ伸びる（天守が逆光にならない）。天守（北東）の後ろの空は
		--   日の反対側で、夕暮れでも橙に焼けきらないので、炎が空に溶けない
		-- - 夕暮れの明るさ: 本丸の段（進み 0.9）は ClockTime 17.3（日の入り 18 の前。日はまだ地平の上）。外の環境光を落とし
		--   すぎず、敵・予兆・名札が読める明るさを残す。霧は伊賀1 より薄い
		-- - 炎: Bloom のしきいを夕暮れへ向けて下げ、炎と照り返しだけがにじむようにする。炎の色と照り返しの基準は Honoo
		Iga3 = {
			-- 昼。高い日が南から差し、空は青く、遠くは薄く霞む
			Hajime = {
				ClockTime = 12.8,
				GeographicLatitude = 55,
				Brightness = 3,
				ExposureCompensation = 0.1,
				Ambient = { 92, 96, 104 },
				OutdoorAmbient = { 150, 156, 168 },
				EnvironmentDiffuseScale = 0.9,
				EnvironmentSpecularScale = 0.6,
				Kiri = {
					Density = 0.2,
					Offset = 0.2,
					Color = { 198, 212, 228 },
					Decay = { 150, 170, 190 },
					Glare = 0.2,
					Haze = 1.2,
				},
				Iro = { Brightness = 0.01, Contrast = 0.1, Saturation = 0.1, TintColor = { 255, 250, 242 } },
				-- 昼は、日の当たる漆喰がにじまないしきい
				Bloom = { Intensity = 0.5, Size = 24, Threshold = 1.3 },
				SunRays = { Intensity = 0.04, Spread = 0.6 },
				Kumo = { Cover = 0.45, Density = 0.4, Color = { 255, 255, 255 } },
			},
			-- 夕焼けの残光。日は西南西の地平のすぐ上、雲は茜、霧は橙に焼ける。値は Studio で本丸の段の画を見て決めた（#341。
			-- 17.3 時・薄い橙だと空が青いままで夕暮れに見えなかった。17.6 時を過ぎると空が橙に変わる）
			Owari = {
				ClockTime = 17.85,
				GeographicLatitude = 55,
				Brightness = 2,
				ExposureCompensation = 0.2,
				Ambient = { 104, 72, 72 },
				OutdoorAmbient = { 184, 122, 100 },
				EnvironmentDiffuseScale = 0.8,
				EnvironmentSpecularScale = 0.5,
				Kiri = {
					-- 濃さは伊賀1（スマホの基準）を越えない。橙は色と Haze で出す
					Density = 0.26,
					Offset = 0.2,
					Color = { 240, 140, 90 },
					Decay = { 230, 96, 52 },
					Glare = 1,
					Haze = 2.4,
				},
				Iro = { Brightness = 0, Contrast = 0.16, Saturation = 0.18, TintColor = { 255, 212, 180 } },
				Bloom = { Intensity = 0.85, Size = 28, Threshold = 1.05 },
				SunRays = { Intensity = 0.12, Spread = 0.7 },
				Kumo = { Cover = 0.6, Density = 0.5, Color = { 255, 150, 105 } },
			},
			JikanSusumi = 0,
			KattaByo = 12,
			Kirikae = 1.2,
			SusumiMoto = "Dan",
			-- 段ごとの進み（ClockTime は 12.8 + 5.05 × 進み。開戦 12.8 → 奇襲 13.3 → 攻城 14.0 → 三の丸 14.9 → 奥曲輪 15.7 →
			-- 二の丸 16.5 → 本丸 17.65。勝つと 17.85。本丸は空が橙に変わる 17.6 時を過ぎた所に置く）
			DanSusumi = {
				Kaisen = 0,
				Kishu = 0.1,
				Kojo = 0.24,
				Sannomaru = 0.42,
				Okukuruwa = 0.58,
				Monban = 0.58, -- 門番のイズナと戦う間は、奥曲輪の日のまま（Iga3Chikei.HI）
				Ninomaru = 0.74,
				Honmaru = 0.96,
			},
			-- 段が進んだとき、日がゆっくり傾いて見える速さ（段 1 つぶんの 0.16 で約 5 秒）
			SusumiByo = 30,
			Tadayoi = {
				-- 城から舞う火の粉。昼は出さず、夕暮れへ向けて増える。北（燃える城）から南へ流れる
				{
					Name = "Hinoko",
					Texture = "rbxasset://textures/particles/sparkles_main.dds",
					Rate = 0,
					RateOwari = 10,
					Haba = 100,
					Takasa = 34,
					Ue = 6,
					Iro = { 255, 190, 110 },
					Okisa = { 0.4, 0 },
					Toumei = { 0.05, 1 },
					Jumyo = { 4, 8 },
					Hayasa = { 1, 3.5 },
					Kaze = { 0, 1.4, 2.8 },
					Hikari = 1,
					Kaiten = 90,
				},
			},
			-- 夕焼けの空（橙）より白っぽく明るい炎と、壁・地面への橙の照り返し（#341 の本文。#348・#345 が読む）
			Honoo = {
				Shin = { 255, 244, 204 },
				Naka = { 255, 176, 72 },
				Saki = { 214, 64, 28 },
				Hinoko = { 255, 200, 110 },
				Kata = { { 255, 170, 60 }, { 255, 120, 40 }, { 255, 200, 90 }, { 255, 236, 170 } },
				Terikaeshi = { Color = { 255, 168, 88 }, Range = 16, RangeOkisa = 12, Brightness = 2.6 },
			},
		},
		-- 伊賀4「雑賀の山の決戦」（#401。本人 2026-12-07「マップの品質はこれまでと比べて最高潮に」「ライティングとか、いろんな面で
		-- こだわって」）。朝の重い曇り空 → 雨乞いが通ると雨と雷 → 勝つと雲が切れて午後の日が差す。進みの元は段（DanSusumi）で、
		-- 時間では進まない。値は見た目の仮（画面で合わせる前。合わせ方は README の「区画の景色」）
		-- - 天気の持ち方: 重い曇り空は行の姿（Hajime）そのもので、天気の状態は晴れ（Hare）のまま始める。天気の状態は「雨が
		--   降っているか」のための状態で、雨（Ame。最後の祈りが済んだ時）は下の Tenki の変え方をこの行の姿に掛ける。雨乞いに
		--   失敗した回（雨なしの決戦）は天気が変わらないので、曇りの姿のまま段で進み、勝った時に初めて雲が切れる
		-- - 霧: 本陣から北の本山（両の肩 730〜1000 先、背の峰 1300〜1570 先）が空に溶けない濃さ。プレースの元の霧（濃さ 0.3）で
		--   「500 先は青くかすんで見え、730〜1000 先は空に溶ける」（#400 の 2026-12-08 の画）ので、霞み方が濃さ × 距離で決まると
		--   見て、1000 先が「0.3 の 500 先」と同じになる 0.15 を目安に、その少し下の 0.14 から始める（伊賀3 の昼は 0.2）。
		--   雨の中でも、730 先の肩が「0.3 の 500 先」より霞まない（0.3 × 500 ÷ 730 = 0.205 まで。検査が見張る）。Offset は伊賀3（0.2）より
		--   上げて、遠くの山を空の前に輪郭で残す（公式の説明の向き。画面では未確認なので 0.2・0.3・0.45 を見比べる）
		-- - 日の向き: 緯度は伊賀3 と同じ 55（日は南の本陣の側を低く回る。真昼でも高さ 35 度）。朝は東南東の低い日（9.2 時で
		--   高さ約 25 度）で、南の本陣から北の本山を見上げると、山肌の東と南の面に日が当たり、谷と西の面が影になって山の
		--   重なりが出る。西の尾根から平野を見下ろすと逆光で、東の山（狐白の陣）が影の塊になる。東の山の影が平野の東へ
		--   伸びる（高さ 190 の背の山で約 400）。勝った後は雨上がりの西日（17.7 時。Roblox の空は 17.6 時を過ぎて橙になる。
		--   #401 の PM判断 2026-12-09 17:10）で、切れた雲の間から低い日と光の筋が差す
		-- - 色: 伊賀3（暖かい白 → 橙）と変えて、彩度を落とした青緑の鉄の色（濡れた杉と硝煙）から、雨上がりの淡い金へ
		Iga4 = {
			-- 高い草の上でも敵の型の外周を読めるよう、出撃時から縁だけを足す（#535）
			Yocho = { Kara = 0, Made = 0, Futosa = 1, Akarusa = 1, Fuchi = 1 },
			-- 朝の重い曇り空。日は雲の向こうで弱く、山は青緑に霞んで重なる
			Hajime = {
				ClockTime = 9.2,
				GeographicLatitude = 55,
				Brightness = 1.9,
				ExposureCompensation = 0.15,
				Ambient = { 86, 94, 100 },
				OutdoorAmbient = { 142, 152, 160 },
				EnvironmentDiffuseScale = 0.75,
				EnvironmentSpecularScale = 0.45,
				Kiri = {
					Density = 0.14,
					Offset = 0.3,
					Color = { 172, 184, 190 },
					Decay = { 112, 128, 140 },
					Glare = 0.15,
					Haze = 1.5,
				},
				Iro = { Brightness = 0, Contrast = 0.14, Saturation = -0.14, TintColor = { 228, 238, 236 } },
				-- 曇りの下で、銃口の火と祭壇の灯だけがにじむしきい
				Bloom = { Intensity = 0.55, Size = 24, Threshold = 1.15 },
				SunRays = { Intensity = 0, Spread = 0.6 },
				Kumo = { Cover = 0.9, Density = 0.8, Color = { 150, 154, 164 } },
			},
			-- 勝った後。雲が切れて、西日が濡れた山と平野に差す（空が橙）。霧は薄く金色に光り、光の筋が出る
			Owari = {
				ClockTime = 17.7,
				GeographicLatitude = 55,
				Brightness = 3.1,
				ExposureCompensation = 0.15,
				Ambient = { 96, 98, 100 },
				OutdoorAmbient = { 164, 166, 162 },
				EnvironmentDiffuseScale = 0.9,
				EnvironmentSpecularScale = 0.7,
				Kiri = {
					Density = 0.11,
					Offset = 0.3,
					-- 雨の止んだ後の西日（#401 の PM判断 2026-12-09 17:10）。緯度 55 の 17.7 時は空が暗い青なので、伊賀3 の
					-- 夕暮れと同じく霧・色調・雲の色で橙を出す（濃さは変えない）
					Color = { 240, 150, 100 },
					Decay = { 226, 108, 60 },
					Glare = 1,
					Haze = 2.2,
				},
				Iro = { Brightness = 0.02, Contrast = 0.14, Saturation = 0.14, TintColor = { 255, 218, 188 } },
				Bloom = { Intensity = 0.85, Size = 30, Threshold = 1.02 },
				SunRays = { Intensity = 0.22, Spread = 0.8 },
				Kumo = { Cover = 0.52, Density = 0.55, Color = { 255, 168, 120 } },
			},
			JikanSusumi = 0,
			KattaByo = 14,
			Kirikae = 1.2,
			SusumiMoto = "Dan",
			-- 段ごとの進み（ClockTime は 9.2 + 8.5 × 進み。着陣 9.2 → 最後の祈り 10.9）。戦いの間は進みを半分までに抑えて
			-- 曇りを保ち、勝った時に雲が大きく切れる。表に無い段（6 段から先。#406・#415 が足す）は前の段の値のままなので、
			-- 足す時にここへ 1 行ずつ書く（見込みは 6 段 0.26・7 段 0.32・8 段 0.38・9 段 0.44・10 段 0.5 = 午後の 13.45 時）
			DanSusumi = {
				Chakujin = 0,
				Monomi = 0.04,
				Yodo = 0.08,
				Kayaku = 0.12,
				Tomoshibi = 0.16,
				Inori = 0.2,
				-- 6 段は弁天（#501。柵が開いて中の柵の弁天）→ 平野の柵 3 つ
				Benten = 0.23,
				Uchu = 0.26,
				Yamazeme = 0.32,
				Chufuku = 0.38,
				-- 9 段・追撃・10 段（#415）。決着で午後の 13.45 時。勝つと KattaByo 秒で終わりの姿（雲が切れて西日）へ
				Uragiri = 0.44,
				Tsuigeki = 0.47,
				Kessen = 0.5,
			},
			-- 段が進んだとき、日と雲がゆっくり動いて見える速さ（段 1 つぶんの 0.04 で約 1 秒）
			SusumiByo = 30,
			Tadayoi = {
				-- 山から平野へ下りる霧。足元を隠さない薄さで、地面の近くを北から南へ流れる。晴れるほど減る（伊賀1 の霧と
				-- 同じ作り。粒の数は伊賀3 の火の粉より少ない）
				{
					Name = "Kiri",
					Texture = "rbxasset://textures/particles/smoke_main.dds",
					Rate = 1.6,
					RateOwari = 0.5,
					Haba = 150,
					Takasa = 8,
					Ue = -5,
					Iro = { 196, 206, 212 },
					Okisa = { 28, 44 },
					Toumei = { 0.93, 1 },
					Jumyo = { 14, 20 },
					Hayasa = { 0.5, 1.5 },
					Kaze = { 0.4, 0, 0.6 },
					Hikari = 0,
					Kaiten = 8,
				},
			},
			-- 天気の変え方（#404。この行の姿に掛ける）。共通の変え方（Tenki 節の Kae）は霧を 0.14 濃くするので、ここでは山が
			-- 消えない足し方にする。雲の下限（KumoCover・KumoDensity）は Hajime の雲より低く置く: 戦いの間は Hajime の厚い雲が
			-- そのまま残り、雨のまま勝っても Owari で雲が切れて見える（雨を止めるかは段の側が決める）
			Tenki = {
				-- 雨（最後の祈りが済んだ後）。空は鉛色に沈み、霧は青く濃くなる。銃口の火が消えるぶん、灯と雷だけが光る
				Ame = {
					Akarusa = 0.55,
					Roshutsu = -0.2,
					Ambient = 0.9,
					Kankyo = 0.85,
					KiriDensity = 0.04,
					KiriHaze = 0.5,
					KiriGlare = 0.5,
					-- 終わりの霧が西日の橙（#401）でも雨の霧は青い側に残るよう、強めに寄せる
					KiriIro = { 112, 128, 152 },
					KiriMaze = 0.8,
					Saido = -0.1,
					Contrast = 0.04,
					Tint = { 204, 218, 232 },
					TintMaze = 0.7,
					Bloom = 0.9,
					SunRays = 0.5,
					KumoCover = 0.6,
					KumoDensity = 0.75,
					KumoIro = { 84, 90, 102 },
					KumoMaze = 0.7,
				},
				-- 曇り（今の段の表は使わない。窓口の SetTenki kumori と、雨乞いの失敗で天気を曇りへ切り替える場合のための姿）。
				-- 硝煙が空に溜まったような黄土の濁り。雨ほど暗くしない
				Kumori = {
					Akarusa = 0.8,
					Roshutsu = -0.08,
					Ambient = 0.95,
					Kankyo = 0.9,
					KiriDensity = 0.02,
					KiriHaze = 0.3,
					KiriGlare = 0.6,
					KiriIro = { 150, 142, 124 },
					KiriMaze = 0.35,
					Saido = -0.06,
					Contrast = 0.04,
					Tint = { 236, 228, 210 },
					TintMaze = 0.5,
					Bloom = 1,
					SunRays = 0.3,
					KumoCover = 0.7,
					KumoDensity = 0.8,
					KumoIro = { 110, 104, 98 },
					KumoMaze = 0.6,
				},
			},
		},
	},

	-- 効果音。素材は Sounds.luau の登録表にあり、SoundPlayer.luau が鳴らす
	Sound = {
		-- 効果音ごとの音量（Sound.Volume）。登録表の名前ごとに置く。Guard 以降は音を聞いて合わせる前の仮の値
		Volume = {
			Swing = 0.5,
			Hit = 0.6,
			ChargeKogeki = 0.25, -- 出だしの音。重い当たりの音（Meichu.Omoi）より小さくする（本人 2026-12-25）
			Ougi = 0.8,
			Hurt = 0.7,
			Confirm = 0.5,
			Cancel = 0.5,
			Guard = 0.6,
			GuardCounterSeiko = 0.8, -- 仮。ガードの金属音（Guard 0.6）より前に出す。まだ誰も聞いていない
			-- 閃きの案の成功音の代役（長く響く刃物の音）。Studio で測った山が、ガードの金属音（0.6）の山を少し上回る音量。まだ誰も聞いていない
			GuardCounterSeikoNagai = 1,
			KinkyuKaihi = 0.5,
			Down = 0.7, -- 被弾（Hurt）と同じ大きさ
			Seiatsu = 0.6,
			Kanraku = 0.6,
			HikeiHatsudo = 0.6,
			-- 出撃の幕（#605）。仮。まだ誰も聞いていない
			Shutsujin = 0.9,
			ShojiShimaru = 0.7,
			ShojiHiraku = 0.5,
			Cursor = 0.4, -- 続けて何度も鳴るので、決定と取り消し（0.5）より下げる
			-- 見せ場の音（#638）。PlaybackLoudness × 音量で、軽い当たり（62）・重い当たり（107）・戦闘の曲（伊賀1 で 93）に合わせた。
			-- まだ誰も聞いていない。たまった音は軽い当たりより小さく、満タンは同じくらい。最後の一撃の圧は、同時の重い当たりより
			-- 小さく重ねる
			OugiTama = 0.28,
			OugiMantan = 0.35,
			OugiShime = 0.28,
			-- 敵将の討ち取り。重い当たり（107）と同じくらい。撃破の歓声が後ろに重なる
			UchitoriIssen = 0.28,
			-- 結果の画面。この時の曲は戦闘より小さい（43）ので、評価の印（81）を曲の倍、ほかは曲より小さくする
			KekkaMaku = 0.15,
			KekkaKazoe = 0.15,
			KekkaTome = 0.18,
			KekkaKomoku = 0.11,
			KekkaHanko = 0.18,
			KekkaFuda = 0.14,
			-- 疾走。何度も入り直すので、踏み込みは武器の振りより小さく、風はごく小さくする
			ShissouHajime = 0.14,
			ShissouKaze = 0.3,
			-- 人物ごとの奥義の音（#638）。体の所から鳴るので、カメラの距離で半分ほどになる。最後の山は、同時の重い当たりより小さい
			OugiKaton = 0.26,
			OugiDokushuriken = 0.28,
			OugiOdenta = 0.28,
			OugiKinton = 0.24, -- 輪と払いの金属の音（KintonMitame.otoOf）が重なる
			OugiHyakutoso = 0.29,
			OugiKyubi = 0.26,
			OugiDoshoku = 0.26,
			OugiRiri = 0.26,
			-- 手裏剣（刃）・巻物・護符・絵筆・太極拳。振りは軽い当たり、チャージは重い当たりより小さい。刃の振りは一番多く鳴るので少し下げる
			ShurikenSwing = 0.15,
			-- チャージの溜め（全部の武器種で共通）と、刃の放つ音（2026-12-27）
			ChargeTame1 = 0.3,
			ChargeTame2 = 0.3,
			ChargeTame3 = 0.3,
			ShurikenHanatsu1 = 0.34,
			ShurikenHanatsu2 = 0.34,
			MakimonoSwing = 0.17,
			MakimonoChargeKogeki = 0.29,
			GofuSwing = 0.2,
			GofuChargeKogeki = 0.29,
			EfudeSwing = 0.17,
			EfudeChargeKogeki = 0.24,
			TaikyokuSwing = 0.17,
			TaikyokuChargeKogeki = 0.26,
			DokuFuri = 0.16,
			DokuFuriOo = 0.27,
			-- 武器種ごとの攻撃の音（#138）。音を聞いて合わせる前の仮の値。振りは軽い当たりの音、チャージの出だしは重い当たりの音より
			-- 小さくする（素材の大きさが違うので、値でなく PlaybackLoudness × 音量で比べる。本人 2026-12-25）
			KatanaSwing = 0.22,
			KatanaChargeKogeki = 0.24,
			KatanaHit = 0.5,
			ZanbatoSwing = 0.15,
			TousekiHanatsu = 0.5,
			ZanbatoChargeKogeki = 0.25,
			ZanbatoHit = 0.55,
			DokuSwing = 0.4,
			DokuHit = 0.45,
			-- 門・橋の爆破・鬨の声・強敵の登場（#673〜#675）。本人が聴く前の仮の値。橋と鬨の声は HashiOchi 節の Miseba.Oto の Onryo で鳴らす
			MonHiraku = 0.7,
			KyotekiDeru = 0.7,
			-- イベントシーンの芝居の音（#687）。曲を絞った静かな場面で鳴る。足音は目立たない小ささに保つ（本人 2026-12-29）。
			-- つかむ音と刀の音は、本人が聴く前の仮の値
			AshiShizuka1 = 0.1,
			AshiShizuka2 = 0.1,
			AshiKakekomi = 0.13,
			UdeTsukamu = 0.6,
			KatanaSageru = 0.25,
			-- ロビーの庭の環境音（#338）。音を聞いて合わせる前の仮の値。BGM の邪魔をしないよう、ロビーの曲（Bgm 節の
			-- Volume.Lobby）より小さくする。水と鳥は鳴り続けるので特に小さく、鹿威しは時々の一打なので少し前に出す
			NiwaMizu = 0.1,
			NiwaTori = 0.08,
			NiwaShishiodoshi = 0.24,
			-- 天気の音（#404）。音を聞いて合わせる前の仮の値。雨は降っている間ずっと鳴るので、戦闘の曲（Bgm 節の
			-- BattleByStage）より小さくする。雷は雨へ切り替わる時の 2 回だけなので前に出す
			TenkiAme = 0.22,
			TenkiKaminari = 0.7,
		},
		-- 効果音ごとの鳴らし始めの位置（素材の先頭からの秒。Sound.TimePosition）。素材の頭の無音を飛ばしたい効果音だけ、登録表の
		-- 名前で置く（無い名前は先頭から鳴らす）。SoundPlayer の playAt と playUi の両方で効く（Sounds.hajimeOf）
		Hajime = {
			-- ダウン（Body Fall Dirt 4）は先頭から約 1.15 秒が無音で、倒れる音の山が 1.20 秒にある。刃の骨の体はダウンの 0.42 秒後に
			-- 床に着くので、山がそこへ来るように 0.78 秒から鳴らす（#138 の PM判断 2026-10-30。2026-10-30 の Studio で測った値。
			-- 前は先頭から鳴らし、起き上がりの終わりの頃に音が鳴っていた）
			Down = 0.78,
			-- 頭の無音を飛ばす（#138。2026-11-02 の Studio で PlaybackLoudness を測った。カッコは先頭からの山の秒）。
			-- 命中と被弾は当たった瞬間に鳴らす。前は刀の命中が約 0.2 秒、被弾が約 0.18 秒遅れて聞こえた
			KatanaHit = 0.17, -- 0.20 から音が立ち上がる（0.24）
			Hurt = 0.17, -- 0.05 に小さな音、本体は 0.19（0.19）
			-- 斬馬刀のチャージ攻撃の唸りは 0.45 秒まで小さく、FuriMae のまま先頭から鳴らすと判定の 0.3 秒後に来た。
			-- 判定の時刻に 0.60（山へ上がる途中）が来るように鳴らす
			ZanbatoChargeKogeki = 0.44, -- 0.53 から音が立ち上がる（0.77）
			HikeiHatsudo = 0.62, -- 0.65 まで無音（1.29）
		},
		-- 効果音ごとの届く距離（小さくなり始める・聞こえなくなる。スタッド）。無い名前は下の共通の距離。門と橋は離れた所で戦っている間に
		-- 動くので遠くまで届かせ、鬨の声と強敵の登場は戦場のどこでも聞こえるようにする
		Todoku = {
			MonHiraku = { 40, 320 },
			HashiDoukasen = { 60, 320 },
			HashiBakuhatsu = { 150, 700 },
			HashiOreru = { 150, 700 },
			HashiMizu = { 120, 500 },
			TokiNoKoe = { 250, 1200 },
			KyotekiDeru = { 200, 900 },
		},
		RollOffMinDistance = 10, -- 戦闘の効果音が小さくなり始める距離（スタッド）
		RollOffMaxDistance = 150, -- 戦闘の効果音が聞こえなくなる距離（スタッド）
		HitInterval = 0.06, -- 上忍の攻撃が下忍に当たった音（Hit）を続けて鳴らす最短の間隔（秒）。まとめて当てたときに重ならないように
		-- プレイヤーの攻撃が敵に当たった音（MeichuOto.luau。鳴らすのはクライアントの MeichuOtoController）。Karui と Omoi は当てた本人に
		-- 鳴らす軽い音と重い音の音量（距離で小さくならない）、HokaKarui と HokaOmoi はほかの人の当たりの音量（当てた人の所から鳴り、
		-- 距離で小さくなる）。Kankaku と KankakuOugi は軽い音を続けて鳴らす最短の秒（奥義は多段なので広げる）、HokaKankaku はほかの人の
		-- 軽い音をまとめた最短の秒、OmoiNoAto は重い音の後に軽い音を鳴らさない秒。Ninzu は判定 1 つで Kazu 体以上に当てたときに足す dB、
		-- OugiDb は奥義の途中の軽い音に足す dB。HayasaYure は鳴らすたびに速さ（高さ）を変える幅、Uchi は軽い音を打撃にする武器種
		Meichu = {
			Karui = 0.18,
			Omoi = 0.28,
			HokaKarui = 0.06,
			HokaOmoi = 0.1,
			HokaKankaku = 0.15,
			Kankaku = 0.07,
			KankakuOugi = 0.11,
			OmoiNoAto = 0.1,
			OugiDb = -3,
			Ninzu = { { Kazu = 5, Db = 1 }, { Kazu = 15, Db = 2 } },
			HayasaYure = { Karui = 0.05, Omoi = 0.03 },
			Uchi = { Zanbato = true, Taikyoku = true },
		},
		-- 振りかぶりの長い武器種の振り音（Swing・ChargeKogeki）を、最初の判定のこの秒数前に鳴らす（#141。読み直しの指摘。行動の始めに
		-- 鳴らすと、金鬼の1段目で音が判定の 0.5 秒前に来た）。表に無い武器種（発生の短い刃）は行動の始めのまま。
		-- 音を聞いて合わせる前の仮の値。甲賀の 4 つの振りの音と酉花のチャージの音は、頭から 0.09〜0.1 秒に山がある
		FuriMae = {
			Katana = 0.1,
			Zanbato = 0.16,
			Makimono = 0.12,
			Gofu = 0.12,
			Efude = 0.12,
			Taikyoku = 0.12,
			Doku = 0.12,
		},
		-- 溜めのあるチャージ攻撃の専用の音（2026-12-27 本人「無双のチャージは専用のSE」）。チャージの音の代わりに、押した瞬間からせり上がる
		-- 溜めの音と、当たる瞬間に山の来る放つ音を鳴らす。溜めの間に行動が替われば溜めの音を止める。溜めの音は「チャージが出る」の合図
		-- なので全部の武器種で共通にし（本人 2026-12-27）、武器の違いは放つ音で出す。刃のほかの放つ音は、今までのチャージの音
		-- （Yama は FuriMae と同じ）
		Tame = {
			Oto = { "ChargeTame1", "ChargeTame2", "ChargeTame3" },
			Yama = 0.45,
			Hanatsu = {
				Shuriken = { Oto = { "ShurikenHanatsu1", "ShurikenHanatsu2" }, Yama = 0.07 },
				Katana = { Oto = { "KatanaChargeKogeki" }, Yama = 0.1 },
				Zanbato = { Oto = { "ZanbatoChargeKogeki" }, Yama = 0.16 },
				Doku = { Oto = { "DokuFuriOo" }, Yama = 0.12 },
				Makimono = { Oto = { "MakimonoChargeKogeki" }, Yama = 0.12 },
				Gofu = { Oto = { "GofuChargeKogeki" }, Yama = 0.12 },
				Efude = { Oto = { "EfudeChargeKogeki" }, Yama = 0.12 },
				Taikyoku = { Oto = { "TaikyokuChargeKogeki" }, Yama = 0.12 },
			},
		},
		-- 右上の戦況報告の良報（Seiatsu）・悪報（Kanraku）の音を続けて鳴らす最短の間隔（秒。判断は HokokuOto.luau）。同じ系統は
		-- この間に1回まで、悪報の後は良報も、秘計の発動の音（HikeiHatsudo）の後は両方とも鳴らさない。#138 の PM判断（10/22）の
		-- 仮の 0.8 で、音を聞いて決めた値ではない
		HokokuKankaku = 0.8,
		-- 環境音（#338。場面ごとの表は Sounds.luau の kankyo）。Fade は場面が変わったときに上げきる・下げきる秒（BGM の
		-- FadeTime と同じ）。Kankaku は時々鳴らす音の、次に鳴らすまでの秒の下限と上限（鹿威しは水がたまって落ちるまでの間）
		Kankyo = {
			Fade = 1.5,
			Kankaku = { NiwaShishiodoshi = { 14, 24 } },
		},
	},

	-- 再起できない敵将の最終撃破（討ち取り）の演出（#138 の PM判断 2026-10-23 20:10）。右上の「{名前}を撃破！」に専用の短い音を
	-- 添え、撃破したプレイヤーのキャラクターに「敵将、討ち取った！！」を言わせる。判断は Uchitori.luau（台詞）と HokokuOto.luau
	-- （音）、鳴らすのはクライアントの HokokuOtoKanri、台詞を出すのはサーバーの UchitoriService。どれも音を聞いて決める前の仮の値
	Uchitori = {
		-- 専用の短い金属音。新しい素材は足さず、Sounds.luau に登録済みの Guard（盾を剣で打つ金属音）を、Guard の登録と音量
		-- （Sound 節の Volume）を変えずに、この速さと音量で鳴らす（撃破の演出の音と同じ書き方）
		Oto = { Sound = "Guard", Speed = 1, Volume = 0.6 },
		SerifuDelay = 0.6, -- 撃破の知らせ（と専用の音）から、撃破したプレイヤーのキャラクターの台詞を出すまでの秒数（音の後に出す）
		-- 討ち取りの台詞を出す最短の間隔（秒）。この間の最終撃破は台詞を1本にまとめる（同時の撃破で同じ台詞を重ねず、戦闘中の
		-- 台詞の順番待ちに積まない）。戦闘中の台詞を出しておく秒数（Serifu 節の BattleTime）と同じ
		SerifuMatome = 5.5,
	},

	-- 無双乱舞の発動音（#138 の PM判断 2026-11-03 15:41。MusouOto.luau）。Id は OtoLogic の「シャキーン04-2（短）」を Roblox に音として
	-- 登録したアセット ID で、登録するまで nil（プレイヤーの奥義は今までの音のまま、敵将の型は鳴らさない）。変えたら Config.spec.luau の
	-- スナップショットにも同じ値を書く。Volume は今までの奥義の音（Sound 節の Volume の Ougi）と同じで、聞いて決めた値ではない
	MusouOto = {
		-- 2026-11-04 に本人の依頼で登録（yhei_hei。Onoma-Syakiin04-2(Short)）
		Id = 87007318225151,
		Volume = 0.8,
		-- 素材の頭の無音を飛ばす秒（2026-12-25 に Studio の PlaybackLoudness で測った。0.11 秒から音が出る）。押した瞬間に鳴らす（#642）
		Hajime = 0.09,
	},

	-- 棍棒の接地音（#138 の PM判断 2026-11-04 07:34。TatakiOto.luau）。Id は本人の添付音（OtoLogic の「大砲01-1」Cannon01-1.mp3）を Roblox に登録したアセット ID で、
	-- nil にすると Daiyaku の登録済みの音で代える。Hajime は素材の頭の無音を飛ばす秒（2026-11-04 に ffmpeg の RMS で測った。0.05 秒から音が立つ）。
	-- 音量は無双の発動音と同じ仮の値で、本物の音はまだ誰も聞いていない
	TatakiOto = {
		-- 2026-11-04 に本人の依頼で登録（yhei_hei。Cannon01-1）
		Id = 80194997072859,
		Volume = 0.8,
		Hajime = 0.04,
		Daiyaku = "ZanbatoHit",
	},

	-- 叩きつける型で棍棒の先を地面へ届かせる（Settchi.luau と SettchiController。#108 の PM判断 2026-11-04 07:34。見た目の仮の値で、判定には関係しない）。
	-- Mae は判定の前に手首を回し始める秒、Ato は保つ秒、Modori は戻す秒、Uki は棍棒の先の中心を地面から浮かせる高さ（先の太さの半分）
	Settchi = {
		Mae = 0.08,
		Ato = 0.3,
		Modori = 0.25,
		Uki = 0.35,
	},

	-- 敵将の型の当たりの音（KataOto.luau。#138）。AtariKankaku は 1 体の型が続けて当てたときに当たりの音を鳴らす最短の秒。
	-- カルマの型の音は Kata 節の型の Oto に書く。登録済みの音をプレイヤーの攻撃の音より下げて流用し（鎌 KatanaSwing、蹴り Swing、鎖 ChargeKogeki、
	-- 回しと無双の 1 周 KinkyuKaihi、瞳術の閃き DokuSwing）、回しと無双は 1 周ごとに鳴るのでさらに下げる（群れの中で飽和させない）。音を聞いて合わせる前の仮の値
	KataOto = {
		AtariKankaku = 0.2,
	},

	-- 祝賀・良報の短い歓声（#138 の PM判断 2026-10-30。本人の「良いことが起きた時のチャキーンを短い歓声へ。長ければ切る」）。
	-- 敵将の最終撃破・自分の軍の拠点の制圧・右上の良報の音と、撃破数の節目の音（#182 の PM判断 2026-10-31 09:24）を、
	-- OtoLogic の「Cheer-Crowd02-3(Short)」（約 4.885 秒）の一部に替える。
	-- 場面と計算は Kanki.luau、鳴らすのはクライアントの KankiKanri。区間とフェードは PM判断の仮の比較区間（0.35〜2.2 秒、末尾
	-- 0.2〜0.3 秒のフェード）で、音量は Studio で測った大きさを替える前の法螺貝にそろえた。どれも実聴で決めた値ではない
	Kanki = {
		-- 素材を Roblox に音として登録したアセット ID。nil にすると、どの場面も今までの音（金属音・法螺貝）に戻り、タイトルの
		-- クレジットも出さない。変えたら Config.spec.luau のスナップショットにも同じ値を書く。
		-- 2026-10-30 に本人が「Cheer-Crowd02-3(Short).mp3」（公式ページの MP3 の zip の Short。切らずに）を登録した
		Id = 122653341021654,
		-- 場面ごとの、素材の中の鳴らし始めの位置（Hajime）・鳴らす長さ（Nagasa）・末尾で音量を 0 へ下げる秒数（Fade。鳴らす長さの
		-- 内）・音量（Volume）。出来事が大きいほど長く大きくする（#638 の PM判断 2026-12-25。前は全部 1.85 秒・0.5）。
		-- 実聴で決めた値ではない。2026-10-30 の Studio で測った登録した素材（4.84 秒）は、0.2 秒まで無音で 0.6〜1.4 秒に山（PlaybackLoudness 最大 320）があり、2.2 秒で山の 1/6 ほど（52）
		-- まで下がる。音量は、音量 0.6 で区間を鳴らすと平均 147 と今までの法螺貝（Seiatsu、平均 116）より大きかったので、0.5（平均
		-- 約 122）にそろえた
		Bamen = {
			Uchitori = { Hajime = 0.35, Nagasa = 2.5, Fade = 0.7, Volume = 0.5 }, -- 敵将の撃破（前は Uchitori 節の Oto）
			Seiatsu = { Hajime = 0.35, Nagasa = 1.85, Fade = 0.4, Volume = 0.44 }, -- 自分の軍の拠点の制圧（前は法螺貝）
			Ryoho = { Hajime = 0.35, Nagasa = 1.2, Fade = 0.4, Volume = 0.34 }, -- 上忍の軍団の知らせの良報（前は法螺貝）
			-- 撃破数の節目（100ごと・500ごと・1000ごと。前は GekihaEnshutsu 節の Oto の Fushime）
			Fushime = { Hajime = 0.35, Nagasa = 1.2, Fade = 0.4, Volume = 0.34 },
			FushimeOo = { Hajime = 0.35, Nagasa = 2.5, Fade = 0.7, Volume = 0.5 },
			FushimeSen = { Hajime = 0.35, Nagasa = 3.4, Fade = 1.2, Volume = 0.55 },
			-- 勝ちの帯。決着のジングルに重ねるので、撃破より小さく、素材の終わりまで長く
			Shouri = { Hajime = 0.2, Nagasa = 4.6, Fade = 2, Volume = 0.36 },
		},
		-- 素材の読み込みに失敗・未完の時の読み直し（KankiKanri。#519）。Kaisu 回まで、Aida 秒ごとに PreloadAsync を投げ直す。
		-- OkureMax 秒待っても鳴り始めなければ、試し終えていても読み直しを始め直す（スマホは回線が遅く、1 回では間に合わないことがある）
		Yomikomi = { Kaisu = 10, Aida = 3 },
		-- 読み込む前に頼まれた歓声が、鳴り始めるのを待つ秒数。過ぎたら鳴らさない（出来事から遅れた歓声を出さない）。仮の値
		OkureMax = 1.5,
	},

	-- 撃破の演出（#182）。判断は GekihaEnshutsu.luau、表示はクライアントの GekihaHyoji にある。撃破数の数字はいつも実数を
	-- すぐ出し、ここの値は飾りだけを決める。どれも #182 の PM判断（10/20）の仮の値で、三國無双の実測でも、遊んで確かめた値でもない
	GekihaEnshutsu = {
		Matome = 0.08, -- 撃破数の増加を1つの加算の飾りにまとめる窓（秒）
		Punch = 1.12, -- 1体の加算で数字を広げる倍率
		MatomePunch = 1.36, -- 2体以上のまとまり（「+N」）で数字を広げる倍率の上限（#633 の PM判断 2026-12-25。前は 1.25）
		-- まとまりの倍率と着地までの秒数が上限になる体数（2体からこの体数まで、1体の値から上限へ伸ばす）。1 回の加算が
		-- この体数以上なら、数字の斬線を 3 本にして数字の残像を添える（#354。GekihaEnshutsu.zansenOf）
		MatomeFull = 10,
		LandingMin = 0.25, -- 1体の加算で、広げた数字が元の大きさへ着地するまでの秒数
		LandingMax = 0.45, -- まとまりの着地までの秒数の上限
		FushimeInterval = 100, -- 節目の間隔（撃破数）。短い大見出しを出す
		FushimeStrong = 500, -- この数ごとの節目は強めに出す
		FushimeMax = 1000, -- この数ごとの節目は最大（千人撃破）で出す
		-- 節目の大見出しを出す秒数（100ごと・500ごと・1000ごと）。この後 DaiEnshutsu 節の Kieru 秒で消す。
		-- #182 の PM判断 10/21 20:52（本人の資料の A「墨斬り」の比較値。1000ごとだけ最大級に長い）
		FushimeTime = { 0.9, 1.05, 1.6 },
		FushimePunch = { 1.3, 1.38, 1.45 }, -- 節目で数字を広げる倍率（100ごと・500ごと・1000ごと）
		-- 「+N」が数字へ吸い込まれるまでに動く距離（ピクセル）と、出しておく秒数の上限（同じ PM判断の約 16px・約 0.5 秒）
		KasanIdo = 16,
		KasanSaidai = 0.5,
		KasanOo = 1.6, -- MatomeFull 体以上のまとまりで「+N」の文字を大きくする倍率（#633 の PM判断 2026-12-25）
		-- 負荷の上限。同時に出す大演出（節目の大見出し）・加算のまとまり（「+N」）・短命の飾り（斬線・残像）の数。
		-- 部品はこの数だけ作り置きして使い回し、撃破1体ごとに作らない
		DaiEnshutsuMax = 1,
		KasanMax = 2,
		SoshokuMax = 8,
		OtoInterval = 0.12, -- 撃破の音（節目を除く）を続けて鳴らす最短の間隔（秒）
		OtoMax = 2, -- 同時に鳴らす撃破の音の数。節目の音は、鳴っているほかの撃破の音を止めて鳴らす
		-- この体数以上のまとまりで音を鳴らす（1〜2体は命中の音に任せる）。1 回の加算がこの体数以上なら、数字の斬線を
		-- 2 本にする（#354。1〜2 体は 1 本）
		OtoMatome = 3,
		-- 撃破の音（本人にだけ鳴らす）。新しい素材は足さず、Sounds.luau に登録済みの短い打楽器（画面の決定と取り消しの音）を
		-- 速さを変えて使う。まだ誰も聞いていない仮の割り当て
		Oto = {
			-- まとめて倒した時の低い一打（#638 の PM判断 2026-12-25。前は画面の取り消しと同じ Cancel だった）。MatomeOo は MatomeFull 体
			-- 以上。当たりの音（Sound 節の Meichu。軽い音は PlaybackLoudness で約 62、重い音は約 108）を越えないよう、約 46 と約 67 に置く
			Matome = { Sound = "MeichuOmoi2", Speed = 0.8, Volume = 0.12 },
			MatomeOo = { Sound = "MeichuOmoi3", Speed = 0.7, Volume = 0.17 },
			-- 節目（100ごと・500ごと・1000ごと）。1件に OtoMax 音まで重ねる。歓声の素材（Kanki 節の Id）が無い間だけ
			-- 鳴らす（あれば Kanki 節の Fushime の歓声に替える。#182 の PM判断 2026-10-31 09:24）
			Fushime = {
				{ { Sound = "Confirm", Speed = 1, Volume = 0.5 } },
				{
					{ Sound = "Confirm", Speed = 0.85, Volume = 0.55 },
					{ Sound = "Cancel", Speed = 0.9, Volume = 0.45 },
				},
				{
					{ Sound = "Confirm", Speed = 0.75, Volume = 0.6 },
					{ Sound = "Cancel", Speed = 0.8, Volume = 0.5 },
				},
			},
		},
	},

	-- 大演出の順番と秒数（#182 の PM判断 10/21 20:52。本人の資料の A「墨斬り」の比較値で、遊んで確かめた値ではない）。
	-- 判断は DaiEnshutsu.luau、表示はクライアントの GekihaHyoji（節目）と HUDController（自分の秘計の枚）と
	-- HikeiNoticeController（拠点の制圧。秘計の知らせの並び）。
	-- 大演出（節目の大見出し・自分の秘計の枚の払い・拠点の制圧の知らせの払い）は同時に1件で、危機（孤立・苦戦・撤退などの
	-- 出来事と、体力と残り時間の危険）の間は祝賀を端に縮める
	DaiEnshutsu = {
		Kieru = 0.3, -- 大演出を出す秒数の後に、薄くして消すのにかける秒数
		HikeiTime = 1.5, -- 自分の秘計を使ったときに、PC の秘計の枚の払いを出す秒数
		-- 味方軍が拠点を制圧したときに、秘計の知らせの並びの「拠点制圧」の知らせに墨の払いと金の線と飛沫を出す秒数
		-- （#182 の PM判断 10/22 朝。知らせそのものは Hikei 節の NoticeTime 秒出す）
		SeiatsuTime = 1.4,
		KikiTime = 1.6, -- 味方軍の拠点の孤立・味方部隊の苦戦・味方の上忍の退避と撤退の後、危機として祝賀を端に縮める秒数
		UchitoriTime = 1.4, -- 敵将を討ち取ったときの墨帯を出す秒数（#632。1.7 から縮めた。戦場を隠す時間を減らす）
	},

	-- 敵将の討ち取りのカットイン（倒した本人の画面だけ）と、敵の首領の最後の一撃（全員の画面）。#635 の PM判断 2026-12-25。
	-- 秘計の墨帯（Sumiobi 節）と同じ意匠で、一回り大きく、朱と金を差す。位置と大きさは墨帯と同じ見本（1280×720）のピクセル、
	-- 時刻は出し始めてからの秒。出しておく秒と消える秒は DaiEnshutsu 節の UchitoriTime と Kieru。出すか・まとめ・置き場所・
	-- 時刻ごとの見え方は UchitoriMiseba.luau、表示はクライアントの UchitoriEnshutsu。遊んで確かめた値ではない
	UchitoriEnshutsu = {
		MatomeByo = 3, -- 前の撃破からこの秒の内の撃破は 1 枚にまとめる（名は並べ、顔は最後の 1 人）
		-- 倒れてからこの秒の内に送る撃破の札にだけ、倒した人を添える（後から残った兵が尽きて出る札では、カットインを出さない）
		TodomeByo = 1,
		-- 危機の間の短い版の秒（危機で打ち切った時も、出し始めからこの秒までは名を見せる）と、その間に入りの動きを早める倍率
		MijikaiTime = 0.8,
		MijikaiHayasa = 2,
		KikiModoshi = 0.1, -- 途中で打ち切った時に、画角と鮮やかさを戻す秒
		SerifuOsaeByo = 3, -- カットインを出した人の画面で、同じ撃破の「敵将、討ち取った」の台詞を出さない秒
		KankiAida = 0.5, -- この秒の内に撃破の歓声を鳴らしていれば、カットインでは重ねて鳴らさない
		-- 敵の首領の撃破の決着で、最初の台詞を送るまでの秒（ほかの決着は Ketchaku 節の SerifuDelay と KaiwaMae）
		ShuryoSerifuDelay = 1.2,
		Chushin = 200, -- 帯の縦の真ん中（見本の画面の上から）
		Haba = 1150, -- 帯の長さと、ほかの部品と自分の体を避けて短くする時の下限（長さに対する割合）
		NagasaMin = 0.6,
		-- 画面の真ん中の自分の体の上端と幅（画面の高さに対する割合。既定の戦闘のカメラでの見込み）。帯はここに掛けない
		KaradaUe = 0.47,
		KaradaHaba = 0.2,
		Takasa = 214, -- 箱の高さ（箱の上端は顔の上端、下端は帯の下端）
		ObiUe = 64, -- 帯の上端（箱の中）と高さ
		ObiTakasa = 150,
		ObiKoi = 0.82, -- 帯をこの割合まで濃く出し、右の端へ薄れさせる
		KaoX = 96, -- 顔の左端と大きさ、下を切る高さ、上下に割れる所（顔の上端から。顔の大きさに対する割合）
		KaoSize = 222,
		KaoKiri = 8,
		KaoWare = 0.56,
		MojiX = 344, -- 名と「討ち取り」の左端。顔を出さない形では MojiXNashi。右は帯の右端から MojiMigi 手前まで（薄れる所に掛けない）
		MojiXNashi = 120,
		MojiMigi = 60,
		-- 名の縦の真ん中（箱の中）と字の大きさ。実際の画面で NaMin ピクセルより小さくしない（名はカットインで必ず読ませる）。
		-- 並べた名が下回るなら、先に倒した将の名から省いて人数を添える。置く所が無くて下回るなら、出さずに今までの札と台詞にする
		NaY = 91,
		NaSize = 50,
		NaMin = 12,
		MidashiY = 160, -- 「討ち取り」の縦の真ん中（箱の中）と字の大きさ
		MidashiSize = 88,
		ObiIn = 0.12, -- 帯が左から伸びきるまで
		KaoAt = 0.06, -- 顔が左から寄って現れ始める時刻、現れきるまでの秒、寄る距離
		KaoIn = 0.1,
		KaoZure = 70,
		IssenAt = 0.3, -- 斜めの一閃の時刻、走り抜ける秒、角度（度。負で右上がり）、長さと太さ
		IssenByo = 0.14,
		IssenKaku = -12,
		IssenNagasa = 420,
		IssenFutosa = 5,
		-- 一閃で割れた顔が、上下で逆へ（一閃の角度に沿って）WareZure ずつずれきるまでの秒。消える間に、もう WareKieru ずつ離れる
		WareByo = 0.16,
		WareZure = 14,
		WareKieru = 22,
		MidashiAt = 0.34, -- 「討ち取り」を叩き付け始める時刻、着くまでの秒、始めの倍率
		MidashiIn = 0.1,
		MidashiScale = 1.6,
		NaAt = 0.44, -- 名が現れ始める時刻と、現れきるまでの秒
		NaIn = 0.08,
		-- ふだんの討ち取り。Bairitsu は見本の大きさに掛ける倍率。Gakaku は画角の増減（度。負で寄る）、Saido は鮮やかさの増減、
		-- Kyoku は曲の音量の倍率。Hikari と Yure は一閃と同時の画面の光（明るさと秒）とカメラの揺れの強さ
		Futsu = {
			Bairitsu = 1,
			Gakaku = { Atai = -11, Iri = 0.1, Tamotsu = 0.25, Modoshi = 0.35 },
			Saido = { Atai = -0.5, Iri = 0.04, Tamotsu = 0.18, Modoshi = 0.3 },
			Kyoku = { Atai = 0.45, Iri = 0.06, Tamotsu = 0.74, Modoshi = 0.4 },
			Hikari = { Tsuyosa = 0.16, Byo = 0.04 },
			Yure = 0.35,
		},
		-- 敵の首領の最後の一撃
		Shuryo = {
			Bairitsu = 1.3,
			Gakaku = { Atai = -16, Iri = 0.1, Tamotsu = 0.45, Modoshi = 0.5 },
			Saido = { Atai = -0.8, Iri = 0.04, Tamotsu = 0.6, Modoshi = 0.4 },
			Kyoku = { Atai = 0.3, Iri = 0.06, Tamotsu = 1.2, Modoshi = 0.6 },
			Hikari = { Tsuyosa = 0.22, Byo = 0.05 },
			Yure = 0.45,
		},
	},

	-- 墨帯のカットイン（#182 の PM判断 2026-10-22 15:37・15:47）。撃破の節目と自分の秘計の発動に、画面の上寄りを横切る短い墨の帯を
	-- 出す。位置と大きさは本人提供の見本（HTML の A「墨斬り」の千人撃破・秘計発動。1280×720 の画面）のピクセルで書き、画面の
	-- 大きさに合わせて倍率を掛ける。時刻は見本の時間指定（節目の大演出を始めた時刻・自分の秘計の使用済みが届いた時刻からの秒）。
	-- 出しておく秒数は GekihaEnshutsu 節の FushimeTime と DaiEnshutsu 節の HikeiTime、消すのは DaiEnshutsu 節の Kieru。
	-- 計算は Sumiobi.luau、表示はクライアントの SumiobiHyoji にある。遊んで確かめた値ではない
	Sumiobi = {
		MihonWidth = 1280, -- 見本の画面の幅と高さ
		MihonHeight = 720,
		ScaleMax = 2, -- 大きい画面で見本を広げる倍率の上限
		Soko = 0.55, -- 箱の下端を画面の高さのこの割合より下に置かない（真ん中の主人公の体を帯で覆わない）
		NagasaMin = 0.75, -- ほかの部品を避けて帯を短くするときの、見本の長さに対する下限
		Chijimi = 0.05, -- 置けないときに大きさを縮めていく刻み（見本の大きさに対する割合）
		TouchMojiMin = 16, -- 大きい文字（節目の大見出し・秘計の名前）をこれより小さくしない（実際の画面のピクセル）
		KeigenIn = 0.12, -- 演出の軽減の間に、動かさずに薄く出すのにかける秒数
		Uchikiri = 0.15, -- 上の大演出か危機で打ち切ったときに、薄くして消すのにかける秒数
		-- 節目（見本の「千人撃破」の告知レーン）。箱は画面の真ん中にそろえ、見本の左 90・上 112・1100×150
		Fushime = {
			Chushin = 187, -- 箱の縦の真ん中（見本の画面の上から）
			Haba = 1100, -- 箱の幅（帯の長さ）と高さ
			Takasa = 150,
			ObiUe = 12, -- 墨の払いの上端（箱の中）と高さ
			ObiTakasa = 130,
			MojiSize = 96, -- 大見出しの文字
			Kaku = { 0.8, 0.9, 1 }, -- 100ごと・500ごと・1000ごとの大きさ（見本は 1000ごとの千人撃破）
			ObiIn = 0.12, -- 墨の払いが左から伸びきるまで
			MojiAt = 0.08, -- 大見出しが左から現れ始める時刻と、現れきるまでの秒数
			MojiIn = 0.22,
			MojiScale = 1.08, -- 大見出しを広げて出す倍率と、元の大きさへ戻すまでの秒数
			MojiScaleTime = 0.3,
			ShibukiAt = 0.12, -- 金の飛沫を出す時刻と、薄れて消えるまでの秒数、広がる倍率（初めと終わり）
			ShibukiTime = 0.58,
			ShibukiScale = { 0.4, 1.25 },
			Zure = 6, -- 消すときに上へ動かす距離
		},
		-- 自分の秘計（見本の秘計発動）。箱は画面の左端から、見本の上 72・1050×192（顔の上端から帯の下端まで）
		Hikei = {
			Chushin = 200, -- 帯の縦の真ん中（見本の画面の上から）
			Haba = 1050, -- 箱の幅（帯の長さ）と高さ
			Takasa = 192,
			ObiUe = 64, -- 帯の上端（箱の中）と高さ
			ObiTakasa = 128,
			ObiKoi = 0.82, -- 帯をこの割合まで濃く出し、右の端へ薄れさせる
			KaoX = 110, -- 顔の左端と大きさ、下を切る高さ
			KaoSize = 200,
			KaoKiri = 8,
			MeiX = 336, -- 名前の段（名前・札）の左端と上端と高さ。名前と説明の字の左端をここにそろえる
			MeiY = 74,
			MeiTakasa = 76,
			MeiSize = 76, -- 秘計の名前の文字
			Kan = 16, -- 名前と札の間
			FudaSize = 13, -- 系統の札の文字と、名前の段の下端からの高さ
			FudaShita = 10,
			SetsumeiY = 154, -- 説明の上端と文字
			SetsumeiSize = 24,
			SetsumeiHaba = 0.93, -- 説明を入れる右端（帯の長さに対する割合）
			-- 説明が読める下限の大きさでも1行に入らない狭い画面（タッチの配置で、帯の右に操作ボタンが来て帯が短くなる画面。#144 の
			-- PM判断 2026-11-12）は、説明を折り返し、帯を下へ伸ばす。折り返した説明の下端から帯の下端までにあける高さ（下の金の線に
			-- 文字を掛けない）。1行に入る画面の帯は変えない
			SetsumeiShita = 10,
			-- 伸ばした帯の下端と、真下の押すボタン・秘計の枚・ほかの部品との間にあける最低の間隔（実際の画面のピクセル。#144 の
			-- PM判断 2026-11-13 の仮の値）。下へ伸ばしきれない分は、帯を上へ伸ばす（Sumiobi.setsumeiOkiOf）。操作ボタンを出している
			-- 配置だけに使う（操作ボタンの無い PC の配置には使わない。PM判断 2026-11-13 11:46）
			ButtonAida = 4,
			-- キーボードとタッチの切り替えなどでタッチの配置が変わってから、出している帯を隠して配置が整うのを待つ秒数
			-- （この間に配置がまた変われば数え直す。整ったら今の配置へ置き直して出す。#144 の PM判断 2026-11-13 15:46）
			HaichiMachi = 0.15,
			ObiIn = 0.12, -- 帯が左から伸びきるまで
			KaoAt = 0.08, -- 顔が現れ始める時刻と、濃くなるまでの秒数、左から寄せる秒数と距離
			KaoFade = 0.1,
			KaoSlide = 0.18,
			KaoZure = 60,
			MeiAt = 0.14, -- 名前の段が左から現れ始める時刻と、現れきるまでの秒数
			MeiIn = 0.2,
			SetsumeiAt = 0.26, -- 説明が現れ始める時刻と、濃くなるまでの秒数
			SetsumeiFade = 0.15,
			Zure = 40, -- 消すときに右へ動かす距離（操作ボタンを出している配置では動かさない）
		},
	},

	-- 自分の奥義の発動の見せ場（#634 #642。本人 2026-12-25「奥義は頻繁に出すので帯にしない方がいいかも」「特別感を出すのは賛成」）。出した
	-- 本人の画面だけの見た目で、判定・威力・技の長さは変えない。決め方は OugiMiseba.luau、まとめるのは OugiMisebaController、ゲージの合図は
	-- OugiAizu（クライアント）。時刻は奥義を始めてからの秒。どれも遊んで確かめた値ではない
	OugiMiseba = {
		Aida = 8, -- 前の奥義からこの秒の中に出した奥義では、寄らず、曲も下げず、直前の間も置かない
		Yameru = 0.12, -- 奥義が途中で止まった時に、画面の色と画角を戻す秒
		-- 最後の一撃の直前の間（ま）。最後の一撃の Mae 秒前に、画面を Iri 秒で沈め（GamenIro の Akarusa と Kontorasuto）、曲を KyokuBai 倍まで
		-- 引く。当たったら画面を Hiraku 秒・曲を KyokuHiraku 秒で開き、当たらなければ Ato 秒待って Modoshi 秒で戻す。明るさの倍の
		-- コントラストを引くと、画面全体が同じ割合で暗くなり（この値で 0.68 倍）、黒い服と暗い地面がつぶれない（明るさだけを下げると、
		-- 伊賀4 で刃の体が真っ黒になった）。Yoru は夜の場面で掛ける倍率（敵の予兆を隠さない）。最後の一撃が前へ飛ぶ技では、遠い敵に届くまで
		-- 待つ秒を Tobu まで足す（足さないと明るく戻ってから光る。上限が無いと、ネムの一番遠い相手で 0.68 秒暗いままになる）
		Ma = {
			Mae = 0.18,
			Iri = 0.06,
			Hiraku = 0.02,
			Ato = 0.15,
			Tobu = 0.2,
			Modoshi = 0.12,
			Akarusa = -0.16,
			Kontorasuto = -0.32,
			Yoru = 0.5,
			KyokuBai = 0.25,
			KyokuHiraku = 0.1,
		},
		-- 夜とみなす、画面の時刻（Lighting の ClockTime）の境（Asa より前か Ban から後）と、岩爺の闇の濃さ（0〜1。これより濃い間）
		Yoru = { Asa = 6.3, Ban = 17.3, Yami = 0.3 },
		-- 溜めの画角（度。負で寄る）。最初の当たりの Mae 秒前に戻し始める。寄せる秒が IriMin も取れない（通信が遅い）なら寄らない
		Gakaku = { Do = -6, Iri = 0.12, IriMin = 0.06, Mae = 0.05, Modoshi = 0.16 },
		-- 最後の一撃が当たった時の光（GamenIro.hikari。1 回の奥義に 1 回だけ）。Ma は、直前に沈めていた時の強さ（沈みから跳ぶ分だけ弱くする）
		Hikari = { Tsuyosa = 0.12, Ma = 0.08, Byo = 0.05 },
		-- 曲の下げ（BgmOnryo）。Bai 倍まで Iri 秒で下げ、最後の一撃の Ato 秒後まで保ち、Modoshi 秒で戻す
		Kyoku = { Bai = 0.5, Iri = 0.06, Ato = 0.2, Modoshi = 0.5 },
		-- 奥義がたまった合図（音も文字も出さない）。1 本たまったら、その丸を MaruBai 倍から MaruByo 秒で戻し、金の輪を WaBai 倍（タッチの
		-- 奥義のボタンは WaBaiBotan 倍）へ WaByo 秒で広げて消す。満タンになった時だけ、ゲージに光を左から右へ HashiruByo 秒で走らせ、
		-- 満タンの間は縁の光の透明度を Meimetsu の 2 つの間で MeimetsuByo 秒かけて往復させる。戦闘に入ってから（復活してから）Machi 秒の
		-- 増減では出さない（出撃の初めの本数で光らせない）
		Gauge = {
			MaruBai = 1.5,
			MaruByo = 0.22,
			WaBai = 2.1,
			WaBaiBotan = 1.3,
			WaByo = 0.34,
			HashiruByo = 0.35,
			MeimetsuByo = 1.2,
			Meimetsu = { 0.35, 0.8 },
			Machi = 1,
		},
	},

	-- BGM。曲は Bgm.luau の登録表にあり、クライアントの BgmController が場面に合わせて流す
	Bgm = {
		-- 場面ごとの音量（Sound.Volume）。登録表の場面ごとに置く。曲を聞いて合わせる前の仮の値
		Volume = {
			-- 箏の素材は小さく（PlaybackLoudness の実効値で戦闘の曲の約 1/6）、0.3 では戦闘との差が大きすぎた（#638）
			Lobby = 0.45,
			EventScene = 0.25, -- 会話窓を読む間なので少し下げる
			-- 専用の曲の無いステージ（試験用の Test）の戦闘の曲。素材が大きいので BattleByStage と同じ聞こえ方まで下げる
			Battle = 0.2,
			Victory = 0.35,
			Defeat = 0.3,
		},
		-- 戦闘の曲は素材ごとに元の大きさが違う（ffmpeg の ebur128 で 伊賀1 -10.9・伊賀2 -7.7・伊賀3 -12.4・伊賀4 -9.6・甲賀1 -10.7・
		-- 甲賀2 -13.0 LUFS）。伊賀1 の 0.3 を基準に、どのステージでも同じ大きさに聞こえる値にする（#638 の PM判断 2026-12-25。前は全部 0.3 で、
		-- 伊賀2 と伊賀3 で 4.7dB 違い、効果音の埋もれ方がステージで変わっていた）。曲を替えたら測り直す
		BattleByStage = {
			Iga1 = 0.3,
			Iga2Shin = 0.21,
			Iga3 = 0.355,
			Iga4 = 0.26,
			Koga1 = 0.295,
			Koga2 = 0.38,
			Koga3 = 0.355, -- 伊賀3 と同じ曲
		},
		FadeTime = 1.5, -- 場面が変わったときに、前の曲を下げきって次の曲を上げきるまでの秒数（両方を同時に進める）
		DanSageTime = 0.6, -- 戦闘の間に段で曲を替える時（#675）に、前の曲を下げきる秒。2 本は重ねない
	},

	-- 画面上部の戦況の表示（軍全体の士気・残り時間・兵力）。強調の判断は BattleStatus.luau にある
	BattleStatus = {
		TimeWarning = 300, -- 戦闘の残り時間がこの秒数以下になったら、残り時間を黄色で出す
		TimeDanger = 60, -- 戦闘の残り時間がこの秒数以下になったら、残り時間を赤で出す
		-- 総兵力（#182・#119。帳簿の #181 が有効な戦闘だけ）と、窓口の返す文の兵力差を、この値以上なら「{N}万」と万の位で
		-- 丸めて書く。仮の値。今の帳簿の試作の総兵力は数百から数千なので、5 桁（99999）までは丸めずに書き、6 桁で上部の
		-- 欄の幅に入らなくなる前に丸める
		ManMin = 100000,
		-- 帳簿の無い戦いのソロ（総兵力も2段目の中央の文も無い出撃）だけ、士気の名前と太いゲージと残り時間を1段に並べて帯を
		-- 低くする案（#182 の監査の 5。PM判断 10/21 11:50 の比べる設定）を使うか。狭い画面の実描画を見て採否を決めるまでの
		-- 既定は切（今の2段の形）。窓口の SetJokyoIchidan で、テストプレイの間だけ切り替えられる。並べ方は BattleStatus.luau
		Ichidan = false,
	},

	-- ミニマップ。描き方の計算と見ている味方部隊の選び方は Minimap.luau、部隊の状態と苦戦の判断は ButaiJotai.luau にある
	Minimap = {
		UpdateInterval = 0.25, -- 自分と仲間の位置を描き直す間隔（秒）。サーバーが出撃メンバーの位置を複製する間隔も同じ
		-- 苦戦（#119 の仮の条件）。交戦中の部隊の兵数が、苦戦の基準（交戦を始めたときの兵数）のこの割合以下なら苦戦とする。
		-- 交戦の相手が替わったら、替わったときの兵数を基準に取り直す。交戦を終えるか、補充で兵数がこの割合を超えたら解く
		KusenRate = 0.5,
		KusenBlink = 0.5, -- 苦戦の部隊の縁を、赤と黄色で切り替える間隔（秒）
		KosenOwariTime = 5, -- 交戦が終わってから、部隊の詳細に「交戦終了」を出しておく秒数
		-- 詳細を出す、見ている味方部隊。自分のキャラクターの位置から測って、カメラの水平の向きからこの角度（度）以内の
		-- 味方部隊のうち、向きの差が一番小さい部隊。角度の中にいない間は今の部隊のままにし、まだ選んでいないか今の部隊が
		-- いなくなったら、自分に一番近い味方部隊にする
		ChumokuAngle = 20,
		-- 自分のキャラクターからこの距離（スタッド）以内の味方部隊は、向きの候補にしない（そばの守備が向いた先の遠くの部隊より
		-- 先に選ばれないように）。まだ選んでいないときと今の部隊がいなくなったときの、一番近い部隊には入れる。
		-- #119 の PM判断（10/20 朝の案A）の仮の値。下忍の部隊の広がり（GeninKotai 節の Spread 10）より少し広い
		ChumokuMinDistance = 15,
		-- 見ている味方部隊を切り替えるのは、別の部隊がこの秒数続けて角度の中で一番になってから
		-- （カメラの小さな動きで詳細を点滅させない）。今の対象がいなくなったときは待たずに移り先（ChumokuNidan.luau。反対側の
		-- 段の武将か一番近い武将）へ移し、カメラの向きの先の別の対象へはこの秒数の後に移る（#119 の PM判断 2026-10-29 09:45）
		ChumokuDelay = 0.6,
		-- そばの上忍（部隊を失った上忍か、上忍に率いられた部隊）を選べる例外（#119 の PM判断 10/20 18:29。仮の値）。
		-- ChumokuMinDistance 以内でも、キャラクターから ChumokuNearMin より離れていて、カメラの向きから ChumokuNearAngle 度以内に
		-- ChumokuNearDelay 秒続けて捉えたら選ぶ。ChumokuNearAngle を 0 にすると、そばの上忍も今までどおり向きの候補にしない
		ChumokuNearAngle = 6,
		ChumokuNearMin = 3,
		ChumokuNearDelay = 1.2,
		-- 詳細の2段の注目（直接ポイントした武将）にする武将の、自分のキャラクターからの距離（スタッド。ChumokuNidan.luau）。
		-- 新しく注目にする（カメラの向きで選ぶ・注目がいなくなったときの移り先）のは ChumokuMaxDistance 以内の武将だけにし、
		-- 今の注目は ChumokuKeepDistance より遠ざかったら保たずに外す。上忍と首領を個体で出す実体化圏（Jittaikaken 節の
		-- AppearRadius 120・DisappearRadius 160）と同じ値で、画面に体の出ない武将を「見ている」としない。2つに差を付け、
		-- 縁を行き来する武将で詳細を点滅させない。窓口の SetChumoku で決めた武将は距離を問わない（確認用）。
		-- #119 の PM判断 2026-10-24 朝の見直し条件（離れた無関係な将の情報が残る）による。10/24 の Studio で、試験用ステージの
		-- 中央で敵将1と 2・味方将3と 9 の距離で乱戦している間、右上は数百スタッド先の本陣の敵首領の1段だけのまま
		-- （MinimapNidan が Chumoku=Jonin:ShikenShuryo;Mikatagun=-;Tekigun=Jonin:ShikenShuryo）で、伊賀1では敵将1が
		-- 倒れた直後に約 558 先の味方首領 ハヤテが上段に出た
		ChumokuMaxDistance = 120,
		ChumokuKeepDistance = 160,
		-- 見ている対象の上に出す、ワールドの印「◆」の地面からの高さ（スタッド）と、印を出す一番遠い距離（スタッド。仮の値）
		ChumokuMarkHeight = 11,
		ChumokuMarkMaxDistance = 600,
		-- 仕掛けた秘計（伏兵・爆破罠）の×（#113・#116 の PM判断 2026-10-24。判断は Shikake.luau）。爆破罠が爆発したら、
		-- 元の×をこの秒数だけ強調してから消す（仮の値）。強調の間は×をこの倍率まで大きくしてから薄れさせる（仮の値）
		ShikakeKyochoTime = 1.2,
		ShikakeKyochoScale = 2,
		-- タッチの配置で地図の文字を絞る画面（MinimapMoji.luau。#178・#183 の PM判断 2026-11-05 17:45。どれも仮の値）。
		-- 文字の札を一度に出す数（注目の武将・反対側の段の武将・注目の拠点）と、札の内側の余白（縮める前の大きさのピクセル）
		MojiFudaMax = 3,
		MojiFudaYohaku = 2,
		-- 自分と仲間の印をこの倍率より小さく縮めない。つながりの線を、縮めた後でこの太さ（ピクセル）より細くしない。
		-- 混雑しても自分と仲間とつながりを見失わないように
		MemberMinScale = 0.8,
		SenMinHaba = 1,
		-- 文字を絞る画面で、仲間の印を丸でなく菱形にするか（#183 の PM判断 2026-11-14 09:01。本陣の中心に立つ仲間の白い丸が、
		-- 本陣の白い縁の印と見分けられなかった）。自分の黄色い丸・描く順・位置は変えない。拠点や兵站が読めなくなるなら false に戻す
		MemberHishi = true,
		-- 菱形の一辺 ÷ 元の丸の直径。丸と同じ面積（√π ÷ 2 ≒ 0.886）にして、印を大きくしない（仮の値）
		MemberHishiHen = 0.886,
	},

	-- スマホ横画面の戦闘の操作ボタン（タッチの操作）。配置の計算は TouchLayout.luau、出すかの判断は TouchControls.luau にある。
	-- 大きさと余白は、戦闘の画面を縮める前の大きさ（設計の大きさ）のピクセル。実際の画面では倍率を掛けた大きさになる
	TouchControls = {
		-- 戦闘の画面を縮めて、縮める前の大きさの画面がこの幅と高さ以上になるようにする（大きい画面では縮めない）。
		-- 高さは、スマホでジャンプボタンの上に奥義が、通常攻撃の上にガードが入るように決める
		DesignWidth = 1120,
		DesignHeight = 640,
		Margin = 24, -- 画面の端からの余白（HUD と同じ）
		Gap = 12, -- ボタンどうしと、ほかの画面の部品との間隔
		AttackSize = 140, -- 通常攻撃のボタンの直径。ジャンプボタンの左に置く
		ChargeKogekiSize = 110, -- チャージ攻撃のボタンの直径。通常攻撃の左に置く
		-- ガードと奥義のボタンの直径。ガードは通常攻撃のすぐ上、奥義はジャンプボタンの上（ミニマップの下）に置く
		-- （#144 の PM判断 2026-11-12）。スマホでも指で押せる大きさ（44 ピクセル）を下回らないようにする
		GuardSize = 94,
		OugiSize = 94,
		-- 秘計の枚のボタンの幅と高さ。左上の撃破数の下に横に並べる
		HikeiWidth = 140,
		HikeiHeight = 96,
		-- タブレット（SmallScreen.isTablet）の秘計の枚の幅と高さ（#119 の PM判断 2026-10-31。本人がタブレットで、左上の秘計の
		-- 枚が大きく戦場を覆うと報告した）。ほかと違い、縮める前の大きさでなく実際の画面のピクセルで、倍率を掛けずに出す
		-- （大きい画面では上の 140x96 がそのまま出ていた）。中の並びは名前を 20、「済」を 14 ピクセルにして余白を詰めた
		-- 小さい枚（HikeiMai.touchNakamiOf。スマホの枚の見た目のまま）で、幅は一番長い名前（3文字）に左右の余白を足した幅。
		-- 指で押せる大きさ（SmallScreen 節の MinTouchSize）を下回らない。通常の枚に倍率を掛けた大きさより幅も高さも小さく
		-- ならない画面では、通常の枚のまま（TouchLayout.hikeiChiisaiOf）。仮の値
		TabletHikeiWidth = 88,
		TabletHikeiHeight = 56,
		-- タブレット（SmallScreen.isTablet）の右下の操作ボタンのまとまり（#144 の PM判断 2026-11-01 17:00。本人が 10 インチで
		-- 指の移動距離が大きいと報告した）。上の枚と同じく実際の画面のピクセルで、倍率を掛けない。並びはスマホと同じで、下の段が
		-- 左からチャージ・攻撃・ジャンプ、上の段がガード（攻撃の上）・奥義（ジャンプの上）。10 インチ（1 インチ約 132 ピクセル）で攻撃は約 17 ミリ、ほかは
		-- 約 13 ミリで、スマホ（iPhone 12 mini の攻撃は約 11 ミリ、奥義は約 7.5 ミリ）より大きい。下限は SmallScreen 節の
		-- MinTouchSize。ジャンプは Roblox 標準のボタンをこの大きさに替える（HyojunJump）。仮の値
		TabletBotanGap = 10,
		TabletAttackSize = 88,
		TabletChargeKogekiSize = 68,
		TabletGuardSize = 68,
		TabletOugiSize = 68,
		TabletJumpSize = 68,
		-- タブレットの奥義のボタンを、離した瞬間に奥義を出すタップとみなす、始めた点からの一番遠い移動（ピクセル）と、始めてからの
		-- 秒の上限（OugiTap.luau。#144 の PM判断 2026-11-01 17:00）。移動は親指の腹のぶれ（10 インチで約 4.6 ミリ）を許し、
		-- カメラのドラッグより十分に短い。秒は親指を置いたまま休めてから離したときに出さないため。仮の値
		OugiTapMoveMax = 24,
		OugiTapTimeMax = 0.8,
		-- タッチの配置で積む秘計の知らせの数の上限（超えたら古いものから消す）。知らせは文字が読めるよう
		-- ほかの部品ほど縮めないので（SmallScreen 節の MinTextSize）、積む数を減らしてボタンと重ねない
		HikeiNoticeMax = 1,
		-- 操作ボタンに掛かる秘計の知らせの幅を絞って折り返すときの、添える文の行数の上限（HikeiNoticeOrikaeshi.haichiOf。見積もりにも
		-- 実描画にも掛ける）。超える幅には絞らない（#144 の PM判断 2026-11-14 11:00。実 57px・4 行の細い絞りを通さない）。仮の値
		HikeiNoticeShiboriGyoMax = 3,
		-- 安全な置き場所が無くて出せない秘計の知らせを保持している秒の目安（HikeiNoticeHoji）。緊急性の低い知らせ（発動）は
		-- 達したら捨てて記録する。重要な知らせ（失敗・打ち消し・期限切れ）は捨てずに、未解決として数えて保持を続ける
		-- （#144 の PM判断 2026-11-14 の 2。未解決を検出する目安）。仮の値（知らせを出しておく Hikei 節の NoticeTime の 2 倍）
		HikeiNoticeHojiMax = 8,
		-- 保持している（未表示の）秘計の知らせの容量（件。見えている知らせの上限 HikeiNoticeMax とは別に数える。同じ PM判断の
		-- 5。無限のキューにしない）。超えたら種類の優先順で 1 件を落とし、重要な知らせを落としたら未解決として数える。
		-- 仮の値（知らせの種類の数と同じ。持ち込める秘計 3 枚の失敗と、効果の変化 1 件を同時に持てる）
		HikeiNoticeHoryuMax = 4,
		-- 保持になる秘計の知らせに、比較用の候補 E（攻撃ボタンの下・移動スティックを出す範囲の右。HikeiNoticeOrikaeshi.eOf）を
		-- 試すか（#144 の PM判断 2026-11-14 15:51。採用は未確定なので既定は試さない）。Studio では窓口の SetHikeiNoticeKoho で
		-- 本人ごとに切り替えられる（HikeiNotice.KOHO_ATTRIBUTE）
		HikeiNoticeEKoho = false,
		-- 保持になる秘計の知らせに、比較用の候補 F（拠点の固定札の下・画面の中央。HikeiNoticeOrikaeshi.fOf）を試すか（#144 の
		-- PM判断 2026-11-14 19:54。採用は未確定なので既定は試さない）。E も試すなら E が先。中央は戦闘の視界なので、画面上の
		-- 自分のキャラクター・近くの敵・秘計の仕掛けや演出の範囲に重なる・その範囲が取れないなら置かない。窓口の
		-- SetHikeiNoticeKoho で本人ごとに切り替えられる
		HikeiNoticeFKoho = false,
		-- 候補 F が戦闘の視界の障害物に数える敵の、自分のキャラクターからの距離（スタッド。これより遠い敵は数えない）
		HikeiNoticeFTekiKyori = 60,
		-- 候補 E・F が避けるジャンプを、保守的な大きい範囲にするか（同じ PM判断。既定は、見えている実物のボタンの範囲か、
		-- 無ければ画面の大きさから 1 つに決めた計算値）。入れると、実物・計算値・下の一辺の大きいボタンの範囲をぜんぶ囲む
		-- （HikeiNoticeOrikaeshi.eJumpHoshuOf）。窓口の SetHikeiNoticeShiken の jump で本人ごとに切り替えられる
		HikeiNoticeJumpHoshu = false,
		-- 保守的な範囲に入れる大きいジャンプボタンの一辺（実際のピクセル。標準の大きいボタンと同じ 120）
		HikeiNoticeJumpHoshuSize = 120,
		-- 秘計の知らせの分類（HikeiNoticeBunrui。本人の操作の結果・即時の危険・未確定）を、保留の容量・落とす順・出す順・
		-- 保持の秒の目安へ効かせるか（同じ PM判断の 3。既定は効かせない。off の間は種類の表のまま）。窓口の
		-- SetHikeiNoticeShiken の bunrui で本人ごとに切り替えられる
		HikeiNoticeBunrui = false,
		-- 本人の操作の連番（HikeiNoticeSousa）で、別の操作の結果をまとめない・同じ秘計の新しい操作の結果が置き換えた本人の
		-- 古い失敗を出さないか（同じ PM判断の 4 と、2026-11-14 23:00 の 2、2026-11-15 09:45。発動・打ち消し・期限切れは
		-- 捨てない。既定は off。off の間も連番は記録に残す）。窓口の
		-- SetHikeiNoticeShiken の sousa で本人ごとに切り替えられる
		HikeiNoticeSousaYokushi = false,
		-- 固定札が理由で保持になる秘計の知らせに試す、固定札と同居させる比較用の配置の候補（HikeiNoticeFuda。#144 の PM判断
		-- 2026-11-14 23:00 の 1。採用は未確定なので既定は "Off"）。"FudaYoke" は固定札が知らせを避けて置き直る、"Irekae" は
		-- 固定札を知らせの段へ上げて知らせをその下へ、"FudaYoko" は知らせを固定札の横へ（記録だけ）。窓口の SetHikeiNoticeFuda で
		-- 本人ごとに切り替えられる
		HikeiNoticeFudaKoho = "Off",
		-- 拠点の固定札を出している間だけ、秘計の知らせの配置が固定札の場所を避けるか（#144 の PM判断 2026-11-15 09:45。固定札が
		-- 見えていない間は空きを予約しない。既定は off で、off の間は固定札を出していなくても避ける）。窓口の
		-- SetHikeiNoticeShiken の fuda で本人ごとに切り替えられる
		HikeiNoticeFudaMieruDake = false,
		-- 保持している間に、本人が受けた効果（大喝の動揺）が終わった知らせの優先を下げるか（#144 の PM判断 2026-11-15 11:45。
		-- HikeiNoticeHoji.sageru。分類 HikeiNoticeBunrui を効かせている間だけ効く。既定は off）。窓口の SetHikeiNoticeShiken の
		-- sage で本人ごとに切り替えられる
		HikeiNoticeKeizokuSage = false,
		-- 見えている本人の操作の結果を、後から届いた低い知らせ（期限切れなど。出す順が本人の操作の結果より後ろ）に押し出させ
		-- ないか（#144 の PM判断 2026-11-15 13:45。HikeiNoticeHoji.yuzuruOf。低い知らせは保持で待つ。分類 HikeiNoticeBunrui を
		-- 効かせている間だけ効く。既定は off）。窓口の SetHikeiNoticeShiken の mamoru で本人ごとに切り替えられる
		HikeiNoticeSousaMamoru = false,
		-- 新しく届いた知らせが空いた表示枠を直接取らず、保持している知らせと同じ優先順（同じ優先は古い順）で選ぶか（同じ
		-- PM判断。HikeiNoticeHoji.junOf・sakiAriOf。置けない知らせはとばす。既定は off）。窓口の SetHikeiNoticeShiken の jun で
		-- 本人ごとに切り替えられる
		HikeiNoticeYusenJun = false,
		-- コマ単位の見張り（HikeiNoticeKoma。毎コマ知らせの部品の透明度を読む）をいつも動かすか（同じ PM判断「毎フレームの
		-- 詳細計測は比較・診断中に限る」。既定は off で、比較用の切り替え・候補のどれかが既定と違う間だけ動く）。窓口の
		-- SetHikeiNoticeShiken の koma（on・off は決め打ち、auto はこの既定）で本人ごとに切り替えられる
		HikeiNoticeKomaShindan = false,
		-- 見えている「本人が受けて今も続いている結果」（大喝の動揺）を、効果が続いている間だけ、後から届いた低い知らせ
		-- （期限切れなど）に押し出させないか（#144 の PM判断 2026-11-15 15:45。HikeiNoticeHoji.yuzuruOf・tsuzukuOf。低い知らせは
		-- 保持で待つ。効果が終わったら守らない。分類 HikeiNoticeBunrui を効かせている間だけ効く。既定は off）。窓口の
		-- SetHikeiNoticeShiken の keizoku で本人ごとに切り替えられる
		HikeiNoticeKeizokuMamoru = false,
		-- 固定札に掛かって全文が置けない本人の失敗の知らせを、同じ理由の短い文（HikeiNotice.failureTanbun）で既存の置き場所に
		-- 出すか（同じ PM判断。HikeiNoticeHoji.tanbunNiOf。短い文でも置けなければ今までどおり全文のまま保持。新しい札・場所は
		-- 作らない。既定は off）。窓口の SetHikeiNoticeShiken の tanbun で本人ごとに切り替えられる
		HikeiNoticeShippaiTanbun = false,
	},

	-- 小さい画面（スマホ横画面）の配置と、読める文字の大きさ。計算は SmallScreen.luau にある。
	-- 大きさは実際の画面のピクセル（スマホでは端末の point。iPhone SE の横画面は 667x375）
	SmallScreen = {
		-- 安全な範囲（Roblox のトップバーと、端末のノッチやホームバーを除いた範囲）の幅か高さがこれに満たない画面を
		-- 小さい画面とし、出撃前の画面・特技ツリーの窓・リザルト・タイトル画面・会話窓を詰めて並べる。
		-- 幅は、もとはロビーの左上の表記と出撃前の画面が横に並ぶ幅（16 + 480 + 16 + 460 + 16）で決めた（表記は本人
		-- 2026-12-09 の指示で消した。#454。値はそのまま）。高さは出撃前の画面の欄のスクロールに 160 ほど残る高さ。
		-- PC の窓（1280x600 で安全な範囲は 1280x542）とタブレットは大きい画面のまま
		Width = 1000,
		Height = 480,
		-- タッチの端末で、安全な範囲の短い辺がこれに満たない画面をスマホの小さい画面（SmallScreen.isSumaho）とし、ミニマップの
		-- 下の武将の詳細の2段を出さず、中にいる拠点の固定札を省スペース版にする（#119 の PM判断 2026-10-24 15:45）。幅だけでは
		-- 決めないので、幅 1000 に満たない小さいタブレット（900x700 など）はスマホにしない。機種を見分ける値でなく、表示の
		-- 範囲から決める仮の値。上の Width・Height（ロビーなどを詰めて並べる小さい画面）とは別に決める。
		-- タッチの端末で短い辺がこれ以上の画面はタブレット（SmallScreen.isTablet）とし、詳細の2段を出さず、左上の秘計の枚を
		-- 小さくする（#119 の PM判断 2026-10-31。固定札とワールドの名札はスマホ扱いにしない）
		SumahoShortSide = 480,
		Margin = 8, -- 小さい画面での、画面の端と部品の間の余白
		Gap = 8, -- 小さい画面での、部品どうしの間隔
		-- 読める文字の下限。スマホで漢字の線がつぶれずに読める大きさとして 12 にする。小さい画面では文字を縮めずに使い
		-- （一番小さい Ui.TextSize.Small は 14）、戦闘の画面を縮めるときも、台詞と秘計の知らせはこれを下回るほど縮めない
		MinTextSize = 12,
		MinTouchSize = 44, -- 指で押せるボタンの短い辺の下限（TouchLayout の操作ボタンと同じ 44）
		-- ロビーの右の枠（待機中の表示・満員の案内・出撃前の画面の入口）の幅の下限と上限。SmallScreen.lobbyOf
		PanelMinWidth = 360,
		PanelMaxWidth = 460, -- 大きい画面の出撃前の画面の幅（SelectionController の PANEL_WIDTH）
		-- 会話窓（イベントシーン）の高さと、顔グラフィックの一辺。台詞は Ui.TextSize.Large から 14 まで縮めて収める
		DialogueHeight = 128,
		DialogueFaceSize = 104,
		-- タッチの端末のイベントシーンのスキップのボタンの幅と高さ。安全な範囲の右上に置く
		SkipWidth = 220,
		SkipHeight = 52,
	},

	-- 助けた後にパーティのリーダーへ付いてくる人物（#159 の PM判断 2026-11-20。Dankai.luau の tsuiju、TsuijuService。
	-- 計算は Tsuiju.luau）。どれも仮の値で、Studio で未確認
	Tsuiju = {
		-- 追う相手と向かう位置を決め直す間隔（秒）
		Kankaku = 0.3,
		-- 歩く速さ（スタッド/秒）。プレイヤーの走り（Stats 節の Characters の WalkSpeed の最大 27 に特技の 1.03 倍で約 27.8）に
		-- 置いていかれない値。リーダーが疾走している間は Shissou 節の Bai を掛ける（45。一番速い疾走は 40.5。Tsuiju.oiSpeedOf。#639）
		WalkSpeed = 30,
		-- 付いてくる前に拠点の中心の近くに立つとき、同じ拠点の人物どうしを離す間隔（スタッド）
		TachiKankaku = 5,
		-- 相手からの距離を、標準のカメラの水平の距離（約 12。2026-11-20 の Studio）より遠くする。近いと、カメラとプレイヤーの間に
		-- 体が入って画面を塞ぎ、プレイヤーが手前の透かしの輪郭になった（Ushiro 6・10 / Yoko ±3・±6 と、2・4 / ±7・±11 のとき）
		-- 相手の後ろの並び。並びの番号（段の表に書いた順）ごとの、相手の向きの後ろへの距離 Ushiro と右への距離 Yoko
		-- （スタッド。左は負）。Narabi の数より多い人物は、1 巡ごとに Retsu だけ後ろへ下げて同じ並びをくり返す
		Narabi = {
			{ Ushiro = 3, Yoko = -15 },
			{ Ushiro = 3, Yoko = 15 },
			{ Ushiro = 6, Yoko = -19 },
			{ Ushiro = 6, Yoko = 19 },
		},
		Retsu = 8,
		-- 相手がこの距離（スタッド）より動いたら、向かう位置を取り直す（その場で向きを変えただけでは取り直さない）
		Torinaoshi = 2,
		-- 向かう位置までこの距離（スタッド）より近ければ着いたとみなして歩かない
		Tochaku = 1.5,
		-- 相手までの水平の距離がこれ（スタッド）を超えるか、高さの差がこれ（スタッド）を超えたら、相手の近くへ直接移す
		-- （門が閉じて壁の向こうになったとき、相手が崖の上下へ行ったとき）
		UtsusuKyori = 80,
		UtsusuTakasa = 30,
		-- 向かう位置までこの距離（スタッド）より遠いまま、この秒数が続いたら直接移す（壁や段差に引っかかって進めないとき）
		OkureKyori = 25,
		OkureByo = 6,
		-- 体を出せなかった（地面が無い、拠点がまだ読めない）ときに、次に試すまでの秒数
		YarinaoshiMachi = 1,
		-- 近くの敵軍の下忍の個体への攻撃（#159 の PM判断 2026-11-20「bring opening toward actual fighting at Ally… not passive
		-- props」。仮の値で、通常のプレイの後に決め直す）。付いてくる前（拠点に立つ間）も後も、Hani 以内で一番近い個体へ向いて、
		-- 攻撃の動き（動きのある人物は Ugoki.luau の人物ごとの動き、ほかは下忍の攻撃のモーション）を流し、KiruMa 秒後に Todoku 以内なら Damage を与える（下忍の体力は Genin 節の MaxHealth 30）。
		-- 撃破はプレイヤーの撃破数に数えない。助けられる前は上忍・首領を狙わない。助けた後の独立した軍団の人物は、敵軍の将の個体も
		-- 攻撃する（威力は Shinro の ShoDamage の小さい値で、将の残りの体力を 1 より下へ減らさない。Tsuiju.shoHeDamageOf。
		-- とどめはプレイヤー。#214）
		Kogeki = {
			Suru = true, -- 攻撃するか（false で前の「立っているだけ」に戻る）
			Hani = 9, -- 狙う相手を探す距離（スタッド。相手の体の半径を引いた水平の距離）
			Todoku = 7, -- 斬る瞬間に当たる距離（スタッド。同じ測り方）
			Kankaku = 2, -- 1 人の攻撃の間隔（秒）
			KiruMa = 0.3, -- 攻撃を始めてから当てるまでの秒数（Genin 節の KiruMa と同じ。モーションの区間に合わせてある）
			Damage = 10, -- 1 回のダメージ（下忍は 3 回で倒れる。4 人が当て続けて 1 分に約 40 体）
			-- 当たった下忍の反応（#215。上忍と首領の個体の型と同じ当て方へ通す。前は反応も白い光も無かった）。型の通常の段と
			-- 同じのけぞりで、吹き飛ばす強さは下忍の体の斬りと同じ 0
			Reaction = "Flinch",
			Knockback = 0,
		},
		-- 型で戦う人物（#206・#207。本人 2026-11-29「アトザのモーションと武器が伊賀1のときと違う。伊賀1と同じにしてほしい」
		-- 「レイ、ゆい、あんね、しおんがあまり攻撃しない。ハヤテぐらい頑張ってほしい」）。Kata 節の Kojin か MikataKojin に ID のある人物は、上の
		-- 単発の攻撃の代わりに、その型（予兆の足元の範囲・当たりの形・のけぞりと吹き飛ばし・型のモーション）を出す
		-- （TsuijuService の kataKogeki。型を選ぶ決まりは上忍と同じ Kata.choose、出し終えてから次までの間も Kata 節の Interval）。
		-- 無双乱舞（MusouHatsudo）の型は、上忍の味方と同じく出さない。値はどれも仮
		Kata = {
			Suru = true, -- false で、型を持つ人物も前の単発の攻撃に戻る
			-- 型の威力（Hits の Power）に掛ける攻撃力。下忍へはこの積がそのままダメージ（防御 0）。アトザは伊賀1 の首領の値
			-- （Stats 節の Shuryo の Attack）。ほかの人物は単発の攻撃の Damage と同じ 10（威力 1 の当たりで下忍は 3 回）
			KogekiKitei = 10,
			Kogeki = { Atoza = 20.16 },
			-- 型の秒を割る攻撃の速さ。Stats 節の HitoHayasa の AttackSpeed を持つ人物はそちらが先（アトザは 2026-12-17 から
			-- そちら。値は前と同じ伊賀1 の首領の 1.44）。どちらにも書かない人物は 1
			Hayasa = {},
			-- 型を選ぶ相手を探す距離（スタッド。体の縁まで。この中で一番近い相手との距離で型を選ぶ）
			Nerau = 30,
			-- 陣からこの距離（体の縁まで）の敵軍の下忍へ自分から近づく（Butai の SemeHani 16 の代わり。上忍の AggroRange 50 に
			-- 寄せるが、部隊から離れすぎないよう 40）
			SemeHani = 40,
			-- 右手に武器のモデル（Characters.teBukiOf）を持たせる人物。アトザは伊賀1 と同じとげ付きの棍棒（Club）、結は扇子（Sensu。#208）、
			-- 令は逆手の匕首（Aikuchi。#210）、紫苑は両手の鉤爪（Kagizume。#209。左手は Characters.hidariBukiOf）、
			-- 餡音は団子の串（Dango。#207）
			Buki = { Atoza = true, KariYui = true, KariRei = true, KariShion = true, KariAnne = true },
			-- 人物ごとの型は Kata 節に 1 つだけ置く（Kojin と、令・結・餡音・紫苑の MikataKojin。Tsuiju.kataListOf が Kata.listOf から
			-- 読む。#332。前はここに 4 人の型の表があった）
		},
		-- 体力（#159 の PM判断 2026-11-21。本人「レイ、ゆい、あんね、しおんのどれかが体力ゼロになったら敗北」）。付いてくる前
		-- （拠点で戦っている間）も後も、敵軍の攻撃で減り、誰か 1 人が 0 になったらチームの敗北（Shohai の GoeiShibo）。
		-- 回復しない（救出・追従の開始・体の出し直しでも戻さない）。どれも仮の値で、通常のプレイの後に決め直す
		Tairyoku = {
			Max = 600, -- 体力の上限（プレイヤーは Stats 節の 270〜320）
			-- 瀕死の合図を出す割合（上限に対して、これ以下になったら 1 人 1 回だけ「<名前>が危ない！ 救援を」を出す）
			HinshiRate = 0.3,
			-- 敵軍の下忍の個体の 1 撃で減る量（プレイヤーへは Genin 節の Damage 6 から防御を引く。1 人へ斬りかかるのは Tanki 節の
			-- Kogekisha 4 体まで、間隔は Zensen 節の AttackInterval 1.5 秒なので、囲まれ続けて毎秒 5.3、上限から 0 まで約 113 秒）
			TekiHeiDamage = 2,
			-- 敵軍の上忍・首領の型の当たりに掛ける倍率（型の威力をそのまま受けると数発で倒れるので弱める。将はこの 4 人を
			-- 狙わず、プレイヤーや味方軍の下忍を狙った型の範囲に入ったときだけ当たる）
			ShoBairitsu = 0.5,
		},
		-- 囲まれている人物（段の表 Dankai.luau の tsuiju の kakomare。#199 の本人の依頼 2026-11-27「助け出す焦り感」）。助けられる
		-- までの間、体力が時間で減る。助けられる前は、時間の減りでも敵の攻撃でも下限より下へ減らず、負けにならない（本人が
		-- 選んだ B「体力が尽きても負けにしない」）。助けた後は今までどおり 0 で敗北。どちらも仮の値
		Kakomare = {
			-- 助けられる前の体力の下限（上限に対する割合。600 の 2 割で 120。瀕死の合図の HinshiRate 0.3 より下なので、
			-- 長く待たせると「<名前>が危ない！ 救援を」も 1 回出る）
			KagenRate = 0.2,
			-- 1 秒に減る量。開始から 400 秒で半分（300）を切る（ふつうに進んで九の砦・十の砦へ着くころ。#199 の目安）。
			-- 下限に着くのは 640 秒
			HeruByo = 0.75,
			-- 人ごとの 1 秒に減る量（#199 の PM判断 2026-11-27 17:10。書いていない人は HeruByo）。同じ速さだと、助けていない人が
			-- 同じ秒に半分を切って苦戦の一言が並ぶので、ずらす。結は 150 秒に半分・210 秒に瀕死の合図・240 秒に下限（五の砦へ
			-- 着く前に一言が出る）。餡音は紫苑（HeruByo のまま）の約 30 秒後に半分（429 秒）。仮の値
			HitoHeruByo = {
				KariYui = 2.0,
				KariAnne = 0.70,
			},
			-- 助けた時に、体力がこの割合（上限に対して）より少なければ、ここまで戻す（#199 の PM判断 2026-11-27 17:10。本人の
			-- 依頼には無い追加で、仮の値）。下限で助けた人が、その後の砦ですぐ 0 になって防げない敗北になるのを避ける。
			-- 0 にすると戻さない（助けた時の体力のまま）
			TasukeModoshiRate = 0.5,
			-- 助けられる前の、人物の部隊の兵数の下限（Butai の Heisu に対する割合。40 の 5 割で 20。#159 の PM判断 2026-11-27 17:10
			-- の do 2。仮の変更）。囲まれている間は、交戦でも個体の撃破でもこれより下へ減らない（開幕の令の部隊が 90 秒で 0 に
			-- なっていた）。助けた後は今までどおり 0 まで減り、補充しない。0 にすると下限なし。
			-- 2026-11-27 夜に 0.5 → 0 へ戻した（PM判断 20:08 の ask①。下限の間、名札は「兵20」のまま、見えている個体は
			-- 20 → 3 人まで減り、令のそばに味方の兵がいない画になった。仕組みは残してある）
			HeisuKagenRate = 0,
		},
		-- 同行する首領（Stages.luau の shuryoDoko。#159 の PM判断 2026-11-21、本人「ハヤテも一緒に救出に同行」）。
		-- Ban は並びの番号（Narabi の続き。5 は 1 番の Retsu だけ後ろ）、Hani は首領のとどまる範囲の一辺（スタッド。
		-- この中の相手を追い、戦う相手がいなければ並びの位置へ戻る）。仮の値
		Doko = {
			Ban = 5,
			Hani = 120,
		},
		-- 別の拠点へ移る首領（段の効果 ShuryoIdo。#657）の体が、とどまる範囲の中心からこの距離（スタッド）より遅れたら、追いつくまで
		-- 中心を進めない。範囲の半分（Doko の Hani ÷ 2）より小さくする
		ShuryoOkure = 30,
		-- 付いてくる人物の歩く速さ（スタッド/秒）。人物の部隊の進む速さも同じ値にする（部隊と一緒に歩く）。標準の速さ
		-- （Stats 節の HitoHayasa）を持つ人物はそちらが先。どちらにも無い人物は上の WalkSpeed と
		-- Butai の Speed のまま
		-- （アトザは 2026-11-27 に仮の 22 を置いていたが、2026-12-17 から Stats 節の HitoHayasa の伊賀1 の値）
		HitoSpeed = {},
		-- 独立した軍団（Dankai.luau の gunMokuhyo のステージの、助けた後の人物と、同行する首領）の進路（本人の依頼 2026-11-24
		-- 「脱出につながる敵拠点を順に狙う。途中で交戦可能な敵将がいれば足を止めて戦い、撃破または撤退後には再進軍。閉門なら
		-- 手前で待機。最終拠点を取っても生存敵将がいれば棒立ちにならない」。決まりは Tsuiju.luau の shinroOf）。どれも仮の値
		Shinro = {
			-- 個体として出ている敵軍の将が、軍（人物の部隊。全滅していれば人物）からこの距離（スタッド）以内にいれば、進軍を
			-- 止めてその将へ向かう（Kata 節の AggroRange 50 と同じ。将がこちらを狙い始める距離）
			ShoHani = 50,
			-- 次の拠点が閉じた門の向こうか、進路の拠点を全部落とした後に、この距離（スタッド）以内に生きている敵軍の将が
			-- いれば、その将の位置へ向かう（個体が出ていなくても。門の手前から、落とした砦に残った将まで届く広さ。
			-- 三の門の手前から五の砦の中心まで約 155）
			OiHani = 200,
			-- 向かう将を替えるのは、別の将がこの距離（スタッド）以上近いときだけ。前に向かっていた将は、範囲をこの分だけ
			-- 広げて見る（行ったり来たりしない）
			KirikaeSa = 10,
			-- 閉じた門の手前で待つ位置の、門の壁の線からの距離（スタッド）。同行する首領は ShuryoMonMae（人物の後ろ）
			MonMae = 16,
			ShuryoMonMae = 26,
			-- 人物の攻撃が敵軍の将の個体に当たったときの威力（防御で軽減する前。将の防御 12 × 支配エリア 1.2 で 1 撃 約 2.6、Kogeki の Kankaku
			-- 2 秒おき。4 人が打ち続けて毎秒 約 5.4、体力 600 の将を約 110 秒）。下忍への Kogeki の Damage 10 と同じにすると、
			-- 4 人だけで将を約 34 秒で倒せる（将は 4 人を狙わないので、プレイヤーが離れて見ているだけで将が倒れる）。
			-- 難易度を変えない（本人の依頼 2026-11-24「総兵力・難易度は変えない」）ため、将を倒す主役はプレイヤーのままにする値。
			-- 2026-11-24 の Studio の通常操作（値 10 のとき）で、4 人が将に当てたのは五の砦で 21 回・七の砦で 10 回。
			-- 型も単発の攻撃も、将の残りの体力を 1 より下へ減らさない（Tsuiju.shoHeDamageOf。とどめはプレイヤー。#214）
			ShoDamage = 3,
			-- 人物の部隊（下の Butai 節。GoeiKariRei など）の下忍の個体が、敵軍の将の個体へ斬りかかる 1 撃の威力（防御で軽減する前。
			-- #159 の PM判断 2026-11-29 20:11。人物の 1 撃と同じ小さい値）。前は軍団の部隊と同じ個体どうしの 1 撃（軽減の後で
			-- 15〜20）で、人物の型が敵の下忍を減らすと護衛の下忍が将へ届き、岩爺 3 人を 60 秒で 101〜688 削った（型を切ると
			-- 63〜79。2026-11-29 の Studio）。本人の「硬くてなかなか倒されない」（#202）と「今のまま」（#197）へ戻す。軍団の部隊と
			-- 砦の守備の下忍の 1 撃は変えない（JoninService.semeDamageOf）。仮の値で、遊んで確かめた値ではない。
			-- 人物の 1 撃と同じく、将の残りの体力を 1 より下へ減らさない（Tsuiju.shoHeDamageOf。とどめはプレイヤー。#214）。
			-- 同行する首領の直属の部隊の下忍は、同じ威力のままで、今までどおりとどめを刺せる（味方軍の将の側）
			GoeiHeiShoDamage = 3,
		},
		-- 付いてくる人物の部隊（Stages.luau の goeiButai。#159 の PM判断 2026-11-21 18:58「4人各20（仮）の有限の実戦部隊」。
		-- 兵数は 2026-11-22 の PM判断の兵力 2 倍で各 40）。
		-- 人物 1 人に、将なし・帳簿の外の味方軍の部隊を 1 つ付ける。補充しない（合流でも戻さない）。どれも仮の値
		Butai = {
			-- 1 人の部隊の兵数（#159 の PM判断 2026-11-22 の兵力 2 倍で 20 から 40。部隊を付けるのは Iga2Shin だけ）
			Heisu = 40,
			-- 出撃メンバーの誰かが部隊からこの距離（スタッド）以内にいる間だけ交戦する。離れている間は交戦の相手に入れず、
			-- 兵数は減らない（「プレイヤーが該当戦場に入るまでは裏の軍団戦で兵数を減らさず」）。拠点の範囲の半分より広く、
			-- 個体を出す半径（Jittaikaken 節の AppearRadius 120）より狭い
			SentoHani = 60,
			-- 付いてくる間の部隊の進む速さ（スタッド/秒。Butai 節の Speed 12 ではプレイヤーの走り 22〜26 に置いていかれる）
			Speed = 26,
			-- 部隊の個体の歩く速さ（スタッド/秒。Genin 節の WalkSpeed 12 の代わり。増援の Zoen 節の Speed 24 と同じ扱い）
			KotaiSpeed = 26,
			-- 人物がこの距離（スタッド）より動いたら、部隊の行き先を取り直す
			Torinaoshi = 6,
			-- 人物が自分の部隊を率いて戦う（#197 の本人の試遊 2026-11-23「護衛兵扱いではなく、それぞれの軍勢を率いて共闘」。
			-- 決まりは Tsuiju.luau の butaiYakuwariOf・jinOf・hitoSakiOf）。兵数・補充なし・交戦の条件（SentoHani）は変えない。
			-- どれも仮の値で、通常のプレイの後に決め直す
			-- 付いてくる前に、立つ位置からこの距離（スタッド）以内へ来た敵軍の部隊へ向かって交戦する。交戦の条件（SentoHani）
			-- より狭くして、拠点から遠くへ出ていかない
			MamoriHani = 32,
			-- 付いてきてから、追う相手からこの距離（スタッド）以内の敵軍の部隊へ加勢に向かう。前の形（追う相手の横 15〜19 の
			-- 並びの位置から、交戦を始める距離 30 以内の相手と交戦）と、戦う相手の範囲をほぼ同じにする（広げると、無償で補充する
			-- 砦の守備へ次々に向かって、兵 20 の部隊がすぐ尽きる。50 のとき、兵 60 の守備と約 10 秒で 15 → 6。2026-11-23 の Studio）
			KaseiHani = 36,
			-- 兵がこの数以下の部隊は、自分からは加勢に向かわない（残りの兵を保つ。近づいてきた相手とは今までどおり交戦する）
			KaseiMinHeisu = 5,
			-- 向かう相手を替えるのは、別の相手がこの距離（スタッド）以上近いときだけ（行ったり来たりしない）
			KirikaeSa = 8,
			-- 付いてきている部隊から追う相手までがこの距離（スタッド）を超えたら、交戦をやめて追う。人物も、部隊がこれより
			-- 離れている間は追う相手の後ろで戦う。KaseiHani と交戦を始める距離（Kosen 節の StartDistance 30）より広く、
			-- 人物を直接移す距離（UtsusuKyori 80）より狭い
			RidatsuKyori = 70,
			-- 交戦をやめた相手と、交戦を始め直さない秒数（追う相手へ戻る間に捕まり直さない。Kosen 節の RidatsuTime と同じ）
			RidatsuByo = 6,
			-- 人物が、陣（自分の部隊の位置）からこの距離（スタッド。体の縁まで）以内の敵軍の下忍へ自分から近づく。
			-- 攻撃で相手を探す距離（Kogeki の Hani 9）より広い
			SemeHani = 16,
			-- 近づいて止まる、相手の体の縁からの距離（スタッド）。斬る瞬間に当たる距離（Kogeki の Todoku 7）より近い
			SemeMaai = 3,
			-- 相手のいない間に立つ、陣からの距離（スタッド。人物ごとに違う向き。部隊の真ん中に 4 人が重ならない）
			JinZure = 4,
		},
	},

	-- 置物の当たり（#129 の PM判断 2026-11-20。本人の「倉庫とか、柵とかに接触判定つけて。通り抜けられないように」。
	-- OkimonoAtariService、計算は OkimonoAtari.luau）。出撃している間、区画の蔵の胴と拠点の低い柵に、プレイヤーだけを止める
	-- 見えない当たりを置く（両軍の個体は今までどおり通り抜ける。プレースの部品は変えない。ただし Saku の Kiru で切る柵は、
	-- 出撃の間だけ元の部品を見えなくする）。
	-- 実物の寸法は 2026-11-20 に編集中のプレースで読んだ（蔵の腰板は 12.5 × 14.5 で白壁の上の端は 10、柵は厚さ 0.8・高さ 3 で
	-- 拠点の範囲の縁から 1 外）。どれも Studio の歩きでは未確認
	OkimonoAtari = {
		Yuko = true, -- 置くか（窓口の SetOkimonoAtari の上書きが先）
		-- 置かない区画（Workspace.Stages の下の名前。#223 の PM判断 2026-12-01「どの区画でも有効。外す所だけ書く」。前は置く区画を
		-- 書く表 Kukaku で、伊賀1 だけだった）。書いていない区画には、その区画を使うステージに出撃している間、どこでも置く
		-- （蔵 <区画>.Kura と柵 <区画>.KariSenjo.Saku が無い区画には、置く物が無い）。書くのは、当たりで道が塞がるなど
		-- 置けないと分かった区画だけで、理由を横に書く
		Hazusu = {},
		KatamukiMax = 0.01, -- まっすぐ立っているとみなす、部品の上向きの軸の傾き（上下の成分の 1 からのずれ）。傾いた部品には置かない
		-- 窓口で知らせる、出撃地点・拠点の中心・退避地点から当たりまでの水平の距離（スタッド）。これより近いと当たりの中に立たせる恐れ
		ChitenYoyu = 2,
		-- 柵（OkimonoAtari.sakuKukan）。道の障壁の通れる範囲が柵の線を横切る口のうち、柵に切れ目（門）の無い口は当たりにしない
		-- （伊賀の本陣の南と東西の、退避地点への通路。当たりにすると本陣と行き来できなくなる）
		Saku = {
			Kizami = 0.5, -- 柵の線を刻む幅（スタッド）。口の端はこの幅まで前後する
			-- 口かを確かめる、柵の線から内と外への距離（スタッド）。柵は縁から 1 外で、外は縁から 3.5（道の障壁の柵の中）を見る
			MiruKyori = 2.5,
			SotoMax = 3, -- 拠点を囲む柵とみなす、拠点の範囲の縁から柵までの距離の上限（スタッド）
			MonHaba = 6, -- 門とみなす、口の中の柵の切れ目の幅の下限（スタッド。体の幅は 2、今の門は 13.4〜20）
			NagasaMin = 1, -- 当たりにする部分がこれ（スタッド）より短ければ置かない
			AtsusaMin = 1, -- 当たりの厚みの下限（スタッド。見える柵は 0.8）
			-- 当たりの高さの下限（スタッド。下の端から。見える柵は 3 で、今は見える高さのまま）。体の下の端は足もとから 2
			-- （Appearance 節の BoneHipHeight）で柵の上の端との差が 1 しか無く、タッチの自動ジャンプ（StarterPlayer の既定）でも
			-- 越えうる。歩きで乗り越えるなら、ここを上げる（見える柵より上は見えない壁になる）
			TakasaMin = 3,
			-- 当たりにしない区間のある柵を、出撃の間だけ、見える柵もその区間で切るか（#129 の PM判断 2026-11-20 11:45「見える口を
			-- 3 本の退避の通路に合わせる」。OkimonoAtari.kittaSaku）。元の部品を見えなくし、残りの区間に同じ見た目の部品を置く
			-- （当たりを外すときに元へ戻す。プレースには保存しない）。false にすると、見える柵はそのまま（口の区間はすり抜ける）
			Kiru = true,
		},
	},

	-- 障害物の当たり（本人 2026-12-15「伊賀4、木、策、陣幕などにプレイヤーと敵キャラの当たり判定を出して、通り抜けられない
	-- ようにできる？」。ShogaiService・Shogai.luau）。出撃の間、区画の木の幹・竹束・陣幕・木の柵に見えない当たりを置き、
	-- 個体は次に歩く点で回り込む
	Shogai = {
		Yuko = true, -- 置くか（窓口の SetShogai の上書きが先）
		-- 置く区画（Workspace.Stages の下の名前）。区画の Keshiki.Mori*（木）・Keshiki.Takezaba（竹束）・Jin の Jin* の
		-- Maku（陣幕）と SakuNuki（木の柵）・Jin の下の建物（Tatemono）を読む。Jin は区画の直下か Keshiki の下。
		-- 伊賀1 は 2026-12-15 に足した（本人「当たりを置く」。陣を伊賀4 と同じ作りにしたので、建物をすり抜けないように）
		Kukaku = { "Iga4", "Iga1", "Koga1", "Koga2", "Koga3" },
		-- 陣幕・木の柵で両軍の個体も止めるか。false ならプレイヤーだけを止める（木と竹束は両方とも止める）
		KabeKotai = true,
		-- 当たりの高さ（スタッド。部品の下の端から。跳んでも、打ち上げられて飛んでも越えない高さ。打ち上げの体の中心は地面から
		-- 16 近くまで上がる）
		Takasa = 20,
		Shita = 2, -- 当たりを部品の下の端より下へ伸ばす長さ（スタッド。斜面で足もとに隙間を作らない）
		AtsusaMin = 1, -- 陣幕・柵の当たりの厚みの下限（スタッド。見える幕は 0.2）
		MikiMin = 0.8, -- 幹の半径の下限（スタッド）
		Hankei = 1.2, -- 回り込みで見る個体の体の半径（スタッド）
		Yoyu = 1.5, -- 回り込みの寄り道の点を、太らせた障害物からさらに離す長さ（スタッド）
		Mae = 24, -- 回り込みで見る、行き先へ向かう線の先の長さ（スタッド）
		Masu = 32, -- 障害物を入れる水平の升目の一辺（スタッド）
		-- 回り込みでは、同じ線の上に並ぶ陣幕・柵のうち、すき間がこれ（スタッド）より狭いものを 1 枚にまとめる（体が通れない
		-- 継ぎ目の角で行き来しない）
		Tsunagu = 4,
		-- 建物と陣の道具（本人 2026-12-15「建物にも付けて」）。1 行が 1 つの種類で、地面に立つ部品の名前（末尾の数字を除く）を
		-- 並べる。区画の Jin の下の Model（門の壁の化粧 Kabe*・門の構え Mon* を除く）ごとに、同じ種類の部品のうち近いものを
		-- まとめて、角を囲む 1 つの箱にする。屋根・軒・欄干は入れない（見える壁より外へ見えない壁が出る）。祭壇・鳥居は
		-- 通れるまま（祭壇の灯へ寄る・鳥居をくぐる）。俵・木箱・桶などの小さな道具も通れるまま
		Tatemono = {
			{ "KuraDai", "KuraKoshi", "KuraKabe", "KuraTo" }, -- 蔵
			{ "HozoDai", "HozoNamako", "HozoKabe", "HozoTo" }, -- 絵巻蔵
			{ "OyaguraDai", "OyaguraKoshi", "OyaguraIkkai" }, -- 大櫓
			{ "BakuOku", "BakuWaki" }, -- 幕舎
			{ "TeppoHashira", "TeppoMune" }, -- 鉄砲櫓
			{ "MonomiAshi" }, -- 物見櫓（足の囲み）
			{ "IdoIzutsu" }, -- 井戸
			{ "SakaKui" }, -- 逆茂木
			{ "TateIta" }, -- 置き盾
			{ "TabaTake" }, -- 陣の竹束
			{ "ShiroDai" }, -- 城の建物の礎石と石垣（天守・隅櫓・二重櫓・蔵・屋敷・長屋。甲賀3 の Koga3Shiro.luau が付ける名前。#695）
			{ "ShiroAshi" }, -- 城の物見櫓（足と貫の囲み）
			{ "ShiroMiki" }, -- 城の松の幹
		},
		TatemonoChikasa = 1.5, -- 同じ建物とみなす、部品の外箱どうしの水平のすき間の上限（スタッド）
		-- 木のメッシュ（MeshId の数字）ごとの幹の形。高さ H に対する半径 r と、部品の中心から X・Z の軸へのずれ x・z。
		-- Meshy の元の GLB（~/musou-work/props/trees）を、地面から体の高さの輪切りで測った値（2026-12-15）。Roblox の部品は
		-- GLB から Y の軸のまわりに 180° 回っている（松の幹で確かめた）ので、x・z は GLB の値の符号を逆にしてある
		Miki = {
			["75926666686059"] = { r = 0.038, x = 0, z = 0 }, -- 杉
			["70955111194296"] = { r = 0.038, x = 0, z = 0 }, -- 杉
			["98158703314789"] = { r = 0.08, x = 0.125, z = -0.015 }, -- 松（matsu1）
			["123564000994180"] = { r = 0.09, x = 0.2, z = 0 }, -- 松（matsu2）
			["96708509511797"] = { r = 0.04, x = 0, z = 0.01 }, -- 紅葉
			["82368296838638"] = { r = 0.095, x = 0.008, z = 0.007 }, -- 竹（take2）
			["138557685985590"] = { r = 0.095, x = -0.006, z = -0.004 }, -- 竹（take1）
		},
	},

	-- 遠くに見える敵の大軍（#675。列の表と計算は Taigun.luau、描くのは TaigunController）。見た目だけで、当たりも影も無い
	Taigun = {
		-- 体が列の正面へこの距離より近い間と、列の裏へ回った間は出さない（スタッド。本当の隊と見間違えない遠さ）。Yoyu は、
		-- 出し直すまでに余分に離れる距離。Tooi より遠い列も出さない（列の欄 tooi で列ごとに変える）。イベントシーンの間は、体の
		-- 代わりにカメラから測る（#692）
		Chikai = 90,
		Yoyu = 12,
		Tooi = 800,
		-- 部品の数の上限。1 列と、同時に出す全部
		RetsuJogen = 40,
		GokeiJogen = 150,
		-- 列が浮かび上がる・消える秒と、旗の揺れと浮かび上がりを書く回数（1 秒あたり）
		FadeByo = 2.5,
		Koma = 10,
		-- 列の種類。Mure は群れの帯の数、Yari は 1 人あたりの槍の数、Hata は旗、Taimatsu は松明の数、Futosa は兵と旗の布の
		-- 大きさの倍率、TaimatsuBai は松明の大きさの倍率（省くと 1）。Oku は谷の奥の遠い列、Jin は陣、One は尾根の上（空を背に
		-- する。帯は無い）、Yama は夜の山に並ぶ灯（#692。約 1000〜1300 先から見る。縦 1080 の画で 1 スタッドが約 0.6 画素なので、
		-- 灯を 5 倍にして約 3 × 5 画素で写す。灯は散らすので、隣どうしが必ず離れるのは、列の幅 500 以上（幅 ÷ 松明の数 × 0.3
		-- が灯の幅 5 以上）。400 で 7 列に 1 列、300 で 3 列に 2 列は、どこかの灯が隣と重なる）
		Shurui = {
			Oku = { Mure = 2, Yari = 0, Hata = 4, Taimatsu = 1, Tsuchikemuri = true, Futosa = 1.5 },
			Jin = { Mure = 3, Yari = 0.5, Hata = 5, Taimatsu = 2, Tsuchikemuri = true, Futosa = 1 },
			One = { Mure = 0, Yari = 0.5, Hata = 3, Taimatsu = 0, Tsuchikemuri = false, Futosa = 1 },
			Yama = { Mure = 0, Yari = 0, Hata = 2, Taimatsu = 30, Tsuchikemuri = false, Futosa = 1.5, TaimatsuBai = 5 },
			-- Kakomi はシーンで人を囲む列（#699。約 110〜130 先から見る）。灯を多くして、1 列で画の半分の端から端まで埋める
			Kakomi = { Mure = 2, Yari = 0, Hata = 5, Taimatsu = 12, Tsuchikemuri = false, Futosa = 1 },
		},
		-- 逆光で黒く沈む色。高さは地面から（スタッド）
		Mure = { Takasa = 3.7, Oku = 5, Iro = { 30, 21, 21 } },
		Hei = { Takasa = 5.2, Haba = 2.1, Iro = { 38, 26, 24 } },
		Yari = { Takasa = 9.5, Haba = 0.28, Iro = { 28, 21, 20 } },
		-- Yure は布の振れ（度）、YureByo は 1 往復の秒。IroKumi は軍ごとの布の色の組（列の欄 iro で選ぶ。省いた列は Iro。#692）。
		-- 伊賀の紺と風魔の紫は、夜に離れて見ても見分けが付くよう、クランの色（Colors.Clan）より明るく離した仮の値
		Hata = {
			Takasa = 12,
			Sao = 0.32,
			NunoTakasa = 5.4,
			NunoHaba = 2.2,
			Iro = { { 84, 24, 28 }, { 72, 20, 26 } },
			IroKumi = {
				Iga = { { 54, 74, 136 }, { 46, 63, 118 } },
				Fuma = { { 132, 54, 146 }, { 114, 46, 128 } },
			},
			Yure = 16,
			YureByo = 2.6,
		},
		Taimatsu = { Takasa = 7.6, Nagasa = 1.7, Haba = 1, Iro = { 255, 150, 60 } },
		Tsuchikemuri = {
			Rate = 3,
			Jumyo = { 3, 4.5 },
			Okisa = { 5, 13 },
			Hayasa = { 0.5, 1.5 },
			Toumei = 0.82,
			Iro = { 120, 92, 74 },
		},
	},

	-- 見た目を作る重さの上限（#317 の仮の値。計算は Omosa.luau、記録はクライアントの KataEnshutsuController・
	-- OkimonoEgakuController）。1 つの型（置物の描き手も）の、1 フレームの処理の ms と、1 フレームに作る部品（Part）の数。
	-- 超えた型は、先に作って隠しておくか、数フレームに分けて出して収める
	Omosa = {
		Ms = 2,
		Buhin = 120,
		-- 記録を Attribute に書き直す間隔（秒）。最大が変わった時はすぐ書く
		KakuByo = 0.5,
		-- 置物の描き手（OkimonoEgakuController）が 1 フレームに組む置物の数（#317 の PM判断 2026-12-06。組むのを待ち行列
		-- KumuMachi.luau に並べ、残りは次のフレームへ。攻城兵器 3 つを同じフレームに組むと 3.06 ms だった）
		OkimonoKumu = 1,
	},

	-- 部隊の飛び道具（#402。本人 2026-12-07 の伊賀4 の鉄砲。計算は Tobidogu.luau、動かすのは TobidoguService）。配置の部隊の
	-- 省ける欄 tobidogu（Haichi.luau）に種類の ID を書いた部隊は、狙う → 一斉に撃つ → 込め直す、をくり返す。弾の物体は
	-- 飛ばさず、狙う間だけ地面に射線の帯を出し、撃つ瞬間に帯の中の相手へ当てる。どれも PM の仮の値
	Tobidogu = {
		Kankaku = 0.1, -- 周期を進める間隔（秒）
		-- 同時に出す射線の帯の上限（本。スマホの重さ。親 #398）。枠が無い隊は、空くまで狙い始めない。見せる隊が同時に狙う時は、
		-- 残りの枠を狙い始める隊とすぐ後に狙える隊で分けて配る（1 隊に最低 1 本、構えた人数まで。#504 の PM判断 2026-12-11）
		ObiMax = 8,
		-- 隊からこの距離（スタッド）の内に出撃メンバーがいる時だけ、帯を出して枠を使う。誰も見ていない隊は、帯を出さずに
		-- データの上だけで撃つ（枠を使わない）。この内でも、個体が出ていない隊で、下忍の個体の出ない距離（Jittaikaken 節の
		-- AppearRadius の外）の隊は、撃ち手が出ないので帯を出さずに撃つ（#567）
		ObiKyori = 220,
		-- 撃ち手（#503）: 帯を出す隊は、構えた下忍の体（持ち場の印が付いて席で待っていない、のけぞっていない体）が 1 人以上
		-- いる時だけ撃ち、帯は 1 本ずつ別の体から出す（帯の数は体の数まで）。体が 1 人もいなければ撃たず、個体の枠の優先
		-- （ButaiService.setWakuSaki）でこの数まで先に体を出させる
		UteYobu = 3,
		-- 建物の撃ち口（配置の飛び道具の欄 uchiguchi）から、この距離（スタッド）の内に構えた体が立っていれば、帯をその口から出す
		UchiguchiHankei = 5,
		-- 帯の中かを測る時に、相手の半径として足す長さ（スタッド）。プレイヤーは体の中心が帯から出れば当たらない
		PlayerHankei = 0,
		ShoHankei = 2,
		ButaiHankei = 10,
		-- 結の花吹雪（判定の見た目 Hanafubuki）が、出てから射線を遮る秒（花びらが舞っている間。Kata 節の Hanafubuki の
		-- Hanabira の Dasu + Jumyo に近い値）
		HanafubukiSaegiri = 2,
		-- 射線の帯の見た目（クライアントの ShasenController。将の型の予兆の板 Combat/Vfx.area と同じ作りの平たい板）
		Obi = {
			Atsumi = 0.2, -- 板の厚み（スタッド）
			Uki = 0.15, -- 地面から浮かせる高さ（スタッド）
			Toumei = 0.7, -- 面の透明度
			Iro = { 255, 60, 40 }, -- 面の色
			SenIro = { 255, 148, 137 }, -- 外周の線の色
			Hikari = 0.12, -- 撃った瞬間に帯を白く光らせる秒
			MinimapIro = { 255, 90, 60 }, -- ミニマップに出す射線の色
		},
		Shurui = {
			-- 鉄砲（親 #398 の「鉄砲」）
			Teppo = {
				Nerai = 1.2, -- 狙う秒（射線の帯を出している間）
				Komenaoshi = 3.5, -- 撃ってから次に狙い始めるまでの秒
				Midare = 20, -- 率いる将（鉄砲頭）を倒された隊が乱れて撃たない秒
				Shatei = 80, -- 隊の位置からこの距離（スタッド）の内の相手を狙う
				Nagasa = 90, -- 帯の長さ（スタッド）
				Haba = 5, -- 帯の幅（スタッド）
				-- 1 回の斉射の帯の数の上限。見せる隊は構えた体（並びの前の列の席の体。Kumi の Narabi）の数まで（#504。1 本 = 1 人）。
				-- 狙う相手が足りない分は、1 人目の左右へ Hirogari 度ずつ開いて並べる
				Hon = 4,
				Hirogari = 12,
				Iryoku = 30, -- プレイヤー・将・下忍の個体に与える威力（受ける側の防御で軽減する前）
				Reaction = "Flinch",
				GuardWaru = true, -- ガードを割る当たりか（Damage.luau の guardWaru。本人 2026-12-07「一発でガードが割れ、大きな隙」）
				HeisuSongai = 2, -- 帯 1 本が、相手の部隊の個体として出ていない兵に与える損害（兵数）
				-- 見せない隊（ObiKyori の内に出撃メンバーがいない隊）のデータの斉射 1 回で、出ていない兵に与える損害の合計の上限
				-- （兵数。帯 1 本ごとに HeisuSongai ずつ、この値まで。帯の本数 Hon で強さが変わらない。#504 の PM判断 2026-12-11）
				DataSongai = 6,
				Oto = "ZanbatoHit", -- 撃つ音（Sounds.luau の名前。鉄砲の音を登録するまでの代わり）
				AmeSerifu = "TobidoguHinawa", -- 雨が降り出して撃てなくなった時の、隊の将（鉄砲頭）の一言（#404）
				Kumi = "Teppo", -- 隊の下忍の個体が持ち場で流すモーションの組（#403。鉄砲の組）
				Juko = true, -- 銃（#476。狙う間の銃口のきらめき・撃つ瞬間の火と弾の筋）
			},
		},
		-- 銃の帯の見た目（#476。種類の行の Juko が true の帯。描くのは ShasenController、部品は client の Juko.luau、計算は
		-- JukoMitame.luau）。出どころは帯の始め（撃ち手の体か狭間。狙撃の型は行の JukoIchi の銃口）で、高さはサーバーの煙と同じ地面 +Takasa。煙と音は
		-- 今までどおりサーバー（TobidoguService）が出す。どれも見た目の仮の値
		Juko = {
			-- 狙っている間の銃口のきらめき（画面のピクセルの大きさの十字の光。遠くからも同じ大きさで見える）。撃つ時刻まで
			-- Kankaku 秒ごとに瞬き、撃つ時刻に近いほど速く瞬く
			Kirameki = {
				Takasa = 3, -- 地面からの高さ（スタッド。サーバーの煙と同じ）
				Ookisa = 30, -- 十字の大きさ（ピクセル）
				Kankaku = 0.45, -- 瞬きの周期（秒。撃つ時刻の 1 秒前からは半分）
				Iro = { 255, 236, 170 },
				Toumei = 0.05, -- いちばん明るい時の透明度
			},
			-- 撃った瞬間の火（銃口から帯の向きへ伸びる光る部品と、画面のピクセルの大きさの閃光と、明かり）
			Hi = {
				Byo = 0.16, -- 出ている秒（その間に消える）
				Nagasa = 3, -- 火の長さ（スタッド）
				Futosa = 1.2, -- 火の太さ（スタッド）
				Iro = { 255, 196, 96 },
				Toumei = 0.05, -- 出た瞬間の透明度
				Hikari = 16, -- 明かりの届く距離（スタッド）
				Ookisa = 70, -- 閃光の大きさ（ピクセル）
			},
			-- 帯の上を走る弾の筋（細い光の線。出どころから帯の先へ）
			Tama = {
				Hayasa = 360, -- 走る速さ（スタッド/秒。帯の長さ 90 を 0.25 秒）
				Nagasa = 12, -- 筋の長さ（スタッド）
				Futosa = 0.22, -- 筋の太さ（スタッド）
				Iro = { 255, 240, 190 },
				Toumei = 0.1,
				Takasa = 2.5, -- 帯の先の、地面からの高さ（スタッド。体の胸の高さ）
			},
		},
		-- 兵の組（#403。飛び道具の隊の下忍の個体が、撃てる間、持ち場で構える・狙う・撃つ・込め直す。計算は HeiKumi.luau、
		-- 骨へ書くのは HeiKumiController、持ち場に留めるのは EnemyService）。どれも見た目を見る前の仮の値
		Kumi = {
			Utsuri = 0.15, -- 姿が替わる時に、前の姿から重ねて移る秒
			UtsuUtsuri = 0.02, -- 撃つ姿へ移る秒（跳ねを薄めないよう短い）
			Iri = 0.2, -- 組の姿へ入る・抜ける秒（体の印が付いた・のけぞりなどの反応へ譲る・戻る）
			-- 持ち場で止まった体の向きと、狙う向きの差がこの角度（度）より大きければ、狙う向きへ向き直る
			MukiYurumi = 6,
			-- カメラからこの距離（スタッド）より遠い体には、骨を書かない（下忍の待機のまま。持ち物は持たせたまま）
			KakuKyori = 180,
			-- 組ごとの並べ方（#425 の PM判断 2026-12-08 10:55。計算は HeiKumiNarabi.luau、席を配るのは EnemyService）。行のある組の
			-- 個体は、持ち場で構える間、帯の元（隊の位置）の後ろに、並びの向き（最後に狙った向き）と直角の横の列で並ぶ。
			-- 行の無い組は、今までどおり部隊の位置の周りの円（GeninKotai 節の Spread）の中の自分の位置。どれも見た目を見る前の仮の値
			Narabi = {
				Teppo = {
					-- 列の数（前の列から後ろへ）。#504 の本人の依頼 2026-12-11「並んでるのに3列ぐらいしかしゃせんがない」で、構えて
					-- 並ぶのは前の 1 列だけにした（1 本の帯 = 席の 1 人。種類の行の Hon を上限に、構えた体の数だけ帯を出す）
					Retsu = 1,
					-- 1 列の席の数の上限。配る席は Retsu × Yoko（4）まで。それより多い体は構えずに後ろで待ち（MachiUshiro）、前の体が
					-- 倒れて席が空いたら 1 人ずつ前へ出て構える。将の体の周りの穴と遮る物に掛かる席は配らないので、その分だけ構える
					-- 体（帯）が減る。遊んで決める仮の値（#504 の PM判断 2026-12-11 17:10「4 人から始める」）
					Yoko = 4,
					-- 列の中の隣の席との間（スタッド）。席をもらった体は重なっても席を譲らない（EnemyService）ので、体の半径 2 の
					-- 2 倍より詰めて肩を並べられる
					Aida = 3,
					RetsuAida = 3, -- 前の列と後ろの列の間（スタッド）
					Chidori = 0.5, -- 1 つおきの列を横へずらす量（Aida に対する割合。前の列の体の間から後ろの列が撃つ）
					-- 帯の元（隊の位置）から、いちばん前の列までの後ろへの距離（スタッド）。隊の位置に立つ将の体の周りの穴
					-- （Kasanari 節の ShoAna。将 2 + 下忍 2 + 1）に AnaYoyu を足した距離より遠く（将が帯の元に立っていれば列は割れない）
					Ushiro = 6,
					-- 席からこの距離（スタッド）の内に着いたら止まる。歩く体は目標の手前 0.8 で止まるので、席の少し先を目指して歩く
					Yurumi = 0.6,
					-- 狙う向きが並びの向きからこの角度（度）より大きく外れたら、狙う向きへ並び直す（狙うたびには並び直さない）
					MukiKae = 30,
					-- 席を配る時に、将の体の周りの穴（EnemyService が避ける円）の半径に足す余裕（スタッド）。この内に掛かる席は
					-- 配らず、掛からない席を真ん中から外へ順に使う（列が将の左右に割れる）。着く幅 Yurumi より広くして、席に
					-- 着いた体が穴に入らないようにする
					AnaYoyu = 0.7,
					-- 遮る物（竹束・土塁。飛び道具の遮る物の箱）を、席を配る時にこの幅（スタッド）だけ広げて見る（体が重ならない）
					HakoYoyu = 1,
					-- もらった席が穴か遮る物に掛かったまま、この秒が過ぎたら、席を返して掛からない席を取り直す（将が列の中へ
					-- 来て立ち止まった時。通り過ぎるだけなら、今までどおり穴の縁へよけて戻る）
					AnaMachi = 2,
					-- 席をもらえなかった体（配る席は Retsu × Yoko まで。#425 の PM判断 2026-12-08 13:15 の (b)）が待つ円の中心の、
					-- 帯の元から並びの向きの後ろへの距離（スタッド）。円は今までどおり GeninKotai 節の Spread（10）。後ろの列
					-- （Ushiro + RetsuAida = 9）と円が重ならないよう、9 + 10 より遠く
					MachiUshiro = 22,
					-- 1 つの隊が一度に場に出す下忍の個体の数の上限（#532。本人 2026-12-12「一度に出る人数だけ減らせばいいよ」）。構える
					-- 4（Retsu × Yoko）+ 後ろで待つ 2。隊の兵数は減らさず、空いた個体の枠はほかの部隊へ回る（GeninKotai.luau の「出す数の
					-- 上限」）。この組の隊すべて（鉄砲櫓・段の効果で出る隊・窮地の伏せ鉄砲・雨で斬りに来る間も）に効く。仮の値
					KotaiJogen = 6,
					-- 席の体が倒れてから、その席を空けたままにする秒（#532。本人「弾幕減らせるからおもしろいしょ」）。この間は隊の帯が
					-- その分だけ減り、過ぎたら後ろで待つ体が歩いて席に入る。倒れた時だけで、部隊へ戻った体・並び直しでは待たない。仮の値
					SekiMachi = 10,
				},
			},
			-- 組ごとの銃口の火（#425。斉射の瞬間に、持ち物の銃口の Attachment（HeiKumi.JUKO）の先へ端末が出す光る部品。
			-- 描くのは HeiKumiController。煙と音は今までどおり 1 隊に 1 つ）。行の無い組は出さない
			Hi = {
				Teppo = {
					Max = 8, -- 1 回の斉射（1 隊）で火を出す体の上限（スマホの重さ。カメラに近い体から選ぶ）
					Byo = 0.12, -- 火が出ている秒
					Okure = 0.3, -- 撃つ時刻からこの秒より遅れて知った斉射には出さない（途中参加・読み込みの遅れ）
					Nagasa = 2.4, -- 火の長さ（銃口から筒の向きへ。スタッド。射程の端から見ても読める大きさ）
					Futosa = 1, -- 火の太さ（スタッド）
					Toumei = 0.05, -- 出た瞬間の透明度（Byo の間に 1 へ）
					Iro = { 255, 206, 110 }, -- 火の色
				},
			},
		},
		-- 狙撃（#405。伊賀4 の最後の祈りの、孫市の狙撃。段の表 Dankai.luau の欄 sogeki の行の種類。計算は Tobidogu.luau、
		-- 動かすのは TobidoguService）。行の段の番の間、撃つ将が狙う将へ 1 発ずつ撃つ。狙う間は、狙う将の手前に射線の帯
		-- （鉄砲と同じ帯）を出し、撃つ瞬間に帯の中へ割って入っているプレイヤーがいれば、帯の元にいちばん近い 1 人が受ける
		-- （狙う将は無事）。いなければ狙う将が受ける。弾の物体は飛ばさない。どれも PM の仮の値
		Sogeki = {
			-- 一発必中の狙撃（孫市。型は #409）
			Ippatsu = {
				Hajime = 6, -- 段の番が来てから、1 発目を狙い始めるまでの秒
				Kankaku = 10, -- 狙い始めから、次の発を狙い始めるまでの秒（本文「狙撃の間は 10 秒ほど空ける」）
				Kaisu = 3, -- 撃つ回数（6・16・26 秒に狙い始め、9・19・29 秒に撃つ。最後の祈りの 30 秒の内）
				Nerai = 3, -- 狙う秒（長い赤い線を出している間）
				Nagasa = 45, -- 帯の長さ（狙う将から、撃つ将の向きへ。スタッド）。祭壇の台の上に収まる長さ
				Haba = 6, -- 帯の幅（スタッド）
				Iryoku = 30, -- 割って入ったプレイヤーに与える威力（鉄砲と同じ。受ける側の防御で軽減する前）
				Reaction = "Flinch",
				GuardWaru = true, -- ガードで受けると一発で割れる（鉄砲と同じ）
				-- 誰も割って入らなかった時に、狙われた将が失う体力（体力の上限に対する割合。3 発とも通ると倒れる）
				MatoWariai = 0.34,
				Oto = "ZanbatoHit", -- 撃つ音（鉄砲の音を登録するまでの代わり）
				-- 孫市の狙撃の型（#409）でプレイヤーを狙う時、撃つ前のこの秒は帯を止める（帯が止まったら横へ出て避ける）
				Kotei = 1,
				Juko = true, -- 銃（#476。狙う間の銃口のきらめき・撃つ瞬間の火と弾の筋）
				-- 狙う姿の右の拳銃の銃口（#476）。孫市の動き MagoichiSogeki の 0.4〜3.0 秒の姿を型紙の骨で解いた値。帯の始めは体の
				-- 真ん中（相手が Nagasa より遠くへ離れると、そこから離れた分だけ相手の側）なので、銃口とは別に持つ
				JukoIchi = { Mae = 2.5, Migi = 0.35, Ue = 0.2 },
			},
			-- 忍びいろは（イチヤ。型は #412）。筆で空に書いた虹色の字が光り、狙う秒の終わりに帯に沿って相手へ飛ぶ。型だけが読み、
			-- 段の表の狙撃には使わない（Hajime・Kankaku・Kaisu・MatoWariai は段の表の狙撃だけが読む）
			Iroha = {
				Hajime = 0,
				Kankaku = 0,
				Kaisu = 1,
				Nerai = 1.8, -- 字を書いて光らせる秒（帯を出している間）
				Nagasa = 34, -- 帯の長さ（型の間合い Maai と同じ）
				Haba = 5,
				Iryoku = 18, -- 受けたプレイヤーへの威力（鉄砲の 30 より弱い）
				Reaction = "Flinch",
				GuardWaru = false, -- ガードで防げる
				MatoWariai = 0,
				Oto = "KinkyuKaihi", -- 字が飛ぶ音（筆の音を登録するまでの代わり）
				Kotei = 0.7, -- 飛ぶ前のこの秒は帯を止める（帯が止まったら横へ出る）
				Moji = {
					Takasa = 7,
					Okisa = 3,
					Hayasa = 70,
					Iro = {
						{ 255, 90, 90 },
						{ 255, 170, 70 },
						{ 255, 230, 90 },
						{ 110, 230, 120 },
						{ 90, 200, 255 },
						{ 120, 130, 255 },
						{ 200, 120, 255 },
					},
				},
			},
		},
	},

	-- 撃たれた向きの印（#476。遠くからの当たり（Damage.Attack の tooku。部隊の飛び道具と狙撃）で体力が減った時、画面の端に
	-- 撃たれた向きの印を短く出す。サーバーは当たりの時に Player の Attribute へ出どころの点を書き、画面（UtaretaMukiController）
	-- が描く。位置の計算は UtaretaMuki.luau）。どれも見た目の仮の値
	UtaretaMuki = {
		Byo = 1.2, -- 出ている秒
		Kieru = 0.4, -- 終わりのこの秒で消えていく
		Ookisa = 40, -- 印の大きさ（ピクセル。正方形）
		Hashi = 16, -- 画面（安全な範囲）の端からの余白（ピクセル）
		Aida = 8, -- タッチの操作ボタンとの間（ピクセル）。ボタンに掛かる時は、同じ向きのまま画面の中へ寄せる
		Kizami = 4, -- 中へ寄せる刻み（ピクセル）
		Max = 3, -- 同時に出す印の数
		Furusa = 3, -- 当たりからこの秒より後に知った知らせは出さない（途中参加・出現し直し）
		Iro = { 255, 72, 48 },
	},

	-- 天気（#404。晴れ・曇り・雨。計算は Tenki.luau、持つのは TenkiService、画面は TenkiController と KeshikiController）。
	-- ステージの状態の 1 つで、ステージ ID では分けない（始めの天気はステージの定義の省ける欄 tenki。無ければ晴れ）。
	-- 切り替わりは、切り替わった時刻からの経過だけで全員の画面を同じに進める。どれも見た目を見る前の仮の値
	Tenki = {
		Kirikae = 3, -- 空・霧・光が、前の天気の姿から今の天気の姿へ切り替わる秒
		Ame = {
			-- 雨へ切り替わってから降り出すまでの秒（空が暗くなり雷が鳴る間）。この後から、サーバーは「雨」として扱う
			-- （飛び道具が撃てなくなる。Tenki.futteiruKa）
			FuriMachi = 2,
			FuriByo = 2.5, -- 降り出してから降りきるまでの秒（粒の数と雨の音を 0 から上げる）
			YamiByo = 4, -- 雨からほかの天気へ切り替わってから、粒と音が消えるまでの秒
		},
		-- 雨へ切り替わる時の雷。At は切り替わってからの秒（その時に光と音。全員の画面で同じ時）、Hikari は画面の明るさに足す
		-- 値（色の補正の Brightness）、HikariYowai は動きを減らす設定の時の値、Byo は光が消えるまでの秒、Oto は Sounds.luau の名前
		Kaminari = { At = { 0.8, 1.9 }, Hikari = 0.42, HikariYowai = 0.1, Byo = 0.4, Oto = "TenkiKaminari" },
		-- 雨の粒（クライアントだけ。カメラに付いて動く見えない箱 1 つと ParticleEmitter 1 つ。カメラの周りにだけ降らせる）
		Tsubu = {
			Texture = "rbxasset://textures/particles/smoke_main.dds",
			-- 1 秒に出す粒の数（降りきった時）。同時に出ている粒は Rate × Jumyo で、PC 約 170・重い端末 約 100・
			-- スマホ（重い端末で小さい画面）約 60
			Rate = 260,
			OmoiBai = 0.6, -- 重い端末（スマホ・タブレット。Tanmatsu.omoiOf）の倍率
			ChiisaiBai = 0.6, -- 小さい画面（Tanmatsu.chiisaiOf）の倍率
			Haba = 90, -- 粒を出す箱の幅と奥行き（スタッド）
			Takasa = 2, -- 箱の高さ
			Ue = 30, -- 箱の中心の、カメラからの高さ
			Mae = 24, -- 箱の中心を、カメラの向く方（水平）へ寄せる長さ
			Jumyo = { 0.55, 0.65 }, -- 粒の寿命（秒）の下限と上限
			Hayasa = { 85, 105 }, -- 落ちる速さ（スタッド/秒）
			Kaze = { 6, 0, 3 }, -- 粒に掛ける加速（風。スタッド/秒²）
			Okisa = 1, -- 粒の太さ
			-- 粒を落ちる向きへ細長く伸ばす強さ（ParticleEmitter の Squash。-3〜0。向きが VelocityParallel の時は負で落ちる向きへ
			-- 伸びる。正だと横へつぶれて筋が見えない。2026-12-08 に Studio の画で確かめた）
			Nobashi = -2.7,
			Toumei = 0.4, -- 粒の透明度
			-- 小さい画面（スマホ幅）の粒の太さと透明度（#401 の PM判断 2026-12-08 07:15。スマホ幅・低い画質では、粒 93.6 の筋が
			-- ごく薄かった。粒の数は増やさず、太さと濃さで見せる）。スマホ幅の表示域の高さ（388）はタブレット幅（819）の
			-- 0.47 倍で、同じ太さの粒は画面の上で半分の幅になるので、太さを 2 倍にしてタブレット幅と同じ幅にそろえ、粒が
			-- PC の 0.36 倍に減るぶん濃くする。画面で合わせる前の仮の値
			ChiisaiOkisa = 2,
			ChiisaiToumei = 0.25,
			Iro = { 200, 212, 230 },
			Hikari = 0.25, -- 粒の LightEmission
		},
		-- 雨が降り出してから、飛び道具の隊の将が「火縄が…！」と言うまでの秒（TobidoguService）
		SerifuMachi = 0.6,
		-- 天気ごとの、空・霧・光の共通の変え方（景色の行に Tenki の欄が無い区画・行の無い区画に使う仮の値。行の欄があれば
		-- その行の値。#401 が伊賀4 の行に書く）。晴れは書かない
		Kae = {
			Kumori = {
				Akarusa = 0.7,
				Roshutsu = -0.1,
				Ambient = 0.9,
				Kankyo = 0.85,
				KiriDensity = 0.06,
				KiriHaze = 0.6,
				KiriGlare = 0.5,
				KiriIro = { 176, 182, 192 },
				KiriMaze = 0.4,
				Saido = -0.12,
				Contrast = 0,
				Tint = { 232, 236, 244 },
				TintMaze = 0.5,
				Bloom = 0.8,
				SunRays = 0.3,
				KumoCover = 0.8,
				KumoDensity = 0.7,
				KumoIro = { 170, 174, 184 },
				KumoMaze = 0.6,
			},
			Ame = {
				Akarusa = 0.4,
				Roshutsu = -0.35,
				Ambient = 0.72,
				Kankyo = 0.7,
				KiriDensity = 0.14,
				KiriHaze = 1.4,
				KiriGlare = 0.2,
				KiriIro = { 128, 138, 154 },
				KiriMaze = 0.7,
				Saido = -0.28,
				Contrast = 0.06,
				Tint = { 206, 216, 236 },
				TintMaze = 0.8,
				Bloom = 0.6,
				SunRays = 0,
				KumoCover = 0.95,
				KumoDensity = 0.9,
				KumoIro = { 96, 102, 116 },
				KumoMaze = 0.85,
			},
		},
	},
}

-- 表 value の深い写し
local function utsushi(value: any): any
	if type(value) ~= "table" then
		return value
	end
	local copy = {}
	for key, item in value do
		copy[key] = utsushi(item)
	end
	return copy
end

-- 毒の武器種（酉花。#141 の PM判断 2026-11-01 16:07）。判定の形・時間・威力は手裏剣セットと同じ（C4 の半径と威力だけは下で上書き）で、C4 の煙玉・C5 の八方の撒き・
-- C6 の雨と締めの当たりを毒にする（毒は Poison 節）。手足・弧・モーションは武器種ごとの表（Kiseki.luau・Furinuki 節・Motions.luau）
do
	local doku = utsushi(Config.Bukishu.Shuriken) :: BukishuDef
	for _, step in { 4, 5, 6 } do
		for _, hit in doku.ChargeKogeki[step].Hits :: { HitDef } do
			hit.Doku = true
		end
	end
	-- 刃の C4 だけ半径 14 へ広げた（#579）。酉花の C4 は半径 11 のまま、見た目は同じ爆煙の毒の様式（WazaEgaku/Bakuen。#581）
	-- 威力も刃より低いまま（無傷の下忍は、この一撃と毒 2 回で倒れる）
	local dokuC4 = doku.ChargeKogeki[4].Hits[1]
	dokuC4.Shape.Radius = 11
	dokuC4.Power = 1.8
	Config.Bukishu.Doku = doku
end

-- 伊賀2 の襲来側 3 人の 2 度目の出会い（七の砦の KariSakuyaAto・KariKohakuAto・KariGanziAto。#194）は、最初の出会いと同じ人物なので、
-- キャラクターごとの型（Kata 節の Kojin）とはめの見張り（Hamari）の同じ表を使う
do
	local kojin = Config.Kata.Kojin :: { [string]: { [string]: KataDef } }
	local hamari = Config.Kata.Hamari :: { [string]: HamariDef }
	for _, id in { "KariSakuya", "KariKohaku", "KariGanzi" } do
		kojin[id .. "Ato"] = kojin[id]
		hamari[id .. "Ato"] = hamari[id]
	end
	-- 十一の砦の罠で 3 人出る岩爺（KariGanziGen1〜3。幻術。2026-11-27）も、岩爺の同じ表を使う
	for index = 1, 3 do
		kojin[`KariGanziGen{index}`] = kojin.KariGanzi
		hamari[`KariGanziGen{index}`] = hamari.KariGanzi
	end
	-- 伊賀3 の甲賀の城の岩爺と咲耶（KariGanziJo・KariSakuyaJo。#159）も、同じ人物の同じ表を使う
	for _, id in { "KariGanzi", "KariSakuya" } do
		kojin[id .. "Jo"] = kojin[id]
		hamari[id .. "Jo"] = hamari[id]
	end
	-- 伊賀3 の 4 段の倒せない強敵「狐白でない者」（KariKohakuJo。#249）は、狐白の同じ表を使う
	kojin.KariKohakuJo = kojin.KariKohaku
	hamari.KariKohakuJo = hamari.KariKohaku
end

-- 伊賀3 の甲賀の敵将 5 人（#294〜#298）は、咲耶・狐白・岩爺と同じく自分の型だけを出す（上忍の共通の型は写さない。
-- Ugoki.spec.luau が確かめる）
do
	local kojin = Config.Kata.Kojin :: { [string]: { [string]: KataDef } }
	for _, id in
		{
			"KariOto",
			"KariUka",
			"KariOen",
			"KariKogaBan2",
			"KariKogaBan4",
			"KariIchiya",
			"KariSeori",
			"KariMagoichi",
			"KariBenten",
			"KariNagisa",
			"KariKuon",
			"KariGoko",
			"KariShinra",
			"KariKanaOniIga",
			"KariSekishusaiIga",
		}
	do
		-- 人物のチャージの型（Charge）は、敵のガードの反撃が選ぶ型の表（TekiGuard 節の Charge）にも入れる（2 か所に書かない）
		for name, def in kojin[id] do
			if def.Charge then
				(Config.TekiGuard.Charge :: { [string]: boolean })[name] = true
			end
		end
	end
	-- 味方の人物の型（MikataKojin。令・結・餡音・紫苑）のチャージの型も同じく入れる。防いだ後に、ほかの名前のある将と同じく
	-- 反撃する（2026-12-15 の本人「コイツラも同じ挙動に」「ガードして反撃行動取ってほしい」）
	for _, kata in Config.Kata.MikataKojin or {} do
		for name, def in kata do
			if def.Charge then
				(Config.TekiGuard.Charge :: { [string]: boolean })[name] = true
			end
		end
	end
end

-- 伊賀4「雑賀の山の決戦」の土台（#398 #399。Stages.luau・Haichi.luau・Dankai.luau の Iga4）。伊賀4 の値はここにまとめて、
-- 各節の表へ行を足す（値の検査は Iga4.spec.luau）。どれも仮の値で、遊んで決める
do
	-- 部隊の兵数（Butai 節の Heisu と HeisuBairitsu）。本人の確定 2026-12-07「兵力は味方も敵も案の 5 倍。拠点の守備兵 45 と
	-- 湧き方はそのまま」の後、#480（本人 2026-12-10「兵力が多すぎた。今のやつの2/5にして」）で両軍とも倍率 5 → 2。
	-- 表の数は案の数（倍率を掛ける前）で、両軍とも倍率 2 を掛けた数が配置の兵数になる（Haichi.heisuOf）。
	-- - 味方軍: ハヤテ直属 200（本陣の守備。倍率の後 400）・岩爺 200・結 175（祭壇）・アトザ 400・アウン 300・カルマ 200
	--   （西の陽動）・令 250・餡音 175（中）・咲耶 200・紫苑 175（東）。9 将の合計 2075（倍率の後 4150）。
	--   結・餡音・紫苑は #537（本人 2026-12-13「押す力100付近にして」）で 150 → 175。士気が同じ時の押す力は約 87 → 約 101
	-- - 敵軍（雑賀）: 将のいない拠点の守備 17 隊は、倍率の後で伊賀1〜3 と同じ 45 になるよう 22.5（合計 765）。
	--   孫市の兵（本陣の 2 隊目）600・副将の狐白 400・弁天 300・久遠 300・凪紗 200・イチヤ 200・瀬織 200・鉄砲頭 7 隊は
	--   200 ずつで、合計 3600（倍率の後 7200）。守備と合わせて 7965（#501 で祝詞の陣の守備と鉄砲頭を 1 つずつ外した）
	-- 将の部隊には、配置の兵数の 2 倍の予備兵が付く（Gundan 節の YobiheiRate。ほかのステージと同じ決まり）
	Config.Butai.Heisu.Iga4 = {
		MikataHonjin = 200,
		MikataGanzi = 200,
		MikataYui = 175,
		MikataAtoza = 400,
		MikataAun = 300,
		MikataKarma = 200,
		MikataRei = 250,
		MikataAnne = 175,
		MikataSakuya = 200,
		MikataShion = 175,
		TekiSeki = 22.5,
		TekiMonomi = 22.5,
		TekiHayashi = 22.5,
		TekiSawa = 22.5,
		TekiSakuNishi = 22.5,
		TekiSakuNaka = 22.5,
		TekiSakuHigashi = 22.5,
		TekiOneGuchi = 22.5,
		TekiOneTeppo = 22.5,
		TekiKuraNishi = 22.5,
		TekiOneToride = 22.5,
		TekiFumoto = 22.5,
		TekiKuraHigashi = 22.5,
		TekiKohakuJin = 22.5,
		TekiYagura = 22.5,
		TekiEmaki = 22.5,
		TekiHonjin = 22.5,
		TekiMagoichi = 600,
		TekiKohaku = 400,
		-- 9 段の裏切り（#415）で絵巻蔵に現れる狐白の兵（倍率の後で 200）
		TekiKohakuUra = 100,
		TekiBenten = 300,
		TekiNagisa = 200,
		TekiIchiya = 200,
		TekiKuon = 300,
		TekiSeori = 200,
		TekiTeppo1 = 200,
		TekiTeppo2 = 200,
		TekiTeppo3 = 200,
		TekiTeppo4 = 200,
		TekiTeppo5 = 200,
		TekiTeppo6 = 200,
		TekiTeppo8 = 200,
		-- 雨乞いの祭壇の灯を壊しに来る隊（#405。段の効果で祭壇のそばに出る待つ部隊。倍率の後で 影分身 32 ずつ・イチヤが
		-- 呼ぶ鉄砲隊 40・伏せ鉄砲 40・尾根の鉄砲隊の別働 60。伏せ鉄砲と別働は、物見・陽動の策を落とした時だけ出る）
		TekiKage1 = 16,
		TekiKage2 = 16,
		TekiYobi = 20,
		TekiFuse = 20,
		TekiBetsu = 30,
		-- 最後の祈りでイチヤが率いて祭壇へ押し寄せる鉄砲隊 2 つ（#505。倍率の後で 40 ずつ。遊んで決める仮の数。#507 で 200・300 も
		-- 試したが、段を急ぎ送った試しでは祭壇の守る隊が先に尽きていて決められず、元の数に戻した）
		TekiIchiyaInori = 20,
		TekiIchiyaTeppo = 20,
		-- その前を祭壇へ斬り込む刀の隊 2 つ（#532。倍率の後で 40 ずつ）。鉄砲隊が一度に出す体を 6 までにして、祭壇へ来る敵の体が
		-- 最大 116 から 43 に減った分を、鉄砲でない敵で埋める。遊んで決める仮の数
		TekiKirikomi = 20,
		TekiTotsugeki = 20,
		-- 罠（#407）の窮地の伏兵の頭の部隊（段の表の kyuchi の行が、囲む将のそばへ出す待つ部隊）。倍率の後で 伏せ鉄砲・西
		-- 200・東 400・久遠の伏兵 360 ずつ（#480 の倍率 2）。伊賀3（100）より多いのは、囲まれる味方の隊が 2 倍（餡音 350・咲耶 400 と
		-- 紫苑 350・アトザ 800・アウン 600・カルマ 400）だから。開始時の士気と兵数で、味方の部隊との交戦（データの計算）
		-- だけでは将が倒れる前に伏兵が尽きない数にした（伊賀3 と同じ見方。操作キャラが救いに行く）。#537 の後も、増援を
		-- 入れない計算で、西は 92 秒で餡音が倒れて伏兵 38、東は咲耶・紫苑がそろって 93 秒で将が倒れて伏兵 42 が残る
		TekiFuseNishi = 100,
		TekiFuseHigashi = 200,
		TekiKuonFuse1 = 180,
		TekiKuonFuse2 = 180,
		TekiKuonFuse3 = 180,
	}
	Config.Butai.HeisuBairitsu.Iga4 = { Mikatagun = 2, Tekigun = 2 }
	-- 開始時の士気（Shiki 節の StageInitial。敵 60・味方 60）。敵は 60 から始める（#405 の PM判断 2026-12-08 09:10。前は 80 で、
	-- 策を 2 つ落とすと上限の 100 に当たり、失敗の積み上がりが見えなかった）
	Config.Shiki.StageInitial.Iga4 = { Tekigun = 60, Mikatagun = 60 }
	-- 味方軍の士気が上がる量は 2/3（Shiki 節の StageAgeBairitsu。#517 の PM判断 2026-12-11。拠点の陥落 +5 → 約 +3.3、雨乞いの
	-- 成功 +20 → 約 +13）。敵軍の上がり方と、両軍の下がり方は変えない
	Config.Shiki.StageAgeBairitsu.Iga4 = { Mikatagun = 2 / 3 }
	-- 罠（#407）の「鉄砲櫓の一斉射撃」（8 段。本山の鉄砲櫓の隊 TekiTeppo6 の飛び道具の種類。Tobidogu 節の Shurui の行）。
	-- 鉄砲の行（Teppo）の写しに、櫓の上からの広い射線だけを書き替える: 帯の幅 5 → 14、射程 80 → 100（本山の木戸の口から
	-- 櫓の拠点の中心までが 80）、帯の長さ 90 → 110。帯の数は 3 のまま（同時の帯の上限 ObiMax 8 は変えない）。狙う秒・
	-- 込め直し・威力・ガード割れ・乱れ・兵の組は鉄砲と同じ値を読む（鉄砲の行を変えれば一緒に変わる）。雨の間は
	-- 鉄砲と同じく撃たない（#648）。仮の値で、遊んで決める
	local yaguraTeppo = table.clone(Config.Tobidogu.Shurui.Teppo)
	yaguraTeppo.Haba = 14
	yaguraTeppo.Shatei = 100
	yaguraTeppo.Nagasa = 110
	Config.Tobidogu.Shurui.TeppoYagura = yaguraTeppo
	-- 罠（#407）の伏せ鉄砲の窮地の見た目の種類（Kyuchi 節の Mitame の行。草むらから立つ土煙。演出は伏兵と同じで、不覚の
	-- 台詞の表 Kyuchi.luau の FUKAKU を伏兵と分けるための行）
	Config.Kyuchi.Mitame.FuseTeppo = { Araware = "Tsuchikemuri" }
	-- 関の陣の耐久（Kyoten 節の StageTaikyu の拠点 ID ごとの上限 ById。#405 の PM判断 2026-12-08 09:10「関の陣を固くする。
	-- 目安は味方の軍団だけで約 90 秒以上」）。敵軍のものの間だけ 330（ほかの拠点は Taikyu と同じ 80・本陣 300。味方軍が
	-- 取った後は味方軍の 60）。前は 80 で、味方の 4 隊（令・餡音・咲耶・紫苑。倍率の後で 3750）だけで、出撃から約 15 秒で
	-- 落ちた（プレイヤーが何もしなくても 1 段が済んだ）。仮の値で、Studio で秒を測って決める。変えるのはこの 1 行だけ
	-- - 見積もり（式は Kosen.luau・Kyoten.luau・HojuTempo.luau）: 耐久は、範囲の中で守備の兵が 1 人倒れるたびに 1 減る。
	--   守備は 45（TekiSeki。倍率の後）と予備兵 90（Gundan 節の YobiheiRate 2）の 135 人で、これは変えていない
	--   （本人の確定 2026-12-07「拠点の守備兵 45 と湧き方はそのまま」）
	--   1. 開始時の 45 人: 4 隊の押す力は (前線 10 + 控え × 0.3) × 0.9 の和で約 1038、損害は × 0.02 で毎秒約 20 人 → 約 2 秒
	--   2. 予備兵の 90 人: 守備が 10 を下回ると 0.5 秒で 10 まで足す（Kyoten 節の ShubiMokuhyo・HojuMachi）。足した 10 人は
	--      次の計算（0.5 秒ごと）で倒れるので、減りは補充の速さで決まる。前の実測（耐久 80 で、41 から 0 まで約 7.3 秒）から
	--      毎秒約 5.5 → 約 16 秒
	--   3. 残り（330 − 135 = 195）: 守備も予備兵も尽きた後は、攻める軍が範囲にいる間の時間の減り（HojuTempo 節の Mushubi の
	--      Gensho 毎秒 3。守る将がいないので 1 でなく 3）→ 65 秒
	--   合わせて、4 隊が着いてから約 83 秒。前の 80 は同じ式で約 9 秒（45 人 + 予備兵 35 人）で、実測（出撃 +8 秒に耐久 41、
	--   +15 秒ごろに制圧。#405 の DEV 2026-12-08 08:28）から逆算すると、着くのは出撃から約 7 秒 → 出撃から約 90 秒
	-- - 耐久を 30 増やすと約 10 秒延びる（3 の速さ）。3 の間は、プレイヤーがいても減りの速さは同じ（時間の減りは攻める側の
	--   数で変わらない）。プレイヤーが縮められるのは 1・2 の約 18 秒だけ
	--
	-- 雨乞いの祭壇は、味方軍のものの間だけ 600（#539 の本人の依頼 2026-12-13「もう少しタフにしたい」。#525 で 60 → 400、
	-- #539 で 600。仮の値）。味方軍の既定の 60 だと、四方の灯の番の
	-- 28 秒・最後の祈りの 22 秒で、鉄砲隊の斉射で倒れた味方の下忍（1 発で 5〜25 人）の分だけ減って落ち、範囲の中の
	-- 岩爺・結の隊がまとめて敗走した（2026-12-12 の実測）。敵軍が取った後の祭壇は 80 のまま
	local kyotenTaikyu = Config.Kyoten.Taikyu.Tekigun
	local mikataTaikyu = Config.Kyoten.Taikyu.Mikatagun
	Config.Kyoten.StageTaikyu.Iga4 = {
		Tekigun = { Kyoten = kyotenTaikyu.Kyoten, Honjin = kyotenTaikyu.Honjin, ById = { SekiJin = 330 } },
		Mikatagun = { Kyoten = mikataTaikyu.Kyoten, Honjin = mikataTaikyu.Honjin, ById = { Saidan = 600 } },
	}
	-- 雨乞いまでの策の連鎖（#405。Dankai.luau の Iga4 の段の効果が名前で引く量。Dankai 節の Ryo）。本文の表の値で、
	-- 強さは本人が遊んで決める
	-- - 士気は軍全体の士気に足す・引く量。上げる量はそのまま足し、上限 100 で止まる（開始時の敵 60 から、3 つとも落として
	--   +5・+8・+5 が削られずに出る。ほかの出来事で動いていなければ 65・73・78。雨乞いの失敗で 100）。下げる量は、下がる
	--   側の軍の倍率（Shiki 節の SageBairitsu。敵軍 0.5）が掛かるので、雨の「敵 −25」は 50 と書く（実際に 25 下がる）
	-- - 飛び道具の倍率は、鉄砲の行（Tobidogu 節の Shurui.Teppo）の狙う秒 1.2・込め直し 3.5 に掛ける倍率（ステージ全体で
	--   1 つ。#402 の PM判断）。火薬の成功で込め直し 6 秒、雨乞いの失敗（三段撃ち）で込め直し 1.5 秒（物見の成功の予兆 1.6 秒は
	--   #491 でやめた）
	local ryo = Config.Dankai.Ryo :: { [string]: { [string]: number } }
	ryo.Iga4 = {
		IsseiSongai = 0.2, -- 最初の一斉射撃（1 段が済んだ時）で、関の陣へ出た味方の 4 隊が失う兵数の割合
		-- 雨乞いの前の 3 つの策の失敗は軽くする（#540 の本人の依頼 2026-12-13「ほんの少しマイルドにしたい」。前は 10・15・10）
		MonomiShippaiShiki = 5, -- 物見の策の失敗: 敵士気 +5
		YodoShippaiShiki = 8, -- 陽動の策の失敗: 敵士気 +8
		KayakuKomenaoshi = 6 / 3.5, -- 火薬の策の成功: 込め直し 3.5 → 6 秒
		KayakuShippaiShiki = 5, -- 火薬の策の失敗: 敵士気 +5
		AmagoiTekiSage = 50, -- 雨乞いの成功: 敵士気 −25（敵軍の下がる倍率 0.5 が掛かる）
		AmagoiMikataAge = 20, -- 雨乞いの成功: 味方士気 +20
		AmagoiShippaiShiki = 100, -- 雨乞いの失敗: 敵士気を 100 に（上限で止まる）
		SandanKomenaoshi = 1.5 / 3.5, -- 雨乞いの失敗（三段撃ち）: 込め直し 1.5 秒
		-- 6 段の始めの弁天を倒した時（#406・#501）: その時の込め直しの倍率に掛ける（1.5 倍に延びる。3.5 → 5.25 秒、火薬の策の後は 6 → 9 秒、
		-- 三段撃ちの後は 1.5 → 2.25 秒。仮の値）
		BentenKomenaoshi = 1.5,
		-- 弁天の祝詞（#406。段の表の shikiJonin）: 弁天が生きている間、40 秒ごとに雑賀の士気 +2、65 まで（仮の値。開始の 60
		-- から約 2 分で 65。策を全部落とした +5・+8・+5 を足しても 100 に削られない（#405 の PM判断 2026-12-08 09:10 の
		-- 開始 60 の訳を崩さない）。雨（−25）で下がった後も、弁天を倒すまで 65 へ戻っていく）
		NoritoShiki = 2,
		NoritoKankaku = 40,
		NoritoJogen = 65,
		-- 9 段の裏切り（#415）: 絵巻蔵の守備の雑賀の兵が、狐白の兵に斬られて失う兵数の割合（仮の値）
		UragiriSongai = 0.9,
	}
	-- 祭壇の灯（#405。Heiki.luau の Iga4 の 4 行の値の組。Heiki 節の Kumi）。各 90 秒守ると点り、壊されたら 60 秒後に
	-- 出し直す。火薬の策を落とすと、守る秒が 120 の組へ替わる（段の効果 HeikiKae）。守る秒は #546 の本人の依頼 2026-12-14
	-- 「2倍ぐらいに」で 45・60 から上げた（仮の値）。耐久は攻城兵器（750）より低い 600
	-- （#538 の本人の依頼 2026-12-13「もうすこしねばりたい」で 400 から上げた。仮の値）。灯 1 つごとの士気の上下は無い（雨乞いの成否で、最後にまとめて動く）
	local kumi = Config.Heiki.Kumi :: { [string]: HeikiKumi }
	kumi.Tomoshibi = { MamoruByo = 90, DashiNaoshiByo = 60, MaxTaikyu = 600, ShikiMamotta = 0, ShikiKowasareta = 0 }
	kumi.TomoshibiNagai =
		{ MamoruByo = 120, DashiNaoshiByo = 60, MaxTaikyu = 600, ShikiMamotta = 0, ShikiKowasareta = 0 }
	-- 連合軍の岩爺と咲耶（KariGanziRen・KariSakuyaRen）と雑賀の副将の狐白（KariKohakuSai）は、伊賀2・3 と同じ人物なので、
	-- 人物の型（Kata 節の Kojin）・はめの見張り（Hamari）・試験用の型の役（Kari の Yaku）の同じ表を使う（表は写さない。
	-- AGENTS.md「キャラの型とモーション」）。試験用の型は、伊賀2・3 と同じく出撃した時から入れておく（Kari の Stage）
	local kojin = Config.Kata.Kojin :: { [string]: { [string]: KataDef } }
	local hamari = Config.Kata.Hamari :: { [string]: HamariDef }
	local kari = Config.Kata.Kari :: KariKataSection
	-- 9 段の裏切りで絵巻蔵に現れる狐白（KariKohakuUra。#415）も同じ人物の別の出会い
	for ren, moto in
		{
			KariGanziRen = "KariGanzi",
			KariSakuyaRen = "KariSakuya",
			KariKohakuSai = "KariKohaku",
			KariKohakuUra = "KariKohaku",
			-- 最後の祈りで祭壇へ来るイチヤ（KariIchiyaInori。#505）も同じ人物の別の出会い
			KariIchiyaInori = "KariIchiya",
		}
	do
		kojin[ren] = kojin[moto]
		hamari[ren] = hamari[moto]
		kari.Yaku[ren] = kari.Yaku[moto]
	end
	(kari.Stage :: { [string]: boolean }).Iga4 = true
	-- 狙撃の型（#409。孫市の一発必中。KataDef の Sogeki）の予備動作の秒は、読む狙撃の行の狙う秒（Nerai）。値は行に 1 か所だけ
	-- 書き、ここで写す（段の表の狙撃と型の狙撃で同じ 3 秒）
	local sogekiHyo = Config.Tobidogu.Sogeki or {}
	for _, kata in kojin do
		for _, def in kata do
			local gyo = if def.Sogeki then sogekiHyo[def.Sogeki] else nil
			if gyo then
				def.YobiDosa = gyo.Nerai
			end
		end
	end
	-- 要石の見た目の秒と振れ幅（OkimonoMitame 節。形は OkimonoMitame.luau の Kanameishi）。守っている間は玉が 3 秒の周期で
	-- 揺れ、働いた時に 1.5 秒で 1 度上がる。飛ぶ物・進む動きは無い
	Config.OkimonoMitame.Kanameishi = {
		KamaeHaba = 1,
		KamaeShuki = 3,
		IchidoByo = 1.5,
		TobuHajime = 0,
		TobuKankaku = 0,
		TobuByo = 0,
		TobuTakasa = 0,
		Okure = 0,
		SusumuHayasa = 0,
		YoseByo = 0,
		TobuOkisa = 1,
		TobuO = 0,
		UtsuMae = 0,
		UtsuTobuByo = 0,
		UtsuTakasa = 0,
		MukiByo = 0,
	}
end

-- 甲賀1「消えた咲耶」（#586。Stages.luau の Koga1）の値。広さ・兵数・難しさは伊賀1 並み（#585 の PM仮）
do
	-- 部隊の兵数（Butai 節の Heisu。伊賀1 と同じ帯）。敵軍は下の倍率を掛ける前の値
	Config.Butai.Heisu.Koga1 = {
		MikataHonjin = 48,
		MikataOto = 36,
		MikataUka = 36,
		MikataKonga = 36,
		TekiTaniguchi = 45,
		TekiHigashiSawa = 30,
		TekiNishiHayashi = 30,
		TekiHigashiSaku = 30,
		TekiNishiSaku = 30,
		TekiBunshin = 45,
		TekiGoko = 45,
		TekiHonjin = 60,
		TekiKohaku = 45,
	}
	Config.Butai.HeisuBairitsu.Koga1 = { Tekigun = 1.5 }
	-- 敵の将の予備兵（Gundan 節の YobiheiRate の代わり）。撃破のたびに 100（GekihaSonmo）を失い、戦う間も増援で減るので、既定の 2 倍
	-- では 1 度倒すと尽きて再出撃できない。1 回は戻れる 5 倍にする（#652 の本人の依頼 2026-12-26。伊賀1 の敵軍と同じ。湧き方は
	-- 変わらない。回数は Haichi.luau の saikiKaisu で 1 回まで）
	Config.Gundan.YobiheiRateStage.Koga1 = { Tekigun = 5 }
	-- 砦前の陣（敵軍の本陣）の耐久は 160（本人の依頼 2026-12-26「砦前の拠点の耐久力を160に減らして」。#654。ほかのステージの
	-- 敵軍の本陣は 300）。ほかの敵の拠点は Taikyu と同じ 80。咲耶のいる奥の砦は、味方軍のものの間だけ 160（本人 2026-12-26
	-- 「サクヤの砦、ちょっと耐久力厳しいので上げた方がいいかも」。#654。仮の値で、前は味方軍の既定の 60）
	Config.Kyoten.StageTaikyu.Koga1 = {
		Tekigun = {
			Kyoten = Config.Kyoten.Taikyu.Tekigun.Kyoten,
			Honjin = Config.Kyoten.Taikyu.Tekigun.Honjin,
			ById = { ToridMae = 160 },
		},
		Mikatagun = {
			Kyoten = Config.Kyoten.Taikyu.Mikatagun.Kyoten,
			Honjin = Config.Kyoten.Taikyu.Mikatagun.Honjin,
			ById = { OkuToride = 160 },
		},
	}
	-- 咲耶・於兎・宇迦・コンガ・狐白は過去のステージと同じ人物なので、人物の型（Kata 節の Kojin）・はめの見張り（Hamari）・
	-- 試験用の型の役（Kari の Yaku）の同じ表を使う（表は写さない。AGENTS.md「キャラの型とモーション」）
	local kojin = Config.Kata.Kojin :: { [string]: { [string]: KataDef } }
	local hamari = Config.Kata.Hamari :: { [string]: HamariDef }
	local kari = Config.Kata.Kari :: KariKataSection
	for ko, moto in
		{
			KariSakuyaKo = "KariSakuya",
			KariOtoKo = "KariOto",
			KariUkaKo = "KariUka",
			KariKongaKo = "KariKogaBan2",
			KariKohakuKo = "KariKohaku",
			KariKohakuBun = "KariKohaku",
		}
	do
		kojin[ko] = kojin[moto]
		hamari[ko] = hamari[moto]
		kari.Yaku[ko] = kari.Yaku[moto]
	end
	(kari.Stage :: { [string]: boolean }).Koga1 = true
	-- 景色（#592。Keshiki 節の行）。朝霧の杉山: 朝の日が、淡い緑がかった白い霧の中にぼんやり差し、砦の門は
	-- 霧の奥の影で見える（7 時台の前半は谷が丸ごと山の影に入って暗いので、7.8 時から）。伊賀1〜4（夜明け前の青紫・夜の火の赤・昼から夕焼け・重い曇りから西日）と違い、明るく彩度の低い
	-- 緑の白。段が進むほど霧が薄くなり、勝つと霧が晴れて、青い空と朝日の杉山になる。値は見た目の仮
	-- - 霧の濃さは 0.3 から（500 先まで輪郭が残る。伊賀4 の行の見積もり。0.2 では霧が見えなかった）
	-- - 勝った後は、白い服と面が光で飛ばないよう、明るさとにじみを抑える（勝った後のシーンで於兎と狐白が寄って映る）
	Config.Keshiki.Koga1 = {
		-- 高い草の上でも敵の型の外周を読めるよう、縁だけを足す（伊賀4 と同じ。#535）
		Yocho = { Kara = 0, Made = 0, Futosa = 1, Akarusa = 1, Fuchi = 1 },
		-- 日差しを強めて環境光を下げ、影と日なたの差を付ける。明るい所のにじみ（Bloom）は、白い服が塊に飛ばない所まで下げる
		-- （#637 の PM判断 2026-12-25。前は明るさ 2.3・露出 0.45・コントラスト 0.04・Bloom 0.6/1.15 で、全体が白くかすんで見えた）
		Hajime = {
			ClockTime = 7.8,
			GeographicLatitude = 35,
			Brightness = 2.9,
			ExposureCompensation = 0.36,
			Ambient = { 116, 130, 122 },
			OutdoorAmbient = { 166, 180, 172 },
			EnvironmentDiffuseScale = 0.8,
			EnvironmentSpecularScale = 0.45,
			Kiri = {
				Density = 0.27,
				Offset = 0.12,
				Color = { 228, 238, 230 },
				Decay = { 206, 220, 212 },
				Glare = 0.35,
				Haze = 2.4,
			},
			Iro = { Brightness = 0.02, Contrast = 0.12, Saturation = 0.04, TintColor = { 240, 250, 242 } },
			Bloom = { Intensity = 0.4, Size = 28, Threshold = 1.5 },
			SunRays = { Intensity = 0.06, Spread = 0.7 },
			Kumo = { Cover = 0.72, Density = 0.5, Color = { 226, 234, 230 } },
		},
		Owari = {
			ClockTime = 9.2,
			GeographicLatitude = 35,
			Brightness = 2.2,
			ExposureCompensation = 0.05,
			Ambient = { 108, 112, 104 },
			OutdoorAmbient = { 172, 176, 164 },
			EnvironmentDiffuseScale = 0.95,
			EnvironmentSpecularScale = 0.65,
			Kiri = {
				Density = 0.12,
				Offset = 0.28,
				Color = { 206, 222, 226 },
				Decay = { 170, 190, 186 },
				Glare = 0.5,
				Haze = 1.1,
			},
			Iro = { Brightness = 0.03, Contrast = 0.1, Saturation = 0.12, TintColor = { 255, 252, 240 } },
			Bloom = { Intensity = 0.35, Size = 28, Threshold = 1.4 },
			SunRays = { Intensity = 0.14, Spread = 0.7 },
			Kumo = { Cover = 0.45, Density = 0.4, Color = { 255, 250, 240 } },
		},
		JikanSusumi = 0,
		KattaByo = 12,
		Kirikae = 1.2,
		SusumiMoto = "Dan",
		DanSusumi = { Kyuen = 0, Kakomi = 0.15, Goryu = 0.32, Kecchaku = 0.45 },
		SusumiByo = 30,
		Tadayoi = {
			-- 杉の間を流れる朝霧。足元を隠さない薄さで、砦の山から谷へ（北から南へ）下りる。霧が晴れるほど減る
			{
				Name = "Kiri",
				Texture = "rbxasset://textures/particles/smoke_main.dds",
				Rate = 2,
				RateOwari = 0.4,
				Haba = 150,
				Takasa = 8,
				Ue = -5,
				Iro = { 224, 234, 228 },
				Okisa = { 28, 44 },
				Toumei = { 0.92, 1 },
				Jumyo = { 14, 20 },
				Hayasa = { 0.5, 1.5 },
				Kaze = { 0, 0, 0.7 },
				Hikari = 0,
				Kaiten = 8,
			},
		},
	}
end

-- 甲賀2「岩爺の追撃」（#658。Stages.luau の Koga2）の値。広さ・兵数・難しさは甲賀1 並みから始める（#656 の PM仮）
do
	-- 部隊の兵数（Butai 節の Heisu）。敵軍は下の倍率を掛ける前の値。谷の拠点は簡単に落とせるように少なくする（本人 2026-12-27
	-- 「途中の拠点は簡単に落とせるように」）
	Config.Butai.Heisu.Koga2 = {
		MikataHonjin = 48,
		MikataOto = 36,
		MikataUka = 36,
		MikataKonga = 36,
		TekiHashi = 45,
		TekiNishi = 20,
		TekiNaka = 20,
		TekiHigashi = 20,
		TekiNishiYaei = 20,
		TekiNakaYaei = 20,
		TekiHigashiYaei = 20,
		TekiNishiTani = 20,
		TekiNakaTani = 20,
		TekiHigashiTani = 20,
		TekiNishiOku = 20,
		TekiHigashiOku = 20,
		TekiHonjin = 60,
		-- 川沿いの退き道（#677）。川辺の陣は薙ぎ倒して抜ける所なので多く、先の 2 つは将と戦う所なので谷の拠点と同じ
		TekiKawa1 = 60,
		TekiKawa2 = 20,
		TekiKawa3 = 20,
		TekiHira1 = 36,
		TekiHira2 = 36,
		TekiGoko = 45,
		TekiJin1 = 45,
		TekiJin2 = 45,
		TekiFuse1 = 30,
		TekiFuse2 = 30,
		TekiBunshin1 = 20,
		TekiBunshin2 = 20,
		TekiFuse3 = 20,
		TekiFuse4 = 20,
		TekiFuse5 = 20,
		TekiShinra = 30,
		TekiJin3 = 30,
		TekiJin4 = 30,
		TekiSakuya = 45,
		TekiKohaku = 45,
		-- 関で待つ 2 度目のゴコウとシンラ（#678）。将を倒す段なので、始めの戦いのゴコウより兵を少なくする（仮の値）
		TekiGokoSai = 30,
		TekiShinraSai = 30,
	} -- 船を待つ間に出し直す隊の兵数（OiteMugen 節）
	(Config.OiteMugen.Heisu :: { [string]: { [string]: number } }).Koga2 =
		{ TekiJin1 = 30, TekiJin2 = 30, TekiJin3 = 30, TekiJin4 = 30 }
	-- 船を待つ間、追手の兵を切らさない（前は約 1 分で兵が尽き、将だけが残って陣の前が空いた。仮の値）
	Config.OiteMugen.Yobihei.Koga2 = 120
	Config.Butai.HeisuBairitsu.Koga2 = { Tekigun = 1.5 }
	-- 敵の将の予備兵（甲賀1 と同じ 5 倍）。再出撃はしない（Stages.luau の tekiSaikiNashi）が、大軍の隊は減っても兵の補充が続く
	Config.Gundan.YobiheiRateStage.Koga2 = { Tekigun = 5 }
	-- 谷の拠点は 40（ふだんの半分）。岩爺と守る橋向こうの陣は、味方軍のものの間だけ 160（甲賀1 の奥の砦と同じ仮の値）。敵の本陣は
	-- 甲賀1 と同じ 160。退き道の 3 つは 100（#682 の本人の依頼 2026-12-27「途中の拠点の耐久力100ぐらいにしようか」）
	Config.Kyoten.StageTaikyu.Koga2 = {
		Tekigun = {
			Kyoten = 40,
			Honjin = Config.Kyoten.Taikyu.Tekigun.Honjin,
			ById = {
				HashiMukou = Config.Kyoten.Taikyu.Tekigun.Kyoten,
				OkuHonjin = 160,
				Kawa1 = 100,
				Kawa2 = 100,
				Kawa3 = 100,
			},
		},
		Mikatagun = {
			Kyoten = Config.Kyoten.Taikyu.Mikatagun.Kyoten,
			Honjin = Config.Kyoten.Taikyu.Mikatagun.Honjin,
			ById = { HashiMukou = 160 },
		},
	}
	-- 罠が開いた時（2 段が済んだ時）に下がる味方軍の士気（Dankai 節の Ryo。仮の値）
	local ryo = Config.Dankai.Ryo :: { [string]: { [string]: number } }
	ryo.Koga2 = { WanaShiki = 10 }
	-- 岩爺・咲耶・狐白と、関で待つ 2 度目のゴコウ・シンラ（#678）は同じ人物なので、人物の型（Kata 節の Kojin）・はめの見張り
	-- （Hamari）・試験用の型の役（Kari の Yaku）・肩の相棒（Otomo 節の Hito。シンラの鬼兜）の同じ表を使う（表は写さない。
	-- AGENTS.md「キャラの型とモーション」）。無い表は無いまま
	local kojin = Config.Kata.Kojin :: { [string]: { [string]: KataDef } }
	local hamari = Config.Kata.Hamari :: { [string]: HamariDef }
	local kari = Config.Kata.Kari :: KariKataSection
	local otomo = Config.Otomo.Hito
	for ko, moto in
		{
			KariGanziKo = "KariGanzi",
			KariSakuyaNe = "KariSakuya",
			KariKohakuNe = "KariKohaku",
			KariKohakuBunNe1 = "KariKohaku",
			KariKohakuBunNe2 = "KariKohaku",
			KariGokoSai = "KariGoko",
			KariShinraSai = "KariShinra",
		}
	do
		kojin[ko] = kojin[moto]
		hamari[ko] = hamari[moto]
		kari.Yaku[ko] = kari.Yaku[moto]
		otomo[ko] = otomo[moto]
	end
	(kari.Stage :: { [string]: boolean }).Koga2 = true
	-- 景色（#659。Keshiki 節の行）。国境の枯れ野の夕暮れ: 敵のいる北の低い空に金色の日があり、大軍はその前に黒い影で並ぶ。段が
	-- 進むほど日が落ち、勝つと藍の夕闇になる（帰る側が暗くなる絵は甲賀2 だけ）。伊賀3・伊賀4 の赤橙の西日とは色（琥珀）と、日の
	-- ある向き（進む先の正面）で分ける
	Config.Keshiki.Koga2 = {
		-- 逆光で足元が沈むので、敵の型の外周の縁を足す（甲賀1 と同じ）
		Yocho = { Kara = 0, Made = 0, Futosa = 1, Akarusa = 1, Fuchi = 1 },
		-- 南の空に甲賀1 の遠景の高い峰が白く浮くので隠す
		HokaEnkeiKakusu = true,
		-- 日の向き: 緯度 -53・9 時で、橋の正面から 10 度右（東）、高さ 10 度。緯度を下げるほど沈み、-65 で地平線（2026-12-26 に
		-- Studio の GetSunDirection で測った。緯度 100 だと南に出る）
		-- 日の光の筋・にじみ・霧の照りと露出は、まぶしすぎたので弱めた（本人 2026-12-28。始めと終わりを同じ割合で下げた）
		Hajime = {
			ClockTime = 9,
			GeographicLatitude = -53,
			Brightness = 2.6,
			ExposureCompensation = 0.2,
			Ambient = { 132, 118, 104 },
			OutdoorAmbient = { 172, 152, 128 },
			EnvironmentDiffuseScale = 0.7,
			EnvironmentSpecularScale = 0.5,
			Kiri = {
				Density = 0.26,
				Offset = 0.2,
				Color = { 244, 176, 96 },
				Decay = { 214, 140, 72 },
				Glare = 0.2,
				Haze = 2.2,
			},
			Iro = { Brightness = 0.02, Contrast = 0.12, Saturation = 0.08, TintColor = { 255, 234, 204 } },
			Bloom = { Intensity = 0.32, Size = 28, Threshold = 1.5 },
			SunRays = { Intensity = 0.06, Spread = 0.7 },
			Kumo = { Cover = 0.42, Density = 0.4, Color = { 255, 204, 140 } },
		},
		Owari = {
			ClockTime = 9,
			GeographicLatitude = -67,
			Brightness = 1.6,
			ExposureCompensation = 0.3,
			Ambient = { 116, 112, 136 },
			OutdoorAmbient = { 146, 140, 168 },
			EnvironmentDiffuseScale = 0.7,
			EnvironmentSpecularScale = 0.5,
			Kiri = {
				Density = 0.26,
				Offset = 0.16,
				Color = { 160, 122, 140 },
				Decay = { 150, 96, 100 },
				Glare = 0.065,
				Haze = 2.4,
			},
			Iro = { Brightness = 0.02, Contrast = 0.1, Saturation = 0.04, TintColor = { 232, 228, 250 } },
			Bloom = { Intensity = 0.36, Size = 28, Threshold = 1.4 },
			SunRays = { Intensity = 0.012, Spread = 0.6 },
			Kumo = { Cover = 0.5, Density = 0.5, Color = { 196, 146, 152 } },
		},
		JikanSusumi = 0,
		KattaByo = 12,
		Kirikae = 1.2,
		SusumiMoto = "Dan",
		DanSusumi = {
			Toka = 0,
			Tsuigeki = 0.12,
			Kyushutsu = 0.3,
			Goryu = 0.45,
			Funamachi = 0.5,
			Funamachi2 = 0.53,
			Funamachi3 = 0.56,
			Seki1 = 0.57,
			Seki2 = 0.58,
			Seki3 = 0.59,
			Jousen = 0.6,
		},
		SusumiByo = 30,
		Tadayoi = {
			-- 大軍の足が立てる土煙。北から南へ、低く薄く流れる
			{
				Name = "Tsuchi",
				Texture = "rbxasset://textures/particles/smoke_main.dds",
				Rate = 1.6,
				RateOwari = 0.6,
				Haba = 150,
				Takasa = 8,
				Ue = -5,
				Iro = { 214, 184, 140 },
				Okisa = { 26, 40 },
				Toumei = { 0.93, 1 },
				Jumyo = { 12, 18 },
				Hayasa = { 0.5, 1.5 },
				Kaze = { 0, 0, 1 },
				Hikari = 0,
				Kaiten = 8,
			},
		},
	}
end

-- 甲賀3「望まぬ進軍」の景色（#695。Keshiki 節の行）。日の沈んだ直後の薄暮に始まり、段が進むほど暮れて、二の丸を破る頃には伊賀2 と
-- 同じ月夜になる。夜の姿は伊賀2 の「伊賀の城 炎上」（上の Iga2Shin の Hajime）が手本。城が燃えるのは火計が済んでからなので、火の粉と灰も
-- そこから舞う。値は見た目の仮（画面で合わせる前）
do
	Config.Keshiki.Koga3 = {
		-- 南の空に甲賀1・2 の遠景の峰が見えるので隠す（南の山に並ぶ松明だけを見せる）
		HokaEnkeiKakusu = true,
		-- 薄暮。日は西の山の下で、空の裾だけが赤い
		Hajime = {
			ClockTime = 17.9,
			GeographicLatitude = 20,
			Brightness = 1.9,
			ExposureCompensation = 0.55,
			Ambient = { 104, 100, 128 },
			OutdoorAmbient = { 154, 148, 182 },
			EnvironmentDiffuseScale = 0.65,
			EnvironmentSpecularScale = 0.4,
			Kiri = {
				Density = 0.24,
				Offset = 0.12,
				Color = { 148, 118, 140 },
				Decay = { 196, 112, 88 },
				Glare = 0.15,
				Haze = 1.7,
			},
			Iro = { Brightness = 0.03, Contrast = 0.14, Saturation = 0.06, TintColor = { 242, 230, 246 } },
			Bloom = { Intensity = 0.5, Size = 22, Threshold = 1.2 },
			SunRays = { Intensity = 0.01, Spread = 0.5 },
			Kumo = { Cover = 0.5, Density = 0.5, Color = { 188, 138, 142 } },
		},
		-- 夜。月は東の空の中ほど（真上に来る前に止める）。霧は伊賀2 の夜（0.27）より薄くする。七の砦から南の山の松明まで 1470 ある
		Owari = {
			ClockTime = 21.4,
			GeographicLatitude = 20,
			Brightness = 2,
			ExposureCompensation = 0.9,
			Ambient = { 96, 104, 146 },
			OutdoorAmbient = { 146, 160, 212 },
			EnvironmentDiffuseScale = 0.6,
			EnvironmentSpecularScale = 0.4,
			Kiri = {
				Density = 0.24,
				Offset = 0.12,
				Color = { 78, 84, 122 },
				Decay = { 170, 78, 52 },
				Glare = 0.1,
				Haze = 1.6,
			},
			Iro = { Brightness = 0.06, Contrast = 0.16, Saturation = 0.08, TintColor = { 214, 224, 255 } },
			Bloom = { Intensity = 0.7, Size = 20, Threshold = 1.1 },
			SunRays = { Intensity = 0, Spread = 0.5 },
			Kumo = { Cover = 0.6, Density = 0.6, Color = { 86, 70, 84 } },
		},
		JikanSusumi = 0,
		KattaByo = 12,
		Kirikae = 1.2,
		SusumiMoto = "Dan",
		-- 段ごとの進み（ClockTime は 17.9 + 3.5 × 進み。外の陣 17.9 → 忍び込み 18.2 → 三の丸 18.5 → 火計 19.2 → 二の丸 20.1 → 本丸 21.1）
		DanSusumi = {
			SotoJin = 0,
			Shinobi = 0.08,
			Sannomaru = 0.18,
			Kakei = 0.36,
			Ninomaru = 0.62,
			Honmaru = 0.9,
			Rei = 0.95,
		},
		SusumiByo = 30,
		Tadayoi = {
			-- 城から舞う火の粉。北（燃える城）から南へ流れる。火計が済むまでは出ない
			{
				Name = "Hinoko",
				Texture = "rbxasset://textures/particles/sparkles_main.dds",
				Rate = 0,
				RateOwari = 12,
				RateKara = 0.36,
				Haba = 100,
				Takasa = 34,
				Ue = 6,
				Iro = { 255, 140, 60 },
				Okisa = { 0.4, 0 },
				Toumei = { 0.05, 1 },
				Jumyo = { 4, 8 },
				Hayasa = { 1, 3.5 },
				Kaze = { 0, 1.4, 2.8 },
				Hikari = 1,
				Kaiten = 90,
			},
			-- 降る灰。頭より上をゆっくり落ちる
			{
				Name = "Hai",
				Texture = "rbxasset://textures/particles/smoke_main.dds",
				Rate = 0,
				RateOwari = 5,
				RateKara = 0.36,
				Haba = 110,
				Takasa = 26,
				Ue = 12,
				Iro = { 170, 164, 160 },
				Okisa = { 0.5, 0.3 },
				Toumei = { 0.55, 1 },
				Jumyo = { 6, 10 },
				Hayasa = { 0.6, 1.6 },
				Kaze = { 0, -0.8, 1.2 },
				Hikari = 0,
				Kaiten = 30,
			},
		},
	}
end

-- 伊賀の 4 人の技の見た目（#629）。甲賀の 4 人と同じ筆の跡（Fude・Obi・Kami）で描き、人物の差は筆づかい（幅・長さ・本数・走る速さ・
-- 消える速さ・2 色）で付ける。刃は細い筆を 2 本すばやく、酉花は長く残る毒の筆、石舟斎は細く長い一筆、金鬼は太く重い一筆。
-- 物は締めの段だけに出す（酉花は毒の雫、金鬼は火の粉。刃は飛ぶ手裏剣）。角度は手付けのモーションの切っ先の通り道に合わせてある。
-- 描き込んだ絵の帯は甲賀とタッチが合わず、濃く見えた。金鬼の叩きつけに地割れは出さない（どちらも本人 2026-12-25）。
-- 刃と酉花の C4 は Bakuen が描くので空
do
	type So = WazaMitameSoDef
	type Kae = { [string]: any }
	type Tsukuru = (hit: number, kara: number, made: number, kae: Kae?) -> So
	local function kasaneru(moto: Kae, kae: Kae?): Kae
		local so = table.clone(moto)
		for key, value in kae or {} :: Kae do
			so[key] = value
		end
		return so
	end
	-- 人物の筆 moto で描く、横の弧・縦の弧（面を倒して、真後ろのカメラからも弧に見せる）・前への突き・体の周りの輪
	local function fudeOf(moto: Kae): (Tsukuru, Tsukuru, (hit: number, kae: Kae?) -> So, (hit: number, kae: Kae?) -> So)
		local function yoko(hit: number, kara: number, made: number, kae: Kae?): So
			local so = kasaneru(moto, { Hit = hit, Shu = "Fude", Men = "Yoko", Kara = kara, Made = made })
			return kasaneru(so, kae) :: any
		end
		local function tate(hit: number, kara: number, made: number, kae: Kae?): So
			return yoko(hit, kara, made, kasaneru({ Men = "Tate", Katamuki = 32, Takasa = 2.4 }, kae))
		end
		local function tsuki(hit: number, kae: Kae?): So
			return kasaneru(kasaneru(moto, { Hit = hit, Shu = "Obi", Hankei = 12 }), kae) :: any
		end
		local function wa(hit: number, kae: Kae?): So
			local so = kasaneru(moto, { Hit = hit, Shu = "Kami", Takasa = 1.2, Nobi = 0.16, Nokori = 0.22 })
			return kasaneru(so, kae) :: any
		end
		return yoko, tate, tsuki, wa
	end
	-- C6 の締め。奥義の締めと同じ層を、一回り弱く
	local function shime(hit: number, hankei: number, haba: number): So
		return { Hit = hit, Shu = "Shime", Hankei = hankei, Haba = haba, Nobi = 0.15, Nokori = 0.4 } :: any
	end
	-- 前の地面から跳ね上がる粒
	local function haneru(hit: number, shu: string, hankei: number, kazu: number): So
		return { Hit = hit, Shu = shu, Hankei = hankei, Haba = 5, Kazu = kazu, Nobi = 0.1, Nokori = 0.5 } :: any
	end

	-- 刃。2 本目の筆は細く、少し内側と上を通る
	do
		local yoko, tate, tsuki =
			fudeOf({ Takasa = 3, Hankei = 7.4, Haba = 1.3, Hayame = 0.03, Nobi = 0.07, Nokori = 0.1 })
		local function nihon(egaku: Tsukuru, hit: number, kara: number, made: number, kae: Kae): (So, So)
			local futoi = egaku(hit, kara, made, kae) :: any
			local hosoi = kasaneru(futoi, {
				Takasa = futoi.Takasa + 0.9,
				Hankei = futoi.Hankei - 1.3,
				Haba = futoi.Haba * 0.6,
				Hayame = 0,
			})
			return futoi, hosoi :: any
		end
		Config.WazaMitame.Bukishu.Shuriken = {
			Iro = { 120, 205, 255 },
			Iro2 = { 235, 248, 255 },
			-- 溜めの合図（試作）。蹴る技は蹴る足へ、投げる技は投げる手へ集まる
			Tame = {
				Hone = {
					{ "RightFoot" },
					{ "LeftFoot" },
					{ "LeftFoot", "RightFoot" },
					{ "RightHand" },
					{ "RightHand" },
					{ "RightHand", "LeftHand" },
				},
				Kazu = 6,
				Nami = 2,
				Kyori = 6.4,
				Haba = 1.5,
				Hashiru = 0.66,
				Owari = 0.05,
			},
			Attack = {
				{ nihon(yoko, 1, 68, -60, { Katamuki = -10 }) },
				{ nihon(yoko, 1, -68, 60, { Katamuki = 16 }) },
				{ tsuki(1, { Takasa = 3.4, Haba = 1.6 }) },
				{ nihon(yoko, 1, 80, -80, { Katamuki = -6, Takasa = 2.2, Hankei = 8, Haba = 1.6 }) },
				{
					tsuki(1, { Takasa = 3.4, Haba = 1.6 }),
					tsuki(1, { Yaw = -16, Takasa = 3.4, Haba = 1 }),
					tsuki(1, { Yaw = 16, Takasa = 3.4, Haba = 1 }),
				},
				-- 宙返り。頭の上から前へ落ちる筆と、体の周りを一周する筆
				{
					tate(1, 105, -10, { Hankei = 8, Haba = 2, Senko = 4, Nokori = 0.16 }),
					yoko(1, 60, -300, { Katamuki = -6, Takasa = 2.4, Hankei = 8.6, Nobi = 0.13, Nokori = 0.14 }),
				},
			},
			ChargeKogeki = {
				-- 蹴り飛ばした足の先へ、風が抜ける
				{
					tsuki(1, { Haba = 2.6, Senko = 5, Nokori = 0.18 }),
					nihon(yoko, 1, -58, 58, { Hankei = 8.6, Haba = 1.8, Nokori = 0.18 }),
				},
				{ nihon(tate, 1, -12, 100, { Hankei = 8, Haba = 2, Senko = 4, Nokori = 0.18 }) },
				{
					tate(1, -12, 90, { Hankei = 7.6, Haba = 1.8 }),
					yoko(2, 65, -55, { Katamuki = -22, Takasa = 5.4 }),
					yoko(3, -65, 55, { Katamuki = 22, Takasa = 6 }),
					tsuki(4, { Ue = 24, Takasa = 5, Haba = 2.4, Senko = 5, Nokori = 0.18 }),
				},
				{},
				{
					yoko(1, 60, -300, { Hankei = 6.4, Nobi = 0.12 }),
					yoko(9, -60, 300, { Katamuki = 8, Takasa = 3.6, Hankei = 7, Nobi = 0.12 }),
					yoko(17, 60, -300, { Katamuki = -8, Hankei = 8, Haba = 1.7, Nobi = 0.12, Nokori = 0.16 }),
				},
				{
					yoko(1, 60, -50, { Katamuki = -12, Takasa = 3.6, Hankei = 6.6 }),
					yoko(6, -60, 50, { Katamuki = 12, Takasa = 3.6, Hankei = 6.6 }),
					yoko(11, 60, -50, { Katamuki = -12, Takasa = 3.6, Hankei = 6.6 }),
					shime(16, 12, 2.6),
				},
			},
		}
	end

	-- 酉花。しなる筆がゆっくり消える
	do
		local yoko, tate = fudeOf({ Takasa = 3, Hankei = 7.6, Haba = 1.9, Hayame = 0.03, Nobi = 0.1, Nokori = 0.2 })
		Config.WazaMitame.Bukishu.Doku = {
			Iro = { 190, 130, 235 },
			Iro2 = { 160, 235, 100 },
			Attack = {
				{ yoko(1, 60, -30, { Katamuki = -6, Takasa = 3.4 }) },
				{ yoko(1, 68, -62, { Katamuki = -12 }) },
				{ yoko(1, 55, -40, { Katamuki = -12, Takasa = 3.6, Hankei = 6.4, Haba = 1.5 }) },
				{ yoko(1, -72, 68, { Katamuki = 16, Hankei = 8, Haba = 2.2 }) },
				{ yoko(1, 62, -62, { Katamuki = -8, Takasa = 3.6, Hankei = 6.8, Haba = 1.6 }) },
				{
					yoko(1, -60, 300, { Katamuki = 8, Takasa = 2.2, Hankei = 9, Haba = 2.2, Nobi = 0.14 }),
					haneru(1, "Doku", 5.5, 8),
				},
			},
			ChargeKogeki = {
				{
					yoko(
						1,
						78,
						-76,
						{ Katamuki = -8, Takasa = 3.4, Hankei = 9.4, Haba = 2.8, Senko = 5, Nokori = 0.26 }
					),
				},
				{ tate(1, -12, 100, { Katamuki = -32, Hankei = 8.4, Haba = 2.6, Senko = 5, Nokori = 0.26 }) },
				{
					yoko(1, -66, 66, { Katamuki = 20 }),
					yoko(2, 62, -52, { Katamuki = -24, Takasa = 5.2 }),
					yoko(3, -62, 52, { Katamuki = 24, Takasa = 6 }),
					yoko(
						4,
						70,
						-66,
						{ Katamuki = -18, Takasa = 6.2, Hankei = 8.6, Haba = 2.6, Senko = 5, Nokori = 0.26 }
					),
				},
				{},
				{
					yoko(1, 60, -300, { Hankei = 6.8, Haba = 1.5, Nobi = 0.13, Nokori = 0.14 }),
					yoko(
						9,
						-60,
						300,
						{ Katamuki = 8, Takasa = 3.6, Hankei = 7.4, Haba = 1.5, Nobi = 0.13, Nokori = 0.14 }
					),
					yoko(17, 60, -300, { Katamuki = -8, Hankei = 8.2, Haba = 2, Nobi = 0.13 }),
				},
				{
					yoko(1, 60, -50, { Katamuki = -12, Takasa = 3.6, Hankei = 6.8, Haba = 1.5 }),
					yoko(6, -60, 50, { Katamuki = 12, Takasa = 3.6, Hankei = 6.8, Haba = 1.5 }),
					yoko(11, 60, -50, { Katamuki = -12, Takasa = 3.6, Hankei = 6.8, Haba = 1.5 }),
					shime(16, 12, 2.8),
					haneru(16, "Doku", 6, 12),
				},
			},
		}
	end

	-- 石舟斎。細く長い一筆が鋭く走って、すっと消える
	do
		local yoko, tate, tsuki =
			fudeOf({ Takasa = 3.2, Hankei = 8.8, Haba = 1.5, Hayame = 0.03, Nobi = 0.08, Nokori = 0.13 })
		Config.WazaMitame.Bukishu.Katana = {
			Hito = "Yaiba",
			Iro = { 238, 243, 250 },
			Iro2 = { 80, 120, 190 },
			Attack = {
				-- 正面打ちは左の上から。次の右袈裟と交わって見える
				{ tate(1, 105, -12, { Katamuki = -26 }) },
				{ yoko(1, 62, -70, { Katamuki = -30, Takasa = 3.6 }) },
				{ yoko(1, -75, 75, { Hankei = 9.2 }) },
				{ tsuki(1, { Hankei = 14, Senko = 4, Nokori = 0.18 }) },
				{ yoko(1, 60, -300, { Katamuki = 4, Hankei = 9.2, Nobi = 0.14 }) },
				{ tate(1, 105, -14, { Hankei = 9.4, Haba = 2, Senko = 5, Nokori = 0.18 }) },
			},
			ChargeKogeki = {
				{ yoko(1, 85, -85, { Hankei = 10.5, Haba = 2.2, Senko = 5, Nobi = 0.1, Nokori = 0.22 }) },
				{ tate(1, -12, 100, { Hankei = 9.4, Haba = 2, Senko = 5, Nobi = 0.1, Nokori = 0.22 }) },
				{
					tate(1, -12, 95),
					yoko(2, 65, -65, { Katamuki = -30, Takasa = 3.8 }),
					yoko(3, -65, 65, { Katamuki = -30, Takasa = 3.8 }),
					tate(4, 105, -14, { Hankei = 9.4, Haba = 2, Senko = 5, Nokori = 0.18 }),
				},
				{ yoko(1, 60, -300, { Takasa = 2.6, Hankei = 11, Haba = 2, Nobi = 0.15, Nokori = 0.22 }) },
				{
					yoko(1, 65, -60, { Katamuki = -30, Takasa = 3.8 }),
					yoko(2, -65, 60, { Katamuki = 30, Takasa = 3.8 }),
					yoko(3, 65, -65, { Katamuki = -16, Takasa = 4 }),
					yoko(4, -70, 65, { Katamuki = 4 }),
					yoko(5, 70, -65, { Katamuki = -12, Takasa = 4 }),
					yoko(6, -90, 90, { Hankei = 10.5, Haba = 2.2, Senko = 5, Nobi = 0.1, Nokori = 0.22 }),
				},
				-- 大上段。落ちた刃から、足もとを一周する輪
				{
					tate(1, 112, -14, { Hankei = 10.2, Haba = 2.4, Senko = 6, Nobi = 0.1, Nokori = 0.24 }),
					shime(2, 13, 2.8),
				},
			},
		}
	end

	-- 金鬼。太く長い一筆が重く走る
	do
		local yoko, tate, _, wa =
			fudeOf({ Takasa = 2.8, Hankei = 10.4, Haba = 2.6, Hayame = 0.05, Nobi = 0.13, Nokori = 0.18 })
		Config.WazaMitame.Bukishu.Zanbato = {
			Hito = "Omoi",
			Iro = { 255, 158, 84 },
			Iro2 = { 205, 70, 35 },
			Attack = {
				{ yoko(1, 85, -88) },
				{ yoko(1, -88, 88) },
				{ tate(1, 100, -14, { Hankei = 9.4, Senko = 5 }) },
				{ yoko(1, -85, 90, { Katamuki = 16, Takasa = 3.6 }) },
				{ yoko(1, 60, -300, { Hankei = 11.4, Nobi = 0.17 }) },
				-- 跳んで叩き下ろし、足もとを一周する輪と火の粉
				{
					tate(1, 102, -14, { Hankei = 9.8, Haba = 3, Senko = 6, Nokori = 0.22 }),
					wa(2, { Hankei = 12, Haba = 2 }),
					haneru(1, "Hinoko", 6, 14),
				},
			},
			ChargeKogeki = {
				{ yoko(1, 95, -95, { Hankei = 11.8, Haba = 3.4, Senko = 6, Nokori = 0.26 }) },
				{ tate(1, -14, 98, { Hankei = 9.8, Haba = 3, Senko = 6, Nokori = 0.26 }) },
				{
					yoko(1, 85, -85),
					tate(2, 100, -14, { Hankei = 9.4 }),
					tate(3, 100, -14, { Katamuki = -32, Hankei = 9.8, Haba = 3, Senko = 6, Nokori = 0.24 }),
				},
				{ yoko(1, 60, -300, { Hankei = 12.8, Haba = 3.2, Nobi = 0.18, Nokori = 0.24 }) },
				{
					yoko(1, 85, -85),
					yoko(2, -85, 87),
					yoko(3, 95, -95, { Hankei = 12.2, Haba = 3.4, Senko = 6, Nokori = 0.26 }),
				},
				-- 渾身の叩きつけ
				{
					tate(1, 105, -14, { Hankei = 10.4, Haba = 3.3, Senko = 7, Nokori = 0.28 }),
					shime(2, 15, 3.6),
					haneru(1, "Hinoko", 6.5, 22),
				},
			},
		}
	end

	-- 刃のほかの武器種の、溜めの合図（2026-12-27）。Hone は段ごとの集まる手か足で、当てる手・足か、溜めの間に高く上げる手を選ぶ。Haba は武器の
	-- 太さに合わせる
	do
		local function tame(haba: number, hone: { { string } }): WazaTameDef
			return { Hone = hone, Kazu = 6, Nami = 2, Kyori = 6.4, Haba = haba, Hashiru = 0.66, Owari = 0.05 }
		end
		local migi, hidari, ryote, ashi = { "RightHand" }, { "LeftHand" }, { "RightHand", "LeftHand" }, { "LeftFoot" }
		local kumi = Config.WazaMitame.Bukishu
		kumi.Katana.Tame = tame(1.4, { migi, migi, migi, migi, migi, ryote })
		kumi.Zanbato.Tame = tame(2, { migi, ryote, migi, migi, migi, ryote })
		kumi.Doku.Tame = tame(1.5, { ashi, ashi, migi, migi, ryote, migi })
		kumi.Makimono.Tame = tame(1.6, { ryote, migi, migi, migi, hidari, ryote })
		kumi.Gofu.Tame = tame(1.5, { ryote, migi, migi, ryote, hidari, ryote })
		kumi.Efude.Tame = tame(1.8, { migi, migi, migi, migi, migi, migi })
		kumi.Taikyoku.Tame = tame(1.5, { hidari, ryote, ryote, ryote, migi, migi })
	end
end

-- 甲賀3「望まぬ進軍」（#694。Stages.luau の Koga3）の値。広さは伊賀2 の城の南半分、難しさは仮の値
do
	-- 部隊の兵数（1 人出撃。#707）。敵軍は下の倍率 2 を掛けて 2504（始めから 1616、段で出る隊 888）で、伊賀3 の敵軍 3505 の約 0.7 倍（本人
	-- 2027-01-01「伊賀3の0.7倍にして敵味方とも」）。味方軍は敵軍の始めと同じくらいの 1648（本人 2027-01-01「岩爺も320にしてよ。味方を敵と
	-- 同じくらいの兵力にし、士気で負けてる感じに」）。本陣の守備は甲賀1・2 と同じ 48。将のいない番所 2 つ（18）と八の砦（30）は少ないまま
	-- （番所は 1 人で落とす所。#388「湧き方は増やさないほうがいいかも」）。一の砦も、門が開くまで 1 人で攻めることがあるので、ほかの砦より
	-- 少なくする
	Config.Butai.Heisu.Koga3 = {
		MikataHonjin = 48,
		MikataGanziHei = 320,
		MikataOto = 320,
		MikataUka = 320,
		MikataIzuna = 320,
		MikataKonga = 320,
		TekiNishiBayashi = 40,
		TekiMaeJin = 40,
		TekiHigashiNo = 40,
		TekiNishiBan = 9,
		TekiHigashiBan = 9,
		TekiToride1 = 45,
		TekiShion = 85,
		TekiYui = 85,
		TekiAnne = 85,
		TekiToride8 = 15,
		TekiKanaOni = 85,
		TekiToride5 = 85,
		TekiToride6 = 60,
		TekiHonjin = 125,
		TekiHi1 = 40,
		TekiHi2 = 40,
		TekiHi3 = 40,
		TekiHayate1 = 54,
		TekiHayate2 = 54,
		TekiHayate3 = 54,
		TekiHayate4 = 54,
		TekiHayate5 = 54,
		TekiHayate6 = 54,
	}
	-- 伊賀3 と同じ 2 倍。2 人以上で足す加勢の上忍の隊も、伊賀3 と同じ兵数になる。予備兵の倍率は全体の値（Gundan 節の YobiheiRate）のまま
	Config.Butai.HeisuBairitsu.Koga3 = { Tekigun = 2 }
	-- 兵の数は敵軍の始めと同じくらいで、士気は負けて始まる（#707。本人の言葉は上）。伊賀3 と同じ値。名前のある敵の将を、味方の将が倒れずに
	-- 4 回倒すと、70 と 70 で並ぶ
	Config.Shiki.StageInitial.Koga3 = { Tekigun = 80, Mikatagun = 50 }
	-- 味方軍の個体の割合（#704）。1 人なら 160 体のうち 64 体までが味方軍で、残りが敵軍
	local mikataRateStage = Config.GeninKotai.MikataRateStage :: { [string]: number }
	mikataRateStage.Koga3 = 0.4
	-- 敵軍の砦の守備の目標（#705）。ふだんの 10 では、始めの兵が尽きた後に敵が約 9 人まで減り、味方 2 隊と着いても戦う相手がいない。番所
	-- 2 つと一の砦は、門が開くまでプレイヤーだけで攻める所なので 10 のまま。味方軍が取った後も 10。どれも仮の値
	Config.Kyoten.StageShubiMokuhyo.Koga3 = {
		Tekigun = {
			NishiBayashi = 20,
			MaeJin = 20,
			HigashiNo = 20,
			Toride3 = 18,
			NakaToride = 18,
			Toride4 = 18,
			Toride8 = 18,
			Toride5 = 18,
			Toride6 = 18,
			Toride7 = 24,
		},
	}
	-- 敵軍の砦は 100（守備の目標が 2 倍で、倒れる数も増えるので、全体の 80 より上げる）。一の砦は目標 10 のままなので 80、番所は 40（1 人で
	-- 落とす所。甲賀2 の谷と同じ）。七の砦は 600（令より先に落ちると補充が止まり、令との戦いの後半に敵がいなくなる。味方の隊が 320 に
	-- なって落ちるのが早まったので、#707 で 300 から上げた。勝ちは令の撃破だけで決まる）。中の砦は、岩爺のいる間
	-- （味方軍の物の間）だけ 300（#707 で 160 から。金鬼の隊が攻め続けるので、プレイヤーが離れていると耐久だけが減る）
	Config.Kyoten.StageTaikyu.Koga3 = {
		Tekigun = {
			Kyoten = 100,
			Honjin = 600,
			ById = { NishiBan = 40, HigashiBan = 40, Toride1 = Config.Kyoten.Taikyu.Tekigun.Kyoten },
		},
		Mikatagun = {
			Kyoten = Config.Kyoten.Taikyu.Mikatagun.Kyoten,
			Honjin = Config.Kyoten.Taikyu.Mikatagun.Honjin,
			ById = { NakaToride = 300 },
		},
	}
	-- 令・結・餡音・紫苑は、味方の時と同じ人物の型の表を指す（表は写さない。AGENTS.md「キャラの型とモーション」）。4 人の型は Kojin でなく
	-- MikataKojin にある。金鬼の型は #703、奥義と Hamari の行は #696・#697
	local mikataKojin = Config.Kata.MikataKojin :: { [string]: { [string]: KataDef } }
	local kari = Config.Kata.Kari :: KariKataSection
	for ko, moto in
		{ KariReiIga = "KariRei", KariYuiIga = "KariYui", KariAnneIga = "KariAnne", KariShionIga = "KariShion" }
	do
		mikataKojin[ko] = mikataKojin[moto]
		kari.Yaku[ko] = kari.Yaku[moto]
	end
	-- 味方のイズナ（#707）は、伊賀3 の二の丸門の番の将と同じ型の表と、はめの見張りの行を指す（写さない）
	local kojin = Config.Kata.Kojin :: { [string]: { [string]: KataDef } }
	local hamari = Config.Kata.Hamari :: { [string]: HamariDef }
	kojin.KariIzunaKo = kojin.KariKogaBan4
	hamari.KariIzunaKo = hamari.KariKogaBan4;
	(kari.Stage :: { [string]: boolean }).Koga3 = true
end

return Config
