--!strict
-- 獣の体（#383 #384。宇迦の伏兵の狐火、イズナの隊の管狐、狐火頭）の動きを、骨の Bone.Transform に書く。動きの表と読み方は
-- ReplicatedStorage.Shared.Kemono（公開したアニメーションの ID は使わない）。判定と命中はサーバーだけが決め、ここは見た目だけ。
--
-- - 部隊の下忍の個体（workspace.Enemies の子）と将の個体（workspace.JoninKotai の子）のうち、Attribute の Kemono がある体を
--   出入りで覚え、物理を進める前（PreSimulation）に骨へ書く。獣の体はアニメーションを流さないので、毎回すべての骨の Transform を
--   表の姿で書き直す（Transform は複製されないので、全員の画面でここが書く）
-- - 待機と走りは体の水平の速さで選び（Kemono.idoOf）、IdoFade 秒で重ねて移る。走りは体の速さに合わせた速さで流す
-- - 攻撃と被弾の反応の動きは、体の Attribute（Kemono.MEI・AT・UTSU。サーバーが書く）から、サーバーの時刻で秒を出して重ねる。
--   決めの姿の後に体が歩き出した攻撃は De 秒で戻し、Attribute が消えたら Modori 秒で戻す。次の動きが来たら、前の動きの姿を
--   止めたまま Iri 秒で抜き、新しい動きを Iri 秒で入れる（続けて受けた怯み・攻撃から怯み・飛んでから倒れるで、立った姿へ戻らない）
-- - 書く間隔はカメラからの距離で落とす（Config.luau の Kemono 節の Kankaku）。出入りした体は最初のコマで必ず書く
-- - 尻尾振り（Shippo）の furi の間は、尻尾の根元と先の骨（Kemono 節の Honoo）の間に炎の帯（Trail）を引く（自分の画面にだけ作る）。
--   骨の Attachment は Transform を書いた後の位置で動かないので、Terrain に置いた Attachment を骨の TransformedWorldCFrame へ
--   毎コマ動かして帯を引く
-- - 確かめる用に、自分の画面の workspace.KemonoKiroku の Attribute に、覚えている体の数（Kazu）と、動きを書き始めた回数を
--   「<表の ID>_<動き>」で、炎を出し始めた回数を「<表の ID>_Honoo」で書く

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Karada = require(ReplicatedStorage.Shared.Karada)
local Kemono = require(ReplicatedStorage.Shared.Kemono)

local KemonoController = {}

-- 獣の体を探すフォルダ（EnemyService と JoninKotaiService が作る）
local FOLDERS = { Enemies = true, JoninKotai = true } :: { [string]: boolean }
local KIROKU_FOLDER = "KemonoKiroku"
-- 骨がまだ届いていない体を探し直す秒
local SAGASU_KANKAKU = 1

-- 攻撃か反応の動き。t は始めてからの秒、clipT はクリップの秒、omomi は重ね具合、modori は Attribute が消えて戻している間の
-- 1 秒あたりの戻し量（戻していなければ nil）
type Dosa = {
	clip: Kemono.Clip,
	mei: string,
	at: number,
	t: number,
	clipT: number,
	omomi: number,
	aruki: number?,
	modori: number?,
}

-- 尻尾の炎の帯と、根元と先の骨
type Honoo = {
	moto: Attachment,
	saki: Attachment,
	trail: Trail,
	motoHone: Bone,
	sakiHone: Bone,
	deteiru: boolean,
}

type Entry = {
	model: Model,
	id: string,
	hyo: Kemono.Hyo,
	bones: { Bone }?,
	root: BasePart?,
	nextTry: number,
	-- 書く間隔をずらす番号と、書かずにためた秒、最初のコマか
	phase: number,
	tame: number,
	hajime: boolean,
	-- 待機か走りと、その秒。切り替えの前の動きと秒、重ねる割合（0 で前、1 で今）
	ido: string,
	idoT: number,
	mae: string?,
	maeT: number,
	fade: number,
	stillSince: number?,
	dosa: Dosa?,
	-- 次の動きが来たので抜いている前の動き（クリップの秒は止めたまま）
	deru: Dosa?,
	honoo: Honoo?,
	honooTry: boolean,
}

local entries: { [Model]: Entry } = {}
local kiroku: Folder? = nil
local frame = 0
-- 姿の値の列（使い回す。一番骨の多い表の大きさ）
local ATAI_KAZU = 0
for _, hyo in Kemono.HYO do
	ATAI_KAZU = math.max(ATAI_KAZU, Kemono.ataiKazuOf(hyo))
end
local idoAtai: { number } = table.create(ATAI_KAZU, 0)
local maeAtai: { number } = table.create(ATAI_KAZU, 0)
local dosaAtai: { number } = table.create(ATAI_KAZU, 0)

local function kazoeru(key: string)
	local folder = kiroku
	if not folder then
		return
	end
	local kazu = folder:GetAttribute(key)
	folder:SetAttribute(key, (if type(kazu) == "number" then kazu else 0) + 1)
end

local function kazuWoKaku()
	local folder = kiroku
	if not folder then
		return
	end
	local kazu = 0
	for _ in entries do
		kazu += 1
	end
	folder:SetAttribute("Kazu", kazu)
end

local function sagasu(entry: Entry)
	local model = entry.model
	local part = model:FindFirstChild(Karada.PART)
	local root = model:FindFirstChild("HumanoidRootPart")
	if not (part and part:IsA("BasePart") and root and root:IsA("BasePart")) then
		return
	end
	local found: { [string]: Bone } = {}
	for _, bone in part:GetDescendants() do
		if bone:IsA("Bone") then
			found[bone.Name] = bone
		end
	end
	local bones: { Bone } = {}
	for index, name in entry.hyo.hone do
		local bone = found[name]
		if not bone then
			return
		end
		bones[index] = bone
	end
	entry.bones, entry.root = bones, root
end

-- 尻尾の炎の帯を作る。炎の骨の無い表と、骨がまだ届いていない体は nil
local function honooWoTsukuru(entry: Entry): Honoo?
	local names = Config.Kemono.Honoo.Hone[entry.id]
	if not names then
		return nil
	end
	local part = entry.model:FindFirstChild(Karada.PART)
	if not part then
		return nil
	end
	local motoHone = part:FindFirstChild(names[1], true)
	local sakiHone = part:FindFirstChild(names[2], true)
	if not (motoHone and motoHone:IsA("Bone") and sakiHone and sakiHone:IsA("Bone")) then
		return nil
	end
	local params = Config.Kemono.Honoo
	local terrain = workspace.Terrain
	local moto = Instance.new("Attachment")
	moto.Name = "KemonoHonooMoto"
	moto.Parent = terrain
	local saki = Instance.new("Attachment")
	saki.Name = "KemonoHonooSaki"
	saki.Parent = terrain
	local trail = Instance.new("Trail")
	trail.Name = "KemonoHonoo"
	trail.Attachment0 = moto
	trail.Attachment1 = saki
	trail.Lifetime = params.Jumyo
	trail.MinLength = 0.05
	trail.LightEmission = params.Hikari
	trail.LightInfluence = 0
	trail.FaceCamera = false
	local a, b = params.Iro[1], params.Iro[2]
	trail.Color = ColorSequence.new(Color3.fromRGB(a[1], a[2], a[3]), Color3.fromRGB(b[1], b[2], b[3]))
	trail.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, params.Toumei),
		NumberSequenceKeypoint.new(0.5, 0.45),
		NumberSequenceKeypoint.new(1, 1),
	})
	trail.WidthScale = NumberSequence.new(1, 0.4)
	trail.Enabled = false
	trail.Parent = terrain
	return { moto = moto, saki = saki, trail = trail, motoHone = motoHone, sakiHone = sakiHone, deteiru = false }
end

local function honooWoKesu(entry: Entry)
	local honoo = entry.honoo
	if honoo then
		honoo.trail:Destroy()
		honoo.moto:Destroy()
		honoo.saki:Destroy()
		entry.honoo = nil
	end
end

-- 尻尾振りの furi の間だけ、炎の帯を出す。出している間は帯の両端を骨の今の位置へ動かす
local function honooWoAwaseru(entry: Entry, dasu: boolean)
	if dasu and not entry.honoo and not entry.honooTry then
		entry.honooTry = true
		entry.honoo = honooWoTsukuru(entry)
	end
	local honoo = entry.honoo
	if not honoo then
		return
	end
	if dasu then
		honoo.moto.WorldPosition = honoo.motoHone.TransformedWorldCFrame.Position
		honoo.saki.WorldPosition = honoo.sakiHone.TransformedWorldCFrame.Position
	end
	if dasu ~= honoo.deteiru then
		honoo.deteiru = dasu
		honoo.trail.Enabled = dasu
		if dasu then
			kazoeru(`{entry.id}_Honoo`)
		end
	end
end

local function hayasaOf(root: BasePart): number
	if root.Anchored then
		return 0
	end
	local velocity = root.AssemblyLinearVelocity
	return math.sqrt(velocity.X * velocity.X + velocity.Z * velocity.Z)
end

-- 攻撃か反応の動きを、体の Attribute から決め直して秒を進める
local function dosaWoSusumeru(entry: Entry, dt: number, serverNow: number, speed: number)
	local deru = entry.deru
	if deru then
		deru.omomi -= dt * (deru.modori or 0)
		if deru.omomi <= 0 or deru.modori == nil then
			entry.deru = nil
		end
	end
	local model = entry.model
	local mei = model:GetAttribute(Kemono.MEI)
	local at = model:GetAttribute(Kemono.AT)
	local utsu = model:GetAttribute(Kemono.UTSU)
	local clip = if type(mei) == "string" and type(at) == "number" then entry.hyo.clips[mei] else nil
	local dosa = entry.dosa
	if clip and type(mei) == "string" and type(at) == "number" then
		if not dosa or dosa.at ~= at or dosa.mei ~= mei or dosa.modori then
			-- 前の動きは姿を止めたまま Iri 秒で抜く（新しい動きは Iri 秒で入る）
			if dosa and dosa.omomi > 0 then
				local nuku = dosa.omomi / math.max(Config.Kemono.Iri, 0.01)
				dosa.modori = math.max(dosa.modori or 0, nuku)
				entry.deru = dosa
			end
			dosa = { clip = clip, mei = mei, at = at, t = 0, clipT = 0, omomi = 0, aruki = nil, modori = nil }
			entry.dosa = dosa
			kazoeru(`{entry.id}_{mei}`)
		end
		local current = dosa :: Dosa
		current.t = serverNow - at
		current.clipT = Kemono.jikanOf(clip.utsu, if type(utsu) == "number" then utsu else nil, current.t)
		local omomi = Kemono.omomiOf(clip, current.t, current.clipT)
		-- 決めの姿の後に歩き出した攻撃は、終わりを待たずに戻す
		local aruki = current.aruki
		if
			not aruki
			and Kemono.KOGEKI[mei]
			and current.clipT > (clip.utsu or 0)
			and speed > Config.GeninMotion.MoveThreshold
		then
			aruki = omomi
		end
		if aruki then
			aruki = math.max(aruki - dt / Config.Kemono.De, 0)
			current.aruki = aruki
			omomi = math.min(omomi, aruki)
		end
		current.omomi = omomi
		return
	end
	if not dosa then
		return
	end
	-- Attribute が消えた（反応が終わった・起き上がった・型をやめた）。クリップの秒は止めたまま戻す
	local modori = dosa.modori
	if not modori then
		modori = math.max(dosa.omomi, 0.01) / math.max(Config.Kemono.Modori, 0.01)
		dosa.modori = modori
	end
	dosa.omomi -= dt * (modori :: number)
	if dosa.omomi <= 0 then
		entry.dosa = nil
	end
end

-- 体の骨を 1 回書く。dt は前に書いてからの秒
local function step(entry: Entry, dt: number, serverNow: number)
	local bones, root = entry.bones, entry.root
	if not bones or not root then
		return
	end
	local hyo = entry.hyo
	local scale = entry.model:GetScale()
	local speed = hayasaOf(root)
	local now = os.clock()
	if speed > Config.GeninMotion.MoveThreshold then
		entry.stillSince = nil
	elseif not entry.stillSince then
		entry.stillSince = now
	end
	local stillSince = entry.stillSince
	local ido = Kemono.idoOf(entry.ido, speed, if stillSince then now - stillSince else 0)
	if ido ~= entry.ido then
		entry.mae, entry.maeT, entry.fade = entry.ido, entry.idoT, 0
		entry.ido, entry.idoT = ido, 0
	end
	local bai = if ido == Kemono.HASHIRU then Kemono.hashiruBaiOf(hyo, speed, scale) else 1
	entry.idoT += dt * bai
	local mae = entry.mae
	if mae then
		entry.maeT += dt
		entry.fade += dt / math.max(Config.Kemono.IdoFade, 0.01)
		if entry.fade >= 1 then
			entry.mae = nil
		end
	end
	dosaWoSusumeru(entry, dt, serverNow, speed)

	-- 姿を重ねる（待機か走り → 切り替えの前の動きと重ねる → 攻撃か反応の動きを重ねる）
	Kemono.yomu(hyo, hyo.clips[entry.ido], entry.idoT, idoAtai)
	if entry.mae and hyo.clips[entry.mae] then
		Kemono.yomu(hyo, hyo.clips[entry.mae :: string], entry.maeT, maeAtai)
		local f = math.clamp(entry.fade, 0, 1)
		Kemono.mazeru(hyo, maeAtai, idoAtai, f * f * (3 - 2 * f), idoAtai)
	end
	local deru = entry.deru
	if deru and deru.omomi > 0 then
		Kemono.yomu(hyo, deru.clip, deru.clipT, dosaAtai)
		Kemono.mazeru(hyo, idoAtai, dosaAtai, math.clamp(deru.omomi, 0, 1), idoAtai)
	end
	local dosa = entry.dosa
	if dosa and dosa.omomi > 0 then
		Kemono.yomu(hyo, dosa.clip, dosa.clipT, dosaAtai)
		Kemono.mazeru(hyo, idoAtai, dosaAtai, math.clamp(dosa.omomi, 0, 1), idoAtai)
	end
	local ichi = #hyo.hone * 4
	for index, bone in bones do
		local i = (index - 1) * 4
		if index == 1 then
			bone.Transform = CFrame.new(
				idoAtai[ichi + 1] * scale,
				idoAtai[ichi + 2] * scale,
				idoAtai[ichi + 3] * scale,
				idoAtai[i + 1],
				idoAtai[i + 2],
				idoAtai[i + 3],
				idoAtai[i + 4]
			)
		else
			bone.Transform = CFrame.new(0, 0, 0, idoAtai[i + 1], idoAtai[i + 2], idoAtai[i + 3], idoAtai[i + 4])
		end
	end
	honooWoAwaseru(
		entry,
		dosa ~= nil
			and dosa.mei == Kemono.SHIPPO
			and dosa.modori == nil
			and dosa.omomi > 0.5
			and Kemono.furiChuka(dosa.clip, dosa.clipT)
	)
end

-- このコマに書くか。カメラから遠い・後ろの体は間隔を落とす。最初のコマと炎を出している体は毎コマ
local function kakuka(entry: Entry, root: BasePart, camera: Camera?): boolean
	if entry.hajime or (entry.honoo and entry.honoo.deteiru) or not camera then
		return true
	end
	local params = Config.Kemono.Kankaku
	local kara = root.Position - camera.CFrame.Position
	local kyori = kara.Magnitude
	local koma
	if kyori <= params.Chikai then
		koma = 1
	elseif kara:Dot(camera.CFrame.LookVector) < 0 or kyori > params.Tooi then
		koma = params.SotoKoma
	elseif kyori <= params.Naka then
		koma = params.NakaKoma
	else
		koma = params.TooiKoma
	end
	return koma <= 1 or (frame + entry.phase) % koma == 0
end

local function oboeru(child: Instance)
	if not child:IsA("Model") or entries[child] then
		return
	end
	local id = Kemono.idOf(child)
	local hyo = if id then Kemono.HYO[id] else nil
	if not id or not hyo then
		return
	end
	entries[child] = {
		model = child,
		id = id,
		hyo = hyo,
		bones = nil,
		root = nil,
		nextTry = 0,
		phase = math.random(0, 59),
		tame = 0,
		hajime = true,
		ido = Kemono.TAIKI,
		idoT = math.random() * hyo.clips.Taiki.length,
		mae = nil,
		maeT = 0,
		fade = 1,
		stillSince = nil,
		dosa = nil,
		deru = nil,
		honoo = nil,
		honooTry = false,
	}
	kazuWoKaku()
end

local function wasureru(child: Instance)
	local entry = entries[child :: Model]
	if entry then
		honooWoKesu(entry)
		entries[child :: Model] = nil
		kazuWoKaku()
	end
end

local function mihari(folder: Instance)
	if not FOLDERS[folder.Name] or not folder:IsA("Folder") then
		return
	end
	folder.ChildAdded:Connect(oboeru)
	folder.ChildRemoved:Connect(wasureru)
	for _, child in folder:GetChildren() do
		oboeru(child)
	end
end

function KemonoController.start()
	local created = Instance.new("Folder")
	created.Name = KIROKU_FOLDER
	created.Parent = workspace
	kiroku = created
	workspace.ChildAdded:Connect(mihari)
	for _, child in workspace:GetChildren() do
		mihari(child)
	end
	RunService.PreSimulation:Connect(function(dt: number)
		frame += 1
		local serverNow = workspace:GetServerTimeNow()
		local camera = workspace.CurrentCamera
		local now = os.clock()
		for _, entry in entries do
			entry.tame += dt
			if not entry.bones then
				if now < entry.nextTry then
					continue
				end
				entry.nextTry = now + SAGASU_KANKAKU
				sagasu(entry)
			end
			local root = entry.root
			if not root or not kakuka(entry, root, camera) then
				continue
			end
			local ok, err = pcall(step, entry, entry.tame, serverNow)
			entry.tame = 0
			entry.hajime = false
			if not ok then
				warn(
					`KemonoController: {entry.model.Name} の骨を書けなかったので、この体をやめる: {err}`
				)
				wasureru(entry.model)
			end
		end
	end)
end

return KemonoController
