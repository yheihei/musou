--!strict
-- チャージ攻撃の溜めの合図（2026-12-27 本人「無双のチャージは専用のSEと発生前のエフェクトがあり分かりやすい」。刃の試作）。
-- 押した時から当たりの少し前まで、太い筆の線が周りから、その技で打つ手か足へ吸い込まれる。通常攻撃は当たるまで何も出さないので、
-- 筆が集まる動きがあればチャージと分かる。描く武器種と、吸い込まれる骨・本数・大きさは Config の WazaMitame 節の Tame（行の無い
-- 武器種は何も出さない。人物 ID の分岐は書かない）。
--
-- - 丸い光・輪・細い集中線は使わない（返しの溜めの光は本人が「変」と言った）。軌跡と同じ一筆の絵（KataKazari.E.HITO）を使う
-- - 線は外の点から骨への曲がった道を、頭が先に走り、尾が追いついて消える。道の終わりは毎フレームの骨の位置なので、体の動きに付く
-- - 体を隠さないよう、線は奥へずらして描く（ZOffset）。体が手前に写る
-- - 時刻はサーバーの行動の時間軸の、最初の判定まで。攻撃の速さで伸び縮みし、遅れて知っても当たりの前に吸い切る。行動が替わったら
--   その場で消す
-- - 台と帯は体ごとに 1 組作って使い回す

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ActionState = require(ReplicatedStorage.Shared.ActionState)
local Config = require(ReplicatedStorage.Shared.Config)
local KataKazari = require(script.Parent.Parent.KataKazari)
local WazaEgakuDogu = require(script.Parent.Parent.WazaEgakuDogu)

type Bamen = WazaEgakuDogu.Bamen
type Kai = WazaEgakuDogu.Kai

-- 線の始まる向き（右・上・後ろ。体の向きから見た値）。後ろのカメラから、体の左右と頭の上に見える所だけ（背中には重ねない）。
-- 1 回に出る線（Kazu ÷ Nami 本）がどこから見ても周りに散るように並べる
local MUKI = {
	Vector3.new(-1, -0.2, 0.1),
	Vector3.new(1, 0.16, 0.1),
	Vector3.new(-0.36, 0.9, 0),
	Vector3.new(1, -0.26, 0.1),
	Vector3.new(-0.9, 0.42, 0),
	Vector3.new(0.5, 0.86, 0),
}
-- 道のふくらみ（離れに対して。どの線も同じ回りに曲げ、巻き込むように見せる）
local FUKURAMI = 0.42
-- 頭と尾の進み方（1 本の秒の割合）。頭は ATAMA で骨へ着き、尾は O まで始めの所に残ってから追いつく。間は道の長さの筆が見える
local ATAMA = 0.42
local O = 0.24
local O_RUIJO = 1.5
-- 幅: 頭と尾の割合と、始めの太さの割合（吸い込まれるほど太くなる）
local ATAMA_HABA = 1
local O_HABA = 0.5
local HAJIME_HABA = 0.7
-- 濃さ・光・下に敷く濃い同じ形の幅と透明度と暗さ（KataFude の一筆と同じ考え方）
local TOUMEI = 0.05
local HIKARI = 0.35
local KAGE_HABA = 1.16
local KAGE_TOUMEI = 0.35
local KAGE_KURAI = 0.38
-- 体より奥へずらす長さ
local OKU = -1.2
local KIZAMI = 14

type Sen = { moto: Attachment, saki: Attachment, ue: Beam, kage: Beam }
type Kumi = { dai: Part, sen: { Sen }, kai: number }

local kumis: { [Model]: Kumi } = {}
local kaisu = 0

local function tameOf(bamen: Bamen): (Config.WazaTameDef?, Config.WazaMitameKumiDef?)
	if bamen.action ~= "ChargeKogeki" then
		return nil, nil
	end
	local kumi = Config.WazaMitame.Bukishu[bamen.definition.bukishu]
	return if kumi then kumi.Tame else nil, kumi
end

local function obi(moto: Attachment, saki: Attachment, parent: Instance): Beam
	local beam = Instance.new("Beam")
	beam.Attachment0 = moto
	beam.Attachment1 = saki
	beam.FaceCamera = true
	beam.Segments = KIZAMI
	beam.Texture = KataKazari.E.HITO
	beam.TextureMode = Enum.TextureMode.Stretch
	beam.TextureLength = 1
	beam.TextureSpeed = 0
	beam.LightInfluence = 0
	beam.Enabled = false
	beam.Parent = parent
	return beam
end

local function kumiOf(character: Model, kazu: number): Kumi
	local kumi = kumis[character]
	if not kumi or kumi.dai.Parent == nil then
		kumi = { dai = WazaEgakuDogu.dai("Tame"), sen = {}, kai = 0 }
		kumis[character] = kumi
	end
	for index = #kumi.sen + 1, kazu do
		local moto, saki = Instance.new("Attachment"), Instance.new("Attachment")
		moto.Parent, saki.Parent = kumi.dai, kumi.dai
		local ue, kage = obi(moto, saki, kumi.dai), obi(moto, saki, kumi.dai)
		ue.ZOffset, kage.ZOffset = OKU, OKU - 0.05
		kumi.sen[index] = { moto = moto, saki = saki, ue = ue, kage = kage }
	end
	return kumi
end

local function kakusu(kumi: Kumi)
	for _, sen in kumi.sen do
		sen.ue.Enabled, sen.kage.Enabled = false, false
	end
end

-- 体の骨 name の、動きの付いた今の位置（骨の無い体は同じ名前の部品。どちらも無ければ体の真ん中）
local function honeIchi(character: Model, name: string, root: BasePart): Vector3
	local hone = character:FindFirstChild(name, true)
	if hone and hone:IsA("Bone") then
		return hone.TransformedWorldCFrame.Position
	elseif hone and hone:IsA("BasePart") then
		return hone.Position
	end
	return root.Position
end

-- 向き muki を X 軸にした、位置 ichi の座標（Beam の曲がりは付け根の X 軸の向き）
local function xMuki(ichi: Vector3, muki: Vector3): CFrame
	if muki.Magnitude < 1e-3 then
		return CFrame.new(ichi)
	end
	return CFrame.lookAt(ichi, ichi + muki) * CFrame.Angles(0, math.pi / 2, 0)
end

-- 外の点 a から骨 b への、中の点 c で曲がる道の u〜v の区間に、線 sen を張る（頭は v の側）
local function haru(sen: Sen, a: Vector3, c: Vector3, b: Vector3, u: number, v: number)
	local function ten(p: number, q: number): Vector3
		return a * ((1 - p) * (1 - q)) + c * ((1 - p) * q + p * (1 - q)) + b * (p * q)
	end
	local o, atama, naka = ten(u, u), ten(v, v), ten(u, v)
	sen.moto.WorldCFrame = xMuki(atama, naka - atama)
	sen.saki.WorldCFrame = xMuki(o, o - naka)
	local magari0, magari1 = (naka - atama).Magnitude * 2 / 3, (o - naka).Magnitude * 2 / 3
	for _, beam in { sen.ue, sen.kage } do
		beam.CurveSize0, beam.CurveSize1 = magari0, magari1
	end
end

local function joken(bamen: Bamen): boolean
	local tame = tameOf(bamen)
	return tame ~= nil and tame.Hone[bamen.step or 1] ~= nil and #ActionState.hits(bamen.timeline) > 0
end

local function hajime(bamen: Bamen): Kai
	local def, mitame = tameOf(bamen)
	local tame = def :: Config.WazaTameDef
	local dogu = WazaEgakuDogu.dogu
	local kami = dogu.iroOf((mitame :: Config.WazaMitameKumiDef).Iro)
	local momo = dogu.iroOf((mitame :: Config.WazaMitameKumiDef).Iro2)
	local kage = Color3.new():Lerp(kami, KAGE_KURAI)
	local hone = tame.Hone[bamen.step or 1]
	local t1 = ActionState.hits(bamen.timeline)[1].at
	local owari = math.max(t1 - tame.Owari, 0.05)
	-- 1 本が走る秒と、次の回の線を出す間、1 回の本数
	local hashiru = owari * tame.Hashiru
	local aida = (owari - hashiru) / math.max(tame.Nami - 1, 1)
	local hitonami = math.ceil(tame.Kazu / tame.Nami)
	local kumi = kumiOf(bamen.character, tame.Kazu)
	kaisu += 1
	local kono = kaisu
	kumi.kai = kono
	kakusu(kumi)
	for _, sen in kumi.sen do
		sen.ue.Color = ColorSequence.new(momo, kami)
		sen.ue.LightEmission = HIKARI
		sen.ue.Transparency = NumberSequence.new(TOUMEI)
		sen.kage.Color = ColorSequence.new(kage)
		sen.kage.LightEmission = 0
		sen.kage.Transparency = NumberSequence.new(KAGE_TOUMEI)
	end

	local function koshin(t: number, root: BasePart): boolean
		if kumi.kai ~= kono or kumi.dai.Parent == nil then
			return false
		end
		if t >= owari then
			kakusu(kumi)
			return false
		end
		kumi.dai.Position = root.Position
		local mae, migi = WazaEgakuDogu.mukiOf(root)
		local ashimoto = WazaEgakuDogu.ashimotoOf(bamen.character, root)
		for ban = 1, tame.Kazu do
			local sen = kumi.sen[ban]
			local u = (t - aida * ((ban - 1) // hitonami)) / hashiru
			if u <= 0 or u >= 1 then
				sen.ue.Enabled, sen.kage.Enabled = false, false
				continue
			end
			local b = honeIchi(bamen.character, hone[(ban - 1) % #hone + 1], root)
			local muki = MUKI[(ban - 1) % #MUKI + 1]
			local soto = (migi * muki.X + Vector3.yAxis * muki.Y - mae * muki.Z).Unit
			local a = root.Position + soto * tame.Kyori
			a = Vector3.new(a.X, math.max(a.Y, ashimoto + 0.6), a.Z)
			local he = b - a
			-- 後ろから見て右回りに巻き込む
			local c = a + he * 0.5 + mae:Cross(he) * -FUKURAMI
			local atama = 1 - (1 - math.min(u / ATAMA, 1)) ^ 2
			haru(sen, a, c, b, math.max((u - O) / (1 - O), 0) ^ O_RUIJO, atama)
			local haba = tame.Haba * (HAJIME_HABA + (1 - HAJIME_HABA) * u)
			sen.ue.Width0, sen.ue.Width1 = haba * ATAMA_HABA, haba * O_HABA
			sen.kage.Width0, sen.kage.Width1 = haba * ATAMA_HABA * KAGE_HABA, haba * O_HABA * KAGE_HABA
			sen.ue.Enabled, sen.kage.Enabled = true, true
		end
		return true
	end

	return {
		koshin = koshin,
		yameru = function()
			if kumi.kai == kono then
				kakusu(kumi)
				kumi.kai = 0
			end
		end,
		tsuzukuKara = t1,
	}
end

local function wasureru(character: Model)
	local kumi = kumis[character]
	if kumi then
		kumis[character] = nil
		kumi.dai:Destroy()
	end
end

return { joken = joken, hajime = hajime, wasureru = wasureru } :: WazaEgakuDogu.Egakite
