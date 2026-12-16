--!strict
-- 伊賀3「甲賀の城 総攻め」（Iga3）の区画の外の地形（Terrain）と林を、プレースに置く道具（#370）。伊賀1 の景色の道具
-- （iga1_keshiki.luau）と同じ共通の部品（src/shared/Chikei.luau・Hayashi.luau）で描き、伊賀3 の違い（範囲・高さの図・材質・
-- 木の種類の決め方・印の名前）は src/shared/Iga3Chikei.luau から読む。ゲームには入らない（Rojo の同期の外）。中身をそのまま
-- 流して使う。Lune の検査（iga3_keshiki.spec.luau）からも読む。
--
-- 置くもの
-- - 地形: 区画（800 × 1000）の外の、Iga3Chikei.HANI の範囲（区画の中心から x -960〜960・z -1472〜1408）。北に甲賀の山並み、
--   南に伊賀の山、東西に田畑・段々畑・里山。材質の色は伊賀1 と同じ表（Terrain 全体に効く）。Terrain の Attribute に
--   塗った印（Iga3KeshikiChikei = 版）と範囲（Iga3KeshikiChikeiHani = "x0,x1,z0,z1"）を書く
-- - 林: Workspace.Stages.Iga3.Keshiki の下に、杉・松（1 本 1 Model・Atomic、当たり・接触・空間クエリなし）
-- - 遠景: 区画の Enkei（#350）が前の版（くさびの山・段々畑の箱・田畑の板）なら、ServerStorage.Iga3KeshikiHokan.<時刻> へ移し
--   （消さない）、今の版（城下の家だけ。src/shared/Iga3Enkei.luau）を同じ読み込み方で置き直す
--
-- 使い方（編集中のプレース。Team Create では置いた物がそのままクラウドの保存に乗る）
-- - 先に区画（iga3_kukaku.luau）が置いてあること。src/shared の Chikei・Hayashi・Iga3Chikei・Iga3Enkei・Haichi・Mejirushi が
--   Rojo で同期された後に流す（Shared の写しから読む）
-- - MODE "check": 何も変えない。描く範囲・塊とマスの数・木の数・ほかの区画・ロビー・ほかの区画の地形との離れ・遠景を
--   置き直すか・夕暮れの影・見え方の数と、日の向きの見込みと今の Lighting の GetSunDirection（読むだけ）を返す。日の向きの
--   x・z の符号が見込みと違えば、影の上限が外れているので置かない
-- - 林の木のうち、上の端が夕暮れの影の上限より高い木（西と南の壁の近く）は CastShadow を切る
-- - MODE "place": 確かめが通ったときだけ置く。林と遠景はすぐ置き換え、地形は少しずつ描く。Terrain の Attribute の
--   Iga3KeshikiJotai が "done" になれば済み（途中は "chikei i/N"、失敗は "fail: ..."）
-- - MODE "chikei": 地形だけを描き直す。"buhin": 林と遠景だけを置き直す
-- - MODE "naka": 林を置き直し、区画の中と縁のすぐ外の塊（Iga3Chikei.nakaChunkListOf）だけを描く（外の山は消さず、描き直さ
--   ない。区画の外だけを描いた 2026-12-06.1 の地形の上から、中を足すときに使う）
-- - MODE "remove": 林を控えへ移し、この道具の描いた範囲の地形を消して印を外し、控えにある前の遠景を戻す。見えなくした床と
--   城の地面の板も戻す
-- - ほかの区画とロビーの物・ほかの区画の地形（印の範囲）には触れない。返す文字と Attribute の値は ASCII だけ
--
-- 区画の中の地形（2026-12-15。本人「伊賀1の作業と同じく、伊賀2,3 を 伊賀4ぐらいのクオリティのマップに」。伊賀1 の
-- iga1_keshiki.luau と同じ考え方）
-- - 区画の中も Terrain で描く（高さと材質は src/shared/ShiroChikei.luau。歩く面は高さ 0 の平らなまま。城の外の野だけ、
--   通れる範囲と城の部品から離れた所が低い土手になる）。通れる範囲と城の部品の足元は、城の部品の表（Iga3Shiro.luau）から読む
-- - 描き終えたら、床（Floor）と城の地面の板（Shiro の Jimen・Michi）を見えなくする（当たりはそのまま。前の Transparency は
--   Attribute の ShiroChikeiMae に控える）。Terrain の Attribute の Iga3KeshikiNaka に版を書く（区画の道具 iga3_kukaku.luau が、
--   置き直した新しい床と板をもう一度見えなくするのに読む）
-- - 野の林（竹・松・紅葉・杉。Iga3Chikei.nakaMoriDefOf）は、外の林と同じ Keshiki の下に置く。幹は通れる範囲の外
-- - TAMESHI を true にすると、テストプレイのサーバーで保存せずに試せる（止めれば消える。編集中に true のままだと止まる）

-- 流す人が変える値
local MODE: "check" | "place" | "remove" | "chikei" | "buhin" | "naka" = "check"
-- テストプレイのサーバーで保存せずに試すときだけ true にする
local TAMESHI = false

-- Lune の検査から読むときは game が無いので、Roblox の型と Instance を @lune/roblox から借りる
local roblox = if game == nil then (require :: any)("@lune/roblox") else nil
local Instance = if roblox then roblox.Instance else Instance
local Vector3 = if roblox then roblox.Vector3 else Vector3
local CFrame = if roblox then roblox.CFrame else CFrame
local Color3 = if roblox then roblox.Color3 else Color3
local Enum = if roblox then roblox.Enum else Enum
local Region3 = if roblox then roblox.Region3 else Region3

local Iga3Keshiki = {}

Iga3Keshiki.PLACE_ID = 115094692564083
Iga3Keshiki.VERSION = "2026-12-16.1"
Iga3Keshiki.STAGE = "Iga3"
-- 林のフォルダ（区画の道具 iga3_kukaku.luau が置き直しのときに引き継ぐ）と、その印
Iga3Keshiki.FOLDER = "Keshiki"
Iga3Keshiki.MARK = "Iga3Keshiki"
Iga3Keshiki.HOKAN = "Iga3KeshikiHokan"
-- 進み具合と数を書く Terrain の Attribute（区画の置き直しで動かない所）
Iga3Keshiki.JOTAI = "Iga3KeshikiJotai"
Iga3Keshiki.RETSU = "Iga3KeshikiRetsu"
Iga3Keshiki.CELLS = "Iga3KeshikiCells"
-- 区画の中を描いた印（地形の版。区画の道具が読む）と、見えなくした板の数
Iga3Keshiki.NAKA = "Iga3KeshikiNaka"
Iga3Keshiki.KAKUSHITA = "Iga3KeshikiKakushita"
-- 区画の道具の印（iga3_kukaku.luau の MARK）
Iga3Keshiki.KUKAKU_MARK = "Iga3Kukaku"
-- ほかの区画（範囲の目印）・ロビー・ほかの区画の地形との間の下限（ADR 0006）
Iga3Keshiki.HANARE_MIN = 1024
-- 木の数の上限（伊賀1 の林の合計。スマホの重さの基準）
Iga3Keshiki.KI_MAX = 475
-- 林を 1 つのフォルダにまとめる本数
Iga3Keshiki.MORI_HITOMATOMARI = 120
-- 杉の葉の笠のメッシュ（伊賀1 と同じ）
Iga3Keshiki.KASA_MESH = "rbxassetid://1033714"

-- 共通の部品へ渡す Roblox の型
Iga3Keshiki.API = {
	Instance = Instance,
	Vector3 = Vector3,
	CFrame = CFrame,
	Color3 = Color3,
	Enum = Enum,
	Region3 = Region3,
}

-- 流す環境。chikei・hayashi・iga3Chikei・enkei は Shared の同じ名前のモジュール、haichi は Shared.Haichi の Iga3 の構成、
-- mejirushi は Shared.Mejirushi（名前）。terrain は Workspace.Terrain
export type Env = {
	placeId: number,
	isRunning: boolean,
	workspace: any,
	serverStorage: any,
	terrain: any,
	chikei: any,
	hayashi: any,
	iga3Chikei: any,
	enkei: any,
	-- 城の部品の表（Shared.Iga3Shiro）と、区画の中の地形（Shared.ShiroChikei）
	iga3Shiro: any,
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
	-- 今の Lighting の ClockTime・GeographicLatitude・GetSunDirection（読むだけ。日の向きの見込みと照らす）
	taiyo: (() -> (number, number, any))?,
}

-- ほかの区画（範囲の目印）とロビー（部品を包む箱）とほかの区画の地形（印の範囲）の箱。自分の区画と地形の印は除く
function Iga3Keshiki.hakoListOf(env: Env, haniList: { any }): { any }
	local names = env.mejirushi :: { STAGES: string, FOLDER: string, BOUNDS: string, LOBBY: string }
	local list = {}
	local stages = env.workspace:FindFirstChild(names.STAGES)
	for _, child in if stages then stages:GetChildren() else {} do
		local folder = child:FindFirstChild(names.FOLDER)
		local bounds = if folder then folder:FindFirstChild(names.BOUNDS) else nil
		if child.Name ~= Iga3Keshiki.STAGE and bounds and bounds:IsA("BasePart") then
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
		if hako.name ~= env.iga3Chikei.MARK then
			table.insert(list, hako)
		end
	end
	return list
end

-- 林を親なしで組む（Mori1・Mori2… のフォルダに、1 本 1 Model）。部品の数と、影を落とさない木の数も返す。上の端が夕暮れの
-- 影の上限（Iga3Chikei.kageNoUe）より高い木（西と南の壁の近く）は、低い日で戦場へ長い影を落とさないよう CastShadow を切る
function Iga3Keshiki.buildMori(env: Env, ki: { any }, stamp: string): (any, number, number)
	local folder = Instance.new("Folder")
	folder.Name = Iga3Keshiki.FOLDER
	folder:SetAttribute(Iga3Keshiki.MARK, Iga3Keshiki.VERSION)
	folder:SetAttribute("Kai", stamp)
	local center = env.iga3Chikei.CENTER
	local counts: { [string]: number } = {}
	local parts, kagenashi = 0, 0
	for index, m in ki do
		local groupName = `Mori{math.floor((index - 1) / Iga3Keshiki.MORI_HITOMATOMARI) + 1}`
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
			Iga3Keshiki.API,
			model,
			m,
			Vector3.new(center.x + m.x, m.y, center.z + m.z),
			env.kasa,
			env.moto
		)
		local kage = not env.iga3Chikei.kiNoKage(m)
		if not kage then
			kagenashi += 1
		end
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") then
				parts += 1
				d.CastShadow = kage
			end
		end
		model.Parent = group
	end
	folder:SetAttribute("Kazu", parts)
	folder:SetAttribute("KageNashi", kagenashi)
	return folder, parts, kagenashi
end

local function hokanOf(env: Env, stamp: string): any
	local hokan = env.serverStorage:FindFirstChild(Iga3Keshiki.HOKAN)
	if not hokan then
		hokan = Instance.new("Folder")
		hokan.Name = Iga3Keshiki.HOKAN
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
	return string.format("%.1f", value)
end

function Iga3Keshiki.run(env: Env, mode: string): string
	local lines = { `[Iga3Keshiki] version {Iga3Keshiki.VERSION} MODE {mode}` }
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
		and mode ~= "naka"
	then
		return stop(`MODE is {mode} (check, place, remove, chikei, buhin or naka)`)
	end
	if env.placeId ~= Iga3Keshiki.PLACE_ID then
		return stop(`place id is {env.placeId} (expected {Iga3Keshiki.PLACE_ID})`)
	end
	if env.isRunning and not env.tameshi then
		return stop("a playtest is running. run this in Edit (or set TAMESHI to try without saving)")
	end
	if env.tameshi and not env.isRunning then
		return stop("TAMESHI is true in Edit. set it to false (TAMESHI is for a playtest server)")
	end
	local Chikei, Hayashi, Iga3Chikei, Enkei = env.chikei, env.hayashi, env.iga3Chikei, env.enkei
	local Iga3Shiro, ShiroChikei = env.iga3Shiro, env.shiroChikei
	local names = env.mejirushi
	if not (Chikei and Hayashi and Iga3Chikei and Enkei and Iga3Shiro and ShiroChikei and names) then
		return stop(
			"Shared.Chikei / Hayashi / Iga3Chikei / Iga3Enkei / Iga3Shiro / ShiroChikei / Mejirushi are not readable (sync src with Rojo first)"
		)
	end
	local mejirushi = env.haichi and env.haichi.shikenMejirushi
	local chushin = mejirushi and mejirushi.kariKukaku
	if
		not chushin
		or chushin.x ~= Iga3Chikei.CENTER.x
		or chushin.z ~= Iga3Chikei.CENTER.z
		or mejirushi.kukakuSizeX ~= Iga3Chikei.KUKAKU.sizeX
		or mejirushi.kukakuSizeZ ~= Iga3Chikei.KUKAKU.sizeZ
	then
		return stop("Haichi Iga3 kukaku (center and size) does not match Iga3Chikei")
	end
	local stages = env.workspace:FindFirstChild(names.STAGES)
	local kukaku = if stages then stages:FindFirstChild(Iga3Keshiki.STAGE) else nil
	if not kukaku or kukaku:GetAttribute(Iga3Keshiki.KUKAKU_MARK) == nil then
		return stop(`Workspace.{names.STAGES}.{Iga3Keshiki.STAGE} placed by iga3_kukaku is missing (place it first)`)
	end
	local old = kukaku:FindFirstChild(Iga3Keshiki.FOLDER)
	if old and old:GetAttribute(Iga3Keshiki.MARK) == nil then
		return stop(`{Iga3Keshiki.FOLDER} has no mark of this tool (not overwriting hand-made things)`)
	end
	local oldEnkei = kukaku:FindFirstChild(Enkei.MODEL)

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
	local painted = terrain:GetAttribute(Iga3Chikei.MARK)
	-- 区画の中の地形を決める元（通れる範囲と城の部品の足元）
	local kosei = Iga3Shiro.koseiOf(env.haichi)
	if not kosei then
		return stop("Iga3Shiro.koseiOf returned nil (Haichi Iga3 has no shikenMejirushi)")
	end
	local ctx = Iga3Chikei.ctxOf(kosei, Iga3Shiro.buhinOf(kosei))
	local def = Iga3Chikei.defOf(ctx)
	local jibun = Chikei.haniOf(def)
	local tonari, aida = Chikei.tonariOf(jibun, Iga3Keshiki.hakoListOf(env, haniList))
	if tonari and aida < Iga3Keshiki.HANARE_MIN then
		return stop(`terrain range is {math.floor(aida)} from {tonari} (need {Iga3Keshiki.HANARE_MIN} or more)`)
	end
	table.insert(
		lines,
		`terrain range x {jibun.x0}..{jibun.x1} z {jibun.z0}..{jibun.z1} (local x {def.hani.minX}..{def.hani.maxX} z {def.hani.minZ}..{def.hani.maxZ}), nearest {if tonari
			then `{tonari} {math.floor(aida)}`
			else "none"} (need {Iga3Keshiki.HANARE_MIN}), current mark {tostring(painted)}, terrain cells now {cells}`
	)

	if mode == "remove" then
		local stamp = env.now()
		if old then
			old.Parent = hokanOf(env, stamp)
			table.insert(lines, `moved {Iga3Keshiki.FOLDER} to ServerStorage.{Iga3Keshiki.HOKAN}.{stamp}`)
		end
		if painted ~= nil then
			Chikei.kesu(Iga3Keshiki.API, terrain, def, function() end)
			Chikei.kesuShirushi(terrain, def)
			terrain:SetAttribute(Iga3Keshiki.JOTAI, nil)
			table.insert(lines, "cleared the terrain in this range and removed the mark")
		end
		terrain:SetAttribute(Iga3Keshiki.NAKA, nil)
		terrain:SetAttribute(Iga3Keshiki.KAKUSHITA, nil)
		table.insert(
			lines,
			`showed the floor and the castle ground boards again: {ShiroChikei.modosu(kukaku, Iga3Shiro.FOLDER)}`
		)
		-- 控えにある前の遠景（いちばん新しい控え）を戻す
		local hokan = env.serverStorage:FindFirstChild(Iga3Keshiki.HOKAN)
		local maeNoEnkei: any = nil
		local maeNoKai = ""
		for _, kai in if hokan then hokan:GetChildren() else {} do
			local e = kai:FindFirstChild(Enkei.MODEL)
			if e and kai.Name > maeNoKai then
				maeNoEnkei, maeNoKai = e, kai.Name
			end
		end
		if maeNoEnkei and oldEnkei and oldEnkei:GetAttribute(Enkei.MARK) == Enkei.VERSION then
			oldEnkei.Parent = hokanOf(env, stamp)
			maeNoEnkei.Parent = kukaku
			table.insert(
				lines,
				`restored Enkei from ServerStorage.{Iga3Keshiki.HOKAN}.{maeNoKai} (the current one moved to {stamp})`
			)
		end
		return table.concat(lines, "\n")
	end

	-- 何も変えずに数える
	local kazu = Chikei.kazoeru(def)
	if kazu.ue >= Chikei.UE then
		return stop(`terrain top {kazu.ue} reaches the clear height {Chikei.UE}`)
	end
	local ki = Hayashi.moriOf(Iga3Chikei.moriDefOf())
	local sotoKazu = #ki
	-- 区画の中の野の林（外の林の並びは変えず、後ろへ足す）
	for _, m in Hayashi.moriOf(Iga3Chikei.nakaMoriDefOf(ctx)) do
		table.insert(ki, m)
	end
	local shurui: { [string]: number } = {}
	for _, m in ki do
		shurui[m.kind] = (shurui[m.kind] or 0) + 1
	end
	if #ki > Iga3Keshiki.KI_MAX then
		return stop(`trees {#ki} (max {Iga3Keshiki.KI_MAX})`)
	end
	local stamp = env.now()
	local mori, moriParts, kagenashi = Iga3Keshiki.buildMori(env, ki, stamp)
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
		`trees {#ki} (outside {sotoKazu}, inside {#ki - sotoKazu}; {table.concat(kinds, ", ")}), parts {moriParts}, trees without shadow (top above the shadow cap) {kagenashi}`
	)
	local nakaChunks = Iga3Chikei.nakaChunkListOf()
	table.insert(
		lines,
		`inside: passable boxes {#ctx.kumi.hani.shikaku}, castle ground bands {#ctx.obi}, moat boards {#ctx.mizu}, chunks for MODE naka {#nakaChunks}`
	)
	local kaeru = oldEnkei == nil or oldEnkei:GetAttribute(Enkei.MARK) ~= Enkei.VERSION
	local oldParts = 0
	for _, d in if oldEnkei then oldEnkei:GetDescendants() else {} do
		if d:IsA("BasePart") then
			oldParts += 1
		end
	end
	local streaming = if oldEnkei then oldEnkei:GetAttribute("Streaming") else nil
	if type(streaming) ~= "string" then
		streaming = "Persistent"
	end
	table.insert(
		lines,
		if kaeru
			then `Enkei: replace version {tostring(if oldEnkei then oldEnkei:GetAttribute(Enkei.MARK) else nil)} (parts {oldParts}) with {Enkei.VERSION} (parts {#Enkei.buhinOf()}, streaming {streaming})`
			else `Enkei: already version {Enkei.VERSION} (parts {oldParts}), keep`
	)
	-- 夕暮れの影（地形の影だけに入る戦場の点）と見え方（地形のいちばん高く見える仰角）
	local kage = {}
	for _, item in Iga3Chikei.kageKazoeru(40) do
		table.insert(
			kage,
			`{item.dan} {string.format("%.2f", item.clock)}h sun {fmt(item.kaku)}deg wall {item.kabe} terrain {item.chikei} terrainOnly {item.dake} /{item.ten}`
		)
	end
	table.insert(lines, `shadow (sun direction is a model): {table.concat(kage, "; ")}`)
	local miru = {}
	for _, item in Iga3Chikei.MIRU do
		local a1, d1 = Chikei.miage(def, item.x, Iga3Chikei.MIRU_TAKASA, item.z, item.yaw, 35, 1024, 8)
		local a2, d2 = Chikei.miage(def, item.x, Iga3Chikei.MIRU_TAKASA, item.z, item.yaw, 35, 3200, 8)
		table.insert(
			miru,
			`{item.name} within1024 {if a1 then `{fmt(a1)}deg@{math.floor(d1)}` else "-"} all {if a2
				then `{fmt(a2)}deg@{math.floor(d2)}`
				else "-"}`
		)
	end
	table.insert(lines, `view (max terrain elevation, ignores the castle): {table.concat(miru, "; ")}`)
	-- 日の向きの見込みを、今の Lighting（読むだけ）の GetSunDirection と照らす。x・z の向き（符号）が違えば影の上限が
	-- 外れているので、置かない
	local ex, ey, ez = Chikei.hiNoMuki(16.537, Iga3Chikei.IDO)
	table.insert(
		lines,
		`sun model at Ninomaru 16.537h lat {Iga3Chikei.IDO}: ({string.format("%.3f, %.3f, %.3f", ex, ey, ez)})`
	)
	if env.taiyo then
		local clock, lat, dir = env.taiyo()
		local mx, my, mz = Chikei.hiNoMuki(clock, lat)
		table.insert(
			lines,
			`sun now: Lighting ClockTime {string.format("%.3f", clock)} lat {string.format("%.2f", lat)} GetSunDirection ({string.format(
				"%.3f, %.3f, %.3f",
				dir.X,
				dir.Y,
				dir.Z
			)}) model ({string.format("%.3f, %.3f, %.3f", mx, my, mz)})`
		)
	end
	if mode == "check" then
		mori:Destroy()
		table.insert(lines, "checked only (nothing changed)")
		return table.concat(lines, "\n")
	end

	-- 林と遠景を置き換える
	if mode == "place" or mode == "buhin" or mode == "naka" then
		if old then
			old.Parent = hokanOf(env, stamp)
			table.insert(lines, `moved the old {Iga3Keshiki.FOLDER} to ServerStorage.{Iga3Keshiki.HOKAN}.{stamp}`)
		end
		mori.Parent = kukaku
		table.insert(lines, `placed {Iga3Keshiki.FOLDER} (trees {#ki})`)
		if kaeru then
			if oldEnkei then
				oldEnkei.Parent = hokanOf(env, stamp)
				table.insert(lines, `moved the old Enkei to ServerStorage.{Iga3Keshiki.HOKAN}.{stamp}`)
			end
			local enkei = Enkei.kumu(Iga3Keshiki.API, Iga3Chikei.CENTER, streaming)
			enkei.Parent = kukaku
			table.insert(lines, `placed Enkei {Enkei.VERSION}`)
		end
	else
		mori:Destroy()
	end
	if mode == "buhin" then
		return table.concat(lines, "\n")
	end

	-- 地形を描く（少しずつ。Terrain の Attribute に進み具合を書く）。MODE naka は、消さずに区画の中の塊だけを描く
	local nakaDake = mode == "naka"
	if nakaDake and painted == nil then
		return stop("MODE naka needs the outside terrain already drawn (use place or chikei first)")
	end
	terrain:SetAttribute(Iga3Keshiki.JOTAI, "start")
	env.hajimeru(function()
		local ok, err = pcall(function()
			if not nakaDake then
				Chikei.kesu(Iga3Keshiki.API, terrain, def, function(i: number, total: number)
					terrain:SetAttribute(Iga3Keshiki.JOTAI, `clear {i}/{total}`)
					env.yasumu()
				end)
			end
			Chikei.nuru(Iga3Keshiki.API, terrain)
			Chikei.shirusu(terrain, def, Iga3Chikei.VERSION)
			local chunks = if nakaDake then nakaChunks else Chikei.chunkListOf(def.hani)
			local retsu, masu = 0, 0
			for index, chunk in chunks do
				local r, c = Chikei.kaku(Iga3Keshiki.API, terrain, def, chunk[1], chunk[2])
				retsu += r
				masu += c
				if index % 4 == 0 then
					terrain:SetAttribute(Iga3Keshiki.JOTAI, `chikei {index}/{#chunks}`)
					env.yasumu()
				end
			end
			terrain:SetAttribute(Iga3Keshiki.RETSU, retsu)
			terrain:SetAttribute(Iga3Keshiki.CELLS, masu)
			-- 床と城の地面の板を見えなくする（地形を描き終えてから。途中で失敗したら床は見えたまま）
			terrain:SetAttribute(Iga3Keshiki.NAKA, Iga3Chikei.VERSION)
			terrain:SetAttribute(Iga3Keshiki.KAKUSHITA, ShiroChikei.kakusu(kukaku, Iga3Shiro.FOLDER))
			terrain:SetAttribute(Iga3Keshiki.JOTAI, "done")
		end)
		if not ok then
			terrain:SetAttribute(Iga3Keshiki.JOTAI, `fail: {err}`)
		end
	end)
	table.insert(
		lines,
		`started the terrain (wait until Terrain attribute {Iga3Keshiki.JOTAI} is "done"; mark {Iga3Chikei.MARK} = {Iga3Chikei.VERSION})`
	)
	return table.concat(lines, "\n")
end

function Iga3Keshiki.studioEnv(): Env
	local RunService = game:GetService("RunService")
	-- Shared は写しを読む（親なしの写し。プレースには入れない）。編集中のプレースの require は、前に読んだモジュールの古い中身を
	-- 覚えていることがある（iga3_kukaku.luau と同じ）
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
		return (AssetService :: any):CreateMeshPartAsync((Content :: any).fromUri(Iga3Keshiki.KASA_MESH))
	end)
	if not ok then
		ok, proto = pcall(function()
			return (AssetService :: any):CreateMeshPartAsync(Iga3Keshiki.KASA_MESH)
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
		iga3Chikei = yomu("Iga3Chikei"),
		enkei = yomu("Iga3Enkei"),
		iga3Shiro = yomu("Iga3Shiro"),
		shiroChikei = yomu("ShiroChikei"),
		tameshi = TAMESHI,
		haichi = if haichi then haichi.get(Iga3Keshiki.STAGE) else nil,
		mejirushi = yomu("Mejirushi"),
		now = function(): string
			local t = os.date("*t") :: any
			return string.format("%04d%02d%02d-%02d%02d%02d", t.year, t.month, t.day, t.hour, t.min, t.sec)
		end,
		kasa = kasa,
		moto = if hayashiMoto
			then hayashiMoto.motoOf(Iga3Keshiki.API, function(assetId: number): any?
				local yometa, loaded = pcall(function()
					return game:GetService("InsertService"):LoadAsset(assetId)
				end)
				return if yometa then loaded else nil
			end)
			else nil,
		taiyo = function(): (number, number, any)
			local Lighting = game:GetService("Lighting")
			return Lighting.ClockTime, Lighting.GeographicLatitude, Lighting:GetSunDirection()
		end,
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
	return Iga3Keshiki
end

return Iga3Keshiki.run(Iga3Keshiki.studioEnv(), MODE)
