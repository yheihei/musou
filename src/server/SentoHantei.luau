--!strict
-- このサーバーが戦闘のサーバー（#187。出撃した組が送られてくる予約サーバー）かを決め、入った人の切符を読む。
-- 計算は ReplicatedStorage.Shared.ShutsugekiIdo。PartyService（入室の扱い）と IdoService（切符からの出撃）の両方が使うので、
-- どのサービスにも依らない部品にしている。
--
-- - 本番は予約サーバーの印（PrivateServerId があり、持ち主がいない）で、読み込んだときに決まる
-- - Studio のテストは PrivateServerId がいつも空なので、最初に入った人が出撃の切符を持っているかで決める。
--   入室を扱うサービスは、入った人を miru に通してから isSento を読む
-- - 本番の公開サーバーは出撃の切符を読まない（切符はクライアントが作り変えられる）。帰還の切符の選択の控えだけは、IdoService が
--   受け取って選択と同じ検査に通す（#603）
-- - 結果は workspace の Attribute（ShutsugekiIdo.SENTO_ATTRIBUTE）にも置く

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ShutsugekiIdo = require(ReplicatedStorage.Shared.ShutsugekiIdo)

local SentoHantei = {}

local isStudio = RunService:IsStudio()
local sento = false
-- Studio で、最初に入った人から決めたか
local kimatta = false
-- 入った人の切符（UserId から。切符なしは false）
local yonda: { [number]: ShutsugekiIdo.Kippu | false } = {}

local function setSento(value: boolean)
	sento = value
	workspace:SetAttribute(ShutsugekiIdo.SENTO_ATTRIBUTE, value)
end

setSento(
	if isStudio then false else ShutsugekiIdo.isSentoServer(game.PrivateServerId, game.PrivateServerOwnerId, false, nil)
)

-- 戦闘のサーバーか
function SentoHantei.isSento(): boolean
	return sento
end

-- 確認用に、戦闘のサーバーかを上書きする（Studio のテストだけ。窓口の SetSento）。本番では何もせず false を返す
function SentoHantei.setKakunin(value: boolean): boolean
	if not isStudio then
		return false
	end
	kimatta = true
	setSento(value)
	return true
end

-- 切符を読むサーバーか（Studio と、本番の戦闘のサーバー）
function SentoHantei.yomuServer(): boolean
	return isStudio or sento
end

-- 入った人の切符を読む（1人につき1回だけ読み、覚える）。Studio では最初に入った人の切符で戦闘のサーバーかを決める。
-- 切符なしか、切符を読まないサーバーなら nil
function SentoHantei.miru(player: Player): ShutsugekiIdo.Kippu?
	if not SentoHantei.yomuServer() then
		return nil
	end
	local found = yonda[player.UserId]
	if found == nil then
		local data = player:GetJoinData()
		-- 同じ体験から来たときだけ読む
		local kippu = if data.SourceGameId == game.GameId then ShutsugekiIdo.yomu(data.TeleportData) else nil
		found = kippu or false
		yonda[player.UserId] = found
	end
	local kippu: ShutsugekiIdo.Kippu? = if found then found else nil
	if isStudio and not kimatta then
		kimatta = true
		setSento(ShutsugekiIdo.isSentoServer("", 0, true, kippu))
	end
	return kippu
end

Players.PlayerRemoving:Connect(function(player: Player)
	yonda[player.UserId] = nil
end)

return SentoHantei
