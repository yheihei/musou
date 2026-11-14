--!strict
-- 出撃と帰還でサーバーを移る人の画面（#187）。切符の計算は ReplicatedStorage.Shared.ShutsugekiIdo、
-- 読み込み表示の決まり（段階・試行の番号・覆いを外す条件・文）は ReplicatedStorage.Shared.IdoHyoji。
--
-- - 入室したときの切符（TeleportData）を1回だけ読む。切符を持って着いた人にはタイトル画面を出さない（TitleController）
-- - 出撃か帰還を押したら（IdoClient.osu）、移動になるときは押した直後から覆い（見出しと状態の 1 行と 3 つの点）を出す。
--   サーバーが送る人の Player の Attribute（IdoHyoji.ATTRIBUTE）に置く知らせで、保存の待ち・接続・やり直しへ進め、
--   失敗の知らせで覆いを外して、理由と今いる場所を画面の上に出す。押していない同行者も同じ知らせで覆いが出る
-- - 切符を持って着いた人は、準備が済むまで覆いを出す。出撃は、出撃メンバーとしてロビー以外のフェーズを見たら外す。
--   サーバーがあきらめたとき（workspace の Attribute）と期限でも外し、出撃前の画面に任せる。帰還は、PartyState と自分の
--   キャラクターがそろったら外す（募集を使うロビーでは空の PartyState が届くので、自分がメンバーにいるかは見ない）
-- - Roblox の移動画面には、止まった絵の覆い（見出しと「サーバーへ接続しています」）を TeleportService:SetTeleportGui で
--   引き継ぐ。移動はサーバーが始めるので、移る向き（戦闘のサーバーなら帰還、そうでなければ出撃）で前もって渡しておく。
--   着いた側は GetArrivingTeleportGui で受け取り、動く覆いを出してから捨てる（中のスクリプトは動かないので、点は止まる）
-- - 覆いは画面の入力を止めるが、Roblox のメニューは塞がない。覆いの間は、出撃・帰還・選択を送らない（busy）
-- - 期限は覆いと操作の止めを外すだけで、送り直さない
-- - 移れなかった理由と今いる場所の文は、画面の上に浮かせて出す（IdoShirase.Bun）。出撃前の画面を出している間は、その画面が
--   パネルの中に出すので浮いた文は隠す（shippai・shiraseAzukaru。パネルの見出しに重ねない。#187 の PM判断 2026-11-12）
-- - 切符はクライアントの値なので、ここで決めるのは本人の画面だけ
-- - 計測は、終わるたびに LocalPlayer の Attribute の IdoGamen と出力（[IdoKeisoku]）に 1 行で書く。
--   kippu は読んだ切符の種類、ooi は着いたときに覆いを出したか、tgui は引き継いだ移動画面を受け取ったか、
--   hayai はスクリプトの開始から着いたときの覆いまでの秒、hyoji は操作から最初の表示、hozon は保存の待ち（サーバーの値）、
--   ido は移動の開始（接続の知らせ）から到着（着いた側のこのスクリプトの開始）、junbi は到着から操作できるまで、
--   moto・saki は送った側と着いた側の版（読み込み表示の版/プレースの版）、kekka は終わり方（理由/今いる場所）

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")

-- 着いた時刻（このスクリプトを読み込んだとき）
local tsuitaMs = DateTime.now().UnixTimestampMillis
local hajime = os.clock()

local Config = require(ReplicatedStorage.Shared.Config)
local IdoHyoji = require(ReplicatedStorage.Shared.IdoHyoji)
local ShutsugekiIdo = require(ReplicatedStorage.Shared.ShutsugekiIdo)
local PartyClient = require(script.Parent.PartyClient)
local Ui = require(script.Parent.Ui)

local IdoClient = {}

type Ooi = {
	screen: ScreenGui,
	maku: Frame,
	midashi: TextLabel,
	jotai: TextLabel,
	ten: { Frame },
}

-- 送った側から持ち越す計測は、これより古ければ今の移動のものとして読まない（ミリ秒）
local KEISOKU_FURUI = 10 * 60 * 1000
-- 点の大きさと間（ピクセル）
local TEN = 10
local TEN_AIDA = 16

local kippu: ShutsugekiIdo.Kippu? = nil
local state = IdoHyoji.new()
-- 出撃メンバーとしてロビー以外のフェーズを見たか
local shutsugekiMita = false
-- 着いたサーバーが出撃を中止したのを見て、文を出したか（同じ中止で出し直さない）
local chushiMita = false
local ooi: Ooi? = nil
local ugoki: RBXScriptConnection? = nil
-- Roblox の移動画面に引き継ぐ、止まった絵の覆いと、その種類
local idoGui: ScreenGui? = nil
local idoGuiShurui: IdoHyoji.Shurui? = nil
local shirase: TextLabel? = nil
local shiraseToken = 0
-- 出している失敗の文と、消す時刻（os.clock）。出していなければ nil
local shiraseBun: string? = nil
local shiraseMade = 0
-- 失敗の文を、出撃前の画面が自分のパネルの中に出しているか（その間、浮いた文は出さない。見出しに重ねない）
local azukari = false
-- 最後に帰還の試行が終わった時刻（os.clock。「公開ロビーへ戻る」の連打の抑止に使う）
local kikanOwattaAt: number? = nil
local changed = Instance.new("BindableEvent")

-- 計測
local tgui = false
local hayai: number? = nil
-- 押した時刻（os.clock）と、押してから最初に描くフレームまでの秒
local oshitaAt: number? = nil
-- 押したときのフェーズ（押した直後に、移動せずにフェーズが変わったかを見る）
local oshitaPhase: string? = nil
local hyoji: number? = nil
-- 送った側から持ち越した値
local mochikoshi: { ban: number?, hyoji: number?, hozon: number?, ido: number?, moto: string? } = {}

local function han(): string
	return `{IdoHyoji.HAN}/{game.PlaceVersion}`
end

-- 覆いの間が始まったか終わったとき、試行が終わったとき（出撃前の画面とリザルトが、出し直しと押し直しに使う）に発火する
IdoClient.changed = changed.Event

-- 入室したときの切符。切符を持たずに入ったら nil
function IdoClient.kippu(): ShutsugekiIdo.Kippu?
	return kippu
end

-- 出撃前の画面を隠す間か（サーバーが移動を知らせた後と、着いた後の準備の間。押した直後は隠さない）
function IdoClient.machi(): boolean
	return IdoHyoji.kakusu(state)
end

-- 覆いを出している間か（出撃・帰還・選択を送らない）
function IdoClient.busy(): boolean
	return IdoHyoji.busy(state)
end

-- 今出している失敗の文（理由と今いる場所）と、その番号（終わった回数。同じ文が続いても見分ける）、消すまでの残りの秒。
-- 出していなければ nil
function IdoClient.shippai(): (string?, number, number)
	local nokori = shiraseMade - os.clock()
	if shiraseBun == nil or nokori <= 0 then
		return nil, state.owari, 0
	end
	return shiraseBun, state.owari, nokori
end

-- 失敗の文を、出撃前の画面がパネルの中に出すか。出している間は、画面の上の浮いた文を隠す（パネルの見出しに重ねない）
function IdoClient.shiraseAzukaru(value: boolean)
	azukari = value
	local label = shirase
	if label then
		label.Visible = shiraseBun ~= nil and not value
	end
end

-- 最後に帰還の試行が終わった時刻（os.clock）。まだ無ければ nil
function IdoClient.kikanOwatta(): number?
	return kikanOwattaAt
end

-- 最後に終わった試行（理由と今いる場所）。次に終わるまで残る（出撃前の画面が、中止の後の帰還の失敗の理由を常設するのに使う。#190）
function IdoClient.kekka(): IdoHyoji.Kekka?
	return state.kekka
end

-- 覆いの部品を作る。parent が nil なら、どこにも置かない（Roblox の移動画面に引き継ぐ絵）
local function buildOoi(parent: Instance?, shurui: IdoHyoji.Shurui, jotai: string): Ooi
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
	local midashi: TextLabel = Ui.create("TextLabel", {
		LayoutOrder = 1,
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Font = Ui.Font.Bold,
		TextSize = Ui.TextSize.Large,
		TextColor3 = Ui.Color.Text,
		TextWrapped = true,
		Text = IdoHyoji.midashi(shurui),
	})
	local jotaiLabel: TextLabel = Ui.create("TextLabel", {
		LayoutOrder = 3,
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Font = Ui.Font.Body,
		TextSize = Ui.TextSize.Body,
		TextColor3 = Ui.Color.Text,
		TextTransparency = 0.25,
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
			midashi,
			Ui.create("Frame", {
				LayoutOrder = 2,
				Size = UDim2.fromOffset(TEN * 3 + TEN_AIDA * 2, TEN),
				BackgroundTransparency = 1,
			}, ten),
			jotaiLabel,
		}),
	})
	local screen: ScreenGui = Ui.create("ScreenGui", {
		Name = "IdoOoi",
		DisplayOrder = Ui.Layer.Ido,
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, { maku })
	screen.Parent = parent
	return { screen = screen, maku = maku, midashi = midashi, jotai = jotaiLabel, ten = ten }
end

-- Roblox の移動画面に引き継ぐ覆いを渡しておく。移動のたびに渡し直す必要があるので、知らせが届くたびにも呼ぶ
local function watasu()
	local shurui = IdoHyoji.tsugi(workspace:GetAttribute(ShutsugekiIdo.SENTO_ATTRIBUTE) == true)
	local gui = idoGui
	if not gui or idoGuiShurui ~= shurui then
		if gui then
			gui:Destroy()
		end
		gui = buildOoi(nil, shurui, IdoHyoji.jotai("Setsuzoku", shurui, 0)).screen
		idoGui = gui
		idoGuiShurui = shurui
	end
	pcall(function()
		TeleportService:SetTeleportGui(gui)
	end)
end

local function kiroku(kekka: IdoHyoji.Kekka?)
	local shurui = if kekka then kekka.shurui elseif kippu then kippu.shurui else "Nashi"
	-- 着いた後の準備の終わりか（送った側から持ち越した値を添える）
	local junbi = kekka ~= nil
		and (
			kekka.riyu == "Dekita"
			or kekka.riyu == "Akirameta"
			or kekka.riyu == "Chushi"
			or kekka.riyu == "Yameta"
			or kekka.riyu == "JunbiKigen"
		)
	local text = string.format(
		"kippu=%s ooi=%s tgui=%s hayai=%s %s",
		if kippu then kippu.shurui else "Nashi",
		tostring(kippu ~= nil),
		tostring(tgui),
		if hayai then string.format("%.3f", hayai) else "-",
		IdoHyoji.keisokuBun({
			shurui = shurui,
			ban = if junbi then mochikoshi.ban elseif kekka and kekka.ban > 0 then kekka.ban else nil,
			hyoji = if junbi then mochikoshi.hyoji else hyoji,
			hozon = if junbi then mochikoshi.hozon else state.hozon,
			ido = if junbi then mochikoshi.ido else nil,
			junbi = if junbi then os.clock() - hajime else nil,
			moto = if junbi then mochikoshi.moto else han(),
			saki = if junbi then han() else nil,
			kekka = if kekka then `{kekka.riyu}/{kekka.basho}` else nil,
		})
	)
	Players.LocalPlayer:SetAttribute("IdoGamen", text)
	print(`[IdoKeisoku] {text}`)
end

-- 接続の知らせを受けたら、着いた側が移動の時間を出せるように、計測をサーバーをまたぐ設定に置く
local function mochikosu()
	local value = {
		ban = state.ban,
		shurui = state.shurui,
		hyoji = hyoji,
		hozon = state.hozon,
		okutta = DateTime.now().UnixTimestampMillis,
		moto = han(),
	}
	pcall(function()
		TeleportService:SetTeleportSetting(IdoHyoji.KEISOKU_SETTING, value)
	end)
end

-- 送った側が置いた計測を読む（1回だけ。読んだら消す）
local function mochikoshiYomu(shurui: string)
	local ok, value = pcall(function()
		return TeleportService:GetTeleportSetting(IdoHyoji.KEISOKU_SETTING)
	end)
	pcall(function()
		TeleportService:SetTeleportSetting(IdoHyoji.KEISOKU_SETTING, nil)
	end)
	if not ok or type(value) ~= "table" then
		return
	end
	local raw = value :: { [string]: unknown }
	local okutta = raw.okutta
	if raw.shurui ~= shurui or type(okutta) ~= "number" then
		return
	end
	local sa = tsuitaMs - okutta
	if sa < 0 or sa > KEISOKU_FURUI then
		return
	end
	mochikoshi = {
		ban = if type(raw.ban) == "number" then raw.ban else nil,
		hyoji = if type(raw.hyoji) == "number" then raw.hyoji else nil,
		hozon = if type(raw.hozon) == "number" then raw.hozon else nil,
		ido = sa / 1000,
		moto = if type(raw.moto) == "string" then raw.moto else nil,
	}
end

local function shiraseDasu(text: string)
	local label = shirase
	if not label then
		local created: TextLabel = Ui.create("TextLabel", {
			Name = "Bun",
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 12),
			Size = UDim2.fromScale(0.86, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundColor3 = Ui.Color.Panel,
			BackgroundTransparency = 0.1,
			BorderSizePixel = 0,
			Font = Ui.Font.Body,
			TextSize = Ui.TextSize.Body,
			TextColor3 = Ui.Color.Text,
			TextWrapped = true,
			Visible = false,
		}, {
			Ui.create("UISizeConstraint", { MaxSize = Vector2.new(560, math.huge) }),
			Ui.create("UIPadding", {
				PaddingTop = UDim.new(0, 10),
				PaddingBottom = UDim.new(0, 10),
				PaddingLeft = UDim.new(0, 14),
				PaddingRight = UDim.new(0, 14),
			}),
			Ui.create("UICorner", { CornerRadius = UDim.new(0, 8) }),
		})
		Ui.screenGui("IdoShirase", Ui.Layer.Ido, { created })
		shirase = created
		label = created
	end
	shiraseToken += 1
	local token = shiraseToken
	label.Text = text
	label.Visible = not azukari
	shiraseBun = text
	shiraseMade = os.clock() + Config.Ido.ShippaiHyoji
	task.delay(Config.Ido.ShippaiHyoji, function()
		if token == shiraseToken then
			shiraseBun = nil
			label.Visible = false
		end
	end)
end

local function shiraseKesu()
	shiraseToken += 1
	shiraseBun = nil
	if shirase then
		shirase.Visible = false
	end
end

local apply: (next: IdoHyoji.State) -> ()

-- 覆いを出している間、点を動かし、期限を見る（描画が止まっていても期限が来るように Heartbeat で回す）
local function onFrame()
	local current = ooi
	if not current then
		return
	end
	local now = os.clock()
	for index, ten in current.ten do
		local iso = (now / Config.Ido.TenShuki - (index - 1) / 3) % 1
		ten.BackgroundTransparency = 0.15 + 0.7 * math.abs(iso * 2 - 1)
	end
	apply(IdoHyoji.toki(state, now))
end

-- 状態に合わせて覆いを出し直す
local function egaku()
	local dan, shurui = state.dan, state.shurui
	local current = ooi
	if dan == nil or shurui == nil then
		if current then
			ooi = nil
			current.screen:Destroy()
		end
		if ugoki then
			ugoki:Disconnect()
			ugoki = nil
		end
		return
	end
	if not current then
		current = buildOoi(Players.LocalPlayer:WaitForChild("PlayerGui"), shurui, "")
		ooi = current
		shiraseKesu()
	end
	current.midashi.Text = IdoHyoji.midashi(shurui)
	current.jotai.Text = IdoHyoji.jotai(dan, shurui, state.kaisu)
	current.maku.BackgroundTransparency = if dan == "Oshita" then Config.Ido.UketsukeTomei else 0
	if not ugoki then
		ugoki = RunService.Heartbeat:Connect(onFrame)
	end
end

function apply(next: IdoHyoji.State)
	local mae = state
	if next == mae then
		return
	end
	state = next
	egaku()
	if next.dan == "Setsuzoku" and (mae.dan ~= "Setsuzoku" or mae.ban ~= next.ban) then
		mochikosu()
	end
	if next.owari ~= mae.owari then
		local kekka = next.kekka :: IdoHyoji.Kekka
		kiroku(kekka)
		if kekka.shurui == "Kikan" then
			kikanOwattaAt = os.clock()
		end
		local bun = IdoHyoji.shippaiBun(kekka)
		if bun then
			shiraseDasu(bun)
		end
		oshitaAt = nil
		hyoji = nil
	end
	-- 終わっただけ（押していない同行者に失敗の知らせだけが届いたとき）でも知らせる。失敗の文を出撃前の画面が出し直す
	if
		IdoHyoji.busy(next) ~= IdoHyoji.busy(mae)
		or IdoHyoji.kakusu(next) ~= IdoHyoji.kakusu(mae)
		or next.owari ~= mae.owari
	then
		changed:Fire()
	end
end

-- 出撃か帰還を押した。送ってよければ true（覆いを出している間は false。送らない）。
-- 移動になるときは、押した直後から覆いを出す
function IdoClient.osu(shurui: IdoHyoji.Shurui): boolean
	if IdoHyoji.busy(state) then
		return false
	end
	local party = PartyClient.get()
	local ninzu = 0
	for _, member in if party then party.members else {} do
		if not member.waiting then
			ninzu += 1
		end
	end
	local suru = IdoHyoji.idoSuru(
		shurui,
		workspace:GetAttribute(ShutsugekiIdo.SENTO_ATTRIBUTE) == true,
		workspace:GetAttribute(IdoHyoji.YUKOU_ATTRIBUTE) == true,
		party ~= nil and party.jogen ~= nil,
		ninzu
	)
	if suru then
		local now = os.clock()
		oshitaAt = now
		oshitaPhase = if party then party.phase else nil
		hyoji = nil
		watasu()
		apply((IdoHyoji.osu(state, shurui, now)))
		-- 覆いを置いてから、最初に描くフレームまでの秒
		RunService.RenderStepped:Once(function()
			if oshitaAt == now then
				hyoji = os.clock() - now
			end
		end)
	end
	return true
end

local function onTsuchi()
	local tsuchi = IdoHyoji.yomu(Players.LocalPlayer:GetAttribute(IdoHyoji.ATTRIBUTE))
	if not tsuchi then
		return
	end
	-- やり直しのたびにも渡し直す（引き継ぐ覆いは、移動のたびに渡す必要がある）
	watasu()
	apply(IdoHyoji.tsuchi(state, tsuchi, os.clock()))
end

-- フェーズと、着いた後の準備を見直す
local function refresh()
	local party = PartyClient.get()
	local me = PartyClient.me()
	if party and party.phase ~= "Lobby" and me and not me.waiting then
		shutsugekiMita = true
	end
	-- 着いたサーバーが、期待メンバーがそろわずに出撃を中止した（#190）。見たときに 1 回だけ、覆いを外して理由と今いる場所を出す
	-- （切符が読めずに覆いを出していない人にも出す。遅れて着いた人は、入室したときにもう置いてある値で同じ文になる）
	local chushi = workspace:GetAttribute(ShutsugekiIdo.TOCHAKU_ATTRIBUTE) == "Chushi"
	if chushi and not chushiMita then
		chushiMita = true
		apply(IdoHyoji.chushi(state))
	elseif not chushi then
		chushiMita = false
	end
	if state.dan == "Oshita" and party then
		-- 押した直後に、同じサーバーの中で出撃したか、ロビーへ戻った（移動しなかった）。押したときのフェーズと比べる
		-- （戦闘のサーバーのロビーから押した帰還は、ロビーのままなので外さない）
		if IdoHyoji.kirikaeta(state.shurui :: IdoHyoji.Shurui, oshitaPhase, party.phase) then
			apply(IdoHyoji.kirikae(state))
		end
	elseif state.dan == "Junbi" then
		if state.shurui == "Kikan" then
			-- 募集を使うロビーでは、どの組にもいない人に空の PartyState が届く（自分はメンバーにいない）ので、届いたことだけを見る
			if party and Players.LocalPlayer.Character then
				apply(IdoHyoji.junbiOwari(state, "Dekita"))
			end
			return
		end
		local jotai = workspace:GetAttribute(ShutsugekiIdo.TOCHAKU_ATTRIBUTE)
		if jotai == "Hajimeta" and me and me.waiting then
			-- 遅れて着いて、もう戦いが始まっていた。待機中の表示に任せる
			apply(IdoHyoji.junbiOwari(state, "Yameta"))
			return
		end
		-- 期限は IdoHyoji.toki が見るので、ここでは経過を 0 として合図だけを見る
		if not ShutsugekiIdo.shutsugekiMachi(kippu, shutsugekiMita, jotai, 0) then
			apply(
				IdoHyoji.junbiOwari(
					state,
					if shutsugekiMita
						then "Dekita"
						elseif jotai == "Akirameta" then "Akirameta"
						elseif jotai == "Chushi" then "Chushi"
						else "Yameta"
				)
			)
		end
	end
end

-- 入室したときの切符を読み、切符を持って着いていたら覆いを出す。ほかの読み込みより先に呼ぶ（init.client）
local function hayaiNaka()
	local ok, data = pcall(function()
		return TeleportService:GetLocalPlayerTeleportData()
	end)
	kippu = if ok then ShutsugekiIdo.yomu(data) else nil
	local okGui, arriving = pcall(function()
		return TeleportService:GetArrivingTeleportGui()
	end)
	local current = kippu
	if current then
		mochikoshiYomu(current.shurui)
		apply(IdoHyoji.tsuita(state, current.shurui, os.clock()))
		hayai = os.clock() - hajime
	end
	if okGui and typeof(arriving) == "Instance" then
		-- 引き継いだ移動画面は、動く覆いを出してから捨てる
		tgui = true
		pcall(function()
			arriving:Destroy()
		end)
	end
	if not current then
		kiroku(nil)
	end
end

-- ほかのすべての読み込みより先に走るので、ここの失敗でクライアントの開始を止めない
function IdoClient.hayai()
	local ok, message = pcall(hayaiNaka)
	if not ok then
		warn(`IdoClient: 着いたときの読み込み表示を出せなかった（{tostring(message)}）`)
	end
end

function IdoClient.start()
	local player = Players.LocalPlayer
	watasu()
	workspace:GetAttributeChangedSignal(ShutsugekiIdo.SENTO_ATTRIBUTE):Connect(watasu)
	player:GetAttributeChangedSignal(IdoHyoji.ATTRIBUTE):Connect(onTsuchi)
	onTsuchi()
	PartyClient.changed:Connect(refresh)
	workspace:GetAttributeChangedSignal(ShutsugekiIdo.TOCHAKU_ATTRIBUTE):Connect(refresh)
	player.CharacterAdded:Connect(refresh)
	-- 拒否で消すのは、押した直後の表示だけ（理由は出撃前の画面が出す）
	local rejected = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("SelectionRejected") :: RemoteEvent
	rejected.OnClientEvent:Connect(function()
		apply(IdoHyoji.kyohi(state))
	end)
	refresh()
end

return IdoClient
