--!strict
-- 秘計の大火計。発動者から Config.luau の距離（Hikei 節の TargetRange.Daikakei）以内で一番近い大火計地域に火を放ち、
-- 地域の中の相手の上忍・首領・プレイヤー・下忍にダメージを与え、相手の部隊の兵数を減らす。
-- 威力と割合は Config.luau の Daikakei 節、兵数の減らし方は ReplicatedStorage.Shared.Daikakei にある。
-- 発動の入口と使用記録は HikeiService にある。効果は一度きりで、時間の残る効果は持たない。
-- 範囲を焼く所（yaku。範囲・使った軍・撃破を数えるプレイヤーを渡す）は、秘計を使わずに呼べる。段の火をつける所（#702。
-- HiTsukeService）も同じ関数で焼く。
--
-- - 近くに大火計地域が無ければ発動できず（NoTarget）、枚は未使用のまま残る。地域の中に相手がいなくても発動する。
--   道の障壁の通れる範囲と重ならない地域（誰も入れない地域）は選ばない（HaichiService.nearestDaikakeiChiiki。#124 の暫定 C）
-- - 地域の中かは、地域の目印のパーツの中心・向き・大きさで水平だけを見る
-- - 上忍と首領は、威力を防御で軽減したダメージを受ける（被ダメージの受け口 JoninService.damage。反応は無い）。
--   発動者がプレイヤーなら、倒した上忍と首領は受け口が発動者の撃破数に数える
-- - 部隊は兵数を減らす（ButaiService.changeHeisu）。潜んでいる伏兵部隊も地域の中にいれば焼く。
--   減った兵数は拠点の耐久にも数える（ButaiService.heisuLost を KyotenService が受ける）。
--   割合は、個体として出ていない分（兵数 − 個体の数。GeninKotaiService.countOf）に掛ける。個体は下のダメージで1体ずつ倒し、
--   倒れた個体が兵数を1ずつ減らす（同じ下忍を二重に数えない）
-- - プレイヤー（敵軍が使ったとき）は、被ダメージの窓口でガードできない吹き飛びの攻撃を受ける
-- - 相手の軍の下忍の体（下忍の個体。味方軍が使ったときは窓口で出した敵も）は、威力のダメージを受ける
--   （EnemyService.getTargets に相手の軍を渡して引く。敵軍が使えば味方軍の下忍の個体にも当たる）。
--   発動者がプレイヤーなら、とどめを発動者の撃破に数える（発動者がプレイヤーでなければ、誰の撃破にもしない）
-- - 発動者がプレイヤーなら、減らした兵数を撃破数に足す。そのうち救援が要る味方軍の拠点の中の部隊の分は、救援数にも足す
--   （KyotenService.kyuenGekihaKa を兵数を減らす前に引く。#151 の PM判断 2026-10-29 11:45）。倒した上忍・首領と下忍の個体の
--   救援数は、撃破の知らせで KyotenService が数える（個体の分は兵数の割合に入れないので、二重に数えない）
-- - 同じ軍は対象にしない（味方を巻き込まない）
-- - 地域の中に、炎の仮の見た目を FireTime 秒だけ出す
-- - 敵軍が使うと、発動（知らせ）から効果まで予兆の秒を挟み、その間は地域の地面の枠が点滅する（#269。yokoku。秒は
--   Config.luau の Hikei 節の TekiYochoByo）。効果の対象は、予兆の後に地域の中にいる相手

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Daikakei = require(ReplicatedStorage.Shared.Daikakei)
local Ground = require(ReplicatedStorage.Shared.Ground)
local Gun = require(ReplicatedStorage.Shared.Gun)
local Hikei = require(ReplicatedStorage.Shared.Hikei)
local HikeiNoticeBunrui = require(ReplicatedStorage.Shared.HikeiNoticeBunrui)
local Jonin = require(ReplicatedStorage.Shared.Jonin)
local Mejirushi = require(ReplicatedStorage.Shared.Mejirushi)
local Stats = require(ReplicatedStorage.Shared.Stats)
local ButaiService = require(script.Parent.ButaiService)
local DamageService = require(script.Parent.DamageService)
local EnemyService = require(script.Parent.EnemyService)
local GeninKotaiService = require(script.Parent.GeninKotaiService)
local HaichiService = require(script.Parent.HaichiService)
local HikeiService = require(script.Parent.HikeiService)
local JoninService = require(script.Parent.JoninService)
local KyotenService = require(script.Parent.KyotenService)
local PlayerService = require(script.Parent.PlayerService)
local StageService = require(script.Parent.StageService)

local DaikakeiService = {}

-- 焼く範囲（水平の四角。真ん中と向きは cframe、大きさは size の X・Z）。大火計地域（HaichiService.LoadedDaikakei）もこの形。
-- id は炎の Model の名前
export type Hani = { id: string, cframe: CFrame, size: Vector3 }

local HIKEI_ID = "Daikakei"

-- 炎の数を決める、炎1つあたりの地域の広さ（平方スタッド）と、炎の数の下限と上限
local AREA_PER_FIRE = 300
local MIN_FIRES = 6
local MAX_FIRES = 24
-- 地域に敷く焦げ跡の色と、炎の塊の色
local GROUND_COLOR = Color3.fromRGB(255, 110, 40)
local FLAME_COLORS = {
	Color3.fromRGB(255, 90, 30),
	Color3.fromRGB(255, 160, 40),
	Color3.fromRGB(255, 220, 90),
}

-- 地域の中か（水平だけを見る）
local function insideOf(chiiki: Hani, x: number, z: number): boolean
	local offset = chiiki.cframe:PointToObjectSpace(Vector3.new(x, chiiki.cframe.Position.Y, z))
	return Mejirushi.insideBounds(offset.X, offset.Z, chiiki.size.X, chiiki.size.Z)
end

-- 水平の位置 (x, z) が大火計地域の中か。発動で焼く相手を選ぶのと同じ判定（秘計の判断が地域の中の相手を数える）
function DaikakeiService.contains(chiiki: HaichiService.LoadedDaikakei, x: number, z: number): boolean
	return insideOf(chiiki, x, z)
end

local function flamePart(position: Vector3, size: number, parent: Instance)
	local part = Instance.new("Part")
	part.Name = "Flame"
	part.Shape = Enum.PartType.Ball
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Material = Enum.Material.Neon
	part.Transparency = 0.4
	part.Color = FLAME_COLORS[math.random(1, #FLAME_COLORS)]
	part.Size = Vector3.new(size, size, size)
	part.Position = position
	local fire = Instance.new("Fire")
	fire.Size = size * 2
	fire.Heat = 12
	fire.Parent = part
	part.Parent = parent
end

-- 地域の中に炎を散らし、地面を赤く塗る。FireTime 秒で消す
local function showFire(chiiki: Hani)
	local model = Instance.new("Model")
	model.Name = chiiki.id
	local center = chiiki.cframe.Position
	local groundY = Ground.heightAt(center.X, center.Z) or center.Y
	local slab = Instance.new("Part")
	slab.Name = "Yake"
	slab.Anchored = true
	slab.CanCollide = false
	slab.CanTouch = false
	slab.CanQuery = false
	slab.CastShadow = false
	slab.Material = Enum.Material.Neon
	slab.Color = GROUND_COLOR
	slab.Transparency = 0.6
	slab.Size = Vector3.new(chiiki.size.X, 0.4, chiiki.size.Z)
	slab.CFrame = CFrame.new(center.X, groundY + 0.3, center.Z) * chiiki.cframe.Rotation
	slab.Parent = model
	local count = math.clamp(math.floor(chiiki.size.X * chiiki.size.Z / AREA_PER_FIRE), MIN_FIRES, MAX_FIRES)
	for _ = 1, count do
		local localX = (math.random() - 0.5) * chiiki.size.X
		local localZ = (math.random() - 0.5) * chiiki.size.Z
		local world = chiiki.cframe:PointToWorldSpace(Vector3.new(localX, 0, localZ))
		local y = Ground.heightAt(world.X, world.Z) or groundY
		local size = 3 + math.random() * 3
		flamePart(Vector3.new(world.X, y + size / 2, world.Z), size, model)
	end
	model.Parent = HikeiService.folderOf(HIKEI_ID)
	Debris:AddItem(model, Config.Daikakei.FireTime)
end

-- 使う地域。名指し（窮地。#665。Context の meizashi）があれば距離を見ずにその地域、無ければ一番近い地域
local function chiikiWoErabu(context: HikeiService.Context): HaichiService.LoadedDaikakei?
	local meizashi = context.meizashi
	if meizashi then
		return HaichiService.daikakeiChiikiOf(meizashi)
	end
	return HaichiService.nearestDaikakeiChiiki(context.position)
end

-- 範囲 chiiki の中の、軍 gun の相手を 1 度だけ焼き、炎を出す（枚・知らせ・予兆は見ない）。player を渡すと、倒した数をその
-- プレイヤーの撃破に数える。eikyo は、効果を受けたプレイヤーの記録（秘計の知らせ。省くと残さない）
function DaikakeiService.yaku(chiiki: Hani, gun: Gun.Gun, player: Player?, eikyo: HikeiService.Eikyo?)
	local opponent = Gun.opponentOf(gun)
	local power = Config.Daikakei.Power
	local kills = 0
	local kyuenKills = 0

	for _, jonin in JoninService.list() do
		if
			jonin.gun == opponent
			and not Jonin.isDefeated(jonin)
			and insideOf(chiiki, jonin.position.x, jonin.position.z)
		then
			-- 倒した上忍と首領は、受け口が発動者の撃破数に数える
			JoninService.damage(jonin.id, power, player, nil, "Sonota:Daikakei")
		end
	end

	for _, butai in ButaiService.list() do
		if butai.gun == opponent and insideOf(chiiki, butai.position.x, butai.position.z) then
			local loss = Daikakei.heisuLoss(butai.heisu - GeninKotaiService.countOf(butai.id))
			-- 救援数に数えるかは、兵数を減らす前に見る（倒す前の攻める軍で見る）
			local kyuen = loss > 0 and player ~= nil and KyotenService.kyuenGekihaKa(butai.gun, butai.position)
			if loss > 0 and ButaiService.changeHeisu(butai.id, -loss) then
				kills += loss
				if kyuen then
					kyuenKills += loss
				end
			end
		end
	end

	-- 効果を直接受けたプレイヤーを知らせる（秘計の知らせの分類の元データ。#144）
	if eikyo then
		eikyo.hokoku = true
	end
	if opponent == "Mikatagun" then
		for _, member in StageService.getMembers() do
			local character = member.Character
			local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if root and insideOf(chiiki, root.Position.X, root.Position.Z) then
				local kekka = DamageService.damage(member, {
					origin = root.Position,
					power = power,
					reaction = "Knockback",
					guardable = false,
				})
				-- 「受けた」と知らせるのは、実際に傷ついた・吹き飛んだ人だけ（地域の中にいても、再出撃の保護などの無敵で
				-- かからなかった人には知らせない。#144 の PM判断 2026-11-15 09:45）
				if eikyo and HikeiNoticeBunrui.kakattaOf(kekka) then
					eikyo.uketa[tostring(member.UserId)] = true
				end
			end
		end
	end

	local amount = Stats.damage(1, power, 0)
	for _, target in EnemyService.getTargets(opponent) do
		local position: Vector3 = target.position
		if insideOf(chiiki, position.X, position.Z) then
			EnemyService.damage(target.ref, amount, player, nil)
		end
	end

	if player and kills > 0 then
		PlayerService.addGekihasu(player, kills)
	end
	if player and kyuenKills > 0 then
		PlayerService.addKyuensu(player, kyuenKills)
	end
	showFire(chiiki)
end

local function activate(context: HikeiService.Context): (boolean, Hikei.UseFailure?)
	local chiiki = chiikiWoErabu(context)
	if not chiiki then
		return false, "NoTarget"
	end
	DaikakeiService.yaku(chiiki, context.gun, context.player, context.eikyo)
	return true, nil
end

-- 予兆（#269。敵軍の大火計）。発動と同じ地域を選び、地域の ID の Attribute（Yocho_<地域 ID>）に予兆の終わる時刻
-- （workspace:GetServerTimeNow()）を書く。クライアントの地面の枠（HikeiMejirushiController）がその時刻まで点滅する。
-- 選ぶ地域が無ければ発動と同じく NoTarget
local function yokoku(context: HikeiService.Context, byo: number): (boolean, Hikei.UseFailure?)
	local chiiki = chiikiWoErabu(context)
	if not chiiki then
		return false, "NoTarget"
	end
	HikeiService.folderOf(HIKEI_ID):SetAttribute(`Yocho_{chiiki.id}`, workspace:GetServerTimeNow() + byo)
	return true, nil
end

function DaikakeiService.start()
	HikeiService.register(HIKEI_ID, { activate = activate, yokoku = yokoku })
	-- 予兆の Attribute を書くフォルダを先に作っておく（クライアントが開始から見張れるように）
	HikeiService.folderOf(HIKEI_ID)
end

return DaikakeiService
