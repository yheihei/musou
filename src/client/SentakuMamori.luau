--!strict
-- ゲームパッドで選んでいる部品（GuiService.SelectedObject）の守り（#640。本人 2026-12-25「コントローラーはいつでも復帰できるように」）。
-- ゲームパッドの A は「選んでいる部品」を押すので、選択が外れるか、消えた画面の部品に残ると、その画面では何も押せなくなる。
-- 外れ方は Roblox の側にいくつもある（画面を消しても消えた部品に残る・隠れた部品の代わりに別の画面の部品へ移る・SELECT を押すと外れる。
-- 2026-12-25 に Studio で確かめた）。画面ごとに塞ぐと漏れるので、ボタンを持つ画面はここに登録し、ここが 1 か所で見張って戻す。
--
-- - 開いている画面のうち一番上（DisplayOrder が大きい方）の、見えて選べる部品を選んでいなければ、選び直す。戻す先は、その画面で
--   直前に選んでいた部品。それが無いか選べなければ、画面の最初のボタン
-- - 見るのは、決まった間ごと・選択が変わった時・ゲームパッドの入力が来た時。きっかけの知らせが 1 つも来なくても戻る
-- - 選び直しに使った A がそのボタンを押さないよう、A を離すまで待つ。開いたばかりの画面では、前の画面で連打した A が止まるまで待つ。
--   入室した直後は選ばない（Ui.canSelectNow）
-- - 開いている画面が無い間（戦闘中など）は、見えない部品に残った選択を外す（戦闘の A を取られないように）
-- - SELECT（と、キーボードの「\」）で選択を付け外しする Roblox の仕組みは切らない（キーボードだけで画面を操る人が使う）。外れても戻る
-- - START の直後は少し休む。SELECT の無いゲームパッドでは、START の 1 回目が選択を外し、2 回目で Roblox のメニューへ行くため
-- - 決まりは ReplicatedStorage.Shared.SentakuFukki。失った選択を戻したら InputLog とコンソールに 1 行残す

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local SentakuFukki = require(ReplicatedStorage.Shared.SentakuFukki)
local InputLog = require(script.Parent.InputLog)
local Ui = require(script.Parent.Ui)

local SentakuMamori = {}

-- 見張る間（秒）
local KANKAKU = 0.1
-- ゲームパッドの入力が来てから、入力の種類がほかに変わってもゲームパッドの操作と見る秒数（机のマウスの揺れで種類が行き来しても戻す）
local PAD_AIDA = 2
-- スティックを倒したと見る深さ
local TAOSU = 0.5
-- START の後に休む秒。ほかのボタンかスティックを使えば、すぐ見張りに戻る
local START_YASUMI = 2
-- 見えていると見る、切り取られずに残った幅と高さ（ピクセル）
local MIERU_OKISA = 4

export type Gamen = {
	screen: ScreenGui,
	-- 開いていて、今ボタンを選んでよいか（流している途中・押した後の待ちでは false）
	hiraku: () -> boolean,
	-- 最初に選ぶボタン
	saisho: () -> GuiObject?,
}

local touroku: { Gamen } = {}

-- ボタンを持つ画面を登録する
function SentakuMamori.toroku(gamen: Gamen)
	table.insert(touroku, gamen)
end

-- 画面に見えているか（自分と親が出ていて、切り取る枠と画面の外へ出ていない）
local function mieru(object: GuiObject): boolean
	local ue = object.AbsolutePosition
	local shita = ue + object.AbsoluteSize
	local ima: Instance? = object
	while ima do
		if ima:IsA("GuiObject") and not ima.Visible then
			return false
		end
		local screen = if ima:IsA("LayerCollector") then ima else nil
		if screen and not screen.Enabled then
			return false
		end
		if screen or (ima ~= object and ima:IsA("GuiObject") and ima.ClipsDescendants) then
			local waku = ima :: GuiBase2d
			ue = ue:Max(waku.AbsolutePosition)
			shita = shita:Min(waku.AbsolutePosition + waku.AbsoluteSize)
		end
		if screen then
			return shita.X - ue.X >= MIERU_OKISA and shita.Y - ue.Y >= MIERU_OKISA
		end
		ima = ima.Parent
	end
	return false
end

-- 今すぐ選べる部品か（見えていて、選べる）。選べない部品を SelectedObject に入れると、Roblox が別の部品を選ぶ
function SentakuMamori.eraberu(object: GuiObject): boolean
	return object.Selectable and mieru(object)
end

-- 開いている画面のうち、一番上
local function ueNoGamen(): Gamen?
	local ue: Gamen? = nil
	for _, gamen in touroku do
		if gamen.hiraku() and (not ue or gamen.screen.DisplayOrder > ue.screen.DisplayOrder) then
			ue = gamen
		end
	end
	return ue
end

-- ゲームパッドの入力が来た時刻・決定（A）を最後に押していた時刻・START の後に休み終える時刻・選択を失った時刻・選び直した時刻（os.clock）
local padAt = -math.huge
local ketteiAt = -math.huge
local yasumuMade = -math.huge
local ushinatta: number? = nil
local eranda = -math.huge
-- 今の一番上の画面と、それが上に出てから一度でも選べたか・直前に選んでいた部品
local ueGamen: Gamen? = nil
local erabeta = false
local mae: GuiObject? = nil

-- 戻す先
local function modoshisaki(gamen: Gamen): GuiObject?
	if mae and mae:IsDescendantOf(gamen.screen) and SentakuMamori.eraberu(mae) then
		return mae
	end
	local saisho = gamen.saisho()
	return if saisho and SentakuMamori.eraberu(saisho) then saisho else nil
end

-- 今の選択を見て、直す
function SentakuMamori.miru()
	local ima = os.clock()
	local osaeru = Ui.isKetteiHeld()
	if osaeru then
		ketteiAt = ima
	end
	if ima < yasumuMade then
		return
	end
	local gamen = ueNoGamen()
	if gamen ~= ueGamen then
		ueGamen, erabeta, mae, ushinatta = gamen, false, nil, nil
	end
	local selected = GuiService.SelectedObject
	local deteiru = selected ~= nil and mieru(selected)
	local yoi = selected ~= nil
		and gamen ~= nil
		and deteiru
		and selected.Selectable
		and selected:IsDescendantOf(gamen.screen)
	if yoi then
		erabeta, mae = true, selected
	end
	if yoi or not gamen then
		ushinatta = nil
	elseif not ushinatta then
		ushinatta = ima
	end
	local dousuru = SentakuFukki.kimeru({
		gamen = gamen ~= nil,
		sentaku = if not selected then "Nashi" elseif yoi then "Yoi" else "Dame",
		mieru = deteiru,
		pad = Ui.inputKind() == "Gamepad" or ima - padAt < PAD_AIDA,
		osaeru = osaeru,
		hajime = not erabeta,
		hanashite = ima - ketteiAt,
		matta = ima - (ushinatta or ima),
		mae = ima - eranda,
	})
	if dousuru == "Sonomama" or not Ui.canSelectNow() then
		return
	end
	if dousuru == "Hazusu" then
		GuiService.SelectedObject = nil
		return
	end
	local botan = if gamen then modoshisaki(gamen) else nil
	if not gamen or not botan then
		-- 戻す先がまだ無い間も、見えない部品に残った選択は外しておく
		if selected and not deteiru then
			GuiService.SelectedObject = nil
		end
		return
	end
	eranda = ima
	-- 開いた時の最初の選択は残さない
	if mae or selected then
		local bun =
			`選択を戻す（{gamen.screen.Name}・{if selected then selected.Name else "なし"} → {botan.Name}）`
		InputLog.note(bun)
		print(`[SentakuMamori] {bun}`)
	end
	GuiService.SelectedObject = botan
end

-- 今の画面の最初のボタンへ移す（段が変わった時など）。まだ見えないボタンは、見えた時に選ぶ
function SentakuMamori.saishoHe()
	mae = nil
	eranda = -math.huge
	GuiService.SelectedObject = nil
	SentakuMamori.miru()
end

function SentakuMamori.start()
	local function padKara(input: InputObject)
		if Ui.inputKindOf(input.UserInputType) ~= "Gamepad" then
			return
		end
		local ima = os.clock()
		padAt = ima
		yasumuMade = if input.KeyCode == Enum.KeyCode.ButtonStart then ima + START_YASUMI else -math.huge
		if input.KeyCode == Enum.KeyCode.ButtonA then
			ketteiAt = ima
		end
		SentakuMamori.miru()
	end
	UserInputService.InputBegan:Connect(padKara)
	UserInputService.InputChanged:Connect(function(input)
		if input.Position.Magnitude >= TAOSU then
			padKara(input)
		end
	end)
	GuiService:GetPropertyChangedSignal("SelectedObject"):Connect(SentakuMamori.miru)
	local tamari = 0
	RunService.Heartbeat:Connect(function(dt)
		tamari += dt
		if tamari >= KANKAKU then
			tamari = 0
			SentakuMamori.miru()
		end
	end)
end

return SentakuMamori
