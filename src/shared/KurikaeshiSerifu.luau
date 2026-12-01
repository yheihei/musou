--!strict
-- 繰り返し出す戦況の台詞（SenkyoSerifu.luau の表の kurikaeshi の行）を、今出してよいかの判断。
-- #232 の本人の依頼 2026-12-01「敵追手とプレイヤーが出会った場合、ハヤテ『追手にかまうな。逃げるぞ！』って言わせて」。
-- ふつうの行は 1 回のステージで 1 回だけ出す（SenkyoSerifu の played）。繰り返す行は played に書かず、ここで絞る。
-- サーバーの SenkyoSerifuService が、選んだ行をここへ通してから送る。数値は Config.luau の SenkyoSerifu 節。
--
-- - 同じ相手（近づいた将）の 1 回の出撃につき 1 回（出したら相手を覚え、相手が倒れたら忘れる。出し直した相手にはまた 1 回）
-- - 前にその台詞を出してから KurikaeshiMachi 秒は、どの相手にも出さない（待ちの間に近づいた相手は、待ちが明けた後も
--   近くにいれば、そのときに 1 回出す。待ちの間に 1 回を使い切らない）
--
-- 時刻は呼ぶ側が渡す（秒。os.clock）。Roblox の API は使わない。

local Config = require("./Config")

export type State = {
	-- 台詞 ID から引く、最後に出した時刻（秒）
	saigo: { [string]: number },
	-- 台詞 ID から引く、出した回数（窓口用）
	kaisu: { [string]: number },
	-- 台詞 ID から引く、今の出撃でもう出した相手（将のキャラクター ID）
	zumi: { [string]: { [string]: boolean } },
}

local KurikaeshiSerifu = {}

-- 1 回の出撃（ステージ）の記録
function KurikaeshiSerifu.new(): State
	return { saigo = {}, kaisu = {}, zumi = {} }
end

-- 台詞 id を前に出してからの、待ちの残りの秒（時刻 ima）。出していないか、待ちが明けていれば 0
function KurikaeshiSerifu.nokoriOf(state: State, id: string, ima: number, machi: number?): number
	local saigo = state.saigo[id]
	if saigo == nil then
		return 0
	end
	local nagasa = machi or Config.SenkyoSerifu.KurikaeshiMachi
	local nokori = saigo + nagasa - ima
	return math.max(nokori, 0)
end

-- 台詞 id を、相手 aite との今の出会いで出してよいか（時刻 ima）。相手の今の出撃でまだ出しておらず、待ちが明けている
function KurikaeshiSerifu.deseru(state: State, id: string, aite: string, ima: number, machi: number?): boolean
	local zumi = state.zumi[id]
	if zumi and zumi[aite] then
		return false
	end
	return KurikaeshiSerifu.nokoriOf(state, id, ima, machi) <= 0
end

-- 台詞 id を、相手 aite との出会いで時刻 ima に出した
function KurikaeshiSerifu.dashita(state: State, id: string, aite: string, ima: number)
	local zumi = state.zumi[id]
	if not zumi then
		zumi = {}
		state.zumi[id] = zumi
	end
	zumi[aite] = true
	state.saigo[id] = ima
	state.kaisu[id] = (state.kaisu[id] or 0) + 1
end

-- 相手 aite が倒れた（退いた・消えたも同じ）。次の出撃では、どの台詞もまた 1 回出せる。待ちの時刻は変えない
function KurikaeshiSerifu.taoreta(state: State, aite: string)
	for _, zumi in state.zumi do
		zumi[aite] = nil
	end
end

-- 台詞 id の今の様子（窓口用）。出した回数、待ちの残りの秒、今の出撃でもう出した相手（ID の順）
function KurikaeshiSerifu.yosuOf(
	state: State,
	id: string,
	ima: number,
	machi: number?
): { kaisu: number, nokori: number, zumi: { string } }
	local zumi: { string } = {}
	for aite in state.zumi[id] or {} do
		table.insert(zumi, aite)
	end
	table.sort(zumi)
	return {
		kaisu = state.kaisu[id] or 0,
		nokori = KurikaeshiSerifu.nokoriOf(state, id, ima, machi),
		zumi = zumi,
	}
end

return KurikaeshiSerifu
