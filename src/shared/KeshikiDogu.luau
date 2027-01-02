--!strict
-- 地形を区画の中にも描くステージ（伊賀4・甲賀1）の、地形（Terrain）・林・竹束・沢の水面・見えない壁・遠景を、プレースに置く
-- 道具の中身（#592。伊賀4 の道具 tools/place/iga4_keshiki.luau（#400）から分けた）。道具（tools/place/<ステージ>_keshiki.luau）は
-- ステージの名前と版だけを持ち、この部品を Shared の写しから読んで流す。Lune からも動く（Roblox の型は api で渡す）。ゲームは
-- 使わない。ステージの違い（範囲・高さの図・材質・木の種類の決め方・竹束と土塁の置き場所・印の名前）は <ステージ>Chikei.luau
-- （YamaChikei.luau の器の設定表）、遠景は <ステージ>Enkei.luau から読む。
--
-- 置くもの
-- - 地形: 描く範囲（HANI）の全部。区画の中にも描く（床の Part は Terrain の下に隠れる）。材質の色はどの区画も同じ表（Terrain
--   全体に効く）。Terrain の Attribute に塗った印（<ステージ>KeshikiChikei = 版）と範囲（印 + Hani）を書く。描く前に消す範囲は、
--   今の範囲と、前に塗った印の範囲を包む箱（範囲を縮めても、外に前の版の地形を残さない）
-- - Workspace.Stages.<ステージ>.Keshiki の下（区画の道具が置き直しのときに引き継ぐ）
--   - Mori1・Mori2…: 林（杉・松・紅葉・竹。1 本 1 Model・Atomic、当たり・接触・空間クエリなし）
--   - Takezaba: 竹束（OKIMONO の Takezaba の行。1 つ 1 Model。当たりなし。Attribute に Kind・X・Z・Yaw・Nagasa。鉄砲の
--     遮りの判定 #402 は、置き場所の表を読む）。土塁（Dorui の行）は地形の盛り土で、部品は無い
--   - Sawa: 沢の水面（見た目だけの薄い板。当たり・空間クエリなし。Terrain の Water は地面を探す光線に当たるので使わない）
--   - MienaiKabe: 見えない壁（透明・当たりあり・フォルダにタグ NotGround）。門の壁（MonService が門ごとに 1 つの高さで
--     立てる板）と外周の壁（床から 24）は、地形が高い所では埋まるか下が空くので、同じ所を MIENAI_KABE の高さで塞ぐ。
--     門の口には掛けない。タグ NotGround の物は、地面の高さの計算（Ground.luau）には当たらず、吹き飛びで飛んでいる体
--     （Combat/Hanno.luau）は落石の岩と同じ扱いで止まる（面に沿って落ちる。着地はしない）
-- - Workspace.Stages.<ステージ>.Enkei: 遠景（区画の外の山並みの身代わりと下地）
--
-- 流し方（MODE・DAN・控え）は道具の頭の説明を見る。返す文字と Attribute の値は ASCII だけ

local Mon = require("./Mon")

local KeshikiDogu = {}

KeshikiDogu.PLACE_ID = 115094692564083
-- 区画の下のフォルダ（区画の道具が置き直しのときに引き継ぐ）と、その下の名前
KeshikiDogu.FOLDER = "Keshiki"
KeshikiDogu.TAKEZABA = "Takezaba"
KeshikiDogu.SAWA = "Sawa"
KeshikiDogu.MIENAI_KABE = "MienaiKabe"
-- ほかの区画（範囲の目印）・ロビー・ほかの区画の地形との間の下限（ADR 0006）
KeshikiDogu.HANARE_MIN = 1024
-- 木の数の上限（伊賀1 の林の合計。スマホの重さの基準）
KeshikiDogu.KI_MAX = 475
-- 林を 1 つのフォルダにまとめる本数
KeshikiDogu.MORI_HITOMATOMARI = 120
-- 杉の葉の笠のメッシュ（伊賀1・伊賀3 と同じ）
KeshikiDogu.KASA_MESH = "rbxassetid://1033714"
-- 地面の高さの計算から外すタグ（src/shared/Ground.luau の IGNORE_TAG）
KeshikiDogu.NOT_GROUND = "NotGround"
-- 竹束の竹を支えの側へ倒す角度（度）
KeshikiDogu.TAKE_KATAMUKI = 7
-- 竹束・沢の水面の色（RGB）
KeshikiDogu.IRO = {
	Take = { { 150, 142, 84 }, { 138, 132, 78 }, { 160, 150, 92 } },
	Nawa = { 74, 60, 44 },
	Sasae = { 96, 76, 52 },
	Mizu = { 58, 100, 112 },
}

-- Roblox の型（道具が渡す。Lune では @lune/roblox）
export type Api = { Instance: any, Vector3: any, CFrame: any, Color3: any, Enum: any, Region3: any }

-- 道具が決める値。stage はステージ ID、version は道具の版（置いた Keshiki の印の値）
export type Settei = { stage: string, version: string }

-- 流す環境。chikei・hayashi は Shared の同じ名前のモジュール、yama は Shared.<ステージ>Chikei、haichi は Shared.Haichi の
-- ステージの構成、mejirushi は Shared.Mejirushi（名前）。terrain は Workspace.Terrain
export type Env = {
	placeId: number,
	isRunning: boolean,
	workspace: any,
	serverStorage: any,
	terrain: any,
	chikei: any,
	hayashi: any,
	yama: any,
	-- 遠景の並び（Shared.<ステージ>Enkei。無ければ遠景を置かない）
	enkei: any?,
	haichi: any,
	mejirushi: { STAGES: string, FOLDER: string, BOUNDS: string, LOBBY: string }?,
	addTag: (instance: any, tag: string) -> (),
	now: () -> string,
	-- 杉の葉の笠を作る（Studio はメッシュ。無ければ四角の部品）
	kasa: (() -> any)?,
	-- メッシュの木の写す元（Hayashi.motoOf。#468）
	moto: any?,
	-- 地形を描く仕事を始める（Studio は task.spawn）と、合間に 1 コマ休む
	hajimeru: (fn: () -> ()) -> (),
	yasumu: () -> (),
}

-- 景色の道具。api は Roblox の型、settei はステージ
function KeshikiDogu.new(api: Api, settei: Settei)
	local Instance, Vector3, CFrame = api.Instance, api.Vector3, api.CFrame
	local Color3, Enum = api.Color3, api.Enum
	local STAGE = settei.stage
	-- ログと指示に書く名前（道具のファイル名は小文字）
	local NAMAE = `{STAGE}Keshiki`
	local KUKAKU_DOGU = `{string.lower(STAGE)}_kukaku`

	local D = {}
	D.API = api
	D.VERSION = settei.version
	D.STAGE = STAGE
	-- Keshiki の印と控えの名前
	D.MARK = NAMAE
	D.HOKAN = `{NAMAE}Hokan`
	-- 進み具合と数を書く Terrain の Attribute（区画の置き直しで動かない所）
	D.JOTAI = `{NAMAE}Jotai`
	D.RETSU = `{NAMAE}Retsu`
	D.CELLS = `{NAMAE}Cells`
	-- 区画の道具の印（KukakuDogu.luau の MARK）
	D.KUKAKU_MARK = `{STAGE}Kukaku`

	local function rgb(t: { number }): any
		return Color3.fromRGB(t[1], t[2], t[3])
	end

	-- 見た目だけの部品（当たり・接触・空間クエリなし）
	local function mitame(
		parent: any,
		name: string,
		size: any,
		cframe: any,
		color: { number },
		material: any,
		shape: any?
	): any
		local part = Instance.new("Part")
		part.Name = name
		if shape then
			part.Shape = shape
		end
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.Size = size
		part.CFrame = cframe
		part.Color = rgb(color)
		part.Material = material
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.Parent = parent
		return part
	end

	-- ほかの区画（範囲の目印）とロビー（部品を包む箱）とほかの区画の地形（印の範囲）の箱。自分の区画と地形の印は除く
	function D.hakoListOf(env: Env, haniList: { any }): { any }
		local names = env.mejirushi :: { STAGES: string, FOLDER: string, BOUNDS: string, LOBBY: string }
		local list = {}
		local stages = env.workspace:FindFirstChild(names.STAGES)
		for _, child in if stages then stages:GetChildren() else {} do
			local folder = child:FindFirstChild(names.FOLDER)
			local bounds = if folder then folder:FindFirstChild(names.BOUNDS) else nil
			if child.Name ~= STAGE and bounds and bounds:IsA("BasePart") then
				local p, sz = bounds.CFrame.Position, bounds.Size
				table.insert(list, {
					name = child.Name,
					x0 = p.X - sz.X / 2,
					x1 = p.X + sz.X / 2,
					z0 = p.Z - sz.Z / 2,
					z1 = p.Z + sz.Z / 2,
				})
			end
		end
		local lobby = env.workspace:FindFirstChild(names.LOBBY)
		local x0, x1, z0, z1 = math.huge, -math.huge, math.huge, -math.huge
		for _, part in if lobby then lobby:GetDescendants() else {} do
			if part:IsA("BasePart") then
				-- 回した部品も入るよう、いちばん長い辺の半分を取る（区画の道具の tonariOf と同じ）
				local p, han = part.CFrame.Position, math.max(part.Size.X, part.Size.Y, part.Size.Z) / 2
				x0, x1 = math.min(x0, p.X - han), math.max(x1, p.X + han)
				z0, z1 = math.min(z0, p.Z - han), math.max(z1, p.Z + han)
			end
		end
		if x1 >= x0 then
			table.insert(list, { name = names.LOBBY, x0 = x0, x1 = x1, z0 = z0, z1 = z1 })
		end
		for _, hako in haniList do
			if hako.name ~= env.yama.MARK then
				table.insert(list, hako)
			end
		end
		return list
	end

	-- 描く前に消す範囲の形（Chikei.kesu へ渡す）: 今の範囲と、前に描いた範囲（haniList の、この区画の塗った印の範囲）を包む箱
	function D.kesuDefOf(env: Env, def: any, haniList: { any }): any
		local hani, center = def.hani, def.center
		local kesu = { minX = hani.minX, maxX = hani.maxX, minZ = hani.minZ, maxZ = hani.maxZ, soko = hani.soko }
		for _, hako in haniList do
			if hako.name == env.yama.MARK then
				kesu.minX = math.min(kesu.minX, hako.x0 - center.x)
				kesu.maxX = math.max(kesu.maxX, hako.x1 - center.x)
				kesu.minZ = math.min(kesu.minZ, hako.z0 - center.z)
				kesu.maxZ = math.max(kesu.maxZ, hako.z1 - center.z)
			end
		end
		return {
			mark = def.mark,
			center = center,
			hani = kesu,
			takasa = def.takasa,
			zairyo = def.zairyo,
			yuka = def.yuka,
			chika = def.chika,
		}
	end

	-- 配置の構成（Haichi）と地形の形（<ステージ>Chikei）の、区画・拠点・門の違い（ASCII）。無ければ空
	function D.awaseOf(env: Env): { string }
		local Yama = env.yama
		local chigai: { string } = {}
		local mejirushi = env.haichi and env.haichi.shikenMejirushi
		local chushin = mejirushi and mejirushi.kariKukaku
		if
			not chushin
			or chushin.x ~= Yama.CENTER.x
			or chushin.z ~= Yama.CENTER.z
			or mejirushi.kukakuSizeX ~= Yama.KUKAKU.sizeX
			or mejirushi.kukakuSizeZ ~= Yama.KUKAKU.sizeZ
		then
			return { "kukaku (center and size)" }
		end
		local kazu = 0
		for _ in mejirushi.kyoten do
			kazu += 1
		end
		if kazu ~= #Yama.KYOTEN then
			table.insert(chigai, `kyoten count {kazu}`)
		end
		for _, dai in Yama.KYOTEN do
			local ichi = mejirushi.kyoten[dai.id]
			if not ichi or ichi.x ~= dai.x or ichi.z ~= dai.z or ichi.sizeX ~= dai.sizeX or ichi.sizeZ ~= dai.sizeZ then
				table.insert(chigai, `kyoten {dai.id}`)
			end
		end
		local monList = mejirushi.mon or {}
		if #monList ~= #Yama.MON then
			table.insert(chigai, `mon count {#monList}`)
		end
		for index, dan in Yama.MON do
			local mon = monList[index]
			if not mon or mon.id ~= dan.id or not Mon.onajiKuchi(mon, dan) then
				table.insert(chigai, `mon {dan.id}`)
			end
		end
		return chigai
	end

	-- 林を親 folder の下に組む（Mori1・Mori2… のフォルダに、1 本 1 Model）。部品の数を返す
	function D.buildMori(env: Env, folder: any, ki: { any }): number
		local center = env.yama.CENTER
		local counts: { [string]: number } = {}
		local parts = 0
		for index, m in ki do
			local groupName = `Mori{math.floor((index - 1) / KeshikiDogu.MORI_HITOMATOMARI) + 1}`
			local group = folder:FindFirstChild(groupName)
			if not group then
				group = Instance.new("Folder")
				group.Name = groupName
				group.Parent = folder
			end
			counts[m.kind] = (counts[m.kind] or 0) + 1
			local model = Instance.new("Model")
			model.Name = `{m.kind}{counts[m.kind]}`
			model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
			env.hayashi.kumu(api, model, m, Vector3.new(center.x + m.x, m.y, center.z + m.z), env.kasa, env.moto)
			for _, d in model:GetDescendants() do
				if d:IsA("BasePart") then
					parts += 1
				end
			end
			model.Parent = group
		end
		return parts
	end

	-- 竹束を親 folder の下に組む（1 つ 1 Model。束ねた竹を長い辺に沿って並べ、縄 2 本と後ろの支え 2 本）。部品の数を返す。
	-- 竹は 1 本ずつ、足元の地形の高さに立てる（坂の上にも置く）
	function D.buildTakezaba(env: Env, folder: any, dan: number): number
		local Yama = env.yama
		local center = Yama.CENTER
		local takasa = Yama.takasaOf(dan)
		local katachi = Yama.TAKEZABA
		local iro = KeshikiDogu.IRO
		local group = Instance.new("Folder")
		group.Name = KeshikiDogu.TAKEZABA
		group.Parent = folder
		local parts = 0
		local bango = 0
		for _, okimono in Yama.OKIMONO do
			if okimono.kind ~= "Takezaba" then
				continue
			end
			bango += 1
			local model = Instance.new("Model")
			model.Name = `Takezaba{bango}`
			model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
			model:SetAttribute("Kind", okimono.kind)
			model:SetAttribute("X", okimono.x)
			model:SetAttribute("Z", okimono.z)
			model:SetAttribute("Yaw", okimono.yaw)
			model:SetAttribute("Nagasa", okimono.nagasa)
			local rad = math.rad(okimono.yaw)
			-- 長い辺の向き（北から東回り。北は -Z）と、その横（撃ってくる側の反対 = 支えを置く側）
			local fx, fz = math.sin(rad), -math.cos(rad)
			local ux, uz = -fz, fx
			local rand = env.hayashi.randOf(okimono.x, okimono.z, 31)
			local kazu = math.max(math.floor(okimono.nagasa / katachi.futosa + 0.01), 2)
			local hidari = -(kazu - 1) / 2 * katachi.futosa
			local hikui, takai = math.huge, -math.huge
			for index = 1, kazu do
				local u = hidari + (index - 1) * katachi.futosa
				local x, z = okimono.x + fx * u, okimono.z + fz * u
				local y = takasa(x, z)
				hikui, takai = math.min(hikui, y), math.max(takai, y)
				local h = katachi.takasa * (0.9 + 0.2 * rand())
				local futosa = katachi.futosa * (0.92 + 0.12 * rand())
				-- 縦の円柱（軸は X）。上を支えの側へ KATAMUKI 度だけ倒す
				mitame(
					model,
					`Take{index}`,
					Vector3.new(h + 1, futosa, futosa),
					CFrame.new(center.x + x, y - 1 + (h + 1) / 2, center.z + z)
						* CFrame.Angles(0, -rad, 0)
						* CFrame.Angles(0, 0, math.pi / 2 - math.rad(KeshikiDogu.TAKE_KATAMUKI)),
					iro.Take[1 + math.floor(rand() * #iro.Take)],
					Enum.Material.Wood,
					Enum.PartType.Cylinder
				)
				parts += 1
			end
			-- 縄（束を横に巻く帯）2 本
			local naka = (hikui + takai) / 2
			local taoshi = math.tan(math.rad(KeshikiDogu.TAKE_KATAMUKI))
			for index, wariai in { 0.28, 0.72 } do
				-- 竹の傾きに合わせて、高い縄ほど支えの側へ寄せる
				local yori = (katachi.takasa * (wariai - 0.5) + 0.5) * taoshi
				mitame(
					model,
					`Nawa{index}`,
					Vector3.new(katachi.futosa + 0.4, 0.45, okimono.nagasa + 0.4),
					CFrame.new(
						center.x + okimono.x + ux * yori,
						naka + katachi.takasa * wariai,
						center.z + okimono.z + uz * yori
					) * CFrame.Angles(0, -rad, 0),
					iro.Nawa,
					Enum.Material.Fabric
				)
				parts += 1
			end
			-- 後ろの支え 2 本（斜めの丸太）
			for index, gawa in { -1, 1 } do
				local u = gawa * okimono.nagasa * 0.3
				local ax, az = okimono.x + fx * u + ux * 0.6, okimono.z + fz * u + uz * 0.6
				local bx, bz = ax + ux * 4, az + uz * 4
				local top = Vector3.new(center.x + ax, takasa(ax, az) + katachi.takasa * 0.78, center.z + az)
				local foot = Vector3.new(center.x + bx, takasa(bx, bz) - 0.6, center.z + bz)
				mitame(
					model,
					`Sasae{index}`,
					Vector3.new((top - foot).Magnitude, 0.7, 0.7),
					CFrame.lookAt((top + foot) / 2, top) * CFrame.Angles(0, math.pi / 2, 0),
					iro.Sasae,
					Enum.Material.Wood,
					Enum.PartType.Cylinder
				)
				parts += 1
			end
			model.Parent = group
		end
		return parts
	end

	-- 沢の水面を親 folder の下に組む（Model 1 つに薄い板）。部品の数を返す
	function D.buildSawa(env: Env, folder: any, dan: number): number
		local Yama = env.yama
		local center = Yama.CENTER
		local model = Instance.new("Model")
		model.Name = KeshikiDogu.SAWA
		local parts = 0
		for index, m in Yama.sawaMizuOf(dan) do
			local atsumi = Yama.SAWA.atsumi
			local part = mitame(
				model,
				`Mizu{index}`,
				Vector3.new(m.haba, atsumi, m.nagasa),
				CFrame.new(center.x + m.x, m.y - atsumi / 2, center.z + m.z)
					* CFrame.Angles(0, -math.rad(m.yaw), 0)
					* CFrame.Angles(math.rad(m.pitch), 0, 0),
				KeshikiDogu.IRO.Mizu,
				Enum.Material.SmoothPlastic
			)
			part.Transparency = 0.35
			part.Reflectance = 0.18
			part.CastShadow = false
			parts += 1
		end
		model.Parent = folder
		return parts
	end

	-- 見えない壁を親 folder の下に組む（フォルダにタグ NotGround。門の壁の四角と外周の壁の四角と、ステージが足す四角
	-- （TASU_KABE。省ける）を y shita〜ue で塞ぐ）。部品の数を返す
	function D.buildKabe(env: Env, folder: any, dan: number): number
		local Yama = env.yama
		local center = Yama.CENTER
		local hani = Yama.MIENAI_KABE
		local group = Instance.new("Folder")
		group.Name = KeshikiDogu.MIENAI_KABE
		env.addTag(group, KeshikiDogu.NOT_GROUND)
		local parts = 0
		local function oku(name: string, x: number, z: number, sizeX: number, sizeZ: number, kabeShita: number?)
			local shita = kabeShita or hani.shita
			local part = Instance.new("Part")
			part.Name = name
			part.Anchored = true
			part.CanCollide = true
			part.CanTouch = false
			part.CastShadow = false
			part.Locked = true
			part.Transparency = 1
			part.Size = Vector3.new(sizeX, hani.ue - shita, sizeZ)
			part.CFrame = CFrame.new(center.x + x, (hani.ue + shita) / 2, center.z + z)
			part.TopSurface = Enum.SurfaceType.Smooth
			part.BottomSurface = Enum.SurfaceType.Smooth
			part.Parent = group
			parts += 1
		end
		for _, kabe in Yama.sotoKabeOf() do
			oku(`Soto{kabe.name}`, kabe.x, kabe.z, kabe.sizeX, kabe.sizeZ)
		end
		local kazu: { [string]: number } = {}
		for _, kabe in Yama.kabeOf(dan) do
			kazu[kabe.mon] = (kazu[kabe.mon] or 0) + 1
			oku(`{kabe.mon}{kazu[kabe.mon]}`, kabe.x, kabe.z, kabe.sizeX, kabe.sizeZ)
		end
		for _, kabe in Yama.TASU_KABE or {} do
			oku(kabe.name, kabe.x, kabe.z, kabe.sizeX, kabe.sizeZ, kabe.shita)
		end
		group.Parent = folder
		return parts
	end

	-- Keshiki を親なしで組む。木・竹束・水面・見えない壁の部品の数も返す
	function D.build(
		env: Env,
		ki: { any },
		dan: number,
		stamp: string
	): (any, { mori: number, takezaba: number, sawa: number, kabe: number })
		local folder = Instance.new("Folder")
		folder.Name = KeshikiDogu.FOLDER
		folder:SetAttribute(D.MARK, D.VERSION)
		folder:SetAttribute("Kai", stamp)
		folder:SetAttribute("Dan", dan)
		local kazu = {
			mori = D.buildMori(env, folder, ki),
			takezaba = D.buildTakezaba(env, folder, dan),
			sawa = D.buildSawa(env, folder, dan),
			kabe = D.buildKabe(env, folder, dan),
		}
		folder:SetAttribute("Kazu", kazu.mori + kazu.takezaba + kazu.sawa + kazu.kabe)
		return folder, kazu
	end

	local function hokanOf(env: Env, stamp: string): any
		local hokan = env.serverStorage:FindFirstChild(D.HOKAN)
		if not hokan then
			hokan = Instance.new("Folder")
			hokan.Name = D.HOKAN
			hokan.Parent = env.serverStorage
		end
		local kai = hokan:FindFirstChild(stamp)
		if not kai then
			kai = Instance.new("Folder")
			kai.Name = stamp
			kai.Parent = hokan
		end
		return kai
	end

	local function fmt(value: number): string
		return string.format("%.2f", value)
	end

	function D.run(env: Env, mode: string, danSashizu: number?): string
		local lines = { `[{NAMAE}] version {D.VERSION} MODE {mode}` }
		local function stop(message: string): string
			table.insert(lines, `STOP: {message}`)
			return table.concat(lines, "\n")
		end
		if
			mode ~= "check"
			and mode ~= "place"
			and mode ~= "remove"
			and mode ~= "chikei"
			and mode ~= "buhin"
			and mode ~= "enkei"
		then
			return stop(`MODE is {mode} (check, place, remove, chikei, buhin or enkei)`)
		end
		if env.placeId ~= KeshikiDogu.PLACE_ID then
			return stop(`place id is {env.placeId} (expected {KeshikiDogu.PLACE_ID})`)
		end
		if env.isRunning then
			return stop("a playtest is running. run this in Edit")
		end
		local Chikei, Hayashi, Yama = env.chikei, env.hayashi, env.yama
		local names = env.mejirushi
		if not (Chikei and Hayashi and Yama and names) then
			return stop(
				`Shared.Chikei / Hayashi / {STAGE}Chikei / Mejirushi are not readable (sync src with Rojo first)`
			)
		end
		local dan = danSashizu or Yama.DAN_BAIRITSU
		if type(dan) ~= "number" or dan < 0 or dan > 1 then
			return stop(`DAN is {tostring(dan)} (0 to 1)`)
		end
		local chigai = D.awaseOf(env)
		if #chigai > 0 then
			return stop(`Haichi {STAGE} does not match {STAGE}Chikei: {table.concat(chigai, "; ")}`)
		end
		local stages = env.workspace:FindFirstChild(names.STAGES)
		local kukaku = if stages then stages:FindFirstChild(STAGE) else nil
		if not kukaku or kukaku:GetAttribute(D.KUKAKU_MARK) == nil then
			return stop(`Workspace.{names.STAGES}.{STAGE} placed by {KUKAKU_DOGU} is missing (place it first)`)
		end
		local old = kukaku:FindFirstChild(KeshikiDogu.FOLDER)
		if old and old:GetAttribute(D.MARK) == nil then
			return stop(`{KeshikiDogu.FOLDER} has no mark of this tool (not overwriting hand-made things)`)
		end

		-- 地形: 塗った印と範囲
		local terrain = env.terrain
		local haniList, fumei = Chikei.haniListOf(terrain:GetAttributes())
		if #fumei > 0 then
			return stop(`terrain marks with unknown range: {table.concat(fumei, ", ")}`)
		end
		local cells = terrain:CountCells()
		if cells > 0 and #haniList == 0 then
			return stop(`terrain has {cells} cells and no mark (...{Chikei.SHIRUSHI}) at all`)
		end
		local painted = terrain:GetAttribute(Yama.MARK)
		local def = Yama.defOf(dan)
		local jibun = Chikei.haniOf(def)
		local hakoList = D.hakoListOf(env, haniList)
		local tonari, aida = Chikei.tonariOf(jibun, hakoList)
		if tonari and aida < KeshikiDogu.HANARE_MIN then
			return stop(`terrain range is {math.floor(aida)} from {tonari} (need {KeshikiDogu.HANARE_MIN} or more)`)
		end
		-- 消す範囲（今の範囲と前に描いた範囲を包む箱）も、ほかの区画・ロビー・ほかの区画の地形から離れていること
		local kesuDef = D.kesuDefOf(env, def, haniList)
		local kesuHako = Chikei.haniOf(kesuDef)
		local kesuTonari, kesuAida = Chikei.tonariOf(kesuHako, hakoList)
		if kesuTonari and kesuAida < KeshikiDogu.HANARE_MIN then
			return stop(
				`clear range is {math.floor(kesuAida)} from {kesuTonari} (need {KeshikiDogu.HANARE_MIN} or more)`
			)
		end
		table.insert(
			lines,
			`terrain range x {jibun.x0}..{jibun.x1} z {jibun.z0}..{jibun.z1} (local x {def.hani.minX}..{def.hani.maxX} z {def.hani.minZ}..{def.hani.maxZ}), nearest {if tonari
				then `{tonari} {math.floor(aida)}`
				else "none"} (need {KeshikiDogu.HANARE_MIN}), current mark {tostring(painted)}, terrain cells now {cells}, dan {dan}`
		)
		table.insert(
			lines,
			`clear range x {kesuHako.x0}..{kesuHako.x1} z {kesuHako.z0}..{kesuHako.z1} (this range and the range painted before)`
		)

		-- 遠景（#401）。区画の Enkei の版を見て、違えば置き換える
		local Enkei = env.enkei
		local oldEnkei = if Enkei then kukaku:FindFirstChild(Enkei.MODEL) else nil
		local enkeiKaeru = Enkei ~= nil and (oldEnkei == nil or oldEnkei:GetAttribute(Enkei.MARK) ~= Enkei.VERSION)
		if Enkei then
			local oldParts = 0
			for _, d in if oldEnkei then oldEnkei:GetDescendants() else {} do
				if d:IsA("BasePart") then
					oldParts += 1
				end
			end
			table.insert(
				lines,
				if enkeiKaeru
					then `Enkei: replace version {tostring(if oldEnkei then oldEnkei:GetAttribute(Enkei.MARK) else nil)} (parts {oldParts}) with {Enkei.VERSION} (parts {#Enkei.buhinOf(
						def.takasa
					)}, streaming Persistent)`
					else `Enkei: already version {Enkei.VERSION} (parts {oldParts}), keep`
			)
		else
			table.insert(lines, `Enkei: Shared.{STAGE}Enkei is not readable (not placing the far view)`)
		end
		local function okuEnkei(stamp: string)
			if not (Enkei and enkeiKaeru) then
				return
			end
			if oldEnkei then
				oldEnkei.Parent = hokanOf(env, stamp)
				table.insert(lines, `moved the old Enkei to ServerStorage.{D.HOKAN}.{stamp}`)
			end
			local enkei, kazu = Enkei.kumu(api, Yama.CENTER, "Persistent", def.takasa)
			enkei.Parent = kukaku
			table.insert(lines, `placed Enkei {Enkei.VERSION} (parts {kazu})`)
		end
		if mode == "enkei" then
			if not Enkei then
				return stop(`Shared.{STAGE}Enkei is not readable (sync src with Rojo first)`)
			end
			okuEnkei(env.now())
			return table.concat(lines, "\n")
		end

		if mode == "remove" then
			local stamp = env.now()
			if old then
				old.Parent = hokanOf(env, stamp)
				table.insert(lines, `moved {KeshikiDogu.FOLDER} to ServerStorage.{D.HOKAN}.{stamp}`)
			end
			if painted ~= nil then
				Chikei.kesu(api, terrain, kesuDef, function() end)
				Chikei.kesuShirushi(terrain, def)
				terrain:SetAttribute(D.JOTAI, nil)
				table.insert(lines, "cleared the terrain in this range and removed the mark")
			end
			return table.concat(lines, "\n")
		end

		-- 何も変えずに数える
		local kazu = Chikei.kazoeru(def)
		if kazu.ue >= Chikei.UE then
			return stop(`terrain top {kazu.ue} reaches the clear height {Chikei.UE}`)
		end
		-- 歩く面の見張り（拠点の台・道・門の口と壁）。外れていれば置かない
		local mihari = Yama.mihari(dan)
		table.insert(
			lines,
			`walk surfaces: kyoten flat err {fmt(mihari.daiZure)}, path slope max {fmt(mihari.michiKatamuki)} ({mihari.michiNamae}; cap {Yama.KATAMUKI_MAX}), path side err {fmt(
				mihari.michiYoko
			)}, gate mouth err {fmt(mihari.monZure)}, gap under gate walls {fmt(mihari.kabeSukima)}, top inside {math.floor(
				mihari.ue
			)}`
		)
		if
			mihari.daiZure > 1e-6
			or mihari.monZure > 1e-6
			or mihari.michiKatamuki > Yama.KATAMUKI_MAX
			or mihari.kabeSukima > 0
			or mihari.okimonoHanare < Yama.OKIMONO_YOYU
		then
			return stop(
				"walk surfaces are out of the rules (kyoten flat, path slope, gate mouth, gap under walls, props)"
			)
		end
		local ki = Hayashi.moriOf(Yama.moriDefOf(dan))
		local shurui: { [string]: number } = {}
		local naka = 0
		for _, m in ki do
			shurui[m.kind] = (shurui[m.kind] or 0) + 1
			if Yama.naka(m.x, m.z) then
				naka += 1
			end
		end
		if #ki > KeshikiDogu.KI_MAX then
			return stop(`trees {#ki} (max {KeshikiDogu.KI_MAX})`)
		end
		local stamp = env.now()
		local keshiki, buhin = D.build(env, ki, dan, stamp)
		local kinds = {}
		for kind, n in shurui do
			table.insert(kinds, `{kind} {n}`)
		end
		table.sort(kinds)
		table.insert(
			lines,
			`terrain chunks {kazu.chunks} (with terrain {kazu.kaku}), columns {kazu.retsu}, cells {kazu.cells}, top {kazu.ue}`
		)
		table.insert(
			lines,
			`trees {#ki} ({table.concat(kinds, ", ")}; inside the kukaku {naka}), tree parts {buhin.mori}, takezaba parts {buhin.takezaba}, water parts {buhin.sawa}, invisible walls {buhin.kabe}, parts total {buhin.mori + buhin.takezaba + buhin.sawa + buhin.kabe}`
		)
		-- 見え方（地形のいちばん高く見える仰角。低い画質の描く距離 450 の内と、読み込みの距離 1000 の内）
		local miru = {}
		local miruKyori = Yama.MIRU_KYORI
		local function kaku(a: number?, d: number): string
			return if a then `{string.format("%.1f", a)}deg@{math.floor(d)}` else "-"
		end
		for _, item in Yama.MIRU do
			local me = def.takasa(item.x, item.z) + Yama.MIRU_TAKASA
			local a1, d1 = Chikei.miage(def, item.x, me, item.z, item.yaw, Yama.MIRU_HABA, miruKyori.chikai, 8)
			local a2, d2 = Chikei.miage(def, item.x, me, item.z, item.yaw, Yama.MIRU_HABA, miruKyori.yomikomi, 8)
			table.insert(
				miru,
				`{item.name} within{miruKyori.chikai} {kaku(a1, d1)} within{miruKyori.yomikomi} {kaku(a2, d2)}`
			)
		end
		table.insert(lines, `view (max terrain elevation, ignores trees and walls): {table.concat(miru, "; ")}`)
		if mode == "check" then
			keshiki:Destroy()
			table.insert(lines, "checked only (nothing changed)")
			return table.concat(lines, "\n")
		end

		-- Keshiki を置き換える
		if mode == "place" or mode == "buhin" then
			if old then
				old.Parent = hokanOf(env, stamp)
				table.insert(lines, `moved the old {KeshikiDogu.FOLDER} to ServerStorage.{D.HOKAN}.{stamp}`)
			end
			keshiki.Parent = kukaku
			table.insert(lines, `placed {KeshikiDogu.FOLDER} (trees {#ki}, dan {dan})`)
			if mode == "place" then
				okuEnkei(stamp)
			end
		else
			keshiki:Destroy()
		end
		if mode == "buhin" then
			return table.concat(lines, "\n")
		end

		-- 地形を描く（少しずつ。Terrain の Attribute に進み具合を書く）
		local version = Yama.versionOf(dan)
		terrain:SetAttribute(D.JOTAI, "start")
		env.hajimeru(function()
			local ok, err = pcall(function()
				Chikei.kesu(api, terrain, kesuDef, function(i: number, total: number)
					terrain:SetAttribute(D.JOTAI, `clear {i}/{total}`)
					env.yasumu()
				end)
				Chikei.nuru(api, terrain)
				Chikei.shirusu(terrain, def, version)
				local chunks = Chikei.chunkListOf(def.hani)
				local retsu, masu = 0, 0
				for index, chunk in chunks do
					local r, c = Chikei.kaku(api, terrain, def, chunk[1], chunk[2])
					retsu += r
					masu += c
					if index % 4 == 0 then
						terrain:SetAttribute(D.JOTAI, `chikei {index}/{#chunks}`)
						env.yasumu()
					end
				end
				terrain:SetAttribute(D.RETSU, retsu)
				terrain:SetAttribute(D.CELLS, masu)
				terrain:SetAttribute(D.JOTAI, "done")
			end)
			if not ok then
				terrain:SetAttribute(D.JOTAI, `fail: {err}`)
			end
		end)
		table.insert(
			lines,
			`started the terrain (wait until Terrain attribute {D.JOTAI} is "done"; mark {Yama.MARK} = {version})`
		)
		return table.concat(lines, "\n")
	end

	-- Studio の環境。shared は Shared の写し（親なし。編集中のプレースの require は、前に読んだモジュールの古い中身を覚えて
	-- いることがあるので、道具が写しを作って渡す）。meshYomu・assetYomu は、メッシュの部品と素材の読み込み（道具の側で呼ぶ）
	function D.studioEnv(
		gameRoot: any,
		shared: any,
		meshYomu: (mesh: string) -> any?,
		assetYomu: (assetId: number) -> any?
	): Env
		local RunService = gameRoot:GetService("RunService")
		local CollectionService = gameRoot:GetService("CollectionService")
		local ba = gameRoot:GetService("Workspace")
		local function yomu(name: string): any
			local module = shared:FindFirstChild(name)
			if not module then
				return nil
			end
			local ok, result = pcall(require, module)
			return if ok then result else nil
		end
		local haichi = yomu("Haichi")
		local hayashi = yomu("Hayashi")
		local kasa: (() -> any)? = nil
		local proto = meshYomu(KeshikiDogu.KASA_MESH)
		if proto then
			proto.CastShadow = true
			pcall(function()
				proto.CollisionFidelity = Enum.CollisionFidelity.Box
			end)
			kasa = function(): any
				return proto:Clone()
			end
		end
		return {
			placeId = gameRoot.PlaceId,
			isRunning = RunService:IsRunning(),
			workspace = ba,
			serverStorage = gameRoot:GetService("ServerStorage"),
			terrain = ba.Terrain,
			chikei = yomu("Chikei"),
			hayashi = hayashi,
			yama = yomu(`{STAGE}Chikei`),
			enkei = yomu(`{STAGE}Enkei`),
			haichi = if haichi then haichi.get(STAGE) else nil,
			mejirushi = yomu("Mejirushi"),
			addTag = function(instance: any, tag: string)
				CollectionService:AddTag(instance, tag)
			end,
			now = function(): string
				local t = os.date("*t") :: any
				return string.format("%04d%02d%02d-%02d%02d%02d", t.year, t.month, t.day, t.hour, t.min, t.sec)
			end,
			kasa = kasa,
			moto = if hayashi then hayashi.motoOf(api, assetYomu) else nil,
			hajimeru = function(fn: () -> ())
				task.spawn(fn)
			end,
			yasumu = function()
				task.wait()
			end,
		}
	end

	return D
end

return KeshikiDogu
