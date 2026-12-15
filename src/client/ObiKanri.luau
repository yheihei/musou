--!strict
-- 足元の帯（戦闘中の台詞の帯と、その場所に出す知らせ）に、今どれを出すかの取り次ぎ。#182 の PM判断 2026-11-29
-- 「帯は 1 本・1 つずつ。台詞が出ている間、知らせは待たせて台詞の後に出す。出している 1 本は切らない」。順番の決まりは
-- ReplicatedStorage.Shared.ObiJun。
--
-- - 帯を使うのは、知らせの並びを足元に積む画面（Ui.obiShiraseShita が nil でない。PC もタッチの配置も同じ帯。#182 の
--   PM判断 2026-11-29 17:15）だけ。帯にできない狭い画面では、知らせを待たせずに今までどおり出す（待っている知らせも、
--   帯を使わない配置に変わったらすぐ出す）
-- - 誰が帯を使っているかは覚えず、毎回今の様子を読む: 台詞は SerifuController が置く serifuChu（順番待ちの処理が動いて
--   いるか）、知らせは HikeiNoticeController が置く shiraseAru（見えている知らせの枠があるか。消えかけも）
-- - 知らせは shirase に「出す処理」を渡す。帯が空いていればその場で呼び、空いていなければ待たせて、空いたときに毎コマの
--   見張りが順に呼ぶ（枠は出す時に作るので、読ませる秒数は見せた時から数える）。呼んでも枠が出なかった知らせ（まとめた・
--   ゆずった）は飛ばして次を出す
-- - 台詞は、次の 1 本を出す前に yuzuru で待っている知らせを 1 件先に出すかを決めさせ、matsu で知らせが消えるまで待つ
-- - 敵の将の撃破の札「〜を撃破！」は、待っている知らせの先頭で、次の台詞が何でも先に出す（#213 の PM判断 2026-12-01
--   17:30。ObiJun.SAKI_JUN・warikomuOf）。札は「1 件だけ先に出す」に数えないので、台詞の側（SerifuController）は、
--   知らせが消えるのを待った後にもう一度 yuzuru を呼ぶ（sumi に、札のほかの知らせにもうゆずったかを渡す）。出ている札に
--   次の撃破をまとめて読ませる秒数を数え直したら（HikeiNoticeController）、nobashita で台詞が待つ秒数の上限も数え直す
--   （札の上に台詞を積まない）
-- - 戦闘が決着で終わった時（owari。#182 の PM判断 2026-11-29 13:10「撃破の手応えが最優先」）は、待っている知らせのうち
--   敵の将の撃破の知らせ（「狐白を撃破！」）だけを残し、決着の演出（勝敗の表示・勝利の会話）が画面を使う前に、1 件ずつ
--   短く出す（Config.luau の KaiwaObi 節の OwariUchitoriByo 秒ずつ。出ていた撃破の知らせも同じ秒数までに縮める）。
--   最初の 1 件は、出ているほかの知らせを消してその場で出す（戦闘中の台詞は SerifuController が同じ時に捨てる）。
--   その後に届く締め台詞は、撃破の知らせを出し切るまで待つ（yuzuru・matsu。台詞と知らせを同時に出さない）。
--   KetchakuController は、勝敗の表示の前に owariMatsu で出し切るのを待ち（戦闘の終わりから OwariMachiMax 秒まで）、
--   勝敗の表示・勝利の会話の最初の台詞・決着の演出を抜けた時に owariShimeru で残りを消させる（決着・リザルトの画面の上に
--   重ねない）。閉じた後に届いた撃破の知らせは出さない（次に戦闘の出撃メンバーの間へ入るまで。hairu）
-- - 確認用に、記録（ObiJun.kirokuOf）を HikeiNoticeController が置いた書き先（List の Attribute の ObiJun）へ書く
-- - 確認用に、帯に出したものの時刻の記録（rireki）を、同じく置かれた書き先（List の Attribute の ObiRireki）へ書く
--   （#213 の PM判断 2026-12-01 17:30 の done「倒した将ごとに 撃破・札・討ち取り・本人の台詞 の時刻」）。新しい順に
--   RIREKI_MAX 件を " | " でつなぐ。1 件は「時刻（このクライアントの os.clock。小数 2 桁）印 中身」で、文字は ASCII だけ
--   （知らせは種類と軍団 ID など、台詞は台詞 ID と話者の ID）。印は
--   G 敵の将の撃破の合図が届いた（#381 から撃破の札の後に届く）/ N+ 知らせを待たせた / N> 知らせの出す処理を呼んだ（枠を出す）/ N= 出ている撃破の札に
--   まとめた（x は札の将の数。same は同じ将の 2 回目）/ N- 知らせを出さずに捨てた（Jogen 上限・Kigire 待ちすぎ・Owari
--   決着・OwariAto 決着の演出の後・Hazure 戦闘の外）/ S+ 台詞が届いた / S> 台詞を帯に出した / S- 台詞を出さずに外した
--   （Kigen 一時退避の期限・Seiri 順番待ちの整理・Mujun 今の状態と矛盾・Suteru 戦闘のフェーズを離れた。SerifuController）
--   / S/ 出している台詞を、「先に出す」台詞のために切り上げた（#365。中身は切られた台詞 ID・話者・見せた秒）
--   / S& 討ち取りの台詞を、撃破の札の消えるのを待たずに札に重ねて出す（#561。直後に同じ台詞の S> が並ぶ）。討ち取りを
--   省いたのは S- の Habuku
--   / Y- 狭い配置で予兆つきの知らせのために、出ている急がない知らせを隠した（#316。中身は枠の LayoutOrder。
--   HikeiNoticeController の naibu.kikenKimeru）/ Y+ 予兆つきの知らせが消えて、隠していた知らせを戻した（中身は LayoutOrder と、
--   戻して見せておく秒）
--   / O 画面に出した情報の音を判断した（#381。HokokuOtoKanri.hyoji。中身は「出所 結果 音」。出所は Gundan.種類・Shiki.種類・
--   Kiki・Seiatsu・Hikei・Gekiha・Mokuhyo・Kanraku、結果は HokokuOto の Kekka で Narasu が鳴らした、音は歓声なら Kanki。
--   札の音は札が初めて見えたコマに出るので、同じ札の N> か N= と同じ時刻か 1 コマ後に並ぶ。前の印 H（士気の知らせを
--   受けた時の判断。#355）は使わない）
--   / MB 上の目標の 1 行の文が替わった（「MB -」は消えた。MokuhyoGyoController）/ MO 目標の音を鳴らした（中身は合図の ID。
--   #314。台詞の順番待ちを通さず、合図が届いた時。MokuhyoKanri.todoita）/ MK 前の目標の音の直後に届いたので鳴らさずに
--   済ませた（中身は合図の ID。Dankai.otoKasaneOf）

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local HikeiNoticeHoji = require(ReplicatedStorage.Shared.HikeiNoticeHoji)
local ObiJun = require(ReplicatedStorage.Shared.ObiJun)
local Ui = require(script.Parent.Ui)

local ObiKanri = {}

-- 時刻の記録（rireki）に残す件数（確認用。通常操作の通し 1 回の、将の撃破の前後が残る数）
local RIREKI_MAX = 240

local jotai = ObiJun.new()
-- 待っている知らせの「出す処理」（ObiJun の番号 → 処理）と、記録に書く名前
local dasuOf: { [number]: () -> () } = {}
local naOf: { [number]: string } = {}
local serifuChu: (() -> boolean)? = nil
local shiraseAru: (() -> boolean)? = nil
local kirokuSaki: ((kiroku: string) -> ())? = nil
-- 時刻の記録（新しい順）と、その書き先
local rireki: { string } = {}
local rirekiSaki: ((rireki: string) -> ())? = nil
-- 台詞が、出ている知らせの消えるのを待つ期限（os.clock。matsu）
local matsuKagiri = 0
-- 帯が空いたときに呼ぶ処理と、前のコマに帯が空いていたか
local aitaToki: { () -> () } = {}
local maeAki = true
-- 待っていた知らせの「出す処理」を呼んでいる途中か
local dashiChu = false

-- 戦闘の終わりの敵の将の撃破の知らせを、知らせの並び（HikeiNoticeController）に扱わせる処理
export type Owari = {
	-- 撃破の知らせが出ているか（消えかけも）
	aru: () -> boolean,
	-- 出ている撃破の知らせを、残り byo 秒までに縮める
	chijimeru: (byo: number) -> (),
	-- 待っていた撃破の知らせを出す前に、出ているほかの知らせを消す
	akeru: () -> (),
	-- 出ている撃破の知らせを枠ごと消す（決着の演出が画面を使う）
	kesu: () -> (),
}
local owariSaki: Owari? = nil
-- 戦闘が決着で終わった時刻（os.clock）。撃破の知らせを出してよい間だけ入っている（閉じたら nil）
local owariAt: number? = nil
-- 決着の演出が画面を使い始めたか（次に戦闘の出撃メンバーの間へ入るまで、届いた撃破の知らせを出さない）
local owariSunda = false

local function kaku()
	if kirokuSaki then
		kirokuSaki(ObiJun.kirokuOf(jotai))
	end
end

local function serifuIma(): boolean
	return serifuChu ~= nil and serifuChu()
end

-- 知らせの「出す処理」を呼ぶ。失敗しても、後の知らせと台詞を止めない
local function yobu(dasu: () -> ())
	local ok, err = pcall(dasu)
	if not ok then
		warn("ObiKanri: 知らせを出せない", err)
	end
end

-- 確認用の時刻の記録に 1 件足す（nakami は ASCII だけ。印はファイルの先頭）
function ObiKanri.rireki(nakami: string)
	local zenbu = HikeiNoticeHoji.shiraseTasu(rireki, string.format("%.2f %s", os.clock(), nakami), RIREKI_MAX)
	if rirekiSaki then
		rirekiSaki(zenbu)
	end
end

-- 待っていた知らせ id の「出す処理」を呼ぶ（もう無ければ何もしない）
local function machiWoDasu(id: number)
	local dasu = dasuOf[id]
	local na = naOf[id]
	dasuOf[id] = nil
	naOf[id] = nil
	if dasu then
		ObiKanri.rireki(`N> {na or "-"}`)
		yobu(dasu)
	end
end

-- 待っていた知らせ ids を、出さずに捨てる（riyu は記録に書く理由）
local function machiWoSuteru(ids: { number }, riyu: string)
	for _, id in ids do
		if dasuOf[id] then
			ObiKanri.rireki(`N- {naOf[id] or "-"} {riyu}`)
		end
		dasuOf[id] = nil
		naOf[id] = nil
	end
end

-- 敵の将の撃破の札が出ているか（消えかけも。戦闘の終わりに限らない）
local function owariAru(): boolean
	return owariSaki ~= nil and owariSaki.aru()
end

-- 戦闘の終わりの撃破の知らせが、帯を使っているか（出ている・待っている）
local function owariChu(): boolean
	return owariAt ~= nil and (ObiJun.uchitoriKazuOf(jotai) > 0 or owariAru())
end

-- 足元の帯を使う画面か（PC もタッチの配置も同じ。帯にできない狭い画面は今までどおり）
function ObiKanri.tsukau(): boolean
	return Ui.obiShiraseShita() ~= nil
end

-- 見えている知らせの枠があるか
function ObiKanri.shiraseAru(): boolean
	return shiraseAru ~= nil and shiraseAru()
end

-- SerifuController だけが呼ぶ。戦闘中の台詞の順番待ちの処理が動いているか（出している・順番を待っている）を返す処理を置く
function ObiKanri.setSerifuChu(miru: () -> boolean)
	serifuChu = miru
end

-- HikeiNoticeController だけが呼ぶ。見えている知らせの枠があるかを返す処理と、記録の書き先、時刻の記録の書き先を置く
function ObiKanri.setShirase(miru: () -> boolean, kiroku: (kiroku: string) -> (), rirekiKaku: (rireki: string) -> ())
	shiraseAru = miru
	kirokuSaki = kiroku
	rirekiSaki = rirekiKaku
	kaku()
end

-- 帯が空いた（台詞も知らせも無くなった）ときに呼ぶ処理を足す
function ObiKanri.onAita(callback: () -> ())
	table.insert(aitaToki, callback)
end

-- 待っている知らせを、ぜんぶ今すぐ出す（帯を使わない配置に変わった）
local function zenbuDasu()
	for _ = 1, 64 do
		local narabi = ObiJun.toridasu(jotai, os.clock())
		if #narabi == 0 then
			break
		end
		for _, id in narabi do
			machiWoDasu(id)
		end
	end
	table.clear(dasuOf)
	table.clear(naOf)
	kaku()
end

-- 待っている知らせの次の 1 件を出す。serifuDemo なら、台詞の順番待ちの処理が動いていても出す（台詞の側がゆずった）。
-- 知らせの枠が出たら true
local function susumeru(serifuDemo: boolean): boolean
	if dashiChu or #jotai.machi == 0 then
		return false
	end
	if not ObiKanri.tsukau() then
		zenbuDasu()
		return false
	end
	if ObiKanri.shiraseAru() or (not serifuDemo and serifuIma()) then
		return false
	end
	local deta = false
	dashiChu = true
	for _ = 1, 16 do
		local narabi, kigire = ObiJun.toridasu(jotai, os.clock())
		machiWoSuteru(kigire, "Kigire")
		if #narabi == 0 then
			break
		end
		for _, id in narabi do
			machiWoDasu(id)
		end
		-- 呼んでも枠が出なかった知らせ（まとめた・ゆずった・もう出さないと決めた）は飛ばして、次を出す
		if ObiKanri.shiraseAru() then
			deta = true
			break
		end
	end
	dashiChu = false
	kaku()
	return deta
end

-- 戦闘の終わりに待っている撃破の知らせの次の 1 件を出す。出ている撃破の知らせが消えてから出し、出ているほかの知らせは
-- 消す。serifuDemo なら、台詞の順番待ちの処理が動いていても出す（戦闘が終わった時と、台詞の側がゆずった時）
local function owariSusumeru(serifuDemo: boolean)
	local at = owariAt
	if not at or dashiChu or ObiJun.uchitoriKazuOf(jotai) == 0 then
		return
	end
	if owariAru() or (not serifuDemo and serifuIma()) then
		return
	end
	dashiChu = true
	for _ = 1, 16 do
		local id, suteta = ObiJun.owariToridasu(jotai, os.clock() - at)
		machiWoSuteru(suteta, "Owari")
		if not id then
			break
		end
		if owariSaki then
			yobu(owariSaki.akeru)
		end
		machiWoDasu(id)
		if owariAru() then
			break
		end
	end
	dashiChu = false
	kaku()
end

-- 知らせを出す。shurui は種類、matome はまとめの鍵（同じ鍵の待っている知らせと一緒に出す。まとめなければ nil。
-- ObiJun.matomeOf）、dasu は枠を作って出す処理、na は確認用の時刻の記録に書く名前（ASCII。省くと種類）。帯を使わない
-- 画面と、帯が空いていて待っている知らせが無いときは、その場で呼ぶ。
-- kiken は、当たりまでの予兆がある自分の近くの発動の知らせ（#287。HikeiNotice の yocho）。待たせずにその場で呼ぶ
-- （台詞を出していれば、並びは帯の上に積まれる。出している台詞は切らない。記録の印は N!）
function ObiKanri.shirase(shurui: ObiJun.Shurui, matome: string?, dasu: () -> (), na: string?, kiken: boolean?)
	local namae = na or shurui
	if kiken and not owariSunda then
		ObiKanri.rireki(`N! {namae}`)
		dasu()
		kaku()
		return
	end
	-- 決着の演出が画面を使い始めた後に届いた敵の将の撃破の知らせは出さない（決着・リザルトの画面の上に重ねない）
	if owariSunda and shurui == "Uchitori" then
		ObiJun.owariKitta(jotai)
		ObiKanri.rireki(`N- {namae} OwariAto`)
		kaku()
		return
	end
	if not ObiKanri.tsukau() then
		ObiKanri.rireki(`N> {namae}`)
		dasu()
		return
	end
	if #jotai.machi == 0 and not dashiChu and ObiJun.dasuOf(serifuIma(), ObiKanri.shiraseAru()) then
		ObiKanri.rireki(`N> {namae}`)
		dasu()
		return
	end
	local id, suteta = ObiJun.ireru(jotai, shurui, matome, os.clock())
	dasuOf[id] = dasu
	naOf[id] = namae
	ObiKanri.rireki(`N+ {namae}`)
	machiWoSuteru(suteta, "Jogen")
	kaku()
end

-- SerifuController だけが呼ぶ。待っている策の成否の札（#472）の待った秒。待っていなければ nil（出している一般の台詞を
-- 切り上げるか。TaihiSerifu.kiriageOf）
function ObiKanri.sakuMachi(): number?
	return ObiJun.sakuMachiOf(jotai, os.clock())
end

-- SerifuController だけが呼ぶ。次の台詞を出す前に、帯を知らせにゆずるか。yusen は次の台詞が一時退避・最終離脱・討ち取りか、
-- sumi はこの台詞の間で、敵の将の撃破の札のほかの知らせにもうゆずったか、uchitori は次の台詞が討ち取りの台詞か
-- （討ち取りの前に出すのは撃破の札だけ。待っている目標の指示も先に出さない。#213 の PM判断 2026-12-02 09:55。
-- ObiJun.warikomuOf）。知らせが出ている（今出した・先に出ていた）なら、
-- 出している台詞の帯を kakusu で隠させて true（呼んだ側は matsu で待ち、帯が空いたらもう一度ここを呼ぶ）。
-- 2 つ目の値は、ゆずった相手が撃破の札のほかか（「1 件だけ先に出す」に数える。待っていた撃破の札を今出した時と、
-- 先に出ていたのが撃破の札の時は false。札が消えた後、呼んだ側がもう一度ここを呼び、ほかの知らせを今までの決まりで決める。
-- 帯が空いていて届いてすぐ出た札の後ろで、同じ撃破で進んだ段の目標の指示が 1 本後ろへずれない）
function ObiKanri.yuzuru(yusen: boolean, sumi: boolean, uchitori: boolean, kakusu: () -> ()): (boolean, boolean)
	if not ObiKanri.tsukau() then
		return false, false
	end
	if ObiKanri.shiraseAru() then
		kakusu()
		return true, not owariAru()
	end
	-- 戦闘の終わりの撃破の知らせが待っていれば、台詞（締め台詞）より先に出す
	if owariAt and ObiJun.uchitoriKazuOf(jotai) > 0 then
		kakusu()
		owariSusumeru(true)
		return true, true
	end
	if #jotai.machi == 0 or not ObiJun.warikomuOf(jotai, os.clock(), yusen, nil, sumi, uchitori) then
		return false, false
	end
	-- 撃破の札が待っていれば、次に取り出すのはその札（ObiJun.SAKI_JUN の先頭）
	local fuda = ObiJun.uchitoriKazuOf(jotai) > 0
	kakusu()
	if susumeru(true) then
		ObiJun.warikonda(jotai)
		kaku()
		return true, not fuda
	end
	return false, false
end

-- SerifuController だけが呼ぶ。次の討ち取りの台詞をどう出すか（#561。ObiJun.uchitoriDashikataOf）。serifuMachi は、台詞の
-- 順番待ちに、倒された将の本人の台詞のほかの台詞が待っているか。帯を使わない画面と、戦闘の終わりの撃破の知らせを出して
-- いる間は今までどおり（Ato）。Kasaneru なら、呼んだ側は札の消えるのを待たずに台詞を出す
function ObiKanri.uchitoriDashikata(serifuMachi: boolean): ObiJun.UchitoriDashikata
	if not ObiKanri.tsukau() or owariAt ~= nil then
		return "Ato"
	end
	-- 帯を 2 本並べられないのは、スマホの小さい画面と、左下の立ち絵の右の細い帯（#515）を置けずに足元の中央の帯を使う画面
	-- （#302「真ん中の帯は 1 本まで」。Ui.obiShiraseChuo が nil）
	local semai = Ui.isSumaho() or Ui.obiShiraseChuo() == nil
	return ObiJun.uchitoriDashikataOf(semai, owariAru(), serifuMachi or #jotai.machi > 0)
end

-- SerifuController だけが呼ぶ。出ている知らせが消えるまで待つ（切らない）。tsuzukeru が false を返したら（順番待ちを
-- 捨てた）待つのをやめる。Config.luau の KaiwaObi 節の SerifuMachiMax 秒を過ぎたら、待つのをやめて台詞を出させる。
-- 戦闘の終わりの撃破の知らせが待っている間も待つ（1 件が消えてから次が出るまでの間に台詞を出さない）。
-- 帯が空いたら true（待つのをやめた・秒数を過ぎたなら false。呼んだ側は、もう一度ゆずるかを決め直さずに台詞を出す）
function ObiKanri.matsu(tsuzukeru: () -> boolean): boolean
	matsuKagiri = os.clock() + Config.KaiwaObi.SerifuMachiMax
	while (ObiKanri.shiraseAru() or owariChu()) and tsuzukeru() and os.clock() < matsuKagiri and ObiKanri.tsukau() do
		-- 台詞の側は帯を隠して待っている。台詞の順番待ちの処理は動いたままなので、戦闘の終わりの撃破の知らせの次の 1 件は
		-- 毎コマの見張りでなくここで出す（見張りは、台詞の順番待ちが動いている間は出さない）
		owariSusumeru(true)
		task.wait()
	end
	return not (ObiKanri.shiraseAru() or owariChu())
end

-- HikeiNoticeController だけが呼ぶ。出ている撃破の札に次の撃破をまとめて、読ませる秒数を数え直した。台詞が待つ秒数の
-- 上限（SerifuMachiMax）も、まとめた時から数え直す（数え直さないと、札が消える前に上限が来て、札の上に台詞が積まれる）。
-- 狭い配置で予兆つきの知らせのために隠していた知らせを戻した時（#316。naibu.kikenKimeru）も同じ
function ObiKanri.nobashita()
	matsuKagiri = math.max(matsuKagiri, os.clock() + Config.KaiwaObi.SerifuMachiMax)
end

-- HikeiNoticeController だけが呼ぶ。残して出す今の段の目標の枠を見せるか（ObiJun.nokoshiOf）。miseteiru は今見せているか、
-- hoka は出ているほかの知らせの数。帯を使わない画面ではいつも true（今までの決まりのまま）。
-- kiken は、当たりまでの予兆がある知らせ（罠・敵の秘計）が出ているか（#302）。スマホの小さい画面（帯を並べられない狭い配置）
-- では、その間は見せている途中でも引っ込める（ObiJun.nokoshiOf の kikenSemai）。広い配置（PC・タブレット）は今までどおり。
-- ほかの急がない知らせ（HikeiNoticeController の naibu.kikenKimeru。#316）と同じ決まり（ObiJun.kikenKakusuOf）
function ObiKanri.nokoshiYoi(miseteiru: boolean, hoka: number, kiken: boolean?): boolean
	if not ObiKanri.tsukau() then
		return true
	end
	local kikenSemai = ObiJun.kikenKakusuOf(Ui.isSumaho(), kiken == true, false)
	-- 待っていた目標の指示を出している途中は、その指示が今の番（台詞の順番待ちが動いていても見せる）
	if dashiChu then
		return ObiJun.nokoshiOf(miseteiru, hoka, false, 0, kikenSemai)
	end
	return ObiJun.nokoshiOf(miseteiru, hoka, serifuIma(), #jotai.machi, kikenSemai)
end

-- 待っている知らせをぜんぶ捨てる（戦闘の出撃メンバーの間から外れた。古い知らせを次の場面へ持ち越さない）
function ObiKanri.suteru()
	machiWoSuteru(ObiJun.suteru(jotai), "Hazure")
	table.clear(dasuOf)
	table.clear(naOf)
	kaku()
end

-- HikeiNoticeController だけが呼ぶ。戦闘の終わりの撃破の知らせを扱わせる処理を置く
function ObiKanri.setOwari(saki: Owari)
	owariSaki = saki
end

-- HikeiNoticeController だけが呼ぶ。戦闘の出撃メンバーの間から外れた。ketchaku は決着で外れたか（今のフェーズが決着の
-- 演出）。決着のほか（イベントシーン・帰還・待機）は、今までどおり待っている知らせをぜんぶ捨てる。決着なら、待っている
-- 敵の将の撃破の知らせだけを残して短く出し始め、出ている撃破の知らせも短くする
function ObiKanri.owari(ketchaku: boolean)
	if not ketchaku then
		ObiKanri.suteru()
		return
	end
	machiWoSuteru(ObiJun.owari(jotai), "Owari")
	owariAt = os.clock()
	owariSunda = false
	local saki = owariSaki
	if saki then
		yobu(function()
			saki.chijimeru(Config.KaiwaObi.OwariUchitoriByo)
		end)
	end
	owariSusumeru(true)
	kaku()
end

-- 戦闘の終わりの撃破の知らせを出してよい間なら、1 件を出しておく秒数（OwariUchitoriByo）。ほかは nil（ふだんの秒数）
function ObiKanri.owariByo(): number?
	return if owariAt then Config.KaiwaObi.OwariUchitoriByo else nil
end

-- 決着の演出が画面を使う（勝敗の表示・勝利の会話の最初の台詞・決着の演出を抜けた）。出ている撃破の知らせを枠ごと消し、
-- 待っている撃破の知らせを捨てて、戦闘の終わりの撃破の知らせを閉じる。開いていなければ何もしない
function ObiKanri.owariShimeru()
	if not owariAt then
		return
	end
	owariAt = nil
	owariSunda = true
	machiWoSuteru(ObiJun.owariKiru(jotai), "Owari")
	if owariSaki then
		yobu(owariSaki.kesu)
	end
	kaku()
end

-- KetchakuController だけが呼ぶ。勝敗の表示の前に、戦闘の終わりの撃破の知らせを出し切るのを待ってから閉じる
-- （ObiJun.owariMatsuOf。戦闘の終わりから OwariMachiMax 秒まで）。tsuzukeru が false を返したら（決着の演出を抜けた）
-- 待つのをやめる（閉じるのは呼んだ側の片付け）
function ObiKanri.owariMatsu(tsuzukeru: () -> boolean)
	while tsuzukeru() do
		local at = owariAt
		if not at or not ObiJun.owariMatsuOf(os.clock() - at, owariAru(), ObiJun.uchitoriKazuOf(jotai)) then
			ObiKanri.owariShimeru()
			return
		end
		task.wait()
	end
end

-- HikeiNoticeController だけが呼ぶ。戦闘の出撃メンバーの間へ入った。戦闘の終わりの撃破の知らせを閉じて、届いた撃破の
-- 知らせをまた出す
function ObiKanri.hairu()
	ObiKanri.owariShimeru()
	owariSunda = false
end

-- 毎コマ、帯が空いていれば待っている知らせの次の 1 件を出す。帯が空いた（台詞も知らせも無くなった）コマに、置かれた処理を呼ぶ。
-- 戦闘の終わりの撃破の知らせを出してよい間は、待っている撃破の知らせを先に出し、OwariMachiMax 秒を過ぎたら閉じる
RunService.Heartbeat:Connect(function()
	local at = owariAt
	if at and os.clock() - at >= Config.KaiwaObi.OwariMachiMax then
		ObiKanri.owariShimeru()
	elseif at and ObiJun.uchitoriKazuOf(jotai) > 0 then
		owariSusumeru(false)
	elseif #jotai.machi > 0 then
		susumeru(false)
	end
	local aki = not serifuIma() and not ObiKanri.shiraseAru()
	if aki and not maeAki then
		for _, callback in aitaToki do
			task.spawn(callback)
		end
	end
	maeAki = aki
end)

return ObiKanri
