--!strict
-- 兵站切断の表示（#101 の PM判断 2026-11-05 18:29。本人の「文字の説明はやめて、からだ全体を覆うダウン系のオーラで落ちてるなってのが視覚的に
-- わかるようにしたい」）。サーバーが切断の体に付けたタグ（ReplicatedStorage.Shared.HeitanSetsudan の TAG。プレイヤー・上忍・首領と、切断の部隊の
-- 下忍の全員）を読み、自分の画面にだけ全身のくすんだ青灰のオーラを出す。判定と能力値はサーバーだけが決め、ここは見た目だけ。文字は出さない。
--
-- 軽いものを全員に、重いものを主役に重ねる（密集で全員を重い粒で覆わない）
-- - 流れ落ちる帯（Beam）は全員。カメラへ向く1枚を頭頂から足元へ張り、柔らかい模様を下へ流して「力が抜ける」動きにする。動きはエンジンが流し、
--   Lua は毎フレーム触らない。帯はカメラへ寄せて体の手前にも薄く重ねる（中心の面のままだと体に隠れて頭の上の煙にしか見えなかった。2026-11-05 の画面）
-- - 全身の縁取りと薄い色（Highlight）は枠の数まで（Config.luau の HeitanSetsudan 節の HikariMax。Roblox の同時数の上限 31 のうち、将の予兆・
--   鬼神化・構え・当たりの光の分を残す）。自分、ほかのプレイヤー、将、カメラに近い下忍の順に渡す（HeitanSetsudan.hikariSentaku）。
--   重い端末（スマホ・タブレット。Ui.isOmoiTanmatsu）の枠は HikariMaxSumaho。確認用に、今の枠の数を
--   Workspace.HeitanSetsudanHikari の Attribute の Jogen に書く
-- - 下へ落ちる粒は主役（プレイヤーと将）だけ
--
-- 頭より上に煙を立てない（PM判断 2026-11-05 21:22「頭上の煙だけ除去、全身オーラは維持」）。形は HeitanSetsudan.auraKeiOf、値は Config.luau
-- - 帯の上端は頭頂で、上へ余白を足さない。高さは武器を含めない体で測る（骨の体は char1 の大きさ、R15 の体は頭の部品の上の面。Model の
--   大きさは持ち上げた武器まで入る）。帯は頭頂で消え、顔の間は薄い
-- - 粒はあごの下の1点から出す。出た瞬間は見えない（同じ点に集まる粒が溜まりに見えない）。体に付いて動く（置いていくと、走って
--   カメラへ向かう間と落ちる間に、残った粒が頭の上に見える）
--
-- 読ませるものを隠さない
-- - 体に別の光（将の予兆・構え・鬼神化・当たり。どれも体の Model の直下の Highlight）が付いている間は、縁取りを止めてそちらを見せる。帯と粒は残す
-- - 色は鬼神化の赤・毒の緑・保護の泡・敵味方の赤と青、風魔の下忍の紫を避けた、彩度の低い青灰。全画面の効果は出さない
-- - 倒れた体（体力 0）と、戦闘の画面の外（BattleStatus.isVisible。イベントシーンの再生中も）では隠す。カメラのすぐ手前の下忍（TemaeTomei で
--   薄くする距離）と遠い下忍にも出さない
-- - タグが外れたら（区域の外・復旧・戦闘の外・倒れた個体）すぐ消す
-- - タグは読み込みから外れて戻っても付いたまま。体が読み込まれていなければ待ち、読み込みから外れた部品の分は作り直す
-- - 帯と粒の部品は体の HumanoidRootPart の下に、光は自分のフォルダに置く（サーバーへは複製しない）
-- - 体の部品（char1 か頭）が読み込まれるまでは作らない

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local BattleStatus = require(ReplicatedStorage.Shared.BattleStatus)
local Config = require(ReplicatedStorage.Shared.Config)
local HeitanSetsudan = require(ReplicatedStorage.Shared.HeitanSetsudan)
local Karada = require(ReplicatedStorage.Shared.Karada)
local PartyClient = require(script.Parent.Parent.PartyClient)
local Ui = require(script.Parent.Parent.Ui)
local EventSceneController = require(script.Parent.EventSceneController)

local HeitanSetsudanController = {}

local player = Players.LocalPlayer

-- 体の見回りの間隔（秒）。タグの付け外しの次のフレームにも見回る
local MIMAWARI_BYO = 0.2

-- 全身の縁取りと薄い色
local HIKARI_IRO = Color3.fromRGB(84, 100, 150)
local HIKARI_FUCHI_IRO = Color3.fromRGB(178, 192, 235)
local HIKARI_TOMEI = 0.45
local HIKARI_FUCHI_TOMEI = 0

-- 流れ落ちる帯。形と透明度は Config.luau
local OBI_TEXTURE = "rbxasset://textures/particles/smoke_main.dds"
local OBI_IRO = ColorSequence.new(Color3.fromRGB(150, 165, 215))
-- 模様を1つ置く長さ（スタッド）と、流す速さ（正で Attachment0 の頭から Attachment1 の足元へ）
local OBI_MOYO = 2.2
local OBI_HAYASA = 0.9
local OBI_HIKARI = 0.25
local function tomeiOf(oresen: { { number } }): NumberSequence
	local keypoints = {}
	for _, ten in oresen do
		table.insert(keypoints, NumberSequenceKeypoint.new(ten[1], ten[2]))
	end
	return NumberSequence.new(keypoints)
end
local OBI_TOMEI_SHUYAKU = tomeiOf(Config.HeitanSetsudan.ObiTomeiShuyaku)
local OBI_TOMEI_GENIN = tomeiOf(Config.HeitanSetsudan.ObiTomeiGenin)
-- 帯と粒をカメラへ寄せる量（スタッド）
local OBI_MAE_SHUYAKU = 3
local OBI_MAE_GENIN = 1

-- 下へ落ちる粒（主役だけ）。あごの下から出し、体の周りを足元まで落とす。出た瞬間は見えない
local TSUBU_TEXTURE = OBI_TEXTURE
local TSUBU_RATE = 18
local TSUBU_LIFETIME = NumberRange.new(Config.HeitanSetsudan.TsubuLifeMin, Config.HeitanSetsudan.TsubuLifeMax)
local TSUBU_SPEED = NumberRange.new(Config.HeitanSetsudan.TsubuSpeedMin, Config.HeitanSetsudan.TsubuSpeedMax)
local TSUBU_SPREAD = Vector2.new(Config.HeitanSetsudan.TsubuSpread, Config.HeitanSetsudan.TsubuSpread)
local TSUBU_GRAVITY = Vector3.new(0, -Config.HeitanSetsudan.TsubuGravity, 0)
local TSUBU_SIZE = NumberSequence.new(Config.HeitanSetsudan.TsubuSize, 0.2)
local TSUBU_TRANSPARENCY = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1),
	NumberSequenceKeypoint.new(0.2, 0.35),
	NumberSequenceKeypoint.new(0.7, 0.45),
	NumberSequenceKeypoint.new(1, 1),
})
local TSUBU_IRO = ColorSequence.new(Color3.fromRGB(165, 180, 230))

-- 体1つ分の部品
type Hyoji = {
	model: Model,
	root: BasePart,
	humanoid: Humanoid,
	-- 光の枠の順（HeitanSetsudan.JUNI）
	juni: number,
	-- 頭頂と足元の Attachment。帯は頭頂の Attachment の下に置く
	ue: Attachment,
	shita: Attachment,
	obi: Beam,
	-- 粒の出る点の Attachment と粒（主役だけ）
	kuchi: Attachment?,
	tsubu: ParticleEmitter?,
	-- 渡している光。枠から外れていれば無い
	hikari: Highlight?,
}

-- タグの付いた体から引く、作った部品（読み込みを待っている体は false）
local hyoji: { [Instance]: Hyoji | false } = {}
-- 光を持っている体
local hikariMochi: { [Hyoji]: boolean } = {}
-- 使っていない光
local hikariAki: { Highlight } = {}
local hikariFolder: Folder
local machi = 0
-- 次のフレームに見回るか
local isogi = false

local function hikariWoWatasu(item: Hyoji)
	local hikari = table.remove(hikariAki)
	if not hikari then
		local created = Instance.new("Highlight")
		created.Name = "HeitanSetsudan"
		created.FillColor = HIKARI_IRO
		created.FillTransparency = HIKARI_TOMEI
		created.OutlineColor = HIKARI_FUCHI_IRO
		created.OutlineTransparency = HIKARI_FUCHI_TOMEI
		created.DepthMode = Enum.HighlightDepthMode.Occluded
		created.Enabled = false
		created.Parent = hikariFolder
		hikari = created
	end
	local given = hikari :: Highlight
	given.Adornee = item.model
	item.hikari = given
	hikariMochi[item] = true
end

local function hikariWoKaesu(item: Hyoji)
	local hikari = item.hikari
	if hikari then
		hikari.Enabled = false
		hikari.Adornee = nil
		table.insert(hikariAki, hikari)
	end
	item.hikari = nil
	hikariMochi[item] = nil
end

local function kesu(item: Hyoji)
	hikariWoKaesu(item)
	item.ue:Destroy()
	item.shita:Destroy()
	local kuchi = item.kuchi
	if kuchi then
		kuchi:Destroy()
	end
end

local function juniOf(model: Model): number
	if model == player.Character then
		return HeitanSetsudan.JUNI.Jibun
	end
	if Players:GetPlayerFromCharacter(model) then
		return HeitanSetsudan.JUNI.Nakama
	end
	local parent = model.Parent
	if parent and parent.Name == "Enemies" then
		return HeitanSetsudan.JUNI.Genin
	end
	return HeitanSetsudan.JUNI.Sho
end

-- 足の裏から頭頂までの高さ（武器を含めない）。ashi は足の裏の HumanoidRootPart の中心からの深さ。体の部品がまだ無ければ nil
local function atamaOf(model: Model, root: BasePart, ashi: number): number?
	local hone = model:FindFirstChild(Karada.PART)
	if hone and hone:IsA("BasePart") then
		return hone.Size.Y
	end
	local head = model:FindFirstChild("Head")
	if head and head:IsA("BasePart") then
		return ashi + root.CFrame:PointToObjectSpace(head.Position).Y + head.Size.Y / 2
	end
	return nil
end

local function tsukuru(model: Model, root: BasePart, humanoid: Humanoid, ashi: number, atama: number): Hyoji
	local kei = HeitanSetsudan.auraKeiOf(atama, ashi)
	local juni = juniOf(model)
	local isGenin = juni == HeitanSetsudan.JUNI.Genin

	local ue = Instance.new("Attachment")
	ue.Name = "HeitanSetsudanUe"
	ue.Position = Vector3.new(0, kei.ueY, 0)
	ue.Parent = root
	local shita = Instance.new("Attachment")
	shita.Name = "HeitanSetsudanShita"
	shita.Position = Vector3.new(0, kei.shitaY, 0)
	shita.Parent = root

	local obi = Instance.new("Beam")
	obi.Name = "HeitanSetsudanObi"
	obi.Attachment0 = ue
	obi.Attachment1 = shita
	obi.FaceCamera = true
	obi.Segments = 1
	obi.Width0 = kei.habaUe
	obi.Width1 = kei.habaShita
	obi.Texture = OBI_TEXTURE
	obi.TextureMode = Enum.TextureMode.Wrap
	obi.TextureLength = OBI_MOYO
	obi.TextureSpeed = OBI_HAYASA
	obi.Color = OBI_IRO
	obi.Transparency = if isGenin then OBI_TOMEI_GENIN else OBI_TOMEI_SHUYAKU
	obi.ZOffset = if isGenin then OBI_MAE_GENIN else OBI_MAE_SHUYAKU
	obi.LightEmission = OBI_HIKARI
	obi.LightInfluence = 0
	obi.Enabled = false
	obi.Parent = ue

	local kuchi: Attachment? = nil
	local tsubu: ParticleEmitter? = nil
	if not isGenin then
		local deguchi = Instance.new("Attachment")
		deguchi.Name = "HeitanSetsudanKuchi"
		deguchi.Position = Vector3.new(0, kei.tsubuY, 0)
		deguchi.Parent = root
		kuchi = deguchi
		local emitter = Instance.new("ParticleEmitter")
		emitter.Name = "HeitanSetsudanTsubu"
		emitter.Texture = TSUBU_TEXTURE
		emitter.Rate = TSUBU_RATE
		emitter.Lifetime = TSUBU_LIFETIME
		emitter.Speed = TSUBU_SPEED
		emitter.SpreadAngle = TSUBU_SPREAD
		emitter.EmissionDirection = Enum.NormalId.Bottom
		emitter.Acceleration = TSUBU_GRAVITY
		emitter.Size = TSUBU_SIZE
		emitter.Transparency = TSUBU_TRANSPARENCY
		emitter.Color = TSUBU_IRO
		emitter.LightEmission = OBI_HIKARI
		emitter.ZOffset = OBI_MAE_SHUYAKU
		emitter.LightInfluence = 0
		emitter.LockedToPart = true
		emitter.Enabled = false
		emitter.Parent = deguchi
		tsubu = emitter
	end

	return {
		model = model,
		root = root,
		humanoid = humanoid,
		juni = juni,
		ue = ue,
		shita = shita,
		obi = obi,
		kuchi = kuchi,
		tsubu = tsubu,
		hikari = nil,
	}
end

-- 体の部品がそろっていれば部品を作る（無ければ false のまま次の見回りで確かめる）
local function dekireba(instance: Instance): Hyoji | false
	if not instance:IsA("Model") then
		return false
	end
	local model = instance :: Model
	local root = model:FindFirstChild("HumanoidRootPart")
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if not root or not root:IsA("BasePart") or not humanoid then
		return false
	end
	local ashi = root.Size.Y / 2 + humanoid.HipHeight
	local atama = atamaOf(model, root, ashi)
	if not atama then
		return false
	end
	return tsukuru(model, root, humanoid, ashi, atama)
end

local function hazusu(instance: Instance)
	local item = hyoji[instance]
	if item then
		kesu(item)
	end
	hyoji[instance] = nil
end

-- 戦闘の画面か（戦闘のフェーズの出撃メンバーで、イベントシーンの再生中でない）
local function isVisible(): boolean
	local partyState = PartyClient.get()
	local me = PartyClient.me()
	return BattleStatus.isVisible(
		if partyState then partyState.phase else nil,
		me == nil or me.waiting,
		EventSceneController.isPlaying()
	)
end

-- 帯と粒の出し入れ（イベントシーンが粒を止めて戻すので、変わったかは部品の値で見る）
local function kirikae(item: Hyoji, dasu: boolean)
	if item.obi.Enabled ~= dasu then
		item.obi.Enabled = dasu
	end
	local tsubu = item.tsubu
	if tsubu and tsubu.Enabled ~= dasu then
		tsubu.Enabled = dasu
	end
end

local function mimawari()
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local kamera = camera.CFrame.Position
	local visible = isVisible()
	local params = Config.HeitanSetsudan
	local koho: { HeitanSetsudan.HikariKoho } = {}
	for instance, item in hyoji do
		local current = item
		-- 読み込みから外れた部品は作り直す（タグは付いたまま）
		if current and not current.root.Parent then
			kesu(current)
			current = false
			hyoji[instance] = false
		end
		if not current then
			current = dekireba(instance)
			hyoji[instance] = current
		end
		if current then
			local kyori = (current.root.Position - kamera).Magnitude
			local dasu = visible and current.humanoid.Health > 0
			if current.juni == HeitanSetsudan.JUNI.Genin then
				dasu = dasu and kyori >= Config.TemaeTomei.En and kyori <= params.ObiKyori
			end
			kirikae(current, dasu)
			if dasu then
				table.insert(koho, { key = current, juni = current.juni, kyori = kyori, ima = current.hikari ~= nil })
			end
		end
	end
	-- 重い端末（スマホ・タブレット。#204 の下忍の個体の上限と同じ条件。#222 の PM判断 2026-12-02）は枠を減らす
	local jogen = if Ui.isOmoiTanmatsu() then params.HikariMaxSumaho else params.HikariMax
	hikariFolder:SetAttribute("Jogen", jogen)
	local chosen = HeitanSetsudan.hikariSentaku(koho, jogen)
	for _, item in hyoji do
		if item then
			if chosen[item] then
				if not item.hikari then
					hikariWoWatasu(item)
				end
			elseif item.hikari then
				hikariWoKaesu(item)
			end
		end
	end
end

local function step(dt: number)
	machi += dt
	if isogi or machi >= MIMAWARI_BYO then
		isogi = false
		machi = 0
		mimawari()
	end
	-- 体に別の光が付いている間はそちらを見せる（毎フレーム見るのは光を持っている体だけ）
	for item in hikariMochi do
		local hikari = item.hikari
		if hikari then
			local enabled = item.model:FindFirstChildOfClass("Highlight") == nil
			if hikari.Enabled ~= enabled then
				hikari.Enabled = enabled
			end
		end
	end
end

function HeitanSetsudanController.start()
	local folder = Instance.new("Folder")
	folder.Name = "HeitanSetsudanHikari"
	folder.Parent = workspace
	hikariFolder = folder
	CollectionService:GetInstanceAddedSignal(HeitanSetsudan.TAG):Connect(function(instance: Instance)
		if hyoji[instance] == nil then
			hyoji[instance] = false
		end
		isogi = true
	end)
	CollectionService:GetInstanceRemovedSignal(HeitanSetsudan.TAG):Connect(hazusu)
	for _, instance in CollectionService:GetTagged(HeitanSetsudan.TAG) do
		hyoji[instance] = false
		isogi = true
	end
	RunService.Heartbeat:Connect(step)
end

return HeitanSetsudanController
