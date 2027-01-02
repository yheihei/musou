--!strict
-- 上忍が部隊を率いて、配置で決めた方針（攻略・防衛・救援）に沿って部隊の目的地を決める。
-- 判断は ReplicatedStorage.Shared.Hoshin、間隔と距離は Config.luau の Hoshin 節にある。
--
-- - 動かすのは、配置の構成で方針を決めた部隊（率いる上忍のいない守備の部隊も含む）。
--   補充で作った守備の部隊、秘計や窓口で足した部隊は動かさない。ただし、奇襲した味方軍の伏兵部隊は、FukuheiService が
--   addHoshin で攻略の方針に1回だけ入れ、配置の部隊と同じ判断（孤立・撤退も含む）で動かす（#113 の PM判断 2026-10-21 19:41）。
--   潜んでいる間は入れない
-- - 奇襲した味方軍の伏兵部隊がきっかけの敵将を追う間（setTsuigeki。#113 の PM判断 2026-10-24 00:40）は、方針の判断で目的地を変えない。
--   追う先と交戦は FukuheiService が決める（理由は迎え撃ちの Geigeki）。方針の判断を止めていても止めず、進む一歩が自分の軍を止める
--   落石の岩を横切るなら ButaiService が岩の手前で止める（FukuheiService が追うのをやめる）。追うのをやめたら、前の判断を
--   引き継がずに次の判断から攻略に戻す（それまでの理由は差し替えを外したときと同じ Hoshin.releasedRiyuOf）
-- - 担当の拠点は、配置で部隊が始まる拠点（伏兵部隊は、奇襲した位置に一番近い自分の軍の拠点。Fukuhei.tantoOf）。
--   最後に着いた拠点の無い部隊（拠点の外に置いた伏兵部隊）は、どこかの拠点に着くまで担当の拠点から来たものとして判断に渡す
-- - 戦闘のフェーズの間、Config.luau の Hoshin 節の Interval ごとに判断し直す
-- - 拠点を目指すときは、つながりの経由点をたどって道筋の次の拠点へ向かう（ButaiService.moveToKyoten）。
--   着いたら判断し直して、その次の拠点へ向かう。道のりは部隊の今の位置から測る（拠点の間を進んでいる部隊は、
--   今いる道の両端の拠点へ道に沿って進むか戻ってから、つながりをたどる。最後にいた拠点・向かっている拠点が今いる道の端で
--   なければ、そこへもまっすぐ向かえるものとする。#113 の PM判断 2026-10-21 21:35）。今いる道を探すため、つながりの経由点も
--   判断に渡す。窓口の DumpHoshin の michi・kiten で、今いる道と測り始める拠点までの道のりを見る
-- - 道に沿って進む隊（段の効果 TaiIdo の hashiru と、直行 chokkoSaseru。#682）は、今いる道の両端だけから測り、今いる道の途中から
--   先の経由点をたどる（Hoshin の michizoi・Butai.michizoiOf）。最後に着いた拠点が道の外でも、来た道を戻る時も、まっすぐ
--   向かわない。通り抜ける拠点は、範囲に入った所で着いたことにして次へ続ける。部隊を失った上忍も同じ
-- - 迎え撃つときは、相手の部隊の今の位置へまっすぐ向かう。判断し直すたびに向かう先を相手の位置に合わせる。
--   担当の拠点から離れた（担当の拠点の外で、中心から GeigekiDistance の外の）防衛の部隊は、まっすぐ向かわずに担当の拠点へ道に沿って
--   向かい、範囲に入ってから相手へ向かう（増援の合流で作り直した部隊も配置の部隊も同じ。#102 の PM判断 2026-10-28 09:45 の3。
--   増援を待つ防衛の上忍と同じ道筋）。その間もミニマップの行き先は迎え撃つ相手の部隊にする（ButaiService.setGeigekiAite）
-- - 秘計の落石の岩（#99 の PM判断 2026-10-23 15:45。#129 で上忍に入れた「岩を越えずに向かえる側から測る」を部隊にも使う。
--   #114 の PM判断 2026-10-24 から、岩は両軍の移動を止めるので両軍の部隊）。岩のあるつながりは両軍とも通れない
--   （RakusekiService.tsukoFukaOf。兵站線を切るのは相手の軍だけのまま）。孤立・撤退の判断は、つながりの兵站線で通れない軍
--   （heitansen）と部隊の軍の兵站線を切る岩だけで測る（Hoshin の兵站の見方。#114 の PM判断 2026-10-24 15:45「道を通れない」と
--   「兵站が切れた」を分ける。自軍の落石の岩だけでは孤立・撤退・再接続にせず、行き先は通れる道へ迂回する）。
--   部隊の軍を止める岩があれば、判断に岩を落とした区間と並び（RakusekiService.iwaListOf）と、まっすぐ向かう道筋（道の障壁を
--   置いている間は、範囲の中だけを通るように直した道筋）が岩を横切るかを見る関数を渡す。今いる道に岩があれば道に沿って岩を越えずに
--   向かえる端の拠点から測り（岩を越えた所で岩を落とされた部隊も、岩の向こうの最後にいた拠点へ引き返さない）、岩を横切る迎え撃ちの
--   相手とまっすぐ向かう拠点は選ばない。今いる側から行ける先が無ければその場で待ち、判断の間隔ごとに判断し直す。
--   岩を落としたら（RakusekiService.otoshita。岩が移動を止める軍ごと）、その軍の方針で動く部隊を次の判断を待たずに判断し直す。
--   判断の間は、進む一歩が岩を横切る部隊を ButaiService が止め（#114 の PM判断 2026-10-24 から、目的地を差し替えた部隊・窓口で
--   動かす部隊も止める）、止められた部隊は同じ拠点へ向かう判断でも道筋を決め直す。
--   窓口の DumpHoshin の部隊の iwa で、岩ごとの部隊の位置の、岩の並びの真ん中の線からの距離を見る
-- - 交戦中と、交戦中の敵の手前で待っている間、部隊は動かない（ButaiService）。目的地だけを決めておく。相手の軍の拠点へ攻め込む部隊
--   だけは、交戦の相手がその拠点の中にいる間、中へ進みながら戦う（#644。Butai.semekomuKa）
-- - 道のりはつながりの経由点を含めた長さで測る。その軍が通れないつながり（落石の岩のある区間は両軍とも）は通らない
-- - 外から目的地を差し替えた部隊（override）は、差し替えている間は判断で目的地を変えない（秘計などに使う。
--   挑発は部隊でなく上忍の目的地を差し替える。JoninService.overrideMokutekichi）。外れたら、前の判断を引き継がずに
--   最新の兵站で判断し直す（部隊を失った上忍が挑発で誘い出されたときも同じ）
-- - 首領は動かさない。本陣の範囲にとどまる（JoninService.setPosition）
-- - 総攻撃（setSokogeki。本人の依頼 2026-12-19。きっかけは SokogekiService、決まりは Sokogeki.luau）の間、その軍の首領を除く
--   将の部隊は、判断に渡す入力だけを読み替える（butaiInputOf。配置の方針 entries は書き換えない）。防衛・救援の部隊は攻略として、
--   相手の本陣を優先の攻略目標にして、道のりが一番近い相手の拠点から落としていく。持ち場で待つ部隊は待たずに動く。
--   もとから攻略の部隊（兵器・罠・戦線・突っ込み）の判断は変えない。孤立・撤退は攻略の部隊と同じ決まりで判断する。
--   攻め上がる部隊が次の拠点へくぐる門が閉じていれば、その門を開ける（decideButai。本人 2026-12-19「門も開けて出す」）
-- - 持ち場で待つ部隊（配置の mochiba。#367）は、段の効果 Ugokidasu（ugokidasu。DankaiService）で動き出すまで、判断に持ち場の
--   場所（配置の拠点の中心 + deruZure）を渡す。判断は、配置の方針・兵器・戦線より先に、持ち場にとどまって近づいた相手だけ
--   迎え撃つ（Hoshin.mochibaOf）。部隊を失った上忍の単騎の判断にも渡す。待つ間は壊しに行く兵器を持たない（heikiOf が nil）。
--   動き出した後は渡さず、配置の方針のとおり。待つ部隊（machi）と両方書いた部隊は、出た所を持ち場にし、再起した将とその後に
--   作る隊だけが、効果を待たずに動き出す（saikiUgokidasu。GundanService の再起。その時に残っていた隊は、効果まで持ち場で待つ。
--   #694）。窓口の DumpHoshin の mochiba と、確認用の Ugokidasu <部隊 ID>
-- - 窓口の SetHoshinAI で判断を止められる（確認用）。止めると方針で動く部隊はその場で止まる。
--   方針で動く部隊を窓口で動かすときは OverrideMokutekichi を使う（MoveButai は次の判断で目的地が戻る）
-- - 判断の理由（Hoshin.luau の Riyu）を ButaiService.setRiyu で部隊の Attribute の Riyu に渡す（#102・#119）。
--   差し替えている部隊は Sashikae（軍団の帳簿の再編は Saihen、再編中断は SaihenChudan。再編中断で判断を止めている間は Teishi）、
--   判断を止めている間は Teishi。差し替えを外したら（release）、次の判断までは選び直し（Erabinaoshi。判断を止めていれば
--   その場で止めて Teishi、方針で動かさない部隊は無し。Hoshin.releasedRiyuOf）にして、外した差し替えの理由と目指す拠点を残さない
--   （次の判断の理由は、その判断で実際に動かすときに書く）
-- - 孤立と撤退（#102）。判断に、拠点が本陣か・守備の兵数、部隊の兵数・一つ前に着いた拠点（中にいる攻め先の後方。部隊の最後に
--   着いた拠点が変わるたびに覚える）・前の判断を渡す。攻め先（相手の本陣か通常拠点）の後方を失った敵軍の攻略の部隊は、
--   撤退か突破で動く。その部隊は、元の攻め先の中か後ろの相手との交戦と順番待ちから離し（ButaiService.ridatsu。計算は
--   Hoshin.ridatsuAite。Config.luau の Hoshin 節の RidatsuTime）、行き先へ動いている間は、離れた相手と交戦を始めない間を
--   判断ごとに延ばす（ButaiService.keepRidatsu。元の交戦の相手に捕まり直さず、猶予が切れただけで止まらない。#102 の
--   PM判断 2026-10-21 19:51）。前の相手（帰り道を塞ぐ相手）とは戦う
-- - 撤退か突破で行き先へ動いている間（isTettaiIdo）は、部隊の下忍の個体（EnemyService）と率いる上忍の個体（JoninKotaiService）
--   がプレイヤーを狙わず、部隊について歩く（近くの将と兵も一緒に下がる。被弾はする）。挑発で誘い出されている上忍は除く
--   （挑発の決まりのまま）。経路なしで待つ間、突破の拠点の中で攻める間、帰り道の上で交戦か順番待ちをしている間はふだんどおり。
--   その部隊と上忍（isJoninTettaiIdo。単騎の上忍の isTankiTettaiIdo も）は、拠点の攻める軍にも数えない（KyotenService の
--   setTettaiProvider。時間に比例した減り・攻めている拠点の補充 B・救援が要るか。#134 の PM判断 2026-10-29 13:45）
-- - 部隊を失った上忍（#102）も同じ間隔で判断し（Hoshin.decideJonin）、合流先の拠点へ、つながりの道の経由点に沿って
--   歩かせる（JoninService.walkToKyoten）。理由と合流先の名前は JoninService.setKikanRiyu で上忍の Attribute に渡す
-- - 部隊を率いているが、部隊へ戻る道を自分の軍を止める落石の岩に切られ、迂回路も無い上忍（JoninService.isKirihanashi。#129 の
--   PM判断 2026-10-22 09:45）も、部隊を失った上忍と同じ判断で、今いる側から行ける合流先の拠点へ歩かせるか、その場で防備させる。
--   判断には、道の障壁の計算で求めた、岩を越えずに向かえる拠点（MichiShohekiService.hashi）を渡す（岩の向こうの拠点から測らない）。
--   障壁を置いていなければ、部隊と同じく岩（RakusekiService.iwaListOf）を渡し、道に沿って岩の側から測る（#114）。拠点の外からは
--   次の拠点の中心へまっすぐ歩かせる（routeOf）ので、判断はまっすぐ向かう道筋が岩の並びを横切る拠点から測らない（Hoshin の
--   massugu。#114 の PM判断 2026-10-27 13:51 の4。曲がった道の角の岩の端にかかって、拠点へ歩く判断のまま止まり続けない）。
--   上忍が岩を回る迂回路で通り抜けない拠点（自分の軍でない拠点）は、MichiShohekiService.setTooranaiProvider で渡す
-- - 軍団の帳簿の再編（#181。今は入らない。2026-10-23 00:38 の PM判断で補充の帰還を、2026-10-23 20:00 の PM判断で再起の後の
--   再編をやめた。差し替えの仕組みは窓口と記録の互換のために残す）では、GundanService が目的地を差し替える。再編中は再編先に
--   とどめ（overrideKyoten。理由は Saihen）、
--   再編中断で上忍が部隊を率いていれば、部隊を失った上忍の合流先と同じ選び方（Hoshin.decideJonin を部隊の今の位置から）で
--   選んだ拠点へ、同じ間隔で判断し直しながら道の次の拠点ずつ向かわせる（overrideGouryu。理由は SaihenChudan）。
--   部隊を失った上忍の再編中断では、前の合流先の判断を捨てて選び直させる（forgetJonin。着いた後に危険になってもとどまる
--   決まりで、危険が続いた再編先に残らないように）。帳簿が部隊を外すときは、その部隊 ID の差し替え・判断・着いた拠点を
--   捨てる（forgetButai。同じ部隊 ID で作り直す再編の部隊に、前の部隊の判断や攻め先の後方を引き継がせない）。
--   向かえる再編先が無く待つ間の経路なしの記録には、次の判断と同じ入力の診断（Hoshin.keiroShindan）を渡す（shindanOf）
-- - 相手の制圧で切れた後の再接続（#181 の比べる設定。GundanService が帳簿を使うステージの間だけ setSaisetsuzokuProvider で
--   渡す）を使う間は、再編中断で向かわせる部隊を Hoshin.decideSeiatsuSaisetsuzoku で判断する。相手の制圧で向かえる合流先が無く、
--   率いる兵が残り、つなぎ直す相手の通常拠点があれば、#102 の孤立した攻略の部隊と同じく、その拠点を取り返しに向かうか
--   （理由は Saisetsuzoku）、戦力不足で自分の軍の拠点へ下がって待つ（Kikan・Senryoku）。合流先の判断は帳簿の再編先へ渡し続け
--   （向かえる先が戻るまで待つ）、再接続の判断は saisetsuzokuOf で記録に渡す
-- - 単騎で戦う上忍（#181 の PM判断 2026-10-22 18:42「兵力が尽きた生存将は戦い続ける」。JoninService.tankiOf。軍団の帳簿の状態から
--   GundanService が渡す）は、合流先の判断の代わりに単騎の判断（Hoshin.decideTanki）で歩かせる。突撃（率いる兵も予備兵も無い）は
--   いつも、突破（予備兵はあるが帰る道が無い）は合流先の判断が待つ（向かえる先が無い）間だけ。合流先の判断は今までどおり求めて
--   帳簿の再編先に渡す（突破の上忍は、帰る道が戻ったら合流先へ帰る）。道筋の次の拠点ずつ、つながりの経由点に沿って歩かせ、
--   相手の拠点の先へは進まない。理由（Koryaku・Geigeki・Kyuen・Saisetsuzoku・Toppa・Tettai・Kikan・Dakkai・Shubi・KeiroNashi）と
--   目指す拠点の名前（迎え撃ちは相手の部隊の名前）を
--   上忍の Attribute に渡す。戦うのは JoninService（交戦の距離に入った相手と戦い、戦う間は歩かない）
--   敵軍の単騎の上忍の撤退（#102 の PM判断 2026-10-28 09:45 の2「攻め先に入った後の後方切断で攻撃・追撃を止め、既存規則に従い
--   接続・到達可能な自軍側へ実際に撤退する」）。上忍の最後に着いた拠点と一つ前に着いた拠点を覚え（trackJoninKyoten。部隊を率いる間は
--   部隊の記録を写す）、一つ前の拠点を判断に渡して、部隊と同じく中にいる攻め先の後方を見る。撤退か突破で行き先へ歩く間は、部隊の
--   ridatsuIfNeeded と同じ決まりで、元の攻め先の中か後ろの相手との戦いから離し（ridatsuTanki → JoninService.setTankiRidatsu。
--   離れた相手とはどちらからも戦わないので、データの上で戦うのをやめて歩き出す）、個体はプレイヤーを狙わずに下がる
--   （isTankiTettaiIdo）。前の相手（帰り道を塞ぐ相手）とは戦う。撤退の途中で増援と合流して作り直した部隊は、上忍の一つ前の拠点と
--   撤退の続きを引き継ぐ（trackKyoten）。ワープ・無敵・補充待ちの帰還は足さない。味方軍・首領には広げない（TettaiGun）。
--   窓口の WarpJonin で、着いた拠点と一つ前の拠点を置いて確かめる
-- - 増援（#181 の PM判断 2026-10-23 00:38「補充へ帰らず、増援が将へ駆けつける」）。率いる部隊を失ったが予備兵か合流中の増援がある
--   上忍（JoninService.tankiOf が Zoen）は、補充へ帰らずに、配置の部隊（上忍の軍団 ID と同じ部隊 ID）の方針と担当の拠点のまま、
--   兵数を比べない部隊と同じ判断（Hoshin.decideTanki の mode Zoen）で進軍・交戦を続ける。防衛の上忍の迎え撃ち（Geigeki）は、
--   担当の拠点から離れていれば担当の拠点へ道に沿って、近ければ相手の部隊の今の位置へ歩かせ、救援（Kyuen）は救援が要る拠点へ
--   歩かせる（applyTanki。動きのコードは理由のまま。前は止まって「待機」になった）。将のもとへ走る増援の部隊
--   （ButaiService.zoenOf）は方針で動かさず（目的地と理由は GundanService の ZoenService が決める）、迎え撃つ相手にも数えない。
--   増援の道筋（将から本陣へ戻る道筋と孤立）は zoenMichiOf で、判断と同じ入力（拠点・つながり・上忍の hashi・将の軍を止める落石の
--   岩）から求める。走る増援の道筋が岩を横切るようになったときの迂回路は zoenUkairoOf で、増援と将の両方から岩を越えずに測って
--   求める（#99 の PM判断 2026-10-23 17:45）。迂回路が無いのが岩のためだけかは zoenUkairoIwaDakeOf、将へ向かえない増援が帰る道
--   （本陣へもたどれる一番近い自分の軍の拠点へ）は zoenKikanOf で求める（#114 の PM判断 2026-10-27 11:46 の3。増援は相手の拠点の
--   手前にいても今いる道の両端から測る）

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Butai = require(ReplicatedStorage.Shared.Butai)
local Config = require(ReplicatedStorage.Shared.Config)
local Gun = require(ReplicatedStorage.Shared.Gun)
local Haichi = require(ReplicatedStorage.Shared.Haichi)
local HeitanSetsudan = require(ReplicatedStorage.Shared.HeitanSetsudan)
local HashiOchi = require(ReplicatedStorage.Shared.HashiOchi)
local Hoshin = require(ReplicatedStorage.Shared.Hoshin)
local Moji = require(ReplicatedStorage.Shared.Moji)
local Mon = require(ReplicatedStorage.Shared.Mon)
local MonMae = require(ReplicatedStorage.Shared.MonMae)
local Jonin = require(ReplicatedStorage.Shared.Jonin)
local Kawa = require(ReplicatedStorage.Shared.Kawa)
local Sokogeki = require(ReplicatedStorage.Shared.Sokogeki)
local KaseiJonin = require(ReplicatedStorage.Shared.KaseiJonin)
local Kyoten = require(ReplicatedStorage.Shared.Kyoten)
local Rakuseki = require(ReplicatedStorage.Shared.Rakuseki)
local StagePhase = require(ReplicatedStorage.Shared.StagePhase)
local Stages = require(ReplicatedStorage.Shared.Stages)
local Zoen = require(ReplicatedStorage.Shared.Zoen)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local SentoTomari = require(script.Parent.Parent.SentoTomari)
local ButaiService = require(script.Parent.ButaiService)
local EnemyService = require(script.Parent.EnemyService)
local HeitansenService = require(script.Parent.HeitansenService)
local IkikiService = require(script.Parent.IkikiService)
local JoninKotaiService = require(script.Parent.JoninKotaiService)
local JoninService = require(script.Parent.JoninService)
local KukakuService = require(script.Parent.KukakuService)
local KyotenService = require(script.Parent.KyotenService)
local MichiShohekiService = require(script.Parent.MichiShohekiService)
local MonService = require(script.Parent.MonService)
local RakusekiService = require(script.Parent.RakusekiService)
local StageService = require(script.Parent.StageService)

-- 配置で決めた優先の攻略目標（Haichi.luau の yusen。#117 の PM判断追記 2026-11-10）と、外した理由。外した後は判断に渡さない
-- （Hoshin.luau の「優先の攻略目標」。一度外したら戻さない）。再編や増援の合流で作り直した部隊と、増援で進軍を続ける上忍は、
-- 配置の部隊と同じ表を引くので、どれかの判断で外せばそろって外れる
type Yusen = {
	kyoten: string,
	kaijo: Hoshin.YusenKaijo?,
	-- yusen の拠点にとどまる部隊か（配置の yusenTodomaru。#159 の本人の依頼 2026-11-24）
	todomaru: boolean?,
	-- yusen の拠点へ突っ込む部隊か（配置の tokko。#507）。拠点の範囲に入るまで交戦を待たせる（decideButai）
	tokko: boolean?,
	-- 段の効果 TaiIdo（mukawaseru。#657）で向かわせたか（配置の tokko と分ける。shirizokuKa）
	mukau: boolean?,
	-- 着くまで、体も途中で戦わせず・止まらせずに向かわせるか（chokkoSaseru。#673）。体（将と下忍）は撤退で歩く間と同じに相手を
	-- 狙わず、途中の拠点の攻める軍にも数えない。道が無くて待つ間（先の門が閉じている）は戦う
	chokko: boolean?,
	-- 着いたら放して、この並びを新しい戦線にして攻めさせる（段の効果 TaiIdo の欄 sensen。#669）。省くと着いてとどまる
	tsugi: { string }?,
	-- 放した後、並び tsugi を順に取り切らせるか（段の効果 TaiIdo の欄 torikiru。#709）。放す時に Entry の torikiru へ移す
	torikiru: boolean?,
	-- 行き先の範囲に入るまで、隊と下忍の個体を、率いる将の歩く速さで進めるか（段の効果 TaiIdo の欄 hashiru。#682。hashiruAteru）
	hashiru: boolean?,
}

-- 持ち場で待つ部隊（配置の mochiba。#367）の持ち場と、動き出したか。再編や増援の合流で作り直した部隊と、部隊を失った上忍は、
-- 配置の部隊と同じ表を引くので、動き出させればそろって動き出す
type Mochiba = {
	-- 持ち場（配置の拠点の中心から zure ずれた所。zure が無ければ中心）
	kyoten: string,
	zure: { x: number, z: number }?,
	-- 段の効果 Ugokidasu（HoshinService.ugokidasu）で動き出したか。動き出した後は、判断に持ち場を渡さない（配置の方針のとおり）
	ugoita: boolean,
	-- 動き出した時刻（os.clock。窓口用）
	ugoitaAt: number?,
	-- 待つ間、拠点 kyoten の範囲に入った相手も迎え撃つか（配置の mochibaKyoten。本人 2026-12-16）
	hani: boolean?,
	-- 将が再起したら、将が先に動き出すか（配置の machi と mochiba を両方書いた部隊。#694）
	saikiUgoku: boolean?,
	-- 将が先に動き出した時に残っていた隊の部隊 ID。段の効果で動き出すまで、この隊だけが持ち場で待つ。nil なら、将はまだ
	-- 動き出していない（#694。saikiUgokidasu）
	nokori: { [string]: boolean }?,
}

-- 方針で動かす部隊の、配置で決めた方針と担当の拠点
type Entry = {
	hoshin: Haichi.Hoshin,
	tanto: string,
	yusen: Yusen?,
	-- 戦線の攻める先の並び（配置の sensen。#243）。再編や増援の合流で作り直した部隊と、部隊を失った上忍も同じ並びを使う
	sensen: { string }?,
	-- 戦線の並びの拠点 → 開くまでその拠点を攻めない門（配置の sensenMon。#268）
	sensenMon: { [string]: string }?,
	-- 戦線の攻める先へたどれない間も、待たずに攻めるか（配置の matanai。#704）
	matanai: boolean?,
	-- 戦線の並びを順に取り切る隊か（Hoshin の torikiru。#709）。段の効果 TaiIdo で向かわせ、着いて放した隊だけが持つ
	torikiru: boolean?,
	-- 壊しに行く攻城兵器の ID（配置の heiki。#244）。再編や増援の合流で作り直した部隊も同じ兵器を狙う
	heiki: string?,
	-- 持ち場で待つ部隊の持ち場（配置の mochiba。#367）。書いていない部隊は nil
	mochiba: Mochiba?,
	-- 持ち場を行き来する将の部隊（配置の ikiki。#452）の、配置の部隊 ID（IkikiService で今の行き先を引く）。書いていない部隊は nil
	ikiki: string?,
}

-- 外から差し替えた目的地。拠点か位置のどちらか。untilTime（os.clock）を過ぎたら方針の判断に戻す。
-- riyu は部隊の Attribute の Riyu に書く理由（省くと Sashikae）。gouryu は、部隊を失った上忍の合流先と同じ選び方で選んだ拠点へ
-- 道に沿って向かわせるか（軍団の帳簿の再編中断。#181）
type Override = {
	kyoten: string?,
	position: Butai.Point?,
	untilTime: number?,
	riyu: string?,
	gouryu: boolean?,
	-- 位置へ向かわせる間、部隊の軍を止める落石の岩にかかる道筋を迂回路に替えるか（overridePosition の ukai。#334）
	ukai: boolean?,
	-- どの判断にも譲らない差し替えか（overridePosition の saisaki。窮地で囲まれた将の部隊。#339。Hoshin.sashikaeTsukauKa）
	saisaki: boolean?,
}

local HoshinService = {}

-- 部隊 ID から引く、方針と担当の拠点
local entries: { [string]: Entry } = {}
-- 部隊 ID から引く、外から差し替えた目的地
local overrides: { [string]: Override } = {}
-- 総攻撃をかけている軍（setSokogeki。出撃のたびに空にする）
local sokogekiGun: { [Gun.Gun]: boolean } = {}
-- 部隊 ID から引く、最後の判断（窓口で見る。次の判断に前の判断として渡す）
local decisions: { [string]: Hoshin.Decision } = {}
-- 率いる将の歩く速さで進めている部隊の ID（hashiruAteru。#682。着いた・行き先が替わった時に、当てた部隊だけふだんの速さへ戻す）
local hashiruButai: { [string]: boolean } = {}
-- 部隊 ID から引く、最後に着いた拠点と、その一つ前に着いた拠点（中にいる攻め先の後方）
local lastKyotenOf: { [string]: string } = {}
local prevKyotenOf: { [string]: string } = {}
-- 部隊 ID から引く、撤退の続き（撤退・突破・経路なし）の間に交戦と順番待ちから離れた相手（撤退の続きでなくなるまで覚える）と、
-- 撤退の続きを始めた時刻（os.clock。窓口の確認用）
local tettaiAiteOf: { [string]: { [string]: boolean } } = {}
local tettaiKaishiOf: { [string]: number } = {}
-- 待たずに攻める部隊の ID から引く、途中の交戦の切り上げ（kiriageTsukeru。#704）
local kiriageOf: { [string]: Hoshin.Kiriage } = {}
-- 軍から引く、出撃メンバーが最後に攻めた、閉じた門の先の拠点（MonMae.listOf。#705）
local semeruSaki: { [Gun.Gun]: string } = {}
-- 部隊を失った上忍のキャラクター ID から引く、最後の判断
local joninDecisions: { [string]: Hoshin.JoninDecision } = {}
-- 出撃したステージの拠点 ID から引く、拠点の名前（Haichi.luau の name。無ければ拠点 ID）
local kyotenNames: { [string]: string } = {}
-- 部隊を失った上忍のキャラクター ID から引く、歩いて着く拠点の範囲に入ってからの、前の判断の時の中心までの距離
local walkGapOf: { [string]: number } = {}
-- 部隊 ID から引く、合流先と同じ選び方で向かわせている部隊（overrideGouryu）の最後の判断
local gouryuDecisions: { [string]: Hoshin.JoninDecision } = {}
-- 部隊 ID から引く、合流先と同じ選び方で向かわせている部隊の、相手の制圧で切れた後の再接続の最後の判断（使っていなければ nil）
local saisetsuzokuDecisions: { [string]: Hoshin.Decision } = {}
-- 単騎で戦う上忍のキャラクター ID から引く、最後の単騎の判断（#181 の PM判断 2026-10-22 18:42。窓口で見る。次の判断に渡す）
local tankiDecisions: { [string]: Hoshin.Decision } = {}
-- 上忍のキャラクター ID から引く、最後に着いた拠点と、その一つ前に着いた拠点（単騎の上忍の中にいる攻め先の後方。#102 の PM判断
-- 2026-10-28 09:45 の2。trackJoninKyoten で覚える）
local joninLastKyotenOf: { [string]: string } = {}
local joninPrevKyotenOf: { [string]: string } = {}
-- 単騎の上忍のキャラクター ID から引く、撤退の続き（撤退・突破・経路なし）の間に戦いから離れた相手（撤退の続きでなくなるまで
-- 覚える）と、最後の判断の時に交戦の距離の内の進む向きの前に相手がいて、帰り道の上で戦っているか（#102 の PM判断 2026-10-28
-- 09:45 の2。ridatsuTanki で決める）
local tankiTettaiAiteOf: { [string]: { [string]: boolean } } = {}
local tankiMaeOf: { [string]: boolean } = {}
-- 上忍のキャラクター ID から引く、配置で率いた部隊 ID（上忍の軍団 ID と同じ。増援で進軍を続ける上忍の方針と担当の拠点を引く。#181）
local haichiButaiOf: { [string]: string } = {}
-- 相手の制圧で切れた後の再接続を使うか（軍団の帳簿の比べる設定。GundanService が帳簿を使うステージの間だけ渡す）
local saisetsuzokuProvider: (() -> boolean)? = nil
-- きっかけの敵将を追っている伏兵部隊の ID（FukuheiService が setTsuigeki で渡す。#113 の PM判断 2026-10-24 00:40）
local tsuigekiOf: { [string]: boolean } = {}
local enabled = true
-- 攻城兵器の ID から、その兵器が出て守られている間だけ場所を返す関数（HeikiService が渡す。#244）
local heikiProvider: ((heikiId: string) -> Butai.Point?)? = nil
-- 部隊と今の行き先 → 先に壊しに行く罠の置物の場所（#289。WanaService が渡す）
local wanaProvider: ((butai: Butai.Butai, saki: Butai.Point) -> Butai.Point?)? = nil
-- 今の段の目標で撃破する将のキャラクター ID を返す関数（#274。DankaiService が渡す）。戦線の部隊が、姿を現した将へ向かう
local shoMokuhyoProvider: (() -> { string })? = nil
-- 段の目標の将へ向かう決まりを窓口で切っているか（#274。比べる出撃用。SetShoMokuhyo）
local shoMokuhyoKiru = false
-- 軍 gun の守られている攻城兵器の、手前の拠点 ID → 兵器の場所と名前を返す関数（HeikiService が渡す。#244 の PM判断 2026-12-03
-- 20:15。名前は部隊の詳細の「護衛 → {名前}」に出す。#346）
local heikiMachiProvider: ((gun: Gun.Gun) -> { [string]: Hoshin.Okimono }?)? = nil

-- 相手の制圧で切れた後の再接続を使う関数を渡す（nil で外し、今までどおりその場で待たせる。#181）
function HoshinService.setSaisetsuzokuProvider(provider: (() -> boolean)?)
	saisetsuzokuProvider = provider
	if not provider then
		table.clear(saisetsuzokuDecisions)
	end
end

-- 今、相手の制圧で切れた後の再接続を使うか
local function saisetsuzokuEnabled(): boolean
	local provider = saisetsuzokuProvider
	return provider ~= nil and provider()
end

-- 合流先と同じ選び方で向かわせている部隊の、相手の制圧で切れた後の再接続の最後の判断（Saisetsuzoku・Kikan・Senryoku）。
-- 使っていなければ nil（経路なしの記録に渡す。#181）
function HoshinService.saisetsuzokuOf(butaiId: string): Hoshin.Decision?
	return saisetsuzokuDecisions[butaiId]
end

-- 部隊を失った上忍の最後の判断（合流先の拠点 kyoten と理由 riyu）。判断していなければ nil（軍団の帳簿の再編先。#181）
function HoshinService.joninDecisionOf(joninId: string): Hoshin.JoninDecision?
	return joninDecisions[joninId]
end

-- 部隊を失った上忍の前の合流先の判断を捨て、次の判断で今の様子から選び直させる（軍団の帳簿の再編中断。#181）
function HoshinService.forgetJonin(joninId: string)
	joninDecisions[joninId] = nil
	walkGapOf[joninId] = nil
end

-- 合流先と同じ選び方で向かわせている部隊（overrideGouryu）の最後の判断。判断していないか、向かわせていなければ nil
function HoshinService.gouryuDecisionOf(butaiId: string): Hoshin.JoninDecision?
	return gouryuDecisions[butaiId]
end

-- 部隊を合流先と同じ選び方で向かわせているか（overrideGouryu）
function HoshinService.isGouryu(butaiId: string): boolean
	local override = overrides[butaiId]
	return override ~= nil and override.gouryu == true
end

-- 攻城兵器の場所を返す関数を渡す（#244。nil で外す）。配置の heiki のある攻略の部隊は、関数が場所を返す間、兵器へ向かう
function HoshinService.setShoMokuhyoProvider(provider: (() -> { string })?)
	shoMokuhyoProvider = provider
end

-- 段の目標の将のうち、gun の相手の軍で姿を現している将（#274）。まだ着いていない将・倒れた将・消えた将・潜んでいる伏兵部隊を
-- 率いる将は入れない（伏兵の潜む場所を部隊の動きで見せない）。段の目標の無い間は nil
local function shoMokuhyoOf(gun: Gun.Gun): { Hoshin.ShoMokuhyo }?
	local ids = if shoMokuhyoProvider and not shoMokuhyoKiru then shoMokuhyoProvider() else nil
	if not ids or #ids == 0 then
		return nil
	end
	local result: { Hoshin.ShoMokuhyo } = {}
	for _, id in ids do
		local jonin = JoninService.get(id)
		if
			not jonin
			or jonin.gun == gun
			or Jonin.isDefeated(jonin)
			or JoninService.isKieta(id)
			or JoninService.isTochakuMachi(id)
		then
			continue
		end
		local butai = if jonin.butai then ButaiService.get(jonin.butai) else nil
		if butai and butai.fukuhei then
			continue
		end
		table.insert(result, {
			id = id,
			position = { x = jonin.position.x, z = jonin.position.z },
			butai = if butai and butai.heisu > 0 then butai.id else nil,
			heisu = if butai then math.max(butai.heisu, 0) else 0,
		})
	end
	return result
end

function HoshinService.setHeikiProvider(provider: ((heikiId: string) -> Butai.Point?)?)
	heikiProvider = provider
end

-- 部隊と今の行き先から、その部隊が先に壊しに行く罠の置物の場所を返す関数を渡す（#289。nil で外す。Hoshin.luau の「罠の置物」）
function HoshinService.setWanaProvider(provider: ((butai: Butai.Butai, saki: Butai.Point) -> Butai.Point?)?)
	wanaProvider = provider
end

-- 方針 entry の部隊 butaiId（省くと率いる上忍）が、持ち場で待っているか（配置の mochiba。#367）。将が先に動き出した後（nokori。
-- #694）は、その時に残っていた隊だけが待つ
local function matsuKa(entry: Entry?, butaiId: string?): boolean
	local mochiba = if entry then entry.mochiba else nil
	if not mochiba or mochiba.ugoita then
		return false
	end
	local nokori = mochiba.nokori
	return nokori == nil or (butaiId ~= nil and nokori[butaiId] == true)
end

-- 部隊 butaiId が壊しに行く攻城兵器の ID（配置の heiki。再編で作り直した部隊も引き継ぐ）。無ければ nil。持ち場で待つ部隊
-- （配置の mochiba。#367）は、動き出すまで nil（待つ間は兵器を狙わず、近くにいても兵器の耐久を減らさない）
function HoshinService.heikiOf(butaiId: string): string?
	local entry = entries[butaiId]
	if not entry or matsuKa(entry, butaiId) then
		return nil
	end
	return entry.heiki
end

-- 守られている攻城兵器の、手前の拠点 ID → 兵器の場所を返す関数を渡す（#244 の PM判断 2026-12-03 20:15。nil で外す）。戦線の
-- 攻める先の並び（配置の sensen）のある部隊は、待つ拠点が表にある間、拠点でなく兵器の場所で待つ（Hoshin.luau の「兵器を守る」）
function HoshinService.setHeikiMachiProvider(provider: ((gun: Gun.Gun) -> { [string]: Hoshin.Okimono }?)?)
	heikiMachiProvider = provider
end

-- 部隊 butaiId が今、攻城兵器を護衛しているなら（判断の理由 Goei。#346）、その兵器の場所と名前。護衛していなければ nil
-- （窓口の DumpHeiki が、守りに来る隊の様子に出す）
function HoshinService.goeiOf(butaiId: string): Hoshin.Okimono?
	local decision = decisions[butaiId]
	return if decision and decision.riyu == "Goei" then decision.okimono else nil
end

-- 護衛の判断（理由 Goei。#346）の部隊の交戦を、判断ごとに決め直す（Hoshin.goeiOf。兵器・人物・ステージで分けない）。
-- 兵器のそばに着くまでは、今の交戦を切り上げ（ButaiService.ridatsu。交戦している部隊は動かない）、相手の軍のどの部隊とも
-- 交戦を始めない間を RidatsuTime だけ延ばす（keepRidatsu。判断の間隔ごとに延ばすので、向かう間は切れない）。そばに着いたら
-- 離したままの相手を外し、兵器に近づいた相手とは交戦を始める距離の外でも交戦を始める（startKosen）。護衛をやめた判断
-- （mae が護衛で decision が違う）でも、離したままの相手を外す。兵数・体力は変えない
function HoshinService.goeiTsukeru(butai: Butai.Butai, decision: Hoshin.Decision, mae: Hoshin.Decision?)
	local okimono = decision.okimono
	if decision.riyu ~= "Goei" or not okimono then
		if mae and mae.riyu == "Goei" and ButaiService.ridatsuRemaining(butai.id) then
			ButaiService.keepRidatsu(butai.id, 0, {})
		end
		return
	end
	local kosen: { [string]: boolean } = {}
	for _, aiteId in ButaiService.aiteListOf(butai.id) do
		kosen[aiteId] = true
	end
	local aiteList: { Hoshin.GoeiAite } = {}
	for _, other in ButaiService.list() do
		if
			other.gun ~= butai.gun
			and other.heisu > 0
			and not other.fukuhei
			and not ButaiService.zoenOf(other.id)
			and not ButaiService.kosenMachiOf(other.id)
		then
			table.insert(aiteList, { id = other.id, position = other.position, kosen = kosen[other.id] == true })
		end
	end
	local goei = Hoshin.goeiOf(butai.position, okimono, aiteList)
	if goei.hanareru then
		ButaiService.ridatsu(butai.id, Config.Hoshin.RidatsuTime, goei.hanarete)
	elseif #goei.hanarete > 0 then
		ButaiService.keepRidatsu(butai.id, Config.Hoshin.RidatsuTime, goei.hanarete)
	elseif ButaiService.ridatsuRemaining(butai.id) then
		ButaiService.keepRidatsu(butai.id, 0, {})
	end
	for _, aiteId in goei.hajimeru do
		ButaiService.startKosen(butai.id, aiteId)
	end
end

-- 戦線の並びの拠点のうち、配置の sensenMon の門が今閉じている拠点（#268）。門の無いステージ（isAki が nil）は開いているとみなす
local function sensenTojitaOf(entry: Entry): { [string]: boolean }?
	local sensenMon = entry.sensenMon
	local sensen = entry.sensen
	if not sensenMon and not sensen then
		return nil
	end
	local tojita: { [string]: boolean } = {}
	local aru = false
	for kyoten, mon in sensenMon or {} do
		if MonService.isAki(mon) == false then
			tojita[kyoten] = true
			aru = true
		end
	end
	-- 閉じた拠点（配置の tojiru。本人 2026-12-16）も、開くまで攻めずに並びの手前の拠点で待つ。並びの外の拠点も攻める部隊
	-- （matanai。#704）には、並びに無い閉じた拠点も渡す
	local taisho = table.clone(sensen or {})
	if entry.matanai then
		for _, kyoten in KyotenService.list() do
			table.insert(taisho, kyoten.id)
		end
	end
	for _, kyoten in taisho do
		if KyotenService.isTojita(kyoten) then
			tojita[kyoten] = true
			aru = true
		end
	end
	return if aru then tojita else nil
end

-- 部隊 butaiId の戦線の攻める先の並び（配置の sensen。再編で作り直した部隊も引き継ぐ）。無ければ nil
function HoshinService.sensenOf(butaiId: string): { string }?
	local entry = entries[butaiId]
	return if entry then entry.sensen else nil
end

-- 部隊 fromId の配置の方針と担当の拠点を、部隊 butaiId にも使わせる（軍団の帳簿の再編で作り直した部隊。#181）。
-- fromId が方針で動かす部隊でなければ false
function HoshinService.inheritHoshin(butaiId: string, fromId: string): boolean
	local entry = entries[fromId]
	if not entry then
		return false
	end
	-- 同じ表を使わせる（後から mukawaseru で方針を替えた時に、作り直した部隊にも一度に効く。#657）
	entries[butaiId] = entry
	-- 残っていた隊が尽きた後に同じ部隊 ID で作り直した隊は、先に動き出した将の隊（#694）
	local nokori = if entry.mochiba then entry.mochiba.nokori else nil
	if nokori then
		nokori[butaiId] = nil
	end
	return true
end

-- 判断に渡す担当の拠点。持ち場を行き来する将の部隊（#452）は、行き来している間は今の行き先（防衛の部隊のまま、そこへ戻って守る
-- 判断になる）。ほかは配置の担当の拠点
local function tantoInputOf(entry: Entry): string
	local ikisaki = if entry.ikiki then IkikiService.ikisakiOf(entry.ikiki) else nil
	return ikisaki or entry.tanto
end

-- 部隊 butaiId（省くと率いる上忍）の判断に渡す持ち場の場所（#367。持ち場で待つ部隊が動き出すまでの間だけ。動き出した後と、
-- 配置に書いていない部隊、拠点の目印が読めない間は nil）
local function mochibaInputOf(entry: Entry?, butaiId: string?): Butai.Point?
	local mochiba = if entry then entry.mochiba else nil
	if not mochiba or not matsuKa(entry, butaiId) then
		return nil
	end
	local center = ButaiService.kyotenPosition(mochiba.kyoten)
	if not center then
		return nil
	end
	local zure = mochiba.zure
	return { x = center.x + (if zure then zure.x else 0), z = center.z + (if zure then zure.z else 0) }
end

-- 部隊 butaiId（省くと率いる上忍）の判断に渡す、範囲に入った相手も迎え撃つ拠点（配置の mochibaKyoten。本人 2026-12-16。
-- 持ち場で待つ間だけ。ほかは nil）
local function mochibaKyotenInputOf(entry: Entry?, butaiId: string?): string?
	local mochiba = if entry then entry.mochiba else nil
	if not mochiba or not mochiba.hani or not matsuKa(entry, butaiId) then
		return nil
	end
	return mochiba.kyoten
end

-- 持ち場で待つ部隊 butaiId（配置の mochiba。#367）を動き出させる（段の効果 Ugokidasu。DankaiService）。次の判断から、配置の
-- 方針（攻略・壊しに行く兵器・戦線）で動く。再編や増援の合流で作り直した部隊と、部隊を失った上忍も一緒に動き出す。
-- 持ち場で待つ部隊でないか、もう動き出していれば false（部隊が戦場に残っていなくても、配置にあれば動き出させる）
function HoshinService.ugokidasu(butaiId: string): boolean
	local entry = entries[butaiId]
	local mochiba = if entry then entry.mochiba else nil
	if not mochiba or mochiba.ugoita then
		return false
	end
	mochiba.ugoita = true
	mochiba.ugoitaAt = os.clock()
	-- 持ち場の判断を引き継がずに、次の判断で選び直す
	decisions[butaiId] = nil
	return true
end

-- 部隊 butaiId（配置の部隊 ID）の将が再起した（GundanService）。待つ部隊（machi）で持ち場も書いた部隊の将を、持ち場へ戻らせずに
-- 先に動き出させる（#694。段の途中で出た所は、閉じた門の向こうになっていることがある）。この後に作る隊（合流・再編）も将と動く。
-- 今残っている隊は、段の効果 Ugokidasu まで持ち場で待つ（門の向こうの拠点へ引き始めない）。2 度目の再起からと、ほかの部隊は
-- 何もしない
function HoshinService.saikiUgokidasu(butaiId: string)
	local entry = entries[butaiId]
	local mochiba = if entry then entry.mochiba else nil
	if not mochiba or not mochiba.saikiUgoku or mochiba.ugoita or mochiba.nokori then
		return
	end
	local nokori: { [string]: boolean } = {}
	for id, other in entries do
		if other == entry and ButaiService.get(id) then
			nokori[id] = true
		end
	end
	mochiba.nokori = nokori
end

-- 部隊 butaiId（配置の部隊 ID）の隊を、拠点 kyotenId へ向かわせる（段の効果 TaiIdo。#657）。次の判断から、途中の拠点の持ち主に
-- よらず通り抜けて向かい、範囲に入るまで交戦を待ち、着いたらそこにとどまって戦う（配置の tokko と同じ動き）。持ち場で待つ部隊は
-- 動き出す。再編や増援の合流で作り直した部隊と、部隊を失った上忍も同じ表を引くので、一緒に向かう。目的地の差し替え（窮地で
-- 囲まれた将など）は外さず、外れた時に向かう。sensen を渡すと、着いた時に放し、その並びを新しい戦線にして自力で攻めさせる
-- （#669。tsuitaraHanasu。元の戦線には戻さない。通り過ぎた拠点へ引き返すため）。部隊を失った上忍が自分の軍の拠点へ向かう間は、相手がいても足を止めない
-- （shirizokuKa）。hashiru が true なら、着くまで隊と下忍の個体を、率いる将の歩く速さで進める（#682。hashiruAteru）。torikiru が true
-- なら、放した後は並び sensen を順に取り切る（#709。Hoshin の torikiru。sensen を渡さなければ効かない）。方針で動かす部隊でないか、
-- 拠点が出撃したステージに無ければ false
function HoshinService.mukawaseru(
	butaiId: string,
	kyotenId: string,
	sensen: { string }?,
	hashiru: boolean?,
	torikiru: boolean?
): boolean
	local entry = entries[butaiId]
	if not entry or not KyotenService.get(kyotenId) then
		return false
	end
	entry.hoshin = "Koryaku"
	entry.tanto = kyotenId
	entry.yusen = {
		kyoten = kyotenId,
		kaijo = nil,
		todomaru = true,
		tokko = true,
		mukau = true,
		tsugi = if sensen and #sensen > 0 then sensen else nil,
		torikiru = if torikiru then true else nil,
		hashiru = if hashiru then true else nil,
	}
	-- 前の戦線・壊しに行く兵器・行き来は使わない
	entry.sensen = nil
	entry.sensenMon = nil
	entry.torikiru = nil
	entry.heiki = nil
	entry.ikiki = nil
	local mochiba = entry.mochiba
	if mochiba and not mochiba.ugoita then
		mochiba.ugoita = true
		mochiba.ugoitaAt = os.clock()
	end
	-- 前の判断を引き継がずに、次の判断で選び直す
	for id, other in entries do
		if other == entry then
			decisions[id] = nil
			ButaiService.setShubiNoNa(id, kyotenId)
		end
	end
	return true
end

-- 向かわせた隊（mukawaseru）が行き先の範囲に着いていたら、渡しておいた戦線（tsugi）に替えて放す（#669）。渡していない隊と、
-- まだ着いていない隊には何もしない。再編で作り直した部隊と、部隊を失った上忍も同じ表を引くので、誰か 1 人が着けばそろって放れる
local function tsuitaraHanasu(entry: Entry?, position: Butai.Point)
	local yusen = if entry then entry.yusen else nil
	local tsugi = if yusen then yusen.tsugi else nil
	if not entry or not yusen or not tsugi or not KyotenService.contains(yusen.kyoten, position) then
		return
	end
	entry.yusen = nil
	entry.sensen = tsugi
	entry.torikiru = yusen.torikiru
	for id, other in entries do
		if other == entry then
			decisions[id] = nil
			ButaiService.setKosenMachi(id, false)
		end
	end
end

-- 判断に渡す優先の攻略目標（外した後と、配置に書いていない部隊は nil）
local function yusenInputOf(entry: Entry?): string?
	local yusen = if entry then entry.yusen else nil
	return if yusen and not yusen.kaijo then yusen.kyoten else nil
end

-- 道に沿って進む隊（段の効果 TaiIdo の hashiru と、直行 chokkoSaseru。#682）なら、道の上とみなす離れの上限（Hoshin の michizoi）。
-- ほかの隊は nil（今までどおり）
local function michizoiOf(entry: Entry?): number?
	local yusen = if entry then entry.yusen else nil
	return if yusen and not yusen.kaijo and (yusen.chokko or yusen.hashiru) then Config.Hoshin.MichiHanare else nil
end

-- 判断が優先の攻略目標を外したら、理由を覚えて次の判断から渡さない
local function trackYusen(entry: Entry?, decision: Hoshin.Decision)
	local yusen = if entry then entry.yusen else nil
	if yusen and not yusen.kaijo and decision.yusenKaijo then
		yusen.kaijo = decision.yusenKaijo
	end
end

-- 部隊 butaiId を、方針 hoshin（担当の拠点 tanto）で動かす部隊に加える。次の判断から、配置の部隊と同じ判断（孤立・撤退も
-- 含む）で目的地を決める（奇襲した味方軍の伏兵部隊。#113）。もう方針で動かす部隊なら変えずに false（登録は1回だけ）。
-- 部隊がいないか、担当の拠点が出撃したステージに無ければ false
function HoshinService.addHoshin(butaiId: string, hoshin: Haichi.Hoshin, tanto: string): boolean
	if entries[butaiId] or not ButaiService.get(butaiId) or not KyotenService.get(tanto) then
		return false
	end
	entries[butaiId] = { hoshin = hoshin, tanto = tanto }
	decisions[butaiId] = nil
	return true
end

-- 軍 gun の総攻撃を始める・止める（SokogekiService。決まりは Sokogeki.luau）。次の判断から、その軍の首領を除く将の部隊の
-- 入力を読み替える（butaiInputOf）。前の判断を引き継がずに選び直す。変わったら true
function HoshinService.setSokogeki(gun: Gun.Gun, on: boolean): boolean
	if (sokogekiGun[gun] == true) == on then
		return false
	end
	sokogekiGun[gun] = if on then true else nil
	for _, butai in ButaiService.list() do
		if butai.gun == gun then
			decisions[butai.id] = nil
		end
	end
	return true
end

-- 軍 gun が総攻撃をかけているか
function HoshinService.isSokogeki(gun: Gun.Gun): boolean
	return sokogekiGun[gun] == true
end

-- 部隊の方針。方針で動かさない部隊は nil
function HoshinService.hoshinOf(butaiId: string): Haichi.Hoshin?
	local entry = entries[butaiId]
	return if entry then entry.hoshin else nil
end

-- 部隊が拠点 kyotenId の守備を担当しているか（方針が防衛で、担当の拠点が kyotenId。方針で動かさない部隊は false）。
-- KyotenService が、取り返した拠点の所属の拠点兵を決めるときに見る（#134 の PM判断 2026-10-29 13:45）
function HoshinService.isShubiTanto(butaiId: string, kyotenId: string): boolean
	local entry = entries[butaiId]
	return entry ~= nil and entry.hoshin == "Boei" and entry.tanto == kyotenId
end

-- 方針の判断に渡す拠点の一覧
local function kyotenInputs(): { Hoshin.Kyoten }
	local result = {}
	-- 兵站だけのつながり（配置の heitanTsunagari。#159）は、拠点の隣として渡す（孤立の判断だけが読み、道のりには入らない）
	local heitanTonari: { [string]: { string } } = {}
	local loaded = KyotenService.getHaichi()
	for _, tsunagari in if loaded then loaded.heitanTsunagari else {} do
		for _, pair in { { tsunagari.kyotenA, tsunagari.kyotenB }, { tsunagari.kyotenB, tsunagari.kyotenA } } do
			local list = heitanTonari[pair[1]] or {}
			heitanTonari[pair[1]] = list
			table.insert(list, pair[2])
		end
	end
	for _, kyoten in KyotenService.list() do
		local center = KyotenService.centerOf(kyoten.id)
		if center then
			-- 守備の兵数（孤立した部隊がつなぎ直す拠点を攻めるかを比べる）
			local shubiHeisu = 0
			for _, id in KyotenService.shubiOf(kyoten.id) do
				local shubi = ButaiService.get(id)
				if shubi then
					shubiHeisu += shubi.heisu
				end
			end
			table.insert(result, {
				id = kyoten.id,
				gun = kyoten.gun,
				x = center.x,
				z = center.z,
				taikyuRate = kyoten.taikyu / Kyoten.maxTaikyu(kyoten),
				kogeki = KyotenService.kogekiOf(kyoten.id) > 0,
				honjin = kyoten.honjin,
				shubiHeisu = shubiHeisu,
				heitanTonari = heitanTonari[kyoten.id],
				-- 孤立として扱わないステージ（Stages.luau の koritsuNashi。#212）では、どの拠点も本陣へつながった拠点に数え、
				-- 部隊の孤立も判断しない
				koritsuNashi = if HeitansenService.jojiMenjoKa(kyoten.gun) then true else nil,
			})
		end
	end
	return result
end

-- 方針の判断に渡すつながりの一覧。道のりは両端の拠点の中心と経由点をたどった長さ。経由点も渡す（拠点の外の部隊が今いる道を探す）。
-- 通れない軍は、兵站線で通れない軍（落石なら相手の軍だけ）に、落石の岩のある区間の両軍を足す（RakusekiService.tsukoFukaOf。
-- #114 の PM判断 2026-10-24。見えている岩は両軍の移動を止めるので、岩を横切る道をどちらの軍の経路にも選ばない）。
-- 兵站線で通れない軍（HeitansenService.blockedOf）も heitansen に渡し、孤立・撤退の判断はそれで測る（#114 の PM判断
-- 2026-10-24 15:45「道を通れない」と「兵站が切れた」を分ける。自軍の落石だけでは孤立・撤退にしない）。橋が落ちた後の川（#666）も
-- 同じ形で両軍の道だけを塞ぐ。hashiNashi が true なら、川を塞がない（増援の道筋。zoenMichiOf）。akeru に入れたつながり
-- （Haichi.pairKey）は、どちらの軍も塞がない（閉じた門の手前までの増援の道筋。monmaeMichiOf）
local function tsunagariInputs(hashiNashi: boolean?, akeru: { [string]: boolean }?): { Hoshin.Tsunagari }
	local result = {}
	local loaded = KyotenService.getHaichi()
	if not loaded then
		return result
	end
	for _, tsunagari in loaded.tsunagari do
		local from = KyotenService.centerOf(tsunagari.kyotenA)
		local to = KyotenService.centerOf(tsunagari.kyotenB)
		if not from or not to then
			continue
		end
		local length = 0
		local previous = Vector2.new(from.x, from.z)
		local keiyuten: { Hoshin.Point } = {}
		for _, point in tsunagari.keiyuten do
			local current = Vector2.new(point.X, point.Z)
			length += (current - previous).Magnitude
			previous = current
			table.insert(keiyuten, { x = point.X, z = point.Z })
		end
		length += (Vector2.new(to.x, to.z) - previous).Magnitude
		table.insert(result, {
			kyotenA = tsunagari.kyotenA,
			kyotenB = tsunagari.kyotenB,
			length = length,
			blocked = if akeru and akeru[Haichi.pairKey(tsunagari.kyotenA, tsunagari.kyotenB)]
				then {}
				else RakusekiService.tsukoFukaOf(tsunagari.kyotenA, tsunagari.kyotenB, hashiNashi),
			heitansen = HeitansenService.blockedOf(tsunagari.kyotenA, tsunagari.kyotenB),
			keiyuten = keiyuten,
		})
	end
	return result
end

-- 迎え撃つ候補の部隊（兵数のある部隊。潜んでいる伏兵部隊は見つけられないので入れない。将へ走る増援の部隊（#181）と、交戦を待つ
-- 付いてくる人物の部隊（#159）は交戦しないので入れない）。防衛の部隊の担当の拠点のうち、その中にいる拠点を naka に添える
-- （防衛の部隊は範囲の中の相手だけを迎え撃つ。#644）。持ち場で待つ間に拠点の範囲の相手も迎え撃つ部隊（配置の mochibaKyoten）の
-- 拠点も同じく添える
local function tekiInputs(): { Hoshin.Teki }
	local mamoruKyoten: { [string]: boolean } = {}
	for id, entry in entries do
		if entry.hoshin == "Boei" then
			mamoruKyoten[tantoInputOf(entry)] = true
		end
		local mochibaKyoten = mochibaKyotenInputOf(entry, id)
		if mochibaKyoten then
			mamoruKyoten[mochibaKyoten] = true
		end
	end
	local result = {}
	for _, butai in ButaiService.list() do
		if
			butai.heisu > 0
			and not butai.fukuhei
			and not ButaiService.zoenOf(butai.id)
			and not ButaiService.kosenMachiOf(butai.id)
		then
			local naka: { [string]: boolean }? = nil
			for kyotenId in mamoruKyoten do
				if KyotenService.contains(kyotenId, butai.position) then
					local set = naka or {}
					set[kyotenId] = true
					naka = set
				end
			end
			table.insert(result, { id = butai.id, gun = butai.gun, position = butai.position, naka = naka })
		end
	end
	return result
end

-- 判断に沿って部隊の目的地を決める。同じ先へ向かっている間は決め直さない（経由点をたどり直さない）。
-- ただし、進む一歩が自分の軍を止める落石の岩を横切るので止められた部隊（ButaiService.isIwaTomari）は、同じ拠点へ向かう判断でも
-- 今の位置から道筋を決め直す（#99。岩の手前で止まり続けない）
local function apply(butai: Butai.Butai, decision: Hoshin.Decision)
	local tomatta = ButaiService.isIwaTomari(butai.id)
	if decision.kind == "Kyoten" then
		local target = decision.kyoten :: string
		local next = decision.next
		if next then
			if butai.mokutekiKyoten ~= next or tomatta then
				ButaiService.moveToKyoten(
					butai.id,
					next,
					HoshinService.michizoiKeiyutenOf(butai.id, butai.position, next)
				)
			end
		elseif not KyotenService.contains(target, butai.position) then
			-- 道筋の上では着いているが、拠点の範囲の外にいる
			if butai.mokutekiKyoten ~= target or tomatta then
				ButaiService.moveToKyoten(
					butai.id,
					target,
					HoshinService.michizoiKeiyutenOf(butai.id, butai.position, target)
				)
			end
		elseif butai.mokutekichi then
			ButaiService.setMokutekichi(butai.id, nil)
		end
		-- 担当の拠点から離れた防衛の部隊が担当の拠点へ道に沿って向かう迎え撃ち（理由 Geigeki。#102 の PM判断 2026-10-28 09:45 の3）は、
		-- ミニマップの行き先を迎え撃つ相手の部隊にする（増援を待つ防衛の上忍と同じ「迎撃 → {相手}」。合流の前後で変わらない）
		ButaiService.setGeigekiAite(butai.id, if decision.riyu == "Geigeki" then decision.butai else nil)
	elseif decision.kind == "Butai" then
		-- 迎え撃つ相手の部隊を渡し、ミニマップの行き先に出す
		ButaiService.setMokutekichi(butai.id, decision.position, nil, nil, decision.butai)
	elseif butai.mokutekichi then
		ButaiService.setMokutekichi(butai.id, nil)
	end
end

-- 差し替えた目的地へ向かわせる。期限を過ぎていたら外して false
local function applyOverride(butai: Butai.Butai, override: Override, now: number): boolean
	local untilTime = override.untilTime
	if untilTime and now >= untilTime then
		overrides[butai.id] = nil
		return false
	end
	local kyoten = override.kyoten
	if kyoten then
		if butai.mokutekiKyoten ~= kyoten and not KyotenService.contains(kyoten, butai.position) then
			ButaiService.moveToKyoten(butai.id, kyoten)
		end
	elseif override.position then
		local position = override.position :: Butai.Point
		local mokutekichi = butai.mokutekichi
		if not mokutekichi or mokutekichi.x ~= position.x or mokutekichi.z ~= position.z then
			ButaiService.setMokutekichi(butai.id, position, nil, nil, nil, override.ukai)
		end
	end
	return true
end

-- 再編中断で合流先と同じ選び方で向かわせる部隊（overrideGouryu。#181）を、部隊を失った上忍と同じ形で判断に渡す
-- （applyGouryu と shindanOf が使う。部隊の今の位置・最後に着いた拠点・向かっている拠点・前の判断）
local function gouryuInputOf(butai: Butai.Butai): Hoshin.Jonin
	local kyoten = butai.kyoten
	return {
		id = butai.id,
		gun = butai.gun,
		position = butai.position,
		shuryo = false,
		kyoten = kyoten,
		mokutekiKyoten = butai.mokutekiKyoten,
		atKyoten = kyoten ~= nil and KyotenService.contains(kyoten, butai.position),
		override = false,
		previous = gouryuDecisions[butai.id],
	}
end

-- 部隊を失った上忍（と、部隊へ戻る道を落石の岩に切られた上忍）を判断に渡す形にする（thinkJonin と shindanOf が使う）。
-- 道の障壁の上で自分の軍を止める落石の岩があれば、岩を越えずに向かえる拠点（hashi）も渡す（#129 の PM判断 2026-10-22 09:45）。
-- 障壁を置いていなければ、代わりに岩（iwa。部隊と同じ）を渡す（#114 の PM判断 2026-10-27 11:46 の4。データの歩きが岩の手前で
-- 止まるので、岩の向こうの拠点から測らない）。
-- 部隊へ戻る道を切られた上忍がまだどこにも着いていなければ、今いる拠点の中を最後に着いた拠点とみなす
local function joninInputOf(jonin: Jonin.Jonin): Hoshin.Jonin
	local kyoten = JoninService.kyotenOf(jonin.id)
	if not kyoten and JoninService.isKirihanashi(jonin.id) then
		kyoten = KyotenService.kyotenAt(jonin.position)
	end
	local iwa: { Rakuseki.Fusagi }? = nil
	if not MichiShohekiService.isActive() then
		local list = RakusekiService.iwaListOf(jonin.gun)
		iwa = if #list > 0 then list else nil
	end
	return {
		id = jonin.id,
		gun = jonin.gun,
		position = jonin.position,
		shuryo = jonin.shuryo,
		kyoten = kyoten,
		mokutekiKyoten = JoninService.kikanKyotenOf(jonin.id),
		atKyoten = kyoten ~= nil and KyotenService.contains(kyoten, jonin.position),
		override = JoninService.isOverridden(jonin.id),
		prevKyoten = joninPrevKyotenOf[jonin.id],
		previous = joninDecisions[jonin.id],
		hashi = MichiShohekiService.hashi(jonin.position.x, jonin.position.z, jonin.gun),
		iwa = iwa,
	}
end

-- 合流先の判断で動かす上忍か（部隊を失った上忍と、部隊へ戻る道を落石の岩に切られた上忍）
local function isGouryuJonin(id: string): boolean
	return JoninService.isStranded(id) or JoninService.isKirihanashi(id)
end

-- 再編中断した上忍が率いる部隊（overrideGouryu。#181）を、部隊を失った上忍の合流先（#102）と同じ選び方で選んだ拠点へ、
-- つながりの道に沿って次の拠点ずつ向かわせる。部隊の今の位置から測り、選んだ先は使えるうちは変えない（着いていれば危険でも
-- 変えない。危険が続いたら GundanService が選び直させる）。向かえる先が無ければその場で止める。理由と目指す拠点を部隊に渡す。
-- 相手の制圧で切れた後の再接続を使う間は、相手の制圧で向かえる先が無ければ、再接続の判断（取り返しに向かうか、下がって待つ）で
-- 動かし、理由（Saisetsuzoku・Kikan・Senryoku）と目指す拠点を部隊に渡す（合流先の判断は待つのまま帳簿に渡す）
local function applyGouryu(
	butai: Butai.Butai,
	override: Override,
	kyotenList: { Hoshin.Kyoten },
	tsunagariList: { Hoshin.Tsunagari },
	tekiList: { Hoshin.Teki }
)
	local input = gouryuInputOf(butai)
	local decision: Hoshin.JoninDecision
	local saisetsuzoku: Hoshin.Decision? = nil
	if saisetsuzokuEnabled() then
		local handan = Hoshin.decideSeiatsuSaisetsuzoku(
			input,
			butai.heisu,
			saisetsuzokuDecisions[butai.id],
			kyotenList,
			tsunagariList,
			tekiList
		)
		decision = handan.shindan.decision
		saisetsuzoku = handan.saisetsuzoku
	else
		decision = Hoshin.decideJonin(input, kyotenList, tsunagariList, tekiList)
	end
	gouryuDecisions[butai.id] = decision
	saisetsuzokuDecisions[butai.id] = saisetsuzoku
	if saisetsuzoku then
		apply(butai, saisetsuzoku)
		ButaiService.setRiyu(butai.id, saisetsuzoku.riyu, saisetsuzoku.kyoten)
		return
	end
	if decision.kind == "Kyoten" and decision.kyoten then
		apply(butai, { kind = "Kyoten", kyoten = decision.kyoten, next = decision.next })
	elseif butai.mokutekichi then
		ButaiService.setMokutekichi(butai.id, nil)
	end
	ButaiService.setRiyu(butai.id, override.riyu or "Sashikae", decision.kyoten)
end

-- 部隊の最後に着いた拠点が変わったら、前の拠点を一つ前に着いた拠点（中にいる攻め先の後方）として覚える。
-- 初めて見る部隊が、率いる上忍の最後に着いた拠点にいれば（単騎の上忍が増援の合流で作り直した部隊。#181）、上忍の一つ前に着いた
-- 拠点と、撤退の続きの判断と離れた相手を引き継ぎ、撤退の続きなら上忍が歩いていた先へ向かわせる（#102 の PM判断 2026-10-28 09:45
-- の2。合流しただけで後方を忘れて攻め先へ戻らない。道の途中で向かう拠点が無いと、近い方の端の攻め先からしか測らず、攻め先へ
-- 戻って突破にした）
local function trackKyoten(butai: Butai.Butai)
	local kyoten = butai.kyoten
	local last = lastKyotenOf[butai.id]
	if kyoten and kyoten ~= last then
		if last then
			prevKyotenOf[butai.id] = last
		elseif butai.jonin and joninLastKyotenOf[butai.jonin] == kyoten then
			local joninId = butai.jonin :: string
			prevKyotenOf[butai.id] = joninPrevKyotenOf[joninId]
			local tanki = tankiDecisions[joninId]
			if tanki and tanki.tettai and not decisions[butai.id] then
				decisions[butai.id] = tanki
				tettaiAiteOf[butai.id] = tankiTettaiAiteOf[joninId]
				apply(butai, tanki)
			end
		end
		lastKyotenOf[butai.id] = kyoten
	end
end

-- 撤退か突破で行き先へ動く部隊を、交戦から離し、離れた相手とは撤退の続きの間は交戦を始めないままにする。
-- 交戦の相手（同時にいくつもあればその全部。#89 の PM判断 2026-10-22 18:41。交戦中の敵の手前で待つ順番待ちは無くなった）が、
-- 元の攻め先の範囲の中にいるか進む向きの前にいなければ離れ、その相手と
-- 元の攻め先の中の相手を、前の判断までに離れた相手に足す（Hoshin.ridatsuAite。ButaiService.ridatsu）。前にいる相手
-- （帰り道を塞ぐ相手）とは戦い、順番を待つ（今の交戦はやめさせない）。どちらでも、離れた相手と交戦を始めない間を
-- RidatsuTime だけ延ばす（ButaiService.keepRidatsu。判断の間隔ごとに延ばすので、行き先へ動いている間は切れない）。
-- 突破の拠点の中で攻める間（帰り道を開く戦い）と、経路なしで待つ間は延ばさない。兵数・体力は変えない
local function ridatsuIfNeeded(butai: Butai.Butai, decision: Hoshin.Decision)
	if not decision.next then
		return
	end
	local ahead = butai.keiyuten[1] or butai.mokutekichi
	if not ahead then
		return
	end
	-- 元の攻め先（突破の拠点の中で戦っているなら、それは帰り道を開く戦いなので離れない）
	local semesaki = decision.semesaki
	if semesaki == decision.kyoten then
		semesaki = nil
	end
	local aiteSet: { [string]: boolean } = {}
	for _, aiteId in ButaiService.aiteListOf(butai.id) do
		aiteSet[aiteId] = true
	end
	local kosen: { Hoshin.RidatsuAite } = {}
	local naka: { string } = {}
	for _, other in ButaiService.list() do
		if other.gun == butai.gun or other.fukuhei then
			continue
		end
		local inSemesaki = semesaki ~= nil and KyotenService.contains(semesaki, other.position)
		if aiteSet[other.id] then
			table.insert(kosen, { id = other.id, position = other.position, inSemesaki = inSemesaki })
		elseif inSemesaki then
			table.insert(naka, other.id)
		end
	end
	local result = Hoshin.ridatsuAite(butai.position, ahead, kosen, naka, tettaiAiteOf[butai.id])
	tettaiAiteOf[butai.id] = result.aite
	local aiteList: { string } = {}
	for id in result.aite do
		table.insert(aiteList, id)
	end
	if result.hanareru then
		ButaiService.ridatsu(butai.id, Config.Hoshin.RidatsuTime, aiteList)
	elseif #aiteList > 0 then
		ButaiService.keepRidatsu(butai.id, Config.Hoshin.RidatsuTime, aiteList)
	end
end

-- 部隊が撤退か突破で行き先へ動いている間か（攻め先の後方を失って離脱している間。#102）。判断を止めている間、経路なしで待つ間、
-- 突破の拠点の中で攻める間、帰り道の上で交戦している間（帰り道を塞ぐ相手や、突破の拠点の守備と戦う。Studio の
-- 確認で、突破の拠点の縁で守備と交戦する間も個体がプレイヤーを狙わなかったため）、戦闘のフェーズの外は false。
-- 着くまで途中で戦わない隊（chokkoSaseru。#673）が進んでいる間も true
function HoshinService.isTettaiIdo(butaiId: string): boolean
	local decision = decisions[butaiId]
	return enabled
		and StageService.getPhase() == "Battle"
		and decision ~= nil
		and (decision.tettai == true or HoshinService.chokkoKa(butaiId))
		and decision.next ~= nil
		and ButaiService.aiteOf(butaiId) == nil
end

-- 部隊 butaiId（再編した部隊・配置の部隊 ID のどれでも）が、着くまで途中で戦わない隊（chokkoSaseru。#673）か
function HoshinService.chokkoKa(butaiId: string): boolean
	local entry = entries[butaiId]
	local yusen = if entry then entry.yusen else nil
	return yusen ~= nil and yusen.chokko == true and yusen.kaijo == nil
end

-- 着くまで途中で戦わない隊（chokkoSaseru。#673）の今の行き先の拠点。橋が落ちて替わることがある（kishiNaosu）。そうでない隊は nil
function HoshinService.chokkoSakiOf(butaiId: string): string?
	local entry = entries[butaiId]
	local yusen = if entry then entry.yusen else nil
	return if yusen and yusen.chokko and not yusen.kaijo then yusen.kyoten else nil
end

-- 着くまで途中で戦わない隊（chokkoSaseru。#673）を、着いた隊にする。行き先の拠点にとどまる方針だけを残し、交戦の待ちを解く
function HoshinService.chokkoOwaru(butaiId: string)
	local entry = entries[butaiId]
	local yusen = if entry then entry.yusen else nil
	if not entry or not yusen or not yusen.chokko then
		return
	end
	yusen.chokko = nil
	yusen.tokko = nil
	yusen.mukau = nil
	for id, other in entries do
		if other == entry then
			decisions[id] = nil
			ButaiService.setKosenMachi(id, false)
		end
	end
end

-- 撤退の続きの判断を覚え、撤退の続きでなくなったら、離れた相手と始めた時刻を捨てる
local function trackTettai(butai: Butai.Butai, decision: Hoshin.Decision)
	if decision.tettai then
		if not tettaiKaishiOf[butai.id] then
			tettaiKaishiOf[butai.id] = os.clock()
		end
		ridatsuIfNeeded(butai, decision)
	else
		tettaiAiteOf[butai.id] = nil
		tettaiKaishiOf[butai.id] = nil
	end
end

-- 部隊の撤退の続きの記録（離れた相手と始めた時刻）を捨てる（差し替え・作り直し・窓口の移しで、前の撤退を引き継がない）
local function forgetTettai(butaiId: string)
	tettaiAiteOf[butaiId] = nil
	tettaiKaishiOf[butaiId] = nil
	kiriageOf[butaiId] = nil
end

-- 拠点 hop へ続くつながりを、相手側の拠点からの向きにそろえた並び（Kawa.michi・Butai.michizoiOf に渡す）
local function michiListOf(hop: string): { Kawa.Michi }
	local list: { Kawa.Michi } = {}
	local loaded = KyotenService.getHaichi()
	for _, tsunagari in if loaded then loaded.tsunagari else {} do
		local gyaku = tsunagari.kyotenA == hop
		if not gyaku and tsunagari.kyotenB ~= hop then
			continue
		end
		local start = KyotenService.centerOf(if gyaku then tsunagari.kyotenB else tsunagari.kyotenA)
		if start then
			local keiyuten: { Butai.Point } = {}
			for _, point in tsunagari.keiyuten do
				table.insert(keiyuten, if gyaku then 1 else #keiyuten + 1, { x = point.X, z = point.Z })
			end
			table.insert(list, { start = { x = start.x, z = start.z }, keiyuten = keiyuten })
		end
	end
	return list
end

-- 道に沿って進む隊（michizoiOf。#682）の部隊 butaiId（再編した部隊・配置の部隊 ID のどれでも）が、position から拠点 hop へたどる
-- 経由点（今いる道の途中から先）。道に沿って進む隊でないか、道の上にいなければ nil（今までの道筋で向かう）
function HoshinService.michizoiKeiyutenOf(butaiId: string, position: Butai.Point, hop: string): { Butai.Point }?
	local hanare = michizoiOf(entries[butaiId])
	local center = if hanare then KyotenService.centerOf(hop) else nil
	if not hanare or not center then
		return nil
	end
	return Butai.michizoiOf(michiListOf(hop), { x = center.x, z = center.z }, position, hanare)
end

-- 部隊を失った上忍が拠点 hop へ歩く経由点（最後が hop の中心）。道に沿って進む隊（#682）の上忍は、今いる道の途中からたどる
-- （HoshinService.michizoiKeiyutenOf）。ほかは、最後に着いた拠点の範囲の中にいて、そこと hop が
-- つながりで結ばれていれば、道の経由点をたどる。拠点の外にいれば、まっすぐの道が渡れない川（#658）に掛かる時だけ橋を通る道の
-- 途中からたどり（Kawa.michi）、ほかは hop の中心へまっすぐ向かう（道の障壁を置いていなければ、
-- 判断がまっすぐの道筋が自分の軍を止める落石の岩にかかる拠点を選ばない。Hoshin の massugu。#114）。拠点が無ければ nil
local function routeOf(joninId: string, position: Butai.Point, hop: string): { Butai.Point }?
	local center = KyotenService.centerOf(hop)
	if not center then
		return nil
	end
	local haichiButai = haichiButaiOf[joninId]
	local michizoi = if haichiButai then HoshinService.michizoiKeiyutenOf(haichiButai, position, hop) else nil
	if michizoi then
		table.insert(michizoi, center)
		return michizoi
	end
	local points: { Butai.Point } = {}
	local from = JoninService.kyotenOf(joninId)
	local loaded = KyotenService.getHaichi()
	if from and loaded and KyotenService.contains(from, position) then
		for _, tsunagari in loaded.tsunagari do
			if tsunagari.kyotenA == from and tsunagari.kyotenB == hop then
				for _, point in tsunagari.keiyuten do
					table.insert(points, { x = point.X, z = point.Z })
				end
				break
			elseif tsunagari.kyotenA == hop and tsunagari.kyotenB == from then
				for index = #tsunagari.keiyuten, 1, -1 do
					local point = tsunagari.keiyuten[index]
					table.insert(points, { x = point.X, z = point.Z })
				end
				break
			end
		end
	end
	if #points == 0 then
		local kawa = KukakuService.kawaOf(StageService.getStage())
		if #kawa > 0 then
			points = Kawa.michi(kawa, michiListOf(hop), { x = center.x, z = center.z }, position)
		end
	end
	table.insert(points, center)
	return points
end

-- 部隊を失った上忍を拠点 target へ、道筋の次の拠点 hop（道筋の上で着いていれば nil）ずつ歩かせる。gouryu は合流先の拠点
-- （着いたときに理由を Bobi にする。JoninService.walkToKyoten）。同じ拠点へ歩いている間は道筋をたどり直さない。
-- target の中にとどまっていれば Naka、着く拠点の範囲に入ったのに前の判断から中心へ近づいていない（物に阻まれた個体）ので着いた
-- ことにして、それが target なら Tsuita、ほかは Aruku を返す
local function walkJonin(jonin: Jonin.Jonin, target: string, hop: string?, gouryu: string?): "Naka" | "Tsuita" | "Aruku"
	if not hop and KyotenService.contains(target, jonin.position) then
		-- 着いている（中の着く位置まで歩いている途中なら、そのまま歩き終える）
		return "Naka"
	end
	local step = hop or target
	if JoninService.kikanKyotenOf(jonin.id) ~= step then
		walkGapOf[jonin.id] = nil
		local points = routeOf(jonin.id, jonin.position, step)
		if points then
			JoninService.walkToKyoten(jonin.id, step, points, gouryu)
		end
		return "Aruku"
	end
	local center = KyotenService.centerOf(step)
	if center and KyotenService.contains(step, jonin.position) then
		local gap = Butai.distance(jonin.position, center)
		local before = walkGapOf[jonin.id]
		walkGapOf[jonin.id] = gap
		if before and gap >= before - 1 then
			walkGapOf[jonin.id] = nil
			JoninService.finishKikan(jonin.id)
			if step == target then
				return "Tsuita"
			end
		end
	else
		walkGapOf[jonin.id] = nil
	end
	return "Aruku"
end

-- 部隊を失った上忍の判断に沿って歩かせ、理由と合流先の名前を渡す
local function applyJonin(jonin: Jonin.Jonin, decision: Hoshin.JoninDecision)
	if decision.riyu == "Chohatsu" then
		-- 誘い出されている間は、差し替えた目的地へ歩く（JoninService が理由を Chohatsu にする）
		return
	end
	local target = decision.kyoten
	if decision.kind ~= "Kyoten" or not target then
		JoninService.stopKikan(jonin.id)
		JoninService.setKikanRiyu(jonin.id, decision.riyu, nil)
		return
	end
	local name = kyotenNames[target] or target
	local walked = walkJonin(jonin, target, decision.next, target)
	if walked == "Naka" then
		-- 着いて防備している
		JoninService.setKikanRiyu(jonin.id, decision.riyu, name)
	elseif walked == "Tsuita" then
		JoninService.setKikanRiyu(jonin.id, "Bobi", name)
	else
		JoninService.setKikanRiyu(jonin.id, "Gouryu", name)
	end
end

-- 単騎で戦う上忍（#181 の PM判断 2026-10-22 18:42）の判断（Hoshin.decideTanki）に沿って歩かせ、理由と目指す拠点の名前を渡す。
-- 目指す拠点の中にとどまる間（相手の拠点を攻めている・帰り道を開く拠点で戦っている）も、理由と拠点の名前はそのまま。
-- 増援を待つ防衛の上忍の迎え撃ち（理由 Geigeki。#181 の PM判断 2026-10-23 00:38「合流を待つ将の永久停止…がないこと」）は、
-- 行き先の名前を迎え撃つ相手の部隊の表示名にする（部隊の迎え撃ちと同じ「迎撃 → {相手}」）。担当の拠点の近く（kind Butai）なら
-- 相手の部隊の今の位置へ、判断ごとに歩き直させる（防衛の部隊と同じ。壁は JoninService の歩きが回り込む）。離れていれば（kind
-- Kyoten）担当の拠点へ道に沿って歩かせる。交戦の距離に入ったら JoninService が戦わせる（戦う間は歩かない）
local function applyTanki(jonin: Jonin.Jonin, decision: Hoshin.Decision)
	local aite = if decision.riyu == "Geigeki" then decision.butai else nil
	local aiteName = if aite then ButaiService.displayNameOf(aite) or aite else nil
	local position = decision.position
	if decision.kind == "Butai" and position and decision.kyoten then
		walkGapOf[jonin.id] = nil
		JoninService.walkToKyoten(jonin.id, decision.kyoten, { { x = position.x, z = position.z } }, nil)
		JoninService.setKikanRiyu(jonin.id, decision.riyu, aiteName)
		return
	end
	local target = decision.kyoten
	if decision.kind ~= "Kyoten" or not target then
		JoninService.stopKikan(jonin.id)
		JoninService.setKikanRiyu(jonin.id, decision.riyu, nil)
		return
	end
	if walkJonin(jonin, target, decision.next, nil) == "Naka" then
		-- 目指す拠点の中にいる。前の判断で別の拠点へ歩いていた道筋は止める（中の着く位置へ歩いている途中なら続ける）
		local walking = JoninService.kikanKyotenOf(jonin.id)
		if walking and walking ~= target then
			JoninService.stopKikan(jonin.id)
		end
	end
	JoninService.setKikanRiyu(jonin.id, decision.riyu, aiteName or kyotenNames[target] or target)
end

-- 上忍の最後に着いた拠点が変わったら、前の拠点を一つ前に着いた拠点（単騎の上忍の中にいる攻め先の後方）として覚える（#102 の
-- PM判断 2026-10-28 09:45 の2。部隊の trackKyoten と同じ）。部隊を率いる間は、率いる部隊の記録を写す（攻め先の中で部隊を失った
-- 上忍が、部隊の後方を引き継ぐ）。部隊を失った上忍（と部隊へ戻る道を切られた上忍）は JoninService.kyotenOf（部隊を失ったときは
-- 部隊が最後に着いた拠点、後は歩いて着いた拠点）で見る。首領と倒れた上忍は忘れる（再起した拠点から覚え直す）
local function trackJoninKyoten(jonin: Jonin.Jonin)
	if jonin.shuryo or Jonin.isDefeated(jonin) then
		joninLastKyotenOf[jonin.id] = nil
		joninPrevKyotenOf[jonin.id] = nil
		return
	end
	local butaiId = jonin.butai
	if butaiId and not JoninService.isKirihanashi(jonin.id) then
		local butaiLast = lastKyotenOf[butaiId]
		if butaiLast then
			joninLastKyotenOf[jonin.id] = butaiLast
			joninPrevKyotenOf[jonin.id] = prevKyotenOf[butaiId]
		end
		return
	end
	local kyoten = JoninService.kyotenOf(jonin.id)
	local last = joninLastKyotenOf[jonin.id]
	if kyoten and kyoten ~= last then
		if last then
			joninPrevKyotenOf[jonin.id] = last
		end
		joninLastKyotenOf[jonin.id] = kyoten
	end
end

-- 単騎の上忍の撤退の続きの記録（離れた相手と、帰り道の上で戦っているか）を捨てる
local function forgetTankiTettai(joninId: string)
	tankiTettaiAiteOf[joninId] = nil
	tankiMaeOf[joninId] = nil
end

-- 撤退か突破で行き先へ歩く単騎の上忍を戦いから離し、離れた相手とは撤退の続きの間は戦わないままにする（#102 の PM判断
-- 2026-10-28 09:45 の2「敵軍の単騎将軍も、攻め先に入った後の後方切断で攻撃・追撃を止め、…実際に撤退する」。部隊の ridatsuIfNeeded と
-- 同じ決まり）。今の単騎の相手と、交戦の距離（Kosen 節の StartDistance）の内の、岩と壁に隔てられていない相手の軍の部隊と単騎の
-- 上忍（次の間隔に戦う相手に選びうる相手。部隊の同時の交戦の組にあたる）が、みな元の攻め先の範囲の中にいるか進む向き（歩いている道筋の次の経由点）の前に
-- いなければ離れ、その相手と元の攻め先の中のほかの相手を、前の判断までに離れた相手に足す（Hoshin.ridatsuAite）。前にいる相手
-- （帰り道を塞ぐ相手）が1つでもいれば、離れずに戦う（tankiMaeOf）。どちらでも、離れた相手と戦わない間を RidatsuTime だけ延ばす
-- （JoninService.setTankiRidatsu。判断の間隔ごとに延ばすので、行き先へ歩いている間は切れない）。撤退の続きでなくなったら記録を
-- 捨て、着いた後・経路なしで待つ間・突破の拠点の中で攻める間は延ばさない（RidatsuTime で切れる）。体力・兵数は変えない
local function ridatsuTanki(jonin: Jonin.Jonin, decision: Hoshin.Decision)
	if not decision.tettai then
		forgetTankiTettai(jonin.id)
		return
	end
	tankiMaeOf[jonin.id] = nil
	local ahead = if decision.next then JoninService.kikanTsugiOf(jonin.id) else nil
	if not ahead then
		return
	end
	-- 元の攻め先（突破の拠点の中で戦っているなら、それは帰り道を開く戦いなので離れない）
	local semesaki = decision.semesaki
	if semesaki == decision.kyoten then
		semesaki = nil
	end
	local aiteId = JoninService.tankiAiteOf(jonin.id)
	local reach = Config.Kosen.StartDistance
	-- 単騎の戦いと同じく、間を落石の岩（両軍の岩）か道の障壁の壁が隔てる相手は、戦う相手に選びうる相手に数えない（#114）
	local iwa = table.clone(ButaiService.iwaOf(jonin.gun))
	for _, narabi in ButaiService.iwaOf(Gun.opponentOf(jonin.gun)) do
		table.insert(iwa, narabi)
	end
	local kabe = if MichiShohekiService.isActive() then MichiShohekiService.mitooshi else nil
	local kosen: { Hoshin.RidatsuAite } = {}
	local naka: { string } = {}
	local function add(id: string, position: Butai.Point)
		local inSemesaki = semesaki ~= nil and KyotenService.contains(semesaki, position)
		local erabu = id == aiteId
			or (
				Butai.distance(jonin.position, position) <= reach
				and Rakuseki.saegiriOf(iwa, kabe, jonin.position.x, jonin.position.z, position.x, position.z) == nil
			)
		if erabu then
			table.insert(kosen, { id = id, position = position, inSemesaki = inSemesaki })
		elseif inSemesaki then
			table.insert(naka, id)
		end
	end
	for _, other in ButaiService.list() do
		if other.gun ~= jonin.gun and other.heisu > 0 and not other.fukuhei then
			add(other.id, other.position)
		end
	end
	for _, other in JoninService.list() do
		if other.gun ~= jonin.gun and JoninService.isTanki(other.id) then
			add(other.id, other.position)
		end
	end
	local result = Hoshin.ridatsuAite(jonin.position, ahead, kosen, naka, tankiTettaiAiteOf[jonin.id])
	tankiTettaiAiteOf[jonin.id] = result.aite
	tankiMaeOf[jonin.id] = if #kosen > 0 and not result.hanareru then true else nil
	local aiteList: { string } = {}
	for id in result.aite do
		table.insert(aiteList, id)
	end
	JoninService.setTankiRidatsu(jonin.id, Config.Hoshin.RidatsuTime, aiteList)
end

-- 上忍の最後の単騎の判断が、撤退か突破で行き先へ歩く判断か（判断を止めている間、戦闘のフェーズの外、経路なしで待つ間、突破の
-- 拠点の中で攻める間、帰り道の上で前の相手と戦っていた間は false。単騎かは見ない）
local function tankiTettaiHandanKa(joninId: string): boolean
	local decision = tankiDecisions[joninId]
	return enabled
		and StageService.getPhase() == "Battle"
		and decision ~= nil
		and decision.tettai == true
		and decision.next ~= nil
		and tankiMaeOf[joninId] == nil
end

-- 部隊を失った上忍が、段の効果 TaiIdo（mukawaseru。#657）で自分の軍の拠点へ退く途中か。行き先の範囲に入るまで、撤退で歩く間と
-- 同じに、個体は相手を狙わずに歩き、データの上の単騎の戦いにも加わらない（JoninService.shirizokuKa。隊が範囲に入るまで交戦を
-- 待つのと同じ。近くに敵がいる限り歩かないと、隊の到着の段が済まない）。相手の軍の拠点へ攻め込む間と、挑発・窮地で目的地を
-- 差し替えている間は false。着くまで途中で戦わない将（chokkoSaseru。#673）は、行き先の持ち主によらず、進む道がある間は true
local function shirizokuKa(joninId: string): boolean
	if not enabled or StageService.getPhase() ~= "Battle" or not JoninService.isTanki(joninId) then
		return false
	end
	local butaiId = haichiButaiOf[joninId]
	local entry = if butaiId then entries[butaiId] else nil
	local yusen = if entry then entry.yusen else nil
	if not yusen or not yusen.mukau or yusen.kaijo then
		return false
	end
	local jonin = JoninService.get(joninId)
	local kyoten = KyotenService.get(yusen.kyoten)
	if yusen.chokko then
		local handan = tankiDecisions[joninId]
		return jonin ~= nil
			and handan ~= nil
			and handan.next ~= nil
			and not KyotenService.contains(yusen.kyoten, jonin.position)
	end
	return jonin ~= nil
		and kyoten ~= nil
		and kyoten.gun == jonin.gun
		and not KyotenService.contains(yusen.kyoten, jonin.position)
end

-- 単騎の上忍が撤退か突破で行き先へ歩いている間か（#102 の PM判断 2026-10-28 09:45 の2。部隊の isTettaiIdo にあたる）。判断を止めて
-- いる間、経路なしで待つ間、突破の拠点の中で攻める間、最後の判断の時に進む向きの前の相手と帰り道の上で戦っていた間
-- （ridatsuTanki。判断の間隔ごとに決めるので、個体の戦いとデータの戦いの入れ替わりで間隔ごとに替わらない）、挑発で誘い出されている間、
-- 戦闘のフェーズの外は false。true の間、個体はプレイヤーを狙わずに歩く先へ下がる（JoninKotaiService の setTettaiProvider）
function HoshinService.isTankiTettaiIdo(joninId: string): boolean
	return (tankiTettaiHandanKa(joninId) and JoninService.isTanki(joninId)) or shirizokuKa(joninId)
end

-- 首領が、段の効果 ShuryoIdo の chokko で、着くまで途中で戦わずに歩いている間か（#682。ShuryoIdoService.tochuKa）
local function shuryoTochuKa(joninId: string): boolean
	local tochuKa = JoninService.shuryoTochuKa
	return tochuKa ~= nil and tochuKa(joninId)
end

-- 上忍が撤退か突破で行き先へ歩いている間か（率いる部隊が isTettaiIdo か、単騎の上忍が isTankiTettaiIdo。途中で戦わずに歩いている
-- 首領も。挑発で誘い出されている
-- 間は false）。true の間、個体はプレイヤーを狙わずに下がり（JoninKotaiService の setTettaiProvider）、拠点の攻める軍にも数えない
-- （KyotenService の setTettaiProvider。#134 の PM判断 2026-10-29 13:45）。taoreta なら、倒れたばかりの上忍を倒れる前のように見る
-- （単騎の判断が撤退の続きで行き先へ歩く判断だったか。倒れると単騎でなくなるので。KyotenService が倒す前の攻める軍で救援数を見る）
function HoshinService.isJoninTettaiIdo(joninId: string, taoreta: boolean?): boolean
	if JoninService.isOverridden(joninId) then
		return false
	end
	if shuryoTochuKa(joninId) then
		return true
	end
	local jonin = JoninService.get(joninId)
	local butaiId = if jonin then jonin.butai else nil
	if butaiId ~= nil and HoshinService.isTettaiIdo(butaiId) then
		return true
	end
	if taoreta then
		return tankiTettaiHandanKa(joninId)
	end
	return HoshinService.isTankiTettaiIdo(joninId)
end

-- 上忍 joninId の率いる部隊（部隊を失っていれば、配置で率いた部隊）が、着くまで途中で戦わない隊（chokkoSaseru。#673）か。途中で
-- 戦わずに歩いている首領（#682）も true
function HoshinService.joninChokkoKa(joninId: string): boolean
	if shuryoTochuKa(joninId) then
		return true
	end
	local jonin = JoninService.get(joninId)
	local butaiId = if jonin then jonin.butai or haichiButaiOf[joninId] else nil
	return butaiId ~= nil and HoshinService.chokkoKa(butaiId)
end

-- 道に沿って進む隊（#682）の、部隊を失った上忍が、通り抜ける拠点（目指す拠点でない拠点）の範囲に入ったら、中心まで歩かずに
-- そこへ着いたことにする（隊の decideButai と同じ。中心で次の判断まで止まらない）
local function toorinukeJonin(jonin: Jonin.Jonin)
	local butaiId = haichiButaiOf[jonin.id]
	local entry = if butaiId then entries[butaiId] else nil
	local yusen = if entry and michizoiOf(entry) then entry.yusen else nil
	local step = if yusen and JoninService.isStranded(jonin.id) then JoninService.kikanKyotenOf(jonin.id) else nil
	if yusen and step and step ~= yusen.kyoten and KyotenService.contains(step, jonin.position) then
		JoninService.finishKikan(jonin.id)
	end
end

-- 部隊を失った上忍（と、部隊へ戻る道を落石の岩に切られた上忍。#129）の合流先を決め直す。単騎で戦う上忍（#181）は、突撃なら
-- いつも、突破なら合流先の判断が待つ間だけ、単騎の判断で歩かせる（合流先の判断は帳簿の再編先のために今までどおり残す）
-- dake を渡すと、その上忍だけを決め直す（直行の始まり。chokkoSaseru。#682）
local function thinkJonin(
	kyotenList: { Hoshin.Kyoten },
	tsunagariList: { Hoshin.Tsunagari },
	tekiList: { Hoshin.Teki },
	dake: { [string]: boolean }?
)
	for _, jonin in JoninService.list() do
		if dake and not dake[jonin.id] then
			continue
		end
		toorinukeJonin(jonin)
		trackJoninKyoten(jonin)
		if not isGouryuJonin(jonin.id) then
			joninDecisions[jonin.id] = nil
			tankiDecisions[jonin.id] = nil
			forgetTankiTettai(jonin.id)
			walkGapOf[jonin.id] = nil
			continue
		end
		local input = joninInputOf(jonin)
		local decision = Hoshin.decideJonin(input, kyotenList, tsunagariList, tekiList)
		-- 誘い出されている間は前の判断を消し、外れたら今の位置から最新の兵站で選び直す
		joninDecisions[jonin.id] = if decision.riyu == "Chohatsu" then nil else decision
		local tanki = JoninService.tankiOf(jonin.id)
		-- 前の単騎の判断が、迎え撃つ相手の部隊へ歩く判断だったか（相手の位置への道筋は、拠点へ歩く判断に替わったら捨てる。
		-- 同じ拠点へ歩く道筋とみなして、古い相手の位置へ歩き続けない）
		local before = tankiDecisions[jonin.id]
		local oikake = before ~= nil and before.kind == "Butai"
		if
			decision.riyu ~= "Chohatsu"
			and JoninService.isStranded(jonin.id)
			and (tanki == "Zoen" or tanki == "Totsugeki" or (tanki == "Toppa" and decision.kind ~= "Kyoten"))
		then
			-- 増援で進軍を続ける上忍は、配置で率いた部隊の方針と担当の拠点のまま（#181 の PM判断 2026-10-23 00:38）
			local butaiId = haichiButaiOf[jonin.id]
			local entry = if butaiId then entries[butaiId] else nil
			tsuitaraHanasu(entry, { x = jonin.position.x, z = jonin.position.z })
			-- 敵軍の将を再出撃させないステージ（Stages.luau の tekiSaikiNashi。#159）では、兵も予備兵も尽きた将は突撃に
			-- なる。防衛・救援の将（五の砦の岩爺、七の砦の 3 人）が持ち場を離れて攻めに出ないよう、配置の方針と担当の拠点の
			-- まま判断する（増援で進軍を続ける将と同じ判断。攻略の将は今までどおり突撃）
			local mode = tanki :: string
			if
				mode == "Totsugeki"
				and entry ~= nil
				and entry.hoshin ~= "Koryaku"
				and Stages.tekiSaikiNashiKa(StageService.getStage())
			then
				mode = "Zoen"
			end
			local handan = Hoshin.decideTanki(
				input,
				mode,
				tankiDecisions[jonin.id],
				kyotenList,
				tsunagariList,
				tekiList,
				nil,
				if entry
					then {
						hoshin = entry.hoshin,
						tanto = tantoInputOf(entry),
						yusen = yusenInputOf(entry),
						todomaru = if entry.yusen then entry.yusen.todomaru else nil,
						tokko = if entry.yusen then entry.yusen.tokko else nil,
						sensen = entry.sensen,
						sensenTojita = sensenTojitaOf(entry),
						matanai = entry.matanai,
						torikiru = entry.torikiru,
						mochiba = mochibaInputOf(entry),
						mochibaKyoten = mochibaKyotenInputOf(entry),
						michizoi = michizoiOf(entry),
					}
					else nil
			)
			trackYusen(entry, handan)
			if oikake and handan.kind ~= "Butai" then
				JoninService.stopKikan(jonin.id)
			end
			tankiDecisions[jonin.id] = handan
			applyTanki(jonin, handan)
			-- 撤退か突破で行き先へ歩く間は、元の攻め先の中か後ろの相手との戦いから離れる（歩く道筋を決めた後に、次の経由点で前後を見る）
			ridatsuTanki(jonin, handan)
		else
			if oikake then
				JoninService.stopKikan(jonin.id)
			end
			tankiDecisions[jonin.id] = nil
			forgetTankiTettai(jonin.id)
			applyJonin(jonin, decision)
		end
	end
end

-- 判断を止めている間（窓口の SetHoshinAI false）に、後から部隊を失った上忍と、期限の過ぎた差し替えと、再編中断で選び直す
-- 部隊（overrideGouryu）の理由を Teishi にする
local function markTeishi(now: number)
	for _, jonin in JoninService.list() do
		if isGouryuJonin(jonin.id) and not JoninService.isOverridden(jonin.id) then
			JoninService.stopKikan(jonin.id)
			JoninService.setKikanRiyu(jonin.id, "Teishi", nil)
		end
	end
	for id, override in overrides do
		if override.gouryu then
			-- 再編中断で選び直す部隊も、判断を止めている間は選び直さない
			ButaiService.setRiyu(id, "Teishi")
			continue
		end
		local untilTime = override.untilTime
		if untilTime and now >= untilTime then
			overrides[id] = nil
			if entries[id] then
				ButaiService.setMokutekichi(id, nil)
				ButaiService.setRiyu(id, "Teishi")
			else
				ButaiService.setRiyu(id, nil)
			end
		end
	end
end

-- 部隊が今の位置 (x, z) から to へまっすぐ向かうときの部隊のデータの道筋（道の障壁を置いている間は、ButaiService が
-- setMokutekichi で直すのと同じく、範囲の中だけを通るように直した道筋）が、岩の並びの一覧 list を横切るかを見る関数
-- （Hoshin の部隊の yokogiru。#99）。道の障壁を置いていなければ nil（Hoshin が線分で見る）
local function yokogiruInputOf(x: number, z: number, list: { Rakuseki.Fusagi }): ((to: Hoshin.Point) -> boolean)?
	if not MichiShohekiService.isActive() then
		return nil
	end
	local narabi: { Rakuseki.Narabi } = {}
	for _, item in list do
		table.insert(narabi, item.narabi)
	end
	return function(to: Hoshin.Point): boolean
		local route = MichiShohekiService.route(x, z, { { x = to.x, z = to.z } })
		return Rakuseki.yokogiruMichi(narabi, x, z, route, 0)
	end
end

-- 軍 gun の、戦線の並び sensen の部隊の兵数の合計（#274。段の目標の将の部隊の兵と比べる）
local function sensenHeiOf(gun: Gun.Gun, sensen: { string }): number
	local list: { Hoshin.SensenHei } = {}
	for _, butai in ButaiService.list() do
		local entry = entries[butai.id]
		if entry and entry.sensen then
			table.insert(list, { gun = butai.gun, sensen = entry.sensen, heisu = butai.heisu })
		end
	end
	return Hoshin.sensenHeiOf(list, gun, sensen)
end

-- 待たずに攻める部隊 butai（配置の matanai。#705）が、手前で開くのを待てる閉じた門の並び（MonMae.listOf。判断の中で MonMae.erabu が選ぶ）
local function monMaeInputOf(butai: Butai.Butai, entry: Entry): { MonMae.Mae }?
	if not entry.matanai or not entry.sensen then
		return nil
	end
	local kyotenOf: { [string]: MonMae.Kyoten } = {}
	for _, kyoten in KyotenService.list() do
		local center = KyotenService.centerOf(kyoten.id)
		if center then
			local kogeki = KyotenService.kogekiOf(kyoten.id) > 0
			kyotenOf[kyoten.id] = { gun = kyoten.gun, x = center.x, z = center.z, kogeki = kogeki }
		end
	end
	local tachi: { MonMae.Tai } = {}
	for id, hoka in entries do
		local hokaButai = if hoka.matanai and hoka.sensen then ButaiService.get(id) else nil
		if hokaButai and hokaButai.gun == butai.gun then
			table.insert(tachi, { id = id, sensen = hoka.sensen :: { string } })
		end
	end
	local tai = { id = butai.id, sensen = entry.sensen }
	local list, semeru =
		MonMae.listOf(tai, tachi, butai.gun, kyotenOf, MonService.tojitaOf() :: { any }, semeruSaki[butai.gun])
	if semeru then
		semeruSaki[butai.gun] = semeru
	end
	return list
end

-- 方針で動かす部隊を判断に渡す形にする（think と窓口の DumpHoshin が使う）。最後に着いた拠点の無い部隊（拠点の外に置いて
-- 奇襲した伏兵部隊。#113）は、担当の拠点（奇襲した位置に一番近い自分の軍の拠点）から来たものとして渡す（道のりは今いる道の
-- 両端から測り、担当の拠点へもまっすぐ向かえるものとする）。
-- 部隊の軍を止める落石の岩があれば、岩を落とした区間と並び（iwa）と、まっすぐ向かう道筋が岩を横切るかを見る関数（yokogiru）も
-- 渡す（#99 の PM判断 2026-10-23 15:45。岩を越えずに今いる側から測り、岩の向こうへまっすぐ向かわない。#114 の PM判断 2026-10-24
-- から、岩はどちらの軍も止めるので両軍の部隊に渡す）
local function butaiInputOf(butai: Butai.Butai, entry: Entry): (Hoshin.Butai, boolean)
	local kyoten = butai.kyoten or entry.tanto
	local iwa = RakusekiService.iwaListOf(butai.gun)
	local iwaInput = if #iwa > 0 then iwa else nil
	local input: Hoshin.Butai = {
		id = butai.id,
		gun = butai.gun,
		position = butai.position,
		hoshin = entry.hoshin,
		tanto = tantoInputOf(entry),
		kyoten = kyoten,
		mokutekiKyoten = butai.mokutekiKyoten,
		atKyoten = KyotenService.contains(kyoten, butai.position),
		heisu = butai.heisu,
		prevKyoten = prevKyotenOf[butai.id],
		previous = decisions[butai.id],
		yusen = yusenInputOf(entry),
		todomaru = if entry.yusen then entry.yusen.todomaru else nil,
		tokko = if entry.yusen then entry.yusen.tokko else nil,
		sensen = entry.sensen,
		sensenTojita = sensenTojitaOf(entry),
		matanai = entry.matanai,
		torikiru = entry.torikiru,
		monMae = monMaeInputOf(butai, entry),
		mochiba = mochibaInputOf(entry, butai.id),
		mochibaKyoten = mochibaKyotenInputOf(entry, butai.id),
		heiki = if entry.heiki and heikiProvider then heikiProvider(entry.heiki) else nil,
		heikiMachi = if entry.sensen and heikiMachiProvider then heikiMachiProvider(butai.gun) else nil,
		shoMokuhyo = if entry.sensen then shoMokuhyoOf(butai.gun) else nil,
		sensenHei = if entry.sensen then sensenHeiOf(butai.gun, entry.sensen) else nil,
		iwa = iwaInput,
		yokogiru = if iwaInput then yokogiruInputOf(butai.position.x, butai.position.z, iwaInput) else nil,
		michizoi = michizoiOf(entry),
	}
	-- 総攻撃の間は、首領を除く将の部隊の入力を読み替える（配置の方針は書き換えない。止めれば元の判断へ戻る）。
	-- 2 つ目の返り値は、総攻撃で攻め上がる部隊か
	local semeagaru = false
	if sokogekiGun[butai.gun] then
		local joninId = butai.jonin
		local jonin = if joninId then JoninService.get(joninId) else nil
		if Sokogeki.deruKa(joninId ~= nil, jonin ~= nil and jonin.shuryo) then
			semeagaru = true
			-- 持ち場で待たない
			input.mochiba = nil
			input.mochibaKyoten = nil
			if entry.hoshin ~= "Koryaku" then
				-- 防衛・救援の部隊は攻略として、相手の本陣へたどれる間は本陣を、たどれない間は道のりが一番近い相手の拠点を攻める
				local aite = Gun.opponentOf(butai.gun)
				local honjin: string? = nil
				for _, each in KyotenService.list() do
					if each.honjin and each.gun == aite then
						honjin = each.id
						break
					end
				end
				input.hoshin = "Koryaku"
				input.yusen = honjin
				input.todomaru = nil
				input.tokko = nil
				input.sensen = nil
				input.sensenTojita = nil
				input.heikiMachi = nil
				input.shoMokuhyo = nil
				input.sensenHei = nil
			end
		end
	end
	return input, semeagaru
end

-- 部隊 butaiId の進む速さを、率いる将の今の歩く速さにそろえる（#682）。kotai が true なら、出ている下忍の個体の歩く速さもそろえる
-- （false なら種類の速さ）。部隊のふだんの速さ（Butai 節の Speed）より遅くはしない。将のいない部隊と将が倒れた部隊は、ふだんの
-- 速さに戻して false。戻すのは呼ぶ側（ButaiService.setSpeed に nil）
function HoshinService.hayasaWoSoroeru(butaiId: string, kotai: boolean): boolean
	local butai = ButaiService.get(butaiId)
	local jonin = if butai and butai.jonin then JoninService.get(butai.jonin) else nil
	if not jonin or Jonin.isDefeated(jonin) then
		ButaiService.setSpeed(butaiId, nil)
		return false
	end
	local hayasa = math.max(HeitanSetsudan.kakeruMaeOf(jonin.stats.WalkSpeed, jonin.heitanSetsudan), Config.Butai.Speed)
	return ButaiService.setSpeed(butaiId, hayasa, if kotai then hayasa else nil)
end

-- 待たずに攻める部隊（配置の matanai。#704）が、戦線の判断で行き先へ向かう途中か（行き先が拠点なら範囲の外、将なら離れている
-- 間）。段の効果で向かわせている間（sensen が nil）は false
local function tochuuKa(butai: Butai.Butai, entry: Entry, decision: Hoshin.Decision): boolean
	if not entry.matanai or not entry.sensen then
		return false
	end
	if decision.kind == "Kyoten" then
		local saki = decision.kyoten
		return saki ~= nil and not KyotenService.contains(saki, butai.position)
	end
	-- 部隊を失った将とは部隊の交戦にならないので、交戦を始める距離まで来たら着いたことにする
	local position = decision.position
	return decision.kind == "Butai"
		and position ~= nil
		and Butai.distance(butai.position, position) > Config.Kosen.StartDistance
end

-- 待たずに攻める部隊が、行き先へ向かう途中で、交戦していないか（この間は将の足で走る）
local function semeniHashiruKa(butai: Butai.Butai, entry: Entry, decision: Hoshin.Decision): boolean
	return tochuuKa(butai, entry, decision) and not ButaiService.aiteOf(butai.id)
end

-- 出撃メンバーがみな、位置 position から体の出る距離（Jittaikaken.DisappearRadius）より遠くにいるか
local function memberTooiKa(position: Butai.Point): boolean
	for _, member in StageService.getMembers() do
		local root = member.Character and member.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			local x, z = root.Position.X - position.x, root.Position.Z - position.z
			if math.sqrt(x * x + z * z) <= Config.Jittaikaken.DisappearRadius then
				return false
			end
		end
	end
	return true
end

-- 待たずに攻める部隊（配置の matanai。#704）が、行き先へ向かう途中で組んだ遠くの交戦を切り上げて先へ進む（Hoshin.kiriageOf）。
-- 離れた相手とは、行き先が替わるか着くまで交戦を始めない（判断ごとに RidatsuTime を延ばす）。兵数・体力は変えない。
-- 攻める拠点や将へ向かう時だけでなく、自分の戦線の拠点へ戻る時（Kikan・Shubi）も同じ。撤退と護衛は、それぞれの決まりが離す
local function kiriageTsukeru(butai: Butai.Butai, entry: Entry, decision: Hoshin.Decision)
	local sakiKyoten = if decision.kind == "Kyoten" then decision.kyoten else nil
	local saki = sakiKyoten or decision.sho
	local riyu = decision.riyu
	if
		not saki
		or decision.tettai
		or not (riyu == "Koryaku" or riyu == "Kikan" or riyu == "Shubi")
		or not tochuuKa(butai, entry, decision)
	then
		if kiriageOf[butai.id] then
			kiriageOf[butai.id] = nil
			ButaiService.keepRidatsu(butai.id, 0, {})
		end
		return
	end
	local kosen: { Hoshin.RidatsuAite } = {}
	for _, aiteId in ButaiService.aiteListOf(butai.id) do
		local aite = ButaiService.get(aiteId)
		if aite then
			local naka = if sakiKyoten
				then KyotenService.contains(sakiKyoten, aite.position)
				else aiteId == decision.butai
			table.insert(kosen, { id = aiteId, position = aite.position, inSemesaki = naka })
		end
	end
	local kiriage = Hoshin.kiriageOf(kiriageOf[butai.id], saki, kosen, memberTooiKa(butai.position), os.clock())
	kiriageOf[butai.id] = kiriage
	local aiteList: { string } = {}
	for id in kiriage.aite do
		table.insert(aiteList, id)
	end
	if kiriage.hanareru then
		ButaiService.ridatsu(butai.id, Config.Hoshin.RidatsuTime, aiteList)
	elseif #aiteList > 0 then
		ButaiService.keepRidatsu(butai.id, Config.Hoshin.RidatsuTime, aiteList)
	end
end

-- 段の効果 TaiIdo の hashiru（#682）で向かう部隊と、待たずに攻める部隊（semeniHashiruKa）に、向かう間だけ、率いる将の歩く速さを
-- 当てる。着いた・行き先が替わった・目的地を差し替えられた（entry が nil）・将が倒れた部隊は、当てた部隊だけふだんの速さへ戻す
local function hashiruAteru(butai: Butai.Butai, entry: Entry?, decision: Hoshin.Decision?)
	local yusen = if entry then entry.yusen else nil
	local hashiru = yusen ~= nil
		and yusen.hashiru == true
		and yusen.kaijo == nil
		and not KyotenService.contains(yusen.kyoten, butai.position)
	if entry and decision and semeniHashiruKa(butai, entry, decision) then
		hashiru = true
	end
	if hashiru and HoshinService.hayasaWoSoroeru(butai.id, true) then
		hashiruButai[butai.id] = true
	elseif hashiruButai[butai.id] then
		hashiruButai[butai.id] = nil
		ButaiService.setSpeed(butai.id, nil)
	end
end

-- 方針で動かす部隊 butai の行き先を判断し、目的地と理由を渡す（think と、岩を落としたときの rethinkIwa が使う）
local function decideButai(
	butai: Butai.Butai,
	entry: Entry,
	kyotenList: { Hoshin.Kyoten },
	tsunagariList: { Hoshin.Tsunagari },
	tekiList: { Hoshin.Teki }
)
	tsuitaraHanasu(entry, butai.position)
	-- 道に沿って進む隊（#682）は、通り抜ける拠点の範囲に入ったら、中心まで歩かずにそこへ着いたことにする（次の拠点へ続けて向かう。
	-- 前の拠点を最後に着いた拠点のまま覚えていると、門の閉じた道の上で向かえる端を取り違える）
	local naka = if michizoiOf(entry) then KyotenService.kyotenAt(butai.position) else nil
	if naka and naka ~= butai.kyoten then
		ButaiService.setKyoten(butai.id, naka)
	end
	local input, semeagaru = butaiInputOf(butai, entry)
	local decision = Hoshin.decide(input, kyotenList, tsunagariList, tekiList)
	-- 総攻撃で攻め上がる部隊が、次の拠点へくぐる門が閉じていれば開ける（本人 2026-12-19「門も開けて出す」。門を開いて
	-- 打って出る。開けた門は閉じ直さない）
	local tsugi = if semeagaru and decision.kind == "Kyoten" then decision.next else nil
	if tsugi then
		for _, mon in MonService.tojitaOf() do
			if
				(mon.kyotenA == input.kyoten and mon.kyotenB == tsugi)
				or (mon.kyotenB == input.kyoten and mon.kyotenA == tsugi)
			then
				MonService.akeru(mon.id)
			end
		end
	end
	-- 行き先への道筋が、味方の軍が知っている罠の地域に入るなら、先にその置物を壊しに行く（#289。行き先は次に向かう拠点か位置）
	local provider = wanaProvider
	if provider then
		local sakiKyoten = if decision.kind == "Kyoten" then decision.next or decision.kyoten else nil
		local saki = if sakiKyoten then ButaiService.kyotenPosition(sakiKyoten) else decision.position
		local wana = if saki then provider(butai, saki) else nil
		if wana then
			input.wana = wana
			decision = Hoshin.decide(input, kyotenList, tsunagariList, tekiList)
		end
	end
	trackYusen(entry, decision)
	local mae = decisions[butai.id]
	decisions[butai.id] = decision
	apply(butai, decision)
	-- 目指す先の名前は、拠点を目指す判断は拠点、護衛の判断（#346）は守る兵器の名前（「護衛 → 衝車」）
	local okimono = decision.okimono
	ButaiService.setRiyu(
		butai.id,
		decision.riyu,
		if decision.kind == "Kyoten" then decision.kyoten elseif okimono then okimono.name else nil
	)
	trackTettai(butai, decision)
	HoshinService.goeiTsukeru(butai, decision, mae)
	-- 突っ込む部隊（#507）は、yusen の拠点の範囲に入るまで交戦を待つ（途中の相手と組んで足を止めない。道の上の相手の個体とは
	-- 歩きながら戦う）。入ったら待ちを解き、そこで交戦する
	-- 着くまで途中で戦わない隊（chokko。#673）は、道が無くて待つ間（先の門が閉じている。next が無い）は待ちを解いて、その場で戦う
	local yusen = entry.yusen
	if yusen and yusen.tokko then
		local machi = not KyotenService.contains(yusen.kyoten, butai.position)
		if yusen.chokko and decision.next == nil then
			machi = false
		end
		ButaiService.setKosenMachi(butai.id, machi)
	end
	kiriageTsukeru(butai, entry, decision)
	hashiruAteru(butai, entry, decision)
end

-- 方針で動かす部隊の目的地と、部隊を失った上忍の合流先を決め直す
local function think()
	if StageService.getPhase() ~= "Battle" then
		return
	end
	-- 見せ場で戦場を止めている間（#680）は判断しない。判断を止める窓口（enabled）の枝には入れない（理由を書き換え、差し替えを外す）
	if SentoTomari.chuKa() then
		return
	end
	if not enabled then
		markTeishi(os.clock())
		return
	end
	local kyotenList = kyotenInputs()
	local tsunagariList = tsunagariInputs()
	local tekiList = tekiInputs()
	local now = os.clock()
	for _, butai in ButaiService.list() do
		if ButaiService.zoenOf(butai.id) then
			-- 将へ走る増援の部隊（#181）は、ZoenService が目的地と理由を決める
			continue
		end
		trackKyoten(butai)
		if tsuigekiOf[butai.id] then
			-- きっかけの敵将を追っている伏兵部隊（#113）は、FukuheiService が追う先と理由を決める
			continue
		end
		local override = overrides[butai.id]
		if override then
			-- 目的地を差し替えている間（窮地で囲まれた将など）は、将の歩く速さで進めない（外れた時の判断でまた当てる。#682）
			hashiruAteru(butai, nil)
		end
		if override and override.gouryu then
			applyGouryu(butai, override, kyotenList, tsunagariList, tekiList)
			decisions[butai.id] = nil
			forgetTettai(butai.id)
			continue
		end
		local entry = entries[butai.id]
		-- 位置の差し替え（倒せない強敵の足止めなど）より先にする判断（護衛。Hoshin.SASHIKAE_YORI_SAKI。#346）の部隊は、
		-- 差し替えを使わずに方針の判断で動かす（差し替えは外さない。護衛が終わった時に残っていれば、差し替えへ戻る）
		-- どの判断にも譲らない差し替え（窮地で囲まれた将の部隊。#339）は、護衛の判断も受けない（Hoshin.sashikaeTsukauKa）
		if
			override
			and override.position
			and entry
			and not Hoshin.sashikaeTsukauKa(
				override.saisaki == true,
				not override.saisaki
					and Hoshin.sashikaeYoriSakiOf(butaiInputOf(butai, entry), kyotenList, tsunagariList, tekiList)
						~= nil
			)
		then
			decideButai(butai, entry, kyotenList, tsunagariList, tekiList)
			continue
		end
		if override and applyOverride(butai, override, now) then
			ButaiService.setRiyu(butai.id, override.riyu or "Sashikae", override.kyoten)
			-- 差し替えが外れたら、前の判断を引き継がずに最新の兵站で判断し直す
			decisions[butai.id] = nil
			forgetTettai(butai.id)
			-- 突っ込む部隊（tokko）を足止めしている間（窮地で囲まれた将など）は、交戦の待ちを解く（待ちのままだと、囲んだ
			-- 伏兵と戦わない。#657）。差し替えが外れたら、次の判断（decideButai）でまた待たせる
			if entry and entry.yusen and entry.yusen.tokko then
				ButaiService.setKosenMachi(butai.id, false)
			end
			continue
		end
		if not entry then
			-- 方針で動かさない部隊（守備の補充・秘計・窓口で足した部隊）は、差し替えが外れたら理由を外す
			ButaiService.setRiyu(butai.id, nil)
			continue
		end
		decideButai(butai, entry, kyotenList, tsunagariList, tekiList)
	end
	thinkJonin(kyotenList, tsunagariList, tekiList)
end

-- 岩を落として軍 gun の移動を止めたら（RakusekiService.otoshita。岩は両軍を止めるので、軍ごとに呼ばれる）、その軍の方針で動く
-- 部隊（目的地を差し替えた部隊と将へ走る増援の部隊と、
-- きっかけの敵将を追っている伏兵部隊を除く）の行き先を、次の判断を待たずに決め直す（#99 の PM判断 2026-10-23 15:45。岩を越えた所で
-- 岩を落とされた部隊が、前の道筋のまま岩の向こうへ戻らない）。部隊を失った上忍は次の判断のまま（歩く道筋の決め直しは上忍の歩きが岩を見て行う。#129）
local function rethinkIwa(gun: Gun.Gun)
	if StageService.getPhase() ~= "Battle" or not enabled then
		return
	end
	local kyotenList = kyotenInputs()
	local tsunagariList = tsunagariInputs()
	local tekiList = tekiInputs()
	for _, butai in ButaiService.list() do
		local entry = entries[butai.id]
		local override = overrides[butai.id]
		if butai.gun == gun and override and override.ukai and override.position then
			-- 岩を迂回させる差し替え（#334）は、落ちた岩を除いた道筋をすぐ引き直す（前の道筋のまま岩の手前で止まらない）
			ButaiService.setMokutekichi(butai.id, override.position, nil, nil, nil, true)
			continue
		end
		if
			butai.gun ~= gun
			or not entry
			or overrides[butai.id]
			or ButaiService.zoenOf(butai.id)
			or tsuigekiOf[butai.id]
		then
			continue
		end
		trackKyoten(butai)
		decideButai(butai, entry, kyotenList, tsunagariList, tekiList)
	end
end

-- 部隊 butaiId（配置の部隊 ID）の隊を、拠点 kyotenId の範囲に入るまで、途中で戦わせず・止まらせずに向かわせる（#673。
-- ChokkoService が使う）。進み方は mukawaseru（途中の拠点を通り抜け、着くまで交戦を待つ）と同じで、ほかに体も相手を狙わずに歩き
-- （isTettaiIdo・shirizokuKa）、次の判断を待たずに今すぐ向かう。再編した部隊と、兵が尽きて 1 人になった将も同じ表を引くので、
-- 続けて向かう。着いたかを見て終わらせるのは呼ぶ側（chokkoOwaru）。方針で動かす部隊でないか、拠点が無ければ false
function HoshinService.chokkoSaseru(butaiId: string, kyotenId: string): boolean
	local entry = entries[butaiId]
	if not entry or not HoshinService.mukawaseru(butaiId, kyotenId) then
		return false
	end
	local yusen = entry.yusen
	if yusen then
		yusen.chokko = true
	end
	local hitori: { [string]: boolean } = {}
	for joninId, haichiButai in haichiButaiOf do
		if entries[haichiButai] == entry then
			tankiDecisions[joninId] = nil
			hitori[joninId] = true
		end
	end
	if StageService.getPhase() ~= "Battle" or not enabled then
		return true
	end
	local kyotenList = kyotenInputs()
	local tsunagariList = tsunagariInputs()
	local tekiList = tekiInputs()
	for _, butai in ButaiService.list() do
		if
			entries[butai.id] == entry
			and not overrides[butai.id]
			and not ButaiService.zoenOf(butai.id)
			and not tsuigekiOf[butai.id]
		then
			trackKyoten(butai)
			-- 同じ拠点へ向かっていた前の道筋（まっすぐ向かっていた途中など）は捨て、今いる道の途中からたどり直す
			ButaiService.setMokutekichi(butai.id, nil)
			decideButai(butai, entry, kyotenList, tsunagariList, tekiList)
		end
	end
	-- 兵が尽きて 1 人になった将も、次の判断を待たずに向かう（待つ間は途中の相手と戦ってしまう。#682）
	thinkJonin(kyotenList, tsunagariList, tekiList, hitori)
	return true
end

-- 部隊 butaiId を point へ移し、拠点 kyotenId に着いたことにする（橋が落ちた時に岸の隊を移す。#666）。交戦をやめさせ、前の判断と
-- 撤退の続きを捨てる。方針はそのまま。部隊がいなければ false
function HoshinService.utsusu(butaiId: string, point: Butai.Point, kyotenId: string): boolean
	if not ButaiService.utsusu(butaiId, point, kyotenId) then
		return false
	end
	lastKyotenOf[butaiId] = kyotenId
	prevKyotenOf[butaiId] = nil
	decisions[butaiId] = nil
	forgetTettai(butaiId)
	return true
end

-- 部隊を失った上忍 joninId が、今の位置のまま拠点 kyotenId に着いたことにする（#666）。歩くのを止め、単騎の判断と離れた相手を
-- 捨てる。部隊を失った上忍でなければ false
function HoshinService.tsuitaKotoNi(joninId: string, kyotenId: string): boolean
	local jonin = JoninService.get(joninId)
	if not jonin or not JoninService.isStranded(joninId) then
		return false
	end
	JoninService.stopKikan(joninId)
	JoninService.walkToKyoten(joninId, kyotenId, { jonin.position }, nil)
	JoninService.finishKikan(joninId)
	joninLastKyotenOf[joninId] = kyotenId
	joninPrevKyotenOf[joninId] = nil
	tankiDecisions[joninId] = nil
	walkGapOf[joninId] = nil
	forgetTankiTettai(joninId)
	JoninService.setTankiRidatsu(joninId, 0, {})
	return true
end

-- 橋が落ちた後（#666）、川の向こうの拠点を最後に着いた拠点として覚えている部隊と上忍を、同じ岸の一番近い拠点（自分の軍の物を
-- 先に見る）に着いたことにし、川の向こうへ向かう判断と目的地を捨てる。段の効果 TaiIdo で川の向こうへ向かわせていた隊
-- （mukawaseru）は、行き先を同じ岸の一番近い拠点に替える。位置は変えない。直した部隊と上忍の ID を返す
function HoshinService.kishiNaosu(): { string }
	local kawa = KukakuService.kawaOf(StageService.getStage())
	local function mukouKa(position: Butai.Point, kyotenId: string?): boolean
		local center = if kyotenId then KyotenService.centerOf(kyotenId) else nil
		return center ~= nil and Kawa.kakaru(kawa, position, { x = center.x, z = center.z })
	end
	local function chikaiOf(gun: Gun.Gun, position: Butai.Point): string?
		local best: string? = nil
		local bestKyori = math.huge
		for _, jigun in { true, false } do
			for _, kyoten in KyotenService.list() do
				local center = KyotenService.centerOf(kyoten.id)
				if center and (kyoten.gun == gun) == jigun and not mukouKa(position, kyoten.id) then
					local kyori = Butai.distance(position, { x = center.x, z = center.z })
					if kyori < bestKyori then
						best, bestKyori = kyoten.id, kyori
					end
				end
			end
			if best then
				return best
			end
		end
		return nil
	end
	local function mukauNaosu(entry: Entry?, gun: Gun.Gun, position: Butai.Point)
		local yusen = if entry then entry.yusen else nil
		if entry and yusen and yusen.mukau and mukouKa(position, yusen.kyoten) then
			local kyoten = chikaiOf(gun, position)
			if kyoten then
				yusen.kyoten = kyoten
				entry.tanto = kyoten
			end
		end
	end
	local naoshita: { string } = {}
	for _, butai in ButaiService.list() do
		local id = butai.id
		mukauNaosu(entries[id], butai.gun, butai.position)
		if mukouKa(butai.position, prevKyotenOf[id]) then
			prevKyotenOf[id] = nil
		end
		local kyoten = if mukouKa(butai.position, butai.kyoten) then chikaiOf(butai.gun, butai.position) else nil
		if kyoten then
			ButaiService.setKyoten(id, kyoten)
			lastKyotenOf[id] = kyoten
			table.insert(naoshita, id)
		end
		local saki = butai.mokutekichi
		if kyoten or (saki and Kawa.kakaru(kawa, butai.position, saki)) then
			decisions[id] = nil
			forgetTettai(id)
			-- 差し替えの行き先と増援の道筋は、それぞれを決めた所が引き直す
			if entries[id] and not overrides[id] and not ButaiService.zoenOf(id) then
				ButaiService.setMokutekichi(id, nil)
			end
		end
	end
	for _, jonin in JoninService.list() do
		local haichiButai = haichiButaiOf[jonin.id]
		if haichiButai and JoninService.isStranded(jonin.id) then
			mukauNaosu(entries[haichiButai], jonin.gun, jonin.position)
		end
		if
			mukouKa(jonin.position, JoninService.kyotenOf(jonin.id))
			or mukouKa(jonin.position, JoninService.kikanKyotenOf(jonin.id))
		then
			local kyoten = chikaiOf(jonin.gun, jonin.position)
			if kyoten and HoshinService.tsuitaKotoNi(jonin.id, kyoten) then
				table.insert(naoshita, jonin.id)
			end
		end
	end
	return naoshita
end

-- 軍 gun を止める落石の岩（iwa）と、(x, z) からまっすぐ向かう道筋が岩を横切るかを見る関数（yokogiru）。岩が無ければ nil, nil
-- （増援の道筋と走る増援の迂回路の入力。方針で動く部隊の butaiInputOf と同じ。#99）。hashiNashi が true なら、橋が落ちた後の川
-- （#666）を入れない
local function iwaInputOf(
	gun: Gun.Gun,
	x: number,
	z: number,
	hashiNashi: boolean?
): ({ Rakuseki.Fusagi }?, ((to: Hoshin.Point) -> boolean)?)
	local iwa = RakusekiService.iwaListOf(gun, hashiNashi)
	if #iwa == 0 then
		return nil, nil
	end
	return iwa, yokogiruInputOf(x, z, iwa)
end

-- 増援の道筋と走る増援の迂回路の、将の側の入力。上忍 joninId が部隊 butaiId を率いていれば部隊の位置・最後に着いた拠点・向かっている
-- 拠点、率いていなければ上忍の位置（部隊を失った上忍の判断と同じ入力。岩を越えずに向かえる拠点 hashi も）。どちらも、将の軍を止める
-- 落石の岩（iwa・yokogiru）を渡す（#99 の PM判断 2026-10-23 17:45。今いる道に岩があれば岩を越えずに向かえる端の拠点から測る）。
-- 上忍も部隊もいなければ nil。hashiNashi が true なら、橋が落ちた後の川（#666）を渡さない
local function shoWalkerOf(joninId: string, butaiId: string?, hashiNashi: boolean?): Hoshin.Butai?
	local butai = if butaiId then ButaiService.get(butaiId) else nil
	if butai then
		local kyoten = butai.kyoten
		local iwa, yokogiru = iwaInputOf(butai.gun, butai.position.x, butai.position.z, hashiNashi)
		return {
			id = butai.id,
			gun = butai.gun,
			position = butai.position,
			hoshin = "Koryaku",
			tanto = kyoten or "",
			kyoten = kyoten,
			mokutekiKyoten = butai.mokutekiKyoten,
			atKyoten = kyoten ~= nil and KyotenService.contains(kyoten, butai.position),
			heisu = nil,
			prevKyoten = nil,
			previous = nil,
			iwa = iwa,
			yokogiru = yokogiru,
		}
	end
	local jonin = JoninService.get(joninId)
	if not jonin then
		return nil
	end
	local input = joninInputOf(jonin)
	local iwa, yokogiru = iwaInputOf(jonin.gun, jonin.position.x, jonin.position.z, hashiNashi)
	return {
		id = jonin.id,
		gun = jonin.gun,
		position = jonin.position,
		hoshin = "Koryaku",
		tanto = input.kyoten or "",
		kyoten = input.kyoten,
		mokutekiKyoten = input.mokutekiKyoten,
		atKyoten = input.atKyoten,
		heisu = nil,
		prevKyoten = nil,
		previous = nil,
		hashi = input.hashi,
		iwa = iwa,
		yokogiru = yokogiru,
	}
end

-- 閉じた門の手前までの増援の道筋（#694）。門が開いているものとして道筋を求め、門の壁の線の手前で切る（兵は将と同じ側に出る）。
-- 使うのは配置に zoenMae を書いた門だけで、そういう閉じた門が無いか、道筋が無ければ nil
local function monmaeMichiOf(walker: Hoshin.Butai, kyori: number): Hoshin.ZoenMichi?
	local akeru: { [string]: boolean } = {}
	local kabe: { Mon.Kabe } = {}
	for _, mon in MonService.zoenMaeOf(walker.gun) do
		akeru[Haichi.pairKey(mon.kyotenA, mon.kyotenB)] = true
		table.insert(kabe, mon.kabe)
	end
	if #kabe == 0 then
		return nil
	end
	local michi = Hoshin.zoenMichi(walker, kyotenInputs(), tsunagariInputs(nil, akeru), kyori, true)
	if not michi then
		return nil
	end
	return { kyoten = michi.kyoten, points = Mon.michiTemae(kabe, michi.points, Config.Zoen.MonYohaku) }
end

-- 増援の道筋（#181 の PM判断 2026-10-23 00:38。Hoshin.zoenMichi）。将の側の入力（shoWalkerOf。率いる部隊があれば部隊、無ければ上忍）
-- から、相手の拠点を通らずに本陣へ戻る道筋を求める。将の今いる道に、将の軍を止める落石の岩があれば、岩を越えずに向かえる側から
-- 測る（#99 の PM判断 2026-10-23 17:45。増援を岩の向こうに出さない）。kyori は増援を出す道のりの目安。koritsuMinai を渡すと、
-- 孤立として扱わないステージでは本陣へたどれなくても道筋を返す（#536。増援を出す時だけ渡す）。孤立（本陣へたどれない）か、
-- 上忍も部隊もいないか、戦闘のフェーズでなければ nil。橋が落ちた後（#666）は、橋を渡って戻る道筋を川の手前で切る（兵站は
-- つながっているので増援は止めず、将と同じ岸に出す）。koritsuMinai を渡した時に、閉じた門と相手の拠点に囲まれて増援を出す所が
-- 無ければ、配置に zoenMae を書いた門の手前までの道筋を返す（#694。monmaeMichiOf）
function HoshinService.zoenMichiOf(
	joninId: string,
	butaiId: string?,
	kyori: number,
	koritsuMinai: boolean?
): Hoshin.ZoenMichi?
	if StageService.getPhase() ~= "Battle" then
		return nil
	end
	local ochita = KukakuService.hashiOchitaKa(StageService.getStage())
	local walker = shoWalkerOf(joninId, butaiId, ochita)
	if not walker then
		return nil
	end
	local michi = Hoshin.zoenMichi(walker, kyotenInputs(), tsunagariInputs(ochita), kyori, koritsuMinai)
	if koritsuMinai and not (michi and Zoen.shutsugenOf(michi.points)) then
		michi = monmaeMichiOf(walker, kyori) or michi
	end
	if not ochita or not michi then
		return michi
	end
	local kawa = KukakuService.kawaOf(StageService.getStage())
	local kiri = Kawa.temae(kawa, michi.points, Config.HashiOchi.KishiYohaku)
	if HashiOchi.nagasaOf(kiri) >= math.min(kyori, HashiOchi.nagasaOf(michi.points)) then
		return { kyoten = michi.kyoten, points = kiri }
	end
	-- 将が岸の近くにいて、切った道筋では出す所が近すぎる。同じ岸の自分の軍の拠点への道筋と比べて、長い方にする
	local kishi = shoWalkerOf(joninId, butaiId) :: Hoshin.Butai
	local kyotenList = kyotenInputs()
	for _, kyoten in kyotenList do
		kyoten.koritsuNashi = if kyoten.gun == kishi.gun then true else kyoten.koritsuNashi
	end
	local hoka = Hoshin.zoenMichi(kishi, kyotenList, tsunagariInputs(), kyori, true)
	if hoka and HashiOchi.nagasaOf(hoka.points) > HashiOchi.nagasaOf(kiri) then
		return hoka
	end
	return { kyoten = michi.kyoten, points = kiri }
end

-- 増援の道筋（zoenMichiOf）が無いとき、それが孤立でなく、落石の岩（自軍が落とした岩も）で道が塞がれているだけか（Hoshin.zoenIwaDake。
-- #114 の PM判断 2026-10-24 15:45。兵站線では本陣へつながっている）。上忍も部隊もいないか、戦闘のフェーズでなければ false
function HoshinService.zoenIwaDakeOf(joninId: string, butaiId: string?): boolean
	if StageService.getPhase() ~= "Battle" then
		return false
	end
	local walker = shoWalkerOf(joninId, butaiId)
	if not walker then
		return false
	end
	return Hoshin.zoenIwaDake(walker, kyotenInputs(), tsunagariInputs())
end

-- 将へ走る増援の部隊 zoen の、迂回路と帰る道の入力。今の位置（拠点の範囲の中ならその拠点の中にいるものとする）と、増援の軍を止める
-- 落石の岩（iwa・yokogiru）。拠点の外なら、相手の拠点の手前にいても今いる道の両端から測る（ryotan。#114 の PM判断 2026-10-27
-- 11:46 の3。増援は拠点を攻めないので、道に沿って相手の拠点から離れる側へも向かえる）
local function zoenWalkerOf(zoen: Butai.Butai): Hoshin.Butai
	local kyoten = KyotenService.kyotenAt(zoen.position)
	local iwa, yokogiru = iwaInputOf(zoen.gun, zoen.position.x, zoen.position.z)
	return {
		id = zoen.id,
		gun = zoen.gun,
		position = zoen.position,
		hoshin = "Koryaku",
		tanto = kyoten or "",
		kyoten = kyoten,
		mokutekiKyoten = nil,
		atKyoten = kyoten ~= nil,
		heisu = nil,
		prevKyoten = nil,
		previous = nil,
		iwa = iwa,
		yokogiru = yokogiru,
		ryotan = true,
	}
end

-- 将へ走る増援の部隊 zoenId の迂回路（#99 の PM判断 2026-10-23 17:45。Hoshin.zoenUkairo）。増援の今の位置（zoenWalkerOf）から、将の側の
-- 入力（shoWalkerOf）の位置まで、部隊の判断と同じ通行判定（岩を越えずに向かえる側から測り、落石で塞がれたつながりと相手の拠点を
-- 通り抜けない）でたどる点の並び（最初が増援の位置、最後が将の位置）。たどれないか、増援・上忍・部隊がいないか、戦闘のフェーズで
-- なければ nil
function HoshinService.zoenUkairoOf(zoenId: string, joninId: string, butaiId: string?): { Hoshin.Point }?
	if StageService.getPhase() ~= "Battle" then
		return nil
	end
	local zoen = ButaiService.get(zoenId)
	local target = shoWalkerOf(joninId, butaiId)
	if not zoen or not target then
		return nil
	end
	return Hoshin.zoenUkairo(zoenWalkerOf(zoen), target, kyotenInputs(), tsunagariInputs())
end

-- 迂回路（zoenUkairoOf）が無いのが、落石の岩のためだけか（#114 の PM判断 2026-10-27 11:46 の3。Hoshin.zoenUkairoIwaDake）。
-- 岩が無ければ将へたどれるなら true（増援は今いる側で待つ）。増援・上忍・部隊がいないか、戦闘のフェーズでなければ false
function HoshinService.zoenUkairoIwaDakeOf(zoenId: string, joninId: string, butaiId: string?): boolean
	if StageService.getPhase() ~= "Battle" then
		return false
	end
	local zoen = ButaiService.get(zoenId)
	local target = shoWalkerOf(joninId, butaiId)
	if not zoen or not target then
		return false
	end
	return Hoshin.zoenUkairoIwaDake(zoenWalkerOf(zoen), target, kyotenInputs(), tsunagariInputs())
end

-- 将へ向かえない増援の部隊 zoenId が帰る道（#114 の PM判断 2026-10-27 11:46 の3。Hoshin.zoenKikan）。増援の今の位置から、同じ通行判定で
-- たどれて本陣へもたどれる、道のりが一番近い自分の軍の拠点への道筋。帰れないか、増援がいないか、戦闘のフェーズでなければ nil
function HoshinService.zoenKikanOf(zoenId: string): Hoshin.ZoenKikan?
	if StageService.getPhase() ~= "Battle" then
		return nil
	end
	local zoen = ButaiService.get(zoenId)
	if not zoen then
		return nil
	end
	return Hoshin.zoenKikan(zoenWalkerOf(zoen), kyotenInputs(), tsunagariInputs())
end

-- 経路なしの記録（軍団の帳簿の再編中断と帰還不能の待ち。#181）に使う、合流先の判断の診断（Hoshin.keiroShindan）。
-- 再編中断で合流先と同じ選び方で向かわせている部隊 butaiId があればその部隊、無ければ部隊を失った上忍 joninId を、
-- 次の判断と同じ入力（今の拠点・つながり・相手の部隊と前の判断）で診断する。相手の制圧で切れた後の再接続を使う間の部隊は、
-- 再接続の判断と同じ測り方（攻めている再接続の拠点を通り抜けない）で診断する。戦闘のフェーズでないか、どちらでもなければ nil
function HoshinService.shindanOf(joninId: string, butaiId: string?): Hoshin.KeiroShindan?
	if StageService.getPhase() ~= "Battle" then
		return nil
	end
	local butai = if butaiId and HoshinService.isGouryu(butaiId) then ButaiService.get(butaiId) else nil
	local jonin = if butai then nil else JoninService.get(joninId)
	if not butai and not (jonin and JoninService.isStranded(joninId)) then
		return nil
	end
	if butai and saisetsuzokuEnabled() then
		return Hoshin.decideSeiatsuSaisetsuzoku(
			gouryuInputOf(butai),
			butai.heisu,
			saisetsuzokuDecisions[butai.id],
			kyotenInputs(),
			tsunagariInputs(),
			tekiInputs()
		).shindan
	end
	local input = if butai then gouryuInputOf(butai) else joninInputOf(jonin :: Jonin.Jonin)
	return Hoshin.keiroShindan(input, kyotenInputs(), tsunagariInputs(), tekiInputs())
end

-- 部隊を拠点へ向かわせ、seconds 秒（省くと release まで）方針の判断で目的地を変えない。riyu は部隊の Attribute の Riyu に
-- 書く理由（省くと Sashikae。軍団の帳簿の再編は Saihen）。方針で動かさない部隊にも使える。部隊がいないか、拠点が配置に無ければ false
function HoshinService.overrideKyoten(butaiId: string, kyotenId: string, seconds: number?, riyu: string?): boolean
	if not ButaiService.get(butaiId) or not KyotenService.get(kyotenId) then
		return false
	end
	overrides[butaiId] = {
		kyoten = kyotenId,
		position = nil,
		untilTime = if seconds then os.clock() + seconds else nil,
		riyu = riyu,
		gouryu = nil,
	}
	gouryuDecisions[butaiId] = nil
	saisetsuzokuDecisions[butaiId] = nil
	forgetTettai(butaiId)
	ButaiService.moveToKyoten(butaiId, kyotenId)
	if riyu then
		ButaiService.setRiyu(butaiId, riyu, kyotenId)
	end
	return true
end

-- 再編中断した上忍が率いる部隊（軍団の帳簿の再編。#181）を、部隊を失った上忍の合流先（#102）と同じ選び方で選んだ、
-- 安全で本陣へつながった自分の軍の拠点へ、道に沿って向かわせる（判断はふだんの間隔で。release まで方針の判断で目的地を
-- 変えない）。前の判断は捨てて選び直す。riyu は部隊の Attribute の Riyu に書く理由（省くと Sashikae）。部隊がいなければ false
function HoshinService.overrideGouryu(butaiId: string, riyu: string?): boolean
	if not ButaiService.get(butaiId) then
		return false
	end
	overrides[butaiId] = { kyoten = nil, position = nil, untilTime = nil, riyu = riyu, gouryu = true }
	gouryuDecisions[butaiId] = nil
	saisetsuzokuDecisions[butaiId] = nil
	decisions[butaiId] = nil
	forgetTettai(butaiId)
	-- 判断を止めている間は選び直さないので、停止中と書く（再開した次の判断で riyu に戻す）
	ButaiService.setRiyu(butaiId, if enabled then riyu or "Sashikae" else "Teishi", nil)
	return true
end

-- 部隊を位置へまっすぐ向かわせ、seconds 秒（省くと release まで）方針の判断で目的地を変えない。部隊がいなければ false。
-- ukai が true なら、道の障壁を置いている間、部隊の軍を止める落石の岩にかかる道筋を、岩の並びを除いた迂回路に替える
-- （#334。無限の追手が、落とされた岩の手前で止まり続けずに遠回りする。向かわせている間に岩が落ちたら、その時に道筋を
-- 引き直す。rethinkIwa）。迂回路が無ければ今までどおり岩の手前で止まる。省くと今までどおり。
-- saisaki が true なら、どの判断にも譲らない差し替えにする（#339 の PM判断 2026-12-05 17:15「窮地が先」。窮地で囲まれた将の
-- 部隊。護衛の判断を受けず、護衛で離していた交戦も戻す）。saisaki の差し替えがある間は、saisaki でない差し替え（倒せない強敵の
-- 足止めなど）で書き換えない（false を返す）。先後は Hoshin.sashikaeTsukauKa の 1 か所
function HoshinService.overridePosition(
	butaiId: string,
	position: Butai.Point,
	seconds: number?,
	ukai: boolean?,
	saisaki: boolean?
): boolean
	if not ButaiService.get(butaiId) then
		return false
	end
	local mae = overrides[butaiId]
	if mae and mae.saisaki and not saisaki then
		return false
	end
	local target = { x = position.x, z = position.z }
	overrides[butaiId] = {
		kyoten = nil,
		position = target,
		untilTime = if seconds then os.clock() + seconds else nil,
		ukai = ukai,
		saisaki = saisaki,
	}
	gouryuDecisions[butaiId] = nil
	saisetsuzokuDecisions[butaiId] = nil
	forgetTettai(butaiId)
	-- 差し替えより先にする判断（護衛。#346）で動いている部隊は、差し替えを覚えるだけで、今は向かわせない（次の判断までの間に
	-- 兵器のそばを離れない）。どの判断にも譲らない差し替え（saisaki）は、護衛の判断を捨てて今すぐ向かわせる
	local ima = decisions[butaiId]
	local yoriSaki = ima ~= nil and Hoshin.sashikaeYoriSakiKa(ima)
	if Hoshin.sashikaeTsukauKa(saisaki == true, yoriSaki) then
		if yoriSaki then
			decisions[butaiId] = nil
			if ButaiService.ridatsuRemaining(butaiId) then
				ButaiService.keepRidatsu(butaiId, 0, {})
			end
		end
		ButaiService.setMokutekichi(butaiId, target, nil, nil, nil, ukai)
	end
	return true
end

-- 部隊 butaiId を今、位置へ向かわせているなら（overridePosition）、その位置。向かわせていなければ nil（#212 の無限の追手が、
-- 追う先を書き直すかを決めるのに使う）
function HoshinService.overrideIchiOf(butaiId: string): Butai.Point?
	local override = overrides[butaiId]
	local position = if override then override.position else nil
	return if position then { x = position.x, z = position.z } else nil
end

-- 部隊に、どの判断にも譲らない差し替え（overridePosition の saisaki。窮地で囲まれた将の部隊）が掛かっているか
function HoshinService.saisakiKa(butaiId: string): boolean
	local override = overrides[butaiId]
	return override ~= nil and override.saisaki == true
end

-- 差し替えた目的地を外し、次の判断から方針に戻す。前の判断は引き継がない。次の判断までの理由は Hoshin.releasedRiyuOf
-- （方針で動く部隊は選び直し、判断を止めていればその場で止めて停止中、方針で動かさない部隊は無し）で、外した差し替えの
-- 理由（再編・再編中断など）と目指す拠点を残さない。差し替えていなければ何もせず false。saisakiNokosu が true なら、
-- どの判断にも譲らない差し替え（overridePosition の saisaki。窮地の部隊）は外さずに false（足止めを解く側が、窮地を解かない）
function HoshinService.release(butaiId: string, saisakiNokosu: boolean?): boolean
	local ima = overrides[butaiId]
	if saisakiNokosu and ima and ima.saisaki then
		return false
	end
	gouryuDecisions[butaiId] = nil
	saisetsuzokuDecisions[butaiId] = nil
	if not overrides[butaiId] then
		return false
	end
	overrides[butaiId] = nil
	decisions[butaiId] = nil
	forgetTettai(butaiId)
	local riyu = Hoshin.releasedRiyuOf(entries[butaiId] ~= nil, enabled)
	if riyu == "Teishi" then
		ButaiService.setMokutekichi(butaiId, nil)
	end
	ButaiService.setRiyu(butaiId, riyu, nil)
	return true
end

-- 部隊 butaiId（奇襲した味方軍の伏兵部隊）がきっかけの敵将を追う間か（active）を渡す（#113 の PM判断 2026-10-24 00:40）。追う間は方針の
-- 判断で目的地を変えない（追う先は FukuheiService が ButaiService で決める）。やめたら（false）その場で止め、前の判断を引き継がずに
-- 次の判断から方針に戻す（それまでの理由は Hoshin.releasedRiyuOf。方針で動く部隊は選び直し）。同じ値なら何もせず false
function HoshinService.setTsuigeki(butaiId: string, active: boolean): boolean
	if (tsuigekiOf[butaiId] == true) == active then
		return false
	end
	tsuigekiOf[butaiId] = if active then true else nil
	decisions[butaiId] = nil
	forgetTettai(butaiId)
	if not active then
		ButaiService.setMokutekichi(butaiId, nil)
		ButaiService.setRiyu(butaiId, Hoshin.releasedRiyuOf(entries[butaiId] ~= nil, enabled), nil)
	end
	return true
end

-- 外す部隊 ID の差し替え・判断・最後に着いた拠点と一つ前に着いた拠点を捨てる（軍団の帳簿が部隊を外す前に呼ぶ。#181）。
-- 方針と担当の拠点（entries）は残す（同じ部隊 ID で作り直す再編の部隊が inheritHoshin で継ぐ）。理由は書かない（部隊は消える）
function HoshinService.forgetButai(butaiId: string)
	overrides[butaiId] = nil
	tsuigekiOf[butaiId] = nil
	gouryuDecisions[butaiId] = nil
	saisetsuzokuDecisions[butaiId] = nil
	decisions[butaiId] = nil
	lastKyotenOf[butaiId] = nil
	prevKyotenOf[butaiId] = nil
	forgetTettai(butaiId)
end

local function clear()
	table.clear(entries)
	table.clear(overrides)
	table.clear(decisions)
	table.clear(hashiruButai)
	table.clear(lastKyotenOf)
	table.clear(prevKyotenOf)
	table.clear(tettaiAiteOf)
	table.clear(tettaiKaishiOf)
	table.clear(kiriageOf)
	table.clear(semeruSaki)
	table.clear(joninDecisions)
	table.clear(kyotenNames)
	table.clear(walkGapOf)
	table.clear(gouryuDecisions)
	table.clear(saisetsuzokuDecisions)
	table.clear(tankiDecisions)
	table.clear(joninLastKyotenOf)
	table.clear(joninPrevKyotenOf)
	table.clear(tankiTettaiAiteOf)
	table.clear(tankiMaeOf)
	table.clear(haichiButaiOf)
	table.clear(tsuigekiOf)
	table.clear(sokogekiGun)
end

-- 出撃したステージの配置から、方針で動かす部隊と担当の拠点を読む
local function onStarted(info: StageService.StartInfo)
	clear()
	-- 出撃したときの人数ぶんの加勢の上忍の部隊（#134）も、配置の部隊と同じく方針で動かす
	local haichi = KaseiJonin.haichiOfStage(info.stageId, info.partySize, nil, info.kawari)
	if not haichi then
		return
	end
	for _, butai in haichi.butai do
		entries[butai.id] = {
			hoshin = butai.hoshin,
			tanto = butai.kyoten,
			yusen = if butai.yusen
				then { kyoten = butai.yusen, kaijo = nil, todomaru = butai.yusenTodomaru, tokko = butai.tokko }
				else nil,
			sensen = butai.sensen,
			sensenMon = butai.sensenMon,
			matanai = butai.matanai,
			heiki = butai.heiki,
			mochiba = if butai.mochiba
				then {
					kyoten = butai.kyoten,
					zure = butai.deruZure,
					ugoita = false,
					ugoitaAt = nil,
					hani = butai.mochibaKyoten,
					saikiUgoku = if butai.machi then true else nil,
				}
				else nil,
			ikiki = if butai.ikiki then butai.id else nil,
		}
		if butai.jonin then
			haichiButaiOf[butai.jonin] = butai.id
		end
	end
	-- 拠点の名前は名前の符号で持ち（#392）、上忍の行き先の名前（Attribute の Ikisaki）に渡す
	for _, kyoten in haichi.kyoten do
		kyotenNames[kyoten.id] = Haichi.kyotenFugoOf(kyoten)
	end
end

local function round(value: number): number
	return math.round(value * 10) / 10
end

local function describe(): { [string]: any }
	local now = os.clock()
	local list = {}
	local kyotenList = kyotenInputs()
	local tsunagariList = tsunagariInputs()
	for _, butai in ButaiService.list() do
		local entry = entries[butai.id]
		local override = overrides[butai.id]
		if not entry and not override then
			continue
		end
		-- 今の位置から測る起点（#113。方針で動く部隊だけ）。今いる道と、まっすぐか道に沿って向かえる拠点までの道のり
		local input = if entry then butaiInputOf(butai, entry) else nil
		local kiten = if input then Hoshin.kitenOf(input, kyotenList, tsunagariList) else nil
		-- 部隊の軍を止める落石の岩ごとの、部隊の位置の岩の並びの真ん中の線からの距離（#99。+ は区間の kyotenB の側）
		local iwaKyori: { [string]: number }? = nil
		local kyori = if input then Hoshin.iwaKyoriOf(input) else nil
		if kyori then
			local rounded = {}
			for chiten, value in kyori do
				rounded[chiten] = round(value)
			end
			iwaKyori = rounded
		end
		local kitenDorori: { [string]: number }? = nil
		if kiten then
			local dorori = {}
			for id, length in kiten.kiten do
				dorori[id] = round(length)
			end
			kitenDorori = dorori
		end
		local decision = decisions[butai.id]
		local ridatsu = ButaiService.ridatsuRemaining(butai.id)
		local tettaiKaishi = tettaiKaishiOf[butai.id]
		local tettaiAite: { string }? = nil
		local hanareta = tettaiAiteOf[butai.id]
		if hanareta and next(hanareta) ~= nil then
			local aiteList = {}
			for aiteId in hanareta do
				table.insert(aiteList, aiteId)
			end
			table.sort(aiteList)
			tettaiAite = aiteList
		end
		local overrideText: string? = nil
		local gouryu = gouryuDecisions[butai.id]
		local saisetsuzoku = saisetsuzokuDecisions[butai.id]
		if override and override.gouryu and saisetsuzoku then
			-- 相手の制圧で切れた後の再接続で動かしている（#181 の比べる設定）
			overrideText = `{saisetsuzoku.riyu or "?"} → {saisetsuzoku.kyoten or "?"}`
		elseif override and override.gouryu then
			-- 合流先と同じ選び方で向かわせている（#181 の再編中断）
			overrideText = `Gouryu → {if gouryu then gouryu.kyoten or gouryu.riyu or "?" else "?"}`
		elseif override then
			local target = override.kyoten
				or (if override.position then `({round(override.position.x)}, {round(override.position.z)})` else "?")
			local untilTime = override.untilTime
			overrideText = if untilTime
				then `{target}（残り {round(math.max(untilTime - now, 0))} 秒）`
				else target
		end
		table.insert(list, {
			id = butai.id,
			gun = butai.gun,
			hoshin = if entry then entry.hoshin else nil,
			tanto = if entry then entry.tanto else nil,
			yusen = if entry and entry.yusen then entry.yusen.kyoten else nil,
			yusenKaijo = if entry and entry.yusen then entry.yusen.kaijo else nil,
			-- 戦線の攻める先の並びと、今の位置から測った攻める先・たどれるか・待つ拠点（#243。判断と同じ Hoshin.sensenOf）
			-- 壊しに行く攻城兵器（#244。配置の heiki）と、今その兵器へ向かっているか（兵器が出て守られている間だけ）
			heiki = if entry then entry.heiki else nil,
			heikiNerau = if input then input.heiki ~= nil and input.mochiba == nil else nil,
			-- 持ち場で待つ部隊（#367。配置の mochiba）: 待っているか（Machi）・動き出したか（Ugoita）と、待つ間の持ち場の場所・
			-- 部隊から持ち場までの距離。持ち場で待つ部隊でなければ無い
			mochiba = if entry and entry.mochiba then (if matsuKa(entry, butai.id) then "Machi" else "Ugoita") else nil,
			mochibaIchi = if input and input.mochiba
				then { x = round(input.mochiba.x), z = round(input.mochiba.z) }
				else nil,
			mochibaKyori = if input and input.mochiba
				then round(Butai.distance(butai.position, input.mochiba))
				else nil,
			-- 兵器を護衛しているか（#244・#346。待つ拠点が、守られている兵器の手前の拠点。判断は Butai・Goei）と、その兵器の場所
			heikiMamoru = if decision then decision.kind == "Butai" and decision.riyu == "Goei" else nil,
			goei = if decision and decision.okimono
				then { x = round(decision.okimono.x), z = round(decision.okimono.z) }
				else nil,
			sensen = if entry then entry.sensen else nil,
			-- 戦線の並びを順に取り切る隊か（#709。段の効果 TaiIdo で向かわせ、着いて放した後だけ）
			torikiru = if entry then entry.torikiru else nil,
			sensenIma = if input then Hoshin.sensenImaOf(input, kyotenList, tsunagariList) else nil,
			-- 戦線の部隊に渡した段の目標の将（#274。姿を現した将の ID）
			shoMokuhyo = if input and input.shoMokuhyo
				then (function()
					local ids = {}
					for _, sho in input.shoMokuhyo :: { Hoshin.ShoMokuhyo } do
						table.insert(ids, sho.id)
					end
					return ids
				end)()
				else nil,
			-- 将へ向かうかを決める比べの 2 つの値（#274。自分の戦線の部隊の兵の合計 × ShoMokuhyoHeiHi と、将ごとの部隊の兵）
			shoMokuhyoMikataHei = if input and input.shoMokuhyo then Hoshin.shoMokuhyoMikataHeiOf(input) else nil,
			shoMokuhyoHei = if input and input.shoMokuhyo
				then (function()
					local hei = {}
					for _, sho in input.shoMokuhyo :: { Hoshin.ShoMokuhyo } do
						table.insert(hei, sho.heisu or 0)
					end
					return hei
				end)()
				else nil,
			kyoten = butai.kyoten,
			mokutekiKyoten = butai.mokutekiKyoten,
			decision = if decision
				then {
					kind = decision.kind,
					kyoten = decision.kyoten,
					next = decision.next,
					butai = decision.butai,
					riyu = decision.riyu,
					tettai = decision.tettai,
					semesaki = decision.semesaki,
				}
				else nil,
			override = overrideText,
			michi = if kiten then kiten.michi else nil,
			kiten = kitenDorori,
			iwa = iwaKyori,
			-- 合流先と同じ選び方の最後の判断（#181 の再編中断の部隊だけ）
			gouryu = if gouryu
				then { kind = gouryu.kind, kyoten = gouryu.kyoten, next = gouryu.next, riyu = gouryu.riyu }
				else nil,
			-- 相手の制圧で切れた後の再接続の最後の判断（#181 の比べる設定を使う間の、再編中断の部隊だけ）
			saisetsuzoku = if saisetsuzoku
				then {
					kind = saisetsuzoku.kind,
					kyoten = saisetsuzoku.kyoten,
					next = saisetsuzoku.next,
					riyu = saisetsuzoku.riyu,
				}
				else nil,
			position = { round(butai.position.x), round(butai.position.z) },
			kosen = ButaiService.aiteOf(butai.id),
			-- 兵数と、一つ前に着いた拠点（中にいる攻め先の後方）と、撤退で交戦と順番待ちから離れている残りの秒数（#102）
			heisu = butai.heisu,
			prevKyoten = prevKyotenOf[butai.id],
			-- きっかけの敵将を追っている伏兵部隊（#113 の PM判断 2026-10-24 00:40。追う先は窓口の DumpFukuhei）
			tsuigeki = if tsuigekiOf[butai.id] then true else nil,
			ridatsu = if ridatsu then round(ridatsu) else nil,
			-- 撤退の続きを始めてからの秒数、撤退の続きの間に離れた相手、撤退か突破で行き先へ動いているか（個体がプレイヤーを
			-- 狙わずに部隊について歩く間。#102 の PM判断 2026-10-21 19:51）
			tettaiByo = if tettaiKaishi then round(now - tettaiKaishi) else nil,
			tettaiAite = tettaiAite,
			tettaiIdo = if HoshinService.isTettaiIdo(butai.id) then true else nil,
		})
	end
	-- 部隊を失った上忍（#102）
	local joninList = {}
	for _, jonin in JoninService.list() do
		local decision = joninDecisions[jonin.id]
		local tanki = tankiDecisions[jonin.id]
		if not decision and not isGouryuJonin(jonin.id) then
			continue
		end
		local tankiRidatsu, tankiRidatsuByo = JoninService.tankiRidatsuOf(jonin.id)
		table.insert(joninList, {
			id = jonin.id,
			gun = jonin.gun,
			kyoten = JoninService.kyotenOf(jonin.id),
			kikan = JoninService.kikanKyotenOf(jonin.id),
			override = if JoninService.isOverridden(jonin.id) then true else nil,
			-- 部隊を率いているが、部隊へ戻る道を落石の岩に切られた上忍（#129）
			kirihanashi = if JoninService.isKirihanashi(jonin.id) then true else nil,
			decision = if decision
				then { kind = decision.kind, kyoten = decision.kyoten, next = decision.next, riyu = decision.riyu }
				else nil,
			-- 単騎で戦う上忍（#181）の様子と、単騎の判断（歩かせている先。突破は合流先の判断が待つ間だけ）
			tanki = JoninService.tankiOf(jonin.id),
			tankiDecision = if tanki
				then {
					kind = tanki.kind,
					kyoten = tanki.kyoten,
					next = tanki.next,
					riyu = tanki.riyu,
					butai = tanki.butai,
					tettai = tanki.tettai,
					semesaki = tanki.semesaki,
				}
				else nil,
			-- 最後に着いた拠点の一つ前に着いた拠点（中にいる攻め先の後方）と、撤退か突破で歩く単騎の上忍が戦いから離れている相手と
			-- 残りの秒数・行き先へ歩いているか（個体がプレイヤーを狙わない間）・最後の判断の時に帰り道の上で前の相手と戦っていたか
			-- （#102 の PM判断 2026-10-28 09:45 の2）
			prevKyoten = joninPrevKyotenOf[jonin.id],
			tankiRidatsu = tankiRidatsu,
			tankiRidatsuByo = if tankiRidatsuByo then round(tankiRidatsuByo) else nil,
			tankiTettaiIdo = if HoshinService.isTankiTettaiIdo(jonin.id) then true else nil,
			tankiMae = tankiMaeOf[jonin.id],
			position = { round(jonin.position.x), round(jonin.position.z) },
		})
	end
	-- 持ち場で待つ部隊（#367。配置の mochiba）の一覧（配置の部隊 ID の順。部隊が戦場に残っていなくても出す）: 待っているか
	-- 動き出したか・持ち場の場所（目印が読めなければ無い）・動き出してからの秒・将が先に動き出したか（#694）
	local mochibaList = {}
	-- 配置の、上忍の率いる部隊だけを見る（作り直した部隊は配置の部隊と同じ表を引くので、行を重ねない）
	for _, id in haichiButaiOf do
		local entry = entries[id]
		local mochiba = if entry then entry.mochiba else nil
		if mochiba then
			local center = ButaiService.kyotenPosition(mochiba.kyoten)
			local zure = mochiba.zure
			table.insert(mochibaList, {
				butai = id,
				jotai = if mochiba.ugoita then "Ugoita" else "Machi",
				x = if center then round(center.x + (if zure then zure.x else 0)) else nil,
				z = if center then round(center.z + (if zure then zure.z else 0)) else nil,
				ugoitaByo = if mochiba.ugoitaAt then round(now - mochiba.ugoitaAt) else nil,
				shoSaki = if mochiba.nokori and not mochiba.ugoita then true else nil,
			})
		end
	end
	table.sort(mochibaList, function(a, b)
		return a.butai < b.butai
	end)
	return { enabled = enabled, butai = list, jonin = joninList, mochiba = mochibaList }
end

-- 部隊と、部隊を失った上忍の、クライアントへ複製した状態・理由・行き先（#119 に渡す Attribute の値）
local function describeRiyu(): { [string]: any }
	local butaiFolder = ReplicatedStorage:FindFirstChild(ButaiService.FOLDER)
	local butaiList = {}
	for _, butai in ButaiService.list() do
		local config = if butaiFolder then butaiFolder:FindFirstChild(butai.id) else nil
		if config then
			table.insert(butaiList, {
				id = butai.id,
				gun = butai.gun,
				jotai = config:GetAttribute("Jotai"),
				riyu = config:GetAttribute("Riyu"),
				-- 名前の Attribute は名前の符号で書いてある（#392）。窓口へは日本語の名前で返す
				mokuhyo = Moji.tokuMoshi(config:GetAttribute("Mokuhyo"), Moji.KITEI),
				ikisaki = Moji.tokuMoshi(config:GetAttribute("Ikisaki"), Moji.KITEI),
				kosen = config:GetAttribute("Kosen"),
				heisu = butai.heisu,
			})
		end
	end
	local joninFolder = ReplicatedStorage:FindFirstChild(JoninService.FOLDER)
	local joninList = {}
	for _, jonin in JoninService.list() do
		local config = if joninFolder then joninFolder:FindFirstChild(jonin.id) else nil
		if config and config:GetAttribute("Jotai") ~= nil then
			table.insert(joninList, {
				id = jonin.id,
				gun = jonin.gun,
				jotai = config:GetAttribute("Jotai"),
				riyu = config:GetAttribute("Riyu"),
				ikisaki = Moji.tokuMoshi(config:GetAttribute("Ikisaki"), Moji.KITEI),
				position = { round(jonin.position.x), round(jonin.position.z) },
			})
		end
	end
	return { butai = butaiList, jonin = joninList }
end

local function registerDebugCommands()
	DebugCommand.register(
		"SetShoMokuhyo",
		"<on|off>",
		"戦線の部隊が段の目標の将へ向かう決まり（#274）を入れる・切る（比べる出撃用。テストプレイを止めれば入に戻る）",
		function(value)
			if value ~= "on" and value ~= "off" then
				return "on か off"
			end
			shoMokuhyoKiru = value == "off"
			return if shoMokuhyoKiru then "off" else "on"
		end
	)
	DebugCommand.register(
		"DumpHoshin",
		"",
		"方針で動く部隊ごとの方針・担当の拠点・優先の攻略目標 yusen と外した理由 yusenKaijo（Shozoku 相手の軍の拠点でなくなった・"
			.. "KeiroNashi たどれない・Fumei 拠点が無い。外していなければ無い。#117）・戦線の攻める先の並び sensen と、今の位置から測った"
			.. "攻める先 sensenIma.saki（並びの中で、まだ自分の軍の拠点でない最初の拠点）・そこへたどれるか sensenIma.tadoreru・"
			.. "たどれない間に待つ拠点 sensenIma.machi（並びの無い部隊には無い。#243）・並びを順に取り切る隊か torikiru（#709）・"
			.. "持ち場で待つ部隊（#367）の様子 mochiba（Machi 待っている・Ugoita 動き出した）と、待つ間の持ち場 mochibaIchi・"
			.. "持ち場までの距離 mochibaKyori、配置の持ち場で待つ部隊の一覧 mochiba（部隊 butai・jotai・持ち場 x, z・"
			.. "動き出してからの秒 ugoitaByo・再起した将だけが先に動き出し、残った隊は待っているか shoSaki。部隊が残っていなくても出す）・"
			.. "今いる拠点・向かっている拠点・最後の判断（撤退の続きなら後方を失った攻め先 semesaki）・"
			.. "差し替えた目的地・位置と、撤退の続きを始めてからの秒数（tettaiByo）・離れた相手（tettaiAite）・行き先へ動いているか"
			.. "（tettaiIdo。個体がプレイヤーを狙わずに部隊について歩く間）・今いる道（michi）と道のりを測り始める拠点までの道のり"
			.. "（kiten）・部隊の軍を止める落石の岩ごとの、部隊の位置の岩の並びの真ん中の線から区間の向き（kyotenA から kyotenB）への"
			.. "距離（iwa。#99）・きっかけの敵将を追っている伏兵部隊か（tsuigeki。#113。追う間は判断しない）と、部隊を失った上忍の"
			.. "合流先の判断（jonin の decision）・単騎で戦う上忍（#181）の様子 tanki と単騎の判断"
			.. " tankiDecision（迎え撃ちは相手の部隊 butai も。撤退の続きなら tettai と後方を失った攻め先 semesaki）・上忍の一つ前に"
			.. "着いた拠点 prevKyoten・撤退か突破で歩く単騎の上忍が戦いから離れている相手 tankiRidatsu と残りの秒数 tankiRidatsuByo・"
			.. "行き先へ歩いているか tankiTettaiIdo（個体がプレイヤーを狙わない間）・帰り道の上で前の相手と戦っているか tankiMae"
			.. "（#102）を JSON で返す",
		function()
			return HttpService:JSONEncode(describe())
		end
	)
	DebugCommand.register(
		"Ugokidasu",
		"<部隊 ID>",
		"持ち場で待つ部隊（#367。配置の mochiba）を、段を待たずに動き出させる（段の効果 Ugokidasu と同じ口。確認用）。"
			.. "持ち場で待つ部隊でないか、もう動き出していれば false",
		function(butaiId)
			return tostring(HoshinService.ugokidasu(tostring(butaiId)))
		end
	)
	DebugCommand.register(
		"SetHoshinAI",
		"<true|false>",
		"方針の判断を止めるか、再開するかを切り替える。止めると方針で動く部隊はその場で止まる（目的地を差し替えた部隊は除く。"
			.. "再編中断で選び直す部隊は選び直さず、理由を Teishi にする。確認用）",
		function(value)
			enabled = value == true or value == "true"
			if enabled then
				return "方針の判断を再開した"
			end
			local stopped = 0
			for _, butai in ButaiService.list() do
				local override = overrides[butai.id]
				-- きっかけの敵将を追っている伏兵部隊（#113）は、FukuheiService が動かすので止めない
				if entries[butai.id] and not override and not tsuigekiOf[butai.id] then
					ButaiService.setRiyu(butai.id, "Teishi")
					if butai.mokutekichi then
						ButaiService.setMokutekichi(butai.id, nil)
						stopped += 1
					end
				elseif override and override.gouryu then
					-- 再編中断で選び直す部隊は、判断を止めている間は選び直さないので停止中と書く（#181）
					ButaiService.setRiyu(butai.id, "Teishi")
				end
			end
			-- 部隊を失った上忍も、歩くのを止める（誘い出されている上忍は除く）
			for _, jonin in JoninService.list() do
				if JoninService.isStranded(jonin.id) and not JoninService.isOverridden(jonin.id) then
					JoninService.stopKikan(jonin.id)
					JoninService.setKikanRiyu(jonin.id, "Teishi", nil)
				end
			end
			return `方針の判断を止め、動いていた部隊 {stopped} 個をその場で止めた`
		end
	)
	DebugCommand.register(
		"SetHoshin",
		"<部隊 ID> <Koryaku|Boei|Kyuen> [担当の拠点 ID]",
		"部隊の方針（と担当の拠点）を書き換え、次の判断から使う。方針で動かさない部隊も方針で動かすようになる（確認用）",
		function(butaiId, hoshin, tanto)
			if type(butaiId) ~= "string" or not ButaiService.get(butaiId) then
				return `部隊 {tostring(butaiId)} がいない`
			end
			if not table.find(Haichi.hoshinList, hoshin) then
				error(`方針は {table.concat(Haichi.hoshinList, "、")} のどれか（{tostring(hoshin)}）`, 0)
			end
			local butai = ButaiService.get(butaiId) :: Butai.Butai
			local entry = entries[butaiId]
			local kyoten = if type(tanto) == "string" then tanto elseif entry then entry.tanto else butai.kyoten
			if type(kyoten) ~= "string" or not KyotenService.get(kyoten) then
				return `担当の拠点 {tostring(kyoten)} が出撃したステージに無い`
			end
			entries[butaiId] = {
				hoshin = hoshin :: Haichi.Hoshin,
				tanto = kyoten,
				yusen = if entry then entry.yusen else nil,
				sensen = if entry then entry.sensen else nil,
			}
			return `部隊 {butaiId} の方針を {hoshin}（担当の拠点 {kyoten}）にした`
		end
	)
	DebugCommand.register(
		"OverrideMokutekichi",
		"<部隊 ID> <拠点 ID|off> [秒数]",
		"部隊を拠点へ向かわせ、その間は方針の判断で目的地を変えない（秒数を省くと off まで）。off で方針に戻す（確認用）",
		function(butaiId, kyotenId, seconds)
			if type(butaiId) ~= "string" or not ButaiService.get(butaiId) then
				return `部隊 {tostring(butaiId)} がいない`
			end
			if kyotenId == "off" then
				if not HoshinService.release(butaiId) then
					return `部隊 {butaiId} の目的地は差し替えていない`
				end
				return `部隊 {butaiId} の目的地の差し替えを外した（次の判断から方針に戻る）`
			end
			local duration = if seconds ~= nil then DebugCommand.toNumber(seconds, "秒数") else nil
			if type(kyotenId) ~= "string" or not HoshinService.overrideKyoten(butaiId, kyotenId, duration) then
				return `拠点 {tostring(kyotenId)} が出撃したステージに無い`
			end
			local length = if duration then `{duration} 秒` else "off まで"
			return `部隊 {butaiId} を {kyotenId} へ向かわせた（{length}は方針で目的地を変えない）`
		end
	)
	DebugCommand.register(
		"DumpRiyu",
		"",
		"部隊と、部隊を失った上忍の、クライアントへ複製した状態（Jotai）・待つか動く理由（Riyu）・行き先（Ikisaki。部隊は次に向かう拠点、"
			.. "部隊を失った上忍は合流先）・部隊の判断が目指す拠点（Mokuhyo）を JSON で返す"
			.. "（#102 の孤立・撤退・合流と #119 の表示の確認用。理由のコードは Hoshin.luau の Riyu・JoninRiyu）",
		function()
			return HttpService:JSONEncode(describeRiyu())
		end
	)
	DebugCommand.register(
		"WarpButai",
		"<部隊 ID> <拠点 ID> [一つ前の拠点 ID]",
		"部隊を拠点の中心へ移し、その拠点に着いたことにする（交戦をやめさせ、前の判断を消す）。一つ前の拠点を渡すと、"
			.. "攻め先（本陣か通常拠点）の後方として覚える（#102 の撤退の確認用。方針の判断はそのまま続く）",
		function(butaiId, kyotenId, prev)
			if type(butaiId) ~= "string" or not ButaiService.get(butaiId) then
				return `部隊 {tostring(butaiId)} がいない`
			end
			if type(kyotenId) ~= "string" or not KyotenService.get(kyotenId) then
				return `拠点 {tostring(kyotenId)} が出撃したステージに無い`
			end
			if prev ~= nil and (type(prev) ~= "string" or not KyotenService.get(prev)) then
				return `一つ前の拠点 {tostring(prev)} が出撃したステージに無い（部隊は移していない）`
			end
			local center = KyotenService.centerOf(kyotenId)
			if not center or not HoshinService.utsusu(butaiId, center, kyotenId) then
				return `拠点 {kyotenId} の目印が無い`
			end
			prevKyotenOf[butaiId] = if type(prev) == "string" then prev else nil
			local text = if type(prev) == "string" then `（一つ前の拠点 {prev}）` else ""
			return `部隊 {butaiId} を {kyotenId} の中心へ移した{text}`
		end
	)
	DebugCommand.register(
		"WarpJonin",
		"<キャラクター ID> <拠点 ID> [一つ前の拠点 ID]",
		"部隊を失った上忍を拠点の中心へ移し、その拠点に着いたことにする（歩くのを止め、単騎の判断と離れた相手を消す）。一つ前の"
			.. "拠点を渡すと、攻め先（本陣か通常拠点）の後方として覚える（#102 の単騎の上忍の撤退の確認用。判断はそのまま続く）",
		function(joninId, kyotenId, prev)
			if type(joninId) ~= "string" or not JoninService.isStranded(joninId) then
				return `{tostring(joninId)} は部隊を失った上忍でない（RemoveButai で部隊を外してから使う）`
			end
			local center = if type(kyotenId) == "string" then KyotenService.centerOf(kyotenId) else nil
			if not center then
				return `拠点 {tostring(kyotenId)} が出撃したステージに無い`
			end
			if prev ~= nil and (type(prev) ~= "string" or not KyotenService.get(prev)) then
				return `一つ前の拠点 {tostring(prev)} が出撃したステージに無い（上忍は移していない）`
			end
			local kyoten = kyotenId :: string
			JoninService.stopKikan(joninId)
			JoninService.setPosition(joninId, center)
			-- 着いたことにする（最後に着いた拠点をその拠点にして、今の位置にとどめる）
			HoshinService.tsuitaKotoNi(joninId, kyoten)
			joninPrevKyotenOf[joninId] = if type(prev) == "string" then prev else nil
			local jonin = JoninService.get(joninId) :: Jonin.Jonin
			local text = if type(prev) == "string" then `（一つ前の拠点 {prev}）` else ""
			return `{jonin.displayName} を {kyoten} の中心へ移した{text}`
		end
	)
end

function HoshinService.start()
	StageService.started:Connect(onStarted)
	StageService.finished:Connect(function()
		table.clear(overrides)
	end)
	StageService.phaseChanged:Connect(function(next: StagePhase.Phase)
		if next == "Lobby" then
			clear()
		end
	end)
	registerDebugCommands()
	-- 撤退か突破で行き先へ動いている部隊の下忍の個体と、率いる上忍の個体は、プレイヤーを狙わずに部隊について歩く（#102）。
	-- 挑発で誘い出されている上忍は、挑発の決まりのまま（狙って戦う）
	EnemyService.setTettaiProvider(HoshinService.isTettaiIdo)
	-- 撤退か突破で行き先へ歩く単騎の上忍も、プレイヤーを狙わずに歩く先へ下がる（#102 の PM判断 2026-10-28 09:45 の2）
	-- 2 つ目は、着くまで途中で戦わない将（#673）か（プレイヤーに斬られた時だけ、しばらく向き直る）
	JoninKotaiService.setTettaiProvider(function(joninId: string): (boolean, boolean?)
		return HoshinService.isJoninTettaiIdo(joninId), HoshinService.joninChokkoKa(joninId)
	end)
	-- 段の効果 TaiIdo で退く途中の上忍は、データの上の単騎の戦いに加わらずに歩く（#657）
	JoninService.shirizokuKa = shirizokuKa
	-- 持ち場で待つ間に拠点の範囲の相手も迎え撃つ部隊（配置の mochibaKyoten）を率いる上忍の個体は、その拠点の範囲の中の相手も
	-- 距離によらず狙う（本人 2026-12-16「中の櫓台に入った時点で敵対してほしい」）
	JoninKotaiService.setMochibaKyotenProvider(function(joninId: string): string?
		local butaiId = haichiButaiOf[joninId]
		return if butaiId then mochibaKyotenInputOf(entries[butaiId]) else nil
	end)
	-- 撤退か突破で行き先へ動いている部隊と上忍は、拠点の攻める軍に数えない（時間に比例した減り・攻めている拠点の補充 B・救援が
	-- 要るか。#134 の PM判断 2026-10-29 13:45）
	KyotenService.setTettaiProvider({
		butai = HoshinService.isTettaiIdo,
		jonin = HoshinService.isJoninTettaiIdo,
	})
	-- 奪回で取り返した拠点は、元の防衛の部隊がその拠点の守備の担当を続けていれば所属へ戻す（#134 の PM判断 2026-10-29 13:45）
	KyotenService.setTantoProvider(HoshinService.isShubiTanto)
	-- 進む一歩が落石の岩を横切る部隊は、ButaiService がどの部隊も止める（#114 の PM判断 2026-10-24。前は方針の判断で動く部隊と
	-- 将へ走る増援の部隊と追う伏兵部隊だけを止めていた）。岩を落としたら、方針の判断で動く部隊は次の判断を待たずに行き先を
	-- 決め直す（#99 の PM判断 2026-10-23 15:45）。増援の部隊は、ZoenService が次の間隔で迂回路へ引き直すか、今いる側で待たせる
	-- （#99 の PM判断 2026-10-23 17:45）
	RakusekiService.otoshita:Connect(function(gun: Gun.Gun)
		local ok, err = pcall(rethinkIwa, gun)
		if not ok then
			warn(`HoshinService: 岩を落とした後の判断をできなかった: {err}`)
		end
	end)
	-- 上忍が落石の岩を回る迂回路は、方針の道のりと同じく、自分の軍の拠点だけを通り抜ける（相手の軍と無所属の拠点には入れるが、
	-- 先へは進まない。#129 の PM判断 2026-10-22 09:45）
	MichiShohekiService.setTooranaiProvider(function(gun): { [string]: boolean }
		local result: { [string]: boolean } = {}
		for _, kyoten in KyotenService.list() do
			if kyoten.gun ~= gun then
				result[kyoten.id] = true
			end
		end
		return result
	end)

	task.spawn(function()
		while true do
			task.wait(Config.Hoshin.Interval)
			-- 1回の失敗で判断が止まらないよう、失敗は警告にして次の間隔で続ける
			local ok, err = pcall(think)
			if not ok then
				warn(`HoshinService: 方針を判断できなかった: {err}`)
			end
		end
	end)
end

return HoshinService
