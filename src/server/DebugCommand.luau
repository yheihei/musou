--!strict
-- テスト用のサーバーコマンドの窓口。ServerStorage.DebugCommand（BindableFunction）から、
-- 各サービスが登録した関数を名前で呼ぶ。テストプレイ中のコマンドバーや、
-- 開発者コンソールのサーバーのコマンドから使う。ServerStorage はクライアントへ複製されない。
--
--   game.ServerStorage.DebugCommand:Invoke("SetOugiGauge", "Player1", 100)
--   game.ServerStorage.DebugCommand:Invoke("Help")
--
-- Studio MCP の execute_luau からの Invoke は Capabilities で拒否されることがある（2026-10-02 は拒否、10-10 から通る）ので、
-- Studio では Attribute の入口も設ける。
-- ServerStorage.DebugCommand の Attribute の Request に、JSON で {"id": 任意の文字列, "args": [コマンド名, 引数...]} を書くと、
-- サーバーが窓口を呼び、結果を Attribute の Response に {"id": 同じ id, "results": [結果の文字列...]} で書く。
-- 命令は1つずつ書き、Response の id が変わってから次を書く（続けて書くと前の命令を読み落とす）

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Furinuki = require(ReplicatedStorage.Shared.Furinuki)
local HibanaHade = require(ReplicatedStorage.Shared.HibanaHade)

type Handler = (...any) -> ...any

type Command = {
	name: string,
	args: string,
	description: string,
	handler: Handler,
}

local DebugCommand = {}

local commands: { [string]: Command } = {}

-- コマンドを登録する。args は引数の説明（"<プレイヤー名> <値>" など）
function DebugCommand.register(name: string, args: string, description: string, handler: Handler)
	assert(commands[name] == nil, `DebugCommand: {name} は登録済み`)
	commands[name] = {
		name = name,
		args = args,
		description = description,
		handler = handler,
	}
end

-- 登録済みのコマンドの一覧を、名前の順に1行ずつ返す
function DebugCommand.list(): string
	local names = {}
	for name in commands do
		table.insert(names, name)
	end
	table.sort(names)
	local lines = {}
	for _, name in names do
		local command = commands[name]
		local args = if command.args ~= "" then " " .. command.args else ""
		table.insert(lines, `  {name}{args}  {command.description}`)
	end
	return table.concat(lines, "\n")
end

-- 名前（Name）でプレイヤーを探す。見つからなければ、いるプレイヤーの名前を添えてエラーにする
function DebugCommand.findPlayer(name: unknown): Player
	if type(name) == "string" then
		local player = Players:FindFirstChild(name)
		if player and player:IsA("Player") then
			return player
		end
	end
	local names = {}
	for _, player in Players:GetPlayers() do
		table.insert(names, player.Name)
	end
	error(`プレイヤー {tostring(name)} がいない（いるのは {table.concat(names, "、")}）`, 0)
end

-- 数値の引数を読む。開発者コンソールから文字列で渡されたときも数値にする
function DebugCommand.toNumber(value: unknown, label: string): number
	local number = tonumber(value)
	if number == nil then
		error(`{label} は数値で指定する（{tostring(value)}）`, 0)
	end
	return number
end

-- 名前でコマンドを呼ぶ。未登録なら一覧を、失敗したらエラーの内容を文字列で返す
function DebugCommand.invoke(name: unknown, ...: any): ...any
	local command = if type(name) == "string" then commands[name] else nil
	if not command then
		return `未登録のコマンド {tostring(name)}。登録済みのコマンドは次のとおり\n{DebugCommand.list()}`
	end
	local results = table.pack(pcall(command.handler, ...))
	if not results[1] then
		return `{command.name} が失敗した: {tostring(results[2])}`
	end
	return table.unpack(results, 2, results.n)
end

-- Attribute の入口の名前
DebugCommand.REQUEST_ATTRIBUTE = "Request"
DebugCommand.RESPONSE_ATTRIBUTE = "Response"

-- Attribute の Request に書かれた命令で窓口を呼び、結果を Response に書く
local function handleRequest(bindable: BindableFunction)
	local raw = bindable:GetAttribute(DebugCommand.REQUEST_ATTRIBUTE)
	if type(raw) ~= "string" then
		return
	end
	local decoded, request = pcall(function()
		return HttpService:JSONDecode(raw)
	end)
	local id = if decoded and type(request) == "table" then request.id else nil
	local args = if decoded and type(request) == "table" and type(request.args) == "table" then request.args else nil
	local results = {}
	if not args then
		table.insert(results, `命令の形が正しくない（{raw}）`)
	else
		local packed = table.pack(DebugCommand.invoke(table.unpack(args)))
		for index = 1, packed.n do
			table.insert(results, tostring(packed[index]))
		end
	end
	bindable:SetAttribute(DebugCommand.RESPONSE_ATTRIBUTE, HttpService:JSONEncode({ id = id, results = results }))
end

function DebugCommand.start()
	DebugCommand.register("Help", "", "登録済みのコマンドの一覧を返す", function()
		return DebugCommand.list()
	end)
	-- 刃の斬る・蹴る技の軌跡・振り抜きの弧・手元の光の見た目を、派手な見た目（#49 の PM判断 2026-10-30 23:32）と今までの見た目で
	-- 切り替えて比べる（workspace の Attribute。クライアントが行動の始めに読む。Furinuki.luau）
	DebugCommand.register(
		"SetKisekiHade",
		"[true|false]",
		"斬る・蹴る技の軌跡と弧を派手な見た目（true）か今までの見た目（false）にする。省くと今の値を返す",
		function(value)
			if value ~= nil then
				if value == true or value == "true" then
					workspace:SetAttribute(Furinuki.HADE_ATTRIBUTE, true)
				elseif value == false or value == "false" then
					workspace:SetAttribute(Furinuki.HADE_ATTRIBUTE, false)
				else
					error(`true か false で指定する（{tostring(value)}）`, 0)
				end
			end
			local hade = Furinuki.hadeOf(workspace:GetAttribute(Furinuki.HADE_ATTRIBUTE))
			local mitame = if hade then "派手な見た目" else "今までの見た目"
			return `{Furinuki.HADE_ATTRIBUTE} は {tostring(hade)}（{mitame}。次の行動から）`
		end
	)
	-- 派手な見た目の C4 の煙玉と C4 の締めの火花を、重なりを抑えた版（#49 の PM判断 2026-10-31 11:45）と抑える前の版（ac4ff88）で
	-- 切り替えて比べる（workspace の Attribute。サーバーが判定ごとに読む。HibanaHade.luau）。KisekiHade が false の間は今までの見た目
	DebugCommand.register(
		"SetKemuriChosei",
		"[true|false]",
		"派手な見た目の C4 の煙玉と締めの火花を、重なりを抑えた版（true）か抑える前の版（false）にする。省くと今の値を返す",
		function(value)
			if value ~= nil then
				if value == true or value == "true" then
					workspace:SetAttribute(HibanaHade.CHOSEI_ATTRIBUTE, true)
				elseif value == false or value == "false" then
					workspace:SetAttribute(HibanaHade.CHOSEI_ATTRIBUTE, false)
				else
					error(`true か false で指定する（{tostring(value)}）`, 0)
				end
			end
			local chosei = HibanaHade.choseiOf(workspace:GetAttribute(HibanaHade.CHOSEI_ATTRIBUTE))
			local mitame = if chosei then "重なりを抑えた版" else "抑える前の版"
			local hade = HibanaHade.hadeOf(workspace:GetAttribute(HibanaHade.ATTRIBUTE))
			local chui = if hade then "" else "。KisekiHade が false の間は今までの見た目"
			return `{HibanaHade.CHOSEI_ATTRIBUTE} は {tostring(chosei)}（{mitame}。次の C4 から{chui}）`
		end
	)

	-- 派手な見た目の命中の線を、今までの筋と一閃（Suji）・光だけ（Hikari。既定）・光と飛び散る火花（Tobichiri）で切り替えて比べる
	-- （#49 の PM判断 2026-11-01 08:58。workspace の Attribute。サーバーが当たりごとに読む。HibanaHade.luau）
	DebugCommand.register(
		"SetHibanaKata",
		"[Suji|Hikari|Tobichiri]",
		"命中の線を今までの筋と一閃（Suji）・光だけ（Hikari）・光と飛び散る火花（Tobichiri）にする。省くと今の値を返す",
		function(value)
			if value ~= nil then
				if not table.find(HibanaHade.KATA, value) then
					error(`Suji・Hikari・Tobichiri のどれかで指定する（{tostring(value)}）`, 0)
				end
				workspace:SetAttribute(HibanaHade.KATA_ATTRIBUTE, value)
			end
			local kata = HibanaHade.kataOf(workspace:GetAttribute(HibanaHade.KATA_ATTRIBUTE))
			local setsumei = if kata == "Suji"
				then "今までの筋と一閃"
				elseif kata == "Hikari" then "光だけ"
				else "光と飛び散る火花"
			local hade = HibanaHade.hadeOf(workspace:GetAttribute(HibanaHade.ATTRIBUTE))
			local chui = if hade then "" else "。KisekiHade が false の間は今までの見た目"
			return `{HibanaHade.KATA_ATTRIBUTE} は {kata}（{setsumei}。次の当たりから{chui}）`
		end
	)

	local bindable = ServerStorage:WaitForChild("DebugCommand") :: BindableFunction
	bindable.OnInvoke = DebugCommand.invoke
	-- Attribute の入口は Studio だけで受け付ける（公開サーバーでは開発者コンソールから Invoke を呼ぶ）
	if RunService:IsStudio() then
		bindable:GetAttributeChangedSignal(DebugCommand.REQUEST_ATTRIBUTE):Connect(function()
			task.spawn(handleRequest, bindable)
		end)
	end
end

return DebugCommand
