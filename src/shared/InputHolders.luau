--!strict
-- 押している間続く操作（通常攻撃とガード）の、押している入力の持ち方（#56 の PM判断 2026-10-27 13:51 の3）。
-- InputController が通常攻撃とガードに1つずつ持つ。Roblox に依存しない（Lune のテストで確かめる）。
--
-- - キーとゲームパッドは、入力の種類（UserInputType の名前。Keyboard・Gamepad1・MouseButton1 など）とキー（KeyCode の名前）の
--   組ごとに覚える。LeftShift と RightShift、キーボードの Shift とゲームパッドの L1、2台のゲームパッドの L1 は別に数える
-- - タッチの操作ボタンは1つにまとめる（ボタンを押している指は TouchControlsController が数え、最初の指で押し、全部の指で離す）
-- - 押し始め（何も押していなかったところへ押した）と、離し終わり（押していた最後の入力を離した）だけを知らせる。
--   ほかの入力を押している間は、1つを離しても続く
-- - 同じ入力を2回押しても1つに数える（離した知らせが来ないまま押し直したとき）。押していない入力を離しても何もしない
--   （割り当てる前から押していたキーや、まとめて離した後に届いた離す知らせ）
-- - 離した知らせが来ない場面（窓の焦点が外れた・メニューを開いた・ゲームパッドが外れた・割り当てを外した）のために、
--   入力の元ごと・入力の種類ごと・全部をまとめて離せる

-- 入力の元。Key はキーとゲームパッドとマウス（ContextActionService）、Touch はタッチの操作ボタン
export type Moto = "Key" | "Touch"

-- 押している入力1つ
export type Nyuryoku = {
	moto: Moto,
	-- 入力の種類（UserInputType の名前）。タッチの操作ボタンは ""
	shurui: string,
	-- キー（KeyCode の名前。マウスのボタンは Unknown）。タッチの操作ボタンは ""
	key: string,
}

-- 押している入力の一覧。入力の名前（nameOf）から入力
export type Holders = { [string]: Nyuryoku }

local InputHolders = {}

function InputHolders.new(): Holders
	return {}
end

-- 入力の元 moto の入力。キーとゲームパッドは入力の種類 shurui とキー key で分け、タッチの操作ボタンは1つにまとめる
function InputHolders.of(moto: Moto, shurui: string?, key: string?): Nyuryoku
	if moto == "Touch" then
		return { moto = "Touch", shurui = "", key = "" }
	end
	return { moto = "Key", shurui = shurui or "", key = key or "" }
end

-- 入力の名前（一覧の見出しと確認用の記録に使う）。キーとゲームパッドは「入力の種類.キー」、タッチの操作ボタンは Touch
function InputHolders.nameOf(nyuryoku: Nyuryoku): string
	if nyuryoku.moto == "Touch" then
		return "Touch"
	elseif nyuryoku.shurui == "" and nyuryoku.key == "" then
		return "Key"
	end
	return `{nyuryoku.shurui}.{nyuryoku.key}`
end

-- どれかの入力を押しているか
function InputHolders.isHeld(holders: Holders): boolean
	return next(holders) ~= nil
end

-- 押している入力の数
function InputHolders.count(holders: Holders): number
	local count = 0
	for _ in holders do
		count += 1
	end
	return count
end

-- その入力を押しているか
function InputHolders.has(holders: Holders, nyuryoku: Nyuryoku): boolean
	return holders[InputHolders.nameOf(nyuryoku)] ~= nil
end

-- 押している入力の名前を、名前の順に並べる（確認用）
function InputHolders.namesOf(holders: Holders): { string }
	local names = {}
	for name in holders do
		table.insert(names, name)
	end
	table.sort(names)
	return names
end

-- 入力を押す。押し始め（それまで何も押していなかった）なら true
function InputHolders.press(holders: Holders, nyuryoku: Nyuryoku): boolean
	local wasHeld = InputHolders.isHeld(holders)
	holders[InputHolders.nameOf(nyuryoku)] = nyuryoku
	return not wasHeld
end

-- 入力を離す。離し終わり（押していた最後の入力を離した）なら true。押していない入力なら何もせず false
function InputHolders.release(holders: Holders, nyuryoku: Nyuryoku): boolean
	local name = InputHolders.nameOf(nyuryoku)
	if holders[name] == nil then
		return false
	end
	holders[name] = nil
	return not InputHolders.isHeld(holders)
end

-- 条件 matches に合う入力を全部離す。押していた入力が残らなくなったら true（何も押していなかったら false）
local function releaseWhere(holders: Holders, matches: (nyuryoku: Nyuryoku) -> boolean): boolean
	local wasHeld = InputHolders.isHeld(holders)
	for name, nyuryoku in holders do
		if matches(nyuryoku) then
			holders[name] = nil
		end
	end
	return wasHeld and not InputHolders.isHeld(holders)
end

-- 入力の元 moto の入力を全部離す。離し終わりなら true
function InputHolders.releaseMoto(holders: Holders, moto: Moto): boolean
	return releaseWhere(holders, function(nyuryoku)
		return nyuryoku.moto == moto
	end)
end

-- 入力の種類 shurui（Gamepad1 など）のキーとゲームパッドの入力を全部離す。離し終わりなら true
function InputHolders.releaseShurui(holders: Holders, shurui: string): boolean
	return releaseWhere(holders, function(nyuryoku)
		return nyuryoku.moto == "Key" and nyuryoku.shurui == shurui
	end)
end

-- 押している入力を全部離す。何か押していたら true
function InputHolders.releaseAll(holders: Holders): boolean
	local wasHeld = InputHolders.isHeld(holders)
	table.clear(holders)
	return wasHeld
end

-- 割り当ての取り消し（ContextActionService の Cancel）。届いた入力を押していればそれだけを離し、押していない入力
-- （割り当てを外したときに届く、どのキーでもない入力など）なら、キーとゲームパッドの入力を全部離す（取り消されたのは
-- 割り当て全体なので）。タッチの操作ボタンの分は残す。離し終わりなら true
function InputHolders.cancel(holders: Holders, nyuryoku: Nyuryoku): boolean
	if InputHolders.has(holders, nyuryoku) then
		return InputHolders.release(holders, nyuryoku)
	end
	return InputHolders.releaseMoto(holders, "Key")
end

return InputHolders
