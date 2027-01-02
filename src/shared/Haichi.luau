--!strict
-- ステージの配置の構成（ADR 0006）。拠点の種類と開始時の軍、拠点どうしのつながり、部隊（率いる上忍・方針・開始時の拠点）を
-- ステージ ID で引く。位置と形はプレースの目印に置く。試験用ステージだけは、目印の位置（出撃地点を含む）もここに持つ。
-- 首領は Stages.luau の両軍の首領を引き、本陣から出す。部隊の兵数は Config.luau の Butai 節にある。
-- 敵軍の上忍と首領が持ち込む秘計も、キャラクター ID ごとにここに持つ（味方軍の上忍と首領は秘計を持ち込まない）。
-- 構成の整合の検証と、構成とプレースの目印の突き合わせもここに置く。
-- 落石地点と大火計地域は目印だけで完結させ（ADR 0006）、参照する拠点とつながりの有無を読み込み時にここで確かめる。
-- Roblox の API は使わない。

local Characters = require("./Characters")
local Chika = require("./Chika")
local Config = require("./Config")
local Gun = require("./Gun")
local Heiki = require("./Heiki")
local PartySize = require("./PartySize")
local Heitansen = require("./Heitansen")
local Hikei = require("./Hikei")
local Kawa = require("./Kawa")
local Moji = require("./Moji")
local Mon = require("./Mon")
local Stages = require("./Stages")

export type Kyoten = {
	id: string,
	-- 本陣か。本陣でなければ通常拠点
	honjin: boolean,
	-- 開始時の所属の軍
	gun: Gun.Gun,
	-- 画面に出す拠点の名前（拠点の名札と固定札・部隊の詳細の行き先・守備の部隊の名前・上忍の再出撃の知らせ・拠点制圧の知らせ）。
	-- 省くと拠点 ID が出るので、今のステージは全部の拠点に付ける（Haichi.spec で確かめる）
	name: string?,
	-- 援軍の門（#247 の PM判断 2026-12-03 20:15。EngunMon.luau）。この拠点が開始時の軍 gun のものの間、段 dan の番から後、
	-- つながっている拠点 saki の守備の部隊へ兵を足す（saki も同じ軍のものの間。間隔と人数は Config.luau の EngunMon 節）。
	-- 相手の軍がこの拠点を取ると止まり、取り返されたら戻る。省くと何もしない。jonin（配置の部隊の上忍。#406 の伊賀4 の
	-- イチヤの伝令）を書くと、その将が戦場にいて倒れていない間だけ足す（省くと将を見ない）
	engunMon: { dan: string, saki: string, jonin: string? }?,
	-- 閉じた拠点（本人 2026-12-16「中の櫓台は最初閉じていて、その左右の拠点を落としたら開くようにしたい」）。開始時は閉じていて、
	-- 並べた拠点がすべて相手の軍（開始時の軍 gun の相手）のものになると開く。開いたら閉じない。閉じている間は耐久が減らず
	-- （KyotenService.damage）、相手の軍の戦線の部隊は攻めずに手前の拠点で待つ（HoshinService の sensenTojita）。拠点の名札に
	-- 「閉」の札を出す。省くと開始時から開いている
	tojiru: { string }?,
	-- 2 人以上で出撃した時の加勢の上忍（#134。KaseiJonin.luau）を置かない拠点か（#694 の甲賀3 の番所。将なしの少ない守備の
	-- ままにする）。開始時に敵軍の拠点にだけ書ける。省くと、将の少ない拠点から順に置く
	kaseiNashi: boolean?,
}

export type Tsunagari = {
	-- 両端の拠点 ID
	kyotenA: string,
	kyotenB: string,
}

-- 上忍が部隊を率いて目指すこと
export type Hoshin = "Koryaku" | "Boei" | "Kyuen"

-- 首領との一騎打ち（#654）。aite は相手の軍の首領、kyoten は戦う拠点、mon はそこへ入る門の ID
export type Ikkiuchi = {
	aite: string,
	kyoten: string,
	mon: string,
}

export type Butai = {
	id: string,
	gun: Gun.Gun,
	-- 率いる上忍のキャラクター ID。率いる上忍のいない部隊（本陣の守備など）は nil
	jonin: string?,
	hoshin: Hoshin,
	-- 開始時にいる拠点
	kyoten: string,
	-- 優先の攻略目標の拠点 ID（#117 の PM判断追記 2026-11-10、経路の判断は #102）。攻略の部隊だけに書ける。書くと、道のりが
	-- 一番近い相手の拠点の代わりに、この拠点を最初に攻める（Hoshin.luau の「優先の攻略目標」。相手の軍の拠点でなくなるか、
	-- たどれなくなったら外れて、ふだんの攻略の判断へ戻る）。省くと今までどおり
	yusen: string?,
	-- 優先の攻略目標の拠点にとどまる部隊か（#159 の本人の依頼 2026-11-24「①の戦闘・制圧中は令と結への攻めを優先し、①へ追わず
	-- 救援場所で戦いが見えること」）。書くと、yusen の拠点へ向かい、落とした後もそこにとどまる。孤立・撤退・突破・次の攻略の
	-- 判断をしない（Hoshin.luau の todomaru）。部隊を失った上忍も同じ。率いる上忍の個体は部隊の位置の周りでだけ戦うので、
	-- 離れた拠点を攻めているプレイヤーを追って行かない。yusen のある攻略の部隊にだけ書ける。省くと今までどおり
	yusenTodomaru: boolean?,
	-- 優先の攻略目標（yusen）へ突っ込む部隊か（#507 の本人の依頼 2026-12-11「兵站無視して祭壇前まで来てて欲しい」「祭壇の拠点まで
	-- 来て激戦して欲しい」）。書くと、途中の拠点の持ち主によらず（相手の軍の拠点も通り抜けて）yusen の拠点を目指し、途中の拠点を
	-- 攻めない・取り合わない。yusen の拠点の範囲に入るまでは交戦を始めず（ButaiService.setKosenMachi。道の上の相手の個体とは歩き
	-- ながら戦う）、入ったら交戦を解いて、そこで陣取って戦う（HoshinService）。yusenTodomaru のある部隊にだけ書ける。省くと今までどおり
	tokko: boolean?,
	-- 担当の拠点（kyoten）の中で守る籠城の部隊か（#523 の本人の要望 2026-12-11「拠点にいるときは拠点防衛に徹して出てこない」）。
	-- 書くと、率いる上忍の個体が、部隊が範囲の中にいる間は範囲の中だけを追う（JoninKotaiService）。部隊が範囲の外の相手を迎え撃ち
	-- に出ないのは、どの防衛の部隊も同じ（#644。Hoshin.luau）。防衛の部隊にだけ書ける
	rojo: boolean?,
	-- 戦線の攻める先の並び（拠点 ID。#243 の PM判断 2026-12-03 17:10 の do 1。伊賀3 の 3 つの戦線）。攻略の部隊だけに書ける。
	-- 書くと、道のりが一番近い相手の拠点の代わりに、並びの中でまだ自分の軍の拠点でない最初の拠点を攻める。そこへたどれない間
	-- （門が閉じている、間に相手の拠点がある）は、並びの中の、たどれる自分の軍の拠点のうち一番先で待つ（本陣へ戻らず、並びに
	-- 無い拠点 = ほかの戦線の拠点へ向かわない。Hoshin.luau の sensenOf）。部隊を失った上忍も同じ並びで動く。並びのある部隊は
	-- 優先の攻略目標（yusen）を見ないので、両方書くなら yusen は並びの先頭と同じ拠点にする。省くと今までどおり
	sensen: { string }?,
	-- 戦線の並びの拠点 → その拠点を攻める前に開いていなければならない門の ID（#268 の PM判断 2026-12-04 13:20）。並び（sensen）に
	-- ある拠点にだけ書ける。書くと、その拠点が攻める先になっても、門が閉じている間は（ほかの道でたどれても）攻めず、並びの中の
	-- 一番先の自分の軍の拠点で待つ（Hoshin.luau の sensenOf の sensenTojita）。部隊を失った上忍も同じ。省くと今までどおり
	sensenMon: { [string]: string }?,
	-- 待たずに攻める部隊か（#704 の本人の依頼 2027-01-01「味方が待ってたりするのでもうちょい攻撃的に」「とびら一個開いたらみんな
	-- そこから攻め込んで」）。書くと、戦線の攻める先へたどれない間、味方の拠点で待つ代わりに、並びに無い拠点も入れて、道のりが
	-- 一番近い相手の拠点を攻める（ほかの門が 1 つ開けばそこから入り、自分の拠点を落とし終えたら残りへ加勢する）。たどれる相手の
	-- 拠点が 1 つも無い間だけ、今までどおり待つ。向かう間は、交戦していなければ率いる上忍の歩く速さで進む（HoshinService の
	-- hashiruAteru）。部隊を失った上忍も同じ拠点を攻める。戦線（sensen）のある部隊にだけ書け、待つための sensenMon とは両方
	-- 書けない。省くと今までどおり
	matanai: boolean?,
	-- 壊しに行く攻城兵器の ID（#244 の PM判断 2026-12-03 17:10。Heiki.luau のそのステージの表）。攻略の部隊だけに書ける。書くと、
	-- その兵器が出て守られている間は、ほかの判断（孤立・撤退・戦線・攻略）より先に、兵器の場所へまっすぐ向かう（Hoshin.luau の
	-- 「兵器」）。兵器が出ていない間（出る前・働いた後・壊されて出し直しを待つ間）は、今までどおりの判断。兵器を壊せるのは、
	-- この欄を書いた部隊だけ（近くは下忍の個体の斬り、遠くは押す力、鉄砲の隊は斉射を先に兵器へ向ける。#564。KowasemonoService）。
	-- 省くと今までどおり
	heiki: string?,
	-- 開始時は戦場に出さず、段階の目標の効果（Dankai.luau の koka の Shutsugen）で出す部隊か（#159 の PM判断 2026-11-20）。
	-- 率いる上忍も一緒に待ち、出すときに配置の拠点へ現れる。省くと開始時からいる
	machi: boolean?,
	-- 開始時から戦場にいて、持ち場で待ち、段の効果（Dankai.luau の koka の Ugokidasu）で動き出す部隊か（#367 の本人の依頼
	-- 2026-12-06「伏兵とかで出てくるやつ以外は、最初から戦場にいてもいい。最初にいた方が大きな戦争感が出ていい」）。持ち場は
	-- 配置の拠点 kyoten の中心（deruZure を書けば、中心からそのずれの場所）。待つ間は、配置の方針（攻略・壊しに行く兵器
	-- heiki・戦線）を使わず、持ち場にとどまって守る: 持ち場から Config.luau の Hoshin 節の MochibaGeigeki の内に来た相手の
	-- 部隊だけ迎え撃って戻る（Hoshin.luau の mochibaOf。拠点は攻めず、取られた担当の拠点も取り返しに行かない。部隊を失った
	-- 上忍も持ち場にとどまる）。動き出した後は、配置の方針のとおり。兵数・帳簿・再起の決まりは開始時からいる部隊と同じ。
	-- 上忍の部隊にだけ書ける。待つ部隊（machi）と両方書くと、段の効果 Shutsugen で出た所を持ち場にしてとどまる（#694 の
	-- 火をつける所の隊）。両方書いた部隊の将は、再起したら Ugokidasu を待たずに動き出す（再起先の拠点から、出た所へ戻らない）。
	-- 将が倒れた時に残った隊は、Ugokidasu まで持ち場で待つ。
	-- 省くと今までどおり
	mochiba: boolean?,
	-- 持ち場で待つ間、配置の拠点 kyoten の範囲に入った相手も迎え撃つ部隊か（本人 2026-12-16「中の櫓台に入った時点で敵対して
	-- ほしい」。伊賀3 のイズナ）。書くと、持ち場から MochibaGeigeki の内の相手に加えて、拠点の範囲の中の相手の部隊も迎え撃ち
	-- （Hoshin.luau の mochibaOf）、率いる上忍の個体は、拠点の範囲と持ち場の円を合わせた広さの中の相手を距離によらず狙う
	-- （JoninKotaiService）。動き出した後は今までどおり。持ち場で待つ部隊（mochiba）にだけ書ける。省くと今までどおり
	mochibaKyoten: boolean?,
	-- 率いる上忍が、開始時から相手の軍の首領と戦い続ける部隊か（#654 の本人の依頼 2026-12-26「砦の中に最初からコハクがいるように
	-- しといて。ずっとこはくと咲耶は戦ってるの」。Ikkiuchi.luau・IkkiuchiService）。書くと、率いる上忍の体は首領を先に狙い、首領の
	-- 体が出ていない間は、将どうしの式で首領の体力が下限まで減る。門 mon が閉じている間は、2 人とも下限より下へ減らず、拠点 kyoten
	-- の耐久も減らない。持ち場で待つ部隊（mochiba）にだけ書ける。省くと今までどおり
	ikkiuchi: Ikkiuchi?,
	-- 待つ部隊（machi）が出る場所か、持ち場で待つ部隊（mochiba。#367）の持ち場の、配置の拠点 kyoten の中心からのずれ
	-- （スタッド。x は東、z は南が +。#244 の PM判断
	-- 2026-12-03 20:15「出る場所を門の口の側へ移してよい」）。書くと、拠点の中心でなくこの場所に出る（率いる上忍も。同じ拠点に
	-- 続けて出す部隊のずらし Config.luau の Dankai 節の ShutsugenZure は掛けない）。最後に着いた拠点・担当の拠点は kyoten の
	-- まま。待つ部隊と持ち場で待つ部隊にだけ書ける。省くと今までどおり拠点の中心
	deruZure: { x: number, z: number }?,
	-- 率いる上忍が撃破されたら再起させない部隊か（#159 の PM判断 2026-11-20 09:45「No reserves/re-entry for the two opening
	-- encounter IDs only」）。撃破の時に軍団の予備兵を損耗にして、再起の元を残さない（Gundan.luau の gekiha。撃破されるまでの
	-- 兵数・予備兵・増援・攻め方は変えない）。上忍の部隊にだけ書ける。省くと今までどおり再起する。待つ部隊（machi）にも書ける
	-- （13:45 の PM判断で、Iga2Shin の五の砦の 3 人にも付けた）
	saikiNashi: boolean?,
	-- 軍団に予備兵を持たせない部隊か（#536）。増援も再起も無く、兵は配置の兵数だけ。出るたびに同じ兵数で出し直す無限の追手の枠に
	-- 書く。上忍の部隊にだけ書ける。省くとステージと軍の倍率（Config.luau の Gundan 節の YobiheiRate・YobiheiRateStage）で持つ
	yobiheiNashi: boolean?,
	-- 率いる上忍が再起してよい回数（#366 の本人の依頼 2026-12-06「一回ぐらい再出撃してほしい」）。0 以上の整数。書くと、
	-- この回数だけ今までどおり再起し（撃破から Config.luau の Gundan 節の SaikiDelay 秒、予備兵から。知らせは「一時退避」→
	-- 「再出撃」）、使い切った後の撃破は再起させない部隊（saikiNashi）と同じになる（予備兵を敗走の損耗にして退場、
	-- 「{名前}を撃破！」。Gundan.luau の saikiNokoriOf・gekiha）。0 は saikiNashi と同じ意味で、saikiNashi と両方は書かない。
	-- 予備兵が先に尽きていれば、回数が残っていても再起しない（再起の元は今までどおり予備兵）。上忍の部隊にだけ書ける。
	-- 省くと今までどおり（予備兵が尽きるまで何度でも）
	saikiKaisu: number?,
	-- 率いる上忍の再起先の候補の拠点 ID の並び（#366）。書くと、再起する時に、並びの先頭から、自分の軍のもので安全な（相手の
	-- 軍の部隊が範囲にいない）最初の拠点に戻る。どれも使えなければ今までどおりの選び方（兵站線につながり安全な通常拠点で
	-- 本陣に一番近い所、無ければ安全な本陣。Gundan.saikisakiOf）。戻った後の方針は変えない。上忍の部隊にだけ書ける。
	-- 省くと今までどおり
	saikiSaki: { string }?,
	-- 率いる上忍の再起を待たせる将のキャラクター ID（本人 2026-12-28「イチヤも再出撃してほしい」）。その将が戦場に立っている
	-- 間は再起しない（同じ人物が別の出会いの ID で戦っている間に、2 人並べない）。上忍の部隊にだけ書ける。省くと待たない
	saikiMatsu: string?,
	-- 率いる上忍が追う境界（#159 の PM判断 2026-11-20 15:45「E7-only boss pursuit boundary at the E6/E7 approach」。計算は
	-- OiKyokai.luau、値は Config.luau の Kata 節の OiKyokai）。moto の拠点の中心から saki の拠点の中心へ向かう軸の上で、射影した
	-- 距離が Deru を超えたプレイヤーを、この部隊の上忍の個体は狙う相手の候補から外す（Modoru を下回るまで外したまま）。saki の
	-- 側だけを切り、moto の拠点のほかの側は今までどおり。体力・型・ダメージ・再起・段は変えない。上忍の部隊にだけ書ける。
	-- 省くと今までどおり
	oiKyokai: { moto: string, saki: string }?,
	-- 率いる上忍の強さの組（#232 の本人の依頼 2026-12-01。Config.luau の Stats 節の TsuyosaKumi の組の名前）。書くと、この部隊を
	-- 率いて出る上忍の能力値に、組の倍率が掛かる（Stats.npcBaseOf）。人物でなく部隊に書くので、同じ人物の別の出会いには
	-- 掛からない。上忍の部隊にだけ書ける。省くと、敵軍の名前のある将は既定の組（Stats 節の TsuyosaKihon。#483。
	-- Jonin.kihonTsuyosaOf）、ほかは 1 倍
	tsuyosa: string?,
	-- この部隊の兵（下忍の個体）に着せる体の型紙の ID（assets/karada の型紙。#383 #384。狐火・管狐の兵）。書くと、軍のクランの
	-- 下忍の型紙の代わりにこの型紙の体で出す（Karada.geninKohoOf）。再編・増援で作り直した部隊も、同じ軍団なら同じ体
	-- （heiKaradaOf）。型紙を組めていない間は、今までどおりクランの下忍の体。見た目だけで、兵数・強さ・当たりの半径は変えない。
	-- 武器を持たない体は Config.luau の Appearance 節の BukiNashiKarada。省くと今までどおり
	heiKarada: string?,
	-- この部隊の飛び道具（#402。伊賀4 の鉄砲隊。Tobidogu.luau）。shurui は種類の ID（Config.luau の Tobidogu 節の Shurui の行）。
	-- 書くと、この部隊は狙う → 一斉に撃つ → 込め直す、をくり返す（TobidoguService。率いる上忍を倒されると、行の Midare 秒
	-- 乱れて撃たない）。yane は屋根の下の印（雨でも撃てる。今の配置に書いた隊は無い。#648）。再編・増援で作り直した部隊も、同じ軍団なら同じ
	-- 欄（tobidoguOf）。兵数・方針・交戦は変えない。どちらの軍の部隊にも書ける。省くと今までどおり（撃たない）。
	-- shikaku は席を配る四角（#425。伊賀4 の本山の鉄砲櫓の屋根の下。HeiKumiNarabi.luau）: 書くと、隊の個体の並びの席を
	-- 帯の元の後ろの列でなく、この四角の中だけに配る（入りきらない体は後ろで待つ）。省くと今までどおりの列。
	-- uchiguchi は建物の撃ち口（#503。鉄砲櫓の胸壁の狭間。拠点の中心からの点）: 構えた体が点から Config.luau の Tobidogu 節の
	-- UchiguchiHankei の内に立っていれば、帯をその点から出す（立っていなければ体から）。省くと帯はいつも構えた体から。
	-- saki は先に狙う将（#505。キャラクター ID）: 射程の内にいれば、プレイヤーより先にその将を狙う。省くと今までどおり
	-- （プレイヤー → 将 → 部隊）。kashira は、率いる将のほかにこの隊を乱す将（#505。キャラクター ID）: その将を倒すと、
	-- この隊も種類の行の Midare 秒乱れる。省くと率いる将だけ
	tobidogu: Tobidogu?,
	-- 率いる上忍が持ち場を行き来する拠点 ID の並び（#452。伊賀4 のイチヤの伝令。決まりは Ikiki.luau、動かすのは IkikiService）。
	-- 書くと、防衛の部隊の担当の拠点を、並びの拠点の今の行き先に替えて判断する（道・迎え撃ち・交戦は防衛の部隊のまま。行き先の
	-- 中心の近くに着いたら次の拠点へ）。部隊を失った上忍も同じ。並びの拠点のうち部隊の軍のものが 2 つより少なければ、配置の担当の
	-- 拠点 kyoten のまま（今までどおり）。将が門の拠点に着くと、その援軍の門（engunMon の jonin がこの将の門）が 1 回補充する。
	-- 防衛の上忍の部隊にだけ書け、待つ部隊（machi）・持ち場で待つ部隊（mochiba）とは両方書けない。並びは 2 つ以上で、配置の拠点
	-- kyoten を含み、どれも開始時に部隊の軍の拠点で、隣どうし（3 つ以上なら最後と最初も）がつながっていること。省くと今までどおり
	ikiki: { string }?,
}

-- 部隊の飛び道具の欄（上の Butai の tobidogu）
export type Tobidogu = {
	shurui: string,
	yane: boolean?,
	shikaku: { SekiShikaku }?,
	uchiguchi: { UchiguchiTen }?,
	saki: string?,
	kashira: string?,
}

-- 建物の撃ち口（#503。拠点 kyoten の中心から見た点 (x, z)。X は東、Z は南が +）
export type UchiguchiTen = { kyoten: string, x: number, z: number }

-- 席を配る四角（#425。拠点 kyoten の中心から見た真ん中 (x, z)（X は東、Z は南が +）と、東西 sizeX・南北 sizeZ の大きさ）
export type SekiShikaku = { kyoten: string, x: number, z: number, sizeX: number, sizeZ: number }

-- 試験用ステージの目印の位置。区画の中心からのスタッドで、X は東、Z は南が +
export type KyotenIchi = { x: number, z: number, sizeX: number, sizeZ: number }
export type Keiyuten = { x: number, z: number }
export type TsunagariIchi = {
	kyotenA: string,
	kyotenB: string,
	-- kyotenA から kyotenB へたどる順の経由点
	keiyuten: { Keiyuten },
}
-- 落石地点。kyotenA と kyotenB は塞ぐ区間（つながり）の両端の拠点。wanaDake は罠だけの地点の印（#665。窮地の行の hikei が
-- 名指しで使う）: 書くと、秘計の落石の的にせず（プレイヤーも敵将も選べない）、秘計の使える場所にも数えず、旗も出さない。省くと
-- 今までどおり
export type RakusekiIchi = {
	id: string,
	kyotenA: string,
	kyotenB: string,
	x: number,
	z: number,
	wanaDake: boolean?,
}
-- 大火計地域。sizeX と sizeZ は範囲の大きさ。wanaDake は罠だけの地域の印（#407。敵の罠 Wana.luau の地域にだけ使う）: 書くと、
-- 秘計の大火計の的にせず（プレイヤーも敵将も選べない）、秘計の使える場所にも数えない（hikeiBashoOf。大火計地域の無い
-- ステージのまま = 大火計の枚を渡さない。#359）。地面の枠と罠の予兆は今までどおり出す。省くと今までどおり
export type DaikakeiIchi = { id: string, x: number, z: number, sizeX: number, sizeZ: number, wanaDake: boolean? }
-- 再出撃の退避地点。kyoten は退避先にする本陣の拠点 ID、facing は立つ向き（北から時計回りの度）
export type TaihiIchi = { id: string, kyoten: string, x: number, z: number, facing: number }
-- イベントシーンのカメラのショット。カメラの位置（y は地面からの高さ）と、見る先（lookY は地面からの高さ）
export type ShotIchi = { x: number, y: number, z: number, lookX: number, lookY: number, lookZ: number }
-- イベントシーンの役者の立ち位置と向き。facing は北から時計回りの度（北は z の -）
export type YakushaIchi = { x: number, z: number, facing: number }
export type EventSceneIchi = {
	-- ショットの名前から引くカメラ
	camera: { [string]: ShotIchi },
	-- 役者の名前（キャラクター ID か Player1〜Player4）から引く立ち位置
	yakusha: { [string]: YakushaIchi },
}
-- 出撃地点の位置と向き。facing は北から時計回りの度（北は z の -）
export type ShutsugekiIchi = { x: number, z: number, facing: number }
-- 門（#159 の PM判断 2026-11-20）。区画を東西に端から端まで仕切る壁を z の位置に立て、x を中心に幅 haba の口を開ける。
-- tate = true なら東西に抜ける門（#676）で、壁は x の位置で南北に延び、口は z を中心に開く（kyotenA は手前、kyotenB は先）。
-- kabeHani は壁の範囲（tate の門は z、ふつうの門は x。区画の中心から）で、省くと区画の端から端まで。向きの計算は Mon.luau。
-- 口は閉じている間、扉で塞ぐ（プレイヤーは通れない。MonService）。kyotenA と kyotenB は門をくぐるつながりの両端、
-- aki は開始時に開いているか。開け閉めは段階の目標の効果（Dankai.luau の koka）と窓口の SetMon。
-- 同じ z に門を並べると、1 枚の壁に口が並ぶ（#159 の伊賀3 の搦手門・大手門・水門。壁の分け方は Mon.hashiOf）。
-- tojiTomeru は、閉じている間この門のつながり kyotenA-kyotenB を通さない軍（#159 の伊賀3）。書いた軍の部隊と上忍は、門が
-- 閉じている間（開始時から閉じている門も）そのつながりを経路に選ばず、兵站線も延ばさない（MonService が止め、開けたら戻す）。
-- 省くと今までどおり（開始時から閉じている門は誰も止めず、後から閉じた門は敵軍だけ止める。MonService の先頭）。
-- akuKyoten は、味方軍の物になったらこの門が開く拠点（#691）。段の番を待たずに、その拠点を落とした時にその門だけが開く。
-- 開くのは出撃ごとに 1 回で、敵に取り返されても閉じない。段の効果 MonAkeru と両方書いてもよい（先に起きた方で開き、後は何も
-- しない）。省くと、段の効果と窓口だけで開け閉めする。
-- playerDake = true の門は、開いてもプレイヤーだけが通れる（#694。甲賀3 の地下道）。両軍の個体の体は、開いた後も見えない板で止まる
-- （MonService）。隊と兵站線はつながりをたどるので、kyotenA と kyotenB は結ばず、壁の表（A）と裏（B）を決めるためだけに書く。
-- tojiTomeru・akuKyoten は書けない（Mon.playerDakeProblems）。
-- zoenMae = true の門は、閉じている間も、手前にいる将への増援を門の手前に出す（#694 の甲賀3 の抜け道の門・三の門）。たどれる
-- 自軍の拠点の側に出す所が無い時だけ使う（HoshinService.zoenMichiOf）。省くと、閉じた門と相手の拠点に囲まれた将には増援を
-- 出さない。tojiTomeru と一緒に書く
export type MonIchi = {
	id: string,
	x: number,
	z: number,
	haba: number,
	kyotenA: string,
	kyotenB: string,
	aki: boolean,
	tate: boolean?, -- 東西に抜ける門か。省くと南北に抜ける
	kabeHani: Mon.KabeHani?, -- 壁の範囲 { hajime, owari }。省くと区画の端から端まで
	tojiTomeru: { Gun.Gun }?,
	-- 見た目の種類（#371。Mon.MITAME）。省くと門扉（Config.luau の Mon 節の Monpi の Kitei）。門扉にしない門は "Ita"、
	-- 開くと消える岩は "Iwa"（#704）
	mitame: string?,
	zai: string?, -- 門扉の縦材。省くと従来の扉板（Config.Mon.Monpi.Zai）
	akuKyoten: string?, -- 味方軍の物になったら、この門が開く拠点（#691）。省くと拠点では開かない
	playerDake: boolean?, -- 開いてもプレイヤーだけが通れる門か（#694）。省くと両軍の個体も通れる
	zoenMae: boolean?, -- 閉じている間も、囲まれた将への増援を門の手前に出すか（#694）。省くと出さない
	-- 床の高さ（ワールドの y）と、扉の高さ（#710 の地下の門）。省くと、口の真上から見た地面と Config.luau の Mon 節の Takasa
	yuka: number?,
	takasa: number?,
}
-- 地下の通り道（#710。計算は Chika.luau。掘るのは地形の道具）。mon は途中をふさぐ門で、地上の門の並び（mon）には入れない。プレイヤー
-- だけが通れる門（playerDake）にし、床の高さ yuka と壁の範囲 kabeHani を書く。開けるのは段の効果 MonAkeru
export type ChikaIchi = Chika.Ichi & { mon: MonIchi? }
-- 道の障壁（MichiShoheki.luau）の範囲に足す平らな広場（#710。区画の中心からの真ん中と大きさ）。道か拠点に重ねて置く。2 本の道に
-- 重ねると近道になる（MichiShoheki.chikamichiOf）
export type HirobaIchi = { id: string, x: number, z: number, sizeX: number, sizeZ: number }
-- 飛び道具の射線を遮る物（竹束・土塁。#402。Tobidogu.luau の Hako）。位置 (x, z) に、facing（北から時計回りの度）を
-- 奥行きの向きにして、幅 sizeX・奥行き sizeZ の箱を置く（facing 0 なら東西に幅、南北に奥行き）
export type SaegiriIchi = { id: string, x: number, z: number, sizeX: number, sizeZ: number, facing: number }
-- 渡れない川の四角（#658。計算は Kawa.luau。区画の中心からの位置と、東西・南北の大きさ）。橋の所は四角を分けて空ける。体を止める見えない壁を
-- 四角いっぱいに置き（ShogaiService。区画を Config.luau の Shogai 節の Kukaku に書く）、下忍の体もこの中には出さない
export type KawaIchi = Kawa.Shikaku

export type ShikenMejirushi = {
	-- 区画の大きさ（プレースの区画の範囲の目印と同じ値にする）
	kukakuSizeX: number,
	kukakuSizeZ: number,
	-- 出撃地点。出撃した順番（1から）で引き、パーティーの上限人数（Party 節の MaxMembers）だけ置く。
	-- 無ければプレースの区画の出撃地点を使う
	shutsugekiChiten: { ShutsugekiIchi }?,
	kyoten: { [string]: KyotenIchi },
	tsunagari: { TsunagariIchi },
	rakusekiChiten: { RakusekiIchi },
	daikakeiChiiki: { DaikakeiIchi },
	-- 再出撃の退避地点（#117）。無ければ置かない
	taihiChiten: { TaihiIchi }?,
	-- シーン ID から引くイベントシーンの目印
	eventScene: { [string]: EventSceneIchi }?,
	-- 灰箱の区画の中心（ワールドのスタッド。#159）。プレースにこのステージの区画がまだ無いとき、サーバーが起動のたびに
	-- 平らな床と範囲の目印だけの区画をここに作る（KukakuService。プレースには保存しない）。作るのは開発確認用の欄を
	-- 出している間（Studio。Haichi.kariKukakuWake）だけで、本番のサーバーには作らない。プレースに区画ができたら
	-- （#154）そちらを使うので、目印をプレースへ移すときにこの項目ごと外す。省くと作らない（区画はプレースに要る）
	kariKukaku: { x: number, z: number }?,
	-- 門と、門のある壁（#159）。無ければ置かない
	mon: { MonIchi }?,
	-- 飛び道具の射線を遮る物（#402）。無ければ置かない
	saegiri: { SaegiriIchi }?,
	-- 渡れない川（#658）。無ければ置かない
	kawa: { KawaIchi }?,
	-- 道の障壁の範囲に足す広場（#710）。無ければ拠点と道だけ
	hiroba: { HirobaIchi }?,
	-- 地下の通り道（#710）。無ければ置かない
	chika: { ChikaIchi }?,
}

-- プレースから読んだ落石地点の目印。Attribute の KyotenA・KyotenB が無ければ nil
export type RakusekiMejirushi = { id: string, kyotenA: string?, kyotenB: string? }

-- プレースから読んだ退避地点の目印。Attribute の Kyoten が無ければ nil
export type TaihiMejirushi = { id: string, kyoten: string? }

-- 兵站だけのつながり（#159 の PM判断 2026-11-21。本人「敵拠点⑧と①をつなげて」「門があって通れない」「兵站は切らない」）。
-- 兵站線と孤立の計算・兵站線の表示には入れるが、道ではない。プレイヤーも両軍の部隊・上忍・増援も通れず、経路にも選ばない
-- （tsunagari に入れない。歩く側はどこも tsunagari だけを読む）。keiyuten は表示の線がたどる点で、区画の中心からの位置
export type HeitanTsunagari = {
	kyotenA: string,
	kyotenB: string,
	keiyuten: { { x: number, z: number } }?,
}

export type Haichi = {
	stageId: string,
	kyoten: { Kyoten },
	tsunagari: { Tsunagari },
	-- 兵站だけのつながり。省くと無い
	heitanTsunagari: { HeitanTsunagari }?,
	butai: { Butai },
	-- 敵軍の上忍と首領が持ち込む秘計（枚の順）。キャラクター ID から引く。持ち込まない上忍と首領は入れない
	mochikomi: { [string]: { string } }?,
	-- 開始時に孤立していてよい拠点 ID（#159 の PM判断 2026-11-20。城の中で囲まれた味方拠点と、その先で切り離された敵の砦）。
	-- 省くと、開始時に孤立している拠点はどれも誤りにする。兵站線の上の孤立の宣言で、孤立として扱うかは別（孤立として扱わない
	-- ステージ Stages.luau の koritsuNashi でも、兵站線は変えないので宣言は残す。#212）
	koritsuKa: { string }?,
	-- 目印の位置をコードに持つ試験用ステージだけにある
	shikenMejirushi: ShikenMejirushi?,
}

local Haichi = {}

-- ステージ stageId の渡れない川の四角（#658）。無いステージは空
function Haichi.kawaOf(stageId: string?): { KawaIchi }
	local haichi = if stageId then Haichi.get(stageId) else nil
	local mejirushi = if haichi then haichi.shikenMejirushi else nil
	return if mejirushi then mejirushi.kawa or {} else {}
end

-- ステージ stageId の、道の障壁の範囲に足す平地（#710）。無いステージは空
function Haichi.hirobaOf(stageId: string?): { HirobaIchi }
	local haichi = if stageId then Haichi.get(stageId) else nil
	local mejirushi = if haichi then haichi.shikenMejirushi else nil
	return if mejirushi then mejirushi.hiroba or {} else {}
end

-- ステージ stageId の地下の通り道（#710）。無いステージは空
function Haichi.chikaOf(stageId: string?): { ChikaIchi }
	local haichi = if stageId then Haichi.get(stageId) else nil
	local mejirushi = if haichi then haichi.shikenMejirushi else nil
	return if mejirushi then mejirushi.chika or {} else {}
end

-- 目印 mejirushi の門の全部（地上の門の並びの後に、地下の通り道の門）。門を置く・開け閉めする側だけが使う。地上の道と壁の計算は
-- mejirushi.mon を読む
function Haichi.monOf(mejirushi: ShikenMejirushi): { MonIchi }
	local list = table.clone(mejirushi.mon or {})
	for _, chika in mejirushi.chika or {} do
		if chika.mon then
			table.insert(list, chika.mon)
		end
	end
	return list
end

Haichi.hoshinList = { "Koryaku", "Boei", "Kyuen" } :: { Hoshin }

local definitions: { [string]: Haichi } = {
	-- 伊賀第1ステージの仮版（#179）。正式な地形・人選（#37・#14）の前に、平らな床の区画で出撃から勝利まで通すための構成。
	-- 味方軍に本陣1つと通常拠点3つ、敵軍に本陣1つと通常拠点6つ（左・中央・右の筋に2つずつ。計11）を置き、開始時に両軍の兵站線は
	-- すべてつながる（#117 の PM判断 2026-11-04 09:02。敵の後ろの3つと左の両将を足した）。拠点の位置と道筋は配置図
	-- （docs/map/iga-1.md の「仮版」）に沿って、プレースの目印（tools/place/iga1_kari.luau で置く）に持つ。
	-- 配役は試験用ステージの上忍と首領を流用する（人選の確定ではない）。敵軍は峠のふもとに攻略の上忍2人（アウンは川辺へ、
	-- カルマは優先の攻略目標の竹林へ。#117 の PM判断追記 2026-11-10）、崖上に防衛の上忍を置き、峠のふもとは補充の守備、
	-- ほかの拠点と本陣は上忍のいない守備で守る。味方軍は門前と竹林から攻め上がる2部隊と本陣の守備で、
	-- 通常拠点の守備は補充（Kyoten 節の Shubi）で増える。敵軍の上忍と首領は秘計を持ち込まない（#135 の PM判断 10/20 朝。
	-- 敵の秘計は、伊賀1・敗北確認（Iga1Haiboku）の持ち込みで確かめる）
	Iga1 = {
		stageId = "Iga1",
		kyoten = {
			{ id = "IgaHonjin", honjin = true, gun = "Mikatagun", name = "伊賀の本陣" },
			{ id = "Monzen", honjin = false, gun = "Mikatagun", name = "門前" },
			{ id = "Chikurin", honjin = false, gun = "Mikatagun", name = "竹林" },
			{ id = "Kawabe", honjin = false, gun = "Mikatagun", name = "川辺" },
			{ id = "Fumoto", honjin = false, gun = "Tekigun", name = "峠のふもと" },
			{ id = "Gakeshita", honjin = false, gun = "Tekigun", name = "崖下" },
			{ id = "Kawakami", honjin = false, gun = "Tekigun", name = "川上" },
			{ id = "Gakeue", honjin = false, gun = "Tekigun", name = "崖上" },
			{ id = "Chufuku", honjin = false, gun = "Tekigun", name = "峠の中腹" },
			{ id = "Suigen", honjin = false, gun = "Tekigun", name = "水源" },
			{ id = "FumaHonjin", honjin = true, gun = "Tekigun", name = "風魔の本陣" },
		},
		tsunagari = {
			{ kyotenA = "IgaHonjin", kyotenB = "Monzen" },
			{ kyotenA = "Monzen", kyotenB = "Chikurin" },
			{ kyotenA = "Monzen", kyotenB = "Kawabe" },
			{ kyotenA = "Chikurin", kyotenB = "Fumoto" },
			{ kyotenA = "Kawabe", kyotenB = "Fumoto" },
			{ kyotenA = "Chikurin", kyotenB = "Gakeshita" },
			{ kyotenA = "Kawabe", kyotenB = "Kawakami" },
			{ kyotenA = "Gakeshita", kyotenB = "Gakeue" },
			{ kyotenA = "Fumoto", kyotenB = "Chufuku" },
			{ kyotenA = "Kawakami", kyotenB = "Suigen" },
			{ kyotenA = "Gakeue", kyotenB = "FumaHonjin" },
			{ kyotenA = "Chufuku", kyotenB = "FumaHonjin" },
			{ kyotenA = "Suigen", kyotenB = "FumaHonjin" },
		},
		butai = {
			{ id = "Mikata1", gun = "Mikatagun", jonin = "ShikenJonin3", hoshin = "Koryaku", kyoten = "Monzen" },
			{ id = "Mikata2", gun = "Mikatagun", jonin = nil, hoshin = "Boei", kyoten = "IgaHonjin" },
			-- 左に足した味方の将（仮配役。人選は #14）。道のりが一番近い崖下へ向かう。崖上から攻めに出る Teki6 と左の筋で当たる
			{ id = "Mikata3", gun = "Mikatagun", jonin = "ShikenJonin6", hoshin = "Koryaku", kyoten = "Chikurin" },
			-- アウン（#108）。攻略で川辺へ向かう（台本の B06 の門前には届かない。docs/story/iga-1.md）
			{ id = "Teki1", gun = "Tekigun", jonin = "Aun", hoshin = "Koryaku", kyoten = "Fumoto" },
			-- カルマ（#108）。左の竹林を先に攻める（#117 の PM判断追記 2026-11-10。本人の「カルマを左の拠点を攻める形にして」。
			-- 前は峠のふもとの防衛で、攻め込まなかった）。道のりだけで決めると川辺（397）が竹林（422）より先になるので、
			-- 優先の攻略目標に竹林を書く。竹林を落とすか、たどれなくなったら、ふだんの攻略の判断（道のりが一番近い相手の拠点）へ戻る。
			-- 峠のふもとは所属の拠点兵が無くなり、味方軍の通常拠点と同じ補充の守備（Kyoten 節の ShubiMokuhyo）で守る
			{
				id = "Teki2",
				gun = "Tekigun",
				jonin = "Karma",
				hoshin = "Koryaku",
				kyoten = "Fumoto",
				yusen = "Chikurin",
			},
			{ id = "Teki3", gun = "Tekigun", jonin = nil, hoshin = "Boei", kyoten = "FumaHonjin" },
			{ id = "Teki4", gun = "Tekigun", jonin = nil, hoshin = "Boei", kyoten = "Gakeshita" },
			{ id = "Teki5", gun = "Tekigun", jonin = nil, hoshin = "Boei", kyoten = "Kawakami" },
			{ id = "Teki7", gun = "Tekigun", jonin = nil, hoshin = "Boei", kyoten = "Gakeue" },
			-- 左に足した敵の将（仮配役。人選は #14）。崖上から攻めに出る（本人 2026-11-14「敵上忍が攻めてこない。カルマやアウン
			-- みたいに積極的に攻めてきてほしい」。前は崖上の防衛で、120 以内に相手が来るまで動かなかった）。道のりが一番近い相手の
			-- 拠点へ向かう（開始時は崖下を通って竹林）。崖下に置くと味方の将 36 が崖下の 113 に当たって 3 分半で消えたので
			-- （2026-11-04 のプレイヤーなしの測定）、置く拠点は崖上のまま。崖上の所属の拠点兵は先に書いた Teki7 のまま
			{ id = "Teki6", gun = "Tekigun", jonin = "ShikenJonin4", hoshin = "Koryaku", kyoten = "Gakeue" },
			{ id = "Teki8", gun = "Tekigun", jonin = nil, hoshin = "Boei", kyoten = "Chufuku" },
			{ id = "Teki9", gun = "Tekigun", jonin = nil, hoshin = "Boei", kyoten = "Suigen" },
		},
	},
	-- 甲賀1「消えた咲耶」の骨組み（#586。配置図は docs/map/koga-1.md）。区画 1000 × 1200 の灰箱。南の谷の入口（味方の本陣）から
	-- 北へ、谷口の陣 → 東西に分かれて沢・林 → 東の陣・西の陣 → 砦前の陣（敵軍の本陣）→ 門 → 奥の砦（味方。咲耶）。
	-- - 於兎は東、宇迦は西の筋を攻め上がり（戦線 sensen）、コンガは真ん中で谷口の陣を攻めてから近い相手の拠点へ向かう
	-- - 東の陣の狐白の分身と西の陣のゴコウは持ち場で待ち（mochiba）、1 段が済むと攻めに動き出す（Dankai.luau の Ugokidasu）
	-- - 砦の門は 2 段が済むまで閉じていて、閉じている間は両軍とも通さない（tojiTomeru。囲む兵は砦の中へ入らず、砦の
	--   耐久は減らない。#559・#654）
	-- - 狐白は開始時から奥の砦の中（門の内側）の持ち場にいて、咲耶と戦い続ける（mochiba・deruZure・ikkiuchi。#654）。門が閉じて
	--   いる間は 2 人とも体力が下限で止まり、門が開くと（2 段）攻略の部隊として砦を攻める
	-- - 分身とゴコウは、倒れた後に 1 回だけ再出撃する（saikiKaisu。#652 の本人の依頼 2026-12-26「敵将、一回ぐらい再出撃できるぐらいの
	--   兵力に」。兵力は Config.luau の Gundan 節の YobiheiRateStage）。再起先は自分の陣、落ちていれば 1 つ後ろの柵、砦前の陣の順
	-- - 東の柵・西の柵は、東西の陣と砦前の陣の間の、敵のもう一段の拠点（#652「もう一段敵拠点増やして」）
	Koga1 = {
		stageId = "Koga1",
		kyoten = {
			{ id = "TaniIriguchi", honjin = true, gun = "Mikatagun", name = "谷の入口" },
			{ id = "TaniguchiJin", honjin = false, gun = "Tekigun", name = "谷口の陣" },
			{ id = "HigashiSawa", honjin = false, gun = "Tekigun", name = "東の沢" },
			{ id = "NishiHayashi", honjin = false, gun = "Tekigun", name = "西の林" },
			{ id = "HigashiJin", honjin = false, gun = "Tekigun", name = "東の陣" },
			{ id = "NishiJin", honjin = false, gun = "Tekigun", name = "西の陣" },
			{ id = "HigashiSaku", honjin = false, gun = "Tekigun", name = "東の柵" },
			{ id = "NishiSaku", honjin = false, gun = "Tekigun", name = "西の柵" },
			{ id = "ToridMae", honjin = true, gun = "Tekigun", name = "砦前の陣" },
			{ id = "OkuToride", honjin = false, gun = "Mikatagun", name = "奥の砦" },
		},
		tsunagari = {
			{ kyotenA = "TaniIriguchi", kyotenB = "TaniguchiJin" },
			{ kyotenA = "TaniguchiJin", kyotenB = "HigashiSawa" },
			{ kyotenA = "TaniguchiJin", kyotenB = "NishiHayashi" },
			{ kyotenA = "HigashiSawa", kyotenB = "HigashiJin" },
			{ kyotenA = "NishiHayashi", kyotenB = "NishiJin" },
			{ kyotenA = "HigashiJin", kyotenB = "HigashiSaku" },
			{ kyotenA = "NishiJin", kyotenB = "NishiSaku" },
			{ kyotenA = "HigashiSaku", kyotenB = "ToridMae" },
			{ kyotenA = "NishiSaku", kyotenB = "ToridMae" },
			{ kyotenA = "ToridMae", kyotenB = "OkuToride" },
		},
		butai = {
			{ id = "MikataHonjin", gun = "Mikatagun", jonin = nil, hoshin = "Boei", kyoten = "TaniIriguchi" },
			{
				id = "MikataOto",
				gun = "Mikatagun",
				jonin = "KariOtoKo",
				hoshin = "Koryaku",
				kyoten = "TaniIriguchi",
				sensen = { "TaniguchiJin", "HigashiSawa", "HigashiJin", "HigashiSaku", "ToridMae" },
			},
			{
				id = "MikataUka",
				gun = "Mikatagun",
				jonin = "KariUkaKo",
				hoshin = "Koryaku",
				kyoten = "TaniIriguchi",
				sensen = { "TaniguchiJin", "NishiHayashi", "NishiJin", "NishiSaku", "ToridMae" },
			},
			{
				id = "MikataKonga",
				gun = "Mikatagun",
				jonin = "KariKongaKo",
				hoshin = "Koryaku",
				kyoten = "TaniIriguchi",
				yusen = "TaniguchiJin",
			},
			{ id = "TekiTaniguchi", gun = "Tekigun", jonin = nil, hoshin = "Boei", kyoten = "TaniguchiJin" },
			{ id = "TekiHigashiSawa", gun = "Tekigun", jonin = nil, hoshin = "Boei", kyoten = "HigashiSawa" },
			{ id = "TekiNishiHayashi", gun = "Tekigun", jonin = nil, hoshin = "Boei", kyoten = "NishiHayashi" },
			{ id = "TekiHigashiSaku", gun = "Tekigun", jonin = nil, hoshin = "Boei", kyoten = "HigashiSaku" },
			{ id = "TekiNishiSaku", gun = "Tekigun", jonin = nil, hoshin = "Boei", kyoten = "NishiSaku" },
			{
				id = "TekiBunshin",
				gun = "Tekigun",
				jonin = "KariKohakuBun",
				hoshin = "Koryaku",
				kyoten = "HigashiJin",
				mochiba = true,
				-- 分身は本人より体力が低い（Config.luau の Stats 節の TsuyosaKumi の Bunshin）
				tsuyosa = "Bunshin",
				saikiKaisu = 1,
				saikiSaki = { "HigashiJin", "HigashiSaku", "ToridMae" },
			},
			{
				id = "TekiGoko",
				gun = "Tekigun",
				jonin = "KariGoko",
				hoshin = "Koryaku",
				kyoten = "NishiJin",
				mochiba = true,
				saikiKaisu = 1,
				saikiSaki = { "NishiJin", "NishiSaku", "ToridMae" },
			},
			{ id = "TekiHonjin", gun = "Tekigun", jonin = nil, hoshin = "Boei", kyoten = "ToridMae" },
			{
				id = "TekiKohaku",
				gun = "Tekigun",
				jonin = "KariKohakuKo",
				hoshin = "Koryaku",
				-- 配置の拠点は自分の軍の砦前の陣（部隊は自分の軍の拠点から始める決まり）。持ち場を北へ 208 ずらして、奥の砦の
				-- 中（咲耶のいる中心 z -450 の 22 手前）にする。開始時からいて、門が開くと攻めに動き出す
				kyoten = "ToridMae",
				mochiba = true,
				deruZure = { x = 0, z = -208 },
				ikkiuchi = { aite = "KariSakuyaKo", kyoten = "OkuToride", mon = "ToridMon" },
				-- 倒すと勝ち（4 段）なので、再出撃しない
				saikiNashi = true,
			},
		},
		-- 奥の砦は開始時から敵の陣に囲まれて、味方の本陣とつながらない
		koritsuKa = { "OkuToride" },
		shikenMejirushi = {
			kukakuSizeX = 1000,
			kukakuSizeZ = 1200,
			-- 使用中の灰箱はロビー（原点）・伊賀1（x 3000）・Test（x -3000）・伊賀2（z -5500〜-3500）・伊賀3（z -8500〜-7500）・
			-- 伊賀4（z -12100〜-10900）。甲賀1 は z -15100〜-13900
			kariKukaku = { x = 0, z = -14500 },
			-- 出撃地点は谷の入口（味方の本陣）の北の口。谷口の陣の中心まで 180 で、出てすぐには襲われない
			shutsugekiChiten = {
				{ x = -18, z = 400, facing = 0 },
				{ x = -6, z = 400, facing = 0 },
				{ x = 6, z = 400, facing = 0 },
				{ x = 18, z = 400, facing = 0 },
			},
			kyoten = {
				TaniIriguchi = { x = 0, z = 480, sizeX = 110, sizeZ = 110 },
				TaniguchiJin = { x = 0, z = 220, sizeX = 90, sizeZ = 90 },
				HigashiSawa = { x = 260, z = 60, sizeX = 80, sizeZ = 80 },
				NishiHayashi = { x = -260, z = 60, sizeX = 80, sizeZ = 80 },
				HigashiJin = { x = 300, z = -160, sizeX = 90, sizeZ = 90 },
				NishiJin = { x = -300, z = -160, sizeX = 90, sizeZ = 90 },
				HigashiSaku = { x = 150, z = -220, sizeX = 80, sizeZ = 80 },
				NishiSaku = { x = -150, z = -220, sizeX = 80, sizeZ = 80 },
				ToridMae = { x = 0, z = -220, sizeX = 100, sizeZ = 100 },
				OkuToride = { x = 0, z = -450, sizeX = 120, sizeZ = 120 },
			},
			tsunagari = {
				{ kyotenA = "TaniIriguchi", kyotenB = "TaniguchiJin", keiyuten = {} },
				{ kyotenA = "TaniguchiJin", kyotenB = "HigashiSawa", keiyuten = { { x = 150, z = 150 } } },
				{ kyotenA = "TaniguchiJin", kyotenB = "NishiHayashi", keiyuten = { { x = -150, z = 150 } } },
				{ kyotenA = "HigashiSawa", kyotenB = "HigashiJin", keiyuten = { { x = 310, z = -50 } } },
				{ kyotenA = "NishiHayashi", kyotenB = "NishiJin", keiyuten = { { x = -310, z = -50 } } },
				{ kyotenA = "HigashiJin", kyotenB = "HigashiSaku", keiyuten = {} },
				{ kyotenA = "NishiJin", kyotenB = "NishiSaku", keiyuten = {} },
				{ kyotenA = "HigashiSaku", kyotenB = "ToridMae", keiyuten = {} },
				{ kyotenA = "NishiSaku", kyotenB = "ToridMae", keiyuten = {} },
				{ kyotenA = "ToridMae", kyotenB = "OkuToride", keiyuten = {} },
			},
			rakusekiChiten = {},
			-- 東の沢と西の林の、拠点の範囲の全部（#654 の本人の依頼 2026-12-26「大火計地点、両サイドの一個目の拠点全部にしようか。
			-- で拠点内に燃えそうな草いっぱい生やしといて」。前は、その先の道の途中の草の道 2 つ。#653）。草は Koga1Chikei.luau の
			-- KUSA と Koga1Jin.luau の kusa。拠点の位置か大きさを変えたら、ここもそろえる
			daikakeiChiiki = {
				{ id = "KusaHigashi", x = 260, z = 60, sizeX = 80, sizeZ = 80 },
				{ id = "KusaNishi", x = -260, z = 60, sizeX = 80, sizeZ = 80 },
			},
			-- 味方軍の本陣（谷の入口）の退避地点。本陣の範囲（南の縁は z 535）の南の外に、北を向けて置く
			taihiChiten = {
				{ id = "T1", kyoten = "TaniIriguchi", x = 0, z = 570, facing = 0 },
				{ id = "T2", kyoten = "TaniIriguchi", x = -90, z = 560, facing = 0 },
				{ id = "T3", kyoten = "TaniIriguchi", x = 90, z = 560, facing = 0 },
			},
			-- 砦の門。砦前の陣（北の縁は z -270）と奥の砦（南の縁は z -390）の間の壁に 1 つ。2 段が済むと開く
			mon = {
				{
					id = "ToridMon",
					x = 0,
					z = -335,
					haba = 40,
					kyotenA = "ToridMae",
					kyotenB = "OkuToride",
					aki = false,
					tojiTomeru = { "Mikatagun", "Tekigun" },
				},
			},
		},
	},
	-- 甲賀2「岩爺の追撃」（#656・#669。図は docs/map/koga-2.md）。3 本の谷（西・中・東）を攻め上がり、罠が開いた後に同じ谷を退く
	-- - 味方の 3 隊は、橋向こうの陣を落とすと自分の谷の野営まで駆け、そこから自力で攻め上がる（段の効果 TaiIdo の sensen）。宇迦と
	--   於兎の戦線に敵の本陣は入れない（入れると、退く道が 2 人とも中の谷になる）
	-- - ゴコウ・大軍・シンラ・咲耶と狐白・伏兵は待つ部隊（machi）で、段の効果か窮地で出る
	Koga2 = {
		stageId = "Koga2",
		kyoten = {
			{ id = "KogaKishi", honjin = true, gun = "Mikatagun", name = "甲賀の岸" },
			{ id = "HashiMukou", honjin = false, gun = "Tekigun", name = "橋向こうの陣" },
			{ id = "NishiJin", honjin = false, gun = "Tekigun", name = "西の陣" },
			{ id = "NakaJin", honjin = false, gun = "Tekigun", name = "中の陣" },
			{ id = "HigashiJin", honjin = false, gun = "Tekigun", name = "東の陣" },
			{ id = "NishiYaei", honjin = false, gun = "Tekigun", name = "西の野営" },
			{ id = "NakaYaei", honjin = false, gun = "Tekigun", name = "中の野営" },
			{ id = "HigashiYaei", honjin = false, gun = "Tekigun", name = "東の野営" },
			{ id = "NishiTani", honjin = false, gun = "Tekigun", name = "西の谷" },
			{ id = "NakaTani", honjin = false, gun = "Tekigun", name = "中の谷" },
			{ id = "HigashiTani", honjin = false, gun = "Tekigun", name = "東の谷" },
			{ id = "NishiOku", honjin = false, gun = "Tekigun", name = "西の奥" },
			{ id = "HigashiOku", honjin = false, gun = "Tekigun", name = "東の奥" },
			{ id = "OkuHonjin", honjin = true, gun = "Tekigun", name = "敵の本陣" },
			-- 川沿いの退き道の 3 拠点（#677）。始めは関門が閉じていて、どちらの軍も入れない
			{ id = "Kawa1", honjin = false, gun = "Tekigun", name = "川辺の陣" },
			{ id = "Kawa2", honjin = false, gun = "Tekigun", name = "岩間の陣" },
			{ id = "Kawa3", honjin = false, gun = "Tekigun", name = "渡し場の陣" },
		},
		tsunagari = {
			{ kyotenA = "KogaKishi", kyotenB = "HashiMukou" },
			{ kyotenA = "HashiMukou", kyotenB = "NishiJin" },
			{ kyotenA = "HashiMukou", kyotenB = "NakaJin" },
			{ kyotenA = "HashiMukou", kyotenB = "HigashiJin" },
			{ kyotenA = "NishiJin", kyotenB = "NishiYaei" },
			{ kyotenA = "NakaJin", kyotenB = "NakaYaei" },
			{ kyotenA = "HigashiJin", kyotenB = "HigashiYaei" },
			{ kyotenA = "NishiYaei", kyotenB = "NishiTani" },
			{ kyotenA = "NakaYaei", kyotenB = "NakaTani" },
			{ kyotenA = "HigashiYaei", kyotenB = "HigashiTani" },
			{ kyotenA = "NishiYaei", kyotenB = "NakaYaei" },
			{ kyotenA = "NakaYaei", kyotenB = "HigashiYaei" },
			{ kyotenA = "NishiTani", kyotenB = "NakaTani" },
			{ kyotenA = "NakaTani", kyotenB = "HigashiTani" },
			{ kyotenA = "NishiTani", kyotenB = "NishiOku" },
			{ kyotenA = "HigashiTani", kyotenB = "HigashiOku" },
			{ kyotenA = "NakaTani", kyotenB = "OkuHonjin" },
			{ kyotenA = "NishiOku", kyotenB = "OkuHonjin" },
			{ kyotenA = "HigashiOku", kyotenB = "OkuHonjin" },
			{ kyotenA = "HashiMukou", kyotenB = "Kawa1" },
			{ kyotenA = "Kawa1", kyotenB = "Kawa2" },
			{ kyotenA = "Kawa2", kyotenB = "Kawa3" },
		},
		butai = {
			{ id = "MikataHonjin", gun = "Mikatagun", jonin = nil, hoshin = "Boei", kyoten = "KogaKishi" },
			{
				id = "MikataOto",
				gun = "Mikatagun",
				jonin = "KariOtoKo",
				hoshin = "Koryaku",
				kyoten = "KogaKishi",
				sensen = { "HashiMukou", "HigashiJin", "HigashiYaei", "HigashiTani", "HigashiOku" },
			},
			{
				id = "MikataUka",
				gun = "Mikatagun",
				jonin = "KariUkaKo",
				hoshin = "Koryaku",
				kyoten = "KogaKishi",
				sensen = { "HashiMukou", "NishiJin", "NishiYaei", "NishiTani", "NishiOku" },
			},
			{
				id = "MikataKonga",
				gun = "Mikatagun",
				jonin = "KariKongaKo",
				hoshin = "Koryaku",
				kyoten = "KogaKishi",
				sensen = { "HashiMukou", "NakaJin", "NakaYaei", "NakaTani", "OkuHonjin" },
			},
			{ id = "TekiHashi", gun = "Tekigun", jonin = nil, hoshin = "Boei", kyoten = "HashiMukou" },
			{ id = "TekiNishi", gun = "Tekigun", jonin = nil, hoshin = "Boei", kyoten = "NishiJin" },
			{ id = "TekiNaka", gun = "Tekigun", jonin = nil, hoshin = "Boei", kyoten = "NakaJin" },
			{ id = "TekiHigashi", gun = "Tekigun", jonin = nil, hoshin = "Boei", kyoten = "HigashiJin" },
			{ id = "TekiNishiYaei", gun = "Tekigun", jonin = nil, hoshin = "Boei", kyoten = "NishiYaei" },
			{ id = "TekiNakaYaei", gun = "Tekigun", jonin = nil, hoshin = "Boei", kyoten = "NakaYaei" },
			{ id = "TekiHigashiYaei", gun = "Tekigun", jonin = nil, hoshin = "Boei", kyoten = "HigashiYaei" },
			{ id = "TekiNishiTani", gun = "Tekigun", jonin = nil, hoshin = "Boei", kyoten = "NishiTani" },
			{ id = "TekiNakaTani", gun = "Tekigun", jonin = nil, hoshin = "Boei", kyoten = "NakaTani" },
			{ id = "TekiHigashiTani", gun = "Tekigun", jonin = nil, hoshin = "Boei", kyoten = "HigashiTani" },
			{ id = "TekiNishiOku", gun = "Tekigun", jonin = nil, hoshin = "Boei", kyoten = "NishiOku" },
			{ id = "TekiHigashiOku", gun = "Tekigun", jonin = nil, hoshin = "Boei", kyoten = "HigashiOku" },
			{ id = "TekiHonjin", gun = "Tekigun", jonin = nil, hoshin = "Boei", kyoten = "OkuHonjin" },
			-- 川沿いの退き道の守備（#677）。川辺の陣は、船待ちの後に薙ぎ倒して抜ける所なので多い
			{ id = "TekiKawa1", gun = "Tekigun", jonin = nil, hoshin = "Boei", kyoten = "Kawa1" },
			{ id = "TekiKawa2", gun = "Tekigun", jonin = nil, hoshin = "Boei", kyoten = "Kawa2" },
			{ id = "TekiKawa3", gun = "Tekigun", jonin = nil, hoshin = "Boei", kyoten = "Kawa3" },
			-- 中の陣の番頭 2 人。1 段が済むと、戦わずに敵の本陣へ引く（追わせるための誘い）
			{
				id = "TekiHira1",
				gun = "Tekigun",
				jonin = "KariNeHira1",
				hoshin = "Boei",
				kyoten = "NakaJin",
				mochiba = true,
				deruZure = { x = 28, z = 0 },
			},
			{
				id = "TekiHira2",
				gun = "Tekigun",
				jonin = "KariNeHira2",
				hoshin = "Boei",
				kyoten = "NakaJin",
				mochiba = true,
				deruZure = { x = -28, z = 0 },
			},
			-- 1 段が済むと敵の本陣に出る（先に倒されると、3 隊が橋のそばにいるまま罠が開く）。体力 2 倍（本人 2026-12-27。甲賀1 の
			-- ゴコウはそのまま）
			{
				id = "TekiGoko",
				gun = "Tekigun",
				jonin = "KariGoko",
				hoshin = "Boei",
				kyoten = "OkuHonjin",
				machi = true,
				tsuyosa = "TairyokuNibai",
			},
			-- 2 段の後: 北の奥から来る大軍の先手 2 隊。野営の列 → 1 列目 → 橋向こうの陣と、段ごとに進む。この 2 隊と下の 3・4 は、船待ちと
			-- 退き道の追手にもなるので、追いつける足の組（Oiashi。#682）
			{
				id = "TekiJin1",
				gun = "Tekigun",
				jonin = "KariNeJin1",
				hoshin = "Boei",
				kyoten = "OkuHonjin",
				machi = true,
				yobiheiNashi = true,
				tsuyosa = "Oiashi",
				deruZure = { x = -50, z = -120 },
			},
			{
				id = "TekiJin2",
				gun = "Tekigun",
				jonin = "KariNeJin2",
				hoshin = "Boei",
				kyoten = "OkuHonjin",
				machi = true,
				yobiheiNashi = true,
				tsuyosa = "Oiashi",
				deruZure = { x = 50, z = -120 },
			},
			-- 3 段の間に味方の 3 人を囲む伏兵（Dankai.luau の kyuchi）。兵は配置の数だけで、増援は来ない。1・2 は必ずの災難（大火計・
			-- 落石）、分身の 2 体は必ずの災難（コンガ）、3〜5 は谷の奥にいた隊だけに来る追手
			{
				id = "TekiFuse1",
				gun = "Tekigun",
				jonin = "KariNeFuse1",
				hoshin = "Boei",
				kyoten = "HigashiJin",
				machi = true,
				yobiheiNashi = true,
			},
			{
				id = "TekiFuse2",
				gun = "Tekigun",
				jonin = "KariNeFuse2",
				hoshin = "Boei",
				kyoten = "NishiJin",
				machi = true,
				yobiheiNashi = true,
			},
			{
				id = "TekiBunshin1",
				gun = "Tekigun",
				jonin = "KariKohakuBunNe1",
				hoshin = "Boei",
				kyoten = "NakaJin",
				machi = true,
				yobiheiNashi = true,
				tsuyosa = "Bunshin",
			},
			{
				id = "TekiBunshin2",
				gun = "Tekigun",
				jonin = "KariKohakuBunNe2",
				hoshin = "Boei",
				kyoten = "NakaJin",
				machi = true,
				yobiheiNashi = true,
				tsuyosa = "Bunshin",
			},
			{
				id = "TekiFuse3",
				gun = "Tekigun",
				jonin = "KariNeFuse3",
				hoshin = "Boei",
				kyoten = "HigashiTani",
				machi = true,
				yobiheiNashi = true,
			},
			{
				id = "TekiFuse4",
				gun = "Tekigun",
				jonin = "KariNeFuse4",
				hoshin = "Boei",
				kyoten = "NishiTani",
				machi = true,
				yobiheiNashi = true,
			},
			{
				id = "TekiFuse5",
				gun = "Tekigun",
				jonin = "KariNeFuse5",
				hoshin = "Boei",
				kyoten = "NakaTani",
				machi = true,
				yobiheiNashi = true,
			},
			-- 4 段の後: 橋を爆破して攻めて来るシンラ。5 段の間の敵の上忍は、シンラ・先手 2 隊・この 2 隊を枠にして出し続ける
			-- （Dankai.luau の oiteMugen。再編で部隊の ID が替わると追えなくなるので、予備兵は持たせない）
			{
				id = "TekiShinra",
				gun = "Tekigun",
				jonin = "KariShinra",
				hoshin = "Boei",
				kyoten = "HashiMukou",
				machi = true,
				yobiheiNashi = true,
				tsuyosa = "TairyokuNibai",
				deruZure = { x = 0, z = -60 },
			},
			{
				id = "TekiJin3",
				gun = "Tekigun",
				jonin = "KariNeJin3",
				hoshin = "Koryaku",
				kyoten = "NakaJin",
				machi = true,
				yobiheiNashi = true,
				tsuyosa = "Oiashi",
			},
			{
				id = "TekiJin4",
				gun = "Tekigun",
				jonin = "KariNeJin4",
				hoshin = "Koryaku",
				kyoten = "HigashiJin",
				machi = true,
				yobiheiNashi = true,
				tsuyosa = "Oiashi",
			},
			-- 船を待つ間の残り 1 分半で、北から来る咲耶（倒せない）と狐白（倒せる）。2 人とも、振りの速い組（KyotekiOu。#681）で、足・攻撃・
			-- 体力は人物ごと（Config.luau の TsuyosaKumiHito）。再編で部隊の ID が替わると追えなくなるので、予備兵は持たせない
			{
				id = "TekiSakuya",
				gun = "Tekigun",
				jonin = "KariSakuyaNe",
				hoshin = "Boei",
				kyoten = "NakaJin",
				machi = true,
				yobiheiNashi = true,
				tsuyosa = "KyotekiOu",
				deruZure = { x = 0, z = 60 },
			},
			{
				id = "TekiKohaku",
				gun = "Tekigun",
				jonin = "KariKohakuNe",
				hoshin = "Boei",
				kyoten = "NakaJin",
				machi = true,
				yobiheiNashi = true,
				tsuyosa = "KyotekiOu",
				deruZure = { x = 0, z = 10 },
			},
			-- 退き道の関で待つ、2 度目のゴコウとシンラ（#678）。前の段が済むと出る
			{
				id = "TekiGokoSai",
				gun = "Tekigun",
				jonin = "KariGokoSai",
				hoshin = "Boei",
				kyoten = "Kawa2",
				machi = true,
				yobiheiNashi = true,
			},
			{
				id = "TekiShinraSai",
				gun = "Tekigun",
				jonin = "KariShinraSai",
				hoshin = "Boei",
				kyoten = "Kawa3",
				machi = true,
				yobiheiNashi = true,
				tsuyosa = "TairyokuNibai",
			},
		},
		shikenMejirushi = {
			kukakuSizeX = 1360,
			kukakuSizeZ = 1600,
			-- 甲賀1（z -15100〜-13900）の北。甲賀2 は z -18500〜-16900
			kariKukaku = { x = 0, z = -17700 },
			-- 出撃地点は甲賀の岸の北の口で、橋のすぐ南
			shutsugekiChiten = {
				{ x = -18, z = 615, facing = 0 },
				{ x = -6, z = 615, facing = 0 },
				{ x = 6, z = 615, facing = 0 },
				{ x = 18, z = 615, facing = 0 },
			},
			kyoten = {
				KogaKishi = { x = 0, z = 680, sizeX = 110, sizeZ = 110 },
				HashiMukou = { x = 0, z = 440, sizeX = 110, sizeZ = 110 },
				NishiJin = { x = -230, z = 228, sizeX = 90, sizeZ = 90 },
				NakaJin = { x = 0, z = 228, sizeX = 80, sizeZ = 80 },
				HigashiJin = { x = 230, z = 228, sizeX = 90, sizeZ = 90 },
				NishiYaei = { x = -230, z = 16, sizeX = 80, sizeZ = 80 },
				NakaYaei = { x = 0, z = 16, sizeX = 80, sizeZ = 80 },
				HigashiYaei = { x = 230, z = 16, sizeX = 80, sizeZ = 80 },
				NishiTani = { x = -230, z = -196, sizeX = 80, sizeZ = 80 },
				NakaTani = { x = 0, z = -196, sizeX = 80, sizeZ = 80 },
				HigashiTani = { x = 230, z = -196, sizeX = 80, sizeZ = 80 },
				NishiOku = { x = -230, z = -408, sizeX = 80, sizeZ = 80 },
				HigashiOku = { x = 230, z = -408, sizeX = 80, sizeZ = 80 },
				OkuHonjin = { x = 0, z = -620, sizeX = 120, sizeZ = 120 },
				Kawa1 = { x = 250, z = 466, sizeX = 84, sizeZ = 72 },
				Kawa2 = { x = 415, z = 152, sizeX = 72, sizeZ = 72 },
				Kawa3 = { x = 585, z = 466, sizeX = 72, sizeZ = 72 },
			},
			tsunagari = {
				{
					kyotenA = "KogaKishi",
					kyotenB = "HashiMukou",
					keiyuten = { { x = 0, z = 605 }, { x = 0, z = 515 } },
				},
				{ kyotenA = "HashiMukou", kyotenB = "NishiJin", keiyuten = {} },
				{ kyotenA = "HashiMukou", kyotenB = "NakaJin", keiyuten = {} },
				{ kyotenA = "HashiMukou", kyotenB = "HigashiJin", keiyuten = {} },
				{ kyotenA = "NishiJin", kyotenB = "NishiYaei", keiyuten = {} },
				{ kyotenA = "NakaJin", kyotenB = "NakaYaei", keiyuten = {} },
				{ kyotenA = "HigashiJin", kyotenB = "HigashiYaei", keiyuten = {} },
				{ kyotenA = "NishiYaei", kyotenB = "NishiTani", keiyuten = {} },
				{ kyotenA = "NakaYaei", kyotenB = "NakaTani", keiyuten = {} },
				{ kyotenA = "HigashiYaei", kyotenB = "HigashiTani", keiyuten = {} },
				{ kyotenA = "NishiYaei", kyotenB = "NakaYaei", keiyuten = {} },
				{ kyotenA = "NakaYaei", kyotenB = "HigashiYaei", keiyuten = {} },
				{ kyotenA = "NishiTani", kyotenB = "NakaTani", keiyuten = {} },
				{ kyotenA = "NakaTani", kyotenB = "HigashiTani", keiyuten = {} },
				{ kyotenA = "NishiTani", kyotenB = "NishiOku", keiyuten = {} },
				{ kyotenA = "HigashiTani", kyotenB = "HigashiOku", keiyuten = {} },
				{ kyotenA = "NakaTani", kyotenB = "OkuHonjin", keiyuten = {} },
				{ kyotenA = "NishiOku", kyotenB = "OkuHonjin", keiyuten = {} },
				{ kyotenA = "HigashiOku", kyotenB = "OkuHonjin", keiyuten = {} },
				{
					kyotenA = "HashiMukou",
					kyotenB = "Kawa1",
					keiyuten = { { x = 110, z = 458 }, { x = 160, z = 458 } },
				},
				{
					kyotenA = "Kawa1",
					kyotenB = "Kawa2",
					keiyuten = { { x = 350, z = 462 }, { x = 412, z = 416 } },
				},
				{
					kyotenA = "Kawa2",
					kyotenB = "Kawa3",
					keiyuten = { { x = 502, z = 126 }, { x = 576, z = 164 }, { x = 585, z = 214 } },
				},
			},
			-- 3 段の災難の落石と大火計（Dankai.luau の kyuchi の hikei）。罠だけの場所で、秘計では使えない
			rakusekiChiten = {
				{
					id = "NishiRakuseki",
					kyotenA = "NishiJin",
					kyotenB = "NishiYaei",
					x = -230,
					z = 130,
					wanaDake = true,
				},
			},
			daikakeiChiiki = {
				{ id = "HigashiHi", x = 230, z = 86, sizeX = 90, sizeZ = 90, wanaDake = true },
			},
			-- 甲賀の岸の南、橋が落ちた後の橋向こうの陣の南（岸との間）、退き道の 3 拠点の中
			taihiChiten = {
				{ id = "T1", kyoten = "KogaKishi", x = 0, z = 770, facing = 0 },
				{ id = "T2", kyoten = "KogaKishi", x = -90, z = 760, facing = 0 },
				{ id = "T3", kyoten = "KogaKishi", x = 90, z = 760, facing = 0 },
				{ id = "T4", kyoten = "HashiMukou", x = 0, z = 502, facing = 0 },
				{ id = "T5", kyoten = "HashiMukou", x = -40, z = 502, facing = 0 },
				{ id = "T6", kyoten = "HashiMukou", x = 40, z = 502, facing = 0 },
				-- 退き道の 3 拠点の中（#677）。先の関門か、渡し場を向く。船着き場（段の着く所）の近くには置かない
				{ id = "T7", kyoten = "Kawa1", x = 250, z = 448, facing = 90 },
				{ id = "T8", kyoten = "Kawa1", x = 250, z = 484, facing = 90 },
				{ id = "T9", kyoten = "Kawa2", x = 415, z = 134, facing = 90 },
				{ id = "T10", kyoten = "Kawa2", x = 415, z = 170, facing = 90 },
				{ id = "T11", kyoten = "Kawa3", x = 571, z = 444, facing = 180 },
				{ id = "T12", kyoten = "Kawa3", x = 599, z = 444, facing = 180 },
			},
			-- 退き道の関門（#677）。関1 は川沿いを東西に抜け、壁は北の尾根から川の水ぎわまで。関2 は上りの山道、関3 は下りの山道を
			-- 南北に抜け、壁は両脇の崖まで。始めは閉じていて、開くまでどちらの軍も通さない
			mon = {
				{
					id = "Seki1",
					x = 132,
					z = 458,
					haba = 40,
					tate = true,
					kabeHani = { hajime = 400, owari = 527 },
					kyotenA = "HashiMukou",
					kyotenB = "Kawa1",
					aki = false,
					tojiTomeru = { "Mikatagun", "Tekigun" },
				},
				{
					id = "Seki2",
					x = 415,
					z = 350,
					haba = 40,
					kabeHani = { hajime = 359, owari = 471 },
					kyotenA = "Kawa1",
					kyotenB = "Kawa2",
					aki = false,
					tojiTomeru = { "Mikatagun", "Tekigun" },
				},
				{
					id = "Seki3",
					x = 585,
					z = 250,
					haba = 40,
					kabeHani = { hajime = 529, owari = 641 },
					kyotenA = "Kawa2",
					kyotenB = "Kawa3",
					aki = false,
					tojiTomeru = { "Mikatagun", "Tekigun" },
				},
			},
			-- 国境の川（z 525〜595）。橋（x -20〜20）の所だけ空ける。橋が落ちると HashiService が 1 枚につなぐ
			kawa = {
				{ x = -350, z = 560, sizeX = 660, sizeZ = 70 },
				{ x = 350, z = 560, sizeX = 660, sizeZ = 70 },
			},
			-- 勝った後のシーン（#660・#677・#687）。岩爺は船着き場の水際（585, 511）に立ち、追手と咲耶は北から来る。狐白は岩爺の真後ろ。
			-- 船に据えるショット（Funade・Fune）は、船が着いた所（585, 537）にある時の位置で書く（高さは川底から）
			eventScene = {
				Koga2Kachi = {
					camera = {
						-- 艫のコンガの肩越しに、遠ざかる岸の岩爺
						Funade = { x = 577.95, y = 10.7, z = 541.5, lookX = 563.65, lookY = 5.1, lookZ = 527.5 },
						-- 船を見送る岩爺の顔。背中の先に追手が駆け込む
						Miokuru = { x = 586.8, y = 3.4, z = 516.6, lookX = 585.8, lookY = 3.3, lookZ = 511 },
						-- 岩爺の背中と追手。開いた道の奥から咲耶が来る
						Michi = { x = 590, y = 5.4, z = 521, lookX = 586.2, lookY = 2.7, lookZ = 503 },
						MichiYoru = { x = 589.4, y = 4.8, z = 519.2, lookX = 586, lookY = 2.7, lookZ = 503 },
						-- うなだれて歩く咲耶を、足元まで。歩みに合わせて寄せる
						Ayumi = { x = 591.2, y = 2.2, z = 508.6, lookX = 585.2, lookY = 2.4, lookZ = 504 },
						AyumiYoru = { x = 590.6, y = 2.4, z = 510.2, lookX = 585.2, lookY = 2.5, lookZ = 507 },
						-- 気づいた岩爺の顔。ここから先は、2 人をいつも東から撮る（岩爺が左、咲耶が右）
						GanziKao = { x = 586.9, y = 3.7, z = 508, lookX = 585, lookY = 3.55, lookZ = 511 },
						-- 咲耶へ手を差し出す岩爺
						Te = { x = 590.8, y = 3.7, z = 506.2, lookX = 585.2, lookY = 2.8, lookZ = 509.2 },
						-- 顔を上げる咲耶
						SakuyaKao = { x = 587.2, y = 3.5, z = 510.2, lookX = 585, lookY = 3.7, lookZ = 506.9 },
						-- 届きかけた手が止まる。左の外から、背の右手をつかむ手が入る。左へ振ると、待つ狐白の面が頭から写る
						Tomaru = { x = 590.9, y = 3.2, z = 509.3, lookX = 585, lookY = 2.95, lookZ = 509.2 },
						-- 岩爺の正面。肩の後ろに狐の面
						Tsukamaru = { x = 586.5, y = 3.7, z = 507.7, lookX = 585.35, lookY = 3.65, lookZ = 511.4 },
						-- 船の上の 3 人
						Fune = { x = 568.6, y = 8.7, z = 536.6, lookX = 580, lookY = 8.8, lookZ = 538.6 },
					},
					yakusha = {
						KariGanziKo = { x = 585, z = 511, facing = 0 },
						KariSakuyaNe = { x = 585, z = 497.1, facing = 180 },
						KariKohakuNe = { x = 585.8, z = 513.05, facing = 0 },
						-- 船の上の 3 人は、台本が船の立ち位置に出す
						KariKongaKo = { x = 585, z = 516, facing = 180 },
						KariOtoKo = { x = 582, z = 516, facing = 180 },
						KariUkaKo = { x = 588, z = 516, facing = 180 },
						-- 追手（大軍の陣頭）。走ってきて、咲耶の道の両脇で止まる
						KariNeJin1 = { x = 588.8, z = 480, facing = 180 },
						KariNeJin2 = { x = 580.8, z = 478, facing = 180 },
						KariNeJin3 = { x = 591.5, z = 475, facing = 180 },
					},
				},
			},
		},
	},
	-- 甲賀3「望まぬ進軍」（#694。図と理由は docs/map/koga-3.md）。伊賀2 の城の南半分を、南から北へ攻め上がる
	Koga3 = {
		stageId = "Koga3",
		kyoten = {
			{ id = "KogaJin", honjin = true, gun = "Mikatagun", name = "甲賀の本陣" },
			{ id = "NishiBayashi", honjin = false, gun = "Tekigun", name = "西の林" },
			{ id = "MaeJin", honjin = false, gun = "Tekigun", name = "前の陣" },
			{ id = "HigashiNo", honjin = false, gun = "Tekigun", name = "東の野" },
			{ id = "NishiBan", honjin = false, gun = "Tekigun", name = "西の番所", kaseiNashi = true },
			{ id = "Toride1", honjin = false, gun = "Tekigun", name = "一の砦" },
			{ id = "HigashiBan", honjin = false, gun = "Tekigun", name = "東の番所", kaseiNashi = true },
			{ id = "Toride3", honjin = false, gun = "Tekigun", name = "三の砦" },
			{ id = "NakaToride", honjin = false, gun = "Tekigun", name = "中の砦" },
			{ id = "Toride4", honjin = false, gun = "Tekigun", name = "四の砦" },
			{ id = "Toride8", honjin = false, gun = "Tekigun", name = "八の砦" },
			{ id = "Toride5", honjin = false, gun = "Tekigun", name = "五の砦" },
			{ id = "Toride6", honjin = false, gun = "Tekigun", name = "六の砦" },
			{ id = "Toride7", honjin = true, gun = "Tekigun", name = "七の砦" },
		},
		tsunagari = {
			{ kyotenA = "KogaJin", kyotenB = "NishiBayashi" },
			{ kyotenA = "KogaJin", kyotenB = "MaeJin" },
			{ kyotenA = "KogaJin", kyotenB = "HigashiNo" },
			-- 外の陣どうしの横の道（#704）。隊が、開いた門へ本陣まで戻らずに回る
			{ kyotenA = "NishiBayashi", kyotenB = "MaeJin" },
			{ kyotenA = "MaeJin", kyotenB = "HigashiNo" },
			{ kyotenA = "NishiBayashi", kyotenB = "NishiBan" },
			{ kyotenA = "MaeJin", kyotenB = "Toride1" },
			{ kyotenA = "HigashiNo", kyotenB = "HigashiBan" },
			{ kyotenA = "NishiBan", kyotenB = "Toride1" },
			{ kyotenA = "Toride1", kyotenB = "HigashiBan" },
			{ kyotenA = "NishiBan", kyotenB = "Toride3" },
			{ kyotenA = "Toride1", kyotenB = "NakaToride" },
			{ kyotenA = "HigashiBan", kyotenB = "Toride4" },
			{ kyotenA = "Toride3", kyotenB = "NakaToride" },
			{ kyotenA = "NakaToride", kyotenB = "Toride4" },
			{ kyotenA = "NakaToride", kyotenB = "Toride8" },
			{ kyotenA = "Toride4", kyotenB = "Toride5" },
			{ kyotenA = "Toride8", kyotenB = "Toride7" },
			{ kyotenA = "Toride5", kyotenB = "Toride6" },
			{ kyotenA = "Toride6", kyotenB = "Toride7" },
		},
		butai = {
			{ id = "MikataHonjin", gun = "Mikatagun", jonin = nil, hoshin = "Boei", kyoten = "KogaJin" },
			-- 岩爺の兵。首領は部隊の将に書けないので、本陣の守備の 2 隊目として置き、岩爺が進む段で一緒に向かわせる（段の効果 TaiIdo。所属の
			-- 拠点兵は、先に書いた MikataHonjin のまま。#707）
			{ id = "MikataGanziHei", gun = "Mikatagun", jonin = nil, hoshin = "Boei", kyoten = "KogaJin" },
			-- 味方の 4 隊。待たずに攻める（matanai。#704）: 三つの門のどれか 1 つが開けば、4 隊ともそこから城へ入る。自分の戦線の
			-- 拠点を落とし終えたら、残りの拠点へ加勢する（5 段の後の 3 隊は、並びの砦を順に取り切る。段の効果 TaiIdo の torikiru。#709）。
			-- 倒れた将は、落とした拠点のうち一番奥から戻る
			{
				id = "MikataOto",
				gun = "Mikatagun",
				jonin = "KariOtoKo",
				hoshin = "Koryaku",
				kyoten = "KogaJin",
				sensen = { "HigashiNo", "HigashiBan", "Toride4", "Toride5", "Toride6", "Toride7" },
				matanai = true,
				saikiSaki = { "Toride5", "Toride4", "HigashiBan", "HigashiNo" },
			},
			{
				id = "MikataUka",
				gun = "Mikatagun",
				jonin = "KariUkaKo",
				hoshin = "Koryaku",
				kyoten = "KogaJin",
				sensen = { "NishiBayashi", "NishiBan", "Toride3", "Toride8", "Toride7" },
				matanai = true,
				saikiSaki = { "Toride8", "Toride3", "NishiBan", "NishiBayashi" },
			},
			-- 宇迦と同じ西の戦線。姉妹で並んで攻める（#707）
			{
				id = "MikataIzuna",
				gun = "Mikatagun",
				jonin = "KariIzunaKo",
				hoshin = "Koryaku",
				kyoten = "KogaJin",
				sensen = { "NishiBayashi", "NishiBan", "Toride3", "Toride8", "Toride7" },
				matanai = true,
				saikiSaki = { "Toride8", "Toride3", "NishiBan", "NishiBayashi" },
			},
			{
				id = "MikataKonga",
				gun = "Mikatagun",
				jonin = "KariKongaKo",
				hoshin = "Koryaku",
				kyoten = "KogaJin",
				sensen = { "MaeJin", "Toride1", "NakaToride" },
				matanai = true,
				saikiSaki = { "NakaToride", "Toride1", "MaeJin" },
			},
			-- 城の外の陣 3 つ。守りは薄い。倒れた将は、番所を飛ばして 3 つの砦へ戻る（番所に戻すと、1 人で落とす段 2 が重くなる）
			{
				id = "TekiNishiBayashi",
				gun = "Tekigun",
				jonin = "KariIgaNishi",
				hoshin = "Boei",
				kyoten = "NishiBayashi",
				saikiSaki = { "NishiBayashi", "Toride3", "Toride7" },
			},
			{
				id = "TekiMaeJin",
				gun = "Tekigun",
				jonin = "KariIgaMae",
				hoshin = "Boei",
				kyoten = "MaeJin",
				saikiSaki = { "MaeJin", "NakaToride", "Toride7" },
			},
			{
				id = "TekiHigashiNo",
				gun = "Tekigun",
				jonin = "KariIgaHigashi",
				hoshin = "Boei",
				kyoten = "HigashiNo",
				saikiSaki = { "HigashiNo", "Toride4", "Toride7" },
			},
			-- 番所 2 つは将なしの少ない守備だけ。地下道から入った 1 人でも落とせる（2 人以上の加勢の上忍も置かない。拠点の kaseiNashi）
			{ id = "TekiNishiBan", gun = "Tekigun", jonin = nil, hoshin = "Boei", kyoten = "NishiBan" },
			{ id = "TekiHigashiBan", gun = "Tekigun", jonin = nil, hoshin = "Boei", kyoten = "HigashiBan" },
			{
				id = "TekiToride1",
				gun = "Tekigun",
				jonin = "KariIgaOte",
				hoshin = "Boei",
				kyoten = "Toride1",
				saikiSaki = { "Toride1", "NakaToride", "Toride7" },
			},
			-- 三・中・四の砦。将の隊が、その砦の補充を受ける（同じ拠点で始めの Boei の部隊。Haichi.shozokuButaiOf）。結の 2 番目を五の砦にするのは、
			-- 八の砦へ戻すと、門が開いた時に金鬼と 2 人で岩爺のいる中の砦へ取り返しに来るから（五の砦からは、四の砦が味方軍の間はたどれない）
			{
				id = "TekiShion",
				gun = "Tekigun",
				jonin = "KariShionIga",
				hoshin = "Boei",
				kyoten = "Toride3",
				saikiSaki = { "Toride3", "Toride8", "Toride7" },
			},
			{
				id = "TekiYui",
				gun = "Tekigun",
				jonin = "KariYuiIga",
				hoshin = "Boei",
				kyoten = "NakaToride",
				saikiSaki = { "NakaToride", "Toride5", "Toride7" },
			},
			{
				id = "TekiAnne",
				gun = "Tekigun",
				jonin = "KariAnneIga",
				hoshin = "Boei",
				kyoten = "Toride4",
				saikiSaki = { "Toride4", "Toride5", "Toride7" },
			},
			-- 八の砦の守備（将なし）。金鬼が攻めに出た後も、砦が空にならない
			{ id = "TekiToride8", gun = "Tekigun", jonin = nil, hoshin = "Boei", kyoten = "Toride8" },
			-- 金鬼。開始時から八の砦にいて、4 段の効果 Ugokidasu で、道のりが一番近い味方軍の拠点（開いた門の先の中の砦）へ攻める。中の砦は
			-- 開始時に敵軍の拠点なので、優先の攻略目標 yusen には書けない
			{
				id = "TekiKanaOni",
				gun = "Tekigun",
				jonin = "KariKanaOniIga",
				hoshin = "Koryaku",
				kyoten = "Toride8",
				mochiba = true,
				mochibaKyoten = true,
				saikiSaki = { "Toride8", "Toride7" },
			},
			{
				id = "TekiToride5",
				gun = "Tekigun",
				jonin = "KariSekishusaiIga",
				hoshin = "Boei",
				kyoten = "Toride5",
				saikiSaki = { "Toride5", "Toride7" },
			},
			{
				id = "TekiToride6",
				gun = "Tekigun",
				jonin = "KariIgaRoku",
				hoshin = "Boei",
				kyoten = "Toride6",
				saikiSaki = { "Toride6", "Toride7" },
			},
			{ id = "TekiHonjin", gun = "Tekigun", jonin = nil, hoshin = "Boei", kyoten = "Toride7" },
			-- 火をつける所 3 つの隊（3 段の効果 Shutsugen で出す）。篝火のそばにとどまる（mochiba）。生き残りは 6a 段で八・五の砦へ引く
			-- （Ugokidasu。拠点の外からはまっすぐ引くので、門の壁に体が掛からないよう、出撃メンバーが離れて個体が消えた後にする）。deruZure は
			-- 担当の砦の中心からのずれで、篝火のそばの (-156, 86)・(37, 196)・(292, 112) に出る。二重櫓の隊の担当が五の砦なのは、八の砦へまっすぐ
			-- 引くと、岩爺のいる中の砦を通るから
			{
				id = "TekiHi1",
				gun = "Tekigun",
				jonin = "KariIgaHi1",
				hoshin = "Boei",
				kyoten = "Toride8",
				machi = true,
				mochiba = true,
				deruZure = { x = -56, z = 186 },
				saikiSaki = { "Toride8", "Toride7" },
			},
			{
				id = "TekiHi2",
				gun = "Tekigun",
				jonin = "KariIgaHi2",
				hoshin = "Boei",
				kyoten = "Toride5",
				machi = true,
				mochiba = true,
				deruZure = { x = -193, z = 296 },
				saikiSaki = { "Toride8", "Toride7" },
			},
			{
				id = "TekiHi3",
				gun = "Tekigun",
				jonin = "KariIgaHi3",
				hoshin = "Boei",
				kyoten = "Toride5",
				machi = true,
				mochiba = true,
				deruZure = { x = 62, z = 212 },
				saikiSaki = { "Toride5", "Toride7" },
			},
			-- ハヤテ隊。取り返した拠点 6 つに 1 つずつ出て、そこを守って動かない（防衛は担当の拠点の範囲の中の相手だけを迎え撃つ。#644）
			{
				id = "TekiHayate1",
				gun = "Tekigun",
				jonin = "KariHayateTai1",
				hoshin = "Boei",
				kyoten = "NishiBayashi",
				machi = true,
				saikiSaki = { "NishiBayashi" },
			},
			{
				id = "TekiHayate2",
				gun = "Tekigun",
				jonin = "KariHayateTai2",
				hoshin = "Boei",
				kyoten = "HigashiNo",
				machi = true,
				saikiSaki = { "HigashiNo" },
			},
			{
				id = "TekiHayate3",
				gun = "Tekigun",
				jonin = "KariHayateTai3",
				hoshin = "Boei",
				kyoten = "MaeJin",
				machi = true,
				saikiSaki = { "MaeJin" },
			},
			{
				id = "TekiHayate4",
				gun = "Tekigun",
				jonin = "KariHayateTai4",
				hoshin = "Boei",
				kyoten = "NishiBan",
				machi = true,
				saikiSaki = { "NishiBan" },
			},
			{
				id = "TekiHayate5",
				gun = "Tekigun",
				jonin = "KariHayateTai5",
				hoshin = "Boei",
				kyoten = "HigashiBan",
				machi = true,
				saikiSaki = { "HigashiBan" },
			},
			{
				id = "TekiHayate6",
				gun = "Tekigun",
				jonin = "KariHayateTai6",
				hoshin = "Boei",
				kyoten = "Toride1",
				machi = true,
				saikiSaki = { "Toride1" },
			},
		},
		shikenMejirushi = {
			kukakuSizeX = 800,
			kukakuSizeZ = 2000,
			-- 灰箱の区画の中心。甲賀2 の区画の北（甲賀1 は z -14500、甲賀2 は z -17700）
			kariKukaku = { x = 0, z = -21800 },
			-- 始まりのシーン（#701）。甲賀の本陣の南。目印の役者は、岩爺を 3 人が囲む時（4〜9 カット目）の位置で、5 人とも北向き。
			-- 台本の Appear の x は東、z は北へのずれ、muki は北から左回り（東向きは -90）になる。
			-- 13 カット目まで城を画に入れないので、北・北東・北西を向くショットを置かない（カメラの向きは東〜南〜西の間）
			eventScene = {
				Koga3Start = {
					camera = {
						-- 西の篝火のそばの 3 人。手前のコンガだけが、南の切り通しを見ている。白い服は火の明かりで飛ぶので、篝火から約 24 離して立たせる
						Machi = { x = -10, y = 3.3, z = 826.5, lookX = -22, lookY = 3, lookZ = 829.4 },
						MachiYoru = { x = -12, y = 3.3, z = 826.9, lookX = -22, lookY = 3.1, lookZ = 829.4 },
						-- 切り通しから歩いてくる 2 人
						Michi = { x = -7, y = 3, z = 854, lookX = 0, lookY = 3, lookZ = 882 },
						-- 着いた 2 人へ、右から 3 人が駆け寄る
						Kakeyoru = { x = 1, y = 3.8, z = 823.6, lookX = -2.1, lookY = 2.8, lookZ = 836 },
						-- 咲耶の手を取って、のぞき込む於兎
						Te = { x = 1.2, y = 2.6, z = 830.3, lookX = -2, lookY = 2.8, lookZ = 836.3 },
						-- 咲耶を見下ろす岩爺
						Miorosu = { x = 0.5, y = 2.6, z = 830.4, lookX = 0.9, lookY = 3.2, lookZ = 836.2 },
						-- 顔を見合わせる 3 人
						Sannin = { x = 5, y = 3.1, z = 832.2, lookX = -4, lookY = 2.8, lookZ = 833.6 },
						-- 遠くを見る岩爺の顔
						Tooku = { x = -2.6, y = 3.8, z = 827.2, lookX = 0.6, lookY = 3.4, lookZ = 836 },
						-- 前へ出るコンガ。左の端に岩爺の横顔
						Tomeru = { x = 8, y = 3.4, z = 833.5, lookX = -2, lookY = 3, lookZ = 834.7 },
						-- 腕を払う岩爺と、止まる 3 人
						Saegiru = { x = 7.5, y = 3.3, z = 828.5, lookX = -1.2, lookY = 3.1, lookZ = 834 },
						-- 先を行く岩爺が脇を抜け、残った 3 人
						KosogoeYoru = { x = -1.6, y = 3.1, z = 824.6, lookX = -4, lookY = 3, lookZ = 832 },
						Kosogoe = { x = -1.2, y = 3.1, z = 821.5, lookX = -3.2, lookY = 3, lookZ = 832 },
						-- 左に咲耶、右にコンガ
						Kimeru = { x = 5.5, y = 3, z = 834.6, lookX = -2, lookY = 2.9, lookZ = 835 },
						-- 先を行く岩爺の顔。3 人は奥の後ろ
						Me = { x = 0.8, y = 3.4, z = 804, lookX = 1.6, lookY = 3.3, lookZ = 814 },
						-- 伊賀の城
						Shiro = { x = 0, y = 34, z = 800, lookX = 0, lookY = 26, lookZ = 400 },
						ShiroYoru = { x = 0, y = 28, z = 794, lookX = 0, lookY = 26, lookZ = 400 },
					},
					yakusha = {
						KariGanziKo = { x = 2, z = 836, facing = 0 },
						KariSakuyaKo = { x = -0.5, z = 836.6, facing = 0 },
						KariKongaKo = { x = -3, z = 831.6, facing = 0 },
						KariOtoKo = { x = -3.2, z = 836, facing = 0 },
						KariUkaKo = { x = -5.6, z = 833.9, facing = 0 },
					},
				},
				-- 勝った後のシーン（#699）。場面の中心は砦の南東寄りの (-110, -345)。南（伊賀が戻る道）を画の左、北（風魔の塀）を右に置く。
				-- 遠くの大軍（Taigun.luau の scene）は、塀の上の列がカメラの z -368 より南、門の列が z -314 より北、西の列が x -110 より東で出る
				-- （西の列は、カット 3 の Kita から）
				Koga3Kachi = {
					camera = {
						-- 膝をつく令（右）と、岩爺・3 人・兵（左）。奥に燃える天守
						Hiza = { x = -101.2, y = 2.6, z = -342.2, lookX = -111, lookY = 2.5, lookZ = -343.35 },
						-- 地面の近くから見上げる、戻ってきたハヤテと、門までを埋める灯
						Minami = { x = -109, y = 1.1, z = -326.5, lookX = -110, lookY = 3.3, lookZ = -317 },
						-- アトザと風魔の旗。陣幕の真ん中の伊賀の紋は、アトザの体に隠れる
						Kita = { x = -108.25, y = 1.6, z = -351.5, lookX = -110, lookY = 3.4, lookZ = -362 },
						-- 灯の輪: 左に伊賀、右に風魔、真ん中に 3 人と令
						Wa = { x = -94, y = 3.2, z = -346, lookX = -110, lookY = 3, lookZ = -349.6 },
						-- 令の巻物へ伸びる狐白の手
						Te = { x = -103.9, y = 2.4, z = -344.9, lookX = -110, lookY = 2.1, lookZ = -345.35 },
						-- 手と巻物の間へ落ちる棍棒
						Konbo = { x = -103.4, y = 2.4, z = -344.4, lookX = -111, lookY = 2.2, lookZ = -345 },
						-- 跳びのいた狐白
						Nigeru = { x = -103.8, y = 2.2, z = -343, lookX = -110, lookY = 2.1, lookZ = -341.8 },
						-- 令の腕の中の巻物
						Makimono = { x = -105.2, y = 2.5, z = -344.4, lookX = -110, lookY = 2.5, lookZ = -346.9 },
						-- 伸ばした手と、またぐ岩爺
						Matagu = { x = -99.6, y = 1.5, z = -334.4, lookX = -99.4, lookY = 1.8, lookZ = -345 },
						-- またぐ足と、力の抜けた手
						Ashi = { x = -99, y = 1, z = -337.6, lookX = -98.8, lookY = 1.2, lookZ = -345 },
						-- 手前に兵、奥へ逃げる岩爺の背、こちらへ走る 3 人
						Modoru = { x = -108, y = 1.8, z = -345, lookX = -98, lookY = 1.9, lookZ = -344.6 },
						-- 兵を囲む 3 人
						Yoru = { x = -105.4, y = 1.7, z = -345.2, lookX = -96, lookY = 1.9, lookZ = -345.2 },
					},
					yakusha = {
						KariReiIga = { x = -110, z = -347.2, facing = 180 },
						KariGanziKo = { x = -111.5, z = -342.2, facing = 0 },
						KariOtoKo = { x = -115.5, z = -338.5, facing = 0 },
						KariUkaKo = { x = -119, z = -336, facing = 0 },
						KariKongaKo = { x = -118.4, z = -339.4, facing = 0 },
						KariKohakuNe = { x = -110, z = -342.4, facing = 0 },
						Hayate = { x = -110, z = -301, facing = 0 },
						Atoza = { x = -110, z = -362, facing = 180 },
						KogaHei1 = { x = -98, z = -346.6, facing = 180 },
						KogaHei2 = { x = -100, z = -341, facing = 180 },
						IgaHata1 = { x = -115, z = -313, facing = 0 },
						IgaHata2 = { x = -104.6, z = -312, facing = 0 },
						FumaHata1 = { x = -113.6, z = -366, facing = 180 },
						FumaHata2 = { x = -105.6, z = -365, facing = 180 },
					},
				},
			},
			shutsugekiChiten = {
				{ x = -18, z = 770, facing = 0 },
				{ x = -6, z = 770, facing = 0 },
				{ x = 6, z = 770, facing = 0 },
				{ x = 18, z = 770, facing = 0 },
			},
			kyoten = {
				KogaJin = { x = 0, z = 800, sizeX = 100, sizeZ = 100 },
				NishiBayashi = { x = -240, z = 620, sizeX = 90, sizeZ = 90 },
				MaeJin = { x = 0, z = 640, sizeX = 90, sizeZ = 90 },
				HigashiNo = { x = 240, z = 620, sizeX = 90, sizeZ = 90 },
				NishiBan = { x = -230, z = 372, sizeX = 80, sizeZ = 80 },
				Toride1 = { x = 0, z = 350, sizeX = 90, sizeZ = 90 },
				HigashiBan = { x = 230, z = 372, sizeX = 80, sizeZ = 80 },
				Toride3 = { x = -230, z = 100, sizeX = 90, sizeZ = 90 },
				NakaToride = { x = 0, z = 100, sizeX = 100, sizeZ = 100 },
				Toride4 = { x = 230, z = 100, sizeX = 90, sizeZ = 90 },
				Toride8 = { x = -100, z = -100, sizeX = 90, sizeZ = 90 },
				Toride5 = { x = 230, z = -100, sizeX = 90, sizeZ = 90 },
				Toride6 = { x = 100, z = -290, sizeX = 90, sizeZ = 90 },
				Toride7 = { x = -120, z = -370, sizeX = 100, sizeZ = 100 },
			},
			tsunagari = {
				{ kyotenA = "KogaJin", kyotenB = "NishiBayashi", keiyuten = {} },
				{ kyotenA = "KogaJin", kyotenB = "MaeJin", keiyuten = {} },
				{ kyotenA = "KogaJin", kyotenB = "HigashiNo", keiyuten = {} },
				{ kyotenA = "NishiBayashi", kyotenB = "MaeJin", keiyuten = {} },
				{ kyotenA = "MaeJin", kyotenB = "HigashiNo", keiyuten = {} },
				{ kyotenA = "NishiBayashi", kyotenB = "NishiBan", keiyuten = { { x = -230, z = 468 } } },
				{ kyotenA = "MaeJin", kyotenB = "Toride1", keiyuten = {} },
				{ kyotenA = "HigashiNo", kyotenB = "HigashiBan", keiyuten = { { x = 230, z = 468 } } },
				{ kyotenA = "NishiBan", kyotenB = "Toride1", keiyuten = {} },
				{ kyotenA = "Toride1", kyotenB = "HigashiBan", keiyuten = {} },
				{ kyotenA = "NishiBan", kyotenB = "Toride3", keiyuten = {} },
				{ kyotenA = "Toride1", kyotenB = "NakaToride", keiyuten = {} },
				{ kyotenA = "HigashiBan", kyotenB = "Toride4", keiyuten = {} },
				{ kyotenA = "Toride3", kyotenB = "NakaToride", keiyuten = {} },
				{ kyotenA = "NakaToride", kyotenB = "Toride4", keiyuten = {} },
				-- 門の口 (-120, 0) をまっすぐ抜ける。中の砦の西の口（三の砦への道）を出てから北へ折れる
				{
					kyotenA = "NakaToride",
					kyotenB = "Toride8",
					keiyuten = { { x = -120, z = 28 }, { x = -120, z = -28 } },
				},
				{ kyotenA = "Toride4", kyotenB = "Toride5", keiyuten = {} },
				{
					kyotenA = "Toride8",
					kyotenB = "Toride7",
					keiyuten = { { x = -110, z = -172 }, { x = -110, z = -228 } },
				},
				{
					kyotenA = "Toride5",
					kyotenB = "Toride6",
					keiyuten = { { x = 230, z = -172 }, { x = 100, z = -172 } },
				},
				{ kyotenA = "Toride6", kyotenB = "Toride7", keiyuten = {} },
			},
			-- 道の外へ広がる平地（#710）。どれも 1 本の道か 1 つの拠点にだけ接し、近道にしない
			hiroba = {
				-- 甲賀の本陣の南の切り通し（始まりのシーンの舞台）
				{ id = "Toori", x = 0, z = 893, sizeX = 40, sizeZ = 94 },
				-- 一の門の前
				{ id = "MonMae", x = 0, z = 495, sizeX = 90, sizeZ = 100 },
				-- 前の陣と東の野の間の北
				{ id = "HigashiHara", x = 130, z = 554, sizeX = 110, sizeZ = 132 },
				-- 地下道の口のあるくぼ地と、そこへ入る細い道
				{ id = "Kubochi", x = -130, z = 516, sizeX = 90, sizeZ = 60 },
				{ id = "KubochiMichi", x = -152, z = 580, sizeX = 26, sizeZ = 80 },
				-- 地下道の出口（城の中）
				-- 出口の穴と、その東の平地。穴の北の平地は入れない（1 つの四角にすると、坂へ落ちた将が穴の北の壁へ歩き続ける）
				{ id = "DeguchiAna", x = -126, z = 412, sizeX = 52, sizeZ = 26 },
				{ id = "DeguchiMae", x = -91, z = 398, sizeX = 30, sizeZ = 58 },
				-- 火をつける所の建物のまわり（HiTsuke.luau の燃える四角）
				{ id = "HiNishi", x = -169, z = 74, sizeX = 42, sizeZ = 52 },
				{ id = "HiNaka", x = 34, z = 181, sizeX = 36, sizeZ = 66 },
				{ id = "HiHigashi", x = 296, z = 86, sizeX = 52, sizeZ = 92 },
			},
			-- 地下道（#710）。野のくぼ地から潜り、塀の下を通って、西の番所と一の砦の間へ出る。真上に拠点と道が来ない所を通す（敵は地上の
			-- 範囲の外の相手を狙わない）。門は 1 段が済むと開く。両端の拠点は門の表と裏を決めるだけで、道は無い
			chika = {
				{
					id = "Chikado",
					ten = {
						{ x = -135, y = 4, z = 512 },
						{ x = -71, y = -27, z = 512 },
						{ x = -58, y = -27, z = 500 },
						{ x = -58, y = -27, z = 470 },
						{ x = -100, y = -27, z = 452 },
						{ x = -150, y = -27, z = 440 },
						{ x = -176, y = -27, z = 420 },
						{ x = -170, y = -27, z = 412 },
						{ x = -106, y = 4, z = 412 },
					},
					haba = 18,
					takasa = 16,
					hako = { x0 = -204, x1 = -32, z0 = 384, z1 = 540, soko = -44 },
					mon = {
						id = "ChikaMon",
						x = -58,
						z = 485,
						haba = 22,
						kyotenA = "MaeJin",
						kyotenB = "NishiBan",
						aki = false,
						kabeHani = { hajime = -69, owari = -47 },
						playerDake = true,
						mitame = "Iwa",
						yuka = -27,
						takasa = 18,
					},
				},
			},
			rakusekiChiten = {},
			daikakeiChiiki = {},
			-- 再出撃の拠点（段の欄 saishutsugeki）に使う地点。T1〜T3 は本陣、T4〜T6 は中の砦の中（南の口の側。北を向く）
			taihiChiten = {
				{ id = "T1", kyoten = "KogaJin", x = 0, z = 770, facing = 0 },
				{ id = "T2", kyoten = "KogaJin", x = -30, z = 780, facing = 0 },
				{ id = "T3", kyoten = "KogaJin", x = 30, z = 780, facing = 0 },
				{ id = "T4", kyoten = "NakaToride", x = 0, z = 135, facing = 0 },
				{ id = "T5", kyoten = "NakaToride", x = -30, z = 135, facing = 0 },
				{ id = "T6", kyoten = "NakaToride", x = 30, z = 135, facing = 0 },
			},
			mon = {
				-- 三つの門（内側の拠点を落とした所から 1 つずつ開く。#691）
				{
					id = "NishiMon",
					x = -230,
					z = 440,
					haba = 40,
					kyotenA = "NishiBayashi",
					kyotenB = "NishiBan",
					aki = false,
					akuKyoten = "NishiBan",
					tojiTomeru = { "Mikatagun", "Tekigun" },
				},
				{
					id = "IchiMon",
					x = 0,
					z = 440,
					haba = 40,
					kyotenA = "MaeJin",
					kyotenB = "Toride1",
					aki = false,
					akuKyoten = "Toride1",
					tojiTomeru = { "Mikatagun", "Tekigun" },
				},
				{
					id = "HigashiMon",
					x = 230,
					z = 440,
					haba = 40,
					kyotenA = "HigashiNo",
					kyotenB = "HigashiBan",
					aki = false,
					akuKyoten = "HigashiBan",
					tojiTomeru = { "Mikatagun", "Tekigun" },
				},
				-- 八の砦への門・二の門（4 段が済むと開く）
				{
					id = "HachiMon",
					x = -120,
					z = 0,
					haba = 40,
					kyotenA = "NakaToride",
					kyotenB = "Toride8",
					aki = false,
					tojiTomeru = { "Mikatagun", "Tekigun" },
				},
				{
					id = "NiMon",
					x = 230,
					z = 0,
					haba = 40,
					kyotenA = "Toride4",
					kyotenB = "Toride5",
					aki = false,
					tojiTomeru = { "Mikatagun", "Tekigun" },
				},
				-- 抜け道の門・三の門（5 段が済むと 2 つとも開く）。閉じている間は、八・五の砦で戻った将の増援がこの門の手前に出る
				{
					id = "NukeMon",
					x = -110,
					z = -200,
					haba = 40,
					kyotenA = "Toride8",
					kyotenB = "Toride7",
					aki = false,
					tojiTomeru = { "Mikatagun", "Tekigun" },
					zoenMae = true,
				},
				{
					id = "SanMon",
					x = 100,
					z = -200,
					haba = 40,
					kyotenA = "Toride5",
					kyotenB = "Toride6",
					aki = false,
					tojiTomeru = { "Mikatagun", "Tekigun" },
					zoenMae = true,
				},
			},
		},
	},
	-- 試験用ステージ。南に味方軍の本陣、北に敵軍の本陣を置き、中央・東・西に通常拠点を置く。
	-- 東は中央とだけつながるので、中央を制圧すると敵軍の東が孤立する。
	-- 拠点の名前は開始時の軍か位置を短く書く（#181。名前が無いと拠点 ID が再出撃の知らせ「MikataHonjinから ・ 予備兵 60」などに
	-- 出ていた）。本陣は伊賀1の「伊賀の本陣」「風魔の本陣」と取り違えないよう軍で書き、首領の表記（味方首領・敵首領）と同じく
	-- 「の」を入れない（拠点 ID を添える確認用の名札「味方本陣 MikataHonjin」も読める下限の文字で行に入る長さ）
	Test = {
		stageId = "Test",
		kyoten = {
			{ id = "MikataHonjin", honjin = true, gun = "Mikatagun", name = "味方本陣" },
			{ id = "Nishi", honjin = false, gun = "Mikatagun", name = "西" },
			{ id = "Chuo", honjin = false, gun = "Tekigun", name = "中央" },
			{ id = "Higashi", honjin = false, gun = "Tekigun", name = "東" },
			{ id = "TekiHonjin", honjin = true, gun = "Tekigun", name = "敵本陣" },
		},
		tsunagari = {
			{ kyotenA = "MikataHonjin", kyotenB = "Nishi" },
			{ kyotenA = "MikataHonjin", kyotenB = "Chuo" },
			{ kyotenA = "Nishi", kyotenB = "Chuo" },
			{ kyotenA = "Chuo", kyotenB = "Higashi" },
			{ kyotenA = "Chuo", kyotenB = "TekiHonjin" },
			{ kyotenA = "Nishi", kyotenB = "TekiHonjin" },
		},
		butai = {
			{ id = "Mikata1", gun = "Mikatagun", jonin = "ShikenJonin3", hoshin = "Koryaku", kyoten = "Nishi" },
			{ id = "Mikata2", gun = "Mikatagun", jonin = nil, hoshin = "Boei", kyoten = "MikataHonjin" },
			{ id = "Teki1", gun = "Tekigun", jonin = "ShikenJonin1", hoshin = "Koryaku", kyoten = "Chuo" },
			-- 東の守備は鉄砲隊（#402。飛び道具の能力の確認用）。率いる試験の上忍2 が鉄砲頭の役で、倒すと隊が乱れて撃たない
			{
				id = "Teki2",
				gun = "Tekigun",
				jonin = "ShikenJonin2",
				hoshin = "Boei",
				kyoten = "Higashi",
				tobidogu = { shurui = "Teppo" },
			},
			{ id = "Teki3", gun = "Tekigun", jonin = nil, hoshin = "Boei", kyoten = "TekiHonjin" },
		},
		-- 秘計の判断を確かめる持ち込み。伊賀1・敗北確認（Iga1Haiboku）と同じ割り当てで、敵軍の中で同じ秘計を2人が持たない
		-- （#135 の PM判断 10/20 11:45）。試験の上忍1 は味方軍の上忍が近づいたら挑発、区間が味方軍の兵站線に入っている
		-- 落石地点に近づいたら落石、試験の上忍2 は東（敵軍の兵站線の末端）で兵糧庫、プレイヤーが東に近づいたら爆破罠、
		-- 試験の首領は体力が減ったら鬼神化、鬼神化したプレイヤーが近づいたら大喝、本陣に味方軍の部隊かプレイヤーが迫ったら伏兵を使う
		mochikomi = {
			ShikenJonin1 = { "Chohatsu", "Rakuseki" },
			ShikenJonin2 = { "Hyoroko", "Bakuhawana" },
			ShikenShuryo = { "Kishinka", "Daikatsu", "Fukuhei" },
		},
		shikenMejirushi = {
			kukakuSizeX = 800,
			kukakuSizeZ = 800,
			-- 出撃地点は中央の拠点（Teki1 が始まる拠点）の南 112 スタッドに、北を向けて並べる（#117）。
			-- 中央の拠点の中心まで 112〜114 スタッドで実体化圏（Jittaikaken 節の AppearRadius 120）の内なので、出撃した直後に
			-- Teki1 の下忍の個体と試験の上忍1 が出て、正面に中央の拠点と敵の群れが見える。部隊の広がり（GeninKotai 節の
			-- Spread 10）を引いても PopDistance（100）より遠いので視界の中でも個体を出せ、敵軍の体が狙う距離
			-- （EnemyAI 節の AggroRange 80）より遠いので、出てすぐには襲われない。Teki1 は西の拠点へ向かう
			shutsugekiChiten = {
				{ x = -18, z = 112, facing = 0 },
				{ x = -6, z = 112, facing = 0 },
				{ x = 6, z = 112, facing = 0 },
				{ x = 18, z = 112, facing = 0 },
			},
			kyoten = {
				MikataHonjin = { x = 0, z = 280, sizeX = 110, sizeZ = 110 },
				Nishi = { x = -220, z = 60, sizeX = 80, sizeZ = 80 },
				Chuo = { x = 0, z = 0, sizeX = 80, sizeZ = 80 },
				Higashi = { x = 220, z = -60, sizeX = 80, sizeZ = 80 },
				TekiHonjin = { x = 0, z = -280, sizeX = 110, sizeZ = 110 },
			},
			tsunagari = {
				{ kyotenA = "MikataHonjin", kyotenB = "Nishi", keiyuten = { { x = -150, z = 220 } } },
				{ kyotenA = "MikataHonjin", kyotenB = "Chuo", keiyuten = {} },
				{ kyotenA = "Nishi", kyotenB = "Chuo", keiyuten = {} },
				{ kyotenA = "Chuo", kyotenB = "Higashi", keiyuten = {} },
				{ kyotenA = "Chuo", kyotenB = "TekiHonjin", keiyuten = {} },
				{
					kyotenA = "Nishi",
					kyotenB = "TekiHonjin",
					keiyuten = { { x = -260, z = -100 }, { x = -180, z = -240 } },
				},
			},
			-- 中央と東の間を塞ぐと敵軍の東が、本陣と西の間を塞ぐと味方軍の西が孤立する
			rakusekiChiten = {
				{ id = "R1", kyotenA = "Chuo", kyotenB = "Higashi", x = 110, z = -30 },
				{ id = "R2", kyotenA = "MikataHonjin", kyotenB = "Nishi", x = -150, z = 220 },
			},
			-- 中央から敵軍の本陣へ上る道と、味方軍の本陣の北の口の前
			daikakeiChiiki = {
				{ id = "D1", x = 0, z = -140, sizeX = 60, sizeZ = 80 },
				{ id = "D2", x = 0, z = 180, sizeX = 100, sizeZ = 40 },
			},
			-- 味方軍の本陣の退避地点（#117）。本陣の範囲（南の縁は z 335）の南の外に、北を向けて置く。
			-- 本陣の中心から T1 は 95、T2・T3 は 125 で、本陣の中まで攻め込んだ敵の体（危険の距離 80）からも外れる
			taihiChiten = {
				{ id = "T1", kyoten = "MikataHonjin", x = 0, z = 375, facing = 0 },
				{ id = "T2", kyoten = "MikataHonjin", x = -110, z = 340, facing = 0 },
				{ id = "T3", kyoten = "MikataHonjin", x = 110, z = 340, facing = 0 },
			},
			-- 試験用のシーン（EventScenes.luau の Shiken）。出撃地点（z = 112）の北で、ハヤテと1人目のプレイヤーが
			-- 北を向いて並び、北から試験の上忍1が歩いてくる
			eventScene = {
				Shiken = {
					camera = {
						Zenkei = { x = 24, y = 16, z = 110, lookX = 0, lookY = 3, lookZ = 80 },
						Hayate = { x = -5, y = 6, z = 86, lookX = -5, lookY = 5, lookZ = 94 },
						Teki = { x = 0, y = 6, z = 83, lookX = 0, lookY = 5, lookZ = 74 },
						Player = { x = 5, y = 6, z = 86, lookX = 5, lookY = 5, lookZ = 94 },
					},
					yakusha = {
						Hayate = { x = -5, z = 94, facing = 0 },
						Player1 = { x = 5, z = 94, facing = 0 },
						ShikenJonin1 = { x = 0, z = 62, facing = 180 },
					},
				},
			},
			-- 東の鉄砲隊（Teki2。東の拠点の中心 220, -60）の射線を遮る竹束（#402）。中央から東へ向かう道の上、東の拠点の中心の
			-- 45 スタッド手前に、道と直角に幅 16・奥行き 3 で置く（鉄砲の射程 80 の内。竹束の西の陰に入ると当たらない）
			saegiri = {
				{ id = "Taketaba1", x = 176.6, z = -48.2, sizeX = 16, sizeZ = 3, facing = 255 },
			},
		},
	},
}

-- 伊賀2「伊賀の城 炎上」の新しい配置の灰箱（#159・#154 の PM判断 2026-11-20。Stages.luau の Iga2Shin）。本人の手描きの地図の
-- つながりをそのまま写す（南が外、北が脱出）:
--   ハヤテの陣（外）— 一の門 — 一の砦 — 二の砦 — 味方拠点 ┬ 三の砦
--                                                        └ 四の砦 — 二の門 — 五の砦 ┬ 八の砦 — 抜け道の門 ┐
--                                                                                   └ 三の門 — 六の砦 — 七の砦 — 最後の門 — 九の砦
--   九の砦 — 十の砦 — 五の門 — 十一の砦（罠）— 六の門 — 脱出地点（外）
-- - 門のある壁（mon）が区画を東西に端から端まで仕切るので、門の口のほかは通れない。一の門だけ開始時に開いている
-- - 味方軍の本陣は外のハヤテの陣（首領ハヤテ）。味方拠点は一の砦・二の砦を挟むので開始時は孤立している（koritsuKa）。
--   敵軍の本陣は七の砦（首領は置かない）。一〜三の砦は、道では味方拠点を挟んで切れているが、兵站だけのつながり
--   （heitanTsunagari。一の砦—八の砦と三の砦—八の砦。どちらも二の門の壁の開かない門 (-120, 0) を通る）で敵軍の兵站線に
--   入る（#159 の PM判断 2026-11-21。敵軍に開始時の孤立なし）。この 2 本は歩けず、両軍の経路・増援にも入らない
-- - 咲耶と狐白の仮の役は二の砦から味方拠点を攻める（敵軍の部隊は敵軍の拠点から始める決まりなので、隣から寄せる）。
--   この最初の出会いの 2 人は、撃破されたら再起しない（saikiNashi。再起先の六の砦から、閉じた三の門をデータの上で抜けて
--   来ていた。2026-11-20 の Studio。七の砦の 2 度目の出会いは別の ID の待つ部隊で、今までどおり）
-- - machi の部隊は段の効果で出す。追手 3 隊（一の砦）、岩爺と上忍 2 人（五の砦）、岩爺・咲耶・狐白（七の砦）
-- - 五の砦の 3 人（TekiGanzi・TekiGoei1・TekiGoei2）も、撃破されたら再起しない（saikiNashi。一度倒して三の門を開ける戦いで、
--   再起して七の砦の近くへ戻ると岩爺が二重に出る。#159 の PM判断 2026-11-20 13:45）。追手と七の砦の 3 人は今までどおり再起する
-- - 七の砦の 3 人は、六の砦の側へ追う境界を持つ（oiKyokai。七の砦から六の砦へ向かう軸の上で、Config.luau の Kata 節の
--   OiKyokai の Deru を超えたプレイヤーを狙わずに持ち場へ戻る。追手の 3 隊は今までどおり追う。#159 の PM判断 2026-11-20 15:45）
-- - 脱出地点は味方軍の通常拠点として置く（到達の段の的。六の門の先で、敵は来ない）
-- - 終盤の延長（本人の指示 2026-11-27「逃走地点で置いてある拠点のさらに先に3個ぐらい敵拠点を作り、そこでアトザ救援イベント」）。
--   前の脱出地点の場所に九の砦、その東に十の砦、北に十一の砦を置き、脱出地点はさらに北へ移した。五の門は開始時は閉じていて、
--   九の砦と十の砦を両方落とすと開く（#199 の本人の依頼 2026-11-27。紫苑と餡音を助ける段）。十一の砦へ入ると
--   五の門がもう 1 度閉じて岩爺が 3 人（TekiWana1〜3。幻術。saikiNashi）出る。1 人倒すと、
--   外で待つアトザ（Dankai.luau の tsuiju）が六の門を開ける。九・十・十一の砦の位置と兵数は仮の値
-- - 助ける 4 人は別々の拠点に立つ（Dankai.luau の tsuiju。令は味方拠点、結は五の砦、紫苑は九の砦、餡音は十の砦。#199）。
--   三の砦と四の砦に人はいない（ふつうの敵軍の砦）
-- - 八の砦は地図にあるが、この回の段には使わない（PM判断「E8 has no required trigger」）。襲来の段が済んだ後は、無限の追手が
--   ここから出る（#212。本人の依頼 2026-11-29）
-- - 八の砦 → 七の砦の抜け道（#334。本人の依頼 2026-12-05「落石地点一個ぐらい設けたい。終盤に8の砦の増援を遠回りさせる
--   ようなところに」「普通にひけいの落石使う感じで」）。つながりが木の形だと、岩を落としても追手が止まるだけで岩も残らない
--   ので、西に近道を 1 本足して輪にした。抜け道の門は三の門と同じ壁の西の口で、五の砦の 3 人を倒すと三の門と一緒に開く。
--   開いた後、八の砦から出る無限の追手は抜け道で七の砦へ近道する（約 270。五の砦・六の砦を回る道は約 880）。抜け道の
--   落石地点（R1）に秘計の落石を落とすと、追手は長い道へ回る。値は仮
-- - 位置・兵数・追手の数は仮の値。区画がプレースにできたら（#154）目印へ移し、shikenMejirushi を外す
definitions.Iga2Shin = {
	stageId = "Iga2Shin",
	kyoten = {
		{ id = "HayateJin", honjin = true, gun = "Mikatagun", name = "ハヤテの陣" },
		{ id = "MikataKyoten", honjin = false, gun = "Mikatagun", name = "味方拠点" },
		{ id = "DasshutsuChi", honjin = false, gun = "Mikatagun", name = "脱出地点" },
		{ id = "Toride1", honjin = false, gun = "Tekigun", name = "一の砦" },
		{ id = "Toride2", honjin = false, gun = "Tekigun", name = "二の砦" },
		{ id = "Toride3", honjin = false, gun = "Tekigun", name = "三の砦" },
		{ id = "Toride4", honjin = false, gun = "Tekigun", name = "四の砦" },
		{ id = "Toride5", honjin = false, gun = "Tekigun", name = "五の砦" },
		{ id = "Toride6", honjin = false, gun = "Tekigun", name = "六の砦" },
		{ id = "Toride7", honjin = true, gun = "Tekigun", name = "七の砦" },
		{ id = "Toride8", honjin = false, gun = "Tekigun", name = "八の砦" },
		{ id = "Toride9", honjin = false, gun = "Tekigun", name = "九の砦" },
		{ id = "Toride10", honjin = false, gun = "Tekigun", name = "十の砦" },
		{ id = "Toride11", honjin = false, gun = "Tekigun", name = "十一の砦" },
	},
	tsunagari = {
		{ kyotenA = "HayateJin", kyotenB = "Toride1" },
		{ kyotenA = "Toride1", kyotenB = "Toride2" },
		{ kyotenA = "Toride2", kyotenB = "MikataKyoten" },
		{ kyotenA = "MikataKyoten", kyotenB = "Toride3" },
		{ kyotenA = "MikataKyoten", kyotenB = "Toride4" },
		{ kyotenA = "Toride4", kyotenB = "Toride5" },
		{ kyotenA = "Toride5", kyotenB = "Toride8" },
		{ kyotenA = "Toride5", kyotenB = "Toride6" },
		{ kyotenA = "Toride6", kyotenB = "Toride7" },
		{ kyotenA = "Toride7", kyotenB = "Toride9" },
		{ kyotenA = "Toride9", kyotenB = "Toride10" },
		{ kyotenA = "Toride10", kyotenB = "Toride11" },
		{ kyotenA = "Toride11", kyotenB = "DasshutsuChi" },
		-- 八の砦 → 七の砦の抜け道（#334。本人の依頼 2026-12-05）。抜け道の門（NukeMon）が開くまでは、両軍とも通れない
		{ kyotenA = "Toride8", kyotenB = "Toride7" },
	},
	heitanTsunagari = {
		-- 本人の地図の ①—⑧。二の砦・味方拠点と三の砦の間（x -120）を南北に通り、二の門の壁を開かない門で越える
		{ kyotenA = "Toride1", kyotenB = "Toride8", keiyuten = { { x = -120, z = 300 }, { x = -120, z = 0 } } },
		-- 三の砦も敵軍の兵站線へ（PM判断の「E3 も切れているならつなぐ」。同じ開かない門を通る。開発の仮の置き方）
		{ kyotenA = "Toride3", kyotenB = "Toride8", keiyuten = { { x = -120, z = 60 }, { x = -120, z = 0 } } },
	},
	butai = {
		{ id = "Mikata1", gun = "Mikatagun", jonin = nil, hoshin = "Boei", kyoten = "HayateJin" },
		{ id = "Mikata2", gun = "Mikatagun", jonin = nil, hoshin = "Boei", kyoten = "MikataKyoten" },
		{
			id = "TekiSakuya",
			gun = "Tekigun",
			jonin = "KariSakuya",
			hoshin = "Koryaku",
			kyoten = "Toride2",
			yusen = "MikataKyoten",
			-- 最初の 2 人は、味方拠点（令と結の持ち場）を攻め続ける。一の砦を攻めているプレイヤーの方へは行かない
			-- （本人の依頼 2026-11-24。七の砦の 2 度目の出会いには付けない）
			yusenTodomaru = true,
			saikiNashi = true,
		},
		{
			id = "TekiKohaku",
			gun = "Tekigun",
			jonin = "KariKohaku",
			hoshin = "Koryaku",
			kyoten = "Toride2",
			yusen = "MikataKyoten",
			yusenTodomaru = true,
			saikiNashi = true,
		},
		{ id = "Teki1", gun = "Tekigun", jonin = nil, hoshin = "Boei", kyoten = "Toride1" },
		{ id = "Teki2", gun = "Tekigun", jonin = nil, hoshin = "Boei", kyoten = "Toride2" },
		{ id = "Teki3", gun = "Tekigun", jonin = nil, hoshin = "Boei", kyoten = "Toride3" },
		{ id = "Teki4", gun = "Tekigun", jonin = nil, hoshin = "Boei", kyoten = "Toride4" },
		{ id = "Teki5", gun = "Tekigun", jonin = nil, hoshin = "Boei", kyoten = "Toride5" },
		{ id = "Teki6", gun = "Tekigun", jonin = nil, hoshin = "Boei", kyoten = "Toride6" },
		{ id = "Teki7", gun = "Tekigun", jonin = nil, hoshin = "Boei", kyoten = "Toride7" },
		{ id = "Teki8", gun = "Tekigun", jonin = nil, hoshin = "Boei", kyoten = "Toride8" },
		{ id = "Teki9", gun = "Tekigun", jonin = nil, hoshin = "Boei", kyoten = "Toride9" },
		{ id = "Teki10", gun = "Tekigun", jonin = nil, hoshin = "Boei", kyoten = "Toride10" },
		{ id = "Teki11", gun = "Tekigun", jonin = nil, hoshin = "Boei", kyoten = "Toride11" },
		-- 追手（襲来の段が済んだら一の砦から湧く。味方拠点を攻めに来る）。将は追手の強さの組（tsuyosa。#232 の本人の依頼
		-- 2026-12-01「敵追手のキャラは1.5倍強くして」。倍率は Config.luau の Stats 節の TsuyosaKumi。兵数は変えない）
		{
			id = "TekiOite1",
			gun = "Tekigun",
			jonin = "KariOite1",
			hoshin = "Koryaku",
			kyoten = "Toride1",
			yusen = "MikataKyoten",
			machi = true,
			tsuyosa = "Oite",
		},
		{
			id = "TekiOite2",
			gun = "Tekigun",
			jonin = "KariOite2",
			hoshin = "Koryaku",
			kyoten = "Toride1",
			yusen = "MikataKyoten",
			machi = true,
			tsuyosa = "Oite",
		},
		{
			id = "TekiOite3",
			gun = "Tekigun",
			jonin = "KariOite3",
			hoshin = "Koryaku",
			kyoten = "Toride1",
			yusen = "MikataKyoten",
			machi = true,
			tsuyosa = "Oite",
		},
		-- 五の砦の出会い（五の砦へ入ったら出る。倒したら再起しない）
		{
			id = "TekiGanzi",
			gun = "Tekigun",
			jonin = "KariGanzi",
			hoshin = "Boei",
			kyoten = "Toride5",
			machi = true,
			saikiNashi = true,
		},
		{
			id = "TekiGoei1",
			gun = "Tekigun",
			jonin = "KariGoei1",
			hoshin = "Boei",
			kyoten = "Toride5",
			machi = true,
			saikiNashi = true,
		},
		{
			id = "TekiGoei2",
			gun = "Tekigun",
			jonin = "KariGoei2",
			hoshin = "Boei",
			kyoten = "Toride5",
			machi = true,
			saikiNashi = true,
		},
		-- 七の砦の出会い（七の砦へ入ったら出る。前の段で倒した人物も別の出会いとして出る）
		{
			id = "TekiGanziAto",
			gun = "Tekigun",
			jonin = "KariGanziAto",
			hoshin = "Boei",
			kyoten = "Toride7",
			machi = true,
			oiKyokai = { moto = "Toride7", saki = "Toride6" },
		},
		{
			id = "TekiSakuyaAto",
			gun = "Tekigun",
			jonin = "KariSakuyaAto",
			hoshin = "Boei",
			kyoten = "Toride7",
			machi = true,
			oiKyokai = { moto = "Toride7", saki = "Toride6" },
		},
		{
			id = "TekiKohakuAto",
			gun = "Tekigun",
			jonin = "KariKohakuAto",
			hoshin = "Boei",
			kyoten = "Toride7",
			machi = true,
			oiKyokai = { moto = "Toride7", saki = "Toride6" },
		},
		-- 十一の砦の罠（十一の砦へ入ったら出る。岩爺が 3 人。幻術。倒したら再起しない）
		{
			id = "TekiWana1",
			gun = "Tekigun",
			jonin = "KariGanziGen1",
			hoshin = "Boei",
			kyoten = "Toride11",
			machi = true,
			saikiNashi = true,
		},
		{
			id = "TekiWana2",
			gun = "Tekigun",
			jonin = "KariGanziGen2",
			hoshin = "Boei",
			kyoten = "Toride11",
			machi = true,
			saikiNashi = true,
		},
		{
			id = "TekiWana3",
			gun = "Tekigun",
			jonin = "KariGanziGen3",
			hoshin = "Boei",
			kyoten = "Toride11",
			machi = true,
			saikiNashi = true,
		},
		-- 無限の追手の名の無い上忍の枠（#212。本人の依頼 2026-11-29。八の砦から 60 秒に 1 回、出撃メンバーを追って出る。
		-- 出す順と条件は Dankai.luau の oiteMugen、判断は OiteMugen.luau）。倒されたら再起せず、残った兵は敗走して
		-- （出す時に OiteMugenService が軍団に印を付ける。Gundan.luau の gekihaHaiso）、次の出撃で同じ枠を出し直す。
		-- 五の砦の岩爺を倒した後に出る咲耶と狐白は、上の最初の出会いの部隊（TekiSakuya・TekiKohaku）を八の砦から
		-- 出し直す（新しい部隊は足さない）。この 2 隊の将も追手の強さの組（#232）。出し直した咲耶と狐白の組は、最初の出会いに
		-- 掛けないよう、部隊でなく出し直す側（Dankai.luau の oiteMugen の tsuyosa）に書く
		{
			id = "TekiMugen1",
			gun = "Tekigun",
			jonin = "KariMugen1",
			hoshin = "Koryaku",
			kyoten = "Toride8",
			machi = true,
			yobiheiNashi = true,
			tsuyosa = "Oite",
		},
		{
			id = "TekiMugen2",
			gun = "Tekigun",
			jonin = "KariMugen2",
			hoshin = "Koryaku",
			kyoten = "Toride8",
			machi = true,
			yobiheiNashi = true,
			tsuyosa = "Oite",
		},
	},
	koritsuKa = { "MikataKyoten", "DasshutsuChi" },
	shikenMejirushi = {
		kukakuSizeX = 800,
		-- 南北は終盤の延長（九〜十一の砦と北へ移した脱出地点。2026-11-27）で 1300 から 2000 へ広げた（原点対称のまま）
		kukakuSizeZ = 2000,
		-- ロビー（原点）・伊賀1（x 3000）・試験用ステージ（x -3000）から離した、北の空いた場所
		kariKukaku = { x = 0, z = -4500 },
		-- 出撃地点はハヤテの陣の中に、北（一の門）を向けて並べる
		shutsugekiChiten = {
			{ x = -18, z = 560, facing = 0 },
			{ x = -6, z = 560, facing = 0 },
			{ x = 6, z = 560, facing = 0 },
			{ x = 18, z = 560, facing = 0 },
		},
		kyoten = {
			HayateJin = { x = 0, z = 540, sizeX = 100, sizeZ = 100 },
			Toride1 = { x = 0, z = 350, sizeX = 90, sizeZ = 90 },
			Toride2 = { x = 0, z = 230, sizeX = 90, sizeZ = 90 },
			MikataKyoten = { x = 0, z = 100, sizeX = 100, sizeZ = 100 },
			Toride3 = { x = -230, z = 100, sizeX = 90, sizeZ = 90 },
			Toride4 = { x = 230, z = 100, sizeX = 90, sizeZ = 90 },
			Toride5 = { x = 230, z = -100, sizeX = 90, sizeZ = 90 },
			Toride8 = { x = -100, z = -100, sizeX = 90, sizeZ = 90 },
			Toride6 = { x = 100, z = -290, sizeX = 90, sizeZ = 90 },
			Toride7 = { x = -120, z = -370, sizeX = 100, sizeZ = 100 },
			Toride9 = { x = -120, z = -560, sizeX = 90, sizeZ = 90 },
			Toride10 = { x = 80, z = -560, sizeX = 90, sizeZ = 90 },
			Toride11 = { x = 80, z = -750, sizeX = 100, sizeZ = 100 },
			DasshutsuChi = { x = 80, z = -930, sizeX = 80, sizeZ = 80 },
		},
		tsunagari = {
			{ kyotenA = "HayateJin", kyotenB = "Toride1", keiyuten = {} },
			{ kyotenA = "Toride1", kyotenB = "Toride2", keiyuten = {} },
			{ kyotenA = "Toride2", kyotenB = "MikataKyoten", keiyuten = {} },
			{ kyotenA = "MikataKyoten", kyotenB = "Toride3", keiyuten = {} },
			{ kyotenA = "MikataKyoten", kyotenB = "Toride4", keiyuten = {} },
			{ kyotenA = "Toride4", kyotenB = "Toride5", keiyuten = {} },
			{ kyotenA = "Toride5", kyotenB = "Toride8", keiyuten = {} },
			-- 五の砦の南の口から出て、三の門の壁（z -200）の手前を西へ進み、門の口 (100, -200) をまっすぐ南へくぐる。
			-- 門の口へ斜めに入ると、道の障壁の通路が門の壁の端を横切り、西へ出る八の砦への道とも砦の外で重なる（#154）
			{
				kyotenA = "Toride5",
				kyotenB = "Toride6",
				keiyuten = { { x = 230, z = -172 }, { x = 100, z = -172 } },
			},
			{ kyotenA = "Toride6", kyotenB = "Toride7", keiyuten = {} },
			{ kyotenA = "Toride7", kyotenB = "Toride9", keiyuten = {} },
			{ kyotenA = "Toride9", kyotenB = "Toride10", keiyuten = {} },
			{ kyotenA = "Toride10", kyotenB = "Toride11", keiyuten = {} },
			{ kyotenA = "Toride11", kyotenB = "DasshutsuChi", keiyuten = {} },
			-- 抜け道（#334）。八の砦の北の口から出て、三の門の壁（z -200）の西の口 (-110, -200) をまっすぐ北へくぐり、
			-- 七の砦の南の口へ入る。門の口へ斜めに入らないよう、壁の前後 28 に経由点を置く（上の五の砦—六の砦と同じ）
			{
				kyotenA = "Toride8",
				kyotenB = "Toride7",
				keiyuten = { { x = -110, z = -172 }, { x = -110, z = -228 } },
			},
		},
		-- 抜け道の落石地点（#334。門より七の砦の側の、道の中心線の上）。秘計の落石で塞ぐと、八の砦から出る無限の追手は
		-- 五の砦・三の門・六の砦を回る。輪の上なので、岩は試合の終わりまで残る（Rakuseki.luau の kimeru）
		rakusekiChiten = {
			{ id = "R1", kyotenA = "Toride8", kyotenB = "Toride7", x = -114, z = -285 },
		},
		daikakeiChiiki = {},
		mon = {
			{ id = "Mon1", x = 0, z = 440, haba = 40, kyotenA = "HayateJin", kyotenB = "Toride1", aki = true },
			{ id = "Mon2", x = 230, z = 0, haba = 40, kyotenA = "Toride4", kyotenB = "Toride5", aki = false },
			{ id = "Mon3", x = 100, z = -200, haba = 40, kyotenA = "Toride5", kyotenB = "Toride6", aki = false },
			{ id = "Mon4", x = -120, z = -470, haba = 40, kyotenA = "Toride7", kyotenB = "Toride9", aki = false },
			-- 五の門は開始時は閉じていて、九の砦と十の砦を落とすと開き（#199）、十一の砦へ入るともう 1 度閉じる（罠）。
			-- 六の門は将を 1 人倒すとアトザが外から開ける
			{ id = "Mon5", x = 80, z = -655, haba = 40, kyotenA = "Toride10", kyotenB = "Toride11", aki = false },
			{ id = "Mon6", x = 80, z = -845, haba = 40, kyotenA = "Toride11", kyotenB = "DasshutsuChi", aki = false },
			-- 抜け道の門（#334）。三の門と同じ壁（z -200）の西の口で、三の門と同じ段の効果で一緒に開く（Dankai.luau の
			-- GobanGekiha）。前に開くと、五の砦の 3 人を倒さずに七の砦へ行けるので、閉じている間は両軍のつながりを止める
			-- （tojiTomeru。部隊と上忍がデータの上で閉じた門を抜けず、兵站線も延びない。開くまでは、つながりを足す前と同じ
			-- 道のり）。同じ壁の門を見る所（門の手前で待つ位置）が今までどおり三の門を選ぶよう、並びの最後に置く
			{
				id = "NukeMon",
				x = -110,
				z = -200,
				haba = 40,
				kyotenA = "Toride8",
				kyotenB = "Toride7",
				aki = false,
				tojiTomeru = { "Mikatagun", "Tekigun" },
			},
		},
	},
}

-- 伊賀3「甲賀の城 総攻め」の骨組み（#159 の PM判断 2026-12-03 14:20。本人の確定 2026-12-03。Stages.luau の Iga3）。地図の写しと
-- 図から替えた所は docs/map/iga-3.md。南が連合軍の本陣、北が甲賀の城の本丸で、本陣から 3 つの戦線で攻め上がる:
--   西の手: 連合軍の本陣 — 西の竹林 — 搦手門 — 西曲輪   — 西の馬出し ┐
--   大手:   連合軍の本陣 — 前線の陣 — 大手門 — 大手曲輪 — 中の櫓台   — 二の丸門 — 二の丸 ┬ 二の丸西
--   東の手: 連合軍の本陣 — 東の沢   — 水門   — 東曲輪   — 東の蔵屋敷 ┘                    ├ 二の丸東
--                                                                                        └ 本丸門 — 本丸
--   （西曲輪—大手曲輪・東曲輪—大手曲輪の横の道もある）
-- - 縮尺は図の 1 = 1 スタッド。区画は 800 × 1000 で、位置は区画の中心（図の 400,500）から（x = 図の x − 400、z = 図の y − 500）
-- - 門のある壁は東西に立てる（この時は東西に抜ける門が無かった）ので、三の丸の南の線（z 65）に搦手門・大手門・水門を並べる（1 枚の壁に
--   口が 3 つ。図では搦手門と水門は西と東の壁）。二の丸の線（z -155）に二の丸門、本丸の線（z -305）に本丸門。郭の南北の壁と
--   堀は灰箱に出ない（線は区画を東西に端から端まで仕切る）
-- - 門は 5 つとも開始時は閉じていて、段の効果で開く（Dankai.luau）。閉じている間は味方軍のつながりを止める（tojiTomeru。
--   味方軍の部隊がデータの上で閉じた門を抜けて、城の中の拠点を先に落とさないように）。敵軍は止めない（門の外の陣と
--   竹林・沢は敵軍の兵站線に入ったまま）
-- - 西の竹林と東の沢は、図の道の途中の場所を敵軍の通常拠点にした（図の拠点は 9。ここでは 11）。敵の将は配置の拠点
--   （か、その中心からのずれの場所）にしか置けず、開始時に敵軍の拠点から始める決まりなので、門の外に敵軍の拠点が要る。味方の
--   西の手と東の手の最初の攻略目標にもなる（優先の攻略目標 yusen は、たどれなくなると外れて戻らないので、門の外に置く）
-- - 味方の 7 人は本陣から攻略で出て、戦線ごとの最初の目標（西の竹林・前線の陣・東の沢）へ向かう。落とした後は、戦線の
--   攻める先の並び（sensen。下の IGA3_SENSEN_*）の次の拠点へ進み、たどれない間は自分の戦線の一番先の拠点で待つ。
--   首領ハヤテは本陣にとどまり、直属の兵は本陣の守備
-- - 3 段の攻城兵器（#244。投石機・衝車・火矢台。表は Heiki.luau）は、門の前の将 3 人の部隊（heiki）が壊しに来る。3 隊は
--   拠点の中心でなく、兵器から門の口の方へ約 25 寄った所に出す（deruZure。PM判断 2026-12-03 20:15。拠点の中心に出すと、そこで
--   待つ味方の部隊とその場で交戦になって動けず、兵器に届かなかった。交戦した部隊は動かないので、出た所が兵器を壊せる距離
--   Config.luau の Heiki 節の KogekiKyori の内になるようにする。Iga3.spec で確かめる）。味方の 7 部隊は、自分の戦線の兵器
--   （手前の拠点が sensen にある兵器）が守られている間、手前の拠点でなく兵器の場所で待つ（Hoshin.luau の「兵器を守る」）
-- - 敵軍の総大将の岩爺は敵軍の首領で、本丸（敵軍の本陣）にとどまる（#265。Stages.luau の shuryo。部隊は率いない。前に
--   率いていた部隊 TekiGanziJo は、将のいない本丸の守備として兵を残す）。咲耶は東曲輪で防衛の部隊を率いる。
--   於兎・宇迦（奇襲）と門の前の将 3 人・二の丸番は、開始時から戦場にいる（#367 の本人の依頼 2026-12-06。前は待つ部隊で、
--   段の効果で出た）。於兎・宇迦は竹林・沢の中心、門の前の将 3 人と二の丸番は持ち場（上の deruZure の場所）で待つ（mochiba）。
--   持ち場で待つ間は、持ち場から Config.luau の Hoshin 節の MochibaGeigeki の内に来た相手だけ迎え撃って戻る（攻めに出ない。
--   兵器へも向かわない）。段の効果（Ugokidasu。門の前の将 3 人は 2 段、二の丸番は 6 段が済んだ時）で動き出した後の方針は
--   攻略: 配置の拠点が味方軍に落ちていれば、攻めて取り返しにかかる。まだ敵軍の拠点なら、
--   そこから連合の本陣へ攻め上がる（道の途中で味方の戦線の部隊と当たる）。兵器が出て守られている間は兵器へ向かう。
--   持ち場は、待つ拠点の範囲の外（水門番は沢の中心から約 96、搦手番は竹林の中心から約 96、大手番は前線の陣の中心から
--   170。Iga3.spec）。於兎・宇迦の方針は防衛（#320）: 拠点
--   （竹林・沢）にとどまって守り、範囲の中に入った相手だけ迎え撃つ（Hoshin.luau の防衛。拠点が落ちていても、そこへ戻って
--   戦う）。門の前の将 3 人は撃破されたら再起しない（1 度の出会い）。於兎・宇迦は 1 回だけ再出撃する（saikiKaisu。#366）
-- - 位置・兵数は仮の値。区画がプレースにできたら（#240）目印へ移し、shikenMejirushi を外す
-- - 3 つの戦線の攻める先の並び（部隊の sensen。#243 の PM判断 2026-12-03 17:10 の do 1）。味方の 7 部隊は、自分の戦線の拠点を
--   手前から順に攻め、最後は 3 戦線とも本丸。門が閉じている間と、次の拠点へたどれない間は、並びの中の一番先の味方軍の拠点で
--   待つ（連合の本陣へ戻らない）
-- - 奥曲輪（#340 の本人の依頼 2026-12-05「敵拠点、もう1段(3拠点)増やしてほしい」）: 三の丸の曲輪 3 つと二の丸門の間に、
--   敵軍の拠点を 3 つ足した（西の馬出し・中の櫓台・東の蔵屋敷。80 × 80）。3 つの戦線の通り道に 1 つずつで、二の丸門の前の
--   中の櫓台で 3 本が 1 本になる。中の櫓台の両脇 110 に馬出しと蔵屋敷を並べる（西曲輪・東曲輪の真北には置かない。真北に
--   重ねると、外の門の線 z 65 と二の丸門の線 z -155 の間 220 に、90 の曲輪と 80 の拠点と二の丸番の場所が入らない）。
--   大手曲輪だけ南へ 15 寄せて（z -10 → 5）、中の櫓台との間を空けた。西曲輪・東曲輪は動かしていない
-- - 西の手と東の手は、自分の曲輪 → 大手曲輪 → 自分の奥曲輪の拠点 → 中の櫓台 → 二の丸を攻め、その後に二の丸西・二の丸東へ
--   分かれる。自分の曲輪の次に大手曲輪の攻めへ加わるのは前のまま（#264 の PM判断 2026-12-04 09:20 の案 B）で、その後ろに
--   奥曲輪の拠点を入れた（#340）。3 つの曲輪が全部落ちる（4 段が済む）まで、どの戦線も奥曲輪を攻めないので、味方の部隊だけで
--   5 段の奥曲輪が番の前に済むことは無い（大手曲輪を並びから外すと、西・東の手が大手曲輪を待たずに馬出し・蔵屋敷・中の櫓台を
--   落とせて、4 段が済んだ時に 5 段も済んでしまう）。大手曲輪から自分の奥曲輪の拠点へは、自分の曲輪へ戻って北へ回る
--   （中の櫓台が敵軍のものの間は、奥曲輪の通りを抜けられない）
-- - 中の櫓台を落とした部隊は、二の丸門が開くまで中の櫓台で待ち、6 段の番になると門の前のイズナへ向かう（段の目標の
--   将。#274）。7 段は 3 戦線が二の丸で 1 本になる。辺は、奥曲輪の 6 本（中の櫓台—二の丸は、前の大手曲輪—二の丸の
--   置き換え）のほかは足していない。門は足していない
local IGA3_SENSEN_NISHI =
	{ "NishiTake", "NishiKuruwa", "OteKuruwa", "OkuNishi", "OkuNaka", "Ninomaru", "NinoNishi", "Honmaru" }
local IGA3_SENSEN_OTE = { "ZensenJin", "OteKuruwa", "OkuNaka", "Ninomaru", "Honmaru" }
local IGA3_SENSEN_HIGASHI =
	{ "HigashiSawa", "HigashiKuruwa", "OteKuruwa", "OkuHigashi", "OkuNaka", "Ninomaru", "NinoHigashi", "Honmaru" }
-- 大手曲輪は大手門が開くまで攻めない（#268 の PM判断 2026-12-04 13:20）。西・東の手は自分の曲輪を落とした後、搦手門・水門の
-- 側から横の道で大手曲輪へ回れるが、大手門が開くまでは自分の曲輪で待つ（4 段の三の丸を残す）。大手のアトザは前線の陣
-- （衝車が守られている間は衝車のそば）で待つ
local IGA3_SENSEN_MON = { OteKuruwa = "OteMon" }

definitions.Iga3 = {
	stageId = "Iga3",
	kyoten = {
		-- 図の「連合軍の本陣」。名札と再出撃の知らせの行に入る長さにする（LabelSentaku.spec・GundanNotice.spec）
		{ id = "RengoJin", honjin = true, gun = "Mikatagun", name = "連合の本陣" },
		{ id = "ZensenJin", honjin = false, gun = "Tekigun", name = "前線の陣" },
		{ id = "NishiTake", honjin = false, gun = "Tekigun", name = "西の竹林" },
		{ id = "HigashiSawa", honjin = false, gun = "Tekigun", name = "東の沢" },
		{ id = "NishiKuruwa", honjin = false, gun = "Tekigun", name = "西曲輪" },
		{ id = "OteKuruwa", honjin = false, gun = "Tekigun", name = "大手曲輪" },
		{ id = "HigashiKuruwa", honjin = false, gun = "Tekigun", name = "東曲輪" },
		-- 奥曲輪の 3 拠点（#340。名前は仮）
		{ id = "OkuNishi", honjin = false, gun = "Tekigun", name = "西の馬出し" },
		-- 中の櫓台は、両脇の西の馬出し・東の蔵屋敷を落とすまで閉じている（本人 2026-12-16。先に落とすと両脇が孤立して弱り、
		-- 味方だけで撃退できてしまう）
		{
			id = "OkuNaka",
			honjin = false,
			gun = "Tekigun",
			name = "中の櫓台",
			tojiru = { "OkuNishi", "OkuHigashi" },
		},
		{ id = "OkuHigashi", honjin = false, gun = "Tekigun", name = "東の蔵屋敷" },
		{ id = "Ninomaru", honjin = false, gun = "Tekigun", name = "二の丸" },
		-- 二の丸西・二の丸東は援軍の門（#247）。敵軍のものの間、7 段（二の丸）の番から二の丸の守備へ兵が足される
		{
			id = "NinoNishi",
			honjin = false,
			gun = "Tekigun",
			name = "二の丸西",
			engunMon = { dan = "Ninomaru", saki = "Ninomaru" },
		},
		{
			id = "NinoHigashi",
			honjin = false,
			gun = "Tekigun",
			name = "二の丸東",
			engunMon = { dan = "Ninomaru", saki = "Ninomaru" },
		},
		{ id = "Honmaru", honjin = true, gun = "Tekigun", name = "本丸" },
	},
	tsunagari = {
		{ kyotenA = "RengoJin", kyotenB = "ZensenJin" },
		{ kyotenA = "RengoJin", kyotenB = "NishiTake" },
		{ kyotenA = "RengoJin", kyotenB = "HigashiSawa" },
		{ kyotenA = "NishiTake", kyotenB = "NishiKuruwa" },
		{ kyotenA = "ZensenJin", kyotenB = "OteKuruwa" },
		{ kyotenA = "HigashiSawa", kyotenB = "HigashiKuruwa" },
		{ kyotenA = "NishiKuruwa", kyotenB = "OteKuruwa" },
		{ kyotenA = "HigashiKuruwa", kyotenB = "OteKuruwa" },
		-- 曲輪から奥曲輪へ（#340）。奥曲輪の中は、馬出し・蔵屋敷から中の櫓台へ。二の丸へは中の櫓台から二の丸門をくぐる
		{ kyotenA = "NishiKuruwa", kyotenB = "OkuNishi" },
		{ kyotenA = "OteKuruwa", kyotenB = "OkuNaka" },
		{ kyotenA = "HigashiKuruwa", kyotenB = "OkuHigashi" },
		{ kyotenA = "OkuNishi", kyotenB = "OkuNaka" },
		{ kyotenA = "OkuHigashi", kyotenB = "OkuNaka" },
		{ kyotenA = "OkuNaka", kyotenB = "Ninomaru" },
		{ kyotenA = "Ninomaru", kyotenB = "NinoNishi" },
		{ kyotenA = "Ninomaru", kyotenB = "NinoHigashi" },
		{ kyotenA = "Ninomaru", kyotenB = "Honmaru" },
	},
	butai = {
		-- 連合軍。ハヤテ直属は本陣の守備（首領ハヤテは本陣から出す。Stages.luau の shuryo）
		{ id = "MikataHonjin", gun = "Mikatagun", jonin = nil, hoshin = "Boei", kyoten = "RengoJin" },
		-- 西の手（搦手口）= カルマ・令・結
		{
			id = "MikataKarma",
			gun = "Mikatagun",
			jonin = "Karma",
			hoshin = "Koryaku",
			kyoten = "RengoJin",
			yusen = "NishiTake",
			sensen = IGA3_SENSEN_NISHI,
			sensenMon = IGA3_SENSEN_MON,
		},
		{
			id = "MikataRei",
			gun = "Mikatagun",
			jonin = "KariRei",
			hoshin = "Koryaku",
			kyoten = "RengoJin",
			yusen = "NishiTake",
			sensen = IGA3_SENSEN_NISHI,
			sensenMon = IGA3_SENSEN_MON,
		},
		{
			id = "MikataYui",
			gun = "Mikatagun",
			jonin = "KariYui",
			hoshin = "Koryaku",
			kyoten = "RengoJin",
			yusen = "NishiTake",
			sensen = IGA3_SENSEN_NISHI,
			sensenMon = IGA3_SENSEN_MON,
		},
		-- 大手（正面）= アトザの本隊
		{
			id = "MikataAtoza",
			gun = "Mikatagun",
			jonin = "Atoza",
			hoshin = "Koryaku",
			kyoten = "RengoJin",
			yusen = "ZensenJin",
			sensen = IGA3_SENSEN_OTE,
			sensenMon = IGA3_SENSEN_MON,
		},
		-- 東の手（沢口）= アウン・餡音・紫苑
		{
			id = "MikataAun",
			gun = "Mikatagun",
			jonin = "Aun",
			hoshin = "Koryaku",
			kyoten = "RengoJin",
			yusen = "HigashiSawa",
			sensen = IGA3_SENSEN_HIGASHI,
			sensenMon = IGA3_SENSEN_MON,
		},
		{
			id = "MikataAnne",
			gun = "Mikatagun",
			jonin = "KariAnne",
			hoshin = "Koryaku",
			kyoten = "RengoJin",
			yusen = "HigashiSawa",
			sensen = IGA3_SENSEN_HIGASHI,
			sensenMon = IGA3_SENSEN_MON,
		},
		{
			id = "MikataShion",
			gun = "Mikatagun",
			jonin = "KariShion",
			hoshin = "Koryaku",
			kyoten = "RengoJin",
			yusen = "HigashiSawa",
			sensen = IGA3_SENSEN_HIGASHI,
			sensenMon = IGA3_SENSEN_MON,
		},
		-- 甲賀軍の拠点の守備
		{ id = "TekiZensen", gun = "Tekigun", jonin = nil, hoshin = "Boei", kyoten = "ZensenJin" },
		{ id = "TekiChikurin", gun = "Tekigun", jonin = nil, hoshin = "Boei", kyoten = "NishiTake" },
		{ id = "TekiSawa", gun = "Tekigun", jonin = nil, hoshin = "Boei", kyoten = "HigashiSawa" },
		{ id = "TekiNishi", gun = "Tekigun", jonin = nil, hoshin = "Boei", kyoten = "NishiKuruwa" },
		{ id = "TekiOte", gun = "Tekigun", jonin = nil, hoshin = "Boei", kyoten = "OteKuruwa" },
		{ id = "TekiHigashi", gun = "Tekigun", jonin = nil, hoshin = "Boei", kyoten = "HigashiKuruwa" },
		-- 奥曲輪の守備（#340。兵は曲輪と同じ）
		{ id = "TekiOkuNishi", gun = "Tekigun", jonin = nil, hoshin = "Boei", kyoten = "OkuNishi" },
		{ id = "TekiOkuNaka", gun = "Tekigun", jonin = nil, hoshin = "Boei", kyoten = "OkuNaka" },
		{ id = "TekiOkuHigashi", gun = "Tekigun", jonin = nil, hoshin = "Boei", kyoten = "OkuHigashi" },
		{ id = "TekiNinomaru", gun = "Tekigun", jonin = nil, hoshin = "Boei", kyoten = "Ninomaru" },
		{ id = "TekiNinomaruNishi", gun = "Tekigun", jonin = nil, hoshin = "Boei", kyoten = "NinoNishi" },
		{ id = "TekiNinomaruHigashi", gun = "Tekigun", jonin = nil, hoshin = "Boei", kyoten = "NinoHigashi" },
		{ id = "TekiHonmaru", gun = "Tekigun", jonin = nil, hoshin = "Boei", kyoten = "Honmaru" },
		-- 咲耶 = 東曲輪。本丸の総大将の岩爺は敵軍の首領なので部隊の将に書かない（#265）。TekiGanziJo は、岩爺が率いていた兵を
		-- 本丸の守備の 2 隊目として残したもの（所属の拠点兵は先に書いた TekiHonmaru のまま）
		{
			id = "TekiSakuyaJo",
			gun = "Tekigun",
			jonin = "KariSakuyaJo",
			hoshin = "Boei",
			kyoten = "HigashiKuruwa",
		},
		{ id = "TekiGanziJo", gun = "Tekigun", jonin = nil, hoshin = "Boei", kyoten = "Honmaru" },
		-- 2 段の奇襲の於兎と宇迦。開始時から西の竹林・東の沢の中心にいて、その拠点を守る（#367 の本人の依頼 2026-12-06
		-- 「伏兵とかで出てくるやつ以外は、最初から戦場にいてもいい」。前は待つ部隊で、前線の陣を落としたら出た。方針は防衛。
		-- #320 の本人の依頼 2026-12-05「門前の敵拠点を守る形にしたい」。前は攻略で、連合の本陣の方へ出て
		-- いって孤立した）。於兎の伏兵は、本陣から竹林へ向かう道の曲がり角 (-260, 290) から竹林までの地域で、味方の将を囲む
		-- 窮地（#339。Kyuchi.luau。前は段の効果 HikeiTsukau で曲がり角に潜ませた秘計の伏兵で、近くに味方の部隊がいると
		-- 断られた）。2 人は倒れた後、1 回だけ再出撃する（saikiKaisu。#366 の本人の依頼 2026-12-06「すぐ退場しちゃって寂しい。
		-- 一回ぐらい再出撃してほしい」。前は再起しなかった）。再起先は、守っていた拠点（竹林・沢）が敵軍のもので安全ならそこ、
		-- 無ければその門の内の曲輪（saikiSaki）。2 段の条件は 1 度目の撃破で済んだまま（Dankai.luau）
		{
			id = "TekiOto",
			gun = "Tekigun",
			jonin = "KariOto",
			hoshin = "Boei",
			kyoten = "NishiTake",
			saikiKaisu = 1,
			saikiSaki = { "NishiTake", "NishiKuruwa" },
		},
		{
			id = "TekiUka",
			gun = "Tekigun",
			jonin = "KariUka",
			hoshin = "Boei",
			kyoten = "HigashiSawa",
			saikiKaisu = 1,
			saikiSaki = { "HigashiSawa", "HigashiKuruwa" },
		},
		-- 3 段の門の前の将。開始時から搦手門・大手門・水門の前の持ち場で待ち（mochiba。#367。近づいた相手だけ迎え撃って戻る）、
		-- 奇襲の 2 人が倒されたら（2 段の効果 Ugokidasu）動き出す（前は待つ部隊で、その時に出た）。攻城兵器を壊しに来る隊（#244。
		-- 搦手番 → 投石機、大手番 → 衝車、水門番 → 火矢台。兵器が出て守られている間は、兵器の場所へ向かう）。持ち場は、
		-- 兵器から門の口の方へ約 25 寄った所（区画の中心から 搦手番 (-242, 86)・大手番 (0, 100)）。deruZure は拠点の中心から
		-- のずれ。搦手番は、投石機を竹林の北の口の先へ動かしたのに合わせて、搦手門の前の土橋の上へ動かした。#311。前は竹林の
		-- 南の足場 (-236, 236)）。水門番は、火矢台が沢の範囲の中にあるので、沢の範囲の外の、水門へ向かう道の上（262, 104。
		-- 沢の中心から 96、火矢台から 108。搦手番と同じ置き方）で待ち、動き出してから火矢台へ歩く（#367 の PM判断
		-- 2026-12-06 13:45。前は火矢台の 25 手前の (303, 177) で、沢の中だったので、沢を攻める東の手と開始時から当たった）
		{
			id = "TekiBan1",
			gun = "Tekigun",
			jonin = "KariKogaBan1",
			hoshin = "Koryaku",
			kyoten = "NishiTake",
			mochiba = true,
			saikiNashi = true,
			heiki = "Tosekiki",
			deruZure = { x = 18, z = -94 },
		},
		{
			id = "TekiBan2",
			gun = "Tekigun",
			jonin = "KariKogaBan2",
			hoshin = "Koryaku",
			kyoten = "ZensenJin",
			mochiba = true,
			saikiNashi = true,
			heiki = "Shosha",
			deruZure = { x = 0, z = -170 },
		},
		{
			id = "TekiBan3",
			gun = "Tekigun",
			jonin = "KariKogaBan3",
			hoshin = "Koryaku",
			kyoten = "HigashiSawa",
			mochiba = true,
			saikiNashi = true,
			heiki = "Hiyadai",
			deruZure = { x = -43, z = -86 },
		},
		-- 4 段の倒せない強敵「狐白でない者」（#249）。外の門 3 つが開いたら（3 段が済んだら）、大手門をくぐった先（大手曲輪の
		-- 南寄り。区画の中心から 0,30。大手曲輪を南へ寄せた分だけずれを直した。#340）に出る。約 180 秒で去る
		-- （KyotekiService）。再起しない
		{
			id = "TekiNise",
			gun = "Tekigun",
			jonin = "KariKohakuJo",
			hoshin = "Koryaku",
			kyoten = "OteKuruwa",
			machi = true,
			saikiNashi = true,
			-- 強敵の強さの組（#331 の本人の依頼 2026-12-05「素早くして」。移動と攻撃の速さ。倍率は Config.luau の Stats 節の
			-- TsuyosaKumi、変わり身を多く選ぶ重みは KataOmomi。兵数は変えない）
			tsuyosa = "Kyoteki",
			deruZure = { x = 0, z = 25 },
		},
		-- 二の丸門の番の隊（#245。二の丸番のイズナ）。開始時から、閉じた二の丸門の外側（南）の持ち場（区画の中心から 0,-137。
		-- 中の櫓台の北の縁から 7、門の線から 18）で待つ（mochiba。#367）。6 段（Dankai.luau の Monban）でイズナを倒すと二の丸門が
		-- 開く（本人 2026-12-28。前は 6 段の衝車を壊しに来る隊だった）。倒れた後は、予備兵が残る限り何度でも再出撃する（本人
		-- 2026-12-28「イズナはここでやられても兵力が残ってたら再び出てくるように」。前は 1 回だけ。#366）。再起先は中の櫓台、
		-- 無ければ二の丸。門が開いた後は持ち場を離れて攻めに出る
		{
			id = "TekiBan4",
			gun = "Tekigun",
			jonin = "KariKogaBan4",
			hoshin = "Koryaku",
			kyoten = "OkuNaka",
			mochiba = true,
			saikiSaki = { "OkuNaka", "Ninomaru" },
			deruZure = { x = 0, z = -47 },
			-- 持ち場は中の櫓台の北の縁の外なので、中の櫓台に入った相手も迎え撃つ（本人 2026-12-16）
			mochibaKyoten = true,
			-- 兵はイズナの使い魔の管狐（#384。型紙を組めていない間は甲賀の下忍）
			heiKarada = "Kudagitsune",
		},
		-- おえん（#270）。5 段（奥曲輪）の大伏兵の罠の主（#343。Dankai.luau の窮地の行の nushi）。奥曲輪の大伏兵が最初に発動した時
		-- （味方のどれかの戦線の将が奥曲輪の範囲へ入った時）に、中の櫓台の中心に出て守る（出すのは窮地で、段の効果には
		-- 書かない）。倒すと、その時に囲まれている将が全員自由になる。倒れた後、1 回だけ再出撃する（#366。再起先は中の櫓台、
		-- 無ければ二の丸）。再出撃しても、大伏兵と囲みは戻らない（罠の主は「1 度倒れた」で覚える。KyuchiService の
		-- nushiTaoretaOf）。前は開始時から大手曲輪の奥で守っていた
		-- （4 段の三の丸の守備。#343 で 5 段へ移した）。中の櫓台に屋根のある建物は無い（城の部品 Iga3Shiro.luau）ので、
		-- 地面の拠点の中心に出す
		{
			id = "TekiOen",
			gun = "Tekigun",
			jonin = "KariOen",
			hoshin = "Boei",
			kyoten = "OkuNaka",
			machi = true,
			saikiKaisu = 1,
			saikiSaki = { "OkuNaka", "Ninomaru" },
		},
		-- 窮地（#339。Kyuchi.luau）の伏兵の頭の部隊。2 段の番に、味方の将（西は令、東は紫苑）が罠の地域に入ると、その将の
		-- そばに出て囲む（出す場所は KyuchiService が渡す。拠点の中心には出さない）。再起しない。頭を倒すと残りの兵は敗走する
		-- （出す時に軍団に印を付ける。無限の追手と同じ）。囲んだ将を倒した後は、担当の拠点（竹林・沢）の防衛に回る
		{
			id = "TekiKyuchi1",
			gun = "Tekigun",
			jonin = "KariKakomi1",
			tsuyosa = "Fukuhei",
			hoshin = "Boei",
			kyoten = "NishiTake",
			machi = true,
			saikiNashi = true,
		},
		{
			id = "TekiKyuchi2",
			gun = "Tekigun",
			jonin = "KariKakomi2",
			tsuyosa = "Fukuhei",
			hoshin = "Boei",
			kyoten = "HigashiSawa",
			machi = true,
			saikiNashi = true,
			-- 宇迦の伏兵の兵は狐火（#383。頭の狐火頭も同じ型紙を大きく着る。Stages.luau の伊賀3 の karada）。型紙を組めていない間は
			-- 甲賀の下忍
			heiKarada = "KitsuneBi",
		},
		-- 5 段（奥曲輪）の大伏兵（#343）の伏兵の頭の部隊。3 つの戦線の将を 1 人ずつ囲む（西の手 = 3、大手 = 4、東の手 = 5）。
		-- 出方は上の 2 つと同じ（囲む将のそばに出る。再起しない。頭を倒すと残りの兵は敗走する）。囲んだ将を倒した後は、
		-- 担当の拠点（西の馬出し・中の櫓台・東の蔵屋敷）の防衛に回る
		{
			id = "TekiKyuchi3",
			gun = "Tekigun",
			jonin = "KariKakomi3",
			tsuyosa = "Fukuhei",
			hoshin = "Boei",
			kyoten = "OkuNishi",
			machi = true,
			saikiNashi = true,
		},
		{
			id = "TekiKyuchi4",
			gun = "Tekigun",
			jonin = "KariKakomi4",
			tsuyosa = "Fukuhei",
			hoshin = "Boei",
			kyoten = "OkuNaka",
			machi = true,
			saikiNashi = true,
		},
		{
			id = "TekiKyuchi5",
			gun = "Tekigun",
			jonin = "KariKakomi5",
			tsuyosa = "Fukuhei",
			hoshin = "Boei",
			kyoten = "OkuHigashi",
			machi = true,
			saikiNashi = true,
		},
	},
	shikenMejirushi = {
		kukakuSizeX = 800,
		kukakuSizeZ = 1000,
		-- ロビー（原点）・伊賀1（x 3000）・試験用ステージ（x -3000）・伊賀2（z -5500〜-3500）から離した、さらに北の空いた場所
		kariKukaku = { x = 0, z = -8000 },
		-- 出撃地点は連合軍の本陣の中に、北（前線の陣）を向けて並べる
		shutsugekiChiten = {
			{ x = -18, z = 445, facing = 0 },
			{ x = -6, z = 445, facing = 0 },
			{ x = 6, z = 445, facing = 0 },
			{ x = 18, z = 445, facing = 0 },
		},
		kyoten = {
			RengoJin = { x = 0, z = 425, sizeX = 100, sizeZ = 100 },
			ZensenJin = { x = 0, z = 270, sizeX = 90, sizeZ = 90 },
			NishiTake = { x = -260, z = 180, sizeX = 90, sizeZ = 90 },
			HigashiSawa = { x = 305, z = 190, sizeX = 90, sizeZ = 90 },
			NishiKuruwa = { x = -220, z = -30, sizeX = 90, sizeZ = 90 },
			-- 大手曲輪は、中の櫓台との間を空けるために南へ 15 寄せた（#340。前は z -10）
			OteKuruwa = { x = 0, z = 5, sizeX = 90, sizeZ = 90 },
			HigashiKuruwa = { x = 215, z = -30, sizeX = 90, sizeZ = 90 },
			-- 奥曲輪（#340）。二の丸門（0, -155）の前に、東西 110 おきに 3 つ
			OkuNishi = { x = -110, z = -100, sizeX = 80, sizeZ = 80 },
			OkuNaka = { x = 0, z = -90, sizeX = 80, sizeZ = 80 },
			OkuHigashi = { x = 110, z = -100, sizeX = 80, sizeZ = 80 },
			Ninomaru = { x = 0, z = -232, sizeX = 80, sizeZ = 80 },
			NinoNishi = { x = -135, z = -250, sizeX = 80, sizeZ = 80 },
			NinoHigashi = { x = 135, z = -250, sizeX = 80, sizeZ = 80 },
			Honmaru = { x = 0, z = -355, sizeX = 90, sizeZ = 90 },
		},
		tsunagari = {
			{ kyotenA = "RengoJin", kyotenB = "ZensenJin", keiyuten = {} },
			-- 西の丘（図の 140,790）を回って竹林へ
			{ kyotenA = "RengoJin", kyotenB = "NishiTake", keiyuten = { { x = -260, z = 290 } } },
			{ kyotenA = "RengoJin", kyotenB = "HigashiSawa", keiyuten = { { x = 305, z = 300 } } },
			-- 門の口をまっすぐ南北にくぐる（口へ斜めに入らない。伊賀2 の三の門と同じ置き方）
			{
				kyotenA = "NishiTake",
				kyotenB = "NishiKuruwa",
				keiyuten = { { x = -240, z = 95 }, { x = -240, z = 35 } },
			},
			{ kyotenA = "ZensenJin", kyotenB = "OteKuruwa", keiyuten = {} },
			{
				kyotenA = "HigashiSawa",
				kyotenB = "HigashiKuruwa",
				keiyuten = { { x = 260, z = 95 }, { x = 260, z = 35 } },
			},
			{ kyotenA = "NishiKuruwa", kyotenB = "OteKuruwa", keiyuten = {} },
			{ kyotenA = "HigashiKuruwa", kyotenB = "OteKuruwa", keiyuten = {} },
			-- 曲輪から奥曲輪へ（#340）。西・東は、曲輪の北の口から真北へ出て、奥曲輪の通り（z -100）で東西へ折れる（曲輪から
			-- 斜めに出すと、大手曲輪への横の道と曲輪の外で重なって近道になる。Okiba.spec の chikamichiOf）
			{ kyotenA = "NishiKuruwa", kyotenB = "OkuNishi", keiyuten = { { x = -220, z = -100 } } },
			{ kyotenA = "OteKuruwa", kyotenB = "OkuNaka", keiyuten = {} },
			{ kyotenA = "HigashiKuruwa", kyotenB = "OkuHigashi", keiyuten = { { x = 215, z = -100 } } },
			{ kyotenA = "OkuNishi", kyotenB = "OkuNaka", keiyuten = {} },
			{ kyotenA = "OkuHigashi", kyotenB = "OkuNaka", keiyuten = {} },
			{ kyotenA = "OkuNaka", kyotenB = "Ninomaru", keiyuten = {} },
			{ kyotenA = "Ninomaru", kyotenB = "NinoNishi", keiyuten = {} },
			{ kyotenA = "Ninomaru", kyotenB = "NinoHigashi", keiyuten = {} },
			{ kyotenA = "Ninomaru", kyotenB = "Honmaru", keiyuten = {} },
		},
		rakusekiChiten = {},
		-- 大火計地域は無い（#342。前は、東の沢の油 D1（#248。宇迦の大火計）と、敵の罠の地域 D2〜D5（#270・#275。火の堀・油の沢・
		-- 落石・爆破罠）の 5 つ。罠を窮地 #339 に置き換えて外した）
		daikakeiChiiki = {},
		mon = {
			-- 三の丸の南の線に 3 つ並べる（1 枚の壁に口が 3 つ）。3 段の攻城兵器が働くと、その兵器の門が開く（#244。Heiki.luau）
			{
				id = "KarameteMon",
				x = -240,
				z = 65,
				haba = 40,
				kyotenA = "NishiTake",
				kyotenB = "NishiKuruwa",
				aki = false,
				tojiTomeru = { "Mikatagun" },
			},
			{
				id = "OteMon",
				x = 0,
				z = 65,
				haba = 40,
				kyotenA = "ZensenJin",
				kyotenB = "OteKuruwa",
				aki = false,
				tojiTomeru = { "Mikatagun" },
			},
			{
				id = "SuiMon",
				x = 260,
				z = 65,
				haba = 40,
				kyotenA = "HigashiSawa",
				kyotenB = "HigashiKuruwa",
				aki = false,
				tojiTomeru = { "Mikatagun" },
			},
			-- 二の丸門は 6 段で門番のイズナを倒すと開き、本丸門は二の丸の拠点を 2 つ落とすと開く。二の丸門をくぐるつながりは、
			-- 中の櫓台—二の丸（#340。前は大手曲輪—二の丸）
			{
				id = "NinomaruMon",
				x = 0,
				z = -155,
				haba = 40,
				kyotenA = "OkuNaka",
				kyotenB = "Ninomaru",
				aki = false,
				tojiTomeru = { "Mikatagun" },
			},
			{
				id = "HonmaruMon",
				x = 0,
				z = -305,
				haba = 40,
				kyotenA = "Ninomaru",
				kyotenB = "Honmaru",
				aki = false,
				tojiTomeru = { "Mikatagun" },
			},
		},
	},
	-- 秘計の持ち込みは無い（#342）。2 段の奇襲の将の秘計（#248。於兎の伏兵・宇迦の大火計）は、窮地（#339。Kyuchi.luau の行
	-- OtoFukuhei・UkaFukuhei）に置き換えて外した（持たせたままだと、敵軍の秘計の判断が拠点の中心で使い、伏兵が二重に出る）
}

-- 伊賀4「雑賀の山の決戦」の土台（#398 の本人の確定 2026-12-07。#399。Stages.luau の Iga4）。地図の写しは docs/map/iga-4.md。
-- 関ヶ原と同じく、平野を三方の山が囲む（布陣 A「関ヶ原の鶴翼」）。南が連合の本陣と雨乞いの祭壇、北の本山が雑賀の本陣、
-- 西の尾根と東の山が両翼で、平野の真ん中を東西に柵の列が横切る:
--   西の尾根: 尾根口 — 尾根の鉄砲陣 — 西の火薬蔵 —[尾根の門]— 尾根の砦 ┐
--   平野:     連合の本陣 — 関の陣 ┬ 西の物見台 —[西の柵]— 西の柵 ┤
--                               ├ 中の林     —[中の柵]— 中の柵 ┼[本山の木戸]— 本山の鉄砲櫓 —[本陣の木戸]— 雑賀の本陣 — 絵巻蔵
--                               └ 東の沢     —[東の柵]— 東の柵 ┤
--   東の山:   東の麓 — 東の火薬蔵 —[東の山の門]— 狐白の陣 ┘
-- - 縮尺は 1 = 1 スタッド。区画は 1000 × 1200 で、位置は区画の中心から（x は東、z は南が +）。座標の決め方は地図の
--   「座標の決め方」（案の図の並びを、門の線 3 本に合わせて置いた）
-- - 拠点は 19（連合の側 2・平野 7・西の尾根 4・東の山 3・北の本山 3。#501 で祝詞の陣をなくした）。名前は親 Issue（#398）の一覧のとおり。画面に出す
--   名前は 5 字まで（名札と、再出撃の知らせの添える文「<拠点>から ・ 予備兵 6000」の行に入る長さ。LabelSentaku.spec・
--   GundanNotice.spec）なので、6 字の 3 つは縮めた: 雨乞いの祭壇 →「雨乞の祭壇」、尾根の鉄砲陣 →「尾根鉄砲陣」、
--   本山の鉄砲櫓 →「本山鉄砲櫓」
-- - 門は 7（門 2 = 尾根の門・東の山の門、柵 3 = 西・中・東の柵、山の木戸 2 = 本山の木戸・本陣の木戸）。門のある壁は区画を
--   東西に端から端まで仕切るので、線は 3 本にした: 柵の線（z -40。柵 3 つと両翼の山の門 2 つが 1 枚の壁に並ぶ）・本山の
--   木戸の線（z -220）・本陣の木戸の線（z -410）。どの拠点の範囲にも掛からない。7 つとも開始時は閉じていて、閉じている間は
--   味方軍のつながりを止める（tojiTomeru。雨の前は柵の手前で止められる）。敵軍は止めない。1〜3 段の間は開かない
--   （開けるのは後の段。Dankai.luau）
-- - 柵の線より南（柵の手前）に、1〜4 段で要る拠点が全部ある（関の陣・物見 3 つ・尾根口・火薬蔵 2 つ）。柵の内（北）は
--   柵の拠点 3 つ・尾根の砦・狐白の陣と本山
-- - 絵巻蔵は本陣の木戸の内（本陣の東。本山の裏）。案の図の祝詞の陣は #501 でなくした（弁天は中の柵の防衛）
-- - 味方の筋: 本陣 = ハヤテ直属（守備。首領ハヤテは本陣にとどまる）、祭壇 = 岩爺・結（祭壇の防衛）、中 = 令・餡音と
--   東 = 咲耶・紫苑（本陣から攻略で出て関の陣へ。落とした後は戦線の並び sensen の次の拠点へ進み、たどれない間は並びの
--   一番先の味方軍の拠点で待つ）、西（陽動）= アトザ・アウン・カルマ（開始時から本陣の西の持ち場で待ち、2 段が済んだ時に
--   動き出して尾根口へ。mochiba と段の効果 Ugokidasu）
-- - 敵軍（雑賀）: 総大将の孫市は敵軍の首領で、雑賀の本陣にとどまる（Stages.luau の shuryo。部隊は率いない。孫市の兵は
--   将のいない本陣の守備の 2 隊目 TekiMagoichi）。副将の狐白・弁天・凪紗・イチヤ・久遠・瀬織と鉄砲頭 7 人は、名前と拠点
--   だけ先に置いた防衛の部隊（拠点にとどまって守り、範囲の中に入った相手だけ迎え撃つ）。動き方（凪紗の刺客・イチヤの伝令・
--   久遠の伏兵・動かない狐白）は、後の Issue で足す
-- - 将のいない拠点の守備は敵軍の拠点 17 に 1 隊ずつで、兵数は倍率の後で 45（#388 と同じ引き方。Config.luau の Butai 節）
-- - 鉄砲（#402・#405）: 鉄砲頭 7 人の隊は鉄砲隊（部隊の欄 tobidogu。狙う → 一斉に撃つ → 込め直す。射程の内に来た相手の
--   プレイヤー・将・部隊を撃つ）。本山の鉄砲櫓の隊だけ、広い射線の種類（TeppoYagura。雨の間はほかの隊と同じく撃たない。#648。
--   罠の「鉄砲櫓の一斉射撃」。#407）。柵の隊（z -100）は柵の線（z -40）の
--   少し先までしか届かないので、柵の手前で待つ味方（中の林 z 80）には届かない。味方の隊と将が撃たれるのは、尾根口・
--   尾根の鉄砲陣を攻める西の筋と、祭壇へ来る隊（下）
-- - 雨乞いの祭壇の灯を壊しに来る隊（#405。Heiki.luau の Iga4 の灯 4 つ。部隊の欄 heiki）: 4 段（火薬の策）が済んだ
--   （か、時間切れで進んだ）時に、段の効果で祭壇のそばへ出る待つ部隊（machi）。凪紗の影分身 2 隊（北の灯・東の灯。東の沢
--   からの道の上に出る）とイチヤが呼ぶ鉄砲隊（西の灯。本陣からの道の上に出る）はいつも出る。伏せ鉄砲（南の灯。雨乞いが
--   ばれて送られた隊。祭壇の外の東の沢からの道の上に、影分身より北に出て、南の灯まで歩いて来る。#491）は物見の策を落とした時だけ、尾根の鉄砲隊の別働（西の灯。本陣からの道の上に出る）は陽動の策を落とした
--   時だけ出る（段の効果の条件 moshi。Dankai.luau）。どれも名の無い雑賀の上忍が率い（凪紗の体と型は #408・#411）、
--   再起しない（灯を出し直した時に、隊も出し直す。HeikiService）。出る場所は、どれも拠点の台か道の上（地形 Iga4Chikei）
-- - 罠（#407）: 2 段の伏せ鉄砲（西・東）と 3 段の久遠の伏兵（3 つ）は、窮地の行（Dankai.luau の Iga4 の kyuchi。伊賀3 と同じ
--   仕組み）で、囲む伏兵の頭の部隊（待つ部隊。下の iga4Kyuchi）を持つ。久遠（TekiKuon）は久遠の伏兵の罠の主（#500）で、
--   待つ部隊。最初の発動で伏兵の場所（囲まれる将のそば）に出て、伏兵と一緒に 3 段の陽動の風魔と戦い、後は尾根口の防衛
-- - 位置・兵数は仮の値。区画がプレースにできたら目印へ移し、shikenMejirushi を外す
local IGA4_SENSEN_NISHI =
	{ "OneGuchi", "OneTeppo", "KuraNishi", "OneToride", "SakuNishi", "SakuNaka", "Yagura", "SaikaHonjin" }
local IGA4_SENSEN_NAKA = { "SekiJin", "NakaHayashi", "SakuNaka", "Yagura", "SaikaHonjin" }
local IGA4_SENSEN_NAKA_NISHI = { "SekiJin", "MonomiNishi", "SakuNishi", "SakuNaka", "Yagura", "SaikaHonjin" }
local IGA4_SENSEN_HIGASHI =
	{ "SekiJin", "HigashiSawa", "HigashiFumoto", "KuraHigashi", "SakuHigashi", "SakuNaka", "Yagura", "SaikaHonjin" }

-- 伊賀4 の味方の攻略の部隊の将（部隊 ID・将・戦線の並び。最初の目標は並びの先頭）。本陣から出る
local function iga4Mikata(id: string, jonin: string, sensen: { string }): Butai
	return {
		id = id,
		gun = "Mikatagun",
		jonin = jonin,
		hoshin = "Koryaku",
		kyoten = "RengoJin",
		yusen = sensen[1],
		sensen = sensen,
	}
end

-- 伊賀4 の西の筋（陽動）の風魔の将（部隊 ID・将・持ち場の、連合の本陣の中心からのずれ）。開始時から本陣の西の持ち場で待ち、
-- 2 段が済んだ時（段の効果 Ugokidasu）に動き出して、西の尾根の並びを攻める
local function iga4Yodo(id: string, jonin: string, x: number, z: number): Butai
	local butai = iga4Mikata(id, jonin, IGA4_SENSEN_NISHI)
	butai.mochiba = true
	butai.deruZure = { x = x, z = z }
	return butai
end

-- 伊賀4 の防衛の部隊（部隊 ID・軍・将（将のいない守備は nil）・守る拠点）
local function iga4Boei(id: string, gun: Gun.Gun, jonin: string?, kyoten: string): Butai
	return { id = id, gun = gun, jonin = jonin, hoshin = "Boei", kyoten = kyoten }
end

-- 伊賀4 の持ち場を行き来する将の部隊（#452。部隊 ID・将・行き来する拠点の並び・再起を待たせる将。配置の拠点は並びの先頭）。
-- 伝令のイチヤは最後の祈りの始めに柵から消えて、祭壇へ鉄砲隊を率いて来る（#505。別の出会いの KariIchiyaInori）。祭壇のイチヤが
-- 倒れるか退くまでは再起を待ち（2 人にならない）、その後は並びの拠点から、ほかの将と同じ決まりで再出撃する（本人 2026-12-28）
local function iga4Ikiki(id: string, jonin: string, ikiki: { string }, saikiMatsu: string): Butai
	local butai = iga4Boei(id, "Tekigun", jonin, ikiki[1])
	butai.ikiki = ikiki
	butai.saikiSaki = ikiki
	butai.saikiMatsu = saikiMatsu
	return butai
end

-- 伊賀4 の鉄砲頭の隊（部隊 ID・将・守る拠点・飛び道具の種類・席を配る四角・撃ち口）。拠点の防衛で、鉄砲を撃つ（#402 の飛び道具）。
-- 種類を省くと鉄砲（Teppo）
local function iga4Teppo(
	id: string,
	jonin: string,
	kyoten: string,
	shurui: string?,
	shikaku: { SekiShikaku }?,
	uchiguchi: { UchiguchiTen }?
): Butai
	local butai = iga4Boei(id, "Tekigun", jonin, kyoten)
	butai.tobidogu = { shurui = shurui or "Teppo", shikaku = shikaku, uchiguchi = uchiguchi }
	return butai
end

-- 本山の鉄砲櫓（拠点 Yagura）の屋根の下の四角 2 つ（#425。櫓の隊の席を配る四角。Iga4Jin.yaneShitaOf と同じ四角を、拠点の
-- 中心から見た位置で書く。Iga4Jin.spec.luau が照らす）
local IGA4_YAGURA_YANE: { SekiShikaku } = {
	{ kyoten = "Yagura", x = -31.5, z = 47, sizeX = 21, sizeZ = 11 },
	{ kyoten = "Yagura", x = 31.5, z = 47, sizeX = 21, sizeZ = 11 },
}

-- 本山の鉄砲櫓の胸壁の狭間 6 つ（#503。櫓 2 棟に 3 つずつ。Iga4Jin.uchiguchiOf と同じ点を、拠点の中心から見た位置で書く。
-- 櫓の建物を組み直したら、道具で uchiguchiOf を読んで写し直す）
local IGA4_YAGURA_SAMA: { UchiguchiTen } = {
	{ kyoten = "Yagura", x = -36.9, z = 50.4 },
	{ kyoten = "Yagura", x = -31.5, z = 50.4 },
	{ kyoten = "Yagura", x = -26.1, z = 50.4 },
	{ kyoten = "Yagura", x = 26.1, z = 50.4 },
	{ kyoten = "Yagura", x = 31.5, z = 50.4 },
	{ kyoten = "Yagura", x = 36.9, z = 50.4 },
}

-- 伊賀4 の雨乞いの祭壇の灯を壊しに来る隊（#405。部隊 ID・将・壊しに行く灯・配置の拠点・出る場所（区画の中心から）・
-- 鉄砲隊か）。段の効果で出る待つ部隊で、再起しない。配置の拠点は開始時に敵軍の拠点（部隊は自分の軍の拠点から始まる
-- 決まり）で、出る場所は拠点の中心からのずれ（deruZure）に直して持つ。灯が守られている間は担当の灯へ、灯が無い間（点った後・
-- 出し直し待ち・最後の祈り）は祭壇へ向かってとどまり、岩爺・結の隊と戦う（#545。優先の攻略目標 Saidan。無いと、東の沢や関の陣から
-- 切れていて孤立の判断になり、近くの伊賀側の拠点へつなぎ直しに去った）
local IGA4_TOMOSHIBI_KYOTEN = { HigashiSawa = { x = 180, z = 190 }, SekiJin = { x = 0, z = 330 } }
local function iga4Tomoshibi(
	id: string,
	jonin: string,
	heiki: string,
	kyoten: string,
	x: number,
	z: number,
	teppo: boolean
): Butai
	local chushin = IGA4_TOMOSHIBI_KYOTEN[kyoten]
	return {
		id = id,
		gun = "Tekigun",
		jonin = jonin,
		hoshin = "Koryaku",
		kyoten = kyoten,
		machi = true,
		saikiNashi = true,
		heiki = heiki,
		yusen = "Saidan",
		yusenTodomaru = true,
		deruZure = { x = x - chushin.x, z = z - chushin.z },
		tobidogu = if teppo then { shurui = "Teppo" } else nil,
	}
end

-- 伊賀4 の最後の祈りで祭壇へ押し寄せる鉄砲隊（#505。部隊 ID・将・出る場所（区画の中心から））。祭壇へ来る
-- 隊（iga4Tomoshibi）と同じ持ち方の待つ部隊で、再起しない。灯が点った時（最後の祈りの始め）に段の効果で、東の沢から祭壇への
-- 道の上（北）に出て、途中の拠点で止まらず祭壇の拠点の中まで突っ込み、そこで戦う（優先の攻略目標 Saidan。#507 の tokko）。
-- 鉄砲は射程の内の岩爺を先に狙い、イチヤを倒すと乱れる。teppo が false なら、同じ動きの刀の隊（#532）
local function iga4IchiyaInori(id: string, jonin: string, x: number, z: number, teppo: boolean): Butai
	local chushin = IGA4_TOMOSHIBI_KYOTEN.HigashiSawa
	return {
		id = id,
		gun = "Tekigun",
		jonin = jonin,
		hoshin = "Koryaku",
		kyoten = "HigashiSawa",
		yusen = "Saidan",
		yusenTodomaru = true,
		-- 途中の拠点（東の沢など）で止まらず、祭壇の拠点の中まで突っ込む（#507）
		tokko = true,
		machi = true,
		saikiNashi = true,
		deruZure = { x = x - chushin.x, z = z - chushin.z },
		tobidogu = if teppo then { shurui = "Teppo", saki = "KariGanziRen", kashira = "KariIchiyaInori" } else nil,
	}
end

-- 伊賀4 の罠（#407）の窮地の伏兵の頭の部隊（部隊 ID・将・担当の拠点・鉄砲隊か）。段の表の窮地の行（Dankai.luau の Iga4 の
-- kyuchi）の番に、囲む将のそばへ出る待つ部隊（出す場所は KyuchiService が渡す。拠点の中心には出さない）。伊賀3 の伏兵の
-- 頭の部隊と同じ欄: 再起しない。頭を倒すと残りの兵は敗走する（出す時に軍団に印が付く）。囲んだ将を倒した後は、担当の
-- 拠点の防衛に回る。伏せ鉄砲は鉄砲隊（#402 の飛び道具。囲んだ将と近くの相手を撃ち続け、頭を倒すと乱れて止まる）
local function iga4Kyuchi(id: string, jonin: string, kyoten: string, teppo: boolean): Butai
	return {
		id = id,
		gun = "Tekigun",
		jonin = jonin,
		hoshin = "Boei",
		kyoten = kyoten,
		machi = true,
		saikiNashi = true,
		tobidogu = if teppo then { shurui = "Teppo" } else nil,
		tsuyosa = "Fukuhei",
	}
end

definitions.Iga4 = {
	stageId = "Iga4",
	kyoten = {
		-- 連合の側
		{ id = "RengoJin", honjin = true, gun = "Mikatagun", name = "連合の本陣" },
		{ id = "Saidan", honjin = false, gun = "Mikatagun", name = "雨乞の祭壇" },
		-- 平野
		{ id = "SekiJin", honjin = false, gun = "Tekigun", name = "関の陣" },
		{ id = "MonomiNishi", honjin = false, gun = "Tekigun", name = "西の物見台" },
		{ id = "NakaHayashi", honjin = false, gun = "Tekigun", name = "中の林" },
		{ id = "HigashiSawa", honjin = false, gun = "Tekigun", name = "東の沢" },
		{ id = "SakuNishi", honjin = false, gun = "Tekigun", name = "西の柵" },
		-- 中の柵と本山の鉄砲櫓は、互いへの援軍の門（#406。イチヤの伝令: 2 段から、イチヤが生きている間、中の柵と鉄砲櫓の
		-- 守備に兵が足される。中の柵を落とすと 2 つとも止まる）
		{
			id = "SakuNaka",
			honjin = false,
			gun = "Tekigun",
			name = "中の柵",
			engunMon = { dan = "Monomi", saki = "Yagura", jonin = "KariIchiya" },
		},
		{ id = "SakuHigashi", honjin = false, gun = "Tekigun", name = "東の柵" },
		-- 西の尾根
		{ id = "OneGuchi", honjin = false, gun = "Tekigun", name = "尾根口" },
		{ id = "OneTeppo", honjin = false, gun = "Tekigun", name = "尾根鉄砲陣" },
		{ id = "KuraNishi", honjin = false, gun = "Tekigun", name = "西の火薬蔵" },
		{ id = "OneToride", honjin = false, gun = "Tekigun", name = "尾根の砦" },
		-- 東の山
		{ id = "HigashiFumoto", honjin = false, gun = "Tekigun", name = "東の麓" },
		{ id = "KuraHigashi", honjin = false, gun = "Tekigun", name = "東の火薬蔵" },
		{ id = "KohakuJin", honjin = false, gun = "Tekigun", name = "狐白の陣" },
		-- 北の本山
		{
			id = "Yagura",
			honjin = false,
			gun = "Tekigun",
			name = "本山鉄砲櫓",
			engunMon = { dan = "Monomi", saki = "SakuNaka", jonin = "KariIchiya" },
		},
		{ id = "Emakigura", honjin = false, gun = "Tekigun", name = "絵巻蔵" },
		{ id = "SaikaHonjin", honjin = true, gun = "Tekigun", name = "雑賀の本陣" },
	},
	tsunagari = {
		{ kyotenA = "RengoJin", kyotenB = "SekiJin" },
		{ kyotenA = "RengoJin", kyotenB = "Saidan" },
		{ kyotenA = "RengoJin", kyotenB = "OneGuchi" },
		{ kyotenA = "Saidan", kyotenB = "HigashiSawa" },
		{ kyotenA = "SekiJin", kyotenB = "MonomiNishi" },
		{ kyotenA = "SekiJin", kyotenB = "NakaHayashi" },
		{ kyotenA = "SekiJin", kyotenB = "HigashiSawa" },
		{ kyotenA = "MonomiNishi", kyotenB = "NakaHayashi" },
		{ kyotenA = "HigashiSawa", kyotenB = "NakaHayashi" },
		{ kyotenA = "MonomiNishi", kyotenB = "OneGuchi" },
		{ kyotenA = "HigashiSawa", kyotenB = "HigashiFumoto" },
		{ kyotenA = "OneGuchi", kyotenB = "OneTeppo" },
		{ kyotenA = "OneTeppo", kyotenB = "KuraNishi" },
		{ kyotenA = "KuraNishi", kyotenB = "OneToride" },
		{ kyotenA = "HigashiFumoto", kyotenB = "KuraHigashi" },
		{ kyotenA = "KuraHigashi", kyotenB = "KohakuJin" },
		{ kyotenA = "MonomiNishi", kyotenB = "SakuNishi" },
		{ kyotenA = "NakaHayashi", kyotenB = "SakuNaka" },
		{ kyotenA = "HigashiSawa", kyotenB = "SakuHigashi" },
		{ kyotenA = "SakuNishi", kyotenB = "SakuNaka" },
		{ kyotenA = "SakuHigashi", kyotenB = "SakuNaka" },
		{ kyotenA = "OneToride", kyotenB = "SakuNishi" },
		{ kyotenA = "KohakuJin", kyotenB = "SakuHigashi" },
		{ kyotenA = "SakuNaka", kyotenB = "Yagura" },
		{ kyotenA = "Yagura", kyotenB = "SaikaHonjin" },
		{ kyotenA = "SaikaHonjin", kyotenB = "Emakigura" },
	},
	butai = {
		-- 連合軍。ハヤテ直属は本陣の守備（首領ハヤテは本陣から出す。Stages.luau の shuryo）
		iga4Boei("MikataHonjin", "Mikatagun", nil, "RengoJin"),
		-- 祭壇 = 岩爺・結（雨乞い。結が祭壇を守る）
		iga4Boei("MikataGanzi", "Mikatagun", "KariGanziRen", "Saidan"),
		iga4Boei("MikataYui", "Mikatagun", "KariYui", "Saidan"),
		-- 西（陽動）= アトザ・アウン・カルマ。持ち場は本陣の西の外（区画の中心から -190, 480・505・530。尾根口への道の上）
		iga4Yodo("MikataAtoza", "Atoza", -80, -20),
		iga4Yodo("MikataAun", "Aun", -80, 5),
		iga4Yodo("MikataKarma", "Karma", -80, 30),
		-- 中 = 令・餡音（柵を破る主力。令は中の林、餡音は西の物見台を経て柵へ）
		iga4Mikata("MikataRei", "KariRei", IGA4_SENSEN_NAKA),
		iga4Mikata("MikataAnne", "KariAnne", IGA4_SENSEN_NAKA_NISHI),
		-- 東 = 咲耶・紫苑（東の沢から東の山の麓へ）
		iga4Mikata("MikataSakuya", "KariSakuyaRen", IGA4_SENSEN_HIGASHI),
		iga4Mikata("MikataShion", "KariShion", IGA4_SENSEN_HIGASHI),
		-- 雑賀の拠点の守備（将なし。敵軍の拠点 17 に 1 隊ずつ。倍率の後で 45）
		iga4Boei("TekiSeki", "Tekigun", nil, "SekiJin"),
		iga4Boei("TekiMonomi", "Tekigun", nil, "MonomiNishi"),
		iga4Boei("TekiHayashi", "Tekigun", nil, "NakaHayashi"),
		iga4Boei("TekiSawa", "Tekigun", nil, "HigashiSawa"),
		iga4Boei("TekiSakuNishi", "Tekigun", nil, "SakuNishi"),
		iga4Boei("TekiSakuNaka", "Tekigun", nil, "SakuNaka"),
		iga4Boei("TekiSakuHigashi", "Tekigun", nil, "SakuHigashi"),
		iga4Boei("TekiOneGuchi", "Tekigun", nil, "OneGuchi"),
		iga4Boei("TekiOneTeppo", "Tekigun", nil, "OneTeppo"),
		iga4Boei("TekiKuraNishi", "Tekigun", nil, "KuraNishi"),
		iga4Boei("TekiOneToride", "Tekigun", nil, "OneToride"),
		iga4Boei("TekiFumoto", "Tekigun", nil, "HigashiFumoto"),
		iga4Boei("TekiKuraHigashi", "Tekigun", nil, "KuraHigashi"),
		iga4Boei("TekiKohakuJin", "Tekigun", nil, "KohakuJin"),
		iga4Boei("TekiYagura", "Tekigun", nil, "Yagura"),
		iga4Boei("TekiEmaki", "Tekigun", nil, "Emakigura"),
		iga4Boei("TekiHonjin", "Tekigun", nil, "SaikaHonjin"),
		-- 総大将の孫市は敵軍の首領なので部隊の将に書かない。TekiMagoichi は孫市の兵で、雑賀の本陣の守備の 2 隊目
		-- （所属の拠点兵は先に書いた TekiHonjin のまま）
		iga4Boei("TekiMagoichi", "Tekigun", nil, "SaikaHonjin"),
		-- 名前つきの将 6 人（副将の狐白 = 狐白の陣、弁天 = 中の柵（#501。柵が開くと立ちはだかる）、凪紗 = 東の麓、イチヤ = 中の柵、久遠 = 尾根口（#500。久遠の伏兵の罠の主。下）、
		-- 瀬織 = 西の火薬蔵）。拠点の防衛
		-- 狐白は 8 段が済むまで倒せず、済んだ時に陣から消える（JoninKieru）。再起させると、45 秒後に絵巻蔵へ 2 人目の狐白が出る
		{
			id = "TekiKohaku",
			gun = "Tekigun",
			jonin = "KariKohakuSai",
			hoshin = "Boei",
			kyoten = "KohakuJin",
			saikiNashi = true,
		},
		iga4Boei("TekiBenten", "Tekigun", "KariBenten", "SakuNaka"),
		iga4Boei("TekiNagisa", "Tekigun", "KariNagisa", "HigashiFumoto"),
		-- イチヤは中の柵と本山の鉄砲櫓の間を行き来する伝令（#452。着くたびに援軍の門が 1 回補充する）
		iga4Ikiki("TekiIchiya", "KariIchiya", { "SakuNaka", "Yagura" }, "KariIchiyaInori"),
		-- 久遠は久遠の伏兵の罠の主（#500。Dankai.luau の Iga4 の kyuchi の nushi）。待つ部隊で、3 段の窮地が最初に発動した時に
		-- 伏兵の場所へ出る（段の効果には書かない）。所属は尾根口の防衛
		{ id = "TekiKuon", gun = "Tekigun", jonin = "KariKuon", hoshin = "Boei", kyoten = "OneGuchi", machi = true },
		-- 瀬織は西の火薬蔵の中で守り、拠点の外へ迎え撃ちに出ない（#523。呪いの釘の範囲へ誘い込む）
		{ id = "TekiSeori", gun = "Tekigun", jonin = "KariSeori", hoshin = "Boei", kyoten = "KuraNishi", rojo = true },
		-- 9 段の裏切り（#415）で絵巻蔵に現れる狐白の兵（狐白の陣の狐白とは別の出会いの ID）。8 段が済んだ時に段の効果で出る
		-- 待つ部隊で、再起しない。絵巻蔵の防衛（追撃が済むと、狐白は幻として消える）
		{
			id = "TekiKohakuUra",
			gun = "Tekigun",
			jonin = "KariKohakuUra",
			hoshin = "Boei",
			kyoten = "Emakigura",
			machi = true,
			saikiNashi = true,
		},
		-- 鉄砲頭 7 人（柵 3・尾根 2 = 尾根口と尾根の鉄砲陣・本山 1 = 鉄砲櫓・狐白の陣 1。#501 で祝詞の陣の祝詞頭を外した）。拠点の防衛
		-- 鉄砲隊（#402 の飛び道具）。本山の鉄砲櫓の隊は、櫓の上からの広い射線（罠の「鉄砲櫓の
		-- 一斉射撃」。#407。種類の行 TeppoYagura。本山の木戸が閉じている間は、味方は射程に入れない）
		iga4Teppo("TekiTeppo1", "KariTeppo1", "SakuNishi"),
		iga4Teppo("TekiTeppo2", "KariTeppo2", "SakuNaka"),
		iga4Teppo("TekiTeppo3", "KariTeppo3", "SakuHigashi"),
		iga4Teppo("TekiTeppo4", "KariTeppo4", "OneGuchi"),
		iga4Teppo("TekiTeppo5", "KariTeppo5", "OneTeppo"),
		iga4Teppo("TekiTeppo6", "KariTeppo6", "Yagura", "TeppoYagura", IGA4_YAGURA_YANE, IGA4_YAGURA_SAMA),
		iga4Teppo("TekiTeppo8", "KariTeppo8", "KohakuJin"),
		-- 雨乞いの祭壇の灯を壊しに来る隊（#405。4 段が済んだ時に出る。出る場所は区画の中心から）。影分身は東の沢から
		-- 祭壇への道の上、イチヤが呼ぶ鉄砲隊と尾根の鉄砲隊の別働は本陣から祭壇への道の上、伏せ鉄砲は東の沢から祭壇への道の上の
		-- 影分身より北（祭壇の台の外。雑賀の側から南の灯まで歩いて来る。#491。前は祭壇の台の南の縁 (130, 562) にいきなり出た）
		iga4Tomoshibi("TekiKage1", "KariKage1", "TomoshibiHigashi", "HigashiSawa", 148, 400, false),
		iga4Tomoshibi("TekiKage2", "KariKage2", "TomoshibiKita", "HigashiSawa", 142, 440, false),
		iga4Tomoshibi("TekiYobi", "KariYobi", "TomoshibiNishi", "SekiJin", 30, 512, true),
		iga4Tomoshibi("TekiFuse", "KariFuse", "TomoshibiMinami", "HigashiSawa", 152, 377, true),
		iga4Tomoshibi("TekiBetsu", "KariBetsu", "TomoshibiNishi", "SekiJin", -10, 508, true),
		-- 最後の祈りでイチヤが率いて祭壇へ押し寄せる鉄砲隊 2 つ（#505。灯が点った時に出る。東の沢から祭壇への道の上、伏せ鉄砲の
		-- 出る所 (152, 377) より北）
		iga4IchiyaInori("TekiIchiyaInori", "KariIchiyaInori", 163, 300, true),
		iga4IchiyaInori("TekiIchiyaTeppo", "KariYosete", 170, 260, true),
		-- その前（祭壇の側）の道の上に出て、先に祭壇へ斬り込む刀の隊 2 つ（#532）
		iga4IchiyaInori("TekiKirikomi", "KariKirikomi", 155, 360, false),
		iga4IchiyaInori("TekiTotsugeki", "KariTotsugeki", 159, 330, false),
		-- 罠（#407）の窮地の伏兵の頭の部隊（段の表の kyuchi の行が出す。段の効果には書かない）。2 段の伏せ鉄砲・西と東
		-- （鉄砲隊。西の物見台と東の沢の担当）、3 段の久遠の伏兵 3 つ（陽動のアトザ・アウン・カルマを 1 人ずつ囲む。尾根口の担当）
		iga4Kyuchi("TekiFuseNishi", "KariFuseKusa", "MonomiNishi", true),
		iga4Kyuchi("TekiFuseHigashi", "KariFuseSawa", "HigashiSawa", true),
		iga4Kyuchi("TekiKuonFuse1", "KariKuonFuse1", "OneGuchi", false),
		iga4Kyuchi("TekiKuonFuse2", "KariKuonFuse2", "OneGuchi", false),
		iga4Kyuchi("TekiKuonFuse3", "KariKuonFuse3", "OneGuchi", false),
	},
	shikenMejirushi = {
		kukakuSizeX = 1000,
		kukakuSizeZ = 1200,
		-- ロビー（原点）・伊賀1（x 3000）・試験用ステージ（x -3000）・伊賀2（z -5500〜-3500）・伊賀3（z -8500〜-7500）から
		-- 離した、さらに北の空いた場所（z -12100〜-10900）
		kariKukaku = { x = 0, z = -11500 },
		-- 出撃地点は連合の本陣の中に、北を向けて並べる
		shutsugekiChiten = {
			{ x = -128, z = 520, facing = 0 },
			{ x = -116, z = 520, facing = 0 },
			{ x = -104, z = 520, facing = 0 },
			{ x = -92, z = 520, facing = 0 },
		},
		kyoten = {
			RengoJin = { x = -110, z = 500, sizeX = 100, sizeZ = 100 },
			Saidan = { x = 130, z = 520, sizeX = 80, sizeZ = 80 },
			SekiJin = { x = 0, z = 330, sizeX = 90, sizeZ = 90 },
			MonomiNishi = { x = -180, z = 190, sizeX = 90, sizeZ = 90 },
			NakaHayashi = { x = 0, z = 80, sizeX = 90, sizeZ = 90 },
			HigashiSawa = { x = 180, z = 190, sizeX = 90, sizeZ = 90 },
			SakuNishi = { x = -180, z = -100, sizeX = 90, sizeZ = 90 },
			SakuNaka = { x = 0, z = -100, sizeX = 90, sizeZ = 90 },
			SakuHigashi = { x = 180, z = -100, sizeX = 90, sizeZ = 90 },
			OneGuchi = { x = -400, z = 260, sizeX = 90, sizeZ = 90 },
			OneTeppo = { x = -400, z = 130, sizeX = 80, sizeZ = 80 },
			KuraNishi = { x = -400, z = 10, sizeX = 80, sizeZ = 80 },
			OneToride = { x = -400, z = -130, sizeX = 90, sizeZ = 90 },
			HigashiFumoto = { x = 400, z = 150, sizeX = 90, sizeZ = 90 },
			KuraHigashi = { x = 400, z = 20, sizeX = 80, sizeZ = 80 },
			KohakuJin = { x = 400, z = -140, sizeX = 90, sizeZ = 90 },
			Yagura = { x = 0, z = -300, sizeX = 90, sizeZ = 90 },
			Emakigura = { x = 220, z = -500, sizeX = 80, sizeZ = 80 },
			SaikaHonjin = { x = 0, z = -500, sizeX = 100, sizeZ = 100 },
		},
		tsunagari = {
			{ kyotenA = "RengoJin", kyotenB = "SekiJin", keiyuten = {} },
			{ kyotenA = "RengoJin", kyotenB = "Saidan", keiyuten = {} },
			-- 風魔の陽動の道。本陣から西へ出て、尾根のふもとを北へ上る
			{ kyotenA = "RengoJin", kyotenB = "OneGuchi", keiyuten = { { x = -400, z = 480 } } },
			-- 祭壇の小山から東の沢へ下る道
			{ kyotenA = "Saidan", kyotenB = "HigashiSawa", keiyuten = {} },
			{ kyotenA = "SekiJin", kyotenB = "MonomiNishi", keiyuten = {} },
			{ kyotenA = "SekiJin", kyotenB = "NakaHayashi", keiyuten = {} },
			{ kyotenA = "SekiJin", kyotenB = "HigashiSawa", keiyuten = {} },
			{ kyotenA = "MonomiNishi", kyotenB = "NakaHayashi", keiyuten = {} },
			{ kyotenA = "HigashiSawa", kyotenB = "NakaHayashi", keiyuten = {} },
			-- 平野から両翼の山の口へ
			{ kyotenA = "MonomiNishi", kyotenB = "OneGuchi", keiyuten = {} },
			{ kyotenA = "HigashiSawa", kyotenB = "HigashiFumoto", keiyuten = {} },
			-- 西の尾根を北へ。尾根の門をまっすぐ南北にくぐる
			{ kyotenA = "OneGuchi", kyotenB = "OneTeppo", keiyuten = {} },
			{ kyotenA = "OneTeppo", kyotenB = "KuraNishi", keiyuten = {} },
			{ kyotenA = "KuraNishi", kyotenB = "OneToride", keiyuten = {} },
			-- 東の山を北へ。東の山の門をまっすぐ南北にくぐる
			{ kyotenA = "HigashiFumoto", kyotenB = "KuraHigashi", keiyuten = {} },
			{ kyotenA = "KuraHigashi", kyotenB = "KohakuJin", keiyuten = {} },
			-- 平野の柵 3 つ。柵の口をまっすぐ南北にくぐる
			{ kyotenA = "MonomiNishi", kyotenB = "SakuNishi", keiyuten = {} },
			{ kyotenA = "NakaHayashi", kyotenB = "SakuNaka", keiyuten = {} },
			{ kyotenA = "HigashiSawa", kyotenB = "SakuHigashi", keiyuten = {} },
			-- 柵の内の横の道と、両翼の山から柵の内へ下りる道
			{ kyotenA = "SakuNishi", kyotenB = "SakuNaka", keiyuten = {} },
			{ kyotenA = "SakuHigashi", kyotenB = "SakuNaka", keiyuten = {} },
			{ kyotenA = "OneToride", kyotenB = "SakuNishi", keiyuten = {} },
			{ kyotenA = "KohakuJin", kyotenB = "SakuHigashi", keiyuten = {} },
			-- 本山。本山の木戸と本陣の木戸をまっすぐ南北にくぐる。中の柵から本山の木戸へは折れ坂（#400。西へ振って登り、
			-- 木戸の壁の下を東へ登り、口の前 (0, -197) で北へ折れる。まっすぐだと坂が 59 しか取れず、木戸を高くできない。
			-- 高さは Iga4Chikei.TSUNAGARI）
			{
				kyotenA = "SakuNaka",
				kyotenB = "Yagura",
				keiyuten = { { x = -104, z = -152 }, { x = -104, z = -197 }, { x = 0, z = -197 } },
			},
			{ kyotenA = "Yagura", kyotenB = "SaikaHonjin", keiyuten = {} },
			{ kyotenA = "SaikaHonjin", kyotenB = "Emakigura", keiyuten = {} },
		},
		rakusekiChiten = {},
		-- 罠の地域（#407。Wana.luau の Iga4 の行が使う。罠だけの地域なので、秘計の大火計の的にも使える場所にもならない）。
		-- KayakuHigashi は火薬樽の爆発の当たる範囲（東の火薬蔵の中心の 50 × 50。拠点の範囲 80 × 80 の内）、KugiNishi は
		-- 呪いの釘の打ってある範囲（西の火薬蔵の中心の 90 × 90。拠点の範囲 80 × 80 を少し超える。#522）、RakusekiOne は尾根の落石（#406。7 段）の落ちる範囲（尾根の
		-- 砦の南の半分。尾根の門から登って来た攻め手が砦へ入る所。拠点の範囲 90 × 90 の内）
		daikakeiChiiki = {
			{ id = "KayakuHigashi", x = 400, z = 20, sizeX = 50, sizeZ = 50, wanaDake = true },
			{ id = "KugiNishi", x = -400, z = 10, sizeX = 90, sizeZ = 90, wanaDake = true },
			{ id = "RakusekiOne", x = -400, z = -110, sizeX = 50, sizeZ = 40, wanaDake = true },
		},
		mon = {
			-- 柵の線（z -40）に 5 つ並べる（1 枚の壁に口が 5 つ）。両端が両翼の山の門（門 2）、間が平野の柵（柵 3）。
			-- その北に本山の木戸（z -220）と本陣の木戸（z -410。山の木戸 2）
			{
				id = "OneMon",
				zai = "Tateita",
				x = -400,
				z = -40,
				haba = 40,
				kyotenA = "KuraNishi",
				kyotenB = "OneToride",
				aki = false,
				tojiTomeru = { "Mikatagun" },
			},
			{
				id = "SakuMonNishi",
				zai = "Maruta",
				x = -180,
				z = -40,
				haba = 40,
				kyotenA = "MonomiNishi",
				kyotenB = "SakuNishi",
				aki = false,
				tojiTomeru = { "Mikatagun" },
			},
			{
				id = "SakuMonNaka",
				zai = "Maruta",
				x = 0,
				z = -40,
				haba = 40,
				kyotenA = "NakaHayashi",
				kyotenB = "SakuNaka",
				aki = false,
				tojiTomeru = { "Mikatagun" },
			},
			{
				id = "SakuMonHigashi",
				zai = "Maruta",
				x = 180,
				z = -40,
				haba = 40,
				kyotenA = "HigashiSawa",
				kyotenB = "SakuHigashi",
				aki = false,
				tojiTomeru = { "Mikatagun" },
			},
			{
				id = "HigashiMon",
				zai = "Tateita",
				x = 400,
				z = -40,
				haba = 40,
				kyotenA = "KuraHigashi",
				kyotenB = "KohakuJin",
				aki = false,
				tojiTomeru = { "Mikatagun" },
			},
			{
				id = "HonzanKido",
				zai = "Tateita",
				x = 0,
				z = -220,
				haba = 40,
				kyotenA = "SakuNaka",
				kyotenB = "Yagura",
				aki = false,
				tojiTomeru = { "Mikatagun" },
			},
			{
				id = "HonjinKido",
				zai = "Tateita",
				x = 0,
				z = -410,
				haba = 40,
				kyotenA = "Yagura",
				kyotenB = "SaikaHonjin",
				aki = false,
				tojiTomeru = { "Mikatagun" },
			},
		},
	},
}

-- 伊賀1・敗北確認（#134）。伊賀第1ステージの仮版と同じ区画の目印を使うので、拠点とつながりは仮版の表をそのまま引く
-- （#117 で足した崖上・峠の中腹・水源は部隊が始まらず、補充の守備で守る）。
-- 部隊と兵数は仮版の前の顔ぶれ（#117 で足す前の7部隊。Config.luau の Butai 節の Heisu.Iga1Haiboku）で、上忍のいない守備だった
-- 崖下（Teki4）と川上（Teki5）に試験の上忍4・5を率いさせ、
-- 峠のふもとの防衛だった試験の上忍2（Teki2）も合わせて、敵軍の上忍4人がそろって攻略へ向かう。
-- Teki4・Teki5 だけを攻略にすると、守備を補充し続ける門前と伊賀の本陣を削りきれず、伊賀の本陣の耐久を残して止まる見込み
-- （プレイヤーのいない部隊の計算での見積もり。#134）。味方軍は仮版のまま。
-- 敵の秘計とその対処を確かめる入口として、この設定だけ敵軍の上忍と首領に秘計を持たせる（#135 の PM判断 10/20 朝の案B。
-- 正式な配役と本番の持ち込みではない）。同じ秘計は敵軍の中で1人だけが持つ（重ならない）。試験の上忍4・5 は持たない。
-- 通常の伊賀1（Iga1）は持ち込みなしのまま
definitions.Iga1Haiboku = {
	stageId = "Iga1Haiboku",
	kyoten = definitions.Iga1.kyoten,
	tsunagari = definitions.Iga1.tsunagari,
	butai = {
		{ id = "Mikata1", gun = "Mikatagun", jonin = "ShikenJonin3", hoshin = "Koryaku", kyoten = "Monzen" },
		{ id = "Mikata2", gun = "Mikatagun", jonin = nil, hoshin = "Boei", kyoten = "IgaHonjin" },
		{ id = "Teki1", gun = "Tekigun", jonin = "ShikenJonin1", hoshin = "Koryaku", kyoten = "Fumoto" },
		{ id = "Teki2", gun = "Tekigun", jonin = "ShikenJonin2", hoshin = "Koryaku", kyoten = "Fumoto" },
		{ id = "Teki3", gun = "Tekigun", jonin = nil, hoshin = "Boei", kyoten = "FumaHonjin" },
		{ id = "Teki4", gun = "Tekigun", jonin = "ShikenJonin4", hoshin = "Koryaku", kyoten = "Gakeshita" },
		{ id = "Teki5", gun = "Tekigun", jonin = "ShikenJonin5", hoshin = "Koryaku", kyoten = "Kawakami" },
	},
	-- 試験の上忍1 は味方軍の上忍が近づいたら挑発、区間が味方軍の兵站線に入っている落石地点に近づいたら落石。
	-- 試験の上忍2 は中にいる敵軍の通常拠点が兵站線の末端なら兵糧庫、中にいる敵軍の拠点にプレイヤーが近づいたら爆破罠。
	-- 試験の首領は体力が減ったら鬼神化、鬼神化したプレイヤーが近づいたら大喝、本陣に味方軍の部隊かプレイヤーが迫ったら伏兵
	mochikomi = {
		ShikenJonin1 = { "Chohatsu", "Rakuseki" },
		ShikenJonin2 = { "Hyoroko", "Bakuhawana" },
		ShikenShuryo = { "Kishinka", "Daikatsu", "Fukuhei" },
	},
}

-- 伊賀1・軍団の帳簿（#181 の試作で作った比較用の定義）。伊賀第1ステージの仮版と同じ区画の目印を使い、拠点・つながり・部隊の
-- 表もそのまま引く（2026-10-21 20:14 の PM判断で伊賀1も軍団の帳簿を使うようになったので、今は伊賀1と同じ。
-- 部隊の表を伊賀1と共有するので、カルマの Teki2 の攻略と優先の攻略目標も伊賀1と一緒に変わる）。秘計は持ち込まない
definitions.Iga1Gundan = {
	stageId = "Iga1Gundan",
	kyoten = definitions.Iga1.kyoten,
	tsunagari = definitions.Iga1.tsunagari,
	butai = definitions.Iga1.butai,
}

Haichi.definitions = definitions

-- 拠点の名前のキー（文字の表の Kyoten.<ステージ>.<拠点>.Name）。拠点の表を分け合う配置（伊賀1 の比較用の定義）は、
-- ステージ ID がいちばん若い配置（伊賀1）のキーを使う
local kyotenKey: { [Kyoten]: string } = {}
do
	local ids: { string } = {}
	for id in definitions do
		table.insert(ids, id)
	end
	table.sort(ids)
	for _, id in ids do
		for _, kyoten in definitions[id].kyoten do
			if kyotenKey[kyoten] == nil then
				kyotenKey[kyoten] = `Kyoten.{definitions[id].stageId}.{kyoten.id}.Name`
			end
		end
	end
end

-- 拠点の名前の符号（サーバーが Attribute・Remote で送り、クライアントが Moji.toku で今の言語の名前にする。#392）。
-- 表に行が無ければ配置の name、name も無ければ拠点 ID を出す
function Haichi.kyotenFugoOf(kyoten: Kyoten): string
	local kawari = kyoten.name or kyoten.id
	local key = kyotenKey[kyoten]
	return if key then Moji.namaeFugo(key, kawari) else kawari
end

-- 画面に出す拠点の名前（今の言語）
function Haichi.kyotenNameOf(kyoten: Kyoten): string
	return Moji.toku(Haichi.kyotenFugoOf(kyoten))
end

-- ステージの配置の構成。まだ無いステージは nil
function Haichi.get(stageId: string): Haichi?
	return definitions[stageId]
end

-- 出撃できるだけの配置があるか（#117）。配置の構成（拠点・つながり・部隊）が無いステージは、出撃しても敵も拠点も無い
-- 空の戦場になるので、選択と出撃の前に準備中として断る（SelectionRules）。目印の欠けは読み込むときの警告で知らせる
function Haichi.isReady(stageId: string): boolean
	local haichi = definitions[stageId]
	return haichi ~= nil and #haichi.kyoten > 0 and #haichi.butai > 0
end

-- つながりを向きに関係なく見分けるためのキー
function Haichi.pairKey(kyotenA: string, kyotenB: string): string
	if kyotenA < kyotenB then
		return `{kyotenA}-{kyotenB}`
	end
	return `{kyotenB}-{kyotenA}`
end

-- 兵站線の計算に使うつながり（道のつながりに、兵站だけのつながりを足したもの）。歩く経路には使わない
function Haichi.heitanMichiOf(haichi: Haichi): { Tsunagari }
	local list: { Tsunagari } = table.clone(haichi.tsunagari)
	for _, tsunagari in haichi.heitanTsunagari or {} do
		table.insert(list, { kyotenA = tsunagari.kyotenA, kyotenB = tsunagari.kyotenB })
	end
	return list
end

-- 軍の本陣の拠点 ID。無ければ nil
function Haichi.honjinOf(haichi: Haichi, gun: Gun.Gun): string?
	for _, kyoten in haichi.kyoten do
		if kyoten.honjin and kyoten.gun == gun then
			return kyoten.id
		end
	end
	return nil
end

-- 軍 gun の首領が出てとどまる拠点 ID（#586）。ステージの shuryoIbasho に書いた拠点、省いていれば本陣。無ければ nil
function Haichi.shuryoKyotenOf(haichi: Haichi, stage: Stages.Stage, gun: Gun.Gun): string?
	local ibasho = stage.shuryoIbasho
	local kaita = if not ibasho then nil elseif gun == "Mikatagun" then ibasho.mikatagun else ibasho.tekigun
	return kaita or Haichi.honjinOf(haichi, gun)
end

-- 開始時の兵力の倍率（#134 の PM判断 2026-10-24。Config.luau の Butai 節の HeisuBairitsu）。ステージ ID と軍で引き、無ければ 1
function Haichi.bairitsuOf(stageId: string, gun: Gun.Gun): number
	local stage = Config.Butai.HeisuBairitsu[stageId]
	local value = if stage then stage[gun] else nil
	return if value then value else 1
end

-- 開始時の兵力 value（部隊の兵数か、部隊の無い守備の軍団の予備兵）に、ステージと軍の倍率を掛けて四捨五入した数（0 は 0）。
-- 倍率が 1 なら value のまま。ninzuBairitsu（敵将の部隊の、出撃人数の倍率。heisuOf が渡す）があれば一緒に掛けてから
-- 1 回だけ四捨五入する
function Haichi.shokiHeiryokuOf(stageId: string, gun: Gun.Gun, value: number, ninzuBairitsu: number?): number
	local bairitsu = Haichi.bairitsuOf(stageId, gun) * (ninzuBairitsu or 1)
	if bairitsu == 1 then
		return value
	end
	return math.round(value * bairitsu)
end

-- 加勢の上忍（#134。KaseiJonin.luau）が率いる部隊の ID の頭。後ろに 1 からの番号を付ける（「TekiKasei1」）。配置の表には書かず、
-- 出撃したときの人数から KaseiJonin.haichiOf が足す。敵軍だけ
Haichi.KASEI_BUTAI_PREFIX = "TekiKasei"

-- 部隊 ID が加勢の上忍の率いる部隊か
function Haichi.isKaseiButai(butaiId: string): boolean
	local prefix = Haichi.KASEI_BUTAI_PREFIX
	return string.sub(butaiId, 1, #prefix) == prefix and string.match(butaiId, "^%d+$", #prefix + 1) ~= nil
end

-- 部隊の開始時の兵数。Config.luau の Butai 節の Heisu に、配置のその部隊の軍の倍率（shokiHeiryokuOf。伊賀1の敵軍は 1.5）を
-- 掛けた数で、配置・帳簿・増援の定員はこの数を使う。Heisu に無ければ nil。配置に無い部隊には倍率を掛けない
-- 加勢の上忍の部隊（isKaseiButai。#134）は配置の表に無いので、Config.luau の KaseiJonin 節の兵数（ステージごとの HeisuStage、
-- 無ければ Heisu）に敵軍の倍率を掛けた数。
-- partySize（出撃したときの人数）を渡すと、敵将（敵軍の上忍。配置の上忍と加勢の上忍）が率いる部隊にだけ、人数の倍率
-- （Config.luau の PartySize 節の JoninHeisu。本人 2026-11-15）も掛ける。首領の配下・守備・味方軍には掛けない。省くと 1 人と同じ
function Haichi.heisuOf(stageId: string, butaiId: string, partySize: number?): number?
	local ninzu = if partySize then PartySize.joninHeisuOf(partySize) else 1
	if Haichi.isKaseiButai(butaiId) then
		local kasei = Config.KaseiJonin
		return Haichi.shokiHeiryokuOf(stageId, "Tekigun", kasei.HeisuStage[stageId] or kasei.Heisu, ninzu)
	end
	local stage = Config.Butai.Heisu[stageId]
	local value = if stage then stage[butaiId] else nil
	if value == nil then
		return nil
	end
	local haichi = definitions[stageId]
	for _, butai in if haichi then haichi.butai else {} do
		if butai.id == butaiId then
			local tekisho = butai.gun == "Tekigun" and butai.jonin ~= nil
			return Haichi.shokiHeiryokuOf(stageId, butai.gun, value, if tekisho then ninzu else nil)
		end
	end
	return value
end

-- 配置の部隊の並び butai から、戦場の部隊 butaiId の兵に着せる体の型紙の ID（部隊の heiKarada。#383 #384）。配置に同じ ID の
-- 部隊があればその部隊の欄、無ければ（再編・増援で作り直した部隊）属する軍団の ID gundanId（軍団の帳簿の ID は配置の部隊の
-- ID と同じ）の部隊の欄。どちらも無ければ nil（クランの下忍の体）
function Haichi.heiKaradaOf(butai: { Butai }, butaiId: string, gundanId: string?): string?
	local gundanNo: string? = nil
	for _, item in butai do
		if item.id == butaiId then
			return item.heiKarada
		end
		if gundanId ~= nil and item.id == gundanId then
			gundanNo = item.heiKarada
		end
	end
	return gundanNo
end

-- 配置の部隊の並び butai から、戦場の部隊 butaiId の飛び道具の欄（部隊の tobidogu。#402）。引き方は heiKaradaOf と同じで、
-- 配置に同じ ID の部隊があればその部隊の欄、無ければ（再編・増援で作り直した部隊）属する軍団の ID gundanId の部隊の欄。
-- どちらも無ければ nil（撃たない）
function Haichi.tobidoguOf(butai: { Butai }, butaiId: string, gundanId: string?): Tobidogu?
	local gundanNo: Tobidogu? = nil
	for _, item in butai do
		if item.id == butaiId then
			return item.tobidogu
		end
		if gundanId ~= nil and item.id == gundanId then
			gundanNo = item.tobidogu
		end
	end
	return gundanNo
end

-- 拠点 ID から引く、開始時の所属の拠点兵の部隊 ID（拠点の補充を受ける守備の部隊。#134 の PM判断 2026-10-24 09:52）。
-- 配置の部隊のうち、方針が防衛（Boei）で、その拠点から始まる最初の部隊（1拠点に1部隊。上忍が率いる防衛の部隊も含む）。
-- 防衛の部隊の無い拠点は入れない（補充で守備の部隊を作る）
function Haichi.shozokuButaiOf(butai: { Butai }): { [string]: string }
	local result: { [string]: string } = {}
	for _, item in butai do
		if item.hoshin == "Boei" and not item.machi and not result[item.kyoten] then
			result[item.kyoten] = item.id
		end
	end
	return result
end

-- 敵軍の上忍と首領が持ち込む秘計を、キャラクター ID から引く表で返す（表は写し）。配置の構成か持ち込みが無ければ空
function Haichi.mochikomiOf(stageId: string): { [string]: { string } }
	local haichi = definitions[stageId]
	local result: { [string]: { string } } = {}
	for id, ids in (if haichi then haichi.mochikomi else nil) or {} do
		result[id] = table.clone(ids)
	end
	return result
end

-- 落石地点か大火計地域の並びのうち、秘計の的になる場所の数（罠だけの場所 wanaDake は数えない。#407 #665）
function Haichi.hikeiMatoKazu(list: { { wanaDake: boolean? } }): number
	local kazu = 0
	for _, chiiki in list do
		if not chiiki.wanaDake then
			kazu += 1
		end
	end
	return kazu
end

-- 配置の表（shikenMejirushi）にある、秘計の対象にする場所の数（#359。Hikei.bashoAru・tsukaeruOf に渡す）。目印をプレースに
-- 持つステージ（伊賀1 など。落石地点と大火計地域は目印だけにある）と配置の構成の無いステージは、表からは分からないので nil。
-- 戦場の枚を絞るサーバーは、出撃の時に実際に読み込んだ目印を数える（HaichiService.hikeiBashoOf。プレースの目印も数えられ、
-- 構成と合わずに外した地点も入らない）
function Haichi.hikeiBashoOf(stageId: string): Hikei.Basho?
	local haichi = definitions[stageId]
	local mejirushi = if haichi then haichi.shikenMejirushi else nil
	if not mejirushi then
		return nil
	end
	return {
		rakusekiChiten = Haichi.hikeiMatoKazu(mejirushi.rakusekiChiten),
		daikakeiChiiki = Haichi.hikeiMatoKazu(mejirushi.daikakeiChiiki),
	}
end

local function checkShikenMejirushi(haichi: Haichi, mejirushi: ShikenMejirushi, problems: { string })
	local halfX, halfZ = mejirushi.kukakuSizeX / 2, mejirushi.kukakuSizeZ / 2
	local function inside(x: number, z: number, sizeX: number, sizeZ: number): boolean
		return x - sizeX / 2 >= -halfX and x + sizeX / 2 <= halfX and z - sizeZ / 2 >= -halfZ and z + sizeZ / 2 <= halfZ
	end
	local ids: { [string]: boolean } = {}
	for _, kyoten in haichi.kyoten do
		ids[kyoten.id] = true
		local ichi = mejirushi.kyoten[kyoten.id]
		if not ichi then
			table.insert(problems, `拠点 {kyoten.id} の目印の位置が無い`)
		elseif not inside(ichi.x, ichi.z, ichi.sizeX, ichi.sizeZ) then
			table.insert(problems, `拠点 {kyoten.id} の目印が区画の範囲からはみ出す`)
		end
	end
	for id in mejirushi.kyoten do
		if not ids[id] then
			table.insert(problems, `目印の位置の拠点 {id} は構成に無い`)
		end
	end
	local defined: { [string]: boolean } = {}
	for _, tsunagari in haichi.tsunagari do
		defined[Haichi.pairKey(tsunagari.kyotenA, tsunagari.kyotenB)] = true
	end
	local seen: { [string]: boolean } = {}
	-- つながり（キー）の、拠点の中心と経由点をつなぐ道
	local michi: { [string]: { { x: number, z: number } } } = {}
	for _, ichi in mejirushi.tsunagari do
		local key = Haichi.pairKey(ichi.kyotenA, ichi.kyotenB)
		seen[key] = true
		local a, b = mejirushi.kyoten[ichi.kyotenA], mejirushi.kyoten[ichi.kyotenB]
		if a and b then
			local ten: { { x: number, z: number } } = { a }
			table.move(ichi.keiyuten, 1, #ichi.keiyuten, 2, ten)
			table.insert(ten, b)
			michi[key] = ten
		end
		if not defined[key] then
			table.insert(problems, `目印の位置のつながり {key} は構成に無い`)
		end
		for _, point in ichi.keiyuten do
			if not inside(point.x, point.z, 0, 0) then
				table.insert(problems, `つながり {key} の経由点が区画の範囲からはみ出す`)
			end
		end
	end
	for key in defined do
		if not seen[key] then
			table.insert(problems, `つながり {key} の目印の位置が無い`)
		end
	end
	-- つながり key の道が、壁の線 kabe を横切るか
	local function yokogiru(kabe: Mon.Kabe, key: string): boolean
		local ten = michi[key] or {}
		for index = 2, #ten do
			local a, b = ten[index - 1], ten[index]
			if Mon.hedateru(kabe, a.x, a.z, b.x, b.z) then
				return true
			end
		end
		return false
	end
	local monIds: { [string]: boolean } = {}
	for _, mon in mejirushi.mon or {} do
		if monIds[mon.id] then
			table.insert(problems, `門 {mon.id} が2つある`)
		end
		monIds[mon.id] = true
		local monSou = Mon.kyokuOf(mon, mon.x, mon.z)
		if mon.playerDake then
			-- プレイヤーだけが通れる門（#694）は、つながりをくぐらない
			local playerDakeProblems = Mon.playerDakeProblems(
				mon,
				haichi.kyoten,
				function(a: string, b: string): boolean
					return defined[Haichi.pairKey(a, b)] == true
				end
			)
			for _, problem in playerDakeProblems do
				table.insert(problems, problem)
			end
		elseif not defined[Haichi.pairKey(mon.kyotenA, mon.kyotenB)] then
			table.insert(problems, `門 {mon.id} のつながり {mon.kyotenA}・{mon.kyotenB} は構成に無い`)
		end
		if mon.haba <= 0 or not inside(mon.x, mon.z, Mon.kukakuOf(mon, mon.haba, 0)) then
			table.insert(problems, `門 {mon.id} が区画の範囲からはみ出す`)
		end
		-- 壁の範囲（kabeHani）は口を含み、区画の中に収まる。くぐるつながりの道は、口の中で壁を抜ける（範囲の外を通る道だと、門を
		-- 閉じても塞がらない）
		local hani = mon.kabeHani
		if hani then
			local kuchi = { hajime = monSou - mon.haba / 2, owari = monSou + mon.haba / 2 }
			local han = Mon.kyokuOf(mon, halfX, halfZ)
			if hani.hajime > kuchi.hajime or hani.owari < kuchi.owari or hani.hajime < -han or hani.owari > han then
				table.insert(
					problems,
					`門 {mon.id} の壁の範囲が、口を含まないか区画からはみ出す`
				)
			end
			local key = Haichi.pairKey(mon.kyotenA, mon.kyotenB)
			if defined[key] and not yokogiru({ x = mon.x, z = mon.z, tate = mon.tate, kabeHani = kuchi }, key) then
				table.insert(problems, `門 {mon.id} のつながりの道が、門の口をくぐらない`)
			end
		end
		-- 壁は区画を仕切るので、つながりの両端の拠点は壁の線の両側に分かれ、どの拠点の範囲も壁に掛からない
		local a, b = mejirushi.kyoten[mon.kyotenA], mejirushi.kyoten[mon.kyotenB]
		if a and b and Mon.senKaraOf(mon, a.x, a.z) * Mon.senKaraOf(mon, b.x, b.z) >= 0 then
			table.insert(problems, `門 {mon.id} の両端の拠点が壁の同じ側にある`)
		end
		for id, ichi in mejirushi.kyoten do
			local sou = Mon.kyokuOf(mon, ichi.x, ichi.z)
			local hanSou, hanNuke = Mon.kyokuOf(mon, ichi.sizeX / 2, ichi.sizeZ / 2)
			local soto = hani ~= nil and (sou + hanSou < hani.hajime or sou - hanSou > hani.owari)
			if math.abs(Mon.senKaraOf(mon, ichi.x, ichi.z)) <= hanNuke and not soto then
				table.insert(problems, `門 {mon.id} の壁が拠点 {id} の範囲に掛かる`)
			end
		end
		if not Mon.MITAME[Mon.mitameOf(mon)] then
			table.insert(problems, `門 {mon.id} の見た目の種類 {Mon.mitameOf(mon)} は無い`)
		end
		if mon.zai and not Config.Mon.Monpi.Zai[mon.zai] then
			table.insert(problems, `門 {mon.id} の縦材 {mon.zai} は無い`)
		end
		-- 拠点を落とすと開く門（#691）
		local akuProblem = Mon.akuKyotenProblem(mon, haichi.kyoten)
		if akuProblem then
			table.insert(problems, akuProblem)
		end
		if mon.zoenMae and not mon.tojiTomeru then
			table.insert(
				problems,
				`門 {mon.id} の zoenMae は、閉じている間に止める軍（tojiTomeru）と一緒に書く`
			)
		end
		for _, gun in mon.tojiTomeru or {} do
			if not table.find(Gun.list, gun) then
				table.insert(problems, `門 {mon.id} の閉じている間に止める軍 {tostring(gun)} は無い`)
			end
		end
		-- 同じ線に並ぶ門（1 枚の壁に口が並ぶ。#159）は、口が重ならず、間に壁が残る。くぐるつながりは門ごとに別
		local onajiSen: { [string]: boolean } = {}
		for _, tonari in mejirushi.mon or {} do
			if Mon.onajiSen(mon, tonari) then
				local key = Haichi.pairKey(tonari.kyotenA, tonari.kyotenB)
				onajiSen[key] = true
				if math.abs(Mon.kyokuOf(tonari, tonari.x, tonari.z) - monSou) <= (tonari.haba + mon.haba) / 2 then
					table.insert(problems, `門 {mon.id} と門 {tonari.id} の口が重なる`)
				end
				if not mon.playerDake and key == Haichi.pairKey(mon.kyotenA, mon.kyotenB) then
					table.insert(problems, `門 {mon.id} と門 {tonari.id} が同じつながりをくぐる`)
				end
			end
		end
		-- 壁をまたぐつながりは、この門をくぐるつながりだけ（ほかのつながりが壁を抜けない）。同じ線に並ぶ門のつながりは、
		-- その門の口をくぐる。端から端までの壁は両端の拠点の側で、kabeHani のある壁は道が範囲の中を横切るかで見る
		for _, tsunagari in haichi.tsunagari do
			local ta, tb = mejirushi.kyoten[tsunagari.kyotenA], mejirushi.kyoten[tsunagari.kyotenB]
			local key = Haichi.pairKey(tsunagari.kyotenA, tsunagari.kyotenB)
			if
				ta
				and tb
				and (if hani then yokogiru(mon, key) else Mon.hedateru(mon, ta.x, ta.z, tb.x, tb.z))
				and key ~= Haichi.pairKey(mon.kyotenA, mon.kyotenB)
				and not onajiSen[key]
			then
				table.insert(
					problems,
					`つながり {tsunagari.kyotenA}・{tsunagari.kyotenB} が門 {mon.id} の壁を門の外で抜ける`
				)
			end
		end
	end
	for _, hiroba in mejirushi.hiroba or {} do
		if not inside(hiroba.x, hiroba.z, hiroba.sizeX, hiroba.sizeZ) then
			table.insert(problems, `広場 {hiroba.id} が区画の範囲からはみ出す`)
		end
	end
	-- 地下の通り道（#710）。途中の門は、地上の門の線の計算に入らないので、ここで別に確かめる
	for _, chika in mejirushi.chika or {} do
		local chikaProblems = Chika.problemsOf(chika, mejirushi.kukakuSizeX, mejirushi.kukakuSizeZ)
		table.move(chikaProblems, 1, #chikaProblems, #problems + 1, problems)
		local mon = chika.mon
		if not mon then
			continue
		end
		if monIds[mon.id] then
			table.insert(problems, `門 {mon.id} が2つある`)
		end
		monIds[mon.id] = true
		if not mon.playerDake or not mon.yuka or not mon.kabeHani then
			table.insert(
				problems,
				`地下の道 {chika.id} の門 {mon.id} に、playerDake・yuka・kabeHani のどれかが無い`
			)
		end
		if (Chika.kyoriOf(chika, mon.x, mon.z)) > 1 then
			table.insert(problems, `門 {mon.id} が地下の道 {chika.id} の上に無い`)
		end
		local monProblems = Mon.playerDakeProblems(mon, haichi.kyoten, function(a: string, b: string): boolean
			return defined[Haichi.pairKey(a, b)] == true
		end)
		table.move(monProblems, 1, #monProblems, #problems + 1, problems)
	end
	local rakuseki: { RakusekiMejirushi } = {}
	for _, chiten in mejirushi.rakusekiChiten do
		table.insert(rakuseki, { id = chiten.id, kyotenA = chiten.kyotenA, kyotenB = chiten.kyotenB })
		if not inside(chiten.x, chiten.z, 0, 0) then
			table.insert(problems, `落石地点 {chiten.id} が区画の範囲からはみ出す`)
		end
	end
	local _, rakusekiProblems = Haichi.checkRakusekiChiten(haichi, rakuseki)
	table.move(rakusekiProblems, 1, #rakusekiProblems, #problems + 1, problems)
	local daikakeiIds = {}
	for _, chiiki in mejirushi.daikakeiChiiki do
		table.insert(daikakeiIds, chiiki.id)
		if not inside(chiiki.x, chiiki.z, chiiki.sizeX, chiiki.sizeZ) then
			table.insert(problems, `大火計地域 {chiiki.id} が区画の範囲からはみ出す`)
		end
	end
	local _, daikakeiProblems = Haichi.checkDaikakeiChiiki(daikakeiIds)
	table.move(daikakeiProblems, 1, #daikakeiProblems, #problems + 1, problems)
	local taihi: { TaihiMejirushi } = {}
	for _, chiten in mejirushi.taihiChiten or {} do
		table.insert(taihi, { id = chiten.id, kyoten = chiten.kyoten })
		if not inside(chiten.x, chiten.z, 0, 0) then
			table.insert(problems, `退避地点 {chiten.id} が区画の範囲からはみ出す`)
		end
	end
	local _, taihiProblems = Haichi.checkTaihiChiten(haichi, taihi)
	table.move(taihiProblems, 1, #taihiProblems, #problems + 1, problems)
	for sceneId, scene in mejirushi.eventScene or {} do
		for name, shot in scene.camera do
			if not inside(shot.x, shot.z, 0, 0) or not inside(shot.lookX, shot.lookZ, 0, 0) then
				table.insert(
					problems,
					`イベントシーン {sceneId} のカメラ {name} が区画の範囲からはみ出す`
				)
			end
		end
		for name, ichi in scene.yakusha do
			if not inside(ichi.x, ichi.z, 0, 0) then
				table.insert(
					problems,
					`イベントシーン {sceneId} の役者 {name} が区画の範囲からはみ出す`
				)
			end
		end
	end
	local chiten = mejirushi.shutsugekiChiten
	if chiten then
		if #chiten ~= Config.Party.MaxMembers then
			table.insert(
				problems,
				`出撃地点が {#chiten} 個で、パーティーの上限人数 {Config.Party.MaxMembers} と違う`
			)
		end
		for number, ichi in chiten do
			if not inside(ichi.x, ichi.z, 0, 0) then
				table.insert(problems, `出撃地点 {number} が区画の範囲からはみ出す`)
			end
		end
	end
end

-- 向き（北から時計回りの度）の水平の向き。北は z の -、東は x の +
function Haichi.facingOf(degrees: number): (number, number)
	local angle = math.rad(degrees)
	return math.sin(angle), -math.cos(angle)
end

-- 落石地点の目印を確かめ、使える地点の ID と、問題を日本語の文で返す。
-- ID の重複（2つ目からは使わない）、両端の拠点の Attribute の欠け、構成に無い拠点、つながりで結ばれていない区間を見つける
function Haichi.checkRakusekiChiten(haichi: Haichi, chiten: { RakusekiMejirushi }): ({ [string]: boolean }, { string })
	local usable: { [string]: boolean } = {}
	local problems: { string } = {}
	local kyotenIds: { [string]: boolean } = {}
	for _, kyoten in haichi.kyoten do
		kyotenIds[kyoten.id] = true
	end
	local connected: { [string]: boolean } = {}
	for _, tsunagari in haichi.tsunagari do
		connected[Haichi.pairKey(tsunagari.kyotenA, tsunagari.kyotenB)] = true
	end
	local seen: { [string]: boolean } = {}
	for _, item in chiten do
		if seen[item.id] then
			table.insert(problems, `落石地点 {item.id} が2つある`)
			continue
		end
		seen[item.id] = true
		local kyotenA, kyotenB = item.kyotenA, item.kyotenB
		if not kyotenA or not kyotenB then
			table.insert(problems, `落石地点 {item.id} に Attribute の KyotenA・KyotenB が無い`)
			continue
		end
		local ok = true
		for _, id in { kyotenA, kyotenB } do
			if not kyotenIds[id] then
				table.insert(problems, `落石地点 {item.id} の拠点 {id} が無い`)
				ok = false
			end
		end
		if ok and not connected[Haichi.pairKey(kyotenA, kyotenB)] then
			table.insert(
				problems,
				`落石地点 {item.id} の区間 {Haichi.pairKey(kyotenA, kyotenB)} はつながりで結ばれていない`
			)
			ok = false
		end
		if ok then
			usable[item.id] = true
		end
	end
	return usable, problems
end

-- 退避地点の目印を確かめ、使える地点の ID と、問題を日本語の文で返す。
-- ID の重複（2つ目からは使わない）、Attribute の Kyoten の欠け、構成に無い拠点を見つける。本陣でない拠点にも置ける
-- （段の欄 saishutsugeki で再出撃をその拠点に絞る時に使う。ほかの時は本陣の地点だけを使う。#666）
function Haichi.checkTaihiChiten(haichi: Haichi, chiten: { TaihiMejirushi }): ({ [string]: boolean }, { string })
	local usable: { [string]: boolean } = {}
	local problems: { string } = {}
	local kyotenIds: { [string]: boolean } = {}
	for _, kyoten in haichi.kyoten do
		kyotenIds[kyoten.id] = true
	end
	local seen: { [string]: boolean } = {}
	for _, item in chiten do
		if seen[item.id] then
			table.insert(problems, `退避地点 {item.id} が2つある`)
			continue
		end
		seen[item.id] = true
		local id = item.kyoten
		if not id then
			table.insert(problems, `退避地点 {item.id} に Attribute の Kyoten が無い`)
			continue
		end
		if not kyotenIds[id] then
			table.insert(problems, `退避地点 {item.id} の拠点 {id} が無い`)
		else
			usable[item.id] = true
		end
	end
	return usable, problems
end

-- 大火計地域の目印の ID を確かめ、使える地域の ID と、問題を日本語の文で返す（ID の重複は2つ目から使わない）
function Haichi.checkDaikakeiChiiki(ids: { string }): ({ [string]: boolean }, { string })
	local usable: { [string]: boolean } = {}
	local problems: { string } = {}
	for _, id in ids do
		if usable[id] then
			table.insert(problems, `大火計地域 {id} が2つある`)
		else
			usable[id] = true
		end
	end
	return usable, problems
end

-- 配置の構成の整合を確かめ、問題を日本語の文で返す。問題が無ければ空。
-- stage はその配置のステージの定義（首領と NPC と敵軍のクランを引く）
function Haichi.validate(haichi: Haichi, stage: Stages.Stage): { string }
	local problems: { string } = {}
	local byId: { [string]: Kyoten } = {}
	for _, kyoten in haichi.kyoten do
		if byId[kyoten.id] then
			table.insert(problems, `拠点 {kyoten.id} が2つある`)
		end
		byId[kyoten.id] = kyoten
	end
	for _, gun in Gun.list do
		local count = 0
		for _, kyoten in haichi.kyoten do
			if kyoten.honjin and kyoten.gun == gun then
				count += 1
			end
		end
		if count ~= 1 then
			table.insert(problems, `{gun} の本陣が {count} 個ある（1個にする）`)
		end
		-- 首領がとどまる拠点（Stages の shuryoIbasho。#586）は、開始時にその軍の拠点
		local ibasho = stage.shuryoIbasho
		local kaita = if not ibasho then nil elseif gun == "Mikatagun" then ibasho.mikatagun else ibasho.tekigun
		if kaita and (not byId[kaita] or byId[kaita].gun ~= gun) then
			table.insert(
				problems,
				`{gun} の首領がとどまる拠点 {kaita} は開始時の {gun} の拠点でない`
			)
		end
	end
	for _, kyoten in haichi.kyoten do
		for _, id in kyoten.tojiru or {} do
			if not byId[id] or id == kyoten.id then
				table.insert(problems, `閉じた拠点 {kyoten.id} を開く拠点 {id} が無い`)
			end
		end
		if kyoten.kaseiNashi and kyoten.gun ~= "Tekigun" then
			table.insert(
				problems,
				`加勢の上忍を置かない拠点 {kyoten.id} は、開始時に敵軍の拠点でない`
			)
		end
	end

	local seenPairs: { [string]: boolean } = {}
	for _, tsunagari in haichi.tsunagari do
		local key = Haichi.pairKey(tsunagari.kyotenA, tsunagari.kyotenB)
		if tsunagari.kyotenA == tsunagari.kyotenB then
			table.insert(problems, `つながり {key} の両端が同じ拠点`)
		end
		for _, id in { tsunagari.kyotenA, tsunagari.kyotenB } do
			if not byId[id] then
				table.insert(problems, `つながり {key} の拠点 {id} が無い`)
			end
		end
		if seenPairs[key] then
			table.insert(problems, `つながり {key} が2つある`)
		end
		seenPairs[key] = true
	end

	local butaiIds: { [string]: boolean } = {}
	local joninOf: { [string]: string } = {}
	for _, butai in haichi.butai do
		if butaiIds[butai.id] then
			table.insert(problems, `部隊 {butai.id} が2つある`)
		end
		butaiIds[butai.id] = true
		local kyoten = byId[butai.kyoten]
		if not kyoten then
			table.insert(problems, `部隊 {butai.id} の拠点 {butai.kyoten} が無い`)
		elseif kyoten.gun ~= butai.gun then
			table.insert(
				problems,
				`部隊 {butai.id}（{butai.gun}）が {kyoten.gun} の拠点 {kyoten.id} から始まる`
			)
		end
		if not table.find(Haichi.hoshinList, butai.hoshin) then
			table.insert(problems, `部隊 {butai.id} の方針 {butai.hoshin} は無い`)
		end
		local yusen = butai.yusen
		if yusen then
			local mokuhyo = byId[yusen]
			if butai.hoshin ~= "Koryaku" then
				table.insert(
					problems,
					`部隊 {butai.id} の優先の攻略目標 {yusen} は攻略の部隊にしか書けない`
				)
			end
			if not mokuhyo then
				table.insert(problems, `部隊 {butai.id} の優先の攻略目標 {yusen} が無い`)
			elseif mokuhyo.gun == butai.gun then
				table.insert(
					problems,
					`部隊 {butai.id} の優先の攻略目標 {yusen} は開始時に自分の軍の拠点`
				)
			end
		end
		local sensen = butai.sensen
		if sensen then
			if butai.hoshin ~= "Koryaku" then
				table.insert(problems, `部隊 {butai.id} の戦線（sensen）は攻略の部隊にしか書けない`)
			end
			if #sensen == 0 then
				table.insert(problems, `部隊 {butai.id} の戦線（sensen）が空`)
			end
			local mita: { [string]: boolean } = {}
			for _, id in sensen do
				local mokuhyo = byId[id]
				if mita[id] then
					table.insert(problems, `部隊 {butai.id} の戦線（sensen）に拠点 {id} が2つある`)
				elseif not mokuhyo then
					table.insert(problems, `部隊 {butai.id} の戦線（sensen）の拠点 {id} が無い`)
				elseif mokuhyo.gun == butai.gun then
					table.insert(
						problems,
						`部隊 {butai.id} の戦線（sensen）の拠点 {id} は開始時に自分の軍の拠点`
					)
				end
				mita[id] = true
			end
			if yusen and yusen ~= sensen[1] then
				table.insert(
					problems,
					`部隊 {butai.id} の優先の攻略目標 {yusen} が戦線（sensen）の先頭と違う`
				)
			end
			if butai.yusenTodomaru then
				table.insert(
					problems,
					`部隊 {butai.id} の yusenTodomaru は、戦線（sensen）のある部隊に書けない`
				)
			end
		end
		local sensenMon = butai.sensenMon
		if sensenMon then
			for monKyoten, mon in sensenMon do
				if not sensen or not table.find(sensen, monKyoten) then
					table.insert(
						problems,
						`部隊 {butai.id} の sensenMon の拠点 {monKyoten} が戦線（sensen）に無い`
					)
				end
				if mon == "" then
					table.insert(problems, `部隊 {butai.id} の sensenMon の拠点 {monKyoten} の門が空`)
				end
			end
		end
		if butai.matanai and (not sensen or sensenMon) then
			table.insert(
				problems,
				`部隊 {butai.id} の matanai は、戦線（sensen）があって sensenMon の無い部隊にしか書けない`
			)
		end
		local heiki = butai.heiki
		if heiki then
			if butai.hoshin ~= "Koryaku" then
				table.insert(problems, `部隊 {butai.id} の兵器（heiki）は攻略の部隊にしか書けない`)
			end
			if not Heiki.get(haichi.stageId, heiki) then
				table.insert(problems, `部隊 {butai.id} の兵器（heiki）{heiki} が兵器の表に無い`)
			end
			-- yusenTodomaru とは両方書ける（#545）。Hoshin.decide は兵器を先に見るので、兵器が出て守られている間は兵器へ、
			-- 無い間は優先の攻略目標へ向かってとどまる
		end
		if butai.deruZure and not butai.machi and not butai.mochiba then
			table.insert(
				problems,
				`部隊 {butai.id} の出る場所のずれ（deruZure）は、待つ部隊（machi）か持ち場で待つ部隊（mochiba）にしか書けない`
			)
		end
		if butai.mochiba then
			if not butai.jonin then
				table.insert(
					problems,
					`持ち場で待つ部隊 {butai.id} に率いる上忍がいない（持ち場で待つのは上忍の部隊だけ）`
				)
			end
		end
		if butai.mochibaKyoten and not butai.mochiba then
			table.insert(
				problems,
				`部隊 {butai.id} の mochibaKyoten は、持ち場で待つ部隊（mochiba）にしか書けない`
			)
		end
		local ikkiuchi = butai.ikkiuchi
		if ikkiuchi then
			local aite = if butai.gun == "Mikatagun" then stage.shuryo.tekigun else stage.shuryo.mikatagun
			if not butai.mochiba or aite ~= ikkiuchi.aite then
				table.insert(
					problems,
					`部隊 {butai.id} の一騎打ち（ikkiuchi）は、持ち場で待つ部隊（mochiba）に、相手の軍の首領を書く`
				)
			end
			if not byId[ikkiuchi.kyoten] or ikkiuchi.mon == "" then
				table.insert(problems, `部隊 {butai.id} の一騎打ちの拠点 {ikkiuchi.kyoten} か門が無い`)
			end
		end
		if butai.machi and not butai.jonin then
			table.insert(
				problems,
				`待つ部隊 {butai.id} に率いる上忍がいない（待つのは上忍の部隊だけ）`
			)
		end
		local ikiki = butai.ikiki
		if ikiki then
			if not butai.jonin or butai.hoshin ~= "Boei" or butai.machi or butai.mochiba then
				table.insert(
					problems,
					`部隊 {butai.id} の行き来（ikiki）は、待たない防衛の上忍の部隊にしか書けない`
				)
			end
			if #ikiki < 2 or not table.find(ikiki, butai.kyoten) then
				table.insert(
					problems,
					`部隊 {butai.id} の行き来（ikiki）は 2 つ以上で、配置の拠点 {butai.kyoten} を含む`
				)
			end
			for ban, id in ikiki do
				local ikikiKyoten = byId[id]
				if not ikikiKyoten then
					table.insert(problems, `部隊 {butai.id} の行き来（ikiki）の拠点 {id} が配置に無い`)
				elseif ikikiKyoten.gun ~= butai.gun then
					table.insert(
						problems,
						`部隊 {butai.id} の行き来（ikiki）の拠点 {id} は開始時に部隊の軍の拠点でない`
					)
				end
				local tsugi = ikiki[ban % #ikiki + 1]
				-- 2 つの並びは往きと帰りが同じつながりなので 1 回だけ見る
				if (ban < #ikiki or #ikiki > 2) and not seenPairs[Haichi.pairKey(id, tsugi)] then
					table.insert(
						problems,
						`部隊 {butai.id} の行き来（ikiki）の {id} と {tsugi} がつながっていない`
					)
				end
			end
		end
		if butai.yusenTodomaru and (not butai.yusen or butai.hoshin ~= "Koryaku") then
			table.insert(
				problems,
				`部隊 {butai.id} の yusenTodomaru は、優先の攻略目標（yusen）のある攻略の部隊にしか書けない`
			)
		end
		if butai.tokko and not butai.yusenTodomaru then
			table.insert(
				problems,
				`部隊 {butai.id} の tokko は、yusenTodomaru のある部隊にしか書けない`
			)
		end
		if butai.rojo and butai.hoshin ~= "Boei" then
			table.insert(problems, `部隊 {butai.id} の rojo は、防衛の部隊にしか書けない`)
		end
		if butai.saikiNashi and not butai.jonin then
			table.insert(
				problems,
				`再起させない部隊 {butai.id} に率いる上忍がいない（再起するのは上忍だけ）`
			)
		end
		if butai.yobiheiNashi and not butai.jonin then
			table.insert(
				problems,
				`予備兵を持たせない部隊 {butai.id} に率いる上忍がいない（上忍の軍団だけ）`
			)
		end
		local saikiKaisu = butai.saikiKaisu
		if saikiKaisu ~= nil then
			if not butai.jonin then
				table.insert(
					problems,
					`再起してよい回数のある部隊 {butai.id} に率いる上忍がいない（再起するのは上忍だけ）`
				)
			end
			if saikiKaisu < 0 or saikiKaisu % 1 ~= 0 then
				table.insert(
					problems,
					`部隊 {butai.id} の再起してよい回数（saikiKaisu）が 0 以上の整数でない`
				)
			end
			if butai.saikiNashi then
				table.insert(
					problems,
					`部隊 {butai.id} に再起させない印（saikiNashi）と再起してよい回数（saikiKaisu）の両方がある`
				)
			end
		end
		local saikiSaki = butai.saikiSaki
		if saikiSaki then
			if not butai.jonin then
				table.insert(
					problems,
					`再起先の候補のある部隊 {butai.id} に率いる上忍がいない（再起するのは上忍だけ）`
				)
			end
			if #saikiSaki == 0 then
				table.insert(problems, `部隊 {butai.id} の再起先の候補（saikiSaki）が空`)
			end
			local sakiAtta: { [string]: boolean } = {}
			for _, id in saikiSaki do
				if not byId[id] then
					table.insert(problems, `部隊 {butai.id} の再起先の候補の拠点 {id} が無い`)
				elseif sakiAtta[id] then
					table.insert(problems, `部隊 {butai.id} の再起先の候補に拠点 {id} が 2 回ある`)
				end
				sakiAtta[id] = true
			end
		end
		-- 再起を待たせる将は、同じ配置のほかの部隊の上忍（別の将を待つ欄なので、自分は書けない）
		local saikiMatsu = butai.saikiMatsu
		if saikiMatsu then
			local iru = false
			for _, other in haichi.butai do
				iru = iru or (other.id ~= butai.id and other.jonin == saikiMatsu)
			end
			if not butai.jonin or not iru then
				table.insert(
					problems,
					`部隊 {butai.id} の再起を待たせる将 {saikiMatsu} が、ほかの部隊の上忍に無い`
				)
			end
		end
		local oiKyokai = butai.oiKyokai
		if oiKyokai then
			if not butai.jonin then
				table.insert(
					problems,
					`追う境界のある部隊 {butai.id} に率いる上忍がいない（境界を持つのは上忍の個体だけ）`
				)
			end
			if not byId[oiKyokai.moto] then
				table.insert(problems, `部隊 {butai.id} の追う境界の拠点 {oiKyokai.moto} が無い`)
			end
			if not byId[oiKyokai.saki] then
				table.insert(problems, `部隊 {butai.id} の追う境界の拠点 {oiKyokai.saki} が無い`)
			end
			if oiKyokai.moto == oiKyokai.saki then
				table.insert(
					problems,
					`部隊 {butai.id} の追う境界の拠点が両方 {oiKyokai.moto}（軸が決まらない）`
				)
			end
		end
		local tsuyosa = butai.tsuyosa
		if tsuyosa then
			if not butai.jonin then
				table.insert(
					problems,
					`強さの組のある部隊 {butai.id} に率いる上忍がいない（組が掛かるのは上忍の能力値だけ）`
				)
			end
			if not Config.Stats.TsuyosaKumi[tsuyosa] then
				table.insert(
					problems,
					`部隊 {butai.id} の強さの組 {tsuyosa} が Config.Stats.TsuyosaKumi に無い`
				)
			end
		end
		if butai.heiKarada == "" then
			table.insert(problems, `部隊 {butai.id} の兵の体の型紙（heiKarada）が空`)
		end
		local tobidogu = butai.tobidogu
		if tobidogu and not Config.Tobidogu.Shurui[tobidogu.shurui] then
			table.insert(
				problems,
				`部隊 {butai.id} の飛び道具の種類 {tobidogu.shurui} が Config.Tobidogu.Shurui に無い`
			)
		end
		local heisu = Haichi.heisuOf(haichi.stageId, butai.id)
		if not heisu or heisu <= 0 then
			table.insert(problems, `部隊 {butai.id} の兵数が Config.Butai.Heisu.{haichi.stageId} に無い`)
		end
		local jonin = butai.jonin
		if jonin then
			local character = Characters.get(jonin)
			if not character then
				table.insert(problems, `部隊 {butai.id} の上忍 {jonin} はキャラクターの定義表に無い`)
			else
				if character.playable then
					table.insert(problems, `部隊 {butai.id} の上忍 {jonin} は操作キャラクター`)
				end
				if not Stages.joninClanKa(stage, butai.gun, character.clan) then
					table.insert(
						problems,
						`部隊 {butai.id} の上忍 {jonin} のクランが {butai.gun} のクランと違う`
					)
				end
			end
			if not table.find(stage.npcs, jonin) then
				table.insert(problems, `部隊 {butai.id} の上忍 {jonin} がステージの NPC に無い`)
			end
			if jonin == stage.shuryo.mikatagun or jonin == stage.shuryo.tekigun then
				table.insert(problems, `部隊 {butai.id} の上忍 {jonin} は首領（首領は本陣から出す）`)
			end
			if joninOf[jonin] then
				table.insert(problems, `上忍 {jonin} が部隊 {joninOf[jonin]} と {butai.id} を率いている`)
			end
			joninOf[jonin] = butai.id
		end
	end

	-- 秘計を持ち込めるのは敵軍の上忍と首領だけ。上限と重なりは持ち込みの検証（Hikei.checkMochikomi）で確かめる
	local tekigunIds: { [string]: boolean } = {}
	for _, butai in haichi.butai do
		local jonin = butai.jonin
		if butai.gun == "Tekigun" and jonin then
			tekigunIds[jonin] = true
		end
	end
	local tekigunShuryo = stage.shuryo.tekigun
	if tekigunShuryo then
		tekigunIds[tekigunShuryo] = true
	end
	local mochikomi = haichi.mochikomi or {}
	local mochikomiIds = {}
	for id in mochikomi do
		table.insert(mochikomiIds, id)
	end
	table.sort(mochikomiIds)
	for _, id in mochikomiIds do
		if not tekigunIds[id] then
			table.insert(problems, `秘計を持ち込む {id} は敵軍の上忍でも首領でもない`)
		end
		local reject = Hikei.checkMochikomi(mochikomi[id], {})
		if reject then
			table.insert(problems, `{id} の秘計の持ち込みを受け付けない（{reject}）`)
		end
	end

	local heitansenKyoten: { Heitansen.Kyoten } = {}
	for _, kyoten in haichi.kyoten do
		table.insert(heitansenKyoten, { id = kyoten.id, gun = kyoten.gun, honjin = kyoten.honjin })
	end
	local michiKey: { [string]: boolean } = {}
	for _, tsunagari in haichi.tsunagari do
		michiKey[Haichi.pairKey(tsunagari.kyotenA, tsunagari.kyotenB)] = true
	end
	local heitanKey: { [string]: boolean } = {}
	for _, tsunagari in haichi.heitanTsunagari or {} do
		local key = Haichi.pairKey(tsunagari.kyotenA, tsunagari.kyotenB)
		if not byId[tsunagari.kyotenA] or not byId[tsunagari.kyotenB] then
			table.insert(problems, `兵站だけのつながり {key} の拠点が無い`)
		elseif tsunagari.kyotenA == tsunagari.kyotenB then
			table.insert(problems, `兵站だけのつながり {key} の両端が同じ拠点`)
		elseif michiKey[key] then
			table.insert(problems, `兵站だけのつながり {key} は道のつながりにもある`)
		elseif heitanKey[key] then
			table.insert(problems, `兵站だけのつながり {key} が重なっている`)
		end
		heitanKey[key] = true
	end
	-- 開始時の孤立は、兵站だけのつながりも入れた兵站線で測る
	local result = Heitansen.compute(heitansenKyoten, Haichi.heitanMichiOf(haichi))
	for _, gun in Gun.list do
		local isolated = {}
		for id in result[gun].isolated do
			table.insert(isolated, id)
		end
		table.sort(isolated)
		for _, id in isolated do
			if not table.find(haichi.koritsuKa or {}, id) then
				table.insert(problems, `開始時に {gun} の拠点 {id} が孤立している`)
			end
		end
	end
	for _, id in haichi.koritsuKa or {} do
		local kyoten = byId[id]
		if not kyoten then
			table.insert(problems, `孤立していてよい拠点 {id} が無い`)
		elseif not result[kyoten.gun].isolated[id] then
			table.insert(problems, `孤立していてよい拠点 {id} は開始時に孤立していない`)
		end
	end

	local mejirushi = haichi.shikenMejirushi
	if mejirushi then
		checkShikenMejirushi(haichi, mejirushi, problems)
	end
	return problems
end

export type KariKukakuWake = {
	-- サーバーが灰箱の区画を作るステージ
	tsukuru: { string },
	-- 灰箱の区画を持つが、作らないステージ
	tsukuranai: { string },
}

-- 灰箱の区画（shikenMejirushi.kariKukaku。#159）を持つステージを、サーバーが区画を作るものと作らないものに分ける。ID の順。
-- shikenEntry は開発確認用の欄を出しているか（Stages.SHIKEN_ENTRY。Studio では true、本番では Stages.SHIKEN_HONBAN）。
-- 灰箱は開発確認用なので、欄を出していない本番のサーバーには床を作らない（#159 の PM判断 2026-11-17 19:54）。
-- プレースに区画があるステージはどちらでもプレースの区画を使う（その判断は KukakuService）
function Haichi.kariKukakuWake(shikenEntry: boolean): KariKukakuWake
	local ids = {}
	for stageId, haichi in definitions do
		if Stages.isAvailable(stageId) and haichi.shikenMejirushi and haichi.shikenMejirushi.kariKukaku then
			table.insert(ids, stageId)
		end
	end
	table.sort(ids)
	return if shikenEntry then { tsukuru = ids, tsukuranai = {} } else { tsukuru = {}, tsukuranai = ids }
end

-- 構成とプレースの目印を突き合わせ、食い違いを日本語の文で返す。
-- kyotenNames は拠点の目印の名前、tsunagariPairs はつながりの目印のフォルダの両端。
-- 構成の拠点とつながりの目印が2個以上あるとき（Studio の複製は同じ名前のまま増える）も返す。読み込みはどれか1個だけを使う
function Haichi.compareMejirushi(haichi: Haichi, kyotenNames: { string }, tsunagariPairs: { Tsunagari }): { string }
	local warnings: { string } = {}
	local placed: { [string]: number } = {}
	for _, name in kyotenNames do
		placed[name] = (placed[name] or 0) + 1
	end
	local defined: { [string]: boolean } = {}
	for _, kyoten in haichi.kyoten do
		defined[kyoten.id] = true
		local count = placed[kyoten.id]
		if not count then
			table.insert(warnings, `拠点 {kyoten.id} の目印が無い`)
		elseif count > 1 then
			table.insert(warnings, `拠点 {kyoten.id} の目印が {count} 個ある（1個だけ使う）`)
		end
	end
	local extra = {}
	for name in placed do
		if not defined[name] then
			table.insert(extra, name)
		end
	end
	table.sort(extra)
	for _, name in extra do
		table.insert(warnings, `目印の拠点 {name} は構成に無い`)
	end

	local placedPairs: { [string]: number } = {}
	for _, pair in tsunagariPairs do
		local key = Haichi.pairKey(pair.kyotenA, pair.kyotenB)
		placedPairs[key] = (placedPairs[key] or 0) + 1
	end
	local definedPairs: { [string]: boolean } = {}
	for _, tsunagari in haichi.tsunagari do
		local key = Haichi.pairKey(tsunagari.kyotenA, tsunagari.kyotenB)
		definedPairs[key] = true
		local count = placedPairs[key]
		if not count then
			table.insert(warnings, `つながり {key} の目印が無い（拠点の間をまっすぐ結ぶ）`)
		elseif count > 1 then
			table.insert(warnings, `つながり {key} の目印が {count} 個ある（1個だけ使う）`)
		end
	end
	local extraPairs = {}
	for key in placedPairs do
		if not definedPairs[key] then
			table.insert(extraPairs, key)
		end
	end
	table.sort(extraPairs)
	for _, key in extraPairs do
		table.insert(warnings, `目印のつながり {key} は構成に無い`)
	end
	return warnings
end

return Haichi
