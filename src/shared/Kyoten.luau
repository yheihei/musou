--!strict
-- 拠点の耐久と制圧の計算。拠点は耐久を持ち、範囲の中でその拠点の軍の下忍が倒れると減る。
-- 耐久が 0 になると相手の軍に制圧され、耐久は制圧直後の値になる。本陣も同じ仕組みで扱う。
-- 耐久の上限・制圧直後の割合・下忍1人ぶんの減り方は Config.luau の Kyoten 節にある。Roblox の API は使わない。
--
-- - 耐久は 0 から上限までの数で持つ。時間とともに減らすときのために端数も持つ
-- - 耐久の上限は今の所属の軍で決まる。出撃したステージと今の軍の上限が Kyoten 節の StageTaikyu（試験の上書き。今は無い）に
--   あればその値、無ければ Taikyu の今の軍の上限（全部のステージで同じ。#134 の PM判断 2026-10-22 15:36。味方軍の通常拠点
--   だけ 60、敵軍の通常拠点 80、本陣は味方軍 120 と敵軍 300。#134 の PM判断 2026-10-22 18:41 ごろ、#86 の PM判断 2026-11-04 20:47）
-- - 制圧したら所属を相手の軍に変え、耐久を制圧した軍の上限 × 制圧直後の割合（SeiatsuRate。今は 1 で上限いっぱい）にする。
--   減らしきって余った分は持ち越さない
-- - 画面と窓口に出す耐久は端数を切り上げる
-- - 守備（範囲の中にいるその拠点の軍の部隊）のうち、その拠点所属の拠点兵（補充を受ける守備の部隊。開始時は配置で方針が防衛の
--   その拠点から始まる部隊（Haichi.shozokuButaiOf）、無ければ補充で作る部隊）の兵数が目標（ShubiMokuhyo）を下回ってから
--   HojuMachi 秒待って、目標までの不足分をまとめて補充する（#134 の PM判断 2026-10-24 JST。目標以上の間は足さない。両軍・本陣も
--   同じ。前は 2026-10-21 15:52 の「0 になってから最大 HojuHeisu 6 兵」）。範囲の中を通る・共闘するほかの部隊（軍団の兵）は
--   別枠の戦力で、目標にも足す量にも数えない（#134 の PM判断 2026-10-24 09:52。前は範囲の中の拠点の軍の部隊の合計で比べたので、
--   ほかの部隊がいる間は拠点兵が 2〜4 でも補充しなかった）。守備がいるか（守備のいない減り）は今までどおり範囲の中の合計で見る
--   （shubiFuriwake）
-- - 取り返した拠点は、配置でその拠点の守備を担当する防衛の部隊が生きていて担当を続けていれば、その部隊を所属の拠点兵に戻し、
--   別の守備の部隊を重ねて作らない（#134 の PM判断 2026-10-29 13:45。seiatsuShozokuOf）
-- - 守備のいない拠点は、攻める軍が範囲の中にいる間、時間に比例して耐久が減る（攻める軍の攻撃として数える。速さは
--   HojuTempo.luau の C。守る者（拠点の軍の上忍・首領と、味方軍の拠点ではプレイヤー。HojuTempo.mamoruOf）が範囲の中に
--   いる間は MushubiGensho）。守る者も補充も無い拠点でも、残りの耐久を一度に
--   減らして制圧しない（#134 の PM判断 2026-10-24 JST。2026-10-21 21:17 の「次の更新で制圧する」を撤回した）
-- - 下忍の個体が倒れたら、倒れた位置が範囲の中の拠点の耐久を減らす。個体の出ていない兵数の減少（遠い交戦・秘計）は、
--   個体が無いので部隊の位置で数える（#134。docs/design.md の「範囲内で倒れたとき」）

local Butai = require("./Butai")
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
-- StageTaikyu（ステージの上書き。伊賀2 の五の砦と、伊賀3 の城内の 7 拠点（#323）、伊賀4 の関の陣（#405）と祭壇（#525））にあればその値、無ければ Taikyu の今の軍の上限（全部のステージで同じ。味方軍の
-- 通常拠点だけ 60。#134 の PM判断 2026-10-22 15:36・18:41 ごろ）
function Kyoten.maxTaikyu(kyoten: Kyoten, params: Params?): number
	local p = params or Config.Kyoten
	local stageId = kyoten.stageId
	local stage = if stageId then p.StageTaikyu[stageId] else nil
	local ue = if stage then stage[kyoten.gun] else nil
	-- ステージの上書きに拠点 ID ごとの上限（ById）があれば、それを先に引く（#159）
	local kobetsu = if ue and ue.ById then ue.ById[kyoten.id] else nil
	if kobetsu then
		return kobetsu
	end
	local jogen = ue or p.Taikyu[kyoten.gun]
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

-- 拠点 kyoten の補充に使う値。StageShubiMokuhyo（出撃したステージ・今の所属の軍・拠点 ID から引く守備の目標の上書き。#705）に
-- あれば、守備の目標だけを替えた写し、無ければ params のまま。目標を読む計算（shubiMokuhyo・hojuHeisu・stepHoju と HojuTempo の
-- hojuOf・stepTick）には、どれにもこれを渡す
function Kyoten.hojuParamsOf(kyoten: Kyoten, params: Params?): Params
	local p = params or Config.Kyoten
	local stage = if kyoten.stageId then p.StageShubiMokuhyo[kyoten.stageId] else nil
	local gun = if stage then stage[kyoten.gun] else nil
	local mokuhyo = if gun then gun[kyoten.id] else nil
	if not mokuhyo then
		return p
	end
	local utsushi = table.clone(p)
	utsushi.ShubiMokuhyo = mokuhyo
	return utsushi
end

-- 守備の目標の兵数（#134 の PM判断 2026-10-24 JST）。ShubiMokuhyo で、守備の上限を超えない（両軍・通常拠点と本陣で同じ）
function Kyoten.shubiMokuhyo(honjin: boolean, params: Params?): number
	local p = params or Config.Kyoten
	return math.max(math.min(math.floor(p.ShubiMokuhyo), Kyoten.shubiMax(honjin, p)), 0)
end

-- 1回の補充で守備に足す兵数。shozokuHeisu はその拠点所属の拠点兵の今の兵数（shubiFuriwake の shozoku。範囲の中のほかの部隊は
-- 数えない。#134 の PM判断 2026-10-24 09:52）。heisu を省くと（今の補充 A）、目標までの不足分（目標以上なら 0。
-- #134 の PM判断 2026-10-24 JST）。heisu を渡すと（攻めている拠点の補充の比べる設定 B の間隔の補充）、その数まで、守備の
-- 上限を超えない数（上限に届いていれば 0）
function Kyoten.hojuHeisu(shozokuHeisu: number, honjin: boolean, params: Params?, heisu: number?): number
	local p = params or Config.Kyoten
	local ima = math.max(shozokuHeisu, 0)
	if heisu == nil then
		return math.max(math.floor(Kyoten.shubiMokuhyo(honjin, p) - ima), 0)
	end
	local room = Kyoten.shubiMax(honjin, p) - ima
	return math.clamp(math.floor(room), 0, math.max(math.floor(heisu), 0))
end

-- 守備の補充の待ちを dt 秒進める（#134 の PM判断 2026-10-24 JST）。machi は所属の拠点兵の兵数が目標を下回ってからの秒（目標以上の
-- 間は 0）、shozokuHeisu はその拠点所属の拠点兵の今の兵数（データ。shubiFuriwake の shozoku。#134 の PM判断 2026-10-24 09:52）、
-- honjin は本陣か（目標を引く）。目標以上なら数え直し（0）、下回る間は dt を足して、HojuMachi 秒たったら補充する。
-- 補充するかと、次の machi を返す（補充する時は 0 から数え直すので、足せなかった時も HojuMachi ごとに求め直す）
function Kyoten.stepHoju(
	machi: number,
	dt: number,
	shozokuHeisu: number,
	honjin: boolean,
	params: Params?
): (boolean, number)
	local p = params or Config.Kyoten
	if shozokuHeisu >= Kyoten.shubiMokuhyo(honjin, p) then
		return false, 0
	end
	local nextMachi = math.max(machi, 0) + math.max(dt, 0)
	if nextMachi >= p.HojuMachi then
		return true, 0
	end
	return false, nextMachi
end

-- 拠点の守備の兵数の振り分け（#134 の PM判断 2026-10-24 09:52「通過中の味方軍団を含めて『守備10人』とする判定を改め、
-- その拠点所属の拠点兵を10人の補充目標にする」）
export type Furiwake = {
	-- 所属の拠点兵（その拠点の補充を受ける守備の部隊）の兵数。生きていて拠点の軍の部隊なら、範囲の外（戻る途中など）にいても数える。
	-- いなければ 0。補充の目標（ShubiMokuhyo）と比べ、足す量もここから決める（stepHoju・hojuHeisu）
	shozoku: number,
	-- 所属の部隊が生きていて拠点の軍か（いなければ、補充でその拠点に守備の部隊を作る）
	shozokuAri: boolean,
	-- 所属の部隊が範囲の中にいるか（いなければ false。生きて範囲の外にいる間は、戻るまで補充しない）
	shozokuNaka: boolean,
	-- 範囲の中にいる、所属でないほかの拠点の軍の部隊（通過・共闘する軍団の部隊）の兵数の和。補充の目標に数えない別枠の戦力
	hoka: number,
	-- 範囲の中にいる拠点の軍の部隊の兵数の和（所属が範囲の中なら所属も含む）。守備がいるか（守備のいない減り・近方の将の攻撃・
	-- 守備が 0 になった時刻）は、今までどおりこの合計で見る
	goukei: number,
}

-- 拠点の守備の兵数を、所属の拠点兵とほかの部隊に振り分ける。list は戦場の部隊の一覧、gun は拠点の軍、shozokuId は所属の部隊の
-- ID（補充を受ける守備の部隊。無ければ nil）、naka は部隊が範囲の中にいて姿を見せているか（潜んでいる伏兵部隊は false にする）。
-- 拠点の軍でない部隊は数えない（所属の ID が相手の軍の部隊を指していても 0）
function Kyoten.shubiFuriwake(
	list: { Butai.Butai },
	gun: Gun.Gun,
	shozokuId: string?,
	naka: (Butai.Butai) -> boolean
): Furiwake
	local result: Furiwake = { shozoku = 0, shozokuAri = false, shozokuNaka = false, hoka = 0, goukei = 0 }
	for _, butai in list do
		if butai.gun ~= gun then
			continue
		end
		local heisu = math.max(butai.heisu, 0)
		local inside = naka(butai)
		if butai.id == shozokuId then
			result.shozoku = heisu
			result.shozokuAri = true
			result.shozokuNaka = inside
		elseif inside then
			result.hoka += heisu
		end
		if inside then
			result.goukei += heisu
		end
	end
	return result
end

-- 制圧した直後の、その拠点所属の拠点兵の部隊 ID（#134 の PM判断 2026-10-29 13:45「奪回した元の防衛部隊が存在し、その拠点の守備担当を
-- 継続する場合は所属へ戻し、別の10兵を重ねない」）。moto は配置でその拠点の守備を担当する防衛の部隊（Haichi.shozokuButaiOf）の今の
-- 様子（戦場にいなければ nil）、gun は制圧した軍、tanto は moto が今もその拠点の守備を担当しているか（方針が防衛で、担当の拠点が
-- その拠点）。moto が生きていて（兵数が 1 以上）、gun の部隊で、担当を続けていれば moto の ID を返し、補充は moto の軍団の予備兵から
-- 欠員だけを足す（有限の会計のまま。予備兵が 0 なら足さない）。ほかは nil で、今までどおり補充でその拠点に守備の部隊を作る
-- （元の防衛の部隊がいない・相手の軍の拠点を取った・担当をやめた）。範囲の中を通る・共闘するほかの部隊は moto にならないので、
-- 所属にしない
function Kyoten.seiatsuShozokuOf(moto: Butai.Butai?, gun: Gun.Gun, tanto: boolean): string?
	if moto and moto.gun == gun and moto.heisu > 0 and tanto then
		return moto.id
	end
	return nil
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

-- 守備を補充できない理由（#134 の窓口の確認用）。Yobihei は補充に使う軍団の帳簿の予備兵が尽きている。孤立は理由にならない
-- （本人 2026-11-29「孤立時も敵拠点からは敵兵が通常通り出る」「孤立のデメリットは弱体化のみ」「味方拠点も同じにして」。
-- 両軍とも、孤立した拠点もつながっている拠点と同じに補充する）
export type HojuFuno = "Yobihei"

-- 守備を補充できない理由。補充に使う予備兵 yobihei が 0 以下なら Yobihei、そうでなければ nil。
-- yobihei の nil は軍団の帳簿の外（無償の補充）で、予備兵では尽きない
function Kyoten.hojuFunoOf(yobihei: number?): HojuFuno?
	if yobihei ~= nil and yobihei <= 0 then
		return "Yobihei"
	end
	return nil
end

-- 画面と窓口に出す耐久。端数は切り上げる（残りがわずかでも 0 とは出さない）
function Kyoten.displayTaikyu(taikyu: number): number
	if taikyu <= 0 then
		return 0
	end
	return math.ceil(taikyu)
end

-- 拠点の範囲の軍の色の板の下の面の高さ（#86）。目印の下の面 soko と、範囲の中で測った地面の面の高さ takasa の一番高い所の、
-- 高いほうから uki だけ浮かせる（板の面を地面の面と同じ高さに重ねない。伊賀1は広場の板の上面 0.15 が、目印の下の面 0 から
-- 0.05 浮かせた厚み 0.1 の板の上面と重なり、縞とまだらに見えた）
function Kyoten.banShitaOf(soko: number, takasa: { number }, uki: number): number
	local top = soko
	for _, value in takasa do
		top = math.max(top, value)
	end
	return top + uki
end

-- 拠点の範囲の軍の色の板の透け具合（#389）。ステージの上書き（Kyoten 節の BanToumei.Stage）があればその値、無ければ全ステージの
-- 値（BanToumei.Kitei）。ステージで分ける決まりは持たず、表の値だけが違う
function Kyoten.banToumeiOf(stageId: string?, params: Params?): number
	local hyo = (params or Config.Kyoten).BanToumei
	return (if stageId then hyo.Stage[stageId] else nil) or hyo.Kitei
end

-- 閉じた拠点（配置の tojiru）が開くか。閉じた拠点の今の軍 gun の相手の軍が、開く拠点 tojiru をすべて持っていれば true。
-- gunOf は拠点 ID から今の軍を引く（無い拠点は nil で、開かない）。tojiru が空なら true
function Kyoten.hirakuKa(gun: Gun.Gun, tojiru: { string }, gunOf: (id: string) -> Gun.Gun?): boolean
	local aite = Gun.opponentOf(gun)
	for _, id in tojiru do
		if gunOf(id) ~= aite then
			return false
		end
	end
	return true
end

return Kyoten
