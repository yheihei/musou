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
--   2026-11-20 の「立っているだけにしない」の最初の形。助けられる前は上忍・首領を狙わず、助けた後は将の個体も小さい威力で攻撃する）
-- - 人物は自分の部隊を率いる（#197 の本人の試遊 2026-11-23「ただプレイヤーに付く護衛兵扱いではなく、それぞれの軍勢を率いて
--   共闘する」）。部隊が役割と行き先を選び（butaiYakuwariOf）、人物は部隊の位置を陣にして（jinOf）、その周りの敵軍の下忍へ
--   自分から近づいて戦う（hitoSakiOf）。
--   - 付いてくる前（Mamori）は、立つ位置の近くへ来た敵軍の部隊へ向かって交戦し、いなければ立つ位置を守る
--   - 付いてきてから（Kasei・Shugo）は、追う相手の近くに敵軍の部隊がいれば加勢に向かい、いなければ相手の後ろの自分の
--     並びの位置へ集まり直す。追う相手が遠くへ離れたら、交戦をやめて追う（ridatsuKa）。集まり直す間は、人物が並びの位置に
--     先に立ち、部隊がそこへ集まる（TsuijuService）
--   - 段ごとの目標の表（Dankai.luau の gunMokuhyo）のあるステージでは、付いてきてからもリーダーを追わず、独立した軍団として
--     今の段の目標の拠点の持ち場へ進む（mokuhyoKyotenOf・mokuhyoIchiOf。#197 の本人の依頼 2026-11-24）。役割は同じ Kasei・Shugo で、
--     探す中心が自分の部隊の位置、集まる先が目標の持ち場になる。直接は移さず、離れても交戦をやめて追わない（TsuijuService）
--   - 瀕死の人物は敵へ近づかず、陣で戦う（近くへ来た敵は今までどおり攻撃する）
--   - 役割を切り替えても、体力と部隊の兵数はそのまま（部隊は 1 回だけ足し、作り直さない。TsuijuService）
-- - 体力を持ち、敵軍の攻撃で減る（ukeru・shoDamageOf。#159 の PM判断 2026-11-21）。誰か 1 人が 0 になったらチームの敗北。
--   回復はしない。上限の HinshiRate 以下になったら瀕死の合図を 1 回出す（hinshiKa）

local Characters = require("./Characters")
local Config = require("./Config")
local Dankai = require("./Dankai")
local Engun = require("./Engun")
local Kata = require("./Kata")
local Mon = require("./Mon")
local Stats = require("./Stats")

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

-- 人物の定義 teigi の人物が首領の格か（キャラクターの定義表の shuryoKaku。Characters.shuryoKakuKa）。体の反応の入れ物を作る
-- とき（Combat/ShoUke の newBody の shuryo）と、のけぞりの窓を引くとき（ShoUke.hirumiOf = Hirumi.madoOf）に、上忍と首領の個体
-- （Jonin.shuryoKakuKa）と同じ所へ渡す（#215。サービスの中で人物 ID・ステージ ID の分岐では決めない）。#243 の PM判断
-- 2026-12-03 17:10 の do 2 で、欄を段の表の tsuiju からキャラクターの定義表へ移した（部隊の将も同じ欄を読む）
function Tsuiju.shuryoKakuKa(teigi: Dankai.Tsuiju): boolean
	return Characters.shuryoKakuKa(teigi.id)
end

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

-- 独立した軍団として動く人物 hitoId が、段の目標 mokuhyo（Dankai.luau の gunMokuhyo の今の段）で目指す拠点の ID（#197 の本人の
-- 依頼 2026-11-24「一個の軍団として、ストーリーに沿った動きをしてほしい。プレイヤーに付き従う必要はない」）。人物ごとの並び
-- （無ければ段の並び）の先頭から、まだ済んでいないもの（sundaKa が false を返す拠点。助けに行く砦・攻める砦）を選ぶ。
-- 全部が済んでいれば先頭。目標が無ければ nil（呼ぶ側が前の目標のままにする）。済んだ拠点は、味方軍が 1 度落とした拠点
-- （DankaiService.seiatsuZumi。敵軍に取り返されても済んだままなので、助け終えた砦へ戻らない）。毎回決めるので、砦を落とす順が
-- どちらでも、落とした砦の次へ向かう
function Tsuiju.mokuhyoKyotenOf(
	mokuhyo: Dankai.GunMokuhyo?,
	hitoId: string,
	sundaKa: (kyotenId: string) -> boolean
): string?
	if not mokuhyo then
		return nil
	end
	local narabi = (if mokuhyo.hito then mokuhyo.hito[hitoId] else nil) or mokuhyo.kyoten
	for _, kyotenId in narabi do
		if not sundaKa(kyotenId) then
			return kyotenId
		end
	end
	return narabi[1]
end

-- 独立した軍団の人物（並びの番号 ban。1 から kazu まで）の、目標の拠点の中心 (cx, cz) の周りの持ち場。付いてくる前に立つ位置と
-- 同じ間隔（TachiKankaku）で、中心をはさんで x の向きに並ぶ。人物の部隊もここを目指し、人物は部隊の位置を陣にする
function Tsuiju.mokuhyoIchiOf(cx: number, cz: number, ban: number, kazu: number): (number, number)
	return Tsuiju.tachiOf(cx, cz, ban, kazu)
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

-- 名札の文。部隊を持つ人物も表示名だけ（#200 の本人の依頼 2026-11-27「名前の後に兵数を表示しているけど、あれはいらない。
-- 伊賀1と同じように名前だけでいい」。前は「令 兵20」と残りの兵数を書いた）。残りの兵数は、両軍総兵力の味方軍の数
-- （Gundan.sotoHeiOf）と、体の Attribute の Heisu、窓口 DumpTsuiju で読める
function Tsuiju.nameTagOf(displayName: string): string
	return displayName
end

-- 人物がまだ戦場に出ていない（出番の前）か（#200 の PM判断 2026-11-28。本人「今いる味方の兵数で」）。付いてくる前の人物のうち、
-- 囲まれている人物（段の表の tsuiju の kakomare）は助けられる前から戦場で戦っているので出番の前ではない。囲まれていない
-- 人物（戦の途中で駆けつける人物）は、付く（tsuiju が true になる）までが出番の前。出番の前の人物の部隊は、両軍総兵力に
-- 数えない（Gundan.sotoHeiOf。付いた時に足す。援軍が数で見える）
function Tsuiju.debanMaeKa(kakomare: boolean?, tsuiju: boolean): boolean
	return not tsuiju and kakomare ~= true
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

-- 位置 (ax, az) と (bx, bz) の間に、閉じた門の壁の線（kabe は、閉じた門の並び）があるか（Mon.hedateru）。線の上は隔てない
function Tsuiju.hedateKa(ax: number, az: number, bx: number, bz: number, kabe: { Mon.Kabe }): boolean
	for _, mon in kabe do
		if Mon.hedateru(mon, ax, az, bx, bz) then
			return true
		end
	end
	return false
end

-- 人物（位置 a）から見た敵軍の将の個体（位置 b）を、的にできない訳（#361 の PM判断 2026-12-06 03:20 の side 5。hitoSakiOf の
-- mato の saegi）。間に閉じた門の壁の線があれば MonNoMuko（進路と同じ hedateKa。開いた門・線の上は隔てない）、mieru が
-- false（呼ぶ側が、上忍と首領の個体が相手を選ぶ時と同じ見通しで確かめた。道の障壁の壁・落石の岩）なら Mienai。
-- 的にできれば nil
function Tsuiju.shoSaegiOf(
	ax: number,
	az: number,
	bx: number,
	bz: number,
	kabe: { Mon.Kabe },
	mieru: boolean
): Engun.Saegi?
	if Tsuiju.hedateKa(ax, az, bx, bz, kabe) then
		return "MonNoMuko"
	end
	return if mieru then nil else "Mienai"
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

-- 攻撃の的（敵軍の下忍の個体）。位置と体の半径。sho は敵軍の将（上忍・首領）の個体か（hitoSakiOf が、近づく決まりを
-- 分けるのに読む。#361。省くと下忍の個体）。将の的には、呼ぶ側が次の 2 つを書ける（#361 の PM判断 2026-12-06 03:20。
-- 省くと今までどおり）: mukatteiru は、前の判断で、ほかに戦う相手がいなくてこの将へ向かっていたか（side 1）。saegi は、
-- 人物から見て閉じた門の壁の線の向こう（MonNoMuko）か、道の障壁の壁・落石の岩で見通せない（Mienai）か（side 5。
-- shoSaegiOf）
export type Mato = {
	x: number,
	z: number,
	radius: number,
	sho: boolean?,
	mukatteiru: boolean?,
	saegi: Engun.Saegi?,
}

-- hitoSakiOf が歩く先を決めた時の判断（#361 の確認用。DumpTsuiju の shoHandan）。aiteAri はほかに戦う相手（陣の近くの
-- 敵軍の下忍）がいたか、geninKyori はその下忍のうち人物に一番近い体までの距離（中心まで。いなければ nil）、sho は
-- mato の中の番号ごとの、敵軍の将への判断の訳（Engun.Handan）と人物からの距離（中心まで）
export type HitoHandan = {
	aiteAri: boolean,
	geninKyori: number?,
	sho: { [number]: { handan: Engun.Handan, kyori: number } },
}

-- 体の半径 radius の相手までの、体の縁からの水平の距離（重なっていれば 0）。(dx, dz) は相手までの水平の差
local function fuchiKyori(dx: number, dz: number, radius: number): number
	return math.max(math.sqrt(dx * dx + dz * dz) - radius, 0)
end

-- 攻撃を始められるか。saigo は前に攻撃を始めた時刻（まだなら nil）。攻撃しない設定（Kogeki の Suru）なら false
function Tsuiju.kogekiDekiruka(saigo: number?, now: number): boolean
	local params = Config.Tsuiju.Kogeki
	return params.Suru and (saigo == nil or now - saigo >= params.Kankaku)
end

-- 人物 id が出す型の一覧（#206・#207）。人物の型（Kata.kojinOf。Kata 節の Kojin か MikataKojin に ID のある人物）を持つ人物だけが
-- 型を持ち、無双乱舞（MusouHatsudo）の型は除く（上忍の味方と同じ）。型の表は上忍の個体と同じ口（Kata.listOf）から読み、
-- ここには持たない（#332。令・結・餡音・紫苑は伊賀3 の部隊の将としても同じ型を出す）。
-- 型で戦わない設定（Tsuiju 節の Kata の Suru が false）と、型の無い人物は空（単発の攻撃のまま）
function Tsuiju.kataListOf(id: string, kata: Config.KataSection?, params: Config.TsuijuSection?): { Kata.Entry }
	local p = params or Config.Tsuiju
	local k = kata or Config.Kata
	if not p.Kata.Suru or not Kata.kojinOf(id, k) then
		return {}
	end
	return Kata.musouNashi(Kata.listOf(false, k, id))
end

-- 人物 id の型 def の続きの型（Tsugi）。相手までの距離 kyori が続きの型の間合いの外か、続きが無ければ nil。
-- 続きの型は、その人物の型の一覧（kataListOf）から引く
function Tsuiju.kataTsugiOf(
	id: string,
	def: Config.KataDef,
	kyori: number,
	kata: Config.KataSection?,
	params: Config.TsuijuSection?
): Kata.Entry?
	local tsugi = def.Tsugi
	if not tsugi then
		return nil
	end
	for _, entry in Tsuiju.kataListOf(id, kata, params) do
		if entry.id == tsugi then
			return if kyori <= entry.def.Maai then entry else nil
		end
	end
	return nil
end

-- 型で戦う人物か（kataListOf が空でない）
function Tsuiju.kataMotsuka(id: string, kata: Config.KataSection?, params: Config.TsuijuSection?): boolean
	return #Tsuiju.kataListOf(id, kata, params) > 0
end

-- 人物 id の、型の威力に掛ける攻撃力と、型の秒を割る攻撃の速さ（Tsuiju 節の Kata。書いていない人物は KogekiKitei と 1。
-- 攻撃の速さは、人物の標準の速さ（Stats 節の HitoHayasa の AttackSpeed）を持つ人物はその値）
function Tsuiju.kataKogekiOf(id: string, params: Config.TsuijuSection?): number
	local p = (params or Config.Tsuiju).Kata
	return p.Kogeki[id] or p.KogekiKitei
end

function Tsuiju.kataHayasaOf(id: string, params: Config.TsuijuSection?): number
	local hito = Stats.hitoHayasaOf(id)
	return if hito then hito.AttackSpeed else (params or Config.Tsuiju).Kata.Hayasa[id] or 1
end

-- 型を選ぶ相手。(hx, hz) から体の縁までの水平の距離が Nerau 以内で一番近い相手の、mato の中の番号とその距離
-- （同じ距離は先の番号。誰もいなければ nil）
function Tsuiju.kataAiteOf(hx: number, hz: number, mato: { Mato }, params: Config.TsuijuSection?): (number?, number)
	local best: number? = nil
	local bestKyori = (params or Config.Tsuiju).Kata.Nerau
	for index, item in mato do
		local dx, dz = item.x - hx, item.z - hz
		local kyori = math.max(math.sqrt(dx * dx + dz * dz) - item.radius, 0)
		if kyori <= bestKyori and (best == nil or kyori < bestKyori) then
			best, bestKyori = index, kyori
		end
	end
	return best, bestKyori
end

-- とどめを刺さない側の当たりが、敵軍の将（上忍・首領）に入ったときに渡す威力（防御で軽減する前）。とどめを刺さない側は
-- 付いてくる人物の型・単発の攻撃（TsuijuService）と、その人物の部隊の下忍の 1 撃（JoninService.semeDamageOf）と、
-- ほかに戦う相手がいなくて敵軍の将へ向かった味方軍の将の個体の型（#361。JoninKotaiService の engunAiteOf。
-- Engun.todomeNashi）の 4 つで、
-- とどめの扱いはここだけで決める（#214 の PM判断。#197 の本人の判断 2026-11-29「味方は加勢、とどめはプレイヤー」、
-- #206・#207）。いつもの小さい威力 damage（Shinro の ShoDamage・GoeiHeiShoDamage）のままで、将の残りの体力 health を
-- 1 より下へ減らす分は渡さない。もう 1 以下なら 0（当てない。呼ぶ側は被ダメージの受け口を呼ばず、光・音・反応も出さない）。
-- 受け口の軽減（Stats.damage）は渡した威力を増やさず、下限は Stats 節の MinDamage 1 なので、この威力で将は倒れない
-- （体力が 1〜2 の間の端数のときだけ、下限の 1 で 1 より下の端数まで減る。0 にはならない）。
-- 味方軍の将の加勢のうち道中の決まり（加勢の枠）で入った将と、味方軍の部隊（軍団の部隊・砦の守備・同行する首領の直属の
-- 部隊）の下忍の 1 撃、画面の外のデータの戦いはここを通らない（とどめを刺せる）
function Tsuiju.shoHeDamageOf(health: number, damage: number): number
	return math.max(math.min(damage, health - 1), 0)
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

-- 体力 health の人物が ryo のダメージを受けた後の体力と、実際に減った量。下限 kagen（省くと 0）より下へは減らさず、もう
-- 下限以下の人物と、0 以下・数でない ryo では減らない（減った量 0）。回復（負の ryo）もしない
function Tsuiju.ukeru(health: number, ryo: number, kagen: number?): (number, number)
	local shita = math.max(kagen or 0, 0)
	if health <= shita or ryo ~= ryo or ryo <= 0 then
		return math.max(health, 0), 0
	end
	local nokori = math.max(health - ryo, shita)
	return nokori, health - nokori
end

-- 囲まれている人物（段の表の tsuiju の kakomare。#199）の、今の体力の下限。助けられる前（tsuiju が false）は上限の
-- KagenRate（出どころを問わず、これより下へ減らない。負けにならない）、助けた後と、囲まれていない人物は 0
function Tsuiju.kagenOf(kakomare: boolean?, tsuiju: boolean): number
	if kakomare == true and not tsuiju then
		return Config.Tsuiju.Tairyoku.Max * Config.Tsuiju.Kakomare.KagenRate
	end
	return 0
end

-- 囲まれている人物の部隊の、今の兵数の下限。助けられる前（tsuiju が false）は Butai の Heisu の HeisuKagenRate（切り捨て）、
-- 助けた後と、囲まれていない人物は 0（下限なし。#159 の PM判断 2026-11-27 17:10 の do 2）
function Tsuiju.heisuKagenOf(kakomare: boolean?, tsuiju: boolean): number
	local rate = Config.Tsuiju.Kakomare.HeisuKagenRate
	if kakomare == true and not tsuiju and rate == rate and rate > 0 then
		return math.floor(Config.Tsuiju.Butai.Heisu * math.min(rate, 1))
	end
	return 0
end

-- 囲まれている間に、人物 id の体力が 1 秒に減る量。Kakomare の HitoHeruByo に書いてあればその値、無ければ HeruByo
-- （人ごとにずらして、苦戦の一言が同じ秒に並ばないようにする。#199 の PM判断 2026-11-27 17:10）
function Tsuiju.heruByoOf(id: string?): number
	local hito = if id then Config.Tsuiju.Kakomare.HitoHeruByo[id] else nil
	return hito or Config.Tsuiju.Kakomare.HeruByo
end

-- 囲まれている間の時間の減り。持ち越しの端数 tame に dt 秒の分（人物 id の heruByoOf）を足し、今減らす整数の量と、次へ
-- 持ち越す端数を返す（体力を整数のまま保つ）。dt が 0 以下・数でないときは減らさない
function Tsuiju.kakomareHeriOf(tame: number, dt: number, id: string?): (number, number)
	if dt ~= dt or dt <= 0 then
		return 0, tame
	end
	local goukei = tame + Tsuiju.heruByoOf(id) * dt
	local heri = math.floor(goukei)
	return heri, goukei - heri
end

-- 囲まれていた人物を助けた時の体力。上限の TasukeModoshiRate より少なければそこまで戻し、多ければそのまま（減らさない）。
-- 囲まれていない人物・倒れた人物（0 以下）・割合が 0 以下のときは戻さない（#199 の PM判断 2026-11-27 17:10）
function Tsuiju.tasuketaTairyokuOf(health: number, kakomare: boolean?): number
	local rate = Config.Tsuiju.Kakomare.TasukeModoshiRate
	if kakomare ~= true or health ~= health or health <= 0 or rate ~= rate or rate <= 0 then
		return health
	end
	return math.max(health, math.floor(Config.Tsuiju.Tairyoku.Max * math.min(rate, 1)))
end

-- 敵軍の上忍・首領の型の当たり（与ダメージ amount）で減る量。Tairyoku の ShoBairitsu を掛けて四捨五入し、当たれば 1 は減らす
function Tsuiju.shoDamageOf(amount: number): number
	if amount ~= amount or amount <= 0 then
		return 0
	end
	return math.max(math.round(amount * Config.Tsuiju.Tairyoku.ShoBairitsu), 1)
end

export type Point = { x: number, z: number }

-- 人物の部隊の役割（#197）。Mamori は付いてくる前に立つ位置を守る、Kasei は近くの敵軍の部隊へ向かう（付いてくる前は迎え撃ち、
-- 付いてきてからは追う相手のそばの敵への加勢）、Shugo は付いてきていて追う相手の後ろの並びの位置へ集まる
export type Yakuwari = "Mamori" | "Kasei" | "Shugo"

-- 敵軍の部隊（門の向こう・潜んでいる伏兵・増援を除いたもの）
export type Teki = { id: string, x: number, z: number }

local function kyoriOf(a: Point, b: Point): number
	return math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2)
end

-- 人物の部隊の役割と行き先と、向かう相手の部隊（#197）。tsuiju は付いてきているか。moto は相手を探す中心（付いてくる前は
-- 立つ位置、付いてきてからは追う相手の位置）、modori は相手がいないときの行き先（付いてくる前は立つ位置、付いてきてからは
-- 追う相手の後ろの並びの位置）、butai は部隊の今の位置、mae は前に向かっていた相手。
-- moto から範囲（付いてくる前は MamoriHani、後は KaseiHani。境目は入る）の中の敵軍の部隊のうち、部隊に一番近い相手へ向かう。
-- 前の相手が範囲に残っていて、一番近い相手との差が KirikaeSa より小さければ前の相手のまま（行ったり来たりしない）。
-- 付いてきている部隊の兵 heisu が KaseiMinHeisu 以下なら、自分からは向かわない（付いてくる前は、兵が少なくても拠点を守る）
function Tsuiju.butaiYakuwariOf(
	tsuiju: boolean,
	moto: Point,
	modori: Point,
	butai: Point,
	teki: { Teki },
	mae: string?,
	heisu: number?
): (Yakuwari, Point, string?)
	local params = Config.Tsuiju.Butai
	if tsuiju and heisu and heisu <= params.KaseiMinHeisu then
		return "Shugo", { x = modori.x, z = modori.z }, nil
	end
	local hani = if tsuiju then params.KaseiHani else params.MamoriHani
	local best: Teki? = nil
	local bestKyori = math.huge
	local maeTeki: Teki? = nil
	local maeKyori = math.huge
	for _, each in teki do
		if kyoriOf(moto, each) <= hani then
			local kyori = kyoriOf(butai, each)
			if kyori < bestKyori then
				best, bestKyori = each, kyori
			end
			if each.id == mae then
				maeTeki, maeKyori = each, kyori
			end
		end
	end
	if maeTeki and maeKyori - bestKyori < params.KirikaeSa then
		best = maeTeki
	end
	if best then
		return "Kasei", { x = best.x, z = best.z }, best.id
	end
	return if tsuiju then "Shugo" else "Mamori", { x = modori.x, z = modori.z }, nil
end

-- 付いてきている人物の部隊が、今の交戦をやめて追う相手のほうへ戻るか（#197）。kyori は部隊から追う相手までの水平の距離。
-- RidatsuKyori より離れたら戻る（追う相手が先へ進んだのに、後ろの交戦に残って置いていかれない）
function Tsuiju.ridatsuKa(tsuiju: boolean, kyori: number): boolean
	return tsuiju and kyori > Config.Tsuiju.Butai.RidatsuKyori
end

-- 人物の陣（戻る位置）と、それが部隊の位置か（#197）。butai は人物の部隊の位置（全滅していれば nil）、hedate は部隊との間に
-- 閉じた門の壁の線があるか、aiteKyori は部隊から追う相手までの距離（付いてくる前は nil）、narabi は部隊がいないときの位置
-- （付いてくる前は立つ位置、後は追う相手の後ろの並びの位置）。部隊がいて、門に隔てられず、追う相手から RidatsuKyori 以内
-- （付いてくる前は問わない）なら部隊の位置。ほかは narabi（部隊が全滅した人物は、今までどおり追う相手の後ろで戦う）
function Tsuiju.jinOf(butai: Point?, hedate: boolean, aiteKyori: number?, narabi: Point): (Point, boolean)
	if butai and not hedate and (aiteKyori == nil or aiteKyori <= Config.Tsuiju.Butai.RidatsuKyori) then
		return { x = butai.x, z = butai.z }, true
	end
	return { x = narabi.x, z = narabi.z }, false
end

-- 陣 jin の周りで戦う人物（今の位置 here、並びの番号 ban）の歩く先と、近づく相手の mato の中の番号（#197）。
-- 陣から SemeHani 以内（体の縁まで）の敵軍の下忍のうち、人物に一番近い相手の、体の縁から SemeMaai 手前へ近づく（もう
-- それより近ければ今の位置）。相手がいないか、瀕死（hinshi）なら、陣の周りの自分の位置（陣から JinZure。奇数の番号は -x の側、
-- 偶数の番号は +x の側で、並びの位置の左右（Narabi の Yoko の符号）と同じ。1・2 番は -z の側、3・4 番は +z の側）。
-- jinButai が false（陣が並びの位置）なら、陣そのもの。
-- 敵軍の将の個体（mato の sho）へ近づくかは、味方軍の上忍と首領の個体と同じ決まり（Engun.handanOf。#361）で決める。道中の
-- 決まりは今までどおり陣から SemeHani 以内。ほかに戦う相手（陣から SemeHani 以内の敵軍の下忍）がいなければ、陣からの距離で
-- 切らずに、人物から Engun 節の AiteNashiHani 以内（中心まで）の将へ近づく。瀕死の間は近づかない。
-- - そうして将へ向かっている間（mato の mukatteiru）は、陣の近くに下忍が出ても、その将より人物に近い下忍（中心までの
--   距離で比べる）が出るまで将のまま（side 1。将をそのまま選び、近さで下忍と比べ直さない）
-- - 閉じた門の向こう・見通せない将（mato の saegi）へは近づかない（side 5）
-- 3 つ目の返り値は、近づく相手が敵軍の将のときの理由（Dochu 陣から SemeHani 以内・AiteNashi ほかに戦う相手がいないので
-- 向かった。下忍か相手なしなら nil）。4 つ目は判断の中身（確認用。HitoHandan）
function Tsuiju.hitoSakiOf(
	here: Point,
	jin: Point,
	jinButai: boolean,
	ban: number,
	mato: { Mato },
	hinshi: boolean,
	semeHani: number?
): (Point, number?, Engun.Nerai?, HitoHandan)
	local params = Config.Tsuiju.Butai
	-- 型で戦う人物は、近づく距離を広げる（semeHani。Tsuiju 節の Kata の SemeHani。#207）
	local seme = semeHani or params.SemeHani
	-- ほかに戦う相手（陣から seme 以内の敵軍の下忍）がいるかと、そのうち人物に一番近い体までの距離（中心まで）
	local aiteAri = false
	local geninKyori: number? = nil
	for _, item in mato do
		if not item.sho and fuchiKyori(item.x - jin.x, item.z - jin.z, item.radius) <= seme then
			aiteAri = true
			local dx, dz = item.x - here.x, item.z - here.z
			local kyori = math.sqrt(dx * dx + dz * dz)
			if geninKyori == nil or kyori < geninKyori then
				geninKyori = kyori
			end
		end
	end
	local handan: HitoHandan = { aiteAri = aiteAri, geninKyori = geninKyori, sho = {} }
	local best: number? = nil
	local bestKyori = math.huge
	local bestNerai: Engun.Nerai? = nil
	-- 向かっている将をそのまま選んだか（選んだら、近さで比べ直さない）
	local mama = false
	for index, item in mato do
		local jinNai = fuchiKyori(item.x - jin.x, item.z - jin.z, item.radius) <= seme
		local dx, dz = item.x - here.x, item.z - here.z
		-- 敵軍の将は Engun.handanOf（瀕死の間は近づかない、もここで決まる）。下忍は今までどおり、瀕死でなく陣から seme 以内
		local nerai: Engun.Nerai? = nil
		if item.sho then
			local chushin = math.sqrt(dx * dx + dz * dz)
			local shoNerai, wake = Engun.handanOf({
				kyori = chushin,
				aiteAri = aiteAri,
				dochu = jinNai,
				hinshi = hinshi,
				mukatteiru = item.mukatteiru,
				geninKyori = geninKyori,
				saegi = item.saegi,
			})
			nerai = shoNerai
			handan.sho[index] = { handan = wake, kyori = chushin }
			if wake == "MukauMama" and not mama then
				mama = true
				best, bestKyori, bestNerai = index, fuchiKyori(dx, dz, item.radius), nerai
			end
		end
		if not mama and (if item.sho then nerai ~= nil else jinNai and not hinshi) then
			local kyori = fuchiKyori(dx, dz, item.radius)
			if kyori < bestKyori then
				best, bestKyori, bestNerai = index, kyori, nerai
			end
		end
	end
	if best then
		local item = mato[best]
		if bestKyori <= params.SemeMaai then
			return { x = here.x, z = here.z }, best, bestNerai, handan
		end
		local dx, dz = here.x - item.x, here.z - item.z
		local nagasa = math.sqrt(dx * dx + dz * dz)
		local tomaru = item.radius + params.SemeMaai
		return { x = item.x + dx / nagasa * tomaru, z = item.z + dz / nagasa * tomaru }, best, bestNerai, handan
	end
	if not jinButai then
		return { x = jin.x, z = jin.z }, nil, nil, handan
	end
	local zure = params.JinZure / math.sqrt(2)
	local yoko = if ban % 2 == 1 then -zure else zure
	local tate = if (ban - 1) // 2 % 2 == 0 then -zure else zure
	return { x = jin.x + yoko, z = jin.z + tate }, nil, nil, handan
end

-- 人物 hitoId の歩く速さと、その部隊の進む速さ（スタッド/秒。本人の依頼 2026-11-24「実際の移動速度は刃が基準、結・餡音は
-- 同程度、令・紫苑は少し遅く」）。人物の標準の速さ（Stats 節の HitoHayasa。どのステージでも同じ）か、Tsuiju 節の
-- HitoSpeed にある人物は、体も部隊もその値。無い人物は今までの値
local function hitoSpeedOf(hitoId: string): number?
	return Stats.hitoWalkSpeedOf(hitoId) or Config.Tsuiju.HitoSpeed[hitoId]
end

function Tsuiju.speedOf(hitoId: string): number
	return hitoSpeedOf(hitoId) or Config.Tsuiju.WalkSpeed
end

-- リーダーの後ろを追う間の、人物 hitoId の歩く速さ。リーダーが疾走していれば（shissou）、疾走と同じ倍率を掛ける（#639）。
-- 30 のままだと疾走（33〜40.5）に 1 秒に 3〜10.5 スタッドずつ離され、走り続ける間は 7〜14 秒ごとに直接移すことになる。
-- 標準の速さが決まっている人物（本人の依頼 2026-12-17）は、いつもその値
function Tsuiju.oiSpeedOf(hitoId: string, shissou: boolean): number
	return hitoSpeedOf(hitoId) or Config.Tsuiju.WalkSpeed * (if shissou then Config.Shissou.Bai else 1)
end

function Tsuiju.butaiSpeedOf(hitoId: string): number
	return hitoSpeedOf(hitoId) or Config.Tsuiju.Butai.Speed
end

-- 独立した軍団の進路（本人の依頼 2026-11-24「脱出につながる敵拠点を順に狙う。途中で交戦可能な敵将がいれば足を止めて戦い、
-- 撃破または撤退後には再進軍。閉門なら手前で待機。最終拠点を取っても生存敵将がいれば棒立ちにならない」）。
-- 進路の拠点（順に狙う並び。sunda は味方軍が 1 度落としたか）、生きている敵軍の将（kotai は個体として出ているか）、
-- 閉じている門（壁の線。Mon.sekaiOf）
export type ShinroKyoten = { id: string, x: number, z: number, sunda: boolean }
export type ShinroSho = { id: string, x: number, z: number, kotai: boolean }
export type ShinroMon = Mon.Kabe
-- 向かう先。Sho は敵軍の将（id は将のキャラクター ID）、Kyoten は拠点（id は拠点 ID）、Mon は閉じた門の手前で待つ位置（tate は
-- その門の向き。壁に沿って並ぶのに使う）
export type Shinro = { shurui: "Sho" | "Kyoten" | "Mon", id: string?, x: number, z: number, tate: boolean? }

-- 段の目標 mokuhyo の、人物 hitoId（nil なら同行する首領）が順に狙う拠点の並び。目標が無ければ nil
function Tsuiju.shinroNarabiOf(mokuhyo: Dankai.GunMokuhyo?, hitoId: string?): { string }?
	if not mokuhyo then
		return nil
	end
	if hitoId == nil then
		return mokuhyo.shuryo or mokuhyo.kyoten
	end
	return (if mokuhyo.hito then mokuhyo.hito[hitoId] else nil) or mokuhyo.kyoten
end

-- 軍（今の位置 ima。人物の部隊、全滅していれば人物、首領はとどまる範囲の中心）の向かう先。mae は前に向かっていた将、
-- monMae は門の壁の線から待つ位置までの距離。決まりは上から順に
-- 1. 交戦できる将（個体として出ていて、閉じた門の同じ側にいて、ima から ShoHani 以内）がいれば、一番近い将へ
-- 2. 並びの先頭から、まだ落としていない拠点へ（閉じた門の同じ側にあるとき）
-- 3. その拠点が閉じた門の向こうか、並びを全部落とした後に、閉じた門の同じ側で ima から OiHani 以内に生きている将が
--    いれば、一番近い将の位置へ（個体が出ていなくても。落とした砦に残った将を放って門の前に立たない）
-- 4. 拠点が閉じた門の向こうなら、ima に一番近いその門の手前（ima の側へ monMae）で待つ
-- 5. 並びを全部落としていて将もいなければ、並びの先頭の拠点
-- 将は毎回選び直す。前に向かっていた将は範囲を KirikaeSa だけ広げて見て、別の将が KirikaeSa 以上近いときだけ替える
-- （行ったり来たりしない）。将が倒れるか、退いて範囲を出れば、2 から先（再進軍）。並びが空なら nil
function Tsuiju.shinroOf(
	ima: Point,
	kyoten: { ShinroKyoten },
	sho: { ShinroSho },
	mon: { ShinroMon },
	mae: string?,
	monMae: number
): Shinro?
	local params = Config.Tsuiju.Shinro
	-- 範囲 hani の中の、閉じた門の同じ側の将のうち一番近いもの（kotaiDake なら個体として出ている将だけ）
	local function chikaiSho(hani: number, kotaiDake: boolean): ShinroSho?
		local best: ShinroSho? = nil
		local bestKyori = math.huge
		local maeSho: ShinroSho? = nil
		local maeKyori = math.huge
		for _, each in sho do
			if (each.kotai or not kotaiDake) and not Tsuiju.hedateKa(ima.x, ima.z, each.x, each.z, mon) then
				local kyori = math.sqrt((each.x - ima.x) ^ 2 + (each.z - ima.z) ^ 2)
				if each.id == mae and kyori <= hani + params.KirikaeSa then
					maeSho, maeKyori = each, kyori
				end
				if kyori <= hani and kyori < bestKyori then
					best, bestKyori = each, kyori
				end
			end
		end
		if maeSho and (not best or maeKyori - bestKyori < params.KirikaeSa) then
			return maeSho
		end
		return best
	end
	local chikai = chikaiSho(params.ShoHani, true)
	if chikai then
		return { shurui = "Sho", id = chikai.id, x = chikai.x, z = chikai.z }
	end
	if #kyoten == 0 then
		return nil
	end
	local saki: ShinroKyoten? = nil
	for _, each in kyoten do
		if not each.sunda then
			saki = each
			break
		end
	end
	if saki and not Tsuiju.hedateKa(ima.x, ima.z, saki.x, saki.z, mon) then
		return { shurui = "Kyoten", id = saki.id, x = saki.x, z = saki.z }
	end
	local nokori = chikaiSho(params.OiHani, false)
	if nokori then
		return { shurui = "Sho", id = nokori.id, x = nokori.x, z = nokori.z }
	end
	if saki then
		local temae: ShinroMon? = nil
		local temaeKyori = math.huge
		for _, each in mon do
			local kyori = math.abs(Mon.senKaraOf(each, ima.x, ima.z))
			if Mon.hedateru(each, ima.x, ima.z, saki.x, saki.z) and kyori < temaeKyori then
				temae, temaeKyori = each, kyori
			end
		end
		if temae then
			local x, z = Mon.temaeOf(temae, ima.x, ima.z, monMae)
			return { shurui = "Mon", x = x, z = z, tate = temae.tate }
		end
	end
	local sento = kyoten[1]
	return { shurui = "Kyoten", id = sento.id, x = sento.x, z = sento.z }
end

-- 進路の先 shinro の周りの、並びの番号 ban（1 から kazu まで）の人物の持ち場。拠点と門の手前は、中心をはさんで x の向きに
-- 並ぶ（mokuhyoIchiOf。東西に抜ける門の手前は、壁に沿う z の向き）。将へ向かう間は将の位置そのもの（近づいてからの立つ位置は hitoSakiOf が決める）
function Tsuiju.shinroIchiOf(shinro: Shinro, ban: number, kazu: number): (number, number)
	if shinro.shurui == "Sho" then
		return shinro.x, shinro.z
	end
	local sou, nuke = Mon.kyokuOf(shinro, shinro.x, shinro.z)
	return Mon.kukakuOf(shinro, Tsuiju.mokuhyoIchiOf(sou, nuke, ban, kazu))
end

-- 同行する首領のとどまる範囲の中心 ima を、次に歩く点 tsugi（道の障壁を回り込む点）へ、速さ speed で dt 秒だけ進めた位置。
-- 届くなら tsugi そのもの（行き過ぎない）
function Tsuiju.susumuIchiOf(ima: Point, tsugi: Point, speed: number, dt: number): Point
	local dx, dz = tsugi.x - ima.x, tsugi.z - ima.z
	local kyori = math.sqrt(dx * dx + dz * dz)
	local susumu = math.max(speed * dt, 0)
	if kyori <= susumu or kyori < 1e-6 then
		return { x = tsugi.x, z = tsugi.z }
	end
	return { x = ima.x + dx / kyori * susumu, z = ima.z + dz / kyori * susumu }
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

-- 味方軍の将と同じ形でクライアントへ載せる人物の様子（#216 の PM判断 2026-12-01「味方の将と同じ決まりでミニマップに出す。
-- 人物専用の描き方を足さず、将の入口に人物を通す」。TsuijuService が JoninService.noseru へ渡し、上忍と首領と同じ
-- ReplicatedStorage.Jonin の Attribute になる）。載せない間は nil。決まりは将と同じで、ステージでは分けない
-- - 出番の前（debanMaeKa。戦の途中で駆けつける人物が付くまで）は載せない（到着を待っている将が載らないのと同じ）
-- - 位置 ichi（体の位置。体が無ければ最後にいた位置）がまだ無ければ載せない
-- - 倒れた人物は体力 0 で載せる（体力が 0 以下の将は、クライアントが点も頭文字も出さない）
-- - butai は率いている部隊の ID（部隊を付けないステージと、全滅して外れた後は nil。部隊を失った将と同じ扱いになる）
export type Sho = { x: number, z: number, health: number, maxHealth: number, butai: string? }

function Tsuiju.shoOf(
	kakomare: boolean?,
	tsuiju: boolean,
	taoreta: boolean,
	health: number,
	ichi: Point?,
	butai: string?
): Sho?
	if not ichi or Tsuiju.debanMaeKa(kakomare, tsuiju) then
		return nil
	end
	return {
		x = ichi.x,
		z = ichi.z,
		health = if taoreta then 0 else math.max(health, 0),
		maxHealth = Config.Tsuiju.Tairyoku.Max,
		butai = butai,
	}
end

return Tsuiju
