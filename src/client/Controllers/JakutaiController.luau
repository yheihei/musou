--!strict
-- 将の弱体の体の見た目（#372）。サーバーが将の状態（ReplicatedStorage.Jonin の子）の Attribute の Jakutai に書いた弱体の名前を
-- 読み、定義（Config.luau の Jakutai 節の Teigi の Mitame）→ 描き手の表で、その将の個体（workspace.JoninKotai の子）に描く。
-- 弱体の掛け外しの判断は持たない（サーバーの KyuchiService と Shared.Jakutai）。罠・ステージ・人物 ID では分けない。
--
-- - 糸（Ito。糸脈）: おえんの糸と同じ白銀の光る細い糸（Beam。色は Jakutai 節の Ito）を、胴・腕・脚に螺旋に巻き付け、
--   ゆっくり震わせる。骨の体は骨（Spine02〜neck の胴・RightArm ほか）、R15 の体は部品（UpperTorso ほか）の位置を毎コマ追う。本数は
--   低い画質と重い端末で少ないほう（Aura.hikuiKa。Kazu・KazuHikui）
-- - 外れた時（Attribute が消えた）と体が消えた時は、糸が切れて落ちながら KireByo 秒で消える
-- - 確認用に、描いている体の数を workspace.JakutaiMitame の Attribute の Kazu・Ito（糸の本数の合計）に書く

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Aura = require(ReplicatedStorage.Shared.Aura)
local Config = require(ReplicatedStorage.Shared.Config)
local Ui = require(script.Parent.Parent.Ui)

local JakutaiController = {}

local JONIN_FOLDER = "Jonin"
local KOTAI_FOLDER = "JoninKotai"
local FOLDER_NAME = "JakutaiMitame"
local ATTRIBUTE = "Jakutai"
-- 1 本の糸の点の数（点の間を Beam でつなぐ）と、巻く回数
local TEN = 10
-- 描き手の表（定義の Mitame → この描き手で描くか）。今は糸（Ito）だけ。種類を足す時は、ここに足して描き手を分ける
local EGAKITE: { [string]: boolean } = { Ito = true }
local MAKI = 2

-- 糸を巻く所（巻く順。低い画質は先頭から KazuHikui 本）。骨の体の骨の名前の組（根元 → 先）と、R15 の体の部品の名前、
-- 巻く半径（スタッド）
local MAKU = {
	{ hone = { "Spine02", "neck" }, buhin = "UpperTorso", hankei = 0.95 },
	{ hone = { "RightArm", "RightForeArm" }, buhin = "RightUpperArm", hankei = 0.38 },
	{ hone = { "LeftUpLeg", "LeftLeg" }, buhin = "LeftUpperLeg", hankei = 0.45 },
	{ hone = { "LeftArm", "LeftForeArm" }, buhin = "LeftUpperArm", hankei = 0.38 },
	{ hone = { "RightUpLeg", "RightLeg" }, buhin = "RightUpperLeg", hankei = 0.45 },
	{ hone = { "Hips", "Spine01" }, buhin = "LowerTorso", hankei = 0.9 },
}

type Ito = {
	maku: number,
	tens: { Attachment },
	beams: { Beam },
	-- 震えの位相
	iso: number,
}

type Egaki = {
	model: Model,
	anchor: Part,
	itos: { Ito },
	-- 切れて落ちている間の、切れ始めた時刻（落ちていなければ nil）
	kireAt: number?,
	hone: { [string]: Bone },
	-- 骨を最後に探した時刻（骨の届いていない体を毎コマ探さない）
	honeAt: number,
}

local folder: Folder? = nil
local egakiOf: { [string]: Egaki } = {}

local function hikuiKa(): boolean
	local ok, gashitsu = pcall(function(): number
		return UserSettings():GetService("UserGameSettings").SavedQualityLevel.Value
	end)
	return Aura.hikuiKa(Ui.isOmoiTanmatsu(), if ok then gashitsu else 0)
end

local function iroOf(rgb: { number }): Color3
	return Color3.fromRGB(rgb[1], rgb[2], rgb[3])
end

-- 体の骨を名前で引く表（まだ骨が届いていなければ空）
local function honeOf(model: Model): { [string]: Bone }
	local found: { [string]: Bone } = {}
	for _, item in model:GetDescendants() do
		if item:IsA("Bone") then
			found[item.Name] = item
		end
	end
	return found
end

-- 巻く所 maku の根元と先の位置。骨の体は骨、R15 の体は部品の上下の端。分からなければ nil
local function ryotanOf(egaki: Egaki, maku: number): (Vector3?, Vector3?)
	local row = MAKU[maku]
	local moto, saki = egaki.hone[row.hone[1]], egaki.hone[row.hone[2]]
	if moto and saki then
		return moto.TransformedWorldCFrame.Position, saki.TransformedWorldCFrame.Position
	end
	local part = egaki.model:FindFirstChild(row.buhin)
	if part and part:IsA("BasePart") then
		local up = part.CFrame.UpVector * (part.Size.Y / 2)
		return part.Position + up, part.Position - up
	end
	return nil, nil
end

local function tsukuru(model: Model, kazu: number): Egaki
	local p = Config.Jakutai.Ito
	local anchor = Instance.new("Part")
	anchor.Name = model.Name
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Size = Vector3.new(0.1, 0.1, 0.1)
	anchor.CFrame = CFrame.identity
	anchor.Parent = folder
	local itos: { Ito } = {}
	for maku = 1, math.min(kazu, #MAKU) do
		local tens: { Attachment } = {}
		local beams: { Beam } = {}
		for index = 1, TEN do
			local ten = Instance.new("Attachment")
			ten.Parent = anchor
			tens[index] = ten
			if index > 1 then
				local beam = Instance.new("Beam")
				beam.Attachment0 = tens[index - 1]
				beam.Attachment1 = ten
				beam.Width0 = p.Futosa
				beam.Width1 = p.Futosa
				beam.Segments = 1
				beam.FaceCamera = true
				beam.LightEmission = 1
				beam.LightInfluence = 0
				beam.Brightness = p.Hikari
				beam.Color = ColorSequence.new(iroOf(p.Iro))
				beam.Transparency = NumberSequence.new(p.Toumei)
				beam.Parent = anchor
				table.insert(beams, beam)
			end
		end
		table.insert(itos, { maku = maku, tens = tens, beams = beams, iso = maku * 1.7 })
	end
	return { model = model, anchor = anchor, itos = itos, kireAt = nil, hone = honeOf(model), honeAt = os.clock() }
end

-- 糸を体に巻いた形に置く。t は今の時刻（震え）
local function maku(egaki: Egaki, t: number)
	local p = Config.Jakutai.Ito
	if not egaki.hone.Spine and t - egaki.honeAt >= 1 then
		-- 骨が後から届いた体を、1 秒ごとに探し直す（R15 の体は骨が無いまま部品で巻く）
		egaki.hone = honeOf(egaki.model)
		egaki.honeAt = t
	end
	local root = egaki.model:FindFirstChild("HumanoidRootPart")
	local mae = if root and root:IsA("BasePart") then root.CFrame.LookVector else Vector3.zAxis
	for _, ito in egaki.itos do
		local moto, saki = ryotanOf(egaki, ito.maku)
		if not moto or not saki then
			continue
		end
		local jiku = saki - moto
		if jiku.Magnitude < 1e-3 then
			continue
		end
		local tate = jiku.Unit
		local yoko = tate:Cross(mae)
		if yoko.Magnitude < 1e-3 then
			yoko = tate:Cross(Vector3.xAxis)
		end
		yoko = yoko.Unit
		local oku = yoko:Cross(tate)
		local yure = p.Yure * math.sin(t * 2 * math.pi / p.YureKankaku + ito.iso)
		local hankei = MAKU[ito.maku].hankei + yure
		for index, ten in ito.tens do
			local wari = (index - 1) / (TEN - 1)
			local kakudo = wari * MAKI * 2 * math.pi + ito.iso
			ten.WorldPosition = moto + jiku * wari + (yoko * math.cos(kakudo) + oku * math.sin(kakudo)) * hankei
		end
	end
end

-- 切れて落ちる糸（外れてからの秒 keika）。下へ落としながら薄くし、終わったら true
local function ochiru(egaki: Egaki, keika: number, dt: number): boolean
	local p = Config.Jakutai.Ito
	local wari = math.clamp(keika / p.KireByo, 0, 1)
	for _, ito in egaki.itos do
		for index, ten in ito.tens do
			-- 糸の点ごとに少しずつ違う速さで落とし、切れて垂れた形にする
			ten.WorldPosition -= Vector3.yAxis * (6 + index) * keika * dt
		end
		for _, beam in ito.beams do
			beam.Transparency = NumberSequence.new(p.Toumei + (1 - p.Toumei) * wari)
		end
	end
	return wari >= 1
end

local function step(dt: number)
	local jotaiFolder = ReplicatedStorage:FindFirstChild(JONIN_FOLDER)
	local kotaiFolder = workspace:FindFirstChild(KOTAI_FOLDER)
	local now = os.clock()
	local miru: { [string]: Model } = {}
	if jotaiFolder and kotaiFolder then
		for _, jotai in jotaiFolder:GetChildren() do
			local id = jotai:GetAttribute(ATTRIBUTE)
			local teigi = if type(id) == "string" then Config.Jakutai.Teigi[id] else nil
			local model = if teigi and EGAKITE[teigi.Mitame] then kotaiFolder:FindFirstChild(jotai.Name) else nil
			if model and model:IsA("Model") then
				miru[jotai.Name] = model
			end
		end
	end
	local kazu, hon = 0, 0
	for name, egaki in egakiOf do
		local model = miru[name]
		if model == egaki.model and not egaki.kireAt then
			continue
		end
		-- 外れた・体が消えた・別の体に替わった: 切れて落とす
		if not egaki.kireAt then
			egaki.kireAt = now
		end
		if ochiru(egaki, now - (egaki.kireAt :: number), dt) or (model ~= nil and model ~= egaki.model) then
			egaki.anchor:Destroy()
			egakiOf[name] = nil
		end
	end
	local itoKazu = if hikuiKa() then Config.Jakutai.Ito.KazuHikui else Config.Jakutai.Ito.Kazu
	for name, model in miru do
		local egaki = egakiOf[name]
		if not egaki then
			egaki = tsukuru(model, itoKazu)
			egakiOf[name] = egaki
		end
		local current = egaki :: Egaki
		if not current.kireAt then
			maku(current, now)
			kazu += 1
			hon += #current.itos
		end
	end
	local f = folder
	if f then
		f:SetAttribute("Kazu", kazu)
		f:SetAttribute("Ito", hon)
	end
end

function JakutaiController.start()
	local created = Instance.new("Folder")
	created.Name = FOLDER_NAME
	created.Parent = workspace
	folder = created
	RunService.RenderStepped:Connect(step)
end

return JakutaiController
