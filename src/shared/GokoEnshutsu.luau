--!strict
-- ゴコウ（KariGoko。根の国の百足の忍、武器は両手の小刀。#591）の型の見た目の、置き場所と時刻の値。描くのはクライアントの描き手
-- （KataEgaku/Goko.luau）。判定には関わらない（サーバーは読まない）。Roblox の API は使わない。
--
-- 見分けは「刃の脚を持つ百足」。地面を走る筋の左右に、弓なりの刃の脚が並んで順に波打つ。
-- - 通常 3 段: 小刀の通り道を走る橙の三日月（kiriOf。弧の面の傾きと、始めと終わりの向き）
-- - チャージ（百足走り）: 予兆の箱の真ん中を、本人と一緒に百足が走る
-- - 乱舞（千本百足）: 百足が体の左右へ走り（michiOf）、締めで全部の脚が立ち上がる
-- 位置は、体の向きを前にした足もとからの値（migi 右・mae 前。スタッド）。向きは前が 0、右が正（度）

local GokoEnshutsu = {}

GokoEnshutsu.KIRI = "GokoKiri"
GokoEnshutsu.KOMA = "GokoKoma"
GokoEnshutsu.TOBI = "GokoTobi"
GokoEnshutsu.MUKADE = "GokoMukade"
GokoEnshutsu.RANBU = "GokoRanbu"

-- 小刀の通り道の三日月。katamuki は弧の面の傾き（度。正なら右が上）、mae・takasa は弧の中心の位置、hankei は半径、
-- kara・made は始めと終わりの向き（度。右が正）、haba は帯の幅、utsubuse は面を前へ伏せる角度（度。正なら前が下）
export type Kiri = {
	katamuki: number,
	utsubuse: number,
	mae: number,
	takasa: number,
	hankei: number,
	kara: number,
	made: number,
	haba: number,
}

-- 型ごとの、当たりの番の三日月（1 回の当たりに 1〜2 枚）。骨の動き（UgokiGoko）の刃の通り道に合わせる
GokoEnshutsu.KIRI_HYO = {
	-- 右の刃を右上から左下へ、左の刃を左下から右上へ
	[GokoEnshutsu.KIRI] = {
		{ { katamuki = 42, utsubuse = 6, mae = 0.8, takasa = 3, hankei = 5, kara = 78, made = -78, haba = 3 } },
		{ { katamuki = 24, utsubuse = -4, mae = 1, takasa = 3.1, hankei = 5.4, kara = -78, made = 82, haba = 3 } },
	},
	-- 独楽。右の刃が右後ろから前を通って左へ、左の刃が後ろから右を通って前へ（左回り）
	[GokoEnshutsu.KOMA] = {
		{ { katamuki = 10, utsubuse = 0, mae = 0, takasa = 3.7, hankei = 5.2, kara = 150, made = -150, haba = 2.6 } },
		{ { katamuki = -8, utsubuse = 0, mae = 0, takasa = 2.6, hankei = 5.8, kara = 170, made = -170, haba = 2.8 } },
	},
	-- 飛びかかり。両の刃が頭の上から前で交差して落ちる（面を立てて 2 枚）
	[GokoEnshutsu.TOBI] = {
		{
			{ katamuki = 58, utsubuse = 24, mae = 0.6, takasa = 3.4, hankei = 5, kara = 70, made = -62, haba = 3 },
			{ katamuki = -58, utsubuse = 24, mae = 0.6, takasa = 3.4, hankei = 5, kara = -70, made = 62, haba = 3 },
		},
	},
	-- 百足走り。低い左右の代わる代わるの薙ぎと、締めの両開き
	[GokoEnshutsu.MUKADE] = {
		{ { katamuki = 14, utsubuse = 8, mae = 1, takasa = 1.8, hankei = 4.4, kara = 70, made = -70, haba = 2.2 } },
		{ { katamuki = -14, utsubuse = 8, mae = 1, takasa = 1.8, hankei = 4.4, kara = -70, made = 70, haba = 2.2 } },
		{ { katamuki = 14, utsubuse = 8, mae = 1, takasa = 1.8, hankei = 4.4, kara = 70, made = -70, haba = 2.2 } },
		{ { katamuki = -14, utsubuse = 8, mae = 1, takasa = 1.8, hankei = 4.4, kara = -70, made = 70, haba = 2.2 } },
		{
			{ katamuki = 16, utsubuse = 0, mae = 0.6, takasa = 2.4, hankei = 5.2, kara = -8, made = 100, haba = 2.8 },
			{ katamuki = -16, utsubuse = 0, mae = 0.6, takasa = 2.4, hankei = 5.2, kara = 8, made = -100, haba = 2.8 },
		},
	},
} :: { [string]: { { Kiri } } }

-- 乱舞の百足。ban は走り出す当たりの番、kaku は走る向き（度。右が正）、uneri は横へうねる幅（正なら始めは右へふくらむ）。
-- wa があれば、体の周りを回る（kaku から wa 度だけ。半径は WA_HANKEI）
export type Hashiri = { ban: number, kaku: number, uneri: number, wa: number? }
GokoEnshutsu.HASHIRI = {
	{ ban = 1, kaku = 90, uneri = 3 },
	{ ban = 1, kaku = -90, uneri = -3 },
	{ ban = 2, kaku = 48, uneri = -2.6 },
	{ ban = 2, kaku = 132, uneri = 2.6 },
	{ ban = 3, kaku = -48, uneri = 2.6 },
	{ ban = 3, kaku = -132, uneri = -2.6 },
	{ ban = 4, kaku = 68, uneri = 3.4 },
	{ ban = 4, kaku = 112, uneri = -3.4 },
	{ ban = 5, kaku = 90, uneri = 0, wa = -150 },
	{ ban = 5, kaku = -90, uneri = 0, wa = -150 },
} :: { Hashiri }
-- 走る道の始めと終わりの、体からの距離（終わりは判定の半径に対する割合）と、回る百足の半径（同じ割合）
GokoEnshutsu.UCHI = 2.6
GokoEnshutsu.SOTO = 0.94
GokoEnshutsu.WA_HANKEI = 0.72

-- 道は 3 次のベジェ曲線（Beam の曲線と同じ形）。4 つの点の並び
export type Ten = { migi: number, mae: number }
export type Michi = { Ten }

local function kakuNo(kaku: number, nagasa: number): Ten
	local a = math.rad(kaku)
	return { migi = math.sin(a) * nagasa, mae = math.cos(a) * nagasa }
end

-- 百足 hashiri の走る道（判定の半径 hankei の中）
function GokoEnshutsu.michiOf(hashiri: Hashiri, hankei: number): Michi
	local wa = hashiri.wa
	if wa then
		local r = hankei * GokoEnshutsu.WA_HANKEI
		local a, b = kakuNo(hashiri.kaku, r), kakuNo(hashiri.kaku + wa, r)
		-- 円弧に近い曲線になる、端から制御点までの長さ（円に沿う向きへ）
		local magari = 4 / 3 * math.tan(math.rad(wa) / 4) * r
		local ta, tb = kakuNo(hashiri.kaku + 90, magari), kakuNo(hashiri.kaku + wa + 90, magari)
		return {
			a,
			{ migi = a.migi + ta.migi, mae = a.mae + ta.mae },
			{ migi = b.migi - tb.migi, mae = b.mae - tb.mae },
			b,
		}
	end
	local soto = hankei * GokoEnshutsu.SOTO
	local yoko = kakuNo(hashiri.kaku + 90, hashiri.uneri * 2)
	local a, b = kakuNo(hashiri.kaku, GokoEnshutsu.UCHI), kakuNo(hashiri.kaku, soto)
	local c = kakuNo(hashiri.kaku, GokoEnshutsu.UCHI + (soto - GokoEnshutsu.UCHI) / 3)
	local d = kakuNo(hashiri.kaku, soto - (soto - GokoEnshutsu.UCHI) / 3)
	return {
		a,
		{ migi = c.migi + yoko.migi, mae = c.mae + yoko.mae },
		{ migi = d.migi - yoko.migi, mae = d.mae - yoko.mae },
		b,
	}
end

-- 道の割合 u（0〜1）の点と、進む向き（単位の向き）
function GokoEnshutsu.tenOf(michi: Michi, u: number): (Ten, Ten)
	local a, b, c, d = michi[1], michi[2], michi[3], michi[4]
	local v = 1 - u
	local k1, k2, k3, k4 = v * v * v, 3 * v * v * u, 3 * v * u * u, u * u * u
	local m1, m2, m3 = 3 * v * v, 6 * v * u, 3 * u * u
	local x = (b.migi - a.migi) * m1 + (c.migi - b.migi) * m2 + (d.migi - c.migi) * m3
	local z = (b.mae - a.mae) * m1 + (c.mae - b.mae) * m2 + (d.mae - c.mae) * m3
	local n = math.max(math.sqrt(x * x + z * z), 1e-6)
	return {
		migi = a.migi * k1 + b.migi * k2 + c.migi * k3 + d.migi * k4,
		mae = a.mae * k1 + b.mae * k2 + c.mae * k3 + d.mae * k4,
	}, { migi = x / n, mae = z / n }
end

-- 走り出す・走り切る・尾が消える秒（当たりの時刻から）
GokoEnshutsu.DERU = -0.06
GokoEnshutsu.HASHIRU = 0.32
GokoEnshutsu.O_MACHI = 0.2
GokoEnshutsu.O_BYO = 0.36
-- 締めで脚が立ち上がる秒・立ったままの秒・消える秒
GokoEnshutsu.TATSU = 0.1
GokoEnshutsu.TATTEIRU = 0.28
GokoEnshutsu.KIERU = 0.4

return GokoEnshutsu
