--!strict
-- 攻城兵器（#244 の PM判断 2026-12-03 17:10。伊賀3「甲賀の城 総攻め」の 3 段の投石機・衝車・火矢台）。耐久のある置物として
-- 戦場に出し、敵が壊しに来る。決まった秒数だけ守り切ると働く。ステージごとの兵器の表と、状態の移り・ダメージの計算を持つ。
-- Roblox の API は使わない。秒・耐久・士気は Config.luau の Heiki 節。動かすのは HeikiService
--
-- 決まり
-- - 兵器は、段階の目標（Dankai.luau）の段 dan の番の間だけ出る。番の間に、手前の拠点 kyoten が味方軍のものなら、置く場所
--   （x, z。区画の中心から）へ直接出る（運ばない。プレイヤーの操作は無い）
-- - 出てから MamoruByo 秒のあいだ耐久が残れば働く（Hataraita）。働いた兵器は、その出撃の間ずっと働いたまま（壊れない）
-- - 耐久が 0 になったら壊される（Kowasareta）。DashiNaoshiByo 秒の後に、同じ場所へ耐久を満たして出し直し、MamoruByo 秒を
--   初めから数える。何度でも出し直す（負けにはならない）
-- - 手前の拠点を見るのは、出る時と出し直す時だけ。出た後に拠点を取り返されても、兵器は残って秒を数え続ける。出し直す時に
--   拠点が味方軍のものでなければ、味方軍のものになるまで待つ
-- - 段の番が過ぎたら（窓口で段を飛ばした時も）、働いていない兵器は片付ける（Owari）。働いた兵器は残す
-- - 壊しに来るのは、配置の部隊の欄 heiki（Haichi.luau）にこの兵器を書いた部隊。兵器を守っている間、その部隊は兵器の場所へ
--   向かう（Hoshin.luau の「兵器」）。段の効果で出る隊は、兵器のそば（配置の部隊の欄 deruZure）に出す
-- - 守りに来るのは、兵器を持つ軍の、戦線の攻める先の並び（配置の部隊の欄 sensen）に手前の拠点 kyoten のある部隊（mamoruKa。
--   #244 の PM判断 2026-12-03 20:15）。兵器を守っている間、手前の拠点で待つ代わりに兵器のそばで護衛する（#346。Hoshin.luau の
--   「兵器を守る」「護衛」。離れた所で交戦していても切り上げて兵器へ向かい、そばにとどまって、兵器に近づいた相手と戦う）
-- - 両軍が兵器へ向かうのは、守っている間と、次に進めた時に出る間（mukauKa）
-- - ダメージ（damageOf）は、壊しに来る部隊のうち、兵器から KogekiKyori スタッド以内にいる部隊の兵数で決める
--   （兵 1 人あたり毎秒 DamagePerHei）。相手の部隊と交戦していても同じ（#244 の PM判断 2026-12-03 20:15。前は交戦している隊を
--   0 倍にしていて、放っておいても壊されなかった）。プレイヤーや味方の部隊が、壊しに来る隊の兵を減らせば減りが遅くなる。
--   隊が全滅していれば MamoruByo 秒で働く。部隊を失った上忍だけでは壊せない
-- - 壊しに来る隊が、その兵器を護衛している隊（守りに来る隊のうち護衛の判断で動いている隊）と交戦している間だけ、その隊の
--   ダメージに GoeiChuBairitsu を掛ける（欄 goeiChu。#346 の PM判断 2026-12-05 17:15「護衛が着いて戦っても放置と同じ秒で
--   壊れ、護衛が見た目だけ」）。護衛が着く前・護衛のいない兵器・護衛でない隊との交戦は今までどおり。兵器・人物・ステージで分けない
-- - 耐久が上限の KikiRate 以下になったら、出るたびに 1 回だけ危機を知らせる（Kiki。画面は「<名前>が危ない！ 救援を」の札）
-- - 働き（hataraki。並べた順に起こす）
--   | shurui | 起きること |
--   |---|---|
--   | MonAkeru | 門 mon を開ける（MonService） |
--   | ShikiSageru | 軍 gun の軍全体の士気を下げる（量は Config.luau の Heiki 節の HatarakiShikiSage の、そのステージのその兵器の値。 |
--   |             | 下がる側の軍の倍率 Shiki.sageRyo を通す） |
-- - 守り切ったら味方軍の士気を ShikiMamotta、壊されたら敵軍の士気を ShikiKowasareta だけ上げる（相手の軍は下げない。
--   ShikiService.ageru）
-- - 行の欄 utsu を書いた兵器は、守っている間（Mamoru）、撃ち続ける（#345 の本人の依頼 2026-12-05「投石機や火矢など、動くように
--   できるかなあ？」）。出てから hajime 秒で 1 発目を放し、その後 kankaku 秒ごとに放す。着弾は、放してから飛ぶ秒
--   （Config.luau の OkimonoMitame 節の、その見た目の種類の UtsuTobuByo）の後に、行の場所（x, z。区画の中心から）の周り
--   （発ごとに chirashi の四角の中へ決め打ちでずらす。OkimonoMitame.utsuZureOf）へ落ちる。クライアントの描き手も同じ欄と
--   同じ秒から弧と着弾を描く（サーバーが出た時刻を Attribute に書く）
--   - 着弾の当たり（ataruOf）は、相手の軍の下忍の個体のうち、着弾から hankei 以内の近い順に kazu 体までを倒すだけ。
--     味方の体・将（上忍と首領）・拠点の耐久・兵器の耐久には当てない（HeikiService は、倒れた個体を「個体が倒れた時」の
--     共通の口 EnemyService.damage に通す。部隊の兵数が 1 ずつ減り、拠点の耐久には数えない）
--   - 守っている間に放した発は、状態が変わった後（働いた・壊された）も着く。まだ放していない発は出ない
--   - 着く所は、撃つたびに、放す時に敵へ寄せる（yoseOf。#345 の PM判断 2026-12-06）: 兵器から Config.luau の Heiki 節の
--     UtsuYoseMin 以上・届く距離（行の欄 todoku。省くと UtsuTodoku）以内にいる、相手の軍の下忍の個体のうち、いちばん
--     固まっている所。いなければ行の場所（x, z）。放した後は、着くまでに敵が動いても変えない。発ごとのずれ（chirashi）は、
--     寄せた所を中心に今までどおり足す。サーバーが放す時に選び、Attribute で描き手へ渡す（HeikiService）
-- - 値の組（行の欄 kumi。#405 の伊賀4 の祭壇の灯）: 行に組の名前（Config.luau の Heiki 節の Kumi の行）を書いた兵器は、
--   守る秒・出し直しの秒・耐久・士気の量を、節の値の代わりに組の行の値で数える（行に無い値は節の値。paramsOf）。省いた
--   兵器は今までどおり節の値。組は出撃の途中で替えられる（段の効果 HeikiKae。HeikiService.setKumi）。替えた組は、次に
--   出る・出し直す時から効く（守っている間の残り秒と耐久は、出た時の組のまま数える）

local Config = require("./Config")
local Moji = require("./Moji")

export type Params = Config.HeikiSection

export type Hataraki = {
	shurui: "MonAkeru" | "ShikiSageru" | "YaguraKuzusu",
	-- MonAkeru: 門 ID
	mon: string?,
	-- ShikiSageru: 士気を下げる軍
	gun: ("Mikatagun" | "Tekigun")?,
	-- YaguraKuzusu: 崩す櫓の ID（そのステージの櫓の表。1 つ以上。#245）
	yagura: { string }?,
}

-- 櫓（壊せる置物。#245 の PM判断 2026-12-03 20:15）。兵器の働き YaguraKuzusu で崩れる。崩れると、櫓を持つ軍（兵器を壊しに
-- 来る側）の軍全体の士気が Config.luau の Heiki 節の YaguraShikiSage だけ下がる。兵器の欄 yagura に書くと、その櫓が全部
-- 崩れるまで兵器は出ない。櫓は見た目だけで、当たりも攻撃も無い（味方を射る矢は後の作業）
export type Yagura = {
	id: string,
	name: string,
	-- 置く場所（区画の中心から。x は東、z は南が +）
	x: number,
	z: number,
	-- 見た目の種類（#304。形の表 OkimonoMitame.luau の行）
	mitame: string,
}

-- 守っている間に撃ち続ける（#345）
export type Utsu = {
	-- 出てから 1 発目を放すまでの秒と、撃つ間隔（秒）
	hajime: number,
	kankaku: number,
	-- 着弾の中心（区画の中心から。x は東、z は南が +）と、発ごとの散らばり（一辺。スタッド）
	x: number,
	z: number,
	chirashi: number,
	-- 当たりの半径（スタッド）と、1 発で倒す敵の下忍の個体の上限
	hankei: number,
	kazu: number,
	-- 当たった個体を着弾の中心から吹き飛ばすか（投石機の石）。省くと、その場で倒れる（火矢）
	futtobi: boolean?,
	-- 着く所を敵へ寄せる時に届く距離（兵器から。スタッド）。省くと Config.luau の Heiki 節の UtsuTodoku
	todoku: number?,
}

-- 着弾の候補の体。gun は軍、shurui は体の種類（Genin は下忍の個体。将の体は Jonin）
export type Mato = { x: number, z: number, gun: string, shurui: string }

export type Teigi = {
	id: string,
	-- 画面に出す名前（頭上の帯と危機の札）
	name: string,
	-- この段の番の間だけ出る（Dankai.luau の段 ID）
	dan: string,
	-- 手前の拠点。味方軍のものなら出る
	kyoten: string,
	-- 置く場所（区画の中心から。x は東、z は南が +）
	x: number,
	z: number,
	hataraki: { Hataraki },
	-- この櫓（そのステージの櫓の表の ID）が全部崩れるまで出ない（#245）。省くと、段の番と手前の拠点だけで出る
	yagura: { string }?,
	-- 見た目の種類（#303。形の表 OkimonoMitame.luau の行。部品の模型と働く動きを、クライアントの描き手が描く）
	mitame: string,
	-- 守っている間に撃ち続ける（#345）。省くと撃たない。見た目の種類の行に、撃つ動き（形の表の欄 utsu）が要る
	utsu: Utsu?,
	-- 値の組（#405。Config.luau の Heiki 節の Kumi の行の名前。冒頭の「値の組」）。省くと節の値
	kumi: string?,
}

-- Machi はまだ出ていない（段の番か手前の拠点を待っている）、Mamoru は出ていて守っている、Hataraita は働いた、
-- Kowasareta は壊されて出し直しを待っている、Owari は働かないまま段の番が過ぎて片付けた
export type Jotai = "Machi" | "Mamoru" | "Hataraita" | "Kowasareta" | "Owari"

export type State = {
	id: string,
	jotai: Jotai,
	-- 耐久（Mamoru の間。ほかは 0。Hataraita は働いた時の値のまま）
	taikyu: number,
	-- Mamoru: 働くまでの残り秒。Kowasareta: 出し直しまでの残り秒。ほかは 0
	nokori: number,
	-- 出た回数と、壊された回数
	deta: number,
	kowasareta: number,
	-- 今の出番で、危機を知らせたか
	kiki: boolean,
}

export type Nyuryoku = {
	-- 兵器の段の番の間か
	ban: boolean,
	-- 手前の拠点が味方軍のものか
	kyotenMikata: boolean,
	-- この間に受けたダメージ
	damage: number,
	-- 出てよいか（兵器の欄 yagura の櫓が全部崩れているか。Heiki.dekiruKa）。省くと出てよい
	dekiru: boolean?,
}

-- Deta は出た（出し直しも）、Hataraita は働いた、Kowasareta は壊された、Kiki は耐久が減って危ない、Owari は片付けた
export type Dekigoto = "Deta" | "Hataraita" | "Kowasareta" | "Kiki" | "Owari"

-- 壊しに来る部隊 1 つ。heisu は兵数、kyori は兵器までの水平の距離。id（部隊 ID）・kosen（相手の部隊と交戦しているか）・
-- aite（交戦の相手の部隊 ID を「,」でつないだもの。#346）・goei（この兵器を護衛する判断で動いているか。守りに来る部隊だけ）は
-- 窓口に出すための欄で、ダメージの計算は見ない（HeikiService は、守りに来る部隊も同じ形で窓口に出す）
export type Kogekite = {
	heisu: number,
	kyori: number,
	id: string?,
	kosen: boolean?,
	aite: string?,
	goei: boolean?,
	-- 壊しに来る部隊が、この兵器を護衛している隊と交戦しているか（damageOf が倍率を掛ける。#346）
	goeiChu: boolean?,
}

local Heiki = {}

-- 兵器を置くフォルダ（workspace の下）の名前と、危機の合図の Attribute（フォルダに書く。連番と兵器を kikiTextOf の形で）
Heiki.FOLDER = "Heiki"
Heiki.KIKI_ATTRIBUTE = "KikiShirase"

local definitions: { [string]: { Teigi } } = {
	-- 伊賀3 の 3 段（攻城）。場所は docs/map/iga-3.md の図の 衝車 400,625・火矢台 712,700 を、区画の中心からの位置
	-- （x = 図の x − 400、z = 図の y − 500）へ直したもの。3 つとも働いたら 4 段へ（Dankai.luau の HeikiZenin）。
	-- 投石機は図の 165,760（区画の中心から -235,260。本陣から竹林へ上る道の脇の足場で、道の障壁の壁に囲まれて拠点からも
	-- 道からも見えなかった）から、西の竹林の拠点の北の口を出てすぐの、搦手門へ向かう道の上へ動かした（#311 の本人の
	-- 依頼 2026-12-05「投石機が拠点ではなく隠れた変なところに置かれてた」）。拠点の中心（-260,180）から道の真ん中を
	-- 北へ 72。拠点の範囲の縁（z 135）から 25 離す（護衛の隊が止まる所が拠点の範囲に入らない。Hoshin 節の GoeiHankei）
	Iga3 = {
		{
			id = "Tosekiki",
			name = "投石機",
			dan = "Kojo",
			kyoten = "NishiTake",
			x = -244,
			z = 110,
			mitame = "Tosekiki",
			-- 守っている間、6 秒ごとに石を投げる（#345。出て 2 秒・8 秒…56 秒の 10 発）。落ちるのは搦手門の前の土橋の
			-- 北の端（区画の中心から -240, 78。投石機から約 32。搦手番が出る所 (-242, 86) の門の側）で、1 発で近くの
			-- 敵の下忍の個体を 3 体まで吹き飛ばす。本文の「門の向こう（西曲輪のあたり）」は、門の線の壁（上の端 26.6）の
			-- 陰になって通常のカメラから着弾が見えず、下忍の個体もいないので、門の手前にした
			utsu = { hajime = 2, kankaku = 6, x = -240, z = 78, chirashi = 8, hankei = 9, kazu = 3, futtobi = true },
			-- 搦手門を破り、門の脇の壁の上の櫓 2 つを崩す（#245。櫓が残る間は 6 段の衝車を出せない）
			hataraki = {
				{ shurui = "MonAkeru", mon = "KarameteMon" },
				{ shurui = "YaguraKuzusu", yagura = { "NinoYaguraNishi", "NinoYaguraHigashi" } },
			},
		},
		{
			id = "Shosha",
			name = "衝車",
			dan = "Kojo",
			kyoten = "ZensenJin",
			x = 0,
			z = 125,
			mitame = "Shosha",
			hataraki = { { shurui = "MonAkeru", mon = "OteMon" } },
		},
		{
			id = "Hiyadai",
			name = "火矢台",
			dan = "Kojo",
			kyoten = "HigashiSawa",
			x = 312,
			z = 200,
			mitame = "Hiyadai",
			-- 守っている間、4 秒ごとに火矢の束を放つ（#345。出て 2 秒・6 秒…58 秒の 15 回）。降るのは、火矢台から水門の
			-- ほうへ約 34 の、東の沢の北寄り（区画の中心から 300, 168。水門へ向かう道の手前）で、1 回で
			-- 近くの敵の下忍の個体を 2 体まで倒す。本文の「東曲輪のあたり」は、門の線の壁の陰で見えないので、門の手前にした
			utsu = { hajime = 2, kankaku = 4, x = 300, z = 168, chirashi = 8, hankei = 8, kazu = 2 },
			hataraki = {
				{ shurui = "ShikiSageru", gun = "Tekigun" },
				{ shurui = "MonAkeru", mon = "SuiMon" },
			},
		},
		-- 6 段（二の丸）の頭の衝車（#245 の PM判断 2026-12-03 20:15）。二の丸門（区画の中心から 0,-155）の外側（南）43 の、
		-- 中の櫓台の北寄り（拠点の範囲の中。北の縁から 18）に出る。手前の拠点は中の櫓台（#340。前は大手曲輪で、場所は
		-- 0,-100。奥曲輪の 3 拠点を足して、二の丸門の前へ寄せた）。櫓 2 つが崩れるまで出ない。守り切ると、二の丸門の前まで
		-- 進んで丸太で打ち、最後の一打で二の丸門が開く（3 段の大手門の衝車と同じ見た目の種類。#312 の動き）。
		-- 前は井楼だった（#344 の本人の依頼 2026-12-05「井闌は上に乗って侵入するやつだと思うけど、扉がぱっと空いて意味不明
		-- だった。衝車にしようか」）。見た目の種類と名前だけを替え、ID は Seiro のまま（窓口・記録・配置の部隊の欄 heiki・
		-- 戦況の台詞の行が引く）。井楼の形（OkimonoMitame.luau の Seiro）は、ほかのステージで使えるよう残してある
		{
			id = "Seiro",
			name = "衝車",
			dan = "Ninomaru",
			kyoten = "OkuNaka",
			x = 0,
			z = -112,
			mitame = "Shosha",
			hataraki = { { shurui = "MonAkeru", mon = "NinomaruMon" } },
			yagura = { "NinoYaguraNishi", "NinoYaguraHigashi" },
		},
	},
	-- 伊賀4 の雨乞いの祭壇の灯（#405。本人の確定 2026-12-07「祭壇の灯は、伊賀3 の攻城兵器の守りと要石の見た目替えで作る」）。
	-- 5 段（四方の灯。Dankai.luau の Tomoshibi）の番の間、祭壇の中心 (130, 520) から東西南北へ 26 の所に 4 つ出る（祭壇の
	-- 台の上の平らな所。拠点の範囲 80 × 80 の中）。手前の拠点は雨乞いの祭壇。値の組 Tomoshibi で、各 90 秒守ると点り
	-- （働く）、壊されたら 60 秒後に出し直す。どれか 1 つが点ったら次の段（最後の祈り）へ進み、残りは片付く（HeikiZenin の
	-- 数の欄 kazu。#547）。働きは無い
	-- （門も士気も動かさない）。見た目は要石（注連縄を巻いた石と光の玉。OkimonoMitame.luau の Kanameishi）。壊しに来る隊は
	-- 配置の部隊の欄 heiki（Haichi.luau の Iga4）
	Iga4 = {
		{
			id = "TomoshibiKita",
			name = "北の灯",
			dan = "Tomoshibi",
			kyoten = "Saidan",
			x = 130,
			z = 494,
			mitame = "Kanameishi",
			hataraki = {},
			kumi = "Tomoshibi",
		},
		{
			id = "TomoshibiHigashi",
			name = "東の灯",
			dan = "Tomoshibi",
			kyoten = "Saidan",
			x = 156,
			z = 520,
			mitame = "Kanameishi",
			hataraki = {},
			kumi = "Tomoshibi",
		},
		{
			id = "TomoshibiMinami",
			name = "南の灯",
			dan = "Tomoshibi",
			kyoten = "Saidan",
			x = 130,
			z = 546,
			mitame = "Kanameishi",
			hataraki = {},
			kumi = "Tomoshibi",
		},
		{
			id = "TomoshibiNishi",
			name = "西の灯",
			dan = "Tomoshibi",
			kyoten = "Saidan",
			x = 104,
			z = 520,
			mitame = "Kanameishi",
			hataraki = {},
			kumi = "Tomoshibi",
		},
	},
}

Heiki.definitions = definitions

-- 櫓の表。伊賀3 は外の門の線（z 65）の壁の上の、搦手門の東脇と大手門の西脇の 2 つ（#311 の PM判断 2026-12-05 17:15「櫓を門の
-- すぐ脇へ寄せる。脇の壁の上、台なし、屋根が門の屋根より低い」）。見た目は壁の上に載る小さい櫓（OkimonoMitame.luau の
-- Kabeyagura。足もと 10.1・壁の漆喰の上の端 22.6 から上の端 約 42.6）。
-- - 門の中心から 42（PM判断の「30 以内」には置けない。櫓門は口の真ん中から、体が 30・床が 33・屋根が 35.5・鬼瓦が 36.2 まで
--   あり、30 以内は櫓門の中になる。櫓門の屋根の端から 0.8 空けた、いちばん近い所）
-- - 側は、通常のカメラ（北向き）で画に入り、左上の拠点の札と右上のミニマップにかからない方（検査 Iga3Shiro.spec.luau が画面の
--   中の位置を計算する）。搦手門は、西の竹林の拠点の中心から見て、西脇が拠点の札の下になるので東脇。大手門は、衝車のそば
--   （拠点の外で札は出ない）から見て、東脇が右上の撃破の数とミニマップにかかるので西脇
-- - 前は外の門の線の内側の、門から 66・56 東の高い石垣の台の上（上の端 71.4）で、竹林の中心からは画の右上のミニマップの下に
--   なった。その前は二の丸門の東西（±173,-169）で、どこからも見えなかった
-- ID は前のまま（NinoYagura…。兵器の表と窓口の KuzusuYagura が引く。NinoYaguraHigashi は大手門の西脇にある）
local yaguraDefinitions: { [string]: { Yagura } } = {
	Iga3 = {
		{ id = "NinoYaguraNishi", name = "搦手門の櫓", x = -198, z = 65, mitame = "Kabeyagura" },
		{ id = "NinoYaguraHigashi", name = "大手門の櫓", x = -42, z = 65, mitame = "Kabeyagura" },
	},
}

Heiki.yaguraDefinitions = yaguraDefinitions

-- ステージ stageId の櫓の表。無いステージは空
function Heiki.yaguraListOf(stageId: string?): { Yagura }
	return if stageId then yaguraDefinitions[stageId] or {} else {}
end

-- 兵器 teigi が出てよいか（欄 yagura の櫓が全部崩れているか。kuzureta は崩れた櫓の ID の集合）。欄が無ければ出てよい
function Heiki.dekiruKa(teigi: Teigi, kuzureta: { [string]: boolean }): boolean
	for _, id in teigi.yagura or {} do
		if not kuzureta[id] then
			return false
		end
	end
	return true
end

-- ステージ stageId の兵器の表。無いステージは空
function Heiki.listOf(stageId: string?): { Teigi }
	return if stageId then definitions[stageId] or {} else {}
end

-- ステージ stageId の兵器 id の定義。無ければ nil
function Heiki.get(stageId: string?, id: string): Teigi?
	for _, teigi in Heiki.listOf(stageId) do
		if teigi.id == id then
			return teigi
		end
	end
	return nil
end

-- 兵器 teigi（ステージ stageId の行）の名前の符号（文字の表 MojiHyoHud の Heiki.<ステージ>.<兵器 ID>.Name。#420）。サーバーが
-- 頭上の帯とミニマップの「護衛 → {名前}」へ送り、読む画面が今の言語の名前にする。行の name は日本語の名前
function Heiki.nameFugoOf(stageId: string, teigi: Teigi): string
	return Moji.namaeFugo(`Heiki.{stageId}.{teigi.id}.Name`, teigi.name)
end

-- 兵器 id の画面に出す名前（今の言語。どのステージの表でも。危機の札が、出撃しているステージを知らずに引く）。無ければ nil
function Heiki.nameOf(id: string): string?
	for stageId, list in definitions do
		for _, teigi in list do
			if teigi.id == id then
				return Moji.toku(Heiki.nameFugoOf(stageId, teigi))
			end
		end
	end
	return nil
end

-- 兵器 id の働き ShikiSageru で下げる量（Config.luau の Heiki 節の HatarakiShikiSage。ステージ ID → 兵器 ID → 量）。無ければ nil
function Heiki.shikiSageOf(stageId: string, id: string, params: Params?): number?
	local p = params or Config.Heiki
	local stage = p.HatarakiShikiSage[stageId]
	return if stage then stage[id] else nil
end

-- 値の組 name が Config.luau の Heiki 節の Kumi にあるか（#405）
function Heiki.kumiAruKa(name: string, params: Params?): boolean
	local kumi = (params or Config.Heiki).Kumi
	return kumi ~= nil and kumi[name] ~= nil
end

-- 値の組 kumi（#405。省くか、行が無ければ節の値そのもの）で数える時の値。節の値の写しに、組の行にある値だけを上書きする
function Heiki.paramsOf(kumi: string?, params: Params?): Params
	local p = params or Config.Heiki
	local gyo = if kumi and p.Kumi then p.Kumi[kumi] else nil
	if not gyo then
		return p
	end
	local result = table.clone(p)
	for key, value in gyo :: { [string]: number } do
		(result :: any)[key] = value
	end
	return result
end

-- 出撃ごとの、兵器 id の記録（まだ出ていない）
function Heiki.new(id: string): State
	return { id = id, jotai = "Machi", taikyu = 0, nokori = 0, deta = 0, kowasareta = 0, kiki = false }
end

local function dasu(state: State, p: Params)
	state.jotai = "Mamoru"
	state.taikyu = p.MaxTaikyu
	state.nokori = p.MamoruByo
	state.deta += 1
	state.kiki = false
end

-- dt 秒だけ進める。起きた出来事を起きた順に返す（無ければ空）。state を書き換える
-- - 出た回（Deta）は、その回のダメージを受けない
-- - 同じ回に耐久が尽きて秒も満ちたら、壊された方を先にする（働かない）
function Heiki.susumu(state: State, dt: number, nyuryoku: Nyuryoku, params: Params?): { Dekigoto }
	local p = params or Config.Heiki
	local dekigoto: { Dekigoto } = {}
	local jotai = state.jotai
	if jotai == "Hataraita" or jotai == "Owari" then
		return dekigoto
	end
	if not nyuryoku.ban then
		-- 番の前はそのまま待つ。番が過ぎたら（出たことがあるか、壊されて待っている）片付ける
		if jotai ~= "Machi" then
			state.jotai = "Owari"
			state.taikyu = 0
			state.nokori = 0
			table.insert(dekigoto, "Owari")
		end
		return dekigoto
	end
	if jotai == "Machi" then
		if nyuryoku.kyotenMikata and nyuryoku.dekiru ~= false then
			dasu(state, p)
			table.insert(dekigoto, "Deta")
		end
	elseif jotai == "Mamoru" then
		local damage = nyuryoku.damage
		local taikyu = state.taikyu - (if damage > 0 then damage else 0)
		if taikyu <= 0 then
			state.jotai = "Kowasareta"
			state.taikyu = 0
			state.nokori = p.DashiNaoshiByo
			state.kowasareta += 1
			table.insert(dekigoto, "Kowasareta")
			return dekigoto
		end
		state.taikyu = taikyu
		if not state.kiki and taikyu <= p.MaxTaikyu * p.KikiRate then
			state.kiki = true
			table.insert(dekigoto, "Kiki")
		end
		local nokori = state.nokori - dt
		if nokori <= 0 then
			state.jotai = "Hataraita"
			state.nokori = 0
			table.insert(dekigoto, "Hataraita")
		else
			state.nokori = nokori
		end
	elseif jotai == "Kowasareta" then
		local nokori = state.nokori - dt
		state.nokori = if nokori > 0 then nokori else 0
		if nokori <= 0 and nyuryoku.kyotenMikata and nyuryoku.dekiru ~= false then
			dasu(state, p)
			table.insert(dekigoto, "Deta")
		end
	end
	return dekigoto
end

-- 守っている兵器の耐久を value にする（窓口の確認用。0 から上限までに収める）。守っていなければ何もせず false。
-- 0 にした兵器は、次に進めた時に壊される
function Heiki.setTaikyu(state: State, value: number, params: Params?): boolean
	local p = params or Config.Heiki
	if state.jotai ~= "Mamoru" then
		return false
	end
	state.taikyu = math.clamp(value, 0, p.MaxTaikyu)
	return true
end

-- 守っている兵器の働くまでの残り秒か、壊された兵器の出し直しまでの残り秒を value にする（窓口の確認用。0 以上。0 にすると、
-- 次に進めた時に働く・出し直す。#311 で、60 秒待たずに働く所を見るために足した）。どちらでもなければ何もせず false
function Heiki.setNokori(state: State, value: number): boolean
	if state.jotai ~= "Mamoru" and state.jotai ~= "Kowasareta" then
		return false
	end
	state.nokori = math.max(value, 0)
	return true
end

-- 壊しに来る部隊の一覧 list が、dt 秒の間に兵器へ与えるダメージ（範囲の中の隊の兵数に比例。交戦していても同じ）。
-- 兵器を護衛している隊と交戦している隊（goeiChu）の分だけ、GoeiChuBairitsu を掛ける（#346）
function Heiki.damageOf(list: { Kogekite }, dt: number, params: Params?): number
	local p = params or Config.Heiki
	local heisu = 0
	for _, kogekite in list do
		if kogekite.kyori <= p.KogekiKyori and kogekite.heisu > 0 then
			heisu += if kogekite.goeiChu then kogekite.heisu * p.GoeiChuBairitsu else kogekite.heisu
		end
	end
	return heisu * p.DamagePerHei * dt
end

-- 着弾 (x, z) で倒す体（#345。候補の並び mato の番号を、着弾に近い順に utsu.kazu 個まで）。倒すのは、兵器を持つ軍 mochinushi の
-- 相手の軍の、下忍の個体（shurui が Genin）で、着弾から utsu.hankei 以内の体だけ。味方の軍の体・将の体・遠い体は選ばない
function Heiki.ataruOf(utsu: Utsu, x: number, z: number, mato: { Mato }, mochinushi: string): { number }
	local kouho: { { index: number, kyori: number } } = {}
	for index, item in mato do
		if item.gun ~= mochinushi and item.shurui == "Genin" then
			local dx, dz = item.x - x, item.z - z
			local kyori = math.sqrt(dx * dx + dz * dz)
			if kyori <= utsu.hankei then
				table.insert(kouho, { index = index, kyori = kyori })
			end
		end
	end
	table.sort(kouho, function(a, b)
		if a.kyori ~= b.kyori then
			return a.kyori < b.kyori
		end
		return a.index < b.index
	end)
	local result: { number } = {}
	for i = 1, math.min(#kouho, math.max(math.floor(utsu.kazu), 0)) do
		table.insert(result, kouho[i].index)
	end
	return result
end

-- 着く所を敵へ寄せる時に届く距離（兵器から。行の欄 todoku。省くと Heiki 節の UtsuTodoku）
function Heiki.todokuOf(utsu: Utsu, params: Params?): number
	local p = params or Config.Heiki
	local todoku = utsu.todoku
	if todoku then
		return todoku
	end
	return p.UtsuTodoku
end

-- 放す時に決める、着く所の中心（#345 の PM判断 2026-12-06。発ごとのずれ chirashi を足す前）。兵器 (hx, hz) から
-- UtsuYoseMin 以上・届く距離以内にいる、兵器を持つ軍 mochinushi の相手の軍の下忍の個体（候補の並び mato の、shurui が Genin の
-- 体）のうち、いちばん固まっている所を返す。味方の軍の体・将の体・近すぎる体・届かない体は数えない。
-- - 固まり: 数える体のそれぞれを中心に、当たりの半径 utsu.hankei 以内にいる数える体（自分も入れる）の数。いちばん多い
--   中心を選ぶ（同じ数なら兵器に近い中心、それも同じなら並びの先）。着く所は、その固まりの体の重心
-- - 重心が兵器から UtsuYoseMin より近くなる時（兵器を囲む固まり）は、選んだ中心の体の所にする（兵器の足もとへ落とさない）
-- - 数える体がいなければ、行の場所 (tx, tz) をそのまま返す
-- 3 つ目の返り値は、数えた体の数（0 なら寄せていない）。場所はどれも同じ座標（ワールドでも区画の中心からでもよい）で渡す
function Heiki.yoseOf(
	utsu: Utsu,
	hx: number,
	hz: number,
	tx: number,
	tz: number,
	mato: { Mato },
	mochinushi: string,
	params: Params?
): (number, number, number)
	local p = params or Config.Heiki
	local todoku = Heiki.todokuOf(utsu, p)
	local kouho: { { x: number, z: number, kyori: number } } = {}
	for _, item in mato do
		if item.gun ~= mochinushi and item.shurui == "Genin" then
			local dx, dz = item.x - hx, item.z - hz
			local kyori = math.sqrt(dx * dx + dz * dz)
			if kyori >= p.UtsuYoseMin and kyori <= todoku then
				table.insert(kouho, { x = item.x, z = item.z, kyori = kyori })
			end
		end
	end
	if #kouho == 0 then
		return tx, tz, 0
	end
	local erabi, erabiKazu, erabiX, erabiZ = kouho[1], 0, 0, 0
	for _, chushin in kouho do
		local kazu, sx, sz = 0, 0, 0
		for _, nakama in kouho do
			local dx, dz = nakama.x - chushin.x, nakama.z - chushin.z
			if math.sqrt(dx * dx + dz * dz) <= utsu.hankei then
				kazu += 1
				sx += nakama.x
				sz += nakama.z
			end
		end
		if kazu > erabiKazu or (kazu == erabiKazu and chushin.kyori < erabi.kyori) then
			erabi, erabiKazu, erabiX, erabiZ = chushin, kazu, sx / kazu, sz / kazu
		end
	end
	local dx, dz = erabiX - hx, erabiZ - hz
	if math.sqrt(dx * dx + dz * dz) < p.UtsuYoseMin then
		return erabi.x, erabi.z, #kouho
	end
	return erabiX, erabiZ, #kouho
end

-- 壊しに来る部隊の交戦の相手の部隊 ID の一覧 aiteList に、この兵器を護衛している隊（goeiIds の ID）がいるか
function Heiki.goeiChuKa(aiteList: { string }, goeiIds: { [string]: boolean }): boolean
	for _, id in aiteList do
		if goeiIds[id] then
			return true
		end
	end
	return false
end

-- 兵器を出し直した時に、壊しに来る隊を出し直す兵数（#267）。moto は配置の兵数、kaisu はその兵器が壊された回数（1 回目の
-- 出し直しで 1）。倍率を回数だけ重ねて掛け、四捨五入する（1 人は残す）。壊されていなければ（kaisu が 0 以下）配置の兵数
function Heiki.dashiNaoshiTaiHeisuOf(moto: number, kaisu: number, params: Params?): number
	local p = params or Config.Heiki
	if moto <= 0 then
		return 0
	end
	if kaisu <= 0 then
		return moto
	end
	return math.max(math.floor(moto * p.DashiNaoshiTaiRate ^ kaisu + 0.5), 1)
end

-- 兵器を出し直した時に、将が生きていて戦場に残っている隊から減らす兵数（#267。出し直すたびに兵数を重ねて減らす決まりを、
-- 残っている隊にも掛ける。壊した隊がそのまま残ると、同じ兵数で何度でも壊せてしまう）。今の兵数 ima が、出し直す兵数
-- （dashiNaoshiTaiHeisuOf）より多ければその差、多くなければ 0
function Heiki.taiHerasuOf(ima: number, moto: number, kaisu: number, params: Params?): number
	return math.max(ima - Heiki.dashiNaoshiTaiHeisuOf(moto, kaisu, params), 0)
end

-- 壊しに来る隊の今の様子から、兵器を出し直す時にその隊をどうするか（#267）
-- - Nashi: 将がいないか首領（出し直さない）
-- - Iru: 将が生きている（隊はまだ戦場にいる。出し直さず、出し直す兵数より多ければそこまで減らす。taiHerasuOf）
-- - Matsu: 将が倒れているが、待てば自分で戦場に戻る（欄 modoru。#366。帳簿の再起待ちで予備兵がある。Gundan.modoruMachiKa）。
--   残った兵を外さず、出し直さない（戻る口は帳簿の再起の 1 つだけにする。出し直しと再起が重なって将が 2 度戻らない）。
--   戻った後は Iru、もう戻らない撃破の後は下の Katazuke・Dasu
-- - Katazuke: 将が倒れて兵だけが残っている（残りを敗走で外す。外した回は出し直さない。同じ部隊 ID を、外した部隊の個体が
--   消える前に使い直さない。無限の追手 #212 と同じ決まり）
-- - Dasu: 将が倒れて軍団が退場している（同じ部隊 ID・同じ将で出し直す）
export type TaiYosu = {
	joninAru: boolean,
	shuryo: boolean,
	taoreta: boolean,
	butaiAru: boolean,
	taijo: boolean,
	-- 倒れた将が、待てば自分で戦場に戻るか（省くと戻らない。兵器の側は、戻る仕組み（再起の回数など）を知らない）
	modoru: boolean?,
}
export type TaiHandan = "Nashi" | "Iru" | "Matsu" | "Katazuke" | "Dasu"
function Heiki.taiHandanOf(yosu: TaiYosu): TaiHandan
	if not yosu.joninAru or yosu.shuryo then
		return "Nashi"
	end
	if not yosu.taoreta then
		return "Iru"
	end
	if yosu.modoru then
		return "Matsu"
	end
	if yosu.butaiAru or not yosu.taijo then
		return "Katazuke"
	end
	return "Dasu"
end

-- 壊しに来る部隊と守りに来る部隊が、今その兵器の場所へ向かうか。守っている間と、次に進めた時に出る間（まだ出ていないか、
-- 出し直しの秒が尽きていて、段の番で、手前の拠点が味方軍のもの）。出る 1 回前から向かわせるので、段の効果で出た隊が、
-- 兵器の出る前の判断で手前の拠点へ歩き出さない。ban・kyotenMikata・dekiru は susumu に渡すのと同じ値（dekiru は省くと出てよい）
function Heiki.mukauKa(state: State, ban: boolean, kyotenMikata: boolean, dekiru: boolean?): boolean
	if state.jotai == "Mamoru" then
		return true
	end
	if not ban or not kyotenMikata or dekiru == false then
		return false
	end
	return state.jotai == "Machi" or (state.jotai == "Kowasareta" and state.nokori <= 0)
end

-- まだ出ていない兵器（Machi）が待っているもの（窓口の DumpHeiki の machi。#346。兵器が出るまでの秒を読み分ける）。段の番を
-- 待っていれば Ban、手前の拠点が味方軍のものになるのを待っていれば Kyoten、欄 yagura の櫓が崩れるのを待っていれば Yagura
-- （この順に見る）。待っていない兵器（出ている・済んだ・次に進めた時に出る）は nil。守りに来る部隊は条件に無い
-- （susumu。兵器は部隊が着くのを待たない）。ban・kyotenMikata・dekiru は susumu に渡すのと同じ値
function Heiki.machiRiyuOf(state: State, ban: boolean, kyotenMikata: boolean, dekiru: boolean?): string?
	if state.jotai ~= "Machi" then
		return nil
	elseif not ban then
		return "Ban"
	elseif not kyotenMikata then
		return "Kyoten"
	elseif dekiru == false then
		return "Yagura"
	end
	return nil
end

-- 兵器が、手前の拠点が味方軍のものでないために出られずに待っているか（#300 の PM判断 2026-12-05 05:10）。段の番で、欄 yagura の
-- 櫓は崩れていて、まだ出ていない（Machi）か壊された後（Kowasareta。出し直しの秒の途中でも、拠点が戻らなければ出ない）。
-- 待っている間、段の目標の文と対象は、その拠点を取りに行く指示に替える（DankaiService。torikaeseTextOf）。
-- ban・kyotenMikata・dekiru は susumu に渡すのと同じ値（dekiru は省くと出てよい）
function Heiki.kyotenMachiKa(state: State, ban: boolean, kyotenMikata: boolean, dekiru: boolean?): boolean
	if not ban or kyotenMikata or dekiru == false then
		return false
	end
	return state.jotai == "Machi" or state.jotai == "Kowasareta"
end

-- 兵器が手前の拠点を待っている間の、段の目標の文（#300）。names は待たれている拠点の名前（表の順。同じ拠点は 1 回）、
-- ubawareta は、その全部がこの出撃で 1 度は味方軍のものだったか（取り返された拠点。まだ 1 度も落としていない拠点が
-- 混じれば false）。1 つ・2 つは名前を「・」で並べ、TORIKAESE_NARABERU を超えたら「拠点」とだけ書く。無ければ nil
Heiki.TORIKAESE_NARABERU = 2

-- 同じ文の符号（#420。文字の表 MojiHyoHud の Heiki.Torikaese.*・Heiki.Otose.*）。サーバーが目標の文の Attribute に書き、読む
-- 画面が Dankai.hyojiBunOf で今の言語の文に解く。names は拠点の名前の符号（Haichi.kyotenFugoOf）でも名前の文でもよい。
-- 英語は 2 つを and でつなぐので、1 つ・2 つ・まとめで行を分ける
function Heiki.torikaeseFugoOf(names: { string }, ubawareta: boolean): string?
	if #names == 0 then
		return nil
	end
	local atama = if ubawareta then "Heiki.Torikaese." else "Heiki.Otose."
	if #names > Heiki.TORIKAESE_NARABERU then
		return Moji.fugo(atama .. "Matome")
	elseif #names == 2 then
		return Moji.fugo(atama .. "Futatsu", { kyoten1 = names[1], kyoten2 = names[2] })
	end
	return Moji.fugo(atama .. "Hitotsu", { kyoten = names[1] })
end

-- 符号（torikaeseFugoOf）を今の言語で組んだ文
function Heiki.torikaeseTextOf(names: { string }, ubawareta: boolean): string?
	local fugo = Heiki.torikaeseFugoOf(names, ubawareta)
	return if fugo then Moji.toku(fugo) else nil
end

-- 戦線の攻める先の並び sensen（配置の部隊の欄。無ければ nil）を持つ部隊が、兵器 teigi の戦線の部隊か（並びに、兵器の手前の
-- 拠点がある）。兵器を持つ軍の部隊かどうかは呼ぶ側が見る
function Heiki.mamoruKa(teigi: Teigi, sensen: { string }?): boolean
	return sensen ~= nil and table.find(sensen, teigi.kyoten) ~= nil
end

-- 残り秒を画面に出す文（頭上の帯の 2 行目）。守っている間は「あと N 秒」、壊されて待つ間は「再設置まで N 秒」、
-- 働いた後は「作動」。ほかは空。文の符号（文字の表 MojiHyoHud の Heiki.Nokori.*。#420）で返す
function Heiki.nokoriFugoOf(state: State): string
	local byo = math.ceil(state.nokori)
	if state.jotai == "Mamoru" then
		return Moji.fugo("Heiki.Nokori.Mamoru", { seconds = byo })
	elseif state.jotai == "Kowasareta" then
		return Moji.fugo("Heiki.Nokori.Kowasareta", { seconds = byo })
	elseif state.jotai == "Hataraita" then
		return Moji.fugo("Heiki.Nokori.Hataraita")
	end
	return ""
end

-- 耐久の割合（0〜1。頭上の帯の長さ）
function Heiki.wariaiOf(state: State, params: Params?): number
	local p = params or Config.Heiki
	if p.MaxTaikyu <= 0 then
		return 0
	end
	return math.clamp(state.taikyu / p.MaxTaikyu, 0, 1)
end

-- 危機の合図の Attribute に書く文字列（連番と兵器 ID。同じ兵器の 2 回目も値が変わる）と、そこから読む兵器 ID
function Heiki.kikiTextOf(kaisu: number, id: string): string
	return `{kaisu}:{id}`
end

function Heiki.kikiIdOf(text: unknown): string?
	if type(text) ~= "string" then
		return nil
	end
	local id = string.match(text, "^%d+:(.+)$")
	return id
end

-- 表の誤りを日本語の文で返す。kyotenOf は stageId から引く拠点 ID の集合、monOf は門 ID の集合、danOf は段 ID の集合
-- （どれも無いステージは nil）
function Heiki.check(
	kyotenOf: (stageId: string) -> { [string]: boolean }?,
	monOf: (stageId: string) -> { [string]: boolean }?,
	danOf: (stageId: string) -> { [string]: boolean }?,
	params: Params?
): { string }
	local p = params or Config.Heiki
	local problems = {}
	local stageIds = {}
	for stageId in definitions do
		table.insert(stageIds, stageId)
	end
	table.sort(stageIds)
	for _, stageId in stageIds do
		local kyoten = kyotenOf(stageId)
		local mon = monOf(stageId) or {}
		local dan = danOf(stageId)
		if not kyoten or not dan then
			table.insert(problems, `{stageId} の配置か段階の目標が無い`)
			continue
		end
		local yaguraIds: { [string]: boolean } = {}
		for _, yagura in yaguraDefinitions[stageId] or {} do
			if yaguraIds[yagura.id] then
				table.insert(problems, `{stageId} の櫓 {yagura.id} が2つある`)
			end
			yaguraIds[yagura.id] = true
			if yagura.name == "" then
				table.insert(problems, `{stageId} の櫓 {yagura.id} の名前が無い`)
			end
		end
		local kuzusu: { [string]: boolean } = {}
		for _, teigi in definitions[stageId] do
			for _, hataraki in teigi.hataraki do
				if hataraki.shurui == "YaguraKuzusu" then
					for _, id in hataraki.yagura or {} do
						kuzusu[id] = true
					end
				end
			end
		end
		local ids: { [string]: boolean } = {}
		for _, teigi in definitions[stageId] do
			for _, id in teigi.yagura or {} do
				if not yaguraIds[id] then
					table.insert(problems, `{stageId} の兵器 {teigi.id} の櫓 {id} が櫓の表に無い`)
				elseif not kuzusu[id] then
					-- 崩す兵器が無い櫓を待つ兵器は、出られない
					table.insert(problems, `{stageId} の兵器 {teigi.id} の櫓 {id} を崩す兵器が無い`)
				end
			end
			if ids[teigi.id] then
				table.insert(problems, `{stageId} の兵器 {teigi.id} が2つある`)
			end
			ids[teigi.id] = true
			if teigi.name == "" then
				table.insert(problems, `{stageId} の兵器 {teigi.id} の名前が無い`)
			end
			if not dan[teigi.dan] then
				table.insert(problems, `{stageId} の兵器 {teigi.id} の段 {teigi.dan} が無い`)
			end
			if not kyoten[teigi.kyoten] then
				table.insert(problems, `{stageId} の兵器 {teigi.id} の拠点 {teigi.kyoten} が配置に無い`)
			end
			if teigi.kumi ~= nil and not Heiki.kumiAruKa(teigi.kumi, p) then
				table.insert(
					problems,
					`{stageId} の兵器 {teigi.id} の値の組 {teigi.kumi} が Config.Heiki.Kumi に無い`
				)
			end
			local utsu = teigi.utsu
			if utsu then
				-- 撃ち続ける欄（#345）。1 発目が出る前に守り切る・間隔が 0 の行は撃てない
				if utsu.kankaku <= 0 or utsu.hajime < 0 or utsu.hajime >= Heiki.paramsOf(teigi.kumi, p).MamoruByo then
					table.insert(
						problems,
						`{stageId} の兵器 {teigi.id} の撃つ間隔か 1 発目の秒が正しくない`
					)
				end
				if utsu.hankei <= 0 or utsu.kazu < 1 or utsu.chirashi < 0 then
					table.insert(
						problems,
						`{stageId} の兵器 {teigi.id} の着弾の半径・数・散らばりが正しくない`
					)
				end
				-- 届く距離（省いた時は Heiki 節の UtsuTodoku）が、寄せる時のいちばん近い距離より短い行は、寄せる所が無い
				if Heiki.todokuOf(utsu, p) < p.UtsuYoseMin then
					table.insert(problems, `{stageId} の兵器 {teigi.id} の届く距離が正しくない`)
				end
			end
			for _, hataraki in teigi.hataraki do
				if hataraki.shurui == "MonAkeru" then
					if not hataraki.mon or not mon[hataraki.mon] then
						table.insert(
							problems,
							`{stageId} の兵器 {teigi.id} の門 {tostring(hataraki.mon)} が配置に無い`
						)
					end
				elseif hataraki.shurui == "ShikiSageru" then
					if hataraki.gun ~= "Mikatagun" and hataraki.gun ~= "Tekigun" then
						table.insert(problems, `{stageId} の兵器 {teigi.id} の士気を下げる軍が無い`)
					end
					if Heiki.shikiSageOf(stageId, teigi.id, p) == nil then
						table.insert(
							problems,
							`{stageId} の兵器 {teigi.id} の士気の量が Config.Heiki.HatarakiShikiSage の {stageId} に無い`
						)
					end
				elseif hataraki.shurui == "YaguraKuzusu" then
					local list = hataraki.yagura or {}
					if #list == 0 then
						table.insert(problems, `{stageId} の兵器 {teigi.id} の崩す櫓が無い`)
					end
					for _, id in list do
						if not yaguraIds[id] then
							table.insert(
								problems,
								`{stageId} の兵器 {teigi.id} の崩す櫓 {id} が櫓の表に無い`
							)
						end
					end
				else
					table.insert(
						problems,
						`{stageId} の兵器 {teigi.id} の働き {tostring(hataraki.shurui)} は無い`
					)
				end
			end
		end
	end
	return problems
end

return Heiki
