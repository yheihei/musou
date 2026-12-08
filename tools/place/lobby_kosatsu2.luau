--!strict
-- ロビーの 2 枚目の高札「チャージ攻撃と守り」（#335）を、今の操作の高札（Workspace.Lobby.Kosatsu。#277）の右どなりに立てる道具。
-- ゲームには入らない（Rojo の同期の外）。中身をそのまま流して使う。Lune の検査（lobby_kosatsu2.spec.luau）からも読む。
--
-- 今の高札の作り（#277 の記録。2026-12-04 に execute_luau で置いた。版 2026-12-04.3）
-- - Model「Kosatsu」。板 Ita 32 × 16 × 0.6（中心 x 3・y 10.5・z −16、回転なし）、柱 HashiraHidari・HashiraMigi（太さ 1.4、地面から板の上 1.5 まで）、
--   笠木 Kasagi（板 + 6 × 1 × 3）、屋根 Yane（板 + 4 × 0.6 × 2）、貫 Nuki（板 × 0.8 × 0.9）。どれも固定の Part（Wood）
-- - 絵は板の SurfaceGui「E」（Face = Back = +Z の面。PixelsPerStud 64、LightInfluence 0）に ImageLabel 2 枚（Hidari・Migi。各 1024 × 1024）
-- - 出る位置（SpawnLocation）は板の約 20 スタッド手前（+Z の側）で、板は +Z を向く。読む人から見て右は +X
--
-- この道具が置く物
-- - Model「Kosatsu2」。同じ作りの部品 6 つ（板は 4:1。高さは今の板と同じ、幅はその 4 倍）と、板の SurfaceGui「E」に ImageLabel 4 枚
--   （E1〜E4。左から。assets/kosatsu/out/kosatsu2_1.png〜kosatsu2_4.png を上げた ID）
-- - スクリプトは作らない。今の高札・床・出る位置には触れない
--
-- 置く場所は、今の高札の板（Kosatsu.Ita）の CFrame と Size を読んで決める（今の高札が動いていても、そのとなりになる）
-- - 今の板と同じ面・同じ下の端の高さで、右（板の RightVector の側）へ。柱と柱の間を SUKIMA 空ける
-- - SUKIMA が負（既定）なら、今ある Kosatsu2 の板の場所から間を読み、同じ場所に置き直す（無ければ 4）。#422 で高札 2 枚を
--   出陣の庭の奥へ下げた（lobby_kosatsu_oku.luau。間は庭の光の柱の線から決める）ので、置き直しても場所がずれない
-- - 柱は、今の高札の柱（HashiraHidari）の下の端まで延ばす（#422 で板を持ち上げた）
-- - MUKI（度）を入れると、新しい板の左の端を軸に、右の端を手前（板の向く側）へ折る。0 なら同じ面に並ぶ
-- - TAKASA（スタッド）を入れると板の高さを変える（幅は 4 倍のまま）。0 なら今の板と同じ。絵の字の大きさは高さに比例する
--
-- 使い方
-- - 編集中のプレースで置くとき: E に ID を 4 つ入れ、Studio の execute_luau（Edit）かコマンドバーで流す。Team Create のプレースでは、
--   そのままクラウドの保存に乗る
-- - 保存せずに試すとき: TAMESHI を true にし、テストプレイのサーバーで流す（止めれば戻る）
-- - MODE を "check" にすると、何も変えずに、置く場所・足もとの四隅・出る位置からの見え方（左右の端の角度）を返す
-- - MODE を "place" にすると置く。前に置いた Kosatsu2 があれば ServerStorage.LobbyKosatsu2Hokan.<時刻> へ移してから置く（消さない）
-- - MODE を "remove" にすると、Kosatsu2 を ServerStorage.LobbyKosatsu2Hokan.<時刻> へ移すだけにする（消さない）
-- - 返す文字は ASCII だけ（execute_luau の返り値に日本語を入れると時間切れになることがある）
--
-- 2026-12-05 12:36 に編集中のプレースへ置いた（MODE place・MUKI 0・TAKASA 0・SUKIMA 4。板の中心 x 57.8・y 10.5・z −16）。
-- 絵の ID は左から 78991719721375・139235001359932・81904244215284・126347418067276
--
-- 2026-12-08 の #422 で、置く場所は lobby_kosatsu_oku.luau が決める形にした（この道具は、絵を入れ直して作り直す時に使う）
-- 同じ日の PM判断で、絵 4 枚のこの高札を絵 2 枚ずつの Kosatsu2（E1・E2）と Kosatsu3（E3・E4）に分けた（分けるのも
-- lobby_kosatsu_oku.luau）。分けた後のプレースでは、この道具の place と remove は止まる（Kosatsu3 がある間）。絵 4 枚の 1 枚へ
-- 立て直すなら、先に lobby_kosatsu_oku.luau の MODE "remove" で分ける前へ戻す
--
-- 絵を替えるだけのとき（割り当てや文言を変えて作り直した後）は、道具を流さずに Kosatsu2.Ita.E の E1〜E4 の Image を替える。
-- 英語の絵はプレースに入れず、クライアントが同じ ImageLabel に書く（#394。src/shared/KosatsuE.luau）

-- 流す人が変える値
local MODE: "place" | "check" | "remove" = "check"
-- テストプレイのサーバーで保存せずに試すときだけ true にする（編集中に true のままだと止まる）
local TAMESHI = false
-- 上げた絵の ID（左から 1〜4。"rbxassetid://123" の形）
local E: { string } = { "", "", "", "" }
-- 柱と柱の間（スタッド）。負なら今ある Kosatsu2 の場所のまま（無ければ 4）
local SUKIMA = -1
-- 右の端を手前へ折る角度（度）。0 なら今の高札と同じ面
local MUKI = 0
-- 板の高さ（スタッド）。0 なら今の高札の板と同じ
local TAKASA = 0

-- Lune の検査から読むときは game が無いので、Roblox の型と Instance を @lune/roblox から借りる
local roblox = if game == nil then (require :: any)("@lune/roblox") else nil
local Instance = if roblox then roblox.Instance else Instance
local Vector3 = if roblox then roblox.Vector3 else Vector3
local CFrame = if roblox then roblox.CFrame else CFrame
local Color3 = if roblox then roblox.Color3 else Color3
local UDim2 = if roblox then roblox.UDim2 else UDim2
local Enum = if roblox then roblox.Enum else Enum

local LobbyKosatsu2 = {}

LobbyKosatsu2.PLACE_ID = 115094692564083
LobbyKosatsu2.VERSION = "2026-12-05.1"
LobbyKosatsu2.NAME = "Kosatsu2"
LobbyKosatsu2.MOTO = "Kosatsu"
LobbyKosatsu2.HOKAN = "LobbyKosatsu2Hokan"
-- 絵 2 枚ずつに分けた後の、後半の高札の名前（lobby_kosatsu_oku.luau の FUDA_HYO。これがある間は place と remove を止める）
LobbyKosatsu2.WAKETA = "Kosatsu3"
-- 絵の枚数（1 枚は正方形。板の幅は高さの MAI 倍）と、1 枚の辺の px
LobbyKosatsu2.MAI = 4
LobbyKosatsu2.E_PX = 1024
-- 今の高札（#277）と同じ作りの寸法
LobbyKosatsu2.HASHIRA = 1.4 -- 柱の太さ
LobbyKosatsu2.HASHIRA_UE = 1.5 -- 柱が板の上へ出る長さ
LobbyKosatsu2.HASHIRA_SHITA = 2.5 -- 柱が板の下へ出る長さ（地面まで。今の高札の柱が読めなければこの値）
LobbyKosatsu2.SUKIMA = 4 -- 柱と柱の間（今ある Kosatsu2 が無い時）

local KI = Color3.fromRGB(92, 58, 34)
local KURO = Color3.fromRGB(40, 30, 26)
local YANE = Color3.fromRGB(60, 44, 36)

export type Okikata = {
	sukima: number,
	muki: number,
	takasa: number,
	-- 柱が板の下へ出る長さ（省けば HASHIRA_SHITA）
	shita: number?,
}
export type Buhin = { name: string, size: Vector3, cframe: CFrame, color: Color3 }
export type Haichi = {
	-- 板の CFrame と大きさ
	ita: CFrame,
	itaSize: Vector3,
	-- 部品 6 つ（板を含む）
	buhin: { Buhin },
	-- 足もと（柱の外まで含めた四隅。ワールドの x・z）
	ashimoto: { Vector3 },
}
export type Mie = {
	-- 見る位置から、正面（見る位置 → 今の板の中心）に対する、板の左右の端の水平の角度（度。右が +）
	hidari: number,
	migi: number,
	-- 板の中心を見る線と、板の面の向きの間の角度（度。0 = 真正面、90 = 真横）
	naname: number,
	-- 見る位置から板の中心までの水平の距離
	kyori: number,
}
export type Env = {
	placeId: number,
	isRunning: boolean,
	workspace: Instance,
	serverStorage: Instance,
	-- 控えのフォルダ名に使う時刻（YYYYMMDD-HHMMSS）
	now: () -> string,
}

-- 今の板（CFrame・大きさ）のとなりに置く、新しい高札の部品の表
function LobbyKosatsu2.haichi(motoCFrame: CFrame, motoSize: Vector3, okikata: Okikata): Haichi
	local hashira = LobbyKosatsu2.HASHIRA
	local h = if okikata.takasa > 0 then okikata.takasa else motoSize.Y
	local w = h * LobbyKosatsu2.MAI
	local atsusa = motoSize.Z
	-- 新しい板の左の端（軸）。今の板の右の端 + 今の柱 + 間 + 新しい柱
	local jiku = motoSize.X / 2 + hashira + okikata.sukima + hashira
	-- 下の端を今の板とそろえる
	local dy = (h - motoSize.Y) / 2
	local ita = motoCFrame
		* CFrame.new(jiku, dy, 0)
		* CFrame.Angles(0, -math.rad(okikata.muki), 0)
		* CFrame.new(w / 2, 0, 0)
	local shita = okikata.shita or LobbyKosatsu2.HASHIRA_SHITA
	local hashiraTakasa = h + LobbyKosatsu2.HASHIRA_UE + shita
	local hashiraY = (LobbyKosatsu2.HASHIRA_UE - shita) / 2
	local ue = h / 2 + LobbyKosatsu2.HASHIRA_UE
	local function buhin(name: string, size: Vector3, offset: Vector3, color: Color3): Buhin
		return { name = name, size = size, cframe = ita * CFrame.new(offset), color = color }
	end
	local list = {
		buhin("Ita", Vector3.new(w, h, atsusa), Vector3.new(0, 0, 0), KI),
		buhin(
			"HashiraHidari",
			Vector3.new(hashira, hashiraTakasa, hashira),
			Vector3.new(-(w / 2 + hashira / 2), hashiraY, 0),
			KURO
		),
		buhin(
			"HashiraMigi",
			Vector3.new(hashira, hashiraTakasa, hashira),
			Vector3.new(w / 2 + hashira / 2, hashiraY, 0),
			KURO
		),
		buhin("Kasagi", Vector3.new(w + 6, 1, 3), Vector3.new(0, ue + 0.5, 0), KURO),
		buhin("Yane", Vector3.new(w + 4, 0.6, 2), Vector3.new(0, ue + 1.3, 0), YANE),
		buhin("Nuki", Vector3.new(w, 0.8, 0.9), Vector3.new(0, -h / 2 - 0.4, 0), KURO),
	}
	-- 足もと: 柱の外まで（幅 w + 柱 2 本）、奥行きは柱の太さ
	local hx, hz = w / 2 + hashira, hashira / 2
	local ashimoto = {}
	for _, p in { Vector3.new(-hx, 0, -hz), Vector3.new(hx, 0, -hz), Vector3.new(hx, 0, hz), Vector3.new(-hx, 0, hz) } do
		local q = (ita * CFrame.new(p)).Position
		table.insert(ashimoto, Vector3.new(q.X, 0, q.Z))
	end
	return { ita = ita, itaSize = Vector3.new(w, h, atsusa), buhin = list, ashimoto = ashimoto }
end

-- 今の板（moto）と、今ある 2 枚目の板（ita2。同じ面に並ぶ）の、柱と柱の間
function LobbyKosatsu2.sukimaOf(motoCFrame: CFrame, motoSize: Vector3, ita2CFrame: CFrame, ita2Size: Vector3): number
	local yoko = (ita2CFrame.Position - motoCFrame.Position):Dot(motoCFrame.RightVector)
	return yoko - motoSize.X / 2 - ita2Size.X / 2 - LobbyKosatsu2.HASHIRA * 2
end

-- 見る位置 me から正面 shomen（今の板の中心）を向いたとき、板（ita・size）がどう見えるか
function LobbyKosatsu2.mie(me: Vector3, shomen: Vector3, ita: CFrame, size: Vector3): Mie
	local function suihei(v: Vector3): Vector3
		return Vector3.new(v.X, 0, v.Z)
	end
	local f = suihei(shomen - me).Unit
	local r = f:Cross(Vector3.new(0, 1, 0))
	local function kakudo(p: Vector3): number
		local d = suihei(p - me)
		return math.deg(math.atan2(d:Dot(r), d:Dot(f)))
	end
	local a = kakudo((ita * CFrame.new(-size.X / 2, 0, 0)).Position)
	local b = kakudo((ita * CFrame.new(size.X / 2, 0, 0)).Position)
	local chushin = suihei(me - ita.Position)
	-- 板の絵の面は +Z（Face = Back）
	local men = suihei((ita * CFrame.new(0, 0, 1)).Position - ita.Position).Unit
	local cos = math.clamp(men:Dot(chushin.Unit), -1, 1)
	return {
		hidari = math.min(a, b),
		migi = math.max(a, b),
		naname = math.deg(math.acos(cos)),
		kyori = chushin.Magnitude,
	}
end

local function findPart(parent: Instance?, name: string): BasePart?
	local found = if parent then parent:FindFirstChild(name) else nil
	return if found and found:IsA("BasePart") then found else nil
end

local function tsukuru(haichi: Haichi, e: { string }): Instance
	local model = Instance.new("Model")
	model.Name = LobbyKosatsu2.NAME
	model:SetAttribute("Han", LobbyKosatsu2.VERSION)
	model:SetAttribute("Moto", "assets/kosatsu/kosatsu2.py, tools/place/lobby_kosatsu2.luau (#335)")
	local ita: BasePart? = nil
	for _, b in haichi.buhin do
		local part = Instance.new("Part")
		part.Name = b.name
		part.Size = b.size
		part.CFrame = b.cframe
		part.Anchored = true
		part.Color = b.color
		part.Material = Enum.Material.Wood
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.Parent = model
		if b.name == "Ita" then
			ita = part
		end
	end
	assert(ita, "Ita")
	local gui = Instance.new("SurfaceGui")
	gui.Name = "E"
	gui.Face = Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = LobbyKosatsu2.E_PX / haichi.itaSize.Y
	gui.LightInfluence = 0
	gui.Brightness = 1
	gui.Parent = ita
	for i, id in e do
		local label = Instance.new("ImageLabel")
		label.Name = `E{i}`
		label.Image = id
		label.BackgroundTransparency = 1
		label.BorderSizePixel = 0
		label.Size = UDim2.fromScale(1 / LobbyKosatsu2.MAI, 1)
		label.Position = UDim2.fromScale((i - 1) / LobbyKosatsu2.MAI, 0)
		label.ScaleType = Enum.ScaleType.Stretch
		label.Parent = gui
	end
	(model :: any).PrimaryPart = ita
	return model
end

function LobbyKosatsu2.run(env: Env, mode: string, tameshi: boolean, e: { string }, okikata: Okikata): string
	local lines = { `[LobbyKosatsu2] version {LobbyKosatsu2.VERSION} MODE {mode}{if tameshi then " TAMESHI" else ""}` }
	local function stop(message: string): string
		table.insert(lines, `STOP: {message}`)
		return table.concat(lines, "\n")
	end
	if mode ~= "place" and mode ~= "check" and mode ~= "remove" then
		return stop(`MODE is {mode} (place / check / remove)`)
	end
	if env.placeId ~= LobbyKosatsu2.PLACE_ID and not tameshi then
		return stop(`place id is {env.placeId} (expected {LobbyKosatsu2.PLACE_ID})`)
	end
	if env.isRunning and not tameshi then
		return stop("playtest is running. run in Edit, or set TAMESHI = true to try without saving")
	end
	if not env.isRunning and tameshi then
		return stop("TAMESHI is true but this is Edit. set TAMESHI = false")
	end
	local lobby = env.workspace:FindFirstChild("Lobby")
	if lobby == nil then
		return stop("Workspace.Lobby not found")
	end
	local mae = lobby:FindFirstChild(LobbyKosatsu2.NAME)
	-- 絵 2 枚ずつに分けた後（#422。lobby_kosatsu_oku.luau）は、絵 4 枚の板を立てない
	if mode ~= "check" and lobby:FindFirstChild(LobbyKosatsu2.WAKETA) then
		return stop(
			`Workspace.Lobby.{LobbyKosatsu2.WAKETA} exists (the board is split in two, #422). run lobby_kosatsu_oku.luau MODE remove first. nothing changed`
		)
	end

	local function hokan(target: Instance): string
		local folder = env.serverStorage:FindFirstChild(LobbyKosatsu2.HOKAN)
		if folder == nil then
			folder = Instance.new("Folder")
			folder.Name = LobbyKosatsu2.HOKAN
			folder.Parent = env.serverStorage
		end
		local stamp = env.now()
		local kai = Instance.new("Folder")
		kai.Name = stamp
		kai.Parent = folder
		target.Parent = kai
		return stamp
	end

	if mode == "remove" then
		if mae == nil then
			table.insert(lines, `no {LobbyKosatsu2.NAME}. nothing changed`)
		else
			table.insert(lines, `moved {LobbyKosatsu2.NAME} to ServerStorage.{LobbyKosatsu2.HOKAN}.{hokan(mae)}`)
		end
		return table.concat(lines, "\n")
	end

	local moto = lobby:FindFirstChild(LobbyKosatsu2.MOTO)
	local motoIta = findPart(moto, "Ita")
	if motoIta == nil then
		return stop("Workspace.Lobby.Kosatsu.Ita not found (the board of #277)")
	end
	if okikata.muki < 0 or okikata.muki > 90 or okikata.takasa < 0 then
		return stop("0 <= MUKI <= 90, TAKASA >= 0")
	end
	-- 間が負なら今ある 2 枚目の場所から読む。柱は今の高札の柱の下の端まで
	local maeIta = findPart(mae, "Ita")
	local sukima = okikata.sukima
	if sukima < 0 then
		sukima = if maeIta
			then LobbyKosatsu2.sukimaOf(motoIta.CFrame, motoIta.Size, maeIta.CFrame, maeIta.Size)
			else LobbyKosatsu2.SUKIMA
		if sukima < 0 then
			return stop(`{LobbyKosatsu2.NAME} now overlaps Kosatsu (sukima {sukima}). set SUKIMA >= 0`)
		end
	end
	local motoHashira = findPart(moto, "HashiraHidari")
	local shita = okikata.shita
	if shita == nil and motoHashira then
		shita = (motoIta.CFrame.Position.Y - motoIta.Size.Y / 2)
			- (motoHashira.CFrame.Position.Y - motoHashira.Size.Y / 2)
	end
	okikata = { sukima = sukima, muki = okikata.muki, takasa = okikata.takasa, shita = shita }
	table.insert(
		lines,
		string.format("sukima %.2f, posts %.2f below the board", sukima, shita or LobbyKosatsu2.HASHIRA_SHITA)
	)
	local haichi = LobbyKosatsu2.haichi(motoIta.CFrame, motoIta.Size, okikata)
	local p, s = haichi.ita.Position, haichi.itaSize
	local mp, ms = motoIta.CFrame.Position, motoIta.Size
	table.insert(
		lines,
		string.format("Kosatsu.Ita: pos (%.1f, %.1f, %.1f) size %.1f x %.1f", mp.X, mp.Y, mp.Z, ms.X, ms.Y)
	)
	table.insert(
		lines,
		string.format(
			"Kosatsu2.Ita: pos (%.1f, %.1f, %.1f) size %.1f x %.1f, muki %d deg, %.0f px/stud",
			p.X,
			p.Y,
			p.Z,
			s.X,
			s.Y,
			okikata.muki,
			LobbyKosatsu2.E_PX / s.Y
		)
	)
	local sumi = {}
	for _, q in haichi.ashimoto do
		table.insert(sumi, string.format("(%.1f, %.1f)", q.X, q.Z))
	end
	table.insert(lines, `ashimoto x,z: {table.concat(sumi, " ")}`)

	-- 出る位置からの見え方。カメラは体の後ろなので、その分さがった位置も出す
	local spawn = findPart(lobby, "SpawnLocation")
	if spawn then
		local me = spawn.CFrame.Position
		local ushiro = Vector3.new(me.X - mp.X, 0, me.Z - mp.Z).Unit * 12.5
		for _, miru in { { "spawn", me }, { "camera (12.5 behind)", me + ushiro } } do
			local a = LobbyKosatsu2.mie(miru[2] :: Vector3, mp, motoIta.CFrame, ms)
			local b = LobbyKosatsu2.mie(miru[2] :: Vector3, mp, haichi.ita, s)
			table.insert(
				lines,
				string.format(
					"from %s: Kosatsu %.0f..%.0f deg, Kosatsu2 %.0f..%.0f deg (naname %.0f deg, kyori %.0f)",
					miru[1] :: string,
					a.hidari,
					a.migi,
					b.hidari,
					b.migi,
					b.naname,
					b.kyori
				)
			)
		end
		table.insert(lines, "screen edge is about +-51 deg (FOV 70, 16:9) or +-56 deg (19.5:9) when looking at Kosatsu")
	else
		table.insert(lines, "Workspace.Lobby.SpawnLocation not found (no view angles)")
	end
	if mae then
		table.insert(
			lines,
			`{LobbyKosatsu2.NAME} already exists (Han {tostring(mae:GetAttribute("Han"))}). place moves it to ServerStorage`
		)
	end

	if mode == "check" then
		table.insert(lines, "check: nothing changed")
		return table.concat(lines, "\n")
	end

	if #e ~= LobbyKosatsu2.MAI then
		return stop(`E needs {LobbyKosatsu2.MAI} ids`)
	end
	for i, id in e do
		if string.match(id, "^rbxassetid://%d+$") == nil then
			return stop(`E[{i}] is "{id}" (rbxassetid://<number>)`)
		end
	end
	local model = tsukuru(haichi, e)
	if mae then
		table.insert(lines, `moved old {LobbyKosatsu2.NAME} to ServerStorage.{LobbyKosatsu2.HOKAN}.{hokan(mae)}`)
	end
	model.Parent = lobby
	local kazu = 0
	for _ in model:GetDescendants() do
		kazu += 1
	end
	table.insert(lines, `placed Workspace.Lobby.{LobbyKosatsu2.NAME} ({kazu} descendants)`)
	return table.concat(lines, "\n")
end

function LobbyKosatsu2.studioEnv(): Env
	return {
		placeId = game.PlaceId,
		isRunning = game:GetService("RunService"):IsRunning(),
		workspace = workspace,
		serverStorage = game:GetService("ServerStorage"),
		now = function(): string
			local t = os.date("*t") :: any
			return string.format("%04d%02d%02d-%02d%02d%02d", t.year, t.month, t.day, t.hour, t.min, t.sec)
		end,
	}
end

if game == nil then
	-- Lune の検査から読んだとき
	return LobbyKosatsu2
end

return LobbyKosatsu2.run(LobbyKosatsu2.studioEnv(), MODE, TAMESHI, E, { sukima = SUKIMA, muki = MUKI, takasa = TAKASA })
