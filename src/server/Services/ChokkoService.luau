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
-- - 道をたどって追い続ける（oikakeru。#682 の本人の依頼 2026-12-27「引き続き追ってきて。なんか追ってくるのが遅かった」。段の表の oikake の行）:
--   呼ぶ側が 1 秒かそれより短い間隔で呼ぶたびに、逃げる道（段の表の oikakeMichi）での前後と近さから、次の拠点への直行（hajimeru と同じ）か、
--   近い相手を追って戦う（ou と同じ）かを決め直す（Oikake.handan）
--   - 隊の速さは、率いる将の歩く速さにそろえる（部隊のふだんの速さは将より遅く、将が兵を待って遅れた）。下忍の個体は、直行の間だけ将の
--     速さで走る（HoshinService.hayasaWoSoroeru）。やめる時（oikakeOwaru・hajimeru・wasureru）に、ふだんの速さへ戻す

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Butai = require(ReplicatedStorage.Shared.Butai)
local Config = require(ReplicatedStorage.Shared.Config)
local Dankai = require(ReplicatedStorage.Shared.Dankai)
local Jonin = require(ReplicatedStorage.Shared.Jonin)
local Mon = require(ReplicatedStorage.Shared.Mon)
local Oikake = require(ReplicatedStorage.Shared.Oikake)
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
-- 道をたどって追っている将の記録。handan は最後の判断、hayasaButai は速さをそろえた今の隊（再編で ID が替わる。率いていなければ nil）
type OikakeKiroku = { handan: Oikake.Handan, hayasaButai: string? }

-- 将の ID から引く、直行の記録（butai は配置の部隊 ID）
local kirokuOf: { [string]: Kiroku } = {}
-- 将の ID から引く、1 人で追わせている先と、差し替えた目的地の関数
local sakiOf: { [string]: Ten } = {}
local mokutekichiOf: { [string]: () -> Ten? } = {}
-- 将の ID から引く、道をたどって追っている記録（oikakeru。#682）
local oikakeOf: { [string]: OikakeKiroku } = {}
-- 今の出撃の逃げる道（段の表の oikakeMichi。初めて使う時に作り、clear で捨てる）と、作ったステージ
local michi: Oikake.Michi? = nil
local michiStage: string? = nil
-- 将の ID から引く、向かわせられなかった拠点（同じ警告を繰り返さない）
local shippaiOf: { [string]: string } = {}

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

-- 将 joninId の直行を、今の所で終える（着いたことにする）。直行していなければ何もしない
local function tomeru(joninId: string)
	local kiroku = kirokuOf[joninId]
	if kiroku and not kiroku.tsuitaAt then
		HoshinService.chokkoOwaru(kiroku.butai)
		kiroku.tsuitaAt = os.clock()
	end
end

-- 将 joninId が道をたどって追うのをやめ、隊と兵をふだんの速さへ戻す（#682）。追っていた直行も今の所で終え、1 人で追わせていた先も
-- 外す（残すと、続けて呼ぶ側の差し替えが掛からず、最後の位置で止まる）。追っていなければ何もしない。続けて呼ぶ側が、次の追い方を書く
function ChokkoService.oikakeOwaru(joninId: string)
	local oikake = oikakeOf[joninId]
	if not oikake then
		return
	end
	oikakeOf[joninId] = nil
	if oikake.hayasaButai then
		ButaiService.setSpeed(oikake.hayasaButai, nil)
	end
	tomeru(joninId)
	hanasuHitori(joninId)
end

-- hajimeru の中身（道をたどって追っている間の、次の拠点への直行にも使う）。向かわせられなければ false
local function mukawaseru(joninId: string, butaiId: string, kyotenId: string): boolean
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
		if shippaiOf[joninId] ~= kyotenId then
			shippaiOf[joninId] = kyotenId
			warn(`[Chokko] {joninId}（{butaiId}）を {kyotenId} へ向かわせられなかった`)
		end
		kiroku.tsuitaAt = now
		return false
	end
	return true
end

-- 将 joninId（配置の部隊 butaiId）を、拠点 kyotenId へ直行させる。もう中にいれば着いたことにする。向かわせられなければ（拠点か
-- 方針の無い部隊）警告して、着いたことにする（呼ぶ側の今までの追い方になる）
function ChokkoService.hajimeru(joninId: string, butaiId: string, kyotenId: string)
	ChokkoService.oikakeOwaru(joninId)
	mukawaseru(joninId, butaiId, kyotenId)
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
		mukawaseru(joninId, kiroku.butai, kiroku.kyoten)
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

-- ステージ stageId の逃げる道（段の表の oikakeMichi）。表に無いか、配置から作れなければ nil
local function michiNow(stageId: string): Oikake.Michi?
	if michiStage == stageId then
		return michi
	end
	michiStage, michi = stageId, nil
	local teigi = Dankai.get(stageId)
	local narabi = if teigi then teigi.oikakeMichi else nil
	local haichi = KyotenService.getHaichi()
	if not narabi or not haichi then
		return nil
	end
	local tsunagariList: { Butai.Tsunagari } = {}
	for _, tsunagari in haichi.tsunagari do
		local keiyuten: { Butai.Point } = {}
		for _, ten in tsunagari.keiyuten do
			table.insert(keiyuten, { x = ten.X, z = ten.Z })
		end
		table.insert(tsunagariList, {
			kyotenA = tsunagari.kyotenA,
			kyotenB = tsunagari.kyotenB,
			keiyuten = keiyuten,
		})
	end
	local zenbu: { string } = {}
	for _, kyoten in haichi.kyoten do
		table.insert(zenbu, kyoten.id)
	end
	michi = Oikake.michiOf(narabi, KyotenService.centerOf, tsunagariList, zenbu)
	if not michi then
		warn(`[Chokko] {stageId} の逃げる道を、置いてある目印から作れなかった`)
	end
	return michi
end

-- 将 joninId（配置の部隊 butaiId）に、逃げる道をたどって相手 aiteList を追わせる（#682。先頭のコメント）。tojitaMon は閉じている関の
-- 壁の線（ワールド）。追わせたら true と、動きが替わった時だけその名前（窓口の記録用。直行する拠点の ID か Ou）。道か相手が無い・将が
-- いない・次の拠点へ向かわせられない（方針の無い部隊）時は false（呼ぶ側の今までの追い方になる）
function ChokkoService.oikakeru(
	stageId: string,
	joninId: string,
	butaiId: string,
	aiteList: { Ten },
	tojitaMon: { Mon.Kabe }
): (boolean, string?)
	local ima = michiNow(stageId)
	local ichi = ChokkoService.ichiOf(joninId)
	if not ima or not ichi then
		return false, nil
	end
	local mae = oikakeOf[joninId]
	local handan =
		Oikake.handan(ima, ichi, KyotenService.kyotenAt(ichi), aiteList, mae ~= nil and mae.handan.chikai, tojitaMon)
	if not handan then
		return false, nil
	end
	local kiroku = kirokuOf[joninId]
	local kyoten, saki = handan.kyoten, handan.saki
	if kyoten then
		if not kiroku or kiroku.tsuitaAt or kiroku.kyoten ~= kyoten then
			if not mukawaseru(joninId, butaiId, kyoten) then
				ChokkoService.oikakeOwaru(joninId)
				return false, nil
			end
		else
			ChokkoService.susumeru(joninId)
		end
	else
		tomeru(joninId)
		if not kiroku then
			-- 直行しないまま追い始めた将も、着いた将として扱う（byoOf）
			local now = os.clock()
			kirokuOf[joninId] = { butai = butaiId, kyoten = "", at = now, tsuitaAt = now }
		end
		if saki then
			ChokkoService.ou(joninId, saki)
		end
	end
	local jonin = JoninService.get(joninId)
	local hayasaButai = if jonin then jonin.butai else nil
	if mae and mae.hayasaButai and mae.hayasaButai ~= hayasaButai then
		ButaiService.setSpeed(mae.hayasaButai, nil)
	end
	if hayasaButai then
		HoshinService.hayasaWoSoroeru(hayasaButai, kyoten ~= nil)
	end
	oikakeOf[joninId] = { handan = handan, hayasaButai = hayasaButai }
	local kawatta = mae == nil or mae.handan.kyoten ~= kyoten
	return true, if kawatta then kyoten or "Ou" else nil
end

-- 将 joninId の記録を捨てる（倒れた・去った。動きは変えない。道をたどって追っていた隊と兵の速さだけ、ふだんへ戻す）
function ChokkoService.wasureru(joninId: string)
	local oikake = oikakeOf[joninId]
	if oikake and oikake.hayasaButai then
		ButaiService.setSpeed(oikake.hayasaButai, nil)
	end
	oikakeOf[joninId] = nil
	kirokuOf[joninId] = nil
	sakiOf[joninId] = nil
	mokutekichiOf[joninId] = nil
end

-- 記録を全部捨てる（出撃とロビーのたびに、使う側が呼ぶ）
function ChokkoService.clear()
	table.clear(kirokuOf)
	table.clear(sakiOf)
	table.clear(mokutekichiOf)
	table.clear(oikakeOf)
	table.clear(shippaiOf)
	michi, michiStage = nil, nil
end

-- 窓口用: 直行の行き先 kyoten（橋が落ちて替わっていれば今の行き先 ima）・様子 yosu・着くまで（着いていなければ今まで）の秒 byo・
-- 今の位置 ichi・書いてある追う先 saki・先に狙う将 nerai・体が今狙っている相手 taisho。道をたどって追っている間（#682）は oikake に、動き
-- ugoki（Chokko 直行している・Ou 追って戦っている）・目指す拠点 kyoten・まっすぐ追うほど近いか chikai・相手の位置 aite・逃げる道の始めからの
-- 自分と相手の道のり jibunS・aiteS（道の外なら無い）・隊の速さ hayasa と兵の速さ kotai（ふだんの速さなら無い）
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
	local oikake: { [string]: any }? = nil
	local oikakeKiroku = oikakeOf[joninId]
	if oikakeKiroku then
		local handan = oikakeKiroku.handan
		oikake = {
			ugoki = if handan.kyoten then "Chokko" else "Ou",
			kyoten = handan.kyoten,
			chikai = handan.chikai,
			aite = ten(handan.aite),
			jibunS = if handan.jibunS then maru(handan.jibunS) else nil,
			aiteS = if handan.aiteS then maru(handan.aiteS) else nil,
			hayasa = if butaiId then ButaiService.hayasaOf(butaiId) else nil,
			kotai = if butaiId then ButaiService.kotaiSpeedOf(butaiId) else nil,
		}
	end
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
		oikake = oikake,
	}
end

-- 将 joninId が着くまでにかかった秒（着いていないか、直行していなければ nil）
function ChokkoService.byoOf(joninId: string): number?
	local kiroku = kirokuOf[joninId]
	local tsuitaAt = if kiroku then kiroku.tsuitaAt else nil
	return if kiroku and tsuitaAt then tsuitaAt - kiroku.at else nil
end

return ChokkoService
