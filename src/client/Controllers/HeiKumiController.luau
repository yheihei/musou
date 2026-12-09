--!strict
-- 兵の組（#403。鉄砲の組）の姿を、部隊の下忍の個体の骨に書き、持ち物（鉄砲）を右手に持たせる。決まりと合図の読み方は
-- ReplicatedStorage.Shared.HeiKumi。判定と命中・持ち場に留まるかはサーバーだけが決め、ここは見た目だけ。
--
-- - 見るのは workspace.Enemies の子のうち、体の Attribute（HeiKumi.KOTAI_ATTRIBUTE。サーバーの EnemyService が、持ち場で
--   構えている個体に部隊 ID を書く）がある骨の体だけ。印の無い体（伊賀1〜3 の下人・雨で刀に持ち替えた隊）には何もしない。
--   並びの席をもらえずに後ろで待つ体（#425。HeiKumi.MACHI_ATTRIBUTE）は、持ち物を持たせるだけで姿を書かず、銃口の火にも選ばない
-- - 姿は隊の合図（ReplicatedStorage.Tobidogu の Attribute の HeiKumi。1 隊に 1 つ）とサーバーの時刻から決める
--   （HeiKumi.sugataOf。構え・狙う・撃つ・込め直し）。体ごとの合図は無い
-- - 姿の中身は、Motions.HeiKumi の ID が 0 の項目は骨の表（HeiKumi<組>.luau）を物理を進める前（PreSimulation。Animator が
--   待機と走りを書いた後）に 22 本の骨へ書き、0 でない項目はそのクリップを体の Animator で流す（位置を姿の秒に合わせる。
--   この道は Meshy のクリップを入れてから Studio で確かめる）。Transform は複製されないので、全員の画面でここが書く
-- - 姿が替わる時は、前の姿を止めたまま Utsuri 秒で重ねて移る（撃つ姿だけ短い）。歩いている間は腰と脚を走りのままにし、
--   上半身だけを書く。のけぞり・ダウン・斬りなどの行動のモーション（優先度が Action 以上）が流れている間と、倒れた・固定された
--   体には書かずに譲る。カメラから KakuKyori より遠い体には書かない（持ち物は持たせたまま）
-- - 持ち物は、組の武器のモデル（HeiKumi.BUKI。ReplicatedStorage.Weapons）を自分の画面にだけ写し、右手の骨の今の位置
--   （TransformedWorldCFrame。骨を書いた後に読む）へ毎コマ動かす（握りは Buki.luau の boneMigi。サーバーの体には何も足さない）。
--   持たせている間、下忍の刀（体の子の Buki）は自分の画面でだけ透明にする。印が消えた・体が Enemies を離れた（プールへ
--   戻る）時に、持ち物を消して刀を戻す（雨で刀に持ち替える）
-- - 銃口の火（#425。Config.luau の Tobidogu 節の Kumi の Hi に行のある組だけ）: 隊の合図の撃つ時刻を過ぎたコマに、1 隊の
--   1 回の斉射で 1 度だけ（HeiKumi.hiHantei）、その隊の印のある体のうち、持ち物に銃口の Attachment（HeiKumi.JUKO）があり、
--   倒れておらず、のけぞりなどへ譲っていない体から、カメラに近い Max 体まで（HeiKumi.hiErabu）の銃口の先に、光る部品（Neon の
--   楕円の玉 1 つ。明かりも粒も使わないので、画質の設定が低くても写る）を Byo 秒だけ出す。部品は使い回し、出ている間は銃口に
--   付いて動く。自分の画面にだけ作る（サーバーの煙と音は今までどおり 1 隊に 1 つ）。行の無い組・印の無い体には何もしない
-- - 確かめる用に、自分の画面の workspace.HeiKumiKiroku の Attribute に、印のある体の数（Kazu）・持ち物を持たせている数
--   （Mochimono）・このコマに骨を書いた体の数（Kaku）・印のある体のうち席の無い待つ体の数（Machi。#425）・姿を始めた回数（<組>_<姿>）・銃口の火を出した斉射の数（HiIssei）・
--   最後の斉射で出した火の数（HiSaigo）・出した火の合計（Hi）・今出ている火の数（HiDeteiru）を書く。持ち物のモデルと火の部品は
--   このフォルダの子

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Appearance = require(ReplicatedStorage.Shared.Appearance)
local Buki = require(ReplicatedStorage.Shared.Buki)
local Config = require(ReplicatedStorage.Shared.Config)
local HeiKumi = require(ReplicatedStorage.Shared.HeiKumi)
local Karada = require(ReplicatedStorage.Shared.Karada)
local Tobidogu = require(ReplicatedStorage.Shared.Tobidogu)
local Ugoki = require(ReplicatedStorage.Shared.Ugoki)

local HeiKumiController = {}

-- 部隊の下忍の個体のフォルダ（EnemyService が作る）
local ENEMIES = "Enemies"
local KIROKU_FOLDER = "HeiKumiKiroku"
-- 骨がまだ届いていない体を探し直す秒
local SAGASU_KANKAKU = 1
-- 下忍の刀のモデルの名前（Appearance.attachGeninBuki が体の子に付ける）と、持ち物のモデルの名前
local KATANA = "Buki"
local MOCHIMONO = "HeiKumiBuki"
-- 銃口の火の部品の名前
local HI = "HeiKumiHi"
-- 骨の並びの中の、腰と脚の骨（歩いている間は書かない）
local KAHANSHIN: { [string]: boolean } = {
	Hips = true,
	LeftUpLeg = true,
	LeftLeg = true,
	LeftFoot = true,
	LeftToeBase = true,
	RightUpLeg = true,
	RightLeg = true,
	RightFoot = true,
	RightToeBase = true,
}

type Entry = {
	model: Model,
	-- 体の印の部隊 ID（印が消えて抜けている間は nil）
	butai: string?,
	-- 並びの席をもらえずに後ろで待つ体か（#425。HeiKumi.MACHI_ATTRIBUTE。姿を書かず、銃口の火にも選ばない）
	machi: boolean,
	nextTry: number,
	bones: { Bone }?,
	te: Bone?,
	root: BasePart?,
	humanoid: Humanoid?,
	animator: Animator?,
	scale: number,
	-- 今の組と姿、姿が替わった時刻（os.clock）と移る秒
	kumi: string?,
	sugata: string?,
	kawatta: number,
	utsuri: number,
	-- 前の姿（替わった時に止めた値）と、最後に書いた値。aru は最後に書いた値があるか、maeAru は前の姿の値があるか
	-- （前の姿がクリップ・始めての姿なら無い。無ければ混ぜずに今の姿を書く）
	mae: { number },
	ima: { number },
	aru: boolean,
	maeAru: boolean,
	-- 組の姿の重み（0〜1。入る・譲る・抜ける）と、立って止まっている度合い（0〜1）
	omomi: number,
	tachi: number,
	-- 構えのくり返しを体ごとにずらす秒
	zure: number,
	-- 最後のコマに、行動のモーション・倒れた体・固定された体へ譲っていたか（銃口の火を出さない）
	yuzutta: boolean,
	-- 持ち物（自分の画面にだけ写したモデル）と、右手の骨から見た握りの部品の置き方。隠した刀の部品と元の透明度。
	-- juko は持ち物の銃口の Attachment（#425。無いモデルは nil）
	mochimono: Model?,
	handle: BasePart?,
	okiba: CFrame?,
	juko: Attachment?,
	mochimonoTry: number,
	katana: { [BasePart]: number }?,
	-- 流しているクリップ（Motions.HeiKumi の ID が 0 でない姿）と、読み込んだクリップ（姿 → トラック。読めなければ false）
	track: AnimationTrack?,
	tracks: { [string]: AnimationTrack | false },
	signal: RBXScriptConnection?,
}

-- 銃口の火（#425）の部品 1 つ。juko は付いている銃口（出ていなければ nil）、hajime は出た時刻（os.clock）
type Hi = {
	part: Part,
	juko: Attachment?,
	hajime: number,
	byo: number,
	nagasa: number,
	toumei: number,
}

local entries: { [Model]: Entry } = {}
local kiroku: Folder? = nil
-- 作った銃口の火の部品（使い回す）と、隊ごとの、火を済ませた斉射の撃つ時刻（部隊 ID → サーバーの時刻）
local hiList: { Hi } = {}
local hiSumi: { [string]: number } = {}
-- 隊の合図（部隊 ID → 合図）
local aizuOf: { [string]: HeiKumi.Aizu } = {}
local atai: { number } = table.create(Ugoki.ATAI, 0)
-- 確かめる用に書いた数（変わった時だけ Attribute を書く）
local kaita: { [string]: number } = {}

local function kirokuWoKaku(key: string, value: number)
	local folder = kiroku
	if folder and kaita[key] ~= value then
		kaita[key] = value
		folder:SetAttribute(key, value)
	end
end

local function kazoeru(key: string)
	kirokuWoKaku(key, (kaita[key] or 0) + 1)
end

local function yoseru(ima: number, mokuhyo: number, haba: number): number
	return ima + math.clamp(mokuhyo - ima, -haba, haba)
end

local function sagasu(entry: Entry)
	local model = entry.model
	local part = model:FindFirstChild(Karada.PART)
	local root = model:FindFirstChild("HumanoidRootPart")
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if not (part and part:IsA("BasePart") and root and root:IsA("BasePart") and humanoid) then
		return
	end
	if not Appearance.isBoneBody(model) then
		return
	end
	local found: { [string]: Bone } = {}
	for _, bone in part:GetDescendants() do
		if bone:IsA("Bone") then
			found[bone.Name] = bone
		end
	end
	local bones: { Bone } = {}
	for index, name in Ugoki.BONES do
		local bone = found[name]
		if not bone then
			return
		end
		bones[index] = bone
	end
	entry.bones, entry.root, entry.humanoid = bones, root, humanoid
	entry.te = found.RightHand
	entry.animator = humanoid:FindFirstChildOfClass("Animator")
	entry.scale = model:GetScale()
end

-- 流れている行動のモーションの重みの合計（優先度が Action 以上。UgokiController と同じ数え方）。自分が流している組の
-- クリップ（nozoku）は数えない
local function actionNoOmomi(animator: Animator?, nozoku: AnimationTrack?): number
	if not animator then
		return 0
	end
	local omomi = 0
	for _, track in animator:GetPlayingAnimationTracks() do
		local priority = track.Priority
		if
			track ~= nozoku
			and priority ~= Enum.AnimationPriority.Core
			and priority.Value >= Enum.AnimationPriority.Action.Value
		then
			omomi += track.WeightCurrent
		end
	end
	return omomi
end

-- 値の列 list の骨 index 番の Transform。Hips だけ位置を持つ（型紙の長さなので体の縮尺を掛ける）
local function transformOf(list: { number }, index: number, scale: number): CFrame
	local i = (index - 1) * 4
	if index == 1 then
		local k = Ugoki.KAITEN
		return CFrame.new(
			list[k + 1] * scale,
			list[k + 2] * scale,
			list[k + 3] * scale,
			list[i + 1],
			list[i + 2],
			list[i + 3],
			list[i + 4]
		)
	end
	return CFrame.new(0, 0, 0, list[i + 1], list[i + 2], list[i + 3], list[i + 4])
end

-- 値の列 a と b を重み wari（0 で a、1 で b）で混ぜて out に書く（回転は近い側の向きで混ぜて長さ 1 に直す）
local function mazeru(out: { number }, a: { number }, b: { number }, wari: number)
	for hone = 0, #Ugoki.BONES - 1 do
		local i = hone * 4
		local ax, ay, az, aw = a[i + 1], a[i + 2], a[i + 3], a[i + 4]
		local bx, by, bz, bw = b[i + 1], b[i + 2], b[i + 3], b[i + 4]
		if ax * bx + ay * by + az * bz + aw * bw < 0 then
			bx, by, bz, bw = -bx, -by, -bz, -bw
		end
		local x, y, z, w = ax + (bx - ax) * wari, ay + (by - ay) * wari, az + (bz - az) * wari, aw + (bw - aw) * wari
		local nagasa = math.sqrt(x * x + y * y + z * z + w * w)
		if nagasa < 1e-6 then
			x, y, z, w, nagasa = 0, 0, 0, 1, 1
		end
		out[i + 1], out[i + 2], out[i + 3], out[i + 4] = x / nagasa, y / nagasa, z / nagasa, w / nagasa
	end
	for i = Ugoki.KAITEN + 1, Ugoki.ATAI do
		out[i] = a[i] + (b[i] - a[i]) * wari
	end
end

-- 持ち物を消し、隠した刀を戻す
local function mochimonoWoKesu(entry: Entry)
	local mochimono = entry.mochimono
	if mochimono then
		mochimono:Destroy()
		entry.mochimono, entry.handle, entry.okiba, entry.juko = nil, nil, nil, nil
	end
	local katana = entry.katana
	if katana then
		for part, toumei in katana do
			if part.Parent then
				part.Transparency = toumei
			end
		end
		entry.katana = nil
	end
end

-- 組 kumi の持ち物を体に持たせる（自分の画面にだけ。握りの部品は固定して、毎コマ右手の骨へ動かす）。下忍の刀は透明にする。
-- 武器のモデルがまだ届いていなければ、次に探す時刻まで待つ
local function mochimonoWoMotaseru(entry: Entry, kumi: string, now: number)
	if entry.mochimono or now < entry.mochimonoTry then
		return
	end
	entry.mochimonoTry = now + SAGASU_KANKAKU
	local bukiId = HeiKumi.bukiOf(kumi)
	local mount = if bukiId then Buki.boneMountOf(bukiId) else nil
	local folder = ReplicatedStorage:FindFirstChild(Buki.FOLDER)
	local template = if folder and bukiId then folder:FindFirstChild(bukiId) else nil
	local oya = kiroku
	if not (mount and template and template:IsA("Model") and oya) then
		return
	end
	local mochimono = template:Clone()
	local handle = mochimono:FindFirstChild(Buki.HANDLE)
	local grip = if handle then handle:FindFirstChild(Buki.GRIP) else nil
	if not (handle and handle:IsA("BasePart") and grip and grip:IsA("Attachment")) then
		mochimono:Destroy()
		return
	end
	mochimono.Name = MOCHIMONO
	for _, part in mochimono:GetDescendants() do
		if part:IsA("BasePart") then
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
			part.CastShadow = false
		end
	end
	-- 握りの部品だけを固定する（ほかの部品は Weld で付いて動く）
	handle.Anchored = true
	local migi: Vector3, ue: Vector3, mae: Vector3 = mount.migi, mount.ue, mount.mae
	-- 右手の骨から見た握りの位置と向き（Appearance の骨の体の握りと同じ形）に、握りの Attachment の逆を掛ける
	entry.okiba = CFrame.fromMatrix(Vector3.new(0, mount.ichi, 0), migi, ue, -mae) * grip.CFrame:Inverse()
	entry.mochimono, entry.handle = mochimono, handle
	local juko = mochimono:FindFirstChild(HeiKumi.JUKO, true)
	entry.juko = if juko and juko:IsA("Attachment") then juko else nil
	mochimono.Parent = oya
	-- 下忍の刀を自分の画面でだけ透明にする（元の透明度を覚えて、持ち物を消す時に戻す）
	local katana = entry.model:FindFirstChild(KATANA)
	if katana then
		local kakushita: { [BasePart]: number } = {}
		for _, part in katana:GetDescendants() do
			if part:IsA("BasePart") then
				kakushita[part] = part.Transparency
				part.Transparency = 1
			end
		end
		entry.katana = kakushita
	end
end

-- 流している組のクリップを止める
local function trackWoTomeru(entry: Entry, byo: number)
	local track = entry.track
	if track then
		track:Stop(byo)
		entry.track = nil
	end
end

-- 組 kumi の姿 sugata の公開済みのクリップ（Motions.HeiKumi の ID が 0 でない項目）。0 か、読み込めなければ nil
local function trackOf(entry: Entry, kumi: string, sugata: string): AnimationTrack?
	local id = HeiKumi.idOf(kumi, sugata)
	if id == 0 then
		return nil
	end
	-- Animator が骨より後に届いた体は、ここで探し直す
	local animator = entry.animator
	if not animator and entry.humanoid then
		animator = entry.humanoid:FindFirstChildOfClass("Animator")
		entry.animator = animator
	end
	if not animator then
		return nil
	end
	local key = `{kumi}_{sugata}`
	local cached = entry.tracks[key]
	if cached == nil then
		local animation = Instance.new("Animation")
		animation.AnimationId = `rbxassetid://{id}`
		local ok, track = pcall(function(): AnimationTrack
			return animator:LoadAnimation(animation)
		end)
		if ok then
			-- 待機と走り（Idle・Movement）より上、のけぞりなどの反応（Action 以上）より下
			track.Priority = Enum.AnimationPriority.Movement
			track.Looped = sugata == HeiKumi.KAMAE
			cached = track
		else
			cached = false
		end
		entry.tracks[key] = cached
	end
	return if cached then cached else nil
end

-- 組 kumi の姿 sugata の長さ（秒）。クリップを流す項目で長さが読めていればその長さ、ほかは骨の表の長さ（無ければ 0）
local function nagasaOf(entry: Entry, kumi: string, sugata: string): number
	local track = trackOf(entry, kumi, sugata)
	if track and track.Length > 0 then
		return track.Length
	end
	return HeiKumi.nagasaOf(kumi, sugata)
end

-- 体を片づける（持ち物を消し、刀を戻し、クリップを止める）
local function katazukeru(entry: Entry)
	mochimonoWoKesu(entry)
	trackWoTomeru(entry, 0)
end

-- 読み込んだクリップを捨てる（体が Enemies を離れた時）。体はプールで使い回されるので、残すと同じ Animator に読み込みが
-- 溜まり続ける（1 つの Animator が持てるトラックは 256 まで）
local function tracksWoSuteru(entry: Entry)
	for _, track in entry.tracks do
		if track then
			track:Destroy()
		end
	end
	table.clear(entry.tracks)
end

-- 空いている銃口の火の部品（無ければ作る）
local function hiWoToru(): Hi
	for _, hi in hiList do
		if not hi.juko then
			return hi
		end
	end
	local part = Instance.new("Part")
	part.Name = HI
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.Neon
	part.Transparency = 1
	-- 楕円の玉（筒の向きに長い）
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = part
	local hi: Hi = { part = part, juko = nil, hajime = 0, byo = 0, nagasa = 0, toumei = 0 }
	table.insert(hiList, hi)
	return hi
end

-- 銃口 juko の先（-Z が筒の向き）に火を出す
local function hiWoDasu(juko: Attachment, params: HeiKumi.HiParams, now: number)
	local oya = kiroku
	if not oya then
		return
	end
	local hi = hiWoToru()
	local part = hi.part
	local iro = params.Iro
	part.Color = Color3.fromRGB(iro[1], iro[2], iro[3])
	part.Size = Vector3.new(params.Futosa, params.Futosa, params.Nagasa)
	part.Transparency = math.clamp(params.Toumei, 0, 1)
	part.CFrame = juko.WorldCFrame * CFrame.new(0, 0, -params.Nagasa / 2)
	hi.juko, hi.hajime, hi.byo, hi.nagasa, hi.toumei = juko, now, params.Byo, params.Nagasa, params.Toumei
	part.Parent = oya
end

-- 出ている火を銃口に合わせて動かし、Byo 秒で消す（持ち物が消えた火もすぐ消す）。今出ている数を返す
local function hiWoSusumeru(now: number): number
	local deteiru = 0
	for _, hi in hiList do
		local juko = hi.juko
		if juko then
			local toumei = HeiKumi.hiToumei(now - hi.hajime, hi.byo, hi.toumei)
			if toumei >= 1 or not juko:IsDescendantOf(workspace) then
				hi.juko = nil
				hi.part.Transparency = 1
				hi.part.Parent = nil
			else
				hi.part.Transparency = toumei
				hi.part.CFrame = juko.WorldCFrame * CFrame.new(0, 0, -hi.nagasa / 2)
				deteiru += 1
			end
		end
	end
	return deteiru
end

-- 隊の合図の撃つ時刻を過ぎた隊の銃口に、火を出す（1 隊の 1 回の斉射で 1 度だけ。組に火の行がある隊だけ）
local function hiWoMiru(serverNow: number, now: number, camera: Vector3?)
	for butaiId, aizu in aizuOf do
		local params = HeiKumi.hiOf(aizu.kumi)
		if not params then
			continue
		end
		local utsuAt = HeiKumi.utsuAtOf(aizu)
		local oboeru, dasu = HeiKumi.hiHantei(utsuAt, serverNow, hiSumi[butaiId], params.Okure)
		if oboeru and utsuAt then
			hiSumi[butaiId] = utsuAt
		end
		if not dasu then
			continue
		end
		-- 候補は、その隊の印のある体のうち、席の無い待つ体でなく（#425）、銃口のある持ち物を持ち、倒れておらず、のけぞりなどへ
		-- 譲っていない体
		local koho: { Attachment } = {}
		local kyori: { number } = {}
		for _, entry in entries do
			local juko, root, humanoid = entry.juko, entry.root, entry.humanoid
			if
				entry.butai == butaiId
				and HeiKumi.kamaeruKa(entry.butai, entry.machi)
				and juko
				and root
				and humanoid
				and humanoid.Health > 0
				and not entry.yuzutta
			then
				table.insert(koho, juko)
				table.insert(kyori, if camera then (root.Position - camera).Magnitude else 0)
			end
		end
		local erabu = HeiKumi.hiErabu(kyori, params.Max)
		for _, index in erabu do
			hiWoDasu(koho[index], params, now)
		end
		kazoeru("HiIssei")
		kirokuWoKaku("HiSaigo", #erabu)
		kirokuWoKaku("Hi", (kaita.Hi or 0) + #erabu)
	end
end

-- 体 1 つを進める。骨を書いたら true
local function step(entry: Entry, dt: number, serverNow: number, now: number, camera: Vector3?): boolean
	local params = Config.Tobidogu.Kumi
	if not entry.bones and now >= entry.nextTry then
		entry.nextTry = now + SAGASU_KANKAKU
		sagasu(entry)
	end
	local bones, root, humanoid, te = entry.bones, entry.root, entry.humanoid, entry.te
	if not bones or not root or not humanoid or not te then
		return false
	end
	-- 印のある間だけ、隊の合図から組と姿を決める
	local aizu = if entry.butai then aizuOf[entry.butai] else nil
	local kumi = if aizu and HeiKumi.aruKa(aizu.kumi) then aizu.kumi else nil
	local kamaeru = HeiKumi.kamaeruKa(entry.butai, entry.machi)
	if not aizu or not kumi then
		-- 印が消えた・合図がまだ無い: 持ち物を消して刀を戻し、最後の姿から抜ける
		katazukeru(entry)
		entry.sugata = nil
	elseif not kamaeru then
		-- 席の無い待つ体（#425）: 持ち物は持たせたまま、組の姿を書かずに最後の姿から抜ける（下忍の待機と走りのまま）
		mochimonoWoMotaseru(entry, kumi, now)
		trackWoTomeru(entry, params.Iri)
		entry.sugata = nil
	else
		local sugata, t = HeiKumi.sugataOf(
			aizu,
			serverNow,
			nagasaOf(entry, kumi, HeiKumi.UTSU),
			nagasaOf(entry, kumi, HeiKumi.KOMENAOSHI)
		)
		if sugata == HeiKumi.KAMAE then
			t += entry.zure
		end
		if entry.sugata ~= sugata or entry.kumi ~= kumi then
			-- 姿が替わった: 最後に書いた値を前の姿として止め、移り始める。前の姿がクリップでも重ねて移る
			-- （クリップは Animator が重みで移す。骨の値は無いので混ぜない）
			entry.maeAru = entry.aru
			if entry.aru then
				entry.mae, entry.ima = entry.ima, entry.mae
			end
			entry.kumi, entry.sugata = kumi, sugata
			entry.kawatta = now
			entry.utsuri = if entry.aru or entry.track then HeiKumi.utsuriOf(sugata) else 0
			kazoeru(`{kumi}_{sugata}`)
		end
		mochimonoWoMotaseru(entry, kumi, now)
		local track = trackOf(entry, kumi, sugata)
		if track then
			-- 公開済みのクリップを流す項目: 速さ 0 で流し、位置を姿の秒に合わせる（骨は書かない）
			if entry.track ~= track then
				trackWoTomeru(entry, entry.utsuri)
				entry.track = track
				track:Play(entry.utsuri, 1, 0)
			end
			local nagasa = track.Length
			if nagasa > 0 then
				track.TimePosition = if track.Looped then t % nagasa else math.clamp(t, 0, nagasa - 1e-3)
			end
			entry.aru = false
		else
			trackWoTomeru(entry, entry.utsuri)
			local clip = HeiKumi.clipOf(kumi, sugata)
			if clip then
				Ugoki.yomu(clip, t, atai)
				-- 移っている間は、止めた前の姿と混ぜる（前の姿の値が無ければ混ぜない）
				local wari = if entry.maeAru then HeiKumi.utsuriOmomi(now - entry.kawatta, entry.utsuri) else 1
				if wari >= 1 then
					table.move(atai, 1, Ugoki.ATAI, 1, entry.ima)
				else
					mazeru(entry.ima, entry.mae, atai, wari)
				end
				entry.aru = true
			else
				entry.aru = false
			end
		end
	end

	-- 重み: 行動のモーション（のけぞり・ダウン・斬り）・倒れた体・固定された体には譲る。印が消えたら抜ける
	local yuzuru = humanoid.Health <= 0
		or root.Anchored
		or actionNoOmomi(entry.animator, entry.track) > Config.Taiki.ActionGendo
	entry.yuzutta = yuzuru
	local kaku = kumi ~= nil and kamaeru and entry.aru and entry.track == nil
	entry.omomi = yoseru(entry.omomi, if kaku and not yuzuru then 1 else 0, dt / math.max(params.Iri, 1e-3))
	local velocity = root.AssemblyLinearVelocity
	local tomaru = math.sqrt(velocity.X * velocity.X + velocity.Z * velocity.Z) <= Config.Taiki.Hayasa
	entry.tachi = yoseru(entry.tachi, if tomaru then 1 else 0, dt / Config.Taiki.Byo)

	local kaitaKa = false
	local chikai = not camera or (root.Position - camera).Magnitude <= params.KakuKyori
	if entry.omomi > 0 and entry.aru and chikai then
		local omomi, tachi, scale, ima = entry.omomi, entry.tachi, entry.scale, entry.ima
		for index, bone in bones do
			local w = if KAHANSHIN[bone.Name] then omomi * tachi else omomi
			if w > 0 then
				bone.Transform = bone.Transform:Lerp(transformOf(ima, index, scale), w)
			end
		end
		kaitaKa = true
	end
	-- 持ち物を右手の骨の今の位置へ（骨を書いた後に読む）
	local handle, okiba = entry.handle, entry.okiba
	if handle and okiba then
		handle.CFrame = te.TransformedWorldCFrame * okiba
	end
	return kaitaKa
end

-- 体の印を読み直す。印が付いたら覚え、消えたら抜け始める（持ち物を消して刀を戻す）。待つ体の印（#425）も読む
local function minaosu(entry: Entry)
	local butai = entry.model:GetAttribute(HeiKumi.KOTAI_ATTRIBUTE)
	entry.butai = if type(butai) == "string" then butai else nil
	entry.machi = entry.model:GetAttribute(HeiKumi.MACHI_ATTRIBUTE) == true
	if not entry.butai then
		katazukeru(entry)
	end
end

local function oboeru(child: Instance)
	if not child:IsA("Model") or entries[child] then
		return
	end
	local entry: Entry = {
		model = child,
		butai = nil,
		machi = false,
		nextTry = 0,
		scale = 1,
		kawatta = 0,
		utsuri = 0,
		mae = table.create(Ugoki.ATAI, 0),
		ima = table.create(Ugoki.ATAI, 0),
		aru = false,
		maeAru = false,
		yuzutta = false,
		omomi = 0,
		tachi = 0,
		zure = math.random() * 3,
		mochimonoTry = 0,
		tracks = {},
	}
	entries[child] = entry
	entry.signal = child.AttributeChanged:Connect(function(name: string)
		if name == HeiKumi.KOTAI_ATTRIBUTE or name == HeiKumi.MACHI_ATTRIBUTE then
			minaosu(entry)
		end
	end)
	minaosu(entry)
end

local function wasureru(child: Instance)
	local entry = entries[child :: Model]
	if entry then
		katazukeru(entry)
		tracksWoSuteru(entry)
		if entry.signal then
			entry.signal:Disconnect()
		end
		entries[child :: Model] = nil
	end
end

local function mihari(folder: Instance)
	if folder.Name ~= ENEMIES or not folder:IsA("Folder") then
		return
	end
	folder.ChildAdded:Connect(oboeru)
	folder.ChildRemoved:Connect(wasureru)
	for _, child in folder:GetChildren() do
		oboeru(child)
	end
end

local function susumeru(dt: number)
	local serverNow = workspace:GetServerTimeNow()
	local now = os.clock()
	local kamera = workspace.CurrentCamera
	local camera = if kamera then kamera.CFrame.Position else nil
	local kazu, mochimono, kaku, machi = 0, 0, 0, 0
	for _, entry in entries do
		-- 印が無く、抜け終えた体には何もしない（伊賀1〜3 の下人はここで終わる）
		if not entry.butai and entry.omomi <= 0 then
			entry.aru = false
			continue
		end
		if entry.butai then
			kazu += 1
			if entry.machi then
				machi += 1
			end
		end
		local ok, result = pcall(step, entry, dt, serverNow, now, camera)
		if not ok then
			warn(`HeiKumiController: 姿を書けなかった: {result}`)
		elseif result then
			kaku += 1
		end
		if entry.mochimono then
			mochimono += 1
		end
	end
	kirokuWoKaku("Kazu", kazu)
	kirokuWoKaku("Mochimono", mochimono)
	kirokuWoKaku("Kaku", kaku)
	kirokuWoKaku("Machi", machi)
	-- 銃口の火（持ち物を右手へ動かした後に、銃口の今の位置で出す）
	local ok, result = pcall(hiWoMiru, serverNow, now, camera)
	if not ok then
		warn(`HeiKumiController: 銃口の火を出せなかった: {result}`)
	end
	kirokuWoKaku("HiDeteiru", hiWoSusumeru(now))
end

function HeiKumiController.start()
	local created = Instance.new("Folder")
	created.Name = KIROKU_FOLDER
	created.Parent = workspace
	kiroku = created
	-- 隊の合図（Folder はサーバーが起動の終わりのほうで作るので、届くのを待つ。途中参加の画面にも届く）
	local tsunaida = false
	local function tsunagu(shirase: Instance)
		if tsunaida or shirase.Name ~= Tobidogu.FOLDER then
			return
		end
		tsunaida = true
		shirase:GetAttributeChangedSignal(HeiKumi.ATTRIBUTE):Connect(function()
			aizuOf = HeiKumi.aizuOf(shirase:GetAttribute(HeiKumi.ATTRIBUTE))
			-- 合図の無くなった隊の、済ませた斉射の覚えを捨てる
			for butaiId in hiSumi do
				if not aizuOf[butaiId] then
					hiSumi[butaiId] = nil
				end
			end
		end)
		aizuOf = HeiKumi.aizuOf(shirase:GetAttribute(HeiKumi.ATTRIBUTE))
	end
	ReplicatedStorage.ChildAdded:Connect(tsunagu)
	local aru = ReplicatedStorage:FindFirstChild(Tobidogu.FOLDER)
	if aru then
		tsunagu(aru)
	end
	workspace.ChildAdded:Connect(mihari)
	for _, child in workspace:GetChildren() do
		mihari(child)
	end
	RunService.PreSimulation:Connect(susumeru)
end

return HeiKumiController
