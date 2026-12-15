--!strict
-- 伊賀2「伊賀の城 炎上」（Iga2Shin）の地形（Terrain）と林を、プレースに置く道具（本人 2026-12-15「伊賀1の作業と同じく、
-- 伊賀2,3 を 伊賀4ぐらいのクオリティのマップに。見た目の話」）。伊賀3 の景色の道具（iga3_keshiki.luau）と同じ共通の部品
-- （src/shared/Chikei.luau・Hayashi.luau・ShiroChikei.luau）で描き、伊賀2 の違いは src/shared/Iga2ShinChikei.luau から読む。
-- ゲームには入らない（Rojo の同期の外）。中身をそのまま流して使う。
--
-- 置くもの
-- - 地形: Iga2ShinChikei.HANI の範囲（区画の中心から x -960〜896・z -1024〜1792）。区画の外は東西と南に夜の山、区画の中は
--   高さ 0 の平らな地面（城の中は石畳・砂・土、城の外の野は通れる範囲の外に土手）。Terrain の Attribute に塗った印
--   （Iga2ShinKeshikiChikei = 版）と範囲（Iga2ShinKeshikiChikeiHani = "x0,x1,z0,z1"）を書く
-- - 林: Workspace.Stages.Iga2Shin.Keshiki の下に、杉・松・竹（1 本 1 Model・Atomic、当たり・接触・空間クエリなし、影なし）
-- - 描き終えたら、床（Floor）と城の地面の板（Shiro の Jimen・Michi）を見えなくする（当たりはそのまま。前の Transparency は
--   Attribute の ShiroChikeiMae に控える）。Terrain の Attribute の Iga2ShinKeshikiNaka に版を書く（区画の道具
--   iga2shin_kukaku.luau が、置き直した新しい床と板をもう一度見えなくするのに読む）
--
-- 使い方（編集中のプレース。Team Create では置いた物がそのままクラウドの保存に乗る）
-- - 先に区画（iga2shin_kukaku.luau）が置いてあること。src/shared の Chikei・Hayashi・ShiroChikei・Iga2ShinChikei・
--   Iga2ShinShiro・Haichi・Mejirushi が Rojo で同期された後に流す（Shared の写しから読む）
-- - MODE "check": 何も変えない。描く範囲・塊とマスの数・木の数・ほかの区画・ロビー・ほかの区画の地形との離れを返す
-- - MODE "place": 確かめが通ったときだけ置く。林はすぐ置き換え（前の林は ServerStorage.Iga2ShinKeshikiHokan.<時刻> へ移す）、
--   地形は少しずつ描く。Terrain の Attribute の Iga2ShinKeshikiJotai が "done" になれば済み（途中は "chikei i/N"、
--   失敗は "fail: ..."）
-- - MODE "chikei": 地形だけを描き直す。"buhin": 林だけを置き直す
-- - MODE "remove": 林を控えへ移し、この道具の描いた範囲の地形を消して印を外し、見えなくした床と城の地面の板を戻す
-- - TAMESHI を true にすると、テストプレイのサーバーで保存せずに試せる（止めれば消える。編集中に true のままだと止まる）
-- - ほかの区画とロビーの物・ほかの区画の地形（印の範囲）には触れない。返す文字と Attribute の値は ASCII だけ

-- 流す人が変える値
local MODE: "check" | "place" | "remove" | "chikei" | "buhin" = "check"
-- テストプレイのサーバーで保存せずに試すときだけ true にする
local TAMESHI = false

local Iga2ShinKeshiki = {}

Iga2ShinKeshiki.PLACE_ID = 115094692564083
Iga2ShinKeshiki.VERSION = "2026-12-15.2"
Iga2ShinKeshiki.STAGE = "Iga2Shin"
-- 林のフォルダ（区画の道具 iga2shin_kukaku.luau が置き直しのときに引き継ぐ）と、その印
Iga2ShinKeshiki.FOLDER = "Keshiki"
Iga2ShinKeshiki.MARK = "Iga2ShinKeshiki"
Iga2ShinKeshiki.HOKAN = "Iga2ShinKeshikiHokan"
-- 進み具合と数を書く Terrain の Attribute（区画の置き直しで動かない所）
Iga2ShinKeshiki.JOTAI = "Iga2ShinKeshikiJotai"
Iga2ShinKeshiki.RETSU = "Iga2ShinKeshikiRetsu"
Iga2ShinKeshiki.CELLS = "Iga2ShinKeshikiCells"
-- 区画の中を描いた印（地形の版。区画の道具が読む）と、見えなくした板の数
Iga2ShinKeshiki.NAKA = "Iga2ShinKeshikiNaka"
Iga2ShinKeshiki.KAKUSHITA = "Iga2ShinKeshikiKakushita"
-- 区画の道具の印（iga2shin_kukaku.luau の MARK）
Iga2ShinKeshiki.KUKAKU_MARK = "Iga2ShinKukaku"
-- ほかの区画（範囲の目印）・ロビー・ほかの区画の地形との間の下限（ADR 0006）
Iga2ShinKeshiki.HANARE_MIN = 1024
-- 木の数の上限（伊賀1 の林の合計。スマホの重さの基準）
Iga2ShinKeshiki.KI_MAX = 475
-- 林を 1 つのフォルダにまとめる本数
Iga2ShinKeshiki.MORI_HITOMATOMARI = 120
-- 杉の葉の笠のメッシュ（伊賀1 と同じ）
Iga2ShinKeshiki.KASA_MESH = "rbxassetid://1033714"

-- 共通の部品へ渡す Roblox の型
Iga2ShinKeshiki.API = {
	Instance = Instance,
	Vector3 = Vector3,
	CFrame = CFrame,
	Color3 = Color3,
	Enum = Enum,
	Region3 = Region3,
}

-- 流す環境。chikei・hayashi・iga2ShinChikei・iga2ShinShiro・shiroChikei は Shared の同じ名前のモジュール、haichi は
-- Shared.Haichi の Iga2Shin の構成、mejirushi は Shared.Mejirushi（名前）。terrain は Workspace.Terrain
export type Env = {
	placeId: number,
	isRunning: boolean,
	workspace: any,
	serverStorage: any,
	terrain: any,
	chikei: any,
	hayashi: any,
	iga2ShinChikei: any,
	iga2ShinShiro: any,
	shiroChikei: any,
	-- テストプレイのサーバーで保存せずに試すか
	tameshi: boolean?,
	haichi: any,
	mejirushi: { STAGES: string, FOLDER: string, BOUNDS: string, LOBBY: string }?,
	now: () -> string,
	-- 杉の葉の笠を作る（Studio はメッシュ。無ければ四角の部品）
	kasa: (() -> any)?,
	-- メッシュの木の写す元（Hayashi.motoOf。#468）
	moto: any?,
	-- 地形を描く仕事を始める（Studio は task.spawn）と、合間に 1 コマ休む
	hajimeru: (fn: () -> ()) -> (),
	yasumu: () -> (),
}

-- ほかの区画（範囲の目印）とロビー（部品を包む箱）とほかの区画の地形（印の範囲）の箱。自分の区画と地形の印は除く
function Iga2ShinKeshiki.hakoListOf(env: Env, haniList: { any }): { any }
	local names = env.mejirushi :: { STAGES: string, FOLDER: string, BOUNDS: string, LOBBY: string }
	local list = {}
	local stages = env.workspace:FindFirstChild(names.STAGES)
	for _, child in if stages then stages:GetChildren() else {} do
		local folder = child:FindFirstChild(names.FOLDER)
		local bounds = if folder then folder:FindFirstChild(names.BOUNDS) else nil
		if child.Name ~= Iga2ShinKeshiki.STAGE and bounds and bounds:IsA("BasePart") then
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
		if hako.name ~= env.iga2ShinChikei.MARK then
			table.insert(list, hako)
		end
	end
	return list
end

-- 林を親なしで組む（Mori1・Mori2… のフォルダに、1 本 1 Model）。部品の数も返す。夜の区画なので、木は影を落とさない
function Iga2ShinKeshiki.buildMori(env: Env, ki: { any }, stamp: string): (any, number)
	local folder = Instance.new("Folder")
	folder.Name = Iga2ShinKeshiki.FOLDER
	folder:SetAttribute(Iga2ShinKeshiki.MARK, Iga2ShinKeshiki.VERSION)
	folder:SetAttribute("Kai", stamp)
	local center = env.iga2ShinChikei.CENTER
	local counts: { [string]: number } = {}
	local parts = 0
	for index, m in ki do
		local groupName = `Mori{math.floor((index - 1) / Iga2ShinKeshiki.MORI_HITOMATOMARI) + 1}`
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
			Iga2ShinKeshiki.API,
			model,
			m,
			Vector3.new(center.x + m.x, m.y, center.z + m.z),
			env.kasa,
			env.moto
		)
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") then
				parts += 1
				d.CastShadow = false
			end
		end
		model.Parent = group
	end
	folder:SetAttribute("Kazu", parts)
	return folder, parts
end

local function hokanOf(env: Env, stamp: string): any
	local hokan = env.serverStorage:FindFirstChild(Iga2ShinKeshiki.HOKAN)
	if not hokan then
		hokan = Instance.new("Folder")
		hokan.Name = Iga2ShinKeshiki.HOKAN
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

function Iga2ShinKeshiki.run(env: Env, mode: string): string
	local lines = { `[Iga2ShinKeshiki] version {Iga2ShinKeshiki.VERSION} MODE {mode}` }
	local function stop(message: string): string
		table.insert(lines, `STOP: {message}`)
		return table.concat(lines, "\n")
	end
	if mode ~= "check" and mode ~= "place" and mode ~= "remove" and mode ~= "chikei" and mode ~= "buhin" then
		return stop(`MODE is {mode} (check, place, remove, chikei or buhin)`)
	end
	if env.placeId ~= Iga2ShinKeshiki.PLACE_ID then
		return stop(`place id is {env.placeId} (expected {Iga2ShinKeshiki.PLACE_ID})`)
	end
	if env.isRunning and not env.tameshi then
		return stop("a playtest is running. run this in Edit (or set TAMESHI to try without saving)")
	end
	if env.tameshi and not env.isRunning then
		return stop("TAMESHI is true in Edit. set it to false (TAMESHI is for a playtest server)")
	end
	local Chikei, Hayashi, Iga2ShinChikei = env.chikei, env.hayashi, env.iga2ShinChikei
	local Iga2ShinShiro, ShiroChikei = env.iga2ShinShiro, env.shiroChikei
	local names = env.mejirushi
	if not (Chikei and Hayashi and Iga2ShinChikei and Iga2ShinShiro and ShiroChikei and names) then
		return stop(
			"Shared.Chikei / Hayashi / Iga2ShinChikei / Iga2ShinShiro / ShiroChikei / Mejirushi are not readable (sync src with Rojo first)"
		)
	end
	local mejirushi = env.haichi and env.haichi.shikenMejirushi
	local chushin = mejirushi and mejirushi.kariKukaku
	if
		not chushin
		or chushin.x ~= Iga2ShinChikei.CENTER.x
		or chushin.z ~= Iga2ShinChikei.CENTER.z
		or mejirushi.kukakuSizeX ~= Iga2ShinChikei.KUKAKU.sizeX
		or mejirushi.kukakuSizeZ ~= Iga2ShinChikei.KUKAKU.sizeZ
	then
		return stop("Haichi Iga2Shin kukaku (center and size) does not match Iga2ShinChikei")
	end
	local stages = env.workspace:FindFirstChild(names.STAGES)
	local kukaku = if stages then stages:FindFirstChild(Iga2ShinKeshiki.STAGE) else nil
	if not kukaku or kukaku:GetAttribute(Iga2ShinKeshiki.KUKAKU_MARK) == nil then
		return stop(
			`Workspace.{names.STAGES}.{Iga2ShinKeshiki.STAGE} placed by iga2shin_kukaku is missing (place it first)`
		)
	end
	local old = kukaku:FindFirstChild(Iga2ShinKeshiki.FOLDER)
	if old and old:GetAttribute(Iga2ShinKeshiki.MARK) == nil then
		return stop(`{Iga2ShinKeshiki.FOLDER} has no mark of this tool (not overwriting hand-made things)`)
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
	local painted = terrain:GetAttribute(Iga2ShinChikei.MARK)
	-- 区画の中の地形を決める元（通れる範囲と城の部品の足元）
	local kosei = Iga2ShinShiro.koseiOf(env.haichi)
	if not kosei then
		return stop("Iga2ShinShiro.koseiOf returned nil (Haichi Iga2Shin has no shikenMejirushi)")
	end
	local ctx = Iga2ShinChikei.ctxOf(kosei, Iga2ShinShiro.buhinOf(kosei))
	local def = Iga2ShinChikei.defOf(ctx)
	local jibun = Chikei.haniOf(def)
	local tonari, aida = Chikei.tonariOf(jibun, Iga2ShinKeshiki.hakoListOf(env, haniList))
	if tonari and aida < Iga2ShinKeshiki.HANARE_MIN then
		return stop(`terrain range is {math.floor(aida)} from {tonari} (need {Iga2ShinKeshiki.HANARE_MIN} or more)`)
	end
	table.insert(
		lines,
		`terrain range x {jibun.x0}..{jibun.x1} z {jibun.z0}..{jibun.z1} (local x {def.hani.minX}..{def.hani.maxX} z {def.hani.minZ}..{def.hani.maxZ}), nearest {if tonari
			then `{tonari} {math.floor(aida)}`
			else "none"} (need {Iga2ShinKeshiki.HANARE_MIN}), current mark {tostring(painted)}, terrain cells now {cells}`
	)

	if mode == "remove" then
		local stamp = env.now()
		if old then
			old.Parent = hokanOf(env, stamp)
			table.insert(lines, `moved {Iga2ShinKeshiki.FOLDER} to ServerStorage.{Iga2ShinKeshiki.HOKAN}.{stamp}`)
		end
		if painted ~= nil then
			Chikei.kesu(Iga2ShinKeshiki.API, terrain, def, function() end)
			Chikei.kesuShirushi(terrain, def)
			terrain:SetAttribute(Iga2ShinKeshiki.JOTAI, nil)
			table.insert(lines, "cleared the terrain in this range and removed the mark")
		end
		terrain:SetAttribute(Iga2ShinKeshiki.NAKA, nil)
		terrain:SetAttribute(Iga2ShinKeshiki.KAKUSHITA, nil)
		table.insert(
			lines,
			`showed the floor and the castle ground boards again: {ShiroChikei.modosu(kukaku, Iga2ShinShiro.FOLDER)}`
		)
		return table.concat(lines, "\n")
	end

	-- 何も変えずに数える
	local kazu = Chikei.kazoeru(def)
	if kazu.ue >= Chikei.UE then
		return stop(`terrain top {kazu.ue} reaches the clear height {Chikei.UE}`)
	end
	local ki = Hayashi.moriOf(Iga2ShinChikei.moriDefOf())
	local sotoKazu = #ki
	for _, m in Hayashi.moriOf(Iga2ShinChikei.nakaMoriDefOf(ctx)) do
		table.insert(ki, m)
	end
	local shurui: { [string]: number } = {}
	for _, m in ki do
		shurui[m.kind] = (shurui[m.kind] or 0) + 1
	end
	if #ki > Iga2ShinKeshiki.KI_MAX then
		return stop(`trees {#ki} (max {Iga2ShinKeshiki.KI_MAX})`)
	end
	local stamp = env.now()
	local mori, moriParts = Iga2ShinKeshiki.buildMori(env, ki, stamp)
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
		`trees {#ki} (outside {sotoKazu}, inside {#ki - sotoKazu}; {table.concat(kinds, ", ")}), parts {moriParts}`
	)
	table.insert(
		lines,
		`inside: passable boxes {#ctx.kumi.hani.shikaku}, castle ground bands {#ctx.obi}, moat boards {#ctx.mizu}`
	)
	if mode == "check" then
		mori:Destroy()
		table.insert(lines, "checked only (nothing changed)")
		return table.concat(lines, "\n")
	end

	-- 林を置き換える
	if mode == "place" or mode == "buhin" then
		if old then
			old.Parent = hokanOf(env, stamp)
			table.insert(
				lines,
				`moved the old {Iga2ShinKeshiki.FOLDER} to ServerStorage.{Iga2ShinKeshiki.HOKAN}.{stamp}`
			)
		end
		mori.Parent = kukaku
		table.insert(lines, `placed {Iga2ShinKeshiki.FOLDER} (trees {#ki})`)
	else
		mori:Destroy()
	end
	if mode == "buhin" then
		return table.concat(lines, "\n")
	end

	-- 地形を描く（少しずつ。Terrain の Attribute に進み具合を書く）
	terrain:SetAttribute(Iga2ShinKeshiki.JOTAI, "start")
	env.hajimeru(function()
		local ok, err = pcall(function()
			Chikei.kesu(Iga2ShinKeshiki.API, terrain, def, function(i: number, total: number)
				terrain:SetAttribute(Iga2ShinKeshiki.JOTAI, `clear {i}/{total}`)
				env.yasumu()
			end)
			Chikei.nuru(Iga2ShinKeshiki.API, terrain)
			Chikei.shirusu(terrain, def, Iga2ShinChikei.VERSION)
			local chunks = Chikei.chunkListOf(def.hani)
			local retsu, masu = 0, 0
			for index, chunk in chunks do
				local r, c = Chikei.kaku(Iga2ShinKeshiki.API, terrain, def, chunk[1], chunk[2])
				retsu += r
				masu += c
				if index % 4 == 0 then
					terrain:SetAttribute(Iga2ShinKeshiki.JOTAI, `chikei {index}/{#chunks}`)
					env.yasumu()
				end
			end
			terrain:SetAttribute(Iga2ShinKeshiki.RETSU, retsu)
			terrain:SetAttribute(Iga2ShinKeshiki.CELLS, masu)
			-- 床と城の地面の板を見えなくする（地形を描き終えてから。途中で失敗したら床は見えたまま）
			terrain:SetAttribute(Iga2ShinKeshiki.NAKA, Iga2ShinChikei.VERSION)
			terrain:SetAttribute(Iga2ShinKeshiki.KAKUSHITA, ShiroChikei.kakusu(kukaku, Iga2ShinShiro.FOLDER))
			terrain:SetAttribute(Iga2ShinKeshiki.JOTAI, "done")
		end)
		if not ok then
			terrain:SetAttribute(Iga2ShinKeshiki.JOTAI, `fail: {err}`)
		end
	end)
	table.insert(
		lines,
		`started the terrain (wait until Terrain attribute {Iga2ShinKeshiki.JOTAI} is "done"; mark {Iga2ShinChikei.MARK} = {Iga2ShinChikei.VERSION})`
	)
	return table.concat(lines, "\n")
end

function Iga2ShinKeshiki.studioEnv(): Env
	local RunService = game:GetService("RunService")
	-- Shared は写しを読む（親なしの写し。プレースには入れない）。編集中のプレースの require は、前に読んだモジュールの古い中身を
	-- 覚えていることがある（iga2shin_kukaku.luau と同じ）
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
		return (AssetService :: any):CreateMeshPartAsync((Content :: any).fromUri(Iga2ShinKeshiki.KASA_MESH))
	end)
	if not ok then
		ok, proto = pcall(function()
			return (AssetService :: any):CreateMeshPartAsync(Iga2ShinKeshiki.KASA_MESH)
		end)
	end
	if ok and proto then
		local part = proto :: any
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
		iga2ShinChikei = yomu("Iga2ShinChikei"),
		iga2ShinShiro = yomu("Iga2ShinShiro"),
		shiroChikei = yomu("ShiroChikei"),
		tameshi = TAMESHI,
		haichi = if haichi then haichi.get(Iga2ShinKeshiki.STAGE) else nil,
		mejirushi = yomu("Mejirushi"),
		now = function(): string
			local t = os.date("*t") :: any
			return string.format("%04d%02d%02d-%02d%02d%02d", t.year, t.month, t.day, t.hour, t.min, t.sec)
		end,
		kasa = kasa,
		moto = if hayashiMoto
			then hayashiMoto.motoOf(Iga2ShinKeshiki.API, function(assetId: number): any?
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

return Iga2ShinKeshiki.run(Iga2ShinKeshiki.studioEnv(), MODE)
