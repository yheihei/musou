--!strict
-- 出撃と帰還でサーバーを移ってきた人の画面（#187）。計算は ReplicatedStorage.Shared.ShutsugekiIdo。
--
-- - 入室したときの切符（TeleportData）を1回だけ読む。切符を持って着いた人にはタイトル画面を出さない（TitleController）
-- - 出撃の切符で着いた人は、着いたサーバーが切符のとおりに出撃するまでロビーのフェーズにいる。その間は黒い覆いを出し、
--   出撃前の画面を出さない（SelectionController）。出撃メンバーとしてロビー以外のフェーズを見たら覆いを外す
-- - サーバーがあきらめたとき（workspace の Attribute）と期限（Config.Ido.ErabiKigen）でも覆いを外し、出撃前の画面に任せる
-- - 切符はクライアントの値なので、ここで決めるのは本人の画面だけ
-- - 確認用に、LocalPlayer の Attribute の IdoGamen に、読んだ切符の種類（kippu）・覆いを出したか（ooi）・覆いを外した
--   入室からの秒（hazushita）を書く

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")

local Config = require(ReplicatedStorage.Shared.Config)
local ShutsugekiIdo = require(ReplicatedStorage.Shared.ShutsugekiIdo)
local PartyClient = require(script.Parent.PartyClient)
local Ui = require(script.Parent.Ui)

local IdoClient = {}

local kippu: ShutsugekiIdo.Kippu? = nil
-- 出撃メンバーとしてロビー以外のフェーズを見たか
local shutsugekiMita = false
local hajime = os.clock()
local ooi: ScreenGui? = nil
local changed = Instance.new("BindableEvent")

local function kiroku(text: string)
	Players.LocalPlayer:SetAttribute("IdoGamen", text)
end

-- 切符からの出撃を待つ間が終わったときに発火する
IdoClient.changed = changed.Event

-- 入室したときの切符。切符を持たずに入ったら nil
function IdoClient.kippu(): ShutsugekiIdo.Kippu?
	return kippu
end

-- 切符からの出撃を待つ間か
function IdoClient.machi(): boolean
	return ShutsugekiIdo.shutsugekiMachi(
		kippu,
		shutsugekiMita,
		workspace:GetAttribute(ShutsugekiIdo.TOCHAKU_ATTRIBUTE),
		os.clock() - hajime
	)
end

local function refresh()
	local state = PartyClient.get()
	local me = PartyClient.me()
	if state and state.phase ~= "Lobby" and me and not me.waiting then
		shutsugekiMita = true
	end
	local current = ooi
	if current and not IdoClient.machi() then
		ooi = nil
		current:Destroy()
		kiroku(`kippu=Shutsugeki ooi=true hazushita={string.format("%.1f", os.clock() - hajime)} mita={shutsugekiMita}`)
		changed:Fire()
	end
end

function IdoClient.start()
	local ok, data = pcall(function()
		return TeleportService:GetLocalPlayerTeleportData()
	end)
	kippu = if ok then ShutsugekiIdo.yomu(data) else nil
	hajime = os.clock()
	local current = kippu
	if not IdoClient.machi() then
		kiroku(`kippu={if current then current.shurui else "Nashi"} ooi=false`)
		return
	end
	kiroku("kippu=Shutsugeki ooi=true")
	local screen = Ui.screenGui("IdoOoi", Ui.Layer.Ido, {
		Ui.create("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Color3.new(0, 0, 0),
			BorderSizePixel = 0,
			Active = true,
		}),
	})
	screen.IgnoreGuiInset = true
	ooi = screen
	PartyClient.changed:Connect(refresh)
	workspace:GetAttributeChangedSignal(ShutsugekiIdo.TOCHAKU_ATTRIBUTE):Connect(refresh)
	task.delay(Config.Ido.ErabiKigen, refresh)
	refresh()
end

return IdoClient
