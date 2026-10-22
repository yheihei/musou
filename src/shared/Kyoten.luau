--!strict
-- 拠点の耐久と制圧の計算。拠点は耐久を持ち、範囲の中でその拠点の軍の下忍が倒れると減る。
-- 耐久が 0 になると相手の軍に制圧され、耐久は制圧直後の値になる。本陣も同じ仕組みで扱う。
-- 耐久の上限・制圧直後の割合・下忍1人ぶんの減り方は Config.luau の Kyoten 節にある。Roblox の API は使わない。
--
-- - 耐久は 0 から上限までの数で持つ。時間とともに減らすときのために端数も持つ
-- - 耐久の上限は今の所属の軍で決まる。出撃したステージと今の軍の上限が Kyoten 節の StageTaikyu（試験の上書き。今は無い）に
--   あればその値、無ければ Taikyu の今の軍の上限（全部のステージで同じ。#134 の PM判断 2026-10-22 15:36。味方軍の通常拠点
--   だけ 60 で、敵軍の通常拠点 80・両軍の本陣 120 は同じ。#134 の PM判断 2026-10-22 18:41 ごろ）
-- - 制圧したら所属を相手の軍に変え、耐久を制圧した軍の上限 × 制圧直後の割合（SeiatsuRate。今は 1 で上限いっぱい）にする。
--   減らしきって余った分は持ち越さない
-- - 画面と窓口に出す耐久は端数を切り上げる
-- - 守備（範囲の中にいるその拠点の軍の部隊）は、兵数が 0 になってから HojuMachi 秒待って、1回に HojuHeisu まで補充する
--   （#134 の PM判断 2026-10-21 15:52。守備が残る間は足さない。両軍・本陣も同じ）
-- - 守備のいない拠点は、攻める軍が範囲の中にいる間、時間に比例して耐久が減る
-- - 守る者のいない拠点（攻める軍が範囲の中にいて、データの守備の兵数が 0 で、範囲の中に守る上忍・首領がいなくて、
--   兵站の切断か予備兵の枯渇で補充できない拠点）は、残りの耐久を守備のいない減りで待たず、次の更新で制圧する
--   （#134 の PM判断 2026-10-21 21:17。両軍・本陣も同じ。追加の占領の待ちは持たない）
-- - 下忍の個体が倒れたら、倒れた位置が範囲の中の拠点の耐久を減らす。個体の出ていない兵数の減少（遠い交戦・秘計）は、
--   個体が無いので部隊の位置で数える（#134。docs/design.md の「範囲内で倒れたとき」）

local Config = require("./Config")
local Gun = require("./Gun")

export type Params = Config.KyotenSection

-- ワールドの水平の位置（x と z）
export type Point = { x: number, z: number }

-- 兵数の減少を拠点の耐久に数えた位置の種類（#134）。Kotai は個体が倒れた位置、Butai は部隊の位置
export type GenshoIchi = "Kotai" | "Butai"

export type Kyoten = {
	id: string,
	-- 本陣か。本陣でなければ通常拠点
	honjin: boolean,
	-- 今の所属の軍
	gun: Gun.Gun,
	-- 今の耐久
	taikyu: number,
	-- 出撃したステージの ID。耐久の上限を Kyoten 節の StageTaikyu（試験の上書き）で引く（#134）。無ければ Taikyu
	stageId: string?,
}

local Kyoten = {}

-- 拠点の今の耐久の上限。今の所属の軍で決まる（#134）。出撃したステージ（stageId）と今の軍の上限が Kyoten 節の
-- StageTaikyu（試験の上書き。今は無い）にあればその値、無ければ Taikyu の今の軍の上限（全部のステージで同じ。味方軍の
-- 通常拠点だけ 60。#134 の PM判断 2026-10-22 15:36・18:41 ごろ）
function Kyoten.maxTaikyu(kyoten: Kyoten, params: Params?): number
	local p = params or Config.Kyoten
	local stageId = kyoten.stageId
	local stage = if stageId then p.StageTaikyu[stageId] else nil
	local jogen = (if stage then stage[kyoten.gun] else nil) or p.Taikyu[kyoten.gun]
	return if kyoten.honjin then jogen.Honjin else jogen.Kyoten
end

-- 制圧した直後の耐久。今の所属（制圧した軍）の上限に SeiatsuRate を掛ける（今は 1 で上限いっぱい。#134 の PM判断
-- 2026-10-22 15:36。前は 0.5）
function Kyoten.seiatsuTaikyu(kyoten: Kyoten, params: Params?): number
	local p = params or Config.Kyoten
	return Kyoten.maxTaikyu(kyoten, p) * p.SeiatsuRate
end

-- 開始時の拠点。耐久は開始時の軍の上限から始まる。stageId は出撃したステージの ID（耐久の上限を引く。省くと Taikyu）
function Kyoten.new(id: string, honjin: boolean, gun: Gun.Gun, params: Params?, stageId: string?): Kyoten
	local kyoten: Kyoten = { id = id, honjin = honjin, gun = gun, taikyu = 0, stageId = stageId }
	kyoten.taikyu = Kyoten.maxTaikyu(kyoten, params)
	return kyoten
end

-- 所属を gun に変え、耐久を制圧直後の値（gun の軍の上限 × SeiatsuRate）にする。kyoten を書き換える
function Kyoten.seiatsu(kyoten: Kyoten, gun: Gun.Gun, params: Params?)
	kyoten.gun = gun
	kyoten.taikyu = Kyoten.seiatsuTaikyu(kyoten, params)
end

-- 耐久を amount 減らす。0 になったら相手の軍に制圧させ、true を返す。kyoten を書き換える。
-- amount が 0 以下なら何もしない
function Kyoten.damage(kyoten: Kyoten, amount: number, params: Params?): boolean
	if amount <= 0 then
		return false
	end
	kyoten.taikyu = math.max(kyoten.taikyu - amount, 0)
	if kyoten.taikyu > 0 then
		return false
	end
	Kyoten.seiatsu(kyoten, Gun.opponentOf(kyoten.gun), params)
	return true
end

-- 耐久を value にする（0 から今の所属の上限までに収める）。0 にしたら相手の軍に制圧させ、true を返す。kyoten を書き換える
function Kyoten.setTaikyu(kyoten: Kyoten, value: number, params: Params?): boolean
	local clamped = math.clamp(value, 0, Kyoten.maxTaikyu(kyoten, params))
	if clamped > 0 then
		kyoten.taikyu = clamped
		return false
	end
	Kyoten.seiatsu(kyoten, Gun.opponentOf(kyoten.gun), params)
	return true
end

-- 範囲の中でその拠点の軍の下忍が count 人倒れたときに減る耐久
function Kyoten.gekihaDamage(count: number, params: Params?): number
	local p = params or Config.Kyoten
	return math.max(count, 0) * p.GeninGekiha
end

-- 兵数の減少を拠点の耐久に数える位置と、その種類（#134）。個体が倒れた位置 shibo があり、倒れた位置で数える（shiboIchi）なら
-- 倒れた位置。無ければ部隊の位置 butai（個体の出ていない遠い交戦と、秘計で減らした個体の出ていない分）。
-- shiboIchi が false なら、倒れた位置があっても部隊の位置で数える（#134 の前と同じ。比べる用）
function Kyoten.genshoIchi(butai: Point, shibo: Point?, shiboIchi: boolean): (Point, GenshoIchi)
	if shibo and shiboIchi then
		return shibo, "Kotai"
	end
	return butai, "Butai"
end

-- gun の軍の下忍が point で倒れたときに耐久を減らす拠点。list の順に見て、gun の軍の拠点で、範囲が point を含む
-- 最初のもの（無ければ nil）。拠点の軍は gunOf、範囲の中かは inside（拠点・x・z）で引く
function Kyoten.genshoSaki<T>(
	list: { T },
	gun: Gun.Gun,
	point: Point,
	gunOf: (T) -> Gun.Gun,
	inside: (T, number, number) -> boolean
): T?
	for _, item in list do
		if gunOf(item) == gun and inside(item, point.x, point.z) then
			return item
		end
	end
	return nil
end

-- 守備の兵数の上限
function Kyoten.shubiMax(honjin: boolean, params: Params?): number
	local p = params or Config.Kyoten
	return if honjin then p.Shubi.Honjin else p.Shubi.Kyoten
end

-- 1回の補充で守備に足す兵数。今の守備の兵数 shubiHeisu が上限に届いていれば 0。上限は超えない。
-- heisu は1回に足す兵数の上限（省くと HojuHeisu。攻めている拠点の補充の比べる設定が渡す。#134）
function Kyoten.hojuHeisu(shubiHeisu: number, honjin: boolean, params: Params?, heisu: number?): number
	local p = params or Config.Kyoten
	local room = Kyoten.shubiMax(honjin, p) - math.max(shubiHeisu, 0)
	return math.clamp(math.floor(room), 0, math.max(math.floor(heisu or p.HojuHeisu), 0))
end

-- 守備の補充の待ちを dt 秒進める（#134 の PM判断 2026-10-21 15:52）。machi は守備の兵数が 0 になってからの秒（守備がいる間は 0）、
-- shubiHeisu は今の守備の兵数（データ）。守備がいれば数え直し（0）、0 の間は dt を足して、HojuMachi 秒たったら補充する。
-- 補充するかと、次の machi を返す（補充する時は 0 から数え直すので、足せなかった時も HojuMachi ごとに求め直す）
function Kyoten.stepHoju(machi: number, dt: number, shubiHeisu: number, params: Params?): (boolean, number)
	local p = params or Config.Kyoten
	if shubiHeisu > 0 then
		return false, 0
	end
	local nextMachi = math.max(machi, 0) + math.max(dt, 0)
	if nextMachi >= p.HojuMachi then
		return true, 0
	end
	return false, nextMachi
end

-- 守備のいない拠点で dt 秒のあいだに減る耐久。守備の兵数 shubiHeisu が 1 以上か、
-- 範囲の中に攻める軍（相手の軍の部隊とプレイヤー）が kogeki 人もいなければ 0
function Kyoten.mushubiDamage(shubiHeisu: number, kogeki: number, dt: number, params: Params?): number
	local p = params or Config.Kyoten
	if shubiHeisu > 0 or kogeki <= 0 then
		return 0
	end
	return p.MushubiGensho * math.max(dt, 0)
end

-- 守備を補充できない理由（#134 の PM判断 2026-10-21 21:17）。Koritsu は兵站線が切れて孤立している、
-- Yobihei は補充に使う軍団の帳簿の予備兵が尽きている（拠点を取った側で守備の軍団が無いときも尽きているとみなす）
export type HojuFuno = "Koritsu" | "Yobihei"

-- 守る者のいない拠点かを決める様子（#134 の PM判断 2026-10-21 21:17）
export type MujinJokyo = {
	-- 範囲の中にいる攻める軍の数（相手の軍の部隊と、敵軍の拠点では倒れていない出撃メンバー）
	kogeki: number,
	-- データの守備の兵数（下忍の個体が画面に出ているかによらない）
	shubiHeisu: number,
	-- 範囲の中にいる、拠点を守る倒れていない者の数（拠点の軍の上忍・首領。味方軍の拠点では出撃メンバーも）
	mamori: number,
	-- 守備を補充できない理由。補充できるなら nil
	hojuFuno: HojuFuno?,
}

-- 守備を補充できない理由。孤立していれば Koritsu、補充に使う予備兵 yobihei が 0 以下なら Yobihei、どちらでもなければ nil。
-- yobihei の nil は軍団の帳簿の外（無償の補充）で、予備兵では尽きない
function Kyoten.hojuFunoOf(koritsu: boolean, yobihei: number?): HojuFuno?
	if koritsu then
		return "Koritsu"
	end
	if yobihei ~= nil and yobihei <= 0 then
		return "Yobihei"
	end
	return nil
end

-- 守る者のいない拠点か。攻める軍が範囲の中にいて、データの守備の兵数が 0 で、範囲の中に守る者がいなくて、
-- 守備を補充できない拠点（全部を満たすときだけ）。画面に兵が見えないだけ（データの兵が残る）、補充できる（HojuMachi の待ち）、
-- 上忍・首領が残る、攻める軍がいない拠点は false で、今までどおりの戦いと守備のいない減りで進める
function Kyoten.isMujin(jokyo: MujinJokyo): boolean
	return jokyo.kogeki > 0 and jokyo.shubiHeisu <= 0 and jokyo.mamori <= 0 and jokyo.hojuFuno ~= nil
end

-- 守る者のいない拠点で、この更新に減らす耐久。守る者のいない拠点なら残りの耐久の全部（次の更新で制圧する。
-- 残りの耐久を守備のいない減りの秒で待たない）、ほかは 0
function Kyoten.mujinDamage(kyoten: Kyoten, jokyo: MujinJokyo): number
	if kyoten.taikyu <= 0 or not Kyoten.isMujin(jokyo) then
		return 0
	end
	return kyoten.taikyu
end

-- 画面と窓口に出す耐久。端数は切り上げる（残りがわずかでも 0 とは出さない）
function Kyoten.displayTaikyu(taikyu: number): number
	if taikyu <= 0 then
		return 0
	end
	return math.ceil(taikyu)
end

return Kyoten
