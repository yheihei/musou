--!strict
-- 戦闘の HUD の共通の意匠（#182）。暗い半透明の細い帯・薄い金属の縁・斜めの切り込みと、白から薄い金へ移る太字の文字を作る。
-- 全部の枠を同じ太さと丸みで囲まず、主な情報（撃破・体力）と補助の情報で線と面積を変えられるよう、太さと透明度は呼ぶ側が渡す。
-- 色は、文字は白、金は成果と操作できるものの強調、琥珀は撃破の光と斜めの下線に使う。体力の危険の赤（Ui.Color.HealthLow）とは混ぜない。
-- 項目の名前（体力・奥義の見出し）は、値より弱く出すため金属の色（Color.Kinzoku）の字にする。
-- 枠と帯の内側の余白と項目の間は、HUD の間隔の決まり（ReplicatedStorage.Shared.HudKankaku。上部の戦況の並べ方を Lune で
-- 確かめるため共有の場所に置く）にそろえる。
-- 新しい画像の素材は使わず、Frame・UIGradient・UIStroke と傾けた線（Rotation）だけで描く

local Ui = require(script.Parent.Ui)

local HudIsho = {}

HudIsho.Color = {
	-- 墨。帯と枠の地
	Sumi = Color3.fromRGB(16, 13, 10),
	-- 薄い金属の縁
	Kinzoku = Color3.fromRGB(214, 204, 178),
	-- 薄い金。数字の下側と、撃破の見出しの文字
	UsuKin = Color3.fromRGB(255, 230, 168),
	-- 金。節目と金色の切り返し、「+N」
	Kin = Color3.fromRGB(255, 200, 80),
	-- 琥珀。撃破の光と斜めの下線
	Kohaku = Color3.fromRGB(255, 168, 56),
	-- 数字の暗い縁取り
	Rinkaku = Color3.fromRGB(18, 12, 6),
	-- 朱。連続撃破の 10 体からの短い斬線だけに使う（#182 の PM判断 10/21 20:52。体力の危険の赤より橙へ寄せ、面では使わない）
	Shu = Color3.fromRGB(240, 96, 32),
	-- 軍の名前の文字。暗い地の上で読める、軍の色を薄めた色（固定札の2行目。A「墨斬り」の見本の味方・敵の文字の色）
	MikataMoji = Color3.fromRGB(207, 224, 248),
	TekiMoji = Color3.fromRGB(255, 179, 166),
	-- 孤立の文字（固定札の2行目。見本の「孤立」の札の文字の色）
	KoritsuMoji = Color3.fromRGB(255, 156, 140),
	-- 危険の体力の数の文字（左下の体力の数。見本の A の苦戦の体力の数と同じ、暗い地の上で読める薄い赤）
	KikenMoji = Color3.fromRGB(255, 156, 140),
}

-- 帯の薄れる向き。Left は左へ、Right は右へ薄れる。None は薄れない
export type Fade = "Left" | "Right" | "None"

-- 0 から 1 へ値が移る NumberSequence。points は { 時刻, 値 } を時刻の順に並べたもの（最初は 0、最後は 1 の時刻）
function HudIsho.sequence(points: { { number } }): NumberSequence
	local keypoints = {}
	for _, point in points do
		table.insert(keypoints, NumberSequenceKeypoint.new(point[1], point[2]))
	end
	return NumberSequence.new(keypoints)
end

-- 帯の薄れ方（UIGradient の Transparency）。fade の側を透明に、反対の側を濃くする
local function fadeOf(fade: Fade): NumberSequence
	if fade == "Left" then
		return HudIsho.sequence({ { 0, 1 }, { 0.32, 0.45 }, { 1, 0 } })
	elseif fade == "Right" then
		return HudIsho.sequence({ { 0, 0 }, { 0.68, 0.45 }, { 1, 1 } })
	end
	return HudIsho.sequence({ { 0, 0 }, { 1, 0 } })
end

-- 暗い半透明の帯。props で位置と大きさを決め、transparency は地の透明度。fade の側へ薄れて、四角い箱に見せない
function HudIsho.obi(props: { [string]: any }, transparency: number, fade: Fade): Frame
	local base: { [string]: any } = {
		BackgroundColor3 = HudIsho.Color.Sumi,
		BackgroundTransparency = transparency,
		BorderSizePixel = 0,
		Active = false,
	}
	for key, value in props do
		base[key] = value
	end
	return Ui.create("Frame", base, {
		Ui.create("UIGradient", { Name = "Fade", Transparency = fadeOf(fade) }),
	})
end

-- 薄い金属の縁（UIStroke）。左上から光が当たったように、左上を明るく右下を沈ませる
function HudIsho.fuchi(thickness: number, transparency: number?): UIStroke
	return Ui.create("UIStroke", {
		Name = "Fuchi",
		Color = HudIsho.Color.Kinzoku,
		Thickness = thickness,
		Transparency = transparency or 0.25,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, {
		Ui.create("UIGradient", {
			Rotation = 35,
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 248, 225)),
				ColorSequenceKeypoint.new(0.5, HudIsho.Color.Kinzoku),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(120, 108, 84)),
			}),
		}),
	})
end

-- 斜めの切り込み（細い線を rotation 度だけ傾けたもの）。props で中心の位置（AnchorPoint は真ん中）と大きさを決める。
-- fade の側へ薄れる
function HudIsho.kirikomi(props: { [string]: any }, color: Color3, rotation: number, fade: Fade): Frame
	local base: { [string]: any } = {
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = color,
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		Rotation = rotation,
		Active = false,
	}
	for key, value in props do
		base[key] = value
	end
	local sequence = if fade == "Left"
		then HudIsho.sequence({ { 0, 1 }, { 0.3, 0.15 }, { 1, 0 } })
		elseif fade == "Right" then HudIsho.sequence({ { 0, 0 }, { 0.7, 0.15 }, { 1, 1 } })
		else HudIsho.sequence({ { 0, 0 }, { 1, 0 } })
	return Ui.create("Frame", base, {
		Ui.create("UIGradient", { Name = "Fade", Transparency = sequence }),
	})
end

-- 文字の暗い縁取り（文字の縁の UIStroke）。消すときは文字と一緒に Transparency を上げる
function HudIsho.rinkaku(label: TextLabel, thickness: number): UIStroke
	label.TextStrokeTransparency = 1
	return Ui.create("UIStroke", {
		Name = "Rinkaku",
		Color = HudIsho.Color.Rinkaku,
		Thickness = thickness,
		Transparency = 0.05,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual,
		Parent = label,
	})
end

-- 太字の数字と見出しの見た目。文字を上の白から下の color（省くと薄い金）へ移し、暗い縁取りを付ける。縁取りを返す
function HudIsho.kinMoji(label: TextLabel, strokeThickness: number, color: Color3?): UIStroke
	label.TextColor3 = Color3.new(1, 1, 1)
	Ui.create("UIGradient", {
		Name = "Kin",
		Rotation = 90,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
			ColorSequenceKeypoint.new(0.45, Color3.new(1, 1, 1)),
			ColorSequenceKeypoint.new(1, color or HudIsho.Color.UsuKin),
		}),
		Parent = label,
	})
	return HudIsho.rinkaku(label, strokeThickness)
end

-- 一時の知らせ（戦闘中の台詞・秘計の知らせ・再出撃の保護の表示）の枠（#182 の HUD 監査の 17）。墨の地・角の丸み・薄い金属の
-- 縁にして、古い意匠（灰色の地・金の縁・角の丸み 8）を戦闘の画面に残さない（左下の体力の枠は、#182 の PM判断 2026-10-22 18:46
-- から縁の無い右へ薄れる帯。TairyokuWaku）。大きさと位置と中の並べ方は呼ぶ側が決める。
-- 拠点と秘計の地点の名札と、中にいる拠点の固定札（#180。LabelSentakuController）も同じ枠にし、軍の色は縁でなく、秘計の
-- 知らせと同じく左端の縦の帯で示す（PM判断 10/21 11:50）
HudIsho.Shirase = {
	-- 地の透明度（左下の体力の枠の一番濃い所と同じ）
	Transparency = 0.3,
	-- 角の丸みと縁の太さ（ピクセル）
	Corner = 4,
	Fuchi = 1,
}

-- 一時の知らせと名札・固定札の枠。props で名前・位置・大きさなどを決め、children を角の丸みと縁の後に入れる
function HudIsho.shirase(props: { [string]: any }, children: { Instance }?): Frame
	local base: { [string]: any } = {
		BackgroundColor3 = HudIsho.Color.Sumi,
		BackgroundTransparency = HudIsho.Shirase.Transparency,
		BorderSizePixel = 0,
	}
	for key, value in props do
		base[key] = value
	end
	local list: { Instance } = {
		Ui.create("UICorner", { CornerRadius = UDim.new(0, HudIsho.Shirase.Corner) }),
		HudIsho.fuchi(HudIsho.Shirase.Fuchi),
	}
	for _, child in children or {} do
		table.insert(list, child)
	end
	return Ui.create("Frame", base, list)
end

-- 一時の知らせの枠 panel（shirase で作った枠）を帯の見た目にする（#182 の PM判断 2026-11-28。PC で知らせの並びを自キャラの
-- 足元の会話の帯の場所に積む間の札）。四角い縁を出さず、地を右へ薄れさせ（左下の体力の枠と同じ向き）、上の縁に右へ薄れる
-- 細い金属の線を引く。左端の軍の色の帯と、中の文字はそのまま
function HudIsho.obiNiSuru(panel: Frame)
	local fuchi = panel:FindFirstChild("Fuchi")
	if fuchi and fuchi:IsA("UIStroke") then
		fuchi.Enabled = false
	end
	local usure = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.6, 0),
		NumberSequenceKeypoint.new(1, 1),
	})
	Ui.create("UIGradient", { Name = "ObiUsure", Transparency = usure, Parent = panel })
	Ui.create("Frame", {
		Name = "ObiSen",
		Size = UDim2.new(1, 0, 0, 1),
		BackgroundColor3 = HudIsho.Color.Kinzoku,
		BackgroundTransparency = 0.15,
		BorderSizePixel = 0,
		Parent = panel,
	}, {
		Ui.create("UIGradient", { Transparency = usure }),
	})
end

-- ここから、使えるものと空・使えないものの塗り分けと、秘計の枚とスマホの操作ボタンの地と縁（#182・#178 の PM判断
-- 10/21 09:50。HUD の監査の 8・14）。
-- 使える奥義のストックの丸・タッチの奥義のボタンの札・満タンの奥義ゲージは金の系統で塗り、空のストックの丸と 0 本の札は
-- 塗らずに弱い金属の色の縁と数字にする（使えるかの判断は ReplicatedStorage.Shared.OugiHyoji）。体力の危険の赤
-- （Ui.Color.HealthLow）と、ためている途中の奥義ゲージの橙（Ui.Color.Gauge）とは別の系統にする。
-- 色だけに頼らないよう、丸は塗るか縁だけかで、札は本数の数字でも見分ける

-- 弱い金属の色。空・使えないものの縁と文字
HudIsho.NibuKinzoku = Color3.fromRGB(132, 124, 106)

-- 丸と札の塗りの組。地の色と透明度、縁の色、札の数字の色
export type JotaiIro = {
	nuri: Color3,
	nuriTransparency: number,
	fuchi: Color3,
	moji: Color3,
}

-- 使える（OugiHyoji の Tsukaeru）なら金の地に薄い金の縁と墨の数字、使えない（Tsukaenai）なら墨の薄い地に弱い金属の縁と数字
function HudIsho.jotaiIroOf(tsukaeru: boolean): JotaiIro
	if tsukaeru then
		return {
			nuri = HudIsho.Color.Kin,
			nuriTransparency = 0,
			fuchi = HudIsho.Color.UsuKin,
			moji = HudIsho.Color.Sumi,
		}
	end
	return {
		nuri = HudIsho.Color.Sumi,
		nuriTransparency = 0.45,
		fuchi = HudIsho.NibuKinzoku,
		moji = HudIsho.NibuKinzoku,
	}
end

-- 秘計の枚とスマホの操作ボタンの地と縁（HUD の監査の 14）。PC の秘計の枚（HUDController）と、スマホの秘計の枚と操作ボタン
-- （TouchControlsController）を同じ見た目にする。地は墨（Color.Sumi）、縁は薄い金属（fuchi）で、使えないもの（使用済みの
-- 秘計・ストックの無い奥義）は地と縁を薄くする。Chi と Fuchi は地と縁の透明度、Kado は四角い枚の角の丸み（ピクセル）、
-- SenKatamuki は使用済みの枚を斜めに切る線の傾き（度）
HudIsho.Mai = {
	Chi = 0.3,
	ChiTsukaenai = 0.72,
	Fuchi = 0.25,
	FuchiTsukaenai = 0.7,
	Kado = 4,
	SenKatamuki = -14,
}

return HudIsho
