--!strict
-- 咲耶（手裏剣）の通常 3 段の見た目の描き手（#430。本人の依頼 2026-12-08「エフェクトない場合はなんらか術っぽいエフェクトが
-- 出るようにしといて」を、岩爺と同じ作りの咲耶へ広げた PM判断）。種類（型の Enshutsu の Kind）→ 描き手の表を返す
-- （形と道具は KataEgakuDogu.luau。呼ぶのは KataEnshutsuController）。大きさと位置の計算は ReplicatedStorage.Shared の
-- SakuyaEnshutsu（判定の直線の中に収める決まりは SakuyaEnshutsu.spec.luau）。
--
-- 色は乱舞（KataEnshutsuController の Shuriken）と同じ桃。素材は部品（Neon）と帯（Beam。絵は KataKazari のかすれた筆の跡）と、
-- エンジンの組み込みの粒の絵。ここの関数は乱舞（SakuyaRanbu。KataEnshutsuController と SakuyaArashi.luau）からは呼ばれない。
-- 飛ぶ手裏剣そのものは、判定の見た目（Mitame の Shuriken。NageShurikenController）が今までどおり描く。ここは足すだけ。
--
-- - 3 段に共通: 投げる時、手裏剣の出る手元（右の手首。NageShurikenController の teOf と同じ関節）で桜の粒が少し散り、飛ぶ
--   手裏剣の後ろに桃の残光の帯が伸びる（帯の先は手裏剣の今の所。手裏剣が届いた後、後ろの端が追いついて消える）。
--   帯は、かすれた筆の跡の絵を桃で出す（#557。前は絵の無い帯を光らせていて、白い三角の板に見えた）。
--   手元の十字の閃きは消した（本人の指示 2026-12-14「白いばってんのエフェクトが出るがダサいので辞めて」）
-- - SakuyaTobi（3 段目・跳んで打ち下ろし）だけ: 手裏剣の届いた所に、花びら（Kazu 枚）が輪に散って消える
--   （輪は水平で、高さは足もとから 3.6 より下げない）
--
-- 飛ぶ道は、本物の手裏剣と同じ（個体の Attribute の KataNage…。投げた手元から、壁で打ち切られた判定の直線の端へ。
-- ShurikenMitame.kataMichiOf）。見た目は直線の幅と届く長さの中に収め、地面には何も置かない（足元の予兆を覆わない）。
-- 飛ぶ間の見た目は dogu.tasu に渡し、続きの型（Tsugi）が始まっても手裏剣が届くまで残す

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Appearance = require(ReplicatedStorage.Shared.Appearance)
local Kiseki = require(ReplicatedStorage.Shared.Kiseki)
local SakuyaEnshutsu = require(ReplicatedStorage.Shared.SakuyaEnshutsu)
local ShurikenMitame = require(ReplicatedStorage.Shared.ShurikenMitame)
local KataEgakuDogu = require(script.Parent.Parent.KataEgakuDogu)
local KataKazari = require(script.Parent.Parent.KataKazari)

type Dogu = KataEgakuDogu.Dogu
type Bamen = KataEgakuDogu.Bamen

-- 残光の帯の、後ろの端の太さと、手裏剣の側の透明度（手裏剣と、手裏剣の短い残光が透けて見える）、光の足し込み（白く
-- 飛ばさない）、手裏剣の側の色で淡い桃（Iro）へ濃い桃（Iro2）を混ぜる割合
local OBI_ATO = 0.15
local OBI_TOUMEI = 0.2
local OBI_HIKARI = 0.5
local OBI_MAZE = 0.5
-- 花びらの厚みと、外の先を持ち上げる角度、輪の高さの下限（足もとから。周りを囲む下忍の頭より上）
local HANA_ATSUSA = 0.08
local HANA_AGE = math.rad(22)
local HANA_SHITA = 3.6
-- 桜の粒の大きさ
local TSUBU_OKISA = 0.45

-- 型ごとの形（花びらの輪を出すか。SakuyaEnshutsu.KATACHI）
type Katachi = SakuyaEnshutsu.Katachi

-- 関節がまだ届いていない体を探し直す秒
local SAGASU_KANKAKU = 1

-- 手裏剣の出る手元の関節（個体 → 関節と、次に探し直す時刻。体が消えたら一緒に消える）
local teNoKansetsu: { [Model]: { joint: Instance?, tsugi: number } } = setmetatable({}, { __mode = "k" }) :: any

-- 体の向き（水平）
local function mukiOf(root: BasePart): Vector3
	local look = root.CFrame.LookVector
	local muki = Vector3.new(look.X, 0, look.Z)
	return if muki.Magnitude > 0.01 then muki.Unit else Vector3.new(0, 0, -1)
end

-- 手裏剣の出る手元の今の位置（NageShurikenController の teOf と同じ。骨の体は右の手首の骨、R15 の体は右手の部品。
-- 無ければ体の位置）
local function teOf(model: Model, root: BasePart): Vector3
	local oboe = teNoKansetsu[model]
	if not oboe then
		oboe = { joint = nil, tsugi = 0 }
		teNoKansetsu[model] = oboe
	end
	local joint = oboe.joint
	if joint and not joint:IsDescendantOf(model) then
		joint = nil
	end
	if not joint and os.clock() >= oboe.tsugi then
		oboe.tsugi = os.clock() + SAGASU_KANKAKU
		if Appearance.isBoneBody(model) then
			local name = Kiseki.boneOf("RightWrist") or "RightHand"
			for _, descendant in model:GetDescendants() do
				if descendant:IsA("Bone") and descendant.Name == name then
					joint = descendant
					break
				end
			end
		else
			joint = model:FindFirstChild("RightHand")
		end
	end
	oboe.joint = joint
	if joint and joint:IsA("Bone") then
		return joint.TransformedWorldCFrame.Position
	elseif joint and joint:IsA("BasePart") then
		return joint.Position
	end
	return root.Position
end

local function numberAttribute(instance: Instance, name: string): number?
	local value = instance:GetAttribute(name)
	return if type(value) == "number" then value else nil
end

-- 投げた時。手元の桜の粒、飛ぶ手裏剣の後ろの残光の帯、（wa の型は）届いた所の花びらの輪
local function nageru(dogu: Dogu, bamen: Bamen, katachi: Katachi)
	local def = bamen.def
	local model = bamen.model
	local root = bamen.root
	local haba = SakuyaEnshutsu.habaOf(bamen.kata)
	local iro, iro2 = dogu.iroOf(def.Iro), dogu.iroOf(def.Iro2)
	local kazu = math.max(math.floor(def.Kazu), 1)
	local tsubuHayasa = SakuyaEnshutsu.tsubuHayasaOf(haba)
	-- 飛ぶ道は、本物の手裏剣と同じ（投げた手元から、壁で打ち切られた判定の直線の端へ。向き・届く長さ・速さは個体の
	-- Attribute。届いていなければ体の向きと型の判定の値）
	local te = teOf(model, root)
	local todoitaMuki = model:GetAttribute(ShurikenMitame.KATA_NAGE_MUKI)
	local muki = if typeof(todoitaMuki) == "Vector3" and todoitaMuki.Magnitude > 0.01
		then todoitaMuki.Unit
		else mukiOf(root)
	local nagasa = SakuyaEnshutsu.todokuOf(bamen.kata, numberAttribute(model, ShurikenMitame.KATA_NAGE_NAGASA))
	local hayasa = SakuyaEnshutsu.hayasaOf(bamen.kata, numberAttribute(model, ShurikenMitame.KATA_NAGE_HAYASA))
	local michi, kyori = ShurikenMitame.kataMichiOf(te :: any, root.Position :: any, muki :: any, nagasa)
	local forward: Vector3 = michi :: any
	local facing = CFrame.lookAt(te, te + forward)
	-- 投げてから経った秒（遅れて見え始めた時は、手裏剣の今の所から）
	local nageAt = numberAttribute(model, ShurikenMitame.KATA_NAGE_AT)
	local okure = if nageAt then math.max(workspace:GetServerTimeNow() - nageAt, 0) else 0

	-- 手元の桜の粒
	dogu.chirasu(te, dogu.KIRAMEKI, iro2, kazu, TSUBU_OKISA, tsubuHayasa)
	if hayasa <= 0 then
		return
	end

	-- 残光の帯（見えない台を手裏剣の今の所に置き、後ろの端を Nokori 秒前の所へ伸ばす）
	local dai = dogu.buhin(Vector3.new(0.2, 0.2, 0.2), iro, 1)
	dai.CFrame = facing
	local saki = Instance.new("Attachment")
	saki.Parent = dai
	local ato = Instance.new("Attachment")
	ato.Parent = dai
	local obi = Instance.new("Beam")
	obi.Attachment0 = saki
	obi.Attachment1 = ato
	obi.FaceCamera = true
	obi.Segments = 1
	obi.Width0 = SakuyaEnshutsu.obiFutosaOf(haba)
	obi.Width1 = OBI_ATO
	obi.Texture = KataKazari.E.KASURE
	obi.TextureMode = Enum.TextureMode.Stretch
	obi.TextureLength = 1
	obi.TextureSpeed = 0
	obi.Color = ColorSequence.new(iro:Lerp(iro2, OBI_MAZE), iro2)
	obi.Transparency = NumberSequence.new(OBI_TOUMEI, 1)
	obi.LightEmission = OBI_HIKARI
	obi.LightInfluence = 0
	obi.Parent = dai

	-- 花びらの輪（3 段目）。手裏剣の届く端から輪の半径だけ手前を中心に、水平に散る。先に作って隠しておく
	local hana: { Part } = {}
	local hankei = SakuyaEnshutsu.hanaHankeiOf(haba, kyori)
	if katachi.wa and hankei > 0 then
		for index = 1, kazu do
			hana[index] = dogu.buhin(Vector3.new(0.1, HANA_ATSUSA, 0.1), if index % 2 == 1 then iro2 else iro, 1)
		end
	end
	local todoita = te + forward * SakuyaEnshutsu.hanaChushinOf(haba, kyori)
	local chushin = Vector3.new(todoita.X, math.max(todoita.Y, bamen.ashimoto + HANA_SHITA), todoita.Z)
	local hanaBase = CFrame.lookAt(chushin, chushin + muki)
	local tobu = SakuyaEnshutsu.tobuByoOf(kyori, hayasa)
	local chitta = false
	dogu.tasu({
		hajime = os.clock(),
		nagasa = math.max(SakuyaEnshutsu.owariOf(def, kyori, hayasa, #hana > 0) - okure, 0),
		koshin = function(t: number)
			local keika = okure + t
			local mae, ushiro = SakuyaEnshutsu.obiOf(def, kyori, hayasa, keika)
			dai.CFrame = facing + forward * mae
			ato.Position = Vector3.new(0, 0, mae - ushiro)
			if #hana == 0 or keika < tobu then
				return
			end
			if not chitta then
				chitta = true
				dogu.chirasu(chushin, dogu.KIRAMEKI, iro2, kazu * 2, TSUBU_OKISA, tsubuHayasa)
			end
			local katachiHana = SakuyaEnshutsu.hanaOf(def, hankei, keika - tobu)
			if not katachiHana then
				return
			end
			local toumei = dogu.toumeiOf(0.05, katachiHana.kosa)
			for index, part in hana do
				part.Size = Vector3.new(katachiHana.haba, HANA_ATSUSA, katachiHana.nagasa)
				part.CFrame = hanaBase
					* CFrame.Angles(0, katachiHana.mawari + (index - 1) * math.pi * 2 / #hana, 0)
					* CFrame.new(0, 0, -katachiHana.oku)
					* CFrame.Angles(HANA_AGE, 0, 0)
				part.Transparency = toumei
			end
		end,
		kesu = function()
			dai:Destroy()
			dogu.kesuAll(hana)
		end,
	})
end

local function egakiteOf(katachi: Katachi): KataEgakuDogu.Egakite
	return {
		atari = function(dogu: Dogu, bamen: Bamen, _ban: number, _kazu: number)
			nageru(dogu, bamen, katachi)
		end,
	}
end

-- 種類ごとの描き手（1 段目 SakuyaUchi・2 段目 SakuyaKaeshi・3 段目 SakuyaTobi）
local hyo: { [string]: KataEgakuDogu.Egakite } = {}
for kind, katachi in SakuyaEnshutsu.KATACHI do
	hyo[kind] = egakiteOf(katachi)
end

return hyo
