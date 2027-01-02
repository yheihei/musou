--!strict
-- 段階の目標（#159。伊賀2「伊賀の城 炎上」の襲来 → 救出 → 脱出）を進める。表と判断は ReplicatedStorage.Shared.Dankai。
--
-- - 段階の目標の表のあるステージへ出撃したら（StageService.started）記録を作り、ロビーへ戻ったら手放す
-- - 上忍の撃破（JoninService.defeated）を覚え、間隔（Config.luau の Dankai 節の Interval）ごとに、到達の段なら出撃メンバーの
--   位置を調べて、済んだ段を進める。進めるのは戦闘のフェーズの間だけ
-- - 番の来た段の目標の指示を、台詞と同じ Remotes.PlaySerifu で出撃メンバーへ1回送る（Mokuhyo と同じ知らせの並び・効果音）。
--   話者は味方軍の首領の ID を借りる（会話の枠には出ない）。目標の文の Attribute を先に書いてから送る。クライアントは届いた時に
--   目標の音を鳴らし（台詞の順番待ちを通さない。#314 の PM判断 2026-12-06 13:45。MokuhyoKanri.todoita）、文字の知らせは
--   順番が来たら出す
-- - 最後の段が済んだら、表の勝ちの理由を ShohaiService へ知らせる（同じ時に起きた負けがあれば、負けが先）
-- - 段階の目標のあるステージでは、ShohaiService がふだんの勝ち（敵軍の首領の撃破・敵軍の本陣の制圧）を外す
-- - 今の段の ID と目標の文を workspace の Attribute（DankaiIma・DankaiMokuhyo）に書く（無いステージと全部済んだ後は空）。
--   クライアント（HikeiNoticeController）は、この文を戦闘の出撃メンバーの間、知らせの並びに残して出す
-- - 今の段の、目標の指示で示す対象（まだ倒していない上忍・まだ落としていない拠点・たどり着く拠点。Dankai.taishoListOf）も
--   Attribute（DankaiTaisho）に書く。段が進んだとき・上忍の撃破・拠点の制圧のたびに書き直し、指示を送る前に書く
--   （クライアントは、この対象の全部へ戦場の光とミニマップの丸い強調を、済むまで出し続ける。MokuhyoKanri.hikariTaisho。
--   本人の依頼 2026-11-23・2026-12-01。#234）
-- - 制圧の段の番の間に拠点を 1 つ初めて落として残りがあるときは、同じ指示をもう 1 回送って残りを示し直す
--   （Dankai.shimeshiNaosuOf。記録は MokuhyoNaoshi）
-- - 味方軍の拠点の制圧（KyotenService.seiatsu）も覚える（制圧の段。#159 の PM判断 2026-11-20）
-- - 攻城兵器が働いたこと（heikiHataraita。#244。HeikiService が知らせる）も覚える（攻城兵器の段 HeikiZenin）
-- - 火をつける所に火がついたこと（hiTsuita。#702。HiTsukeService が知らせる）も覚える（火をつける段 HiTsuke）。篝火を今倒せるかは
--   hiBanKa で引く
-- - 今の段の番の攻城兵器が、手前の拠点が味方軍のものでないために出られずに待っている間（#300 の PM判断 2026-12-05 05:10。
--   HeikiService が setTorikaesuProvider で渡す拠点の並び）、目標の文と対象の Attribute を「<拠点の名>を取り返せ！」と
--   その拠点に替える（文は Heiki.torikaeseTextOf。この出撃で 1 度も落としていない拠点が混じれば「落とせ！」）。拠点が
--   味方軍に戻ったら元の文と対象へ戻し、今の段の指示をもう 1 回送る（記録は Torikaesu・TorikaesuOwari・MokuhyoModoshi）。
--   替えるのは Attribute だけなので、残す目標の枠・目標の行・戦場の光・ミニマップは今までの道筋で替わる。拠点の持ち主と
--   兵器の状態は合図を待たず、段を調べる間隔ごとに見直す
-- - 文が「<拠点の名>を取り返せ！」へ替わった時は、段の指示と同じ目標の音を 1 回鳴らす（#314 の PM判断 2026-12-05。
--   判断は Dankai.kaeOtoOf・kaeMachiOf）。合図の文を Attribute（DankaiMokuhyoKae）に書き、段の指示と同じ
--   Remotes.PlaySerifu で合図の ID（Dankai.KAE_MOKUHYO）を出撃メンバーへ送る（記録は MokuhyoKae）。文が替わった処理の次の
--   順番ですぐ送る（段を調べる間隔を待たない。kaeOkuru）。同じ文のままの見直し・
--   「取り返せ！」のまま名が減るだけ・「落とせ！」・窮地の「救え！」では送らない。3 段の頭の「落とせ！」も今までどおり
--   音なし（段の指示はクライアントが今の文でないので捨てる）
-- - 差し替えている間に段が進んで、戻ると同時に次の段の指示を送った時は、戻った時の送り直しを重ねない（#314。#300 の
--   side 2。Dankai.modoshiOkuruOf。記録は MokuhyoModoshiKasane）
-- - 味方の将が伏兵に囲まれている間（#339 の窮地。KyuchiService が setKyuchiProvider で渡す文と対象）、目標の文と対象の
--   Attribute を「<将の名>を救え！」と伏兵の頭に替える（上の拠点を取りに行く指示より先。将の体力が減っていく間だけの
--   急ぐ指示）。救えたか将が倒されたら元の文と対象へ戻し、今の段の指示をもう 1 回送る（記録は Kyuchi・KyuchiOwari・
--   MokuhyoModoshi）
-- - 段が済んだら、表の効果（koka）を済んだ順に起こす。門の開け閉めは MonService、待っている部隊の出現は
--   ButaiService.dasuMachi → GundanService.dasuMachi（帳簿）→ JoninService.tochaku（率いる上忍）の順。開始時から持ち場で
--   待っている部隊（配置の mochiba。#367）は HoshinService.ugokidasu で動き出させる（記録は Ugokidasu）。起こした後に
--   sunda（ステージ ID、段 ID）で知らせる（TsuijuService が付いてくる人物を動かす）
-- - 制限時間のある段（表の seigenByo。#399）は、段を調べる間隔ごとに時刻を渡して秒を数える（Dankai.susumu の now）。
--   時間切れで進んだ段も済んだ段として効果を起こし、sunda で知らせる（記録は JikanGire → Sunda の順）。窓口の SusumeDankai で
--   進めた段は、shippai を渡した時だけ失敗に数え、次の段の秒は次の評価から数え直す。今の段の制限時間と番の来た時刻
--   （workspace:GetServerTimeNow の秒）を workspace の Attribute（Dankai.SEIGEN_BYO_ATTRIBUTE・SEIGEN_HAJIME_ATTRIBUTE。
--   無い段は 0）に書き、目標の行が残りの秒を出す（#473）。目標の文を差し替えている間（将を救え・拠点を取り返せ）は 0 を
--   書いて秒を出さない（数えるのは続ける。差し替えた文に段の秒が付いて見えた。本人 2026-12-16）。耐える段は、段の欄
--   nokoriByo を書いた時だけ、済むまでの秒を同じ所に出す（#667。SEIGEN_TAERU_ATTRIBUTE を true にして、少なくなっても危険の
--   色にさせない）
-- - 段の欄 mamoruKyoten（#667）の拠点は、番の間、味方軍の拠点である限り耐久を減らさない（KyotenService.setMamori。記録は
--   Mamoru・MamoruOwari）
-- - 策の成功と失敗（#405 の PM判断 2026-12-08 07:15）: 失敗しうる段（制限時間・耐える）の済み方を、workspace の Attribute
--   （Dankai.SAKU_ATTRIBUTE。「Monomi:Seiko,Yodo:Shippai」）に書き、kekkaOf でも引ける（読む側は、この状態か、下の効果の
--   受け口で受ける）。条件つきの効果（表の効果の欄 moshi）は、指した段の済み方が合う時だけ起こす（Dankai.kokaOkoruKa。
--   起こさなかった効果は記録に KokaTobashi）。耐える段（Taeru）は、番の間に将が倒れたら（JoninService.defeated）その場で
--   失敗として進む（記録は JikanGire でなく Shippai → Sunda）。番が来た時に将がもう倒れている時も、その評価で失敗として
--   進む（#405 の PM判断 2026-12-08 09:10。今倒れているかを taoreteiru で Dankai.susumu に渡す。秒は進まず、段の番を読む
--   狙撃も飛ばない）
-- - 策の成否の札（#472。段の欄 sakuFuda）: 済んだ札の段を全部並べた値（SakuFuda.textOf）を workspace の Attribute
--   （SakuFuda.ATTRIBUTE）に書く。画面（HikeiNoticeController）が前の値と比べ、増えた段の札を知らせの並びに出す。段の効果
--   （成否の台詞）より先に書く（札 → 成否の台詞の順に見せる。ObiJun.luau の「策が済んだ時の順」）
-- - 番の間だけ守る将を留める（耐える段の条件の欄 tomeru。#447）: 評価のたびに Dankai.tomeruOf で今留める将を引き、持ち場
--   （条件の拠点の中心）と半径を JoninService.setTomeru へ渡す。番が過ぎた・失敗が決まった・戦闘のフェーズでなくなったら
--   放す（記録は Tomeru・TomeruOwari。窓口の DumpDankai の tomeru に、留めている将・半径・持ち場からの今の距離）
-- - 将が生きている間、軍の士気を少しずつ上げる（段の表の欄 shikiJonin。#406。伊賀4 の弁天の祝詞）: 見回りのたびに、行の将が
--   戦場にいて倒れていなければ、間隔の秒ごとに ShikiService.ageru で上げる（上限は Dankai.shikiJoninRyoOf。記録は ShikiJonin・
--   上限で上げなかった時は ShikiJoninJogen）。将がいない・倒れた間は数えず、戻ったらそこから間隔を数え直す
-- - ほかのサービスが受ける効果（TobidoguKae・HeikiKae・TobidoguKarauchi。#405。ShuryoIdo。#657）は、受け口（setKokaUke）へ渡す。ここは飛び道具・攻城兵器の
--   サービスを知らない（どちらもこのサービスを読むので、こちらから読むと輪になる）。受け口の無い効果は記録に KokaUkeNashi
-- - 効果は出撃の通し番号（kai）ごと。前の出撃の段の進みが、次の出撃の門や部隊を動かさない（出撃のたびに記録を作り直し、
--   効果は記録を作った出撃の間だけ起こす）
--
-- 窓口
-- - DumpDankai で、今の段・覚えた撃破と制圧・今の段の残りの対象・済んだ段の記録・到達の段の拠点と各メンバーの距離・
--   出撃の通し番号・まだ出していない待つ部隊を JSON で返す
-- - SusumeDankai で、今の段を条件を満たしたことにして 1 つ進める（効果も起こす。確認用）。shippai を渡すと、失敗しうる段を
--   失敗として進める（#405）
-- - SetDankaiNokori で、今の段の制限時間（耐える段は済むまで）の残りの秒を替える（#405。時間切れを待たずに見る）

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Dankai = require(ReplicatedStorage.Shared.Dankai)
local Ground = require(ReplicatedStorage.Shared.Ground)
local Heiki = require(ReplicatedStorage.Shared.Heiki)
local Jonin = require(ReplicatedStorage.Shared.Jonin)
local Keshiki = require(ReplicatedStorage.Shared.Keshiki)
local Mokuhyo = require(ReplicatedStorage.Shared.Mokuhyo)
local SakuFuda = require(ReplicatedStorage.Shared.SakuFuda)
local Serifu = require(ReplicatedStorage.Shared.Serifu)
local ShiroEnjo = require(ReplicatedStorage.Shared.ShiroEnjo)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local Sounds = require(ReplicatedStorage.Shared.Sounds)
local Stages = require(ReplicatedStorage.Shared.Stages)
local StagePhase = require(ReplicatedStorage.Shared.StagePhase)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local SentoTomari = require(script.Parent.Parent.SentoTomari)
local ButaiService = require(script.Parent.ButaiService)
local GundanService = require(script.Parent.GundanService)
local HeitansenService = require(script.Parent.HeitansenService)
local HikeiService = require(script.Parent.HikeiService)
local HoshinService = require(script.Parent.HoshinService)
local JoninService = require(script.Parent.JoninService)
local KyotenService = require(script.Parent.KyotenService)
local MonService = require(script.Parent.MonService)
local SerifuService = require(script.Parent.SerifuService)
local ShikiService = require(script.Parent.ShikiService)
local ShohaiService = require(script.Parent.ShohaiService)
local StageService = require(script.Parent.StageService)
local TenkiService = require(script.Parent.TenkiService)

local DankaiService = {}

-- 段の欄 serifuSaki の、目標の文と指示を台詞の後に送るまでの秒
local SERIFU_SAKI_BYO = 0.2
-- 目標の文を台詞の後まで待たせている段（欄 serifuSaki）。この段が今の番の間、publish はどの道から呼ばれても書かない
-- （段が済んだ直後に、見回りの torikaesuMinaosu も publish を呼ぶ）
local bunTaiki: Dankai.Dan? = nil
local sundaEvent = Instance.new("BindableEvent")
-- 段が済んで、効果を起こし終えた（ステージ ID、段 ID、失敗で進んだか #405）
DankaiService.sunda = sundaEvent.Event

local IMA_ATTRIBUTE = Dankai.IMA_ATTRIBUTE
local MOKUHYO_ATTRIBUTE = Dankai.MOKUHYO_ATTRIBUTE
local TAISHO_ATTRIBUTE = Dankai.TAISHO_ATTRIBUTE

-- この出撃の記録。段階の目標の無いステージとロビーでは nil
local state: Dankai.State? = nil
-- 配置の部隊 ID → この出撃で起きた TaiIdo の数（#657。遅れて向かう隊が、後の段の新しい行き先を上書きしないため）
local taiIdoBan: { [string]: number } = {}
-- 済んだ段と送った目標の記録（窓口用。出撃ごとに空にする）
local kiroku: { { at: number, dekigoto: string, id: string } } = {}
-- 勝ちの理由を知らせたか（1回の出撃で1回だけ）
local shirase = false
-- 出撃の通し番号（出撃のたびに 1 増やす。窓口と、効果がどの出撃のものかの記録に使う）
local kai = 0
-- 出撃したときの人数（待つ部隊の兵数の倍率に使う）
local partySize = 1

-- 今の段の ID（#197。付いてくる人物を独立した軍団として動かす TsuijuService が、段ごとの目標を引く）。段階の目標の無い
-- ステージ・ロビー・全部の段が済んだ後は nil
function DankaiService.imaOf(): string?
	local ima = state
	local teigi = if ima then Dankai.get(ima.stageId) else nil
	local dan = if ima and teigi then teigi.dan[ima.ima] else nil
	return if dan then dan.id else nil
end

-- 今の段の間、区画の橋を塞ぐか（欄 hashiTome。#674）
function DankaiService.hashiTomeKa(): boolean
	local ima = state
	local teigi = if ima then Dankai.get(ima.stageId) else nil
	local dan = if ima and teigi then teigi.dan[ima.ima] else nil
	return dan ~= nil and dan.hashiTome == true
end

-- 段 danId（省くと今の段）の間の再出撃を絞る拠点（欄 saishutsugeki。#666）。欄が無いか、段が無ければ nil
function DankaiService.saishutsugekiOf(danId: string?): string?
	local ima = state
	local teigi = if ima then Dankai.get(ima.stageId) else nil
	if not ima or not teigi then
		return nil
	end
	if not danId then
		local dan = teigi.dan[ima.ima]
		return if dan then dan.saishutsugeki else nil
	end
	for _, dan in teigi.dan do
		if dan.id == danId then
			return dan.saishutsugeki
		end
	end
	return nil
end

-- 拠点 kyotenId を、この出撃で味方軍が 1 度でも制圧したか（取り返されても true のまま。段の条件の Seiatsu と同じ記録）。
-- 段階の目標の無いステージとロビーでは false
function DankaiService.seiatsuZumi(kyotenId: string): boolean
	local ima = state
	return ima ~= nil and ima.seiatsu[kyotenId] == true
end

local function nokosu(dekigoto: string, id: string)
	table.insert(kiroku, { at = os.clock(), dekigoto = dekigoto, id = id })
end

-- 失敗しうる段 danId の済み方（#405。Seiko・Shippai）。まだ済んでいない段・失敗しない段・段階の目標の無いステージは nil
function DankaiService.kekkaOf(danId: string): Dankai.SakuKekka?
	local ima = state
	return if ima then Dankai.kekkaOf(ima, danId) else nil
end

-- ほかのサービスが受ける効果の受け口（#405。効果の種類 → 受ける関数）。受けた関数は、記録に残す短い文字列を返す
-- （省くと種類だけ残す）
export type KokaUke = (koka: Dankai.Koka, stageId: string, danId: string) -> string?
local kokaUke: { [string]: KokaUke } = {}

-- 効果の種類 shurui（TobidoguKae・HeikiKae・TobidoguKarauchi）を受ける関数を渡す（#405。TobidoguService・HeikiService が
-- start で渡す）
function DankaiService.setKokaUke(shurui: string, uke: KokaUke)
	kokaUke[shurui] = uke
end

-- 今の段の番の攻城兵器が待っている、手前の拠点（#300。表の順。同じ拠点は 1 回）。HeikiService が渡す。無ければ空
local torikaesuProvider: (() -> { string })? = nil
-- 今、目標の文と対象を拠点を取りに行く指示に替えているか（Attribute に書いた対象の文字列。替えていなければ nil）
local torikaesuIma: string? = nil
-- 拠点を取りに行く指示から元の目標へ戻ったので、今の段の指示を送り直すのを待っているか（次の見直しで送る）
local modoshiMachi = false

-- 差し替えた目標の文の音の合図（#314）と、元の目標へ戻った後の送り直しの記録。
-- - mae: 前の見直しで差し替えていた目標（差し替えていなければ nil）
-- - machi: 送るのを待っている合図の文（Dankai.kaeMachiOf。次の見直しで 1 回送って nil に戻す）
-- - okutta: 元の目標へ戻った後に、差し替えていない間にもう送った段の指示の文（送り直しを重ねない。Dankai.modoshiOkuruOf）
-- - kaisu: この出撃で送った合図の数（窓口の DumpDankai の mokuhyoKae）
local kae: { mae: Dankai.Kae?, machi: string?, okutta: string?, kaisu: number } = {
	mae = nil,
	machi = nil,
	okutta = nil,
	kaisu = 0,
}

function DankaiService.setTorikaesuProvider(provider: () -> { string })
	torikaesuProvider = provider
end

-- 今、味方の将が伏兵に囲まれている（#339 の窮地）時の、目標の文と対象（将の ID）。KyuchiService が渡す。囲まれていなければ
-- 文は nil。拠点を取りに行く指示（#300）より先に見る（将の体力が減っていく間だけの、急ぐ指示）
local kyuchiProvider: (() -> (string?, { string }))? = nil
-- 今の差し替えが窮地の指示か（記録の名前を分ける。拠点を取りに行く指示なら false）
local kyuchiIma = false

function DankaiService.setKyuchiProvider(provider: () -> (string?, { string }))
	kyuchiProvider = provider
end

-- 済む時に窮地を起こす段（Dankai.luau の段の欄 kyuchiOkosu。#343）が済んだ時に、その段のまだ発動していない窮地を発動させる
-- 口（段の ID を受ける）。KyuchiService が渡す（判断は Kyuchi.danOwariOkosu）。渡されていない・失敗した時も段は済む
-- （段を止めない）
local kyuchiOkosuHandler: ((danId: string) -> ())? = nil

function DankaiService.setKyuchiOkosu(handler: (danId: string) -> ())
	kyuchiOkosuHandler = handler
end

local function kyuchiOkosu(danId: string)
	local handler = kyuchiOkosuHandler
	if not handler then
		return
	end
	local ok, problem = pcall(handler, danId)
	if not ok then
		warn(`[Dankai] 段 {danId} の済む時の窮地を起こせなかった: {problem}`)
	end
end

-- 今の段の番の間の、窮地の目標の文と対象（戦闘のフェーズの間だけ）
local function kyuchiOf(dan: Dankai.Dan?): (string?, { string })
	local provider = kyuchiProvider
	if not dan or not provider or StageService.getPhase() ~= "Battle" then
		return nil, {}
	end
	return provider()
end

-- 今の段の番の間に兵器が待っている拠点（戦闘のフェーズの間だけ）
local function torikaesuOf(dan: Dankai.Dan?): { string }
	local provider = torikaesuProvider
	if not dan or not provider or StageService.getPhase() ~= "Battle" then
		return {}
	end
	return provider()
end

-- 待たれている拠点 list を取りに行く指示の文（符号。Heiki.torikaeseFugoOf。#420）。名前の無い拠点があれば nil（元の文のまま）。
-- 2 つ目の値は、文が「取り返せ！」か（その全部がこの出撃で 1 度は味方軍のものだった。false なら「落とせ！」。#314）
local function torikaesuBunOf(current: Dankai.State, list: { string }): (string?, boolean)
	local names: { string } = {}
	local ubawareta = true
	for _, id in list do
		local name = KyotenService.fugoOf(id)
		if not name then
			return nil, false
		end
		table.insert(names, name)
		ubawareta = ubawareta and current.seiatsu[id] == true
	end
	return Heiki.torikaeseFugoOf(names, ubawareta), ubawareta
end

-- 予約した「取り返せ！」の合図を送る（下で定める。publish が予約したら次の順番で呼ぶ）
local kaeOkuru: () -> ()

-- 制限時間の Attribute を最後に書いた時の、段の ID と番の時刻（os.clock）。同じ間は書き直さない（#473。差し替えている間は
-- 段の ID を nil として覚える）
local seigenMae: { dan: string?, banAt: number?, kae: boolean? } = {}

-- 今の段が制限時間のある段（段の欄 seigenByo）なら、制限時間と番の来た時刻を Attribute に書く（#473。目標の行が残りの
-- 秒を出す）。番の時刻は os.clock で覚えているので、クライアントと同じ時計（workspace:GetServerTimeNow）へ直して書く。
-- 制限時間の無い段・番の時刻をまだ覚えていない間（窓口の SusumeDankai の後は次の評価まで）・段の無いステージは 0。
-- 欄 nokoriByo のある耐える段（#667）は、済むまでの秒を同じように書く（Dankai.gyoByoOf）。
-- 段か番の時刻（SetDankaiNokori で替わる）が替わった時だけ書く（評価のたびに書くと、時計の差で値が揺れて毎回送られる）。
-- kaeteiru は目標の文を差し替えている間か（省くと最後に publish が渡した値）。その間は 0 を書いて、差し替えた文の右に
-- 段の秒を出さない（段の秒は数え続ける）
local function seigenKaku(kaeteiru: boolean?)
	if kaeteiru ~= nil then
		seigenMae.kae = kaeteiru
	end
	kaeteiru = seigenMae.kae == true
	local current = state
	local dan = if current then Dankai.imaOf(current) else nil
	local seigenByo = Dankai.gyoByoOf(dan)
	local banAt = if current and seigenByo then current.banAt else nil
	local id = if dan and banAt and not kaeteiru then dan.id else nil
	if seigenMae.dan == id and seigenMae.banAt == banAt then
		return
	end
	seigenMae.dan = id
	seigenMae.banAt = banAt
	workspace:SetAttribute(
		Dankai.SEIGEN_TAERU_ATTRIBUTE,
		id ~= nil and dan ~= nil and dan.joken.shurui == "Taeru" and seigenByo ~= nil
	)
	workspace:SetAttribute(Dankai.SEIGEN_BYO_ATTRIBUTE, if id and seigenByo then seigenByo else 0)
	workspace:SetAttribute(
		Dankai.SEIGEN_HAJIME_ATTRIBUTE,
		if id and banAt then workspace:GetServerTimeNow() - (os.clock() - banAt) else 0
	)
end

-- まだ着いていない隊の数を Attribute に書く（#657。目標の行の右の「あと 2 隊」）。目標の文を差し替えている間（窮地の「救え」・
-- 「取り返せ」）と、隊の到着の段でない間は 0
local function nokoriTaiKaku()
	local current = state
	local kazu = if current and not seigenMae.kae then Dankai.nokoriTaiOf(current) else 0
	if workspace:GetAttribute(Dankai.NOKORI_TAI_ATTRIBUTE) ~= kazu then
		workspace:SetAttribute(Dankai.NOKORI_TAI_ATTRIBUTE, kazu)
	end
end

-- 済んだ策の札の段を Attribute に書く（#472。段の欄 sakuFuda。画面が前の値と比べて、増えた段の札を知らせの並びに出す）
local function sakuFudaKaku()
	workspace:SetAttribute(SakuFuda.ATTRIBUTE, if state then SakuFuda.textOf(state) else "")
end

-- 今の番が到達の段なら、たどり着く所（拠点の中心から欄 zure だけずらす。#668）。ほかの段か、拠点が無ければ nil
local function totatsuTen(current: Dankai.State): { x: number, z: number }?
	local dan = Dankai.imaOf(current)
	local kyoten = Dankai.totatsuOf(current)
	local center = if kyoten then KyotenService.centerOf(kyoten) else nil
	return if dan and center then Dankai.totatsuTenOf(dan.joken, center) else nil
end

-- 今の段の ID・目標の文・対象を Attribute に書く。兵器が拠点を待っている間は、文と対象を拠点を取りに行く指示に替える（#300）。
-- 味方の将が伏兵に囲まれている間は、文と対象を将を救う指示に替える（#339。拠点を取りに行く指示より先）。
-- 替えていた指示から元の目標へ戻った時は、今の段の指示の送り直しを予約する（modoshiMachi。送るのは torikaesuMinaosu）。
-- 「取り返せ！」へ替わった時は、目標の音の合図を予約し（kae.machi。#314）、次の順番ですぐ送る（kaeOkuru。段を調べる
-- 間隔を待たない。#314 の PM判断 2026-12-06 13:45「音は目標の文が替わった時に鳴らす」。同じ処理の中で続けて送る段の指示の
-- 後に届く）
local function publish()
	local current = state
	local dan = if current then Dankai.imaOf(current) else nil
	if dan and dan == bunTaiki then
		return
	end
	local kyuchiBun, kyuchiTaisho = kyuchiOf(dan)
	local torikaesu = if kyuchiBun then kyuchiTaisho else torikaesuOf(dan)
	local bun = kyuchiBun
	local shurui: Dankai.KaeShurui = "Kyuchi"
	if not bun and current and #torikaesu > 0 then
		local ubawareta
		bun, ubawareta = torikaesuBunOf(current, torikaesu)
		shurui = if ubawareta then "Torikaese" else "Otose"
	end
	-- 制限時間の Attribute は、差し替えの有無で書き分けてから進む（下の差し替えの枝は途中で戻るので、その前に書く。#473）
	seigenKaku(bun ~= nil)
	nokoriTaiKaku()
	local mae = torikaesuIma
	workspace:SetAttribute(IMA_ATTRIBUTE, if dan then dan.id else "")
	-- 済んだ策の済み方（#405。失敗しうる段の成功・失敗）
	workspace:SetAttribute(Dankai.SAKU_ATTRIBUTE, if current then Dankai.sakuTextOf(current) else "")
	sakuFudaKaku()
	if bun then
		local taisho = Dankai.taishoText(torikaesu)
		workspace:SetAttribute(MOKUHYO_ATTRIBUTE, bun)
		-- 差し替えた目標の文には、段の見返りの 1 行を添えない（#474）
		workspace:SetAttribute(Dankai.MIKAERI_ATTRIBUTE, "")
		workspace:SetAttribute(Dankai.TAISHO_ICHI_ATTRIBUTE, nil)
		workspace:SetAttribute(TAISHO_ATTRIBUTE, taisho)
		if mae ~= taisho or kyuchiIma ~= (kyuchiBun ~= nil) then
			torikaesuIma = taisho
			kyuchiIma = kyuchiBun ~= nil
			nokosu(if kyuchiIma then "Kyuchi" else "Torikaesu", taisho)
		end
		local ima: Dankai.Kae = { bun = bun, shurui = shurui, taisho = torikaesu }
		kae.machi = Dankai.kaeMachiOf(kae.machi, kae.mae, ima)
		kae.mae = Dankai.kaeMaeOf(kae.mae, ima, true)
		modoshiMachi = false
		if kae.machi then
			task.defer(kaeOkuru)
		end
		return
	end
	-- 元の目標へ戻った。待っている合図は送らず、遅れて順番の来る合図も鳴らさない（合図の Attribute を空にする。#314）。
	-- 戦闘のフェーズの外（途中のイベントシーンなど）で差し替えを止めている間は、前の目標を覚えたままにする（戻った時に
	-- 同じ文なら鳴らし直さない。Dankai.kaeMaeOf）。出撃が終わっていれば忘れる
	kae.machi = Dankai.kaeMachiOf(kae.machi, kae.mae, nil)
	kae.mae = Dankai.kaeMaeOf(kae.mae, nil, current == nil or StageService.getPhase() == "Battle")
	workspace:SetAttribute(Dankai.KAE_ATTRIBUTE, "")
	-- 段の目標の文は符号で書き（Serifu.fugoOf。Mokuhyo.textOf と同じ値。#392）、読む画面が今の言語の文に解く
	workspace:SetAttribute(MOKUHYO_ATTRIBUTE, if dan then Serifu.fugoOf(dan.mokuhyo) or "" else "")
	-- 段の見返りの 1 行（#474。欄の無い段・段の無いステージは空）
	workspace:SetAttribute(Dankai.MIKAERI_ATTRIBUTE, Dankai.mikaeriFugoOf(dan))
	-- 到達の段の欄 zure（#668）の所。拠点の中心のままなら書かない
	local ten = if dan and dan.joken.zure and current then totatsuTen(current) else nil
	workspace:SetAttribute(Dankai.TAISHO_ICHI_ATTRIBUTE, if ten then Vector2.new(ten.x, ten.z) else nil)
	workspace:SetAttribute(TAISHO_ATTRIBUTE, if current then Dankai.taishoText(Dankai.taishoListOf(current)) else "")
	if mae then
		torikaesuIma = nil
		nokosu(if kyuchiIma then "KyuchiOwari" else "TorikaesuOwari", mae)
		kyuchiIma = false
		modoshiMachi = dan ~= nil
		kae.okutta = nil
	end
end

-- 出撃メンバー player の、今立っている位置（倒れているかキャラクターが無ければ nil）
local function ichiOf(player: Player): Vector3?
	local character = player.Character
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if not humanoid or humanoid.Health <= 0 or not root or not root:IsA("BasePart") then
		return nil
	end
	return root.Position
end

-- 今の番が到達の段で、出撃メンバーの誰かがたどり着く所（totatsuTen）から半径の中にいるか
local function totatsu(current: Dankai.State): boolean
	local center = totatsuTen(current)
	if not center then
		return false
	end
	for _, member in StageService.getMembers() do
		local ichi = ichiOf(member)
		if ichi and Dankai.totatsuNai(ichi.X, ichi.Z, center.x, center.z) then
			return true
		end
	end
	return false
end

-- 将 id が今、戦場で倒れているか（耐える段の番が来た時に、守る将がもう倒れていれば失敗にする。#405 の PM判断 2026-12-08
-- 09:10。Dankai.susumu の taoreteiru）。まだ戦場に着いていない将（待つ部隊の将）と、いない将は false
local function taoreteiru(id: string): boolean
	local jonin = JoninService.get(id)
	return jonin ~= nil and Jonin.isDefeated(jonin)
end

-- 将 id が今、戦場に立っているか（Dankai.susumu の tatteiru。耐える段の欄 nokoriList）。まだ着いていない将と、いない将は false
local function tatteiru(id: string): boolean
	local jonin = JoninService.get(id)
	return jonin ~= nil and not Jonin.isDefeated(jonin) and not JoninService.isTochakuMachi(id)
end

-- 隊の到着の段（TaiTochaku。#657）で見る、軍団の今の様子。将が今率いている部隊（再編で ID が変わっていてもよい）か、立っている
-- 将が、拠点 kyotenId の範囲の中にいれば着いている。本陣から将へ走る増援の部隊は見ない（出た所が着く拠点のことがある）。
-- 囲まれている将の隊（窮地で足を止めた隊）も見ない（将が戦場に残っているのに、合流した増援の位置で着いたことにしない）
local function taiImaOf(kyotenId: string): (gundanId: string) -> Dankai.TaiIma
	return function(gundanId: string): Dankai.TaiIma
		local joninId, butaiId = GundanService.taiOf(gundanId)
		local butai = if butaiId then ButaiService.get(butaiId) else nil
		local jonin = if joninId then JoninService.get(joninId) else nil
		local taoreta = jonin ~= nil and Jonin.isDefeated(jonin)
		local naka = butai ~= nil
			and not HoshinService.saisakiKa(butai.id)
			and KyotenService.contains(kyotenId, butai.position)
		if not naka and jonin and not taoreta then
			naka = KyotenService.contains(kyotenId, jonin.position)
		end
		return { naka = naka, taoreta = taoreta }
	end
end

-- 効果 f を okure 秒の後に起こす（省くか 0 ならその場で）。待つ間に出撃か戦闘が終われば起こさない
local function okurete(okure: number?, f: () -> ())
	if (okure or 0) <= 0 then
		f()
		return
	end
	local current = state
	task.delay(okure :: number, function()
		if current and state == current and StageService.getPhase() == "Battle" then
			f()
		end
	end)
end

-- ステージ stageId の段 danId の効果 1 件を起こす
local function okosuKoka(koka: Dankai.Koka, stageId: string, danId: string)
	if koka.shurui == "ShikiAgeru" then
		-- 軍全体の士気を上げる（#202。量はステージと段ごとに Config.luau の Dankai 節の ShikiAge）
		-- 欄 ryo（量の名前。#405）があれば Dankai 節の Ryo の値、無ければ今までどおり ShikiAge のその段の値
		local ryo = if koka.ryo then Dankai.ryoOf(stageId, koka.ryo) else Dankai.shikiAgeOf(stageId, danId)
		local kekka = ShikiService.ageru(koka.gun :: any, ryo or 0, "Dankai")
		nokosu(
			if kekka then "ShikiAgeru" else "ShikiAgeruShippai",
			`{tostring(koka.gun)}:{if kekka then kekka.ato else 0}`
		)
	elseif koka.shurui == "ShikiSageru" then
		-- 軍全体の士気を下げる（#405。下がる側の軍の倍率は ShikiService の中で掛かる。知らせは出ない）
		local ryo = if koka.ryo then Dankai.ryoOf(stageId, koka.ryo) else nil
		local mae, ato = ShikiService.sageru(koka.gun :: any, ryo or 0, "Dankai")
		nokosu(
			if ato then "ShikiSageru" else "ShikiSageruShippai",
			`{tostring(koka.gun)}:{tostring(mae)}>{tostring(ato)}`
		)
	elseif koka.shurui == "HeisuSongai" then
		-- 部隊の兵数を、今の兵数 × 割合だけ減らす（#405。伊賀4 の最初の一斉射撃）。戦場にいない部隊は飛ばす
		local wariai = math.clamp(if koka.ryo then Dankai.ryoOf(stageId, koka.ryo) or 0 else 0, 0, 1)
		local oto = koka.oto
		for _, butaiId in koka.butai or {} do
			local butai = ButaiService.get(butaiId)
			local songai = if butai then math.floor(butai.heisu * wariai) else 0
			if not butai or songai <= 0 then
				nokosu("HeisuSongaiNashi", butaiId)
				continue
			end
			ButaiService.changeHeisu(butaiId, -songai, true)
			if oto and Sounds.aruKa(oto) then
				local x, z = butai.position.x, butai.position.z
				local y = if Ground.hasGroundAt(x, z) then Ground.heightAt(x, z) or 0 else 0
				SoundPlayer.playAt(oto, Vector3.new(x, y + 3, z))
			end
			nokosu("HeisuSongai", `{butaiId}:{songai}`)
		end
	elseif koka.shurui == "Serifu" then
		-- 台詞の並びを出撃メンバーへ送る（#405）。出撃し直した・ロビーへ戻った後の行は送らない。見返りの一言（欄 mikaeriDan。
		-- #477）は、送る時にその段がもう済んでいれば送らない（結果は策の成否の札が伝える）
		local current = state
		local mikaeriDan = koka.mikaeriDan
		local function sudeni(): boolean
			return current ~= nil and mikaeriDan ~= nil and Dankai.sudeniOf(current, mikaeriDan)
		end
		if sudeni() then
			nokosu("SerifuTobashi", `{danId}:{tostring(mikaeriDan)}`)
			return
		end
		SerifuService.okuruNarabi(koka.narabi or {}, {
			tsuzukuKa = function(): boolean
				return state == current and not sudeni()
			end,
		})
		nokosu("Serifu", `{danId}:{#(koka.narabi or {})}`)
	elseif koka.shurui == "Tenki" then
		-- 天気を切り替える（#405。伊賀4 の雨乞い。同じ天気なら何も起きない）
		local kawatta = TenkiService.set(koka.tenki :: any)
		nokosu(if kawatta then "Tenki" else "TenkiKawarazu", tostring(koka.tenki))
	elseif kokaUke[koka.shurui] then
		-- ほかのサービスが受ける効果（#405。TobidoguKae・HeikiKae・TobidoguKarauchi）
		local bun = kokaUke[koka.shurui](koka, stageId, danId)
		nokosu(koka.shurui, bun or danId)
	elseif
		koka.shurui == "TobidoguKae"
		or koka.shurui == "HeikiKae"
		or koka.shurui == "TobidoguKarauchi"
		or koka.shurui == "ShuryoIdo"
		or koka.shurui == "JoninKaifuku"
		or koka.shurui == "HashiOchi"
		or koka.shurui == "JoninHanareru"
		or koka.shurui == "FuneTsuku"
		or koka.shurui == "FuneNoru"
	then
		nokosu("KokaUkeNashi", `{danId}:{koka.shurui}`)
		warn(`[Dankai] 段 {danId} の効果 {koka.shurui} の受け口が無い`)
	elseif koka.shurui == "SetsudanMenjo" then
		-- 軍に兵站切断と孤立の弱体を掛けない・また掛ける（#202。HeitanSetsudan.luau の「弱体の免除」）
		HeitansenService.setMenjo(koka.gun :: any, koka.on == true)
		nokosu("SetsudanMenjo", `{tostring(koka.gun)}:{tostring(koka.on == true)}`)
	elseif koka.shurui == "MonAkeru" or koka.shurui == "MonShimeru" then
		local mon = koka.mon :: string
		local ok = if koka.shurui == "MonAkeru" then MonService.akeru(mon) else MonService.shimeru(mon)
		nokosu(if ok then koka.shurui else `{koka.shurui}Shippai`, mon)
	elseif koka.shurui == "Shutsugen" then
		okurete(koka.okure, function()
			for _, butaiId in koka.butai or {} do
				local butai = ButaiService.dasuMachi(butaiId)
				if not butai then
					nokosu("ShutsugenShippai", butaiId)
					warn(`[Dankai] 待つ部隊 {butaiId} を出せなかった`)
					continue
				end
				GundanService.dasuMachi(butaiId, partySize)
				if butai.jonin then
					JoninService.tochaku(butai.jonin)
				end
				nokosu("Shutsugen", butaiId)
			end
		end)
	elseif koka.shurui == "Seiatsu" then
		-- 拠点を決まった軍に取らせる（#525。伊賀4 の最後の祈りの始めの祭壇。範囲の中の相手の部隊は敗走して消える）。
		-- もうその軍の拠点なら何もしない。遅れ（okure。#691）のある効果は、その秒の後もこの出撃の戦闘中なら取らせる（取る時の
		-- 持ち主で見る）
		local kyotenId, gun = koka.kyoten, koka.gun
		if kyotenId and gun then
			okurete(koka.okure, function()
				local ok = KyotenService.seiatsuBy(kyotenId, gun, koka.joninNokosu)
				nokosu(if ok then "KokaSeiatsu" else "KokaSeiatsuSumi", kyotenId)
			end)
		end
	elseif koka.shurui == "TaiIdo" then
		-- 隊を拠点へ向かわせる（#657）。遅れ（okure）のある隊は、その秒の後もこの出撃の戦闘中で、その間に別の行き先を
		-- 渡されていなければ向かわせる
		local kyotenId = koka.kyoten :: string
		local butaiList = koka.butai or {}
		local ban: { [string]: number } = {}
		for _, butaiId in butaiList do
			taiIdoBan[butaiId] = (taiIdoBan[butaiId] or 0) + 1
			ban[butaiId] = taiIdoBan[butaiId]
		end
		local function mukawaseru()
			for _, butaiId in butaiList do
				if taiIdoBan[butaiId] ~= ban[butaiId] then
					nokosu("TaiIdoFurui", `{butaiId}:{kyotenId}`)
					continue
				end
				local ok = HoshinService.mukawaseru(butaiId, kyotenId, koka.sensen, koka.hashiru, koka.torikiru)
				nokosu(if ok then "TaiIdo" else "TaiIdoShippai", `{butaiId}:{kyotenId}`)
				if not ok then
					warn(`[Dankai] 部隊 {butaiId} を {kyotenId} へ向かわせられなかった`)
				end
			end
		end
		okurete(koka.okure, mukawaseru)
	elseif koka.shurui == "Hojuu" then
		-- 上忍が率いる部隊を満員に戻す（#507。伊賀4 の最後の祈りの始めの祭壇の守り）。部隊 ID は軍団 ID（配置の部隊 ID）で、
		-- 再編で ID が変わった部隊・全滅した部隊・将が倒れた隊も帳簿から引いて戻す（GundanService.manin）
		for _, gundanId in koka.butai or {} do
			local bun, riyu = GundanService.manin(gundanId)
			nokosu(if bun then "Hojuu" else "HojuuShippai", `{gundanId}:{bun or riyu or "-"}`)
			if not bun then
				warn(`[Dankai] 部隊 {gundanId} を満員に戻せなかった（{tostring(riyu)}）`)
			end
		end
	elseif koka.shurui == "Ugokidasu" then
		-- 開始時から持ち場で待っていた部隊（配置の mochiba。#367）を動き出させる（次の判断から配置の方針で動く。部隊を失った
		-- 上忍も。もう倒れて退場していても、配置にあれば印だけ替える）
		for _, butaiId in koka.butai or {} do
			local ok = HoshinService.ugokidasu(butaiId)
			nokosu(if ok then "Ugokidasu" else "UgokidasuShippai", butaiId)
			if not ok then
				warn(`[Dankai] 持ち場で待つ部隊 {butaiId} を動き出させられなかった`)
			end
		end
	elseif koka.shurui == "HikeiTsukau" then
		-- 上忍が持ち込んだ秘計を今の場所で使う（#248。秘計の入口を通すので、1 戦 1 回と断られた枚が残る決まりはそのまま）。
		-- 使う場所（ichi。拠点の中心からのずれ。#320）のある効果は、その場所で使う。拠点の目印が無ければ上忍の今の場所
		local hikeiId = koka.hikei :: string
		local ichi: { x: number, z: number }? = nil
		if koka.ichi then
			local center = ButaiService.kyotenPosition(koka.ichi.kyoten)
			if center then
				ichi = { x = center.x + koka.ichi.zure.x, z = center.z + koka.ichi.zure.z }
			else
				warn(
					`[Dankai] 秘計を使う場所の拠点 {koka.ichi.kyoten} の目印が無いので、上忍の今の場所で使う`
				)
			end
		end
		for _, id in koka.jonin or {} do
			local mochikomi = HikeiService.getJoninMochikomi(id)
			local slot = table.find(mochikomi, hikeiId)
			local ok, _, failure = false, nil, "NoSlot"
			if slot then
				ok, _, failure = HikeiService.useByJonin(id, slot, ichi)
			end
			nokosu(
				if ok then "HikeiTsukau" else "HikeiTsukauShippai",
				`{id}:{hikeiId}{if ok then "" else `:{tostring(failure)}`}`
			)
		end
	elseif koka.shurui == "GekihaShirase" then
		-- 倒された人だけ（幻として消える人は、この後に並ぶ JoninKieru が消すので、ここではまだ倒れていない）。撃破の知らせ
		-- （JoninService.defeated）の処理の中から呼ばれるので、次の順番へ送る（軍団の帳簿が撃破と帰属を覚えた後に知らせる）
		for _, id in koka.jonin or {} do
			task.defer(function()
				if state and GundanService.gekihaShirase(id) then
					nokosu("GekihaShirase", id)
				end
			end)
		end
	elseif koka.shurui == "JoninKieru" then
		for _, id in koka.jonin or {} do
			-- 撃破の知らせ（JoninService.defeated）の処理の中から呼ばれるので、次の順番へ送る（同じ知らせの中で、消した上忍の
			-- defeated から段の判断へ入り直さない）。倒された 1 人は倒れているので何もしない
			task.defer(function()
				if state and JoninService.kesu(id, koka.kemuri) then
					nokosu("JoninKieru", id)
				end
			end)
		end
	end
end

-- 段 danId が済んだときの効果を、表の順に起こす。1 件が失敗しても、残りの効果と段の進み（目標の指示・勝ち）は止めない
local function okosu(current: Dankai.State, danId: string)
	local dan = Dankai.danOf(current.stageId, danId)
	for _, koka in if dan then dan.koka or {} else {} do
		-- 条件つきの効果（欄 moshi。#405）は、指した段の済み方が合う時だけ起こす
		if not Dankai.kokaOkoruKa(current, koka) then
			nokosu("KokaTobashi", `{danId}:{koka.shurui}`)
			continue
		end
		local ok, problem = pcall(okosuKoka, koka, current.stageId, danId)
		if not ok then
			nokosu("KokaShippai", `{danId}:{koka.shurui}`)
			warn(`[Dankai] 段 {danId} の効果 {koka.shurui} が失敗した: {problem}`)
		end
	end
	sundaEvent:Fire(current.stageId, danId, Dankai.shippaiKa(current, danId))
end

-- 段 dan の目標の指示を出撃メンバーへ送る（台詞と同じ Remote。話者は味方軍の首領の ID を借りる）。送れたら true。
-- id を渡すと、段の指示の代わりにその目標の ID を送る（差し替えた目標の文の音の合図 Dankai.KAE_MOKUHYO。#314）
local function okuruMokuhyo(current: Dankai.State, dan: Dankai.Dan, id: string?): boolean
	local stage = Stages.get(current.stageId)
	local washa = if stage and stage.shuryo.mikatagun then stage.shuryo.mikatagun else Dankai.taishoOf(dan)
	return SerifuService.play(washa, Mokuhyo.HYOJO :: any, id or dan.mokuhyo, StageService.getMembers())
end

-- 段 dan の指示を、差し替えていない間に送った。元の目標へ戻った後の送り直し（MokuhyoModoshi）を重ねないよう、文を覚える
-- （#314。差し替えている間に送った指示は、クライアントが今の文でないので捨てる。覚えない）
local function okuttaOboeru(dan: Dankai.Dan)
	if not torikaesuIma then
		kae.okutta = Serifu.fugoOf(dan.mokuhyo)
	end
end

-- 予約した「取り返せ！」の合図（kae.machi。#314）を 1 回送る。合図の文を Attribute に書いてから、段の指示と同じ道で
-- Dankai.KAE_MOKUHYO を送る（クライアントは届いた時に、合図の文が今の目標の文と同じなら目標の音を鳴らす。
-- MokuhyoKanri.todoita。記録は MokuhyoKae）。予約が無い・もう送った時は何もしない
kaeOkuru = function()
	local current = state
	local kaeBun = kae.machi
	if not current or not kaeBun then
		return
	end
	kae.machi = nil
	local kaeDan = Dankai.imaOf(current)
	if kaeDan and StageService.getPhase() == "Battle" then
		workspace:SetAttribute(Dankai.KAE_ATTRIBUTE, kaeBun)
		if okuruMokuhyo(current, kaeDan, Dankai.KAE_MOKUHYO) then
			kae.kaisu += 1
			nokosu("MokuhyoKae", torikaesuIma or "")
		else
			nokosu("MokuhyoShippai", Dankai.KAE_MOKUHYO)
		end
	end
end

-- 目標の Attribute を書き直し、拠点を取りに行く指示から元の目標へ戻った時は、今の段の指示をもう 1 回送る（#300。
-- クライアントは残している枠と同じ文として、枠を見せ直す。音は届いた時に鳴る。Dankai.todokiOf の Oto）。戻った後に同じ指示を
-- もう送っていれば、送り直さない（#314。差し替えている間に段が進んだ時に、同じ指示が 2 回届いていた。記録は
-- MokuhyoModoshiKasane）。
-- 「取り返せ！」へ替わった時は、目標の音の合図を 1 回送る（#314。合図の文を Attribute に書いてから、段の指示と同じ道で
-- Dankai.KAE_MOKUHYO を送る。クライアントは残している枠と同じ文として、枠を見せ直す。音は届いた時に鳴る。記録は MokuhyoKae）
local function torikaesuMinaosu()
	-- 段階の目標の無いステージとロビーでは書き直さない（伊賀1 の今の目標の文は MokuhyoService が同じ Attribute に書く。#227）
	local current = state
	if not current then
		return
	end
	publish()
	kaeOkuru()
	if not modoshiMachi then
		return
	end
	modoshiMachi = false
	if not current or StageService.getPhase() ~= "Battle" then
		return
	end
	local dan = Dankai.imaOf(current)
	if dan and current.dashita[dan.id] == true then
		if not Dankai.modoshiOkuruOf(kae.okutta, Serifu.fugoOf(dan.mokuhyo) or "") then
			nokosu("MokuhyoModoshiKasane", dan.id)
		else
			nokosu(if okuruMokuhyo(current, dan) then "MokuhyoModoshi" else "MokuhyoShippai", dan.id)
		end
	end
end

-- 将が生きている間に士気を上げる行（#406）ごとの、次に上げる時刻（os.clock）。将がいない・倒れた間は nil。出撃ごとに作り直す
local shikiJoninTsugi: { [number]: number } = {}

-- 将が生きている間に士気を上げる（#406。段の表の欄 shikiJonin）。戦闘のフェーズの間だけ
local function shikiJoninSusumeru()
	local current = state
	if not current or StageService.getPhase() ~= "Battle" then
		return
	end
	-- 見せ場で戦場を止めている間（#680）は進めない
	if SentoTomari.chuKa() then
		return
	end
	local now = os.clock()
	for index, gyo in Dankai.shikiJoninOf(current.stageId) do
		local jonin = JoninService.get(gyo.jonin)
		local iru = jonin ~= nil and not Jonin.isDefeated(jonin) and not JoninService.isTochakuMachi(gyo.jonin)
		local kankaku = Dankai.ryoOf(current.stageId, gyo.kankaku)
		local tsugi = shikiJoninTsugi[index]
		if not iru or not kankaku or kankaku <= 0 then
			shikiJoninTsugi[index] = nil
		elseif tsugi == nil then
			shikiJoninTsugi[index] = now + kankaku
		elseif now >= tsugi then
			shikiJoninTsugi[index] = now + kankaku
			local gun = gyo.gun :: any
			-- 行の型（#410。弁天の祝詞）を将に出させる（個体が出ていない・型やのけぞりの最中なら出さない。士気は上げる）
			local kata = gyo.kata
			if kata then
				local dashita = require(script.Parent.JoninKotaiService).kataWoDasaseru(gyo.jonin, kata)
				nokosu(if dashita then "ShikiJoninKata" else "ShikiJoninKataNashi", `{gyo.jonin}:{kata}`)
			end
			local ryo = Dankai.shikiJoninRyoOf(current.stageId, gyo, ShikiService.ofGun(gun))
			if ryo > 0 then
				-- 士気を上げた将の位置を知らせに載せる（受けた画面が遠ければ帯に出さない。#561）
				local ichi = if jonin then { x = jonin.position.x, z = jonin.position.z } else nil
				local kekka = ShikiService.ageru(gun, ryo, "ShikiJonin", ichi)
				nokosu("ShikiJonin", `{gyo.jonin}:{gyo.gun}:{if kekka then kekka.ato else 0}`)
			else
				nokosu("ShikiJoninJogen", `{gyo.jonin}:{gyo.gun}`)
			end
		end
	end
end

-- 今、持ち場に留めている将（#447。耐える段の条件の欄 tomeru）のキャラクター ID。留めていなければ nil
local tometeiru: string? = nil
-- 最後に持ち場に留めた将のキャラクター ID（#447。番が過ぎた・将が倒れた後も、窓口の DumpDankai の tomeruKiroku で記録を読む）
local tomeruSaigo: string? = nil

-- 番の間だけ守る将を留める（#447）。今の番から留める将を引き（Dankai.tomeruOf。戦闘のフェーズの間だけ）、持ち場と半径を
-- JoninService へ渡す。留める将が替わった・いなくなった時は、前の将を放す。まだ着いていない・倒れている将は留められないので、
-- 次の評価でまた試す
local function tomeruMinaosu()
	local current = state
	local tomeru = if current and StageService.getPhase() == "Battle" then Dankai.tomeruOf(current) else nil
	local center = if tomeru then KyotenService.centerOf(tomeru.kyoten) else nil
	local mae = tometeiru
	if mae and (not tomeru or not center or tomeru.jonin ~= mae) then
		tometeiru = nil
		if JoninService.setTomeru(mae, nil) then
			nokosu("TomeruOwari", mae)
		end
	end
	if tomeru and center then
		tometeiru = tomeru.jonin
		tomeruSaigo = tomeru.jonin
		if JoninService.setTomeru(tomeru.jonin, { x = center.x, z = center.z }, tomeru.hankei) then
			nokosu("Tomeru", `{tomeru.jonin}:{tomeru.kyoten}:{tomeru.hankei}`)
		end
	end
end

-- 今、耐久を減らさないようにしている拠点（段の欄 mamoruKyoten。#667）
local mamotteiru: { [string]: boolean } = {}

-- 番の間だけ拠点の耐久を守る（#667）。今の番の欄の拠点のうち、味方軍の物を守り、外れた拠点（番が過ぎた・敵に取られた・戦闘の
-- フェーズでない）を放す。拠点ができ直すと守りが外れるので、守っている間も毎回付け直す
local function mamoruMinaosu()
	local current = state
	local dan = if current and StageService.getPhase() == "Battle" then Dankai.imaOf(current) else nil
	local mamoru: { [string]: boolean } = {}
	for _, id in if dan then dan.mamoruKyoten or {} else {} do
		local kyoten = KyotenService.get(id)
		if kyoten and kyoten.gun == "Mikatagun" then
			mamoru[id] = true
			KyotenService.setMamori(id, true)
			if not mamotteiru[id] then
				nokosu("Mamoru", id)
			end
		end
	end
	for id in mamotteiru do
		if not mamoru[id] then
			KyotenService.setMamori(id, false)
			nokosu("MamoruOwari", id)
		end
	end
	mamotteiru = mamoru
end

-- 済んだ段を進め、番の来た段の目標の指示を送り、全部済んだら勝ちの理由を知らせる。戦闘のフェーズの間だけ。
-- kyosei が true なら、今の段を条件を満たしたことにして 1 つ進める（窓口の SusumeDankai。shippai が true なら、失敗しうる段を
-- 失敗として進める。#405）
local function hyoka(kyosei: boolean?, shippai: boolean?)
	local current = state
	if not current or StageService.getPhase() ~= "Battle" then
		return
	end
	-- 見せ場で戦場を止めている間（#680）は、段を進めない（窓口の SusumeDankai は進める）。間の撃破と制圧は覚えてあるので、戻った後の
	-- 評価で進む。番の秒は、戻る時に止めていた分だけずらす（start の onOwari）
	if not kyosei and SentoTomari.chuKa() then
		return
	end
	-- 隊の到着の段（#657）は、今の番の隊が着いたかを先に見て覚える
	local tochakuSaki = Dankai.tochakuSakiOf(current)
	if tochakuSaki and not kyosei then
		for _, id in Dankai.tochakuMiru(current, taiImaOf(tochakuSaki), os.clock()) do
			nokosu("TaiTochaku", id)
		end
	end
	-- 時刻を渡して、制限時間のある段（段の欄 seigenByo。#399）の秒を数える。時間切れで進んだ段も済んだ段として効果を起こす
	local kekka = if kyosei
		then Dankai.tobasu(current, shippai)
		else Dankai.susumu(current, totatsu(current), os.clock(), taoreteiru, tatteiru)
	for _, id in kekka.sunda do
		if table.find(kekka.shippai, id) then
			-- 制限時間のある段は時間切れ、耐える段は将が倒れた（#405）
			local danShippai = Dankai.danOf(current.stageId, id)
			local jikanGire = danShippai ~= nil and danShippai.seigenByo ~= nil
			nokosu(if jikanGire then "JikanGire" else "Shippai", id)
			print(
				`[Dankai] {current.stageId} の段 {id} が{if jikanGire then "時間切れ" else "失敗"}で進んだ（出撃 {kai}）`
			)
		end
		nokosu("Sunda", id)
		print(`[Dankai] {current.stageId} の段 {id} が済んだ（出撃 {kai}）`)
		-- 済む時に窮地を起こす段（#343）は、まだ発動していない窮地を、段の効果より先に発動させる（窓口で飛ばした時は起こさない）
		if table.find(kekka.kyuchiOkosu, id) then
			nokosu("KyuchiOkosu", id)
			kyuchiOkosu(id)
		end
		-- 策の成否の札は、段の効果の成否の台詞より先に届ける（#472。起こした窮地の不覚の台詞は「先に出す」台詞なので、その後）
		sakuFudaKaku()
		okosu(current, id)
	end
	local tsugi = kekka.tsugi
	-- 今の段の Attribute を先に書く（クライアントは残して出す文を Attribute で決め、届いた指示が同じ文なら、届いた時に音を鳴らす。#314）
	local function susumeru()
		if #kekka.sunda > 0 or tsugi then
			publish()
		end
		if tsugi then
			if okuruMokuhyo(current, tsugi) then
				nokosu("Mokuhyo", tsugi.id)
				okuttaOboeru(tsugi)
			else
				nokosu("MokuhyoShippai", tsugi.id)
			end
		end
	end
	if tsugi and tsugi.serifuSaki then
		-- 目標の文が替わると、クライアントは空いている帯へすぐ札を出すので、文も指示も、段が済んだ時の台詞が届いた後に送る。
		-- 台詞は SenkyoSerifuService が sunda を受けた後の順番で送るので、順番の数で決めず少し待つ
		bunTaiki = tsugi
		task.delay(SERIFU_SAKI_BYO, function()
			bunTaiki = nil
			if state == current and StageService.getPhase() == "Battle" and Dankai.imaOf(current) == tsugi then
				susumeru()
			end
		end)
	else
		susumeru()
	end
	-- 番の来た耐える段の守る将を留め、番の過ぎた将を放す（#447。評価の間隔を待たない）
	tomeruMinaosu()
	-- 番の来た段の拠点を守り、番の過ぎた拠点を放す（#667）
	mamoruMinaosu()
	-- 段が進まずに番の時刻を覚えた時（窓口の SusumeDankai の後の評価）も、制限時間を書く（#473）
	seigenKaku()
	-- 段が進まなくても、着いた隊の分だけ残りの数を減らす（#657）
	nokoriTaiKaku()
	if kekka.owari and not shirase then
		shirase = true
		local teigi = Dankai.get(current.stageId) :: Dankai.Teigi
		nokosu("Shori", teigi.shori)
		ShohaiService.hokoku(teigi.shori)
	end
end

-- 攻城兵器 heikiId が働いた（#244。HeikiService が、兵器の働き = 門を開けるなどを起こした後に呼ぶ）。覚えて、済んだ段を進める
-- （攻城兵器の段 HeikiZenin）。段階の目標の無いステージとロビーでは何もしない
function DankaiService.heikiHataraita(heikiId: string)
	local current = state
	if not current then
		return
	end
	Dankai.hataraita(current, heikiId)
	nokosu("Heiki", heikiId)
	hyoka()
	-- 段が進まなくても、働いた兵器の戦線の拠点を今の段の対象から外す
	publish()
end

-- 火をつける所 hiId（#702）の篝火を、今倒せるか（その所を条件に書いた段の番の間で、まだ火がついていない。戦闘のフェーズの間だけ）
function DankaiService.hiBanKa(hiId: string): boolean
	local current = state
	return current ~= nil and StageService.getPhase() == "Battle" and Dankai.hiBanKa(current, hiId)
end

-- 火をつける所 hiId に火がついた（#702。HiTsukeService が、範囲を焼いた後に呼ぶ）。覚えて、済んだ段を進める（火をつける段
-- HiTsuke）。もうついている所と、段階の目標の無いステージ・ロビーでは何もしない
function DankaiService.hiTsuita(hiId: string)
	local current = state
	if not current or not Dankai.hiTsuita(current, hiId) then
		return
	end
	nokosu("Hi", hiId)
	hyoka()
	-- 段が進まなくても、火のついた所を今の段の対象から外す
	publish()
end

-- 確認用（#702 の窓口 HiTsukeKari）: 今の段の条件を joken に替える。ロビーへ戻るか出撃し直すと、表の条件へ戻す。替えた段の ID を
-- 返す（戦闘中の段が無ければ nil）
local kariModosu: (() -> ())? = nil
local function kariWoModosu()
	local modosu = kariModosu
	kariModosu = nil
	if modosu then
		modosu()
	end
end
function DankaiService.setKariJoken(joken: Dankai.Joken): string?
	local current = state
	local dan = if current and StageService.getPhase() == "Battle" then Dankai.imaOf(current) else nil
	if not dan then
		return nil
	end
	kariWoModosu()
	local moto = dan.joken
	dan.joken = joken
	kariModosu = function()
		dan.joken = moto
	end
	nokosu("KariJoken", dan.id)
	publish()
	return dan.id
end

-- ステージ stageId の区画の景色が、段 dan で向かう進みと時刻（窓口の DumpDankai。#341）。段で進まない区画・段の無い間は nil
local function keshikiOf(stageId: string, dan: Dankai.Dan?): { [string]: any }?
	local stage = Stages.get(stageId)
	local def = if stage then Keshiki.of(stage.kukaku) else nil
	if not stage or not def or not dan or not Keshiki.danDeSusumu(def) then
		return nil
	end
	local susumi = Keshiki.susumiMotoOf(def, { dan = Keshiki.danSusumiOf(def, dan.id, 0) })
	return {
		kukaku = stage.kukaku,
		susumi = susumi,
		clockTime = math.round(Keshiki.mazeru(def.Hajime, def.Owari, susumi).ClockTime * 100) / 100,
	}
end

-- ステージ stageId の区画の、段 dan で燃えている城の場所（窓口の DumpDankai。#348）。tsuita は火がついた所（#702）。表の無い区画・
-- 段の無い間は nil
local function enjoOf(stageId: string, dan: Dankai.Dan?, tsuita: { [string]: boolean }): { [string]: any }?
	local stage = Stages.get(stageId)
	if not stage or not dan then
		return nil
	end
	-- 行ごとの場所にワールド座標も付ける（原点は、画面の描き手と同じ区画の床の真ん中の上の面）
	local stages = workspace:FindFirstChild("Stages")
	local model = if stages then stages:FindFirstChild(stage.kukaku) else nil
	local yuka = if model then model:FindFirstChild("Floor") else nil
	local genten = if yuka and yuka:IsA("BasePart")
		then { x = yuka.Position.X, y = yuka.Position.Y + yuka.Size.Y / 2, z = yuka.Position.Z }
		else nil
	return ShiroEnjo.dumpOf(stage.kukaku, dan.id, genten, tsuita)
end

-- 目標の文の Attribute の値（符号か、そのままの文）を、窓口へ返す日本語の文にする（サーバーの言語は日本語）
local function mokuhyoJaOf(value: unknown): unknown
	return if type(value) == "string" then Dankai.hyojiBunOf(value) else value
end

local function registerDebugCommands()
	DebugCommand.register(
		"DumpDankai",
		"",
		"段階の目標（#159）の今の段・覚えた上忍の撃破と拠点の制圧・残りの対象（nokori）・制圧の段であといくつ落とすか（seiatsuAto）・"
			.. "今の段が、済む時にまだ発動していない窮地を発動させる段か（kyuchiOkosu。#343。済んだ時は記録に KyuchiOkosu）・"
			.. "今の段の制限時間の残りの秒（seigenNokori。#399。耐える段は済むまでの秒。どちらでもない段は出ない）と失敗で"
			.. "進んだ段（jikanGire。記録は時間切れが JikanGire、耐える段の将が倒れた時が Shippai）・"
			.. "済んだ策の済み方（saku。#405。「Monomi:Seiko,Yodo:Shippai」。条件つきの効果を起こさなかった記録は KokaTobashi、"
			.. "もう済んだ策の見返りの一言を送らなかった記録は SerifuTobashi。#477）・"
			.. "将が生きている間に士気を上げる行（shikiJonin。#406。将 jonin・軍 gun・次に上げるまでの秒 tsugi。記録は ShikiJonin・"
			.. "上限で上げなかった時は ShikiJoninJogen。行の型 kata を出させたら ShikiJoninKata、出せなかったら ShikiJoninKataNashi。#410）・"
			.. "今の番で持ち場に留める将（tomeru。#447。将 jonin・持ち場の拠点 kyoten・半径 hankei・留めているか tometeiru・"
			.. "体が出ているか karada・体の今の位置から持ち場までの距離 kyori（体が出ていなければ出ない）・番の始めに移した Utsushi と持ち場の"
			.. "外へ出た Deta の記録 kiroku。欄の無い段は出ない。記録は Tomeru・TomeruOwari）・最後に留めた将の記録（tomeruKiroku。"
			.. "番が過ぎた・将が倒れた後も出る）・"
			.. "区画の景色が今の段で向かう進みと時刻（keshiki。#341。段で進む区画だけ。画面の今の値はクライアントの Lighting の"
			.. " Attribute の KeshikiSusumi）・"
			.. "今の段で燃えている城の場所（enjo。#348。表のある区画だけ。basho は行ごとの場所で、x・y・z は区画の中心から、"
			.. "wx・wy・wz はワールド座標、kemuriUe は煙の頂の高さ。画面に置いた数はクライアントの workspace.ShiroEnjo の"
			.. " Attribute）・"
			.. "「取り返せ！」へ替わった時の目標の音の合図をこの出撃で送った数（mokuhyoKae。#314。記録は MokuhyoKae。鳴った数は"
			.. "クライアントの知らせの並びの Attribute の MokuhyoKaisu）と最後の合図の文（mokuhyoKaeBun。元の目標へ戻ると空）・"
			.. "隊の到着の段（#657）のまだ着いていない隊の数（nokoriTai。隊の ID は nokori。着いた記録は TaiTochaku、向かわせた記録は"
			.. " TaiIdo）・"
			.. "火のついた所（hi。#702。火をつける段の nokori と taisho は、まだついていない所の ID。あといくつかは hiAto。記録は"
			.. " Hi）・"
			.. "目標の行の右に出している秒（gyoByo。#667。制限時間か、欄 nokoriByo のある耐える段の秒。無ければ 0）と、過ぎれば済む"
			.. "秒か（gyoTaeru）・番の間だけ耐久を減らさないでいる拠点（mamoru。#667）・"
			.. "済んだ段と送った目標の記録・到達の段の拠点と各メンバーの距離を JSON で返す",
		function()
			local current = state
			if not current then
				return HttpService:JSONEncode({ stage = StageService.getStage(), dankai = false })
			end
			local dan = Dankai.imaOf(current)
			local gekiha = {}
			for id in current.gekiha do
				table.insert(gekiha, id)
			end
			table.sort(gekiha)
			local seiatsu = {}
			for id in current.seiatsu do
				table.insert(seiatsu, id)
			end
			table.sort(seiatsu)
			local heiki = {}
			for id in current.heiki do
				table.insert(heiki, id)
			end
			table.sort(heiki)
			local hi = {}
			for id in current.hi do
				table.insert(hi, id)
			end
			table.sort(hi)
			local jikanGire = {}
			for id in current.shippai do
				table.insert(jikanGire, id)
			end
			table.sort(jikanGire)
			local mamoru = {}
			for id in mamotteiru do
				table.insert(mamoru, id)
			end
			table.sort(mamoru)
			local nokoriByo = Dankai.nokoriByoOf(current, os.clock())
			local seigenNokori = if nokoriByo then math.round(nokoriByo * 10) / 10 else nil
			local kyoten = Dankai.totatsuOf(current)
			local center = totatsuTen(current)
			local kyori = {}
			if center then
				for _, member in StageService.getMembers() do
					local ichi = ichiOf(member)
					table.insert(kyori, {
						name = member.Name,
						kyori = if ichi
							then math.round(math.sqrt((ichi.X - center.x) ^ 2 + (ichi.Z - center.z) ^ 2) * 10) / 10
							else nil,
					})
				end
			end
			local list = {}
			for _, item in kiroku do
				table.insert(list, { dekigoto = item.dekigoto, id = item.id })
			end
			-- 番の間だけ留める将（#447）。今の番に欄があれば、将・持ち場の拠点・半径と、実際に留めているか（tometeiru）・
			-- 将の今の位置から持ち場までの距離（kyori。留めていれば半径の内）
			local tomeru = Dankai.tomeruOf(current)
			local tomeruDump: { [string]: any }? = nil
			if tomeru then
				-- 距離は体の位置（体が出ている間、データの位置は毎回体の位置に合わせる）。体が出ていなければ kyori は出さず
				-- karada が false（データの位置は持ち場の手前で止まるので、体の距離と取り違えない。#447 の do②）
				local mochiba = KyotenService.centerOf(tomeru.kyoten)
				local sho = JoninService.get(tomeru.jonin)
				local karada = sho ~= nil and JoninService.isKotai(tomeru.jonin)
				tomeruDump = {
					jonin = tomeru.jonin,
					kyoten = tomeru.kyoten,
					hankei = tomeru.hankei,
					tometeiru = JoninService.tomeruOf(tomeru.jonin) ~= nil,
					karada = karada,
					kyori = require(ReplicatedStorage.Shared.Tomeru).dumpKyoriOf(
						if mochiba then { x = mochiba.x, z = mochiba.z } else nil,
						if sho then sho.position else nil,
						karada
					),
					-- 留めた記録（番の始めに移した Utsushi・持ち場の外へ出た Deta とその時の様子ほか。JoninService.tomeruKirokuOf）
					kiroku = JoninService.tomeruKirokuOf(tomeru.jonin),
				}
			end
			local shikiJoninDump = {}
			for index, gyo in Dankai.shikiJoninOf(current.stageId) do
				local tsugi = shikiJoninTsugi[index]
				table.insert(shikiJoninDump, {
					jonin = gyo.jonin,
					gun = gyo.gun,
					tsugi = if tsugi then math.round((tsugi - os.clock()) * 10) / 10 else nil,
				})
			end
			return HttpService:JSONEncode({
				stage = current.stageId,
				dankai = true,
				ima = if dan then dan.id else nil,
				bango = current.ima,
				mokuhyo = if dan then Serifu.textOf(dan.mokuhyo) else nil,
				owari = Dankai.owatta(current),
				gekiha = gekiha,
				seiatsu = seiatsu,
				-- 働いた攻城兵器（#244。攻城兵器の段の nokori は、まだ働いていない兵器の ID、taisho はその戦線の拠点）
				heiki = heiki,
				nokori = Dankai.nokoriOf(current),
				-- 今の番が制圧・攻城兵器の段のとき、あといくつ落とせば・働けば済むか（#246・#547。数の欄のある段は nokori の数より
				-- 少ない。ほかの段は出ない）
				seiatsuAto = Dankai.atoOf(current, "Seiatsu"),
				heikiAto = Dankai.atoOf(current, "HeikiZenin"),
				-- 火のついた所（#702）と、今の番が火をつける段のとき、あと何か所で済むか
				hi = hi,
				hiAto = Dankai.atoOf(current, "HiTsuke"),
				nokoriTai = Dankai.nokoriTaiOf(current),
				-- 今の段が、済む時に、まだ発動していない窮地を発動させる段か（#343。段の欄 kyuchiOkosu）
				kyuchiOkosu = dan ~= nil and dan.kyuchiOkosu == true,
				-- 今の段の制限時間の残り（秒。#399。制限時間の無い段は出ない）と、時間切れで進んだ段（記録は JikanGire）
				seigenNokori = seigenNokori,
				gyoByo = workspace:GetAttribute(Dankai.SEIGEN_BYO_ATTRIBUTE),
				gyoTaeru = workspace:GetAttribute(Dankai.SEIGEN_TAERU_ATTRIBUTE),
				mamoru = mamoru,
				jikanGire = jikanGire,
				-- 済んだ策（失敗しうる段。#405）の済み方（「段 ID:Seiko」「段 ID:Shippai」を「,」でつないだもの。Attribute と同じ）
				saku = Dankai.sakuTextOf(current),
				-- 今の番で持ち場に留める将（#447。欄の無い段は出ない）
				tomeru = tomeruDump,
				-- 最後に留めた将の記録（#447。番が過ぎた・将が倒れた後も読める。この出撃で留めていなければ出ない）
				tomeruKiroku = if tomeruSaigo
					then { jonin = tomeruSaigo, kiroku = JoninService.tomeruKirokuOf(tomeruSaigo) }
					else nil,
				-- 将が生きている間に士気を上げる行（#406）ごとの、将 jonin・軍 gun・次に上げるまでの秒 tsugi（将がいない・倒れた
				-- 間は無い）
				shikiJonin = shikiJoninDump,
				-- 区画の景色が今の段で向かう進み（#341。段で進む区画だけ。全部済んだ後は最後の段の値を画面が持つので出さない）
				keshiki = keshikiOf(current.stageId, dan),
				-- 今の段で燃えている城の場所（#348。表 ShiroEnjo.luau の行の ID と、炎・照り返し・煙・炎の形の数、行ごとの場所
				-- basho。表のある区画だけ。画面に置いた数は、クライアントの workspace.ShiroEnjo の Attribute）
				enjo = enjoOf(current.stageId, dan, current.hi),
				taisho = Dankai.taishoListOf(current),
				torikaesu = torikaesuOf(dan),
				-- 目標の文の Attribute は符号で書いてある（#392）。窓口へは日本語の文で返す
				mokuhyoIma = mokuhyoJaOf(workspace:GetAttribute(MOKUHYO_ATTRIBUTE)),
				-- 「取り返せ！」へ替わった時の目標の音の合図（#314）。この出撃で送った数と、最後に送った合図の文（元の目標へ
				-- 戻ると空）。鳴った数はクライアントの知らせの並びの Attribute の MokuhyoKaisu
				mokuhyoKae = kae.kaisu,
				mokuhyoKaeBun = mokuhyoJaOf(workspace:GetAttribute(Dankai.KAE_ATTRIBUTE)),
				kai = kai,
				machi = ButaiService.machiList(),
				totatsuKyoten = kyoten,
				totatsuIchi = if center then { math.round(center.x), math.round(center.z) } else nil,
				hankei = Config.Dankai.TotatsuHankei,
				kyori = kyori,
				kiroku = list,
			})
		end
	)
end

function DankaiService.start()
	registerDebugCommands()
	-- 戦線の部隊が、今の段の目標の将（姿を現した将）へ向かう（#274）
	HoshinService.setShoMokuhyoProvider(function(): { string }
		local current = state
		if not current or StageService.getPhase() ~= "Battle" then
			return {}
		end
		return Dankai.nokoriJoninOf(current)
	end)
	DebugCommand.register(
		"SusumeDankai",
		"[shippai]",
		"段階の目標（#159）の今の段を、条件を満たしたことにして 1 つ進める（門・待つ部隊の効果も起こす）。進めた段の ID を返す。"
			.. "shippai を渡すと、失敗しうる段（制限時間のある段・耐える段。#405）を失敗として進め（失敗の効果が起きる）、"
			.. "「段 ID:Shippai」を返す（失敗しない段は今までどおり）",
		function(kekka)
			local current = state
			if not current or StageService.getPhase() ~= "Battle" then
				return "NoDankai"
			end
			local dan = Dankai.imaOf(current)
			if not dan then
				return "Owari"
			end
			local shippai = kekka == "shippai" or kekka == "Shippai"
			hyoka(true, shippai)
			return if Dankai.shippaiKa(current, dan.id) then `{dan.id}:Shippai` else dan.id
		end
	)
	DebugCommand.register(
		"SetDankaiNokori",
		"<秒>",
		"今の段の制限時間（耐える段は済むまで）の残りを、この秒にする（#405。時間切れ・耐え切りを待たずに見る。0 で次の評価に"
			.. "進む）。時間で進まない段は NoByo を返す",
		function(byo)
			local current = state
			if not current or StageService.getPhase() ~= "Battle" then
				return "NoDankai"
			end
			local dan = Dankai.imaOf(current)
			local now = os.clock()
			-- 番の時刻をまだ覚えていなければ、先に 1 回評価して覚える
			if current.banAt == nil then
				hyoka()
			end
			if not dan or not Dankai.setNokoriByo(current, now, DebugCommand.toNumber(byo, "秒")) then
				return "NoByo"
			end
			-- 目標の行の残りの秒も合わせ直す（#473）
			seigenKaku()
			return `{dan.id}:{math.round((Dankai.nokoriByoOf(current, now) or 0) * 10) / 10}`
		end
	)
	DebugCommand.register(
		"OkosuSeiatsu",
		"<拠点 ID> <Mikatagun|Tekigun> [秒]",
		"段の効果 Seiatsu（拠点を軍に取らせる。#525）を、秒（効果の欄 okure。#691。省くとすぐ）を付けて、段を進めずに今起こす。続けて"
			.. "呼ぶと、それぞれの秒で順に取られる。記録は DumpDankai の KokaSeiatsu（もうその軍の拠点だった時は KokaSeiatsuSumi。"
			.. "待つ間に戦闘が終わった時は残らない）",
		function(kyotenId: unknown, gun: unknown, byo: unknown)
			local current = state
			if not current or StageService.getPhase() ~= "Battle" then
				return "NoDankai"
			end
			if type(kyotenId) ~= "string" or not KyotenService.get(kyotenId) then
				return "NoKyoten"
			end
			if gun ~= "Mikatagun" and gun ~= "Tekigun" then
				return "NoGun"
			end
			local okure = if byo == nil or byo == "" then 0 else DebugCommand.toNumber(byo, "秒")
			local dan = Dankai.imaOf(current)
			okosuKoka(
				{ shurui = "Seiatsu", kyoten = kyotenId, gun = gun, okure = okure },
				current.stageId,
				if dan then dan.id else ""
			)
			return `{kyotenId}:{gun}:{okure}`
		end
	)
	publish()
	StageService.started:Connect(function(info: StageService.StartInfo)
		kariWoModosu()
		state = Dankai.new(info.stageId)
		table.clear(taiIdoBan)
		table.clear(shikiJoninTsugi)
		tomeruSaigo = nil
		kiroku = {}
		shirase = false
		kai += 1
		partySize = info.partySize
		kae.mae = nil
		kae.machi = nil
		kae.okutta = nil
		kae.kaisu = 0
		publish()
	end)
	KyotenService.seiatsu:Connect(function(kyotenId: string, gun: string)
		local current = state
		if current and gun == "Mikatagun" then
			local hajimete = Dankai.seiatsu(current, kyotenId)
			nokosu("Seiatsu", kyotenId)
			-- 制圧の段の番の間に 1 つ落として残りがあるなら、残りを示し直す（段は進まないので、下の hyoka は指示を送らない）
			local dan = Dankai.imaOf(current)
			-- その段の最初の指示をもう送ってあるときだけ（下の hyoka が最初の指示を送る回に、重ねて送らない）
			local naosu = StageService.getPhase() == "Battle"
				and dan ~= nil
				and current.dashita[dan.id] == true
				and Dankai.shimeshiNaosuOf(current, kyotenId, hajimete)
			hyoka()
			-- 段が進まなくても、落とした拠点を今の段の対象から外す
			publish()
			if naosu and dan then
				-- 砦を落としたときの台詞（SenkyoSerifuService が同じ知らせで送る）の後ろに必ず並ぶよう、次の順番へ送る
				-- （知らせを受ける順によらず、助けた人の台詞 → 残りの砦の指示の順。伊賀1 の到着の台詞 → 目標と同じ）
				task.defer(function()
					if state == current and StageService.getPhase() == "Battle" and Dankai.imaOf(current) == dan then
						publish()
						if okuruMokuhyo(current, dan) then
							nokosu("MokuhyoNaoshi", dan.id)
							okuttaOboeru(dan)
						else
							nokosu("MokuhyoShippai", dan.id)
						end
					end
				end)
			end
		end
	end)
	-- 見せ場で戦場を止めていた秒だけ、今の段の番の時刻をずらし、画面の残りの秒も合わせ直す（#680）
	SentoTomari.onOwari(function(byo: number)
		local current = state
		if current and Dankai.zurasu(current, byo) then
			seigenKaku()
		end
	end)
	StageService.phaseChanged:Connect(function(next: StagePhase.Phase)
		if next == "Lobby" then
			state = nil
			kariWoModosu()
			publish()
		end
		-- 戦闘のフェーズでなくなったら、留めている将（#447）と守っている拠点（#667）を放す
		tomeruMinaosu()
		mamoruMinaosu()
	end)
	JoninService.defeated:Connect(function(id: string)
		local current = state
		-- 幻として消えた上忍（JoninKieru）は撃破に数えない
		if current and not JoninService.isKieta(id) then
			-- 番の段が gekihaSugu で、その段の対象の上忍なら、撃破の知らせを部隊の全滅を待たずに出す（#202。段が進む前に
			-- 決める。知らせは次の順番へ送る。軍団の帳簿が撃破と帰属を覚えた後に）
			if Dankai.gekihaSuguOf(current, id) then
				task.defer(function()
					if state == current and GundanService.gekihaShirase(id) then
						nokosu("GekihaShirase", id)
					end
				end)
			end
			Dankai.okiru(current, id)
			nokosu("Gekiha", id)
			hyoka()
			-- 段が進まなくても、倒した上忍を今の段の対象から外す
			publish()
		end
	end)
	task.spawn(function()
		while true do
			task.wait(Config.Dankai.Interval)
			-- 1 回の失敗で、到達の段を調べる繰り返しを止めない
			local ok, problem = pcall(hyoka)
			if not ok then
				warn(`[Dankai] 段の評価が失敗した: {problem}`)
			end
			-- 兵器が手前の拠点を待っているかを見直す（#300。拠点の持ち主と兵器の状態は合図を待たない）
			local okMinaosu, problemMinaosu = pcall(torikaesuMinaosu)
			if not okMinaosu then
				warn(`[Dankai] 目標の見直しが失敗した: {problemMinaosu}`)
			end
			-- 将が生きている間に士気を上げる（#406）
			local okShiki, problemShiki = pcall(shikiJoninSusumeru)
			if not okShiki then
				warn(`[Dankai] 士気を上げる将の見回りが失敗した: {problemShiki}`)
			end
			-- 留めている将を見直す（#447。決着・ロビーへ戻った後は放す。留め損ねた将はここでまた試す）
			local okTomeru, problemTomeru = pcall(tomeruMinaosu)
			if not okTomeru then
				warn(`[Dankai] 留める将の見直しが失敗した: {problemTomeru}`)
			end
			-- 守っている拠点を見直す（#667。敵に取られた・取り返した・拠点ができ直した）
			local okMamoru, problemMamoru = pcall(mamoruMinaosu)
			if not okMamoru then
				warn(`[Dankai] 耐久を守る拠点の見直しが失敗した: {problemMamoru}`)
			end
		end
	end)
end

return DankaiService
