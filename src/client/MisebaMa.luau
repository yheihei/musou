--!strict
-- 見せ場の間（#674）。戦闘の途中で、カメラを数秒だけ奪って出来事を見せる間、自分の操作と HUD を止める共通の口。
-- イベントシーンと違い、戦闘のフェーズは変わらない。ここが止めるのは自分の画面だけで、将・兵・段の秒は、見せ場を出すサーバーの側が
-- SentoTomari で同じ間だけ止める（#680。橋の爆破は HashiService）。何を見せるか・カメラの動きは MisebaCamera と呼ぶ側が持つ。
--
-- - hajimeru(byo, modosu) で始め、byo 秒で必ず終わる（呼ぶ側が止め忘れても、エラーで落ちても終わる）。早く終える時は owaru。
--   終わる道はここの owaru 1 つで、何度呼んでもよい。modosu（カメラなどを戻す処理）が失敗しても、操作と HUD は戻る
-- - 間の操作: 攻撃・チャージ・ガード・奥義・秘計は InputController が送らない（押しっぱなしは離した扱い。押し直すまで始めない）。
--   移動とジャンプは、標準の操作の直後に毎コマ 0 を書いて止める。歩く速さ・割り当て（ContextActionService）・選んでいるボタンは
--   触らないので、戻し忘れが起きない
-- - 間かどうかは isChu で読み、替わったら changed（始まりは true、終わりは false）が発火する。HUD・ミニマップ・戦況・タッチの
--   操作ボタン・カメラを送る処理などは、これで隠れる・止まる

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local MisebaMa = {}

local changedEvent = Instance.new("BindableEvent")
MisebaMa.changed = changedEvent.Event

local TOMARU_STEP = "MisebaMaTomaru"

local chu = false
-- 始めるたび・終わるたびに進める通し番号。前の間の時間切れで、後の間を終わらせない
local kai = 0
local modosuShori: (() -> ())? = nil

-- 標準の操作（ControlModule）が書いた移動とジャンプを、毎コマ消す
local function tomaru()
	local player = Players.LocalPlayer
	player:Move(Vector3.zero, false)
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.Jump = false
	end
end

-- 見せ場の間か
function MisebaMa.isChu(): boolean
	return chu
end

-- 間を終える。間でなければ何もしない
function MisebaMa.owaru()
	if not chu then
		return
	end
	chu = false
	kai += 1
	local shori = modosuShori
	modosuShori = nil
	pcall(function()
		RunService:UnbindFromRenderStep(TOMARU_STEP)
	end)
	if shori then
		local ok, err = pcall(shori)
		if not ok then
			warn(`[MisebaMa] 見せ場から戻す処理に失敗した: {err}`)
		end
	end
	changedEvent:Fire(false)
end

-- byo 秒の間を始める。modosu は終わる時に 1 度だけ呼ぶ。もう間なら始めずに false
function MisebaMa.hajimeru(byo: number, modosu: () -> ()): boolean
	if chu then
		return false
	end
	chu = true
	kai += 1
	local ima = kai
	modosuShori = modosu
	task.delay(math.max(byo, 0), function()
		if kai == ima then
			MisebaMa.owaru()
		end
	end)
	RunService:BindToRenderStep(TOMARU_STEP, Enum.RenderPriority.Input.Value + 1, tomaru)
	changedEvent:Fire(true)
	return true
end

return MisebaMa
