--!strict
-- 骨の体（#139）のプレイヤーのキャラクターが生きたままダウンして起き上がる間、寝姿が地面に埋まらないよう、腰の骨（Hips）を
-- 持ち上げて腰を軸に頭の側を起こす（理由と量は ReplicatedStorage.Shared.KaradaDown）。
-- 骨の CFrame はクライアントの書き込みが複製されないので、自分のキャラクターだけでなく、ほかのプレイヤーの骨の体も、
-- 各クライアントが自分の画面で同じように直す。描く前（PreRender）に、腰の骨を元の CFrame に戻してモーションだけの姿を読み、
-- 寝ている度合いから量を決めて腰の骨の CFrame に重ねる。行動（キャラクターの Attribute の Action）が Down か GetUp で
-- 体力が残っている間と、倒れた体（体力 0。KaradaService の Weld の持ち上げに重ねる。#139 の PM判断 2026-10-31 13:45）を直し
-- （かける度合いは一気に変えず、Appearance 節の BoneDownYure 秒で 0 から 1 まで寄せる）、それ以外は 0 へ寄せて元の CFrame に戻す。
-- 倒れた体の HumanoidRootPart と char1 の Weld の持ち上げも、各クライアントが自分の画面で見ている HumanoidRootPart の下り幅で
-- 掛け直す（KaradaDown.shiboMochiageOf。サーバーの KaradaService も同じ計算で書くが、倒れた瞬間に HumanoidRootPart の持ち主が
-- サーバーへ移り、クライアントには Weld の値が先に届いて HumanoidRootPart の落下が遅れて届くので、2026-11-01 の Studio で
-- 倒れて 0.15 秒に体が約 1.8 浮いて見えた）。Weld の元の値は生きている体を初めて見たときに覚え、初めから倒れた体しか
-- 見ていなければサーバーの値のままにする。倒れたときの高さは、描いていない間（窓の最小化・画面のロックで PreRender が
-- 止まる）にも Heartbeat で覚える（描き始めのフレームで覚えると、HumanoidRootPart が下りきった後の高さになって持ち上げが 0 になり、
-- サーバーの Weld の持ち上げを打ち消して体が HipHeight だけ地面に沈む）。
-- R15 の体には何もしない。
-- テストプレイでは、この ModuleScript の Attribute に、自分のキャラクターの今の寝ている度合い Omomi・持ち上げ Mochiage・
-- 起こす角度 Okoshi と、行動の間の度合いの最大 OmomiSaidai（Down が始まるたびに 0 から数え直す）が残る（Client で読む）

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Appearance = require(ReplicatedStorage.Shared.Appearance)
local Karada = require(ReplicatedStorage.Shared.Karada)
local KaradaDown = require(ReplicatedStorage.Shared.KaradaDown)

local KaradaDownController = {}

type Hone = {
	part: BasePart,
	hips: Bone,
	head: Bone,
	-- 腰の骨の元の CFrame（直していないとき）
	rest: CFrame,
	-- 今、腰の骨を直しているか
	naoshi: boolean,
	-- 今かけている寝ている度合い（0〜1。KaradaDown.yoseOf で目標へ寄せる）
	omomi: number,
	-- HumanoidRootPart と char1 の Weld と、生きている体を初めて見たときのその C0。倒れた体しか見ていなければ nil
	weld: Weld?,
	weldBase: CFrame?,
	-- 倒れたのを初めて見たときの HumanoidRootPart の高さ
	taoretaY: number?,
}

-- キャラクターごとの骨。R15 の体は false（毎フレーム子孫を探さない）
local hones: { [Model]: Hone | false } = setmetatable({}, { __mode = "k" }) :: any

local function boneOf(part: BasePart, name: string): Bone?
	local bone = part:FindFirstChild(name, true)
	return if bone and bone:IsA("Bone") then bone else nil
end

-- キャラクター character の骨。R15 の体なら false、骨の体でまだ骨がそろっていなければ nil（次のフレームで探し直す）
local function honeOf(character: Model): Hone | false | nil
	local cached = hones[character]
	if cached ~= nil then
		return cached
	end
	if character:FindFirstChild("LowerTorso") then
		hones[character] = false
		return false
	end
	if not Appearance.isBoneBody(character) then
		return nil
	end
	local part = character:FindFirstChild(Karada.PART)
	if not part or not part:IsA("BasePart") then
		return nil
	end
	local hips = boneOf(part, Karada.JOINTS.Root)
	local head = boneOf(part, Karada.JOINTS.HeadBase)
	if not hips or not head then
		return nil
	end
	local hone: Hone = { part = part, hips = hips, head = head, rest = hips.CFrame, naoshi = false, omomi = 0 }
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	local weld = root and root:FindFirstChildOfClass("Weld")
	if humanoid and humanoid.Health > 0 and weld and weld.Part1 == part then
		hone.weld = weld
		hone.weldBase = weld.C0
	end
	hones[character] = hone
	return hone
end

-- 倒れた体 character の、倒れたのを初めて見たときの HumanoidRootPart の高さを覚える。覚えていればそのまま
local function oboeru(hone: Hone, character: Model): BasePart?
	local weld = hone.weld
	local root = character:FindFirstChild("HumanoidRootPart")
	if not weld or not hone.weldBase or not root or not root:IsA("BasePart") or weld.Parent ~= root then
		return nil
	end
	if hone.taoretaY == nil then
		hone.taoretaY = root.Position.Y
	end
	return root
end

-- 倒れた体 character の Weld を、自分の画面の HumanoidRootPart が倒れたときから下りた分だけ持ち上げる
local function shiboMochiage(hone: Hone, character: Model, humanoid: Humanoid)
	local root = oboeru(hone, character)
	local weld, base, taoretaY = hone.weld, hone.weldBase, hone.taoretaY
	if not root or not weld or not base or not taoretaY then
		return
	end
	weld.C0 = base + Vector3.new(0, KaradaDown.shiboMochiageOf(taoretaY, root.Position.Y, humanoid.HipHeight), 0)
end

-- 腰の骨を元に戻す
local function modosu(hone: Hone)
	if hone.naoshi then
		hone.hips.CFrame = hone.rest
		hone.naoshi = false
	end
end

-- 骨の体 hone の今の寝ている度合い omomi で、腰の骨を持ち上げて頭の側を起こす。持ち上げと角度を返す。
-- 腰の骨は元の CFrame に戻してあり、hipsPosition と muki はモーションだけの姿の腰の骨の位置と、腰の骨から頭の骨への向き
local function kakeru(hone: Hone, omomi: number, hipsPosition: Vector3, muki: Vector3): (number, number)
	local mochiage, okoshi = KaradaDown.hoseiOf(omomi)
	-- 頭の側を起こす軸は、腰から頭への水平の向きに直交する水平の向き（右手の回転で頭の側が上がる）。
	-- 立っていて水平の向きが無ければ、持ち上げるだけ
	local suihei = Vector3.new(muki.X, 0, muki.Z)
	local kaiten = CFrame.identity
	if suihei.Magnitude > 1e-3 then
		local mae = suihei.Unit
		local jiku = Vector3.new(-mae.Z, 0, mae.X)
		kaiten = CFrame.new(hipsPosition) * CFrame.fromAxisAngle(jiku, math.rad(okoshi)) * CFrame.new(-hipsPosition)
	end
	local sekai = CFrame.new(0, mochiage, 0) * kaiten
	local partCFrame = hone.part.CFrame
	hone.hips.CFrame = partCFrame:Inverse() * sekai * partCFrame * hone.rest
	hone.naoshi = true
	return mochiage, okoshi
end

-- 骨の体 hone を1フレーム直す。taisho は直す行動の間か、dt はフレームの秒数。今の度合い・持ち上げ・角度を返す
local function naosu(hone: Hone, taisho: boolean, dt: number): (number, number, number)
	-- モーションだけの姿を読む
	modosu(hone)
	local hipsPosition = hone.hips.TransformedWorldCFrame.Position
	local muki = hone.head.TransformedWorldCFrame.Position - hipsPosition
	local mokuhyo = 0
	if taisho and muki.Magnitude > 1e-3 then
		mokuhyo = KaradaDown.omomiOf(muki.Unit.Y)
	end
	hone.omomi = KaradaDown.yoseOf(hone.omomi, mokuhyo, dt)
	if hone.omomi <= 0 then
		return 0, 0, 0
	end
	local mochiage, okoshi = kakeru(hone, hone.omomi, hipsPosition, muki)
	return hone.omomi, mochiage, okoshi
end

function KaradaDownController.start()
	-- 描いていない間に倒れても、倒れたときの高さを覚える（見たことのある骨の体だけ。新しく骨を探さない）
	RunService.Heartbeat:Connect(function()
		for _, player in Players:GetPlayers() do
			local character = player.Character
			local hone = if character then hones[character] else nil
			if not character or not hone or hone.taoretaY ~= nil then
				continue
			end
			local humanoid = character:FindFirstChildOfClass("Humanoid")
			if humanoid and humanoid.Health <= 0 then
				oboeru(hone, character)
			end
		end
	end)
	local saidai = 0
	local maeAction: string? = nil
	RunService.PreRender:Connect(function(dt: number)
		for _, player in Players:GetPlayers() do
			local character = player.Character
			if not character then
				continue
			end
			local hone = honeOf(character)
			if not hone then
				continue
			end
			local humanoid = character:FindFirstChildOfClass("Humanoid")
			local action = character:GetAttribute("Action")
			local actionName = if type(action) == "string" then action else nil
			local omomi, mochiage, okoshi = 0, 0, 0
			if humanoid then
				if humanoid.Health <= 0 then
					shiboMochiage(hone, character, humanoid)
				end
				-- 直す行動が終わっても、かけた度合いは寄せながら 0 へ戻す（起き上がりの途中で腰が落ちない）。
				-- 倒れた体は行動を問わず直す（倒れ始めの立った姿では度合いが 0）
				omomi, mochiage, okoshi = naosu(hone, KaradaDown.taishoka(actionName, humanoid.Health), dt)
			else
				modosu(hone)
				hone.omomi = 0
			end
			if player == Players.LocalPlayer then
				if actionName == "Down" and maeAction ~= "Down" then
					saidai = 0
				end
				maeAction = actionName
				saidai = math.max(saidai, omomi)
				script:SetAttribute("Omomi", omomi)
				script:SetAttribute("Mochiage", mochiage)
				script:SetAttribute("Okoshi", okoshi)
				script:SetAttribute("OmomiSaidai", saidai)
			end
		end
	end)
end

return KaradaDownController
