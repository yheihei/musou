--!strict
-- 橋の封鎖（段の欄 hashiTome。#674）で橋の口に置く物。いつ置いて外すかと、はみ出した人を移すのは HashiService、置く所の計算は
-- ReplicatedStorage.Shared.HashiOchi の tomeOf、値は Config.luau の HashiOchi 節の Tome。
--
-- - 止めるのは見えない板 1 枚で、当たりの組は ShogaiPlayer（プレイヤーだけがぶつかり、将・兵・敵は通る）
-- - 見えるのは、今ある陣の小物（Iga3Komono の俵・逆茂木・篝火）と、真ん中の口に渡す縄。当たりは無い。橋の Model とは別の
--   Folder（workspace.HashiTome）に入れるので、橋が落ちる処理（部品の透明・シーンの Kuzusu）に混ざらない
-- - Folder ごと、地面の高さの計算（Ground）から外す

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Ground = require(ReplicatedStorage.Shared.Ground)
local HashiOchi = require(ReplicatedStorage.Shared.HashiOchi)
local CollisionGroups = require(script.Parent.CollisionGroups)
local Vfx = require(script.Parent.Combat.Vfx)

local HashiTome = {}

HashiTome.FOLDER = "HashiTome"
local MITAME = "Mitame"
-- 部品の並びを作る乱数の種（同じ見た目にする）
local TANE = 674

-- 小物を組む。枠の原点は板の真ん中で、u は縁に沿った向き
local function kazariWoKumu(tome: HashiOchi.Tome, naka: Vector3): Instance
	-- 部品の表は重いので、使う時に読む
	local Iga2ShinShiro = require(ReplicatedStorage.Shared.Iga2ShinShiro) :: any
	local Iga3Komono = require(ReplicatedStorage.Shared.Iga3Komono)
	local Iga3Shiro = require(ReplicatedStorage.Shared.Iga3Shiro)
	local Kumitate = require(ReplicatedStorage.Shared.Iga2ShinShiroKumitate)
	local D = Iga2ShinShiro.dogu
	local def = Config.HashiOchi.Tome
	local k = D.kumiOf({ kukakuSizeX = 0, kukakuSizeZ = 0, kyoten = {}, tsunagari = {}, mon = {}, gun = {} }, TANE)
	k.honoo = { Dogu = 0 }
	k.akari = {}
	local yaw = math.deg(math.atan2(-tome.uz, tome.ux))
	for index, item in def.Dogu do
		local dogu = Iga3Komono.DOGU[item.Na]
		if not dogu then
			warn(`[HashiTome] 小物 {item.Na} が Iga3Komono に無い`)
			continue
		end
		for _, gawa in { -1, 1 } do
			local yoko = item.Yoko * gawa
			local group = `Dogu{index}{if gawa < 0 then "A" else "B"}`
			dogu.tsukuru(D.wakuOf(k, group, tome.ux * yoko, tome.uz * yoko, yaw), true)
		end
	end
	local waku = D.wakuOf(k, "Nawa", 0, 0, yaw)
	local kui, nawa, hankei = def.Kui, def.Nawa, def.Kuchi / 2
	for _, gawa in { -1, 1 } do
		D.tate(waku, "Kui", hankei * gawa, 0, 0, kui.Futosa, kui.Takasa, D.IRO.KI_KOI, "Wood")
		for _, takasa in nawa.Takasa do
			-- 縄は真ん中でたるむ
			D.bo(
				waku,
				"Nawa",
				hankei * gawa,
				takasa,
				0,
				0,
				takasa - nawa.Tarumi,
				0,
				nawa.Futosa,
				{ 164, 136, 84 },
				"Fabric",
				"Cylinder"
			)
		end
	end
	for _, buhin in k.list do
		buhin.materialVariant = Iga3Shiro.moyoOf(buhin)
	end
	local folder = Kumitate.kumu(
		{
			Instance = Instance,
			Vector3 = Vector3,
			Vector2 = Vector2,
			CFrame = CFrame,
			Color3 = Color3,
			Enum = Enum,
			NumberRange = NumberRange,
			NumberSequence = NumberSequence,
			NumberSequenceKeypoint = NumberSequenceKeypoint,
			ColorSequence = ColorSequence,
			ColorSequenceKeypoint = ColorSequenceKeypoint,
		} :: any,
		{
			FOLDER = MITAME,
			MARK = "HashiTomeMitame",
			VERSION = "1",
			HIRATAI = Iga2ShinShiro.HIRATAI,
			takasaOf = Iga2ShinShiro.takasaOf,
		},
		k.list,
		naka.X,
		naka.Y,
		naka.Z
	)
	return folder
end

-- 橋の口 tome に、板と小物を置く。置いた Folder を返す（消せば外れる）
function HashiTome.oku(tome: HashiOchi.Tome): Folder
	local def = Config.HashiOchi.Tome
	-- 板は縁から橋の側へ厚みの分だけ入る（向こう岸の人は縁の外で止まる）
	local x, z = tome.x - tome.nx * def.Atsusa / 2, tome.z - tome.nz * def.Atsusa / 2
	local y = Ground.heightAt(x, z) or 0
	local folder = Instance.new("Folder")
	folder.Name = HashiTome.FOLDER
	CollectionService:AddTag(folder, Ground.IGNORE_TAG)
	local ita = Instance.new("Part")
	ita.Name = "Ita"
	ita.Anchored = true
	ita.CanCollide = true
	ita.CanTouch = false
	ita.CanQuery = true
	ita.CastShadow = false
	ita.Transparency = 1
	ita.CollisionGroup = CollisionGroups.SHOGAI_PLAYER
	ita.Size = Vector3.new(tome.haba + def.Kasane * 2, def.Shita + def.Takasa, def.Atsusa)
	ita.CFrame = CFrame.fromMatrix(
		Vector3.new(x, y + (def.Takasa - def.Shita) / 2, z),
		Vector3.new(tome.ux, 0, tome.uz),
		Vector3.yAxis
	)
	ita.Parent = folder
	-- 見た目を組めなくても、板だけは置く
	local ok, kekka = pcall(kazariWoKumu, tome, Vector3.new(x, y, z))
	if ok then
		(kekka :: Instance).Parent = folder
	else
		warn(`[HashiTome] 小物を組めなかった: {kekka}`)
	end
	folder.Parent = workspace
	for index = 1, def.Kemuri do
		local yoko = ((index - 0.5) / def.Kemuri - 0.5) * tome.haba
		Vfx.smoke(Vector3.new(x + tome.ux * yoko, y + 1.5, z + tome.uz * yoko))
	end
	return folder
end

return HashiTome
