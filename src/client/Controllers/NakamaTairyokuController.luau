--!strict
-- 仲間の頭上の体力バー（#183 の PM判断 2026-10-24。本人の実2人プレイの後の要望）。同じパーティーで出撃しているほかの
-- プレイヤーの名札の名前の下に、細い明るい青のバーを自分の画面でだけ出し、仲間の消耗を見て助けに行けるようにする。
-- 誰に出すか・出す距離とバーの幅・割合・減った分の残像の決め方は ReplicatedStorage.Shared.NakamaTairyoku、
-- 値は Config.luau の NakamaTairyoku 節にある。
--
-- - 自分の頭上には出さない（自分の体力は左下の枠。ほかの人の画面には、その人のクライアントが自分のバーを出す）。
--   窓口の SetNakamaTairyokuJibun で LocalPlayer の Attribute（NakamaTairyoku.JIBUN_ATTRIBUTE）が入っている間だけ、
--   自分の頭上にも出す（1人の Studio のテストプレイで確かめる用）
-- - 割合は相手の Humanoid の Health / MaxHealth（サーバーが決めて複製した値）を毎フレーム読むだけで、表示のための体力は持たない。
--   戦闘・救援の判定・報酬には触れない
-- - バーは PlayerGui に置く BillboardGui（Adornee は相手の頭。骨の体は頭の骨で、名札と同じ Appearance.headOf。
--   サーバーへは複製しない）。名札（Appearance.luau の NameTag）と
--   同じ所（StudsOffset）を中心にし、名前の行の下に Sukima あけて置く（名前の文字に重ねない。名札のずらし
--   （NafudaZurashiController）は名前を上へだけ動かす）。枠の中心は、名札の中心からカメラへ向かう線の上でカメラの側へ
--   寄せ（NakamaTairyoku.temaeOf。StudsOffsetWorldSpace。頭の向きで回して足されるので、頭の向きに直して書く）、
--   画面の上の位置を名札にそろえたまま、遠くで頭と肩にかかったバーを
--   相手の体と武器に隠させない。壁越しには見せず（AlwaysOnTop にしない）、名札と同じく明るさの影響を受けない
-- - 出さない相手のバーはその場で壊す（倒れた人・遠い人・出撃していない人・退出した人と、ロビーへの帰還・イベントシーンの再生中・
--   リザルト）。体が替わったら（再出現）、古い体の頭へのバーを壊して作り直す（残像も持ち越さない）。人ごとの接続は持たず、
--   Heartbeat の接続1つで見回る（背面の Studio でも値を確かめられるよう、描画のたびでなく Heartbeat で回す）。
--   カメラの側へ寄せる向きだけは、標準のカメラの更新の後（RenderPriority.Camera + 1）にも書き直す（yoseNaoshi。Heartbeat の
--   向きは1フレーム前のカメラなので、カメラを回している間だけバーが名前の行からずれるため）
-- - 残りは明るい青（味方軍の上忍と首領の体力バーの軍の青より明るい）、減った分は薄い色の残像、地と細い縁は暗い半透明にし、
--   文字と数は出さない。
--   危ない体力でも赤にしない（赤は敵軍の色）
-- - テストプレイでの確認用に、出している様子（NakamaTairyoku.describe。「Player/UserId:75/90」の形で、残りと残像の百分率、
--   出していない相手は「:-」）を LocalPlayer の Attribute の NakamaTairyoku に書く。サーバーへは複製しないので、Studio の
--   execute_luau の Client で読む

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Appearance = require(ReplicatedStorage.Shared.Appearance)
local Config = require(ReplicatedStorage.Shared.Config)
local NakamaTairyoku = require(ReplicatedStorage.Shared.NakamaTairyoku)
local TairyokuBar = require(ReplicatedStorage.Shared.TairyokuBar)
local PartyClient = require(script.Parent.Parent.PartyClient)
local Ui = require(script.Parent.Parent.Ui)
local MisebaMa = require(script.Parent.Parent.MisebaMa)
local EventSceneController = require(script.Parent.EventSceneController)

local NakamaTairyokuController = {}

local player = Players.LocalPlayer

-- 名札の名前（Appearance.luau）、バーの BillboardGui の名前、確認用の Attribute の名前
local NAME_TAG = "NameTag"
local BAR_NAME = "NakamaTairyoku"
local ATTRIBUTE = "NakamaTairyoku"
-- 名札が見つからないときの、名札の中心の高さ（頭の中心からカメラの向きに沿って。スタッド。骨の体は Appearance.headLiftOf を
-- 足す）と名札の枠の高さ（ピクセル）。Appearance.attachNameTag と同じ
local NAFUDA_OFFSET = Vector3.new(0, 2.4, 0)
local NAFUDA_TAKASA = 28
-- 残りの明るい青（味方軍の上忍と首領の体力バーの Colors.Gun.Mikatagun より明るい）、減った分の残像、地（暗い半透明）
local NOKORI_COLOR = Color3.fromRGB(90, 190, 255)
local ZANZO_COLOR = Color3.fromRGB(225, 240, 255)
local JI_COLOR = Color3.fromRGB(20, 20, 20)
local JI_TRANSPARENCY = 0.3

-- 出しているバー1本
type Bar = {
	billboard: BillboardGui,
	nokori: Frame,
	zanzoFrame: Frame,
	-- バーを付けた体の頭（R15 の体は Head の部品、骨の体は Head の骨。体が替わったら作り直す）
	head: BasePart | Bone,
	zanzo: NakamaTairyoku.Zanzo,
}

-- UserId から、出しているバー
local bars: { [number]: Bar } = {}

-- 割合 wariai のバーの中身（残りと残像）の大きさ。幅は頭上のバーに共通の決まり（TairyokuBar.nakamiOf。体力が 0 より上なら
-- 最小の幅を残す。#214）で決める。確認用の Attribute に書く割合は変えない
local function nakami(wariai: number): UDim2
	return UDim2.fromScale(TairyokuBar.nakamiOf(wariai), 1)
end

-- 相手の頭に付けるバーを作る。PlayerGui がまだ無ければ nil
local function newBar(userId: number, head: BasePart | Bone, wariai: number): Bar?
	local playerGui = player:FindFirstChildOfClass("PlayerGui")
	if not playerGui then
		return nil
	end
	local zanzoFrame: Frame = Ui.create("Frame", {
		Name = "Zanzo",
		Size = nakami(wariai),
		BackgroundColor3 = ZANZO_COLOR,
		BorderSizePixel = 0,
		ZIndex = 1,
	})
	local nokori: Frame = Ui.create("Frame", {
		Name = "Nokori",
		Size = nakami(wariai),
		BackgroundColor3 = NOKORI_COLOR,
		BorderSizePixel = 0,
		ZIndex = 2,
	})
	-- バーは枠の下端に置く（枠は名札と同じ所を中心にするので、上端が名前の行の下端から Sukima 下になる）
	local bar: Frame = Ui.create("Frame", {
		Name = "Bar",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 1),
		Size = UDim2.new(1, 0, 0, Config.NakamaTairyoku.Takasa),
		BackgroundColor3 = JI_COLOR,
		BackgroundTransparency = JI_TRANSPARENCY,
		BorderSizePixel = 0,
	}, {
		zanzoFrame,
		nokori,
		-- 満タンのときも明るい地の上で縁が分かるよう、地と同じ色の細い縁を外側に付ける
		Ui.create("UIStroke", {
			Color = JI_COLOR,
			Transparency = JI_TRANSPARENCY,
			Thickness = 1,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}),
	})
	local billboard: BillboardGui = Ui.create("BillboardGui", {
		Name = BAR_NAME,
		Adornee = head,
		StudsOffset = NAFUDA_OFFSET,
		Size = UDim2.fromOffset(Config.NakamaTairyoku.Haba, NakamaTairyoku.wakuTakasaOf(NAFUDA_TAKASA)),
		AlwaysOnTop = false,
		LightInfluence = 0,
		-- バーの外側の縁を、枠の外にも出す
		ClipsDescendants = false,
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, { bar })
	billboard:SetAttribute("UserId", userId)
	billboard.Parent = playerGui
	return {
		billboard = billboard,
		nokori = nokori,
		zanzoFrame = zanzoFrame,
		head = head,
		zanzo = NakamaTairyoku.newZanzo(wariai),
	}
end

local function destroyBar(userId: number)
	local bar = bars[userId]
	if bar then
		bar.billboard:Destroy()
		bars[userId] = nil
	end
end

-- 頭の向きと位置（ワールド）。骨は今のモーションを当てた向き（Appearance.headCFrameOf）
local function headFrame(head: BasePart | Bone): CFrame
	return Appearance.headCFrameOf(head) or CFrame.identity
end

-- 名札の中心（StudsOffset はカメラの向きに沿う）から、カメラへ向かう線の上でカメラの側へ寄せる。
-- worldOffset は名札の StudsOffsetWorldSpace。StudsOffsetWorldSpace は頭の向きで回してから足されるので、
-- 名札の中心はその向きで回して求め、ワールドで求めた寄せは頭の向きに直して書く（そのまま書くと、カメラと違う向きの
-- 仲間と骨の体で、バーが名前の行の下から横と上へ外れる）
local function yose(bar: Bar, offset: Vector3, worldOffset: Vector3, camera: Camera)
	local frame = headFrame(bar.head)
	local center = frame.Position + camera.CFrame:VectorToWorldSpace(offset) + frame:VectorToWorldSpace(worldOffset)
	local toCamera = camera.CFrame.Position - center
	local kyori = toCamera.Magnitude
	local temae = if kyori > 0 then toCamera.Unit * NakamaTairyoku.temaeOf(kyori) else Vector3.zero
	bar.billboard.StudsOffsetWorldSpace = worldOffset + frame:VectorToObjectSpace(temae)
end

-- バーの大きさ・位置・長さを今のフレームの値にする（変わったところだけ書く）
local function apply(bar: Bar, haba: number, camera: Camera)
	local offset = NAFUDA_OFFSET + Appearance.headLiftOf(bar.head)
	local worldOffset = Vector3.zero
	local nafudaTakasa = NAFUDA_TAKASA
	local tag = bar.head:FindFirstChild(NAME_TAG)
	if tag and tag:IsA("BillboardGui") then
		offset = tag.StudsOffset
		worldOffset = tag.StudsOffsetWorldSpace
		nafudaTakasa = tag.Size.Y.Offset
	end
	local billboard = bar.billboard
	local size = UDim2.fromOffset(haba, NakamaTairyoku.wakuTakasaOf(nafudaTakasa))
	if billboard.Size ~= size then
		billboard.Size = size
	end
	if billboard.StudsOffset ~= offset then
		billboard.StudsOffset = offset
	end
	yose(bar, offset, worldOffset, camera)
	local nokori = nakami(bar.zanzo.wariai)
	if bar.nokori.Size ~= nokori then
		bar.nokori.Size = nokori
	end
	local zanzo = nakami(bar.zanzo.zanzo)
	if bar.zanzoFrame.Size ~= zanzo then
		bar.zanzoFrame.Size = zanzo
	end
end

-- バーを出す相手の UserId（出す画面でなければ空）
local function taisho(): { number }
	local partyState = PartyClient.get()
	if not partyState then
		return {}
	end
	return NakamaTairyoku.taishoOf({
		phase = partyState.phase,
		members = partyState.members,
		jibunId = player.UserId,
		playing = EventSceneController.isPlaying() or MisebaMa.isChu(),
		jibun = player:GetAttribute(NakamaTairyoku.JIBUN_ATTRIBUTE) == true,
	})
end

local function update(dt: number)
	local camera = workspace.CurrentCamera
	local list = if camera then taisho() else {}
	local hyojiList: { NakamaTairyoku.Hyoji } = {}
	local shown: { [number]: boolean } = {}
	for _, userId in list do
		local other = Players:GetPlayerByUserId(userId)
		local character = other and other.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local found = character and Appearance.headOf(character)
		local head: (BasePart | Bone)? = if found and (found:IsA("BasePart") or found:IsA("Bone"))
			then found :: any
			else nil
		local bar = bars[userId]
		if bar and bar.head ~= head then
			-- 体が替わった（再出現）か、頭が無くなった。古い体の頭へのバーを残さない
			destroyBar(userId)
			bar = nil
		end
		local wariai = if humanoid then NakamaTairyoku.wariaiOf(humanoid.Health, humanoid.MaxHealth) else nil
		local haba: number? = nil
		if head and wariai and camera then
			haba = NakamaTairyoku.habaOf((headFrame(head).Position - camera.CFrame.Position).Magnitude, bar ~= nil)
		end
		if head and wariai and haba then
			if bar then
				bar.zanzo = NakamaTairyoku.stepZanzo(bar.zanzo, wariai, dt)
			else
				bar = newBar(userId, head, wariai)
				bars[userId] = bar
			end
		end
		if bar and haba then
			apply(bar, haba, camera :: Camera)
			shown[userId] = true
			table.insert(hyojiList, { userId = userId, wariai = bar.zanzo.wariai, zanzo = bar.zanzo.zanzo })
		else
			table.insert(hyojiList, { userId = userId })
		end
	end
	for userId in bars do
		if not shown[userId] then
			destroyBar(userId)
		end
	end
	local text = NakamaTairyoku.describe(hyojiList)
	if player:GetAttribute(ATTRIBUTE) ~= text then
		player:SetAttribute(ATTRIBUTE, text)
	end
end

-- 出しているバーの枠を、この描画のカメラ（標準のカメラの更新の後）へ寄せ直す。Heartbeat で寄せた向きは描画より
-- 1フレーム前のカメラなので、カメラを回している間だけバーが名前の行からずれる（ガードのカメラ合わせの最初のフレームで
-- 自分の右 3 の仲間なら約 60 ピクセル）。描画しない背面の Studio では動かず、Heartbeat の値のまま
local function yoseNaoshi()
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	for _, bar in bars do
		local tag = bar.head:FindFirstChild(NAME_TAG)
		local worldOffset = if tag and tag:IsA("BillboardGui") then tag.StudsOffsetWorldSpace else Vector3.zero
		yose(bar, bar.billboard.StudsOffset, worldOffset, camera)
	end
end

function NakamaTairyokuController.start()
	RunService.Heartbeat:Connect(update)
	RunService:BindToRenderStep(BAR_NAME, Enum.RenderPriority.Camera.Value + 1, yoseNaoshi)
end

return NakamaTairyokuController
