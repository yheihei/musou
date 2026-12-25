--!strict
-- 敵将の技を派手にする共通の層を描く（#506。わいへい 2026-12-11「伊賀4の敵武将の攻撃エフェクト、もっと派手にして。シンプル過ぎる」）。
-- 人物ごとの型の見た目（KataEgaku）の上に、Config.luau の KataHade 節の Jinbutsu に行のある人物の型だけに足す。計算は
-- ReplicatedStorage.Shared.KataHade。人物 ID・型 ID の分岐は書かない。描くだけで、判定・予兆の範囲・型の秒には触らない。
--
-- - 予兆（hajime が返す関数を KataEnshutsuController が毎フレーム呼ぶ）: 予備動作の間、体から人物の色の光の粒が昇り、周りの球の
--   面から体へ粒が集まり、体の明かりが強まる（予備動作の終わりへ向けて増える）。乱舞は当たりの間も光の粒を少し残す
-- - 発動（予備動作の明け）: 体の閃光の玉と明かり、足もとから判定の半径まで（技の重さの割合）広がる衝撃の輪、土煙。発動の音
-- - 当たり（サーバーが当てたと決めた当たりの印。Combat/KataHadeAtari.luau。atari）: 当たった所に光の玉と火花、当たった体を
--   短く人物の色に光らせ、チャージ・乱舞は当たった本人と近くのプレイヤーのカメラを揺らす（KameraYureController.kasaneru。
--   OS の「動きを減らす」で止まる）。当たりの音
-- - 予兆の範囲の板と枠はサーバーの部品で、敵軍の型は体の手前（AlwaysOnTop）に描かれる。ここの部品は AlwaysOnTop にせず、
--   地面の輪は細く透かして、範囲を覆わない。粒は数を少なく、大きさと光で見せる
-- - 部品の数（#317 の重さの記録に入るのは予兆と発動の分）: 予兆 1（粒と明かりの台）、発動 2（閃光の玉、輪と土煙の台）、
--   当たり 1（光の玉。火花の粒はその子）。輪は台の CylinderHandleAdornment で、部品を増やさない

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ActionState = require(ReplicatedStorage.Shared.ActionState)
local Config = require(ReplicatedStorage.Shared.Config)
local Kata = require(ReplicatedStorage.Shared.Kata)
local KataHade = require(ReplicatedStorage.Shared.KataHade)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local KameraYureController = require(script.Parent.Controllers.KameraYureController)
local KataEgakuDogu = require(script.Parent.KataEgakuDogu)
local KataKazari = require(script.Parent.KataKazari)

local KataHadeKaki = {}

-- 遅れて見え始めた型の、古い発動を出さない秒数（KataEnshutsuController の OKURE と同じ）
local OKURE = 0.3
-- 光の粒の台を置く、体の根からの高さ（腰のあたり）
local AURA_SAGE = -0.8
-- 地面の輪の、足もとからの高さと厚み
local WA_UKI = 0.18
local WA_ATSUSA = 0.12
-- 発動の明かりが消えるまでの秒
local AKARI_KIERU = 0.3

-- 放射の絵の札（SenkoOku のある段）の、玉の直径に対する針の先までの幅の倍率（発動・当たり）と、玉の秒に対する札の秒の倍率
local SENKO_E_BAI = 2
local ATARI_E_BAI = 4
local SENKO_E_NOBI = 1.3

local WHITE = Color3.new(1, 1, 1)

-- 最後に当たりの音を鳴らした時刻（os.clock）
local otoAt = -math.huge
-- イチヤの七色のように色を回す人物の、当たりの番
local atariBan = 0

local function iroWo(dogu: KataEgakuDogu.Dogu, rgb: { number }): Color3
	return dogu.iroOf(rgb)
end

-- 行の色の並びを、粒の色（時間で移ろう）にする
local function narabiOf(dogu: KataEgakuDogu.Dogu, row: Config.KataHadeJinbutsuDef): ColorSequence
	local kazu = #row.Iro
	if kazu <= 1 then
		return ColorSequence.new(iroWo(dogu, row.Iro[1]))
	end
	local keypoints: { ColorSequenceKeypoint } = {}
	for index, rgb in row.Iro do
		table.insert(keypoints, ColorSequenceKeypoint.new((index - 1) / (kazu - 1), iroWo(dogu, rgb)))
	end
	return ColorSequence.new(keypoints)
end

local function tsubu(texture: string, colors: ColorSequence, oya: Instance): ParticleEmitter
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = texture
	emitter.Color = colors
	emitter.LightEmission = 1
	emitter.LightInfluence = 0
	emitter.Rate = 0
	emitter.Parent = oya
	return emitter
end

-- 発動の瞬間。体の閃光の玉と明かり、足もとから広がる衝撃の輪、土煙、発動の音
local function hatsudo(
	dogu: KataEgakuDogu.Dogu,
	row: Config.KataHadeJinbutsuDef,
	dan: Config.KataHadeDanDef,
	root: BasePart,
	ashimoto: number,
	hankei: number,
	oto: boolean
)
	local section = Config.KataHade
	local tsuyosa = row.Tsuyosa
	local color = iroWo(dogu, KataHade.iroOf(row, 1))
	local mune = root.Position
	-- 体の前後へずらして、振り抜きを隠さない（SenkoMae。負は背中の側）
	local look = root.CFrame.LookVector
	local mae = Vector3.new(look.X, 0, look.Z)
	local senkoIchi = if mae.Magnitude > 0.01 then mune + mae.Unit * dan.SenkoMae else mune
	-- 閃光の玉（白へ寄せた人物の色）と明かり。SenkoOku のある段（通常・チャージ。#555）は、玉を見せずに放射の絵の札を体の奥へ
	-- 出す（玉は当たりの 0.2 秒の間、体と振りをまるごと隠していた）。玉は明かりの台として残す
	local eDe = dan.SenkoOku ~= nil
	local tama = dogu.buhin(Vector3.one, color:Lerp(WHITE, 0.45), if eDe then 1 else 0.1)
	tama.Shape = Enum.PartType.Ball
	tama.Position = senkoIchi
	if dan.SenkoOku and dan.Senko > 0 then
		KataKazari.senko(
			dogu,
			senkoIchi,
			color,
			dan.Senko * tsuyosa * SENKO_E_BAI,
			section.SenkoByo * SENKO_E_NOBI,
			dan.SenkoOku,
			(if row.Senko then KataKazari.eOf(row.Senko) else nil) or KataKazari.E.SHOGEKI
		)
	end
	local akari = Instance.new("PointLight")
	akari.Color = color
	akari.Range = math.min(dan.Senko * tsuyosa * 2.5, 60)
	akari.Brightness = dan.Hikari * 2
	akari.Parent = tama
	local senko = dan.Senko * tsuyosa
	dogu.tasu({
		hajime = os.clock(),
		nagasa = math.max(section.SenkoByo, AKARI_KIERU),
		koshin = function(t: number)
			local susumi, kosa = KataHade.hirogariOf(t, section.SenkoByo)
			-- 札で見せる段（eDe）は、玉を透明のままにする
			if susumi and kosa and not eDe then
				local okisa = senko * (0.3 + 0.7 * susumi)
				tama.Size = Vector3.new(okisa, okisa, okisa)
				tama.Transparency = 1 - 0.9 * kosa
			else
				tama.Transparency = 1
			end
			akari.Brightness = dan.Hikari * 2 * math.clamp(1 - t / AKARI_KIERU, 0, 1)
		end,
		kesu = function()
			tama:Destroy()
		end,
	})
	-- 衝撃の輪（台の CylinderHandleAdornment。判定の半径の Wa の割合まで）と土煙（台の粒）
	local dai = dogu.buhin(Vector3.new(0.2, 0.2, 0.2), color, 1)
	dai.CFrame = CFrame.new(mune.X, ashimoto + WA_UKI, mune.Z) * CFrame.Angles(math.rad(90), 0, 0)
	local wa = Instance.new("CylinderHandleAdornment")
	wa.Adornee = dai
	wa.AlwaysOnTop = false
	wa.ZIndex = 0
	wa.Color3 = color:Lerp(WHITE, 0.25)
	wa.Height = WA_ATSUSA
	wa.Radius = 0.5
	wa.InnerRadius = 0.2
	wa.Transparency = 0.2
	wa.Parent = dai
	-- Wa・Tsuchi が 0 の人物（自分の輪を持つ。#649）は、輪・土煙を出さない
	local made = math.max(hankei * dan.Wa, 1)
	wa.Visible = dan.Wa > 0
	local kemuri = tsubu(dogu.KEMURI, ColorSequence.new(iroWo(dogu, section.TsuchiIro)), dai)
	kemuri.LightEmission = 0
	kemuri.LightInfluence = 1
	kemuri.EmissionDirection = Enum.NormalId.Front
	kemuri.SpreadAngle = Vector2.new(70, 70)
	kemuri.Speed = NumberRange.new(10, 16)
	kemuri.Drag = 3
	kemuri.Acceleration = Vector3.new(0, -3, 0)
	kemuri.Lifetime = NumberRange.new(0.6, 1)
	kemuri.Rotation = NumberRange.new(0, 360)
	kemuri.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 2 * tsuyosa),
		NumberSequenceKeypoint.new(1, 5 * tsuyosa),
	})
	kemuri.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 1) })
	if dan.Tsuchi > 0 then
		kemuri:Emit(math.max(math.floor(dan.Tsuchi * tsuyosa + 0.5), 1))
	end
	dogu.tasu({
		hajime = os.clock(),
		-- 土煙の粒が消えるまで台を残す
		nagasa = math.max(section.WaByo, 1),
		koshin = function(t: number)
			local susumi, kosa = KataHade.hirogariOf(t, section.WaByo)
			if susumi and kosa then
				local r = made * (0.15 + 0.85 * susumi)
				local futosa = math.max(0.5, r * 0.1) * (0.5 + 0.5 * kosa)
				wa.Radius = r
				wa.InnerRadius = math.max(r - futosa, 0)
				wa.Transparency = 1 - 0.8 * kosa
			else
				wa.Transparency = 1
			end
		end,
		kesu = function()
			dai:Destroy()
		end,
	})
	if oto then
		SoundPlayer.playAt(dan.Hatsudo.Sound, mune, dan.Hatsudo.Volume)
	end
end

-- 型を出し始めた時に 1 回（KataEnshutsuController から。型の Enshutsu のある型だけ届く）。行の無い人物の型は nil を返し、
-- 何もしない。返す関数は毎フレーム（t は型を出し始めてからの秒、mae は前のフレームの秒）呼ぶ。片付けは jotai.kesu に足す
function KataHadeKaki.hajime(
	dogu: KataEgakuDogu.Dogu,
	kataId: string,
	kata: Config.KataDef,
	timeline: ActionState.Timeline,
	hankei: number,
	jotai: KataEgakuDogu.Jotai
): ((t: number, mae: number, root: BasePart, ashimoto: number) -> ())?
	local row = KataHade.jinbutsuOf(kataId)
	if not row then
		return nil
	end
	local section = Config.KataHade
	local danMei = KataHade.danOf(kata)
	local dan = KataHade.danWo(row, kata, danMei)
	local oto = KataHade.otoAru(row, danMei)
	local tsuyosa = row.Tsuyosa
	local colors = narabiOf(dogu, row)
	local color = iroWo(dogu, KataHade.iroOf(row, 1))
	local yobi = timeline.Startup
	local owari = timeline.Startup + timeline.Active
	-- 粒と明かりの台（球の面から粒が集まる。大きさは集まる球）
	local hankeiAtsume = section.AtsumeHankei * tsuyosa
	local dai = dogu.buhin(Vector3.one * hankeiAtsume * 2, color, 1)
	dai.Shape = Enum.PartType.Ball
	local akari = Instance.new("PointLight")
	akari.Color = color
	akari.Range = 14 * tsuyosa
	akari.Brightness = 0
	akari.Parent = dai
	-- 体から昇る光の粒（台の真ん中の 1 点から）
	local naka = Instance.new("Attachment")
	naka.Parent = dai
	local aura = tsubu(dogu.KEMURI, colors, naka)
	aura.EmissionDirection = Enum.NormalId.Top
	aura.SpreadAngle = Vector2.new(30, 30)
	aura.Speed = NumberRange.new(3, 6)
	aura.Acceleration = Vector3.new(0, 4, 0)
	aura.Lifetime = NumberRange.new(0.5, 0.8)
	aura.Rotation = NumberRange.new(0, 360)
	aura.RotSpeed = NumberRange.new(-90, 90)
	local okisa = dan.AuraOkisa * tsuyosa
	aura.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, okisa * 0.6),
		NumberSequenceKeypoint.new(0.5, okisa),
		NumberSequenceKeypoint.new(1, okisa * 1.2),
	})
	aura.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.25, 0.5),
		NumberSequenceKeypoint.new(1, 1),
	})
	-- 周りの球の面から体へ集まる粒
	local atsume = tsubu(dogu.KIRAMEKI, colors, dai)
	atsume.Shape = Enum.ParticleEmitterShape.Sphere
	atsume.ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward
	atsume.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
	local atsumeByo = 0.45
	atsume.Lifetime = NumberRange.new(atsumeByo)
	atsume.Speed = NumberRange.new(hankeiAtsume / atsumeByo)
	atsume.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.9 * tsuyosa),
		NumberSequenceKeypoint.new(1, 0.3 * tsuyosa),
	})
	atsume.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.7),
		NumberSequenceKeypoint.new(0.3, 0.05),
		NumberSequenceKeypoint.new(1, 0.2),
	})
	table.insert(jotai.kesu, function()
		dai:Destroy()
	end)
	local deta = false
	return function(t: number, mae: number, root: BasePart, ashimoto: number)
		dai.CFrame = CFrame.new(root.Position + Vector3.new(0, AURA_SAGE, 0))
		if t < yobi then
			local tamari = KataHade.tamariOf(yobi, t)
			aura.Rate = dan.Aura * tsuyosa * (0.4 + 0.6 * tamari)
			atsume.Rate = dan.Atsume * tsuyosa * tamari
			akari.Brightness = dan.Hikari * tamari
		elseif t < owari then
			aura.Rate = dan.Aura * tsuyosa * dan.Tsuzuku
			atsume.Rate = 0
			akari.Brightness = dan.Hikari * dan.Tsuzuku
		else
			aura.Rate = 0
			atsume.Rate = 0
			akari.Brightness = 0
		end
		if not deta and KataHade.hatsudoKita(yobi, mae, t, OKURE) then
			deta = true
			hatsudo(dogu, row, dan, root, ashimoto, hankei, oto)
		end
	end
end

-- 当たった体を、短く人物の色に光らせる（体ごとに 1 つの Highlight を使い回す）
local function karadaWoHikaraseru(model: Model, color: Color3)
	local section = Config.KataHade
	local found = model:FindFirstChild("KataHadeHikari")
	local highlight: Highlight
	if found and found:IsA("Highlight") then
		highlight = found
	else
		highlight = Instance.new("Highlight")
		highlight.Name = "KataHadeHikari"
		highlight.OutlineTransparency = 1
		highlight.DepthMode = Enum.HighlightDepthMode.Occluded
		highlight.Parent = model
	end
	highlight.FillColor = color
	highlight.FillTransparency = section.HikariToumei
	highlight.Enabled = true
	local kaisu = ((highlight:GetAttribute("Kaisu") :: number?) or 0) + 1
	highlight:SetAttribute("Kaisu", kaisu)
	task.delay(section.HikariByo, function()
		if highlight:GetAttribute("Kaisu") == kaisu then
			highlight:Destroy()
		end
	end)
end

-- サーバーの当たりの印 shirushi（Combat/KataHadeAtari.luau）が届いた時。当たった所に光の玉と火花、当たった体の光、
-- 大技のカメラの揺れ、当たりの音
local function atari(dogu: KataEgakuDogu.Dogu, shirushi: Instance)
	local kataId = shirushi:GetAttribute(KataHade.KATA)
	local ichi = shirushi:GetAttribute(KataHade.ICHI)
	local moto = shirushi:GetAttribute(KataHade.MOTO)
	if type(kataId) ~= "string" or typeof(ichi) ~= "Vector3" then
		return
	end
	local row = KataHade.jinbutsuOf(kataId)
	local entry = Kata.get(kataId)
	if not row or not entry then
		return
	end
	local section = Config.KataHade
	local danMei = KataHade.danOf(entry.def)
	local dan = KataHade.danWo(row, entry.def, danMei)
	local tsuyosa = row.Tsuyosa
	atariBan += 1
	local color = iroWo(dogu, dan.Iro or KataHade.iroOf(row, atariBan))
	-- 当たった体の、攻撃元の側の少し手前に出す
	local basho = ichi
	if typeof(moto) == "Vector3" then
		local flat = Vector3.new(moto.X - ichi.X, 0, moto.Z - ichi.Z)
		if flat.Magnitude > 1e-3 then
			basho = ichi + flat.Unit * 1.2
		end
	end
	local okisa = dan.HibanaOkisa * tsuyosa
	-- 当たりの光。SenkoOku のある段は、玉を見せずに細かい放射の絵の札を出す（火花の粒の台として玉は残す）
	local eDe = dan.SenkoOku ~= nil
	local tama = dogu.buhin(Vector3.one, color:Lerp(WHITE, 0.5), if eDe then 1 else 0.1)
	tama.Shape = Enum.PartType.Ball
	tama.Position = basho
	if eDe then
		KataKazari.senko(
			dogu,
			basho,
			color,
			okisa * ATARI_E_BAI,
			section.HibanaByo * SENKO_E_NOBI,
			0,
			KataKazari.E.SHOGEKI_HOSO
		)
	end
	local hibana = tsubu(dogu.KIRAMEKI, narabiOf(dogu, row), tama)
	hibana.SpreadAngle = Vector2.new(180, 180)
	hibana.Speed = NumberRange.new(12, 22)
	hibana.Drag = 6
	hibana.Lifetime = NumberRange.new(0.25, 0.45)
	hibana.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, okisa), NumberSequenceKeypoint.new(1, 0) })
	hibana.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 0.6) })
	if dan.Hibana > 0 then
		hibana:Emit(math.max(math.floor(dan.Hibana * tsuyosa + 0.5), 1))
	end
	dogu.tasu({
		hajime = os.clock(),
		-- 火花の粒が消えるまで玉を残す
		nagasa = 0.5,
		koshin = function(t: number)
			local susumi, kosa = KataHade.hirogariOf(t, section.HibanaByo)
			-- 札で見せる段（eDe）は、玉を透明のままにする
			if susumi and kosa and not eDe then
				local ookisa = okisa * (0.6 + 1.4 * susumi)
				tama.Size = Vector3.new(ookisa, ookisa, ookisa)
				tama.Transparency = 1 - 0.9 * kosa
			else
				tama.Transparency = 1
			end
		end,
		kesu = function()
			tama:Destroy()
		end,
	})
	-- 当たった体の光と、大技のカメラの揺れ（印の子の Aite は、当たった体）
	local character = Players.LocalPlayer.Character
	task.spawn(function()
		local aiteValue = shirushi:WaitForChild(KataHade.AITE, 0.3)
		local aite = if aiteValue and aiteValue:IsA("ObjectValue") then aiteValue.Value else nil
		if aite and aite:IsA("Model") then
			karadaWoHikaraseru(aite, color)
		end
		local jibun = character ~= nil and aite == character
		local kyori = if character then (character:GetPivot().Position - ichi).Magnitude else nil
		local kyosa = KataHade.yureOf(dan.Yure * tsuyosa, jibun, kyori, section.YureKyori)
		if kyosa > 0 then
			KameraYureController.kasaneru(kyosa)
		end
	end)
	local now = os.clock()
	if KataHade.otoAru(row, danMei) and now - otoAt >= section.OtoAida then
		otoAt = now
		SoundPlayer.playAt(dan.Atari.Sound, basho, dan.Atari.Volume)
	end
end

-- 当たりの印の Folder（サーバーが作る workspace.KataHadeAtari）を見張る
function KataHadeKaki.start(dogu: KataEgakuDogu.Dogu)
	local function mihari(folder: Instance)
		folder.ChildAdded:Connect(function(child)
			atari(dogu, child)
		end)
	end
	local found = workspace:FindFirstChild(KataHade.FOLDER)
	if found then
		mihari(found)
	end
	workspace.ChildAdded:Connect(function(child)
		if child.Name == KataHade.FOLDER then
			mihari(child)
		end
	end)
end

return KataHadeKaki
