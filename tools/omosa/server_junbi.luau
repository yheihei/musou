--!strict
-- #317 の測定の道具（2）。テストプレイのサーバー（execute_luau の Server）で流す。ゲームには入らない（Rojo の同期の外）。
-- 流す順と全体は server_dasu.luau の先頭。返り値は ASCII だけ（窓口の返す日本語は返さない）。
--
-- 伊賀3 へ出撃し、5 段まで進めて 5 人の敵将を戦場に出す（#298 の DEV の準備と同じ）。下忍・将・方針の AI を止め、体力を戻し、
-- 生きている体を片付ける。約 15 秒かかる。返り値は、窓口ごとの呼び方（ok = Invoke、req = Attribute の Request、err = どちらも
-- 通らない）と、その時に個体の出ている将の ID（将の個体は近くにプレイヤーがいる時だけ出るので、全員そろわなくてよい）

local HttpService = game:GetService("HttpService")
local DebugCommand = game:GetService("ServerStorage"):WaitForChild("DebugCommand") :: BindableFunction
local player = game:GetService("Players"):GetPlayers()[1]
if not player then
	return "err no player"
end

-- 窓口を呼ぶ。Invoke が拒否された時は Attribute の Request に書き、Response に同じ id が返るまで待つ（最大 10 秒）
local bango = 0
local function yobu(...: any): string
	local args = table.pack(...)
	if pcall(DebugCommand.Invoke, DebugCommand, ...) then
		return "ok"
	end
	bango += 1
	local id = string.format("omosa317_%d_%d", bango, math.floor(os.clock() * 1000))
	local list = {}
	for index = 1, args.n do
		list[index] = args[index]
	end
	DebugCommand:SetAttribute("Request", HttpService:JSONEncode({ id = id, args = list }))
	for _ = 1, 100 do
		local raw = DebugCommand:GetAttribute("Response")
		if type(raw) == "string" and string.find(raw, id, 1, true) then
			return "req"
		end
		task.wait(0.1)
	end
	return "err"
end

local kiroku: { string } = {}
local function tsugi(name: string, ...: any)
	table.insert(kiroku, name .. "=" .. yobu(name, ...))
end

tsugi("Shutsugeki", player.Name, "Iga3")
task.wait(3)
tsugi("SkipEventScene", player.Name)
task.wait(2)
tsugi("SetEnemyAI", "false")
tsugi("SetJoninAI", "false")
tsugi("SetHoshinAI", "false")
for _ = 1, 4 do
	tsugi("SusumeDankai")
	task.wait(2.5)
end
tsugi("SetHealth", player.Name, "max")
tsugi("ClearEnemies")

local deteiru: { string } = {}
local kotai = workspace:FindFirstChild("JoninKotai")
for _, model in if kotai then kotai:GetChildren() else {} do
	table.insert(deteiru, model.Name)
end
table.sort(deteiru)
return table.concat(kiroku, " ") .. " kotai=" .. table.concat(deteiru, ",")
