--!strict
-- 総攻撃（本人の依頼 2026-12-19）。相手の軍の形勢が悪いままの時間が続いたら、首領を除く将の部隊が相手の本陣へ攻め上がる。
-- ここは判定だけ（Roblox に依存しない）。見回りと知らせは SokogekiService、方針の読み替えは HoshinService。
--
-- - 形勢が悪い: 相手の軍の総兵力が、この出撃で見たいちばん多い時の HeiryokuRate 以下で、かつ軍全体の士気が Shiki 以下。
--   開始時の両軍の比は使わない（伊賀3 は拠点 1 対 13・士気 50 対 80 で始まる）。総兵力が一度も 1 以上になっていない軍は
--   悪いとみなさない
-- - 悪いままが Tsuzuku 秒続いたら始める。途中で条件が切れたら 0 から数え直す。一度始まったら終わらない
-- - 攻め上がるのは、首領の部隊を除く将のいる部隊（ShubiMoDeru なら将のいない守備の部隊も）
-- - ステージは Config の Sokogeki 節の Taisho から引く（ステージ ID の分岐は書かない）。数値も Config

local Config = require("./Config")
local Gun = require("./Gun")

export type Params = typeof(Config.Sokogeki)

-- 1 回の出撃の判定の状態
export type State = {
	-- この出撃で見た、相手の軍の総兵力のいちばん多い値
	saidai: number,
	-- 形勢が悪いままの秒数
	tsuzuki: number,
	-- 総攻撃が始まったか
	hatsudo: boolean,
}

-- 相手の軍（総攻撃を受ける側）の今の様子
export type Input = {
	heiryoku: number,
	shiki: number,
}

local Sokogeki = {}

-- 総攻撃をかけている軍を書く workspace の Attribute の名前（値は Gun。始まっていなければ nil）
Sokogeki.ATTRIBUTE = "Sokogeki"

function Sokogeki.shoki(): State
	return { saidai = 0, tsuzuki = 0, hatsudo = false }
end

-- ステージ stageId で総攻撃をかける軍。表に無いステージ（と正しくない値）は nil
function Sokogeki.taishoOf(stageId: string?, params: Params?): Gun.Gun?
	local p = params or Config.Sokogeki
	local gun = if stageId then p.Taisho[stageId] else nil
	if gun == "Mikatagun" or gun == "Tekigun" then
		return gun
	end
	return nil
end

-- 相手の軍の総兵力の、いちばん多い時に対する割合。まだ 1 以上を見ていなければ 1
function Sokogeki.rateOf(state: State, heiryoku: number): number
	if state.saidai <= 0 then
		return 1
	end
	return math.max(heiryoku, 0) / state.saidai
end

-- 形勢が悪いか（state.saidai は書き換えない）
function Sokogeki.warui(state: State, input: Input, params: Params?): boolean
	local p = params or Config.Sokogeki
	return state.saidai > 0 and Sokogeki.rateOf(state, input.heiryoku) <= p.HeiryokuRate and input.shiki <= p.Shiki
end

-- dt 秒ぶん進める（state を書き換える）。この呼び出しで総攻撃が始まったら true。始まった後は何もせず false
function Sokogeki.susumeru(state: State, input: Input, dt: number, params: Params?): boolean
	if state.hatsudo then
		return false
	end
	local p = params or Config.Sokogeki
	state.saidai = math.max(state.saidai, input.heiryoku)
	if not Sokogeki.warui(state, input, p) then
		state.tsuzuki = 0
		return false
	end
	state.tsuzuki += math.max(dt, 0)
	if state.tsuzuki < p.Tsuzuku then
		return false
	end
	state.hatsudo = true
	return true
end

-- 総攻撃で攻め上がる部隊か。sho は将のいる部隊か、shuryo はその将が首領か
function Sokogeki.deruKa(sho: boolean, shuryo: boolean, params: Params?): boolean
	local p = params or Config.Sokogeki
	if shuryo then
		return false
	end
	return sho or p.ShubiMoDeru
end

return Sokogeki
