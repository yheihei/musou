--!strict
-- 秘計の落石の岩の効果の対象と、試合の終わりまで残すか（#114 の PM判断 2026-10-21 20:03 の比べる設定）の判断と、岩の並びの外へ
-- 寄せる計算。値は Config.luau の Rakuseki 節にある。岩を落とす・消す・区間を塞ぐのはサーバーの RakusekiService。
-- Roblox の API は使わない。
--
-- 効果の対象（#114 の PM判断 2026-10-24「落石は味方軍も通り抜けない」。本人の実2人プレイで味方軍が岩を通り抜けた）
-- - 見えている岩は、プレイヤーと両軍（味方軍・敵軍）の移動を止める（koukaOf の tomeru）。当たり判定・部隊のデータの一歩・
--   方針の道のり（tsukoFukaOf）・個体を出す・置き直す位置・交戦を始める相手（hedateOf）に同じ岩を当て、近くでは止まるのに
--   離れると抜ける形にしない。前の「使った軍の個体は通り抜ける」（2026-10-21 22:25 の PM判断）はやめた
-- - 兵站への効果（兵站線を切って区間の先の拠点を孤立させる）は、今までどおり発動者の相手の軍だけ（koukaOf の heitansen）。
--   移動を止める軍と分けて持ち、発動者の軍の兵站線と士気は変えない
-- - 「道を通れない」と「兵站が切れた」を分ける（#114 の PM判断 2026-10-24 15:45）。部隊の孤立・撤退の判断（Hoshin の兵站の
--   見方）は兵站線を切る岩だけで測り、自軍の落石だけが理由なら孤立・撤退・兵站切れの扱いにしない。移動の行き先は両軍の岩で
--   測り、通れる道へ迂回し、道が無ければ今いる側で待つ（増援を岩の向こうに出して解決しない）
-- - 交戦中の部隊どうしの間に岩が来たら、岩越しに損害を与え合い続けないよう組を解き、通常の再探索へ戻す（hedateKumiOf。
--   #114 の PM判断 2026-10-24 15:45。交戦を始めない hedateOf と同じ線分の決まり）。単騎の将の戦う相手も岩越しには選ばない
--   （Tanki.aiteOf）。道の障壁を置いている間は、hedateOf・hedateKumiOf に壁を見通す関数を渡し、壁越しの部隊どうしも同じに扱う
--   （#114 の PM判断 2026-10-28 朝「遮蔽範囲を整合」。隔てるものの見方は単騎の将と同じ saegiriOf）
-- - 見えている所の個体も、岩越しの相手を選ばず、岩越しに攻撃を当てない（mitooshiOf。#114 の PM判断 2026-10-24 15:45・17:45
--   「岩を挟んだまま相互ダメージを継続しない」。下忍の個体が単騎の将へ斬りかかる相手・個体戦の相手・狙うプレイヤーと、単騎の将の
--   個体が型で狙う相手。前は道の障壁の見通しだけを見ていて、岩の向こうの将を選んだ下忍の個体が岩の面まで寄って立ち止まりえた）
--
-- 試合の終わりまで残すか
-- - 試合の終わりは、決着・出撃し直し・ロビーへの戻り（秘計の効果をすべて解除するとき）。残した岩もそこで消える
-- - 残すのは、比べる設定が入っているときの、どの区画のどの地点の岩でも。区画の残さない地点（Rakuseki 節の Eizoku.Hazusu）に
--   書いた地点の岩だけは残さない（#223 の PM判断 2026-12-01「どの区画でも有効。外す所だけ書く」。前は残してよい地点を区画ごとに
--   書く表で、表に無い区画の岩は残らなかった）。残さない岩は、今までどおり Hikei 節の Duration.Rakuseki の秒で消える
-- - どの地点でも、塞ぐ区間（つながり）の両端が、その区間を通らずにほかのつながりでつながらなければ残さない（一本道）。
--   同じ軍の移動を止めて残している岩の区間も通れないものとして数え、合わせて両端が切れるなら残さない（分断）。岩はどちらの軍の
--   移動も止めるので、どちらの軍が落とした岩も合わせて数える（#114 の PM判断 2026-10-24。前は兵站線を切る軍ごとに数えていて、
--   両軍が別の地点に落とすと、残した岩どうしで自分の軍の本陣と前線の間を切りえた）。
--   残すかは岩を落とした順に決めるので、先に残した岩は後から落とした岩で変わらない
-- - 迂回できるかは、ステージのつながりの形だけで決める（拠点の所属・時間で消える岩・兵糧庫は見ない）。
--   相手の拠点を取り返さないと通れない道も迂回路に数える。占領を込みにした部隊の迂回と帰還は、テストプレイで確かめる
--
-- 岩の並びの外へ寄せる（#114 の岩を置くときの移し方と、#99 の個体を出す位置）
-- - 岩の並び（Narabi）は、落石地点の真ん中の岩と左右の岩を上から見て囲む、向きのある四角（RakusekiService が岩の形から作る）
-- - 並びの中（縁から外へ余裕まで）の点は、区間の向きに沿って、並びの外（縁から余裕）へ移す（oshidasu）。移す側は、渡した側か、
--   無ければ今いる側（真ん中の線の上なら区間の向きの側）。岩の柱は地面の下まであり、重なったままだと地面の下へ押し出されるため
-- - sotoOf は、いくつもの並びのどれの中にも無い位置へ寄せる。側を決める点を渡すと、その点の側へ移す（下忍の個体は部隊の位置の
--   側に出す。岩の向こうに出して部隊から切り離さない）
-- - yokogiru は、2点を結ぶ線分が並びを横切るか（部隊の位置から見て、下忍の個体を出す位置の候補が岩の向こうか）。
--   kasanaru は、寄せた先がほかの体に重なるか（並びの縁の外の線に寄せた体が集まって重ならないよう、その候補を選ばない）。
--   yokogiruMichi は、点の並びをたどる道筋のどこかの区間が並びを横切るか（部隊のデータが進む一歩と、方針の判断でまっすぐ向かう
--   道筋が、その軍を止める岩を横切らないか。#99 の PM判断 2026-10-23 15:45）。saegiriOf は、2点の間を岩か道の障壁の壁が隔てるか。
--   hedateOf は、交戦を始められる距離の敵味方の部隊の間を岩（道の障壁を置いている間は壁も）が隔てるか（#114 の PM判断 2026-10-24・
--   2026-10-28 朝。岩越し・壁越しに交戦を始めない）。hedateKumiOf は、交戦中の組のうち部隊の間を岩か壁が隔てる組（#114 の PM判断
--   2026-10-24 15:45・2026-10-28 朝。岩越し・壁越しに交戦を続けない）。mitooshiOf は、2点の間を見通せるかを確かめる関数に、
--   岩の並びを横切らないことを足す（見えている所の個体が、岩越しの相手を選ばず、岩越しに攻撃を当てない）
-- - modoriOf は、部隊の下忍の個体が戦う相手のいないときに戻る位置の中心（部隊の位置）を、個体ごとの自分の位置（部隊の周りの
--   半径 spread の円）が並びにかからない所まで、sotoOf と同じ決まりで部隊の今いる側へ寄せる（余裕に円の半径を足す）。
--   部隊のデータの位置は岩の並びの手前まで来たり、岩を落とした所にいたりして並びの中や縁へ来るので、自分の位置が岩の中になった
--   個体が岩の面へ寄り集まらないように（#99）

local Config = require("./Config")
local Gun = require("./Gun")
local Haichi = require("./Haichi")

-- 塞ぐ区間（つながりの両端の拠点 ID。向きは問わない）
export type Kukan = { kyotenA: string, kyotenB: string }

-- 岩を残さない理由
-- - Settei 比べる設定が切
-- - Taishogai 区画の残さない地点（Rakuseki 節の Eizoku.Hazusu）に書いてある
-- - Ipponmichi 一本道。塞ぐと区間の両端がほかのつながりでつながらない
-- - Bundan 分断。同じ軍の移動を止めて残している岩（どちらの軍が落とした岩も）と合わせると、区間の両端がつながらない
export type Riyu = "Settei" | "Taishogai" | "Ipponmichi" | "Bundan"

-- 落石の岩の効果の対象。heitansen は兵站線を切る軍（発動者の相手の軍）、tomeru は移動を止める軍（両軍）
export type Kouka = { heitansen: Gun.Gun, tomeru: { Gun.Gun } }

-- 落とした岩。落とした順に並べて渡す
export type Iwa = {
	-- 落石地点 ID
	chiten: string,
	kukan: Kukan,
	-- 兵站線を切る軍（発動者の相手の軍。Kouka の heitansen）
	gun: Gun.Gun,
	-- 移動を止める軍（Kouka の tomeru）
	tomeru: { Gun.Gun },
}

-- 岩ごとに決めたこと。残さないときは理由を添える
export type Kekka = { nokosu: boolean, riyu: Riyu? }

-- 落石地点の岩の並び（真ん中の岩と左右の岩を上から見て囲む、向きのある四角）。中心 (x, z)、岩の並ぶ向き (ux, uz)（長さ 1。
-- 区間の向きに直角）とその向きの半分の長さ hu、区間の向き (uz, -ux)（kyotenA から kyotenB）の半分の長さ hv
export type Narabi = { x: number, z: number, ux: number, uz: number, hu: number, hv: number }

-- ある軍を止める岩を落とした落石地点（方針の判断に渡す。#99 の PM判断 2026-10-23 15:45）。chiten は落石地点 ID、
-- kyotenA・kyotenB は塞いだ区間（つながりの両端の拠点 ID）、narabi は岩の並び、heitansen はその岩が兵站線を切る軍（発動者の
-- 相手の軍。Kouka の heitansen）。heitansen を省いた岩は、どの軍の兵站線も切る岩とみなす（孤立・撤退の判断でも岩を見る。
-- Hoshin の兵站の見方。#114 の PM判断 2026-10-24 15:45）。tsunagaru は、道だけを塞いでどの軍の兵站線も切らない物（落ちた橋の
-- 川。#666）
export type Fusagi = {
	chiten: string,
	kyotenA: string,
	kyotenB: string,
	narabi: Narabi,
	heitansen: Gun.Gun?,
	tsunagaru: boolean?,
}

-- 並びの中の岩の、上から見た円。並ぶ向きの位置 u と半径 r
export type Maru = { u: number, r: number }

-- 個体を出す・置き直す位置を岩の外へ寄せた所（窓口の DumpRakuseki の記録の種類）
-- - Genin 下忍の個体（増援の個体を含む）を部隊の周りに出す位置の候補（GeninKotaiService）
-- - Karada 体を出す位置（EnemyService。部隊の下忍の個体は Genin で寄せた後なので、ふつうは窓口で出す敵だけ）
-- - Jonin 上忍と首領の個体を、データの位置に出す位置（JoninKotaiService）
-- - Fukki 道の障壁の範囲の外にいた個体を、範囲の中へ戻す位置（EnemyService・JoninKotaiService）
-- - Player プレイヤーを道の障壁の範囲の外から戻す位置（MichiShohekiService）と、窓口の WarpToHikeiChiten で移す位置
--   （HaichiService）。プレイヤーはどちらの軍の岩にも止まるので、すべての岩の並びの外へ寄せる
export type Yose = "Genin" | "Karada" | "Jonin" | "Fukki" | "Player"

-- プレイヤーを戻す・移す位置 (x, z) と、戻す・移す前にいた位置 (refX, refZ) を受け、落石の岩の並びの中なら、前にいた側の
-- 岩の外へ寄せた位置を返す関数（RakusekiService.sotoOfPlayer を、MichiShohekiService と HaichiService に渡す）
export type PlayerSoto = (x: number, z: number, refX: number?, refZ: number?) -> (number, number)

-- 下忍の個体（増援の個体を含む）を出す位置の候補を、落石の岩のために選ばなかった理由（窓口の DumpRakuseki の記録の種類。
-- GeninKotaiService）
-- - Mukou 部隊の位置から見て、その軍を止める岩の並びの向こう（yokogiru。出すと岩に止められて部隊へ戻れない）
-- - Kasanari 岩の外へ寄せた先が、ほかの体に重なる（kasanaru）
export type Miokuri = "Mukou" | "Kasanari"

-- 寄せた先と重なるかを見るほかの体。体の中心の水平の位置 (x, z) と、体の水平の半径 r
export type Karada = { x: number, z: number, r: number }

-- 2点 (ax, az)・(bx, bz) の間を見通せるかを確かめる関数（Kotaisen.Mitooshi と同じ形。道の障壁の壁が無いか）
export type Mitooshi = (ax: number, az: number, bx: number, bz: number) -> boolean

-- 2点の間を隔てるもの（saegiriOf）。Iwa は落石の岩の並び、Kabe は道の障壁の壁（落石地点の狭めの岩を含む）
export type Saegiri = "Iwa" | "Kabe"

-- 交戦中の組のうち、両部隊の位置の間を隔てるものがある組（hedateKumiOf）。a・b は部隊 ID、saegiri は隔てたもの
export type HedateKumi = { a: string, b: string, saegiri: Saegiri }

-- 真ん中の線の上とみなす、区間の向きの距離（スタッド）
local SEN = 0.01
-- 縁の上を外とみなすための誤差（寄せた点をもう一度寄せない）
local EPS = 1e-6

local Rakuseki = {}

-- 軍 userGun が落とす岩の効果の対象（#114 の PM判断 2026-10-24）。兵站線を切るのは相手の軍だけ、移動を止めるのは両軍
function Rakuseki.koukaOf(userGun: Gun.Gun): Kouka
	return { heitansen = Gun.opponentOf(userGun), tomeru = table.clone(Gun.list) }
end

-- 移動を止める軍 tomeru（Kouka の tomeru）の岩が、軍 gun の移動を止めるか。gun を省くとプレイヤー（どの岩にも止まる）
function Rakuseki.tomeruKa(tomeru: { Gun.Gun }, gun: Gun.Gun?): boolean
	return gun == nil or table.find(tomeru, gun) ~= nil
end

-- 区画の残さない地点の ID（Rakuseki 節の Eizoku.Hazusu。表は写し）。書いていない区画は空（どの地点の岩も残してよい）
function Rakuseki.hazusuOf(kukaku: string): { string }
	return table.clone(Config.Rakuseki.Eizoku.Hazusu[kukaku] or {})
end

-- 落石地点 chiten が残してよい地点か。区画の残さない地点 hazusu に無ければ、どの地点でも残してよい（#223）
function Rakuseki.taishoKa(hazusu: { string }, chiten: string): boolean
	return table.find(hazusu, chiten) == nil
end

-- 区間を塞いでも、両端の拠点がほかのつながりでつながるか（迂回路があるか）。
-- tsunagari はステージのつながりの全部、fusagi はほかに通れないものとして数える区間（同じ軍の移動を止めて残している岩の区間）。
-- 同じ両端のつながりは向きによらず同じ区間とみなす。両端の拠点がつながりに無ければ false
function Rakuseki.ukaiDekiru(tsunagari: { Kukan }, kukan: Kukan, fusagi: { Kukan }?): boolean
	local closed: { [string]: boolean } = { [Haichi.pairKey(kukan.kyotenA, kukan.kyotenB)] = true }
	for _, item in fusagi or {} do
		closed[Haichi.pairKey(item.kyotenA, item.kyotenB)] = true
	end
	local neighbors: { [string]: { string } } = {}
	for _, item in tsunagari do
		if not closed[Haichi.pairKey(item.kyotenA, item.kyotenB)] then
			neighbors[item.kyotenA] = neighbors[item.kyotenA] or {}
			table.insert(neighbors[item.kyotenA], item.kyotenB)
			neighbors[item.kyotenB] = neighbors[item.kyotenB] or {}
			table.insert(neighbors[item.kyotenB], item.kyotenA)
		end
	end
	local visited: { [string]: boolean } = { [kukan.kyotenA] = true }
	local queue = { kukan.kyotenA }
	local head = 1
	while head <= #queue do
		local current = queue[head]
		head += 1
		if current == kukan.kyotenB then
			return true
		end
		for _, nextId in neighbors[current] or {} do
			if not visited[nextId] then
				visited[nextId] = true
				table.insert(queue, nextId)
			end
		end
	end
	return false
end

-- 落とした順の岩ごとに、試合の終わりまで残すかを決める。enabled は比べる設定が入っているか、hazusu は区画の残さない地点
-- （hazusuOf。空なら、どの地点も残してよい）、tsunagari はステージのつながりの全部。返す表は岩と同じ順
function Rakuseki.kimeru(iwa: { Iwa }, enabled: boolean, hazusu: { string }, tsunagari: { Kukan }): { Kekka }
	local result: { Kekka } = {}
	-- 残すと決めた岩
	local nokoshita: { Iwa } = {}
	for index, item in iwa do
		-- 残している岩のうち、この岩と同じ軍の移動を止める岩の区間（岩はどちらの軍も止めるので、ふつうは残している岩すべて）
		local fusagi: { Kukan } = {}
		for _, other in nokoshita do
			for _, gun in item.tomeru do
				if Rakuseki.tomeruKa(other.tomeru, gun) then
					table.insert(fusagi, other.kukan)
					break
				end
			end
		end
		local kekka: Kekka
		if not enabled then
			kekka = { nokosu = false, riyu = "Settei" }
		elseif not Rakuseki.taishoKa(hazusu, item.chiten) then
			kekka = { nokosu = false, riyu = "Taishogai" }
		elseif not Rakuseki.ukaiDekiru(tsunagari, item.kukan) then
			kekka = { nokosu = false, riyu = "Ipponmichi" }
		elseif not Rakuseki.ukaiDekiru(tsunagari, item.kukan, fusagi) then
			kekka = { nokosu = false, riyu = "Bundan" }
		else
			kekka = { nokosu = true, riyu = nil }
			table.insert(nokoshita, item)
		end
		result[index] = kekka
	end
	return result
end

-- 方針の判断の道のり（部隊の経路と、増援の道筋・部隊を失った上忍の合流先）で、つながり kukan を通れない軍（Hoshin のつながりの
-- blocked）。heitansen は兵站線でそのつながりを通れない軍（HeitansenService.blockedOf。落石の兵站の効果は発動者の相手の軍だけで、
-- 窓口の BlockTsunagari もここ）、iwa は今ある岩。区間（向きは問わない）に岩があれば、その岩が移動を止める軍（両軍）も通れない
-- （#114 の PM判断 2026-10-24。見えている岩を横切る道を経路に選ばない）。どの軍も通れれば空
function Rakuseki.tsukoFukaOf(kukan: Kukan, heitansen: { [Gun.Gun]: boolean }?, iwa: { Iwa }): { [Gun.Gun]: boolean }
	local result: { [Gun.Gun]: boolean } = if heitansen then table.clone(heitansen) else {}
	local key = Haichi.pairKey(kukan.kyotenA, kukan.kyotenB)
	for _, item in iwa do
		if Haichi.pairKey(item.kukan.kyotenA, item.kukan.kyotenB) == key then
			for _, gun in item.tomeru do
				result[gun] = true
			end
		end
	end
	return result
end

-- 残すかを決め直した岩の効果の、新しい期限。expiresAt は今の期限、startedAt は岩を落とした時刻、duration は効果時間
-- （Hikei 節の Duration.Rakuseki）。残す岩は期限なし（math.huge）。残さない岩は、今まで残していれば落とした時から
-- duration 秒に戻し（もう過ぎていれば次の確かめで消える）、残していなければ今の期限のまま（窓口で縮めた残りを保つ）
function Rakuseki.kigenOf(expiresAt: number, startedAt: number, nokosu: boolean, duration: number): number
	if nokosu then
		return math.huge
	elseif expiresAt == math.huge then
		return startedAt + duration
	end
	return expiresAt
end

-- 並びの中の座標（岩の並ぶ向き u と、区間の向き v）
local function localOf(narabi: Narabi, x: number, z: number): (number, number)
	local dx, dz = x - narabi.x, z - narabi.z
	return dx * narabi.ux + dz * narabi.uz, dx * narabi.uz - dz * narabi.ux
end

-- 点 (x, z) が、区間の向きに見て岩の並びのどちら側か。区間の向きの側は 1、逆は -1、真ん中の線の上（SEN 未満）は 0
function Rakuseki.gawaOf(narabi: Narabi, x: number, z: number): number
	local _, v = localOf(narabi, x, z)
	if math.abs(v) < SEN then
		return 0
	end
	return if v < 0 then -1 else 1
end

-- 点 (x, z) が岩の並びの中か（縁から外へ yoyu までを中とみなす。縁の上は外）
function Rakuseki.narabiNoNaka(narabi: Narabi, x: number, z: number, yoyu: number): boolean
	local u, v = localOf(narabi, x, z)
	return math.abs(u) < narabi.hu + yoyu - EPS and math.abs(v) < narabi.hv + yoyu - EPS
end

-- 点 (x, z) が岩の並びの中（縁から外へ yoyu まで）なら、区間の向きに沿って、gawa の側（1 か -1。省くか 0 なら今いる側、
-- 真ん中の線の上なら区間の向きの側）の並びの外（縁から yoyu）へ移した点を返す。中でなければそのまま。3つ目は移したか
function Rakuseki.oshidasu(narabi: Narabi, x: number, z: number, yoyu: number, gawa: number?): (number, number, boolean)
	if not Rakuseki.narabiNoNaka(narabi, x, z, yoyu) then
		return x, z, false
	end
	local _, v = localOf(narabi, x, z)
	local side = if gawa and gawa ~= 0 then gawa else Rakuseki.gawaOf(narabi, x, z)
	if side == 0 then
		side = 1
	end
	local dv = side * (narabi.hv + yoyu) - v
	return x + narabi.uz * dv, z - narabi.ux * dv, true
end

-- 点 (x, z) を、岩の並びの一覧 list のどれの中（縁から外へ yoyu まで）にも無い位置へ寄せる（並びごとに oshidasu）。
-- (refX, refZ) を渡すと、並びごとにその点の側へ移す（その点が真ん中の線の上なら今いる側）。移した先がほかの並びの中なら、
-- そこからまた移す（並びの数だけ繰り返す）。3つ目は移したか
function Rakuseki.sotoOf(
	list: { Narabi },
	x: number,
	z: number,
	yoyu: number,
	refX: number?,
	refZ: number?
): (number, number, boolean)
	local moved = false
	for _ = 1, #list do
		local again = false
		for _, narabi in list do
			local gawa = if refX and refZ then Rakuseki.gawaOf(narabi, refX, refZ) else nil
			local nx, nz, oshita = Rakuseki.oshidasu(narabi, x, z, yoyu, gawa)
			if oshita then
				x, z = nx, nz
				again, moved = true, true
			end
		end
		if not again then
			break
		end
	end
	return x, z, moved
end

-- 部隊の位置 (x, z) から、部隊の下忍の個体が戦う相手のいないときに戻る位置の中心（個体はこれに自分の位置のずれを足した所へ戻る。
-- ずれは半径 spread の円の中）。円が岩の並びの一覧 list のどれかの中（縁から外へ yoyu まで）にかかるなら、かからない所まで
-- 部隊の位置を sotoOf と同じ決まりで区間の向きに沿って部隊の今いる側へ寄せる（余裕を yoyu + spread にする。真ん中の線の上なら
-- 区間の向きの側）。寄せた中心から spread 以内の点は、どれも並びの外になる。3つ目は寄せたか
function Rakuseki.modoriOf(
	list: { Narabi },
	x: number,
	z: number,
	yoyu: number,
	spread: number
): (number, number, boolean)
	return Rakuseki.sotoOf(list, x, z, yoyu + spread, x, z)
end

-- 線分 (ax, az) → (bx, bz) が、岩の並び narabi（縁から外へ yoyu まで）を横切るか
local function yokogiruNarabi(narabi: Narabi, ax: number, az: number, bx: number, bz: number, yoyu: number): boolean
	local au, av = localOf(narabi, ax, az)
	local bu, bv = localOf(narabi, bx, bz)
	local hu, hv = narabi.hu + yoyu, narabi.hv + yoyu
	if Rakuseki.narabiNoNaka(narabi, ax, az, yoyu) or Rakuseki.narabiNoNaka(narabi, bx, bz, yoyu) then
		-- 端が並びの中なら、真ん中の線を並びの幅の中で越えるか（線の上から出る・線の上で終わるのは越えない）
		if math.abs(av) < SEN or math.abs(bv) < SEN or (av > 0) == (bv > 0) then
			return false
		end
		local u = au + (bu - au) * (av / (av - bv))
		return math.abs(u) < hu - EPS
	end
	-- 両端が並びの外なら、線分を並びの四角で切り取った長さがあるか（縁に触れるだけ・縁に沿うだけは横切らない）
	local du, dv = bu - au, bv - av
	local t0, t1 = 0, 1
	for _, item in { { -du, au + hu }, { du, hu - au }, { -dv, av + hv }, { dv, hv - av } } do
		local p, q = item[1], item[2]
		if math.abs(p) < EPS then
			if q <= EPS then
				return false
			end
		elseif p < 0 then
			t0 = math.max(t0, q / p)
		else
			t1 = math.min(t1, q / p)
		end
	end
	return (t1 - t0) * math.sqrt(du * du + dv * dv) > EPS
end

-- 線分 (ax, az) → (bx, bz) が、岩の並びの一覧 list のどれか（縁から外へ yoyu まで）を横切るか。a から見て b が岩の向こうかを見る
-- （下忍の個体を出す位置の候補が、部隊の位置から見て岩の向こうなら選ばない。#99）。
-- - 両端が並びの外なら、線分が並びの中を通るか。縁に触れるだけ、縁に沿うだけは横切らない（並びの外へ寄せた点へは横切らない）
-- - 端が並びの中なら、並びの真ん中の線を、並ぶ向きの幅（縁から外へ yoyu まで）の中で越えるか。線の上から出る向きと、線の上で
--   終わる向きは越えない（並びの中の部隊の位置からも、今いる側へは出せる）
function Rakuseki.yokogiru(list: { Narabi }, ax: number, az: number, bx: number, bz: number, yoyu: number): boolean
	for _, narabi in list do
		if yokogiruNarabi(narabi, ax, az, bx, bz, yoyu) then
			return true
		end
	end
	return false
end

-- (fromX, fromZ) から点の並び points を順にたどる道筋のどこかの区間が、岩の並びの一覧 list のどれか（縁から外へ yoyu まで）を
-- 横切るか（区間ごとに yokogiru）。方針の判断でまっすぐ向かう道筋が、その軍を止める岩を横切らないかを見る（#99 の PM判断
-- 2026-10-23 15:45）。hairu を渡すと、並びの外から並びの中へ入る区間も数える（部隊のデータが進む一歩。岩の体の中へ進まず、
-- 岩の手前で止まる。並びの中にいるデータが今いる側へ動くのは数えない）。points が空なら false
function Rakuseki.yokogiruMichi(
	list: { Narabi },
	fromX: number,
	fromZ: number,
	points: { { x: number, z: number } },
	yoyu: number,
	hairu: boolean?
): boolean
	local cx, cz = fromX, fromZ
	for _, point in points do
		if Rakuseki.yokogiru(list, cx, cz, point.x, point.z, yoyu) then
			return true
		end
		if hairu then
			for _, narabi in list do
				if
					not Rakuseki.narabiNoNaka(narabi, cx, cz, yoyu)
					and Rakuseki.narabiNoNaka(narabi, point.x, point.z, yoyu)
				then
					return true
				end
			end
		end
		cx, cz = point.x, point.z
	end
	return false
end

-- 点 (ax, az) と (bx, bz) の間を隔てるもの。2点を結ぶ線分が岩の並びの一覧 list のどれか（縁ちょうどまで。yokogiru）を横切れば
-- Iwa、道の障壁の壁を見通す関数 kabe（道の障壁を置いていなければ nil）が見通せないと返せば Kabe（両方なら Iwa）。隔てなければ nil。
-- 単騎の上忍の相手選び・伏兵の追撃（Tanki.saegiriOf）と、部隊どうしの交戦の始まりと交戦中の組（hedateOf・hedateKumiOf）が同じ
-- 見方で使う（#114 の PM判断 2026-10-27 15:48・2026-10-28 朝「遮蔽範囲を整合」）
function Rakuseki.saegiriOf(
	list: { Narabi }?,
	kabe: Mitooshi?,
	ax: number,
	az: number,
	bx: number,
	bz: number
): Saegiri?
	if list and #list > 0 and Rakuseki.yokogiru(list, ax, az, bx, bz, 0) then
		return "Iwa"
	end
	if kabe and not kabe(ax, az, bx, bz) then
		return "Kabe"
	end
	return nil
end

-- 交戦の相手を決める部隊の一覧 units（Kosen.match に渡す形）のうち、距離 distance 以内の敵味方の組で、部隊の位置の間を岩の並びの
-- 一覧 list のどれか（縁ちょうどまで）か、道の障壁の壁（kabe で見通せない。置いていなければ nil）が隔てる組（saegiriOf。
-- Kosen.match の apart の形。部隊 ID から引く相手の部隊 ID）。
-- 岩を挟んで交戦を始めない（#114 の PM判断 2026-10-24。岩は両軍の移動を止めるので、岩の両側の手前で止まった部隊が交戦すると、
-- 個体は岩を越えて斬り合えず、データだけが岩越しに押し合う）。壁を挟んでも同じ（#114 の PM判断 2026-10-28 朝「軍団同士も壁越しに
-- 新規交戦・ダメージが成立しない方向で整合」。個体は壁の向こうの相手を選ばない）。岩も壁も無ければ空
function Rakuseki.hedateOf(
	units: { { id: string, gun: Gun.Gun, position: { x: number, z: number } } },
	list: { Narabi },
	distance: number,
	kabe: Mitooshi?
): { [string]: { [string]: boolean } }
	local result: { [string]: { [string]: boolean } } = {}
	if #list == 0 and not kabe then
		return result
	end
	for i = 1, #units do
		for j = i + 1, #units do
			local a, b = units[i], units[j]
			local dx, dz = b.position.x - a.position.x, b.position.z - a.position.z
			if
				a.gun ~= b.gun
				and dx * dx + dz * dz <= distance * distance
				and Rakuseki.saegiriOf(list, kabe, a.position.x, a.position.z, b.position.x, b.position.z)
			then
				result[a.id] = result[a.id] or {}
				result[a.id][b.id] = true
			end
		end
	end
	return result
end

-- 交戦中の組の一覧 kumi（KosenKumi の組。a・b は部隊 ID）のうち、両部隊の位置（positions。部隊 ID から引く。無い部隊の組は
-- 見ない）の間を岩の並びの一覧 list のどれか（縁ちょうどまで）か、道の障壁の壁（kabe）が隔てる組を、隔てたもの（saegiriOf）を
-- 添えて一覧の順に返す（#114 の PM判断 2026-10-24 15:45「既に交戦中の軍団/単独武将間へ岩が落ちた場合は、岩を挟んだまま相互
-- ダメージを継続しないよう交戦を解消し、通常の再探索へ戻す」・2026-10-28 朝「軍団同士も壁越しに新規交戦・ダメージが成立しない」。
-- 交戦を始めない hedateOf と同じ決まりで、距離は問わない）。岩も壁も無ければ空
function Rakuseki.hedateKumiOf(
	kumi: { { a: string, b: string } },
	positions: { [string]: { x: number, z: number } },
	list: { Narabi },
	kabe: Mitooshi?
): { HedateKumi }
	local result: { HedateKumi } = {}
	if #list == 0 and not kabe then
		return result
	end
	for _, item in kumi do
		local a, b = positions[item.a], positions[item.b]
		local saegiri = if a and b then Rakuseki.saegiriOf(list, kabe, a.x, a.z, b.x, b.z) else nil
		if saegiri then
			table.insert(result, { a = item.a, b = item.b, saegiri = saegiri })
		end
	end
	return result
end

-- 2点の間を見通せるかを確かめる関数 mitooshi（道の障壁の壁が無いか。nil なら壁は無い）に、2点を結ぶ線分が岩の並びの一覧 list の
-- どれか（縁ちょうどまで。hedateOf と同じ決まり）を横切らないことを足した関数（#114 の PM判断 2026-10-24 15:45・17:45「岩を挟んだまま
-- 相互ダメージを継続しない」）。見えている所の個体が相手を選ぶ・続ける・攻撃を当てるときに、岩の向こうの相手を見通せないとみなす。
-- list が空なら mitooshi のまま（nil なら nil）
function Rakuseki.mitooshiOf(list: { Narabi }, mitooshi: Mitooshi?): Mitooshi?
	if #list == 0 then
		return mitooshi
	end
	return function(ax: number, az: number, bx: number, bz: number): boolean
		if mitooshi and not mitooshi(ax, az, bx, bz) then
			return false
		end
		return not Rakuseki.yokogiru(list, ax, az, bx, bz, 0)
	end
end

-- 半径 r の体を (x, z) に置くと、ほかの体の一覧 karada のどれかに重なるか（体の中心の水平の距離が半径の和より近い。
-- 縁が触れるだけは重ならない）
function Rakuseki.kasanaru(karada: { Karada }, x: number, z: number, r: number): boolean
	for _, item in karada do
		local dx, dz = item.x - x, item.z - z
		local reach = item.r + r
		if dx * dx + dz * dz < reach * reach - EPS then
			return true
		end
	end
	return false
end

-- 点 (x, z) が、岩の並び narabi の岩（maru の円）のどれかの中か（体の中心が岩の柱に埋まっているか。窓口の確かめ用）
function Rakuseki.iwaNiUmaru(narabi: Narabi, maru: { Maru }, x: number, z: number): boolean
	local u, v = localOf(narabi, x, z)
	for _, item in maru do
		local du = u - item.u
		if du * du + v * v < item.r * item.r then
			return true
		end
	end
	return false
end

return Rakuseki
