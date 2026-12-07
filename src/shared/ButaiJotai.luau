--!strict
-- 部隊の状態（進軍・交戦・待機）と苦戦の判断、部隊の表示名、ミニマップの部隊の詳細に出す文（#119）。Roblox の API は使わない。
-- 判断はサーバーの ButaiService が部隊ごとに行い、結果を部隊の Attribute で複製する。描くのはクライアントの MinimapController。
-- 苦戦の割合と、交戦終了の札を出す秒数は Config.luau の Minimap 節にある。
--
-- - 状態は、交戦の相手がいれば交戦、目的地へ進めるなら進軍、どちらでもなければ待機。
--   交戦中の敵の手前で待っている部隊は、目的地があっても待機（交戦の順番待ち）にする
-- - 苦戦は、交戦中で、兵数が苦戦の基準の KusenRate 以下のとき（ちょうどその割合を含む）。待機と進軍では、
--   兵数がどれだけ減っていても苦戦にしない（立ち止まっただけでは苦戦と呼ばない）
-- - 苦戦の基準は、交戦を始めたときの兵数。同じ相手との交戦の間は変えず、相手が替わったら替わったときの兵数で取り直す。
--   交戦を終えたら基準を捨てる（苦戦も解ける）。交戦の途中で補充されて兵数が割合を超えたときも苦戦を解く
-- - 交戦が終わってから KosenOwariTime 秒は、詳細に「交戦終了」の札を出す（交戦をまた始めたら出さない）。
--   苦戦の札は交戦終了の札より先に出す
-- - 表示名は、率いる上忍がいれば上忍の名前（「の部隊」を付けない。#119 の PM判断 2026-10-29 本人の表示文言の感想）、伏兵部隊は「伏兵部隊」、拠点の守備の部隊は「{拠点の名前}の守備」、
--   将のもとへ走る増援の部隊は「{上忍の名前}の増援」（zoenNameOf。#181 の PM判断 2026-10-23 00:38）、どれでもなければ部隊 ID。部隊を足したときに決め、率いる上忍が倒れても変えない。上忍の名前は、上忍のデータと同じ
--   戦場の名前（Characters.senjoNameOf。「カルマ」「上忍3」。#119 の PM判断 2026-11-04 12:27）で、
--   交戦の相手と迎え撃つ相手の名前（2行目）もこの表示名で書く
-- - 詳細の1段は見ている対象1つの2〜3行（並べ方と字の大きさは ShosaiWaku.luau）。1行目は見ている対象の印「◆」（ミニマップの輪の上と
--   ワールドの対象の上と同じ印。CHUMOKU_MARK）と部隊名と札、2行目は状態（進軍は行き先、迎え撃ちは相手、交戦は相手、待機は理由）、
--   3行目は「兵力 N」と士気。「注目中」の見出しと所在の行は出さない（#119・#182 の PM判断 10/21 06:57。見ている対象は印と輪で示し、
--   対象の名前は1度だけ書く）。2行目が名前と同じことしか言わないとき（拠点の守備の部隊が担当の拠点を守っているだけ）は、
--   2行目を出さない（jotai が nil）
-- - 兵力は全兵力の数1つ（#119 の PM判断 2026-10-22 15:54。本人の軍団情報の表示の感想）。見ている部隊・上忍が属する軍団の
--   残兵力（Configuration の GundanZanheiryoku。GundanService が Gundan.zanheiryokuOf の値を複製する。同じ軍団のすべての部隊
--   （伏兵部隊も）の兵数と予備兵の合計）をそのまま出し、部隊の兵数と予備兵を足して作らない（別の部隊を取りこぼすので）。
--   見える下忍の個体と予備兵を重ねて足さない。補充・再編・伏兵の出し入れで部隊と予備兵の配分だけが変わっても数は変わらず、
--   実際の損耗で減る。帳簿の無い戦い（窓口の AddButai の部隊など、軍団の Attribute が無い）では部隊の兵数を出す。
--   交戦を始めたときからの兵数の変化（「25→25」）・相手の兵数・予備兵の数・上忍の体力と「低下」と体力による字の色は出さない
--   （予備兵の数は隠すが、「再出撃不可」などの実際の状態は2行目と札に残す）
-- - 待機と移動の理由は、サーバーの実際の判断（部隊と、部隊を失った上忍の Attribute の Riyu。#102・#119）の文で書く。
--   動きの理由（IDOU。攻略・救援・帰還・再接続・撤退・突破・合流・奪回・護衛）の進軍は「{理由} → {目指す拠点}」（目指す拠点は
--   Mokuhyo、無ければ次に向かう Ikisaki。護衛 #346 は守る攻城兵器の名前で「護衛 → 衝車」）。着いた後も中で同じ目的を続ける動きの理由（NAKA_TSUZUKE。相手の拠点を攻める攻略・
--   再接続・突破・奪回と、救援が要る自分の軍の拠点を救う救援）は、目指す拠点の中にとどまる待機も、向かう間と同じ「{理由} → {拠点}」
--   と書く（#102 の PM判断 2026-10-28 11:45「敵拠点内で実際に攻略を続ける場合は詳細を『攻略 → {拠点}』に揃える」、救援は 13:45 の4
--   「救援対象の自軍拠点内で救援の目的を継続している間は『救援 → 拠点』に揃えます」。前は奪回（09:45 の1。その前は「守備（{拠点}）」）
--   のほかは「待機」。部隊を失った上忍は前から「攻略 → {拠点}」「救援 → {拠点}」など）。救援が終わった後の待機は、判断が替えた
--   守備・帰還などの理由で書く（救援と書かない）。待つ理由（TAIKI）のうち、
--   それ自体が待つ様子の語（交戦の順番待ち・潜伏中・停止中・選び直し中）はその語だけ、ほか（戦力不足・帰り道なし・行き先が危険）は「待機（{理由}）」と書き、「待機」を重ねない。
--   守備は守る拠点を添えて「守備（{拠点}）」（目指す拠点が無い拠点の守備の部隊は担当の拠点）。知らないコードと理由の無い
--   待機は今までどおり（「進軍 → {行き先}」「待機」）。兵站の「孤立」、交戦の「苦戦」とは別に書く
--   （回復の処理は無いので「回復待ち」とは書かない）
-- - 部隊を失って生き残った味方の上忍の詳細（joninShosaiOf）は、印と上忍の名前・動き・兵力と「部隊なし」の3行（上忍の体力は
--   出さない）。理由の無い待機は「待機」だけ（3行目の「部隊なし」を2行目で繰り返さない）。動き（上忍の Attribute の Jotai）の
--   コードは、サーバーが理由のコードから joninJotaiCodeOf で決める
-- - 軍団の帳簿（#181）が有効な戦闘では、部隊と上忍の Configuration の Attribute（Gundan・GundanYobihei・GundanZanheiryoku・
--   GundanJotai・GundanRiyu・GundanChudan・GundanSaki）から、兵力の行に軍団の残兵力を出し、健在でない軍団の状態
--   （帰還・帰還不能・再編中・防備・再編中断・退避中（再起待ち）・退場）を名前の行の札に出す（#119・#182）。札は、上忍と上忍が
--   率いる部隊にはどの状態も出し、上忍の率いない部隊（上忍の撃破の後に残った部隊・伏兵部隊）には上忍の状態（退避中・退場）だけを
--   出す（その部隊の動きでない帰還や再編を札にしない）。上忍の撃破の後に残った部隊の2行目は、上忍が再起待ちなら上忍の軍団の
--   実際の状態で「再出撃待ち」（再起先が無くて待つなら「再出撃待ち（{理由}）」）、予備兵が無ければ「再出撃不可」と書く
--   （#181 の PM判断 2026-10-21 20:14。画面では再起を本人の言葉の「再出撃」と書き、戻れない上忍を
--   戻るように見せない。交戦・交戦の順番待ち・潜伏・停止中を先に出し、その間は札の「退避中」で上忍の不在を示す）。
--   上忍と上忍が率いる部隊の2行目は、再編中なら「再編中（{再編先}）」、
--   再編中断なら「{中断の理由} → {選び直した先}」か、向かえる先が無ければ「{中断の理由}・{待つ理由}」と、内部の差し替えの語でなく
--   実際の状態で書く（交戦・交戦の順番待ち・挑発・停止中を先に出す）。2行目がもう同じ状態を書き出しているとき（「再編中（門前）」
--   「再編 → 門前」「防備（門前）」）は、札を出さずに同じ状態を2度書かない（#182 の PM判断 10/21 06:57）。
--   画面上部の両軍の総兵力とは別の行と言葉で読み分ける。苦戦と交戦終了の札があれば、そちらを先に出す。帳簿の無い戦いでは今までどおり
-- - 軍団の様子は、別々のサービスが別々の Configuration に書くので、届く順が前後する（#181 の 10/21 の PM判断）。
--   次が食い違っている間は、軍団の状態を札にも2行目にも使わない（兵力の行の軍団の残兵力は残す）
--   - 部隊: 倒れていない上忍に率いられているか（部隊の Jonin と上忍の体力）と、軍団が率いる部隊（GundanButai）がこの部隊か。
--     上忍が率いる部隊の理由（Riyu）と軍団の状態（再編中は Saihen、再編中断は SaihenChudan か停止中の Teishi。交戦の順番待ちの
--     Junban は理由を上書きするので照らさない）
--   - 部隊を失った上忍: 上忍の側（Butai が無く、体力が残る）と軍団の側（率いる部隊が無く、健在・再起待ち・退場でない）
--   軍団の状態から決まる部隊の理由（Saihen・SaihenChudan）も、上忍が率いる部隊で、照らした軍団が同じ状態のときだけ使う。
--   再編を終えた後・上忍の撃破の後・帳簿の無い戦いで、古い理由や古い再編先から「再編中」「再編 → …」と書かない。
--   差し替えを外して次の判断を待つ部隊（Erabinaoshi）は「選び直し中」（動いていれば今の進軍のまま）
-- - 詳細は上段に味方軍、下段に敵軍の武将の2段（#119 の PM判断 2026-10-23 20:01・21:14。対象の選び方は ChumokuNidan.luau）で、
--   敵軍の部隊と部隊を失った上忍も同じ書き方（名前・必要な実際の状態・軍団の残兵力の数1つ・士気）にする。予備兵の内訳・
--   部隊の兵数・上忍の体力は敵軍にも出さない。拠点は段に出さない（21:14 の PM判断で、前の拠点の段の詳細を外した）
-- - 首領の詳細（shuryoShosaiOf）は、印と首領の名前、兵力（首領の軍団の残兵力。本陣の守備と予備兵）と士気（首領の士気は
--   軍全体の士気）の2行。首領は本陣にとどまるので、2行目（状態）は名前と同じことしか言わず、出さない
-- - Attribute から詳細の様子を読むのも、ここで行う（shosaiInputOf・joninShosaiInputOf・shuryoShosaiInputOf・gundanInputOf。
--   MinimapController と検査が同じ読み方をする）

local Config = require("./Config")
local Moji = require("./Moji")

export type Params = Config.MinimapSection

export type Jotai = "Shingun" | "Kosen" | "Taiki"

-- 苦戦の基準。今の交戦の相手の部隊 ID と、その相手との交戦を始めたときの兵数
export type Kijun = {
	aite: string,
	heisu: number,
}

-- 詳細に出す部隊の様子。名前はどれも表示名
export type ShosaiInput = {
	-- 部隊 ID（軍団が率いる部隊と照らす）。省くと照らせないので、上忍に率いられていれば軍団の状態を使わない
	id: string?,
	name: string,
	jotai: Jotai,
	-- 交戦中の敵の手前で待っているか
	junban: boolean,
	-- 潜んでいる伏兵部隊か
	fukuhei: boolean,
	-- 行き先（向かっている拠点の名前か、迎え撃ちに向かう相手の部隊の名前）。無ければ nil
	ikisaki: string?,
	-- 行き先が迎え撃つ相手の部隊か
	geigeki: boolean,
	-- 交戦の相手の部隊の名前。交戦していなければ nil
	aite: string?,
	-- 部隊の兵数（帳簿の無い戦いの兵力）
	heisu: number,
	kusen: boolean,
	-- 交戦終了の札を出す間か（isOwari）
	owari: boolean,
	shiki: number,
	-- 率いる上忍の体力（倒れていない上忍に率いられているかを見る。詳細には出さない）。率いる上忍がいなければ nil
	joninHealth: number?,
	-- サーバーが書いた待機・移動の実理由のコード（IDOU・TAIKI のキー）と、判断が目指す拠点の名前。無ければ nil
	riyu: string?,
	mokuhyo: string?,
	-- 部隊が属する軍団の様子（帳簿が有効な戦闘だけ）。無ければ nil
	gundan: GundanInput?,
}

-- 軍団（#181 の帳簿）の様子。帳簿が有効な戦闘で、部隊か上忍の Configuration に Gundan があるときだけ
export type GundanInput = {
	-- 軍団の予備兵（詳細には数を出さない）
	yobihei: number,
	-- 軍団の残兵力（GundanZanheiryoku。現在兵と予備兵の合計）。兵力の行に出す。届いていなければ nil
	zanheiryoku: number?,
	-- 軍団の状態のコード（Gundan.luau の Jotai。Kenzai・Zoen・Kikan・KikanFuno・Saihen・Totsugeki・SaihenChudan・Saikimachi・Taijo）。無ければ nil
	jotai: string?,
	-- 軍団の理由のコード（帰還不能・再編中断で向かえる先が無い・再起待ちで再起できない理由。Gundan.luau の Reason）。無ければ nil
	riyu: string?,
	-- 再編中断の理由のコード（Soshitsu・Koritsu・Kiken・NoRoute）。無ければ nil
	chudan: string?,
	-- 再編先の拠点の名前。無ければ nil
	saki: string?,
	-- 軍団の上忍が率いる部隊 ID（GundanButai。帳簿の側のつながり）。率いていなければ nil
	butai: string?,
}

-- 名前の行の札の種類。苦戦・交戦終了・軍団の状態
export type FudaKind = "Kusen" | "Owari" | "Gundan"

-- 部隊を失って生き残った味方の上忍の詳細に出す様子（#119・#102）
export type JoninShosaiInput = {
	name: string,
	-- 上忍の Attribute の率いる部隊 ID（Butai。上忍の側のつながり）。部隊を失っていれば nil
	butai: string?,
	-- サーバーが上忍の Attribute に書いた、部隊を失った後の動きのコード（Gouryu・Bobi・Chohatsu・Taiki と単騎の動き。
	-- joninJotaiCodeOf）・理由のコード（TAIKI のキー）・行き先の名前。
	-- 無ければ nil
	jotai: string?,
	riyu: string?,
	ikisaki: string?,
	-- 上忍の体力（倒れていないかと、軍団の様子が食い違っていないかを見る。詳細には出さない）
	health: number,
	-- 上忍の軍団の様子（帳簿が有効な戦闘だけ）。無ければ nil
	gundan: GundanInput?,
}

-- 首領の詳細に出す様子（#119 の PM判断 2026-10-23 21:14。武将とその軍団を2段に出す）
export type ShuryoShosaiInput = {
	name: string,
	-- 首領の士気（軍全体の士気。ReplicatedStorage.Shiki の軍の Attribute）。届いていなければ nil
	shiki: number?,
	-- 首領の軍団の様子（帳簿が有効な戦闘だけ）。無ければ nil
	gundan: GundanInput?,
}

-- 詳細の行（並べ方は ShosaiWaku.kumiOf）
export type Shosai = {
	-- 1行目。見ている対象の印と部隊名（「◆ 上忍3」。部隊を失った上忍も上忍の名前の「◆ 上忍3」）と、札（苦戦・交戦終了・
	-- 軍団の状態。無ければ nil）と札の種類
	name: string,
	fuda: string?,
	fudaKind: FudaKind?,
	-- 2行目。状態と、行き先か交戦の相手か待つ理由。1行目の名前と同じことしか言わない（拠点の守備の部隊が担当の拠点を
	-- 守っているだけ）なら nil（行を出さない）
	jotai: string?,
	-- 3行目の左。兵力（「兵力 90」。軍団の残兵力）
	heisu: string,
	-- 3行目の右。士気（部隊を失った上忍は「部隊なし」）
	shiki: string,
	-- 2行目が待機か（部隊を失った上忍が動いていないか。詳細の字の色は待機でも変えない。#182 の HUD 監査の 16）
	taiki: boolean?,
}

local ButaiJotai = {}

ButaiJotai.jotaiList = { "Shingun", "Kosen", "Taiki" } :: { Jotai }

-- 見ている対象の印（#119）。詳細の1行目の頭と、ミニマップの輪の上と、ワールドの対象の上に同じ字を出し、色だけに頼らずに
-- 対応させる（「注目中」の文字では示さない）
ButaiJotai.CHUMOKU_MARK = "◆"

-- 文は文字の表（MojiHyoHud の Minimap.Shosai.*）にあり、読むたびに今の言語で引く（#392）。コードの表（GUNDAN_JOTAI など）は
-- Moji.hyoOf の表で、引き方は今までと同じ（`hyo[code]`・`for code, bun in hyo do`）

-- 札の文
function ButaiJotai.kusenText(): string
	return Moji.get("Minimap.Shosai.Fuda.Kusen")
end
function ButaiJotai.owariText(): string
	return Moji.get("Minimap.Shosai.Fuda.Owari")
end

-- 部隊の表示名の文のキー。拠点の守備の部隊（「{拠点の名前}の守備」）、将のもとへ走る増援の部隊（「{上忍の名前}の増援」。#181 の
-- PM判断 2026-10-23 00:38）、付いてくる人物の部隊（#159。「令の隊」）、伏兵部隊
local NAME_KEY = {
	Shubi = "Minimap.Shosai.ButaiName.Shubi",
	Zoen = "Minimap.Shosai.ButaiName.Zoen",
	Goei = "Minimap.Shosai.ButaiName.Goei",
	Fukuhei = "Minimap.Shosai.ButaiName.Fukuhei",
}

-- 軍団の状態のコードの札の文（CONTEXT.md の「軍団と兵の数」、Gundan.luau の状態）。健在（Kenzai）は札を出さない。
-- 率いる部隊を失ったが予備兵か合流中の増援がある上忍（増援 Zoen。#181 の PM判断 2026-10-23 00:38）も札を出さない（補充へ帰らずに
-- 今の方針で戦い続け、数秒で増援が合流する。2行目は動きの理由、3行目は「部隊なし」）
ButaiJotai.GUNDAN_JOTAI = Moji.hyoOf({
	Kikan = "Minimap.Shosai.Fuda.Gundan.Kikan",
	KikanFuno = "Minimap.Shosai.Fuda.Gundan.KikanFuno",
	Saihen = "Minimap.Shosai.Fuda.Gundan.Saihen",
	Bobi = "Minimap.Shosai.Fuda.Gundan.Bobi",
	-- 率いる兵も予備兵も無く、補充を待たずに相手へ進んで戦う上忍（#181 の PM判断 2026-10-22 18:42。2行目は動きの理由
	-- 「攻略 → {拠点}」など）。前の防備（Bobi）の代わりに帳簿が使う
	Totsugeki = "Minimap.Shosai.Fuda.Gundan.Totsugeki",
	SaihenChudan = "Minimap.Shosai.Fuda.Gundan.SaihenChudan",
	-- 再起待ち。上忍の撃破の後に残った部隊に、上忍がいないことを出す（戻るかは2行目の「再出撃待ち」「再出撃不可」で書く。
	-- 日本語の札は幅 64 に入る4字まで）
	Saikimachi = "Minimap.Shosai.Fuda.Gundan.Saikimachi",
	Taijo = "Minimap.Shosai.Fuda.Gundan.Taijo",
}) :: { [string]: string }

-- 上忍の率いない部隊（上忍の撃破の後に残った部隊・伏兵部隊）にも札を出す、上忍の状態のコード
local LEADER_JOTAI = { Saikimachi = true, Taijo = true }

-- 再編中断の理由のコードの文（Gundan.luau の Reason のうち、再編中断の理由になるもの）
ButaiJotai.CHUDAN = Moji.hyoOf({
	Soshitsu = "Minimap.Shosai.Chudan.Soshitsu",
	Koritsu = "Minimap.Shosai.Chudan.Koritsu",
	Kiken = "Minimap.Shosai.Chudan.Kiken",
	NoRoute = "Minimap.Shosai.Chudan.NoRoute",
}) :: { [string]: string }

-- 軍団の待つ理由のコードの文（再編中断で向かえる先が無いとき。Gundan.luau の Reason）
ButaiJotai.GUNDAN_RIYU = Moji.hyoOf({
	NoCandidate = "Minimap.Shosai.GundanRiyu.NoCandidate",
	Kiken = "Minimap.Shosai.GundanRiyu.Kiken",
	NoRoute = "Minimap.Shosai.GundanRiyu.NoRoute",
	NoYobihei = "Minimap.Shosai.GundanRiyu.NoYobihei",
}) :: { [string]: string }

-- 再編の2行目の文は「再編中」「再編中（{再編先}）」（再編先にとどまって立て直している間）と「再編」「再編 → {再編先}」（再編先へ
-- 動いている間）。再編中断で、向かう先をまだ選んでいない間（方針の判断の間隔まで）は「選び直し中」
function ButaiJotai.erabinaoshiText(): string
	return Moji.get("Minimap.Shosai.Taiki.Erabinaoshi")
end
-- 上忍の撃破の後に残った部隊の2行目の、上忍の再起待ちの文（#181 の PM判断 2026-10-21 20:14。画面では再起を「再出撃」と書く）。
-- 予備兵が無くて再起できないときは「再出撃不可」
function ButaiJotai.saishutsugekiMachiText(): string
	return Moji.get("Minimap.Shosai.Jotai.SaishutsugekiMachi")
end
function ButaiJotai.saishutsugekiFukaText(): string
	return Moji.get("Minimap.Shosai.Jotai.SaishutsugekiFuka")
end

-- 部隊を失った上忍の3行目の右の文（3行目の左は兵力の文「兵力 90」）
function ButaiJotai.butaiNashiText(): string
	return Moji.get("Minimap.Shosai.Heisu.ButaiNashi")
end

-- 行き先へ動く実理由のコードの文（サーバーが部隊の Riyu と、部隊を失った上忍の Jotai に書く。#102・#119）。
-- 進軍の詳細を「{文} → {目指す拠点}」と書く。迎え撃ち（Geigeki）は相手の部隊へ向かう今までの「迎撃 → {相手}」のまま、
-- 目的地の差し替え（Sashikae）は「進軍 → {行き先}」のまま
ButaiJotai.IDOU = Moji.hyoOf({
	Koryaku = "Minimap.Shosai.Idou.Koryaku",
	Kyuen = "Minimap.Shosai.Idou.Kyuen",
	Kikan = "Minimap.Shosai.Idou.Kikan",
	Saisetsuzoku = "Minimap.Shosai.Idou.Saisetsuzoku",
	Tettai = "Minimap.Shosai.Idou.Tettai",
	Toppa = "Minimap.Shosai.Idou.Toppa",
	Gouryu = "Minimap.Shosai.Idou.Gouryu",
	-- 防衛・救援の部隊が、相手の軍に取られた担当の拠点を取り返す（#102 の PM判断 2026-10-28 09:45 の1。前は「帰還 → {拠点}」で
	-- 向かい、中で「守備（{拠点}）」と出た）
	Dakkai = "Minimap.Shosai.Idou.Dakkai",
	-- 守られている攻城兵器のそばへ向かうか、そばにとどまる（#346。目指す先の名前は兵器の名前で「護衛 → 衝車」。前は
	-- 「守備」で、進む間は「進軍」）
	Goei = "Minimap.Shosai.Idou.Goei",
}) :: { [string]: string }
-- 動きの理由のうち、目指す拠点に着いた後も中で同じ目的を続ける理由（Hoshin.luau の Riyu。判断は着いた後も同じ理由と拠点のまま）。
-- 相手の拠点を攻める攻略・再接続・突破・奪回と、救援が要る自分の軍の拠点を救う救援と、攻城兵器のそばにとどまる護衛
-- （#346。目指す先は兵器の名前）。目指す拠点の中にとどまる待機も
-- 「{理由} → {拠点}」と書く（#102 の PM判断 2026-10-28 11:45、救援は 13:45 の4。部隊を失った上忍の2行目と同じ。前は奪回のほかは
-- 「待機」と出た）。救援が終われば判断が守備・帰還などに替わるので、救援の終わった後の待機は救援と書かない
local NAKA_TSUZUKE = {
	Koryaku = true,
	Saisetsuzoku = true,
	Toppa = true,
	Dakkai = true,
	Kyuen = true,
	Goei = true,
} :: { [string]: boolean }
-- 迎え撃ちの2行目は「迎撃 → {相手}」。迎え撃ちに向かう部隊と、増援を待つ防衛の上忍の迎え撃ち（#181）に使う

-- 部隊を失った上忍の動きのコード（上忍の Attribute の Jotai）に、理由のコードをそのまま使う単騎の動き（#181。HoshinService が
-- 単騎の判断の理由を渡す）。攻略・迎え撃ち・救援・再接続・突破・撤退・帰還・奪回。迎え撃ちと救援は、増援を待つ防衛・救援の上忍
-- （#181 の PM判断 2026-10-23 00:38 の続き。前は Taiki になり「待機」と出た）。奪回は、担当の拠点を取られた増援を待つ防衛・救援の
-- 上忍（#102 の PM判断 2026-10-28 09:45 の1。前は取られた拠点の中で守備になり「守備」と出た）
local TANKI_IDOU = {
	Koryaku = true,
	Geigeki = true,
	Kyuen = true,
	Saisetsuzoku = true,
	Toppa = true,
	Tettai = true,
	Kikan = true,
	Dakkai = true,
} :: { [string]: boolean }

-- 待つ実理由のコードの文（サーバーが部隊と、部隊を失った上忍の Riyu に書く）。待機の詳細を、それ自体が待つ様子の語
-- （TAIKI_TANDOKU）はその語だけ、ほかは「待機（{文}）」と書く。守備は守る拠点を添える（shubiText）
ButaiJotai.TAIKI = Moji.hyoOf({
	Shubi = "Minimap.Shosai.Taiki.Shubi",
	Junban = "Minimap.Shosai.Taiki.Junban",
	Senpuku = "Minimap.Shosai.Taiki.Senpuku",
	Senryoku = "Minimap.Shosai.Taiki.Senryoku",
	KeiroNashi = "Minimap.Shosai.Taiki.KeiroNashi",
	Kiken = "Minimap.Shosai.Taiki.Kiken",
	Teishi = "Minimap.Shosai.Taiki.Teishi",
	Erabinaoshi = "Minimap.Shosai.Taiki.Erabinaoshi",
}) :: { [string]: string }

-- 待つ理由のうち、それ自体が待つ様子の語（守備・順番待ち・潜伏・停止・選び直し）。「待機（交戦の順番待ち）」と待つことを
-- 2度書かない
local TAIKI_TANDOKU = {
	Shubi = true,
	Junban = true,
	Senpuku = true,
	Teishi = true,
	Erabinaoshi = true,
} :: { [string]: boolean }

-- 2行目がもう軍団の状態を書いているとき（「再編中（門前）」「再編 → 門前」「防備（門前）」、中断の理由の無い
-- 「再編中断 → 竹林」、上忍の撃破の後に残った部隊の「再出撃待ち」「再出撃不可」）は、名前の行に同じ状態の札を出さない。
-- 2行目を書いた関数が、書いた軍団の状態のコード（Dougi）を一緒に返し、札の状態と同じなら札を出さない（文の書き出しでは
-- 比べない。言語で文が変わる。#392）
type Dougi = string?

-- 軍団の状態から決まる部隊の理由（サーバーが上忍の率いる部隊に書く）と、その軍団の状態。照らして合うときだけ使う
local GUNDAN_RIYU_JOTAI = { Saihen = "Saihen", SaihenChudan = "SaihenChudan" } :: { [string]: string }

-- 上忍が率いる部隊の、軍団の状態ごとに合う理由。再編中は再編（Saihen）、再編中断は再編中断（SaihenChudan）か判断の停止中
-- （Teishi）。交戦の順番待ち（Junban）は理由を上書きするので照らさない
local JOTAI_RIYU = {
	Saihen = { Saihen = true, Junban = true },
	SaihenChudan = { SaihenChudan = true, Teishi = true, Junban = true },
} :: { [string]: { [string]: boolean } }

-- 部隊の状態。kosen は交戦の相手がいるか、junban は交戦中の敵の手前で待っているか、mokutekichi は目的地があるか
function ButaiJotai.jotaiOf(kosen: boolean, junban: boolean, mokutekichi: boolean): Jotai
	if kosen then
		return "Kosen"
	elseif mokutekichi and not junban then
		return "Shingun"
	end
	return "Taiki"
end

-- 部隊を失った上忍の動きのコード（上忍の Attribute の Jotai。JoninService が書き、joninShosaiOf が読む）。riyu は上忍の理由
-- （HoshinService が書いた理由か、挑発で誘い出されている間の Chohatsu）。合流・防備・挑発と単騎の動き（TANKI_IDOU）はそのコード、
-- ほか（理由の無い待機・守備・経路なし・危険・停止中）はその場で待つ Taiki
function ButaiJotai.joninJotaiCodeOf(riyu: string?): string
	if riyu == "Gouryu" or riyu == "Bobi" or riyu == "Chohatsu" or (riyu ~= nil and TANKI_IDOU[riyu]) then
		return riyu :: string
	end
	return "Taiki"
end

-- 苦戦の基準を決め直す。aite は今の交戦の相手の部隊 ID（交戦していなければ nil）、heisu は今の兵数。
-- 交戦していなければ nil、相手が替わったか初めて交戦したなら今の兵数で取り直し、同じ相手なら kijun のまま返す
function ButaiJotai.updateKijun(kijun: Kijun?, aite: string?, heisu: number): Kijun?
	if aite == nil then
		return nil
	end
	if kijun == nil or kijun.aite ~= aite then
		return { aite = aite, heisu = heisu }
	end
	return kijun
end

-- 苦戦になる兵数の上限。兵数がこれ以下なら苦戦
function ButaiJotai.kusenLine(kijun: number, params: Params?): number
	local p = params or Config.Minimap
	return math.floor(kijun * p.KusenRate)
end

-- 苦戦か。交戦中で、兵数が苦戦の基準 kijun の KusenRate 以下のとき
function ButaiJotai.isKusen(jotai: Jotai, heisu: number, kijun: number?, params: Params?): boolean
	if jotai ~= "Kosen" or kijun == nil or kijun <= 0 then
		return false
	end
	return heisu <= ButaiJotai.kusenLine(kijun, params)
end

-- 交戦終了の札を出すか。owariAt は最後の交戦が終わった時刻、now は今の時刻（同じ時計の秒）
function ButaiJotai.isOwari(jotai: Jotai, owariAt: number?, now: number, params: Params?): boolean
	local p = params or Config.Minimap
	if jotai == "Kosen" or owariAt == nil then
		return false
	end
	return now - owariAt <= p.KosenOwariTime
end

-- 部隊の表示名（今の言語）。joninName は率いる上忍の名前（戦場の名前。Characters.senjoNameOf）、fukuhei は伏兵部隊か、
-- shubiKyoten は拠点の守備の部隊ならその拠点の名前
function ButaiJotai.nameOf(id: string, joninName: string?, fukuhei: boolean, shubiKyoten: string?): string
	return Moji.toku(ButaiJotai.nameFugoOf(id, joninName, fukuhei, shubiKyoten))
end

-- nameOf と同じ組み立ての符号（サーバーが Attribute で送り、クライアントが Moji.toku で今の言語の名前にする。#392）。
-- joninName・shubiKyoten は符号（Characters.senjoFugoOf・Haichi.kyotenFugoOf）でも名前でもよい
function ButaiJotai.nameFugoOf(id: string, joninName: string?, fukuhei: boolean, shubiKyoten: string?): string
	if joninName then
		return joninName
	elseif fukuhei then
		return Moji.fugo(NAME_KEY.Fukuhei)
	elseif shubiKyoten then
		return Moji.fugo(NAME_KEY.Shubi, { kyoten = shubiKyoten })
	end
	return id
end

-- 将のもとへ走る増援の部隊（#181 の PM判断 2026-10-23 00:38）の表示名（「上忍1の増援」）。joninName は合流する上忍の名前
function ButaiJotai.zoenNameOf(joninName: string): string
	return Moji.toku(ButaiJotai.zoenNameFugoOf(joninName))
end

-- zoenNameOf と同じ組み立ての符号（サーバーが送る。#392）
function ButaiJotai.zoenNameFugoOf(joninName: string): string
	return Moji.fugo(NAME_KEY.Zoen, { jonin = joninName })
end

-- 付いてくる人物の部隊（#159 の PM判断 2026-11-21 18:58）の表示名（「令の隊」）。hitoName は人物の表示名
function ButaiJotai.goeiNameOf(hitoName: string): string
	return Moji.toku(ButaiJotai.goeiNameFugoOf(hitoName))
end

-- goeiNameOf と同じ組み立ての符号（サーバーが送る。#392）
function ButaiJotai.goeiNameFugoOf(hitoName: string): string
	return Moji.fugo(NAME_KEY.Goei, { jonin = hitoName })
end

-- 表示名（今の言語に解いた文）が拠点の守備の部隊のもの（nameOf の「{拠点の名前}の守備」）なら、その拠点の名前。ほかの表示名は
-- nil。文字の表の守備の部隊の名前の文から、拠点の名前の前と後ろの文を読んで照らす（言語で分けない）
function ButaiJotai.shubiKyotenOf(name: string): string?
	-- 差込を渡さずに引くと {kyoten} が残る
	local mae, ato = string.match(Moji.get(NAME_KEY.Shubi), "^(.-){kyoten}(.*)$")
	if not mae or not ato or #name <= #mae + #ato then
		return nil
	end
	if string.sub(name, 1, #mae) ~= mae or string.sub(name, #name - #ato + 1) ~= ato then
		return nil
	end
	return string.sub(name, #mae + 1, #name - #ato)
end

-- 詳細の1行目の文。見ている対象の印と名前
local function nameRow(name: string): string
	return `{ButaiJotai.CHUMOKU_MARK} {name}`
end

-- 兵数の書き方。端数は切り捨て、0 未満は 0
local function heisuText(heisu: number): string
	return tostring(if heisu > 0 then math.floor(heisu) else 0)
end

-- 軍団の状態から決まる2行目（再編中・再編中断）。上忍と、上忍が率いる部隊にだけ使う。idou は動いているか（部隊は進軍、
-- 上忍は合流の歩き）、basho は軍団の再編先の名前が無いときの再編先（部隊が目指す拠点か、上忍の行き先）。
-- 文と、待っている文か（向かえる先が無い）と、文が書いた軍団の状態（Dougi。中断の理由を書いた再編中断は nil）を返す。
-- 軍団の様子が無いか、再編中・再編中断でなければ nil
local function gundanJotaiText(gundan: GundanInput?, idou: boolean, basho: string?): (string?, boolean, Dougi)
	if not gundan then
		return nil, false, nil
	end
	if gundan.jotai == "Saihen" then
		local saki = gundan.saki or basho
		if not saki then
			return Moji.get(if idou then "Minimap.Shosai.Jotai.SaihenIdou" else "Minimap.Shosai.Jotai.Saihen"),
				false,
				"Saihen"
		end
		return Moji.get(
			if idou then "Minimap.Shosai.Jotai.SaihenIdouTo" else "Minimap.Shosai.Jotai.SaihenAt",
			{ saki = saki }
		),
			false,
			"Saihen"
	elseif gundan.jotai == "SaihenChudan" then
		local chudan = if gundan.chudan then ButaiJotai.CHUDAN[gundan.chudan] else nil
		local riyu = chudan or ButaiJotai.GUNDAN_JOTAI.SaihenChudan
		local dougi: Dougi = if chudan then nil else "SaihenChudan"
		local saki = gundan.saki
		if saki then
			return Moji.get("Minimap.Shosai.Jotai.ChudanTo", { riyu = riyu, saki = saki }), false, dougi
		end
		local machi = if gundan.riyu then ButaiJotai.GUNDAN_RIYU[gundan.riyu] else nil
		if gundan.chudan == "NoRoute" and gundan.riyu == "NoRoute" then
			-- 道が切れて、ほかにも向かえる先が無い（同じ理由を2つ並べない）
			return riyu, true, dougi
		end
		return Moji.get(
			"Minimap.Shosai.Jotai.ChudanMachi",
			{ riyu = riyu, machi = machi or ButaiJotai.erabinaoshiText() }
		),
			true,
			dougi
	end
	return nil, false, nil
end

-- 上忍が再起待ちの軍団の、上忍の撃破の後に残った部隊の2行目。予備兵が無ければ「再出撃不可」（予備兵の数は出さない）、
-- 再起先が無くて待つなら「再出撃待ち（{理由}）」、ほかは「再出撃待ち」。軍団の様子が無いか、再起待ちでなければ nil
local function saikiText(gundan: GundanInput?): string?
	if not gundan or gundan.jotai ~= "Saikimachi" then
		return nil
	end
	if gundan.riyu == "NoYobihei" then
		return ButaiJotai.saishutsugekiFukaText()
	end
	local riyu = if gundan.riyu then ButaiJotai.GUNDAN_RIYU[gundan.riyu] else nil
	return if riyu
		then Moji.get("Minimap.Shosai.Jotai.SaishutsugekiMachiRiyu", { riyu = riyu })
		else ButaiJotai.saishutsugekiMachiText()
end

-- 部隊の詳細に使ってよい軍団の様子と、上忍が率いる部隊として読むか。部隊と上忍のつながり（部隊の Jonin と上忍の体力）と
-- 軍団の率いる部隊（GundanButai）が食い違うか、上忍が率いる部隊の理由と軍団の状態が合わない間（届く順が前後した）は、
-- 軍団の様子を使わない（nil）
local function butaiGundanOf(input: ShosaiInput): (GundanInput?, boolean)
	local gundan = input.gundan
	local hikiiru = input.joninHealth ~= nil
	if not gundan then
		return nil, hikiiru
	end
	local led = input.id ~= nil and gundan.butai == input.id
	if led ~= hikiiru then
		return nil, hikiiru
	end
	local allowed = if hikiiru and gundan.jotai then JOTAI_RIYU[gundan.jotai] else nil
	local riyu = input.riyu
	if allowed and not (riyu and allowed[riyu]) then
		return nil, hikiiru
	end
	return gundan, hikiiru
end

-- 2行目に使う部隊の理由。軍団の状態から決まる理由（Saihen・SaihenChudan）は、上忍が率いる部隊で、照らした軍団が同じ状態の
-- ときだけ使う（そのときは軍団の状態で書く）。合わなければ理由が無いものとして書く
local function riyuOf(input: ShosaiInput, gundan: GundanInput?, hikiiru: boolean): string?
	local riyu = input.riyu
	local jotai = if riyu then GUNDAN_RIYU_JOTAI[riyu] else nil
	if jotai and not (hikiiru and gundan and gundan.jotai == jotai) then
		return nil
	end
	return riyu
end

-- 待つ理由のコードの2行目。それ自体が待つ様子の語（TAIKI_TANDOKU）はその語だけ、ほかは「待機（{理由}）」。
-- 部隊の守備は、守る拠点を添えて shubiText で書く。知らないコードは nil
local function taikiText(riyu: string): string?
	local text = ButaiJotai.TAIKI[riyu]
	if not text then
		return nil
	end
	return if TAIKI_TANDOKU[riyu] then text else Moji.get("Minimap.Shosai.Jotai.TaikiRiyu", { riyu = text })
end

-- 守備の2行目。守る拠点（判断が目指す拠点 mokuhyo。無ければ、拠点の守備の部隊の担当の拠点）を添えて「守備（{拠点}）」。
-- 拠点の守備の部隊が担当の拠点を守っているだけなら、名前（「門前の守備」）と同じことなので nil（2行目を出さない）
local function shubiText(name: string, mokuhyo: string?): string?
	local tanto = ButaiJotai.shubiKyotenOf(name)
	local basho = mokuhyo or tanto
	if tanto and basho == tanto then
		return nil
	end
	return if basho then Moji.get("Minimap.Shosai.Jotai.ShubiAt", { kyoten = basho }) else ButaiJotai.TAIKI.Shubi
end

-- 動きの理由 idou（ButaiJotai.IDOU の文）と目指す先 saki の2行目（「攻略 → {拠点}」。先が無ければ理由だけ）
local function idouText(idou: string, saki: string?): string
	return if saki then Moji.get("Minimap.Shosai.Jotai.IdouTo", { riyu = idou, mokuhyo = saki }) else idou
end

-- 迎え撃ちの2行目（「迎撃 → {相手}」。相手が無ければ「進軍」）
local function geigekiText(ikisaki: string?): string
	return if ikisaki
		then Moji.get("Minimap.Shosai.Jotai.Geigeki", { ikisaki = ikisaki })
		else Moji.get("Minimap.Shosai.Jotai.Shingun")
end

-- 2行目。状態と、行き先か交戦の相手か待機の理由。gundan は照らした軍団の様子、hikiiru は上忍が率いる部隊として読むか。
-- 名前と同じことしか言わないなら nil。2 つ目は、文が書いた軍団の状態（Dougi。軍団の状態で書いた文だけ）
local function jotaiText(input: ShosaiInput, gundan: GundanInput?, hikiiru: boolean): (string?, Dougi)
	local riyu = riyuOf(input, gundan, hikiiru)
	if input.jotai == "Kosen" then
		return Moji.get(
			"Minimap.Shosai.Jotai.Kosen",
			{ aite = input.aite or Moji.get("Minimap.Shosai.Jotai.AiteFallback") }
		),
			nil
	end
	-- 上忍が率いて再編・再編中断している部隊は、軍団の実際の状態で書く（交戦・交戦の順番待ち・判断の停止中が先）
	if hikiiru and not input.junban and riyu ~= "Teishi" then
		local text, _, dougi = gundanJotaiText(gundan, input.jotai == "Shingun", input.mokuhyo or input.ikisaki)
		if text then
			return text, dougi
		end
	end
	-- 上忍の撃破の後に残った部隊は、上忍が再起待ちなら上忍の軍団の実際の状態で書く（交戦・交戦の順番待ち・潜伏・判断の停止中が先）
	if not hikiiru and not input.junban and not input.fukuhei and riyu ~= "Teishi" then
		local text = saikiText(gundan)
		if text then
			return text, "Saikimachi"
		end
	end
	if input.jotai == "Shingun" then
		local ikisaki = input.ikisaki
		if input.geigeki then
			return geigekiText(ikisaki), nil
		end
		-- 攻略・帰還・撤退など、サーバーが動きの理由を書いた進軍は、その理由と目指す拠点で書く
		local idou = if riyu then ButaiJotai.IDOU[riyu] else nil
		local mokuhyo = input.mokuhyo or ikisaki
		if idou then
			return idouText(idou, mokuhyo), nil
		end
		return if ikisaki
			then Moji.get("Minimap.Shosai.Jotai.ShingunTo", { ikisaki = ikisaki })
			else Moji.get("Minimap.Shosai.Jotai.Shingun"),
			nil
	elseif input.fukuhei then
		return ButaiJotai.TAIKI.Senpuku, nil
	elseif input.junban then
		return ButaiJotai.TAIKI.Junban, nil
	elseif riyu == "Shubi" then
		return shubiText(input.name, input.mokuhyo), nil
	elseif riyu and NAKA_TSUZUKE[riyu] then
		-- 目指す相手の拠点の中にとどまって攻めているか、救援が要る自分の軍の拠点の中で救援を続けている（#102 の PM判断
		-- 2026-10-28 11:45「敵拠点内で実際に攻略を続ける場合は詳細を『攻略 → {拠点}』に揃える」、13:45 の4「救援の部隊も、救援対象の
		-- 自軍拠点内で救援の目的を継続している間は『救援 → 拠点』に揃えます」。前は「待機」。奪回は 09:45 の1 から、取られた拠点を
		-- 「守備」と書かない）
		return idouText(ButaiJotai.IDOU[riyu], input.mokuhyo or input.ikisaki), nil
	end
	return (if riyu then taikiText(riyu) else nil) or Moji.get("Minimap.Shosai.Jotai.Taiki"), nil
end

-- 軍団の状態の札を、2行目がもう同じ状態を書いているときは出さない（dougi は2行目を書いた関数が返した軍団の状態）
local function withoutDougi(fuda: string?, gundan: GundanInput?, dougi: Dougi): string?
	if fuda and gundan and gundan.jotai and dougi == gundan.jotai then
		return nil
	end
	return fuda
end

-- 軍団の状態の札の文。健在と、知らないコードと、軍団の様子が無ければ nil。hikiiru を false にすると（上忍の率いない部隊）、
-- 上忍の状態（再起待ち・退場）だけを返す
function ButaiJotai.gundanFudaOf(gundan: GundanInput?, hikiiru: boolean?): string?
	local jotai = if gundan then gundan.jotai else nil
	if not jotai or (hikiiru == false and not LEADER_JOTAI[jotai]) then
		return nil
	end
	return ButaiJotai.GUNDAN_JOTAI[jotai]
end

-- 兵力の数。軍団の様子（届いた値のまま。届く順の照らし合わせは札と2行目だけに使う）に残兵力があればそれ、無ければ（帳簿の
-- 無い戦い）heisu。部隊の兵数と予備兵を足して作らない（同じ軍団の別の部隊を取りこぼす）
function ButaiJotai.heiryokuOf(gundan: GundanInput?, heisu: number): number
	local zanheiryoku = if gundan then gundan.zanheiryoku else nil
	return if zanheiryoku then zanheiryoku else heisu
end

-- 3行目の左の文（「兵力 90」）
local function heiryokuRow(gundan: GundanInput?, heisu: number): string
	return Moji.get("Minimap.Shosai.Heiryoku", { heiryoku = heisuText(ButaiJotai.heiryokuOf(gundan, heisu)) })
end

-- 部隊の詳細の行（2行目が名前と同じことしか言わなければ2行）
function ButaiJotai.shosaiOf(input: ShosaiInput): Shosai
	local fuda: string? = nil
	local fudaKind: FudaKind? = nil
	local gundan, hikiiru = butaiGundanOf(input)
	local jotai, dougi = jotaiText(input, gundan, hikiiru)
	local gundanFuda = withoutDougi(ButaiJotai.gundanFudaOf(gundan, hikiiru), gundan, dougi)
	if input.kusen then
		fuda, fudaKind = ButaiJotai.kusenText(), "Kusen"
	elseif input.owari then
		fuda, fudaKind = ButaiJotai.owariText(), "Owari"
	elseif gundanFuda then
		fuda, fudaKind = gundanFuda, "Gundan"
	end
	return {
		name = nameRow(input.name),
		fuda = fuda,
		fudaKind = fudaKind,
		jotai = jotai,
		heisu = heiryokuRow(input.gundan, input.heisu),
		shiki = Moji.get("Minimap.Shosai.Shiki.Plain", { shiki = math.round(input.shiki) }),
	}
end

-- 部隊を失った上忍の詳細に使ってよい軍団の様子。上忍の側（Butai が無く、体力が残る）と軍団の側（率いる部隊が無く、
-- 健在・再起待ち・退場でない）が食い違う間（部隊を失った直後・再起の直後に、片方の Attribute が先に届いた）は nil
local function joninGundanOf(input: JoninShosaiInput): GundanInput?
	local gundan = input.gundan
	if not gundan or input.butai ~= nil or gundan.butai ~= nil then
		return nil
	end
	local jotai = gundan.jotai
	if jotai == "Kenzai" or ((jotai == "Saikimachi" or jotai == "Taijo") and input.health > 0) then
		return nil
	end
	return gundan
end

-- 部隊を失った上忍の2行目。挑発に誘い出されている間は「挑発に乗った」、単騎で戦う上忍（#181）は単騎の動きと目指す拠点
-- （「突破 → {拠点}」など。迎え撃ちは部隊と同じく「迎撃 → {相手}」）、帳簿の戦闘で軍団が再編中か再編中断なら軍団の実際の状態
-- （判断の停止中は除く。gundan は照らした軍団の様子）、動きのコード（jotai）が合流で行き先があれば
-- 「合流 → {行き先}」、防備は「防備（{行き先}）」、それ以外は理由があれば待つ理由の書き方（「停止中」「待機（帰り道なし）」）、
-- 何も無ければ「待機」（部隊を失ったことは3行目の「部隊なし」で書く）
local function joninJotaiText(input: JoninShosaiInput, gundan: GundanInput?): (string, boolean, Dougi)
	local jotai, ikisaki = input.jotai, input.ikisaki
	if jotai == "Chohatsu" then
		return Moji.get("Minimap.Shosai.Jotai.Chohatsu"), false, nil
	elseif jotai == "Geigeki" then
		-- 増援を待つ防衛の上忍の迎え撃ち（#181）。行き先は迎え撃つ相手の部隊の名前で、部隊の迎え撃ちと同じ書き方
		return geigekiText(ikisaki), false, nil
	end
	local idou = if jotai then ButaiJotai.IDOU[jotai] else nil
	-- 単騎で戦う上忍（#181。合流のほかの動きのコードは単騎の判断だけが書く）は、軍団の再編中断の文より今の単騎の動き
	-- （「突破 → {拠点}」など）を先に書く。再編中断は名前の行の札で示す
	if idou and jotai ~= "Gouryu" then
		return idouText(idou, ikisaki), false, nil
	end
	if input.riyu ~= "Teishi" then
		local text, taiki, dougi = gundanJotaiText(gundan, jotai == "Gouryu", ikisaki)
		if text then
			return text, taiki, dougi
		end
	end
	if idou then
		return idouText(idou, ikisaki), false, nil
	elseif jotai == "Bobi" then
		return if ikisaki
			then Moji.get("Minimap.Shosai.Jotai.BobiAt", { ikisaki = ikisaki })
			else Moji.get("Minimap.Shosai.Jotai.Bobi"),
			false,
			"Bobi"
	end
	local text = if input.riyu then taikiText(input.riyu) else nil
	return text or Moji.get("Minimap.Shosai.Jotai.Taiki"), true, nil
end

-- 部隊を失って生き残った味方の上忍の詳細の3行。印と名前、動き、兵力（上忍の軍団の残兵力。帳簿の無い戦いでは部隊が無いので 0）と
-- 「部隊なし」。上忍の体力は出さない
function ButaiJotai.joninShosaiOf(input: JoninShosaiInput): Shosai
	local gundan = joninGundanOf(input)
	local jotai, taiki, dougi = joninJotaiText(input, gundan)
	local gundanFuda = withoutDougi(ButaiJotai.gundanFudaOf(gundan), gundan, dougi)
	return {
		name = nameRow(input.name),
		fuda = gundanFuda,
		fudaKind = if gundanFuda then "Gundan" else nil,
		jotai = jotai,
		heisu = heiryokuRow(input.gundan, 0),
		shiki = ButaiJotai.butaiNashiText(),
		taiki = taiki,
	}
end

-- 首領の詳細の2行（2行目の状態は出さない）。1行目は印と首領の名前、3行目は兵力（首領の軍団の残兵力。帳簿の無い戦いでは 0）と
-- 士気（届いていなければ出さない）。首領の軍団はいつも健在なので、軍団の状態の札は出さない
function ButaiJotai.shuryoShosaiOf(input: ShuryoShosaiInput): Shosai
	local shiki = input.shiki
	return {
		name = nameRow(input.name),
		jotai = nil,
		heisu = heiryokuRow(input.gundan, 0),
		shiki = if shiki then Moji.get("Minimap.Shosai.Shiki.Plain", { shiki = math.round(shiki) }) else "",
	}
end

-- Attribute の値を名前で引く関数（MinimapController は Configuration の GetAttribute、検査は表から引く）
export type Attributes = (name: string) -> any

local function stringOf(attributes: Attributes, name: string): string?
	local value = attributes(name)
	return if type(value) == "string" then value else nil
end

-- 名前の Attribute（部隊・上忍・拠点の表示名。サーバーが符号で書いた名前も）を、今の言語の名前で読む（#392）
local function meiOf(attributes: Attributes, name: string): string?
	return Moji.tokuMoshi(attributes(name))
end

local function numberOf(attributes: Attributes, name: string): number?
	local value = attributes(name)
	return if type(value) == "number" then value else nil
end

-- 部隊か上忍の Attribute から、属する軍団の様子を読む（帳簿が有効な戦闘で、Gundan と GundanYobihei があるときだけ）
function ButaiJotai.gundanInputOf(attributes: Attributes): GundanInput?
	local yobihei = numberOf(attributes, "GundanYobihei")
	if stringOf(attributes, "Gundan") == nil or yobihei == nil then
		return nil
	end
	return {
		yobihei = yobihei,
		zanheiryoku = numberOf(attributes, "GundanZanheiryoku"),
		jotai = stringOf(attributes, "GundanJotai"),
		riyu = stringOf(attributes, "GundanRiyu"),
		chudan = stringOf(attributes, "GundanChudan"),
		saki = meiOf(attributes, "GundanSaki"),
		butai = stringOf(attributes, "GundanButai"),
	}
end

-- 見ている部隊 id の Attribute（attributes）と、率いる上忍（Jonin の上忍）と交戦の相手（Kosen の部隊）の Attribute から、
-- 詳細に出す様子を読む。now は交戦終了の札の時刻（workspace:GetServerTimeNow()）。状態（Jotai）が無ければ nil
function ButaiJotai.shosaiInputOf(
	id: string,
	attributes: Attributes,
	jonin: Attributes?,
	aite: Attributes?,
	now: number,
	params: Params?
): ShosaiInput?
	local jotai = attributes("Jotai")
	if not table.find(ButaiJotai.jotaiList, jotai) then
		return nil
	end
	local current = jotai :: Jotai
	local joninHealth = if jonin then numberOf(jonin, "Health") else nil
	local living = joninHealth ~= nil and joninHealth > 0
	return {
		id = id,
		name = meiOf(attributes, "DisplayName") or id,
		jotai = current,
		junban = attributes("Junban") == true,
		fukuhei = attributes("Fukuhei") == true,
		ikisaki = meiOf(attributes, "Ikisaki"),
		geigeki = attributes("Geigeki") == true,
		aite = if aite then meiOf(aite, "DisplayName") or stringOf(attributes, "Kosen") else nil,
		heisu = numberOf(attributes, "Heisu") or 0,
		kusen = attributes("Kusen") == true,
		owari = ButaiJotai.isOwari(current, numberOf(attributes, "KosenOwari"), now, params),
		shiki = numberOf(attributes, "Shiki") or 0,
		joninHealth = if living then joninHealth else nil,
		riyu = stringOf(attributes, "Riyu"),
		mokuhyo = meiOf(attributes, "Mokuhyo"),
		gundan = ButaiJotai.gundanInputOf(attributes),
	}
end

-- 首領 id の Attribute から、首領の詳細に出す様子を読む。shiki は軍全体の士気（ReplicatedStorage.Shiki の首領の軍の Attribute。
-- 無ければ nil）。倒れていれば（体力が無いか 0 以下）nil
function ButaiJotai.shuryoShosaiInputOf(id: string, attributes: Attributes, shiki: number?): ShuryoShosaiInput?
	local health = numberOf(attributes, "Health")
	if health == nil or health <= 0 then
		return nil
	end
	return {
		name = meiOf(attributes, "DisplayName") or id,
		shiki = shiki,
		gundan = ButaiJotai.gundanInputOf(attributes),
	}
end

-- 見ている上忍 id の Attribute から、部隊を失った上忍の詳細に出す様子を読む。倒れていれば（体力が無いか 0 以下）nil
function ButaiJotai.joninShosaiInputOf(id: string, attributes: Attributes): JoninShosaiInput?
	local health = numberOf(attributes, "Health")
	if health == nil or health <= 0 then
		return nil
	end
	return {
		name = meiOf(attributes, "DisplayName") or id,
		butai = stringOf(attributes, "Butai"),
		jotai = stringOf(attributes, "Jotai"),
		riyu = stringOf(attributes, "Riyu"),
		ikisaki = meiOf(attributes, "Ikisaki"),
		health = health,
		gundan = ButaiJotai.gundanInputOf(attributes),
	}
end

return ButaiJotai
