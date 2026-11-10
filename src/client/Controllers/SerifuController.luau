--!strict
-- 戦闘中の台詞。Remotes.PlaySerifu（話者のキャラクター ID・表情・台詞 ID・話者の名前）を受けて、画面の左側（HUD の上）に
-- 顔グラフィックと名前と台詞を出す。名前はサーバーが送った名前（今の戦場の上忍と首領は名札と同じ「敵首領」。#119）を
-- そのまま出し、届かなければキャラクターの表示名にする。入力を受け取らない表示だけなので、出している間も操作・カメラ・HUD はそのまま。
-- 続けて届いた台詞は順番に出し、順番待ちの上限を超えたら古い台詞から捨てる（最終離脱と討ち取りの台詞は押し出さない）。
-- 1本を出しておく秒数（Serifu.battleTime。長い文ほど長く、待ちが重なれば短く）と順番待ちの上限は Config.luau の Serifu 節、
-- 文は ReplicatedStorage.Shared.Serifu にある。開始の会話を戦闘の画面で流す比較案（#87）では、開始のイベントシーンの台本の行が
-- 「シーン ID.台本の ID」の台詞 ID で届き、文は ReplicatedStorage.Shared.KaishiKaiwa の textOf がどちらからも引く。
--
-- - PartyState のフェーズが戦闘から変わったら（決着で終了のイベントシーンかリザルトへ、全員が抜けてロビーへ）、出している
--   1本と順番待ちを捨てて枠を隠し、次の画面へ持ち越さない（#125 の PM判断 2026-10-29 朝。Serifu.leftBattle・discard）。
--   順番待ちの番号が進むので、捨てる前に始めた表示の処理が表示の待ちから覚めても古い台詞を出し直さず、次の戦闘の台詞を
--   出している枠も隠さない。タッチの配置が変わったときの出し直しも、捨てた台詞は出さない。会話窓（Dialogue）・リザルト・
--   ロビーの画面には触らない。ロビー・イベントシーン・リザルトの間に届いた台詞（窓口の PlaySerifu）は、ふだんどおり出す
-- - 確かめる用に、捨てて何かを隠したら ScreenGui（PlayerGui.BattleSerifu）の Attribute に、最後に捨てた台詞の数
--   （SaigoSuteKazu。出していた1本を含む）と捨てた回数（SuteKaisu。最後に書く）を書く
-- - 倒れた上忍本人の台詞（#125 の PM判断 2026-11-05 21:22）。届いた台詞は ReplicatedStorage.Shared.TaihiSerifu の ireru で
--   順番待ちを整理して入れ（同じ話者の待っている一時退避を外す・最終離脱を押し出さない）、tsugi で次の1本を取り出す（期限の
--   過ぎた一時退避は出さない）。外した数の合計を Attribute の SeiriKazu に書く
-- - 最終離脱と討ち取りの台詞は、待っている一般の台詞より前へ入れる（#125 の PM判断 2026-11-05 22:59。TaihiSerifu.ichi）。
--   出している1本は切らずに最後まで出す
--
-- - 枠は #182 の HUD の一時の知らせの意匠（墨の地・角の丸み 4・薄い金属の縁。HudIsho.shirase）で、秘計の知らせと再出撃の保護の
--   表示と同じ系統にそろえる（HUD 監査の 17）。話者の名前は会話窓と同じ色のまま
-- - 顔は会話窓と同じ顔グラフィックの登録表から引く。登録の無い話者は顔の枠を出さない
-- - 長い台詞は折り返し、枠に収まらなければ文字を小さくする（TEXT_SIZE_MIN まで）
-- - タッチの配置（スマホの戦闘の操作ボタンを出している間）では、枠を少し狭く高くし（TOUCH_WIDTH x TOUCH_HEIGHT）、
--   ReplicatedStorage.Shared.TouchLayout が決めた位置（ボタンと秘計の知らせを避ける）に、決めた倍率で縮めて出す。
--   倍率は戦闘の画面の倍率より大きく、一番小さい文字（TEXT_SIZE_MIN）が読める下限（Config.luau の SmallScreen 節の
--   MinTextSize）を下回らない（Ui.touchLayout の placement の serifu と serifuScale）
-- - PC では左下の体力の枠の上に HudKankaku.TsumiSerifu あけて置く（#182 の PM判断 2026-10-22 18:46 で枠の上の操作の案内を
--   消したので、案内の分だけ下げた。ReplicatedStorage.Shared.TouchLayout の PC_SERIFU_BOTTOM と同じ値）
-- - 左下の HUD が上へ伸びている間（再出撃の保護の表示。Ui.hudLift）は、その高さだけ上へ寄せる（#117。保護の残りの秒数を
--   隠さない）。タッチの配置では戦闘の画面の倍率を掛けて寄せる

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")

local Characters = require(ReplicatedStorage.Shared.Characters)
local HudKankaku = require(ReplicatedStorage.Shared.HudKankaku)
local KaishiKaiwa = require(ReplicatedStorage.Shared.KaishiKaiwa)
local KaoGraphic = require(ReplicatedStorage.Shared.KaoGraphic)
local RemoteSchema = require(ReplicatedStorage.Shared.RemoteSchema)
local Serifu = require(ReplicatedStorage.Shared.Serifu)
local TaihiSerifu = require(ReplicatedStorage.Shared.TaihiSerifu)
local TairyokuWaku = require(ReplicatedStorage.Shared.TairyokuWaku)
local HudIsho = require(script.Parent.Parent.HudIsho)
local PartyClient = require(script.Parent.Parent.PartyClient)
local Ui = require(script.Parent.Parent.Ui)

local SerifuController = {}

-- 画面の端からの余白（HUD の間隔の決まりの HudKankaku.Hashi）、HUD（左下の体力の枠。TairyokuWaku）の上に置くための下の余白、
-- 枠と顔の大きさ（ピクセル）
local MARGIN = HudKankaku.Hashi
local BOTTOM = MARGIN + TairyokuWaku.HEIGHT + HudKankaku.TsumiSerifu
local WIDTH = 440
local HEIGHT = 96
local FACE_SIZE = 84
local PADDING = 6
local NAME_HEIGHT = 24
local TEXT_SIZE_MAX = Ui.TextSize.Body
local TEXT_SIZE_MIN = 13
-- タッチの配置での枠と顔の大きさ（縮める前のピクセル）。スマホでボタンと秘計の知らせを避けて置けるよう幅を狭め、
-- 同じ長さの台詞が入るよう高さを足す（ReplicatedStorage.Shared.TouchLayout の SERIFU_WIDTH・SERIFU_HEIGHT と同じ値）
local TOUCH_WIDTH = 360
local TOUCH_HEIGHT = 108
local TOUCH_FACE_SIZE = 72

-- 枠と顔の大きさの組
type FrameSize = {
	width: number,
	height: number,
	face: number,
}

local NORMAL_SIZE: FrameSize = { width = WIDTH, height = HEIGHT, face = FACE_SIZE }
local TOUCH_SIZE: FrameSize = { width = TOUCH_WIDTH, height = TOUCH_HEIGHT, face = TOUCH_FACE_SIZE }

type Line = {
	speaker: string,
	-- サーバーが送った話者の名前
	name: string?,
	hyojo: RemoteSchema.Hyojo,
	-- 台詞 ID と文
	id: string,
	text: string,
	-- 届いた時刻（os.clock）
	at: number,
}

type Gui = {
	screen: ScreenGui,
	panel: Frame,
	scaler: UIScale,
	face: ImageLabel,
	name: TextLabel,
	text: TextLabel,
}

local function buildGui(): Gui
	local face = Ui.create("ImageLabel", {
		Name = "Face",
		Position = UDim2.fromOffset(PADDING, PADDING),
		Size = UDim2.fromOffset(FACE_SIZE, FACE_SIZE),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.5,
	}, {
		Ui.create("UICorner", { CornerRadius = UDim.new(0, HudIsho.Shirase.Corner) }),
	})
	local name = Ui.text({
		Name = "SpeakerName",
		Font = Ui.Font.Heavy,
		TextColor3 = Ui.Color.Accent,
	})
	local text = Ui.text({
		Name = "Line",
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
	})
	-- タッチの配置で縮める倍率
	local scaler = Ui.create("UIScale", { Name = "TouchScale" })
	-- 枠は HUD の一時の知らせの意匠（墨の地・薄い金属の縁。HudIsho.shirase）
	local panel = HudIsho.shirase({
		Name = "Panel",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, MARGIN, 1, -BOTTOM),
		Size = UDim2.fromOffset(WIDTH, HEIGHT),
	}, {
		scaler,
		face,
		name,
		text,
	})
	local screen = Ui.screenGui("BattleSerifu", Ui.Layer.BattleSerifu, { panel })
	screen.Enabled = false
	return {
		screen = screen,
		panel = panel,
		scaler = scaler :: UIScale,
		face = face :: ImageLabel,
		name = name,
		text = text,
	}
end

-- タッチの配置で出すか（TouchLayout の配置が届いているか）
local function isTouchPlacement(): boolean
	local layout = Ui.touchLayout()
	return layout.active and layout.placement ~= nil
end

-- 今の枠と顔の大きさ。タッチの配置では狭く高い枠にする
local function frameSize(): FrameSize
	return if isTouchPlacement() then TOUCH_SIZE else NORMAL_SIZE
end

-- 枠の大きさと位置と倍率を決める。タッチの配置では TouchLayout が決めた位置（設計の大きさに戦闘の画面の倍率を掛ける）と
-- 倍率（読める下限で止めた倍率）、そうでなければ左下の HUD の上に縮めずに出す
local function place(gui: Gui)
	local size = frameSize()
	gui.panel.Size = UDim2.fromOffset(size.width, size.height)
	local placement = Ui.touchLayout().placement
	local lift = Ui.hudLift()
	if isTouchPlacement() and placement then
		gui.panel.AnchorPoint = Vector2.zero
		gui.panel.Position =
			UDim2.fromOffset(placement.serifu.x * placement.scale, (placement.serifu.y - lift) * placement.scale)
		gui.scaler.Scale = placement.serifuScale
	else
		gui.panel.AnchorPoint = Vector2.new(0, 1)
		gui.panel.Position = UDim2.new(0, MARGIN, 1, -(BOTTOM + lift))
		gui.scaler.Scale = 1
	end
end

-- 台詞が枠に収まる文字の大きさ
local function fitTextSize(text: string, width: number, height: number): number
	local size = TEXT_SIZE_MAX
	while size > TEXT_SIZE_MIN do
		local bounds = TextService:GetTextSize(text, size, Ui.Font.Body, Vector2.new(width, math.huge))
		if bounds.Y <= height then
			break
		end
		size -= 1
	end
	return size
end

local function display(gui: Gui, line: Line)
	local size = frameSize()
	local character = Characters.get(line.speaker)
	local image = KaoGraphic.imageOf(line.speaker, line.hyojo)
	local left = if image then PADDING * 2 + size.face else PADDING * 2
	gui.face.Visible = image ~= nil
	gui.face.Image = image or ""
	gui.face.Size = UDim2.fromOffset(size.face, size.face)
	gui.name.Text = if line.name then line.name elseif character then character.displayName else line.speaker
	gui.name.Position = UDim2.fromOffset(left, PADDING)
	gui.name.Size = UDim2.fromOffset(size.width - left - PADDING * 2, NAME_HEIGHT)
	local textWidth = size.width - left - PADDING * 2
	local textHeight = size.height - NAME_HEIGHT - PADDING * 3
	gui.text.Position = UDim2.fromOffset(left, PADDING + NAME_HEIGHT + 2)
	gui.text.Size = UDim2.fromOffset(textWidth, textHeight)
	gui.text.TextSize = fitTextSize(line.text, textWidth, textHeight)
	gui.text.Text = line.text
	gui.screen.Enabled = true
end

function SerifuController.start()
	local gui = buildGui()
	local queue = Serifu.newBattleQueue() :: Serifu.BattleQueue<Line>
	-- 出している台詞
	local current: Line? = nil
	-- 最後に届いた PartyState のフェーズ
	local initial = PartyClient.get()
	local phase: RemoteSchema.Phase? = if initial then initial.phase else nil

	-- 倒れた本人の台詞の整理で外した数を足す
	local function addSeiri(count: number)
		if count > 0 then
			gui.screen:SetAttribute("SeiriKazu", (gui.screen:GetAttribute("SeiriKazu") :: number? or 0) + count)
		end
	end

	-- 順番待ちの台詞を順に出す。generation は始めたときの順番待ちの番号
	local function showAll(generation: number)
		while true do
			local line, kireta = TaihiSerifu.tsugi(queue, generation, os.clock())
			addSeiri(kireta)
			if not line then
				break
			end
			current = line
			display(gui, line)
			task.wait(Serifu.battleTime(line.text, #queue.items))
		end
		-- 待っている間に捨てられていたら、枠に触らない（捨てたときに隠した。次の台詞は新しい処理が出している）
		if Serifu.isCurrent(queue, generation) then
			current = nil
			gui.screen.Enabled = false
		end
	end

	-- 出している1本と順番待ちを捨てて枠を隠す
	local function discard()
		local count = Serifu.discard(queue) + (if current then 1 else 0)
		current = nil
		gui.screen.Enabled = false
		if count > 0 then
			gui.screen:SetAttribute("SaigoSuteKazu", count)
			gui.screen:SetAttribute("SuteKaisu", (gui.screen:GetAttribute("SuteKaisu") :: number? or 0) + 1)
		end
	end

	-- 戦闘のフェーズを離れたら、戦闘中の台詞を次の画面へ持ち越さない
	PartyClient.changed:Connect(function(state: RemoteSchema.PartyState)
		local before = phase
		phase = state.phase
		if Serifu.leftBattle(before, phase) then
			discard()
		end
	end)

	-- タッチの配置が変わったら置き直し、出している台詞は新しい枠の大きさで出し直す
	Ui.onTouchLayoutChanged(function()
		place(gui)
		local line = current
		if line then
			display(gui, line)
		end
	end)
	-- 再出撃の保護の表示で左下の HUD が上へ伸びたら、その上へ置き直す（枠の大きさは変わらない）
	Ui.onHudLiftChanged(function()
		place(gui)
	end)
	place(gui)

	-- 見せておく時間の値の組（窓口の SetSerifuJikan が workspace の Attribute に書く。会話窓の時間も同じ Serifu が決める）
	local function yomuJikan()
		Serifu.kirikae(workspace:GetAttribute(Serifu.JIKAN_ATTRIBUTE))
	end
	workspace:GetAttributeChangedSignal(Serifu.JIKAN_ATTRIBUTE):Connect(yomuJikan)
	yomuJikan()

	local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("PlaySerifu") :: RemoteEvent
	remote.OnClientEvent:Connect(function(speaker: unknown, hyojo: unknown, serifuId: unknown, speakerName: unknown)
		if type(speaker) ~= "string" or type(serifuId) ~= "string" then
			return
		end
		if not table.find(RemoteSchema.hyojo, hyojo :: any) then
			return
		end
		local text = KaishiKaiwa.textOf(serifuId)
		if not text then
			warn(
				`SerifuController: 台詞 {serifuId} は Serifu.luau の表にもイベントシーンの台本にも無い`
			)
			return
		end
		local line: Line = {
			speaker = speaker,
			name = if type(speakerName) == "string" and speakerName ~= "" then speakerName else nil,
			hyojo = hyojo :: RemoteSchema.Hyojo,
			id = serifuId,
			text = text,
			at = os.clock(),
		}
		local generation, removed = TaihiSerifu.ireru(queue, line)
		addSeiri(removed)
		if generation then
			task.spawn(showAll, generation)
		end
	end)
end

return SerifuController
