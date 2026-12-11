--!strict
-- 伊賀4「雑賀の山の決戦」（Iga4）の地形（Terrain）と林・竹束・沢の水面・見えない壁を、プレースに置く道具（#400）。伊賀1・
-- 伊賀3 の景色の道具と同じ共通の部品（src/shared/Chikei.luau・Hayashi.luau）で描き、伊賀4 の違い（範囲・高さの図・材質・
-- 木の種類の決め方・竹束と土塁の置き場所・印の名前）は src/shared/Iga4Chikei.luau から読む。ゲームには入らない（Rojo の
-- 同期の外）。中身をそのまま流して使う。Lune の検査（iga4_keshiki.spec.luau）からも読む。
--
-- 置くもの
-- - 地形: Iga4Chikei.HANI の範囲（区画の中心から x -1088〜1088・z -1088〜960）。伊賀1・伊賀3 と違い、区画（1000 × 1200）の
--   中にも描く（平野・段と坂・土塁・沢の窪み。床の Part は Terrain の下に隠れる）。材質の色はどの区画も同じ表（Terrain
--   全体に効く）。Terrain の Attribute に塗った印（Iga4KeshikiChikei = 版）と範囲（Iga4KeshikiChikeiHani）を書く。
--   描く前に消す範囲は、今の範囲と前の版の範囲（Iga4Chikei.MAE_NO_HANI。z -1664 まで）を包む箱（範囲を北で縮めたので、
--   今の範囲の外に前の版の峰を残さない）
-- - Workspace.Stages.Iga4.Keshiki の下（区画の道具 iga4_kukaku.luau が置き直しのときに引き継ぐ）
--   - Mori1・Mori2…: 林（杉・松・紅葉・竹。1 本 1 Model・Atomic、当たり・接触・空間クエリなし）
--   - Takezaba: 竹束（Iga4Chikei.OKIMONO の Takezaba の行。1 つ 1 Model。当たりなし。Attribute に Kind・X・Z・Yaw・Nagasa。
--     鉄砲の遮りの判定 #402 は、置き場所の表を読む）。土塁（Dorui の行）は地形の盛り土で、部品は無い
--   - Sawa: 沢の水面（見た目だけの薄い板。当たり・空間クエリなし。Terrain の Water は地面を探す光線に当たるので使わない）
--   - MienaiKabe: 見えない壁（透明・当たりあり・フォルダにタグ NotGround）。門の壁（MonService が門ごとに 1 つの高さで
--     立てる板）と外周の壁（床から 24）は、地形が高い所では埋まるか下が空くので、同じ所を y -10〜260 で塞ぐ。門の口には
--     掛けない
--     タグ NotGround の物は、地面の高さの計算（Ground.luau）には当たらず、吹き飛びで飛んでいる体（Combat/Hanno.luau）は
--     落石の岩と同じ扱いで止まる（面に沿って落ちる。着地はしない）。範囲の目印 Bounds（高さ 100）は水平の判定にだけ
--     使われるので、地形が上の端（y 75）を越えてもよい
--
-- 使い方（編集中のプレース。Team Create では置いた物がそのままクラウドの保存に乗る）
-- - 先に区画（iga4_kukaku.luau の place）が置いてあること。src/shared の Chikei・Hayashi・Iga4Chikei・Haichi・Mejirushi が
--   Rojo で同期された後に流す（Shared の写しから読む）
-- - MODE "check": 何も変えない。描く範囲と消す範囲・塊とマスの数・木と部品の数・ほかの区画・ロビー・ほかの区画の地形との
--   離れ・歩く面の見張り（拠点の台のずれ・道の傾き・門の壁の下の隙間）・見え方（低い画質の描く距離 450 の内と、読み込みの
--   距離 1000 の内）を返す
-- - MODE "place": 確かめが通ったときだけ置く。Keshiki はすぐ置き換え（前の物は ServerStorage.Iga4KeshikiHokan.<時刻> へ
--   移す。消さない）、地形は少しずつ描く。Terrain の Attribute の Iga4KeshikiJotai が "done" になれば済み（途中は
--   "clear i/N"・"chikei i/N"、失敗は "fail: ..."）
-- - MODE "chikei": 地形だけを描き直す。"buhin": Keshiki だけを置き直す
-- - MODE "enkei": 遠景（区画の外の山並みの身代わりと下地。src/shared/Iga4Enkei.luau。#401）だけを置く。区画の Enkei が今の版
--   なら何もしない。違う版なら前の物を ServerStorage.Iga4KeshikiHokan.<時刻> へ移す（消さない）。place も同じく遠景を置く。
--   地形の高さの図は DAN の版（Iga4Chikei.defOf(dan).takasa）から読む
-- - MODE "remove": Keshiki を控えへ移し、この道具の描いた範囲の地形を消して印を外す（区画は平らな床へ戻る）
-- - DAN: 歩く面の段の高さへ掛ける倍率（nil は Iga4Chikei.DAN_BAIRITSU = 1）。0 にすると、拠点・道・門の口は全部平野の
--   高さになり、山肌だけが立ち上がる（坂の上で体や見た目が乱れた時の戻り道。DAN を変えたら place で地形と Keshiki の
--   両方を置き直す。竹束・沢・見えない壁の高さも変わる）
-- - 控え: 控えへ移すのは Keshiki（林・竹束・水面・見えない壁）だけ。地形は Terrain なので控えへ移せない（place と chikei は
--   前の地形を消して描き直す）。前の地形へ戻すには、その版の src/shared と道具（2026-12-08.1 は 09690b68）を流し直す
--   （塗った印の版を見る）
-- - ほかの区画とロビーの物・ほかの区画の地形（印の範囲）には触れない。返す文字と Attribute の値は ASCII だけ

-- 流す人が変える値
local MODE: "check" | "place" | "remove" | "chikei" | "buhin" | "enkei" = "check"
local DAN: number? = nil

-- Lune の検査から読むときは game が無いので、Roblox の型と Instance を @lune/roblox から借りる
local roblox = if game == nil then (require :: any)("@lune/roblox") else nil
local Instance = if roblox then roblox.Instance else Instance
local Vector3 = if roblox then roblox.Vector3 else Vector3
local CFrame = if roblox then roblox.CFrame else CFrame
local Color3 = if roblox then roblox.Color3 else Color3
local Enum = if roblox then roblox.Enum else Enum
local Region3 = if roblox then roblox.Region3 else Region3

local Iga4Keshiki = {}

Iga4Keshiki.PLACE_ID = 115094692564083
Iga4Keshiki.VERSION = "2026-12-08.2"
Iga4Keshiki.STAGE = "Iga4"
-- 区画の下のフォルダ（区画の道具 iga4_kukaku.luau が置き直しのときに引き継ぐ）と、その印
Iga4Keshiki.FOLDER = "Keshiki"
Iga4Keshiki.MARK = "Iga4Keshiki"
Iga4Keshiki.HOKAN = "Iga4KeshikiHokan"
-- Keshiki の下の名前
Iga4Keshiki.TAKEZABA = "Takezaba"
Iga4Keshiki.SAWA = "Sawa"
Iga4Keshiki.MIENAI_KABE = "MienaiKabe"
-- 進み具合と数を書く Terrain の Attribute（区画の置き直しで動かない所）
Iga4Keshiki.JOTAI = "Iga4KeshikiJotai"
Iga4Keshiki.RETSU = "Iga4KeshikiRetsu"
Iga4Keshiki.CELLS = "Iga4KeshikiCells"
-- 区画の道具の印（iga4_kukaku.luau の MARK）
Iga4Keshiki.KUKAKU_MARK = "Iga4Kukaku"
-- ほかの区画（範囲の目印）・ロビー・ほかの区画の地形との間の下限（ADR 0006）
Iga4Keshiki.HANARE_MIN = 1024
-- 木の数の上限（伊賀1 の林の合計。スマホの重さの基準）
Iga4Keshiki.KI_MAX = 475
-- 林を 1 つのフォルダにまとめる本数
Iga4Keshiki.MORI_HITOMATOMARI = 120
-- 杉の葉の笠のメッシュ（伊賀1・伊賀3 と同じ）
Iga4Keshiki.KASA_MESH = "rbxassetid://1033714"
-- 地面の高さの計算から外すタグ（src/shared/Ground.luau の IGNORE_TAG。検査が照らす）
Iga4Keshiki.NOT_GROUND = "NotGround"
-- 竹束の竹を支えの側へ倒す角度（度）
Iga4Keshiki.TAKE_KATAMUKI = 7
-- 竹束・沢の水面の色（RGB）
Iga4Keshiki.IRO = {
	Take = { { 150, 142, 84 }, { 138, 132, 78 }, { 160, 150, 92 } },
	Nawa = { 74, 60, 44 },
	Sasae = { 96, 76, 52 },
	Mizu = { 58, 100, 112 },
}

-- 共通の部品へ渡す Roblox の型
Iga4Keshiki.API = {
	Instance = Instance,
	Vector3 = Vector3,
	CFrame = CFrame,
	Color3 = Color3,
	Enum = Enum,
	Region3 = Region3,
}

-- 流す環境。chikei・hayashi・iga4Chikei は Shared の同じ名前のモジュール、haichi は Shared.Haichi の Iga4 の構成、
-- mejirushi は Shared.Mejirushi（名前）。terrain は Workspace.Terrain
export type Env = {
	placeId: number,
	isRunning: boolean,
	workspace: any,
	serverStorage: any,
	terrain: any,
	chikei: any,
	hayashi: any,
	iga4Chikei: any,
	-- 遠景の並び（Shared.Iga4Enkei。無ければ遠景を置かない）
	iga4Enkei: any?,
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
function Iga4Keshiki.hakoListOf(env: Env, haniList: { any }): { any }
	local names = env.mejirushi :: { STAGES: string, FOLDER: string, BOUNDS: string, LOBBY: string }
	local list = {}
	local stages = env.workspace:FindFirstChild(names.STAGES)
	for _, child in if stages then stages:GetChildren() else {} do
		local folder = child:FindFirstChild(names.FOLDER)
		local bounds = if folder then folder:FindFirstChild(names.BOUNDS) else nil
		if child.Name ~= Iga4Keshiki.STAGE and bounds and bounds:IsA("BasePart") then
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
		if hako.name ~= env.iga4Chikei.MARK then
			table.insert(list, hako)
		end
	end
	return list
end

-- 描く前に消す範囲の形（Chikei.kesu へ渡す）: 今の範囲と、前の版が描いた範囲（Iga4Chikei.MAE_NO_HANI）を包む箱
function Iga4Keshiki.kesuDefOf(env: Env, def: any): any
	local hani = def.hani
	local mae = env.iga4Chikei.MAE_NO_HANI
	if not mae then
		return def
	end
	return {
		mark = def.mark,
		center = def.center,
		hani = {
			minX = math.min(hani.minX, mae.minX),
			maxX = math.max(hani.maxX, mae.maxX),
			minZ = math.min(hani.minZ, mae.minZ),
			maxZ = math.max(hani.maxZ, mae.maxZ),
			soko = math.min(hani.soko, mae.soko),
		},
		takasa = def.takasa,
		zairyo = def.zairyo,
		yuka = def.yuka,
	}
end

-- 配置の構成（Haichi の Iga4）と地形の形（Iga4Chikei）の、区画・拠点・門の違い（ASCII）。無ければ空
function Iga4Keshiki.awaseOf(env: Env): { string }
	local Iga4Chikei = env.iga4Chikei
	local chigai: { string } = {}
	local mejirushi = env.haichi and env.haichi.shikenMejirushi
	local chushin = mejirushi and mejirushi.kariKukaku
	if
		not chushin
		or chushin.x ~= Iga4Chikei.CENTER.x
		or chushin.z ~= Iga4Chikei.CENTER.z
		or mejirushi.kukakuSizeX ~= Iga4Chikei.KUKAKU.sizeX
		or mejirushi.kukakuSizeZ ~= Iga4Chikei.KUKAKU.sizeZ
	then
		return { "kukaku (center and size)" }
	end
	local kazu = 0
	for _ in mejirushi.kyoten do
		kazu += 1
	end
	if kazu ~= #Iga4Chikei.KYOTEN then
		table.insert(chigai, `kyoten count {kazu}`)
	end
	for _, dai in Iga4Chikei.KYOTEN do
		local ichi = mejirushi.kyoten[dai.id]
		if not ichi or ichi.x ~= dai.x or ichi.z ~= dai.z or ichi.sizeX ~= dai.sizeX or ichi.sizeZ ~= dai.sizeZ then
			table.insert(chigai, `kyoten {dai.id}`)
		end
	end
	local monList = mejirushi.mon or {}
	if #monList ~= #Iga4Chikei.MON then
		table.insert(chigai, `mon count {#monList}`)
	end
	for index, dan in Iga4Chikei.MON do
		local mon = monList[index]
		if not mon or mon.id ~= dan.id or mon.x ~= dan.x or mon.z ~= dan.z or mon.haba ~= dan.haba then
			table.insert(chigai, `mon {dan.id}`)
		end
	end
	return chigai
end

-- 林を親 folder の下に組む（Mori1・Mori2… のフォルダに、1 本 1 Model）。部品の数を返す
function Iga4Keshiki.buildMori(env: Env, folder: any, ki: { any }): number
	local center = env.iga4Chikei.CENTER
	local counts: { [string]: number } = {}
	local parts = 0
	for index, m in ki do
		local groupName = `Mori{math.floor((index - 1) / Iga4Keshiki.MORI_HITOMATOMARI) + 1}`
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
		env.hayashi.kumu(
			Iga4Keshiki.API,
			model,
			m,
			Vector3.new(center.x + m.x, m.y, center.z + m.z),
			env.kasa,
			env.moto
		)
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
function Iga4Keshiki.buildTakezaba(env: Env, folder: any, dan: number): number
	local Iga4Chikei = env.iga4Chikei
	local center = Iga4Chikei.CENTER
	local takasa = Iga4Chikei.takasaOf(dan)
	local katachi = Iga4Chikei.TAKEZABA
	local iro = Iga4Keshiki.IRO
	local group = Instance.new("Folder")
	group.Name = Iga4Keshiki.TAKEZABA
	group.Parent = folder
	local parts = 0
	local bango = 0
	for _, okimono in Iga4Chikei.OKIMONO do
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
					* CFrame.Angles(0, 0, math.pi / 2 - math.rad(Iga4Keshiki.TAKE_KATAMUKI)),
				iro.Take[1 + math.floor(rand() * #iro.Take)],
				Enum.Material.Wood,
				Enum.PartType.Cylinder
			)
			parts += 1
		end
		-- 縄（束を横に巻く帯）2 本
		local naka = (hikui + takai) / 2
		local taoshi = math.tan(math.rad(Iga4Keshiki.TAKE_KATAMUKI))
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
function Iga4Keshiki.buildSawa(env: Env, folder: any, dan: number): number
	local Iga4Chikei = env.iga4Chikei
	local center = Iga4Chikei.CENTER
	local model = Instance.new("Model")
	model.Name = Iga4Keshiki.SAWA
	local parts = 0
	for index, m in Iga4Chikei.sawaMizuOf(dan) do
		local atsumi = Iga4Chikei.SAWA.atsumi
		local part = mitame(
			model,
			`Mizu{index}`,
			Vector3.new(m.haba, atsumi, m.nagasa),
			CFrame.new(center.x + m.x, m.y - atsumi / 2, center.z + m.z) * CFrame.Angles(0, -math.rad(m.yaw), 0),
			Iga4Keshiki.IRO.Mizu,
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

-- 見えない壁を親 folder の下に組む（フォルダにタグ NotGround。門の壁の四角と外周の壁の四角を y shita〜ue で塞ぐ）。
-- 部品の数を返す
function Iga4Keshiki.buildKabe(env: Env, folder: any, dan: number): number
	local Iga4Chikei = env.iga4Chikei
	local center = Iga4Chikei.CENTER
	local hani = Iga4Chikei.MIENAI_KABE
	local group = Instance.new("Folder")
	group.Name = Iga4Keshiki.MIENAI_KABE
	env.addTag(group, Iga4Keshiki.NOT_GROUND)
	local parts = 0
	local function oku(name: string, x: number, z: number, sizeX: number, sizeZ: number)
		local part = Instance.new("Part")
		part.Name = name
		part.Anchored = true
		part.CanCollide = true
		part.CanTouch = false
		part.CastShadow = false
		part.Locked = true
		part.Transparency = 1
		part.Size = Vector3.new(sizeX, hani.ue - hani.shita, sizeZ)
		part.CFrame = CFrame.new(center.x + x, (hani.ue + hani.shita) / 2, center.z + z)
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.Parent = group
		parts += 1
	end
	for _, kabe in Iga4Chikei.sotoKabeOf() do
		oku(`Soto{kabe.name}`, kabe.x, kabe.z, kabe.sizeX, kabe.sizeZ)
	end
	local kazu: { [string]: number } = {}
	for _, kabe in Iga4Chikei.kabeOf(dan) do
		kazu[kabe.mon] = (kazu[kabe.mon] or 0) + 1
		oku(`{kabe.mon}{kazu[kabe.mon]}`, kabe.x, kabe.z, kabe.sizeX, kabe.sizeZ)
	end
	group.Parent = folder
	return parts
end

-- Keshiki を親なしで組む。木・竹束・水面・見えない壁の部品の数も返す
function Iga4Keshiki.build(
	env: Env,
	ki: { any },
	dan: number,
	stamp: string
): (any, { mori: number, takezaba: number, sawa: number, kabe: number })
	local folder = Instance.new("Folder")
	folder.Name = Iga4Keshiki.FOLDER
	folder:SetAttribute(Iga4Keshiki.MARK, Iga4Keshiki.VERSION)
	folder:SetAttribute("Kai", stamp)
	folder:SetAttribute("Dan", dan)
	local kazu = {
		mori = Iga4Keshiki.buildMori(env, folder, ki),
		takezaba = Iga4Keshiki.buildTakezaba(env, folder, dan),
		sawa = Iga4Keshiki.buildSawa(env, folder, dan),
		kabe = Iga4Keshiki.buildKabe(env, folder, dan),
	}
	folder:SetAttribute("Kazu", kazu.mori + kazu.takezaba + kazu.sawa + kazu.kabe)
	return folder, kazu
end

local function hokanOf(env: Env, stamp: string): any
	local hokan = env.serverStorage:FindFirstChild(Iga4Keshiki.HOKAN)
	if not hokan then
		hokan = Instance.new("Folder")
		hokan.Name = Iga4Keshiki.HOKAN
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

function Iga4Keshiki.run(env: Env, mode: string, danSashizu: number?): string
	local lines = { `[Iga4Keshiki] version {Iga4Keshiki.VERSION} MODE {mode}` }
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
	if env.placeId ~= Iga4Keshiki.PLACE_ID then
		return stop(`place id is {env.placeId} (expected {Iga4Keshiki.PLACE_ID})`)
	end
	if env.isRunning then
		return stop("a playtest is running. run this in Edit")
	end
	local Chikei, Hayashi, Iga4Chikei = env.chikei, env.hayashi, env.iga4Chikei
	local names = env.mejirushi
	if not (Chikei and Hayashi and Iga4Chikei and names) then
		return stop("Shared.Chikei / Hayashi / Iga4Chikei / Mejirushi are not readable (sync src with Rojo first)")
	end
	local dan = danSashizu or Iga4Chikei.DAN_BAIRITSU
	if type(dan) ~= "number" or dan < 0 or dan > 1 then
		return stop(`DAN is {tostring(dan)} (0 to 1)`)
	end
	local chigai = Iga4Keshiki.awaseOf(env)
	if #chigai > 0 then
		return stop(`Haichi Iga4 does not match Iga4Chikei: {table.concat(chigai, "; ")}`)
	end
	local stages = env.workspace:FindFirstChild(names.STAGES)
	local kukaku = if stages then stages:FindFirstChild(Iga4Keshiki.STAGE) else nil
	if not kukaku or kukaku:GetAttribute(Iga4Keshiki.KUKAKU_MARK) == nil then
		return stop(`Workspace.{names.STAGES}.{Iga4Keshiki.STAGE} placed by iga4_kukaku is missing (place it first)`)
	end
	local old = kukaku:FindFirstChild(Iga4Keshiki.FOLDER)
	if old and old:GetAttribute(Iga4Keshiki.MARK) == nil then
		return stop(`{Iga4Keshiki.FOLDER} has no mark of this tool (not overwriting hand-made things)`)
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
	local painted = terrain:GetAttribute(Iga4Chikei.MARK)
	local def = Iga4Chikei.defOf(dan)
	local jibun = Chikei.haniOf(def)
	local hakoList = Iga4Keshiki.hakoListOf(env, haniList)
	local tonari, aida = Chikei.tonariOf(jibun, hakoList)
	if tonari and aida < Iga4Keshiki.HANARE_MIN then
		return stop(`terrain range is {math.floor(aida)} from {tonari} (need {Iga4Keshiki.HANARE_MIN} or more)`)
	end
	-- 消す範囲（今の範囲と前の版の範囲を包む箱）も、ほかの区画・ロビー・ほかの区画の地形から離れていること
	local kesuDef = Iga4Keshiki.kesuDefOf(env, def)
	local kesuHako = Chikei.haniOf(kesuDef)
	local kesuTonari, kesuAida = Chikei.tonariOf(kesuHako, hakoList)
	if kesuTonari and kesuAida < Iga4Keshiki.HANARE_MIN then
		return stop(`clear range is {math.floor(kesuAida)} from {kesuTonari} (need {Iga4Keshiki.HANARE_MIN} or more)`)
	end
	table.insert(
		lines,
		`terrain range x {jibun.x0}..{jibun.x1} z {jibun.z0}..{jibun.z1} (local x {def.hani.minX}..{def.hani.maxX} z {def.hani.minZ}..{def.hani.maxZ}), nearest {if tonari
			then `{tonari} {math.floor(aida)}`
			else "none"} (need {Iga4Keshiki.HANARE_MIN}), current mark {tostring(painted)}, terrain cells now {cells}, dan {dan}`
	)
	table.insert(
		lines,
		`clear range x {kesuHako.x0}..{kesuHako.x1} z {kesuHako.z0}..{kesuHako.z1} (this range and the range of the previous version)`
	)

	-- 遠景（#401）。区画の Enkei の版を見て、違えば置き換える
	local Enkei = env.iga4Enkei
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
		table.insert(lines, "Enkei: Shared.Iga4Enkei is not readable (not placing the far view)")
	end
	local function okuEnkei(stamp: string)
		if not (Enkei and enkeiKaeru) then
			return
		end
		if oldEnkei then
			oldEnkei.Parent = hokanOf(env, stamp)
			table.insert(lines, `moved the old Enkei to ServerStorage.{Iga4Keshiki.HOKAN}.{stamp}`)
		end
		local enkei, kazu = Enkei.kumu(Iga4Keshiki.API, Iga4Chikei.CENTER, "Persistent", def.takasa)
		enkei.Parent = kukaku
		table.insert(lines, `placed Enkei {Enkei.VERSION} (parts {kazu})`)
	end
	if mode == "enkei" then
		if not Enkei then
			return stop("Shared.Iga4Enkei is not readable (sync src with Rojo first)")
		end
		okuEnkei(env.now())
		return table.concat(lines, "\n")
	end

	if mode == "remove" then
		local stamp = env.now()
		if old then
			old.Parent = hokanOf(env, stamp)
			table.insert(lines, `moved {Iga4Keshiki.FOLDER} to ServerStorage.{Iga4Keshiki.HOKAN}.{stamp}`)
		end
		if painted ~= nil then
			Chikei.kesu(Iga4Keshiki.API, terrain, kesuDef, function() end)
			Chikei.kesuShirushi(terrain, def)
			terrain:SetAttribute(Iga4Keshiki.JOTAI, nil)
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
	local mihari = Iga4Chikei.mihari(dan)
	table.insert(
		lines,
		`walk surfaces: kyoten flat err {fmt(mihari.daiZure)}, path slope max {fmt(mihari.michiKatamuki)} ({mihari.michiNamae}; cap {Iga4Chikei.KATAMUKI_MAX}), path side err {fmt(
			mihari.michiYoko
		)}, gate mouth err {fmt(mihari.monZure)}, gap under gate walls {fmt(mihari.kabeSukima)}, top inside {math.floor(
			mihari.ue
		)}`
	)
	if
		mihari.daiZure > 1e-6
		or mihari.monZure > 1e-6
		or mihari.michiKatamuki > Iga4Chikei.KATAMUKI_MAX
		or mihari.kabeSukima > 0
		or mihari.okimonoHanare < Iga4Chikei.OKIMONO_YOYU
	then
		return stop("walk surfaces are out of the rules (kyoten flat, path slope, gate mouth, gap under walls, props)")
	end
	local ki = Hayashi.moriOf(Iga4Chikei.moriDefOf(dan))
	local shurui: { [string]: number } = {}
	local naka = 0
	for _, m in ki do
		shurui[m.kind] = (shurui[m.kind] or 0) + 1
		if Iga4Chikei.naka(m.x, m.z) then
			naka += 1
		end
	end
	if #ki > Iga4Keshiki.KI_MAX then
		return stop(`trees {#ki} (max {Iga4Keshiki.KI_MAX})`)
	end
	local stamp = env.now()
	local keshiki, buhin = Iga4Keshiki.build(env, ki, dan, stamp)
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
	local miruKyori = Iga4Chikei.MIRU_KYORI
	local function kaku(a: number?, d: number): string
		return if a then `{string.format("%.1f", a)}deg@{math.floor(d)}` else "-"
	end
	for _, item in Iga4Chikei.MIRU do
		local me = def.takasa(item.x, item.z) + Iga4Chikei.MIRU_TAKASA
		local a1, d1 = Chikei.miage(def, item.x, me, item.z, item.yaw, Iga4Chikei.MIRU_HABA, miruKyori.chikai, 8)
		local a2, d2 = Chikei.miage(def, item.x, me, item.z, item.yaw, Iga4Chikei.MIRU_HABA, miruKyori.yomikomi, 8)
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
			table.insert(lines, `moved the old {Iga4Keshiki.FOLDER} to ServerStorage.{Iga4Keshiki.HOKAN}.{stamp}`)
		end
		keshiki.Parent = kukaku
		table.insert(lines, `placed {Iga4Keshiki.FOLDER} (trees {#ki}, dan {dan})`)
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
	local version = Iga4Chikei.versionOf(dan)
	terrain:SetAttribute(Iga4Keshiki.JOTAI, "start")
	env.hajimeru(function()
		local ok, err = pcall(function()
			Chikei.kesu(Iga4Keshiki.API, terrain, kesuDef, function(i: number, total: number)
				terrain:SetAttribute(Iga4Keshiki.JOTAI, `clear {i}/{total}`)
				env.yasumu()
			end)
			Chikei.nuru(Iga4Keshiki.API, terrain)
			Chikei.shirusu(terrain, def, version)
			local chunks = Chikei.chunkListOf(def.hani)
			local retsu, masu = 0, 0
			for index, chunk in chunks do
				local r, c = Chikei.kaku(Iga4Keshiki.API, terrain, def, chunk[1], chunk[2])
				retsu += r
				masu += c
				if index % 4 == 0 then
					terrain:SetAttribute(Iga4Keshiki.JOTAI, `chikei {index}/{#chunks}`)
					env.yasumu()
				end
			end
			terrain:SetAttribute(Iga4Keshiki.RETSU, retsu)
			terrain:SetAttribute(Iga4Keshiki.CELLS, masu)
			terrain:SetAttribute(Iga4Keshiki.JOTAI, "done")
		end)
		if not ok then
			terrain:SetAttribute(Iga4Keshiki.JOTAI, `fail: {err}`)
		end
	end)
	table.insert(
		lines,
		`started the terrain (wait until Terrain attribute {Iga4Keshiki.JOTAI} is "done"; mark {Iga4Chikei.MARK} = {version})`
	)
	return table.concat(lines, "\n")
end

function Iga4Keshiki.studioEnv(): Env
	local RunService = game:GetService("RunService")
	local CollectionService = game:GetService("CollectionService")
	-- Shared は写しを読む（親なしの写し。プレースには入れない）。編集中のプレースの require は、前に読んだモジュールの古い中身を
	-- 覚えていることがある（iga4_kukaku.luau と同じ）
	local moto = game:GetService("ReplicatedStorage"):FindFirstChild("Shared")
	local shared = if moto then moto:Clone() else nil
	local function yomu(name: string): any
		local module = shared and shared:FindFirstChild(name)
		if not module then
			return nil
		end
		local ok, result = pcall(require, module)
		return if ok then result else nil
	end
	local haichi = yomu("Haichi")
	local hayashiMoto = yomu("Hayashi")
	local kasa: (() -> any)? = nil
	local AssetService = game:GetService("AssetService")
	local ok, proto = pcall(function()
		return (AssetService :: any):CreateMeshPartAsync((Content :: any).fromUri(Iga4Keshiki.KASA_MESH))
	end)
	if not ok then
		ok, proto = pcall(function()
			return (AssetService :: any):CreateMeshPartAsync(Iga4Keshiki.KASA_MESH)
		end)
	end
	if ok and proto then
		local part = proto :: any
		part.CastShadow = true
		pcall(function()
			part.CollisionFidelity = Enum.CollisionFidelity.Box
		end)
		kasa = function(): any
			return part:Clone()
		end
	end
	return {
		placeId = game.PlaceId,
		isRunning = RunService:IsRunning(),
		workspace = workspace,
		serverStorage = game:GetService("ServerStorage"),
		terrain = workspace.Terrain,
		chikei = yomu("Chikei"),
		hayashi = yomu("Hayashi"),
		iga4Chikei = yomu("Iga4Chikei"),
		iga4Enkei = yomu("Iga4Enkei"),
		haichi = if haichi then haichi.get(Iga4Keshiki.STAGE) else nil,
		mejirushi = yomu("Mejirushi"),
		addTag = function(instance: any, tag: string)
			CollectionService:AddTag(instance, tag)
		end,
		now = function(): string
			local t = os.date("*t") :: any
			return string.format("%04d%02d%02d-%02d%02d%02d", t.year, t.month, t.day, t.hour, t.min, t.sec)
		end,
		kasa = kasa,
		moto = if hayashiMoto
			then hayashiMoto.motoOf(Iga4Keshiki.API, function(assetId: number): any?
				local yometa, loaded = pcall(function()
					return game:GetService("InsertService"):LoadAsset(assetId)
				end)
				return if yometa then loaded else nil
			end)
			else nil,
		hajimeru = function(fn: () -> ())
			task.spawn(fn)
		end,
		yasumu = function()
			task.wait()
		end,
	}
end

if game == nil then
	-- Lune の検査から読んだとき
	return Iga4Keshiki
end

return Iga4Keshiki.run(Iga4Keshiki.studioEnv(), MODE, DAN)
