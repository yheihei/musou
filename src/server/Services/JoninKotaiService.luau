--!strict
-- 実体化圏で、上忍と首領（両軍）の個体を出し入れし、敵軍の個体を出撃メンバーと、味方軍の個体を敵軍の下忍と戦わせる。
-- データ（体力・位置・率いる部隊）は JoninService が持ち、ここは Humanoid のモデルを出して、データの位置と体力に合わせる。
-- 半径と間隔は Config.luau の Jittaikaken 節、出す・消すの判定は ReplicatedStorage.Shared.Jittaikaken にある（下忍の個体は #76）。
-- 戦い方の判断は ReplicatedStorage.Shared.Kata、型と数値は Config.luau の Kata 節にある。
--
-- - 戦闘のフェーズの間、Interval ごとに、出撃して残っているメンバーとの水平の距離で出し入れを決める。
--   AppearRadius 以内に入ったら出し、全員から DisappearRadius より離れたら消す。戦闘のフェーズが終わったら全部消す
--   （倒れて消えるのを待つ個体は、決着の後も CorpseLifetime 秒だけ残す。首領の撃破の決着では、倒れた首領の体だけを
--   決着の演出の終わりまで残す。Ketchaku.shitaiWoNokosu。#126 の PM判断 2026-11-05 22:59）
-- - 見た目は仮の見た目の共通関数（Appearance.createModel）の名札と武器に、軍の色の体力バーを足す。
--   敵軍の個体は、胴と腕をキャラクターの色の代わりに軍の色（Colors.Body。#142 の PM判断 2026-10-23「本番モデル導入までの
--   敵味方識別を先行」）で塗る。味方軍の個体はキャラクターの色のまま。雛形はキャラクターと軍ごとに作る。
--   骨の体（#139）を組み終えたキャラクター（窓口 SetKaradaDaiyaku の代役を含む。#143）は、R15 の仮の見た目の代わりに
--   KaradaService が組んだ体の写しに名札と武器を付けて雛形にする（イベントシーンの役者の雛形と同じ。ApplyDescription は当てないので
--   HipHeight は組んだときの値のまま）。骨の体はテクスチャのままで、敵軍の軍の色で塗らない（敵味方は名札の文と軍の色の体力バーと
--   予備動作の光の色で見分ける）。雛形の鍵には組んだ体の型紙の ID を足し（JoninKarada.templateKeyOf）、代役を替えるか外したら
--   次に出す個体から別の雛形にする。決まりは ReplicatedStorage.Shared.JoninKarada。
--   試験の上忍と首領は型紙が無いので、代役が無ければ軍の下忍の型紙の体を借り、武器（下忍と同じ忍者刀）ごと見た目を大きくして出す
--   （JoninKarada.kariKaradaOf・scaleOf、KaradaService.scaleBody。#143）。組めていなければ R15 の仮の見た目に武器。
--   当たりの半径は、体と武器で型の判定と押し戻しを変えないよう、武器を持たない R15 の体の大きさで測る（r15Hankei）。
--   骨の体の個体は、Animate が動かない NPC の体なので、待機と移動のモーション（Ninja パックの待機と走り）をサーバーが体の
--   水平の速さで選んで流す（JoninKarada.idoOf。反応の最中と倒れた体は待機）。歩きの加速と減速はモデルの縮尺で弱まるので、
--   物理を進める前に水平の速さを寄せる（JoninKarada.yoseSakiOf・KaradaIdo.yose）。立っているところで倒れたら、その場に寝かせる
--   （Hanno.nekasu。そのままだと体が HipHeight だけ地面へ沈む）。被弾の反応のモーションは、下忍の骨の体と同じ公開済みの刃の骨の
--   写し（Motions.geninContentOf の Bone）を、反応の状態が変わったときに下忍と同じ決まりで流す（onHoneHanno。何も流さないと
--   飛んでいる間も倒れている間も待機の姿のまま）。R15 の個体の扱いは変えない。
--   名札の文は、上忍のデータの名前（戦場の名前の「カルマ」「味方首領 ハヤテ」。Appearance.setNameTagText。#119）にする。
--   出す位置の高さは地面の高さの共通関数（Ground.placeCharacter）で決める。出す位置がその個体の軍を止める秘計の落石の岩の並びの
--   中なら、今いる側の岩の外へ寄せて出す（RakusekiService.sotoOf。#99。地面の高さの計算は岩を数えないので、そのままだと柱の中に
--   出て地面の下へ落ちる）
-- - 体はプレイヤーにもほかの個体にもぶつからない（CollisionGroups の Enemy と Mikatagun）
-- - 体力はデータに持つ。個体の Humanoid の体力とバーは、データの体力に合わせる。消えて出直しても体力は残る
-- - 出ている間は、個体の位置をデータの位置へ写す（JoninService.setPosition。首領は本陣の範囲に収まる）。
--   戦う相手がいなければ、データが戻る位置（JoninService.homeOf。率いる部隊の位置、首領は本陣の中心）から
--   HomeRadius より離れたら歩いて戻る
-- - 攻撃を受けたら（JoninService.damaged）、反応（Combat/Hanno）を始める。上忍と首領は Config.luau の
--   EnemyReaction 節の JoninScale で短く飛ぶ。地上ののけぞりの攻撃では、のけぞりの窓（ReplicatedStorage.Shared.Hirumi。
--   通常の上忍は Config.luau の Hirumi 節の Jonin、首領は Shuryo）でのけぞるか踏ん張るかを決める（#99 の PM判断 2026-10-30
--   「敵がひるまない。ひるむようにしてほしい」）。のけぞったら JoninFlinchPush だけ押し戻され、出している型をやめる。
--   1つの連なりでのけぞった秒数の合計を使い切ったら、しばらく踏ん張り（足元の輪と火花）、のけぞりが明けてから Kaeshi 秒で
--   次の型を選べる（反撃の機会を残す）。踏ん張る間に出し始めた型と、明示的に耐える型（Kata 節の Taeru。首領の大地割りと
--   衝撃波）は、予備動作から判定の終わりまで踏ん張る（後隙はのけぞる）。下忍の体の斬りでは、のけぞらずに押し戻されるだけで、
--   型は続ける（今までどおり）。のけぞらない状態（秘計の鬼神化）かは addNoFlinchProvider で登録した関数に聞き、その間は
--   押し戻されずに踏ん張る（当たったが耐えた仮エフェクトを出す）。
--   空中でのけぞりの攻撃を受けても浮かせ直さず、今の軌道のまま落ちる（#99 の PM判断 2026-10-28）
-- - 倒れたら（JoninService.defeated）、その場に倒れ、CorpseLifetime 秒後に消える。倒れた上忍と首領は出さない。
--   首領の撃破で決着したら、倒れた首領の体は寿命を過ぎても決着の演出を抜けるまで残し（nokoshi）、抜けたら消す（#126）
-- - 奈落に落ちた個体は消し、データの位置を最後に足が床に着いて立っていた位置（無ければ戻る位置）へ戻す（近くにプレイヤーが
--   いれば、そこに出直す）。飛んで落ちた個体は Combat/Hanno が onFell で知らせる。歩いて区画の端や崖から落ちた個体（押し戻しで
--   縁から落ちた個体も）は Hanno を通らないので、考える間隔ごとに、体が消える高さ（FallenPartsDestroyHeight）より下にいるか、
--   エンジンにモデルを workspace から外された個体を見つける（ochita。下忍の体の sweepFallen と同じ）。落ちている途中で全員から
--   DisappearRadius より離れて消した個体も、データの位置の真下に地面が無ければ（Ground.hasGroundAt）同じ位置へ戻す
-- - 毒の間（JoninService.isPoisoned）は、緑の煙（Fire）の仮の見た目を出す
-- - 攻撃判定の対象は getTargets で軍ごとに引く。対象の ref は個体のモデルで、idOf でキャラクター ID に戻す
--
-- 戦い（考える間隔は出し入れと同じ Interval）
-- - 戦う相手は軍ごとの Aite（狙う相手の候補の一覧と、攻撃の当て方）で決める。敵軍の個体の相手は出撃メンバー。
--   味方軍の個体の相手は敵軍の下忍の体（EnemyService の敵軍の下忍の個体と、窓口で出した下忍と上忍）。
--   味方軍の個体は、プレイヤーと味方軍の下忍の個体と敵軍の上忍・首領の個体を狙わず、型も当てない
--   （上忍同士は部隊の交戦でデータの上で戦う）
-- - 下忍の個体は防御を持たないので、味方軍の個体の与ダメージは 型の倍率 × 攻撃 のまま（EnemyService.damage で当てる）。
--   攻撃したプレイヤーを渡さないので、倒しても誰の撃破数にも数えない。味方軍の上忍と首領は秘計を使わない（判断を呼ばない）
-- - 狙う相手は、最後に攻撃してきた相手（Kata 節の AttackerMemory 秒以内）か、一番近い相手。間合い（Maai）まで近づく。
--   上忍は戻る位置から ChaseRadius の円の中、首領は本陣の範囲の中を追いかけ、外へは出ない（縁へ寄せる）。
--   狙える相手がいなければ、戻る位置へ戻る
-- - 型を選べる時刻になったら、間合いに入っている型から重みで1つ選ぶ（首領は首領だけの型も選ぶ）。
--   狙う相手の方を向いて止まり、予備動作の間は足元に判定の範囲を描いて体を光らせる（範囲は敵軍は赤、味方軍は青。体の光は
--   敵軍は赤い体に埋もれない明るい黄白、味方軍は青。#142）。
--   向きは変えないので、範囲を見て避けられる
-- - 踏み込みと狙いの固定（#99 の PM判断 2026-10-23。計算は ReplicatedStorage.Shared.Fumikomi、体を動かすのは Combat/FumikomiDosa）。
--   踏み込みのある型（袈裟斬り・連斬）は、判定の時刻ごとに、判定の時刻に終わる区間で狙いの向きへ1打ぶん踏み込み、判定は
--   踏み込んだ後の位置から出す（判定の直前に踏み込みを済ませる）。壁・道の障壁・その軍を止める落石の岩・崖の縁の手前で
--   距離だけを打ち切り、狙う相手の体へ食い込む手前でも止める。追従のある型は、予備動作の前半（最初の判定の NeraiKotei 秒前まで）
--   だけ、始めの向きから左右 Tsuibi 度の中で相手の方へゆっくり向き直り（範囲も一緒に回る）、そこから狙いを固定する
--   （避けた相手へ向き直らない）。予備動作の足元の範囲は、判定ごとに踏み込んだ後の位置（打ち切った距離まで）へずらして描き、
--   繰り返す判定は一番先まで伸ばす（移動を含む最終到達範囲）。踏み込みも追従も無い型は、今までどおり始めから固定してその場で出す
-- - 判定は攻撃判定の形（HitShape）で出し、プレイヤーへのダメージは被ダメージの窓口（DamageService.damage）を通す。
--   威力は 型の倍率 × 攻撃（支配エリアと秘計の補正込み）で、防御の軽減・無敵・ガードは窓口が決める。後隙の間も動かない
-- - 岩と道の障壁の壁に遮られる型（型の Saegirareru。遠くへ届く手裏剣打ちと衝撃波、カルマの分銅と瞳術、アトザの逢魔刻。#91 の PM判断 2026-10-29 朝、#108）は、
--   判定を出す位置（踏み込みを済ませた位置）から、狙う相手を選ぶときと同じ見通し（下の道の障壁の項の壁と、自分の軍を止める
--   落石の岩。mitooshiOf）で見通せない相手に当てない（Kata.ateruKohoOf。両軍同じ）。手裏剣の遅れて届く当たりも投げた時に決め、
--   届く時には確かめ直さない。ほかの型（袈裟斬り・連斬・旋風・大地割り）は今までどおり形に入った相手すべてに当たる。
--   拠点を攻撃する型の耐久の減りは、どの型も今までどおり判定の時刻ごとに数える
-- - 型の時間は攻撃の速さで割る。型を出し終えたら、Interval 秒（に乱数の秒数を足した後）に次の型を選ぶ
-- - 型の最中に吹き飛びか打ち上げを受けるか、のけぞったら、型をやめる。踏ん張ったら型を続ける
-- - 型のモーションは、武器種の行動のモーションを流用し（Motions.forKata）、個体の Animator で再生する（ID が 0 なら再生しない）。
--   その項目の取得元の区間（Motions.sourceForKata）を型の長さに合わせて流し、区間の終わりで止める（MotionPlayer）。
--   窓口の SetMotion で差し替えた武器種の項目は、差し替えの ID と区間で流す。ID と差し替えは個体の体の種類
--   （Appearance.motionBodyOf。骨の体の個体は Bone）ごとに選ぶ（Motions.chooseKata。#16。武器種の無い上忍と首領は刀セットで、
--   R15 の体の刀セットの ID はまだ 0）。骨の体のキャラクターごとの型（Motions.ownKataOf。#143 のハヤテの素手と、#108 の試験の上忍と
--   首領の刀）はその項目を、打つコマを判定の時刻に合わせて流す。型のモーションは個体が出たときに先に読み込む（preloadKata。#108）
-- - 敵軍の上忍と首領が考えるたびに、setHikeiDecider で登録した秘計の判断を呼ぶ。個体として出ていない上忍と首領にも呼ぶ
-- - 迎え撃ちの間（setGeigekiProvider で登録した関数が true を返す首領。#134 の比べる設定）は、追いかける範囲（本陣の範囲）の
--   中の相手を AggroRange より遠くても狙い（Kata.chooseTarget の uchi）、範囲の中を歩いて向かって型で戦う。範囲の外へは追わない
-- - 率いる部隊が撤退か突破で行き先へ動いている上忍（setTettaiProvider で登録した関数が true を返す上忍。HoshinService。#102）は、
--   相手を狙わず、戻る位置（率いる部隊の位置）へ歩いて部隊と一緒に下がる（型の最中なら出し終えてから）。攻撃は受ける。
--   挑発で誘い出されている上忍には登録した関数が false を返し、挑発の決まりのまま戦う。撤退か突破で行き先へ歩く単騎の上忍
--   （#102 の PM判断 2026-10-28 09:45 の2。HoshinService.isTankiTettaiIdo）にも true を返し、個体は戻る位置（歩いている道筋の
--   先の点）へ下がる。帰り道を塞ぐ前の相手と戦う間は false を返し、今までどおり戦う
-- - 敵軍の上忍と首領の個体は、出撃メンバーを狙えない間、追いかける範囲の中の味方軍の下忍の体を狙って型で戦う（#102 の PM判断
--   2026-11-15。味方軍の上忍と同じ当て方 hitKarada。倒れた体は部隊の兵数を 1 減らす。部隊どうしのデータの交戦は今までどおり
--   別に進む）。出撃メンバーを狙える間は、近くに体がいても出撃メンバーだけを狙う（Kata.yusenKoho）。無双とはめは今までどおり
--   プレイヤーにだけ出す。体がいない所（実体化圏の外・交戦していない間）では今までどおり戻る位置にとどまる
-- - 単騎で戦う上忍（#181。JoninService.isTanki）の個体は、近くの相手の軍の下忍の体と実際に斬り合う（#102 の PM判断
--   2026-10-23 13:45「近くに実体のある将と兵が互いを攻撃できる形へ」。両軍同じ）。敵軍の単騎の上忍も、出撃メンバーに加えて
--   味方軍の下忍の体を狙って型を当てる（当てた体は倒れたら部隊の兵数を1減らす。誰の撃破数にも数えない）。体は、追いかける
--   範囲（戻る位置の円）でなく、個体の今の位置から ChaseRadius の円の中を狙う（戻る位置が部隊を失った位置のままでも、目の前の
--   兵と戦う）。プレイヤーを狙う範囲は今までどおり
--   相手の軍の下忍の体も、近くの単騎の上忍の個体へ斬りかかる（EnemyService.setTankiProvider に、単騎の上忍の個体と当て方を
--   渡す。選び方は Tanki.semeOf）。当たったら個体どうしの1撃（JoninService.semeDamageOf）を上忍の防御で軽減して体力を減らし
--   （JoninService.damage）、白く光らせ、のけぞりの攻撃として押し戻す（のけぞらせず、型は続ける。飛んでいる・倒れている・起き上がる間は
--   反応を足さずダメージだけ。Kotaisen.hannoSuru。#99 の PM判断 2026-10-28）。斬りかかった体は最後に攻撃してきた相手として
--   覚えて狙う（プレイヤーに AttackerMemory 秒以内に攻撃されていれば、プレイヤーを先に狙う）。上忍がプレイヤーを狙っていても、
--   体の攻撃は当たる
-- - 単騎で戦う上忍の個体は、実際に戦っていない間（型で狙う相手がいなく、下忍の体に斬りかかられてもいない間）は、JoninService が
--   データの上で相手の部隊か単騎の相手の上忍と戦わせる（#102・#181。相手の部隊の体が出ていないときなど）。その間の個体は、
--   データの相手の位置（JoninService.tankiAiteIchiOf）から
--   相手の部隊の下忍の個体が出る半径（GeninKotai 節の Spread）の手前まで歩いて近づき（間に道の障壁があるか、通れる範囲の縁や
--   自分の軍を止める落石の岩でその先へ進めなければ近づかない。計算は Tanki.chikazukuIchi）、相手の方を向いて、型を選べる時刻ごとに見た目だけの型（furi）を出す。見た目だけの型は
--   型のモーションと振る音だけで、判定・予備動作の範囲・体の光・踏み込みは出さない（損害はデータの計算が数え、二重に数えない）。
--   型の最中と同じく終わるまで動かず、飛んだらやめる。AI を止めている間は近づかず、その場で相手の方を向くだけにする。
--   実際に戦っているか（狙う相手を持つか、下忍の体に斬りかかられている）は、狙う相手を決めるたびに JoninService.setKotaiNerai で
--   知らせる（その間は、データの上では戦わない。同じ兵を二重に数えない）
-- - 近方の将の拠点の攻撃（#134 の PM判断 2026-10-24 朝「近方では将が実際に拠点へ攻撃し、その攻撃に対応して耐久が減る形を優先」。
--   決まりは ReplicatedStorage.Shared.KyotenKogeki、値は Config.luau の Kyoten 節の JoninKogeki）。型で狙う相手も、単騎のデータの
--   戦いの相手もいない個体は、KyotenService.joninKogekiSakiOf が返す拠点（部隊を率いない上忍が範囲の中にいる、守備のいない相手の
--   軍の拠点。首領・挑発で誘い出された上忍・ほかの拠点へ向かう上忍は返らない）があれば、戻る位置へ戻る代わりに、拠点の中心から
--   JoninKogeki の Maai の手前へ寄り（KyotenKogeki.yoru。TsumariByo 秒近づけなければその場で）、構えて、型を選べる時刻ごとに
--   間合いを問わず重みで選んだ型を中心へ出す（予備動作の範囲・体の光・踏み込み・モーション・振る音は相手と戦う型と同じで、
--   範囲に入ったプレイヤーと体にもふだんどおり当たる）。判定の時刻ごとに KyotenService.joninKogekiAtaru で耐久を減らす
--   （将がまだその拠点を攻撃してよいときだけ当たる）。構えている間は KyotenService.setJoninKogeki で知らせ、その拠点の時間に
--   比例した減りに数えさせない（二重に数えない）。寄っている間・ほかの相手が来た・単騎のデータの戦いの相手が来た・飛ばされた・
--   AI を止めた・撤退中・消えた・倒れたら、構えを外す（時間の減りに戻る）
-- - 伏兵の奇襲のきっかけの敵将の隙（#113 の PM判断 2026-10-24 本人プレイFB「発動時点から30秒間、攻撃せず、その場の近くで極めて
--   ゆっくり後ずさる」。JoninService.isAtozusari・atozusariOf。決まりは ReplicatedStorage.Shared.Atozusari）の間の個体は、出している型
--   （予備動作中の型と見た目だけの型）をやめ、拠点の攻撃の構えを外し、狙う相手を持たず、型も見た目だけの型も選ばない。
--   型をやめる前に投げた飛び道具の当たりも、隙の間に届いたら当てない（applyHit）。体は伏兵部隊の方を向いたまま（Humanoid の
--   AutoRotate を切る）、歩く速さを Fukuhei 節の AtozusariSpeed にして、伏兵部隊から離れる向きへ後ずさる（一歩ごとに
--   JoninService.atozusariKotai で壁・範囲の外・落石の岩・首領は本陣の範囲の外を確かめ、通れなければその場で止まる。回り込まない。
--   後ずさった距離は実際に歩いた分で数え、のけぞり・吹き飛びの間に動いた分は数えない）。
--   攻撃は受け、反応（Combat/Hanno）もふだんどおり。敵軍の上忍と首領は秘計の判断も呼ばない。隙が終わったら、歩く速さと
--   AutoRotate を戻して、次の判断から今までどおり戦う。AI を止めている間（SetJoninAI false）も、隙の間は後ずさる
-- - 狙う相手が変わったら targetChanged、型を出し始めたら kataStarted で知らせる（首領戦の記録が受ける）
-- - 判定を出したときの仮エフェクト（見た目 Mitame の無い判定の半透明の板）の色は、個体の軍で引く（Kata.hanteiIroOf。#332。
--   味方軍は軍の色で付いてくる人物と同じ、敵軍は橙）。出し始めた型は人物ごと・型ごとに数え（ugokiWo。KataKazoe.luau）、
--   窓口の DumpKataKazu で読む（確認用）
-- - 窓口の SetJoninAI false で戦いと秘計の判断を止める（個体は戻る位置へ戻る）。UseKata で型を1回出させる（続きのある型は続きも出る）
-- - キャラクターごとの型（Config.luau の Kata 節の Kojin。#108 のカルマ）を持つ個体は、その型だけを選ぶ（Kata.listOf）。
--   味方の人物の型（Kata 節の MikataKojin）も同じ口（Kata.kojinOf）から読む。令・結・餡音・紫苑は、伊賀2 の付いてくる人物と同じ
--   型の表を、伊賀3 の部隊の将としてここで出す（#332。ここに人物ごとの分岐は無い。はめの見張り Hamari と敵のガードの反撃の
--   型は持たない）。型を出したら
--   Machi 秒は選ばない（Kata.choose。出した時刻を machi に書く）。続きのある型（Tsugi）は、後隙が明けたら次の判断を待たずに続きを
--   出す（tsugiWoDasu。のけぞった型は cancelRun で run が消えるので続かない）。足元の範囲は YochoNokoru の型だけ判定の終わりまで残す。
--   分銅の型は個体の Attribute（Kusari.KATA・AT・BAI）に出している型を書き、描くのはクライアントの KusariController
-- - 奥義の共通の仕組み（#693。どれも省ける欄で、書かない型と将は今までどおり。計算は KataOugi.luau）。体力で 1 度だけ出す型
--   （Kata 節の TairyokuWaza。出会いの ID ごとの行）は、割合を切ったら、のけぞりを抜けて、型の間隔を待たずに出す（tairyokuDeDasu）。
--   代償（型の Daisho）は判定の終わりに体力を失う（daishoWoHarau）。順に出る予兆（判定の YochoMae）は、判定ごとの時刻に範囲を
--   描く（yochoJunWoHajimeru）。続けて置く当たり（Oki の Ashimoto）は KataOkiService が置く。窓口は SetTairyokuWaza・DumpKataOugi
-- - 見た目を型の表の欄で決める大技（#293）。飛ぶ物は判定の Mitame（手裏剣か狐火の玉）で選び、続けて投げる型は初発の時刻・数・間隔を
--   個体の Attribute に書く（kataNageWo。描くのは NageShurikenController）。分身の出る型（Bunshin）は、型 ID と分身の出る間の時刻を
--   書く（kusariWo。Bunshin.luau の KATA・KARA・MADE。描くのは BunshinController）。どちらも判定・秒・予兆は変えない
-- - 追う境界（#159 の PM判断 2026-11-20 15:45。計算は OiKyokai.luau、値は Config.luau の Kata 節の OiKyokai）。配置の部隊の oiKyokai
--   （Haichi.luau。今は Iga2Shin の七の砦の 3 部隊）を持つ個体は、moto の拠点の中心から saki の拠点の中心へ向かう軸の上で Deru を
--   超えたプレイヤーを、狙う相手の候補から外す（fight。Modoru を下回るまで外したまま）。候補がいなくなれば、今までどおり戻る位置へ
--   戻る。軸は個体を出すときに 1 回引く（oiKyokaiJikuOf）。型の判定・ダメージ・体力・再起は変えない（出している型は外の相手にも
--   当たり、続きのある型と UseKata は候補を絞らない）。外の相手でも、この個体を AttackerMemory 秒以内に攻撃していれば狙う
--   （OiKyokai.hazusu。外から一方的に攻撃されない）。窓口 SetOiKyokai off の間は、境界の無い個体と同じ動き
-- - 伊賀2 の襲来側 3 人（咲耶・狐白・岩爺の仮の役と、七の砦の …Ato。#194 の本人の試遊 2026-11-24）は、カルマたちと同じく
--   キャラクターごとの型（Kojin）とはめの見張り（Hamari）を持つ。通常の 3 段・チャージ・乱舞を、共通の型の代わりに出す（抽選・
--   敵のガードの反撃・拠点の攻撃・見た目だけの型のどれも。選び方・待ち・はめ抜けの処理はカルマたちと同じで、ここに人物ごとの分岐は無い）
-- - 仮の役の試験用の型（Config.luau の Kata 節の Kari。#194 の PM判断 2026-11-20 11:45）は、窓口 SetKariKata on の間だけ、仮の役が
--   プレイヤーや体と戦う抽選（fight）と敵のガードの反撃で今の型に加えて選ぶ（Kata.listOf の kari）。既定は切（伊賀2 の新しい配置だけ出撃から入）。
--   拠点の攻撃・見た目だけの型には加えない。動きは人物ごとに作った骨の動き（Ugoki.luau。サーバーは
--   アニメーションを流さず、動きの名前と時刻を個体に書く）で、秒は攻撃の速さで割らない（Tosoku）。UseKata では切のままでもその仮の役に出せ、向き（度）を渡すと相手の方から回した向きへ出す（撮影用）。
--   入れている間は、咲耶と岩爺の仮の役（Kari の BukiNashi）の右手の代役の刀を見えなくする（bukiWoKakusu。個体の写しの部品の
--   Transparency だけ。切ると戻し、入れている間に出た個体にも効く。#194 の PM判断 2026-11-20 13:45）。
--   横へかわす型（型の Kawashi。狐白の変わり身の候補だけ）は、型を出し始めたときの向きのまま体の左（動ける距離が短ければ右、右も
--   短ければ動かない。Kawarimi.luau）へずらす（kawashiWoHajimeru）。踏み込みと同じ光線（FumikomiDosa.reach。個体の衝突のグループで
--   ぶつかる壁・門の壁と閉じた扉・道の障壁の柵と岩・その軍を止める落石の岩、足元の端、道の障壁の通れる範囲）で距離を打ち切り、
--   型をやめたら止まる。判定・無敵・予兆は足さない
-- - 同心円の衝撃波（判定の Nami。アトザの逢魔刻。#108 の PM判断 2026-11-05 18:40）は、判定の時刻の位置を中心に型の Active 秒（型の速さを掛ける前。#451）で外周まで広がり、届いた相手に 1 回だけ当たる
--   （namiWoHashiraseru。決まりは ReplicatedStorage.Shared.Nami）。見通しは届いた時に確かめる（Kata.ateruKohoOf）。輪は波の先に合わせて描き、型をやめたら波も止まる。窓口 DumpNami で読む。
--   夕闇の色はクライアントの OmagatokiController が、分銅の型と同じ Attribute を見て描く
-- - はめの見張り（Config.luau の Kata 節の Hamari を持つキャラクター。#108 の PM判断 2026-11-03 07:30。決まりは
--   ReplicatedStorage.Shared.Hamari）。考える間隔ごとに、プレイヤーの攻撃で始まった反応で動けない秒を数え（hamariWoSusumeru）、合計が
--   Genkai に達して型の待ちが明けていたら用意する。構えで防いだ当たり（下の敵のガード）が窓の中に Kaisu 回に達したときも同じ（#108 の PM判断 2026-11-04 20:48。Config.luau の TekiGuard 節の
--   Hamari。実際に防いだ当たりだけで、同じ瞬間の当たりは1回ずつ数える。被弾の反応の秒とは別なので二重に数えない。構えの間は用意を始めず、解いた後の判断で用意に進む）。用意の間は飛ばされ直さず（onDamaged で反応をのけぞりに替えて踏ん張らせる）、
--   のけぞり・倒れ・起き上がりの途中なら待たずに今すぐ立ち（hamariDeOkiru。本人 2026-11-03）、飛んでいれば今の軌道のまま落ちて着地で
--   立つ。立ったら、相手が Todoku の中なら型を出す（予兆の範囲と体の光は普段の型と同じ）。相手が離れていたら出さず、
--   Todoku の中に気絶しているプレイヤーがいる間は待つ（fight）。用意は Kigen 秒で切れ、撤退・隙の後ずさり・AI を止めたらやめる。
--   窓口 DumpHamari で合計と記録を読む
-- - 無双（発動音の型 MusouHatsudo）は普段の抽選でもたまに出す（本人 2026-11-03）。プレイヤーを狙っていて、判定の届く所に気絶している人が
--   いないときだけ選ぶ（musouWoEraberu）。下忍や拠点へは出さない。抽選の待ちは machi、はめの待ちは hamariMachi で分ける。抽選で出した直後でも
--   はめられたら出せるように、抽選ではめの待ちを使わず、はめで出したら抽選の待ちも始める。どちらから出しても判定の終わりまで無敵で
--   （JoninService.setMuteki。当たりは踏ん張りの波紋で見せる）飛ばされず、後隙は反撃の機会なので無敵にしない
-- - 敵のガード（#108 の PM判断 2026-11-04 20:48、本人「敵もガード」「上忍 < 名前あり武将 < 首領」。決まりは ReplicatedStorage.Shared.TekiGuard、値は
--   Config.luau の TekiGuard 節。構えの動きは将の体の共通の部品 Combat/Kamae で、伊賀2 の味方の人物の体も同じ部品で構える）。
--   敵軍の上忍と首領は、プレイヤーの攻撃の段の開始（ActionService.started）ごとに引く。味方軍の名前のある将は、敵軍の将が型を
--   出し始めたときに同じ決まりで引く（mikataKamaeWoHiku。2026-12-15 の本人の依頼。率は Ritsu の Mikata）。敵軍の将は、届く距離の中で相手が正面にいて
--   攻撃がこちらへ向いていて間に壁と岩が無ければ1回引く（毎フレームや1命中ごとに引き直さない）。型の最中・後隙・のけぞり・ダウン・はめの用意・無敵・
--   隙の後ずさり・撤退・飛んでいる間は引かず、構えもしない（kamaerarenaiRiyu。型や反応をキャンセルしない）。AI を止めている間も引かない。
--   当たったら反応の猶予の後に構える。一度構えたら後の段では引き直さず、防ぐたびに残りを延ばし、上限で打ち切る（#108 の PM判断 2026-11-04 22:45）。解いた時に 1 回でも防いでいたら
--   反撃する（hangeki。次の判断で 1 回だけ。fight）。はめの見張りの条件を満たしていれば固有の無双（hamariWoDasu）、そうでなければチャージの型（Config の Charge。待ちは縮めず、予兆はふだんの型と同じで、
--   判定の終わりまで通常の当たりでのけぞらない）、届く型が無ければ次の型を選べる時刻を早めずふだんの決まりへ戻す（#108 の PM判断 2026-11-05 07:30）。はめの見張りは構えの間は防いだ数で用意を始めない（解いてから決める）。
--   反撃を決めてから次の判断まで Tsunagi 秒は構えたままで、1 回の構えは最大 Joshi + Tsunagi 秒（3.3 秒。TekiGuard.saidaiByo）。反撃が出なくても期限で解く。
--   構えの間は型を選ばず歩かない（updateKotai）。骨の体はプレイヤーのガードのクリップを流し（Motions.kamaeOf）、
--   ID が 0 の体は体を光らせる。構えの間に受けた防げる種類の正面の当たりは JoninService.damage の入口で止め（tekiGuardWoUkeru）、ダメージ 0・反応なしで、ガードの音と輪
--   （Vfx.tekiGuard）を出して押し戻す（GuardOshi・Hanno.guardOshi。同じ命中の重複は1回）。正面以外は今までどおり被弾し、のけぞれば構えは解ける。
--   窓口は DumpTekiGuard（状態と数）・SetTekiGuard（率の上書き）・TekiGuardKamae（構えの強制。AI を止めていても動く）
-- - 道の障壁（#129 の可逆の試験。MichiShohekiService）を置いている間は、出す位置を通れる範囲の中へ寄せ、歩く先（相手への
--   間合い・戻る位置）を壁を回り込む次の点にし（MichiShohekiService.nextPoint）、壁の向こうの相手を狙わない。
--   自分の軍を止める落石の岩の向こうの相手も、型で狙わない（Rakuseki.mitooshiOf。データの上の戦いの相手と同じ岩。#114 の PM判断
--   2026-10-24 15:45・17:45「岩を挟んだまま相互ダメージを継続しない」。狙っている相手との間に岩が来たら次の判断で選び直す）。
--   手裏剣打ちと衝撃波は、壁と岩の向こうの相手に当たりもしない（上の判定の項。#91）。
--   上忍と首領が戻る位置へ歩くときは、データの歩きと同じく自分の軍を止める落石の岩の並びを除いた迂回路をたどる（#129 の PM判断
--   2026-10-22 09:45。迂回路が無ければ JoninService が上忍の戻る位置を、今いる側から行ける拠点かとどまる位置に替える。
--   首領も岩をよける。#226 の PM判断 2026-12-01。迂回路が無い間、首領はその場にとどまる）。
--   飛んでも倒れてもいない個体が範囲の外（壁の上や外）にいたら、範囲の中の一番近い点へ戻し、データの位置も合わせる。
--   戻す点がその個体の軍を止める落石の岩の並びの中なら、戻す前にいた側の岩の外へ寄せる
-- - 兵站切断（#101 の PM判断 2026-11-04 20:49。決まりは HeitanSetsudan.luau）は Jonin.setHeitanSetsudan が能力値に足す。個体は判断ごとに
--   歩く速さと表示のタグを合わせ（syncHeitanSetsudan）、出している型は始めた時の攻撃の速さのまま次の型から変わる

local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ActionState = require(ReplicatedStorage.Shared.ActionState)
local Appearance = require(ReplicatedStorage.Shared.Appearance)
local Atozusari = require(ReplicatedStorage.Shared.Atozusari)
local Characters = require(ReplicatedStorage.Shared.Characters)
local Colors = require(ReplicatedStorage.Shared.Colors)
local Config = require(ReplicatedStorage.Shared.Config)
local Ground = require(ReplicatedStorage.Shared.Ground)
local GuardOshi = require(ReplicatedStorage.Shared.GuardOshi)
local Gun = require(ReplicatedStorage.Shared.Gun)
local Hamari = require(ReplicatedStorage.Shared.Hamari)
local HeitanSetsudan = require(ReplicatedStorage.Shared.HeitanSetsudan)
local Hirumi = require(ReplicatedStorage.Shared.Hirumi)
local HitShape = require(ReplicatedStorage.Shared.HitShape)
local Hoshin = require(ReplicatedStorage.Shared.Hoshin)
local Jittaikaken = require(ReplicatedStorage.Shared.Jittaikaken)
local Jonin = require(ReplicatedStorage.Shared.Jonin)
local JoninKarada = require(ReplicatedStorage.Shared.JoninKarada)
local Fumikomi = require(ReplicatedStorage.Shared.Fumikomi)
local KaradaIdo = require(ReplicatedStorage.Shared.KaradaIdo)
local Kata = require(ReplicatedStorage.Shared.Kata)
local KataOto = require(ReplicatedStorage.Shared.KataOto)
local Kawarimi = require(ReplicatedStorage.Shared.Kawarimi)
local KosenFuri = require(ReplicatedStorage.Shared.KosenFuri)
local Ketchaku = require(ReplicatedStorage.Shared.Ketchaku)
local KogekiYotei = require(ReplicatedStorage.Shared.KogekiYotei)
local Kusari = require(ReplicatedStorage.Shared.Kusari)
local KyotenKogeki = require(ReplicatedStorage.Shared.KyotenKogeki)
local MotionPlayer = require(ReplicatedStorage.Shared.MotionPlayer)
local Motions = require(ReplicatedStorage.Shared.Motions)
local Nami = require(ReplicatedStorage.Shared.Nami)
local OiKyokai = require(ReplicatedStorage.Shared.OiKyokai)
local Rakuseki = require(ReplicatedStorage.Shared.Rakuseki)
local ShurikenMitame = require(ReplicatedStorage.Shared.ShurikenMitame)
local Kanki = require(ReplicatedStorage.Shared.Kanki)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local TatakiOto = require(ReplicatedStorage.Shared.TatakiOto)
local StagePhase = require(ReplicatedStorage.Shared.StagePhase)
local Stats = require(ReplicatedStorage.Shared.Stats)
local Tanki = require(ReplicatedStorage.Shared.Tanki)
local TekiGuard = require(ReplicatedStorage.Shared.TekiGuard)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local CollisionGroups = require(script.Parent.Parent.CollisionGroups)
local Kasanari = require(script.Parent.Parent.Kasanari)
local FumikomiDosa = require(script.Parent.Parent.Combat.FumikomiDosa)
local Hanno = require(script.Parent.Parent.Combat.Hanno)
local Kamae = require(script.Parent.Parent.Combat.Kamae)
local ShoUke = require(script.Parent.Parent.Combat.ShoUke)
local Hitbox = require(script.Parent.Parent.Combat.Hitbox)
local Vfx = require(script.Parent.Parent.Combat.Vfx)
local ActionService = require(script.Parent.ActionService)
local ButaiService = require(script.Parent.ButaiService)
local DamageService = require(script.Parent.DamageService)
local EnemyService = require(script.Parent.EnemyService)
local JoninService = require(script.Parent.JoninService)
local KaradaService = require(script.Parent.KaradaService)
local KyotenService = require(script.Parent.KyotenService)
local MichiShohekiService = require(script.Parent.MichiShohekiService)
local PlayerService = require(script.Parent.PlayerService)
local RakusekiService = require(script.Parent.RakusekiService)
local StageService = require(script.Parent.StageService)

-- 攻撃を当てた結果。result は被ダメージの窓口の結果（Hit・Invulnerable・Guard）、amount は与えたダメージ、
-- health は当てた後の相手の体力
export type HitResult = {
	result: string,
	amount: number,
	health: number?,
}

-- 下忍の体と敵軍の将へ当てる判定のうち、反応に要る欄（Config.HitDef の同じ欄。判定の形を持たない攻撃も同じ当て方に通せる）
export type KaradaAtari = {
	Reaction: Config.Reaction,
	Knockback: number,
	Futtobi: boolean?,
	Oshi: number?,
	Tsuranuku: boolean?,
}

-- 個体が戦う相手。軍ごとに、狙う相手の候補の一覧と、攻撃の当て方を渡す
export type Aite = {
	-- 狙う相手と、判定を当てる相手の候補（位置と体の水平の半径）。ref は相手を見分ける値（プレイヤーは Player）
	list: () -> { HitShape.Target<Instance> },
	-- 相手 ref に、攻撃元の位置 origin・防御で軽減する前の威力 power・判定 hit の攻撃を当てる。当てられなければ nil。
	-- sho は攻撃した将のキャラクター ID（下忍の体へ当てるときだけ使う。倒れた体の兵数の減少の出どころ。#102）。kataId は出している
	-- 型（敵軍の将へ当てるときだけ使う。構えで防げる種類かを決める。#685）
	hit: (
		ref: Instance,
		origin: Vector3,
		power: number,
		hit: Config.HitDef,
		sho: string?,
		kataId: string?
	) -> HitResult?,
	-- 相手 ref が気絶して動けないか（はめの無双を、明けて逃げる時間を残すまで待つ。#108）。無ければ見ない
	kizetsu: ((ref: Instance) -> boolean)?,
}

-- 守る人物の体（付いてくる人物。TsuijuService が登録する。#159 の PM判断 2026-11-21）。敵軍の上忍と首領の型の判定を当てる相手に
-- だけ足す（狙う相手には入れない。プレイヤーや味方軍の下忍を狙った型の範囲に入ったときだけ当たる）。当て方は Aite の hit と
-- 同じ形で、判定の反応（のけぞり・吹き飛ばし・打ち上げ）も体に始める（本人の依頼 2026-11-29。前は体力だけを減らした）
export type GoeiAite = {
	list: () -> { HitShape.Target<Instance> },
	-- 体 ref に、攻撃元の位置 origin・防御で軽減する前の威力 power・判定 hit の攻撃を当てる。守る人物の体でないか、
	-- 当てられなければ nil。kataId は出している型（防げる種類かを決める）。ガードの構えで防いだら result は Guard
	hit: (
		ref: Instance,
		origin: Vector3,
		power: number,
		hit: Config.HitDef,
		sho: string?,
		kataId: string?
	) -> HitResult?,
}

-- 秘計を使う判断に渡す、考える間隔ごとの敵軍の上忍か首領の様子
export type Situation = {
	-- 上忍か首領のデータ（体力・能力値・位置・首領か・率いる部隊）
	jonin: Jonin.Jonin,
	-- 個体として出ているか
	kotai: boolean,
	-- 個体が狙っている相手。個体が出ていないか、狙う相手がいなければ nil
	target: Instance?,
	-- 考えた時刻（os.clock）
	now: number,
}

-- 出している型
type Run = {
	-- 型 ID
	id: string,
	-- 判定を出す向き（予備動作を始めたときに、狙う相手の方を向いた向き。追従のある型は、狙いを固定するまで相手の方へ向き直る）
	look: Vector3,
	-- 予備動作の体の光
	marks: { Instance },
	-- 予備動作の足元の範囲（追従で一緒に回し、踏み込める距離が変わったら描き直す）
	areas: { BasePart },
	-- 再生しているモーション
	track: AnimationTrack?,
	-- 型と、攻撃の速さで割ったタイムライン、型を出し始めた時刻（os.clock）、足元の範囲を描く地面の高さ
	entry: Kata.Entry,
	timeline: ActionState.Timeline,
	startedAt: number,
	groundY: number,
	-- 同心円の衝撃波（判定の Nami）が外周まで広がる秒（型の速さを掛ける前の Active。Kata.namiByoOf。#451）。無ければ timeline.Active
	namiByo: number?,
	-- 踏み込みの計画と、打ち切った踏み込みの距離（#99）
	plan: Fumikomi.Plan,
	allowed: number,
	-- 踏み込みと追従（踏み込みも追従も無い型は nil）
	dosa: FumikomiDosa.Dosa?,
	-- 横へかわす移動（型の Kawashi。#194。動かない型と、どちらの側へも動けなかったときは nil）
	kawashi: FumikomiDosa.Dosa?,
	-- 足元の範囲を描き終えたか（描く前の向きの知らせは受けない）
	drawn: boolean,
	-- 単騎でデータの上で戦う間の、見た目だけの型か（判定・範囲・光・踏み込みを出さない。#102・#181）
	furi: boolean?,
	-- 部隊の交戦で上忍どうしが戦う間の見た目だけの型か（furi でもある。次に型を選べる時刻と型の待ちを書かず、実戦の判断は
	-- 型の最中と数えない。KosenFuri.jissenNoKata。#102 の PM判断 2026-11-12 22:54・2026-11-13）
	kosen: boolean?,
	-- はめの見張りの用意から出した型か（判定の終わりまで飛ばされ直さない。#108）
	musou: boolean?,
	-- 近方の将の拠点の攻撃の型なら、攻撃している拠点 ID（判定の時刻ごとに拠点の耐久を減らす。#134）
	kyoten: string?,
	-- 明示的に耐える型か、踏ん張る間に出し始めた型なら、のけぞらずに踏ん張る間が切れる時刻（判定の終わり。os.clock。#99）
	taeruMade: number?,
	-- 手裏剣を投げる型の、投げるサーバーの時刻（kataNageWo。#108）。続けて投げる型は初発の時刻（#293）
	nageAt: number?,
	-- 続けて投げる型（#293。イズナの管狐の弾）の、投げる数と間隔（秒）と、判定を出して投げた数（fireHit が数える）
	nageKazu: number?,
	nageMa: number?,
	nageta: number?,
	-- 戦う相手と、狙う相手（続きの型を出すときに使う。#108）
	aite: Aite?,
	aiteRef: Instance?,
	-- 順に出る予兆（判定の YochoMae。#693）のうち、もう出した物。判定の番号 → 消す時刻（型を出し始めてからの秒）と範囲の部品
	-- （部品は areas にも入れ、向き直り・消すのは一緒に扱う）
	jun: { [number]: { made: number, parts: { BasePart } } }?,
	-- 1 人に 1 回の当たり（判定の HitoriIchido。#703）を、この型でもう決めた相手。その欄のある判定が当たるまで nil
	ichidoSumi: { [Instance]: boolean }?,
	-- 体力で出した型か（#693。判定の終わりまで飛ばされ直さない）
	tairyoku: boolean?,
	-- 途中でやめたか（cancelRun。遅れて届く代償と「出した」の印を捨てる。#693）
	yameta: boolean?,
}

-- 最後に出した型の踏み込み（確認用）
type FumikomiRecord = {
	kata: string,
	dosa: FumikomiDosa.Dosa,
}

-- 最後に出した横へかわす型の移動（確認用。#194）。左と右へ動ける距離（打ち切った後）、選んだ側（動かなければ nil）、動かした様子
type KawashiRecord = {
	kata: string,
	hidari: number,
	migi: number,
	gawa: Kawarimi.Gawa?,
	dosa: FumikomiDosa.Dosa?,
}

-- 最後に型の判定を当てた結果（確認用）
type HitRecord = {
	kata: string,
	-- 当てた相手の名前
	target: string,
	result: string,
	amount: number,
	health: number?,
}

-- 骨の体の個体の待機と移動のモーション（#143）。流している項目（Idle・Run）とそのトラック、体が止まった時刻（os.clock）と、
-- 流している被弾の反応のモーションの項目（Motions.geninReactionOf）とそのトラック
type Ido = {
	item: string?,
	track: AnimationTrack?,
	stillSince: number?,
	hannoItem: string?,
	hannoTrack: AnimationTrack?,
}

-- 出ている個体
-- 追う境界の軸。moto と saki は拠点の中心（ワールドの x, z）
type OiKyokaiJiku = {
	moto: OiKyokai.Point,
	saki: OiKyokai.Point,
}

type Kotai = {
	id: string,
	gun: Gun.Gun,
	model: Model,
	humanoid: Humanoid,
	root: BasePart,
	-- 攻撃判定で使う水平の半径
	radius: number,
	-- 攻撃を受けた反応（Combat/Hanno）
	body: Hanno.Body,
	-- 倒れて消えるのを待っているか
	dying: boolean,
	-- 首領か（倒れた体を決着の演出の間だけ残すかに使う。#126）
	shuryo: boolean,
	-- 倒れた時刻（os.clock）
	taoretaAt: number?,
	-- 倒れてからの寿命（CorpseLifetime）を過ぎた後も、首領の撃破の決着の演出の間だけ残しているか（#126）
	nokoshi: boolean?,
	-- 兵站切断の表示のタグ（HeitanSetsudan.TAG）を付けているか（#101）
	heitanSetsudan: boolean?,
	-- 行軍の歩調（Kogun.luau）。この判断で決めた歩く速さ（動いている部隊について歩く間だけ。無ければ将の歩く速さ）と、
	-- 戻る位置を最後に見た点、動いたのを見た時刻（判断の now）
	kogunHayasa: number?,
	homeX: number?,
	homeZ: number?,
	homeUgoitaAt: number?,
	-- 体に付けている全身のオーラのタグ（#331。将の見た目の欄 JoninService.mitameOf の aura の種類のタグ。無ければ nil）
	auraTag: string?,
	-- プレイヤーへの当たりの音を最後に鳴らした時刻（os.clock。KataOto.luau）
	atariOtoAt: number,
	-- 体力バーに出している残りの割合
	barRate: number?,
	-- 狙っている相手（Aite の候補の ref）
	target: Instance?,
	-- 最後に攻撃してきた相手と、その時刻（os.clock）
	lastAttacker: Instance?,
	lastAttackedAt: number,
	-- 次に型を選べる時刻（os.clock）
	nextKataAt: number,
	-- 部隊の交戦で上忍どうしが戦う間の見た目だけの型を、次に出せる時刻（os.clock。相手がいない間は nil。#102）
	kosenFuriAt: number?,
	-- 型 ID から引く、その型を選べるようになる時刻（os.clock。Machi と HajimeMachi のある型だけ。#108）
	machi: { [string]: number },
	-- はめで無双を出せる時刻（出した後の待ち。抽選の待ちは machi）。出していなければ nil
	hamariMachi: number?,
	-- はめの見張りの状態（Kata 節の Hamari を持つキャラクターだけ）と、今の反応がプレイヤーの攻撃で始まったか（#108）
	hamari: Hamari.Jotai?,
	hannoPlayer: boolean,
	-- 出している型
	run: Run?,
	-- 最後に型の判定を当てた結果（確認用）
	lastHit: HitRecord?,
	-- 下忍の体の斬りを受けた回数。反応を足した数 hanno と、飛んでいる・倒れている・起き上がる間でダメージだけにした数 dake（確認用）
	semeUke: { hanno: number, dake: number },
	-- 最後に出した型の踏み込み（確認用）
	lastFumikomi: FumikomiRecord?,
	-- 最後に出した横へかわす型の移動（確認用。#194）
	lastKawashi: KawashiRecord?,
	-- 試験用の型を入れている間に見えなくした右手の武器の部品と、元の Transparency（#194。見えなくしていなければ nil）
	bukiMoto: { [BasePart]: number }?,
	-- 最後に反応の最中でなく、足が床に着いて立っていた水平の位置（奈落に落ちたときに戻す先。縁から歩き出て落ちている途中の
	-- 位置は覚えない）
	groundPoint: Kata.Point?,
	-- モーション（Animation.AnimationId に入れる文字列）から引く、読み込んだトラック
	tracks: { [string]: AnimationTrack },
	-- 近方で攻撃している拠点 ID と、中心へ寄る間の記録（KyotenKogeki.yoru）と、構えて攻撃しているか（#134。攻撃していなければ nil）
	kyotenKogeki: { kyoten: string, yori: KyotenKogeki.Yori, kamae: boolean }?,
	-- 伏兵の奇襲のきっかけの隙で、歩く速さと AutoRotate を替えているか、と最後に後ずさりを進めた時刻（os.clock）と位置（#113）
	atozusari: boolean?,
	atozusariAt: number?,
	atozusariIchi: Kata.Point?,
	-- 敵のガードの構えの状態（敵軍の個体だけ。#108）と、構えのモーションか光、予定と解く時刻の予約の番号（解いたら増やして予約を捨てる）、
	-- 防いだ当たりの押し戻しの重なりの覚え（GuardOshi）
	tekiGuard: TekiGuard.Jotai?,
	kamaeTrack: AnimationTrack?,
	kamaeHikari: Highlight?,
	kamaeBan: number,
	-- 構えを解いたので、次の判断で反撃するか（#108。1 回だけで、重ねない）
	hangeki: boolean?,
	guardOshi: GuardOshi.Jotai,
	-- 骨の体の個体なら、組んだ体の型紙の ID（代役なら借りた型紙。#143）と、流している待機か移動のモーション（Idle・Run）・
	-- そのトラック・止まった時刻（os.clock）。R15 の個体は nil
	hone: string?,
	ido: Ido?,
	-- 追う境界の軸（#159 の PM判断 2026-11-20 15:45）。配置の部隊の oiKyokai を持つ個体だけ。個体を出すときに 1 回引く
	oiKyokai: OiKyokaiJiku?,
	-- プレイヤーごとの、前の判断で境界の外だったか（fight が判断のたびに、候補のプレイヤーだけで作り直す。抜けた人は残らない）
	oiKyokaiSoto: { [Player]: boolean }?,
	-- 最後の判断で、狙う相手へ近づいて止まる位置（追いかける範囲と道の障壁へ寄せた後。窓口の DumpJoninKotai の semeSaki。#196）
	semeSaki: Kata.Point?,
	-- 普段の抽選の記録（型ごとの、候補に入った回数と外れた理由。確認用。窓口の DumpJoninKotai の erabi。#298）
	erabi: Kata.ErabiKiroku?,
	-- 型の間隔の記録（掛けた倍率・引いた間隔・実際に空いた秒。確認用。窓口の DumpJoninKotai の kankaku。#331）
	kankaku: Kata.KankakuKiroku?,
	-- 最後に出し始めた型の秒の記録（確認用。窓口の DumpJoninKotai の kataByo。#426。kataTimelineOf が書く）
	kataByo: { [string]: any }?,
	-- 味方軍の個体が敵軍の将の個体を狙う判断（#361。Engun.neraiOf。engunKohoWo と engunKimeru が書く）。
	-- engunNerai は、今狙っている敵軍の将を狙う理由（Dochu 加勢の枠で入った・AiteNashi ほかに戦う相手がいないので向かった。
	-- 敵軍の将を狙っていない間は nil）。engunKoho は、最後の判断で狙えた敵軍の将の個体ごとの理由。engunAiteAri は、最後の
	-- 判断でほかに戦う相手（狙える敵軍の下忍の体）がいたか。engunHandan は、最後の判断の敵軍の将の ID ごとの結果（確認用。
	-- DumpJoninKotai の engun の handan）
	engunNerai: ("Dochu" | "AiteNashi")?,
	engunKoho: { [Instance]: "Dochu" | "AiteNashi" }?,
	engunAiteAri: boolean?,
	engunHandan: { [string]: string }?,
	-- 最後に受けた当たり（os.clock の時刻・反応・吹き飛ばす強さ・当たりの種類）。持ち場に留めている将が持ち場の外へ出た時の
	-- 記録に書く（#447。onDamaged が書く）
	saigoUke: { at: number, reaction: string, force: number, kogeki: string? }?,
	-- 持ち場に留めている将（#447）の、前の判断で持ち場から留める半径の外にいたか soto・持ち場へ歩いて戻っているか modoru・
	-- 外へ出た時の記録 deta とその時刻 detaAt（JoninKotaiService.tomeruKoeWoKaku・tomeruDeUgoku。留めていなければ nil）
	tomeruYosu: { soto: boolean, modoru: boolean, deta: { [string]: any }?, detaAt: number? }?,
}

local JoninKotaiService = {}

-- 個体を置く workspace のフォルダの名前
JoninKotaiService.FOLDER = "JoninKotai"

local targetChangedEvent = Instance.new("BindableEvent")
-- 個体の狙う相手が変わったときに、キャラクター ID・新しい相手（いなくなったら nil）・前の相手・迎え撃ちの間だったかで発火する
JoninKotaiService.targetChanged = targetChangedEvent.Event
local kataStartedEvent = Instance.new("BindableEvent")
-- 個体が型を出し始めたときに、キャラクター ID・型 ID で発火する
JoninKotaiService.kataStarted = kataStartedEvent.Event

-- 毒の間に出す緑の煙の名前と色（下忍の個体と同じ見た目）
local POISON_NAME = "Doku"
local POISON_COLOR = Color3.fromRGB(110, 210, 70)
local POISON_SECONDARY_COLOR = Color3.fromRGB(40, 110, 30)

-- 地面が見つからず出せなかった個体を、出し直すまで待つ秒数（警告を出し続けないため）
local SPAWN_RETRY_TIME = 5

-- 予備動作で地面に描く範囲の色と体の光の色、判定を出したときの仮エフェクトの色。
-- どれも軍で色を分ける（味方軍の型はプレイヤーに当たらないので、避ける合図の赤・橙にしない）
local YOBIDOSA_COLORS: { [Gun.Gun]: Color3 } = {
	Tekigun = Color3.fromRGB(255, 60, 40),
	Mikatagun = Color3.fromRGB(60, 150, 255),
}
-- 予備動作の体の光の色。敵軍の上忍・首領の体は軍の赤（Colors.Body。220, 60, 50）なので、範囲と同じ赤で光らせると
-- 塗りを重ねても (239, 60, 45) ほどにしか変わらず光が体に埋もれる。敵軍は明るい黄白で光らせ、避ける合図の赤は足元の
-- 範囲に残す（#142 の PM判断 2026-10-24 朝「首領・既定キャラの赤系色と予備動作の見分けやすさ」。仮の色）。味方軍は範囲と同じ青
local GLOW_COLORS: { [Gun.Gun]: Color3 } = {
	Tekigun = Color3.fromRGB(255, 235, 150),
	Mikatagun = YOBIDOSA_COLORS.Mikatagun,
}
-- 判定を出したときの仮エフェクトの色（軍ごと。Kata.hanteiIroOf。値は Config.luau の Kata 節の HanteiIro。#332 の PM判断
-- 2026-12-05 13:20）。味方軍は軍の色（付いてくる人物の仮エフェクトと同じ）、敵軍は橙。人物・ステージでは分けない
local KATA_COLORS: { [Gun.Gun]: Color3 } = {
	Tekigun = Color3.fromRGB(table.unpack(Kata.hanteiIroOf("Tekigun"))),
	Mikatagun = Color3.fromRGB(table.unpack(Kata.hanteiIroOf("Mikatagun"))),
}
-- 判定を出したときの仮エフェクトの透明度（#108 の PM判断 2026-11-04 07:34「赤黄予兆は薄く控えめに」。前は光る板が体を覆って見えなかった）
local KATA_TOUMEI = 0.82
-- プレイヤーの体の水平の半径（型の判定に使う。胴の幅の半分に少し足す）
local PLAYER_RADIUS = 1.5
-- 近づく位置からこの距離（スタッド）より離れていなければ、歩かずにその場で止まる
local STOP_TOLERANCE = 0.75
-- 止まっている間に狙う相手の方へ向き直る、向きのずれの下限（度）
local TURN_THRESHOLD = 20
-- 型のモーションを始めるときと止めるときに、重ねて移る秒数
local MOTION_FADE_TIME = 0.1

-- 敵のガードの構えのモーションが無い体（ID が 0 の R15 の体）の光の色（#108。予備動作の黄白と見分ける青白）

-- はめの用意に入った瞬間の体の光の秒数（#108。無双の予兆は普段の型と同じ足元の範囲と光）
local HAMARI_HIKARI_BYO = 0.5
-- 窓口 DumpHamari に残す、はめの見張りの出来事の数
local HAMARI_KIROKU_KAZU = 40
-- 解放された連なりを記録に残す、動けなかった秒の合計の下限
local HAMARI_KIROKU_TSUMI = 1

-- 骨の体の雛形に付ける、組んだ体の型紙の ID の Attribute の名前（#143）
local KARADA_ATTRIBUTE = "Karada"
-- 個体が今の型の最初の判定を出す時刻（サーバーの時刻。workspace:GetServerTimeNow）の Attribute の名前。クライアントの見た目
-- （鷹ナルカミ。NarukamiController）だけが読む（#143）
local KATA_HANTEI_ATTRIBUTE = "KataHanteiAt"
-- 型の終わりの時刻（サーバーの時刻）を書く個体の Attribute。やめた型は消す。アウンとアトザが打ってから型の終わりまで前を向くのに使う（KaradaKaoController）
local KATA_OWARI_ATTRIBUTE = "KataOwariAt"

local folder: Folder
-- 軍とキャラクター ID（「Tekigun/ShikenJonin1」。骨の体は組んだ体の型紙の ID を足した「Tekigun/ShikenJonin1:Jin」。
-- JoninKarada.templateKeyOf）から引く、個体の雛形（名札と武器まで付けたもの）
local templates: { [string]: Model } = {}
-- 個体の当たりの半径（型の判定の相手の半径と Hanno の押し戻し。measureR15Hankei が測る）
local r15Hankei: number? = nil
-- キャラクター ID から引く、地面が見つからず出せなかった時刻（os.clock）
local spawnFailedAt: { [string]: number } = {}
-- キャラクター ID から引く、出ている個体（倒れて消えるのを待つ個体を含む）
local kotaiOf: { [string]: Kotai } = {}
-- 今の決着の演出の計画（StageService.ketchaku。勝敗の理由で倒れた首領の体を残すかを決める。#126）
local ketchakuPlan: Ketchaku.Plan? = nil

-- 倒れた首領の体を残すかを決める、今の決着の演出の勝敗の理由。決着の演出の間でなければ nil
local function nokoshiRiyu()
	local plan = ketchakuPlan
	return if plan and StageService.getPhase() == "Ketchaku" then plan.reason else nil
end
-- サーバーで読み込みを始めた型のモーション（content。preloadKata。#108）
local kataYomikomi: { [string]: boolean } = {}
-- 先に読み込む骨の体の被弾の反応のモーションの項目（Motions.geninReactionOf の返す項目。#143）
local HANNO_ITEMS = { "Flinch", "Knockback", "Launch", "Down", "GetUp", "Taore", "TaoreChakuchi" }
-- 個体のモデルから引くキャラクター ID
local idOfModel: { [Model]: string } = {}
-- 上忍か首領がのけぞらない状態かを返す関数（秘計の鬼神化が登録する）
local noFlinchProviders: { (id: string) -> boolean } = {}
-- 個体が相手と戦い、敵軍の上忍と首領が秘計を判断するか（窓口の SetJoninAI で切り替える。止めても攻撃の反応と毒は進む）
local aiEnabled = true
-- 部隊の交戦で上忍どうしが戦う間の見た目だけの型を出すか（窓口の SetKosenFuri で切り替える。#102）
local kosenFuriEnabled = Config.KosenFuri.Enabled
-- 部隊を率いる敵軍の上忍と首領が、味方軍の下忍の体を狙うか（#102 の PM判断 2026-11-15。窓口の SetTekiHeiNerai で前の動きと比べる。
-- 確認用で、サーバーを立て直すと true に戻る）
local tekiHeiNerai = true
-- 仮の役が試験用の型（Config.luau の Kata 節の Kari。#194 の PM判断 2026-11-20 11:45）を今の型に加えて抽選で出すか（窓口の
-- SetKariKata で切り替える。切の間は型の選び方が今までと同じ。出撃ごとにステージの既定（Kari の Stage。#194 の PM追記
-- 2026-11-23 で伊賀2 の新しい配置は入）へ決め直す）
local kariKata = false
-- 追う境界（Config.luau の Kata 節の OiKyokai。#159 の PM判断 2026-11-20 15:45）を効かせるか（窓口の SetOiKyokai で切り替える。
-- 切の間は、境界のある個体も今までと同じにプレイヤーを狙う。確認用で、サーバーを立て直すと既定へ戻る）
local OI_KYOKAI_KITEI = Config.Kata.OiKyokai ~= nil and Config.Kata.OiKyokai.Yuko
local oiKyokaiYuko = OI_KYOKAI_KITEI
-- 個体の右手の武器のモデルの名前（Appearance.attachBuki が付ける名前。クライアントの KusariController も同じ名前で引く）
local BUKI_NAME = "Buki"
-- 敵軍の上忍と首領が考えるたびに呼ぶ、秘計を使う判断（#128 が登録する）
local hikeiDecider: ((situation: Situation) -> ())? = nil
-- 上忍か首領が迎え撃ちの間かを返す関数（#134 の比べる設定。HonjinBunriService が登録する）
local geigekiProvider: ((id: string) -> boolean)? = nil
-- 上忍の率いる部隊が撤退か突破で行き先へ動いているか（相手を狙わずに部隊へ戻る）を返す関数（HoshinService が登録する。#102）
local tettaiProvider: ((id: string) -> (boolean, boolean?))? = nil
-- 持ち場で待つ間に拠点の範囲の相手も迎え撃つ上忍の、その拠点 ID を返す関数（HoshinService が登録する。配置の mochibaKyoten）
local mochibaKyotenProvider: ((id: string) -> string?)? = nil
-- はめの見張りの出来事（窓口 DumpHamari。調整の前に、発動の理由・動けなかった秒・動けた秒・待ちの残りを読む。#108）
local hamariKiroku: { { [string]: any } } = {}
-- 敵のガードの数（窓口 DumpTekiGuard）と、窓口 SetTekiGuard で上書きした開始率・SetTekiGuardByo で上書きした構えの秒と間隔。
-- 構えの動きと一緒に、将の体の共通の部品（Combat/Kamae）が持つ
local tekiGuardKazu = Kamae.kazu
local tekiGuardRitsu = Kamae.ritsu
local tekiGuardByo = Kamae.byo
-- 型の選択と、次の型を選べる時刻に使う乱数
local random = Random.new()
-- 上忍どうしの見た目だけの型の、型の選択と間に使う乱数。実戦の乱数（random）の列を、出すか出さないかで変えない（#102）
local kosenRandom = Random.new()
-- 骨の体の個体の反応の状態が変わったときに、被弾の反応のモーションを流す関数（下で決める。#143）
local onHoneHanno: (kotai: Kotai, state: Hanno.State?, previous: Hanno.State?) -> ()

-- キャラクター id のはめの見張りの値（Kata 節の Hamari）。持たなければ nil
local function hamariOf(id: string): Hamari.Params?
	local table_ = Config.Kata.Hamari
	return if table_ then table_[id] else nil
end

-- 上忍か首領がのけぞらない状態かを返す関数を登録する。どれかが true を返せば、のけぞりを起こさない
function JoninKotaiService.addNoFlinchProvider(provider: (id: string) -> boolean)
	table.insert(noFlinchProviders, provider)
end

local function isNoFlinch(id: string): boolean
	for _, provider in noFlinchProviders do
		if provider(id) then
			return true
		end
	end
	return false
end

-- 個体のモデルのキャラクター ID。個体でなければ nil
function JoninKotaiService.idOf(model: Model): string?
	return idOfModel[model]
end

-- 出ている個体のモデル（倒れて消えるのを待つ個体を含む）。出ていなければ nil
function JoninKotaiService.modelOf(id: string): Model?
	local kotai = kotaiOf[id]
	return if kotai then kotai.model else nil
end

-- 出ている個体が今狙っている相手の名前（プレイヤーか体のモデル。窓口用。#673）。狙っていないか、出ていなければ nil
function JoninKotaiService.neraiNamaeOf(id: string): string?
	local kotai = kotaiOf[id]
	local target = if kotai then kotai.target else nil
	return if target then target.Name else nil
end

-- 出ている個体の、攻撃を受けた反応の種類（Combat/Hanno の Kind）。反応の外か、出ていなければ nil
-- （ガードカウンターで反応を延ばさないため。#56）
function JoninKotaiService.hannoOf(id: string): Hanno.Kind?
	local kotai = kotaiOf[id]
	return if kotai then Hanno.kindOf(kotai.body) else nil
end

-- 攻撃判定の対象にする、軍 gun の倒れていない個体の位置と半径。ref は個体のモデル
function JoninKotaiService.getTargets(gun: Gun.Gun): { HitShape.Target<Model> }
	local targets = {}
	for _, kotai in kotaiOf do
		if kotai.gun == gun and not kotai.dying and kotai.humanoid.Health > 0 then
			table.insert(targets, { ref = kotai.model, position = kotai.root.Position, radius = kotai.radius })
		end
	end
	return targets
end

-- 倒れていない人のキャラクターの HumanoidRootPart。倒れているかキャラクターが無ければ nil
local function rootOf(player: Player): BasePart?
	local character = player.Character
	if not character then
		return nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return nil
	end
	return character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- 狙う相手（Aite の候補の ref。プレイヤーか、体のモデル）の HumanoidRootPart。踏み込みで向き直る先と、食い込む手前で止める相手
local function aiteRootOf(ref: Instance): BasePart?
	if ref:IsA("Player") then
		return rootOf(ref)
	end
	if ref:IsA("Model") then
		local root = ref:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			return root
		end
		return ref.PrimaryPart
	end
	return nil
end

-- 敵軍の個体の相手。出撃して残っているメンバーのうち倒れていない人に、被ダメージの窓口で攻撃を当てる
local MEMBER_AITE: Aite = {
	list = function(): { HitShape.Target<Instance> }
		local targets: { HitShape.Target<Instance> } = {}
		for _, member in StageService.getMembers() do
			local root = rootOf(member)
			if root then
				table.insert(targets, { ref = member, position = root.Position, radius = PLAYER_RADIUS })
			end
		end
		return targets
	end,
	hit = function(ref: Instance, origin: Vector3, power: number, hit: Config.HitDef, sho: string?): HitResult?
		if not ref:IsA("Player") then
			return nil
		end
		local player = ref :: Player
		local outcome = DamageService.damage(player, {
			origin = origin,
			power = power,
			reaction = hit.Reaction,
			tsuranuku = hit.Tsuranuku,
			-- 技ごとの押し戻しの倍率（負なら引き寄せ。#251）
			oshi = hit.Oshi,
			-- 受けた当たりの出どころの名札（確認用の集計 DumpHidame だけが読む。受け方は変えない。#159）
			moto = if sho then `Jonin:{sho}` else nil,
			-- 吹き飛ばす当たりは体ごと飛ばす（#108 の PM判断 2026-11-04 21:04）
			futtobi = if hit.Futtobi then hit.Knockback else nil,
		})
		if not outcome then
			return nil
		end
		-- 呪いの判定（#414。瀬織の呪いの釘）は、まともに当たった時だけ罠と同じ呪いを掛ける。このファイルはローカル変数の数が
		-- 上限に近いので、require をその場に書く
		if hit.Noroi and outcome.result == "Hit" then
			require(script.Parent.WanaService).kataNoroi(hit.Noroi, player, sho)
		end
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		return {
			result = outcome.result,
			amount = outcome.amount,
			health = if humanoid then humanoid.Health else nil,
		}
	end,
	kizetsu = function(ref: Instance): boolean
		return ref:IsA("Player") and ActionService.current(ref :: Player) == "Kizetsu"
	end,
}

-- 下忍の体と単騎の上忍の個体への命中の音を最後に鳴らした時刻（os.clock）。下忍と将で 1 つの間隔を共有する。
-- 共有は残す（PM の仮の判断 2026-12-01 #226。理由は未記録）
local lastEnemyHitSoundAt = -math.huge

-- 命中の音を、まとめて当てたときに重ならないよう間隔を空けて position で鳴らす
local function playHitSound(position: Vector3)
	local now = os.clock()
	if now - lastEnemyHitSoundAt >= Config.Sound.HitInterval then
		lastEnemyHitSoundAt = now
		SoundPlayer.playAt("Hit", position)
	end
end

-- 下忍の個体（EnemyService の体）に型の判定を当てる。下忍の個体は防御を持たないので、与ダメージは威力のまま（Stats.damage の
-- 防御 0）。攻撃したプレイヤーを渡さないので、倒しても誰の撃破数にも数えない（倒れた個体は部隊の兵数を1減らす）。
-- sho は攻撃した将のキャラクター ID（倒れた個体の兵数の減少の出どころに添える。#102）
-- hit は判定のうち反応に要る欄だけを読む（KaradaAtari。型の判定 Config.HitDef はそのまま渡せる）
local function hitKarada(ref: Instance, origin: Vector3, power: number, hit: KaradaAtari, sho: string?): HitResult?
	if not ref:IsA("Model") then
		return nil
	end
	local model = ref :: Model
	local amount = Stats.damage(1, power, 0)
	local reaction =
		{ reaction = hit.Reaction, origin = origin, force = hit.Knockback, futtobi = hit.Futtobi, oshi = hit.Oshi }
	if not EnemyService.damage(model, amount, nil, reaction, nil, sho) then
		return nil
	end
	Vfx.hit(model)
	playHitSound(model:GetPivot().Position)
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	return {
		result = "Hit",
		amount = amount,
		health = if humanoid then humanoid.Health else nil,
	}
end

-- 付いてくる人物の攻撃（TsuijuService の型と単発の攻撃）も、同じ当て方で下忍の体に当てる（#215。前は人物の側に同じ式の写しが
-- あり、単発の攻撃は反応も光も渡していなかった）。ローカルを増やさないよう、モジュールの表に持つ
JoninKotaiService.hitKarada = hitKarada

-- 敵軍の将 id が、味方軍の将の当たりで止まらない（のけぞりも吹き飛びもしない）か。首領の格か強敵（Engun 節の Tomaranai。#685）
function JoninKotaiService.mikataDeTomaranai(id: string): boolean
	local jonin = JoninService.get(id)
	return jonin ~= nil
		and require(ReplicatedStorage.Shared.Engun).tomaranaiKa(
			Jonin.shuryoKakuKa(jonin),
			JoninService.kyoteki[id] == true
		)
end

-- 敵軍の将の個体 id に、味方軍の将の当たりを当てる（加勢の型 engunAiteOf と、付いてくる人物の攻撃。#215）。
-- 将への正規の被ダメージの受け口（JoninService.damage）へ防御で軽減する前の威力 power を渡し、体力が減ったら白く光らせて命中の音を
-- 鳴らす（倒せない強敵は、減らなくても当たったと返せば同じに出す。表の欄 tegotae。#681）。反応（のけぞり・吹き飛ばし・打ち上げ）は判定 hit の
-- まま渡し、受け方は将の共通の受け（ShoUke）が決める（#685 の本人の選択 2026-12-28。敵軍の将が味方軍の将へ当てる shoAite と同じ形）。
-- 当たりの種類 kogeki（Kata.kogekiOf）で、将の構えが防げるかが決まる。首領と強敵（mikataDeTomaranai）だけは、下忍の斬り（semeAtaru）と
-- 同じ当たり（のけぞらせず押し戻すだけ。飛んでいる・倒れている・起き上がる間はダメージだけ。型は止めず、構えでは防がれない）にする
-- （#685 の本人の指示 2026-12-28。#102 の PM判断 2026-11-27 からそれまでは、どの将もこの当たりだった）。攻撃したプレイヤーは渡さない（撃破数に数えず、将の狙う相手も変えない）。威力と当てる回数は呼ぶ側が決める（ここでは変えない）。
-- moto は当てた側の名札。与えたダメージ（減らなければ 0）と、当たったか（減らなくても、倒せない強敵が当たったと返せば true）を返す
function JoninKotaiService.shoWoUtsu(
	id: string,
	power: number,
	origin: Vector3,
	moto: string,
	hit: KaradaAtari,
	kogeki: string
): (number, boolean)
	local uke: JoninService.Hit = if JoninKotaiService.mikataDeTomaranai(id)
		then { reaction = "Flinch", origin = origin, force = 0, dakeIfBusy = true }
		else {
			reaction = hit.Reaction,
			origin = origin,
			force = hit.Knockback,
			oshi = hit.Oshi,
			tsuranuku = hit.Tsuranuku,
			futtobi = hit.Futtobi,
			kogeki = kogeki,
		}
	local amount, _, _, atatta = JoninService.damage(id, power, nil, uke, moto)
	local teki = kotaiOf[id]
	local ateta = amount > 0 or atatta == true
	if ateta and teki then
		Vfx.hit(teki.model)
		playHitSound(teki.root.Position)
	end
	return amount, ateta
end

-- 軍 gun の相手の軍の下忍の体（と、敵軍なら窓口で出した敵）。ref は体のモデル
local function karadaOf(gun: Gun.Gun): { HitShape.Target<Instance> }
	local targets: { HitShape.Target<Instance> } = {}
	for _, target in EnemyService.getTargets(Gun.opponentOf(gun)) do
		table.insert(targets, { ref = target.ref, position = target.position, radius = target.radius })
	end
	return targets
end

-- 味方軍の個体の相手。敵軍の下忍の個体と、窓口で出した敵（下忍と上忍）に攻撃を当てる（hitKarada）。
-- プレイヤーと味方軍の下忍の個体と上忍・首領の個体は候補に入れない
local ENEMY_AITE: Aite = {
	list = function(): { HitShape.Target<Instance> }
		return karadaOf("Mikatagun")
	end,
	hit = hitKarada,
}

-- 軍から引く、個体が戦う相手
local aiteByGun: { [Gun.Gun]: Aite } = { Tekigun = MEMBER_AITE, Mikatagun = ENEMY_AITE }

-- 守る人物の体の相手（setGoeiAite で登録する。無ければ nil）。このファイルはトップレベルのローカルが Luau の上限（200）に
-- 近いので、ローカルを増やさずモジュールの表に持つ（下の shoAite・tasuAiteList・ateruListOf も同じ理由で表に持つ）
JoninKotaiService.goeiAite = nil :: GoeiAite?

-- 歩く個体の知らせ先（#467。IkikiService が登録する。行き来する将の、閉じた自軍の門の跳び越え）。aruku は戻る位置か、狙う相手へ
-- 寄る位置 saki へ歩こうとするたびに呼ぶ。tobu が true の間（跳んでいる間）は、updateKotai は型も歩きも出さない
JoninKotaiService.aruki = nil :: {
	aruku: (id: string, model: Model, humanoid: Humanoid, root: BasePart, saki: Kata.Point, now: number) -> (),
	tobu: (id: string) -> boolean,
}?

-- 味方軍の上忍と首領の個体の相手（#228 の本人の依頼 2026-12-01「ハヤテが敵の無双乱舞の中にいてもダメージを食らってないようだった。
-- 食らってほしい。他のキャラクターは大丈夫だった。特別なことやってたりする場合共通化してね」）。前は、敵軍の将の型の判定は
-- プレイヤー・味方軍の下忍の体・守る人物の体にだけ当たり、味方軍の将の個体は、どのステージでも範囲の中にいても当たらなかった
-- （ハヤテだけの分岐ではなく、将どうしの損害をデータの計算 Kosen.joninSenjoStep だけが数える作り）。守る人物の体と同じ形
-- （GoeiAite）で、狙う相手には入れず、型の範囲に入ったときだけ当てる。人物・首領・ステージでは分けない。
-- - 威力は、味方軍の将の型が敵軍の将へ当たるとき（engunAiteOf）と同じ倍率（Engun 節の ShoBairitsu。Engun.iryokuOf）を掛けて、
--   将への正規の被ダメージの受け口（JoninService.damage。防御で軽減・無敵の間は減らない）へ渡す。新しい値は足していない
-- - 窮地の伏兵の頭だけは、囲んだ将を狙う相手にも入れる（#651 の本人の選択 2026-12-26。fight の neraiRef）。当て方はここのまま
-- - 反応は判定のまま渡す（のけぞり・吹き飛ばし・打ち上げ。守る人物の体と同じ。受け方は将の共通の受け ShoUke が決める）
-- - 体の出ている将は、部隊の交戦の上忍同士の戦いではデータの上で減らない（#650。Kosen.joninDataNerai）。部隊を率いる味方軍の将の
--   体力が、見えている間に敵軍の将の攻撃で減るのは、ここで当たった分だけ
JoninKotaiService.shoAite = {
	list = function(): { HitShape.Target<Instance> }
		local targets: { HitShape.Target<Instance> } = {}
		for id, mikata in kotaiOf do
			if
				mikata.gun == "Mikatagun"
				and not mikata.dying
				and mikata.humanoid.Health > 0
				-- 船に乗る・戦場を離れる将（#668）には当てない
				and not JoninService.isRidatsu(id)
			then
				table.insert(
					targets,
					{ ref = mikata.model :: Instance, position = mikata.root.Position, radius = mikata.radius }
				)
			end
		end
		return targets
	end,
	hit = function(
		ref: Instance,
		origin: Vector3,
		power: number,
		hit: Config.HitDef,
		sho: string?,
		kataId: string?
	): HitResult?
		local id = if ref:IsA("Model") then idOfModel[ref] else nil
		local mikata = if id then kotaiOf[id] else nil
		if not id or not mikata or mikata.gun ~= "Mikatagun" or mikata.dying then
			return nil
		end
		local Engun = require(ReplicatedStorage.Shared.Engun)
		-- 当たりの種類（通常とチャージの型は Kata、無双は Musou）を付けて、名前のある味方の将の構えで防げるようにする
		local entry = if kataId then Kata.get(kataId) else nil
		local amount, taoreta, fuseida = JoninService.damage(id, Engun.iryokuOf(power), nil, {
			reaction = hit.Reaction,
			origin = origin,
			force = hit.Knockback,
			oshi = hit.Oshi,
			tsuranuku = hit.Tsuranuku,
			futtobi = hit.Futtobi,
			kogeki = Kata.kogekiOf(if entry then entry.def else nil),
		}, "Jonin:" .. (sho or "?"))
		if fuseida then
			return { result = "Guard", amount = 0, health = mikata.humanoid.Health }
		end
		if amount <= 0 then
			return nil
		end
		-- 呪いの判定（#414。瀬織の呪いの釘）は、まともに当たった味方の将にも、プレイヤーと同じ呪いを掛ける（#511）
		if hit.Noroi and not taoreta then
			require(script.Parent.WanaService).kataNoroiSho(hit.Noroi, id, sho)
		end
		return { result = "Hit", amount = amount, health = mikata.humanoid.Health }
	end,
} :: GoeiAite

-- 敵軍の将の型の判定を、範囲に入ったときだけ当てる相手（狙う相手には入れない）の並び。守る人物の体（登録されていれば）と
-- 味方軍の将の個体。どれも同じ形（GoeiAite）で、当て方は持ち主が決める
function JoninKotaiService.tasuAiteList(): { GoeiAite }
	local list: { GoeiAite } = {}
	local goei = JoninKotaiService.goeiAite
	if goei then
		table.insert(list, goei)
	end
	table.insert(list, JoninKotaiService.shoAite)
	return list
end

-- 個体 kotai の型の判定を当てる相手の候補。相手 aite の一覧に、敵軍の個体なら範囲に入ったときだけ当てる相手（tasuAiteList）を足す
-- （狙う相手は aite.list のまま）
function JoninKotaiService.ateruListOf(kotai: Kotai, aite: Aite): { HitShape.Target<Instance> }
	local targets = aite.list()
	if kotai.gun ~= "Tekigun" then
		return targets
	end
	local result: { HitShape.Target<Instance> }? = nil
	for _, tasuAite in JoninKotaiService.tasuAiteList() do
		local ok, tasu = pcall(tasuAite.list)
		if ok and #tasu > 0 then
			local ireru = result or table.clone(targets)
			result = ireru
			for _, target in tasu do
				table.insert(ireru, target)
			end
		end
	end
	return result or targets
end

-- 軍 gun の個体が戦う相手を決める（nil で戦わせない）。相手の一覧と攻撃の当て方を渡せば、同じ戦い方を使える
function JoninKotaiService.setAite(gun: Gun.Gun, aite: Aite?)
	aiteByGun[gun] = aite
end

-- 敵軍の上忍と首領が考えるたびに呼ぶ、秘計を使う判断を登録する（nil で外す）。個体として出ていない上忍と首領にも呼ぶ。
-- 判断の中で HikeiService.useByJonin を呼んで秘計を使う（#128）
function JoninKotaiService.setHikeiDecider(decider: ((situation: Situation) -> ())?)
	hikeiDecider = decider
end

-- 上忍か首領が迎え撃ちの間かを返す関数を登録する（nil で外す）。迎え撃ちの間は、追いかける範囲の中の相手を
-- Kata 節の AggroRange より遠くても狙う（#134 の比べる設定の首領の迎え撃ち）
function JoninKotaiService.setGeigekiProvider(provider: ((id: string) -> boolean)?)
	geigekiProvider = provider
end

-- 上忍か首領 id が迎え撃ちの間か
local function isGeigeki(id: string): boolean
	local provider = geigekiProvider
	if not provider then
		return false
	end
	local ok, result = pcall(provider, id)
	return ok and result == true
end

-- 持ち場で待つ間に拠点の範囲の相手も迎え撃つ上忍（配置の mochibaKyoten。本人 2026-12-16）の、その拠点 ID を返す関数を
-- 登録する（nil で外す）。拠点 ID が返る上忍の個体は、その拠点の範囲と戻る位置の円を合わせた広さを追いかける範囲にして、
-- その中の相手を AggroRange より遠くても狙う（首領の迎え撃ちと同じ uchi）
function JoninKotaiService.setMochibaKyotenProvider(provider: ((id: string) -> string?)?)
	mochibaKyotenProvider = provider
end

-- 上忍 id の、持ち場で待つ間に範囲の相手も迎え撃つ拠点 ID（無ければ nil）
local function mochibaKyotenOf(id: string): string?
	local provider = mochibaKyotenProvider
	if not provider then
		return nil
	end
	local ok, result = pcall(provider, id)
	return if ok and type(result) == "string" then result else nil
end

-- 上忍の率いる部隊が撤退か突破で行き先へ動いているかを返す関数を登録する（nil で外す）。true の上忍の個体は相手を狙わず、
-- 戻る位置（率いる部隊の位置）へ歩いて部隊と一緒に下がる（#102）。2 つ目の返り値は、着くまで途中で戦わない将（HoshinService の
-- chokkoSaseru。#673）か
function JoninKotaiService.setTettaiProvider(provider: ((id: string) -> (boolean, boolean?))?)
	tettaiProvider = provider
end

-- 上忍 id の率いる部隊が撤退か突破で行き先へ動いているか。船に乗る・戦場を離れる将（#668）も、相手を狙わずに歩く。着くまで
-- 途中で戦わない将（#673）は、プレイヤーに斬られたら、Kata 節の AttackerMemory 秒だけ向き直って戦う（隊は進み続ける）
local function isTettai(id: string): boolean
	if JoninService.isRidatsu(id) then
		return true
	end
	local provider = tettaiProvider
	if not provider then
		return false
	end
	local ok, result, chokko = pcall(provider, id)
	if not ok or result ~= true then
		return false
	end
	local kotai = if chokko then kotaiOf[id] else nil
	local last = if kotai then kotai.lastAttacker else nil
	if kotai and last and last:IsA("Player") then
		return os.clock() - kotai.lastAttackedAt > Config.Kata.AttackerMemory
	end
	return true
end

-- 個体の戦う相手。敵軍の上忍と首領は、軍の相手（aiteByGun。出撃メンバー）に味方軍の下忍の体を足す（味方軍の相手はもともと
-- 敵軍の下忍の体）。単騎で戦う上忍（#102 の PM判断 2026-10-23 13:45）だけだったのを、部隊を率いる上忍と首領にも広げた
-- （#102 の PM判断 2026-11-15。本人「ちゃんと敵兵と戦うようにしてほしい。ちょうど、味方上忍のように」）。当て方は、プレイヤーには
-- 軍の相手の当て方、体には hitKarada（味方軍の上忍と同じ。倒れた体は部隊の兵数を 1 減らし、誰の撃破数にも数えない）
-- 近くの味方への短い加勢（#102 の PM判断 2026-11-21・2026-11-27。判断は ReplicatedStorage.Shared.Engun、数値は Config.luau の
-- Engun 節）。味方軍の上忍と首領の個体は、相手（敵軍の下忍の体）に、近くで実戦の最中の敵軍の将の個体を足す。
-- - 実戦の最中 = 敵軍の将が狙う相手を持つ（プレイヤーか味方軍の下忍の体）か、Kioku 秒以内に攻撃を受けた
-- - 候補の距離 KohoHani、いったん入ったら RidatsuHani まで。持ち場からの上限は、今までの追いかける範囲（zoneOf）がそのまま効く
-- - 敵軍の将 1 人に入れる味方軍の将は ShoWaku 人まで（engunWaku。判断のたびに setTarget が持ち直す。engunKimeru）
-- - 上の候補と枠は、ほかに戦う相手（狙える敵軍の下忍の体）のいる将にだけ効く（道中）。ほかに戦う相手のいない将は、枠を
--   数えず、実戦の最中と KohoHani も見ずに、AiteNashiHani 以内の敵軍の将を狙う（#361 の PM判断 2026-12-05 20:21。決まりは
--   付いてくる人物と同じ Engun.neraiOf。fight が engunKohoWo で決める。持ち場からの上限は今までどおり追いかける範囲）
-- - 道中を変えないための足し（#361 の PM判断 2026-12-06 03:20。Engun.handanOf）: 敵軍の将へ向かっている将は、その将より
--   近い下忍の体が出た時だけ下忍へ替える。枠を持っている将は、下忍が一時いなくなっても枠を持ったまま。守備のいない
--   敵軍の拠点を攻撃できる将（kyotenSen）は敵軍の将へ替えず、その拠点の中にいる将だけを拠点より先に狙う
-- - 当てるのは狙っている敵軍の将だけ（型の範囲に入ったほかの敵軍の将には当てない）
-- - 当てた型は、威力に ShoBairitsu を掛け、同じ将へ向かっている味方軍の将の人数（engunMukauOf）で割って、将への正規の
--   被ダメージの受け口（JoninService.damage）へ渡す。攻撃したプレイヤーを渡さないので、倒しても誰の撃破数にも数えない。
--   反応は判定のまま（のけぞり・吹き飛ばし・打ち上げ。首領と強敵は押し戻すだけ。#685）で、敵軍の将の狙う相手（プレイヤー優先）は
--   変えない。ほかに戦う相手がいなくて向かった将は、とどめを刺さない（Tsuiju.shoHeDamageOf。#214）
-- このファイルはトップレベルのローカルが Luau の上限に近いので、状態と関数はモジュールの表に持つ
JoninKotaiService.engunYuko = true
JoninKotaiService.engunWaku = {} :: { [string]: { string } }
-- 加勢で当てた回数と与えたダメージ（味方軍の将の ID ごと。DumpJoninKotai の engun）
JoninKotaiService.engunAtari = {} :: { [string]: { kaisu: number, damage: number } }
-- 大技（MusouHatsudo の型）の予兆の記録（#202 の計測用。YochoRireki.luau。startRun が書き、窓口の DumpYochoRireki で読む）
JoninKotaiService.yochoRireki = require(ReplicatedStorage.Shared.YochoRireki).new()
-- 出し始めた型の数（#332 の確認用。KataKazoe.luau。型を出し始めた時に ugokiWo が数え、窓口の DumpKataKazu で読む）
JoninKotaiService.kataKazoe = require(ReplicatedStorage.Shared.KataKazoe).new(os.clock())

-- 個体 kotai（将 jonin）が型 entry を今から出すときのタイムラインと、型の速さの写し（#426。KataHayasa.luau）。型の速さは将の
-- 人物の標準の速さ（Kata.hitoHayasaOf。Stats 節の HitoHayasa）か、今の強さの組の欄（TsuyosaKumi の KataHayasa。組の無い将は 1）。
-- 写しを個体の Attribute に書く（等倍なら消す。前の型の写しを残さない）。骨の動きと型の見た目を描く側（UgokiController・
-- KataEnshutsuController ほか）がこれを読んで、サーバーの判定と同じ写しで秒を引くので、型の見た目と骨の動きの始めの
-- Attribute（kusariWo・ugokiWo）より先に呼ぶ。確認用に、出し始めた型の秒を kotai.kataByo に残す（DumpJoninKotai）
function JoninKotaiService.kataTimelineOf(
	kotai: Kotai,
	jonin: Jonin.Jonin,
	entry: Kata.Entry
): (ActionState.Timeline, Kata.Utsushi?)
	local hayasa = Kata.hitoHayasaOf(jonin.id, jonin.tsuyosa)
	local utsushi = Kata.utsushiOf(entry.def, jonin.stats.AttackSpeed, hayasa)
	local timeline = Kata.timelineOf(entry.def, jonin.stats.AttackSpeed, hayasa)
	require(ReplicatedStorage.Shared.KataHayasa).kaku(kotai.model, utsushi)
	local function marume(value: number): number
		return math.floor(value * 1000 + 0.5) / 1000
	end
	kotai.kataByo = {
		kata = entry.id,
		hayasa = hayasa,
		tobai = if utsushi then marume(utsushi.tobai) else nil,
		yobi = marume(timeline.Startup),
		hantei = marume(timeline.Active),
		ato = marume(timeline.Recovery),
	}
	return timeline, utsushi
end

-- 型 kataId を出し始めた個体 model に、人物ごとの動き（#194。Ugoki.luau）があれば動きの名前と始めた時刻を書き（全員の画面の
-- UgokiController が骨に書く）、出し始めた型として数える。判定のある型（startRun）も見た目だけの型（startFuri）もここを通る。
-- 動きの無い型（上忍の共通の型など）は何も書かず、書かなかった型として数える（個体の UgokiMei は前の値のまま残る）。
-- 獣の体（#383 #384。狐火頭）は、型の印で選んだ噛みつき・飛びかかり・尻尾振り（Kemono.kataMeiOf）を、決めの姿が判定の時刻
-- （utsu。型を出し始めてからの秒）に来るよう体に書く（KemonoController が描く）
function JoninKotaiService.ugokiWo(model: Model, characterId: string, kataId: string, utsu: number?, bai: number?)
	local Ugoki = require(ReplicatedStorage.Shared.Ugoki)
	local Kemono = require(ReplicatedStorage.Shared.Kemono)
	if Kemono.idOf(model) then
		local entry = Kata.get(kataId)
		local def = if entry then entry.def else nil
		Kemono.kaku(
			model,
			Kemono.kataMeiOf(kataId, def ~= nil and def.Charge == true, def ~= nil and def.MusouHatsudo == true),
			workspace:GetServerTimeNow(),
			utsu
		)
	end
	local kaita = Ugoki.kataWo(model, characterId, kataId, workspace:GetServerTimeNow(), bai)
	require(ReplicatedStorage.Shared.KataKazoe).kazoeru(
		JoninKotaiService.kataKazoe,
		characterId,
		kataId,
		if kaita then Ugoki.kataMeiOf(characterId, kataId) else nil
	)
end

-- 味方軍の個体 kotai の、最後の判断で狙えた敵軍の将の個体（engunKoho）を相手の候補に足した相手（#102・#361）。
-- どの敵軍の将を狙えるかは、fight が判断のたびに engunKohoWo で決める（ほかに戦う相手がいるかは、追いかける範囲と見通しで
-- 決まるので、ここでは決めない）
function JoninKotaiService.engunAiteOf(kotai: Kotai, base: Aite): Aite
	local Engun = require(ReplicatedStorage.Shared.Engun)
	return {
		list = function(): { HitShape.Target<Instance> }
			local targets = base.list()
			local koho = kotai.engunKoho
			if not koho or next(koho) == nil then
				return targets
			end
			-- 登録された相手の一覧は書き換えない
			targets = table.clone(targets)
			for model in koho do
				local id = if model:IsA("Model") then idOfModel[model] else nil
				local teki = if id then kotaiOf[id] else nil
				if teki and teki.gun ~= kotai.gun and not teki.dying and teki.humanoid.Health > 0 then
					table.insert(targets, { ref = teki.model, position = teki.root.Position, radius = teki.radius })
				end
			end
			return targets
		end,
		hit = function(
			ref: Instance,
			origin: Vector3,
			power: number,
			hit: Config.HitDef,
			sho: string?,
			kataId: string?
		): HitResult?
			local id = if ref:IsA("Model") then idOfModel[ref] else nil
			local teki = if id then kotaiOf[id] else nil
			if not id or not teki then
				return base.hit(ref, origin, power, hit, sho)
			end
			-- 当てるのは、狙っている敵軍の将だけ（枠で入ったか、ほかに戦う相手がいなくて向かった相手）。型の範囲に入った
			-- ほかの敵軍の将には当てない（1 人の味方軍の将が、近くの敵軍の将をまとめて削らない）
			local nerai = kotai.engunNerai
			if teki.gun == kotai.gun or teki.dying or kotai.target ~= ref or nerai == nil then
				return nil
			end
			-- 威力は、この将へ向かっている味方軍の将の人数で 1 人分を割る（#361。合計を今と大きく変えない）。ほかに戦う相手が
			-- いなくて向かった将は、とどめを刺さない（付いてくる人物と同じ Tsuiju.shoHeDamageOf。#214）
			local ryo = Engun.iryokuOf(power, nil, #JoninKotaiService.engunMukauOf(ref))
			if Engun.todomeNashi(nerai) then
				local jonin = JoninService.get(id)
				ryo = if jonin then require(ReplicatedStorage.Shared.Tsuiju).shoHeDamageOf(jonin.health, ryo) else 0
			end
			if ryo <= 0 then
				return nil
			end
			local entry = if kataId then Kata.get(kataId) else nil
			local kogeki = Kata.kogekiOf(if entry then entry.def else nil)
			local amount, ateta = JoninKotaiService.shoWoUtsu(id, ryo, origin, "Jonin:" .. kotai.id, hit, kogeki)
			if not ateta then
				return nil
			end
			if amount > 0 then
				local kiroku = JoninKotaiService.engunAtari[kotai.id] or { kaisu = 0, damage = 0 }
				kiroku.kaisu += 1
				kiroku.damage += amount
				JoninKotaiService.engunAtari[kotai.id] = kiroku
			end
			return { result = "Hit", amount = amount, health = teki.humanoid.Health }
		end,
		kizetsu = base.kizetsu,
	}
end

-- 敵軍の将の個体 model へ向かっている味方軍の将の個体の ID の一覧（#361。枠で入った将も、ほかに戦う相手がいなくて向かった
-- 将も。ID の順）。威力を割る人数と、DumpJoninKotai の engun の mukau に使う
function JoninKotaiService.engunMukauOf(model: Instance): { string }
	local list: { string } = {}
	for id, mikata in kotaiOf do
		if mikata.gun == "Mikatagun" and not mikata.dying and mikata.target == model and mikata.engunNerai ~= nil then
			table.insert(list, id)
		end
	end
	table.sort(list)
	return list
end

-- 味方軍の個体 kotai が、この判断で狙える敵軍の将の個体を決めて返す（#361。fight が、ほかに戦う相手 = 狙える敵軍の下忍の
-- 体がいるか aiteAri と、そのうち一番近い体までの距離 geninKyori、守備のいない敵軍の拠点を今攻撃できるならその拠点
-- kyotenId を決めてから呼ぶ）。決まりは Engun.handanOf（付いてくる人物と同じ関数）。道中の決まりは今までの加勢の
-- 候補と枠（実戦の最中・KohoHani・いったん入ったら RidatsuHani・ShoWaku）。#361 の PM判断 2026-12-06 03:20 の足しも
-- handanOf が決める: 敵軍の将へ向かっている個体（前の判断の相手がその将で、理由が AiteNashi）は、その将より近い下忍の
-- 体が出るまで替えない（side 1）。枠を持っている個体は、下忍が一時いなくなっても枠を持ったまま（side 2）。拠点を
-- 攻撃できる個体は、その拠点の範囲の中にいる将だけを拠点より先に狙う（side 3。範囲は KyotenService.contains）。
-- 狙えた相手ごとの理由を kotai.engunKoho に、敵軍の将の ID ごとの判断の訳を kotai.engunHandan に書く（handanOf の訳。
-- 訳の無い狙えなかった相手は Jissen 実戦の最中でない・Toi 遠い・Waku 枠がいっぱい。見通しと追いかける範囲で外れた
-- 相手は、fight が Mienai・HaniGai に書き直す）
function JoninKotaiService.engunKohoWo(
	kotai: Kotai,
	aiteAri: boolean,
	geninKyori: number?,
	kyotenId: string?
): { HitShape.Target<Instance> }
	local Engun = require(ReplicatedStorage.Shared.Engun)
	local waku = JoninKotaiService.engunWaku
	local targets: { HitShape.Target<Instance> } = {}
	local koho: { [Instance]: "Dochu" | "AiteNashi" } = {}
	local handan: { [string]: string } = {}
	local now = os.clock()
	local here = kotai.root.Position
	for id, teki in kotaiOf do
		if teki.gun == kotai.gun or teki.dying or teki.humanoid.Health <= 0 then
			continue
		end
		local there = teki.root.Position
		local dx, dz = there.X - here.X, there.Z - here.Z
		local kyori = math.sqrt(dx * dx + dz * dz)
		local jissen = Engun.jissenKa(teki.target ~= nil, now, teki.lastAttackedAt)
		local motteiru = Engun.motteiru(waku, id, kotai.id)
		local chikai = Engun.kohoKa(kyori, motteiru, jissen)
		local nerai, wake = Engun.handanOf({
			kyori = kyori,
			aiteAri = aiteAri,
			dochu = chikai and Engun.haireru(waku, id, kotai.id),
			hinshi = false,
			mukatteiru = kotai.target == teki.model and kotai.engunNerai == "AiteNashi",
			geninKyori = geninKyori,
			wakuMochi = motteiru,
			kyotenSen = kyotenId ~= nil,
			kyotenNai = kyotenId ~= nil and KyotenService.contains(kyotenId, { x = there.X, z = there.Z }),
		})
		if nerai then
			koho[teki.model] = nerai
			handan[id] = wake
			table.insert(targets, { ref = teki.model, position = there, radius = teki.radius })
		elseif wake ~= "Nashi" then
			handan[id] = wake
		else
			handan[id] = if not aiteAri or (jissen and not chikai) then "Toi" elseif not jissen then "Jissen" else "Waku"
		end
	end
	kotai.engunKoho = koho
	kotai.engunAiteAri = aiteAri
	kotai.engunHandan = handan
	return targets
end

-- 味方軍の個体 kotai の狙う相手 target に合わせて、敵軍の将を狙う理由（kotai.engunNerai）と加勢の枠を持ち直す（#102・#361。
-- setTarget が呼ぶ）。枠を持つのは、道中の決まりで入った将だけ（Engun.kimeru）。ほかに戦う相手がいなくて向かった将は枠を
-- 数えない。ほかの相手か相手なしなら、理由を消して枠を手放す（Engun.neraiKimeru）
function JoninKotaiService.engunKimeru(kotai: Kotai, target: Instance?)
	local teki = if target and target:IsA("Model") then idOfModel[target] else nil
	local koho = kotai.engunKoho
	kotai.engunNerai = require(ReplicatedStorage.Shared.Engun).neraiKimeru(
		JoninKotaiService.engunWaku,
		kotai.id,
		teki,
		if target and koho then koho[target] else nil
	)
end

local function aiteOf(kotai: Kotai): Aite?
	local base = aiteByGun[kotai.gun]
	-- 味方軍の上忍と首領は、近くで実戦の最中の敵軍の将の個体も相手にする（#102。窓口 SetEngun で切れる）
	if base and kotai.gun == "Mikatagun" and JoninKotaiService.engunYuko then
		return JoninKotaiService.engunAiteOf(kotai, base)
	end
	if not base or kotai.gun == "Mikatagun" or not (tekiHeiNerai or JoninService.isTanki(kotai.id)) then
		return base
	end
	return {
		list = function(): { HitShape.Target<Instance> }
			local targets = base.list()
			for _, target in karadaOf(kotai.gun) do
				table.insert(targets, target)
			end
			return targets
		end,
		hit = function(ref: Instance, origin: Vector3, power: number, hit: Config.HitDef, sho: string?): HitResult?
			if ref:IsA("Player") then
				return base.hit(ref, origin, power, hit, sho)
			end
			return hitKarada(ref, origin, power, hit, sho)
		end,
		kizetsu = base.kizetsu,
	}
end

-- 個体 id の加勢の様子（DumpJoninKotai の engun。#102・#361）。敵軍の将は、加勢の枠に入っている味方軍の将の ID の一覧 kasei と
-- 実戦の最中か jissen、向かっている味方軍の将の ID の一覧 mukau（枠で入った将も、ほかに戦う相手がいなくて向かった将も）と
-- その人数 ninzu（威力を割る数）。味方軍の将は、枠を持っている敵軍の将の ID saki、加勢で当てた回数 atari・与えたダメージ
-- damage、今狙っている敵軍の将を狙う理由 nerai（Dochu 枠で入った・AiteNashi ほかに戦う相手がいないので向かった。敵軍の将を
-- 狙っていない間は無い）、最後の判断でほかに戦う相手（狙える敵軍の下忍の体）がいたか aiteAri、最後の判断の敵軍の将の ID
-- ごとの結果 handan（狙えた: Dochu 道中の決まり・WakuMochi 枠を持ったまま・AiteNashi ほかに戦う相手がいない・MukauMama
-- 向かっている将をそのまま・KyotenNai 攻撃できる拠点の中の将。狙えなかった: ChikaiGenin 向かっていた将より近い下忍の
-- 体が出た・KyotenSen 守備のいない敵軍の拠点を攻撃できる・Jissen 実戦の最中でない・Toi 遠い・Waku 枠がいっぱい・
-- Mienai 道の障壁か岩で見通せない・HaniGai 個体から Kata 節の AggroRange より遠いか追いかける範囲 = 持ち場の外。#361）
function JoninKotaiService.engunDumpOf(id: string, gun: Gun.Gun): { [string]: any }?
	local waku = JoninKotaiService.engunWaku
	local kotai = kotaiOf[id]
	if gun ~= "Mikatagun" then
		local mukau = if kotai then JoninKotaiService.engunMukauOf(kotai.model) else {}
		return {
			kasei = waku[id] or {},
			jissen = if kotai
				then require(ReplicatedStorage.Shared.Engun).jissenKa(
					kotai.target ~= nil,
					os.clock(),
					kotai.lastAttackedAt
				)
				else false,
			mukau = mukau,
			ninzu = #mukau,
		}
	end
	local saki: string? = nil
	for teki, list in waku do
		if table.find(list, id) then
			saki = teki
		end
	end
	local atari = JoninKotaiService.engunAtari[id]
	return {
		saki = saki,
		atari = if atari then atari.kaisu else 0,
		damage = if atari then math.round(atari.damage * 10) / 10 else 0,
		nerai = if kotai then kotai.engunNerai else nil,
		aiteAri = if kotai then kotai.engunAiteAri else nil,
		handan = if kotai then kotai.engunHandan else nil,
	}
end

-- 個体の狙う相手を target にする。変わったら targetChanged で知らせる
local function setTarget(kotai: Kotai, target: Instance?, geigeki: boolean?)
	local previous = kotai.target
	kotai.target = target
	-- 味方軍の個体は、狙う相手が敵軍の将の個体なら、狙う理由を覚えて（道中の決まりで入ったなら加勢の枠も持ち）、ほかの相手か
	-- 相手なしなら手放す（#102・#361。理由は相手が同じままでも判断のたびに変わるので、毎回持ち直す）
	if kotai.gun == "Mikatagun" then
		JoninKotaiService.engunKimeru(kotai, target)
	end
	-- 単騎の上忍は、実際に戦う間（型で狙う相手を持つか、下忍の体に斬りかかられている）だけデータの上で戦わない（#102・#181）
	JoninService.setKotaiNerai(kotai.id, target ~= nil or EnemyService.semeKazuOf(kotai.id) > 0)
	if previous ~= target then
		targetChangedEvent:Fire(kotai.id, target, previous, geigeki == true)
	end
end

-- 出撃して残っているメンバーの水平の位置
local function memberPoints(): { Jittaikaken.Point }
	local points = {}
	for _, member in StageService.getMembers() do
		local root = member.Character and member.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			table.insert(points, { x = root.Position.X, z = root.Position.Z })
		end
	end
	return points
end

local function removePoisonLook(kotai: Kotai)
	local fire = kotai.root:FindFirstChild(POISON_NAME)
	if fire then
		fire:Destroy()
	end
end

local function showPoisonLook(kotai: Kotai)
	if kotai.root:FindFirstChild(POISON_NAME) then
		return
	end
	local fire = Instance.new("Fire")
	fire.Name = POISON_NAME
	fire.Color = POISON_COLOR
	fire.SecondaryColor = POISON_SECONDARY_COLOR
	fire.Size = 3
	fire.Heat = 2
	fire.Parent = kotai.root
end

-- 手裏剣を投げなかったことをクライアントへ知らせ、複製の遅れの間に描いた分を消させる（#108）。続けて投げる型（#293）は、
-- 投げなかった最初の発の時刻を書き、クライアントはその発から後だけを消す（先に投げた発はそのまま飛ぶ）。全部投げていれば書かない。
-- 判定を出さない見た目だけの型は、投げる時刻の来た発を投げた発に数える
local function nageYameru(kotai: Kotai, run: Run)
	local at = run.nageAt
	if not at then
		return
	end
	local kazu, ma = run.nageKazu or 1, run.nageMa or 0
	local nageta = if run.furi
		then ShurikenMitame.sugitaOf(at, kazu, ma, workspace:GetServerTimeNow())
		else run.nageta or 0
	local yameta = ShurikenMitame.yametaOf(at, kazu, ma, nageta)
	if yameta then
		kotai.model:SetAttribute(ShurikenMitame.KATA_NAGE_YAMETA, yameta)
	end
end

-- 個体 kotai が時刻 now に型を出し終えた（やめた）後、次の型を選べる時刻を返す。将の今の強さの組（部隊の tsuyosa → 将。
-- Jonin.setTsuyosa）の型の間隔の倍率（Stats 節の TsuyosaKumi の組の欄。Kata.kankakuBairitsuOf。#331）を掛け、確認用の
-- 記録（窓口の DumpJoninKotai の kankaku）に足す。組は出撃のたびに決め直されるので、その場で引く。
-- このファイルはローカル変数の数が上限に近いので、モジュールの表の関数にする
function JoninKotaiService.tsugiKataAt(kotai: Kotai, now: number): number
	local jonin = JoninService.get(kotai.id)
	local bairitsu = Kata.kankakuBairitsuOf(if jonin then jonin.tsuyosa else nil)
	local tsugiAt = Kata.nextTime(now, random:NextNumber(), nil, bairitsu)
	kotai.kankaku = Kata.kankakuOwari(kotai.kankaku, now, tsugiAt, bairitsu)
	return tsugiAt
end

-- 出している型をやめる。予備動作の見た目とモーションを消し、次の型を選べる時刻を決め直す
local function cancelRun(kotai: Kotai, now: number)
	local run = kotai.run
	if not run then
		return
	end
	kotai.run = nil
	run.yameta = true
	if run.kosen then
		-- 上忍どうしの見た目だけの型は、モーションを止めて見た目の間を置くだけ。型の見た目の Attribute（手裏剣・分銅・顔）は
		-- 出していないので触らず、次に型を選べる時刻も書かない（最中にのけぞりの窓が早めた時刻も残す。#102）
		local furiTrack = run.track
		if furiTrack then
			furiTrack:Stop(MOTION_FADE_TIME)
		end
		require(ReplicatedStorage.Shared.Ugoki).kesu(kotai.model)
		kotai.kosenFuriAt = KosenFuri.tsugiOf(now, kosenRandom:NextNumber())
		return
	end
	-- 狙撃の型（#409）は、撃つ前にやめたら狙いもやめる。このファイルはローカル変数の数が上限に近いので、require をその場に書く
	if run.entry.def.Sogeki then
		require(script.Parent.TobidoguService).kataSogekiYameru(kotai.id)
	end
	-- 影分身（#411）と置く当たり（#413。猫の目・鬼火）も、出す前にやめたら出さない（出した写し・放った鬼火は残す）
	if run.entry.def.Kagebunshin then
		require(script.Parent.KagebunshinService).yameru(kotai.id)
	end
	if run.entry.def.Oki then
		require(script.Parent.KataOkiService).yameru(kotai.id)
	end
	-- 投げる前にやめたら投げていない。投げた手裏剣はそのまま飛ぶ（続けて投げる型は、まだ投げていない発だけを取り消す。#293）
	nageYameru(kotai, run)
	kotai.model:SetAttribute(ShurikenMitame.KATA_NAGE_AT, nil)
	kotai.model:SetAttribute(Kusari.AT, nil)
	kotai.model:SetAttribute(KATA_OWARI_ATTRIBUTE, nil)
	-- 分身（#293）も消す。このファイルはローカル変数の数が上限に近いので、require をその場に書く
	kotai.model:SetAttribute(require(ReplicatedStorage.Shared.Bunshin).MADE, nil)
	-- 人物ごとの動き（#194。Ugoki.luau）も止める。このファイルはローカル変数の数が上限に近いので、require をその場に書く。
	-- 獣の体（#383 #384）の型の動きも止める（後から書いた被弾の反応の動きは残す）
	require(ReplicatedStorage.Shared.Ugoki).kesu(kotai.model)
	require(ReplicatedStorage.Shared.Kemono).kogekiWoKesu(kotai.model)
	-- 打つ前にやめたら判定の時刻も消す（打たない時刻に顔が前を向かない）。打った後は顔の戻りのために残す
	local hantei = kotai.model:GetAttribute(KATA_HANTEI_ATTRIBUTE)
	if type(hantei) == "number" and workspace:GetServerTimeNow() < hantei then
		kotai.model:SetAttribute(KATA_HANTEI_ATTRIBUTE, nil)
	end
	-- 無双の理由だけを外す（倒せない強敵の無敵は残す。#310）
	if run.musou then
		JoninService.setMuteki(kotai.id, "Musou", nil)
	end
	local dosa = run.dosa
	if dosa then
		FumikomiDosa.stop(dosa)
	end
	local kawashi = run.kawashi
	if kawashi then
		FumikomiDosa.stop(kawashi)
	end
	for _, mark in run.marks do
		mark:Destroy()
	end
	for _, area in run.areas do
		area:Destroy()
	end
	local track = run.track
	if track then
		track:Stop(MOTION_FADE_TIME)
	end
	kotai.nextKataAt = JoninKotaiService.tsugiKataAt(kotai, now)
end

-- 近方の将の拠点の攻撃をやめる（#134）。構えていたら KyotenService に外したことを知らせ、その拠点の時間の減りに戻す
local function yameKyotenKogeki(kotai: Kotai)
	if kotai.kyotenKogeki then
		kotai.kyotenKogeki = nil
		KyotenService.setJoninKogeki(kotai.id, nil)
	end
end

-- 個体を消す。データには、出ていないことだけを書く
local function despawn(id: string)
	local kotai = kotaiOf[id]
	if not kotai then
		return
	end
	kotaiOf[id] = nil
	idOfModel[kotai.model] = nil
	cancelRun(kotai, os.clock())
	yameKyotenKogeki(kotai)
	Hanno.forget(kotai.body)
	kotai.model:Destroy()
	JoninService.setKotai(id, false)
end

-- 試験用の型（#194）を入れている間、右手の武器を見えなくする仮の役（Config.luau の Kata 節の Kari の BukiNashi。咲耶と岩爺）の
-- 個体の武器を見えなくする（PM判断 2026-11-20 13:45「咲耶と岩爺の下見から代役の刀を外す。元に戻せる形で」）。個体の写しの武器の
-- 部品の Transparency を 1 にして、元の値を個体に覚える。雛形（templates）は触らず、武器は付けたままなので、握りの骨・当たりの
-- 半径・型の抽選・判定は変わらない（武器に当たり判定は無い）。もう見えなくしていれば何もしない
local function bukiWoKakusu(kotai: Kotai)
	if kotai.bukiMoto or not Kata.kariBukiNashi(kotai.id) then
		return
	end
	local buki = kotai.model:FindFirstChild(BUKI_NAME)
	if not buki then
		return
	end
	local moto: { [BasePart]: number } = {}
	for _, part in buki:GetDescendants() do
		if part:IsA("BasePart") then
			moto[part] = part.Transparency
			part.Transparency = 1
		end
	end
	kotai.bukiMoto = moto
end

-- 見えなくした右手の武器を、覚えた元の値へ戻す（SetKariKata off）。見えなくしていなければ何もしない
local function bukiWoModosu(kotai: Kotai)
	local moto = kotai.bukiMoto
	if not moto then
		return
	end
	kotai.bukiMoto = nil
	for part, toumei in moto do
		part.Transparency = toumei
	end
end

-- 個体の体力とバーを、データの体力に合わせる
local function syncHealth(kotai: Kotai, jonin: Jonin.Jonin)
	local maxHealth = jonin.stats.MaxHealth
	if kotai.humanoid.MaxHealth ~= maxHealth then
		kotai.humanoid.MaxHealth = maxHealth
	end
	if kotai.humanoid.Health ~= jonin.health and not kotai.dying then
		kotai.humanoid.Health = jonin.health
	end
	local rate = if maxHealth > 0 then jonin.health / maxHealth else 0
	if kotai.barRate ~= rate then
		kotai.barRate = rate
		Appearance.setHealthBar(kotai.model, rate)
	end
end

-- 個体を消し、奈落の上（jimen が false。消す位置の真下に地面が無い）なら、データの位置を最後に立っていた位置（無ければ戻る
-- 位置）へ戻す（Jittaikaken.modoshiSaki）。部隊を失った上忍の戻る位置は今の位置（奈落の上）になりうるので、立っていた位置を
-- 先に使う
local function despawnModosu(id: string, jimen: boolean)
	local kotai = kotaiOf[id]
	local tatteita = if kotai then kotai.groundPoint else nil
	despawn(id)
	local back = Jittaikaken.modoshiSaki(jimen, tatteita, JoninService.homeOf(id))
	if back then
		JoninService.setPosition(id, back)
	end
end

-- 奈落に落ちた個体を消し、データの位置を最後に立っていた位置（無ければ戻る位置）へ戻す。
-- 将は奈落に落ちても倒れず、体力も減らない。下忍とプレイヤーは倒れ（EnemyService の onFell）、付いてくる人物は体力のまま
-- 出直す（TsuijuService）。この差は残す（PM の仮の判断 2026-12-01 #226。将を落として倒す近道を作らない）
local function onFell(id: string)
	despawnModosu(id, false)
end

-- 個体が Hanno を通らずに奈落へ落ちたか。体が消える高さ（FallenPartsDestroyHeight）より下にいるか、その下でエンジンに
-- モデルを workspace から外された（部品が消えた）個体。歩いて区画の端や崖から落ちた個体と、押し戻しで縁から落ちた個体
-- （下忍の体は EnemyService の sweepFallen が同じ決まりで見つける）。前は飛んで落ちた個体（Hanno の onFell）しか見ず、
-- 外された個体を出ているまま残していた（見えず当たらないのに近くのメンバーを狙い続け、単騎の上忍はデータの上でも戦わなかった）
local function ochita(kotai: Kotai): boolean
	return kotai.root.Parent ~= kotai.model
		or kotai.humanoid.Parent ~= kotai.model
		or not kotai.model:IsDescendantOf(workspace)
		or kotai.root.Position.Y < workspace.FallenPartsDestroyHeight
end

-- 骨の体の個体の雛形。組んだ骨の体 body の写しに、名札と武器を付ける（EventSceneService の役者の雛形と同じ。ApplyDescription は
-- 当てないので、HipHeight は組んだときの値のまま）。テクスチャのままで、軍の色では塗らない（#143）。
-- 武器は大きくする前に付けて体と一緒に大きくし、名札は大きくした後に付ける（頭の骨からの高さは今の体と同じ）。
-- 武器を持たない体（狐火など。JoninKarada.bukiNashiKa。#383）には付けない
local function honeTemplateOf(id: string, body: Model): Model
	local model = body:Clone()
	model.Name = id
	model:SetAttribute("CharacterId", id)
	model:SetAttribute(KARADA_ATTRIBUTE, body.Name)
	if not JoninKarada.bukiNashiKa(body.Name) then
		Appearance.attachBuki(model, id)
	end
	-- 本番の体（ステージの体の表・代役）は大きくしない（#193）
	local scale = JoninKarada.scaleOf(id, body.Name)
	if scale ~= 1 then
		KaradaService.scaleBody(model, scale)
	end
	Appearance.attachNameTag(model, id)
	return model
end

-- 武器を持たない R15 の体の大きさから、個体の当たりの半径（r15Hankei）を1回だけ測る。キャラクターで色しか変わらない
local function measureR15Hankei(id: string)
	if r15Hankei then
		return
	end
	local r15 = Players:CreateHumanoidModelFromDescription(Appearance.describe(id), Enum.HumanoidRigType.R15)
	local size = r15:GetExtentsSize()
	r15:Destroy()
	r15Hankei = math.max(size.X, size.Z) / 2
end

-- 軍 gun のキャラクターの個体の雛形。初めて出すときに作る。敵軍は胴と腕を軍の色（Colors.Body）で塗る（#142）。
-- 軍ごとに分けるので、同じキャラクターが別のステージで別の軍に付いても、前の軍の色の雛形を使わない。
-- 骨の体を組み終えたキャラクター（代役を含む）は、組んだ体の写しで作る（#143）。組むのを待たない（readyBodyOf。待つと出し入れが
-- 止まる）ので、起動の直後でまだ組んでいる途中なら R15 の仮の見た目で出し、組み終えた後に出す個体から骨の体にする。
-- 試験の上忍と首領は、窓口の代役も自分の型紙の体も無ければ、軍の下忍の型紙の体を借りる
local function templateOf(id: string, gun: Gun.Gun): Model
	measureR15Hankei(id)
	local kari = JoninKarada.kariKaradaOf(id, gun)
	local body = KaradaService.readyBodyOf(id) or (if kari then KaradaService.readyBodyOf(kari) else nil)
	local key = JoninKarada.templateKeyOf(gun, id, if body then body.Name else nil)
	local template = templates[key]
	if not template then
		template = if body then honeTemplateOf(id, body) else Appearance.createModel(id, Colors.Body[gun])
		templates[key] = template
	end
	return template :: Model
end

-- キャラクター ID id の個体の、追う境界の軸（#159）。読み込み済みの配置で、id の率いる部隊が oiKyokai を持てば、moto と saki の
-- 拠点の中心（ワールドの x, z）。部隊が境界を持たないか、拠点が読み込み済みの配置に無いか、2 つが同じ点なら nil（境界なし）
local function oiKyokaiJikuOf(id: string): OiKyokaiJiku?
	local haichi = KyotenService.getHaichi()
	if not haichi then
		return nil
	end
	for _, butai in haichi.butai do
		local kyokai = butai.oiKyokai
		if butai.jonin == id and kyokai then
			local moto: OiKyokai.Point? = nil
			local saki: OiKyokai.Point? = nil
			for _, kyoten in haichi.kyoten do
				local chushin = kyoten.cframe.Position
				if kyoten.id == kyokai.moto then
					moto = { x = chushin.X, z = chushin.Z }
				end
				if kyoten.id == kyokai.saki then
					saki = { x = chushin.X, z = chushin.Z }
				end
			end
			if moto and saki and (moto.x ~= saki.x or moto.z ~= saki.z) then
				return { moto = moto, saki = saki }
			end
			return nil
		end
	end
	return nil
end

-- データの上忍か首領の個体を、データの位置の地面の上に出す。地面が無ければ出さずに nil を返す
local function spawn(jonin: Jonin.Jonin, now: number): Kotai?
	local failedAt = spawnFailedAt[jonin.id]
	if failedAt and now - failedAt < SPAWN_RETRY_TIME then
		return nil
	end
	-- 雛形の作成（HumanoidDescription の読み込み）は失敗することがある。失敗したら間を空けて作り直す
	local ok, template = pcall(templateOf, jonin.id, jonin.gun)
	if not ok then
		warn(`JoninKotaiService: {jonin.id} の個体の見た目を作れなかった: {template}`)
		spawnFailedAt[jonin.id] = now
		return nil
	end
	local model = (template :: Model):Clone()
	model.Name = jonin.id
	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
	humanoid.MaxHealth = jonin.stats.MaxHealth
	humanoid.Health = jonin.health
	humanoid.WalkSpeed = jonin.stats.WalkSpeed
	humanoid.BreakJointsOnDeath = false
	-- 名札は戦場の名前にする（雛形はキャラクターごとに使い回すので、出すたびに書く）。
	-- 名札と体力バーは、個体が消える距離まで見せる
	Appearance.setNameTagText(model, jonin.displayFugo)
	Appearance.attachHealthBar(model, Colors.Gun[jonin.gun], Config.Jittaikaken.DisappearRadius)
	model:SetAttribute("Gun", jonin.gun)
	CollisionGroups.apply(model, CollisionGroups.kotaiGroupOf(jonin.gun))
	-- 道の障壁を置いている間は、通れる範囲の中に出す。その軍を止める落石の岩の並びの中なら、今いる側の岩の外へ寄せる
	local x, z = MichiShohekiService.clamp(jonin.position.x, jonin.position.z)
	x, z = RakusekiService.sotoOf(jonin.gun, x, z, nil, nil, "Jonin")
	-- 渡れない川（#658）の中なら、近い岸か橋へ寄せる（川の壁の中に体を出すと、岸に上がれない）
	x, z = require(ReplicatedStorage.Shared.Kawa).soto(
		require(script.Parent.KukakuService).kawaOf(StageService.getStage()),
		x,
		z,
		Config.Shogai.Hankei + Config.Shogai.Yoyu
	)
	-- ほかの将・付いてくる人物・プレイヤーの体がその位置にあれば、重ならない隣へ出す（#196。同じ部隊の位置にいる 2 人の将の
	-- データから、体を同じ点に出さない。隣に置けなければ今までの位置）
	Kasanari.wasureru("Jonin")
	local ax, az = Kasanari.shoDasuIchi(x, z, r15Hankei or Config.Kasanari.PlayerHankei, jonin.id)
	local oita = false
	local norimono = JoninKotaiService.norimono[jonin.id]
	if norimono then
		-- 乗り物の上の将（#668）は、川からも重なりからもよけず、立ち位置に出す
		model:PivotTo(JoninKotaiService.norimonoRootOf(humanoid, root, norimono))
		oita = true
	elseif ax ~= x or az ~= z then
		ax, az = MichiShohekiService.clamp(ax, az)
		oita = Ground.placeCharacter(model, ax, az)
	end
	if not oita and not Ground.placeCharacter(model, x, z) then
		model:Destroy()
		spawnFailedAt[jonin.id] = now
		return nil
	end
	spawnFailedAt[jonin.id] = nil
	model.Parent = folder
	-- 吹き飛びの挙動を安定させるため物理はサーバーが持つ
	root:SetNetworkOwner(nil)

	-- 骨の体の個体は、雛形に付けた組んだ体の型紙の ID を覚える（待機と移動と歩きの寄せ。#143）
	local karada = model:GetAttribute(KARADA_ATTRIBUTE)
	local hone = if type(karada) == "string" then karada else nil
	local hankei = r15Hankei :: number
	local id = jonin.id
	local kotai: Kotai = {
		id = id,
		gun = jonin.gun,
		model = model,
		humanoid = humanoid,
		root = root,
		radius = hankei,
		-- 反応の入れ物は将の体の共通の作り（Combat/ShoUke。のけぞりの窓・吹き飛びの倍率・押し戻し・骨の体の寝姿）
		body = ShoUke.newBody(model, humanoid, root, {
			-- 首領の格か（のけぞりの窓・無双の最終段の吹き飛びの種類）は、役目が首領か、人物が首領の格か（Jonin.shuryoKakuKa。
			-- 人物の欄は付いてくる人物と同じキャラクターの定義表の shuryoKaku。#243）。下の shuryo（役目）は変えない
			shuryo = Jonin.shuryoKakuKa(jonin),
			hone = hone,
			hankei = hankei,
			onFell = function()
				onFell(id)
			end,
			-- 骨の体の個体は、反応の状態が変わったら被弾の反応のモーションを流す（#143）
			onStateChanged = if hone
				then function(state: Hanno.State?, previous: Hanno.State?)
					local current = kotaiOf[id]
					if current and current.model == model then
						onHoneHanno(current, state, previous)
					end
				end
				else nil,
		}),
		dying = false,
		shuryo = jonin.shuryo == true,
		atariOtoAt = -math.huge,
		barRate = nil,
		target = nil,
		lastAttacker = nil,
		lastAttackedAt = -math.huge,
		-- 出てすぐには型を出さない（間隔には、強さの組の型の間隔の倍率を掛ける。#331）
		nextKataAt = Kata.nextTime(now, random:NextNumber(), nil, Kata.kankakuBairitsuOf(jonin.tsuyosa)),
		machi = Kata.machiOf(Kata.listOf(jonin.shuryo, nil, id), now, id),
		hamari = if hamariOf(id) then Hamari.new() else nil,
		hannoPlayer = false,
		-- 味方軍の将は、名前のある将だけが構える（2026-12-15 の本人「ガードして反撃行動取ってほしい」「味方の将はガード率50%」。
		-- 前は #217 の PM判断 2026-11-30 でガードしなかった）。機会は敵軍の将が型を出し始めたとき（mikataKamaeWoHiku）で、
		-- 率は TekiGuard 節の Ritsu の Mikata。名前の無い役の味方の将は構えない
		tekiGuard = if jonin.gun == "Tekigun" or Characters.namaeAriKa(id) then TekiGuard.new() else nil,
		kamaeTrack = nil,
		kamaeHikari = nil,
		kamaeBan = 0,
		guardOshi = GuardOshi.new(),
		run = nil,
		lastHit = nil,
		semeUke = { hanno = 0, dake = 0 },
		lastFumikomi = nil,
		lastKawashi = nil,
		bukiMoto = nil,
		groundPoint = nil,
		tracks = {},
		kyotenKogeki = nil,
		atozusari = nil,
		atozusariAt = nil,
		atozusariIchi = nil,
		hone = hone,
		ido = if hone then { item = nil, track = nil, stillSince = nil, hannoItem = nil, hannoTrack = nil } else nil,
		oiKyokai = oiKyokaiJikuOf(id),
		oiKyokaiSoto = nil,
	}
	kotaiOf[id] = kotai
	idOfModel[model] = id
	-- 試験用の型（#194）を入れている間に出た個体も、右手の代役の刀を見えなくする（切の間は何もしない）
	if kariKata then
		bukiWoKakusu(kotai)
	end
	syncHealth(kotai, jonin)
	JoninService.setKotai(id, true)
	return kotai
end

-- 拠点 kyotenId の範囲の縁へ寄せる関数（配置の拠点の目印が読めなければ nil）
local function kyotenClampOf(kyotenId: string): Kata.Clamp?
	local haichi = KyotenService.getHaichi()
	if not haichi then
		return nil
	end
	for _, kyoten in haichi.kyoten do
		if kyoten.id == kyotenId then
			local cframe, size = kyoten.cframe, kyoten.size
			return function(point: Kata.Point): Kata.Point
				local offset = cframe:PointToObjectSpace(Vector3.new(point.x, cframe.Position.Y, point.z))
				local x, z = Hoshin.clampToRange(offset.X, offset.Z, size.X, size.Z)
				local world = cframe:PointToWorldSpace(Vector3.new(x, 0, z))
				return { x = world.X, z = world.Z }
			end
		end
	end
	return nil
end

-- 2 つの範囲を合わせた広さの縁へ寄せる関数（それぞれへ寄せた点のうち、元の点に近い方。中にいればそのまま）
local function awaseruClamp(a: Kata.Clamp, b: Kata.Clamp): Kata.Clamp
	return function(point: Kata.Point): Kata.Point
		local pa, pb = a(point), b(point)
		local da = (pa.x - point.x) ^ 2 + (pa.z - point.z) ^ 2
		local db = (pb.x - point.x) ^ 2 + (pb.z - point.z) ^ 2
		return if da <= db then pa else pb
	end
end

-- 個体が追いかける範囲。上忍は戻る位置 home から Kata 節の ChaseRadius の円、首領は本陣の範囲
-- （JoninService.setPosition と同じく範囲の縁へ寄せる。本陣の範囲が分からなければ円）。籠城の部隊（配置の rojo。#523）を
-- 率いる上忍は、戻る位置（率いる部隊の位置）が担当の拠点の範囲の中にある間は、円の代わりにその拠点の範囲（外へ追って出ない）
local function zoneOf(jonin: Jonin.Jonin, home: Kata.Point): Kata.Clamp
	-- 同行する首領（#159）は、リーダーの近くへ動く範囲（JoninService.setDoko）の中を追う
	local doko = if jonin.shuryo then JoninService.dokoHaniOf(jonin.id) else nil
	if doko then
		local cframe, size = doko.cframe, doko.size
		return function(point: Kata.Point): Kata.Point
			local offset = cframe:PointToObjectSpace(Vector3.new(point.x, cframe.Position.Y, point.z))
			local x, z = Hoshin.clampToRange(offset.X, offset.Z, size.X, size.Z)
			local world = cframe:PointToWorldSpace(Vector3.new(x, 0, z))
			return { x = world.X, z = world.Z }
		end
	end
	local haichi = KyotenService.getHaichi()
	local kyotenId: string? = if jonin.shuryo then jonin.kyoten else nil
	if haichi and not jonin.shuryo then
		for _, butai in haichi.butai do
			if butai.jonin == jonin.id and butai.rojo then
				kyotenId = butai.kyoten
				break
			end
		end
	end
	if haichi and kyotenId then
		for _, kyoten in haichi.kyoten do
			if kyoten.id == kyotenId then
				local cframe, size = kyoten.cframe, kyoten.size
				local clamp = function(point: Kata.Point): Kata.Point
					local offset = cframe:PointToObjectSpace(Vector3.new(point.x, cframe.Position.Y, point.z))
					local x, z = Hoshin.clampToRange(offset.X, offset.Z, size.X, size.Z)
					local world = cframe:PointToWorldSpace(Vector3.new(x, 0, z))
					return { x = world.X, z = world.Z }
				end
				if jonin.shuryo then
					return clamp
				end
				local yoseta = clamp(home)
				if math.abs(yoseta.x - home.x) < 1e-3 and math.abs(yoseta.z - home.z) < 1e-3 then
					return clamp
				end
				break
			end
		end
	end
	return Kata.circle(home, Config.Kata.ChaseRadius)
end

-- 個体を、位置 position の方へ水平に向ける。threshold を渡すと、向きのずれがその角度（度）より小さければ向き直さない
local function faceToward(kotai: Kotai, position: Vector3, threshold: number?)
	local here = kotai.root.Position
	local flat = Vector3.new(position.X - here.X, 0, position.Z - here.Z)
	if flat.Magnitude < 1e-3 then
		return
	end
	local look = flat.Unit
	if threshold and kotai.root.CFrame.LookVector:Dot(look) >= math.cos(math.rad(threshold)) then
		return
	end
	kotai.root.CFrame = CFrame.lookAt(here, here + look)
end

-- 個体の Animator に、モーション content（Animation.AnimationId に入れる文字列）のトラックを読み込む。読み込んだものは使い回す
local function trackOf(kotai: Kotai, content: string): AnimationTrack
	local track = kotai.tracks[content]
	if track then
		return track
	end
	local animator = kotai.humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		local created = Instance.new("Animator")
		created.Parent = kotai.humanoid
		animator = created
	end
	local animation = Instance.new("Animation")
	animation.AnimationId = content
	local loaded = (animator :: Animator):LoadAnimation(animation)
	kotai.tracks[content] = loaded
	return loaded
end

-- 骨の体の個体の反応（Hanno）の状態が previous から state に変わったときに、被弾の反応のモーションを流す（#143）。
-- 流し方は将の体の共通の決まり（Combat/ShoUke の honeMotion）
function onHoneHanno(kotai: Kotai, state: Hanno.State?, previous: Hanno.State?)
	local ido = kotai.ido
	if not ido then
		return
	end
	ShoUke.honeMotion(ido, function(content: string): AnimationTrack
		return trackOf(kotai, content)
	end, state, previous, kotai.model)
end

-- 型のモーションを個体に再生する。武器種の行動のモーションを流用し（Motions.chooseKata）、その項目の区間を
-- 型の長さ duration に合わせた速さで流して、区間の終わりで止める。モーションの無い型（ID が 0）は再生しない。
-- 骨の体のキャラクターごとの型（Motions.ownKataOf。#143 のハヤテの素手と #108 の試験の上忍と首領の刀）は、打つコマを判定の時刻に
-- 合わせて流す
local function playMotion(
	kotai: Kotai,
	kataId: string,
	duration: number,
	timeline: ActionState.Timeline
): AnimationTrack?
	-- 獣の体（#383 #384）はアニメーションを流さない（型の動きは ugokiWo が書く）
	if require(ReplicatedStorage.Shared.Kemono).idOf(kotai.model) then
		return nil
	end
	-- 人物ごとの骨の動き（Ugoki.luau）のある型は、公開したクリップを流さない（ugokiWo が書く。流すと UgokiController が
	-- 譲って骨の動きが出ない。共通の型 ID（ハヤテの Senpu など）は武器種のクリップへ落ちるため、項目を消すだけでは止まらない。#572）
	if require(ReplicatedStorage.Shared.Ugoki).kataMeiOf(kotai.id, kataId) then
		return nil
	end
	local body = Appearance.motionBodyOf(kotai.model)
	local content, source = Motions.chooseKata(MotionPlayer.tests(), kotai.id, kataId, body)
	if not content then
		return nil
	end
	local playing = trackOf(kotai, content)
	playing.Priority = Enum.AnimationPriority.Action
	-- 型を終えても（finishRun）トラックは止めないので、区間の終わりで止める
	MotionPlayer.play(playing, {
		source = source,
		duration = duration,
		fade = MOTION_FADE_TIME,
		looped = false,
		hold = false,
		times = if Motions.ownKataOf(kotai.id, kataId, body) then KogekiYotei.timesOf(timeline) else nil,
	})
	return playing
end

-- 個体の型のモーションを先に読み込む（#108）。読み込む前のトラックは長さが 0 で、最初の型の始めの約 0.3 秒は動かない。
-- 読み込みはアセットごとに1回でよいので、サーバーで初めて出会うモーションだけ読み込む
local function preloadKata(kotai: Kotai, jonin: Jonin.Jonin)
	-- 獣の体（#383 #384）はアニメーションを流さないので読み込まない
	if require(ReplicatedStorage.Shared.Kemono).idOf(kotai.model) then
		return
	end
	local body = Appearance.motionBodyOf(kotai.model)
	-- 試験用の型（#194）を入れている間は、仮の役のそのクリップも読み込む（切の間は今までと同じ一覧）
	for _, entry in Kata.listOf(jonin.shuryo, nil, kotai.id, kariKata) do
		local content = Motions.chooseKata(MotionPlayer.tests(), kotai.id, entry.id, body)
		if content and not kataYomikomi[content] then
			kataYomikomi[content] = true
			trackOf(kotai, content)
		end
	end
	-- 骨の体の被弾の反応のモーションも同じ。読み込む前の最初の起き上がりは区間の前の寝た姿を立った高さで約 0.35 秒流し、
	-- 体が地面へ約 1 入った（戦闘で最初に起き上がる将。#143 の 2026-11-04 の Studio）
	if kotai.ido then
		for _, item in HANNO_ITEMS do
			local content = Motions.geninContentOf(item, "Bone")
			if content and not kataYomikomi[content] then
				kataYomikomi[content] = true
				trackOf(kotai, content)
			end
		end
	end
	-- 敵のガードの構えのモーションも同じ（#108）
	if kotai.tekiGuard then
		local content = Motions.kamaeOf(kotai.id, body)
		if content and not kataYomikomi[content] then
			kataYomikomi[content] = true
			trackOf(kotai, content)
		end
	end
end

-- 実戦の判断（敵のガードの開始・はめの見張りの用意）から見て、個体が型の最中か。上忍どうしの見た目だけの型は数えない（#102）
local function jissenNoKata(kotai: Kotai): boolean
	local run = kotai.run
	return KosenFuri.jissenNoKata(run ~= nil, if run then run.kosen else nil)
end

-- 個体が今、敵のガードで構えられない理由。構えられるなら nil（型・反応・はめの用意・体力で出す型の番（#693）・無双の予兆・無敵・隙の後ずさり・撤退・飛んでいる間をキャンセルしない）。
-- 型・反応・飛んでいる間は将の体の共通の決まり（Kamae.riyuOf）で、個体ごとの理由をここで足す
local function kamaerarenaiRiyu(kotai: Kotai, now: number): string?
	if kotai.dying then
		return "Taore"
	end
	-- 上忍どうしの見た目だけの型は構えを妨げない（構えを引いた時と始める時にやめる。#102）
	return Kamae.riyuOf(kotai, now, jissenNoKata(kotai), function(): string?
		local hamari = kotai.hamari
		if hamari and hamari.junbi then
			return "Hamari"
		elseif JoninKotaiService.tairyokuBanOf(kotai) then
			return "Tairyoku"
		elseif JoninService.isMuteki(kotai.id) then
			return "Muteki"
		elseif JoninService.isAtozusari(kotai.id) then
			return "Atozusari"
		elseif isTettai(kotai.id) then
			return "Tettai"
		end
		return nil
	end)
end

-- 敵のガードの構えの動き（Combat/Kamae）に渡す、個体の側の決まり。引いた時と構える時は出している型（ここで型の最中なのは、
-- 上忍どうしの見た目だけの型だけ。#102）をやめ、構える時は拠点の攻撃もやめる。防いだら、はめの見張りに数え（Hamari を持つ
-- キャラクターだけ。同じ瞬間の当たりも 1 回ずつ。2026-11-04 の Studio の手裏剣の連打で、1 回にまとめると 6 秒 6 回で届かなかった。
-- 用意に進むのは次の hamariWoSusumeru）、攻撃した相手を覚える。1 回でも防いで解くときは、AI が動いていれば反撃する
local kamaeYado: Kamae.Yado = {
	iru = function(mi: Kamae.Mi): boolean
		return kotaiOf[mi.id] == (mi :: any)
	end,
	riyu = function(mi: Kamae.Mi, now: number): string?
		return kamaerarenaiRiyu(mi :: any, now)
	end,
	yamesaseru = function(mi: Kamae.Mi, now: number, kamaeru: boolean)
		cancelRun(mi :: any, now)
		if kamaeru then
			yameKyotenKogeki(mi :: any)
		end
	end,
	trackOf = function(mi: Kamae.Mi, content: string): AnimationTrack
		return trackOf(mi :: any, content)
	end,
	hangekiSuru = function(_mi: Kamae.Mi): boolean
		return aiEnabled
	end,
	fuseida = function(mi: Kamae.Mi, attacker: Player?, now: number, choufuku: boolean)
		local kotai = mi :: any
		local hamari = kotai.hamari
		if hamari and attacker then
			kotai.hamari = Hamari.guardUketa(tekiGuardByo.hamari or Config.TekiGuard.Hamari, hamari, now)
		end
		if attacker and not choufuku then
			kotai.lastAttacker = attacker
			kotai.lastAttackedAt = now
		end
	end,
}

-- 骨の体の個体に、待機か移動のモーション item（Idle・Run）をくり返し流す（#143。Ninja パックの中のアニメーション
-- Motions.locomotionContentOf。骨の体は HumanoidRigDescription で R15 のモーションを骨へ移す）。同じ項目を流していれば何もしない。
-- 走りは、歩く速さと Config.luau の Appearance 節の BoneKotaiIdo の RunSpeed の比の速さで流す。型のモーション（Action）が上に重なる
local function setIdo(kotai: Kotai, ido: Ido, item: string)
	if ido.item == item then
		return
	end
	-- 獣の体（#383 #384）は待機と走りを KemonoController が体の速さで選んで描くので、アニメーションを流さない
	if require(ReplicatedStorage.Shared.Kemono).idOf(kotai.model) then
		ido.item = item
		return
	end
	local params = Config.Appearance.BoneKotaiIdo
	local previous = ido.track
	ido.item = item
	ido.track = nil
	if previous then
		previous:Stop(params.Fade)
	end
	local content = Motions.locomotionContentOf(item, nil)
	if not content then
		return
	end
	local track = trackOf(kotai, content)
	track.Priority = if item == "Run" then Enum.AnimationPriority.Movement else Enum.AnimationPriority.Idle
	track.Looped = true
	local speed = if item == "Run" then Motions.geninRunPlaybackOf(kotai.humanoid.WalkSpeed, params.RunSpeed) else 1
	track:Play(params.Fade, 1, speed)
	ido.track = track
end

-- 骨の体の個体を、物理を進める前に1フレーム進める（#143）。歩きの加速と減速を R15 の体にそろえるよう、水平の速さを寄せる先
-- （JoninKarada.yoseSakiOf。型の最中と反応の最中と、歩いて向かう先に着いた体は 0）へ、自分のキャラクターの KaradaIdoController と
-- 同じく毎秒 Appearance 節の BoneIdoKasoku まで寄せる。固定している体（飛んでいる・倒れている間）と倒れた体は寄せない。
-- そのうえで、体の水平の速さで待機と移動のモーションを選び直す（JoninKarada.idoOf）
local function honeStep(kotai: Kotai, ido: Ido, dt: number, now: number)
	local humanoid, root = kotai.humanoid, kotai.root
	local params = Config.Appearance.BoneKotaiIdo
	local alive = not kotai.dying and humanoid.Health > 0
	local kind = Hanno.kindOf(kotai.body)
	local speed = 0
	if not root.Anchored then
		local velocity = root.AssemblyLinearVelocity
		-- 上忍と首領には、プレイヤーの攻撃の前進のような拘束（Push）を置かない
		if alive and KaradaIdo.yoseruka(humanoid:GetState().Name, humanoid.Health, false) then
			local here = root.Position
			local walkTo = humanoid.WalkToPoint
			local move = humanoid.MoveDirection
			local tx, tz = JoninKarada.yoseSakiOf(
				move.X,
				move.Z,
				humanoid.WalkSpeed,
				-- 上忍どうしの見た目だけの型は、歩きの寄せも型の最中と数えない（位置の動きを off と同じにする。#102）
				jissenNoKata(kotai) or kind ~= nil,
				walkTo.X - here.X,
				walkTo.Z - here.Z,
				params.Tochaku
			)
			local x, z = KaradaIdo.yose(velocity.X, velocity.Z, tx, tz, Config.Appearance.BoneIdoKasoku * dt)
			velocity = Vector3.new(x, velocity.Y, z)
			root.AssemblyLinearVelocity = velocity
		end
		speed = math.sqrt(velocity.X * velocity.X + velocity.Z * velocity.Z)
	end
	if speed > params.MoveThreshold then
		ido.stillSince = nil
	elseif not ido.stillSince then
		ido.stillSince = now
	end
	local stillSince = ido.stillSince
	local stillFor = if stillSince then now - stillSince else 0
	setIdo(
		kotai,
		ido,
		JoninKarada.idoOf(ido.item, kind, alive, speed, stillFor, params.MoveThreshold, params.IdleDelay)
	)
end

-- 予備動作が明けたら、型を振る音を鳴らす（型をやめていたら鳴らさない）
local function swing(kotai: Kotai, run: Run, saigo: boolean)
	if kotai.run == run then
		local oto = KataOto.furiOf(run.entry.def, saigo)
		SoundPlayer.playAt(oto.Sound, kotai.root, oto.Volume)
	end
end

-- 棍棒が地面に届いた音（#138）。型をやめていたら鳴らさない
local function tatakiOto(kotai: Kotai, run: Run)
	if kotai.run == run then
		SoundPlayer.playTataki(kotai.root)
	end
end

-- 軍 gun の個体が、2点の間を見通せるかを確かめる関数。道の障壁を置いている間は壁が無いか、その軍を止める落石の岩があれば
-- 岩の並びを横切らないか（#114）。狙う相手を選ぶとき（fight）と、岩と道の障壁の壁に遮られる型の判定を当てるとき（fireHit。#91）に
-- 同じ見通しを使う
local function mitooshiOf(gun: Gun.Gun): Rakuseki.Mitooshi
	return Rakuseki.mitooshiOf(ButaiService.iwaOf(gun), MichiShohekiService.mitooshi) or MichiShohekiService.mitooshi
end

-- 付いてくる人物の体（TsuijuService）も、ガードの機会を同じ見通しで決める（#215。モジュールの表に持つ）
JoninKotaiService.mitooshiOf = mitooshiOf

-- 敵軍の将の個体 teki が型 entry（タイムライン timeline）を出し始めたら、届く距離で向き合っている構えを持つ味方軍の将の個体が
-- ガードを 1 回引く（2026-12-15 の本人の依頼。付いてくる人物の onTekiKata と同じ決まり）。防げない種類の型（無双）と、上忍どうしの
-- 見た目だけの型（#102）は機会にしない。率は Kamae.ritsuOf の味方の率。ローカルの上限のため、モジュールの表に持つ
function JoninKotaiService.mikataKamaeWoHiku(
	teki: Kotai,
	entry: Kata.Entry,
	timeline: Config.ActionTimeline,
	now: number
)
	if
		not aiEnabled
		or teki.gun ~= "Tekigun"
		or StageService.getPhase() ~= "Battle"
		or not jissenNoKata(teki)
		or not TekiGuard.fusegeru(Config.TekiGuard, Kata.kogekiOf(entry.def))
	then
		return
	end
	local aite = teki.root.Position
	local muki = teki.root.CFrame.LookVector
	for id, kotai in kotaiOf do
		local jonin = JoninService.get(id)
		if
			kotai.gun ~= "Mikatagun"
			or not kotai.tekiGuard
			or not jonin
			or kotai.dying
			or JoninService.isRidatsu(id)
		then
			continue
		end
		if not Kamae.kikaiKa(kotai, timeline, aite, muki, mitooshiOf(kotai.gun)) then
			continue
		end
		local roll = if kamaerarenaiRiyu(kotai, now) then 0 else random:NextNumber()
		Kamae.hiku(kamaeYado, kotai, now, Kamae.ritsuOf(id, jonin.shuryo == true, true), roll)
	end
end

-- 相手 ref に型の判定を当て、結果を覚える（確認用）
local function applyHit(
	kotai: Kotai,
	kataId: string,
	ref: Instance,
	origin: Vector3,
	power: number,
	hit: Config.HitDef,
	aite: Aite
): HitResult?
	-- 飛び道具の当たりは遅れて届く。決着して戦闘のフェーズが終わっていたら当てない。伏兵の奇襲のきっかけの隙の間に届いた当たりも
	-- 当てない（隙の前に出した型の、まだ当たっていない判定。#113）
	if StageService.getPhase() ~= "Battle" or JoninService.isAtozusari(kotai.id) then
		return nil
	end
	-- 守る人物の体（#159）は、その体の持ち主の当て方で当てる（体力を減らし、判定の反応を始める。ガードの構えで防いだら
	-- 光と音は持ち主が出す）。ほかは個体の相手の当て方
	local mamoru: HitResult? = nil
	if kotai.gun == "Tekigun" and ref:IsA("Model") then
		for _, tasuAite in JoninKotaiService.tasuAiteList() do
			mamoru = tasuAite.hit(ref, origin, power, hit, kotai.id, kataId)
			if mamoru then
				break
			end
		end
	end
	if mamoru and mamoru.result == "Hit" then
		Vfx.hit(ref :: Model)
		playHitSound((ref :: Model):GetPivot().Position)
	end
	local result = mamoru or aite.hit(ref, origin, power, hit, kotai.id, kataId)
	-- プレイヤーに当たった音（#138）。下忍への当たりは hitKarada が鳴らす。続けて当たっても鳴らしすぎない
	-- 上忍どうしの見た目だけの型の最中に届いた当たりは、型を出していないときと同じ音にする（#102 の PM判断 2026-11-13 09:42）
	local ima = kotai.run
	local atari =
		KataOto.atariOf(KosenFuri.jissenNoDef(if ima then ima.entry.def else nil, if ima then ima.kosen else nil))
	if result and result.result == "Hit" and atari and ref:IsA("Player") then
		local now = os.clock()
		if now - kotai.atariOtoAt >= Config.KataOto.AtariKankaku then
			kotai.atariOtoAt = now
			local character = (ref :: Player).Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if root and root:IsA("BasePart") then
				SoundPlayer.playAt(atari.Sound, root, atari.Volume)
			end
		end
	end
	-- 敵将の技を派手にする層の当たりの印（#506。Config.luau の KataHade 節に行のある人物の型だけ）。このファイルはローカル変数の
	-- 数が上限に近いので、require をその場に書く
	if result and result.result == "Hit" then
		require(script.Parent.Parent.Combat.KataHadeAtari).deru(kotai.model, kataId, ref)
	end
	if result then
		kotai.lastHit = {
			kata = kataId,
			target = ref.Name,
			result = result.result,
			amount = result.amount,
			health = result.health,
		}
	end
	return result
end

-- 最後に走らせた同心円の衝撃波の記録（窓口 DumpNami）
local namiKiroku: { [string]: any }? = nil

-- 記録の数を 0.01 で丸める
local function namiMaru(value: number): number
	return math.round(value * 100) / 100
end

-- 同心円の衝撃波（判定の Nami。#108 の PM判断 2026-11-05 18:40）を、判定を出す位置 origin を中心に走らせる。判定の時刻に呼び、外周に着くか型をやめたら戻る。
-- 毎フレーム波の先を進め、新しく届いた相手を見通して 1 回だけ当てる（決まりは Nami.luau）。輪は Mitame で波の先に合わせて描く。外周まで広がる秒は
-- 型の速さ（#426）を掛ける前の Active（run.namiByo。#451。地を走る輪は飛ぶ物と同じに、型の速さで速くしない）
local function namiWoHashiraseru(
	kotai: Kotai,
	run: Run,
	hit: Config.HitDef,
	nami: Config.NamiDef,
	aite: Aite,
	origin: HitShape.Origin,
	power: number
)
	local shape = HitShape.fromDef(hit.Shape, Config.Hitbox.Height)
	if shape.kind ~= "Ring" then
		return
	end
	-- 判定の形のデバッグ表示は、外周までの形を 1 回描く（当たりは Nami.todoku が決める）
	Hitbox.query(shape, origin, {})
	local position: Vector3 = origin.position
	local mitame = hit.Mitame
	local jotai = Nami.new()
	local hajime = os.clock()
	local byo = run.namiByo or run.timeline.Active
	local atari: { { [string]: any } } = {}
	local kiroku: { [string]: any } = {
		kata = run.id,
		gaishu = shape.outer,
		yotei = namiMaru(byo),
		atari = atari,
	}
	namiKiroku = kiroku
	while true do
		local ima = os.clock()
		if
			kotai.run ~= run
			or kotai.dying
			or kotaiOf[kotai.id] ~= kotai
			or Hanno.busy(kotai.body, ima)
			or JoninService.isAtozusari(kotai.id)
			or StageService.getPhase() ~= "Battle"
		then
			kiroku.yameta = namiMaru(ima - hajime)
			return
		end
		local hankei = Nami.hankeiOf(shape.outer, byo, ima - hajime)
		if mitame then
			for _, wa in Nami.waOf(jotai, nami.Haba, shape.outer, hankei) do
				Vfx.mitame(mitame, { kind = "Ring", inner = wa.inner, outer = wa.outer, height = shape.height }, origin)
			end
		end
		local todoita = Nami.todoku(jotai, origin, shape.height, hankei, JoninKotaiService.ateruListOf(kotai, aite))
		local mieru: { [Instance]: boolean } = {}
		for _, target in Kata.ateruKohoOf(run.entry.def, position.X, position.Z, todoita, mitooshiOf(kotai.gun)) do
			mieru[target.ref] = true
		end
		for _, target in todoita do
			local at: Vector3 = target.position
			local result = if mieru[target.ref]
				then applyHit(kotai, run.id, target.ref, position, power, hit, aite)
				else nil
			table.insert(atari, {
				aite = target.ref.Name,
				byo = namiMaru(ima - hajime),
				hankei = namiMaru(hankei),
				kyori = namiMaru(Vector3.new(at.X - position.X, 0, at.Z - position.Z).Magnitude),
				saegirareta = if mieru[target.ref] then nil else true,
				result = if result then result.result else nil,
				amount = if result then namiMaru(result.amount) else nil,
			})
		end
		if hankei >= shape.outer then
			kiroku.owari = namiMaru(ima - hajime)
			return
		end
		RunService.Heartbeat:Wait()
	end
end

-- 型の判定を1つ出し、形に入った相手に当てる。型をやめていたら出さない。
-- 岩と道の障壁の壁に遮られる型（手裏剣打ち・衝撃波・カルマの分銅と瞳術・アトザの逢魔刻。#91 の PM判断 2026-10-29 朝、#108）は、判定を出す位置（踏み込みを済ませた位置）
-- から、狙う相手を選ぶときと同じ見通し（mitooshiOf）で見通せない相手に当てない（Kata.ateruKohoOf）。ほかの型は形に入った相手すべて。
-- 直線（飛び道具）は、届くまでの秒数だけ遅らせて当てる（投げた後に型をやめても届く。見通しは判定を出す時に決め、届く時には
-- 確かめ直さない）。届くまでに下忍の個体の体が使い回されたら当てない。同心円の衝撃波（Nami）は namiWoHashiraseru が届いた順に当てる
local function fireHit(kotai: Kotai, run: Run, hit: Config.HitDef, aite: Aite)
	if kotai.run ~= run or kotai.dying or kotaiOf[kotai.id] ~= kotai or Hanno.busy(kotai.body, os.clock()) then
		nageYameru(kotai, run)
		return
	end
	-- 伏兵の奇襲のきっかけの隙の間は、次の判断で型をやめる前でも判定を出さない（拠点の耐久も減らさない。#113）
	if JoninService.isAtozusari(kotai.id) then
		nageYameru(kotai, run)
		return
	end
	local jonin = JoninService.get(kotai.id)
	if not jonin or Jonin.isDefeated(jonin) then
		nageYameru(kotai, run)
		return
	end
	-- 判定は、この判定までの踏み込みを済ませた位置から出す（#99）
	local dosa = run.dosa
	if dosa then
		FumikomiDosa.settle(dosa, os.clock())
	end
	local shape = HitShape.fromDef(hit.Shape, Config.Hitbox.Height)
	local origin = HitShape.gentenOf({ position = kotai.root.Position, look = run.look }, hit)
	-- 手裏剣はクライアントが手元から描く（kataNageWo。#108）。分銅の型もクライアントが分銅を描く（KusariController）。ほかの型は仮エフェクト
	local mitame = hit.Mitame
	local nami = hit.Nami
	-- 飛ぶ物を投げた数を数える（#293。続けて投げる型をやめたときに、投げなかった発から後だけを取り消す。nageYameru）
	if run.nageAt and shape.kind == "Line" and ShurikenMitame.tobuOf(mitame) then
		run.nageta = (run.nageta or 0) + 1
	end
	-- 瞳術はクライアントが目の閃きと視線を描くので、体から出る光の棒を出さない（#108 の PM判断 2026-11-03 10:00）。衝撃波は波の先に合わせて輪を描く
	-- 人物の型の見た目のある型（Enshutsu。#194 の本人の依頼 2026-11-24）も、クライアントが当たりごとの弧・手裏剣・輪を描く
	-- （KataEnshutsuController）ので、仮エフェクトの光の棒は出さない。判定の見た目（Mitame。噴き上がりなど）は、Enshutsu の
	-- ある型でも出す（#294〜#298。Mitame を先に見る。Enshutsu のある伊賀2 の 4 つの型の判定に Mitame は無いので、前と同じ）
	if
		not nami
		and not run.entry.def.Kusari
		and not run.entry.def.Hitomi
		and not (mitame and Vfx.mitame(mitame, shape, origin, nil, hit.MitameIro))
		and not run.entry.def.Enshutsu
	then
		Vfx.shape(shape, origin, KATA_COLORS[kotai.gun], KATA_TOUMEI)
	end
	-- 当たる向きと見通しは体の位置から（中心を前へずらした判定 Mae でも、攻撃した将の方を向いてガードすれば防げる）
	local position: Vector3 = kotai.root.Position
	local power = hit.Power * jonin.stats.Attack
	-- 拠点を攻撃する型は、判定の時刻ごとに拠点の耐久を減らす（将がまだその拠点を攻撃してよいときだけ。#134 の PM判断 2026-10-24 朝）
	local kyotenId = run.kyoten
	if kyotenId then
		KyotenService.joninKogekiAtaru(kyotenId, kotai.id)
	end
	if nami then
		namiWoHashiraseru(kotai, run, hit, nami, aite, origin, power)
		return
	end
	local koho = Kata.ateruKohoOf(
		run.entry.def,
		position.X,
		position.Z,
		JoninKotaiService.ateruListOf(kotai, aite),
		mitooshiOf(kotai.gun)
	)
	for _, target in Hitbox.query(shape, origin, koho) do
		if hit.HitoriIchido then
			local sumi = run.ichidoSumi or {}
			run.ichidoSumi = sumi
			if not require(ReplicatedStorage.Shared.KataOugi).hajimeteKa(sumi, target.ref) then
				continue
			end
		end
		if target.delay > 0 then
			-- 届くまでに体が使い回されたら（下忍の個体を部隊へ戻し、同じ体を別の場所に出し直していたら）当てない
			local use = EnemyService.useOf(target.ref)
			task.delay(target.delay, function()
				if EnemyService.useOf(target.ref) == use then
					applyHit(kotai, run.id, target.ref, position, power, hit, aite)
				end
			end)
		else
			applyHit(kotai, run.id, target.ref, position, power, hit, aite)
		end
	end
end

-- 続きのある型（Tsugi）の後隙が明けたら、続きの型を出す（下の startRun を呼ぶ）。出したら true
local tsugiWoDasu: (kotai: Kotai, run: Run) -> boolean

-- 後隙が明けたら型を終え、次の型を選べる時刻を決める。続きのある型は続きを出す
local function finishRun(kotai: Kotai, run: Run)
	if kotai.run ~= run then
		return
	end
	kotai.run = nil
	if run.kosen then
		-- 上忍どうしの見た目だけの型は、次に型を選べる時刻も型の見た目の Attribute も書かず、見た目の間だけを置く（#102）
		require(ReplicatedStorage.Shared.Ugoki).kesu(kotai.model)
		kotai.kosenFuriAt = KosenFuri.tsugiOf(os.clock(), kosenRandom:NextNumber())
		return
	end
	kotai.model:SetAttribute(ShurikenMitame.KATA_NAGE_AT, nil)
	kotai.model:SetAttribute(Kusari.AT, nil)
	require(ReplicatedStorage.Shared.Ugoki).kesu(kotai.model)
	if not tsugiWoDasu(kotai, run) then
		kotai.nextKataAt = JoninKotaiService.tsugiKataAt(kotai, os.clock())
	end
end

-- 予備動作の足元の範囲を描く（描いていた範囲は消す）。判定ごとに、向き look で踏み込んだ後の位置（打ち切った距離 allowed まで）へ
-- ずらし、繰り返す判定は一番先の位置まで箱と直線を伸ばす（移動を含む最終到達範囲。#99）。予備動作が明けるまで残す。
-- YochoNokoru の型は判定の終わりまで残す（#108）。衝撃波の型は、波が外周に着くまで（#451。型の速さで判定が縮んでも、波は縮まない）。
-- 順に出る予兆（判定の YochoMae。#693）は、ここでは描かず、判定ごとの時刻に出す（yochoJunWoHajimeru。もう出した物だけ描き直す）
local function drawAreas(kotai: Kotai, run: Run, look: Vector3, allowed: number)
	for _, area in run.areas do
		area:Destroy()
	end
	table.clear(run.areas)
	if run.jun then
		for index, item in table.clone(run.jun) do
			JoninKotaiService.junWoKaku(kotai, run, index, item.made)
		end
	end
	local namiOwari = Kata.namiOwariOf(run.timeline, run.namiByo or run.timeline.Active)
	local nokoru = if run.entry.def.YochoNokoru
		then math.max(run.timeline.Active, if namiOwari then namiOwari - run.timeline.Startup else 0)
		else 0
	local lifetime = run.startedAt + run.timeline.Startup + nokoru - os.clock()
	if lifetime <= 0 then
		return
	end
	local times = Kata.hitTimesOf(run.timeline)
	for index, hit in run.entry.def.Hits do
		if hit.YochoMae then
			continue
		end
		for _, part in JoninKotaiService.egakuHani(kotai, run, hit, times[index] or {}, look, allowed, lifetime, 0) do
			table.insert(run.areas, part)
		end
	end
end

-- 判定 hit 1 つの足元の範囲を lifetime 秒描き、描いた部品を返す（drawAreas と順に出る予兆）。times はその判定の当たる時刻、
-- susunda はもう踏み込んだ距離（型の始めは 0。途中で描く時は、今の位置から残りの踏み込みだけずらす）
function JoninKotaiService.egakuHani(
	kotai: Kotai,
	run: Run,
	hit: Config.HitDef,
	times: { number },
	look: Vector3,
	allowed: number,
	lifetime: number,
	susunda: number
): { BasePart }
	local hani = Fumikomi.haniOf(run.plan, times, allowed)
	local shape = HitShape.fromDef(hit.Shape, Config.Hitbox.Height)
	if hani.extend > 0 then
		if shape.kind == "Box" then
			shape.range += hani.extend
		elseif shape.kind == "Line" then
			shape.length += hani.extend
		end
	end
	local position = kotai.root.Position + look * (hani.offset - susunda)
	local origin = HitShape.gentenOf({ position = position, look = look }, hit)
	-- 敵軍の型はプレイヤーが見て避けるので、群れの陰でも読めるように体の手前にも描く（#108）
	return Vfx.area(shape, origin, run.groundY, YOBIDOSA_COLORS[kotai.gun], lifetime, kotai.gun == "Tekigun")
end

-- 順に出る予兆（#693）を始める。YochoMae のある判定ごとに、出す時刻（KataOugi.yochoOf）を予約する。無い型では何もしない
function JoninKotaiService.yochoJunWoHajimeru(kotai: Kotai, run: Run)
	local times: { { number } }? = nil
	for index, hit in run.entry.def.Hits do
		if not hit.YochoMae then
			continue
		end
		local list = times or Kata.hitTimesOf(run.timeline)
		times = list
		local kara, made = require(ReplicatedStorage.Shared.KataOugi).yochoOf(list[index] or {}, hit.YochoMae)
		if kara and made then
			if kara <= 0 then
				JoninKotaiService.junWoKaku(kotai, run, index, made)
			else
				task.delay(kara, JoninKotaiService.junWoKaku, kotai, run, index, made)
			end
		end
	end
end

-- 順に出る予兆の index 番目の判定を、型を出し始めてから made 秒まで描く。型をやめていたら描かない
function JoninKotaiService.junWoKaku(kotai: Kotai, run: Run, index: number, made: number)
	local keika = os.clock() - run.startedAt
	local hit = run.entry.def.Hits[index]
	if kotai.run ~= run or kotai.dying or not hit or keika >= made then
		return
	end
	local times = Kata.hitTimesOf(run.timeline)[index] or {}
	local susunda = if run.dosa then run.dosa.moved else 0
	local parts = JoninKotaiService.egakuHani(kotai, run, hit, times, run.look, run.allowed, made - keika, susunda)
	local jun = run.jun or {}
	run.jun = jun
	if not jun[index] then
		JoninKotaiService.ougiWoKiroku(kotai.id, run.id, "Yocho", { ban = index, byo = keika, made = made })
	end
	jun[index] = { made = made, parts = parts }
	table.move(parts, 1, #parts, #run.areas + 1, run.areas)
end

-- 予備動作の明けに薄くする範囲（YochoNokoru の型）。順に出る予兆は、これから当たる所を知らせるので薄くしない（#693）
function JoninKotaiService.usukuHani(run: Run): { BasePart }
	local jun = run.jun
	if not jun then
		return run.areas
	end
	local nozoku: { [BasePart]: boolean } = {}
	for _, item in jun do
		for _, part in item.parts do
			nozoku[part] = true
		end
	end
	local list: { BasePart } = {}
	for _, part in run.areas do
		if not nozoku[part] then
			table.insert(list, part)
		end
	end
	return list
end

-- 代償（型の Daisho。#693）を払う。判定の終わり（無双の無敵が解ける時）に startRun の予約から呼ぶ。最大体力の wariai の割合を失い、
-- 1 は残す。途中でやめた型と、倒れた将は払わない
function JoninKotaiService.daishoWoHarau(kotai: Kotai, run: Run, wariai: number)
	local jonin = JoninService.get(kotai.id)
	if run.yameta or kotai.dying or kotaiOf[kotai.id] ~= kotai or StageService.getPhase() ~= "Battle" then
		return
	end
	if not jonin or Jonin.isDefeated(jonin) then
		return
	end
	-- 無双の理由の無敵は今ちょうど切れる時刻。残っていると体力の減りが捨てられるので、先に外す（続けて別の型を出していれば触らない。
	-- 倒せない強敵などほかの理由の無敵は残し、その間は減らない）
	if run.musou and (kotai.run == run or kotai.run == nil) then
		JoninService.setMuteki(kotai.id, "Musou", nil)
	end
	local mae = jonin.health
	local ato = require(ReplicatedStorage.Shared.KataOugi).daishoNoAto(mae, jonin.stats.MaxHealth, wariai)
	JoninService.setHealth(kotai.id, ato, nil, "Sonota:Daisho")
	-- 頭の上の体力バーも、次の判断を待たずに減らす
	syncHealth(kotai, jonin)
	JoninKotaiService.ougiWoKiroku(kotai.id, run.id, "Daisho", {
		byo = os.clock() - run.startedAt,
		mae = mae,
		ato = jonin.health,
		max = jonin.stats.MaxHealth,
		muteki = JoninService.mutekiRiyuOf(kotai.id),
	})
end

-- 奥義の共通の仕組み（#693）の出来事を残す（窓口の DumpKataOugi）。数は 0.01 で丸める
JoninKotaiService.ougiKiroku = {} :: { { [string]: any } }
function JoninKotaiService.ougiWoKiroku(id: string, kataId: string, koto: string, atai: { [string]: any }?)
	local item: { [string]: any } = { t = workspace.DistributedGameTime, id = id, kata = kataId, koto = koto }
	for kagi, value in atai or {} do
		item[kagi] = value
	end
	for kagi, value in item do
		if type(value) == "number" then
			item[kagi] = math.round(value * 100) / 100
		end
	end
	table.insert(JoninKotaiService.ougiKiroku, item)
	if #JoninKotaiService.ougiKiroku > 60 then
		table.remove(JoninKotaiService.ougiKiroku, 1)
	end
end

-- 予備動作の足元の範囲を、個体の位置を軸に、向き from から to へ水平に回す（追従で向き直ったとき）
local function turnAreas(kotai: Kotai, run: Run, from: Vector3, to: Vector3)
	local position = kotai.root.Position
	local pivot = Vector3.new(position.X, run.groundY, position.Z)
	local before = CFrame.lookAt(pivot, pivot + from)
	local after = CFrame.lookAt(pivot, pivot + to)
	for _, area in run.areas do
		if area.Parent then
			area.CFrame = after * before:ToObjectSpace(area.CFrame)
		end
	end
end

-- 手裏剣を投げる型なら、クライアントが手元から描けるよう、投げる時刻・向き・届く長さ・速さを個体の Attribute に書く（#108）。
-- 飛ぶ物の見た目（判定の Mitame。手裏剣か狐火の玉か音の波）と直線の幅（#488）と、続けて投げる数と間隔も書く（#293。イズナの管狐の弾は 0.3 秒おきに 3 発。
-- 時刻は初発だけを書き、クライアントが残りの発の時刻を並べる）。向きと届く長さは投げる時に読まれるので、予備動作の前半に狙いを
-- 追う型（Tsuibi）は、狙いが変わるたびに mukiDake で向きと届く長さだけを書き直す（startRun の onAim）
local function kataNageWo(kotai: Kotai, run: Run, mukiDake: boolean?)
	local list = ShurikenMitame.nageOf(run.timeline)
	local nage = list[1]
	if not nage then
		return
	end
	local position = kotai.root.Position
	local look: Vector3 = HitShape.rotate({ position = position, look = run.look }, nage.yaw).look
	local muki = Vector3.new(look.X, 0, look.Z).Unit
	local model = kotai.model
	model:SetAttribute(ShurikenMitame.KATA_NAGE_MUKI, muki)
	model:SetAttribute(
		ShurikenMitame.KATA_NAGE_NAGASA,
		Kata.todokuNagasaOf(run.entry.def, position.X, position.Z, muki.X, muki.Z, nage.length, mitooshiOf(kotai.gun))
	)
	if mukiDake then
		return
	end
	model:SetAttribute(ShurikenMitame.KATA_NAGE_HAYASA, nage.speed)
	model:SetAttribute(ShurikenMitame.KATA_NAGE_MITAME, nage.mitame)
	model:SetAttribute(ShurikenMitame.KATA_NAGE_HABA, nage.haba)
	model:SetAttribute(ShurikenMitame.KATA_NAGE_JI, nage.ji)
	run.nageKazu, run.nageMa = ShurikenMitame.renshaOf(list)
	model:SetAttribute(ShurikenMitame.KATA_NAGE_KAZU, run.nageKazu)
	model:SetAttribute(ShurikenMitame.KATA_NAGE_MA, run.nageMa)
	run.nageAt = workspace:GetServerTimeNow() + nage.at
	model:SetAttribute(ShurikenMitame.KATA_NAGE_AT, run.nageAt)
end

-- 分銅か目の光か体の大きさか空の色の変わる型か、人物の型の見た目（Enshutsu。#194 の本人の依頼 2026-11-24）のある型なら、
-- クライアントが描けるよう、型 ID・攻撃の速さ・型を出し始めたサーバーの時刻を個体の Attribute に書く（#108）
local function kusariWo(
	kotai: Kotai,
	entry: Kata.Entry,
	attackSpeed: number,
	timeline: ActionState.Timeline,
	furi: boolean?
)
	-- 分身の出る型（Bunshin。#293）は、型 ID と、分身の出る間（判定の出ている間）のサーバーの時刻を個体の Attribute に書く。
	-- 描くのはクライアントの BunshinController。単騎の見た目だけの型（判定なし）では出さない。分銅の型の Attribute（Kusari.AT）は
	-- 待機の姿などほかの見た目も読むので、使い回さない
	if entry.def.Bunshin and not furi then
		local Bunshin = require(ReplicatedStorage.Shared.Bunshin)
		local kara, made = Bunshin.aidaOf(timeline)
		local ima = workspace:GetServerTimeNow()
		kotai.model:SetAttribute(Bunshin.KATA, entry.id)
		kotai.model:SetAttribute(Bunshin.KARA, ima + kara)
		kotai.model:SetAttribute(Bunshin.MADE, ima + made)
	end
	-- 単騎の見た目だけの型（判定なし）では、空の色を替えず、人物の型の見た目（画面の色と当たりの見た目を含む）も出さない
	if furi and (entry.def.Omagatoki or entry.def.Enshutsu) then
		return
	end
	-- 敵将の技を派手にする共通の層（#506）のある人物の型は、人物ごとの見た目が無くても書く（弾・分身・狙撃で当てる型にも層を
	-- 足す。描くのはクライアントの KataEnshutsuController。単騎の見た目だけの型は上で返している）
	if
		not entry.def.Kusari
		and not entry.def.Hitomi
		and not entry.def.Kyojin
		and not entry.def.Omagatoki
		and not entry.def.Settchi
		and not entry.def.Enshutsu
		and require(ReplicatedStorage.Shared.KataHade).jinbutsuOf(entry.id) == nil
	then
		return
	end
	local model = kotai.model
	model:SetAttribute(Kusari.KATA, entry.id)
	model:SetAttribute(Kusari.BAI, attackSpeed)
	model:SetAttribute(Kusari.AT, workspace:GetServerTimeNow())
end

-- 型 run の横へかわす移動を始める（#194 の PM判断 2026-11-20 13:45。狐白の変わり身の候補「短く見える横への回避・位置取り」。
-- 計算は Kawarimi.luau、値は型の Kawashi）。look は型を出し始めたときの向き（相手の方向）で、体の向きは変えない。
-- 左と右へ動ける距離を、踏み込みと同じ光線で測る（FumikomiDosa.reach。個体の衝突のグループでぶつかる壁・門の壁と閉じた扉・
-- 道の障壁の柵と岩・その軍を止める落石の岩の手前、足元に床が無い所の手前、道の障壁の通れる範囲の中まで）。左が Saitei 以上なら左、
-- 短ければ右、右も短ければ動かない（その場で回るだけ）。動かすのは踏み込みと同じ FumikomiDosa（HumanoidRootPart の CFrame を
-- フレームごとにずらす。打ち切った距離で止まり、型をやめた・のけぞった・倒れたら止まる）。相手の体の手前では止めない
-- （横へ動くので食い込まない）。判定・無敵・予兆は足さない
local function kawashiWoHajimeru(kotai: Kotai, run: Run, params: Config.KawashiDef, look: Vector3)
	local plan = Kawarimi.planOf(params)
	local kyori = Fumikomi.total(plan)
	local group = CollisionGroups.kotaiGroupOf(kotai.gun)
	local passable = JoninKotaiService.toreruOf(kotai)
	local function mukiOf(gawa: Kawarimi.Gawa): Vector3?
		local x, z = Kawarimi.mukiOf(look.X, look.Z, gawa)
		return if x and z then Vector3.new(x, 0, z) else nil
	end
	local function todokuOf(muki: Vector3?): number
		if not muki then
			return 0
		end
		local todoku =
			FumikomiDosa.reach(kotai.root, muki, kyori, kotai.radius, kotai.body.standHeight, group, passable)
		return todoku
	end
	local hidariMuki, migiMuki = mukiOf("Hidari"), mukiOf("Migi")
	local hidari, migi = todokuOf(hidariMuki), todokuOf(migiMuki)
	local gawa = Kawarimi.erabu(hidari, migi, params.Saitei)
	local record: KawashiRecord = { kata = run.id, hidari = hidari, migi = migi, gawa = gawa, dosa = nil }
	kotai.lastKawashi = record
	local muki = if gawa == "Hidari" then hidariMuki elseif gawa == "Migi" then migiMuki else nil
	if not muki then
		return
	end
	local dosa = FumikomiDosa.start({
		root = kotai.root,
		radius = kotai.radius,
		standHeight = kotai.body.standHeight,
		group = group,
		look = muki,
		mukanai = true,
		startedAt = run.startedAt,
		plan = plan,
		aite = nil,
		tsuibi = 0,
		tsuibiSokudo = 0,
		lockAt = 0,
		passable = passable,
		alive = function(): boolean
			return kotai.run == run and not kotai.dying and kotaiOf[kotai.id] == kotai
		end,
	})
	run.kawashi = dosa
	record.dosa = dosa
end

-- 型 entry を出す。狙う相手の位置 targetPosition の方を向いて止まり、予備動作の間は足元に判定の範囲を描いて体を光らせる。
-- 判定の時刻ごとに相手 aite へ判定を当て、後隙が明けたら次の型を選べる時刻を決める。
-- 踏み込みか追従のある型は、狙う相手 aiteRef（の体）の方へ踏み込み、予備動作の前半だけ向き直る（#99。相手の体へ食い込む手前で止める）。
-- kyotenId を渡すと拠点を攻撃する型にし、判定の時刻ごとに拠点の耐久も減らす（#134）
local function startRun(
	kotai: Kotai,
	jonin: Jonin.Jonin,
	entry: Kata.Entry,
	targetPosition: Vector3,
	aite: Aite,
	now: number,
	aiteRef: Instance?,
	kyotenId: string?
)
	cancelRun(kotai, now)
	Kamae.yameru(kotai, now)
	kotai.hangeki = nil
	Hanno.stopWalking(kotai.body)
	faceToward(kotai, targetPosition)
	local timeline, utsushi = JoninKotaiService.kataTimelineOf(kotai, jonin, entry)
	local duration = ActionState.duration(timeline)
	local yobiDosa = timeline.Startup
	local origin = Hitbox.originOf(kotai.root)
	local look: Vector3 = origin.look
	-- 型の速さの写し（#426）があれば、踏み込む距離は同じで区間だけが縮み、向き直りはその分だけ速くなる
	local plan, lockAt, tsuibiBai = Kata.fumikomiOf(entry.def, timeline, nil, utsushi)
	local run: Run = {
		id = entry.id,
		look = look,
		marks = {},
		areas = {},
		track = nil,
		entry = entry,
		timeline = timeline,
		startedAt = os.clock(),
		groundY = kotai.root.Position.Y - kotai.body.standHeight,
		namiByo = Kata.namiByoOf(entry.def, jonin.stats.AttackSpeed),
		plan = plan,
		allowed = 0,
		dosa = nil,
		drawn = false,
		kyoten = kyotenId,
		aite = aite,
		aiteRef = aiteRef,
		-- 明示的に耐える型と、踏ん張る間に出し始めた型は、判定の終わりまで踏ん張る（#99 の PM判断 2026-10-30）。衝撃波の型は
		-- 輪が外周に着くまで（Kata.hanteiOwariOf。#451）
		taeruMade = Hirumi.kataTaeruMade(
			Hanno.hirumiJotaiOf(kotai.body),
			os.clock(),
			entry.def.Taeru == true,
			Kata.hanteiOwariOf(entry.def, timeline, jonin.stats.AttackSpeed)
		),
	}
	kotai.run = run
	if entry.def.Machi then
		kotai.machi[entry.id] = os.clock() + (Kata.machiByoOf(entry.def, kotai.id) or 0)
	end
	-- 無双は判定の終わりまで無敵で、飛ばされない。後隙は反撃の機会なので無敵にしない
	if entry.def.MusouHatsudo then
		run.musou = true
		JoninService.setMuteki(kotai.id, "Musou", run.taeruMade)
		-- 大技の予兆の開始を残す（#202 の計測用。動きは変えない）
		require(ReplicatedStorage.Shared.YochoRireki).kaku(JoninKotaiService.yochoRireki, {
			jonin = kotai.id,
			gun = kotai.gun,
			kata = entry.id,
			at = workspace:GetServerTimeNow(),
			nagasa = timeline.Startup,
			active = timeline.Active,
			x = kotai.root.Position.X,
			z = kotai.root.Position.Z,
		})
	end
	-- 見た目やモーションの用意で失敗しても型の最中のまま残らないよう、終わりは先に予約する
	task.delay(duration, finishRun, kotai, run)
	-- 代償（#693）は、判定の終わりに払う
	if entry.def.Daisho then
		local owari = Kata.hanteiOwariOf(entry.def, timeline, jonin.stats.AttackSpeed)
		task.delay(owari, JoninKotaiService.daishoWoHarau, kotai, run, entry.def.Daisho)
	end
	-- 踏み込みと、予備動作の前半の追従（#99）
	local tsuibi = entry.def.Tsuibi or 0
	if #plan > 0 or (tsuibi > 0 and lockAt > 0) then
		local flatLook = Vector3.new(look.X, 0, look.Z)
		local target = if aiteRef then aiteRootOf(aiteRef) else nil
		local dosa = FumikomiDosa.start({
			root = kotai.root,
			radius = kotai.radius,
			standHeight = kotai.body.standHeight,
			group = CollisionGroups.kotaiGroupOf(kotai.gun),
			look = if flatLook.Magnitude > 1e-6 then flatLook.Unit else Vector3.new(0, 0, -1),
			startedAt = run.startedAt,
			plan = plan,
			aite = target,
			tsuibi = tsuibi,
			tsuibiSokudo = Config.Kata.TsuibiSokudo * tsuibiBai,
			lockAt = lockAt,
			passable = JoninKotaiService.toreruOf(kotai),
			alive = function(): boolean
				return kotai.run == run and not kotai.dying and kotaiOf[kotai.id] == kotai
			end,
			onAim = function(newLook: Vector3, allowed: number?)
				if kotai.run ~= run or not run.drawn then
					return
				end
				local previous = run.look
				run.look = newLook
				if allowed ~= nil and math.abs(allowed - run.allowed) > 1e-3 then
					run.allowed = allowed
					drawAreas(kotai, run, newLook, allowed)
				elseif previous ~= newLook then
					turnAreas(kotai, run, previous, newLook)
				end
				-- 狙いを追う間に向きが変わったら、飛ぶ物の向きと届く長さも判定の直線に合わせて書き直す（#293）
				if previous ~= newLook and run.nageAt then
					kataNageWo(kotai, run, true)
				end
			end,
		})
		run.dosa = dosa
		run.look = dosa.look
		run.allowed = dosa.allowed
		kotai.lastFumikomi = { kata = entry.id, dosa = dosa }
	end
	-- 横へかわす型（#194 の狐白の変わり身の候補だけ）。向きはそのままで、体の左（短ければ右）へずらす
	local kawashi = entry.def.Kawashi
	if kawashi then
		kawashiWoHajimeru(kotai, run, kawashi, look)
	end
	-- 狙撃の型（#409。孫市の一発必中）は、予備動作の間 TobidoguService が相手まで射線の帯を出し、予備動作の終わりに撃つ
	-- （段の表の狙撃と同じ行と撃ち方）。このファイルはローカル変数の数が上限に近いので、require をその場に書く
	local sogeki = entry.def.Sogeki
	if sogeki then
		require(script.Parent.TobidoguService).kataSogekiNerau(
			kotai.id,
			entry.id,
			aiteRef,
			sogeki,
			yobiDosa,
			kotai.root
		)
	end
	-- 祝詞の型（#410。弁天）は、型の間、周りの同じ軍の鉄砲隊の頭の上へ光の粒を昇らせる（見た目だけ）
	local norito = entry.def.Norito
	if norito then
		local position = kotai.root.Position
		require(script.Parent.TobidoguService).hagemasu(kotai.gun, position.X, position.Z, norito, duration)
	end
	-- 影分身の型（#411。凪紗）は予備動作の終わりに見た目だけの写しを並べ、置く当たりの型（#413。久遠の猫の目・鬼火）は相手の
	-- 近くの地面に印を出してから当てる。どちらも予備動作の秒（攻撃の速さで割った後）を渡し、別のサービスが出す
	if entry.def.Kagebunshin then
		require(script.Parent.KagebunshinService).dasu(kotai.id, kotai.model, entry.id, yobiDosa)
	end
	if entry.def.Oki then
		-- 続けて置く当たり（Ashimoto。#693）は、置く時刻を判定と同じ写しで縮めて渡す（ほかの種類は空で、読まない）
		local okuTimes =
			require(ReplicatedStorage.Shared.KataOki).okuTimesOf(entry.def, jonin.stats.AttackSpeed, utsushi)
		require(script.Parent.KataOkiService).hajimeru(kotai.id, entry.id, aiteRef, yobiDosa, okuTimes)
	end
	-- 予備動作の見た目。判定ごとに足元へ範囲を描き、体を光らせる
	drawAreas(kotai, run, run.look, run.allowed)
	run.drawn = true
	JoninKotaiService.yochoJunWoHajimeru(kotai, run)
	if entry.def.YochoNokoru then
		task.delay(yobiDosa, function()
			if kotai.run == run then
				Vfx.areaUsuku(JoninKotaiService.usukuHani(run))
			end
		end)
	end
	-- 瞳術は目の光を見せるので体を光らせない（KusariController）。予備動作の無い型（#194 の狐白の変わり身の候補だけ）も光らせない
	if not entry.def.Hitomi and yobiDosa > 0 then
		table.insert(run.marks, Vfx.glow(kotai.model, GLOW_COLORS[kotai.gun], yobiDosa))
	end
	kotai.model:SetAttribute(KATA_HANTEI_ATTRIBUTE, workspace:GetServerTimeNow() + timeline.Startup)
	kotai.model:SetAttribute(KATA_OWARI_ATTRIBUTE, workspace:GetServerTimeNow() + duration)
	kataNageWo(kotai, run)
	kusariWo(kotai, entry, jonin.stats.AttackSpeed, timeline)
	if entry.def.MusouHatsudo then
		SoundPlayer.playMusouHatsudo(kotai.root)
	end
	run.track = playMotion(kotai, entry.id, duration, timeline)
	-- 人物ごとの動きのある型（#194。伊賀2 の咲耶・狐白・岩爺の型）は、公開したクリップを流さず（playMotion は何も流さない）、
	-- 動きの名前と始めた時刻を個体に書いて、全員の画面の UgokiController が骨に書く。秒・予兆・当たりは変えない
	JoninKotaiService.ugokiWo(
		kotai.model,
		kotai.id,
		entry.id,
		timeline.Startup,
		if entry.def.Tosoku then nil else jonin.stats.AttackSpeed
	)
	local furiTimes = KataOto.furiTimesOf(entry.def, KogekiYotei.timesOf(timeline), timeline.Startup)
	for index, at in furiTimes do
		task.delay(at, swing, kotai, run, index == #furiTimes)
	end
	local scheduledHits = ActionState.hits(timeline)
	if entry.def.Settchi and scheduledHits[1] then
		task.delay(scheduledHits[1].at, tatakiOto, kotai, run)
	end
	for _, scheduled in scheduledHits do
		task.delay(scheduled.at, fireHit, kotai, run, scheduled.hit, aite)
	end
	kataStartedEvent:Fire(kotai.id, entry.id)
	JoninKotaiService.mikataKamaeWoHiku(kotai, entry, timeline, now)
end

-- 続きを出すのは、次の型を選ぶときと同じ条件を満たすときだけ。部隊が撤退か突破で動いていない、相手が戦う相手の一覧にまだいて
-- （下忍は倒れたら抜ける）、間に壁と岩が無い。AI を止めている間は UseKata で出した型の続きだけが通る（止めると型は消える）。
-- 体力で出す型（#693）の番なら、続きを出さずに譲る
tsugiWoDasu = function(kotai: Kotai, run: Run): boolean
	local aite, aiteRef = run.aite, run.aiteRef
	local target = if aiteRef then aiteRootOf(aiteRef) else nil
	if run.furi or not run.entry.def.Tsugi or not aite or not target or isTettai(kotai.id) then
		return false
	end
	local itsu = false
	for _, candidate in aite.list() do
		if candidate.ref == aiteRef then
			itsu = true
			break
		end
	end
	if not itsu then
		return false
	end
	local now = os.clock()
	local jonin = JoninService.get(kotai.id)
	if
		not jonin
		or Jonin.isDefeated(jonin)
		or kotai.dying
		or kotaiOf[kotai.id] ~= kotai
		or Hanno.busy(kotai.body, now)
		or JoninService.isAtozusari(kotai.id)
		or StageService.getPhase() ~= "Battle"
		or JoninKotaiService.tairyokuBanOf(kotai) ~= nil
	then
		return false
	end
	local here, at = kotai.root.Position, target.Position
	if not mitooshiOf(kotai.gun)(here.X, here.Z, at.X, at.Z) then
		return false
	end
	local entry = Kata.tsugiOf(run.entry.def, Vector3.new(at.X - here.X, 0, at.Z - here.Z).Magnitude)
	if not entry then
		return false
	end
	startRun(kotai, jonin, entry, at, aite, now, aiteRef)
	return true
end

-- 単騎でデータの上で戦う間の、見た目だけの型を出す（#102・#181）。相手の位置 aitePosition の方を向いて、型のモーションと
-- 振る音だけを出す（投げる型は手裏剣の見た目も飛ばす。判定・予備動作の範囲・体の光・踏み込みは出さない。損害はデータの計算が数える）。型の最中と同じく、
-- 終わるまで動かず、攻撃を受けて飛んだらやめる（cancelRun）。出せる型が無ければ出さない。
-- kosenKyori を渡すと、部隊の交戦で上忍どうしが戦う間の型にする（#102 の PM判断 2026-11-12 22:54）。相手までの水平の距離
-- kosenKyori が間合いに入っている近くで振る型（KosenFuri.kohoOf）だけを選び、型の待ち・判定と終わりの時刻の Attribute
-- （顔・接地の見た目）・投げる手裏剣・分銅・接地音を出さず、モーションと振る音だけにする。相手の方へ向けず、歩く先も書かない
-- （体の向きと位置を見た目のために書かない。#102 の PM判断 2026-11-13 09:42）。出したら true
local function startFuri(kotai: Kotai, jonin: Jonin.Jonin, aitePosition: Vector3, kosenKyori: number?): boolean
	local list = Kata.musouNashi(Kata.listOf(jonin.shuryo, nil, kotai.id))
	-- 単騎は間合いを問わず、重みで1つ選ぶ
	local kataId = Kata.choose(
		if kosenKyori then KosenFuri.kohoOf(list) else list,
		kosenKyori or 0,
		if kosenKyori then kosenRandom:NextNumber() else random:NextNumber(),
		kotai.machi,
		os.clock()
	)
	local entry = if kataId then Kata.get(kataId) else nil
	if not entry then
		return false
	end
	local kosen = kosenKyori ~= nil
	if entry.def.Machi and not kosen then
		kotai.machi[entry.id] = os.clock() + (Kata.machiByoOf(entry.def, kotai.id) or 0)
	end
	if not kosen then
		Hanno.stopWalking(kotai.body)
		faceToward(kotai, aitePosition)
	end
	local timeline = JoninKotaiService.kataTimelineOf(kotai, jonin, entry)
	local duration = ActionState.duration(timeline)
	local run: Run = {
		id = entry.id,
		look = kotai.root.CFrame.LookVector,
		marks = {},
		areas = {},
		track = nil,
		entry = entry,
		timeline = timeline,
		startedAt = os.clock(),
		groundY = kotai.root.Position.Y - kotai.body.standHeight,
		plan = {},
		allowed = 0,
		dosa = nil,
		drawn = true,
		furi = true,
		kosen = if kosen then true else nil,
	}
	kotai.run = run
	task.delay(duration, finishRun, kotai, run)
	if not kosen then
		kotai.model:SetAttribute(KATA_HANTEI_ATTRIBUTE, workspace:GetServerTimeNow() + timeline.Startup)
		kotai.model:SetAttribute(KATA_OWARI_ATTRIBUTE, workspace:GetServerTimeNow() + duration)
		kataNageWo(kotai, run)
		kusariWo(kotai, entry, jonin.stats.AttackSpeed, timeline, true)
	end
	run.track = playMotion(kotai, entry.id, duration, timeline)
	JoninKotaiService.ugokiWo(
		kotai.model,
		kotai.id,
		entry.id,
		timeline.Startup,
		if entry.def.Tosoku then nil else jonin.stats.AttackSpeed
	)
	local times = KogekiYotei.timesOf(timeline)
	for _, at in times do
		task.delay(at, swing, kotai, run)
	end
	-- 見た目だけの型でも棍棒は地面へ届くので接地音を鳴らす（#138）
	if entry.def.Settchi and not kosen then
		task.delay(times[1], tatakiOto, kotai, run)
	end
	return true
end

-- 部隊の交戦で上忍同士の戦いの相手になっている上忍の個体（#102 の PM判断 2026-11-12 22:54）。切り替えが無効か、相手がいないか、
-- 相手の個体が出ていないか倒れていれば nil
local function kosenFuriAiteOf(kotai: Kotai): Kotai?
	local aiteId = JoninService.joninAiteOf(kotai.id)
	local aite = if aiteId then kotaiOf[aiteId] else nil
	if not aite or not KosenFuri.aiteAri(kosenFuriEnabled, aiteId, not aite.dying) then
		return nil
	end
	return aite
end

-- 部隊の交戦で上忍どうしが戦う間の個体の見た目（#102 の PM判断 2026-11-12 22:54。決まりは KosenFuri.luau）。狙う相手も単騎の
-- 相手も拠点の攻撃も無く、戻る位置で立ち止まっている個体だけが呼ぶ（歩かせない・位置を変えない・向きを変えない）。相手の上忍の
-- 個体が今の体の向きの正面（KosenFuri.shomenKa）にいて、見た目の間が明けていて今までの型の間合いに入っていれば、近くで振る型を
-- 1 つ見た目だけ出す。正面か間合いの外なら何もしない（相手の方へ向き直さない。体の向きは敵のガードの正面の判定が読むので、
-- 見た目のために書かない。#102 の PM判断 2026-11-13 09:42）。AI を止めている間は出さない。ここから書くのは kotai.run・
-- kotai.kosenFuriAt・kosenRandom・モーションと振る音だけ
local function kosenFuriWoSusumeru(kotai: Kotai, jonin: Jonin.Jonin, now: number)
	local aite = if aiEnabled then kosenFuriAiteOf(kotai) else nil
	if not aite then
		-- 相手が消えたら、出している見た目だけの型をやめる
		cancelRun(kotai, now)
		kotai.kosenFuriAt = nil
		return
	end
	if kotai.run then
		-- 型の最中は動かない
		return
	end
	local position, aitePosition = kotai.root.Position, aite.root.Position
	local at = kotai.kosenFuriAt
	if not at then
		at = KosenFuri.hajimeOf(now, kosenRandom:NextNumber())
		kotai.kosenFuriAt = at
	end
	local dx, dz = aitePosition.X - position.X, aitePosition.Z - position.Z
	local look = kotai.root.CFrame.LookVector
	if KosenFuri.furuKa(now, at, KosenFuri.shomenKa(look.X, look.Z, dx, dz)) then
		startFuri(kotai, jonin, aitePosition, math.sqrt(dx * dx + dz * dz))
	end
end

-- 単騎でデータの上で戦う間（#102・#181。型で狙う相手がいない間）の個体。データの相手の位置 aite から GeninKotai 節の Spread の
-- 手前まで歩いて近づき（間に道の障壁があるか、その先へ進めなければ近づかない）、着いたら相手の方を向いて、型を選べる時刻ごとに
-- 見た目だけの型を出す。AI を止めている間は、その場で相手の方を向くだけにする
local function tankiSen(kotai: Kotai, jonin: Jonin.Jonin, aite: Jonin.Point, now: number)
	local position = kotai.root.Position
	local aitePosition = Vector3.new(aite.x, position.Y, aite.z)
	if aiEnabled then
		local here: Kata.Point = { x = position.X, z = position.Z }
		local goal = Tanki.chikazukuIchi(here, aite, Config.GeninKotai.Spread)
		if goal and MichiShohekiService.mitooshi(here.x, here.z, aite.x, aite.z) then
			local gx, gz = MichiShohekiService.clamp(goal.x, goal.z)
			local x, z = MichiShohekiService.nextPoint(here.x, here.z, gx, gz, kotai.gun)
			-- 着いたか、その先へ進めなければ（通れる範囲の縁・自分の軍を止める落石の岩）、その場で振る
			if Kata.distance(here, { x = x, z = z }) > STOP_TOLERANCE then
				kotai.humanoid:MoveTo(Vector3.new(x, position.Y, z))
				return
			end
		end
		Hanno.stopWalking(kotai.body)
		if now >= kotai.nextKataAt then
			startFuri(kotai, jonin, aitePosition)
			return
		end
	else
		Hanno.stopWalking(kotai.body)
	end
	faceToward(kotai, aitePosition, TURN_THRESHOLD)
end

-- 近方の将の拠点の攻撃（#134 の PM判断 2026-10-24 朝。決まりは KyotenKogeki）。拠点 kyotenId の中心 center から Config.luau の
-- Kyoten 節の JoninKogeki の Maai の手前へ寄り（KyotenKogeki.yoru）、着いたか近づけなくなったら構えて、型を選べる時刻ごとに
-- 間合いを問わず重みで選んだ型を中心へ出す（判定の時刻ごとに耐久を減らす。範囲に入った相手 aite にもふだんどおり当たる）。
-- 構えている間だけ KyotenService.setJoninKogeki で知らせ、その拠点の時間に比例した減りに数えさせない（寄っている間は数える）
local function kyotenSen(
	kotai: Kotai,
	jonin: Jonin.Jonin,
	aite: Aite,
	kyotenId: string,
	center: Kata.Point,
	now: number
)
	local position = kotai.root.Position
	local here: Kata.Point = { x = position.X, z = position.Z }
	local before = kotai.kyotenKogeki
	local yori = if before and before.kyoten == kyotenId then before.yori else nil
	local goal, kamae, nextYori = KyotenKogeki.yoru(here, center, yori, now)
	kotai.kyotenKogeki = { kyoten = kyotenId, yori = nextYori, kamae = kamae }
	KyotenService.setJoninKogeki(kotai.id, if kamae then kyotenId else nil)
	local centerPosition = Vector3.new(center.x, position.Y, center.z)
	if not kamae then
		-- 道の障壁と、自分の軍を止める落石の岩を回り込んで寄る
		local gx, gz = MichiShohekiService.clamp(goal.x, goal.z)
		local x, z = MichiShohekiService.nextPoint(here.x, here.z, gx, gz, kotai.gun)
		kotai.humanoid:MoveTo(Vector3.new(x, position.Y, z))
		return
	end
	Hanno.stopWalking(kotai.body)
	if now >= kotai.nextKataAt then
		-- 拠点は動かないので、型の間合いで選び分けず、重みで1つ選ぶ（首領は拠点を攻撃しないので、上忍の型だけ）
		local kataId =
			Kata.choose(Kata.musouNashi(Kata.listOf(false, nil, kotai.id)), 0, random:NextNumber(), kotai.machi, now)
		local entry = if kataId then Kata.get(kataId) else nil
		if entry then
			startRun(kotai, jonin, entry, centerPosition, aite, now, nil, kyotenId)
			return
		end
	end
	faceToward(kotai, centerPosition, TURN_THRESHOLD)
end

-- 伏兵の奇襲のきっかけの隙の間の個体（#113。決まりは冒頭）。型と拠点の攻撃をやめ、狙う相手を持たずに、伏兵部隊の位置 jotai.fukuheiIchi の
-- 方を向いたまま、離れる向きへ AtozusariSpeed で後ずさる。一歩先を通れなければ（JoninService.atozusariKotai）、その場で止まる
local function atozusaru(kotai: Kotai, jotai: Atozusari.Jotai, now: number)
	cancelRun(kotai, now)
	yameKyotenKogeki(kotai)
	setTarget(kotai, nil)
	if not kotai.atozusari then
		kotai.atozusari = true
		kotai.humanoid.AutoRotate = false
		kotai.humanoid.WalkSpeed = Config.Fukuhei.AtozusariSpeed
	end
	local position = kotai.root.Position
	local here: Kata.Point = { x = position.X, z = position.Z }
	local dt = if kotai.atozusariAt then now - kotai.atozusariAt else 0
	local mae = kotai.atozusariIchi
	kotai.atozusariAt = now
	kotai.atozusariIchi = here
	-- 後ずさった距離は、実際に動いた分で数える（前に見た位置から。数えた後の残りの距離で歩く先を決める）
	local susumeru = JoninService.atozusariKotai(kotai.id, mae, here, dt)
	local goal = Atozusari.mokuhyoOf(JoninService.atozusariOf(kotai.id) or jotai, here)
	if goal and susumeru then
		kotai.humanoid:MoveTo(Vector3.new(goal.x, position.Y, goal.z))
	else
		Hanno.stopWalking(kotai.body)
	end
	local fukuhei = jotai.fukuheiIchi
	faceToward(kotai, Vector3.new(fukuhei.x, position.Y, fukuhei.z), TURN_THRESHOLD)
end

-- 隙が終わった個体の歩く速さと AutoRotate を戻す（#113）
local function yameAtozusari(kotai: Kotai, jonin: Jonin.Jonin)
	if not kotai.atozusari then
		return
	end
	kotai.atozusari = nil
	kotai.atozusariAt = nil
	kotai.atozusariIchi = nil
	kotai.humanoid.AutoRotate = true
	kotai.humanoid.WalkSpeed = jonin.stats.WalkSpeed
	Hanno.stopWalking(kotai.body)
end

-- 相手 aite と戦う。狙う相手を選んで間合いまで近づき、型を選べる時刻なら型を出す。狙える相手がいなければ false を返す
-- はめの見張りの出来事を残す（#108）
local function hamariWoKiroku(kotai: Kotai, kind: string, jotai: Hamari.Jotai, now: number, tsumi: number?)
	local machiAt = kotai.hamariMachi
	table.insert(hamariKiroku, {
		at = math.round(now * 100) / 100,
		id = kotai.id,
		kind = kind,
		tsumi = math.round((tsumi or jotai.tsumi) * 100) / 100,
		jiyu = math.round(jotai.jiyu * 100) / 100,
		guard = Hamari.guardKazu(tekiGuardByo.hamari or Config.TekiGuard.Hamari, jotai, now),
		machi = if machiAt then math.max(0, math.round((machiAt - now) * 100) / 100) else 0,
	})
	if #hamariKiroku > HAMARI_KIROKU_KAZU then
		table.remove(hamariKiroku, 1)
	end
end

-- はめの用意をやめる（型を出さずに合計を数え直す）。riyu は記録の理由
local function hamariWoYameru(kotai: Kotai, now: number, riyu: string)
	local jotai = kotai.hamari
	if jotai and jotai.junbi then
		hamariWoKiroku(kotai, riyu, jotai, now)
		kotai.hamari = Hamari.owari(jotai)
	end
end

-- 考える間隔ごとに、はめの見張りを進める。動けない秒を数え、合計が足りて型の待ちが明けていたら用意を始める。
-- 型を出すのは立って動けるようになった個体の fight
local function hamariWoSusumeru(kotai: Kotai, now: number)
	local params = hamariOf(kotai.id)
	local jotai = kotai.hamari
	if not params or not jotai then
		return
	end
	local busy = Hanno.busy(kotai.body, now)
	if not busy then
		kotai.hannoPlayer = false
	end
	local yosu: Hamari.Yosu = if not busy then "Jiyu" elseif kotai.hannoPlayer then "Kosoku" else "Hoka"
	local mae = jotai.tsumi
	jotai = Hamari.susumu(params, jotai, now, yosu, tekiGuardByo.hamari or Config.TekiGuard.Hamari)
	if mae >= HAMARI_KIROKU_TSUMI and jotai.tsumi == 0 then
		hamariWoKiroku(kotai, "Kaiho", jotai, now, mae)
	end
	kotai.hamari = jotai
	-- 撤退・隙の後ずさり・AI を止めている間は出さない
	if not aiEnabled or isTettai(kotai.id) or JoninService.isAtozusari(kotai.id) then
		hamariWoYameru(kotai, now, "Yameta")
		return
	end
	if jotai.junbi then
		if Hamari.kireta(params, jotai, now) then
			hamariWoYameru(kotai, now, "Kigen")
		end
		return
	end
	local hajimeru, miokuru = Hamari.hajimeru(
		params,
		jotai,
		now,
		kotai.hamariMachi,
		-- 上忍どうしの見た目だけの型は、型の最中と数えない（用意を始める時にやめる。#102）
		jissenNoKata(kotai),
		-- 敵のガードの構えの間は、防いだ数で用意を始めない。解く判断（kotai.hangeki）の後は、反撃の代わりに無双へ進む（#108 の PM判断 2026-11-04 22:45）。
		-- 反撃は次の判断まで構えたまま待つので、その判断の中で先に見ないと、下の fight がチャージの型を先に出す
		if kotai.tekiGuard and TekiGuard.hamariWoMatsu(kotai.tekiGuard, kotai.hangeki)
			then nil
			else tekiGuardByo.hamari or Config.TekiGuard.Hamari
	)
	if hajimeru then
		-- ここで型の最中なのは、上忍どうしの見た目だけの型だけ（#102）
		cancelRun(kotai, now)
		hamariWoKiroku(kotai, "Junbi", jotai, now)
		kotai.hamari = Hamari.junbi(jotai, now)
		Vfx.glow(kotai.model, GLOW_COLORS[kotai.gun], HAMARI_HIKARI_BYO)
	elseif miokuru and not jotai.miokuri then
		hamariWoKiroku(kotai, "Machi", jotai, now)
		kotai.hamari = Hamari.miokutta(jotai)
	end
end

-- はめの用意に入っていたら、のけぞり・倒れ・起き上がりの残りを待たずに今すぐ立つ。飛んでいる間は着地を待つ
local function hamariDeOkiru(kotai: Kotai, now: number)
	local jotai = kotai.hamari
	if not jotai or not jotai.junbi then
		return
	end
	local kara = Hanno.okosu(kotai.body, now)
	if kara then
		hamariWoKiroku(kotai, `Okita{kara}`, jotai, now)
	end
end

-- はめの用意の間か、用意から出した型の判定の終わりまでか（飛ばされ直さない。onDamaged）。体力で出す型（#693）も、出す番の間と、
-- 出した型の判定の終わりまで同じ。ほかの型の最中に番が来たら、その型は今までどおり止まる（止まれば、すぐ立って出す）
local function hamariYoke(kotai: Kotai, now: number): boolean
	local jotai = kotai.hamari
	if jotai and jotai.junbi then
		return true
	end
	local run = kotai.run
	if run and (run.musou or run.tairyoku) and run.taeruMade ~= nil and now < run.taeruMade then
		return true
	end
	return not jissenNoKata(kotai) and JoninKotaiService.tairyokuBanOf(kotai) ~= nil
end

-- 距離 todoku の中に気絶しているプレイヤーがいるか（candidates は狙える相手の候補。明けた後に逃げる時間を残すため、無双を待つ）
local function kizetsuNoAite(candidates: { Kata.Candidate<Instance> }, aite: Aite, todoku: number): boolean
	local kizetsuOf = aite.kizetsu
	if not kizetsuOf then
		return false
	end
	for _, candidate in candidates do
		if candidate.key:IsA("Player") and candidate.distance <= todoku and kizetsuOf(candidate.key) then
			return true
		end
	end
	return false
end

-- 普段の抽選で無双を選んでよいか。狙う相手がプレイヤーで、判定の届く所に気絶している人がいないときだけ
local function musouWoEraberu(
	kotai: Kotai,
	chosen: Instance?,
	candidates: { Kata.Candidate<Instance> },
	aite: Aite
): boolean
	local params = hamariOf(kotai.id)
	return params ~= nil
		and chosen ~= nil
		and chosen:IsA("Player")
		and not kizetsuNoAite(candidates, aite, params.Todoku)
end

-- 体力で出す型（#693。決まりは KataOugi.luau、行は Config.luau の Kata 節の TairyokuWaza）。はめの見張り（Hamari）の行が無くても
-- 働く。出す番か（tairyokuBanOf）は毎回今の体力から決めて、番の印は持たない（一気に倒れた将に様子が残らない）。覚えるのは、
-- この出撃でもう出した将だけ（tairyokuDashita）で、体が消えて出直しても、再出撃しても残る。出撃の始めに消す。
-- tairyokuKari は窓口の SetTairyokuWaza で差し替えた行（gyo が nil なら行を外す）
JoninKotaiService.tairyokuDashita = {} :: { [string]: boolean }
JoninKotaiService.tairyokuKari = {} :: { [string]: { gyo: Config.TairyokuWazaDef? } }

-- 将 id の、体力で出す型の行。持たなければ nil
function JoninKotaiService.tairyokuGyoOf(id: string): Config.TairyokuWazaDef?
	local kari = JoninKotaiService.tairyokuKari[id]
	if kari then
		return kari.gyo
	end
	local hyo = Config.Kata.TairyokuWaza
	return if hyo then hyo[id] else nil
end

-- 普段の抽選と敵のガードの反撃で選ばない型（体力で出す型）の ID。行の無い将は nil
function JoninKotaiService.tairyokuKataOf(id: string): string?
	local gyo = JoninKotaiService.tairyokuGyoOf(id)
	return if gyo then gyo.Kata else nil
end

-- 将の個体が、体力で出す型を今出す番なら、その行。割合を切っていて、まだ出しておらず、Todoku の中に見通せるプレイヤーがいる間だけ
-- （いない間は普段どおり戦い、のけぞりもする。壁と岩越しの人には出せないので、番にしない）。撤退・隙の後ずさり・AI を止めている
-- 間は出さない（はめの見張りと同じ）
function JoninKotaiService.tairyokuBanOf(kotai: Kotai): Config.TairyokuWazaDef?
	local id = kotai.id
	local gyo = JoninKotaiService.tairyokuGyoOf(id)
	local jonin = if gyo then JoninService.get(id) else nil
	if not gyo or not jonin then
		return nil
	end
	local dashita = JoninKotaiService.tairyokuDashita[id] == true
	if
		not require(ReplicatedStorage.Shared.KataOugi).dasuKa(gyo, dashita, jonin.health, jonin.stats.MaxHealth)
		or kotai.dying
		or (kotai.run ~= nil and kotai.run.tairyoku == true)
		or not aiEnabled
		or isTettai(id)
		or JoninService.isAtozusari(id)
		or not Kata.get(gyo.Kata)
	then
		return nil
	end
	local aite = aiteOf(kotai)
	local here = kotai.root.Position
	local mitooshi = mitooshiOf(kotai.gun)
	for _, target in if aite then aite.list() else {} do
		local at: Vector3 = target.position
		if
			target.ref:IsA("Player")
			and Vector3.new(at.X - here.X, 0, at.Z - here.Z).Magnitude <= gyo.Todoku
			and mitooshi(here.X, here.Z, at.X, at.Z)
		then
			return gyo
		end
	end
	return nil
end

-- 体力で出す番なら、のけぞり・倒れ・起き上がりの残りを待たずに今すぐ立つ（hamariDeOkiru と同じ。飛んでいる間は着地を待つ）
function JoninKotaiService.tairyokuDeOkiru(kotai: Kotai, now: number)
	local gyo = JoninKotaiService.tairyokuBanOf(kotai)
	local kara = if gyo then Hanno.okosu(kotai.body, now) else nil
	if gyo and kara then
		JoninKotaiService.ougiWoKiroku(kotai.id, gyo.Kata, `Okita{kara}`)
	end
end

-- 体力で出す番の個体の判断（fight から。candidates は狙える相手の候補）。型の間隔（nextKataAt）を待たずに、一番近いプレイヤーへ
-- 出す。Todoku の中に気絶しているプレイヤーがいる間は待つ（hamariWoDasu と同じ）。出すか待つなら true
function JoninKotaiService.tairyokuDeDasu(
	kotai: Kotai,
	jonin: Jonin.Jonin,
	candidates: { Kata.Candidate<Instance> },
	positionOf: { [Instance]: Vector3 },
	aite: Aite,
	now: number
): boolean
	local gyo = JoninKotaiService.tairyokuBanOf(kotai)
	local entry = if gyo then Kata.get(gyo.Kata) else nil
	if not gyo or not entry then
		return false
	end
	local chikai: Kata.Candidate<Instance>? = nil
	for _, candidate in candidates do
		if candidate.key:IsA("Player") and (not chikai or candidate.distance < chikai.distance) then
			chikai = candidate
		end
	end
	-- 追う境界の外にいるなど、狙えるプレイヤーが届く所にいなければ、普段どおり戦う
	if not chikai or chikai.distance > gyo.Todoku then
		return false
	end
	if kizetsuNoAite(candidates, aite, gyo.Todoku) then
		Hanno.stopWalking(kotai.body)
		return true
	end
	-- はめの用意が重なっていたら、続けて無双を出さないよう用意をやめる
	hamariWoYameru(kotai, now, "Yameta")
	setTarget(kotai, chikai.key)
	startRun(kotai, jonin, entry, positionOf[chikai.key], aite, now, chikai.key)
	local run = kotai.run
	if not run then
		return true
	end
	run.tairyoku = true
	run.taeruMade = run.taeruMade
		or run.startedAt + Kata.hanteiOwariOf(entry.def, run.timeline, jonin.stats.AttackSpeed)
	JoninKotaiService.ougiWoKiroku(kotai.id, entry.id, "Dashita", {
		health = jonin.health,
		max = jonin.stats.MaxHealth,
		yobi = run.timeline.Startup,
		owari = run.taeruMade - run.startedAt,
	})
	-- 「出した」と覚えるのは予備動作が明けた時。その前に見せ場で戦場が止まった・体が消えたなどでやめたら、もう一度出す
	task.delay(run.timeline.Startup, function()
		if not run.yameta then
			JoninKotaiService.tairyokuDashita[kotai.id] = true
		end
		JoninKotaiService.ougiWoKiroku(kotai.id, run.id, if run.yameta then "Yameta" else "Sumi")
	end)
	return true
end

-- はめの用意の間に立って動ける個体の判断（candidates は狙える相手の候補）。一番近いプレイヤーが Todoku の中なら型を出し、Todoku の
-- 中に気絶しているプレイヤーがいる間は待つ。プレイヤーが離れていたら用意をやめる（単騎の個体の候補に混ざる下忍の体は見ない。はめた人が
-- 離れた後に下忍へ出して待ちを使わない）。型を出すか待つなら true（次の判断へ進まない）
local function hamariWoDasu(
	kotai: Kotai,
	jonin: Jonin.Jonin,
	candidates: { Kata.Candidate<Instance> },
	positionOf: { [Instance]: Vector3 },
	aite: Aite,
	now: number
): boolean
	local params = hamariOf(kotai.id)
	local jotai = kotai.hamari
	if not params or not jotai or not jotai.junbi then
		return false
	end
	local chikai: Kata.Candidate<Instance>? = nil
	for _, candidate in candidates do
		if candidate.key:IsA("Player") and (not chikai or candidate.distance < chikai.distance) then
			chikai = candidate
		end
	end
	local kizetsu = kizetsuNoAite(candidates, aite, params.Todoku)
	local handan = Hamari.handan(params, if chikai then chikai.distance else nil, kizetsu)
	if handan == "Matsu" then
		Hanno.stopWalking(kotai.body)
		return true
	end
	local entry = Kata.get(params.Kata)
	if handan == "Todokanai" or not chikai or not entry then
		hamariWoYameru(kotai, now, "Todokanai")
		return false
	end
	hamariWoKiroku(kotai, "Dashita", jotai, now)
	kotai.hamari = Hamari.owari(jotai)
	setTarget(kotai, chikai.key)
	startRun(kotai, jonin, entry, positionOf[chikai.key], aite, now, chikai.key)
	kotai.hamariMachi = now + (Kata.machiByoOf(entry.def, kotai.id) or 0)
	return true
end

local function fight(kotai: Kotai, jonin: Jonin.Jonin, home: Kata.Point, aite: Aite, now: number): boolean
	local position = kotai.root.Position
	local here: Kata.Point = { x = position.X, z = position.Z }
	-- 持ち場に留めている将（#447。耐える段の番の間の守る将）は、持ち場から留める半径の円の中だけを追う（Kata.tomeruHaniOf。
	-- 円の外の相手へは近づかず、円の中で迎え撃つ。単騎でも同じ）
	local tomeru = JoninService.tomeruOf(kotai.id)
	local zone = if tomeru then Kata.tomeruHaniOf(tomeru, tomeru.hankei) else zoneOf(jonin, home)
	-- 持ち場で待つ間に拠点の範囲の相手も迎え撃つ上忍（配置の mochibaKyoten。伊賀3 のイズナ）は、拠点の範囲も追いかける範囲に
	-- 足し、その中の相手を距離によらず狙う（本人 2026-12-16「中の櫓台に入った時点で敵対してほしい」）
	local mochibaKyoten = if tomeru then nil else mochibaKyotenOf(kotai.id)
	local mochibaClamp = if mochibaKyoten then kyotenClampOf(mochibaKyoten) else nil
	if mochibaClamp then
		zone = awaseruClamp(zone, mochibaClamp)
	end
	-- 単騎で戦う上忍は、下忍の体を個体の今の位置の周りで狙う（#102。戻る位置が部隊を失った位置のままでも、目の前の兵と戦う）
	local karadaZone = if not tomeru and JoninService.isTanki(kotai.id)
		then Kata.circle(here, Config.Kata.ChaseRadius)
		else zone
	local candidates: { Kata.Candidate<Instance> } = {}
	local positionOf: { [Instance]: Vector3 } = {}
	local zoneOfRef: { [Instance]: Kata.Clamp } = {}
	-- 道の障壁を置いている間は壁の向こうの、自分の軍を止める落石の岩があれば岩の向こうの相手を狙わない（#114）
	local mitooshi = mitooshiOf(kotai.gun)
	-- 追う境界のある個体は、境界の外のプレイヤーを候補から外す（#159 の PM判断 2026-11-20 15:45。切の間と境界の無い個体は
	-- 何も変えない）。外かどうかは見通しより先に決めて、見通せない間も前の値を持ち越す。候補がいなくなれば、呼び出し元が
	-- 今までどおり戻る位置へ戻す
	local kyokaiParams = Config.Kata.OiKyokai
	local kyokai = if oiKyokaiYuko and kyokaiParams then kotai.oiKyokai else nil
	local sotoMae = kotai.oiKyokaiSoto
	local sotoIma: { [Player]: boolean }? = if kyokai then {} else nil
	-- 味方軍の個体が敵軍の将の個体を狙えるかは、下忍の体の候補を作った後に決める（#361。engunKohoWo）
	local engun = kotai.gun == "Mikatagun" and JoninKotaiService.engunYuko
	if not engun then
		kotai.engunKoho = nil
		kotai.engunAiteAri = nil
		kotai.engunHandan = nil
	end
	for _, target in aite.list() do
		if engun and target.ref:IsA("Model") and idOfModel[target.ref] ~= nil then
			continue
		end
		local at: Vector3 = target.position
		if kyokai and kyokaiParams and sotoIma and target.ref:IsA("Player") then
			local player = target.ref :: Player
			local s = OiKyokai.jikuKyori(kyokai.moto, kyokai.saki, { x = at.X, z = at.Z })
			local mae = sotoMae ~= nil and sotoMae[player] == true
			local soto = OiKyokai.soto(mae, s, kyokaiParams.Deru, kyokaiParams.Modoru)
			sotoIma[player] = soto
			-- 外の相手でも、この個体を AttackerMemory 秒以内に攻撃していれば狙う（外から一方的に攻撃されない。外の記録は
			-- 残すので、攻撃が止めばまた外す）
			local semeta = kotai.lastAttacker == player
			if OiKyokai.hazusu(soto, semeta, now - kotai.lastAttackedAt, Config.Kata.AttackerMemory) then
				continue
			end
		end
		if not mitooshi(here.x, here.z, at.X, at.Z) then
			continue
		end
		local clamp = if target.ref:IsA("Player") then zone else karadaZone
		positionOf[target.ref] = at
		zoneOfRef[target.ref] = clamp
		table.insert(candidates, Kata.candidateOf(target.ref, here, { x = at.X, z = at.Z }, clamp))
	end
	if kyokai then
		kotai.oiKyokaiSoto = sotoIma
	end
	-- 先に狙う味方軍の将（JoninService.setNeraiSho。窮地の伏兵の頭が囲んだ将。#651）の体が出ていて見通せれば、候補に足す。
	-- 当たりは shoAite が当てる（ふだんの巻き込みと同じ威力・反応・構え）
	local neraiShoId = if kotai.gun == "Tekigun" then JoninService.neraiShoOf(kotai.id) else nil
	local neraiSho = if neraiShoId then kotaiOf[neraiShoId] else nil
	local neraiRef: Instance? = nil
	if neraiSho and neraiSho.gun == "Mikatagun" and not neraiSho.dying and neraiSho.humanoid.Health > 0 then
		local at = neraiSho.root.Position
		if mitooshi(here.x, here.z, at.X, at.Z) then
			neraiRef = neraiSho.model
			positionOf[neraiSho.model] = at
			zoneOfRef[neraiSho.model] = zone
			table.insert(candidates, Kata.candidateOf(neraiSho.model :: Instance, here, { x = at.X, z = at.Z }, zone))
		end
	end
	-- 迎え撃ちの間は、追いかける範囲の中の相手を距離によらず狙う（範囲の外へは追わない）
	local geigeki = isGeigeki(jonin.id)
	local uchi = if geigeki or mochibaClamp then math.huge else nil
	-- 味方軍の個体は、敵軍の将の個体も相手の候補にする（#102・#361。決まりは Engun.neraiOf）。ほかに戦う相手（狙える敵軍の
	-- 下忍の体 = 上の候補のうち、今までの決まり Kata.canTarget で狙える相手）がいる間は、今までの加勢の候補と枠のまま（道中）。
	-- いなければ、枠を数えず、AiteNashiHani 以内の敵軍の将を狙う。見通しと追いかける範囲は下忍の体と同じ決まりで効く
	-- #361 の PM判断 2026-12-06 03:20: 敵軍の将へ向かっている個体は、その将より近い下忍の体（geninKyori）が出るまで替えず、
	-- 守備のいない敵軍の拠点を攻撃できる個体（相手がいなければ updateKotai が kyotenSen へ進める個体。
	-- KyotenService.joninKogekiSakiOf）は、その拠点の中にいる将だけを拠点より先に狙う（決めるのは Engun.handanOf）
	if engun then
		local aiteAri = false
		local geninKyori: number? = nil
		for _, candidate in candidates do
			if Kata.canTarget(candidate, nil, uchi) then
				aiteAri = true
				if geninKyori == nil or candidate.distance < geninKyori then
					geninKyori = candidate.distance
				end
			end
		end
		local kyotenId: string? = if aiteAri then nil else (KyotenService.joninKogekiSakiOf(kotai.id))
		for _, target in JoninKotaiService.engunKohoWo(kotai, aiteAri, geninKyori, kyotenId) do
			local at: Vector3 = target.position
			local candidate = Kata.candidateOf(target.ref, here, { x = at.X, z = at.Z }, karadaZone)
			local mieru = mitooshi(here.x, here.z, at.X, at.Z)
			if mieru then
				positionOf[target.ref] = at
				zoneOfRef[target.ref] = karadaZone
				table.insert(candidates, candidate)
			end
			-- 狙えた相手でも、見通せない（Mienai）か、今までの決まりで狙えない（HaniGai。個体から AggroRange より遠いか、
			-- 追いかける範囲 = 持ち場の外）なら狙わない。確認用に結果へ書く（DumpJoninKotai の engun の handan）
			local tekiId = idOfModel[target.ref :: Model]
			local handan = kotai.engunHandan
			if tekiId and handan and not (mieru and Kata.canTarget(candidate, nil, uchi)) then
				handan[tekiId] = if mieru then "HaniGai" else "Mienai"
			end
		end
	end
	-- はめの用意の間は、上忍どうしの見た目だけの型をやめてから、今までどおりこの判断で無双を出す（1 刻みも遅らせない。#102）
	local hamari = kotai.hamari
	if kotai.run and hamari and hamari.junbi then
		cancelRun(kotai, now)
	end
	-- 体力で出す型（#693）は、はめの無双より先に出す
	if JoninKotaiService.tairyokuDeDasu(kotai, jonin, candidates, positionOf, aite, now) then
		return true
	end
	if hamariWoDasu(kotai, jonin, candidates, positionOf, aite, now) then
		return true
	end
	local attacker = kotai.lastAttacker
	local remembered: Kata.Attacker<Instance>? = if attacker then { key = attacker, at = kotai.lastAttackedAt } else nil
	-- 部隊を率いる上忍と首領は、出撃メンバーを狙える間は下忍の体より先に狙う（プレイヤーとの戦いを今までどおり先にする。
	-- #102 の PM判断 2026-11-15 の keep）。単騎の上忍は今までどおり、近い相手と最後に攻撃してきた相手で選ぶ
	-- 味方軍の個体は、加勢の相手（敵軍の将の個体。engunAiteOf が候補に足した分）を狙える間は下忍の体より先に狙う（#102）
	-- 先に狙う将（neraiRef。#651）を狙える間は、その将と、斬りかかってきたばかりのプレイヤーだけから選ぶ（Kata.neraiKoho）
	-- 味方軍の下忍の斬りも lastAttacker に入るので、プレイヤーの時だけ渡す（下忍に斬られても将から離れない）
	local hikitsuke = if attacker and attacker:IsA("Player") then remembered else nil
	local neraiShoKoho = if neraiRef then Kata.neraiKoho(candidates, neraiRef, hikitsuke, now, nil, uchi) else nil
	local neraiKoho = if neraiShoKoho
		then neraiShoKoho
		elseif kotai.gun == "Mikatagun" then Kata.yusenKoho(candidates, function(ref: Instance): boolean
			return ref:IsA("Model") and idOfModel[ref] ~= nil
		end, nil, uchi)
		elseif JoninService.isTanki(kotai.id) then candidates
		else Kata.yusenKoho(candidates, function(ref: Instance): boolean
			return ref:IsA("Player")
		end, nil, uchi)
	local chosen = Kata.chooseTarget(neraiKoho, kotai.target, remembered, now, nil, uchi)
	setTarget(kotai, chosen, geigeki)
	local targetPosition = if chosen then positionOf[chosen] else nil
	if not targetPosition then
		return false
	end
	-- 狙う相手ができたら、上忍どうしの見た目だけの型をすぐやめて実戦へ譲る（#102 の PM判断 2026-11-12 22:54）
	if kotai.run then
		cancelRun(kotai, now)
	end
	-- 実戦の間は見た目の間を持ち越さない（戻ったときに、最初の 1 回をずらし直す）
	kotai.kosenFuriAt = nil
	local center: Kata.Point = { x = targetPosition.X, z = targetPosition.Z }
	local semeZone = if chosen then zoneOfRef[chosen] or zone else zone
	local goal = Kata.approachPoint(here, center, semeZone)
	-- 近くの将・付いてくる人物・狙っていないプレイヤーの体と重なっていれば、重なった分だけずらす（#196。重なっていなければ
	-- 今までの止まる位置のまま）。同じ相手を狙う敵軍の将がほかにいれば、相手の周りの角度だけをずらして止まる位置を分ける
	-- （PM判断 2026-11-29 17:15。相手からの距離は Maai のまま。1 人だけで狙っている間は上の式のまま。Kasanari.shoSemeSaki）
	local aiteKarada: Instance? = if chosen and chosen:IsA("Player") then chosen.Character else chosen
	local yoketa = Kasanari.shoSemeSaki(kotai.model, aiteKarada, here, kotai.radius, center, Config.Kata.Maai)
	if yoketa then
		goal = semeZone(yoketa)
	end
	if MichiShohekiService.isActive() then
		local gx, gz = MichiShohekiService.clamp(goal.x, goal.z)
		goal = { x = gx, z = gz }
	end
	kotai.semeSaki = goal
	if Kata.distance(here, goal) > STOP_TOLERANCE then
		local x, z = MichiShohekiService.nextPoint(here.x, here.z, goal.x, goal.z)
		kotai.humanoid:MoveTo(Vector3.new(x, position.Y, z))
		-- 寄る位置へ歩こうとしているのを知らせる（#467。追う範囲が閉じた自軍の門の向こうで、扉に張り付いたら跳び越える）
		local aruki = JoninKotaiService.aruki
		if aruki then
			aruki.aruku(kotai.id, kotai.model, kotai.humanoid, kotai.root, goal, now)
		end
	else
		Hanno.stopWalking(kotai.body)
		faceToward(kotai, targetPosition, TURN_THRESHOLD)
	end
	-- 敵のガードの反撃（#108 の PM判断 2026-11-04 22:45）。構えを解いた次の判断で 1 回だけ、届くチャージの型を出す（はめの見張りの無双は上の hamariWoDasu が先に出す）。
	-- 待ちは縮めず、予兆はふだんの型と同じで、判定の終わりまで通常の当たりでのけぞらない（連打を受けながら出す。吹き飛びと打ち上げでは止まる）。
	-- 届く型が無ければ、次の型を選べる時刻を早めず、ふだんの決まりのまま下の判断へ戻す（#108 の PM判断 2026-11-05 07:30）
	if kotai.hangeki then
		kotai.hangeki = nil
		local kazu = Kamae.kazuOf(kotai.id)
		kazu.saigoTsugiKata = math.round((kotai.nextKataAt - now) * 100) / 100
		local chargeId = Kata.choose(
			-- 入れている間は、仮の役の人物のチャージ（咲耶の口寄せ・岩爺の術。#194）も反撃に選ぶ（2026-11-24。前は共通の型だけ）
			TekiGuard.chargeOf(
				Config.TekiGuard,
				Kata.nozoku(
					Kata.listOf(jonin.shuryo, nil, kotai.id, kariKata),
					JoninKotaiService.tairyokuKataOf(kotai.id)
				)
			),
			Kata.distance(here, center),
			random:NextNumber(),
			kotai.machi,
			now
		)
		local charge = if chargeId then Kata.get(chargeId) else nil
		if charge and chosen then
			startRun(kotai, jonin, charge, targetPosition, aite, now, chosen)
			local run = kotai.run
			if run then
				run.taeruMade = run.startedAt + Kata.hanteiOwariOf(charge.def, run.timeline, jonin.stats.AttackSpeed)
			end
			kazu.hangeki[charge.id] = (kazu.hangeki[charge.id] or 0) + 1
			kazu.saigoHangeki = charge.id
			return true
		end
		kazu.hangekiNashi += 1
		kazu.saigoHangeki = "Nashi"
	end
	if now >= kotai.nextKataAt then
		-- 試験用の型（#194）は、入れている間のこの抽選と、上の敵のガードの反撃に加える（拠点の攻撃・見た目だけの型には加えない）
		-- 強さの組ごとの重みの倍率（#331。Stats 節の KataOmomi。強敵は横へ抜ける型を多く選ぶ）は、抽選の時だけ掛ける
		-- 体力で出す型（#693）は、ここでは選ばない
		local list = require(ReplicatedStorage.Shared.KataOmomi).kakeru(
			Kata.nozoku(Kata.listOf(jonin.shuryo, nil, kotai.id, kariKata), JoninKotaiService.tairyokuKataOf(kotai.id)),
			jonin.tsuyosa
		)
		local musouKa = musouWoEraberu(kotai, chosen, candidates, aite)
		local kyori = Kata.distance(here, center)
		-- 同じ将の狙撃の帯は同時に 1 本まで（#409）。段の表の狙撃が狙っている（か、狙撃の型の狙う秒の内に狙い始める）間は、
		-- 狙撃の型を選ばない（TobidoguService の共通の決まり）。狙撃の型の無い将は聞かない
		local sogekiByo = Kata.sogekiByoOf(list)
		local sogekiFuka = sogekiByo ~= nil
			and not require(script.Parent.TobidoguService).kataSogekiEraberuKa(kotai.id, sogekiByo)
		local koho = if sogekiFuka then Kata.sogekiNashi(list) else list
		local kataId =
			Kata.choose(if musouKa then koho else Kata.musouNashi(koho), kyori, random:NextNumber(), kotai.machi, now)
		kotai.erabi = Kata.erabiKiroku(kotai.erabi, list, kyori, kotai.machi, now, not musouKa, kataId, sogekiFuka)
		local entry = if kataId then Kata.get(kataId) else nil
		if entry and chosen then
			-- 前の型を出し終えてから、この型を出し始めるまでの実際の秒を記録する（確認用。#331）
			kotai.kankaku = Kata.kankakuHajime(kotai.kankaku, now)
			startRun(kotai, jonin, entry, targetPosition, aite, now, chosen)
		end
	end
	return true
end

-- 出ている個体の位置をデータへ写し、相手と戦う。戦う相手がいなければ、戻る位置から離れていたら歩いて戻る。
-- 体力と毒の見た目もデータに合わせる
-- 上忍と首領の能力値の兵站切断（#101 の PM判断 2026-11-04 20:49。Jonin.setHeitanSetsudan）を個体に写す。表示のタグを付け外しする
-- （歩く速さは、判断の終わりに JoninKotaiService.hayasaWoAteru が今の能力値に合わせる）。攻撃と防御と攻撃の速さは個体が
-- 使うときに jonin.stats から読み、出している型のタイムラインは始めた時の速さのまま（次の型から変わる）
local function syncHeitanSetsudan(kotai: Kotai, jonin: Jonin.Jonin)
	if (kotai.heitanSetsudan == true) ~= jonin.heitanSetsudan then
		kotai.heitanSetsudan = jonin.heitanSetsudan
		if jonin.heitanSetsudan then
			CollectionService:AddTag(kotai.model, HeitanSetsudan.TAG)
		else
			CollectionService:RemoveTag(kotai.model, HeitanSetsudan.TAG)
		end
	end
	-- 将の見た目の欄の全身のオーラ（#331。強敵の表の aura など）を、種類のタグで体に写す（描くのはクライアントの
	-- AuraController）。体は距離で出し直されるので、登場の時でなく体を進めるたびに合わせる
	local mitame = JoninService.mitameOf(kotai.id)
	local auraTag = if mitame then require(ReplicatedStorage.Shared.Aura).tagOf(mitame.aura) else nil
	if kotai.auraTag ~= auraTag then
		if kotai.auraTag then
			CollectionService:RemoveTag(kotai.model, kotai.auraTag)
		end
		if auraTag then
			CollectionService:AddTag(kotai.model, auraTag)
		end
		kotai.auraTag = auraTag
	end
end

-- 個体の歩く速さを、この判断で決めた行軍の歩調（kotai.kogunHayasa）か、無ければ今の能力値に合わせる（出した時と隙の後ずさりの
-- 終わりにしか当てていないので、判断の終わりに毎回呼ぶ。後ずさりの間は Fukuhei 節の速さのまま、終わりに yameAtozusari が今の
-- 能力値を当てる）。走りのモーションの再生の速さも合わせ直す
function JoninKotaiService.hayasaWoAteru(kotai: Kotai, jonin: Jonin.Jonin)
	local humanoid = kotai.humanoid
	local hayasa = kotai.kogunHayasa or jonin.stats.WalkSpeed
	-- WalkSpeed は float で持つので差で比べる
	if not kotai.atozusari and math.abs(humanoid.WalkSpeed - hayasa) > 0.01 then
		humanoid.WalkSpeed = hayasa
		local ido = kotai.ido
		local track = if ido and ido.item == "Run" then ido.track else nil
		if track then
			local runSpeed = Config.Appearance.BoneKotaiIdo.RunSpeed
			track:AdjustSpeed(Motions.geninRunPlaybackOf(hayasa, runSpeed))
		end
	end
end

-- 戻る位置 home（水平の距離 kyori）へ歩く個体の行軍の歩調（Kogun.luau。2026-12-19 本人の依頼）。率いる部隊の位置が動いて
-- いる間、将が部隊より速ければ、部隊の後ろで部隊と同じ速さになる歩く速さを返す。部隊を率いていない・戻る位置が動いて
-- いない・遠くて自分の速さで追う時は nil（今までどおり将の歩く速さで歩き、HomeRadius の内で止まる）。戻る位置が動いたかも
-- ここで覚える（戦っている間は呼ばれないので、明けた最初の判断は動いたと見ることがある。遠ければ自分の速さのまま）
function JoninKotaiService.kogunHayasaOf(
	kotai: Kotai,
	jonin: Jonin.Jonin,
	home: Kata.Point,
	kyori: number,
	now: number
): number?
	if kotai.homeX ~= nil and (kotai.homeX ~= home.x or kotai.homeZ ~= home.z) then
		kotai.homeUgoitaAt = now
	end
	kotai.homeX, kotai.homeZ = home.x, home.z
	local kogun = require(ReplicatedStorage.Shared.Kogun)
	local butai = if jonin.butai then ButaiService.get(jonin.butai) else nil
	if not butai or not kogun.ugoiteiruKa(kotai.homeUgoitaAt, now) then
		return nil
	end
	local jibun = jonin.stats.WalkSpeed
	local hayasa = kogun.hayasaOf(kyori, jibun, ButaiService.idoSpeedOf(butai))
	return if hayasa < jibun then hayasa else nil
end

-- 踏み込み・横へかわす動き（FumikomiDosa）が通ってよい点か。道の障壁を置いている間は範囲の中、持ち場に留めている将（#447）は
-- 持ち場から留める半径の中（Tomeru.toreruKa。型の踏み込みで持ち場の外へ出ない）。どちらでもなければ nil（どこでも通る）
function JoninKotaiService.toreruOf(kotai: Kotai): ((x: number, z: number) -> boolean)?
	local shoheki = MichiShohekiService.isActive()
	local tomeru = JoninService.tomeruOf(kotai.id)
	if not shoheki and not tomeru then
		return nil
	end
	local Tomeru = require(ReplicatedStorage.Shared.Tomeru)
	return function(x: number, z: number): boolean
		if shoheki and not MichiShohekiService.contains(x, z) then
			return false
		end
		return tomeru == nil or Tomeru.toreruKa(tomeru, tomeru.hankei, x, z)
	end
end

-- 持ち場に留めている将（#447）が、持ち場から留める半径の外へ出た時と戻った時を記録する（JoninService.tomeruKirokuNokosu。
-- 窓口の DumpDankai の tomeru.kiroku・DumpJoninAruki の tomeruKiroku）。出た時は、その時の動き ugoki・反応 hanno と飛んで
-- いるか busy・出している型 kata と踏み込む距離 fumikomi・最後に受けた当たり uke（反応・強さ・種類・何秒前 mae）・狙う相手
-- nerai・近づいて止まる位置 semeSaki・歩く先 walkTo・戻っている途中か modoru を残し、外にいる間のいちばん遠い距離 saidai と、
-- 戻るまでの秒 modoriByo を書き足す。飛んでいる間も見る（updateKotai が Hanno.busy の前に呼ぶ）。番の始めに移すかを決める
-- 前は数えない（遠くから移す前の位置を「出た」と書かない）
function JoninKotaiService.tomeruKoeWoKaku(kotai: Kotai, now: number)
	local tomeru = JoninService.tomeruOf(kotai.id)
	if not tomeru then
		kotai.tomeruYosu = nil
		return
	end
	if tomeru.utsushiMachi then
		return
	end
	local Tomeru = require(ReplicatedStorage.Shared.Tomeru)
	local function r1(value: number): number
		return math.round(value * 10) / 10
	end
	local yosu = kotai.tomeruYosu
	if not yosu then
		yosu = { soto = false, modoru = false }
		kotai.tomeruYosu = yosu
	end
	local position = kotai.root.Position
	local kyori = Tomeru.kyoriOf(tomeru, { x = position.X, z = position.Z })
	local koe = Tomeru.koeOf(yosu.soto, kyori, tomeru.hankei)
	local deta = yosu.deta
	if koe == "Deta" then
		yosu.soto = true
		local uke = kotai.saigoUke
		local run = kotai.run
		local walkTo = kotai.humanoid.WalkToPoint
		local target = kotai.target
		local semeSaki = kotai.semeSaki
		yosu.detaAt = now
		yosu.deta = JoninService.tomeruKirokuNokosu(kotai.id, {
			shurui = "Deta",
			kyori = r1(kyori),
			saidai = r1(kyori),
			x = r1(position.X),
			z = r1(position.Z),
			ugoki = JoninService.ugokiNameOf(kotai.id),
			hanno = Hanno.kindOf(kotai.body) or "Nashi",
			busy = Hanno.busy(kotai.body, now),
			kata = if run then run.id else nil,
			fumikomi = if run then r1(Fumikomi.total(run.plan)) else nil,
			uke = if uke
				then { reaction = uke.reaction, force = r1(uke.force), kogeki = uke.kogeki, mae = r1(now - uke.at) }
				else nil,
			nerai = if target then target.Name else nil,
			semeSaki = if target and semeSaki then { r1(semeSaki.x), r1(semeSaki.z) } else nil,
			walkTo = { r1(walkTo.X), r1(walkTo.Z) },
			modoru = yosu.modoru,
		})
	elseif koe == "Modotta" then
		yosu.soto = false
		local detaAt = yosu.detaAt
		if deta and detaAt then
			deta.modoriByo = r1(now - detaAt)
		end
		yosu.deta = nil
		yosu.detaAt = nil
	elseif deta and yosu.soto and kyori > deta.saidai then
		deta.saidai = r1(kyori)
	end
end

-- 持ち場に留めている将（#447 の PM判断 2026-12-09 13:09）の動き。番の始めに持ち場から留める半径より遠ければ、歩かせずに
-- 持ち場へ移す（置けなければ歩いて戻る。記録 Utsushi・UtsushiShippai）。番の中で半径の外へ出ていれば（吹き飛び・押し）、
-- 型をやめ、相手を狙わずに持ち場へ歩いて戻る（追いかける範囲の中へ入るまで。Tomeru.kimeru）。動かしたら true（呼び出し元は
-- この判断を終える）。飛んでいる・倒れている・起き上がる間は呼ばない（明けてから決める）
function JoninKotaiService.tomeruDeUgoku(kotai: Kotai, now: number): boolean
	local tomeru = JoninService.tomeruOf(kotai.id)
	if not tomeru then
		kotai.tomeruYosu = nil
		return false
	end
	local Tomeru = require(ReplicatedStorage.Shared.Tomeru)
	local yosu = kotai.tomeruYosu
	if not yosu then
		yosu = { soto = false, modoru = false }
		kotai.tomeruYosu = yosu
	end
	local position = kotai.root.Position
	local kyori = Tomeru.kyoriOf(tomeru, { x = position.X, z = position.Z })
	local kime, modoru = Tomeru.kimeru(tomeru.utsushiMachi, yosu.modoru, kyori, tomeru.hankei)
	if tomeru.utsushiMachi then
		JoninService.tomeruUtsushiSumi(kotai.id)
	end
	local function yameru()
		cancelRun(kotai, now)
		Kamae.yameru(kotai, now)
		kotai.hangeki = nil
		yameKyotenKogeki(kotai)
		setTarget(kotai, nil)
	end
	if kime == "Utsusu" then
		yameru()
		Hanno.stopWalking(kotai.body)
		local x, z = MichiShohekiService.clamp(tomeru.x, tomeru.z)
		local kara = math.round(kyori * 10) / 10
		if Ground.placeCharacter(kotai.model, x, z) then
			kotai.root.AssemblyLinearVelocity = Vector3.zero
			JoninService.setPosition(kotai.id, { x = x, z = z })
			kotai.groundPoint = { x = x, z = z }
			yosu.soto = false
			yosu.deta = nil
			yosu.detaAt = nil
			yosu.modoru = false
			-- 消えて現れたのが分かるよう、元の位置と移した先に登場と同じ煙を出す
			Vfx.smoke(position)
			Vfx.smoke(kotai.root.Position)
			JoninService.tomeruKirokuNokosu(kotai.id, { shurui = "Utsushi", karada = true, kara = kara })
			return true
		end
		JoninService.tomeruKirokuNokosu(kotai.id, { shurui = "UtsushiShippai", karada = true, kara = kara })
		kime, modoru = "Modoru", true
	end
	yosu.modoru = modoru
	if kime ~= "Modoru" then
		return false
	end
	yameru()
	local mx, mz = MichiShohekiService.nextPoint(position.X, position.Z, tomeru.x, tomeru.z, kotai.gun)
	kotai.humanoid:MoveTo(Vector3.new(mx, position.Y, mz))
	return true
end

-- 乗り物に乗せた将 → 将の ID（#668。FuneService が書く）。part は乗り物の PrimaryPart、ashimoto は part から見た足元の位置と向き。
-- 載っている間、体は人との距離によらず出し、part に留めて一緒に動かし、その場に立たせる（戦わず、歩かない）
JoninKotaiService.norimono = {} :: { [string]: { part: BasePart, ashimoto: CFrame } }

-- 乗り物の立ち位置に足が付く、体の HumanoidRootPart の位置と向き
function JoninKotaiService.norimonoRootOf(
	humanoid: Humanoid,
	root: BasePart,
	norimono: { part: BasePart, ashimoto: CFrame }
): CFrame
	return norimono.part.CFrame * norimono.ashimoto * CFrame.new(0, humanoid.HipHeight + root.Size.Y / 2, 0)
end

-- 乗り物に乗せた将の体を立ち位置に留める。乗せていれば true（呼び出し元はこの判断を終える）
function JoninKotaiService.norimonoDeTatsu(kotai: Kotai, now: number): boolean
	local norimono = JoninKotaiService.norimono[kotai.id]
	if not norimono then
		return false
	end
	local root = kotai.root
	if root:FindFirstChild("Norimono") then
		return true
	end
	cancelRun(kotai, now)
	Kamae.yameru(kotai, now)
	kotai.hangeki = nil
	yameKyotenKogeki(kotai)
	setTarget(kotai, nil)
	Hanno.stopWalking(kotai.body)
	kotai.model:PivotTo(JoninKotaiService.norimonoRootOf(kotai.humanoid, root, norimono))
	root.AssemblyLinearVelocity = Vector3.zero
	local weld = Instance.new("Weld")
	weld.Name = "Norimono"
	weld.Part0 = norimono.part
	weld.Part1 = root
	weld.C0 = norimono.part.CFrame:ToObjectSpace(root.CFrame)
	weld.Parent = root
	JoninService.setPosition(kotai.id, { x = root.Position.X, z = root.Position.Z })
	return true
end

-- 上忍か首領 id を、歩かせずに (x, z) のあたりへ移す（橋が落ちた時。#666）。体が出ていれば、型と狙いをやめ、ほかの将の体に
-- 重ならない位置に立たせ、元の位置と移した先に登場と同じ煙を出す。体が出ていないか、置けなければ、データの位置だけを移す
-- （体が出ていて置けなければ、体の位置がデータに写るので false）。いなければ false
function JoninKotaiService.utsusu(id: string, x: number, z: number): boolean
	local kotai = kotaiOf[id]
	if not kotai then
		return JoninService.setPosition(id, { x = x, z = z })
	end
	local now = os.clock()
	cancelRun(kotai, now)
	Kamae.yameru(kotai, now)
	kotai.hangeki = nil
	yameKyotenKogeki(kotai)
	setTarget(kotai, nil)
	Hanno.stopWalking(kotai.body)
	local kara = kotai.root.Position
	-- 続けて何人も移すので、直前に移した体の位置から見る
	Kasanari.wasureru("Jonin")
	local px, pz = Kasanari.shoDasuIchi(x, z, kotai.body.radius, id)
	px, pz = MichiShohekiService.clamp(px, pz)
	if not Ground.placeCharacter(kotai.model, px, pz) then
		return false
	end
	kotai.root.AssemblyLinearVelocity = Vector3.zero
	JoninService.setPosition(id, { x = px, z = pz })
	kotai.groundPoint = { x = px, z = pz }
	Vfx.smoke(kara)
	Vfx.smoke(kotai.root.Position)
	return true
end

local function updateKotai(kotai: Kotai, jonin: Jonin.Jonin, now: number)
	syncHealth(kotai, jonin)
	syncHeitanSetsudan(kotai, jonin)
	hamariWoSusumeru(kotai, now)
	hamariDeOkiru(kotai, now)
	JoninKotaiService.tairyokuDeOkiru(kotai, now)
	if JoninService.isPoisoned(kotai.id) then
		showPoisonLook(kotai)
	else
		removePoisonLook(kotai)
	end
	local position = kotai.root.Position
	if position.X ~= jonin.position.x or position.Z ~= jonin.position.z then
		JoninService.setPosition(kotai.id, { x = position.X, z = position.Z })
	end
	-- 持ち場に留めている将が持ち場の外へ出た・戻ったのを記録する（#447。飛ばされている間も）
	JoninKotaiService.tomeruKoeWoKaku(kotai, now)
	-- 閉じた自軍の門を跳び越えている間（#467。IkikiService が体を動かす）は、型も歩きも出さない
	local aruki = JoninKotaiService.aruki
	if aruki and aruki.tobu(kotai.id) then
		return
	end
	if Hanno.busy(kotai.body, now) then
		-- 飛んでいる・倒れている・起き上がる間は、型をやめて動かない（拠点の攻撃もやめ、時間の減りに戻す。#134）
		cancelRun(kotai, now)
		Kamae.yameru(kotai, now)
		kotai.hangeki = nil
		yameKyotenKogeki(kotai)
		-- 隙の後ずさりは、この間に飛ばされた分を数えず、明けてから歩いた分だけ数える（#113）
		kotai.atozusariAt = nil
		kotai.atozusariIchi = nil
		return
	end
	if JoninKotaiService.norimonoDeTatsu(kotai, now) then
		return
	end
	-- 道の障壁を置いている間に範囲の外（壁の上や外）にいたら、範囲の中の一番近い点へ戻す
	if MichiShohekiService.isOutside(position.X, position.Z) then
		local x, z = MichiShohekiService.clamp(position.X, position.Z)
		-- その軍を止める落石の岩の並びの中なら、戻す前にいた側の岩の外へ寄せる
		x, z = RakusekiService.sotoOf(kotai.gun, x, z, position.X, position.Z, "Fukki")
		if Ground.placeCharacter(kotai.model, x, z) then
			Hanno.stopWalking(kotai.body)
			JoninService.setPosition(kotai.id, { x = x, z = z })
			MichiShohekiService.noteFukki("Jonin", kotai.id, position.X, position.Z, x, z)
			position = kotai.root.Position
		end
	end
	-- 奈落に落ちたときに戻す先は、足が床に着いている間の位置だけにする。縁から歩き出て落ちている途中（床が Air）の位置を
	-- 覚えると、奈落の上へ戻して出し直せなくなる
	if kotai.humanoid.FloorMaterial ~= Enum.Material.Air then
		kotai.groundPoint = { x = position.X, z = position.Z }
	end
	-- 伏兵の奇襲のきっかけの隙の間は、攻撃せずに後ずさる（AI を止めている間も。#113）
	local jotai = JoninService.atozusariOf(kotai.id)
	if jotai then
		Kamae.yameru(kotai, now)
		kotai.hangeki = nil
		atozusaru(kotai, jotai, now)
		return
	end
	yameAtozusari(kotai, jonin)
	-- 持ち場に留めている将（#447）は、番の始めに遠ければ持ち場へ移し、番の中で持ち場の外へ出ていれば持ち場へ歩いて戻る
	if JoninKotaiService.tomeruDeUgoku(kotai, now) then
		return
	end
	if kotai.run and not kotai.run.kosen then
		-- 型の最中は動かない（上忍どうしの見た目だけの型は、下で実戦と相手の消えたのを確かめてから止まる。#102）
		return
	end
	-- 敵のガードの反応の猶予と構えの間は、型を選ばず歩かない。はめの用意に入ったら、構えを解いて型へ進む（#108）。体力で出す型
	-- （#693）の番も同じ
	local tekiGuard = kotai.tekiGuard
	if tekiGuard and TekiGuard.ugokanai(tekiGuard) then
		local hamari = kotai.hamari
		if not (hamari and hamari.junbi) and not kotai.hangeki and not JoninKotaiService.tairyokuBanOf(kotai) then
			return
		end
		Kamae.yameru(kotai, now)
	end
	local home = JoninService.homeOf(kotai.id)
	if not home then
		return
	end
	-- 率いる部隊が撤退か突破で行き先へ動いている間は、相手を狙わずに部隊へ戻る（#102。挑発の間は戦う）
	local aite = if aiEnabled and not isTettai(kotai.id) then aiteOf(kotai) else nil
	if aite and fight(kotai, jonin, home, aite, now) then
		yameKyotenKogeki(kotai)
		return
	end
	-- 相手がいなければ反撃を持ち越さない（後で別の相手へ出さない）
	kotai.hangeki = nil
	setTarget(kotai, nil)
	-- 単騎でデータの上で戦っている間は、戻る位置へ歩かずに相手へ近づいて見た目だけの型を出す（#102・#181）
	-- 持ち場に留めている将（#447）は、単騎の戦いにも拠点の攻撃にも出ず、持ち場で待つ（戻る位置は持ち場）
	local tometeiru = JoninService.tomeruOf(kotai.id) ~= nil
	local tankiAite = if tometeiru then nil else JoninService.tankiAiteIchiOf(kotai.id)
	-- ここから下で型の最中なのは、上忍どうしの見た目だけの型だけ。単騎の戦い・拠点の攻撃・戻る位置への歩きに替わるときは
	-- すぐやめて今までの動きへ進み、戻る位置で立ち止まっている間だけ続ける（#102 の PM判断 2026-11-12 22:54）
	if tankiAite then
		cancelRun(kotai, now)
		yameKyotenKogeki(kotai)
		tankiSen(kotai, jonin, tankiAite, now)
		return
	end
	-- ほかに戦う相手がいなくて、守備のいない相手の拠点の範囲の中にいれば、戻る位置へ戻らずに拠点を攻撃する（#134 の PM判断
	-- 2026-10-24 朝。AI を止めている間と撤退中は攻撃しない）
	if aite and not tometeiru then
		local kyotenId, center = KyotenService.joninKogekiSakiOf(kotai.id)
		if kyotenId and center then
			cancelRun(kotai, now)
			kyotenSen(kotai, jonin, aite, kyotenId, center, now)
			return
		end
	end
	yameKyotenKogeki(kotai)
	local hx, hz = MichiShohekiService.clamp(home.x, home.z)
	-- 同じ位置の部隊を率いる将が 2 人以上いれば、2 人目からは体の戻る位置を部隊の位置からずらす（#196。JoninService.doshinHomeOf。
	-- 窓口の SetKasanari off の間はずらさない）
	if Kasanari.isYuko() then
		hx, hz = MichiShohekiService.clamp(JoninService.doshinHomeOf(kotai.id, home))
	end
	-- 近くの将・付いてくる人物・プレイヤーの体と重なっていれば、重なった分だけ横へよける（#196。同じ戻る位置へ向かう 2 人が
	-- 重なったまま歩かず、着いた後も同じ点に立たない。重なっていなければ今までどおり）
	-- 上忍と首領は、データの歩きと同じく、自分の軍を止める落石の岩の並びを除いた迂回路で戻る（迂回路が無ければ岩へ押し付けずに
	-- とどまる。上忍は JoninService が部隊へ戻る道を切られた上忍にして戻る位置を替える。#129 の PM判断 2026-10-22 09:45）。
	-- 首領も岩をよける（#226 の PM判断 2026-12-01。前は首領だけ岩を見ずに戻る位置へまっすぐ歩いた。首領が本陣から動かない頃の
	-- 決まりの残りで、同行する首領は戦場を歩く。首領には戻る位置の替えが無いので、迂回路が無い間はとどまる）
	local mx, mz = MichiShohekiService.nextPoint(position.X, position.Z, hx, hz, kotai.gun)
	-- 動いている部隊について歩く間は、部隊の後ろで部隊と同じ速さになる歩調で歩き、HomeRadius の内でも止まらない（Kogun.luau。
	-- 前は将が部隊より速く、追いついて止まり、部隊が先へ進むとまた走った。歩調は判断の終わりに hayasaWoAteru が当てる）
	kotai.kogunHayasa = JoninKotaiService.kogunHayasaOf(
		kotai,
		jonin,
		home,
		math.sqrt((hx - position.X) ^ 2 + (hz - position.Z) ^ 2),
		now
	)
	local modori, modoriAruku = Kasanari.shoModoriSaki(
		kotai.model,
		{ x = position.X, z = position.Z },
		kotai.radius,
		{ x = hx, z = hz },
		if kotai.kogunHayasa then 0 else Config.Jittaikaken.HomeRadius,
		{ x = mx, z = mz }
	)
	if modoriAruku then
		-- よけた先は道の障壁の範囲の中へ寄せる（よけていなければ、今までどおり迂回路の次の点）
		if modori.x ~= mx or modori.z ~= mz then
			mx, mz = MichiShohekiService.clamp(modori.x, modori.z)
		end
		cancelRun(kotai, now)
		kotai.humanoid:MoveTo(Vector3.new(mx, position.Y, mz))
		-- 戻る位置へ歩こうとしているのを知らせる（#467。止まったまま閉じた自軍の門の前なら跳び越える）
		if aruki then
			aruki.aruku(kotai.id, kotai.model, kotai.humanoid, kotai.root, { x = hx, z = hz }, now)
		end
	else
		-- 追いかけていた位置へ歩き続けないよう、歩く先も外す
		Hanno.stopWalking(kotai.body)
		kosenFuriWoSusumeru(kotai, jonin, now)
	end
end

-- 単騎で戦う上忍の個体に、部隊 butaiId の下忍の体 model の1撃を、攻撃元の位置 origin から当てる（#102。EnemyService の
-- 斬りかかりが斬る瞬間に呼ぶ）。威力は個体どうしの1撃（JoninService.semeDamageOf）、防御での軽減と体力の減りは
-- JoninService.damage。白く光らせ、のけぞりの攻撃として押し戻す（onDamaged。のけぞらせず、型は続ける。#99 の PM判断 2026-10-30 の
-- のけぞりの窓はプレイヤーの攻撃のためで、兵の斬りでは将を止めない）。上忍が飛んでいる・倒れている・
-- 起き上がる間は反応を足さずダメージだけにする（Kotaisen.hannoSuru。今の軌道のまま落ちる。#99 の PM判断 2026-10-28。前は
-- のけぞりの攻撃として渡し、空中なら上へ浮かせ直した）。飛んでいるかは、斬った時でなく onDamaged に届いた時の状態で決める
-- （hit の dakeIfBusy。damaged は遅れて届くので、同じフレームにプレイヤーが打ち上げると、斬った時は立っていても届く前に
-- 飛び始め、打ち上げを上へ 8 の浮き直しに替えていた）。斬りかかった体を最後に攻撃してきた相手として覚える（プレイヤーに
-- AttackerMemory 秒以内に攻撃されていれば、プレイヤーを覚えたままにする）。当てたら true。トップレベルのローカルを増やさないよう、
-- モジュールの表に持つ
function JoninKotaiService.semeAtaru(kotai: Kotai, butaiId: string, origin: Vector3, model: Model): boolean
	if kotaiOf[kotai.id] ~= kotai or kotai.dying or StageService.getPhase() ~= "Battle" then
		return false
	end
	local power = JoninService.semeDamageOf(kotai.id, butaiId)
	if not power then
		return false
	end
	local now = os.clock()
	local last = kotai.lastAttacker
	if not (last and last:IsA("Player") and now - kotai.lastAttackedAt <= Config.Kata.AttackerMemory) then
		kotai.lastAttacker = model
		kotai.lastAttackedAt = now
	end
	-- 無敵の間（無双の予兆から判定の終わりまで）は減らないので、光と音も出さない。倒せない強敵は、減らなくても当たったと返せば出す
	-- （表の欄 tegotae。#681）。プレイヤーの攻撃と同じ
	local muteki = JoninService.isMuteki(kotai.id)
	local _, _, _, atatta = JoninService.damage(
		kotai.id,
		power,
		nil,
		{ reaction = "Flinch", origin = origin, force = 0, dakeIfBusy = true },
		"Hei:" .. butaiId
	)
	if not muteki or atatta then
		Vfx.hit(kotai.model)
		playHitSound(kotai.root.Position)
	end
	return true
end

-- 斬りかかられる単騎の上忍の個体の一覧（EnemyService.setTankiProvider に渡す。#102）。倒れて消えるのを待つ個体は入れない
-- 部隊を率いる敵軍の将の個体も、実戦の最中（Engun.jissenKa）なら、味方軍の下忍の体が Engun 節の HeiWaku 体まで斬りかかる
-- （#102 の PM判断 2026-11-21「敵将 1 名に味方武将 1 名＋空いている兵 2 名」。空いている = 個体戦の相手もプレイヤーも持たない体。
-- EnemyService の assignSeme が今までどおり選ぶ）。いなくなった将の加勢の枠もここで捨てる
local function tankiMatoList(): { EnemyService.TankiMato }
	local Engun = require(ReplicatedStorage.Shared.Engun)
	local list: { EnemyService.TankiMato } = {}
	local now = os.clock()
	local teki: { [string]: boolean } = {}
	local mikata: { [string]: boolean } = {}
	for id, kotai in kotaiOf do
		if kotai.dying or kotai.humanoid.Health <= 0 then
			continue
		end
		if kotai.gun == "Mikatagun" then
			mikata[id] = true
		else
			teki[id] = true
		end
		local tanki = JoninService.isTanki(id)
		local kasei = not tanki
			and JoninKotaiService.engunYuko
			and kotai.gun == "Tekigun"
			and Engun.jissenKa(kotai.target ~= nil, now, kotai.lastAttackedAt)
		if tanki or kasei then
			table.insert(list, {
				id = id,
				gun = kotai.gun,
				root = kotai.root,
				radius = kotai.radius,
				ataru = function(butaiId: string, origin: Vector3, model: Model): boolean
					return JoninKotaiService.semeAtaru(kotai, butaiId, origin, model)
				end,
				waku = if tanki then nil else Config.Engun.HeiWaku,
			})
		end
	end
	Engun.soji(JoninKotaiService.engunWaku, teki, mikata)
	return list
end

-- 敵のガードの構えで当たりを受ける（JoninService.damage が体力を減らす前に聞く。#108）。防げる種類の正面の当たりなら、ダメージ 0・反応なしで、ガードの音と輪を出して
-- 押し戻し、攻撃した相手を覚えて true を返す（Kamae.ukeru）。正面の外の当たりと、構えていないときは false（今までどおり被弾する）
local function tekiGuardWoUkeru(id: string, hit: JoninService.Hit, attacker: Player?): boolean
	local kotai = kotaiOf[id]
	if not kotai or kotai.dying then
		return false
	end
	return Kamae.ukeru(kamaeYado, kotai, hit, attacker)
end

-- プレイヤー player が今始めた攻撃の段 action のタイムライン（届く距離を測る）。無ければ nil。ガードカウンターは、今始めた行動の
-- タイムライン（武器種ごとの判定の扇。#428）
local function kogekiTimelineOf(player: Player, action: string): Config.ActionTimeline?
	if action == ActionService.GuardCounter then
		local nowAction = ActionService.current(player)
		return if nowAction == action then ActionService.timelineOf(player) else nil
	end
	local character = Characters.get(PlayerService.getCharacterId(player))
	local set = if character and character.bukishu then (Config.Bukishu :: any)[character.bukishu] else nil
	local list = if set then set[action] else nil
	local model = player.Character
	local step = if model then model:GetAttribute("ActionStep") else nil
	return if list and type(step) == "number" then list[step] else nil
end

-- プレイヤーが攻撃の段を始めたら（目視できる攻撃の機会）、機会になる敵軍の個体ごとに敵のガードを1回引く（#108）。当たったら反応の猶予の後に構える。
-- 構えられないときの理由は数えるだけで引かない
local function onKogekiKikai(player: Player, action: string)
	local params = Config.TekiGuard
	if not aiEnabled or StageService.getPhase() ~= "Battle" or not TekiGuard.fusegeru(params, action) then
		return
	end
	-- 見せ場で戦場を止めている間（#680）は、先に出ていた攻撃に構えない
	if require(script.Parent.Parent.SentoTomari).chuKa() then
		return
	end
	local root = rootOf(player)
	local timeline = kogekiTimelineOf(player, action)
	if not root or not timeline then
		return
	end
	local aite = root.Position
	local muki = ActionService.kogekiDirectionOf(player) or root.CFrame.LookVector
	local now = os.clock()
	for id, kotai in kotaiOf do
		local jotai = kotai.tekiGuard
		local jonin = JoninService.get(id)
		if not jotai or not jonin or kotai.dying or kotai.gun ~= "Tekigun" then
			continue
		end
		-- 届く距離で向き合っていて、壁や岩の向こうでない相手だけが機会（Kamae.kikaiKa。付いてくる人物の体と同じ決まり）
		if not Kamae.kikaiKa(kotai, timeline, aite, muki, mitooshiOf(kotai.gun)) then
			continue
		end
		-- 構えられない理由は数えるだけ。当たったら、反応の猶予の後に構える（Kamae.hiku）。引くのは構えられるときだけ
		-- （型の選択と同じ乱数の列を、構えられない機会で進めない）
		local roll = if kamaerarenaiRiyu(kotai, now) then 0 else random:NextNumber()
		Kamae.hiku(kamaeYado, kotai, now, Kamae.ritsuOf(id, jonin.shuryo == true), roll)
	end
end

-- 攻撃を受けたら、体力を合わせてから反応を始める。攻撃したプレイヤーを覚え（狙う相手の選択に使う）、
-- 吹き飛びか打ち上げで飛ぶか、のけぞったら出している型をやめる。出している型が明示的に耐える間なら踏ん張らせ、
-- 下忍の体の斬りはのけぞらせずに押し戻すだけにする。のけぞりの窓が踏ん張る間に入ったら、次の型を選べる時刻を早める
-- （Hirumi.tsugiKata。#99 の PM判断 2026-10-30）。倒せない強敵も、体力が減らないだけで反応は同じ（#681）。トップレベルのローカルを
-- 増やさないよう、モジュールの表に持つ
function JoninKotaiService.onDamaged(id: string, _amount: number, hit: JoninService.Hit?, attacker: Player?)
	local kotai = kotaiOf[id]
	local jonin = JoninService.get(id)
	if not kotai or not jonin then
		return
	end
	local now = os.clock()
	if not kotai.dying then
		syncHealth(kotai, jonin)
		if attacker then
			kotai.lastAttacker = attacker
			kotai.lastAttackedAt = now
		end
	end
	-- 下忍の体の斬りは、届いた時に飛んでいる・倒れている・起き上がる間ならダメージだけにする（semeAtaru）
	if hit and hit.dakeIfBusy then
		if ShoUke.hannoSuru(kotai.body, hit) then
			kotai.semeUke.hanno += 1
		else
			kotai.semeUke.dake += 1
			hit = nil
		end
	end
	-- 止めの一撃（倒れた後に届く）は、下忍と同じとどめの吹き飛びで飛ばす（#635。兵の斬りは上で外れ、毒と交戦の計算の損害は当たりを
	-- 持たないので、その場に倒れたまま）。着地して倒れたまま残る（Combat/Hanno）
	if hit and kotai.dying and Hanno.shitomeKa(kotai.body) then
		Hanno.shitome(kotai.body, hit, now)
		return
	end
	if hit then
		local run = kotai.run
		local taeruMade = if run then run.taeruMade else nil
		local maeBusy = Hanno.busy(kotai.body, now)
		-- はめの用意の間は飛ばされ直さず、踏ん張って今の軌道のまま落ちる（#108）
		local yoke = hamariYoke(kotai, now) and not kotai.dying
		if yoke then
			hit = table.clone(hit)
			hit.reaction = "Flinch"
		end
		local kekka = ShoUke.react(kotai.body, hit, now, isNoFlinch(id) or yoke, taeruMade ~= nil and now < taeruMade)
		kotai.saigoUke = { at = now, reaction = hit.reaction, force = hit.force, kogeki = hit.kogeki }
		if Hanno.busy(kotai.body, now) then
			cancelRun(kotai, now)
			-- のけぞれば敵のガードの構えは解け、反撃もしない（#108）
			Kamae.yameru(kotai, now)
			kotai.hangeki = nil
			-- はめの見張りが数えるのは、プレイヤーの攻撃で始まった反応だけ
			if attacker then
				kotai.hannoPlayer = true
			elseif not maeBusy then
				kotai.hannoPlayer = false
			end
		end
		if kekka then
			kotai.nextKataAt = Hirumi.tsugiKata(ShoUke.hirumiOf(Jonin.shuryoKakuKa(jonin)), kotai.nextKataAt, kekka)
		end
	end
end

-- 倒れたら、出している型をやめ、その場に倒し、しばらくして消す。骨の体の個体は、立っているところで倒れたら、その場で倒れる
-- モーションで倒す（Hanno.nekasu。飛んでいれば着地して倒す。#143・#142）
local function onDefeated(id: string)
	local kotai = kotaiOf[id]
	if not kotai or kotai.dying then
		return
	end
	-- 幻として消えた上忍（JoninService.kesu。#159 の PM判断 2026-11-27）は、倒れずに煙を残してすぐ消える（煙は 1 秒以上見える）。
	-- 煙は段の表の JoninKieru の欄 kemuri で、"Tojo" なら持ち場へ移す時・登場と同じ共通の煙（#415 の side②）
	if JoninService.isKieta(id) then
		cancelRun(kotai, os.clock())
		Kamae.yameru(kotai, os.clock())
		yameKyotenKogeki(kotai)
		setTarget(kotai, nil)
		if JoninService.kieKemuri[id] == "Tojo" then
			Vfx.smoke(kotai.root.Position)
		else
			Vfx.maboroshiKemuri(kotai.root.Position)
		end
		despawn(id)
		return
	end
	kotai.dying = true
	cancelRun(kotai, os.clock())
	Kamae.yameru(kotai, os.clock())
	kotai.hangeki = nil
	yameKyotenKogeki(kotai)
	setTarget(kotai, nil)
	removePoisonLook(kotai)
	kotai.barRate = 0
	Appearance.setHealthBar(kotai.model, 0)
	kotai.humanoid.Health = 0
	-- 倒れた時の見た目を持つ人物（Characters.luau の taore。#588。変わり身の丸太）は、体を寝かせて残さず、見た目を出して体を
	-- すぐ消す。撃破の数え方と段の進みは JoninService.defeated を受ける側のままで、ここは見た目だけ
	if Vfx.taore(Characters.taoreOf(id), kotai.root.Position, kotai.root.CFrame) then
		despawn(id)
		return
	end
	if kotai.hone then
		Hanno.nekasu(kotai.body, os.clock())
	end
	kotai.taoretaAt = os.clock()
	task.delay(Config.Jittaikaken.CorpseLifetime, function()
		if kotaiOf[id] ~= kotai then
			return
		end
		-- 首領の撃破の決着の演出の間は、倒れた首領の体を帯の終わりまで残す（#126 の PM判断 2026-11-05 22:59）
		if Ketchaku.shitaiWoNokosu(nokoshiRiyu(), kotai.shuryo) then
			kotai.nokoshi = true
		else
			despawn(id)
		end
	end)
end

-- 戦闘のフェーズが終わったら、倒れていない個体と、決着の演出の間だけ残した首領の体（#126）を消す。倒れて消えるのを待つ
-- 個体は、止めの一撃の演出を見せるため CorpseLifetime の後に消す（onDefeated の予約）
local function despawnStanding()
	local riyu = nokoshiRiyu()
	for id, kotai in table.clone(kotaiOf) do
		if not kotai.dying or (kotai.nokoshi and not Ketchaku.shitaiWoNokosu(riyu, kotai.shuryo)) then
			despawn(id)
		end
	end
end

-- 敵軍の上忍か首領が考えるたびに、登録した秘計の判断を呼ぶ。個体として出ていなくても呼ぶ。AI を止めている間と、伏兵の奇襲の
-- きっかけの隙の間（#113。攻撃の秘計を含めて使わない）は呼ばない
local function decideHikei(jonin: Jonin.Jonin, kotai: Kotai?, now: number)
	local decider = hikeiDecider
	if not decider or not aiEnabled or jonin.gun ~= "Tekigun" or JoninService.isAtozusari(jonin.id) then
		return
	end
	local present = kotai ~= nil and not kotai.dying
	local situation: Situation = {
		jonin = jonin,
		kotai = present,
		target = if kotai and present then kotai.target else nil,
		now = now,
	}
	-- 1つの判断の失敗で、ほかの上忍と首領の判断と個体の出し入れが止まらないよう、失敗は警告にする
	local ok, err = pcall(decider, situation)
	if not ok then
		warn(`JoninKotaiService: {jonin.id} の秘計の判断が失敗した: {err}`)
	end
end

-- 上忍か首領の個体を出し入れし、出ていれば進め、敵軍なら秘計の判断を呼ぶ。points は出撃メンバーの水平の位置
local function step(jonin: Jonin.Jonin, points: { Jittaikaken.Point }, now: number)
	local kotai: Kotai? = kotaiOf[jonin.id]
	if Jonin.isDefeated(jonin) then
		if kotai and not kotai.dying then
			onDefeated(jonin.id)
		end
		return
	end
	-- 歩いて奈落へ落ちた個体は、飛んで落ちたときと同じく消して、データの位置を最後に立っていた位置へ戻す（近くにメンバーが
	-- いれば、下でそこに出し直す）
	if kotai and not kotai.dying and ochita(kotai) then
		onFell(jonin.id)
		kotai = nil
	end
	-- 出した時に着せたい骨の体を組み終えていなくて、R15 の仮の見た目か、先に組み終えた借りる下忍の体で出た個体は、
	-- 組み終えたら、型も反応も無い間にその場でその体に出し直す（新しいサーバーですぐ出撃すると、近くで戦い続ける将が
	-- 仮の見た目や下忍の体のままだった。体力と位置はデータのまま）。今着せる体の型紙（templateOf と同じ順）が、着ている体の
	-- 型紙と違う時だけ
	if kotai and not kotai.dying and not kotai.run and not Hanno.busy(kotai.body, now) then
		local kari = JoninKarada.kariKaradaOf(jonin.id, jonin.gun)
		local imaKarada = KaradaService.readyBodyOf(jonin.id) or (if kari then KaradaService.readyBodyOf(kari) else nil)
		if imaKarada and imaKarada.Name ~= kotai.hone then
			despawn(jonin.id)
			kotai = spawn(jonin, now)
			if kotai then
				preloadKata(kotai, jonin)
			end
		end
	end
	local present = kotai ~= nil and not kotai.dying
	local distance = Jittaikaken.nearestDistance(jonin.position, points)
	local appear = JoninKotaiService.norimono[jonin.id] ~= nil or Jittaikaken.shouldAppear(present, distance)
	-- 登場の印（#336。JoninService.tochaku・saiki が立てる。決まりは Tojo.luau）のある将は、体を出す前に拠点兵と同じ煙を
	-- 出し、Tojo 節の Okure 秒の後に体を見せる。印の無い将（近づいたので出す・奈落から戻す）は今までどおりすぐ出す。
	-- 待つのは体だけで、データの上の将（段・撃破・兵数）は印を見ない
	local tojo = require(ReplicatedStorage.Shared.Tojo).susumeru(JoninService.tojo, jonin.id, now, appear, kotai ~= nil)
	if tojo == "Kemuri" then
		local x, z = MichiShohekiService.clamp(jonin.position.x, jonin.position.z)
		local y = if Ground.hasGroundAt(x, z) then Ground.heightAt(x, z) else nil
		if y then
			Vfx.smoke(Vector3.new(x, y + Config.Tojo.Takasa, z))
			-- 現れの演出（#331。印に載った種類。強敵の狐火の柱など）も、煙と同じ時に足元へ出す
			local shirushi = JoninService.tojo.shirushi[jonin.id]
			if shirushi and shirushi.araware then
				Vfx.araware(Vector3.new(x, y, z), shirushi.araware)
			end
		end
	end
	if appear and not kotai and not require(ReplicatedStorage.Shared.Tojo).matsuKa(tojo) then
		kotai = spawn(jonin, now)
		if kotai then
			preloadKata(kotai, jonin)
			-- 体を見せる瞬間にも同じ煙を重ねる（体が煙の中から現れる。Tojo 節の Kasane）
			if tojo == "Dasu" and Config.Tojo.Kasane then
				Vfx.smoke(kotai.root.Position)
			end
		end
	elseif not appear and kotai and not kotai.dying then
		-- 落ちている途中（体が消える高さの上）で全員から離れた個体も、データの位置の真下に地面が無ければ、落ちたときと同じく
		-- 最後に立っていた位置へ戻す。前はそのまま消し、データの位置が奈落の上に残って（落ちている間も位置を写すため）、
		-- 部隊を失った上忍は近づいても地面が無く出し直せなかった
		despawnModosu(jonin.id, Ground.hasGroundAt(jonin.position.x, jonin.position.z))
		kotai = nil
	end
	if kotai and not kotai.dying then
		-- 行軍の歩調は戻る位置へ歩く判断だけが決める。戦う・追う・止まる判断では外れ、将の歩く速さに戻る
		kotai.kogunHayasa = nil
		updateKotai(kotai, jonin, now)
		JoninKotaiService.hayasaWoAteru(kotai, jonin)
	end
	decideHikei(jonin, kotai, now)
end

-- 戦闘のフェーズの間、上忍と首領の個体を出し入れし、出ている個体を進め、敵軍の秘計の判断を呼ぶ
local function tick()
	local phase = StageService.getPhase()
	-- 決着の演出の間は、出ている個体をそのまま立たせておく（#126）
	if phase == "Ketchaku" then
		return
	end
	if phase ~= "Battle" then
		despawnStanding()
		return
	end
	local now = os.clock()
	-- 見せ場で戦場を止めている間（#680）も、出し入れと判断をせずに立たせておく。明けたのけぞりは Hanno.busy で消し、のけぞりの姿の
	-- まま残さない。このファイルはローカル変数の数が上限に近いので、require をその場に書く
	if require(script.Parent.Parent.SentoTomari).chuKa() then
		for _, kotai in kotaiOf do
			if not kotai.dying then
				Hanno.busy(kotai.body, now)
			end
		end
		return
	end
	local points = memberPoints()
	local alive: { [string]: boolean } = {}
	for _, jonin in JoninService.list() do
		if not Jonin.isDefeated(jonin) then
			alive[jonin.id] = true
		end
		-- 1人の失敗で、ほかの上忍と首領の出し入れが止まらないよう、失敗は警告にして次へ進む
		local ok, err = pcall(step, jonin, points, now)
		if not ok then
			warn(`JoninKotaiService: {jonin.id} の個体を進められなかった: {err}`)
		end
	end
	-- データから消えた上忍と首領の個体を消す（倒れて消えるのを待つ個体は残す）
	for id, kotai in table.clone(kotaiOf) do
		if not alive[id] and not kotai.dying then
			despawn(id)
		end
	end
end

local function round(value: number): number
	return math.round(value * 10) / 10
end

-- 最後に出した型の踏み込み（確認用。#99）。計画の距離 keikaku・打ち切った距離 kyoka・動いた距離 ugoita・打ち切った理由 riyu
-- （Kabe・Ashiba・Hani）・始めの向きから向き直った角度 tsuibi（度）・狙いを固定したか kotei・終えたか owari
local function fumikomiOf(kotai: Kotai): { [string]: any }?
	local record = kotai.lastFumikomi
	if not record then
		return nil
	end
	local dosa = record.dosa
	return {
		kata = record.kata,
		keikaku = round(Fumikomi.total(dosa.options.plan)),
		kyoka = math.round(dosa.allowed * 100) / 100,
		ugoita = math.round(dosa.moved * 100) / 100,
		riyu = dosa.riyu,
		tsuibi = round(FumikomiDosa.turnedOf(dosa)),
		kotei = dosa.locked,
		owari = dosa.done,
	}
end

-- 追う境界のある個体の様子（確認用。#159）。効かせているか yuko・外す距離 deru・戻す距離 modoru・最後の判断で外だった
-- プレイヤーの名前 soto（名前の順）・出撃メンバーごとの今の軸の距離 s（小数 1 桁。狙う相手の候補かどうかによらず今の位置で測る）。
-- 境界の無い個体は nil
local function oiKyokaiYosuOf(kotai: Kotai): { [string]: any }?
	local kyokai = kotai.oiKyokai
	local params = Config.Kata.OiKyokai
	if not kyokai or not params then
		return nil
	end
	local soto: { string } = {}
	for player, value in kotai.oiKyokaiSoto or {} do
		if value then
			table.insert(soto, player.Name)
		end
	end
	table.sort(soto)
	local s: { [string]: number } = {}
	for _, member in StageService.getMembers() do
		local root = member.Character and member.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			s[member.Name] =
				round(OiKyokai.jikuKyori(kyokai.moto, kyokai.saki, { x = root.Position.X, z = root.Position.Z }))
		end
	end
	return { yuko = oiKyokaiYuko, deru = params.Deru, modoru = params.Modoru, soto = soto, s = s }
end

-- 最後に出した横へかわす型の移動（確認用。#194）。左と右へ動ける距離 hidari・migi（壁・足元・通れる範囲で打ち切った後）・
-- 選んだ側 gawa（Hidari・Migi。動かなければ無し）・計画の距離 keikaku・打ち切った距離 kyoka・動いた距離 ugoita・打ち切った理由 riyu
-- （Kabe・Ashiba・Hani）・終えたか owari
local function kawashiOf(kotai: Kotai): { [string]: any }?
	local record = kotai.lastKawashi
	if not record then
		return nil
	end
	local dosa = record.dosa
	return {
		kata = record.kata,
		hidari = math.round(record.hidari * 100) / 100,
		migi = math.round(record.migi * 100) / 100,
		gawa = record.gawa,
		keikaku = if dosa then round(Fumikomi.total(dosa.options.plan)) else nil,
		kyoka = if dosa then math.round(dosa.allowed * 100) / 100 else nil,
		ugoita = if dosa then math.round(dosa.moved * 100) / 100 else nil,
		riyu = if dosa then dosa.riyu else nil,
		owari = if dosa then dosa.done else nil,
	}
end

-- 型 ID を ID の順に並べる（首領だけの型も含む）
local function kataIds(): { string }
	local ids = {}
	for _, entry in Kata.listOf(true) do
		table.insert(ids, entry.id)
	end
	-- 同じ表を使うキャラクター（伊賀2 の襲来側の 2 度目の出会い。#194）の型は 1 回だけ並べる
	local narabeta: { [string]: boolean } = {}
	-- 人物の型は、敵軍の将の Kojin も味方の人物の MikataKojin（令・結・餡音・紫苑。#332）も並べる
	for _, characterId in Kata.kojinIds() do
		for _, entry in Kata.listOf(false, nil, characterId) do
			if not narabeta[entry.id] then
				narabeta[entry.id] = true
				table.insert(ids, entry.id)
			end
		end
	end
	-- 仮の役の試験用の型（#194）
	local kari = Config.Kata.Kari
	local kariIds = {}
	for _, list in if kari then kari.Kata else {} do
		for id in list do
			table.insert(kariIds, id)
		end
	end
	table.sort(kariIds)
	table.move(kariIds, 1, #kariIds, #ids + 1, ids)
	return ids
end

-- 仮の役ごとの試験用の型を「KariSakuya = KariSakuyaKuchiyose・KariSakuyaNage」の形で並べる（窓口 SetKariKata の返り値。#194）
local function kariKataIchiran(): string
	local kari = Config.Kata.Kari
	local yakuIds = {}
	for characterId in if kari then kari.Yaku else {} do
		table.insert(yakuIds, characterId)
	end
	table.sort(yakuIds)
	local lines = {}
	for _, characterId in yakuIds do
		local ids = {}
		for id in Kata.kariOf(characterId) or {} do
			table.insert(ids, id)
		end
		table.sort(ids)
		table.insert(lines, `{characterId} = {table.concat(ids, "・")}`)
	end
	return table.concat(lines, "、")
end

local function registerDebugCommands()
	DebugCommand.register(
		"SetTatakiOtoShiken",
		"<アセット ID|off>",
		"棍棒の接地音の代わりに、登録済みの別の音を試す（素材を登録する前に、鳴る時と回数を確かめる用。LogSound true で [Sound] TatakiSettchi の行が出る）。"
			.. "off で試すのをやめる（テストプレイを止めれば消える）",
		function(value)
			local module = ReplicatedStorage.Shared.TatakiOto
			local id = tonumber(value)
			if value == "off" or value == false or id == 0 then
				module:SetAttribute(TatakiOto.SHIKEN_ATTRIBUTE, nil)
				return `接地音の代わりの音をやめた（素材 {tostring(Config.TatakiOto.Id)}、無ければ {Config.TatakiOto.Daiyaku}）`
			end
			if not Kanki.isAssetId(id) then
				error("アセット ID は 1 以上の整数か off で指定する", 0)
			end
			module:SetAttribute(TatakiOto.SHIKEN_ATTRIBUTE, id)
			return `棍棒の接地音の代わりに {id} を鳴らす`
		end
	)
	DebugCommand.register(
		"DumpJoninKotai",
		"",
		"出ている上忍と首領の個体（軍・名札の文 nafuda・体力・反応の状態・最後に地上でのけぞりの攻撃を受けたときの押し戻し"
			.. "（oshi。押し戻す距離 kyori・壁で打ち切った後の距離 ugoki・踏ん張ったか funbari・受けてからの秒数 mae）・"
			.. "のけぞりの窓 hirumi（最後に地上でのけぞりの攻撃を受けたときの決め方 saigo（Hirumu・Taisei・Taeru）と受けてからの秒数 mae・"
			.. "のけぞりの残り nokori・踏ん張る間の残り taisei・今の連なりでのけぞった秒数の合計 tsumi と回数 kaisu・連なりが続いているか"
			.. " tsuzuku・決め方ごとの回数 kazu。#99 の PM判断 2026-10-30）・体の反応の格 kaku（Shuryo は首領の窓、Jonin は上忍の窓。"
			.. "役目が首領か、人物が首領の格。#243）・出している型が明示的に耐える残りの秒数 taeru・"
			.. "空中でのけぞりの攻撃を受けて浮かせ直した回数 ukase・下忍の体の斬りを受けた回数 semeUke（反応を足した hanno と、"
			.. "飛んでいる・倒れている・起き上がる間でダメージだけにした dake。#99）・"
			.. "倒れて消えるのを待つか dying・倒れてからの秒数 taoreta・寿命の後も首領の撃破の決着の演出の間だけ残しているか"
			.. " nokoshi（#126）・位置・一番近いメンバーまでの距離・"
			.. "狙っている相手 target・最後の判断で相手へ近づいて止まる位置 semeSaki（x, z。追いかける範囲と道の障壁へ寄せた後）・"
			.. "加勢の様子 engun（#102・#361。敵軍の将は枠の将 kasei・実戦の最中か jissen・向かっている味方軍の将 mukau と人数 ninzu。"
			.. "味方軍の将は枠の相手 saki・当てた回数 atari・与えたダメージ damage・敵軍の将を狙う理由 nerai（Dochu 枠・AiteNashi "
			.. "ほかに戦う相手がいない）・ほかに戦う相手がいたか aiteAri・敵軍の将ごとの判断 handan（狙えた: Dochu・WakuMochi 枠を"
			.. "持ったまま・AiteNashi・MukauMama 向かっている将をそのまま・KyotenNai 攻撃できる拠点の中の将。狙えなかった: "
			.. "ChikaiGenin 向かっていた将より近い下忍が出た・KyotenSen 守備のいない敵軍の拠点を攻撃できる・Jissen・Toi・"
			.. "Waku・Mienai・HaniGai））・"
			.. "普段の抽選の記録 erabi（#298。抽選した回数 kaisu・その時の相手までの距離の合計 kyoriWa と最小 kyoriMin と最大 kyoriMax・"
			.. "型ごとの回数 kata（Koho 候補に入った・Eranda 選んだ・外れた理由 Toi 遠い・Chikai MaaiUchi より近い・Omomi 重み 0・"
			.. "Machi 待ち・MusouFuka 無双を選べない相手））・"
			.. "型の間隔の記録 kankaku（#331。強さの組の倍率 bairitsu・型を出し終えて間隔を引いた回数 kaisu・引いた間隔の平均 machi と"
			.. "最後の値 saigo・出し終えてから次の型を抽選で出し始めるまでの実際の秒を測った回数 akiKaisu と平均 aki。型を出し終える"
			.. "までは無い）・"
			.. "最後に出し始めた型の秒 kataByo（#426。型 ID kata・型の速さ hayasa（将の強さの組の欄 KataHayasa。無い将は 1）・"
			.. "等倍の間 tobai（大技の予備動作。通常の型は 0、等倍の将には無い）・写した後の予備動作 yobi・判定 hantei・後隙 ato の秒。"
			.. "型を出すまでは無い）・"
			.. "同じ相手を狙う敵軍の将がほかにいる間は semeNarabi（#196。同じ相手を狙う将の数 ninzu・ずらした側 gawa（1・-1。0 は"
			.. "ずらしていない）・相手から見た今の向き moto とずらした後の向き kaku とその差 zure（度。東が 0、+z の側が正）・相手の周りの"
			.. "止まる位置 saki（寄せる前）・判断からの秒数 mae。1 人だけで狙う間と SetKasanari off の間は無い）・"
			.. "出している型（単騎でデータの上で戦う間の見た目だけの型は furi も、拠点を攻撃する型は kataKyoten に拠点 ID も）・"
			.. "近方で攻撃している拠点 kyotenKogeki（拠点 ID kyoten と構えているか kamae。寄っている間は false。#134）・"
			.. "斬りかかっている下忍の体の数 seme（単騎の上忍。#102）・"
			.. "型のモーションを流している間はその ID（一時 ID のときは無し）と AnimationId の文字列（content）と位置（秒）と速さ（motion）・"
			.. "最後に当てた型の結果・最後に出した型の踏み込み fumikomi（計画 keikaku・打ち切った距離 kyoka・動いた距離 ugoita・"
			.. "打ち切った理由 riyu・向き直った角度 tsuibi・狙いを固定したか kotei・終えたか owari）・"
			.. "最後に出した横へかわす型の移動 kawashi（#194。左と右へ動ける距離 hidari・migi・選んだ側 gawa（動かなければ無し）・"
			.. "計画 keikaku・打ち切った距離 kyoka・動いた距離 ugoita・打ち切った理由 riyu・終えたか owari）・"
			.. "追う境界のある個体なら oiKyokai（#159。効かせているか yuko・外す距離 deru・戻す距離 modoru・最後の判断で外だった"
			.. "プレイヤーの名前 soto・出撃メンバーごとの今の軸の距離 s。境界の無い個体には無い）・"
			.. "骨の体の個体なら組んだ体の型紙の ID karada（代役なら借りた型紙。#143）と流している待機と移動のモーション ido"
			.. "（Idle・Run）と被弾の反応のモーション hannoMotion（Flinch・Knockback・Launch・Down・GetUp）、"
			.. "当たりの半径 hankei（武器を持たない R15 の体で測る。#143））を JSON で返す",
		function()
			local points = memberPoints()
			local now = os.clock()
			local list = {}
			for id, kotai in kotaiOf do
				local position = kotai.root.Position
				local distance = Jittaikaken.nearestDistance({ x = position.X, z = position.Z }, points)
				local lastHit = kotai.lastHit
				local look = kotai.root.CFrame.LookVector
				local kosenAiteId = JoninService.joninAiteOf(id)
				local kosenAite = if kosenAiteId then kotaiOf[kosenAiteId] else nil
				local kosenKyori: number? = nil
				local kosenShomen: boolean? = nil
				if kosenAite then
					local dx = kosenAite.root.Position.X - position.X
					local dz = kosenAite.root.Position.Z - position.Z
					kosenKyori = round(math.sqrt(dx * dx + dz * dz))
					kosenShomen = KosenFuri.shomenKa(look.X, look.Z, dx, dz)
				end
				local track = if kotai.run then kotai.run.track else nil
				local motion = if track and track.IsPlaying
					then {
						id = tonumber(string.match(track.Animation.AnimationId, "^rbxassetid://(%d+)$")),
						content = track.Animation.AnimationId,
						position = math.floor(track.TimePosition * 100 + 0.5) / 100,
						speed = math.floor(track.Speed * 100 + 0.5) / 100,
					}
					else nil
				table.insert(list, {
					id = id,
					gun = kotai.gun,
					nafuda = Appearance.nameTagTextOf(kotai.model),
					engun = JoninKotaiService.engunDumpOf(id, kotai.gun),
					health = round(kotai.humanoid.Health),
					maxHealth = round(kotai.humanoid.MaxHealth),
					-- 倒れている間は反応を出さない（#99）
					hanno = if kotai.dying then nil else Hanno.kindOf(kotai.body),
					oshi = Hanno.oshiKirokuOf(kotai.body, now),
					hirumi = Hanno.hirumiKirokuOf(kotai.body, now),
					-- 体の反応の格（Shuryo・Jonin。のけぞりの窓と無双の最終段の吹き飛びの種類。Jonin.shuryoKakuKa。#243）
					kaku = kotai.body.futtobi,
					-- 味方軍の将の当たりで止まらないか（首領の格か強敵。#685。敵軍の将だけ）
					tomaranai = if kotai.gun == "Tekigun" then JoninKotaiService.mikataDeTomaranai(id) else nil,
					taeru = if kotai.run
							and kotai.run.taeruMade
							and now < kotai.run.taeruMade
						then math.round((kotai.run.taeruMade - now) * 100) / 100
						else nil,
					ukase = kotai.body.ukaseNaoshi,
					semeUke = kotai.semeUke,
					dying = if kotai.dying then true else nil,
					taoreta = if kotai.taoretaAt then round(now - kotai.taoretaAt) else nil,
					nokoshi = kotai.nokoshi,
					position = { round(position.X), round(position.Y), round(position.Z) },
					distance = if distance then round(distance) else nil,
					target = if kotai.target then kotai.target.Name else nil,
					-- 狙う相手へ近づいて止まる位置（最後の判断。x, z）と、同じ相手を狙う敵軍の将どうしで分けた向き（#196）
					semeSaki = if kotai.target and kotai.semeSaki
						then { round(kotai.semeSaki.x), round(kotai.semeSaki.z) }
						else nil,
					semeNarabi = if kotai.target then Kasanari.shoSemeYosuOf(kotai.model) else nil,
					erabi = kotai.erabi,
					kankaku = Kata.kankakuDumpOf(kotai.kankaku),
					kataByo = kotai.kataByo,
					kata = if kotai.run then kotai.run.id else nil,
					furi = if kotai.run and kotai.run.furi then true else nil,
					kosenFuri = if kotai.run and kotai.run.kosen then true else nil,
					kosenAite = JoninService.joninAiteOf(id),
					kosenFuriMachi = if kotai.kosenFuriAt then round(kotai.kosenFuriAt - now) else nil,
					-- 体の向き（敵のガードの正面の判定が読む HumanoidRootPart の向き。+Z から +X へ回る角度、度）と、上忍同士の戦いの
					-- 相手の個体までの水平の距離と、相手が今の向きの正面にいるか（相手の個体が出ていなければ nil。#102）
					muki = math.round(math.deg(math.atan2(look.X, look.Z))),
					kosenKyori = kosenKyori,
					kosenShomen = kosenShomen,
					kataKyoten = if kotai.run then kotai.run.kyoten else nil,
					kyotenKogeki = if kotai.kyotenKogeki
						then { kyoten = kotai.kyotenKogeki.kyoten, kamae = kotai.kyotenKogeki.kamae }
						else nil,
					seme = if EnemyService.semeKazuOf(id) > 0 then EnemyService.semeKazuOf(id) else nil,
					motion = motion,
					karada = kotai.hone,
					hankei = round(kotai.radius),
					ido = if kotai.ido then kotai.ido.item else nil,
					hannoMotion = if kotai.ido then kotai.ido.hannoItem else nil,
					fumikomi = fumikomiOf(kotai),
					kawashi = kawashiOf(kotai),
					oiKyokai = oiKyokaiYosuOf(kotai),
					lastHit = if lastHit
						then {
							kata = lastHit.kata,
							target = lastHit.target,
							result = lastHit.result,
							amount = round(lastHit.amount),
							health = if lastHit.health then round(lastHit.health) else nil,
						}
						else nil,
				})
			end
			table.sort(list, function(a, b)
				return a.id < b.id
			end)
			return HttpService:JSONEncode(list)
		end
	)
	DebugCommand.register(
		"DumpHamari",
		"",
		"はめの見張り（#108）の今の状態（動けなかった秒 tsumi・窓の中で構えで防いだ当たりの数 guard（guardKaisu 回で用意する）・続けて動ける秒 jiyu・用意の間か junbi・無敵の間か muteki・はめの待ちの残り machi・抽選の待ちの残り chusen・反応が"
			.. "プレイヤーの攻撃で始まったか hannoPlayer）と、出来事の記録（Junbi 用意した / Okita〜 反応の種類の途中で立った / Dashita 出した / Machi 待ちで見送った / Kaiho "
			.. "解放された / Todokanai 相手が離れた / Kigen 切れた / Yameta 撤退か AI 停止）を返す（確認用）",
		function()
			local now = os.clock()
			local list = {}
			for id, kotai in kotaiOf do
				local jotai = kotai.hamari
				local params = hamariOf(id)
				if jotai and params then
					local machiAt = kotai.hamariMachi
					local chusenAt = kotai.machi[params.Kata]
					table.insert(list, {
						id = id,
						tsumi = round(jotai.tsumi),
						guard = Hamari.guardKazu(tekiGuardByo.hamari or Config.TekiGuard.Hamari, jotai, now),
						guardKaisu = (tekiGuardByo.hamari or Config.TekiGuard.Hamari).Kaisu,
						jiyu = round(jotai.jiyu),
						junbi = jotai.junbi ~= nil,
						muteki = JoninService.isMuteki(id),
						machi = if machiAt then math.max(0, round(machiAt - now)) else 0,
						chusen = if chusenAt then math.max(0, round(chusenAt - now)) else 0,
						hannoPlayer = kotai.hannoPlayer,
						-- 倒れている間は反応を出さない（#99）
						hanno = if kotai.dying then nil else Hanno.kindOf(kotai.body),
						kata = if kotai.run then kotai.run.id else nil,
					})
				end
			end
			return HttpService:JSONEncode({ now = round(now), kotai = list, kiroku = hamariKiroku })
		end
	)
	DebugCommand.register(
		"SetTairyokuWaza",
		"<キャラクター ID> <型 ID|off|default> [割合] [距離]",
		"出ている将に、体力で 1 度だけ出す型（#693。Config.luau の Kata 節の TairyokuWaza）を持たせる。割合（0〜1。省くと 0.3）を"
			.. "切ると、距離（スタッド。省くと 20）の中のプレイヤーへ、次の技として出す。割合に 1.1 を渡すと、体力が減っていなくても"
			.. "すぐ出す。off は行を外し、default は Config の行へ戻す。どれも「出した」の印を消すので、もう一度出せる。"
			.. "その出撃の間だけ効く。4 つの仕組みを 1 つで見る試験用の型は KariOugiShiken（人物の動きは無い）。"
			.. "結果は DumpKataOugi と DumpKataOki で読む（確認用。返り値は ASCII）",
		function(id, kataId, wariai, todoku)
			if type(id) ~= "string" or not JoninService.get(id) then
				return `NotFound id={tostring(id)}`
			end
			local gyo: Config.TairyokuWazaDef? = nil
			if kataId == "default" then
				JoninKotaiService.tairyokuKari[id] = nil
			else
				if kataId ~= "off" then
					if type(kataId) ~= "string" or not Kata.get(kataId) then
						return `NotFound kata={tostring(kataId)}`
					end
					gyo = {
						Kata = kataId,
						Wariai = if wariai ~= nil then DebugCommand.toNumber(wariai, "割合") else 0.3,
						Todoku = if todoku ~= nil then DebugCommand.toNumber(todoku, "距離") else 20,
					}
				end
				JoninKotaiService.tairyokuKari[id] = { gyo = gyo }
			end
			JoninKotaiService.tairyokuDashita[id] = nil
			local ima = JoninKotaiService.tairyokuGyoOf(id)
			return if ima
				then `id={id} kata={ima.Kata} wariai={ima.Wariai} todoku={ima.Todoku}`
				else `id={id} kata=nashi`
		end
	)
	DebugCommand.register(
		"DumpKataOugi",
		"[reset]",
		"奥義の共通の仕組み（#693）の今の様子と記録を JSON で返す（値は ASCII だけ）。sho は体力で出す型の行を持つ出ている将ごとの、"
			.. "型 kata・割合 wariai・距離 todoku・体力 health と上限 max・この出撃で出したか dashita・今出す番か ban・無敵の理由 muteki・"
			.. "出している型 run。kiroku は最近 60 件の出来事 koto（Okita〜 反応の途中で立った / Dashita 体力で出した（予備動作 yobi・"
			.. "判定の終わり owari の秒） / Sumi 予備動作が明けて「出した」と覚えた / Yameta 予備動作の間にやめた（もう一度出す） / "
			.. "Yocho 順に出る予兆を描いた（判定の番号 ban・型の始めからの秒 byo・消す秒 made） / Daisho 代償を払った（前後の体力 "
			.. "mae・ato と、残っていた無敵の理由 muteki））。続けて置く当たりは DumpKataOki。reset で記録を消す",
		function(value)
			if value == "reset" then
				table.clear(JoninKotaiService.ougiKiroku)
				return "reset"
			end
			local sho = {}
			for id, kotai in kotaiOf do
				local gyo = JoninKotaiService.tairyokuGyoOf(id)
				local jonin = JoninService.get(id)
				if gyo and jonin then
					table.insert(sho, {
						id = id,
						kata = gyo.Kata,
						wariai = gyo.Wariai,
						todoku = gyo.Todoku,
						health = round(jonin.health),
						max = round(jonin.stats.MaxHealth),
						dashita = JoninKotaiService.tairyokuDashita[id] == true,
						ban = JoninKotaiService.tairyokuBanOf(kotai) ~= nil,
						muteki = JoninService.mutekiRiyuOf(id),
						run = if kotai.run then kotai.run.id else nil,
						dying = if kotai.dying then true else nil,
					})
				end
			end
			return HttpService:JSONEncode({ sho = sho, kiroku = JoninKotaiService.ougiKiroku })
		end
	)
	DebugCommand.register(
		"DumpYochoRireki",
		"[件数|reset]",
		"将の大技（無双。MusouHatsudo の型）の予兆の記録（#202 の計測用）を JSON で返す（値は ASCII だけ）。直近の件数（省くと全部。"
			.. "上限は Config の Kata 節の YochoRirekiMax）を古い順に、将の ID jonin・型 ID kata・予兆の開始のサーバー時刻 at・"
			.. "今から何秒前か mae・予兆の長さ nagasa・判定の出ている秒 active・出した位置 ichi・同じ軍の 1 つ前の大技の予兆の開始からの秒 "
			.. "kankaku・同じ軍のほかの将の大技と重なっている数（予兆どうし yocho、判定の終わりまでどうし atari。返した件数の中で数える）。"
			.. "reset を渡すと記録を消す（出撃をまたいで残るので、測る前に消す）",
		function(value)
			local YochoRireki = require(ReplicatedStorage.Shared.YochoRireki)
			local rireki = JoninKotaiService.yochoRireki
			if value == "reset" then
				local kensu = #rireki.list
				YochoRireki.kesu(rireki)
				return HttpService:JSONEncode({ reset = kensu })
			end
			-- 時刻と秒は 0.01 秒まで
			local function maru(byo: number): number
				return math.round(byo * 100) / 100
			end
			local now = workspace:GetServerTimeNow()
			local chokkin =
				YochoRireki.chokkin(rireki, if value ~= nil then DebugCommand.toNumber(value, "件数") else nil)
			local kasanari = YochoRireki.kasanariOf(chokkin)
			local list = {}
			for index, kiroku in chokkin do
				local kankaku = kasanari[index].kankaku
				table.insert(list, {
					jonin = kiroku.jonin,
					gun = kiroku.gun,
					kata = kiroku.kata,
					at = maru(kiroku.at),
					mae = maru(now - kiroku.at),
					nagasa = maru(kiroku.nagasa),
					active = maru(kiroku.active),
					ichi = { round(kiroku.x), round(kiroku.z) },
					kankaku = if kankaku then maru(kankaku) else nil,
					yocho = kasanari[index].yocho,
					atari = kasanari[index].atari,
				})
			end
			return HttpService:JSONEncode({ now = maru(now), max = rireki.max, kensu = #rireki.list, list = list })
		end
	)
	DebugCommand.register(
		"DumpKataKazu",
		"[reset|キャラクター ID...]",
		"上忍と首領の個体が出し始めた型の数を 1 行で返す（#332 の確認用。値は ASCII だけ。KataKazoe.luau）。判定のある型も、"
			.. "単騎・部隊の交戦の見た目だけの型も、UseKata の型も数える。形は「byo=60.0 KariRei=ReiKaeshi:4,ReiMawari:1,ReiNagi:5 "
			.. "KariYui=- ugokiNashi=0」。byo は数え始めてからの秒、人物ごとに型 ID:回数（ID の順）、出していない人物は -。"
			.. "人物ごとの骨の動き（個体の UgokiMei）を書かなかった型（上忍の共通の型など）は回数の後ろに !、書いた名前が型 ID と"
			.. "違う型は「型 ID:回数/名前」。ugokiNashi は、並べた人物が骨の動きを書かずに出した型の回数の合計。"
			.. "キャラクター ID を渡すとその人物だけを渡した順に、省くと出した人物の全員を ID の順に並べる。"
			.. "reset を渡すと数え直す（出撃をまたいで残るので、測る前に消す）",
		function(...)
			local KataKazoe = require(ReplicatedStorage.Shared.KataKazoe)
			local hyo = JoninKotaiService.kataKazoe
			local ids: { string } = {}
			for _, value in { ... } do
				table.insert(ids, tostring(value))
			end
			if ids[1] == "reset" then
				return `reset={KataKazoe.kesu(hyo, os.clock())}`
			end
			return KataKazoe.matomeOf(hyo, os.clock(), if #ids > 0 then ids else nil)
		end
	)
	DebugCommand.register(
		"ResetHamari",
		"<キャラクター ID> [動けなかった秒] [防いだ回数]",
		"はめの見張り（#108）の状態とはめの待ちと記録を消す（抽選の待ちは残す）。秒を渡すと、動けなかった秒の合計をその値から数える。回数を渡すと、"
			.. "今防いだものとして窓の中の防いだ当たりをその数から数える（確認用）",
		function(id, tsumi, guardKaisu)
			local kotai = if type(id) == "string" then kotaiOf[id] else nil
			local params = if kotai then hamariOf(kotai.id) else nil
			if not kotai or not params then
				return `{tostring(id)} ははめの見張りを持つ個体として出ていない`
			end
			local jotai = Hamari.new()
			jotai.tsumi = tonumber(tsumi) or 0
			jotai.guard = table.create(tonumber(guardKaisu) or 0, os.clock())
			kotai.hamari = jotai
			kotai.hamariMachi = nil
			table.clear(hamariKiroku)
			return `{kotai.id} のはめの見張りを {jotai.tsumi} 秒から数える`
		end
	)
	DebugCommand.register(
		"DumpTekiGuard",
		"[reset]",
		"敵のガード（#108）の状態と数を JSON で返す。kotai は出ている敵軍の個体ごとの階級 kaikyu・開始率 ritsu・反応の猶予の間か yotei・構えの残り kamae（秒）・次に引けるまで tsugi（秒）。"
			.. "kazu はキャラクターごとの数（引いた回数 kikai と ataru・hazure、構えた回数 kamae、構える前に消えた kieta、防いだ当たり fuseida、同じ命中の重複 choufuku、構えの間に正面の外から受けた soku、"
			.. "構えられなかった理由ごとの dekinai、反撃に出した型ごとの hangeki、届く型が無くふだんの決まりへ戻した hangekiNashi、最後の構えの実際の秒 saigoByo（反撃へ渡す Tsunagi を含む。最大 saidai）と解く判断までの秒 saigoKetteiByo と防いだ数 saigoFuseida、"
			.. "最後の反撃の判断の結果 saigoHangeki（型の ID か Nashi）とその時の次の型までの秒 saigoTsugiKata）。kotai の nextKata は次の型を選べる時刻までの秒。reset で数を消す",
		function(value)
			if value == "reset" or value == true then
				table.clear(tekiGuardKazu)
			end
			local now = os.clock()
			local list = {}
			for id, kotai in kotaiOf do
				local jotai = kotai.tekiGuard
				local jonin = JoninService.get(id)
				if jotai and jonin then
					table.insert(list, {
						id = id,
						kaikyu = TekiGuard.kaikyuOf(Config.TekiGuard, id, jonin.shuryo == true),
						ritsu = Kamae.ritsuOf(id, jonin.shuryo == true, kotai.gun == "Mikatagun"),
						yotei = jotai.yoteiAt ~= nil,
						kamae = if TekiGuard.kamaeChu(jotai, now)
							then math.round(((jotai.kamaeMade :: number) - now) * 100) / 100
							else 0,
						tsugi = math.max(0, math.round((jotai.tsugiAt - now) * 100) / 100),
						nextKata = math.round((kotai.nextKataAt - now) * 100) / 100,
					})
				end
			end
			table.sort(list, function(a, b)
				return a.id < b.id
			end)
			return HttpService:JSONEncode({
				kotai = list,
				kazu = tekiGuardKazu,
				saidai = TekiGuard.saidaiByo(Config.TekiGuard),
			})
		end
	)
	DebugCommand.register(
		"SetTekiGuard",
		"<キャラクター ID|all> <率（0〜1）|default>",
		"敵のガード（#108）の開始率を上書きする。default で Config.luau の TekiGuard 節に戻す。キャラクター ID の上書きが all より先に効く（テストプレイを止めれば消える）",
		function(id, value)
			if type(id) ~= "string" then
				error("キャラクター ID か all で指定する", 0)
			end
			if value == "default" then
				tekiGuardRitsu[id] = nil
				return `{id} の敵のガードの開始率を Config に戻した`
			end
			local ritsu = DebugCommand.toNumber(value, "率")
			if ritsu < 0 or ritsu > 1 then
				error("率は 0 以上 1 以下", 0)
			end
			tekiGuardRitsu[id] = ritsu
			return `{id} の敵のガードの開始率を {ritsu} にした`
		end
	)
	DebugCommand.register(
		"SetTekiGuardByo",
		"<継続の秒|default> [解いてから次に引けるまでの秒] [反応の猶予の秒] [はめへ進む回数] [数える窓の秒] [防いだら残す秒] [始めてからの上限の秒]",
		"敵のガード（#108）の構えの継続の上限・解除の間隔・反応の猶予と、防いだ当たりではめの用意へ進む回数と窓を上書きする。default で Config.luau の TekiGuard 節に戻す（テストプレイを止めれば消える）",
		function(value, kankaku, hanno, kaisu, mado, iji, joshi)
			table.clear(tekiGuardByo)
			if value ~= "default" then
				tekiGuardByo.keizoku = DebugCommand.toNumber(value, "継続の秒")
				tekiGuardByo.kankaku = if kankaku ~= nil then DebugCommand.toNumber(kankaku, "間隔の秒") else nil
				tekiGuardByo.hanno = if hanno ~= nil then DebugCommand.toNumber(hanno, "猶予の秒") else nil
				tekiGuardByo.iji = if iji ~= nil then DebugCommand.toNumber(iji, "残す秒") else nil
				tekiGuardByo.joshi = if joshi ~= nil then DebugCommand.toNumber(joshi, "上限の秒") else nil
				if kaisu ~= nil and mado ~= nil then
					tekiGuardByo.hamari = {
						Kaisu = DebugCommand.toNumber(kaisu, "回数"),
						Mado = DebugCommand.toNumber(mado, "窓の秒"),
					}
				end
			end
			local params = Config.TekiGuard
			local hamari = tekiGuardByo.hamari or params.Hamari
			return `敵のガードの継続 {tekiGuardByo.keizoku or params.Keizoku} 秒、間隔 {tekiGuardByo.kankaku or params.Kankaku} 秒、猶予 {tekiGuardByo.hanno or params.Hanno} 秒、はめ {hamari.Mado} 秒 {hamari.Kaisu} 回`
		end
	)
	DebugCommand.register(
		"TekiGuardKamae",
		"<キャラクター ID> [秒]",
		`敵軍の上忍か首領の個体に、抽選なしで敵のガード（#108）の構えを取らせる。秒の既定は {Config.TekiGuard.Keizoku}。SetJoninAI false の間も動く。型や反応の最中は構えない（確認用）`,
		function(id, seconds)
			local kotai = if type(id) == "string" then kotaiOf[id] else nil
			if not kotai or not kotai.tekiGuard then
				return `{tostring(id)} は敵軍の個体として出ていない`
			end
			local byo = if seconds ~= nil then DebugCommand.toNumber(seconds, "秒") else Config.TekiGuard.Keizoku
			if byo <= 0 then
				error("秒は 0 より大きい数", 0)
			end
			local now = os.clock()
			local riyu = kamaerarenaiRiyu(kotai, now)
			if riyu then
				return `{kotai.id} は構えられない（{riyu}）`
			end
			Kamae.yameru(kotai, now)
			Kamae.hajimeru(kamaeYado, kotai, now, byo)
			return `{kotai.id} が {byo} 秒構えた`
		end
	)
	DebugCommand.register(
		"HeiSemeJonin",
		"<キャラクター ID> <部隊 ID> [回数]",
		"出ている上忍か首領の個体に、部隊の下忍の体の 1 撃を、斬りかかりと同じ受け口（semeAtaru。威力は JoninService.semeDamageOf）で"
			.. "回数（既定 1）だけ当てる（確認用。#214 の PM判断 2026-12-01。付いてくる人物の部隊の兵が敵将の残りの体力を 1 より下へ"
			.. "減らさないことを、兵が自分から斬りかかる場面を待たずに確かめる。攻撃元は個体の正面 4 スタッド。"
			.. "DumpJoninHidame の moto の Hei:<部隊 ID> で読む）",
		function(id, butaiId, kaisu)
			local kotai = if type(id) == "string" then kotaiOf[id] else nil
			if not kotai then
				return `{tostring(id)} は個体として出ていない`
			end
			if type(butaiId) ~= "string" then
				error("部隊 ID を渡す", 0)
			end
			local n = if kaisu ~= nil then DebugCommand.toNumber(kaisu, "回数") else 1
			local atatta = 0
			for _ = 1, n do
				local origin = kotai.root.Position + kotai.root.CFrame.LookVector * 4
				if JoninKotaiService.semeAtaru(kotai, butaiId, origin, kotai.model) then
					atatta += 1
				end
			end
			return `{kotai.id} に部隊 {butaiId} の兵の 1 撃を {n} 回のうち {atatta} 回当てた（体力 {kotai.humanoid.Health}）`
		end
	)
	DebugCommand.register(
		"SetEngun",
		"<on|off>",
		"味方軍の上忍と首領の個体が、近くで実戦の最中の敵軍の将の個体へ加勢に入り、部隊を率いる敵軍の将へ味方軍の下忍の体が"
			.. "少数だけ斬りかかるか（#102 の PM判断 2026-11-21。既定は on。数値は Config.luau の Engun 節）。off で前の動き"
			.. "（味方軍の将は敵軍の下忍の体だけを狙う。兵は単騎の将にだけ斬りかかる）に戻して比べる。"
			.. "DumpJoninKotai の target と engun で確かめる（確認用）",
		function(value)
			JoninKotaiService.engunYuko = value == true or value == "true" or value == "on"
			if not JoninKotaiService.engunYuko then
				table.clear(JoninKotaiService.engunWaku)
			end
			return `近くの味方への加勢: {if JoninKotaiService.engunYuko then "on" else "off"}`
		end
	)
	DebugCommand.register(
		"SetTekiHeiNerai",
		"<on|off>",
		"部隊を率いる敵軍の上忍と首領の個体が、出撃メンバーを狙えない間に味方軍の下忍の体を狙って型で戦うか（#102 の PM判断 2026-11-15。"
			.. "既定は on）。off で前の動き（出撃メンバーだけを狙い、いなければ戻る位置に立つ）に戻して比べる。単騎の上忍は on でも off でも"
			.. "下忍の体を狙う。DumpJoninKotai の target と kata で確かめる（確認用）",
		function(value)
			tekiHeiNerai = value == true or value == "true" or value == "on"
			return `部隊を率いる敵軍の上忍と首領は、味方軍の下忍の体を{if tekiHeiNerai
				then "狙う"
				else "狙わない"}`
		end
	)
	DebugCommand.register(
		"SetKosenFuri",
		"<on|off>",
		"部隊の交戦で上忍どうしが戦う間の、個体の見た目だけの型（#102。Config.luau の KosenFuri 節）を出すかを切り替える。"
			.. "off で出している見た目だけの型をやめる。損害・待ち・位置・体の向きは on でも off でも同じ（相手の方へ向き直さず、"
			.. "相手が今の向きの正面にいるときだけ振る）。DumpJoninKotai の kosenAite・kosenFuri・kosenFuriMachi・muki・kosenKyori・kosenShomen で確かめる（確認用）",
		function(value)
			kosenFuriEnabled = value == true or value == "true" or value == "on"
			if not kosenFuriEnabled then
				local now = os.clock()
				for _, kotai in kotaiOf do
					if kotai.run and kotai.run.kosen then
						cancelRun(kotai, now)
					end
					kotai.kosenFuriAt = nil
				end
			end
			return `上忍どうしの見た目だけの型を{if kosenFuriEnabled then "出す" else "出さない"}`
		end
	)
	DebugCommand.register(
		"SetJoninAI",
		"<true|false>",
		"上忍と首領の個体が狙う相手に近づいて型を出すかと、敵軍の上忍と首領の秘計の判断を呼ぶかを切り替える。"
			.. "止めると出している型をやめ、個体は戻る位置へ戻る。止めても攻撃の反応と毒は進み、UseKata の型は出る（確認用）",
		function(value)
			aiEnabled = value == true or value == "true"
			if not aiEnabled then
				local now = os.clock()
				for _, kotai in kotaiOf do
					cancelRun(kotai, now)
					Kamae.yameru(kotai, now)
					yameKyotenKogeki(kotai)
					setTarget(kotai, nil)
				end
			end
			return `上忍と首領の AI を{if aiEnabled then "再開した" else "止めた"}`
		end
	)
	DebugCommand.register(
		"DumpNami",
		"",
		"最後に走らせた同心円の衝撃波（逢魔刻。#108）の記録を JSON で返す。型 kata・外周の半径 gaishu・外周へ着く予定の秒 yotei・実際に着いた秒 owari"
			.. "（型をやめたら yameta）・波が届いた相手 atari（名前 aite・波が出てからの秒 byo・その時の波の先の半径 hankei・中心からの距離 kyori・"
			.. "結果 result・被害 amount・壁の向こうで当てなかったら saegirareta。1 人 1 行）。波がまだ無ければ null",
		function()
			return HttpService:JSONEncode(namiKiroku)
		end
	)
	DebugCommand.register(
		"SetOiKyokai",
		"[on|off|default]",
		"追う境界（#159 の PM判断 2026-11-20 15:45。Config.luau の Kata 節の OiKyokai）を効かせるかを切り替える。配置の部隊の oiKyokai を"
			.. "持つ将（Iga2Shin の七の砦の岩爺・咲耶・狐白の仮の役）は、on の間、七の砦から六の砦へ向かう軸の上で Deru を超えた"
			.. "プレイヤーを狙う相手の候補から外し、Modoru を下回るまで外したままにする（候補がいなくなれば戻る位置へ戻る）。"
			.. "off の間は境界の無い個体と同じに狙う。default で Config の Yuko へ戻す。引数なしで今の値を返す。切り替えると、"
			.. "個体ごとの外だった記録を消す。体力・型・ダメージ・再起・追手は変えない。DumpJoninKotai の oiKyokai で確かめる。"
			.. "サーバーを立て直すと既定へ戻る（確認用）",
		function(value)
			if value ~= nil then
				if value == true or value == "true" or value == "on" then
					oiKyokaiYuko = true
				elseif value == false or value == "false" or value == "off" then
					oiKyokaiYuko = false
				elseif value == "default" then
					oiKyokaiYuko = OI_KYOKAI_KITEI
				else
					error(`on・off・default のどれかで指定する（{tostring(value)}）`, 0)
				end
				for _, kotai in kotaiOf do
					kotai.oiKyokaiSoto = nil
				end
			end
			local ids: { string } = {}
			for id, kotai in kotaiOf do
				if kotai.oiKyokai then
					table.insert(ids, id)
				end
			end
			table.sort(ids)
			local params = Config.Kata.OiKyokai
			return `将が追う境界は {if oiKyokaiYuko then "on" else "off"}（既定は {if OI_KYOKAI_KITEI
				then "on"
				else "off"}。外す距離 {if params then params.Deru else "-"}・戻す距離 {if params
				then params.Modoru
				else "-"}。境界のある個体: {if #ids > 0 then table.concat(ids, "・") else "なし"}）`
		end
	)
	DebugCommand.register(
		"SetKariKata",
		"[on|off]",
		"伊賀2 の襲来側の仮の役（KariSakuya・KariKohaku・KariGanzi と七の砦の …Ato）が、試験用の型（#194 の PM判断 2026-11-20 11:45。"
			.. "Config.luau の Kata 節の Kari。咲耶の投げと口寄せ・岩爺の術・狐白の変わり身の 4 つ）を"
			.. "今の型に加えて抽選と敵のガードの反撃で出すかを切り替える。既定は off（Iga2Shin だけ出撃から on）。"
			.. "人物の通常の 3 段・チャージ・乱舞（Kata 節の Kojin。2026-11-24）は on でも off でも出す（共通の刀の型へは戻らない）。"
			.. "on にすると、出ている個体も次に型を選ぶときから加え、off にすると出している試験用の型をやめる。引数なしで今の値を返す。"
			.. "on の間は、咲耶と岩爺の仮の役の右手の刀を見えなくし（on の間に出た個体も）、off で戻す。"
			.. "返り値に、仮の役ごとの試験用の型の ID を添える。1 つずつ見るのは UseKata（off のままでも出せる）。"
			.. "サーバーを立て直すと off に戻る（確認用）",
		function(value)
			if value ~= nil then
				kariKata = value == true or value == "true" or value == "on"
				local now = os.clock()
				for id, kotai in kotaiOf do
					local run = kotai.run
					if kariKata then
						-- 入れた時にいる個体のクリップも先に読み込む（最初の型の始めが止まって見えないように）
						local jonin = JoninService.get(id)
						if jonin and not kotai.dying then
							preloadKata(kotai, jonin)
						end
						-- 咲耶と岩爺の仮の役は、右手の代役の刀を見えなくする
						bukiWoKakusu(kotai)
					else
						bukiWoModosu(kotai)
						if run and Kata.kariYakuOf(run.id) then
							cancelRun(kotai, now)
						end
					end
				end
			end
			return `仮の役の試験用の型は {if kariKata then "on" else "off"}（{kariKataIchiran()}）`
		end
	)
	DebugCommand.register(
		"UseKata",
		"<キャラクター ID> <型 ID> [相手の名前|-] [向き（度）]",
		"上忍か首領の個体に型を1回出させる。相手の名前（敵軍はプレイヤー名、味方軍は敵軍の下忍の名前）を渡すと"
			.. "その相手へ、省くか - なら一番近い相手へ向けて出す。首領だけの型は首領だけが出せる。SetJoninAI false でも出す（確認用）。"
			.. "仮の役の試験用の型（#194。SetKariKata の返り値に一覧）は、SetKariKata が off でもその仮の役に出せる。"
			.. "向き（度）を渡すと、相手の方から上から見て時計回りにその角度だけ回した向きへ出す（0 で正面、90 で左側、-90 で右側、"
			.. "180 で背中を相手に見せる。相手への追従はしない。撮影用で、SetJoninAI false の間だけ）",
		function(id, kataId, aiteName, muki)
			local jonin = if type(id) == "string" then JoninService.get(id) else nil
			if not jonin then
				return `{tostring(id)} は出撃したステージの上忍と首領にいない`
			end
			local entry = if type(kataId) == "string" then Kata.get(kataId) else nil
			if not entry then
				error(`型 ID は {table.concat(kataIds(), "、")} のどれか（{tostring(kataId)}）`, 0)
			end
			if entry.shuryo and not jonin.shuryo then
				return `{entry.id} は首領だけの型なので、{jonin.displayName} は出せない`
			end
			if not Kata.kariDaseru(jonin.id, entry.id) then
				return `{entry.id} は {tostring(Kata.kariYakuOf(entry.id))} の仮の役だけの試験用の型なので、{jonin.displayName} は出せない`
			end
			local kakudo: number? = if muki ~= nil then DebugCommand.toNumber(muki, "向き") else nil
			if kakudo and aiEnabled then
				return "向きの指定は SetJoninAI false の間だけ使える（撮影用）"
			end
			local kotai = kotaiOf[jonin.id]
			if not kotai or kotai.dying then
				return `{jonin.displayName} の個体が出ていない`
			end
			local aite = aiteOf(kotai)
			if not aite then
				return `{jonin.displayName} の軍の個体には戦う相手がいない`
			end
			local now = os.clock()
			if Hanno.busy(kotai.body, now) then
				return `{jonin.displayName} は攻撃を受けた反応の最中（{Hanno.kindOf(kotai.body)}）`
			end
			-- 上忍どうしの見た目だけの型は、やめてから出す（on でも off でも同じに出せる。#102）
			if kotai.run and kotai.run.kosen then
				cancelRun(kotai, now)
			end
			local running = kotai.run
			if running then
				return `{jonin.displayName} は型 {running.id} を出している最中`
			end
			local name = if aiteName ~= nil and aiteName ~= "-" then tostring(aiteName) else nil
			local here = kotai.root.Position
			local chosen: HitShape.Target<Instance>? = nil
			local best = math.huge
			for _, target in aite.list() do
				local at: Vector3 = target.position
				local distance = Vector3.new(at.X - here.X, 0, at.Z - here.Z).Magnitude
				if (name == nil or target.ref.Name == name) and distance < best then
					chosen, best = target, distance
				end
			end
			if not chosen then
				return if name
					then `{name} は {jonin.displayName} の戦う相手にいないか、倒れている`
					else `{jonin.displayName} の戦う相手がいない`
			end
			setTarget(kotai, chosen.ref)
			local saki: Vector3, sakiRef: Instance? = chosen.position, chosen.ref
			if kakudo then
				-- 相手の方から回した向きの先を狙う位置にし、相手の体は渡さない（追従で相手の方へ向き直らない）
				local look = kotai.root.CFrame.LookVector
				local dx, dz = saki.X - here.X, saki.Z - here.Z
				if best < 1e-3 then
					dx, dz = look.X, look.Z
				end
				local mx, mz = Kata.mawasu(dx, dz, kakudo)
				saki, sakiRef = Vector3.new(here.X + mx, saki.Y, here.Z + mz), nil
			end
			startRun(kotai, jonin, entry, saki, aite, now, sakiRef)
			-- 型の速さ（将の強さの組の欄 KataHayasa。#426）が 1 でない将は、速さと、写した後の全体の秒も返す
			local hayasa = Kata.hitoHayasaOf(jonin.id, jonin.tsuyosa)
			local timeline = Kata.timelineOf(entry.def, jonin.stats.AttackSpeed, hayasa)
			local yobiDosa = round(timeline.Startup)
			local away = round(best)
			local mukiBun = if kakudo then `、相手の方から {kakudo} 度回した向き` else ""
			local function marume(value: number): number
				return math.floor(value * 1000 + 0.5) / 1000
			end
			local hayasaBun = if hayasa ~= 1
				then `、型の速さ {hayasa} 倍で予備動作 {marume(timeline.Startup)} 秒・全体 {marume(
					ActionState.duration(timeline)
				)} 秒`
				else ""
			return `{jonin.displayName} が {chosen.ref.Name} へ型 {entry.id} を出した（予備動作 {yobiDosa} 秒、{away} スタッド先{mukiBun}{hayasaBun}）`
		end
	)
end

-- 倒れてからの寿命の後も残している首領の体のキャラクター ID（窓口 DumpKetchaku。#126）
-- 将 id の個体に、人物の型 kataId を今の向きの前へ 1 回出させる（#410。段の表の shikiJonin の行の欄 kata。弁天の祝詞）。
-- 個体が出ていない・倒れかけ・型を出している最中・のけぞりの最中・戦う相手の軍が無い・型が無いときは出さずに false
function JoninKotaiService.kataWoDasaseru(id: string, kataId: string): boolean
	local kotai = kotaiOf[id]
	local jonin = JoninService.get(id)
	local entry = Kata.get(kataId)
	local now = os.clock()
	if not kotai or kotai.dying or not jonin or Jonin.isDefeated(jonin) or not entry then
		return false
	end
	if kotai.run or Hanno.busy(kotai.body, now) then
		return false
	end
	local aite = aiteOf(kotai)
	if not aite then
		return false
	end
	local root = kotai.root
	startRun(kotai, jonin, entry, root.Position + root.CFrame.LookVector * 5, aite, now, nil)
	return true
end

function JoninKotaiService.nokoshiOf(): { string }
	local list = {}
	for id, kotai in kotaiOf do
		if kotai.nokoshi then
			table.insert(list, id)
		end
	end
	table.sort(list)
	return list
end

-- 決着の演出の始めに、出ている個体の歩く先を消してその場で止める（#126）
function JoninKotaiService.tomeruAll()
	for _, kotai in kotaiOf do
		if not kotai.dying then
			Hanno.stopWalking(kotai.body)
		end
	end
end

-- 見せ場で戦場を止める始めに（#680）、出ている個体の型・構え・反撃・拠点の攻撃をやめさせ、その場で止める。型をここでやめるので、
-- 予約済みの判定は出ず（fireHit）、予備動作の範囲と光も残らない。狙っている相手は覚えたままにする
function JoninKotaiService.tomeruKata()
	local now = os.clock()
	for _, kotai in kotaiOf do
		if not kotai.dying then
			cancelRun(kotai, now)
			Kamae.yameru(kotai, now)
			kotai.hangeki = nil
			yameKyotenKogeki(kotai)
			Hanno.stopWalking(kotai.body)
		end
	end
end

-- 戦場を止めていた byo 秒だけ、次に型を選べる時刻と型ごとの待ちを後ろへずらす（#680）。止めている間に間隔が明けた将が、戻った瞬間に
-- 一斉に型を出さないようにする
function JoninKotaiService.zurasuKata(byo: number)
	for _, kotai in kotaiOf do
		kotai.nextKataAt += byo
		local furiAt = kotai.kosenFuriAt
		if furiAt then
			kotai.kosenFuriAt = furiAt + byo
		end
		for kataId, at in kotai.machi do
			kotai.machi[kataId] = at + byo
		end
	end
end

-- 守る人物の体の相手を登録する（nil で外す。TsuijuService が登録する。#159）
function JoninKotaiService.setGoeiAite(aite: GoeiAite?)
	JoninKotaiService.goeiAite = aite
end

function JoninKotaiService.start()
	local created = Instance.new("Folder")
	created.Name = JoninKotaiService.FOLDER
	created.Parent = workspace
	folder = created
	-- 飛んでいる個体の光線を、ほかの個体に当てない
	Hanno.excludeFolder(folder)

	JoninService.damaged:Connect(JoninKotaiService.onDamaged)
	JoninService.defeated:Connect(onDefeated)
	-- 見せ場で戦場を止める始めと終わり（#680）
	local SentoTomari = require(script.Parent.Parent.SentoTomari)
	SentoTomari.onHajime(JoninKotaiService.tomeruKata)
	SentoTomari.onOwari(JoninKotaiService.zurasuKata)
	-- 敵のガード（#108）。構えの正面で受ける入口と、プレイヤーの攻撃の段の開始ごとの抽選
	JoninService.setGuardProvider(tekiGuardWoUkeru)
	ActionService.started:Connect(onKogekiKikai)
	-- 相手の軍の下忍の体が、近くの単騎の上忍の個体へ斬りかかる（#102）
	EnemyService.setTankiProvider(tankiMatoList)
	-- 体の重なりをよける計算（#196。Kasanari.luau）に、倒れていない上忍と首領の個体（両軍）の体を渡す。敵軍の個体は、
	-- 狙っている相手の体も渡す（同じ相手を狙う敵軍の将どうしの止まる位置を分ける。味方軍の個体は渡さず、今までの動きのまま）
	Kasanari.register("Jonin", function(): { Kasanari.Karada }
		local list: { Kasanari.Karada } = {}
		for _, kotai in kotaiOf do
			if not kotai.dying and kotai.humanoid.Health > 0 then
				local p = kotai.root.Position
				-- 味方軍の個体は、敵軍の将の個体を狙っている間だけ相手を入れる（#361。同じ敵軍の将へ向かう味方軍の将どうしも、
				-- 相手の周りの角度をずらして囲む。下忍の体を狙っている間は今までどおり入れない）
				local target = if kotai.gun == "Mikatagun" and kotai.engunNerai == nil then nil else kotai.target
				local aite: Instance? = if target and target:IsA("Player") then target.Character else target
				table.insert(list, { key = kotai.model, x = p.X, z = p.Z, radius = kotai.radius, aite = aite })
			end
		end
		return list
	end)
	-- 出撃したら、上忍と首領の個体の雛形を先に作っておく（初めて出すときに出し入れを待たせない）
	StageService.started:Connect(function(info: StageService.StartInfo)
		-- 体力で出す型（#693）の「出した」の印と、窓口で差し替えた行は、出撃ごとに消す
		table.clear(JoninKotaiService.tairyokuDashita)
		table.clear(JoninKotaiService.tairyokuKari)
		table.clear(JoninKotaiService.ougiKiroku)
		-- 雛形を作る前に、ステージの本番の体の表を入れ替える（#193。付いてくる人物の体も同じ表を引く）
		-- （Stages はここで読む。トップレベルのローカルを増やさない）
		KaradaService.setStageKarada(require(ReplicatedStorage.Shared.Stages).karadaOf(info.stageId))
		-- 仮の役の試験用の型は、ステージの既定に合わせる（#194 の PM追記 2026-11-23。Kata 節の Kari の Stage。出撃ごとに
		-- 決め直すので、窓口の SetKariKata はその出撃の間だけ）
		kariKata = Kata.kariKiteiOf(info.stageId)
		-- 敵軍の将のガードの率は、ステージの上書きがあればそれ（Config の TekiGuard 節の StageRitsu）
		Kamae.stageRitsu = Config.TekiGuard.StageRitsu[info.stageId]
		task.spawn(function()
			local list: { { id: string, gun: Gun.Gun } } = {}
			for _, jonin in JoninService.list() do
				table.insert(list, { id = jonin.id, gun = jonin.gun })
			end
			-- 途中で着く将の雛形も先に作る（#184）
			for _, entry in JoninService.tochakuMachiList() do
				table.insert(list, { id = entry.id, gun = entry.gun })
			end
			for _, item in list do
				local ok, err = pcall(templateOf, item.id, item.gun)
				if not ok then
					warn(`JoninKotaiService: {item.id} の個体の見た目を作れなかった: {err}`)
				end
			end
		end)
	end)
	-- 決着の演出の勝敗の理由を覚える（首領の撃破なら、倒れた首領の体を帯の終わりまで残す。#126）
	StageService.ketchaku:Connect(function(plan: Ketchaku.Plan)
		ketchakuPlan = plan
	end)
	StageService.phaseChanged:Connect(function(next: StagePhase.Phase)
		if next ~= "Battle" and next ~= "Ketchaku" then
			ketchakuPlan = nil
			despawnStanding()
			table.clear(spawnFailedAt)
		end
	end)
	registerDebugCommands()
	-- 骨の体の個体の歩きの寄せと待機と移動のモーションは、物理を進める前にフレームごとに進める（#143）。1体の失敗で
	-- ほかの個体を止めないよう、失敗した個体はそれをやめて警告する
	RunService.PreSimulation:Connect(function(dt: number)
		local now = os.clock()
		for _, kotai in kotaiOf do
			local ido = kotai.ido
			if ido then
				local ok, err = pcall(honeStep, kotai, ido, dt, now)
				if not ok then
					kotai.ido = nil
					warn(
						`JoninKotaiService: {kotai.id} の骨の体を進められなかったので、歩きの寄せと待機と移動のモーションをやめる: {err}`
					)
				end
			end
		end
	end)

	task.spawn(function()
		while true do
			task.wait(Config.Jittaikaken.Interval)
			-- 1回の失敗で出し入れが止まらないよう、失敗は警告にして次の間隔で続ける
			local ok, err = pcall(tick)
			if not ok then
				warn(`JoninKotaiService: 上忍と首領の個体を出し入れできなかった: {err}`)
			end
		end
	end)
end

return JoninKotaiService
