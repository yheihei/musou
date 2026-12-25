--!strict
-- 単騎の交戦（#181 の PM判断 2026-10-22 18:42「兵力が尽きた生存将は戦い続ける」）。率いる兵の無い上忍（突撃と突破。
-- Gundan.luau の状態から GundanService が決め、JoninService が戦わせる）が、近くの相手の部隊と戦うときの損害と、戦う相手の選び方。
-- Roblox の API は使わない。値は Config.luau の Tanki 節と、Kosen・Genin・Stats 節にある。
--
-- - 上忍が部隊に与える損害（1秒あたりの兵数）は、Tanki 節の Power を技の倍率にした与ダメージ（Stats.damage。下忍は防御を
--   持たないので防御 0）を下忍の体力（Genin 節の MaxHealth）で割り、士気の差の補正（Kosen.shikiHosei）を掛けたもの
-- - 部隊が上忍に与えるダメージ（1秒あたりの体力）は、部隊の押す力（Kosen.push。前線幅・控えの重み・軍の強さ・支配エリア・
--   士気の差）が部隊どうしの交戦で与える損害（Kosen 節の LossRate。兵数）を、下忍の体力で上忍の体力に直し、上忍の防御で
--   軽減したもの（Stats.damage と同じ軽減。与ダメージの下限は付けない）。兵を持たない上忍が兵より速く倒れも長く残りもしないよう、
--   部隊どうしの交戦と同じ速さで削る
-- - 同じ間隔に部隊が削る相手（部隊どうしの交戦の相手の部隊と、その部隊を選んだ単騎の上忍・伏兵の追撃で加勢する将）がいくつも
--   あれば、部隊の押す力を相手の数で等しく分けて、将1人へはその1つ分だけ向ける（hidanRate・step・kaseiDamage の wariai。分け方は
--   Kosen.wariaiOf、数えるのは TankiSenjo.step と JoninService。#102 の PM判断 2026-10-28 11:45「同じ部隊の同じ時間分の攻撃能力を
--   複製しない」）。前は同じ部隊が2人の将をどちらも満額で削り、部隊どうしの交戦の相手を押しながら将も満額で削った。部隊1つ対
--   将1人は今までと同じ値。将の攻撃は選んだ相手へだけ向くので分けない
-- - 部隊が上忍を削る押す力は、個体戦の担当を除いた兵から求める（部隊どうしの交戦の計算は、相手に出ている個体がいれば見えている兵を
--   全部除くので、数え方が違う。#644。hidanRate・step・kaseiDamage。#102 の PM判断
--   2026-10-28 13:45「実際に個体戦を担当する兵だけを除外」）。部隊の兵のうち、出ている下忍の個体で個体戦の相手を持つか、加勢するか（#645）、
--   単騎の上忍の個体へ斬りかかる兵（個体戦の担当。Kosen.Side の kirikomi。呼ぶ側の JoninService が ButaiService.kirikomiOf で渡す）は、ほかの
--   相手と実際に斬り合っているので入れない。出ているだけの個体は除かない。前は全兵数で求め、個体どうしで斬り合う兵も別の将を
--   削る力に満額で入った。個体戦が無ければ今までと同じ値で、全兵が個体戦なら 0。担当は間隔ごとに引き直すので、個体戦が終われば
--   次の間隔で戻る。上忍が部隊に与える損害と、その上限（全兵数）は変えない（損害は出ていない兵から先に受けるので、刻みで兵が
--   減っても個体戦の担当の数はそのまま）
-- - 兵数は整数で持ち、1人に満たない損害は端数として次の計算へ持ち越す（Kosen.step と同じ）。体力は 0 で止める。
--   長い経過時間は Kosen 節の MaxStep 秒ずつ刻み、減った兵数を次の刻みの押す力に反映する
-- - 戦う相手は、交戦の距離（Kosen 節の StartDistance）以内で一番近い相手（同じ距離なら部隊を先に、次に ID の順）。間を落石の岩の
--   並びが隔てる相手は選ばない（#114 の PM判断 2026-10-24 15:45。岩越しに戦わず、もう戦っていた相手との間に岩が来たら次の間隔で
--   戦うのをやめる。Rakuseki.yokogiru）。道の障壁を置いている間は、間を壁（落石地点の狭めの岩を含む）が隔てる相手も選ばない
--   （#114 の PM判断 2026-10-27 15:48「伏兵部隊と単騎将の間が既存の岩または道の障壁の壁で隔てられている間は、データ上も壁越しに
--   将を削らない」。見方は呼ぶ側が渡す関数 kabe。相手の部隊・単騎の上忍のどれも同じに見る）。隔てて選ばなかった相手は aiteOf の
--   2つ目の値（窓口の DumpJonin）
-- - きっかけの敵将を追う伏兵部隊（#113 の PM判断 2026-10-24 00:40）がデータの上で将を攻めるのも、交戦の距離の内で、間を岩の並びも
--   壁も隔てないときだけ（tsuigekiSemeOf。#114 の PM判断 2026-10-27 15:48。隔てが無くなれば次の間隔で今までどおり攻める）。
--   隔てるものは saegiriOf（岩なら Iwa、壁なら Kabe）
-- - 単騎の上忍同士は、上忍同士の戦いの与ダメージ（Kosen.joninDamage）で、選んだ相手へ片方向に1回ずつ攻める。上忍ごとに相手を
--   選んで1回の間隔を戦わせるのは TankiSenjo.step（#102 の PM判断 2026-10-28 09:45 の4。部隊と戦っている上忍も相手の単騎の上忍に
--   攻められ、反撃しない。互いに選び合えば Kosen.joninStep と同じ値）
-- - 個体として出ている単騎の上忍も、データの上で戦う。個体が実際に戦う間（型で狙う相手を持つか、相手の軍の下忍の個体に
--   斬りかかられている間）だけは個体の戦いに任せ、データの上では戦わない（fightsInData。同じ上忍・同じ兵を個体とデータで
--   二重に戦わせない。両軍同じ）。データの上で戦う間、個体は相手の位置から決めた距離まで近づいて止まる（chikazukuIchi。
--   動かすのは JoninKotaiService）
--
-- 見えている所の斬り合い（#102 の PM判断 2026-10-23 13:45「近くに実体のある将と兵が互いを攻撃できる形へ」。両軍同じ）
-- - 単騎の上忍の個体は、相手の軍の下忍の個体を型で狙って当てる（JoninKotaiService。敵軍の上忍は出撃メンバーも狙う）。当たった
--   個体は倒れたときに部隊の兵数を1減らす（ほかの倒れ方と同じ。帳簿は1回だけ減る）
-- - 相手の軍の下忍の個体は、個体戦の相手もプレイヤーも持たなければ、Zensen 節の SearchRange 以内で見通せる単騎の上忍の個体へ
--   斬りかかる（semeOf。動かすのは EnemyService）。1人の上忍へ同時に斬りかかるのは Kogekisha 体まで。選んだ上忍は、倒れた・
--   消えた・KeepRange より離れた・見通せなくなった・GiveUp 秒のあいだ攻撃が届く距離に入れなかったときだけ選び直す
--   （個体戦の相手と同じ。Kotaisen.tsuzukeru）。1撃の威力は個体どうしの1撃（Kotaisen.damage）に SemeBairitsu を掛けたもの
--   （semeDamage。上忍の型に飛ばされ倒されて当たる数が少ないので、倒すまでに失う兵の数をデータの戦いとそろえる）で、上忍の
--   防御で軽減する（JoninService.damage）
-- - 個体の部隊が将を追っている（伏兵の追撃。#113 の PM判断 2026-10-24 朝「画面内の伏兵個体の接近・斬りかかり」）なら、その将の
--   Kogekisha 体の枠へほかの個体より先に入る（ほかの部隊の個体が先に枠を埋めて斬り続けていても、追う伏兵の個体が近くに来たら
--   入れ替わる。選べる距離・見通し・続ける決まりはほかの個体と同じ）。枠に入った個体は、続けられる間は個体戦の相手を新しく持たない
--   （semeKotei。自分から選ばず、相手の部隊の個体に狙われても応戦の組にしない。将が拠点の中にいても、寄る途中で守備の個体との
--   個体戦へ移って将を斬らなくならないように。#113 の 2026-10-24 の Studio で、枠の 4 体が 6 秒後には 0 体になった）。相手の個体が
--   その個体を斬るのは今までどおり
-- - 将を追う部隊の個体は、個体戦の相手を持っていても（kosen）、追う将の枠に空きがあればその空きへ入る（呼ぶ側が個体戦の組を外す。
--   #113 の 2026-10-24 18 時台の Studio で、枠の 4 体が倒れた後、残りの伏兵の個体が全員将のいる拠点の守備の個体と個体戦の組を
--   持っていて、枠が空いたまま斬りかかる個体が 0 体になり、将の体力が止まった）。続ける個体と、個体戦の相手を持たない追う個体と、
--   ほかの部隊の続ける個体で枠が埋まっている間は、今の個体戦を続ける。追う将でない将の枠には入らない
-- - 個体の軍を止める落石の岩の並びを、個体と将を結ぶ線分が横切るなら、その将へは斬りかからない（semeOf の iwa。Rakuseki.mitooshiOf。
--   #114 の PM判断 2026-10-24 15:45・17:45「岩を挟んだまま相互ダメージを継続しない」。前は岩の向こうの将を選んだ個体が岩の面まで
--   寄って、攻撃が届かないまま立ち止まりえた）。斬りかかっている将との間に岩が来たら続けず、次の判断で岩のこちら側の将から選び直す。
--   データの上の戦いの相手（aiteOf の iwa）と同じ岩を見る
-- - 斬りかかっている個体は、部隊どうしの交戦の計算にも、ほかの単騎の上忍をデータの上で削る力（hidanRate の kirikomi）にも入れない
--   （個体戦の相手を持つ個体と同じ。同じ兵を二重に数えない）

local Config = require("./Config")
local Gun = require("./Gun")
local Kosen = require("./Kosen")
local Kotaisen = require("./Kotaisen")
local Rakuseki = require("./Rakuseki")
local Stats = require("./Stats")

export type Params = Config.TankiSection

-- 単騎の上忍の側。士気は率いる部隊が無いので、呼ぶ側が軍全体の士気を渡す
export type JoninSide = Kosen.JoninSide

export type Result = {
	-- 計算後の上忍の体力（0 以上）
	health: number,
	-- 計算後の部隊の兵数（整数、0 以上）と、次の計算へ持ち越す損害の端数
	heisu: number,
	fraction: number,
	-- この計算で部隊から減った兵数と、上忍が失った体力
	loss: number,
	damage: number,
}

-- 戦う相手の候補。kind は相手の部隊（Butai）か単騎の上忍（Jonin）
export type Aite = {
	kind: "Butai" | "Jonin",
	id: string,
	position: { x: number, z: number },
}

-- 2点の間を見通せるかを確かめる関数（道の障壁の壁が無いか。Rakuseki.Mitooshi と同じ形）
export type Mitooshi = Rakuseki.Mitooshi

-- 2点の間を隔てるもの。Iwa は落石の岩の並び、Kabe は道の障壁の壁（落石地点の狭めの岩を含む）
export type Saegiri = Rakuseki.Saegiri

-- 戦う相手を選ぶとき（aiteOf）に、交戦の距離の内にいるのに間を隔てられて選ばなかった候補と、隔てたもの
export type Saegirare = {
	kind: "Butai" | "Jonin",
	id: string,
	saegirare: Saegiri,
}

-- 単騎の上忍の個体へ斬りかかれる下忍の個体（semeOf）。id は個体の名前、ima は今斬りかかっている上忍のキャラクター ID、machi は
-- その上忍を選んでから（最後に攻撃が届く距離に入ってから）の秒数、tsuigeki は個体の部隊が追っている将のキャラクター ID（伏兵の
-- 追撃。#113）、kosen は個体戦の相手を持つか（true なら ima を見ず、追う将の枠の空きにだけ入る。#113）
export type SemeKotai = {
	id: string,
	gun: Gun.Gun,
	x: number,
	z: number,
	ima: string?,
	machi: number,
	tsuigeki: string?,
	kosen: boolean?,
	-- 個体の部隊 ID（的の eraberu に渡す。#564）
	butai: string?,
}

-- 斬りかかられる単騎の上忍の個体（semeOf）。id はキャラクター ID
export type SemeMato = {
	id: string,
	gun: Gun.Gun,
	x: number,
	z: number,
	-- この上忍へ同時に斬りかかる数の上限（省くと Kogekisha。Kogekisha より多くはしない）。部隊を率いる敵軍の将への
	-- 近くの味方の加勢（#102。Engun 節の HeiWaku）に使う
	waku: number?,
	-- この的へ斬りかかってよい個体か（個体の部隊 ID を受ける。#564 の壊せる物は、壊しに来る隊の個体だけ）。省くと誰でも
	eraberu: ((butai: string?) -> boolean)?,
}

local Tanki = {}

-- 上忍 jonin が部隊 butai に与える 1 秒あたりの損害（兵数）
function Tanki.gekihaRate(jonin: JoninSide, butai: Kosen.Side, params: Params?): number
	local p = params or Config.Tanki
	return Stats.damage(p.Power, jonin.attack, 0) / Config.Genin.MaxHealth * Kosen.shikiHosei(jonin.shiki, butai.shiki)
end

-- 部隊 butai の兵のうち、個体戦の担当の兵の数（Kosen.Side の kirikomi を、0 から兵数までの整数にそろえる。無ければ 0）
function Tanki.kirikomiOf(butai: Kosen.Side): number
	return math.clamp(math.floor(butai.kirikomi or 0), 0, math.max(math.floor(butai.heisu), 0))
end

-- 部隊 butai が上忍 jonin に与える 1 秒あたりのダメージ（体力）。押す力は、兵数から個体戦の担当（kirikomiOf）を除いた計算の担当で
-- 求める（#102 の PM判断 2026-10-28 13:45。全兵が個体戦なら 0）。wariai は部隊の押す力のうちこの上忍へ向ける割合
-- （Kosen.wariaiOf の2つ目。部隊がほかの相手も削っているとき。省くと 1）
function Tanki.hidanRate(jonin: JoninSide, butai: Kosen.Side, wariai: number?): number
	local stats = Config.Stats
	local kirikomi = Tanki.kirikomiOf(butai)
	local tanto = butai
	if kirikomi > 0 then
		tanto = table.clone(butai)
		tanto.heisu = math.max(butai.heisu, 0) - kirikomi
	end
	local push = Kosen.push(tanto, { heisu = 0, shiki = jonin.shiki })
	local reduction = stats.DefenseHalf / (stats.DefenseHalf + math.max(jonin.defense, 0))
	return push * Config.Kosen.LossRate * Config.Genin.MaxHealth * reduction * (wariai or 1)
end

-- 上忍 jonin と部隊 butai が dt 秒戦った後の状態を返す。引数の表は書き換えない。
-- dt が長いときは Kosen 節の MaxStep 秒ずつ刻み、減った兵数を次の刻みの押す力に反映する。wariai は部隊の押す力のうちこの上忍へ
-- 向ける割合（hidanRate。省くと 1）。上忍が部隊に与える損害は分けない。個体戦の担当（butai の kirikomi）は部隊が上忍を削る力から
-- だけ除き、刻みで兵が減っても数を変えない（損害は出ていない兵から先に受ける。減るのは計算の担当）。損害の上限は全兵数
function Tanki.step(jonin: JoninSide, butai: Kosen.Side, dt: number, params: Params?, wariai: number?): Result
	local p = params or Config.Tanki
	local start = math.max(math.floor(butai.heisu), 0)
	local heisu = start
	local fraction = butai.fraction or 0
	local health = math.max(jonin.health, 0)
	local elapsed = math.max(dt, 0)
	local steps = math.max(math.ceil(elapsed / Config.Kosen.MaxStep), 1)
	local h = elapsed / steps
	local side: Kosen.Side = table.clone(butai)
	local self: JoninSide = table.clone(jonin)
	for _ = 1, steps do
		if heisu == 0 or health == 0 or h <= 0 then
			break
		end
		side.heisu = heisu
		self.health = health
		-- 損害は両側同時に求める
		-- 遠くの交戦の倍率（#563）は、損害を受ける側の倍率を掛ける
		local loss = fraction + Tanki.gekihaRate(self, side, p) * h * (side.songaiBai or 1)
		local damage = Tanki.hidanRate(self, side, wariai) * h * (self.songaiBai or 1)
		local whole = math.min(math.floor(loss), heisu)
		heisu -= whole
		fraction = if heisu == 0 then 0 else loss - whole
		health = math.max(health - damage, 0)
	end
	return {
		health = health,
		heisu = heisu,
		fraction = fraction,
		loss = start - heisu,
		damage = math.max(jonin.health, 0) - health,
	}
end

-- 単騎の上忍 jonin を、上忍が戦う相手に選んでいない部隊 butai が dt 秒攻める（加勢する）ときに、上忍が失う体力（#113 の
-- PM判断 2026-10-24 00:40。きっかけの敵将を追う伏兵部隊が、将がほかの部隊と戦っていても加わる）。部隊の与えるダメージは
-- hidanRate のまま。上忍の攻撃は選んだ相手へだけ向くので、部隊の兵数は減らない（#89 の上忍同士の戦いで、2人が1人を攻め、
-- 攻められた側の攻撃は選んだ1人へだけ向くのと同じ）。今の体力より多くは減らさない。wariai は部隊の押す力のうちこの上忍へ向ける
-- 割合（hidanRate。部隊がほかの部隊と交戦しているか、ほかの単騎の上忍にも選ばれているとき。#102 の PM判断 2026-10-28 11:45。省くと 1）。
-- 個体戦の担当（butai の kirikomi）は hidanRate と同じく除く（#102 の PM判断 2026-10-28 13:45。全兵が個体戦なら 0）
function Tanki.kaseiDamage(jonin: JoninSide, butai: Kosen.Side, dt: number, wariai: number?): number
	local health = math.max(jonin.health, 0)
	if butai.heisu <= 0 or dt <= 0 then
		return 0
	end
	return math.min(Tanki.hidanRate(jonin, butai, wariai) * dt * (jonin.songaiBai or 1), health)
end

-- 点 (ax, az) と (bx, bz) の間を隔てるもの。2点を結ぶ線分が落石の岩の並びの一覧 iwa のどれか（縁ちょうどまで。Rakuseki.yokogiru）を
-- 横切れば Iwa、道の障壁の壁を見通す関数 kabe（道の障壁を置いていなければ nil）が見通せないと返せば Kabe（両方なら Iwa）。
-- 隔てなければ nil。部隊どうしの交戦（Rakuseki.hedateOf・hedateKumiOf）と同じ見方（Rakuseki.saegiriOf。#114 の PM判断 2026-10-28 朝）
function Tanki.saegiriOf(
	iwa: { Rakuseki.Narabi }?,
	kabe: Mitooshi?,
	ax: number,
	az: number,
	bx: number,
	bz: number
): Saegiri?
	return Rakuseki.saegiriOf(iwa, kabe, ax, az, bx, bz)
end

-- 位置 position の単騎の上忍が戦う相手。候補 candidates（呼ぶ側が相手の軍だけに絞る）のうち、距離 distance 以内で一番近いもの。
-- 同じ距離なら部隊を先に、次に ID の順。iwa（落石の岩の並び）を渡すと、位置との間を岩の並びが隔てる候補は選ばない（#114 の
-- PM判断 2026-10-24 15:45）。kabe（道の障壁の壁を見通す関数）を渡すと、壁が隔てる候補も選ばない（#114 の PM判断 2026-10-27 15:48）。
-- いなければ nil。2つ目の値は、距離 distance 以内にいるのに隔てられて選ばなかった候補（候補の順。隔てたものは saegiriOf）
function Tanki.aiteOf(
	position: { x: number, z: number },
	candidates: { Aite },
	distance: number,
	iwa: { Rakuseki.Narabi }?,
	kabe: Mitooshi?
): (Aite?, { Saegirare })
	local best: Aite? = nil
	local bestGap = math.huge
	local saegirare: { Saegirare } = {}
	for _, candidate in candidates do
		local dx, dz = candidate.position.x - position.x, candidate.position.z - position.z
		local gap = math.sqrt(dx * dx + dz * dz)
		if gap > distance then
			continue
		end
		local saegiri = Tanki.saegiriOf(iwa, kabe, position.x, position.z, candidate.position.x, candidate.position.z)
		if saegiri then
			table.insert(saegirare, { kind = candidate.kind, id = candidate.id, saegirare = saegiri })
			continue
		end
		local current = best
		local better = current == nil
			or gap < bestGap
			or (
				gap == bestGap
				and (
					(candidate.kind == "Butai" and current.kind == "Jonin")
					or (candidate.kind == current.kind and candidate.id < current.id)
				)
			)
		if better then
			best = candidate
			bestGap = gap
		end
	end
	return best, saegirare
end

-- きっかけの敵将を追う伏兵部隊（位置 butai）が、この間隔に部隊を率いない将の本人（位置 jonin）をデータの上で攻めるか（#113 の
-- PM判断 2026-10-24 00:40・#114 の PM判断 2026-10-27 15:48）。交戦の距離 distance 以内で、間を落石の岩の並び iwa も道の障壁の壁
-- kabe も隔てなければ true（将が戦う相手にその伏兵部隊を選んでいれば単騎の戦い、ほかなら加勢の kaseiDamage。呼ぶ側が決める）。
-- 距離の内でも隔てられていれば、false と隔てたもの（saegiriOf）を返す（岩越し・壁越しに削らない。隔てが無くなれば次の間隔で
-- 攻める）。距離の外なら false と nil
function Tanki.tsuigekiSemeOf(
	butai: { x: number, z: number },
	jonin: { x: number, z: number },
	distance: number,
	iwa: { Rakuseki.Narabi }?,
	kabe: Mitooshi?
): (boolean, Saegiri?)
	local dx, dz = jonin.x - butai.x, jonin.z - butai.z
	if math.sqrt(dx * dx + dz * dz) > distance then
		return false, nil
	end
	local saegiri = Tanki.saegiriOf(iwa, kabe, butai.x, butai.z, jonin.x, jonin.z)
	return saegiri == nil, saegiri
end

-- 単騎で戦う上忍（tanki。JoninService.isTanki）を、データの上で戦わせるか（#181 の PM判断 2026-10-22 18:42・#102）。
-- 個体として出ていても（kotai）データの上で戦う。個体が実際に戦う間（nerai。型で狙う相手を持つか、相手の軍の下忍の個体に
-- 斬りかかられている）だけは個体の戦いに任せる（下忍の個体戦の相手を持つ個体を交戦の計算に入れないのと同じ。二重に戦わない）
function Tanki.fightsInData(tanki: boolean, kotai: boolean, nerai: boolean): boolean
	return tanki and not (kotai and nerai)
end

-- データの上で戦う単騎の上忍の個体が、今の位置 here から相手の位置 aite へ近づいて止まる位置。相手から distance だけ手前
-- （個体の側）の点。もう distance の中にいれば nil（その場で戦う）
function Tanki.chikazukuIchi(
	here: { x: number, z: number },
	aite: { x: number, z: number },
	distance: number
): { x: number, z: number }?
	local dx, dz = here.x - aite.x, here.z - aite.z
	local gap = math.sqrt(dx * dx + dz * dz)
	if gap <= distance then
		return nil
	end
	local rate = distance / gap
	return { x = aite.x + dx * rate, z = aite.z + dz * rate }
end

-- 相手の軍の下忍の個体 kotai のうち、単騎の上忍の個体 mato へ斬りかかる個体を決め、個体の名前から上忍のキャラクター ID を引く
-- 表を返す（#102 の PM判断 2026-10-23 13:45）。引数の表は書き換えない。呼ぶ側が、プレイヤーを持たない個体だけを渡す。個体戦の相手を
-- 持つ個体は、将を追う部隊の個体だけを kosen を付けて渡す（ほかは渡しても選ばない）。
-- - 今の上忍（ima）を続けられる個体（Kotaisen.tsuzukeru。相手の軍の上忍が今も mato にいて、KeepRange 以内・GiveUp 秒以内・
--   見通せる）は続ける。1人の上忍に Kogekisha 体を超えるなら、近い個体から続ける。個体戦の相手を持つ個体は続けない
-- - 部隊が将を追っている個体（tsuigeki。#113）は、その将の枠へ先に入る。その将を続ける個体を近い順に、次にその将を新しく選べる
--   個体（ほかの個体と同じく SearchRange 以内で見通せる）を近い順に入れてから、ほかの続ける個体を入れる（枠が足りなければ、
--   ほかの部隊の続ける個体が外れる）。追う将の枠に入れなかった個体は、ほかの個体と同じ決まりで選ぶ
-- - 部隊が将を追っている個体戦の相手を持つ個体（kosen。#113）は、ほかの続ける個体まで入れた後の、追う将の枠の空きにだけ入る
--   （選べる距離・見通しはほかの個体と同じ。近い順）。ほかの将の枠には入らない（選ばれなければ今の個体戦を続ける）
-- - 的に waku があれば、その上忍へ斬りかかる数の上限は Kogekisha の代わりに waku（Kogekisha を超えない。#102 の近くの味方の加勢）
-- - 的に eraberu があれば、それが true を返す部隊の個体だけがその的を選ぶ・続ける・追う（#564 の壊せる物）
-- - ほかの個体は、相手の軍の上忍のうち SearchRange 以内で見通せて、斬りかかる数が Kogekisha 未満の上忍を選ぶ。上忍に近い個体
--   から順に（同じ距離なら個体の名前、上忍の ID の順）。続けられなかった個体は、その上忍を外して選ぶ（GiveUp で替える）
-- - 見通せるのは、mitooshi（道の障壁の壁が無いか）に加えて、iwa（軍ごとの、その軍を止める落石の岩の並び）を渡せば、個体の軍の
--   岩の並びを横切らないとき（Rakuseki.mitooshiOf。続ける・新しく選ぶ・追う将の枠のどれも同じ）
function Tanki.semeOf(
	kotai: { SemeKotai },
	mato: { SemeMato },
	mitooshi: Kotaisen.Mitooshi?,
	params: Params?,
	zensen: Kotaisen.Params?,
	iwa: { [Gun.Gun]: { Rakuseki.Narabi } }?
): { [string]: string }
	local p = params or Config.Tanki
	local z = zensen or Config.Zensen
	-- 軍ごとの見通し（その軍を止める岩の並びを足す。岩が無ければ mitooshi のまま）
	local mitooshiByGun: { [Gun.Gun]: Kotaisen.Mitooshi | false } = {}
	local function mitooshiOf(gun: Gun.Gun): Kotaisen.Mitooshi?
		local cached = mitooshiByGun[gun]
		if cached == nil then
			local list = if iwa then iwa[gun] else nil
			cached = (if list then Rakuseki.mitooshiOf(list, mitooshi) else mitooshi) or false
			mitooshiByGun[gun] = cached
		end
		return if cached then cached else nil
	end
	local function mieru(item: SemeKotai, target: SemeMato): boolean
		local m = mitooshiOf(item.gun)
		return not m or m(item.x, item.z, target.x, target.z)
	end
	local matoById: { [string]: SemeMato } = {}
	for _, item in mato do
		matoById[item.id] = item
	end
	-- 上忍 id へ同時に斬りかかる数の上限（的の waku があれば、Kogekisha を超えない範囲でそれ）
	local function wakuOf(id: string): number
		local item = matoById[id]
		local waku = if item then item.waku else nil
		return if waku then math.min(waku, p.Kogekisha) else p.Kogekisha
	end
	local function distanceOf(a: SemeKotai, b: SemeMato): number
		local dx, dz = b.x - a.x, b.z - a.z
		return math.sqrt(dx * dx + dz * dz)
	end
	type Pair = { kotai: SemeKotai, mato: SemeMato, distance: number }
	local function byDistance(a: Pair, b: Pair): boolean
		if a.distance ~= b.distance then
			return a.distance < b.distance
		end
		if a.kotai.id ~= b.kotai.id then
			return a.kotai.id < b.kotai.id
		end
		return a.mato.id < b.mato.id
	end
	local result: { [string]: string } = {}
	local count: { [string]: number } = {}
	local nozoku: { [string]: string } = {}
	-- 続ける個体（個体戦の相手を持つ個体は続けない）
	local tsuzuke: { Pair } = {}
	for _, item in kotai do
		local ima = item.ima
		if not ima or item.kosen then
			continue
		end
		local target = matoById[ima]
		if target and target.eraberu and not target.eraberu(item.butai) then
			target = nil
		end
		local there = if target and target.gun ~= item.gun then { x = target.x, z = target.z } else nil
		if target and Kotaisen.tsuzukeru({ x = item.x, z = item.z }, there, item.machi, mitooshiOf(item.gun), z) then
			table.insert(tsuzuke, { kotai = item, mato = target, distance = distanceOf(item, target) })
		else
			nozoku[item.id] = ima
		end
	end
	table.sort(tsuzuke, byDistance)
	-- 枠が残っていれば組を入れる
	local function ireru(pair: Pair)
		local id = pair.mato.id
		if not result[pair.kotai.id] and (count[id] or 0) < wakuOf(id) then
			result[pair.kotai.id] = id
			count[id] = (count[id] or 0) + 1
		end
	end
	-- 部隊が追っている将の枠へ、追う個体を先に入れる（その将を続ける個体 → 新しく選べる個体。個体戦の相手を持つ個体は、
	-- ほかの続ける個体まで入れた後の空きへ）
	local oikake: { Pair } = {}
	local kosenOikake: { Pair } = {}
	for _, item in kotai do
		local saki = item.tsuigeki
		local target = if saki then matoById[saki] else nil
		if target and target.eraberu and not target.eraberu(item.butai) then
			target = nil
		end
		if not target or target.gun == item.gun or (not item.kosen and item.ima == saki) or nozoku[item.id] == saki then
			continue
		end
		local distance = distanceOf(item, target)
		if distance <= z.SearchRange then
			table.insert(
				if item.kosen then kosenOikake else oikake,
				{ kotai = item, mato = target, distance = distance }
			)
		end
	end
	table.sort(oikake, byDistance)
	table.sort(kosenOikake, byDistance)
	-- 枠が残っていて、見通せれば入れる（見通せるかは、選べる組だけを確かめる）
	local function oikakeIreru(list: { Pair })
		for _, pair in list do
			if
				not result[pair.kotai.id]
				and (count[pair.mato.id] or 0) < wakuOf(pair.mato.id)
				and mieru(pair.kotai, pair.mato)
			then
				ireru(pair)
			end
		end
	end
	for _, pair in tsuzuke do
		if pair.kotai.tsuigeki == pair.mato.id then
			ireru(pair)
		end
	end
	oikakeIreru(oikake)
	for _, pair in tsuzuke do
		ireru(pair)
	end
	oikakeIreru(kosenOikake)
	-- 選び直す個体（個体戦の相手を持つ個体は、追う将の枠のほかは選ばない）
	local kouho: { Pair } = {}
	for _, item in kotai do
		if result[item.id] or item.kosen then
			continue
		end
		for _, target in mato do
			if
				target.gun == item.gun
				or nozoku[item.id] == target.id
				or (target.eraberu ~= nil and not target.eraberu(item.butai))
			then
				continue
			end
			local distance = distanceOf(item, target)
			if distance <= z.SearchRange then
				table.insert(kouho, { kotai = item, mato = target, distance = distance })
			end
		end
	end
	table.sort(kouho, byDistance)
	for _, pair in kouho do
		local id = pair.mato.id
		if result[pair.kotai.id] or (count[id] or 0) >= wakuOf(id) then
			continue
		end
		-- 見通せるかは、選べる組だけを確かめる
		if not mieru(pair.kotai, pair.mato) then
			continue
		end
		result[pair.kotai.id] = id
		count[id] = (count[id] or 0) + 1
	end
	return result
end

-- 下忍の個体が、個体戦の相手を新しく持たずに単騎の上忍への斬りかかりを続けるか（#113 の PM判断 2026-10-24 朝「画面内の伏兵個体の
-- 接近・斬りかかり」）。tsuigeki は個体の部隊が追っている将のキャラクター ID、ima は最後の判断で斬りかかると決めた上忍のキャラクター
-- ID（semeOf の結果）、matoAru はその上忍が今も斬りかかられる単騎の上忍の一覧にいるか。追う将の枠に入った個体だけが true
-- （ほかの将を斬っている個体・ほかの部隊の個体・枠に入っていない個体は、今までどおり個体戦を先にする）
function Tanki.semeKotei(tsuigeki: string?, ima: string?, matoAru: boolean): boolean
	return tsuigeki ~= nil and ima == tsuigeki and matoAru
end

-- 部隊 butai の下忍の個体が、単騎の上忍 jonin の個体へ当てる1回の攻撃の威力（上忍の防御で軽減する前。軽減は
-- JoninService.damage）。個体どうしの1撃（Kotaisen.damage。Zensen 節の Damage に軍の強さ・支配エリア・士気の差の倍率）に
-- SemeBairitsu を掛けたもの。butai の strength は Kotaisen.strengthOf で決めた値にする
function Tanki.semeDamage(butai: Kosen.Side, jonin: JoninSide, params: Params?, zensen: Kotaisen.Params?): number
	local p = params or Config.Tanki
	return Kotaisen.damage(butai, { heisu = 0, shiki = jonin.shiki }, zensen) * p.SemeBairitsu
end

return Tanki
