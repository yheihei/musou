--!strict
-- プレイヤーの視界。クライアントが Remotes.ReportCameraView で送るカメラの位置・向き・画角を検証して持ち、
-- 下忍を出す処理が「出撃メンバーの誰かに見える位置か」を引く（判定は CameraView、数値は Config.luau の CameraView 節）。
--
-- - 届いた値は CameraView.validate で確かめ、キャラクターから MaxDistance より遠いカメラと、Interval より短い間隔で
--   届いた分は捨てる（不正な値ではエラーを出さず、何もしない）
-- - 最後に届いてから Stale 秒を過ぎたカメラと、まだ届いていない人は、キャラクターの頭の高さから体の向きを見ているとみなす
-- - 倒れた人も、体が残っている間はカメラが戦場を映しているので、同じように扱う
-- - キャラクターがいない人（体が片付いて再出撃を待つ人など）は、何も見ていないとみなす
-- - カメラから FarDistance より遠い位置は、見えないとみなす
-- - 画面が明けて戦場が見えるようになった知らせ（#358。同じ Remote の 6 つ目の値。CameraView.gamenAketaOf）は、
--   gamenAketa でその Player を配るだけ（カメラの値は読まず、捨てた回数にも数えない）。画面が何で隠れていたかも、
--   誰が何に使うかも知らない。クライアントの言い分なので、受ける側が、その人が今それを言える立場かを確かめる

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CameraView = require(ReplicatedStorage.Shared.CameraView)
local Config = require(ReplicatedStorage.Shared.Config)
local Tanmatsu = require(ReplicatedStorage.Shared.Tanmatsu)
local DebugCommand = require(script.Parent.Parent.DebugCommand)

-- 最後に受け付けたカメラと、受け付けた時刻（os.clock）
type Report = {
	view: CameraView.View,
	receivedAt: number,
}

local CameraViewService = {}

local gamenAketaEvent = Instance.new("BindableEvent")
-- クライアントが「画面が明けて戦場が見えるようになった」と知らせたときに、その Player で発火する（#358）
CameraViewService.gamenAketa = gamenAketaEvent.Event

local reports: { [Player]: Report } = {}
-- 不正な値を捨てた回数（確認用）
local rejected: { [Player]: number } = {}
-- クライアントが知らせた端末の種類（Remotes.ReportCameraView の 5 つ目の値。#204）と、窓口の SetTanmatsu の扱い（Touch・Pc。
-- Auto は nil）。下忍の個体の上限の倍率に使う（GeninKotai.capOf）
local tanmatsuHokoku: { [Player]: Tanmatsu.Kind } = {}
local tanmatsuAtsukai: { [Player]: Tanmatsu.Atsukai } = {}

-- キャラクターの体の HumanoidRootPart。倒れていても体が残っていれば返す
local function rootOf(player: Player): BasePart?
	local character = player.Character
	if not character then
		return nil
	end
	return character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function onReport(
	player: Player,
	position: unknown,
	look: unknown,
	fovY: unknown,
	aspect: unknown,
	tanmatsu: unknown,
	gamen: unknown
)
	-- 6 つ目の値は、画面が明けて戦場が見えるようになった知らせ（#358）。カメラの値は添えないので、配ってここで終える
	if CameraView.gamenAketaOf(gamen) then
		gamenAketaEvent:Fire(player)
		return
	end
	-- 5 つ目の値は端末の種類（#204）。種類だけの知らせ（カメラの値が nil。戦闘の外でも届く）は、ここで終える
	local kind = Tanmatsu.parse(tanmatsu)
	if kind then
		tanmatsuHokoku[player] = kind
		if position == nil then
			return
		end
	end
	local view = CameraView.validate(position, look, fovY, aspect)
	local root = rootOf(player)
	if not view or (root and vector.magnitude(view.position - root.Position) > Config.CameraView.MaxDistance) then
		rejected[player] = (rejected[player] or 0) + 1
		return
	end
	local now = os.clock()
	local last = reports[player]
	-- 送る間隔より短い間隔で届いた分は捨てる（少し早く届くことがあるので半分まで許す）
	if last and now - last.receivedAt < Config.CameraView.Interval / 2 then
		return
	end
	reports[player] = { view = view, receivedAt = now }
end

-- プレイヤーの端末の種類（窓口の SetTanmatsu の扱いが先で、無ければクライアントの知らせ、知らせも無ければ PC。#204）
function CameraViewService.tanmatsuOf(player: Player): Tanmatsu.Kind
	return Tanmatsu.kimeru(tanmatsuHokoku[player], tanmatsuAtsukai[player])
end

-- players に 1 人でもタッチの端末（スマホ・タブレット）がいるか（#204。誰もいなければ false）
function CameraViewService.touchAri(players: { Player }): boolean
	local kinds = {}
	for _, player in players do
		table.insert(kinds, CameraViewService.tanmatsuOf(player))
	end
	return Tanmatsu.touchAri(kinds)
end

-- プレイヤーの今の視界と、その出どころ（"Report" は届いたカメラ、"Facing" はキャラクターの向き）。
-- キャラクターがいなければ nil
function CameraViewService.viewOf(player: Player): (CameraView.View?, string?)
	local root = rootOf(player)
	if not root then
		return nil, nil
	end
	local report = reports[player]
	if report and os.clock() - report.receivedAt <= Config.CameraView.Stale then
		return report.view, "Report"
	end
	return CameraView.fromFacing(root.Position, root.CFrame.LookVector), "Facing"
end

-- players の誰かの視界に、point の周りの半径 margin（省くと Config の Margin）の球がかかるか
function CameraViewService.seenByAny(players: { Player }, point: Vector3, margin: number?): boolean
	local views = {}
	for _, player in players do
		local view = CameraViewService.viewOf(player)
		if view then
			table.insert(views, view)
		end
	end
	return CameraView.seenByAny(views, point, margin or Config.CameraView.Margin, Config.CameraView.FarDistance)
end

local function round(value: number): number
	return math.round(value * 10) / 10
end

local function registerDebugCommands()
	DebugCommand.register(
		"SetTanmatsu",
		"<プレイヤー名> <touch|pc|auto>",
		"プレイヤーの端末の扱いを替える（#204。touch はタッチの端末、pc は PC、auto はクライアントの知らせのまま）。"
			.. "出撃メンバーに 1 人でもタッチの端末がいる戦場は、下忍の個体の上限に Config.luau の GeninKotai 節の TouchBairitsu を掛ける"
			.. "（今の上限は DumpGeninKotai の cap、端末の様子は touch）。戦闘の間に打つと次の出し入れの判断から効き、下げた時は"
			.. "今いる個体を消さずに減るのを待つ。サーバーの下忍の数だけに効き、本人の画面の間引き（兵站切断の光の上限・花びらの枚数）と"
			.. "操作の配置は変えない（どちらも SetTouchControls か SetDeviceGiji）。テストプレイを止めれば消える",
		function(playerName, value)
			local player = DebugCommand.findPlayer(playerName)
			local atsukai = Tanmatsu.parseAtsukai(value)
			if not atsukai then
				error(`touch か pc か auto を指定する（{tostring(value)}）`, 0)
			end
			tanmatsuAtsukai[player] = if atsukai == "Auto" then nil else atsukai
			local hokoku = tanmatsuHokoku[player] or "none"
			return `{player.Name} の端末の扱いを {atsukai} にした（知らせ {hokoku}、今の種類 {CameraViewService.tanmatsuOf(
				player
			)}）`
		end
	)

	DebugCommand.register(
		"SetTemaeTomei",
		"<on|off|default>",
		"カメラのすぐ手前の下忍と将、自分に重なる味方を薄くする処理（#179・#637・#641。クライアントの TemaeTomeiController）を切り替える。"
			.. "default で Config の TemaeTomei 節の Yuko に戻す。テストプレイを止めれば消える",
		function(value)
			local text = string.lower(tostring(value))
			if text == "default" then
				workspace:SetAttribute("TemaeTomei", nil)
			elseif text == "on" or text == "true" then
				workspace:SetAttribute("TemaeTomei", true)
			elseif text == "off" or text == "false" then
				workspace:SetAttribute("TemaeTomei", false)
			else
				error("on か off か default を指定する", 0)
			end
			return `TemaeTomei を {text} にした`
		end
	)

	DebugCommand.register(
		"SetKuraSukashi",
		"<on|off|default>",
		"カメラから自分の体を遮る蔵の部品を透かす処理（#184。クライアントの KuraSukashiController）を切り替える。"
			.. "default で Config の KuraSukashi 節の Yuko に戻す。テストプレイを止めれば消える",
		function(value)
			local text = string.lower(tostring(value))
			if text == "default" then
				workspace:SetAttribute("KuraSukashi", nil)
			elseif text == "on" or text == "true" then
				workspace:SetAttribute("KuraSukashi", true)
			elseif text == "off" or text == "false" then
				workspace:SetAttribute("KuraSukashi", false)
			else
				error("on か off か default を指定する", 0)
			end
			return `KuraSukashi を {text} にした`
		end
	)

	DebugCommand.register(
		"DumpCameraView",
		"<プレイヤー名>",
		"サーバーが使うプレイヤーの視界（出どころ・最後に届いてからの秒数・カメラの位置と向き・縦の画角・横と縦の比・捨てた回数）を JSON で返す",
		function(name)
			local player = DebugCommand.findPlayer(name)
			local view, source = CameraViewService.viewOf(player)
			local report = reports[player]
			return HttpService:JSONEncode({
				player = player.Name,
				source = source,
				age = if report then round(os.clock() - report.receivedAt) else nil,
				position = if view
					then { round(view.position.x), round(view.position.y), round(view.position.z) }
					else nil,
				look = if view
					then {
						math.round(view.look.x * 100) / 100,
						math.round(view.look.y * 100) / 100,
						math.round(view.look.z * 100) / 100,
					}
					else nil,
				fovY = if view then round(view.fovY) else nil,
				aspect = if view then math.round(view.aspect * 100) / 100 else nil,
				rejected = rejected[player] or 0,
			})
		end
	)

	DebugCommand.register(
		"CheckCameraView",
		"<プレイヤー名> [距離] [半径]",
		"プレイヤーの周り（既定は 80 スタッド）の8方向（視界の向きから見た前・右前・右・右後ろ・後ろ・左後ろ・左・左前）の地点が、"
			.. "半径（既定は Config の Margin）を含めて視界にかかるかを返す。高さはプレイヤーの足元",
		function(name, distanceValue, radius)
			local player = DebugCommand.findPlayer(name)
			local root = rootOf(player)
			local view, source = CameraViewService.viewOf(player)
			if not root or not view then
				return `{player.Name} のキャラクターがいない`
			end
			local distance = if distanceValue ~= nil then DebugCommand.toNumber(distanceValue, "距離") else 80
			local margin = if radius ~= nil then DebugCommand.toNumber(radius, "半径") else Config.CameraView.Margin
			-- 視界の向きを水平にしたものを前とする。真上か真下を向いていれば北を前とする
			local flat = Vector3.new(view.look.x, 0, view.look.z)
			local front = if flat.Magnitude > 1e-6 then flat.Unit else Vector3.new(0, 0, -1)
			local names = { "前", "右前", "右", "右後ろ", "後ろ", "左後ろ", "左", "左前" }
			local seen, unseen = {}, {}
			for index, label in names do
				-- 前から時計回りに 45 度ずつ回す（上から見て右回り）
				local angle = math.rad((index - 1) * 45)
				local direction = CFrame.Angles(0, -angle, 0):VectorToWorldSpace(front)
				local point = root.Position + direction * distance
				if CameraViewService.seenByAny({ player }, point, margin) then
					table.insert(seen, label)
				else
					table.insert(unseen, label)
				end
			end
			return string.format(
				"距離 %.0f・半径 %.0f で %s の視界にかかる向き %s、かからない向き %s（視界の出どころ %s）",
				distance,
				margin,
				player.Name,
				if #seen > 0 then table.concat(seen, "・") else "なし",
				if #unseen > 0 then table.concat(unseen, "・") else "なし",
				tostring(source)
			)
		end
	)
end

function CameraViewService.start()
	local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("ReportCameraView") :: RemoteEvent
	remote.OnServerEvent:Connect(onReport)
	Players.PlayerRemoving:Connect(function(player)
		reports[player] = nil
		rejected[player] = nil
		tanmatsuHokoku[player] = nil
		tanmatsuAtsukai[player] = nil
	end)
	registerDebugCommands()
end

return CameraViewService
