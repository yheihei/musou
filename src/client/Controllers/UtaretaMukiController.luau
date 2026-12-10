--!strict
-- 撃たれた向きの印（#476）。遠くからの当たり（Damage.Attack の tooku。部隊の飛び道具・狙撃）で体力が減った時、サーバー
-- （DamageService）が自分の Player の Attribute（UtaretaMuki.ATTRIBUTE）に出どころの点を書く。ここはそれを読んで、画面の端に
-- 出どころの向きを指す印（山形の矢じり）を Byo 秒出す。値は Config.luau の UtaretaMuki 節、位置の計算は
-- ReplicatedStorage.Shared.UtaretaMuki。攻撃・ステージ・人物では分けない。
--
-- - 向きは毎フレーム、今のカメラの見る向きと自分の体の位置から決め直す（出ている間にカメラを回しても出どころを指し続ける）
-- - タッチの操作ボタンを出している間は、ボタンと秘計の枚を避ける（同じ向きの線の上を画面の真ん中へ寄せる）
-- - 同時に Max 個まで。それより多く撃たれたら、いちばん古い印を使い直す
-- - 文字と音は出さない（被弾の音はサーバーが鳴らす）
-- - 確かめるときは PlayerGui.UtaretaMuki の子の Shirushi の Visible・Position・Rotation を読む

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local UtaretaMuki = require(ReplicatedStorage.Shared.UtaretaMuki)
local Ui = require(script.Parent.Parent.Ui)

local UtaretaMukiController = {}

-- 矢じりの線の太さ（印の大きさに対する割合）と、縁取りの太さ（ピクセル）・色
local SEN_FUTOSA = 0.17
local FUCHI = 2
local FUCHI_IRO = Color3.fromRGB(40, 10, 6)

type Shirushi = {
	frame: Frame,
	sen: { Frame },
	fuchi: { UIStroke },
	-- 出した時刻（os.clock）と出どころの点。出していなければ hajime は nil
	hajime: number?,
	x: number,
	z: number,
}

local player = Players.LocalPlayer
local screen: ScreenGui? = nil
local list: { Shirushi } = {}
local step: RBXScriptConnection? = nil

local function iroOf(rgb: { number }): Color3
	return Color3.fromRGB(rgb[1], rgb[2], rgb[3])
end

-- 上を指す山形の矢じりの印を作る
local function tsukuru(gui: ScreenGui): Shirushi
	local p = Config.UtaretaMuki
	local frame = Instance.new("Frame")
	frame.Name = "Shirushi"
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Size = UDim2.fromOffset(p.Ookisa, p.Ookisa)
	frame.BackgroundTransparency = 1
	frame.Visible = false
	frame.Parent = gui
	local sen: { Frame } = {}
	local fuchi: { UIStroke } = {}
	-- 頂点 (0.5, 0.22) から左下 (0.14, 0.62)・右下 (0.86, 0.62) へ下りる 2 本の線
	for _, migi in { false, true } do
		local line = Instance.new("Frame")
		line.AnchorPoint = Vector2.new(0.5, 0.5)
		line.Position = UDim2.fromScale(if migi then 0.68 else 0.32, 0.42)
		line.Size = UDim2.fromScale(0.54, SEN_FUTOSA)
		line.Rotation = if migi then 48 else -48
		line.BorderSizePixel = 0
		line.BackgroundColor3 = iroOf(p.Iro)
		line.Parent = frame
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.5, 0)
		corner.Parent = line
		local stroke = Instance.new("UIStroke")
		stroke.Thickness = FUCHI
		stroke.Color = FUCHI_IRO
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Parent = line
		table.insert(sen, line)
		table.insert(fuchi, stroke)
	end
	return { frame = frame, sen = sen, fuchi = fuchi, hajime = nil, x = 0, z = 0 }
end

local function screenOf(): ScreenGui
	local found = screen
	if found and found.Parent then
		return found
	end
	local created = Ui.screenGui("UtaretaMuki", Ui.Layer.UtaretaMuki)
	screen = created
	list = {}
	return created
end

local function kakusu(shirushi: Shirushi)
	shirushi.hajime = nil
	shirushi.frame.Visible = false
end

local function susumeru()
	local now = os.clock()
	local camera = workspace.CurrentCamera
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local size = Ui.safeAreaSize()
	local touch = Ui.touchLayout()
	local placement = touch.placement
	local sakeru = if touch.botan and placement then UtaretaMuki.sakeruOf(placement) else nil
	local deteiru = 0
	for _, shirushi in list do
		local hajime = shirushi.hajime
		if not hajime then
			continue
		end
		local toumei = UtaretaMuki.toumeiOf(now - hajime)
		if not toumei or not camera or not root or not root:IsA("BasePart") then
			kakusu(shirushi)
			continue
		end
		local look = camera.CFrame.LookVector
		local ichi = root.Position
		local kakudo = UtaretaMuki.kakudoOf(look.X, look.Z, shirushi.x - ichi.X, shirushi.z - ichi.Z)
		local basho = UtaretaMuki.ichiOf(size.X, size.Y, kakudo, sakeru)
		shirushi.frame.Position = UDim2.fromOffset(basho.x, basho.y)
		shirushi.frame.Rotation = math.deg(kakudo)
		for _, line in shirushi.sen do
			line.BackgroundTransparency = toumei
		end
		for _, stroke in shirushi.fuchi do
			stroke.Transparency = toumei
		end
		shirushi.frame.Visible = true
		deteiru += 1
	end
	if deteiru == 0 and step then
		step:Disconnect()
		step = nil
	end
end

-- 出どころ (x, z) の印を出す（空いている印か、いちばん古い印を使う）
local function dasu(x: number, z: number)
	local gui = screenOf()
	local erabi: Shirushi? = nil
	for _, shirushi in list do
		if not shirushi.hajime then
			erabi = shirushi
			break
		end
	end
	if not erabi then
		if #list < math.max(Config.UtaretaMuki.Max, 1) then
			erabi = tsukuru(gui)
			table.insert(list, erabi :: Shirushi)
		else
			for _, shirushi in list do
				if not erabi or (shirushi.hajime or 0) < ((erabi :: Shirushi).hajime or 0) then
					erabi = shirushi
				end
			end
		end
	end
	local shirushi = erabi :: Shirushi
	shirushi.hajime = os.clock()
	shirushi.x, shirushi.z = x, z
	if not step then
		step = RunService.RenderStepped:Connect(susumeru)
	end
	susumeru()
end

local function yomu()
	local shirase = UtaretaMuki.shiraseOf(player:GetAttribute(UtaretaMuki.ATTRIBUTE))
	if not shirase or not UtaretaMuki.dasuKa(shirase, workspace:GetServerTimeNow()) then
		return
	end
	dasu(shirase.x, shirase.z)
end

function UtaretaMukiController.start()
	player:GetAttributeChangedSignal(UtaretaMuki.ATTRIBUTE):Connect(yomu)
end

return UtaretaMukiController
