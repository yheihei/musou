--!strict
-- ガードカウンター（#56 の PM判断 2026-10-24 13:34「ガード中のタイミング入力でカウンター吹き飛ばしを追加」）の受付の判断。
-- ガードを押している間のチャージ攻撃の入力（試行）と、サーバーで成り立った正面のガード（ガードの成功）の時刻から、
-- 反撃を出すかを決める。時刻は引数で受け取り、Roblox の API は使わない。値は Config.luau の GuardCounter 節（PM の仮案）。
--
-- - ガードを押している間のチャージ攻撃の入力は、反撃の試行だけにする（通常のチャージ攻撃にしない。routeOf）。
--   ガードを離した後の入力は、今までどおりのチャージ攻撃（C1〜C6）になる
-- - 試行は、ガードの成功の Senko 秒前から（先行）、成功の Ato 秒後まで（後）に押したら成り立つ。ガードで受けた硬直
--   （GuardHit）の最中も受け付ける。後の入力ですぐに出すのは、ガードかガードで受けた硬直の最中だけ（isKamae）
-- - ガードの成功は、被ダメージの窓口がガードで受けたと決めた攻撃（Damage.resolve の Guard）だけ。構えるだけ・背面と側面の被弾・
--   ガードできない攻撃・無敵で受けなかった攻撃は成功にしない（呼び出し側が guard を呼ばない）
-- - 押下1回が試行1回。前の押下から Renda 秒の中の押し直しは試行にせず、待っている試行の窓も延ばさない。
--   試行にしなかった押下からも数え直すので、連打を続ける間は次の試行にならない
-- - 成功したガードと先行の試行は、反撃を出したら使い切る。反撃を出してから Kankaku 秒（技の全体の秒 + Saihatsudo 秒。
--   GuardCounterJikan.paramsOf。#56 の PM判断 2026-11-09）は次の反撃を出さない。その間の押下とガードの成功は覚えないので、
--   次の反撃には間の明けた後の新しい押下と新しいガードの成功が要る。外れた試行は何も起こさず、無敵も与えない（ガードは続く）
-- - ガードを離したら、待っている試行とガードの成功を捨てる（release）
-- - 上忍と首領を反撃で吹き飛ばしてから JoninKankaku 秒の中と、上忍と首領が飛んでいる・倒れている・起き上がる間の反撃は、
--   ダメージだけにして反応を延ばさない（複数のプレイヤーの交互の反撃で拘束し続けない。joninHanno）。下忍はいつも吹き飛ばす

local GuardCounter = {}

-- 時刻の引き算の丸めの誤差。窓の境界ちょうどを窓に含め、間隔の境界ちょうどを間隔の外にする
local EPSILON = 1e-9

-- 反撃の行動の名前（行動の状態遷移と Attribute の Action に書く）
GuardCounter.ACTION = "GuardCounter"
-- 反撃を技ごとの表（軌跡を引く手足・振り抜きの弧・締めの火花。Kiseki・Furinuki・HibanaHade）で引く段の番号。反撃の行動は段を
-- 持たない（Attribute の ActionStep が nil）ので、表では1つ目の段として置く
GuardCounter.STEP = 1

export type Params = {
	Senko: number,
	Ato: number,
	Renda: number,
	Kankaku: number,
}

-- プレイヤー1人の受付の状態
export type State = {
	-- 最後にチャージ攻撃を押した時刻（連打の判定。試行にしなかった押下も入れる）
	oshitaAt: number?,
	-- 成り立つのを待っている先行の試行を押した時刻
	machiAt: number?,
	-- まだ使っていないガードの成功の時刻（最新のもの）
	guardAt: number?,
	-- 最後に反撃を出した時刻
	hatsudoAt: number?,
}

-- 押下の結果。Hatsudo は反撃を出す、Machi は先行の試行としてガードの成功を待つ、
-- Renda は前の押下から近すぎて試行にしない、Kankaku は反撃を出してから間が無いので試行にしない
export type PressResult = "Hatsudo" | "Machi" | "Renda" | "Kankaku"

-- ガードの成功の結果。Hatsudo は待っていた先行の試行で反撃を出す、Kiroku は後の入力のために覚える、
-- Kankaku は反撃を出してから間が無いので覚えない
export type GuardResult = "Hatsudo" | "Kiroku" | "Kankaku"

-- 後の入力ですぐに反撃を出せる行動（ガードと、ガードで受けた硬直）
local KAMAE: { [string]: boolean } = {
	Guard = true,
	GuardHit = true,
}

function GuardCounter.new(): State
	return { oshitaAt = nil, machiAt = nil, guardAt = nil, hatsudoAt = nil }
end

-- 行動 action の段 step を、技ごとの表で引く段の番号にする。反撃は STEP、ほかはそのまま
function GuardCounter.stepOf(action: string, step: number?): number?
	if action == GuardCounter.ACTION then
		return GuardCounter.STEP
	end
	return step
end

-- チャージ攻撃の入力の行き先。ガードを押している間は反撃の試行（GuardCounter）、ほかは通常のチャージ攻撃（ChargeKogeki）
function GuardCounter.routeOf(guardHeld: boolean): "GuardCounter" | "ChargeKogeki"
	return if guardHeld then "GuardCounter" else "ChargeKogeki"
end

-- 後の入力ですぐに反撃を出せる行動か（ガードとガードで受けた硬直）
function GuardCounter.isKamae(action: string?): boolean
	return action ~= nil and KAMAE[action] == true
end

local function inKankaku(state: State, now: number, params: Params): boolean
	local hatsudoAt = state.hatsudoAt
	return hatsudoAt ~= nil and now - hatsudoAt < params.Kankaku - EPSILON
end

-- ガードを押している間に、時刻 now にチャージ攻撃を押した。kamae は今の行動がガードかガードで受けた硬直か（isKamae）。
-- 次の状態と押下の結果を返す。引数の状態は書き換えない
function GuardCounter.press(state: State, now: number, kamae: boolean, params: Params): (State, PressResult)
	local next = table.clone(state)
	local oshitaAt = state.oshitaAt
	next.oshitaAt = now
	if oshitaAt ~= nil and now - oshitaAt < params.Renda - EPSILON then
		-- 窓を延ばさない（待っている試行はそのまま、新しい試行にもしない）
		return next, "Renda"
	end
	if inKankaku(state, now, params) then
		next.machiAt = nil
		return next, "Kankaku"
	end
	local guardAt = state.guardAt
	if kamae and guardAt ~= nil and now - guardAt <= params.Ato + EPSILON then
		next.machiAt = nil
		next.guardAt = nil
		next.hatsudoAt = now
		return next, "Hatsudo"
	end
	next.machiAt = now
	return next, "Machi"
end

-- ガードを押している間に、時刻 now に正面からの攻撃をガードで受けた（ガードの成功）。
-- 次の状態と結果を返す。引数の状態は書き換えない
function GuardCounter.guard(state: State, now: number, params: Params): (State, GuardResult)
	local next = table.clone(state)
	if inKankaku(state, now, params) then
		-- 反撃の間隔の中のガードは、次の反撃の材料にしない
		next.machiAt = nil
		next.guardAt = nil
		return next, "Kankaku"
	end
	local machiAt = state.machiAt
	if machiAt ~= nil and now - machiAt <= params.Senko + EPSILON then
		next.machiAt = nil
		next.guardAt = nil
		next.hatsudoAt = now
		return next, "Hatsudo"
	end
	if machiAt ~= nil and now - machiAt > params.Senko + EPSILON then
		-- 先行の窓を過ぎた試行は外れ
		next.machiAt = nil
	end
	next.guardAt = now
	return next, "Kiroku"
end

-- ガードを離した。待っている試行とガードの成功を捨てる（反撃の間隔と連打の判定は残す）
function GuardCounter.release(state: State): State
	local next = table.clone(state)
	next.machiAt = nil
	next.guardAt = nil
	return next
end

-- 時刻 now に、まだ成り立ちうる先行の試行があるか（窓口の確認用）
function GuardCounter.isMachi(state: State, now: number, params: Params): boolean
	local machiAt = state.machiAt
	return machiAt ~= nil and now - machiAt <= params.Senko + EPSILON
end

-- 時刻 now に、後の入力で使えるガードの成功があるか（窓口の確認用）
function GuardCounter.hasGuard(state: State, now: number, params: Params): boolean
	local guardAt = state.guardAt
	return guardAt ~= nil and now - guardAt <= params.Ato + EPSILON
end

-- 最中は反撃で反応を起こさない、上忍と首領の反応（飛んでいる・倒れている・起き上がる間）
local HANNO_CHU: { [string]: boolean } = {
	Air = true,
	Down = true,
	GetUp = true,
}

-- 上忍か首領に、時刻 now の反撃で反応（吹き飛び）を起こすか。lastAt は最後に反撃で吹き飛ばした時刻（まだなら nil）、
-- kankaku は Config.luau の GuardCounter 節の JoninKankaku、hanno は今の反応の種類（Combat/Hanno の Kind。反応の外なら nil）。
-- 吹き飛ばしてから kankaku 秒の中と、飛んでいる・倒れている・起き上がる間は false（ダメージだけにして反応を延ばさない）
function GuardCounter.joninHanno(lastAt: number?, now: number, kankaku: number, hanno: string?): boolean
	if hanno ~= nil and HANNO_CHU[hanno] then
		return false
	end
	return lastAt == nil or now - lastAt >= kankaku - EPSILON
end

return GuardCounter
