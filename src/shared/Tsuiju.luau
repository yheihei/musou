--!strict
-- 助けた後にパーティのリーダーへ付いてくる人物（#159 の PM判断 2026-11-20。Dankai.luau の tsuiju）の決まり。
-- Roblox に依存しない部分だけを置く。体を出して動かすのは TsuijuService、数値は Config.luau の Tsuiju 節。
--
-- - 付いてくる前は、拠点の中心の近くに、同じ拠点の人物どうしが重ならないよう横へ並んで立つ（tachiOf）
-- - 段が済むか、拠点が味方軍に制圧されたら付いてくる（danDeTsuku・seiatsuDeTsuku）
-- - 追う相手はパーティのリーダー。リーダーがいない・倒れている間は、生きている出撃メンバーの先頭。誰もいなければ待つ（aiteOf）
-- - 相手の後ろの、人物ごとに決まった位置へ歩く（sakiOf）。相手がその場で向きを変えただけでは位置を取り直さない
--   （torinaosuka。取り直すと、相手が回るたびに周りを回ってしまう）
-- - 相手から離れすぎたとき、高さが違いすぎるとき、決まった位置から遠いまま追いつけないときは、相手の近くへ直接移す（utsusuka）
-- - 付いてくる前も後も、近くの敵軍の下忍の個体を間隔ごとに攻撃する（kogekiDekiruka・kogekiAiteOf・todokuka。#159 の PM判断
--   2026-11-20 の「立っているだけにしない」の最初の形。上忍・首領は狙わない）
-- - 体力を持ち、敵軍の攻撃で減る（ukeru・shoDamageOf。#159 の PM判断 2026-11-21）。誰か 1 人が 0 になったらチームの敗北。
--   回復はしない。上限の HinshiRate 以下になったら瀕死の合図を 1 回出す（hinshiKa）

local Config = require("./Config")
local Dankai = require("./Dankai")

local Tsuiju = {}

-- 体を置くフォルダ（workspace の下）の名前と、瀕死の合図の Attribute（フォルダに書く。連番と人物を hinshiTextOf の形で）
Tsuiju.FOLDER = "Tsuiju"
Tsuiju.HINSHI_ATTRIBUTE = "HinshiShirase"

-- 人物の並び。ban は並びの番号（1 から。相手の後ろの位置を決める）、tachiBan と tachiKazu は、付いてくる前の拠点での
-- 順番と人数（1 から）
export type Hito = {
	id: string,
	teigi: Dankai.Tsuiju,
	ban: number,
	tachiBan: number,
	tachiKazu: number,
}

-- 追う相手の候補（出撃メンバーの順）
export type Kouho = {
	leader: boolean,
	ikiteiru: boolean,
}

-- 段の表の tsuiju から、人物の並びを作る。並びの番号は書いた順、拠点での順番は同じ拠点の中で書いた順
function Tsuiju.narabu(list: { Dankai.Tsuiju }?): { Hito }
	local kazu: { [string]: number } = {}
	local result: { Hito } = {}
	for ban, teigi in list or {} do
		local tachiBan = (kazu[teigi.kyoten] or 0) + 1
		kazu[teigi.kyoten] = tachiBan
		table.insert(result, { id = teigi.id, teigi = teigi, ban = ban, tachiBan = tachiBan, tachiKazu = 0 })
	end
	for _, hito in result do
		hito.tachiKazu = kazu[hito.teigi.kyoten]
	end
	return result
end

-- 付いてくる前に立つ位置。拠点の中心 (cx, cz) から、同じ拠点の tachiKazu 人が中心をはさんで x の向きに TachiKankaku ずつ並ぶ
function Tsuiju.tachiOf(cx: number, cz: number, tachiBan: number, tachiKazu: number): (number, number)
	return cx + (tachiBan - (tachiKazu + 1) / 2) * Config.Tsuiju.TachiKankaku, cz
end

-- 段 danId が済んだら付いてくる人物か
function Tsuiju.danDeTsuku(teigi: Dankai.Tsuiju, danId: string): boolean
	return teigi.dan ~= nil and teigi.dan == danId
end

-- 拠点 kyotenId が軍 gun に制圧されたら付いてくる人物か（味方軍の制圧だけ）
function Tsuiju.seiatsuDeTsuku(teigi: Dankai.Tsuiju, kyotenId: string, gun: string): boolean
	return gun == "Mikatagun" and teigi.seiatsu ~= nil and teigi.seiatsu == kyotenId
end

-- 追う相手の、候補の中の番号。生きているリーダー、いなければ生きている先頭の候補。誰も生きていなければ nil（その場で待つ）
function Tsuiju.aiteOf(kouho: { Kouho }): number?
	local sento: number? = nil
	for index, hito in kouho do
		if hito.ikiteiru then
			if hito.leader then
				return index
			end
			sento = sento or index
		end
	end
	return sento
end

-- 並びの番号 ban の位置の、相手の後ろへの距離と右への距離（左は負）。Narabi の数より後の番号は、1 巡ごとに Retsu だけ
-- 後ろへ下げて同じ並びをくり返す
function Tsuiju.narabiOf(ban: number): (number, number)
	local narabi = Config.Tsuiju.Narabi
	local kazu = #narabi
	local index = (math.max(ban, 1) - 1) % kazu + 1
	local shu = (math.max(ban, 1) - 1) // kazu
	local ichi = narabi[index]
	return ichi.Ushiro + shu * Config.Tsuiju.Retsu, ichi.Yoko
end

-- 人物 characterId に付ける部隊の ID（Stages.luau の goeiButai。#159）
function Tsuiju.butaiIdOf(characterId: string): string
	return `Goei{characterId}`
end

-- 名札の文。部隊を持つ人物は表示名の後ろに残りの兵数を書く（「仮令 兵20」。部隊が全滅したら「兵0」）。heisu が nil なら表示名だけ
function Tsuiju.nameTagOf(displayName: string, heisu: number?): string
	if heisu == nil then
		return displayName
	end
	return `{displayName} 兵{math.max(math.floor(heisu), 0)}`
end

-- 部隊の位置 (x, z) から hani 以内に、出撃メンバーの位置 members のどれかがあるか（部隊を交戦させる条件。境目は入る）
function Tsuiju.chikaiKa(x: number, z: number, members: { { x: number, z: number } }, hani: number): boolean
	for _, member in members do
		local dx, dz = member.x - x, member.z - z
		if dx * dx + dz * dz <= hani * hani then
			return true
		end
	end
	return false
end

-- z0 と z1 の間に、閉じた門の壁の線（東西に区画を端から端まで仕切る。kabe は線の z の並び）があるか。線の上は隔てない
function Tsuiju.hedateKa(z0: number, z1: number, kabe: { number }): boolean
	for _, line in kabe do
		if (z0 - line) * (z1 - line) < 0 then
			return true
		end
	end
	return false
end

-- 相手の位置 (ax, az) と向き (lx, lz)（水平の成分。長さは問わない）から、並びの番号 ban の人物が向かう位置。
-- 向きが取れない（長さ 0）ときは -z を向いているとみなす
function Tsuiju.sakiOf(ax: number, az: number, lx: number, lz: number, ban: number): (number, number)
	local length = math.sqrt(lx * lx + lz * lz)
	if length < 1e-6 then
		lx, lz = 0, -1
	else
		lx, lz = lx / length, lz / length
	end
	local ushiro, yoko = Tsuiju.narabiOf(ban)
	-- 右は、向き (0, -1) のとき (1, 0)
	local rx, rz = -lz, lx
	return ax - lx * ushiro + rx * yoko, az - lz * ushiro + rz * yoko
end

-- 向かう位置を取り直すか。(dx, dz) は、前に位置を決めたときからの相手の水平の動き
function Tsuiju.torinaosuka(dx: number, dz: number): boolean
	return math.sqrt(dx * dx + dz * dz) > Config.Tsuiju.Torinaoshi
end

-- 歩くか。(dx, dz) は向かう位置までの水平の差。Tochaku より近ければ着いたとみなして歩かない
function Tsuiju.arukuka(dx: number, dz: number): boolean
	return math.sqrt(dx * dx + dz * dz) > Config.Tsuiju.Tochaku
end

-- 向かう位置から遅れているか。kyori は向かう位置までの水平の距離
function Tsuiju.okureteiru(kyori: number): boolean
	return kyori > Config.Tsuiju.OkureKyori
end

-- 相手の近くへ直接移すか。kyori は相手までの水平の距離、takasa は相手との高さの差（符号は問わない）、
-- okureByo は向かう位置から遅れたまま（okureteiru）続いた秒数
function Tsuiju.utsusuka(kyori: number, takasa: number, okureByo: number): boolean
	local params = Config.Tsuiju
	return kyori > params.UtsusuKyori or math.abs(takasa) > params.UtsusuTakasa or okureByo >= params.OkureByo
end

-- 攻撃の的（敵軍の下忍の個体）。位置と体の半径
export type Mato = { x: number, z: number, radius: number }

-- 体の半径 radius の相手までの、体の縁からの水平の距離（重なっていれば 0）。(dx, dz) は相手までの水平の差
local function fuchiKyori(dx: number, dz: number, radius: number): number
	return math.max(math.sqrt(dx * dx + dz * dz) - radius, 0)
end

-- 攻撃を始められるか。saigo は前に攻撃を始めた時刻（まだなら nil）。攻撃しない設定（Kogeki の Suru）なら false
function Tsuiju.kogekiDekiruka(saigo: number?, now: number): boolean
	local params = Config.Tsuiju.Kogeki
	return params.Suru and (saigo == nil or now - saigo >= params.Kankaku)
end

-- (hx, hz) に立つ人物が狙う相手の、mato の中の番号。体の縁までの水平の距離が Hani 以内で一番近い相手（同じ距離は先の番号）。
-- 範囲に誰もいなければ nil
function Tsuiju.kogekiAiteOf(hx: number, hz: number, mato: { Mato }): number?
	local best: number? = nil
	local bestKyori = Config.Tsuiju.Kogeki.Hani
	for ban, item in mato do
		local kyori = fuchiKyori(item.x - hx, item.z - hz, item.radius)
		if kyori <= bestKyori and (best == nil or kyori < bestKyori) then
			best = ban
			bestKyori = kyori
		end
	end
	return best
end

-- 斬る瞬間に当たるか。(dx, dz) は相手までの水平の差、radius は相手の体の半径
function Tsuiju.todokuka(dx: number, dz: number, radius: number): boolean
	return fuchiKyori(dx, dz, radius) <= Config.Tsuiju.Kogeki.Todoku
end

-- 体力 health の人物が ryo のダメージを受けた後の体力と、実際に減った量。0 より下へは減らさず、もう 0 の人物と、
-- 0 以下・数でない ryo では減らない（減った量 0）。回復（負の ryo）もしない
function Tsuiju.ukeru(health: number, ryo: number): (number, number)
	if health <= 0 or ryo ~= ryo or ryo <= 0 then
		return math.max(health, 0), 0
	end
	local nokori = math.max(health - ryo, 0)
	return nokori, health - nokori
end

-- 敵軍の上忍・首領の型の当たり（与ダメージ amount）で減る量。Tairyoku の ShoBairitsu を掛けて四捨五入し、当たれば 1 は減らす
function Tsuiju.shoDamageOf(amount: number): number
	if amount ~= amount or amount <= 0 then
		return 0
	end
	return math.max(math.round(amount * Config.Tsuiju.Tairyoku.ShoBairitsu), 1)
end

-- 瀕死の合図の Attribute の文字列（出した回数の連番 kaisu と、人物のキャラクター ID）と、そこから人物を読む関数。
-- 連番は、同じ人物でも出撃ごとに値が変わるように付ける（クライアントは値の変化を見る）。読めなければ nil
function Tsuiju.hinshiTextOf(kaisu: number, characterId: string): string
	return `{kaisu}:{characterId}`
end

function Tsuiju.hinshiIdOf(text: unknown): string?
	if type(text) ~= "string" then
		return nil
	end
	local id = string.match(text, "^%d+:(.+)$")
	return id
end

-- 瀕死か（倒れてはいないが、体力が上限の HinshiRate 以下）
function Tsuiju.hinshiKa(health: number): boolean
	local params = Config.Tsuiju.Tairyoku
	return health > 0 and health <= params.Max * params.HinshiRate
end

return Tsuiju
