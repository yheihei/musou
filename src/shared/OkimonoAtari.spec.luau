--!strict
local Config = require("./Config")
local OkimonoAtari = require("./OkimonoAtari")
local Stages = require("./Stages")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

type Hako = OkimonoAtari.Hako

local SETTEI = Config.OkimonoAtari.Saku

local function chikai(a: number, b: number): boolean
	return math.abs(a - b) < 1e-6
end

-- Y 軸の周りに kaku（ラジアン）回した箱（Roblox の CFrame.Angles(0, kaku, 0) と同じ軸）
local function hako(cx: number, cy: number, cz: number, sx: number, sy: number, sz: number, kaku: number?): Hako
	local c, s = math.cos(kaku or 0), math.sin(kaku or 0)
	return {
		c = { x = cx, y = cy, z = cz },
		x = { x = c, y = 0, z = -s },
		y = { x = 0, y = 1, z = 0 },
		z = { x = s, y = 0, z = c },
		h = { x = sx / 2, y = sy / 2, z = sz / 2 },
	}
end

-- 柵の部品（tools/place/iga1_kari.luau の低い柵。厚さ 0.8・高さ 3 で、部品の Z が長さ。東西に延びる部品は -90 度、南北は 180 度）
local function saku(name: string, cx: number, cz: number, nagasa: number, jiku: "X" | "Z"): OkimonoAtari.Saku
	return { name = name, hako = hako(cx, 1.5, cz, 0.8, 3, nagasa, if jiku == "X" then -math.pi / 2 else math.pi) }
end

-- 拠点（中心 0, 0、80 × 80）と、縁から 1 外の柵。南だけ真ん中に幅 20 の門がある
local KYOTEN: { OkimonoAtari.Kyoten } = { { id = "K", x = 0, z = 0, hx = 40, hz = 40 } }
local function kakomi(): { OkimonoAtari.Saku }
	return {
		saku("Kita", 0, -41, 82, "X"),
		saku("Higashi", 41, 0, 82, "Z"),
		saku("Minami1", -25.5, 41, 31, "X"),
		saku("Minami2", 25.5, 41, 31, "X"),
		saku("Nishi", -41, 0, 82, "Z"),
	}
end

-- 道の障壁の通れる範囲の代わり。拠点の縁から 2 広げた四角と、足した四角（minX, maxX, minZ, maxZ）
local function nakaOf(tashi: { { number } }): (x: number, z: number) -> boolean
	return function(x: number, z: number): boolean
		if math.abs(x) <= 42 and math.abs(z) <= 42 then
			return true
		end
		for _, s in tashi do
			if x >= s[1] and x <= s[2] and z >= s[3] and z <= s[4] then
				return true
			end
		end
		return false
	end
end

local function kekkaOf(kekka: OkimonoAtari.Kekka, name: string): OkimonoAtari.SakuKekka
	for _, item in kekka.saku do
		if item.name == name then
			return item
		end
	end
	error(`柵 {name} が無い`)
end

-- 当たりの箱の、長さの向きの範囲（小さい順）
local function hanniOf(item: OkimonoAtari.SakuKekka): { { number } }
	local list = {}
	for _, box in item.atari do
		local _, naga, han = OkimonoAtari.nagateOf(box)
		table.insert(list, { math.round((naga - han) * 100) / 100, math.round((naga + han) * 100) / 100 })
	end
	table.sort(list, function(a, b)
		return a[1] < b[1]
	end)
	return list
end

test(
	"当たりは、どの区画にも置く。置かない区画（Hazusu）に書いた区画だけ置かない（#223。表に名前を書かない新しい区画にも置く）",
	function()
		local hazusu = Config.OkimonoAtari.Hazusu
		-- 伊賀1は前と同じに置く
		expect(OkimonoAtari.okuKa("Iga1", hazusu)).toBe(true)
		-- 表に名前の無い新しい区画にも置く（前は、置く区画を書いた表に名前のある区画だけだった）
		expect(table.find(hazusu, "MadaNaiKukaku")).toBe(nil)
		expect(OkimonoAtari.okuKa("MadaNaiKukaku", hazusu)).toBe(true)
		-- 置かない区画に書いた区画には置かず、書いていない区画には置く
		expect(OkimonoAtari.okuKa("MadaNaiKukaku", { "MadaNaiKukaku" })).toBe(false)
		expect(OkimonoAtari.okuKa("Iga1", { "MadaNaiKukaku" })).toBe(true)
		expect(OkimonoAtari.okuKa("Iga1", { "MadaNaiKukaku", "Iga1" })).toBe(false)
		-- 置かない区画は、ステージの定義表にある区画だけで、同じ名前を 2 回書かない（書き間違いと、消した区画の残りを見つける）
		local aru: { [string]: boolean } = {}
		for _, stage in Stages.definitions do
			aru[stage.kukaku] = true
		end
		local mita: { [string]: boolean } = {}
		for _, kukaku in hazusu do
			if not aru[kukaku] then
				error(`置かない区画 {kukaku} を使うステージが無い`)
			end
			if mita[kukaku] then
				error(`置かない区画 {kukaku} を 2 回書いている`)
			end
			mita[kukaku] = true
		end
		-- 今は、どのステージの区画にも置く（置かない区画に書いたら、理由を Config.luau に書いて、ここを合わせる）
		for id, stage in Stages.definitions do
			if not OkimonoAtari.okuKa(stage.kukaku, hazusu) then
				error(`ステージ {id} の区画 {stage.kukaku} に置かない`)
			end
		end
	end
)

test(
	"蔵の胴は、腰板と白壁をまとめた 1 つの箱になり、向きを変えても同じ大きさ（軒や屋根まで広げない）",
	function()
		for _, kaku in { 0, math.pi, math.pi / 6 } do
			local koshi = hako(100, 1.1, 50, 12.5, 3.4, 14.5, kaku)
			local d = hako(100, 6.4, 50, 12, 7.2, 14, kaku)
			local matome = OkimonoAtari.matome({ d, koshi }) :: Hako
			expect(chikai(matome.h.x, 6.25)).toBe(true)
			expect(chikai(matome.h.z, 7.25)).toBe(true)
			-- 下は腰板の下の端 -0.6、上は白壁の上の端 10
			expect(chikai(matome.c.y - matome.h.y, -0.6)).toBe(true)
			expect(chikai(matome.c.y + matome.h.y, 10)).toBe(true)
			expect(chikai(matome.c.x, 100)).toBe(true)
			expect(chikai(matome.c.z, 50)).toBe(true)
			expect(matome.x).toEqual(d.x)
		end
		expect(OkimonoAtari.matome({})).toBe(nil)
	end
)

test("ずれた箱をまとめると、最初の箱の向きで両方を囲む", function()
	local kaku = math.pi / 2
	-- 90 度回した箱の X の向きはワールドの -Z
	local a = hako(0, 1, 0, 4, 2, 2, kaku)
	local b = hako(0, 1, -6, 4, 2, 2, kaku)
	local matome = OkimonoAtari.matome({ a, b }) :: Hako
	expect(chikai(matome.h.x, 5)).toBe(true)
	expect(chikai(matome.h.z, 1)).toBe(true)
	expect(chikai(matome.c.z, -3)).toBe(true)
	expect(chikai(matome.c.x, 0)).toBe(true)
end)

test("立っている箱と、長い向き", function()
	expect(OkimonoAtari.tatteiru(hako(0, 0, 0, 1, 3, 10), Config.OkimonoAtari.KatamukiMax)).toBe(true)
	local nekaseta: Hako = {
		c = { x = 0, y = 0, z = 0 },
		x = { x = 1, y = 0, z = 0 },
		y = { x = 0, y = 0, z = 1 },
		z = { x = 0, y = -1, z = 0 },
		h = { x = 1, y = 1, z = 1 },
	}
	expect(OkimonoAtari.tatteiru(nekaseta, Config.OkimonoAtari.KatamukiMax)).toBe(false)

	local jiku, naga, han, yoko, atsusa = OkimonoAtari.nagateOf(saku("a", 5, 41, 30, "X").hako)
	expect(jiku).toBe("X")
	expect({ chikai(naga, 5), chikai(han, 15), chikai(yoko, 41), chikai(atsusa, 0.4) }).toEqual({
		true,
		true,
		true,
		true,
	})
	jiku, naga, han, yoko = OkimonoAtari.nagateOf(saku("b", 41, -7, 20, "Z").hako)
	expect(jiku).toBe("Z")
	expect({ chikai(naga, -7), chikai(han, 10), chikai(yoko, 41) }).toEqual({ true, true, true })
	-- 斜めの部品は、ワールドの軸に沿わない
	expect((OkimonoAtari.nagateOf(hako(0, 0, 0, 0.8, 3, 20, math.pi / 4)))).toBe(nil)
end)

test(
	"箱を長さの向きで切ると、高さと向きはそのままで、厚みは下限より薄くならない",
	function()
		local moto = saku("a", 0, 41, 82, "X").hako
		local kitta = OkimonoAtari.kiru(moto, "X", 10, 30, 1, 3)
		expect(chikai(kitta.c.x, 20)).toBe(true)
		expect(chikai(kitta.c.z, 41)).toBe(true)
		expect(chikai(kitta.h.z, 10)).toBe(true)
		expect(chikai(kitta.h.x, 0.5)).toBe(true)
		expect(kitta.h.y).toBe(moto.h.y)
		expect(kitta.z).toEqual(moto.z)
		-- 下限が今の厚みより小さければ、厚みは変えない
		expect(chikai(OkimonoAtari.kiru(moto, "X", 10, 30, 0.5, 3).h.x, 0.4)).toBe(true)
		-- 高さの下限を上げると、下の端（床）はそのままで上へ伸びる
		local takai = OkimonoAtari.kiru(moto, "X", 10, 30, 1, 8)
		expect(chikai(takai.c.y - takai.h.y, 0)).toBe(true)
		expect(chikai(takai.c.y + takai.h.y, 8)).toBe(true)
	end
)

test("点から箱の足もとまでの水平の距離", function()
	local box = hako(10, 5, 20, 12.5, 10.6, 14.5, math.pi)
	expect(OkimonoAtari.suiheiKyori(box, 10, 20)).toBe(0)
	expect(OkimonoAtari.suiheiKyori(box, 16, 27)).toBe(0)
	expect(chikai(OkimonoAtari.suiheiKyori(box, 18.25, 20), 2)).toBe(true)
	expect(chikai(OkimonoAtari.suiheiKyori(box, 10, 10.75), 2)).toBe(true)
	expect(chikai(OkimonoAtari.suiheiKyori(box, 19.25, 30.25), math.sqrt(18))).toBe(true)
end)

test(
	"門のある口（道の障壁の口は幅 40、柵の門は幅 20）は、門の脇の柵も当たりにする",
	function()
		-- 南へ出る幅 40 の道
		local kekka = OkimonoAtari.sakuKukan(kakomi(), KYOTEN, nakaOf({ { -20, 20, 0, 200 } }), SETTEI)
		for _, item in kekka.saku do
			expect(item.kyoten).toBe("K")
			expect(#item.atari).toBe(1)
			expect(item.nuke).toEqual({})
		end
		expect(hanniOf(kekkaOf(kekka, "Minami1"))).toEqual({ { -41, -10 } })
		expect(hanniOf(kekkaOf(kekka, "Minami2"))).toEqual({ { 10, 41 } })
		expect(#kekka.kuchi).toBe(1)
		expect(kekka.kuchi[1].nuke).toBe(false)
		expect(chikai(kekka.kuchi[1].haba, 40)).toBe(true)
		expect(chikai(kekka.kuchi[1].aki, 20)).toBe(true)
		-- 当たりの厚みは下限（見える柵は 0.8）
		local _, _, _, _, atsusa = OkimonoAtari.nagateOf(kekkaOf(kekka, "Kita").atari[1])
		expect(chikai(atsusa * 2, SETTEI.AtsusaMin)).toBe(true)
	end
)

test(
	"柵に切れ目の無い口（退避地点への通路）は当たりにせず、その両側だけを当たりにする",
	function()
		-- 南の門の道と、北の柵を横切る幅 24 の通路
		local kekka =
			OkimonoAtari.sakuKukan(kakomi(), KYOTEN, nakaOf({ { -20, 20, 0, 200 }, { -12, 12, -200, 0 } }), SETTEI)
		local kita = kekkaOf(kekka, "Kita")
		expect(hanniOf(kita)).toEqual({ { -41, -12 }, { 12, 41 } })
		expect(#kita.nuke).toBe(1)
		expect(chikai(kita.nuke[1].a, -12)).toBe(true)
		expect(chikai(kita.nuke[1].b, 12)).toBe(true)
		-- ほかの柵は変わらない
		for _, name in { "Higashi", "Minami1", "Minami2", "Nishi" } do
			expect(#kekkaOf(kekka, name).atari).toBe(1)
			expect(kekkaOf(kekka, name).nuke).toEqual({})
		end
		local nuke = 0
		for _, kuchi in kekka.kuchi do
			if kuchi.nuke then
				nuke += 1
				expect(chikai(kuchi.haba, 24)).toBe(true)
				expect(kuchi.aki).toBe(0)
				expect(chikai(kuchi.kara.z, -41)).toBe(true)
			end
		end
		expect(#kekka.kuchi).toBe(2)
		expect(nuke).toBe(1)
	end
)

test(
	"角をまたぐ口は 1 つに数え、片方の辺に門があれば、もう片方の辺の柵も当たりにする",
	function()
		-- 北の柵は東の端に幅 14 の門（x 27〜41）。道は北東の角を斜めに出る（北の辺の x 15〜と、東の辺の z 〜-15）
		local list = {
			saku("Kita", -7, -41, 68, "X"),
			saku("Higashi", 41, 0, 82, "Z"),
			saku("Minami", 0, 41, 82, "X"),
			saku("Nishi", -41, 0, 82, "Z"),
		}
		local kekka = OkimonoAtari.sakuKukan(list, KYOTEN, nakaOf({ { 15, 200, -200, -15 } }), SETTEI)
		for _, item in kekka.saku do
			expect(#item.atari).toBe(1)
			expect(item.nuke).toEqual({})
		end
		expect(#kekka.kuchi).toBe(1)
		expect(kekka.kuchi[1].nuke).toBe(false)
		expect(chikai(kekka.kuchi[1].aki, 14)).toBe(true)
		-- 北の辺の 26 と東の辺の 26
		expect(chikai(kekka.kuchi[1].haba, 52)).toBe(true)

		-- 門が無ければ、角の両側とも当たりにしない
		list[1] = saku("Kita", 0, -41, 82, "X")
		kekka = OkimonoAtari.sakuKukan(list, KYOTEN, nakaOf({ { 15, 200, -200, -15 } }), SETTEI)
		expect(hanniOf(kekkaOf(kekka, "Kita"))).toEqual({ { -41, 15 } })
		expect(hanniOf(kekkaOf(kekka, "Higashi"))).toEqual({ { -15, 41 } })
		expect(kekka.kuchi[1].nuke).toBe(true)
	end
)

test(
	"道の障壁が無い（どこでも通れる）ときは、門があれば全部の柵を当たりにし、門が 1 つも無ければ当たりにしない",
	function()
		local doko = function(): boolean
			return true
		end
		local kekka = OkimonoAtari.sakuKukan(kakomi(), KYOTEN, doko, SETTEI)
		for _, item in kekka.saku do
			expect(#item.atari).toBe(1)
			expect(item.nuke).toEqual({})
		end
		expect(#kekka.kuchi).toBe(1)
		expect(chikai(kekka.kuchi[1].haba, 82 * 4)).toBe(true)
		expect(chikai(kekka.kuchi[1].aki, 20)).toBe(true)

		local tojita = {
			saku("Kita", 0, -41, 82, "X"),
			saku("Higashi", 41, 0, 82, "Z"),
			saku("Minami", 0, 41, 82, "X"),
			saku("Nishi", -41, 0, 82, "Z"),
		}
		kekka = OkimonoAtari.sakuKukan(tojita, KYOTEN, doko, SETTEI)
		for _, item in kekka.saku do
			expect(item.atari).toEqual({})
		end
		expect(kekka.kuchi[1].nuke).toBe(true)
	end
)

test("通れる範囲が柵を横切らなければ、口は無く、全部の柵を当たりにする", function()
	local kekka = OkimonoAtari.sakuKukan(kakomi(), KYOTEN, nakaOf({}), SETTEI)
	expect(kekka.kuchi).toEqual({})
	for _, item in kekka.saku do
		expect(#item.atari).toBe(1)
	end
end)

test(
	"どの拠点の柵の線にも乗らない部品（遠い・斜め）は、部品をそのまま当たりにする",
	function()
		local list = kakomi()
		local tooi = saku("Tooi", 200, 200, 30, "X")
		local naname: OkimonoAtari.Saku = { name = "Naname", hako = hako(0, 1.5, 0, 0.8, 3, 20, math.pi / 4) }
		table.insert(list, tooi)
		table.insert(list, naname)
		local kekka = OkimonoAtari.sakuKukan(list, KYOTEN, nakaOf({ { -20, 20, 0, 200 } }), SETTEI)
		expect(kekkaOf(kekka, "Tooi").kyoten).toBe(nil)
		expect(kekkaOf(kekka, "Tooi").atari).toEqual({ tooi.hako })
		expect(kekkaOf(kekka, "Naname").jiku).toBe(nil)
		expect(kekkaOf(kekka, "Naname").atari).toEqual({ naname.hako })
		expect(kekkaOf(kekka, "Kita").kyoten).toBe("K")
	end
)

test("当たりにする部分が短すぎれば置かない", function()
	-- 北の柵を横切る通路が、柵の東の端の 0.5 手前まで届く
	local kekka = OkimonoAtari.sakuKukan(kakomi(), KYOTEN, nakaOf({ { 10, 40.5, -200, 0 } }), SETTEI)
	expect(hanniOf(kekkaOf(kekka, "Kita"))).toEqual({ { -41, 10 } })
end)

-- 見える箱の、長さの向き jiku の範囲（小さい順に丸めたもの）
local function mieruHanni(kitta: OkimonoAtari.Kitta): { { number } }
	local list = {}
	for _, box in kitta.mieru do
		local naga = if kitta.jiku == "X" then box.c.x else box.c.z
		local han = math.max(box.h.x, box.h.z)
		table.insert(list, { math.round((naga - han) * 100) / 100, math.round((naga + han) * 100) / 100 })
	end
	return list
end

local function kittaOf(list: { OkimonoAtari.Kitta }, name: string): OkimonoAtari.Kitta
	for _, item in list do
		if item.name == name then
			return item
		end
	end
	error(`切った柵 {name} が無い`)
end

test("見える柵を切るのが既定（#129 の PM判断 2026-11-20 11:45）", function()
	expect(SETTEI.Kiru).toBe(true)
end)

test(
	"柵に切れ目の無い口のある柵は、見える柵も同じ区間で切り、厚み・高さ・向きは元の部品のまま",
	function()
		local buhin = kakomi()
		local kekka =
			OkimonoAtari.sakuKukan(buhin, KYOTEN, nakaOf({ { -20, 20, 0, 200 }, { -12, 12, -200, 0 } }), SETTEI)
		local kitta = OkimonoAtari.kittaSaku(buhin, kekka)
		-- 切るのは口のある北の柵だけ。門のある南と、口の無い東西は元の部品をそのまま見せる
		expect(#kitta).toBe(1)
		local kita = kitta[1]
		expect(kita.name).toBe("Kita")
		expect(buhin[kita.index].name).toBe("Kita")
		expect(kita.jiku).toBe("X")
		expect(kita.kukan).toEqual({ { a = -41, b = -12 }, { a = 12, b = 41 } })
		-- 見える区間は、当たりの区間と同じ
		expect(mieruHanni(kita)).toEqual(hanniOf(kekkaOf(kekka, "Kita")))
		expect(kekkaOf(kekka, "Kita").nokori).toEqual(kita.kukan)
		local moto = buhin[kita.index].hako
		for index, box in kita.mieru do
			-- 元の厚み 0.8（当たりは 1）・高さ 3・下の端は床、柵の線の上、向きは元の部品と同じ
			expect(chikai(box.h.x, 0.4)).toBe(true)
			expect(chikai(box.c.y - box.h.y, 0)).toBe(true)
			expect(chikai(box.c.y + box.h.y, 3)).toBe(true)
			expect(chikai(box.c.z, -41)).toBe(true)
			expect({ box.x, box.y, box.z }).toEqual({ moto.x, moto.y, moto.z })
			-- 見える箱は、同じ番号の当たりの箱の中に収まる（見える柵はすり抜けない）
			local atari = kekkaOf(kekka, "Kita").atari[index]
			expect(chikai(atari.c.x, box.c.x) and chikai(atari.h.z, box.h.z)).toBe(true)
			expect(atari.h.x >= box.h.x and atari.h.y >= box.h.y).toBe(true)
		end
		-- 口の中（幅 24）に見える柵は無い
		for _, box in kita.mieru do
			expect(OkimonoAtari.suiheiKyori(box, 0, -41) >= 12 - 1e-6).toBe(true)
		end
	end
)

test("門のある口だけなら、見える柵は切らない", function()
	local buhin = kakomi()
	local kekka = OkimonoAtari.sakuKukan(buhin, KYOTEN, nakaOf({ { -20, 20, 0, 200 } }), SETTEI)
	expect(OkimonoAtari.kittaSaku(buhin, kekka)).toEqual({})
	-- 口が無いときも切らない
	kekka = OkimonoAtari.sakuKukan(buhin, KYOTEN, nakaOf({}), SETTEI)
	expect(OkimonoAtari.kittaSaku(buhin, kekka)).toEqual({})
end)

test("角をまたぐ口は、両方の辺の柵の端を切って、ひと続きの口にする", function()
	-- 道は北東の角を斜めに出る（北の辺の x 15〜と、東の辺の z 〜-15）。門は無い
	local list = {
		saku("Kita", 0, -41, 82, "X"),
		saku("Higashi", 41, 0, 82, "Z"),
		saku("Minami", 0, 41, 82, "X"),
		saku("Nishi", -41, 0, 82, "Z"),
	}
	local kekka = OkimonoAtari.sakuKukan(list, KYOTEN, nakaOf({ { 15, 200, -200, -15 } }), SETTEI)
	local kitta = OkimonoAtari.kittaSaku(list, kekka)
	expect(#kitta).toBe(2)
	expect(mieruHanni(kittaOf(kitta, "Kita"))).toEqual({ { -41, 15 } })
	expect(mieruHanni(kittaOf(kitta, "Higashi"))).toEqual({ { -15, 41 } })
	expect(kittaOf(kitta, "Higashi").jiku).toBe("Z")
	-- 角 (41, -41) から、どちらの見える柵も 26 離れる（角に柵が残らない）
	for _, item in kitta do
		for _, box in item.mieru do
			expect(chikai(OkimonoAtari.suiheiKyori(box, 41, -41), 26)).toBe(true)
		end
	end
end)

test(
	"残りが短すぎて当たりを置かない所は見える柵も置かず、全部が口の柵は何も見せない",
	function()
		-- 北の柵を横切る通路が、柵の東の端の 0.5 手前まで届く
		local buhin = kakomi()
		local kekka = OkimonoAtari.sakuKukan(buhin, KYOTEN, nakaOf({ { 10, 40.5, -200, 0 } }), SETTEI)
		local kitta = OkimonoAtari.kittaSaku(buhin, kekka)
		expect(#kitta).toBe(1)
		expect(mieruHanni(kitta[1])).toEqual({ { -41, 10 } })

		-- 道の障壁が無く、門が 1 つも無い囲み
		local tojita = {
			saku("Kita", 0, -41, 82, "X"),
			saku("Higashi", 41, 0, 82, "Z"),
			saku("Minami", 0, 41, 82, "X"),
			saku("Nishi", -41, 0, 82, "Z"),
		}
		kekka = OkimonoAtari.sakuKukan(tojita, KYOTEN, function(): boolean
			return true
		end, SETTEI)
		kitta = OkimonoAtari.kittaSaku(tojita, kekka)
		expect(#kitta).toBe(4)
		for _, item in kitta do
			expect(item.kukan).toEqual({})
			expect(item.mieru).toEqual({})
		end
	end
)

test("拠点の柵の線に乗らない部品（遠い・斜め）は切らない", function()
	local list = kakomi()
	table.insert(list, saku("Tooi", 200, 200, 30, "X"))
	table.insert(list, { name = "Naname", hako = hako(0, 1.5, 0, 0.8, 3, 20, math.pi / 4) })
	local kekka = OkimonoAtari.sakuKukan(list, KYOTEN, nakaOf({ { -20, 20, 0, 200 }, { -12, 12, -200, 0 } }), SETTEI)
	local kitta = OkimonoAtari.kittaSaku(list, kekka)
	expect(#kitta).toBe(1)
	expect(kitta[1].name).toBe("Kita")
	expect(kekkaOf(kekka, "Tooi").nokori).toEqual({})
end)
