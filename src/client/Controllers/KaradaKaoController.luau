--!strict
-- 骨の体の顔を少し上げる（本人の 2026-11-03。理由と計算は ReplicatedStorage.Shared.KaradaKao、値は Config.luau の Appearance 節の BoneKaoAge）。
--
-- - 1 本のアニメーションは骨ごとに切れないので、物理を進める前（PreSimulation。Animator が Transform を書いた後）に頭の骨の
--   Transform を書き換える。Transform は複製されないので、プレイヤーのキャラクターと上忍の個体を全員の画面で書く
-- - 寝ている体（ダウン・吹き飛び・倒れた体）は上げない
-- - 瞳術の型は KusariController が頭を伏せて前へ向けるので、その間は上げない
-- - Animator がそのコマの Transform を書かなかったときは書き足さない（回転が積み重ならないように）
-- - R15 の体と、BoneKaoAge に無いキャラクターは何もしない

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local KaradaKao = require(ReplicatedStorage.Shared.KaradaKao)
local Kata = require(ReplicatedStorage.Shared.Kata)
local Kusari = require(ReplicatedStorage.Shared.Kusari)

local HoneKaki = require(script.Parent.Parent.HoneKaki)
local TaikiController = require(script.Parent.TaikiController)

local KaradaKaoController = {}

local KOTAI_FOLDER = "JoninKotai"
-- 型の判定の時刻の、個体の Attribute（JoninKotaiService）
local HANTEI_ATTRIBUTE = "KataHanteiAt"
-- 型の終わりの時刻の、個体の Attribute（JoninKotaiService。やめた型は nil）
local OWARI_ATTRIBUTE = "KataOwariAt"
-- 頭の骨の名前
local ATAMA_BONE = "Head"
-- 頭の骨がまだ届いていない体を探し直す秒
local SAGASU_KANKAKU = 1

type Entry = {
	atama: Bone?,
	nextTry: number,
	omomi: number,
	kaita: CFrame?,
}

local entries: { [Model]: Entry } = setmetatable({}, { __mode = "k" }) :: any

-- 今、瞳術の型を出している個体か
local function hitomiNoMaKa(model: Model): boolean
	local kataId = model:GetAttribute(Kusari.KATA)
	if model:GetAttribute(Kusari.AT) == nil or type(kataId) ~= "string" then
		return false
	end
	local entry = Kata.get(kataId)
	return entry ~= nil and entry.def.Hitomi ~= nil
end

local function kakiKae(model: Model, characterId: string, now: number, dt: number)
	local kakudo = KaradaKao.kakudoOf(characterId)
	if kakudo == 0 then
		return
	end
	local entry = entries[model]
	if not entry then
		entry = { nextTry = 0, omomi = 0 }
		entries[model] = entry
	end
	local current = entry :: Entry
	if not current.atama and now >= current.nextTry then
		current.nextTry = now + SAGASU_KANKAKU
		local found = model:FindFirstChild(ATAMA_BONE, true)
		current.atama = if found and found:IsA("Bone") then found else nil
	end
	local atama = current.atama
	if not atama then
		return
	end
	-- 打つ瞬間から型の終わりまでは顔を前へ向ける（#108）。振りかぶりの上向きはそのまま。飛んでいる間と倒れている間（固定された体）は向けない
	local root = model:FindFirstChild("HumanoidRootPart")
	local uchi = if root
			and root:IsA("BasePart")
			and not root.Anchored
		then KaradaKao.uchiOf(
			characterId,
			workspace:GetServerTimeNow(),
			model:GetAttribute(HANTEI_ATTRIBUTE),
			model:GetAttribute(OWARI_ATTRIBUTE)
		)
		else 0
	local mokuhyo = if hitomiNoMaKa(model) then 0 else KaradaKao.tachiOf(atama.TransformedWorldCFrame.YVector.Y)
	-- 待機の姿は頭の向きを含むので、その分だけ弱める（TaikiController）。前へ向ける間も足さない
	mokuhyo *= (1 - TaikiController.omomiOf(model)) * (1 - uchi)
	current.omomi = KaradaKao.yoseOf(current.omomi, mokuhyo, dt)
	if (current.omomi <= 0 and uchi <= 0) or atama.Transform == current.kaita then
		return
	end
	if current.omomi > 0 then
		atama.Transform *= CFrame.Angles(kakudo * current.omomi, 0, 0)
	end
	local kubi = atama.Parent
	if uchi > 0 and root and kubi and kubi:IsA("Bone") then
		local oya = kubi.TransformedWorldCFrame
		local kao = -(oya * atama.CFrame * atama.Transform).ZVector
		local look = (root :: BasePart).CFrame.LookVector
		local fuse = math.rad(Config.Appearance.BoneKaoUchi.Fuse)
		local mae = (Vector3.new(look.X, 0, look.Z).Unit * math.cos(fuse) - Vector3.yAxis * math.sin(fuse)).Unit
		HoneKaki.mawasu(atama, oya, CFrame.new():Lerp(HoneKaki.mukeruKaiten(kao, mae), uchi))
	end
	current.kaita = atama.Transform
end

local function characterIdOf(character: Model, player: Player): string?
	for _, source in { character, player } :: { Instance } do
		local id = source:GetAttribute("CharacterId")
		if type(id) == "string" then
			return id
		end
	end
	return nil
end

function KaradaKaoController.start()
	RunService.PreSimulation:Connect(function(dt: number)
		local now = os.clock()
		for _, player in Players:GetPlayers() do
			local character = player.Character
			local characterId = if character then characterIdOf(character, player) else nil
			if character and characterId then
				kakiKae(character, characterId, now, dt)
			end
		end
		local folder = workspace:FindFirstChild(KOTAI_FOLDER)
		if folder then
			for _, model in folder:GetChildren() do
				local characterId = model:GetAttribute("CharacterId")
				if model:IsA("Model") and type(characterId) == "string" then
					kakiKae(model, characterId, now, dt)
				end
			end
		end
	end)
end

return KaradaKaoController
