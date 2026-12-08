--!strict
local Config = require("./Config")
local Dankai = require("./Dankai")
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

-- 見本の行（前の伊賀3 の表。#342 で伊賀3 から外した。仕組みの検査に使う）と、その地域（区画の中心から）
local MIHON: { Wana.Teigi } = {
	{
		id = "HiNoHori",
		name = "火の堀",
		hikei = "Daikakei",
		chiiki = "D2",
		okimono = { x = 45, z = 30 },
		mitame = "Kagari",
	},
	{
		id = "AburaNoSawa",
		name = "油の沢",
		hikei = "Daikakei",
		chiiki = "D3",
		okimono = { x = -65, z = -5 },
		dan = "Kishu",
		mitame = "AburaTsubo",
	},
	{
		id = "Rakuseki",
		name = "落石",
		hikei = "Rakuseki",
		chiiki = "D4",
		okimono = { x = 69, z = 2 },
		dan = "Kishu",
		mitame = "Rakuseki",
	},
	{
		id = "Bakuha",
		name = "爆破罠",
		hikei = "Bakuhawana",
		chiiki = "D5",
		okimono = { x = 35, z = 26 },
		dan = "Kishu",
		mitame = "KayakuTaru",
	},
}
local MIHON_CHIIKI: { [string]: { x: number, z: number, sizeX: number, sizeZ: number } } = {
	D2 = { x = 0, z = 92, sizeX = 60, sizeZ = 30 },
	D3 = { x = 229, z = 331, sizeX = 40, sizeZ = 40 },
	D4 = { x = -130, z = 357, sizeX = 40, sizeZ = 40 },
	D5 = { x = 0, z = -140, sizeX = 40, sizeZ = 20 },
}

test(
	"伊賀3 に罠の行は無い（#342）: 火の堀・油の沢・落石・爆破罠と、東の沢の大火計地域 D1・宇迦の大火計の持ち込み・おえんの掛け直しを外した。おえんは 5 段の奥曲輪の大伏兵の主として、中の櫓台に待つ部隊（#343）",
	function()
		expect(Wana.get("Iga3")).toBe(nil)
		expect(Wana.get("Iga1")).toBe(nil)
		-- 罠の行を持つのは伊賀4 だけ（#407。中身は Iga4.spec.luau）
		for stageId in Wana.definitions do
			expect(stageId).toBe("Iga4")
		end
		expect(Wana.get("Iga4") ~= nil).toBe(true)
		local haichi = Haichi.get("Iga3") :: Haichi.Haichi
		local mejirushi = haichi.shikenMejirushi :: Haichi.ShikenMejirushi
		-- 大火計地域 D1〜D5 は無い（地面の枠も、大火計の的も出ない）
		expect(mejirushi.daikakeiChiiki).toEqual({})
		expect(mejirushi.rakusekiChiten).toEqual({})
		-- 宇迦は大火計を持たない（敵軍の秘計の判断が使う秘計が無い）
		expect(Haichi.mochikomiOf("Iga3")).toEqual({})
		-- おえんは部隊の将のまま（掛け直しだけが無い）。配置 60 × 敵軍の倍率 2（#321）。前は開始時から大手曲輪の守備で、
		-- #343 で、5 段の大伏兵が最初に発動した時に中の櫓台へ出る待つ部隊にした
		local oen: Haichi.Butai? = nil
		for _, butai in haichi.butai do
			if butai.jonin == "KariOen" then
				oen = butai
			end
		end
		local butai = oen :: Haichi.Butai
		-- 倒れた後、1 回だけ再出撃する（#366）
		expect({ butai.id, butai.gun, butai.kyoten, butai.machi, butai.saikiKaisu } :: { any }).toEqual({
			"TekiOen",
			"Tekigun",
			"OkuNaka",
			true,
			1,
		} :: { any })
		expect(Haichi.heisuOf("Iga3", butai.id)).toBe(120)
	end
)

test("罠の行の決まり（見本の行）: 置物は地域の外、秘計はある（#270）", function()
	local mita = {}
	for _, wana in MIHON do
		expect(mita[wana.id]).toBe(nil)
		mita[wana.id] = true
		local chiiki = MIHON_CHIIKI[wana.chiiki]
		expect(Wana.sotoKa(wana, chiiki.sizeX, chiiki.sizeZ)).toBe(true)
		expect(Hikei.get(wana.hikei) ~= nil).toBe(true)
	end
	-- 地域の中に置いた置物は弾く
	local naka: Wana.Teigi =
		{ id = "N", name = "罠", hikei = "Daikakei", chiiki = "D2", okimono = { x = 10, z = 5 }, mitame = "Kagari" }
	expect(Wana.sotoKa(naka, 60, 30)).toBe(false)
end)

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
	"出る段のある罠は、その段に入るまで出ない。入った後と全部の段が済んだ後は出る。省いた罠は開幕から出る（#278）",
	function()
		local jun = { "Kaisen", "Kishu", "Kojo" }
		local wana: Wana.Teigi =
			{ id = "W", name = "罠", hikei = "Rakuseki", chiiki = "D4", okimono = { x = 0, z = -40 }, dan = "Kishu" }
		expect(Wana.deteiruOf(wana, jun, "Kaisen")).toBe(false)
		expect(Wana.deteiruOf(wana, jun, "Kishu")).toBe(true)
		expect(Wana.deteiruOf(wana, jun, "Kojo")).toBe(true)
		-- 全部の段が済んだ後（今の段が無い）
		expect(Wana.deteiruOf(wana, jun, nil)).toBe(true)
		-- 出る段を書いていない罠は開幕から
		local kaimaku: Wana.Teigi =
			{ id = "K", name = "罠", hikei = "Daikakei", chiiki = "D2", okimono = { x = 45, z = 8 } }
		expect(Wana.deteiruOf(kaimaku, jun, "Kaisen")).toBe(true)
		-- 段の並びに無い段・段階の目標の無いステージ（並びが空）は開幕から
		expect(Wana.deteiruOf(wana, { "Kaisen" }, "Kaisen")).toBe(true)
		expect(Wana.deteiruOf(wana, {}, nil)).toBe(true)
	end
)

test(
	"表の出る段は、そのステージの段階の目標の段にある。見本の行の落石・油の沢・爆破罠は 2 段（奇襲）から、開幕は出ない（#278）",
	function()
		for stageId, teigi in Wana.definitions do
			local dankai = Dankai.get(stageId)
			local jun: { string } = {}
			for _, dan in if dankai then dankai.dan else {} do
				table.insert(jun, dan.id)
			end
			for _, wana in teigi.list do
				if wana.dan then
					expect(table.find(jun, wana.dan) ~= nil).toBe(true)
				end
			end
		end
		local dankai = Dankai.get("Iga3") :: Dankai.Teigi
		local jun: { string } = {}
		for _, dan in dankai.dan do
			table.insert(jun, dan.id)
		end
		local kaimaku: { [string]: boolean } = {}
		local niDan: { [string]: boolean } = {}
		for _, wana in MIHON do
			kaimaku[wana.id] = Wana.deteiruOf(wana, jun, jun[1])
			niDan[wana.id] = Wana.deteiruOf(wana, jun, jun[2])
		end
		expect(kaimaku).toEqual({ HiNoHori = true, AburaNoSawa = false, Rakuseki = false, Bakuha = false })
		expect(niDan).toEqual({ HiNoHori = true, AburaNoSawa = true, Rakuseki = true, Bakuha = true })
	end
)

test(
	"かかった時は、外から地域に入った者の ID を返す（前から中にいた者は入れない。#289）",
	function()
		local jotai = Wana.shoki()
		-- 置物が戻った時から中にいた者
		jotai.naka = { Mae = true }
		local dekigoto, haitta =
			Wana.susumeru(jotai, nyuryoku({ naka = { Mae = true, MikataB = true, MikataA = true } }))
		expect(dekigoto).toBe("Kakatta")
		expect(haitta).toEqual({ "MikataA", "MikataB" })
		-- 外す・戻るでは返さない
		local hei = Wana.shoki()
		local hazureta, nashi = Wana.susumeru(hei, nyuryoku({ heisu = 100000 }))
		expect(hazureta).toBe("Hazureta")
		expect(nashi).toBe(nil)
	end
)

test(
	"知っている罠の置物が立っていて、行き先への道筋が地域に入り、置物への道筋が地域を横切らない部隊だけが壊しに行く（#289）",
	function()
		-- 見本の油の沢: 地域 D3 (229, 331) 40 × 40、置物は本陣の側の道の脇
		local teigi = MIHON[2]
		expect(teigi.id).toBe("AburaNoSawa")
		local chiiki = MIHON_CHIIKI[teigi.chiiki]
		local okimono = { x = chiiki.x + teigi.okimono.x, z = chiiki.z + teigi.okimono.z }
		local magari = { x = 305, z = 300 }
		local sawa = { x = 305, z = 190 }
		-- 本陣から沢へ向かう部隊（道は曲がり角 (305, 300) を通る）は、地域に入る前に置物に寄る
		local honjin = { x = 60, z = 400 }
		expect(Wana.kowashiniIkuKa(true, true, { honjin, magari, sawa }, { honjin, okimono }, chiiki)).toBe(true)
		-- 味方の軍がまだ知らない罠（一度もかかっていない）には寄らない
		expect(Wana.kowashiniIkuKa(true, false, { honjin, magari, sawa }, { honjin, okimono }, chiiki)).toBe(false)
		-- 置物が倒れている（発動した後、掛け直しを待つ）間は寄らない
		expect(Wana.kowashiniIkuKa(false, true, { honjin, magari, sawa }, { honjin, okimono }, chiiki)).toBe(false)
		-- 行き先への道筋が地域に入らない部隊（本陣から前線の陣へ）は寄らない
		expect(Wana.kowashiniIkuKa(true, true, { honjin, { x = 0, z = 270 } }, { honjin, okimono }, chiiki)).toBe(false)
		-- 沢の拠点から本陣へ戻る部隊は、道を戻ると地域に入るが、置物は地域の向こうなので寄らない
		local modoru = { sawa, magari, { x = 170, z = 355 }, okimono }
		expect(Wana.kowashiniIkuKa(true, true, { sawa, magari, { x = 0, z = 425 } }, modoru, chiiki)).toBe(false)
		-- 地域の中にいる部隊は、もう入っているので寄らない（出るだけではかからない）
		local naka = { x = 229, z = 331 }
		expect(Wana.kowashiniIkuKa(true, true, { naka, magari, sawa }, { naka, okimono }, chiiki)).toBe(false)
	end
)

test(
	"見本の罠の置物は、本陣から地域へ向かう部隊が地域を横切らずに寄れる側にある（#289）",
	function()
		local haichi = Haichi.get("Iga3") :: Haichi.Haichi
		local mejirushi = haichi.shikenMejirushi :: Haichi.ShikenMejirushi
		local honjin = mejirushi.kyoten.RengoJin
		for _, teigi in MIHON do
			local chiiki = MIHON_CHIIKI[teigi.chiiki]
			local hajime = { x = honjin.x, z = honjin.z }
			local okimono = { x = chiiki.x + teigi.okimono.x, z = chiiki.z + teigi.okimono.z }
			local saki = { hajime, { x = chiiki.x, z = chiiki.z } }
			local iku = Wana.kowashiniIkuKa(true, true, saki, { hajime, okimono }, chiiki)
			expect(`{teigi.id} {iku}`).toBe(`{teigi.id} true`)
		end
	end
)

test(
	"当たりまでの秒は、予兆の秒に秘計ごとの当たりの遅れ（表の値）を足す。落石は石が落ちる分だけ遅い（#292）",
	function()
		local p = Config.Wana
		expect(Wana.atariByoOf("Daikakei")).toBe(p.YochoByo)
		expect(Wana.atariByoOf("Bakuhawana")).toBe(p.YochoByo)
		expect(Wana.atariOkureOf("Rakuseki")).toBe(0.5)
		expect(Wana.atariByoOf("Rakuseki")).toBe(p.YochoByo + 0.5)
		-- 表に行のある秘計は、地域で使える秘計（見本の行の秘計。今は罠の行を持つステージが無い。#342）
		local tsukau = {}
		for _, teigi in MIHON do
			tsukau[teigi.hikei] = true
		end
		for id, okure in p.AtariOkure do
			expect(tsukau[id] == true).toBe(true)
			expect(okure > 0).toBe(true)
		end
	end
)

test(
	"増援の小隊は罠を起こさない・かからない（#301）: 地域へ入っても Kakatta にならず、方針で動く部隊は今までどおりかかる",
	function()
		-- 地域の中にいる部隊（ID → 増援の部隊が合流する上忍。増援でなければ false）から、罠にかかる者の集まりを作る
		local function nakaOf(butai: { [string]: string | boolean }): { [string]: boolean }
			local naka: { [string]: boolean } = {}
			for id, zoen in butai do
				if Wana.kakaruKa(if type(zoen) == "string" then zoen else nil) then
					naka[id] = true
				end
			end
			return naka
		end
		expect(Wana.kakaruKa(nil)).toBe(true)
		expect(Wana.kakaruKa("Anne")).toBe(false)
		-- 増援の小隊だけが外から入る: 罠は掛かったまま（士気も下がらない）
		local jotai = Wana.shoki()
		local dekigoto = Wana.susumeru(jotai, nyuryoku({ now = 0, naka = nakaOf({ MikataAnneZoen40 = "Anne" }) }))
		expect(dekigoto).toBe(nil)
		expect(jotai.kakatte).toBe(true)
		-- 増援の小隊が中にいる間に、方針で動く部隊が入る: かかる。入った者の並びに増援の小隊は無い
		local kakatta, haitta = Wana.susumeru(
			jotai,
			nyuryoku({ now = 1, naka = nakaOf({ MikataAnneZoen40 = "Anne", MikataAnne = false }) })
		)
		expect(kakatta).toBe("Kakatta")
		expect(table.concat(haitta or {}, ",")).toBe("MikataAnne")
	end
)

test(
	"発動の条件のある罠（行の欄 hatsudo。#407）: 条件がそろうまでは地域へ入ってもかからず、そろった見回りでかかる（かかった者は、その時に地域の中にいる者）。置物を先に壊せば発動しない。条件の無い罠（入力の hatsudo が nil）は今までどおり、外から入った時にかかる",
	function()
		-- 条件の無い罠: 入力に欄を足しても足さなくても、今までどおり
		local futsu = Wana.shoki()
		expect(Wana.susumeru(futsu, nyuryoku({ now = 0 }))).toBe(nil)
		expect((Wana.susumeru(futsu, nyuryoku({ now = 1, hairu = true })))).toBe("Kakatta")
		-- 条件のある罠: そろう前は、入ってもかからない（中にいる者は覚える）
		local jotai = Wana.shoki()
		local mae = nyuryoku({ now = 0, naka = { B = true, A = true } })
		mae.hatsudo = false
		expect(Wana.susumeru(jotai, mae)).toBe(nil)
		expect(jotai.kakatte).toBe(true)
		-- そろった見回りでかかる。前から中にいた者も、かかった者に入る
		local sorotta = nyuryoku({ now = 1, naka = { B = true, A = true } })
		sorotta.hatsudo = true
		local dekigoto, dare = Wana.susumeru(jotai, sorotta)
		expect(dekigoto).toBe("Kakatta")
		expect(dare).toEqual({ "A", "B" })
		expect(jotai.kakatte).toBe(false)
		-- 掛け手が生きていれば戻り、倒れていれば戻らない（ほかの罠と同じ）
		expect(jotai.modoruAt).toBe(1 + Config.Wana.ModoruByo)
		-- 誰も中にいなくても、そろえばかかる（かかった者は空）
		local daremo = Wana.shoki()
		local kara = nyuryoku({ now = 0, kaketeIkiteru = false })
		kara.hatsudo = true
		local d2, dare2 = Wana.susumeru(daremo, kara)
		expect(d2).toBe("Kakatta")
		expect(dare2).toEqual({})
		expect(daremo.modoruAt).toBe(nil)
		-- 置物を先に壊すと外れ、その後に条件がそろっても発動しない
		local kowasu = Wana.shoki()
		local kezuru = nyuryoku({ now = 0, ninzu = 100 })
		kezuru.hatsudo = false
		expect((Wana.susumeru(kowasu, kezuru))).toBe("Hazureta")
		local ato = nyuryoku({ now = 1, kaketeIkiteru = false })
		ato.hatsudo = true
		expect(Wana.susumeru(kowasu, ato)).toBe(nil)
	end
)

test(
	"発動の条件の越え方（#407）: 拠点の耐久が上限の割合を上から下へ越えた書き換えだけ（爆破罠の秘計と同じ見方）。ちょうどの値・もう下回っている・増えた、では越えていない。行の検査は、配置に無い拠点と 0〜1 の外の割合を弾く",
	function()
		local joken = { kyoten = "K", wariai = 0.4 }
		expect(Wana.hatsudoKoeta(joken, 80, 31, 80)).toBe(true)
		expect(Wana.hatsudoKoeta(joken, 32, 31, 80)).toBe(true)
		expect(Wana.hatsudoKoeta(joken, 33, 32, 80)).toBe(false)
		expect(Wana.hatsudoKoeta(joken, 31, 20, 80)).toBe(false)
		expect(Wana.hatsudoKoeta(joken, 20, 60, 80)).toBe(false)
		-- 一度に 0 まで減っても越える（制圧の前に印が付く）
		expect(Wana.hatsudoKoeta(joken, 80, 0, 80)).toBe(true)
		-- 置く時の始め方: 拠点がもう敵軍のものでなければ置かない。敵軍のもので、もう割合を下回っていれば置いた時から
		-- そろっている（越える書き換えはもう来ない）。ちょうどの値と、それより上は待つ
		expect(Wana.hatsudoHajimeOf(joken, false, 80, 80)).toBe("Okanai")
		expect(Wana.hatsudoHajimeOf(joken, false, 10, 80)).toBe("Okanai")
		expect(Wana.hatsudoHajimeOf(joken, true, 31, 80)).toBe("Sumi")
		expect(Wana.hatsudoHajimeOf(joken, true, 0, 80)).toBe("Sumi")
		expect(Wana.hatsudoHajimeOf(joken, true, 32, 80)).toBe("Machi")
		expect(Wana.hatsudoHajimeOf(joken, true, 80, 80)).toBe("Machi")
		-- 待つ値からは、越える書き換えが必ず来る（待つ・越えたの境は同じ値）
		expect(Wana.hatsudoKoeta(joken, 32, 31, 80)).toBe(true)
		local function kyotenOf(id: string): boolean
			return id == "K"
		end
		local row: Wana.Teigi = {
			id = "A",
			name = "罠",
			hikei = "Bakuhawana",
			chiiki = "D",
			okimono = { x = 40, z = 0 },
			mitame = "KayakuTaru",
			hatsudo = joken,
		}
		local function shoOf(id: string): boolean
			return id == "S"
		end
		expect(Wana.kensa({ list = { row } }, kyotenOf, shoOf)).toEqual({})
		local nai = table.clone(row)
		nai.hatsudo = { kyoten = "Nai", wariai = 1 }
		expect(Wana.kensa({ list = { row, row, nai } }, kyotenOf, shoOf)).toEqual({
			"罠 A が重なっている",
			"罠 A が重なっている",
			"罠 A の発動の条件の拠点 Nai が配置に無い",
			"罠 A の発動の条件の割合は 0 より大きく 1 より小さい",
		})
		-- 効果は秘計か呪いのどちらか 1 つ。呪いは表にあるもの。行の掛け手は配置の部隊の将。掛け手が倒れたら消える欄は、
		-- 掛け手（行かステージ）のある罠にだけ
		local noroi = table.clone(row)
		noroi.id, noroi.hikei, noroi.hatsudo, noroi.noroi = "B", nil, nil, "Kugi"
		noroi.kakete, noroi.kaketeKieru = "S", true
		expect(Wana.kensa({ list = { noroi } }, kyotenOf, shoOf)).toEqual({})
		local ryoho = table.clone(noroi)
		ryoho.hikei = "Bakuhawana"
		local nashi = table.clone(noroi)
		nashi.noroi = nil
		local shiranai = table.clone(noroi)
		shiranai.noroi, shiranai.kakete = "Nai", "Dare"
		expect(Wana.kensa({ list = { ryoho } }, kyotenOf, shoOf)).toEqual({
			"罠 B は hikei か noroi のどちらか 1 つを書く",
		})
		expect(Wana.kensa({ list = { nashi } }, kyotenOf, shoOf)).toEqual({
			"罠 B は hikei か noroi のどちらか 1 つを書く",
		})
		expect(Wana.kensa({ list = { shiranai } }, kyotenOf, shoOf)).toEqual({
			"罠 B の呪い Nai は Wana 節の Noroi に無い",
			"罠 B の掛け手 Dare が配置の部隊の将に無い",
		})
		local kaketeNashi = table.clone(noroi)
		kaketeNashi.kakete = nil
		expect(Wana.kensa({ list = { kaketeNashi } }, kyotenOf, shoOf)).toEqual({
			"罠 B の kaketeKieru は、掛け手のある罠にだけ書ける",
		})
		-- ステージの掛け手があれば、行に無くても書ける。行の掛け手はステージの掛け手より先
		expect(Wana.kensa({ kakete = "S", list = { kaketeNashi } }, kyotenOf, shoOf)).toEqual({})
		expect(Wana.kaketeOf({ kakete = "S", list = {} }, kaketeNashi)).toBe("S")
		expect(Wana.kaketeOf({ kakete = "T", list = {} }, noroi)).toBe("S")
		expect(Wana.kaketeOf({ list = {} }, row)).toBe(nil)
		-- 体力の最大を変える呪いは弾く
		local params = table.clone(Config.Wana)
		params.Noroi = { Kugi = { Byo = 1, Hosei = { MaxHealth = 0.5 }, Iro = { 0, 0, 0 } } }
		expect(Wana.kensa({ list = { noroi } }, kyotenOf, shoOf, params)).toEqual({
			"罠 B の呪い Kugi は体力の最大を変えない",
		})
		-- 表の全部のステージの行に誤りが無い
		for stageId, teigi in Wana.definitions do
			local haichi = Haichi.get(stageId) :: Haichi.Haichi
			expect({
				stageId,
				Wana.kensa(teigi, function(id: string): boolean
					for _, kyoten in haichi.kyoten do
						if kyoten.id == id then
							return true
						end
					end
					return false
				end, function(id: string): boolean
					for _, butai in haichi.butai do
						if butai.jonin == id then
							return true
						end
					end
					return false
				end),
			} :: { any }).toEqual({ stageId, {} } :: { any })
		end
	end
)

test(
	"掛け手が倒れたら消える罠（行の欄 kaketeKieru。#407）: 掛け手が倒れた見回りで 1 回だけ Kieta を返し、置物は外れて戻らず、その後は入っても削っても何も起きない。掛け手が生きている間と、欄の無い罠は今までどおり（掛け手が倒れても、立っている置物は残ってかかる）",
	function()
		-- 欄のある罠: 掛け手が生きている間は今までどおり
		local jotai = Wana.shoki()
		local ikiteru = nyuryoku({ now = 0 })
		ikiteru.kaketeKieru = true
		expect(Wana.susumeru(jotai, ikiteru)).toBe(nil)
		expect(jotai.kakatte).toBe(true)
		-- 掛け手が倒れた見回りで消える（地域に入った者がいても、かかったにはならない）
		local taoreta = nyuryoku({ now = 1, hairu = true, kaketeIkiteru = false })
		taoreta.kaketeKieru = true
		local dekigoto, dare = Wana.susumeru(jotai, taoreta)
		expect({ dekigoto, dare } :: { any }).toEqual({ "Kieta" } :: { any })
		expect({ jotai.kakatte, jotai.taikyu, jotai.modoruAt, jotai.kieta } :: { any }).toEqual(
			{ false, 0, nil, true } :: { any }
		)
		-- その後は何も起きない（入り直しても、削っても、時間が経っても）
		local ato = {
			nyuryoku({ now = 2, kaketeIkiteru = false }),
			nyuryoku({ now = 3, hairu = true, kaketeIkiteru = false }),
			nyuryoku({ now = 4, ninzu = 100, kaketeIkiteru = false }),
			nyuryoku({ now = 1000, hairu = true }),
		}
		for _, n in ato do
			n.kaketeKieru = true
			expect(Wana.susumeru(jotai, n)).toBe(nil)
		end
		expect(jotai.kakatte).toBe(false)
		-- 掛け直しを待っている間（外した後）に掛け手が倒れても、消える
		local machi = Wana.shoki()
		local kezuru = nyuryoku({ now = 0, ninzu = 100 })
		kezuru.kaketeKieru = true
		expect((Wana.susumeru(machi, kezuru))).toBe("Hazureta")
		expect(machi.modoruAt ~= nil).toBe(true)
		local taoretaAto = nyuryoku({ now = 1, kaketeIkiteru = false })
		taoretaAto.kaketeKieru = true
		expect((Wana.susumeru(machi, taoretaAto))).toBe("Kieta")
		expect(machi.modoruAt).toBe(nil)
		-- 欄の無い罠: 掛け手が倒れても、立っている置物は残り、入ればかかる（戻らないだけ。#270 のまま）
		local futsu = Wana.shoki()
		expect(Wana.susumeru(futsu, nyuryoku({ now = 0, kaketeIkiteru = false }))).toBe(nil)
		expect(futsu.kakatte).toBe(true)
		expect((Wana.susumeru(futsu, nyuryoku({ now = 1, hairu = true, kaketeIkiteru = false })))).toBe("Kakatta")
		expect(futsu.kieta).toBe(nil)
	end
)

test(
	"呪い（行の欄 noroi。#407）: 呪いの釘は 12 秒、歩く速さだけ半分（攻撃・防御・体力の最大は変えない）。掛かり直すと遅いほうの時刻まで延ばし（重ねない）、時刻を過ぎた者だけ解ける。補正のキーは秘計と重ならない",
	function()
		local kugi = Wana.noroiOf("Kugi") :: Config.WanaNoroi
		expect({ kugi.Byo, kugi.Hosei.WalkSpeed, kugi.Serifu } :: { any }).toEqual(
			{ 12, 0.5, "Iga4NoroiKugi" } :: { any }
		)
		expect(Wana.noroiHoseiOf(kugi)).toEqual({ { stat = "WalkSpeed", multiply = 0.5 } })
		expect(Wana.noroiOf("Nai")).toBe(nil)
		expect(Wana.noroiOf(nil)).toBe(nil)
		-- 表の呪いは全部、体力の最大を変えず、倍率は 0 より大きく 1 以下（弱める向き）、秒は予兆より長い
		for name, noroi in Config.Wana.Noroi :: { [string]: Config.WanaNoroi } do
			expect({ name, noroi.Hosei.MaxHealth } :: { any }).toEqual({ name, nil } :: { any })
			for stat, bai in noroi.Hosei do
				expect({ name, stat, bai > 0 and bai <= 1 } :: { any }).toEqual({ name, stat, true } :: { any })
			end
			expect(noroi.Byo > Config.Wana.YochoByo).toBe(true)
			expect(#noroi.Iro).toBe(3)
		end
		expect(Wana.noroiKeyOf("Kugi")).toBe("WanaNoroi:Kugi")
		expect(Hikei.get(Wana.noroiKeyOf("Kugi"))).toBe(nil)
		-- 掛ける・延ばす・解ける
		local kakari: { [string]: number } = {}
		expect(Wana.noroiKakeru(kakari, "Player:1", 10, 12)).toBe(true)
		expect(Wana.noroiKakeru(kakari, "Jonin:A", 12, 12)).toBe(true)
		expect(kakari).toEqual({ ["Player:1"] = 22, ["Jonin:A"] = 24 })
		-- 掛かり直し: 延びるだけ（新しく掛かったことにはならない）。短い秒で掛け直しても縮まない
		expect(Wana.noroiKakeru(kakari, "Player:1", 15, 12)).toBe(false)
		expect(kakari["Player:1"]).toBe(27)
		expect(Wana.noroiKakeru(kakari, "Player:1", 16, 1)).toBe(false)
		expect(kakari["Player:1"]).toBe(27)
		expect(Wana.noroiTokeru(kakari, 23.9)).toEqual({})
		expect(Wana.noroiTokeru(kakari, 24)).toEqual({ "Jonin:A" })
		expect(kakari).toEqual({ ["Player:1"] = 27 })
		expect(Wana.noroiTokeru(kakari, 100)).toEqual({ "Player:1" })
		expect(kakari).toEqual({})
	end
)
