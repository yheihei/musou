--!strict
-- ミニマップ。画面の右上に、出撃したステージの区画を北を上にして描き、支配エリア・兵站線・拠点と本陣・部隊・上忍と首領・
-- 自分と仲間の位置と向きを出す。範囲は workspace の Attribute の MinimapCenter・MinimapSize、仲間の位置と向きは
-- Player の Attribute の MinimapPosition・MinimapFacing（どちらもサーバーの MinimapService が書く）、自分の位置と向きは
-- 自分のキャラクターから読む。戦場の様子は ReplicatedStorage の次の Configuration の Attribute から読む。
--
-- | 描くもの | 読むところ | 読む Attribute |
-- |---|---|---|
-- | 支配エリア | ReplicatedStorage.ShihaiArea の拠点ごと | Gun・Position・Radius |
-- | 兵站線とつながり | ReplicatedStorage.Tsunagari のつながりごと | KyotenA・KyotenB・Heitansen・BlockedMikatagun・BlockedTekigun・KeiyutenCount・Keiyuten1… |
-- | 拠点と本陣 | ReplicatedStorage.Kyoten の拠点ごと | Gun・Honjin・Position・Size・Koritsu・NeverIsolated |
-- | 部隊 | ReplicatedStorage.Butai の部隊ごと | Gun・Position・Kosen・Fukuhei・Jotai・Muki・Kusen |
-- | 部隊の詳細 | ReplicatedStorage.Butai の見ている味方部隊と交戦の相手 | DisplayName・Jotai・Junban・Ikisaki・Geigeki・Heisu・KosenHeisu・Kusen・KosenOwari・Shiki・Jonin・Riyu・Mokuhyo・Gundan・GundanYobihei・GundanJotai・GundanRiyu・GundanChudan・GundanSaki |
-- | 部隊を失った上忍の詳細 | ReplicatedStorage.Jonin の見ている上忍 | DisplayName・Jotai・Riyu・Ikisaki・Health・MaxHealth・Gundan・GundanYobihei・GundanJotai・GundanRiyu・GundanChudan・GundanSaki |
-- | 詳細の見出しの所在 | ReplicatedStorage.Kyoten の拠点ごと | DisplayName・Position・Size・Yaw |
-- | 上忍と首領 | ReplicatedStorage.Jonin のキャラクターごと | Gun・Position・Shuryo・Health・MaxHealth・Butai |
--
-- 計算は ReplicatedStorage.Shared.Minimap、部隊の状態の文は ReplicatedStorage.Shared.ButaiJotai、大きさは Ui.Minimap、
-- 描き直す間隔と苦戦・見ている味方部隊の値は Config.luau の Minimap 節にある。
--
-- - 出すのは戦闘のフェーズの出撃メンバーだけ（画面上部の戦況と同じ条件。BattleStatus.isVisible）。
--   ロビー・イベントシーン・リザルトのフェーズと、待機中の人と、イベントシーンの再生中には出さない
-- - 画面上部の戦況の下に置く（Ui.Minimap）。出している間は、右上に重なる Roblox 標準のプレイヤー一覧を消し、
--   隠したら戻す。隠すときに描いた中身を片付け、次のステージで前の見た目を使い回さない
-- - タッチの配置（スマホの戦闘の操作ボタンを出している間）では、画面の大きさに合わせて枠ごと縮める（Ui.fitTouchLayout）
-- - 背景は単色で、区画の範囲を少し明るい色で塗る。北の印を上端に出す
-- - 支配エリアは軍の色の薄い円で塗る。兵站線が切れて孤立した拠点の円は消える（支配エリアが縮む）
-- - つながりは経由点をたどる線で、入っている兵站線の軍の色、どちらにも入っていなければ灰色で引く。
--   落石で塞がれたつながりは薄くする
-- - 拠点は範囲の大きさの四角を軍の色で塗る。本陣は白い縁と「本」、兵糧庫は「糧」の字で見分ける。
--   孤立した拠点は薄く塗って「孤」の字を出す。制圧されたら次に描き直すときに色が変わる
-- - 部隊は軍の色の小さな点で描き、状態（#119。サーバーが ButaiJotai で決める）を色だけでなく形でも見分けさせる。
--   進軍は向かう先（Muki）へ向けた三角を点の前に、交戦は黄色い×と黄色い縁、待機は点だけ。
--   味方軍の苦戦は、赤い丸の「!」を添え、縁を Config.luau の Minimap 節の KusenBlink 秒ごとに赤と黄色で切り替える。
--   倒れていない上忍に率いられた部隊は上忍の丸が上に重なるので、三角・×・「!」・輪を丸の外まで出す。
--   部隊のデータから描き、下忍の個体は見ない。潜んでいる伏兵部隊は、味方軍のものだけ薄く出し、敵軍のものは出さない
-- - 上忍と首領は軍の色の丸に頭文字（Characters.initialOf）を添える。首領は大きく、率いる部隊が交戦中なら黄色い縁、
--   率いる味方部隊が苦戦していれば部隊と同じく赤と黄色に切り替わる縁にする。倒れた上忍は出さない
-- - 自分は黄色の大きい丸、仲間は白い丸で、どちらも向きを示す針を付ける。範囲の外にいる仲間は地図の縁に出す
-- - 見ている味方部隊を白い輪で囲み、その1部隊だけの詳細（見出し「◆ 注目中 ・ 所在」・部隊名と札・状態と行き先か交戦の相手・
--   兵数・士気と率いる上忍の体力。文は ButaiJotai.shosaiOf、所在は Minimap.shozaiOf）をミニマップの下に出す。
--   輪の上と、ワールドの対象の上（地面から ChumokuMarkHeight の高さ）にも、見出しと同じ「◆」を出す（#119。色だけに頼らない）。
--   部隊を失って生き残った味方の上忍も見ている対象の候補にし、上忍の丸を同じ輪で囲んで、上忍の動き・理由・行き先と体力を
--   詳細に出す（ButaiJotai.joninShosaiOf。動きと理由はサーバーが #102 の判断で上忍の Attribute に書く）。見ている味方部隊は、自分のキャラクターの位置から
--   測ったカメラの向きの先の味方部隊（Minimap.chumokuKohoOf・nextChumoku。キャラクターのそばの部隊は向きの候補にしない）で、
--   向きの先にいない間は前の部隊のまま。まだ選んでいないか前の部隊がいなくなったら、自分に一番近い味方部隊にする。
--   窓口の SetChumoku で Player の Attribute の MinimapChumoku に部隊 ID があれば、その部隊にする（確認用）。
--   味方部隊がいなければ詳細を出さない
-- - 軍団の帳簿（#181）が有効な戦闘では、見ている部隊・上忍の軍団の予備兵を兵数の行に「兵 30 ・ 予備 60」と添え、健在でない
--   軍団の状態（帰還・帰還不能・再編中・防備・再編中断・再起待ち・退場）を名前の行の札に、苦戦（赤）と交戦終了（灰色）と別の色
--   （鋼の青）で出す。上忍の率いない部隊には上忍の状態（再起待ち・退場）の札だけを出し、上忍と上忍が率いる部隊の2行目は、
--   再編中・再編中断の実際の状態（再編先、中断の理由と選び直した先か待つ理由）で書く（ButaiJotai.shosaiOf。Gundan の Attribute が
--   無い戦いでは今までどおり）。画面上部の両軍の総兵力とは別の行と言葉で読み分ける
-- - ミニマップと詳細は、#182 の共通の意匠の薄い金属の縁（HudIsho.fuchi）と同じ地の色・丸みで、同じ縦の系統にそろえる
-- - タッチの配置では、詳細をミニマップの左の秘計の知らせの並びの下に、読める大きさで出す（Ui.touchLayout の placement の
--   butaiShosai と butaiShosaiScale）。ボタンや台詞と重なる画面（TouchLayout が置けないとした画面）では出さない
-- - タッチの配置でない画面（PC）では、詳細をミニマップの下に縮めずに出す。右下の秘計の枚・撃破数や左下の部品と重なる
--   高さの足りない窓（TouchLayout.pcButaiShosaiOf が置けないとした窓。秘計を持ち込んでいれば高さ 552 ピクセルより低い窓）では
--   出さない。どちらでも、ミニマップの部隊の状態の印と見ている味方部隊の輪は出したまま
-- - 出している間は Config.luau の Minimap 節の UpdateInterval ごとに描き直す
-- - テストプレイでの確認用に、PlayerGui.Minimap.Panel.Map の下の層（ShihaiArea・Tsunagari・Kyoten・Butai・Jonin・Members）の
--   Frame（名前は拠点 ID・つながりのキー・部隊 ID・キャラクター ID・プレイヤー名）の Position・BackgroundColor3 で読める。
--   部隊の Frame の下の Arrow（進軍の三角）・Cross（交戦の×）・Alert（苦戦の「!」）・Ring（見ている味方部隊の輪）の Visible と、
--   PlayerGui.Minimap.Shosai の Midashi・Butai・Fuda・Jotai・Heisu・Shiki の Text でも読める。ワールドの印は
--   workspace.ChumokuMejirushi（クライアントだけの部品）の Position と、子の BillboardGui の Mark の Enabled で読める

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")

local BattleStatus = require(ReplicatedStorage.Shared.BattleStatus)
local ButaiJotai = require(ReplicatedStorage.Shared.ButaiJotai)
local Characters = require(ReplicatedStorage.Shared.Characters)
local Colors = require(ReplicatedStorage.Shared.Colors)
local Config = require(ReplicatedStorage.Shared.Config)
local Gun = require(ReplicatedStorage.Shared.Gun)
local Hikei = require(ReplicatedStorage.Shared.Hikei)
local Minimap = require(ReplicatedStorage.Shared.Minimap)
local TouchLayout = require(ReplicatedStorage.Shared.TouchLayout)
local HudIsho = require(script.Parent.Parent.HudIsho)
local PartyClient = require(script.Parent.Parent.PartyClient)
local Ui = require(script.Parent.Parent.Ui)
local EventSceneController = require(script.Parent.EventSceneController)

local MinimapController = {}

local player = Players.LocalPlayer

-- 戦場の Attribute を置くフォルダ（ReplicatedStorage の下。各サービスの FOLDER）
local KYOTEN_FOLDER = "Kyoten"
local SHIHAI_AREA_FOLDER = "ShihaiArea"
local TSUNAGARI_FOLDER = "Tsunagari"
local BUTAI_FOLDER = "Butai"
local JONIN_FOLDER = "Jonin"
-- 枠の内側の余白と、地図の一辺（ピクセル）
local PADDING = 6
local MAP_SIZE = Ui.Minimap.Size - PADDING * 2
-- 拠点の四角の一辺の下限（ピクセル）
local KYOTEN_MIN = 8
-- 自分と仲間の丸の大きさと、向きの針の長さと太さ（ピクセル）
local SELF_DOT = 11
local MEMBER_DOT = 8
local NEEDLE_LENGTH = 10
local NEEDLE_WIDTH = 2
-- 部隊の点、上忍と首領の丸の大きさ、つながりの線の太さ（ピクセル）
local BUTAI_DOT = 6
local JONIN_DOT = 14
local SHURYO_DOT = 17
local LINE_WIDTH = 2
-- 部隊の状態の印（ピクセル）。進軍の三角の段（上から順の横幅。どの段も高さ ARROW_ROW）と、三角の中心を点の中心から
-- 前へ離す距離、交戦の×の長さと太さ、苦戦の「!」の丸の一辺と点の中心からのずれ、見ている味方部隊の輪の大きさ。
-- 倒れていない上忍に率いられた部隊（LARGE）は上忍の丸（JONIN_DOT）が上に重なるので、丸の外まで出す
local ARROW_ROWS = { 2, 4, 6, 8 }
local ARROW_ROW = 2
local ARROW_OFFSET = 8
local ARROW_OFFSET_LARGE = 12
local CROSS_LENGTH = 14
local CROSS_LENGTH_LARGE = 22
local CROSS_WIDTH = 2
local ALERT_SIZE = 11
local ALERT_OFFSET = 6
local ALERT_OFFSET_LARGE = 9
local RING_SIZE = 18
local RING_SIZE_LARGE = 26
-- 部隊を失った上忍の丸を囲む、見ている対象の輪の大きさ（ピクセル）
local RING_SIZE_JONIN = JONIN_DOT + 8
-- 見ている対象の印（#119）。ミニマップの輪の上・詳細の見出し・ワールドの対象の上に同じ字を出し、色だけに頼らずに対応させる。
-- 輪の上の印の大きさ、ワールドの印の大きさ（ピクセル）
local CHUMOKU_MARK = "◆"
local CHUMOKU_MARK_SIZE = 12
local WORLD_MARK_SIZE = 30
-- 見ている味方部隊の詳細の大きさと、ミニマップとの間、内側の余白、1行の高さ、札の幅（ピクセル）。
-- 大きさとミニマップとの間を変えたら ReplicatedStorage.Shared.TouchLayout の SHOSAI_WIDTH・SHOSAI_HEIGHT・SHOSAI_GAP も直す
local SHOSAI_WIDTH = Ui.Minimap.Size
-- 詳細の高さ。PC は見出し「◆ 注目中 ・ 所在」と4行、タッチの配置は見出しの行を出さずに4行（#119。タッチの配置の詳細の
-- 高さを変えると、#180 の固定札の置き場所が変わるため）。変えたら TouchLayout の SHOSAI_HEIGHT・PC_SHOSAI_HEIGHT も直す
local SHOSAI_HEIGHT = 76
local PC_SHOSAI_HEIGHT = 92
local SHOSAI_GAP = 6
local SHOSAI_PADDING = 6
local SHOSAI_ROW = 16
local FUDA_WIDTH = 64

local BACKGROUND_COLOR = Color3.fromRGB(18, 22, 20)
local FIELD_COLOR = Color3.fromRGB(56, 66, 52)
local SELF_COLOR = Ui.Color.Selected
local MEMBER_COLOR = Color3.new(1, 1, 1)
local OUTLINE_COLOR = Color3.new(0, 0, 0)
-- 交戦中の部隊と上忍の縁の色
local KOSEN_COLOR = Ui.Color.Selected
-- どちらの兵站線にも入っていないつながりの線の色
local NEUTRAL_LINE_COLOR = Color3.fromRGB(150, 150, 150)
-- 苦戦の印の色と、見ている味方部隊の輪の色
local KUSEN_COLOR = Ui.Color.HealthLow
local CHUMOKU_COLOR = Color3.new(1, 1, 1)
-- 進軍の三角を軍の色から白へ寄せる割合（同じ軍の色の拠点や線の上でも見えるように）
local ARROW_LIGHTEN = 0.35
-- 詳細の待機の文と、交戦終了の札の色
local TAIKI_TEXT_COLOR = Color3.fromRGB(200, 200, 200)
local OWARI_COLOR = Ui.Color.Disabled
-- 軍団の状態（帰還・再編中・再起待ちなど）の札の地の色。苦戦の赤・交戦終了の灰色と見分ける鋼の青
local GUNDAN_FUDA_COLOR = Color3.fromRGB(52, 86, 122)
-- ミニマップと詳細の縁（#182 の薄い金属の縁）の太さと透明度
local FUCHI_THICKNESS = 1
local FUCHI_TRANSPARENCY = 0.25
-- プレイヤーの軍。見ている味方部隊と苦戦の印は、この軍の部隊にだけ出す
local PLAYER_GUN: Gun.Gun = "Mikatagun"

-- 地図の層。後に並べたものほど上に重ねる
local LAYERS = { "Field", "ShihaiArea", "Tsunagari", "Kyoten", "Butai", "Jonin", "Members", "North" }
-- 描き直すたびに中身を作り直す層（北の印は作ったまま残す）
local DRAWN_LAYERS = { "Field", "ShihaiArea", "Tsunagari", "Kyoten", "Butai", "Jonin", "Members" }

-- 描くときの範囲。中心と縮尺
type View = {
	centerX: number,
	centerZ: number,
	scale: number,
}

-- 描き直すたびに部隊の Attribute から集める戦場の様子
type Jokyo = {
	-- 交戦中の部隊の ID
	kosen: { [string]: boolean },
	-- 苦戦している味方部隊の ID
	kusen: { [string]: boolean },
	-- 倒れていない上忍に率いられた部隊の ID（上忍の丸が上に重なるので、状態の印を丸の外まで出す）
	large: { [string]: boolean },
	-- 見ている味方部隊の ID。いなければ nil
	chumoku: string?,
	-- 苦戦の縁を赤くする間か（KusenBlink 秒ごとに切り替える）
	blink: boolean,
}

-- 見ている味方部隊の詳細の行
type Shosai = {
	panel: Frame,
	-- タッチの配置で縮める倍率
	scaler: UIScale,
	-- 1行目の見出し（「◆ 注目中 ・ 所在」）
	midashi: TextLabel,
	butai: TextLabel,
	fuda: TextLabel,
	jotai: TextLabel,
	heisu: TextLabel,
	shiki: TextLabel,
}

type Gui = {
	screen: ScreenGui,
	-- 層の名前から引く、層の Frame
	layers: { [string]: Frame },
	shosai: Shosai,
}

local gui: Gui
-- 見ている対象の上に出す、ワールドの印（#119）。透明な小さい部品に「◆」の BillboardGui を付けて、対象の位置へ動かす
type WorldMark = {
	part: Part,
	billboard: BillboardGui,
}
local worldMark: WorldMark
-- ワールドの印の高さを決める、地面を探す光線（自分と仲間のキャラクターと印の部品は通り抜ける）
local markRay = RaycastParams.new()
markRay.FilterType = Enum.RaycastFilterType.Exclude
-- 見ている味方部隊の選び方の状態（Minimap.nextChumoku）
local chumokuState: Minimap.Chumoku = { current = nil, pending = nil, since = 0 }
-- 今の配置で詳細を出せるか（TouchLayout が置けないとした画面では出さない）
local shosaiPlaceable = true
-- 詳細に見出しの行を出しているか（PC の配置。タッチの配置では出さず、1行目の名前の頭に「◆」を付ける）
local shosaiMidashi = true

-- 層の下の name の Frame。無ければ create で作って置く
local function childOf(layer: Frame, name: string, create: () -> Frame): Frame
	local existing = layer:FindFirstChild(name)
	if existing and existing:IsA("Frame") then
		return existing
	end
	local created = create()
	created.Name = name
	created.Parent = layer
	return created
end

-- 層の下で、今回描かなかった Frame を消す
local function removeUnseen(layer: Frame, seen: { [string]: boolean })
	for _, child in layer:GetChildren() do
		if not seen[child.Name] then
			child:Destroy()
		end
	end
end

-- 出撃したステージの区画の範囲。まだ届いていなければ nil
local function viewOf(): View?
	local center = workspace:GetAttribute(Minimap.CENTER_ATTRIBUTE)
	local size = workspace:GetAttribute(Minimap.SIZE_ATTRIBUTE)
	if typeof(center) ~= "Vector2" or typeof(size) ~= "Vector2" then
		return nil
	end
	local scale = Minimap.scaleOf(size.X, size.Y, MAP_SIZE)
	if scale <= 0 then
		return nil
	end
	return { centerX = center.X, centerZ = center.Y, scale = scale }
end

local function drawField(view: View)
	local size = workspace:GetAttribute(Minimap.SIZE_ATTRIBUTE) :: Vector2
	local field = childOf(gui.layers.Field, "Kukaku", function()
		return Ui.create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			BackgroundColor3 = FIELD_COLOR,
			BorderSizePixel = 0,
		}, { Ui.create("UICorner", { CornerRadius = UDim.new(0, 4) }) })
	end)
	field.Size = UDim2.fromOffset(size.X * view.scale, size.Y * view.scale)
end

-- ReplicatedStorage の下のフォルダの子（無ければ空）
local function configsOf(folderName: string): { Instance }
	local folder = ReplicatedStorage:FindFirstChild(folderName)
	return if folder then folder:GetChildren() else {}
end

-- 地図の上の位置（ピクセル）
local function mapPoint(view: View, position: Vector2): (number, number)
	return Minimap.toMap(position.X, position.Y, view.centerX, view.centerZ, view.scale, MAP_SIZE)
end

-- 軍の色の丸。dot は直径（ピクセル）
local function newDot(dot: number, children: { Instance }?): Frame
	local list: { Instance } = { Ui.create("UICorner", { CornerRadius = UDim.new(0.5, 0) }) }
	for _, child in children or {} do
		table.insert(list, child)
	end
	return Ui.create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(dot, dot),
		BorderSizePixel = 0,
	}, list)
end

-- 支配エリアを軍の色の薄い円で描く
local function drawShihaiArea(view: View)
	local layer = gui.layers.ShihaiArea
	local seen: { [string]: boolean } = {}
	for _, config in configsOf(SHIHAI_AREA_FOLDER) do
		local gun = config:GetAttribute("Gun")
		local position = config:GetAttribute("Position")
		local radius = config:GetAttribute("Radius")
		if not Gun.isGun(gun) or typeof(position) ~= "Vector2" or type(radius) ~= "number" then
			continue
		end
		seen[config.Name] = true
		local circle = childOf(layer, config.Name, function()
			local created = newDot(0)
			created.BackgroundTransparency = 0.78
			return created
		end)
		local px, py = mapPoint(view, position)
		local diameter = radius * 2 * view.scale
		circle.Position = UDim2.fromOffset(px, py)
		circle.Size = UDim2.fromOffset(diameter, diameter)
		circle.BackgroundColor3 = Colors.Gun[gun :: Gun.Gun]
	end
	removeUnseen(layer, seen)
end

-- 線分を1本描く。container の下の name の Frame を使い回す
local function drawSegment(container: Frame, name: string, ax: number, ay: number, bx: number, by: number): Frame
	local segment = childOf(container, name, function()
		return Ui.create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			BorderSizePixel = 0,
		})
	end)
	local dx, dy = bx - ax, by - ay
	segment.Position = UDim2.fromOffset((ax + bx) / 2, (ay + by) / 2)
	segment.Size = UDim2.fromOffset(math.sqrt(dx * dx + dy * dy), LINE_WIDTH)
	segment.Rotation = math.deg(math.atan2(dy, dx))
	return segment
end

-- つながりを経由点をたどる線で描く。入っている兵站線の軍の色、どちらにも入っていなければ灰色。塞がれたつながりは薄くする
local function drawTsunagari(view: View)
	local layer = gui.layers.Tsunagari
	local centers: { [string]: Vector2 } = {}
	for _, config in configsOf(KYOTEN_FOLDER) do
		local position = config:GetAttribute("Position")
		if typeof(position) == "Vector2" then
			centers[config.Name] = position
		end
	end
	local seen: { [string]: boolean } = {}
	for _, config in configsOf(TSUNAGARI_FOLDER) do
		local kyotenA = config:GetAttribute("KyotenA")
		local kyotenB = config:GetAttribute("KyotenB")
		local from = if type(kyotenA) == "string" then centers[kyotenA] else nil
		local to = if type(kyotenB) == "string" then centers[kyotenB] else nil
		if not from or not to then
			continue
		end
		local points: { Vector2 } = { from }
		local count = config:GetAttribute("KeiyutenCount")
		for index = 1, if type(count) == "number" then count else 0 do
			local point = config:GetAttribute(`Keiyuten{index}`)
			if typeof(point) == "Vector2" then
				table.insert(points, point)
			end
		end
		table.insert(points, to)
		local gun = config:GetAttribute("Heitansen")
		local blocked = config:GetAttribute("BlockedMikatagun") == true or config:GetAttribute("BlockedTekigun") == true
		local color = if Gun.isGun(gun) then Colors.Gun[gun :: Gun.Gun] else NEUTRAL_LINE_COLOR
		local transparency = if blocked then 0.7 elseif Gun.isGun(gun) then 0.1 else 0.4
		seen[config.Name] = true
		local container = childOf(layer, config.Name, function()
			return Ui.create("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
		end)
		local segments: { [string]: boolean } = {}
		for index = 1, #points - 1 do
			local ax, ay = mapPoint(view, points[index])
			local bx, by = mapPoint(view, points[index + 1])
			local segment = drawSegment(container, tostring(index), ax, ay, bx, by)
			segment.BackgroundColor3 = color
			segment.BackgroundTransparency = transparency
			segments[tostring(index)] = true
		end
		removeUnseen(container, segments)
	end
	removeUnseen(layer, seen)
end

local function newKyoten(honjin: boolean): Frame
	return Ui.create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		BorderSizePixel = 0,
	}, {
		Ui.create("UICorner", { CornerRadius = UDim.new(0, 2) }),
		Ui.create("UIStroke", {
			Color = if honjin then Color3.new(1, 1, 1) else OUTLINE_COLOR,
			Thickness = if honjin then 2 else 1,
			Transparency = if honjin then 0 else 0.3,
		}),
		Ui.text({
			Name = "Label",
			Size = UDim2.fromScale(1, 1),
			Font = Ui.Font.Heavy,
			TextSize = Ui.TextSize.Small,
			TextStrokeTransparency = 0.4,
			TextXAlignment = Enum.TextXAlignment.Center,
			Text = "",
		}),
	})
end

-- 拠点と本陣を軍の色で描く。本陣は「本」、兵糧庫は「糧」、孤立した拠点は薄く塗って「孤」を出す
local function drawKyoten(view: View)
	local layer = gui.layers.Kyoten
	local seen: { [string]: boolean } = {}
	for _, config in configsOf(KYOTEN_FOLDER) do
		local gun = config:GetAttribute("Gun")
		local position = config:GetAttribute("Position")
		local size = config:GetAttribute("Size")
		if not Gun.isGun(gun) or typeof(position) ~= "Vector2" or typeof(size) ~= "Vector2" then
			continue
		end
		local honjin = config:GetAttribute("Honjin") == true
		local koritsu = config:GetAttribute("Koritsu") == true
		local hyoroko = config:GetAttribute("NeverIsolated") == true
		seen[config.Name] = true
		local frame = childOf(layer, config.Name, function()
			return newKyoten(honjin)
		end)
		local px, py = mapPoint(view, position)
		local yaw = config:GetAttribute("Yaw")
		frame.Position = UDim2.fromOffset(px, py)
		frame.Size =
			UDim2.fromOffset(math.max(size.X * view.scale, KYOTEN_MIN), math.max(size.Y * view.scale, KYOTEN_MIN))
		frame.Rotation = if type(yaw) == "number" then yaw else 0
		frame.BackgroundColor3 = Colors.Gun[gun :: Gun.Gun]
		frame.BackgroundTransparency = if koritsu then 0.55 else 0.1
		local label = frame:FindFirstChild("Label") :: TextLabel?
		if label then
			label.Text = if honjin then "本" elseif hyoroko then "糧" elseif koritsu then "孤" else ""
		end
	end
	removeUnseen(layer, seen)
end

-- 部隊の Attribute から、交戦中の部隊・苦戦している味方部隊・上忍に率いられた部隊を集める（見ている味方部隊は後で決める）
local function jokyoOf(): Jokyo
	local kosen: { [string]: boolean } = {}
	local kusen: { [string]: boolean } = {}
	for _, config in configsOf(BUTAI_FOLDER) do
		if type(config:GetAttribute("Kosen")) == "string" then
			kosen[config.Name] = true
		end
		if config:GetAttribute("Gun") == PLAYER_GUN and config:GetAttribute("Kusen") == true then
			kusen[config.Name] = true
		end
	end
	local large: { [string]: boolean } = {}
	for _, config in configsOf(JONIN_FOLDER) do
		local butai = config:GetAttribute("Butai")
		local health = config:GetAttribute("Health")
		if type(butai) == "string" and type(health) == "number" and health > 0 then
			large[butai] = true
		end
	end
	return {
		kosen = kosen,
		kusen = kusen,
		large = large,
		chumoku = nil,
		blink = math.floor(os.clock() / Config.Minimap.KusenBlink) % 2 == 0,
	}
end

-- 交戦の×の棒。cross の中心に、rotation 度回して置く
local function newCrossBar(name: string, rotation: number): Frame
	return Ui.create("Frame", {
		Name = name,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(CROSS_LENGTH, CROSS_WIDTH),
		Rotation = rotation,
		BackgroundColor3 = KOSEN_COLOR,
		BorderSizePixel = 0,
	}, { Ui.create("UIStroke", { Color = OUTLINE_COLOR, Thickness = 1, Transparency = 0.2 }) })
end

-- 見ている対象の輪。白い輪の上に、詳細の見出しとワールドの印と同じ「◆」を添える。size は輪の直径（ピクセル）
local function newChumokuRing(size: number): Frame
	return Ui.create("Frame", {
		Name = "Ring",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(size, size),
		BackgroundTransparency = 1,
		Visible = false,
		ZIndex = 1,
	}, {
		Ui.create("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
		Ui.create("UIStroke", { Color = CHUMOKU_COLOR, Thickness = 1.5 }),
		Ui.text({
			Name = "Mark",
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 0, 1),
			Size = UDim2.fromOffset(CHUMOKU_MARK_SIZE, CHUMOKU_MARK_SIZE),
			Font = Ui.Font.Heavy,
			TextSize = CHUMOKU_MARK_SIZE - 1,
			TextColor3 = CHUMOKU_COLOR,
			TextStrokeTransparency = 0.2,
			TextXAlignment = Enum.TextXAlignment.Center,
			Text = CHUMOKU_MARK,
		}),
	})
end

-- 部隊の点。状態の印（進軍の三角・交戦の×・苦戦の「!」・見ている味方部隊の輪）を子に持ち、描き直すときに出し分ける
local function newButai(): Frame
	local rows: { Instance } = {}
	for index, width in ARROW_ROWS do
		table.insert(
			rows,
			Ui.create("Frame", {
				Name = tostring(index),
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.new(0.5, 0, 0, (index - 1) * ARROW_ROW),
				Size = UDim2.fromOffset(width, ARROW_ROW),
				BorderSizePixel = 0,
			})
		)
	end
	-- 上を向いた三角。向かう先の向き（北から時計回りの度）だけ回す
	local arrow = Ui.create("Frame", {
		Name = "Arrow",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(ARROW_ROWS[#ARROW_ROWS], #ARROW_ROWS * ARROW_ROW),
		BackgroundTransparency = 1,
		Visible = false,
		ZIndex = 2,
	}, rows)
	local cross = Ui.create("Frame", {
		Name = "Cross",
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(0, 0),
		BackgroundTransparency = 1,
		Visible = false,
		ZIndex = 2,
	}, { newCrossBar("A", 45), newCrossBar("B", -45) })
	local alert = Ui.create("Frame", {
		Name = "Alert",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(ALERT_SIZE, ALERT_SIZE),
		BackgroundColor3 = KUSEN_COLOR,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 3,
	}, {
		Ui.create("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
		Ui.create("UIStroke", { Color = OUTLINE_COLOR, Thickness = 1 }),
		Ui.text({
			Name = "Mark",
			Size = UDim2.fromScale(1, 1),
			Font = Ui.Font.Heavy,
			TextSize = 10,
			TextXAlignment = Enum.TextXAlignment.Center,
			Text = "!",
		}),
	})
	-- 見ている味方部隊の輪。三角と×の下に重ねる
	local ring = newChumokuRing(RING_SIZE)
	return newDot(BUTAI_DOT, { Ui.create("UIStroke", { Name = "Stroke" }), ring, arrow, cross, alert })
end

-- 部隊の点の下の状態の印を、今の状態に合わせて出し分ける
local function drawButaiJotai(dot: Frame, config: Instance, gun: Gun.Gun, jokyo: Jokyo)
	local large = jokyo.large[config.Name] == true
	local engaged = jokyo.kosen[config.Name] == true
	local alerted = jokyo.kusen[config.Name] == true
	local stroke = dot:FindFirstChild("Stroke") :: UIStroke?
	if stroke then
		stroke.Color = if alerted and jokyo.blink then KUSEN_COLOR elseif engaged then KOSEN_COLOR else OUTLINE_COLOR
		stroke.Thickness = if engaged then 2 else 1
	end
	-- 進軍は、向かう先へ向けた三角を点の前に出す
	local arrow = dot:FindFirstChild("Arrow") :: Frame?
	local muki = config:GetAttribute("Muki")
	if arrow then
		local shingun = config:GetAttribute("Jotai") == "Shingun" and type(muki) == "number"
		arrow.Visible = shingun
		if shingun then
			local facing = muki :: number
			local angle = math.rad(facing)
			local offset = if large then ARROW_OFFSET_LARGE else ARROW_OFFSET
			arrow.Position = UDim2.new(0.5, math.sin(angle) * offset, 0.5, -math.cos(angle) * offset)
			arrow.Rotation = facing
			local color = Colors.Gun[gun]:Lerp(Color3.new(1, 1, 1), ARROW_LIGHTEN)
			for _, row in arrow:GetChildren() do
				if row:IsA("Frame") then
					row.BackgroundColor3 = color
				end
			end
		end
	end
	-- 交戦は黄色い×
	local cross = dot:FindFirstChild("Cross") :: Frame?
	if cross then
		cross.Visible = engaged
		local length = if large then CROSS_LENGTH_LARGE else CROSS_LENGTH
		for _, bar in cross:GetChildren() do
			if bar:IsA("Frame") then
				bar.Size = UDim2.fromOffset(length, CROSS_WIDTH)
			end
		end
	end
	-- 苦戦は赤い丸の「!」を右上に添える
	local alert = dot:FindFirstChild("Alert") :: Frame?
	if alert then
		alert.Visible = alerted
		local offset = if large then ALERT_OFFSET_LARGE else ALERT_OFFSET
		alert.Position = UDim2.new(0.5, offset, 0.5, -offset)
	end
	-- 見ている味方部隊は白い輪で囲む
	local ring = dot:FindFirstChild("Ring") :: Frame?
	if ring then
		ring.Visible = config.Name == jokyo.chumoku
		local size = if large then RING_SIZE_LARGE else RING_SIZE
		ring.Size = UDim2.fromOffset(size, size)
	end
end

-- 部隊を軍の色の点で描き、状態を形で添える（drawButaiJotai）。潜んでいる伏兵部隊は味方軍のものだけ薄く出す
local function drawButai(view: View, jokyo: Jokyo)
	local layer = gui.layers.Butai
	local seen: { [string]: boolean } = {}
	for _, config in configsOf(BUTAI_FOLDER) do
		local gun = config:GetAttribute("Gun")
		local position = config:GetAttribute("Position")
		if not Gun.isGun(gun) or typeof(position) ~= "Vector2" then
			continue
		end
		local fukuhei = config:GetAttribute("Fukuhei") == true
		if fukuhei and gun ~= PLAYER_GUN then
			continue
		end
		seen[config.Name] = true
		local dot = childOf(layer, config.Name, newButai)
		local px, py = mapPoint(view, position)
		dot.Position = UDim2.fromOffset(px, py)
		dot.BackgroundColor3 = Colors.Gun[gun :: Gun.Gun]
		dot.BackgroundTransparency = if fukuhei then 0.5 else 0
		drawButaiJotai(dot, config, gun :: Gun.Gun, jokyo)
	end
	removeUnseen(layer, seen)
end

-- 上忍と首領を軍の色の丸に頭文字を添えて描く。首領は大きく、率いる部隊が交戦中なら黄色い縁、
-- 率いる味方部隊が苦戦していれば赤と黄色に切り替わる縁。倒れた上忍は出さない
local function drawJonin(view: View, jokyo: Jokyo)
	local layer = gui.layers.Jonin
	local seen: { [string]: boolean } = {}
	for _, config in configsOf(JONIN_FOLDER) do
		local gun = config:GetAttribute("Gun")
		local position = config:GetAttribute("Position")
		local health = config:GetAttribute("Health")
		if not Gun.isGun(gun) or typeof(position) ~= "Vector2" or type(health) ~= "number" or health <= 0 then
			continue
		end
		local shuryo = config:GetAttribute("Shuryo") == true
		seen[config.Name] = true
		local dot = childOf(layer, config.Name, function()
			return newDot(if shuryo then SHURYO_DOT else JONIN_DOT, {
				Ui.create("UIStroke", { Name = "Stroke" }),
				newChumokuRing(RING_SIZE_JONIN),
				Ui.text({
					Name = "Initial",
					Size = UDim2.fromScale(1, 1),
					Font = Ui.Font.Heavy,
					TextSize = if shuryo then Ui.TextSize.Small else 11,
					TextStrokeTransparency = 0.4,
					TextXAlignment = Enum.TextXAlignment.Center,
					Text = Characters.initialOf(config.Name),
				}),
			})
		end)
		local px, py = mapPoint(view, position)
		dot.Position = UDim2.fromOffset(px, py)
		dot.BackgroundColor3 = Colors.Gun[gun :: Gun.Gun]
		local butai = config:GetAttribute("Butai")
		local engaged = type(butai) == "string" and jokyo.kosen[butai] == true
		local alerted = type(butai) == "string" and jokyo.kusen[butai] == true
		local stroke = dot:FindFirstChild("Stroke") :: UIStroke?
		if stroke then
			stroke.Color = if alerted and jokyo.blink
				then KUSEN_COLOR
				elseif engaged then KOSEN_COLOR
				else Color3.new(1, 1, 1)
			stroke.Thickness = if engaged or shuryo then 2 else 1
		end
		-- 部隊を失った上忍を見ているときは、部隊と同じ白い輪と「◆」で囲む
		local ring = dot:FindFirstChild("Ring") :: Frame?
		if ring then
			ring.Visible = Minimap.joninChumokuIdOf(config.Name) == jokyo.chumoku
		end
	end
	removeUnseen(layer, seen)
end

local function newMember(isSelf: boolean): Frame
	local dot = if isSelf then SELF_DOT else MEMBER_DOT
	local color = if isSelf then SELF_COLOR else MEMBER_COLOR
	return Ui.create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(dot, dot),
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		ZIndex = if isSelf then 2 else 1,
	}, {
		Ui.create("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
		Ui.create("UIStroke", { Color = OUTLINE_COLOR, Thickness = 1 }),
		-- 向きの針。丸の中心から向きの方へ伸ばす（回転は針の中心で行うので、中心を針の長さの半分だけずらす）
		Ui.create("Frame", {
			Name = "Needle",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(NEEDLE_WIDTH, NEEDLE_LENGTH),
			BackgroundColor3 = color,
			BorderSizePixel = 0,
		}),
	})
end

-- プレイヤーの位置と向き。自分は自分のキャラクターから、仲間はサーバーが書いた Attribute から読む。無ければ nil
local function memberPose(target: Player): (Vector2?, number)
	if target == player then
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if humanoid and root and humanoid.Health > 0 then
			local look = root.CFrame.LookVector
			return Vector2.new(root.Position.X, root.Position.Z), Minimap.facingOf(look.X, look.Z)
		end
		return nil, 0
	end
	local position = target:GetAttribute(Minimap.POSITION_ATTRIBUTE)
	local facing = target:GetAttribute(Minimap.FACING_ATTRIBUTE)
	if typeof(position) ~= "Vector2" then
		return nil, 0
	end
	return position, if type(facing) == "number" then facing else 0
end

-- 自分と仲間の位置と向きを描く
local function drawMembers(view: View)
	local layer = gui.layers.Members
	local seen: { [string]: boolean } = {}
	for _, target in Players:GetPlayers() do
		local position, facing = memberPose(target)
		if not position then
			continue
		end
		local isSelf = target == player
		seen[target.Name] = true
		local frame = childOf(layer, target.Name, function()
			return newMember(isSelf)
		end)
		local px, py = Minimap.toMap(position.X, position.Y, view.centerX, view.centerZ, view.scale, MAP_SIZE)
		-- 縁に寄せた丸が地図の外で切れないよう、丸の半径だけ内側に収める
		px, py = Minimap.clampToMap(px, py, MAP_SIZE, (if isSelf then SELF_DOT else MEMBER_DOT) / 2 + 1)
		frame.Position = UDim2.fromOffset(px, py)
		local needle = frame:FindFirstChild("Needle") :: Frame?
		if needle then
			local angle = math.rad(facing)
			needle.Rotation = facing
			needle.Position =
				UDim2.new(0.5, math.sin(angle) * NEEDLE_LENGTH / 2, 0.5, -math.cos(angle) * NEEDLE_LENGTH / 2)
		end
	end
	removeUnseen(layer, seen)
end

-- 見ている味方部隊を決める。窓口の SetChumoku で決めた部隊がいればその部隊。いなければ、自分のキャラクターの位置から測った
-- カメラの向きの先の味方部隊（Minimap.chumokuKohoOf。キャラクターのそばの部隊は除く）へ ChumokuDelay の猶予を置いて
-- 切り替え、向きの先にいない間は今の部隊のままにする。まだ選んでいないか今の部隊がいなくなったら、自分に一番近い
-- 味方部隊にする（Minimap.nextChumoku）
local function chooseChumoku(jokyo: Jokyo): string?
	local kohoList: { Minimap.ChumokuKoho } = {}
	local alive: { [string]: boolean } = {}
	for _, config in configsOf(BUTAI_FOLDER) do
		local position = config:GetAttribute("Position")
		if config:GetAttribute("Gun") == PLAYER_GUN and typeof(position) == "Vector2" then
			-- 倒れていない上忍に率いられた部隊は、そばでも画面の中央に捉え続ければ選べる（Minimap.chumokuKohoOf）
			table.insert(
				kohoList,
				{ id = config.Name, x = position.X, z = position.Y, jonin = jokyo.large[config.Name] == true }
			)
			alive[config.Name] = true
		end
	end
	-- 部隊を失って生き残った味方の上忍も候補にする（首領と、部隊を率いる上忍は部隊の方で選ぶ）
	for _, config in configsOf(JONIN_FOLDER) do
		local position = config:GetAttribute("Position")
		local health = config:GetAttribute("Health")
		if
			config:GetAttribute("Gun") == PLAYER_GUN
			and config:GetAttribute("Shuryo") ~= true
			and type(config:GetAttribute("Butai")) ~= "string"
			and type(health) == "number"
			and health > 0
			and typeof(position) == "Vector2"
		then
			local id = Minimap.joninChumokuIdOf(config.Name)
			table.insert(kohoList, { id = id, x = position.X, z = position.Y, jonin = true })
			alive[id] = true
		end
	end
	local pinned = player:GetAttribute(Minimap.CHUMOKU_ATTRIBUTE)
	if type(pinned) == "string" and alive[pinned] then
		chumokuState = { current = pinned, pending = nil, since = os.clock() }
		return pinned
	end
	local camera = workspace.CurrentCamera
	if not camera then
		return nil
	end
	local eye = camera.CFrame.Position
	local look = camera.CFrame.LookVector
	-- 向きと近さは自分のキャラクターの位置から測る（ズームでカメラが前後しても候補を変えない）。
	-- キャラクターがいなければ（倒れている間など）、カメラの位置から測る
	local selfPosition = memberPose(player)
	local selfX = if selfPosition then selfPosition.X else eye.X
	local selfZ = if selfPosition then selfPosition.Y else eye.Z
	local koho, kohoNear = Minimap.chumokuKohoOf(kohoList, selfX, selfZ, look.X, look.Z)
	local nearest = Minimap.nearestOf(kohoList, selfX, selfZ)
	chumokuState = Minimap.nextChumoku(chumokuState, koho, nearest, alive, os.clock(), nil, kohoNear)
	return chumokuState.current
end

-- 文字列の Attribute。無いか文字列でなければ nil
local function stringOf(instance: Instance, name: string): string?
	local value = instance:GetAttribute(name)
	return if type(value) == "string" then value else nil
end

-- 数の Attribute。無いか数でなければ nil
local function numberOf(instance: Instance, name: string): number?
	local value = instance:GetAttribute(name)
	return if type(value) == "number" then value else nil
end

-- ReplicatedStorage の下のフォルダの、name の子。無ければ nil
local function configOf(folderName: string, name: string?): Instance?
	local folder = ReplicatedStorage:FindFirstChild(folderName)
	return if folder and name then folder:FindFirstChild(name) else nil
end

-- 拠点の Configuration から、所在を決めるための拠点を集める
local function shozaiKyotenOf(): { Minimap.ShozaiKyoten }
	local list: { Minimap.ShozaiKyoten } = {}
	for _, config in configsOf(KYOTEN_FOLDER) do
		local position = config:GetAttribute("Position")
		local size = config:GetAttribute("Size")
		if typeof(position) ~= "Vector2" or typeof(size) ~= "Vector2" then
			continue
		end
		local yaw = config:GetAttribute("Yaw")
		table.insert(list, {
			name = stringOf(config, "DisplayName") or config.Name,
			x = position.X,
			z = position.Y,
			sizeX = size.X,
			sizeZ = size.Y,
			yaw = if type(yaw) == "number" then yaw else 0,
		})
	end
	return list
end

-- 部隊か上忍の Configuration から、属する軍団の様子を読む（帳簿が有効な戦闘で、Gundan と GundanYobihei があるときだけ）
local function gundanOf(config: Instance): ButaiJotai.GundanInput?
	local yobihei = numberOf(config, "GundanYobihei")
	if stringOf(config, "Gundan") == nil or yobihei == nil then
		return nil
	end
	return {
		yobihei = yobihei,
		jotai = stringOf(config, "GundanJotai"),
		riyu = stringOf(config, "GundanRiyu"),
		chudan = stringOf(config, "GundanChudan"),
		saki = stringOf(config, "GundanSaki"),
	}
end

-- 見出しの文。「◆ 注目中」に、見ている対象の所在（拠点の名前か、近く・間）を添える
local function midashiOf(position: Vector2?): string
	local shozai = if position then Minimap.shozaiOf(position.X, position.Y, shozaiKyotenOf()) else nil
	return if shozai then `{CHUMOKU_MARK} 注目中 ・ {shozai}` else `{CHUMOKU_MARK} 注目中`
end

-- 詳細の行に、決めた文を書く（部隊と、部隊を失った上忍で同じ書き方）。position は見ている対象の位置（見出しの所在）
local function writeShosai(text: ButaiJotai.Shosai, taiki: boolean, kosen: boolean, position: Vector2?)
	local shosai = gui.shosai
	shosai.midashi.Text = midashiOf(position)
	shosai.butai.Text = if shosaiMidashi then text.name else `{CHUMOKU_MARK} {text.name}`
	local fuda = text.fuda
	shosai.fuda.Visible = fuda ~= nil
	shosai.fuda.Text = fuda or ""
	shosai.fuda.BackgroundColor3 = if text.fudaKind == "Kusen"
		then KUSEN_COLOR
		elseif text.fudaKind == "Gundan" then GUNDAN_FUDA_COLOR
		else OWARI_COLOR
	-- 札を出す間は、部隊名を札の左までに縮める
	shosai.butai.Size = UDim2.new(1, -(SHOSAI_PADDING * 2 + (if fuda then FUDA_WIDTH + 4 else 0)), 0, SHOSAI_ROW)
	shosai.jotai.Text = text.jotai
	shosai.jotai.TextColor3 = if kosen then KOSEN_COLOR elseif taiki then TAIKI_TEXT_COLOR else Ui.Color.Text
	shosai.heisu.Text = text.heisu
	shosai.shiki.Text = text.shiki
	shosai.shiki.TextColor3 = if text.joninLow then KUSEN_COLOR else Ui.Color.Text
	shosai.panel.Visible = true
end

-- 部隊を失った味方の上忍を見ているときの詳細。上忍の Attribute（サーバーが #102 の判断で書く動き・理由・行き先）から書く
local function drawJoninShosai(id: string)
	local shosai = gui.shosai
	local config = configOf(JONIN_FOLDER, id)
	local health = if config then numberOf(config, "Health") else nil
	if not config or not shosaiPlaceable or health == nil or health <= 0 then
		shosai.panel.Visible = false
		return
	end
	local text = ButaiJotai.joninShosaiOf({
		name = stringOf(config, "DisplayName") or config.Name,
		jotai = stringOf(config, "Jotai"),
		riyu = stringOf(config, "Riyu"),
		ikisaki = stringOf(config, "Ikisaki"),
		health = health,
		maxHealth = numberOf(config, "MaxHealth") or health,
		gundan = gundanOf(config),
	})
	local position = config:GetAttribute("Position")
	writeShosai(text, text.taiki == true, false, if typeof(position) == "Vector2" then position else nil)
end

-- 見ている味方部隊の詳細を、部隊の Attribute から書く。部隊がいないか、今の配置で出せなければ隠す
local function drawShosai(chumoku: string?)
	local shosai = gui.shosai
	local joninId = Minimap.joninOfChumoku(chumoku)
	if joninId then
		drawJoninShosai(joninId)
		return
	end
	local config = configOf(BUTAI_FOLDER, chumoku)
	local jotai = if config then config:GetAttribute("Jotai") else nil
	if not config or not shosaiPlaceable or not table.find(ButaiJotai.jotaiList, jotai) then
		shosai.panel.Visible = false
		return
	end
	local current = jotai :: ButaiJotai.Jotai
	local aite = configOf(BUTAI_FOLDER, stringOf(config, "Kosen"))
	local jonin = configOf(JONIN_FOLDER, stringOf(config, "Jonin"))
	local joninHealth = if jonin then numberOf(jonin, "Health") else nil
	local living = joninHealth ~= nil and joninHealth > 0
	local text = ButaiJotai.shosaiOf({
		name = stringOf(config, "DisplayName") or config.Name,
		jotai = current,
		junban = config:GetAttribute("Junban") == true,
		fukuhei = config:GetAttribute("Fukuhei") == true,
		ikisaki = stringOf(config, "Ikisaki"),
		geigeki = config:GetAttribute("Geigeki") == true,
		aite = if aite then stringOf(aite, "DisplayName") or aite.Name else nil,
		aiteHeisu = if aite then numberOf(aite, "Heisu") else nil,
		heisu = numberOf(config, "Heisu") or 0,
		kijun = numberOf(config, "KosenHeisu"),
		kusen = config:GetAttribute("Kusen") == true,
		owari = ButaiJotai.isOwari(current, numberOf(config, "KosenOwari"), workspace:GetServerTimeNow()),
		shiki = numberOf(config, "Shiki") or 0,
		joninHealth = if living then joninHealth else nil,
		joninMaxHealth = if living and jonin then numberOf(jonin, "MaxHealth") else nil,
		riyu = stringOf(config, "Riyu"),
		mokuhyo = stringOf(config, "Mokuhyo"),
		gundan = gundanOf(config),
	})
	local position = config:GetAttribute("Position")
	writeShosai(text, current == "Taiki", current == "Kosen", if typeof(position) == "Vector2" then position else nil)
end

-- 見ている対象の位置（部隊か、部隊を失った上忍の Position）。いなければ nil
local function chumokuPositionOf(chumoku: string?): Vector2?
	local joninId = Minimap.joninOfChumoku(chumoku)
	local config = if joninId then configOf(JONIN_FOLDER, joninId) else configOf(BUTAI_FOLDER, chumoku)
	local position = if config then config:GetAttribute("Position") else nil
	return if typeof(position) == "Vector2" then position else nil
end

-- 見ている対象の上に「◆」を出す。高さは、その位置の地面（自分と仲間のキャラクターは通り抜ける）から ChumokuMarkHeight 上。
-- 対象がいなければ消す
local function drawWorldMark(chumoku: string?)
	local position = chumokuPositionOf(chumoku)
	if not position then
		worldMark.billboard.Enabled = false
		return
	end
	local filter: { Instance } = { worldMark.part }
	for _, target in Players:GetPlayers() do
		if target.Character then
			table.insert(filter, target.Character)
		end
	end
	markRay.FilterDescendantsInstances = filter
	local hit = workspace:Raycast(Vector3.new(position.X, 400, position.Y), Vector3.new(0, -800, 0), markRay)
	local ground = if hit then hit.Position.Y else 0
	worldMark.part.Position = Vector3.new(position.X, ground + Config.Minimap.ChumokuMarkHeight, position.Y)
	worldMark.billboard.Enabled = true
end

-- 描いた中身を片付ける
local function clearDrawn()
	for _, name in DRAWN_LAYERS do
		gui.layers[name]:ClearAllChildren()
	end
	gui.shosai.panel.Visible = false
	worldMark.billboard.Enabled = false
	chumokuState = { current = nil, pending = nil, since = 0 }
end

-- Roblox 標準のプレイヤー一覧を出すか消す。読み込み直後は失敗することがあるので、通るまでやり直す
local function setPlayerList(enabled: boolean)
	task.spawn(function()
		for _ = 1, 20 do
			local ok = pcall(function()
				StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, enabled)
			end)
			if ok then
				return
			end
			task.wait(0.5)
		end
		warn("MinimapController: 標準のプレイヤー一覧を切り替えられなかった")
	end)
end

local function redraw()
	local view = viewOf()
	if not view then
		clearDrawn()
		return
	end
	drawField(view)
	drawShihaiArea(view)
	drawTsunagari(view)
	drawKyoten(view)
	local jokyo = jokyoOf()
	jokyo.chumoku = chooseChumoku(jokyo)
	drawButai(view, jokyo)
	drawJonin(view, jokyo)
	drawMembers(view)
	drawShosai(jokyo.chumoku)
	drawWorldMark(jokyo.chumoku)
end

-- 詳細の index 行目の上端（ピクセル）
local function shosaiRowTop(index: number): number
	return SHOSAI_PADDING + (index - 1) * SHOSAI_ROW
end

-- 詳細の1行。index は上から何行目か
local function shosaiRow(name: string, index: number): TextLabel
	return Ui.text({
		Name = name,
		Position = UDim2.fromOffset(SHOSAI_PADDING, shosaiRowTop(index)),
		Size = UDim2.new(1, -SHOSAI_PADDING * 2, 0, SHOSAI_ROW),
		TextSize = Ui.TextSize.Small,
		TextStrokeTransparency = 0.5,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Text = "",
	})
end

-- 見ている味方部隊の詳細。ミニマップの下に、見出しと4行で出す（置き方は placeShosai）
local function buildShosai(): Shosai
	-- 見出し。ミニマップの輪とワールドの印と同じ「◆」で、見ている対象の詳細だと分かるようにする
	local midashi = shosaiRow("Midashi", 1)
	midashi.Font = Ui.Font.Bold
	midashi.TextColor3 = Ui.Color.Accent
	local butai = shosaiRow("Butai", 2)
	butai.Font = Ui.Font.Bold
	-- 苦戦と交戦終了の札。部隊名の行の右端に出す
	local fuda: TextLabel = Ui.create("TextLabel", {
		Name = "Fuda",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -SHOSAI_PADDING, 0, shosaiRowTop(2)),
		Size = UDim2.fromOffset(FUDA_WIDTH, SHOSAI_ROW),
		BackgroundColor3 = KUSEN_COLOR,
		BorderSizePixel = 0,
		Font = Ui.Font.Bold,
		TextSize = Ui.TextSize.Small,
		TextColor3 = Ui.Color.Text,
		Text = "",
		Visible = false,
	}, { Ui.create("UICorner", { CornerRadius = UDim.new(0, 4) }) })
	local jotai = shosaiRow("Jotai", 3)
	local heisu = shosaiRow("Heisu", 4)
	local shiki = shosaiRow("Shiki", 5)
	local scaler: UIScale = Ui.create("UIScale", { Name = "TouchScale" })
	local panel: Frame = Ui.create("Frame", {
		Name = "Shosai",
		Size = UDim2.fromOffset(SHOSAI_WIDTH, PC_SHOSAI_HEIGHT),
		BackgroundColor3 = BACKGROUND_COLOR,
		BackgroundTransparency = 0.15,
		BorderSizePixel = 0,
		Visible = false,
	}, {
		Ui.create("UICorner", { CornerRadius = UDim.new(0, 8) }),
		HudIsho.fuchi(FUCHI_THICKNESS, FUCHI_TRANSPARENCY),
		scaler,
		midashi,
		butai,
		fuda,
		jotai,
		heisu,
		shiki,
	})
	return {
		panel = panel,
		scaler = scaler,
		midashi = midashi,
		butai = butai,
		fuda = fuda,
		jotai = jotai,
		heisu = heisu,
		shiki = shiki,
	}
end

-- 詳細の形を、見出しの行がある PC の形か、見出しの行が無いタッチの配置の形にする。行の位置と枠の高さを変える
local function setShosaiForm(midashi: boolean)
	shosaiMidashi = midashi
	local shosai = gui.shosai
	local offset = if midashi then 1 else 0
	shosai.midashi.Visible = midashi
	shosai.panel.Size = UDim2.fromOffset(SHOSAI_WIDTH, if midashi then PC_SHOSAI_HEIGHT else SHOSAI_HEIGHT)
	shosai.butai.Position = UDim2.fromOffset(SHOSAI_PADDING, shosaiRowTop(1 + offset))
	shosai.fuda.Position = UDim2.new(1, -SHOSAI_PADDING, 0, shosaiRowTop(1 + offset))
	shosai.jotai.Position = UDim2.fromOffset(SHOSAI_PADDING, shosaiRowTop(2 + offset))
	shosai.heisu.Position = UDim2.fromOffset(SHOSAI_PADDING, shosaiRowTop(3 + offset))
	shosai.shiki.Position = UDim2.fromOffset(SHOSAI_PADDING, shosaiRowTop(4 + offset))
end

-- 詳細を置く。タッチの配置では TouchLayout が決めた位置（設計の大きさに戦闘の画面の倍率を掛ける）と倍率（読める下限で
-- 止めた倍率）にし、置けないとした画面では出さない。そうでなければミニマップの下に縮めずに出し、安全な範囲の実際の大きさと
-- 秘計の枚の数で TouchLayout.pcButaiShosaiOf が置けないとした窓では出さない
local function placeShosai()
	local shosai = gui.shosai
	local layout = Ui.touchLayout()
	local placement = layout.placement
	if layout.active and placement then
		setShosaiForm(false)
		local rect = placement.butaiShosai
		shosaiPlaceable = rect ~= nil
		if rect then
			shosai.panel.AnchorPoint = Vector2.zero
			shosai.panel.Position = UDim2.fromOffset(rect.x * placement.scale, rect.y * placement.scale)
			shosai.scaler.Scale = placement.butaiShosaiScale
		else
			shosai.panel.Visible = false
		end
		return
	end
	setShosaiForm(true)
	-- 右下の HUD は、持ち込んだ秘計の数だけ枚を出す（HUDController）
	local size = Ui.realSafeAreaSize()
	local hikeiCount = #Hikei.decodeList(player:GetAttribute(Hikei.MOCHIKOMI_ATTRIBUTE))
	shosaiPlaceable = TouchLayout.pcButaiShosaiOf(size.X, size.Y, hikeiCount) ~= nil
	shosai.panel.AnchorPoint = Vector2.new(1, 0)
	shosai.panel.Position = UDim2.new(1, -Ui.Minimap.Right, 0, Ui.Minimap.Top + Ui.Minimap.Size + SHOSAI_GAP)
	shosai.scaler.Scale = 1
	if not shosaiPlaceable then
		shosai.panel.Visible = false
	end
end

local function buildGui(): Gui
	local layers: { [string]: Frame } = {}
	local layerFrames: { Instance } = {}
	for index, name in LAYERS do
		local layer: Frame = Ui.create("Frame", {
			Name = name,
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			ZIndex = index,
		})
		layers[name] = layer
		table.insert(layerFrames, layer)
	end
	local map = Ui.create("Frame", {
		Name = "Map",
		Position = UDim2.fromOffset(PADDING, PADDING),
		Size = UDim2.fromOffset(MAP_SIZE, MAP_SIZE),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
	}, layerFrames)
	-- 北の印。地図の上端の真ん中に出す
	Ui.text({
		Name = "Label",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.fromOffset(20, 16),
		Font = Ui.Font.Bold,
		TextSize = Ui.TextSize.Small,
		TextStrokeTransparency = 0.3,
		TextXAlignment = Enum.TextXAlignment.Center,
		Text = "北",
		Parent = layers.North,
	})
	local panel = Ui.create("Frame", {
		Name = "Panel",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -Ui.Minimap.Right, 0, Ui.Minimap.Top),
		Size = UDim2.fromOffset(Ui.Minimap.Size, Ui.Minimap.Size),
		BackgroundColor3 = BACKGROUND_COLOR,
		BackgroundTransparency = 0.15,
		BorderSizePixel = 0,
	}, {
		Ui.create("UICorner", { CornerRadius = UDim.new(0, 8) }),
		HudIsho.fuchi(FUCHI_THICKNESS, FUCHI_TRANSPARENCY),
		map,
	})
	local shosai = buildShosai()
	local screen = Ui.screenGui("Minimap", Ui.Layer.Minimap, { panel, shosai.panel })
	screen.Enabled = false
	Ui.fitTouchLayout(panel)
	return { screen = screen, layers = layers, shosai = shosai }
end

-- 見ている対象のワールドの印。作ったときは出さない
local function buildWorldMark(): WorldMark
	local billboard: BillboardGui = Ui.create("BillboardGui", {
		Name = "Mark",
		Size = UDim2.fromOffset(WORLD_MARK_SIZE, WORLD_MARK_SIZE),
		AlwaysOnTop = true,
		LightInfluence = 0,
		MaxDistance = Config.Minimap.ChumokuMarkMaxDistance,
		Enabled = false,
	}, {
		Ui.text({
			Name = "Label",
			Size = UDim2.fromScale(1, 1),
			Font = Ui.Font.Heavy,
			TextSize = WORLD_MARK_SIZE - 4,
			TextColor3 = CHUMOKU_COLOR,
			TextStrokeTransparency = 0,
			TextXAlignment = Enum.TextXAlignment.Center,
			Text = CHUMOKU_MARK,
		}),
	})
	local part: Part = Ui.create("Part", {
		Name = "ChumokuMejirushi",
		Anchored = true,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		Transparency = 1,
		Size = Vector3.new(0.2, 0.2, 0.2),
	}, { billboard })
	part.Parent = workspace
	return { part = part, billboard = billboard }
end

function MinimapController.start()
	gui = buildGui()
	worldMark = buildWorldMark()
	placeShosai()
	Ui.onTouchLayoutChanged(function()
		placeShosai()
	end)
	-- PC の配置で置けるかは、窓の大きさと秘計の枚の数で変わる
	Ui.onSafeAreaChanged(placeShosai)
	player:GetAttributeChangedSignal(Hikei.MOCHIKOMI_ATTRIBUTE):Connect(placeShosai)

	-- 渡される PartyState は、続けて届いたときに最新でないことがあるので、最新の写しで決める
	local function refreshVisible()
		local state = PartyClient.get()
		local me = PartyClient.me()
		local visible = BattleStatus.isVisible(
			if state then state.phase else nil,
			me == nil or me.waiting,
			EventSceneController.isPlaying()
		)
		if visible == gui.screen.Enabled then
			return
		end
		if visible then
			-- 出す前に描き直し、前のステージの地図を一瞬でも見せない。失敗しても出し、次の間隔で描き直す
			local ok, err = pcall(redraw)
			if not ok then
				warn(`MinimapController: ミニマップを描けなかった: {err}`)
			end
		else
			clearDrawn()
		end
		gui.screen.Enabled = visible
		setPlayerList(not visible)
	end

	PartyClient.changed:Connect(refreshVisible)
	EventSceneController.started:Connect(refreshVisible)
	EventSceneController.stopped:Connect(refreshVisible)
	refreshVisible()

	task.spawn(function()
		while true do
			task.wait(Config.Minimap.UpdateInterval)
			if gui.screen.Enabled then
				-- 1回の失敗で描き直しが止まらないよう、失敗は警告にして次の間隔で続ける
				local ok, err = pcall(redraw)
				if not ok then
					warn(`MinimapController: ミニマップを描き直せなかった: {err}`)
				end
			end
		end
	end)
end

return MinimapController
