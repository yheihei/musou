--!strict
-- 上忍が部隊を率いて目指すこと（方針）の判断。配置で部隊ごとに決めた方針（攻略・防衛・救援）と戦況から、
-- 部隊が目指す拠点か、迎え撃つ相手の部隊を決める。距離と割合は Config.luau の Hoshin 節にある。
-- Roblox の API は使わない。
--
-- - 攻略は、今いる拠点からつながりをたどった先の、道のりが一番近い相手の軍の拠点を目指す
-- - 防衛は、担当の拠点（配置で始まる拠点）の範囲の中に入った相手の部隊（相手の部隊の naka に担当の拠点がある）のうち、拠点の中心に
--   一番近い部隊を迎え撃つ（まっすぐ向かう道筋が自分の軍を止める落石の岩を横切る相手は除く。#99）。範囲の外の相手へは出ず、
--   いなければ担当の拠点へ戻ってとどまる（#644。本人 2026-12-25「拠点の中に入って戦ってほしい」。前は中心から 120 スタッドまで
--   迎えに出て、拠点の入り口でぶつかっていた。将のいる部隊も、いない部隊も同じ）。
--   迎え撃つ部隊は、担当の拠点の中か中心から GeigekiDistance の中にいれば相手の部隊へまっすぐ向かい、その外にいれば担当の拠点へ
--   道に沿って向かう（理由は迎え撃ちのまま。担当の拠点へたどれなければ迎え撃たずに戻る。boeiGeigeki。#102 の PM判断 2026-10-28
--   09:45 の3。増援の合流で作り直した部隊も、増援を待つ防衛の上忍と同じ道筋で向かう）
-- - 救援は、耐久が上限の KyuenRate 以下に減り、攻める軍が範囲の中にいる自分の軍の拠点（救援が要る拠点。needsKyuen）のうち、
--   道のりが一番近い拠点へ向かう。なければ担当の拠点へ戻ってとどまる
-- - 攻略で目指せる相手の拠点が無いときも、担当の拠点へ戻ってとどまる
-- - 優先の攻略目標（部隊の yusen。配置の Haichi.luau の yusen を HoshinService が渡す。#117 の PM判断追記 2026-11-10、経路は #102）。
--   攻略の部隊は、yusen の拠点が相手の軍の拠点で、今の位置からたどれる間は、道のりが一番近い相手の拠点の代わりに yusen を目指す
--   （道筋は今までどおりつながりと経由点。道のりの数は変えない）。孤立・撤退（下の決まり）は今までどおり先に見るので、
--   兵站が切れれば再接続・撤退・突破を選ぶ。ふだんの攻略の判断に来たときに、yusen が相手の軍の拠点でない（落とした、
--   どちらにも属さない。Shozoku）か、たどれない（落石で塞がれた、相手の拠点の先にある。KeiroNashi。自分の軍の拠点をたどる
--   遠回りの道でたどれる間は外さず、目標はそのままで道筋だけが変わる）か、一覧に無ければ（Fumei）、
--   その判断から道のりが一番近い相手の拠点へ戻り、外した理由を判断の yusenKaijo に添える。呼ぶ側は外した後 yusen を渡さない
--   （一度外したら、取り返されても道が開いても戻さない。同じ拠点の間を行き来しない。yusenOf）
-- - 戦線（部隊の sensen。配置の Haichi.luau の sensen を HoshinService が渡す。#243 の PM判断 2026-12-03 17:10 の do 1）。攻める先の
--   並びを持つ攻略の部隊は、道のりが一番近い相手の拠点の代わりに、並びの中でまだ自分の軍の拠点でない最初の拠点を攻める
--   （取り返された拠点は、並びの手前にあればそこへ戻って取り返す）。そこへたどれない間（門が閉じている、間に相手の拠点が
--   ある、落石）は、並びの中の、たどれる自分の軍の拠点のうち一番先（並びの後ろ）の拠点で待つ（理由は守備・帰還。担当の拠点
--   = 本陣へ戻らず、ほかの戦線の拠点へも向かわない）。待つ拠点も無ければ、今までどおり担当の拠点へ戻る。孤立・撤退は
--   今までどおり先に見る。並びのある部隊は優先の攻略目標（yusen）を見ない（外しもしない）。決めるのは sensenOf
-- - 兵器（部隊の heiki。配置の Haichi.luau の heiki の攻城兵器が出て守られている間だけ、HoshinService がその場所を渡す。#244 の
--   PM判断 2026-12-03 17:10）。攻略の部隊は、ほかのどの判断（とどまる・孤立・撤退・戦線・攻略）より先に、兵器の場所へまっすぐ
--   向かう（判断は相手の部隊を迎え撃つのと同じ Butai で、相手の部隊 butai は無く、位置 position だけ。理由は攻略 Koryaku）。
--   場所を渡されない間（兵器が出ていない・働いた・壊されて待っている）は、今までどおりの判断。決めるのは heikiOf
-- - 持ち場（部隊の mochiba。#367。配置の Haichi.luau の mochiba の部隊が、段の効果 Ugokidasu で動き出すまでの間だけ、
--   HoshinService が持ち場の場所を渡す）。渡されている間は、下のどの判断より先に、持ち場にとどまって守る（mochibaOf。持ち場から
--   MochibaGeigeki の内に来た相手の部隊だけ迎え撃って戻る。拠点は目指さない）。部隊を失った上忍も同じ（decideTanki）
-- - 罠の置物（部隊の wana。#289 の PM判断 2026-12-05 02:06）。行き先への道筋が、味方の軍が一度かかった罠の地域に入る部隊は、
--   その置物が立っている間、兵器の次に、ほかのどの判断より先に置物の手前へ向かう（Butai で位置 position だけ。理由は攻略）。
--   場所を渡すのは HoshinService（1 度判断して行き先を出し、WanaService に聞いて、渡されたら判断し直す）。決めるのは wanaOf
-- - 兵器を守る（部隊の heikiMachi。#244 の PM判断 2026-12-03 20:15。守られている攻城兵器の、手前の拠点 ID → 兵器の場所。
--   HoshinService が、兵器を持つ軍の部隊にだけ渡す）。戦線の攻める先の並びを持つ攻略の部隊は、攻める先へたどれずに自分の
--   戦線の拠点で待つ時、その拠点が表にあれば、拠点で待つ代わりに兵器の場所で待つ（判断は Butai で位置 position だけ。理由は
--   護衛 Goei。#346 の本人の依頼 2026-12-05。前は守備 Shubi。判断に置物 okimono = 兵器の場所と名前を添える）。孤立・撤退と、
--   たどれる攻める先（取り返された手前の拠点）は今までどおり先。表に無い間（兵器が出ていない・働いた・壊されて待っている）は、
--   今までどおり拠点で待つ
-- - 護衛（#346。共通の決まり。兵器・人物・ステージで分けない）。護衛の判断の部隊は、兵器のそば（兵器から GoeiHankei の内）に
--   着くまで、どの相手とも交戦しない（交戦していたら切り上げて兵器へ向かう。交戦している部隊は動かないので、前は、兵器が出た時に
--   離れた所で交戦していた守りの隊が来なかった）。そばに着いたら、そこにとどまって今までどおり近づいた相手と交戦し、兵器から
--   GoeiAiteKyori の内に来た相手の部隊とは、交戦を始める距離の外でも交戦を始める。決めるのは goeiOf、離す・始めるのは
--   HoshinService（ButaiService.ridatsu・keepRidatsu・startKosen）
-- - 護衛の判断は、外からの位置の差し替え（HoshinService.overridePosition。倒せない強敵の足止めなど）より先にする
--   （SASHIKAE_YORI_SAKI の表。#346「重なった時は護衛を先」）
-- - 防衛・救援の部隊の担当の拠点を相手の軍に取られたら、取り返しに向かう（奪回 Dakkai。#102 の PM判断 2026-10-28 09:45 の1。
--   decideDakkai）。たどれる間は担当の拠点へ向かい、中にとどまって落とすまで攻める（取られた拠点へ「帰還」「守備」と書かない。
--   防衛は取られた拠点のそばの相手を迎え撃たず、救援は救援が要る拠点があればそちらが先）。攻略の部隊と同じ兵站の決まり
--   （下の孤立・撤退）を先に見て、兵站が切れれば撤退・突破・再接続・帰還を選び、居座り続けない。取り返したら今までどおり守る
-- - 担当の拠点へたどれない（道が塞がれた、相手の拠点の先にある）ときは、道のりが一番近い自分の軍の拠点へ向かう。
--   それも無ければその場にとどまる
-- - 道のりは、部隊の今の位置からつながりに沿って測る。拠点の中にとどまっている部隊はその拠点から、
--   拠点の間を進んでいる部隊（迎え撃っている部隊も）は、今いる道（位置に一番近いつながりの道。両端の拠点の中心と経由点を
--   結んだ線）の両端の拠点へ道に沿って進むか戻ってから、つながりをたどる。最後にいた拠点と向かっている拠点が今いる道の
--   両端でなければ、そこへもまっすぐ向かえるものとする（#113 の PM判断 2026-10-21 21:35。道の途中で戦い終えた伏兵部隊が、
--   道のつながりに要らない味方の拠点の中心へ戻ってから攻めに行かない。要るときは、その拠点を通る道筋になる）。
--   位置に一番近い道の端が自分の軍の拠点でなければ、その拠点の中か手前にいるものとして、道の端はその拠点だけから測る
-- - 進んでいる道が落石で塞がれたら、最後にいた拠点へ引き返してから測る（岩を越えて進まない）。引き返している間も、
--   最後にいた拠点との間を塞がれた拠点へはまっすぐ向かわない。今いる道が塞がれていれば、その道の先の拠点も測り始めに
--   入れない（行き先が判断ごとに入れ替わらない）
-- - 自分の軍を止める落石の岩（部隊の iwa。HoshinService が渡す。#114 の PM判断 2026-10-24 から岩は両軍を止めるので、両軍の部隊）が
--   今いる道にあれば、道に沿って
--   岩を越えずに向かえる端の拠点から測る（#99 の PM判断 2026-10-23 15:45。#129 で上忍に入れた「岩を越えずに向かえる側から測る」を
--   部隊にも使う）。岩を越えた所で岩を落とされた部隊は、岩の向こうの最後にいた拠点へ引き返さずに、今いる側の端の拠点から先を
--   測る。今いる側から行ける先が無ければ、その場で待つ（経路なし）。まっすぐ向かう拠点（最後にいた拠点・向かっている拠点）と
--   迎え撃つ相手の部隊も、まっすぐ向かう道筋が岩の並びを横切るものは選ばない。iwa を渡さない部隊は今までどおり
-- - たどれるのは自分の軍の拠点と、自分の軍が通れるつながり（落石で塞がれたつながりは通らない）。
--   相手の軍の拠点には入れるが、その先へは進まない（落としてから次を目指す）。中にとどまっている拠点からは、
--   相手の軍の拠点でも先へ進める
-- - 目指す拠点までの道筋の、次に向かう拠点（next）も返す。部隊はつながりの経由点をたどって次の拠点へ向かう
-- - 首領は本陣の範囲にとどまる。範囲の外の位置は範囲の縁へ寄せる（clampToRange）
-- - 判断には、待つか動くかの理由（riyu）を添える（#119 の表示に渡す。Riyu の一覧は下の型）
--
-- 孤立・撤退・部隊を失った上忍（#102 の PM判断 10/20）
--
-- - 孤立と撤退は「兵站が切れた」かで決め、「道を通れない」かと分ける（#114 の PM判断 2026-10-24 15:45。見えている落石の岩は
--   両軍の移動を止めるが、自軍の落石だけが理由で、兵站切れの孤立・撤退を起こさない）。本陣へのつながり・孤立・攻め先の後方・
--   つなぎ直す拠点と帰り道は、兵站の見方（heitanViewOf。つながりの通れない軍を兵站線で通れない軍 heitansen にし、部隊の iwa を
--   部隊の軍の兵站線を切る岩だけにする）で測る。行き先へたどる道のり（reach）は今までどおり両軍の岩で測るので、自軍の岩の
--   向こうへは向かわず、通れる道へ迂回し、無ければ今いる側で帰還・待ち（経路なし）になる
-- - 本陣へつながった拠点（honjinConnected）は、本陣から自分の軍の拠点と兵站線で通れるつながりだけをたどって着ける拠点。
--   兵糧庫の「孤立しない」は本陣へのつながりに数えない。一覧に本陣が無い軍では、孤立と撤退を判断しない
-- - 攻略の部隊は、今の位置から相手の拠点を通らずに、本陣へつながった自分の軍の拠点へたどれなければ孤立とみなす。
--   攻める先が相手の拠点なのは孤立に数えない（中にとどまっている拠点は、相手の軍の拠点でも出られる）。
--   上忍の体力は判断に使わない（体力が減っただけでは待たない）
-- - 孤立した攻略の部隊は、つなぎ直すための最初の相手の拠点（相手の拠点を通らずに着けて、本陣へつながった自分の軍の拠点と
--   通れるつながりで結ばれた拠点。無ければ、帰り道で相手の拠点を一番少なく通る道の最初の相手の拠点。相手の本陣は除く）のうち、
--   兵数が守備の兵数の SaisetsuzokuRate 倍以上の、道のりが一番近い拠点を攻める（再接続 Saisetsuzoku）。
--   攻められる拠点が無ければ、担当の拠点か道のりが一番近い自分の軍の拠点へ下がって（帰還 Kikan）待つ
--   （戦力不足 Senryoku、つなぎ直す拠点も無ければ経路なし KeiroNashi）。相手の拠点を飛び越えて帰らない
-- - TettaiGun の軍の攻略の部隊が、相手の拠点（本陣も通常拠点も。攻め先）を攻めている（中にいるか向かっている）間に
--   後方を失ったら撤退する（通常拠点は #102 の PM判断 2026-10-21 19:51 で足した）。後方は攻め先の手前の拠点（中にいれば
--   一つ前に着いた拠点、向かっていれば最後に着いた拠点）で、自分の軍の拠点でなくなるか、本陣へつながらなくなるか、
--   攻め先との間のつながりを通れなくなったら失ったとみなす。後方が分からなければ孤立で決める。攻め先が相手の拠点なことは
--   数えない（後方がつながっていれば攻め続ける）。孤立してつなぎ直すために向かう拠点（再接続）は攻め先に数えない
--   - 相手の拠点を通らずに本陣へつながった自分の軍の拠点へたどれれば（迂回路）、道のりが一番近い拠点へ下がる（撤退 Tettai）
--   - たどれなければ、帰り道を開く最初の相手の拠点を攻める（突破 Toppa。再接続と同じ選び方で、戦力は比べない）。
--     中にいる攻め先は突破の拠点にならない（元の攻め先に居残って攻め続けない。隣に本陣へつながった自分の軍の拠点があれば
--     そこへ撤退する）。向かう途中の攻め先は、帰り道を開く一番近い拠点なら突破する（すぐ近くの行き先を捨てて引き返さない）
--   - どちらも無ければ（落石など）、その場で待つ（経路なし KeiroNashi）。判断の間隔ごとに判断し直す
--   - 撤退と突破は、撤退の行き先に着くか突破の拠点を落とすまで続ける（途中で攻め先へ引き返さない）。その場で待つ間は、
--     後方が戻ったら（攻め先を攻め続けてよくなったら）やめ、攻め先が相手の拠点でなくなったらふだんの判断へ戻る
--   - 撤退と突破で動く部隊は、攻め先の中か、進む向きの後ろにいる相手との交戦と順番待ちから離れる（ridatsuAite・canRidatsu）。
--     離れた相手とは、行き先へ動いている間は離れたまま（元の交戦の相手に捕まり直さない）。進む向きの前にいる相手は、
--     帰り道を塞ぐ相手として戦う
-- - 部隊を失った上忍（decideJonin）は、本陣へつながった、安全な（攻める軍がいない、AnzenDistance の中に相手の部隊がいない）、
--   相手の拠点と危険な拠点を通り抜けずにたどれる自分の軍の通常拠点のうち、本陣からの道のりが一番近い拠点へ歩いて合流し
--   （Gouryu）、着いたらそこで防備する（Bobi。着いた後に危険になってもとどまる）。無ければ安全な本陣、それも無ければ
--   理由を付けてその場で待つ（たどれる拠点がすべて危険なら Kiken、たどれなければ KeiroNashi）。
--   首領と、挑発などで目的地を差し替えられた上忍は判断しない
--   今いる道が自分の軍を止める落石の岩で塞がれていれば、道の障壁（#129）の計算で求めた、岩を越えずに向かえる拠点（hashi）から
--   測る（岩の向こうの最後に着いた拠点へ引き返すとみなして、岩の手前で待ち続けない。#129 の PM判断 2026-10-22 09:45）
--   道の障壁を置いていなければ、hashi の代わりに岩（iwa）を受け、部隊と同じく今いる道に沿って岩を越えずに向かえる端から測る。
--   最後に着いた拠点の範囲の外からは次の拠点の中心へまっすぐ歩くので、まっすぐ向かう道筋が岩の並びを横切る拠点からは測らない
--   （部隊の massugu。#114 の PM判断 2026-10-27 13:51 の4。単騎の decideTanki も同じ）
-- - 選んだ行き先は、使えなくなるまで変えない（previous。同じ拠点の間を行き来しない）
-- - 向かえる合流先が無い（その場で待つ）ときの場面を、物理的に通れない道・相手の制圧・候補が全部危険に分け、候補ごとに
--   外した理由を求める（keiroShindan。#181 の経路なしの記録。判断は decideJonin のまま。通れないつながり・相手の拠点・
--   危険な拠点を通れるものとして扱い直したら使える候補ができるかで決める）
-- - 再編中断で合流先と同じ選び方で向かう部隊が、相手の制圧で向かえる合流先を失って待つ間だけ、率いる兵が残っていれば
--   孤立した攻略の部隊と同じ再接続・戦力不足の判断で動かす（decideSeiatsuSaisetsuzoku。#181 の比べる設定で、既定は使わない。
--   通れない道・候補が全部危険・両方・候補なし・上忍だけは今のまま待つ）
-- - 単騎で戦う上忍（decideTanki。#181 の PM判断 2026-10-22 18:42「兵力が尽きた生存将は戦い続ける」）。部隊を失った上忍のうち、
--   率いる兵も予備兵も無い上忍（突撃）は、攻略の部隊（兵数を比べない）と同じ判断で、到達できる相手の拠点へ進む（相手の拠点の先へは
--   進まない。孤立したら再接続か自分の軍の拠点へ下がる、敵軍は攻め先の後方を失ったら撤退・突破する、の #102 の決まりのまま）。
--   中にいる攻め先の後方は、部隊と同じく上忍の一つ前に着いた拠点（Jonin の prevKyoten。呼ぶ側が覚えて渡す）で見る（#102 の
--   PM判断 2026-10-28 09:45 の2。前は渡さなかったので、攻め先の中では孤立だけで決め、後方を奪い返されても攻め続けた）。
--   撤退か突破で行き先へ歩く間に、元の攻め先の中か後ろの相手と戦わないのは呼ぶ側（ridatsuAite・hanareteiru）
--   予備兵はあるが帰る道が無く待つ上忍（突破）は、相手の拠点を通らずに本陣へつながった自分の軍の拠点へたどれれば、危険でも
--   その拠点へ向かい、たどれなければ帰り道を開く最初の相手の拠点を攻める（撤退の突破と同じ選び方）。どちらも無ければ待つ。
--   通れないつながりと相手の拠点を飛び越えない
-- - 率いる部隊を失ったが、予備兵か合流中の増援がある上忍（増援 Zoen。#181 の PM判断 2026-10-23 00:38「補充へ帰らず、増援が将へ
--   駆けつける」）は、補充へ帰らずに、配置の部隊の方針と担当の拠点のまま（呼ぶ側が渡す。無ければ攻略）兵数を比べない部隊と同じ判断で
--   進軍・交戦を続ける（decideTanki の mode Zoen）。防衛の上忍の迎え撃ちは、担当の拠点の中心から GeigekiDistance の外にいれば
--   担当の拠点へ道に沿って向かい（相手の部隊は butai に残す）、中なら相手の部隊へ向かう。担当の拠点へたどれなければ迎え撃たない
-- - 増援の道筋（zoenMichi。#181 の PM判断 2026-10-23 00:38）。将（率いる部隊があれば部隊）の今の位置から、部隊の判断と同じ道のりの
--   測り方で、相手の拠点を通らずに自分の軍の本陣へ戻る道筋の点の並びを返す。本陣へたどれなければ孤立（#102 の攻略の部隊の孤立と同じ。
--   相手の拠点を通らずに本陣へつながった自分の軍の拠点へたどれない）として nil。増援はこの道筋の上に出て、道筋を逆にたどって将へ走る
-- - 走る増援の迂回路（zoenUkairo。#99）と、迂回路が無いのが岩のためだけか（zoenUkairoIwaDake）と、将へ向かえない増援が帰る道
--   （zoenKikan。本陣へもたどれる一番近い自分の軍の拠点へ）。#114 の PM判断 2026-10-27 11:46 の3。決まりは Zoen.luau の michiHandanOf

local Config = require("./Config")
local Gun = require("./Gun")
local Haichi = require("./Haichi")
local Heitansen = require("./Heitansen")
local MonMae = require("./MonMae")
local Rakuseki = require("./Rakuseki")

export type Params = Config.HoshinSection

-- 水平の位置。x は東、z は南が +（ワールドの座標）
export type Point = { x: number, z: number }

-- 守る置物（攻城兵器。#346）の場所と、画面に出す名前の符号（Heiki.nameFugoOf。部隊の詳細の「護衛 → {名前}」。無ければ理由だけ）
export type Okimono = { x: number, z: number, name: string? }

export type Kyoten = {
	id: string,
	-- 所属の軍。どちらにも属さない拠点は nil
	gun: Gun.Gun?,
	-- 中心の水平の位置
	x: number,
	z: number,
	-- 耐久の上限に対する割合（0〜1）
	taikyuRate: number,
	-- 範囲の中に攻める軍がいるか
	kogeki: boolean,
	-- 本陣か。省くと false（一覧に軍の本陣が無ければ、その軍の孤立と撤退を判断しない）
	honjin: boolean?,
	-- 守備の兵数（範囲の中の、拠点の軍の部隊の兵数の和）。省くと 0
	shubiHeisu: number?,
	-- 兵站だけでつながる隣の拠点 ID（配置の heitanTsunagari。#159 の PM判断 2026-11-21）。本陣へのつながり（honjinConnected）だけが
	-- 読み、道のり・今いる道・増援の経路（どれも Tsunagari の一覧だけを読む）には入らない。つながりの一覧ではなく拠点に持つのは、
	-- 歩く側がつながりの一覧を作り直す所（上忍の世界・増援の迂回路）で通れる道に化けないようにするため。省くと無い
	heitanTonari: { string }?,
	-- 孤立として扱わない拠点か（Stages.luau の koritsuNashi。#212、本人 2026-11-29。HoshinService がステージのどの拠点にも付ける）。
	-- 付いた拠点は、兵站線が切れていても本陣へつながった拠点（honjinConnected）に数える。一覧の部隊の軍の拠点に 1 つでも付いて
	-- いれば、部隊の孤立（isKoritsu）も判断しない（戦力不足で待たない。後方の拠点を取られた・つながりを塞がれた時の撤退は
	-- 今までどおり）。省くと今までどおり
	koritsuNashi: boolean?,
}

export type Tsunagari = {
	-- 両端の拠点 ID
	kyotenA: string,
	kyotenB: string,
	-- 道のり（スタッド）。省くと両端の拠点の中心の距離
	length: number?,
	-- 通れない軍（HoshinService は、兵站線で通れない軍に、落石の岩のある区間の両軍を足して渡す。#114 の PM判断 2026-10-24）
	blocked: { [Gun.Gun]: boolean }?,
	-- 兵站線で通れない軍（落石なら発動者の相手の軍だけ）。孤立・撤退の判断（兵站の見方）は、blocked の代わりにこれで測る
	-- （#114 の PM判断 2026-10-24 15:45「道を通れない」と「兵站が切れた」を分ける）。省くと blocked と同じ
	heitansen: { [Gun.Gun]: boolean }?,
	-- 道の経由点（kyotenA から kyotenB の順）。省くと両端の拠点の中心をまっすぐ結ぶ。拠点の外の部隊が今いる道を探すのに使う
	keiyuten: { Point }?,
}

-- 部隊が待つか動く理由（部隊の Attribute の Riyu。#119）。判断が返すもの
-- - Koryaku 攻略（相手の拠点へ向かうか、中で攻めている）
-- - Geigeki 迎え撃ち（担当の拠点の範囲の中に入ったか、持ち場に近づいた相手の部隊へ向かう）
-- - Kyuen 救援（救援が要る自分の軍の拠点へ向かうか、中にいる）
-- - Shubi 守備（担当の拠点か自分の軍の拠点にとどまる）
-- - Kikan 帰還（担当の拠点か自分の軍の拠点へ戻る）
-- - Saisetsuzoku 再接続（孤立した部隊が、つなぎ直すための相手の拠点へ向かうか、中で攻めている）
-- - Senryoku 戦力不足（孤立して、つなぎ直す拠点を攻める兵数が無いので、自分の軍の拠点で待つ）
-- - Tettai 撤退（攻め先の後方を失い、本陣へつながった自分の軍の拠点へ下がる）
-- - Toppa 突破（攻め先の後方を失い、帰り道を開く最初の相手の拠点へ向かうか、中で攻めている）
-- - KeiroNashi 経路なし（行ける先が無いので待つ）
-- - Dakkai 奪回（防衛・救援の部隊が、相手の軍に取られた担当の拠点へ向かうか、中で攻めている。#102 の PM判断 2026-10-28 09:45 の1）
-- - Goei 護衛（守られている攻城兵器のそばへ向かうか、そばにとどまっている。#346）
-- 部隊を出し入れするサービスが足すもの
-- - Junban 交戦の順番待ち、Senpuku 潜伏（潜んでいる伏兵部隊）、Sashikae 目的地の差し替え（秘計・窓口）、
--   Teishi 判断の停止（窓口の SetHoshinAI false）
-- - Saihen 再編（軍団の帳簿で、上忍が再編先にとどまって部隊を立て直している。#181）、
--   SaihenChudan 再編中断（再編先を失ったなどで、上忍が部隊を率いて選び直した拠点へ向かうか、向かえずに待つ。#181）
-- - Erabinaoshi 選び直し（目的地の差し替えを外した部隊が、次の判断を待っている。再編を終えた直後など。#181。releasedRiyuOf）
export type Riyu =
	"Koryaku"
	| "Geigeki"
	| "Kyuen"
	| "Shubi"
	| "Kikan"
	| "Saisetsuzoku"
	| "Senryoku"
	| "Tettai"
	| "Toppa"
	| "KeiroNashi"
	| "Dakkai"
	| "Goei"
	| "Junban"
	| "Senpuku"
	| "Sashikae"
	| "Teishi"
	| "Saihen"
	| "SaihenChudan"
	| "Erabinaoshi"

-- 部隊を失った上忍が待つか動く理由（上忍の Attribute の Riyu。#119）
-- - Gouryu 合流（防備する拠点へ歩いている）、Bobi 防備（着いた拠点にとどまる）、
--   KeiroNashi 経路なし（たどれる本陣へつながった拠点が無い）、Kiken 危険（たどれる拠点がすべて危険）、
--   Chohatsu 挑発（目的地を差し替えられて誘い出されている）、Teishi 判断の停止（窓口の SetHoshinAI false）
-- 上忍の Attribute の Jotai（動きのコード）は、Gouryu・Bobi・Chohatsu と単騎の動きの理由（Koryaku・Geigeki・Kyuen・Saisetsuzoku・
-- Toppa・Tettai・Kikan。#181。増援を待つ防衛・救援の上忍の Dakkai も）ならそのコード、ほかは Taiki（その場で待つ）。
-- 決めるのは ButaiJotai.joninJotaiCodeOf
export type JoninRiyu = "Gouryu" | "Bobi" | "KeiroNashi" | "Kiken" | "Chohatsu" | "Teishi"

-- 優先の攻略目標を外した理由。Shozoku は相手の軍の拠点でなくなった（落とした）、KeiroNashi は今の位置からたどれない、
-- Fumei は拠点の一覧に無い
export type YusenKaijo = "Shozoku" | "KeiroNashi" | "Fumei"

-- 判断の結果。Kyoten は拠点を目指す（next は次に向かう拠点。道筋の上で着いていれば nil）、
-- Butai は相手の部隊を迎え撃つ、Stay はその場にとどまる。riyu は待つか動く理由。
-- tettai は撤退の続き（撤退・突破と、撤退の途中の経路なし）の判断か。行き先に着くまで続ける。
-- semesaki は撤退の続きの判断で、後方を失った攻め先（相手の本陣か通常拠点。分かれば。経路なしで待つ間に後方が戻ったかを見る。
-- 離れる相手を決めるときの、元の攻め先）。
-- 防衛の迎え撃ち（理由は Geigeki）は、担当の拠点へ道に沿って向かう間（担当の拠点から離れている）は Kyoten に迎え撃つ相手の butai と
-- position を残す（#102 の PM判断 2026-10-28 09:45 の3。前は増援を待つ防衛の上忍だけ）。増援を待つ防衛の上忍の迎え撃ち
-- （decideTanki の mode Zoen）は、Butai でも kyoten に担当の拠点を添える
export type Decision = {
	kind: "Kyoten" | "Butai" | "Stay",
	kyoten: string?,
	next: string?,
	butai: string?,
	-- 段の目標の将へ向かう判断（shoMokuhyoOf）の、将のキャラクター ID（部隊を失った将は butai が nil になるので、こちらで見分ける）
	sho: string?,
	position: Point?,
	riyu: Riyu?,
	tettai: boolean?,
	semesaki: string?,
	-- 優先の攻略目標（部隊の yusen）を、この判断で外した理由。外していなければ nil（yusen を渡していない判断も nil）。
	-- 呼ぶ側は、これが付いた判断の後は yusen を渡さない
	yusenKaijo: YusenKaijo?,
	-- 護衛の判断（理由 Goei。#346）で守る置物（攻城兵器）の場所と名前。position は置物の手前の止まる場所なので、置物の中心は
	-- ここから読む。ほかの判断は nil
	okimono: Okimono?,
}

-- 方針で動かす部隊
export type Butai = {
	id: string,
	gun: Gun.Gun,
	position: Point,
	hoshin: Haichi.Hoshin,
	-- 担当の拠点（配置で始まる拠点）
	tanto: string,
	-- 最後に着いた拠点
	kyoten: string?,
	-- 向かっている拠点。拠点へ向かっていなければ nil
	mokutekiKyoten: string?,
	-- 最後に着いた拠点の範囲の中にとどまっているか
	atKyoten: boolean,
	-- 兵数。省くと、孤立したときに守備の兵数と比べない（攻める）
	heisu: number?,
	-- 最後に着いた拠点の一つ前に着いた拠点（中にいる攻め先の後方）。分からなければ nil
	prevKyoten: string?,
	-- 前の判断（選んだ行き先を、使えなくなるまで変えない）
	previous: Decision?,
	-- 優先の攻略目標の拠点 ID（攻略の部隊だけ。配置の yusen）。外した後と、書いていない部隊は nil
	yusen: string?,
	-- yusen の拠点にとどまるか（配置の yusenTodomaru。#159 の本人の依頼 2026-11-24）。true なら、孤立・撤退・突破を判断せず、
	-- yusen の拠点が相手の軍の拠点でなくなっても（落とした後も）そこを目指してとどまる（decide）
	todomaru: boolean?,
	-- yusen の拠点へ突っ込むか（配置の tokko。#507）。true なら、途中の拠点の持ち主によらず（相手の軍の拠点も通り抜けて）yusen の
	-- 拠点を目指す。持ち場の次に、兵器・罠・孤立・撤退より先に見る（decide）
	tokko: boolean?,
	-- 戦線の攻める先の並び（攻略の部隊だけ。配置の sensen。#243）。書いていない部隊は nil で、今までどおりの選び方
	sensen: { string }?,
	-- 戦線の並びの拠点のうち、門が閉じているので今は攻める先にしない拠点（配置の sensenMon の門が閉じている拠点。#268）。
	-- 攻める先がこの表にあれば、たどれても攻めず、並びの中の待つ拠点で待つ。省くと今までどおり
	sensenTojita: { [string]: boolean }?,
	-- 待たずに攻める部隊か（配置の matanai。#704）。true なら、戦線の攻める先へたどれない間、待つ拠点へ下がる前に、並びに無い
	-- 拠点も入れて、道のりが一番近い相手の拠点を攻める（decide）。省くと今までどおり
	matanai: boolean?,
	-- 戦線の並びを順に取り切る部隊か（段の効果 TaiIdo の欄 torikiru。#709）。true なら、並びに自分の軍の物でない拠点が残る間は
	-- 段の目標の将（shoMokuhyo）へ向かわず、先に拠点を落とす。全部取ったら、matanai でも並びの外へ攻めに出ず、並びの一番後ろの
	-- 拠点にとどまる（decide）。省くと今までどおり
	torikiru: boolean?,
	-- 閉じた門の手前（待たずに攻める部隊 matanai にだけ渡す。#705）。攻められる相手の拠点が無い間、待つ拠点でなく、先の拠点を塞ぐ門の
	-- 手前で開くのを待つ（MonMae.erabu）。省くか空なら、今までどおり待つ拠点で待つ
	monMae: { MonMae.Mae }?,
	-- 壊しに行く攻城兵器の場所（攻略の部隊だけ。配置の heiki の兵器が出て守られている間だけ渡す。#244）。渡さない間は nil で、
	-- 今までどおりの選び方
	heiki: Point?,
	-- 持ち場で待つ部隊（配置の mochiba。#367）の持ち場の場所。待つ間（段の効果 Ugokidasu で動き出すまで）だけ渡す。渡されている
	-- 間は、配置の方針・兵器・罠の置物・戦線のどの判断より先に、持ち場にとどまって守る（mochibaOf）。渡さない間は nil で、
	-- 今までどおりの判断
	mochiba: Point?,
	-- 持ち場で待つ間、範囲に入った相手も迎え撃つ拠点 ID（配置の mochibaKyoten。本人 2026-12-16）。mochiba と一緒に渡す。
	-- 相手の部隊の naka にこの拠点があれば、MochibaGeigeki の外でも迎え撃つ。省くと今までどおり
	mochibaKyoten: string?,
	-- 守られている攻城兵器の、手前の拠点 ID → 兵器の場所と名前（兵器を持つ軍の部隊にだけ渡す。#244）。戦線の拠点で待つ部隊は、
	-- 待つ拠点がこの表にあれば兵器のそばで護衛する（#346）。渡さない間と、表に無い拠点で待つ間は、今までどおりの選び方
	heikiMachi: { [string]: Okimono }?,
	-- 先に壊しに行く罠の置物の場所（#289。味方の軍が知っている罠の置物が立っていて、行き先への道筋がその地域に入り、地域を
	-- 横切らずに置物へ向かえる間だけ渡す。Wana.luau）。渡さない間は nil で、今までどおりの判断
	wana: Point?,
	-- 今の段の目標で撃破する相手の軍の将のうち、姿を現している将（#274。段の条件の上忍の撃破の対象から、まだ着いていない・
	-- 潜んでいる伏兵部隊を率いる・倒れた・消えた将を除いたもの。戦線の並びのある攻略の部隊にだけ渡す）。渡さない間は nil で、
	-- 今までどおりの選び方
	shoMokuhyo: { ShoMokuhyo }?,
	-- 自分の戦線の部隊（同じ軍で同じ戦線の並びの部隊）の兵数の合計（#274 の PM判断 2026-12-04 20:05。段の目標の将の部隊の兵と比べる。
	-- Hoshin.sensenHeiOf）。渡さなければ自分の部隊の兵数で比べる
	sensenHei: number?,
	-- 今の位置から、自分の軍を止める落石の岩を越えずに向かえる拠点と道のり（上忍の hashi。道の障壁の計算 MichiShoheki.hashiOf で
	-- 求める。部隊は渡さず、iwa から道に沿って求める）
	hashi: { [string]: number }?,
	-- 自分の軍を止める落石の岩（岩を落とした区間と岩の並び。#99 の PM判断 2026-10-23 15:45）。hashi を渡していなければ、今いる道に
	-- 岩があるとき、道に沿って岩を越えずに向かえる端の拠点から測る（岩の向こうの最後にいた拠点へ引き返すとみなさない）。
	-- まっすぐ向かう拠点（最後にいた拠点・向かっている拠点）と迎え撃つ相手の部隊は、まっすぐ向かう道筋が岩の並びを横切らない
	-- ものだけにする。省くか空なら今までどおり
	iwa: { Rakuseki.Fusagi }?,
	-- 今の位置から to へまっすぐ向かう部隊のデータの道筋が、自分の軍を止める落石の岩の並びを横切るか。省くと iwa の並びを
	-- 線分で見る（HoshinService は、道の障壁を置いている間は、障壁の範囲の中だけを通るように直した道筋で見る関数を渡す）
	yokogiru: ((to: Point) -> boolean)?,
	-- 拠点の外にいるとき、今いる道の両端を、位置に一番近い端が相手の拠点でも両方とも測り始めに入れるか（将へ走る増援。#114 の
	-- PM判断 2026-10-27 11:46 の3。増援は拠点を攻めないので、相手の拠点の手前にいても、道に沿って相手の拠点から離れる側の端へ
	-- 向かえる。相手の拠点は今までどおり通り抜けない）。省くと今までどおり（一番近い端が相手の拠点なら、その拠点だけ）
	ryotan: boolean?,
	-- 最後に着いた拠点の範囲の外からは、道に沿わずに次の拠点の中心へまっすぐ歩くか（部隊を失った上忍のデータ。HoshinService の
	-- routeOf）。渡すと、範囲の外にいる間は、今いる道の両端と岩を越えずに向かえる端（iwaHashiOf）も、まっすぐ向かう道筋が自分の軍を
	-- 止める落石の岩の並びを横切る拠点を測り始めに入れない（#114 の PM判断 2026-10-27 13:51 の4。曲がった道の角の岩の並びの端の
	-- そばでは、道に沿った側と岩の並びの側が食い違い、岩の端にかかる向きの端へ歩いて岩の手前で止まり続けた）。省くと今までどおり
	massugu: boolean?,
	-- 道に沿って進む部隊（段の効果 TaiIdo の hashiru と、直行 ChokkoService。#682）の、道の上とみなす離れの上限（スタッド）。渡すと、
	-- 今いる道からこの内にいる間は、今いる道の両端だけを測り始めに入れる（最後にいた拠点・向かっている拠点へまっすぐ向かわない。
	-- U 字の道では、まっすぐの距離の近い拠点が尾根の向こうにある）。目指す拠点でない拠点の範囲に入ったら、中心まで歩かずにそこから
	-- 測る（通り抜ける拠点の中心で止まらない）。省くと今までどおり
	michizoi: number?,
}

-- 段の目標の将（#274）。id は将のキャラクター ID、butai は率いている部隊（部隊を失った将は nil。ミニマップの行き先に出す）、
-- heisu は率いている部隊の兵数（部隊を失った将は 0。省くと 0）
export type ShoMokuhyo = {
	id: string,
	position: Point,
	butai: string?,
	heisu: number?,
}

-- 戦線の部隊の兵数の合計に数える部隊（sensenHeiOf）
export type SensenHei = {
	gun: Gun.Gun,
	sensen: { string }?,
	heisu: number,
}

-- 迎え撃つ候補の部隊（潜んでいる伏兵部隊は入れない）
export type Teki = {
	id: string,
	gun: Gun.Gun,
	position: Point,
	-- 範囲の中にいる拠点 ID の集合（防衛の部隊の担当の拠点と持ち場。HoshinService が渡す。#523 #644）。省くとどの範囲にもいない
	naka: { [string]: boolean }?,
}

-- 拠点までの道のりと、そこへ向かう最初の一歩（次の拠点）
export type Reach = {
	distance: number,
	next: string?,
}

-- 部隊を失った上忍
export type Jonin = {
	id: string,
	gun: Gun.Gun,
	position: Point,
	-- 首領か（首領は本陣の範囲にとどまるので判断しない）
	shuryo: boolean?,
	-- 最後に着いた拠点（部隊を失ったときは、部隊が最後に着いた拠点）
	kyoten: string?,
	-- 歩いて向かっている拠点。向かっていなければ nil
	mokutekiKyoten: string?,
	-- 最後に着いた拠点の範囲の中にいるか
	atKyoten: boolean,
	-- 秘計の挑発などで目的地を差し替えられているか
	override: boolean?,
	-- 最後に着いた拠点の一つ前に着いた拠点（中にいる攻め先の後方。単騎の判断 decideTanki が部隊の prevKyoten として使う。#102 の
	-- PM判断 2026-10-28 09:45 の2）。分からなければ nil（攻め先の中では孤立で決める）
	prevKyoten: string?,
	-- 前の判断
	previous: JoninDecision?,
	-- 道の障壁（#129）の上で、今の位置から自分の軍を止める落石の岩を越えず、ほかの拠点を通らずに向かえる拠点と、その中心までの
	-- 道のり（MichiShoheki.hashiOf）。今いる道が自分の軍に塞がれているときだけ、これを測り始めにする（岩のどちら側にいるかで
	-- 向かえる端を決める。#129 の PM判断 2026-10-22 09:45）。省くと今までどおり（塞がれた道では最後に着いた拠点へ引き返す）
	hashi: { [string]: number }?,
	-- 自分の軍を止める落石の岩（部隊の iwa と同じ。HoshinService は道の障壁を置いていないときだけ渡す）。hashi が無ければ、部隊と
	-- 同じく、今いる道に岩があれば道に沿って岩を越えずに向かえる端の拠点から測り、まっすぐ向かう拠点は岩を横切らないものだけにする
	-- （#114 の PM判断 2026-10-27 11:46 の4。障壁が無いと hashi が無く、岩の向こうの最後に着いた拠点へ向かって岩の手前で待ち続けた）
	iwa: { Rakuseki.Fusagi }?,
}

-- 部隊を失った上忍の判断。Kyoten は拠点へ歩く（next は次に向かう拠点。着いていれば nil）、Stay はその場で待つ
export type JoninDecision = {
	kind: "Kyoten" | "Stay",
	kyoten: string?,
	next: string?,
	riyu: JoninRiyu?,
}

-- 部隊を失った上忍の合流先の候補を外した理由（keiroShindan。#181 の経路なしの記録）。孤立・通れないつながりの先・
-- 相手の拠点の先・危険な自分の軍の拠点の先・どれか1つでは足りない・危険
export type KouhoRiyu = "Koritsu" | "Tsukodome" | "Seiatsu" | "KikenKeiyu" | "Fukugo" | "Kiken"

-- 向かえる合流先が無いときの場面（keiroShindan）。物理的に通れない道・相手の制圧で届かない・候補が全部危険と、
-- 通れない道と制圧の両方・どれを戻しても候補が無い
export type Bamen = "Tsukodome" | "Seiatsu" | "Kiken" | "Fukugo" | "Nashi"

-- 経路なしの診断。decision は decideJonin と同じ判断、bamen は向かえる先が無いときの場面（向かえれば nil）、
-- kouho は自分の軍の拠点 ID から引く候補を外した理由（使える候補は入れない）、torikaeshi は場面が制圧のとき、
-- 取り返せば合流先に使える拠点ができる相手の拠点（一覧の順）
export type KeiroShindan = {
	decision: JoninDecision,
	bamen: Bamen?,
	kouho: { [string]: KouhoRiyu },
	torikaeshi: { string },
}

-- 相手の制圧で切れた後の再接続（decideSeiatsuSaisetsuzoku）の判断。shindan は合流先の判断の診断（decision が帳簿の再編先に
-- 渡す合流先の判断）、saisetsuzoku は再接続の判断（Saisetsuzoku・Kikan・Senryoku）。使わなければ nil で、合流先の判断に沿って動く
export type SeiatsuSaisetsuzoku = {
	shindan: KeiroShindan,
	saisetsuzoku: Decision?,
}

-- 増援の道筋（zoenMichi）。kyoten は道筋の終わりの自分の軍の拠点（ふだんは本陣）、points は将の位置（最初の点）から
-- その拠点の中心（最後の点）までの点の並び（拠点の中心とつながりの経由点。拠点の中から出るときは中心を通らない）
export type ZoenMichi = { kyoten: string, points: { Point } }

-- 将へ向かえない増援が帰る道（zoenKikan。#114 の PM判断 2026-10-27 11:46 の3）。kyoten は帰る自分の軍の拠点、points は増援の
-- 位置（最初の点）からその拠点の中心（最後の点）までの点の並び、tochaku はもうその拠点の中にいるか（点は増援の位置だけ）
export type ZoenKikan = { kyoten: string, points: { Point }, tochaku: boolean }

-- 増援で進軍を続ける上忍（decideTanki の mode Zoen）が使う、配置の部隊の方針と担当の拠点。yusen は配置の部隊の優先の攻略目標
-- （外していない間だけ渡す。増援と突撃の攻略の上忍が、率いていた部隊と同じ拠点を目指し続ける）
-- todomaru は配置の部隊の yusenTodomaru（部隊を失っても yusen の拠点にとどまる）。sensen は配置の部隊の戦線の攻める先の並び
-- （#243。部隊を失っても、率いていた部隊と同じ戦線の拠点を攻め、同じ拠点で待つ）
-- mochiba は配置の部隊の持ち場の場所（#367。持ち場で待つ間だけ渡す。部隊を失っても、動き出すまで持ち場にとどまる）
export type TankiHoshin = {
	hoshin: Haichi.Hoshin,
	tanto: string,
	yusen: string?,
	todomaru: boolean?,
	tokko: boolean?,
	sensen: { string }?,
	sensenTojita: { [string]: boolean }?,
	matanai: boolean?,
	-- 戦線の並びを順に取り切る部隊か（Butai の torikiru。#709）
	torikiru: boolean?,
	mochiba: Point?,
	mochibaKyoten: string?,
	-- 道に沿って進む部隊の、道の上とみなす離れの上限（Butai の michizoi。#682）
	michizoi: number?,
}

-- 戦線の攻める先（sensenOf）。saki は並びの中で、まだ部隊の軍の拠点でない最初の拠点（全部が部隊の軍の拠点なら nil）、
-- tadoreru は saki へ今の位置からたどれるか（たどれれば攻める）、machi は攻めない間に待つ拠点（並びの中の、たどれる部隊の軍の
-- 拠点のうち一番後ろ。攻める間と、そういう拠点が無ければ nil）
export type Sensen = {
	saki: string?,
	tadoreru: boolean,
	machi: string?,
}

-- 撤退か突破で動く部隊の、今の交戦の相手か手前で待たせている交戦中の相手（ridatsuAite）。inSemesaki は相手が元の攻め先の
-- 範囲の中にいるか
export type RidatsuAite = {
	id: string,
	position: Point,
	inSemesaki: boolean,
}

-- 交戦と順番待ちから離れるか（ridatsuAite の結果）。hanareru は今の交戦と順番待ちから離れるか、aite は撤退の続きの間
-- 離れたままにする相手の部隊 ID
export type Ridatsu = {
	hanareru: boolean,
	aite: { [string]: boolean },
}

-- 待たずに攻める部隊の、途中の交戦の切り上げ（kiriageOf の結果。#704）。saki は行き先の拠点 ID（将へ向かう間は、将の
-- キャラクター ID）、hanareru は今の交戦から離れるか、aite は行き先が替わるまで離れたままにする相手の部隊 ID、kaishi は出撃メンバーが遠くにいる
-- まま、行き先の外の相手と組み始めた時刻（組んでいなければ nil）
export type Kiriage = {
	saki: string,
	hanareru: boolean,
	aite: { [string]: boolean },
	kaishi: number?,
}

-- 護衛する部隊から見た相手の軍の部隊（goeiOf。#346）。kosen は今その部隊と交戦しているか
export type GoeiAite = {
	id: string,
	position: Point,
	kosen: boolean,
}

-- 護衛する部隊の交戦の扱い（goeiOf の結果。#346）。soba は兵器のそば（GoeiHankei の内）にいるか、hanareru は今の交戦を
-- 切り上げるか、hanarete は交戦を始めないままにする相手の部隊 ID、hajimeru は今すぐ交戦を始める相手の部隊 ID（どれも渡した順）
export type Goei = {
	soba: boolean,
	hanareru: boolean,
	hanarete: { string },
	hajimeru: { string },
}

-- 撤退か突破で行き先へ歩く単騎の上忍が、戦いから離れた相手（hanareteiru。#102 の PM判断 2026-10-28 09:45 の2）。aite は離れたまま
-- にする相手の部隊 ID か上忍のキャラクター ID、untilTime はその期限（os.clock。呼ぶ側が判断の間隔ごとに延ばす）
export type TankiRidatsu = {
	untilTime: number,
	aite: { [string]: boolean },
}

local Hoshin = {}

-- 理由の一覧（窓口と表示の確かめに使う）
Hoshin.riyuList = {
	"Koryaku",
	"Geigeki",
	"Kyuen",
	"Shubi",
	"Kikan",
	"Saisetsuzoku",
	"Senryoku",
	"Tettai",
	"Toppa",
	"KeiroNashi",
	"Dakkai",
	"Goei",
	"Junban",
	"Senpuku",
	"Sashikae",
	"Teishi",
	"Saihen",
	"SaihenChudan",
	"Erabinaoshi",
} :: { Riyu }
Hoshin.joninRiyuList = { "Gouryu", "Bobi", "KeiroNashi", "Kiken", "Chohatsu", "Teishi" } :: { JoninRiyu }
Hoshin.kouhoRiyuList = { "Koritsu", "Tsukodome", "Seiatsu", "KikenKeiyu", "Fukugo", "Kiken" } :: { KouhoRiyu }
Hoshin.bamenList = { "Tsukodome", "Seiatsu", "Kiken", "Fukugo", "Nashi" } :: { Bamen }

-- 目的地の差し替え（HoshinService の override）を外した部隊の、次の判断までの理由（#181）。hoshin は方針で動く部隊か、
-- enabled は方針の判断が動いているか。方針で動く部隊は、判断が動いていれば選び直し（Erabinaoshi）、止めていれば停止（Teishi。
-- 呼ぶ側はその場で止める）。方針で動かさない部隊は理由を外す（nil）。外した差し替えの理由と目指す拠点を残さず、
-- 次の判断の理由（攻略など）を、実際に動き出す前に先回りして書かない
function Hoshin.releasedRiyuOf(hoshin: boolean, enabled: boolean): Riyu?
	if not hoshin then
		return nil
	end
	return if enabled then "Erabinaoshi" else "Teishi"
end

local function distance(ax: number, az: number, bx: number, bz: number): number
	local dx, dz = bx - ax, bz - az
	return math.sqrt(dx * dx + dz * dz)
end

local function indexById(kyotenList: { Kyoten }): { [string]: Kyoten }
	local byId: { [string]: Kyoten } = {}
	for _, kyoten in kyotenList do
		byId[kyoten.id] = kyoten
	end
	return byId
end

-- 位置に一番近い拠点の ID。拠点が無ければ nil
function Hoshin.nearestKyoten(kyotenList: { Kyoten }, position: Point): string?
	local best: string? = nil
	local bestDistance = math.huge
	for _, kyoten in kyotenList do
		local gap = distance(position.x, position.z, kyoten.x, kyoten.z)
		if gap < bestDistance then
			best = kyoten.id
			bestDistance = gap
		end
	end
	return best
end

-- 拠点 ID から、gun が通れるつながりでつながった先の拠点 ID とその道のりの一覧を引く。表に無い拠点を指すつながりは無視する
local function neighborsOf(
	byId: { [string]: Kyoten },
	tsunagariList: { Tsunagari },
	gun: Gun.Gun
): { [string]: { { id: string, length: number } } }
	local neighbors: { [string]: { { id: string, length: number } } } = {}
	for _, tsunagari in tsunagariList do
		local a, b = byId[tsunagari.kyotenA], byId[tsunagari.kyotenB]
		local blocked = tsunagari.blocked
		if a and b and not (blocked and blocked[gun]) then
			local length = tsunagari.length or distance(a.x, a.z, b.x, b.z)
			neighbors[a.id] = neighbors[a.id] or {}
			neighbors[b.id] = neighbors[b.id] or {}
			table.insert(neighbors[a.id], { id = b.id, length = length })
			table.insert(neighbors[b.id], { id = a.id, length = length })
		end
	end
	return neighbors
end

-- initial の拠点から始めて、道のりの一番短い拠点を毎回探して確定する（ダイクストラ法。拠点の数は少ない）。
-- gun の拠点からだけ先へ進む。start を渡すと、その拠点は軍に関係なく先へ進める（中にとどまっている拠点）。tooru を渡すと、
-- どの拠点からも軍に関係なく先へ進める（突っ込む部隊。#507）。
-- 先へ進むとき、start から出る最初の一歩はその隣の拠点、ほかは最初の一歩を受け継ぐ
local function search(
	byId: { [string]: Kyoten },
	neighbors: { [string]: { { id: string, length: number } } },
	gun: Gun.Gun,
	initial: { [string]: Reach },
	start: string?,
	tooru: boolean?
): { [string]: Reach }
	local result: { [string]: Reach } = table.clone(initial)
	local done: { [string]: boolean } = {}
	while true do
		local current: string? = nil
		local currentDistance = math.huge
		for id, entry in result do
			if not done[id] and entry.distance < currentDistance then
				current = id
				currentDistance = entry.distance
			end
		end
		if not current then
			break
		end
		local id = current :: string
		done[id] = true
		if id ~= start and byId[id].gun ~= gun and not tooru then
			continue
		end
		for _, neighbor in neighbors[id] or {} do
			local total = currentDistance + neighbor.length
			local known = result[neighbor.id]
			if not done[neighbor.id] and (not known or total < known.distance) then
				local first = if id == start then neighbor.id else result[id].next
				result[neighbor.id] = { distance = total, next = first }
			end
		end
	end
	return result
end

-- 軍 gun の部隊が拠点 from の中にとどまっているとき、つながりをたどって行ける拠点ごとの、道のりと次の拠点を返す。
-- from 自身は道のり 0 で次の拠点は nil。from は相手の軍の拠点でも先へ進める。from 以外では gun の拠点からだけ先へ進む
-- （相手の軍と無所属の拠点には入れるが、その先へは進まない）。gun が通れないつながりは通らない。tooru を渡すと、相手の軍と
-- 無所属の拠点の先へも進む（突っ込む部隊。#507）
function Hoshin.reach(
	kyotenList: { Kyoten },
	tsunagariList: { Tsunagari },
	gun: Gun.Gun,
	from: string,
	tooru: boolean?
): { [string]: Reach }
	local byId = indexById(kyotenList)
	if not byId[from] then
		return {}
	end
	local initial = { [from] = { distance = 0, next = nil } }
	return search(byId, neighborsOf(byId, tsunagariList, gun), gun, initial, from, tooru)
end

-- 軍 gun の部隊が拠点の外（拠点の間）にいるとき、つながりをたどって行ける拠点ごとの、道のりと次の拠点を返す。
-- sources は、部隊がまっすぐ向かえる拠点と、そこまでの距離。その拠点へ向かってから、gun の拠点からだけ先へ進む。
-- 次の拠点は、最初にまっすぐ向かう拠点。tooru は Hoshin.reach と同じ
function Hoshin.reachFrom(
	kyotenList: { Kyoten },
	tsunagariList: { Tsunagari },
	gun: Gun.Gun,
	sources: { [string]: number },
	tooru: boolean?
): { [string]: Reach }
	local byId = indexById(kyotenList)
	local initial: { [string]: Reach } = {}
	for id, length in sources do
		if byId[id] then
			initial[id] = { distance = length, next = id }
		end
	end
	return search(byId, neighborsOf(byId, tsunagariList, gun), gun, initial, nil, tooru)
end

-- たどれる拠点 target を目指す判断。中にとどまっている拠点なら next は nil
local function toward(reach: { [string]: Reach }, target: string, riyu: Riyu?): Decision
	local entry = reach[target]
	return {
		kind = "Kyoten",
		kyoten = target,
		next = if entry then entry.next else target,
		butai = nil,
		position = nil,
		riyu = riyu,
	}
end

-- その場にとどまる判断
local function stay(riyu: Riyu?): Decision
	return { kind = "Stay", kyoten = nil, next = nil, butai = nil, position = nil, riyu = riyu }
end

-- 撤退の続きの判断にする。semesaki は後方を失った攻め先
local function asTettai(decision: Decision, semesaki: string?): Decision
	decision.tettai = true
	decision.semesaki = semesaki
	return decision
end

-- 防衛の部隊 butai（増援で進軍を続ける防衛の上忍も。decideTanki の mode Zoen）が、担当の拠点 tanto の範囲の
-- 中に入った相手の部隊 target を迎え撃つ判断（#644）。担当の拠点から離れた所から、相手の部隊へまっすぐ向かわない（道の無い所を横切って
-- 近道しない。#181 の 10/23 に上忍に入れた決まりを、#102 の PM判断 2026-10-28 09:45 の3「増援合流で再編した防衛部隊も、担当拠点
-- から離れている間は単騎と同じ道路沿い帰還を先に行う」で部隊にも使う。配置の部隊も増援の合流で作り直した部隊も同じ決まりなので、
-- 合流の前後で向かう道筋が変わらない）
-- - 担当の拠点の中か、担当の拠点の中心から GeigekiDistance の中にいれば、相手の部隊の今の位置へ
--   まっすぐ向かう（kind Butai）
-- - その外にいれば、担当の拠点へ道に沿って向かう（kind Kyoten、理由は Geigeki のまま。butai と position も残す。範囲に入れば相手へ）
-- - その外で担当の拠点へたどれなければ nil（迎え撃たない。呼ぶ側が担当の拠点か道のりが一番近い自分の軍の拠点へ戻す）
local function boeiGeigeki(butai: Butai, tanto: Kyoten, target: Teki, reach: { [string]: Reach }, p: Params): Decision?
	local position = { x = target.position.x, z = target.position.z }
	local naka = butai.atKyoten and butai.kyoten == tanto.id
	if naka or distance(butai.position.x, butai.position.z, tanto.x, tanto.z) <= p.GeigekiDistance then
		return {
			kind = "Butai",
			kyoten = nil,
			next = nil,
			butai = target.id,
			position = position,
			riyu = "Geigeki",
		}
	end
	if not reach[tanto.id] then
		return nil
	end
	local decision = toward(reach, tanto.id, "Geigeki")
	decision.butai = target.id
	decision.position = position
	return decision
end

-- 候補の拠点のうち、道のりが一番近いもの。同じ道のりなら一覧の先の拠点。たどれる候補が無ければ nil
local function closest(kyotenList: { Kyoten }, reach: { [string]: Reach }, accept: (Kyoten) -> boolean): string?
	local best: string? = nil
	local bestDistance = math.huge
	for _, kyoten in kyotenList do
		local entry = reach[kyoten.id]
		if entry and accept(kyoten) and entry.distance < bestDistance then
			best = kyoten.id
			bestDistance = entry.distance
		end
	end
	return best
end

-- 並びを順に取り切る部隊（torikiru。#709）が、拠点 mezasu へたどれない間に先に落とす相手の拠点。今の位置からの道のりと、そこから mezasu
-- までの道のり（拠点の持ち主を見ない）の和が一番短い物を、accept が true の拠点から選ぶ（一番近い拠点で選ぶと、行き先と逆の拠点へ
-- 引き返すことがある）
local function michiAkeOf(
	kyotenList: { Kyoten },
	tsunagariList: { Tsunagari },
	reach: { [string]: Reach },
	gun: Gun.Gun,
	mezasu: string,
	accept: (Kyoten) -> boolean
): string?
	local saki = Hoshin.reach(kyotenList, tsunagariList, gun, mezasu, true)
	local best: string? = nil
	local bestDistance = math.huge
	for _, kyoten in kyotenList do
		local koko, soko = reach[kyoten.id], saki[kyoten.id]
		if koko and soko and accept(kyoten) and koko.distance + soko.distance < bestDistance then
			best, bestDistance = kyoten.id, koko.distance + soko.distance
		end
	end
	return best
end

-- 拠点 a と b を結ぶつながりが、軍 gun にとって塞がれているか（つながりが無ければ false）
local function blockedBetween(tsunagariList: { Tsunagari }, a: string, b: string, gun: Gun.Gun): boolean
	for _, tsunagari in tsunagariList do
		local same = (tsunagari.kyotenA == a and tsunagari.kyotenB == b)
			or (tsunagari.kyotenA == b and tsunagari.kyotenB == a)
		if same then
			local blocked = tsunagari.blocked
			return blocked ~= nil and blocked[gun] == true
		end
	end
	return false
end

-- 位置が今いる道。tsunagari はそのつながり、toA・toB は道へ出てから道に沿って両端の拠点（kyotenA・kyotenB）の中心へ
-- 着くまでの道のり、gap は道へ出るまでの距離
type Michi = { tsunagari: Tsunagari, toA: number, toB: number, gap: number }

-- 位置から見た道 tsunagari（両端の拠点の中心と経由点を結んだ線）。道のりは、道へ出る距離と、道に沿った長さ（つながりの道のりに
-- 合わせて伸び縮みさせる）の和。両端の拠点が一覧に無ければ nil
local function michiAt(byId: { [string]: Kyoten }, tsunagari: Tsunagari, position: Point): Michi?
	local a, b = byId[tsunagari.kyotenA], byId[tsunagari.kyotenB]
	if not a or not b then
		return nil
	end
	local points: { Point } = { { x = a.x, z = a.z } }
	for _, point in tsunagari.keiyuten or {} do
		table.insert(points, point)
	end
	table.insert(points, { x = b.x, z = b.z })
	local total = 0
	local gap, along = math.huge, 0
	for index = 1, #points - 1 do
		local from, to = points[index], points[index + 1]
		local dx, dz = to.x - from.x, to.z - from.z
		local length = math.sqrt(dx * dx + dz * dz)
		local t = if length > 0
			then math.clamp(((position.x - from.x) * dx + (position.z - from.z) * dz) / (length * length), 0, 1)
			else 0
		local here = distance(position.x, position.z, from.x + dx * t, from.z + dz * t)
		if here < gap then
			gap = here
			along = total + length * t
		end
		total += length
	end
	local scale = if total > 0 then (tsunagari.length or distance(a.x, a.z, b.x, b.z)) / total else 0
	return { tsunagari = tsunagari, gap = gap, toA = gap + along * scale, toB = gap + (total - along) * scale }
end

-- 位置に一番近い道（michiAt）。同じ近さなら一覧の先のつながり。両端の拠点が一覧に無いつながりは見ない。無ければ nil
local function nearestMichi(byId: { [string]: Kyoten }, tsunagariList: { Tsunagari }, position: Point): Michi?
	local best: Michi? = nil
	for _, tsunagari in tsunagariList do
		local michi = michiAt(byId, tsunagari, position)
		if michi and (not best or michi.gap < best.gap) then
			best = michi
		end
	end
	return best
end

-- 道に沿った位置を比べるときの誤差の許し（スタッド）
local ALONG_EPS = 1e-6

-- 部隊の今いる道 michi に、自分の軍を止める落石の岩（butai.iwa）があれば、道に沿って岩を越えずに向かえる端の拠点と、そこまでの
-- 道に沿った道のり（#99 の PM判断 2026-10-23 15:45。上忍の hashi と同じ使い方）。岩の位置は、岩の並びの中心を道へ寄せた所の
-- 道に沿った位置で比べ、部隊より kyotenA の側に岩があれば kyotenA へ、kyotenB の側にあれば kyotenB へは向かえない（岩の
-- 真ん中の線の上ならどちらへも向かえる）。両側に岩があれば空。今いる道に岩が無ければ nil
local function iwaHashiOf(butai: Butai, byId: { [string]: Kyoten }, michi: Michi?): { [string]: number }?
	local iwa = butai.iwa
	if not iwa or #iwa == 0 or not michi then
		return nil
	end
	local tsunagari = michi.tsunagari
	local key = Haichi.pairKey(tsunagari.kyotenA, tsunagari.kyotenB)
	local here = michi.toA - michi.gap
	local toA, toB = true, true
	local found = false
	for _, item in iwa do
		if Haichi.pairKey(item.kyotenA, item.kyotenB) ~= key then
			continue
		end
		local at = michiAt(byId, tsunagari, { x = item.narabi.x, z = item.narabi.z })
		if not at then
			continue
		end
		found = true
		local along = at.toA - at.gap
		if along < here - ALONG_EPS then
			toA = false
		elseif along > here + ALONG_EPS then
			toB = false
		end
	end
	if not found then
		return nil
	end
	local result: { [string]: number } = {}
	if toA and byId[tsunagari.kyotenA] then
		result[tsunagari.kyotenA] = michi.toA
	end
	if toB and byId[tsunagari.kyotenB] then
		result[tsunagari.kyotenB] = michi.toB
	end
	return result
end

-- 同じ道（つながり）の上の2つの位置の道 a・b（michiAt の結果）の間に、岩 iwa（その道の区間に落とした、自分の軍を止める岩）があるか
-- （#99 の PM判断 2026-10-23 17:45。走る増援が、同じ道の将へ岩を越えずにまっすぐ向かえるか）。岩の位置は iwaHashiOf と同じく、
-- 岩の並びの中心を道へ寄せた所の道に沿った位置で比べ、どちらかの位置と同じ所にある岩も間にあるとみなす
local function iwaBetween(iwa: { Rakuseki.Fusagi }?, byId: { [string]: Kyoten }, a: Michi, b: Michi): boolean
	if not iwa then
		return false
	end
	local tsunagari = a.tsunagari
	local key = Haichi.pairKey(tsunagari.kyotenA, tsunagari.kyotenB)
	local hereA, hereB = a.toA - a.gap, b.toA - b.gap
	local lo, hi = math.min(hereA, hereB), math.max(hereA, hereB)
	for _, item in iwa do
		if Haichi.pairKey(item.kyotenA, item.kyotenB) ~= key then
			continue
		end
		local at = michiAt(byId, tsunagari, { x = item.narabi.x, z = item.narabi.z })
		if at then
			local along = at.toA - at.gap
			if along > lo - ALONG_EPS and along < hi + ALONG_EPS then
				return true
			end
		end
	end
	return false
end

-- 部隊が今の位置から to へまっすぐ向かう道筋が、自分の軍を止める落石の岩の並びを横切るか（butai.yokogiru。無ければ butai.iwa の
-- 並びを線分で見る。並びの縁に触れるだけは横切らない）。岩が無ければ false
local function yokogiruOf(butai: Butai, to: Point): boolean
	local check = butai.yokogiru
	if check then
		return check(to)
	end
	local iwa = butai.iwa
	if not iwa or #iwa == 0 then
		return false
	end
	local list: { Rakuseki.Narabi } = {}
	for _, item in iwa do
		table.insert(list, item.narabi)
	end
	return Rakuseki.yokogiru(list, butai.position.x, butai.position.z, to.x, to.z, 0)
end

-- 部隊を止める落石の岩の並び（窓口の確かめ用。HoshinService の DumpHoshin）。落石地点 ID から引く、部隊の位置の、岩の並びの
-- 真ん中の線から区間の向き（kyotenA から kyotenB）への距離。岩が無ければ nil
function Hoshin.iwaKyoriOf(butai: Butai): { [string]: number }?
	local iwa = butai.iwa
	if not iwa or #iwa == 0 then
		return nil
	end
	local result: { [string]: number } = {}
	for _, item in iwa do
		local narabi = item.narabi
		local dx, dz = butai.position.x - narabi.x, butai.position.z - narabi.z
		result[item.chiten] = dx * narabi.uz - dz * narabi.ux
	end
	return result
end

-- 部隊の今の位置から、まっすぐか道に沿って向かえる拠点とそこまでの道のり。拠点の中にとどまっていれば、その拠点（start）だけ。
-- 拠点の外なら、今いる道の両端の拠点（道に沿った道のり）と、最後にいた拠点・向かっている拠点（今いる道の両端でなければ
-- まっすぐの距離）。3つ目の値は今いる道（拠点の中にとどまっていれば nil）。
-- - 今いる道の端のうち、位置に一番近い拠点が自分の軍の拠点でなければ（相手の拠点の中か手前にいる）、道の端はその拠点だけを
--   入れる（今までどおり。相手の拠点を落とさずに、道の先の拠点へ抜けない）。将へ走る増援（ryotan）は両端とも入れる
--   優先の攻略目標にとどまる部隊（todomaru）は、その目標（yusen）が今いる道の端なら、一番近い端でなくても入れる（#545。途中に
--   拠点は無いので、手前の相手の拠点を落とさずに抜けることにはならない。無いと、道の上で経路なしになって立ち止まる）
-- - 進んでいる道（最後にいた拠点と向かっている拠点の間）が塞がれたら、最後にいた拠点だけ（引き返す）
-- - 今いる道が塞がれていれば、その道の端は最後にいた拠点だけを入れ、最後にいた拠点との間を塞がれた拠点も入れない
--   （岩を越えない。引き返している途中で、塞がれた道の先へ向き直らない）
-- - 今いる道に自分の軍を止める落石の岩があれば（部隊の iwa。#99 の PM判断 2026-10-23 15:45）、道に沿って岩を越えずに向かえる
--   端の拠点だけ（iwaHashiOf。岩を越えた所で岩を落とされた部隊は、岩の向こうの最後にいた拠点へ引き返さず、今いる側の端から測る）
-- - まっすぐ向かう拠点（最後にいた拠点・向かっている拠点）は、まっすぐ向かう道筋が自分の軍を止める落石の岩の並びを横切るなら
--   入れない（yokogiruOf）
-- - 道に沿って進む部隊（michizoi。#682）は、道の上にいる間、今いる道の両端だけ（最後にいた拠点・向かっている拠点へのまっすぐの
--   距離を足さない。両端とも入れられない時だけ足す）。目指す拠点でない拠点の範囲の中なら、向かっている途中でもその拠点（start）だけ
-- - 最後に着いた拠点の範囲の外からまっすぐ歩く部隊を失った上忍（massugu）は、今いる道の両端と岩を越えずに向かえる端も、まっすぐ
--   向かう道筋が岩の並びを横切るなら入れない（#114 の PM判断 2026-10-27 13:51 の4。歩く道筋と同じ線で見る）
local function sourcesOf(
	butai: Butai,
	byId: { [string]: Kyoten },
	kyotenList: { Kyoten },
	tsunagariList: { Tsunagari }
): ({ [string]: number }, string?, Michi?)
	local kyoten = butai.kyoten
	local toorinuke = butai.michizoi ~= nil and butai.yusen ~= kyoten
	if kyoten and byId[kyoten] and butai.atKyoten and (not butai.mokutekiKyoten or toorinuke) then
		return { [kyoten] = 0 }, kyoten, nil
	end
	local michi = nearestMichi(byId, tsunagariList, butai.position)
	-- 道の端へも道に沿わずにまっすぐ歩く（部隊を失った上忍のデータが、最後に着いた拠点の範囲の外にいる。HoshinService の routeOf）
	local massugu = butai.massugu == true and not butai.atKyoten
	-- 今いる道が塞がれていて、岩のどちら側にいるか分かれば（上忍の hashi）、岩を越えずに向かえる拠点から測る（#129 の
	-- PM判断 2026-10-22 09:45。最後に着いた拠点が岩の向こうでも、岩の手前で待ち続けない）
	local hashi = butai.hashi
	if hashi and michi and michi.tsunagari.blocked and michi.tsunagari.blocked[butai.gun] then
		local sources: { [string]: number } = {}
		for id, length in hashi do
			if byId[id] then
				sources[id] = length
			end
		end
		return sources, nil, michi
	end
	-- 部隊は、今いる道の岩のどちら側にいるかで向かえる端を決める（#99 の PM判断 2026-10-23 15:45。上忍の hashi と同じ考え）
	if not hashi then
		local iwaHashi = iwaHashiOf(butai, byId, michi)
		if iwaHashi then
			if massugu then
				-- 道に沿えば岩の手前の側の端でも、まっすぐ歩く道筋が岩の並び（角の岩の端など）にかかれば向かわない（#114）
				for id in table.clone(iwaHashi) do
					if yokogiruOf(butai, { x = byId[id].x, z = byId[id].z }) then
						iwaHashi[id] = nil
					end
				end
			end
			return iwaHashi, nil, michi
		end
	end
	local mokutekiKyoten = butai.mokutekiKyoten
	if
		kyoten
		and byId[kyoten]
		and mokutekiKyoten
		and blockedBetween(tsunagariList, kyoten, mokutekiKyoten, butai.gun)
		and not yokogiruOf(butai, { x = byId[kyoten].x, z = byId[kyoten].z })
	then
		local item = byId[kyoten]
		return { [kyoten] = distance(butai.position.x, butai.position.z, item.x, item.z) }, nil, michi
	end
	local sources: { [string]: number } = {}
	-- length を省くとまっすぐの距離。先に入れた道のりは変えない（今いる道の両端は道に沿った道のりのまま）
	local function add(id: string?, length: number?)
		local item = if id then byId[id] else nil
		-- 最後にいた拠点との間を塞がれた拠点（引き返している途中の、塞がれた道の先の拠点など）へは、まっすぐ向かわない
		-- （岩を越えない。引き返した次の判断で塞がれた先へ向き直り、行き先が判断ごとに入れ替わらないように）
		if
			item
			and kyoten
			and byId[kyoten]
			and item.id ~= kyoten
			and blockedBetween(tsunagariList, kyoten, item.id, butai.gun)
		then
			return
		end
		-- まっすぐ向かう道筋が、自分の軍を止める落石の岩の並びを横切る拠点へは向かわない（#99。まっすぐ歩く上忍は今いる道の両端も。#114）
		if item and (length == nil or massugu) and yokogiruOf(butai, { x = item.x, z = item.z }) then
			return
		end
		if item and sources[item.id] == nil then
			sources[item.id] = length or distance(butai.position.x, butai.position.z, item.x, item.z)
		end
	end
	if michi then
		local tsunagari = michi.tsunagari
		local blocked = tsunagari.blocked ~= nil and tsunagari.blocked[butai.gun] == true
		local nearest = Hoshin.nearestKyoten(kyotenList, butai.position)
		-- 突っ込む部隊（#507）は、一番近い端が相手の拠点でも両端から測る（相手の拠点の手前で止まらない）
		local closed = not butai.ryotan
			and not butai.tokko
			and nearest ~= nil
			and (nearest == tsunagari.kyotenA or nearest == tsunagari.kyotenB)
			and byId[nearest].gun ~= butai.gun
		local todomaruSaki = if butai.todomaru then butai.yusen else nil
		local function addEnd(id: string, length: number)
			if (not blocked or id == kyoten) and (not closed or id == nearest or id == todomaruSaki) then
				add(id, length)
			end
		end
		addEnd(tsunagari.kyotenA, michi.toA)
		addEnd(tsunagari.kyotenB, michi.toB)
		local michizoi = butai.michizoi
		if michizoi and michi.gap <= michizoi and next(sources) ~= nil then
			return sources, nil, michi
		end
	end
	add(butai.kyoten)
	add(butai.mokutekiKyoten)
	return sources, nil, michi
end

-- 部隊の今の位置から測る起点（窓口の確かめ用。#113）。michi は今いる道（つながりの両端の拠点 ID を「-」でつないだもの。
-- 拠点の中にとどまっていれば nil）、kiten はまっすぐか道に沿って向かえる拠点とそこまでの道のり（判断と同じ）
function Hoshin.kitenOf(
	butai: Butai,
	kyotenList: { Kyoten },
	tsunagariList: { Tsunagari }
): { michi: string?, kiten: { [string]: number } }
	local sources, _, michi = sourcesOf(butai, indexById(kyotenList), kyotenList, tsunagariList)
	return {
		michi = if michi then `{michi.tsunagari.kyotenA}-{michi.tsunagari.kyotenB}` else nil,
		kiten = sources,
	}
end

-- 部隊の今の位置からの道のり。拠点の中にとどまっていればその拠点から、拠点の外なら、今いる道の両端の拠点（と、両端で
-- なければ最後にいた拠点・向かっている拠点）へ向かってから測る（sourcesOf）。
-- 進んでいる道（最後にいた拠点と向かっている拠点の間）が塞がれたら、最後にいた拠点へ引き返してから測る
local function reachOf(butai: Butai, kyotenList: { Kyoten }, tsunagariList: { Tsunagari }): { [string]: Reach }
	local byId = indexById(kyotenList)
	local sources, start = sourcesOf(butai, byId, kyotenList, tsunagariList)
	local tooru = butai.tokko == true
	if start then
		return Hoshin.reach(kyotenList, tsunagariList, butai.gun, start, tooru)
	end
	return Hoshin.reachFrom(kyotenList, tsunagariList, butai.gun, sources, tooru)
end

-- 救援が要る拠点か。gun の軍の拠点で、耐久が上限の KyuenRate 以下に減り、攻める軍が範囲の中にいるもの。
-- 救援の方針の部隊が向かう拠点と、プレイヤーの救援数を数える拠点（KyotenService）に使う
function Hoshin.needsKyuen(
	kyoten: { gun: Gun.Gun?, taikyuRate: number, kogeki: boolean },
	gun: Gun.Gun,
	params: Params?
): boolean
	local p = params or Config.Hoshin
	return kyoten.gun == gun and kyoten.kogeki and kyoten.taikyuRate <= p.KyuenRate
end

-- 軍 gun の本陣の拠点 ID。一覧に無ければ nil
local function honjinOf(kyotenList: { Kyoten }, gun: Gun.Gun): string?
	for _, kyoten in kyotenList do
		if kyoten.honjin and kyoten.gun == gun then
			return kyoten.id
		end
	end
	return nil
end

-- 軍 gun の本陣から、gun の拠点と gun が兵站線で通れるつながり（heitansen。省けば blocked）と、拠点の兵站だけのつながり
-- （heitanTonari）だけをたどって着ける拠点（本陣へつながった拠点）。自軍の落石だけで塞がれたつながりは、兵站線では通れるので数える（#114 の PM判断 2026-10-24 15:45）。
-- 兵糧庫の「孤立しない」は数えない（兵站線の計算 Heitansen.compute に、孤立しない拠点を渡さない）。
-- 一覧に gun の本陣が無ければ nil（孤立を判断しない）
function Hoshin.honjinConnected(
	kyotenList: { Kyoten },
	tsunagariList: { Tsunagari },
	gun: Gun.Gun
): { [string]: boolean }?
	if not honjinOf(kyotenList, gun) then
		return nil
	end
	local list: { Heitansen.Kyoten } = {}
	for _, kyoten in kyotenList do
		table.insert(list, { id = kyoten.id, gun = kyoten.gun, honjin = kyoten.honjin == true })
	end
	local tsunagari: { Heitansen.Tsunagari } = {}
	for _, item in tsunagariList do
		table.insert(
			tsunagari,
			{ kyotenA = item.kyotenA, kyotenB = item.kyotenB, blocked = item.heitansen or item.blocked }
		)
	end
	-- 兵站だけのつながり（歩けないが、兵站線ではつながる）
	for _, kyoten in kyotenList do
		for _, tonari in kyoten.heitanTonari or {} do
			table.insert(tsunagari, { kyotenA = kyoten.id, kyotenB = tonari })
		end
	end
	local connected = Heitansen.compute(list, tsunagari)[gun].connected
	-- 孤立として扱わない拠点（#212）は、兵站線が切れていても本陣へつながった拠点に数える
	for _, kyoten in kyotenList do
		if kyoten.koritsuNashi and kyoten.gun == gun then
			connected[kyoten.id] = true
		end
	end
	return connected
end

-- 通れない軍の表 a と b が同じ軍を通れなくしているか（省いた表は、どの軍も通れる）
local function onajiGun(a: { [Gun.Gun]: boolean }?, b: { [Gun.Gun]: boolean }?): boolean
	for _, gun in Gun.list do
		if (a ~= nil and a[gun] == true) ~= (b ~= nil and b[gun] == true) then
			return false
		end
	end
	return true
end

-- 孤立・撤退の判断に使う、兵站の見方（#114 の PM判断 2026-10-24 15:45「道を通れない」と「兵站が切れた」を分ける）。
-- つながりの通れない軍を兵站線で通れない軍（heitansen。省けば blocked のまま）に置き換えたつながりの一覧と、部隊の iwa を部隊の
-- 軍の兵站線を切る岩（heitansen が部隊の軍か、省いた岩。落ちた橋の川 tsunagaru は切らない。#666）だけにした部隊を返す。
-- 自軍の落石の岩は、兵站の見方では道を塞がない。
-- 岩を外した部隊は、まっすぐの道筋が岩を横切るかを残した岩の線分で見る（yokogiru を外す。道の障壁の回り込みは見ない）。
-- 置き換えるものが無ければ、渡した部隊とつながりの一覧をそのまま返す
local function heitanViewOf(butai: Butai, tsunagariList: { Tsunagari }): (Butai, { Tsunagari })
	local tsunagari = tsunagariList
	for index, item in tsunagariList do
		if item.heitansen ~= nil and not onajiGun(item.heitansen, item.blocked) then
			if tsunagari == tsunagariList then
				tsunagari = table.move(tsunagariList, 1, index - 1, 1, {})
			end
			local copy = table.clone(item)
			copy.blocked = item.heitansen
			tsunagari[index] = copy
		elseif tsunagari ~= tsunagariList then
			tsunagari[index] = item
		end
	end
	local view = butai
	local iwa = butai.iwa
	if iwa then
		local kiru: { Rakuseki.Fusagi } = {}
		for _, item in iwa do
			if not item.tsunagaru and (item.heitansen == nil or item.heitansen == butai.gun) then
				table.insert(kiru, item)
			end
		end
		if #kiru < #iwa then
			view = table.clone(butai)
			view.iwa = if #kiru > 0 then kiru else nil
			view.yokogiru = nil
		end
	end
	return view, tsunagari
end

-- 帰り道（本陣へつながった自分の軍の拠点まで）の候補。通る相手の拠点の数と道のりと、最初に通る相手の拠点
type Way = { obstacles: number, distance: number, first: string? }

-- a が b より良い帰り道か（通る相手の拠点が少ないほど、同じなら道のりが短いほど良い）
local function betterWay(a: Way, b: Way?): boolean
	if not b then
		return true
	end
	if a.obstacles ~= b.obstacles then
		return a.obstacles < b.obstacles
	end
	return a.distance < b.distance
end

-- 本陣へつながった自分の軍の拠点への帰り道のうち、相手の拠点を通る数が一番少なく、同じなら道のりが一番短い道を探し、
-- 見つかったかと、最初に通る相手の拠点（相手の拠点を通らずに帰れるなら nil）を返す。
-- 相手の拠点も通れるものとして（落として通る）たどるが、相手の本陣と、通れないつながりは通らない。
-- sources と start は sourcesOf と同じ（中にとどまっている拠点は、相手の軍の拠点でも通る数に数えない）
local function wayHome(
	kyotenList: { Kyoten },
	byId: { [string]: Kyoten },
	tsunagariList: { Tsunagari },
	gun: Gun.Gun,
	connected: { [string]: boolean },
	sources: { [string]: number },
	start: string?
): (boolean, string?)
	local neighbors = neighborsOf(byId, tsunagariList, gun)
	-- 相手の本陣は落として通れない
	local function closed(item: Kyoten): boolean
		return item.honjin == true and item.gun ~= gun
	end
	local best: { [string]: Way } = {}
	for id, length in sources do
		local item = byId[id]
		if item and (id == start or not closed(item)) then
			local obstacle = item.gun ~= gun and id ~= start
			best[id] =
				{ obstacles = if obstacle then 1 else 0, distance = length, first = if obstacle then id else nil }
		end
	end
	local done: { [string]: boolean } = {}
	while true do
		-- 一覧の順に見て、同じ良さなら先の拠点を確定する
		local current: Kyoten? = nil
		local currentWay: Way? = nil
		for _, item in kyotenList do
			local way = best[item.id]
			if way and not done[item.id] and betterWay(way, currentWay) then
				current = item
				currentWay = way
			end
		end
		if not current or not currentWay then
			break
		end
		local item = current :: Kyoten
		local way = currentWay :: Way
		done[item.id] = true
		if item.gun == gun and connected[item.id] then
			return true, way.first
		end
		for _, neighbor in neighbors[item.id] or {} do
			if not done[neighbor.id] and not closed(byId[neighbor.id]) then
				local obstacle = byId[neighbor.id].gun ~= gun
				local candidate: Way = {
					obstacles = way.obstacles + (if obstacle then 1 else 0),
					distance = way.distance + neighbor.length,
					first = way.first or (if obstacle then neighbor.id else nil),
				}
				if betterWay(candidate, best[neighbor.id]) then
					best[neighbor.id] = candidate
				end
			end
		end
	end
	return false, nil
end

-- 孤立と撤退の判断に使う、部隊の今の様子
type Context = {
	butai: Butai,
	kyotenList: { Kyoten },
	tsunagariList: { Tsunagari },
	byId: { [string]: Kyoten },
	-- 行き先へたどる道のり（両軍の岩で測る）
	reach: { [string]: Reach },
	-- 部隊の軍の、本陣へつながった拠点（兵站線で測る。honjinConnected）
	connected: { [string]: boolean },
	-- 部隊の孤立を判断しないか（部隊の軍の拠点に、孤立として扱わない拠点 koritsuNashi がある。#212）
	koritsuNashi: boolean,
	params: Params,
	-- 兵站の見方（heitanViewOf）の部隊とつながりと、そこからの道のり。孤立・攻め先の後方・つなぎ直す拠点と帰り道を決めるのに
	-- 使う（#114 の PM判断 2026-10-24 15:45。自軍の落石の岩は兵站の見方では道を塞がない）
	heitanButai: Butai,
	heitanTsunagari: { Tsunagari },
	heitanReach: { [string]: Reach },
}

-- 孤立と撤退の判断に使う部隊の様子を作る。reach は行き先へたどる道のり（reachOf）。一覧に部隊の軍の本陣が無ければ nil
-- （孤立と撤退を判断しない）
local function contextOf(
	butai: Butai,
	kyotenList: { Kyoten },
	tsunagariList: { Tsunagari },
	byId: { [string]: Kyoten },
	reach: { [string]: Reach },
	p: Params
): Context?
	local connected = Hoshin.honjinConnected(kyotenList, tsunagariList, butai.gun)
	if not connected then
		return nil
	end
	local heitanButai, heitanTsunagari = heitanViewOf(butai, tsunagariList)
	local same = heitanButai == butai and heitanTsunagari == tsunagariList
	local koritsuNashi = false
	for _, kyoten in kyotenList do
		if kyoten.koritsuNashi and kyoten.gun == butai.gun then
			koritsuNashi = true
			break
		end
	end
	return {
		butai = butai,
		kyotenList = kyotenList,
		tsunagariList = tsunagariList,
		byId = byId,
		reach = reach,
		connected = connected,
		koritsuNashi = koritsuNashi,
		params = p,
		heitanButai = heitanButai,
		heitanTsunagari = heitanTsunagari,
		heitanReach = if same then reach else reachOf(heitanButai, kyotenList, heitanTsunagari),
	}
end

-- 拠点 id に着いて、中にとどまっているか
local function isArrived(butai: Butai, id: string): boolean
	return butai.kyoten == id and butai.atKyoten and not butai.mokutekiKyoten
end

-- 相手の拠点を通らずにたどれる、本陣へつながった自分の軍の拠点のうち、道のりが一番近いもの（向かう先。両軍の岩で測った
-- 道のり）。無ければ nil
local function closestConnected(ctx: Context): string?
	local gun = ctx.butai.gun
	return closest(ctx.kyotenList, ctx.reach, function(kyoten)
		return kyoten.gun == gun and ctx.connected[kyoten.id] == true
	end)
end

-- 孤立しているか。兵站の見方で、相手の拠点を通らずに本陣へつながった自分の軍の拠点へたどれない（#114 の PM判断 2026-10-24
-- 15:45。自軍の落石の岩だけでたどれないときは孤立にしない）。孤立として扱わないステージ（拠点の koritsuNashi。#212）では、
-- たどれなくても孤立にしない
local function isKoritsu(ctx: Context): boolean
	if ctx.koritsuNashi then
		return false
	end
	local gun = ctx.butai.gun
	return closest(ctx.kyotenList, ctx.heitanReach, function(kyoten)
		return kyoten.gun == gun and ctx.connected[kyoten.id] == true
	end) == nil
end

-- つなぎ直すための最初の相手の拠点の候補。相手の拠点を通らずに着ける（両軍の岩で測った道のりで）相手の軍か無所属の拠点
-- （相手の本陣は除く）で、本陣へつながった自分の軍の拠点と、自分の軍が兵站線で通れるつながりで結ばれたもの。無ければ、兵站の
-- 見方の帰り道で相手の拠点を一番少なく通る道の最初の相手の拠点（着けるもの）
local function saisetsuzokuCandidates(ctx: Context): { [string]: boolean }
	local gun = ctx.butai.gun
	local result: { [string]: boolean } = {}
	local found = false
	for _, tsunagari in ctx.heitanTsunagari do
		local blocked = tsunagari.blocked
		if blocked and blocked[gun] then
			continue
		end
		for _, pair in { { tsunagari.kyotenA, tsunagari.kyotenB }, { tsunagari.kyotenB, tsunagari.kyotenA } } do
			local target, own = ctx.byId[pair[1]], ctx.byId[pair[2]]
			if
				target
				and own
				and target.gun ~= gun
				and not target.honjin
				and own.gun == gun
				and ctx.connected[own.id]
				and ctx.reach[target.id]
			then
				result[target.id] = true
				found = true
			end
		end
	end
	if found then
		return result
	end
	local sources, start = sourcesOf(ctx.heitanButai, ctx.byId, ctx.kyotenList, ctx.heitanTsunagari)
	local ok, first = wayHome(ctx.kyotenList, ctx.byId, ctx.heitanTsunagari, gun, ctx.connected, sources, start)
	if ok and first and ctx.reach[first] then
		result[first] = true
	end
	return result
end

-- 拠点 id を攻めるだけの兵数があるか（兵数が守備の兵数の SaisetsuzokuRate 倍以上）。兵数が分からなければある
local function strongEnough(ctx: Context, id: string): boolean
	local heisu = ctx.butai.heisu
	if heisu == nil then
		return true
	end
	local kyoten = ctx.byId[id]
	local shubi = if kyoten then kyoten.shubiHeisu or 0 else 0
	return heisu > 0 and heisu >= shubi * ctx.params.SaisetsuzokuRate
end

-- 部隊が攻めている相手の拠点（攻め先。本陣か通常拠点で、中にいるか向かっている）。攻めていなければ nil。
-- 孤立してつなぎ直すために向かう拠点（前の判断の再接続の拠点）は、攻め先に数えない（孤立の判断で決める）
local function assaultedKyoten(ctx: Context): string?
	local butai = ctx.butai
	local opponent = Gun.opponentOf(butai.gun)
	local previous = butai.previous
	local saisetsuzoku = if previous and previous.riyu == "Saisetsuzoku" then previous.kyoten else nil
	local function seme(id: string?): boolean
		local item = if id then ctx.byId[id] else nil
		return item ~= nil and item.gun == opponent and item.id ~= saisetsuzoku
	end
	if butai.atKyoten and seme(butai.kyoten) then
		return butai.kyoten
	end
	if seme(butai.mokutekiKyoten) then
		return butai.mokutekiKyoten
	end
	return nil
end

-- 攻め先 semesaki の後方を失ったか。後方は攻め先の手前の拠点（中にいれば一つ前に着いた拠点、向かっていれば最後に着いた拠点）。
-- 自分の軍の拠点でなくなるか、本陣へつながらなくなるか、攻め先との間のつながりを兵站線で通れなくなったら失ったとみなす。
-- 後方が分からなければ、孤立しているとき（isKoritsu）失ったとみなす。どれも兵站の見方で測り、自軍の落石の岩だけでは失わない
-- （#114 の PM判断 2026-10-24 15:45）。攻め先が相手の拠点なことは数えない（後方がつながっていれば、ふだんどおり攻める）
local function rearLost(ctx: Context, semesaki: string): boolean
	local butai = ctx.butai
	local rear = if butai.kyoten == semesaki then butai.prevKyoten else butai.kyoten
	local item = if rear then ctx.byId[rear] else nil
	if not item then
		return isKoritsu(ctx)
	end
	return item.gun ~= butai.gun
		or not ctx.connected[item.id]
		or blockedBetween(ctx.heitanTsunagari, item.id, semesaki, butai.gun)
end

-- 攻め先の後方を失ったときの判断。迂回路で本陣へつながった自分の軍の拠点へ下がるか（撤退）、
-- 帰り道を開く最初の相手の拠点を攻めるか（突破。prefer がまだ候補なら prefer）、行ける先が無ければ待つ（経路なし）。
-- 中にいる攻め先は突破の拠点にならない（本陣へつながった自分の軍の拠点と隣り合っていれば、中から下がれるので撤退になる）。
-- 向かう途中の攻め先は、帰り道を開く一番近い拠点なら突破する（すぐ近くの行き先を捨てて引き返さない）。
-- semesaki は後方を失った攻め先（判断に添えて、撤退の続きで使う）
local function retreat(ctx: Context, prefer: string?, semesaki: string?): Decision
	local detour = closestConnected(ctx)
	if detour then
		return asTettai(toward(ctx.reach, detour, "Tettai"), semesaki)
	end
	local candidates = saisetsuzokuCandidates(ctx)
	local target = if prefer and candidates[prefer]
		then prefer
		else closest(ctx.kyotenList, ctx.reach, function(kyoten)
			return candidates[kyoten.id] == true
		end)
	if target then
		return asTettai(toward(ctx.reach, target, "Toppa"), semesaki)
	end
	return asTettai(stay("KeiroNashi"), semesaki)
end

-- 撤退の続き。撤退は行き先に着くまで、突破は拠点を落とすまで続ける（行き先が使えなくなったら選び直す）。
-- 経路なしで待っている間は、攻め先の後方が戻ったらやめて攻め先を攻め続け、攻め先が相手の拠点でなくなったら
-- （落とした・ほかの軍が取った）やめてふだんの判断へ戻る。撤退の続きでなければ nil
local function continueTettai(ctx: Context): Decision?
	local butai = ctx.butai
	local previous = butai.previous
	if not previous or not previous.tettai then
		return nil
	end
	-- 待っている間に止まって向かう拠点が消えても、前の判断に添えた攻め先で後方を見る
	local semesaki = previous.semesaki
	local target = previous.kyoten
	local item = if target then ctx.byId[target] else nil
	if previous.riyu == "Tettai" and target and item and item.gun == butai.gun then
		if isArrived(butai, target) then
			-- 撤退し終えた
			return nil
		end
		if ctx.connected[target] and ctx.reach[target] then
			return asTettai(toward(ctx.reach, target, "Tettai"), semesaki)
		end
	elseif previous.riyu == "Toppa" and target and item then
		if item.gun == butai.gun then
			-- 突破の拠点を落とした
			return nil
		end
		if isArrived(butai, target) then
			return asTettai(toward(ctx.reach, target, "Toppa"), semesaki)
		end
		return retreat(ctx, target, semesaki)
	elseif previous.riyu == "KeiroNashi" and semesaki then
		local seme = ctx.byId[semesaki]
		if not seme or seme.gun ~= Gun.opponentOf(butai.gun) then
			-- 攻め先が相手の拠点でなくなった
			return nil
		end
		if not rearLost(ctx, semesaki) then
			-- 後方が戻った。攻め先を攻め続ける（道の途中で止まっていても攻め先へ向かう）
			return if ctx.reach[semesaki] then toward(ctx.reach, semesaki, "Koryaku") else nil
		end
	end
	return retreat(ctx, nil, semesaki)
end

-- 孤立した攻略の部隊の判断。兵数の足りる、つなぎ直すための最初の相手の拠点を攻めるか（再接続）、
-- 担当の拠点か道のりが一番近い自分の軍の拠点へ下がって待つ（帰還・戦力不足・経路なし）
local function decideKoritsu(ctx: Context): Decision
	local butai = ctx.butai
	local gun = butai.gun
	local previous = butai.previous
	local candidates = saisetsuzokuCandidates(ctx)
	local function usable(id: string): boolean
		return candidates[id] == true and strongEnough(ctx, id)
	end
	local target: string? = nil
	if previous and previous.riyu == "Saisetsuzoku" and previous.kyoten and usable(previous.kyoten) then
		target = previous.kyoten
	else
		target = closest(ctx.kyotenList, ctx.reach, function(kyoten)
			return usable(kyoten.id)
		end)
	end
	if target then
		return toward(ctx.reach, target, "Saisetsuzoku")
	end
	local reason: Riyu = if next(candidates) ~= nil then "Senryoku" else "KeiroNashi"
	local function own(id: string?): boolean
		local item = if id then ctx.byId[id] else nil
		return item ~= nil and item.gun == gun and ctx.reach[item.id] ~= nil
	end
	local home: string? = nil
	if previous and previous.kind == "Kyoten" and not previous.tettai and own(previous.kyoten) then
		local riyu = previous.riyu
		if riyu == "Kikan" or riyu == "Senryoku" or riyu == "KeiroNashi" then
			home = previous.kyoten
		end
	end
	if not home then
		home = if own(butai.tanto)
			then butai.tanto
			else closest(ctx.kyotenList, ctx.reach, function(kyoten)
				return kyoten.gun == gun
			end)
	end
	if home then
		local decision = toward(ctx.reach, home, reason)
		if decision.next then
			decision.riyu = "Kikan"
		end
		return decision
	end
	return stay(reason)
end

-- 攻略の部隊の、孤立と撤退の判断。撤退の続き、攻め先（本陣か通常拠点）の後方を失ったときの撤退（TettaiGun の軍だけ）、
-- 再接続の拠点に着いて攻めている続き、孤立の順に見る。どれでもなければ nil（ふだんの判断）
local function decideSpecial(ctx: Context): Decision?
	local butai = ctx.butai
	local continued = continueTettai(ctx)
	if continued then
		return continued
	end
	if ctx.params.TettaiGun[butai.gun] == true then
		local semesaki = assaultedKyoten(ctx)
		if semesaki and rearLost(ctx, semesaki) then
			return retreat(ctx, nil, semesaki)
		end
	end
	local previous = butai.previous
	local target = if previous and previous.riyu == "Saisetsuzoku" then previous.kyoten else nil
	if target and isArrived(butai, target) then
		local item = ctx.byId[target]
		if item and item.gun ~= butai.gun then
			-- つなぎ直す拠点に着いて攻めている（落とすまで続ける）
			return toward(ctx.reach, target, "Saisetsuzoku")
		end
	end
	if isKoritsu(ctx) then
		return decideKoritsu(ctx)
	end
	return nil
end

-- 防衛・救援の部隊の、相手の軍に取られた担当の拠点を取り返す判断（奪回 Dakkai。#102 の PM判断 2026-10-28 09:45 の1）。
-- 担当の拠点が相手の軍の拠点でなければ（取り返した後も）nil で、今までどおり守る。救援の部隊は、救援が要る拠点へ向かえれば
-- そちらが先（nil）。攻略の部隊と同じ兵站の決まり（decideSpecial。撤退の続き、TettaiGun の軍の攻め先の後方を失ったときの
-- 撤退・突破、再接続の拠点で攻めている続き、孤立したときの再接続・帰還）を先に見て、無条件に居座らない。どれでもなければ、
-- 担当の拠点へたどれれば向かうか、中にとどまって落とすまで攻める（奪回。相手の拠点の先へは進まないので、自分の軍の拠点を
-- たどって向かう）。たどれなければ、道のりが一番近い自分の軍の拠点へ下がる（取られた拠点のそばの相手を迎え撃ちに行かない）
local function decideDakkai(
	butai: Butai,
	kyotenList: { Kyoten },
	tsunagariList: { Tsunagari },
	byId: { [string]: Kyoten },
	reach: { [string]: Reach },
	p: Params
): Decision?
	local tanto = byId[butai.tanto]
	if not tanto or tanto.gun ~= Gun.opponentOf(butai.gun) then
		return nil
	end
	if
		butai.hoshin == "Kyuen"
		and closest(kyotenList, reach, function(kyoten)
			return Hoshin.needsKyuen(kyoten, butai.gun, p)
		end)
	then
		return nil
	end
	local ctx = contextOf(butai, kyotenList, tsunagariList, byId, reach, p)
	if ctx then
		local special = decideSpecial(ctx)
		if special then
			-- 経路なしで待つ間に後方が戻り、攻め先（取られた担当の拠点）を攻め続ける判断は、攻略でなく奪回と書く
			if special.riyu == "Koryaku" and special.kyoten == tanto.id then
				special.riyu = "Dakkai"
			end
			return special
		end
	end
	if reach[tanto.id] then
		return toward(reach, tanto.id, "Dakkai")
	end
	local home = closest(kyotenList, reach, function(kyoten)
		return kyoten.gun == butai.gun
	end)
	if home then
		local decision = toward(reach, home, "Shubi")
		if decision.next then
			decision.riyu = "Kikan"
		end
		return decision
	end
	return stay("KeiroNashi")
end

-- 攻略の部隊の優先の攻略目標（#117 の PM判断追記 2026-11-10）。reach は今の位置からの道のり（Hoshin.reach・reachFrom）。
-- 目指す拠点（有効な間は yusen）と、外した理由を返す。yusen を渡していないか攻略でない部隊は nil, nil。
-- yusen が一覧に無い・相手の軍の拠点でない・たどれないなら、目指す拠点は nil（呼ぶ側がふだんの攻略の判断で選ぶ）で、理由を返す
function Hoshin.yusenOf(butai: Butai, kyotenList: { Kyoten }, reach: { [string]: Reach }): (string?, YusenKaijo?)
	local yusen = butai.yusen
	if not yusen or butai.hoshin ~= "Koryaku" then
		return nil, nil
	end
	local mokuhyo: Kyoten? = nil
	for _, kyoten in kyotenList do
		if kyoten.id == yusen then
			mokuhyo = kyoten
			break
		end
	end
	if not mokuhyo then
		return nil, "Fumei"
	end
	if mokuhyo.gun ~= Gun.opponentOf(butai.gun) then
		return nil, "Shozoku"
	end
	if not reach[yusen] then
		return nil, "KeiroNashi"
	end
	return yusen, nil
end

-- 攻略の部隊の戦線の攻める先と、待つ拠点（#243 の PM判断 2026-12-03 17:10 の do 1）。reach は今の位置からの道のり（Hoshin.reach・
-- reachFrom。門が閉じている間のつながりと、相手の拠点の先はたどれない）。並び（butai.sensen）を渡していないか攻略でない部隊は nil
-- （今までどおりの選び方）。
-- - 攻める先 saki は、並びの中で、まだ部隊の軍の拠点でない最初の拠点（相手の軍の拠点と、どちらにも属さない拠点。一覧に無い
--   拠点は飛ばす）。手前の拠点を取り返されたら、それが攻める先になる
-- - saki へたどれれば攻める（tadoreru）。たどれなければ、並びの中の、たどれる部隊の軍の拠点のうち一番後ろ（一番先の拠点）で待つ
--   （machi）。ほかの戦線の拠点（並びに無い拠点）は、攻める先にも待つ拠点にもならない
-- - 並びの全部が部隊の軍の拠点なら、saki は nil で、同じ決め方の拠点（並びの一番後ろのたどれる拠点）で待つ
function Hoshin.sensenOf(butai: Butai, kyotenList: { Kyoten }, reach: { [string]: Reach }): Sensen?
	local sensen = butai.sensen
	if not sensen or butai.hoshin ~= "Koryaku" then
		return nil
	end
	local byId = indexById(kyotenList)
	local saki: string? = nil
	for _, id in sensen do
		local kyoten = byId[id]
		if kyoten and kyoten.gun ~= butai.gun then
			saki = id
			break
		end
	end
	-- 門が開くまで攻めない拠点（#268）は、たどれても攻めずに待つ
	local tojita = saki ~= nil and butai.sensenTojita ~= nil and butai.sensenTojita[saki] == true
	if saki and reach[saki] and not tojita then
		return { saki = saki, tadoreru = true, machi = nil }
	end
	local machi: string? = nil
	for index = #sensen, 1, -1 do
		local kyoten = byId[sensen[index]]
		if kyoten and kyoten.gun == butai.gun and reach[kyoten.id] then
			machi = kyoten.id
			break
		end
	end
	return { saki = saki, tadoreru = false, machi = machi }
end

-- 置物（攻城兵器・罠の置物）へ向かう部隊の止まる場所（#291 の PM判断 2026-12-05 02:06。共通の決まり）。置物の中心から部隊の
-- 側へ OkimonoTemae 離れた点（置物の箱に将の体が埋まらない）。もうそれより近ければ、今いる場所にとどまる
function Hoshin.okimonoTemaeOf(butai: Butai, okimono: Point, params: Params?): Point
	local temae = (params or Config.Hoshin).OkimonoTemae
	local dx, dz = butai.position.x - okimono.x, butai.position.z - okimono.z
	local kyori = math.sqrt(dx * dx + dz * dz)
	if kyori <= temae then
		return { x = butai.position.x, z = butai.position.z }
	end
	return { x = okimono.x + dx / kyori * temae, z = okimono.z + dz / kyori * temae }
end

-- 持ち場で待つ部隊（配置の mochiba。#367 の本人の依頼 2026-12-06「伏兵とかで出てくるやつ以外は、最初から戦場にいてもいい」）の
-- 判断。持ち場の場所（butai.mochiba）を渡されていない部隊は nil（今までどおりの判断）。渡されていれば、方針によらず:
-- - 持ち場から MochibaGeigeki の内に来た相手の部隊（mochibaKyoten を渡されていれば、その拠点の範囲の中の相手の部隊も）の
--   うち、持ち場にいちばん近い部隊を迎え撃つ（相手の今の位置へまっすぐ
--   向かう。理由 Geigeki。まっすぐ向かう道筋が自分の軍を止める落石の岩の並びを横切る相手は除く。防衛の迎え撃ちと同じ）
-- - 相手がいなければ、持ち場へまっすぐ戻ってとどまる（理由 Shubi。着いた後も同じ判断を返す。兵器へ向かう判断と同じ形）
-- 拠点は目指さない（担当の拠点が相手の軍に取られても取り返しに行かず、攻めにも出ない）。交戦を始める距離の内に来た相手との
-- 交戦は、今までどおり部隊の側（ButaiService）が始める
function Hoshin.mochibaOf(butai: Butai, tekiList: { Teki }, params: Params?): Decision?
	local mochiba = butai.mochiba
	if not mochiba then
		return nil
	end
	local p = params or Config.Hoshin
	local opponent = Gun.opponentOf(butai.gun)
	local best: Teki? = nil
	local bestDistance = math.huge
	for _, teki in tekiList do
		if teki.gun == opponent then
			local gap = distance(mochiba.x, mochiba.z, teki.position.x, teki.position.z)
			local naka = teki.naka
			local hani = gap <= p.MochibaGeigeki
				or (butai.mochibaKyoten ~= nil and naka ~= nil and naka[butai.mochibaKyoten] == true)
			if hani and gap < bestDistance and not yokogiruOf(butai, teki.position) then
				best = teki
				bestDistance = gap
			end
		end
	end
	if best then
		return {
			kind = "Butai",
			kyoten = nil,
			next = nil,
			butai = best.id,
			position = { x = best.position.x, z = best.position.z },
			riyu = "Geigeki",
		}
	end
	return { kind = "Butai", butai = nil, position = { x = mochiba.x, z = mochiba.z }, riyu = "Shubi" }
end

-- 攻略の部隊の、壊しに行く攻城兵器への判断（#244 の PM判断 2026-12-03 17:10）。兵器の場所（butai.heiki）を渡されていない部隊と、
-- 攻略でない部隊は nil（今までどおりの判断）。渡されていれば、兵器の手前（okimonoTemaeOf）へまっすぐ向かう（迎え撃ちと同じ
-- Butai の判断で、相手の部隊は無い。理由は攻略）。着いた後も同じ判断を返し、部隊は兵器の手前にとどまる
function Hoshin.heikiOf(butai: Butai): Decision?
	local heiki = butai.heiki
	if not heiki or butai.hoshin ~= "Koryaku" then
		return nil
	end
	return { kind = "Butai", butai = nil, position = Hoshin.okimonoTemaeOf(butai, heiki), riyu = "Koryaku" }
end

-- 罠の置物を壊しに行く判断（#289 の PM判断 2026-12-05 02:06。共通の決まり）。置物の場所（butai.wana）を渡されて
-- いない部隊は nil（今までどおりの判断）。渡されていれば、方針によらず置物の場所へまっすぐ向かう（兵器と同じ Butai の判断で、
-- 相手の部隊は無い。理由は攻略）。壊すと渡されなくなり、元の判断へ戻る
function Hoshin.wanaOf(butai: Butai): Decision?
	local wana = butai.wana
	if not wana then
		return nil
	end
	return { kind = "Butai", butai = nil, position = Hoshin.okimonoTemaeOf(butai, wana), riyu = "Koryaku" }
end

-- 護衛する部隊（判断の理由 Goei。位置 position）の交戦の扱い（#346。共通の決まり）。okimono は守る兵器の場所、aiteList は
-- 相手の軍の部隊（潜んでいる伏兵・将へ走る増援など、交戦の相手にならない部隊は呼ぶ側が除く）
-- - 兵器のそば（兵器から GoeiHankei の内。ちょうどを含む）にいない間は、今の交戦をみな切り上げ（hanareru）、着くまでどの相手とも
--   交戦を始めない（hanarete に全部の相手）。交戦している部隊は動かないので、切り上げないと兵器へ向かえない
-- - そばにいる間は、切り上げず、離したままの相手も無い（今までどおり、交戦を始める距離の内に来た相手と交戦する）。兵器から
--   GoeiAiteKyori の内（ちょうどを含む）に来た相手のうち、まだ交戦していない相手とは、今すぐ交戦を始める（hajimeru。兵器を
--   挟んだ向こう側の、壊しに来る隊を放っておかない）
function Hoshin.goeiOf(position: Point, okimono: Point, aiteList: { GoeiAite }, params: Params?): Goei
	local p = params or Config.Hoshin
	local result: Goei = {
		soba = distance(position.x, position.z, okimono.x, okimono.z) <= p.GoeiHankei,
		hanareru = false,
		hanarete = {},
		hajimeru = {},
	}
	for _, aite in aiteList do
		if not result.soba then
			result.hanareru = result.hanareru or aite.kosen
			table.insert(result.hanarete, aite.id)
		elseif
			not aite.kosen and distance(aite.position.x, aite.position.z, okimono.x, okimono.z) <= p.GoeiAiteKyori
		then
			table.insert(result.hajimeru, aite.id)
		end
	end
	return result
end

-- 方針の判断のうち、外からの位置の差し替え（HoshinService.overridePosition。倒せない強敵の足止め・無限の追手）より先にする
-- 判断の理由（#346「足止めと重なった時は護衛を先」。先後はこの表で決め、部隊 ID・人物 ID では分けない）。ここに無い理由の
-- 判断は、今までどおり差し替えが先
Hoshin.SASHIKAE_YORI_SAKI = { "Goei" } :: { Riyu }

function Hoshin.sashikaeYoriSakiKa(decision: Decision): boolean
	return decision.riyu ~= nil and table.find(Hoshin.SASHIKAE_YORI_SAKI, decision.riyu) ~= nil
end

-- 外からの位置の差し替えを、方針の判断より先に使うか。順はこの 1 か所で決める（部隊 ID・人物 ID・ステージで分けない）:
-- 1) どの判断にも譲らない差し替え（saisaki。窮地で囲まれた将の部隊。#339 の PM判断 2026-12-05 17:15「窮地が先。囲まれた将の
--    部隊は護衛・足止めの判断を受けず、将のそばで伏兵と交戦を続ける」）
-- 2) 差し替えより先にする判断（yoriSaki。SASHIKAE_YORI_SAKI の護衛）
-- 3) ほかの差し替え（倒せない強敵の足止め・無限の追手）
-- 4) ほかの判断
-- saisaki は差し替えがどの判断にも譲らないものか、yoriSaki は今の判断が差し替えより先にする判断か
function Hoshin.sashikaeTsukauKa(saisaki: boolean, yoriSaki: boolean): boolean
	return saisaki or not yoriSaki
end

-- 同じ軍 gun で同じ戦線の並び sensen の部隊の兵数の合計（#274。並びは拠点 ID の列が同じなら同じ戦線）。並びが無ければ 0
function Hoshin.sensenHeiOf(list: { SensenHei }, gun: Gun.Gun, sensen: { string }?): number
	if not sensen then
		return 0
	end
	local key = table.concat(sensen, ">")
	local total = 0
	for _, item in list do
		if item.gun == gun and item.sensen and table.concat(item.sensen, ">") == key then
			total += math.max(item.heisu, 0)
		end
	end
	return total
end

-- 段の目標の将の部隊の兵と比べる、自分の側の値（自分の戦線の部隊の兵の合計 × ShoMokuhyoHeiHi。合計を渡されていなければ自分の部隊の
-- 兵数で比べる。窓口の DumpHoshin も同じ値を返す）
function Hoshin.shoMokuhyoMikataHeiOf(butai: Butai, params: Params?): number
	local p = params or Config.Hoshin
	return (butai.sensenHei or butai.heisu or 0) * p.ShoMokuhyoHeiHi
end

-- 戦線の並びのある攻略の部隊が、段の目標の将へ向かう判断（#274 の PM判断。部隊の方針の共通の決まり）。
-- 戦線の今の拠点（攻める先へたどれればその拠点、たどれなければ待つ拠点。どちらも無ければ最後に着いた拠点）の中心から
-- ShoMokuhyoDistance の中に段の目標の将がいて、部隊もその拠点の中心から ShoMokuhyoDistance の中にいれば、一番近い将
-- （待たずに攻める部隊 matanai は、戦線の今の拠点に一番近い将。#705）の今の位置へ
-- まっすぐ向かう（迎え撃ちと同じ Butai の判断。理由は攻略）。まっすぐ向かう道筋が自分の軍を止める落石の岩の並びを横切る将は選ばない。
-- 部隊が遠ければ nil で、今までどおり戦線の拠点へ道に沿って向かう（近づいたら将へ）。将が倒れたら（渡されなくなったら）戦線へ戻る。
-- 将の部隊の兵が、自分の戦線の部隊の兵の合計（sensenHei）× ShoMokuhyoHeiHi より少ない将だけを選ぶ（PM判断 2026-12-04 20:05。
-- 多い間は戦線の拠点で受けて減らしてから向かう。部隊を失った将は兵 0 なのでいつも選ぶ）。
-- 戦線の並びの無い部隊・攻略でない部隊・将を渡されていない部隊は nil
function Hoshin.shoMokuhyoOf(butai: Butai, sensen: Sensen?, byId: { [string]: Kyoten }, params: Params?): Decision?
	local list = butai.shoMokuhyo
	if not list or #list == 0 or not sensen or butai.hoshin ~= "Koryaku" then
		return nil
	end
	local p = params or Config.Hoshin
	local imaId = if sensen.saki and sensen.tadoreru then sensen.saki else sensen.machi or butai.kyoten
	local ima = if imaId then byId[imaId] else nil
	if not ima then
		return nil
	end
	-- 待たずに攻める部隊（matanai。#704）は、将が持ち場から追って動く分まで広げる（縁で将を見失うと、待つ拠点へ引き返して
	-- 行き来する。甲賀3 の西の篝火の将は、中の砦から 156.6 の所に立つ）
	local limit = p.ShoMokuhyoDistance + (if butai.matanai then Config.Kata.ChaseRadius else 0)
	if distance(butai.position.x, butai.position.z, ima.x, ima.z) > limit then
		return nil
	end
	local best: ShoMokuhyo? = nil
	local bestDistance = math.huge
	local mikataHei = Hoshin.shoMokuhyoMikataHeiOf(butai, p)
	-- 待たずに攻める部隊は、自分でなく戦線の今の拠点に近い将を選ぶ（隊が同じ所に集まっている時も、受け持ちの砦のそばの将へ分かれる。
	-- 甲賀3 の火をつける所 3 つ。#705）
	local moto = if butai.matanai then ima else butai.position
	for _, sho in list do
		local gap = distance(moto.x, moto.z, sho.position.x, sho.position.z)
		local shoHei = sho.heisu or 0
		if
			distance(ima.x, ima.z, sho.position.x, sho.position.z) <= limit
			and gap < bestDistance
			and (shoHei <= 0 or shoHei < mikataHei)
			and not yokogiruOf(butai, sho.position)
		then
			best = sho
			bestDistance = gap
		end
	end
	if not best then
		return nil
	end
	local target = best :: ShoMokuhyo
	return {
		kind = "Butai",
		kyoten = nil,
		next = nil,
		butai = target.butai,
		sho = target.id,
		position = { x = target.position.x, z = target.position.z },
		riyu = "Koryaku",
	}
end

-- 部隊の今の位置から測った、戦線の攻める先と待つ拠点（判断 decide と同じ道のりで sensenOf を引く。窓口の DumpHoshin が今の値を
-- 読むのに使う）。並びの無い部隊は nil
function Hoshin.sensenImaOf(butai: Butai, kyotenList: { Kyoten }, tsunagariList: { Tsunagari }): Sensen?
	if not butai.sensen then
		return nil
	end
	return Hoshin.sensenOf(butai, kyotenList, reachOf(butai, kyotenList, tsunagariList))
end

-- 部隊の方針から、目指す拠点か迎え撃つ相手の部隊を決める
function Hoshin.decide(
	butai: Butai,
	kyotenList: { Kyoten },
	tsunagariList: { Tsunagari },
	tekiList: { Teki },
	params: Params?
): Decision
	local p = params or Config.Hoshin
	local byId = indexById(kyotenList)
	local reach = reachOf(butai, kyotenList, tsunagariList)
	local opponent = Gun.opponentOf(butai.gun)

	-- 持ち場で待つ間（#367）は、ほかの判断より先に、持ち場にとどまって守る
	local mochiba = Hoshin.mochibaOf(butai, tekiList, p)
	if mochiba then
		return mochiba
	end
	-- 突っ込む攻略の部隊（tokko。#507）は、兵器・罠・孤立・撤退を判断せず、途中の拠点を通り抜けて yusen の拠点を目指し、
	-- 中に入ったらとどまる（next は nil）。たどれない間はその場で待つ
	local tokko = if butai.hoshin == "Koryaku" and butai.tokko then butai.yusen else nil
	if tokko and byId[tokko] then
		if reach[tokko] then
			return toward(reach, tokko, "Koryaku")
		end
		return stay("KeiroNashi")
	end
	-- 壊しに行く攻城兵器が出て守られている間は、ほかの判断より先に兵器の場所へ向かう（#244）
	local heiki = Hoshin.heikiOf(butai)
	if heiki then
		return heiki
	end
	-- かかった罠の置物が立っている間は、ほかの判断より先に壊しに行く（#289）
	local wana = Hoshin.wanaOf(butai)
	if wana then
		return wana
	end

	-- 優先の攻略目標にとどまる攻略の部隊（todomaru。#159 の本人の依頼 2026-11-24。伊賀2 の新しい配置の最初の咲耶と狐白）は、
	-- 孤立・撤退・突破を判断せず、落とした後も yusen の拠点を目指してとどまる（後方の拠点を取られても、離れた拠点を攻めている
	-- 相手の方へ出て行かない）。優先の攻略目標は外さない（yusenKaijo を付けない）。中にいれば next は nil でとどまる。
	-- たどれない間はその場で待つ
	local todomaru = if butai.hoshin == "Koryaku" and butai.todomaru then butai.yusen else nil
	if todomaru and byId[todomaru] then
		if reach[todomaru] then
			return toward(reach, todomaru, "Koryaku")
		end
		return stay("KeiroNashi")
	end

	-- 孤立と撤退は攻略の部隊だけが判断する
	local ctx = if butai.hoshin == "Koryaku" then contextOf(butai, kyotenList, tsunagariList, byId, reach, p) else nil
	if ctx then
		local special = decideSpecial(ctx)
		if special then
			return special
		end
	end

	-- 防衛・救援の部隊の担当の拠点を相手の軍に取られていれば、取り返しに向かう（奪回。#102 の PM判断 2026-10-28 09:45 の1）
	if butai.hoshin ~= "Koryaku" then
		local dakkai = decideDakkai(butai, kyotenList, tsunagariList, byId, reach, p)
		if dakkai then
			return dakkai
		end
	end

	-- 優先の攻略目標を外した理由（外した判断にだけ添える。下の担当の拠点へ戻る判断にも添える）
	local yusenKaijo: YusenKaijo? = nil
	local sensen = Hoshin.sensenOf(butai, kyotenList, reach)
	-- 並びを順に取り切る部隊（torikiru。#709）が、並びの拠点を取り残しているか（nokori）、全部取ったか（torikitta）
	local nokori = butai.torikiru == true and sensen ~= nil and sensen.saki ~= nil
	local torikitta = butai.torikiru == true and sensen ~= nil and sensen.saki == nil
	-- その部隊が目指す並びの拠点（取り残した先か、全部取ったら一番後ろ）
	local mezasu: string? = nil
	if butai.torikiru and sensen and butai.sensen then
		mezasu = sensen.saki or butai.sensen[#butai.sensen]
	end
	-- 戦線の今の拠点の近くに段の目標の将が姿を現していれば、その将へ向かう（#274）。取り残している間は、先に拠点を落とす（#709）
	local sho = if nokori then nil else Hoshin.shoMokuhyoOf(butai, sensen, byId, p)
	if sho then
		return sho
	end
	if sensen then
		-- 戦線の攻める先の並びのある攻略の部隊（#243）。並びの攻める先へたどれれば攻め、たどれなければ自分の戦線の拠点で待つ。
		-- 道のりが一番近い相手の拠点（ほかの戦線の拠点）は選ばない。待つ拠点も無ければ、下の担当の拠点へ戻る判断にする
		local saki = sensen.saki
		-- 待たずに攻める部隊（matanai。#704）は、着いた相手の拠点を落とし切ってから次へ向かう（ほかの戦線の拠点に入ると、そこから
		-- 自分の戦線の先へたどれるようになり、落とす前に出て行くため）
		local naka = if butai.matanai and butai.atKyoten and butai.kyoten then byId[butai.kyoten] else nil
		if naka and naka.gun == opponent and not (butai.sensenTojita and butai.sensenTojita[naka.id]) then
			return toward(reach, naka.id, "Koryaku")
		end
		if saki and sensen.tadoreru then
			return toward(reach, saki, "Koryaku")
		end
		-- 待たずに攻める部隊（matanai。#704）は、ほかの戦線の拠点も入れて、道のりが一番近い相手の拠点を攻める。閉じた拠点
		-- （sensenTojita）は開くまで攻めない。たどれる相手の拠点が無い間だけ、下の拠点で待つ。並びを取り切る部隊（torikiru。#709）は、
		-- 並びの拠点へたどれない間は、そこへの道をふさぐ拠点を落とす。取り切って、並びの一番後ろへたどれる間は、取り返された後ろの
		-- 拠点へ引き返さず、下の拠点にとどまる
		if butai.matanai and not (torikitta and mezasu and reach[mezasu]) then
			local tojita = butai.sensenTojita
			local function semeru(kyoten: Kyoten): boolean
				return kyoten.gun == opponent and not (tojita ~= nil and tojita[kyoten.id])
			end
			local target = if mezasu
				then michiAkeOf(kyotenList, tsunagariList, reach, butai.gun, mezasu, semeru)
				else nil
			target = target or closest(kyotenList, reach, semeru)
			if target then
				return toward(reach, target, "Koryaku")
			end
			-- 閉じた門の先にしか相手の拠点が無い間は、門の手前に並んで待つ。手前の拠点へ道に沿って向かい、着いてから門の前へ出る。
			-- 待つ拠点に着けば段の目標の将へ向かう間は、先に待つ拠点へ戻る
			local mon = MonMae.erabu(butai.monMae, saki, reach)
			local machi = if sensen.machi then byId[sensen.machi] else nil
			if mon and machi and butai.shoMokuhyo and not nokori then
				local tsuitara = table.clone(butai)
				tsuitara.position = { x = machi.x, z = machi.z }
				if Hoshin.shoMokuhyoOf(tsuitara, sensen, byId, p) then
					mon = nil
				end
			end
			if mon then
				if butai.kyoten == mon.temae then
					return { kind = "Butai", position = { x = mon.position.x, z = mon.position.z }, riyu = "Shubi" }
				end
				return toward(reach, mon.temae, "Kikan")
			end
		end
		local machi = sensen.machi
		if machi then
			-- 待つ拠点が手前の拠点の攻城兵器が守られている間は、拠点でなく兵器のそばで護衛する（#244・#346。着いた後も同じ判断を
			-- 返し、部隊は兵器のそばにとどまる。交戦の扱いは goeiOf）
			local mamoru = if butai.heikiMachi then butai.heikiMachi[machi] else nil
			if mamoru then
				return {
					kind = "Butai",
					butai = nil,
					position = Hoshin.okimonoTemaeOf(butai, mamoru, p),
					riyu = "Goei",
					okimono = { x = mamoru.x, z = mamoru.z, name = mamoru.name },
				}
			end
			local decision = toward(reach, machi, "Shubi")
			if decision.next then
				decision.riyu = "Kikan"
			end
			return decision
		end
	elseif butai.hoshin == "Koryaku" then
		-- 優先の攻略目標が有効な間はそれを、外れたら道のりが一番近い相手の拠点を目指す（#117 の PM判断追記 2026-11-10）
		local yusen, kaijo = Hoshin.yusenOf(butai, kyotenList, reach)
		yusenKaijo = kaijo
		local target = yusen or closest(kyotenList, reach, function(kyoten)
			return kyoten.gun == opponent
		end)
		if target then
			local decision = toward(reach, target, "Koryaku")
			decision.yusenKaijo = yusenKaijo
			return decision
		end
	elseif butai.hoshin == "Boei" then
		local tanto = byId[butai.tanto]
		if tanto then
			local best: Teki? = nil
			local bestDistance = math.huge
			for _, teki in tekiList do
				if teki.gun == opponent then
					local gap = distance(tanto.x, tanto.z, teki.position.x, teki.position.z)
					-- まっすぐ向かう道筋が自分の軍を止める落石の岩の並びを横切る相手は、迎え撃たない（#99 の PM判断
					-- 2026-10-23 15:45。部隊のデータが岩を通り抜けて迎え撃ちに行かない）。担当の拠点の範囲の外の相手へは
					-- 出ない（#644）
					local naka = teki.naka
					local hani = naka ~= nil and naka[tanto.id] == true
					if hani and gap < bestDistance and not yokogiruOf(butai, teki.position) then
						best = teki
						bestDistance = gap
					end
				end
			end
			if best then
				-- 担当の拠点から離れていれば、担当の拠点へ道に沿って向かう（#102 の PM判断 2026-10-28 09:45 の3）。たどれなければ
				-- 迎え撃たずに、下の担当の拠点か自分の軍の拠点へ戻る判断にする
				local geigeki = boeiGeigeki(butai, tanto, best :: Teki, reach, p)
				if geigeki then
					return geigeki
				end
			end
		end
	elseif butai.hoshin == "Kyuen" then
		local target = closest(kyotenList, reach, function(kyoten)
			return Hoshin.needsKyuen(kyoten, butai.gun, p)
		end)
		if target then
			return toward(reach, target, "Kyuen")
		end
	end

	-- 目指す先が無ければ担当の拠点へ戻ってとどまる。たどれなければ、道のりが一番近い自分の軍の拠点へ向かう
	local home: string? = if reach[butai.tanto]
		then butai.tanto
		else closest(kyotenList, reach, function(kyoten)
			return kyoten.gun == butai.gun
		end)
	if home then
		local decision = toward(reach, home, "Shubi")
		if decision.next then
			decision.riyu = "Kikan"
		end
		decision.yusenKaijo = yusenKaijo
		return decision
	end
	local decision = stay("KeiroNashi")
	decision.yusenKaijo = yusenKaijo
	return decision
end

-- 位置を差し替えられている部隊 butai の方針の判断が、差し替えより先にする判断（SASHIKAE_YORI_SAKI。#346）ならその判断、
-- 違えば nil。表の理由（今は護衛だけ）を返しうる入力（守られている攻城兵器の表 heikiMachi）の無い部隊は、判断せずに nil
-- （位置を差し替えた部隊を判断ごとに 2 度判断しない）
function Hoshin.sashikaeYoriSakiOf(
	butai: Butai,
	kyotenList: { Kyoten },
	tsunagariList: { Tsunagari },
	tekiList: { Teki },
	params: Params?
): Decision?
	if not butai.heikiMachi then
		return nil
	end
	local decision = Hoshin.decide(butai, kyotenList, tsunagariList, tekiList, params)
	return if Hoshin.sashikaeYoriSakiKa(decision) then decision else nil
end

-- 撤退か突破で動く部隊が、交戦の相手か順番待ちの相手 aite から離れてよいか。相手が元の攻め先の範囲の中にいる
-- （aiteInKyoten。攻め先を攻め続ける戦い）か、次に向かう点 nextPoint への向きの前にいなければ（横か後ろ）離れてよい。
-- 前にいる相手は、帰り道を塞ぐ相手として戦う
function Hoshin.canRidatsu(position: Point, nextPoint: Point, aite: Point, aiteInKyoten: boolean): boolean
	if aiteInKyoten then
		return true
	end
	local forwardX, forwardZ = nextPoint.x - position.x, nextPoint.z - position.z
	local aiteX, aiteZ = aite.x - position.x, aite.z - position.z
	return forwardX * aiteX + forwardZ * aiteZ <= 0
end

-- 撤退か突破で行き先へ動く部隊（位置 position、次に向かう点 nextPoint）が、交戦と順番待ちから離れるかと、離れたままにする
-- 相手を決める（HoshinService が判断ごとに呼ぶ。#102 の PM判断 2026-10-21 19:51）。kosen は今の交戦の相手と、手前で
-- 待たせている交戦中の相手、semesaki は元の攻め先の範囲の中のほかの相手の部隊 ID、kept は前の判断までに離れた相手。
-- - kosen の相手がみな離れてよければ（canRidatsu）、今の交戦と順番待ちから離れ（hanareru。kosen が空なら離れるものが無い）、
--   kosen と semesaki の相手を kept に足して離れたままにする
-- - 前にいる相手（帰り道を塞ぐ相手）が1つでもいれば、その相手とは戦う（離れない）。kept の相手は離れたままにする
-- どちらでも、前に離れた相手（元の交戦の相手）は、撤退の続きの間は離れたまま（捕まり直さず、猶予が切れただけで止まらない）
function Hoshin.ridatsuAite(
	position: Point,
	nextPoint: Point,
	kosen: { RidatsuAite },
	semesaki: { string },
	kept: { [string]: boolean }?
): Ridatsu
	local aite: { [string]: boolean } = if kept then table.clone(kept) else {}
	for _, item in kosen do
		if not Hoshin.canRidatsu(position, nextPoint, item.position, item.inSemesaki) then
			return { hanareru = false, aite = aite }
		end
	end
	for _, item in kosen do
		aite[item.id] = true
	end
	for _, id in semesaki do
		aite[id] = true
	end
	return { hanareru = #kosen > 0, aite = aite }
end

-- 待たずに攻める部隊（配置の matanai。#704）が、行き先 saki へ向かう途中で組んだ交戦を切り上げるかと、切り上げた相手を決める
-- （HoshinService が判断ごとに呼ぶ）。mae は前の判断の結果、kosen は今の交戦の相手、tooi は出撃メンバーが遠くにいるか、now は時刻。
-- - 行き先が替わるまで、切り上げた相手を覚えて離れたままにする（その相手に捕まり直さない）
-- - kosen の相手がみな行き先の外にいて（inSemesaki が false）、遠くのまま KiriageTime 秒が過ぎたら切り上げる（hanareru）。
--   行き先の中の相手とは、決着まで戦う
function Hoshin.kiriageOf(
	mae: Kiriage?,
	saki: string,
	kosen: { RidatsuAite },
	tooi: boolean,
	now: number,
	params: Params?
): Kiriage
	local p = params or Config.Hoshin
	local aite: { [string]: boolean } = if mae and mae.saki == saki then table.clone(mae.aite) else {}
	local soto = #kosen > 0
	for _, item in kosen do
		soto = soto and not item.inSemesaki
	end
	if not soto or not tooi then
		return { saki = saki, hanareru = false, aite = aite }
	end
	local kaishi = if mae and mae.kaishi then mae.kaishi else now
	if now - kaishi < p.KiriageTime then
		return { saki = saki, hanareru = false, aite = aite, kaishi = kaishi }
	end
	for _, item in kosen do
		aite[item.id] = true
	end
	return { saki = saki, hanareru = true, aite = aite }
end

-- 単騎の上忍か相手 a と b（部隊 ID か上忍のキャラクター ID）が、時刻 now に戦いから離れているか（#102 の PM判断 2026-10-28 09:45 の2）。
-- ridatsu は撤退か突破で行き先へ歩く単騎の上忍のキャラクター ID から引く、離れた相手（呼ぶ側が ridatsuAite の aite から作る）。
-- どちらの側に書いても効く（部隊どうしの Kosen.match の apart と同じ。離れた単騎の相手の上忍からも戦いに選ばない）。期限を過ぎた
-- 記録は数えない（着いた後・経路なしで待つ間・突破の拠点の中で攻める間は延ばさないので、RidatsuTime で切れる）
function Hoshin.hanareteiru(ridatsu: { [string]: TankiRidatsu }, a: string, b: string, now: number): boolean
	local fromA, fromB = ridatsu[a], ridatsu[b]
	return (fromA ~= nil and now < fromA.untilTime and fromA.aite[b] == true)
		or (fromB ~= nil and now < fromB.untilTime and fromB.aite[a] == true)
end

-- 部隊を失った上忍から見た戦場（decideJonin と keiroShindan が使う）。たどれる拠点の道のり、本陣へつながった拠点、
-- 本陣からの道のり、拠点の安全と、合流先に使えるか（本陣へつながった、相手の拠点と危険な拠点を通らずにたどれる自分の軍の拠点か）
type JoninSekai = {
	walker: Butai,
	reach: { [string]: Reach },
	connected: { [string]: boolean },
	fromHonjin: { [string]: Reach },
	honjin: string?,
	safe: (id: string) -> boolean,
	usable: (id: string?) -> boolean,
}

-- 経路なしの診断（keiroShindan）で、通れるものとして扱い直すもの。tsukodome は通れないつながり（落石・窓口）、
-- seiatsu は相手の軍の拠点のうち、通り抜けられる自分の軍の拠点として扱う拠点 ID（相手の本陣は入れない）、
-- kikenKeiyu は危険な自分の軍の拠点を通り抜けられるものとして扱うか。合流先の候補（自分の軍の拠点）と安全は変えない
type Modoshi = {
	tsukodome: boolean?,
	seiatsu: { [string]: boolean }?,
	kikenKeiyu: boolean?,
}

local function joninSekaiOf(
	jonin: Jonin,
	kyotenList: { Kyoten },
	tsunagariList: { Tsunagari },
	tekiList: { Teki },
	p: Params,
	modoshi: Modoshi?
): JoninSekai
	local gun = jonin.gun
	local opponent = Gun.opponentOf(gun)
	local byId = indexById(kyotenList)
	-- 攻める軍がいなくて、AnzenDistance の中に相手の部隊がいない拠点か
	local function safe(id: string): boolean
		local item = byId[id]
		if not item or item.kogeki then
			return false
		end
		for _, teki in tekiList do
			if
				teki.gun == opponent
				and distance(item.x, item.z, teki.position.x, teki.position.z) < p.AnzenDistance
			then
				return false
			end
		end
		return true
	end
	local tsunagari = tsunagariList
	if modoshi and modoshi.tsukodome then
		tsunagari = {}
		for _, item in tsunagariList do
			table.insert(
				tsunagari,
				{ kyotenA = item.kyotenA, kyotenB = item.kyotenB, length = item.length, keiyuten = item.keiyuten }
			)
		end
	end
	local seiatsu = if modoshi then modoshi.seiatsu else nil
	local kikenKeiyu = modoshi ~= nil and modoshi.kikenKeiyu == true
	-- 歩いて通る拠点。危険な自分の軍の拠点は、入れるが通り抜けない（相手の軍の拠点と同じに扱う。中にいる拠点からは出られる）。
	-- 本陣へのつながりと本陣からの道のりは、危険でも自分の軍の拠点を通って測る
	local walkList: { Kyoten } = {}
	local ownList: { Kyoten } = {}
	for _, item in kyotenList do
		if item.gun ~= gun and seiatsu ~= nil and seiatsu[item.id] == true and not item.honjin then
			local copy = table.clone(item)
			copy.gun = gun
			table.insert(walkList, copy)
			table.insert(ownList, copy)
		elseif item.gun == gun and not kikenKeiyu and not safe(item.id) then
			local copy = table.clone(item)
			copy.gun = nil
			table.insert(walkList, copy)
			table.insert(ownList, item)
		else
			table.insert(walkList, item)
			table.insert(ownList, item)
		end
	end
	local walker: Butai = {
		id = jonin.id,
		gun = gun,
		position = jonin.position,
		hoshin = "Boei",
		tanto = jonin.kyoten or "",
		kyoten = jonin.kyoten,
		mokutekiKyoten = jonin.mokutekiKyoten,
		atKyoten = jonin.atKyoten,
		hashi = jonin.hashi,
		iwa = jonin.iwa,
		massugu = true,
	}
	local reach = reachOf(walker, walkList, tsunagari)
	local connected = Hoshin.honjinConnected(ownList, tsunagari, gun) or {}
	local honjin = honjinOf(kyotenList, gun)
	local fromHonjin = if honjin then Hoshin.reach(ownList, tsunagari, gun, honjin) else {}
	-- 合流先に使えるか。候補は今の自分の軍の拠点だけ（通り抜けられるものとして扱い直した相手の拠点は候補にしない）
	local function usable(id: string?): boolean
		local item = if id then byId[id] else nil
		return item ~= nil and item.gun == gun and connected[item.id] == true and reach[item.id] ~= nil
	end
	return {
		walker = walker,
		reach = reach,
		connected = connected,
		fromHonjin = fromHonjin,
		honjin = honjin,
		safe = safe,
		usable = usable,
	}
end

-- 部隊を失った上忍が向かう拠点か、その場で待つ理由を決める。首領と、目的地を差し替えられた上忍（挑発）は判断しない
-- （首領は理由なしの Stay、差し替えは Chohatsu の Stay を返す）
function Hoshin.decideJonin(
	jonin: Jonin,
	kyotenList: { Kyoten },
	tsunagariList: { Tsunagari },
	tekiList: { Teki },
	params: Params?
): JoninDecision
	local p = params or Config.Hoshin
	if jonin.shuryo then
		return { kind = "Stay", kyoten = nil, next = nil, riyu = nil }
	end
	if jonin.override then
		return { kind = "Stay", kyoten = nil, next = nil, riyu = "Chohatsu" }
	end
	local sekai = joninSekaiOf(jonin, kyotenList, tsunagariList, tekiList, p, nil)
	local reach, fromHonjin, honjin = sekai.reach, sekai.fromHonjin, sekai.honjin
	local safe, usable = sekai.safe, sekai.usable
	local function towardKyoten(target: string): JoninDecision
		local entry = reach[target]
		local hop = if entry then entry.next else target
		return { kind = "Kyoten", kyoten = target, next = hop, riyu = if hop then "Gouryu" else "Bobi" }
	end

	-- 前に選んだ拠点は、使えるうちは変えない（着いていれば危険になってもとどまって防備する）
	local previous = jonin.previous
	local kept = if previous and previous.kind == "Kyoten" then previous.kyoten else nil
	if kept and usable(kept) and (isArrived(sekai.walker, kept) or safe(kept)) then
		return towardKyoten(kept)
	end

	-- 通常拠点のうち、本陣からの道のりが一番近い拠点（同じなら上忍から近い拠点、それも同じなら一覧の先）
	local best: string? = nil
	local bestHonjin, bestHere = math.huge, math.huge
	for _, item in kyotenList do
		local here = reach[item.id]
		local fromEntry = fromHonjin[item.id]
		if item.honjin or not here or not fromEntry or not usable(item.id) or not safe(item.id) then
			continue
		end
		if fromEntry.distance < bestHonjin or (fromEntry.distance == bestHonjin and here.distance < bestHere) then
			best = item.id
			bestHonjin = fromEntry.distance
			bestHere = here.distance
		end
	end
	if best then
		return towardKyoten(best)
	end
	if honjin and usable(honjin) and safe(honjin) then
		return towardKyoten(honjin)
	end
	for _, item in kyotenList do
		if usable(item.id) then
			return { kind = "Stay", kyoten = nil, next = nil, riyu = "Kiken" }
		end
	end
	return { kind = "Stay", kyoten = nil, next = nil, riyu = "KeiroNashi" }
end

-- 軍 gun から見た相手の拠点（相手の本陣は除く。通り抜けられるものとして扱い直す候補）の ID の集まり
local function aiteKyotenOf(kyotenList: { Kyoten }, gun: Gun.Gun): { [string]: boolean }
	local result: { [string]: boolean } = {}
	for _, item in kyotenList do
		if item.gun ~= gun and not item.honjin then
			result[item.id] = true
		end
	end
	return result
end

-- 合流先に使える自分の軍の拠点が1つでもあるか（安全は問わない）
local function anyUsable(kyotenList: { Kyoten }, gun: Gun.Gun, sekai: JoninSekai): boolean
	for _, item in kyotenList do
		if item.gun == gun and sekai.usable(item.id) then
			return true
		end
	end
	return false
end

-- 部隊を失った上忍（と、再編中断で合流先と同じ選び方で向かわせる部隊。#181）の、向かえる合流先が無いときの場面と、
-- 合流先の候補を外した理由を求める（#181 の経路なしの記録。判断は decideJonin のまま変えない）。
-- 候補（自分の軍の拠点。本陣も）を外した理由（kouho。使える候補は入れない）は、decideJonin が見る順に
-- - Koritsu 本陣へつながっていない（孤立）
-- - たどれない。通れないつながりを戻せばたどれる（Tsukodome）、危険な自分の軍の拠点を通り抜けられればたどれる
--   （KikenKeiyu）、相手の拠点を通り抜けられればたどれる（Seiatsu）のうち、戻したときの道のりが一番短いもの。
--   どれか1つでは足りなければ Fukugo
-- - Kiken 危険（攻める軍が範囲の中にいるか、AnzenDistance の中に相手の部隊がいる）
-- 判断が拠点へ向かうなら場面は nil。待つなら（decideJonin の Kiken・KeiroNashi）、場面（bamen）は
-- - Kiken 候補が全部危険（たどれる候補はあるが、どれも危険。decideJonin の Kiken）
-- - Tsukodome 物理的に通れない道（通れないつながりを戻せば、合流先に使える拠点がある）
-- - Seiatsu 相手の制圧で安全な合流先へ届かない（相手の拠点を通り抜けられれば、使える拠点がある）。取り返せば使える拠点が
--   できる相手の拠点を torikaeshi に一覧の順で入れる
-- - Fukugo 通れないつながりと相手の拠点の両方を戻せば使える拠点がある、Nashi どれを戻しても無い（本陣が一覧に無いなど）
-- の順に決める（Kiken を先に見る）。首領と挑発で差し替えられた上忍は場面を付けない
function Hoshin.keiroShindan(
	jonin: Jonin,
	kyotenList: { Kyoten },
	tsunagariList: { Tsunagari },
	tekiList: { Teki },
	params: Params?
): KeiroShindan
	local p = params or Config.Hoshin
	local decision = Hoshin.decideJonin(jonin, kyotenList, tsunagariList, tekiList, p)
	local result: KeiroShindan = { decision = decision, bamen = nil, kouho = {}, torikaeshi = {} }
	if jonin.shuryo or jonin.override then
		return result
	end
	local gun = jonin.gun
	local aite = aiteKyotenOf(kyotenList, gun)
	local function sekaiOf(modoshi: Modoshi?): JoninSekai
		return joninSekaiOf(jonin, kyotenList, tsunagariList, tekiList, p, modoshi)
	end
	local sekai = sekaiOf(nil)
	local tsukodome = sekaiOf({ tsukodome = true })
	local seiatsu = sekaiOf({ seiatsu = aite })
	-- たどれない候補は、1つだけ戻したときの道のりが一番短いものを理由にする（同じなら通れない道・危険な拠点・相手の拠点の順）
	local modoshiList: { { riyu: KouhoRiyu, sekai: JoninSekai } } = {
		{ riyu = "Tsukodome", sekai = tsukodome },
		{ riyu = "KikenKeiyu", sekai = sekaiOf({ kikenKeiyu = true }) },
		{ riyu = "Seiatsu", sekai = seiatsu },
	}
	for _, item in kyotenList do
		if item.gun ~= gun then
			continue
		end
		local id = item.id
		local riyu: KouhoRiyu? = nil
		if not sekai.connected[id] then
			riyu = "Koritsu"
		elseif sekai.reach[id] == nil then
			riyu = "Fukugo"
			local shortest = math.huge
			for _, modoshi in modoshiList do
				local entry = modoshi.sekai.reach[id]
				if entry and entry.distance < shortest then
					riyu = modoshi.riyu
					shortest = entry.distance
				end
			end
		elseif not sekai.safe(id) then
			riyu = "Kiken"
		end
		result.kouho[id] = riyu
	end
	if decision.kind == "Kyoten" then
		return result
	end
	-- 危険な拠点の先にしか候補が無いときは、手前の危険な拠点が使える候補になるので、判断は Kiken（候補が全部危険）になる
	if decision.riyu == "Kiken" then
		result.bamen = "Kiken"
	elseif anyUsable(kyotenList, gun, tsukodome) then
		result.bamen = "Tsukodome"
	elseif anyUsable(kyotenList, gun, seiatsu) then
		result.bamen = "Seiatsu"
		for _, item in kyotenList do
			if aite[item.id] and anyUsable(kyotenList, gun, sekaiOf({ seiatsu = { [item.id] = true } })) then
				table.insert(result.torikaeshi, item.id)
			end
		end
	elseif anyUsable(kyotenList, gun, sekaiOf({ tsukodome = true, seiatsu = aite })) then
		result.bamen = "Fukugo"
	else
		result.bamen = "Nashi"
	end
	return result
end

-- 相手の制圧で切れた後の再接続（#181 の PM判断 2026-10-21 09:52・占領切断後の再接続試験。比べる設定で、既定は使わない）。
-- 再編中断で合流先と同じ選び方で向かう部隊（walker は部隊を上忍と同じ形にしたもの、heisu は兵数、previous は前の再接続の判断）の
-- 合流先の判断の診断と、再接続の判断を返す。
-- - 合流先へ向かえる（判断が拠点へ向かう）なら使わない。道や安全な先が戻ったら、今の再編先の選び方へ戻る
-- - 前の判断で再接続の拠点に着いて（中にとどまって）いて、まだ相手の拠点なら、落とすまで攻め続ける（Saisetsuzoku。#102 の
--   再接続の拠点に着いた後と同じ）。攻めている間は、その拠点の中にいないものとして合流先を測る（中にいる拠点から出られる決まりで、
--   取り返す前にその拠点を通り抜けて合流しない）
-- - 待つ（向かえる合流先が無い）ときは、場面が相手の制圧（Seiatsu）で、率いる兵が残り（heisu が 1 以上）、#102 のつなぎ直すための
--   最初の相手の拠点（相手の本陣は除く）があるときだけ、孤立した攻略の部隊と同じ判断（decideKoritsu）で動かす。兵数が守備の
--   SaisetsuzokuRate 倍以上の拠点を攻め（再接続）、足りなければたどれる一番近い自分の軍の拠点へ下がって（帰還 Kikan）待つ
--   （戦力不足 Senryoku）。選んだ先は使えるうちは変えない
-- - 通れない道・候補が全部危険・両方・候補なしの場面と、上忍だけ（兵が無い）、つなぎ直す拠点が無いときは使わない（今のまま待つ）
function Hoshin.decideSeiatsuSaisetsuzoku(
	walker: Jonin,
	heisu: number?,
	previous: Decision?,
	kyotenList: { Kyoten },
	tsunagariList: { Tsunagari },
	tekiList: { Teki },
	params: Params?
): SeiatsuSaisetsuzoku
	local p = params or Config.Hoshin
	local byId = indexById(kyotenList)
	local gun = walker.gun
	-- 前の判断で着いて攻めている再接続の拠点（まだ相手の拠点のとき）
	local target = if previous and previous.riyu == "Saisetsuzoku" then previous.kyoten else nil
	local item = if target then byId[target] else nil
	local attacking = item ~= nil
		and item.gun ~= gun
		and walker.kyoten == target
		and walker.atKyoten
		and not walker.mokutekiKyoten
	local view = walker
	if attacking then
		view = table.clone(walker)
		view.atKyoten = false
	end
	local shindan = Hoshin.keiroShindan(view, kyotenList, tsunagariList, tekiList, p)
	local result: SeiatsuSaisetsuzoku = { shindan = shindan, saisetsuzoku = nil }
	if shindan.decision.kind == "Kyoten" or heisu == nil or heisu <= 0 or walker.shuryo or walker.override then
		return result
	end
	local butai: Butai = {
		id = walker.id,
		gun = gun,
		position = walker.position,
		hoshin = "Koryaku",
		-- 担当の拠点は使わない（下がる先は、たどれる一番近い自分の軍の拠点）
		tanto = "",
		kyoten = walker.kyoten,
		mokutekiKyoten = walker.mokutekiKyoten,
		atKyoten = walker.atKyoten,
		heisu = heisu,
		previous = previous,
	}
	local ctx = contextOf(butai, kyotenList, tsunagariList, byId, reachOf(butai, kyotenList, tsunagariList), p)
	if not ctx then
		return result
	end
	if attacking then
		result.saisetsuzoku = toward(ctx.reach, target :: string, "Saisetsuzoku")
		return result
	end
	if shindan.bamen ~= "Seiatsu" or closestConnected(ctx) ~= nil or next(saisetsuzokuCandidates(ctx)) == nil then
		return result
	end
	result.saisetsuzoku = decideKoritsu(ctx)
	return result
end

-- 増援で進軍を続ける防衛の上忍（decideTanki の mode Zoen）の迎え撃ち（#181 の PM判断 2026-10-23 00:38「合流を待つ将の永久停止が
-- ないこと」）。担当の拠点から離れていれば担当の拠点へ道に沿って向かい、近ければ相手の部隊へ向かう決まりは、部隊と同じ判断
-- （decide の boeiGeigeki。#102 の PM判断 2026-10-28 09:45 の3 で部隊にも使う）が持つ。decision はその判断が返した、相手の部隊の
-- 今の位置へ向かう迎え撃ち（kind Butai）で、kyoten に担当の拠点を添える（JoninService の歩きの行き先。部隊の判断には添えない）。
-- 交戦の距離に入った相手と戦うのは呼ぶ側（JoninService）のまま
local function geigekiTanki(walker: Butai, decision: Decision): Decision
	decision.kyoten = walker.tanto
	return decision
end

-- 単騎で戦う上忍（#181 の PM判断 2026-10-22 18:42。率いる部隊の無い上忍のうち、呼ぶ側が帳簿の状態から決めたもの）が向かう拠点か、
-- その場で待つ理由を決める。mode は Zoen（増援。予備兵か合流中の増援がある）か Totsugeki（突撃。率いる兵も予備兵も無い）か
-- Toppa（突破。旧仕様の、予備兵はあるが帰る道が無く待つ。今の帳簿は渡さない）、previous は前の単騎の判断。上忍を、兵数を比べない
-- 部隊と同じ形にして判断する
-- - 増援（#181 の PM判断 2026-10-23 00:38）は、hoshin（配置の部隊の方針と担当の拠点。無ければ攻略で、担当の拠点は最後に着いた拠点）の
--   部隊と同じ判断（decide）。補充へ帰らずに、今の方針で進軍・交戦を続け、増援の合流を受ける。防衛の迎え撃ちは、担当の拠点から
--   離れていれば担当の拠点へ道に沿って向かい、近ければ相手の部隊へ向かう（geigekiTanki。理由はどちらも Geigeki）。救援は部隊と同じく
--   救援が要る拠点へ向かう（Kyuen）
-- - 突撃は、攻略の部隊と同じ判断（decide）。相手の拠点を通らずにたどれる、道のりが一番近い相手の拠点を目指す（Koryaku。相手の
--   拠点には入るが先へは進まない。中にとどまって落とすまで攻める）。孤立したら（相手の拠点を通らないと本陣へつながった自分の軍の
--   拠点へ行けない）つなぎ直す最初の相手の拠点を攻めるか（Saisetsuzoku）、自分の軍の拠点へ下がる（Kikan・KeiroNashi）。
--   TettaiGun の軍は、攻め先の後方を失ったら撤退・突破する（Tettai・Toppa）。目指す相手の拠点が無ければ最後に着いた拠点か
--   一番近い自分の軍の拠点へ戻る（Shubi・Kikan）
-- - 突撃と増援の攻略の、中にいる攻め先の後方は、上忍の一つ前に着いた拠点（jonin.prevKyoten）で見る（#102 の PM判断 2026-10-28
--   09:45 の2「敵軍の単騎将軍も、攻め先に入った後の後方切断で攻撃・追撃を止め、…実際に撤退する」。部隊の prevKyoten と同じ）
-- - 突破は、相手の拠点を通らずに本陣へつながった自分の軍の拠点へたどれれば（帰れない理由が危険だけ）、道のりが一番近いその拠点へ
--   向かう（危険な拠点も通り、その場の相手と戦う）。たどれなければ（相手の制圧）、帰り道を開く最初の相手の拠点（撤退の突破・孤立の
--   再接続と同じ候補。相手の本陣は除く）のうち、前の判断の拠点がまだ候補ならそれ、無ければ道のりが一番近い拠点を攻める。
--   理由はどちらも Toppa。どちらも無ければ（通れない道など）その場で待つ（KeiroNashi）
-- 首領と、挑発などで目的地を差し替えられた上忍は判断しない（理由なしの Stay）
function Hoshin.decideTanki(
	jonin: Jonin,
	mode: string,
	previous: Decision?,
	kyotenList: { Kyoten },
	tsunagariList: { Tsunagari },
	tekiList: { Teki },
	params: Params?,
	hoshin: TankiHoshin?
): Decision
	local p = params or Config.Hoshin
	if jonin.shuryo or jonin.override then
		return stay(nil)
	end
	local walker: Butai = {
		id = jonin.id,
		gun = jonin.gun,
		position = jonin.position,
		hoshin = "Koryaku",
		tanto = jonin.kyoten or "",
		kyoten = jonin.kyoten,
		mokutekiKyoten = jonin.mokutekiKyoten,
		atKyoten = jonin.atKyoten,
		heisu = nil,
		prevKyoten = jonin.prevKyoten,
		previous = previous,
		hashi = jonin.hashi,
		iwa = jonin.iwa,
		massugu = true,
	}
	if mode == "Zoen" and hoshin then
		walker.hoshin = hoshin.hoshin
		walker.tanto = hoshin.tanto
	end
	-- 持ち場で待つ部隊の上忍は、部隊を失っても、動き出すまで持ち場にとどまって守る（#367。増援でも突撃でも。攻めに出ない）。
	-- 歩きの行き先に担当の拠点を添える（防衛の迎え撃ちと同じ。geigekiTanki）
	if hoshin and hoshin.mochiba then
		walker.tanto = hoshin.tanto
		walker.mochiba = hoshin.mochiba
		walker.mochibaKyoten = hoshin.mochibaKyoten
		local machi = Hoshin.mochibaOf(walker, tekiList, p)
		if machi then
			return geigekiTanki(walker, machi)
		end
	end
	-- 増援と突撃の攻略の上忍は、率いていた部隊の優先の攻略目標を目指し続ける（部隊を失った前後で行き先が入れ替わらない。
	-- #117 の PM判断追記 2026-11-10）。突破（旧仕様）は帰り道を開く判断なので使わない
	if hoshin and (mode == "Zoen" or mode == "Totsugeki") and walker.hoshin == "Koryaku" then
		walker.yusen = hoshin.yusen
		-- yusen の拠点にとどまる部隊の上忍は、部隊を失ってもとどまる（#159 の本人の依頼 2026-11-24）
		walker.todomaru = hoshin.todomaru
		-- yusen の拠点へ突っ込む部隊の上忍は、部隊を失っても途中の拠点を通り抜けて突っ込む（#507）
		walker.tokko = hoshin.tokko
		walker.michizoi = hoshin.michizoi
		-- 戦線の攻める先の並びのある部隊の上忍は、部隊を失っても同じ戦線の拠点を攻め、同じ拠点で待つ（#243）
		walker.sensen = hoshin.sensen
		walker.sensenTojita = hoshin.sensenTojita
		walker.matanai = hoshin.matanai
		walker.torikiru = hoshin.torikiru
	end
	if mode == "Zoen" then
		local decision = Hoshin.decide(walker, kyotenList, tsunagariList, tekiList, p)
		if decision.kind == "Butai" then
			return geigekiTanki(walker, decision)
		end
		return decision
	end
	if mode == "Totsugeki" then
		return Hoshin.decide(walker, kyotenList, tsunagariList, tekiList, p)
	end
	local ctx = contextOf(
		walker,
		kyotenList,
		tsunagariList,
		indexById(kyotenList),
		reachOf(walker, kyotenList, tsunagariList),
		p
	)
	if not ctx then
		return stay("KeiroNashi")
	end
	local home = closestConnected(ctx)
	if home then
		return toward(ctx.reach, home, "Toppa")
	end
	local candidates = saisetsuzokuCandidates(ctx)
	local prefer = if previous and previous.riyu == "Toppa" then previous.kyoten else nil
	local target = if prefer and candidates[prefer]
		then prefer
		else closest(kyotenList, ctx.reach, function(kyoten)
			return candidates[kyoten.id] == true
		end)
	if target then
		return toward(ctx.reach, target, "Toppa")
	end
	return stay("KeiroNashi")
end

-- 拠点 a から b へたどるつながりの経由点（a → b の順の写し）。つながりが無ければ空
local function keiyutenBetween(tsunagariList: { Tsunagari }, a: string, b: string): { Point }
	for _, tsunagari in tsunagariList do
		local points = tsunagari.keiyuten or {}
		if tsunagari.kyotenA == a and tsunagari.kyotenB == b then
			local list: { Point } = {}
			for _, point in points do
				table.insert(list, { x = point.x, z = point.z })
			end
			return list
		elseif tsunagari.kyotenA == b and tsunagari.kyotenB == a then
			local list: { Point } = {}
			for index = #points, 1, -1 do
				table.insert(list, { x = points[index].x, z = points[index].z })
			end
			return list
		end
	end
	return {}
end

-- 今いる道 tsunagari の上の位置 position から、道の端 endId の中心までたどる道の点（位置に一番近い区間の先の経由点と、端の中心。
-- 位置そのものは入れない）
local function michiToward(byId: { [string]: Kyoten }, tsunagari: Tsunagari, position: Point, endId: string): { Point }
	local a, b = byId[tsunagari.kyotenA], byId[tsunagari.kyotenB]
	local points: { Point } = { { x = a.x, z = a.z } }
	for _, point in tsunagari.keiyuten or {} do
		table.insert(points, { x = point.x, z = point.z })
	end
	table.insert(points, { x = b.x, z = b.z })
	-- 位置に一番近い区間（points[segment] から points[segment + 1]）
	local segment, gap = 1, math.huge
	for index = 1, #points - 1 do
		local from, to = points[index], points[index + 1]
		local dx, dz = to.x - from.x, to.z - from.z
		local length2 = dx * dx + dz * dz
		local t = if length2 > 0
			then math.clamp(((position.x - from.x) * dx + (position.z - from.z) * dz) / length2, 0, 1)
			else 0
		local here = distance(position.x, position.z, from.x + dx * t, from.z + dz * t)
		if here < gap then
			segment, gap = index, here
		end
	end
	local result: { Point } = {}
	if endId == tsunagari.kyotenB then
		for index = segment + 1, #points do
			table.insert(result, points[index])
		end
	else
		for index = segment, 1, -1 do
			table.insert(result, points[index])
		end
	end
	return result
end

-- 点の並びの長さ
local function lengthOf(points: { Point }): number
	local total = 0
	for index = 1, #points - 1 do
		total += distance(points[index].x, points[index].z, points[index + 1].x, points[index + 1].z)
	end
	return total
end

-- 測り始め sources（拠点 ID から引く道のり。start はその中にとどまっている拠点）から、道のりの一番短い拠点を毎回確定し（search と
-- 同じ。gun の拠点からだけ先へ進み、gun が通れないつながりは通らない）、拠点ごとの道のりと、たどった前の拠点を返す
-- （増援の道筋と、走る増援の迂回路の点の並びを作るのに使う）
local function searchPrev(
	byId: { [string]: Kyoten },
	neighbors: { [string]: { { id: string, length: number } } },
	gun: Gun.Gun,
	sources: { [string]: number },
	start: string?
): ({ [string]: number }, { [string]: string })
	local dist: { [string]: number } = {}
	local prev: { [string]: string } = {}
	local done: { [string]: boolean } = {}
	for id, length in sources do
		if byId[id] then
			dist[id] = length
		end
	end
	while true do
		local current: string? = nil
		local currentDistance = math.huge
		for id, value in dist do
			if not done[id] and value < currentDistance then
				current, currentDistance = id, value
			end
		end
		if not current then
			break
		end
		local id = current :: string
		done[id] = true
		if id ~= start and byId[id].gun ~= gun then
			continue
		end
		for _, neighbor in neighbors[id] or {} do
			local total = currentDistance + neighbor.length
			local known = dist[neighbor.id]
			if not done[neighbor.id] and (not known or total < known) then
				dist[neighbor.id] = total
				prev[neighbor.id] = id
			end
		end
	end
	return dist, prev
end

-- 拠点 target までたどった拠点の並び（測り始めの拠点から target まで。prev をさかのぼる）
local function chainOf(prev: { [string]: string }, target: string): { string }
	local chain: { string } = {}
	local id: string? = target
	while id do
		table.insert(chain, 1, id)
		id = prev[id]
	end
	return chain
end

-- 位置 position（今いる道 michi、中にとどまっている拠点 start。sourcesOf の結果）から拠点の並び chain をたどる点の並び（position は
-- 入れない）。今いる道の端の拠点へは道の経由点に沿って、まっすぐ向かう拠点へはその中心へ、拠点から次の拠点へはつながりの経由点と
-- 次の拠点の中心をたどる。中にとどまっている拠点からは、その中心を通らずに次の拠点へのつながりの経由点へ向かう
local function chainPoints(
	byId: { [string]: Kyoten },
	tsunagariList: { Tsunagari },
	position: Point,
	michi: Michi?,
	start: string?,
	chain: { string }
): { Point }
	local points: { Point } = {}
	local first = chain[1]
	if first and first ~= start then
		local tsunagari = if michi then michi.tsunagari else nil
		if tsunagari and (first == tsunagari.kyotenA or first == tsunagari.kyotenB) then
			for _, point in michiToward(byId, tsunagari, position, first) do
				table.insert(points, point)
			end
		else
			table.insert(points, { x = byId[first].x, z = byId[first].z })
		end
	end
	for index = 2, #chain do
		for _, point in keiyutenBetween(tsunagariList, chain[index - 1], chain[index]) do
			table.insert(points, point)
		end
		local kyoten = byId[chain[index]]
		table.insert(points, { x = kyoten.x, z = kyoten.z })
	end
	return points
end

-- 増援の道筋（#181 の PM判断 2026-10-23 00:38「補充へ帰らず、増援が将へ駆けつける」）。walker は将（率いる部隊があれば部隊の
-- 位置・最後に着いた拠点・向かっている拠点。上忍の hashi も使う）、kyori は増援を出す道のりの目安（Config.luau の Zoen 節の Kyori）。
-- - 道のりは部隊の判断と同じ測り方（sourcesOf。拠点の中にとどまっていればその拠点から、拠点の外なら今いる道の両端か、最後にいた
--   拠点・向かっている拠点へ向かってから）で、自分の軍の拠点からだけ先へ進み、通れないつながり（落石）は通らない（中にとどまって
--   いる拠点は、相手の拠点でも出られる）。相手の拠点は通り抜けない。将の今いる道に自分の軍を止める落石の岩があれば（walker の
--   iwa と上忍の hashi）、道に沿って岩を越えずに向かえる端の拠点からだけ測り、まっすぐ向かう拠点も岩を横切るものは使わない
--   （#99 の PM判断 2026-10-23 17:45。増援を岩の向こうに出さない）
-- - 本陣へたどれなければ nil。孤立（#102 の攻略の部隊の孤立と同じ。相手の拠点を通らずに本陣へつながった自分の軍の拠点へたどれない）
--   のときと、落石の岩（自軍が落とした岩も）で道が塞がれているだけのとき（兵站線はつながっている。zoenIwaDake。#114 の PM判断
--   2026-10-24 15:45）がある。どちらも増援を岩の向こうに出さない。一覧に軍の本陣が無ければ（孤立を判断しない）、たどれる自分の軍の
--   拠点から選ぶ。koritsuMinai を渡して、軍の拠点が孤立として扱わない拠点（koritsuNashi。#212）の時も同じ（#536。伊賀2 の敵の将は
--   閉じた門と味方拠点で本陣から切れているので、一番近い自分の軍の拠点への道から増援を出す。たどれる拠点が無ければ出さない）
-- - 本陣への道筋が kyori より長ければそれを返す（後方寄り）。将が本陣の近くにいて短ければ、たどれるほかの自分の軍の拠点のうち、
--   道筋が kyori より長いものの道のりが一番近い拠点、それも無ければ一番長い道筋を返す（足元に湧かせない。決めるのは Zoen.shutsugenOf）
-- - 点の並びは将の位置から始め、今いる道の上なら道の経由点に沿って端の拠点へ、まっすぐ向かう拠点ならその中心へ、拠点から次の拠点へは
--   つながりの経由点と次の拠点の中心をたどる。拠点の中にとどまっていれば、その拠点の中心を通らずに、次の拠点へのつながりの経由点へ
--   まっすぐ向かう（部隊が拠点を出るときと同じ）
function Hoshin.zoenMichi(
	walker: Butai,
	kyotenList: { Kyoten },
	tsunagariList: { Tsunagari },
	kyori: number,
	koritsuMinai: boolean?
): ZoenMichi?
	local byId = indexById(kyotenList)
	local gun = walker.gun
	local sources, start, michi = sourcesOf(walker, byId, kyotenList, tsunagariList)
	local dist, prev = searchPrev(byId, neighborsOf(byId, tsunagariList, gun), gun, sources, start)
	-- 拠点 target までの点の並び
	local function pathTo(target: string): { Point }
		local points: { Point } = { { x = walker.position.x, z = walker.position.z } }
		for _, point in chainPoints(byId, tsunagariList, walker.position, michi, start, chainOf(prev, target)) do
			table.insert(points, point)
		end
		return points
	end
	local honjin = honjinOf(kyotenList, gun)
	if honjin and dist[honjin] == nil then
		-- 本陣へたどれない。孤立として扱わない拠点の軍なら、下でたどれる自分の軍の拠点から選ぶ。ほかは孤立
		local minai = false
		if koritsuMinai then
			for _, kyoten in kyotenList do
				minai = minai or (kyoten.gun == gun and kyoten.koritsuNashi == true)
			end
		end
		if not minai then
			return nil
		end
	elseif honjin then
		local points = pathTo(honjin)
		if lengthOf(points) >= kyori then
			return { kyoten = honjin, points = points }
		end
	end
	-- 本陣が無いか、本陣への道筋が短い。たどれる自分の軍の拠点から選ぶ
	local best: ZoenMichi? = nil
	local bestDistance = math.huge
	local longest: ZoenMichi? = nil
	local longestLength = -1
	for _, kyoten in kyotenList do
		local value = dist[kyoten.id]
		if kyoten.gun ~= gun or value == nil then
			continue
		end
		local points = pathTo(kyoten.id)
		local length = lengthOf(points)
		if length >= kyori and value < bestDistance then
			best, bestDistance = { kyoten = kyoten.id, points = points }, value
		end
		if length > longestLength then
			longest, longestLength = { kyoten = kyoten.id, points = points }, length
		end
	end
	return best or longest
end

-- 増援の道筋（zoenMichi）が本陣へたどれず nil のとき、それが孤立でなく、落石の岩で道が塞がれているだけか（#114 の PM判断
-- 2026-10-24 15:45「道を通れない」と「兵站が切れた」を分ける。増援を岩の向こうに出さないのはどちらも同じ）。兵站の見方
-- （heitanViewOf。自軍の落石の岩は道を塞がない）で、zoenMichi と同じ測り方で軍の本陣へたどれれば true。一覧に軍の本陣が
-- 無いか、兵站の見方でもたどれなければ false（孤立）
function Hoshin.zoenIwaDake(walker: Butai, kyotenList: { Kyoten }, tsunagariList: { Tsunagari }): boolean
	local gun = walker.gun
	local honjin = honjinOf(kyotenList, gun)
	if not honjin then
		return false
	end
	local view, viewTsunagari = heitanViewOf(walker, tsunagariList)
	local byId = indexById(kyotenList)
	local sources, start = sourcesOf(view, byId, kyotenList, viewTsunagari)
	local dist = searchPrev(byId, neighborsOf(byId, viewTsunagari, gun), gun, sources, start)
	return dist[honjin] ~= nil
end

-- 将へ走る増援の迂回路（#99 の PM判断 2026-10-23 17:45「増援の部隊データを同じ通行判定へつなぐ」）。zoen は増援の部隊（今の位置と、
-- 自分の軍を止める落石の岩 iwa。中にとどまっている拠点は kyoten と atKyoten）、target は将（率いる部隊があれば部隊。部隊は iwa、
-- 上忍は hashi と iwa）。増援の今の位置から将の今の位置まで、部隊の判断と同じ通行判定でたどる点の並び（最初が増援の位置、最後が
-- 将の位置）を返す。たどれなければ nil（呼ぶ側は増援を今いる側にとどめ、間隔ごとに求め直す）
-- - 増援も将も、今いる道に岩があれば、道に沿って岩を越えずに向かえる端の拠点からだけ測る（sourcesOf。まっすぐ向かう拠点も、
--   まっすぐの道筋が岩を横切るものは使わない）
-- - 増援の zoen に ryotan を渡すと（HoshinService は渡す。#114 の PM判断 2026-10-27 11:46 の3）、拠点の外の増援は、相手の拠点の
--   手前にいても今いる道の両端から測る（相手の拠点から離れる側の端へ道に沿って向かえる。前は相手の拠点だけから測ったので、
--   相手に取り返された拠点の前で岩の消えるのを待っていた増援が、道の先の拠点にいる将へ向かえなかった）
-- - 拠点の間は自分の軍が通れるつながり（落石で塞がれたつながりは通らない）をたどり、自分の軍の拠点からだけ先へ進む（相手の拠点は
--   通り抜けない。将が向かえる相手の拠点には入れる）。最後の拠点から将へは、将の今いる道に沿って向かう
-- - 同じ拠点の中にいるか、同じ道の上で道に沿って間に岩が無ければ、将へまっすぐ向かう道筋も候補にする
-- - 候補のうち、道筋が岩の並びを横切るか並びの中へ入るもの（Rakuseki.yokogiruMichi の hairu）は使わず、一番短いものを選ぶ
function Hoshin.zoenUkairo(zoen: Butai, target: Butai, kyotenList: { Kyoten }, tsunagariList: { Tsunagari }): { Point }?
	local byId = indexById(kyotenList)
	local gun = zoen.gun
	local sourcesZ, startZ, michiZ = sourcesOf(zoen, byId, kyotenList, tsunagariList)
	local sourcesT, startT, michiT = sourcesOf(target, byId, kyotenList, tsunagariList)
	local from = { x = zoen.position.x, z = zoen.position.z }
	local to = { x = target.position.x, z = target.position.z }
	local candidates: { { Point } } = {}
	-- 同じ拠点の中か、同じ道の岩の同じ側なら、まっすぐ
	local onaji = startZ ~= nil and startZ == startT
	if not onaji and startZ == nil and startT == nil and michiZ and michiT and michiZ.tsunagari == michiT.tsunagari then
		onaji = not iwaBetween(zoen.iwa, byId, michiZ, michiT)
	end
	if onaji and not yokogiruOf(zoen, to) then
		table.insert(candidates, { from, to })
	end
	-- 拠点を通って
	local dist, prev = searchPrev(byId, neighborsOf(byId, tsunagariList, gun), gun, sourcesZ, startZ)
	for last in sourcesT do
		if dist[last] == nil then
			continue
		end
		local points: { Point } = { from }
		for _, point in chainPoints(byId, tsunagariList, from, michiZ, startZ, chainOf(prev, last)) do
			table.insert(points, point)
		end
		-- 最後の拠点から将へ（将がその中にとどまっていなければ、将の今いる道に沿って）
		local tsunagari = if michiT then michiT.tsunagari else nil
		if last ~= startT and tsunagari and (last == tsunagari.kyotenA or last == tsunagari.kyotenB) then
			local back = michiToward(byId, tsunagari, to, last)
			for index = #back - 1, 1, -1 do
				table.insert(points, back[index])
			end
		end
		table.insert(points, to)
		table.insert(candidates, points)
	end
	local narabi: { Rakuseki.Narabi } = {}
	for _, item in zoen.iwa or {} do
		table.insert(narabi, item.narabi)
	end
	local best: { Point }? = nil
	local bestLength = math.huge
	for _, points in candidates do
		local rest = table.move(points, 2, #points, 1, {})
		if #narabi > 0 and Rakuseki.yokogiruMichi(narabi, from.x, from.z, rest, 0, true) then
			continue
		end
		local length = lengthOf(points)
		if length < bestLength then
			best, bestLength = points, length
		end
	end
	return best
end

-- 落石の岩を見ない部隊（iwa・yokogiru・hashi を外した写し）
local function iwanashiOf(butai: Butai): Butai
	local copy = table.clone(butai)
	copy.iwa = nil
	copy.yokogiru = nil
	copy.hashi = nil
	return copy
end

-- 走る増援の迂回路（zoenUkairo）が無いとき、それが落石の岩のためだけか（#114 の PM判断 2026-10-27 11:46 の3。岩がまだある間の
-- 待ちは今までどおりにし、岩が無いのに道が無いときと、拠点の所属が変わって道が無いときだけ帰らせる）。増援と将の岩（iwa・yokogiru・
-- 上忍の hashi）と、つながりの通れない軍（落石の岩の区間と、岩が切った兵站線。どちらも岩から来る）を外した見方で、zoenUkairo と
-- 同じ測り方で将へたどれれば true
function Hoshin.zoenUkairoIwaDake(
	zoen: Butai,
	target: Butai,
	kyotenList: { Kyoten },
	tsunagariList: { Tsunagari }
): boolean
	local tsunagari: { Tsunagari } = {}
	for _, item in tsunagariList do
		local copy = table.clone(item)
		copy.blocked = nil
		copy.heitansen = nil
		table.insert(tsunagari, copy)
	end
	return Hoshin.zoenUkairo(iwanashiOf(zoen), iwanashiOf(target), kyotenList, tsunagari) ~= nil
end

-- 将へ向かえない増援が帰る道（#114 の PM判断 2026-10-27 11:46 の3「行けなければ既存の帰還・手配取消と予備兵返却の適切な経路を
-- 使う」）。zoen は増援の部隊（zoenUkairo と同じ形）。増援の今の位置から、部隊の判断と同じ通行判定（岩を越えずに向かえる側から測り、
-- 落石で塞がれたつながりと相手の拠点を通り抜けない）でたどれる自分の軍の拠点のうち、道のりが一番近いもの（同じなら一覧の先）への
-- 道筋を返す。帰った兵は予備兵へ戻るので、軍の本陣へもたどれるときだけ帰る（相手の拠点の向こうの拠点へ帰って、予備兵として将の
-- 側へ渡らない）。一覧に軍の本陣が無ければ本陣は見ない。道筋が増援の岩の並びを横切るか並びの中へ入る拠点は使わない。帰れる拠点が
-- 無ければ nil（呼ぶ側はその場で待ち、間隔ごとに求め直す）
function Hoshin.zoenKikan(zoen: Butai, kyotenList: { Kyoten }, tsunagariList: { Tsunagari }): ZoenKikan?
	local byId = indexById(kyotenList)
	local gun = zoen.gun
	local sources, start, michi = sourcesOf(zoen, byId, kyotenList, tsunagariList)
	local dist, prev = searchPrev(byId, neighborsOf(byId, tsunagariList, gun), gun, sources, start)
	local honjin = honjinOf(kyotenList, gun)
	if honjin and dist[honjin] == nil then
		return nil
	end
	local kouho: { { id: string, distance: number, order: number } } = {}
	for order, kyoten in kyotenList do
		local value = dist[kyoten.id]
		if kyoten.gun == gun and value ~= nil then
			table.insert(kouho, { id = kyoten.id, distance = value, order = order })
		end
	end
	table.sort(kouho, function(a, b)
		if a.distance ~= b.distance then
			return a.distance < b.distance
		end
		return a.order < b.order
	end)
	local narabi: { Rakuseki.Narabi } = {}
	for _, item in zoen.iwa or {} do
		table.insert(narabi, item.narabi)
	end
	local from = { x = zoen.position.x, z = zoen.position.z }
	for _, item in kouho do
		local points: { Point } = { from }
		for _, point in chainPoints(byId, tsunagariList, from, michi, start, chainOf(prev, item.id)) do
			table.insert(points, point)
		end
		local rest = table.move(points, 2, #points, 1, {})
		if #narabi == 0 or not Rakuseki.yokogiruMichi(narabi, from.x, from.z, rest, 0, true) then
			return { kyoten = item.id, points = points, tochaku = item.id == start }
		end
	end
	return nil
end

-- 範囲の目印から見た位置（localX・localZ）を、大きさ sizeX・sizeZ の範囲の中へ寄せる。中ならそのまま
function Hoshin.clampToRange(localX: number, localZ: number, sizeX: number, sizeZ: number): (number, number)
	return math.clamp(localX, -sizeX / 2, sizeX / 2), math.clamp(localZ, -sizeZ / 2, sizeZ / 2)
end

return Hoshin
