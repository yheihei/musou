--!strict
-- 攻めている拠点の補充（B）と、守備のいない拠点の制圧の加速（C）の比較（#134 の PM判断 2026-10-21・本人の補充テンポFB）の
-- 判断と、補充のテンポの記録の数え方。値は Config.luau の HojuTempo 節（今の補充 A は Kyoten 節）にある。
-- 判断を使うのは KyotenService、記録の出来事と位置を渡すのは HojuTempoService。Roblox の API は使わない。
-- 時刻は呼ぶ側が渡す（os.clock）。記録の時刻は戦闘のフェーズを始めてからの秒
--
-- 比べる設定（B は既定で切。C は 2026-10-24 JST の PM判断で、守る者のいない拠点の即制圧を撤回した代わりに既定にした）
-- - A は今の補充（Kyoten 節）。その拠点所属の拠点兵の兵数が目標（ShubiMokuhyo）を下回ってから HojuMachi 秒で、目標までの不足分を
--   足す（2026-10-24 JST の PM判断。前は 2026-10-21 15:52 の「0 になってから最大 HojuHeisu 6 兵」。待ちの数え方は Kyoten.stepHoju）。
--   目標以上の間は足さない。範囲の中を通る・共闘するほかの部隊は数えない（2026-10-24 09:52 の PM判断。Kyoten.shubiFuriwake）
-- - B 攻めている拠点の補充: 範囲の中に攻める側がいる拠点だけ、所属の拠点兵が目標以上でも B の間隔ごとに、1回に B の兵数まで
--   足す（所属の拠点兵が守備の上限まで）。目標を下回ったときは A と同じく HojuMachi 秒で目標までの不足分を足す。
--   攻められていない拠点は A。間隔が替わった直後は、前の間隔で数えた分を今の間隔までにする（stepHoju）。
--   守備の上限・孤立・軍団の帳簿で出せる兵数は、呼ぶ側（KyotenService）が今までどおり決める
-- - C 守備のいない拠点の制圧の加速: 守備のいない減りが起きる間（データの守備の兵数が 0 で、攻める側が範囲の中にいる）のうち、
--   範囲の中に守る者（拠点の軍の倒れていない上忍・首領と、味方軍の拠点では生きている出撃したプレイヤー。mamoruOf。
--   プレイヤーは 2026-10-24 朝の PM判断で足した）がいない間だけ、1秒あたりの減りを C の値にする。いる間は A。
--   前の判断を持ち越さず、呼ぶ側が間隔ごとに今の守備と守る者で決め直すので、帰還・増援・補充で守備が戻れば次の間隔で止まる
-- - B と C は、それぞれ効かせる拠点（対象 Taisho）を持つ。Zenbu は本陣も含む全部の拠点、Kyoten は本陣を除く通常拠点だけで、
--   対象の外の拠点は A のまま。どちらも両軍の拠点に同じ決まりで効く
-- - B と C の組合せ（2026-10-21 09:50 の PM判断）: 本陣を除く通常拠点だけに B と C を両方効かせ、両軍の本陣は A のままにする
--   （kumiawaseSettei。対象は HojuTempo 節の KumiawaseTaisho）
--
-- 記録
-- - 下忍待ち: 出撃メンバーの近く（Kyori の内）で敵軍の下忍の個体が倒れ、ほかに攻撃できる下忍（Kyori の内の倒れていない
--   敵軍の下忍の個体）がいなくなったときに始め、次に攻撃できる下忍が近くに来たら終える（Setteki）。首領や上忍が近いだけの間と、
--   耐久が減るだけの間も待ちに数える。待ちを始めた拠点が制圧された（Seiatsu）・その範囲から出た（Taishutsu）・倒れた（Taoreta）・
--   決着した（Kessan）ときも終える。終えた理由ごとと、始めたときの場面の分類（BAMEN_JIKU）ごとに数える
-- - 時間: 位置を調べた間隔を、調べた時の様子に振り分ける。攻撃できる下忍がいれば交戦（Sento）、いなくて上忍か首領の個体が
--   Kyori の内にいれば上忍・首領（Jonin）、どちらもいなければ動く速さが IdouSokudo より速いと移動（Idou）、それ以下は手待ち（Machi）。
--   敵軍の拠点の範囲の中にいた間は、拠点ごとにも入ってから制圧までを分けて数え、制圧の記録に移す
-- - 近くの敵の数（Kyori の内の下忍の個体の数）の最大と平均、倒した下忍の数と1分あたりの数（敵軍の拠点の中でも分ける）
-- - 補充: 1回ごとの種類（A か B）・求めた兵数と足した兵数（帳簿の予備兵が無ければ 0）・補充の後の予備兵・場面。攻める側がいる
--   拠点に兵を足した補充は、その後に補充を受けた部隊の個体が初めて出るまでの秒（表示。#134 の PM判断 10/21 15:52 の内訳）と、
--   出た個体が出撃メンバーの近くに来るか、部隊が交戦するまでの秒（接敵）を数える。
--   部隊がいなくなった・拠点が制圧された・SettekiLimit 秒たった・決着したら、接敵なしで追うのをやめる
-- - 制圧: 制圧した秒と軍、前の制圧（無ければ戦闘の始め）からの耐久の減りの内訳、出撃メンバーごとの入ってから制圧までの時間
-- - 負荷の目安: 出ている下忍の個体の数（両軍・敵軍・味方軍）の最大と平均、出した個体の出し方ごとの数
-- - 本陣と通常拠点（区分 Kubun）を分けて、敵軍の拠点の範囲の中にいた時間と内訳・倒した数・共闘の秒（範囲の中に味方軍の部隊も
--   いた間）・出ている個体の数、下忍待ち、制圧、補充の種類ごとの数と接敵、出した敵軍の個体の出し方を数える
--   （本陣が A のままで、通常拠点だけ B と C になったかと、共闘で全体の枠を奪い合っていないかを読む）
-- - 拠点と拠点の軍ごとに、補充の種類ごとの数と、帳簿の予備兵の推移（最初の補充の前・最後の補充の後と、補充のほかに減った分）を
--   数える（予備兵の差分と、同じ兵を二重に使っていないかを読む）
-- - 決着した後は数えない。記録は呼ぶ側が次の出撃まで残す

local Config = require("./Config")
local Kyoten = require("./Kyoten")

export type Params = Config.HojuTempoSection

-- B と C を効かせる拠点（対象）。Zenbu は本陣も含む全部の拠点、Kyoten は本陣を除く通常拠点だけ
export type Taisho = Config.HojuTempoTaisho

-- 比べる設定。kogeki・interval・heisu・kogekiTaisho は B（攻めている拠点の補充）、kasoku・gensho・kasokuTaisho は
-- C（守備のいない拠点の制圧の加速）
export type Settei = {
	kogeki: boolean,
	interval: number,
	heisu: number,
	kogekiTaisho: Taisho,
	kasoku: boolean,
	gensho: number,
	kasokuTaisho: Taisho,
}

-- 補充の種類。A は今の補充、B は攻めている拠点の補充
export type HojuKind = "A" | "B"

-- 守備のいない減りの種類。A は今の減り（Kyoten 節の MushubiGensho）、C は守備のいない拠点の制圧の加速
export type MushubiKind = "A" | "C"

-- 拠点の区分。本陣（Honjin）か、本陣でない通常拠点（Kyoten）か
export type Kubun = "Honjin" | "Kyoten"

-- 区分ごとの、効く補充と守備のいない減りの種類
export type Tekiyo = { hoju: HojuKind, mushubi: MushubiKind }

-- 時間の振り分け。交戦（攻撃できる下忍がいる）・上忍と首領（下忍はいないが上忍か首領の個体が近い）・移動・手待ち
export type Jotai = "Sento" | "Jonin" | "Idou" | "Machi"

-- 下忍待ちを終えた理由。次の下忍へ攻撃できるようになった・待ちを始めた拠点が制圧された・その範囲から出た・倒れた・決着した
export type MachiOwari = "Setteki" | "Seiatsu" | "Taishutsu" | "Taoreta" | "Kessan"

-- 補充の接敵を追うのをやめた理由。接敵した・拠点が制圧された・部隊がいなくなった・SettekiLimit 秒たった・決着した
export type HojuOwari = "Setteki" | "Seiatsu" | "Kieta" | "Limit" | "Kessan"

-- 接敵の仕方。補充の後に出た個体が出撃メンバーの近くに来た（Kotai）か、補充を受けた部隊が交戦した（Kosen）
export type SettekiKind = "Kotai" | "Kosen"

-- 敵軍の拠点1つの場面（呼ぶ側が戦場から求める）
export type Bamen = {
	kyoten: string,
	honjin: boolean,
	-- 兵站線から切れている（孤立している）か。敵軍の拠点は孤立していても補充される（Kyoten.koritsuHojuTomeru）
	koritsu: boolean,
	-- 拠点の補充に使う軍団の予備兵（軍団の帳簿を使うステージだけ。使わなければ nil）
	yobihei: number?,
	-- 守備の兵数（データ）と、守備の部隊の出ている下忍の個体の数
	shubiHeisu: number,
	shubiKotai: number,
	-- 範囲の中に拠点の軍の相手の部隊（敵軍の拠点では味方軍の部隊）がいるか（共闘）
	mikata: boolean,
}

-- 秒数の集計（回数・合計・最大）
export type Toukei = { kaisu: number, goukei: number, max: number }

export type Machi = {
	name: string,
	-- 始めた秒と、終えるまでの秒数・終えた理由（終えるまで nil）
	at: number,
	byosu: number?,
	owari: MachiOwari?,
	-- 始めたときの場面（敵軍の拠点の外なら nil）
	bamen: Bamen?,
}

export type Jikan = { sento: number, jonin: number, idou: number, machi: number }

-- 範囲の中にいた間の、出ている下忍の個体の数（全体の枠の奪い合いの目安）。jikan は数えた秒、Sekibun は数 × 秒の合計
export type KotaiSekibun = {
	jikan: number,
	tekiMax: number,
	tekiSekibun: number,
	mikataMax: number,
	mikataSekibun: number,
}

-- 敵軍の拠点1つ（と、本陣か通常拠点かの区分1つ）の、出撃メンバー1人が範囲に入ってから制圧までの時間
export type KyotenJikan = {
	-- 初めて範囲に入った秒
	hairi: number,
	-- 範囲の中にいた秒と、その内訳
	naka: number,
	jikan: Jikan,
	-- 範囲の中で倒した下忍の数
	gekiha: number,
	-- 範囲の中に拠点の軍の相手の部隊（味方軍の部隊）もいた秒（共闘）
	kyoto: number,
	-- 範囲の中にいた間の、出ている下忍の個体の数
	kotai: KotaiSekibun,
}

-- 出撃メンバー1人の記録
export type Member = {
	-- 倒れずに戦闘のフェーズにいた秒と、敵軍の拠点の範囲の中にいた秒と、時間の内訳
	zentai: number,
	naka: number,
	jikan: Jikan,
	-- 近くの敵の数の最大と、数 × 秒の合計（全体と、敵軍の拠点の範囲の中）
	kinrinMax: number,
	kinrinSekibun: number,
	kinrinNakaMax: number,
	kinrinNakaSekibun: number,
	-- 倒した敵軍の下忍の個体の数と、そのうち敵軍の拠点の範囲の中で倒した数
	gekiha: number,
	gekihaNaka: number,
	-- 今の下忍待ち（無ければ nil）
	machi: Machi?,
	-- 下忍待ちの集計。終えた理由ごとと、始めた場面の軸・分類・終えた理由ごと
	machiOwari: { [string]: Toukei },
	machiBamen: { [string]: { [string]: { [string]: Toukei } } },
	-- 拠点 ID から引く、まだ制圧していない敵軍の拠点の範囲の中にいた時間
	kyoten: { [string]: KyotenJikan },
	-- 区分（Honjin・Kyoten）から引く、敵軍の拠点の範囲の中にいた時間（制圧しても消さずに足していく）
	kubun: { [string]: KyotenJikan },
}

-- 出撃メンバー1人の、位置を調べた時の様子
export type Sample = {
	name: string,
	-- 倒れていないか（倒れていれば時間を数えず、下忍待ちを打ち切る）
	alive: boolean,
	-- Kyori の内の、倒れていない敵軍の下忍の個体の数
	kinrin: number,
	-- Kyori の内に、倒れていない敵軍の上忍か首領の個体がいるか
	jonin: boolean,
	-- 前に調べた時からの水平の速さ（スタッド/秒）
	speed: number,
	-- 中にいる敵軍の拠点の場面。敵軍の拠点の範囲の外なら nil
	bamen: Bamen?,
}

-- 倒れた下忍の近く（倒れた位置から Kyori の内）にいた、倒れていない出撃メンバー。kinrin はほかに攻撃できる下忍の数、
-- bamen は中にいる敵軍の拠点の場面
export type Kinrin = { name: string, kinrin: number, bamen: Bamen? }

-- 補充1回の中身（呼ぶ側が補充の知らせから作る）
export type HojuSpec = {
	kyoten: string,
	-- 拠点の軍
	gun: string,
	honjin: boolean,
	-- 補充を受けた部隊（作ったときは作った部隊）
	butai: string,
	kind: HojuKind,
	-- 求めた兵数（守備の上限と1回の上限まで）と、足した兵数（帳簿の予備兵が無ければ 0）
	want: number,
	amount: number,
	-- 守備の部隊を作ったか
	created: boolean,
	-- 範囲の中の攻める側の数
	kogeki: number,
	-- 補充の前の守備の兵数（データ）、補充を受けた部隊の兵数、その部隊の出ている個体の数
	shubiMae: number,
	butaiMae: number,
	kotaiMae: number,
	-- 補充の後の、補充に使った軍団の予備兵（帳簿を使うステージだけ）
	yobihei: number?,
	-- 範囲の中に拠点の軍の相手の部隊がいるか
	mikata: boolean,
	-- 守備の兵数が目標を下回ってから補充するまでの秒（目標を下回って足したときだけ。B の間隔で足したときは nil）
	machi: number?,
}

export type Hoju = {
	spec: HojuSpec,
	-- 補充した秒と時刻（os.clock。接敵の秒を求める）
	at: number,
	clock: number,
	-- 接敵を追うか（攻める側がいる拠点に兵を足した補充だけ）
	ou: boolean,
	-- 補充から、補充を受けた部隊の個体が初めて出るまでの秒と、その個体の出し方（Near・Wide・Karamachi）。補充の前に
	-- その部隊の個体が出ていなかった補充だけ数える（接敵とは別に追い、部隊の交戦の接敵で終えない）
	hyoji: number?,
	hyojiKind: string?,
	-- 補充から接敵までの秒と仕方、接敵した個体の出し方（Near・Wide・Karamachi）
	setteki: number?,
	settekiKind: SettekiKind?,
	shutsugen: string?,
	-- 追うのをやめた理由（追っている間と、追わない補充は nil）
	owari: HojuOwari?,
}

-- 補充の種類ごとの集計
export type HojuToukei = {
	kaisu: number,
	-- 足した兵数の合計
	heisu: number,
	-- 求めたのに足せなかった（帳簿の予備兵が 0）回数
	fuka: number,
	-- 攻める側がいる拠点の補充の回数と、足した兵数の合計
	kogekiKaisu: number,
	kogekiHeisu: number,
	-- 範囲の中に拠点の軍の相手の部隊がいた（敵軍の拠点では味方軍の部隊と共闘していた）補充の回数と、足した兵数の合計
	kyotoKaisu: number,
	kyotoHeisu: number,
	-- 守備の兵数が目標を下回ってから補充するまでの秒（目標を下回って足した補充だけ）
	machi: Toukei,
	-- 補充から、補充を受けた部隊の個体が初めて出るまでの秒
	hyoji: Toukei,
	-- 補充から接敵までの秒（全部と、個体が近くに来た接敵だけ）
	setteki: Toukei,
	settekiKotai: Toukei,
	-- 個体が近くに来た接敵の、個体の出し方ごとの数
	shutsugen: { [string]: number },
	-- 接敵なしで追うのをやめた回数（理由ごと）
	settekiNashi: { [string]: number },
}

-- 拠点1つ・拠点の軍1つの、補充の数と帳簿の予備兵の推移
export type HojuKyoten = {
	honjin: boolean,
	-- 補充の種類ごとの回数と、足した兵数の合計
	kaisu: { [string]: number },
	heisu: { [string]: number },
	-- 帳簿の予備兵の、最初の補充の前と最後の補充の後（帳簿を使わないステージは nil）
	yobiheiMae: number?,
	yobiheiAto: number?,
	-- 予備兵が分かる補充で足した兵数の合計（補充のほかに減っていなければ yobiheiMae − yobiheiAto と同じ）
	yobiheiHeisu: number,
	-- 前の補充の後の予備兵から、この補充で足した兵数を引いた数と、この補充の後の予備兵が食い違った回数と、その差の合計
	-- （正なら補充のほかに予備兵が減った。同じ軍団の再編・再起でも減る。負なら増えた）
	zure: number,
	zureHeisu: number,
}

-- 出撃メンバーの近く（Kyori の内）にいる下忍の個体。butai は属する部隊、at は出した時刻（os.clock。分からなければ nil）、
-- kind は出し方（Near・Wide・Karamachi）
export type NearKotai = { butai: string, at: number?, kind: string? }

-- 拠点の制圧1回の記録
export type Seiatsu = {
	kyoten: string,
	honjin: boolean,
	at: number,
	-- 制圧した軍
	gun: string,
	-- 前の制圧（無ければ戦闘の始め）からの、理由ごとの耐久の減り
	gensho: { [string]: number },
	-- 出撃メンバーごとの、入ってから制圧までの時間（範囲に入らなかった人は無い）
	members: { [string]: KyotenJikan },
	-- 制圧の直前の場面（呼ぶ側が渡さなければ nil）
	bamen: Bamen?,
}

-- 出ている下忍の個体の数（負荷の目安）
export type FukaSample = { kotai: number, teki: number, mikata: number }

export type Fuka = {
	jikan: number,
	kotaiMax: number,
	kotaiSekibun: number,
	tekiMax: number,
	tekiSekibun: number,
	mikataMax: number,
	mikataSekibun: number,
	-- 出した個体の数（出し方ごと）
	shutsugen: { [string]: number },
	-- 出した敵軍の個体の数（部隊がいた所の区分 Honjin・Kyoten・Soto と、出し方ごと）
	shutsugenKubun: { [string]: { [string]: number } },
}

export type Kiroku = {
	-- 戦闘のフェーズを始めた時刻（os.clock）
	startedAt: number,
	-- 決着した秒（決着していなければ nil）
	kessanAt: number?,
	-- 名前から引く出撃メンバーの記録
	members: { [string]: Member },
	-- 終えた下忍待ち（新しいものを後ろに、ListMax 件まで）と、終えた数の合計
	machiList: { Machi },
	machiKaisu: number,
	-- 補充（新しいものを後ろに、ListMax 件まで）と、補充の数の合計
	hojuList: { Hoju },
	hojuKaisu: number,
	-- 接敵を追っている補充
	ouHoju: { Hoju },
	-- 表示を追っている補充（補充を受けた部隊の個体が初めて出るまで）
	hyojiHoju: { Hoju },
	-- 補充の種類から引く集計
	hojuToukei: { [string]: HojuToukei },
	-- 区分（Honjin・Kyoten）と補充の種類から引く集計
	hojuKubun: { [string]: { [string]: HojuToukei } },
	-- 拠点 ID と拠点の軍から引く、補充の数と予備兵の推移
	hojuKyoten: { [string]: { [string]: HojuKyoten } },
	-- 制圧（起きた順）
	seiatsu: { Seiatsu },
	-- 拠点 ID から引く、前の制圧の時の理由ごとの耐久の減りの合計（制圧ごとの内訳を求める）
	genshoMae: { [string]: { [string]: number } },
	fuka: Fuka,
}

local HojuTempo = {}

-- 場面の分け方の軸。軸ごとの分類は bamenKeyOf
-- - kyoten: Honjin（本陣）・Kyoten（通常拠点）・Soto（敵軍の拠点の範囲の外）
-- - heitan: Renketsu（兵站線につながる）・Koritsu（孤立）
-- - yobihei: Mugen（帳簿を使わない）・Ari（補充に使う予備兵がある）・Tsukita（尽きた）
-- - kotai: Shutsugen（守備の個体が出ている）・Machi（守備の兵数はあるが個体が出ていない。出現待ち）・Nashi（守備の兵数が 0）
-- - kyoto: Kyoto（味方軍の部隊と共闘）・Tandoku（味方軍の部隊がいない）
HojuTempo.BAMEN_JIKU = { "kyoten", "heitan", "yobihei", "kotai", "kyoto" }
HojuTempo.MACHI_OWARI = { "Setteki", "Seiatsu", "Taishutsu", "Taoreta", "Kessan" } :: { MachiOwari }
HojuTempo.HOJU_KIND = { "A", "B" } :: { HojuKind }
HojuTempo.TAISHO = { "Zenbu", "Kyoten" } :: { Taisho }
HojuTempo.KUBUN = { "Honjin", "Kyoten" } :: { Kubun }

-- 同じ攻撃でまとめて倒れたとみなす秒。下忍待ちを始めてからこの秒の内に近くで倒れた下忍は、待ちを終える下忍に数えない
local RENZOKU = 0.1

-- 窓口で受け付ける対象の書き方
local TAISHO_OF: { [string]: Taisho } = {
	Zenbu = "Zenbu",
	zenbu = "Zenbu",
	Kyoten = "Kyoten",
	kyoten = "Kyoten",
}

local function paramsOf(params: Params?): Params
	return params or Config.HojuTempo
end

-- Config.luau の HojuTempo 節の既定の設定
function HojuTempo.defaultSettei(params: Params?): Settei
	local p = paramsOf(params)
	return {
		kogeki = p.Kogeki.Enabled,
		interval = p.Kogeki.Interval,
		heisu = p.Kogeki.Heisu,
		kogekiTaisho = p.Kogeki.Taisho,
		kasoku = p.Mushubi.Enabled,
		gensho = p.Mushubi.Gensho,
		kasokuTaisho = p.Mushubi.Taisho,
	}
end

-- B と C の組合せの設定。B と C を両方使い、どちらも KumiawaseTaisho の拠点（既定は本陣を除く通常拠点だけ）に効かせる。
-- 間隔・兵数・毎秒の減りは Kogeki と Mushubi の値
function HojuTempo.kumiawaseSettei(params: Params?): Settei
	local p = paramsOf(params)
	return {
		kogeki = true,
		interval = p.Kogeki.Interval,
		heisu = p.Kogeki.Heisu,
		kogekiTaisho = p.KumiawaseTaisho,
		kasoku = true,
		gensho = p.Mushubi.Gensho,
		kasokuTaisho = p.KumiawaseTaisho,
	}
end

-- 窓口で渡された対象（Zenbu・Kyoten。頭が小文字でもよい）。どちらでもなければ nil
function HojuTempo.taishoOf(value: unknown): Taisho?
	if type(value) ~= "string" then
		return nil
	end
	return TAISHO_OF[value]
end

-- 対象 taisho が、本陣か（honjin）通常拠点の拠点に効くか
function HojuTempo.kikuOf(taisho: Taisho, honjin: boolean): boolean
	return taisho == "Zenbu" or not honjin
end

-- 設定 settei で、本陣か（honjin）通常拠点の拠点に B が効くか
function HojuTempo.kogekiKikuOf(settei: Settei?, honjin: boolean): boolean
	return settei ~= nil and settei.kogeki and HojuTempo.kikuOf(settei.kogekiTaisho, honjin)
end

-- 設定 settei で、本陣か（honjin）通常拠点の拠点に C が効くか
function HojuTempo.kasokuKikuOf(settei: Settei?, honjin: boolean): boolean
	return settei ~= nil and settei.kasoku and HojuTempo.kikuOf(settei.kasokuTaisho, honjin)
end

-- 拠点の区分
function HojuTempo.kubunOf(honjin: boolean): Kubun
	return if honjin then "Honjin" else "Kyoten"
end

-- 設定 settei で、区分ごとに効く補充（攻められている間）と守備のいない減り（守る者がいない間）の種類
function HojuTempo.tekiyoOf(settei: Settei?): { [string]: Tekiyo }
	local result: { [string]: Tekiyo } = {}
	for _, kubun in HojuTempo.KUBUN do
		local honjin = kubun == "Honjin"
		result[kubun] = {
			hoju = if HojuTempo.kogekiKikuOf(settei, honjin) then "B" else "A",
			mushubi = if HojuTempo.kasokuKikuOf(settei, honjin) then "C" else "A",
		}
	end
	return result
end

-- 拠点を補充する間隔（秒）と、1回に足す兵数の上限と、補充の種類。kogeki は範囲の中に攻める側がいるか、honjin は本陣か。
-- B を使う設定で、その拠点が B の対象で、攻められていれば B（間隔ごとに B の兵数まで）。それ以外は A で、間隔の代わりに守備が
-- 目標を下回ってから補充するまでの秒と、兵数の代わりに守備の目標（Kyoten 節の HojuMachi・ShubiMokuhyo。目標までの不足分を足す。
-- 待ちの数え方は Kyoten.stepHoju）
function HojuTempo.hojuOf(
	kogeki: boolean,
	honjin: boolean,
	settei: Settei?,
	kyotenParams: Kyoten.Params?
): (number, number, HojuKind)
	local p = kyotenParams or Config.Kyoten
	if settei and kogeki and HojuTempo.kogekiKikuOf(settei, honjin) then
		return settei.interval, settei.heisu, "B"
	end
	return p.HojuMachi, Kyoten.shubiMokuhyo(honjin, p), "A"
end

-- B の補充の間隔を dt 秒進める（A は守備が目標を下回ってからの待ちで、Kyoten.stepHoju で数える）。elapsed は前に補充してからの秒、
-- interval は今の間隔（hojuOf）、kawatta は補充の種類が前の間隔から替わったか。替わったら、前の間隔で数えた分を今の間隔までにする
-- （攻められて短い間隔に替わった直後に続けて補充しない）。補充するかと、次の elapsed を返す（補充したら間隔の分を引く）
function HojuTempo.stepHoju(elapsed: number, dt: number, interval: number, kawatta: boolean): (boolean, number)
	local nextElapsed = math.max(elapsed, 0) + math.max(dt, 0)
	if kawatta then
		nextElapsed = math.min(nextElapsed, interval)
	end
	if nextElapsed >= interval then
		return true, nextElapsed - interval
	end
	return false, nextElapsed
end

-- 拠点1つの補充の待ちを dt 秒進める（KyotenService が TickInterval ごとに呼ぶ）。machi は所属の拠点兵の兵数が目標を下回ってからの
-- 秒、elapsed は B で前に補充してからの秒、shozokuHeisu はその拠点所属の拠点兵の今の兵数（データ。Kyoten.shubiFuriwake の shozoku。
-- 範囲の中のほかの部隊は数えない。2026-10-24 09:52 の PM判断）、honjin は本陣か（目標を引く）、kind は今の補充の
-- 種類、interval は B の間隔、kawatta は補充の種類が前の間隔から替わったか。所属の拠点兵が目標を下回れば A も B も HojuMachi 秒で
-- 補充する（Kyoten.stepHoju。目標までの不足分）。B は目標以上でも B の間隔ごとに補充し、目標を下回って補充したら B の間隔は
-- そこから数え直す（続けて補充しない）。
-- 補充するか・次の machi・次の elapsed・守備が目標を下回ってから補充するまでの秒（目標を下回って補充するときだけ。呼ぶ側は、
-- この秒があれば目標までの不足分、無ければ B の兵数を足す）を返す
function HojuTempo.stepTick(
	machi: number,
	elapsed: number,
	dt: number,
	shozokuHeisu: number,
	honjin: boolean,
	kind: HojuKind,
	interval: number,
	kawatta: boolean,
	kyotenParams: Kyoten.Params?
): (boolean, number, number, number?)
	local kesson, nextMachi = Kyoten.stepHoju(machi, dt, shozokuHeisu, honjin, kyotenParams)
	local machiByo = if kesson then math.max(machi, 0) + math.max(dt, 0) else nil
	if kind ~= "B" then
		return kesson, nextMachi, 0, machiByo
	end
	local kankaku, nextElapsed = HojuTempo.stepHoju(elapsed, dt, interval, kawatta)
	if kesson then
		return true, nextMachi, 0, machiByo
	end
	return kankaku, nextMachi, nextElapsed, nil
end

-- 守備のいない拠点を守る者の数（C を止めて A にする者。#134 の PM判断 2026-10-24 朝「無守備判定の『守る者』には、範囲内の
-- 生存している所属側プレイヤーも含める」）。joninNaka は範囲の中の拠点の軍の倒れていない上忍・首領の数、memberNaka は範囲の中の
-- 生きている出撃メンバーの数、playerGun は拠点がプレイヤーの軍（味方軍）の拠点か。敵軍の拠点のプレイヤーは攻める側なので
-- 数えない。守る者がいても A の減りは続く（存在だけで拠点を無敵にしない）
function HojuTempo.mamoruOf(joninNaka: number, memberNaka: number, playerGun: boolean): number
	return math.max(joninNaka, 0) + (if playerGun then math.max(memberNaka, 0) else 0)
end

-- 守備のいない拠点で dt 秒のあいだに減る耐久と、C で加速したか。shubiHeisu はデータの守備の兵数、kogeki は範囲の中の
-- 攻める側の数、mamoru は範囲の中の守る者の数（mamoruOf）、honjin は本陣か。守備のいない減りが起きない
-- （守備がいるか、攻める側がいない）なら 0。C を使う設定でも、C の対象でない拠点と、守る者がいる間は A の減り
-- （Kyoten.mushubiDamage）。前の判断を持ち越さないので、守備が戻った間隔から減らない
function HojuTempo.mushubiDamage(
	shubiHeisu: number,
	kogeki: number,
	mamoru: number,
	honjin: boolean,
	dt: number,
	settei: Settei?,
	kyotenParams: Kyoten.Params?
): (number, boolean)
	local base = Kyoten.mushubiDamage(shubiHeisu, kogeki, dt, kyotenParams)
	if base <= 0 then
		return 0, false
	end
	if settei and mamoru <= 0 and HojuTempo.kasokuKikuOf(settei, honjin) then
		return math.max(settei.gensho, 0) * math.max(dt, 0), true
	end
	return base, false
end

-- 場面の軸ごとの分類（BAMEN_JIKU）。敵軍の拠点の範囲の外（nil）は kyoten の軸だけ Soto
function HojuTempo.bamenKeyOf(bamen: Bamen?): { [string]: string }
	if not bamen then
		return { kyoten = "Soto" }
	end
	local yobihei = bamen.yobihei
	return {
		kyoten = HojuTempo.kubunOf(bamen.honjin),
		heitan = if bamen.koritsu then "Koritsu" else "Renketsu",
		yobihei = if yobihei == nil then "Mugen" elseif yobihei > 0 then "Ari" else "Tsukita",
		kotai = if bamen.shubiKotai > 0 then "Shutsugen" elseif bamen.shubiHeisu > 0 then "Machi" else "Nashi",
		kyoto = if bamen.mikata then "Kyoto" else "Tandoku",
	}
end

-- 攻撃できる下忍の数 kinrin・上忍か首領の個体が近いか jonin・動く速さ speed から、時間の振り分け
function HojuTempo.jotaiOf(kinrin: number, jonin: boolean, speed: number, params: Params?): Jotai
	if kinrin > 0 then
		return "Sento"
	elseif jonin then
		return "Jonin"
	elseif speed > paramsOf(params).IdouSokudo then
		return "Idou"
	end
	return "Machi"
end

local function newToukei(): Toukei
	return { kaisu = 0, goukei = 0, max = 0 }
end

local function addToukei(toukei: Toukei, value: number)
	toukei.kaisu += 1
	toukei.goukei += value
	toukei.max = math.max(toukei.max, value)
end

-- 集計 from を into に足す
local function mergeToukei(into: Toukei, from: Toukei)
	into.kaisu += from.kaisu
	into.goukei += from.goukei
	into.max = math.max(into.max, from.max)
end

local function newJikan(): Jikan
	return { sento = 0, jonin = 0, idou = 0, machi = 0 }
end

local function addJikan(jikan: Jikan, jotai: Jotai, duration: number)
	if jotai == "Sento" then
		jikan.sento += duration
	elseif jotai == "Jonin" then
		jikan.jonin += duration
	elseif jotai == "Idou" then
		jikan.idou += duration
	else
		jikan.machi += duration
	end
end

local function mergeJikan(into: Jikan, from: Jikan)
	into.sento += from.sento
	into.jonin += from.jonin
	into.idou += from.idou
	into.machi += from.machi
end

local function newKyotenJikan(hairi: number): KyotenJikan
	return {
		hairi = hairi,
		naka = 0,
		jikan = newJikan(),
		gekiha = 0,
		kyoto = 0,
		kotai = { jikan = 0, tekiMax = 0, tekiSekibun = 0, mikataMax = 0, mikataSekibun = 0 },
	}
end

-- 範囲の中にいた時間 from を into に足す（初めて入った秒は早いほう）
local function mergeKyotenJikan(into: KyotenJikan, from: KyotenJikan)
	into.hairi = math.min(into.hairi, from.hairi)
	into.naka += from.naka
	mergeJikan(into.jikan, from.jikan)
	into.gekiha += from.gekiha
	into.kyoto += from.kyoto
	local kotai, other = into.kotai, from.kotai
	kotai.jikan += other.jikan
	kotai.tekiMax = math.max(kotai.tekiMax, other.tekiMax)
	kotai.tekiSekibun += other.tekiSekibun
	kotai.mikataMax = math.max(kotai.mikataMax, other.mikataMax)
	kotai.mikataSekibun += other.mikataSekibun
end

-- 範囲の中にいた duration 秒を足す。kyoto は範囲の中に味方軍の部隊もいたか、fuka は出ている個体の数
local function addNaka(record: KyotenJikan, jotai: Jotai, duration: number, kyoto: boolean, fuka: FukaSample?)
	record.naka += duration
	addJikan(record.jikan, jotai, duration)
	if kyoto then
		record.kyoto += duration
	end
	if fuka then
		local kotai = record.kotai
		kotai.jikan += duration
		kotai.tekiMax = math.max(kotai.tekiMax, fuka.teki)
		kotai.tekiSekibun += fuka.teki * duration
		kotai.mikataMax = math.max(kotai.mikataMax, fuka.mikata)
		kotai.mikataSekibun += fuka.mikata * duration
	end
end

local function newHojuToukei(): HojuToukei
	return {
		kaisu = 0,
		heisu = 0,
		fuka = 0,
		kogekiKaisu = 0,
		kogekiHeisu = 0,
		kyotoKaisu = 0,
		kyotoHeisu = 0,
		machi = newToukei(),
		hyoji = newToukei(),
		setteki = newToukei(),
		settekiKotai = newToukei(),
		shutsugen = {},
		settekiNashi = {},
	}
end

local function newHojuKubun(): { [string]: HojuToukei }
	return { A = newHojuToukei(), B = newHojuToukei() }
end

-- 戦闘のフェーズを始めた時刻 startedAt の記録を作る
function HojuTempo.new(startedAt: number): Kiroku
	return {
		startedAt = startedAt,
		kessanAt = nil,
		members = {},
		machiList = {},
		machiKaisu = 0,
		hojuList = {},
		hojuKaisu = 0,
		ouHoju = {},
		hyojiHoju = {},
		hojuToukei = newHojuKubun(),
		hojuKubun = { Honjin = newHojuKubun(), Kyoten = newHojuKubun() },
		hojuKyoten = {},
		seiatsu = {},
		genshoMae = {},
		fuka = {
			jikan = 0,
			kotaiMax = 0,
			kotaiSekibun = 0,
			tekiMax = 0,
			tekiSekibun = 0,
			mikataMax = 0,
			mikataSekibun = 0,
			shutsugen = {},
			shutsugenKubun = {},
		},
	}
end

local function elapsedOf(kiroku: Kiroku, now: number): number
	return math.max(now - kiroku.startedAt, 0)
end

local function memberOf(kiroku: Kiroku, name: string): Member
	local found = kiroku.members[name]
	if found then
		return found
	end
	local created: Member = {
		zentai = 0,
		naka = 0,
		jikan = newJikan(),
		kinrinMax = 0,
		kinrinSekibun = 0,
		kinrinNakaMax = 0,
		kinrinNakaSekibun = 0,
		gekiha = 0,
		gekihaNaka = 0,
		machi = nil,
		machiOwari = {},
		machiBamen = {},
		kyoten = {},
		kubun = {},
	}
	kiroku.members[name] = created
	return created
end

-- 表 map の key の、範囲の中にいた時間。無ければ、t に入ったものとして作る
local function nakaJikanIn(map: { [string]: KyotenJikan }, key: string, t: number): KyotenJikan
	local found = map[key]
	if found then
		return found
	end
	local created = newKyotenJikan(t)
	map[key] = created
	return created
end

-- 一覧の後ろに足し、max 件より多ければ古いものから外す
local function pushList<T>(list: { T }, item: T, max: number)
	table.insert(list, item)
	while #list > math.max(max, 0) do
		table.remove(list, 1)
	end
end

local function toukeiIn(map: { [string]: Toukei }, key: string): Toukei
	local found = map[key]
	if found then
		return found
	end
	local created = newToukei()
	map[key] = created
	return created
end

local function hojuToukeiIn(map: { [string]: HojuToukei }, key: string): HojuToukei
	local found = map[key]
	if found then
		return found
	end
	local created = newHojuToukei()
	map[key] = created
	return created
end

-- 補充 spec の拠点の区分の、補充の種類ごとの集計
local function hojuKubunOf(kiroku: Kiroku, spec: HojuSpec): HojuToukei
	local kubun = HojuTempo.kubunOf(spec.honjin)
	local byKind = kiroku.hojuKubun[kubun]
	if not byKind then
		byKind = newHojuKubun()
		kiroku.hojuKubun[kubun] = byKind
	end
	return hojuToukeiIn(byKind, spec.kind)
end

-- 補充 spec の拠点と拠点の軍の、補充の数と予備兵の推移
local function hojuKyotenOf(kiroku: Kiroku, spec: HojuSpec): HojuKyoten
	local byGun = kiroku.hojuKyoten[spec.kyoten]
	if not byGun then
		byGun = {}
		kiroku.hojuKyoten[spec.kyoten] = byGun
	end
	local found = byGun[spec.gun]
	if found then
		return found
	end
	local created: HojuKyoten = {
		honjin = spec.honjin,
		kaisu = {},
		heisu = {},
		yobiheiMae = nil,
		yobiheiAto = nil,
		yobiheiHeisu = 0,
		zure = 0,
		zureHeisu = 0,
	}
	byGun[spec.gun] = created
	return created
end

-- 今の下忍待ちを t で終える。終えた理由ごとと、始めた場面の分類ごとの集計に足し、一覧に残す
local function closeMachi(kiroku: Kiroku, member: Member, t: number, owari: MachiOwari, params: Params?)
	local machi = member.machi
	if not machi then
		return
	end
	member.machi = nil
	local byosu = math.max(t - machi.at, 0)
	machi.byosu = byosu
	machi.owari = owari
	addToukei(toukeiIn(member.machiOwari, owari), byosu)
	for jiku, bunrui in HojuTempo.bamenKeyOf(machi.bamen) do
		local byJiku = member.machiBamen[jiku]
		if not byJiku then
			byJiku = {}
			member.machiBamen[jiku] = byJiku
		end
		local byBunrui = byJiku[bunrui]
		if not byBunrui then
			byBunrui = {}
			byJiku[bunrui] = byBunrui
		end
		addToukei(toukeiIn(byBunrui, owari), byosu)
	end
	kiroku.machiKaisu += 1
	pushList(kiroku.machiList, machi, paramsOf(params).ListMax)
end

-- 位置を調べた。dt は前に調べた時からの秒、samples は出撃メンバーの様子、fuka は出ている下忍の個体の数。
-- 時間と近くの敵の数を振り分け、次の下忍へ攻撃できるようになった・待ちを始めた拠点の範囲から出た・倒れた人の下忍待ちを終える
function HojuTempo.sample(
	kiroku: Kiroku,
	now: number,
	dt: number,
	samples: { Sample },
	fuka: FukaSample?,
	params: Params?
)
	if kiroku.kessanAt then
		return
	end
	local p = paramsOf(params)
	local duration = math.max(dt, 0)
	local t = elapsedOf(kiroku, now)
	for _, sample in samples do
		local member = memberOf(kiroku, sample.name)
		local machi = member.machi
		if not sample.alive then
			if machi then
				closeMachi(kiroku, member, t, "Taoreta", p)
			end
			continue
		end
		local bamen = sample.bamen
		if machi then
			local machiBamen = machi.bamen
			if sample.kinrin > 0 then
				closeMachi(kiroku, member, t, "Setteki", p)
			elseif machiBamen and (not bamen or bamen.kyoten ~= machiBamen.kyoten) then
				closeMachi(kiroku, member, t, "Taishutsu", p)
			end
		end
		local jotai = HojuTempo.jotaiOf(sample.kinrin, sample.jonin, sample.speed, p)
		member.zentai += duration
		addJikan(member.jikan, jotai, duration)
		member.kinrinMax = math.max(member.kinrinMax, sample.kinrin)
		member.kinrinSekibun += sample.kinrin * duration
		if bamen then
			member.naka += duration
			member.kinrinNakaMax = math.max(member.kinrinNakaMax, sample.kinrin)
			member.kinrinNakaSekibun += sample.kinrin * duration
			addNaka(nakaJikanIn(member.kyoten, bamen.kyoten, t), jotai, duration, bamen.mikata, fuka)
			addNaka(nakaJikanIn(member.kubun, HojuTempo.kubunOf(bamen.honjin), t), jotai, duration, bamen.mikata, fuka)
		end
	end
	if fuka then
		local record = kiroku.fuka
		record.jikan += duration
		record.kotaiMax = math.max(record.kotaiMax, fuka.kotai)
		record.kotaiSekibun += fuka.kotai * duration
		record.tekiMax = math.max(record.tekiMax, fuka.teki)
		record.tekiSekibun += fuka.teki * duration
		record.mikataMax = math.max(record.mikataMax, fuka.mikata)
		record.mikataSekibun += fuka.mikata * duration
	end
end

-- 敵軍の下忍の個体が倒れた。attacker はとどめを刺した出撃メンバーの名前（いなければ nil）、attackerBamen はその人が中にいた
-- 敵軍の拠点の場面、kinrin は倒れた位置から Kyori の内にいた倒れていない出撃メンバー。倒した数を数え、近くの人の今の待ちは
-- 終え（調べる間隔の間に来て倒れた下忍も、攻撃できる下忍だった）、ほかに攻撃できる下忍がいなくなった人の下忍待ちを始める
function HojuTempo.taoreta(
	kiroku: Kiroku,
	now: number,
	attacker: string?,
	attackerBamen: Bamen?,
	kinrin: { Kinrin },
	params: Params?
)
	if kiroku.kessanAt then
		return
	end
	local t = elapsedOf(kiroku, now)
	if attacker then
		local member = memberOf(kiroku, attacker)
		member.gekiha += 1
		if attackerBamen then
			member.gekihaNaka += 1
			nakaJikanIn(member.kyoten, attackerBamen.kyoten, t).gekiha += 1
			nakaJikanIn(member.kubun, HojuTempo.kubunOf(attackerBamen.honjin), t).gekiha += 1
		end
	end
	for _, near in kinrin do
		local member = memberOf(kiroku, near.name)
		local machi = member.machi
		-- 同じ攻撃でまとめて倒れた下忍（RENZOKU 秒の内）では、始めたばかりの待ちを続ける
		if machi and (near.kinrin > 0 or t - machi.at > RENZOKU) then
			closeMachi(kiroku, member, t, "Setteki", params)
		end
		if near.kinrin <= 0 and member.machi == nil then
			member.machi = { name = near.name, at = t, byosu = nil, owari = nil, bamen = near.bamen }
		end
	end
end

-- 出した下忍の個体を、出し方 kind（Near・Wide・Karamachi）ごとに数える。kubun は敵軍の個体の部隊がいた所の区分
-- （敵軍の本陣 Honjin・通常拠点 Kyoten の範囲の中か、外 Soto）で、渡せば区分ごとにも数える（味方軍の個体は渡さない）
function HojuTempo.shutsugen(kiroku: Kiroku, kind: string, kubun: string?)
	if kiroku.kessanAt then
		return
	end
	local shutsugen = kiroku.fuka.shutsugen
	shutsugen[kind] = (shutsugen[kind] or 0) + 1
	if kubun then
		local byKubun = kiroku.fuka.shutsugenKubun[kubun]
		if not byKubun then
			byKubun = {}
			kiroku.fuka.shutsugenKubun[kubun] = byKubun
		end
		byKubun[kind] = (byKubun[kind] or 0) + 1
	end
end

-- 補充1回を種類ごとの集計に足す
local function addHojuToukei(toukei: HojuToukei, spec: HojuSpec)
	local amount = math.max(spec.amount, 0)
	toukei.kaisu += 1
	toukei.heisu += amount
	if spec.amount <= 0 and spec.want > 0 then
		toukei.fuka += 1
	end
	if spec.kogeki > 0 then
		toukei.kogekiKaisu += 1
		toukei.kogekiHeisu += amount
	end
	if spec.mikata then
		toukei.kyotoKaisu += 1
		toukei.kyotoHeisu += amount
	end
	local machi = spec.machi
	if machi and spec.amount > 0 then
		addToukei(toukei.machi, machi)
	end
end

-- 補充1回を拠点と拠点の軍の記録に足す。帳簿の予備兵が分かれば、前の補充の後から足した兵数のほかに減っていないかを見る
local function addHojuKyoten(record: HojuKyoten, spec: HojuSpec)
	local amount = math.max(spec.amount, 0)
	record.kaisu[spec.kind] = (record.kaisu[spec.kind] or 0) + 1
	record.heisu[spec.kind] = (record.heisu[spec.kind] or 0) + amount
	local yobihei = spec.yobihei
	if yobihei == nil then
		return
	end
	local ato = record.yobiheiAto
	if ato == nil then
		record.yobiheiMae = yobihei + amount
	elseif ato - amount ~= yobihei then
		record.zure += 1
		record.zureHeisu += ato - amount - yobihei
	end
	record.yobiheiAto = yobihei
	record.yobiheiHeisu += amount
end

-- 補充した。種類ごと・区分ごと・拠点ごとに数えて一覧に残し、攻める側がいる拠点に兵を足した補充は接敵を追い始める
function HojuTempo.hoju(kiroku: Kiroku, now: number, spec: HojuSpec, params: Params?)
	if kiroku.kessanAt then
		return
	end
	local p = paramsOf(params)
	local ou = spec.amount > 0 and spec.kogeki > 0
	local record: Hoju = {
		spec = spec,
		at = elapsedOf(kiroku, now),
		clock = now,
		ou = ou,
		hyoji = nil,
		hyojiKind = nil,
		setteki = nil,
		settekiKind = nil,
		shutsugen = nil,
		owari = nil,
	}
	addHojuToukei(hojuToukeiIn(kiroku.hojuToukei, spec.kind), spec)
	addHojuToukei(hojuKubunOf(kiroku, spec), spec)
	addHojuKyoten(hojuKyotenOf(kiroku, spec), spec)
	kiroku.hojuKaisu += 1
	pushList(kiroku.hojuList, record, p.ListMax)
	if ou then
		table.insert(kiroku.ouHoju, record)
		if spec.kotaiMae <= 0 then
			table.insert(kiroku.hyojiHoju, record)
		end
	end
end

-- 接敵か表示を追っている補充の部隊 ID（重ねない）
function HojuTempo.ouButai(kiroku: Kiroku): { string }
	local result: { string } = {}
	local seen: { [string]: boolean } = {}
	for _, list in { kiroku.ouHoju, kiroku.hyojiHoju } do
		for _, hoju in list do
			local id = hoju.spec.butai
			if not seen[id] then
				seen[id] = true
				table.insert(result, id)
			end
		end
	end
	return result
end

-- 部隊 butai の下忍の個体を出した（出し方 kind）。表示を追っている補充のうち、その部隊が受けた補充に、補充から初めて個体が
-- 出るまでの秒を残し、種類ごとと区分ごとの集計に足して、追うのをやめる
function HojuTempo.kotaiDeta(kiroku: Kiroku, now: number, butai: string, kind: string)
	if kiroku.kessanAt then
		return
	end
	for index = #kiroku.hyojiHoju, 1, -1 do
		local hoju = kiroku.hyojiHoju[index]
		if hoju.spec.butai == butai then
			local byosu = math.max(now - hoju.clock, 0)
			hoju.hyoji = byosu
			hoju.hyojiKind = kind
			addToukei(hojuToukeiIn(kiroku.hojuToukei, hoju.spec.kind).hyoji, byosu)
			addToukei(hojuKubunOf(kiroku, hoju.spec).hyoji, byosu)
			table.remove(kiroku.hyojiHoju, index)
		end
	end
end

-- 表示を追っている補充のうち、keep が false を返すものを追うのをやめる（表示の秒は無いまま）
local function pruneHyoji(kiroku: Kiroku, keep: (hoju: Hoju) -> boolean)
	for index = #kiroku.hyojiHoju, 1, -1 do
		if not keep(kiroku.hyojiHoju[index]) then
			table.remove(kiroku.hyojiHoju, index)
		end
	end
end

-- 追うのをやめた補充 hoju を集計 toukei に足す
local function closeHojuToukei(toukei: HojuToukei, hoju: Hoju)
	local byosu = hoju.setteki
	if hoju.owari == "Setteki" and byosu then
		addToukei(toukei.setteki, byosu)
		if hoju.settekiKind == "Kotai" then
			addToukei(toukei.settekiKotai, byosu)
			local kind = hoju.shutsugen
			if kind then
				toukei.shutsugen[kind] = (toukei.shutsugen[kind] or 0) + 1
			end
		end
	elseif hoju.owari then
		local owari = hoju.owari :: string
		toukei.settekiNashi[owari] = (toukei.settekiNashi[owari] or 0) + 1
	end
end

-- 追っている補充の index 番目を owari で終える
local function closeHoju(kiroku: Kiroku, index: number, now: number, owari: HojuOwari)
	local hoju = table.remove(kiroku.ouHoju, index) :: Hoju
	hoju.owari = owari
	if owari == "Setteki" then
		hoju.setteki = math.max(now - hoju.clock, 0)
	end
	closeHojuToukei(hojuToukeiIn(kiroku.hojuToukei, hoju.spec.kind), hoju)
	closeHojuToukei(hojuKubunOf(kiroku, hoju.spec), hoju)
end

-- 接敵を調べる。near は出撃メンバーの近く（Kyori の内）の下忍の個体、kosen と kieta は部隊 ID から引く、交戦中か・
-- いなくなったか。補充の後に出た補充を受けた部隊の個体が近くにいるか、部隊が交戦していれば接敵にする
function HojuTempo.setteki(
	kiroku: Kiroku,
	now: number,
	near: { NearKotai },
	kosen: { [string]: boolean },
	kieta: { [string]: boolean },
	params: Params?
)
	if kiroku.kessanAt then
		return
	end
	local p = paramsOf(params)
	for index = #kiroku.ouHoju, 1, -1 do
		local hoju = kiroku.ouHoju[index]
		local butai = hoju.spec.butai
		local found: NearKotai? = nil
		for _, kotai in near do
			local at = kotai.at
			if kotai.butai == butai and at ~= nil and at >= hoju.clock then
				found = kotai
				break
			end
		end
		if found then
			hoju.settekiKind = "Kotai"
			hoju.shutsugen = found.kind
			closeHoju(kiroku, index, now, "Setteki")
		elseif kosen[butai] then
			hoju.settekiKind = "Kosen"
			closeHoju(kiroku, index, now, "Setteki")
		elseif kieta[butai] then
			closeHoju(kiroku, index, now, "Kieta")
		elseif now - hoju.clock > p.SettekiLimit then
			closeHoju(kiroku, index, now, "Limit")
		end
	end
	-- 表示を追っている補充は、部隊がいなくなったか SettekiLimit 秒たったら追うのをやめる（接敵で終えない）
	pruneHyoji(kiroku, function(hoju: Hoju): boolean
		return not kieta[hoju.spec.butai] and now - hoju.clock <= p.SettekiLimit
	end)
end

-- 拠点 kyotenId が軍 gun に制圧された。gensho はこの出撃の拠点の理由ごとの耐久の減りの合計、bamen は制圧の直前の場面。
-- その拠点で始めた下忍待ちと追っている補充を終え、出撃メンバーの入ってから制圧までの時間と、前の制圧からの減りを記録に移す
function HojuTempo.seiatsu(
	kiroku: Kiroku,
	now: number,
	kyotenId: string,
	honjin: boolean,
	gun: string,
	gensho: { [string]: number },
	bamen: Bamen?,
	params: Params?
)
	if kiroku.kessanAt then
		return
	end
	local t = elapsedOf(kiroku, now)
	local members: { [string]: KyotenJikan } = {}
	for name, member in kiroku.members do
		local machi = member.machi
		if machi and machi.bamen and machi.bamen.kyoten == kyotenId then
			closeMachi(kiroku, member, t, "Seiatsu", params)
		end
		local jikan = member.kyoten[kyotenId]
		if jikan then
			members[name] = jikan
			member.kyoten[kyotenId] = nil
		end
	end
	for index = #kiroku.ouHoju, 1, -1 do
		if kiroku.ouHoju[index].spec.kyoten == kyotenId then
			closeHoju(kiroku, index, now, "Seiatsu")
		end
	end
	pruneHyoji(kiroku, function(hoju: Hoju): boolean
		return hoju.spec.kyoten ~= kyotenId
	end)
	local before = kiroku.genshoMae[kyotenId] or {}
	local diff: { [string]: number } = {}
	for riyu, value in gensho do
		diff[riyu] = math.max(value - (before[riyu] or 0), 0)
	end
	kiroku.genshoMae[kyotenId] = table.clone(gensho)
	table.insert(kiroku.seiatsu, {
		kyoten = kyotenId,
		honjin = honjin,
		at = t,
		gun = gun,
		gensho = diff,
		members = members,
		bamen = bamen,
	})
end

-- 決着した。開いている下忍待ちと追っている補充を終え、それからは数えない
function HojuTempo.kessan(kiroku: Kiroku, now: number, params: Params?)
	if kiroku.kessanAt then
		return
	end
	local t = elapsedOf(kiroku, now)
	for _, member in kiroku.members do
		if member.machi then
			closeMachi(kiroku, member, t, "Kessan", params)
		end
	end
	for index = #kiroku.ouHoju, 1, -1 do
		closeHoju(kiroku, index, now, "Kessan")
	end
	table.clear(kiroku.hyojiHoju)
	kiroku.kessanAt = t
end

local function round(value: number?): number?
	if value == nil then
		return nil
	end
	return math.round(value * 10) / 10
end

-- 集計を窓口に出す形（回数・最大・平均）。回数が 0 なら nil（keep なら回数 0 だけ）
local function toukeiOf(toukei: Toukei?, keep: boolean?): { [string]: number }?
	if not toukei or toukei.kaisu <= 0 then
		return if keep then { kaisu = 0 } else nil
	end
	return {
		kaisu = toukei.kaisu,
		max = round(toukei.max) :: number,
		heikin = round(toukei.goukei / toukei.kaisu) :: number,
	}
end

local function jikanOf(jikan: Jikan): { [string]: number }
	return {
		sento = round(jikan.sento) :: number,
		jonin = round(jikan.jonin) :: number,
		idou = round(jikan.idou) :: number,
		machi = round(jikan.machi) :: number,
	}
end

local function bamenOf(bamen: Bamen?): { [string]: any }?
	if not bamen then
		return nil
	end
	return {
		kyoten = bamen.kyoten,
		honjin = bamen.honjin,
		koritsu = bamen.koritsu,
		yobihei = bamen.yobihei,
		shubiHeisu = bamen.shubiHeisu,
		shubiKotai = bamen.shubiKotai,
		mikata = bamen.mikata,
	}
end

-- 1分あたりの数。秒が 0 なら nil
local function perMinute(count: number, seconds: number): number?
	if seconds <= 0 then
		return nil
	end
	return round(count / (seconds / 60))
end

-- 範囲の中にいた間の出ている個体の数の最大と平均（数えていなければ平均は nil）
local function kotaiOf(kotai: KotaiSekibun): { [string]: number? }
	local jikan = kotai.jikan
	return {
		tekiMax = kotai.tekiMax,
		tekiHeikin = if jikan > 0 then round(kotai.tekiSekibun / jikan) else nil,
		mikataMax = kotai.mikataMax,
		mikataHeikin = if jikan > 0 then round(kotai.mikataSekibun / jikan) else nil,
	}
end

local function describeKyotenJikan(jikan: KyotenJikan, at: number?): { [string]: any }
	return {
		hairi = round(jikan.hairi),
		-- 入ってから制圧まで（制圧していなければ nil）
		made = if at then round(at - jikan.hairi) else nil,
		naka = round(jikan.naka),
		jikan = jikanOf(jikan.jikan),
		gekiha = jikan.gekiha,
		kyoto = round(jikan.kyoto),
		kotai = kotaiOf(jikan.kotai),
	}
end

-- 区分1つの、範囲の中にいた時間と下忍待ち（byOwari は始めた場面がその区分の待ちの、終えた理由ごとの集計）
local function describeKubun(jikan: KyotenJikan?, byOwari: { [string]: Toukei }?): { [string]: any }
	local record = jikan or newKyotenJikan(0)
	local owari: { [string]: any } = {}
	for key, toukei in byOwari or {} do
		owari[key] = toukeiOf(toukei)
	end
	return {
		naka = round(record.naka),
		jikan = jikanOf(record.jikan),
		gekiha = record.gekiha,
		gekihaPerMin = perMinute(record.gekiha, record.naka),
		kyoto = round(record.kyoto),
		kotai = kotaiOf(record.kotai),
		machi = {
			-- 次の下忍へ攻撃できるようになった下忍待ち
			setteki = toukeiOf(if byOwari then byOwari.Setteki else nil, true),
			owari = owari,
		},
	}
end

local function describeMember(member: Member, t: number): { [string]: any }
	local owari: { [string]: any } = {}
	for key, toukei in member.machiOwari do
		owari[key] = toukeiOf(toukei)
	end
	local bamen: { [string]: any } = {}
	for jiku, byJiku in member.machiBamen do
		local result: { [string]: any } = {}
		for bunrui, byBunrui in byJiku do
			local byOwari: { [string]: any } = {}
			for key, toukei in byBunrui do
				byOwari[key] = toukeiOf(toukei)
			end
			result[bunrui] = byOwari
		end
		bamen[jiku] = result
	end
	local machi = member.machi
	local kyoten: { [string]: any } = {}
	for id, jikan in member.kyoten do
		kyoten[id] = describeKyotenJikan(jikan, nil)
	end
	local kubun: { [string]: any } = {}
	local machiKubun = member.machiBamen.kyoten or {}
	for _, key in HojuTempo.KUBUN do
		kubun[key] = describeKubun(member.kubun[key], machiKubun[key])
	end
	return {
		zentai = round(member.zentai),
		naka = round(member.naka),
		jikan = jikanOf(member.jikan),
		kinrin = {
			max = member.kinrinMax,
			heikin = if member.zentai > 0 then round(member.kinrinSekibun / member.zentai) else nil,
			nakaMax = member.kinrinNakaMax,
			nakaHeikin = if member.naka > 0 then round(member.kinrinNakaSekibun / member.naka) else nil,
		},
		gekiha = member.gekiha,
		gekihaNaka = member.gekihaNaka,
		gekihaPerMin = perMinute(member.gekiha, member.zentai),
		gekihaNakaPerMin = perMinute(member.gekihaNaka, member.naka),
		machi = {
			-- 次の下忍へ攻撃できるようになった下忍待ち
			setteki = toukeiOf(member.machiOwari.Setteki, true),
			owari = owari,
			bamen = bamen,
			ima = if machi
				then {
					at = round(machi.at),
					byosu = round(math.max(t - machi.at, 0)),
					kyoten = if machi.bamen then machi.bamen.kyoten else nil,
				}
				else nil,
		},
		kyoten = kyoten,
		-- 本陣と通常拠点に分けた、範囲の中にいた時間・撃破/分・共闘の秒・出ている個体の数・下忍待ち
		kubun = kubun,
	}
end

local function describeHoju(hoju: Hoju): { [string]: any }
	local spec = hoju.spec
	return {
		at = round(hoju.at),
		kyoten = spec.kyoten,
		gun = spec.gun,
		honjin = spec.honjin,
		butai = spec.butai,
		kind = spec.kind,
		want = spec.want,
		amount = spec.amount,
		created = spec.created,
		kogeki = spec.kogeki,
		shubiMae = spec.shubiMae,
		butaiMae = spec.butaiMae,
		kotaiMae = spec.kotaiMae,
		-- 補充を受けた部隊の、個体として出ていない兵数（補充の前）
		zaiko = math.max(spec.butaiMae - spec.kotaiMae, 0),
		yobihei = spec.yobihei,
		mikata = spec.mikata,
		machi = round(spec.machi),
		hyoji = round(hoju.hyoji),
		hyojiKind = hoju.hyojiKind,
		setteki = round(hoju.setteki),
		settekiKind = hoju.settekiKind,
		shutsugen = hoju.shutsugen,
		owari = hoju.owari,
	}
end

local function describeHojuToukei(toukei: HojuToukei): { [string]: any }
	return {
		kaisu = toukei.kaisu,
		heisu = toukei.heisu,
		heikin = if toukei.kaisu > 0 then round(toukei.heisu / toukei.kaisu) else nil,
		fuka = toukei.fuka,
		kogekiKaisu = toukei.kogekiKaisu,
		kogekiHeisu = toukei.kogekiHeisu,
		kogekiHeikin = if toukei.kogekiKaisu > 0 then round(toukei.kogekiHeisu / toukei.kogekiKaisu) else nil,
		kyotoKaisu = toukei.kyotoKaisu,
		kyotoHeisu = toukei.kyotoHeisu,
		machi = toukeiOf(toukei.machi, true),
		hyoji = toukeiOf(toukei.hyoji, true),
		setteki = toukeiOf(toukei.setteki, true),
		settekiKotai = toukeiOf(toukei.settekiKotai, true),
		shutsugen = table.clone(toukei.shutsugen),
		settekiNashi = table.clone(toukei.settekiNashi),
	}
end

local function describeHojuKyoten(record: HojuKyoten): { [string]: any }
	local mae, ato = record.yobiheiMae, record.yobiheiAto
	return {
		honjin = record.honjin,
		kaisu = table.clone(record.kaisu),
		heisu = table.clone(record.heisu),
		-- 帳簿の予備兵の、最初の補充の前 mae・最後の補充の後 ato・差 sa と、補充で足した兵数 heisu。sa と heisu が違えば、
		-- 補充のほかに予備兵が動いた（zure は食い違った補充の回数、zureHeisu はその差の合計）
		yobihei = if mae ~= nil and ato ~= nil
			then {
				mae = mae,
				ato = ato,
				sa = mae - ato,
				heisu = record.yobiheiHeisu,
				zure = record.zure,
				zureHeisu = record.zureHeisu,
			}
			else nil,
	}
end

-- 区分1つ・制圧した軍1つの制圧の集計
type SeiatsuMatome = { kaisu: number, made: Toukei, jikan: Jikan, gensho: { [string]: number } }

-- 区分 kubun の制圧を、制圧した軍ごとに数える（回数・出撃メンバーの入ってから制圧までの秒・時間の内訳・耐久の減りの内訳）
local function describeSeiatsuKubun(kiroku: Kiroku, kubun: Kubun): { [string]: any }
	local byGun: { [string]: SeiatsuMatome } = {}
	for _, record in kiroku.seiatsu do
		if HojuTempo.kubunOf(record.honjin) ~= kubun then
			continue
		end
		local entry = byGun[record.gun]
		if not entry then
			entry = { kaisu = 0, made = newToukei(), jikan = newJikan(), gensho = {} }
			byGun[record.gun] = entry
		end
		entry.kaisu += 1
		for riyu, value in record.gensho do
			entry.gensho[riyu] = (entry.gensho[riyu] or 0) + value
		end
		for _, jikan in record.members do
			addToukei(entry.made, math.max(record.at - jikan.hairi, 0))
			mergeJikan(entry.jikan, jikan.jikan)
		end
	end
	local result: { [string]: any } = {}
	for gun, entry in byGun do
		local gensho: { [string]: number } = {}
		for riyu, value in entry.gensho do
			gensho[riyu] = round(value) :: number
		end
		result[gun] = {
			kaisu = entry.kaisu,
			made = toukeiOf(entry.made, true),
			jikan = jikanOf(entry.jikan),
			gensho = gensho,
		}
	end
	return result
end

-- 区分 kubun の、出撃メンバーを合わせた範囲の中の時間と下忍待ち、制圧、補充、出した敵軍の個体の出し方
local function describeKubunMatome(kiroku: Kiroku, kubun: Kubun): { [string]: any }
	local combined = newKyotenJikan(math.huge)
	local byOwari: { [string]: Toukei } = {}
	for _, member in kiroku.members do
		local jikan = member.kubun[kubun]
		if jikan then
			mergeKyotenJikan(combined, jikan)
		end
		local machiKubun = member.machiBamen.kyoten and member.machiBamen.kyoten[kubun]
		if machiKubun then
			for owari, toukei in machiKubun do
				mergeToukei(toukeiIn(byOwari, owari), toukei)
			end
		end
	end
	local result = describeKubun(combined, byOwari)
	result.seiatsu = describeSeiatsuKubun(kiroku, kubun)
	local hoju: { [string]: any } = {}
	for kind, toukei in kiroku.hojuKubun[kubun] or {} do
		hoju[kind] = describeHojuToukei(toukei)
	end
	result.hoju = hoju
	result.shutsugen = table.clone(kiroku.fuka.shutsugenKubun[kubun] or {})
	return result
end

-- 窓口に出す形（端数は小数1桁）。now は今の時刻（決着の後は決着の秒までで数える）
function HojuTempo.describe(kiroku: Kiroku, now: number): { [string]: any }
	local t = kiroku.kessanAt or elapsedOf(kiroku, now)
	local players: { [string]: any } = {}
	for name, member in kiroku.members do
		players[name] = describeMember(member, t)
	end
	local machiList = {}
	for _, machi in kiroku.machiList do
		local bamen = machi.bamen
		table.insert(machiList, {
			name = machi.name,
			at = round(machi.at),
			byosu = round(machi.byosu),
			owari = machi.owari,
			kyoten = if bamen then bamen.kyoten else nil,
			honjin = if bamen then bamen.honjin else nil,
			koritsu = if bamen then bamen.koritsu else nil,
			yobihei = if bamen then bamen.yobihei else nil,
			shubiHeisu = if bamen then bamen.shubiHeisu else nil,
			shubiKotai = if bamen then bamen.shubiKotai else nil,
			mikata = if bamen then bamen.mikata else nil,
		})
	end
	local hojuList = {}
	for _, hoju in kiroku.hojuList do
		table.insert(hojuList, describeHoju(hoju))
	end
	local hojuToukei: { [string]: any } = {}
	for kind, toukei in kiroku.hojuToukei do
		hojuToukei[kind] = describeHojuToukei(toukei)
	end
	local hojuKyoten: { [string]: any } = {}
	for id, byGun in kiroku.hojuKyoten do
		local result: { [string]: any } = {}
		for gun, record in byGun do
			result[gun] = describeHojuKyoten(record)
		end
		hojuKyoten[id] = result
	end
	local seiatsu = {}
	for _, record in kiroku.seiatsu do
		local gensho: { [string]: number } = {}
		for riyu, value in record.gensho do
			gensho[riyu] = round(value) :: number
		end
		local members: { [string]: any } = {}
		for name, jikan in record.members do
			members[name] = describeKyotenJikan(jikan, record.at)
		end
		table.insert(seiatsu, {
			kyoten = record.kyoten,
			honjin = record.honjin,
			at = round(record.at),
			gun = record.gun,
			gensho = gensho,
			members = members,
			bamen = bamenOf(record.bamen),
		})
	end
	local kubun: { [string]: any } = {}
	for _, key in HojuTempo.KUBUN do
		kubun[key] = describeKubunMatome(kiroku, key)
	end
	local fuka = kiroku.fuka
	local shutsugenGoukei = 0
	for _, count in fuka.shutsugen do
		shutsugenGoukei += count
	end
	local shutsugenKubun: { [string]: any } = {}
	for key, byKind in fuka.shutsugenKubun do
		shutsugenKubun[key] = table.clone(byKind)
	end
	return {
		elapsed = round(t),
		kessanAt = round(kiroku.kessanAt),
		players = players,
		machi = { kaisu = kiroku.machiKaisu, list = machiList },
		hoju = {
			kaisu = kiroku.hojuKaisu,
			ou = #kiroku.ouHoju,
			toukei = hojuToukei,
			kyoten = hojuKyoten,
			list = hojuList,
		},
		seiatsu = seiatsu,
		-- 本陣と通常拠点に分けた、出撃メンバーを合わせた時間・撃破/分・共闘・出ている個体の数・下忍待ち・制圧・補充・出し方
		kubun = kubun,
		fuka = {
			kotaiMax = fuka.kotaiMax,
			kotaiHeikin = if fuka.jikan > 0 then round(fuka.kotaiSekibun / fuka.jikan) else nil,
			tekiMax = fuka.tekiMax,
			tekiHeikin = if fuka.jikan > 0 then round(fuka.tekiSekibun / fuka.jikan) else nil,
			mikataMax = fuka.mikataMax,
			mikataHeikin = if fuka.jikan > 0 then round(fuka.mikataSekibun / fuka.jikan) else nil,
			shutsugen = table.clone(fuka.shutsugen),
			shutsugenPerMin = perMinute(shutsugenGoukei, t),
			shutsugenKubun = shutsugenKubun,
		},
	}
end

return HojuTempo
