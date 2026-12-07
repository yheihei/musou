--!strict
-- 出撃前の画面の全画面の配置（#185）の、全体の窓。幕で画面を覆い、安全な範囲（Roblox のトップバーとノッチを除いた範囲）に、
-- 基準の大きさで組んだ配置を 1 つの倍率（UIScale）で拡大・縮小して置く。配置の型と倍率は SentakuZenmen.haichiOf、
-- 部品の置き場所は SentakuZenmen.wakuOf が決める。
--
-- - 3 列（Pc）: 左から人数と組の枠・ストーリーとステージ・キャラクターと秘計。下の帯にキャンセルと出撃
-- - タブ（Tab）: 上にタブ 3 つ（人数・ステージ / キャラクター / 秘計）、下の帯に選んだ内容と出撃。出していないタブの欄は隠す
-- - 画面の大きさ（窓口の SetScreenSize の仮の大きさも）とタッチで遊んでいるかが変わったら、型と倍率を決め直して組み直す
-- - 右上に ×（Zenmen.Tojiru）。その左の特技ツリーの入口（Zenmen.Tokugi）は隠してある（#150 の 2026-11-16 の PM判断）
--   （#185 の PM判断 2026-11-15）
-- - 「公開ロビーへ戻る」（KikanSection。戦闘のサーバーのロビーに残った人にだけ出る）は、人数の欄の列の下（人数の欄を
--   その分だけ低くする。タブでは 1 つ目のタブ）。タブの配置で、着いたサーバーが出撃を中止した後（欄の Attribute の Kotei）
--   だけは、左に常設して欄を右へ縮める（どのタブでも理由と帰還の入口が見えるように。#190）
-- - ゲームパッドでタブを選んでいる間の B は、そのタブの最初の段（Story・Character・Hikei）にいるものとして前の段へ戻す
--   （tabDan。タブはどの段にも入らないので、そのままだと閉じる＝募集の組では退出になる）
-- - 拒否の理由などの知らせ（Zenmen.Shirase）は、下の帯のすぐ上に浮かせて出す
-- - 確認用に、根（Zenmen）の Attribute で読める。Kata は配置の型、Bairitsu は倍率、Tab は今のタブの番号

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GengoKanri = require(script.Parent.Parent.GengoKanri)
local Hikei = require(ReplicatedStorage.Shared.Hikei)
local Moji = require(ReplicatedStorage.Shared.Moji)
local RemoteSchema = require(ReplicatedStorage.Shared.RemoteSchema)
local SentakuZenmen = require(ReplicatedStorage.Shared.SentakuZenmen)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local HudIsho = require(script.Parent.Parent.HudIsho)
local Ui = require(script.Parent.Parent.Ui)
local KikanSection = require(script.Parent.KikanSection)
local SectionKit = require(script.Parent.SectionKit)
local ZenmenKit = require(script.Parent.ZenmenKit)

local ZenmenMado = {}

-- 知らせを出しておく秒数
local SHIRASE_TIME = 4
-- 選んでいるタブの地の色
local TAB_IMA = Color3.fromRGB(52, 48, 40)
-- タブの名前（3 つ目には選んだ秘計の数を添える）
local TAB_NAMAE = { "SelectionV2.Tab.NinzuStage", "SelectionV2.Tab.Character", "Selection.Hikei.Title" }
-- タブの最初の段の名前（SectionKit.Step の name）
local TAB_DAN = { "Story", "Character", "Hikei" }

-- 窓に置く欄
export type Bubun = {
	ninzu: ZenmenKit.Bubun,
	stage: ZenmenKit.Bubun,
	character: ZenmenKit.Bubun,
	hikei: ZenmenKit.Bubun,
	obi: ZenmenKit.Bubun,
	kikan: SectionKit.Section,
}

export type Mado = {
	screen: ScreenGui,
	tojiru: TextButton,
	tokugi: TextButton,
	-- 届いた PartyState を映す（タブの名前の、選んだ秘計の数）
	update: (state: RemoteSchema.PartyState) -> (),
	-- 配置を決め直す
	narabu: () -> (),
	-- object のある欄のタブへ切り替える（ゲームパッドで選ぶ前に呼ぶ。3 列の配置では何もしない）
	miseru: (object: GuiObject) -> (),
	-- object がタブなら、そのタブの最初の段の名前（B で前の段へ戻すのに使う）。タブでなければ nil
	tabDan: (object: GuiObject) -> string?,
	-- 知らせを出す（seconds を省くと SHIRASE_TIME 秒）と、消す
	shirase: (text: string, seconds: number?) -> (),
	kesu: () -> (),
	-- × の下端（安全な範囲の上からのピクセル）。閉じた後の入口を × と同じ場所に置かないために使う
	tojiruShita: () -> number,
}

type Tab = {
	button: TextButton,
	stroke: UIStroke,
	sen: Frame,
}

local function buildTab(index: number): Tab
	local button = Ui.button({
		Name = `Tab{index}`,
		TextSize = 16,
		MojiKey = TAB_NAMAE[index],
	})
	local sen: Frame = Ui.create("Frame", {
		Name = "Sen",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, 4),
		BackgroundColor3 = Ui.Color.Accent,
		BorderSizePixel = 0,
		Visible = false,
		Parent = button,
	})
	return { button = button, stroke = button:FindFirstChildOfClass("UIStroke") :: UIStroke, sen = sen }
end

function ZenmenMado.build(bubun: Bubun): Mado
	-- 幕。後ろのロビーと HUD を隠し、クリックとタッチを後ろへ通さない
	local maku: TextButton = Ui.create("TextButton", {
		Name = "Maku",
		AutoButtonColor = false,
		BackgroundColor3 = HudIsho.Color.Sumi,
		BackgroundTransparency = 0.1,
		BorderSizePixel = 0,
		Selectable = false,
		Text = "",
	})
	local scaler: UIScale = Ui.create("UIScale", { Name = "Bairitsu" })
	local pageScaler: UIScale = Ui.create("UIScale", { Name = "Bairitsu" })
	-- 欄（人数・ステージ・キャラクター・秘計）を入れる枠
	local pages: Frame = Ui.create("Frame", {
		Name = "Ran",
		BackgroundTransparency = 1,
	}, {
		pageScaler,
		bubun.ninzu.frame,
		bubun.stage.frame,
		bubun.character.frame,
		bubun.hikei.frame,
	})
	local kikanWaku: Frame = Ui.create("Frame", {
		Name = "KikanWaku",
		BackgroundTransparency = 1,
	}, { bubun.kikan.frame })
	local tabRow: Frame = Ui.create("Frame", {
		Name = "Tabs",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ZIndex = 2,
		Visible = false,
	})
	local tabs: { Tab } = {}
	for index = 1, #TAB_NAMAE do
		local tab = buildTab(index)
		tab.button.Parent = tabRow
		tabs[index] = tab
	end
	-- ゲームパッドでは選ばせない（B で閉じる。欄の進みに入れない）
	local tojiru = Ui.button({
		Name = "Tojiru",
		ZIndex = 3,
		Font = Ui.Font.Heavy,
		TextSize = Ui.TextSize.Large,
		Text = "×",
		Selectable = false,
	})
	local tokugi = Ui.button({
		Name = "Tokugi",
		ZIndex = 3,
		TextSize = 16,
		Text = "特技",
		-- 特技ツリーは通常の遊び方から外した（#150 の 2026-11-16 の PM判断）。配置の計算の枠は残し、ボタンだけ隠す
		Visible = false,
		Selectable = false,
	})
	local shirase = Ui.text({
		Name = "Shirase",
		ZIndex = 10,
		-- 下の待ちの文が透けて字が重ならないよう、塗りつぶす
		BackgroundColor3 = Ui.Color.Panel,
		BackgroundTransparency = 0,
		Font = Ui.Font.Bold,
		TextColor3 = Ui.Color.HealthLow,
		TextWrapped = true,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextXAlignment = Enum.TextXAlignment.Center,
		Text = "",
		Visible = false,
	})
	Ui.create("UICorner", { CornerRadius = UDim.new(0, 8), Parent = shirase })
	Ui.create("UIPadding", {
		PaddingLeft = UDim.new(0, 12),
		PaddingRight = UDim.new(0, 12),
		Parent = shirase,
	})
	bubun.obi.frame.ZIndex = 1
	local root: Frame = Ui.create("Frame", {
		Name = "Zenmen",
		BackgroundTransparency = 1,
	}, { scaler, bubun.obi.frame, pages, kikanWaku, tabRow, tojiru, tokugi, shirase })
	local screen = Ui.screenGui("Selection", Ui.Layer.Selection, { maku, root })
	-- 中身は安全な範囲に置き、幕は画面の外まで広げて全体を覆う
	Ui.useSafeArea(screen, maku, true)
	screen.Enabled = false

	local narabiKae: { ZenmenKit.Bubun } = { bubun.ninzu, bubun.stage, bubun.character, bubun.hikei, bubun.obi }
	-- 今の配置の型（まだ決めていなければ nil）と、今のタブ、× の下端
	local kata: SentakuZenmen.Kata? = nil
	local ima = 1
	local tojiruShita = 0
	-- 「公開ロビーへ戻る」を、タブに関係なく左に常設しているか（SentakuZenmen.wakuOf）
	local kikanJosetsu = false

	-- タブと欄の出し分け。erabinaosu は、隠した欄のボタンを選んでいたら、今のタブのボタンへ選び直すか
	local function applyTab(erabinaosu: boolean)
		local tab = kata == "Tab"
		bubun.ninzu.frame.Visible = not tab or ima == 1
		bubun.stage.frame.Visible = not tab or ima == 1
		bubun.character.frame.Visible = not tab or ima == 2
		bubun.hikei.frame.Visible = not tab or ima == 3
		for index, item in tabs do
			local sentaku = index == ima
			item.button.BackgroundColor3 = if sentaku then TAB_IMA else Ui.Color.Panel
			item.button.BackgroundTransparency = if sentaku then 0 else 0.3
			item.button.TextColor3 = if sentaku then Ui.Color.Text else ZenmenKit.USUI
			item.stroke.Transparency = 0.55
			item.sen.Visible = sentaku
		end
		-- 「公開ロビーへ戻る」は、タブの配置では 1 つ目のタブと一緒に出す（左に常設している間はいつも）
		kikanWaku.Visible = not tab or kikanJosetsu or ima == 1
		root:SetAttribute("Tab", if tab then ima else nil)
		-- 隠した欄のボタンを選んだままにしない
		local selected = GuiService.SelectedObject
		if erabinaosu and selected and selected:IsDescendantOf(pages) and not SectionKit.isVisible(selected) then
			local saki = tabs[ima]
			GuiService.SelectedObject = if Ui.inputKind() == "Gamepad" and saki then saki.button else nil
		end
	end

	local function narabu()
		local size = Ui.safeAreaSize()
		local h = SentakuZenmen.haichiOf(size.X, size.Y, Ui.isTouchInput())
		if h.kata ~= kata then
			kata = h.kata
			for _, item in narabiKae do
				item.haichi(h.kata)
			end
		end
		-- 「公開ロビーへ戻る」の今の高さ（基準の大きさ）。出していなければ 0
		local kikan = 0
		if bubun.kikan.frame.Visible then
			kikan = math.max(math.ceil(bubun.kikan.frame.AbsoluteSize.Y / math.max(scaler.Scale, 0.01)), 1)
		end
		local kotei = bubun.kikan.frame:GetAttribute(KikanSection.KOTEI_ATTRIBUTE) == true
		local w = SentakuZenmen.wakuOf(h.kata, kikan, kotei)
		kikanJosetsu = w.kikanJosetsu
		scaler.Scale = h.scale
		root.Size = UDim2.fromOffset(h.width, h.height)
		local x = math.floor((size.X - h.width * h.scale) / 2)
		local y = math.floor((size.Y - h.height * h.scale) / 2)
		root.Position = UDim2.fromOffset(x, y)
		tojiruShita = y + (w.tojiru.y + w.tojiru.height) * h.scale
		root:SetAttribute("Kata", h.kata)
		root:SetAttribute("Bairitsu", h.scale)

		ZenmenKit.oku(pages, w.pages)
		pageScaler.Scale = w.pageScale
		ZenmenKit.oku(bubun.ninzu.frame, w.ninzu)
		ZenmenKit.oku(bubun.stage.frame, w.stage)
		ZenmenKit.oku(bubun.character.frame, w.character)
		ZenmenKit.oku(bubun.hikei.frame, w.hikei)
		ZenmenKit.oku(bubun.obi.frame, w.obi)
		ZenmenKit.oku(kikanWaku, w.kikan)
		-- 列の下に寄せる。左に常設している間は上に寄せる（高さは中身で決まる）
		local pc = h.kata == "Pc"
		bubun.kikan.frame.AnchorPoint = if kikanJosetsu then Vector2.zero else Vector2.new(0, 1)
		bubun.kikan.frame.Position = if kikanJosetsu then UDim2.new() else UDim2.fromScale(0, 1)
		ZenmenKit.oku(tojiru, w.tojiru)
		ZenmenKit.oku(tokugi, w.tokugi)
		tabRow.Visible = not pc
		for index, item in tabs do
			local rect = w.tabs[index]
			if rect then
				ZenmenKit.oku(item.button, rect)
			end
		end
		-- 押せる部品に掛けない場所（下の帯の待ちの文の上。SentakuZenmen.shiraseOf）
		ZenmenKit.oku(shirase, SentakuZenmen.shiraseOf(h.kata))
		shirase.TextSize = if pc then Ui.TextSize.Body else Ui.TextSize.Small
		applyTab(true)
	end

	for index, item in tabs do
		item.button.Activated:Connect(function()
			if ima ~= index then
				SoundPlayer.playUi("Cursor")
				ima = index
				applyTab(true)
			end
		end)
	end

	-- 「公開ロビーへ戻る」が出たとき・消えたとき・高さが変わったときに組み直す（1 コマに 1 回にまとめる）
	local yotei = false
	local function narabuAto()
		if yotei then
			return
		end
		yotei = true
		task.defer(function()
			yotei = false
			narabu()
		end)
	end
	bubun.kikan.frame:GetPropertyChangedSignal("Visible"):Connect(narabuAto)
	bubun.kikan.frame:GetPropertyChangedSignal("AbsoluteSize"):Connect(narabuAto)
	bubun.kikan.frame:GetAttributeChangedSignal(KikanSection.KOTEI_ATTRIBUTE):Connect(narabuAto)
	Ui.onSafeAreaChanged(narabu)
	narabu()

	local shiraseToken = 0
	local function kesu()
		shiraseToken += 1
		shirase.Text = ""
		shirase.Visible = false
	end

	return {
		screen = screen,
		tojiru = tojiru,
		tokugi = tokugi,
		update = function(state: RemoteSchema.PartyState)
			local me = SectionKit.me(state)
			local tab = tabs[3]
			if tab then
				local n = if me then #me.hikei else 0
				GengoKanri.kaku(tab.button, function(): string
					return Moji.get("SelectionV2.Tab.Hikei", { n = n, max = Hikei.MOCHIKOMI_MAX })
				end)
			end
		end,
		narabu = narabu,
		miseru = function(object: GuiObject)
			if kata ~= "Tab" then
				return
			end
			local saki: number? = if object:IsDescendantOf(bubun.ninzu.frame)
					or object:IsDescendantOf(bubun.stage.frame)
				then 1
				elseif object:IsDescendantOf(bubun.character.frame) then 2
				elseif object:IsDescendantOf(bubun.hikei.frame) then 3
				else nil
			if saki and saki ~= ima then
				ima = saki
				-- この後すぐ、呼び出し元が object を選ぶ
				applyTab(false)
			end
		end,
		tabDan = function(object: GuiObject): string?
			for index, item in tabs do
				if object == item.button or object:IsDescendantOf(item.button) then
					return TAB_DAN[index]
				end
			end
			return nil
		end,
		shirase = function(text: string, seconds: number?)
			shiraseToken += 1
			local token = shiraseToken
			shirase.Text = text
			shirase.Visible = text ~= ""
			task.delay(seconds or SHIRASE_TIME, function()
				if shiraseToken == token then
					shirase.Text = ""
					shirase.Visible = false
				end
			end)
		end,
		kesu = kesu,
		tojiruShita = function(): number
			return tojiruShita
		end,
	}
end

return ZenmenMado
