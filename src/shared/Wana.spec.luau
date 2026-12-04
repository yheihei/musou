--!strict
local Config = require("./Config")
local Haichi = require("./Haichi")
local Hikei = require("./Hikei")
local Wana = require("./Wana")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local function nyuryoku(fields: { [string]: any }): Wana.Nyuryoku
	return {
		now = fields.now or 0,
		dt = fields.dt or 1,
		heisu = fields.heisu or 0,
		ninzu = fields.ninzu or 0,
		naka = fields.naka or (if fields.hairu then { A = true } else {}),
		kaketeIkiteru = fields.kaketeIkiteru ~= false,
	}
end

test(
	"置物を削り切ると外れ、残ったまま地域に入るとかかる。どちらも掛け手が生きていれば ModoruByo 秒で戻る（#270）",
	function()
		local p = Config.Wana
		local jotai = Wana.shoki()
		expect(jotai.kakatte).toBe(true)
		-- 操作キャラ 1 人が削る
		local kaisu = 0
		local dekigoto: Wana.Dekigoto? = nil
		repeat
			kaisu += 1
			dekigoto = Wana.susumeru(jotai, nyuryoku({ now = kaisu, ninzu = 1 }))
		until dekigoto or kaisu > 100
		expect(dekigoto).toBe("Hazureta")
		expect(kaisu).toBe(math.ceil(p.Taikyu / p.DamagePerPlayer))
		expect(jotai.kakatte).toBe(false)
		expect(jotai.modoruAt).toBe(kaisu + p.ModoruByo)
		-- 外れている間は地域に入ってもかからない
		expect(Wana.susumeru(jotai, nyuryoku({ now = kaisu + 1, hairu = true }))).toBe(nil)
		-- 戻る
		expect(Wana.susumeru(jotai, nyuryoku({ now = kaisu + p.ModoruByo }))).toBe("Modotta")
		expect(jotai.kakatte).toBe(true)
		expect(jotai.taikyu).toBe(p.Taikyu)
		-- 部隊の兵も削る
		local hei = Wana.shoki()
		Wana.susumeru(hei, nyuryoku({ heisu = 100 }))
		expect(hei.taikyu).toBe(p.Taikyu - 100 * p.DamagePerHei)
		-- 残ったまま入るとかかる
		expect(Wana.susumeru(jotai, nyuryoku({ now = 200, hairu = true }))).toBe("Kakatta")
		expect(jotai.modoruAt).toBe(200 + p.ModoruByo)
	end
)

test(
	"掛け手が倒れたら、外した・かかった罠は戻らない（待っている戻りも捨てる）（#270）",
	function()
		local jotai = Wana.shoki()
		expect(Wana.susumeru(jotai, nyuryoku({ now = 0, hairu = true, kaketeIkiteru = false }))).toBe("Kakatta")
		expect(jotai.modoruAt).toBe(nil)
		expect(Wana.susumeru(jotai, nyuryoku({ now = 1000, kaketeIkiteru = false }))).toBe(nil)
		expect(jotai.kakatte).toBe(false)
		-- 生きている間に外し、戻る前に倒れた
		local mae = Wana.shoki()
		Wana.susumeru(mae, nyuryoku({ now = 0, hairu = true }))
		expect(mae.modoruAt ~= nil).toBe(true)
		Wana.susumeru(mae, nyuryoku({ now = 10, kaketeIkiteru = false }))
		expect(mae.modoruAt).toBe(nil)
		expect(Wana.susumeru(mae, nyuryoku({ now = 1000, kaketeIkiteru = false }))).toBe(nil)
		expect(mae.kakatte).toBe(false)
	end
)

test(
	"伊賀3 の罠の表: 地域は配置の大火計地域、置物は地域の外、秘計はある、掛け手は配置の部隊の上忍（#270）",
	function()
		local teigi = Wana.get("Iga3") :: Wana.StageTeigi
		expect(teigi ~= nil).toBe(true)
		local haichi = Haichi.get("Iga3") :: Haichi.Haichi
		local mejirushi = haichi.shikenMejirushi :: Haichi.ShikenMejirushi
		local chiikiOf = {}
		for _, chiiki in mejirushi.daikakeiChiiki or {} do
			chiikiOf[chiiki.id] = chiiki
		end
		local mita = {}
		for _, wana in teigi.list do
			expect(mita[wana.id]).toBe(nil)
			mita[wana.id] = true
			local chiiki = chiikiOf[wana.chiiki]
			expect(`{wana.id}:{chiiki ~= nil}`).toBe(`{wana.id}:true`)
			expect(Wana.sotoKa(wana, chiiki.sizeX, chiiki.sizeZ)).toBe(true)
			expect(Hikei.get(wana.hikei) ~= nil).toBe(true)
		end
		local jonin = {}
		for _, butai in haichi.butai do
			if butai.jonin then
				jonin[butai.jonin] = butai
			end
		end
		local kakete = jonin[teigi.kakete :: string]
		expect(kakete ~= nil).toBe(true)
		expect(kakete.gun).toBe("Tekigun")
		expect(kakete.kyoten).toBe("OteKuruwa")
		expect(Haichi.heisuOf("Iga3", kakete.id)).toBe(60)
		expect(Wana.get("Iga1")).toBe(nil)
	end
)

test(
	"罠は外から地域に入った時だけかかり、置物が戻った時に地域の中にいた者ではかからない（#275）",
	function()
		local p = Config.Wana
		local jotai = Wana.shoki()
		-- 入った時にかかる
		expect(Wana.susumeru(jotai, nyuryoku({ now = 0, naka = { B1 = true } }))).toBe("Kakatta")
		-- 中にとどまったまま、置物が戻る
		expect(Wana.susumeru(jotai, nyuryoku({ now = 10, naka = { B1 = true } }))).toBe(nil)
		expect(Wana.susumeru(jotai, nyuryoku({ now = p.ModoruByo, naka = { B1 = true } }))).toBe("Modotta")
		-- 戻った時に中にいた者ではかからない
		expect(Wana.susumeru(jotai, nyuryoku({ now = p.ModoruByo + 1, naka = { B1 = true } }))).toBe(nil)
		expect(Wana.susumeru(jotai, nyuryoku({ now = p.ModoruByo + 2, naka = { B1 = true } }))).toBe(nil)
		expect(jotai.kakatte).toBe(true)
		-- 別の者が外から入ればかかる
		expect(Wana.susumeru(jotai, nyuryoku({ now = p.ModoruByo + 3, naka = { B1 = true, P1 = true } }))).toBe(
			"Kakatta"
		)
		-- 一度出て入り直してもかかる
		local nido = Wana.shoki()
		nido.naka = { B1 = true }
		expect(Wana.susumeru(nido, nyuryoku({ now = 0, naka = { B1 = true } }))).toBe(nil)
		expect(Wana.susumeru(nido, nyuryoku({ now = 1, naka = {} }))).toBe(nil)
		expect(Wana.susumeru(nido, nyuryoku({ now = 2, naka = { B1 = true } }))).toBe("Kakatta")
	end
)

test(
	"伊賀3 の罠は 4 つ（火の堀・油の沢・落石・爆破罠）で、油の沢の地域は沢の拠点の外（#275）",
	function()
		local teigi = Wana.get("Iga3") :: Wana.StageTeigi
		local hikeiOf = {}
		for _, wana in teigi.list do
			hikeiOf[wana.id] = wana.hikei
		end
		expect(hikeiOf).toEqual({
			HiNoHori = "Daikakei",
			AburaNoSawa = "Daikakei",
			Rakuseki = "Rakuseki",
			Bakuha = "Bakuhawana",
		})
		local haichi = Haichi.get("Iga3") :: Haichi.Haichi
		local mejirushi = haichi.shikenMejirushi :: Haichi.ShikenMejirushi
		for _, wana in teigi.list do
			local chiiki: any = nil
			for _, item in mejirushi.daikakeiChiiki do
				if item.id == wana.chiiki then
					chiiki = item
				end
			end
			-- どの拠点の範囲とも重ならない（拠点にいる間に置物が戻るたびにかからない）
			for kyotenId, k in (mejirushi :: any).kyoten or {} do
				local kasanaru = math.abs(chiiki.x - k.x) < (chiiki.sizeX + k.sizeX) / 2
					and math.abs(chiiki.z - k.z) < (chiiki.sizeZ + k.sizeZ) / 2
				expect(`{wana.id}:{kyotenId}:{kasanaru}`).toBe(`{wana.id}:{kyotenId}:false`)
			end
		end
	end
)
