--!strict
-- 出撃と帰還でサーバーを移るときの計算（#185 の案2、#187）。
-- ロビーのサーバーは、出撃する組を同じ Place の予約サーバーへ送る。送るときに「切符」を TeleportData に載せ、
-- 着いたサーバーが切符を読んで戦闘を始める。結果の後は、帰還の切符を持たせて公開サーバーへ帰す。
--
-- - 切符はクライアントから見え、作り変えられる。ここでは形だけを確かめる。中身（開放済みのステージ、選べるキャラクターと秘計）は
--   着いたサーバーが今の選択の決まり（SelectionRules）を通して確かめ直す
-- - 戦闘のサーバーかどうかは、本番は予約サーバーの印（PrivateServerId があり、持ち主がいない）で決める。
--   Studio のテストでは PrivateServerId がいつも空なので、出撃の切符を持って着いたかで決める（帰還の切符では決めない）
-- - Roblox の API は使わない。送る・読むのは src/server/Services/IdoService

local Config = require("./Config")
local Hikei = require("./Hikei")
local RemoteSchema = require("./RemoteSchema")

-- 切符の形の版。形を変えたら上げる（古い版の切符は読まない）
-- 試行の名前（shiko。#190）は無くても読める欄として足したので、上げていない（送る側と着く側の版が違う間も、出撃を続けられる）
local VERSION = 1

export type Shurui = "Shutsugeki" | "Kikan"

export type Member = {
	-- UserId
	id: number,
	-- 選んだキャラクター。選んでいなければ nil
	chara: string?,
	-- 選んだ順の秘計
	hikei: { string },
}

export type Kippu = {
	v: number,
	shurui: Shurui,
	-- 出撃の切符は出撃するステージとメンバー。帰還の切符は、戦の前に選んでいたものの控え（#603。無くてもよい）
	stage: string?,
	members: { Member }?,
	-- ここから下は出撃の切符だけ
	-- 送った組のリーダーの UserId（着いたサーバーでもリーダーにする）。メンバーの中の人。無ければ着いた順で決まる
	leader: number?,
	-- 試行の名前（送るたびに送る側が新しく作る。同じ試行で送った人の切符は同じ値）。着いたサーバーが、最初に着いた人の切符と
	-- 後から着いた人の切符を照らすのに使う（#190 の PM判断 2026-11-14）。この欄の無い古い切符は nil どうしで照らす
	shiko: string?,
}

-- 送る前の、記録の書き込みの待ちの結果
export type Hozon =
	"Matsu" -- まだ書いている。待つ
	| "Kaketa" -- 書けた。送る
	| "Shippai" -- 上限が来ても、保存に失敗した変更が残っている。送らない
	| "Jikangire" -- 上限が来ても、書き終わっていない。送らない

-- 着いたサーバーで、切符のメンバーを待つか
export type Tochaku =
	"Matsu" -- まだ着いていない人がいる
	| "Hajimeru" -- 全員とリーダーが着いた。出撃する
	| "Chushi" -- 期限までにそろわなかった。出撃を中止する（着いた人だけでは始めない）

-- 着いたサーバーで、最初に着いた人の切符と、後から着いた人の切符を照らした結果
export type Shogo =
	"Au" -- 同じ試行の切符で、その人は期待メンバー
	| "KippuNashi" -- 切符が無い（読めない切符も）
	| "Shurui" -- 出撃の切符でない
	| "Shiko" -- 試行が違う
	| "Stage" -- ステージが違う
	| "Member" -- 期待メンバー（人・順・選択）が違う
	| "Leader" -- リーダーが違う
	| "Hazure" -- 切符は同じだが、その人が期待メンバーにいない

local ShutsugekiIdo = {}

ShutsugekiIdo.VERSION = VERSION
-- 戦闘のサーバーかを置く workspace の Attribute（boolean。IdoService が置く）
ShutsugekiIdo.SENTO_ATTRIBUTE = "SentoServer"
-- 着いたサーバーの、切符からの出撃の進みを置く workspace の Attribute（Machi・Hajimeta・Akirameta・Yameta・Chushi。
-- IdoService が置く）。Chushi は、期待メンバーがそろわずに出撃を中止した状態（#190 の PM判断 2026-11-14）。このサーバーでは
-- もう出撃せず、着いた人は出撃前の画面の「公開ロビーへ戻る」で帰る
ShutsugekiIdo.TOCHAKU_ATTRIBUTE = "ShutsugekiTochaku"

local function utsusu(members: { Member }): { Member }
	local list: { Member } = {}
	for _, member in members do
		table.insert(list, { id = member.id, chara = member.chara, hikei = table.clone(member.hikei) })
	end
	return list
end

-- 出撃の切符を作る。members は出撃する順。leader は組のリーダーの UserId、shiko は試行の名前
function ShutsugekiIdo.shutsugekiKippu(stageId: string, members: { Member }, leader: number?, shiko: string?): Kippu
	return {
		v = VERSION,
		shurui = "Shutsugeki",
		stage = stageId,
		members = utsusu(members),
		leader = leader,
		shiko = shiko,
	}
end

-- 帰還の切符を作る。stage と members は、帰る人の選択の控え（帰った先で出撃前の画面に戻す。#603）
function ShutsugekiIdo.kikanKippu(stageId: string?, members: { Member }?): Kippu
	return {
		v = VERSION,
		shurui = "Kikan",
		stage = stageId,
		members = if members and #members > 0 then utsusu(members) else nil,
	}
end

-- 試行の名前の形（英数字とハイフン。GUID が入る長さまで）
local function isShiko(value: unknown): boolean
	return type(value) == "string" and #value >= 1 and #value <= 64 and string.match(value, "^[%w%-]+$") ~= nil
end

local function isUserId(value: unknown): boolean
	return type(value) == "number" and value == value and value % 1 == 0 and math.abs(value) < 2 ^ 53 and value ~= 0
end

-- 1 から count までの整数だけを添字に持つ配列か（穴や文字列の添字が無い）
local function isArray(value: unknown, max: number): boolean
	if type(value) ~= "table" then
		return false
	end
	local count = 0
	for key in value :: { [unknown]: unknown } do
		if type(key) ~= "number" or key % 1 ~= 0 or key < 1 then
			return false
		end
		count += 1
	end
	return count <= max and count == #(value :: { unknown })
end

local function readMember(value: unknown): Member?
	if type(value) ~= "table" then
		return nil
	end
	local raw = value :: { [string]: unknown }
	if not isUserId(raw.id) then
		return nil
	end
	if raw.chara ~= nil and not RemoteSchema.isId(raw.chara) then
		return nil
	end
	if not isArray(raw.hikei, Hikei.MOCHIKOMI_MAX) then
		return nil
	end
	local hikei: { string } = {}
	for _, id in raw.hikei :: { unknown } do
		if not RemoteSchema.isId(id) or table.find(hikei, id :: string) then
			return nil
		end
		table.insert(hikei, id :: string)
	end
	return { id = raw.id :: number, chara = raw.chara :: string?, hikei = hikei }
end

-- TeleportData から切符を読む。形が正しくなければ nil（切符なしとして扱う）。読んだ値は写しで返す
function ShutsugekiIdo.yomu(data: unknown): Kippu?
	if type(data) ~= "table" then
		return nil
	end
	local raw = data :: { [string]: unknown }
	if raw.v ~= VERSION then
		return nil
	end
	local kikan = raw.shurui == "Kikan"
	if kikan and raw.members == nil then
		-- 控えの無い帰還の切符（前の版のサーバーからも）
		return ShutsugekiIdo.kikanKippu()
	end
	if not kikan and raw.shurui ~= "Shutsugeki" then
		return nil
	end
	if not RemoteSchema.isId(raw.stage) and not (kikan and raw.stage == nil) then
		return nil
	end
	if not isArray(raw.members, Config.Party.MaxMembers) or #(raw.members :: { unknown }) == 0 then
		return nil
	end
	local members: { Member } = {}
	local seen: { [number]: boolean } = {}
	for _, value in raw.members :: { unknown } do
		local member = readMember(value)
		if not member or seen[member.id] then
			return nil
		end
		seen[member.id] = true
		table.insert(members, member)
	end
	if kikan then
		return ShutsugekiIdo.kikanKippu(raw.stage :: string?, members)
	end
	-- リーダーはメンバーの中の人だけ。そうでなければ切符ごと読まない
	if raw.leader ~= nil and (not isUserId(raw.leader) or not seen[raw.leader :: number]) then
		return nil
	end
	-- 試行の名前は無くてもよい（この欄の無い版の切符）。あるのに形が正しくなければ切符ごと読まない
	if raw.shiko ~= nil and not isShiko(raw.shiko) then
		return nil
	end
	return {
		v = VERSION,
		shurui = "Shutsugeki",
		stage = raw.stage :: string,
		members = members,
		leader = raw.leader :: number?,
		shiko = raw.shiko :: string?,
	}
end

-- 切符の中の、その人の分。無ければ nil
function ShutsugekiIdo.memberOf(kippu: Kippu, userId: number): Member?
	for _, member in kippu.members or {} do
		if member.id == userId then
			return member
		end
	end
	return nil
end

-- 戦闘のサーバーか。本番は予約サーバーの印で決め、切符は見ない。Studio は出撃の切符を持って着いたかで決める
function ShutsugekiIdo.isSentoServer(
	privateServerId: string,
	privateServerOwnerId: number,
	isStudio: boolean,
	kippu: Kippu?
): boolean
	if isStudio then
		return kippu ~= nil and kippu.shurui == "Shutsugeki"
	end
	return privateServerId ~= "" and privateServerOwnerId == 0
end

-- 経路の旗の既定。本番のサーバーと Studio のテストで別に持つ（Config.Ido の Yukou と YukouStudio）
function ShutsugekiIdo.hata(isStudio: boolean): boolean
	return if isStudio then Config.Ido.YukouStudio else Config.Ido.Yukou
end

-- 主のパーティーの出撃を予約サーバーへ送るか。yukou は経路の旗。戦闘のサーバーからは送らない（リトライからの出撃は同じサーバーで
-- 始める）。送るのは1人の出撃だけ。募集の組の出撃はこれを通さず、人数を問わずいつも送る（ロビーのサーバーでは戦わない。#190）
function ShutsugekiIdo.okuruBeki(yukou: boolean, sento: boolean, ninzu: number): boolean
	return yukou and not sento and ninzu == 1
end

-- 着いたサーバーで、切符のメンバーのうち着いた人数と、リーダーが着いたかと、最初の人が着いてからの秒から、待つか始めるかを決める
-- （#190 の PM判断 2026-11-14）。yotei は期待メンバーの数、tsuita はそのうち照合の合った切符で着いている数、
-- leaderTsuita は切符のリーダーが着いているか（リーダーの無い切符は true を渡す）。
-- 全員とリーダーが着いたら始める。期限（Config.Ido.TochakuKigen）が来てもそろっていなければ、着いた人だけでは始めずに中止する。
-- 期限は延ばさない。中止は戻らない（期限の後に全員がそろっても、IdoService は判断し直さない）
function ShutsugekiIdo.tochaku(yotei: number, tsuita: number, leaderTsuita: boolean, keika: number): Tochaku
	if yotei > 0 and tsuita >= yotei and leaderTsuita then
		return "Hajimeru"
	end
	if keika < Config.Ido.TochakuKigen then
		return "Matsu"
	end
	return "Chushi"
end

local function onajiMember(a: Member, b: Member): boolean
	if a.id ~= b.id or a.chara ~= b.chara or #a.hikei ~= #b.hikei then
		return false
	end
	for index, id in a.hikei do
		if b.hikei[index] ~= id then
			return false
		end
	end
	return true
end

-- 着いたサーバーで、最初に着いた人の切符（saisho。出撃の切符）と、userId の人が持って着いた切符（ato）を照らす。
-- 試行・ステージ・期待メンバー（人・順・選択）・リーダーがすべて同じで、その人が期待メンバーにいれば Au。
-- 最初の人も自分の切符で照らす（自分が期待メンバーにいない切符は Hazure）
function ShutsugekiIdo.shogo(saisho: Kippu, ato: Kippu?, userId: number): Shogo
	if not ato then
		return "KippuNashi"
	end
	if ato.shurui ~= "Shutsugeki" then
		return "Shurui"
	end
	if ato.shiko ~= saisho.shiko then
		return "Shiko"
	end
	if ato.stage ~= saisho.stage then
		return "Stage"
	end
	local a, b = saisho.members or {}, ato.members or {}
	if #a ~= #b then
		return "Member"
	end
	for index, member in a do
		if not onajiMember(member, b[index]) then
			return "Member"
		end
	end
	if ato.leader ~= saisho.leader then
		return "Leader"
	end
	return if ShutsugekiIdo.memberOf(saisho, userId) then "Au" else "Hazure"
end

-- 着いたサーバーで、人が押した出撃（Remote）を断る理由。jotai は切符からの出撃の進み（無ければ nil）、jido は IdoService が
-- 切符のとおりに出撃している最中の呼び出しか。中止（Chushi）の後は、このサーバーではもう出撃させない（着いた人だけの
-- 部分開戦と、遅れて着いた人との開戦を防ぐ）。待っている間（Machi）は、IdoService の出撃だけを通す
function ShutsugekiIdo.shutsugekiTome(jotai: string?, jido: boolean): ("TochakuChushi" | "TochakuMachi")?
	if jotai == "Chushi" then
		return "TochakuChushi"
	end
	if jotai == "Machi" and not jido then
		return "TochakuMachi"
	end
	return nil
end

-- 着いたサーバーで選び直しと出撃を断られたとき、もう一度試すか。keika は最初の人が着いてからの秒。
-- 記録の読み込みが済むまでは断られるので、期限（Config.Ido.ErabiKigen）までくり返す
function ShutsugekiIdo.erabinaosu(keika: number): boolean
	return keika < Config.Ido.ErabiKigen
end

-- クライアントが、入室したときにタイトル画面を出すか。切符を持って着いた人（出撃も帰還も）には出さない
function ShutsugekiIdo.titleDasu(kippu: Kippu?): boolean
	return kippu == nil
end

-- クライアントが、切符からの出撃を待つ間か（覆いを出し、出撃前の画面を出さない）。
-- shutsugekiMita は出撃メンバーとしてロビー以外のフェーズを見たか、jotai は TOCHAKU_ATTRIBUTE の値、keika は入室からの秒。
-- サーバーがあきらめたか中止したか、期限（Config.Ido.ErabiKigen）が来たら待たない（出撃前の画面に任せる）
function ShutsugekiIdo.shutsugekiMachi(kippu: Kippu?, shutsugekiMita: boolean, jotai: unknown, keika: number): boolean
	if not kippu or kippu.shurui ~= "Shutsugeki" or shutsugekiMita then
		return false
	end
	if jotai == "Akirameta" or jotai == "Yameta" or jotai == "Chushi" then
		return false
	end
	return keika < Config.Ido.ErabiKigen
end

-- 出撃の一枚絵の幕（ShutsujinMaku）の障子が閉まり切るまで、移動の呼び出しを待つか（#606）。keika は待ち始めてからの秒で、
-- 記録の書き込みの待ちと同時に数える。帰還に幕は無いので待たない
function ShutsugekiIdo.makuMachi(shutsugeki: boolean, keika: number): boolean
	local maku = Config.Shutsujin
	return shutsugeki and keika < maku.Shimeru + maku.ShimeruByo + maku.Tame
end

-- 送る前の、記録の書き込みの待ち（#192 の PM判断 2026-11-12 01:54）。kakikomiChu は送る人の誰かの記録に書いていない変更が
-- 残っているか（書いている最中も）、shippai はその中に保存に失敗した変更があるか、keika は待ち始めてからの秒。
-- 書けたら送る。上限（Config.Ido.HozonMachi）が来ても書けていなければ、送らない（着いた先が古い記録で始めるのを避ける）
function ShutsugekiIdo.hozon(kakikomiChu: boolean, shippai: boolean, keika: number): Hozon
	if not kakikomiChu then
		return "Kaketa"
	end
	if keika < Config.Ido.HozonMachi then
		return "Matsu"
	end
	return if shippai then "Shippai" else "Jikangire"
end

-- 移動の初期化に失敗した（TeleportInitFailed）とき、もう一度送るか。kaisu はこれまでにやり直した回数
function ShutsugekiIdo.yarinaosu(kaisu: number): boolean
	return kaisu < Config.Ido.Yarinaoshi
end

return ShutsugekiIdo
