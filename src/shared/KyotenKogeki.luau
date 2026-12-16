--!strict
-- 近方の将の拠点の攻撃（#134 の PM判断 2026-10-24 朝「近方では将が実際に拠点へ攻撃し、その攻撃に対応して耐久が減る形を優先」）の
-- 決まり。個体として出ている将（近方）が、守備のいない相手の拠点の範囲の中で、ほかに戦う相手がいない間、拠点の中心へ寄って
-- 型で拠点を攻撃し、型の判定が出るたびに耐久を Config.luau の Kyoten 節の JoninKogeki の Gensho だけ減らす。
-- 個体の無いデータだけの将（遠方）は戦闘の抽象化として、今までどおり時間に比例した減り（守備のいない減り。HojuTempo.mushubiDamage）。
-- 使うのは KyotenService（攻めてよいか・当たり・時間の減りに数える攻める軍）と JoninKotaiService（寄る位置と構え）。
-- Roblox の API は使わない
--
-- - 攻めてよい将（fukaOf が nil）: 倒れていない、首領でない（首領は今の AI のまま本陣の範囲にとどまる。ボス戦の手応えを変えない）、
--   部隊を率いていない（部隊を失った上忍。単騎を含む。部隊を率いる将は部隊の攻めとして時間の減りのまま）、挑発で誘い出されて
--   いない、ほかの拠点へ歩いて向かっていない（向かう先が無いか、この拠点）
-- - 攻める拠点: 将の相手の軍の拠点で、将が範囲の中にいて、守備（データ）の兵数が 0。守備がいる拠点は対象の外（今までどおり
--   下忍が倒れると減る）
-- - やめる条件: 上の条件のどれかが崩れたら（取った・取り返された Gun、守備が来た Shubi、範囲の外へ出た Soto など。fukaOf の理由）。
--   ほかに戦う相手が来た・単騎のデータの戦いの相手が来た・AI を止めた・飛ばされた・撤退中は、呼ぶ側（JoninKotaiService）が
--   先に見て拠点を攻撃しない
-- - 寄る位置（yoru）: 拠点の中心から Maai の手前（将の側）。Maai の内に入るか、TsumariByo 秒のあいだ近づけない（建物などに
--   阻まれた）と、その場で構えて攻撃する。飛ばされるなどで離れたら寄り直す
-- - 当たり: 型の判定が出る時刻に、型が続いていて（呼ぶ側が見る）、将がまだその拠点を攻めてよければ（fukaOf）当たる
-- - 二重に数えない: 構えて攻撃している将は、その拠点の時間に比例した減りの攻める軍に数えない（jikanKogekiOf）。寄っている間・
--   ほかの相手と戦う間は、今までどおり時間の減りに数える

local ActionState = require("./ActionState")
local Config = require("./Config")
local Gun = require("./Gun")
local Kata = require("./Kata")

export type Params = Config.JoninKogekiSection

-- ワールドの水平の位置（x と z）
export type Point = { x: number, z: number }

-- 拠点を攻める将の様子
export type Shogun = {
	gun: Gun.Gun,
	shuryo: boolean,
	taoreta: boolean,
	-- 部隊を率いているか（部隊へ戻る道を落石の岩に切られた上忍も含む）
	butai: boolean,
	-- 挑発で目的地を差し替えられているか
	chohatsu: boolean,
	-- 歩いて向かっている拠点の ID（歩いていなければ nil）
	ikisaki: string?,
}

-- 攻める拠点の様子
export type Mato = {
	id: string,
	gun: Gun.Gun,
	-- 守備（データ）の兵数
	shubi: number,
	-- 将が範囲の中にいるか（データの位置）
	naka: boolean,
	-- 閉じた拠点か（配置の tojiru。開くまで耐久が減らない）。省くと開いている
	tojita: boolean?,
}

-- 拠点を攻撃できない理由。Taoreta 倒れた・Shuryo 首領・Butai 部隊を率いる・Chohatsu 挑発で誘い出されている・
-- Ikisaki ほかの拠点へ向かっている・Gun 将の相手の軍の拠点でない（取った・取り返された）・Tojita 閉じた拠点・Shubi 守備がいる・
-- Soto 範囲の外
export type Fuka = "Taoreta" | "Shuryo" | "Butai" | "Chohatsu" | "Ikisaki" | "Gun" | "Tojita" | "Shubi" | "Soto"

-- 拠点の中心へ寄る間の、近づいているかの記録。kyori は最後に近づいた（か離れて数え直した）ときの中心までの距離、at はその時刻
export type Yori = { kyori: number, at: number }

-- 近づいたとみなす距離（スタッド）。個体の小さな揺れは数えない
local SUSUMU = 1
-- 寄る位置へ着いたとみなす、Maai からの余り（スタッド）。個体は歩く先から JoninKotaiService の止まる余り（0.75）の内で止まる
local TSUITA_YOYU = 1

local KyotenKogeki = {}

local function paramsOf(params: Params?): Params
	return params or Config.Kyoten.JoninKogeki
end

-- 将 shogun が拠点 mato を攻撃できない理由。攻撃してよければ nil（判定の時刻の当たりも、この理由で決める）
function KyotenKogeki.fukaOf(shogun: Shogun, mato: Mato): Fuka?
	if shogun.taoreta then
		return "Taoreta"
	end
	if shogun.shuryo then
		return "Shuryo"
	end
	if shogun.butai then
		return "Butai"
	end
	if shogun.chohatsu then
		return "Chohatsu"
	end
	if shogun.ikisaki ~= nil and shogun.ikisaki ~= mato.id then
		return "Ikisaki"
	end
	if mato.gun ~= Gun.opponentOf(shogun.gun) then
		return "Gun"
	end
	if mato.tojita then
		return "Tojita"
	end
	if mato.shubi > 0 then
		return "Shubi"
	end
	if not mato.naka then
		return "Soto"
	end
	return nil
end

-- 個体の今の位置 here から拠点の中心 center へ寄る。前の記録 yori（初めは nil）と今の時刻 now から、歩く先・構えて攻撃するか・
-- 次の記録を返す。歩く先は中心から Maai の手前（将の側。もう Maai の内なら今の位置）。Maai の内に着いたか、TsumariByo 秒のあいだ
-- SUSUMU 以上近づけなかったら構える。前の記録より SUSUMU 以上離れたら（飛ばされたなど）、そこから数え直して寄り直す
function KyotenKogeki.yoru(
	here: Point,
	center: Point,
	yori: Yori?,
	now: number,
	params: Params?
): (Point, boolean, Yori)
	local p = paramsOf(params)
	local dx, dz = here.x - center.x, here.z - center.z
	local kyori = math.sqrt(dx * dx + dz * dz)
	local nextYori: Yori
	if yori == nil or kyori > yori.kyori + SUSUMU or kyori < yori.kyori - SUSUMU then
		nextYori = { kyori = kyori, at = now }
	else
		nextYori = yori
	end
	local goal: Point
	if kyori <= p.Maai or kyori < 1e-6 then
		goal = { x = here.x, z = here.z }
	else
		local rate = p.Maai / kyori
		goal = { x = center.x + dx * rate, z = center.z + dz * rate }
	end
	local tsuita = kyori <= p.Maai + TSUITA_YOYU
	local tsumatta = now - nextYori.at >= p.TsumariByo
	return goal, tsuita or tsumatta, nextYori
end

-- 時間に比例した減り（守備のいない減り）に数える攻める軍の数。kogeki は範囲の中の攻める軍の数、kamae はそのうち近方で構えて
-- 拠点を攻撃している将の数（攻撃の当たりで減らすので、時間の減りには数えない。二重に数えない）
function KyotenKogeki.jikanKogekiOf(kogeki: number, kamae: number): number
	return math.max(kogeki - math.max(kamae, 0), 0)
end

-- 型 def の判定の数（繰り返す判定は回数だけ数える）
local function hitCountOf(def: Kata.Def): number
	local count = 0
	for _, hit in def.Hits do
		count += hit.Repeat or 1
	end
	return count
end

-- 構えて攻撃する将1人の、1秒あたりの平均の耐久の減りの見積もり（Gensho をこの拍子から決めた。Lune で HojuTempo 節の C と比べる）。
-- 上忍の型（Kata 節の Jonin。首領は拠点を攻撃しない）を間合いを問わず重みで選ぶとして、1回の型の判定の数の平均 × Gensho を、
-- 1回あたりの秒の平均（攻撃の速さ attackSpeed で割った型の長さと、次の型を選ぶまでの秒 Interval + IntervalRandom の平均と、
-- 考える間隔 kangaeru の半分（型を選べる時刻から次に考えるまでの待ちの平均））で割る
function KyotenKogeki.heikinGensho(
	attackSpeed: number,
	kangaeru: number,
	params: Params?,
	kataParams: Kata.Params?
): number
	local p = paramsOf(params)
	local k = kataParams or Config.Kata
	local weight, hits, seconds = 0, 0, 0
	for _, entry in Kata.listOf(false, k) do
		local w = entry.def.Weight
		if w > 0 then
			weight += w
			hits += w * hitCountOf(entry.def)
			seconds += w * ActionState.duration(Kata.timelineOf(entry.def, attackSpeed))
		end
	end
	if weight <= 0 then
		return 0
	end
	local cycle = seconds / weight + k.Interval + k.IntervalRandom / 2 + math.max(kangaeru, 0) / 2
	return hits / weight * p.Gensho / cycle
end

return KyotenKogeki
