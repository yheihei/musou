--!strict
-- キャラクターの物理の衝突のグループ。NPC の個体（両軍の下忍の個体と窓口で出した敵、両軍の上忍と首領の個体）は、
-- 体ではプレイヤーにもほかの個体にもぶつからない。
-- 個体は近づいて攻撃するだけで、体で押したり上に乗ったりしない。ぶつかると、個体がプレイヤーや個体の上に積み重なり、
-- プレイヤーが囲まれて動けなくなるため。攻撃の当たりは物理でなく計算（HitShape）で決めるので、ぶつからなくても当たる。
--
-- - グループはプレイヤーのキャラクター（Player）、敵軍の個体（Enemy）、味方軍の個体（Mikatagun）。
--   地面や建物（Default）とはどれもぶつかる
-- - プレイヤーどうしはぶつかる
-- - キャラクターに後から足した部品（武器、見た目の差し替え）も同じグループにする
-- - 秘計の落石の岩（Rakuseki）は、プレイヤーと、軍に関係なく両軍の下忍と上忍と首領の個体を止める（#114 の PM判断
--   2026-10-24「落石は味方軍も通り抜けない」。見えている岩は誰もすり抜けない）。前は使った軍の個体を通す2つのグループ
--   （RakusekiTekigun・RakusekiMikatagun）に分けていた。兵站線を切るのは今までどおり相手の軍だけ（RakusekiService）

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PhysicsService = game:GetService("PhysicsService")

local Gun = require(ReplicatedStorage.Shared.Gun)

local CollisionGroups = {}

CollisionGroups.PLAYER = "Player"
CollisionGroups.ENEMY = "Enemy"
CollisionGroups.MIKATAGUN = "Mikatagun"
CollisionGroups.RAKUSEKI = "Rakuseki"
-- 障害物の当たり（ShogaiService）。Shogai はプレイヤーと両軍の個体を、ShogaiPlayer はプレイヤーだけを止める。
-- どちらも既定のグループ（Default）とはぶつからない（グループを指定しない地面の光線 Ground に当たらない）
CollisionGroups.SHOGAI = "Shogai"
CollisionGroups.SHOGAI_PLAYER = "ShogaiPlayer"
-- 両軍の個体だけを止め、プレイヤーを通す当たり（SHOGAI_PLAYER の逆。MonService のプレイヤーだけが通れる門。#694）。既定の
-- グループとはぶつからない
CollisionGroups.SHOGAI_KOTAI = "ShogaiKotai"

local registered = false

-- グループを登録し、ぶつかる組み合わせを決める。2回目からは何もしない
function CollisionGroups.setup()
	if registered then
		return
	end
	registered = true
	for _, name in
		{
			CollisionGroups.PLAYER,
			CollisionGroups.ENEMY,
			CollisionGroups.MIKATAGUN,
			CollisionGroups.RAKUSEKI,
			CollisionGroups.SHOGAI,
			CollisionGroups.SHOGAI_PLAYER,
			CollisionGroups.SHOGAI_KOTAI,
		}
	do
		if not PhysicsService:IsCollisionGroupRegistered(name) then
			PhysicsService:RegisterCollisionGroup(name)
		end
	end
	-- 個体は、プレイヤーにも、軍に関係なくほかの個体にもぶつからない
	for _, kotai in { CollisionGroups.ENEMY, CollisionGroups.MIKATAGUN } do
		PhysicsService:CollisionGroupSetCollidable(kotai, CollisionGroups.PLAYER, false)
		PhysicsService:CollisionGroupSetCollidable(kotai, CollisionGroups.ENEMY, false)
		PhysicsService:CollisionGroupSetCollidable(kotai, CollisionGroups.MIKATAGUN, false)
	end
	-- 落石の岩は、プレイヤーと両軍の個体を止める
	for _, group in { CollisionGroups.PLAYER, CollisionGroups.ENEMY, CollisionGroups.MIKATAGUN } do
		PhysicsService:CollisionGroupSetCollidable(CollisionGroups.RAKUSEKI, group, true)
	end
	-- 障害物の当たりは、止める相手とだけぶつかる
	for _, shogai in { CollisionGroups.SHOGAI, CollisionGroups.SHOGAI_PLAYER } do
		for _, other in
			{
				"Default",
				CollisionGroups.ENEMY,
				CollisionGroups.MIKATAGUN,
				CollisionGroups.RAKUSEKI,
				CollisionGroups.SHOGAI,
				CollisionGroups.SHOGAI_PLAYER,
			}
		do
			PhysicsService:CollisionGroupSetCollidable(shogai, other, false)
		end
		PhysicsService:CollisionGroupSetCollidable(shogai, CollisionGroups.PLAYER, true)
	end
	for _, kotai in { CollisionGroups.ENEMY, CollisionGroups.MIKATAGUN } do
		PhysicsService:CollisionGroupSetCollidable(CollisionGroups.SHOGAI, kotai, true)
	end
	-- 個体だけを止める当たりは、両軍の個体とだけぶつかる
	for _, other in
		{
			"Default",
			CollisionGroups.PLAYER,
			CollisionGroups.RAKUSEKI,
			CollisionGroups.SHOGAI,
			CollisionGroups.SHOGAI_PLAYER,
			CollisionGroups.SHOGAI_KOTAI,
		}
	do
		PhysicsService:CollisionGroupSetCollidable(CollisionGroups.SHOGAI_KOTAI, other, false)
	end
	for _, kotai in { CollisionGroups.ENEMY, CollisionGroups.MIKATAGUN } do
		PhysicsService:CollisionGroupSetCollidable(CollisionGroups.SHOGAI_KOTAI, kotai, true)
	end
end

-- 軍 gun の NPC の個体のグループ
function CollisionGroups.kotaiGroupOf(gun: Gun.Gun): string
	return if gun == "Tekigun" then CollisionGroups.ENEMY else CollisionGroups.MIKATAGUN
end

local function assign(instance: Instance, group: string)
	if instance:IsA("BasePart") then
		instance.CollisionGroup = group
	end
end

-- model の部品をすべて group にする。後から足した部品も同じグループにする
function CollisionGroups.apply(model: Model, group: string)
	CollisionGroups.setup()
	for _, descendant in model:GetDescendants() do
		assign(descendant, group)
	end
	model.DescendantAdded:Connect(function(descendant)
		assign(descendant, group)
	end)
end

return CollisionGroups
