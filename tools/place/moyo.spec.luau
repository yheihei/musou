--!strict
-- 模様の材質を MaterialService に置く道具（moyo.luau。#349）の検査。check が何も変えずに予定を返すこと、place が表の
-- とおりに作り・合わせ、2 回目は何も変えないこと、手で作った同じ名前の物・表に無い物に触れないこと、途中で失敗しても前の
-- 状態を失わないことを、@lune/roblox の Instance で確かめる。Studio の見た目の確かめの代わりにはしない
local Moyo = require("../../src/shared/Moyo")
local MoyoDogu = require("./moyo")
local roblox = require("@lune/roblox")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect
local Instance = roblox.Instance

local function sekai(placeId: number?, isRunning: boolean?): (MoyoDogu.Env, any)
	local service = Instance.new("Folder")
	local env: MoyoDogu.Env = {
		placeId = placeId or MoyoDogu.PLACE_ID,
		isRunning = isRunning == true,
		materialService = service,
		moyo = Moyo,
	}
	return env, service
end

local function variantsOf(service: any): { [string]: any }
	local result: { [string]: any } = {}
	for _, child in service:GetChildren() do
		if child.ClassName == "MaterialVariant" then
			result[child.Name] = child
		end
	end
	return result
end

local function kazuOf(t: { [string]: any }): number
	local kazu = 0
	for _ in t do
		kazu += 1
	end
	return kazu
end

test("check は何も変えずに、表の全部を「作る」と返す", function()
	local env, service = sekai()
	local result = MoyoDogu.run(env, "check")
	expect(#service:GetChildren()).toBe(0)
	expect(string.find(result, "作る 9・合わせる 0・同じ 0", 1, true) ~= nil).toBe(true)
	expect(string.find(result, "確かめただけ", 1, true) ~= nil).toBe(true)
	expect(string.find(result, "止めた", 1, true)).toBe(nil)
end)

test(
	"place は表のとおりに MaterialVariant を作り、印に表の版を書く。2 回目は何も変えない",
	function()
		local env, service = sekai()
		local result = MoyoDogu.run(env, "place")
		expect(string.find(result, "置いた（MaterialService。作った 9・合わせた 0）", 1, true) ~= nil).toBe(
			true
		)
		local variants = variantsOf(service)
		expect(kazuOf(variants)).toBe(#Moyo.LIST)
		for _, item in Moyo.LIST do
			local v = variants[item.name]
			local gazo = Moyo.gazoOf(item)
			expect(v ~= nil).toBe(true)
			expect(v.BaseMaterial).toBe((roblox.Enum.Material :: any)[item.base])
			expect(v.ColorMap).toBe(gazo.color)
			expect(v.NormalMap).toBe(gazo.normal)
			expect(v.RoughnessMap).toBe(gazo.roughness)
			expect(v.StudsPerTile).toBe(item.studsPerTile)
			expect(v.MaterialPattern).toBe((roblox.Enum.MaterialPattern :: any)[item.pattern])
			expect(v:GetAttribute(Moyo.MARK)).toBe(Moyo.VERSION)
		end
		local ishigaki = variants.Ishigaki
		local again = MoyoDogu.run(env, "place")
		expect(string.find(again, "作る 0・合わせる 0・同じ 9", 1, true) ~= nil).toBe(true)
		expect(string.find(again, "作った 0・合わせた 0", 1, true) ~= nil).toBe(true)
		expect(#service:GetChildren()).toBe(#Moyo.LIST)
		expect(variantsOf(service).Ishigaki).toBe(ishigaki)
	end
)

test(
	"値の違う物（印つき）は合わせ、表に無い MaterialVariant と ほかの物には触れない",
	function()
		local env, service = sekai()
		MoyoDogu.run(env, "place")
		local kusa = variantsOf(service).Kusa
		kusa.StudsPerTile = 4
		kusa.ColorMap = "rbxassetid://1"
		local hoka = Instance.new("MaterialVariant")
		hoka.Name = "Hoka"
		hoka.StudsPerTile = 7
		hoka.Parent = service
		local check = MoyoDogu.run(env, "check")
		expect(
			string.find(
				check,
				"Kusa（Grass、32 スタッド、Organic）: 合わせる（ColorMap・StudsPerTile）",
				1,
				true
			) ~= nil
		).toBe(true)
		expect(string.find(check, "表に無い MaterialVariant 1（触らない）: Hoka", 1, true) ~= nil).toBe(true)
		expect(kusa.StudsPerTile).toBe(4)
		local result = MoyoDogu.run(env, "place")
		expect(string.find(result, "作った 0・合わせた 1", 1, true) ~= nil).toBe(true)
		expect(kusa.StudsPerTile).toBe(32)
		expect(kusa.ColorMap).toBe(Moyo.GAZO.Kusa.color)
		expect(hoka.Parent).toBe(service)
		expect(hoka.StudsPerTile).toBe(7)
		expect(hoka:GetAttribute(Moyo.MARK)).toBe(nil)
	end
)

test(
	"印の無い同じ名前の物（手で作った物）や、同じ名前が 2 つあれば、何も変えずに止める",
	function()
		local env, service = sekai()
		local te = Instance.new("MaterialVariant")
		te.Name = "Ishigaki"
		te.StudsPerTile = 5
		te.Parent = service
		local result = MoyoDogu.run(env, "place")
		expect(
			string.find(result, "止めた: MaterialService.Ishigaki がこの道具の印なしである", 1, true)
				~= nil
		).toBe(true)
		expect(#service:GetChildren()).toBe(1)
		expect(te.StudsPerTile).toBe(5)

		local env2, service2 = sekai()
		MoyoDogu.run(env2, "place")
		local nibanme = Instance.new("MaterialVariant")
		nibanme.Name = "Kawara"
		nibanme:SetAttribute(Moyo.MARK, Moyo.VERSION)
		nibanme.Parent = service2
		local result2 = MoyoDogu.run(env2, "place")
		expect(string.find(result2, "止めた: MaterialService に Kawara が 2 つある", 1, true) ~= nil).toBe(true)
		expect(#service2:GetChildren()).toBe(#Moyo.LIST + 1)
	end
)

test(
	"プレース ID が違う・テストプレイ中・表が読めない・MODE が違うときは、何も変えずに止める",
	function()
		local env, service = sekai(1)
		expect(string.find(MoyoDogu.run(env, "place"), "止めた: プレース ID が 1", 1, true) ~= nil).toBe(true)
		local env2, service2 = sekai(nil, true)
		expect(string.find(MoyoDogu.run(env2, "place"), "止めた: テストプレイ中", 1, true) ~= nil).toBe(true)
		local env3, service3 = sekai()
		env3.moyo = nil
		expect(string.find(MoyoDogu.run(env3, "place"), "止めた: Shared.Moyo が読めない", 1, true) ~= nil).toBe(
			true
		)
		local env4, service4 = sekai()
		expect(string.find(MoyoDogu.run(env4, "remove"), "止めた: MODE が remove", 1, true) ~= nil).toBe(true)
		for _, s in { service, service2, service3, service4 } do
			expect(#s:GetChildren()).toBe(0)
		end
	end
)

test("画像が未登録の行があれば、何も変えずに止める", function()
	local env, service = sekai()
	local kari = table.clone(Moyo)
	kari.GAZO = table.clone(Moyo.GAZO)
	kari.GAZO.Kusa = table.clone(Moyo.GAZO.Kusa)
	kari.GAZO.Kusa.normal = ""
	env.moyo = kari
	expect(string.find(MoyoDogu.run(env, "place"), "止めた: Kusa の画像が未登録", 1, true) ~= nil).toBe(true)
	expect(#service:GetChildren()).toBe(0)
end)

test("置く途中で失敗したら、作った物を消し、合わせた値を元に戻す", function()
	local env, service = sekai()
	MoyoDogu.run(env, "place")
	local ishigaki = variantsOf(service).Ishigaki
	ishigaki.StudsPerTile = 3
	ishigaki:SetAttribute(Moyo.MARK, "furui")
	-- Kusa（表の最後の行）を消して、作る物と合わせる物の両方がある状態で、最後の行で失敗させる
	variantsOf(service).Kusa:Destroy()
	env.hook = function(name: string)
		if name == "Kusa" then
			error("tameshi")
		end
	end
	local result = MoyoDogu.run(env, "place")
	expect(string.find(result, "止めた: 置く途中で失敗したので元へ戻した", 1, true) ~= nil).toBe(
		true
	)
	expect(ishigaki.StudsPerTile).toBe(3)
	expect(ishigaki:GetAttribute(Moyo.MARK)).toBe("furui")
	expect(variantsOf(service).Kusa).toBe(nil)
	expect(#service:GetChildren()).toBe(#Moyo.LIST - 1)
end)
