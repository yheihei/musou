--!strict
-- シンラ（甲賀2 の橋を爆破する将。#662）の鬼兜の動き。攻撃は全部この鬼兜がする（本人は指図するだけ）ので、いつ・どこに・どんな姿で
-- いるかを、型ごとの秒の表（キー）で持つ。描き手 src/client/KataEgaku/Shinra.luau が、毎フレーム sugataOf で読んで Otomo.tanomu に渡す。
-- 見た目だけの値で、当たり・威力・予兆の秒は Config.luau の Kata 節の KariShinra。Roblox の API は使わない。
--
-- - 表の秒は、Config の秒（予兆・判定・後隙）のまま。型を速く出す個体では、hyoNoByo で表の秒に読み替える
-- - 置き方はシンラの足もとから見た 前・右（スタッド）と、その場所の地面からの高さ 上。角度は度: 旋回は右を向くのが正、前傾は角が前へ
--   倒れるのが正、右倒しは頭が右へ倒れるのが正。何回転でも書けるように、数のまま間をつなぐ
-- - 横・縦・奥は潰しの倍率。骨の無い鬼兜の芝居は、傾きと潰しで付ける。掛けた値がほぼ 1 になるように書く（潰れたぶん膨らむ）
-- - キーの間は、行き過ぎない曲線でつなぐ。止まる所（値の山）では自然に緩む。Tobu の印のあるキーへは真っすぐ、緩まずに着く（当たりへの
--   放ちと落下。曲線だと当たる手前で緩んで、軽く見える）
-- - 決まり: 動く前に必ず逆へ引く。当たりの秒ぴったりに着いて数コマ粘る。帰りは行きと別の道を、本人の頭を避けて弧で通る。体から離れてから
--   大きくする。落とし・火薬・乱舞は、肩に着く秒が後隙の終わり（それまでは本人ががら空き）

local ShinraEnshutsu = {}

ShinraEnshutsu.ZUTSUKI = "ShinraZutsuki"
ShinraEnshutsu.NAGI = "ShinraNagi"
ShinraEnshutsu.OTOSHI = "ShinraOtoshi"
ShinraEnshutsu.KAYAKU = "ShinraKayaku"
ShinraEnshutsu.RANBU = "ShinraRanbu"

export type Sugata = {
	mae: number,
	migi: number,
	ue: number,
	senkai: number,
	zenkei: number,
	migidaoshi: number,
	takasa: number,
	yoko: number,
	tate: number,
	oku: number,
}

-- 秒・前・右・上・旋回・前傾・右倒し・高さ・横・縦・奥・Tobu（1 なら、このキーへ真っすぐ着く）
type Kii = { number }
local TOBU = 12

local HYO: { [string]: { Kii } } = {
	-- 頭突き: 跳ね起きて下がり、溜めて、まっすぐ飛ぶ。当たったら自分の頭が痛くて跳ね返り、右前で待つ（次の薙ぎの始まり）
	[ShinraEnshutsu.ZUTSUKI] = {
		{ 0, -0.3, 2.05, 4.1, 0, 0, 0, 1.9, 1, 1, 1 },
		{ 0.05, -0.6, 2.1, 4.5, 0, -14, 0, 1.9, 1, 1, 1 },
		{ 0.22, -1.7, 2.3, 3.9, 0, -28, 0, 2, 1.12, 1.12, 0.8 },
		{ 0.36, -1.9, 2.35, 3.8, 0, -32, 0, 2, 1.15, 1.15, 0.76 },
		{ 0.39, 1.4, 2.2, 3.7, -8, -18, 0, 2.2, 0.84, 0.84, 1.42 },
		{ 0.42, 4.8, 0.9, 3.5, -8, -6, 0, 3.6, 0.86, 0.86, 1.35, 1 },
		{ 0.45, 7.6, 0, 3.2, 0, 38, 0, 4.4, 1.16, 1.1, 0.78, 1 },
		{ 0.5, 7.8, 0, 3.2, 0, 42, 0, 4.4, 1.1, 1.06, 0.86 },
		{ 0.58, 6.2, 1, 4.3, 0, -16, 0, 3.4, 0.95, 1.1, 0.96 },
		{ 0.7, 2.6, 3.2, 4.2, 0, 6, 8, 2.6, 1, 1, 1 },
		{ 0.8, 0.8, 3, 3.9, 0, 0, 0, 2.2, 1, 1, 1 },
	},
	-- 角の薙ぎ: 右の後ろへ低く引いて縮み、車輪のように横倒しで転がり出て、角で前を薙ぐ。左へ振り抜いて、回りながら正面の上で待つ
	[ShinraEnshutsu.NAGI] = {
		{ 0, 0.8, 3, 3.9, 0, 0, 0, 2.2, 1, 1, 1 },
		{ 0.1, -0.4, 4.2, 3.3, 40, 0, 35, 2.6, 1, 1, 1 },
		{ 0.27, -1, 4.7, 2.9, 60, 0, 46, 2.9, 1.1, 0.83, 1.1 },
		{ 0.34, 2.2, 5.4, 2.8, 60, 0, -10, 3.3, 0.92, 1.18, 0.92 },
		{ 0.4, 5.5, -1.4, 3.3, -14, 0, -78, 3.8, 0.88, 1.3, 0.88, 1 },
		{ 0.44, 5.3, -2, 3.4, -20, 0, -90, 3.8, 0.92, 1.18, 0.92 },
		{ 0.52, 2.8, -4.7, 4.2, -50, 0, -170, 3.3, 1, 1, 1 },
		{ 0.64, 3, -3, 5.2, -30, 0, -280, 2.8, 1, 1, 1 },
		{ 0.8, 4.2, 0, 5, 0, 0, -360, 2.4, 1, 1, 1 },
	},
	-- 落とし: 沈んで打ち上がり、頂点で逆さになって、角から地面へ刺さる。抜けずに 3 回もがき、縮んで抜けて、土を払って肩へ戻る
	[ShinraEnshutsu.OTOSHI] = {
		{ 0, 4.2, 0, 5, 0, 0, 0, 2.4, 1, 1, 1 },
		{ 0.08, 4.4, 0, 4.5, 0, 0, 0, 2.4, 1.15, 0.76, 1.15 },
		{ 0.18, 5.2, 0, 7.4, 0, 0, -10, 2.8, 0.86, 1.35, 0.86 },
		{ 0.36, 6.2, 0, 9.4, 0, 0, -50, 3.6, 1, 1, 1 },
		{ 0.5, 6.5, 0, 9.6, 0, 0, -160, 4.4, 1.05, 0.91, 1.05 },
		{ 0.6, 6.5, 0, 0.35, 0, 0, -180, 4.6, 1.22, 0.68, 1.22, 1 },
		{ 0.66, 6.5, 0, 0.35, 0, 0, -180, 4.6, 1.18, 0.72, 1.18 },
		{ 0.74, 6.5, 0, 0.55, 0, 0, -180, 4.4, 0.93, 1.16, 0.93 },
		{ 0.86, 6.5, 0, 0.45, 0, 0, -166, 4.2, 1, 1, 1 },
		{ 0.98, 6.5, 0, 0.45, 0, 0, -196, 4.2, 1, 1, 1 },
		{ 1.08, 6.5, 0, 0.45, 0, 0, -170, 4.2, 1, 1, 1 },
		{ 1.16, 6.5, 0, 0.3, 0, 0, -180, 4.2, 1.16, 0.75, 1.16 },
		{ 1.24, 6.3, 0.3, 3.6, 0, 0, -200, 3.4, 0.86, 1.35, 0.86 },
		{ 1.42, 3.6, 2.4, 5.6, 0, 0, -360, 2.4, 1, 1, 1 },
		{ 1.56, 0.6, 2.5, 4.6, 22, 0, -360, 2, 1, 1, 1 },
		{ 1.7, -0.3, 2.05, 4.1, 0, 0, -360, 1.9, 1, 1, 1 },
	},
	-- 置き火薬: 本人の背中で火薬を取り、重そうに運んで、そっと置く。下がって深くお辞儀し、頭の炎で火を点ける。本人へ振り返って会釈し、
	-- 返事が無いので首をかしげ、はっと気づいた時に爆ぜる。回りながら本人の後ろへ落ち、ふらふら肩へ戻る
	[ShinraEnshutsu.KAYAKU] = {
		{ 0, -0.3, 2.05, 4.1, 0, 0, 0, 1.9, 1, 1, 1 },
		{ 0.06, -0.5, 2.1, 4.6, 0, -10, 0, 1.9, 0.94, 1.13, 0.94 },
		{ 0.14, -1.7, 2.5, 3.2, 0, 10, 0, 1.9, 1, 1, 1 },
		{ 0.22, -2.2, 1, 2.3, 0, 24, 0, 1.9, 1, 1, 1 },
		{ 0.34, -1, 2.5, 2.2, 0, 10, 0, 2, 1.08, 0.86, 1.08 },
		{ 0.92, 7.6, 0.3, 2.9, 0, 14, 0, 2.6, 1, 1, 1 },
		{ 1, 8, 0, 2.05, 0, 16, 0, 2.6, 1.08, 0.86, 1.08 },
		{ 1.08, 6.5, 0, 2.8, 0, 0, 0, 2.6, 1, 1, 1 },
		{ 1.2, 6.5, 0, 1.8, 0, 88, 0, 2.6, 1, 1, 1 },
		{ 1.3, 6.4, 0, 2.8, 0, 0, 0, 2.6, 1, 1, 1 },
		{ 1.4, 6.4, 0, 2.8, 180, 0, 0, 2.6, 1, 1, 1 },
		{ 1.5, 6.4, 0, 2.7, 180, 22, 0, 2.6, 1, 1, 1 },
		{ 1.62, 6.4, 0, 2.8, 180, 0, 10, 2.6, 1, 1, 1 },
		{ 1.68, 6.3, 0, 3, 15, 0, 0, 2.6, 1, 1, 1 },
		{ 1.75, 6.1, 0, 3.6, 0, -16, 0, 2.7, 0.86, 1.35, 0.86 },
		{ 1.8, 6, 0, 3.7, 0, -24, 0, 3.2, 1.3, 1.3, 0.59 },
		{ 1.84, 5.7, 0, 3.9, 0, -30, 0, 3.2, 1.26, 1.26, 0.63 },
		{ 2.1, 2.2, 2.6, 8.6, 120, -200, 200, 2.3, 1, 1, 1 },
		{ 2.42, -2.6, 2.4, 1, 260, -330, 420, 1.9, 1, 1, 1 },
		{ 2.46, -2.6, 2.4, 0.7, 300, -360, 500, 1.9, 1.18, 0.72, 1.18 },
		{ 2.66, -1.4, 2.5, 2.8, 340, -360, 540, 1.9, 0.95, 1.1, 0.96 },
		{ 2.9, -0.3, 2.05, 4.1, 360, -360, 720, 1.9, 1, 1, 1 },
	},
	-- 乱舞: 本人と向き合ってうなずき、息を吸って膨らむ。前の弧の 5 か所を水切りの石のように左から右へ跳ねて体当たりし、真ん中の上で
	-- 見上げるほど大きくなって、顎から落ちる。空気が抜けてしぼみながら逃げ、へたり込んでから肩へ戻る
	[ShinraEnshutsu.RANBU] = {
		{ 0, -0.3, 2.05, 4.1, 0, 0, 0, 1.9, 1, 1, 1 },
		{ 0.3, 2.6, 1.6, 5.6, 180, 0, 0, 2.2, 1, 1, 1 },
		{ 0.8, 2.6, 1.6, 5.8, 180, 0, 0, 2.4, 1, 1, 1 },
		{ 1.1, 2.8, 0.6, 6.8, 0, -10, 0, 2.6, 1, 1, 1 },
		{ 1.6, 2.8, 0, 7.4, 0, -26, 0, 3.4, 1.1, 0.83, 1.1 },
		{ 1.84, -1.2, -5, 5.6, -50, -30, 0, 3.4, 1.12, 1.12, 0.8 },
		{ 2, 3.5, -7.2, 1.2, -64, 34, 0, 3.4, 1.2, 0.7, 1.2, 1 },
		{ 2.15, 5.1, -5.6, 4.8, -48, -14, 0, 3.4, 0.9, 1.23, 0.9 },
		{ 2.3, 6.8, -4.2, 1.2, -32, 34, 0, 3.4, 1.2, 0.7, 1.2, 1 },
		{ 2.43, 7.3, -2.1, 4.4, -16, -14, 0, 3.4, 0.9, 1.23, 0.9 },
		{ 2.56, 8, 0, 1.2, 0, 34, 0, 3.4, 1.2, 0.7, 1.2, 1 },
		{ 2.67, 7.3, 2.1, 3.9, 16, -14, 0, 3.4, 0.9, 1.23, 0.9 },
		{ 2.78, 6.8, 4.2, 1.2, 32, 34, 0, 3.4, 1.2, 0.7, 1.2, 1 },
		{ 2.87, 5.1, 5.6, 3.5, 48, -14, 0, 3.4, 0.9, 1.23, 0.9 },
		{ 2.96, 3.5, 7.2, 1.2, 64, 34, 0, 3.4, 1.2, 0.7, 1.2, 1 },
		{ 3.22, 8, 0, 7.6, 0, -10, -360, 3.4, 1, 1, 1 },
		{ 3.44, 8, 0, 7.8, 0, -6, -360, 7.8, 1, 1, 1 },
		{ 3.56, 8, 0, 7.8, 0, -6, -360, 7.4, 1, 1, 1 },
		{ 3.72, 8, 0, 8.4, 0, -14, -360, 7.4, 1.06, 0.89, 1.06 },
		{ 3.8, 8, 0, 2.6, 0, 10, -360, 7.4, 1.2, 0.7, 1.2, 1 },
		{ 3.88, 8, 0, 2.6, 0, 10, -360, 7.4, 1.18, 0.72, 1.18 },
		{ 4.04, 8, 0, 4.3, 0, 0, -360, 7.4, 0.93, 1.16, 0.93 },
		{ 4.18, 8, 0, 3.7, 0, 0, -360, 7.2, 1, 1, 1 },
		{ 4.45, 7, 1.6, 2.7, 40, 0, -340, 3.8, 1, 1, 1 },
		{ 4.8, 5.4, -1.2, 2.4, -60, 0, -385, 2.8, 1, 1, 1 },
		{ 5, 4, 1.6, 1, 0, 24, -360, 1.9, 1.1, 0.83, 1.1 },
		{ 5.3, 3, 2.2, 2.2, 0, 10, -352, 1.9, 1, 1, 1 },
		{ 5.6, -0.3, 2.05, 4.1, 0, 0, -360, 1.9, 1, 1, 1 },
	},
}

-- 溜めの間は本人の体に付いて動き、この秒で世界に留める（以後は、体が押されても鬼兜の道がずれない）
local TOMERU: { [string]: number } = {
	[ShinraEnshutsu.ZUTSUKI] = 0.36,
	[ShinraEnshutsu.NAGI] = 0.27,
	[ShinraEnshutsu.OTOSHI] = 0.36,
	[ShinraEnshutsu.KAYAKU] = 0.34,
	[ShinraEnshutsu.RANBU] = 1.84,
}
-- 留めた所から、終わりのこの秒の間に本人の体へ付け直す
local MODORU = 0.35

-- 置き火薬: 火薬を手に取る秒、地面に置く秒、火の点く秒
ShinraEnshutsu.KAYAKU_TORU = 0.22
ShinraEnshutsu.KAYAKU_OKU = 1
ShinraEnshutsu.KAYAKU_TENKA = 1.2
-- 乱舞: 口元に火がともる秒と、火を噴くのをやめる秒
ShinraEnshutsu.RANBU_HI = { 1.3, 3 }

type Hyo = { kii: { Kii }, katamuki: { { number } } }
local hyoOf: { [string]: Hyo } = {}

-- 値の列の、キーごとの傾き。山と谷では 0 にして行き過ぎない（単調な 3 次の曲線）
local function katamukiOf(kii: { Kii }, retsu: number): { number }
	local kazu = #kii
	local kobai: { number } = {}
	for index = 1, kazu - 1 do
		kobai[index] = (kii[index + 1][retsu] - kii[index][retsu]) / (kii[index + 1][1] - kii[index][1])
	end
	local made = table.create(kazu, 0)
	for index = 2, kazu - 1 do
		local a, b = kobai[index - 1], kobai[index]
		if a * b > 0 then
			local ha, hb = kii[index][1] - kii[index - 1][1], kii[index + 1][1] - kii[index][1]
			local wa, wb = 2 * hb + ha, hb + 2 * ha
			made[index] = (wa + wb) / (wa / a + wb / b)
		end
	end
	return made
end

local function hyoWo(kind: string): Hyo?
	local kii = HYO[kind]
	if not kii then
		return nil
	end
	local found = hyoOf[kind]
	if not found then
		local katamuki: { { number } } = {}
		for retsu = 2, TOBU - 1 do
			katamuki[retsu] = katamukiOf(kii, retsu)
		end
		found = { kii = kii, katamuki = katamuki }
		hyoOf[kind] = found
	end
	return found
end

-- 型 kind の、表の秒 byo の鬼兜の姿。表の外の秒は端の姿
function ShinraEnshutsu.sugataOf(kind: string, byo: number): Sugata?
	local hyo = hyoWo(kind)
	if not hyo then
		return nil
	end
	local kii = hyo.kii
	local ban = 1
	while ban < #kii - 1 and byo >= kii[ban + 1][1] do
		ban += 1
	end
	local a, b = kii[ban], kii[ban + 1]
	local haba = b[1] - a[1]
	local u = math.clamp((byo - a[1]) / haba, 0, 1)
	local tobu = b[TOBU] == 1
	local function atai(retsu: number): number
		local p, q = a[retsu], b[retsu]
		if tobu then
			return p + (q - p) * u
		end
		local katamuki = hyo.katamuki[retsu]
		local u2, u3 = u * u, u * u * u
		return (2 * u3 - 3 * u2 + 1) * p
			+ (u3 - 2 * u2 + u) * haba * katamuki[ban]
			+ (3 * u2 - 2 * u3) * q
			+ (u3 - u2) * haba * katamuki[ban + 1]
	end
	return {
		mae = atai(2),
		migi = atai(3),
		ue = atai(4),
		senkai = atai(5),
		zenkei = atai(6),
		migidaoshi = atai(7),
		takasa = atai(8),
		yoko = atai(9),
		tate = atai(10),
		oku = atai(11),
	}
end

-- 型 kind の表の終わりの秒
function ShinraEnshutsu.owariOf(kind: string): number
	local kii = HYO[kind]
	return if kii then kii[#kii][1] else 0
end

-- 表の秒 byo に、鬼兜を世界に留めておく強さ（0 = 本人の体に付いて動く、1 = 留めた所のまま）
function ShinraEnshutsu.tomeruOf(kind: string, byo: number): number
	local tomeru = TOMERU[kind]
	if not tomeru or byo < tomeru then
		return 0
	end
	return math.clamp((ShinraEnshutsu.owariOf(kind) - byo) / MODORU, 0, 1)
end

-- 溜めきって震える間（表の秒）
local FURUE: { [string]: { number } } = {
	[ShinraEnshutsu.ZUTSUKI] = { 0.18, 0.36 },
	[ShinraEnshutsu.NAGI] = { 0.2, 0.28 },
	[ShinraEnshutsu.RANBU] = { 3.4, 3.72 },
}

-- 表の秒 byo の、震えの強さ（0〜1）
function ShinraEnshutsu.furueOf(kind: string, byo: number): number
	local aida = FURUE[kind]
	return if aida and byo >= aida[1] and byo < aida[2] then 1 else 0
end

type Byo = { yobi: number, active: number, recovery: number }

-- 型を出し始めてからの秒 t（型の秒は ima）を、表の秒（Config の秒 hyo）に読み替える。予兆・判定・後隙ごとに同じ割合
function ShinraEnshutsu.hyoNoByo(hyo: Byo, ima: Byo, t: number): number
	local function wariai(a: number, b: number): number
		return if b > 0 then a / b else 1
	end
	if t < ima.yobi then
		return t * wariai(hyo.yobi, ima.yobi)
	end
	local nokori = t - ima.yobi
	if nokori < ima.active then
		return hyo.yobi + nokori * wariai(hyo.active, ima.active)
	end
	return hyo.yobi + hyo.active + (nokori - ima.active) * wariai(hyo.recovery, ima.recovery)
end

return ShinraEnshutsu
