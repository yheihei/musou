--!strict
-- 戦闘の HUD の操作の案内を出す時刻と消す時刻の判断（#182 の PM判断 10/21 09:50。HUD の監査の 13）。Roblox の API は使わない。
-- 案内（ボタン表記と操作の名前の行。HUDController）はいつも出さず、出撃の開始（戦闘の操作を受け付け始めたとき）と、
-- 入力の種類が変わって案内の表記（キーボードとマウスか、ゲームパッドか）が替わったときに、Config.luau の SosaAnnai 節の
-- ShowSeconds 秒だけ出して、FadeSeconds 秒で薄くして消す。消えている間は小さい「操作」の札を出し、札（とキーとボタン。
-- InputMap.Sosa）で出し直す。慣れた人には戦場に重なる説明を出し続けず、初めての人は札から操作を見直せるようにする。
--
-- - 表記は入力の種類から決める（hyokiOf）。タッチの入力はキーボードの表記で出す（Ui.label と同じ）。タッチの配置
--   （スマホの操作ボタンを出している間）は表記を持たず、案内も札も出さない（操作ボタンに名前がある）
-- - 入力の種類が変わって自動で出すのは、その出撃でまだ自動で出していない表記だけにする（キーボードとゲームパッドを
--   行き来しても、それぞれ1回まで。案内を何度も出し直さない）
-- - 札（とキーとボタン）は、出しきっている案内を今から薄くして消し、消えている（薄くしている途中の）案内を出し直す
-- - 戦闘の外（ロビー・リザルト・イベントシーン・待機中）では、案内も札も出さない。次の出撃で自動で出した表記を数え直す

local Config = require("./Config")

local SosaAnnai = {}

-- 案内の表記の種類（Ui.label の入力の種類のうち、案内の文が替わるもの）
export type Hyoki = "Keyboard" | "Gamepad"
-- 案内を出した理由。出撃の開始・入力の種類の変化・札（とキーとボタン）
export type Riyu = "Shutsugeki" | "Nyuryoku" | "Fuda"

export type State = {
	-- 戦闘の操作を受け付けている間（出撃の開始から戦闘の外へ出るまで）か
	sentochu: boolean,
	-- 今の表記。タッチの配置の間は nil（案内も札も出さない）
	hyoki: Hyoki?,
	-- 案内を薄くし始める時刻（出していなければ nil）
	fadeAt: number?,
	-- 最後に出した理由と、この出撃で出した回数（確かめる用）
	riyu: Riyu?,
	kaisu: number,
	-- この出撃で、自動で（出撃の開始と入力の種類の変化で）出した表記
	jido: { [Hyoki]: boolean },
}

export type View = {
	-- 案内の濃さ（1 で出しきり、0 で消えている。薄くしている間はその間の値）
	koi: number,
	-- 薄くしている途中か
	usureru: boolean,
	-- 小さい「操作」の札を出すか（戦闘中で、案内が消えきっているとき）
	fuda: boolean,
}

function SosaAnnai.new(): State
	return { sentochu = false, hyoki = "Keyboard", fadeAt = nil, riyu = nil, kaisu = 0, jido = {} }
end

-- 入力の種類（Ui.inputKind の "Keyboard"・"Gamepad"・"Touch"）と、タッチの配置か から、案内の表記。タッチの配置なら nil
function SosaAnnai.hyokiOf(kind: string, touchLayout: boolean): Hyoki?
	if touchLayout then
		return nil
	end
	return if kind == "Gamepad" then "Gamepad" else "Keyboard"
end

local function show(state: State, now: number, riyu: Riyu, p: Config.SosaAnnaiSection)
	state.fadeAt = now + p.ShowSeconds
	state.riyu = riyu
	state.kaisu += 1
end

-- 出撃の開始（戦闘の操作を受け付け始めた）。自動で出した表記を数え直し、表記があれば（タッチの配置でなければ）案内を出す
function SosaAnnai.start(state: State, now: number, hyoki: Hyoki?, params: Config.SosaAnnaiSection?)
	local p = params or Config.SosaAnnai
	state.sentochu = true
	state.hyoki = hyoki
	state.fadeAt = nil
	state.riyu = nil
	state.kaisu = 0
	table.clear(state.jido)
	if hyoki then
		state.jido[hyoki] = true
		show(state, now, "Shutsugeki", p)
	end
end

-- 戦闘の外へ出た。案内も札も出さない
function SosaAnnai.stop(state: State)
	state.sentochu = false
	state.fadeAt = nil
end

-- 表記が替わった（入力の種類が変わったか、タッチの配置が替わった）。戦闘中で、この出撃でまだ自動で出していない表記なら
-- 案内を出し、出したかを返す。タッチの配置になったら、出している案内を消す（戻っても、出した表記なら札だけにする）
function SosaAnnai.setHyoki(state: State, now: number, hyoki: Hyoki?, params: Config.SosaAnnaiSection?): boolean
	local p = params or Config.SosaAnnai
	if hyoki == state.hyoki then
		return false
	end
	state.hyoki = hyoki
	if not hyoki then
		state.fadeAt = nil
		return false
	end
	if not state.sentochu or state.jido[hyoki] then
		return false
	end
	state.jido[hyoki] = true
	show(state, now, "Nyuryoku", p)
	return true
end

-- 今の見た目
function SosaAnnai.viewOf(state: State, now: number, params: Config.SosaAnnaiSection?): View
	local p = params or Config.SosaAnnai
	if not state.sentochu or not state.hyoki then
		return { koi = 0, usureru = false, fuda = false }
	end
	local fadeAt = state.fadeAt
	if not fadeAt then
		return { koi = 0, usureru = false, fuda = true }
	end
	if now < fadeAt then
		return { koi = 1, usureru = false, fuda = false }
	end
	if now < fadeAt + p.FadeSeconds then
		return { koi = 1 - (now - fadeAt) / p.FadeSeconds, usureru = true, fuda = false }
	end
	return { koi = 0, usureru = false, fuda = true }
end

-- 札（とキーとボタン）を押した。出しきっている案内は今から薄くして消し、消えている（薄くしている途中の）案内は出し直す。
-- 出し直したかを返す。戦闘の外とタッチの配置では何もしない
function SosaAnnai.toggle(state: State, now: number, params: Config.SosaAnnaiSection?): boolean
	local p = params or Config.SosaAnnai
	if not state.sentochu or not state.hyoki then
		return false
	end
	local view = SosaAnnai.viewOf(state, now, p)
	if view.koi > 0 and not view.usureru then
		state.fadeAt = now
		return false
	end
	show(state, now, "Fuda", p)
	return true
end

-- 次に見た目が変わる時刻（薄くし始める時刻か、消えきる時刻）。この先変わらなければ nil
function SosaAnnai.nextChangeOf(state: State, now: number, params: Config.SosaAnnaiSection?): number?
	local p = params or Config.SosaAnnai
	local fadeAt = state.fadeAt
	if not state.sentochu or not state.hyoki or not fadeAt then
		return nil
	end
	if now < fadeAt then
		return fadeAt
	end
	local endAt = fadeAt + p.FadeSeconds
	if now < endAt then
		return endAt
	end
	return nil
end

return SosaAnnai
