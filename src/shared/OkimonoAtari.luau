--!strict
-- 置物（伊賀1の蔵と、拠点の低い柵）に付ける、プレイヤーだけを止める見えない当たりの形を決める
-- （#129 の PM判断 2026-11-20「倉庫とか、柵とかに接触判定つけて。通り抜けられないように」）。
-- 置くのは OkimonoAtariService、値は Config.luau の OkimonoAtari 節。Roblox に依存しない。
--
-- - 置く区画は、どの区画でも。置かない区画（OkimonoAtari 節の Hazusu）に書いた区画だけ置かない（okuKa。#223 の PM判断
--   2026-12-01「どの区画でも有効。外す所だけ書く」。前は置く区画を書く表で、表に無い区画には置かなかった）
-- - 蔵は、胴に当たる部品（腰板と白壁）を 1 つの箱にまとめる（matome）。屋根・軒・戸・枠は入れない
-- - 柵は、見えている部品と同じ箱にする。ただし、道の障壁の通れる範囲（MichiShoheki）が柵の線を横切る口のうち、
--   柵に切れ目（門）が無い口は当たりにしない（sakuKukan）。伊賀の本陣の南と東西の柵は切れ目が無く、退避地点への通路が
--   柵を横切るので、そこを当たりにすると退避地点と本陣を行き来できなくなる
-- - 口は、拠点の範囲を囲む柵の線（四角の一周）の上で、線の内と外の両方が通れる範囲の中にある続き。門の脇で道の幅の中に
--   残る柵（道の障壁の口は幅 40、柵の門は幅 20）は、口の中に切れ目があるので当たりにする
-- - 当たりにしない区間のある柵は、見える柵もその区間で切る（kittaSaku。#129 の PM判断 2026-11-20 11:45「見える口を 3 本の
--   退避の通路に合わせる」）。見える区間は当たりにした区間（nokori）と同じで、厚み・高さ・向きは元の部品のまま

local OkimonoAtari = {}

export type Vec = { x: number, y: number, z: number }

-- 向きのある箱。c は中心、x・y・z は箱の軸（長さ 1）、h は各軸の半分の大きさ（KuraSukashi.Hako と同じ形）
export type Hako = { c: Vec, x: Vec, y: Vec, z: Vec, h: Vec }

-- 拠点の範囲（ワールドの軸に沿う四角。中心と、東西・南北の半分の大きさ）
export type Kyoten = { id: string, x: number, z: number, hx: number, hz: number }

-- 柵の部品 1 つ
export type Saku = { name: string, hako: Hako }

-- ワールドの軸に沿った区間（柵の長さの向きの座標）
export type Kukan = { a: number, b: number }

-- 柵の当たりを決める値（Config.luau の OkimonoAtari 節の Saku）
export type SakuSettei = {
	Kizami: number,
	MiruKyori: number,
	SotoMax: number,
	MonHaba: number,
	NagasaMin: number,
	AtsusaMin: number,
	TakasaMin: number,
	Kiru: boolean,
}

-- 柵の部品 1 つの結果。kyoten は囲んでいる拠点（どの拠点の柵の線にも乗らなければ nil で、部品をそのまま当たりにする）、
-- jiku は長さの向き（ワールドの X か Z）、atari は当たりにする箱、nuke は当たりにしない区間、nokori は当たりにした区間
-- （atari と同じ順。拠点の柵の線に乗らない部品は空）
export type SakuKekka = {
	name: string,
	kyoten: string?,
	jiku: ("X" | "Z")?,
	atari: { Hako },
	nuke: { Kukan },
	nokori: { Kukan },
}

-- 口の区間で切った柵 1 つ。index は sakuKukan に渡した部品の番号、kukan は見える区間（長さの向き jiku の座標）、
-- mieru は見える箱（kukan と同じ順。元の部品の厚み・高さ・向きのまま）。kukan が空なら、柵は全部が口で、何も見せない
export type Kitta = {
	index: number,
	name: string,
	jiku: "X" | "Z",
	kukan: { Kukan },
	mieru: { Hako },
}

-- 通れる範囲が柵の線を横切る口。haba は口の幅、aki は口の中の柵の切れ目のうち一番広い幅、nuke は柵を当たりにしないか、
-- kara・made は口の両端の位置
export type Kuchi = {
	kyoten: string,
	haba: number,
	aki: number,
	nuke: boolean,
	kara: { x: number, z: number },
	made: { x: number, z: number },
}

export type Kekka = { saku: { SakuKekka }, kuchi: { Kuchi } }

-- 軸がワールドの軸に沿っているとみなす、成分の下限
local JIKU_SHIKII = 0.999
local EPS = 1e-3

local function dot(a: Vec, b: Vec): number
	return a.x * b.x + a.y * b.y + a.z * b.z
end

-- 箱 hako の、向き jiku（長さ 1）への半分の広がり
local function hirogari(hako: Hako, jiku: Vec): number
	return math.abs(dot(hako.x, jiku)) * hako.h.x
		+ math.abs(dot(hako.y, jiku)) * hako.h.y
		+ math.abs(dot(hako.z, jiku)) * hako.h.z
end

-- 区画 kukaku に当たりを置くか。置かない区画 hazusu（OkimonoAtari 節の Hazusu）に無ければ、どの区画にも置く（#223）
function OkimonoAtari.okuKa(kukaku: string, hazusu: { string }): boolean
	return table.find(hazusu, kukaku) == nil
end

-- 箱をまとめた箱。向きは最初の箱に合わせる（蔵の胴の部品はどれも同じ向きなので、すき間なく囲む）。空なら nil
function OkimonoAtari.matome(hako: { Hako }): Hako?
	local moto = hako[1]
	if not moto then
		return nil
	end
	local jiku = { moto.x, moto.y, moto.z }
	local min = { math.huge, math.huge, math.huge }
	local max = { -math.huge, -math.huge, -math.huge }
	for _, item in hako do
		local d: Vec = { x = item.c.x - moto.c.x, y = item.c.y - moto.c.y, z = item.c.z - moto.c.z }
		for index, muki in jiku do
			local naka = dot(d, muki)
			local haba = hirogari(item, muki)
			min[index] = math.min(min[index], naka - haba)
			max[index] = math.max(max[index], naka + haba)
		end
	end
	local c: Vec = { x = moto.c.x, y = moto.c.y, z = moto.c.z }
	for index, muki in jiku do
		local mannaka = (min[index] + max[index]) / 2
		c.x += muki.x * mannaka
		c.y += muki.y * mannaka
		c.z += muki.z * mannaka
	end
	return {
		c = c,
		x = moto.x,
		y = moto.y,
		z = moto.z,
		h = { x = (max[1] - min[1]) / 2, y = (max[2] - min[2]) / 2, z = (max[3] - min[3]) / 2 },
	}
end

-- 箱がまっすぐ立っているか（箱の Y の軸が上か下を向く）。yurusu は上下の成分が 1 から外れてよい分
function OkimonoAtari.tatteiru(hako: Hako, yurusu: number): boolean
	return math.abs(hako.y.y) >= 1 - yurusu
end

-- 立っている箱の長い向き（ワールドの X か Z）と、その向きの中心の座標・半分の長さ、直角な水平の向きの中心の座標・半分の厚み。
-- 長い向きがワールドの軸に沿っていなければ nil
function OkimonoAtari.nagateOf(hako: Hako): (("X" | "Z")?, number, number, number, number)
	local nagai = if hako.h.x >= hako.h.z then hako.x else hako.z
	local nagasa = math.max(hako.h.x, hako.h.z)
	local atsusa = math.min(hako.h.x, hako.h.z)
	if math.abs(nagai.x) >= JIKU_SHIKII then
		return "X", hako.c.x, nagasa, hako.c.z, atsusa
	elseif math.abs(nagai.z) >= JIKU_SHIKII then
		return "Z", hako.c.z, nagasa, hako.c.x, atsusa
	end
	return nil, 0, 0, 0, 0
end

-- 立っている箱 hako の、長い向き jiku の座標 a〜b の部分。厚みは atsusaMin より薄くせず、高さは下の端をそのままに
-- takasaMin より低くしない
function OkimonoAtari.kiru(
	hako: Hako,
	jiku: "X" | "Z",
	a: number,
	b: number,
	atsusaMin: number,
	takasaMin: number
): Hako
	local nagaiX = hako.h.x >= hako.h.z
	local takasa = math.max(hako.h.y, takasaMin / 2)
	local c: Vec = { x = hako.c.x, y = hako.c.y - hako.h.y + takasa, z = hako.c.z }
	if jiku == "X" then
		c.x = (a + b) / 2
	else
		c.z = (a + b) / 2
	end
	local nagasa = math.abs(b - a) / 2
	local atsusa = math.max(math.min(hako.h.x, hako.h.z), atsusaMin / 2)
	return {
		c = c,
		x = hako.x,
		y = hako.y,
		z = hako.z,
		h = {
			x = if nagaiX then nagasa else atsusa,
			y = takasa,
			z = if nagaiX then atsusa else nagasa,
		},
	}
end

-- 点 (x, z) から、立っている箱の足もとの形までの水平の距離（中なら 0）
function OkimonoAtari.suiheiKyori(hako: Hako, x: number, z: number): number
	local dx, dz = x - hako.c.x, z - hako.c.z
	local u = math.max(math.abs(dx * hako.x.x + dz * hako.x.z) - hako.h.x, 0)
	local v = math.max(math.abs(dx * hako.z.x + dz * hako.z.z) - hako.h.z, 0)
	return math.sqrt(u * u + v * v)
end

-- 拠点を囲む柵の線の 1 辺。jiku は辺に沿う向き、sen は辺の位置（jiku が X なら z、Z なら x）、soto は外を向く符号、
-- kara から made へ一周の順に進む
type Hen = { jiku: "X" | "Z", sen: number, soto: number, kara: number, made: number }

-- 辺を刻んだ 1 つ。t は辺に沿う座標の真ん中、w は幅、oou は柵がある、aku は線の内と外の両方が通れる範囲の中
type Masu = { hen: number, t: number, w: number, oou: boolean, aku: boolean, nuke: boolean }

-- 辺に乗った柵の部品（辺に沿う座標の範囲）
type Noru = { index: number, hen: number, lo: number, hi: number }

local function pointOf(hen: Hen, t: number, zure: number): (number, number)
	if hen.jiku == "X" then
		return t, hen.sen + hen.soto * zure
	end
	return hen.sen + hen.soto * zure, t
end

-- 続いているマスの並び narabi（一周の順）の中で、柵の無いマスの続きのうち一番広い幅。isshu なら終わりと始まりもつなぐ
local function akiOf(masu: { Masu }, narabi: { number }, isshu: boolean): number
	local hajime = 1
	if isshu then
		-- 柵のあるマスから数え始める（切れ目が終わりと始まりにまたがっても 1 つに数える）
		for index, i in narabi do
			if masu[i].oou then
				hajime = index
				break
			end
		end
	end
	local saidai, ima = 0, 0
	for step = 0, #narabi - 1 do
		local item = masu[narabi[(hajime - 1 + step) % #narabi + 1]]
		if item.oou then
			ima = 0
		else
			ima += item.w
			saidai = math.max(saidai, ima)
		end
	end
	return saidai
end

-- 柵の部品ごとに、当たりにする箱と当たりにしない区間を決める。
-- saku は立っている柵の部品、kyoten は拠点の範囲、naka は点が通れる範囲の中か（道の障壁を置いていなければ、どこでも true）。
-- - 拠点の範囲の縁から SotoMax の内にあり、縁に沿う部品を、その拠点を囲む柵として、柵の線（四角の一周）の上を Kizami で刻む
-- - 線から内と外へ MiruKyori 離れた点がどちらも通れる範囲の中なら、そこは道が柵の線を横切る口。口の中に MonHaba より広い
--   柵の切れ目（門）があれば、口の中の柵を当たりにする。無ければ、口の中の柵は当たりにしない
-- - 当たりにする部分が NagasaMin より短ければ置かない。どの拠点の柵の線にも乗らない部品は、そのまま当たりにする
function OkimonoAtari.sakuKukan(
	saku: { Saku },
	kyoten: { Kyoten },
	naka: (x: number, z: number) -> boolean,
	settei: SakuSettei
): Kekka
	local kekka: { SakuKekka } = {}
	local kuchi: { Kuchi } = {}
	-- 拠点ごとの、柵の線に乗った部品と、縁から線までの距離（一番外の部品に合わせる）
	local noruOf: { [number]: { Noru } } = {}
	local sotoOf: { [number]: number } = {}
	for index, item in saku do
		local jiku, naga, nagaHan, yoko = OkimonoAtari.nagateOf(item.hako)
		local entry: SakuKekka = { name = item.name, kyoten = nil, jiku = jiku, atari = {}, nuke = {}, nokori = {} }
		kekka[index] = entry
		local erabi: number? = nil
		local erabiHen, erabiSoto = 0, math.huge
		if jiku then
			for k, kyo in kyoten do
				-- 辺に沿う向きの拠点の中心と半分の大きさ、直角な向きの拠点の中心と半分の大きさ
				local sc, sh = if jiku == "X" then kyo.x else kyo.z, if jiku == "X" then kyo.hx else kyo.hz
				local yc, yh = if jiku == "X" then kyo.z else kyo.x, if jiku == "X" then kyo.hz else kyo.hx
				local soto = math.abs(yoko - yc) - yh
				local osamaru = naga - nagaHan >= sc - sh - settei.SotoMax - EPS
					and naga + nagaHan <= sc + sh + settei.SotoMax + EPS
				if osamaru and math.abs(soto) <= settei.SotoMax and math.abs(soto) < math.abs(erabiSoto) then
					erabi = k
					erabiSoto = soto
					-- 辺の番号は一周の順（北・東・南・西）
					erabiHen = if jiku == "X" then (if yoko < yc then 1 else 3) else (if yoko > yc then 2 else 4)
				end
			end
		end
		if erabi then
			entry.kyoten = kyoten[erabi].id
			noruOf[erabi] = noruOf[erabi] or {}
			table.insert(noruOf[erabi], { index = index, hen = erabiHen, lo = naga - nagaHan, hi = naga + nagaHan })
			sotoOf[erabi] = math.max(sotoOf[erabi] or -math.huge, erabiSoto)
		else
			table.insert(entry.atari, item.hako)
		end
	end

	for k, kyo in kyoten do
		local noru = noruOf[k]
		if not noru then
			continue
		end
		local ax, az = kyo.hx + sotoOf[k], kyo.hz + sotoOf[k]
		local hen: { Hen } = {
			{ jiku = "X", sen = kyo.z - az, soto = -1, kara = kyo.x - ax, made = kyo.x + ax },
			{ jiku = "Z", sen = kyo.x + ax, soto = 1, kara = kyo.z - az, made = kyo.z + az },
			{ jiku = "X", sen = kyo.z + az, soto = 1, kara = kyo.x + ax, made = kyo.x - ax },
			{ jiku = "Z", sen = kyo.x - ax, soto = -1, kara = kyo.z + az, made = kyo.z - az },
		}
		local masu: { Masu } = {}
		for h, item in hen do
			local nagasa = math.abs(item.made - item.kara)
			local kazu = math.max(1, math.ceil(nagasa / settei.Kizami - EPS))
			for i = 1, kazu do
				local t = item.kara + (item.made - item.kara) * (i - 0.5) / kazu
				local oou = false
				for _, n in noru do
					if n.hen == h and t >= n.lo - EPS and t <= n.hi + EPS then
						oou = true
						break
					end
				end
				local ux, uz = pointOf(item, t, -settei.MiruKyori)
				local sx, sz = pointOf(item, t, settei.MiruKyori)
				table.insert(
					masu,
					{ hen = h, t = t, w = nagasa / kazu, oou = oou, aku = naka(ux, uz) and naka(sx, sz), nuke = false }
				)
			end
		end
		-- 口（aku の続き）を一周の順に集める。全部が口（道の障壁が無い）なら 1 つの口にする
		local tomari: number? = nil
		for i, item in masu do
			if not item.aku then
				tomari = i
				break
			end
		end
		local narabi: { { number } } = {}
		if not tomari then
			local zenbu = {}
			for i in masu do
				table.insert(zenbu, i)
			end
			table.insert(narabi, zenbu)
		else
			local ima: { number }? = nil
			for step = 1, #masu do
				local i = (tomari - 1 + step) % #masu + 1
				if masu[i].aku then
					if not ima then
						ima = {}
						table.insert(narabi, ima)
					end
					table.insert(ima :: { number }, i)
				else
					ima = nil
				end
			end
		end
		for _, list in narabi do
			local haba = 0
			for _, i in list do
				haba += masu[i].w
			end
			local aki = akiOf(masu, list, tomari == nil)
			local nuke = aki < settei.MonHaba
			if nuke then
				for _, i in list do
					masu[i].nuke = true
				end
			end
			local saisho, saigo = masu[list[1]], masu[list[#list]]
			local kx, kz = pointOf(hen[saisho.hen], saisho.t, 0)
			local mx, mz = pointOf(hen[saigo.hen], saigo.t, 0)
			table.insert(kuchi, {
				kyoten = kyo.id,
				haba = haba,
				aki = aki,
				nuke = nuke,
				kara = { x = kx, z = kz },
				made = { x = mx, z = mz },
			})
		end
		-- 部品ごとに、当たりにしないマスを区間にまとめ、残りを当たりにする
		for _, n in noru do
			local entry = kekka[n.index]
			local jiku = entry.jiku :: "X" | "Z"
			local nuke: { Kukan } = {}
			for _, item in masu do
				if item.hen == n.hen and item.nuke then
					local a, b = math.max(item.t - item.w / 2, n.lo), math.min(item.t + item.w / 2, n.hi)
					if b > a then
						table.insert(nuke, { a = a, b = b })
					end
				end
			end
			table.sort(nuke, function(p, q)
				return p.a < q.a
			end)
			local matomeru: { Kukan } = {}
			for _, item in nuke do
				local mae = matomeru[#matomeru]
				if mae and item.a <= mae.b + EPS then
					mae.b = math.max(mae.b, item.b)
				else
					table.insert(matomeru, { a = item.a, b = item.b })
				end
			end
			entry.nuke = matomeru
			local hajime = n.lo
			local function oku(a: number, b: number)
				if b - a >= settei.NagasaMin then
					table.insert(
						entry.atari,
						OkimonoAtari.kiru(saku[n.index].hako, jiku, a, b, settei.AtsusaMin, settei.TakasaMin)
					)
					table.insert(entry.nokori, { a = a, b = b })
				end
			end
			for _, item in matomeru do
				oku(hajime, item.a)
				hajime = item.b
			end
			oku(hajime, n.hi)
		end
	end
	return { saku = kekka, kuchi = kuchi }
end

-- 当たりにしない区間（nuke）のある柵を、口の区間で切った見える形にする（#129 の PM判断 2026-11-20 11:45。柵に門が無いのに
-- 通路が横切る所で、見える柵をすり抜けないように、見える口を通路に合わせる）。
-- saku は sakuKukan に渡した部品、kekka はその結果。見える区間は当たりにした区間（nokori）と同じで、見える箱は元の部品の
-- 厚み・高さ・向きのまま、長さだけを変える（口の端に柱は足さない）。nuke の無い柵は入れない（元の部品をそのまま見せる）
function OkimonoAtari.kittaSaku(saku: { Saku }, kekka: Kekka): { Kitta }
	local list: { Kitta } = {}
	for index, item in kekka.saku do
		local jiku = item.jiku
		if not jiku or #item.nuke == 0 then
			continue
		end
		local kukan: { Kukan } = {}
		local mieru: { Hako } = {}
		for _, nokori in item.nokori do
			table.insert(kukan, { a = nokori.a, b = nokori.b })
			table.insert(mieru, OkimonoAtari.kiru(saku[index].hako, jiku, nokori.a, nokori.b, 0, 0))
		end
		table.insert(list, { index = index, name = item.name, jiku = jiku, kukan = kukan, mieru = mieru })
	end
	return list
end

return OkimonoAtari
