--!strict
-- 緊急回避。ガード中に方向を入れて出す回避の、入力を受けるかと、続けて出した回数と後隙とタイムラインを求める。
-- 数値は Config.luau の KinkyuKaihi 節にある。時刻は引数で受け取り、Roblox の API は使わない。
--
-- - 入力を受けるのは、ガードを押している間の、ガードの最中とガードで受けた硬直（GuardHit）の最中だけ（isUketsuke）。
--   ガードの最中はすぐに出す。ガードで受けた硬直の間の入力は先行入力（ActionState）として1つだけ持ち、硬直が明けて
--   ガードへ戻った後の受付で1回だけ出す（#56 の PM判断 2026-10-27 13:51 の1。方向を倒し直さなくても出す）。
--   先行入力を始める時点でもガードの最中かを確かめるので、ガードを離してガードへ戻らなければ出さない。
--   時間切れ（BufferTime）・被弾の中断・後の入力の上書きで捨てるのは、ほかの先行入力と同じ。
--   クライアントは方向を入れ始めたときだけ送るので、押しっぱなしの方向から続けては出ない
-- - ガードを押している間に、ガードかガードで受けた硬直の最中から正面で受け直した（ガードで受けた硬直をやり直した）ときは、
--   先行入力の緊急回避を捨てずに持ち越す（isUkenaoshi と ActionState.interruptKeeping。#56 の PM判断 2026-10-27 15:48）。
--   出すのは入力したときの硬直が明けていた時刻で、受け直しを重ねても遅らせない。その時刻に、ガードを押したまま
--   受け直した硬直を打ち切ってガードへ戻れるなら1回だけ出し、戻れなければ捨てる。期限は入力した時刻から数え、受け直しで延ばさない。
--   硬直より短い間隔で正面から受け続けても、自分で入れた回避は入力したときの硬直の後に出る（回避を入れなければ何も出ない）。
--   のけぞり・ダウンなどの被弾の中断と、先行入力のほかの行動（通常攻撃など）は今までどおり受け直しでも捨てる
-- - 先行入力に緊急回避を持っている間に届いた、押しっぱなしの通常攻撃の送り直し（Actions.isSaisou）は捨て、回避を上書きしない
--   （isSaisouMushi。#56 の PM判断 2026-10-27 15:48）。押し直した通常攻撃と、通常攻撃のほかの操作（チャージ攻撃・奥義など）は
--   今までどおり1つの枠で後の入力が勝つ。送り直しが上書きしないのは緊急回避だけで、新しい長い入力の列は作らない
-- - 続けて出すほど後隙が伸び、上限で止まる
-- - 続けた回数は、前の回避を始めてから ChainDecay 秒ごとに1つ減る
-- - 動いている間（Active）の前半 Invulnerable 秒は無敵にする（無敵の判定は Damage.luau）

local Config = require("./Config")

export type Params = Config.KinkyuKaihiSection

-- 続けて出した回数と、最後に回避を始めた時刻
export type Chain = {
	count: number,
	lastAt: number,
}

local KinkyuKaihi = {}

-- 最中に緊急回避の入力を受ける行動。ガードはすぐに出し、ガードで受けた硬直は先行入力にしてガードへ戻った後に出す
local UKETSUKE: { [string]: boolean } = {
	Guard = true,
	GuardHit = true,
}

local function paramsOf(params: Params?): Params
	return params or Config.KinkyuKaihi
end

-- 緊急回避の入力を受けるか。action は今の行動（待機は nil）、guardHeld はガードを押しているか。
-- ガードを押している間の、ガードとガードで受けた硬直の最中だけ true
function KinkyuKaihi.isUketsuke(action: string?, guardHeld: boolean): boolean
	return guardHeld and action ~= nil and UKETSUKE[action] == true
end

-- 被弾の反応 reaction を始めるのが、先行入力の緊急回避を持ち越すガード成立の受け直しか。action は今の行動（待機は nil）。
-- ガードを押している間の、ガードとガードで受けた硬直の最中から、ガードで受けた硬直（GuardHit）を始めるときだけ true
function KinkyuKaihi.isUkenaoshi(action: string?, reaction: string, guardHeld: boolean): boolean
	return reaction == "GuardHit" and KinkyuKaihi.isUketsuke(action, guardHeld)
end

-- 押しっぱなしの通常攻撃の送り直しを捨てるか。buffered は今の先行入力、saisou は届いた入力が送り直しか（Actions.isSaisou）。
-- 先行入力が緊急回避のときの送り直しだけ true
function KinkyuKaihi.isSaisouMushi(buffered: string?, saisou: boolean): boolean
	return saisou and buffered == "KinkyuKaihi"
end

function KinkyuKaihi.newChain(): Chain
	return { count = 0, lastAt = -math.huge }
end

-- 時刻 now に出す回避が、続けて何回目か（1から）
function KinkyuKaihi.nextCount(chain: Chain, now: number, params: Params?): number
	local p = paramsOf(params)
	-- 境界ちょうどで減らすため、時刻の引き算の丸めの誤差の分だけ足す
	local decayed = math.floor((math.max(now - chain.lastAt, 0) + 1e-9) / p.ChainDecay)
	return math.max(chain.count - decayed, 0) + 1
end

-- 続けて count 回目の回避の後隙（秒）
function KinkyuKaihi.recovery(count: number, params: Params?): number
	local p = paramsOf(params)
	return math.min(p.Recovery + (math.max(count, 1) - 1) * p.RecoveryPerChain, p.MaxRecovery)
end

-- 続けて count 回目の回避のタイムライン。動き終わって後隙が明けるまで次の行動を受け付けない
function KinkyuKaihi.timeline(count: number, params: Params?): Config.ActionTimeline
	local p = paramsOf(params)
	local recovery = KinkyuKaihi.recovery(count, p)
	return {
		Startup = 0,
		Active = p.Duration,
		Recovery = recovery,
		CancelFrom = p.Duration + recovery,
		Advance = p.Distance,
		-- ガードを押したままならガードに戻る
		Next = "Guard",
	}
end

-- 時刻 now に回避を始めた後の続けた回数
function KinkyuKaihi.record(chain: Chain, now: number, params: Params?): Chain
	return { count = KinkyuKaihi.nextCount(chain, now, params), lastAt = now }
end

return KinkyuKaihi
