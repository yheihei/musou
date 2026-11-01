--!strict
-- 奥義のボタンを押した指が、奥義を出すタップか、カメラの操作かを決める。Roblox の API は使わない（#144 の PM判断 2026-11-01 17:00。
-- 本人がカメラの操作中に間違って奥義が出ると報告した）。指の入力はクライアントの TouchControlsController が渡す。
-- 値は Config.luau の TouchControls 節の OugiTapMoveMax・OugiTapTimeMax にある。
--
-- - ボタンの InputBegan は、ほかの場所で始めた指がボタンの上へ動いてきたときにも届き、そのとき UserInputState は Begin でない
--   （Roblox の PlayerModule の前の TouchJump が同じ理由で Begin かを確かめていた）。Begin でない指は押したことにしない（Yokogiri）。
--   どの端末でも同じ
-- - タブレット（mode が Tap）は、ボタンの上で始めた指を離した瞬間に出す。押した瞬間には、指がカメラを動かすつもりかを
--   見分けられないので。始めた点からの一番遠い移動が OugiTapMoveMax 以内で、始めてから OugiTapTimeMax 秒以内の指だけ。
--   途中で超えたら、その指を捨てる（Drag。戻ってきても出さない）。OugiTapTimeMax は、親指を置いたまま休めてから離したときに
--   出さないため
-- - タブレットでない端末（mode が Oshi）は、今までどおり押した瞬間に出す（iPhone の手触りを変えない）。2本目の指では出さない
-- - 指ごとに別に見るので、移動・カメラ・攻撃の指が同時にあっても関係しない。別の指の移動や離した知らせは何もしない
-- - 2本の指で同時に押していても、タップ1回で出すのは1回（出した後に離した、同時に押していた指では出さない）

local Config = require("./Config")

local OugiTap = {}

-- 指の入力の状態（InputObject.UserInputState の名前）
export type Jotai = "Begin" | "Change" | "End" | "Cancel" | string

-- 出すときの決まり。Tap は離した瞬間にタップかを見て出す、Oshi は押した瞬間に出す
export type Mode = "Tap" | "Oshi"

-- 判定の結果。Tap は奥義を送る。Oshita は指を覚えた（送らない。押した見た目にする）。ほかは送らない理由
export type Hantei = "Tap" | "Oshita" | "Yokogiri" | "Drag" | "Nagaoshi" | "Torikeshi"

type Yubi = {
	x: number,
	y: number,
	at: number,
	mode: Mode,
	-- 同時に押していた別の指で出した後か
	sumi: boolean,
}

export type State = {
	yubi: { [any]: Yubi },
}

function OugiTap.new(): State
	return { yubi = {} }
end

-- 指 yubi を覚えているか（押した見た目にする指か）
function OugiTap.isOshite(state: State, yubi: any): boolean
	return state.yubi[yubi] ~= nil
end

local function movedTooFar(finger: Yubi, x: number, y: number, moveMax: number): boolean
	local dx, dy = x - finger.x, y - finger.y
	return dx * dx + dy * dy > moveMax * moveMax
end

-- 同時に押している指を、もう出さない指にする
local function spendOthers(state: State)
	for _, finger in state.yubi do
		finger.sumi = true
	end
end

-- ボタンに指が届いた（InputBegan）。jotai はそのときの UserInputState の名前。指がもう離れていれば（End。届くのが遅れた）、
-- 移動を測れないので短いタップとして扱う
function OugiTap.began(state: State, yubi: any, jotai: Jotai, x: number, y: number, now: number, mode: Mode): Hantei?
	if state.yubi[yubi] then
		return nil
	end
	local first = next(state.yubi) == nil
	if jotai == "End" then
		if mode == "Oshi" and not first then
			return nil
		end
		spendOthers(state)
		return "Tap"
	elseif jotai == "Cancel" then
		return "Torikeshi"
	elseif jotai ~= "Begin" then
		return "Yokogiri"
	end
	state.yubi[yubi] = { x = x, y = y, at = now, mode = mode, sumi = false }
	return if mode == "Oshi" and first then "Tap" else "Oshita"
end

-- 指が動いた。ボタンの上で始めた指でなければ何もしない。動きすぎたら指を捨てて Drag を返す。params を省くと Config を使う
function OugiTap.moved(state: State, yubi: any, x: number, y: number, params: Config.TouchControlsSection?): Hantei?
	local finger = state.yubi[yubi]
	if not finger or finger.mode ~= "Tap" then
		return nil
	end
	local p = params or Config.TouchControls
	if movedTooFar(finger, x, y, p.OugiTapMoveMax) then
		state.yubi[yubi] = nil
		return "Drag"
	end
	return nil
end

-- 指を離した（cancelled なら取り消された）。タップなら Tap を返す。ボタンの上で始めた指でなければ何もしない。
-- params を省くと Config を使う
function OugiTap.ended(
	state: State,
	yubi: any,
	x: number,
	y: number,
	now: number,
	cancelled: boolean,
	params: Config.TouchControlsSection?
): Hantei?
	local finger = state.yubi[yubi]
	if not finger then
		return nil
	end
	state.yubi[yubi] = nil
	if finger.mode ~= "Tap" then
		return nil
	end
	local p = params or Config.TouchControls
	if cancelled then
		return "Torikeshi"
	elseif movedTooFar(finger, x, y, p.OugiTapMoveMax) then
		return "Drag"
	elseif now - finger.at > p.OugiTapTimeMax then
		return "Nagaoshi"
	elseif finger.sumi then
		return nil
	end
	spendOthers(state)
	return "Tap"
end

-- 覚えている指を全部忘れる（ボタンを隠したとき・窓の焦点が外れたとき。奥義は出さない）
function OugiTap.clear(state: State)
	table.clear(state.yubi)
end

return OugiTap
