--!strict
local Config = require("./Config")
local GundanNotice = require("./GundanNotice")
local Kyuchi = require("./Kyuchi")
local Mokuhyo = require("./Mokuhyo")
local ObiJun = require("./ObiJun")
local Serifu = require("./Serifu")
local TaihiSerifu = require("./TaihiSerifu")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local P = Config.KaiwaObi

local function idsOf(jotai: ObiJun.Jotai): string
	local ids: { string } = {}
	for _, ken in jotai.machi do
		table.insert(ids, `{ken.shurui}{ken.id}`)
	end
	return table.concat(ids, ",")
end

test(
	"値は仮の値（待ち 4 件・待てるのは 15 秒・4 秒待ったら台詞の間に 1 件・台詞が待つのは 8 秒まで）",
	function()
		expect(P.ShiraseMax).toBe(1)
		expect(P.ShiraseMachiKazu).toBe(4)
		expect(P.ShiraseMachiMax).toBe(15)
		expect(P.ShiraseWarikomiByo).toBe(4)
		expect(P.SerifuMachiMax).toBe(8)
	end
)

test(
	"帯が空いているときだけ、新しい知らせをすぐ出す（出している台詞も、出ている知らせも切らない）",
	function()
		expect(ObiJun.dasuOf(false, false)).toBe(true)
		expect(ObiJun.dasuOf(true, false)).toBe(false)
		expect(ObiJun.dasuOf(false, true)).toBe(false)
		expect(ObiJun.dasuOf(true, true)).toBe(false)
	end
)

test("待っている知らせは、届いた順に 1 件ずつ取り出す", function()
	local jotai = ObiJun.new()
	local a = ObiJun.ireru(jotai, "Hikei", nil, 10)
	local b = ObiJun.ireru(jotai, "Gundan", nil, 11)
	local c = ObiJun.ireru(jotai, "Shiki", nil, 12)
	local dasu, kigire = ObiJun.toridasu(jotai, 13)
	expect(#dasu).toBe(1)
	expect(dasu[1]).toBe(a)
	expect(#kigire).toBe(0)
	expect(ObiJun.toridasu(jotai, 13)[1]).toBe(b)
	expect(ObiJun.toridasu(jotai, 13)[1]).toBe(c)
	expect(#ObiJun.toridasu(jotai, 13)).toBe(0)
end)

test("目標の指示、危機の順に先に出し、ほかは届いた順", function()
	local jotai = ObiJun.new()
	local hikei = ObiJun.ireru(jotai, "Hikei", nil, 10)
	local kiki = ObiJun.ireru(jotai, "Kiki", nil, 11)
	local mokuhyo = ObiJun.ireru(jotai, "Mokuhyo", nil, 12)
	local kiki2 = ObiJun.ireru(jotai, "Kiki", nil, 12.5)
	expect(ObiJun.toridasu(jotai, 13)[1]).toBe(mokuhyo)
	expect(ObiJun.toridasu(jotai, 13)[1]).toBe(kiki)
	expect(ObiJun.toridasu(jotai, 13)[1]).toBe(kiki2)
	expect(ObiJun.toridasu(jotai, 13)[1]).toBe(hikei)
end)

test("同じまとめの鍵の知らせ（制圧）は、最初の 1 件の番で一緒に取り出す", function()
	local jotai = ObiJun.new()
	local a = ObiJun.ireru(jotai, "Seiatsu", "Seiatsu", 10)
	local hikei = ObiJun.ireru(jotai, "Hikei", nil, 11)
	local b = ObiJun.ireru(jotai, "Seiatsu", "Seiatsu", 12)
	local dasu = ObiJun.toridasu(jotai, 13)
	expect(#dasu).toBe(2)
	expect(dasu[1]).toBe(a)
	expect(dasu[2]).toBe(b)
	expect(idsOf(jotai)).toBe(`Hikei{hikei}`)
end)

test(
	"上限を超えたら、士気 → 軍団 → 危機の順に、同じ種類は古いものから捨てる。秘計の知らせ（#144）と制圧の知らせ（#225）は捨てない",
	function()
		local jotai = ObiJun.new()
		local shiki1 = ObiJun.ireru(jotai, "Shiki", nil, 1)
		local gundan = ObiJun.ireru(jotai, "Gundan", nil, 2)
		local shiki2 = ObiJun.ireru(jotai, "Shiki", nil, 3)
		local _, nashi = ObiJun.ireru(jotai, "Hikei", nil, 4)
		expect(#nashi).toBe(0)
		expect(#jotai.machi).toBe(P.ShiraseMachiKazu)
		-- 5 件目。古い士気から捨てる
		local kiki, suteta = ObiJun.ireru(jotai, "Kiki", nil, 5)
		expect(#suteta).toBe(1)
		expect(suteta[1]).toBe(shiki1)
		-- 制圧が届いても、捨てるのは士気（制圧は捨てない）
		local seiatsu1, suteta2 = ObiJun.ireru(jotai, "Seiatsu", "Seiatsu", 6)
		expect(suteta2[1]).toBe(shiki2)
		-- 士気が無くなったら軍団、危機の順。制圧と秘計は残る
		local seiatsu2, suteta3 = ObiJun.ireru(jotai, "Seiatsu", "Seiatsu", 7)
		expect(suteta3[1]).toBe(gundan)
		local kiki2, suteta4 = ObiJun.ireru(jotai, "Kiki", nil, 8)
		expect(suteta4[1]).toBe(kiki)
		-- 危機も、秘計と制圧より先に捨てる（今入れた危機のこともある）
		local _, suteta5 = ObiJun.ireru(jotai, "Kiki", nil, 9)
		expect(suteta5[1]).toBe(kiki2)
		expect(#jotai.machi).toBe(P.ShiraseMachiKazu)
		expect(jotai.suteta).toBe(5)
		local hikeiNokoru = false
		local seiatsuKazu = 0
		for _, ken in jotai.machi do
			hikeiNokoru = hikeiNokoru or ken.shurui == "Hikei"
			if ken.id == seiatsu1 or ken.id == seiatsu2 then
				seiatsuKazu += 1
			end
		end
		expect(hikeiNokoru).toBe(true)
		expect(seiatsuKazu).toBe(2)
		-- 制圧の知らせだけが上限を超えて届いても、1 つも捨てない。待ちすぎでも捨てずに、まとめて出す（#225）
		local seiatsuDake = ObiJun.new()
		for i = 1, P.ShiraseMachiKazu + 3 do
			local _, sutetaSeiatsu = ObiJun.ireru(seiatsuDake, "Seiatsu", "Seiatsu", i)
			expect(#sutetaSeiatsu).toBe(0)
		end
		local dasuSeiatsu, kigireSeiatsu = ObiJun.toridasu(seiatsuDake, 999)
		expect(#dasuSeiatsu).toBe(P.ShiraseMachiKazu + 3)
		expect(#kigireSeiatsu).toBe(0)
		expect(seiatsuDake.kigire).toBe(0)
		-- 秘計の知らせだけが上限を超えて届いても、1 つも捨てない（上限を超えて待たせる）
		local hikeiDake = ObiJun.new()
		for i = 1, P.ShiraseMachiKazu + 3 do
			local _, hikeiSuteta = ObiJun.ireru(hikeiDake, "Hikei", nil, i)
			expect(#hikeiSuteta).toBe(0)
		end
		expect(#hikeiDake.machi).toBe(P.ShiraseMachiKazu + 3)
	end
)

test(
	"目標の指示は上限を超えても捨てない。入ってきた士気は自分が捨てられる",
	function()
		local jotai = ObiJun.new()
		for i = 1, P.ShiraseMachiKazu + 2 do
			local _, suteta = ObiJun.ireru(jotai, "Mokuhyo", nil, i)
			expect(#suteta).toBe(0)
		end
		expect(#jotai.machi).toBe(P.ShiraseMachiKazu + 2)
		local shiki, suteta = ObiJun.ireru(jotai, "Shiki", nil, 20)
		expect(suteta[1]).toBe(shiki)
		expect(#jotai.machi).toBe(P.ShiraseMachiKazu + 2)
	end
)

test(
	"待ちすぎた知らせは出さずに捨てる。目標の指示と秘計の知らせは捨てない（#144）",
	function()
		local jotai = ObiJun.new()
		local shiki = ObiJun.ireru(jotai, "Shiki", nil, 0)
		local mokuhyo = ObiJun.ireru(jotai, "Mokuhyo", nil, 0)
		local gundan = ObiJun.ireru(jotai, "Gundan", nil, 10)
		-- ちょうど上限の秒は、まだ出す
		local dasu, kigire = ObiJun.toridasu(jotai, P.ShiraseMachiMax)
		expect(dasu[1]).toBe(mokuhyo)
		expect(#kigire).toBe(0)
		local dasu2, kigire2 = ObiJun.toridasu(jotai, P.ShiraseMachiMax + 0.1)
		expect(#kigire2).toBe(1)
		expect(kigire2[1]).toBe(shiki)
		expect(dasu2[1]).toBe(gundan)
		expect(jotai.kigire).toBe(1)
		-- 秘計の知らせは、どれだけ待っても出す（発動・失敗・打ち消し・期限切れの文を落とさない）
		local hikeiMachi = ObiJun.new()
		local hikei = ObiJun.ireru(hikeiMachi, "Hikei", nil, 0)
		local dasu3, kigire3 = ObiJun.toridasu(hikeiMachi, 999)
		expect(dasu3[1]).toBe(hikei)
		expect(#kigire3).toBe(0)
		expect(hikeiMachi.kigire).toBe(0)
		local nokoru = ObiJun.new()
		local furui = ObiJun.ireru(nokoru, "Mokuhyo", nil, 0)
		expect(ObiJun.toridasu(nokoru, 999)[1]).toBe(furui)
	end
)

test(
	"台詞が続くときは、ShiraseWarikomiByo 秒より長く待った知らせを次の台詞の前に 1 件出す",
	function()
		local jotai = ObiJun.new()
		expect(ObiJun.warikomuOf(jotai, 100, false)).toBe(false)
		ObiJun.ireru(jotai, "Gundan", nil, 100)
		expect(ObiJun.warikomuOf(jotai, 100 + P.ShiraseWarikomiByo - 0.1, false)).toBe(false)
		expect(ObiJun.warikomuOf(jotai, 100 + P.ShiraseWarikomiByo, false)).toBe(true)
		-- 次の台詞が最終離脱か討ち取りなら、割り込まない
		expect(ObiJun.warikomuOf(jotai, 100 + P.ShiraseWarikomiByo, true)).toBe(false)
		-- 待ちすぎて出さない知らせのためには割り込まない
		expect(ObiJun.warikomuOf(jotai, 100 + P.ShiraseMachiMax + 1, false)).toBe(false)
		-- 秘計の知らせは待ちすぎにならないので、長く待った後も割り込む
		local hikei = ObiJun.new()
		ObiJun.ireru(hikei, "Hikei", nil, 100)
		expect(ObiJun.warikomuOf(hikei, 100 + P.ShiraseMachiMax + 1, false)).toBe(true)
	end
)

test(
	"危機は待たずに次の台詞の前に出す。目標の指示は、次が最終離脱か討ち取りでも出す",
	function()
		local kiki = ObiJun.new()
		ObiJun.ireru(kiki, "Kiki", nil, 100)
		expect(ObiJun.warikomuOf(kiki, 100, false)).toBe(true)
		expect(ObiJun.warikomuOf(kiki, 100, true)).toBe(false)
		local mokuhyo = ObiJun.new()
		ObiJun.ireru(mokuhyo, "Mokuhyo", nil, 100)
		expect(ObiJun.warikomuOf(mokuhyo, 100, false)).toBe(true)
		expect(ObiJun.warikomuOf(mokuhyo, 100, true)).toBe(true)
	end
)

test("戦闘の出撃メンバーの間から外れたら、待っている知らせをぜんぶ捨てる", function()
	local jotai = ObiJun.new()
	local a = ObiJun.ireru(jotai, "Hikei", nil, 1)
	local b = ObiJun.ireru(jotai, "Mokuhyo", nil, 2)
	local suteta = ObiJun.suteru(jotai)
	expect(#suteta).toBe(2)
	expect(suteta[1]).toBe(a)
	expect(suteta[2]).toBe(b)
	expect(#jotai.machi).toBe(0)
	expect(#ObiJun.toridasu(jotai, 3)).toBe(0)
end)

test(
	"残して出す目標の枠は、帯が空いていて待っている知らせが無いときだけ見せ始め、見せたら隠さない",
	function()
		expect(ObiJun.nokoshiOf(false, 0, false, 0)).toBe(true)
		expect(ObiJun.nokoshiOf(false, 1, false, 0)).toBe(false)
		expect(ObiJun.nokoshiOf(false, 0, true, 0)).toBe(false)
		expect(ObiJun.nokoshiOf(false, 0, false, 1)).toBe(false)
		expect(ObiJun.nokoshiOf(true, 1, true, 1)).toBe(true)
	end
)

test(
	"記録は、待っている数・待たせた数・捨てた数・割り込ませた数・戦闘の終わりに出した数と捨てた数",
	function()
		local jotai = ObiJun.new()
		expect(ObiJun.kirokuOf(jotai)).toBe("machi=0 matta=0 suteta=0 kigire=0 warikomi=0 owari=0 owariKiri=0")
		ObiJun.ireru(jotai, "Hikei", nil, 1)
		ObiJun.ireru(jotai, "Gundan", nil, 2)
		ObiJun.toridasu(jotai, 3)
		ObiJun.warikonda(jotai)
		expect(ObiJun.kirokuOf(jotai)).toBe("machi=1 matta=2 suteta=0 kigire=0 warikomi=1 owari=0 owariKiri=0")
		ObiJun.ireru(jotai, "Uchitori", nil, 4)
		ObiJun.ireru(jotai, "Uchitori", nil, 5)
		ObiJun.owari(jotai)
		ObiJun.owariToridasu(jotai, 0)
		ObiJun.owariKiru(jotai)
		ObiJun.owariKitta(jotai)
		expect(ObiJun.kirokuOf(jotai)).toBe("machi=0 matta=4 suteta=0 kigire=0 warikomi=1 owari=1 owariKiri=2")
	end
)

test(
	"敵の将の撃破の知らせは、上限を超えても捨てない。ほかの種類の捨てる順は変えない（#182 の PM判断 2026-11-29 13:10）",
	function()
		expect(ObiJun.sutenaiOf("Mokuhyo")).toBe(true)
		expect(ObiJun.sutenaiOf("Hikei")).toBe(true)
		expect(ObiJun.sutenaiOf("Uchitori")).toBe(true)
		for _, shurui in ObiJun.SUTERU_JUN do
			expect(ObiJun.sutenaiOf(shurui)).toBe(false)
		end
		expect(ObiJun.sutenaiOf("Seiatsu")).toBe(true)
		-- 策の成否の札（#472）も捨てない
		expect(ObiJun.sutenaiOf("Saku")).toBe(true)
		expect(table.concat(ObiJun.SUTERU_JUN, ",")).toBe("Shiki,Gundan,Kiki")
		-- 撃破の知らせだけが上限を超えて届いても、1 つも捨てない
		local dake = ObiJun.new()
		for i = 1, P.ShiraseMachiKazu + 3 do
			local _, suteta = ObiJun.ireru(dake, "Uchitori", nil, i)
			expect(#suteta).toBe(0)
		end
		expect(#dake.machi).toBe(P.ShiraseMachiKazu + 3)
		-- 撃破・秘計・目標の指示で上限まで埋まっていれば、後から来た軍団・危機が自分で捨てられる
		local jotai = ObiJun.new()
		local uchitori = ObiJun.ireru(jotai, "Uchitori", nil, 1)
		ObiJun.ireru(jotai, "Hikei", nil, 2)
		ObiJun.ireru(jotai, "Mokuhyo", nil, 3)
		local shiki = ObiJun.ireru(jotai, "Shiki", nil, 4)
		local gundan, suteta = ObiJun.ireru(jotai, "Gundan", nil, 5)
		expect(suteta[1]).toBe(shiki)
		local kiki, suteta2 = ObiJun.ireru(jotai, "Kiki", nil, 6)
		expect(suteta2[1]).toBe(gundan)
		local uchitori2, suteta3 = ObiJun.ireru(jotai, "Uchitori", nil, 7)
		expect(suteta3[1]).toBe(kiki)
		expect(idsOf(jotai)).toBe(`Uchitori{uchitori},Hikei2,Mokuhyo3,Uchitori{uchitori2}`)
	end
)

test(
	"敵の将の撃破の知らせは、待ちすぎでも出す。出す順は先頭（目標の指示・危機より前）で、次の台詞が何でも待たずに先に出す（#213 の PM判断 2026-12-01 17:30。前は秘計の知らせと同じ届いた順）",
	function()
		local jotai = ObiJun.new()
		local gundan = ObiJun.ireru(jotai, "Gundan", nil, 0)
		local uchitori = ObiJun.ireru(jotai, "Uchitori", nil, 0)
		local dasu, kigire = ObiJun.toridasu(jotai, 999)
		expect(dasu[1]).toBe(uchitori)
		expect(kigire[1]).toBe(gundan)
		expect(jotai.kigire).toBe(1)
		-- 強敵が現れた知らせ（本人 2026-12-07）→ 撃破の札 → 敵の将の一時退避・予備兵なし（#382）→ 目標の指示 → 危機 → ほかは届いた順
		expect(ObiJun.SAKI_JUN).toEqual({ "Kyoteki", "Uchitori", "Gekiha", "Mokuhyo", "Kiki" })
		local jun = ObiJun.new()
		local hikei = ObiJun.ireru(jun, "Hikei", nil, 10)
		local mokuhyo = ObiJun.ireru(jun, "Mokuhyo", nil, 10.5)
		local uchitori2 = ObiJun.ireru(jun, "Uchitori", nil, 11)
		local kiki = ObiJun.ireru(jun, "Kiki", nil, 12)
		expect(ObiJun.toridasu(jun, 13)[1]).toBe(uchitori2)
		expect(ObiJun.toridasu(jun, 13)[1]).toBe(mokuhyo)
		expect(ObiJun.toridasu(jun, 13)[1]).toBe(kiki)
		expect(ObiJun.toridasu(jun, 13)[1]).toBe(hikei)
		-- 台詞が続くときも、ShiraseWarikomiByo 秒を待たずに次の台詞の前に出す。次の台詞が一時退避・最終離脱・討ち取り
		-- （yusen）でも出す（前は ShiraseWarikomiByo 秒待ち、yusen なら割り込ませなかった）
		local wari = ObiJun.new()
		ObiJun.ireru(wari, "Uchitori", nil, 100)
		expect(ObiJun.warikomuOf(wari, 100, false)).toBe(true)
		expect(ObiJun.warikomuOf(wari, 100, true)).toBe(true)
		expect(ObiJun.warikomuOf(wari, 100 + P.ShiraseWarikomiByo, true)).toBe(true)
		expect(ObiJun.warikomuOf(wari, 100 + P.ShiraseMachiMax + 1, true)).toBe(true)
		-- ほかの知らせは今までどおり（秘計の知らせは ShiraseWarikomiByo 秒待ってから。yusen なら割り込ませない）
		local hoka = ObiJun.new()
		ObiJun.ireru(hoka, "Hikei", nil, 100)
		expect(ObiJun.warikomuOf(hoka, 100, false)).toBe(false)
		expect(ObiJun.warikomuOf(hoka, 100 + P.ShiraseWarikomiByo, false)).toBe(true)
		expect(ObiJun.warikomuOf(hoka, 100 + P.ShiraseWarikomiByo, true)).toBe(false)
	end
)

test(
	"上忍の軍団の知らせは、自分の軍の危機・敵の将の撃破・ほかの軍団の知らせに分ける",
	function()
		expect(ObiJun.gundanShuruiOf(true, false)).toBe("Kiki")
		expect(ObiJun.gundanShuruiOf(false, true)).toBe("Uchitori")
		expect(ObiJun.gundanShuruiOf(false, false)).toBe("Gundan")
		-- 敵の将の一時退避・予備兵なし（撃破を伝える札。#382）は Gekiha。危機と「撃破！」の分け方が先
		expect(ObiJun.gundanShuruiOf(false, false, true)).toBe("Gekiha")
		expect(ObiJun.gundanShuruiOf(false, true, true)).toBe("Uchitori")
		expect(ObiJun.gundanShuruiOf(true, false, true)).toBe("Kiki")
	end
)

test(
	"敵の将の一時退避・予備兵なしの札（Gekiha）は、上限を超えても待ちすぎでも捨てず、撃破の札の次・目標の指示の前に出す（#382）",
	function()
		expect(ObiJun.sutenaiOf("Gekiha")).toBe(true)
		expect(table.find(ObiJun.SUTERU_JUN, "Gekiha")).toBe(nil)
		expect(table.find(ObiJun.SAKI_JUN, "Gekiha")).toBe(table.find(ObiJun.SAKI_JUN, "Uchitori") :: number + 1)
		expect(ObiJun.matomeOf("Gekiha")).toBe(nil)
		-- 待ちを士気で埋めた後に届いた一時退避の札は残り、代わりに士気の札を捨てる
		local jotai = ObiJun.new()
		for i = 1, P.ShiraseMachiKazu do
			ObiJun.ireru(jotai, "Shiki", nil, i)
		end
		local taihi, suteta = ObiJun.ireru(jotai, "Gekiha", nil, 10)
		expect(#suteta).toBe(1)
		expect(table.find(suteta, taihi)).toBe(nil)
		-- 一時退避の札だけで上限を超えても、1 つも捨てない
		local dake = ObiJun.new()
		for i = 1, P.ShiraseMachiKazu + 3 do
			local _, sute = ObiJun.ireru(dake, "Gekiha", nil, i)
			expect(#sute).toBe(0)
		end
		-- 待ちすぎ（ShiraseMachiMax 秒）でも捨てない
		local nagai = ObiJun.new()
		local saki = ObiJun.ireru(nagai, "Gundan", nil, 0)
		local gekiha = ObiJun.ireru(nagai, "Gekiha", nil, 0.5)
		local dasu, kigire = ObiJun.toridasu(nagai, P.ShiraseMachiMax + 10)
		expect(dasu).toEqual({ gekiha })
		expect(kigire).toEqual({ saki })
		-- 出す順: 先に届いた制圧・秘計・目標の指示より前、撃破の札より後。一時退避どうしは届いた順（まとめない）。
		-- どれも捨てない種類なので、上限を超えても全部出る
		local jun = ObiJun.new()
		local seiatsu = ObiJun.ireru(jun, "Seiatsu", "Seiatsu", 0)
		local hikei = ObiJun.ireru(jun, "Hikei", nil, 0.1)
		local mokuhyo = ObiJun.ireru(jun, "Mokuhyo", nil, 0.2)
		local taihi1 = ObiJun.ireru(jun, "Gekiha", nil, 0.3)
		local taihi2 = ObiJun.ireru(jun, "Gekiha", nil, 0.4)
		local uchitori = ObiJun.ireru(jun, "Uchitori", "Uchitori", 0.5)
		local junban: { number } = {}
		for _ = 1, 6 do
			table.insert(junban, ObiJun.toridasu(jun, 1)[1])
		end
		expect(junban).toEqual({ uchitori, taihi1, taihi2, mokuhyo, seiatsu, hikei })
		-- 戦闘が決着で終わった時は、「撃破！」だけを残す（一時退避の札は再起の知らせなので捨てる）
		local owari = ObiJun.new()
		local taihiOwari = ObiJun.ireru(owari, "Gekiha", nil, 0)
		expect(ObiJun.owari(owari)).toEqual({ taihiOwari })
	end
)

test(
	"戦闘の終わりの値は仮の値（撃破の知らせは 1.5 秒ずつ・3.5 秒まで）。決着の演出の秒数に収まる",
	function()
		expect(P.OwariUchitoriByo).toBe(1.5)
		expect(P.OwariMachiMax).toBe(3.5)
		-- ふだんの知らせより短く、1 件は必ず出し切れる
		expect(P.OwariUchitoriByo < Config.Hikei.NoticeTime).toBe(true)
		expect(P.OwariUchitoriByo <= P.OwariMachiMax).toBe(true)
		-- 締め台詞のある決着の勝敗の表示を遅らせない。締め台詞の無い決着でも、リザルトの前に終わる
		expect(P.OwariMachiMax <= Config.Ketchaku.SerifuSeconds).toBe(true)
		expect(P.OwariMachiMax < Config.Ketchaku.NoSerifuSeconds + Config.Ketchaku.YoinSeconds).toBe(true)
		-- 締め台詞は、撃破の知らせを出し切るまで待てる
		expect(P.OwariMachiMax < P.SerifuMachiMax).toBe(true)
	end
)

test(
	"戦闘が決着で終わったら、待っている知らせのうち敵の将の撃破の知らせだけを届いた順に残す",
	function()
		local jotai = ObiJun.new()
		local hikei = ObiJun.ireru(jotai, "Hikei", nil, 1)
		local a = ObiJun.ireru(jotai, "Uchitori", nil, 2)
		local mokuhyo = ObiJun.ireru(jotai, "Mokuhyo", nil, 3)
		local b = ObiJun.ireru(jotai, "Uchitori", nil, 4)
		expect(ObiJun.uchitoriKazuOf(jotai)).toBe(2)
		local suteta = ObiJun.owari(jotai)
		expect(#suteta).toBe(2)
		expect(suteta[1]).toBe(hikei)
		expect(suteta[2]).toBe(mokuhyo)
		expect(idsOf(jotai)).toBe(`Uchitori{a},Uchitori{b}`)
		expect(ObiJun.uchitoriKazuOf(jotai)).toBe(2)
		-- 撃破の知らせが無ければ、ぜんぶ捨てる（今までどおり）
		local nashi = ObiJun.new()
		ObiJun.ireru(nashi, "Hikei", nil, 1)
		ObiJun.ireru(nashi, "Gundan", nil, 2)
		expect(#ObiJun.owari(nashi)).toBe(2)
		expect(#nashi.machi).toBe(0)
	end
)

test(
	"戦闘の終わりの撃破の知らせは、届いた順に 1 件ずつ出す。OwariMachiMax 秒までに出し切れない分は捨てる",
	function()
		local jotai = ObiJun.new()
		local a = ObiJun.ireru(jotai, "Uchitori", nil, 1)
		local b = ObiJun.ireru(jotai, "Uchitori", nil, 2)
		local c = ObiJun.ireru(jotai, "Uchitori", nil, 3)
		ObiJun.owari(jotai)
		local dasu, suteta = ObiJun.owariToridasu(jotai, 0)
		expect(dasu).toBe(a)
		expect(#suteta).toBe(0)
		-- ちょうど出し切れる秒は、まだ出す
		local dasu2, suteta2 = ObiJun.owariToridasu(jotai, P.OwariMachiMax - P.OwariUchitoriByo)
		expect(dasu2).toBe(b)
		expect(#suteta2).toBe(0)
		local dasu3, suteta3 = ObiJun.owariToridasu(jotai, P.OwariMachiMax - P.OwariUchitoriByo + 0.1)
		expect(dasu3).toBe(nil)
		expect(#suteta3).toBe(1)
		expect(suteta3[1]).toBe(c)
		expect(jotai.owari).toBe(2)
		expect(jotai.owariKiri).toBe(1)
		expect(#jotai.machi).toBe(0)
		-- 待っている撃破の知らせが無ければ、何も出さず何も捨てない（後から届いたほかの知らせは待ちに残す）
		ObiJun.ireru(jotai, "Hikei", nil, 4)
		local dasu4, suteta4 = ObiJun.owariToridasu(jotai, 0)
		expect(dasu4).toBe(nil)
		expect(#suteta4).toBe(0)
		expect(#jotai.machi).toBe(1)
	end
)

test(
	"勝敗の表示は、撃破の知らせが出ている・待っている間だけ、OwariMachiMax 秒まで待つ",
	function()
		expect(ObiJun.owariMatsuOf(0.6, false, 0)).toBe(false)
		expect(ObiJun.owariMatsuOf(0.6, true, 0)).toBe(true)
		expect(ObiJun.owariMatsuOf(0.6, false, 1)).toBe(true)
		expect(ObiJun.owariMatsuOf(P.OwariMachiMax - 0.1, true, 1)).toBe(true)
		expect(ObiJun.owariMatsuOf(P.OwariMachiMax, true, 1)).toBe(false)
	end
)

test(
	"決着の演出が画面を使い始めたら、待っている撃破の知らせだけを捨てる（決着・リザルトの上に重ねない）",
	function()
		local jotai = ObiJun.new()
		local a = ObiJun.ireru(jotai, "Uchitori", nil, 1)
		local hikei = ObiJun.ireru(jotai, "Hikei", nil, 2)
		local b = ObiJun.ireru(jotai, "Uchitori", nil, 3)
		local suteta = ObiJun.owariKiru(jotai)
		expect(#suteta).toBe(2)
		expect(suteta[1]).toBe(a)
		expect(suteta[2]).toBe(b)
		expect(idsOf(jotai)).toBe(`Hikei{hikei}`)
		expect(jotai.owariKiri).toBe(2)
		-- 閉じた後に届いて出さなかった撃破の知らせも数える
		ObiJun.owariKitta(jotai)
		expect(jotai.owariKiri).toBe(3)
	end
)

test(
	"将を倒した時の帯の順は、札「〜を撃破！」→ 討ち取りの台詞 → 倒された将の本人の台詞（#213 の PM判断 2026-12-01 17:30・2026-12-02 09:55）",
	function()
		expect(ObiJun.SHO_GEKIHA_JUN).toEqual({ "Fuda", "Uchitori", "Honnin" })
		expect(ObiJun.shoGekihaSakiOf("Fuda", "Uchitori")).toBe(true)
		expect(ObiJun.shoGekihaSakiOf("Fuda", "Honnin")).toBe(true)
		expect(ObiJun.shoGekihaSakiOf("Uchitori", "Honnin")).toBe(true)
		expect(ObiJun.shoGekihaSakiOf("Honnin", "Uchitori")).toBe(false)
		expect(ObiJun.shoGekihaSakiOf("Honnin", "Honnin")).toBe(false)
		-- 台詞を出している間に将を倒した。目標の指示が先に待っている所へ、撃破の札が届いて待つ
		local jotai = ObiJun.new()
		local mokuhyo = ObiJun.ireru(jotai, "Mokuhyo", nil, 9)
		local fuda = ObiJun.ireru(jotai, "Uchitori", ObiJun.matomeOf("Uchitori"), 10)
		-- 台詞の順番待ち（TaihiSerifu）。出している 1 本（B20）は切らない。本人の最終離脱（B12）、0.6 秒後に討ち取りが届く
		type Gyo = { speaker: string, id: string }
		local queue = Serifu.newBattleQueue() :: Serifu.BattleQueue<Gyo>
		local generation = (TaihiSerifu.ireru(queue, { speaker = "Hayate", id = "Iga1B20" })) :: number
		expect((Serifu.nextOf(queue, generation) :: Gyo).id).toBe("Iga1B20")
		expect(ObiJun.dasuOf(true, false)).toBe(false)
		TaihiSerifu.ireru(queue, { speaker = "Aun", id = "Iga1B12" })
		TaihiSerifu.ireru(queue, { speaker = "Jin", id = "Uchitori" })
		-- 討ち取りの台詞は、待っている本人の台詞を追い越す
		expect(queue.items[1].id).toBe("Uchitori")
		expect(queue.items[2].id).toBe("Iga1B12")
		-- 出している台詞が終わった。次の台詞（討ち取り）は割り込ませない台詞（yusen）だが、撃破の札は先に出す。
		-- 先に待っていた目標の指示より前
		local function tsugiOf(): (boolean, boolean)
			local id = queue.items[1].id
			return TaihiSerifu.warikomasenai(id), TaihiSerifu.isUchitori(id)
		end
		local yusen, uchitori = tsugiOf()
		expect(yusen).toBe(true)
		expect(uchitori).toBe(true)
		expect(ObiJun.warikomuOf(jotai, 10.1, yusen, nil, false, uchitori)).toBe(true)
		expect(ObiJun.toridasu(jotai, 10.1)).toEqual({ fuda })
		-- 札が消えた。討ち取りは札の直後で、待っている目標の指示も先に出さない（2026-12-02 09:55。前は 札 → 目標 → 討ち取り）
		expect(ObiJun.warikomuOf(jotai, 14.4, yusen, nil, false, uchitori)).toBe(false)
		expect((Serifu.nextOf(queue, generation) :: Gyo).id).toBe("Uchitori")
		-- 討ち取りが終わった。次の台詞（本人の最終離脱）の前に、目標の指示は今までどおりその番で出る
		yusen, uchitori = tsugiOf()
		expect(yusen).toBe(true)
		expect(uchitori).toBe(false)
		expect(ObiJun.warikomuOf(jotai, 19.9, yusen, nil, false, uchitori)).toBe(true)
		expect(ObiJun.toridasu(jotai, 19.9)).toEqual({ mokuhyo })
		-- 待っている知らせが無くなれば、台詞へ戻る（本人）
		expect(ObiJun.warikomuOf(jotai, 24.9, yusen, nil, true, uchitori)).toBe(false)
		expect((Serifu.nextOf(queue, generation) :: Gyo).id).toBe("Iga1B12")
	end
)

test(
	"次の台詞が討ち取りなら、先に出す知らせは撃破の札だけ。次の台詞が最終離脱・一時退避なら、目標の指示は今までどおり先に出す（#213 の PM判断 2026-12-02 09:55）",
	function()
		-- 待っているのが目標の指示だけ: 討ち取りの前には出さない。危機・長く待った知らせも出さない
		local jotai = ObiJun.new()
		local mokuhyo = ObiJun.ireru(jotai, "Mokuhyo", nil, 10)
		ObiJun.ireru(jotai, "Kiki", nil, 0)
		expect(ObiJun.warikomuOf(jotai, 12, true, nil, false, true)).toBe(false)
		expect(ObiJun.warikomuOf(jotai, 12, false, nil, false, true)).toBe(false)
		-- 目標の指示と撃破の札が待っている: ゆずって、取り出すのは札だけ（目標の指示は待ちに残る）
		local fuda = ObiJun.ireru(jotai, "Uchitori", ObiJun.matomeOf("Uchitori"), 11)
		expect(ObiJun.warikomuOf(jotai, 12, true, nil, false, true)).toBe(true)
		expect(ObiJun.toridasu(jotai, 12)).toEqual({ fuda })
		expect(ObiJun.warikomuOf(jotai, 16.3, true, nil, false, true)).toBe(false)
		expect(idsOf(jotai)).toBe(`Mokuhyo{mokuhyo},Kiki2`)
		-- 次の台詞が最終離脱・一時退避（yusen）や、ほかの台詞なら、今までどおり目標の指示にゆずる（uchitori を省いても同じ）
		expect(ObiJun.warikomuOf(jotai, 16.3, true, nil, false, false)).toBe(true)
		expect(ObiJun.warikomuOf(jotai, 16.3, true)).toBe(true)
		expect(ObiJun.warikomuOf(jotai, 16.3, false, nil, false, false)).toBe(true)
		expect(ObiJun.toridasu(jotai, 16.3)).toEqual({ mokuhyo })
		-- 一時退避・最終離脱・討ち取りの台詞は yusen、討ち取りの印は討ち取りだけ
		expect(TaihiSerifu.warikomasenai("Uchitori")).toBe(true)
		expect(TaihiSerifu.isUchitori("Uchitori")).toBe(true)
		for _, id in { "Iga1B12", TaihiSerifu.kumi.Aun.taihi[1].id } do
			expect(TaihiSerifu.warikomasenai(id)).toBe(true)
			expect(TaihiSerifu.isUchitori(id)).toBe(false)
		end
	end
)

test(
	"段を進めた撃破の帯は 札 → 討ち取り → 本人 → 目標 → 台本の行。討ち取りは待っている目標と台本の行を追い越し、本人の台詞は追い越さない（#213 の PM判断 2026-12-02 09:55）",
	function()
		type Gyo = { speaker: string, id: string }
		-- 帯に出た順を、SerifuController と同じ手順で並べる: 次の台詞の前にゆずるかを決め（札は「1 件だけ」に数えない）、
		-- 目標の指示の行は、番が来たら知らせの待ちへ入れて次の台詞の前に出す
		local function nagasu(todoku: { Gyo }): { string }
			local jotai = ObiJun.new()
			local shiraseNa: { [number]: string } = {}
			local deta: { string } = {}
			local queue = Serifu.newBattleQueue() :: Serifu.BattleQueue<Gyo>
			-- 台詞を 1 本出している間に将を倒した。札は台詞の間なので待つ
			local generation = (TaihiSerifu.ireru(queue, { speaker = "Hayate", id = "ShikenTsujo" })) :: number
			expect((Serifu.nextOf(queue, generation) :: Gyo).id).toBe("ShikenTsujo")
			shiraseNa[(ObiJun.ireru(jotai, "Uchitori", ObiJun.matomeOf("Uchitori"), 0))] = "Fuda"
			for _, line in todoku do
				TaihiSerifu.ireru(queue, line)
			end
			local now = 1
			while #queue.items > 0 do
				local sumi = false
				for _ = 1, 4 do
					local saki = queue.items[1]
					if not saki or Mokuhyo.isMokuhyo(saki.id) then
						break
					end
					local yusen, uchitori = TaihiSerifu.warikomasenai(saki.id), TaihiSerifu.isUchitori(saki.id)
					if #jotai.machi == 0 or not ObiJun.warikomuOf(jotai, now, yusen, nil, sumi, uchitori) then
						break
					end
					local fuda = ObiJun.uchitoriKazuOf(jotai) > 0
					for _, id in (ObiJun.toridasu(jotai, now)) do
						table.insert(deta, shiraseNa[id])
					end
					sumi = sumi or not fuda
					now += 1
				end
				local line = Serifu.nextOf(queue, generation) :: Gyo
				if Mokuhyo.isMokuhyo(line.id) then
					shiraseNa[(ObiJun.ireru(jotai, "Mokuhyo", nil, now))] = line.id
				else
					table.insert(deta, line.id)
					now += 1
				end
			end
			for _, id in (ObiJun.toridasu(jotai, now)) do
				table.insert(deta, shiraseNa[id])
			end
			return deta
		end
		local uchitori: Gyo = { speaker = "Jin", id = "Uchitori" }
		local mokuhyo: Gyo = { speaker = "Atoza", id = "MokuhyoAtoza" }
		local daihon: Gyo = { speaker = "Atoza", id = "Iga1B31" }
		-- サーバーが送る順は 本人 → 目標 → 台本の行 → 0.6 秒後に討ち取り。本人が最終離脱でも一時退避でも同じ
		for _, honnin in { "Iga1B12", "TaihiAun1" } do
			expect(nagasu({ { speaker = "Aun", id = honnin }, mokuhyo, daihon, uchitori })).toEqual({
				"Fuda",
				"Uchitori",
				honnin,
				"MokuhyoAtoza",
				"Iga1B31",
			})
		end
		-- 本人の台詞が無い将（台詞の組が無い・もう言った）でも、討ち取りは札の直後で、目標と台本の行より前
		expect(nagasu({ mokuhyo, daihon, uchitori })).toEqual({ "Fuda", "Uchitori", "MokuhyoAtoza", "Iga1B31" })
		-- 本人の台詞は、先に待っている目標と台本の行を追い越さない（今までどおり）。最終離脱はその後ろ、一時退避は末尾
		expect(nagasu({ mokuhyo, daihon, { speaker = "Aun", id = "Iga1B12" }, uchitori })).toEqual({
			"Fuda",
			"Uchitori",
			"MokuhyoAtoza",
			"Iga1B31",
			"Iga1B12",
		})
		expect(nagasu({ mokuhyo, daihon, { speaker = "Aun", id = "TaihiAun1" }, uchitori })).toEqual({
			"Fuda",
			"Uchitori",
			"MokuhyoAtoza",
			"Iga1B31",
			"TaihiAun1",
		})
	end
)

test(
	"撃破の札を出した将の「一時退避 / 予備兵なし」の札は帯に届かない。待ちすぎ（Kigire）で捨てる知らせも作られない（#213 の PM判断 2026-12-02 09:55）",
	function()
		local MINE = "Mikatagun"
		-- 敵の将を倒した時にサーバーが送る札を、帯の知らせの種類にして並べる（GundanService の onDefeated → notifyChanges の順。
		-- yobihei は撃破を帳簿に通した後に予備兵があるか）
		local function shuruiOf(yobihei: boolean): { ObiJun.Shurui }
			local ima = GundanNotice.yosuOf("Saikimachi", if yobihei then nil else "NoYobihei")
			local narabi: { ObiJun.Shurui } = {}
			local gekihaFuda = GundanNotice.sokuUchitoriOf(ima, "Tekigun", MINE, false)
			if gekihaFuda then
				table.insert(narabi, ObiJun.gundanShuruiOf(false, true))
			end
			local kind = GundanNotice.kindFor("Ikiteru", ima, "Tekigun", MINE)
			if kind and not GundanNotice.gekihaZumiOf(kind, gekihaFuda) then
				table.insert(narabi, ObiJun.gundanShuruiOf(false, kind == "Uchitori"))
			end
			return narabi
		end
		-- 予備兵なしで倒した将（伊賀1 の上忍4 を予備兵 0 で・伊賀2 の護衛など）: 撃破の札の 1 枚だけ
		expect(shuruiOf(false)).toEqual({ "Uchitori" })
		-- 台詞の間に倒して待たせ、札 → 討ち取り → 本人 の後（15.3 秒 > ShiraseMachiMax）に見ても、待ちすぎで捨てる知らせが無い
		-- （前は「〜が一時退避」と「予備兵なし」の札が待ちに入り、15 秒で Kigire になった）
		local jotai = ObiJun.new()
		for _, shurui in shuruiOf(false) do
			ObiJun.ireru(jotai, shurui, ObiJun.matomeOf(shurui), 0)
		end
		expect(idsOf(jotai)).toBe("Uchitori1")
		expect(#(ObiJun.toridasu(jotai, 5.5))).toBe(1)
		local dasu, kigire = ObiJun.toridasu(jotai, P.ShiraseMachiMax + 0.35)
		expect(#dasu).toBe(0)
		expect(#kigire).toBe(0)
		expect(jotai.kigire).toBe(0)
		-- 撃破の札が出ない将（予備兵があって再起する将）の「〜が一時退避」の札は、今までどおり 1 枚届く
		expect(shuruiOf(true)).toEqual({ "Gundan" })
	end
)

test(
	"撃破の札のほかの知らせにもうゆずった台詞の間（sumi）は、撃破の札と危機の札（#372。次の台詞が yusen でなければ）だけを先に出す。ほかの知らせは今までどおり次の台詞の後",
	function()
		local jotai = ObiJun.new()
		ObiJun.ireru(jotai, "Kiki", nil, 10)
		ObiJun.ireru(jotai, "Mokuhyo", nil, 10)
		-- 先に出ていた知らせが消えるのを台詞が待った後。目標の指示はもう出さないが、危機は次の台詞が yusen でなければ出す
		expect(ObiJun.warikomuOf(jotai, 12, false, nil, true)).toBe(true)
		expect(ObiJun.warikomuOf(jotai, 12, true, nil, true)).toBe(false)
		-- 撃破の札が待っていれば、sumi でも、次の台詞が一時退避・最終離脱・討ち取りでも先に出す
		local fuda = ObiJun.ireru(jotai, "Uchitori", ObiJun.matomeOf("Uchitori"), 11)
		expect(ObiJun.warikomuOf(jotai, 12, true, nil, true)).toBe(true)
		expect(ObiJun.toridasu(jotai, 12)[1]).toBe(fuda)
		-- 札を出した後は、また出さない（札のほかにはもうゆずってある）
		expect(ObiJun.warikomuOf(jotai, 12, true, nil, true)).toBe(false)
		-- sumi を省く・false なら今までの決まり（目標の指示はいつも、危機は yusen でなければ）
		expect(ObiJun.warikomuOf(jotai, 12, true)).toBe(true)
		expect(ObiJun.warikomuOf(jotai, 12, true, nil, false)).toBe(true)
	end
)

test(
	"札が出る前に届いた撃破は、1 枚にまとめて取り出す（制圧と同じまとめの鍵。同じ将の 2 回目も同じ 1 枚）",
	function()
		expect(ObiJun.matomeOf("Uchitori")).toBe("Uchitori")
		expect(ObiJun.matomeOf("Seiatsu")).toBe("Seiatsu")
		for _, shurui in { "Mokuhyo", "Kiki", "Hikei", "Gundan", "Shiki" } :: { ObiJun.Shurui } do
			expect(ObiJun.matomeOf(shurui)).toBe(nil)
		end
		local kagi = ObiJun.matomeOf("Uchitori")
		local jotai = ObiJun.new()
		local a = ObiJun.ireru(jotai, "Uchitori", kagi, 10)
		local hikei = ObiJun.ireru(jotai, "Hikei", nil, 11)
		local b = ObiJun.ireru(jotai, "Uchitori", kagi, 12)
		local mokuhyo = ObiJun.ireru(jotai, "Mokuhyo", nil, 12.5)
		local seiatsu = ObiJun.ireru(jotai, "Seiatsu", ObiJun.matomeOf("Seiatsu"), 12.6)
		-- 同じ将の 2 回目（残った兵が尽きた時）も同じ鍵で待つ（札の中で 1 人に数えるのは GundanNotice.uchitoriIreru）
		local c = ObiJun.ireru(jotai, "Uchitori", kagi, 13)
		expect(ObiJun.uchitoriKazuOf(jotai)).toBe(3)
		local dasu = ObiJun.toridasu(jotai, 13)
		expect(dasu).toEqual({ a, b, c })
		expect(ObiJun.uchitoriKazuOf(jotai)).toBe(0)
		-- 制圧とは混ぜない。残りは今までどおり 目標の指示 → 届いた順
		expect(ObiJun.toridasu(jotai, 13)).toEqual({ mokuhyo })
		expect(ObiJun.toridasu(jotai, 13)).toEqual({ hikei })
		expect(ObiJun.toridasu(jotai, 13)).toEqual({ seiatsu })
	end
)

test(
	"撃破の札は、待ちがいっぱいでも・長く待っても・台詞が続いても捨てない",
	function()
		local kagi = ObiJun.matomeOf("Uchitori")
		local jotai = ObiJun.new()
		for i = 1, P.ShiraseMachiKazu + 3 do
			local _, suteta = ObiJun.ireru(jotai, "Uchitori", kagi, i)
			expect(#suteta).toBe(0)
		end
		expect(#jotai.machi).toBe(P.ShiraseMachiKazu + 3)
		-- 上限を超えている所へほかの知らせが届けば、捨てるのはそちら（今入れた士気）
		local shiki, suteta = ObiJun.ireru(jotai, "Shiki", nil, 20)
		expect(suteta).toEqual({ shiki })
		-- ShiraseMachiMax 秒を大きく超えても、次の台詞の前に 1 枚で出る
		local now = 20 + P.ShiraseMachiMax * 10
		expect(ObiJun.warikomuOf(jotai, now, true, nil, true)).toBe(true)
		local dasu, kigire = ObiJun.toridasu(jotai, now)
		expect(#dasu).toBe(P.ShiraseMachiKazu + 3)
		expect(#kigire).toBe(0)
		expect(jotai.suteta).toBe(1)
		expect(jotai.kigire).toBe(0)
		expect(#jotai.machi).toBe(0)
	end
)

test(
	"狭い配置で予兆つきの知らせが出ている間は、残す目標の枠を引っ込める（#302）: 出る帯は 1 本",
	function()
		-- 見せている途中でも引っ込める（今までは、見せ始めたら秒数まで隠さなかったので 2 本並んだ）
		expect(ObiJun.nokoshiOf(true, 1, false, 0, true)).toBe(false)
		expect(ObiJun.nokoshiOf(false, 1, false, 0, true)).toBe(false)
		expect(ObiJun.nokoshiOf(false, 0, false, 0, true)).toBe(false)
		-- 予兆つきの知らせが消えたら、今までの決まりで戻す（ほかの知らせ・台詞・待ちが無ければ見せる）
		expect(ObiJun.nokoshiOf(false, 0, false, 0, false)).toBe(true)
		expect(ObiJun.nokoshiOf(false, 1, false, 0, false)).toBe(false)
		-- 広い配置（PC・タブレット）は今までどおり: 見せている枠は、予兆つきの知らせが出ても隠さない（2 本並ぶ）
		expect(ObiJun.nokoshiOf(true, 1, false, 0, false)).toBe(true)
		expect(ObiJun.nokoshiOf(true, 1, false, 0)).toBe(true)
	end
)

-- 並びの札 1 枚（#316 の確かめ用。kieru は消える時刻、kakushi は予兆つきの知らせのために隠している間の記録）
type Fuda = { na: string, kiken: boolean, kieru: number?, kakushi: ObiJun.Kakushi?, kieta: boolean }

local function fudaOf(na: string, kiken: boolean, kieru: number?): Fuda
	return { na = na, kiken = kiken, kieru = kieru, kakushi = nil, kieta = false }
end

-- 並びを時刻 now で決め直す（HikeiNoticeController の naibu.kikenKimeru と同じ手順）。消える時刻を過ぎた札は消し
-- （隠している札は時刻が進んでも消えない）、予兆つきの札が残っている間は急がない札を隠し、消えたら残りの秒で戻す
local function kimeru(narabi: { Fuda }, semai: boolean, now: number)
	for _, fuda in narabi do
		local kieru = fuda.kieru
		if not fuda.kakushi and kieru and now >= kieru then
			fuda.kieta = true
		end
	end
	local kikenAru = false
	for _, fuda in narabi do
		kikenAru = kikenAru or (fuda.kiken and not fuda.kieta)
	end
	for _, fuda in narabi do
		if fuda.kieta then
			continue
		end
		local kakusu = ObiJun.kikenKakusuOf(semai, kikenAru, fuda.kiken)
		local kakushi = fuda.kakushi
		if kakusu and not kakushi then
			fuda.kakushi = ObiJun.kakushiOf(fuda.kieru, now)
			fuda.kieru = nil
		elseif not kakusu and kakushi then
			local nokori = kakushi.nokori
			fuda.kakushi = nil
			fuda.kieru = if nokori then now + nokori else nil
		end
	end
end

-- 見えている札の名前（並びの順）
local function mieruOf(narabi: { Fuda }): string
	local na: { string } = {}
	for _, fuda in narabi do
		if not fuda.kieta and not fuda.kakushi then
			table.insert(na, fuda.na)
		end
	end
	return table.concat(na, ",")
end

test(
	"予兆つきの知らせのために隠すのは、狭い配置の急がない知らせだけ（#316）",
	function()
		expect(ObiJun.kikenKakusuOf(true, true, false)).toBe(true)
		-- 予兆つきの知らせが出ていなければ隠さない
		expect(ObiJun.kikenKakusuOf(true, false, false)).toBe(false)
		-- 予兆つきどうしは今までの決まりのまま（隠さない）
		expect(ObiJun.kikenKakusuOf(true, true, true)).toBe(false)
		-- 広い配置（PC・タブレット）は今までどおり
		expect(ObiJun.kikenKakusuOf(false, true, false)).toBe(false)
		-- 残して出す目標の枠（#302）も同じ決まり: 狭い配置では見せている途中でも隠し、広い配置は隠さない
		expect(ObiJun.nokoshiOf(true, 1, false, 0, ObiJun.kikenKakusuOf(true, true, false))).toBe(false)
		expect(ObiJun.nokoshiOf(true, 1, false, 0, ObiJun.kikenKakusuOf(false, true, false))).toBe(true)
	end
)

test(
	"狭い配置で、急がない知らせが出ている間に予兆つきが来ると帯は 1 本になり、予兆つきが消えた後に残りの秒で戻る（#316）",
	function()
		-- 退避の札（4 秒）が 0 秒に出て、1.5 秒に罠の知らせ（予兆つき。4 秒）が来る
		local taihi = fudaOf("Taihi", false, 4)
		local narabi = { taihi }
		kimeru(narabi, true, 0)
		expect(mieruOf(narabi)).toBe("Taihi")
		table.insert(narabi, 1, fudaOf("Wana", true, 5.5))
		kimeru(narabi, true, 1.5)
		-- 帯は罠の 1 本。退避の札は切らずに隠し、残りの 2.5 秒を覚える
		expect(mieruOf(narabi)).toBe("Wana")
		expect(taihi.kieta).toBe(false)
		expect((taihi.kakushi :: ObiJun.Kakushi).nokori).toBe(2.5)
		-- 退避の札の元の消える時刻（4 秒）を過ぎても、隠している間は消えない（当たりの後も、罠の知らせが消えるまで隠す）
		kimeru(narabi, true, 4.5)
		expect(mieruOf(narabi)).toBe("Wana")
		expect(taihi.kieta).toBe(false)
		-- 罠の知らせが消えたら、退避の札を残りの 2.5 秒で戻す（帯は 1 本のまま）
		kimeru(narabi, true, 5.5)
		expect(mieruOf(narabi)).toBe("Taihi")
		expect(taihi.kieru).toBe(8)
		kimeru(narabi, true, 7.9)
		expect(mieruOf(narabi)).toBe("Taihi")
		kimeru(narabi, true, 8)
		expect(mieruOf(narabi)).toBe("")
	end
)

test(
	"隠している間に消す予約を取り直したら、戻した時はその秒だけ見せる（まとめた撃破の札。#316）",
	function()
		local fuda = fudaOf("Uchitori", false, 4)
		local narabi = { fudaOf("Wana", true, 5), fuda }
		kimeru(narabi, true, 1)
		expect(mieruOf(narabi)).toBe("Wana")
		-- 隠している間に次の撃破をまとめた（4 秒で数え直す）
		ObiJun.kakushiNaosu(fuda.kakushi :: ObiJun.Kakushi, 4)
		kimeru(narabi, true, 5)
		expect(mieruOf(narabi)).toBe("Uchitori")
		expect(fuda.kieru).toBe(9)
		-- 消す予約の無い枠は、戻しても予約を作らない
		expect(ObiJun.kakushiOf(nil, 3).nokori).toBe(nil)
	end
)

test("広い配置と、予兆つきどうしは今までどおり（#316）", function()
	-- 広い配置（PC・タブレット）: 隠さずに並べる。退避の札は元の時刻で消える
	local taihi = fudaOf("Taihi", false, 4)
	local narabi = { fudaOf("Wana", true, 5.5), taihi }
	kimeru(narabi, false, 1.5)
	expect(mieruOf(narabi)).toBe("Wana,Taihi")
	kimeru(narabi, false, 4)
	expect(mieruOf(narabi)).toBe("Wana")
	-- 予兆つきどうし: 狭い配置でも隠さない（今までの決まりのまま）
	local futatsu = { fudaOf("Wana2", true, 6), fudaOf("Wana1", true, 5) }
	kimeru(futatsu, true, 2)
	expect(mieruOf(futatsu)).toBe("Wana2,Wana1")
end)

test(
	"窮地の危機の札は、続く段の台詞に押し出されて待ちすぎ（Kigire）にならない。不覚の台詞 3 本の後・目標の指示の後、次の段の台本の行より前に出る（#372。危機の札は「1 件だけ」に数えない）",
	function()
		type Gyo = { speaker: string, id: string }
		-- 伊賀3 の奥曲輪の最後の拠点を取った時（2026-12-06 の Studio）: カルマの不覚の台詞・6 段の目標の指示・6 段の台本の行が
		-- 同時に届き、アトザ・アウンの不覚の台詞が 3 秒ずつ後に届く。窮地の札（Kiki）はアウンの台詞の間に届く。
		-- SerifuController と同じ手順で帯に出た順を並べる（次の台詞の前にゆずるかを決める。目標の指示の行はその番で知らせに出し、
		-- 出ている知らせを台詞が待つので、次の台詞の前は「1 件」を使った後 = sumi になる）
		local jotai = ObiJun.new()
		local queue = Serifu.newBattleQueue() :: Serifu.BattleQueue<Gyo>
		local generation = (TaihiSerifu.ireru(queue, { speaker = "Karma", id = "KyuchiFukakuItoKarma" })) :: number
		TaihiSerifu.ireru(queue, { speaker = "Hayate", id = "DankaiIga3Ninomaru" })
		TaihiSerifu.ireru(queue, { speaker = "KariYui", id = "Iga3Ninomaru2" })
		TaihiSerifu.ireru(queue, { speaker = "Atoza", id = "KyuchiFukakuItoAtoza" })
		TaihiSerifu.ireru(queue, { speaker = "Aun", id = "KyuchiFukakuItoAun" })
		expect(Mokuhyo.isMokuhyo("DankaiIga3Ninomaru")).toBe(true)
		local kyuchiAt = 7.5
		local kyuchi: number? = nil
		local deta: { string } = {}
		local now = 0
		local mokuhyoAto = false
		while #queue.items > 0 do
			if not kyuchi and now >= kyuchiAt then
				kyuchi = (ObiJun.ireru(jotai, "Kiki", nil, kyuchiAt))
			end
			local sumi = mokuhyoAto
			mokuhyoAto = false
			for _ = 1, 4 do
				local saki = queue.items[1]
				if not saki or Mokuhyo.isMokuhyo(saki.id) then
					break
				end
				local yusen, uchitori = TaihiSerifu.warikomasenai(saki.id), TaihiSerifu.fudaDake(saki.id)
				if #jotai.machi == 0 or not ObiJun.warikomuOf(jotai, now, yusen, nil, sumi, uchitori) then
					break
				end
				local fuda = ObiJun.uchitoriKazuOf(jotai) > 0
				local dasu, kigire = ObiJun.toridasu(jotai, now)
				for _ in kigire do
					table.insert(deta, "Kigire")
				end
				for _ in dasu do
					table.insert(deta, "Kyuchi")
					now += 5
				end
				sumi = sumi or not fuda
			end
			local line = Serifu.nextOf(queue, generation) :: Gyo
			table.insert(deta, line.id)
			if Mokuhyo.isMokuhyo(line.id) then
				-- 目標の指示は知らせとして出し、次の台詞はそれが消えるのを待つ（「1 件」を使った）
				now += 5
				mokuhyoAto = true
			else
				now += if Serifu.isSakidashi(line.id) then Kyuchi.serifuByoOf() else Config.Serifu.BattleTime
			end
		end
		local dasu, kigire = ObiJun.toridasu(jotai, now)
		for _ in kigire do
			table.insert(deta, "Kigire")
		end
		for _ in dasu do
			table.insert(deta, "Kyuchi")
		end
		expect(deta).toEqual({
			"KyuchiFukakuItoKarma",
			"KyuchiFukakuItoAtoza",
			"KyuchiFukakuItoAun",
			"DankaiIga3Ninomaru",
			"Kyuchi",
			"Iga3Ninomaru2",
		})
		expect(jotai.kigire).toBe(0)
		-- ゆずった後（sumi）は、危機の札のほかは今までどおり先に出さない（長く待った軍団の知らせ・目標の指示）
		local hoka = ObiJun.new()
		ObiJun.ireru(hoka, "Gundan", nil, 0)
		expect(ObiJun.warikomuOf(hoka, P.ShiraseWarikomiByo + 1, false, nil, false)).toBe(true)
		expect(ObiJun.warikomuOf(hoka, P.ShiraseWarikomiByo + 1, false, nil, true)).toBe(false)
		local mokuhyo = ObiJun.new()
		ObiJun.ireru(mokuhyo, "Mokuhyo", nil, 0)
		expect(ObiJun.warikomuOf(mokuhyo, 1, false, nil, true)).toBe(false)
		-- 危機の札は sumi でも出す。次の台詞が一時退避・最終離脱（yusen）か、討ち取り・「先に出す」台詞（uchitori）なら出さない
		local kiki = ObiJun.new()
		ObiJun.ireru(kiki, "Kiki", nil, 0)
		expect(ObiJun.warikomuOf(kiki, 1, false, nil, true)).toBe(true)
		expect(ObiJun.warikomuOf(kiki, 1, true, nil, true)).toBe(false)
		expect(ObiJun.warikomuOf(kiki, 1, false, nil, true, true)).toBe(false)
		expect(ObiJun.warikomuOf(kiki, 1, false, nil, false, true)).toBe(false)
	end
)

test(
	"強敵が現れた知らせ（Kyoteki）は、捨てず・待ちすぎにせず、撃破の札より先に出し、台詞の間にも割り込む（本人 2026-12-07「強敵の知らせは優先して表示してほしい」）",
	function()
		expect(ObiJun.sutenaiOf("Kyoteki")).toBe(true)
		expect(ObiJun.gundanShuruiOf(false, false, false, true)).toBe("Kyoteki")
		-- 強敵の知らせの種類は、危機・撃破の分け方より先に見る
		expect(ObiJun.gundanShuruiOf(true, true, true, true)).toBe("Kyoteki")
		local jotai = ObiJun.new()
		local uchitori = ObiJun.ireru(jotai, "Uchitori", nil, 0)
		local kyoteki = ObiJun.ireru(jotai, "Kyoteki", nil, 0)
		-- 待ちすぎ（ShiraseMachiMax を超えた）でも捨てずに、撃破の札より先に出す
		local dasu, kigire = ObiJun.toridasu(jotai, P.ShiraseMachiMax + 10)
		expect(dasu).toEqual({ kyoteki })
		expect(#kigire).toBe(0)
		expect(ObiJun.toridasu(jotai, P.ShiraseMachiMax + 10)).toEqual({ uchitori })
		-- 上限まで詰まっても捨てない
		local ippai = ObiJun.new()
		local tsuyoi = ObiJun.ireru(ippai, "Kyoteki", nil, 0)
		for i = 1, P.ShiraseMachiKazu + 3 do
			local _, suteta = ObiJun.ireru(ippai, "Gundan", nil, i)
			expect(table.find(suteta, tsuyoi)).toBe(nil)
		end
		-- 次の台詞が一時退避・最終離脱・討ち取りでも、この台詞の間にもうゆずっていても、先に出す
		local wari = ObiJun.new()
		ObiJun.ireru(wari, "Kyoteki", nil, 100)
		expect(ObiJun.warikomuOf(wari, 100, true, nil, true, true)).toBe(true)
		expect(ObiJun.warikomuOf(wari, 100, false)).toBe(true)
	end
)
