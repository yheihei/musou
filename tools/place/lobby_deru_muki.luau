--!strict
-- ロビーの出る位置（Workspace.Lobby.SpawnLocation）の向きを、元の向きから左へ MUKI 度回す道具（#368 の PM判断 2026-12-06 13:45）。
-- ゲームには入らない（Rojo の同期の外）。中身をそのまま流して使う。Lune の検査（lobby_deru_muki.spec.luau）からも読む。
--
-- 出た直後の体とカメラは出る位置の向きを向く。出陣の庭（Workspace.Lobby.Boshu の Niwa1〜3）は出る位置の左（西）にあり、
-- 北向きのままだと柱が画面の外になる（#368 の DEV 2026-12-06 13:12。Niwa3 は左 57°、画面の端は ipad で 45°・iphone_14 で 53°）。
-- 位置・大きさ・ほかの物は変えず、向きだけを回す。柱・札・募集エリア・カメラの処理には触れない
--
-- #422（2026-12-08）で出陣の庭を出る位置の正面へ、高札をその奥へ移したので、回さなくても庭と高札が画面に入る。
-- 置き直しの最初に MODE "modosu" で正面へ戻す（回したままだと lobby_kosatsu_oku.luau と lobby_teien.luau が止まる）。
-- この道具は、前の並びへ戻す時（MODE "place"・MUKI 25）と、また向きを変える時のために残す
--
-- 使い方
-- - 編集中のプレースで Studio の execute_luau（Edit）かコマンドバーで流す。Team Create のプレースでは、そのままクラウドの保存に乗る
-- - MODE "check": 何も変えずに、今の向きと、回した後の向きから見た庭・高札の左右の角度を返す
-- - MODE "place": 初めての時だけ元の CFrame を出る位置の Attribute（MukiMae）へ控え、控えから左へ MUKI 度回す（何度流しても
--   控えからの角度になる）。Attribute の Muki に度を書く
-- - MODE "modosu": 控えの CFrame へ戻し、Attribute を消す
-- - テストプレイ中は止まる。返す文字は ASCII だけ
-- - 保存せずに試すとき: TAMESHI を true にし、テストプレイのサーバーで流す（止めれば戻る。次に出る体から向きが変わる）
--
-- 2026-12-06 に編集中のプレースで MODE place・MUKI 25 を流した（元は位置 (0, 1.5, 0)・北向き）

-- 流す人が変える値
local MODE: "check" | "place" | "modosu" = "check"
-- 元の向きから左へ回す角度（度。左が正）
local MUKI = 25
-- テストプレイのサーバーで保存せずに試すときだけ true にする（編集中に true のままだと止まる）
local TAMESHI = false

-- Lune の検査から読むときは game が無いので、Roblox の型を @lune/roblox から借りる
local roblox = if game == nil then (require :: any)("@lune/roblox") else nil
local Vector3 = if roblox then roblox.Vector3 else Vector3
local CFrame = if roblox then roblox.CFrame else CFrame

local LobbyDeruMuki = {}

LobbyDeruMuki.PLACE_ID = 115094692564083
LobbyDeruMuki.VERSION = "2026-12-08.1"
-- 元の CFrame を控える Attribute と、回した度を書く Attribute
LobbyDeruMuki.MAE = "MukiMae"
LobbyDeruMuki.MUKI = "Muki"
-- 見え方を出す相手（Workspace.Lobby の下の名前と、その中の部品の名前。部品の名前が "" なら物そのもの）
LobbyDeruMuki.MIRU = {
	{ "Boshu", "Niwa1" },
	{ "Boshu", "Niwa2" },
	{ "Boshu", "Niwa3" },
	{ "Kosatsu", "Ita" },
	{ "Kosatsu2", "Ita" },
	{ "Kosatsu3", "Ita" },
}
-- カメラは体の後ろ。その分さがった所からも見る
LobbyDeruMuki.USHIRO = 12.5

export type Env = {
	placeId: number,
	isRunning: boolean,
	workspace: any,
}

-- 元の CFrame から左へ muki 度回した CFrame（位置は変えない）。左は上から見て反時計回り（北向きなら西へ）
function LobbyDeruMuki.mawasu(moto: any, muki: number): any
	return moto * CFrame.Angles(0, math.rad(muki), 0)
end

-- 水平の向きの角度（度）。北（-Z）が 0、西（-X）が 90
local function hogaku(v: any): number
	return math.deg(math.atan2(-v.X, -v.Z))
end

-- from から to を見た時の、向き look に対する左右の角度（度。左が正、-180〜180）
function LobbyDeruMuki.kakudo(look: any, from: any, to: any): number
	local a = hogaku(Vector3.new(to.X - from.X, 0, to.Z - from.Z)) - hogaku(look)
	while a > 180 do
		a -= 360
	end
	while a <= -180 do
		a += 360
	end
	-- 真正面の -0 を 0 にする（返す文字が "-0 deg" にならない）
	return a + 0
end

local function iti(obj: any): any?
	if obj == nil then
		return nil
	end
	if obj:IsA("BasePart") then
		return obj.CFrame.Position
	end
	if obj:IsA("Model") then
		return obj:GetPivot().Position
	end
	return nil
end

-- 出る位置の CFrame cf から見た、相手ごとの左右の角度の行
function LobbyDeruMuki.mieOf(lobby: any, cf: any): { string }
	local lines = {}
	local me = cf.Position
	local look = cf.LookVector
	local ushiro = me - Vector3.new(look.X, 0, look.Z).Unit * LobbyDeruMuki.USHIRO
	for _, miru in LobbyDeruMuki.MIRU do
		local oya = lobby:FindFirstChild(miru[1])
		local ko = if oya and miru[2] ~= "" then oya:FindFirstChild(miru[2]) else oya
		local p = iti(ko)
		if p then
			table.insert(
				lines,
				string.format(
					"%s.%s: %.0f deg from spawn, %.0f deg from camera",
					miru[1],
					miru[2],
					LobbyDeruMuki.kakudo(look, me, p),
					LobbyDeruMuki.kakudo(look, ushiro, p)
				)
			)
		else
			table.insert(lines, `{miru[1]}.{miru[2]}: not found`)
		end
	end
	return lines
end

function LobbyDeruMuki.run(env: Env, mode: string, muki: number, tameshi: boolean?): string
	local lines = {
		`[LobbyDeruMuki] version {LobbyDeruMuki.VERSION} MODE {mode} MUKI {muki}{if tameshi then " TAMESHI" else ""}`,
	}
	local function stop(why: string): string
		table.insert(lines, `stopped: {why} (nothing changed)`)
		return table.concat(lines, "\n")
	end
	if env.placeId ~= LobbyDeruMuki.PLACE_ID and not tameshi then
		return stop(`place id {env.placeId} is not {LobbyDeruMuki.PLACE_ID}`)
	end
	if env.isRunning and not tameshi then
		return stop("a play test is running (run it in Edit, or set TAMESHI = true to try without saving)")
	end
	if tameshi and not env.isRunning then
		return stop("TAMESHI is true but this is Edit (set TAMESHI = false)")
	end
	if mode ~= "check" and mode ~= "place" and mode ~= "modosu" then
		return stop(`unknown MODE {mode}`)
	end
	if type(muki) ~= "number" or muki ~= muki or math.abs(muki) > 180 then
		return stop("MUKI must be a number in -180..180")
	end
	local lobby = env.workspace:FindFirstChild("Lobby")
	local spawn = lobby and lobby:FindFirstChild("SpawnLocation")
	if spawn == nil or not spawn:IsA("BasePart") then
		return stop("Workspace.Lobby.SpawnLocation not found")
	end
	local mae = spawn:GetAttribute(LobbyDeruMuki.MAE)
	local moto = if typeof(mae) == "CFrame" then mae else spawn.CFrame
	local ima = spawn.CFrame
	table.insert(
		lines,
		string.format(
			"now: pos %.1f,%.1f,%.1f heading %.0f deg (0 = north, + = left), saved original %s",
			ima.X,
			ima.Y,
			ima.Z,
			hogaku(ima.LookVector),
			if typeof(mae) == "CFrame" then string.format("heading %.0f deg", hogaku(mae.LookVector)) else "none"
		)
	)
	local ato = if mode == "modosu" then moto else LobbyDeruMuki.mawasu(moto, muki)
	table.insert(lines, string.format("after %s: heading %.0f deg", mode, hogaku(ato.LookVector)))
	for _, line in LobbyDeruMuki.mieOf(lobby, ato) do
		table.insert(lines, "  " .. line)
	end
	table.insert(lines, "screen edge is about 45 deg (ipad 1179x819) and 53 deg (iphone_14 749x388) from the camera")
	if mode == "check" then
		table.insert(lines, "check: nothing changed")
		return table.concat(lines, "\n")
	end
	if mode == "place" then
		if typeof(mae) ~= "CFrame" then
			spawn:SetAttribute(LobbyDeruMuki.MAE, ima)
		end
		spawn.CFrame = ato
		spawn:SetAttribute(LobbyDeruMuki.MUKI, muki)
		table.insert(lines, string.format("placed: SpawnLocation turned %d deg left from the saved original", muki))
	else
		if typeof(mae) ~= "CFrame" then
			return stop(`no {LobbyDeruMuki.MAE} attribute (never turned)`)
		end
		spawn.CFrame = mae
		spawn:SetAttribute(LobbyDeruMuki.MAE, nil)
		spawn:SetAttribute(LobbyDeruMuki.MUKI, nil)
		table.insert(lines, "restored: SpawnLocation back to the saved original")
	end
	return table.concat(lines, "\n")
end

function LobbyDeruMuki.studioEnv(): Env
	return {
		placeId = game.PlaceId,
		isRunning = game:GetService("RunService"):IsRunning(),
		workspace = workspace,
	}
end

if game == nil then
	-- Lune の検査から読んだとき
	return LobbyDeruMuki
end

return LobbyDeruMuki.run(LobbyDeruMuki.studioEnv(), MODE, MUKI, TAMESHI)
