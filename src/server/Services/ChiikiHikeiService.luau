--!strict
-- 地域で使う秘計（#275。敵の罠の落石と爆破罠）。HikeiService.useAt に大火計地域の ID を渡した時だけ、ふだんの処理の代わりに
-- ここが効く（HikeiService.registerChiiki）。予兆（地域の枠の点滅）と発動の知らせは HikeiService の入口のまま。
-- 罠ごとの処理は書かない（どの罠の地域でも同じ形で効く。表は ReplicatedStorage.Shared.Wana）。
--
-- - 落石: 道を塞がない。地域の中へ石を Config.luau の Wana 節の IshiKazu 個落とし（見た目だけ。当たり判定なし）、落ちた時に
--   地域の中の相手（上忍・首領・操作キャラ・下忍の個体）に IshiPower のダメージ、相手の部隊の兵数（個体で出ていない分）を
--   IshiHeisuRate の割合で減らす。兵站線・移動は止めない
-- - 爆破罠: 地域の中心で爆ぜる。拠点の耐久を待たず、地域の中の相手に爆破罠の威力（Config.luau の Bakuhawana 節）で当て、
--   部隊の兵数を爆破罠と同じ割合（Bakuhawana.heisuLoss）で減らす。現地の演出は爆破罠と同じ知らせ（Remotes.NotifyBakuhatsu）で、
--   輪は地域の大きさ
-- - 発動者は罠（プレイヤーでない）なので、撃破数・救援数には数えない
-- - プレイヤーの落石・爆破罠（地域を渡さない発動）は今までどおり RakusekiService・BakuhawanaService が効かせる

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local BakuhatsuEnshutsu = require(ReplicatedStorage.Shared.BakuhatsuEnshutsu)
local Bakuhawana = require(ReplicatedStorage.Shared.Bakuhawana)
local Config = require(ReplicatedStorage.Shared.Config)
local Ground = require(ReplicatedStorage.Shared.Ground)
local Gun = require(ReplicatedStorage.Shared.Gun)
local Hikei = require(ReplicatedStorage.Shared.Hikei)
local Jonin = require(ReplicatedStorage.Shared.Jonin)
local Stats = require(ReplicatedStorage.Shared.Stats)
local Wana = require(ReplicatedStorage.Shared.Wana)
local ButaiService = require(script.Parent.ButaiService)
local DamageService = require(script.Parent.DamageService)
local EnemyService = require(script.Parent.EnemyService)
local GeninKotaiService = require(script.Parent.GeninKotaiService)
local HaichiService = require(script.Parent.HaichiService)
local HikeiService = require(script.Parent.HikeiService)
local JoninService = require(script.Parent.JoninService)
local StageService = require(script.Parent.StageService)

local ChiikiHikeiService = {}

-- 石が空から地面まで落ちる高さと秒
local ISHI_TAKASA = 45
local ISHI_BYO = Wana.atariOkureOf("Rakuseki")

type Atari = {
	power: number,
	knockback: number,
	-- 部隊の兵数（個体で出ていない分）から減らす数
	heisuLoss: (heisu: number) -> number,
	moto: string,
}

local function nakaOf(chiiki: HaichiService.LoadedDaikakei): (x: number, z: number) -> boolean
	return function(x: number, z: number): boolean
		local offset = chiiki.cframe:PointToObjectSpace(Vector3.new(x, chiiki.cframe.Position.Y, z))
		return math.abs(offset.X) <= chiiki.size.X / 2 and math.abs(offset.Z) <= chiiki.size.Z / 2
	end
end

-- 地域の中の、軍 gun の相手に当てる。当てた数（上忍・首領・操作キャラ・個体・部隊）を返す
local function ateru(gun: Gun.Gun, chiiki: HaichiService.LoadedDaikakei, atari: Atari): number
	if StageService.getPhase() ~= "Battle" then
		return 0
	end
	local opponent = Gun.opponentOf(gun)
	local naka = nakaOf(chiiki)
	local center = chiiki.cframe.Position
	local kazu = 0
	for _, jonin in JoninService.list() do
		if jonin.gun == opponent and not Jonin.isDefeated(jonin) and naka(jonin.position.x, jonin.position.z) then
			JoninService.damage(jonin.id, atari.power, nil, {
				reaction = "Knockback" :: Config.Reaction,
				origin = center,
				force = atari.knockback,
				kogeki = "Hikei",
			}, atari.moto)
			kazu += 1
		end
	end
	for _, butai in ButaiService.list() do
		if butai.gun == opponent and butai.heisu > 0 and naka(butai.position.x, butai.position.z) then
			local loss = atari.heisuLoss(butai.heisu - GeninKotaiService.countOf(butai.id))
			if loss > 0 and ButaiService.changeHeisu(butai.id, -loss, true) then
				kazu += 1
			end
		end
	end
	if opponent == "Mikatagun" then
		for _, member in StageService.getMembers() do
			local character = member.Character
			local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if root and naka(root.Position.X, root.Position.Z) then
				DamageService.damage(member, {
					origin = center,
					power = atari.power,
					reaction = "Knockback",
					guardable = false,
				})
				kazu += 1
			end
		end
	end
	local amount = Stats.damage(1, atari.power, 0)
	for _, target in EnemyService.getTargets(opponent) do
		local position: Vector3 = target.position
		if naka(position.X, position.Z) then
			EnemyService.damage(target.ref, amount, nil, {
				reaction = "Knockback",
				origin = center,
				force = atari.knockback,
			}, true)
			kazu += 1
		end
	end
	return kazu
end

-- 地域の中のでたらめな点
local function tenOf(chiiki: HaichiService.LoadedDaikakei, random: Random): Vector3
	local x = (random:NextNumber() - 0.5) * chiiki.size.X * 0.9
	local z = (random:NextNumber() - 0.5) * chiiki.size.Z * 0.9
	local point = chiiki.cframe:PointToWorldSpace(Vector3.new(x, 0, z))
	return Vector3.new(point.X, Ground.heightAt(point.X, point.Z) or chiiki.cframe.Position.Y, point.Z)
end

-- 石を落とす見た目（当たり判定なし。少し後に消える）
local function otosuIshi(chiiki: HaichiService.LoadedDaikakei, kazu: number)
	local folder = HikeiService.folderOf("Rakuseki")
	local random = Random.new()
	for index = 1, kazu do
		local ten = tenOf(chiiki, random)
		local size = 3 + random:NextNumber() * 3
		local ishi = Instance.new("Part")
		ishi.Name = `WanaIshi{index}`
		ishi.Shape = Enum.PartType.Ball
		ishi.Size = Vector3.one * size
		ishi.Material = Enum.Material.Slate
		ishi.Color = Color3.fromRGB(96, 90, 84)
		ishi.Anchored = true
		ishi.CanCollide = false
		ishi.CanQuery = false
		ishi.CanTouch = false
		ishi.CastShadow = true
		ishi.Position = ten + Vector3.new(0, ISHI_TAKASA + random:NextNumber() * 10, 0)
		ishi:AddTag(Ground.IGNORE_TAG)
		ishi.Parent = folder
		local tween = TweenService:Create(
			ishi,
			TweenInfo.new(ISHI_BYO, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ Position = ten + Vector3.new(0, size / 2, 0) }
		)
		tween:Play()
		Debris:AddItem(ishi, ISHI_BYO + 2.5)
	end
end

local function chiikiOf(context: HikeiService.Context): HaichiService.LoadedDaikakei?
	local id = context.chiiki
	return if id then HaichiService.daikakeiChiikiOf(id) else nil
end

local function rakuseki(context: HikeiService.Context): (boolean, Hikei.UseFailure?)
	local chiiki = chiikiOf(context)
	if not chiiki then
		return false, "NoTarget"
	end
	local p = Config.Wana
	otosuIshi(chiiki, p.IshiKazu)
	task.delay(ISHI_BYO, function()
		ateru(context.gun, chiiki, {
			power = p.IshiPower,
			knockback = Config.Bakuhawana.Knockback,
			heisuLoss = function(heisu: number): number
				return if heisu > 0 then math.min(math.ceil(heisu * p.IshiHeisuRate), heisu) else 0
			end,
			moto = "Sonota:WanaRakuseki",
		})
	end)
	return true, nil
end

local enshutsuRemote: RemoteEvent? = nil

local function bakuhawana(context: HikeiService.Context): (boolean, Hikei.UseFailure?)
	local chiiki = chiikiOf(context)
	if not chiiki then
		return false, "NoTarget"
	end
	ateru(context.gun, chiiki, {
		power = Config.Bakuhawana.Power,
		knockback = Config.Bakuhawana.Knockback,
		heisuLoss = function(heisu: number): number
			return Bakuhawana.heisuLoss(heisu)
		end,
		moto = "Sonota:WanaBakuha",
	})
	local center = chiiki.cframe.Position
	local remote = enshutsuRemote
	if remote then
		local bakuhatsu: BakuhatsuEnshutsu.Bakuhatsu = {
			kyoten = chiiki.id,
			x = center.X,
			y = Ground.heightAt(center.X, center.Z) or center.Y,
			z = center.Z,
			hankei = BakuhatsuEnshutsu.hankeiOf(chiiki.size.X, chiiki.size.Z),
		}
		for _, member in StageService.getMembers() do
			remote:FireClient(member, bakuhatsu)
		end
	end
	return true, nil
end

function ChiikiHikeiService.start()
	enshutsuRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("NotifyBakuhatsu") :: RemoteEvent
	HikeiService.registerChiiki("Rakuseki", { activate = rakuseki })
	HikeiService.registerChiiki("Bakuhawana", { activate = bakuhawana })
end

return ChiikiHikeiService
