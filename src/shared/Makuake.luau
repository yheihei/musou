--!strict
-- 出撃の幕開け（#358）。出撃メンバーの誰かの画面が戦場を映し始めたことを、サーバーが出撃ごとに 1 度だけ覚える合図。
-- 開始の会話（開始のイベントシーン・戦闘の画面で流す開始の行と、その前に頼まれた出撃メンバーへの台詞と目標の指示）は、
-- これを待って始める。待たせるのは画面に出す会話だけで、戦闘のフェーズ・敵の動き・段の進みは待たせない。
-- 状態は StageService が持ち、待つ側は StageService.makuakeMatsu だけを使う。
-- ステージ ID と入り方では分けない。Roblox の API は使わない。
--
-- - 画面を隠す側（クライアントの暗転。#352）は会話を知らず、明けたことを知らせるだけ。会話の側は、画面がなぜ隠れていたかを
--   知らず、この合図だけを待つ
-- - 出撃のたびに待ち始め（hajimeru）、出撃メンバーの誰か 1 人の知らせ（aizu）で開く。全員は待たない
-- - 知らせが来なくても、出撃してから上限の秒（Config.luau の Anten 節の Jogen。クライアントの暗転が必ず明ける秒と同じ）で
--   必ず開く（toki。別の時計からは jogen）。開始の会話が始まらないまま止まらない
-- - 知らせは信用しすぎない。受けるのは、待っている間の、出撃して残っているメンバーからの、サーバーの準備の合図
--   （workspace の Attribute の SentoJunbi。#352）が立っている間の最初の 1 回だけ。準備の合図が立つ前はクライアントの暗転が
--   条件では明けないので、その間の知らせは受けない（窓口の SetAntenTome on の間は上限の秒で開く）
-- - 1 度開いたら、その出撃の間は開いたまま。戦闘中の再出撃と途中参加は、もう開いているので何も待たない
-- - ロビーへ戻ったら待ちをやめる（yameru）。出撃していない間は、誰も待たせない（sunda が true）

local Config = require("./Config")

local Makuake = {}

-- 段階。Nashi は出撃していない、Machi は出撃して合図を待っている、Aita は開いた
export type Dan = "Nashi" | "Machi" | "Aita"

-- 開いた理由。Aizu は出撃メンバーの画面が明けた知らせ、Jogen は上限の秒
export type Riyu = "Aizu" | "Jogen"

export type State = {
	dan: Dan,
	-- 出撃の番号（待ち始めるたびに 1 増える）
	ban: number,
	-- 待ち始めた時刻（出撃した時刻）
	hajimeAt: number,
	-- 開いた時刻
	aitaAt: number?,
	riyu: Riyu?,
	-- 知らせで開いたときの、知らせた人の名前
	dare: string?,
	-- 開始の会話の最初の 1 本を送った時刻と、その ID（台詞 ID かシーン ID。計測用）
	gyoAt: number?,
	gyo: string?,
}

-- 知らせを受けるときの様子
export type Uke = {
	-- 知らせた人が、出撃して残っているメンバー（待機中でない）か
	member: boolean,
	-- サーバーの準備の合図が立っているか
	junbi: boolean,
	-- 知らせた人の名前
	dare: string,
}

function Makuake.new(): State
	return {
		dan = "Nashi",
		ban = 0,
		hajimeAt = 0,
		aitaAt = nil,
		riyu = nil,
		dare = nil,
		gyoAt = nil,
		gyo = nil,
	}
end

-- 出撃した。合図を待ち始める（前の出撃の記録は捨てる）
function Makuake.hajimeru(state: State, now: number): State
	return {
		dan = "Machi",
		ban = state.ban + 1,
		hajimeAt = now,
		aitaAt = nil,
		riyu = nil,
		dare = nil,
		gyoAt = nil,
		gyo = nil,
	}
end

-- ロビーへ戻った。待ちをやめる（記録は次の出撃まで残す）。出撃していなければ何も変えない
function Makuake.yameru(state: State): State
	if state.dan == "Nashi" then
		return state
	end
	local next = table.clone(state)
	next.dan = "Nashi"
	return next
end

local function akeru(state: State, now: number, riyu: Riyu, dare: string?): State
	local next = table.clone(state)
	next.dan = "Aita"
	next.aitaAt = now
	next.riyu = riyu
	next.dare = dare
	return next
end

-- 画面が明けた知らせを受ける。待っている間の、出撃して残っているメンバーからの、準備の合図が立っている間の知らせだけで開く。
-- 受けなければ同じ表を返す（もう開いている・出撃していない・メンバーでない・準備の合図が立っていない）
function Makuake.aizu(state: State, now: number, uke: Uke): State
	if state.dan ~= "Machi" or not uke.member or not uke.junbi then
		return state
	end
	return akeru(state, now, "Aizu", uke.dare)
end

-- 上限の秒までの残り。待っていなければ 0
function Makuake.jogenNokori(state: State, now: number): number
	if state.dan ~= "Machi" then
		return 0
	end
	return math.max(state.hajimeAt + Config.Anten.Jogen - now, 0)
end

-- 上限の秒が来たか（待っている間だけ）
function Makuake.jogenKita(state: State, now: number): boolean
	return state.dan == "Machi" and now - state.hajimeAt >= Config.Anten.Jogen
end

-- 時間がたった。待っている間に上限の秒が来ていたら開く。変わらなければ同じ表を返す
function Makuake.toki(state: State, now: number): State
	if not Makuake.jogenKita(state, now) then
		return state
	end
	return akeru(state, now, "Jogen", nil)
end

-- 上限の秒の別の時計が鳴った。待っていれば、時刻を比べずに開く（時計のずれで開き損ねない）。待っていなければ同じ表を返す
function Makuake.jogen(state: State, now: number): State
	if state.dan ~= "Machi" then
		return state
	end
	return akeru(state, now, "Jogen", nil)
end

-- 開始の会話を始めてよいか。待っている間だけ false（出撃していない間も true）
function Makuake.sunda(state: State): boolean
	return state.dan ~= "Machi"
end

-- 開始の会話の行（か開始のイベントシーン）を送った。開いた後の最初の 1 本だけ覚える。覚えなければ同じ表を返す
function Makuake.gyo(state: State, now: number, id: string): State
	if state.dan ~= "Aita" or state.gyoAt ~= nil then
		return state
	end
	local next = table.clone(state)
	next.gyoAt = now
	next.gyo = id
	return next
end

local function byo(value: number?, kara: number): string
	return if value then string.format("%.2f", math.max(value - kara, 0)) else "-"
end

-- 今の様子の 1 行（確認用。窓口の DumpAnten が後ろに足す。英数字だけ）。
-- kaiwa は段階（Machi は開始の会話を待たせている、Aita は始めてよい、Nashi は出撃していない）、riyu は開いた理由
-- （Aizu は画面が明けた知らせ、Jogen は上限の秒）、dare は知らせた人、ake は出撃してから開くまでの秒、gyo1 は出撃してから
-- 開始の会話の最初の 1 本を送るまでの秒、id はその台詞 ID かシーン ID、nokori は待っている間の上限までの残りの秒。
-- ロビーへ戻った後も、次の出撃までは前の出撃の riyu から後ろを残す
function Makuake.bun(state: State, now: number): string
	local kara = state.hajimeAt
	local text = string.format(
		"kaiwa=%s riyu=%s dare=%s ake=%s gyo1=%s id=%s",
		state.dan,
		state.riyu or "-",
		state.dare or "-",
		byo(state.aitaAt, kara),
		byo(state.gyoAt, kara),
		state.gyo or "-"
	)
	if state.dan == "Machi" then
		text ..= string.format(" nokori=%.2f", Makuake.jogenNokori(state, now))
	end
	return text
end

return Makuake
