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
		expect(params.Yoko >= 1).toBe(true)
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
		-- 前の列は、隊の位置に立つ将の体の周りの穴（将の体の半径 2 + 下忍の体の半径 2 + ShoAna）にかからない
		expect(params.Ushiro >= 2 + 2 + Config.Kasanari.ShoAna).toBe(true)
	end
)
