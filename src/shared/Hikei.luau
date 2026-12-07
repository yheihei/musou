--!strict
-- 秘計の定義と使用のルール。持ち込みの検証、発動の検証、1戦1枚1回の使用記録、効果の時間管理を持つ。
-- 各秘計の中身（伏兵部隊や落石の岩など）は、サーバーの秘計の処理（HikeiService に登録）が作る。
-- 時刻は引数で受け取り、効果時間は Config.luau の Hikei 節から引く。Roblox の API は使わない。

local Config = require("./Config")
local Gun = require("./Gun")
local Moji = require("./Moji")
local RemoteSchema = require("./RemoteSchema")

-- 対象の取り方
-- 持ち込みが 0 枚になる理由（Hikei.fusokuOf）
export type Fusoku = "Nokori" | "Oboe"

export type TargetKind =
	"Self" -- 発動者自身
	| "Nearby" -- 発動者の周囲
	| "Underfoot" -- 発動者の足元
	| "RakusekiChiten" -- 近くの落石地点
	| "DaikakeiChiiki" -- 近くの大火計地域
	| "OwnKyoten" -- 発動者が中にいる、発動者の軍の拠点

-- 効果を受ける側。Own は発動者の軍のもの、Opponent は相手の軍のもの
export type Affects = "Own" | "Opponent"

export type Definition = {
	id: string,
	displayName: string,
	-- 選択画面に出す効果の説明。{秒} は Config.luau の効果時間に置き換える（describe）
	description: string,
	-- 墨帯のカットイン（Sumiobi）に出す、効果と対象が分かる短い一文（#182 の PM判断 2026-10-22 17:45）。帯の説明は1行で、狭い
	-- 画面では読める 12px まで縮めても入らなければ末尾を切るので、選択画面の全文より短くし、秒数や落石の一本道の例外を末尾で
	-- 失わない長さにする。{秒} は Config.luau の効果時間、{割合} は Config.luau の割合（WARIAI）に置き換える（tanbunOf）
	tanbun: string,
	-- 強化の秘計か。大喝で打ち消せる
	kyoka: boolean,
	target: TargetKind,
	affects: Affects,
}

-- 使用の失敗の理由
export type UseFailure =
	"NoSlot" -- その番号の枚を持ち込んでいない
	| "Used" -- この戦いで使用済み
	| "NotBattle" -- 戦闘のフェーズでない
	| "Down" -- 発動者が倒れている
	| "NotReady" -- その秘計の処理がまだ無い
	| "NoTarget" -- 対象（近くの落石地点、中にいる味方の拠点など）が無い
	| "AlreadyActive" -- 対象にもう同じ秘計の効果が出ている（重ねがけはできない）
	| "LowTaikyu" -- 対象の拠点の耐久が、爆破罠の爆発する割合をもう下回っている
	| "NoYobihei" -- 兵を出す軍団の予備兵が無い（軍団の帳簿を使うステージの伏兵。#181）
	| "NearTeki" -- 伏兵の設置地点の近くに生きている相手がいる（#113 の PM判断 2026-10-24 14:51）

-- 秘計の効果。1つの対象に1つずつ持つ
export type Effect = {
	hikei: string,
	-- 発動者の ID（プレイヤーは UserId の文字列、上忍と首領はその ID）
	user: string,
	-- 発動者の軍
	gun: Gun.Gun,
	-- 効果を受ける対象の ID（プレイヤー・上忍・首領・部隊・拠点など）
	target: string,
	startedAt: number,
	-- 期限の時刻。期限の無い効果は math.huge
	expiresAt: number,
}

-- 発動者の ID から、使用済みの秘計を引く表
export type Usage = { [string]: { [string]: boolean } }

-- ステージにある、秘計の対象にする場所の数（#359）。落石地点と大火計地域
export type Basho = {
	rakusekiChiten: number,
	daikakeiChiiki: number,
}

local Hikei = {}

-- 持ち込みの上限枚数。秘計のボタン（1〜3、十字キーの左・上・右）の数に合わせた仕様値
Hikei.MOCHIKOMI_MAX = 3

-- プレイヤーの持ち込みと使用済みの秘計を複製する Player の Attribute。秘計 ID をカンマでつないだ文字列（encodeList）
Hikei.MOCHIKOMI_ATTRIBUTE = "HikeiMochikomi"
Hikei.USED_ATTRIBUTE = "HikeiUsed"

Hikei.useFailures = {
	"NoSlot",
	"Used",
	"NotBattle",
	"Down",
	"NotReady",
	"NoTarget",
	"AlreadyActive",
	"LowTaikyu",
	"NoYobihei",
	"NearTeki",
} :: { UseFailure }

-- 設計の表の順。選択画面もこの順に並べる
local ORDER = { "Fukuhei", "Rakuseki", "Daikakei", "Hyoroko", "Bakuhawana", "Chohatsu", "Kishinka", "Daikatsu" }

local definitions: { [string]: Definition } = {
	Fukuhei = {
		id = "Fukuhei",
		displayName = "伏兵",
		-- 期限は無く、その戦闘で奇襲するまで潜む（#113 の PM判断 2026-10-24。前は {秒} に 120 秒を入れていた）
		description = "足元に味方の部隊を潜ませ、近づいた敵の部隊を奇襲して士気を下げる",
		tanbun = "足元に部隊を潜ませ、近づく敵を奇襲する",
		kyoka = false,
		target = "Underfoot",
		affects = "Own",
	},
	Rakuseki = {
		id = "Rakuseki",
		displayName = "落石",
		description = "落石地点の道を岩で塞ぎ、戦いの終わりまで敵の兵站線を切る（一本道は{秒}秒）",
		-- 短い文は「道を塞ぎ、敵の兵站を切る」を基準にする（#114 の PM判断 2026-10-24 15:45。名札の2行目と同じ）
		tanbun = "道を塞ぎ、敵の兵站を切る（一本道は{秒}秒）",
		kyoka = false,
		target = "RakusekiChiten",
		affects = "Opponent",
	},
	Daikakei = {
		id = "Daikakei",
		displayName = "大火計",
		description = "決められた地域にいる敵へ、まとめて大ダメージを与える",
		tanbun = "大火計地域の敵にまとめて大ダメージを与える",
		kyoka = false,
		target = "DaikakeiChiiki",
		affects = "Opponent",
	},
	Hyoroko = {
		id = "Hyoroko",
		displayName = "兵糧庫",
		description = "中にいる味方の拠点を改築する。兵站線が切れても孤立しない",
		-- 対象は自分の軍の通常拠点だけ（本陣は NoTarget）。#136 の PM判断 2026-10-22 18:39 の文
		tanbun = "味方の通常拠点を、兵站が切れても孤立しない兵糧庫にする",
		kyoka = false,
		target = "OwnKyoten",
		affects = "Own",
	},
	Bakuhawana = {
		id = "Bakuhawana",
		displayName = "爆破罠",
		description = "中にいる味方の拠点に仕掛ける。耐久が3分の1まで減ると爆発し、拠点内の敵を吹き飛ばす",
		tanbun = "耐久が{割合}で爆発し、拠点内の敵を吹き飛ばす",
		kyoka = false,
		target = "OwnKyoten",
		affects = "Own",
	},
	Chohatsu = {
		id = "Chohatsu",
		displayName = "挑発",
		description = "近くの敵の上忍を、{秒}秒自分のところへ誘い出す",
		tanbun = "近くの敵の上忍を、{秒}秒自分へ誘い出す",
		kyoka = false,
		target = "Nearby",
		affects = "Opponent",
	},
	Kishinka = {
		id = "Kishinka",
		displayName = "鬼神化",
		description = "{秒}秒、自分の攻撃と防御が上がり、のけぞらなくなる",
		tanbun = "{秒}秒、攻撃と防御が上がり、のけぞらない",
		kyoka = true,
		target = "Self",
		affects = "Own",
	},
	Daikatsu = {
		id = "Daikatsu",
		displayName = "大喝",
		description = "敵の強化の秘計を打ち消し、周りの敵を{秒}秒動揺させる",
		tanbun = "周りの敵の強化を打ち消し、{秒}秒動揺させる",
		kyoka = false,
		target = "Nearby",
		affects = "Opponent",
	},
}

Hikei.definitions = definitions

-- 画面に出す秘計の名前（今の言語。文字の表の Hikei.<id>.Name）。表に行が無ければ定義の displayName、定義に無い ID は ID（#392）
function Hikei.nameOf(id: string): string
	local definition = definitions[id]
	return Moji.namae(`Hikei.{id}.Name`, if definition then definition.displayName else id)
end

function Hikei.get(id: string): Definition?
	return definitions[id]
end

-- 説明の {割合} に入れる Config.luau の割合（秘計ごと）。爆破罠は爆発する耐久の、耐久の上限に対する割合
local WARIAI: { [string]: () -> number } = {
	Bakuhawana = function()
		return Config.Bakuhawana.Rate
	end,
}

-- 割合 rate（0〜1）の文。1 を2以上の整数で割った割合は「N分の1」（1/3 は 3分の1）、ほかは百分率（0.4 は 40%）
function Hikei.wariaiMojiOf(rate: number): string
	if rate > 0 then
		local n = 1 / rate
		local rounded = math.round(n)
		if rounded >= 2 and math.abs(n - rounded) < 1e-6 then
			return `{rounded}分の1`
		end
	end
	return `{math.round(rate * 100)}%`
end

-- 秘計 id の説明の文 text の {秒} を Config.luau の効果時間に、{割合} を割合の文（WARIAI・wariaiMojiOf）に置き換える
local function fill(id: string, text: string): string
	local duration = Config.Hikei.Duration[id]
	if duration then
		text = string.gsub(text, "{秒}", tostring(duration))
	end
	local wariai = WARIAI[id]
	if wariai then
		local moji = Hikei.wariaiMojiOf(wariai())
		text = string.gsub(text, "{割合}", function()
			return moji
		end)
	end
	return text
end

-- 選択画面に出す効果の説明。{秒} を Config.luau の効果時間に置き換える。定義に無い秘計は空
function Hikei.describe(id: string): string
	local definition = definitions[id]
	if not definition then
		return ""
	end
	return fill(id, definition.description)
end

-- 墨帯のカットインに出す短い説明（定義の tanbun）。{秒} と {割合} を Config.luau の値に置き換える。定義に無い秘計は空。
-- 選択画面の説明（describe）は変えない
function Hikei.tanbunOf(id: string): string
	local definition = definitions[id]
	if not definition then
		return ""
	end
	return fill(id, definition.tanbun)
end

-- 定義にある秘計の ID を設計の表の順に返す。プレイヤーが選べるのは、このうち覚えた秘計（Jukurendo.learned）だけ
function Hikei.selectable(): { string }
	return table.clone(ORDER)
end

-- 持ち込みの検証。受け付けるなら nil、受け付けないなら理由を返す。
-- others は、パーティーの他のメンバーが選んでいる秘計。上限より少ない枚数は受け付ける
function Hikei.checkMochikomi(mochikomi: { string }, others: { string }): RemoteSchema.RejectReason?
	local seen: { [string]: boolean } = {}
	for _, id in mochikomi do
		if not definitions[id] then
			return "UnknownHikei"
		end
		if seen[id] then
			return "HikeiDuplicate"
		end
		seen[id] = true
	end
	for _, id in others do
		if seen[id] then
			return "HikeiTaken"
		end
	end
	if #mochikomi > Hikei.MOCHIKOMI_MAX then
		return "HikeiLimit"
	end
	return nil
end

-- 出撃するメンバーの持ち込みを決める。selections は出撃するメンバーごとに選んだ秘計（入った順）、
-- learned は同じ順のメンバーごとの覚えた秘計（省くと全員が全種類を覚えているとみなす）。
-- 選んだメンバーの持ち込みは選んだまま（上限より少なくても足さない）。
-- 1枚も選んでいないメンバーには、誰も選んでいない秘計を設計の表の順に、選んでいないメンバーへ1枚ずつ順に配る。
-- 配るのはそのメンバーが覚えた秘計だけで、覚えた秘計がもう残っていないメンバーは飛ばす。
-- 上限に達するか、配れる秘計が無くなったら終える。返す一覧は selections と同じ順
function Hikei.assignMochikomi(selections: { { string } }, learned: { { string } }?): { { string } }
	local taken: { [string]: boolean } = {}
	local result: { { string } } = {}
	local empty: { number } = {}
	for index, selection in selections do
		result[index] = table.clone(selection)
		for _, id in selection do
			taken[id] = true
		end
		if #selection == 0 then
			table.insert(empty, index)
		end
	end
	-- index 番目のメンバーに配れる、誰も選んでいない秘計のうち表の順で最初のもの
	local function nextFor(index: number): string?
		local own = if learned then learned[index] or {} else nil
		for _, id in ORDER do
			if not taken[id] and (own == nil or table.find(own, id) ~= nil) then
				return id
			end
		end
		return nil
	end
	for _ = 1, Hikei.MOCHIKOMI_MAX do
		local gave = false
		for _, index in empty do
			local id = nextFor(index)
			if id then
				table.insert(result[index], id)
				taken[id] = true
				gave = true
			end
		end
		if not gave then
			break
		end
	end
	return result
end

-- 今のまま出撃すると秘計が 0 枚になる人の理由（#97 の PM判断 2026-11-04 17:43。出撃は止めず、本人の選択も動かさない）。
-- Nokori は覚えた秘計がほかのメンバーの選択と配りで尽きた、Oboe は覚えた秘計が無い。
-- selections と learned は assignMochikomi と同じ。0 枚になる人の番号だけを返す
function Hikei.fusokuOf(selections: { { string } }, learned: { { string } }): { [number]: Fusoku }
	local result: { [number]: Fusoku } = {}
	for index, mochikomi in Hikei.assignMochikomi(selections, learned) do
		if #mochikomi == 0 then
			result[index] = if #(learned[index] or {}) == 0 then "Oboe" else "Nokori"
		end
	end
	return result
end

-- 0 枚になる理由の、出撃前の秘計の欄に出す文
function Hikei.fusokuTextOf(fusoku: Fusoku): string
	if fusoku == "Oboe" then
		return "覚えた秘計がないので、秘計なしで出撃します"
	end
	return "覚えた秘計がほかのメンバーに渡り、秘計なしで出撃します。選び直すと調整できます"
end

-- 空の使用記録。ステージの開始ごとに作り直す
function Hikei.newUsage(): Usage
	return {}
end

function Hikei.isUsed(usage: Usage, user: string, hikeiId: string): boolean
	local used = usage[user]
	return used ~= nil and used[hikeiId] == true
end

-- slot 番目の枚を使えるか。使えるならその秘計の ID、使えないなら nil と理由を返す。
-- 使用済みにはしない。効果を出せたときだけ markUsed を呼び、失敗した枚は未使用のまま残す
function Hikei.checkUse(usage: Usage, user: string, mochikomi: { string }, slot: number): (string?, UseFailure?)
	local hikeiId = mochikomi[slot]
	if hikeiId == nil then
		return nil, "NoSlot"
	end
	if Hikei.isUsed(usage, user, hikeiId) then
		return nil, "Used"
	end
	return hikeiId, nil
end

export type ActivationCheck = {
	-- 戦闘のフェーズか
	battle: boolean,
	-- 発動者が倒れていないか
	alive: boolean,
}

-- slot 番目の枚を発動できるか。発動できるならその秘計の ID、できないなら nil と理由を返す。
-- 戦闘のフェーズ、発動者が倒れていないか、枚の持ち込み、使用済みの順に確かめる。使用済みにはしない
function Hikei.checkActivation(
	check: ActivationCheck,
	usage: Usage,
	user: string,
	mochikomi: { string },
	slot: number
): (string?, UseFailure?)
	if not check.battle then
		return nil, "NotBattle"
	end
	if not check.alive then
		return nil, "Down"
	end
	return Hikei.checkUse(usage, user, mochikomi, slot)
end

-- 使用済みにする。すでに使用済みなら false
function Hikei.markUsed(usage: Usage, user: string, hikeiId: string): boolean
	if Hikei.isUsed(usage, user, hikeiId) then
		return false
	end
	usage[user] = usage[user] or {}
	usage[user][hikeiId] = true
	return true
end

-- 持ち込みのうち使用済みの秘計を、持ち込みの順に返す
function Hikei.usedOf(usage: Usage, user: string, mochikomi: { string }): { string }
	local result = {}
	for _, hikeiId in mochikomi do
		if Hikei.isUsed(usage, user, hikeiId) then
			table.insert(result, hikeiId)
		end
	end
	return result
end

-- 対象の取り方ごとの、ステージに要る場所の数の読み方（#359）。書いていない取り方（発動者自身・周囲・足元・中にいる拠点）は、
-- 場所が要らない
local BASHO_KAZU: { [TargetKind]: (basho: Basho) -> number } = {
	RakusekiChiten = function(basho: Basho): number
		return basho.rakusekiChiten
	end,
	DaikakeiChiiki = function(basho: Basho): number
		return basho.daikakeiChiiki
	end,
}

-- 場所の数が basho のステージに、秘計 hikeiId を使える場所があるか（#359 の本人の決定 2026-12-05「場所なしの枚は隠す」。
-- 全ステージ共通）。対象の取り方（定義の target）で決め、秘計 ID とステージ ID では分けない。落石は落石地点、大火計は
-- 大火計地域が 1 つ以上あるとき。場所の要らない秘計はいつも true、定義に無い秘計は false。
-- basho は、サーバーが出撃の時に読み込んだ目印の数（HaichiService.hikeiBashoOf）か、配置の表の数（Haichi.hikeiBashoOf）
function Hikei.bashoAru(hikeiId: string, basho: Basho): boolean
	local definition = definitions[hikeiId]
	if not definition then
		return false
	end
	local kazu = BASHO_KAZU[definition.target]
	return kazu == nil or kazu(basho) > 0
end

-- 持ち込み mochikomi のうち、場所の数が basho のステージで使える秘計（bashoAru）を、持ち込みの順のまま詰めて返す（#359）。
-- 返した一覧の番号がそのまま枚の番号になる（checkUse の slot、InputMap.Hikei の割り当て、画面の枚の並び）。
-- 使える秘計が無ければ空（枚の置き場ごと出ない）
function Hikei.tsukaeruOf(mochikomi: { string }, basho: Basho): { string }
	local result = {}
	for _, hikeiId in mochikomi do
		if Hikei.bashoAru(hikeiId, basho) then
			table.insert(result, hikeiId)
		end
	end
	return result
end

-- 秘計 ID の一覧を Attribute に書く文字列にする（カンマでつなぐ）
function Hikei.encodeList(ids: { string }): string
	return table.concat(ids, ",")
end

-- Attribute の文字列を秘計 ID の一覧に戻す。文字列でない値と空の文字列は空の一覧、定義に無い ID は捨てる
function Hikei.decodeList(value: unknown): { string }
	local result = {}
	if type(value) ~= "string" then
		return result
	end
	for id in string.gmatch(value, "[^,]+") do
		if definitions[id] then
			table.insert(result, id)
		end
	end
	return result
end

-- 範囲の目印（大火計地域）までの水平の距離。localX・localZ は目印から見た位置（CFrame:PointToObjectSpace の X と Z）、
-- sizeX・sizeZ は目印の大きさ。範囲の中なら 0
function Hikei.distanceToArea(localX: number, localZ: number, sizeX: number, sizeZ: number): number
	local dx = math.max(math.abs(localX) - sizeX / 2, 0)
	local dz = math.max(math.abs(localZ) - sizeZ / 2, 0)
	return math.sqrt(dx * dx + dz * dz)
end

-- 秘計の対象にする地点（落石地点や大火計地域）の候補から、距離が maxDistance 以内で一番近いものの ID を返す。
-- 距離が同じなら ID の順。maxDistance 以内に無ければ nil
function Hikei.nearest(candidates: { { id: string, distance: number } }, maxDistance: number): string?
	local bestId: string? = nil
	local bestDistance = math.huge
	for _, candidate in candidates do
		if candidate.distance <= maxDistance then
			local closer = candidate.distance < bestDistance
			local tie = candidate.distance == bestDistance and bestId ~= nil and candidate.id < (bestId :: string)
			if closer or tie then
				bestId = candidate.id
				bestDistance = candidate.distance
			end
		end
	end
	return bestId
end

-- 発動者から対象の地点までの距離の上限（Config.luau の Hikei 節の TargetRange）。上限の無い秘計は nil
function Hikei.targetRangeOf(hikeiId: string): number?
	return Config.Hikei.TargetRange[hikeiId]
end

-- 兵糧庫の対象にする拠点。発動者が範囲の中にいる拠点の、今の所属と本陣か、もう兵糧庫か
export type HyorokoTarget = {
	gun: Gun.Gun,
	honjin: boolean,
	-- もう兵糧庫にした拠点か
	active: boolean,
}

-- 兵糧庫を発動できるか。kyoten は発動者が範囲の中にいる拠点（どの拠点の範囲にもいなければ nil）、gun は発動者の軍。
-- 発動できるなら nil、できなければ失敗の理由を返す。対象は自分の軍の通常拠点だけで、本陣と拠点の外は NoTarget、
-- もう兵糧庫の拠点は AlreadyActive
function Hikei.checkHyoroko(kyoten: HyorokoTarget?, gun: Gun.Gun): UseFailure?
	if not kyoten or kyoten.gun ~= gun or kyoten.honjin then
		return "NoTarget"
	end
	if kyoten.active then
		return "AlreadyActive"
	end
	return nil
end

-- 爆破罠の対象にする拠点。発動者が範囲の中にいる拠点の、今の所属と耐久、もう爆破罠を仕掛けたか
export type BakuhawanaTarget = {
	gun: Gun.Gun,
	taikyu: number,
	-- 爆発する耐久（耐久の上限 × Config.luau の Bakuhawana 節の Rate）
	threshold: number,
	-- もう爆破罠を仕掛けた拠点か
	active: boolean,
}

-- 爆破罠を発動できるか。kyoten は発動者が範囲の中にいる拠点（どの拠点の範囲にもいなければ nil）、gun は発動者の軍。
-- 発動できるなら nil、できなければ失敗の理由を返す。対象は自分の軍の拠点（本陣も含む）だけで、拠点の外と相手の拠点は
-- NoTarget、もう爆破罠を仕掛けた拠点は AlreadyActive、耐久が爆発する割合をもう下回った拠点は LowTaikyu
function Hikei.checkBakuhawana(kyoten: BakuhawanaTarget?, gun: Gun.Gun): UseFailure?
	if not kyoten or kyoten.gun ~= gun then
		return "NoTarget"
	end
	if kyoten.active then
		return "AlreadyActive"
	end
	if kyoten.taikyu < kyoten.threshold then
		return "LowTaikyu"
	end
	return nil
end

-- 効果時間（秒）。期限の無い秘計は math.huge
function Hikei.durationOf(hikeiId: string): number
	return Config.Hikei.Duration[hikeiId] or math.huge
end

-- 空の効果の一覧。ステージの開始ごとに作り直す
function Hikei.newEffects(): { Effect }
	return {}
end

export type EffectRequest = {
	hikei: string,
	user: string,
	gun: Gun.Gun,
	target: string,
	-- 対象の軍。落石地点のようにどちらにも属さない対象は nil
	targetGun: Gun.Gun?,
	now: number,
	-- 効果時間（秒）。省くと Config.luau の効果時間（durationOf）
	duration: number?,
}

-- 効果を足して返す。受ける側が秘計の定義と合わない対象（相手の軍への強化や、
-- 発動者の軍への妨害）には足さずに nil を返す
function Hikei.addEffect(effects: { Effect }, request: EffectRequest): Effect?
	local definition = definitions[request.hikei]
	if not definition then
		return nil
	end
	if request.targetGun ~= nil then
		local own = request.targetGun == request.gun
		if (definition.affects == "Own") ~= own then
			return nil
		end
	end
	local effect: Effect = {
		hikei = request.hikei,
		user = request.user,
		gun = request.gun,
		target = request.target,
		startedAt = request.now,
		expiresAt = request.now + (request.duration or Hikei.durationOf(request.hikei)),
	}
	table.insert(effects, effect)
	return effect
end

local function isLive(effect: Effect, now: number): boolean
	return now < effect.expiresAt
end

-- 対象にかかっている、期限内の効果
function Hikei.activeOn(effects: { Effect }, target: string, now: number): { Effect }
	local result = {}
	for _, effect in effects do
		if effect.target == target and isLive(effect, now) then
			table.insert(result, effect)
		end
	end
	return result
end

-- 対象に hikeiId の効果が期限内でかかっているか
function Hikei.isActive(effects: { Effect }, target: string, hikeiId: string, now: number): boolean
	for _, effect in effects do
		if effect.target == target and effect.hikei == hikeiId and isLive(effect, now) then
			return true
		end
	end
	return false
end

-- predicate に合う効果を一覧から外し、外した効果を足した順に返す
local function takeWhere(effects: { Effect }, predicate: (Effect) -> boolean): { Effect }
	local taken = {}
	local kept = {}
	for _, effect in effects do
		table.insert(if predicate(effect) then taken else kept, effect)
	end
	table.clear(effects)
	table.move(kept, 1, #kept, 1, effects)
	return taken
end

-- 期限切れの効果を一覧から外して返す。終了の処理は返した効果ごとに1回ずつ呼ぶ
function Hikei.takeExpired(effects: { Effect }, now: number): { Effect }
	return takeWhere(effects, function(effect)
		return not isLive(effect, now)
	end)
end

-- gun の相手の軍がかけた強化の秘計の効果を打ち消し、外した効果を返す（大喝）。
-- targets を渡すと、その対象にかかっている効果だけを打ち消す
function Hikei.dispelKyoka(effects: { Effect }, gun: Gun.Gun, now: number, targets: { string }?): { Effect }
	local only: { [string]: boolean }? = nil
	if targets then
		local set = {}
		for _, target in targets do
			set[target] = true
		end
		only = set
	end
	return takeWhere(effects, function(effect)
		local definition = definitions[effect.hikei]
		return definition ~= nil
			and definition.kyoka
			and effect.gun ~= gun
			and isLive(effect, now)
			and (only == nil or only[effect.target] == true)
	end)
end

-- 秘計 hikeiId を軍 gun が使った時の、発動から効果までの予兆の秒（#269）。敵軍だけ Config.luau の Hikei 節の TekiYochoByo を
-- 引く。味方軍と、表に無い秘計は 0（発動と同時に効く）
function Hikei.yochoByoOf(hikeiId: string, gun: Gun.Gun): number
	if gun ~= "Tekigun" then
		return 0
	end
	return Config.Hikei.TekiYochoByo[hikeiId] or 0
end

return Hikei
