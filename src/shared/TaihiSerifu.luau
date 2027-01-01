--!strict
-- 倒れた上忍本人の台詞（#125 の PM判断 2026-11-05 21:22）。一時退避と最終離脱で候補を分け、軍団の帳簿の様子の移り
-- （GundanNotice.Yosu）から出す1本を選ぶ。Roblox の API は使わない。文は Serifu.luau、数値は Config.luau の TaihiSerifu 節にある。
-- サーバーの SenkyoSerifuService が選んで SerifuService.play で出し、クライアントの SerifuController が順番待ちを整理する。
--
-- - 一時退避は、戦場（Ikiteru）から再起待ち（Taihi か Fuka）へ移ったとき。戦場へ戻る（再起）までを1つの退避として1本だけ出す。
--   Taihi と Fuka の行き来（予備兵が尽きた・伏兵の返却で戻った）と、HP0 の重なった知らせは同じ退避なので出さない
-- - 最終離脱は、退場（Tettai。帳簿の Taijo）へ移ったとき。上忍ごとに1回だけ。HP0・予備兵なし・安全な再起先が無い待ちでは出さない
-- - SenkyoSerifu の「1回のステージで1回だけ」は使わない。再起の後の次の退避でも1本出し、話者の直前の文を避けて別の候補を出す。
--   同じ組を使う上忍が続いても同じ文が続かないよう、組で最後に出た文もできれば避ける
-- - 予備兵なしの一時退避（Fuka）は戻れるとは限らないので、戻ると約束する文（modoru）を選ばない（GundanNotice の Fuka と同じ扱い）
-- - 組は人物で引く（kumiNameOf。Characters.honninOf。#229 の PM判断 2026-12-01、本人「共通部品を使いつつ、セリフを
--   カスタマイズできるようにしといて」）。同じ人物の別の出会いとして ID を分けた役（伊賀2 の新しい配置の七の砦・十一の砦の
--   岩爺など）は、最初の出会いの ID の組を使うので、出会いを足しても KUMI_OF に書き足さない。人物の台詞を変えるときは、
--   KUMI に人物の組を足して KUMI_OF の人物の行をそこへ向けるだけ（選ぶ・並べる・捨てる処理は共通のまま）。
--   直前の文と最終離脱の記憶は、今までどおり出会いの ID ごと
-- - 文を本人の指定で絞った組（shibori。岩爺・咲耶は一時退避も最終離脱も「一時撤退する...」の 1 本）は、続けて同じ文が
--   出る（指定どおり）。狐白（#230）は 2 本ずつで、予備兵なしの一時退避でも 2 本とも選べる。一時退避と最終離脱が同じ文でも
--   ID は分ける（下の順番待ちの整理が ID で種類を見分ける。同じ ID にすると、最終離脱に期限が付き、一時退避が前へ割り込む）
-- - ステージで黙らせる人物（Stages.luau の mugon）は、組があっても出さない（erabu の mugon）。今は甲賀1 の狐白の分身
--   だけ（#590。伊賀2 の新しい配置の最初の出会いの咲耶・狐白は、#229 の PM判断 2026-12-01 で外した。本人の「元気なく
--   『一時撤退する...』って言わせてね」が新しい）。退避・撤退の札は Stages.luau の tettaiFudaNashi で別に止める
-- - 最終離脱は上忍ごとに 1 回だけ。出し直しで言い直す組（組の欄 iinaosu。人物の組だけに立てる）の上忍は、退場した後に
--   出し直されたら（無限の追手。GundanService.dashinaosu）、次に倒れた時にまた言う（wasureruSaigo。#229 の受け入れ条件
--   「無限の追手の咲耶も同じに言う」。追手は最初の出会いと同じ ID）。欄を立てていない組（名の無い上忍）は、出し直されても
--   1 回だけ（#229 の PM判断 2026-12-01 20:15。1 分ごとの追手で同じ文が続くため）
-- - 最終離脱は物語の上の死と断定しない。上忍を増やしたら KUMI_OF に足す（check が配置の上忍の漏れを見つける）。首領は再起しないので
--   置かない（決着の台詞は #126）
--
-- 順番待ちの整理（クライアントの SerifuController は ireru で入れ、tsugi で次の1本を取り出す）
-- - 待っている一時退避は、同じ話者の一時退避か最終離脱が届いたら外す（古い退避を最終離脱の後ろへも手前へも残さない）
-- - 待っている一時退避は MachiMax 秒を過ぎたら出さない（kigenGire）。同時に何人も倒れても短い順番待ちで終わる。
--   MachiMax は、将を倒した時の順（札 → 討ち取り → 本人。ObiJun.SHO_GEKIHA_JUN）で本人の一時退避が出るまでの秒
--   （出ている 1 本の残り + 札 + 討ち取り）より長くしてある（#213 の PM判断 2026-12-02 09:55。Config.luau の TaihiSerifu 節）
-- - 順番待ちがいっぱいのときは、最終離脱と討ち取りの台詞を押し出さず、ほかの一番古い台詞を外す
-- - 最終離脱と討ち取りの台詞は、待っている一般の台詞（戦況の台詞・一時退避・差し込み）より前へ入れ、先に待っている
--   最終離脱と討ち取りの台詞の後ろに並ぶ（#125 の PM判断 2026-11-05 22:59。古い一般の台詞の後ろに長く残さない）。
--   出している1本は切らず、全文を最後まで（Serifu.battleTime）出す。ほかの台詞は届いた順のまま末尾へ
-- - 目標の指示（Mokuhyo.luau。#184 の PM判断 2026-11-11）も押し出さない（nokosu）。ただし前へは割り込ませず、届いた順の
--   まま末尾へ入れる（先に届いた台詞を読み終えてから出す）
-- - 物語の行（Serifu.isMonogatari。開始の会話のシーンの行と、ステージの台本の1回だけの行）も押し出さず、届いた順のまま
--   末尾へ入れる（#184 の PM判断 2026-11-12 17:48「8本の待ち上限を超えるときも物語行と目標を黙って落とさず」。数は台本の
--   行数まで）
-- - 最終離脱の台詞は、待っている物語の行と目標の指示を追い越さない（同じ PM判断「離脱を告げた後に在戦の到着台詞が
--   出る逆転を避ける」。先に届いた到着の台詞や目標の後ろに並び、その後ろの一般の台詞よりは前へ入る）
-- - 討ち取りの台詞は、先に待っている討ち取りの台詞の後ろ（無ければ先頭）へ入れる。待っている倒れた本人の台詞（最終離脱も
--   一時退避も）、目標の指示、物語の行（最終離脱を受ける行＝ハヤテの B28 も）、一般の台詞を追い越す（#213 の PM判断
--   2026-12-01 17:30「将を倒した時の帯は 札 → 討ち取りの台詞 → 本人の台詞」と 2026-12-02 09:55「討ち取りは札の直後で、
--   待っている目標の指示・台本の行より先」。順は ObiJun.SHO_GEKIHA_JUN。#184 の PM判断 2026-11-12 17:48 の「追い越さない」は
--   討ち取りだけ外した。前は #125 の PM判断 2026-11-05 22:59 の 本人 → 討ち取り → 受ける行）。出している 1 本は
--   切らないので、本人の台詞をもう出していれば、その後ろに出る。本人の台詞と目標・物語の行の間の順は変えない
-- - 「先に出す」台詞（Serifu.isSakidashi。#365 の窮地の不覚の台詞。Studio で、順番待ちの後ろに回って「救え」より後に出た）は、
--   待っている一般の台詞・一時退避・物語の行・目標の指示・間より前へ入れる。先に待っている最終離脱・討ち取り・「先に出す」
--   台詞は追い越さず、その一番後ろの次に並ぶ（ichi）。押し出さない（nokosu。後から届く最終離脱はその後ろに並ぶ）。
--   順番待ちの先頭で待っている間、出している台詞が一般の戦闘の台詞（一時退避も）なら、出してから SakiKiriageByo 秒で
--   切り上げて替える（kiriageOf。物語の行・最終離脱・討ち取り・「先に出す」台詞は切らずに終わるのを待つ。先頭が討ち取りの
--   間は切らない）。その前に帯へ出してよい知らせは、敵の将の撃破の札だけ（fudaDake。目標の指示も割り込ませない）
-- - 今の状態と矛盾する台詞（前提にする将が最終離脱した・拠点の危機が解けた。SerifuMujun.luau）は、物語の行でも待ちから
--   外す（#184 の PM判断 2026-11-13「古い危機や離脱済み人物の行を無条件に残さない」。harau）。順は変えない

local Characters = require("./Characters")
local Config = require("./Config")
local GundanNotice = require("./GundanNotice")
local Mokuhyo = require("./Mokuhyo")
local ObiJun = require("./ObiJun")
local RemoteSchema = require("./RemoteSchema")
local SenkyoSerifu = require("./SenkyoSerifu")
local Serifu = require("./Serifu")

-- 台詞の1本
export type Line = {
	-- 台詞 ID（Serifu.luau の表の ID）
	id: string,
	hyojo: RemoteSchema.Hyojo,
	-- 戻ると約束する文か。予備兵なしの一時退避では選ばない
	modoru: boolean?,
}

-- 上忍が使う一時退避と最終離脱の候補
export type Kumi = {
	taihi: { Line },
	saigo: { Line },
	-- 文の本数を本人の指定で絞った組か（#229。岩爺・咲耶は 1 本だけ。#230 の狐白は 2 本ずつ）。続けて同じ文が出てよいので、check は本数の下限
	-- （一時退避 3 本・予備兵なしで選べる文 2 本）を見ず、どちらも 1 本以上あることだけを見る。省くと下限を見る
	shibori: boolean?,
	-- 出し直しで言い直す組か（#229 の PM判断 2026-12-01 20:15）。立てた組の上忍は、退場した後に出し直されたら、次に倒れた時に
	-- また最終離脱の台詞を言う（wasureruSaigo）。省くと、出し直されても最終離脱は 1 回だけ
	iinaosu: boolean?,
	-- もう戻れない時に、退場を待たずに最終離脱の行（saigo）を 1 度だけ言う組か（#590 のゴコウ）。立てた組の上忍は、兵が残っていて
	-- 予備兵なしの一時退避（Fuka）が先でも最終離脱の行を言い、その兵が尽きて最終離脱へ移っても黙る（同じ人が 2 度捨て台詞を
	-- 言わない）。最終離脱の行を使うのは、一時退避の行だと、順番を待つ間に最終離脱へ移った時に捨てられる（SerifuMujun）ため。
	-- 再出撃できる一時退避（Taihi）では、一時退避の行（taihi）を言う（#652）。再出撃しない将の組なら taihi は空でよく、その時は
	-- 倒れた時にいつでも最終離脱の行を言う
	ichido: boolean?,
	-- その上忍が出撃の中で始めて一時退避する時だけ言う文（#703 の金鬼）。省くと、始めから候補（taihi）の中から選ぶ
	hajime: Line?,
}

export type Kikkake = "Taihi" | "Saigo"

-- 1回の出撃の間に覚えること
export type State = {
	-- 話者ごとの、直前の一時退避の文
	hanashiMae: { [string]: string },
	-- 組ごとの、最後に出た文（一時退避と最終離脱で別に覚える）
	kumiMae: { [string]: string },
	-- 最終離脱を出した話者
	saigo: { [string]: boolean },
}

local TaihiSerifu = {}

-- 討ち取りの台詞（UchitoriService）。順番待ちから押し出さない
local UCHITORI_ID = "Uchitori"

local KUMI: { [string]: Kumi } = {
	-- アトザの弟。豪快で兄に忠実（docs/story/iga-1.md の B12・B25、NINJAMCP #029）
	Aun = {
		taihi = {
			{ id = "TaihiAun1", hyojo = "Ikari" },
			{ id = "TaihiAun2", hyojo = "Ikari" },
			{ id = "TaihiAun3", hyojo = "Kumon", modoru = true },
		},
		saigo = { { id = "Iga1B12", hyojo = "Kumon" } },
	},
	-- 赤い瞳の瞳術。冷静で不敵（docs/story/iga-1.md の B13・B26、NINJAMCP #024）
	Karma = {
		taihi = {
			{ id = "TaihiKarma1", hyojo = "Tsujo" },
			{ id = "TaihiKarma2", hyojo = "Tsujo" },
			{ id = "TaihiKarma3", hyojo = "Ikari", modoru = true },
		},
		saigo = { { id = "Iga1B13", hyojo = "Kumon" } },
	},
	-- 伊賀3 で味方の部隊を率いるアトザ（#252 の do 2。伊賀1 では首領で組が無い。ステージの組 STAGE_KUMI_OF で引く）
	AtozaIga3 = {
		taihi = {
			{ id = "TaihiAtoza1", hyojo = "Ikari" },
			{ id = "TaihiAtoza2", hyojo = "Kumon" },
			{ id = "TaihiAtoza3", hyojo = "Ikari", modoru = true },
		},
		saigo = { { id = "SaigoAtoza", hyojo = "Kumon" } },
	},
	-- 伊賀3 のカルマ（#252 の do 2）。伊賀1 の行（一時退避 TaihiKarma1〜3・最終離脱 Iga1B13）はプレイヤーの敵としての文なので、
	-- 一時退避も最終離脱も城を攻める味方としての文（#328）
	KarmaIga3 = {
		taihi = {
			{ id = "TaihiKarmaMikata1", hyojo = "Tsujo" },
			{ id = "TaihiKarmaMikata2", hyojo = "Tsujo" },
			{ id = "TaihiKarmaMikata3", hyojo = "Ikari", modoru = true },
		},
		saigo = { { id = "SaigoKarmaIga3", hyojo = "Kumon" } },
	},
	-- 伊賀3 で味方の部隊を率いる令・結・餡音・紫苑（#328。ステージの組 STAGE_KUMI_OF で引く）。文は岩爺のいる城を攻める
	-- 場面のものなので、人物の行（KUMI_OF）でなく伊賀3 だけで引く。伊賀2 の 4 人は付いてくる人物で、退避の台詞を出さない
	ReiIga3 = {
		taihi = {
			{ id = "TaihiRei1", hyojo = "Kumon" },
			{ id = "TaihiRei2", hyojo = "Kumon" },
			{ id = "TaihiRei3", hyojo = "Tsujo", modoru = true },
		},
		saigo = { { id = "SaigoRei1", hyojo = "Kumon" } },
	},
	YuiIga3 = {
		taihi = {
			{ id = "TaihiYui1", hyojo = "Kumon" },
			{ id = "TaihiYui2", hyojo = "Odoroki" },
			{ id = "TaihiYui3", hyojo = "Tsujo", modoru = true },
		},
		saigo = { { id = "SaigoYui1", hyojo = "Kumon" } },
	},
	AnneIga3 = {
		taihi = {
			{ id = "TaihiAnne1", hyojo = "Kumon" },
			{ id = "TaihiAnne2", hyojo = "Odoroki" },
			{ id = "TaihiAnne3", hyojo = "Yorokobi", modoru = true },
		},
		saigo = { { id = "SaigoAnne1", hyojo = "Kumon" } },
	},
	ShionIga3 = {
		taihi = {
			{ id = "TaihiShion1", hyojo = "Odoroki" },
			{ id = "TaihiShion2", hyojo = "Kumon" },
			{ id = "TaihiShion3", hyojo = "Kumon", modoru = true },
		},
		saigo = { { id = "SaigoShion1", hyojo = "Kumon" } },
	},
	-- 伊賀4 の味方の将（#484 の本人の依頼 2026-12-10。ステージの組 STAGE_KUMI_OF で引く）。岩爺と咲耶は正気に戻った文
	-- （伊賀2・3 の人物の組 Ganzi・Sakuya の「一時撤退する...」は操られていた時の文で、そのまま）。咲耶は天真爛漫。
	-- アトザ・カルマ・令は、伊賀3 の組の 1 本目（城を攻める文）だけ伊賀4 の文に替え、ほかは伊賀3 の行。表情は伊賀3 の組にそろえた
	GanziIga4 = {
		taihi = {
			{ id = "TaihiIga4Ganzi1", hyojo = "Kumon" },
			{ id = "TaihiIga4Ganzi2", hyojo = "Kumon" },
			{ id = "TaihiIga4Ganzi3", hyojo = "Tsujo", modoru = true },
		},
		saigo = { { id = "SaigoGanziIga4", hyojo = "Kumon" } },
	},
	SakuyaIga4 = {
		taihi = {
			{ id = "TaihiIga4Sakuya1", hyojo = "Odoroki" },
			{ id = "TaihiIga4Sakuya2", hyojo = "Ikari" },
			{ id = "TaihiIga4Sakuya3", hyojo = "Yorokobi", modoru = true },
		},
		saigo = { { id = "SaigoSakuyaIga4", hyojo = "Kumon" } },
	},
	AtozaIga4 = {
		taihi = {
			{ id = "TaihiIga4Atoza1", hyojo = "Ikari" },
			{ id = "TaihiAtoza2", hyojo = "Kumon" },
			{ id = "TaihiAtoza3", hyojo = "Ikari", modoru = true },
		},
		saigo = { { id = "SaigoAtoza", hyojo = "Kumon" } },
	},
	KarmaIga4 = {
		taihi = {
			{ id = "TaihiIga4Karma1", hyojo = "Tsujo" },
			{ id = "TaihiKarmaMikata2", hyojo = "Tsujo" },
			{ id = "TaihiKarmaMikata3", hyojo = "Ikari", modoru = true },
		},
		saigo = { { id = "SaigoKarmaIga3", hyojo = "Kumon" } },
	},
	ReiIga4 = {
		taihi = {
			{ id = "TaihiIga4Rei1", hyojo = "Kumon" },
			{ id = "TaihiRei2", hyojo = "Kumon" },
			{ id = "TaihiRei3", hyojo = "Tsujo", modoru = true },
		},
		saigo = { { id = "SaigoRei1", hyojo = "Kumon" } },
	},
	-- 名の無い伊賀の上忍（部隊を率いる将）
	Iga = {
		taihi = {
			{ id = "TaihiIga1", hyojo = "Kumon" },
			{ id = "TaihiIga2", hyojo = "Kumon" },
			{ id = "TaihiIga3", hyojo = "Tsujo", modoru = true },
		},
		saigo = {
			{ id = "SaigoIga1", hyojo = "Kumon" },
			{ id = "SaigoIga2", hyojo = "Kumon" },
		},
	},
	-- 名の無い風魔の上忍（部隊を率いる将）
	Fuma = {
		taihi = {
			{ id = "TaihiFuma1", hyojo = "Ikari" },
			{ id = "TaihiFuma2", hyojo = "Kumon" },
			{ id = "TaihiFuma3", hyojo = "Ikari", modoru = true },
		},
		saigo = {
			{ id = "SaigoFuma1", hyojo = "Kumon" },
			{ id = "SaigoFuma2", hyojo = "Kumon" },
		},
	},
	-- 名の無い甲賀の上忍（#159 の伊賀3「甲賀の城 総攻め」の仮の将。今は門の前の搦手番・水門番だけ）。開発の仮の文で、本数は
	-- 仮の範囲に絞る（PM判断 2026-12-03 14:20「台詞の確定はしない。仮の 1〜3 行まで」）。敵将 5 人（於兎・宇迦・おえん・
	-- コンガ・イズナ）は下の人物の組に分けた（#324。本人「上忍はそのままでいい」で、この組の文は変えない）
	Koga = {
		taihi = {
			{ id = "TaihiKoga1", hyojo = "Kumon" },
			{ id = "TaihiKoga2", hyojo = "Ikari", modoru = true },
		},
		saigo = { { id = "SaigoKoga1", hyojo = "Kumon" } },
		shibori = true,
	},
	-- 伊賀3 の甲賀の敵将 5 人の人物の組（#324。於兎・宇迦・おえん・コンガ・イズナ。開発の仮の文）。岩爺の命で不本意ながら
	-- 戦っている。戻ると約束する文（modoru）を置かず、本数は絞る（shibori。一時退避 2 本）。
	-- 於兎・宇迦・おえんは 1 回だけ、イズナは予備兵が残る限り（本人 2026-12-28）再出撃する（#366。一時退避もこの 2 本から。再出撃に合わせた文は
	-- #324 とそろえる時に足す）。コンガは再起しない。
	-- 兵器の出し直しでまた出るコンガ（大手番）は、出し直しで言い直す（iinaosu。最終離脱を 2 本）。イズナ（二丸番）の欄は、
	-- 6 段の衝車の出し直しがあった時のもの（今は出し直されないので効かない）
	Oto = {
		taihi = {
			{ id = "TaihiOto1", hyojo = "Kumon" },
			{ id = "TaihiOto2", hyojo = "Odoroki" },
		},
		saigo = { { id = "SaigoOto1", hyojo = "Kumon" } },
		shibori = true,
	},
	Uka = {
		taihi = {
			{ id = "TaihiUka1", hyojo = "Kumon" },
			{ id = "TaihiUka2", hyojo = "Tsujo" },
		},
		saigo = { { id = "SaigoUka1", hyojo = "Kumon" } },
		shibori = true,
	},
	Oen = {
		taihi = {
			{ id = "TaihiOen1", hyojo = "Kumon" },
			{ id = "TaihiOen2", hyojo = "Odoroki" },
		},
		saigo = { { id = "SaigoOen1", hyojo = "Kumon" } },
		shibori = true,
	},
	Konga = {
		taihi = {
			{ id = "TaihiKonga1", hyojo = "Kumon" },
			{ id = "TaihiKonga2", hyojo = "Tsujo" },
		},
		saigo = {
			{ id = "SaigoKonga1", hyojo = "Kumon" },
			{ id = "SaigoKonga2", hyojo = "Kumon" },
		},
		shibori = true,
		iinaosu = true,
	},
	Izuna = {
		taihi = {
			{ id = "TaihiIzuna1", hyojo = "Kumon" },
			{ id = "TaihiIzuna2", hyojo = "Tsujo" },
		},
		saigo = {
			{ id = "SaigoIzuna1", hyojo = "Kumon" },
			{ id = "SaigoIzuna2", hyojo = "Kumon" },
		},
		shibori = true,
		iinaosu = true,
	},
	-- 人物の組（#229 の PM判断 2026-12-01）。岩爺と咲耶は、逃走（一時退避）でも撃破（最終離脱）でも、元気なく「一時撤退する...」
	-- （本人の依頼 2026-12-01。表情は 5 種の中で元気の無い Kumon）。戻るとは約束しない文なので modoru は付けない。
	-- 2 人を別の組にしてあるので、人物ごとに文を足せる・変えられる。人物の組は、出し直しで言い直す（iinaosu）
	Ganzi = {
		taihi = { { id = "TaihiGanzi1", hyojo = "Kumon" } },
		saigo = { { id = "SaigoGanzi1", hyojo = "Kumon" } },
		shibori = true,
		iinaosu = true,
	},
	Sakuya = {
		taihi = { { id = "TaihiSakuya1", hyojo = "Kumon" } },
		saigo = { { id = "SaigoSakuya1", hyojo = "Kumon" } },
		shibori = true,
		iinaosu = true,
	},
	-- 狐白（#230 の PM判断 2026-12-01。本人の依頼 2026-12-01「こはくも、撃破時のセリフ変えて。こはくっぽくね」。開発の仮の文）。
	-- 短く冷たい口調で、変わり身の術。一時退避の 2 本目「…退く。次は本物が行く。」に、戻ると約束する印（modoru）は
	-- 付けない（#230 の PM判断 2026-12-01 20:15。伊賀2 の狐白は予備兵なしでも七の砦・追手でまた出るので、文は嘘にならない）。
	-- 予備兵なしの一時退避（Fuka）でも 2 本を交互に言う。PM判断の 2 本ずつのままで、本数の下限（3 本）に足りないので
	-- 絞った組にする
	Kohaku = {
		taihi = {
			{ id = "TaihiKohaku1", hyojo = "Tsujo" },
			{ id = "TaihiKohaku2", hyojo = "Tsujo" },
		},
		saigo = {
			{ id = "SaigoKohaku1", hyojo = "Kumon" },
			{ id = "SaigoKohaku2", hyojo = "Kumon" },
		},
		shibori = true,
		iinaosu = true,
	},
	-- 伊賀4 の雑賀の将の久遠（#484 の本人 2026-12-10「くおんはロリババアっぽくね」。言い回しは老女、調子は若い娘）。
	-- 一時退避は 2 本で、戻ると約束する文を置かないので、本数を絞った組。表情は伊賀3 の敵将の組にそろえた
	Kuon = {
		taihi = {
			{ id = "TaihiKuon1", hyojo = "Kumon" },
			{ id = "TaihiKuon2", hyojo = "Ikari" },
		},
		saigo = { { id = "SaigoKuon1", hyojo = "Kumon" } },
		shibori = true,
	},
	-- 甲賀1 の西の陣のゴコウ（#590。親 #585 の表の「西のゴコウを倒す」。ノリノリの悪ガキ）。1 回だけ再出撃する（#652）ので、
	-- 戻ってこられる 1 度目は一時退避の文、もう戻れない時に「狐白先生に任せるか！」を 1 度だけ言う
	Goko = {
		taihi = { { id = "TaihiGoko1", hyojo = "Yorokobi", modoru = true } },
		saigo = { { id = "SaigoGoko1", hyojo = "Yorokobi" } },
		shibori = true,
		ichido = true,
	},
	-- 甲賀3 の金鬼（#703）。八の砦から何度でも戻る。面が外れた始めの 1 回だけ親 #690 の表の文で、次からは同じ人柄の短い 1 本
	KanaOni = {
		taihi = { { id = "TaihiKanaOni2", hyojo = "Odoroki" } },
		saigo = { { id = "SaigoKanaOni1", hyojo = "Kumon" } },
		hajime = { id = "TaihiKanaOni1", hyojo = "Odoroki" },
		shibori = true,
	},
	-- 甲賀3 の石舟斎（#708）。五の砦から何度でも戻る
	Sekishusai = {
		taihi = {
			{ id = "TaihiSekishusai1", hyojo = "Odoroki" },
			{ id = "TaihiSekishusai2", hyojo = "Kumon" },
		},
		saigo = { { id = "SaigoSekishusai1", hyojo = "Kumon" } },
		shibori = true,
	},
	-- 甲賀1 の味方の将（#590。ステージの組 STAGE_KUMI_OF で引く）。伊賀3 の敵将の組（Oto・Uka・Konga）は不本意に戦う文なので替える。
	-- 1 行ずつなので絞った組。再出撃する将だが、戻れるとは限らない時（予備兵なし）にも選ぶ文なので、戻るとは約束しない
	OtoKoga1 = {
		taihi = { { id = "TaihiKoga1Oto", hyojo = "Ikari" } },
		saigo = { { id = "SaigoKoga1Oto", hyojo = "Kumon" } },
		shibori = true,
	},
	UkaKoga1 = {
		taihi = { { id = "TaihiKoga1Uka", hyojo = "Kumon" } },
		saigo = { { id = "SaigoKoga1Uka", hyojo = "Kumon" } },
		shibori = true,
	},
	KongaKoga1 = {
		taihi = { { id = "TaihiKoga1Konga", hyojo = "Kumon" } },
		saigo = { { id = "SaigoKoga1Konga", hyojo = "Kumon" } },
		shibori = true,
	},
	-- 甲賀2（#660。ステージの組 STAGE_KUMI_OF で引く）。ゴコウは再出撃しないので、倒れた時に罠が開く合図の一言だけ。岩爺は首領で、
	-- 倒れたら負け。於兎・宇迦・コンガは、行きでも帰りでも通じる文
	GokoKoga2 = {
		taihi = {},
		saigo = { { id = "SaigoGoko2", hyojo = "Yorokobi" } },
		shibori = true,
		ichido = true,
	},
	-- 甲賀2 の関で待つ 2 度目のゴコウとシンラ（#678）。始めの出会いの文は罠が開く合図なので、出会いの ID で引いて替える。1 度目の
	-- シンラは倒れても黙る（組が無い）
	GokoSaiKoga2 = {
		taihi = {},
		saigo = { { id = "Koga2GokoSai2", hyojo = "Yorokobi" } },
		shibori = true,
		ichido = true,
	},
	ShinraSaiKoga2 = {
		taihi = {},
		saigo = { { id = "Koga2ShinraSai2", hyojo = "Kumon" } },
		shibori = true,
		ichido = true,
	},
	-- 甲賀2 の倒せる狐白（#656）。人物の組 Kohaku の「巻物は、必ずもらう」は場面に合わないので、出会いの ID で引いて替える（分身には
	-- 掛けない）
	KohakuKoga2 = {
		taihi = {},
		saigo = { { id = "SaigoKoga2Kohaku", hyojo = "Tsujo" } },
		shibori = true,
		ichido = true,
	},
	OtoKoga2 = {
		taihi = { { id = "TaihiKoga2Oto", hyojo = "Ikari" } },
		saigo = { { id = "SaigoKoga2Oto", hyojo = "Kumon" } },
		shibori = true,
	},
	UkaKoga2 = {
		taihi = { { id = "TaihiKoga2Uka", hyojo = "Kumon" } },
		saigo = { { id = "SaigoKoga2Uka", hyojo = "Kumon" } },
		shibori = true,
	},
	KongaKoga2 = {
		taihi = { { id = "TaihiKoga2Konga", hyojo = "Kumon" } },
		saigo = { { id = "SaigoKoga2Konga", hyojo = "Kumon" } },
		shibori = true,
	},
	-- 甲賀3 の味方のコンガ（#698）。甲賀2 の一時退避の「無理はするなって言われてるし」は、操られた岩爺が言わないので、甲賀1 の文にする
	KongaKoga3 = {
		taihi = { { id = "TaihiKoga1Konga", hyojo = "Kumon" } },
		saigo = { { id = "SaigoKoga2Konga", hyojo = "Kumon" } },
		shibori = true,
	},
	-- 甲賀3 の味方のイズナ（#707）。一時退避は伊賀3 の文のまま。最終離脱は、伊賀3 の文が敵の立場なので替える
	IzunaKoga3 = {
		taihi = {
			{ id = "TaihiIzuna1", hyojo = "Kumon" },
			{ id = "TaihiIzuna2", hyojo = "Tsujo" },
		},
		saigo = { { id = "SaigoKoga3Izuna", hyojo = "Kumon" } },
		shibori = true,
	},
	GanziKoga2 = {
		taihi = {},
		saigo = { { id = "SaigoKoga2Ganzi", hyojo = "Kumon" } },
		shibori = true,
		ichido = true,
	},
}

-- 上忍の人物の ID（Characters.honninOf。別の出会いとして ID を分けた役は最初の出会いの ID）から引く組。引くのは kumiNameOf
local KUMI_OF: { [string]: string } = {
	Aun = "Aun",
	Karma = "Karma",
	ShikenJonin1 = "Fuma",
	ShikenJonin2 = "Fuma",
	ShikenJonin3 = "Iga",
	ShikenJonin4 = "Fuma",
	ShikenJonin5 = "Fuma",
	ShikenJonin6 = "Iga",
	-- 加勢の上忍（#219 の PM判断 2026-12-01。加勢の上忍も名の無い敵の上忍と同じ台詞。表の書き漏れだった）
	KaseiJonin1 = "Fuma",
	KaseiJonin2 = "Fuma",
	KaseiJonin3 = "Fuma",
	-- 操作キャラクターに選ばれた味方の将の代わりに隊を率いる、名の無い上忍（#595）。名の無い味方の将の台詞（伊賀の組）を使う
	-- （甲賀の組は、城を守る敵将の台詞）
	KawariKoga1 = "Iga",
	KawariKoga2 = "Iga",
	-- 伊賀2 の岩爺・咲耶・狐白は人物の組（#229・#230）。人物で引くので、七の砦の 2 度目（KariGanziAto・KariSakuyaAto・
	-- KariKohakuAto）・十一の砦の罠（KariGanziGen1〜3）・無限の追手（最初の出会いと同じ ID）は書かなくても同じ組になる
	KariGanzi = "Ganzi",
	KariSakuya = "Sakuya",
	KariKohaku = "Kohaku",
	-- 伊賀2 の新しい配置の灰箱の仮の役（#159 の PM判断 2026-11-20）。岩爺の護衛と追手
	KariGoei1 = "Fuma",
	KariGoei2 = "Fuma",
	KariOite1 = "Fuma",
	KariOite2 = "Fuma",
	KariOite3 = "Fuma",
	-- 無限の追手（#212）の名の無い上忍の枠
	KariMugen1 = "Fuma",
	KariMugen2 = "Fuma",
	-- 伊賀3「甲賀の城 総攻め」の骨組み（#159 の PM判断 2026-12-03 14:20）。甲賀軍の敵将 5 人（於兎・宇迦・おえん・大手番の
	-- コンガ・二丸番のイズナ）は人物の組（#324）、名の無い搦手番・水門番は名の無い甲賀の上忍の組。
	-- 甲賀軍の岩爺・咲耶（KariGanziJo・KariSakuyaJo）は人物で引くので、書かなくても伊賀2 と同じ人物の組になる。
	-- 味方の部隊の将: 令・結・餡音・紫苑の人物の行は名の無い伊賀の上忍の組のまま（4 人は伊賀2 では付いてくる人物で、
	-- 退避の台詞を出さない）。伊賀3 では下のステージの組で、人物ごとの文を引く（#328）。カルマとアウンは伊賀1 と
	-- 同じ人物の組（カルマは伊賀3 だけステージの組）。アトザは組を足さない（伊賀1 では首領で、組が無いので最終離脱の行を出さない。Mokuhyo.spec。組は人物で
	-- 引くので、ここに足すと伊賀1 も変わる）。伊賀3 のアトザは、退避しても台詞を出さない
	KariOto = "Oto",
	KariUka = "Uka",
	KariOen = "Oen",
	KariKogaBan1 = "Koga",
	KariKogaBan2 = "Konga",
	KariKogaBan3 = "Koga",
	KariKogaBan4 = "Izuna",
	-- 窮地（#339）の伏兵の頭は名の無い甲賀の上忍の組
	KariKakomi1 = "Koga",
	KariKakomi2 = "Koga",
	KariKakomi3 = "Koga",
	KariKakomi4 = "Koga",
	KariKakomi5 = "Koga",
	KariRei = "Iga",
	KariYui = "Iga",
	KariAnne = "Iga",
	KariShion = "Iga",
	-- 伊賀4（#399）の連合軍の岩爺・咲耶（KariGanziRen・KariSakuyaRen）と雑賀の副将の狐白（KariKohakuSai）は人物で引くので、
	-- 書かなくても伊賀2 と同じ人物の組になる（伊賀4 だけは下のステージの組）。雑賀の敵将は久遠だけ人物の組（#484。久遠が
	-- 話すのは伊賀4 だけ）。ほかの雑賀の敵将と鉄砲頭の組はまだ無い
	KariKuon = "Kuon",
	-- 甲賀1 のゴコウ（#590）。狐白（KariKohakuKo）は人物で引く。分身（KariKohakuBun）はステージで黙らせる（Stages.luau の mugon）
	KariGoko = "Goko",
	-- 甲賀3 の金鬼（#703）。人物の ID は操作キャラクターの金鬼
	KanaOni = "KanaOni",
	-- 甲賀3 の石舟斎（#708）。人物の ID は操作キャラクターの石舟斎
	Sekishusai = "Sekishusai",
	-- 甲賀3 の名の無い伊賀の敵将・ハヤテ隊（6 人とも最初の ID で引く）・加勢の上忍（#698）。どれも名の無い伊賀の上忍の組
	KariIgaNishi = "Iga",
	KariIgaMae = "Iga",
	KariIgaHigashi = "Iga",
	KariIgaOte = "Iga",
	KariIgaRoku = "Iga",
	KariIgaHi1 = "Iga",
	KariIgaHi2 = "Iga",
	KariIgaHi3 = "Iga",
	KariHayateTai1 = "Iga",
	KaseiIga1 = "Iga",
	KaseiIga2 = "Iga",
	KaseiIga3 = "Iga",
}

-- ステージ ID から引く、そのステージだけ人物の組を替える表（人物の ID → 組の名前。#252 の do 2。12/03 17:10 の PM判断
-- 「退避・最終離脱をステージごとに組で引く」）。ここに無い人物は KUMI_OF。アウンは伊賀1 の「兄者、すまねえ…！」が伊賀3 にも
-- 合うので替えない。人物の ID の代わりに、別の出会いの ID も書ける（その出会いだけの文。人物の行より先に引く。#678）
local STAGE_KUMI_OF: { [string]: { [string]: string } } = {
	Iga3 = {
		Atoza = "AtozaIga3",
		Karma = "KarmaIga3",
		-- 令・結・餡音・紫苑は、岩爺のいる城を攻める場面の人物の文（#328）
		KariRei = "ReiIga3",
		KariYui = "YuiIga3",
		KariAnne = "AnneIga3",
		KariShion = "ShionIga3",
	},
	-- 伊賀4 の連合軍の味方の将（#484）。岩爺・咲耶は人物（honnin）の ID で書く（KariGanziRen・KariSakuyaRen の最初の出会い）。
	-- 結・餡音・紫苑は伊賀3 の組の文がそのまま合う。アウンは伊賀1 の組のまま
	Iga4 = {
		KariGanzi = "GanziIga4",
		KariSakuya = "SakuyaIga4",
		Atoza = "AtozaIga4",
		Karma = "KarmaIga4",
		KariRei = "ReiIga4",
		KariYui = "YuiIga3",
		KariAnne = "AnneIga3",
		KariShion = "ShionIga3",
	},
	-- 甲賀1 の味方の於兎・宇迦・コンガ（#590）。最初の出会い（伊賀3 の敵将）の ID で書く
	Koga1 = {
		KariOto = "OtoKoga1",
		KariUka = "UkaKoga1",
		KariKogaBan2 = "KongaKoga1",
	},
	-- 甲賀2（#660）。人物（honnin）の ID で書く。末尾が Sai の 2 行と狐白は、その出会いだけの文（#678）
	Koga2 = {
		KariGanzi = "GanziKoga2",
		KariOto = "OtoKoga2",
		KariUka = "UkaKoga2",
		KariKogaBan2 = "KongaKoga2",
		KariGoko = "GokoKoga2",
		KariGokoSai = "GokoSaiKoga2",
		KariShinraSai = "ShinraSaiKoga2",
		KariKohakuNe = "KohakuKoga2",
	},
	-- 甲賀3（#698）。敵の結・餡音・紫苑は、伊賀3 の組の文が、令のいる城を守る場面にもそのまま合う（伊賀4 と同じ）。味方の於兎・宇迦は
	-- 甲賀2 の組。岩爺は人物の組 Ganzi（操られていた時の文）のまま、令は黙らせる（Stages.luau の mugon）
	Koga3 = {
		KariYui = "YuiIga3",
		KariAnne = "AnneIga3",
		KariShion = "ShionIga3",
		KariOto = "OtoKoga2",
		KariUka = "UkaKoga2",
		KariKogaBan2 = "KongaKoga3",
		KariKogaBan4 = "IzunaKoga3",
	},
}

TaihiSerifu.kumi = KUMI
TaihiSerifu.kumiOfJonin = KUMI_OF
TaihiSerifu.stageKumiOf = STAGE_KUMI_OF

local TAIHI_IDS: { [string]: boolean } = {}
local SAIGO_IDS: { [string]: boolean } = {}
for _, kumi in KUMI do
	for _, line in kumi.taihi do
		TAIHI_IDS[line.id] = true
	end
	if kumi.hajime then
		TAIHI_IDS[kumi.hajime.id] = true
	end
	for _, line in kumi.saigo do
		SAIGO_IDS[line.id] = true
	end
end

function TaihiSerifu.new(): State
	return { hanashiMae = {}, kumiMae = {}, saigo = {} }
end

-- 上忍 characterId の組の名前。人物で引く（Characters.honninOf。同じ人物の別の出会いの ID は最初の出会いの組。人物の定義に
-- 別の出会いと書いていない ID は、その ID のまま引く）。組の無い上忍は nil。
-- kumiOf は引く表（省くと KUMI_OF。spec が、行を外した表で漏れの検査を確かめるのに渡す）
-- stageId を渡すと、そのステージの組（STAGE_KUMI_OF）を先に引く（その出会いの ID の行 → 人物の行の順）
function TaihiSerifu.kumiNameOf(characterId: string, kumiOf: { [string]: string }?, stageId: string?): string?
	local honnin = Characters.honninOf(characterId)
	local stageKumi = if stageId then STAGE_KUMI_OF[stageId] else nil
	local stageKumiName = if stageKumi then stageKumi[characterId] or stageKumi[honnin] else nil
	if stageKumiName then
		return stageKumiName
	end
	return (kumiOf or KUMI_OF)[honnin]
end

-- 退場した上忍 characterId が戦場へ出し直された（無限の追手。GundanService.dashinaosu。#212）。出し直しで言い直す組
-- （組の欄 iinaosu）の上忍なら、最終離脱を出した記憶を消して、次に倒れた時にまた最終離脱の台詞を言えるようにする
-- （#229。出し直された上忍は前の出会いと同じ ID）。欄を立てていない組の上忍と、組の無い上忍は何もしない（最終離脱は
-- 1 回だけのまま）。直前の文の記憶は残す（文が何本もある組は、前と別の文を選ぶ）
function TaihiSerifu.wasureruSaigo(state: State, characterId: string)
	local kumiName = TaihiSerifu.kumiNameOf(characterId)
	local kumi = if kumiName then KUMI[kumiName] else nil
	if kumi and kumi.iinaosu then
		state.saigo[characterId] = nil
	end
end

-- 台詞 ID が一時退避の文か
function TaihiSerifu.isTaihi(id: string): boolean
	return TAIHI_IDS[id] == true
end

-- 台詞 ID が最終離脱の文か
function TaihiSerifu.isSaigo(id: string): boolean
	return SAIGO_IDS[id] == true
end

-- 上忍の軍団の様子が mae から ima へ移ったときに出す台詞の種類。出さなければ nil
function TaihiSerifu.kikkakeOf(mae: GundanNotice.Yosu, ima: GundanNotice.Yosu): Kikkake?
	if mae == ima or mae == "Tettai" then
		return nil
	end
	if ima == "Tettai" then
		return "Saigo"
	end
	if mae == "Ikiteru" and (ima == "Taihi" or ima == "Fuka") then
		return "Taihi"
	end
	return nil
end

-- 候補から1本を選ぶ。話者の直前の文は候補が残る限り避け、組で最後に出た文もできれば避ける。rand(n) は 1 から n の整数を返す
local function pick(lines: { Line }, hanashiMae: string?, kumiMae: string?, rand: (number) -> number): Line
	local kouho = {}
	for _, line in lines do
		if line.id ~= hanashiMae and line.id ~= kumiMae then
			table.insert(kouho, line)
		end
	end
	if #kouho == 0 then
		for _, line in lines do
			if line.id ~= hanashiMae then
				table.insert(kouho, line)
			end
		end
	end
	if #kouho == 0 then
		kouho = lines
	end
	return kouho[rand(#kouho)]
end

-- 上忍 characterId の様子が mae から ima へ移ったときに出す1本を選び、state に覚える。出さなければ nil。
-- rand(n) は 1 から n の整数を返す。組の無い上忍は nil。
-- mugon が true なら（ステージで黙らせる人物。Stages.mugonKa。#159 の PM判断 2026-11-20）、組があっても選ばず、state にも
-- 覚えない（同じ組を使うほかの上忍の文の選び方を変えない）。stageId は出撃しているステージ（そのステージの組を先に引く。#252）
function TaihiSerifu.erabu(
	state: State,
	characterId: string,
	mae: GundanNotice.Yosu,
	ima: GundanNotice.Yosu,
	rand: (number) -> number,
	mugon: boolean?,
	stageId: string?
): Line?
	local kikkake = TaihiSerifu.kikkakeOf(mae, ima)
	local kumiName = TaihiSerifu.kumiNameOf(characterId, nil, stageId)
	if mugon or not kikkake or not kumiName or state.saigo[characterId] then
		return nil
	end
	local kumi = KUMI[kumiName]
	-- ichido の組は、もう戻れない時（予備兵なし。一時退避の文が無ければ、いつでも）に、退場を待たずに最終離脱の文を言う
	if kikkake == "Saigo" or (kumi.ichido and (ima == "Fuka" or #kumi.taihi == 0)) then
		local key = `{kumiName}/Saigo`
		local line = pick(kumi.saigo, nil, state.kumiMae[key], rand)
		state.saigo[characterId] = true
		state.kumiMae[key] = line.id
		return line
	end
	local lines = kumi.taihi
	if ima == "Fuka" then
		lines = {}
		for _, line in kumi.taihi do
			if not line.modoru then
				table.insert(lines, line)
			end
		end
	end
	local hajime = kumi.hajime
	local line = if hajime
			and state.hanashiMae[characterId] == nil
			and not (ima == "Fuka" and hajime.modoru)
		then hajime
		else pick(lines, state.hanashiMae[characterId], state.kumiMae[kumiName], rand)
	state.hanashiMae[characterId] = line.id
	state.kumiMae[kumiName] = line.id
	return line
end

-- 順番待ちから押し出さない台詞か
local function mamoru(id: string): boolean
	return SAIGO_IDS[id] == true or id == UCHITORI_ID
end

-- 最終離脱か討ち取りの台詞か（待っている一般の台詞より前へ入れる台詞。足元の帯の順番 ObiJun.warikomuOf は、次の台詞が
-- これなら、待っている知らせを先に割り込ませない。#182 の PM判断 2026-11-29）
function TaihiSerifu.sakiOf(id: string): boolean
	return mamoru(id)
end

-- 待っている知らせを先に割り込ませない台詞か（足元の帯の順番 ObiJun.warikomuOf の yusen）。最終離脱・討ち取りに加えて、
-- 一時退避の台詞も入れる（#182 の PM判断 2026-11-29 13:10 の do 4。2026-11-29 の Studio で、長い台詞の後に秘計の知らせが
-- 割り込み、後ろの一時退避の台詞が期限（Taihi 節の Kigen）切れで出ずに捨てられた）。順番待ちの前へ入れる台詞（sakiOf）は変えない。
-- 「先に出す」台詞（Serifu.isSakidashi。#365）と、敵将の登場の台詞（isToujo。#560）も入れる
function TaihiSerifu.warikomasenai(id: string): boolean
	return mamoru(id) or TAIHI_IDS[id] == true or Serifu.isSakidashi(id) or TaihiSerifu.isToujo(id)
end

-- 台詞 ID が敵将の登場の台詞か（発火の表の toujo。#560。SenkyoSerifu.toujoJoninOf）
function TaihiSerifu.isToujo(id: string): boolean
	return SenkyoSerifu.toujoJoninOf(id) ~= nil
end

-- 次の台詞の前に帯へ出してよい知らせが、敵の将の撃破の札だけの台詞か（足元の帯の順番 ObiJun.warikomuOf の uchitori。
-- 待っている目標の指示も先に出させない）。討ち取りの台詞（札の直後に出す。isUchitori）と、「先に出す」台詞（#365。
-- 段を進めた直後は目標の指示が帯で待っていて、先に出させると不覚の台詞が「救え」より後になる）と、策の見返りの一言
-- （#477。成否の台詞の直後に出す。待っている制圧・危機の札はその後）と、敵将の登場の台詞（#560。先に出すのは強敵の知らせと
-- 撃破の札だけで、ほかの知らせはその後）
function TaihiSerifu.fudaDake(id: string): boolean
	return id == UCHITORI_ID or Serifu.isSakidashi(id) or Serifu.sakuOf(id) == "Mikaeri" or TaihiSerifu.isToujo(id)
end

-- 台詞 ID が討ち取りの台詞か（足元の帯の順番 ObiJun.warikomuOf の uchitori。討ち取りの前に出す知らせは撃破の札だけ）
function TaihiSerifu.isUchitori(id: string): boolean
	return id == UCHITORI_ID
end

-- 順番待ちから押し出さないもの。最終離脱と討ち取りの台詞（前へも入れる。mamoru）と、目標の指示と物語の行（末尾のまま）と、
-- 「先に出す」台詞（#365。前へ入れた行が、いっぱいの時に一番古い台詞として外れない）
local function nokosu(id: string): boolean
	return mamoru(id) or Mokuhyo.isMokuhyo(id) or Serifu.isMonogatari(id) or Serifu.isSakidashi(id)
end

-- 順番待ち items（台詞は speaker と id を持つ）に新しい台詞 item を足す前に整理する。items を書き換え、外した数を返す。
-- item は足さない（Serifu.push が足す）。queueMax は順番待ちの上限（省くと Config.luau の Serifu 節の BattleQueueMax）
function TaihiSerifu.seiri<T>(items: { T }, item: T, queueMax: number?): number
	local atarashii = item :: any
	local removed = 0
	if TAIHI_IDS[atarashii.id] or SAIGO_IDS[atarashii.id] then
		for index = #items, 1, -1 do
			local waiting = items[index] :: any
			if waiting.speaker == atarashii.speaker and TAIHI_IDS[waiting.id] then
				table.remove(items, index)
				removed += 1
			end
		end
	end
	if #items >= (queueMax or Config.Serifu.BattleQueueMax) then
		for index, waiting in items do
			if not nokosu((waiting :: any).id) then
				table.remove(items, index)
				removed += 1
				break
			end
		end
	end
	return removed
end

-- 順番待ち items に台詞 item を入れる位置（Serifu.push の index）。最終離脱の台詞は、待っている押し出さない台詞
-- （先に待っている最終離脱と討ち取りの台詞・物語の行・目標の指示。nokosu）のうち一番後ろのものの次（その後ろで待っている
-- 一般の台詞より前。押し出さない台詞が待っていなければ先頭）。討ち取りの台詞は、先に待っている討ち取りの台詞の次
-- （無ければ先頭）で、待っている目標の指示・物語の行・一般の台詞を追い越す（札の直後に出す。#213 の PM判断 2026-12-02
-- 09:55）。倒れた本人の台詞（最終離脱 SAIGO_IDS と一時退避 TAIHI_IDS）は、将を倒した時の順（ObiJun.SHO_GEKIHA_JUN）が
-- 討ち取り → 本人 なので追い越す。「先に出す」台詞（Serifu.isSakidashi。#365）は、先に待っている最終離脱・討ち取り・
-- 「先に出す」台詞のうち一番後ろのものの次（無ければ先頭）で、待っている一般の台詞・一時退避・物語の行・目標の指示・間を
-- 追い越す（後から届く最終離脱は、待っている「先に出す」台詞の後ろ。nokosu）。策の成否の台詞と見返りの一言
-- （Serifu.sakuOf。#472・#477）は、待っている押し出さない台詞（nokosu）と一時退避（期限があるので追い越さない）のうち一番後ろの
-- ものの次で、待っている一般の台詞だけを追い越す（同じ時に続けて送られた 2 つは並んだまま）。ほかの台詞と、後ろに追い越す
-- 台詞が待っていなければ nil（末尾）
function TaihiSerifu.ichi<T>(items: { T }, item: T): number?
	local atarashii = (item :: any).id
	-- 敵将の登場の台詞（#560）は、待っている最終離脱・討ち取り・「先に出す」台詞・ほかの登場の台詞の次（一般の台詞より前）
	if TaihiSerifu.isToujo(atarashii) then
		local ushiro = 0
		for index, waiting in items do
			local id = (waiting :: any).id
			if mamoru(id) or Serifu.isSakidashi(id) or TaihiSerifu.isToujo(id) then
				ushiro = index
			end
		end
		return if ushiro < #items then ushiro + 1 else nil
	end
	if Serifu.isSakidashi(atarashii) then
		local ushiro = 0
		for index, waiting in items do
			local id = (waiting :: any).id
			if mamoru(id) or Serifu.isSakidashi(id) then
				ushiro = index
			end
		end
		return if ushiro < #items then ushiro + 1 else nil
	end
	if Serifu.sakuOf(atarashii) ~= nil then
		local ushiro = 0
		for index, waiting in items do
			local id = (waiting :: any).id
			if nokosu(id) or TAIHI_IDS[id] == true then
				ushiro = index
			end
		end
		return if ushiro < #items then ushiro + 1 else nil
	end
	if not mamoru(atarashii) then
		return nil
	end
	local uchitori = atarashii == UCHITORI_ID
	local honninKosu = ObiJun.shoGekihaSakiOf("Uchitori", "Honnin")
	local saigo = 0
	for index, waiting in items do
		local id = (waiting :: any).id
		local kazoeru = nokosu(id)
		if uchitori then
			kazoeru = id == UCHITORI_ID or (not honninKosu and (SAIGO_IDS[id] == true or TAIHI_IDS[id] == true))
		end
		if kazoeru then
			saigo = index
		end
	end
	return if saigo < #items then saigo + 1 else nil
end

-- 順番待ち queue に、届いた台詞 item を入れる。先に seiri で整理し、ichi の位置へ入れる（Serifu.push）。台詞を順に出す処理を
-- 新しく始めるならその番号（もう動いていれば nil）と、整理で外した数を返す。queueMax は seiri の上限。
-- 待ちが全部 最終離脱と討ち取りと目標の指示と物語の行で上限に達していたら（seiri が外せる台詞が無い）、それらを押し出さない。届いたのが
-- 一般の台詞なら入れずに外した数へ足し、最終離脱か討ち取りか目標の指示か物語の行なら上限を超えて入れる（#125 の PM判断 2026-11-05 22:59 の
-- keep「最終離脱と討ち取りを捨てない」。数は撃破した将の数まで）。入れる位置は ichi のまま（最終離脱・目標の指示・
-- 物語の行は末尾、討ち取りは先に待っている討ち取りの次か先頭。いっぱいの時も討ち取りは札の直後に出す。#213）
function TaihiSerifu.ireru<T>(queue: Serifu.BattleQueue<T>, item: T, queueMax: number?): (number?, number)
	local removed = TaihiSerifu.seiri(queue.items, item, queueMax)
	if #queue.items >= (queueMax or Config.Serifu.BattleQueueMax) then
		if not nokosu((item :: any).id) then
			return nil, removed + 1
		end
		return Serifu.push(queue, item, TaihiSerifu.ichi(queue.items, item), math.huge), removed
	end
	return Serifu.push(queue, item, TaihiSerifu.ichi(queue.items, item)), removed
end

-- 出している台詞 dashiteiru を、出してから keika 秒の今、切り上げて次の台詞へ替えてよいか（#365）。順番待ちの先頭 sento
-- （無ければ nil）が「先に出す」台詞で、出しているのが一般の戦闘の台詞（一時退避も）で、最短の表示秒 byo（省くと
-- Config.luau の Serifu 節の SakiKiriageByo）を過ぎている時だけ true。出しているのが物語の行・最終離脱・討ち取り・
-- 「先に出す」台詞（と、枠に出さない目標の指示・台本の間）なら、何秒たっても切らない（終わるのを待つ）。先頭が討ち取りや
-- 最終離脱の間も切らない（今までどおり、出している 1 本を最後まで出す）。
-- sakuMachi は、帯で待っている策の成否の札の待った秒（#472。ObiJun.sakuMachiOf。待っていなければ nil）。Config.luau の
-- KaiwaObi 節の SakuKiriageByo 秒待ったら、同じ一般の戦闘の台詞を切り上げてよい（切るものと切らないものの分けは同じ）。順番待ちの
-- 先頭が札をゆずらない台詞（fudaDake）の間は切らない（切っても札は出ない）
function TaihiSerifu.kiriageOf(
	dashiteiru: string,
	keika: number,
	sento: string?,
	byo: number?,
	sakuMachi: number?
): boolean
	if nokosu(dashiteiru) or Serifu.maOf(dashiteiru) ~= nil then
		return false
	end
	if sento ~= nil and Serifu.isSakidashi(sento) then
		return keika >= (byo or Config.Serifu.SakiKiriageByo)
	end
	if sakuMachi == nil or (sento ~= nil and TaihiSerifu.fudaDake(sento)) then
		return false
	end
	return sakuMachi >= Config.KaiwaObi.SakuKiriageByo
end

-- 順番待ち queue から、今の状態と矛盾する台詞（suteru が true を返す台詞。判断は SerifuMujun.riyuOf。#184 の PM判断
-- 2026-11-13）を外し、外した数を返す。物語の行も目標の後ろの行も、矛盾していれば残さない。残った台詞の順は変えない。
-- クライアントは、台詞が届いたとき（ireru の前。届いた台詞が矛盾していれば入れない）と、次の1本を取り出す前（tsugi の前）に呼ぶ
function TaihiSerifu.harau<T>(queue: Serifu.BattleQueue<T>, suteru: (item: T) -> boolean): number
	local removed = 0
	for index = #queue.items, 1, -1 do
		if suteru(queue.items[index]) then
			table.remove(queue.items, index)
			removed += 1
		end
	end
	return removed
end

-- 時刻 at に届いて順番待ちにいた台詞 id を、時刻 now にはもう出さないか。一時退避の文だけ期限がある。
-- machiMax は省くと Config.luau の TaihiSerifu 節の MachiMax
function TaihiSerifu.kigenGire(id: string, at: number, now: number, machiMax: number?): boolean
	return TAIHI_IDS[id] == true and now - at > (machiMax or Config.TaihiSerifu.MachiMax)
end

-- 始めたときの番号が generation の処理が、時刻 now に出す次の台詞を順番待ち queue から取り出す（Serifu.nextOf。台詞は
-- id と届いた時刻 at を持つ）。期限の過ぎた一時退避（kigenGire）は出さずに外して次を見る。次の台詞（無ければ nil で、
-- 処理が終わる）と、期限切れで外した数を返す。machiMax は kigenGire の秒数
function TaihiSerifu.tsugi<T>(
	queue: Serifu.BattleQueue<T>,
	generation: number,
	now: number,
	machiMax: number?
): (T?, number)
	local kireta = 0
	while true do
		local item = Serifu.nextOf(queue, generation)
		if item == nil then
			return nil, kireta
		end
		local line = item :: any
		if not TaihiSerifu.kigenGire(line.id, line.at, now, machiMax) then
			return item, kireta
		end
		kireta += 1
	end
end

-- 組の誤りを並べる（文が無い・表情が無い・一時退避が3本より少ない・予備兵なしで選べる文が2本より少ない・最終離脱が無い・
-- 組の無い上忍を指す・人物でない ID を書いている）。文を絞った組（shibori）の下限は、一時退避も予備兵なしで選べる文も 1 本
-- （1 本も無いと選べない）。配置の上忍と、出撃の時に足す加勢の上忍（KaseiJonin.haichiOf。#219）の漏れは spec が見る
function TaihiSerifu.check(): { string }
	local problems = {}
	for name, kumi in KUMI do
		local taihiMin = if kumi.ichido then 0 elseif kumi.shibori then 1 else 3
		local fukaMin = if kumi.ichido then 0 elseif kumi.shibori then 1 else 2
		if #kumi.taihi < taihiMin then
			table.insert(problems, `組 {name} の一時退避が{taihiMin}本より少ない`)
		end
		if #kumi.saigo < 1 then
			table.insert(problems, `組 {name} の最終離脱が無い`)
		end
		local fukaKazu = 0
		for _, line in kumi.taihi do
			if not line.modoru then
				fukaKazu += 1
			end
		end
		if fukaKazu < fukaMin then
			table.insert(problems, `組 {name} の予備兵なしで選べる文が{fukaMin}本より少ない`)
		end
		for _, list in { kumi.taihi, kumi.saigo, { kumi.hajime } } do
			for _, line in list do
				if not Serifu.textOf(line.id) then
					table.insert(problems, `組 {name} の {line.id} の文が Serifu.luau に無い`)
				end
				if not table.find(RemoteSchema.hyojo, line.hyojo) then
					table.insert(problems, `組 {name} の {line.id} の表情 {tostring(line.hyojo)} は無い`)
				end
			end
		end
	end
	for characterId, name in KUMI_OF do
		if not KUMI[name] then
			table.insert(problems, `上忍 {characterId} の組 {name} は無い`)
		end
		-- 組は人物で引くので、別の出会いの ID を書いても使われない（書いた人が気付けるように誤りにする）
		local honnin = Characters.honninOf(characterId)
		if honnin ~= characterId then
			table.insert(
				problems,
				`上忍 {characterId} は {honnin} の別の出会い。組は人物で引くので {honnin} の行に書く`
			)
		end
	end
	return problems
end

return TaihiSerifu
