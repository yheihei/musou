--!strict
-- 宙に書く字の画（#486。わいへい 2026-12-10「通常こうげきはその絵筆で空中に文字を書くような感じ」）。狙撃の光る字
-- （サーバーの Combat/SogekiMoji。忍びいろは #412）と、人物の型の見た目（client の KataEgaku/Ichiya.luau）と、飛ぶ字
-- （判定の Mitame の Moji。NageShurikenController。#487）が同じ表と同じ置き方で字を書く。部品は呼ぶ側が作る（サーバーは
-- Tween、クライアントは型の道具 dogu.buhin）。ここは字の形と、画を出す順と秒だけを持つ（Roblox の API は使わない）。
--
-- - 画は 1 本の棒。字の大きさ 1 に対する、画の真ん中の横 x・縦 y（字の真ん中から。x は字を読む人から見た右、y は上）、
--   長さ nagasa、傾き katamuki（度。0 は縦で、正は反時計回り）。棒の向き（-sin, cos）の端が書き始め（筆の入る所）
-- - 字の面は、字の向く向き（CFrame.lookAt の前 = 局所の -Z）に立てる。局所の +X は書く人から見た右なので、前から読む字
--   （kagami）は x と傾きを裏返して置く。忍びいろはの「い」は前の置き方のまま（裏返さない）
-- - 画は書く順に 1 本ずつ出る（dasuOf はサーバーの Tween の遅れと長さ、miseruOf はクライアントの毎フレームの出かた）

local MojiKaku = {}

export type Kaku = { x: number, y: number, nagasa: number, katamuki: number }

-- 字 → 画の並び（書く順）
MojiKaku.JI = {
	-- 忍びいろはの「い」（#412。前は SogekiMoji の KAKU。値は変えない）
	["い"] = {
		{ x = -0.25, y = 0.05, nagasa = 0.9, katamuki = 8 },
		{ x = -0.12, y = -0.42, nagasa = 0.22, katamuki = -50 },
		{ x = 0.28, y = 0.12, nagasa = 0.6, katamuki = -12 },
	},
	-- イチヤの通常 3 段の「力」（#486）。横（1 段目）・縦の撥ね（2 段目）・払い。3 段目で全部がつながって一字になる
	["力"] = {
		{ x = 0, y = 0.22, nagasa = 0.7, katamuki = 90 },
		{ x = 0.33, y = -0.1, nagasa = 0.64, katamuki = -4.5 },
		{ x = 0.24, y = -0.37, nagasa = 0.16, katamuki = 230 },
		{ x = -0.2, y = 0, nagasa = 0.97, katamuki = -21.8 },
	},
	-- イチヤの頭文字の「伝」（#487 のチャージの飛ぶ字）。亻（払い・縦）と云（横 2 本・ムの折れと底・点）
	["伝"] = {
		{ x = -0.32, y = 0.28, nagasa = 0.45, katamuki = -26.6 },
		{ x = -0.32, y = -0.14, nagasa = 0.68, katamuki = 0 },
		{ x = 0.16, y = 0.36, nagasa = 0.36, katamuki = 90 },
		{ x = 0.17, y = 0.12, nagasa = 0.54, katamuki = 90 },
		{ x = 0.03, y = -0.12, nagasa = 0.51, katamuki = -20.5 },
		{ x = 0.15, y = -0.33, nagasa = 0.42, katamuki = 98 },
		{ x = 0.31, y = -0.27, nagasa = 0.26, katamuki = 32.5 },
	},
	-- イチヤの乱舞（いろは歌。#470）の「ろ」「は」。ろは上の横・左下への斜め・腹の横・右の下り・底、はは左の縦・横・右の縦・
	-- 結びの下り・結びの払い
	["ろ"] = {
		{ x = -0.05, y = 0.38, nagasa = 0.4, katamuki = 90 },
		{ x = -0.075, y = 0.165, nagasa = 0.62, katamuki = -46.3 },
		{ x = -0.01, y = -0.05, nagasa = 0.58, katamuki = 90 },
		{ x = 0.24, y = -0.235, nagasa = 0.38, katamuki = -12.2 },
		{ x = 0, y = -0.41, nagasa = 0.4, katamuki = -92.9 },
	},
	["は"] = {
		{ x = -0.34, y = 0, nagasa = 0.8, katamuki = -2.9 },
		{ x = 0.14, y = 0.18, nagasa = 0.48, katamuki = 90 },
		{ x = 0.16, y = 0.06, nagasa = 0.72, katamuki = 0 },
		{ x = 0.055, y = -0.34, nagasa = 0.22, katamuki = -69.1 },
		{ x = 0.175, y = -0.37, nagasa = 0.45, katamuki = 92.5 },
	},
} :: { [string]: { Kaku } }

-- 忍びいろはの字の画の太さ（スタッド）、書き終えた後に光って太る先の太さ、現れた画の透明度、狙う秒のうち画を書き終えるまでの
-- 割合（前は SogekiMoji の値。変えない）
MojiKaku.IROHA = { futosa = 0.45, hikaruFutosa = 0.8, tomei = 0.1, kakiowari = 0.5 }

-- 画の出る長さの下限（秒。Tween の長さ）
local SAITAN = 0.05

-- 字 ji の画の並び。表に無い字は nil
function MojiKaku.kakuOf(ji: string?): { Kaku }?
	if not ji then
		return nil
	end
	return MojiKaku.JI[ji]
end

-- 画 kaku を、字の大きさ okisa（スタッド）で置く。書いた分 miseru（0〜1。無ければ 1）だけ、書き始めの端から伸ばす。
-- 字の面の局所の、画の真ん中の X・Y、長さ、傾き（ラジアン。CFrame.Angles(0, 0, 傾き) で局所の Y を回す）を返す。
-- kagami なら前から読む字（X と傾きを裏返す）
function MojiKaku.okiOf(kaku: Kaku, okisa: number, kagami: boolean, miseru: number?): (number, number, number, number)
	local m = math.clamp(if miseru == nil then 1 else miseru, 0, 1)
	local a = math.rad(kaku.katamuki)
	local dx, dy = -math.sin(a), math.cos(a)
	local nagasa = kaku.nagasa * okisa
	-- 書き始めの端（棒の向きの先）から m だけ伸ばした棒の真ん中
	local x = kaku.x * okisa + dx * nagasa / 2 * (1 - m)
	local y = kaku.y * okisa + dy * nagasa / 2 * (1 - m)
	if kagami then
		return -x, y, nagasa * m, -a
	end
	return x, y, nagasa * m, a
end

-- 画 kaku の両端（字の面の局所の X・Y。字の大きさ okisa）
function MojiKaku.hashiOf(kaku: Kaku, okisa: number, kagami: boolean): (number, number, number, number)
	local x, y, nagasa, a = MojiKaku.okiOf(kaku, okisa, kagami, 1)
	local dx, dy = -math.sin(a) * nagasa / 2, math.cos(a) * nagasa / 2
	return x + dx, y + dy, x - dx, y - dy
end

-- 画の並び list の両端を囲む枠の真ん中（字の大きさ 1。表の座標のまま）。字の一部の画だけを、その真ん中に寄せて置くのに使う
function MojiKaku.nakaOf(list: { Kaku }): (number, number)
	local x0, x1, y0, y1 = math.huge, -math.huge, math.huge, -math.huge
	for _, kaku in list do
		local ax, ay, bx, by = MojiKaku.hashiOf(kaku, 1, false)
		x0, x1 = math.min(x0, ax, bx), math.max(x1, ax, bx)
		y0, y1 = math.min(y0, ay, by), math.max(y1, ay, by)
	end
	if x0 > x1 then
		return 0, 0
	end
	return (x0 + x1) / 2, (y0 + y1) / 2
end

-- 寄せた並びの写し（字 → 書く画の番号を並べた鍵 → 並び）
local narabeNoUtsushi: { [string]: { [string]: { Kaku } } } = {}

-- 字 ji のうち、番号 bango の画（字の表の順。無ければ全部）を、書く画の枠の真ん中が字の真ん中（0, 0）に来るように寄せた並び
-- （書く順）。型の見た目と飛ぶ字（#487）が同じ置き方で書く。字が表に無ければ nil。同じ字と番号には同じ並びを返す
function MojiKaku.narabeOf(ji: string?, bango: { number }?): { Kaku }?
	local zenbu = MojiKaku.kakuOf(ji)
	if not zenbu or not ji then
		return nil
	end
	local kagi = if bango then table.concat(bango, ",") else ""
	local hyo = narabeNoUtsushi[ji]
	if not hyo then
		hyo = {}
		narabeNoUtsushi[ji] = hyo
	end
	local cached = hyo[kagi]
	if cached then
		return cached
	end
	local list: { Kaku } = {}
	if bango then
		for _, index in bango do
			local kaku = zenbu[index]
			if kaku then
				table.insert(list, kaku)
			end
		end
	else
		list = table.clone(zenbu)
	end
	local cx, cy = MojiKaku.nakaOf(list)
	for index, kaku in list do
		list[index] = { x = kaku.x - cx, y = kaku.y - cy, nagasa = kaku.nagasa, katamuki = kaku.katamuki }
	end
	hyo[kagi] = list
	return list
end

-- kazu 本のうち index 本目の画が現れ始める遅れと、現れる長さ（秒）。byo 秒のうち wariai の割合で全部を書き終える
-- （サーバーの Tween。忍びいろはの前の書き方と同じ）
function MojiKaku.dasuOf(index: number, kazu: number, byo: number, wariai: number): (number, number)
	local hitotsu = byo * wariai / math.max(kazu, 1)
	return hitotsu * (index - 1), math.max(hitotsu, SAITAN)
end

-- kazu 本のうち index 本目の画の、書き始めてから t 秒に書けた割合（0〜1）。kakuByo 秒で全部を順に書き終える
function MojiKaku.miseruOf(index: number, kazu: number, t: number, kakuByo: number): number
	if kakuByo <= 0 then
		return if t >= 0 then 1 else 0
	end
	local hitotsu = kakuByo / math.max(kazu, 1)
	return math.clamp((t - hitotsu * (index - 1)) / hitotsu, 0, 1)
end

return MojiKaku
