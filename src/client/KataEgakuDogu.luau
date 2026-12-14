--!strict
-- 人物ごとの型の見た目の描き手（src/client/KataEgaku/<人物>.luau）の形と、描き手が使う道具の型（#294〜#298。伊賀3 の甲賀の
-- 敵将 5 人）。描き手は「種類（型の Enshutsu の Kind）→ Egakite」の表を返す ModuleScript で、KataEnshutsuController が
-- KataEgaku フォルダの中を読んで種類で引く（サービスにもコントローラーにも人物 ID の分岐を書かない）。
--
-- - 描き手は描くだけ。当たり判定・ダメージ・予兆の円には触らない。大きさは bamen.hankei（判定の半径。箱と直線は前へ届く長さ）
--   と bamen.kata の判定の形から決め、判定の外へ描かない。地面の線は細くして予兆を覆わない。飛ぶ物・弧・光は、周りを囲む
--   下忍の頭より上（足もと bamen.ashimoto から 3.6〜5.6）に出す
-- - 素材は、部品の色（Neon ほか）と、エンジンの組み込みの粒の絵（dogu.KEMURI・dogu.KIRAMEKI）。画像・メッシュは、わいへいが頼んだ
--   伊賀4 の乱舞（#549）の 音符と字の粒の絵（ArashiDogu）・大釘のメッシュ（KataMesh）だけ。ほかは足さない
-- - 部品は dogu.buhin で作る（当たりなし・止めた部品。workspace.KataEnshutsu の下）。一定の時間だけ動く見た目は dogu.tasu に
--   渡す（koshin は毎フレーム、kesu は終わりに 1 回）。型の間ずっと続く見た目は、hajime の中で bamen.jotai.koshin に毎回動かす
--   関数を入れ、片付けを bamen.jotai.kesu に足す（型をやめた・終えた時に呼ばれる）
-- - 締めの当たりは dogu.shime を呼ぶ（近くのプレイヤーのカメラの揺れと画面の色。動きを減らす設定は中で見る）
-- - 重さ（#317）: dogu.buhin で作った部品の数と、hajime・atari・bamen.jotai の koshin と kesu・dogu.tasu の koshin と kesu に
--   掛かった秒は、KataEnshutsuController が型ごとに数える（自分の画面の workspace.KataOmosa）。task.delay の中で作る部品と、
--   Instance.new で足す子（メッシュ・尾・粒・明かり）は部品の数に入らない（作った時の秒には入る）

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ActionState = require(ReplicatedStorage.Shared.ActionState)
local Config = require(ReplicatedStorage.Shared.Config)

export type Def = Config.KataEnshutsuDef

-- 一定の時間だけ動く見た目（hajime は os.clock() の時刻、nagasa は秒。koshin の t は hajime からの秒）
export type Koka = { hajime: number, nagasa: number, koshin: (t: number) -> (), kesu: () -> () }

-- 型を出している個体の見た目
export type Jotai = {
	at: number,
	kata: string,
	mae: number,
	-- 溜めの間の縮む輪を出した回数
	chijimu: number,
	-- 続いている見た目を毎回動かす関数（t は型を出し始めてからの秒）と、片付ける関数
	koshin: ((t: number, root: BasePart, ashimoto: number) -> ())?,
	kesu: { () -> () },
	-- 敵将の技を派手にする共通の層（#506。KataHadeKaki.hajime が返す。mae は前のフレームの秒）。描き手は触らない
	hade: ((t: number, mae: number, root: BasePart, ashimoto: number) -> ())?,
}

export type Dogu = {
	KEMURI: string,
	KIRAMEKI: string,
	iroOf: (rgb: { number }) -> Color3,
	-- 当たり判定を持たない、止めた光る部品（Neon）
	buhin: (size: Vector3, color: Color3, toumei: number) -> Part,
	-- ReplicatedStorage の KataMesh（#549）のメッシュの部品を 1 つ写す（まだ透明）。届いていない・作れていない時は nil
	utsusu: (name: string) -> BasePart?,
	kesuAll: (parts: { Instance }) -> (),
	-- 輪（弧）の部品を kazu 個作る
	waWoTsukuru: (kazu: number, color: Color3) -> { Part },
	-- 輪（弧）の部品を、中心と向き base の水平の円の上に並べる。半径 hankei、真ん中の向き naka（ラジアン）から開き hiraki、
	-- 太さ futosa（奥行き）と厚み atsusa（高さ）。hosoru なら両端を細らせる。miseru（0〜1）までの部品だけ見せる
	waWoOku: (
		parts: { Part },
		base: CFrame,
		hankei: number,
		naka: number,
		hiraki: number,
		futosa: number,
		atsusa: number,
		toumei: number,
		hosoru: boolean,
		miseru: number
	) -> (),
	-- 濃さ kosa（1 が濃い）と、いちばん濃いときの透明度 moto から、今の透明度
	toumeiOf: (moto: number, kosa: number) -> number,
	-- カメラから見て、地面の位置 ichi に立つ見た目（幅の半分 haba）が、この画面の操作キャラの手前に重なる度合い（0〜1。
	-- KataEnshutsu.temaeOf。#307）。大きい見た目の部品は、これに合わせて透かして、操作キャラの体と足元の予兆を隠さない
	temaeOf: (ichi: Vector3, haba: number) -> number,
	tasu: (koka: Koka) -> (),
	-- 締めの当たり。近くにいれば、カメラを揺らし（def.Yure）、画面の色を替え始める（def.Gamen）
	shime: (def: Def, chushin: Vector3, hankei: number) -> (),
	-- 地面に広がる輪（当たりの縁が判定の半径まで届く）。futosa は線の太さ、moto はいちばん濃いときの透明度
	hirogaruWa: (def: Def, base: CFrame, hankei: number, color: Color3, futosa: number, moto: number) -> (),
	-- 粒を 1 回だけ散らす（texture は KEMURI か KIRAMEKI。okisa は粒の大きさ、hayasa は散る速さ）
	chirasu: (ichi: Vector3, texture: string, color: Color3, kazu: number, okisa: number, hayasa: number) -> (),
}

-- 描き手に渡す場面。def は型の Enshutsu、kata は型の定義（判定の形を読む）、timeline は型の秒（Startup = 予備動作）、
-- ashimoto は足もとの高さ（Y）、hankei は判定の半径（箱と直線は前へ届く長さ）。
-- 秒の読み方（#426）: 型の秒（予備動作・判定の時刻・判定の間・後隙）は timeline から読む（ActionState.hits(timeline) と
-- timeline.Startup・Active・Recovery）。将の強さの組で型を速く出す個体では、サーバーの判定と同じ写しで縮んだ秒が入っている
-- （大技は予備動作だけ今の長さ）。kata の YobiDosa・Active・Recovery と判定の Delay・Interval は表の秒のままなので、時刻を
-- 決めるのに直に読まない（kata から読むのは判定の形・Yaw・Speed だけ）。見た目が持つ秒は def の Nobi・Nokori・GamenByo・
-- ShimeMachi から読む（同じ速さで縮めた写しが入っている）。飛ぶ物は判定の Shape の Speed で飛ばす（速さは変えない）
export type Bamen = {
	model: Model,
	root: BasePart,
	ashimoto: number,
	hankei: number,
	def: Def,
	kata: Config.KataDef,
	timeline: ActionState.Timeline,
	-- 判定の衝撃の輪（Nami）が外周まで広がる秒（型の速さを掛ける前の Active。Kata.namiByoOf。#451）。輪に合わせて走る飾りはこれで描く
	namiByo: number,
	jotai: Jotai,
}

export type Egakite = {
	-- 型を出し始めた時に 1 回（予兆の間の見た目・型の間ずっと続く見た目を作る）
	hajime: ((dogu: Dogu, bamen: Bamen) -> ())?,
	-- 判定の時刻ごとに 1 回。ban は何回目か（1 から）、kazu は全部の回数（ban == kazu が締め）
	atari: ((dogu: Dogu, bamen: Bamen, ban: number, kazu: number) -> ())?,
}

return {}
