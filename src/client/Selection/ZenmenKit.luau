--!strict
-- 出撃前の画面の全画面の配置（#185。Selection/Zenmen）の欄に共通する型と部品。
-- 状態は文字で書かず、顔・空き枠・枠の色・印で見せる（本人 2026-11-13「未選択ってテキスト。なくしてほしい」
-- 「選択中の文字はなくしてほしい」）。

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")

local SentakuZenmen = require(ReplicatedStorage.Shared.SentakuZenmen)
local SectionKit = require(script.Parent.SectionKit)
local Ui = require(script.Parent.Parent.Ui)

local ZenmenKit = {}

-- 全画面の配置の欄。配置の型（3 列かタブか）が決まったら haichi で中の大きさを合わせる
export type Bubun = SectionKit.Section & {
	haichi: (kata: SentakuZenmen.Kata) -> (),
}

-- 暗くした文字の色
ZenmenKit.USUI = Ui.Color.Disabled:Lerp(Ui.Color.Text, 0.5)
-- 選んだ印の中の線の色（金の上の墨）
local MARK_SUMI = Color3.fromRGB(28, 22, 8)

-- 欄の見出しの行。左に見出し、右に数（無ければ空）。高さと文字の大きさは midashiHaichi が決める
function ZenmenKit.midashi(key: string): (Frame, TextLabel, TextLabel)
	local title = Ui.text({
		Name = "Title",
		Size = UDim2.fromScale(1, 1),
		Font = Ui.Font.Heavy,
		TextSize = Ui.TextSize.Large,
		TextColor3 = Ui.Color.Accent,
		MojiKey = key,
	})
	local side = Ui.text({
		Name = "Side",
		Size = UDim2.fromScale(1, 1),
		Font = Ui.Font.Heavy,
		TextSize = Ui.TextSize.Large,
		TextColor3 = Ui.Color.Accent,
		TextXAlignment = Enum.TextXAlignment.Right,
		Text = "",
	})
	local row = Ui.create("Frame", {
		Name = "Midashi",
		Size = UDim2.new(1, 0, 0, 44),
		BackgroundTransparency = 1,
	}, { title, side })
	return row :: Frame, title, side
end

-- 見出しの行の高さ。3 列は右上の × と同じ高さ、タブは詰める
function ZenmenKit.midashiTakasa(kata: SentakuZenmen.Kata): number
	return SentakuZenmen.MIDASHI[kata]
end

function ZenmenKit.midashiHaichi(row: Frame, kata: SentakuZenmen.Kata)
	row.Size = UDim2.new(1, 0, 0, ZenmenKit.midashiTakasa(kata))
	for _, child in row:GetChildren() do
		if child:IsA("TextLabel") then
			child.TextSize = if kata == "Pc" then Ui.TextSize.Large else Ui.TextSize.Body
		end
	end
end

-- 選んだ印（金の丸に墨のチェック）。文字の「選択中」の代わり。出すときに Visible を true にする
function ZenmenKit.mark(): Frame
	local function sen(x: number, y: number, nagasa: number, muki: number): Frame
		return Ui.create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(x, y),
			Size = UDim2.fromOffset(3, nagasa),
			Rotation = muki,
			BackgroundColor3 = MARK_SUMI,
			BorderSizePixel = 0,
		})
	end
	return Ui.create("Frame", {
		Name = "Mark",
		Size = UDim2.fromOffset(26, 26),
		BackgroundColor3 = Ui.Color.Selected,
		BorderSizePixel = 0,
		Visible = false,
	}, {
		Ui.create("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
		sen(9, 15, 8, -45),
		sen(16, 12, 14, 45),
	})
end

-- 錠の印（未開放・未習得）。18 × 20
function ZenmenKit.jo(color: Color3): Frame
	return Ui.create("Frame", {
		Name = "Jo",
		Size = UDim2.fromOffset(18, 20),
		BackgroundTransparency = 1,
	}, {
		Ui.create("Frame", {
			Name = "Tsuru",
			Position = UDim2.fromOffset(4, 1),
			Size = UDim2.fromOffset(10, 14),
			BackgroundTransparency = 1,
		}, {
			Ui.create("UICorner", { CornerRadius = UDim.new(0, 5) }),
			Ui.create("UIStroke", { Color = color, Thickness = 2 }),
		}),
		Ui.create("Frame", {
			Name = "Do",
			ZIndex = 2,
			Position = UDim2.fromOffset(1, 9),
			Size = UDim2.fromOffset(16, 11),
			BackgroundColor3 = color,
			BorderSizePixel = 0,
		}, {
			Ui.create("UICorner", { CornerRadius = UDim.new(0, 2) }),
		}),
	})
end

-- 中身の無い枠（まだ選んでいない顔、空いた席）。薄い線だけで、塗らない
function ZenmenKit.akiwaku(name: string, kado: number): (Frame, UIStroke)
	local stroke: UIStroke = Ui.create("UIStroke", {
		Color = Ui.Color.Accent,
		Thickness = 1,
		Transparency = 0.5,
	})
	local frame = Ui.create("Frame", {
		Name = name,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
	}, {
		Ui.create("UICorner", { CornerRadius = UDim.new(0, kado) }),
		stroke,
	})
	return frame :: Frame, stroke
end

-- 顔。公式原画の正方形をそのまま出す（切り抜かない、角を丸めない）。image が無ければ空き枠を見せる
export type Kao = {
	frame: Frame,
	set: (image: string?) -> (),
	-- 選べないキャラクターの顔を暗くする
	kurai: (value: boolean) -> (),
}

function ZenmenKit.kao(name: string): Kao
	local aki = ZenmenKit.akiwaku("Aki", 8)
	aki.Size = UDim2.fromScale(1, 1)
	local image: ImageLabel = Ui.create("ImageLabel", {
		Name = "E",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ScaleType = Enum.ScaleType.Stretch,
		Image = "",
		Visible = false,
	})
	local frame = Ui.create("Frame", {
		Name = name,
		BackgroundTransparency = 1,
	}, { aki, image })
	return {
		frame = frame :: Frame,
		set = function(value: string?)
			image.Image = value or ""
			image.Visible = value ~= nil
			aki.Visible = value == nil
			frame:SetAttribute("Aki", value == nil)
		end,
		kurai = function(value: boolean)
			image.ImageTransparency = if value then 0.65 else 0
		end,
	}
end

-- 部品を、基準の大きさの場所と大きさ（SentakuZenmen.Rect）に置く
function ZenmenKit.oku(object: GuiObject, rect: SentakuZenmen.Rect)
	object.Position = UDim2.fromOffset(rect.x, rect.y)
	object.Size = UDim2.fromOffset(rect.width, rect.height)
end

-- 文字の幅（基準の大きさのピクセル）。UIScale の下でも縮める前の値で並べるために、AutomaticSize を使わずに測る
function ZenmenKit.mojiHaba(text: string, size: number, font: Enum.Font): number
	return math.ceil(TextService:GetTextSize(text, size, font, Vector2.new(4096, 4096)).X) + 2
end

return ZenmenKit
