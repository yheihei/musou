--!strict
-- 拠点へ直行する敵の将（#673 の本人の依頼 2026-12-27）。無限の追手（OiteMugenService の欄 tsukiKyoten）と倒せない強敵
-- （KyotekiService の欄 ou）が使う共通の部品。段・いつ来るか・誰を追うかは呼ぶ側が決め、ここは将 1 人の動かし方だけを持つ
--
-- - 直行（hajimeru）: 拠点の範囲に入るまで、隊も体も途中で戦わず・止まらずに向かう（HoshinService.chokkoSaseru。方針の判断で道を
--   たどる）。前は、追う先を書くだけだった（overridePosition）ので、途中の拠点の守備と交戦して止まった
--   - 閉じた門（Haichi の tojiTomeru）などで道が無い間は、今いる所で待ち、近い相手と戦う。道が開いたら進む
--   - プレイヤーに斬られた将の体だけは、しばらく向き直って戦う（JoninKotaiService の isTettai）。隊は進み続ける
--   - 方針の表は配置の部隊 ID で引く。再編で部隊 ID が替わっても、兵が尽きて 1 人になっても続く。同じ部隊を出し直したら、呼ぶ側が
--     もう一度 hajimeru を呼ぶ
--   - 橋が落ちて行き先が川の向こうになったら、同じ岸の近い拠点が行き先になる（HoshinService.kishiNaosu）
-- - 着いた後（susumeru が Tsuita を返した後）: 呼ぶ側が ou で追う先を書く。隊は HoshinService.overridePosition、1 人なら将の目的地の
--   差し替え（プレイヤーの挑発や窮地の足止めが掛かっている間は、そちらが先）

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Jonin = require(ReplicatedStorage.Shared.Jonin)
local OiteMugen = require(ReplicatedStorage.Shared.OiteMugen)
local ButaiService = require(script.Parent.ButaiService)
local HoshinService = require(script.Parent.HoshinService)
local JoninKotaiService = require(script.Parent.JoninKotaiService)
local JoninService = require(script.Parent.JoninService)
local KyotenService = require(script.Parent.KyotenService)

local ChokkoService = {}

type Ten = OiteMugen.Ten
-- Mukau 向かっている・Machi 道が無くて待っている（か、挑発などで離れている）・Tsuita 着いた（直行していない将も）
export type Yosu = "Mukau" | "Machi" | "Tsuita"
type Kiroku = { butai: string, kyoten: string, at: number, tsuitaAt: number? }

-- 将の ID から引く、直行の記録（butai は配置の部隊 ID）
local kirokuOf: { [string]: Kiroku } = {}
-- 将の ID から引く、1 人で追わせている先と、差し替えた目的地の関数
local sakiOf: { [string]: Ten } = {}
local mokutekichiOf: { [string]: () -> Ten? } = {}

-- 将 joninId の今の位置（隊を率いていれば隊の位置）。いないか倒れていれば nil
function ChokkoService.ichiOf(joninId: string): Ten?
	local jonin = JoninService.get(joninId)
	if not jonin or Jonin.isDefeated(jonin) then
		return nil
	end
	local butai = if jonin.butai then ButaiService.get(jonin.butai) else nil
	local ichi = if butai then butai.position else jonin.position
	return { x = ichi.x, z = ichi.z }
end

-- 1 人で追わせていた先を外す（ほかの差し替えは残す）
local function hanasuHitori(joninId: string)
	local mokutekichi = mokutekichiOf[joninId]
	if mokutekichi and JoninService.sashikaeKa(joninId, mokutekichi) then
		JoninService.releaseMokutekichi(joninId)
	end
	mokutekichiOf[joninId] = nil
	sakiOf[joninId] = nil
end

-- 将 joninId（配置の部隊 butaiId）を、拠点 kyotenId へ直行させる。もう中にいれば着いたことにする。向かわせられなければ（拠点か
-- 方針の無い部隊）警告して、着いたことにする（呼ぶ側の今までの追い方になる）
function ChokkoService.hajimeru(joninId: string, butaiId: string, kyotenId: string)
	local jonin = JoninService.get(joninId)
	if jonin and jonin.butai then
		HoshinService.release(jonin.butai, true)
	end
	hanasuHitori(joninId)
	local now = os.clock()
	local kiroku: Kiroku = { butai = butaiId, kyoten = kyotenId, at = now, tsuitaAt = nil }
	kirokuOf[joninId] = kiroku
	local ichi = ChokkoService.ichiOf(joninId)
	if ichi and KyotenService.contains(kyotenId, ichi) then
		HoshinService.chokkoOwaru(butaiId)
		kiroku.tsuitaAt = now
	elseif not HoshinService.chokkoSaseru(butaiId, kyotenId) then
		warn(`[Chokko] {joninId}（{butaiId}）を {kyotenId} へ向かわせられなかった`)
		kiroku.tsuitaAt = now
	end
end

-- 将 joninId の直行の様子を見直して返す。範囲に入っていたら、着いたことにする。別の決まりが行き先を書き直していたら
-- （段の効果 TaiIdo）、元の拠点へ向かわせ直す
function ChokkoService.susumeru(joninId: string): Yosu
	local kiroku = kirokuOf[joninId]
	if not kiroku or kiroku.tsuitaAt then
		return "Tsuita"
	end
	local saki = HoshinService.chokkoSakiOf(kiroku.butai)
	if not saki then
		ChokkoService.hajimeru(joninId, kiroku.butai, kiroku.kyoten)
		return if ChokkoService.byoOf(joninId) then "Tsuita" else "Mukau"
	end
	local ichi = ChokkoService.ichiOf(joninId)
	if ichi and KyotenService.contains(saki, ichi) then
		HoshinService.chokkoOwaru(kiroku.butai)
		kiroku.tsuitaAt = os.clock()
		return "Tsuita"
	end
	return if HoshinService.isJoninTettaiIdo(joninId) then "Mukau" else "Machi"
end

-- 将 joninId の隊（兵が尽きていれば将 1 人）を、位置 saki へ向かわせる。前に書いた先から大きく動いていなければ書き直さない
function ChokkoService.ou(joninId: string, saki: Ten)
	local jonin = JoninService.get(joninId)
	if not jonin or Jonin.isDefeated(jonin) then
		return
	end
	local butaiId = jonin.butai
	if butaiId then
		-- 1 人で追っている間に、増援の隊を率い直していることがある
		hanasuHitori(joninId)
		if OiteMugen.naosuKa(HoshinService.overrideIchiOf(butaiId), saki, Config.OiteMugen.OiNaoshi) then
			HoshinService.overridePosition(butaiId, saki, nil, true)
		end
		return
	end
	sakiOf[joninId] = saki
	if JoninService.isOverridden(joninId) then
		return
	end
	-- 記録を捨てた後に残った関数は、今の位置にとどまらせる
	local function mokutekichi(): Ten?
		return sakiOf[joninId]
	end
	mokutekichiOf[joninId] = mokutekichi
	JoninService.overrideMokutekichi(joninId, mokutekichi)
end

-- 将 joninId の記録を捨てる（倒れた・去った。動きは変えない）
function ChokkoService.wasureru(joninId: string)
	kirokuOf[joninId] = nil
	sakiOf[joninId] = nil
	mokutekichiOf[joninId] = nil
end

-- 記録を全部捨てる（出撃とロビーのたびに、使う側が呼ぶ）
function ChokkoService.clear()
	table.clear(kirokuOf)
	table.clear(sakiOf)
	table.clear(mokutekichiOf)
end

-- 窓口用: 直行の行き先 kyoten（橋が落ちて替わっていれば今の行き先 ima）・様子 yosu・着くまで（着いていなければ今まで）の秒 byo・
-- 今の位置 ichi・書いてある追う先 saki・先に狙う将 nerai・体が今狙っている相手 taisho
function ChokkoService.describe(joninId: string): { [string]: any }
	local function maru(value: number): number
		return math.round(value * 10) / 10
	end
	local function ten(saki: Ten?): { number }?
		return if saki then { maru(saki.x), maru(saki.z) } else nil
	end
	local kiroku = kirokuOf[joninId]
	local jonin = JoninService.get(joninId)
	local butaiId = if jonin then jonin.butai else nil
	local yosu: Yosu? = nil
	if kiroku then
		yosu = if kiroku.tsuitaAt then "Tsuita" elseif HoshinService.isJoninTettaiIdo(joninId) then "Mukau" else "Machi"
	end
	return {
		kyoten = if kiroku then kiroku.kyoten else nil,
		ima = if kiroku and not kiroku.tsuitaAt then HoshinService.chokkoSakiOf(kiroku.butai) else nil,
		yosu = yosu,
		byo = if kiroku then maru((kiroku.tsuitaAt or os.clock()) - kiroku.at) else nil,
		butai = butaiId,
		ichi = ten(ChokkoService.ichiOf(joninId)),
		saki = ten(if butaiId then HoshinService.overrideIchiOf(butaiId) else sakiOf[joninId]),
		nerai = JoninService.neraiShoOf(joninId),
		taisho = JoninKotaiService.neraiNamaeOf(joninId),
	}
end

-- 将 joninId が着くまでにかかった秒（着いていないか、直行していなければ nil）
function ChokkoService.byoOf(joninId: string): number?
	local kiroku = kirokuOf[joninId]
	local tsuitaAt = if kiroku then kiroku.tsuitaAt else nil
	return if kiroku and tsuitaAt then tsuitaAt - kiroku.at else nil
end

return ChokkoService
