--!strict
-- 上忍と首領の個体の戦い方の判断。狙う相手の選択・間合いまで近づく位置・型の選択・型の判定の時刻を決める。
-- 型と数値は Config.luau の Kata 節にある。時刻と乱数は引数で受け取り、Roblox の API は使わない。
-- 個体を動かして判定を当てるのはサーバーの JoninKotaiService で、相手の一覧を渡せばどちらの軍の個体にも使える。
--
-- - 個体は追いかける範囲の中で戦う。上忍は戻る位置（率いる部隊の位置）から ChaseRadius の円（circle）、
--   首領は本陣の範囲。範囲は、外の位置を範囲の縁へ寄せる関数（Clamp）で渡す
-- - 狙える相手は、個体から AggroRange 以内で、追いかける範囲の外へ出ている距離が Maai 以内の相手
--   （範囲の縁まで追いかければ、間合いで届く相手）。首領の迎え撃ち（#134 の比べる設定）の間は、追いかける範囲の中の相手を
--   AggroRange より遠くても狙える（uchi。範囲の外へは追わない）
-- - 狙う相手は、最後に攻撃してきた相手が AttackerMemory 秒以内に攻撃していて狙えるなら、その相手。
--   そうでなければ一番近い相手。今狙っている相手は、一番近い相手より SwitchMargin 以上遠くなるまで替えない
-- - 近づく位置は、狙う相手の中心から Maai だけ手前（個体の側）。追いかける範囲の外なら、範囲の縁へ寄せる
-- - 型は、間合い（型の Maai）に入っている型から、重み（Weight）に比例した確率で1つ選ぶ。首領は首領だけの型も選ぶ
-- - 型は、予備動作（YobiDosa）の後に判定を出し（Active）、後隙（Recovery）の間は動かない。時間は攻撃の速さで割る
-- - 型を出し終えたら、Interval 秒に 0〜IntervalRandom 秒を足した後に、次の型を選ぶ
-- - 踏み込みのある型（Fumikomi）は、判定の時刻ごとに、判定の時刻に終わる FumikomiJikan 秒で前へ踏み込む。追従のある型（Tsuibi）は、
--   最初の判定の NeraiKotei 秒前まで相手の方へ向き直り、そこから狙いを固定する（#99 の PM判断 2026-10-23。計算は Fumikomi.luau）
-- - 岩と道の障壁の壁に遮られる型（Saegirareru。手裏剣打ち・衝撃波、カルマの分銅と瞳術、アトザの逢魔刻。#91 の PM判断 2026-10-29 朝、#108）は、判定を
--   出す位置から見通せない相手に当たらない（ateruKohoOf）。ほかの型は形に入った相手すべてに当たる
-- - キャラクターごとの型（Kojin。#108）を持つキャラクターは、Jonin と Shuryo の型の代わりにその型だけを出す（listOf）。型には、
--   近すぎる相手へ選ばない距離（MaaiUchi）・出した後に選べない秒数（Machi）・出てから初めて選べるまでの秒数（HajimeMachi。machiOf）・
--   続けて出す型（Tsugi。tsugiOf）がある
-- - 味方の人物の型（MikataKojin。令・結・餡音・紫苑。#207・#332）も、Kojin と同じく、その人物はその型だけを出す。人物の型の
--   表を引く口は kojinOf の 1 つで、listOf・get・付いてくる人物の Tsuiju.kataListOf がここから読む（付いてくる人物か部隊の将かは
--   この口の外。表を写さない）。MikataKojin は敵軍の将の決まり（はめの見張り Hamari）を掛けない入れ物
-- - 仮の役の試験用の型（Kari。#194 の PM判断 2026-11-20 11:45）は、既定では一覧に入れない。listOf に kari を渡したときだけ、
--   仮の役の今の型に加える（kariOf）。秒は攻撃の速さで割らない（Tosoku。timelineOf）。入れている間に武器を見えなくする仮の役は
--   kariBukiNashi、型の間の横への移動（Kawashi）の計算は Kawarimi.luau
-- - 型の速さ（#426。将の強さの組の欄 KataHayasa。hayasaOf）は、攻撃の速さで割らない型（Tosoku）にも掛かる。型の表は書き
--   換えず、実時間から表の時間への写し 1 つ（KataHayasa.luau）で、判定の秒（timelineOf）・骨の動き・型の見た目を同じだけ速く
--   する。大技（無双乱舞とチャージ）は予備動作を縮めない。踏み込む距離は変えない（fumikomiOf）
-- - 位置は水平の (x, z) で扱う

local ActionState = require("./ActionState")
local Config = require("./Config")
local Fumikomi = require("./Fumikomi")
local Gun = require("./Gun")
local HitShape = require("./HitShape")
local KataHayasa = require("./KataHayasa")

export type Params = Config.KataSection
export type Def = Config.KataDef

-- 型の速さの写し（実時間から表の時間へ。#426。KataHayasa.luau）
export type Utsushi = KataHayasa.Utsushi

-- 水平の位置。x は東、z は南が +（ワールドの座標）
export type Point = { x: number, z: number }

-- 追いかける範囲に位置を収める関数。範囲の中の位置はそのまま返し、外の位置は範囲の縁へ寄せる
export type Clamp = (point: Point) -> Point

-- 型1つ。id は Config.luau の Kata 節の型 ID、shuryo は首領だけの型か
export type Entry = {
	id: string,
	def: Def,
	shuryo: boolean,
}

-- 狙う相手の候補。key は相手を見分ける値
export type Candidate<K> = {
	key: K,
	-- 個体から相手までの水平の距離
	distance: number,
	-- 相手が追いかける範囲の外へ出ている水平の距離（範囲の中なら 0）
	beyond: number,
}

-- 最後に攻撃してきた相手と、攻撃してきた時刻
export type Attacker<K> = {
	key: K,
	at: number,
}

-- 2点 (ax, az)・(bx, bz) の間を見通せるかを確かめる関数（Rakuseki.Mitooshi と同じ形）
export type Mitooshi = (ax: number, az: number, bx: number, bz: number) -> boolean

local Kata = {}

-- 迎え撃ちで、追いかける範囲の中とみなす、範囲の外へ出ている距離の上限（スタッド）。範囲の目印の座標へ移して戻す変換の
-- 端数（ワールドの座標が数千のとき 0.001 ほど）で、範囲の中の相手を外とみなさないようにする
local UCHI_TOLERANCE = 0.05

-- 2点の水平の距離
function Kata.distance(a: Point, b: Point): number
	local dx, dz = a.x - b.x, a.z - b.z
	return math.sqrt(dx * dx + dz * dz)
end

-- 中心 center から半径 radius の円を、追いかける範囲にする関数（上忍の戻る位置の周り）
function Kata.circle(center: Point, radius: number): Clamp
	return function(point: Point): Point
		local dx, dz = point.x - center.x, point.z - center.z
		local reach = math.sqrt(dx * dx + dz * dz)
		if reach <= radius then
			return { x = point.x, z = point.z }
		end
		return { x = center.x + dx / reach * radius, z = center.z + dz / reach * radius }
	end
end

-- 持ち場に留めている将（#447。耐える段の番の間の守る将。Dankai.tomeruOf）の追いかける範囲。持ち場 mochiba から、留める半径
-- hankei × Kata 節の TomeruOi（1 より小さい。型の踏み込みで円の縁を越えても、留める半径の中に収まる余り）の円。
-- ふだんの範囲（戻る位置から ChaseRadius の円）の代わりに使う
function Kata.tomeruHaniOf(mochiba: Point, hankei: number, params: Params?): Clamp
	local p = params or Config.Kata
	local oi = math.clamp(p.TomeruOi, 0, 1)
	return Kata.circle({ x = mochiba.x, z = mochiba.z }, math.max(hankei, 0) * oi)
end

-- 位置 point にいる相手 key の、狙う相手の候補。here は個体の位置、clamp は追いかける範囲
function Kata.candidateOf<K>(key: K, here: Point, point: Point, clamp: Clamp): Candidate<K>
	return { key = key, distance = Kata.distance(here, point), beyond = Kata.distance(point, clamp(point)) }
end

-- 狙える相手か。個体から AggroRange 以内で、追いかける範囲の外へ出ている距離が Maai 以内。
-- uchi を渡すと、追いかける範囲の中の相手（外へ出ている距離が 0）は、個体から uchi 以内なら AggroRange より遠くても狙える
function Kata.canTarget<K>(candidate: Candidate<K>, params: Params?, uchi: number?): boolean
	local p = params or Config.Kata
	if uchi and candidate.beyond <= UCHI_TOLERANCE and candidate.distance <= uchi then
		return true
	end
	return candidate.distance <= p.AggroRange and candidate.beyond <= p.Maai
end

-- 先に狙う相手（yusen が true を返す相手）に狙える相手がいれば、その相手だけに絞った候補を返す。いなければ candidates のまま。
-- 敵軍の上忍と首領が、出撃メンバーを狙える間は下忍の体より先に狙うのに使う（#102 の PM判断 2026-11-15）
function Kata.yusenKoho<K>(
	candidates: { Candidate<K> },
	yusen: (key: K) -> boolean,
	params: Params?,
	uchi: number?
): { Candidate<K> }
	local shibori: { Candidate<K> } = {}
	for _, candidate in candidates do
		if yusen(candidate.key) and Kata.canTarget(candidate, params, uchi) then
			table.insert(shibori, candidate)
		end
	end
	return if #shibori > 0 then shibori else candidates
end

-- 決まった相手 nerai（窮地で囲んだ将。#651）を先に狙う個体の候補。nerai を狙えるなら、nerai と、最後に攻撃してから AttackerMemory
-- 秒以内の相手 attacker だけに絞る（chooseTarget は attacker を先に選ぶので、斬りかかった人が引き付けている間は nerai から離れ、
-- 攻撃が止めば nerai へ戻る）。nerai がいないか狙えなければ nil（呼ぶ側のふだんの決まりで選ぶ）
function Kata.neraiKoho<K>(
	candidates: { Candidate<K> },
	nerai: K?,
	attacker: Attacker<K>?,
	now: number,
	params: Params?,
	uchi: number?
): { Candidate<K> }?
	local p = params or Config.Kata
	local nerau = false
	local result: { Candidate<K> } = {}
	for _, candidate in candidates do
		if nerai ~= nil and candidate.key == nerai then
			nerau = Kata.canTarget(candidate, p, uchi)
			table.insert(result, candidate)
		elseif attacker and candidate.key == attacker.key and now - attacker.at <= p.AttackerMemory then
			table.insert(result, candidate)
		end
	end
	return if nerau then result else nil
end

-- 狙う相手を選ぶ。current は今狙っている相手、attacker は最後に攻撃してきた相手、uchi は追いかける範囲の中の相手を狙える
-- 距離（canTarget。迎え撃ちの間だけ渡す）。狙える相手がいなければ nil
function Kata.chooseTarget<K>(
	candidates: { Candidate<K> },
	current: K?,
	attacker: Attacker<K>?,
	now: number,
	params: Params?,
	uchi: number?
): K?
	local p = params or Config.Kata
	local nearest: Candidate<K>? = nil
	local kept: Candidate<K>? = nil
	local attacked: Candidate<K>? = nil
	for _, candidate in candidates do
		if Kata.canTarget(candidate, p, uchi) then
			if nearest == nil or candidate.distance < nearest.distance then
				nearest = candidate
			end
			if current ~= nil and candidate.key == current then
				kept = candidate
			end
			if attacker and candidate.key == attacker.key then
				attacked = candidate
			end
		end
	end
	if attacker and attacked and now - attacker.at <= p.AttackerMemory then
		return attacked.key
	end
	if kept and nearest and kept.distance - nearest.distance < p.SwitchMargin then
		return kept.key
	end
	return if nearest then nearest.key else nil
end

-- 個体の今の位置 here から、狙う相手の中心 target へ近づいて止まる位置。相手から Maai だけ手前（個体の側）で、
-- 追いかける範囲 clamp の外なら範囲の縁へ寄せる。相手と同じ位置にいるときは、東へ Maai だけ離れる
function Kata.approachPoint(here: Point, target: Point, clamp: Clamp, params: Params?): Point
	local p = params or Config.Kata
	local dx, dz = here.x - target.x, here.z - target.z
	local distance = math.sqrt(dx * dx + dz * dz)
	local awayX, awayZ = 1, 0
	if distance > 1e-6 then
		awayX, awayZ = dx / distance, dz / distance
	end
	return clamp({ x = target.x + awayX * p.Maai, z = target.z + awayZ * p.Maai })
end

-- 仮の役 characterId の試験用の型（Kari の Yaku で引いた人物の型。#194）。仮の役でなければ nil
function Kata.kariOf(characterId: string?, params: Params?): { [string]: Def }?
	local kari = (params or Config.Kata).Kari
	local yaku = if kari and characterId then kari.Yaku[characterId] else nil
	return if kari and yaku then kari.Kata[yaku] else nil
end

-- 型 ID kataId が試験用の型（Kari）なら、その人物（Kari の Kata の鍵）。違えば nil
function Kata.kariYakuOf(kataId: string, params: Params?): string?
	local kari = (params or Config.Kata).Kari
	for yaku, list in if kari then kari.Kata else {} do
		if list[kataId] then
			return yaku
		end
	end
	return nil
end

-- キャラクター characterId が型 kataId を出してよいか。試験用の型（Kari）はその人物の仮の役だけ。ほかの型は誰でも（首領だけの型は
-- 呼ぶ側が確かめる）
function Kata.kariDaseru(characterId: string, kataId: string, params: Params?): boolean
	if not Kata.kariYakuOf(kataId, params) then
		return true
	end
	local list = Kata.kariOf(characterId, params)
	return list ~= nil and list[kataId] ~= nil
end

-- 試験用の型を入れている間、キャラクター characterId が右手の武器を見えなくする仮の役か（Kari の BukiNashi にその人物がある。
-- #194 の PM判断 2026-11-20 13:45。咲耶と岩爺の代役の忍者刀）。仮の役でなければ false
function Kata.kariBukiNashi(characterId: string?, params: Params?): boolean
	local kari = (params or Config.Kata).Kari
	local yaku = if kari and characterId then kari.Yaku[characterId] else nil
	local nashi = if kari then kari.BukiNashi else nil
	return yaku ~= nil and nashi ~= nil and nashi[yaku] == true
end

-- ステージ stageId に出撃したときから、仮の役の試験用の型を入れておくか（Kari の Stage。#194 の PM追記 2026-11-23）
function Kata.kariKiteiOf(stageId: string?, params: Params?): boolean
	local kari = (params or Config.Kata).Kari
	local stage = if kari then kari.Stage else nil
	return stageId ~= nil and stage ~= nil and stage[stageId] == true
end

-- キャラクター characterId の人物の型の表（型 ID → 型）。Kojin（敵軍の将の決まりが掛かる人物）か MikataKojin（味方の人物。
-- 令・結・餡音・紫苑）に ID のある人物だけが持ち、無ければ nil（上忍の共通の型で戦う）。人物の型を引く口はここ 1 つで、
-- 上忍の個体（listOf・get）も付いてくる人物（Tsuiju.kataListOf）もここから読む（#332）
function Kata.kojinOf(characterId: string?, params: Params?): { [string]: Def }?
	local p = params or Config.Kata
	if not characterId then
		return nil
	end
	local kojin = if p.Kojin then p.Kojin[characterId] else nil
	if kojin then
		return kojin
	end
	return if p.MikataKojin then p.MikataKojin[characterId] else nil
end

-- 人物の型を持つキャラクターの ID（Kojin と MikataKojin。ID の順）
function Kata.kojinIds(params: Params?): { string }
	local p = params or Config.Kata
	local ids: { string } = {}
	local mita: { [string]: boolean } = {}
	for _, hyo in { p.Kojin or {}, p.MikataKojin or {} } do
		for characterId in hyo do
			if not mita[characterId] then
				mita[characterId] = true
				table.insert(ids, characterId)
			end
		end
	end
	table.sort(ids)
	return ids
end

-- 出せる型を ID の順に並べる。上忍は Jonin の型だけ、首領は Shuryo の型も足す。
-- 人物の型（kojinOf。Kojin か MikataKojin）を持つキャラクター characterId は、その型だけ。
-- kari が true のときだけ、仮の役の試験用の型（kariOf）を加える（省くか false なら今までどおりで、Kari の表を見ない）
function Kata.listOf(shuryo: boolean, params: Params?, characterId: string?, kari: boolean?): { Entry }
	local p = params or Config.Kata
	local entries: { Entry } = {}
	local kojin = Kata.kojinOf(characterId, p)
	if kojin then
		for id, def in kojin do
			table.insert(entries, { id = id, def = def, shuryo = false })
		end
	else
		for id, def in p.Jonin do
			table.insert(entries, { id = id, def = def, shuryo = false })
		end
		if shuryo then
			for id, def in p.Shuryo do
				table.insert(entries, { id = id, def = def, shuryo = true })
			end
		end
	end
	if kari then
		for id, def in Kata.kariOf(characterId, p) or {} do
			table.insert(entries, { id = id, def = def, shuryo = false })
		end
	end
	table.sort(entries, function(a, b)
		return a.id < b.id
	end)
	return entries
end

-- 型 ID の型。無い ID は nil
function Kata.get(id: string, params: Params?): Entry?
	local p = params or Config.Kata
	local jonin = p.Jonin[id]
	if jonin then
		return { id = id, def = jonin, shuryo = false }
	end
	local shuryo = p.Shuryo[id]
	if shuryo then
		return { id = id, def = shuryo, shuryo = true }
	end
	for _, hyo in { p.Kojin or {}, p.MikataKojin or {} } do
		for _, kojin in hyo do
			local def = kojin[id]
			if def then
				return { id = id, def = def, shuryo = false }
			end
		end
	end
	local kari = p.Kari
	for _, list in if kari then kari.Kata else {} do
		local def = list[id]
		if def then
			return { id = id, def = def, shuryo = false }
		end
	end
	return nil
end

-- キャラクター characterId の、型の待ち（Machi・HajimeMachi）に掛ける倍率（Config.luau の Kata 節の MachiBairitsu。#202）。
-- 表に無いキャラクターと、ID を渡さないときは 1（今までどおり）。型の表を写さずに、同じ型を人ごとに違う間隔で出させる
function Kata.machiBairitsuOf(characterId: string?): number
	local hyo = Config.Kata.MachiBairitsu
	return if characterId and hyo then hyo[characterId] or 1 else 1
end

-- キャラクター characterId が型 def を出した後、同じ型を選べるようになるまでの秒（Machi に倍率を掛ける）。Machi の無い型は nil
function Kata.machiByoOf(def: Config.KataDef, characterId: string?): number?
	local machi = def.Machi
	return if machi then machi * Kata.machiBairitsuOf(characterId) else nil
end

-- 型の一覧 entries の、個体が時刻 now に出たときの、選べるようになる時刻の表（HajimeMachi のある型だけ。choose に渡す）。
-- characterId を渡すと、そのキャラクターの倍率（machiBairitsuOf）を掛ける
function Kata.machiOf(entries: { Entry }, now: number, characterId: string?): { [string]: number }
	local machi: { [string]: number } = {}
	local bairitsu = Kata.machiBairitsuOf(characterId)
	for _, entry in entries do
		local hajime = entry.def.HajimeMachi
		if hajime then
			machi[entry.id] = now + hajime * bairitsu
		end
	end
	return machi
end

-- 型 def の当たりの種類（Config.luau の TekiGuard 節の Fusegu の鍵。ガードの構えで防げるかを決める）。無双（発動音の型。
-- MusouHatsudo）は Musou、ほかの型（通常・チャージ）と、型が分からない当たりは Kata
function Kata.kogekiOf(def: Def?): string
	return if def and def.MusouHatsudo then "Musou" else "Kata"
end

-- entries から無双（発動音の型。MusouHatsudo）を除いた一覧。プレイヤーを狙わないときの抽選に使う（#108）
function Kata.musouNashi(entries: { Entry }): { Entry }
	local list: { Entry } = {}
	for _, entry in entries do
		if not entry.def.MusouHatsudo then
			table.insert(list, entry)
		end
	end
	return list
end

-- entries から型 kataId を除いた一覧。体力で 1 度だけ出す型（#693。KataOugi.luau）を、普段の抽選と敵のガードの反撃で選ばないのに
-- 使う。kataId が nil（行の無い将）なら entries をそのまま返す
function Kata.nozoku(entries: { Entry }, kataId: string?): { Entry }
	if not kataId then
		return entries
	end
	local list: { Entry } = {}
	for _, entry in entries do
		if entry.id ~= kataId then
			table.insert(list, entry)
		end
	end
	return list
end

-- entries から狙撃の型（#409。欄 Sogeki）を除いた一覧。同じ将の段の表の狙撃が狙っている（か、狙撃の型の狙う秒の内に狙い
-- 始める）間の抽選に使う（同じ将の狙撃の帯は同時に 1 本まで。決めるのは TobidoguService.kataSogekiEraberuKa）
function Kata.sogekiNashi(entries: { Entry }): { Entry }
	local list: { Entry } = {}
	for _, entry in entries do
		if not entry.def.Sogeki then
			table.insert(list, entry)
		end
	end
	return list
end

-- entries の狙撃の型（#409。欄 Sogeki）の予備動作（狙う秒）の長いほう。狙撃の型が無ければ nil
function Kata.sogekiByoOf(entries: { Entry }): number?
	local byo: number? = nil
	for _, entry in entries do
		local yobi = entry.def.YobiDosa
		if entry.def.Sogeki and (byo == nil or yobi > byo) then
			byo = yobi
		end
	end
	return byo
end

-- 型 def を出し終えたときに続けて出す型。続きが無いか、相手までの水平の距離 distance が続きの型の間合いの外なら nil
function Kata.tsugiOf(def: Def, distance: number, params: Params?): Entry?
	local tsugi = def.Tsugi
	local entry = if tsugi then Kata.get(tsugi, params) else nil
	if not entry or distance > entry.def.Maai then
		return nil
	end
	return entry
end

-- 型 entry が、狙う相手までの水平の距離 distance の抽選（choose）で候補から外れる理由。候補に入るなら nil。
-- Toi は型の Maai より遠い、Chikai は MaaiUchi より近い、Omomi は重みが 0（続きでだけ出す型）、Machi は Machi・HajimeMachi で
-- 待っている（machi の表の時刻が now より後）。choose がこの関数で候補を決め、確認用の記録（erabiKiroku）も同じ関数で数える
function Kata.hazureRiyuOf(entry: Entry, distance: number, machi: { [string]: number }?, now: number?): string?
	if distance > entry.def.Maai then
		return "Toi"
	end
	if distance < (entry.def.MaaiUchi or 0) then
		return "Chikai"
	end
	if entry.def.Weight <= 0 then
		return "Omomi"
	end
	local machiAt = if machi then machi[entry.id] else nil
	if machiAt ~= nil and now ~= nil and now < machiAt then
		return "Machi"
	end
	return nil
end

-- 抽選の記録（確認用。窓口の DumpJoninKotai の erabi。#298）。kaisu は抽選した回数、kyoriWa・kyoriMin・kyoriMax は抽選した時の
-- 狙う相手までの水平の距離の合計・最小・最大、kata は型 ID ごとの回数（Koho 候補に入った・Eranda 選んだ・hazureRiyuOf の理由・
-- MusouFuka 無双を選べない相手だった・SogekiFuka 同じ将の段の表の狙撃と重なるので狙撃の型を選べなかった。#409）
export type ErabiKiroku = {
	kaisu: number,
	kyoriWa: number,
	kyoriMin: number,
	kyoriMax: number,
	kata: { [string]: { [string]: number } },
}

-- 抽選 1 回を記録 kiroku に足して返す（kiroku が nil なら新しく作る）。entries は無双を除く前の一覧、musouFuka は無双を選べない
-- 相手だったか（狙う相手がプレイヤーでない・気絶している人が届く所にいる）、eranda は choose が返した型 ID。sogekiFuka は
-- 狙撃の型を選べなかったか（同じ将の段の表の狙撃と重なる。#409。Kata.sogekiNashi で除いた抽選）。間合い・待ちで外れて
-- いない狙撃の型を SogekiFuka と数える
function Kata.erabiKiroku(
	kiroku: ErabiKiroku?,
	entries: { Entry },
	distance: number,
	machi: { [string]: number }?,
	now: number?,
	musouFuka: boolean,
	eranda: string?,
	sogekiFuka: boolean?
): ErabiKiroku
	local k: ErabiKiroku = kiroku or { kaisu = 0, kyoriWa = 0, kyoriMin = math.huge, kyoriMax = 0, kata = {} }
	k.kaisu += 1
	k.kyoriWa += distance
	k.kyoriMin = math.min(k.kyoriMin, distance)
	k.kyoriMax = math.max(k.kyoriMax, distance)
	for _, entry in entries do
		-- 狙撃の型を選べなかったのは、ほかの理由で外れなかった（候補に入るはずだった）時だけ数える
		local riyu = if musouFuka and entry.def.MusouHatsudo
			then "MusouFuka"
			else Kata.hazureRiyuOf(entry, distance, machi, now) or (if sogekiFuka and entry.def.Sogeki
				then "SogekiFuka"
				else "Koho")
		local kazu = k.kata[entry.id]
		if not kazu then
			kazu = {}
			k.kata[entry.id] = kazu
		end
		kazu[riyu] = (kazu[riyu] or 0) + 1
		if eranda == entry.id then
			kazu.Eranda = (kazu.Eranda or 0) + 1
		end
	end
	return k
end

-- 狙う相手までの水平の距離 distance で、間合い（型の Maai）に入っている型から、重みに比例して1つ選んで型 ID を返す。
-- roll は 0 以上 1 未満の乱数。間合いに入っている型が無ければ nil。近すぎる相手へ出さない型（MaaiUchi）は除く。
-- machi を渡すと、表の時刻が now より後の型（Machi・HajimeMachi で待っている型）も除く（外す決まりは hazureRiyuOf）
function Kata.choose(
	entries: { Entry },
	distance: number,
	roll: number,
	machi: { [string]: number }?,
	now: number?
): string?
	local usable: { Entry } = {}
	local total = 0
	for _, entry in entries do
		if Kata.hazureRiyuOf(entry, distance, machi, now) == nil then
			table.insert(usable, entry)
			total += entry.def.Weight
		end
	end
	if #usable == 0 then
		return nil
	end
	local remaining = roll * total
	for _, entry in usable do
		remaining -= entry.def.Weight
		if remaining < 0 then
			return entry.id
		end
	end
	-- 浮動小数の端数で選び切れなかったら、最後の型
	return usable[#usable].id
end

-- 型を行動のタイムラインにする。発生（Startup）が予備動作で、判定（Hits）は予備動作の後 Delay 秒で出る。
-- 時間は攻撃の速さ attackSpeed（省くと 1）で割る。判定の時刻は ActionState.hits、全体の長さは ActionState.duration で求める。
-- 割らない型（Tosoku。#194 の試験用の型）は、攻撃の速さによらず書いた秒のまま。
-- hayasa は型の速さ（将の強さの組の欄 KataHayasa。hayasaOf。#426。省くと 1 で今までどおり）。割らない型にも掛かり、大技
-- （KataHayasa.ogataKa）は予備動作を縮めず、その後だけを速くする（写しは utsushiOf。KataHayasa.luau）
function Kata.timelineOf(def: Def, attackSpeed: number?, hayasa: number?): ActionState.Timeline
	local timeline: ActionState.Timeline = {
		Startup = def.YobiDosa,
		Active = def.Active,
		Recovery = def.Recovery,
		CancelFrom = def.YobiDosa + def.Active + def.Recovery,
		Advance = 0,
		Hits = def.Hits,
	}
	local moto = ActionState.scale(timeline, if def.Tosoku then 1 else attackSpeed or 1)
	return KataHayasa.timelineOf(moto, KataHayasa.utsushiOf(KataHayasa.ogataKa(def), moto.Startup, hayasa))
end

-- 型 def の同心円の衝撃波（判定の Nami）が、判定の時刻から外周まで広がる秒。攻撃の速さ attackSpeed で割った後で、型の速さ
-- （#426）を掛ける前の Active（#451 の PM判断 2026-12-09。地を走る輪は飛ぶ物と同じに扱い、型の速さで速くしない）。
-- サーバーの波（namiWoHashiraseru）と、波に合わせて走る飾り（描き手の bamen.namiByo）は、どちらもこの秒を使う
function Kata.namiByoOf(def: Def, attackSpeed: number?): number
	return Kata.timelineOf(def, attackSpeed).Active
end

-- タイムライン timeline（型の速さで写した後）の型の、最後の衝撃波が外周に着く時刻（型を出し始めてからの秒）。波は判定の時刻から
-- namiByo 秒（namiByoOf）で広がる。衝撃波の判定の無い型は nil
function Kata.namiOwariOf(timeline: ActionState.Timeline, namiByo: number): number?
	local owari: number? = nil
	local hits = timeline.Hits or {}
	for index, times in Kata.hitTimesOf(timeline) do
		if hits[index].Nami then
			for _, at in times do
				owari = math.max(owari or 0, at + namiByo)
			end
		end
	end
	return owari
end

-- 型 def をタイムライン timeline（型の速さで写した後）・攻撃の速さ attackSpeed で出す時の、判定の終わり（型を出し始めて
-- からの秒）。踏ん張り（Hirumi.kataTaeruMade）と無双の無敵はここまで続く。Startup + Active と、衝撃波が外周に着く時刻
-- （namiOwariOf）の遅いほう。型の速さで判定が縮んでも、輪が外周に着くまでのけぞらない（速さ 1 と同じ。#451 の PM判断
-- 2026-12-09 17:10）。衝撃波の無い型は Startup + Active のまま
function Kata.hanteiOwariOf(def: Def, timeline: ActionState.Timeline, attackSpeed: number?): number
	local owari = timeline.Startup + timeline.Active
	local nami = Kata.namiOwariOf(timeline, Kata.namiByoOf(def, attackSpeed))
	if nami and nami > owari then
		return nami
	end
	return owari
end

-- 強さの組 tsuyosa（部隊の tsuyosa → 将の今の組。Jonin.luau）の型の速さ（#426。Stats 節の TsuyosaKumi の組の欄 KataHayasa）。
-- 組の無い将・表に無い組・欄の無い組は 1（今までどおり）
function Kata.hayasaOf(tsuyosa: string?, hyo: { [string]: { [string]: number } }?): number
	return KataHayasa.bairitsuOf(tsuyosa, hyo)
end

-- 人物 hitoId の型の速さ。人物の標準の速さ（Stats 節の HitoHayasa の KataHayasa）を持つ人物はその値で、ステージや強さの組
-- tsuyosa によらない。持たない人物は組の値（hayasaOf）。上忍・首領の個体と付いてくる人物の型はこれを使う
function Kata.hitoHayasaOf(hitoId: string, tsuyosa: string?): number
	return KataHayasa.hitoBairitsuOf(hitoId, tsuyosa)
end

-- 型 def を攻撃の速さ attackSpeed・型の速さ hayasa で出すときの、実時間から表の時間への写し（timelineOf が使ったものと同じ。
-- #426）。等倍なら nil。サーバーが型の始めに個体へ書き（KataHayasa.kaku）、骨の動きを流す側が読む
function Kata.utsushiOf(def: Def, attackSpeed: number?, hayasa: number?): KataHayasa.Utsushi?
	local yobi = def.YobiDosa / (if def.Tosoku then 1 else attackSpeed or 1)
	return KataHayasa.utsushiOf(KataHayasa.ogataKa(def), yobi, hayasa)
end

-- 個体 model に書いてある型の速さ（KataHayasa.HAYASA。無ければ nil = 等倍）。型の見た目を描く側が、個体の攻撃の速さと一緒に
-- timelineOf へ渡して、サーバーと同じ秒を引く（#426）
function Kata.kotaiHayasaOf(model: any): number?
	return KataHayasa.hayasaOf(model)
end

-- 型のタイムライン timeline の判定ごと（Hits の順）の、判定が出る時刻（型を出し始めてからの秒）の並び。繰り返す判定は回数だけ並べる
function Kata.hitTimesOf(timeline: ActionState.Timeline): { { number } }
	local list: { { number } } = {}
	for index, hit in timeline.Hits or {} do
		local times: { number } = {}
		for count = 1, hit.Repeat or 1 do
			table.insert(times, timeline.Startup + (hit.Delay or 0) + (count - 1) * (hit.Interval or 0))
		end
		list[index] = times
	end
	return list
end

-- 型 def をタイムライン timeline（timelineOf。攻撃の速さで割ったもの）で出すときの、踏み込みの計画と、狙いを固定する時刻
-- （型を出し始めてからの秒）。判定の時刻ごとに型の Fumikomi スタッドを、判定の時刻に終わる FumikomiJikan 秒で踏み込む。
-- 狙いは最初の判定の NeraiKotei 秒前に固定し（型の Tsuibi が無ければ始めから）、踏み込みはその前には始めない。
-- Fumikomi の無い型は踏み込まない（空の計画）。
-- utsushi は型の速さの写し（utsushiOf。#426。timeline がその写しで実時間に直したもののときに渡す）。計画と狙いを固定する時刻を
-- 表の時間で決めてから実時間に写すので、踏み込む距離は同じで、区間は骨の動きの同じ所に重なる（秒が縮んだ分だけ速く進む）。
-- 3 つ目の返り値は、狙いを固定するまでの向き直り（追尾）の速さに掛ける倍率（縮んだ間に同じ角度まで向き直れる。等倍なら 1）
function Kata.fumikomiOf(
	def: Def,
	timeline: ActionState.Timeline,
	params: Params?,
	utsushi: KataHayasa.Utsushi?
): (Fumikomi.Plan, number, number)
	local p = params or Config.Kata
	local times: { number } = {}
	for _, scheduled in ActionState.hits(timeline) do
		table.insert(times, KataHayasa.motoOf(utsushi, scheduled.at))
	end
	local first = times[1] or KataHayasa.motoOf(utsushi, timeline.Startup)
	local lockAt = Fumikomi.lockAt(first, p.NeraiKotei, def.Tsuibi or 0)
	local plan = Fumikomi.plan(times, def.Fumikomi or 0, p.FumikomiJikan, lockAt)
	if not utsushi then
		return plan, lockAt, 1
	end
	for _, kukan in plan do
		kukan.start = KataHayasa.jitsuOf(utsushi, kukan.start)
		kukan.finish = KataHayasa.jitsuOf(utsushi, kukan.finish)
	end
	return plan, KataHayasa.jitsuOf(utsushi, lockAt), KataHayasa.hiOf(utsushi, 0, lockAt)
end

-- 型 def が、岩と道の障壁の壁に遮られる型か（Saegirareru。#91）
function Kata.saegirareru(def: Def): boolean
	return def.Saegirareru == true
end

-- 型 def の判定を水平の位置 (x, z) から出すときに、判定の形を確かめる相手（HitShape.query に渡す一覧）。岩と道の障壁の壁に
-- 遮られる型（saegirareru。手裏剣打ちと衝撃波。#91 の PM判断 2026-10-29 朝）は、相手の一覧 targets から、(x, z) から相手の位置を
-- 見通せない（見通しを確かめる関数 mitooshi が false を返す）相手を除く。ほかの型と、mitooshi が nil のときは targets のまま。
-- 飛び道具の遅れて届く当たりも、判定を出すこの時に決める（届く時には確かめ直さない）
function Kata.ateruKohoOf<T>(
	def: Def,
	x: number,
	z: number,
	targets: { HitShape.Target<T> },
	mitooshi: Mitooshi?
): { HitShape.Target<T> }
	if not mitooshi or not Kata.saegirareru(def) then
		return targets
	end
	local list: { HitShape.Target<T> } = {}
	for _, target in targets do
		if mitooshi(x, z, target.position.x, target.position.z) then
			table.insert(list, target)
		end
	end
	return list
end

-- 型 def の飛び道具が水平の位置 (x, z) から向き (mukiX, mukiZ) へ飛ぶときに、見通しの届く長さ（#108。手裏剣の見た目を壁の手前で
-- 消す）。遮られる型でないか mitooshi が nil なら nagasa。手前が見通せて先が見通せない境目を半分ずつ狭めて探す（壁は1回越えたら
-- その先も見通せない）
function Kata.todokuNagasaOf(
	def: Def,
	x: number,
	z: number,
	mukiX: number,
	mukiZ: number,
	nagasa: number,
	mitooshi: Mitooshi?
): number
	if not mitooshi or not Kata.saegirareru(def) then
		return nagasa
	end
	if mitooshi(x, z, x + mukiX * nagasa, z + mukiZ * nagasa) then
		return nagasa
	end
	local mieru, mienai = 0, nagasa
	for _ = 1, 8 do
		local naka = (mieru + mienai) / 2
		if mitooshi(x, z, x + mukiX * naka, z + mukiZ * naka) then
			mieru = naka
		else
			mienai = naka
		end
	end
	return mieru
end

-- 水平の向き (x, z) を、上から見て時計回り（北 → 東 → 南。x は東、z は南が +）に kakudo 度回した向き。
-- 窓口 UseKata の向きの指定（相手の方から回す。撮影用。#194）に使う
function Kata.mawasu(x: number, z: number, kakudo: number): (number, number)
	local rad = math.rad(kakudo)
	local cos, sin = math.cos(rad), math.sin(rad)
	return x * cos - z * sin, x * sin + z * cos
end

-- 強さの組の欄の名前: 型の間隔の倍率（Config.luau の Stats 節の TsuyosaKumi の組に書く。能力値ではない。#331）
Kata.KANKAKU_KOMOKU = "KataKankaku"

-- 強さの組 tsuyosa（部隊の tsuyosa → 将の今の組。Jonin.luau）の、型の間隔に掛ける倍率（#331 の PM判断 2026-12-05 13:20）。
-- 組の無い将・表に無い組・欄の無い組は 1（今までどおり）。人物では分けず、同じ人物でも出方（組）で間隔が変わる。
-- 縮むのは型を出し終えてから次の型を選ぶまでの秒だけで、予兆・判定・後隙（timelineOf）と型ごとの待ち（Machi）は変えない
function Kata.kankakuBairitsuOf(tsuyosa: string?, hyo: { [string]: { [string]: number } }?): number
	local kumi = if tsuyosa then (hyo or Config.Stats.TsuyosaKumi)[tsuyosa] else nil
	return if kumi then kumi[Kata.KANKAKU_KOMOKU] or 1 else 1
end

-- 型を出し終えた時刻 finishedAt から、次の型を選べる時刻。Interval 秒に roll（0 以上 1 未満の乱数）× IntervalRandom 秒を足す。
-- bairitsu は間隔に掛ける倍率（kankakuBairitsuOf。省くと 1）
function Kata.nextTime(finishedAt: number, roll: number, params: Params?, bairitsu: number?): number
	local p = params or Config.Kata
	return finishedAt + (p.Interval + roll * p.IntervalRandom) * (bairitsu or 1)
end

-- 型の間隔の記録（確認用。窓口の DumpJoninKotai の kankaku。#331）。bairitsu は最後に掛けた倍率、kaisu は型を出し終えて
-- 間隔を引いた回数、machiWa は引いた間隔（秒）の合計、saigo は最後に引いた間隔、owariAt は最後に出し終えた時刻（次の型の
-- 出し始めで消す）、akiKaisu・akiWa は、出し終えてから次の型を抽選で出し始めるまでの実際の秒を測った回数と合計
export type KankakuKiroku = {
	bairitsu: number,
	kaisu: number,
	machiWa: number,
	saigo: number,
	owariAt: number?,
	akiKaisu: number,
	akiWa: number,
}

-- 型を時刻 owariAt に出し終え、次の型を選べる時刻を tsugiAt（nextTime）に決めたことを記録に足して返す（nil なら新しく作る）
function Kata.kankakuOwari(kiroku: KankakuKiroku?, owariAt: number, tsugiAt: number, bairitsu: number): KankakuKiroku
	local k: KankakuKiroku = kiroku or { bairitsu = 1, kaisu = 0, machiWa = 0, saigo = 0, akiKaisu = 0, akiWa = 0 }
	local machi = math.max(tsugiAt - owariAt, 0)
	k.bairitsu = bairitsu
	k.kaisu += 1
	k.machiWa += machi
	k.saigo = machi
	k.owariAt = owariAt
	return k
end

-- 抽選で次の型を時刻 now に出し始めたことを記録に足して返す。前の型を出し終えていなければ（記録が無い・もう数えた）そのまま
function Kata.kankakuHajime(kiroku: KankakuKiroku?, now: number): KankakuKiroku?
	local owariAt = if kiroku then kiroku.owariAt else nil
	if not kiroku or not owariAt then
		return kiroku
	end
	kiroku.akiKaisu += 1
	kiroku.akiWa += math.max(now - owariAt, 0)
	kiroku.owariAt = nil
	return kiroku
end

-- 型の間隔の記録を、窓口で返す形（数だけ）にする。bairitsu は倍率、kaisu は間隔を引いた回数、machi は引いた間隔の平均、
-- saigo は最後に引いた間隔、akiKaisu・aki は実際に空いた秒を測った回数と平均（どれも秒は小数 2 桁）。記録が無ければ nil
function Kata.kankakuDumpOf(kiroku: KankakuKiroku?): { [string]: number }?
	if not kiroku then
		return nil
	end
	local function marume(value: number): number
		return math.floor(value * 100 + 0.5) / 100
	end
	return {
		bairitsu = kiroku.bairitsu,
		kaisu = kiroku.kaisu,
		machi = if kiroku.kaisu > 0 then marume(kiroku.machiWa / kiroku.kaisu) else 0,
		saigo = marume(kiroku.saigo),
		akiKaisu = kiroku.akiKaisu,
		aki = if kiroku.akiKaisu > 0 then marume(kiroku.akiWa / kiroku.akiKaisu) else 0,
	}
end

-- 軍 gun の個体が判定を出したときの仮エフェクト（見た目 Mitame の無い判定に一瞬出す半透明の板）の色（0〜255 の赤・緑・青。
-- Kata 節の HanteiIro。#332）。軍だけで決め、人物・ステージ・型では分けない。味方軍は軍の色（伊賀2 の付いてくる人物の
-- 仮エフェクトと同じ）、敵軍は橙。Color3 にするのは使う側（JoninKotaiService）
function Kata.hanteiIroOf(gun: Gun.Gun, params: Params?): { number }
	local iro = (params or Config.Kata).HanteiIro
	return if gun == "Mikatagun" then iro.Mikatagun else iro.Tekigun
end

return Kata
