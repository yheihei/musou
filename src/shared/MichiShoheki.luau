--!strict
-- 道の障壁（#129 の PM判断 2026-10-21 20:08。伊賀1の仮版で、道の外を横切って近道できない形を試す、外せる仕組み）の
-- 通れる範囲と壁の計算。置き方と出し入れは MichiShohekiService、幅と高さは Config.luau の MichiShoheki 節にある。
-- 正式な地形（#37）ができたら、地形で通れなくしてこの仕組みを外す。Roblox の API は使わない。
--
-- 通れる範囲は、向きのある四角（Shikaku）の和で持つ
-- - 拠点（Kyoten）: 拠点の範囲（目印の大きさ。通常拠点 80 × 80・本陣 110 × 110）の縁から KyotenYoyu だけ広げた四角。
--   拠点の中の戦う広さは削らない
-- - 道（Michi）: つながりの道筋（拠点の中心 → 経由点 → 相手の拠点の中心）の区間ごとに、幅 MichiHaba の帯。
--   帯は区間の両端から幅の半分だけ延ばす（曲がり角の外側に隙間を作らない。延ばした先は拠点の中か、隣の区間の帯に入る）
-- - 足場（Ashiba）: 出撃地点と退避地点のそれぞれを中心にした、一辺が AshibaYoyu の2倍の四角
-- - 通路（Tsuro）: 拠点と道とつないだ足場のどれとも重ならない足場を、一番近い拠点か道の四角へつなぐ幅 AshibaHaba の帯
-- - 狭め（Sebame）: 落石地点の岩の並ぶ線（つながりの両端の拠点の中心を結ぶ向きに直角。RakusekiService と同じ）の上で、
--   道の幅を SebameHaba まで狭める岩。両側に置き、通れる範囲から除く（落石の岩で道を塞げるように）
--
-- 壁（Kabe）
-- - 四角の辺のうち、ほかの四角に入らない部分（範囲の縁）を壁の区間にする。区間は範囲の内を左に見る向きで、
--   範囲の外を向く向き（nx, nz）を持つ。置く側は、縁から外側へ厚みの分だけ置く
-- - 拠点の四角の縁は柵（Saku）、ほかの縁は岩壁（Iwakabe）
-- - 範囲の出っ張った角（範囲の内から見て凸の角）では、隣り合う壁の区間を延ばして角の外の隙間をふさぐ（nobashiA・nobashiB）。
--   引っ込んだ角（門の脇）は延ばさない（通れる範囲へ壁を出さない）
-- - kabeBuhinOf で、壁の区間を置く部品（KabeBuhin）に分ける。部品は、地面から切り立った面（厚み Atsusa の板）の上に、
--   長さの向きに寝かせた同じ太さの円柱（丸い頂）を載せた形で、上に平らな足場を残さない（#129 の PM判断 2026-10-22 11:45
--   「見える柵の上に立ち続けにくい形と高さの小変更」）。頂は壁の厚みの外へ出ないので、通れる範囲は変わらない
--
-- 範囲の中と外・寄せ・道筋（fuchi は範囲の縁から内側へ離す距離。負なら縁の外へ -fuchi までを中とみなす）
-- - contains で点が範囲の中か、clamp で範囲の外の点を縁から fuchi 内側の一番近い点へ寄せる
-- - segmentClear で、2点を結ぶ線分が範囲の中だけを通るか（狭めの岩にかからないか）を見る
-- - nextPoint で、個体が歩く次の点を返す。まっすぐ行けなければ、四角のつながりを道のりの短い順にたどり、
--   隣の四角との重なりの中ほど（口）へ向かう。口が狭めの岩の向こうなら、岩の間の通り道の中ほどか岩の角を回る
-- - kasanaru で、向きのある四角（大火計地域）が範囲と重なるか（誰かが入れるか）を見る。hairenaiOf で、重ならない（誰も入れない）
--   大火計地域の ID を返す。その一覧は、障壁のフォルダー（FOLDER）の Attribute（HAIRENAI_ATTRIBUTE）でクライアントへ知らせる
--   （encodeHairenai・decodeHairenai。#124 の PM判断 2026-10-27 の暫定 C）
-- - route で、部隊のデータの道筋（経由点と目的地）を、範囲の中だけを通る道筋に直す。落石の岩の並びを渡すと、岩にかかる
--   区間を迂回路に替える（#334。目的地を差し替えた部隊。迂回路が無ければ今までの道筋のまま）
-- - nextPointUkai で、岩を迂回する歩きの次の点を返す（#334。付いてくる人物と同行する首領）。今までの次の点を基にして、
--   行き先までの今までの道筋（route と同じ見方）が落石の岩の並びにかかり、迂回路があるときだけ、迂回路の次の点に替える
-- - aruku で、個体として出ていない上忍のデータの位置を、個体と同じ nextPoint をたどって歩かせる（範囲の外を横切らず、
--   落石の岩の並び（Fusagi）の手前で止まる。#129 の PM判断 2026-10-21 22:20）
--
-- 落石の岩を越えない歩き（Kisei。#129 の PM判断 2026-10-22 09:45「永続落石を『消えるまで待つ』帰還にしない」）
-- - 上忍の帰還の歩き（nextPoint・aruku）に、自分の軍を止める落石の岩の並び（fusagi）と、中を通り抜けない拠点（tooranai。
--   相手の軍と無所属の拠点。方針の道のりと同じく、入れるが先へは進まない）を渡すと、岩の並びを道筋から除いて回り道（迂回路）を
--   探す。岩の並びは、岩の体（四角）と、岩の並ぶ線を同じ地点の狭めの岩の外の端まで延ばした線（岩の線）で切る。
--   迂回路は、隣り合う四角の口を点にして、同じ四角の中の口どうしを岩にかからなければ結んだ図の、道のりの短い道。
--   始まりと行き先のいる拠点は、通り抜けない拠点でも中を通ってよい（中にいる拠点からは出られ、行き先の拠点には入れる）
-- - 迂回路も無ければ、nextPoint は今の位置を返す（岩へ向かって押し付けない。行き先は上忍の帰還先の選び直しで替える）。
--   tsujiru で行き先へ行けるか、hashiOf で、岩を越えずほかの拠点を通らずに向かえる拠点（方針の判断の測り始め）を求める
-- - 岩の並びを渡さないか空なら、今までの歩きのまま（今までと同じ値を返す）
-- - 岩の並びの角をかすめるだけの線（岩の体の中を通る長さが KUKAN_MIN 以下で、終わりが体の外）は、tsujiru・nextPoint・iwaKakaru と
--   同じくかからないとみなし、aruku もそこで止めない（#114。行けるとされ、次の点も行き先なのに、角の手前で止まり続けない。
--   道の障壁を置いていないときも同じ）
--
-- 道の障壁を置いていないとき（hani を渡さない。試験用ステージなど）の岩（#114 の PM判断 2026-10-27 11:46 の4「道の障壁なしでも
-- 実体化していない将が岩を抜ける件は、画面内外で岩の移動遮断を揃える既存方針の不整合として修正」）
-- - aruku・tsujiru・iwaKakaru・iwaKoeru は、hani が無くても kisei の岩の並びを見る。岩の線は岩の並びの端まで（狭めの岩が無いので
--   延ばさない）。迂回路は探さない（壁の無い所の回り道は作らない）
-- - aruku はまっすぐ歩き、岩の体の手前 FUSAGI_MAE で止まり、岩の体の中からも岩の線を越えて向こうへは出ない。岩越しに近いだけでは
--   着いたとしない。tsujiru は、まっすぐの線分が岩の並びにかからなければ行ける（かかれば部隊へ戻る道を切られた上忍になる）
-- - 岩の並びの角をかすめるだけの線（岩の体の中を通る長さが KUKAN_MIN 以下で、終わりが体の外）は、iwaKakaru・tsujiru と同じく
--   かからないとみなし、aruku もそこで止めない（行けるとされたまま角の手前で止まり続けない）

local Config = require("./Config")

export type Point = { x: number, z: number }

-- Hiroba は道か拠点に重ねて範囲を広げる平地（#710。配置の欄 hiroba）。
-- Fusagi は範囲の四角ではなく、aruku に渡す越えられない四角（落石の岩の並び。RakusekiService が作る）
export type ShikakuKind = "Kyoten" | "Michi" | "Ashiba" | "Tsuro" | "Hiroba" | "Sebame" | "Fusagi"

-- 向きのある四角。中心 (x, z)、長さの向き (ux, uz)（長さ 1）、その向きの半分の長さ hu、
-- 直角な向き (-uz, ux) の半分の長さ hv
export type Shikaku = {
	id: string,
	kind: ShikakuKind,
	x: number,
	z: number,
	ux: number,
	uz: number,
	hu: number,
	hv: number,
	-- 拠点の四角は拠点 ID、道の四角はつながりのキー（Haichi.pairKey と同じ「A-B」）、足場と通路は地点の ID、
	-- 狭めは落石地点の ID
	ref: string,
}

-- 大火計地域（目印の中心 (x, z)、長さの向き (ux, uz)（長さ 1）、その向きの半分の長さ hu と直角な向きの半分の長さ hv。
-- kasanaru に渡すのと同じ）。hairenaiOf に渡す
export type DaikakeiChiiki = { id: string, x: number, z: number, ux: number, uz: number, hu: number, hv: number }

export type KabeKind = "Saku" | "Iwakabe"

export type Kabe = {
	kind: KabeKind,
	-- 縁の上の始まりと終わり（範囲の内を左に見る向き）
	ax: number,
	az: number,
	bx: number,
	bz: number,
	-- 範囲の外を向く向き（長さ 1）
	nx: number,
	nz: number,
	-- 出っ張った角で、始まりの側と終わりの側へ延ばす長さ
	nobashiA: number,
	nobashiB: number,
	-- 壁を出した四角の ID
	shikaku: string,
}

-- 壁を置く部品の1つ（kabeBuhinOf が返す。MichiShohekiService が地面の高さを足して置く）。高さは部品の下の地面から測る
export type KabeBuhin = {
	kind: KabeKind,
	-- 部品の番号（1 から、全部の壁の区間を通して数える。部品の名前と岩壁の高さの段に使う）
	bango: number,
	-- 部品の厚みと長さの真ん中の水平の位置と、長さの向き（長さ 1。壁の区間と同じ向き）
	x: number,
	z: number,
	ux: number,
	uz: number,
	-- 長さ（隣の部品とのつなぎ目に足す分は含まない）と厚み
	nagasa: number,
	atsusa: number,
	-- 切り立った面の高さ。この高さに頂の円柱の軸がある
	men: number,
	-- 頂の円柱の直径（壁の厚みと同じ）と、頂の上の端の高さ（men + 直径の半分）
	itadaki: number,
	ue: number,
	-- 壁を出した四角の ID
	shikaku: string,
}

-- 部品の高さと長さを決める値（Config.luau の MichiShoheki 節の一部）
export type BuhinSettei = {
	Takasa: number,
	Atsusa: number,
	KabeNagasa: number,
}

-- 範囲を作る入力。位置はワールドの水平の座標（x は東、z は南が +）
export type NyuryokuKyoten = {
	id: string,
	x: number,
	z: number,
	-- 目印の右の向き（水平。長さ 1）。省くと東
	ux: number?,
	uz: number?,
	-- 目印の大きさ（右の向きとそれに直角な向き）
	sizeX: number,
	sizeZ: number,
}
export type NyuryokuTsunagari = { kyotenA: string, kyotenB: string, keiyuten: { Point } }
export type NyuryokuChiten = { id: string, x: number, z: number }
export type NyuryokuHiroba = { id: string, x: number, z: number, sizeX: number, sizeZ: number }
export type NyuryokuRakuseki = { id: string, kyotenA: string, kyotenB: string, x: number, z: number }
export type Nyuryoku = {
	kyoten: { NyuryokuKyoten },
	tsunagari: { NyuryokuTsunagari },
	shutsugeki: { NyuryokuChiten },
	taihi: { NyuryokuChiten },
	rakuseki: { NyuryokuRakuseki },
	-- サーバーが置き、誰かが近づく物の場所（兵器・罠の置物・拠点の中心からずれて出る将。Okiba.luau。#282）。拠点と道の
	-- 縁から OKIMONO_FUCHI 内側に無い物は、退避地点と同じ足場で範囲へ入れる。省くと無し
	okimono: { NyuryokuChiten }?,
	-- 道か拠点に重ねて範囲を広げる平地（#710。東西南北の向き）。省くと無し
	hiroba: { NyuryokuHiroba }?,
}

-- 範囲の大きさを決める値（Config.luau の MichiShoheki 節の一部）
export type Settei = {
	MichiHaba: number,
	KyotenYoyu: number,
	AshibaYoyu: number,
	AshibaHaba: number,
	SebameHaba: number,
	SebameAtsusa: number,
	Atsusa: number,
}

export type TsukoHani = {
	shikaku: { Shikaku },
	sebame: { Shikaku },
	-- 狭めの岩を置いた落石地点（岩の間の通り道の中ほど）
	sebameKuchi: { Point },
	kabe: { Kabe },
	-- 隣り合う四角の番号の一覧と、隣り合う2つの四角の重なりの中ほど（口）
	tonari: { { number } },
	kuchi: { [number]: { [number]: Point } },
	-- 四角 i から四角 j へ、道のりの短い道で次にたどる四角の番号（たどれなければ 0）と、その道のり
	tsugi: { { number } },
	michinori: { { number } },
	-- 作るときに見つけた問題（参照する拠点が無い・通れない拠点や地点がある、など）
	mondai: { string },
	-- 落石の岩の並びごとに作った岩の線と、迂回路を探す図（Kisei）の置き場。岩の並びが変われば別の鍵で作る
	kyasshu: { [string]: any },
}

-- 上忍の帰還の歩きに加える決まり（#129 の PM判断 2026-10-22 09:45）。fusagi は自分の軍を止める落石の岩の並び、
-- tooranai は中を通り抜けない拠点 ID（相手の軍と無所属の拠点。入れるが、その中を通って先へ進まない）
export type Kisei = {
	fusagi: { Shikaku },
	tooranai: { [string]: boolean }?,
}

-- 岩の並び（体の四角 f）と、岩の並ぶ線を同じ地点の狭めの岩の外の端まで延ばした線（a → b）
type Iwa = { f: Shikaku, ax: number, az: number, bx: number, bz: number }
-- 迂回路を探す図の点（隣り合う四角の口）。kyoten は点を含む拠点の ID、kinshi は岩の体（縁から fuchi まで）の中か
type Ten = { x: number, z: number, kyoten: { string }, kinshi: boolean }
type Hen = { to: number, d: number }
-- 迂回路を探す図。shikakuTen は四角の番号から引く、その四角の中の点の番号。hen は点から、同じ四角の中で岩にかからずに
-- まっすぐ行ける点と道のり
type Gurafu = { iwa: { Iwa }, ten: { Ten }, shikakuTen: { { number } }, hen: { { Hen } } }

local MichiShoheki = {}

-- 障壁を置く Workspace のフォルダーの名前（MichiShohekiService が置き、クライアントも読む）と、そのフォルダーに書く、
-- 誰も入れない大火計地域（通れる範囲と重ならない地域。hairenaiOf）の ID をカンマでつないだ Attribute の名前（#124 の
-- PM判断 2026-10-27 の暫定 C。名札が、入れない地域を今使える地点にしないのに読む）。障壁を置いていない間はフォルダーが無い
MichiShoheki.FOLDER = "MichiShoheki"
MichiShoheki.HAIRENAI_ATTRIBUTE = "DaikakeiHairenai"

-- 計算の誤差の許し（スタッド）
local EPS = 1e-6
-- 隣り合うとみなす、2つの四角の重なりの広さの下限（平方スタッド）
local KASANARI_MIN = 4
-- 壁の区間を決めるとき、縁から外へ出して調べる距離（スタッド）
local SOTO = 0.05
-- 壁の区間とみなす長さの下限（スタッド）
local KUKAN_MIN = 0.01
-- 2つの壁の区間の端を同じ点とみなす距離（スタッド）
local HASHI_GOSA = 0.01
-- 狭めの岩の外の端を探すときの刻み（スタッド）と、探す長さの上限に掛ける倍率（道の幅に対する）
local SEBAME_STEP = 0.5
local SEBAME_SAGASU = 3
-- 出っ張った角で延ばす長さの上限（壁の厚みに対する倍率）
local NOBASHI_MAX = 2
-- aruku で、1回の歩きに次の点（nextPoint）をたどる回数の上限と、越えられない四角（落石の岩の並び）の手前で止まる距離（スタッド）
local ARUKU_MAX = 8
local FUSAGI_MAE = 1
-- nextPoint で狭めの岩を回るときに向かう岩の角を、岩の縁から fuchi よりさらに外へ出す距離（スタッド）
local MAWARI_YOYU = 0.5
-- nextPoint で、範囲の縁や岩から fuchi のわずかに内に立つ個体を中へ寄せるときに、少なくとも歩かせる距離（スタッド）。
-- Humanoid:MoveTo は止まった状態から歩かせると目標の手前 0.7〜0.8 で止まる（EnemyService の ARRIVAL_GAP）ので、寄せる先が
-- それより近いと歩き出さず、次の判断でも同じ寄せる先を返して止まり続ける（#181 の増援の個体が、将から 51 の所で歩かずに
-- 止まった件）。歩き出して寄せきれなくても、判断ごとに 1 以上は内へ進む長さにする
local YOSE_MIN = 2
-- 道の帯を曲がり角で延ばす長さの下限（スタッド。まっすぐな角でも隣の帯と重ねる）と、上限（幅の半分に対する倍率）
local MAGARI_MIN = 1
local MAGARI_MAX = 2
-- 部品を置く壁の区間の長さの下限（スタッド）
local BUHIN_KUKAN_MIN = 0.05
-- 岩壁の部品ごとに足す面の高さの段（スタッド）と段の数（部品ごとに少し変えて岩らしく見せる。一番低い部品は Takasa）。
-- 落石地点の狭めの岩は、Takasa に段を段の数だけ足した高さ（sebameTakasaOf）
-- 置物（Nyuryoku.okimono）が拠点と道の四角の、縁からこの距離より内側に無ければ、足場で範囲へ入れる（スタッド。個体を出す
-- 位置の内側の幅 Config.MichiShoheki.KotaiFuchi 2 に、体の半分を足した広さ）
local OKIMONO_FUCHI = 4
local IWA_TAKASA_STEP = 0.75
local IWA_TAKASA_KAZU = 4

local function kiteiSettei(): Settei
	local c = Config.MichiShoheki
	return {
		MichiHaba = c.MichiHaba,
		KyotenYoyu = c.KyotenYoyu,
		AshibaYoyu = c.AshibaYoyu,
		AshibaHaba = c.AshibaHaba,
		SebameHaba = c.SebameHaba,
		SebameAtsusa = c.SebameAtsusa,
		Atsusa = c.Atsusa,
	}
end

-- 四角の中の座標（長さの向き u と、それに直角な向き v）
local function localOf(s: Shikaku, x: number, z: number): (number, number)
	local dx, dz = x - s.x, z - s.z
	return dx * s.ux + dz * s.uz, -dx * s.uz + dz * s.ux
end

local function worldOf(s: Shikaku, u: number, v: number): (number, number)
	return s.x + u * s.ux - v * s.uz, s.z + u * s.uz + v * s.ux
end

-- 点が四角の中か（縁から fuchi 内側。縁の上も中）
local function inShikaku(s: Shikaku, x: number, z: number, fuchi: number): boolean
	local hu, hv = s.hu - fuchi, s.hv - fuchi
	if hu < 0 or hv < 0 then
		return false
	end
	local u, v = localOf(s, x, z)
	return math.abs(u) <= hu + EPS and math.abs(v) <= hv + EPS
end

-- 点が狭めの岩にかかるか（岩の縁から外側へ fuchi まで。fuchi が負なら岩の内側へ -fuchi より奥だけ。縁の上はかからない）
local function inSebame(s: Shikaku, x: number, z: number, fuchi: number): boolean
	local hu, hv = s.hu + fuchi, s.hv + fuchi
	if hu <= 0 or hv <= 0 then
		return false
	end
	local u, v = localOf(s, x, z)
	return math.abs(u) < hu - EPS and math.abs(v) < hv - EPS
end

-- 四角の角。範囲の内を左に見る向き（外積 ax * bz - az * bx が正の向き）に並べる
local function cornersOf(s: Shikaku): { Point }
	local result = {}
	for _, c in { { 1, -1 }, { 1, 1 }, { -1, 1 }, { -1, -1 } } do
		local x, z = worldOf(s, c[1] * s.hu, c[2] * s.hv)
		table.insert(result, { x = x, z = z })
	end
	return result
end

-- 線分 (ax, az) → (bx, bz) のうち、四角（縁から fuchi 内側）の中を通る t の区間（0〜1）。通らなければ nil
local function clipShikaku(
	s: Shikaku,
	ax: number,
	az: number,
	bx: number,
	bz: number,
	fuchi: number
): (number?, number?)
	local hu, hv = s.hu - fuchi, s.hv - fuchi
	if hu < 0 or hv < 0 then
		return nil, nil
	end
	local au, av = localOf(s, ax, az)
	local bu, bv = localOf(s, bx, bz)
	local t0, t1 = 0, 1
	local du, dv = bu - au, bv - av
	if math.abs(du) < EPS then
		if math.abs(au) > hu + EPS then
			return nil, nil
		end
	else
		local p, q = (-hu - au) / du, (hu - au) / du
		if p > q then
			p, q = q, p
		end
		t0, t1 = math.max(t0, p), math.min(t1, q)
	end
	if math.abs(dv) < EPS then
		if math.abs(av) > hv + EPS then
			return nil, nil
		end
	else
		local p, q = (-hv - av) / dv, (hv - av) / dv
		if p > q then
			p, q = q, p
		end
		t0, t1 = math.max(t0, p), math.min(t1, q)
	end
	if t0 > t1 + EPS then
		return nil, nil
	end
	return t0, math.max(t0, t1)
end

local function distance(ax: number, az: number, bx: number, bz: number): number
	local dx, dz = bx - ax, bz - az
	return math.sqrt(dx * dx + dz * dz)
end

-- 多角形（範囲の内を左に見る向き）を、四角の辺の内側の半平面で切る（Sutherland–Hodgman）
local function clipPolygon(polygon: { Point }, s: Shikaku): { Point }
	local result = polygon
	local corners = cornersOf(s)
	for k = 1, 4 do
		local p, q = corners[k], corners[k % 4 + 1]
		local ex, ez = q.x - p.x, q.z - p.z
		local input = result
		result = {}
		local n = #input
		if n == 0 then
			break
		end
		local function side(point: Point): number
			return ex * (point.z - p.z) - ez * (point.x - p.x)
		end
		for i = 1, n do
			local current = input[i]
			local previous = input[(i - 2) % n + 1]
			local sc, sp = side(current), side(previous)
			if sc >= -EPS then
				if sp < -EPS then
					local t = sp / (sp - sc)
					table.insert(result, {
						x = previous.x + (current.x - previous.x) * t,
						z = previous.z + (current.z - previous.z) * t,
					})
				end
				table.insert(result, current)
			elseif sp >= -EPS then
				local t = sp / (sp - sc)
				table.insert(result, {
					x = previous.x + (current.x - previous.x) * t,
					z = previous.z + (current.z - previous.z) * t,
				})
			end
		end
	end
	return result
end

-- 多角形の広さと重心
local function areaAndCentroid(polygon: { Point }): (number, Point?)
	local n = #polygon
	if n < 3 then
		return 0, nil
	end
	local twice, cx, cz = 0, 0, 0
	for i = 1, n do
		local a, b = polygon[i], polygon[i % n + 1]
		local cross = a.x * b.z - b.x * a.z
		twice += cross
		cx += (a.x + b.x) * cross
		cz += (a.z + b.z) * cross
	end
	if math.abs(twice) < EPS then
		return 0, nil
	end
	return math.abs(twice) / 2, { x = cx / (3 * twice), z = cz / (3 * twice) }
end

-- 2つの四角の重なりの広さと中ほど（重心）
function MichiShoheki.kasanariOf(a: Shikaku, b: Shikaku): (number, Point?)
	return areaAndCentroid(clipPolygon(cornersOf(a), b))
end

-- 中心 (x, z)、長さの向き (ux, uz)（長さ 1）、その向きの半分の長さ hu と直角な向きの半分の長さ hv の四角が、
-- 通れる範囲の四角のどれかと重なるか（重なりの広さが 0 より大きいか。縁で接するだけなら重ならない。狭めの岩は見ない）。
-- 秘計の大火計で、誰も入れない地域を選ばないのに使う（#124 の PM判断 2026-10-27 の暫定 C）
function MichiShoheki.kasanaru(
	hani: TsukoHani,
	x: number,
	z: number,
	ux: number,
	uz: number,
	hu: number,
	hv: number
): boolean
	-- 種類と ID は重なりの計算に使わない
	local s: Shikaku = { id = "", kind = "Ashiba", x = x, z = z, ux = ux, uz = uz, hu = hu, hv = hv, ref = "" }
	for _, r in hani.shikaku do
		if MichiShoheki.kasanariOf(s, r) > EPS then
			return true
		end
	end
	return false
end

-- 大火計地域のうち、通れる範囲と重ならない（kasanaru が false の。誰も入れない）地域の ID を、渡した順に返す
-- （#124 の PM判断 2026-10-27 の暫定 C。サーバーが障壁のフォルダーの Attribute に書き、名札が読む）
function MichiShoheki.hairenaiOf(hani: TsukoHani, chiiki: { DaikakeiChiiki }): { string }
	local result = {}
	for _, c in chiiki do
		if not MichiShoheki.kasanaru(hani, c.x, c.z, c.ux, c.uz, c.hu, c.hv) then
			table.insert(result, c.id)
		end
	end
	return result
end

-- 誰も入れない大火計地域の ID の一覧を、障壁のフォルダーの Attribute（HAIRENAI_ATTRIBUTE）の文字列にする
function MichiShoheki.encodeHairenai(ids: { string }): string
	return table.concat(ids, ",")
end

-- 障壁のフォルダーの Attribute の文字列を、誰も入れない大火計地域の ID の表に戻す。文字列でない値（フォルダーか Attribute が
-- 無い。障壁を置いていない）と空の文字列は空の表（どの地域も入れる）
function MichiShoheki.decodeHairenai(value: unknown): { [string]: boolean }
	local result = {}
	if type(value) ~= "string" then
		return result
	end
	for id in string.gmatch(value, "[^,]+") do
		result[id] = true
	end
	return result
end

-- 点 p から線分 a → b の上の一番近い点
local function nearestOnSegment(px: number, pz: number, a: Point, b: Point): (number, number)
	local dx, dz = b.x - a.x, b.z - a.z
	local length2 = dx * dx + dz * dz
	if length2 < EPS then
		return a.x, a.z
	end
	local t = math.clamp(((px - a.x) * dx + (pz - a.z) * dz) / length2, 0, 1)
	return a.x + dx * t, a.z + dz * t
end

-- 点 p から四角の上（縁を含む）の一番近い点
local function nearestOnShikaku(s: Shikaku, px: number, pz: number): (number, number)
	local u, v = localOf(s, px, pz)
	return worldOf(s, math.clamp(u, -s.hu, s.hu), math.clamp(v, -s.hv, s.hv))
end

-- 線分 a → b を中心にした幅 haba の帯。a の側へ nobashiA、b の側へ nobashiB だけ延ばす
local function obiOf(
	id: string,
	kind: ShikakuKind,
	ref: string,
	a: Point,
	b: Point,
	haba: number,
	nobashiA: number,
	nobashiB: number
): Shikaku?
	local length = distance(a.x, a.z, b.x, b.z)
	if length < EPS then
		return nil
	end
	local ux, uz = (b.x - a.x) / length, (b.z - a.z) / length
	local middle = (nobashiB - nobashiA) / 2
	return {
		id = id,
		kind = kind,
		x = (a.x + b.x) / 2 + ux * middle,
		z = (a.z + b.z) / 2 + uz * middle,
		ux = ux,
		uz = uz,
		hu = (length + nobashiA + nobashiB) / 2,
		hv = haba / 2,
		ref = ref,
	}
end

-- 曲がり角で、帯を延ばす長さ。外側の縁どうしがちょうど1点で会う長さ（幅の半分 × tan(曲がる角の半分)）にして、
-- 角の外側をぎざぎざにしない。まっすぐでも隣の帯と重なるよう MAGARI_MIN は延ばし、急な角は幅の半分の MAGARI_MAX 倍で止める
local function magariNobashi(previous: Point, joint: Point, next: Point, half: number): number
	local ax, az = joint.x - previous.x, joint.z - previous.z
	local bx, bz = next.x - joint.x, next.z - joint.z
	local la, lb = math.sqrt(ax * ax + az * az), math.sqrt(bx * bx + bz * bz)
	if la < EPS or lb < EPS then
		return MAGARI_MIN
	end
	local cross = (ax * bz - az * bx) / (la * lb)
	local dot = (ax * bx + az * bz) / (la * lb)
	local angle = math.abs(math.atan2(cross, dot))
	return math.clamp(half * math.tan(angle / 2), MAGARI_MIN, half * MAGARI_MAX)
end

local function pairKey(kyotenA: string, kyotenB: string): string
	if kyotenA < kyotenB then
		return `{kyotenA}-{kyotenB}`
	end
	return `{kyotenB}-{kyotenA}`
end

-- 足場の四角が、すでにある四角のどれかと隣り合うほど重なるか
local function overlapsAny(s: Shikaku, list: { Shikaku }): boolean
	for _, other in list do
		local area = MichiShoheki.kasanariOf(s, other)
		if area >= KASANARI_MIN then
			return true
		end
	end
	return false
end

-- 四角の和の縁を、壁の区間にする。atsusa は壁の厚み（出っ張った角で延ばす長さを決める）
local function kabeOf(shikaku: { Shikaku }, atsusa: number): { Kabe }
	local kabe: { Kabe } = {}
	local cornersList: { { Point } } = {}
	for index, s in shikaku do
		cornersList[index] = cornersOf(s)
	end
	-- (mx, mz) が、四角 index より前の四角の、外を向く向きが同じ辺の上にあるか（同じ縁の壁を二重に作らない）
	local function onEarlierEdge(index: number, mx: number, mz: number, nx: number, nz: number): boolean
		for other = 1, index - 1 do
			local corners = cornersList[other]
			for k = 1, 4 do
				local p, q = corners[k], corners[k % 4 + 1]
				local ex, ez = q.x - p.x, q.z - p.z
				local length = math.sqrt(ex * ex + ez * ez)
				local onx, onz = ez / length, -ex / length
				if onx * nx + onz * nz > 0.999 then
					local across = (mx - p.x) * onx + (mz - p.z) * onz
					local along = ((mx - p.x) * ex + (mz - p.z) * ez) / length
					if math.abs(across) < 1e-3 and along >= -1e-3 and along <= length + 1e-3 then
						return true
					end
				end
			end
		end
		return false
	end
	for index, s in shikaku do
		local corners = cornersList[index]
		local kind: KabeKind = if s.kind == "Kyoten" then "Saku" else "Iwakabe"
		for k = 1, 4 do
			local p, q = corners[k], corners[k % 4 + 1]
			local ex, ez = q.x - p.x, q.z - p.z
			local length = math.sqrt(ex * ex + ez * ez)
			if length < KUKAN_MIN then
				continue
			end
			local nx, nz = ez / length, -ex / length
			local cuts = { 0, 1 }
			for other, o in shikaku do
				if other ~= index then
					local t0, t1 = clipShikaku(o, p.x, p.z, q.x, q.z, 0)
					if t0 and t1 then
						table.insert(cuts, t0)
						table.insert(cuts, t1)
					end
				end
			end
			table.sort(cuts)
			local function emit(t0: number, t1: number)
				table.insert(kabe, {
					kind = kind,
					ax = p.x + ex * t0,
					az = p.z + ez * t0,
					bx = p.x + ex * t1,
					bz = p.z + ez * t1,
					nx = nx,
					nz = nz,
					nobashiA = 0,
					nobashiB = 0,
					shikaku = s.id,
				})
			end
			local runStart: number? = nil
			local previous = cuts[1]
			for c = 2, #cuts do
				local t = cuts[c]
				if (t - previous) * length > KUKAN_MIN then
					local middle = (previous + t) / 2
					local mx, mz = p.x + ex * middle, p.z + ez * middle
					local ox, oz = mx + nx * SOTO, mz + nz * SOTO
					local naka = false
					for other, o in shikaku do
						if other ~= index and inShikaku(o, ox, oz, 0) then
							naka = true
							break
						end
					end
					if not naka and onEarlierEdge(index, mx, mz, nx, nz) then
						naka = true
					end
					if naka then
						if runStart then
							emit(runStart, previous)
							runStart = nil
						end
					elseif not runStart then
						runStart = previous
					end
					previous = t
				end
			end
			if runStart then
				emit(runStart, 1)
			end
		end
	end
	-- 出っ張った角（範囲の内を左に見て左へ曲がる角）で、隣り合う区間を延ばす
	for _, before in kabe do
		local dx1, dz1 = before.bx - before.ax, before.bz - before.az
		local l1 = math.sqrt(dx1 * dx1 + dz1 * dz1)
		for _, after in kabe do
			if after ~= before and distance(before.bx, before.bz, after.ax, after.az) < HASHI_GOSA then
				local dx2, dz2 = after.bx - after.ax, after.bz - after.az
				local l2 = math.sqrt(dx2 * dx2 + dz2 * dz2)
				local cross = (dx1 * dz2 - dz1 * dx2) / (l1 * l2)
				local dot = (dx1 * dx2 + dz1 * dz2) / (l1 * l2)
				if cross > 1e-3 then
					local angle = math.atan2(cross, dot)
					local nobashi = atsusa * math.min(math.tan(angle / 2), NOBASHI_MAX)
					before.nobashiB = math.max(before.nobashiB, nobashi)
					after.nobashiA = math.max(after.nobashiA, nobashi)
				end
				break
			end
		end
	end
	return kabe
end

-- 隣り合う四角と口、道のりの短い道でたどる表を作る
local function tsunageru(hani: TsukoHani)
	local list = hani.shikaku
	local n = #list
	for i = 1, n do
		hani.tonari[i] = {}
		hani.kuchi[i] = {}
	end
	for i = 1, n do
		for j = i + 1, n do
			local area, centroid = MichiShoheki.kasanariOf(list[i], list[j])
			if area >= KASANARI_MIN and centroid then
				table.insert(hani.tonari[i], j)
				table.insert(hani.tonari[j], i)
				hani.kuchi[i][j] = centroid
				hani.kuchi[j][i] = centroid
			end
		end
	end
	-- 四角の中心から口を通って隣の四角の中心までを道のりにして、四角ごとに道のりの短い道を求める
	for source = 1, n do
		local michinori: { number } = table.create(n, math.huge)
		local tsugi: { number } = table.create(n, 0)
		local done: { boolean } = table.create(n, false)
		michinori[source] = 0
		tsugi[source] = source
		for _ = 1, n do
			local current, best = 0, math.huge
			for i = 1, n do
				if not done[i] and michinori[i] < best then
					current, best = i, michinori[i]
				end
			end
			if current == 0 then
				break
			end
			done[current] = true
			local a = list[current]
			for _, next in hani.tonari[current] do
				local kuchi = hani.kuchi[current][next]
				local b = list[next]
				local cost = best + distance(a.x, a.z, kuchi.x, kuchi.z) + distance(kuchi.x, kuchi.z, b.x, b.z)
				if cost < michinori[next] then
					michinori[next] = cost
					tsugi[next] = if current == source then next else tsugi[current]
				end
			end
		end
		tsugi[source] = 0
		hani.michinori[source] = michinori
		hani.tsugi[source] = tsugi
	end
end

-- 通れる範囲と壁を作る。settei を省くと Config.luau の MichiShoheki 節の値
function MichiShoheki.build(nyuryoku: Nyuryoku, settei: Settei?): TsukoHani
	local s = settei or kiteiSettei()
	local hani: TsukoHani = {
		shikaku = {},
		sebame = {},
		sebameKuchi = {},
		kabe = {},
		tonari = {},
		kuchi = {},
		tsugi = {},
		michinori = {},
		mondai = {},
		kyasshu = {},
	}
	local centers: { [string]: Point } = {}
	for _, kyoten in nyuryoku.kyoten do
		local ux, uz = kyoten.ux or 1, kyoten.uz or 0
		local length = math.sqrt(ux * ux + uz * uz)
		if length < EPS then
			ux, uz, length = 1, 0, 1
		end
		centers[kyoten.id] = { x = kyoten.x, z = kyoten.z }
		table.insert(hani.shikaku, {
			id = `Kyoten:{kyoten.id}`,
			kind = "Kyoten",
			x = kyoten.x,
			z = kyoten.z,
			ux = ux / length,
			uz = uz / length,
			hu = kyoten.sizeX / 2 + s.KyotenYoyu,
			hv = kyoten.sizeZ / 2 + s.KyotenYoyu,
			ref = kyoten.id,
		})
	end
	for _, tsunagari in nyuryoku.tsunagari do
		local a, b = centers[tsunagari.kyotenA], centers[tsunagari.kyotenB]
		local key = pairKey(tsunagari.kyotenA, tsunagari.kyotenB)
		if not a or not b then
			table.insert(hani.mondai, `つながり {key} の拠点の目印が無いので、道を作らない`)
			continue
		end
		local points: { Point } = { a }
		for _, point in tsunagari.keiyuten do
			table.insert(points, point)
		end
		table.insert(points, b)
		-- 拠点の中心の側は延ばさない（拠点の四角の中）。経由点の曲がり角では、外側の縁が1点で会うまで延ばす
		local half = s.MichiHaba / 2
		for index = 1, #points - 1 do
			local nobashiA = if index > 1
				then magariNobashi(points[index - 1], points[index], points[index + 1], half)
				else 0
			local nobashiB = if index < #points - 1
				then magariNobashi(points[index], points[index + 1], points[index + 2], half)
				else 0
			local obi = obiOf(
				`Michi:{key}:{index}`,
				"Michi",
				key,
				points[index],
				points[index + 1],
				s.MichiHaba,
				nobashiA,
				nobashiB
			)
			if obi then
				table.insert(hani.shikaku, obi)
			end
		end
	end
	-- 足場。出撃地点はまとめて1つ（地点を囲む東西南北の向きの四角を AshibaYoyu だけ広げる）、退避地点と、拠点と道の中に無い置物（okimono）は1つずつ。
	-- 拠点と道（と先につないだ足場）に重ならなければ、一番近い拠点か道の四角へ通路でつなぐ
	for _, hiroba in nyuryoku.hiroba or {} do
		table.insert(hani.shikaku, {
			id = `Hiroba:{hiroba.id}`,
			kind = "Hiroba",
			x = hiroba.x,
			z = hiroba.z,
			ux = 1,
			uz = 0,
			hu = hiroba.sizeX / 2,
			hv = hiroba.sizeZ / 2,
			ref = hiroba.id,
		})
	end
	local omo = table.clone(hani.shikaku)
	local ashibaList: { { ref: string, x: number, z: number, hx: number, hz: number } } = {}
	if #nyuryoku.shutsugeki > 0 then
		local minX, maxX, minZ, maxZ = math.huge, -math.huge, math.huge, -math.huge
		for _, chiten in nyuryoku.shutsugeki do
			minX, maxX = math.min(minX, chiten.x), math.max(maxX, chiten.x)
			minZ, maxZ = math.min(minZ, chiten.z), math.max(maxZ, chiten.z)
		end
		table.insert(ashibaList, {
			ref = "Shutsugeki",
			x = (minX + maxX) / 2,
			z = (minZ + maxZ) / 2,
			hx = (maxX - minX) / 2 + s.AshibaYoyu,
			hz = (maxZ - minZ) / 2 + s.AshibaYoyu,
		})
	end
	for _, chiten in nyuryoku.taihi do
		table.insert(
			ashibaList,
			{ ref = `Taihi:{chiten.id}`, x = chiten.x, z = chiten.z, hx = s.AshibaYoyu, hz = s.AshibaYoyu }
		)
	end
	for _, chiten in nyuryoku.okimono or {} do
		local naka = false
		for _, other in omo do
			if inShikaku(other, chiten.x, chiten.z, OKIMONO_FUCHI) then
				naka = true
				break
			end
		end
		if not naka then
			table.insert(
				ashibaList,
				{ ref = `Okimono:{chiten.id}`, x = chiten.x, z = chiten.z, hx = s.AshibaYoyu, hz = s.AshibaYoyu }
			)
		end
	end
	for _, item in ashibaList do
		local ashiba: Shikaku = {
			id = `Ashiba:{item.ref}`,
			kind = "Ashiba",
			x = item.x,
			z = item.z,
			ux = 1,
			uz = 0,
			hu = item.hx,
			hv = item.hz,
			ref = item.ref,
		}
		local connected = overlapsAny(ashiba, hani.shikaku)
		table.insert(hani.shikaku, ashiba)
		if connected then
			continue
		end
		local bestX, bestZ, bestDistance = item.x, item.z, math.huge
		for _, other in omo do
			local x, z = nearestOnShikaku(other, item.x, item.z)
			local d = distance(item.x, item.z, x, z)
			if d < bestDistance then
				bestX, bestZ, bestDistance = x, z, d
			end
		end
		if bestDistance == math.huge then
			table.insert(hani.mondai, `足場 {item.ref} をつなぐ拠点と道が無い`)
			continue
		end
		-- 通路は、足場の側を足場の縁まで、つなぐ先の側を通路の幅の半分だけ延ばす（つなぐ先の四角に重ねる）
		local tsuro = obiOf(
			`Tsuro:{item.ref}`,
			"Tsuro",
			item.ref,
			{ x = item.x, z = item.z },
			{ x = bestX, z = bestZ },
			s.AshibaHaba,
			math.min(item.hx, item.hz),
			s.AshibaHaba / 2
		)
		if tsuro then
			table.insert(hani.shikaku, tsuro)
		end
	end
	-- 落石地点の狭め。岩の並ぶ線の上で、道の幅を SebameHaba まで狭める岩を両側に置く
	local nakaba = s.SebameHaba / 2
	for _, rakuseki in nyuryoku.rakuseki do
		local a, b = centers[rakuseki.kyotenA], centers[rakuseki.kyotenB]
		if not a or not b or s.SebameHaba <= 0 then
			if not a or not b then
				table.insert(
					hani.mondai,
					`落石地点 {rakuseki.id} の拠点の目印が無いので、狭めを置かない`
				)
			end
			continue
		end
		local length = distance(a.x, a.z, b.x, b.z)
		if length < EPS then
			continue
		end
		local alongX, alongZ = (b.x - a.x) / length, (b.z - a.z) / length
		-- 岩の並ぶ線の向き（RakusekiService の acrossOf と同じ）
		local acrossX, acrossZ = -alongZ, alongX
		local limit = nakaba + s.MichiHaba * SEBAME_SAGASU
		local placed = false
		for _, side in { 1, -1 } do
			-- 岩の並ぶ線の上を、範囲の外へ出るところまで探す
			local soto = nakaba
			local t = nakaba
			while t <= limit do
				local x, z = rakuseki.x + acrossX * side * t, rakuseki.z + acrossZ * side * t
				local found = false
				for _, shikaku in hani.shikaku do
					if inShikaku(shikaku, x, z, 0) then
						found = true
						break
					end
				end
				if not found then
					break
				end
				soto = t
				t += SEBAME_STEP
			end
			if soto <= nakaba then
				continue
			end
			local outer = soto + s.Atsusa
			local middle = (nakaba + outer) / 2
			table.insert(hani.sebame, {
				id = `Sebame:{rakuseki.id}:{if side > 0 then 1 else 2}`,
				kind = "Sebame",
				x = rakuseki.x + acrossX * side * middle,
				z = rakuseki.z + acrossZ * side * middle,
				ux = acrossX,
				uz = acrossZ,
				hu = (outer - nakaba) / 2,
				hv = s.SebameAtsusa / 2,
				ref = rakuseki.id,
			})
			placed = true
		end
		if placed then
			table.insert(hani.sebameKuchi, { x = rakuseki.x, z = rakuseki.z })
		end
	end
	hani.kabe = kabeOf(hani.shikaku, s.Atsusa)
	tsunageru(hani)
	-- 拠点と足場が、最初の拠点からたどれるか
	local first = 0
	for index, shikaku in hani.shikaku do
		if shikaku.kind == "Kyoten" then
			first = index
			break
		end
	end
	if first > 0 then
		for index, shikaku in hani.shikaku do
			if
				(shikaku.kind == "Kyoten" or shikaku.kind == "Ashiba")
				and index ~= first
				and hani.michinori[first][index] == math.huge
			then
				table.insert(hani.mondai, `{shikaku.id} へ {hani.shikaku[first].id} から通れない`)
			end
		end
	end
	return hani
end

-- 点から線分 (ax, az) → (bx, bz) までの距離の2乗
local function pointSegment2(px: number, pz: number, ax: number, az: number, bx: number, bz: number): number
	local dx, dz = bx - ax, bz - az
	local length2 = dx * dx + dz * dz
	local t = if length2 > EPS then math.clamp(((px - ax) * dx + (pz - az) * dz) / length2, 0, 1) else 0
	local qx, qz = ax + dx * t - px, az + dz * t - pz
	return qx * qx + qz * qz
end

-- 2本の線分の距離の2乗（交われば 0）
local function segmentSegment2(
	ax: number,
	az: number,
	bx: number,
	bz: number,
	cx: number,
	cz: number,
	dx: number,
	dz: number
): number
	local abx, abz = bx - ax, bz - az
	local cdx, cdz = dx - cx, dz - cz
	local d1 = abx * (cz - az) - abz * (cx - ax)
	local d2 = abx * (dz - az) - abz * (dx - ax)
	local d3 = cdx * (az - cz) - cdz * (ax - cx)
	local d4 = cdx * (bz - cz) - cdz * (bx - cx)
	if ((d1 > 0 and d2 < 0) or (d1 < 0 and d2 > 0)) and ((d3 > 0 and d4 < 0) or (d3 < 0 and d4 > 0)) then
		return 0
	end
	return math.min(
		pointSegment2(ax, az, cx, cz, dx, dz),
		pointSegment2(bx, bz, cx, cz, dx, dz),
		pointSegment2(cx, cz, ax, az, bx, bz),
		pointSegment2(dx, dz, ax, az, bx, bz)
	)
end

-- 点が四角の和の中で、狭めの岩の中でないか（縁の上も中）
local function inUnion(hani: TsukoHani, x: number, z: number): boolean
	local found = false
	for _, s in hani.shikaku do
		if inShikaku(s, x, z, 0) then
			found = true
			break
		end
	end
	if not found then
		return false
	end
	for _, s in hani.sebame do
		if inSebame(s, x, z, 0) then
			return false
		end
	end
	return true
end

-- 点から狭めの岩までの距離（岩の中なら 0）
local function sebameKyori(s: Shikaku, x: number, z: number): number
	local u, v = localOf(s, x, z)
	local du, dv = math.max(math.abs(u) - s.hu, 0), math.max(math.abs(v) - s.hv, 0)
	return math.sqrt(du * du + dv * dv)
end

-- 点から limit より近い所に、範囲の縁（壁の区間）があるか
local function nearKabe(hani: TsukoHani, x: number, z: number, limit: number): boolean
	local limit2 = limit * limit
	for _, k in hani.kabe do
		if
			x >= math.min(k.ax, k.bx) - limit
			and x <= math.max(k.ax, k.bx) + limit
			and z >= math.min(k.az, k.bz) - limit
			and z <= math.max(k.az, k.bz) + limit
			and pointSegment2(x, z, k.ax, k.az, k.bx, k.bz) < limit2 - EPS
		then
			return true
		end
	end
	return false
end

-- 点が、範囲の縁（壁の区間）と狭めの岩から limit 以上離れているか
local function farFromFuchi(hani: TsukoHani, x: number, z: number, limit: number): boolean
	if nearKabe(hani, x, z, limit) then
		return false
	end
	for _, s in hani.sebame do
		if sebameKyori(s, x, z) < limit - EPS then
			return false
		end
	end
	return true
end

-- 点が範囲の中か。fuchi（省くと 0）が正なら、範囲の縁（壁の区間）と狭めの岩から fuchi 以上離れているか。
-- 負なら、範囲の外でも縁から -fuchi までと、狭めの岩の縁から -fuchi までの内側を中とみなす
function MichiShoheki.contains(hani: TsukoHani, x: number, z: number, fuchi: number?): boolean
	local f = fuchi or 0
	if f >= 0 then
		if not inUnion(hani, x, z) then
			return false
		end
		return f == 0 or farFromFuchi(hani, x, z, f)
	end
	local yoyu = -f
	local inShikakuAny = false
	for _, s in hani.shikaku do
		if inShikaku(s, x, z, 0) then
			inShikakuAny = true
			break
		end
	end
	if inShikakuAny then
		-- 狭めの岩の中なら、岩の縁から yoyu までだけ中
		for _, s in hani.sebame do
			if inSebame(s, x, z, 0) then
				local u, v = localOf(s, x, z)
				return math.min(s.hu - math.abs(u), s.hv - math.abs(v)) <= yoyu
			end
		end
		return true
	end
	-- 範囲の外は、範囲の縁（壁の区間）から yoyu まで
	return nearKabe(hani, x, z, yoyu + EPS)
end

-- 範囲の外の点を、範囲の縁から fuchi 内側（狭めの岩からも fuchi 離れた所）の一番近い点へ寄せる。中ならそのまま返す
function MichiShoheki.clamp(hani: TsukoHani, x: number, z: number, fuchi: number?): (number, number)
	local f = math.max(fuchi or 0, 0)
	if MichiShoheki.contains(hani, x, z, f) then
		return x, z
	end
	local push = f + 0.02
	local accept = math.max(f - 0.01, 0)
	local bestX, bestZ, best = x, z, math.huge
	local function consider(cx: number, cz: number)
		local dx, dz = cx - x, cz - z
		local d = dx * dx + dz * dz
		if d < best and MichiShoheki.contains(hani, cx, cz, accept) then
			bestX, bestZ, best = cx, cz, d
		end
	end
	-- 一番近い縁の上の点を、範囲の内側へ fuchi だけ入れた点
	for _, k in hani.kabe do
		local sx, sz = nearestOnSegment(x, z, { x = k.ax, z = k.az }, { x = k.bx, z = k.bz })
		consider(sx - k.nx * push, sz - k.nz * push)
	end
	-- 狭めの岩の縁から fuchi だけ外へ出した点
	for _, s in hani.sebame do
		local hu, hv = s.hu + push, s.hv + push
		local u, v = localOf(s, x, z)
		local cu, cv = math.clamp(u, -hu, hu), math.clamp(v, -hv, hv)
		consider(worldOf(s, hu, cv))
		consider(worldOf(s, -hu, cv))
		consider(worldOf(s, cu, hv))
		consider(worldOf(s, cu, -hv))
	end
	-- 四角を fuchi だけ縮めた中の一番近い点（出っ張った角の内側）
	for _, s in hani.shikaku do
		local hu, hv = s.hu - f, s.hv - f
		if hu >= 0 and hv >= 0 then
			local u, v = localOf(s, x, z)
			consider(worldOf(s, math.clamp(u, -hu, hu), math.clamp(v, -hv, hv)))
		end
	end
	if best < math.huge then
		return bestX, bestZ
	end
	-- 縁から fuchi 内側に点が無い（細すぎる）ときは、一番近い四角の中心
	for _, s in hani.shikaku do
		local dx, dz = s.x - x, s.z - z
		local d = dx * dx + dz * dz
		if d < best then
			bestX, bestZ, best = s.x, s.z, d
		end
	end
	return bestX, bestZ
end

-- 線分 (ax, az) → (bx, bz) が範囲の中だけを通り、狭めの岩にかからず、fuchi（省くと 0。負は 0）が正なら
-- 範囲の縁と狭めの岩から fuchi 以上離れているか
function MichiShoheki.segmentClear(
	hani: TsukoHani,
	ax: number,
	az: number,
	bx: number,
	bz: number,
	fuchi: number?
): boolean
	local f = math.max(fuchi or 0, 0)
	local length = distance(ax, az, bx, bz)
	if length < KUKAN_MIN then
		return MichiShoheki.contains(hani, ax, az, f)
	end
	local tolerance = KUKAN_MIN / length
	local intervals: { { number } } = {}
	for _, s in hani.shikaku do
		local t0, t1 = clipShikaku(s, ax, az, bx, bz, 0)
		if t0 and t1 then
			table.insert(intervals, { t0, t1 })
		end
	end
	table.sort(intervals, function(p, q)
		return p[1] < q[1]
	end)
	local covered = 0
	for _, interval in intervals do
		if interval[1] > covered + tolerance then
			return false
		end
		covered = math.max(covered, interval[2])
		if covered >= 1 - tolerance then
			break
		end
	end
	if covered < 1 - tolerance then
		return false
	end
	for _, s in hani.sebame do
		local t0, t1 = clipShikaku(s, ax, az, bx, bz, -f)
		if t0 and t1 and (t1 - t0) > tolerance then
			-- 縁をかすめるだけ（岩から fuchi の内を通らない）なら通れる
			local middle = (t0 + t1) / 2
			local mx, mz = ax + (bx - ax) * middle, az + (bz - az) * middle
			if f > 0 then
				if sebameKyori(s, mx, mz) < f - EPS then
					return false
				end
			elseif inSebame(s, mx, mz, 0) then
				return false
			end
		end
	end
	if f > 0 then
		local f2 = f * f
		local minX, maxX = math.min(ax, bx) - f, math.max(ax, bx) + f
		local minZ, maxZ = math.min(az, bz) - f, math.max(az, bz) + f
		for _, k in hani.kabe do
			if
				math.max(k.ax, k.bx) >= minX
				and math.min(k.ax, k.bx) <= maxX
				and math.max(k.az, k.bz) >= minZ
				and math.min(k.az, k.bz) <= maxZ
				and segmentSegment2(ax, az, bx, bz, k.ax, k.az, k.bx, k.bz) < f2 - EPS
			then
				return false
			end
		end
	end
	return true
end

-- 点を含む四角の番号
local function shikakuAt(hani: TsukoHani, x: number, z: number): { number }
	local result = {}
	for index, s in hani.shikaku do
		if inShikaku(s, x, z, 0) then
			table.insert(result, index)
		end
	end
	return result
end

-- from を含む四角から to を含む四角への、道のりの短い道の口の並び（from と to は含まない）。同じ四角か、たどれなければ空
local function kuchiNoNarabi(hani: TsukoHani, fx: number, fz: number, tx: number, tz: number, fuchi: number): { Point }
	local sources = shikakuAt(hani, fx, fz)
	local targets = shikakuAt(hani, tx, tz)
	local bestS, bestG, best = 0, 0, math.huge
	for _, i in sources do
		local a = hani.shikaku[i]
		for _, j in targets do
			local b = hani.shikaku[j]
			local cost = (if i == j then 0 else hani.michinori[i][j])
				+ distance(fx, fz, a.x, a.z)
				+ distance(b.x, b.z, tx, tz)
			if cost < best then
				bestS, bestG, best = i, j, cost
			end
		end
	end
	local result: { Point } = {}
	if bestS == 0 or bestS == bestG or best == math.huge then
		return result
	end
	local current = bestS
	for _ = 1, #hani.shikaku do
		local next = hani.tsugi[current][bestG]
		if next == 0 then
			break
		end
		local kuchi = hani.kuchi[current][next]
		local kx, kz = kuchi.x, kuchi.z
		if not MichiShoheki.contains(hani, kx, kz, fuchi) then
			kx, kz = MichiShoheki.clamp(hani, kx, kz, fuchi)
		end
		table.insert(result, { x = kx, z = kz })
		current = next
		if current == bestG then
			break
		end
	end
	return result
end

-- 落石の岩の並びの鍵（岩の並びの ID と位置。同じ並びなら同じ鍵）
local function fusagiKey(fusagi: { Shikaku }): string
	local parts = {}
	for _, s in fusagi do
		table.insert(parts, `{s.id}@{math.round(s.x * 100)},{math.round(s.z * 100)}`)
	end
	table.sort(parts)
	return table.concat(parts, "|")
end

-- 岩の並びの体の四角と、岩の並ぶ線。線は、岩の並びの真ん中を通る並ぶ向きの線を、岩の並びの端と、同じ落石地点の狭めの岩の
-- 外の端まで延ばしたもの（狭めの岩と落石の岩で、岩の並ぶ線の上の通れる幅を端から端まで塞ぐ）。hani が無ければ（道の障壁を
-- 置いていない）狭めの岩も無いので、岩の並びの端まで
local function iwaOf(hani: TsukoHani?, s: Shikaku): Iwa
	local lo, hi = -s.hu, s.hu
	for _, sebame in if hani then hani.sebame else {} do
		if sebame.ref == s.ref then
			for _, corner in cornersOf(sebame) do
				local u = localOf(s, corner.x, corner.z)
				lo = math.min(lo, u)
				hi = math.max(hi, u)
			end
		end
	end
	local ax, az = worldOf(s, lo, 0)
	local bx, bz = worldOf(s, hi, 0)
	return { f = s, ax = ax, az = az, bx = bx, bz = bz }
end

-- 岩の並びの一覧（hani があれば、岩の並びごとに1回だけ作る）
local function iwaListOf(hani: TsukoHani?, fusagi: { Shikaku }): { Iwa }
	local key = `iwa:{fusagiKey(fusagi)}`
	local cached = if hani then hani.kyasshu[key] else nil
	if cached then
		return cached
	end
	local list: { Iwa } = {}
	for _, s in fusagi do
		table.insert(list, iwaOf(hani, s))
	end
	if hani then
		hani.kyasshu[key] = list
	end
	return list
end

-- 線分 a → b が岩の線を越えるか。終わりが線の上なら越える。始まりが線の上なら、離れる向きへは越えない
local function senKoeru(ax: number, az: number, bx: number, bz: number, w: Iwa): boolean
	local ex, ez = w.bx - w.ax, w.bz - w.az
	local length = math.sqrt(ex * ex + ez * ez)
	if length < EPS then
		return false
	end
	local sa = (ex * (az - w.az) - ez * (ax - w.ax)) / length
	local sb = (ex * (bz - w.az) - ez * (bx - w.ax)) / length
	local function onLine(px: number, pz: number): boolean
		local along = ((px - w.ax) * ex + (pz - w.az) * ez) / length
		return along >= -EPS and along <= length + EPS
	end
	if math.abs(sb) <= EPS then
		return onLine(bx, bz)
	end
	if math.abs(sa) <= EPS or (sa > 0) == (sb > 0) then
		return false
	end
	local t = sa / (sa - sb)
	return onLine(ax + (bx - ax) * t, az + (bz - az) * t)
end

-- 線分 a → b が岩の並びにかかるか（岩の線を越えるか、岩の体の中を通る）。始まりか終わりが岩の体の中なら、体は見ずに
-- 線を越えるかだけを見る（体の中にいるデータの位置も、今いる側へは出られる）
local function iwaKakaru(iwa: { Iwa }, ax: number, az: number, bx: number, bz: number): boolean
	for _, w in iwa do
		if senKoeru(ax, az, bx, bz, w) then
			return true
		end
		local s = w.f
		if not inShikaku(s, ax, az, 0) and not inShikaku(s, bx, bz, 0) then
			local t0, t1 = clipShikaku(s, ax, az, bx, bz, 0)
			if t0 and t1 and (t1 - t0) * distance(ax, az, bx, bz) > KUKAN_MIN then
				return true
			end
		end
	end
	return false
end

-- 点が岩の体の中か（体の縁から fuchi まで）
local function iwaNoNaka(iwa: { Iwa }, x: number, z: number, fuchi: number): boolean
	for _, w in iwa do
		if inShikaku(w.f, x, z, -fuchi) then
			return true
		end
	end
	return false
end

-- 迂回路を探す図（岩の並びと fuchi ごとに1回だけ作る）。点は隣り合う四角の口（範囲の中へ fuchi だけ寄せる。kuchiNoNarabi と同じ）、
-- 同じ四角の中の2つの点は、岩の並びにかからなければまっすぐ結ぶ（四角は凸なので、結んだ線は四角の中を通る）
local function gurafuOf(hani: TsukoHani, fusagi: { Shikaku }, f: number): Gurafu
	local key = `gurafu:{f}:{fusagiKey(fusagi)}`
	local cached = hani.kyasshu[key]
	if cached then
		return cached
	end
	local iwa = iwaListOf(hani, fusagi)
	local list = hani.shikaku
	local n = #list
	local ten: { Ten } = {}
	local shikakuTen: { { number } } = table.create(n)
	for index = 1, n do
		shikakuTen[index] = {}
	end
	for i = 1, n do
		for j = i + 1, n do
			local kuchi = hani.kuchi[i][j]
			if kuchi then
				local kx, kz = kuchi.x, kuchi.z
				if not MichiShoheki.contains(hani, kx, kz, f) then
					kx, kz = MichiShoheki.clamp(hani, kx, kz, f)
				end
				local kyoten = {}
				local naka = {}
				for index, s in list do
					if inShikaku(s, kx, kz, 0) then
						table.insert(naka, index)
						if s.kind == "Kyoten" then
							table.insert(kyoten, s.ref)
						end
					end
				end
				table.insert(ten, { x = kx, z = kz, kyoten = kyoten, kinshi = iwaNoNaka(iwa, kx, kz, f) })
				for _, index in naka do
					table.insert(shikakuTen[index], #ten)
				end
			end
		end
	end
	local hen: { { Hen } } = table.create(#ten)
	for index = 1, #ten do
		hen[index] = {}
	end
	local seen: { [number]: boolean } = {}
	for index = 1, n do
		local members = shikakuTen[index]
		for p = 1, #members do
			local a = members[p]
			for q = p + 1, #members do
				local b = members[q]
				local pairId = math.min(a, b) * (#ten + 1) + math.max(a, b)
				if not seen[pairId] and not ten[a].kinshi and not ten[b].kinshi then
					seen[pairId] = true
					local ta, tb = ten[a], ten[b]
					if not iwaKakaru(iwa, ta.x, ta.z, tb.x, tb.z) then
						local d = distance(ta.x, ta.z, tb.x, tb.z)
						table.insert(hen[a], { to = b, d = d })
						table.insert(hen[b], { to = a, d = d })
					end
				end
			end
		end
	end
	local gurafu: Gurafu = { iwa = iwa, ten = ten, shikakuTen = shikakuTen, hen = hen }
	hani.kyasshu[key] = gurafu
	return gurafu
end

-- 決まりに岩の並びがあれば、迂回路を探す図。無ければ nil（今までの歩き）
local function gurafuOfKisei(hani: TsukoHani, kisei: Kisei?, f: number): Gurafu?
	if not kisei or #kisei.fusagi == 0 then
		return nil
	end
	return gurafuOf(hani, kisei.fusagi, f)
end

-- 図の上で、(fx, fz) から (gx, gz) への道のりの短い迂回路の点の並び（始まりと行き先は含まない）。始まりと行き先は範囲の中の点。
-- 通り抜けない拠点（tooranai）の中の点は、始まりと行き先のいる拠点でなければ通らない。始まりから行き先へ同じ四角の中で
-- 岩にかからずに行ければ空。迂回路が無ければ nil
local function michisujiOf(
	hani: TsukoHani,
	gurafu: Gurafu,
	fx: number,
	fz: number,
	gx: number,
	gz: number,
	tooranai: { [string]: boolean }?
): { Point }?
	local ten, iwa = gurafu.ten, gurafu.iwa
	local n = #ten
	local startNaka = shikakuAt(hani, fx, fz)
	local goalNaka = shikakuAt(hani, gx, gz)
	local yurusu: { [string]: boolean } = {}
	for _, naka in { startNaka, goalNaka } do
		for _, index in naka do
			local s = hani.shikaku[index]
			if s.kind == "Kyoten" then
				yurusu[s.ref] = true
			end
		end
	end
	local function tooreru(i: number): boolean
		local t = ten[i]
		if t.kinshi then
			return false
		end
		if tooranai then
			for _, ref in t.kyoten do
				if tooranai[ref] and not yurusu[ref] then
					return false
				end
			end
		end
		return true
	end
	local dist: { number } = table.create(n, math.huge)
	local prev: { number } = table.create(n, 0)
	local done: { boolean } = table.create(n, false)
	for _, index in startNaka do
		for _, i in gurafu.shikakuTen[index] do
			local t = ten[i]
			local d = distance(fx, fz, t.x, t.z)
			if d < dist[i] and tooreru(i) and not iwaKakaru(iwa, fx, fz, t.x, t.z) then
				dist[i] = d
				prev[i] = 0
			end
		end
	end
	local toGoal: { [number]: number } = {}
	for _, index in goalNaka do
		for _, i in gurafu.shikakuTen[index] do
			local t = ten[i]
			if toGoal[i] == nil and tooreru(i) and not iwaKakaru(iwa, t.x, t.z, gx, gz) then
				toGoal[i] = distance(t.x, t.z, gx, gz)
			end
		end
	end
	local best, last = math.huge, -1
	for _, index in startNaka do
		if table.find(goalNaka, index) and not iwaKakaru(iwa, fx, fz, gx, gz) then
			best, last = distance(fx, fz, gx, gz), 0
			break
		end
	end
	for _ = 1, n do
		local current, currentDist = 0, math.huge
		for i = 1, n do
			if not done[i] and dist[i] < currentDist then
				current, currentDist = i, dist[i]
			end
		end
		if current == 0 or currentDist >= best then
			break
		end
		done[current] = true
		local tail = toGoal[current]
		if tail and currentDist + tail < best then
			best, last = currentDist + tail, current
		end
		for _, item in gurafu.hen[current] do
			local next = item.to
			local total = currentDist + item.d
			if not done[next] and total < dist[next] and tooreru(next) then
				dist[next] = total
				prev[next] = current
			end
		end
	end
	if last < 0 then
		return nil
	end
	local result: { Point } = {}
	local i = last
	while i > 0 do
		table.insert(result, 1, { x = ten[i].x, z = ten[i].z })
		i = prev[i]
	end
	return result
end

-- 狭めの岩の角（岩の中の座標の向き）
local KADO = { { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } }

-- (fx, fz) から (px, pz) へまっすぐ行くと狭めの岩（縁から fuchi と MAWARI_YOYU まで）にかかるときに、岩を回って先に
-- 向かう点。落石地点は道の曲がり角にあり、狭めの岩は曲がり角で重なる2本の道の帯の中をさえぎるので、帯の中でもまっすぐ
-- 行けないことがある（#129 の 10/22 の Studio で、九十九折りの道の R3 と風魔の本陣の間で上忍が止まった）。
-- 岩の間の通り道の中ほどか、さえぎる岩の角（縁から fuchi と MAWARI_YOYU だけ外）のうち、ここからも (px, pz) へも
-- まっすぐ行ける、道のりの短い点。無ければ、ここからまっすぐ行ける岩の角のうち道のりの短い点（着いたら次の角を回る）。
-- 岩にかからないか、向かえる点が無ければ nil。落石の岩の並び（ochiIwa）を渡すと、その並びにかかる線と、体の中の点は使わない
local function sebameMawari(
	hani: TsukoHani,
	fx: number,
	fz: number,
	px: number,
	pz: number,
	f: number,
	ochiIwa: { Iwa }?
): (number?, number?)
	local yoyu = f + MAWARI_YOYU
	local iwa: { Shikaku } = {}
	for _, s in hani.sebame do
		if clipShikaku(s, fx, fz, px, pz, -yoyu) then
			table.insert(iwa, s)
		end
	end
	if #iwa == 0 then
		return nil, nil
	end
	local function tooreru(ax: number, az: number, bx: number, bz: number): boolean
		return MichiShoheki.segmentClear(hani, ax, az, bx, bz, f)
			and (ochiIwa == nil or not iwaKakaru(ochiIwa, ax, az, bx, bz))
	end
	local function mukaeru(x: number, z: number): boolean
		return distance(fx, fz, x, z) >= KUKAN_MIN
			and MichiShoheki.contains(hani, x, z, f)
			and (ochiIwa == nil or not iwaNoNaka(ochiIwa, x, z, f))
			and tooreru(fx, fz, x, z)
	end
	local bestX: number?, bestZ: number?, best = nil, nil, math.huge
	for _, kuchi in hani.sebameKuchi do
		local cost = distance(fx, fz, kuchi.x, kuchi.z) + distance(kuchi.x, kuchi.z, px, pz)
		if cost < best and mukaeru(kuchi.x, kuchi.z) and tooreru(kuchi.x, kuchi.z, px, pz) then
			bestX, bestZ, best = kuchi.x, kuchi.z, cost
		end
	end
	if bestX and bestZ then
		return bestX, bestZ
	end
	local tochuX: number?, tochuZ: number?, tochu = nil, nil, math.huge
	for _, s in iwa do
		for _, kado in KADO do
			local cx, cz = worldOf(s, kado[1] * (s.hu + yoyu), kado[2] * (s.hv + yoyu))
			local cost = distance(fx, fz, cx, cz) + distance(cx, cz, px, pz)
			if (cost < best or cost < tochu) and mukaeru(cx, cz) then
				if tooreru(cx, cz, px, pz) then
					if cost < best then
						bestX, bestZ, best = cx, cz, cost
					end
				elseif cost < tochu then
					tochuX, tochuZ, tochu = cx, cz, cost
				end
			end
		end
	end
	if bestX and bestZ then
		return bestX, bestZ
	end
	return tochuX, tochuZ
end

-- 落石の岩の並びがあるときの次の点（nextPoint の続き）。行き先へまっすぐ行ければ行き先、行けなければ迂回路（michisujiOf）の
-- 口のうち、まっすぐ行ける一番先の口（見るのは先の3つまで。今までと同じ）。一番手前の口が狭めの岩にさえぎられていれば岩を回る。
-- 迂回路が無ければ今の位置（岩へ向かって押し付けない）
local function iwaNextPoint(
	hani: TsukoHani,
	gurafu: Gurafu,
	fx: number,
	fz: number,
	gx: number,
	gz: number,
	f: number,
	tooranai: { [string]: boolean }?
): (number, number)
	local iwa = gurafu.iwa
	local function mieru(x: number, z: number): boolean
		return MichiShoheki.segmentClear(hani, fx, fz, x, z, f) and not iwaKakaru(iwa, fx, fz, x, z)
	end
	if mieru(gx, gz) then
		return gx, gz
	end
	local narabi = michisujiOf(hani, gurafu, fx, fz, gx, gz, tooranai)
	if not narabi then
		return fx, fz
	end
	if #narabi == 0 then
		local x, z = sebameMawari(hani, fx, fz, gx, gz, f, iwa)
		if x and z then
			return x, z
		end
		return gx, gz
	end
	for k = math.min(#narabi, 3), 2, -1 do
		local kuchi = narabi[k]
		if mieru(kuchi.x, kuchi.z) then
			return kuchi.x, kuchi.z
		end
	end
	local first = narabi[1]
	if not mieru(first.x, first.z) then
		local x, z = sebameMawari(hani, fx, fz, first.x, first.z, f, iwa)
		if x and z then
			return x, z
		end
	end
	return first.x, first.z
end

-- 個体が (fx, fz) から (tx, tz) へ向かうときに、次に歩く点。範囲の外にいれば、まず範囲の中の一番近い点へ戻る
-- （縁や岩から fuchi の内に立っていて寄せる先が近ければ、同じ向きに YOSE_MIN 先の点へ。#181）。
-- 行き先が範囲の外なら範囲の中へ寄せる。まっすぐ行けなければ、道のりの短い道の口のうち、まっすぐ行ける一番先の口
-- （見るのは先の3つまで）。一番手前の口も狭めの岩にさえぎられていれば、岩を回る点（sebameMawari）。
-- 決まり kisei に落石の岩の並びがあれば、岩の並びを除いた迂回路をたどり、迂回路も無ければ今の位置を返す（iwaNextPoint）
function MichiShoheki.nextPoint(
	hani: TsukoHani,
	fx: number,
	fz: number,
	tx: number,
	tz: number,
	fuchi: number?,
	kisei: Kisei?
): (number, number)
	local f = fuchi or 0
	local gurafu = gurafuOfKisei(hani, kisei, f)
	if not MichiShoheki.contains(hani, fx, fz, f) then
		local cx, cz = MichiShoheki.clamp(hani, fx, fz, f)
		local yose = distance(fx, fz, cx, cz)
		-- 縁や岩から fuchi のわずかに内に立っていて、寄せる先が今の位置と変わらなければ、寄せずに先へ進む
		-- （寄せる先へ向かうだけでは動けない）
		if yose >= KUKAN_MIN then
			-- 範囲の中（縁や岩から fuchi の内）に立っていて寄せる先が YOSE_MIN より近ければ、同じ向きに YOSE_MIN 先の点へ寄せる
			-- （#181。Humanoid:MoveTo は近すぎる点へは歩き出さず、次の判断でも同じ寄せる先を返して止まり続ける）。延ばした先が
			-- 縁や岩から fuchi の内か、まっすぐ行けないか、落石の岩の並びにかかれば、今までどおり寄せる先へ
			if yose < YOSE_MIN and MichiShoheki.contains(hani, fx, fz, 0) then
				local ex, ez = fx + (cx - fx) / yose * YOSE_MIN, fz + (cz - fz) / yose * YOSE_MIN
				if
					MichiShoheki.contains(hani, ex, ez, f)
					and MichiShoheki.segmentClear(hani, fx, fz, ex, ez, 0)
					and not (gurafu and iwaKakaru(gurafu.iwa, fx, fz, ex, ez))
				then
					return ex, ez
				end
			end
			return cx, cz
		end
	end
	local gx, gz = MichiShoheki.clamp(hani, tx, tz, f)
	if gurafu and kisei then
		return iwaNextPoint(hani, gurafu, fx, fz, gx, gz, f, kisei.tooranai)
	end
	if MichiShoheki.segmentClear(hani, fx, fz, gx, gz, f) then
		return gx, gz
	end
	local narabi = kuchiNoNarabi(hani, fx, fz, gx, gz, f)
	if #narabi == 0 then
		-- 同じ四角の中で狭めの岩にさえぎられるときは、岩の間の通り道の中ほどか岩の角を通る
		local x, z = sebameMawari(hani, fx, fz, gx, gz, f)
		if x and z then
			return x, z
		end
		return gx, gz
	end
	for k = math.min(#narabi, 3), 2, -1 do
		local kuchi = narabi[k]
		if MichiShoheki.segmentClear(hani, fx, fz, kuchi.x, kuchi.z, f) then
			return kuchi.x, kuchi.z
		end
	end
	local first = narabi[1]
	if not MichiShoheki.segmentClear(hani, fx, fz, first.x, first.z, f) then
		-- 曲がり角の落石地点で隣の道の帯に入ると、一番手前の口（帯の先の端）が狭めの岩の向こうになる
		local x, z = sebameMawari(hani, fx, fz, first.x, first.z, f)
		if x and z then
			return x, z
		end
	end
	return first.x, first.z
end

-- 線分 (ax, az) → (bx, bz) が、越えられない四角のどれかに入る一番手前の t（0〜1）。入らなければ nil。
-- 始まりの点がもう中にある四角は見ない（岩が落ちてきた所にいても、出て行くのは止めない）。終わりの点が四角の外で、四角の中を
-- 通る長さが KUKAN_MIN 以下（岩の並びの角をかすめるだけ）の四角も見ない。aruku が使う（道の障壁を置いているときも置いて
-- いないときも）。行けるか（tsujiru）・次の点（nextPoint の迂回路と行き先を見通せるか）・位置を写してよいか（iwaKakaru）は
-- 角をかすめるだけの線分を岩にかからないとみなすので、歩きもそこで止めない（#114。止めると、行けるとされたまま角の手前で
-- 止まり続けた）
local function fusagiTKasume(fusagi: { Shikaku }, ax: number, az: number, bx: number, bz: number): number?
	local length = distance(ax, az, bx, bz)
	local best: number? = nil
	for _, s in fusagi do
		if inShikaku(s, ax, az, 0) then
			continue
		end
		local t0, t1 = clipShikaku(s, ax, az, bx, bz, 0)
		if t0 and t1 and (inShikaku(s, bx, bz, 0) or (t1 - t0) * length > KUKAN_MIN) and (best == nil or t0 < best) then
			best = t0
		end
	end
	return best
end

-- 個体として出ていない上忍のデータの位置を、(fx, fz) から (tx, tz) へ kyori だけ歩かせる（#129 の PM判断 2026-10-21 22:20。
-- 見ていない間だけ道を無視しない）。hani があれば、個体と同じ次の点（nextPoint。縁から fuchi 内側）をたどって壁を回り込み、
-- 範囲の中から範囲の外を横切る区間へは進まない（範囲の外にいれば、まず範囲の中へ戻る）。行き先は範囲の中へ寄せ、
-- 越えられない四角（kisei の fusagi。落石の岩の並び）の手前 FUSAGI_MAE で止まる（角をかすめるだけなら止まらない。nextPoint・
-- tsujiru と同じ見方）。hani が無ければ (tx, tz) へまっすぐ歩き、
-- kisei の岩の並びがあれば、岩の体の手前 FUSAGI_MAE で止まり（角をかすめるだけなら止まらない。tsujiru と同じ見方）、岩の体の中
-- からも岩の線を越えて向こうへは出ない（迂回路は探さない。#114 の PM判断 2026-10-27 11:46 の4）。hani があり kisei に岩の並びがあれば、次の点は岩の並びを除いた迂回路をたどり、迂回路も無ければその場にとどまる（#129 の PM判断
-- 2026-10-22 09:45。岩の手前で待ち続けない）。行き先から tomari の距離まで、まっすぐ見通せる所（岩の並びにもかからない所）で
-- 近づいたら着いたとする（壁越しに近いだけでは着かない）。歩いた後の位置と、着いたか、余った距離（着いたときに使わなかった距離）を返す
function MichiShoheki.aruku(
	hani: TsukoHani?,
	fx: number,
	fz: number,
	tx: number,
	tz: number,
	kyori: number,
	tomari: number?,
	fuchi: number?,
	kisei: Kisei?
): (number, number, boolean, number)
	local stop = math.max(tomari or 0, 0)
	local rest = math.max(kyori, 0)
	if not hani then
		-- 道の障壁を置いていない。まっすぐ歩き、kisei の岩の並びがあれば越えない（#114 の PM判断 2026-10-27 11:46 の4）
		local fusagi = if kisei and #kisei.fusagi > 0 then kisei.fusagi else nil
		local nashiIwa = if fusagi then iwaListOf(nil, fusagi) else nil
		local gap = distance(fx, fz, tx, tz)
		local remaining = gap - stop
		if remaining <= EPS then
			-- 行き先との間に岩の並びがあれば、近くても着いたとしない
			if nashiIwa and iwaKakaru(nashiIwa, fx, fz, tx, tz) then
				return fx, fz, false, 0
			end
			return fx, fz, true, rest
		end
		local ux, uz = (tx - fx) / gap, (tz - fz) / gap
		local tsuku = rest >= remaining - EPS
		local step = if tsuku then remaining else rest
		local ex, ez = fx + ux * rest, fz + uz * rest
		if tsuku then
			ex, ez = tx - ux * stop, tz - uz * stop
		end
		if fusagi and nashiIwa then
			-- 岩の体へ入る一歩は、岩の体の手前 FUSAGI_MAE で止める（角をかすめるだけなら止めない。tsujiru と同じ見方）
			local t = fusagiTKasume(fusagi, fx, fz, ex, ez)
			if t then
				local mae = math.max(step * t - FUSAGI_MAE, 0)
				return fx + ux * mae, fz + uz * mae, false, 0
			end
			-- 岩の体の中から、岩の線を越えて向こうへは出ない（今いる側へは出られる）
			if iwaKakaru(nashiIwa, fx, fz, ex, ez) then
				return fx, fz, false, 0
			end
		end
		if tsuku then
			-- 着く位置から行き先までの間に岩の並びがあれば、着く位置まで歩いても着いたとしない
			if nashiIwa and iwaKakaru(nashiIwa, ex, ez, tx, tz) then
				return ex, ez, false, 0
			end
			return ex, ez, true, math.max(rest - remaining, 0)
		end
		return ex, ez, false, 0
	end
	local f = fuchi or 0
	local fusagi = if kisei then kisei.fusagi else nil
	local ochiIwa = if fusagi and #fusagi > 0 then iwaListOf(hani, fusagi) else nil
	local gx, gz = MichiShoheki.clamp(hani, tx, tz, f)
	local cx, cz = fx, fz
	for _ = 1, ARUKU_MAX do
		-- 前の歩きが行き先の KUKAN_MIN より手前で終わっていても着いたとする（次の点が近すぎて歩けず、止まったままにしない）
		if
			distance(cx, cz, gx, gz) <= stop + KUKAN_MIN
			and MichiShoheki.segmentClear(hani, cx, cz, gx, gz, 0)
			and not (ochiIwa and iwaKakaru(ochiIwa, cx, cz, gx, gz))
		then
			return cx, cz, true, rest
		end
		if rest <= EPS then
			break
		end
		local nx, nz = MichiShoheki.nextPoint(hani, cx, cz, gx, gz, f, kisei)
		local d = distance(cx, cz, nx, nz)
		if d < KUKAN_MIN then
			break
		end
		if MichiShoheki.contains(hani, cx, cz, 0) and not MichiShoheki.segmentClear(hani, cx, cz, nx, nz, 0) then
			break
		end
		local toGoal = distance(nx, nz, gx, gz) < KUKAN_MIN
		local limit = if toGoal then math.max(d - stop, 0) else d
		local step = math.min(rest, limit)
		local ux, uz = (nx - cx) / d, (nz - cz) / d
		if fusagi then
			-- 岩の体へ入る一歩は手前 FUSAGI_MAE で止める（角をかすめるだけなら止めない。nextPoint・tsujiru と同じ見方）
			local t = fusagiTKasume(fusagi, cx, cz, cx + ux * step, cz + uz * step)
			if t then
				local mae = math.max(step * t - FUSAGI_MAE, 0)
				return cx + ux * mae, cz + uz * mae, false, 0
			end
		end
		if step >= d - EPS then
			-- 次の点まで歩き切ったら、計算の誤差を残さずその点に立つ
			cx, cz = nx, nz
		else
			cx, cz = cx + ux * step, cz + uz * step
		end
		rest -= step
		if toGoal and step >= limit - EPS then
			return cx, cz, true, rest
		end
	end
	return cx, cz, false, 0
end

-- (fx, fz) から (tx, tz) へ、決まり kisei の歩き（nextPoint と同じ）で行けるか。岩の並びが無ければ true（今までどおり）。
-- 範囲の外の点は nextPoint と同じく中へ寄せてから見る。行き先へまっすぐ行けるか、迂回路があれば true。
-- hani が無ければ（道の障壁を置いていない）、まっすぐの線分が岩の並びにかからなければ true（迂回路は探さない。aruku と同じ。
-- #114 の PM判断 2026-10-27 11:46 の4）
function MichiShoheki.tsujiru(
	hani: TsukoHani?,
	fx: number,
	fz: number,
	tx: number,
	tz: number,
	fuchi: number?,
	kisei: Kisei?
): boolean
	if not hani then
		return not MichiShoheki.iwaKakaru(nil, fx, fz, tx, tz, kisei)
	end
	local f = fuchi or 0
	local gurafu = gurafuOfKisei(hani, kisei, f)
	if not gurafu or not kisei then
		return true
	end
	local cx, cz = fx, fz
	if not MichiShoheki.contains(hani, cx, cz, f) then
		local kx, kz = MichiShoheki.clamp(hani, cx, cz, f)
		if distance(cx, cz, kx, kz) >= KUKAN_MIN then
			if iwaKakaru(gurafu.iwa, cx, cz, kx, kz) then
				return false
			end
			cx, cz = kx, kz
		end
	end
	local gx, gz = MichiShoheki.clamp(hani, tx, tz, f)
	if MichiShoheki.segmentClear(hani, cx, cz, gx, gz, f) and not iwaKakaru(gurafu.iwa, cx, cz, gx, gz) then
		return true
	end
	return michisujiOf(hani, gurafu, cx, cz, gx, gz, kisei.tooranai) ~= nil
end

-- (x, z) から、決まり kisei の岩の並びを越えず、ほかの拠点の中を通らずに向かえる拠点と、その中心までの道のり（方針の判断の
-- 測り始め。Hoshin の上忍の hashi）。岩の並びが無いか、(x, z) が拠点の中なら nil（今までの測り方のまま）
function MichiShoheki.hashiOf(
	hani: TsukoHani,
	x: number,
	z: number,
	fuchi: number?,
	kisei: Kisei?
): { [string]: number }?
	local f = fuchi or 0
	local gurafu = gurafuOfKisei(hani, kisei, f)
	if not gurafu then
		return nil
	end
	local fx, fz = x, z
	local startNaka = shikakuAt(hani, fx, fz)
	if #startNaka == 0 then
		fx, fz = MichiShoheki.clamp(hani, fx, fz, f)
		startNaka = shikakuAt(hani, fx, fz)
	end
	local centers: { [string]: Point } = {}
	for _, s in hani.shikaku do
		if s.kind == "Kyoten" then
			centers[s.ref] = { x = s.x, z = s.z }
		end
	end
	for _, index in startNaka do
		if hani.shikaku[index].kind == "Kyoten" then
			return nil
		end
	end
	local ten, iwa = gurafu.ten, gurafu.iwa
	local n = #ten
	local dist: { number } = table.create(n, math.huge)
	local done: { boolean } = table.create(n, false)
	for _, index in startNaka do
		for _, i in gurafu.shikakuTen[index] do
			local t = ten[i]
			local d = distance(fx, fz, t.x, t.z)
			if d < dist[i] and not t.kinshi and not iwaKakaru(iwa, fx, fz, t.x, t.z) then
				dist[i] = d
			end
		end
	end
	local result: { [string]: number } = {}
	for _ = 1, n do
		local current, currentDist = 0, math.huge
		for i = 1, n do
			if not done[i] and dist[i] < currentDist then
				current, currentDist = i, dist[i]
			end
		end
		if current == 0 then
			break
		end
		done[current] = true
		local t = ten[current]
		if #t.kyoten > 0 then
			-- 拠点に入った。その拠点の中心までの道のりを残し、先へは進まない
			for _, ref in t.kyoten do
				local center = centers[ref]
				local total = currentDist + distance(t.x, t.z, center.x, center.z)
				if total < (result[ref] or math.huge) then
					result[ref] = total
				end
			end
			continue
		end
		for _, item in gurafu.hen[current] do
			local next = item.to
			local total = currentDist + item.d
			if not done[next] and total < dist[next] and not ten[next].kinshi then
				dist[next] = total
			end
		end
	end
	return result
end

-- 線分 (ax, az) → (bx, bz) が、決まり kisei の落石の岩の並びにかかるか（岩の線を越えるか、岩の体の中を通る）。
-- 岩の並びが無ければ false。hani が無ければ（道の障壁を置いていない）、岩の線は岩の並びの端まで
function MichiShoheki.iwaKakaru(
	hani: TsukoHani?,
	ax: number,
	az: number,
	bx: number,
	bz: number,
	kisei: Kisei?
): boolean
	if not kisei or #kisei.fusagi == 0 then
		return false
	end
	return iwaKakaru(iwaListOf(hani, kisei.fusagi), ax, az, bx, bz)
end

-- 線分 (ax, az) → (bx, bz) が、決まり kisei の落石の岩の線を越えるか（岩の並びの向こう側へ出たか。岩をすり抜けたかの記録に使う）。
-- 岩の並びが無ければ false。hani が無ければ（道の障壁を置いていない）、岩の線は岩の並びの端まで
function MichiShoheki.iwaKoeru(hani: TsukoHani?, ax: number, az: number, bx: number, bz: number, kisei: Kisei?): boolean
	if not kisei or #kisei.fusagi == 0 then
		return false
	end
	for _, w in iwaListOf(hani, kisei.fusagi) do
		if senKoeru(ax, az, bx, bz, w) then
			return true
		end
	end
	return false
end

-- 道筋の 1 区間。範囲の中の点 (sx, sz) から範囲の中の点 (tx, tz) までの間に挟む点の並び（両端は含まない）と、岩の並びを
-- 除いた迂回路に替えたか。まっすぐ行けない区間には、道のりの短い道の口を挟む（まっすぐ行ける口は飛ばす）。図 gurafu
-- （岩の並び）を渡すと、その道筋（始まり → 挟んだ口 → 行き先の全部）が岩の並びにかかるときだけ、岩の並びを除いた迂回路
-- （上忍の歩きと同じ図。michisujiOf）に替える。かからないか迂回路が無ければ、今までの道筋のまま（替えたかは false）。
-- route（部隊のデータ）と nextPointUkai（付いてくる人物の歩き）が同じ見方で使う（#334）
local function kukanOf(
	hani: TsukoHani,
	sx: number,
	sz: number,
	tx: number,
	tz: number,
	f: number,
	gurafu: Gurafu?,
	tooranai: { [string]: boolean }?
): ({ Point }, boolean)
	local result: { Point } = {}
	local cx, cz = sx, sz
	-- 今の点から narabi（最後が行き先）をたどる道筋を足す。miru でまっすぐ行ける一番先の点まで飛ばす
	local function tadoru(narabi: { Point }, miru: (ax: number, az: number, bx: number, bz: number) -> boolean)
		local k = 1
		while k < #narabi do
			local reach = k
			for candidate = #narabi, k + 1, -1 do
				local p = narabi[candidate]
				if miru(cx, cz, p.x, p.z) then
					reach = candidate
					break
				end
			end
			if reach == #narabi then
				break
			end
			local p = narabi[reach]
			table.insert(result, { x = p.x, z = p.z })
			cx, cz = p.x, p.z
			k = reach + 1
		end
	end
	local function mieru(ax: number, az: number, bx: number, bz: number): boolean
		return MichiShoheki.segmentClear(hani, ax, az, bx, bz, f)
	end
	if not mieru(cx, cz, tx, tz) then
		local narabi = kuchiNoNarabi(hani, cx, cz, tx, tz, f)
		table.insert(narabi, { x = tx, z = tz })
		tadoru(narabi, mieru)
	end
	if not gurafu then
		return result, false
	end
	-- 今までの道筋（sx, sz → 足した口 → 行き先）が岩の並びにかかるか
	local iwa = gurafu.iwa
	local kakaru = false
	local px, pz = sx, sz
	for _, p in result do
		kakaru = kakaru or iwaKakaru(iwa, px, pz, p.x, p.z)
		px, pz = p.x, p.z
	end
	kakaru = kakaru or iwaKakaru(iwa, px, pz, tx, tz)
	local ukai = if kakaru then michisujiOf(hani, gurafu, sx, sz, tx, tz, tooranai) else nil
	if not ukai then
		return result, false
	end
	table.clear(result)
	cx, cz = sx, sz
	local narabi = table.clone(ukai)
	table.insert(narabi, { x = tx, z = tz })
	tadoru(narabi, function(ax: number, az: number, bx: number, bz: number): boolean
		return mieru(ax, az, bx, bz) and not iwaKakaru(iwa, ax, az, bx, bz)
	end)
	return result, true
end

-- 部隊のデータの道筋（points の順にたどる）を、(fx, fz) から範囲の中だけを通る道筋に直す。範囲の外の点は中へ寄せ、
-- まっすぐ行けない区間には、道のりの短い道の口を挟む（まっすぐ行ける口は飛ばす）。返す道筋は (fx, fz) を含まない。
-- 決まり kisei に落石の岩の並びがあれば（#334。目的地を差し替えた部隊が、落とされた岩の手前で止まり続けないように）、
-- 今までの道筋が岩の並びにかかる区間だけ、岩の並びを除いた迂回路（上忍の歩きと同じ図。michisujiOf）に替える。迂回路が
-- 無ければ今までの道筋のまま（岩の手前で止まる）。岩にかからない区間と、kisei を渡さないか岩の並びが空のときは、
-- 今までと同じ値を返す（区間ごとの見方は kukanOf）
function MichiShoheki.route(
	hani: TsukoHani,
	fx: number,
	fz: number,
	points: { Point },
	fuchi: number?,
	kisei: Kisei?
): { Point }
	local f = fuchi or 0
	local gurafu = gurafuOfKisei(hani, kisei, f)
	local result: { Point } = {}
	local cx, cz = fx, fz
	if not MichiShoheki.contains(hani, cx, cz, f) then
		cx, cz = MichiShoheki.clamp(hani, cx, cz, f)
		table.insert(result, { x = cx, z = cz })
	end
	for _, point in points do
		local tx, tz = MichiShoheki.clamp(hani, point.x, point.z, f)
		local naka = kukanOf(hani, cx, cz, tx, tz, f, gurafu, if kisei then kisei.tooranai else nil)
		for _, p in naka do
			table.insert(result, p)
		end
		table.insert(result, { x = tx, z = tz })
		cx, cz = tx, tz
	end
	return result
end

-- 岩を迂回する歩きの次の点（#334。付いてくる人物と同行する首領。落とされた岩の手前で止まり続けないように）。
-- 今までの次の点（決まりを渡さない nextPoint）を基にして、今の位置から行き先までの今までの道筋の全部（route と同じ見方。
-- kukanOf）が、決まり kisei の落石の岩の並びにかかり、岩の並びを除いた迂回路があるときだけ、迂回路の次の点（上忍の歩きと
-- 同じ iwaNextPoint）に替える。岩の並びが無い・道筋が岩にかからない・迂回路が無い・範囲の外から中へ戻る途中のときは、
-- 今までの次の点と同じ値を返す（岩の無い戦場と、岩にかからない歩きを変えない）。道筋の全部を見るので、迂回の途中で
-- 今までの道筋へ戻って岩へ引き返すことは無い（今までの道筋が岩にかからなくなった所から先は、今までの歩き）
function MichiShoheki.nextPointUkai(
	hani: TsukoHani,
	fx: number,
	fz: number,
	tx: number,
	tz: number,
	fuchi: number?,
	kisei: Kisei?
): (number, number)
	local x, z = MichiShoheki.nextPoint(hani, fx, fz, tx, tz, fuchi)
	local f = fuchi or 0
	local gurafu = gurafuOfKisei(hani, kisei, f)
	if not gurafu or not kisei then
		return x, z
	end
	if not MichiShoheki.contains(hani, fx, fz, f) then
		-- 範囲の外（縁や岩から fuchi の内）から中へ戻る一歩は、今までどおり（nextPoint の寄せ）
		local cx, cz = MichiShoheki.clamp(hani, fx, fz, f)
		if distance(fx, fz, cx, cz) >= KUKAN_MIN then
			return x, z
		end
	end
	local gx, gz = MichiShoheki.clamp(hani, tx, tz, f)
	local _, kaeta = kukanOf(hani, fx, fz, gx, gz, f, gurafu, kisei.tooranai)
	if not kaeta then
		return x, z
	end
	return iwaNextPoint(hani, gurafu, fx, fz, gx, gz, f, kisei.tooranai)
end

-- 落石の岩の並びの鍵（岩の並びの ID と位置を並べた文字列。同じ並びなら同じ鍵、岩が無ければ空）。岩が落ちた・消えたを、
-- 前の鍵と比べて知るのに使う（#334。岩を迂回する道筋を引き直すきっかけ）
function MichiShoheki.fusagiKagiOf(fusagi: { Shikaku }): string
	return fusagiKey(fusagi)
end

-- 範囲の四角のうち、つながりとして作っていない重なり（近道）。拠点の外で重なる別のつながりの道どうしと、
-- 両端でない拠点の四角に入る道を、「四角 ID と四角 ID」の文で返す
function MichiShoheki.chikamichiOf(hani: TsukoHani): { string }
	local result = {}
	local list = hani.shikaku
	for i = 1, #list do
		for j = i + 1, #list do
			local a, b = list[i], list[j]
			if a.kind == "Michi" and b.kind == "Michi" and a.ref ~= b.ref then
				local polygon = clipPolygon(cornersOf(a), b)
				local area, centroid = areaAndCentroid(polygon)
				if area >= KASANARI_MIN and centroid then
					-- 重なりが拠点の四角の中に収まっていれば、拠点の中での重なりなので近道ではない
					local inside = false
					for _, k in list do
						if k.kind == "Kyoten" then
							local rest = clipPolygon(polygon, k)
							local restArea = areaAndCentroid(rest)
							if restArea >= area - KASANARI_MIN then
								inside = true
								break
							end
						end
					end
					if not inside then
						table.insert(result, `{a.id} と {b.id}`)
					end
				end
			elseif (a.kind == "Michi" and b.kind == "Kyoten") or (a.kind == "Kyoten" and b.kind == "Michi") then
				local michi, kyoten = if a.kind == "Michi" then a else b, if a.kind == "Michi" then b else a
				local ends = string.split(michi.ref, "-")
				if not table.find(ends, kyoten.ref) then
					local area = MichiShoheki.kasanariOf(michi, kyoten)
					if area >= KASANARI_MIN then
						table.insert(result, `{michi.id} と {kyoten.id}`)
					end
				end
			end
		end
	end
	return result
end

-- 岩の並ぶ線（(x, z) を通り、向き (acrossX, acrossZ)）の上で、通れる範囲が (x, z) から両側へどこまで続くか
-- （狭めの岩を除いた長さ。範囲の外へ出たところで止める）。落石の岩で塞げるかを確かめるのに使う
function MichiShoheki.habaAlong(
	hani: TsukoHani,
	x: number,
	z: number,
	acrossX: number,
	acrossZ: number
): (number, number)
	local result = {}
	for _, side in { 1, -1 } do
		local reach = 0
		local t = 0
		while t <= 400 do
			if not MichiShoheki.contains(hani, x + acrossX * side * t, z + acrossZ * side * t, 0) then
				break
			end
			reach = t
			t += 0.25
		end
		table.insert(result, reach)
	end
	return result[1], result[2]
end

local function kiteiBuhinSettei(): BuhinSettei
	local c = Config.MichiShoheki
	return { Takasa = c.Takasa, Atsusa = c.Atsusa, KabeNagasa = c.KabeNagasa }
end

-- 壁の区間を、長さ KabeNagasa 以下の等しい長さの部品に分ける（出っ張った角で延ばした分を含む）。部品は、縁から外側へ
-- 厚み Atsusa の板を地面から面の高さ men まで切り立たせ、その上に、長さの向きに寝かせた直径 Atsusa の円柱を、軸を面の上の端に
-- 合わせて載せる（#129 の PM判断 2026-10-22 11:45。上が平らな高さ 13 の柵は、高さ 5 の台の上から跳ぶと 20 回とも上に乗れ、
-- 立って跳び直せた。落石の岩（#114）と同じく面を切り立たせて上に丸い頂を載せ、面の高さは台の上から跳んだ体が頂に乗り上げない
-- Takasa にする。Config.luau の MichiShoheki 節）。
-- - 頂の直径は壁の厚みと同じなので、板の上の平らな面は頂に覆われて残らず、頂は壁の厚みの外（通れる範囲の側）へ出ない
-- - 面の高さは、柵は Takasa、岩壁は Takasa に段を足して部品ごとに少し変える（一番低い部品が Takasa）
-- settei を省くと Config.luau の MichiShoheki 節の値
function MichiShoheki.kabeBuhinOf(hani: TsukoHani, settei: BuhinSettei?): { KabeBuhin }
	local s = settei or kiteiBuhinSettei()
	local result: { KabeBuhin } = {}
	local count = 0
	for _, kabe in hani.kabe do
		local dx, dz = kabe.bx - kabe.ax, kabe.bz - kabe.az
		local length = math.sqrt(dx * dx + dz * dz)
		if length < BUHIN_KUKAN_MIN then
			continue
		end
		local ux, uz = dx / length, dz / length
		local fromT, toT = -kabe.nobashiA, length + kabe.nobashiB
		local pieces = math.max(1, math.ceil((toT - fromT) / s.KabeNagasa))
		local step = (toT - fromT) / pieces
		for k = 0, pieces - 1 do
			local middle = fromT + step * (k + 0.5)
			count += 1
			local men = s.Takasa
			if kabe.kind == "Iwakabe" then
				men += ((count * 7) % IWA_TAKASA_KAZU) * IWA_TAKASA_STEP
			end
			table.insert(result, {
				kind = kabe.kind,
				bango = count,
				x = kabe.ax + ux * middle + kabe.nx * s.Atsusa / 2,
				z = kabe.az + uz * middle + kabe.nz * s.Atsusa / 2,
				ux = ux,
				uz = uz,
				nagasa = step,
				atsusa = s.Atsusa,
				men = men,
				itadaki = s.Atsusa,
				ue = men + s.Atsusa / 2,
				shikaku = kabe.shikaku,
			})
		end
	end
	return result
end

-- 壁の部品の端の見た目の延ばし方（見た目だけ。当たり判定の形は kabeBuhinOf のまま扱う）。
-- 部品の端が別の部品の横の面に突き当たる所（拠点の門の脇・角、足場の角）は、端の面が相手の面とほぼ同じ面に重なってちらつく。
-- L 字に突き当たり合う 2 つは、片方の端を相手の面より dashi だけ前へ出し、もう片方の端を相手の中へ hiki だけ引く。引くのは、
-- 引いた所が相手の部品の体にすっかり覆われるときだけ（覆われなければ、隙間を空けないよう前へ出す）。出すのは岩壁と柵なら岩壁、
-- 同じ種類なら番号の小さいほう。T 字に突き当たるだけの端は相手の中へ dashi だけ出す。
-- 動かした端がほかの部品の面の近くに残るなら、別の案（引く・倍だけ出す）を試す。tsugime は部品のつなぎ目に足す長さ。
-- 返すのは部品ごとの { 始めの端, 終わりの端 } の延ばす長さ（負なら縮める）
local HASHI_MEN = 0.15
local HASHI_HEIKO = 0.9
-- 動かした端の面と平行に近い面（向きの内積の絶対値がこれ以下）から、HASHI_HANARE より離す
local HASHI_CHOKKAKU = 0.3
local HASHI_HANARE = 0.25

-- item の端（sign が -1 なら始め、1 なら終わり）から hiki だけ内の所が、other の体の中か
local function hikeru(item: KabeBuhin, sign: number, other: KabeBuhin, hiki: number): boolean
	local ex = item.x + sign * item.ux * item.nagasa / 2
	local ez = item.z + sign * item.uz * item.nagasa / 2
	for _, t in { 0, 0.5, 1 } do
		for _, w in { -0.95, 0, 0.95 } do
			local px = ex - sign * item.ux * hiki * t - item.uz * w * item.atsusa / 2
			local pz = ez - sign * item.uz * hiki * t + item.ux * w * item.atsusa / 2
			local dx, dz = px - other.x, pz - other.z
			local u = math.abs(dx * other.ux + dz * other.uz) - other.nagasa / 2
			local v = math.abs(-dx * other.uz + dz * other.ux) - other.atsusa / 2
			if u > 0.01 or v > 0.01 then
				return false
			end
		end
	end
	return true
end

function MichiShoheki.hashiChoseiOf(list: { KabeBuhin }, dashi: number, hiki: number, tsugime: number): { { number } }
	local tsukiatari: { { number? } } = {}
	for index, item in list do
		local ends: { number? } = {}
		for e, sign in { -1, 1 } do
			local ex = item.x + sign * item.ux * item.nagasa / 2
			local ez = item.z + sign * item.uz * item.nagasa / 2
			for otherIndex, other in list do
				if
					otherIndex == index
					or math.abs(item.ux * other.ux + item.uz * other.uz) > HASHI_HEIKO
					or math.abs(other.x - ex) + math.abs(other.z - ez) > other.nagasa + other.atsusa
				then
					continue
				end
				local dx, dz = ex - other.x, ez - other.z
				local u = math.abs(dx * other.ux + dz * other.uz) - other.nagasa / 2
				local v = math.abs(-dx * other.uz + dz * other.ux) - other.atsusa / 2
				if u <= 0.1 and math.abs(v) < HASHI_MEN then
					ends[e] = otherIndex
					break
				end
			end
		end
		tsukiatari[index] = ends
	end
	-- 端を adj だけ延ばした（つなぎ目の tsugime の半分も足した）面が、ほぼ直角に交わる部品の横の面の近くに残るか
	local function chikai(index: number, sign: number, adj: number): boolean
		local item = list[index]
		local ex = item.x + sign * item.ux * (item.nagasa / 2 + tsugime / 2 + adj)
		local ez = item.z + sign * item.uz * (item.nagasa / 2 + tsugime / 2 + adj)
		for otherIndex, other in list do
			if
				otherIndex == index
				or math.abs(item.ux * other.ux + item.uz * other.uz) > HASHI_CHOKKAKU
				or math.abs(other.x - ex) + math.abs(other.z - ez) > other.nagasa + other.atsusa + 1
			then
				continue
			end
			local dx, dz = ex - other.x, ez - other.z
			local u = math.abs(dx * other.ux + dz * other.uz) - other.nagasa / 2
			local v = math.abs(-dx * other.uz + dz * other.ux) - other.atsusa / 2
			if u <= 0.5 and math.abs(v) < HASHI_HANARE then
				return true
			end
		end
		return false
	end
	local result: { { number } } = {}
	for index, item in list do
		local chosei = { 0, 0 }
		for e = 1, 2 do
			local otherIndex = tsukiatari[index][e]
			if otherIndex then
				local other = list[otherIndex]
				local sign = if e == 1 then -1 else 1
				local mutual = tsukiatari[otherIndex][1] == index or tsukiatari[otherIndex][2] == index
				local dasu = true
				if mutual then
					dasu = if item.kind ~= other.kind then item.kind == "Iwakabe" else item.bango < other.bango
				end
				-- 決めた向きから試し、引くのは相手に覆われるときだけ。どの案もほかの面の近くに残るなら、決めた向きのまま
				local an = if dasu then { dashi, -hiki, dashi * 2 } else { -hiki, dashi, dashi * 2 }
				local kimeta = an[1]
				if kimeta < 0 and not hikeru(item, sign, other, hiki) then
					kimeta = dashi
				end
				for _, adj in an do
					if (adj > 0 or hikeru(item, sign, other, -adj)) and not chikai(index, sign, adj) then
						kimeta = adj
						break
					end
				end
				chosei[e] = kimeta
			end
		end
		result[index] = chosei
	end
	return result
end

-- 落石地点の狭めの岩の、地面からの高さ（上は平ら。岩壁の一番高い部品の面より高い）。settei を省くと Config.luau の値
function MichiShoheki.sebameTakasaOf(settei: BuhinSettei?): number
	local s = settei or kiteiBuhinSettei()
	return s.Takasa + IWA_TAKASA_STEP * IWA_TAKASA_KAZU
end

-- 点 (px, pz) から一番近い壁の区間の上の点と距離（壁が無ければ nil）
function MichiShoheki.nearestKabe(hani: TsukoHani, px: number, pz: number): (number?, Kabe?)
	local best, found = math.huge, nil
	for _, kabe in hani.kabe do
		local x, z = nearestOnSegment(px, pz, { x = kabe.ax, z = kabe.az }, { x = kabe.bx, z = kabe.bz })
		local d = distance(px, pz, x, z)
		if d < best then
			best, found = d, kabe
		end
	end
	return if found then best else nil, found
end

return MichiShoheki
