--!strict
-- 出撃前の画面を、本人が閉じたか・開き直す入口を出すかの決まり（#185 の PM判断 2026-11-14）。
-- - 募集の組にいる間の閉じる（× と最上位の戻る）は、組からの退出（サーバーが空の PartyState で画面を閉じる。ここでは覚えない）
-- - 主のパーティー（組にいない）の閉じるは、画面を閉じるだけ。所属・リーダー・人数・選択は変えない（サーバーへ何も送らない）。
--   閉じている間は、開き直す入口を必ず出す
-- - 閉じたことは、画面を出す元の条件（ロビーのフェーズ・待機中でない・タイトル画面を出していない・移動待ちでない）が
--   外れたときと、組の出入りで忘れる（戦闘から戻ったときと、募集の組に入ったときは、画面を出し直す）
-- Roblox の API は使わない。

export type State = {
	-- 本人が閉じたか（主のパーティーだけ）
	tojita: boolean,
	-- 最後に見た、募集の組にいるか
	kumi: boolean,
}

-- 画面と入口の出し分け
export type Hyoji = {
	-- 出撃前の画面を出すか
	gamen: boolean,
	-- 開き直す入口を出すか
	iriguchi: boolean,
}

-- 閉じる操作の扱い。"Taishutsu" は募集の組からの退出を送る、"Tojiru" は画面を閉じるだけ
export type Tojikata = "Taishutsu" | "Tojiru"

local SentakuHiraki = {}

function SentakuHiraki.new(): State
	return { tojita = false, kumi = false }
end

-- 最新の様子を映す。moto は画面を出す元の条件、kumi は募集の組にいるか
function SentakuHiraki.miru(state: State, moto: boolean, kumi: boolean): Hyoji
	if not moto or kumi ~= state.kumi then
		state.tojita = false
	end
	state.kumi = kumi
	return {
		gamen = moto and not state.tojita,
		iriguchi = moto and state.tojita,
	}
end

-- 閉じる（× と最上位の戻る）。募集の組にいる間は退出を返し、閉じたことは覚えない
function SentakuHiraki.tojiru(state: State, kumi: boolean): Tojikata
	if kumi then
		return "Taishutsu"
	end
	state.tojita = true
	return "Tojiru"
end

-- 入口から開き直す
function SentakuHiraki.hiraku(state: State)
	state.tojita = false
end

return SentakuHiraki
