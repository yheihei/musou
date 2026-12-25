--!strict
-- 交戦中の部隊の、出ている下忍の個体どうしの戦い（個体戦。#89 の PM判断 2026-10-21「見える一般兵の共闘を、整列した演出から
-- 接近して斬り合う戦闘へ」）。個体が攻める相手の選び方と、交戦の計算（Kosen.step）との受け持ちの分け方を決める。
-- Roblox の API は使わない。位置は水平の (x, z)。数値は Config.luau の Zensen 節（相手を探す距離・攻撃の間隔・ダメージなど）と
-- Kosen 節にある。体を歩かせて攻撃させるのは EnemyService、兵数を減らすのは ButaiService と GeninKotaiService。
--
-- 受け持ちの分け方（同じ兵を個体戦と交戦の計算の両方で減らさない。相手を持たない出ている個体が計算の担当に入るのは、交戦の相手に
-- 出ている個体が 1 体もいない時だけ。下の #644）
-- - 部隊の兵数は、個体戦の担当（出ている個体のうち、個体戦の相手を持つものと加勢するもの）と、計算の担当（出ていない兵と、相手を持たない
--   出ている個体）の和。受け持ちを切り替える最小の単位は兵1人（個体1体）で、個体が相手を持ったら個体戦の担当、相手を失ったら
--   （倒した・離れた・近づけない）計算の担当に移る。個体の出し入れでは兵数を変えない（借り出しと返却）
-- - 交戦の計算は、計算の担当どうしだけで押し合う（個体戦の担当は押す力にも損害にも入れない）。損害は計算の担当の兵数を超えず、
--   出ていない兵から先に受け、受けきれない分（kotai）だけ相手を持たない出ている個体を倒れさせる（倒れさせた個体は兵数を
--   減らし直さない）。計算の担当が 0 の側があれば交戦の計算は止め（端数は残す）、残りは個体戦で決める
-- - 個体戦の担当の兵は、個体どうしの攻撃（とプレイヤーの攻撃）で体力が 0 になったときだけ、倒れたことを知らせる処理で
--   兵数を1減らす。決着は兵数全部で決める（どちらかの部隊の兵数が 0）
-- - 両方の部隊に出ている個体がいなければ、兵数全部で交戦の計算をする（遠くの交戦）
-- - 交戦の相手の部隊のどれかに出ている個体がいれば（senjoStep）、自分の出ている個体は相手を持たなくても計算に入れない。計算の損害は
--   出ていない兵だけが受け、見えている兵は斬られたときだけ倒れる（#644。本人 2026-12-25「中で敵兵がなにもないのにやられて倒れる」。
--   前は、関の陣の守備 45 人が全員出ていて、味方 1600 人ぶんの計算の損害で、近くに誰もいない兵から倒れた）
-- - 1つの部隊が同時にいくつもの部隊と交戦するとき（senjoStep。#89 の PM判断 2026-10-22 18:41）も、受け持ちは部隊ごとに
--   分ける。個体戦の担当はどの相手の部隊の個体と斬り合っていても部隊の兵数から1回だけ除き、計算の担当どうしを Kosen.senjoStep で
--   押し合わせる（部隊の押す力は1回だけ求めて相手の兵数の比で分け、損害は部隊ごとに1回だけ受ける）。計算の担当が 0 の部隊の組は
--   計算に入れず、ほかの組は続ける。組が1つなら step と同じ値になる
-- - 体力: 出す個体はいつも体力が満タンの兵として出す（計算の端数は計算の担当に残す）。交戦中の部隊へ戻す個体が受けていた
--   ダメージの割合は、計算の端数に足して引き継ぐ（GeninKotaiService。戻すことで受けたダメージを消さない）
-- - 計算の損害で出ている個体を倒れさせるとき（taoresaseru）は、出ていない兵と同じく満ちた兵から1人ずつ受けさせる。
--   プレイヤーを狙っていない個体の体力の多い順に選び、選んだ個体が受けていたダメージの割合を計算の端数に足す（#89 の PM判断
--   2026-10-22 11:45「見えている人数で負傷処理が不自然に偏る部分を先に直す」）。前は体力の少ない個体から倒れさせ、受けていた
--   ダメージを捨てていた。全員が出ている側（味方軍の枠 25% のため、ふつうは敵軍）だけ、計算の損害1人を傷んだ個体の残りの体力で
--   済ませ、満ちた控えを残せた（出ていない兵は満ちた兵1人ずつ失う）。今は、損害が出ていない兵に当たっても出ている個体に
--   当たっても、計算の担当の体力の合計（出ている個体の体力 + 出ていない兵の満ちた体力 − 端数）は計算が与えた分だけ減る
--
-- 相手の選び方（erabu・tsuzukeru・hazusu）
-- - 個体は、交戦の相手の部隊の出ている個体から、SearchRange 以内で見通せる（間に壁が無い）相手を選ぶ。自分を狙っている
--   相手を先に（斬り合いの組にする）、ほかはほかの個体に狙われている数が MaxPerAite 未満の相手の近い順（同じなら ID の順）。
--   組は1対1で、相手の数より多い側の余った個体は、kaseiErabu で1体の相手に KaseiPerAite 体まで加勢する（#645）
-- - 相手を持たない個体（控えと、相手を失って選び直す個体）は、自分を狙っている相手が届くところ（SearchRange 以内で見通せる）に
--   いれば、その相手がほかの個体に MaxPerAite 体まで狙われていても応戦する（#89 の PM判断 2026-10-22 13:45「到達可能な相手から
--   狙われた控えは帰隊よりその相手への接近・応戦を優先」）。自分を狙っている相手の相手は自分なので、その相手を狙うほかの個体は
--   片側だけで狙っている（斬り合いの組でない）。呼ぶ側（EnemyService）はそのうち1体（hazusu。相手から一番遠い個体）の相手を
--   外して選び直させ、1体の相手を狙う数は MaxPerAite のまま。外れた個体が、自分を狙う相手に応戦して同じことが続いても、1回ごとに
--   斬り合いの組が1つ増え、組は崩さないので、1回の判断の中で終わる。前は、控えは狙われても相手が埋まっていれば相手を持たずに
--   部隊へ戻って歩き、狙った個体は戻る控えを追いかけ、その個体をまた別の個体が片側だけで狙う（追いかけるだけの列になる）ことがあった
-- - 選んだ相手は、倒れた・消えた・KeepRange より離れた・見通せなくなった（壁の向こうへ回られて届かない）・GiveUp 秒のあいだ
--   攻撃が届く距離に入れなかったときだけ選び直す（毎回取り替えてうろつかない）。GiveUp で替えるときは、その相手を外して選ぶ。
--   続けている相手を替えるのは、ほかには上の応戦で外れるときだけ（斬り合いの組は外さない）
-- - 選べる相手が残っていない個体は、もう狙われている相手に加勢する（kaseiErabu。#645。本人 2026-12-25「余ってるやつもターゲット
--   持って1対多で戦って多い方が有利な方にしてほしい」）。1体の相手に、斬り合いの相手と加勢（とプレイヤー）を合わせて KaseiPerAite まで。
--   加勢は斬り合いの組とは別に持ち、組を選ぶときの狙われている数に入れない。空いた相手が出たら、次の判断で組へ移る
--
-- 攻撃（todoku・damage・strengthOf・saishoOf・kireru）
-- - 攻撃は、相手までの水平の距離が攻撃の届く距離（下忍の AttackRange）以内で、間に壁が無く、攻撃の間隔
--   （AttackInterval と乱数の秒数）が空いたときだけ当てる。1回のダメージは Damage に、Zensen 節の軍の強さ（strengthOf）と、
--   交戦の押す力と同じ支配エリア・士気の差の倍率と、控えの倍率（hikaeBai。#645）を掛けたもの
-- - 相手を選び直した個体の最初の攻撃は、攻撃が届く距離に入ってから間隔の中のばらけた時刻にする（個体がそろって振らないように）。
--   相手を替えても、前に斬りを始めてから AttackInterval 秒は空ける（saishoOf。#89 の PM判断 2026-10-21「攻撃間隔を満たした攻撃で
--   損害を確定する」。前は選び直すと前の斬りを数えず、相手を倒した・応戦で外れた個体が、届くところの次の相手を前の斬りから
--   0.75 秒で斬れた）
-- - 前に斬りを始めた時刻は体ごとに1つで、プレイヤーへの攻撃・個体戦・単騎の上忍への斬りかかりのどれで斬っても進める。
--   相手の種類を切り替えても、次の斬りはその時刻から次の攻撃の間隔（プレイヤーへは下忍の AttackCooldown（kireru）、個体戦と
--   斬りかかりは AttackInterval（saishoOf））を空ける（#89 の PM判断 2026-10-28 17:45「同じ兵の攻撃間隔をモード切替でも維持」。
--   前はプレイヤーへの攻撃と個体戦で別の時刻を持っていたので、交戦中の敵軍の個体は、個体戦の相手を斬った直後に近づいた
--   プレイヤーを前の斬りから 0.5 秒で、プレイヤーを斬った直後にプレイヤーが離れると個体戦の相手を 0.75 秒で斬れた）
-- - 当たった体には、のけぞりの攻撃（通常の当たり）の反応を足す。飛んでいる・倒れている・起き上がる体には足さず、ダメージだけに
--   する（hannoSuru。空中で浮かせ直さない）。下忍どうしの個体戦（EnemyService.hitByKotai）と同じ決まりを、単騎の上忍の個体への
--   斬りかかり（JoninKotaiService）にも使う（#99 の PM判断 2026-10-28）
-- - 軍の強さの倍率は、近くで斬り合う個体どうしの1撃と、交戦の計算で別に持つ（#89 の PM判断 2026-10-22 09:45）。個体どうしの
--   1撃は Zensen 節の GunStrength（両軍 1）、交戦の計算（遠くの交戦と、近くの交戦の出ていない兵どうし）は
--   Kosen 節の GunStrength（味方軍 0.9）。味方軍 0.9 を1撃に掛けると、体力 30 の下忍を倒す回数が 10 回と 12 回に開き、
--   同じ条件の1対1の勝ち負けがほぼ決まるため

local Config = require("./Config")
local Gun = require("./Gun")
local HeitanSetsudan = require("./HeitanSetsudan")
local Kosen = require("./Kosen")

export type Params = Config.ZensenSection

export type Point = { x: number, z: number }

-- 攻める相手の候補（交戦の相手の部隊の出ている個体）。id は個体の名前
export type Kouho = { id: string, x: number, z: number }

-- 2点の間に壁が無いか（通れる範囲の中だけを通るか）。道の障壁を置いていなければ nil を渡す（いつも見通せる）
export type Mitooshi = (ax: number, az: number, bx: number, bz: number) -> boolean

-- 交戦する部隊の片側の、出ている個体の数と、そのうち個体戦の相手を持つ数（加勢する個体も数える。#645）
export type Kotai = { deteiru: number, kirikomi: number }

-- 1撃を受ける体の反応の状態（Combat/Hanno の Kind）。反応の最中でなければ nil
export type HannoKind = "Flinch" | "Air" | "Down" | "GetUp"

-- 交戦の計算の損害で倒れさせる個体の候補（部隊の、個体戦の相手を持たない生きている個体）。health・maxHealth は今の体力と
-- 上限、player はプレイヤーを狙っているか、distance は交戦の相手の部隊の位置までの水平の距離
export type Taoresaseru = { id: string, health: number, maxHealth: number, player: boolean, distance: number }

-- 交戦の組の片側の計算の結果
export type SideResult = {
	-- 計算後の兵数（0 以上の整数）
	heisu: number,
	-- 次の計算へ持ち越す計算の担当の損害の端数
	fraction: number,
	-- この計算で減った兵数（交戦の計算の損害）
	loss: number,
	-- loss のうち、出ていない兵で受けきれずに出ている個体（相手を持たない個体）が受ける数。倒れさせる個体の数
	kotai: number,
	-- 計算の前の計算の担当の兵数
	tanto: number,
}

export type Result = {
	a: SideResult,
	b: SideResult,
	-- どちらかの部隊の兵数が 0 か
	settled: boolean,
	winner: Kosen.Winner?,
}

local Kotaisen = {}

local function distanceOf(a: Point, b: Point): number
	local dx, dz = b.x - a.x, b.z - a.z
	return math.sqrt(dx * dx + dz * dz)
end

local function sees(mitooshi: Mitooshi?, a: Point, b: Point): boolean
	return mitooshi == nil or mitooshi(a.x, a.z, b.x, b.z)
end

-- 今の相手を続けるか。aite は今の相手の位置（倒れた・消えたなら nil）、machi は選んでから（最後に攻撃が届く距離に
-- 入ってから）の秒数。倒れた・消えた・KeepRange より離れた・見通せない・GiveUp 秒を過ぎたら false
function Kotaisen.tsuzukeru(jibun: Point, aite: Point?, machi: number, mitooshi: Mitooshi?, params: Params?): boolean
	local p = params or Config.Zensen
	if not aite then
		return false
	end
	if distanceOf(jibun, aite) > p.KeepRange or machi > p.GiveUp then
		return false
	end
	return sees(mitooshi, jibun, aite)
end

-- 攻める相手を選び、その ID と、選んだ相手がもうほかの個体に MaxPerAite 体まで狙われているか（応戦で取り返すか）を返す
-- （いなければ nil, false）。nerawareta は候補の ID ごとの、ほかの個体に狙われている数、mukau は自分を狙っている候補の ID、
-- nozoku は外す相手の ID（GiveUp で替えるとき）。SearchRange 以内で見通せる候補のうち、自分を狙っている候補を先に（狙われている
-- 数が MaxPerAite 未満の候補を先に、近い順）、ほかは狙われている数が MaxPerAite 未満の候補の近い順（同じなら ID の順）に選ぶ。
-- 自分を狙っている候補は、ほかの個体がもう MaxPerAite 体まで狙っていても選ぶ（応戦。#89 の PM判断 2026-10-22 13:45）。
-- 2つ目の戻り値が true なら、呼ぶ側はその候補を狙うほかの個体を1体（hazusu）外して、1体の相手を狙う数を MaxPerAite に保つ
-- （数の少ない側の個体に2体ずつ付いて、数の少ない側だけが個体戦で倒れ続けないように）。見通せるかは順に、見つかるまでだけ確かめる
function Kotaisen.erabu(
	jibun: Point,
	kouho: { Kouho },
	nerawareta: { [string]: number },
	mukau: { [string]: boolean }?,
	mitooshi: Mitooshi?,
	params: Params?,
	nozoku: string?
): (string?, boolean)
	local p = params or Config.Zensen
	type Entry = { item: Kouho, mutual: boolean, full: boolean, distance: number }
	local order: { Entry } = {}
	for _, item in kouho do
		if item.id ~= nozoku then
			local distance = distanceOf(jibun, item)
			local mutual = mukau ~= nil and mukau[item.id] == true
			local full = (nerawareta[item.id] or 0) >= p.MaxPerAite
			if distance <= p.SearchRange and (mutual or not full) then
				table.insert(order, { item = item, mutual = mutual, full = full, distance = distance })
			end
		end
	end
	table.sort(order, function(a: Entry, b: Entry): boolean
		if a.mutual ~= b.mutual then
			return a.mutual
		elseif a.full ~= b.full then
			return not a.full
		elseif a.distance ~= b.distance then
			return a.distance < b.distance
		end
		return a.item.id < b.item.id
	end)
	for _, entry in order do
		if sees(mitooshi, jibun, entry.item) then
			return entry.item.id, entry.full
		end
	end
	return nil, false
end

-- 応戦で取り返す相手 aite を狙っているほかの個体 nerau（自分を除く。どれも片側だけで狙っている）から、相手を外す1体を選び、
-- その ID を返す（いなければ nil）。相手から一番遠い個体（同じなら ID の順）。近くで斬っている個体は残す
function Kotaisen.hazusu(aite: Point, nerau: { Kouho }): string?
	local best: Kouho? = nil
	local bestDistance = -math.huge
	for _, item in nerau do
		local distance = distanceOf(aite, item)
		if best == nil or distance > bestDistance or (distance == bestDistance and item.id < best.id) then
			best = item
			bestDistance = distance
		end
	end
	return if best then best.id else nil
end

-- 加勢する相手（もうほかの個体に狙われている相手）を選び、その ID を返す（いなければ nil）。nerawareta は候補の ID ごとの、
-- 斬り合いの相手・加勢・プレイヤーを合わせた狙われている数。KaseiPerAite 未満で、SearchRange 以内で見通せる候補のうち、距離に
-- 狙われている数 × KaseiOmomi を足した値の小さい順（同じなら ID の順）。近くの相手に、少ない所から付く
function Kotaisen.kaseiErabu(
	jibun: Point,
	kouho: { Kouho },
	nerawareta: { [string]: number },
	mitooshi: Mitooshi?,
	params: Params?,
	nozoku: string?
): string?
	local p = params or Config.Zensen
	type Entry = { item: Kouho, omosa: number }
	local order: { Entry } = {}
	for _, item in kouho do
		local kazu = nerawareta[item.id] or 0
		if item.id ~= nozoku and kazu < p.KaseiPerAite then
			local distance = distanceOf(jibun, item)
			if distance <= p.SearchRange then
				table.insert(order, { item = item, omosa = distance + kazu * p.KaseiOmomi })
			end
		end
	end
	table.sort(order, function(a: Entry, b: Entry): boolean
		if a.omosa ~= b.omosa then
			return a.omosa < b.omosa
		end
		return a.item.id < b.item.id
	end)
	for _, entry in order do
		if sees(mitooshi, jibun, entry.item) then
			return entry.item.id
		end
	end
	return nil
end

-- 相手に攻撃が届くか（水平の距離が range 以内で、間に壁が無い）
function Kotaisen.todoku(jibun: Point, aite: Point, range: number, mitooshi: Mitooshi?): boolean
	return distanceOf(jibun, aite) <= range and sees(mitooshi, jibun, aite)
end

-- 相手を選び直した個体（個体戦の相手か、単騎の上忍の個体へ斬りかかる個体。EnemyService）が、相手に攻撃が届く距離へ入った
-- 時刻 now の、最初の攻撃の時刻。間隔の中のばらけた時刻（now から AttackInterval + AttackRandom 秒までの、u の割合の時刻。u は
-- 0〜1 の乱数）にする。前に斬りを始めた時刻 mae（プレイヤーへの攻撃・個体戦・単騎の上忍への斬りかかりで1つ。まだ斬っていなければ
-- nil）があれば、そこから AttackInterval 秒より早めない（相手を替えるたびに・プレイヤーから戻るたびに攻撃の間隔を縮めない）。
-- hayasa は間隔を割る攻撃の速さ（兵站切断の個体。#101 の HeitanSetsudan.hayasaOf。省くと 1）
function Kotaisen.saishoOf(now: number, mae: number?, u: number, params: Params?, hayasa: number?): number
	local p = params or Config.Zensen
	local h = hayasa or 1
	local at = now + math.clamp(u, 0, 1) * (p.AttackInterval + p.AttackRandom) / h
	if mae then
		at = math.max(at, mae + p.AttackInterval / h)
	end
	return at
end

-- 時刻 now に次の斬りを始められるか。前に斬りを始めた時刻 mae（saishoOf と同じ、相手の種類によらない体ごとの1つ。まだ斬って
-- いなければ nil）から kankaku 秒たっていれば true。EnemyService がプレイヤーへの攻撃の前に、kankaku に体の AttackCooldown
-- （下忍は Genin 節の値）を渡して確かめる（個体戦の相手を斬った直後に近づいたプレイヤーへも、間隔を空けてから斬る。#89 の
-- PM判断 2026-10-28 17:45）
function Kotaisen.kireru(now: number, mae: number?, kankaku: number): boolean
	return mae == nil or now - mae >= kankaku
end

-- 個体の1撃（下忍の個体の斬り）を受けた、反応の状態 kind の体に、のけぞりの攻撃の反応を足すか。立っているか、のけぞりの
-- 最中なら足す（押し戻す）。飛んでいる・倒れている・起き上がる体には足さず、ダメージだけにする（今の軌道のまま落ち、倒れた
-- ままでいる。#99 の PM判断 2026-10-28「下忍の通常斬りを受けた単騎上忍も、空中・ダウン・起き上がり中は反応を追加せずダメージのみ」）
function Kotaisen.hannoSuru(kind: HannoKind?): boolean
	return kind == nil or kind == "Flinch"
end

-- 個体どうしの1撃に掛ける、軍 gun の強さの倍率（Zensen 節の GunStrength）。交戦の計算の軍の強さ（Kosen 節の
-- GunStrength）とは別に持つ。damage に渡す side の strength はこれにする
function Kotaisen.strengthOf(gun: Gun.Gun, params: Params?): number
	local p = params or Config.Zensen
	return p.GunStrength[gun] or 1
end

-- 体力 maxHealth の個体を倒すのに要る、1撃 damage の攻撃の回数（端数は切り上げ。damage が 0 以下なら math.huge）
function Kotaisen.kaisuOf(damage: number, maxHealth: number): number
	if damage <= 0 then
		return math.huge
	end
	-- 3 × 10 = 30 のように割り切れる値を、小数の誤差で1回多く数えない
	return math.max(math.ceil(maxHealth / damage - 1e-9), 1)
end

-- side の個体が opponent の個体に与える1回の攻撃のダメージ。Damage に、side の軍の強さ（strengthOf で決めた strength）と、
-- 交戦の押す力と同じ支配エリア・士気の差の倍率と、兵站切断の攻撃の倍率（#101。HeitanSetsudan.kogekiOf）を掛ける（兵数は使わない）
function Kotaisen.damage(side: Kosen.Side, opponent: Kosen.Side, params: Params?, kosenParams: Kosen.Params?): number
	local p = params or Config.Zensen
	return p.Damage
		* (side.strength or 1)
		* (side.shihaiArea or 1)
		* HeitanSetsudan.kogekiOf(side.setsudan == true)
		* Kosen.shikiHosei(side.shiki, opponent.shiki, kosenParams)
end

-- 個体の1撃の倍率を決めるのに使う、部隊の片側の兵数と、そのうち出ている個体の数
export type HikaeSide = {
	heisu: number,
	deteiru: number,
}

-- 部隊 side の個体が相手の部隊 aite の個体に当てる1撃の倍率（1〜HikaeKogekiMax。#645）。出せる個体の数には枠があり（味方軍は特に
-- 少ない）、見えている数だけで戦わせると、兵数が同じでも見えている数の多い軍が勝つ。1 秒あたりの損害の比が、交戦の計算で押す
-- 人数（Kosen.osuNinzu）の比になるように、見えている数の足りない側の1撃を上げる。どちらも計算より遅ければ、計算の早さまで
-- 上げる。斬り合えるのは、相手 1 体に KaseiPerAite 体まで
function Kotaisen.hikaeBai(side: HikaeSide, aite: HikaeSide, params: Params?, kosenParams: Kosen.Params?): number
	local p = params or Config.Zensen
	local k = kosenParams or Config.Kosen
	-- 押す人数 1 人あたりの、個体が 1 秒に倒す数（攻撃の間隔は平均）
	local ittai = p.Damage / (p.AttackInterval + p.AttackRandom / 2) / Config.Genin.MaxHealth
	local function hayasaOf(a: HikaeSide, b: HikaeSide): number
		local osu = Kosen.osuNinzu(a.heisu, k)
		return if osu > 0 then math.min(a.deteiru, b.deteiru * p.KaseiPerAite) * ittai / osu else 0
	end
	local hayasa = hayasaOf(side, aite)
	if hayasa <= 0 then
		return 1
	end
	return math.clamp(math.max(hayasaOf(aite, side), k.LossRate) / hayasa, 1, math.max(p.HikaeKogekiMax, 1))
end

-- 体力 health（上限 maxHealth）の個体が受けているダメージの割合（0〜1。満タンなら 0、倒れている・上限が 0 以下なら 0）。
-- 出ている個体を部隊へ戻すときと、計算の損害で倒れさせるときに、計算の端数へ足す分
function Kotaisen.hidanOf(health: number, maxHealth: number): number
	if health <= 0 or maxHealth <= 0 then
		return 0
	end
	return math.clamp(1 - health / maxHealth, 0, 1)
end

-- 交戦の計算の損害のうち、出ていない兵で受けきれずに出ている個体が受ける count 人分（step の kotai）を、候補 kouho から選ぶ
-- （足りなければいる分だけ）。プレイヤーを狙っていない個体を先に、体力の多い順（満ちた個体から。出ていない兵が満ちた兵1人
-- ずつ損害を受けるのと同じ）、同じなら相手の部隊に近い順、ID の順。選んだ個体の ID と、選んだ個体が受けていたダメージの
-- 割合の和を返す。和は計算の端数に足す（計算の損害1人は満ちた兵1人分なので、傷んだ個体が倒れて余った分を残りの兵へ
-- 引き継ぎ、受けていたダメージを消さない）。引数の表は書き換えない
function Kotaisen.taoresaseru(kouho: { Taoresaseru }, count: number): ({ string }, number)
	-- 体力の残りの割合（上限が 0 以下なら 0）
	local function nokori(item: Taoresaseru): number
		return if item.maxHealth > 0 then math.clamp(item.health / item.maxHealth, 0, 1) else 0
	end
	local order = table.clone(kouho)
	table.sort(order, function(a: Taoresaseru, b: Taoresaseru): boolean
		if a.player ~= b.player then
			return not a.player
		end
		local ha, hb = nokori(a), nokori(b)
		if ha ~= hb then
			return ha > hb
		elseif a.distance ~= b.distance then
			return a.distance < b.distance
		end
		return a.id < b.id
	end)
	local ids: { string } = {}
	local hidan = 0
	for index = 1, math.min(math.max(math.floor(count), 0), #order) do
		local item = order[index]
		table.insert(ids, item.id)
		hidan += Kotaisen.hidanOf(item.health, item.maxHealth)
	end
	return ids, hidan
end

-- 兵数 heisu の部隊の、出ている個体の数と個体戦の相手を持つ数を、兵数と出ている数を超えない整数にそろえる
local function clampKotai(heisu: number, kotai: Kotai?): (number, number)
	if not kotai then
		return 0, 0
	end
	local deteiru = math.clamp(math.floor(kotai.deteiru), 0, heisu)
	return deteiru, math.clamp(math.floor(kotai.kirikomi), 0, deteiru)
end

-- 兵数 heisu の部隊の、出ている個体の数
function Kotaisen.deteiruOf(heisu: number, kotai: Kotai?): number
	return (clampKotai(math.max(math.floor(heisu), 0), kotai))
end

-- 兵数 heisu の部隊の、計算の担当の兵数（兵数から個体戦の相手を持つ個体の数を引いた数）。mieru（交戦の相手の部隊のどれかに出ている
-- 個体がいる）なら、出ている個体の全部を引いた数（#644）
function Kotaisen.tantoOf(heisu: number, kotai: Kotai?, mieru: boolean?): number
	local whole = math.max(math.floor(heisu), 0)
	local deteiru, kirikomi = clampKotai(whole, kotai)
	return whole - (if mieru then deteiru else kirikomi)
end

-- 同時に交戦する部隊 sides（部隊 ID から引く）を、組 kumi で dt 秒進める（上の「受け持ちの分け方」の senjoStep）。kotai は部隊 ID
-- から引く、出ている個体の数と、そのうち個体戦の相手を持つ数（無い部隊は 0）。部隊ごとに、計算後の兵数・端数・計算の損害・
-- そのうち出ている個体が受ける数・計算の前の計算の担当の兵数を返す（SideResult）。決着は呼ぶ側が兵数で決める。引数の表は書き換えない。
-- 組の相手の部隊のどれかに出ている個体がいる部隊は、出ている個体の全部を計算の担当から除く（#644）
function Kotaisen.senjoStep(
	sides: { [string]: Kosen.Side },
	kotai: { [string]: Kotai },
	kumi: { Kosen.Pair },
	dt: number,
	params: Kosen.Params?
): { [string]: SideResult }
	local tantoSides: { [string]: Kosen.Side } = {}
	type Mae = { heisu: number, deteiru: number, tanto: number }
	local mae: { [string]: Mae } = {}
	-- 相手の部隊に出ている個体がいる部隊
	local mieru: { [string]: boolean } = {}
	for _, pair in kumi do
		for id, aiteId in { [pair.a] = pair.b, [pair.b] = pair.a } do
			local aite = sides[aiteId]
			if aite and Kotaisen.deteiruOf(aite.heisu, kotai[aiteId]) > 0 then
				mieru[id] = true
			end
		end
	end
	for id, side in sides do
		local heisu = math.max(math.floor(side.heisu), 0)
		local tanto = Kotaisen.tantoOf(heisu, kotai[id], mieru[id])
		local copy = table.clone(side)
		copy.heisu = tanto
		copy.kirikomi = tanto < heisu
		tantoSides[id] = copy
		mae[id] = { heisu = heisu, deteiru = Kotaisen.deteiruOf(heisu, kotai[id]), tanto = tanto }
	end
	-- 計算の担当が 0 の部隊の組は、Kosen.senjoStep が押す力を分けない（兵数 1 以上の組だけを数える）ので計算に入らない
	local calc = Kosen.senjoStep(tantoSides, kumi, dt, params)
	local result: { [string]: SideResult } = {}
	for id, before in mae do
		local item = calc[id]
		result[id] = {
			heisu = before.heisu - item.loss,
			fraction = item.fraction,
			loss = item.loss,
			-- 出ていない兵から先に受ける
			kotai = math.max(item.loss - (before.heisu - before.deteiru), 0),
			tanto = before.tanto,
		}
	end
	return result
end

-- 交戦の組 a・b を dt 秒進める（上の「受け持ちの分け方」）。kotaiA・kotaiB は出ている個体の数と、そのうち個体戦の
-- 相手を持つ数（省くと 0）。引数の表は書き換えない
function Kotaisen.step(
	a: Kosen.Side,
	b: Kosen.Side,
	kotaiA: Kotai?,
	kotaiB: Kotai?,
	dt: number,
	params: Kosen.Params?
): Result
	local heisuA = math.max(math.floor(a.heisu), 0)
	local heisuB = math.max(math.floor(b.heisu), 0)
	local deteiruA, kirikomiA = clampKotai(heisuA, kotaiA)
	local deteiruB, kirikomiB = clampKotai(heisuB, kotaiB)
	local tantoA, tantoB = heisuA - kirikomiA, heisuB - kirikomiB
	local lossA, lossB = 0, 0
	local fractionA, fractionB = a.fraction or 0, b.fraction or 0
	if tantoA > 0 and tantoB > 0 then
		local sideA = table.clone(a)
		local sideB = table.clone(b)
		sideA.heisu = tantoA
		sideB.heisu = tantoB
		sideA.kirikomi = kirikomiA > 0
		sideB.kirikomi = kirikomiB > 0
		local result = Kosen.step(sideA, sideB, dt, params)
		lossA, lossB = result.a.loss, result.b.loss
		fractionA, fractionB = result.a.fraction, result.b.fraction
	end
	local afterA, afterB = heisuA - lossA, heisuB - lossB
	local winner: Kosen.Winner? = nil
	if afterA == 0 and afterB == 0 then
		winner = "Draw"
	elseif afterB == 0 then
		winner = "A"
	elseif afterA == 0 then
		winner = "B"
	end
	return {
		a = {
			heisu = afterA,
			fraction = fractionA,
			loss = lossA,
			-- 出ていない兵から先に受ける
			kotai = math.max(lossA - (heisuA - deteiruA), 0),
			tanto = tantoA,
		},
		b = {
			heisu = afterB,
			fraction = fractionB,
			loss = lossB,
			kotai = math.max(lossB - (heisuB - deteiruB), 0),
			tanto = tantoB,
		},
		settled = winner ~= nil,
		winner = winner,
	}
end

return Kotaisen
