--!strict
-- 画面を覆う黒い幕（見出しと状態の 1 行と動く 3 つの点）の部品。サーバーを移る間の覆い（IdoClient。#187）と、
-- 戦場へ出るときの暗転（AntenClient。#352）が同じ形で作る（覆いの下に暗転を重ねても、覆いが外れたときに文字が動かない）。
-- いつ出すか・何を書くかは使う側が決める

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Ui = require(script.Parent.Ui)

local KuroMaku = {}

export type Maku = {
	screen: ScreenGui,
	maku: Frame,
	midashi: TextLabel,
	jotai: TextLabel,
	ten: { Frame },
}

-- 点の大きさと間（ピクセル）
local TEN = 10
local TEN_AIDA = 16

-- 状態の 1 行の文字の透明度
KuroMaku.JOTAI_TOMEI = 0.25

-- 幕の部品を作る。parent が nil なら、どこにも置かない（Roblox の移動画面に引き継ぐ絵）。
-- name は ScreenGui の名前、layer は重なり順（Ui.Layer の値）
function KuroMaku.build(parent: Instance?, name: string, layer: number, midashi: string, jotai: string): Maku
	local ten: { Frame } = {}
	for index = 1, 3 do
		ten[index] = Ui.create("Frame", {
			Size = UDim2.fromOffset(TEN, TEN),
			Position = UDim2.fromOffset((index - 1) * (TEN + TEN_AIDA), 0),
			BackgroundColor3 = Ui.Color.Accent,
			BackgroundTransparency = 0.4,
			BorderSizePixel = 0,
		}, { Ui.create("UICorner", { CornerRadius = UDim.new(1, 0) }) })
	end
	local midashiLabel: TextLabel = Ui.create("TextLabel", {
		LayoutOrder = 1,
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Font = Ui.Font.Bold,
		TextSize = Ui.TextSize.Large,
		TextColor3 = Ui.Color.Text,
		TextWrapped = true,
		Text = midashi,
	})
	local jotaiLabel: TextLabel = Ui.create("TextLabel", {
		LayoutOrder = 3,
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Font = Ui.Font.Body,
		TextSize = Ui.TextSize.Body,
		TextColor3 = Ui.Color.Text,
		TextTransparency = KuroMaku.JOTAI_TOMEI,
		TextWrapped = true,
		Text = jotai,
	})
	local maku: Frame = Ui.create("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BorderSizePixel = 0,
		-- 下の画面のボタンを押させない
		Active = true,
	}, {
		Ui.create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.86, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
		}, {
			Ui.create("UIListLayout", {
				FillDirection = Enum.FillDirection.Vertical,
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(0, 14),
			}),
			midashiLabel,
			Ui.create("Frame", {
				LayoutOrder = 2,
				Size = UDim2.fromOffset(TEN * 3 + TEN_AIDA * 2, TEN),
				BackgroundTransparency = 1,
			}, ten),
			jotaiLabel,
		}),
	})
	local screen: ScreenGui = Ui.create("ScreenGui", {
		Name = name,
		DisplayOrder = layer,
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, { maku })
	screen.Parent = parent
	return { screen = screen, maku = maku, midashi = midashiLabel, jotai = jotaiLabel, ten = ten }
end

-- index 番目の点の、時刻 now（os.clock）の透明度。3 つの点が順に明るくなる（1 巡りは Config.luau の Ido 節の TenShuki 秒）
function KuroMaku.tenTomei(index: number, now: number): number
	local iso = (now / Config.Ido.TenShuki - (index - 1) / 3) % 1
	return 0.15 + 0.7 * math.abs(iso * 2 - 1)
end

return KuroMaku
