--!strict
-- 出撃前の画面の「公開ロビーへ戻る」。戦闘のサーバーのロビーに残った人（公開ロビーへの帰還に失敗した後など）にだけ、
-- 欄のいちばん上に出す（#187 の PM判断 2026-11-12）。公開ロビーでは出さない。
-- 押すと Remotes.ReturnToLobby を送り、再戦なしで帰還をやり直す。受け付けるかはサーバーが決める（StageService.modoruKokai）。
--
-- - 出すかは、サーバーが置いた値（workspace の Attribute の戦闘のサーバーかと、PartyState のフェーズ）で決める（IdoHyoji.modoruDasu）
-- - 押せるのはリーダーだけ（リザルトの帰還と同じ）。リーダー以外には暗いボタンと、すぐ下に理由の 1 行を出す
--   （押すと拒否の文も出す。出撃ボタンと同じ）。2 人以上で移るリーダーには、同じ行に一緒に移る人を出す（IdoHyoji.modoruSetsumei）
-- - 帰還の試行が終わった直後（Config の Ido 節の ModoruMachi 秒）は、暗くして送らない（すぐ失敗する送り先への連打で試行を
--   重ねない。サーバーも同じ秒だけ受け付けない。IdoHyoji.modoruMachi）
-- - 覆い・連打のまとめ・失敗の文は、リザルトの帰還と同じ経路（画面の send が IdoClient.osu("Kikan") を通す）。
--   失敗したら覆いが外れて、このボタンは残る
-- - ゲームパッドの欄の進み（ステップ）のいちばん上に、出している間だけ入る（B で前の欄へ戻っていくと届く）。
--   画面を開いたときに最初に選ぶボタンにはしない（A の連打で帰還を送らないように）
-- - 着いたサーバーが出撃を中止した後（workspace の Attribute の ShutsugekiTochaku が Chushi。#190 の PM判断 2026-11-14）は、
--   中止の理由と今いる場所（Chushi）、本人だけの帰還のボタン、最後の帰還が移れなかった理由（Shippai）を常設する。
--   その間は欄の Attribute の Kotei を true にし、画面（SelectionController）が欄ごとスクロールしない帯（Panel.Josetsu）へ移す
--   （消える失敗の文に頼らない。画面を閉じて開き直しても、サーバーが置いた値と最後に終わった試行から出し直す）。
--   ボタンはリーダーでなくても押せて、Remotes.KobetsuKikan を送る。移るのは本人だけで、2 人以上いる間はすぐ下にそう書く
--   （IdoHyoji.modoruJibunSetsumei）。受け付けるかはサーバーが決める（IdoService。決まりは KobetsuKikan）。
--   送っている間（覆いの間）と、本人の試行が終わった直後は、暗くして送らない
-- - 確認用に、ボタンの Attribute で読める。Oseru は押したら送るか、Leader は本人がリーダーか、Machi は連打の抑止の間か、
--   Kobetsu は中止の後の本人だけの帰還か

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local IdoHyoji = require(ReplicatedStorage.Shared.IdoHyoji)
local KobetsuKikan = require(ReplicatedStorage.Shared.KobetsuKikan)
local RejectMessage = require(ReplicatedStorage.Shared.RejectMessage)
local RemoteSchema = require(ReplicatedStorage.Shared.RemoteSchema)
local ShutsugekiIdo = require(ReplicatedStorage.Shared.ShutsugekiIdo)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local SectionKit = require(script.Parent.SectionKit)
local IdoClient = require(script.Parent.Parent.IdoClient)
local Ui = require(script.Parent.Parent.Ui)

local KikanSection = {}

-- 画面が、この欄をスクロールしない帯へ移すかを読む、欄の Attribute（boolean）
KikanSection.KOTEI_ATTRIBUTE = "Kotei"

-- ボタンの高さ（ピクセル。指で押せる下限の Config.SmallScreen.MinTouchSize 以上）
local BUTTON_HEIGHT = 44

function KikanSection.build(context: SectionKit.Context): SectionKit.Section
	local button = Ui.button({
		Name = "ModoruKokai",
		LayoutOrder = 1,
		Size = UDim2.new(1, 0, 0, BUTTON_HEIGHT),
		Text = IdoHyoji.MODORU_TEXT,
	})
	-- ボタンのすぐ下の 1 行（押せない理由か、一緒に移る人）。狭い画面では折り返す
	local setsumei = Ui.text({
		Name = "Setsumei",
		LayoutOrder = 2,
		Size = UDim2.new(1, 0, 0, Ui.TextSize.Small + 4),
		AutomaticSize = Enum.AutomaticSize.Y,
		TextSize = Ui.TextSize.Small,
		TextWrapped = true,
		Text = "",
		Visible = false,
	})
	-- 出撃を中止した後に常設する、理由と今いる場所
	local chushiBun = Ui.text({
		Name = "Chushi",
		LayoutOrder = 0,
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Font = Ui.Font.Bold,
		TextSize = Ui.TextSize.Body,
		TextColor3 = Ui.Color.Accent,
		TextWrapped = true,
		Text = IdoHyoji.chushiBun(),
		Visible = false,
	})
	-- 出撃を中止した後に常設する、本人の最後の帰還が移れなかった理由（押し直しはすぐ上のボタン）
	local shippai = Ui.text({
		Name = "Shippai",
		LayoutOrder = 3,
		Size = UDim2.new(1, 0, 0, Ui.TextSize.Small + 4),
		AutomaticSize = Enum.AutomaticSize.Y,
		TextSize = Ui.TextSize.Small,
		TextColor3 = Ui.Color.HealthLow,
		TextWrapped = true,
		Text = "",
		Visible = false,
	})
	local frame = Ui.create("Frame", {
		Name = "Kikan",
		LayoutOrder = -1,
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Visible = false,
	}, {
		Ui.create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 4) }),
		chushiBun,
		button,
		setsumei,
		shippai,
	})

	local isLeader = false
	-- 着いたサーバーが出撃を中止した後か（本人だけの帰還を出す）
	local kobetsu = false
	-- 抑止が明けたときの塗り直しの予定（新しい予定で古い予定を捨てる）
	local machiToken = 0
	local paint: () -> ()
	function paint()
		local nokori = IdoHyoji.modoruNokori(IdoClient.kikanOwatta(), os.clock())
		local machi = nokori > 0
		local oseru = if kobetsu then not machi and not IdoClient.busy() else isLeader and not machi
		button.BackgroundColor3 = if oseru then Ui.Color.Panel else Ui.Color.Disabled
		button.TextColor3 = if oseru then Ui.Color.Text else Ui.Color.Disabled:Lerp(Ui.Color.Text, 0.5)
		button:SetAttribute("Oseru", oseru)
		button:SetAttribute("Leader", isLeader)
		button:SetAttribute("Machi", machi)
		button:SetAttribute("Kobetsu", kobetsu)
		local riyu = if kobetsu then IdoHyoji.kikanShippaiBun(IdoClient.kekka()) else nil
		shippai.Text = riyu or ""
		shippai.Visible = riyu ~= nil
		machiToken += 1
		if machi then
			local token = machiToken
			task.delay(nokori, function()
				if token == machiToken then
					paint()
				end
			end)
		end
	end

	button.Activated:Connect(function()
		if kobetsu then
			if IdoClient.busy() or IdoHyoji.modoruMachi(IdoClient.kikanOwatta(), os.clock()) then
				-- 送っている間か、前の試行が終わった直後。送らない
				SoundPlayer.playUi("Cancel")
				return
			end
			SoundPlayer.playUi("Confirm")
			context.send(KobetsuKikan.REMOTE)
			return
		end
		if not isLeader then
			SoundPlayer.playUi("Cancel")
			context.notify(RejectMessage.of("NotLeader"))
			return
		end
		if IdoHyoji.modoruMachi(IdoClient.kikanOwatta(), os.clock()) then
			-- 前の試行が終わった直後。送らない（失敗の文は出撃前の画面に出ている）
			SoundPlayer.playUi("Cancel")
			return
		end
		SoundPlayer.playUi("Confirm")
		context.send("ReturnToLobby")
	end)

	-- 最後に届いた PartyState（戦闘のサーバーかの Attribute が変わったときに映し直す）
	local lastState: RemoteSchema.PartyState? = nil
	local function update(state: RemoteSchema.PartyState)
		lastState = state
		isLeader = SectionKit.isLeader(state)
		local sento = workspace:GetAttribute(ShutsugekiIdo.SENTO_ATTRIBUTE) == true
		frame.Visible = IdoHyoji.modoruDasu(sento, state.phase)
		kobetsu = KobetsuKikan.dasu(sento, state.phase, workspace:GetAttribute(ShutsugekiIdo.TOCHAKU_ATTRIBUTE))
		chushiBun.Visible = kobetsu
		-- 小さい画面は欄が低いので、文字を小さくして帯を低くする
		chushiBun.TextSize = if Ui.isSmallScreen() then Ui.TextSize.Small else Ui.TextSize.Body
		frame:SetAttribute(KikanSection.KOTEI_ATTRIBUTE, kobetsu)
		local ninzu = 0
		for _, member in state.members do
			if not member.waiting then
				ninzu += 1
			end
		end
		local bun = if kobetsu then IdoHyoji.modoruJibunSetsumei(ninzu) else IdoHyoji.modoruSetsumei(isLeader, ninzu)
		setsumei.Text = bun or ""
		setsumei.Visible = bun ~= nil
		paint()
	end
	for _, name in { ShutsugekiIdo.SENTO_ATTRIBUTE, ShutsugekiIdo.TOCHAKU_ATTRIBUTE } do
		workspace:GetAttributeChangedSignal(name):Connect(function()
			local state = lastState
			if state then
				update(state)
			end
		end)
	end
	Ui.onSafeAreaChanged(function()
		chushiBun.TextSize = if Ui.isSmallScreen() then Ui.TextSize.Small else Ui.TextSize.Body
	end)
	-- 帰還の試行が終わったら、抑止の間だけ暗くする
	IdoClient.changed:Connect(paint)

	return {
		frame = frame :: Frame,
		update = update,
		-- 画面を開いたときに最初に選ぶボタンにはしない
		firstButton = function(): GuiObject?
			return nil
		end,
		steps = {
			{
				name = "Kikan",
				focus = function(): GuiObject?
					return if SectionKit.isVisible(button) then button else nil
				end,
				owns = function(object: GuiObject): boolean
					return object == button or object:IsDescendantOf(button)
				end,
			},
		},
	}
end

return KikanSection
