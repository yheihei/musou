--!strict
-- 天気（#404）の雨の粒・雷の光と音・雨の音を、本人の画面にだけ出す。天気はサーバー（TenkiService）が workspace の Attribute
-- （Tenki.ATTRIBUTE。今の天気・前の天気・切り替わった時刻）に書き、ここは切り替わった時刻からの経過（サーバーの時刻）だけで
-- 進めるので、全員の画面で同じ時に雷が鳴り、降り出す。計算は ReplicatedStorage.Shared.Tenki、値は Config.luau の Tenki 節。
-- 見た目と音だけで、判定には関係しない。ステージ ID では分けない。空・霧・光は KeshikiController が当てる。
--
-- - 出すのは、体が出撃した区画の範囲の中にいる間だけ（KeshikiController.hannai。ロビーで待つ人には降らせない）
-- - 雨の粒は、カメラに付いて動く見えない箱（workspace.CurrentCamera の子の TenkiAme）1 つと ParticleEmitter（Tsubu）1 つ。
--   カメラの周りにだけ降らせる（サーバーで出した粒は写らないので、ここで作る）。粒の数は雨の強さ（Tenki.furiOf）に合わせ、
--   重い端末（Ui.isOmoiTanmatsu）と小さい画面（Ui.isSmallScreen）で減らす（Tenki.tsubuRateOf）。降っていない間は箱を消す。
--   小さい画面は、減らした粒の筋が見えるよう、粒を太く濃くする（#401。Tenki.tsubuMitameOf。画面の大きさが変わったら
--   出ている粒の箱にも当て直す）
-- - 雷は、雨へ切り替わった経過が雷の時刻をまたいだ時に、画面を一瞬明るくして（Lighting の ColorCorrectionEffect の
--   TenkiKaminari）音を鳴らす。途中参加・範囲へ入り直した画面では鳴り直さない。動きを減らす設定
--   （GuiService.ReducedMotionEnabled）では光を弱める
-- - 雨の音は、降っている間だけ天気の環境音（SoundPlayer.setKankyoTenki）を鳴らす
-- - 画面が描かれていない間も値が進むよう Heartbeat で動かす。確かめるときは Lighting の Attribute の TenkiFuri（雨の強さ
--   0〜1）と TenkiTsubu（粒の Rate）、workspace.CurrentCamera.TenkiAme.Tsubu の Rate、SoundService.Kankyo の Attribute の Tenki を読む

local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local Tenki = require(ReplicatedStorage.Shared.Tenki)
local Ui = require(script.Parent.Parent.Ui)
local KeshikiController = require(script.Parent.KeshikiController)

local TenkiController = {}

local BOX_NAME = "TenkiAme"
local EMITTER_NAME = "Tsubu"
local EFFECT_NAME = "TenkiKaminari"
-- 端末の重さと画面の大きさを読み直す間隔（秒）
local TANMATSU_KANKAKU = 0.5
-- これより小さい Rate の違いは書き直さない
local RATE_EPS = 0.5

-- 天気の状態と、最後に読んだ Attribute の値（変わった時だけ読み直す）
local jotai: Tenki.Jotai = Tenki.newJotai()
local jotaiText: unknown = nil
local box: Part? = nil
local emitter: ParticleEmitter? = nil
local effect: ColorCorrectionEffect? = nil
-- 見ている切り替わり（切り替わった時刻）と、前のコマに見た経過（範囲の外にいた間・まだ見ていない切り替わりは nil）
local miteiruAt: number? = nil
local maeKeika: number? = nil
-- 最後に雷が鳴った時刻（os.clock。鳴っていなければ nil）
local kaminariAt: number? = nil
-- 粒が消えきる時刻（os.clock。降っている間は nil）
local kesuAt: number? = nil
-- 端末の重さと画面の大きさ（TANMATSU_KANKAKU 秒ごとに読み直す）
local omoi = false
local chiisai = false
local tanmatsuAt = 0
-- 粒の太さと透明度を当てた時の、画面が小さいか（箱を作っていなければ nil）
local mitameChiisai: boolean? = nil
-- 確認用の Attribute に最後に書いた値
local kaitaFuri: number? = nil
local kaitaRate: number? = nil

local function iroOf(rgb: { number }): Color3
	return Color3.fromRGB(rgb[1], rgb[2], rgb[3])
end

-- 粒の太さと透明度を、今の画面の大きさで当てる（小さい画面は太く濃く。Tenki.tsubuMitameOf）
local function ateruMitame(e: ParticleEmitter)
	local okisa, toumei = Tenki.tsubuMitameOf(chiisai)
	e.Size = NumberSequence.new(okisa)
	e.Transparency = NumberSequence.new(toumei)
	mitameChiisai = chiisai
end

-- 雨の粒を出す箱と ParticleEmitter（無ければ作る）
local function tsubuOf(): ParticleEmitter?
	local camera = workspace.CurrentCamera
	if not camera then
		return nil
	end
	local found = emitter
	if found and box and box.Parent == camera then
		return found
	end
	if box then
		box:Destroy()
	end
	local p = Config.Tenki.Tsubu
	local created = Instance.new("Part")
	created.Name = BOX_NAME
	created.Anchored = true
	created.CanCollide = false
	created.CanTouch = false
	created.CanQuery = false
	created.CastShadow = false
	created.Transparency = 1
	created.Size = Vector3.new(p.Haba, p.Takasa, p.Haba)
	local e = Instance.new("ParticleEmitter")
	e.Name = EMITTER_NAME
	e.Texture = p.Texture
	e.Rate = 0
	e.Shape = Enum.ParticleEmitterShape.Box
	e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	e.EmissionDirection = Enum.NormalId.Bottom
	e.SpreadAngle = Vector2.new(2, 2)
	e.Lifetime = NumberRange.new(p.Jumyo[1], p.Jumyo[2])
	e.Speed = NumberRange.new(p.Hayasa[1], p.Hayasa[2])
	e.Acceleration = Vector3.new(p.Kaze[1], p.Kaze[2], p.Kaze[3])
	ateruMitame(e)
	-- 落ちる向きへ細長く伸ばす（1 枚の粒を雨の筋に見せる）
	e.Orientation = Enum.ParticleOrientation.VelocityParallel
	e.Squash = NumberSequence.new(p.Nobashi)
	e.Color = ColorSequence.new(iroOf(p.Iro))
	e.LightEmission = p.Hikari
	e.LightInfluence = 1 - p.Hikari
	e.Rotation = NumberRange.new(0)
	e.RotSpeed = NumberRange.new(0)
	e.LockedToPart = false
	e.Parent = created
	created.Parent = camera
	box = created
	emitter = e
	return e
end

local function kesuTsubu()
	if box then
		box:Destroy()
	end
	box = nil
	emitter = nil
	kesuAt = nil
	mitameChiisai = nil
end

-- 箱をカメラの上（向いている方へ少し寄せた所）へ動かす
local function yoseru()
	local target = box
	local camera = workspace.CurrentCamera
	if not target or not camera then
		return
	end
	local p = Config.Tenki.Tsubu
	local cframe = camera.CFrame
	local look = cframe.LookVector
	local mae = Vector3.new(look.X, 0, look.Z)
	if mae.Magnitude > 1e-3 then
		mae = mae.Unit * p.Mae
	end
	target.CFrame = CFrame.new(cframe.Position + mae + Vector3.new(0, p.Ue, 0))
end

local function hikaraseru(tsuyosa: number)
	local target = effect
	if tsuyosa <= 0 then
		if target and target.Enabled then
			target.Enabled = false
			target.Brightness = 0
		end
		return
	end
	if not target or not target.Parent then
		local created = Instance.new("ColorCorrectionEffect")
		created.Name = EFFECT_NAME
		created.Parent = Lighting
		effect = created
		target = created
	end
	if target then
		target.Brightness = tsuyosa
		target.Enabled = true
	end
end

local function kakuKakunin(furi: number, rate: number)
	local f = math.round(furi * 1000) / 1000
	local r = math.round(rate * 10) / 10
	if f ~= kaitaFuri then
		kaitaFuri = f
		Lighting:SetAttribute("TenkiFuri", if f > 0 then f else nil)
	end
	if r ~= kaitaRate then
		kaitaRate = r
		Lighting:SetAttribute("TenkiTsubu", if r > 0 then r else nil)
	end
end

local function step()
	local text = workspace:GetAttribute(Tenki.ATTRIBUTE)
	if text ~= jotaiText then
		jotaiText = text
		jotai = Tenki.yomu(text)
	end
	local now = workspace:GetServerTimeNow()
	local clock = os.clock()
	local naka = KeshikiController.hannai()

	-- 雷: 範囲の中で、経過が雷の時刻をまたいだ時だけ（新しい切り替わりを見た最初のコマと、範囲へ入り直したコマは鳴らさない）
	if naka then
		local keika = Tenki.keikaOf(jotai, now)
		if jotai.kawattaAt ~= miteiruAt or maeKeika == nil then
			miteiruAt = jotai.kawattaAt
		elseif #Tenki.kaminariOf(jotai, maeKeika, keika) > 0 then
			kaminariAt = clock
			SoundPlayer.playUi(Config.Tenki.Kaminari.Oto)
		end
		maeKeika = keika
	else
		maeKeika = nil
		kaminariAt = nil
	end
	local natta = kaminariAt
	hikaraseru(if natta then Tenki.hikariOf(clock - natta, GuiService.ReducedMotionEnabled) else 0)

	-- 雨の粒と音
	if clock >= tanmatsuAt then
		tanmatsuAt = clock + TANMATSU_KANKAKU
		omoi = Ui.isOmoiTanmatsu()
		chiisai = Ui.isSmallScreen()
	end
	local furi = if naka then Tenki.furiOf(jotai, now) else 0
	local rate = Tenki.tsubuRateOf(furi, omoi, chiisai)
	if rate > 0 then
		kesuAt = nil
		local e = tsubuOf()
		if e and math.abs(e.Rate - rate) > RATE_EPS then
			e.Rate = rate
		end
		if e and mitameChiisai ~= chiisai then
			-- 降っている間に画面の大きさが変わった（窓の大きさ・端末の向き）
			ateruMitame(e)
		end
	elseif box then
		-- 降りやんだ: 出ている粒が消えきってから箱を消す
		local e = emitter
		if e and e.Rate ~= 0 then
			e.Rate = 0
		end
		local made = kesuAt
		if not made then
			kesuAt = clock + math.max(Config.Tenki.Tsubu.Jumyo[1], Config.Tenki.Tsubu.Jumyo[2])
		elseif clock >= made then
			kesuTsubu()
		end
	end
	SoundPlayer.setKankyoTenki(if furi > 0 then Tenki.AME else nil)
	kakuKakunin(furi, rate)
end

function TenkiController.start()
	RunService.Heartbeat:Connect(step)
	RunService.RenderStepped:Connect(yoseru)
end

return TenkiController
