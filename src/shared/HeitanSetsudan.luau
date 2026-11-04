--!strict
-- 兵站切断（#101 の PM判断 2026-11-04 20:49。本人の「兵站が切れた場所で戦っているとHP以外の能力値が0.8倍」
-- 「下がってる感があるエフェクト」「敵も同じ」）。地点がその軍の兵站の切れた場所かの判定と、能力値の補正を決める。
-- 倍率は Config.luau の HeitanSetsudan 節、半径は支配エリアと同じ ShihaiArea 節の Radius にある。Roblox の API は使わない。
-- 孤立した拠点の一覧は ShihaiAreaService が持ち、プレイヤーと下忍の個体へは HeitanSetsudanService、上忍と首領へは JoninService が反映する。
--
-- 切断の区域（可逆の初回案。本人の意図と違えば区域だけ改める。docs/design.md の「拠点・兵站線・支配エリア」）
-- - 地点から半径以内の、どちらかの軍の拠点のうち、中心が一番近い拠点（同じ距離なら一覧の先）を見る。重なりはこの最寄りの拠点で決める。
--   その拠点が自軍の拠点で孤立していれば、地点は自軍の切断の区域。一番近い拠点が兵站線につながった拠点か相手の拠点なら切断でない
-- - どの拠点の半径にも入らない地点（無所属の道）は切断でない。支配エリアの外というだけでは切断でない
--   （ShihaiArea.sourcesOf は孤立した拠点を除くので、ShihaiArea.kyotenAt の nil を切断と読まない）
-- - 兵糧庫は孤立しないので免除、本陣は起点（どちらも koritsu が false）
-- - 敵味方それぞれ自軍の拠点で決める。相手の軍の断線で自軍は弱らない
--
-- 効果
-- - プレイヤー・上忍・首領は、攻撃・防御・歩く速さ・攻撃の速さに各 0.8 を1度だけ掛ける（Stats の補正 modifiersOf）。補正は基本値から
--   毎回求め直すので、再入場・復旧・再出現・拠点の重なりで累積しない。体力の最大と今の体力は変えない。孤立で支配エリアの 1.2 が
--   消えるのは今までどおりで、その後の基準に 0.8 を掛ける。切断の区域の中では、遠い方の拠点の支配エリアに入っていても 1.2 を足さない
--   （ShihaiAreaService。最寄りの拠点で決める）
-- - 防御 0.8 は防御の値の低下で、被ダメージ 0.8 ではない。攻撃の速さ 0.8 は速さの倍率で、秒数は攻撃の速さで割る既存の経路でだけ伸びる。
--   クールダウン・予兆の待ち・無敵の時間・ガードの受付・吹き飛びの距離・ジャンプ・秘計の回数・兵数・士気には掛けない
-- - 部隊の下忍は部隊の位置で決め（同じ部隊の個体は同じ状態）、下の4つへ1度ずつ反映する。下忍の個体は防御を持たないので防御には掛けない
--   (1) 個体の1撃（kogekiOf。プレイヤーへの Genin 節の Damage と、個体戦の Kotaisen.damage）
--   (2) 個体の攻撃の間隔（hayasaOf で割る。Genin 節の AttackCooldown と Zensen 節の AttackInterval・AttackRandom。斬る瞬間までの KiruMa は
--       モーションに合わせてあるので変えない）
--   (3) 歩く速さ（idoOf。個体の WalkSpeed と部隊の進む速さ）
--   (4) 交戦の計算の押す力（pushOf = 1撃の倍率 × 攻撃の間隔の倍率）。押す力は1秒あたりの損害の元で、個体の1撃 × 攻撃の頻度に当たるので、
--       個体戦と同じ割合にする（遠近の切り替えで強さが変わらない）。1人の兵は個体戦の担当か計算の担当のどちらかなので二重に掛からない

local Config = require("./Config")
local Gun = require("./Gun")
local Stats = require("./Stats")

export type Params = Config.HeitanSetsudanSection

export type Kyoten = {
	id: string,
	-- 所属の軍。どちらにも属さない拠点は nil（どの地点の最寄りにもならない）
	gun: Gun.Gun?,
	-- 中心の水平の位置
	x: number,
	z: number,
	-- 自分の軍の兵站線から孤立しているか（兵糧庫と本陣は false）
	koritsu: boolean,
}

local HeitanSetsudan = {}

-- 切断の状態を表示する体に付けるタグ（CollectionService）。読み込みから外れて戻っても付いたままなので、StreamingEnabled でも読める。
-- 下忍は部隊ごとに1体だけに付ける（兵の群れ全員に粒を付けない）
HeitanSetsudan.TAG = "HeitanSetsudan"

-- 切断の間に出す短い文（自分は画面の下の真ん中、ほかの体は足元。HeitanSetsudanController）
HeitanSetsudan.HYOJI_TEXT = "兵站切断・能力低下"

-- 軍 gun の者が地点 (x, z) にいるとき、切断の区域を作っている拠点（上の決まり）。切断でなければ nil
function HeitanSetsudan.kyotenAt(kyotenList: { Kyoten }, gun: Gun.Gun, x: number, z: number, radius: number?): Kyoten?
	local limit = radius or Config.ShihaiArea.Radius
	local nearest: Kyoten? = nil
	local nearestDistance = math.huge
	for _, kyoten in kyotenList do
		if kyoten.gun ~= nil then
			local dx, dz = kyoten.x - x, kyoten.z - z
			local distance = math.sqrt(dx * dx + dz * dz)
			if distance <= limit and distance < nearestDistance then
				nearest = kyoten
				nearestDistance = distance
			end
		end
	end
	return if nearest and nearest.gun == gun and nearest.koritsu then nearest else nil
end

-- プレイヤー・上忍・首領の能力値の補正。切断の区域の中なら体力以外の4つを下げる補正、外なら空
function HeitanSetsudan.modifiersOf(setsudan: boolean, params: Params?): { Stats.Modifier }
	if not setsudan then
		return {}
	end
	local p = params or Config.HeitanSetsudan
	return {
		{ stat = "Attack", multiply = p.Attack },
		{ stat = "Defense", multiply = p.Defense },
		{ stat = "WalkSpeed", multiply = p.WalkSpeed },
		{ stat = "AttackSpeed", multiply = p.AttackSpeed },
	}
end

-- 下忍の個体の1撃に掛ける倍率
function HeitanSetsudan.kogekiOf(setsudan: boolean, params: Params?): number
	local p = params or Config.HeitanSetsudan
	return if setsudan then p.Attack else 1
end

-- 下忍の個体の攻撃の間隔を割る倍率（攻撃の速さ）
function HeitanSetsudan.hayasaOf(setsudan: boolean, params: Params?): number
	local p = params or Config.HeitanSetsudan
	return if setsudan then p.AttackSpeed else 1
end

-- 下忍の個体の歩く速さと、部隊の進む速さに掛ける倍率
function HeitanSetsudan.idoOf(setsudan: boolean, params: Params?): number
	local p = params or Config.HeitanSetsudan
	return if setsudan then p.WalkSpeed else 1
end

-- 交戦の計算の押す力に掛ける倍率（個体の1撃 × 攻撃の頻度）
function HeitanSetsudan.pushOf(setsudan: boolean, params: Params?): number
	local p = params or Config.HeitanSetsudan
	return if setsudan then p.Attack * p.AttackSpeed else 1
end

return HeitanSetsudan
