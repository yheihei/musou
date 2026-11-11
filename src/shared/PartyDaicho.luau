--!strict
-- 複数の組（パーティー）の台帳。ロビーのサーバーが、募集中の組をいくつも持つための計算（#185 の案2、#186）。
-- 組ごとの決まり（入った順、リーダーの交代）は Party.luau をそのまま使う。
-- 1人は同時に1つの組にだけ入れる。全員が抜けた組は消す。
-- 出撃した組（ロビー以外のフェーズ）には途中から入れない。Roblox の API は使わない。
-- 持つのは PartyService（#188）。募集の旗（Config の Boshu 節）が有効なロビーのサーバーだけで使い、
-- 旗が無効のサーバーと戦闘のサーバーは、今までの1サーバー1パーティー（Party.luau）のまま。

local Config = require("./Config")
local Party = require("./Party")
local RemoteSchema = require("./RemoteSchema")

export type Kumi = {
	-- 台帳の中で重ならない番号（1から）。消えた組の番号は使い回さない
	id: number,
	-- この組の人数の上限（1〜Config.Party.MaxMembers）。1 なら募集なしのソロ
	jogen: number,
	party: Party.Party,
}

export type Daicho = {
	-- 作った順に並べる
	kumi: { Kumi },
	-- 次に作る組に振る番号
	nextId: number,
	-- 人がいる組の番号
	shozoku: { [number]: number },
}

-- 断る理由
export type Riyu =
	"Shozokuzumi" -- もうどこかの組にいる
	| "JogenFusei" -- 上限が 1〜最大人数の整数でない
	| "KumiNashi" -- その番号の組が無い
	| "Manin" -- 上限まで埋まっている
	| "Shutsugekichu" -- 出撃した後の組
	| "ShozokuNashi" -- どの組にもいない
	| "LeaderDenai" -- リーダーではない
	| "NinzuChoka" -- 今の人数より上限を小さくしようとした

local PartyDaicho = {}

-- 断る理由を、本人の画面に出す拒否の理由（RejectMessage）にする。画面に出さない理由（形の崩れた値など）は nil
function PartyDaicho.rejectOf(riyu: Riyu): RemoteSchema.RejectReason?
	if riyu == "LeaderDenai" then
		return "NotLeader"
	elseif riyu == "NinzuChoka" then
		return "NinzuChoka"
	elseif riyu == "ShozokuNashi" then
		return "Waiting"
	elseif riyu == "Shutsugekichu" then
		return "NotLobby"
	end
	return nil
end

function PartyDaicho.new(): Daicho
	return { kumi = {}, nextId = 1, shozoku = {} }
end

local function jogenOk(jogen: number): boolean
	return jogen == math.floor(jogen) and jogen >= 1 and jogen <= Config.Party.MaxMembers
end

function PartyDaicho.get(daicho: Daicho, kumiId: number): Kumi?
	for _, kumi in daicho.kumi do
		if kumi.id == kumiId then
			return kumi
		end
	end
	return nil
end

-- その人がいる組。どこにもいなければ nil
function PartyDaicho.kumiOf(daicho: Daicho, userId: number): Kumi?
	local kumiId = daicho.shozoku[userId]
	return if kumiId then PartyDaicho.get(daicho, kumiId) else nil
end

-- 組のリーダー（一番早く入った人）。組ごとに独立している
function PartyDaicho.leader(kumi: Kumi): Party.Member?
	return Party.leader(kumi.party)
end

function PartyDaicho.ninzu(kumi: Kumi): number
	return #kumi.party.members
end

function PartyDaicho.isFull(kumi: Kumi): boolean
	return PartyDaicho.ninzu(kumi) >= kumi.jogen
end

-- 新しい組を作り、作った人をリーダーとして入れる
function PartyDaicho.tsukuru(daicho: Daicho, userId: number, name: string, jogen: number): (Kumi?, Riyu?)
	if daicho.shozoku[userId] then
		return nil, "Shozokuzumi"
	end
	if not jogenOk(jogen) then
		return nil, "JogenFusei"
	end
	local kumi: Kumi = { id = daicho.nextId, jogen = jogen, party = Party.new() }
	daicho.nextId += 1
	Party.join(kumi.party, userId, name)
	table.insert(daicho.kumi, kumi)
	daicho.shozoku[userId] = kumi.id
	return kumi, nil
end

-- 今ある組に入る
function PartyDaicho.sanka(daicho: Daicho, kumiId: number, userId: number, name: string): (Kumi?, Riyu?)
	if daicho.shozoku[userId] then
		return nil, "Shozokuzumi"
	end
	local kumi = PartyDaicho.get(daicho, kumiId)
	if not kumi then
		return nil, "KumiNashi"
	end
	if kumi.party.phase ~= "Lobby" then
		return nil, "Shutsugekichu"
	end
	if PartyDaicho.isFull(kumi) then
		return nil, "Manin"
	end
	Party.join(kumi.party, userId, name)
	daicho.shozoku[userId] = kumi.id
	return kumi, nil
end

-- 組から抜ける。いた組と、その組が消えたかを返す。どこにもいなければ nil。
-- リーダーが抜けたら、その組で次に早く入った人がリーダーになる（Party.leader）
function PartyDaicho.nukeru(daicho: Daicho, userId: number): (Kumi?, boolean)
	local kumi = PartyDaicho.kumiOf(daicho, userId)
	daicho.shozoku[userId] = nil
	if not kumi then
		return nil, false
	end
	Party.leave(kumi.party, userId)
	if #kumi.party.members > 0 then
		return kumi, false
	end
	for index, other in daicho.kumi do
		if other == kumi then
			table.remove(daicho.kumi, index)
			break
		end
	end
	return kumi, true
end

-- リーダーが自分の組の上限を変える。今の人数より小さくはできない。出撃した後は変えられない
function PartyDaicho.setJogen(daicho: Daicho, userId: number, jogen: number): (Kumi?, Riyu?)
	local kumi = PartyDaicho.kumiOf(daicho, userId)
	if not kumi then
		return nil, "ShozokuNashi"
	end
	local leader = PartyDaicho.leader(kumi)
	if not leader or leader.userId ~= userId then
		return nil, "LeaderDenai"
	end
	if kumi.party.phase ~= "Lobby" then
		return nil, "Shutsugekichu"
	end
	if not jogenOk(jogen) then
		return nil, "JogenFusei"
	end
	if jogen < PartyDaicho.ninzu(kumi) then
		return nil, "NinzuChoka"
	end
	kumi.jogen = jogen
	return kumi, nil
end

return PartyDaicho
