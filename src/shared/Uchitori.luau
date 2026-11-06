--!strict
-- 再起できない敵将の最終撃破（討ち取り）で、撃破したプレイヤーのキャラクターに台詞「敵将、討ち取った！！」（Serifu.luau の
-- Uchitori）を言わせるかの判断（#138 の PM判断 2026-10-23 20:10）。Roblox の API は使わない。台詞を出すのはサーバーの
-- UchitoriService、秒数は Config.luau の Uchitori 節にある。
--
-- - 最終撃破の確定は、帳簿の上忍の軍団が退場（Taijo）へ移って、GundanNotice.kindFor が撃破（Uchitori）を返したとき。
--   一時退避・予備兵なし（伏兵の返却で予備兵が戻れば再起できる）・安全な再起先が無い待ちは確定にしない
-- - 撃破の帰属は、上忍の体力を 0 にした攻撃のプレイヤー（JoninService.defeated の2つ目の値。毒のとどめは毒を付けた人。
--   撃破数に数える人と同じ）。部隊の交戦・単騎の戦い・AI の上忍と首領の秘計など、プレイヤーの付かない撃破は帰属なし
-- - 帰属は、帳簿が実際の撃破に数えたとき（Gundan.gekiha の2つ目の値）だけ軍団ごとに書き換える。重ねての知らせ（数えない）
--   では取り替えない。再起した上忍がまた撃破されたら、その撃破の帰属に替える（帰属なしなら前の帰属を消す）
-- - 再起待ちの間に残った兵が尽きて遅れて退場したときも、退場の前の最後の撃破の帰属を使う。帰属が無ければ誰にも付けず、
--   台詞を出さない（撃破の知らせと専用の音は出す）
-- - 帰属のプレイヤーが今も出撃メンバーでなければ出さない。出すのは SerifuMatome 秒に1本まで（同時の最終撃破で同じ台詞を
--   重ねず1本にまとめ、戦闘中の台詞の順番待ちに積まない）
-- - 撃破数・士気・勝敗は数えない（JoninService とほかのサービスが撃破ごとに1回数える）
-- - 直接の最終撃破（戦場から退場へ。予備兵も残った兵も無い敵将の撃破）で討ち取りの台詞が出る（まとめを含む）ときは、同じ撃破の
--   知らせ（JoninService.defeated の1回）の戦況の台詞 Gekiha（ハヤテの B15 と操作キャラクターの差し込み）を出さずに出したことに
--   する（habuku。#125 の PM判断 2026-11-05 22:59）。倒れた本人の最終離脱 → 討ち取りの2本にし、省いた台詞は後で出さない。
--   一時退避の後の遅れた退場と、討ち取りの台詞が出ない撃破（AI の撃破・帰属の人がいない）では省かない

local Config = require("./Config")
local GundanNotice = require("./GundanNotice")

-- 台詞を出すかの結果。出す・帰属が無い（AI の撃破）・帰属のプレイヤーがもう出撃メンバーでない・前の台詞とまとめる
export type Kekka = "Dasu" | "Kizokunashi" | "Inai" | "Matome"

export type State<P> = {
	-- 軍団 ID から引く、帳簿が最後に実際の撃破に数えた撃破の帰属（プレイヤー）。帰属なしの撃破なら入れない
	kizoku: { [string]: P },
	-- 最後に討ち取りの台詞を出した時刻
	serifuAt: number,
}

local Uchitori = {}

Uchitori.kekkaList = { "Dasu", "Kizokunashi", "Inai", "Matome" } :: { Kekka }

function Uchitori.new<P>(): State<P>
	return { kizoku = {}, serifuAt = -math.huge }
end

-- 上忍の軍団 gundanId の上忍が撃破された。by は撃破の帰属（プレイヤー。無ければ nil）、counted は帳簿が実際の撃破に数えたか
-- （Gundan.gekiha の2つ目の値）。数えた撃破のときだけ帰属を書き換え、帰属なしなら前の帰属を消す
function Uchitori.gekiha<P>(state: State<P>, gundanId: string, by: P?, counted: boolean)
	if not counted then
		return
	end
	state.kizoku[gundanId] = by
end

-- 上忍の軍団 gundanId の最終撃破が確定した。退場の前の最後の撃破の帰属を返して外す（退場した軍団は戻らない）。
-- 帰属が無ければ nil（誰にも付けない）
function Uchitori.kakutei<P>(state: State<P>, gundanId: string): P?
	local by = state.kizoku[gundanId]
	state.kizoku[gundanId] = nil
	return by
end

-- 時刻 now に確定した最終撃破に、帰属のプレイヤーのキャラクターの台詞を出すか。aru は帰属があるか、iru はそのプレイヤーが
-- 今も出撃メンバーか。出すと決めたら時刻を覚える。matome は台詞を1本にまとめる秒数（省くと Config.luau の Uchitori 節の
-- SerifuMatome）
function Uchitori.serifuOf<P>(state: State<P>, now: number, aru: boolean, iru: boolean, matome: number?): Kekka
	if not aru then
		return "Kizokunashi"
	end
	if not iru then
		return "Inai"
	end
	if now - state.serifuAt < (matome or Config.Uchitori.SerifuMatome) then
		return "Matome"
	end
	state.serifuAt = now
	return "Dasu"
end

-- 上忍の軍団の様子が mae から ima へ移った最終撃破の確定で、台詞の判断が kekka のとき、同じ撃破の知らせの戦況の台詞 Gekiha を
-- 省くか。直接の最終撃破（戦場から退場へ）で、討ち取りの台詞を出すか前の台詞とまとめたときだけ
function Uchitori.habuku(mae: GundanNotice.Yosu, ima: GundanNotice.Yosu, kekka: Kekka): boolean
	return mae == "Ikiteru" and ima == "Tettai" and (kekka == "Dasu" or kekka == "Matome")
end

return Uchitori
