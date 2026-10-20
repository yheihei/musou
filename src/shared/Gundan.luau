--!strict
-- 軍団の帳簿と、上忍の軍団の状態の遷移（#181 の試作）。Roblox の API は使わない。
-- 軍団は兵の数を持つまとまりで、部隊として戦場に出ている現在兵と、まだ部隊に入っていない予備兵を持つ。
-- 軍団の残兵力は現在兵と予備兵の合計、軍の総兵力はその軍の全軍団の残兵力の合計、総兵力の差は味方軍 − 敵軍。
-- 値は Config.luau の Gundan 節にある。ゲームからはまだ使わない（通常版の守備の補充・伏兵・上忍の撃破は今までどおりで、
-- 試験設定でつないでから使う）。再出撃の兵力（Saishutsugeki の帳簿）とは別の数。
--
-- 帳簿の決まり
-- - どの部隊もどれか1つの軍団に属し、2つの軍団には数えない。現在兵は軍団の部隊の兵数の合計で、
--   個体として姿を現した下忍もその中に数える（個体の出し入れでは帳簿を動かさない）
-- - 残兵力が減るのは損耗だけ。戦闘（交戦・個体の撃破・秘計）、敗走（拠点の陥落で範囲の中にいた部隊の残り）、
--   陥落（陥落した拠点の守備の軍団の予備兵）、再起（上忍が戻るたびに払う予備兵）の4つの理由で数える
-- - 補充・再編・伏兵の出し入れは、同じ軍団の予備兵と現在兵の間で移すだけで、残兵力は変わらない。
--   別の軍団の予備兵は使わない（融通しない）。予備兵が 0 なら補充も再編もしない
-- - 部隊の兵数は douki で戦場の兵数に合わせる。帳簿より少なければ差を1回だけ損耗にし、同じ値をもう一度渡しても減らさない。
--   帳簿より多い（補充を通していない）ときは合わせず、問題として返す
-- - 開始時の残兵力から損耗の合計を引くと、今の残兵力になる（kensa で確かめる）
-- - 残兵力と総兵力の 0 は勝敗にしない（勝敗は首領の撃破と本陣の制圧などのまま）
--
-- 所属（fromHaichi。ステージの配置から開始時の帳簿を作る）
-- - 上忍が率いる部隊は、その上忍の軍団（軍団 ID は配置の部隊 ID）。防衛の上忍の部隊も上忍の軍団で、
--   拠点の補充を受けるときもその軍団の予備兵から出す
-- - 上忍のいない部隊は、始まる拠点の守備の軍団の部隊。本陣なら首領の軍団（軍団長は首領）
-- - 上忍のいない部隊が始まらない拠点には、部隊の無い守備の軍団（Shubi<拠点 ID>。本陣なら首領の軍団）を作る
-- - 開始時の予備兵は、部隊の開始時の兵数 × YobiheiRate。部隊の無い守備の軍団は、守備の上限 × (1 + YobiheiRate)
-- - 伏兵部隊は、使った上忍か首領の軍団の予備兵から出す（プレイヤーが使ったら味方軍の首領の軍団。fukuheiGundanOf）。
--   潜んだまま期限が切れたら、残りを同じ軍団の予備兵へ返す
--
-- 上忍の軍団の状態（首領の軍団はいつも健在で、首領の撃破でも変えない。守備の軍団は健在と退場だけ）
-- - 健在（Kenzai）: 上忍が部隊を率いている
-- - 帰還（Kikan）: 率いる部隊を失った上忍（部隊喪失）が再編先へ向かう。再編先は呼ぶ側が決めて setSaihensaki で渡す
--   （決まるまでは nil）。着いたことも呼ぶ側が tochaku で知らせる（瞬間移動で着いたことにしない）
-- - 帰還不能（KikanFuno）: 向かえる再編先が無く、理由を持ってその場で待つ。再編先が決まれば帰還へ
-- - 再編（Saihen）: 再編先で、予備兵から率いる部隊へ SaihenInterval ごとに SaihenHeisu を移す。進めてよいとき
--   （安全で交戦していない。呼ぶ側が決める）だけ移し、部隊が再編の上限に届くか予備兵が尽きたら健在（部隊が 0 なら防備）
-- - 防備（Bobi）: 再編先にいるが予備兵が無く、上忍だけで拠点を守る（着いたときに予備兵が無い、再起の損耗で予備兵が
--   尽きた、再編中に部隊を失って予備兵も無い）。予備兵が戻れば（伏兵の返却）再編へ
-- - 再起待ち（Saikimachi）: 残兵力のある軍団の上忍が撃破された。SaikiDelay 秒たったら、予備兵から SaikiSonmo
--   （足りなければ残り全部）を損耗にして、上限の SaikiHealth の体力で再起先に戻り、再編に入る。予備兵が 0 なら再起しない
-- - 退場（Taijo）: 残兵力が 0 の軍団の上忍が撃破された（再起待ちの間に残兵力が 0 になったときも）。戻らない
-- - 上忍が撃破された後に残った部隊は、上忍なしで同じ軍団に残る。再起した上忍は、その部隊でなく予備兵から部隊を立て直す
-- - 拠点が陥落したら、その拠点へ帰還・再編・防備していた元の軍の軍団は、再編先を外して帰還に戻る（選び直す）

local Config = require("./Config")
local Gun = require("./Gun")
local Haichi = require("./Haichi")
local Kyoten = require("./Kyoten")
local Stages = require("./Stages")

export type Params = Config.GundanSection

-- 軍団の種類。上忍の軍団・首領の軍団・守備の軍団
export type Kind = "Jonin" | "Shuryo" | "Shubi"

export type Jotai = "Kenzai" | "Kikan" | "KikanFuno" | "Saihen" | "Bobi" | "Saikimachi" | "Taijo"

-- 損耗の理由。戦闘（交戦・個体の撃破・秘計）・敗走（陥落で範囲の中にいた部隊の残り）・陥落（守備の軍団の予備兵）・再起
export type SonmoReason = "Sento" | "Haiso" | "Kanraku" | "Saiki"

-- 帰還不能と再起できない理由。候補の拠点が無い・候補がどれも危険・候補へ通れる道が無い・予備兵が無い
export type Reason = "NoCandidate" | "Kiken" | "NoRoute" | "NoYobihei"

-- 部隊を外すときの残りの扱い。敗走は残りを損耗にし、返却は残りを同じ軍団の予備兵へ戻す
export type RemoveMode = "Haiso" | "Henkyaku"

-- 再起できなかった理由。再起待ちでない・待ちの秒数がまだ・予備兵が無い・再起先が無い
export type SaikiFailure = "NotSaikimachi" | "TooEarly" | "NoYobihei" | "NoDestination"

export type Gundan = {
	-- 軍団 ID。配置の部隊から作った軍団はその部隊 ID、部隊の無い守備の軍団は Shubi<拠点 ID>。部隊が 0 になっても変えない
	id: string,
	gun: Gun.Gun,
	kind: Kind,
	-- 軍団長（上忍か首領）のキャラクター ID。守備の軍団と、首領のいないステージの首領の軍団は nil
	jonin: string?,
	-- 守る拠点（首領と守備の軍団）。上忍の軍団は nil
	kyoten: string?,
	-- 再編で立て直す部隊の兵数の上限（開始時の部隊の兵数。部隊の無い守備の軍団は守備の上限）
	saihenMax: number,
	-- 予備兵
	yobihei: number,
	-- 部隊 ID から引く、軍団の部隊の兵数（現在兵の内訳）
	heisu: { [string]: number },
	-- 上忍が率いている部隊 ID（heisu の中の1つ）。率いていなければ nil
	butai: string?,
	-- 開始時の残兵力
	shoki: number,
	-- 理由ごとの損耗の合計
	sonmo: { [SonmoReason]: number },
	jotai: Jotai,
	-- 帰還・再編・防備の行き先の拠点 ID
	saihensaki: string?,
	-- 帰還不能か、再起待ちで再起できない理由
	reason: Reason?,
	-- 上忍が撃破された時刻（再起待ちの間だけ。時刻は呼ぶ側の時計の秒）
	gekihaAt: number?,
	-- 再編で次に兵を移せる時刻
	saihenAt: number?,
	-- 再起した回数
	saikiCount: number,
	-- 再編で作った部隊 ID に振った番号
	saihenCount: number,
}

export type State = {
	-- 軍団 ID から引く軍団
	gundan: { [string]: Gundan },
	-- 足した順の軍団 ID
	order: { string },
	-- 部隊 ID から引く、属する軍団 ID
	butaiOf: { [string]: string },
}

-- 軍団を足すときの中身
export type AddSpec = {
	id: string,
	gun: Gun.Gun,
	kind: Kind,
	jonin: string?,
	kyoten: string?,
	saihenMax: number,
	-- 開始時の部隊と兵数（部隊 ID から引く）。省くと部隊なし
	heisu: { [string]: number }?,
	-- 上忍が率いる部隊（heisu の中の1つ）。上忍の軍団でだけ使う
	butai: string?,
	yobihei: number,
}

-- 首領のキャラクター ID。軍で引く。首領のいない軍は nil
export type Shuryo = { Mikatagun: string?, Tekigun: string? }

-- 再編で予備兵から部隊へ移した兵。created は部隊を新しく帳簿に入れたか（呼ぶ側が再編先に部隊を作る）
export type SaihenMove = { butai: string, amount: number, created: boolean }

local Gundan = {}

Gundan.kindList = { "Jonin", "Shuryo", "Shubi" } :: { Kind }
Gundan.jotaiList = { "Kenzai", "Kikan", "KikanFuno", "Saihen", "Bobi", "Saikimachi", "Taijo" } :: { Jotai }
Gundan.sonmoReasonList = { "Sento", "Haiso", "Kanraku", "Saiki" } :: { SonmoReason }

-- 部隊の無い守備の軍団の ID の頭
Gundan.SHUBI_PREFIX = "Shubi"
-- 再編で作る部隊の ID の、軍団 ID の後ろに付ける語（軍団 ID と同じ部隊がもう帳簿にあるとき）
Gundan.SAIHEN_SUFFIX = "Saihen"

local function paramsOf(params: Params?): Params
	return params or Config.Gundan
end

-- 0 以上の整数にする
local function count(value: number): number
	return math.max(math.floor(value), 0)
end

local function newSonmo(): { [SonmoReason]: number }
	return { Sento = 0, Haiso = 0, Kanraku = 0, Saiki = 0 }
end

-- 空の帳簿
function Gundan.new(): State
	return { gundan = {}, order = {}, butaiOf = {} }
end

-- 軍団を足す。同じ ID の軍団がいるか、部隊がもうほかの軍団に属していれば足さずに nil と理由を返す
function Gundan.add(state: State, spec: AddSpec): (Gundan?, string?)
	if state.gundan[spec.id] then
		return nil, `軍団 {spec.id} はもうある`
	end
	local heisu: { [string]: number } = {}
	local genzaihei = 0
	for butaiId, value in spec.heisu or {} do
		local owner = state.butaiOf[butaiId]
		if owner then
			return nil, `部隊 {butaiId} はもう軍団 {owner} に属する`
		end
		heisu[butaiId] = count(value)
		genzaihei += heisu[butaiId]
	end
	local led = spec.butai
	if led and heisu[led] == nil then
		return nil, `率いる部隊 {led} が軍団 {spec.id} の部隊に無い`
	end
	local yobihei = count(spec.yobihei)
	local gundan: Gundan = {
		id = spec.id,
		gun = spec.gun,
		kind = spec.kind,
		jonin = spec.jonin,
		kyoten = spec.kyoten,
		saihenMax = count(spec.saihenMax),
		yobihei = yobihei,
		heisu = heisu,
		butai = if spec.kind == "Jonin" then led else nil,
		shoki = genzaihei + yobihei,
		sonmo = newSonmo(),
		jotai = "Kenzai",
		saihensaki = nil,
		reason = nil,
		gekihaAt = nil,
		saihenAt = nil,
		saikiCount = 0,
		saihenCount = 0,
	}
	state.gundan[spec.id] = gundan
	table.insert(state.order, spec.id)
	for butaiId in heisu do
		state.butaiOf[butaiId] = spec.id
	end
	return gundan, nil
end

-- 守備の軍団（守備か首領の軍団）。拠点 kyotenId を守る、軍 gun の軍団のうち先に足したもの。無ければ nil
function Gundan.shubiOf(state: State, kyotenId: string, gun: Gun.Gun): Gundan?
	for _, id in state.order do
		local gundan = state.gundan[id]
		if gundan.kind ~= "Jonin" and gundan.kyoten == kyotenId and gundan.gun == gun then
			return gundan
		end
	end
	return nil
end

-- ステージの配置から開始時の帳簿を作る（所属の決まりは先頭のコメント）。shuryo は両軍の首領のキャラクター ID。
-- 部隊の兵数は Config.luau の Butai 節（Haichi.heisuOf）で引き、無い部隊は入れずに問題として返す
function Gundan.fromHaichi(haichi: Haichi.Haichi, shuryo: Shuryo?, params: Params?): (State, { string })
	local p = paramsOf(params)
	local state = Gundan.new()
	local problems: { string } = {}
	local kyotenOf: { [string]: Haichi.Kyoten } = {}
	for _, kyoten in haichi.kyoten do
		kyotenOf[kyoten.id] = kyoten
	end
	local function shuryoOf(gun: Gun.Gun): string?
		if not shuryo then
			return nil
		end
		return if gun == "Mikatagun" then shuryo.Mikatagun else shuryo.Tekigun
	end
	-- 拠点 kyotenId が軍 gun の本陣か
	local function isHonjinOf(kyotenId: string, gun: Gun.Gun): boolean
		local kyoten = kyotenOf[kyotenId]
		return kyoten ~= nil and kyoten.honjin and kyoten.gun == gun
	end
	local function addOrReport(spec: AddSpec)
		local _, problem = Gundan.add(state, spec)
		if problem then
			table.insert(problems, problem)
		end
	end
	for _, butai in haichi.butai do
		local value = Haichi.heisuOf(haichi.stageId, butai.id)
		if not value or value <= 0 then
			table.insert(problems, `部隊 {butai.id} の兵数が Config.Butai.Heisu に無い`)
			continue
		end
		local heisu = count(value)
		if butai.jonin then
			addOrReport({
				id = butai.id,
				gun = butai.gun,
				kind = "Jonin",
				jonin = butai.jonin,
				kyoten = nil,
				saihenMax = heisu,
				heisu = { [butai.id] = heisu },
				butai = butai.id,
				yobihei = count(heisu * p.YobiheiRate),
			})
		else
			local honjin = isHonjinOf(butai.kyoten, butai.gun)
			addOrReport({
				id = butai.id,
				gun = butai.gun,
				kind = if honjin then "Shuryo" else "Shubi",
				jonin = if honjin then shuryoOf(butai.gun) else nil,
				kyoten = butai.kyoten,
				saihenMax = heisu,
				heisu = { [butai.id] = heisu },
				butai = nil,
				yobihei = count(heisu * p.YobiheiRate),
			})
		end
	end
	for _, kyoten in haichi.kyoten do
		if Gundan.shubiOf(state, kyoten.id, kyoten.gun) then
			continue
		end
		local max = Kyoten.shubiMax(kyoten.honjin)
		addOrReport({
			id = `{Gundan.SHUBI_PREFIX}{kyoten.id}`,
			gun = kyoten.gun,
			kind = if kyoten.honjin then "Shuryo" else "Shubi",
			jonin = if kyoten.honjin then shuryoOf(kyoten.gun) else nil,
			kyoten = kyoten.id,
			saihenMax = max,
			heisu = nil,
			butai = nil,
			yobihei = count(max * (1 + p.YobiheiRate)),
		})
	end
	return state, problems
end

-- ステージ ID から、配置（Haichi.luau）と首領（Stages.luau）を引いて開始時の帳簿を作る。配置が無ければ nil
function Gundan.forStage(stageId: string, params: Params?): (State?, { string })
	local haichi = Haichi.get(stageId)
	if not haichi then
		return nil, { `ステージ {stageId} の配置が無い` }
	end
	local stage = Stages.get(stageId)
	local shuryo: Shuryo = if stage then { Mikatagun = stage.shuryo.mikatagun, Tekigun = stage.shuryo.tekigun } else {}
	return Gundan.fromHaichi(haichi, shuryo, params)
end

function Gundan.get(state: State, id: string): Gundan?
	return state.gundan[id]
end

-- 足した順の軍団の一覧（表は写し。軍団の表はそのもの）
function Gundan.list(state: State): { Gundan }
	local result = {}
	for _, id in state.order do
		table.insert(result, state.gundan[id])
	end
	return result
end

-- 部隊が属する軍団。帳簿に無い部隊なら nil
function Gundan.ofButai(state: State, butaiId: string): Gundan?
	local id = state.butaiOf[butaiId]
	return if id then state.gundan[id] else nil
end

-- 上忍か首領が率いる軍団。無ければ nil
function Gundan.ofJonin(state: State, characterId: string): Gundan?
	for _, id in state.order do
		local gundan = state.gundan[id]
		if gundan.jonin == characterId then
			return gundan
		end
	end
	return nil
end

-- 軍の首領の軍団。無ければ nil
function Gundan.shuryoOf(state: State, gun: Gun.Gun): Gundan?
	for _, id in state.order do
		local gundan = state.gundan[id]
		if gundan.kind == "Shuryo" and gundan.gun == gun then
			return gundan
		end
	end
	return nil
end

-- 伏兵部隊の兵を出す軍団。characterId（使った上忍か首領のキャラクター ID）の軍団が軍 gun にあればそれ、
-- 無ければ（プレイヤーが使ったとき）軍 gun の首領の軍団。退場した軍団は使わない。どちらも無ければ nil
function Gundan.fukuheiGundanOf(state: State, gun: Gun.Gun, characterId: string?): Gundan?
	local own = if characterId then Gundan.ofJonin(state, characterId) else nil
	if own and own.gun == gun and own.jotai ~= "Taijo" then
		return own
	end
	local shuryo = Gundan.shuryoOf(state, gun)
	return if shuryo and shuryo.jotai ~= "Taijo" then shuryo else nil
end

-- 現在兵。軍団の部隊の兵数の合計
function Gundan.genzaiheiOf(gundan: Gundan): number
	local total = 0
	for _, value in gundan.heisu do
		total += value
	end
	return total
end

-- 残兵力。現在兵と予備兵の合計
function Gundan.zanheiryokuOf(gundan: Gundan): number
	return Gundan.genzaiheiOf(gundan) + gundan.yobihei
end

-- 損耗の合計（理由を問わない）
function Gundan.sonmoOf(gundan: Gundan): number
	local total = 0
	for _, value in gundan.sonmo do
		total += value
	end
	return total
end

-- 軍の総兵力。その軍の全軍団（退場した軍団も 0 として）の残兵力の合計
function Gundan.soheiryokuOf(state: State, gun: Gun.Gun): number
	local total = 0
	for _, id in state.order do
		local gundan = state.gundan[id]
		if gundan.gun == gun then
			total += Gundan.zanheiryokuOf(gundan)
		end
	end
	return total
end

-- 総兵力の差。味方軍の総兵力 − 敵軍の総兵力（味方軍が多ければ正、同じなら 0）
function Gundan.saOf(state: State): number
	return Gundan.soheiryokuOf(state, "Mikatagun") - Gundan.soheiryokuOf(state, "Tekigun")
end

-- 画面に出す総兵力の差の文。正は +、負は -（ASCII）を付け、同じなら 0。端数は 0 の側へ切り捨てる
function Gundan.saText(sa: number): string
	local value = if sa >= 0 then math.floor(sa) else -math.floor(-sa)
	if value > 0 then
		return `+{value}`
	elseif value < 0 then
		return `-{-value}`
	end
	return "0"
end

-- 損耗を記録する
local function addSonmo(gundan: Gundan, amount: number, reason: SonmoReason)
	if amount > 0 then
		gundan.sonmo[reason] += amount
	end
end

-- 残兵力が 0 になった軍団を退場させる。守備の軍団と、上忍が撃破された上忍の軍団だけ（生きている上忍と首領の軍団は残す）
local function settle(gundan: Gundan)
	if gundan.jotai == "Taijo" or Gundan.zanheiryokuOf(gundan) > 0 then
		return
	end
	if gundan.kind == "Shubi" or (gundan.kind == "Jonin" and gundan.jotai == "Saikimachi") then
		gundan.jotai = "Taijo"
		gundan.butai = nil
		gundan.saihensaki = nil
		gundan.reason = nil
		gundan.gekihaAt = nil
		gundan.saihenAt = nil
	end
end

-- 率いる部隊の兵数。率いていなければ 0
local function ledHeisuOf(gundan: Gundan): number
	local led = gundan.butai
	return if led then gundan.heisu[led] or 0 else 0
end

-- 再編を終える。率いる部隊があれば健在（再編先を外す）、無ければ防備（再編先にとどまる）
local function finishSaihen(gundan: Gundan)
	gundan.saihenAt = nil
	if ledHeisuOf(gundan) > 0 then
		gundan.jotai = "Kenzai"
		gundan.saihensaki = nil
	else
		gundan.jotai = "Bobi"
	end
end

-- 補充。部隊の軍団の予備兵から want まで（予備兵が足りなければある分だけ）部隊へ移し、移した兵数を返す。
-- 残兵力は変わらない。帳簿に無い部隊か、予備兵が 0 なら 0（別の軍団の予備兵は使わない）
function Gundan.hoju(state: State, butaiId: string, want: number): number
	local gundan = Gundan.ofButai(state, butaiId)
	if not gundan then
		return 0
	end
	local moved = math.min(count(want), gundan.yobihei)
	if moved <= 0 then
		return 0
	end
	gundan.yobihei -= moved
	gundan.heisu[butaiId] += moved
	return moved
end

-- 予備兵から want まで（足りなければある分だけ）出して、新しい部隊 butaiId として軍団に入れ、出した兵数を返す。
-- 残兵力は変わらない。軍団が無いか退場した、部隊 ID がもう帳簿にある、予備兵が 0 なら、部隊を入れずに 0
-- （補充で作る守備の部隊・伏兵部隊・再編の部隊）
function Gundan.addButai(state: State, gundanId: string, butaiId: string, want: number): number
	local gundan = state.gundan[gundanId]
	if not gundan or gundan.jotai == "Taijo" or state.butaiOf[butaiId] then
		return 0
	end
	local moved = math.min(count(want), gundan.yobihei)
	if moved <= 0 then
		return 0
	end
	gundan.yobihei -= moved
	gundan.heisu[butaiId] = moved
	state.butaiOf[butaiId] = gundan.id
	return moved
end

-- 損耗。部隊の兵数を amount まで（部隊の兵数を超えない）減らし、減らした兵数を返す。理由を省くと戦闘。
-- 帳簿に無い部隊なら 0
function Gundan.sonmo(state: State, butaiId: string, amount: number, reason: SonmoReason?): number
	local gundan = Gundan.ofButai(state, butaiId)
	if not gundan then
		return 0
	end
	local current = gundan.heisu[butaiId]
	local loss = math.min(count(amount), current)
	if loss <= 0 then
		return 0
	end
	gundan.heisu[butaiId] = current - loss
	addSonmo(gundan, loss, reason or "Sento")
	settle(gundan)
	return loss
end

-- 部隊の兵数を戦場の兵数 heisu に合わせる。帳簿より少なければ差を損耗にして（理由を省くと戦闘）減らした兵数を返す。
-- 同じ値をもう一度渡しても減らさない。帳簿より多いか、帳簿に無い部隊なら合わせずに 0 と問題を返す
function Gundan.douki(state: State, butaiId: string, heisu: number, reason: SonmoReason?): (number, string?)
	local gundan = Gundan.ofButai(state, butaiId)
	if not gundan then
		return 0, `部隊 {butaiId} は帳簿に無い`
	end
	local current = gundan.heisu[butaiId]
	local actual = count(heisu)
	if actual > current then
		return 0,
			`部隊 {butaiId} の兵数 {actual} が帳簿の {current} より多い（補充を通していない）`
	end
	return Gundan.sonmo(state, butaiId, current - actual, reason), nil
end

-- 部隊を帳簿から外し、残りの兵数を返す。残りは、敗走（Haiso）なら損耗、返却（Henkyaku）なら同じ軍団の予備兵に戻す。
-- 健在の上忍が率いる部隊を外したら、上忍は帰還に移る（部隊喪失。再編先は呼ぶ側が setSaihensaki で決める）。
-- 再編中に率いる部隊を外したら、予備兵があれば再編を続け（次に移すときに部隊を作り直す）、無ければ防備に移る。
-- 帳簿に無い部隊なら 0
function Gundan.removeButai(state: State, butaiId: string, mode: RemoveMode): number
	local gundan = Gundan.ofButai(state, butaiId)
	if not gundan then
		return 0
	end
	local rest = gundan.heisu[butaiId]
	gundan.heisu[butaiId] = nil
	state.butaiOf[butaiId] = nil
	if rest > 0 then
		if mode == "Henkyaku" then
			gundan.yobihei += rest
		else
			addSonmo(gundan, rest, "Haiso")
		end
	end
	if gundan.butai == butaiId then
		gundan.butai = nil
		if gundan.jotai == "Kenzai" then
			gundan.jotai = "Kikan"
			gundan.saihensaki = nil
			gundan.saihenAt = nil
		elseif gundan.jotai == "Saihen" and gundan.yobihei <= 0 then
			gundan.jotai = "Bobi"
			gundan.saihenAt = nil
		end
	end
	settle(gundan)
	return rest
end

-- 拠点 kyotenId が軍 gun から陥落したときの帳簿。haisoButai は範囲の中にいた軍 gun の部隊（潜んでいる伏兵部隊は入れない）で、
-- 残りを敗走の損耗にする。その拠点を守る軍 gun の守備の軍団（守備か首領の軍団）は予備兵を陥落の損耗にする
-- （範囲の外に出ていた部隊は残る）。その拠点へ帰還・再編・防備していた軍 gun の上忍の軍団は、再編先を外して帰還に戻る。
-- 減った残兵力の合計を返す
function Gundan.kanraku(state: State, kyotenId: string, gun: Gun.Gun, haisoButai: { string }): number
	local lost = 0
	for _, butaiId in haisoButai do
		local gundan = Gundan.ofButai(state, butaiId)
		if gundan and gundan.gun == gun then
			lost += Gundan.removeButai(state, butaiId, "Haiso")
		end
	end
	for _, id in state.order do
		local gundan = state.gundan[id]
		if gundan.gun ~= gun or gundan.jotai == "Taijo" then
			continue
		end
		if gundan.kind ~= "Jonin" and gundan.kyoten == kyotenId then
			local yobihei = gundan.yobihei
			gundan.yobihei = 0
			addSonmo(gundan, yobihei, "Kanraku")
			lost += yobihei
			settle(gundan)
		elseif
			gundan.kind == "Jonin"
			and gundan.saihensaki == kyotenId
			and (gundan.jotai == "Kikan" or gundan.jotai == "Saihen" or gundan.jotai == "Bobi")
		then
			gundan.jotai = "Kikan"
			gundan.saihensaki = nil
			gundan.saihenAt = nil
		end
	end
	return lost
end

-- 上忍の軍団の上忍が撃破された。残兵力があれば再起待ち（撃破された時刻 now から数える）、0 なら退場にして、状態を返す。
-- 率いていた部隊は、上忍なしで同じ軍団に残る。もう再起待ちか退場なら何もしない（撃破を二重に数えない）。
-- 首領と守備の軍団は変えない（首領の撃破は勝敗で決着し、首領は再起しない）。軍団が無ければ nil
function Gundan.gekiha(state: State, gundanId: string, now: number): Jotai?
	local gundan = state.gundan[gundanId]
	if not gundan then
		return nil
	end
	if gundan.kind ~= "Jonin" or gundan.jotai == "Saikimachi" or gundan.jotai == "Taijo" then
		return gundan.jotai
	end
	gundan.butai = nil
	gundan.saihensaki = nil
	gundan.saihenAt = nil
	gundan.reason = nil
	if Gundan.zanheiryokuOf(gundan) <= 0 then
		gundan.jotai = "Taijo"
		gundan.gekihaAt = nil
	else
		gundan.jotai = "Saikimachi"
		gundan.gekihaAt = now
	end
	return gundan.jotai
end

-- 帰還・帰還不能・再編・防備の上忍の軍団の再編先を決め、状態を返す。kyotenId が nil なら帰還不能にし、理由 reason
-- （省くと NoCandidate）を持たせる。今と同じ再編先なら変えない（再編を始め直さない）。別の再編先なら帰還に移り、
-- 率いる部隊があれば率いたまま向かう。健在・再起待ち・退場の軍団と、上忍の軍団でなければ変えない。軍団が無ければ nil
function Gundan.setSaihensaki(state: State, gundanId: string, kyotenId: string?, reason: Reason?): Jotai?
	local gundan = state.gundan[gundanId]
	if not gundan then
		return nil
	end
	local jotai = gundan.jotai
	if
		gundan.kind ~= "Jonin"
		or (jotai ~= "Kikan" and jotai ~= "KikanFuno" and jotai ~= "Saihen" and jotai ~= "Bobi")
	then
		return jotai
	end
	if kyotenId == nil then
		gundan.jotai = "KikanFuno"
		gundan.saihensaki = nil
		gundan.saihenAt = nil
		gundan.reason = reason or "NoCandidate"
		return gundan.jotai
	end
	gundan.reason = nil
	if kyotenId == gundan.saihensaki then
		return jotai
	end
	gundan.jotai = "Kikan"
	gundan.saihensaki = kyotenId
	gundan.saihenAt = nil
	return gundan.jotai
end

-- 帰還していた上忍が再編先に着いた。予備兵があって率いる部隊が再編の上限より少なければ再編（最初の兵は now から移せる）、
-- 予備兵が無いか部隊が上限に届いていれば、率いる部隊があれば健在、無ければ防備に移り、状態を返す。
-- 帰還中でないか再編先が無ければ何もしない（再編を重ねて始めない）。軍団が無ければ nil
function Gundan.tochaku(state: State, gundanId: string, now: number): Jotai?
	local gundan = state.gundan[gundanId]
	if not gundan then
		return nil
	end
	if gundan.jotai ~= "Kikan" or gundan.saihensaki == nil then
		return gundan.jotai
	end
	if gundan.yobihei > 0 and ledHeisuOf(gundan) < gundan.saihenMax then
		gundan.jotai = "Saihen"
		gundan.saihenAt = now
	else
		finishSaihen(gundan)
	end
	return gundan.jotai
end

-- 再編で作る部隊 ID。軍団 ID の部隊が帳簿に無ければ軍団 ID（配置の部隊 ID を使い直す）、あれば軍団 ID の後ろに
-- Saihen と番号を付ける
local function newButaiId(state: State, gundan: Gundan): string
	if not state.butaiOf[gundan.id] then
		return gundan.id
	end
	local number = gundan.saihenCount
	local id
	repeat
		number += 1
		id = `{gundan.id}{Gundan.SAIHEN_SUFFIX}{number}`
	until not state.butaiOf[id]
	gundan.saihenCount = number
	return id
end

-- 再編を進める。再編中の軍団で、進めてよい（susumeru。安全で交戦していない）ときに、前に移してから SaihenInterval
-- たっていれば、予備兵から率いる部隊へ SaihenHeisu（1 未満は 1）まで（再編の上限と予備兵を超えない）移す。
-- 率いる部隊が無ければ、新しい部隊として帳簿に入れて率いる。部隊が上限に届くか予備兵が尽きたら再編を終え、
-- 率いる部隊があれば健在、無ければ防備に移る（進めてよくないときも、予備兵が尽きていれば終える）。
-- 進めてよくないときは、移すのを次の間隔まで延ばす。防備の軍団に予備兵が戻っていれば、再編に戻してから進める。
-- 移した兵（無ければ nil）を返す。同じ時刻に2回呼んでも1回しか移さない
function Gundan.saihenStep(state: State, gundanId: string, now: number, susumeru: boolean, params: Params?): SaihenMove?
	local p = paramsOf(params)
	local gundan = state.gundan[gundanId]
	if not gundan or gundan.kind ~= "Jonin" then
		return nil
	end
	if gundan.jotai == "Bobi" and gundan.yobihei > 0 then
		gundan.jotai = "Saihen"
		gundan.saihenAt = now
	end
	if gundan.jotai ~= "Saihen" then
		return nil
	end
	if gundan.yobihei <= 0 or ledHeisuOf(gundan) >= gundan.saihenMax then
		finishSaihen(gundan)
		return nil
	end
	if not susumeru then
		gundan.saihenAt = now + p.SaihenInterval
		return nil
	end
	local at = gundan.saihenAt
	if at and now < at then
		return nil
	end
	local move: SaihenMove? = nil
	local want = math.min(math.max(count(p.SaihenHeisu), 1), gundan.saihenMax - ledHeisuOf(gundan))
	local led = gundan.butai
	if led then
		local moved = Gundan.hoju(state, led, want)
		if moved > 0 then
			move = { butai = led, amount = moved, created = false }
		end
	else
		local id = newButaiId(state, gundan)
		local moved = Gundan.addButai(state, gundan.id, id, want)
		if moved > 0 then
			gundan.butai = id
			move = { butai = id, amount = moved, created = true }
		end
	end
	gundan.saihenAt = now + p.SaihenInterval
	if gundan.yobihei <= 0 or ledHeisuOf(gundan) >= gundan.saihenMax then
		finishSaihen(gundan)
	end
	return move
end

-- 再起待ちの軍団が今再起できるか（撃破されてから SaikiDelay 秒たち、予備兵がある）
function Gundan.isSaikiReady(gundan: Gundan, now: number, params: Params?): boolean
	local p = paramsOf(params)
	local at = gundan.gekihaAt
	return gundan.jotai == "Saikimachi" and at ~= nil and now - at >= p.SaikiDelay and gundan.yobihei > 0
end

-- 再起待ちの上忍を、再起先の拠点 kyotenId に戻す。予備兵から SaikiSonmo（1 未満は 1。足りなければ残り全部）を
-- 再起の損耗にし、予備兵が残れば再編（最初の兵は now から移せる）、尽きたら防備に移る。
-- 戻した上忍の体力の、上限に対する割合（SaikiHealth）を返す。再起できなければ nil と理由を返し、
-- 予備兵が無いか再起先が無いときは理由を軍団に残す（再起先が無いときの理由は reason。省くと NoCandidate）
function Gundan.saiki(
	state: State,
	gundanId: string,
	kyotenId: string?,
	now: number,
	reason: Reason?,
	params: Params?
): (number?, SaikiFailure?)
	local p = paramsOf(params)
	local gundan = state.gundan[gundanId]
	if not gundan or gundan.jotai ~= "Saikimachi" then
		return nil, "NotSaikimachi"
	end
	local at = gundan.gekihaAt
	if at == nil or now - at < p.SaikiDelay then
		return nil, "TooEarly"
	end
	if gundan.yobihei <= 0 then
		gundan.reason = "NoYobihei"
		return nil, "NoYobihei"
	end
	if kyotenId == nil then
		gundan.reason = reason or "NoCandidate"
		return nil, "NoDestination"
	end
	local cost = math.min(math.max(count(p.SaikiSonmo), 1), gundan.yobihei)
	gundan.yobihei -= cost
	addSonmo(gundan, cost, "Saiki")
	gundan.saikiCount += 1
	gundan.gekihaAt = nil
	gundan.reason = nil
	gundan.butai = nil
	gundan.saihensaki = kyotenId
	if gundan.yobihei > 0 then
		gundan.jotai = "Saihen"
		gundan.saihenAt = now
	else
		gundan.jotai = "Bobi"
		gundan.saihenAt = nil
	end
	return p.SaikiHealth, nil
end

-- 帳簿の検査。数が 0 以上の整数か、どの部隊も1つの軍団にだけ属するか、残兵力が開始時の残兵力から損耗の合計を
-- 引いた数か、退場した軍団に兵が残っていないか、種類に合った状態か、率いる部隊が軍団の部隊にあるかを確かめる。
-- actual（戦場の部隊 ID から引く兵数）を渡すと、帳簿の部隊と戦場の部隊の食い違いも確かめる。問題の文の一覧を返す（並べ替え済み）
function Gundan.kensa(state: State, actual: { [string]: number }?): { string }
	local problems: { string } = {}
	local function isCount(value: number): boolean
		return value >= 0 and value == math.floor(value)
	end
	local seen: { [string]: boolean } = {}
	for _, id in state.order do
		local gundan = state.gundan[id]
		if not gundan then
			table.insert(problems, `軍団 {id} が足した順の一覧にあるのに帳簿に無い`)
			continue
		end
		if seen[id] then
			table.insert(problems, `軍団 {id} が足した順の一覧に2回ある`)
		end
		seen[id] = true
		if not isCount(gundan.yobihei) then
			table.insert(problems, `軍団 {id} の予備兵 {gundan.yobihei} が 0 以上の整数でない`)
		end
		for butaiId, value in gundan.heisu do
			if not isCount(value) then
				table.insert(
					problems,
					`軍団 {id} の部隊 {butaiId} の兵数 {value} が 0 以上の整数でない`
				)
			end
			if state.butaiOf[butaiId] ~= id then
				table.insert(problems, `軍団 {id} の部隊 {butaiId} が、部隊から引く軍団と合わない`)
			end
		end
		local zanheiryoku = Gundan.zanheiryokuOf(gundan)
		local sonmo = Gundan.sonmoOf(gundan)
		if zanheiryoku ~= gundan.shoki - sonmo then
			table.insert(
				problems,
				`軍団 {id} の残兵力 {zanheiryoku} が、開始時の {gundan.shoki} から損耗の合計 {sonmo} を引いた数と合わない`
			)
		end
		if gundan.jotai == "Taijo" and zanheiryoku > 0 then
			table.insert(problems, `退場した軍団 {id} に兵が {zanheiryoku} 残っている`)
		end
		if gundan.kind == "Shuryo" and gundan.jotai ~= "Kenzai" then
			table.insert(problems, `首領の軍団 {id} の状態が {gundan.jotai}（健在だけのはず）`)
		elseif gundan.kind == "Shubi" and gundan.jotai ~= "Kenzai" and gundan.jotai ~= "Taijo" then
			table.insert(
				problems,
				`守備の軍団 {id} の状態が {gundan.jotai}（健在か退場だけのはず）`
			)
		end
		local led = gundan.butai
		if led and gundan.heisu[led] == nil then
			table.insert(problems, `軍団 {id} の率いる部隊 {led} が軍団の部隊に無い`)
		end
	end
	for butaiId, id in state.butaiOf do
		local gundan = state.gundan[id]
		if not gundan or gundan.heisu[butaiId] == nil then
			table.insert(problems, `部隊 {butaiId} から引く軍団 {id} に、その部隊が無い`)
		end
	end
	if actual then
		for butaiId, id in state.butaiOf do
			local gundan = state.gundan[id]
			local value = actual[butaiId]
			if value == nil then
				table.insert(problems, `帳簿の部隊 {butaiId}（軍団 {id}）が戦場に無い`)
			elseif gundan and gundan.heisu[butaiId] ~= nil and count(value) ~= gundan.heisu[butaiId] then
				table.insert(
					problems,
					`部隊 {butaiId} の戦場の兵数 {value} が帳簿の {gundan.heisu[butaiId]} と違う`
				)
			end
		end
		for butaiId in actual do
			if not state.butaiOf[butaiId] then
				table.insert(problems, `戦場の部隊 {butaiId} が帳簿に無い`)
			end
		end
	end
	table.sort(problems)
	return problems
end

-- 窓口や画面に出す、軍団の様子（表は新しく作る）
function Gundan.describe(gundan: Gundan): { [string]: any }
	return {
		id = gundan.id,
		gun = gundan.gun,
		kind = gundan.kind,
		jonin = gundan.jonin,
		kyoten = gundan.kyoten,
		jotai = gundan.jotai,
		genzaihei = Gundan.genzaiheiOf(gundan),
		yobihei = gundan.yobihei,
		zanheiryoku = Gundan.zanheiryokuOf(gundan),
		butai = table.clone(gundan.heisu),
		hikiiru = gundan.butai,
		saihensaki = gundan.saihensaki,
		reason = gundan.reason,
		sonmo = table.clone(gundan.sonmo),
		saikiCount = gundan.saikiCount,
	}
end

return Gundan
