--!strict
-- 仕掛けた秘計（伏兵・爆破罠）のミニマップの×（#113・#116 の PM判断 2026-10-24。本人のプレイの感想を受けて、待っている間の
-- 置物で戦場を隠さず、仕掛けた場所はミニマップで分かるようにする）。サーバーの MinimapService がこの帳簿で仕掛けを持ち、
-- ReplicatedStorage の FOLDER の下に仕掛けごとの Configuration を置いて、クライアントの MinimapController が×で描く。
-- 強調の秒数と倍率は Config.luau の Minimap 節にある。Roblox の API は使わない。
--
-- - 世界には置物も札も出さない（伏兵の草むらと「伏兵 N」の札、爆破罠の樽と「爆破罠」の札をやめた。当たり判定も残さない）
-- - ×は仕掛けた軍がプレイヤーの軍（味方軍）のときだけ帳簿に入れる（miseru）。敵軍の伏兵と罠の位置はクライアントへ出さない
-- - 伏兵の×は、奇襲したとき（Kishu）・兵が 0 になって消えたなどで撤去したとき（Tekkyo）・戦闘が終わったとき（StageEnd）に消す。
--   待っている時間では消さない（伏兵の期限は無い）。爆破罠の×は、爆発したとき（Bakuhatsu）・爆発せずに制圧されて外したとき
--   （Tekkyo）・戦闘が終わったときに消す
-- - 爆破罠が爆発したら、元の×を1回だけ短く強調してから消す（Bakuhatsu の hazusu が強調を始め、ShikakeKyochoTime 秒の後に
--   kyochoOwari で外す。見え方は kyochoOf）。強調している×は、撤去では消さない（同じ爆発の後片付けで強調を打ち切らない）。
--   戦闘の終わりでは強調していても消す。撤去と戦闘の終わりでは強調しない
-- - 外した理由と強調したかを記録に残す（窓口の DumpShikake で見る。出撃ごとに空にする）

local Config = require("./Config")
local Gun = require("./Gun")

export type Params = Config.MinimapSection

-- ×を出す秘計
export type HikeiId = "Fukuhei" | "Bakuhawana"

-- ×を外した理由。Kishu は伏兵の奇襲、Bakuhatsu は爆破罠の爆発、Tekkyo は発動せずに外した（伏兵の兵が 0 になって消えた・
-- 爆破罠が爆発せずに制圧された）、StageEnd は戦闘の終わり
export type Riyu = "Kishu" | "Bakuhatsu" | "Tekkyo" | "StageEnd"

-- 仕掛け1つ。位置は水平の (x, z)。時刻は呼ぶ側の時計（サーバーは workspace:GetServerTimeNow()）
export type Entry = {
	-- Configuration の名前（nameOf）
	name: string,
	hikei: HikeiId,
	-- 仕掛けた対象（伏兵は伏兵部隊の ID、爆破罠は拠点の ID）
	target: string,
	x: number,
	z: number,
	-- 置いた時刻と、強調を始めた時刻（爆発したとき）
	okuAt: number,
	kyochoAt: number?,
}

-- ×を外した記録（窓口の DumpShikake の kiroku）。byo は置いてから外すまで（強調したら強調を始めるまで）の秒
export type Kiroku = {
	name: string,
	hikei: HikeiId,
	target: string,
	riyu: Riyu,
	kyocho: boolean,
	byo: number,
}

export type State = {
	-- 名前から引く、出している仕掛け（強調している×を含む）
	entries: { [string]: Entry },
	-- 外した記録（古い順。KIROKU_MAX まで）
	kiroku: { Kiroku },
}

local Shikake = {}

-- 仕掛けの Configuration を置く ReplicatedStorage のフォルダの名前と、Configuration の Attribute の名前。
-- Hikei は秘計 ID、Position は位置（Vector2 の X と Y にワールドの X と Z）、Kyocho は強調を始めた時刻（爆発した×だけ）
Shikake.FOLDER = "Shikake"
Shikake.HIKEI_ATTRIBUTE = "Hikei"
Shikake.POSITION_ATTRIBUTE = "Position"
Shikake.KYOCHO_ATTRIBUTE = "Kyocho"

-- ×を出す軍（プレイヤーの軍）
Shikake.MISERU_GUN = "Mikatagun" :: Gun.Gun

-- 外した記録を残す数
local KIROKU_MAX = 20
-- 強調のうち、×を大きくしていく間の割合（残りは大きくしたまま薄れさせる）
local OKIKU_WARIAI = 0.3

-- 空の帳簿。出撃ごとに作り直す
function Shikake.newState(): State
	return { entries = {}, kiroku = {} }
end

-- 仕掛けた軍 gun の×を出すか（プレイヤーの軍だけ）
function Shikake.miseru(gun: Gun.Gun): boolean
	return gun == Shikake.MISERU_GUN
end

-- 秘計 hikei の対象 target の仕掛けの名前（Configuration と、ミニマップの×の Frame の名前）
function Shikake.nameOf(hikei: HikeiId, target: string): string
	return `{hikei}_{target}`
end

-- 仕掛けを帳簿に入れて返す。出さない軍（miseru）なら入れずに nil。同じ名前の仕掛けがあれば（強調していても）置き換える
function Shikake.oku(
	state: State,
	hikei: HikeiId,
	target: string,
	gun: Gun.Gun,
	x: number,
	z: number,
	now: number
): Entry?
	if not Shikake.miseru(gun) then
		return nil
	end
	local entry: Entry = {
		name = Shikake.nameOf(hikei, target),
		hikei = hikei,
		target = target,
		x = x,
		z = z,
		okuAt = now,
		kyochoAt = nil,
	}
	state.entries[entry.name] = entry
	return entry
end

-- 秘計 hikei の対象 target の×を (x, z) へ動かす（潜んでいる伏兵部隊が窓口などで動かされたとき）。動かしたらその仕掛けを返し、
-- 帳簿に無い・強調している・同じ位置なら nil
function Shikake.ugokasu(state: State, hikei: HikeiId, target: string, x: number, z: number): Entry?
	local entry = state.entries[Shikake.nameOf(hikei, target)]
	if not entry or entry.kyochoAt ~= nil or (entry.x == x and entry.z == z) then
		return nil
	end
	entry.x = x
	entry.z = z
	return entry
end

local function addKiroku(state: State, entry: Entry, riyu: Riyu, now: number)
	table.insert(state.kiroku, {
		name = entry.name,
		hikei = entry.hikei,
		target = entry.target,
		riyu = riyu,
		kyocho = riyu == "Bakuhatsu",
		byo = math.round((now - entry.okuAt) * 10) / 10,
	})
	while #state.kiroku > KIROKU_MAX do
		table.remove(state.kiroku, 1)
	end
end

-- 秘計 hikei の対象 target の×を、理由 riyu で外す。Bakuhatsu なら帳簿に残して強調を始め（kyochoAt）、ほかは帳簿から外す。
-- 強調している×は、StageEnd のほかでは外さない。外したか強調を始めたら記録を足してその仕掛けを返し、何もしなければ nil
-- （帳簿に無い・もう強調している）
function Shikake.hazusu(state: State, hikei: HikeiId, target: string, riyu: Riyu, now: number): Entry?
	local entry = state.entries[Shikake.nameOf(hikei, target)]
	if not entry then
		return nil
	end
	if entry.kyochoAt ~= nil and riyu ~= "StageEnd" then
		return nil
	end
	if riyu == "Bakuhatsu" then
		entry.kyochoAt = now
	else
		state.entries[entry.name] = nil
	end
	-- 強調した×を戦闘の終わりで消すときは、もう爆発で記録したので足さない
	if not (riyu == "StageEnd" and entry.kyochoAt ~= nil) then
		addKiroku(state, entry, riyu, now)
	end
	return entry
end

-- 戦闘の終わり。出している仕掛けを全部外して、外した仕掛けを名前の順に返す（強調している×も外す）
function Shikake.hazusuAll(state: State, now: number): { Entry }
	local names: { string } = {}
	for name in state.entries do
		table.insert(names, name)
	end
	table.sort(names)
	local result: { Entry } = {}
	for _, name in names do
		local entry = state.entries[name]
		local removed = Shikake.hazusu(state, entry.hikei, entry.target, "StageEnd", now)
		if removed then
			table.insert(result, removed)
		end
	end
	return result
end

-- 強調を始めてから ShikakeKyochoTime 秒が過ぎた×を帳簿から外し、外した仕掛けを名前の順に返す
function Shikake.kyochoOwari(state: State, now: number, params: Params?): { Entry }
	local p = params or Config.Minimap
	local names: { string } = {}
	for name, entry in state.entries do
		local at = entry.kyochoAt
		if at ~= nil and now - at >= p.ShikakeKyochoTime then
			table.insert(names, name)
		end
	end
	table.sort(names)
	local result: { Entry } = {}
	for _, name in names do
		table.insert(result, state.entries[name])
		state.entries[name] = nil
	end
	return result
end

-- 強調を始めてから elapsed 秒の×の見え方。大きさの倍率（1 から ShikakeKyochoScale）と透明度（0 から 1）。初めの OKIKU_WARIAI の
-- 間に大きくし、残りの間は大きくしたまま薄れさせる。ShikakeKyochoTime を過ぎたら nil（出さない）。elapsed が負なら 0 とみなす
function Shikake.kyochoOf(elapsed: number, params: Params?): (number?, number?)
	local p = params or Config.Minimap
	local time = p.ShikakeKyochoTime
	if time <= 0 then
		return nil, nil
	end
	local t = math.max(elapsed, 0) / time
	if t >= 1 then
		return nil, nil
	end
	local okiku = math.min(t / OKIKU_WARIAI, 1)
	-- 大きくするのは初めに速く、後でゆっくり（二次の減速）
	local scale = 1 + (p.ShikakeKyochoScale - 1) * (1 - (1 - okiku) ^ 2)
	local transparency = math.max(t - OKIKU_WARIAI, 0) / (1 - OKIKU_WARIAI)
	return scale, transparency
end

return Shikake
