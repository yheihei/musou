--!strict
-- 撃破の表示（#182）。HUD の右上（本人の指定 2026-11-07。幅が足りない窓は右下、タッチの配置では左上）に本人の撃破数を大きい
-- 太字の数字と「撃破」の印で出し、
-- 撃破数が増えたら加算・節目の飾りと音を添える。判断は ReplicatedStorage.Shared.GekihaEnshutsu、
-- 仮の値は Config.luau の GekihaEnshutsu 節にある。HUDController が部品を作らせて HUD の ScreenGui に入れる。
--
-- - 数字は Player の Attribute の Gekihasu（サーバーが決めた本人の撃破数）を、届いたらすぐそのまま出す。桁が変わっても、
--   数字の右端を動かさず、枠に入らない桁数では文字を小さくする（並びは GekihaEnshutsu の wakuOf・suujiOf）
-- - 意匠は暗い帯（左へ薄れる）・薄い金属の縁・琥珀の短い斜線（HudIsho）。数字は白から薄い金へ移る太字に暗い縁取り。
--   帯は枠の高さいっぱいに描く。数字（斜めの太字）のすぐ右に、朱の印の縦書きの「撃破」を寄せる（数字と見出しを1つの
--   まとまりにする。#182 の PM判断 10/21 20:52）。「撃破」と数字の間は HUD の間隔の決まり（Kumi）。タッチの配置（スマホ・
--   タブレット）も PC と同じ形・同じ部品で、左上の空けてある範囲に収まる大きさへ枠ごと詰める（#221 の PM判断 2026-12-01。
--   置き場所と倍率は TouchLayout.touchGekihasuOf。前は横書きの「撃破」と左寄せの数字の別の見た目だった）
-- - 加算：1体は数字を小さく広げ、琥珀の光と短い斬線。2体以上は「+N」が短く動いて数字へ吸い込まれ、数字を大きく広げる。
--   斬線の本数と数字の残像は、1 回の加算の体数で決める（GekihaEnshutsu.zansenOf。#354）。続けて倒した数は数えず、
--   どの端末の配置でも文字や帯は足さない
-- - 節目：画面の上寄りを横切る墨帯のカットイン（SumiobiHyoji。#182 の PM判断 2026-10-22 15:37・15:47。本人提供の見本の A の
--   千人撃破と GIF）に大見出しを出す。墨の払いが左から伸び、白から薄い金の大見出しが現れて金の飛沫が広がり、格の秒数
--   （FushimeTime）の後に DaiEnshutsu 節の Kieru 秒で消す（100ごと・500ごとは千人撃破より小さく出す）。撃破の数字の加算は
--   並行してそのまま出す。大演出は同時に1件で、危機（DaiEnshutsuKanri）・帯を置けない画面・自分の秘計の帯・拠点の制圧の払いの
--   間は端に縮め、文は出さずに、数字を広げて金の斬線を引く（#354）。出している帯は、自分の秘計の帯か拠点の制圧の払いか
--   危機が始まったら打ち切って薄く消す（文は出し直さない）
-- - 演出の軽減の間は、広げる・動かす・残像・光・斬線を止め、数字と「+N」を出し入れする。節目の帯は、伸ばす・広げる・飛沫・
--   動かすを止めて薄く出し入れする
-- - 音は本人にだけ鳴らす（OtoMax 個の Sound を使い回す）。窓口の LogSound を入れている間は [Sound] の行を出す。節目の音は
--   KankiKanri に祝賀・良報の短い歓声（GekihaEnshutsu.kankiOf の場面 Fushime）を頼み、鳴らした（良報などの歓声にまとめた）ら
--   今までの節目の音は鳴らさない。歓声の素材が無い間と読み込めていない間は今までの節目の音を鳴らす（#182 の PM判断
--   2026-10-31 09:24）。戦闘の出撃メンバーの間から外れたら、節目だけで鳴らしている歓声も止める（KankiKanri.tomeru）
-- - 部品は Config の数（「+N」・飾り）だけ作り置きして使い回し、動かしている Tween は使い回す前に止める。
--   毎フレームの見回りはせず、窓を閉じる時刻だけ task.delay で待つ
-- - 戦闘のフェーズの出撃メンバーで、イベントシーンを再生していない間だけ飾る。外れたら出している飾りと音を止め、自分の
--   秘計の墨帯（HUDController・TouchControlsController・HikeiHakkaController が同じ間だけ出す）もすぐ消し、拠点の制圧の
--   知らせ（HikeiNoticeController が同じ間だけ出す）も枠ごと消させる（onHazureru）
-- - どの部品も入力を受け取らない（Active は false）
-- - テストプレイでの確認用に、数字は PlayerGui.HUD.Gekihasu.Count、節目の帯は PlayerGui.Sumiobi（SumiobiHyoji）で読める。
--   Gekihasu の Attribute に、出した加算の回数（KasanKaisu）・最後の加算の体数（SaigoKasan）と斬線の本数（SaigoZansen）・
--   出した節目の回数（FushimeKaisu）・最後の節目の文（SaigoFushime）と出し方（SaigoKatachi。Midashi か Hashi）・その時の危機
--   （SaigoKiki）・演出の軽減（Keigen）・打ち切った節目の帯の回数（UchikiriKaisu）を書く

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TextService = game:GetService("TextService")
local TweenService = game:GetService("TweenService")

local BattleStatus = require(ReplicatedStorage.Shared.BattleStatus)
local Config = require(ReplicatedStorage.Shared.Config)
local DaiEnshutsu = require(ReplicatedStorage.Shared.DaiEnshutsu)
local GekihaEnshutsu = require(ReplicatedStorage.Shared.GekihaEnshutsu)
local HudKankaku = require(ReplicatedStorage.Shared.HudKankaku)
local Sounds = require(ReplicatedStorage.Shared.Sounds)
local TouchLayout = require(ReplicatedStorage.Shared.TouchLayout)
local DaiEnshutsuKanri = require(script.Parent.DaiEnshutsuKanri)
local HudIsho = require(script.Parent.HudIsho)
local KankiKanri = require(script.Parent.KankiKanri)
local PartyClient = require(script.Parent.PartyClient)
local SumiobiHyoji = require(script.Parent.SumiobiHyoji)
local Ui = require(script.Parent.Ui)

local GekihaHyoji = {}

local player = Players.LocalPlayer
local params = Config.GekihaEnshutsu

-- 画面の端からの余白（HUD の間隔の決まりの HudKankaku.Hashi。ReplicatedStorage.Shared.TouchLayout の SCREEN_MARGIN も読む）と、
-- 撃破の表示の枠（縮める前のピクセル。GekihaEnshutsu.wakuOf）
local MARGIN = HudKankaku.Hashi
-- 部品を作るときの数字の文字の大きさ（出すときの大きさは GekihaEnshutsu.suujiOf）
local COUNT_SIZE = GekihaEnshutsu.COUNT_SIZE
-- 数字の書体（本人の指定「スタイリッシュに」「和風のダイナミックな文字」。斜めの太字）と傾き（度）、「撃破」の印の傾き（度）。
-- PC もタッチの配置も同じ
local COUNT_FONT = Enum.Font.Bangers
local COUNT_ROTATION = -4
local LABEL_ROTATION = 5
-- 帯の上端（高さは枠の高さ）と、帯の地の透明度
local OBI_TOP = 0
local OBI_TRANSPARENCY = 0.25
-- 数字の下の琥珀の短い斜線（切り込み）の傾き（度。右上がり）。長さと位置は GekihaEnshutsu.wakuOf
local KIRIKOMI_ANGLE = -6
-- 数字の後ろの琥珀の光の高さ
local HIKARI_HEIGHT = 56
-- 「+N」の文字の大きさ（資料の A の 24px）と箱、数字へ吸い込まれるまでに縮める倍率
local KASAN_SIZE = 24
local KASAN_WIDTH = 100
local KASAN_HEIGHT = 28
local KASAN_SHRINK = 0.55
-- 斬線の太さ・数字の幅に足す長さ・加算の中の1本ずつの傾き（度）・色
local ZAN_THICKNESS = 3
local ZAN_EXTRA = 36
local ZAN_ANGLES = { -16, -7, -25 }
local ZAN_COLOR = Color3.fromRGB(255, 244, 214)
-- 斬線が伸びる秒数と、出しておく秒数。数字の残像を出しておく秒数と、横へ流す距離
local ZAN_GROW = 0.07
local ZAN_TIME = 0.26
local ZANZO_TIME = 0.34
local ZANZO_DRIFT = 18
-- 数字の後ろの琥珀の光の、灯すまでの秒数と、一番明るいときの透明度（1体・まとまり・節目）
local HIKARI_RISE = 0.05
local HIKARI_SINGLE = 0.6
local HIKARI_MATOME = 0.4
local HIKARI_FUSHIME = 0.2

type Tweens = { Tween }

-- 「+N」1つ
type Kasan = {
	label: TextLabel,
	stroke: UIStroke,
	scaler: UIScale,
	tweens: Tweens,
	token: number,
	busyUntil: number,
}

-- 短命の飾り1つ（斬線か数字の残像に使う）
type Soshoku = {
	frame: Frame,
	zanzo: TextLabel,
	tweens: Tweens,
	token: number,
	busyUntil: number,
}

-- 撃破の音1つ
type OtoSlot = {
	sound: Sound,
	fushime: boolean,
}

type Gui = {
	frame: Frame,
	count: TextLabel,
	countScale: UIScale,
	label: TextLabel,
	obi: Frame,
	fuchi: Frame,
	kirikomi: Frame,
	hikari: Frame,
	kasan: { Kasan },
	soshoku: { Soshoku },
}

local gui: Gui? = nil
local state = GekihaEnshutsu.new()
-- 戦闘の出撃メンバーの間から外れたときに呼ぶ関数（HikeiNoticeController が拠点の制圧の知らせを枠ごと消す）
local hazureta: { () -> () } = {}
-- 戦闘の出撃メンバーの間に入ったときに呼ぶ関数（onHairu）
local haitta: { () -> () } = {}
-- HUD を出しているか（イベントシーンの再生中でないか。HUDController が渡す）
local eventVisibleOf: () -> boolean = function(): boolean
	return true
end
-- 今の配置（タッチの配置か、その倍率。枠を縮める倍率を決めるのに使う。枠の見た目は分けない）
local touchActive = false
local touchScale = 1
-- 枠を実際の画面で縮めている倍率（wakuBairitsuOf）と、枠の中の並び（GekihaEnshutsu.wakuOf）と、数字の文と、文字の大きさ・
-- 左端と右端（縮める前のピクセル）
local wakuBairitsu = 1
local waku = GekihaEnshutsu.wakuOf(wakuBairitsu)
local countText = ""
local suuji: GekihaEnshutsu.Suuji = { size = COUNT_SIZE, left = waku.countRight, right = waku.countRight }
-- 待っている処理の番号。止めたり出し直したりしたら進め、古い処理を捨てる
local flushToken = 0
local fushimeToken = 0
local punchTweens: Tweens = {}
local hikariTweens: Tweens = {}
local punchToken = 0
local hikariToken = 0
-- 節目の帯に出している節目（打ち切ったら回数を数える。出していなければ nil）
local midashiFushime: GekihaEnshutsu.Fushime? = nil
local otoSlots: { OtoSlot } = {}
local lastOtoAt: number? = nil
-- 出した加算と節目の回数と、打ち切った節目の帯の回数（確認用の Attribute に書く）
local kasanKaisu = 0
local fushimeKaisu = 0
local uchikiriKaisu = 0

local function getGui(): Gui
	return gui :: Gui
end

-- object の goals を time 秒で Tween し、list に覚える（使い回す前に cancel で止める）
local function track(
	list: Tweens,
	object: Instance,
	time: number,
	goals: { [string]: any },
	style: Enum.EasingStyle?,
	direction: Enum.EasingDirection?
)
	local tween = TweenService:Create(
		object,
		TweenInfo.new(time, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out),
		goals
	)
	table.insert(list, tween)
	tween:Play()
end

local function cancel(list: Tweens)
	for _, tween in list do
		tween:Cancel()
	end
	table.clear(list)
end

-- 文の幅（設計の大きさのピクセル）
local function measure(text: string, size: number, font: Enum.Font): number
	return TextService:GetTextSize(text, size, font, Vector2.new(4096, 4096)).X
end

-- 演出を軽減するか（窓口の SetEnshutsuKeigen。Auto なら Roblox の設定のモーションの軽減）
local function isKeigen(): boolean
	local ok, reduced = pcall(function(): any
		return (GuiService :: any).ReducedMotionEnabled
	end)
	return GekihaEnshutsu.isKeigen(player:GetAttribute(GekihaEnshutsu.KEIGEN_ATTRIBUTE), ok and reduced == true)
end

-- 数字の文の左端と右端（撃破の表示の枠の中の位置）
local function numberSpan(): (number, number)
	return suuji.left, suuji.right
end

-- 太字の数字の文の幅（設計の大きさのピクセル）
local function measureCount(text: string, size: number): number
	return measure(text, size, COUNT_FONT)
end

-- 数字の文字の大きさを、枠に入る大きさにする（数字の動かない端は GekihaEnshutsu.suujiOf が決める）
local function fitCount()
	suuji = GekihaEnshutsu.suujiOf(countText, waku, measureCount)
	getGui().count.TextSize = suuji.size
end

-- 数字を撃破数 raw にする（すぐそのまま出す）
local function setCount(raw: unknown)
	countText = GekihaEnshutsu.countText(raw)
	getGui().count.Text = countText
	fitCount()
end

-- 枠を実際の画面で縮める倍率。HUDController が枠を置くのと同じ式（PC は TouchLayout.pcGekihasuOf、タッチの配置は戦闘の画面の
-- 倍率 × TouchLayout.touchGekihasuOf）
local function wakuBairitsuOf(): number
	if touchActive then
		return touchScale * TouchLayout.touchGekihasuOf().scale
	end
	local size = Ui.realSafeAreaSize()
	return TouchLayout.pcGekihasuOf(size.X, size.Y, Ui.topbar()).scale
end

-- 枠の中の並びを決める（GekihaEnshutsu.wakuOf。数字は右寄せ、縦書きの「撃破」は数字のすぐ右。PC もタッチの配置も同じで、
-- 字の大きさの下限だけが枠の倍率で変わる）
local function layoutFrame()
	local g = getGui()
	wakuBairitsu = wakuBairitsuOf()
	waku = GekihaEnshutsu.wakuOf(wakuBairitsu)
	local label = waku.label
	g.frame.Size = UDim2.fromOffset(waku.width, waku.height)
	g.obi.Size = UDim2.new(1, 0, 0, waku.height)
	g.fuchi.Position = UDim2.fromOffset(waku.width / 2, OBI_TOP)
	g.fuchi.Size = UDim2.fromOffset(waku.width, 1)
	g.label.TextSize = waku.labelSize
	g.label.Position = UDim2.fromOffset(label.x, label.y)
	g.label.Size = UDim2.fromOffset(label.width, label.height)
	g.count.Position = UDim2.fromOffset(waku.countRight, waku.countY)
	g.count.Size = UDim2.fromOffset(waku.countRight - waku.countLeft, waku.countHeight)
	g.hikari.Position = UDim2.fromOffset(waku.countRight + 6, waku.countY)
	g.hikari.Size = UDim2.fromOffset(waku.countRight + 12, HIKARI_HEIGHT)
	g.kirikomi.Size = UDim2.fromOffset(waku.kirikomiLength, 3)
	g.kirikomi.Position = UDim2.fromOffset(waku.kirikomiX, waku.kirikomiY)
	fitCount()
end

-- 窓の大きさやトップバーで枠の倍率が変わっていたら、枠の中の字の大きさを決め直す
local function refreshWaku()
	if gui and wakuBairitsuOf() ~= wakuBairitsu then
		layoutFrame()
	end
end

-- 作り置きの中から使う番号を選ぶ。空いているものが無ければ、一番早く空くもの（一番古いもの）を使い回す
local function pickIndex(count: number, busyUntilOf: (number) -> number, now: number): number
	local best = 1
	for index = 1, count do
		local busy = busyUntilOf(index)
		if busy <= now then
			return index
		end
		if busy < busyUntilOf(best) then
			best = index
		end
	end
	return best
end

local function takeSoshoku(duration: number): Soshoku
	local g = getGui()
	local now = os.clock()
	local index = pickIndex(#g.soshoku, function(i: number): number
		return g.soshoku[i].busyUntil
	end, now)
	local soshoku = g.soshoku[index]
	cancel(soshoku.tweens)
	soshoku.token += 1
	soshoku.busyUntil = now + duration
	return soshoku
end

-- 数字を scale 倍に広げてから、landing 秒で元の大きさへ着地させる（少し沈んでから戻る）
local function punch(scale: number, landing: number)
	local g = getGui()
	cancel(punchTweens)
	punchToken += 1
	local token = punchToken
	local up = landing * 0.3
	track(punchTweens, g.countScale, up, { Scale = scale })
	task.delay(up, function()
		if token == punchToken then
			track(
				punchTweens,
				g.countScale,
				landing - up,
				{ Scale = 1 },
				Enum.EasingStyle.Back,
				Enum.EasingDirection.Out
			)
		end
	end)
end

-- 数字の後ろの琥珀の光を短く灯す。strength は一番明るいときの透明度、duration は消えるまでの秒数
local function pulseHikari(strength: number, duration: number)
	local g = getGui()
	cancel(hikariTweens)
	hikariToken += 1
	local token = hikariToken
	track(hikariTweens, g.hikari, HIKARI_RISE, { BackgroundTransparency = strength })
	task.delay(HIKARI_RISE, function()
		if token == hikariToken then
			track(hikariTweens, g.hikari, duration, { BackgroundTransparency = 1 })
		end
	end)
end

-- 数字に斬線を1本引く。angle は傾き（度）、delay は引き始めるまでの秒数
local function slash(angle: number, color: Color3, thickness: number, delay: number)
	local left, right = numberSpan()
	local soshoku = takeSoshoku(delay + ZAN_TIME)
	local token = soshoku.token
	local frame = soshoku.frame
	local length = right - left + ZAN_EXTRA
	soshoku.zanzo.Visible = false
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Rotation = angle
	frame.BackgroundColor3 = color
	frame.BackgroundTransparency = 1
	frame.Size = UDim2.fromOffset(0, thickness)
	frame.Position = UDim2.fromOffset((left + right) / 2, waku.countY)
	frame.Visible = true
	task.delay(delay, function()
		if token ~= soshoku.token then
			return
		end
		frame.BackgroundTransparency = 0
		track(soshoku.tweens, frame, ZAN_GROW, { Size = UDim2.fromOffset(length, thickness) })
		track(
			soshoku.tweens,
			frame,
			ZAN_TIME - ZAN_GROW,
			{ BackgroundTransparency = 1 },
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.In
		)
	end)
	task.delay(delay + ZAN_TIME, function()
		if token == soshoku.token then
			frame.Visible = false
		end
	end)
end

-- 数字の残像を1つ出し、横へ流しながら消す。delay は出すまでの秒数
local function zanzoNumber(delay: number)
	local g = getGui()
	local soshoku = takeSoshoku(delay + ZANZO_TIME)
	local token = soshoku.token
	local frame, label = soshoku.frame, soshoku.zanzo
	local home = g.count.Position
	frame.Rotation = g.count.Rotation
	frame.BackgroundTransparency = 1
	frame.AnchorPoint = g.count.AnchorPoint
	frame.Position = home
	frame.Size = g.count.Size
	label.Font = g.count.Font
	label.Text = countText
	label.TextSize = suuji.size
	label.TextXAlignment = g.count.TextXAlignment
	label.TextTransparency = 1
	label.Visible = true
	frame.Visible = true
	task.delay(delay, function()
		if token ~= soshoku.token then
			return
		end
		label.TextTransparency = 0.45
		-- 左へ（数字が伸びる側）流す
		track(soshoku.tweens, frame, ZANZO_TIME, { Position = home + UDim2.fromOffset(-ZANZO_DRIFT, 0) })
		track(soshoku.tweens, label, ZANZO_TIME, { TextTransparency = 1 })
	end)
	task.delay(delay + ZANZO_TIME, function()
		if token == soshoku.token then
			frame.Visible = false
			label.Visible = false
		end
	end)
end

-- 「+N」を出し、数字へ吸い込ませる（KasanIdo ほどの短い移動で、KasanSaidai 秒までに消す）。軽減の間は動かさずに消す
local function showKasan(count: number, landing: number, keigen: boolean)
	local g = getGui()
	local now = os.clock()
	local duration = math.min(landing + 0.05, params.KasanSaidai)
	local move = math.min(landing, duration)
	local index = pickIndex(#g.kasan, function(i: number): number
		return g.kasan[i].busyUntil
	end, now)
	local kasan = g.kasan[index]
	cancel(kasan.tweens)
	kasan.token += 1
	kasan.busyUntil = now + duration
	local token = kasan.token
	local label = kasan.label
	local left = numberSpan()
	local dx, dy = params.KasanIdo, params.KasanIdo / 2
	-- 縮めた画面でも読める下限を下回らない大きさまで上げる（PC の倍率では KASAN_SIZE のまま）
	local size = math.max(KASAN_SIZE, math.ceil(Config.SmallScreen.MinTextSize / wakuBairitsu))
	-- 1 回で大勢を倒した時は大きく出す（体数だけで決める。続けて倒した数は数えない）
	if count >= params.MatomeFull then
		size = math.round(size * params.KasanOo)
	end
	local text = GekihaEnshutsu.kasanText(count)
	-- 数字の伸びる側（左）の端の上から、KasanIdo ほど斜めに動いて数字へ入る。枠が画面の左に寄っていて（タッチの配置の左上）
	-- 数字が枠の左端まで伸びているときは、画面の左へはみ出さない位置まで寄せる（GekihaEnshutsu.kasanXOf）
	local hidari = (g.frame.AbsolutePosition.X - Config.SmallScreen.Margin) / wakuBairitsu
	local fromX, toX = GekihaEnshutsu.kasanXOf(left, dx, measure(text, size, Ui.Font.Heavy), hidari)
	local from = UDim2.fromOffset(fromX, 14)
	local to = UDim2.fromOffset(toX, 14 + dy)
	label.TextSize = size
	label.Size = UDim2.fromOffset(KASAN_WIDTH * size / KASAN_SIZE, KASAN_HEIGHT * size / KASAN_SIZE)
	label.Text = text
	label.Position = from
	label.TextTransparency = 0
	kasan.stroke.Transparency = 0.05
	kasan.scaler.Scale = 1
	label.Visible = true
	if keigen then
		track(kasan.tweens, label, duration, { TextTransparency = 1 }, Enum.EasingStyle.Linear)
		track(kasan.tweens, kasan.stroke, duration, { Transparency = 1 }, Enum.EasingStyle.Linear)
	else
		track(kasan.tweens, label, move, { Position = to }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		track(
			kasan.tweens,
			kasan.scaler,
			move,
			{ Scale = KASAN_SHRINK },
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.In
		)
		task.delay(move * 0.55, function()
			if token ~= kasan.token then
				return
			end
			track(kasan.tweens, label, duration - move * 0.55, { TextTransparency = 1 })
			track(kasan.tweens, kasan.stroke, duration - move * 0.55, { Transparency = 1 })
		end)
	end
	task.delay(duration, function()
		if token == kasan.token then
			label.Visible = false
		end
	end)
end

-- 節目の帯（SumiobiHyoji）を出す。軽減の間は動かさずに薄く出し入れする。出しておく秒数の間に打ち切られたら、回数を数える
local function showMidashi(fushime: GekihaEnshutsu.Fushime, keigen: boolean): boolean
	if not SumiobiHyoji.fushime(fushime.text, fushime.kaku, keigen) then
		return false
	end
	fushimeToken += 1
	local token = fushimeToken
	midashiFushime = fushime
	task.delay(fushime.duration, function()
		-- 消している間の打ち切りは数えない（出す秒数は終わった）
		if token == fushimeToken then
			midashiFushime = nil
		end
	end)
	return true
end

-- 出している節目の帯を打ち切った（自分の秘計の帯か拠点の制圧の払いか危機が始まった。DaiEnshutsuKanri。帯は SumiobiHyoji が
-- 短く薄く消す）。節目の文は出し直さない（端に縮めた節目は文を出さない。#354）。確認用に回数だけ数える
local function uchikiriMidashi()
	local g = gui
	local fushime = midashiFushime
	midashiFushime = nil
	fushimeToken += 1
	if not g or not fushime then
		return
	end
	uchikiriKaisu += 1
	g.frame:SetAttribute("UchikiriKaisu", uchikiriKaisu)
end

-- 撃破の音を鳴らす。節目の音は、鳴っているほかの撃破の音を止めて鳴らす
local function playOto(list: { GekihaEnshutsu.Oto }, fushime: boolean)
	if #list == 0 then
		return
	end
	local now = os.clock()
	local free = 0
	for _, slot in otoSlots do
		if not slot.sound.IsPlaying then
			free += 1
		end
	end
	if not GekihaEnshutsu.otoKyoka(lastOtoAt, now, free, fushime) then
		return
	end
	local logging = ReplicatedStorage.Shared.SoundPlayer:GetAttribute("Log") == true
	local used: { OtoSlot } = {}
	for _, oto in list do
		local definition = Sounds.get(oto.Sound)
		if not definition then
			continue
		end
		local slot: OtoSlot? = nil
		for _, candidate in otoSlots do
			if not candidate.sound.IsPlaying and not table.find(used, candidate) then
				slot = candidate
				break
			end
		end
		if not slot and fushime then
			for _, candidate in otoSlots do
				if not candidate.fushime and not table.find(used, candidate) then
					slot = candidate
					break
				end
			end
		end
		if not slot then
			break
		end
		table.insert(used, slot)
		slot.sound:Stop()
		slot.sound.SoundId = `rbxassetid://{definition.id}`
		slot.sound.Volume = oto.Volume
		slot.sound.PlaybackSpeed = oto.Speed
		slot.fushime = fushime
		slot.sound:Play()
		if logging then
			print(string.format("[Sound] %s クライアント %.2f 撃破", oto.Sound, workspace:GetServerTimeNow()))
		end
	end
	lastOtoAt = now
end

-- 窓の飾りに添える音を鳴らす。節目は祝賀・良報の短い歓声を頼み、鳴らした（まとめた）ら今までの節目の音は鳴らさない（次の
-- 撃破の音との間隔は、今までの節目の音と同じに数える）。歓声を鳴らせなければ（素材が無いか読み込めていない）、今までの音
local function narasu(flush: GekihaEnshutsu.Flush)
	local kanki = GekihaEnshutsu.kankiOf(flush)
	if kanki and KankiKanri.narasu(kanki) then
		lastOtoAt = os.clock()
		return
	end
	local otos, isFushime = GekihaEnshutsu.otoOf(flush)
	playOto(otos, isFushime)
end

-- 確認用の Attribute に、出した飾りを書く
local function record(flush: GekihaEnshutsu.Flush, katachi: GekihaEnshutsu.Katachi?, keigen: boolean, kiki: boolean?)
	local frame = getGui().frame
	kasanKaisu += 1
	frame:SetAttribute("KasanKaisu", kasanKaisu)
	frame:SetAttribute("SaigoKasan", flush.kasan.count)
	frame:SetAttribute("SaigoZansen", flush.kasan.zansen)
	frame:SetAttribute("Keigen", keigen)
	local fushime = flush.fushime
	if fushime then
		fushimeKaisu += 1
		frame:SetAttribute("FushimeKaisu", fushimeKaisu)
		frame:SetAttribute("SaigoFushime", fushime.text)
		frame:SetAttribute("SaigoKatachi", katachi)
		frame:SetAttribute("SaigoKiki", kiki == true)
	end
end

-- 窓を閉じた飾りを出す
local function play(flush: GekihaEnshutsu.Flush)
	local keigen = isKeigen()
	local kasan = flush.kasan
	if not keigen then
		punch(kasan.punch, kasan.landing)
		pulseHikari(if kasan.matome then HIKARI_MATOME else HIKARI_SINGLE, kasan.landing)
		-- 斬線の本数と数字の残像は、この 1 回の加算の体数で決まる（GekihaEnshutsu.zansenOf。#354）
		for index = 1, math.min(kasan.zansen, #ZAN_ANGLES) do
			slash(ZAN_ANGLES[index], ZAN_COLOR, ZAN_THICKNESS, (index - 1) * 0.04)
		end
		if kasan.zanzo then
			zanzoNumber(0.02)
		end
	end
	if kasan.matome then
		showKasan(kasan.count, kasan.landing, keigen)
	end
	local fushime = flush.fushime
	local katachi: GekihaEnshutsu.Katachi? = nil
	local kiki: boolean? = nil
	if fushime then
		-- 大演出は同時に1件。危機（残り時間の赤・体力の危険・孤立などの出来事）と、自分の秘計の帯の間と、帯を置けない画面では
		-- 端に縮める（文は出さず、下の数字の飾りだけ。#354）
		kiki = DaiEnshutsuKanri.isKiki()
		local okiba = SumiobiHyoji.okibaOf("Fushime", fushime.kaku)
		katachi = GekihaEnshutsu.katachiOf(DaiEnshutsuKanri.katachiOf("Fushime") == "Hashi", okiba ~= nil)
		local kaku = math.clamp(fushime.kaku, 1, #params.FushimePunch)
		if katachi == "Midashi" then
			DaiEnshutsuKanri.hajimeru("Fushime", DaiEnshutsu.jikanOf("Fushime", fushime.kaku))
			if not showMidashi(fushime, keigen) then
				katachi = "Hashi"
				DaiEnshutsuKanri.owaru("Fushime")
			end
		end
		if not keigen then
			-- 数字を節目の倍率で広げ、端に縮めたときは金の斬線を2本引く。1000ごとは数字の残像も出す
			punch(params.FushimePunch[kaku], params.LandingMax)
			pulseHikari(HIKARI_FUSHIME, params.LandingMax * 2)
			if katachi == "Hashi" then
				slash(-20, HudIsho.Color.Kin, 4, 0)
				slash(12, HudIsho.Color.Kin, 4, 0.08)
			end
			if kaku >= 3 then
				zanzoNumber(0)
				zanzoNumber(0.1)
			end
		end
	end
	narasu(flush)
	record(flush, katachi, keigen, kiki)
end

-- 出している飾りと音をすべて止める（戦闘の外に出たとき、配置や軽減を切り替えたとき）。まとめている途中の加算
-- （GekihaEnshutsu の状態）はそのままにし、次の飾りから出し直す。節目の歓声は KankiKanri の音なので
-- ここでは止めない（配置や軽減の切り替えでは鳴らし切り、戦闘の外に出たときは refreshActive が止める）
local function stopAll()
	local g = gui
	if not g then
		return
	end
	fushimeToken += 1
	punchToken += 1
	hikariToken += 1
	cancel(punchTweens)
	cancel(hikariTweens)
	DaiEnshutsuKanri.owaru("Fushime")
	SumiobiHyoji.tomeru("Fushime")
	g.countScale.Scale = 1
	g.hikari.BackgroundTransparency = 1
	for _, kasan in g.kasan do
		cancel(kasan.tweens)
		kasan.token += 1
		kasan.busyUntil = 0
		kasan.label.Visible = false
	end
	for _, soshoku in g.soshoku do
		cancel(soshoku.tweens)
		soshoku.token += 1
		soshoku.busyUntil = 0
		soshoku.frame.Visible = false
		soshoku.zanzo.Visible = false
	end
	midashiFushime = nil
	for _, slot in otoSlots do
		slot.sound:Stop()
	end
end

-- 撃破数が変わった。数字はすぐ変え、増えた分は窓にまとめて、窓を閉じる時刻に飾りを出す
local function onGekihasu()
	local raw = player:GetAttribute("Gekihasu")
	setCount(raw)
	local closesAt = GekihaEnshutsu.observe(state, raw, os.clock(), player:GetAttribute(GekihaEnshutsu.SYNC_ATTRIBUTE))
	if not closesAt then
		return
	end
	flushToken += 1
	local token = flushToken
	task.delay(math.max(closesAt - os.clock(), 0), function()
		if token ~= flushToken then
			return
		end
		local flush = GekihaEnshutsu.flush(state)
		if flush then
			play(flush)
		end
	end)
end

-- 同期の印が変わった（窓口の SetGekihasu・出撃の初期化）。今の撃破数を飾りを出さずに基準にする（撃破数が後から届いたときは、
-- 印と同じ値なので observe が同期として読む）
local function onSync()
	local raw = player:GetAttribute("Gekihasu")
	setCount(raw)
	GekihaEnshutsu.sync(state, raw)
end

-- タッチの配置が変わった。枠の中の並びを決め直し、出している飾りは止める
local function applyTouchLayout(layout: Ui.TouchLayout)
	touchActive = layout.active
	touchScale = layout.scale
	stopAll()
	layoutFrame()
end

-- 飾ってよいかを決め直す（戦闘のフェーズの出撃メンバーで、イベントシーンを再生していない間）。外れたら飾りを止め、
-- 自分の秘計の墨帯（遅れて効く秘計の実発火の帯も）もすぐ消す（帯を出すかを isActive で決めているので、決着の後の
-- リザルトとイベントシーンへ持ち越さない。節目の帯と同じ消し方）。節目だけで鳴らしている歓声も止める（今までの節目の音と
-- 同じに持ち越さない。良報・敵将の最終撃破をまとめた歓声は止めない）。onHazureru で渡された関数も呼ぶ（拠点の制圧の知らせ）
function GekihaHyoji.refreshActive()
	if not gui then
		return
	end
	local partyState = PartyClient.get()
	local me = PartyClient.me()
	local active = BattleStatus.isVisible(
		if partyState then partyState.phase else nil,
		me == nil or me.waiting,
		not eventVisibleOf()
	)
	-- 撃破数の枠はロビーと途中参加の待機の間は隠す（前の戦闘の数をロビーへ持ち越さない。#159）
	getGui().frame.Visible =
		BattleStatus.gekihasuDasuOf(if partyState then partyState.phase else nil, me == nil or me.waiting)
	if active ~= state.active then
		GekihaEnshutsu.setActive(state, active, player:GetAttribute("Gekihasu"))
		if not active then
			stopAll()
			for _, bamen in GekihaEnshutsu.KANKI_BAMEN do
				KankiKanri.tomeru(bamen)
			end
			DaiEnshutsuKanri.owaru("Hikei")
			SumiobiHyoji.tomeru("Hikei")
			for _, callback in hazureta do
				callback()
			end
		else
			for _, callback in haitta do
				callback()
			end
		end
	end
end

-- 戦闘の出撃メンバーの間（isActive）から外れたとき（決着でリザルトへ・イベントシーン）に呼ぶ関数を渡す。
-- HikeiNoticeController.start が、拠点の制圧の知らせを枠ごと消すのに使う
function GekihaHyoji.onHazureru(callback: () -> ())
	table.insert(hazureta, callback)
end

-- 戦闘の出撃メンバーの間（isActive）に入ったときに呼ぶ関数を渡す。HikeiNoticeController.start が、段階の目標（#159）を
-- 残して出す枠を出し直すのに使う
function GekihaHyoji.onHairu(callback: () -> ())
	table.insert(haitta, callback)
end

-- 飾ってよいか（戦闘のフェーズの出撃メンバーで、イベントシーンを再生していない間）。HUDController が自分の秘計の払いを
-- 出すかを決めるのにも使う
function GekihaHyoji.isActive(): boolean
	return state.active
end

-- 演出を軽減するか（HUDController の秘計の払いも同じ決め方にする）
function GekihaHyoji.isKeigen(): boolean
	return isKeigen()
end

-- 「+N」1つを作る
local function buildKasan(index: number): Kasan
	local label = Ui.text({
		Name = `Kasan{index}`,
		AnchorPoint = Vector2.new(1, 0.5),
		Size = UDim2.fromOffset(KASAN_WIDTH, KASAN_HEIGHT),
		Font = Ui.Font.Heavy,
		TextSize = KASAN_SIZE,
		TextXAlignment = Enum.TextXAlignment.Right,
		TextColor3 = HudIsho.Color.Kin,
		ZIndex = 7,
		Visible = false,
		Active = false,
	})
	local stroke = HudIsho.rinkaku(label, 2)
	local scaler: UIScale = Ui.create("UIScale", { Name = "Shrink", Parent = label })
	return { label = label, stroke = stroke, scaler = scaler, tweens = {}, token = 0, busyUntil = 0 }
end

-- 短命の飾り1つを作る（斬線の線と、数字の残像の文字）
local function buildSoshoku(index: number): Soshoku
	local zanzo = Ui.text({
		Name = "Zanzo",
		Size = UDim2.fromScale(1, 1),
		Font = Ui.Font.Heavy,
		TextSize = COUNT_SIZE,
		TextColor3 = HudIsho.Color.Kohaku,
		Visible = false,
		Active = false,
	})
	local frame: Frame = Ui.create("Frame", {
		Name = `Soshoku{index}`,
		BackgroundColor3 = ZAN_COLOR,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 6,
		Visible = false,
		Active = false,
	}, {
		-- 斬線の両端を薄くする
		Ui.create("UIGradient", {
			Transparency = HudIsho.sequence({ { 0, 1 }, { 0.2, 0 }, { 0.8, 0 }, { 1, 1 } }),
		}),
		zanzo,
	})
	return { frame = frame, zanzo = zanzo, tweens = {}, token = 0, busyUntil = 0 }
end

-- 撃破の表示の枠（Gekihasu）を作る。HUDController が HUD の ScreenGui に入れる。置き場所は HUDController
-- （Ui.fitTouchLayout。PC は TouchLayout.pcGekihasuOf、タッチの配置は TouchLayout.touchGekihasuOf）
function GekihaHyoji.build(): Frame
	-- 数字は斜めの太字と傾きで大きく見せ、右寄せにする（位置と大きさは layoutFrame）
	local count = Ui.text({
		Name = "Count",
		AnchorPoint = Vector2.new(1, 0.5),
		Font = COUNT_FONT,
		Rotation = COUNT_ROTATION,
		TextSize = COUNT_SIZE,
		TextXAlignment = Enum.TextXAlignment.Right,
		Text = "0",
		ZIndex = 5,
		Active = false,
	})
	HudIsho.kinMoji(count, 2.5)
	local countScale: UIScale = Ui.create("UIScale", { Name = "Punch", Parent = count })
	-- 「撃破」は朱の印に白抜きの縦書きで置く（大きさと位置は layoutFrame）
	local label = Ui.text({
		Name = "Label",
		Font = Ui.Font.Heavy,
		Rotation = LABEL_ROTATION,
		TextSize = GekihaEnshutsu.LABEL_TATE_SIZE,
		TextColor3 = Color3.new(1, 1, 1),
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		LineHeight = 1,
		MojiKey = "Hud.GekihasuTate",
		ZIndex = 5,
		Active = false,
	})
	HudIsho.rinkaku(label, 1.5)
	label.BackgroundColor3 = HudIsho.Color.Shu
	label.BackgroundTransparency = 0.05
	label.BorderSizePixel = 0
	Ui.create("UICorner", { CornerRadius = UDim.new(0, 4), Parent = label })
	local obi = HudIsho.obi({
		Name = "Obi",
		Position = UDim2.fromOffset(0, OBI_TOP),
		Size = UDim2.new(1, 0, 0, waku.height),
		ZIndex = 1,
	}, OBI_TRANSPARENCY, "Left")
	local fuchi = HudIsho.kirikomi({
		Name = "Fuchi",
		Position = UDim2.fromOffset(waku.width / 2, OBI_TOP),
		Size = UDim2.fromOffset(waku.width, 1),
		ZIndex = 2,
	}, HudIsho.Color.Kinzoku, 0, "Left")
	local kirikomi = HudIsho.kirikomi({
		Name = "Kirikomi",
		Size = UDim2.fromOffset(waku.kirikomiLength, 3),
		ZIndex = 3,
	}, HudIsho.Color.Kohaku, KIRIKOMI_ANGLE, "Left")
	local hikari: Frame = Ui.create("Frame", {
		Name = "Hikari",
		AnchorPoint = Vector2.new(1, 0.5),
		BackgroundColor3 = HudIsho.Color.Kohaku,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 2,
		Active = false,
	}, {
		Ui.create("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
		Ui.create("UIGradient", {
			Transparency = HudIsho.sequence({ { 0, 1 }, { 0.5, 0.2 }, { 1, 1 } }),
		}),
	})

	local kasanList: { Kasan } = {}
	local soshokuList: { Soshoku } = {}
	local children: { Instance } = { obi, fuchi, hikari, kirikomi, count, label }
	for index = 1, params.KasanMax do
		local kasan = buildKasan(index)
		table.insert(kasanList, kasan)
		table.insert(children, kasan.label)
	end
	for index = 1, params.SoshokuMax do
		local soshoku = buildSoshoku(index)
		table.insert(soshokuList, soshoku)
		table.insert(children, soshoku.frame)
	end
	local frame: Frame = Ui.create("Frame", {
		Name = "Gekihasu",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -MARGIN, 1, -MARGIN),
		Size = UDim2.fromOffset(waku.width, waku.height),
		BackgroundTransparency = 1,
		Active = false,
	}, children)

	gui = {
		frame = frame,
		count = count,
		countScale = countScale,
		label = label,
		obi = obi,
		fuchi = fuchi,
		kirikomi = kirikomi,
		hikari = hikari,
		kasan = kasanList,
		soshoku = soshokuList,
	}
	layoutFrame()
	return frame
end

-- 撃破数と配置の変化を購読して始める。isEventVisible は HUD を出しているか（イベントシーンの再生中でないか）
function GekihaHyoji.start(isEventVisible: () -> boolean)
	eventVisibleOf = isEventVisible
	-- 節目の歓声の素材を先に読み込んでおく（HokokuOtoKanri.start も呼ぶ。2回目からは何もしない）
	KankiKanri.start()
	for index = 1, params.OtoMax do
		local sound = Instance.new("Sound")
		sound.Name = `GekihaOto{index}`
		sound.Parent = SoundService
		table.insert(otoSlots, { sound = sound, fushime = false })
	end
	player:GetAttributeChangedSignal("Gekihasu"):Connect(onGekihasu)
	player:GetAttributeChangedSignal(GekihaEnshutsu.SYNC_ATTRIBUTE):Connect(onSync)
	-- 演出の軽減を切り替えたら、出している飾りを止める（次の飾りから切り替える）
	player:GetAttributeChangedSignal(GekihaEnshutsu.KEIGEN_ATTRIBUTE):Connect(stopAll)
	pcall(function()
		GuiService:GetPropertyChangedSignal("ReducedMotionEnabled"):Connect(stopAll)
	end)
	PartyClient.changed:Connect(GekihaHyoji.refreshActive)
	Ui.onTouchLayoutChanged(applyTouchLayout)
	Ui.onSafeAreaChanged(refreshWaku)
	Ui.onTopbarChanged(refreshWaku)
	-- 自分の秘計の帯か拠点の制圧の払いか危機が始まったら、出している節目の帯を打ち切る（大演出は同時に1件）
	DaiEnshutsuKanri.onUchikiri("Fushime", uchikiriMidashi)
	applyTouchLayout(Ui.touchLayout())
	local raw = player:GetAttribute("Gekihasu")
	setCount(raw)
	GekihaEnshutsu.sync(state, raw)
	GekihaHyoji.refreshActive()
end

return GekihaHyoji
