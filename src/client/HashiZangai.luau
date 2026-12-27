--!strict
-- 見せ場（#674）で落ちた橋の、川に残る残骸。丸太と梁が橋の跡に浮いてゆっくり揺れ、細い黒煙がしばらく昇る。この画面だけの絵で、当たりは
-- 無い（川は壁が塞ぐ）。並びと秒は Config.luau の HashiOchi 節の Miseba の Zangai。
--
-- - 爆ぜてから Hajime 秒で水の下から浮き始める。途中参加の人は、時刻を過ぎていれば浮いた所から始まる（黒煙も残りの秒だけ）
-- - 橋を戻した時（待機中・出撃し直し・窓口）に kesu で消す

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local ArashiDogu = require(script.Parent.ArashiDogu)

local HashiZangai = {}

local FOLDER = "HashiZangai"
local KI = { Color3.fromRGB(84, 60, 40), Color3.fromRGB(70, 50, 34), Color3.fromRGB(98, 72, 48) }
-- 浮く前に沈んでいる深さ（スタッド）と、置き直す間隔（コマ）
local SHIZUMI = 4
local KOMA = 2
-- 煙を昇らせる残骸の番号
local KEMURI_BAN = { 2, 6 }

local folder: Folder? = nil
local connection: RBXScriptConnection? = nil

function HashiZangai.kesu()
	if connection then
		connection:Disconnect()
		connection = nil
	end
	if folder then
		folder:Destroy()
		folder = nil
	end
end

-- 橋の真ん中の枠 waku（HashiKuzure.wakuOf）の所に出す。at は爆ぜた（爆ぜる）時刻
function HashiZangai.dasu(waku: CFrame, at: number)
	HashiZangai.kesu()
	local miseba = Config.HashiOchi.Miseba
	local def = miseba.Zangai
	local created = Instance.new("Folder")
	created.Name = FOLDER
	local parts: { BasePart } = {}
	local moto: { CFrame } = {}
	local tsubu: { ParticleEmitter } = {}
	for index, item in def.Maruta do
		local part = Instance.new("Part")
		-- 3 本に 1 本は角の梁
		if index % 3 ~= 0 then
			part.Shape = Enum.PartType.Cylinder
		end
		part.Name = "Maruta"
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.CastShadow = false
		part.Material = Enum.Material.Wood
		part.Color = KI[index % #KI + 1]
		part.Size = Vector3.new(item.Nagasa, item.Futosa, item.Futosa)
		moto[index] = waku * CFrame.new(item.Yoko, miseba.Suimen, -item.Naga) * CFrame.Angles(0, math.rad(item.Muki), 0)
		part.CFrame = moto[index] - Vector3.yAxis * SHIZUMI
		part.Parent = created
		parts[index] = part
	end
	local k = def.Kemuri
	for _, ban in KEMURI_BAN do
		if not parts[ban] then
			continue
		end
		local basho = Instance.new("Attachment")
		basho.Parent = parts[ban]
		table.insert(
			tsubu,
			ArashiDogu.tsubu(basho, {
				Rate = k.Rate,
				Color = ColorSequence.new(Color3.fromRGB(38, 34, 32), Color3.fromRGB(84, 80, 78)),
				Size = NumberSequence.new(k.Okisa[1], k.Okisa[2]),
				Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 1),
					NumberSequenceKeypoint.new(0.12, 0.35),
					NumberSequenceKeypoint.new(0.6, 0.6),
					NumberSequenceKeypoint.new(1, 1),
				}),
				Lifetime = NumberRange.new(k.Ikiru * 0.8, k.Ikiru),
				Speed = NumberRange.new(k.Hayasa * 0.8, k.Hayasa),
				Rotation = NumberRange.new(0, 360),
				RotSpeed = NumberRange.new(-14, 14),
				SpreadAngle = Vector2.new(5, 5),
				-- 丸太が傾いても、いつも真上へ昇る
				EmissionDirection = Enum.NormalId.Top,
			}, ArashiDogu.BAKUEN)
		)
	end
	created.Parent = workspace
	folder = created

	local koma = 0
	local cframes: { CFrame } = table.create(#parts)
	connection = RunService.Heartbeat:Connect(function()
		koma += 1
		if koma % KOMA ~= 0 then
			return
		end
		local t = workspace:GetServerTimeNow() - at
		local dasu = t >= def.Hajime and t < k.Byo
		for _, emitter in tsubu do
			emitter.Enabled = dasu
		end
		local camera = workspace.CurrentCamera
		if t < def.Hajime or not camera or (camera.CFrame.Position - waku.Position).Magnitude > def.Mieru then
			return
		end
		local ukabu = 1 - (1 - math.clamp((t - def.Hajime) / def.Ukabu, 0, 1)) ^ 2
		for index, item in moto do
			local kaku = t * math.pi * 2 / (def.Yure.Byo * (1 + 0.13 * (index % 4))) + index * 1.9
			local ue = def.Yure.Takasa * math.sin(kaku) - SHIZUMI * (1 - ukabu)
			local yure = math.rad(def.Yure.Kakudo)
			cframes[index] = (item + Vector3.yAxis * ue)
				* CFrame.Angles(yure * math.sin(kaku * 0.8 + 1), 0, yure * math.cos(kaku))
		end
		workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
	end)
end

return HashiZangai
