--!strict
-- 行動の状態遷移。攻撃・ガード・緊急回避・奥義・被弾を1つの状態で扱う。
-- 行動ごとのタイムライン（発生・持続・硬直・キャンセル受付・前進量）は Config.luau の Action 節にある。
-- 時刻は引数で受け取り、Roblox の API は使わない。
--
-- - 待機中の入力と、キャンセル受付が始まった後の入力は、すぐにその行動を始める
-- - 受付の前の入力は先行入力として1つだけ持ち（後の入力で上書き）、受付が始まった時点で1回だけ始める
-- - 先行入力は BufferTime 秒たつと捨てる
-- - 割り込める行動（Interrupt）は受付の前でも始める。同じ行動には割り込まない
-- - 被弾は interrupt で、今の行動と先行入力を捨てて始める
-- - interruptKeeping は、被弾で今の行動を捨てても、先行入力が決めた行動なら持ち越す（ガードで受け直したときの緊急回避。#56）。
--   持ち越した先行入力は、期限（bufferedAt）を変えず、入力したときの行動の受付が始まっていた時刻（bufferedReadyAt。受け直しを
--   重ねても最初の時刻のまま）を過ぎたら、今の行動の受付の前でも、今の行動が明けたものとみなして（続きの行動を始めた状態で）
--   始められるかを確かめて始める。始められなければ先行入力だけを捨て、今の行動は続ける
-- - 続き（Next）のある行動は、終わったときに先行入力より先に続きの行動を始める（ダウンの後の起き上がりなど）。
--   先行入力は捨てずに持ち越し、続きの行動の受付が始まった時点で始める（ガードで受けた硬直と緊急回避の後にガードを
--   押したままガードへ戻ったら、硬直と回避の間に押した通常攻撃を、ガードからすぐに出す。#56）。続きと同じ行動の先行入力は捨てる
-- - 行動を始められるかは呼び出し側が timelineOf で決める。nil を返した入力は捨てる。timelineOf には、そのときの状態
--   （終わった行動を待機に戻し、続きの行動を始めた後）も渡す。今の行動の最中だけ受ける入力（ガードの最中の緊急回避など）は、
--   先行入力を始める時点の行動でも確かめられる（ガードで受けた硬直の間の緊急回避を、ガードへ戻ってから出す。#56）
-- - 先行入力だけを捨てるときは discard を使う（ガードを離したときの先行入力の緊急回避など）
-- - 押しっぱなしの送り直し（step の saisou）だけで入った先行入力は、その入力を離したら捨てる（hanasu。#88 の PM判断
--   2026-11-19 15:45。短く押した1回で次の段まで出さない）。押し始め・押し直しで入れた先行入力は、後から送り直しが
--   重なっても押し直しのまま残す。押したままなら送り直しの先行入力で今までどおり続く

local Config = require("./Config")

export type Timeline = Config.ActionTimeline

export type State = {
	-- 今の行動。nil は待機
	action: string?,
	startedAt: number,
	timeline: Timeline?,
	-- 先行入力
	buffered: string?,
	bufferedAt: number,
	-- 受け直しで持ち越した先行入力を、今の行動の受付の前でも始める時刻（interruptKeeping）。持ち越していなければ nil
	bufferedReadyAt: number?,
	-- 先行入力が、押しっぱなしの送り直しだけで入ったものなら true（離したら捨てる。hanasu）
	bufferedSaisou: boolean?,
}

-- 行動を始めるときにタイムラインを引く関数。始められないなら nil を返す。
-- state はそのときの状態（終わった行動を待機に戻し、続きの行動を始めた後）。step の外から呼ぶときは省ける
export type TimelineOf = (action: string, state: State?) -> Timeline?

local ActionState = {}

function ActionState.new(): State
	return { action = nil, startedAt = 0, timeline = nil, buffered = nil, bufferedAt = 0 }
end

-- 行動の全体の長さ（発生 + 持続 + 硬直）
function ActionState.duration(timeline: Timeline): number
	return timeline.Startup + timeline.Active + timeline.Recovery
end

-- 次の行動を受け付けるか。待機中か、キャンセル受付が始まっていれば true
function ActionState.isCancelable(state: State, now: number): boolean
	local timeline = state.timeline
	if state.action == nil or timeline == nil then
		return true
	end
	return now - state.startedAt >= timeline.CancelFrom
end

local function start(action: string, timeline: Timeline, now: number): State
	return { action = action, startedAt = now, timeline = timeline, buffered = nil, bufferedAt = 0 }
end

-- 終わった行動を待機に戻し、古い先行入力を捨てる
local function expire(state: State, now: number, bufferTime: number): State
	local next = state
	local timeline = state.timeline
	if state.action ~= nil and timeline ~= nil and now - state.startedAt >= ActionState.duration(timeline) then
		next = table.clone(next)
		next.action = nil
		next.timeline = nil
	end
	if next.buffered ~= nil and now - next.bufferedAt > bufferTime then
		next = if next == state then table.clone(next) else next
		next.buffered = nil
		next.bufferedReadyAt = nil
		next.bufferedSaisou = nil
	end
	return next
end

-- 今の行動が時刻 now に明けたものとみなした状態（待機に戻し、続きがあれば続きの行動を始めた後）。先行入力は持たない
local function finishedAt(state: State, now: number, timelineOf: TimelineOf): State
	local idle = ActionState.new()
	local finished = state.timeline
	if finished and finished.Next then
		local timeline = timelineOf(finished.Next, idle)
		if timeline then
			return start(finished.Next, timeline, now)
		end
	end
	return idle
end

-- 時刻 now に入力 input が届いた（または届かなかった）ときの次の状態と、始めた行動を返す。
-- 入力が無くても毎フレーム呼び、終わった行動を待機に戻して先行入力を始める。引数の状態は書き換えない。
-- saisou は、input が押しっぱなしの送り直しか（省くと押し始め・押し直し）。先行入力に入るときだけ読む
function ActionState.step(
	state: State,
	now: number,
	input: string?,
	timelineOf: TimelineOf,
	bufferTime: number?,
	saisou: boolean?
): (State, string?)
	local next = expire(state, now, bufferTime or Config.Action.BufferTime)

	-- 終わった行動に続きがあれば、先行入力より先に始める。先行入力は持ち越し、続きの受付が始まったら始める
	local chained: string? = nil
	local finished = state.timeline
	if next.action == nil and state.action ~= nil and finished and finished.Next then
		local timeline = timelineOf(finished.Next, next)
		if timeline then
			chained = finished.Next
			local buffered, bufferedAt, bufferedSaisou = next.buffered, next.bufferedAt, next.bufferedSaisou
			next = start(finished.Next, timeline, now)
			if buffered ~= nil and buffered ~= chained then
				next.buffered = buffered
				next.bufferedAt = bufferedAt
				next.bufferedSaisou = bufferedSaisou
			end
		end
	end

	if input ~= nil then
		local timeline = timelineOf(input, next)
		if timeline == nil then
			return next, chained
		end
		local interrupts = timeline.Interrupt == true and next.action ~= input
		if ActionState.isCancelable(next, now) or interrupts then
			return start(input, timeline, now), input
		end
		next = table.clone(next)
		-- 持ち越した先行入力と同じ行動を入れ直しても、始める時刻は遅らせない（期限は入れ直した時刻から数える）
		next.bufferedReadyAt = if next.buffered == input then next.bufferedReadyAt else nil
		-- 送り直しだけで入った先行入力か。押し始め・押し直しで入れた同じ行動の先行入力に送り直しが重なっても、押し直しのまま
		local oshinaoshi = next.buffered == input and next.bufferedSaisou ~= true
		next.bufferedSaisou = if saisou == true and not oshinaoshi then true else nil
		next.buffered = input
		next.bufferedAt = now
		return next, chained
	end

	if chained then
		return next, chained
	end
	local buffered = next.buffered
	if buffered == nil then
		return next, nil
	end
	local base: State? = nil
	if ActionState.isCancelable(next, now) then
		base = next
	elseif next.bufferedReadyAt ~= nil and now >= next.bufferedReadyAt then
		-- 受け直しで持ち越した先行入力。入力したときの行動が明けていた時刻を過ぎたので、今の行動が明けたものとみなして確かめる
		base = finishedAt(next, now, timelineOf)
	end
	if base == nil then
		return next, nil
	end
	local timeline = timelineOf(buffered, base)
	if timeline == nil then
		next = table.clone(next)
		next.buffered = nil
		next.bufferedReadyAt = nil
		next.bufferedSaisou = nil
		return next, nil
	end
	return start(buffered, timeline, now), buffered
end

-- 被弾などで今の行動と先行入力を捨て、action を始めた状態を返す
function ActionState.interrupt(action: string, now: number, timeline: Timeline): State
	return start(action, timeline, now)
end

-- 今の行動が action の最中で、時刻 now に timeline で始め直すより遅く終わるなら、その終わりの時刻。そうでなければ nil。
-- 連続の型（#108）で次の判定まで延ばしたのけぞりを、別の当たりののけぞり直しで縮めないために見る
function ActionState.nobashitaOwari(state: State, action: string, now: number, timeline: Timeline): number?
	local ima = state.timeline
	if state.action ~= action or not ima then
		return nil
	end
	local owari = state.startedAt + ActionState.duration(ima)
	return if owari > now + ActionState.duration(timeline) then owari else nil
end

-- 被弾などで今の行動を捨てて action を始めた状態を返す。先行入力が keep なら捨てずに持ち越し、期限（bufferedAt）は変えない。
-- 持ち越した先行入力は、入力したときの行動の受付が始まっていた時刻（持ち越し済みならその時刻のまま）を過ぎたら、
-- action の受付の前でも始める（step）。先行入力がほかの行動なら interrupt と同じに捨てる。引数の状態は書き換えない
function ActionState.interruptKeeping(
	state: State,
	action: string,
	now: number,
	timeline: Timeline,
	keep: string
): State
	local next = start(action, timeline, now)
	if state.buffered ~= keep then
		return next
	end
	local readyAt = state.bufferedReadyAt
	if readyAt == nil then
		local current = state.timeline
		readyAt = if state.action ~= nil and current then state.startedAt + current.CancelFrom else now
	end
	next.buffered = keep
	next.bufferedAt = state.bufferedAt
	next.bufferedReadyAt = readyAt
	next.bufferedSaisou = state.bufferedSaisou
	return next
end

-- 押している間だけ続く行動（ガード）を終える。今の行動が action なら待機に戻し、
-- 先行入力が action なら捨てる。ほかの行動と先行入力はそのまま
function ActionState.finish(state: State, action: string): State
	local next = state
	if state.action == action then
		next = table.clone(next)
		next.action = nil
		next.timeline = nil
	end
	return ActionState.discard(next, action)
end

-- 先行入力が action なら捨てる。今の行動はそのまま。引数の状態は書き換えない
function ActionState.discard(state: State, action: string): State
	if state.buffered ~= action then
		return state
	end
	local next = table.clone(state)
	next.buffered = nil
	next.bufferedReadyAt = nil
	next.bufferedSaisou = nil
	return next
end

-- 押していた action の入力を離した。先行入力が、押しっぱなしの送り直しだけで入った action なら捨てる（#88 の PM判断
-- 2026-11-19 15:45）。押し始め・押し直しで入れた先行入力と、ほかの行動の先行入力、今の行動はそのまま。引数の状態は書き換えない
function ActionState.hanasu(state: State, action: string): State
	if state.bufferedSaisou ~= true then
		return state
	end
	return ActionState.discard(state, action)
end

-- 攻撃の速さの倍率 speed で時間を割ったタイムライン。1 より小さいと遅くなる。前進量は変えない
function ActionState.scale(timeline: Timeline, speed: number): Timeline
	if speed == 1 then
		return timeline
	end
	local scaled = table.clone(timeline)
	scaled.Startup = timeline.Startup / speed
	scaled.Active = timeline.Active / speed
	scaled.Recovery = timeline.Recovery / speed
	scaled.CancelFrom = timeline.CancelFrom / speed
	scaled.AdvanceFrom = if timeline.AdvanceFrom then timeline.AdvanceFrom / speed else nil
	local hits = timeline.Hits
	if hits then
		local scaledHits = {}
		for index, hit in hits do
			local copy = table.clone(hit)
			copy.Delay = if hit.Delay then hit.Delay / speed else nil
			copy.Interval = if hit.Interval then hit.Interval / speed else nil
			scaledHits[index] = copy
		end
		scaled.Hits = scaledHits
	end
	return scaled
end

export type ScheduledHit = {
	-- 行動の開始から判定が出るまでの秒数
	at: number,
	hit: Config.HitDef,
}

-- 判定の最後の回に出す判定。Saigo があれば反応を替えた写しを返す（無双の最終段。#108）。Saigo の吹き飛びは Tsuranuku を持たない
local function saigoOf(hit: Config.HitDef): Config.HitDef
	local saigo = hit.Saigo
	if not saigo then
		return hit
	end
	local copy = table.clone(hit)
	copy.Reaction = saigo.Reaction
	copy.Knockback = saigo.Knockback
	copy.Futtobi = saigo.Futtobi
	copy.Tsuranuku = nil
	copy.Saigo = nil
	return copy
end

-- 判定を、行動の開始から出るまでの秒数と組にして、出る順に並べる。繰り返す判定は回数だけ並べる（Saigo の付いた判定は、最後の回の反応を替える）
function ActionState.hits(timeline: Timeline): { ScheduledHit }
	local list: { ScheduledHit } = {}
	for _, hit in timeline.Hits or {} do
		local kaisu = hit.Repeat or 1
		for index = 1, kaisu do
			local at = timeline.Startup + (hit.Delay or 0) + (index - 1) * (hit.Interval or 0)
			table.insert(list, { at = at, hit = if index == kaisu then saigoOf(hit) else hit })
		end
	end
	table.sort(list, function(a, b)
		return a.at < b.at
	end)
	return list
end

return ActionState
