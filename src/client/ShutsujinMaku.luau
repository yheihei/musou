--!strict
-- 出撃の一枚絵の幕（#605。本人 2026-12-22「一枚絵をバンって見せて、三味線の音が鳴ったあと障子が左右からしまって」）。
-- 出撃が決まった人の画面に、ステージの一枚絵と題字を出し、障子が左右から閉まるまでを 1 回だけ流して、自分で消える。
--
-- - 流すのは、サーバーを移る出撃の知らせが届いた時（IdoClient.shutsujin）と、自分のフェーズがロビーからロビー以外に
--   変わった時（AntenClient.shutsujin）。どちらも init.client がつなぐ。同じ出撃で 2 回流さない（移る出撃の知らせの後の
--   フェーズの変化と、切符を持って着いた人の最初のフェーズの変化では流さない）。再出撃では流さない
-- - 閉まった障子の下には、移動の覆いか戦場への暗転が、同じ障子の絵（ShojiE）で出ている。開くのは暗転の側（AntenClient）で、
--   ここは閉まるまで「待って」を出す。下に何も出ていなければ（移れずに終わった）、ここで障子を開いて元の画面へ戻す
-- - 音は「ドン」と三味線の「ベベン」で 1 本（Sounds の Shutsujin）。ドンは絵が止まるコマ、ベで朱の帯、ベンで題字を出す
-- - ステージで分けない。絵の無いステージは、麻の葉の地に題字だけを出す
-- - サーバーを移る出撃では、障子が閉まり切るまでサーバーが移動を待つ（ShutsugekiIdo.makuMachi。#606）

local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local SentakuMaki = require(ReplicatedStorage.Shared.SentakuMaki)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local Stages = require(ReplicatedStorage.Shared.Stages)
local AntenClient = require(script.Parent.AntenClient)
local IdoClient = require(script.Parent.IdoClient)
local KuroMaku = require(script.Parent.KuroMaku)
local MakiKit = require(script.Parent.Selection.MakiKit)
local ShojiE = require(script.Parent.ShojiE)
local StageEyecatch = require(script.Parent.Selection.StageEyecatch)
local Ui = require(script.Parent.Ui)

local ShutsujinMaku = {}

local C = Config.Shutsujin
local IRO = MakiKit.IRO
-- 題字の大きさ・画面の下からの余白（画面の高さに対する割合）と、左右の余白（幅に対する割合。端末の切り欠きを避ける）
local DAI = 0.13
local YOHAKU = 0.085
local YOKO_YOHAKU = 0.075
-- 毎フレームの処理が止まっていても消す、時計の余り（秒）
local HOKEN = 1.5

-- 出している幕と、その番号
local ban = 0
local ima: { screen: ScreenGui, ugoki: RBXScriptConnection, hazusu: () -> () }? = nil
-- この時刻（os.clock）までの、次のフェーズの変化では流さない
local mitaMade = 0

local function wariai(now: number, kara: number, byo: number): number
	return math.clamp((now - kara) / byo, 0, 1)
end

local function owaru()
	local mae = ima
	if not mae then
		return
	end
	ima = nil
	mae.ugoki:Disconnect()
	mae.hazusu()
	mae.screen:Destroy()
end

local function nagasu(stageId: string?)
	owaru()
	ban += 1
	local kono = ban
	local stage = if stageId then Stages.get(stageId) else nil
	local style = if stage then stage.eyecatch else nil

	local e = MakiKit.nuri({ Name = "E", BackgroundTransparency = 1 })
	local jimon: MakiKit.Asanoha? = nil
	if style then
		StageEyecatch.add(e, style)
	else
		local asanoha = MakiKit.asanoha(0.8)
		asanoha.image.Parent = e
		jimon = asanoha
	end
	local obi = MakiKit.nuri({ Name = "Obi", AnchorPoint = Vector2.new(0, 1), BackgroundColor3 = IRO.Shu, ZIndex = 4 })
	local dai = MakiKit.mincho({
		Name = "Dai",
		AnchorPoint = Vector2.new(0, 1),
		ZIndex = 4,
		Text = if stage then Stages.nameOf(stage.id) else "",
	})
	local daiBai: UIScale = Ui.create("UIScale", { Parent = dai })
	local hikari = MakiKit.nuri({
		Name = "Hikari",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(1, 1, 1),
		ZIndex = 5,
	})
	local kage = MakiKit.kage("Kage", false, { { 0, 0.85 }, { 0.45, 0.9 }, { 1, 0.1 } })
	kage.ZIndex = 3
	-- 下の覆いが見えないよう、始めから黒の地で埋める
	local naka = MakiKit.nuri({
		Name = "Naka",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = IRO.Men,
		ClipsDescendants = true,
		Active = true,
	}, { e, kage, obi, dai, hikari })
	local shoji = ShojiE.build(naka)
	shoji.frame.ZIndex = 8
	shoji.oku(0)
	local screen: ScreenGui = Ui.create("ScreenGui", {
		Name = "Shutsujin",
		DisplayOrder = Ui.Layer.Shutsujin,
		ResetOnSpawn = false,
		-- 端末の切り欠きの脇まで絵を置く
		ScreenInsets = Enum.ScreenInsets.None,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, { naka })

	local hajime = os.clock()
	local natta: { [string]: boolean } = {}
	local function narasu(name: string)
		if not natta[name] then
			natta[name] = true
			SoundPlayer.playUi(name)
		end
	end
	local hiraki: number? = nil
	local hazushita = false
	local hazusuMachi = AntenClient.matsu("Shutsujin")
	local function hazusu()
		if not hazushita then
			hazushita = true
			hazusuMachi()
		end
	end

	local function egaku()
		local t = os.clock() - hajime
		-- カメラの ViewportSize は切り欠きの分だけ狭いので、幕の大きさで置く
		local w, h = math.max(naka.AbsoluteSize.X, 1), math.max(naka.AbsoluteSize.Y, 1)

		-- 絵。大きい所から叩きつけ、止まった後はゆっくり寄る
		local don = wariai(t, 0, C.Don)
		local bai = if t < C.Don
			then C.Bai - (C.Bai - 1) * don * don
			else 1 + C.Yoru * wariai(t, C.Don, C.Shimeru + C.ShimeruByo)
		local yure = if t < C.Don then 0 else (1 - wariai(t, C.Don, C.YureByo)) ^ 2 * C.Yure * h
		local mie = StageEyecatch.mieOf(style, "Hiraku")
		-- 揺れても端の地が見えないよう、揺れの分だけ大きく置く
		local r = SentakuMaki.oouOf(16, 9, w, h, mie.X, mie.Y, bai * (1 + C.Yure * 2))
		MakiKit.oku(e, r.x + math.sin(t * 95) * yure, r.y + math.cos(t * 120) * yure, r.width, r.height)
		if jimon then
			jimon.haba(h * 0.3)
		end
		hikari.BackgroundTransparency = if t < C.Don then 1 else 0.15 + 0.85 * wariai(t, C.Don, C.HikariByo)
		if t >= C.Don then
			narasu("Shutsujin")
		end

		-- ベで朱の帯、ベンで題字
		local yohaku, yoko = h * YOHAKU, w * YOKO_YOHAKU
		local ji = math.floor(h * DAI)
		local be = wariai(t, C.Don + C.Be, 0.09)
		local ben = wariai(t, C.Don + C.Ben, 0.09)
		obi.Position = UDim2.fromOffset(yoko, h - yohaku)
		obi.Size = UDim2.fromOffset(h * 0.016, ji * 1.25 * be)
		local x = yoko + h * 0.05
		dai.Position = UDim2.fromOffset(x, h - yohaku)
		dai.Size = UDim2.fromOffset(w - x - yoko, ji * 1.25)
		MakiKit.osameru(dai, w - x - yoko, ji)
		dai.TextTransparency = 1 - ben
		daiBai.Scale = 1.22 - 0.22 * ben

		-- 障子
		local kara = C.Shimeru
		if t >= kara then
			narasu("ShojiShimaru")
		end
		local owari = kara + C.ShimeruByo
		if t < owari then
			shoji.oku(wariai(t, kara, C.ShimeruByo) ^ 2.2)
			return
		end
		-- 当たって、わずかに跳ね返る
		shoji.oku(1 - C.Hane * math.sin(math.pi * wariai(t, owari, C.HaneByo)))
		if t < owari + C.Tame then
			return
		end
		hazusu()
		if hiraki == nil then
			if IdoClient.machi() or AntenClient.kuroKa() then
				-- 下に同じ障子が閉まっている。そのまま渡す
				owaru()
				return
			end
			hiraki = t
			naka.BackgroundTransparency = 1
			naka.Active = false
			for _, object in { e, kage, obi, dai, hikari } :: { GuiObject } do
				object.Visible = false
			end
			SoundPlayer.playUi("ShojiHiraku")
		end
		local aki = wariai(t, hiraki :: number, C.HirakuByo)
		shoji.oku(1 - KuroMaku.hirakiOf(aki))
		if aki >= 1 then
			owaru()
		end
	end

	local function mainichi()
		local ok, message = pcall(egaku)
		if not ok then
			warn(`ShutsujinMaku: 幕を描けなかったので消す（{tostring(message)}）`)
			owaru()
		end
	end
	ima = { screen = screen, ugoki = RunService.Heartbeat:Connect(mainichi), hazusu = hazusu }
	-- 大きさは、置いてから決まる
	screen.Parent = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	mainichi()
	task.delay(C.Shimeru + C.ShimeruByo + C.Tame + C.HirakuByo + HOKEN, function()
		if ban == kono then
			owaru()
		end
	end)
end

-- 選んでいるステージの一枚絵を先に読んでおく（読めていないと、叩きつける時に下敷きの影絵が見える）
local yonda: { [string]: boolean } = {}
function ShutsujinMaku.yomu(stageId: string?)
	local stage = if stageId then Stages.get(stageId) else nil
	local content = StageEyecatch.imageOf(if stage then stage.eyecatch else nil)
	if not content or yonda[content] then
		return
	end
	yonda[content] = true
	task.spawn(function()
		pcall(function()
			ContentProvider:PreloadAsync({ Ui.create("ImageLabel", { Image = content }) })
		end)
	end)
end

-- 流す。ここの失敗で、出撃の画面を止めない
local function dasu(stageId: string?)
	local ok, message = pcall(nagasu, stageId)
	if not ok then
		warn(`ShutsujinMaku: 一枚絵の幕を出せなかった（{tostring(message)}）`)
		pcall(owaru)
	end
end

-- サーバーを移る出撃が決まった。移れずに同じサーバーで始まった時に、もう 1 回流さない
function ShutsujinMaku.ido(stageId: string?)
	mitaMade = os.clock() + C.MitaKigen
	dasu(stageId)
end

-- 自分のフェーズが、ロビーからロビー以外に変わった。もう障子が閉まっている（切符を持って着いて待っていた。送った側で
-- 流している）なら流さない
function ShutsujinMaku.phase(stageId: string?)
	local mita = os.clock() < mitaMade
	mitaMade = 0
	if not (mita or IdoClient.machi() or AntenClient.kuroKa()) then
		dasu(stageId)
	end
end

return ShutsujinMaku
