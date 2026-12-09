--!strict
local Config = require("./Config")
local Haichi = require("./Haichi")
local HeiKumi = require("./HeiKumi")
local HeiKumiNarabi = require("./HeiKumiNarabi")
local Motions = require("./Motions")
local Stages = require("./Stages")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- 値を固定した決まり（Config.luau の値を調整してもテストが揺れないように）
local PARAMS: HeiKumiNarabi.Params = {
	Retsu = 2,
	Yoko = 15,
	Aida = 3,
	RetsuAida = 3,
	Chidori = 0.5,
	Ushiro = 5,
	Yurumi = 0.6,
	MukiKae = 30,
	AnaYoyu = 0.7,
	HakoYoyu = 1,
	AnaMachi = 2,
}

local function narabiOf(mukiX: number, mukiZ: number, params: HeiKumiNarabi.Params?): HeiKumiNarabi.Narabi
	return { mukiX = mukiX, mukiZ = mukiZ, params = params or PARAMS }
end

local function zureOf(narabi: HeiKumiNarabi.Narabi, seki: number): HeiKumiNarabi.Point
	local zure = HeiKumiNarabi.zureOf(narabi, seki)
	assert(zure, `席 {seki} が無い`)
	return zure
end

-- 席 1〜kazu のうち、いちばん近い 2 つの席の間
local function saishoAida(narabi: HeiKumiNarabi.Narabi, kazu: number): number
	local saisho = math.huge
	for a = 1, kazu do
		local pa = zureOf(narabi, a)
		for b = a + 1, kazu do
			local pb = zureOf(narabi, b)
			saisho = math.min(saisho, math.sqrt((pa.x - pb.x) ^ 2 + (pa.z - pb.z) ^ 2))
		end
	end
	return saisho
end

test(
	"並べ方は組で選ぶ。行の無い組・組の無い種類・飛び道具の欄の無い部隊は nil（今までどおりの円）",
	function()
		local section: Config.TobidoguKumi = {
			Utsuri = 0.15,
			UtsuUtsuri = 0.02,
			Iri = 0.2,
			MukiYurumi = 6,
			KakuKyori = 180,
			Narabi = { Teppo = PARAMS },
		}
		expect(HeiKumiNarabi.paramsOf("Teppo", section)).toBe(PARAMS)
		expect(HeiKumiNarabi.paramsOf("Yumi", section)).toBe(nil)
		expect(HeiKumiNarabi.paramsOf(nil, section)).toBe(nil)
		expect(HeiKumiNarabi.paramsOf(12, section)).toBe(nil)
		-- 並べ方の表の無い設定（#403 までの形）は、どの組も nil
		local mae: Config.TobidoguKumi =
			{ Utsuri = 0.15, UtsuUtsuri = 0.02, Iri = 0.2, MukiYurumi = 6, KakuKyori = 180 }
		expect(HeiKumiNarabi.paramsOf("Teppo", mae)).toBe(nil)
		-- Config.luau の行は、どれも組にある（Motions.HeiKumi）。鉄砲の組には行がある
		local hyo = Config.Tobidogu.Kumi.Narabi
		assert(hyo, "Config.Tobidogu.Kumi.Narabi が無い")
		for kumi in hyo do
			expect(HeiKumi.aruKa(kumi)).toBe(true)
		end
		expect(HeiKumiNarabi.paramsOf(Config.Tobidogu.Shurui.Teppo.Kumi)).toBe(hyo.Teppo)
		expect(hyo.Teppo ~= nil).toBe(true)
	end
)

test(
	"伊賀1〜3 の部隊は、並べ方も銃口の火もモーションの組も引かない（飛び道具の欄が無い）。画面上の体の上限は 160 のまま",
	function()
		local mita = 0
		for id in Stages.definitions do
			local haichi = Haichi.get(id)
			local prefix = string.sub(id, 1, 4)
			if not haichi or not (prefix == "Iga1" or prefix == "Iga2" or prefix == "Iga3") then
				continue
			end
			for _, butai in haichi.butai do
				mita += 1
				-- 組は部隊の飛び道具の種類の行からだけ引く（TobidoguService.kumiOf）。欄が無ければ組も無い
				local tobidogu = butai.tobidogu
				expect(tobidogu).toBe(nil)
				local shurui = if tobidogu then Config.Tobidogu.Shurui[tobidogu.shurui] else nil
				local kumi = if shurui then shurui.Kumi else nil
				expect(HeiKumiNarabi.paramsOf(kumi)).toBe(nil)
				expect(HeiKumi.hiOf(kumi)).toBe(nil)
				expect(HeiKumi.aruKa(kumi)).toBe(false)
			end
		end
		expect(mita > 0).toBe(true)
		expect(Config.GeninKotai.MaxKotai).toBe(160)
		-- 組のある種類でも、ID は足していない（クリップの公開は別の話。骨の表のまま）
		for _, hyo in Motions.HeiKumi do
			for _, id in hyo do
				expect(id).toBe(0)
			end
		end
	end
)

test(
	"席は帯の元の後ろに横 2 列: 前の列は Ushiro 後ろ、後ろの列はさらに RetsuAida 後ろ。30 席は 15 ずつ",
	function()
		local kazu: { [number]: number } = {}
		for seki = 1, 30 do
			local retsu, ban = HeiKumiNarabi.retsuOf(seki, PARAMS)
			local mae, yoko = HeiKumiNarabi.ichiOf(seki, PARAMS)
			assert(retsu and ban and mae and yoko, `席 {seki} が無い`)
			kazu[retsu] = (kazu[retsu] or 0) + 1
			-- どの席も帯の元より後ろ
			expect(mae < 0).toBe(true)
			expect(mae).toBeNear(if retsu == 1 then -5 else -8, 1e-9)
		end
		expect(kazu).toEqual({ 15, 15 })
		-- 番号の小さい順に、前の列 → 後ろの列 → その隣
		expect({ HeiKumiNarabi.retsuOf(1, PARAMS) }).toEqual({ 1, 0 })
		expect({ HeiKumiNarabi.retsuOf(2, PARAMS) }).toEqual({ 2, 0 })
		expect({ HeiKumiNarabi.retsuOf(3, PARAMS) }).toEqual({ 1, 1 })
		expect({ HeiKumiNarabi.retsuOf(30, PARAMS) }).toEqual({ 2, 14 })
		-- 席の無い番号
		expect(HeiKumiNarabi.retsuOf(0, PARAMS)).toBe(nil)
		expect(HeiKumiNarabi.retsuOf(1.5, PARAMS)).toBe(nil)
		expect(HeiKumiNarabi.ichiOf(-1, PARAMS)).toBe(nil)
		expect(HeiKumiNarabi.zureOf(narabiOf(0, -1), 0)).toBe(nil)
	end
)

test(
	"列の中は真ん中から左右へ交互に Aida ずつ広がり、後ろの列は半分ずれる（列は帯の元を中心に並ぶ）",
	function()
		local mae: { number } = {}
		local ushiro: { number } = {}
		for seki = 1, 30 do
			local retsu = HeiKumiNarabi.retsuOf(seki, PARAMS)
			local _, yoko = HeiKumiNarabi.ichiOf(seki, PARAMS)
			assert(retsu and yoko, `席 {seki} が無い`)
			table.insert(if retsu == 1 then mae else ushiro, yoko)
		end
		expect({ mae[1], mae[2], mae[3], mae[4], mae[5] }).toEqual({ 0, -3, 3, -6, 6 })
		expect({ ushiro[1], ushiro[2], ushiro[3], ushiro[4] }).toEqual({ 1.5, -1.5, 4.5, -4.5 })
		-- 埋まった席の数がいくつでも、前の列の真ん中は帯の元から Aida の半分より外れない
		for kazu = 1, 15 do
			local wa = 0
			for index = 1, kazu do
				wa += mae[index]
			end
			expect(math.abs(wa / kazu) <= PARAMS.Aida / 2 + 1e-9).toBe(true)
		end
		table.sort(mae)
		table.sort(ushiro)
		for index = 2, 15 do
			expect(mae[index] - mae[index - 1]).toBeNear(3, 1e-9)
			expect(ushiro[index] - ushiro[index - 1]).toBeNear(3, 1e-9)
		end
		expect(mae[1]).toBeNear(-21, 1e-9)
		expect(mae[15]).toBeNear(21, 1e-9)
		expect(ushiro[1]).toBeNear(-19.5, 1e-9)
		expect(ushiro[15]).toBeNear(22.5, 1e-9)
	end
)

test(
	"列は並びの向きと直角。どの向きでも、席は帯の元の後ろで、体どうしは重ならない",
	function()
		local muki = { { 0, -1 }, { 1, 0 }, { 0, 1 }, { -1, 0 }, { math.sqrt(0.5), -math.sqrt(0.5) }, { 0.6, 0.8 } }
		for _, m in muki do
			local narabi = narabiOf(m[1], m[2])
			local saki = zureOf(narabi, 1)
			for seki = 1, 30 do
				local zure = zureOf(narabi, seki)
				local retsu = HeiKumiNarabi.retsuOf(seki, PARAMS)
				-- 並びの向きへの距離は列ごとに同じ（= 列は向きと直角）で、負（帯の元の後ろ）
				local mae = zure.x * m[1] + zure.z * m[2]
				expect(mae).toBeNear(if retsu == 1 then -5 else -8, 1e-9)
				-- 同じ列の席どうしを結ぶ線は、並びの向きと直角
				if retsu == 1 then
					expect((zure.x - saki.x) * m[1] + (zure.z - saki.z) * m[2]).toBeNear(0, 1e-9)
				end
			end
			-- 隣の席との間は Aida、前後の列の斜めの間も Aida より広い
			expect(saishoAida(narabi, 30)).toBeNear(3, 1e-9)
		end
		-- 北（z の -）を向いた時、右（東 = x の +）が横の正
		local kita = narabiOf(0, -1)
		expect(zureOf(kita, 1)).toEqual({ x = 0, z = 5 })
		expect(zureOf(kita, 2).x).toBeNear(1.5, 1e-9)
		expect(zureOf(kita, 2).z).toBeNear(8, 1e-9)
		expect(zureOf(kita, 5).x).toBeNear(3, 1e-9)
	end
)

test(
	"席の場所は番号だけで決まる（個体の数で変わらない）。1 列の席は Yoko までで、多い分は後ろの列へ",
	function()
		local narabi = narabiOf(0, -1)
		-- 31 席目は 3 列目の真ん中（帯の元から Ushiro + 2 × RetsuAida 後ろ）、32 席目は 4 列目
		expect({ HeiKumiNarabi.retsuOf(31, PARAMS) }).toEqual({ 3, 0 })
		expect({ HeiKumiNarabi.retsuOf(32, PARAMS) }).toEqual({ 4, 0 })
		expect(zureOf(narabi, 31)).toEqual({ x = 0, z = 11 })
		expect(zureOf(narabi, 32).z).toBeNear(14, 1e-9)
		expect(zureOf(narabi, 32).x).toBeNear(1.5, 1e-9)
		-- 60 席でも重ならない
		expect(saishoAida(narabi, 60)).toBeNear(3, 1e-9)
		-- Yoko を絞ると、その数で折り返す
		local semai: HeiKumiNarabi.Params = table.clone(PARAMS)
		semai.Yoko = 4
		local kazu: { [number]: number } = {}
		for seki = 1, 20 do
			local retsu = HeiKumiNarabi.retsuOf(seki, semai)
			assert(retsu, `席 {seki} が無い`)
			kazu[retsu] = (kazu[retsu] or 0) + 1
			local _, yoko = HeiKumiNarabi.ichiOf(seki, semai)
			assert(yoko, `席 {seki} が無い`)
			expect(math.abs(yoko) <= 6 + 1e-9).toBe(true)
		end
		expect(kazu).toEqual({ 4, 4, 4, 4, 2, 2 })
	end
)

test("空いている席は番号のいちばん小さい席", function()
	expect(HeiKumiNarabi.akiOf({})).toBe(1)
	expect(HeiKumiNarabi.akiOf({ true, true, true })).toBe(4)
	expect(HeiKumiNarabi.akiOf({ [1] = true, [2] = true, [4] = true })).toBe(3)
	expect(HeiKumiNarabi.akiOf({ [2] = true })).toBe(1)
end)

test(
	"並びの向きは、狙う向きが MukiKae 度より大きく外れた時だけ替える。まだ無ければ狙う向き",
	function()
		local function muki(kaku: number): (number, number)
			return math.sin(math.rad(kaku)), -math.cos(math.rad(kaku))
		end
		-- まだ無い: 狙う向き（長さ 1 に直す）
		local x, z = HeiKumiNarabi.mukiOf(nil, nil, 0, -4, PARAMS)
		expect({ x, z }).toEqual({ 0, -1 })
		-- 29 度は替えない、31 度は替える
		local ax, az = muki(29)
		x, z = HeiKumiNarabi.mukiOf(0, -1, ax, az, PARAMS)
		expect({ x, z }).toEqual({ 0, -1 })
		local bx, bz = muki(31)
		x, z = HeiKumiNarabi.mukiOf(0, -1, bx, bz, PARAMS)
		assert(x and z, "向きが無い")
		expect(x).toBeNear(bx, 1e-9)
		expect(z).toBeNear(bz, 1e-9)
		-- 反対向きも替える
		x, z = HeiKumiNarabi.mukiOf(0, -1, 0, 1, PARAMS)
		expect({ x, z }).toEqual({ 0, 1 })
		-- 狙う向きに長さが無ければ今のまま（無ければ無いまま）
		x, z = HeiKumiNarabi.mukiOf(0, -1, 0, 0, PARAMS)
		expect({ x, z }).toEqual({ 0, -1 })
		x, z = HeiKumiNarabi.mukiOf(nil, nil, 0, 0, PARAMS)
		expect(x).toBe(nil)
		expect(z).toBe(nil)
		x, z = HeiKumiNarabi.mukiOf(0, -1, 0 / 0, 1, PARAMS)
		expect({ x, z }).toEqual({ 0, -1 })
	end
)

test("席へ歩く体の歩く先は、席の先へ延ばした点（席と同じ点にいれば席）", function()
	local x, z = HeiKumiNarabi.sakiOf(0, 0, 3, 4, 0.8)
	expect(x).toBeNear(3 + 0.6 * 0.8, 1e-9)
	expect(z).toBeNear(4 + 0.8 * 0.8, 1e-9)
	-- 延ばした点の手前 0.8 は席
	expect(math.sqrt((x - 3) ^ 2 + (z - 4) ^ 2)).toBeNear(0.8, 1e-9)
	expect({ HeiKumiNarabi.sakiOf(3, 4, 3, 4, 0.8) }).toEqual({ 3, 4 })
	expect({ HeiKumiNarabi.sakiOf(0, 0, 3, 4, 0) }).toEqual({ 3, 4 })
end)

test(
	"Config.luau の鉄砲の組の並べ方: 2 列で、どの席も帯の元の後ろ、体どうしが重ならない間、着く幅は歩く体の止まる手前より狭い",
	function()
		local params = HeiKumiNarabi.paramsOf("Teppo")
		assert(params, "鉄砲の組の並べ方が無い")
		expect(params.Retsu).toBe(2)
		-- 30 体の隊で、穴に掛かる席を飛ばしても 2 列に収まる（1 列 15 席より多い）
		expect(params.Yoko > 15).toBe(true)
		expect(params.Ushiro >= 0).toBe(true)
		expect(params.RetsuAida > 0).toBe(true)
		expect(params.Chidori >= 0 and params.Chidori < 1).toBe(true)
		expect(params.MukiKae > 0 and params.MukiKae <= 180).toBe(true)
		-- 着いたとみなす幅は、歩く体が目標の手前で止まる距離（0.8。EnemyService の ARRIVAL_GAP）より狭く、隣の席との間の半分より狭い
		expect(params.Yurumi > 0 and params.Yurumi < 0.8).toBe(true)
		expect(params.Yurumi * 2 < params.Aida).toBe(true)
		local narabi = narabiOf(0.6, 0.8, params)
		local seki = params.Retsu * params.Yoko
		for index = 1, seki do
			local mae = HeiKumiNarabi.ichiOf(index, params)
			assert(mae, `席 {index} が無い`)
			expect(mae <= -params.Ushiro + 1e-9).toBe(true)
			local retsu = HeiKumiNarabi.retsuOf(index, params)
			expect(retsu == 1 or retsu == 2).toBe(true)
		end
		-- 体の見た目の幅（肩幅の例 2）より、席の間が広い。着く幅のぶん両方が寄っても重ならない
		expect(saishoAida(narabi, seki + params.Yoko) - params.Yurumi * 2 >= 1.5).toBe(true)
		-- 前の列は、隊の位置（帯の元）に立つ将の体の周りの穴（将の体の半径 2 + 下忍の体の半径 2 + ShoAna）に余裕を足した
		-- 円にかからない（将が帯の元にいれば、列は割れない）
		local ana = { { x = 0, z = 0, radius = 2 + 2 + Config.Kasanari.ShoAna } }
		expect(params.Ushiro >= 2 + 2 + Config.Kasanari.ShoAna + params.AnaYoyu).toBe(true)
		for index = 1, 30 do
			expect(HeiKumiNarabi.sekiKakaruKa(narabi, { x = 0, z = 0 }, index, ana)).toBe(false)
		end
		-- 穴の余裕は着く幅より広い（席に着いた体が穴に入らない）。掛かった席を返すまでの秒がある
		expect(params.AnaYoyu > params.Yurumi).toBe(true)
		expect(params.HakoYoyu >= 0).toBe(true)
		expect(params.AnaMachi > 0).toBe(true)
		-- 幅 16・奥行き 3 の竹束が 2 列の上に寝て、将が列の別の所に立っても、30 体は 2 列のまま
		local kita = narabiOf(0, -1, params)
		kita.hako = { { x = 0, z = params.Ushiro + params.RetsuAida / 2, ux = 1, uz = 0, hx = 8, hz = 1.5 } }
		local tsumatta: { [number]: boolean } = {}
		for _ = 1, 30 do
			local erabi = HeiKumiNarabi.sekiErabu(
				kita,
				{ x = 0, z = 0 },
				tsumatta,
				{ { x = 12, z = params.Ushiro + params.RetsuAida / 2, radius = 5 } }
			)
			tsumatta[erabi] = true
			local retsu = HeiKumiNarabi.retsuOf(erabi, params)
			expect(retsu == 1 or retsu == 2).toBe(true)
		end
		-- 将が前の列の真ん中に立っても、30 体は 2 列のまま（飛ばした分は外側の席）
		local naka = HeiKumiNarabi.zureOf(narabi, 1)
		assert(naka, "席 1 が無い")
		local umatta: { [number]: boolean } = {}
		for _ = 1, 30 do
			local erabi = HeiKumiNarabi.sekiErabu(
				narabi,
				{ x = 0, z = 0 },
				umatta,
				{ { x = naka.x, z = naka.z, radius = 5 } }
			)
			umatta[erabi] = true
			local retsu = HeiKumiNarabi.retsuOf(erabi, params)
			expect(retsu == 1 or retsu == 2).toBe(true)
		end
	end
)

-- ここから、穴と箱に掛かる席を飛ばす配り方（#425 の 2026-12-08 の Studio の直し）

-- 席を kazu 体ぶん、番号の小さい順に配る（EnemyService.sekiWoKubaru と同じ配り方）
local function kubaru(
	narabi: HeiKumiNarabi.Narabi,
	moto: HeiKumiNarabi.Point?,
	ana: { HeiKumiNarabi.Ana },
	kazu: number
): { number }
	local umatta: { [number]: boolean } = {}
	local seki: { number } = {}
	for _ = 1, kazu do
		local erabi = HeiKumiNarabi.sekiErabu(narabi, moto, umatta, ana)
		assert(erabi, "配る席が無い")
		umatta[erabi] = true
		table.insert(seki, erabi)
	end
	return seki
end

test(
	"穴も箱も無い時の配り方は、番号の小さい順のまま（今までの並びと同じ）。帯の元が分からない時も同じ",
	function()
		local narabi = narabiOf(0, -1)
		local moto = { x = 100, z = -50 }
		local narabe: { number } = {}
		for index = 1, 30 do
			narabe[index] = index
		end
		expect(kubaru(narabi, moto, {}, 30)).toEqual(narabe)
		expect(kubaru(narabi, nil, { { x = 100, z = -45, radius = 5 } }, 30)).toEqual(narabe)
		local hakoNashi = narabiOf(0, -1)
		hakoNashi.hako = {}
		expect(kubaru(hakoNashi, moto, {}, 30)).toEqual(narabe)
		-- 遠い穴と箱は掛からない
		local toi = narabiOf(0, -1)
		toi.hako = { { x = 100, z = 40, ux = 1, uz = 0, hx = 8, hz = 1.5 } }
		expect(kubaru(toi, moto, { { x = 160, z = -50, radius = 5 } }, 30)).toEqual(narabe)
		-- 空いている席から（埋まった席は飛ばす）
		expect(HeiKumiNarabi.sekiErabu(narabi, moto, { [1] = true, [2] = true, [4] = true }, {})).toBe(3)
	end
)

test(
	"将の体の周りの穴に掛かる席は配らない: 配った席はどれも穴の外で、列は穴の左右に割れ、列の数は 2 のまま、体どうしは重ならない",
	function()
		local params: HeiKumiNarabi.Params = table.clone(PARAMS)
		params.Yoko = 20
		local moto = { x = 100, z = -50 }
		for _, m in { { 0, -1 }, { 1, 0 }, { 0.6, 0.8 } } do
			local narabi = narabiOf(m[1], m[2], params)
			-- 将は、前の列の真ん中の席の上（帯の元から Ushiro 後ろ）に立つ。穴の半径 5（将 2 + 下忍 2 + ShoAna 1）
			local naka = zureOf(narabi, 1)
			local ana = { { x = moto.x + naka.x, z = moto.z + naka.z, radius = 5 } }
			local seki = kubaru(narabi, moto, ana, 30)
			local kazu: { [number]: number } = {}
			local hidari, migi = 0, 0
			for a, index in seki do
				-- 穴（半径 + 余裕）の外
				expect(HeiKumiNarabi.sekiKakaruKa(narabi, moto, index, ana)).toBe(false)
				local pa = zureOf(narabi, index)
				local dx, dz = moto.x + pa.x - ana[1].x, moto.z + pa.z - ana[1].z
				expect(math.sqrt(dx * dx + dz * dz) >= 5 + params.AnaYoyu - 1e-9).toBe(true)
				-- 列は 2 のまま
				local retsu = HeiKumiNarabi.retsuOf(index, params)
				assert(retsu, `席 {index} が無い`)
				kazu[retsu] = (kazu[retsu] or 0) + 1
				-- 前の列は穴の左右に分かれる
				local _, yoko = HeiKumiNarabi.ichiOf(index, params)
				assert(yoko, `席 {index} が無い`)
				if retsu == 1 then
					if yoko < 0 then
						hidari += 1
					else
						migi += 1
					end
				end
				-- 体どうしは重ならない（間は Aida 以上）
				for b = a + 1, #seki do
					local pb = zureOf(narabi, seki[b])
					expect(math.sqrt((pa.x - pb.x) ^ 2 + (pa.z - pb.z) ^ 2) >= params.Aida - 1e-9).toBe(true)
				end
			end
			expect(#seki).toBe(30)
			expect((kazu[1] or 0) + (kazu[2] or 0)).toBe(30)
			expect(kazu[3]).toBe(nil)
			expect(hidari > 0 and migi > 0).toBe(true)
			expect(math.abs(hidari - migi) <= 1).toBe(true)
			-- 飛ばしたのは掛かる席だけ（掛からない席を、番号の小さい順に全部使っている）
			local saigo = 0
			local tsukatta: { [number]: boolean } = {}
			for _, index in seki do
				saigo = math.max(saigo, index)
				tsukatta[index] = true
			end
			local tobashita = 0
			for index = 1, saigo do
				if not tsukatta[index] then
					tobashita += 1
					expect(HeiKumiNarabi.sekiKakaruKa(narabi, moto, index, ana)).toBe(true)
				end
			end
			-- 半径 5 + 余裕 0.7 の内: 前の列の真ん中の 3 席（横 0・±3）と、後ろの列の 4 席（横 ±1.5・±4.5。前後に 3 離れる）
			expect(tobashita).toBe(7)
			expect(tsukatta[1]).toBe(nil)
		end
	end
)

test(
	"遮る物の箱に掛かる席も配らない（箱は HakoYoyu だけ広げて見る。向きのある箱も）",
	function()
		local moto = { x = 0, z = 0 }
		-- 北を向いた並び（1 列 24 席）。前の列（z 5）の右寄りに、東西に長い竹束（半分の大きさ 4 × 1）を置く
		local params: HeiKumiNarabi.Params = table.clone(PARAMS)
		params.Yoko = 24
		local narabi = narabiOf(0, -1, params)
		narabi.hako = { { x = 7.5, z = 5, ux = 1, uz = 0, hx = 4, hz = 1 } }
		local seki = kubaru(narabi, moto, {}, 30)
		for _, index in seki do
			local zure = zureOf(narabi, index)
			-- 箱を 1 広げた範囲（x 2.5〜12.5、z 3〜7）の外
			expect(zure.x > 2.5 and zure.x < 12.5 and zure.z > 3 and zure.z < 7).toBe(false)
		end
		-- 前の列の横 3・6・9・12 の 4 席を飛ばす。後ろの列（z 8）は掛からない
		local tsukatta: { [number]: boolean } = {}
		for _, index in seki do
			tsukatta[index] = true
		end
		local tobashita: { number } = {}
		for index = 1, 34 do
			if not tsukatta[index] then
				local _, yoko = HeiKumiNarabi.ichiOf(index, params)
				assert(yoko, `席 {index} が無い`)
				expect(HeiKumiNarabi.retsuOf(index, params)).toBe(1)
				table.insert(tobashita, yoko)
			end
		end
		table.sort(tobashita)
		expect(tobashita).toEqual({ 3, 6, 9, 12 })
		-- 斜めの箱: 横の向きが (0.6, 0.8) の箱の中の点は掛かり、同じ距離でも箱の外の点は掛からない
		local naname = { { x = 0, z = 0, ux = 0.6, uz = 0.8, hx = 6, hz = 0.5 } }
		expect(HeiKumiNarabi.kakaruKa({ x = 3, z = 4 }, {}, naname, PARAMS)).toBe(true)
		expect(HeiKumiNarabi.kakaruKa({ x = -4, z = 3 }, {}, naname, PARAMS)).toBe(false)
		expect(HeiKumiNarabi.kakaruKa({ x = -0.8, z = 0.6 }, {}, naname, PARAMS)).toBe(true)
	end
)

test(
	"掛かるかは、穴は半径に AnaYoyu を足した円の内（縁の上は掛からない）。穴と箱がどの席にも掛かる時は配らない（nil。後ろで待つ）",
	function()
		expect(HeiKumiNarabi.kakaruKa({ x = 5.6, z = 0 }, { { x = 0, z = 0, radius = 5 } }, nil, PARAMS)).toBe(true)
		expect(HeiKumiNarabi.kakaruKa({ x = 5.7, z = 0 }, { { x = 0, z = 0, radius = 5 } }, nil, PARAMS)).toBe(false)
		expect(HeiKumiNarabi.kakaruKa({ x = 9, z = 0 }, { { x = 0, z = 0, radius = 5 } }, nil, PARAMS)).toBe(false)
		expect(HeiKumiNarabi.kakaruKa({ x = 9, z = 0 }, {}, nil, PARAMS)).toBe(false)
		-- 席の無い番号は掛からない
		local narabi = narabiOf(0, -1)
		expect(HeiKumiNarabi.sekiKakaruKa(narabi, { x = 0, z = 0 }, 0, { { x = 0, z = 5, radius = 5 } })).toBe(false)
		expect(HeiKumiNarabi.sekiKakaruKa(narabi, { x = 0, z = 0 }, 1, { { x = 0, z = 5, radius = 5 } })).toBe(true)
		-- 戦場ごと覆う穴: 掛かる席へは配らない（#425 の PM判断 2026-12-08 13:15 の後。前は空いている番号の小さい席）
		local hiroi = { { x = 0, z = 0, radius = 100000 } }
		expect(HeiKumiNarabi.sekiErabu(narabi, { x = 0, z = 0 }, {}, hiroi)).toBe(nil)
		expect(HeiKumiNarabi.sekiErabu(narabi, { x = 0, z = 0 }, { [1] = true }, hiroi)).toBe(nil)
		-- 帯の元が分からなければ掛かるかを見ない
		expect(HeiKumiNarabi.sekiErabu(narabi, nil, { [1] = true }, hiroi)).toBe(2)
	end
)

-- 席へ歩く体の動きを、EnemyService の updateEnemy と同じ順（戻る位置を穴の外へ → modoriSaki → anaYoke → 歩く先を延ばす）で
-- 30 秒ぶん進める。歩く体は、歩く先の手前 tomaru（EnemyService の ARRIVAL_GAP）で止まる。nobasu が false なら、穴を回る点を
-- 延ばさない（直す前の歩かせ方）。席に着いた（着く幅の内で止まった）体の数と、1.5 より近くに重なった体の組の数を返す
local function arukaseru(
	narabi: HeiKumiNarabi.Narabi,
	ana: { HeiKumiNarabi.Ana },
	seki: { number },
	nobasu: boolean
): (number, number)
	local EnemySpacing = require("./EnemySpacing")
	local params = narabi.params
	local tomaru = 0.8
	local karada: { { x: number, z: number, seki: number, spin: number, saki: HeiKumiNarabi.Point? } } = {}
	for index, ban in seki do
		-- 隊の位置の周りの半径 10 の円の中に散らす（黄金角）
		local kaku = index * 2.399963
		local reach = math.sqrt(index / #seki) * 10
		karada[index] = { x = math.cos(kaku) * reach, z = math.sin(kaku) * reach, seki = ban, spin = kaku }
	end
	local tsuita = 0
	for _ = 1, 120 do
		tsuita = 0
		for _, k in karada do
			local zure = zureOf(narabi, k.seki)
			local goal = EnemySpacing.anaSoto({ x = zure.x, z = zure.z }, ana, k.spin)
			local here = { x = k.x, z = k.z }
			local saki, aruku = EnemySpacing.modoriSaki(here, 2, goal, params.Yurumi, {}, k.spin, 0.3, 6, goal, 6)
			saki, aruku = EnemySpacing.anaYoke(here, saki, aruku, ana, k.spin, 8)
			k.saki = nil
			if not aruku then
				tsuita += 1
			elseif nobasu or (saki.x == goal.x and saki.z == goal.z) then
				local x, z = HeiKumiNarabi.sakiOf(k.x, k.z, saki.x, saki.z, tomaru)
				k.saki = { x = x, z = z }
			else
				k.saki = saki
			end
		end
		-- 判断の間隔 0.25 秒を、1/60 秒ずつ歩かせる（速さ 12）
		for _ = 1, 15 do
			for _, k in karada do
				local saki = k.saki
				if saki then
					local dx, dz = saki.x - k.x, saki.z - k.z
					local kyori = math.sqrt(dx * dx + dz * dz)
					if kyori > tomaru then
						local susumu = math.min(12 / 60, kyori)
						k.x += dx / kyori * susumu
						k.z += dz / kyori * susumu
					end
				end
			end
		end
	end
	local kasanari = 0
	for a = 1, #karada do
		for b = a + 1, #karada do
			if math.sqrt((karada[a].x - karada[b].x) ^ 2 + (karada[a].z - karada[b].z) ^ 2) < 1.5 then
				kasanari += 1
			end
		end
	end
	return tsuita, kasanari
end

test(
	"将の体の周りの穴を回って席へ歩く体は、30 体とも席に着き、重ならない（回る点を延ばさないと、手前で止まったまま着かない）",
	function()
		-- 値を固定した決まり（前の列は帯の元から 6 後ろ、1 列 24 席まで）
		local params: HeiKumiNarabi.Params = table.clone(PARAMS)
		params.Yoko = 24
		params.Ushiro = 6
		local narabi = narabiOf(0, -1, params)
		-- 将の立つ場所: 帯の元・列の中・列の後ろ
		for _, sho in { { 0, 0 }, { 0, 3 }, { 0, 6 }, { 2, 6 }, { -3, 7 }, { 4, 9 } } do
			local ana = { { x = sho[1], z = sho[2], radius = 5 } }
			local seki = kubaru(narabi, { x = 0, z = 0 }, ana, 30)
			local tsuita, kasanari = arukaseru(narabi, ana, seki, true)
			expect(tsuita).toBe(30)
			expect(kasanari).toBe(0)
			-- 同じ席・同じ始まりで、回る点を延ばさない歩かせ方（2026-12-08 の Studio で 30 体のうち 19 体しか着かなかった形）は、
			-- 着かない体が残る
			local mae = arukaseru(narabi, ana, seki, false)
			expect(mae < 30).toBe(true)
		end
		-- 穴が無ければ、どちらの歩かせ方でも 30 体とも着く
		local narabe = kubaru(narabi, { x = 0, z = 0 }, {}, 30)
		expect((arukaseru(narabi, {}, narabe, true))).toBe(30)
		expect((arukaseru(narabi, {}, narabe, false))).toBe(30)
	end
)

-- ここから、配る席の上限と席の四角（#425 の PM判断 2026-12-08 13:15）

-- EnemyService.sekiWoKubaru と同じ配り方を 1 回: ima は体ごとの今の席（nil は席無し。false は倒れた体）。持っている席は
-- そのまま、席の無い体は番号の小さい順に空いた席をもらう（無ければ nil のまま後ろで待つ）。新しい席の表を返す
local function haiseki(
	narabi: HeiKumiNarabi.Narabi,
	moto: HeiKumiNarabi.Point?,
	ana: { HeiKumiNarabi.Ana },
	ima: { number | false | nil },
	kazu: number
): { number | false | nil }
	local umatta: { [number]: boolean } = {}
	local tsugi: { number | false | nil } = {}
	for index = 1, kazu do
		local seki = ima[index]
		if seki == false then
			tsugi[index] = false
		elseif seki and not umatta[seki] then
			umatta[seki] = true
			tsugi[index] = seki
		end
	end
	for index = 1, kazu do
		if tsugi[index] == nil then
			local seki = HeiKumiNarabi.sekiErabu(narabi, moto, umatta, ana)
			if seki then
				umatta[seki] = true
				tsugi[index] = seki
			end
		end
	end
	return tsugi
end

-- 席の表の、列ごとの数（前の列から）と、席の無い生きている体の数
local function retsuKazu(
	narabi: HeiKumiNarabi.Narabi,
	seki: { number | false | nil },
	kazu: number
): ({ number }, number)
	local retsu: { number } = {}
	local machi = 0
	for index = 1, kazu do
		local ban = seki[index]
		if ban == nil then
			machi += 1
		elseif ban then
			local r = HeiKumiNarabi.sekiRetsuOf(narabi, ban)
			assert(r, `席 {ban} は配る席でない`)
			for i = #retsu + 1, r do
				retsu[i] = 0
			end
			retsu[r] += 1
		end
	end
	return retsu, machi
end

test(
	"配る席は前の 2 列（Config.luau の鉄砲の組で 48 席）まで: 30 体は [15, 15]、48 体は [24, 24]、78 体・153 体も [24, 24] で残りは後ろで待つ",
	function()
		local params = HeiKumiNarabi.paramsOf("Teppo") :: HeiKumiNarabi.Params
		expect(params.Retsu * params.Yoko).toBe(48)
		local moto = { x = 0, z = 0 }
		for _, m in { { 0, -1 }, { 1, 0 }, { 0.6, 0.8 } } do
			local narabi = narabiOf(m[1], m[2], params)
			expect(HeiKumiNarabi.sekiKazuOf(narabi)).toBe(48)
			-- 将は帯の元に立つ（穴の半径 5。列は Ushiro 6 後ろなので割れない）
			local ana = { { x = 0, z = 0, radius = 5 } }
			for _, rei in
				{ { 30, { 15, 15 }, 0 }, { 48, { 24, 24 }, 0 }, { 78, { 24, 24 }, 30 }, { 153, { 24, 24 }, 105 } }
			do
				local kazu = rei[1] :: number
				local seki = haiseki(narabi, moto, ana, {}, kazu)
				local retsu, machi = retsuKazu(narabi, seki, kazu)
				expect(retsu).toEqual(rei[2])
				expect(machi).toBe(rei[3])
			end
		end
		-- 配る席の外の番号は列を持たない（retsuOf は後ろの列の場所を返すが、配らない）
		local narabi = narabiOf(0, -1, params)
		expect(HeiKumiNarabi.sekiRetsuOf(narabi, 48)).toBe(2)
		expect(HeiKumiNarabi.sekiRetsuOf(narabi, 49)).toBe(nil)
		expect(HeiKumiNarabi.sekiRetsuOf(narabi, 0)).toBe(nil)
		local full: { [number]: boolean } = {}
		for seki = 1, 48 do
			full[seki] = true
		end
		expect(HeiKumiNarabi.sekiErabu(narabi, moto, full, {})).toBe(nil)
		expect(HeiKumiNarabi.sekiErabu(narabi, nil, full, {})).toBe(nil)
	end
)

test(
	"前の体が倒れたら、後ろで待つ体が次の配りでその席を埋める（列の数は 2 のまま）",
	function()
		local params = HeiKumiNarabi.paramsOf("Teppo") :: HeiKumiNarabi.Params
		local narabi = narabiOf(0, -1, params)
		local moto = { x = 0, z = 0 }
		local kazu = 78
		local seki = haiseki(narabi, moto, {}, {}, kazu)
		local _, machi = retsuKazu(narabi, seki, kazu)
		expect(machi).toBe(30)
		-- 前の列の真ん中・後ろの列の端・前の列の端の 3 体が倒れる
		local taoreta: { number } = {}
		for index = 1, kazu do
			local ban = seki[index]
			if ban == 1 or ban == 46 or ban == 47 then
				seki[index] = false
				table.insert(taoreta, ban)
			end
		end
		expect(#taoreta).toBe(3)
		local tsugi = haiseki(narabi, moto, {}, seki, kazu)
		local retsu, machiAto = retsuKazu(narabi, tsugi, kazu)
		expect(retsu).toEqual({ 24, 24 })
		expect(machiAto).toBe(27)
		-- 席を持っていた体は動かず、空いた 3 席を、待っていた体が埋めた
		local umeta: { number } = {}
		for index = 1, kazu do
			if seki[index] then
				expect(tsugi[index]).toBe(seki[index])
			elseif seki[index] == nil and tsugi[index] then
				table.insert(umeta, tsugi[index] :: number)
			end
		end
		table.sort(umeta)
		table.sort(taoreta)
		expect(umeta).toEqual(taoreta)
	end
)

-- 伊賀4 の本山の鉄砲櫓の屋根の下の四角 2 つ（拠点 Yagura の中心 (0, -300) + 配置の欄の四角。世界の位置）
local YAGURA_SHIKAKU: { HeiKumiNarabi.Shikaku } = {
	{ x = -31.5, z = -253, sizeX = 21, sizeZ = 11 },
	{ x = 31.5, z = -253, sizeX = 21, sizeZ = 11 },
}

test(
	"席の四角のある隊（櫓）は四角の中だけに席を配る: 2 列まで、体どうしは重ならず、入りきらない体は後ろで待つ。前の列は並びの向きの側",
	function()
		local params = HeiKumiNarabi.paramsOf("Teppo") :: HeiKumiNarabi.Params
		-- 帯の元は拠点の中心（四角から 47 離れる）
		local moto = { x = 0, z = -300 }
		for _, m in { { 0, 1 }, { 0, -1 }, { 0.6, 0.8 }, { 1, 0 } } do
			local narabi = narabiOf(m[1], m[2], params)
			narabi.shikaku = YAGURA_SHIKAKU
			local sekiTen = HeiKumiNarabi.shikakuSekiOf(narabi) :: { HeiKumiNarabi.SekiTen }
			-- 1 つの四角に、前の列 7 席（横 0・±3・±6・±9）と、半席ずれた後ろの列 6 席（±1.5・±4.5・±7.5）
			expect(#sekiTen).toBe(26)
			expect(HeiKumiNarabi.sekiKazuOf(narabi)).toBe(26)
			local fuchi = params.Aida / 2
			for a, ten in sekiTen do
				-- 四角の縁から Aida の半分より内
				local naka = false
				for _, s in YAGURA_SHIKAKU do
					naka = naka
						or (
							math.abs(ten.x - s.x) <= s.sizeX / 2 - fuchi + 1e-9
							and math.abs(ten.z - s.z) <= s.sizeZ / 2 - fuchi + 1e-9
						)
				end
				expect(naka).toBe(true)
				expect(HeiKumiNarabi.shikakuNaiKa(narabi, ten)).toBe(true)
				expect(ten.retsu == 1 or ten.retsu == 2).toBe(true)
				-- 前の列は並びの向きの側（南北に短い四角なので、並びの向きの z の側。z が 0 なら南）
				local fugo = if m[2] < 0 then -1 else 1
				expect((ten.z - -253) * fugo).toBeNear(if ten.retsu == 1 then 1.5 else -1.5, 1e-9)
				for b = a + 1, #sekiTen do
					local other = sekiTen[b]
					expect(math.sqrt((ten.x - other.x) ^ 2 + (ten.z - other.z) ^ 2) >= params.Aida - 1e-9).toBe(true)
				end
				-- 席のずれは、帯の元から席の世界の位置へ
				local zure = HeiKumiNarabi.zureOf(narabi, a, moto) :: HeiKumiNarabi.Point
				expect({ moto.x + zure.x, moto.z + zure.z }).toEqual({ ten.x, ten.z })
			end
			-- 帯の元が分からなければ、席の四角の席の場所は決まらない
			expect(HeiKumiNarabi.zureOf(narabi, 1, nil)).toBe(nil)
			expect(HeiKumiNarabi.zureOf(narabi, 27, moto)).toBe(nil)
			-- 153 体: 26 体が屋根の下の席、127 体は後ろで待つ。列は 2 まで（前の列から 14・12）
			local seki = haiseki(narabi, moto, { { x = moto.x, z = moto.z, radius = 5 } }, {}, 153)
			local retsu, machi = retsuKazu(narabi, seki, 153)
			expect(retsu).toEqual({ 14, 12 })
			expect(machi).toBe(127)
			-- 前の列から、四角を交互に真ん中から外へ: 1・2 席目は 2 つの四角の前の列の真ん中
			expect({ sekiTen[1].x, sekiTen[2].x }).toEqual({ -31.5, 31.5 })
			expect({ sekiTen[1].retsu, sekiTen[2].retsu, sekiTen[14].retsu, sekiTen[15].retsu }).toEqual({ 1, 1, 1, 2 })
		end
		-- 席の四角に掛かる穴の所は配らない（将が屋根の下に来た）
		local narabi = narabiOf(0, 1, params)
		narabi.shikaku = YAGURA_SHIKAKU
		local ana = { { x = -31.5, z = -253, radius = 5 } }
		local seki = haiseki(narabi, moto, ana, {}, 153)
		local _, machi = retsuKazu(narabi, seki, 153)
		expect(machi > 127).toBe(true)
		for index = 1, 153 do
			local ban = seki[index]
			if ban then
				expect(HeiKumiNarabi.sekiKakaruKa(narabi, moto, ban, ana)).toBe(false)
			end
		end
	end
)

test(
	"席をもらえなかった体が待つ円は、帯の元から並びの向きの後ろへ MachiUshiro。円（Spread）は後ろの列と重ならない",
	function()
		local params = HeiKumiNarabi.paramsOf("Teppo") :: HeiKumiNarabi.Params
		local narabi = narabiOf(0.6, 0.8, params)
		local machi = HeiKumiNarabi.machiZureOf(narabi)
		expect(machi.x).toBeNear(-0.6 * params.MachiUshiro, 1e-9)
		expect(machi.z).toBeNear(-0.8 * params.MachiUshiro, 1e-9)
		local ushiroRetsu = params.Ushiro + (params.Retsu - 1) * params.RetsuAida
		expect(params.MachiUshiro - Config.GeninKotai.Spread > ushiroRetsu).toBe(true)
	end
)

test(
	"四角の席は、行き先を寄せる関数（道の障壁）で寄せた先に置き、四角の外へ出た席と前の席に Aida より近くなった席は配らない",
	function()
		local params = HeiKumiNarabi.paramsOf("Teppo") :: HeiKumiNarabi.Params
		-- 南の縁が z -255 の範囲（四角の北の 3.5 だけが範囲の中）
		local function yoseru(x: number, z: number): (number, number)
			return x, math.min(z, -255)
		end
		for _, m in { { 0, 1 }, { 0, -1 } } do
			local narabi = narabiOf(m[1], m[2], params)
			narabi.shikaku = YAGURA_SHIKAKU
			narabi.yoseru = yoseru
			local sekiTen = HeiKumiNarabi.shikakuSekiOf(narabi) :: { HeiKumiNarabi.SekiTen }
			-- 2 列とも z -255 の線へ寄り、半席ずれた後ろの列は前の列と 1.5 しか離れないので配らない: 四角ごとに 7 席
			expect(#sekiTen).toBe(14)
			for a, ten in sekiTen do
				expect(ten.z).toBe(-255)
				expect(ten.retsu).toBe(1)
				expect(HeiKumiNarabi.shikakuNaiKa(narabi, ten)).toBe(true)
				for b = a + 1, #sekiTen do
					local other = sekiTen[b]
					expect(math.sqrt((ten.x - other.x) ^ 2 + (ten.z - other.z) ^ 2) >= params.Aida - 1e-6).toBe(true)
				end
			end
		end
		-- 四角の外へ寄せる関数なら、席は無い（体はみな後ろで待つ）
		local narabi = narabiOf(0, 1, params)
		narabi.shikaku = YAGURA_SHIKAKU
		narabi.yoseru = function(x: number, _z: number): (number, number)
			return x, -300
		end
		expect(HeiKumiNarabi.sekiKazuOf(narabi)).toBe(0)
		expect(HeiKumiNarabi.sekiErabu(narabi, { x = 0, z = -300 }, {}, {})).toBe(nil)
	end
)

test(
	"伊賀4 の櫓の隊の席（配置の欄の四角）は、道の障壁の通れる範囲で寄せても屋根の下に残り、寄せ直しても動かない",
	function()
		local MichiShoheki = require("./MichiShoheki")
		local Okiba = require("./Okiba")
		local STAGE = "Iga4"
		local haichi = Haichi.get(STAGE) :: Haichi.Haichi
		local mejirushi = haichi.shikenMejirushi :: Haichi.ShikenMejirushi
		-- 道の障壁の範囲（Iga3Komono.spec.luau の haniOf と同じ入力）
		local kyoten = {}
		for id, item in mejirushi.kyoten do
			table.insert(kyoten, { id = id, x = item.x, z = item.z, sizeX = item.sizeX, sizeZ = item.sizeZ })
		end
		table.sort(kyoten, function(a, b)
			return a.id < b.id
		end)
		local tsunagari = {}
		for _, item in mejirushi.tsunagari do
			table.insert(tsunagari, { kyotenA = item.kyotenA, kyotenB = item.kyotenB, keiyuten = item.keiyuten or {} })
		end
		local shutsugeki = {}
		for index, chiten in mejirushi.shutsugekiChiten or {} do
			table.insert(shutsugeki, { id = tostring(index), x = chiten.x, z = chiten.z })
		end
		local okimono = Okiba.resolve(Okiba.listOf(STAGE), { x = 0, z = 0 }, function(ref)
			local item = mejirushi.kyoten[ref]
			return if item then { x = item.x, z = item.z } else nil
		end, function()
			return nil
		end)
		local hani = MichiShoheki.build({
			kyoten = kyoten,
			tsunagari = tsunagari,
			shutsugeki = shutsugeki,
			taihi = {},
			rakuseki = {},
			okimono = okimono,
		})
		local function yoseru(x: number, z: number): (number, number)
			return MichiShoheki.clamp(hani, x, z, Config.MichiShoheki.KotaiFuchi)
		end
		-- 櫓の隊の四角を世界の位置へ（拠点の中心 + 欄のずれ）
		local shikaku: { HeiKumiNarabi.Shikaku } = {}
		for _, butai in haichi.butai do
			for _, item in (if butai.tobidogu then butai.tobidogu.shikaku else nil) or {} do
				local k = mejirushi.kyoten[item.kyoten]
				table.insert(shikaku, { x = k.x + item.x, z = k.z + item.z, sizeX = item.sizeX, sizeZ = item.sizeZ })
			end
		end
		expect(#shikaku).toBe(2)
		local params = HeiKumiNarabi.paramsOf("Teppo") :: HeiKumiNarabi.Params
		for _, m in { { 0, 1 }, { 0, -1 }, { 1, 0 } } do
			local narabi = narabiOf(m[1], m[2], params)
			narabi.shikaku = shikaku
			narabi.yoseru = yoseru
			local sekiTen = HeiKumiNarabi.shikakuSekiOf(narabi) :: { HeiKumiNarabi.SekiTen }
			-- 屋根の四角は拠点の範囲の南の縁から 3.5 はみ出すので、2 列は縁の線へ寄って 1 列（四角ごとに 7 席）になる
			expect(#sekiTen).toBe(14)
			for _, ten in sekiTen do
				expect(HeiKumiNarabi.shikakuNaiKa(narabi, ten)).toBe(true)
				local x, z = yoseru(ten.x, ten.z)
				expect({ x, z }).toEqual({ ten.x, ten.z })
			end
		end
	end
)

test(
	"待つ体（machiKa。#425 の PM判断 2026-12-09 13:09）: 並びのある隊で、席が無い・配る席の外の番号の体だけ。並びが無ければどの体も待たない",
	function()
		local params = HeiKumiNarabi.paramsOf("Teppo") :: HeiKumiNarabi.Params
		-- 並びの向きがまだ無い隊（今までどおりの円）は、席が無くても待つ体ではない（構える）
		expect(HeiKumiNarabi.machiKa(nil, nil)).toBe(false)
		expect(HeiKumiNarabi.machiKa(nil, 3)).toBe(false)
		-- 横 2 列の隊: 席 1〜48 は前の 2 列の体、席の無い体と 49 番からは待つ体
		local narabi = narabiOf(0, -1, params)
		expect(HeiKumiNarabi.machiKa(narabi, 1)).toBe(false)
		expect(HeiKumiNarabi.machiKa(narabi, 48)).toBe(false)
		expect(HeiKumiNarabi.machiKa(narabi, nil)).toBe(true)
		expect(HeiKumiNarabi.machiKa(narabi, 49)).toBe(true)
		expect(HeiKumiNarabi.machiKa(narabi, 0)).toBe(true)
		-- 78 体の隊は、席を配った後に 48 体が構え、30 体が待つ（席の数と待つ数は列の数え方と同じ）
		local moto = { x = 0, z = 0 }
		local seki = haiseki(narabi, moto, {}, {}, 78)
		local kamae, machi = 0, 0
		for kotai = 1, 78 do
			local ban = seki[kotai]
			if HeiKumiNarabi.machiKa(narabi, if ban then ban else nil) then
				machi += 1
			else
				kamae += 1
			end
		end
		expect({ kamae, machi }).toEqual({ 48, 30 })
		-- 席の四角のある隊（櫓）: 四角の中の 26 席の体だけ構え、27 番からは待つ
		local yagura = narabiOf(0, 1, params)
		yagura.shikaku = YAGURA_SHIKAKU
		expect(HeiKumiNarabi.machiKa(yagura, 26)).toBe(false)
		expect(HeiKumiNarabi.machiKa(yagura, 27)).toBe(true)
		expect(HeiKumiNarabi.machiKa(yagura, nil)).toBe(true)
	end
)
