--!strict
-- 戦闘中の台詞。Remotes.PlaySerifu（話者のキャラクター ID・表情・台詞 ID・話者の名前）を受けて、画面の上部の会話の枠
-- （KaiwaMado。上部の戦況の帯の下・ミニマップの左）に顔グラフィックと名前と台詞を大きく出す（#125 の PM判断 2026-11-10 18:03。
-- 本人「白い枠のところに大きく出してほしい。左下の会話の枠は廃止」。前の左下の枠は出さない）。名前はサーバーが送った名前
-- （今の戦場の上忍と首領は名札と同じ「敵首領」。#119。名前の符号で届くので、今の言語の名前に組む。Moji.toku）を出し、
-- 届かなければキャラクターの名前（Characters.nameOf）にする。入力を受け取らない
-- 表示だけなので、出している間も操作・カメラ・HUD はそのまま。
-- 枠に出す文は、出す時に今の言語の表から引く（Serifu.hyojiOf。#393。表に行の無い台詞は台本の日本語のまま）。出しておく秒・
-- 順番待ち・矛盾の判断は、どの言語でも台本の日本語の文と台詞 ID で決める（サーバーの送る間隔と、全員の進みを変えない）。
-- 続けて届いた台詞は順番に出し、順番待ちの上限を超えたら古い台詞から捨てる（最終離脱と討ち取りの台詞は押し出さない）。
-- 1本を出しておく秒数（Serifu.battleTime。長い文ほど長く、待ちが重なれば短く。本人の台本の行＝Serifu.isMonogatari は待ちが
-- 重なっても短くしない。#125 の PM判断 2026-11-10 18:03）と順番待ちの上限は Config.luau の Serifu 節、文は ReplicatedStorage.Shared.Serifu にある。開始の会話を
-- 戦闘の画面で流す形（#87）では、開始のイベントシーンの台本の行が「シーン ID.台本の ID」の台詞 ID で届き、文は
-- ReplicatedStorage.Shared.KaishiKaiwa の textOf がどちらからも引く。
--
-- - PartyState のフェーズが戦闘から変わったら（決着で終了のイベントシーンかリザルトへ、全員が抜けてロビーへ）、出している
--   1本と順番待ちを捨てて枠を隠し、次の画面へ持ち越さない（#125 の PM判断 2026-10-29 朝。Serifu.leftBattle・discard）。
--   順番待ちの番号が進むので、捨てる前に始めた表示の処理が表示の待ちから覚めても古い台詞を出し直さず、次の戦闘の台詞を
--   出している枠も隠さない。画面の配置が変わったときの出し直しも、捨てた台詞は出さない。リザルト・ロビーの画面には触らない。
--   ロビー・イベントシーン・リザルトの間に届いた台詞（窓口の PlaySerifu）は、ふだんどおり出す
-- - 決着の演出の中の勝利の会話（KetchakuController の kaiwaStarted。会話窓 Dialogue の上部の形）は同じ場所に出るので、
--   始まったら出している1本と順番待ちを捨てて枠を隠す（同じ場所に二重に出さない。#126 の PM判断 2026-11-10 18:04）。
--   会話の無い締めの台詞も、始まる時と、全員がスキップした時（tobashita）に同じように捨てる（#635 の PM判断 2026-12-25）
-- - 討ち取りのカットイン（UchitoriEnshutsu。#635）を出した撃破の「敵将、討ち取った」は、倒した本人の画面では出さない
--   （serifuOsaeru。倒された将の本人の台詞は出す）
-- - 確かめる用に、捨てて何かを隠したら ScreenGui（PlayerGui.BattleSerifu）の Attribute に、最後に捨てた台詞の数
--   （SaigoSuteKazu。出していた1本を含む）と捨てた回数（SuteKaisu。最後に書く）を書く。出した台詞は Dashita（出した数）と
--   SaigoId（最後に出した台詞 ID）に書く。枠の文字と顔の大きさは枠（Panel）の Attribute（KaiwaMado）
-- - 倒れた上忍本人の台詞（#125 の PM判断 2026-11-05 21:22）。届いた台詞は ReplicatedStorage.Shared.TaihiSerifu の ireru で
--   順番待ちを整理して入れ（同じ話者の待っている一時退避を外す・最終離脱を押し出さない）、tsugi で次の1本を取り出す（期限の
--   過ぎた一時退避は出さない）。外した数の合計を Attribute の SeiriKazu に書く
-- - 最終離脱と討ち取りの台詞は、待っている一般の台詞より前へ入れる（#125 の PM判断 2026-11-05 22:59。TaihiSerifu.ichi）。
--   出している1本は切らずに最後まで出す
-- - 目標の指示（#184 の PM判断 2026-11-11。「アウンを撃破せよ！」など。ReplicatedStorage.Shared.Mokuhyo の表の ID）も同じ
--   Remote で届き、同じ順番待ちの末尾に並ぶ（先に届いた台詞を読み終えてから出る）。順番待ちがあふれても押し出さない
--   （TaihiSerifu.ireru）。音だけは順番待ちを通さず、届いた時に MokuhyoKanri.todoita が鳴らす（#314 の PM判断 2026-12-06）。
--   順番が来たら会話の枠には出さず、MokuhyoKanri.teiji に渡して（文字は知らせの並び。対象は
--   済むまで戦場の光とミニマップの丸い強調で示す）、待たずに次の台詞へ進む。戦闘のフェーズを離れたら、待っている目標もほかの台詞と一緒に捨てる。
--   確認用に、最後に出した目標の ID を ScreenGui の Attribute の SaigoMokuhyoId に書く
-- - 台本の「間」（Serifu.maOf。伊賀2 の新しい配置の開始の 2 秒）も同じ Remote で届き、同じ順番待ちに並ぶ（押し出さない）。
--   順番が来たら何も出さずに枠を隠し、その秒数だけ待って次の台詞へ進む。確認用に、空けた回数を Attribute の MaKaisu に書く
-- - 今の状態と矛盾する、まだ出していない台詞（前提にする将が最終離脱した・拠点の危機が解けた。#184 の PM判断 2026-11-13。
--   判断は ReplicatedStorage.Shared.SerifuMujun、状態は workspace の Attribute）は、戦闘のフェーズの間、届いたときと順番が
--   来たときに出さずに外す（物語の行でも。出している1本は切らない）。外した数は SeiriKazu に足す
--
-- - 発する側が「出しておく秒」を渡した台詞（#365。Remote の 6 つ目。SerifuService.play の byo）は、文の長さと待ちの数に
--   よらずその秒で次へ送る（Serifu.battleTime。続けて届く台詞の間隔に合わせる。今は窮地で何人も続けて言う不覚の台詞）
-- - 枠は #182 の HUD の一時の知らせの意匠（墨の地・角の丸み 4・薄い金属の縁。HudIsho.shirase）。話者の名前は会話窓と同じ色
-- - 顔は会話窓と同じ顔グラフィックの登録表から引く。登録の無い話者は顔を出さず、本文を左へ広げる
-- - 上部の枠でなく自キャラの足元の帯に出す（#182 の PM判断 2026-11-28。本人「会話が目に付く場所になく、展開がわかりにくい」。
--   KaiwaMado.new(true)、ReplicatedStorage.Shared.KaiwaObi）。PC もタッチの配置（スマホ・タブレット）も同じ帯（#182 の
--   PM判断 2026-11-29 17:15。本人「下の真ん中中央に統一したい」「パソコンと同じ配置でいいからね」）。話者の名前は
--   サーバーが送った軍（Remote の 5 つ目。戦場の上忍と首領の軍、出撃中のキャラクターは味方軍）の色にする
-- - #515 から、足元の中央の帯でなく、左下の大きな立ち絵（背景抜きの顔。KaoGraphic.tachieOf）とその右下に重なる細い帯に
--   「名前「本文」」を 1 行で出す（本人 2026-12-11「顔が見にくくてキャラが立たない」。KaiwaMado.new(true, true)、
--   ReplicatedStorage.Shared.KaiwaTachie）。立ち絵の無い話者は帯の左端に今の四角い顔、顔の無い話者は帯を左へ寄せる。
--   勝利の会話（Dialogue）も同じ端末別の配置。スマホは足元の中央の帯（#518・#542）
-- - 足元の帯は 1 本・1 つずつ（#182 の PM判断 2026-11-29。ReplicatedStorage.Shared.ObiJun、取り次ぎは ObiKanri）。帯を使う
--   画面では、知らせの並び（HikeiNoticeController）は台詞を出している・順番を待っている間は新しい知らせを待たせる。
--   台詞の側は、次の 1 本を取り出す前に、出ている知らせが消えるまで待つ（切らない）。台詞が続くときは、長く待った知らせ・
--   危機・目標の指示を 1 件だけ先に出させ（次が最終離脱か討ち取りなら目標の指示だけ）、その間は帯を隠して待つ。
--   帯にできない狭い画面は今までどおり（ObiKanri.tsukau）。確認用に、知らせに帯をゆずって待った回数を ScreenGui の Attribute の
--   ObiYuzutta に書く
-- - 将を倒した時の帯の順は、札「〜を撃破！」→ 討ち取りの台詞 → 倒された将の本人の台詞（#213 の PM判断 2026-12-01 17:30・
--   2026-12-02 09:55。ObiJun.SHO_GEKIHA_JUN）。広い配置（PC・タブレット）は、札が出ている間に討ち取りの台詞を重ねて出し
--   （札の消えるのを待たない）、帯を 2 本並べられない配置（スマホ・足元の中央の帯）は後ろに待ちがある時だけ討ち取りを省く
--   （#561。ObiKanri.uchitoriDashikata）。待っている撃破の札は、次の台詞が一時退避・最終離脱・討ち取りでも先に出させる。
--   札は「1 件だけ先に出す」に数えないので、知らせが消えるのを待った後、もう一度ゆずるかを決め直す（obiWoMatsu）。
--   討ち取りの台詞が待っている本人の台詞・目標の指示・台本の行を追い越すのは TaihiSerifu.ichi。次の台詞が討ち取りなら、
--   撃破の札のほかの知らせ（もう帯の待ちに入った目標の指示も）は先に出させない（討ち取りは札の直後。TaihiSerifu.isUchitori）
-- - 確認用に、台詞が届いた・帯に出した・出さずに外した時刻を、足元の帯の時刻の記録（ObiKanri.rireki。知らせの並びの
--   List の Attribute の ObiRireki。印は S+・S>・S-）に書く。期限切れで出さなかった一時退避の数は ScreenGui の
--   Attribute の KigenGire
-- - 「先に出す」台詞（Serifu.isSakidashi。#365 の窮地の不覚の台詞。台詞 ID で決まり、ここに ID は書かない）は、順番待ちの
--   前へ入れ（TaihiSerifu.ichi）、順番待ちの先頭で待っている間、出している一般の台詞を、出してから Serifu 節の
--   SakiKiriageByo 秒で切り上げて替える（TaihiSerifu.kiriageOf。出している 1 本を見せて待つ間、毎コマ見直す。物語の行・
--   最終離脱・討ち取りは切らずに終わるのを待つ）。その前に帯へ出させる知らせは撃破の札だけ（TaihiSerifu.fudaDake）。
--   確認用に、切り上げた回数（Kiriage）と最後に切り上げた台詞 ID（SaigoKiriageId）、「先に出す」台詞を帯に出した回数
--   （SakiDashita）を ScreenGui の Attribute に、切り上げた時刻を帯の時刻の記録（印 S/。中身は切られた台詞 ID・話者・
--   見せた秒）に書く
-- - 策の成否の札（「物見 成功」。#472）が帯で待っている間も、出している一般の台詞を Config.luau の KaiwaObi 節の
--   SakuKiriageByo 秒で切り上げる（同じ kiriageOf・同じ記録）。成否の台詞（Serifu.sakuOf の Kekka）は、届いてから
--   SakuFudaMachiByo 秒は出さずに札を待つ
-- - 置き場所と文字の大きさは KaiwaMado（ReplicatedStorage.Shared.KaiwaWaku）が画面の大きさと部品の位置から決める。長い台詞は
--   折り返して枠を下へ伸ばし、文字を読めない大きさまで縮めない。画面の大きさ・タッチの配置が変わったら、出している台詞を
--   新しい置き場所で出し直す

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Characters = require(ReplicatedStorage.Shared.Characters)
local Config = require(ReplicatedStorage.Shared.Config)
local Gun = require(ReplicatedStorage.Shared.Gun)
local KaishiKaiwa = require(ReplicatedStorage.Shared.KaishiKaiwa)
local Moji = require(ReplicatedStorage.Shared.Moji)
local Mokuhyo = require(ReplicatedStorage.Shared.Mokuhyo)
local RemoteSchema = require(ReplicatedStorage.Shared.RemoteSchema)
local Serifu = require(ReplicatedStorage.Shared.Serifu)
local SerifuMujun = require(ReplicatedStorage.Shared.SerifuMujun)
local TaihiSerifu = require(ReplicatedStorage.Shared.TaihiSerifu)
local KaiwaMado = require(script.Parent.Parent.KaiwaMado)
local MokuhyoKanri = require(script.Parent.Parent.MokuhyoKanri)
local ObiKanri = require(script.Parent.Parent.ObiKanri)
local PartyClient = require(script.Parent.Parent.PartyClient)
local SerifuIma = require(script.Parent.Parent.SerifuIma)
local UchitoriEnshutsu = require(script.Parent.Parent.UchitoriEnshutsu)
local Ui = require(script.Parent.Parent.Ui)
local KetchakuController = require(script.Parent.KetchakuController)

local SerifuController = {}

type Line = {
	speaker: string,
	-- サーバーが送った話者の名前（名前の符号。出す時に今の言語で組む）と、話者の軍（分からなければ nil）
	name: string?,
	gun: string?,
	hyojo: RemoteSchema.Hyojo,
	-- 台詞 ID と、台本の文（日本語。出しておく秒はこの長さで決める。枠に出す文は、出す時に今の言語の表から引く）
	id: string,
	text: string,
	-- 届いた時刻（os.clock）
	at: number,
	-- 発する側が渡した「出しておく秒」（#365。Remote の 6 つ目。無ければ文の長さと待ちの数で決まる。Serifu.battleTime）
	byo: number?,
	-- 目標の合図で、届いた時に目標の音を鳴らしたか（#314。鳴らせなかった合図は、順番が来た時にもう一度だけ確かめる）
	oto: boolean?,
}

type Gui = {
	screen: ScreenGui,
	mado: KaiwaMado.Mado,
}

local function buildGui(): Gui
	-- 左下の大きな立ち絵と右下の細い帯（#515）。立ち絵は帯より奥（ZIndex 0）
	local mado = KaiwaMado.new(true, true)
	local screen = Ui.screenGui("BattleSerifu", Ui.Layer.BattleSerifu, { mado.tachie, mado.panel })
	return { screen = screen, mado = mado }
end

-- 枠に出す話者の表示名（今の言語）
local function nameOf(line: Line): string
	return if line.name then Moji.toku(line.name) else Characters.nameOf(line.speaker)
end

-- 順番を待っている台詞（SerifuIma に渡す形）
local function machiOf(items: { Line }): { SerifuIma.Machi }
	local narabi: { SerifuIma.Machi } = {}
	for _, line in items do
		table.insert(narabi, { id = line.id, speaker = line.speaker, at = line.at })
	end
	return narabi
end

-- machi は、line を取り出した後の順番待ち
local function display(gui: Gui, line: Line, machi: { Line })
	local name = nameOf(line)
	KaiwaMado.dasu(gui.mado, line.speaker, name, line.hyojo, Serifu.hyojiOf(line.id, line.text), false, line.gun)
	-- 枠を置いた後に知らせる（知らせの並びは、台詞の枠の下へ寄せた後の置き場所で、退避の知らせをゆずるかを決める）。
	-- 出している 1 本と順番待ちを一度に書き換える。話者は名前でなくキャラクター ID で渡す（知らせの上忍の ID と比べる。#424）
	SerifuIma.dasu(line.id, line.speaker, machiOf(machi))
end

function SerifuController.start()
	local gui = buildGui()
	local queue = Serifu.newBattleQueue() :: Serifu.BattleQueue<Line>
	-- 出している台詞
	local current: Line? = nil
	-- 最後に届いた PartyState のフェーズ
	local initial = PartyClient.get()
	local phase: RemoteSchema.Phase? = if initial then initial.phase else nil

	-- 倒れた本人の台詞の整理で外した数を足す
	local function addSeiri(count: number)
		if count > 0 then
			gui.screen:SetAttribute("SeiriKazu", (gui.screen:GetAttribute("SeiriKazu") :: number? or 0) + count)
		end
	end

	-- 今の状態と矛盾する台詞か（戦闘のフェーズの間だけ見る。ほかのフェーズで届いた窓口の台詞はふだんどおり出す）
	local function mujun(line: Line): boolean
		if phase ~= "Battle" then
			return false
		end
		local jotai = SerifuMujun.jotaiOf(
			workspace:GetAttribute(Mokuhyo.OWARI_ATTRIBUTE),
			workspace:GetAttribute(SerifuMujun.TOKETA_ATTRIBUTE),
			workspace:GetAttribute(SerifuMujun.TAORETA_ATTRIBUTE)
		)
		return SerifuMujun.riyuOf(line.id, line.speaker, jotai) ~= nil
	end

	-- 足元の帯は 1 本・1 つずつ。知らせの並びは、台詞の順番待ちの処理が動いている間は新しい知らせを待たせる
	ObiKanri.setSerifuChu(function(): boolean
		return queue.running
	end)

	-- 確認用の時刻の記録（ObiKanri.rireki）に、順番待ちから出さずに外れた台詞を書く。mae は外す前の順番待ちの写し、
	-- nozoku は取り出した 1 本（出すので書かない）、riyu は理由
	local function hazureKiroku(mae: { Line }, nozoku: Line?, riyu: string)
		for _, line in mae do
			if line ~= nozoku and not table.find(queue.items, line) then
				ObiKanri.rireki(`S- {line.id} {line.speaker} {riyu}`)
			end
		end
	end

	-- 今の状態と矛盾する台詞を順番待ちから外して、外した数を足す
	local function mujunWoHarau()
		local mae = table.clone(queue.items)
		local removed = TaihiSerifu.harau(queue, mujun)
		if removed > 0 then
			hazureKiroku(mae, nil, "Mujun")
		end
		addSeiri(removed)
	end

	-- 次の台詞を取り出す前に、足元の帯が空くのを待つ（帯を使う画面だけ）。出ている知らせは切らずに消えるまで待ち、長く
	-- 待った知らせ・危機・目標の指示があれば 1 件だけ先に出させる（次の台詞が一時退避・最終離脱・討ち取りなら、目標の指示の
	-- ほかは割り込ませない。TaihiSerifu.warikomasenai。次の台詞が討ち取りか「先に出す」台詞なら、目標の指示も割り込ませない。
	-- TaihiSerifu.fudaDake）。
	-- 知らせに帯をゆずる間は、出している台詞の帯を隠す
	-- （台本の「間」と同じ手順。順番待ちは SerifuIma に残す）。目標の指示の行は帯を使わないので待たない。
	-- 敵の将の撃破の札は、次の台詞が何でも先に出させ、「1 件だけ」に数えない（#213 の PM判断 2026-12-01 17:30）。
	-- 知らせが消えるのを待った後、帯が空いたらもう一度ゆずるかを決め直す: 待っている撃破の札があれば出させ、札のほかに
	-- まだゆずっていなければ（sumi）、今までの決まりで 1 件だけ先に出させる（危機の札は「1 件」に数えず、ゆずった後でも
	-- 出させる。#372。ObiJun.warikomuOf）。ふつうは 1 回、多くて 3 回（先に出ていた
	-- 知らせ → 撃破の札、または 撃破の札 → 目標の指示など）。回る数は安全のために止める
	-- 順番待ちに、倒された将の本人の台詞（一時退避・最終離脱）のほかの台詞が待っているか（#561。討ち取りを省くかの「後ろの待ち」）
	local function hokaMachi(): boolean
		for _, line in queue.items do
			if not TaihiSerifu.isTaihi(line.id) and not TaihiSerifu.isSaigo(line.id) then
				return true
			end
		end
		return false
	end

	local function obiWoMatsu(generation: number)
		local sumi = false
		for _ = 1, 4 do
			local saki = queue.items[1]
			if not saki or Mokuhyo.isMokuhyo(saki.id) or not ObiKanri.tsukau() then
				return
			end
			local yusen, uchitori = TaihiSerifu.warikomasenai(saki.id), TaihiSerifu.fudaDake(saki.id)
			local yuzutta, hoka = ObiKanri.yuzuru(yusen, sumi, uchitori, function()
				if current then
					current = nil
					SerifuIma.kesu()
					KaiwaMado.kesu(gui.mado)
					SerifuIma.narabu(machiOf(queue.items))
				end
			end)
			if not yuzutta then
				return
			end
			sumi = sumi or hoka
			gui.screen:SetAttribute("ObiYuzutta", (gui.screen:GetAttribute("ObiYuzutta") :: number? or 0) + 1)
			-- 次が討ち取りの台詞で、撃破の札が出ていれば、広い配置は札の消えるのを待たずに重ねて出す（#561。札は切らない）
			if TaihiSerifu.isUchitori(saki.id) and ObiKanri.uchitoriDashikata(hokaMachi()) == "Kasaneru" then
				ObiKanri.rireki(`S& {saki.id} {saki.speaker}`)
				return
			end
			local aita = ObiKanri.matsu(function(): boolean
				return Serifu.isCurrent(queue, generation)
			end)
			-- 待ちきれずに出す（SerifuMachiMax）・順番待ちを捨てたときは、決め直さない
			if not aita or not Serifu.isCurrent(queue, generation) then
				return
			end
		end
	end

	-- 順番待ちの先頭が、届いたばかりの成否の台詞（#472。Serifu.sakuOf の Kekka）なら、札の Attribute が届くのを少し待つ。
	-- 待つ間に届いた札は帯の待ちに入り、次の obiWoMatsu が台詞より先に出させる。帯を使わない画面では待たない
	local function sakuFudaWoMatsu()
		local saki = queue.items[1]
		if saki and Serifu.sakuOf(saki.id) == "Kekka" and ObiKanri.tsukau() then
			local nokori = saki.at + Config.KaiwaObi.SakuFudaMachiByo - os.clock()
			if nokori > 0 then
				task.wait(nokori)
			end
		end
	end

	-- 出した台詞 line を byo 秒見せて待つ（枠に収まらず分けた文は、この秒数を部分で分けて順に出す。KaiwaMado.matsu）。
	-- 待つ間、順番待ちの先頭に「先に出す」台詞が待っているか、帯で策の成否の札が待っていて（#472）、line を切り上げて
	-- よくなったら（TaihiSerifu.kiriageOf。#365）、
	-- 残りを待たずに戻る（切り上げたら true）。時刻を予約せず、毎コマ今の様子から決める（届いた時がまだ最短の表示秒の前でも、
	-- 過ぎた所で切る）。待ちの終わりの印は 1 本ごとに持つ（切られた行の待ちが後で覚めても、次の行の待ちを終わらせない。
	-- 枠には触らない。KaiwaMado.matsu）
	local function miseteMatsu(line: Line, byo: number, generation: number): boolean
		local hajime = os.clock()
		local owatta = false
		task.spawn(function()
			KaiwaMado.matsu(gui.mado, byo)
			owatta = true
		end)
		while not owatta do
			local sento = queue.items[1]
			local keika = os.clock() - hajime
			if
				current == line
				and Serifu.isCurrent(queue, generation)
				and TaihiSerifu.kiriageOf(
					line.id,
					keika,
					if sento then sento.id else nil,
					nil,
					if ObiKanri.tsukau() then ObiKanri.sakuMachi() else nil
				)
			then
				ObiKanri.rireki(string.format("S/ %s %s %.2f", line.id, line.speaker, keika))
				gui.screen:SetAttribute("SaigoKiriageId", line.id)
				gui.screen:SetAttribute("Kiriage", (gui.screen:GetAttribute("Kiriage") :: number? or 0) + 1)
				return true
			end
			task.wait()
		end
		return false
	end

	-- 順番待ちの台詞を順に出す。generation は始めたときの順番待ちの番号
	local function showAll(generation: number)
		while true do
			-- 待っている間に今の状態と矛盾した台詞を、出さずに外す
			mujunWoHarau()
			-- 帯が空くのを待ってから次の 1 本を取り出す（待つ間に届いた最終離脱・討ち取りが先に出て、一時退避の期限も
			-- 出す時に確かめる）。待つ間に矛盾した台詞も外し直す
			if Serifu.isCurrent(queue, generation) then
				sakuFudaWoMatsu()
				obiWoMatsu(generation)
				mujunWoHarau()
			end
			local mae = table.clone(queue.items)
			local line, kireta = TaihiSerifu.tsugi(queue, generation, os.clock())
			addSeiri(kireta)
			if kireta > 0 then
				-- 期限（TaihiSerifu 節の MachiMax）の過ぎた一時退避を出さなかった
				hazureKiroku(mae, line, "Kigen")
				gui.screen:SetAttribute("KigenGire", (gui.screen:GetAttribute("KigenGire") :: number? or 0) + kireta)
			end
			if not line then
				break
			end
			-- 帯を 2 本並べられない配置（スマホ・足元の中央の帯）で後ろに待ちがあれば、討ち取りの台詞を省く（#561。札と本人の台詞の 2 件にする）
			if
				TaihiSerifu.isUchitori(line.id)
				and ObiKanri.uchitoriDashikata(hokaMachi()) == "Habuku"
				and Serifu.isCurrent(queue, generation)
			then
				ObiKanri.rireki(`S- {line.id} {line.speaker} Habuku`)
				addSeiri(1)
				continue
			end
			if Mokuhyo.isMokuhyo(line.id) then
				-- 目標の指示は会話の枠に出さず、文字を始めさせて、待たずに次へ進む（音は届いた時に鳴らしてある。#314）。
				-- 届いた時に鳴らせなかった合図（戦闘の画面に入る前に届いた・文の Attribute が後から届いた）は、ここでもう一度だけ
				-- 確かめる（今までの順番が来た時の音と同じ。今の目標の文でなければ鳴らさない）
				if not line.oto then
					line.oto = MokuhyoKanri.todoita(line.id)
				end
				if MokuhyoKanri.teiji(line.id) then
					gui.screen:SetAttribute("SaigoMokuhyoId", line.id)
				end
				-- 帯を使う画面では、目標の指示の知らせが待ちに入ってから（知らせの並びが teijiSareta を受けてから）次の台詞へ
				-- 進む。次の台詞の前に、その指示を帯に出させる（obiWoMatsu）
				if ObiKanri.tsukau() then
					task.wait()
				end
				continue
			end
			local ma = Serifu.maOf(line.id)
			if ma then
				-- 台本の「間」。何も出さずに枠を空けて待つ（待つ間に捨てられたら、次の tsugi が何も渡さずに終わる）
				current = nil
				SerifuIma.kesu()
				KaiwaMado.kesu(gui.mado)
				SerifuIma.narabu(machiOf(queue.items))
				gui.screen:SetAttribute("MaKaisu", (gui.screen:GetAttribute("MaKaisu") :: number? or 0) + 1)
				task.wait(ma)
				continue
			end
			current = line
			display(gui, line, queue.items)
			ObiKanri.rireki(`S> {line.id} {line.speaker}`)
			gui.screen:SetAttribute("SaigoId", line.id)
			gui.screen:SetAttribute("Dashita", (gui.screen:GetAttribute("Dashita") :: number? or 0) + 1)
			if Serifu.isSakidashi(line.id) then
				gui.screen:SetAttribute("SakiDashita", (gui.screen:GetAttribute("SakiDashita") :: number? or 0) + 1)
			end
			miseteMatsu(
				line,
				Serifu.battleTime(line.text, #queue.items, Serifu.isMonogatari(line.id), line.byo),
				generation
			)
		end
		-- 待っている間に捨てられていたら、枠に触らない（捨てたときに隠した。次の台詞は新しい処理が出している）
		if Serifu.isCurrent(queue, generation) then
			current = nil
			SerifuIma.kesu()
			KaiwaMado.kesu(gui.mado)
		else
			-- 捨てられた後の古い処理でも、上の harau は今の順番待ちから矛盾した台詞を外す。外した後の順番待ちを伝える
			SerifuIma.narabu(machiOf(queue.items))
		end
	end

	-- 出している1本と順番待ちを捨てて枠を隠す
	local function discard()
		local mae = table.clone(queue.items)
		local count = Serifu.discard(queue) + (if current then 1 else 0)
		hazureKiroku(mae, nil, "Suteru")
		current = nil
		SerifuIma.kesu()
		KaiwaMado.kesu(gui.mado)
		if count > 0 then
			gui.screen:SetAttribute("SaigoSuteKazu", count)
			gui.screen:SetAttribute("SuteKaisu", (gui.screen:GetAttribute("SuteKaisu") :: number? or 0) + 1)
		end
	end

	-- 戦闘のフェーズを離れたら、戦闘中の台詞を次の画面へ持ち越さない
	PartyClient.changed:Connect(function(state: RemoteSchema.PartyState)
		local before = phase
		phase = state.phase
		if Serifu.leftBattle(before, phase) then
			discard()
		end
	end)

	-- 決着の演出の中の勝利の会話は同じ場所に出るので、始まったら戦闘中の台詞を捨てて枠を隠す
	KetchakuController.kaiwaStarted:Connect(discard)
	-- 決着の演出の締めの台詞を全員がスキップしたら、出している台詞と順番待ちを閉じる（#635）
	KetchakuController.tobashita:Connect(discard)

	-- 画面の大きさ・タッチの配置が変わったら、出している台詞を新しい置き場所で出し直す
	KaiwaMado.onHaichiChanged(function()
		if current then
			KaiwaMado.okinaosu(gui.mado)
		end
	end)

	-- 見せておく時間の値の組（窓口の SetSerifuJikan が workspace の Attribute に書く。会話窓の時間も同じ Serifu が決める）
	local function yomuJikan()
		Serifu.kirikae(workspace:GetAttribute(Serifu.JIKAN_ATTRIBUTE))
	end
	workspace:GetAttributeChangedSignal(Serifu.JIKAN_ATTRIBUTE):Connect(yomuJikan)
	yomuJikan()

	local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("PlaySerifu") :: RemoteEvent
	remote.OnClientEvent:Connect(
		function(
			speaker: unknown,
			hyojo: unknown,
			serifuId: unknown,
			speakerName: unknown,
			speakerGun: unknown,
			dashiByo: unknown
		)
			if type(speaker) ~= "string" or type(serifuId) ~= "string" then
				return
			end
			if not table.find(RemoteSchema.hyojo, hyojo :: any) then
				return
			end
			local text = KaishiKaiwa.textOf(serifuId)
			if not text then
				warn(
					`SerifuController: 台詞 {serifuId} は Serifu.luau の表にもイベントシーンの台本にも無い`
				)
				return
			end
			local line: Line = {
				speaker = speaker,
				name = if type(speakerName) == "string" and speakerName ~= "" then speakerName else nil,
				gun = if Gun.isGun(speakerGun) then speakerGun :: string else nil,
				hyojo = hyojo :: RemoteSchema.Hyojo,
				id = serifuId,
				text = text,
				at = os.clock(),
				byo = if Serifu.isDashiByo(dashiByo) then dashiByo :: number else nil,
			}
			ObiKanri.rireki(`S+ {line.id} {line.speaker}`)
			-- 討ち取りのカットインを出した撃破の「敵将、討ち取った」は、倒した本人の画面では重ねない（#635）
			if UchitoriEnshutsu.serifuOsaeru(line.speaker, line.id) then
				ObiKanri.rireki(`S- {line.id} {line.speaker} Cutin`)
				return
			end
			-- 今の状態と矛盾する台詞は入れず、待っている矛盾した台詞も外す
			if mujun(line) then
				addSeiri(1)
				ObiKanri.rireki(`S- {line.id} {line.speaker} Mujun`)
				return
			end
			-- 目標の合図は、順番待ちに並べる前に、届いたその時に音を鳴らす（#314 の PM判断 2026-12-06 13:45。文字の知らせは
			-- 今までどおり順番が来たら出す。MokuhyoKanri.todoita）
			if Mokuhyo.isMokuhyo(serifuId) then
				line.oto = MokuhyoKanri.todoita(serifuId)
			end
			mujunWoHarau()
			local mae = table.clone(queue.items)
			local generation, removed = TaihiSerifu.ireru(queue, line)
			addSeiri(removed)
			if removed > 0 then
				-- 順番待ちの整理で外した（同じ話者の古い一時退避・いっぱいの時の一番古い一般の台詞・入れなかった今の台詞）
				table.insert(mae, line)
				hazureKiroku(mae, nil, "Seiri")
			end
			-- 順番待ちが変わった（知らせの並びが、待っている退避の台詞を見る。#159 の PM判断 2026-11-19 11:45）。すぐ出る台詞は、
			-- 下の showAll が取り出して枠に出すときにもう一度書き換える
			SerifuIma.narabu(machiOf(queue.items))
			if generation then
				task.spawn(showAll, generation)
			end
		end
	)
end

return SerifuController
