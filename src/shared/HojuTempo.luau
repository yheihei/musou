--!strict
-- 攻めている拠点の補充（B）と、守備のいない拠点の制圧の加速（C）の比較（#134 の PM判断 2026-10-21・本人の補充テンポFB）の
-- 判断と、補充のテンポの記録の数え方。値は Config.luau の HojuTempo 節（今の補充 A は Kyoten 節）にある。
-- 判断を使うのは KyotenService、記録の出来事と位置を渡すのは HojuTempoService。Roblox の API は使わない。
-- 時刻は呼ぶ側が渡す（os.clock）。記録の時刻は戦闘のフェーズを始めてからの秒
--
-- 比べる設定（どちらも既定は切）
-- - B 攻めている拠点の補充: 範囲の中に攻める側がいる拠点だけ、補充の間隔と1回の兵数の上限を B の値にする。
--   攻められていない拠点は A。間隔が替わった直後は、前の間隔で数えた分を今の間隔までにする（stepHoju）。
--   守備の上限・孤立・軍団の帳簿で出せる兵数は、呼ぶ側（KyotenService）が今までどおり決める
-- - C 守備のいない拠点の制圧の加速: 守備のいない減りが起きる間（データの守備の兵数が 0 で、攻める側が範囲の中にいる）のうち、
--   範囲の中に拠点の軍の倒れていない上忍・首領がいない間だけ、1秒あたりの減りを C の値にする。いる間は A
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
--   拠点に兵を足した補充は、その後に出た補充を受けた部隊の個体が出撃メンバーの近くに来るか、部隊が交戦するまでの秒（接敵）を数える。
--   部隊がいなくなった・拠点が制圧された・SettekiLimit 秒たった・決着したら、接敵なしで追うのをやめる
-- - 制圧: 制圧した秒と軍、前の制圧（無ければ戦闘の始め）からの耐久の減りの内訳、出撃メンバーごとの入ってから制圧までの時間
-- - 負荷の目安: 出ている下忍の個体の数（両軍・敵軍・味方軍）の最大と平均、出した個体の出し方ごとの数
-- - 決着した後は数えない。記録は呼ぶ側が次の出撃まで残す

local Config = require("./Config")
local Kyoten = require("./Kyoten")

export type Params = Config.HojuTempoSection

-- 比べる設定。kogeki・interval・heisu は B（攻めている拠点の補充）、kasoku・gensho は C（守備のいない拠点の制圧の加速）
export type Settei = {
	kogeki: boolean,
	interval: number,
	heisu: number,
	kasoku: boolean,
	gensho: number,
}

-- 補充の種類。A は今の補充、B は攻めている拠点の補充
export type HojuKind = "A" | "B"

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
	-- 兵站線から切れている（孤立して補充されない）か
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

-- 敵軍の拠点1つの、出撃メンバー1人が範囲に入ってから制圧までの時間
export type KyotenJikan = {
	-- 初めて範囲に入った秒
	hairi: number,
	-- 範囲の中にいた秒と、その内訳
	naka: number,
	jikan: Jikan,
	-- 範囲の中で倒した下忍の数
	gekiha: number,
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
}

export type Hoju = {
	spec: HojuSpec,
	-- 補充した秒と時刻（os.clock。接敵の秒を求める）
	at: number,
	clock: number,
	-- 接敵を追うか（攻める側がいる拠点に兵を足した補充だけ）
	ou: boolean,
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
	-- 補充から接敵までの秒（全部と、個体が近くに来た接敵だけ）
	setteki: Toukei,
	settekiKotai: Toukei,
	-- 接敵なしで追うのをやめた回数（理由ごと）
	settekiNashi: { [string]: number },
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
	-- 補充の種類から引く集計
	hojuToukei: { [string]: HojuToukei },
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

-- 同じ攻撃でまとめて倒れたとみなす秒。下忍待ちを始めてからこの秒の内に近くで倒れた下忍は、待ちを終える下忍に数えない
local RENZOKU = 0.1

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
		kasoku = p.Mushubi.Enabled,
		gensho = p.Mushubi.Gensho,
	}
end

-- 拠点を補充する間隔（秒）と、1回に足す兵数の上限と、補充の種類。kogeki は範囲の中に攻める側がいるか。
-- B を使う設定で攻められていれば B、それ以外は A（Kyoten 節の HojuInterval・HojuHeisu）
function HojuTempo.hojuOf(kogeki: boolean, settei: Settei?, kyotenParams: Kyoten.Params?): (number, number, HojuKind)
	local p = kyotenParams or Config.Kyoten
	if settei and settei.kogeki and kogeki then
		return settei.interval, settei.heisu, "B"
	end
	return p.HojuInterval, p.HojuHeisu, "A"
end

-- 補充の間隔を dt 秒進める。elapsed は前に補充してからの秒、interval は今の間隔（hojuOf）、kawatta は補充の種類が前の間隔から
-- 替わったか。替わったら、前の間隔で数えた分を今の間隔までにする（攻められて短い間隔に替わった直後に続けて補充しない）。
-- 補充するかと、次の elapsed を返す（補充したら間隔の分を引く。A だけなら今までの数え方と同じ）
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

-- 守備のいない拠点で dt 秒のあいだに減る耐久と、C で加速したか。shubiHeisu はデータの守備の兵数、kogeki は範囲の中の
-- 攻める側の数、joninNaka は範囲の中の拠点の軍の倒れていない上忍・首領の数。守備のいない減りが起きない（守備がいるか、
-- 攻める側がいない）なら 0。C を使う設定でも、上忍・首領がいれば A の減り（Kyoten.mushubiDamage）
function HojuTempo.mushubiDamage(
	shubiHeisu: number,
	kogeki: number,
	joninNaka: number,
	dt: number,
	settei: Settei?,
	kyotenParams: Kyoten.Params?
): (number, boolean)
	local base = Kyoten.mushubiDamage(shubiHeisu, kogeki, dt, kyotenParams)
	if base <= 0 then
		return 0, false
	end
	if settei and settei.kasoku and joninNaka <= 0 then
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
		kyoten = if bamen.honjin then "Honjin" else "Kyoten",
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

local function newHojuToukei(): HojuToukei
	return {
		kaisu = 0,
		heisu = 0,
		fuka = 0,
		kogekiKaisu = 0,
		kogekiHeisu = 0,
		setteki = newToukei(),
		settekiKotai = newToukei(),
		settekiNashi = {},
	}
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
		hojuToukei = { A = newHojuToukei(), B = newHojuToukei() },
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
	}
	kiroku.members[name] = created
	return created
end

-- 敵軍の拠点 id の範囲の中にいた時間。無ければ、t に入ったものとして作る
local function kyotenJikanOf(member: Member, id: string, t: number): KyotenJikan
	local found = member.kyoten[id]
	if found then
		return found
	end
	local created: KyotenJikan = { hairi = t, naka = 0, jikan = newJikan(), gekiha = 0 }
	member.kyoten[id] = created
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
			local jikan = kyotenJikanOf(member, bamen.kyoten, t)
			jikan.naka += duration
			addJikan(jikan.jikan, jotai, duration)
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
			kyotenJikanOf(member, attackerBamen.kyoten, t).gekiha += 1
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

-- 出した下忍の個体を、出し方 kind（Near・Wide・Karamachi）ごとに数える
function HojuTempo.shutsugen(kiroku: Kiroku, kind: string)
	if kiroku.kessanAt then
		return
	end
	local shutsugen = kiroku.fuka.shutsugen
	shutsugen[kind] = (shutsugen[kind] or 0) + 1
end

-- 補充した。種類ごとに数えて一覧に残し、攻める側がいる拠点に兵を足した補充は接敵を追い始める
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
		setteki = nil,
		settekiKind = nil,
		shutsugen = nil,
		owari = nil,
	}
	local toukei = kiroku.hojuToukei[spec.kind]
	if not toukei then
		toukei = newHojuToukei()
		kiroku.hojuToukei[spec.kind] = toukei
	end
	toukei.kaisu += 1
	toukei.heisu += math.max(spec.amount, 0)
	if spec.amount <= 0 and spec.want > 0 then
		toukei.fuka += 1
	end
	if spec.kogeki > 0 then
		toukei.kogekiKaisu += 1
		toukei.kogekiHeisu += math.max(spec.amount, 0)
	end
	kiroku.hojuKaisu += 1
	pushList(kiroku.hojuList, record, p.ListMax)
	if ou then
		table.insert(kiroku.ouHoju, record)
	end
end

-- 接敵を追っている補充の部隊 ID（重ねない）
function HojuTempo.ouButai(kiroku: Kiroku): { string }
	local result: { string } = {}
	local seen: { [string]: boolean } = {}
	for _, hoju in kiroku.ouHoju do
		local id = hoju.spec.butai
		if not seen[id] then
			seen[id] = true
			table.insert(result, id)
		end
	end
	return result
end

-- 追っている補充の index 番目を owari で終える
local function closeHoju(kiroku: Kiroku, index: number, now: number, owari: HojuOwari)
	local hoju = table.remove(kiroku.ouHoju, index) :: Hoju
	hoju.owari = owari
	local toukei = kiroku.hojuToukei[hoju.spec.kind]
	if owari == "Setteki" then
		local byosu = math.max(now - hoju.clock, 0)
		hoju.setteki = byosu
		addToukei(toukei.setteki, byosu)
		if hoju.settekiKind == "Kotai" then
			addToukei(toukei.settekiKotai, byosu)
		end
	else
		toukei.settekiNashi[owari] = (toukei.settekiNashi[owari] or 0) + 1
	end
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

local function describeKyotenJikan(jikan: KyotenJikan, at: number?): { [string]: any }
	return {
		hairi = round(jikan.hairi),
		-- 入ってから制圧まで（制圧していなければ nil）
		made = if at then round(at - jikan.hairi) else nil,
		naka = round(jikan.naka),
		jikan = jikanOf(jikan.jikan),
		gekiha = jikan.gekiha,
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
		setteki = toukeiOf(toukei.setteki, true),
		settekiKotai = toukeiOf(toukei.settekiKotai, true),
		settekiNashi = table.clone(toukei.settekiNashi),
	}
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
	local fuka = kiroku.fuka
	local shutsugenGoukei = 0
	for _, count in fuka.shutsugen do
		shutsugenGoukei += count
	end
	return {
		elapsed = round(t),
		kessanAt = round(kiroku.kessanAt),
		players = players,
		machi = { kaisu = kiroku.machiKaisu, list = machiList },
		hoju = { kaisu = kiroku.hojuKaisu, ou = #kiroku.ouHoju, toukei = hojuToukei, list = hojuList },
		seiatsu = seiatsu,
		fuka = {
			kotaiMax = fuka.kotaiMax,
			kotaiHeikin = if fuka.jikan > 0 then round(fuka.kotaiSekibun / fuka.jikan) else nil,
			tekiMax = fuka.tekiMax,
			tekiHeikin = if fuka.jikan > 0 then round(fuka.tekiSekibun / fuka.jikan) else nil,
			mikataMax = fuka.mikataMax,
			mikataHeikin = if fuka.jikan > 0 then round(fuka.mikataSekibun / fuka.jikan) else nil,
			shutsugen = table.clone(fuka.shutsugen),
			shutsugenPerMin = perMinute(shutsugenGoukei, t),
		},
	}
end

return HojuTempo
