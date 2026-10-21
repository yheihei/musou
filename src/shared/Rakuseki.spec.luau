--!strict
local Config = require("./Config")
local Haichi = require("./Haichi")
local Hikei = require("./Hikei")
local Rakuseki = require("./Rakuseki")
local Stages = require("./Stages")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- 伊賀1の仮版の落石地点を置く道具（プレースの目印の元）
local IGA1_KARI = "tools/place/iga1_kari.luau"

type Chiten = { id: string, kukan: Rakuseki.Kukan }

local function tsunagariOf(stageId: string): { Rakuseki.Kukan }
	local haichi = Haichi.get(stageId) :: Haichi.Haichi
	local list = {}
	for _, tsunagari in haichi.tsunagari do
		table.insert(list, { kyotenA = tsunagari.kyotenA, kyotenB = tsunagari.kyotenB })
	end
	return list
end

-- 伊賀1の仮版の落石地点を、道具の RAKUSEKI の表から読む（地点 ID と塞ぐ区間の両端）
local function iga1Chiten(): { Chiten }
	local source = testkit.readFile(IGA1_KARI) :: string
	local start = string.find(source, "local RAKUSEKI = {", 1, true) :: number
	local stop = string.find(source, "\n}", start, true) :: number
	local list = {}
	for id, a, b in string.gmatch(string.sub(source, start, stop), '{ id = "([%w_]+)", a = "([%w_]+)", b = "([%w_]+)"') do
		table.insert(list, { id = id, kukan = { kyotenA = a, kyotenB = b } })
	end
	return list
end

-- 試験用ステージの落石地点（目印の位置をコードに持つ）
local function testChiten(): { Chiten }
	local haichi = Haichi.get("Test") :: Haichi.Haichi
	local list = {}
	for _, chiten in (haichi.shikenMejirushi :: Haichi.ShikenMejirushi).rakusekiChiten do
		table.insert(list, { id = chiten.id, kukan = { kyotenA = chiten.kyotenA, kyotenB = chiten.kyotenB } })
	end
	return list
end

-- 区画の落石地点（試験用ステージは構成、伊賀1は道具から）
local function chitenOf(kukaku: string): { Chiten }?
	if kukaku == "Test" then
		return testChiten()
	elseif kukaku == "Iga1" then
		return iga1Chiten()
	end
	return nil
end

local function kukanOf(list: { Chiten }, id: string): Rakuseki.Kukan
	for _, chiten in list do
		if chiten.id == id then
			return chiten.kukan
		end
	end
	error(`落石地点 {id} が無い`)
end

local function iwa(list: { Chiten }, id: string, gun: "Mikatagun" | "Tekigun"): Rakuseki.Iwa
	return { chiten = id, kukan = kukanOf(list, id), gun = gun }
end

local function nokosuOf(kekka: { Rakuseki.Kekka }): { boolean }
	local result = {}
	for index, item in kekka do
		result[index] = item.nokosu
	end
	return result
end

local function riyuOf(kekka: { Rakuseki.Kekka }): { string }
	local result = {}
	for index, item in kekka do
		result[index] = item.riyu or "-"
	end
	return result
end

test(
	"試験用ステージの R1（中央と東の間）は一本道で、R2（本陣と西の間）は中央を通って迂回できる",
	function()
		local tsunagari = tsunagariOf("Test")
		local chiten = testChiten()
		expect(Rakuseki.ukaiDekiru(tsunagari, kukanOf(chiten, "R1"))).toBe(false)
		expect(Rakuseki.ukaiDekiru(tsunagari, kukanOf(chiten, "R2"))).toBe(true)
		-- 区間の向きは問わない
		expect(Rakuseki.ukaiDekiru(tsunagari, { kyotenA = "Higashi", kyotenB = "Chuo" })).toBe(false)
		expect(Rakuseki.ukaiDekiru(tsunagari, { kyotenA = "Nishi", kyotenB = "MikataHonjin" })).toBe(true)
	end
)

test("伊賀1の R1〜R5 はどの区間にも別の道があり、本陣と門前の間は一本道", function()
	local tsunagari = tsunagariOf("Iga1")
	local chiten = iga1Chiten()
	local ids = {}
	for _, item in chiten do
		table.insert(ids, item.id)
		expect(Rakuseki.ukaiDekiru(tsunagari, item.kukan)).toBe(true)
	end
	expect(ids).toEqual({ "R1", "R2", "R3", "R4", "R5" })
	expect(Rakuseki.ukaiDekiru(tsunagari, { kyotenA = "IgaHonjin", kyotenB = "Monzen" })).toBe(false)
end)

test(
	"ほかに通れない区間（同じ軍を塞いで残している岩）も数えて、両端が切れるかを見る",
	function()
		local tsunagari = tsunagariOf("Iga1")
		local chiten = iga1Chiten()
		-- 風魔の本陣へ着く道を R3・R4 で塞いでも、R5 の区間の両端は R5 の区間でしかつながらない
		expect(Rakuseki.ukaiDekiru(tsunagari, kukanOf(chiten, "R4"), { kukanOf(chiten, "R3") })).toBe(true)
		expect(Rakuseki.ukaiDekiru(tsunagari, kukanOf(chiten, "R5"), { kukanOf(chiten, "R3"), kukanOf(chiten, "R4") })).toBe(
			false
		)
		-- 門前から竹林と川辺へ出る道を両方塞ぐと、伊賀の本陣と門前がほかから切れる
		expect(Rakuseki.ukaiDekiru(tsunagari, kukanOf(chiten, "R2"), { kukanOf(chiten, "R1") })).toBe(false)
		-- 試験用ステージの本陣の2本の道を両方塞ぐと、本陣が切れる
		expect(
			Rakuseki.ukaiDekiru(
				tsunagariOf("Test"),
				{ kyotenA = "MikataHonjin", kyotenB = "Nishi" },
				{ { kyotenA = "Chuo", kyotenB = "MikataHonjin" } }
			)
		).toBe(false)
	end
)

test("つながりに無い拠点の区間は迂回できない", function()
	expect(Rakuseki.ukaiDekiru(tsunagariOf("Test"), { kyotenA = "Nishi", kyotenB = "Nai" })).toBe(false)
	expect(Rakuseki.ukaiDekiru({}, { kyotenA = "A", kyotenB = "B" })).toBe(false)
end)

test(
	"比べる設定が切なら、どの岩も残さない（今までどおり効果時間で消える）",
	function()
		local chiten = iga1Chiten()
		local kekka = Rakuseki.kimeru(
			{ iwa(chiten, "R3", "Tekigun"), iwa(chiten, "R1", "Mikatagun") },
			false,
			Rakuseki.taishoOf("Iga1"),
			tsunagariOf("Iga1")
		)
		expect(nokosuOf(kekka)).toEqual({ false, false })
		expect(riyuOf(kekka)).toEqual({ "Settei", "Settei" })
	end
)

test("比べる設定を入れると、残してよい地点の迂回できる岩だけを残す", function()
	local chiten = testChiten()
	local tsunagari = tsunagariOf("Test")
	-- 試験用ステージの R1 は残してよい地点に無い
	local kekka = Rakuseki.kimeru(
		{ iwa(chiten, "R1", "Tekigun"), iwa(chiten, "R2", "Mikatagun") },
		true,
		Rakuseki.taishoOf("Test"),
		tsunagari
	)
	expect(nokosuOf(kekka)).toEqual({ false, true })
	expect(riyuOf(kekka)).toEqual({ "Taishogai", "-" })
	-- 残してよい地点に書いても、一本道なら残さない
	local ippon = Rakuseki.kimeru({ iwa(chiten, "R1", "Tekigun") }, true, { "R1", "R2" }, tsunagari)
	expect(riyuOf(ippon)).toEqual({ "Ipponmichi" })
	-- 区画に書いていない地点は残さない
	expect(Rakuseki.taishoOf("Nai")).toEqual({})
	local nai = Rakuseki.kimeru({ iwa(chiten, "R2", "Mikatagun") }, true, Rakuseki.taishoOf("Nai"), tsunagari)
	expect(riyuOf(nai)).toEqual({ "Taishogai" })
end)

test(
	"同じ軍を塞いで残している岩と合わせて道を断つ岩は、落とした順の後のほうを残さない",
	function()
		local chiten = iga1Chiten()
		local taisho = Rakuseki.taishoOf("Iga1")
		local tsunagari = tsunagariOf("Iga1")
		-- 風魔の本陣へ着く3本を順に塞ぐと、3本目で本陣がほかの風魔の拠点から切れる
		local kekka = Rakuseki.kimeru({
			iwa(chiten, "R3", "Tekigun"),
			iwa(chiten, "R4", "Tekigun"),
			iwa(chiten, "R5", "Tekigun"),
		}, true, taisho, tsunagari)
		expect(nokosuOf(kekka)).toEqual({ true, true, false })
		expect(riyuOf(kekka)).toEqual({ "-", "-", "Bundan" })
		-- 落とした順で決まり、先に残した岩は変わらない
		local junban = Rakuseki.kimeru({
			iwa(chiten, "R5", "Tekigun"),
			iwa(chiten, "R3", "Tekigun"),
			iwa(chiten, "R4", "Tekigun"),
		}, true, taisho, tsunagari)
		expect(riyuOf(junban)).toEqual({ "-", "-", "Bundan" })
		-- 敵軍が門前から竹林と川辺へ出る道を両方塞いでも、伊賀の本陣と門前を閉じ込めない
		local monzen = Rakuseki.kimeru({
			iwa(chiten, "R1", "Mikatagun"),
			iwa(chiten, "R2", "Mikatagun"),
		}, true, taisho, tsunagari)
		expect(riyuOf(monzen)).toEqual({ "-", "Bundan" })
	end
)

test("塞ぐ軍が違う岩は合わせずに数える（両軍が別の地点に落とす）", function()
	local chiten = iga1Chiten()
	local kekka = Rakuseki.kimeru({
		iwa(chiten, "R3", "Tekigun"),
		iwa(chiten, "R4", "Tekigun"),
		iwa(chiten, "R5", "Mikatagun"),
		iwa(chiten, "R1", "Mikatagun"),
		iwa(chiten, "R2", "Tekigun"),
	}, true, Rakuseki.taishoOf("Iga1"), tsunagariOf("Iga1"))
	expect(nokosuOf(kekka)).toEqual({ true, true, true, true, true })
end)

test(
	"決め直した期限は、残す岩は期限なし、残さなくなった岩は落とした時から効果時間、残さないままの岩は今の期限",
	function()
		local duration = Config.Hikei.Duration.Rakuseki
		expect(Rakuseki.kigenOf(110, 100, true, duration)).toBe(math.huge)
		expect(Rakuseki.kigenOf(math.huge, 100, true, duration)).toBe(math.huge)
		expect(Rakuseki.kigenOf(math.huge, 100, false, duration)).toBe(100 + duration)
		-- 窓口で縮めた残りは保つ
		expect(Rakuseki.kigenOf(103, 100, false, duration)).toBe(103)
	end
)

test("既定は残し、残さない岩の効果時間は今までどおり 90 秒", function()
	expect(Config.Rakuseki.Eizoku.Enabled).toBe(true)
	expect(Hikei.durationOf("Rakuseki")).toBe(90)
end)

test(
	"残してよい地点は、出撃できるステージの区画にあり、どのステージのつながりでも迂回できる地点だけ",
	function()
		local kukakuOf: { [string]: { string } } = {}
		for id, stage in Stages.definitions do
			if Haichi.get(id) then
				kukakuOf[stage.kukaku] = kukakuOf[stage.kukaku] or {}
				table.insert(kukakuOf[stage.kukaku], id)
			end
		end
		for kukaku, ids in Config.Rakuseki.Eizoku.Chiten do
			local stageIds = kukakuOf[kukaku]
			if not stageIds then
				error(`区画 {kukaku} に出撃できるステージが無い`)
			end
			local chiten = chitenOf(kukaku)
			if not chiten then
				error(`区画 {kukaku} の落石地点を読めない（検査に足す）`)
			end
			for _, id in ids do
				local kukan = kukanOf(chiten, id)
				for _, stageId in stageIds do
					if not Rakuseki.ukaiDekiru(tsunagariOf(stageId), kukan) then
						error(
							`{stageId} の {id}（{kukan.kyotenA}-{kukan.kyotenB}）は一本道なので残してよい地点に書かない`
						)
					end
				end
			end
		end
		-- 一本道の試験用ステージの R1 は書かない
		expect(table.find(Rakuseki.taishoOf("Test"), "R1")).toBe(nil)
		expect(Rakuseki.taishoOf("Iga1")).toEqual({ "R1", "R2", "R3", "R4", "R5" })
	end
)
