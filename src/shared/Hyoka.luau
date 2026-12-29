--!strict
-- 出撃の評価「S・A・B・C」の計算（#636。2026-12-27 の本人の指示で天・地・人から替えた）。勝った出撃の本人の数から点を数え、
-- 印を決める。
-- Roblox の API は使わない。値は Config.luau の Hyoka 節（全部仮の値）。
--
-- - 決めるのはサーバーだけ。StageService.finish が決着の時点の数で呼び、StageResult の本人の行（RemoteSchema.MemberResult の
--   hyoka）に載せる。結果の画面（KekkaGamen）は届いた印を捺すだけで、計算し直さない
-- - 点は 4 つ。武は 1 分あたりの撃破数、将は自分が討ち取った敵将の数、速はかかった時間の制限時間に対する割合、傷は受けた傷の
--   合計が体力の最大の何本分か。合計が S・A・B の境目以上でその印、届かなければ C
-- - 配点は敵将と傷が中心で、強い敵に自分で向かって食らわずに勝った人が S になる（2026-12-29 の本人の指示）。速は Config の
--   境目を空にしてあり、今は点が付かない
-- - 敵将の出た戦いで 1 人も討ち取らなかった人は、点が足りても B まで（逃げて味方に任せても、傷が無ければ A になるため。
--   2026-12-29 の本人の指示）
-- - 将の数は、自分のとどめで倒した回数。再起した将や出し直した追手をもう一度倒せば、もう一度数える（討ち取りの知らせが出る
--   回数と同じ）。戦場に出た敵将の数は、同じ将を 1 人と数える
-- - 評価を付けるのは勝った時だけ。敗北（時間切れを含む）は付けず、数だけを送る。待機中の人・途中で抜けた人・出撃の後に入った人は、
--   結果の行そのものが無い（StageService.getMembers）
-- - 報酬・保存・開放にはつなげない（#150 の決まり）

local Config = require("./Config")

local Hyoka = {}

export type In = "S" | "A" | "B" | "C"

-- 決着の時点の、1 人ぶんの数
export type Kazu = {
	gekihasu: number,
	-- 戦闘にかかった秒数と、その出撃の制限時間（秒）
	elapsed: number,
	seigen: number,
	-- 自分が討ち取った敵将の数と、戦場に出た敵将の数
	taishosu: number,
	deta: number,
	-- 受けた傷の合計と、体力の最大
	hidan: number,
	saidai: number,
}

export type Ten = {
	bu: number,
	sho: number,
	soku: number,
	kizu: number,
}

-- 値 value が届いた境目の数。sakai は 1 つ届くごとに 1 点の境目
local function ijo(value: number, sakai: { number }): number
	local ten = 0
	for _, item in sakai do
		if value >= item then
			ten += 1
		end
	end
	return ten
end

-- 値 value が収まった境目の数（小さいほどよい値）
local function ika(value: number, sakai: { number }): number
	local ten = 0
	for _, item in sakai do
		if value <= item then
			ten += 1
		end
	end
	return ten
end

-- ステージ stageId の境目。Hyoka 節の Stage に上書きがあれば、そこに書いた値だけを替える
function Hyoka.kijunOf(stageId: string, section: Config.HyokaSection?): Config.HyokaKijun
	local moto = section or Config.Hyoka
	local uwagaki = moto.Stage[stageId]
	if not uwagaki then
		return moto
	end
	local kijun: { [string]: any } = table.clone(moto) :: any
	for key, value in uwagaki do
		kijun[key] = value
	end
	return kijun :: any
end

-- 4 つの点。割る数（制限時間・出た敵将・体力の最大）が 0 なら、その割合の点は付けない
function Hyoka.tenOf(kazu: Kazu, kijun: Config.HyokaKijun): Ten
	local fun = math.max(kazu.elapsed, kijun.SaishoByo) / 60
	local sho = 0
	if kazu.taishosu >= kijun.ShoNinzu then
		sho = if kazu.deta > 0 and kazu.taishosu / kazu.deta >= kijun.ShoWariai then 2 else 1
	end
	return {
		bu = ijo(kazu.gekihasu / fun, kijun.Bu),
		sho = sho,
		soku = if kazu.seigen > 0 then ika(kazu.elapsed / kazu.seigen, kijun.Soku) else 0,
		kizu = if kazu.saidai > 0 then ika(kazu.hidan / kazu.saidai, kijun.Kizu) else 0,
	}
end

-- 評価の印。敵将が出たのに、将の点が 1 つも付かない人は B で止める
function Hyoka.inOf(kazu: Kazu, kijun: Config.HyokaKijun): In
	local ten = Hyoka.tenOf(kazu, kijun)
	local goukei = ten.bu + ten.sho + ten.soku + ten.kizu
	if kazu.deta == 0 or ten.sho > 0 then
		if goukei >= kijun.S then
			return "S"
		elseif goukei >= kijun.A then
			return "A"
		end
	end
	return if goukei >= kijun.B then "B" else "C"
end

return Hyoka
