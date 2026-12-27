--!strict
-- 窮地（#339 の本人の依頼 2026-12-05「罠が発動 -> 味方将を救え -> 救えないと士気が下がる、を一連の流れにしたい」）を
-- 戦場につなぐ。罠の表は ReplicatedStorage.Shared.Dankai の段の表の kyuchi、流れの判断は Shared.Kyuchi、値は Config.luau の
-- Kyuchi 節。ステージ ID・罠 ID・人物 ID では分けない（表のあるステージだけ動く）。
--
-- 見回り（Interval 秒ごと。戦闘のフェーズの間だけ）で、味方の部隊を率いる将の位置・体力と、出ている伏兵の様子を
-- Kyuchi.susumeru へ渡し、返ってきた出来事を起こす
-- - 予兆（Yocho）: 将の周りに現れの演出（見た目の種類の Araware。土煙と音）を並べ、将の部隊をその場に止める
--   （HoshinService.overridePosition）。予兆の間に将が倒れたら放す（Modosu）
-- - 不覚の台詞（#365。出来事 Serifu）: 囲まれる将が「救え」の前に状況を一言いう（SerifuService.play。お礼と同じ出し方）。
--   誰がいつ言うかは Kyuchi.susumeru・danOwariOkosu・okosu が出来事で返す（1 人目は予兆と同じ呼び出し、同じ時に予兆に
--   入った次の将は SukueMaByo 秒ずつ後の見回り。別の時計は持たない）。見回り・段が済む時・窓口のどの発動も、出来事を起こす
--   1 か所（okosu）を通る。何人も並べた組の台詞には、出しておく秒（出来事の byo。台詞の仕組みの共通の引数）を渡す。
--   出せなかった台詞は出だしを忘れる（Kyuchi.serifuWasureru。「救え」を待たせない）
-- - 囲む（Kakomu）: 伏兵の頭の部隊（配置の待つ部隊）を将のそばに出す。出す順は段の効果 Shutsugen と同じ
--   （ButaiService.dasuMachi に場所を渡す → GundanService.dasuMachi → JoninService.tochaku）。頭を倒したら残りの兵が敗走する
--   印を付け（無限の追手と同じ）、将の部隊とすぐ交戦にする（ButaiService.startKosen。秘計の伏兵の奇襲と同じ口。近くに
--   味方の部隊がいても断らない）。将はその場にとどめる（JoninService.overrideMokutekichi。とどめている間は上忍同士の
--   データの戦いから外れるので、将の体力を減らすのは下の減りだけになる）
-- - 知らせ「{名前}が伏兵に囲まれた！」（弱体の行は「{名前}が{弱体の名前}で弱体化！」。#372）は、「救え」を出してよくなった
--   見回り（Kyuchi.shiraseToru。不覚の台詞を言わない行は囲んだ見回り、言う行はその行の台詞の出だしから SukueMaByo 秒後）で
--   送る。同じ呼び出しで予兆に入った組は、組の全員が出してよくなった見回りで 1 本にまとめる（#372。1 人ずつだと台詞の後ろに
--   並んで待ちの上限で外れた。#365 の side 1）。弱体が違う行は別の 1 本（Kyuchi.shiraseMatomeOf。GundanService.kyuchiShirase）。
--   時刻は task.delay で持たず、見回りのたびに行の状態から決める。その前に片付いた行は送らず、組でも待たない
-- - 弱体（#372。Jakutai.luau）: 見た目の種類の欄 Jakutai を持つ行が将を囲んだ時（伏兵を出せた時）に、将へ弱体を掛ける
--   （JoninService.setHosei のキー付きの補正と、状態の Attribute の Jakutai。描くのはクライアントの JakutaiController）。
--   見回りのたびに、罠の主が 1 度倒れた弱体を全員から外し（Jakutai.tokeru）、補正の無い将（作り直された上忍）へ掛け直す
-- - 囲んでいる間の見え方（#356）: 囲む伏兵の部隊に、部隊の省ける欄を 2 つ付ける（ButaiService.setNarabi = 囲まれた将を中心に
--   した輪、setWakuSaki = 輪の数までは個体を先に出す。値は Kyuchi.narabiOf・wakuSakiOf）。個体を席に出して席へ戻すのは
--   GeninKotaiService で、ここは付けて外すだけ（救えた・倒された・消えたで外す。部隊が無くなれば ButaiService が忘れる）
-- - 囲んでいる間: 将はその場にとどめたまま、上忍同士の戦いに加える（JoninService.overrideMokutekichi の tatakau。#562）。
--   体力は伏兵の頭との通常の将どうしの計算で減り（固定の秒の式は持たない。将の体が見えている間は、頭の型が当たった分だけ
--   減る。#650）、0 になれば今ある撃破の流れ（一時退避か最終離脱）
--   へそのまま入る。伏兵の頭の攻撃には組の倍率（Kyuchi 節の Tsuyosa の KogekiBai）を掛ける（JoninService.setHosei）。
--   伏兵の交戦は、その行の「救え」を出してよくなるまで待たせる（ButaiService.setKosenMachi）。目標の文「{名前}を救え！」と対象（伏兵の頭 = 目標の光とミニマップの輪）は、
--   DankaiService へ渡す（setKyuchiProvider。何人かは 1 本にまとめる）。出すのは「救え」を出してよい行だけ
--   （Kyuchi.sukueListOf。知らせと同じ決まり）。囲んでいる行に罠の主（#343）がいて戦場に出ていれば、主も対象に足す
--   （主を倒しても救える）
-- - 救えた（Tasuketa）: 将と部隊を放し、味方軍の士気を上げ、将のお礼の台詞を 1 本送る。囲む兵が尽きて頭が残った時は、
--   頭は部隊を失った敵の上忍としてそのまま残る（共通の決まり）
-- - 救えなかった（Utareta）: 知らせ「{名前}が敗走！」を送り（同じ撃破の「一時退避」の札は出さない。
--   GundanService.taihiFudaNashi）、味方軍の士気を下げ、敵軍の士気を上げる（将が倒れた時の共通の上下に足して、合計が
--   組の値になる量）。伏兵は敵の部隊として残り、配置の方針（担当の拠点の防衛）へ戻る
-- - 罠の主（行の欄 nushi。#343）: この主を持つ行が最初に発動した時（予兆）に、主の部隊を率いる上忍と一緒に配置の拠点へ出す
--   （出す順は段の効果 Shutsugen と同じ）。主の上忍が倒されたら、Kyuchi.susumeru が囲まれている将を救えた（理由 Nushi）で
--   返すので、囲んでいた伏兵の頭を幻として消し（JoninService.kesu。残りの兵は、頭を倒した時と同じ印で敗走する）、
--   ほかの救えたと同じに将を放して士気を上げ、お礼の台詞を送る。主ごと・ステージごとの分岐は無い
--   行の欄 nushiSoba（#500）を書いた主は、配置の拠点でなく伏兵の場所（最初に囲まれる将のそば。Kyuchi.nushiIchiOf）に出て、
--   この主を持つ行が囲んだ将の部隊と交戦を始める（伏兵と一緒に戦う。主が戦場にいて倒れていない間）
--   行の欄 nushiDanOwari（#500）を書いた行が、発動しないまま段が進んで消えた（Kieta・DanOwari）時に、主がまだ 1 度も
--   出ていなければ出す（nushiSoba なら罠の地域の中心、無ければ配置の拠点。記録は NushiDanOwari）。もう出た主・倒された主には
--   何もしない（同じ見回りで消えた同じ主の行は、最初の 1 行で出る）
-- - 済む時に窮地を起こす段（段の欄 kyuchiOkosu。#343）: その段が条件を満たして済んだ時に DankaiService から呼ばれ
--   （setKyuchiOkosu）、まだ発動していない行をその場で発動させる（Kyuchi.danOwariOkosu。予兆から先は見回りと同じ）。
--   発動した行は段が進んでも続き、相手のいない行は次の見回りで消える。段は待たない
-- - 伏兵の頭の現れの演出は、将の見た目の欄として JoninService へ渡す（addMitameProvider。強敵と同じ道）
-- - 行の省ける欄（#665。Kyuchi.luau の先頭。省いた行は上のとおり）
--   - hikei: 予兆で、配置の ID を名指しした落石か大火計を起こす（HikeiService.useAt の meizashi。発動者の ID は行ごとに
--     hikeiUserOf）。落石の岩は、行がどう終わっても崩す（iwaKuzusu）。大火計地域（罠だけの印のもの）は、予兆から炎が消えるまでの
--     ほかは地面の枠を隠す（wakuAwaseru）
--   - fukuhei2: 2 隊目も同じ見回りで出す。片方しか出せなければ、出せた隊だけで囲む
--   - kashiraDake: 伏兵の頭も、出た場所にとどめる（overrideMokutekichi の tatakau）。「救え」が出たら、頭と将を斬り合う組にする
--     （JoninService.setKakomiKumi。どちらかの隊が尽きても続く）
--   - kemuri: 囲んでいる間、煙の柱を立てる（Vfx.kemuriHashira）。kaifuku: 救えた時に体力を戻す。oreiNashi: お礼を言わない
-- - 段の表の欄 shita（体力の下限。#665）と段の効果 JoninKaifuku（体力を戻す）も受け持つ。どちらも窮地の行の無いステージでも動き、
--   書いた ID は代わりの上忍へ読み替える（KawariJonin.yomikae）。下限は見回りごとに合わせ、予兆に入った時は秘計より先に外す。
--   一騎打ちの下限とは JoninService.setShita のキーで分ける
--
-- 窓口
-- - DumpKyuchi で、罠ごとの様子・相手の将・発動と囲みと終わりの秒・将の体力と今の 1 秒あたりの減り・伏兵の兵数と頭・
--   囲んでいる間に付けている欄（輪の席の数と半径・枠の優先）・台詞の出だしと送った秒・「救え」を出してよくなる秒と知らせを出した秒・今「救え」を
--   出しているか・両軍の士気・目標を替えているかと、記録を JSON で返す（文字は半角だけ）。記録の Serifu は、不覚の台詞が
--   「罠 ID:将 ID:台詞 ID」、お礼が「台詞 ID」
-- - OkosuKyuchi <罠 ID> [将のキャラクター ID] で、段と地域を見ずに発動させる（省くと行の相手の先頭）
-- - KaifukuJonin <将のキャラクター ID> <割合> で段の効果 JoninKaifuku を、ShitaJonin <将のキャラクター ID> <割合 | off> で体力の
--   下限を、段を待たずに試す（#665。段の表の下限とは別のキー）

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Characters = require(ReplicatedStorage.Shared.Characters)
local Config = require(ReplicatedStorage.Shared.Config)
local Dankai = require(ReplicatedStorage.Shared.Dankai)
local Ground = require(ReplicatedStorage.Shared.Ground)
local Haichi = require(ReplicatedStorage.Shared.Haichi)
local Jonin = require(ReplicatedStorage.Shared.Jonin)
local Jakutai = require(ReplicatedStorage.Shared.Jakutai)
local KawariJonin = require(ReplicatedStorage.Shared.KawariJonin)
local Kyuchi = require(ReplicatedStorage.Shared.Kyuchi)
local Shiki = require(ReplicatedStorage.Shared.Shiki)
local StagePhase = require(ReplicatedStorage.Shared.StagePhase)
local Vfx = require(script.Parent.Parent.Combat.Vfx)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local SentoTomari = require(script.Parent.Parent.SentoTomari)
local ButaiService = require(script.Parent.ButaiService)
local DankaiService = require(script.Parent.DankaiService)
local GundanService = require(script.Parent.GundanService)
local HaichiService = require(script.Parent.HaichiService)
local HikeiService = require(script.Parent.HikeiService)
local HoshinService = require(script.Parent.HoshinService)
local JoninService = require(script.Parent.JoninService)
local SerifuService = require(script.Parent.SerifuService)
local ShikiService = require(script.Parent.ShikiService)
local StageService = require(script.Parent.StageService)

local KyuchiService = {}

-- 「囲まれた！」の知らせを出した（1 組で 1 回。戦況の台詞のきっかけ Kyuchi。#660）
local kakomaretaEvent = Instance.new("BindableEvent")
KyuchiService.kakomareta = kakomaretaEvent.Event

local MIKATA = "Mikatagun"
local TEKI = "Tekigun"
local KIROKU_MAX = 80

type Kiroku = { at: number, dekigoto: string, id: string }

local state: Kyuchi.State? = nil
local partySize = 1
local startAt = os.clock()
-- この出撃で段が 1 つでも済んだか（今の段が無い = 全部済んだ、と読める時だけ罠を消す。開始の直後は読めないことがある）
local sundaAri = false
-- 伏兵の部隊 ID → 頭のキャラクター ID（配置の待つ部隊の将）
local kashiraOf: { [string]: string } = {}
-- 伏兵を出した罠（罠の ID → true）
local dashita: { [string]: boolean } = {}
-- 戦場に出した伏兵の部隊（部隊 ID → true。2 隊の行は、出せた隊だけ。#665）
local detaTai: { [string]: boolean } = {}
-- 「敗走」の知らせをもう送った将（キャラクター ID → true。同じ将の倒れを重ねて知らせない）
local utaretaZumi: { [string]: boolean } = {}
-- 交戦を「救え」まで待たせている罠（罠の ID → 囲んだ将の部隊 ID。部隊が無ければ false。#562）
local kosenMachi: { [string]: string | false } = {}
-- 攻撃の倍率を掛けた伏兵の頭（部隊 ID → キャラクター ID。#562）
local kashiraHosei: { [string]: string } = {}
-- 伏兵の頭の攻撃の倍率の補正のキー（JoninService.setHosei）
local KASHIRA_HOSEI_KEY = "KyuchiKashira"
-- 罠の主（行の欄 nushi。#343）の部隊 ID → 率いる上忍のキャラクター ID（配置から）と、戦場に出した主（部隊 ID → true）
local nushiJonin: { [string]: string } = {}
local nushiDashita: { [string]: boolean } = {}
local kiroku: { Kiroku } = {}
-- 将に掛けた弱体（#372）
local jakutai: Jakutai.State = Jakutai.new()
-- 出撃したステージの ID と、代わりの上忍の表（#665。窮地の行の無いステージでも、段の表の下限と体力の戻しに使う）
local stageId: string? = nil
local kawari: KawariJonin.Hyo? = nil
-- 囲みの間だけ立てる煙の柱を止める関数（罠の ID → 関数。#665）
local kemuriTomeru: { [string]: () -> () } = {}
-- 罠だけの大火計地域（行の欄 hikei）の地面の枠を隠しているか（地域 ID → true）と、枠を出しておく終わりの時刻
local wakuKakushi: { [string]: boolean } = {}
local wakuMade: { [string]: number } = {}
-- 体力の下限を今付けている将（キャラクター ID → true）と、下限のキー（JoninService.setShita。窓口のぶんは別）
local shitaSho: { [string]: boolean } = {}
local SHITA_KEY = "Kyuchi"
local SHITA_KEY_MADOGUCHI = "Madoguchi"

local function round(value: number): number
	return math.round(value * 10) / 10
end

local function nokosu(dekigoto: string, id: string)
	table.insert(kiroku, { at = round(os.clock() - startAt), dekigoto = dekigoto, id = id })
	if #kiroku > KIROKU_MAX then
		table.remove(kiroku, 1)
	end
end

-- 行 teigi が起こす秘計の発動者の ID（#665。行ごとに分けて、岩を探す）
local function hikeiUserOf(teigi: Dankai.Kyuchi): string
	return `Kyuchi:{teigi.id}`
end

-- 行 teigi が落とした岩を崩す（#665。岩が無ければ何もしない）
local function iwaKuzusu(teigi: Dankai.Kyuchi)
	if not teigi.hikei or teigi.hikei.shurui ~= "Rakuseki" then
		return
	end
	local user = hikeiUserOf(teigi)
	for _, effect in HikeiService.getEffects() do
		if effect.user == user and effect.hikei == "Rakuseki" and HikeiService.finishEffect(effect) then
			nokosu("IwaKuzure", `{teigi.id}:{effect.target}`)
		end
	end
end

-- 行 id の煙の柱を止める（#665。無ければ何もしない）
local function kemuriKesu(id: string)
	local tomeru = kemuriTomeru[id]
	if tomeru then
		kemuriTomeru[id] = nil
		tomeru()
	end
end

-- 窮地が使う罠だけの大火計地域の地面の枠を、予兆から炎が消えるまでのほかは隠す（#665。印の無い地域には触らない）
local function wakuAwaseru()
	local now = os.clock()
	for _, wana in if state then state.list else {} do
		local hikei = wana.teigi.hikei
		if not hikei or hikei.shurui ~= "Daikakei" then
			continue
		end
		local chiiki = HaichiService.daikakeiChiikiOf(hikei.id)
		if not chiiki or not chiiki.wanaDake then
			continue
		end
		local kakusu = now >= (wakuMade[hikei.id] or 0)
		if kakusu ~= (wakuKakushi[hikei.id] == true) then
			wakuKakushi[hikei.id] = if kakusu then true else nil
			HaichiService.setDaikakeiKakushi(hikei.id, kakusu)
		end
	end
end

local function clear()
	for _, wana in if state then state.list else {} do
		iwaKuzusu(wana.teigi)
	end
	for id in table.clone(kemuriTomeru) do
		kemuriKesu(id)
	end
	for id in wakuKakushi do
		HaichiService.setDaikakeiKakushi(id, false)
	end
	for id in shitaSho do
		JoninService.setShita(id, nil, SHITA_KEY)
	end
	table.clear(wakuKakushi)
	table.clear(wakuMade)
	table.clear(shitaSho)
	stageId, kawari = nil, nil
	state = nil
	sundaAri = false
	table.clear(kashiraOf)
	table.clear(dashita)
	table.clear(detaTai)
	table.clear(utaretaZumi)
	table.clear(kosenMachi)
	table.clear(kashiraHosei)
	table.clear(nushiJonin)
	table.clear(nushiDashita)
	table.clear(kiroku)
	jakutai = Jakutai.new()
end

-- 罠の地域の中心（ワールド）。拠点の目印がまだ読めなければ nil
local function chushinOf(teigi: Dankai.Kyuchi): Kyuchi.Point?
	local center = ButaiService.kyotenPosition(teigi.chiiki.kyoten)
	if not center then
		return nil
	end
	return { x = center.x + teigi.chiiki.zure.x, z = center.z + teigi.chiiki.zure.z }
end

-- 味方の部隊を率いる将の今（生きている上忍。首領と、まだ戦場に着いていない将は並べない。部隊を失った将は butai が nil）
local function shoList(): { Kyuchi.Sho }
	local list: { Kyuchi.Sho } = {}
	for _, jonin in JoninService.list() do
		if jonin.gun ~= MIKATA or jonin.shuryo or Jonin.isDefeated(jonin) or JoninService.isTochakuMachi(jonin.id) then
			continue
		end
		local butai = if jonin.butai then ButaiService.get(jonin.butai) else nil
		-- 増援の小隊を率いることは無いが、念のため相手にしない（罠と同じ決まり。#301）
		if butai and ButaiService.zoenOf(butai.id) then
			butai = nil
		end
		table.insert(list, {
			id = jonin.id,
			butai = if butai then butai.id else nil,
			x = jonin.position.x,
			z = jonin.position.z,
			health = jonin.health,
			heisu = if butai then butai.heisu else 0,
		})
	end
	return list
end

-- 行 teigi の伏兵のうち、戦場に出した部隊（1 隊目、2 隊目の順）
local function detaTaiOf(teigi: Dankai.Kyuchi): { string }
	local list: { string } = {}
	for _, tai in Kyuchi.fukuheiListOf(teigi) do
		if detaTai[tai] then
			table.insert(list, tai)
		end
	end
	return list
end

-- 伏兵の部隊 tai の今（頭が生きているかと、頭の部隊の兵数）
local function taiOf(tai: string): Kyuchi.Fukuhei
	local kashiraId = kashiraOf[tai]
	local kashira = if kashiraId then JoninService.get(kashiraId) else nil
	local butai = ButaiService.get(tai)
	return {
		kashira = kashira ~= nil and not Jonin.isDefeated(kashira),
		heisu = if butai then butai.heisu else 0,
	}
end

-- 出した伏兵の今（2 隊なら 1 つにまとめる。#665）
local function fukuheiOf(teigi: Dankai.Kyuchi): Kyuchi.Fukuhei
	local list: { Kyuchi.Fukuhei } = {}
	for _, tai in detaTaiOf(teigi) do
		table.insert(list, taiOf(tai))
	end
	return Kyuchi.fukuheiMatome(list)
end

-- 段の表の欄 shita（体力の下限。#665）を、今の段と囲まれている将に合わせる（見回りごと。何度呼んでも同じ）
local function shitaAwaseru()
	local teigi = if stageId then Dankai.get(stageId) else nil
	local shita = if teigi then teigi.shita else nil
	if not shita then
		return
	end
	local dan = DankaiService.imaOf()
	local ids = KawariJonin.yomikae(shita.jonin, kawari)
	for index, honnin in shita.jonin do
		local id = ids[index]
		local jonin = JoninService.get(id)
		local kakomare = state ~= nil and Kyuchi.aiteChuKa(state, id)
		local wariai = if jonin and not Jonin.isDefeated(jonin)
			then Kyuchi.shitaOf(shita, dan, honnin, kakomare)
			else nil
		if jonin and wariai then
			JoninService.setShita(id, jonin.stats.MaxHealth * wariai, SHITA_KEY)
			if not shitaSho[id] then
				shitaSho[id] = true
				nokosu("Shita", `{id}:{wariai}`)
			end
		elseif shitaSho[id] then
			shitaSho[id] = nil
			JoninService.setShita(id, nil, SHITA_KEY)
			nokosu("ShitaHazusu", id)
		end
	end
end

-- 将 id の体力を、最大の割合 wariai まで戻す（#665。今がそれより多ければそのまま）。倒れている将・いない将は false
local function kaifukuSuru(id: string, wariai: number): boolean
	local jonin = JoninService.get(id)
	if not jonin or Jonin.isDefeated(jonin) then
		return false
	end
	local mae = jonin.health
	local ato = Kyuchi.kaifukuOf(mae, jonin.stats.MaxHealth, wariai)
	if ato > mae then
		JoninService.setHealth(id, ato, nil, "Sonota:Kaifuku")
	end
	nokosu("Kaifuku", `{id}:{math.round(mae)}>{math.round(ato)}`)
	return true
end

-- 戦場に出した罠の主の部隊 ID → 主の上忍が倒されたか（倒された主だけ。#343）。「1 度倒れた」で見る（#366。帳簿の軍団が
-- 数えた撃破。GundanService.taoretaKotoAru。主の軍団 ID は部隊 ID と同じ）ので、主が再出撃して戦場に戻っても倒された
-- ままで、大伏兵や囲みは戻らない
local function nushiTaoretaOf(): { [string]: boolean }
	local taoreta: { [string]: boolean } = {}
	for butaiId in nushiDashita do
		local joninId = nushiJonin[butaiId]
		local jonin = if joninId then JoninService.get(joninId) else nil
		if not jonin or Jonin.isDefeated(jonin) or GundanService.taoretaKotoAru(butaiId) then
			taoreta[butaiId] = true
		end
	end
	return taoreta
end

-- 行 teigi の罠の主（#343）を、まだ出していなければ戦場に出す（率いる上忍と一緒に。段の効果 Shutsugen と同じ順）。
-- 場所は deru（nil なら配置の拠点）。記録の名前は kirokuMei
local function dasuNushi(teigi: Dankai.Kyuchi, deru: Kyuchi.Point?, kirokuMei: string)
	local nushi = teigi.nushi
	if not nushi or nushiDashita[nushi] then
		return
	end
	local butai = ButaiService.dasuMachi(nushi, deru)
	if not butai then
		nokosu("NushiShippai", nushi)
		warn(`[Kyuchi] {teigi.id}: 罠の主の部隊 {nushi} を出せなかった`)
		return
	end
	nushiDashita[nushi] = true
	GundanService.dasuMachi(nushi, partySize)
	if butai.jonin then
		JoninService.tochaku(butai.jonin)
	end
	nokosu(kirokuMei, `{teigi.id}:{nushi}`)
	print(`[Kyuchi] {teigi.id}: 罠の主 {nushi} が出た（{kirokuMei}）`)
end

-- 行の秘計（欄 hikei。#665）を、配置の ID の落石地点か大火計地域で起こす。知らせの名前は伏兵の頭。大火計は敵軍の予兆の秒の後に
-- 当たる（Hikei 節の TekiYochoByo）
local function hikeiOkosu(teigi: Dankai.Kyuchi, ichi: Kyuchi.Point)
	local hikei = teigi.hikei
	if not hikei then
		return
	end
	if hikei.shurui == "Daikakei" then
		wakuMade[hikei.id] = os.clock() + (Config.Hikei.TekiYochoByo[hikei.shurui] or 0) + Config.Daikakei.FireTime
		wakuAwaseru()
	end
	-- 頭はまだ戦場に出ていない（囲む時に着く）ので、名前の符号は上忍のデータでなく人物の表から作る
	local kashiraId = kashiraOf[teigi.fukuhei]
	local ok, riyu = HikeiService.useAt(
		hikeiUserOf(teigi),
		if kashiraId then Characters.senjoFugoOf(kashiraId, TEKI, false) else teigi.id,
		TEKI,
		hikei.shurui,
		Vector3.new(ichi.x, Ground.heightAt(ichi.x, ichi.z) or 0, ichi.z),
		nil,
		hikei.id
	)
	nokosu(
		if ok then "Hikei" else "HikeiShippai",
		`{teigi.id}:{hikei.shurui}:{hikei.id}{if ok then "" else ":" .. tostring(riyu)}`
	)
	if not ok then
		warn(`[Kyuchi] {teigi.id}: {hikei.shurui} を {hikei.id} で起こせなかった: {tostring(riyu)}`)
	end
end

-- 予兆。将の周りに現れの演出を並べ、将の部隊をその場に止める
local function yocho(d: Kyuchi.Dekigoto, teigi: Dankai.Kyuchi)
	local ichi = d.ichi :: Kyuchi.Point
	-- 罠の主（#343）。行の欄 nushiSoba（#500）なら、配置の拠点でなく、囲まれる将の位置 ichi のそば（伏兵の場所）へ出す
	dasuNushi(teigi, if teigi.nushiSoba then Kyuchi.nushiIchiOf(ichi, chushinOf(teigi) or ichi) else nil, "Nushi")
	-- 部隊は今の位置に止める（将の位置へ寄せない）
	local butai = if d.butai then ButaiService.get(d.butai) else nil
	if butai then
		-- どの判断にも譲らない差し替え（護衛・足止めより窮地が先。#339 の PM判断 2026-12-05 17:15）
		HoshinService.overridePosition(butai.id, butai.position, nil, nil, true)
	end
	local araware = Kyuchi.arawareOf(teigi.mitame)
	if araware then
		for _, ten in Kyuchi.yochoTenOf(ichi) do
			if Ground.hasGroundAt(ten.x, ten.z) then
				local y = Ground.heightAt(ten.x, ten.z)
				if y then
					Vfx.araware(Vector3.new(ten.x, y, ten.z), araware)
				end
			end
		end
	end
	hikeiOkosu(teigi, ichi)
	nokosu("Yocho", `{teigi.id}:{tostring(d.sho)}`)
	print(`[Kyuchi] {teigi.id}: {tostring(d.sho)} の周りに予兆（{teigi.mitame}）`)
end

-- 行 teigi の伏兵の ban 隊目 tai を、将 shoId（位置 ichi）のそばに出す。出せたら兵数、出せなければ nil
local function kakomuTai(teigi: Dankai.Kyuchi, tai: string, ban: number, shoId: string, ichi: Kyuchi.Point): number?
	local chushin = chushinOf(teigi) or ichi
	local taiKazu = #Kyuchi.fukuheiListOf(teigi)
	local deru = Kyuchi.kashiraIchiOf(ichi, chushin, nil, ban)
	local butai = ButaiService.dasuMachi(tai, deru)
	if not butai then
		nokosu("DasuShippai", tai)
		warn(`[Kyuchi] {teigi.id}: 伏兵の部隊 {tai} を出せなかった`)
		return nil
	end
	detaTai[tai] = true
	GundanService.dasuMachi(tai, partySize)
	if butai.jonin then
		JoninService.tochaku(butai.jonin)
		-- 伏兵の頭の攻撃に組の倍率を掛ける（#562。救う順の差）
		local tsuyosa = Config.Kyuchi.Tsuyosa[teigi.tsuyosa]
		if tsuyosa and tsuyosa.KogekiBai ~= 1 then
			JoninService.setHosei(butai.jonin, KASHIRA_HOSEI_KEY, { { stat = "Attack", multiply = tsuyosa.KogekiBai } })
			kashiraHosei[tai] = butai.jonin
		end
		-- 頭だけの行（#665）は、頭も出た場所にとどめる（兵が尽きても将のそばを離れない）
		if Kyuchi.kashiraDakeKa(teigi) then
			JoninService.overrideMokutekichi(butai.jonin, function()
				return deru
			end, true)
		end
	end
	-- 頭を倒したら残りの兵は敗走する（囲まれた将がその場で自由になる）
	GundanService.setGekihaHaiso(tai, true)
	-- 伏兵は将のそばから動かさない（方針の判断で担当の拠点へ戻さない）
	HoshinService.overridePosition(tai, butai.position)
	-- 囲んでいる間、伏兵の個体を将のまわりの輪に並べ、輪の数までは先に出す（#356。部隊の欄を付けるだけ）
	ButaiService.setNarabi(tai, Kyuchi.narabiOf(shoId, nil, ban, taiKazu))
	ButaiService.setWakuSaki(tai, Kyuchi.wakuSakiOf(nil, taiKazu))
	-- 交戦は「救え」を出してよくなるまで待たせる（#562。kosenHajimeru）
	ButaiService.setKosenMachi(tai, true)
	return butai.heisu
end

-- 囲む。伏兵の頭の部隊（2 隊の行は 2 つ。#665）を将のそばに出して交戦にし、将をその場にとどめる。1 隊でも出せたら true
local function kakomu(d: Kyuchi.Dekigoto, teigi: Dankai.Kyuchi): boolean
	local ichi = d.ichi :: Kyuchi.Point
	local shoId = d.sho :: string
	local hei = 0
	for ban, tai in Kyuchi.fukuheiListOf(teigi) do
		local heisu = kakomuTai(teigi, tai, ban, shoId, ichi)
		if heisu then
			dashita[teigi.id] = true
			hei += heisu
		end
	end
	if not dashita[teigi.id] then
		return false
	end
	kosenMachi[teigi.id] = d.butai or false
	if teigi.kemuri then
		local ten = Kyuchi.kemuriIchiOf(ichi, chushinOf(teigi) or ichi)
		local y = Ground.heightAt(ten.x, ten.z) or Ground.heightAt(ichi.x, ichi.z)
		if y then
			kemuriKesu(teigi.id)
			kemuriTomeru[teigi.id] = Vfx.kemuriHashira(Vector3.new(ten.x, y, ten.z))
		end
	end
	-- その場にとどめたまま、上忍同士の戦いには加える（#562）
	JoninService.overrideMokutekichi(shoId, function()
		return ichi
	end, true)
	-- 囲まれている間に倒されたら、退避の札の代わりに「敗走」の札を出す（同じ将が別の罠でもう 1 度囲まれた時も出す）
	GundanService.taihiFudaNashi[shoId] = true
	utaretaZumi[shoId] = nil
	local jonin = JoninService.get(shoId)
	nokosu("Kakomu", `{teigi.id}:{shoId}:hp={if jonin then math.round(jonin.health) else -1}:hei={hei}`)
	print(`[Kyuchi] {teigi.id}: 伏兵 {table.concat(detaTaiOf(teigi), "+")}（兵 {hei}）が {shoId} を囲んだ`)
	return true
end

-- 待たせていた伏兵の交戦を始める（#562。「救え」を出してよくなった時）。伏兵の頭は、この時から囲んだ将 sho を先に狙う（#651）。囲んだ将の部隊と伏兵を交戦にし、伏兵の場所に出る
-- 罠の主（#500）も囲んだ将の部隊と戦わせる（戦場にいて倒れていない間。もう組なら何もしない）
local function kosenHajimeru(teigi: Dankai.Kyuchi, sho: string?)
	local shoButai = kosenMachi[teigi.id]
	kosenMachi[teigi.id] = nil
	local taiList = detaTaiOf(teigi)
	for _, tai in taiList do
		ButaiService.setKosenMachi(tai, false)
		local kashira = kashiraOf[tai]
		if kashira then
			JoninService.setNeraiSho(kashira, sho)
			-- 頭だけの行（#665）は、どちらかの隊が尽きても頭と将が斬り合い続ける
			if Kyuchi.kashiraDakeKa(teigi) then
				JoninService.setKakomiKumi(kashira, sho)
			end
		end
	end
	if not shoButai then
		return
	end
	for _, tai in taiList do
		local kosen = ButaiService.startKosen(shoButai, tai)
		nokosu(if kosen then "Kosen" else "KosenMachi", `{shoButai}:{tai}`)
	end
	local nushi = teigi.nushi
	local nushiId = if nushi and teigi.nushiSoba and nushiDashita[nushi] then nushiJonin[nushi] else nil
	local nushiSho = if nushiId then JoninService.get(nushiId) else nil
	if nushi and nushiSho and not Jonin.isDefeated(nushiSho) then
		local nushiKosen = ButaiService.startKosen(shoButai, nushi)
		nokosu(if nushiKosen then "NushiKosen" else "NushiKosenNashi", `{shoButai}:{nushi}`)
	end
end

-- 囲む部隊に付けた欄（個体の並び方と枠の優先。#356）と、交戦の待ち・伏兵の頭の攻撃の倍率（#562）・狙う将（#651）・頭のとどまりと
-- 斬り合う組・煙の柱・落とした岩（#665）を外す。部隊がもう無ければ何もしない
local function hazusuRan(teigi: Dankai.Kyuchi)
	local machi = kosenMachi[teigi.id] ~= nil
	kosenMachi[teigi.id] = nil
	for _, tai in Kyuchi.fukuheiListOf(teigi) do
		ButaiService.setNarabi(tai, nil)
		ButaiService.setWakuSaki(tai, nil)
		if machi then
			ButaiService.setKosenMachi(tai, false)
		end
		local kashira = kashiraOf[tai]
		if kashira then
			JoninService.setNeraiSho(kashira, nil)
			if Kyuchi.kashiraDakeKa(teigi) then
				JoninService.setKakomiKumi(kashira, nil)
				if detaTai[tai] then
					JoninService.releaseMokutekichi(kashira)
				end
			end
		end
		local hosei = kashiraHosei[tai]
		if hosei then
			kashiraHosei[tai] = nil
			JoninService.setHosei(hosei, KASHIRA_HOSEI_KEY, nil)
		end
	end
	kemuriKesu(teigi.id)
	iwaKuzusu(teigi)
end

-- 囲んでいた伏兵の部隊を、方針の判断へ戻す
local function fukuheiHanasu(teigi: Dankai.Kyuchi)
	for _, tai in Kyuchi.fukuheiListOf(teigi) do
		HoshinService.release(tai)
	end
end

-- 将と部隊を放す（救えた・伏兵を出せなかった）
local function hanasu(d: Kyuchi.Dekigoto)
	if d.sho then
		JoninService.releaseMokutekichi(d.sho)
		GundanService.taihiFudaNashi[d.sho] = nil
	end
	if d.butai then
		HoshinService.release(d.butai)
	end
end

local function tasuketa(d: Kyuchi.Dekigoto, teigi: Dankai.Kyuchi, wana: Kyuchi.Wana)
	hanasu(d)
	hazusuRan(teigi)
	fukuheiHanasu(teigi)
	if d.sho and teigi.kaifuku then
		kaifukuSuru(d.sho, teigi.kaifuku)
	end
	local shiki = Config.Kyuchi.Shiki[teigi.shiki]
	local kekka = if shiki then ShikiService.ageru(MIKATA, shiki.Tasuketa, "KyuchiTasuketa", d.ichi) else nil
	local byo = round((wana.owariAt or os.clock()) - (wana.kakomiAt or os.clock()))
	nokosu("Tasuketa", `{teigi.id}:{tostring(d.sho)}:{tostring(d.riyu)}:byo={byo}`)
	if kekka then
		nokosu("ShikiAgeru", `Mikatagun:{round(kekka.mae)}>{round(kekka.ato)}`)
	end
	local orei = if d.sho and not teigi.oreiNashi then Kyuchi.oreiOf(d.sho) else nil
	if orei and d.sho then
		local okutta = SerifuService.play(d.sho, orei.hyojo, orei.id, StageService.getMembers())
		nokosu(if okutta then "Serifu" else "SerifuShippai", orei.id)
	end
	print(`[Kyuchi] {teigi.id}: {tostring(d.sho)} を救えた（{tostring(d.riyu)}。囲んでから {byo} 秒）`)
end

local function utareta(d: Kyuchi.Dekigoto, teigi: Dankai.Kyuchi, wana: Kyuchi.Wana)
	-- 将は倒れた時に放されている（JoninService.setHealth）。残った部隊と伏兵を方針の判断へ戻す
	if d.butai then
		HoshinService.release(d.butai)
	end
	hazusuRan(teigi)
	fukuheiHanasu(teigi)
	local shiki = Config.Kyuchi.Shiki[teigi.shiki]
	local byo = round((wana.owariAt or os.clock()) - (wana.kakomiAt or os.clock()))
	nokosu("Utareta", `{teigi.id}:{tostring(d.sho)}:byo={byo}`)
	if shiki then
		-- 共通の撃破の上下は、名前の無い役の将なら出ていない（#551）ので引かない
		local gekihaGun = if d.sho and Shiki.gekihaUgokasuKa(d.sho) then Config.Shiki.Dekigoto.JoninGekiha.Gun else 0
		local mikata, teki = Kyuchi.utaretaTashiOf(shiki, gekihaGun)
		local mae, ato = ShikiService.sageru(MIKATA, mikata, "KyuchiUtareta", d.ichi)
		nokosu("ShikiSageru", `Mikatagun:{tostring(mae and round(mae))}>{tostring(ato and round(ato))}`)
		if teki > 0 then
			local kekka = ShikiService.ageru(TEKI, teki, "KyuchiUtareta", d.ichi)
			if kekka then
				nokosu("ShikiAgeru", `Tekigun:{round(kekka.mae)}>{round(kekka.ato)}`)
			end
		end
	end
	print(`[Kyuchi] {teigi.id}: {tostring(d.sho)} が倒された（囲んでから {byo} 秒）`)
end

-- 不覚の台詞（#365。出来事 Serifu）を出撃メンバーへ送る。何人も並べた組の台詞は、出しておく秒（byo）を渡す。出せなかったら
-- 出だしを忘れる（台詞なしで「救え」を待たせない）
local function serifu(current: Kyuchi.State, d: Kyuchi.Dekigoto, teigi: Dankai.Kyuchi)
	local nakami = d.serifu
	if not nakami or not d.sho then
		return
	end
	local okutta = SerifuService.play(d.sho, nakami.hyojo, nakami.id, StageService.getMembers(), d.byo)
	if not okutta then
		Kyuchi.serifuWasureru(current, teigi.id)
	end
	nokosu(if okutta then "Serifu" else "SerifuShippai", `{teigi.id}:{d.sho}:{nakami.id}`)
end

-- 知らせ「囲まれた！」か弱体（#372）を、「救え」を出してよくなった組のぶんだけ送る（組は全員そろってから 1 本。弱体ごとに 1 本）
local function kakomaretaShirase(current: Kyuchi.State)
	for _, matome in Kyuchi.shiraseMatomeOf(Kyuchi.shiraseToru(current, os.clock(), dashita)) do
		local okutta = GundanService.kyuchiShirase("Kyuchi", matome.sho, matome.jakutai)
		nokosu(
			if okutta then "Shirase" else "ShiraseShippai",
			`Kyuchi:{table.concat(matome.sho, "+")}{if matome.jakutai then ":" .. matome.jakutai else ""}`
		)
		if okutta then
			kakomaretaEvent:Fire()
		end
	end
end

-- 弱体（#372）を将の補正と状態に合わせる。罠の主が 1 度倒れた弱体を全員から外し、掛かっているのに補正の無い将（再起・作り直し
-- の後）へ掛け直す（何度呼んでも同じ）
local function jakutaiAwaseru()
	for _, kakari in Jakutai.tokeru(jakutai, nushiTaoretaOf()) do
		JoninService.setHosei(kakari.sho, Jakutai.keyOf(kakari.id), nil)
		JoninService.setJakutai(kakari.sho, Jakutai.mitameOf(jakutai, kakari.sho))
		nokosu("Tokeru", `{kakari.sho}:{kakari.id}`)
	end
	for _, sho in Jakutai.shoListOf(jakutai) do
		local jonin = JoninService.get(sho)
		if not jonin then
			continue
		end
		local function aru(key: string): boolean
			return jonin.hikeiHosei[key] ~= nil
		end
		for _, id in Jakutai.tarinaiOf(jakutai, sho, aru) do
			JoninService.setHosei(sho, Jakutai.keyOf(id), Jakutai.hoseiOf(id))
			nokosu("Jakutai", `{sho}:{id}`)
		end
		JoninService.setJakutai(sho, Jakutai.mitameOf(jakutai, sho))
	end
end

-- 出来事を順に起こす。囲んだ知らせと倒された知らせは、同じ見回りのぶんを 1 本にまとめる
local function okosu(current: Kyuchi.State, list: { Kyuchi.Dekigoto })
	-- 体力の下限（#665）は、出来事より先に合わせる（予兆の秘計が当たる前に外す）
	shitaAwaseru()
	local utaretaSho: { string } = {}
	for _, d in list do
		local wana = Kyuchi.find(current, d.wana)
		if not wana then
			continue
		end
		local teigi = wana.teigi
		if d.shurui == "Yocho" then
			yocho(d, teigi)
		elseif d.shurui == "Modosu" then
			if d.butai then
				HoshinService.release(d.butai)
			end
			iwaKuzusu(teigi)
			nokosu("Modosu", `{teigi.id}:{tostring(d.sho)}`)
		elseif d.shurui == "Kakomu" then
			-- 伏兵を出せた囲みだけ、行の弱体を掛ける（#372。補正と見た目は下の jakutaiAwaseru）
			if kakomu(d, teigi) then
				Jakutai.kyuchiKara(jakutai, { d }, current, nushiTaoretaOf())
			end
		elseif d.shurui == "Serifu" then
			serifu(current, d, teigi)
		elseif d.shurui == "Tasuketa" then
			if d.riyu == "Nushi" then
				-- 罠の主が倒されて自由になった（#343）。囲んでいた伏兵の頭は幻として消す（撃破に数えない）。頭を失った伏兵は、
				-- 囲む時に付けた印（頭を倒したら敗走）で敗走する
				for _, tai in detaTaiOf(teigi) do
					local kashira = kashiraOf[tai]
					if kashira and JoninService.kesu(kashira) then
						nokosu("KashiraKieru", kashira)
					end
				end
			end
			tasuketa(d, teigi, wana)
		elseif d.shurui == "Utareta" then
			utareta(d, teigi, wana)
			-- 同じ将の倒れは 1 回だけ知らせる
			if d.sho and not utaretaZumi[d.sho] then
				utaretaZumi[d.sho] = true
				table.insert(utaretaSho, d.sho)
			end
		elseif d.shurui == "Kieta" then
			if d.riyu == "FukuheiNashi" then
				hanasu(d)
			end
			hazusuRan(teigi)
			nokosu("Kieta", `{teigi.id}:{tostring(d.riyu)}`)
			print(`[Kyuchi] {teigi.id}: 消えた（{tostring(d.riyu)}）`)
			-- 発動しないまま段が過ぎた。行の欄 nushiDanOwari（#500）なら、まだ出ていない主を出す（伏兵の場所 = 地域の中心）
			if d.riyu == "DanOwari" and teigi.nushiDanOwari then
				dasuNushi(teigi, if teigi.nushiSoba then chushinOf(teigi) else nil, "NushiDanOwari")
			end
		end
	end
	jakutaiAwaseru()
	-- 知らせは、この見回りの台詞を送った後に送る（組の最後の将の台詞が、組の知らせより先に順番待ちへ入る）
	kakomaretaShirase(current)
	if #utaretaSho > 0 then
		local okutta = GundanService.kyuchiShirase("Utareta", utaretaSho)
		nokosu(if okutta then "Shirase" else "ShiraseShippai", `Utareta:{table.concat(utaretaSho, "+")}`)
	end
end

local function nyuryokuOf(current: Kyuchi.State, dt: number): Kyuchi.Nyuryoku
	local chushin: { [string]: Kyuchi.Point } = {}
	local fukuhei: { [string]: Kyuchi.Fukuhei } = {}
	for _, wana in current.list do
		local id = wana.teigi.id
		local c = chushinOf(wana.teigi)
		if c then
			chushin[id] = c
		end
		if dashita[id] then
			fukuhei[id] = fukuheiOf(wana.teigi)
		end
	end
	local dan = DankaiService.imaOf()
	return {
		now = os.clock(),
		dt = dt,
		dan = dan,
		zenbuSunda = dan == nil and sundaAri,
		sho = shoList(),
		chushin = chushin,
		fukuhei = fukuhei,
		nushiTaoreta = nushiTaoretaOf(),
	}
end

-- 囲まれている（予兆の間も）将の率いる部隊が、増援の合流や再編で替わっていたら、替わった部隊にも足止めを掛け直す（#657。掛けない
-- と、部隊だけが将を置いて方針の行き先へ歩く。放す時は、今の部隊を放す）
local function tomeNaosu(current: Kyuchi.State)
	for _, wana in current.list do
		local sho = wana.sho
		if not sho or (wana.jotai ~= "Yocho" and wana.jotai ~= "Kakomi") then
			continue
		end
		local jonin = JoninService.get(sho)
		local butai = if jonin and jonin.butai then ButaiService.get(jonin.butai) else nil
		if not butai or HoshinService.saisakiKa(butai.id) then
			continue
		end
		if HoshinService.overridePosition(butai.id, butai.position, nil, nil, true) then
			wana.butai = butai.id
			if kosenMachi[wana.teigi.id] ~= nil then
				kosenMachi[wana.teigi.id] = butai.id
			end
			nokosu("TomeNaosu", `{wana.teigi.id}:{butai.id}`)
		end
	end
end

local function susumeru(dt: number)
	local current = state
	wakuAwaseru()
	if StageService.getPhase() ~= "Battle" then
		return
	end
	-- 見せ場で戦場を止めている間（#680）は進めない
	if SentoTomari.chuKa() then
		return
	end
	if not current then
		shitaAwaseru()
		return
	end
	okosu(current, Kyuchi.susumeru(current, nyuryokuOf(current, dt)))
	tomeNaosu(current)
	-- 「救え」を出してよくなった囲みから、待たせていた交戦を始める（#562）
	local now = os.clock()
	for _, wana in current.list do
		if kosenMachi[wana.teigi.id] ~= nil and wana.jotai == "Kakomi" and Kyuchi.sukueDeruKa(wana, now) then
			kosenHajimeru(wana.teigi, wana.sho)
		end
	end
end

-- 済む時に窮地を起こす段（段の欄 kyuchiOkosu。#343）danId が済んだ。まだ発動していない行を、その場で発動させる
local function danOwariOkosu(danId: string)
	local current = state
	if not current or StageService.getPhase() ~= "Battle" then
		return
	end
	local list = Kyuchi.danOwariOkosu(current, danId, shoList(), os.clock(), nushiTaoretaOf())
	-- 記録の数は発動した行の数（返りには不覚の台詞の出来事も並ぶので、予兆だけ数える）
	local hatsudo = 0
	for _, d in list do
		if d.shurui == "Yocho" then
			hatsudo += 1
		end
	end
	nokosu("DanOwariOkosu", `{danId}:{hatsudo}`)
	okosu(current, list)
end

local function onStarted(info: StageService.StartInfo)
	clear()
	stageId, kawari = info.stageId, info.kawari
	partySize = info.partySize
	startAt = os.clock()
	-- 代わりの上忍の隊（KawariJonin）にも窮地を起こすよう、代えた将の表を渡す（#657）
	local current = Kyuchi.new(info.stageId, info.kawari)
	if not current then
		return
	end
	state = current
	local haichi = Haichi.get(info.stageId)
	for _, wana in current.list do
		for _, butai in if haichi then haichi.butai else {} do
			if butai.jonin and table.find(Kyuchi.fukuheiListOf(wana.teigi), butai.id) then
				kashiraOf[butai.id] = butai.jonin
			end
			if butai.id == wana.teigi.nushi and butai.jonin then
				nushiJonin[butai.id] = butai.jonin
			end
		end
	end
end

-- 今、囲まれている将の目標の文（符号。Kyuchi.mokuhyoFugoOf。#462）と対象（伏兵の頭）。「救え」を出してよい行だけ（不覚の台詞を出した組は、予兆から
-- SukueMaByo 秒後から。#365）。出す行が無ければ文は nil
local function mokuhyoOf(): (string?, { string })
	local current = state
	if not current then
		return nil, {}
	end
	local names: { string } = {}
	local taisho: { string } = {}
	-- 囲んでいる行の罠の主（#343。倒すと囲まれている将が全員自由になる）。戦場に出ていて倒れていなければ、主も対象にする
	local nushiTaisho: { string } = {}
	for _, wana in Kyuchi.sukueListOf(current, os.clock()) do
		local jonin = if wana.sho then JoninService.get(wana.sho) else nil
		if jonin and not Jonin.isDefeated(jonin) then
			table.insert(names, jonin.displayFugo)
			-- 2 隊で囲む行（#665）は、残っている頭だけ
			local taiList = Kyuchi.fukuheiListOf(wana.teigi)
			for _, tai in taiList do
				local kashira = kashiraOf[tai]
				if kashira and (#taiList == 1 or (detaTai[tai] and taiOf(tai).kashira)) then
					table.insert(taisho, kashira)
				end
			end
			local nushi = wana.teigi.nushi
			local nushiId = if nushi and nushiDashita[nushi] then nushiJonin[nushi] else nil
			local nushiSho = if nushiId then JoninService.get(nushiId) else nil
			if nushiId and nushiSho and not Jonin.isDefeated(nushiSho) and not table.find(nushiTaisho, nushiId) then
				table.insert(nushiTaisho, nushiId)
			end
		end
	end
	for _, id in nushiTaisho do
		table.insert(taisho, id)
	end
	return Kyuchi.mokuhyoFugoOf(names), taisho
end

local function registerDebugCommands()
	DebugCommand.register(
		"DumpKyuchi",
		"",
		"出撃したステージの窮地（#339）: 罠ごとの様子 jotai（Machi・Yocho・Kakomi・Tasuketa・Utareta・Kieta）・段 dan・"
			.. "相手の将 sho と部隊 butai・発動 yocho と囲み kakomi と終わり owari の秒（出撃から）・囲んでから終わるまで byo・"
			.. "終わった理由 riyu・将の体力 hp と上限 hpMax と囲んだ時 hp0・今の 1 秒あたりの減り heriByo と減らした合計 heri・"
			.. "伏兵の部隊 fukuhei と兵数 hei・出た時 hei0・頭 kashira と生きているか ikiteru・囲んでいる間に伏兵の部隊へ"
			.. "付けている欄（輪の席の数 wa と半径 waHankei・枠の優先 saki。#356。席の個体は DumpNarabi）・「救え」（知らせと"
			.. "目標）を出してよくなる秒 sukueMachi（#365。不覚の台詞の出だし serifuAt + SukueMaByo。台詞を言わない行は無い）・"
			.. "台詞の出だし serifuAt と送った秒 hanashita・台詞を出しておく秒 serifuByo（何人も並べた組だけ）・知らせ「囲まれた」を出した秒 "
			.. "shirase・今「救え」を出しているか sukue・地域の中心と大きさ・"
			.. "今地域の中にいる相手 naka と、今の段 ima・同時の数 doji・両軍の士気 shiki・目標を替えているか mokuhyoKae・"
			.. "目標の対象 taisho・記録 kiroku と、罠の主（#343。行の nushi）ごとの部隊 butai・上忍 jonin・戦場に出たか deta・"
			.. "倒されたか taoreta と、この出撃で弱体（#372）が掛かった将ごとの jakutai（今掛かっている弱体 ima・体の見た目の"
			.. "Attribute mitame・弱体ごとの今の能力値の倍率 bai（今の値 ÷ その弱体の補正だけを除いた値。外れると 1））を JSON で返す。"
			.. "記録の Serifu は、不覚の台詞（#365）が「罠 ID:将 ID:台詞 ID」、お礼が「台詞 ID」。弱体は Jakutai（掛けた）・Tokeru（外した）"
			.. "が「将 ID:弱体」、知らせは Shirase が「Kyuchi:将 ID+…[:弱体]」。省ける欄（#665）は、部隊ごとの今 tai（部隊 butai・出たか "
			.. "deta・兵数 hei・頭 kashira・生きているか ikiteru・席の数 wa と何席おきか tobi と始め hajime・枠の優先 saki・頭の位置 x z）・"
			.. "秘計 hikei（種類・配置の ID・岩が今あるか iwa）・煙の柱が立っているか kemuri・kashiraDake・kaifuku・oreiNashi。"
			.. "shita は体力の下限を付けた将（下限 shita・付けた側ごとの値 kagi・体力 hp と上限 hpMax）",
		function()
			local current = state
			local now = os.clock()
			local wanaList = {}
			local function byoOf(at: number?): number?
				return if at then round(at - startAt) else nil
			end
			for _, wana in if current then current.list else {} do
				local teigi = wana.teigi
				local jonin = if wana.sho then JoninService.get(wana.sho) else nil
				local fukuhei = if dashita[teigi.id] then fukuheiOf(teigi) else nil
				local c = chushinOf(teigi)
				local naka = {}
				for id in wana.haitta do
					table.insert(naka, id)
				end
				table.sort(naka)
				local owari = wana.owariAt
				local narabi = ButaiService.narabiOf(teigi.fukuhei)
				local taiList = {}
				for _, tai in Kyuchi.fukuheiListOf(teigi) do
					local ima = if detaTai[tai] then taiOf(tai) else nil
					local seki = ButaiService.narabiOf(tai)
					local kashira = if kashiraOf[tai] then JoninService.get(kashiraOf[tai]) else nil
					table.insert(taiList, {
						butai = tai,
						deta = detaTai[tai] == true,
						hei = if ima then ima.heisu else nil,
						kashira = kashiraOf[tai],
						ikiteru = if ima then ima.kashira else nil,
						wa = if seki then seki.kazu else nil,
						tobi = if seki then seki.tobi else nil,
						hajime = if seki then seki.hajime else nil,
						saki = ButaiService.wakuSakiOf(tai),
						x = if ima and kashira then round(kashira.position.x) else nil,
						z = if ima and kashira then round(kashira.position.z) else nil,
					})
				end
				local hikei = teigi.hikei
				local iwa = false
				for _, effect in HikeiService.getEffects() do
					iwa = iwa or (effect.user == hikeiUserOf(teigi) and effect.hikei == "Rakuseki")
				end
				table.insert(wanaList, {
					id = teigi.id,
					jotai = wana.jotai,
					dan = teigi.dan,
					mitame = teigi.mitame,
					nushi = teigi.nushi,
					sho = wana.sho,
					butai = wana.butai,
					yocho = byoOf(wana.yochoAt),
					kakomi = byoOf(wana.kakomiAt),
					owari = byoOf(owari),
					byo = if wana.kakomiAt then round((owari or now) - wana.kakomiAt) else nil,
					riyu = wana.riyu,
					hp = if jonin then math.round(jonin.health) else nil,
					hpMax = if jonin then math.round(jonin.stats.MaxHealth) else nil,
					hp0 = if wana.hajimeHealth then math.round(wana.hajimeHealth) else nil,
					kosenMachi = if kosenMachi[teigi.id] ~= nil then true else nil,
					fukuhei = teigi.fukuhei,
					hei = if fukuhei then fukuhei.heisu else nil,
					hei0 = wana.hajimeHeisu,
					kashira = kashiraOf[teigi.fukuhei],
					tai = taiList,
					hikei = if hikei then { shurui = hikei.shurui, id = hikei.id, iwa = iwa } else nil,
					kemuri = if teigi.kemuri then kemuriTomeru[teigi.id] ~= nil else nil,
					kashiraDake = if Kyuchi.kashiraDakeKa(teigi) then true else nil,
					kaifuku = teigi.kaifuku,
					oreiNashi = teigi.oreiNashi,
					ikiteru = if fukuhei then fukuhei.kashira else nil,
					wa = if narabi then narabi.kazu else nil,
					waHankei = if narabi then narabi.hankei else nil,
					saki = ButaiService.wakuSakiOf(teigi.fukuhei),
					serifuAt = byoOf(wana.serifuAt),
					hanashita = byoOf(wana.hanashitaAt),
					serifuByo = wana.serifuByo,
					sukueMachi = if wana.serifuAt
						then round(wana.serifuAt + Config.Kyuchi.SukueMaByo - startAt)
						else nil,
					shirase = byoOf(wana.shiraseAt),
					sukue = Kyuchi.sukueDeruKa(wana, now),
					x = if c then math.round(c.x) else nil,
					z = if c then math.round(c.z) else nil,
					sizeX = teigi.chiiki.size.x,
					sizeZ = teigi.chiiki.size.z,
					naka = naka,
				})
			end
			local bun, taisho = mokuhyoOf()
			local taoreta = nushiTaoretaOf()
			local nushiList = {}
			for _, butaiId in if current then Kyuchi.nushiListOf(current) else {} do
				table.insert(nushiList, {
					butai = butaiId,
					jonin = nushiJonin[butaiId],
					deta = nushiDashita[butaiId] == true,
					taoreta = taoreta[butaiId] == true,
				})
			end
			local jakutaiList = {}
			local jakutaiSho = {}
			for sho in jakutai.kiroku do
				table.insert(jakutaiSho, sho)
			end
			table.sort(jakutaiSho)
			for _, sho in jakutaiSho do
				local jonin = JoninService.get(sho)
				local bai = {}
				for _, id in jakutai.kiroku[sho] do
					local each = {}
					for name, value in if jonin then Jonin.hoseiBaiOf(jonin, Jakutai.keyOf(id)) else {} do
						each[name] = math.round(value * 1000) / 1000
					end
					bai[id] = each
				end
				local folder = ReplicatedStorage:FindFirstChild(JoninService.FOLDER)
				local jotai = if folder then folder:FindFirstChild(sho) else nil
				table.insert(jakutaiList, {
					sho = sho,
					ima = Jakutai.listOf(jakutai, sho),
					mitame = if jotai then jotai:GetAttribute("Jakutai") else nil,
					bai = bai,
				})
			end
			local shitaList = {}
			for _, jonin in JoninService.list() do
				local shita = JoninService.shita[jonin.id]
				if shita then
					table.insert(shitaList, {
						sho = jonin.id,
						shita = round(shita),
						kagi = JoninService.shitaListOf(jonin.id),
						hp = math.round(jonin.health),
						hpMax = math.round(jonin.stats.MaxHealth),
					})
				end
			end
			return HttpService:JSONEncode({
				jakutai = jakutaiList,
				shita = shitaList,
				nushi = nushiList,
				stage = if current then current.stageId else nil,
				ima = DankaiService.imaOf(),
				doji = if current then Kyuchi.dojiOf(current) else 0,
				shiki = {
					Mikatagun = round(ShikiService.ofGun(MIKATA)),
					Tekigun = round(ShikiService.ofGun(TEKI)),
				},
				mokuhyoKae = bun ~= nil and workspace:GetAttribute(Dankai.MOKUHYO_ATTRIBUTE) == bun,
				taisho = taisho,
				wana = wanaList,
				kiroku = kiroku,
			})
		end
	)
	DebugCommand.register(
		"OkosuKyuchi",
		"<罠 ID> [将のキャラクター ID]",
		"待っている窮地の罠（#339）を、段と地域を見ずに発動させる（確認用。予兆から先は見回りと同じ）。将を省くと行の相手の先頭。"
			.. "発動したら「罠 ID:将 ID」、できなければ理由（NoStage・NoWana・NoSho・Jotai<様子>・AiteChu・NoButai・DojiJogen）を返す",
		function(id, shoId)
			local current = state
			if not current or StageService.getPhase() ~= "Battle" then
				return "NoStage"
			end
			local wana = if type(id) == "string" then Kyuchi.find(current, id) else nil
			if not wana then
				return "NoWana"
			end
			local kouho = wana.teigi.aite.kouho
			local aite = if type(shoId) == "string" then shoId else (if kouho then kouho[1] else nil)
			local sho: Kyuchi.Sho? = nil
			for _, item in shoList() do
				if item.id == aite then
					sho = item
				end
			end
			if not sho then
				return "NoSho"
			end
			local dekigoto, riyu = Kyuchi.okosu(current, wana.teigi.id, sho, os.clock())
			if not dekigoto then
				return tostring(riyu)
			end
			okosu(current, dekigoto)
			return `{wana.teigi.id}:{sho.id}`
		end
	)
	DebugCommand.register(
		"KaifukuJonin",
		"<将のキャラクター ID> <割合 0〜1>",
		"段の効果 JoninKaifuku（#665）を、段を待たずに 1 人へ起こす（代わりの上忍へ読み替え、体力を最大の割合まで戻す。今が多ければ"
			.. "そのまま）。「将 ID:hp=今/上限」、できなければ理由（NoArgs・Taorete）を返す",
		function(id, wariai)
			local atai = tonumber(wariai)
			if type(id) ~= "string" or not atai or atai <= 0 or atai > 1 then
				return "NoArgs"
			end
			local honto = KawariJonin.yomikae({ id }, kawari)[1]
			local jonin = JoninService.get(honto)
			if not jonin or not kaifukuSuru(honto, atai) then
				return "Taorete"
			end
			return `{honto}:hp={math.round(jonin.health)}/{math.round(jonin.stats.MaxHealth)}`
		end
	)
	DebugCommand.register(
		"ShitaJonin",
		"<将のキャラクター ID> <割合 0〜1 | off>",
		"将の体力の下限（#665）を、段を待たずに付ける・外す（段の表の下限とは別のキー Madoguchi。いちばん高い下限が効く）。"
			.. "「将 ID:shita=今の下限」（無ければ off）、できなければ理由（NoArgs・NoSho）を返す",
		function(id, wariai)
			local atai = tonumber(wariai)
			if type(id) ~= "string" or (wariai ~= "off" and (not atai or atai <= 0 or atai > 1)) then
				return "NoArgs"
			end
			local honto = KawariJonin.yomikae({ id }, kawari)[1]
			local jonin = JoninService.get(honto)
			if not jonin then
				return "NoSho"
			end
			JoninService.setShita(honto, if atai then jonin.stats.MaxHealth * atai else nil, SHITA_KEY_MADOGUCHI)
			local ima = JoninService.shita[honto]
			return `{honto}:shita={if ima then tostring(math.round(ima)) else "off"}`
		end
	)
end

-- 将 id が今、窮地で囲まれているか（予兆の間は含まない。#664）
function KyuchiService.kakomiChuKa(id: string): boolean
	local current = state
	for _, wana in if current then current.list else {} do
		if wana.jotai == "Kakomi" and wana.sho == id then
			return true
		end
	end
	return false
end

function KyuchiService.start()
	registerDebugCommands()
	-- 伏兵の頭の現れの演出（見た目の種類）を、将の見た目の欄として渡す
	JoninService.addMitameProvider(function(id: string)
		local current = state
		for _, wana in if current then current.list else {} do
			local kashiraKa = false
			for _, tai in Kyuchi.fukuheiListOf(wana.teigi) do
				kashiraKa = kashiraKa or kashiraOf[tai] == id
			end
			if kashiraKa then
				local araware = Kyuchi.arawareOf(wana.teigi.mitame)
				return if araware then { araware = araware } else nil
			end
		end
		return nil
	end)
	DankaiService.setKyuchiProvider(mokuhyoOf)
	-- 段の効果 JoninKaifuku（#665）: 書いた将（代わりの上忍へ読み替え）の体力を戻す。倒れている将は飛ばす
	DankaiService.setKokaUke("JoninKaifuku", function(koka: Dankai.Koka): string?
		local wariai = koka.wariai :: number
		local modoshita: { string } = {}
		for _, id in KawariJonin.yomikae(koka.jonin :: { string }, kawari) do
			if kaifukuSuru(id, wariai) then
				table.insert(modoshita, id)
			end
		end
		return `{table.concat(modoshita, "+")}:{wariai}`
	end)
	-- 済む時に窮地を起こす段（#343）が済んだ時に、まだ発動していない行を発動させる
	DankaiService.setKyuchiOkosu(danOwariOkosu)
	StageService.started:Connect(onStarted)
	StageService.phaseChanged:Connect(function(next: StagePhase.Phase)
		if next == "Lobby" then
			clear()
		end
	end)
	DankaiService.sunda:Connect(function()
		sundaAri = true
	end)
	task.spawn(function()
		local mae = os.clock()
		while true do
			task.wait(Config.Kyuchi.Interval)
			local now = os.clock()
			-- 止まっていた間（イベントシーンなど）の分をまとめて減らさない
			local dt = math.min(now - mae, Config.Kyuchi.Interval * 2)
			mae = now
			local ok, problem = pcall(susumeru, dt)
			if not ok then
				warn(`[Kyuchi] 見回りが失敗した: {problem}`)
			end
		end
	end)
end

return KyuchiService
