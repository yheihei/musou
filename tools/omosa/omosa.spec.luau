--!strict
-- #317 の測定の道具（tools/omosa の 4 つ。Studio の execute_luau で流す）の検査。コンパイルできることと、道具が読み書きする
-- Attribute の名前・測る人物が、ゲームの側（Omosa.luau・Kusari.luau・2 つのコントローラー・Config）と合っていることを確かめる。
-- Studio で測った値の代わりにはしない
local Config = require("../../src/shared/Config")
local Kata = require("../../src/shared/Kata")
local Kusari = require("../../src/shared/Kusari")
local Omosa = require("../../src/shared/Omosa")
local luau = require("@lune/luau")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local DOGU = { "client_hajime", "server_junbi", "server_dasu", "client_yomu" }
-- KataEnshutsuController が自分で描く種類（ほかの種類は人物ごとの描き手 src/client/KataEgaku が描く）
local JIBUN_DE_EGAKU = { Zangeki = true, Shuriken = true, Shikkoku = true, Genjutsu = true }

local function yomu(path: string): string
	local source = testkit.readFile(path)
	expect(source ~= nil).toBe(true)
	return source :: string
end

local function aru(source: string, text: string): boolean
	return string.find(source, text, 1, true) ~= nil
end

test("道具はどれもコンパイルできる", function()
	for _, name in DOGU do
		local ok, err = pcall(luau.compile, yomu(`tools/omosa/{name}.luau`), { optimizationLevel = 1, debugLevel = 1 })
		if not ok then
			error(`{name}: {tostring(err)}`)
		end
	end
end)

test(
	"測る人物は、人物ごとの描き手の型を持つ人物（伊賀3 の甲賀の敵将 5 人と、通常の型に見た目を足した岩爺 #429・咲耶 #430・狐白 #431）。同じ型の表を写して使う個体は 1 人だけ測る",
	function()
		-- 描き手の型を持つ人物の、型の表 → その表を使うキャラクター ID（同じ人物の別の個体は、同じ表を写して使う）
		local kumi: { [any]: { string } } = {}
		local hyoKazu = 0
		for _, id in Kata.kojinIds() do
			for _, entry in Kata.listOf(false, nil, id) do
				local def = entry.def.Enshutsu
				if def and not JIBUN_DE_EGAKU[def.Kind] then
					local hyo = Kata.kojinOf(id) :: any
					if not kumi[hyo] then
						kumi[hyo] = {}
						hyoKazu += 1
					end
					table.insert(kumi[hyo], id)
					break
				end
			end
		end
		local source = yomu("tools/omosa/server_dasu.luau")
		local list = string.match(source, "local HITO =%s*(%b{})") :: string
		expect(list ~= nil).toBe(true)
		local hito: { string } = {}
		for id in string.gmatch(list, '"(%w+)"') do
			table.insert(hito, id)
		end
		-- 測る人物はどれも描き手の型を持ち、型の表ごとにちょうど 1 人
		local hakatta: { [any]: string } = {}
		for _, id in hito do
			local hyo = Kata.kojinOf(id) :: any
			expect({ id, hyo ~= nil and kumi[hyo] ~= nil } :: { any }).toEqual({ id, true } :: { any })
			expect({ id, hakatta[hyo] } :: { any }).toEqual({ id, nil } :: { any })
			hakatta[hyo] = id
		end
		expect(#hito).toBe(hyoKazu)
		expect(#hito).toBe(14)
		-- 道具は伊賀3 へ出撃して測る。岩爺は伊賀3 の首領の個体、咲耶は東曲輪の個体、狐白は 4 段の狐白でない者で測る。
		-- 孫市（#469）と弁天（#488）・凪紗（#470）・イチヤ（#486）は伊賀4 へ出撃して測る
		expect(table.find(hito, "KariNagisa") ~= nil).toBe(true)
		expect(table.find(hito, "KariMagoichi") ~= nil).toBe(true)
		expect(table.find(hito, "KariBenten") ~= nil).toBe(true)
		expect(table.find(hito, "KariIchiya") ~= nil).toBe(true)
		-- 久遠・瀬織（#471）も伊賀4 へ出撃して測る
		expect(table.find(hito, "KariKuon") ~= nil).toBe(true)
		expect(table.find(hito, "KariSeori") ~= nil).toBe(true)
		expect(table.find(hito, "KariGanziJo") ~= nil).toBe(true)
		expect(table.find(hito, "KariSakuyaJo") ~= nil).toBe(true)
		expect(table.find(hito, "KariKohakuJo") ~= nil).toBe(true)
	end
)

test("道具が読み書きする Attribute の名前は、ゲームの側の名前と同じ", function()
	local hajime = yomu("tools/omosa/client_hajime.luau")
	local dasu = yomu("tools/omosa/server_dasu.luau")
	local yomuSource = yomu("tools/omosa/client_yomu.luau")
	-- 型ごとの記録の置き場と消す Attribute、型を出している個体の Attribute
	for _, name in { Omosa.FOLDER, Omosa.KESU, Kusari.AT, Kusari.KATA } do
		expect(aru(hajime, `"{name}"`)).toBe(true)
	end
	expect(aru(dasu, "Kusari.AT")).toBe(true)
	-- 型ごとの記録の名前（頭なし）を全部写す
	local namae: { string } = {}
	for name in Omosa.attributesOf(Omosa.atarashii()) do
		table.insert(namae, name)
	end
	table.sort(namae)
	local list = string.match(hajime, "for _, key in (%b{}) do") :: string
	expect(list ~= nil).toBe(true)
	local utsusu: { string } = { "Koeta" }
	for name in string.gmatch(list, '"(%w+)"') do
		table.insert(utsusu, name)
	end
	table.sort(utsusu)
	expect(utsusu).toEqual(namae)
	-- 置物の描き手の記録の頭（OkimonoEgakuController が書く名前）
	local okimono = yomu("src/client/Controllers/OkimonoEgakuController.luau")
	expect(aru(okimono, '"OmosaKumu"')).toBe(true)
	expect(aru(okimono, '"OmosaUgoku"')).toBe(true)
	local kumu = Omosa.attributesOf(Omosa.atarashii(), "OmosaKumu")
	local ugoku = Omosa.attributesOf(Omosa.atarashii(), "OmosaUgoku")
	for _, name in { "OmosaKumuMsGokei", "OmosaKumuBuhinGokei" } do
		expect(kumu[name] ~= nil).toBe(true)
		expect(aru(hajime, `"{name}"`)).toBe(true)
	end
	local yonda = 0
	for name in string.gmatch(yomuSource, "a%.(Omosa%w+)") do
		expect(kumu[name] ~= nil or ugoku[name] ~= nil).toBe(true)
		yonda += 1
	end
	expect(yonda > 0).toBe(true)
	-- 型ごとの記録を置く側（KataEnshutsuController）が、同じ置き場と消す Attribute を使う
	local kata = yomu("src/client/Controllers/KataEnshutsuController.luau")
	expect(aru(kata, "Omosa.FOLDER")).toBe(true)
	expect(aru(kata, "Omosa.KESU")).toBe(true)
	-- 上限は Config の Omosa 節から読む
	expect(aru(yomuSource, "Config.Omosa")).toBe(true)
	expect(Config.Omosa.Buhin > 0 and Config.Omosa.Ms > 0).toBe(true)
end)
