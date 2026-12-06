--!strict
-- 模様の材質（MaterialVariant。#349）を、プレースの MaterialService に置く道具。ゲームには入らない（Rojo の同期の外）。
-- 中身をそのまま流して使う。Lune の検査（moyo.spec.luau）からも読む。
--
-- 置く物: 模様の表（src/shared/Moyo.luau の LIST）の MaterialVariant を、MaterialService の直下に名前で 1 つずつ。
-- 元の材質（BaseMaterial）・色・法線・粗さの画像・StudsPerTile・並べ方（MaterialPattern）を表のとおりにし、Attribute の
-- Moyo（Moyo.MARK）に表の版を書く。部品は MaterialVariant に名前を入れて使う（伊賀3 の城の行は Iga3Shiro.luau の MOYO。
-- 区画ごとに切り替えず、名前で共有する）
--
-- 触るのは MaterialService の直下の、表と同じ名前の MaterialVariant だけ。表に無い MaterialVariant と、ほかの所には
-- 触れない。消さない。材質の上書き（MaterialService の …Name の欄。場所全体の素の材質を替える）も使わない（伊賀1・伊賀2・
-- ロビーの部品まで替わるため）
--
-- 使い方
-- - 編集中のプレースで流す: Studio の execute_luau（Edit）かコマンドバー。Team Create のプレースでは、そのままクラウドの保存に乗る
-- - テストプレイ中は流さない（止める）
-- - src/shared/Moyo.luau が Rojo で同期された後に流す（ReplicatedStorage.Shared.Moyo の写しから読む。編集中のプレースの
--   require は、前に読んだ古い中身を覚えていることがあるため）
-- - MODE を "check" にすると、何も変えずに、今ある MaterialVariant と、作る・合わせる・同じの予定を返す
-- - MODE を "place" にすると、無ければ作り、あれば値を合わせる。途中で失敗したら、作った物を消し、合わせた値を元に戻す
-- - 表と同じ名前で印（Attribute の Moyo）の無い MaterialVariant（手で作った物）や、同じ名前が 2 つ以上あるときは、何も
--   変えずに止める

-- 流す人が変える値
local MODE: "place" | "check" = "check"

-- Lune の検査から読むときは game が無いので、Roblox の型と Instance を @lune/roblox から借りる
local roblox = if game == nil then (require :: any)("@lune/roblox") else nil
local Instance = if roblox then roblox.Instance else Instance
local Enum = if roblox then roblox.Enum else Enum

local MoyoDogu = {}

MoyoDogu.PLACE_ID = 115094692564083

-- 流す環境。materialService は MaterialService、moyo は Shared.Moyo（模様の表）
export type Env = {
	placeId: number,
	isRunning: boolean,
	materialService: any,
	moyo: any,
	hook: ((name: string) -> ())?,
}

-- MaterialVariant に入れる値（表の 1 行から）
export type Atai = {
	BaseMaterial: any,
	ColorMap: string,
	NormalMap: string,
	RoughnessMap: string,
	StudsPerTile: number,
	MaterialPattern: any,
}

-- 値を比べ・入れる欄の順
MoyoDogu.RAN = { "BaseMaterial", "ColorMap", "NormalMap", "RoughnessMap", "StudsPerTile", "MaterialPattern" }

-- 表の 1 行 item（Moyo.LIST の行）と画像の組 gazo から、入れる値を作る。元の材質か並べ方の名前が Enum に無ければ nil
function MoyoDogu.ataiOf(item: any, gazo: any): Atai?
	local okBase, base = pcall(function()
		return (Enum.Material :: any)[item.base]
	end)
	local okPattern, pattern = pcall(function()
		return (Enum.MaterialPattern :: any)[item.pattern]
	end)
	if not okBase or not okPattern or base == nil or pattern == nil then
		return nil
	end
	return {
		BaseMaterial = base,
		ColorMap = gazo.color,
		NormalMap = gazo.normal,
		RoughnessMap = gazo.roughness,
		StudsPerTile = item.studsPerTile,
		MaterialPattern = pattern,
	}
end

-- 今の MaterialVariant variant と値 atai の違う欄の名前（同じなら空）
function MoyoDogu.chigaiOf(variant: any, atai: Atai): { string }
	local result: { string } = {}
	for _, ran in MoyoDogu.RAN do
		if (variant :: any)[ran] ~= (atai :: any)[ran] then
			table.insert(result, ran)
		end
	end
	return result
end

-- MaterialService の直下の、名前 name の MaterialVariant（全部）
local function sagasu(service: any, name: string): { any }
	local result = {}
	for _, child in service:GetChildren() do
		if child.ClassName == "MaterialVariant" and child.Name == name then
			table.insert(result, child)
		end
	end
	return result
end

local function ireru(variant: any, atai: Atai)
	for _, ran in MoyoDogu.RAN do
		(variant :: any)[ran] = (atai :: any)[ran]
	end
end

function MoyoDogu.run(env: Env, mode: string): string
	local moyo = env.moyo
	local lines = { `[Moyo] MODE {mode}` }
	local function stop(message: string): string
		table.insert(lines, `止めた: {message}`)
		return table.concat(lines, "\n")
	end
	if mode ~= "place" and mode ~= "check" then
		return stop(`MODE が {mode}（"place"・"check" のどちらか）`)
	end
	if env.placeId ~= MoyoDogu.PLACE_ID then
		return stop(`プレース ID が {env.placeId}（{MoyoDogu.PLACE_ID} のはず）`)
	end
	if env.isRunning then
		return stop("テストプレイ中。編集中のプレースで流す")
	end
	if not moyo or not moyo.LIST or not moyo.GAZO then
		return stop("Shared.Moyo が読めない（Rojo で同期したプレースで流す）")
	end
	local service = env.materialService
	if not service then
		return stop("MaterialService が無い")
	end
	lines[1] = `[Moyo] 表の版 {moyo.VERSION}、MODE {mode}`

	-- 何も変えずに確かめる
	type Yotei = { item: any, atai: Atai, variant: any?, chigai: { string } }
	local yotei: { Yotei } = {}
	local tsukuru, awaseru, onaji = 0, 0, 0
	for _, item in moyo.LIST do
		local gazo = moyo.GAZO[item.gazo]
		if not gazo then
			return stop(`{item.name} の画像の組 {item.gazo} が表に無い`)
		end
		for _, id in { gazo.color, gazo.normal, gazo.roughness } do
			if type(id) ~= "string" or not string.match(id, "^rbxassetid://%d+$") then
				return stop(`{item.name} の画像が未登録（{tostring(id)}）`)
			end
		end
		local atai = MoyoDogu.ataiOf(item, gazo)
		if not atai then
			return stop(`{item.name} の元の材質 {item.base} か並べ方 {item.pattern} が Enum に無い`)
		end
		local found = sagasu(service, item.name)
		if #found > 1 then
			return stop(`MaterialService に {item.name} が {#found} つある（1 つにしてから流す）`)
		end
		local variant = found[1]
		if variant and variant:GetAttribute(moyo.MARK) == nil then
			return stop(
				`MaterialService.{item.name} がこの道具の印なしである（手で作った物を上書きしない）`
			)
		end
		local chigai = if variant then MoyoDogu.chigaiOf(variant, atai) else {}
		table.insert(yotei, { item = item, atai = atai, variant = variant, chigai = chigai })
		local ato = `{item.name}（{item.base}、{item.studsPerTile} スタッド、{item.pattern}）`
		if not variant then
			tsukuru += 1
			table.insert(lines, `{ato}: 作る`)
		elseif #chigai > 0 or variant:GetAttribute(moyo.MARK) ~= moyo.VERSION then
			awaseru += 1
			table.insert(
				lines,
				`{ato}: 合わせる（{if #chigai > 0 then table.concat(chigai, "・") else "版の印だけ"}）`
			)
		else
			onaji += 1
			table.insert(lines, `{ato}: 同じ`)
		end
	end
	-- 表に無い MaterialVariant（触らない）
	local hoka: { string } = {}
	for _, child in service:GetChildren() do
		if child.ClassName == "MaterialVariant" and not moyo.get(child.Name) then
			table.insert(hoka, child.Name)
		end
	end
	table.sort(hoka)
	table.insert(
		lines,
		`作る {tsukuru}・合わせる {awaseru}・同じ {onaji}。表に無い MaterialVariant {#hoka}（触らない）{if #hoka
				> 0
			then `: {table.concat(hoka, "、")}`
			else ""}`
	)
	if mode == "check" then
		table.insert(lines, "確かめただけ（何も変えていない）")
		return table.concat(lines, "\n")
	end

	-- 置く。途中で失敗したら、作った物を消し、合わせた値を元に戻す
	local tsukutta: { any } = {}
	local moto: { { variant: any, atai: { [string]: any }, mark: any } } = {}
	local ok, err = pcall(function()
		for _, y in yotei do
			local variant = y.variant
			if variant then
				if #y.chigai > 0 or variant:GetAttribute(moyo.MARK) ~= moyo.VERSION then
					local mae: { [string]: any } = {}
					for _, ran in MoyoDogu.RAN do
						mae[ran] = (variant :: any)[ran]
					end
					table.insert(moto, { variant = variant, atai = mae, mark = variant:GetAttribute(moyo.MARK) })
					ireru(variant, y.atai)
					variant:SetAttribute(moyo.MARK, moyo.VERSION)
				end
			else
				local created = Instance.new("MaterialVariant")
				created.Name = y.item.name
				ireru(created, y.atai)
				created:SetAttribute(moyo.MARK, moyo.VERSION)
				table.insert(tsukutta, created)
				created.Parent = service
			end
			if env.hook then
				env.hook(y.item.name)
			end
		end
	end)
	if not ok then
		for _, created in tsukutta do
			created.Parent = nil
			created:Destroy()
		end
		for _, m in moto do
			for ran, value in m.atai do
				(m.variant :: any)[ran] = value
			end
			m.variant:SetAttribute(moyo.MARK, m.mark)
		end
		return stop(`置く途中で失敗したので元へ戻した: {err}`)
	end
	table.insert(lines, `置いた（MaterialService。作った {#tsukutta}・合わせた {#moto}）`)
	return table.concat(lines, "\n")
end

function MoyoDogu.studioEnv(): Env
	local RunService = game:GetService("RunService")
	-- Shared.Moyo は写しを読む（親なしの写し。プレースには入れない）。編集中のプレースの require は、前に読んだモジュールの
	-- 古い中身を覚えていることがある（2026-11-21 の伊賀2 の道具）。写しは新しい Instance なので、今の Source で読み直される
	local shared = game:GetService("ReplicatedStorage"):FindFirstChild("Shared")
	local module = shared and shared:FindFirstChild("Moyo")
	local moyo = nil
	if module then
		local ok, result = pcall(require, module:Clone())
		moyo = if ok then result else nil
	end
	return {
		placeId = game.PlaceId,
		isRunning = RunService:IsRunning(),
		materialService = game:GetService("MaterialService"),
		moyo = moyo,
	}
end

if game == nil then
	-- Lune の検査から読んだとき
	return MoyoDogu
end

return MoyoDogu.run(MoyoDogu.studioEnv(), MODE)
