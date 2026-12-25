--!strict
-- 上忍の一時退避と再出撃の知らせ（Remotes.NotifyGundan。#181 の PM判断 2026-10-21 20:14・本人の「退避したことが分かる表示」）の
-- 中身と、画面に出す文。Roblox の API は使わない。
-- サーバーの GundanService が上忍の軍団の状態の移りから種類を決め（yosuOf・kindFor）、出撃メンバー全員に送る。画面は秘計の知らせと
-- 同じ並び（HikeiNoticeController）に、上忍の軍の色の帯を付けて出す。
--
-- - 上忍が撃破されて再起待ちになったら「{名前}が一時退避」、再起したら「{名前}が再出撃」を、移りごとに1回だけ出す
--   （撃破の知らせが重なっても、状態が変わらなければ出さない）
-- - 予備兵が無くて今は再起できない（再起待ち・予備兵なし。撃破の時から予備兵が無い場合と、待つ間に尽きた場合）は、伏兵の返却で
--   予備兵が戻れば再起できるので、一時退避のまま「{名前}が一時退避」と「予備兵なし」を出す（再出撃不可と断定しない。#138 の
--   PM判断 2026-10-23 20:10）。必ず戻るようにも書かない
-- - 残兵力が尽きて軍団が退場した（再起できない最終の離脱が確定した）ら、相手の軍の上忍（敵将）は「{名前}を撃破！」（添える文は
--   無し。種類は Uchitori。kindFor）、自分の軍の上忍は「{名前}が撤退」と「再出撃不可（兵が尽きた）」。確定の根拠は帳簿の
--   退場（Gundan.gekiha か残兵力の減りで Taijo）だけで、一時退避・予備兵なし・安全な再起先が無い待ちは確定にしない。
--   残った兵が戦場にいる間は退場が遅れる（再起の決まりのまま）。予備兵が無くて再起できない敵将は、退場を待たずに、
--   倒した瞬間にも「{名前}を撃破！」を出す（sokuUchitoriOf。#213 の PM判断 2026-11-30）
-- - 今の撃破で「{名前}を撃破！」を送った将の、退避の札（「{名前}が一時退避」と「予備兵なし」など）は送らない
--   （gekihaZumiOf。#213 の PM判断 2026-12-02 09:55。同じ撃破で 2 枚出さない）。撃破の札を送らない将（予備兵があって
--   再起する将）の「{名前}が一時退避」は今までどおり
-- - 敵将の撃破の札（Uchitori）は、札が出る前・出ている間に届いた分を 1 枚にまとめる（#213 の PM判断 2026-12-01 17:30。
--   拠点の制圧の「×2」と同じ形。UchitoriMatome・uchitoriTitleOf）。将は軍団 ID（Notice の id）で見分け、同じ将の 2 回目
--   （倒した時と、残った兵が尽きた時）は数も名前も増やさない。別の将は数を増やし、同じ表示名は 1 回だけ並べる
--   （十一の砦の岩爺 3 人は「岩爺を撃破！ ×3」）。まとめるのは画面（待っている分は ObiJun のまとめの鍵、出ている札は
--   HikeiNoticeController）で、サーバーは今までどおり 1 件ずつ送る
-- - 部隊を失って生きたまま、補充（再編）のため再編先へ帰り始めた上忍は「{名前}が補充に戻る」と「{再編先}で部隊を立て直す」を、
--   帰還ごとに1回だけ出す（#181 の PM判断 2026-10-22 18:46。種類は Kikan。kikanKaishiOf）。画面の文は本人の言葉に合わせて
--   「補充」と書く（コードと CONTEXT.md では再編。撃破の後の再起の「再出撃」と同じ扱い）。再編先を選んで帰還に入ったときに出し、
--   向かえる先が無く待つ間（帰還不能）と、再編先が決まる前は出さない。同じ帰還の間（再編中断で選び直す・待ち直す）は重ねず、
--   再編先で再編に入るか、健在・突撃・再起待ち・退場に移ったら帰還を終え、次の部隊喪失の帰還でまた1回出す。率いる兵も予備兵も
--   無い突撃（補充へ戻らずに戦う）は出さない。撃破の後の再起とは混ぜない。首領は再起しないので知らせない。
--   #181 の PM判断 2026-10-23 00:38「補充へ帰らず、増援が将へ駆けつける」で、部隊を失った生存将は補充へ帰らず（帳簿が帰還に
--   入らない）、この知らせは今は出ない。増援（Zoen）の間と、増援が合流するたびにも知らせない（戦場にいる Ikiteru のまま）
-- - 名前は上忍の表示名（Jonin の displayName）をそのまま使い、陣営の語を足さない（軍は帯の色で分かる。#119）
-- - 予備兵が戻って再起を待ち直した（予備兵なしから一時退避へ）ときは知らせ直さない（戻ったときに「再出撃」を出す）
-- - ステージで退避・撤退の札を出さない人物（Stages.luau の tettaiFudaNashi。伊賀2 の新しい配置の岩爺・咲耶・狐白。
--   人物で見るので、どの出会いも）は、退避・撤退の札を出さない（damaruOf。本人の依頼 2026-11-23。#224 の PM判断
--   2026-11-30「黙らせるのは撤退の札だけ」）。「{名前}を撃破！」は出す
-- - 敵の将（上忍と首領）が倒されたら、札とは別に、撃破の合図（GEKIHA_AIZU）を同じ Remote の 2 つ目の値で送る（1 つ目は
--   nil。本人の指示 2026-11-30「撃破時はいかなるときも歓声を鳴らす。共通動作に」）。札が出るか・黙らせる人物か・軍団の
--   状態・ステージ・誰が倒したかでは分けない（gekihaAizuKa）。幻として消えた将だけは倒されていないので送らない。
--   3 つ目の値は、この撃破の処理でその将の札を送ったか（gekihaFudaOf。#381）。合図は撃破の処理（札を送る）の後に送る。
--   クライアントの HokokuOtoKanri は、札を送らなかった撃破だけ届いた時に歓声を鳴らし、札を送った撃破は札が画面に出た時に
--   札が歓声を鳴らす（音は情報が出た時。#381）
--   4 つ目の値は、その撃破の中身（倒した人・将・種類。#635。RemoteSchema の GekihaShosai）

local Config = require("./Config")
local Gun = require("./Gun")
local Moji = require("./Moji")
local ObiTooku = require("./ObiTooku")

-- 知らせの種類。一時退避・再出撃・予備兵なしの一時退避（Fuka）・撤退（自分の軍の上忍の退場）・補充の帰還（部隊を失って
-- 再編先へ帰り始めた）・敵将の撃破（Uchitori。相手の軍の上忍の退場）
-- Kyoteki は倒せない強敵が現れた（#331。「強敵 {名前} 現る」。軍団の状態の移りではなく、KyotekiService が現れた時に
-- GundanService.kyotekiShirase で 1 回送る。添える文は無い）
-- Kyuchi は味方の将が伏兵に囲まれた（#339 の窮地。「{名前}が伏兵に囲まれた！」。弱体の罠の行は「{名前}が糸脈で弱体化！」。
-- Notice の jakutai。#372。同じ組で囲まれた将は名前を 1 本にまとめ（kyuchiNameOf。Notice の ninzu が人数）、「カルマ・アトザ・
-- アウンが糸脈で弱体化！」。枠に入らなければ「カルマら3人が…」。titleOf の hairuKa）、Utareta は囲まれた将が倒された
-- （「{名前}が敗走！」。同じ撃破の「{名前}が一時退避」の札は出さない。GundanService.kyuchiShirase）。どちらも
-- KyuchiService が送り、添える文は無い
export type Kind =
	"Taihi"
	| "Saishutsugeki"
	| "Fuka"
	| "Tettai"
	| "Kikan"
	| "Uchitori"
	| "Kyoteki"
	| "Kyuchi"
	| "Utareta"

-- 知らせで見る上忍の軍団の様子。戦場にいる（Ikiteru。健在・帰還・再編など）・一時退避（再起待ちで予備兵がある）・
-- 予備兵なしの一時退避（Fuka。再起待ちで予備兵が無い。伏兵の返却で戻れば一時退避へ）・撤退（退場。戻らない）
export type Yosu = "Ikiteru" | "Taihi" | "Fuka" | "Tettai"

export type Notice = {
	kind: Kind,
	-- 上忍の表示名
	name: string,
	-- 上忍の軍（帯の色）
	gun: Gun.Gun,
	-- 送ったときの軍団の予備兵
	yobihei: number,
	-- 再出撃した拠点の名前（再出撃の知らせ）か、補充に戻る再編先の名前（補充の帰還の知らせ）。分からなければ nil
	saki: string?,
	-- 上忍の軍団 ID（同じ表示名の別の将と、同じ将の 2 回目を見分ける。撃破の札のまとめ uchitoriIreru が使う。無ければ
	-- 表示名で見分ける）
	id: string?,
	-- name にまとめた将の数（#339 の窮地の知らせ。省くと 1 人）
	ninzu: number?,
	-- 窮地の知らせ（Kyuchi）の、囲まれた将に掛けた弱体（#372。Config.luau の Jakutai 節の Teigi の名前）。省くと「伏兵に囲まれた！」
	jakutai: string?,
	-- 上忍のキャラクター ID（#424。1 人の上忍の知らせだけ。何人かをまとめた知らせと、上忍の分からない知らせは nil）。
	-- 画面には出さない。台詞の話者の ID と比べて「会話の枠がこの上忍の退避を説明しているか」を決め（Dankai.taihiSetsumeiOf）、
	-- 同じ上忍の知らせかを見分ける（onajiJonin）。name は今の言語に解くので、比べるのには使わない
	jonin: string?,
	-- 出来事の水平の位置（#561。一時退避などは将の位置、再出撃は戻った拠点の位置）。受けた画面が自分からの距離で、遠い
	-- 再出撃を出さず、遠い一時退避・予備兵なしをまとめる（ObiTooku）。分からなければ nil（今までどおり出す）
	ichi: ObiTooku.Point?,
	-- 敵将の撃破（Uchitori）の、倒した人の UserId（#635）。倒した瞬間に送る札だけに添える。倒した本人の画面は、札の代わりに
	-- 討ち取りのカットインを出す（UchitoriMiseba.dasuKa）。人が倒していない・後から残った兵が尽きた札は nil（今までどおり札）
	by: number?,
}

local GundanNotice = {}

GundanNotice.kinds = {
	"Taihi",
	"Saishutsugeki",
	"Fuka",
	"Tettai",
	"Kikan",
	"Uchitori",
	"Kyoteki",
	"Kyuchi",
	"Utareta",
} :: { Kind }

-- 何人かの将の名前を 1 本の知らせにまとめる時のつなぎ（#339 の窮地。「令・紫苑」）。既定の言語（日本語）の字。今の言語の
-- つなぎは文字の表の Namae.Narabi（「{mae}・{ato}」）で、並べるのは narabiOf（#392）
GundanNotice.NAME_TSUNAGI = "・"
-- まとめた名前の文字数の上限。超えたら、最初の名前と人数だけにする（「カルマら3人」。知らせの枠の幅に収める）
GundanNotice.MATOME_NAME_MAX = 8

-- 2 つの名前を並べる文のキー（3 つからは前から畳む）と、最初の名前と人数だけにする文のキー
local NARABI_KEY = "Namae.Narabi"
local RA_KEY = "Namae.Ra"

local function mojisu(text: string): number
	return utf8.len(text) or #text
end

-- 名前 names（並べた順）を、今の言語のつなぎで 1 本に並べる（「令・紫苑」。#392）。名前が符号（Moji.fugo）でも同じ言語で解く
function GundanNotice.narabiOf(names: { string }): string
	local text = Moji.toku(names[1] or "")
	for index = 2, #names do
		text = Moji.get(NARABI_KEY, { mae = text, ato = names[index] })
	end
	return text
end

-- narabiOf と同じ並びの符号（サーバーが Remote・Attribute で送り、クライアントが Moji.toku で今の言語の並びにする。#392）
function GundanNotice.narabiFugoOf(names: { string }): string
	local fugo = names[1] or ""
	for index = 2, #names do
		fugo = Moji.fugo(NARABI_KEY, { mae = fugo, ato = names[index] })
	end
	return fugo
end

-- 並べた名前 name（narabiOf の文。サーバーが既定の言語でつないだ文も）の、最初の名前。今の言語のつなぎと既定の言語の
-- つなぎで切る（つなぎは表の Namae.Narabi から読む。言語で分けない）
local function atamaOf(name: string): string
	local atama = name
	for _, tsunagi in { Moji.get(NARABI_KEY, { mae = "", ato = "" }), GundanNotice.NAME_TSUNAGI } do
		if tsunagi ~= "" then
			atama = string.split(atama, tsunagi)[1]
		end
	end
	return atama
end

-- 何人かの将の表示名 names（並べた順）を、知らせと目標の文に書く 1 本の名前にまとめる（#339）。「令・紫苑」。長ければ
-- 「カルマら3人」
function GundanNotice.matomeNameOf(names: { string }): string
	local tsunaida = GundanNotice.narabiOf(names)
	if #names <= 1 or mojisu(tsunaida) <= GundanNotice.MATOME_NAME_MAX then
		return tsunaida
	end
	return Moji.get(RA_KEY, { name = names[1], ninzu = #names })
end

-- matomeNameOf と同じまとめの符号（サーバーが送る。#392）。長さは既定の言語（日本語）の文で決める（サーバーは人ごとの言語を
-- 知らない）
function GundanNotice.matomeNameFugoOf(names: { string }): string
	local fugo = GundanNotice.narabiFugoOf(names)
	if #names <= 1 or mojisu(Moji.toku(fugo, Moji.KITEI)) <= GundanNotice.MATOME_NAME_MAX then
		return fugo
	end
	return Moji.fugo(RA_KEY, { name = names[1], ninzu = #names })
end

-- 窮地の知らせ（#339・#372）の名前。何人でも全員の表示名 names を「・」でつなぐ（「カルマ・アトザ・アウン」）。枠に入らない
-- 時に「カルマら3人」へ縮めるのは見出しを作る時（titleOf の hairuKa）
function GundanNotice.kyuchiNameOf(names: { string }): string
	return GundanNotice.narabiOf(names)
end

-- kyuchiNameOf と同じ並びの符号（サーバーが送る。#392）
function GundanNotice.kyuchiNameFugoOf(names: { string }): string
	return GundanNotice.narabiFugoOf(names)
end

-- 1 人の文のキー key の、何人かをまとめた名前のときのキー（英語は動詞の形が変わる。日本語は同じ文）
local function ninzuKeyOf(key: string, ninzu: number): string
	return if ninzu > 1 then key .. "Fukusu" else key
end

-- 窮地の知らせの見出しの候補（長い順。titleOf が枠に入る最初のものを選ぶ）: 全員の名前 →（何人かなら）最初の名前と人数 →
-- （弱体の無い知らせだけ）「伏兵に」を省く。名前（サーバーが符号で送った名前も）は今の言語に解いてから組む
local function kyuchiKohoOf(notice: Notice): { string }
	local teigi = if notice.jakutai then Config.Jakutai.Teigi[notice.jakutai] else nil
	local ninzu = notice.ninzu or 1
	local name = Moji.toku(notice.name)
	local names = { name }
	if ninzu > 1 then
		table.insert(names, Moji.get(RA_KEY, { name = atamaOf(name), ninzu = ninzu }))
	end
	local koho: { string } = {}
	for _, each in names do
		if teigi then
			local jakutai = Moji.namae(`Jakutai.{notice.jakutai}.Name`, teigi.Na)
			table.insert(koho, Moji.get("GundanNotice.Kyuchi.TitleJakutai", { name = each, jakutai = jakutai }))
		else
			table.insert(koho, Moji.get(ninzuKeyOf("GundanNotice.Kyuchi.Title", ninzu), { name = each }))
		end
	end
	if not teigi then
		table.insert(koho, Moji.get(ninzuKeyOf("GundanNotice.Kyuchi.TitleTan", ninzu), { name = names[#names] }))
	end
	return koho
end

GundanNotice.yosuList = { "Ikiteru", "Taihi", "Fuka", "Tettai" } :: { Yosu }

-- 上忍の軍団の状態のコード（Gundan.luau の Jotai）と理由のコード（Reason）から、知らせで見る様子を決める
function GundanNotice.yosuOf(jotai: string, riyu: string?): Yosu
	if jotai == "Saikimachi" then
		return if riyu == "NoYobihei" then "Fuka" else "Taihi"
	elseif jotai == "Taijo" then
		return "Tettai"
	end
	return "Ikiteru"
end

-- 前に知らせた様子 mae から今の様子 ima へ移ったときに出す知らせの種類。出さなければ nil
-- - 戦場から一時退避へ: 一時退避。戦場から直接、予備兵なし・撤退へ: それぞれの知らせ
-- - 一時退避から予備兵なし・撤退へ: それぞれの知らせ。予備兵なしから撤退へ: 撤退
-- - 一時退避か予備兵なしから戦場へ（再起）: 再出撃
-- - 予備兵なしから一時退避へ（伏兵の返却で予備兵が戻った）: 出さない。撤退は戻らないので、そこからの移りも出さない
function GundanNotice.kindOf(mae: Yosu, ima: Yosu): Kind?
	if mae == ima or mae == "Tettai" then
		return nil
	end
	if ima == "Taihi" then
		return if mae == "Ikiteru" then "Taihi" else nil
	elseif ima == "Fuka" then
		return "Fuka"
	elseif ima == "Tettai" then
		return "Tettai"
	end
	return "Saishutsugeki"
end

-- 前に知らせた様子 mae から今の様子 ima へ移ったときに、軍 gun の上忍について、軍 playerGun のプレイヤーへ出す知らせの種類。
-- 出さなければ nil（#138 の PM判断 2026-10-23 20:10）。撤退（退場）への移りは、再起できない最終の離脱が確定したときで、相手の
-- 軍の上忍（敵将）なら撃破（Uchitori）、自分の軍の上忍なら撤退のまま。ほかは kindOf と同じ（一時退避・予備兵なし・安全な
-- 再起先が無い待ちは確定にしない）
function GundanNotice.kindFor(mae: Yosu, ima: Yosu, gun: string, playerGun: string): Kind?
	local kind = GundanNotice.kindOf(mae, ima)
	if kind == "Tettai" and gun ~= playerGun then
		return "Uchitori"
	end
	return kind
end

-- 種類 kind の知らせを、退避・撤退の札を出さない人物（Stages.tettaiFudaNashiKa。mugon が true）について出さずにおくか（本人の依頼
-- 2026-11-23「岩爺、咲耶、狐白の撤退メッセージだけなし」）。出さないのは退避・撤退の札（一時退避・予備兵なしの一時退避・
-- 撤退）だけ。敵将の撃破（Uchitori）・再出撃・補充の帰還は今までどおり出す。様子の記録・本人の台詞の判断・最終離脱の進行は
-- 呼ぶ側が今までどおり進める（送るのだけをやめる）
function GundanNotice.damaruOf(kind: Kind, mugon: boolean): boolean
	return mugon and (kind == "Taihi" or kind == "Fuka" or kind == "Tettai")
end

-- 種類 kind の知らせを、今の撃破でもう「{名前}を撃破！」の札を送った将（gekihaFuda が true）について出さずにおくか
-- （#213 の PM判断 2026-12-02 09:55「同じ将に『撃破！』と『一時退避』は食い違う。同じ撃破で 2 枚出さない」。画面の
-- 待ちの期限切れに任せず、知らせを作る側で決める）。出さないのは退避の札（一時退避・予備兵なしの一時退避）だけ。
-- 撃破の札を送っていない将（予備兵があって再起する将）の退避の札と、再出撃・撤退・補充の帰還・残った兵が尽きた時の
-- 2 回目の「{名前}を撃破！」は今までどおり出す。様子の記録・本人の台詞の判断は呼ぶ側が今までどおり進める（送るのだけを
-- やめる）。ステージ・人物では分けない
function GundanNotice.gekihaZumiOf(kind: Kind, gekihaFuda: boolean): boolean
	return gekihaFuda and (kind == "Taihi" or kind == "Fuka")
end

-- 補充の帰還の知らせ（Kikan）を今出すか。kikanchu はこの帰還（部隊を失って帰り始めてから、再編先で再編に入るまで）でもう
-- 知らせたか、jotai は上忍の軍団の状態のコード（Gundan.luau の Jotai）、saki は再編先の拠点 ID（無ければ nil）。
-- 今出すかと、次に渡す kikanchu を返す
-- - 帰還（Kikan）で再編先が決まっていれば、この帰還でまだ知らせていなければ出す（再編先が決まる前の帰還は、帰り始めていない）
-- - 帰還不能・再編中断（向かえる先が無く待つ間と、再編先を選び直して向かう間）は同じ帰還のまま出さない
-- - ほか（健在・再編・突撃・再起待ち・退場）は帰還を終える（次の部隊喪失の帰還でまた出す）
function GundanNotice.kikanKaishiOf(kikanchu: boolean, jotai: string, saki: string?): (boolean, boolean)
	if jotai == "Kikan" then
		if saki == nil then
			return false, kikanchu
		end
		return not kikanchu, true
	elseif jotai == "KikanFuno" or jotai == "SaihenChudan" then
		return false, kikanchu
	end
	return false, false
end

-- 予備兵の書き方。端数は切り捨て、0 未満は 0
local function heisuText(value: number): string
	return tostring(if value > 0 then math.floor(value) else 0)
end

-- 見出し（上忍の名前と、何が起きたか）。hairuKa は見出しが枠に 1 行で入るか（クライアントが今の知らせの幅で測る）。窮地の
-- 知らせは、候補を長い順に試して入る最初のものにする（どれも入らなければ一番短いもの）。省くと一番長い候補
function GundanNotice.titleOf(notice: Notice, hairuKa: ((title: string) -> boolean)?): string
	if notice.kind == "Kyuchi" then
		local koho = kyuchiKohoOf(notice)
		if not hairuKa then
			return koho[1]
		end
		for _, title in koho do
			if hairuKa(title) then
				return title
			end
		end
		return koho[#koho]
	elseif notice.kind == "Utareta" then
		return Moji.get(ninzuKeyOf("GundanNotice.Utareta.Title", notice.ninzu or 1), { name = notice.name })
	end
	-- ほかの知らせは「{名前}が一時退避」などの 1 つの文（文字の表の GundanNotice.<種類>.Title。差込の name が符号でも Moji が解く）
	return Moji.get(`GundanNotice.{notice.kind}.Title`, { name = notice.name })
end

-- 見出しの候補（長い順。知らせの帯が、入る最初のものを出す）
function GundanNotice.titleKohoOf(notice: Notice): { string }
	return if notice.kind == "Kyuchi" then kyuchiKohoOf(notice) else { GundanNotice.titleOf(notice) }
end

-- 見出しの中の将の名前（知らせの帯で軍の色にする）。まとめた名前は、並べた全員と、縮めた時の最初の名前
function GundanNotice.titleNamesOf(notice: Notice): { string }
	local name = Moji.toku(notice.name)
	return if (notice.ninzu or 1) > 1 then { name, atamaOf(name) } else { name }
end

-- 見出しに添える文。一時退避は再出撃を待つことと予備兵、再出撃は出た拠点と予備兵、予備兵なしの一時退避と撤退は理由、補充の
-- 帰還は帰る再編先（予備兵の数は書かない。#181 の PM判断 2026-10-22 18:46）。敵将の撃破は添えない（空の文。見出しだけを出す）
function GundanNotice.detailOf(notice: Notice): string
	-- 何人かをまとめた一時退避（tookuMatomeOf）は、将ごとの予備兵が違うので添えない
	if notice.kind == "Taihi" and (notice.ninzu or 1) > 1 then
		return ""
	elseif notice.kind == "Taihi" then
		return Moji.get("GundanNotice.Taihi.Detail", { yobihei = heisuText(notice.yobihei) })
	elseif notice.kind == "Saishutsugeki" then
		local yobihei = heisuText(notice.yobihei)
		return if notice.saki
			then Moji.get("GundanNotice.Saishutsugeki.Detail", { saki = notice.saki, yobihei = yobihei })
			else Moji.get("GundanNotice.Saishutsugeki.DetailNoSaki", { yobihei = yobihei })
	elseif notice.kind == "Fuka" then
		return Moji.get("GundanNotice.Fuka.Detail")
	elseif notice.kind == "Kikan" then
		return if notice.saki
			then Moji.get("GundanNotice.Kikan.Detail", { saki = notice.saki })
			else Moji.get("GundanNotice.Kikan.DetailNoSaki")
	elseif
		notice.kind == "Uchitori"
		or notice.kind == "Kyoteki"
		or notice.kind == "Kyuchi"
		or notice.kind == "Utareta"
	then
		return ""
	end
	return Moji.get("GundanNotice.Tettai.Detail")
end

-- 1 枚にまとめた敵将の撃破の札の中身
export type UchitoriMatome = {
	-- 並べる表示名（届いた順。同じ表示名は 1 回）
	names: { string },
	-- まとめた将（軍団 ID。無ければ表示名）
	sho: { [string]: boolean },
	-- まとめた将の数
	kazu: number,
}

-- 見出しに名前を並べる将の数（超えた分の名前は並べず、数だけを添える。知らせの枠の幅に収める）
local UCHITORI_NAMES = 3

function GundanNotice.uchitoriNew(): UchitoriMatome
	return { names = {}, sho = {}, kazu = 0 }
end

-- 1 枚にまとめた札 matome に、敵将の撃破の知らせ notice を入れる。中身が増えたら true。同じ将の 2 回目（倒した時と、
-- 残った兵が尽きた時）は増やさず false（札の文も読ませる秒数も変えない）
function GundanNotice.uchitoriIreru(matome: UchitoriMatome, notice: Notice): boolean
	local kagi = notice.id or notice.name
	if matome.sho[kagi] then
		return false
	end
	matome.sho[kagi] = true
	matome.kazu += 1
	if not table.find(matome.names, notice.name) then
		table.insert(matome.names, notice.name)
	end
	return true
end

-- 1 枚にまとめた敵将の撃破の札の見出しに並べる名前（UCHITORI_NAMES 人まで）
function GundanNotice.uchitoriNaOf(matome: UchitoriMatome): string
	local narabu: { string } = {}
	for index = 1, math.min(#matome.names, UCHITORI_NAMES) do
		narabu[index] = matome.names[index]
	end
	return GundanNotice.narabiOf(narabu)
end

-- 1 枚にまとめた敵将の撃破の札の見出し。1 人なら今までどおり「{名前}を撃破！」（titleOf と同じ）。2 人からは名前を
-- 「・」で並べて数を添える（「岩爺・近習を撃破！ ×2」。拠点の制圧の「拠点制圧 ×2」と同じ形。新しい文は足さない）
function GundanNotice.uchitoriTitleOf(matome: UchitoriMatome): string
	local shown = GundanNotice.uchitoriNaOf(matome)
	return if matome.kazu >= 2
		then Moji.get("GundanNotice.Uchitori.TitleCount", { name = shown, count = matome.kazu })
		else Moji.get("GundanNotice.Uchitori.Title", { name = shown })
end

-- 敵将の撃破の札（Uchitori。「{名前}を撃破！」）と撃破した人の台詞を、軍団の退場（残った兵が尽きる）を待たずに、倒した
-- 瞬間に出すか（#213 の PM判断 2026-11-30。本人 2026-11-30「歓声と同じく出す」。撃破そのものに付ける共通動作で、
-- ステージ・人物・段では分けない）。ima は撃破を帳簿に通した後の軍団の様子、gun は将の軍、kieta は幻として消えたか
-- - 予備兵なしの一時退避（Fuka。兵は戦場に残っているが、再起の元の予備兵が無い）へ移った相手の軍の将だけ true
-- - 予備兵があって再起する将（Taihi。伊賀1）は今までどおり「一時退避」だけ
-- - true の将の「一時退避 / 予備兵なし」の札は、同じ撃破で重ねない（gekihaZumiOf）
-- - その場で退場した将（Tettai）は、同じ処理の中で退場の知らせが「{名前}を撃破！」を出すので、ここでは出さない（重ねない）
-- - 自分の軍の将と、幻として消えた将は出さない
function GundanNotice.sokuUchitoriOf(ima: Yosu, gun: string, playerGun: string, kieta: boolean): boolean
	return Gun.isGun(gun) and gun ~= playerGun and not kieta and ima == "Fuka"
end

-- 敵の将の撃破の合図（Remotes.NotifyGundan の 2 つ目の値。1 つ目は nil）
GundanNotice.GEKIHA_AIZU = "Gekiha"

-- 軍 gun の将（上忍と首領）が倒されたときに、軍 playerGun のプレイヤーへ撃破の合図を送るか。相手の軍の将ならいつでも送る。
-- kieta は、倒されたのでなく幻として消えたか（JoninService.kesu）。消えた将と自分の軍の将は送らない
function GundanNotice.gekihaAizuKa(gun: string, playerGun: string, kieta: boolean): boolean
	return Gun.isGun(gun) and gun ~= playerGun and not kieta
end

-- 届いた値（Remotes.NotifyGundan の 2 つ目の値）が撃破の合図か
function GundanNotice.isGekihaAizu(value: unknown): boolean
	return value == GundanNotice.GEKIHA_AIZU
end

-- 撃破の合図の 3 つ目の値 value が「この撃破でその将の札を送った」か（#381）。true のときだけ。省いた値・ほかの値は札なし
-- （クライアントが倒した時に歓声を鳴らす）
function GundanNotice.gekihaFudaOf(value: unknown): boolean
	return value == true
end

-- 自分の軍の拠点の制圧の合図（Remotes.NotifyGundan の 2 つ目の値。1 つ目は nil、3 つ目は制圧した拠点 ID）。
-- #225 の PM判断 2026-11-30（本人 2026-11-30「おすすめですすめていいよ」）: 自分の軍が拠点を制圧した時の音と札
-- 「拠点制圧」は、いかなるときも出す（敵の将の撃破の歓声と同じ共通動作）。拠点の軍の Attribute の変化でなく、制圧の
-- 出来事（KyotenService.seiatsu）に付ける。クライアントの HikeiNoticeController が捨てない知らせとして札を出し、
-- 札が画面に出た時に制圧の音が鳴る（#381）
GundanNotice.SEIATSU_AIZU = "Seiatsu"

-- 軍 gun が拠点を制圧したときに、軍 playerGun のプレイヤーへ制圧の合図を送るか。自分の軍の制圧ならいつでも送る
-- （ステージ・拠点・誰が落としたかでは分けない）。相手の軍の制圧（自分の軍の拠点の陥落）は送らない（#225 の open 2）
function GundanNotice.seiatsuAizuKa(gun: string, playerGun: string): boolean
	return Gun.isGun(gun) and gun == playerGun
end

-- 届いた値（Remotes.NotifyGundan の 2 つ目の値）が制圧の合図か
function GundanNotice.isSeiatsuAizu(value: unknown): boolean
	return value == GundanNotice.SEIATSU_AIZU
end

-- 届いた値を知らせとして受け付けるか
function GundanNotice.isNotice(value: unknown): boolean
	if type(value) ~= "table" then
		return false
	end
	local notice = value :: { [string]: unknown }
	if not table.find(GundanNotice.kinds, notice.kind :: any) or not Gun.isGun(notice.gun) then
		return false
	end
	if type(notice.name) ~= "string" or #(notice.name :: string) == 0 or type(notice.yobihei) ~= "number" then
		return false
	end
	if notice.id ~= nil and type(notice.id) ~= "string" then
		return false
	end
	if notice.ninzu ~= nil and type(notice.ninzu) ~= "number" then
		return false
	end
	if notice.jakutai ~= nil and type(notice.jakutai) ~= "string" then
		return false
	end
	if notice.jonin ~= nil and type(notice.jonin) ~= "string" then
		return false
	end
	if notice.ichi ~= nil and not ObiTooku.isPoint(notice.ichi) then
		return false
	end
	if notice.by ~= nil and type(notice.by) ~= "number" then
		return false
	end
	return notice.saki == nil or type(notice.saki) == "string"
end

-- 遠い一時退避・予備兵なし（ObiTooku の Matomeru。同じ種類・同じ軍）の知らせ notices（届いた順。名前は今の言語に解いたもの）を、
-- 1 枚の札の知らせにまとめる（#561）。1 件ならそのまま。同じ将（軍団 ID。無ければ名前）は後のものだけを残す。名前は
-- 「令・紫苑」と並べ、長ければ「令ら3人」（matomeNameOf）。同じ表示名の別の将は「岩爺ら3人」。上忍の ID は持たない
-- （1 人の上忍の知らせでない）。予備兵は最後の知らせの値（一時退避は 2 人から添え書きを出さない。detailOf）
function GundanNotice.tookuMatomeOf(notices: { Notice }): Notice
	local sho: { Notice } = {}
	for _, notice in notices do
		local kagi = notice.id or notice.name
		for index = #sho, 1, -1 do
			if (sho[index].id or sho[index].name) == kagi then
				table.remove(sho, index)
			end
		end
		table.insert(sho, notice)
	end
	local ato = sho[#sho]
	if #sho <= 1 then
		return ato
	end
	local names: { string } = {}
	for _, notice in sho do
		if not table.find(names, notice.name) then
			table.insert(names, notice.name)
		end
	end
	local matome = table.clone(ato)
	matome.name = if #names < #sho
		then Moji.get(RA_KEY, { name = names[1], ninzu = #sho })
		else GundanNotice.matomeNameOf(names)
	matome.ninzu = #sho
	matome.id = nil
	matome.jonin = nil
	return matome
end

-- 2 つの知らせが同じ上忍のものか（持っている退避の知らせを、同じ上忍の次の知らせで捨てる。HikeiNoticeController）。
-- joninA・joninB は知らせの上忍のキャラクター ID（Notice の jonin）、nameA・nameB は名前。どちらにも ID があれば ID で比べる
-- （#424。名前は受けた時の言語に解いてあるので、言語を切り替える途中に届いた 2 つは同じ上忍でも合わない）。ID の無い知らせ
-- （何人かをまとめた窮地の知らせなど）が混ざれば、今までどおり名前で比べる
function GundanNotice.onajiJonin(joninA: string?, nameA: string, joninB: string?, nameB: string): boolean
	if joninA ~= nil and joninB ~= nil then
		return joninA == joninB
	end
	return nameA == nameB
end

-- 届いた知らせの名前（上忍・首領・拠点。サーバーは名前の符号で送る。#392）を、今の言語の名前に解いた写しを返す。
-- 受けた所（HikeiNoticeController）で 1 回通し、その後の見出し・並べる鍵・幅の計算は、解いた名前だけを見る。
-- 上忍の ID（jonin）はそのまま写す（台詞の話者との照らしと、同じ上忍の知らせかは ID で比べる。#424）
function GundanNotice.yomu(notice: Notice): Notice
	local yonda = table.clone(notice)
	yonda.name = Moji.toku(notice.name)
	yonda.saki = if notice.saki then Moji.toku(notice.saki) else nil
	return yonda
end

return GundanNotice
