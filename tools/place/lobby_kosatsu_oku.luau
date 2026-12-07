--!strict
-- ロビーの高札 2 枚（Workspace.Lobby.Kosatsu・Kosatsu2。#277・#335）を、出陣の庭（募集エリア）の奥へ下げる道具（#422）。
-- ゲームには入らない（Rojo の同期の外）。中身をそのまま流して使う。Lune の検査（lobby_kosatsu_oku.spec.luau）からも読む。
--
-- 並び（出る位置 SpawnLocation の中心を (0, 0)、前を −Z、右を +X。地面の高さは SpawnLocation の下の面）
-- - 出陣の庭は出る位置の正面に横一列（lobby_teien.luau の BOSHU_AREA。列の z と間隔は下の NIWA と同じ値で、検査が照らす）
-- - 高札はその奥の z = OKU.z に、庭と平行に、絵の面を出る位置（+Z）へ向けて並べる。左が操作（Kosatsu。絵 2 枚）、
--   右がチャージ攻撃と守り（Kosatsu2。絵 4 枚）
-- - 庭の真ん中には金色の光の柱（太さ 4・高さ 40。下ほど濃い）と札「出陣」が立つ（#368）。正面に 3 本並ぶので、奥に並べた
--   幅 32 と 64 の板のどこかには必ず重なる。出た直後のカメラ（CAMERA。体の後ろ・地面からの高さ）から見て:
--   操作の高札は、左の柱と真ん中の柱の間に収める（柱が隠すのは板の左右の枠と余白 YOHAKU まで。絵の継ぎ目は余白が 28 px しか
--   無く、柱を重ねると左の割り当てと右の操作名が隠れる。assets/kosatsu/kosatsu.py の TSUGIME_AKI・SOTO）。
--   2 枚目は、真ん中の継ぎ目（2 枚目と 3 枚目の間）を右の柱の線に合わせる（1・2 枚目は真ん中と右の柱の間に見え、柱が隠すのは
--   継ぎ目の両わき。3・4 枚目は右の柱の外）
-- - 庭の手前に立つと自分の庭の柱は消える（Config の Boshu 節の ChikaKyori）。左と真ん中の庭の手前からは操作の高札に、
--   右の庭の手前からは 2 枚目に、柱が重ならない
-- - 板は地面から OKU.shita 持ち上げる（庭の幟・陣幕・立っている人の頭・札「出陣」ごしに見える高さ）。柱は地面まで延ばす
-- - 庭の奥の縁と板の間（z −27〜OKU.z）は、近くで読む場所
--
-- 動かし方
-- - 今ある Model の部品（Ita・HashiraHidari・HashiraMigi・Kasagi・Yane・Nuki）の CFrame と Size だけを書く。板の SurfaceGui「E」と
--   ImageLabel（絵の ID）には触れない（板の高さを変えた時だけ PixelsPerStud を合わせる）。日本語の絵はプレースの ImageLabel、
--   英語の絵はクライアントが同じ ImageLabel に書く（#394。src/shared/KosatsuE.luau）ので、言語で置き場所は変わらない
-- - 部品の寸法は lobby_kosatsu2.luau の haichi と同じ式（検査が照らす）。柱だけ地面の 1 下まで延ばす
--
-- 使い方（先に lobby_deru_muki.luau の MODE "modosu" で出る位置を正面へ戻す。次にこの道具、最後に lobby_teien.luau）
-- - MODE "check": 何も変えない。置く場所、柱の線と札が板のどこに重なるか、出た直後と庭の手前からの見え方を返す
-- - MODE "place": 初めての時だけ、今の高札 2 枚・募集エリアの目印（Boshu）・出陣の庭の飾り（Teien の Jin1〜3・Jinmaku・Jindaiko）の
--   写しを ServerStorage.LobbyNiwaHokan.<時刻> へ控えてから（消さない）、高札を動かす。高札の Attribute の OkuHan に版を書く。
--   OKU の値を直して流し直せば、その場所へ動く（控えは増えない）
-- - MODE "modosu": 控え（いちばん古い回）の場所と大きさへ高札を戻し、Attribute を消す。控えは残す
-- - 保存せずに試すとき: TAMESHI を true にし、テストプレイのサーバーで流す（止めれば戻る）
-- - 返す文字と Attribute の値は ASCII だけ（execute_luau の返り値に日本語を入れると時間切れになることがある）

-- 流す人が変える値
local MODE: "check" | "place" | "modosu" = "check"
-- テストプレイのサーバーで保存せずに試すときだけ true にする（編集中に true のままだと止まる）
local TAMESHI = false

-- Lune の検査から読むときは game が無いので、Roblox の型と Instance を @lune/roblox から借りる
local roblox = if game == nil then (require :: any)("@lune/roblox") else nil
local Instance = if roblox then roblox.Instance else Instance
local Vector3 = if roblox then roblox.Vector3 else Vector3
local CFrame = if roblox then roblox.CFrame else CFrame

local LobbyKosatsuOku = {}

-- 高札の場所（流す人が直してよい値。出る位置から）
LobbyKosatsuOku.OKU = {
	z = -42, -- 板の面の z（前が −。庭の奥の縁は NIWA.z − 7、表門の腰の屋根の先は −44。奥ほど柱の間が広がる）
	shita = 7, -- 板の下の端の、地面からの高さ
	takasa = 0, -- 板の高さ。0 なら今のまま（16）。幅は Kosatsu がその 2 倍、Kosatsu2 が 4 倍
	zure = 0, -- Kosatsu を右へずらす量（0 なら、左の柱と真ん中の柱の間の真ん中）
	zure2 = 0, -- Kosatsu2 を右へずらす量（0 なら、真ん中の継ぎ目が右の柱の線）
}
-- 出陣の庭の列: 中心の z と、となりの庭との中心の間（lobby_teien.luau の BOSHU_AREA と同じ値にする）
LobbyKosatsuOku.NIWA = { z = -20, aida = 22 }
-- 出た直後のカメラ（Roblox 標準。体から 12.5、15 度見下ろす）: 体の後ろへの水平の離れと、地面からの高さ。
-- 縦の画角は 70 度なので、水平から上は 20 度まで写る（docs/shots/368/2026-12-06-deta-pc.jpg と合う）
LobbyKosatsuOku.CAMERA = { ushiro = 12.1, takasa = 8.7, ue = 20 }
-- 庭の手前（庭の手前の縁から TEMAE 手前）に立った時も見る
LobbyKosatsuOku.TEMAE = 1
-- 光の柱の太さと、体がこの距離より近いと柱が消える距離（Config の Boshu 節の Hikari の Futosa・ChikaKyori）。
-- 札（BillboardGui。8 × 3、目印の 7 上。BoshuService）の幅と、地面からの下の端・上の端
LobbyKosatsuOku.HASHIRA_FUTOSA = 4
LobbyKosatsuOku.CHIKA = 10
LobbyKosatsuOku.FUDA = { haba = 8, shita = 5.6, ue = 8.6 }
LobbyKosatsuOku.BOSHU_HEN = 14
-- 絵の左右の端の、中身の無い幅（枠と余白。1024 px の絵で 92 px。assets/kosatsu/kosatsu.py の SOTO）
LobbyKosatsuOku.YOHAKU = 92 / 1024

LobbyKosatsuOku.PLACE_ID = 115094692564083
LobbyKosatsuOku.VERSION = "2026-12-08.1"
LobbyKosatsuOku.HOKAN = "LobbyNiwaHokan"
LobbyKosatsuOku.HAN = "OkuHan"
-- 動かす高札（Model の名前と、絵の枚数。板の幅は高さ × 枚数）
LobbyKosatsuOku.FUDA_HYO = { { name = "Kosatsu", mai = 2 }, { name = "Kosatsu2", mai = 4 } }
-- 控えに写す、出陣の庭の飾り（Workspace.Lobby.Teien の下の名前）
LobbyKosatsuOku.NIWA_KAZARI = { "^Jin%d$", "^Jinmaku$", "^Jindaiko$" }
LobbyKosatsuOku.E_PX = 1024
-- 高札の作りの寸法（lobby_kosatsu2.luau と同じ）
LobbyKosatsuOku.HASHIRA = 1.4
LobbyKosatsuOku.HASHIRA_UE = 1.5
-- 柱が地面の下へ入る長さ
LobbyKosatsuOku.UMARU = 1

export type Oku = { z: number, shita: number, takasa: number, zure: number, zure2: number }
export type Niwa = { z: number, aida: number }
export type Buhin = { name: string, size: any, cframe: any }
export type Env = {
	placeId: number,
	isRunning: boolean,
	workspace: any,
	serverStorage: any,
	-- 控えのフォルダ名に使う時刻（YYYYMMDD-HHMMSS）
	now: () -> string,
}

-- 出た直後のカメラから左右の庭の柱を見た線が、板の面（z）を通る x（右の柱。左は符号が逆、真ん中は 0）
function LobbyKosatsuOku.sen(oku: Oku, niwa: Niwa): number
	local ushiro = LobbyKosatsuOku.CAMERA.ushiro
	return niwa.aida * (ushiro - oku.z) / (ushiro - niwa.z)
end

-- 板の中心の x（出る位置から）。Kosatsu は左の柱の線と真ん中の柱の線の真ん中、Kosatsu2 は真ん中の継ぎ目が右の柱の線
function LobbyKosatsuOku.xOf(oku: Oku, niwa: Niwa): (number, number)
	local sen = LobbyKosatsuOku.sen(oku, niwa)
	return -sen / 2 + oku.zure, sen + oku.zure2
end

-- 板（CFrame・高さ h・絵の枚数 mai）の高札の部品の表。柱は shitaY（ワールドの高さ）まで延ばす
function LobbyKosatsuOku.buhinOf(ita: any, h: number, mai: number, atsusa: number, shitaY: number): { Buhin }
	local hashira = LobbyKosatsuOku.HASHIRA
	local w = h * mai
	local ue = h / 2 + LobbyKosatsuOku.HASHIRA_UE
	local shita = ita.Position.Y - h / 2 - shitaY
	local hashiraTakasa = h + LobbyKosatsuOku.HASHIRA_UE + shita
	local hashiraY = (LobbyKosatsuOku.HASHIRA_UE - shita) / 2
	local function buhin(name: string, size: any, offset: any): Buhin
		return { name = name, size = size, cframe = ita * CFrame.new(offset) }
	end
	return {
		buhin("Ita", Vector3.new(w, h, atsusa), Vector3.new(0, 0, 0)),
		buhin(
			"HashiraHidari",
			Vector3.new(hashira, hashiraTakasa, hashira),
			Vector3.new(-(w / 2 + hashira / 2), hashiraY, 0)
		),
		buhin(
			"HashiraMigi",
			Vector3.new(hashira, hashiraTakasa, hashira),
			Vector3.new(w / 2 + hashira / 2, hashiraY, 0)
		),
		buhin("Kasagi", Vector3.new(w + 6, 1, 3), Vector3.new(0, ue + 0.5, 0)),
		buhin("Yane", Vector3.new(w + 4, 0.6, 2), Vector3.new(0, ue + 1.3, 0)),
		buhin("Nuki", Vector3.new(w, 0.8, 0.9), Vector3.new(0, -h / 2 - 0.4, 0)),
	}
end

-- 出る位置（中心 sp・地面の高さ jimenY）から決めた、高札 2 枚の板の CFrame と高さ。h0 は今の板の高さ
function LobbyKosatsuOku.itaOf(sp: any, jimenY: number, oku: Oku, niwa: Niwa, h0: number): ({ any }, number)
	local h = if oku.takasa > 0 then oku.takasa else h0
	local x1, x2 = LobbyKosatsuOku.xOf(oku, niwa)
	local y = jimenY + oku.shita + h / 2
	return { CFrame.new(sp.X + x1, y, sp.Z + oku.z), CFrame.new(sp.X + x2, y, sp.Z + oku.z) }, h
end

-- カメラ（x・z は出る位置から、高さは地面から。体はその ushiro 前）から見て、庭の柱と札が板の面のどこに重なるか。
-- 返すのは柱ごとの { x = 板の面での中心, han = 柱の半分の幅（体が近くて柱が消えていれば 0）, fudaHan = 札の半分の幅,
-- fudaShita・fudaUe = 札の高さ（地面から） }
function LobbyKosatsuOku.kasanariOf(oku: Oku, niwa: Niwa, mx: number, mz: number): { any }
	local my = LobbyKosatsuOku.CAMERA.takasa
	local fuda = LobbyKosatsuOku.FUDA
	local karadaZ = mz - LobbyKosatsuOku.CAMERA.ushiro
	local out = {}
	for i = -1, 1 do
		local nx = i * niwa.aida
		local bai = (mz - oku.z) / (mz - niwa.z)
		local chikai = math.sqrt((nx - mx) ^ 2 + (niwa.z - karadaZ) ^ 2) < LobbyKosatsuOku.CHIKA
		table.insert(out, {
			x = mx + (nx - mx) * bai,
			han = if chikai then 0 else LobbyKosatsuOku.HASHIRA_FUTOSA / 2 * bai,
			fudaHan = fuda.haba / 2 * bai,
			fudaShita = my + (fuda.shita - my) * bai,
			fudaUe = my + (fuda.ue - my) * bai,
		})
	end
	return out
end

local function partOf(parent: any, name: string): any
	local found = if parent then parent:FindFirstChild(name) else nil
	return if found and found:IsA("BasePart") then found else nil
end

-- 高札の Model の直下の部品に、表の CFrame と Size を書く（表に無い部品が無いことは、呼ぶ前に確かめる）
local function kaku(model: any, list: { Buhin }, h: number)
	local byName: { [string]: Buhin } = {}
	for _, b in list do
		byName[b.name] = b
	end
	for _, child in model:GetChildren() do
		local b = if child:IsA("BasePart") then byName[child.Name] else nil
		if b then
			child.Size = b.size
			child.CFrame = b.cframe
		end
	end
	local gui = model.Ita:FindFirstChild("E")
	if gui and gui:IsA("SurfaceGui") then
		local px = LobbyKosatsuOku.E_PX / h
		if math.abs(gui.PixelsPerStud - px) > 1e-6 then
			gui.PixelsPerStud = px
		end
	end
end

-- 控え（古い順の名前）のうち、高札の写しを持つ回
local function hokanOf(env: Env): { any }
	local folder = env.serverStorage:FindFirstChild(LobbyKosatsuOku.HOKAN)
	local list = {}
	for _, kai in if folder then folder:GetChildren() else {} do
		if kai:FindFirstChild(LobbyKosatsuOku.FUDA_HYO[1].name) then
			table.insert(list, kai)
		end
	end
	table.sort(list, function(a, b)
		return a.Name < b.Name
	end)
	return list
end

function LobbyKosatsuOku.run(env: Env, mode: string, tameshi: boolean, oku: Oku, niwa: Niwa): string
	local lines =
		{ `[LobbyKosatsuOku] version {LobbyKosatsuOku.VERSION} MODE {mode}{if tameshi then " TAMESHI" else ""}` }
	local function stop(message: string): string
		table.insert(lines, `STOP: {message}`)
		return table.concat(lines, "\n")
	end
	if mode ~= "place" and mode ~= "check" and mode ~= "modosu" then
		return stop(`MODE is {mode} (place / check / modosu)`)
	end
	if env.placeId ~= LobbyKosatsuOku.PLACE_ID and not tameshi then
		return stop(`place id is {env.placeId} (expected {LobbyKosatsuOku.PLACE_ID})`)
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
	local fuda: { any } = {}
	for _, f in LobbyKosatsuOku.FUDA_HYO do
		local model = lobby:FindFirstChild(f.name)
		local ita = partOf(model, "Ita")
		if ita == nil or partOf(model, "HashiraHidari") == nil or partOf(model, "HashiraMigi") == nil then
			return stop(`Workspace.Lobby.{f.name} (Ita, HashiraHidari, HashiraMigi) not found`)
		end
		-- この道具は回していない板（絵の面が +Z）として置く。回した板は書き換えない
		if ita.CFrame.LookVector.Z > -0.999 or ita.CFrame.UpVector.Y < 0.999 then
			return stop(`{f.name}.Ita is rotated (this tool places boards with the picture facing +Z). nothing changed`)
		end
		if math.abs(ita.Size.X - ita.Size.Y * f.mai) > 0.01 then
			return stop(`{f.name}.Ita is {ita.Size.X} x {ita.Size.Y} (expected width = height x {f.mai})`)
		end
		table.insert(fuda, { name = f.name, mai = f.mai, model = model, ita = ita })
	end

	if mode == "modosu" then
		local moto = hokanOf(env)[1]
		if moto == nil then
			return stop(`no copy of the boards in ServerStorage.{LobbyKosatsuOku.HOKAN}. nothing changed`)
		end
		for _, f in fuda do
			local utsushi = moto:FindFirstChild(f.name)
			for _, child in f.model:GetChildren() do
				local mae = if child:IsA("BasePart") then partOf(utsushi, child.Name) else nil
				if mae then
					child.Size = mae.Size
					child.CFrame = mae.CFrame
				end
			end
			local gui = f.ita:FindFirstChild("E")
			local maeIta = partOf(utsushi, "Ita")
			local maeGui = if maeIta then maeIta:FindFirstChild("E") else nil
			if gui and maeGui then
				gui.PixelsPerStud = maeGui.PixelsPerStud
			end
			f.model:SetAttribute(LobbyKosatsuOku.HAN, nil)
			local p = f.ita.CFrame.Position
			table.insert(
				lines,
				string.format(
					"restored %s from ServerStorage.%s.%s: Ita (%.1f, %.1f, %.1f)",
					f.name,
					LobbyKosatsuOku.HOKAN,
					moto.Name,
					p.X,
					p.Y,
					p.Z
				)
			)
		end
		return table.concat(lines, "\n")
	end

	local spawn = partOf(lobby, "SpawnLocation")
	if spawn == nil then
		return stop("Workspace.Lobby.SpawnLocation not found")
	end
	if spawn.CFrame.LookVector.Z > -0.99 then
		return stop("SpawnLocation does not face -Z. run lobby_deru_muki.luau MODE modosu first")
	end
	if oku.takasa < 0 or oku.shita < 0 or oku.z >= niwa.z - LobbyKosatsuOku.BOSHU_HEN / 2 then
		return stop("OKU: takasa >= 0, shita >= 0, z behind the far edge of the areas (NIWA.z - 7)")
	end
	local sp = spawn.CFrame.Position
	local jimenY = sp.Y - spawn.Size.Y / 2
	local h0 = fuda[1].ita.Size.Y
	local ita, h = LobbyKosatsuOku.itaOf(sp, jimenY, oku, niwa, h0)
	local sen = LobbyKosatsuOku.sen(oku, niwa)
	table.insert(lines, string.format("spawn (%.1f, %.1f, %.1f) ground y %.2f", sp.X, sp.Y, sp.Z, jimenY))
	table.insert(
		lines,
		string.format(
			"areas: row z %.1f, spacing %.1f. board plane z %.1f, pillar lines from the spawn camera x %.2f / 0 / %.2f",
			niwa.z,
			niwa.aida,
			oku.z,
			-sen,
			sen
		)
	)
	-- 板の左右の端（出る位置からの x）
	local hashi: { { number } } = {}
	for i, f in fuda do
		local mae = f.ita.CFrame.Position
		local x = ita[i].Position.X - sp.X
		hashi[i] = { x - h * f.mai / 2, x + h * f.mai / 2 }
		table.insert(
			lines,
			string.format(
				"%s.Ita: now (%.1f, %.1f, %.1f) %.1f x %.1f -> (%.2f, %.2f, %.2f) %.1f x %.1f, x %.2f..%.2f from spawn",
				f.name,
				mae.X,
				mae.Y,
				mae.Z,
				f.ita.Size.X,
				f.ita.Size.Y,
				ita[i].Position.X,
				ita[i].Position.Y,
				ita[i].Position.Z,
				h * f.mai,
				h,
				hashi[i][1],
				hashi[i][2]
			)
		)
	end
	-- 操作の高札が左と真ん中の柱の間からはみ出す幅（片側）と、絵の中身までの余り
	local hamidashi = math.max(
		-sen + LobbyKosatsuOku.HASHIRA_FUTOSA / 2 * sen / niwa.aida - hashi[1][1],
		hashi[1][2] + LobbyKosatsuOku.HASHIRA_FUTOSA / 2 * sen / niwa.aida
	)
	table.insert(
		lines,
		string.format(
			"Kosatsu between the left and middle pillars: the pillar edge is %.2f inside the board, %.2f short of the picture (frame and margin %.2f)",
			hamidashi,
			h * LobbyKosatsuOku.YOHAKU - hamidashi,
			h * LobbyKosatsuOku.YOHAKU
		)
	)
	local aki = hashi[2][1] - hashi[1][2]
	table.insert(
		lines,
		string.format("gap between the two boards %.2f (posts %.1f each)", aki, LobbyKosatsuOku.HASHIRA)
	)
	-- 笠木は板より左右に 3 ずつ長い
	if aki < 6 then
		return stop(
			"the two boards (their top beams, 3 longer on each side) overlap. move OKU.z back, or change zure / zure2"
		)
	end

	-- 見え方。出た直後と、庭ごとの手前に立った時
	local cam = LobbyKosatsuOku.CAMERA
	local temae = niwa.z + LobbyKosatsuOku.BOSHU_HEN / 2 + LobbyKosatsuOku.TEMAE
	local miru = { { "spawn", 0, 0 } }
	for i = -1, 1 do
		table.insert(miru, { `front of area {i + 2}`, i * niwa.aida, temae })
	end
	for _, m in miru do
		local mx, mz = m[2] :: number, (m[3] :: number) + cam.ushiro
		local kyori = mz - oku.z
		local ue = math.deg(math.atan2(oku.shita + h - cam.takasa, kyori))
		local kakudo: { string } = {}
		for i, f in fuda do
			local a = math.deg(math.atan2(hashi[i][1] - mx, kyori))
			local b = math.deg(math.atan2(hashi[i][2] - mx, kyori))
			table.insert(kakudo, string.format("%s %.0f..%.0f deg", f.name, a, b))
		end
		table.insert(
			lines,
			string.format(
				"from %s (camera %.1f from the boards): %s, board top %.0f deg up (screen top about %d)",
				m[1] :: string,
				kyori,
				table.concat(kakudo, ", "),
				ue,
				cam.ue
			)
		)
		for n, k in LobbyKosatsuOku.kasanariOf(oku, niwa, mx, mz) do
			for i, f in fuda do
				-- 柱と札が隠す幅（板の左右の枠と余白を除いた、絵の中身だけ）と、札が隠す高さ（板の下の端から）
				local yohaku = h * LobbyKosatsuOku.YOHAKU
				local function kakusu(han: number): number
					local x0, x1 = hashi[i][1] + yohaku, hashi[i][2] - yohaku
					return math.max(0, math.min(k.x + han, x1) - math.max(k.x - han, x0))
				end
				local fudaTakasa = math.max(0, math.min(k.fudaUe, oku.shita + h) - math.max(k.fudaShita, oku.shita))
				if kakusu(k.han) > 0 or (kakusu(k.fudaHan) > 0 and fudaTakasa > 0) then
					table.insert(
						lines,
						string.format(
							"  pillar %d on %s at u %.2f: pillar hides %.1f wide, sign hides %.1f wide x %.1f high from the bottom",
							n,
							f.name,
							(k.x - hashi[i][1]) / (h * f.mai),
							kakusu(k.han),
							kakusu(k.fudaHan),
							fudaTakasa
						)
					)
				end
			end
		end
	end
	table.insert(lines, "screen edge is about 45 deg (ipad), 51 deg (16:9) and 53 deg (iphone_14) from the camera")
	local maeKyori = cam.ushiro + (sp.Z - fuda[1].ita.CFrame.Position.Z)
	table.insert(
		lines,
		string.format(
			"size on screen from the spawn camera: %.2f x the size now (now %.1f high at %.1f, after %.1f at %.1f)",
			(h / (cam.ushiro - oku.z)) / (h0 / maeKyori),
			h0,
			maeKyori,
			h,
			cam.ushiro - oku.z
		)
	)
	local sumi = fuda[1].model:GetAttribute(LobbyKosatsuOku.HAN) ~= nil
	table.insert(
		lines,
		if sumi
			then `already moved (OkuHan {tostring(fuda[1].model:GetAttribute(LobbyKosatsuOku.HAN))}). place moves again without a new copy`
			else `not moved yet. place copies the boards and the old areas to ServerStorage.{LobbyKosatsuOku.HOKAN} first`
	)

	if mode == "check" then
		table.insert(lines, "check: nothing changed")
		return table.concat(lines, "\n")
	end

	-- 表に無い部品が無いことを確かめてから、控えて動かす
	local hyo: { { Buhin } } = {}
	for i, f in fuda do
		hyo[i] = LobbyKosatsuOku.buhinOf(ita[i], h, f.mai, f.ita.Size.Z, jimenY - LobbyKosatsuOku.UMARU)
		local shiranai: { [string]: boolean } = {}
		for _, b in hyo[i] do
			shiranai[b.name] = true
		end
		for _, child in f.model:GetChildren() do
			if child:IsA("BasePart") and not shiranai[child.Name] then
				return stop(`{f.name}.{child.Name} is not a part this tool knows. nothing changed`)
			end
		end
	end
	if not sumi then
		local folder = env.serverStorage:FindFirstChild(LobbyKosatsuOku.HOKAN)
		if folder == nil then
			folder = Instance.new("Folder")
			folder.Name = LobbyKosatsuOku.HOKAN
			folder.Parent = env.serverStorage
		end
		local kai = Instance.new("Folder")
		kai.Name = env.now()
		kai:SetAttribute("Moto", "tools/place/lobby_kosatsu_oku.luau (#422)")
		local kazu = 0
		for _, f in fuda do
			f.model:Clone().Parent = kai
			kazu += 1
		end
		local boshu = lobby:FindFirstChild("Boshu")
		if boshu then
			boshu:Clone().Parent = kai
			kazu += 1
		end
		local teien = lobby:FindFirstChild("Teien")
		for _, child in if teien then teien:GetChildren() else {} do
			for _, kata in LobbyKosatsuOku.NIWA_KAZARI do
				if string.match(child.Name, kata) then
					child:Clone().Parent = kai
					kazu += 1
				end
			end
		end
		kai.Parent = folder
		table.insert(lines, `copied {kazu} objects to ServerStorage.{LobbyKosatsuOku.HOKAN}.{kai.Name}`)
	end
	for i, f in fuda do
		kaku(f.model, hyo[i], h)
		f.model:SetAttribute(LobbyKosatsuOku.HAN, LobbyKosatsuOku.VERSION)
		table.insert(lines, `moved {f.name}`)
	end
	return table.concat(lines, "\n")
end

function LobbyKosatsuOku.studioEnv(): Env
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
	return LobbyKosatsuOku
end

return LobbyKosatsuOku.run(LobbyKosatsuOku.studioEnv(), MODE, TAMESHI, LobbyKosatsuOku.OKU, LobbyKosatsuOku.NIWA)
