--!strict
-- 秘計の全軍補給（#524）。使った人の軍の、戦場にいて倒れていない上忍・首領と、倒れていない出撃メンバーのプレイヤー（使った本人も）の
-- 体力を、最大体力の割合だけ戻す。対象の選び方と戻す体力は ReplicatedStorage.Shared.Zengunhokyu、割合は Config.luau の
-- Zengunhokyu 節にある。発動の入口・使用記録・士気・知らせは HikeiService にある。
--
-- - 将は出撃したステージの上忍と首領（JoninService.list）。まだ戦場に着いていない将は一覧に無く、倒れた将（一時退避・撤退・
--   幻として消えた将を含む。体力 0）は戻さない
-- - 付いてくる人物（上忍と首領でない将。TsuijuService）も、倒れていない・出番の前でなければ戻す（味方軍の発動だけ。PM判断
--   2026-12-12 05:10）。人物 ID では分けない
-- - プレイヤーは味方軍なので、発動者の軍が味方軍の時だけ対象にする。倒れている人（復活待ち）は戻さない
-- - 即時に戻すだけで、効果時間も効果の一覧（addEffect）も無い。戻せる相手が 1 人もいなければ（全員満タンか、いない）NoTarget で、
--   枚は未使用のまま残る
-- - 戻した体に、頭の上へ昇る光の粒（Vfx.noboruHikari）を短く出す。将は個体が出ているときだけ

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Hikei = require(ReplicatedStorage.Shared.Hikei)
local Jonin = require(ReplicatedStorage.Shared.Jonin)
local Zengunhokyu = require(ReplicatedStorage.Shared.Zengunhokyu)
local Vfx = require(script.Parent.Parent.Combat.Vfx)
local HikeiService = require(script.Parent.HikeiService)
local JoninKotaiService = require(script.Parent.JoninKotaiService)
local JoninService = require(script.Parent.JoninService)
local StageService = require(script.Parent.StageService)
local TsuijuService = require(script.Parent.TsuijuService)

local ZengunhokyuService = {}

local HIKEI_ID = "Zengunhokyu"

-- 戻した体の頭の上へ昇る光の粒の色と秒数
local HIKARI_COLOR = Color3.fromRGB(140, 255, 170)
local HIKARI_SECONDS = 0.8

local function aliveHumanoid(player: Player): Humanoid?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return nil
	end
	return humanoid
end

local function hikari(root: Instance?)
	if root and root:IsA("BasePart") then
		Vfx.noboruHikari(root, HIKARI_COLOR, HIKARI_SECONDS)
	end
end

local function activate(context: HikeiService.Context): (boolean, Hikei.UseFailure?)
	local candidates: { Zengunhokyu.Candidate } = {}
	for _, jonin in JoninService.list() do
		if not Jonin.isDefeated(jonin) then
			table.insert(candidates, {
				id = jonin.id,
				gun = jonin.gun,
				health = jonin.health,
				maxHealth = jonin.stats.MaxHealth,
			})
		end
	end
	-- プレイヤーの UserId の文字列から引く体
	local humanoidOf: { [string]: Humanoid } = {}
	-- 付いてくる人物のキャラクター ID
	local hitoOf: { [string]: boolean } = {}
	if context.gun == "Mikatagun" then
		for _, hito in TsuijuService.kaifukuKohoOf() do
			hitoOf[hito.id] = true
			table.insert(candidates, {
				id = hito.id,
				gun = "Mikatagun",
				health = hito.health,
				maxHealth = hito.maxHealth,
			})
		end
		for _, member in StageService.getMembers() do
			local humanoid = aliveHumanoid(member)
			if humanoid then
				local id = tostring(member.UserId)
				humanoidOf[id] = humanoid
				table.insert(candidates, {
					id = id,
					gun = "Mikatagun",
					health = humanoid.Health,
					maxHealth = humanoid.MaxHealth,
				})
			end
		end
	end
	local targets = Zengunhokyu.taishoOf(context.gun, candidates)
	if #targets == 0 then
		return false, "NoTarget"
	end
	for _, target in targets do
		local health = Zengunhokyu.kaifukuOf(target.health, target.maxHealth)
		local humanoid = humanoidOf[target.id]
		if humanoid then
			humanoid.Health = health
			hikari(humanoid.Parent and humanoid.Parent:FindFirstChild("HumanoidRootPart"))
		elseif hitoOf[target.id] then
			if TsuijuService.kaifuku(target.id, health) then
				local model = TsuijuService.modelOf(target.id)
				if model then
					hikari(model.PrimaryPart or model:FindFirstChild("HumanoidRootPart"))
				end
			end
		elseif JoninService.setHealth(target.id, health) then
			local model = JoninKotaiService.modelOf(target.id)
			if model then
				hikari(model.PrimaryPart or model:FindFirstChild("HumanoidRootPart"))
			end
		end
	end
	return true, nil
end

function ZengunhokyuService.start()
	HikeiService.register(HIKEI_ID, { activate = activate })
end

return ZengunhokyuService
