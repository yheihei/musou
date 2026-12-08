--!strict
-- 行動の判定の予定（#49 の PM判断 2026-10-30 15:45）。キャラクターの Attribute（Action・ActionStep・ActionDuration）から、
-- サーバーの CombatService と同じタイムライン（Config.luau）を引き、攻撃の速さで伸び縮みさせた判定の時刻を返す。
-- クライアントが、サーバーの時間軸（ActionStartedAt）に合わせて、モーションの打つコマと見た目（投げた手裏剣・斬撃の軌跡）を
-- 出すのに使う。判定と命中はサーバーだけが決め、ここは見た目のための読み取りだけ。Roblox の API は使わない
--
-- - 通常攻撃（Attack）の段とチャージ攻撃（ChargeKogeki）の C は、キャラクターの武器種の Config.Bukishu 節から引く。
--   ガードカウンター（GuardCounter）は行動の長さから決めた案と、キャラクターの武器種の判定の扇のタイムライン
--   （GuardCounterJikan.anOfDuration・timelineOf。#428。知らないキャラクターは武器種で共通の扇）、奥義（Ougi）は
--   キャラクターの奥義の Config.Ougi.Timelines から引く。ほかの行動（ガード・被弾など）は判定が無いので nil
-- - サーバーはタイムラインを攻撃の速さの倍率で一律に伸び縮みさせて行動の長さ（ActionDuration）に書くので、
--   倍率は 元の長さ ÷ ActionDuration で戻せる（クライアントは能力値を読まなくてよい）

local ActionState = require("./ActionState")
local Characters = require("./Characters")
local Config = require("./Config")
local GuardCounter = require("./GuardCounter")
local GuardCounterJikan = require("./GuardCounterJikan")

local KogekiYotei = {}

-- 判定の時刻を同じとみなす差（秒）
local SAME_TIME = 1e-6

-- キャラクター characterId の行動 action（段 step）の、伸び縮みさせる前のタイムライン。判定のある行動でなければ nil。
-- duration は行動の長さ（ActionDuration。ガードカウンターの案を決める。省くと既定の案）
function KogekiYotei.timelineOf(
	characterId: string,
	action: string,
	step: number?,
	duration: number?
): ActionState.Timeline?
	local character = Characters.get(characterId)
	if action == GuardCounter.ACTION then
		-- 武器種はサーバー（CombatService）と同じ決め方（武器種の無いキャラクターは手裏剣セット）
		local bukishu = if character then character.bukishu or "Shuriken" else nil
		return GuardCounterJikan.timelineOf(GuardCounterJikan.anOfDuration(duration), bukishu)
	end
	if not character then
		return nil
	end
	if action == "Ougi" then
		local ougi = character.ougi
		return if ougi then Config.Ougi.Timelines[ougi] else nil
	end
	local set = Config.Bukishu[character.bukishu or "Shuriken"]
	if not set then
		return nil
	end
	local list = if action == "Attack" then set.Attack elseif action == "ChargeKogeki" then set.ChargeKogeki else nil
	if not list or type(step) ~= "number" then
		return nil
	end
	return list[step]
end

-- 行動の長さ duration（ActionDuration）に合わせて伸び縮みさせたタイムライン。duration が無いか 0 以下なら元のまま
function KogekiYotei.scaledOf(timeline: ActionState.Timeline, duration: number?): ActionState.Timeline
	local base = ActionState.duration(timeline)
	if not duration or duration <= 0 or base <= 0 then
		return timeline
	end
	return ActionState.scale(timeline, base / duration)
end

-- キャラクターの今の行動の、伸び縮みさせたタイムライン。判定のある行動でなければ nil
function KogekiYotei.of(characterId: string, action: string, step: number?, duration: number?): ActionState.Timeline?
	local timeline = KogekiYotei.timelineOf(characterId, action, step, duration)
	if not timeline then
		return nil
	end
	return KogekiYotei.scaledOf(timeline, duration)
end

-- 判定の出る時刻（行動の開始からの秒）を、同じ時刻をまとめて早い順に並べる。判定が無ければ空
function KogekiYotei.timesOf(timeline: ActionState.Timeline): { number }
	local times: { number } = {}
	for _, scheduled in ActionState.hits(timeline) do
		local last = times[#times]
		if last == nil or scheduled.at - last > SAME_TIME then
			table.insert(times, scheduled.at)
		end
	end
	return times
end

return KogekiYotei
