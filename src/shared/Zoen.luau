--!strict
-- 増援（#181 の PM判断 2026-10-23 00:38「補充へ帰らず、増援が将へ駆けつける」）の判断。Roblox の API は使わない。
-- 部隊を率いる上忍（部隊を失って生きている上忍も）の軍団の予備兵から、将の後方寄りの道の上に増援の部隊を出し、将まで道に沿って
-- 走らせて合流させる。敵味方共通・全ステージ。生存する通常将は兵を失っただけでは補充へ帰らず、進軍・交戦を続ける。
-- 値は Config.luau の Zoen 節、帳簿（予備兵から増援の部隊へ移す・合流で将の部隊へ移す）は Gundan.luau の zoen・gouryu、
-- 将から本陣へ戻る道筋と孤立は Hoshin.luau の zoenMichi、戦場は ZoenService。
--
-- - 便（plan）: 率いる兵と合流中の増援の兵の和が定員（Gundan の saihenMax。開始時の部隊の兵数）より少なく、予備兵があれば手配する。
--   1便は Heisu まで（定員の空き・予備兵を超えない。合流中の増援を差し引くので、同じ空きに便を重ねない）。足りなくなってから
--   Interval 秒、前の便から Interval 秒で次の便。率いる兵と合流中の増援がどちらも 0 なら、0 になってから FirstDelay 秒で
--   最初の便（将を補充待ちで止めない）。満ちた・予備兵が尽きた・孤立したら手配を外す（再接続したら、また足りなくなったときと
--   同じに手配し直す）。出せなかった便（出す位置が無い・戦場に足せない）は、予備兵を減らさずに、次の機会に出し直す（呼ぶ側が
--   次の便の時刻を進めない）。兵の無償の追加・体力の回復はしない
-- - 出す位置（shutsugenOf）: 将から本陣へ戻る道筋（zoenMichi の点の並び。最初が将の位置）に沿って Kyori 進んだ点。道筋が Kyori より
--   短ければ道筋の終わり。将からまっすぐ MinKyori より近ければ出さない（足元に湧かせない）。増援は、その点から道筋を逆にたどって
--   将へ走る（道筋は相手の拠点と通れないつながりを通らず、将の今いる道の岩も越えずに測るので、壁・岩・相手の拠点を越えない。
--   出した後に落ちた岩は下の「落石の岩」）
-- - 追いかけ（oikake）: 将が動いたら、将の通った跡を AshiatoKyori ごとに経由点として足し、跡の上を走らせる（将が歩いた道は通れる道）
-- - 合流（gouryuOf。#181 の PM判断 2026-10-23 朝「増援が本当に駆けつける」）: 増援の部隊のデータが将（率いる部隊があれば部隊）の
--   位置から GouryuKyori の内に入り、出ている下忍の個体（見えている兵）がどれも将の位置から KotaiGouryuKyori の内に来たら合流する
--   （帳簿の上で合流したのに見えている兵が遠くに残る、を避ける）。個体が出ていなければデータの位置だけで合流する。データが入ってから
--   KotaiMachi 秒たったら、遠い個体が残っていても合流する（合流を止め続けない）。増援の個体の歩く速さは、走る間だけ増援の部隊の
--   速さ（Speed）にそろえ、合流したら下忍の速さに戻す（GeninKotaiService。全下忍を速くしない）。合流する前の増援の兵は将の部隊の
--   兵数に入れない（先取りしない）
-- - 壁越しの合流（gouryuOf の kabegoshi。#181 の PM判断 2026-10-28 17:45「道の障壁で隔てられたままの合流は成立させない」。見える壁を
--   補充だけが越えると、兵站・遮蔽の意味が分かりにくくなるため）: 道の障壁を置いている間、データの位置から将の位置へのまっすぐの線を
--   壁（柵・岩壁・落石地点の狭めの岩）が隔てれば、合流の距離の内でも待つ上限でも合流しない。隔てるかの見方は、部隊どうしの交戦の
--   始まりと同じ Rakuseki.saegiriOf（壁は MichiShohekiService.mitooshi。角をかすめるだけの線は隔てない）。隔てられた間も今までの
--   追いかけで将へ走り（部隊のデータの道筋は範囲の中だけを通るので、門や狭めの岩の脇を回る）、将の側に来るか障壁を外せば合流する
-- - 走る間の狙い（neraiOsaeOf。#181 の PM判断 2026-10-23 11:45「増援として移動中の兵は、敵味方共通で合流を優先し、近くの
--   プレイヤーや他部隊を自発的に追って攻撃しない」）: 合流する前の増援の部隊の個体は、プレイヤーも個体戦の相手も狙わず、増援の
--   部隊について将へ走る（EnemyService）。被弾・のけぞり・撃破はふだんどおり。合流したら（将の部隊の個体になったら）今までの
--   狙いと個体戦に戻る。合流を待つ上限（KotaiMachi）は詰まりの対策として残す
-- - 届かなかった兵の手がかり（todokanaiRiyuOf）: 待つ上限で合流した（Machikiri）ときに、将から KotaiGouryuKyori より遠く残った
--   見えている兵の様子（狙い・反応・斬り・道の障壁・自分の位置までの距離・速さ）から、届かなかった理由の手がかりを1つ選ぶ（窓口と
--   出力に残す。動きは変えない）
-- - 見えている兵 0 の手がかり（mienaiRiyuOf。#181 の残件）: 見えている兵が 0 で合流したときに、増援の部隊のデータの位置と
--   一番近いプレイヤーの距離と、下忍の個体の枠の目標から、兵が見えない理由の手がかりを1つ選ぶ（出力と記録に残す。動きは変えない）。
--   増援の部隊の個体もほかの部隊と同じく、データの位置がプレイヤーの実体化圏（Jittaikaken 節）の外なら出さず、出ていれば戻す
-- - 落石の岩（#99 の PM判断 2026-10-23 17:45「増援の部隊データを同じ通行判定へつなぐ」）。増援の軍を止める岩（Rakuseki.Narabi）を、
--   方針で動く部隊と同じ通行判定で見る。出す位置から将への道筋が岩を横切るか並びの中へ入るなら出さない（michiYokogiru。道筋は
--   岩を越えずに測った zoenMichi から作るので、ふだんは横切らない。予備兵を減らさずに次の間隔で出し直す）。走る間に、残りの
--   道筋が岩を横切るようになったら（出した後に岩が落ちた・将の跡が岩の向こうを通る）、迂回路（Hoshin.zoenUkairo）へ引き直し、
--   迂回路も無く、岩が無ければ道がある（岩のためだけ。Hoshin.zoenUkairoIwaDake）なら、今いる側の、今の位置（岩の手前）で止めて
--   待つ（michiHandanOf の Matsu）。待つ間も間隔ごとに迂回路を求め直し、岩が消えるか将が向かえる所へ動いて道筋ができたら、その
--   道筋で走り出す（止めたままにしない）。将は増援を待たない。岩を挟んで合流の距離に入っても合流しない（gouryuOf の iwagoshi。
--   岩越しの合流をしない）。岩がある間は兵を返さず、合流するまで合流中の増援のまま数える
-- - 将へ向かえない増援（#114 の PM判断 2026-10-27 11:46 の3「岩の状態や経路・拠点所属が変わったら、既存の到達可能な道で再評価し、
--   行けなければ既存の帰還・手配取消と予備兵返却の適切な経路を使う」「経路が再び成立すれば合流できる状態にする」）。走る間に拠点の
--   所属が変わったら（前の判断から、どれかの拠点の軍が替わった）、岩を横切らなくても将への道筋を求め直す（michiHandanOf）。
--   迂回路と帰る道は、相手の拠点の手前（範囲の外）にいる増援も今いる道の両端から測る（Hoshin の ryotan。道に沿って相手の拠点から
--   離れる側へ向かえる。相手の拠点は通り抜けない）。将への道筋が無く、岩のためでもない（岩が消えた後も道が無い・相手に拠点を取り返されて道が切れた）なら、本陣へもたどれる一番近い
--   自分の軍の拠点へ道に沿って帰り（Kikan。Hoshin.zoenKikan。相手の拠点と岩を越えず、瞬間移動しない）、その拠点の中に着いたら
--   増援の手配を取り消して残りの兵を同じ軍団の予備兵へ返す（Henkyaku。Gundan.removeButai の返却。倒れた分は損耗のまま、返すのは
--   1回だけ）。帰る間も間隔ごとに将への道筋を求め直し、できたら帰るのをやめて将へ走る。将へも帰る拠点へも向かえなければ、今の
--   位置で待って（KeiroNashi。#114 の PM判断 2026-10-27 13:51 の3 で暫定維持。待った秒と解け方の記録は
--   ZoenMachi.luau）間隔ごとに求め直す。新しい便の手配は今までどおり（孤立なら出さず、返った予備兵は将の後方の道に
--   出し直す）

local Config = require("./Config")
local Jittaikaken = require("./Jittaikaken")
local Rakuseki = require("./Rakuseki")

export type Params = Config.ZoenSection

export type Point = { x: number, z: number }

-- 便の判断に渡す軍団の様子
export type PlanInput = {
	-- 今の時刻（秒）
	now: number,
	-- 前に決めた次の便の時刻。手配していなければ nil
	nextAt: number?,
	-- 将の率いる兵数（率いる部隊が無ければ 0）
	ledHeisu: number,
	-- 合流中の増援の兵の合計
	transit: number,
	-- 定員（再編の上限。開始時の部隊の兵数）
	max: number,
	yobihei: number,
	-- 孤立しているか（本陣へ戻る道筋が無い。zoenMichi が nil）
	koritsu: boolean,
}

-- 便の判断の理由。Bin は今出す、Machi は次の便の時刻を待つ、Mantan は定員まで足りている、NoYobihei は予備兵が無い、
-- Koritsu は孤立している
export type PlanRiyu = "Bin" | "Machi" | "Mantan" | "NoYobihei" | "Koritsu"

-- 便の判断。amount は今出す兵数（Bin のときだけ 1 以上）、nextAt は次の便の時刻（手配を外したら nil）
export type Plan = { amount: number, nextAt: number?, riyu: PlanRiyu }

-- 増援を出す位置と、そこから将へ走る道筋（経由点と目的地。目的地は将の位置）
export type Shutsugen = { position: Point, keiyuten: { Point }, mokutekichi: Point }

-- 将を追いかける道筋。ashiato は最後に跡として残した将の位置
export type Oikake = { keiyuten: { Point }, mokutekichi: Point, ashiato: Point }

-- 合流の判断に渡す増援の部隊の様子
export type GouryuInput = {
	-- 増援の部隊のデータの位置と、将（率いる部隊があれば部隊）の位置
	position: Point,
	target: Point,
	-- 出ている下忍の個体（見えている兵）の位置（生きているもの）
	kotai: { Point },
	-- データが GouryuKyori の内に入った時刻（入っていなければ nil）と今の時刻
	tochakuAt: number?,
	now: number,
	-- 見えている兵を待つか（窓口の SetZoenKotai off で比べるときは false。省くと待つ）
	kotaiMachi: boolean?,
	-- データの位置から将の位置へのまっすぐの線が、増援の軍を止める落石の岩の並びを横切るか（#99。岩越しに合流しない）。省くと横切らない
	iwagoshi: boolean?,
	-- 道の障壁を置いている間に、データの位置から将の位置へのまっすぐの線を壁（落石地点の狭めの岩を含む）が隔てるか（#181 の
	-- PM判断 2026-10-28 17:45。壁越しに合流しない）。省くと隔てない
	kabegoshi: boolean?,
}

-- 合流の判断の理由。Tochu はデータがまだ合流の距離の外、KotaiMachi は見えている兵を待っている、Gouryu は合流する、
-- Machikiri は待つ秒数の上限で遠い兵を残して合流する、Iwagoshi は合流の距離の内だが将との間を落石の岩が隔てる（合流しない。#99）、
-- Kabegoshi は合流の距離の内だが将との間を道の障壁の壁が隔てる（合流しない。#181）
export type GouryuRiyu = "Tochu" | "KotaiMachi" | "Gouryu" | "Machikiri" | "Iwagoshi" | "Kabegoshi"

-- 走る増援の道の様子（michiHandanOf。#99 の PM判断 2026-10-23 17:45・#114 の PM判断 2026-10-27 11:46 の3）。Hashiru は将へ
-- 走っている、Matsu は将への道が落石の岩のためだけに無いので今いる側で待っている、Kikan は将へ向かえないので自分の軍の拠点へ
-- 帰っている、KeiroNashi は将へも帰る拠点へも向かえないので今の位置で待っている
export type MichiJotai = "Hashiru" | "Matsu" | "Kikan" | "KeiroNashi"

-- 走る増援の道の判断。Susumu は今の道筋のまま（走るか帰る）、Hikinaoshi は将への道筋（迂回路）へ引き直して走る（待つ・帰る
-- 間からも）、Matsu は岩のために今の位置で待つ、Kikan は帰る拠点への道筋へ引き直して帰る、Henkyaku は帰る拠点の中に着いたので
-- 手配を取り消して予備兵へ返す、KeiroNashi は今の位置で待つ
export type MichiHandan = "Susumu" | "Hikinaoshi" | "Matsu" | "Kikan" | "Henkyaku" | "KeiroNashi"

-- 将へ向かえない増援が帰る道（Hoshin.zoenKikan と同じ形）。kyoten は帰る自分の軍の拠点、points は増援の位置（最初の点）から
-- その拠点の中心までの点の並び、tochaku はもうその拠点の中にいるか
export type KikanMichi = { kyoten: string, points: { Point }, tochaku: boolean }

-- 道の判断に渡す増援の様子
export type MichiInput = {
	-- 増援の部隊のデータの位置と、今の残りの道筋（経由点と目的地。止まっていれば空）
	position: Point,
	route: { Point },
	-- 増援の軍を止める落石の岩の並び
	narabi: { Rakuseki.Narabi },
	-- 前の判断の後の様子と、帰っている拠点（Kikan のとき）
	jotai: MichiJotai,
	kikanSaki: string?,
	-- 前の判断から拠点の所属が変わったか
	shozoku: boolean,
	-- 将への迂回路（最初の点が増援の位置、最後の点が将の位置。Hoshin.zoenUkairo）。要るときだけ呼ぶ
	ukairo: () -> { Point }?,
	-- 迂回路が無いのが岩のためだけか（Hoshin.zoenUkairoIwaDake）。要るときだけ呼ぶ
	iwaDake: () -> boolean,
	-- 帰る道（Hoshin.zoenKikan）。要るときだけ呼ぶ
	kikan: () -> KikanMichi?,
}

-- 見えている兵（増援の部隊の下忍の個体）1体の様子（EnemyService.kotaiYosuOf）
export type KotaiYosu = {
	-- 将（率いる部隊があれば部隊）の位置からの距離
	kyori: number,
	-- 狙っているもの（プレイヤーの名前か、個体戦の相手の個体の名前）。無ければ nil
	nerai: string?,
	-- 被弾の反応の種類（Flinch・Air・Down・GetUp）。反応の最中でなければ nil
	hanno: string?,
	-- 斬りの最中か
	kiri: boolean,
	-- 水平の速さ（スタッド/秒）
	hayasa: number,
	-- 自分の位置（増援の部隊の位置の周り）までの距離。部隊の位置が分からなければ nil
	ichiKyori: number?,
	-- 将の位置との間を道の障壁が隔てているか
	shoheki: boolean,
}

-- 届かなかった理由の手がかり。Nerai は狙う相手（プレイヤーか個体戦の相手）を追っている、Hanno は被弾の反応の最中、Kiri は斬りの
-- 最中、Shoheki は将との間を道の障壁が隔てる、Ichi は自分の位置に着いて止まっているがその位置が将から遠い、Tomaru は自分の位置の
-- 手前で止まっている（物・崖の縁・岩に阻まれたなど）、Hashiru は自分の位置へまだ走っている
export type TodokanaiRiyu = "Nerai" | "Hanno" | "Kiri" | "Shoheki" | "Ichi" | "Tomaru" | "Hashiru"

-- 見えている兵 0 で合流したときの手がかり。Kengai はデータの位置がどのプレイヤーからも実体化圏の出す半径（AppearRadius）より遠い
-- （実体化圏の外。出ていた兵は消す半径 DisappearRadius を越えたときに部隊へ戻した）か、区画の中に倒れていないプレイヤーがいない、
-- Mokuhyo0 は実体化圏の中だが下忍の個体の枠の目標が 0、Dasenai は目標はあるが、全体の上限・味方軍の枠・視界の決まりで出せていない
export type MienaiRiyu = "Kengai" | "Mokuhyo0" | "Dasenai"

local Zoen = {}

Zoen.planRiyuList = { "Bin", "Machi", "Mantan", "NoYobihei", "Koritsu" } :: { PlanRiyu }

local function paramsOf(params: Params?): Params
	return params or Config.Zoen
end

-- 0 以上の整数にする
local function count(value: number): number
	return math.max(math.floor(value), 0)
end

local function distance(a: Point, b: Point): number
	local dx, dz = b.x - a.x, b.z - a.z
	return math.sqrt(dx * dx + dz * dz)
end

-- 便の判断（決まりは冒頭のコメント）。今出す兵数は Heisu（1 未満は 1）・定員の空き・予備兵の小さいほう
function Zoen.plan(input: PlanInput, params: Params?): Plan
	local p = paramsOf(params)
	local led, transit = count(input.ledHeisu), count(input.transit)
	local aki = count(input.max) - led - transit
	if aki <= 0 then
		return { amount = 0, nextAt = nil, riyu = "Mantan" }
	end
	local yobihei = count(input.yobihei)
	if yobihei <= 0 then
		return { amount = 0, nextAt = nil, riyu = "NoYobihei" }
	end
	if input.koritsu then
		return { amount = 0, nextAt = nil, riyu = "Koritsu" }
	end
	local nextAt = input.nextAt or (input.now + p.Interval)
	if led <= 0 and transit <= 0 then
		-- 率いる兵も合流中の増援も無い将には、0 になってから FirstDelay 秒で最初の便を出す（待ち続けている便も早める）
		nextAt = math.min(nextAt, input.now + p.FirstDelay)
	end
	if input.now < nextAt then
		return { amount = 0, nextAt = nextAt, riyu = "Machi" }
	end
	local amount = math.min(math.max(count(p.Heisu), 1), aki, yobihei)
	return { amount = amount, nextAt = nextAt, riyu = "Bin" }
end

-- 便を出した後の、次の便の時刻
function Zoen.tsugiOf(now: number, params: Params?): number
	return now + paramsOf(params).Interval
end

-- 増援を出す位置（決まりは冒頭のコメント）。points は将から本陣へ戻る道筋の点の並び（最初が将の位置）。
-- 道筋が無いか、出す位置が将からまっすぐ MinKyori より近ければ nil
function Zoen.shutsugenOf(points: { Point }, params: Params?): Shutsugen?
	local p = paramsOf(params)
	if #points < 2 then
		return nil
	end
	local start = points[1]
	local remaining = math.max(p.Kyori, 0)
	-- 出す位置と、その位置の手前（将の側）の最後の点の番号。道筋が短ければ終わりの点
	local position = points[#points]
	local last = #points - 1
	for index = 1, #points - 1 do
		local a, b = points[index], points[index + 1]
		local length = distance(a, b)
		if length >= remaining then
			local t = if length > 0 then remaining / length else 0
			position = { x = a.x + (b.x - a.x) * t, z = a.z + (b.z - a.z) * t }
			last = index
			break
		end
		remaining -= length
	end
	if distance(start, position) < p.MinKyori then
		return nil
	end
	-- 出す位置から将へ、通った点を逆にたどる（最初の点は将の位置なので目的地にする）
	local keiyuten: { Point } = {}
	for index = last, 2, -1 do
		local point = points[index]
		table.insert(keiyuten, { x = point.x, z = point.z })
	end
	return {
		position = { x = position.x, z = position.z },
		keiyuten = keiyuten,
		mokutekichi = { x = start.x, z = start.z },
	}
end

-- 将を追いかける道筋を、将の今の位置 target に合わせる（決まりは冒頭のコメント）。keiyuten と mokutekichi は増援の部隊の今の道筋
-- （着いて止まっていれば mokutekichi は nil）、ashiato は最後に跡として残した将の位置。将が ashiato から AshiatoKyori 以上動いていれば、
-- 今の目的地（前の跡）を経由点の後ろに足し、目的地と跡を target にした道筋を返す。動いていなければ nil（変えない）
function Zoen.oikake(keiyuten: { Point }, mokutekichi: Point?, ashiato: Point, target: Point, params: Params?): Oikake?
	local p = paramsOf(params)
	if distance(ashiato, target) < p.AshiatoKyori then
		return nil
	end
	local route: { Point } = {}
	for _, point in keiyuten do
		table.insert(route, { x = point.x, z = point.z })
	end
	if mokutekichi then
		table.insert(route, { x = mokutekichi.x, z = mokutekichi.z })
	end
	return {
		keiyuten = route,
		mokutekichi = { x = target.x, z = target.z },
		ashiato = { x = target.x, z = target.z },
	}
end

-- 増援の部隊の位置 position が、将（率いる部隊があれば部隊）の位置 target に合流したとみなす距離（GouryuKyori）の内か
function Zoen.isGouryu(position: Point, target: Point, params: Params?): boolean
	return distance(position, target) <= paramsOf(params).GouryuKyori
end

-- 見えている兵（kotai）のうち、将の位置 target から一番遠い兵までの距離。兵がいなければ nil
function Zoen.kotaiKyoriOf(kotai: { Point }, target: Point): number?
	local farthest: number? = nil
	for _, point in kotai do
		local gap = distance(point, target)
		if farthest == nil or gap > farthest then
			farthest = gap
		end
	end
	return farthest
end

-- 合流するか（決まりは冒頭のコメント）。合流するかと、理由を返す。将との間を落石の岩が隔てていれば（iwagoshi）、合流の距離の内でも
-- 見えている兵を待つ上限でも合流しない（#99 の PM判断 2026-10-23 17:45。岩越しに合流させない）。道の障壁の壁が隔てていても
-- （kabegoshi）同じ（#181 の PM判断 2026-10-28 17:45。壁越しに合流させない。岩と壁の両方なら Iwagoshi）
function Zoen.gouryuOf(input: GouryuInput, params: Params?): (boolean, GouryuRiyu)
	local p = paramsOf(params)
	if not Zoen.isGouryu(input.position, input.target, p) then
		return false, "Tochu"
	end
	if input.iwagoshi then
		return false, "Iwagoshi"
	end
	if input.kabegoshi then
		return false, "Kabegoshi"
	end
	local farthest = Zoen.kotaiKyoriOf(input.kotai, input.target)
	if input.kotaiMachi == false or farthest == nil or farthest <= p.KotaiGouryuKyori then
		return true, "Gouryu"
	end
	local tochakuAt = input.tochakuAt
	if tochakuAt and input.now - tochakuAt >= p.KotaiMachi then
		return true, "Machikiri"
	end
	return false, "KotaiMachi"
end

-- 位置 position から点の並び route を順にたどる道筋が、増援の軍を止める落石の岩の並びの一覧 narabi のどれかを横切るか、並びの外から
-- 中へ入るか（ButaiService が部隊のデータの一歩を止めるのと同じ判定。Rakuseki.yokogiruMichi の hairu。#99）。岩か道筋が無ければ false
function Zoen.michiYokogiru(position: Point, route: { Point }, narabi: { Rakuseki.Narabi }): boolean
	return #narabi > 0 and #route > 0 and Rakuseki.yokogiruMichi(narabi, position.x, position.z, route, 0, true)
end

-- 走る増援の道の判断（決まりは冒頭のコメント。#99 の PM判断 2026-10-23 17:45・#114 の PM判断 2026-10-27 11:46 の3）。判断と、
-- 引き直す道筋（最初の点を除いた、たどる点の並び。Hikinaoshi と Kikan のとき）と、帰る拠点（Kikan・Henkyaku と、帰る途中の Susumu の
-- とき）を返す。
-- 1. 走っていて、今の道筋が岩を横切らず、拠点の所属も変わっていなければ Susumu（迂回路は求めない）
-- 2. ほか（走る道筋が岩を横切る・所属が変わった・待っている・帰っている）は将への迂回路を求め、あって岩を横切らなければ Hikinaoshi
-- 3. 迂回路が無く、帰っている間でなく、岩が無ければ道がある（岩のためだけ）なら Matsu（今いる側で待つ。今までどおり）
-- 4. 岩のためでなく将へ向かえない（帰っている間は、将への道ができるまで帰り続ける）なら帰る道を求め、もう帰る拠点の中なら Henkyaku、
--    同じ拠点へ帰っていて道筋が岩を横切らず所属も変わっていなければ Susumu、ほかは Kikan（帰る道筋が岩を横切るなら使わない）
-- 5. 帰る道も無ければ KeiroNashi（今の位置で待ち、次の間隔で求め直す）
function Zoen.michiHandanOf(input: MichiInput): (MichiHandan, { Point }?, string?)
	local position, narabi, jotai = input.position, input.narabi, input.jotai
	local yokogiru = Zoen.michiYokogiru(position, input.route, narabi)
	if jotai == "Hashiru" and not yokogiru and not input.shozoku then
		return "Susumu", nil, nil
	end
	local michi = input.ukairo()
	if michi and #michi >= 2 then
		local rest = table.move(michi, 2, #michi, 1, {})
		if not Zoen.michiYokogiru(position, rest, narabi) then
			return "Hikinaoshi", rest, nil
		end
	end
	if jotai ~= "Kikan" and input.iwaDake() then
		return "Matsu", nil, nil
	end
	local kikan = input.kikan()
	if kikan then
		if kikan.tochaku then
			return "Henkyaku", nil, kikan.kyoten
		end
		if
			jotai == "Kikan"
			and kikan.kyoten == input.kikanSaki
			and #input.route > 0
			and not yokogiru
			and not input.shozoku
		then
			return "Susumu", nil, kikan.kyoten
		end
		local rest = table.move(kikan.points, 2, #kikan.points, 1, {})
		if #rest > 0 and not Zoen.michiYokogiru(position, rest, narabi) then
			return "Kikan", rest, kikan.kyoten
		end
	end
	return "KeiroNashi", nil, nil
end

-- 個体の狙いを抑えるか（決まりは冒頭のコメント）。zoen は個体の部隊が合流する前の増援の部隊なら合流先の上忍の ID（ButaiService.zoenOf。
-- 増援の部隊でなければ nil）、yusen は合流を優先するか（窓口の SetZoenYusen off で前の決まりと比べるときは false）。
-- true なら、プレイヤーも個体戦の相手も狙わない（敵味方共通。プレイヤーを狙う距離を 0 にし、個体戦の相手を持たせない）
function Zoen.neraiOsaeOf(zoen: string?, yusen: boolean): boolean
	return yusen and zoen ~= nil
end

-- 届かなかった理由の手がかり（決まりは冒頭のコメント）。狙い・被弾の反応・斬り・道の障壁を先に見て、どれも無ければ、自分の位置から
-- homeRadius（省くと GeninKotai 節の HomeRadius。個体が自分の位置に着いたとみなす距離）の内なら Ichi、速さが moveThreshold
-- （省くと GeninMotion 節の MoveThreshold）以下なら Tomaru、ほかは Hashiru
function Zoen.todokanaiRiyuOf(yosu: KotaiYosu, homeRadius: number?, moveThreshold: number?): TodokanaiRiyu
	if yosu.nerai ~= nil then
		return "Nerai"
	elseif yosu.hanno ~= nil then
		return "Hanno"
	elseif yosu.kiri then
		return "Kiri"
	elseif yosu.shoheki then
		return "Shoheki"
	end
	local ichiKyori = yosu.ichiKyori
	if ichiKyori and ichiKyori <= (homeRadius or Config.GeninKotai.HomeRadius) then
		return "Ichi"
	elseif yosu.hayasa <= (moveThreshold or Config.GeninMotion.MoveThreshold) then
		return "Tomaru"
	end
	return "Hashiru"
end

-- 見えている兵 0 の手がかり（決まりは冒頭のコメント）。kotai は合流したときの見えている兵の数、kyori は増援の部隊のデータの位置から
-- 一番近いプレイヤー（区画の中の倒れていない出撃メンバー）までの距離（いなければ nil）、mokuhyo はその部隊の下忍の個体の目標。
-- 兵が見えていれば nil。見えている兵は 0 なので、出す半径（出ていない部隊を出す対象にする AppearRadius）で圏の外かを見る
function Zoen.mienaiRiyuOf(
	kotai: number,
	kyori: number?,
	mokuhyo: number,
	jittaikaken: Config.JittaikakenSection?
): MienaiRiyu?
	if kotai > 0 then
		return nil
	end
	if kyori == nil or not Jittaikaken.shouldAppear(false, kyori, jittaikaken) then
		return "Kengai"
	elseif mokuhyo <= 0 then
		return "Mokuhyo0"
	end
	return "Dasenai"
end

return Zoen
