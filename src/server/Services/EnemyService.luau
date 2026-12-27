--!strict
-- 両軍の下忍の個体と、窓口で出した敵（下忍と上忍）の体・動き・被ダメージ。体はサーバーの Humanoid のモデル
-- （#15 の案A。描き方は #15 で決める）で、使い終えたら壊さずにプールへ返して使い回す（下の「プール」）。
-- 体を出すのは、実体化圏の下忍の個体（GeninKotaiService が両軍の部隊から出す。spawnKotai）と、
-- 窓口で出した敵（SpawnEnemy・SpawnEnemies）。戦闘のフェーズが終わったら（決着・ロビーへの帰還・全員の離脱）体をプールへ返す。
-- ここは Humanoid に依存する部分（体の生成とプール、歩き、攻撃を受けた反応、倒れる）だけを持ち、部隊から何人出すか・
-- 兵数の数え方は GeninKotaiService と ReplicatedStorage.Shared.GeninKotai が持つ。描き方が変わったら、ここを差し替える。
--
-- 軍
-- - 体ごとに軍を持つ。部隊の下忍の個体は部隊の軍、窓口で出した敵は敵軍
-- - 攻撃判定の対象（getTargets）は軍で絞る。プレイヤーの攻撃と味方軍の上忍・首領の型は敵軍の体にだけ、
--   秘計（大火計・爆破罠）は使った軍の相手の軍の体にだけ当たる
-- - 体はプレイヤーにもほかの体にもぶつからない（CollisionGroups の、敵軍は Enemy、味方軍は Mikatagun）。
--   体で押したり上に乗ったりしない
--
-- 動き
-- - 敵軍の体は、近くのプレイヤー（Config.luau の EnemyAI 節の AggroRange 以内。交戦中の部隊の個体は Zensen 節の
--   AggroRange 以内）へ近づいて攻撃するだけである。
--   プレイヤーへの攻撃は DamageService の被ダメージの窓口に渡す。重ならないよう、プレイヤーの手前で止まり、
--   ほかの体とも離れて囲む（立ち位置の計算は EnemySpacing）
-- - 斬り（プレイヤーへの攻撃と個体戦の攻撃。#99 の PM判断 2026-10-23。数値は Config.luau の Genin 節・Jonin 節、計算は
--   ReplicatedStorage.Shared.Fumikomi、体を動かすのは Combat/FumikomiDosa）は、相手の方を向いて止まり、攻撃のモーションを流し、
--   KiruMa 秒の斬る瞬間に当てる（モーションの頭で先に当てない。1回の斬りで当てるのは1体に1回）。斬る前の FumikomiJikan 秒で、
--   始めに向いた向きへ Fumikomi スタッド踏み込む（壁・道の障壁・その軍を止める落石の岩・崖の縁の手前で距離だけを打ち切り、
--   相手の体へ食い込む手前でも止める）。斬る瞬間に、踏み込んだ位置から AttackRange 以内で正面の扇（KiruKakudo）に相手がいれば
--   当て、避けた（離れた・横や後ろへ回った）相手には向き直って当てない。斬る前に攻撃を受けて反応した・倒れた・消えた体は
--   斬らない。斬りの最中は歩かない。攻撃のモーションが無い（ID が 0 の）間は、斬る瞬間に斬撃の仮エフェクト（Vfx.slash）を出す
-- - 味方軍の下忍の個体は、プレイヤーを狙わず、プレイヤーを攻撃しない（攻撃トークンの候補にも入らない）。
--   交戦中は、交戦の相手の部隊の敵軍の下忍の個体へ歩いて斬り合う（下の「交戦」）。近くの単騎の敵軍の上忍の個体には、
--   交戦していなくても斬りかかる（下の「単騎の上忍への斬りかかり」）
-- - 狙うプレイヤーがいない部隊の下忍の個体（味方軍はいつも）は、交戦していなくて単騎の上忍へ斬りかかってもいなければ、
--   部隊の位置（setHomeProvider で登録した関数で引く）の周りの自分の位置へ戻り、部隊について歩く。窓口で出した敵はその場に
--   とどまる。自分の位置の円がその部隊の軍を止める落石の岩の並びにかかるときは、関数が円のかからない所まで部隊の側へ
--   寄せた位置を返す（GeninKotaiService。#99）
-- - 追跡を絞る部隊（setTsuisekiProvider で登録した関数で引く。#134 の比べる設定の、敵軍の本陣の守備の部隊）の個体は、
--   担当の位置（部隊の位置）から追う範囲の内のプレイヤーだけを追い始め、追っているプレイヤーは追う範囲 + 幅の内まで追い続ける
--   （HonjinBunri.canOu）。それより遠くへ出たら担当の位置の周りの自分の位置へ戻る。追い始めた・戻り始めた・戻り終えた・
--   戻り終える前に追い直したこと（HonjinBunri.tsuisekiNext）を tsuisekiChanged で知らせる。狙う距離（AggroRange）は変えない
-- - 撤退か突破で行き先へ動いている部隊（setTettaiProvider で登録した関数で引く。HoshinService。#102）の敵軍の個体は、
--   プレイヤーを狙わず（攻撃トークンの候補にも入らない）、部隊について歩く（攻め先の後方を失った部隊の兵も一緒に下がる）。
--   攻撃は受ける（被弾と反応はふだんどおり）
-- - 持ち場で構える部隊（setMochibaProvider で登録した関数が様子を返す部隊。TobidoguService。#403 の PM判断 2026-12-08 07:15
--   「撃てる間、鉄砲隊の下人の体は持ち場で構えて撃つ。近づいて斬りに来ない」）の個体は、両軍とも、プレイヤーも個体戦の相手も
--   単騎の上忍も狙わず、部隊の位置（飛び道具の帯の出どころ）の周りの自分の位置へ戻って止まり、様子の向き（狙う向き）へ向き直る。
--   様子に並び（narabi。#425。HeiKumiNarabi.luau）がある間は、円の中の自分の位置の代わりに、空いている番号のいちばん小さい席を
--   もらい（sekiWoKubaru。判断のたびに生きている体から数え直す。倒れた体・並びの無くなった隊の体は席を返す）、帯の元の後ろの
--   横の列の席へ歩いて止まる（席の Yurumi の内。歩く体は目標の手前で止まるので、席の少し先を目指す）。席は、将の体の周りの
--   穴と遮る物の箱に掛からないものを配り（列は穴の所で割れる）、もらった後で掛かった席は AnaMachi 秒で返して取り直す。
--   配る席は前の Retsu 列（Retsu × Yoko 席）まで、席の四角（narabi.shikaku）のある隊は四角の中の席だけ。席をもらえなかった
--   体は、帯の元から並びの向きの後ろへ MachiUshiro の所を中心にした今までの円の中の自分の位置で待ち、席が空いたら次の
--   判断でもらう（#425 の PM判断 2026-12-08 13:15）。
--   席をもらった体は、
--   近くの体と重なっても席を譲らない（肩を並べる。席の間は体の半径の 2 倍より狭く、着く幅も狭いので、よけると戻るのを
--   くり返すため。体どうしはぶつからない。席の無い体の側は今までどおりよける）。将の体の周りの穴は今までどおり避ける。
--   自分の位置のずれ（offset。#356 の席も）は書き換えないので、並びが無くなれば（雨）元の位置へ戻る。並びを返さない部隊の
--   道は変わらない
--   体には印（HeiKumi.KOTAI_ATTRIBUTE。値は部隊 ID）を書き、端末の HeiKumiController が構える・狙う・撃つ・込め直しの姿と
--   持ち物を見せる。様子が nil になったら（雨で撃てない）印を消し、今までどおり近づいて斬る。登録の無い部隊の道は変わらない
-- - 将へ走る増援の部隊（合流する前。setZoenProvider で登録した関数で引く。GeninKotaiService。#181 の PM判断 2026-10-23 11:45
--   「増援として移動中の兵は、敵味方共通で合流を優先し、近くのプレイヤーや他部隊を自発的に追って攻撃しない」）の個体は、両軍とも
--   プレイヤーを狙わず（攻撃トークンの候補にも入らない）、個体戦の相手も持たず（相手に選ばれもしない。増援の部隊は交戦しない）、
--   部隊について将へ走る。攻撃は受ける（被弾・反応・撃破はふだんどおり）。合流して将の部隊の個体になったら（setButaiOf）、
--   次に考えるときから今までの狙いと個体戦に戻る。合流を待つ上限で合流したときの手がかりは kotaiYosuOf で渡す
-- - 道の障壁（#129 の可逆の試験。MichiShohekiService）を置いている間は、体が歩く先（部隊の位置の周りの自分の位置・
--   個体戦の相手の手前・プレイヤーを囲む位置）を通れる範囲の中へ寄せ、まっすぐ行けなければ壁を回り込む次の点へ歩かせる
--   （MichiShohekiService.nextPoint）。敵軍の体は、壁の向こう（間の線分が範囲の外を通る）のプレイヤーを狙わない。
--   個体戦でも、壁の向こうの個体は相手に選ばず、攻撃も当てない。
--   飛んでも倒れてもいない体が範囲の外（壁の上や外）にいたら、範囲の中の一番近い点へ戻す（noteFukki で数える）
-- - 体を出す位置と、範囲の外から戻す位置が、その体の軍を止める秘計の落石の岩の並びの中なら、岩の外へ寄せる（#99。
--   setIwaSotoProvider で RakusekiService が渡す関数で寄せる。地面の高さの計算は岩を数えないので、そのままだと柱の中に出て
--   地面の下へ落ちる）。戻す位置は、戻す前にいた側へ寄せる
-- - 体の軍を止める落石の岩の並びを、体と相手を結ぶ線分が横切るなら（Rakuseki.mitooshiOf。並びは setIwaProvider で RakusekiService が
--   渡す）、その相手を見通せないとみなす（#114 の PM判断 2026-10-24 15:45・17:45「岩を挟んだまま相互ダメージを継続しない」）。
--   個体戦の相手・単騎の上忍への斬りかかりの相手・狙うプレイヤーに選ばず、選んでいた相手との間に岩が来たら続けず（次の判断で
--   選び直す）、攻撃も当てない。前は道の障壁だけを見ていて、岩の向こうの将を選んだ個体が岩の面まで寄って、攻撃が届かないまま
--   立ち止まりえた
--
-- 交戦（#89。個体戦。相手の選び方と受け持ちの分け方は ReplicatedStorage.Shared.Kotaisen、数値は Config.luau の Zensen 節）
-- - 交戦中の部隊（setKosenProvider で登録した関数で引く）の個体のうち、プレイヤーを狙っていないものは、交戦の相手の部隊
--   （同時にいくつもあればそのどれでも。#89 の PM判断 2026-10-22 18:41。守備と援軍の個体が同じ敵の部隊の個体と斬り合う）の
--   出ている個体から、近くで見通せる相手を1体選び（自分を狙っている相手を先に。1体の相手を狙えるのは、自分を狙う相手でも MaxPerAite 体まで）、
--   その相手の手前へ歩く（立ち位置と重ならない位置は EnemySpacing。経路検索はせず、考える間隔ごとに歩く先を決め直すだけ）。
--   選んだ相手は、倒れた・消えた・離れた・壁の向こうに回った・GiveUp 秒近づけなかったときだけ選び直す
-- - 相手を持たない個体（控えと、相手を失って選び直す個体）は、自分を狙っている相手が届くところ（SearchRange 以内で見通せる）に
--   いれば、部隊へ戻らずにその相手へ歩いて応戦する（#89 の PM判断 2026-10-22 13:45）。その相手をほかの個体が片側だけで
--   狙っていて MaxPerAite 体に達していれば、そのうち1体（相手から一番遠い個体。Kotaisen.hazusu）の相手を外し、同じ判断の中で
--   選び直させる（組として1体の相手を狙う数は MaxPerAite のまま。加勢は別に数える。互いに狙い合う斬り合いの組は外さない）
-- - 相手に攻撃が届く距離（下忍の AttackRange）で間に壁が無ければ、AttackInterval 秒（と乱数の秒数）ごとに斬る（上の「斬り」。
--   斬る瞬間に、届く距離で間に壁が無く、正面の扇に相手がいるときだけ当てる）。相手を選び直したら、届いてから間隔の中の
--   ばらけた時刻に最初の攻撃をするが、前に斬りを始めてから AttackInterval 秒は空ける（Kotaisen.saishoOf。相手を替えても間隔を
--   縮めない。単騎の上忍への斬りかかりも同じ）。
--   攻撃の動作は下忍の攻撃のモーション（Motions.Genin.Attack）で、ID が 0 の間は斬る瞬間に正面に小さな斬撃の仮エフェクト（Vfx.slash）。
--   当てた相手は体力を Kotaisen.damage（setKosenProvider の、相手の個体の部隊に当てるダメージ）だけ減らし、白く光ってのけぞる
--   （1体は1回の攻撃で1体だけに当て、相手の部隊の数で攻撃を増やさない。吹き飛んでいる・倒れている
--   体はのけぞらせない）。プレイヤーには当たらず、攻撃トークンも使わない
-- - 個体戦で倒れた個体は、倒した人がいないので撃破数・救援数に数えない。部隊の兵数は、ほかの倒れ方と同じく kotaiDefeated で
--   1減らし、個体戦で倒れたこと（kotaisen）を添えて交戦の損害に数えさせる。相手を持つ個体と加勢する個体の数（kirikomiCountOf）は
--   交戦の計算に入れないので（ButaiService・Kotaisen.step）、同じ兵を二重に減らさない
-- - 斬り合いの組に入れなかった個体は、味方が狙っている相手へ加勢する（#645。assignKasei・Kotaisen.kaseiErabu。1体の相手に合わせて
--   KaseiPerAite 体まで）。加勢の動きと斬りは個体戦と同じ。加勢できる相手も近くにいなければ、部隊について歩く
-- - 交戦中の部隊の敵軍の個体は、Zensen 節の AggroRange 以内のプレイヤーを狙い（攻撃トークンに従う）、狙っている間は
--   個体戦の相手を持たない。プレイヤーが離れたら個体戦へ戻る（窓口の SetKosenAggro false の間は狙わない。確認用）。
--   前に斬りを始めた時刻は体ごとに1つ（lastKiri）で、個体戦の相手を斬った直後に近づいたプレイヤーへは前の斬りから AttackCooldown
--   秒、プレイヤーを斬った直後にプレイヤーが離れて戻った個体戦の相手へは AttackInterval 秒を空ける（#89 の PM判断 2026-10-28
--   17:45「同じ兵の攻撃間隔をモード切替でも維持」。前はプレイヤーへの攻撃と個体戦で別の時刻を持ち、切り替えた直後に斬れた）。
--   味方軍の個体は、プレイヤーを狙っている敵軍の個体も相手に選ぶ（プレイヤーと一緒に攻める）
-- - 交戦の計算の損害を出ていない兵で受けきれない分は、defeatKotai で部隊の相手を持たない個体を、体力の多い個体から
--   倒れさせる（兵数は計算で減らし済みなので、撃破数・兵数・拠点の耐久・救援数に数えない。倒れさせた個体が受けていた
--   ダメージの割合は、GeninKotaiService が交戦の計算の端数に足す）
-- - 交戦が決着したら（交戦の様子を引けなくなったら）、部隊について歩く動きと、プレイヤーを狙う動きに戻る
--
-- 単騎の上忍への斬りかかり（#102 の PM判断 2026-10-23 13:45「近くに実体のある将と兵が互いを攻撃できる形へ」。両軍同じ。
-- 選び方は ReplicatedStorage.Shared.Tanki の semeOf、数値は Config.luau の Tanki 節の Kogekisha と Zensen 節）
-- - 部隊を失って単騎で戦う上忍の個体（setTankiProvider で登録した関数で引く。JoninKotaiService）は、相手の軍の部隊の下忍の
--   個体の斬る相手になる。個体戦の相手もプレイヤーも持たない個体（控えと、交戦していない部隊の個体）のうち、上忍の個体から
--   Zensen 節の SearchRange 以内で見通せる個体が、1人の上忍に Kogekisha 体まで斬りかかる（ほかは部隊について歩く）。
--   選んだ上忍は、倒れた・消えた・離れた・壁の向こうに回った・GiveUp 秒近づけなかったときだけ選び直す
-- - 斬りかかる個体は、個体戦と同じく上忍の手前へ歩き、攻撃の間隔ごとに斬る（上の「斬り」）。当たったら登録した関数（ataru）が
--   上忍に個体どうしの1撃（Tanki.semeDamage）を上忍の防御で軽減して当てる（JoninService.damage。上忍は押し戻され、白く光る）
-- - 敵軍の個体は、単騎の味方軍の上忍の個体が SearchRange 以内にいれば、交戦中の部隊の個体と同じく Zensen 節の AggroRange 以内の
--   プレイヤーだけを狙う（遠くのプレイヤーへ寄って、目の前の上忍を放っておかない）。斬りかかる枠に入らなかった体は、同じ判断の
--   中でふだんの距離（EnemyAI 節の AggroRange）のプレイヤーを狙い直す（上忍のそばで棒立ちにしない）。上忍がプレイヤーを狙っていても、
--   斬りかかる個体の攻撃は当たる（相手の切り替えで無効にしない）
-- - 斬りかかる個体は、部隊どうしの交戦の計算に入れない（kirikomiCountOf に数え、計算の損害で倒れさせる個体にも選ばない）。
--   将へ走る増援の部隊・撤退か突破で動いている部隊・窓口で出した敵は斬りかからない
-- - きっかけの敵将を追う伏兵部隊（setTsuigekiProvider で登録した関数が追う将を返す部隊。FukuheiService。#113 の PM判断
--   2026-10-24 朝「画面内の伏兵個体の接近・斬りかかり」）の個体は、その将の斬りかかる枠（Kogekisha）へほかの部隊の個体より先に入る
--   （Tanki.semeOf の tsuigeki。ほかの部隊の個体が先に枠を埋めて斬り続けていても、追う伏兵の個体が近くに来たら入れ替わる）。
--   選べる距離と見通しはほかの個体と同じ。その枠に入った個体は、続けられる間は個体戦の相手を新しく持たない（Tanki.semeKotei。
--   伏兵部隊が将のいる拠点の守備と交戦していても、自分から守備の個体を選ばず、守備の個体に狙われても応戦の組にしない。守備の個体が
--   その個体を斬るのは今までどおり）。枠に入らなかった伏兵の個体は、今までどおり個体戦を先にする
-- - 個体戦の相手を持つ伏兵部隊の個体も、追う将の枠に空き（その将を続ける個体・個体戦の相手を持たない追う個体・ほかの部隊の続ける
--   個体を入れた後の残り）があれば候補になり、選ばれたら個体戦の組を外して斬りかかりへ回る（Tanki.semeOf の kosen。#113 の
--   2026-10-24 18 時台の Studio で、枠の 4 体が倒れた後、残りの伏兵の個体が全員将のいる拠点の守備の個体と組を持っていて、枠が
--   空いたまま斬りかかる個体が 0 体になった）。その個体を相手にしていた個体の組も外し、次の判断で今までの決まりで選び直させる。
--   枠が埋まっている間は今の個体戦を続け、回った個体は次の判断から枠を続ける個体になる（毎回の判断で入れ替わらない）。
--   将を追っていない部隊の個体は、今までどおり個体戦を先にする
--
-- モーション（#88。項目と ID は ReplicatedStorage.Shared.Motions の Genin、数値は Config.luau の GeninMotion 節）
-- - 下忍の体（両軍の部隊の下忍の個体と、窓口で出した下忍）に、サーバーから体の Animator で流す（#15 の案A。
--   トラックはクライアントへ複製される）。ID が 0 の項目は流さない。窓口で出した上忍には流さない
-- - 待機（Idle）と移動（Run）はくり返し流す。Interval ごとに体の水平の速さを見て、MoveThreshold を超えたら移動にし、
--   止まってから IdleDelay 秒たったら待機にする（のけぞりと起き上がりの間と、止まって攻撃するときは、すぐ待機にする）。
--   移動は、歩く速さと RunSpeed の比の速さで流す
-- - 攻撃（Attack）は、プレイヤーを攻撃したときと個体戦の攻撃で1回流す
-- - 被弾の反応（Flinch・Knockback・Launch・Down・GetUp）は、反応（Hanno）の状態が変わったとき（onStateChanged）に、
--   攻撃より上の優先度で1回流す。前の反応のモーションと攻撃のモーションは止め、反応が終わったら止める
-- - 攻撃と被弾の反応は、項目の取得元の区間（Motions.geninSourceOf）を等速で流す（MotionPlayer）。攻撃は区間の終わりで止め、
--   被弾の反応は区間の終わりの姿で、反応が終わるまで残す（倒れている間はダウンの終わりの姿のまま）
-- - 被弾の反応のモーションは、前の反応のモーションから ActionFade 秒だけ重ねて移る。吹き飛び・打ち上げからダウンへ
--   移るときだけ LandFade 秒（Motions.geninReactionFadeOf。窓口の SetGeninLandFade で差し替えて比べる）
-- - 飛んでいる間と倒れている間と倒れた後は、待機と移動を止める。倒れたら攻撃も止める（被弾の反応は続ける）。
--   体をプールへ返すときは、すべて止める（使い回した体は、何も流れていない状態から出る）
-- - 読み込んだトラックは、体ごと・項目ごとに覚えて使い回す（プールをまたいでも残し、体を壊したら手放す）。
--   ID が変わっていたら読み込み直す
-- - 窓口の SetGeninMotion で ID を差し替え（サーバーを止めるまで続く。区間を渡さなければ丸ごと流す）、DumpGeninMotion で
--   ID と区間と、項目ごとに流している体の数と流している位置を確かめる。公開していないクリップは、
--   KeyframeSequenceProvider:RegisterKeyframeSequence の一時 ID でも差し替えられる
--
-- 倒れたとき
-- - プレイヤーが倒した体は、撃破数を足し、gekiha で種類・軍（倒れた体の軍）・倒れた位置・倒したプレイヤー・部隊 ID を知らせる
-- - 部隊の下忍の個体が倒れたら（倒した人によらず）、kotaiDefeated で知らせる（GeninKotaiService が部隊の兵数を1減らす）
-- - 個体戦で倒れた個体は、倒した人がいないので gekiha で知らせず、kotaiDefeated に個体戦で倒れたこと（kotaisen）を添える。
--   将（上忍・首領）の型で倒れた個体は、その将のキャラクター ID（sho）を添える（#102）
-- - 交戦の計算の損害で倒れさせた個体（defeatKotai）は、部隊の兵数を交戦の計算で減らし終えているので、撃破数・兵数・
--   拠点の耐久・救援数に数えない（gekiha でも kotaiDefeated でも知らせない。倒れたことだけを zensenDefeated で知らせる）
-- - 個体を消す（remove。部隊へ戻す）ときは、倒れたことにしない（撃破数・兵数・知らせは動かない）
-- - 体は Humanoid の Dead の状態にしない（Dead になった Humanoid は、体力を戻しても生き返らないことがあり、使い回せない）。
--   体力が 0 になったことを HealthChanged で受けて倒れたときの処理を1回だけ走らせ、Humanoid を自分で力を出さない状態
--   （Physics）にしてその場に倒す（Dead のときと同じ倒れ方）。飛んでいる・倒れている体は、Hanno が倒れたまま残す
-- - 倒れた体は CorpseLifetime 秒だけ見せてから、プールへ返す
-- - 奈落に落ちた体は倒れたことにして、すぐにプールへ返す（部品が消えていれば壊す）。飛んでいる体は Hanno が見つけ、
--   歩いて落ちた体は、考える間隔ごとに HumanoidRootPart が workspace から外れた体を探して見つける（sweepFallen）
--
-- 攻撃トークン（計算は KogekiToken、数値は Config.luau の KogekiToken 節）
-- - 1人のプレイヤーを同時に攻撃できる敵軍の下忍は、そのプレイヤーの攻撃トークンを持つ下忍だけ（PerPlayer 体まで）
-- - 攻撃トークンを持たない下忍は、攻撃する下忍より WaitGap だけ外で囲んで待ち、攻撃しない
-- - 攻撃した下忍は攻撃トークンを返す。倒れた下忍、吹き飛んで倒れている下忍、ほかのプレイヤーを狙った下忍、
--   Range より離れた下忍、MaxHold 秒たっても攻撃しない下忍も返し、近い下忍へ渡る
-- - 攻撃トークンを持つ下忍は、待っている下忍を避けずに、攻撃が届く距離の内で止まる
-- - 上忍は攻撃トークンなしで攻撃する
--
-- 攻撃を受けた敵の反応（のけぞり・吹き飛び・打ち上げ・ダウン・起き上がり）は Combat/Hanno が動かす。
-- 上忍は Config.luau の EnemyReaction 節の JoninScale を掛けた初速で短く飛び、上忍と首領の個体と同じのけぞりの窓
-- （Hirumi 節の Jonin。#99 の PM判断 2026-10-30）でのけぞるか踏ん張るかを決める。反応の最中は、近づくことも攻撃することもしない。
-- 反応が始まったら、斬る瞬間を待っている斬りもやめる（のけぞりが斬る瞬間より先に明けても、のけぞる前の斬りを当てない）。
-- 地上でのけぞりの攻撃を受けたら、攻撃元から離れる向きへ下忍は FlinchPush、上忍は JoninFlinchPush だけ押し戻される
-- （#99 の PM判断 2026-10-23。プレイヤーの攻撃でも、個体戦の下忍・味方軍の上忍と首領の攻撃でも同じ）。
-- 上忍と首領の個体（データの上忍と首領。JoninKotaiService）とは別。窓口で出した上忍は確かめ用の仮の敵である
--
-- 毒（酉花の奥義「毒手裏剣」。数値は Config.luau の Poison 節）
-- - 毒の間は Interval 秒ごとに Damage を与える。とどめは毒を付けたプレイヤーの撃破に数える
-- - 毒の間にもう一度付けると、残りの時間を Duration に戻す。毒の間は緑の煙（Fire）の仮の見た目を出す
--
-- プール（#83。数え方は ReplicatedStorage.Shared.KotaiPool、数値は Config.luau の KotaiPool 節）
-- - 使い終えた体は、ひな形（種類・軍・色。敵軍の体は軍の色（Colors.Body。#142）、味方軍の部隊の下忍の個体は軍のクランの色）
--   ごとのプールへ返し、次に出すときに取り出す。
--   返すのは、部隊へ戻したとき（remove・ClearEnemies）、倒れた姿を見せ終えたとき、戦闘のフェーズが終わって片付けるとき。
--   プールが MaxIdle まで埋まっていれば、返した体は壊す
-- - 取り出した体は、新しく作った体と同じ状態に戻してから出す（名前・体力・速さ・頭上の表示・Humanoid の状態・反応・毒の煙・
--   ハイライト・衝突のグループ・固定・物理の持ち主・速度。部隊の中の自分の位置は出すたびに決め直す）。
--   攻撃トークンの記録は、返すときに体の名前ごと消す（名前は出すたびに振り直す）
-- - 遅れて届く攻撃（飛び道具）が、届くまでに使い回された体に当たらないよう、体を出した回の印を useOf で引ける
-- - プールの体は workspace の KotaiPool フォルダに、区画とロビーから遠い地面の下（FallenPartsDestroyHeight より上）で
--   固定して置く。workspace の外（nil や ServerStorage）に置くと、取り出すたびに体全体をクライアントへ複製し直すため
--   （ADR 0003 の通信量）。StreamingEnabled の場所なので、プールに置いている間だけ体の ModelStreamingMode を
--   Persistent にして、遠くに置いてもクライアントの読み込みから外さない（外れると、取り出したときに体全体を送り直す）。
--   出ている間は、新しく作った体と同じ扱い（ひな形の ModelStreamingMode）に戻す
-- - プールの体は敵の表（enemies）に入れないので、攻撃判定・狙い・攻撃トークン・窓口の対象にならない。光線（Hanno）からも外す
-- - 出撃したら、そのステージの両軍の体を先読みの数（Prewarm。個体の上限がステージで違えばその倍率で増やした数。
--   GeninKotai.poolOf。#203）まで作ってプールに置く。1フレームに PrewarmPerFrame 体ずつ作る。
--   ひな形は起動時に作ってあるので、複製するだけで待たない。そのステージで使わないひな形のプールの体は壊す
-- - 窓口の DumpGeninPool で、ひな形ごとの作った数・取り出した数・返した数・壊した数・今プールにある数を確かめる
-- - 窓口の RecycleEnemy で、生きている体を1体プールへ返し、同じ体をすぐ出し直す（遅れて届く飛び道具が当たらないことの確認用）
--
-- 骨の体の下忍（#142。型紙の決まりは ReplicatedStorage.Shared.Karada、組むのは KaradaService。ADR 0007）
-- - 敵軍の下忍は、クランによらず赤い装束の型紙 GeninTeki（Karada.TEKI_GENIN。#578）の骨の体を組めていればその写しで出し、
--   味方の下忍と見分けさせる。組めていなければ下のクランの型紙の体で出す（Karada.geninKohoOf）
-- - 下忍の体は、クランの型紙 Genin<クラン>（Karada.geninKaradaOf）の骨の体を組めていれば（KaradaService.readyBodyOf。窓口
--   SetKaradaDaiyaku の代役も数える）、その写しで出す。クランは、部隊の下忍の個体は出撃したステージの軍のクラン
--   （Stages.clanOf を GeninKotaiService が渡す）、窓口で出した下忍は出撃しているステージの敵軍のクラン（ロビーでは無い）。
--   組めていない・クランが分からない体と上忍は、今までどおり R15 の体（仮の見た目と、敵軍は軍の色）で出す
-- - 部隊の兵の体（配置の heiKarada。#383 #384。GeninKotaiService が部隊ごとに渡す）のある部隊の個体は、その型紙の骨の体を
--   組めていればその写しで、組めていなければ次の型紙の体で出す（Karada.geninKohoOf。組めていないことは型紙ごとに
--   KaradaService.warnNotReady で 1 回だけ warn）。ひな形のキーは組んだ体の名前なので、兵の体とクランの体のプールは分かれる
-- - 骨の体のひな形は、組んだ体の写しに R15 の体と同じ種類の能力値と頭上の表示（applyDef）・衝突のグループを当てる。体は塗らない
--   （クランの色はテクスチャが持つ。本番のテクスチャで敵味方を見分けられるかは未確認）。種類の Scale が 1 でなければ、モデルの
--   縮尺と HipHeight に掛ける。攻撃判定の半径（radii）は R15 の体のひな形のまま（命中と被ダメージを体で変えない）
-- - ひな形のキー（Karada.hinagataKeyOf）は、骨の体なら組んだ体の名前を持つ（R15 の体のキーは今までどおり）。代役をやめた・
--   替えた後に出す体は、前の体のプールを使わない
-- - 骨の体はモデルの縮尺で Humanoid の歩きの加速と減速が弱まる（KaradaIdo.luau。刃の体で、全速まで約 1 秒・止めてから約 11
--   スタッド滑った）ので、物理を進める前に、水平の速さを歩く先（MoveTo に渡した点）へ向かう WalkSpeed へ Appearance 節の
--   BoneIdoKasoku で寄せ、歩く先の ARRIVAL_GAP 以内（R15 の体の MoveTo が止まる手前）か、止めた・反応の最中・斬りの最中なら
--   0 へ寄せる（yoseIdo）。R15 の体の歩きは変えない
-- - 立ったまま倒れた骨の体は、Humanoid を Physics にする前に、その場で固定して倒れるモーションで倒す（Hanno.nekasu。物理に任せると
--   倒れ込まずに char1 が地面に沈んだまま立って残る）。飛んでいる・倒れている体は、R15 の体と同じく Hanno が倒れたまま残す。
--   プレイヤーか将の攻撃で倒した体は、その場に倒さずに飛ばす（Hanno.shitome。#633 の PM判断 2026-12-25。獣の体は今までどおり）
-- - 骨の体の攻撃と被弾の反応は、公開済みの刃の骨の体の写し（Motions.BoneGenin・BoneGeninSources）を流す。R15 の体の下忍の
--   ID は今までどおり（攻撃と被弾の反応は 0）。待機と移動は両方の体で同じ
-- - 体が壊されていないか（isIntact）は、骨の体では char1 も見る（char1 が消えた体を使い回さない）
--
-- 獣の体の下忍（#383 #384。狐火・管狐。部隊の兵の体の型紙が Attribute の Kemono を持つ。決まりは ReplicatedStorage.Shared.Kemono）
-- - アニメーションを流さない（トラックを読み込まない）。攻撃は噛みつきか飛びかかり（Config.luau の Kemono 節の Kogeki の重み）を、
--   反応は怯みか倒れる動きを、動きの名前・始めた時刻・決めの姿までの秒（攻撃は KiruMa）として体の Attribute に書き（Kemono.kaku）、
--   全員の画面の KemonoController が骨に書く。待機と走りは KemonoController が体の速さで選ぶ。体をプールへ返すときは消す
-- - 反応（Hanno）の寝姿は立った高さのまま回さない（Kemono.neOf。倒れたときに体を持ち上げる骨の体の倒し方も使わない）
-- - 当たり・斬る瞬間・半径・ダメージは人の体と同じ
--
-- 下忍の武器（#142。モデルは Buki.GENIN、持たせるのは Appearance.attachGeninBuki）
-- - 素手で斬って見えないよう、両軍・どのクラン・どちらの体の下忍にも同じ忍者刀を持たせる。上忍には持たせない
-- - 武器を持たない体（Config.luau の Appearance 節の BukiNashiKarada。狐火・管狐。#383 #384）のひな形には付けない
--   （Karada.bukiNashiKa。組んだ体の名前で決めるので、同じキーのひな形の武器の有無は1つ）。武器の部品を読むのは見た目だけで、
--   当たり・判定の時刻・半径は武器によらない
-- - ひな形に付けて複製で増やす。武器は体の子なので、プールへ返しても出し直しても体と一緒に動き、体を壊せば一緒に消える
-- - 見た目専用で、当たらず重さも持たない。攻撃判定の半径は武器を付ける前の大きさ（Template の sunpo）で測る
--
-- 負荷の記録（#76 の上限の比較。記録は KotaiFukaService）
-- - 記録の間だけ登録される関数（setFukaListener）に、考える処理1回にかかった時間と、プールが空で新しく作った体
--   （先読みでない生成）の軍と作るのにかかった時間を知らせる。fukaSnapshot で体の数と敵軍の下忍の位置を返す。動きは変えない
--
-- 兵站切断（#101 の PM判断 2026-11-04 20:49。決まりは HeitanSetsudan.luau）
-- - 部隊の位置が自軍の切断の区域の個体は、プレイヤーへの1撃を下げ、攻撃の間隔（AttackCooldown・AttackInterval・AttackRandom）を攻撃の速さで割り、
--   歩く速さを下げる（syncHeitanSetsudan が状態を写す）。斬る瞬間までの KiruMa と、攻撃トークンの休み・兵数・体力は変えない。個体どうしの1撃は
--   Kotaisen.damage（Kosen.Side の setsudan）で下がる。下忍の個体は防御を持たないので防御には掛けない

local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Appearance = require(ReplicatedStorage.Shared.Appearance)
local Characters = require(ReplicatedStorage.Shared.Characters)
local Colors = require(ReplicatedStorage.Shared.Colors)
local Config = require(ReplicatedStorage.Shared.Config)
local EnemySpacing = require(ReplicatedStorage.Shared.EnemySpacing)
local Fumikomi = require(ReplicatedStorage.Shared.Fumikomi)
local GeninKotai = require(ReplicatedStorage.Shared.GeninKotai)
local Ground = require(ReplicatedStorage.Shared.Ground)
local Gun = require(ReplicatedStorage.Shared.Gun)
local HeitanSetsudan = require(ReplicatedStorage.Shared.HeitanSetsudan)
local HeiKumi = require(ReplicatedStorage.Shared.HeiKumi)
local HeiKumiNarabi = require(ReplicatedStorage.Shared.HeiKumiNarabi)
local HitShape = require(ReplicatedStorage.Shared.HitShape)
local HonjinBunri = require(ReplicatedStorage.Shared.HonjinBunri)
local Karada = require(ReplicatedStorage.Shared.Karada)
local KaradaIdo = require(ReplicatedStorage.Shared.KaradaIdo)
local Kemono = require(ReplicatedStorage.Shared.Kemono)
local KogekiToken = require(ReplicatedStorage.Shared.KogekiToken)
local Kotaisen = require(ReplicatedStorage.Shared.Kotaisen)
local KotaiPool = require(ReplicatedStorage.Shared.KotaiPool)
local MotionPlayer = require(ReplicatedStorage.Shared.MotionPlayer)
local Motions = require(ReplicatedStorage.Shared.Motions)
local Rakuseki = require(ReplicatedStorage.Shared.Rakuseki)
local StagePhase = require(ReplicatedStorage.Shared.StagePhase)
local Stages = require(ReplicatedStorage.Shared.Stages)
local Tanki = require(ReplicatedStorage.Shared.Tanki)
local Zoen = require(ReplicatedStorage.Shared.Zoen)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local SentoTomari = require(script.Parent.Parent.SentoTomari)
local DamageService = require(script.Parent.DamageService)
local KaradaService = require(script.Parent.KaradaService)
local MichiShohekiService = require(script.Parent.MichiShohekiService)
local PlayerService = require(script.Parent.PlayerService)
local StageService = require(script.Parent.StageService)
local CameraViewService = require(script.Parent.CameraViewService)
local CollisionGroups = require(script.Parent.Parent.CollisionGroups)
local Kasanari = require(script.Parent.Parent.Kasanari)
local FumikomiDosa = require(script.Parent.Parent.Combat.FumikomiDosa)
local Hanno = require(script.Parent.Parent.Combat.Hanno)
local Vfx = require(script.Parent.Parent.Combat.Vfx)

type EnemyDef = Config.EnemySection

-- 敵の種類。能力値は Config.luau に置く。ENEMY_COLORS は、軍の色（Colors.Body）の無い軍の体を色を渡さずに出すときの色。
-- 窓口で出した敵は敵軍なので、#142 からは種類によらず軍の色で塗る（部隊の下忍の個体は、味方軍はクランの色、敵軍は軍の色）
local ENEMY_DEFS: { [string]: EnemyDef } = {
	Genin = Config.Genin,
	Jonin = Config.Jonin,
}
local ENEMY_COLORS: { [string]: Color3 } = {
	Genin = Color3.fromRGB(70, 90, 160),
	Jonin = Color3.fromRGB(170, 40, 40),
}

type Enemy = {
	-- 種類（Genin・Jonin）
	kind: string,
	-- 軍。部隊の下忍の個体は部隊の軍、窓口で出した敵は敵軍
	gun: Gun.Gun,
	-- 体の色（味方軍の部隊の下忍の個体はクランの色、敵軍の体は軍の色 Colors.Body。確認用。骨の体は塗らない）
	color: Color3,
	-- 体のクラン（骨の体の型紙を選ぶ。#142）。分からなければ nil
	clan: Characters.ClanId?,
	-- 部隊の兵の体の型紙（配置の heiKarada。#383 #384）。無ければ nil
	heiKarada: string?,
	model: Model,
	humanoid: Humanoid,
	root: BasePart,
	def: EnemyDef,
	-- 攻撃判定で使う水平の半径
	radius: number,
	-- 同じ位置に重なったほかの敵からずらす向き（ラジアン）。敵ごとに出したときに決める
	spin: number,
	lastHitBy: Player?,
	-- 攻撃を受けた反応（Combat/Hanno）
	body: Hanno.Body,
	-- 出てから受けた攻撃の数（確認用）
	hits: number,
	-- 最後の当たりのとどめで、その場に倒さずに飛ばすか（#633。Hanno.shitome）
	tobasu: boolean?,
	-- 最初に攻撃を受けた時刻（os.clock。確認用）
	firstHitAt: number?,
	-- 毒の間なら、その中身
	poison: Poison?,
	-- 部隊の下忍の個体なら、その部隊 ID。窓口で出した敵は nil
	butai: string?,
	-- 部隊の位置から、戦う相手がいないときに戻る自分の位置までのずれ
	offset: Vector3,
	-- とどめが、兵数の減少を拠点の耐久に数えない攻撃（秘計の爆破罠）だったか
	lastHitSilent: boolean,
	-- 交戦中の部隊の個体が個体戦で攻める相手（プレイヤーを狙っていれば nil）
	kirikomi: Kirikomi?,
	-- 斬り合いの組に入れなかった個体が加勢する相手（#645。kirikomi か seme を持てば nil）
	kasei: Kirikomi?,
	-- 個体戦で次に攻撃する時刻（os.clock）。相手を選び直してから、攻撃が届くまでは nil
	nextKirikomi: number?,
	-- 最後に斬りを始めた時刻（os.clock）。プレイヤーへの攻撃・個体戦・単騎の上忍への斬りかかりで1つを使い、相手を選び直しても
	-- 相手の種類を切り替えても残す。次の斬りはここから、プレイヤーへは AttackCooldown 秒（Kotaisen.kireru）、個体戦と斬りかかりの
	-- 最初の攻撃は Zensen 節の AttackInterval 秒（Kotaisen.saishoOf）より早めない（#89）。まだ斬っていなければ nil。
	-- 体を出すたびに新しく作る表に持つので、プールから使い回した体へ前の体の時刻を持ち越さない
	lastKiri: number?,
	-- 最後の判断で狙ったプレイヤー（確認用）
	target: Player?,
	-- 交戦の計算の損害で倒したか（部隊の兵数は交戦の計算で減らし終えているので、倒れても知らせない。defeatKotai）
	kosenSongai: boolean?,
	-- 最後に受けた攻撃が個体戦の相手の個体の攻撃か（倒れたら kotaiDefeated に添え、交戦の損害に数えさせる）
	kotaisenHit: boolean?,
	-- 最後に受けた攻撃が将（上忍・首領）の型なら、そのキャラクター ID（倒れたら kotaiDefeated に添える。#102 の拠点の耐久の出どころ）
	lastHitSho: string?,
	-- 追跡を絞る部隊の個体の、追跡の様子（追っている・戻っている。とどまっていれば nil）
	tsuiseki: HonjinBunri.TsuisekiJotai?,
	-- 持ち場で構えている個体の、体に書いた印の部隊 ID（#403。HeiKumi.KOTAI_ATTRIBUTE。構えていなければ nil）と、
	-- 自分の位置に着いて止まっているか
	mochiba: string?,
	mochibaTsuita: boolean?,
	-- 撃ち手として狙い・撃っている間の様子（#532。本人 2026-12-13「打ち終わるまで移動しないほうが良くて」）。made は撃ち終わる時刻
	-- （os.clock）、muki は自分の帯の向き。撃っていない・反応（のけぞり・ダウン）で崩れた・放されたら nil
	uchi: { made: number, mukiX: number, mukiZ: number }?,
	-- 持ち場の並び（#425。様子の narabi）の中の、自分の席の番号（並んでいなければ nil。sekiWoKubaru）
	mochibaSeki: number?,
	-- 体に書いた、席をもらえずに後ろで待つ体の印（#425。HeiKumi.MACHI_ATTRIBUTE。待っていなければ nil）
	mochibaMachi: boolean?,
	-- もらった席が、将の体の周りの穴か遮る物に掛かり始めた時刻（os.clock。掛かっていなければ nil。#425）
	mochibaKakari: number?,
	-- 部隊のいる地点が自軍の兵站切断の区域か（#101。syncHeitanSetsudan）。切断の間はタグ HeitanSetsudan.TAG も付ける。切断でなければ nil
	heitanSetsudan: boolean?,
	-- setKotaiSpeed で決めた歩く速さ（増援の速さ）。nil なら種類の速さ（Genin 節の WalkSpeed）
	kotaiSpeed: number?,
	-- 斬りの最中なら、その中身（#99。攻撃を始めてから斬る瞬間まで）
	kiri: Kiri?,
	-- 単騎の上忍の個体へ斬りかかっているなら、その中身（#102）
	seme: Seme?,
	-- 最後に歩かせた先（Humanoid:MoveTo に渡した点）。止めたら nil。骨の体の歩きの速さを寄せる先（yoseIdo。#142）
	ikisaki: Vector3?,
}

-- 単騎の上忍の個体への斬りかかり（#102）
type Seme = {
	-- 上忍のキャラクター ID
	id: string,
	-- 上忍を選んだ時刻か、最後に攻撃が届く距離に入った時刻（os.clock）。GiveUp 秒を過ぎたら選び直す
	since: number,
}

-- 斬りの最中の中身（#99）
type Kiri = {
	-- 攻撃を始めた時刻（os.clock）と、始めに向いた相手の方向（水平の単位ベクトル。斬る瞬間まで変えない）
	startedAt: number,
	look: Vector3,
	-- 攻撃のモーションを流したか（流していなければ、斬る瞬間に斬撃の仮エフェクトを出す）
	motion: boolean,
	-- 踏み込み
	dosa: FumikomiDosa.Dosa,
	-- 個体戦の斬りか（窓口の DumpKiri の記録用）
	kotaisen: boolean,
}

-- 斬りの結果（窓口の DumpKiri の確認用）。Atari は当てた、Todokazu は斬る瞬間に届かなかった（避けられた）、
-- Chudan は斬る前に攻撃を受けた反応・倒れた・消えた
type KiriKekka = "Atari" | "Todokazu" | "Chudan"

-- 最近の斬り1回の記録（窓口の DumpKiri）
type KiriKiroku = {
	name: string,
	-- 個体戦の攻撃か（プレイヤーへの攻撃なら false）
	kotaisen: boolean,
	kekka: KiriKekka,
	-- 打ち切った踏み込みの距離と、実際に動いた距離（スタッド）、打ち切った理由（Kabe・Ashiba・Hani）
	kyoka: number,
	ugoita: number,
	riyu: string?,
}

-- 交戦中の部隊の個体が個体戦で攻める相手（Kotaisen）
type Kirikomi = {
	-- 相手の個体（交戦の相手の部隊の個体）
	aite: Enemy,
	-- 相手を選んだ時刻か、最後に攻撃が届く距離に入った時刻（os.clock）。GiveUp 秒を過ぎたら相手を替える
	since: number,
	-- 1回の攻撃のダメージ（考える間隔ごとに交戦の様子から引き直す）
	damage: number,
}

-- 交戦中の部隊の様子（setKosenProvider で登録した関数が返す）
export type KosenInfo = {
	-- 交戦の相手の部隊 ID から引く、個体戦でこの部隊の個体がその部隊の個体に当てる1回の攻撃のダメージ（Kotaisen.damage。
	-- 士気の差の補正が相手ごとに違う）。相手は同時にいくつもある（#89 の PM判断 2026-10-22 18:41）
	aite: { [string]: number },
}

-- 斬りかかられる単騎の上忍の個体（setTankiProvider で登録した関数が返す。#102）
export type TankiMato = {
	-- キャラクター ID と軍
	id: string,
	gun: Gun.Gun,
	-- 個体の HumanoidRootPart と、攻撃判定で使う水平の半径
	root: BasePart,
	radius: number,
	-- 部隊 butaiId の下忍の個体 model の1撃を、攻撃元の位置 origin から当てる。当てたら true
	ataru: (butaiId: string, origin: Vector3, model: Model) -> boolean,
	-- この的へ同時に斬りかかる数の上限（省くと Tanki 節の Kogekisha。部隊を率いる敵軍の将への加勢は Engun 節の HeiWaku。#102）
	waku: number?,
	-- 的の外側までの水平の半径（#564 の壊せる物。大きいので、立ち位置と斬りの届く距離を中心でなく外側から測る）。省くと 0
	-- （将と守る人物は今までどおり中心で測る）
	haba: number?,
	-- この的へ斬りかかってよい個体か（個体の部隊 ID を受ける。#564 の壊せる物は、壊しに来る隊の個体だけ。Tanki.semeOf）。
	-- 省くと誰でも
	eraberu: ((butaiId: string?) -> boolean)?,
}

-- 追跡を絞る部隊の様子（setTsuisekiProvider で登録した関数が返す。#134 の比べる設定）
export type TsuisekiInfo = {
	-- 担当の位置（水平。高さは問わない）
	tanto: Vector3,
	-- 担当の位置から追い始める範囲と、追い続ける幅（HonjinBunri.canOu）
	hani: number,
	haba: number,
}

-- 持ち場で構える部隊の様子（setMochibaProvider で登録した関数が返す。#403）
export type MochibaInfo = {
	-- 持ち場に着いて止まった体が向く向き（水平。長さ 1）。決まっていなければ nil（向きを変えない）
	mukiX: number?,
	mukiZ: number?,
	-- 個体の並び（#425。帯の元の後ろの横の列。HeiKumiNarabi.luau）。無ければ、今までどおり部隊の位置の周りの自分の位置
	narabi: HeiKumiNarabi.Narabi?,
	-- 帯を出した斉射の撃ち終わる時刻（os.clock。#532）。この時刻まで、撃ち手でない体（帯の無い体・崩れて取り消された体）は
	-- 狙う・撃つ姿をせずに待つ
	isseiMade: number?,
}

-- 持ち場で構える部隊の個体の数（窓口の確認用。mochibaYosuOf）。kotai は生きている個体、shirushi は持ち場の印の付いた個体、
-- tsuita は印が付いて自分の位置に着いている（戻る位置から HomeRadius の内で歩いていない）個体。
-- 並び（#425）のある隊は、席をもらった個体 seki・列ごとの数 retsu（前の列から）・席に着いて止まっている個体の、席からの距離の
-- 最大 hazure と、帯の元から見た場所の幅（並びの向きへの距離の最小 maeMin と最大 maeMax。負は後ろ。横の最小 yokoMin と最大
-- yokoMax。どれも 0.1 刻み）。mada は、席をもらってまだ席に着いていない個体の内訳: 反応の最中（のけぞり・ダウン）hanno・
-- 席が将の体の周りの穴か遮る物に掛かっている kakari・歩いていないのに着いていない tsumari（速さ 0.5 未満。詰まり）・
-- 席へ歩いている aruki。並びが無ければ seki は 0 で、ほかは無い
export type MochibaYosu = {
	kotai: number,
	shirushi: number,
	tsuita: number,
	seki: number,
	retsu: { number }?,
	mada: { hanno: number, kakari: number, tsumari: number, aruki: number }?,
	hazure: number?,
	maeMin: number?,
	maeMax: number?,
	yokoMin: number?,
	yokoMax: number?,
	-- 並びのある隊で、印が付いて席をもらえずに後ろで待っている体の数（#425）
	machi: number?,
	-- 並びのある隊で、席の体が倒れてから空けたままにしている席の数（#532）
	akete: number?,
	-- 席の四角（narabi.shikaku）のある隊で、四角の中に立っている生きている体の数（#425。櫓の屋根の下）
	shikaku: number?,
}

-- 交戦中の部隊の個体の様子（窓口の確認用。kosenKotaiOf）
export type KosenKotai = {
	name: string,
	-- 個体戦で攻めている相手の個体の名前と、その個体の部隊 ID。いなければ nil
	aite: string?,
	aiteButai: string?,
	-- 相手までの水平の距離（スタッド）と、攻撃が届く距離か。相手がいなければ nil
	distance: number?,
	todoku: boolean?,
	-- 最後の判断で狙ったプレイヤー
	player: Player?,
	-- 今の体力
	health: number,
	-- この個体を個体戦で狙っている相手の個体の数
	nerawareta: number,
	-- 相手と互いに狙い合っているか（斬り合いの組）。相手がいなければ false
	sogo: boolean,
	-- 相手が、個体戦の相手もプレイヤーも持たない個体（控え）か（控えを追っている）。相手がいなければ false
	oikake: boolean,
	-- 攻めている相手が加勢の相手か（#645）
	kasei: boolean,
}

-- 部隊の個体の、この交戦の個体戦の相手の選び方の記録（窓口の確認用。kirikomiKirokuOf）
export type KirikomiKiroku = {
	-- 自分を狙う相手に応戦した回数（その相手を片側だけで狙うほかの個体を外して取り返した回数。Kotaisen.erabu・hazusu）
	osen: number,
	-- 生きている相手を替えた回数（離れた・壁の向こうに回った・GiveUp 秒近づけなかった・応戦で外れた・相手が追う将の斬りかかりへ
	-- 回った。#113）
	kae: number,
	-- 相手を持つ時間・控え（相手もプレイヤーも持たない個体）を追う時間・互いに狙い合う組の時間・攻撃が届く距離にいる時間
	-- （どれも個体の数 × 秒）
	kirikomiByo: number,
	oikakeByo: number,
	sogoByo: number,
	todokuByo: number,
}

-- 種類・軍・色（骨の体は組んだ体）ごとの体のひな形と、そのひな形の体のプール
type Template = {
	key: string,
	kind: string,
	gun: Gun.Gun,
	color: Color3,
	-- 骨の体のひな形なら、写した組んだ体の名前（#142）。R15 の体は nil
	karada: string?,
	model: Model,
	-- 武器を付ける前の体の大きさ（攻撃判定の半径を測る。武器で命中を変えない。#142）
	sunpo: Vector3,
	-- 体の衝突のグループ
	group: string,
	pool: KotaiPool.Pool<Model>,
}

-- 作った体。壊すまで、プール（KotaiPool フォルダ）と、出ている間（enemies と corpses）を行き来する
type Rig = {
	template: Template,
	humanoid: Humanoid,
	root: BasePart,
	-- 骨の体なら、骨を持つ部品（char1。#142）。R15 の体は nil
	part: BasePart?,
	-- 獣の体（#383 #384）か。アニメーションを流さず、動きの名前と時刻を体の Attribute に書く（Kemono.luau）
	kemono: boolean,
	model: Model,
	-- 出した回数（窓口の確認用。2 以上なら使い回した体）
	uses: number,
	-- 下忍のモーションを流している様子。体を壊すまで、出し入れをまたいで使い回す
	motion: MotionState,
}

-- 体に読み込んだ、下忍のモーションの項目1つのトラック
type LoadedTrack = {
	-- 読み込んだときの AnimationId（窓口で差し替えたら読み込み直す）
	content: string,
	track: AnimationTrack,
}

-- 体ごとの、下忍のモーションを流している様子（ヘッダーの「モーション」）
type MotionState = {
	-- 項目ごとに読み込んだトラック
	tracks: { [string]: LoadedTrack },
	-- 流す待機か移動の項目（Idle・Run）。止めている間（倒れた後・飛んでいる間・倒れている間・プール）は nil
	locomotion: string?,
	-- 流している待機か移動のトラック（ID が 0 なら nil）
	locomotionTrack: AnimationTrack?,
	-- 体の水平の速さが MoveThreshold 以下になった時刻（os.clock）。動いている間は nil
	stillSince: number?,
	-- 流している攻撃のトラック
	attackTrack: AnimationTrack?,
	-- 流している被弾の反応のトラックと項目（Flinch・Knockback・Launch・Down・GetUp）
	reactionTrack: AnimationTrack?,
	reactionItem: string?,
}

-- 毒の中身
type Poison = {
	-- 毒を付けたプレイヤー
	attacker: Player?,
	-- 次に毒のダメージを与える時刻と、毒が切れる時刻（os.clock）
	nextTick: number,
	untilTime: number,
}

-- 攻撃を当てたときの反応の中身
export type Hit = Hanno.Hit

-- 敵が考えるときに狙うプレイヤー
type Target = {
	player: Player,
	root: BasePart,
}

-- 負荷の記録に知らせる関数（記録の間だけ KotaiFukaService が登録する）。think は考える処理1回にかかった時間、
-- fresh はプールが空で新しく作った体の軍と、作るのにかかった時間（どちらもミリ秒）
export type FukaListener = {
	think: (ms: number) -> (),
	fresh: (gun: Gun.Gun, ms: number) -> (),
}

-- 負荷の記録が数える、体の数と、敵軍の生きている下忍の体の位置
export type FukaSnapshot = {
	-- 生きている部隊の下忍の個体の数（軍ごと）と、窓口で出した生きている体の数
	kotai: { [Gun.Gun]: number },
	madoguchi: number,
	-- 倒れた姿を見せている体の数
	taoreta: number,
	-- プールにある下忍の体の数（ひな形の軍ごと）
	pool: { [Gun.Gun]: number },
	-- 敵軍の生きている下忍の体（部隊の下忍の個体と窓口で出した下忍）の位置
	tekiGenin: { Vector3 },
}

-- 軍 gun の体を出す・置き直す位置 (x, z) を、その軍を止める落石の岩の外へ寄せる関数（RakusekiService.sotoOf）。
-- (refX, refZ) を渡すとその点の側へ寄せ、dare は窓口の記録の種類
export type IwaSotoProvider = (
	gun: Gun.Gun,
	x: number,
	z: number,
	refX: number?,
	refZ: number?,
	dare: Rakuseki.Yose?
) -> (number, number)

local EnemyService = {}

-- プレイヤー（味方軍）を狙って攻撃する体の軍。窓口で出した敵もこの軍にする
local AITE_GUN: Gun.Gun = "Tekigun"

local gekihaEvent = Instance.new("BindableEvent")
-- プレイヤーが体を倒したときに、種類（Genin・Jonin）・倒れた体の軍・倒れた位置（Vector3）・倒したプレイヤー・部隊 ID
-- （部隊の下忍の個体なら。窓口で出した敵は nil）で発火する。救援数と、窓口で出した下忍の拠点の耐久（KyotenService）が受ける
EnemyService.gekiha = gekihaEvent.Event

local tsuisekiChangedEvent = Instance.new("BindableEvent")
-- 追跡を絞る部隊の下忍の個体の追跡の様子が変わったときに、モデル・部隊 ID・出来事（HonjinBunri.TsuisekiHenka）で発火する
-- （HonjinBunriService の首領戦の記録が受ける）
EnemyService.tsuisekiChanged = tsuisekiChangedEvent.Event

local kotaiDefeatedEvent = Instance.new("BindableEvent")
-- 部隊の下忍の個体が倒れたときに、モデル・部隊 ID・軍・倒れた位置（Vector3）・とどめを刺したプレイヤー（いなければ nil）・
-- 兵数の減少を拠点の耐久に数えないか（silent）・個体戦で相手の個体に倒されたか（kotaisen）で発火する。倒した人によらず
-- 発火する（GeninKotaiService が兵数を1減らし、個体戦で倒されたなら交戦の損害にも数える）
EnemyService.kotaiDefeated = kotaiDefeatedEvent.Event

-- 将（上忍・首領・付いてくる人物）の型のとどめで倒れた下忍の個体の数（将の ID → 数）と、数え始めた時刻（os.clock）。
-- 確認用で、ゲームの決まりには使わない（窓口の DumpShoGekiha で読み、reset で数え直す）
EnemyService.shoGekiha = {} :: { [string]: number }
EnemyService.shoGekihaHajime = os.clock()

local zensenDefeatedEvent = Instance.new("BindableEvent")
-- 交戦の計算の損害で個体を倒れさせた（defeatKotai）ときに、モデル・部隊 ID・軍・倒れた位置（Vector3）で発火する（兵数は
-- 交戦の計算で減らし終えているので、kotaiDefeated では知らせない。HojuTempoService の下忍待ちの記録が、近くの下忍が倒れた
-- ことに数える）
EnemyService.zensenDefeated = zensenDefeatedEvent.Event

local enemiesFolder: Folder
-- プールの体を置くフォルダと位置（start で決める）
local poolFolder: Folder
local parkCFrame = CFrame.identity
-- 種類・軍・色ごとの体のひな形とプール。色は templateFor が決める
local templates: { [string]: Template } = {}
-- 作って、まだ壊していない体
local rigs: { [Model]: Rig } = {}
local radii: { [string]: number } = {}
-- 部隊 ID から部隊の位置を引く関数（GeninKotaiService が登録する）
local homeProvider: ((butaiId: string) -> Vector3?)? = nil
-- 部隊 ID から交戦中の部隊の様子を引く関数（GeninKotaiService が登録する）。交戦していなければ nil を返す
local kosenProvider: ((butaiId: string) -> KosenInfo?)? = nil
-- 部隊 ID から追跡を絞る部隊の様子を引く関数（HonjinBunriService が登録する）。絞らなければ nil を返す
local tsuisekiProvider: ((butaiId: string) -> TsuisekiInfo?)? = nil
-- 部隊 ID から、撤退か突破で行き先へ動いている部隊か（個体がプレイヤーを狙わない）を引く関数（HoshinService が登録する。#102）
local tettaiProvider: ((butaiId: string) -> boolean)? = nil
-- 部隊 ID から、将へ走る増援の部隊（合流する前）で個体の狙いを抑えるかを引く関数（GeninKotaiService が登録する。#181）
local zoenProvider: ((butaiId: string) -> boolean)? = nil
-- 部隊 ID から、持ち場で構える部隊の様子を引く関数（TobidoguService が登録する。#403）。構えない部隊は nil を返す
local mochibaProvider: ((butaiId: string) -> MochibaInfo?)? = nil
-- 斬りかかられる単騎の上忍の個体の一覧を返す関数（JoninKotaiService が登録する。#102）
local tankiProvider: (() -> { TankiMato })? = nil
-- 単騎の上忍の個体のほかに斬りかかられる的の一覧を返す関数（名前ごとに何本でも。#564）。守る人物（付いてくる人物）の体
-- （名前 Goei。TsuijuService が登録する。#159 の PM判断 2026-11-21）と、壊せる物（名前 Kowasemono。KowasemonoService が
-- 登録する。#564）。単騎の上忍の個体と同じ的（TankiMato）として、同じ決まり（Tanki.semeOf）で斬りかかる
local matoProviders: { [string]: () -> { TankiMato } } = {}
-- 部隊 ID から、その部隊が追っている相手の軍の将のキャラクター ID を引く関数（きっかけの敵将を追う伏兵部隊。FukuheiService が
-- 登録する。#113）。追っていなければ nil を返す
local tsuigekiProvider: ((butaiId: string) -> string?)? = nil
-- 最後の判断で引いた、キャラクター ID から引く単騎の上忍の個体
local matoById: { [string]: TankiMato } = {}
-- 軍と位置を受け、その軍の体を止める落石の岩の並びの中なら岩の外へ寄せた位置を返す関数（RakusekiService.sotoOf を
-- RakusekiService が登録する。RakusekiService は KyotenService を通してこのモジュールを読むので、ここからは読めない）
local iwaSotoProvider: IwaSotoProvider? = nil
-- 軍を受け、その軍の体を止める落石の岩の並びを返す関数（RakusekiService が登録する。#114。iwaSotoProvider と同じ理由で、ここからは
-- RakusekiService を読めない）
local iwaProvider: ((gun: Gun.Gun) -> { Rakuseki.Narabi })? = nil
-- 持ち場の並びの席（#425）で個体が倒れた時刻（os.clock。部隊 ID → 席の番号 → 時刻）。SekiMachi 秒のあいだ席を配らない（#532）
local sekiTaoreta: { [string]: { [number]: number } } = {}
-- 最後に考えたときに引いた、軍ごとの、その軍の体を止める落石の岩の並び（見通しの mitooshiOf が見る。#114）
local iwaByGun: { [Gun.Gun]: { Rakuseki.Narabi } } = { Mikatagun = {}, Tekigun = {} }
-- 交戦中の部隊の敵軍の個体がプレイヤーを狙うか。窓口の SetKosenAggro で切り替える（確認用）
local kosenAggro = true
local enemies: { [Model]: Enemy } = {}
-- 倒れた姿を見せている体（倒れたときの処理を終え、プールへ返すのを待つ）
local corpses: { [Model]: Enemy } = {}
local aliveCount = 0
-- 先読み。最後に先読みしたステージ ID、ひな形ごとの先読みの数、作っている途中か（窓口の確認用）と、
-- 出撃し直したら前の先読みをやめるための番号
local prewarmStage: string? = nil
local prewarmTargets: { [Template]: number } = {}
local prewarming = false
local prewarmRun = 0
-- 敵に振る番号。モデルの名前を種類と番号（Genin1、Jonin2…）にする
local nextNumber = 1
-- 体が動くか（敵軍の体はプレイヤーに近づいて攻撃し、部隊の下忍の個体は部隊について歩く）。
-- 窓口の SetEnemyAI で切り替える（止めても攻撃の反応と毒は進む）
local aiEnabled = true
-- 窓口の SetGeninLandFade で差し替えた、吹き飛び・打ち上げからダウンへ移るときに重ねる秒数（nil は Config.luau の
-- GeninMotion 節の LandFade。サーバーを止めるまで続く。確認用）
local landFadeOverride: number? = nil
-- サーバーで倒れるモーションの読み込みを始めたか
local taoreYomikomi = false
-- 攻撃トークン。下忍はモデルの名前、プレイヤーは UserId の文字列で引く
local tokens = KogekiToken.new()
-- 最後に考えたときの、プレイヤーのキーごとの攻撃トークンの候補（窓口の DumpKogekiToken で出す）
local lastCandidates: { [string]: { KogekiToken.Candidate } } = {}
-- 攻撃トークンの受け渡しと攻撃を出力に出すか。窓口の LogKogekiToken で切り替える
local logTokens = false
-- 負荷の記録に知らせる関数（記録の間だけ登録される）
local fukaListener: FukaListener? = nil
-- 部隊 ID ごとの、個体戦の相手の選び方の記録（窓口の DumpKosenKotai。#89 の PM判断 2026-10-22 13:45 の前後を比べる）。
-- 交戦を始めたとき（resetKirikomiKiroku）と戦闘のフェーズの終わりに数え直す
local kirikomiKiroku: { [string]: KirikomiKiroku } = {}
-- 部隊 ID ごとの、個体戦の組を外して部隊が追う将の斬りかかりへ回った個体の数（伏兵の追撃。窓口の DumpFukuhei の kotai の
-- kosenKara。#113）。戦闘のフェーズの終わりに数え直す
local kosenKaraSeme: { [string]: number } = {}
-- 最後に記録の時間を数えた時刻（os.clock）
local lastKirokuAt: number? = nil
-- 斬りの結果の数と、最近の斬りの記録（窓口の DumpKiri。#99 の踏み込みと斬る瞬間の命中を確かめる）
local kiriKazu: { [KiriKekka]: number } = { Atari = 0, Todokazu = 0, Chudan = 0 }
local kiriRireki: { KiriKiroku } = {}
-- 最近の斬りの記録を残す数
local KIRI_RIREKI_MAX = 20
-- 攻撃が届く距離より、この距離（スタッド）だけ手前で止まる
local STAND_OFF_MARGIN = 0.5
-- Humanoid:MoveTo は、止まった状態から歩かせると目標の手前（スタッド。Studio で測ると 0.7〜0.8）で止まる。
-- 攻撃トークンを持つ下忍は、この分だけ内側を目指し、攻撃が届く距離の内で止まる
local ARRIVAL_GAP = 0.8
-- プレイヤーの中心からこの距離（スタッド）より近くにいるときは、1回の判断で進む距離を STEP に抑え、
-- 囲みの輪の上を回り込む
local NEAR_RANGE = 10
local STEP = 3
-- 倒れているときの、地面から HumanoidRootPart の中心までの高さ（体の大きさの倍率を掛ける）
local LIE_HEIGHT = 1
-- 下忍のモーションの優先度の名前（Motions.geninPriorityOf）から引く、トラックの優先度
local MOTION_PRIORITIES: { [Motions.GeninPriority]: Enum.AnimationPriority } = {
	Idle = Enum.AnimationPriority.Idle,
	Movement = Enum.AnimationPriority.Movement,
	Action = Enum.AnimationPriority.Action,
	Action2 = Enum.AnimationPriority.Action2,
}
-- 毒の間に出す緑の煙の名前と色
local POISON_NAME = "Doku"
local POISON_COLOR = Color3.fromRGB(110, 210, 70)
local POISON_SECONDARY_COLOR = Color3.fromRGB(40, 110, 30)
-- プールの体を置く水平の位置（区画とロビーから遠い位置）と、FallenPartsDestroyHeight から上げる高さ（スタッド）。
-- 地面の下の、体が消える高さより上に置く
local POOL_X = -20000
local POOL_Z = -20000
local POOL_LIFT = 100

-- 種類の能力値と頭上の表示を Humanoid に当てる（ひな形を作るときと、体を出すとき）
local function applyDef(humanoid: Humanoid, kind: string, def: EnemyDef)
	humanoid.DisplayName = def.DisplayName
	humanoid.MaxHealth = def.MaxHealth
	humanoid.Health = def.MaxHealth
	humanoid.WalkSpeed = def.WalkSpeed
	-- 下忍は頭上表示を出さず、上忍だけ名前と体力バーを出す
	humanoid.DisplayDistanceType = if kind == "Jonin"
		then Enum.HumanoidDisplayDistanceType.Viewer
		else Enum.HumanoidDisplayDistanceType.None
end

local function buildTemplate(kind: string, def: EnemyDef, color: Color3): Model
	local description = Instance.new("HumanoidDescription")
	description.HeadColor = color
	description.TorsoColor = color
	description.LeftArmColor = color
	description.RightArmColor = color
	description.LeftLegColor = Color3.fromRGB(40, 40, 40)
	description.RightLegColor = Color3.fromRGB(40, 40, 40)
	description.HeightScale = def.Scale
	description.WidthScale = def.Scale
	description.DepthScale = def.Scale
	description.HeadScale = def.Scale

	local model = Players:CreateHumanoidModelFromDescription(description, Enum.HumanoidRigType.R15)
	model.Name = kind

	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	applyDef(humanoid, kind, def)
	humanoid.BreakJointsOnDeath = false

	return model
end

-- 組んだ骨の体 body の写しから、種類 kind の体のひな形を作る（#142）。能力値と頭上の表示は R15 の体と同じく applyDef で当て、
-- 体は塗らない。種類の Scale が 1 でなければ、モデルの縮尺と HipHeight に掛ける（骨の体の HipHeight は KaradaService が
-- 縮めた後の大きさで決めているので、ScaleTo が掛けるかによらず書き直す）
local function buildKaradaTemplate(kind: string, def: EnemyDef, body: Model): Model
	local model = body:Clone()
	model.Name = kind
	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	if def.Scale ~= 1 then
		local hipHeight = humanoid.HipHeight
		model:ScaleTo(model:GetScale() * def.Scale)
		humanoid.HipHeight = hipHeight * def.Scale
	end
	applyDef(humanoid, kind, def)
	humanoid.BreakJointsOnDeath = false
	return model
end

-- 種類・軍・色の体のひな形。初めて使う組み合わせなら、ひな形と空のプールを作って覚える。
-- 色は、敵軍なら種類と渡した色（クランの色）によらず軍の色（Colors.Body。#142 の PM判断 2026-10-23「本番モデル導入までの
-- 敵味方識別を先行」）、味方軍は渡した色、渡さなければ ENEMY_COLORS の色。体はひな形を複製して作り、使い回すときも
-- 同じひな形のプールへ返すので、初期配置・補充・増援・出し直し・先読みの体のどれも、敵軍は軍の色で出る
-- （部隊 ID を別の軍の部隊が使い直したら、GeninKotaiService が前の軍の体を消し、新しい軍のひな形から出し直す）。
-- 下忍でクラン clan の型紙の骨の体を組めていれば（代役も数える）、色によらず骨の体のひな形にする（#142。ヘッダーの
-- 「骨の体の下忍」）。組めていなければ、今までどおり R15 の体のひな形。
-- heiKarada（部隊の兵の体。#383 #384）を渡すと、その型紙の骨の体を組めていればクランの型紙より先にそれを使う
local function templateFor(
	kind: string,
	gun: Gun.Gun,
	color: Color3?,
	clan: Characters.ClanId?,
	heiKarada: string?
): Template
	local paint = Colors.Body[gun] or color or ENEMY_COLORS[kind]
	local koho = Karada.geninKohoOf(kind, gun, clan, heiKarada)
	local body: Model? = nil
	for i, id in koho do
		body = KaradaService.readyBodyOf(id)
		if body then
			break
		end
		if i < #koho then
			-- 先の型紙（部隊の兵の体・敵軍の赤い体）を組めていない（型紙が無い・組めなかった・組んでいる途中）ので、次の型紙の体で出す
			KaradaService.warnNotReady(id, if id == heiKarada then "部隊の兵の体" else "敵軍の下忍の体")
		end
	end
	local karada = if body then body.Name else nil
	local key = Karada.hinagataKeyOf(kind, gun, paint:ToHex(), karada)
	local existing = templates[key]
	if existing then
		return existing
	end
	local model = if body
		then buildKaradaTemplate(kind, ENEMY_DEFS[kind], body)
		else buildTemplate(kind, ENEMY_DEFS[kind], paint)
	local sunpo = model:GetExtentsSize()
	-- 下忍はひな形に武器を持たせる（複製した体もプールの体も持つ。#142）。武器を持たない体（#383 #384）には付けない
	if kind == "Genin" and not Karada.bukiNashiKa(karada) then
		Appearance.attachGeninBuki(model)
	end
	-- 体はプレイヤーにもほかの体にもぶつからない。軍のグループにするのは、秘計の落石の岩が相手の軍の体だけを止めるため。
	-- 複製した体もこのグループになる
	local group = CollisionGroups.kotaiGroupOf(gun)
	CollisionGroups.apply(model, group)
	local template: Template = {
		key = key,
		kind = kind,
		gun = gun,
		color = paint,
		karada = karada,
		model = model,
		sunpo = sunpo,
		group = group,
		pool = KotaiPool.new(Config.KotaiPool.MaxIdle[gun]),
	}
	templates[key] = template
	return template
end

-- 窓口で出した敵（敵軍。部隊に属さない）のクラン。出撃しているステージの敵軍のクラン（下忍の骨の体の型紙を選ぶ。#142。
-- 敵軍の部隊の下忍の個体と同じひな形になる）。ロビーでは nil（R15 の体）
local function madoguchiClanOf(): Characters.ClanId?
	local stageId = StageService.getStage()
	local stage = if stageId then Stages.get(stageId) else nil
	return if stage then Stages.clanOf(stage, AITE_GUN) else nil
end

-- position から range（スタッド）以内で一番近い、倒れていないプレイヤー。allow を渡すと、allow が true を返すプレイヤーだけ
local function findNearestTarget(
	position: Vector3,
	range: number,
	allow: ((player: Player, root: BasePart) -> boolean)?
): (Player?, BasePart?)
	local bestPlayer, bestRoot, bestDistance = nil, nil, range
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if humanoid and root and humanoid.Health > 0 then
			local distance = (root.Position - position).Magnitude
			if distance < bestDistance and (not allow or allow(player, root)) then
				bestPlayer, bestRoot, bestDistance = player, root, distance
			end
		end
	end
	return bestPlayer, bestRoot
end

-- 攻撃トークンを持たずに待っている下忍か（味方軍の下忍の個体は攻撃トークンを持たないので、いつも true）
local function isWaiting(enemy: Enemy): boolean
	return enemy.kind == "Genin" and KogekiToken.ownerOf(tokens, enemy.model.Name) == nil
end

-- 下忍がよける、下忍でない体の種類（上忍と首領・付いてくる人物・プレイヤー。#196。Kasanari.luau）
local YOKERU_SHURUI: { Kasanari.Shurui } = { "Jonin", "Goei", "Player" }

-- 立ち位置を決めるときの近くの体（体が重なりうる距離にいる、生きている体。軍によらない）。
-- attackersOnly なら待っている下忍を除く（攻撃する下忍が、外側で待つ下忍や味方軍の下忍の個体にずらされて
-- 攻撃が届かなくならないように）。except は除く体（個体戦の相手。相手を囲む位置を、相手自身でずらさない）。
-- 上忍と首領・付いてくる人物・プレイヤーの体も入れる（#196。mato は除く体のモデル。囲む相手・斬りかかる相手自身でずらさない）
local function neighborsOf(
	enemy: Enemy,
	attackersOnly: boolean,
	except: Enemy?,
	mato: Instance?
): { EnemySpacing.Neighbor }
	local list = {}
	local position = enemy.root.Position
	for _, other in enemies do
		if
			other ~= enemy
			and other ~= except
			and other.humanoid.Health > 0
			and not (attackersOnly and isWaiting(other))
		then
			local p = other.root.Position
			local reach = enemy.radius + other.radius
			if math.abs(p.X - position.X) < reach and math.abs(p.Z - position.Z) < reach then
				table.insert(list, { x = p.X, z = p.Z, radius = other.radius })
			end
		end
	end
	return Kasanari.tasu(list, YOKERU_SHURUI, position.X, position.Z, enemy.radius, mato, nil, Config.Kasanari.HeiYoyu)
end

local function removePoisonLook(enemy: Enemy)
	local fire = enemy.root:FindFirstChild(POISON_NAME)
	if fire then
		fire:Destroy()
	end
end

-- 毒の間なら、間隔ごとに毒のダメージを与える。毒が切れたら見た目を外す。
-- 下忍の体の毒は時間（untilTime）で数える。将は回数で数える（JoninService.poison。時刻の足し算の誤差で回数がぶれないよう）。
-- 数え方の差は残す（PM の仮の判断 2026-12-01 #226）
local function updatePoison(enemy: Enemy, now: number)
	local poison = enemy.poison
	if not poison then
		return
	end
	while now >= poison.nextTick and poison.nextTick <= poison.untilTime and enemy.humanoid.Health > 0 do
		poison.nextTick += Config.Poison.Interval
		if poison.attacker and poison.attacker.Parent then
			enemy.lastHitBy = poison.attacker
		end
		enemy.lastHitSilent = false
		enemy.kotaisenHit = false
		enemy.humanoid:TakeDamage(Config.Poison.Damage)
	end
	if now >= poison.untilTime or enemy.humanoid.Health <= 0 then
		enemy.poison = nil
		removePoisonLook(enemy)
	end
end

-- 攻撃トークンで引くプレイヤーのキー
local function keyOf(player: Player): string
	return tostring(player.UserId)
end

local function horizontalDistance(a: Vector3, b: Vector3): number
	local dx, dz = a.X - b.X, a.Z - b.Z
	return math.sqrt(dx * dx + dz * dz)
end

-- 体を point へ歩かせる（Humanoid:MoveTo）。歩く先は、骨の体の歩きの速さを寄せる先に覚える（yoseIdo。#142）
local function aruku(enemy: Enemy, point: Vector3)
	enemy.humanoid:MoveTo(point)
	enemy.ikisaki = point
end

-- 体をその場で止める（Humanoid:Move に 0）
local function tomaru(enemy: Enemy)
	enemy.humanoid:Move(Vector3.zero)
	enemy.ikisaki = nil
end

-- 歩くのをやめさせる（Hanno.stopWalking。前の MoveTo の歩く先も消す）
local function stopWalking(enemy: Enemy)
	Hanno.stopWalking(enemy.body)
	enemy.ikisaki = nil
end

-- 軍 gun の体を出す・置き直す位置 (x, z) が、その軍を止める落石の岩の並びの中なら、岩の外へ寄せた位置（(refX, refZ) を渡すと
-- その点の側）。寄せる関数が登録されていないか、失敗したらそのまま
local function iwaSoto(
	gun: Gun.Gun,
	x: number,
	z: number,
	refX: number?,
	refZ: number?,
	dare: Rakuseki.Yose
): (number, number)
	local provider = iwaSotoProvider
	if not provider then
		return x, z
	end
	local ok, nx, nz = pcall(provider, gun, x, z, refX, refZ, dare)
	if not ok then
		warn(`EnemyService: 落石の岩の外へ寄せられなかった: {nx}`)
		return x, z
	end
	return nx, nz
end

-- 体が position から (x, z) へ向かうときに歩く次の点（MichiShohekiService.nextPoint）。道の障壁を置いている間は範囲の中へ
-- 寄せて壁を回り込み、障害物の当たり（ShogaiService）があれば幹や陣幕を回り込む。どちらも無ければ (x, z) のまま
local function michiGoal(position: Vector3, x: number, z: number): (number, number)
	return MichiShohekiService.nextPoint(position.X, position.Z, x, z)
end

-- 道の障壁を置いている間、行き先 point を範囲の中へ寄せた点（置いていなければそのまま）
local function michiPoint(point: Vector3): Vector3
	if MichiShohekiService.isActive() then
		local x, z = MichiShohekiService.clamp(point.X, point.Z)
		return Vector3.new(x, point.Y, z)
	end
	return point
end

-- 部隊の位置 home の周りの、個体 enemy の戻る位置（道の障壁の範囲の中へ寄せた点）。将の体の周りの穴 ana（Kasanari.shoAna）の
-- 中なら穴の縁へ出して、もう一度範囲の中へ寄せる（#196。穴が無ければ、今までどおり部隊の位置に自分の位置のずれを足した点）
-- zure を渡すと、自分の位置のずれの代わりに使う（持ち場の並びの席。#425）
local function modoriIchi(enemy: Enemy, home: Vector3, ana: { EnemySpacing.Neighbor }, zure: Vector3?): Vector3
	local goal = michiPoint(home + (zure or enemy.offset))
	if #ana == 0 then
		return goal
	end
	local soto = EnemySpacing.anaSoto({ x = goal.X, z = goal.Z }, ana, enemy.spin)
	if soto.x == goal.X and soto.z == goal.Z then
		return goal
	end
	return michiPoint(Vector3.new(soto.x, goal.Y, soto.z))
end

-- 道の障壁を置いている間の、2点の間に壁が無いかを確かめる関数。置いていなければ nil
local function shohekiMitooshi(): Kotaisen.Mitooshi?
	if MichiShohekiService.isActive() then
		return MichiShohekiService.mitooshi
	end
	return nil
end

-- 軍 gun の体が、2点の間を見通せるかを確かめる関数（個体戦の相手選びと攻撃・単騎の上忍への斬りかかりの攻撃・狙うプレイヤーと
-- プレイヤーへの攻撃）。道の障壁を置いている間は壁が無いか（shohekiMitooshi）、その軍を止める落石の岩があれば、岩の並びを
-- 横切らないか（Rakuseki.mitooshiOf。#114 の PM判断 2026-10-24 15:45・17:45「岩を挟んだまま相互ダメージを継続しない」。前は道の
-- 障壁だけを見ていて、岩の向こうの相手を選んだ個体が岩の面まで寄って立ち止まりえた）。どちらも無ければ nil
local function mitooshiOf(gun: Gun.Gun): Kotaisen.Mitooshi?
	return Rakuseki.mitooshiOf(iwaByGun[gun] or {}, shohekiMitooshi())
end

-- 軍ごとの、その軍の体を止める落石の岩の並びを引き直す（考える間隔の始めに1回。関数が無いか失敗したら岩は無いとみなす）
local function refreshIwa()
	local provider = iwaProvider
	for _, gun in Gun.list do
		local list: { Rakuseki.Narabi } = {}
		if provider then
			local ok, result = pcall(provider, gun)
			if ok and type(result) == "table" then
				list = result
			elseif not ok then
				warn(`EnemyService: 落石の岩の並びを引けなかった: {result}`)
			end
		end
		iwaByGun[gun] = list
	end
end

-- 吹き飛んで飛んでいる・倒れている・起き上がっている下忍は、攻撃トークンを持たない（のけぞりの間は持ったまま）
local function isDowned(enemy: Enemy): boolean
	local kind = Hanno.kindOf(enemy.body)
	return kind == "Air" or kind == "Down" or kind == "GetUp"
end

local function logToken(message: string)
	if logTokens then
		print(`[KogekiToken] {message}`)
	end
end

-- center から point までの水平の距離が maxReach より遠ければ、同じ向きで maxReach の位置へ寄せる
local function clampReach(point: EnemySpacing.Point, center: EnemySpacing.Point, maxReach: number): EnemySpacing.Point
	local dx, dz = point.x - center.x, point.z - center.z
	local reach = math.sqrt(dx * dx + dz * dz)
	if reach <= maxReach or reach < 1e-6 then
		return point
	end
	return { x = center.x + dx / reach * maxReach, z = center.z + dz / reach * maxReach }
end

-- 攻撃トークンを、各プレイヤーを狙っている下忍に合わせて返したり渡したりする
local function updateTokens(candidates: { [Player]: { KogekiToken.Candidate } }, now: number)
	table.clear(lastCandidates)
	for _, player in Players:GetPlayers() do
		local key = keyOf(player)
		local list = candidates[player] or {}
		lastCandidates[key] = list
		local changes = KogekiToken.update(tokens, key, list, now)
		local parts = {}
		if #changes.released > 0 then
			table.insert(parts, `{table.concat(changes.released, "、")} が返した`)
		end
		if #changes.given > 0 then
			table.insert(parts, `{table.concat(changes.given, "、")} が受け取った`)
		end
		if #parts > 0 then
			local count = KogekiToken.count(tokens, key)
			logToken(`{player.Name}: {table.concat(parts, "、")}（持っている {count} 体）`)
		end
	end
end

-- 体に流すモーションの体の種類（骨の体は Bone。攻撃と被弾の反応の ID と区間を体で選ぶ。#142）
local function bodyOf(rig: Rig): Motions.Body
	return if rig.part then "Bone" else "R15"
end

-- 体の Animator に、下忍のモーションの項目 item の、体の種類で選んだ今の ID（窓口で一時 ID に差し替えていればその一時 ID）の
-- トラックを読み込む。読み込んだものは体ごと・項目ごとに使い回し（プールをまたいでも残す）、ID が変わっていたら前のトラックを
-- 捨てて読み込み直す。ID が 0 か、読み込めなければ nil
local function trackFor(rig: Rig, item: string): AnimationTrack?
	-- 獣の体はアニメーションを流さない（#383 #384）
	if rig.kemono then
		return nil
	end
	local content = Motions.geninContentOf(item, bodyOf(rig))
	local tracks = rig.motion.tracks
	local loaded = tracks[item]
	if loaded then
		if loaded.content == content then
			return loaded.track
		end
		tracks[item] = nil
		loaded.track:Stop(0)
		loaded.track:Destroy()
	end
	if not content then
		return nil
	end
	local animator = rig.humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		local created = Instance.new("Animator")
		created.Parent = rig.humanoid
		animator = created
	end
	local animation = Instance.new("Animation")
	animation.AnimationId = content
	local ok, result = pcall(function(): AnimationTrack
		return (animator :: Animator):LoadAnimation(animation)
	end)
	if not ok then
		warn(`EnemyService: 下忍のモーション {item}（{content}）を読み込めなかった: {result}`)
		return nil
	end
	local track = result :: AnimationTrack
	tracks[item] = { content = content, track = track }
	return track
end

-- 待機か移動のモーション item をくり返し流す（nil なら止める）。同じ項目を流していれば何もしない（restart なら流し直す）。
-- 移動は、歩く速さと GeninMotion 節の RunSpeed の比の速さで流す。ID が 0 の項目は流さない
local function setLocomotion(rig: Rig, item: string?, restart: boolean?)
	local motion = rig.motion
	if motion.locomotion == item and not restart then
		return
	end
	local fade = Config.GeninMotion.LocomotionFade
	local previous = motion.locomotionTrack
	motion.locomotion = item
	motion.locomotionTrack = nil
	if previous then
		previous:Stop(fade)
	end
	if not item then
		return
	end
	local track = trackFor(rig, item)
	if not track then
		return
	end
	track.Priority = MOTION_PRIORITIES[Motions.geninPriorityOf(item)]
	track.Looped = true
	local speed = if item == "Run"
		then Motions.geninRunPlaybackOf(rig.humanoid.WalkSpeed, Config.GeninMotion.RunSpeed)
		else 1
	track:Play(fade, 1, speed)
	motion.locomotionTrack = track
end

-- 体の水平の速さ（スタッド/秒）。固定している体（飛んでいる間・倒れている間・起き上がっている間）は止まっているとみなす
local function horizontalSpeedOf(root: BasePart): number
	if root.Anchored then
		return 0
	end
	local velocity = root.AssemblyLinearVelocity
	return math.sqrt(velocity.X * velocity.X + velocity.Z * velocity.Z)
end

-- 体の水平の速さで、待機と移動のどちらを流すかを選び直す（Motions.geninLocomotionOf）。
-- 移動を流している体は、止まってから GeninMotion 節の IdleDelay 秒たつまで移動のまま
local function chooseLocomotion(rig: Rig, now: number)
	local params = Config.GeninMotion
	local motion = rig.motion
	local speed = horizontalSpeedOf(rig.root)
	if speed > params.MoveThreshold then
		motion.stillSince = nil
	elseif not motion.stillSince then
		motion.stillSince = now
	end
	local stillSince = motion.stillSince
	local stillFor = if stillSince then now - stillSince else 0
	setLocomotion(
		rig,
		Motions.geninLocomotionOf(motion.locomotion, speed, stillFor, params.MoveThreshold, params.IdleDelay)
	)
end

-- 下忍の体の待機と移動のモーションを、今の様子で決め直す（Motions.geninLocomotionMode）。倒れた体と、飛んでいる間・
-- 倒れている間は止める。のけぞりと起き上がりの間はその場で止めているので待機にし、反応の最中でなければ体の速さで選ぶ
local function refreshLocomotion(enemy: Enemy, now: number)
	local rig = rigs[enemy.model]
	if not rig then
		return
	end
	local alive = enemies[enemy.model] == enemy and enemy.humanoid.Health > 0
	local mode = if alive then Motions.geninLocomotionMode(Hanno.kindOf(enemy.body)) else "None"
	if mode == "Speed" then
		chooseLocomotion(rig, now)
	elseif mode == "Idle" then
		setLocomotion(rig, "Idle")
	else
		setLocomotion(rig, nil)
	end
end

-- 間隔ごとに、出ている下忍の体の待機と移動を選び直す
local function updateLocomotion(now: number)
	for _, enemy in enemies do
		if enemy.kind == "Genin" then
			refreshLocomotion(enemy, now)
		end
	end
end

-- 下忍の攻撃のモーション（Motions.Genin.Attack）を1回流す。流したら true（下忍でない体と、ID が 0 か読み込めなければ false）
local function playAttack(enemy: Enemy): boolean
	local rig = rigs[enemy.model]
	if enemy.kind ~= "Genin" or not rig then
		return false
	end
	-- 獣の体（#383 #384）は、噛みつきか飛びかかりを、決めの姿が斬る瞬間に来るよう全員の画面で流す
	if rig.kemono then
		Kemono.kaku(enemy.model, Kemono.kogekiMeiOf(math.random()), workspace:GetServerTimeNow(), enemy.def.KiruMa)
		return true
	end
	-- 止まって攻撃する体は、止まってからの IdleDelay 秒を待たずに待機にする（走る足のまま攻撃しないように）
	if rig.motion.locomotion == "Run" and horizontalSpeedOf(rig.root) <= Config.GeninMotion.MoveThreshold then
		setLocomotion(rig, "Idle")
	end
	local track = trackFor(rig, "Attack")
	if not track then
		return false
	end
	track.Priority = MOTION_PRIORITIES[Motions.geninPriorityOf("Attack")]
	MotionPlayer.play(track, {
		source = Motions.geninSourceOf("Attack", bodyOf(rig)),
		fade = Config.GeninMotion.ActionFade,
		endFade = Config.GeninMotion.AttackEndFade,
		looped = false,
		hold = false,
	})
	rig.motion.attackTrack = track
	return true
end

-- 被弾の反応のモーション item を、攻撃より上の優先度で1回流す（nil なら止める）。前の反応のモーションは止め、
-- 反応を始めたら攻撃のモーションも止める。区間の終わりの姿で、次の反応か反応の終わりまで残す。ID が 0 の項目は流さない。
-- 前の反応のモーションから重ねて移る秒数は Motions.geninReactionFadeOf（吹き飛び・打ち上げからダウンへは LandFade）
local function playReaction(rig: Rig, item: string?)
	local motion = rig.motion
	-- 獣の体（#383 #384）は、怯みか倒れる動きを全員の画面で流す（起き上がりと反応の終わりは戻す）
	if rig.kemono then
		motion.reactionItem = item
		Kemono.hannoWo(rig.model, item, workspace:GetServerTimeNow())
		return
	end
	local fade = Motions.geninReactionFadeOf(
		motion.reactionItem,
		item,
		Config.GeninMotion.ActionFade,
		landFadeOverride or Config.GeninMotion.LandFade
	)
	local previous = motion.reactionTrack
	motion.reactionTrack = nil
	motion.reactionItem = nil
	if previous then
		previous:Stop(fade)
	end
	if not item then
		return
	end
	local attack = motion.attackTrack
	motion.attackTrack = nil
	if attack then
		attack:Stop(fade)
	end
	local track = trackFor(rig, item)
	if not track then
		return
	end
	track.Priority = MOTION_PRIORITIES[Motions.geninPriorityOf(item)]
	MotionPlayer.play(track, {
		source = Motions.geninSourceOf(item, bodyOf(rig)),
		duration = Config.EnemyReaction.TaoreByo[item],
		fade = fade,
		looped = false,
		hold = true,
	})
	motion.reactionTrack = track
	motion.reactionItem = item
end

-- 倒れるモーションをサーバーで1回だけ先に読み込む。読み込む前のトラックは長さが 0 で、最初に倒した体の区間が約 0.3 秒だけ等速になり、
-- その後で飛ぶ（#142）。体を作るときの LoadAnimation では長さが 0 のままだった（2026-11-02 の Studio）ので、出した体で重み 0 で流して止める
local function yomikomuTaore(rig: Rig)
	if taoreYomikomi then
		return
	end
	taoreYomikomi = true
	local track = trackFor(rig, "Taore")
	if not track then
		return
	end
	track:Play(0, 0, 0)
	task.delay(Config.EnemyAI.CorpseLifetime, function()
		-- 倒れて流している体は止めない
		if rig.motion.reactionTrack ~= track then
			track:Stop(0)
		end
	end)
end

-- 反応（Hanno）の状態が変わったら、被弾の反応のモーションを流し（反応が終わったら止め）、待機と移動を決め直す。
-- のけぞりと飛ぶ反応は攻撃を受けるたびに流し直し、ダウンと起き上がりは種類が変わったときだけ流す
local function onHannoChanged(enemy: Enemy, state: Hanno.State?, previous: Hanno.State?)
	local model = enemy.model
	local rig = rigs[model]
	-- プールへ返した体には流さない（倒れた姿を見せている間は流す）
	if not rig or (enemies[model] ~= enemy and corpses[model] ~= enemy) then
		return
	end
	local kind = if state then state.kind else nil
	if Motions.geninReactionRestarts(if previous then previous.kind else nil, kind) then
		playReaction(rig, Motions.geninReactionOf(kind, if state then state.reaction else nil, state and state.taore))
	end
	refreshLocomotion(enemy, os.clock())
end

-- 倒れた体の、待機と移動と攻撃のモーションを止める（被弾の反応のモーションは、倒れたまま残す間も続ける）
local function stopActing(rig: Rig)
	setLocomotion(rig, nil)
	local motion = rig.motion
	local attack = motion.attackTrack
	motion.attackTrack = nil
	if attack then
		attack:Stop(Config.GeninMotion.ActionFade)
	end
end

-- 体のモーションをすべてすぐに止める（体をプールへ返すとき）。使い回した体は、何も流れていない状態から出る
local function stopMotions(rig: Rig)
	local motion = rig.motion
	if rig.kemono then
		Kemono.kesu(rig.model)
	end
	motion.locomotion = nil
	motion.locomotionTrack = nil
	motion.stillSince = nil
	motion.attackTrack = nil
	motion.reactionTrack = nil
	motion.reactionItem = nil
	for _, loaded in motion.tracks do
		loaded.track:Stop(0)
	end
end

-- 斬りの結果を数え、最近の記録に残す（窓口の DumpKiri）
local function noteKiri(enemy: Enemy, kiri: Kiri, kotaisen: boolean, kekka: KiriKekka)
	kiriKazu[kekka] += 1
	local dosa = kiri.dosa
	table.insert(kiriRireki, {
		name = enemy.model.Name,
		kotaisen = kotaisen,
		kekka = kekka,
		kyoka = math.round(dosa.allowed * 100) / 100,
		ugoita = math.round(dosa.moved * 100) / 100,
		riyu = dosa.riyu,
	})
	if #kiriRireki > KIRI_RIREKI_MAX then
		table.remove(kiriRireki, 1)
	end
end

-- 斬る瞬間（#99）。斬りの最中のまま、反応せず生きていれば、踏み込みを済ませて onKiru(斬る位置, 向き) で当て、
-- 当てたら true を返させる。モーションが無ければ斬撃の仮エフェクトを出す。斬れなければ踏み込みをやめる
local function kiru(enemy: Enemy, kiri: Kiri, kotaisen: boolean, onKiru: (origin: Vector3, look: Vector3) -> boolean)
	if enemy.kiri ~= kiri then
		return
	end
	if
		enemies[enemy.model] ~= enemy
		or enemy.humanoid.Health <= 0
		or Hanno.busy(enemy.body, os.clock())
		-- 振り始めていた斬りも、決着の演出の間は当てない（下忍どうしの斬りは damage を通らない。#126）。見せ場で戦場を止めている間
		-- （#680）も当てない
		or StageService.getPhase() == "Ketchaku"
		or SentoTomari.chuKa()
	then
		enemy.kiri = nil
		FumikomiDosa.stop(kiri.dosa)
		noteKiri(enemy, kiri, kotaisen, "Chudan")
		return
	end
	-- 斬りの最中のまま、斬る瞬間までの踏み込みを済ませてから、斬りを終える（踏み込みは斬りの最中だけ続けられる）
	FumikomiDosa.settle(kiri.dosa, os.clock())
	FumikomiDosa.stop(kiri.dosa)
	enemy.kiri = nil
	local origin = enemy.root.Position
	if not kiri.motion then
		Vfx.slash(origin, kiri.look)
	end
	local atari = onKiru(origin, kiri.look)
	noteKiri(enemy, kiri, kotaisen, if atari then "Atari" else "Todokazu")
end

-- 攻撃を受けた反応（のけぞり・吹き飛び・打ち上げ）が始まったら、斬る瞬間を待っている斬りをやめる（中断に数える）。
-- 斬る瞬間に反応の最中かを確かめるだけだと、のけぞりが斬る瞬間より先に明けたとき（のけぞりの秒数が斬る瞬間までの KiruMa 以下。
-- 前の上忍は 0.3 秒で同じだった）、のけぞる前に始めた斬りが明けた後に当たる
-- （#99 の PM判断 2026-10-30「雑魚は既存の停止/残存攻撃が実際に働くかを確認」）
local function yameKiri(enemy: Enemy)
	local kiri = enemy.kiri
	if not kiri then
		return
	end
	enemy.kiri = nil
	FumikomiDosa.stop(kiri.dosa)
	noteKiri(enemy, kiri, kiri.kotaisen, "Chudan")
end

-- 斬り（プレイヤーへの攻撃と個体戦の攻撃。#99 の PM判断 2026-10-23）を始める。相手の体 aiteRoot の方を向いて止まり、
-- 攻撃のモーションを流す。斬る瞬間（KiruMa 秒）までの FumikomiJikan 秒で、その向きへ Fumikomi スタッド踏み込み（壁・道の障壁・
-- その軍を止める落石の岩・崖の縁の手前で打ち切り、相手の体へ食い込む手前で止める）、斬る瞬間に onKiru で当てる。
-- 向きは始めに固定する（避けた相手へ向き直らない）。斬る前に反応した（のけぞった・飛んだ）・倒れた・消えた体は斬らない
local function startKiri(
	enemy: Enemy,
	aiteRoot: BasePart,
	kotaisen: boolean,
	onKiru: (origin: Vector3, look: Vector3) -> boolean
)
	local def = enemy.def
	local position = enemy.root.Position
	local target = aiteRoot.Position
	local toward = Vector3.new(target.X - position.X, 0, target.Z - position.Z)
	local current = enemy.root.CFrame.LookVector
	local look = if toward.Magnitude > 1e-3 then toward.Unit else Vector3.new(current.X, 0, current.Z).Unit
	-- 同じ判断で歩かせ始めていても止める（踏み込みと取り合わない）
	stopWalking(enemy)
	local startedAt = os.clock()
	-- 踏み込みを始めた後に決まる、この斬りの中身（踏み込みを続けてよいかの確かめに使う）
	local kiri: Kiri? = nil
	local dosa = FumikomiDosa.start({
		root = enemy.root,
		radius = enemy.radius,
		standHeight = enemy.body.standHeight,
		group = CollisionGroups.kotaiGroupOf(enemy.gun),
		look = look,
		startedAt = startedAt,
		plan = Fumikomi.plan({ def.KiruMa }, def.Fumikomi, def.FumikomiJikan),
		aite = aiteRoot,
		-- 下忍は始めから狙いを固定する（向き直らない）
		tsuibi = 0,
		tsuibiSokudo = 0,
		lockAt = 0,
		passable = if MichiShohekiService.isActive()
			then function(x: number, z: number): boolean
				return MichiShohekiService.contains(x, z)
			end
			else nil,
		alive = function(): boolean
			-- 攻撃を受けた反応（のけぞり・飛ぶ・倒れる）が始まったら、踏み込みをやめる
			return kiri ~= nil and enemy.kiri == kiri and enemies[enemy.model] == enemy and enemy.body.state == nil
		end,
	})
	local started: Kiri = { startedAt = startedAt, look = look, motion = false, dosa = dosa, kotaisen = kotaisen }
	kiri = started
	enemy.kiri = started
	started.motion = playAttack(enemy)
	task.delay(def.KiruMa, kiru, enemy, started, kotaisen, onKiru)
end

-- 兵站切断の個体（#101）の攻撃の間隔を割る倍率。切断でなければ 1
local function hayasaOf(enemy: Enemy): number
	return HeitanSetsudan.hayasaOf(enemy.heitanSetsudan == true)
end

-- 次に攻撃する時刻。Zensen 節の間隔に、乱数の秒数を足す（個体がそろって振らないように）。兵站切断の個体は攻撃の速さで割る（#101）
local function nextSwingTime(enemy: Enemy, now: number): number
	return now + (Config.Zensen.AttackInterval + math.random() * Config.Zensen.AttackRandom) / hayasaOf(enemy)
end

-- 個体戦で、個体 target に相手の個体の攻撃を当て、体力を amount 減らす（origin は攻撃した個体の位置）。倒した人はいないので、
-- 撃破数・救援数に数えない。倒れたら kotaiDefeated に個体戦で倒れたことを添える（部隊の兵数を1減らし、交戦の損害に数える）。
-- 白く光らせてのけぞらせる（吹き飛んでいる・倒れている体はのけぞらせない。空中で浮かせ直さない）
local function hitByKotai(target: Enemy, amount: number, origin: Vector3, now: number)
	if enemies[target.model] ~= target or target.humanoid.Health <= 0 then
		return
	end
	target.lastHitBy = nil
	target.lastHitSilent = false
	target.kotaisenHit = true
	target.lastHitSho = nil
	local downed = isDowned(target)
	Vfx.hit(target.model)
	target.humanoid:TakeDamage(amount)
	if not downed and target.humanoid.Health > 0 then
		Hanno.react(target.body, { reaction = "Flinch", origin = origin, force = 0 }, now)
	end
end

-- 個体戦（#89）。交戦中の部隊の個体を、選んだ相手の個体の手前へ歩かせ、攻撃が届けば攻撃の間隔ごとに斬らせる。
-- 歩く先はほかの体と重ならない相手の手前（EnemySpacing）で、道の障壁を置いている間は壁を回り込む。相手も近づいてくるので、
-- 近すぎても下がらない。攻撃は、届く距離で間に壁が無いとき（Kotaisen.todoku）だけ当てる
local function kirikomu(enemy: Enemy, kirikomi: Kirikomi, now: number)
	local aite = kirikomi.aite
	-- 同じ判断の中でほかの個体が先に倒した相手は追わない（次の判断で選び直す）
	if enemies[aite.model] ~= aite or aite.humanoid.Health <= 0 then
		enemy.kirikomi = nil
		enemy.kasei = nil
		tomaru(enemy)
		return
	end
	local position = enemy.root.Position
	local target = aite.root.Position
	local here = { x = position.X, z = position.Z }
	local center = { x = target.X, z = target.Z }
	local range = enemy.def.AttackRange
	-- 歩いて止まっても攻撃が届く位置を目指す（Humanoid:MoveTo は目標の手前で止まる）
	local standOff = range - STAND_OFF_MARGIN - ARRIVAL_GAP
	local goal = EnemySpacing.goal(here, enemy.radius, center, standOff, neighborsOf(enemy, false, aite), enemy.spin)
	if goal.shifted or goal.distance > standOff + EnemySpacing.TOLERANCE then
		local point = goal.point
		if goal.distance < NEAR_RANGE then
			point = EnemySpacing.stepToward(here, point, center, standOff, STEP)
		end
		local x, z = michiGoal(position, point.x, point.z)
		aruku(enemy, Vector3.new(x, position.Y, z))
	else
		tomaru(enemy)
	end
	if not Kotaisen.todoku(here, center, range, mitooshiOf(enemy.gun)) then
		return
	end
	kirikomi.since = now
	local nextAt = enemy.nextKirikomi
	if not nextAt then
		-- 届いたら、間隔の中のばらけた時刻に最初の攻撃をする。相手を替えても、プレイヤーを狙うのをやめて戻っても、前に斬りを
		-- 始めてから AttackInterval 秒は空ける
		enemy.nextKirikomi = Kotaisen.saishoOf(now, enemy.lastKiri, math.random(), nil, hayasaOf(enemy))
		return
	end
	if now < nextAt then
		return
	end
	enemy.nextKirikomi = nextSwingTime(enemy, now)
	enemy.lastKiri = now
	-- 斬る瞬間に、届く距離で間に壁が無く、正面の扇に相手がいれば当てる（#99。ダメージは攻撃を始めたときの値）
	local damage = kirikomi.damage
	local def = enemy.def
	startKiri(enemy, aite.root, true, function(origin: Vector3, look: Vector3): boolean
		if enemies[aite.model] ~= aite or aite.humanoid.Health <= 0 then
			return false
		end
		local there = aite.root.Position
		local jibun = { x = origin.X, z = origin.Z }
		local aitePoint = { x = there.X, z = there.Z }
		if
			not Kotaisen.todoku(jibun, aitePoint, def.AttackRange, mitooshiOf(enemy.gun))
			or not Fumikomi.todoku(
				origin.X,
				origin.Z,
				look.X,
				look.Z,
				there.X,
				there.Z,
				def.AttackRange,
				def.KiruKakudo
			)
		then
			return false
		end
		hitByKotai(aite, damage, origin, os.clock())
		return true
	end)
end

-- 単騎の上忍の個体への斬りかかり（#102）。個体戦と同じく、上忍の手前（ほかの体と重ならない位置。EnemySpacing）へ歩き、攻撃が
-- 届けば攻撃の間隔ごとに斬る。斬る瞬間に、届く距離で間に壁が無く、正面の扇に上忍がいれば、上忍の個体の ataru で当てる
local function semeru(enemy: Enemy, seme: Seme, mato: TankiMato, now: number)
	local root = mato.root
	if not root.Parent then
		enemy.seme = nil
		tomaru(enemy)
		return
	end
	local position = enemy.root.Position
	local target = root.Position
	local here = { x = position.X, z = position.Z }
	local center = { x = target.X, z = target.Z }
	-- 大きい的（#564 の壊せる物）は、外側の半径 haba の分だけ遠くから届く
	local range = enemy.def.AttackRange + (mato.haba or 0)
	local standOff = range - STAND_OFF_MARGIN - ARRIVAL_GAP
	local goal =
		EnemySpacing.goal(here, enemy.radius, center, standOff, neighborsOf(enemy, false, nil, root.Parent), enemy.spin)
	if goal.shifted or goal.distance > standOff + EnemySpacing.TOLERANCE then
		local point = goal.point
		if goal.distance < NEAR_RANGE then
			point = EnemySpacing.stepToward(here, point, center, standOff, STEP)
		end
		local x, z = michiGoal(position, point.x, point.z)
		aruku(enemy, Vector3.new(x, position.Y, z))
	else
		tomaru(enemy)
	end
	if not Kotaisen.todoku(here, center, range, mitooshiOf(enemy.gun)) then
		return
	end
	seme.since = now
	local nextAt = enemy.nextKirikomi
	if not nextAt then
		-- 届いたら、間隔の中のばらけた時刻に最初の攻撃をする。個体戦の相手やプレイヤーから回ってきても、前に斬りを始めてから
		-- AttackInterval 秒は空ける
		enemy.nextKirikomi = Kotaisen.saishoOf(now, enemy.lastKiri, math.random(), nil, hayasaOf(enemy))
		return
	end
	if now < nextAt then
		return
	end
	enemy.nextKirikomi = nextSwingTime(enemy, now)
	enemy.lastKiri = now
	local def = enemy.def
	local butaiId = enemy.butai :: string
	startKiri(enemy, root, true, function(origin: Vector3, look: Vector3): boolean
		if not root.Parent then
			return false
		end
		local there = root.Position
		local jibun = { x = origin.X, z = origin.Z }
		local aitePoint = { x = there.X, z = there.Z }
		if
			not Kotaisen.todoku(jibun, aitePoint, range, mitooshiOf(enemy.gun))
			or not Fumikomi.todoku(origin.X, origin.Z, look.X, look.Z, there.X, there.Z, range, def.KiruKakudo)
		then
			return false
		end
		return mato.ataru(butaiId, origin, enemy.model)
	end)
end

-- 体に、持ち場で構えている部隊の印（HeiKumi.KOTAI_ATTRIBUTE。値は部隊 ID）を書く・消す（#403）。変わった時だけ書く。
-- 端末（HeiKumiController）は、印のある体にだけ隊の合図の姿を流す。倒れた体の印は、プールへ返すまで残す（持ち物を持ったまま倒れる）。
-- machi は、並びの席をもらえずに後ろで待つ体か（#425。HeiKumi.MACHI_ATTRIBUTE。端末は待つ体に姿を書かず、銃口の火にも選ばない）
local function shirusuMochiba(enemy: Enemy, butaiId: string?, machi: boolean)
	if enemy.humanoid.Health <= 0 and butaiId == nil then
		return
	end
	if enemy.mochiba ~= butaiId then
		enemy.mochiba = butaiId
		enemy.model:SetAttribute(HeiKumi.KOTAI_ATTRIBUTE, butaiId)
	end
	local machiNara = butaiId ~= nil and machi
	if (enemy.mochibaMachi == true) ~= machiNara then
		enemy.mochibaMachi = if machiNara then true else nil
		enemy.model:SetAttribute(HeiKumi.MACHI_ATTRIBUTE, if machiNara then true else nil)
	end
end

-- 持ち場の並び（#425。様子 mochiba の narabi）の席をもらっている個体 enemy の、帯の元（部隊の位置 home）から席へのずれ。
-- 並びが無い・席をもらっていなければ nil（今までどおり自分の位置のずれ offset を使う）
local function sekiZureOf(enemy: Enemy, mochiba: MochibaInfo?, home: Vector3?): Vector3?
	local narabi = if mochiba then mochiba.narabi else nil
	local seki = enemy.mochibaSeki
	if not narabi or not seki then
		return nil
	end
	local zure = HeiKumiNarabi.zureOf(narabi, seki, if home then { x = home.X, z = home.Z } else nil)
	return if zure then Vector3.new(zure.x, 0, zure.z) else nil
end

-- 体を向き (mukiX, mukiZ)（水平。長さ 1）へ向ける。差が MukiYurumi の内なら変えない
local function mukeru(enemy: Enemy, mukiX: number, mukiZ: number)
	local look = enemy.root.CFrame.LookVector
	local nagasa = math.sqrt(look.X * look.X + look.Z * look.Z)
	local cos = if nagasa > 1e-3 then (look.X * mukiX + look.Z * mukiZ) / nagasa else -1
	if cos < math.cos(math.rad(Config.Tobidogu.Kumi.MukiYurumi)) then
		local position = enemy.root.Position
		enemy.root.CFrame = CFrame.lookAt(position, position + Vector3.new(mukiX, 0, mukiZ))
	end
end

local function updateEnemy(enemy: Enemy, now: number, aim: Target?, mochiba: MochibaInfo?)
	enemy.mochibaTsuita = nil
	updatePoison(enemy, now)
	if enemy.humanoid.Health <= 0 then
		return
	end
	-- 見せ場で戦場を止めている間（#680）も、窓口で動きを止めている時と同じく、その場に立たせる
	if not aiEnabled or SentoTomari.chuKa() then
		-- 明けたのけぞりは Hanno.busy で消える。止めている間も消して、のけぞりの姿のまま残さない（#88）
		Hanno.busy(enemy.body, now)
		if not enemy.body.state then
			tomaru(enemy)
		end
		return
	end
	-- のけぞりが明けたら動き出す。飛んでいる・倒れている・起き上がっている間は Hanno が進める
	if Hanno.busy(enemy.body, now) then
		return
	end
	-- 斬りの最中（斬る瞬間まで）は歩かない（踏み込みと取り合わない。#99）
	if enemy.kiri then
		return
	end
	-- 撃ち手（#532）は、狙い始めてから撃ち終わるまで、その場で自分の帯の向きを向いて止まる（並び直し・部隊の移動は撃ち終わって
	-- から追う）
	local uchi = enemy.uchi
	if uchi then
		if now < uchi.made then
			enemy.mochibaTsuita = true
			tomaru(enemy)
			mukeru(enemy, uchi.mukiX, uchi.mukiZ)
			return
		end
		enemy.uchi = nil
	end
	if not aim then
		-- 交戦中の部隊の個体は、個体戦の相手へ歩いて斬り合う
		local kirikomi = enemy.kirikomi
		if kirikomi then
			kirikomu(enemy, kirikomi, now)
			return
		end
		-- 単騎の上忍の個体へ斬りかかる個体は、上忍へ歩いて斬る（#102）
		local seme = enemy.seme
		local mato = if seme then matoById[seme.id] else nil
		if seme and mato then
			semeru(enemy, seme, mato, now)
			return
		end
		-- 斬り合いの組に入れなかった個体は、味方が斬り合っている相手へ加勢する（#645）
		local kasei = enemy.kasei
		if kasei then
			kirikomu(enemy, kasei, now)
			return
		end
		-- 狙う相手がいない（味方軍の下忍の個体はいつも）部隊の下忍の個体は、部隊の位置の周りの自分の位置へ戻る
		-- （部隊について歩く）。窓口で出した敵はその場にとどまる
		-- 近くの体（両軍の下忍・上忍と首領・付いてくる人物・プレイヤー）と重なっていれば、重なった分だけ横へよける（#196。
		-- EnemySpacing.modoriSaki。前は、戻る位置へまっすぐ歩いて、同じ所へ戻る体どうしが重なったまま立った）
		-- 将の体の周りの穴（Kasanari.shoAna。Config の Kasanari 節の ShoAna）は戻る位置にせず、歩く線が穴を横切るなら横を回り、
		-- 中にいれば外へ出る（PM判断 2026-11-28 20:20。重なった分だけずらすだけでは、同じ列を歩く将の体を通り抜けた）
		local home = if enemy.butai and homeProvider then homeProvider(enemy.butai) else nil
		if home then
			local ana = Kasanari.shoAna(enemy.radius)
			-- 持ち場の並び（#425）の席をもらっている個体は、自分の位置の代わりに席へ戻る。席の Yurumi の内に着いたら止まり、
			-- 近くの体と重なっても席を譲らない（肩を並べる。よけては戻るのをくり返さない）。将の体の周りの穴は今までどおり
			-- 避ける。並びが無ければ（sekiZure が nil）今までどおり
			local sekiZure = sekiZureOf(enemy, mochiba, home)
			local narabi = if sekiZure and mochiba then mochiba.narabi else nil
			-- 並びのある隊で席をもらえなかった個体は、後ろ（MachiUshiro）を中心にした今までの円の中の自分の位置で待つ
			local machiNarabi = if not sekiZure and mochiba then mochiba.narabi else nil
			if machiNarabi then
				local machi = HeiKumiNarabi.machiZureOf(machiNarabi)
				home += Vector3.new(machi.x, 0, machi.z)
			end
			local goal = modoriIchi(enemy, home, ana, sekiZure)
			local position = enemy.root.Position
			local kasanari = Config.Kasanari
			local mx, mz = michiGoal(position, goal.X, goal.Z)
			local saki, arukuKa = EnemySpacing.modoriSaki(
				{ x = position.X, z = position.Z },
				enemy.radius,
				{ x = goal.X, z = goal.Z },
				if narabi then narabi.params.Yurumi else Config.GeninKotai.HomeRadius,
				if Kasanari.isYuko() and not narabi then neighborsOf(enemy, false) else {},
				enemy.spin,
				kasanari.MinZure,
				kasanari.MaxZure,
				{ x = mx, z = mz },
				kasanari.Mae
			)
			saki, arukuKa = EnemySpacing.anaYoke(
				{ x = position.X, z = position.Z },
				saki,
				arukuKa,
				ana,
				enemy.spin,
				kasanari.ShoAnaMiru
			)
			if arukuKa then
				-- よけた先は道の障壁の範囲の中へ寄せる（よけていなければ、今までどおり道を回り込む次の点）
				if saki.x ~= mx or saki.z ~= mz then
					local yoketa = michiPoint(Vector3.new(saki.x, position.Y, saki.z))
					mx, mz = yoketa.X, yoketa.Z
				end
				if narabi then
					-- 席へ歩く体は、歩く先の手前（ARRIVAL_GAP）で止まるぶん、歩く先の少し先を目指す（席の上で止まる）。
					-- 将の体の周りの穴を回る点も同じ: 手前で止まると、次の判断の回る点が ARRIVAL_GAP の内に来て、席に
					-- 着かないまま止まり続けた（2026-12-08 の Studio。30 体のうち 11 体。着く幅 Yurumi が狭いので、
					-- 今までの HomeRadius 4 のようには吸われない）
					mx, mz = HeiKumiNarabi.sakiOf(position.X, position.Z, mx, mz, ARRIVAL_GAP)
				end
				aruku(enemy, Vector3.new(mx, position.Y, mz))
				return
			end
		end
		tomaru(enemy)
		-- 持ち場で構える部隊の個体（#403）は、自分の位置に着いたら狙う向きへ向き直る（斬りの始めと同じ向け方）
		if mochiba and home then
			enemy.mochibaTsuita = true
			local mukiX, mukiZ = mochiba.mukiX, mochiba.mukiZ
			if mukiX and mukiZ then
				mukeru(enemy, mukiX, mukiZ)
			end
		end
		return
	end
	local targetPlayer, targetRoot = aim.player, aim.root
	-- 下忍は、狙うプレイヤーの攻撃トークンを持つときだけ攻撃する。持たなければ外側で囲んで待つ
	local key = keyOf(targetPlayer)
	local mayAttack = enemy.kind ~= "Genin" or KogekiToken.holds(tokens, key, enemy.model.Name)

	-- プレイヤーの手前で止まり、ほかの敵とも重ならない位置へ向かう
	local standOff = math.min(enemy.radius + Config.EnemyAI.PlayerGap, enemy.def.AttackRange - STAND_OFF_MARGIN)
	-- 攻撃トークンを持つ下忍は、待っている下忍を避けずに、歩いて止まっても攻撃が届く位置を目指す
	local attacking = enemy.kind == "Genin" and mayAttack
	if attacking then
		standOff = math.min(standOff, enemy.def.AttackRange - STAND_OFF_MARGIN - ARRIVAL_GAP)
	elseif not mayAttack then
		standOff += Config.KogekiToken.WaitGap
	end
	local position = enemy.root.Position
	local target = targetRoot.Position
	local here = { x = position.X, z = position.Z }
	local center = { x = target.X, z = target.Z }
	local goal = EnemySpacing.goal(
		here,
		enemy.radius,
		center,
		standOff,
		neighborsOf(enemy, attacking, nil, targetRoot.Parent),
		enemy.spin
	)
	if EnemySpacing.shouldMove(goal, standOff) then
		local point = goal.point
		if attacking then
			-- ほかの攻撃する敵とずらしても、目指す位置は手前の距離より外へ出さない
			point = clampReach(point, center, standOff)
		end
		if goal.distance < NEAR_RANGE then
			point = EnemySpacing.stepToward(here, point, center, standOff, STEP)
		end
		local x, z = michiGoal(position, point.x, point.z)
		aruku(enemy, Vector3.new(x, position.Y, z))
	else
		tomaru(enemy)
	end

	if not mayAttack or goal.distance > enemy.def.AttackRange then
		return
	end
	-- 前に斬りを始めてから AttackCooldown 秒は空ける。個体戦の相手を斬った直後に近づいたプレイヤーへも同じ（#89 の PM判断
	-- 2026-10-28 17:45。攻撃トークンを持ち、届く距離にいるときだけ確かめるので、トークンの決まりは変えない）
	if not Kotaisen.kireru(now, enemy.lastKiri, enemy.def.AttackCooldown / hayasaOf(enemy)) then
		return
	end
	enemy.lastKiri = now
	-- 斬る瞬間に、踏み込んだ位置から届く距離で、正面の扇にいるプレイヤーにだけ当てる（#99。モーションの頭で先に当てない）
	local def = enemy.def
	startKiri(enemy, targetRoot, false, function(origin: Vector3, look: Vector3): boolean
		if not targetRoot.Parent then
			return false
		end
		local there = targetRoot.Position
		if
			not Fumikomi.todoku(origin.X, origin.Z, look.X, look.Z, there.X, there.Z, def.AttackRange, def.KiruKakudo)
		then
			return false
		end
		-- 道の障壁の壁と、自分の軍を止める落石の岩の向こうには当てない（#114）
		local mitooshi = mitooshiOf(enemy.gun)
		if mitooshi and not mitooshi(origin.X, origin.Z, there.X, there.Z) then
			return false
		end
		DamageService.damage(targetPlayer, {
			origin = origin,
			-- 下忍の 1 撃に士気が効く相手は、下忍と将だけ（個体どうしの 1 撃と JoninService.semeDamageOf）。
			-- プレイヤーと付いてくる人物が受ける 1 撃は、士気に関係なく固定のまま（本人の判断 2026-12-01「A 今のまま」#226）。
			-- プレイヤーと人物にも効かせる案は、伊賀2 の強さが落ち着いてから検討する
			-- 兵站切断の個体の1撃は下げる（#101）。プレイヤーの防御の軽減は受け口のまま
			power = def.Damage * HeitanSetsudan.kogekiOf(enemy.heitanSetsudan == true),
			reaction = def.Reaction,
			-- 確認用の記録の名札（DamageService の DumpHidame）
			moto = `Genin:{enemy.butai or "-"}`,
		})
		return true
	end)
	-- 攻撃した下忍は攻撃トークンを返し、しばらく休む
	if enemy.kind == "Genin" and KogekiToken.attacked(tokens, key, enemy.model.Name, now) then
		local count = KogekiToken.count(tokens, key)
		logToken(`{targetPlayer.Name}: {enemy.model.Name} が攻撃して返した（持っている {count} 体）`)
	end
end

-- 部隊の個体戦の相手の選び方の記録（なければ作る）
local function kirokuOf(butaiId: string): KirikomiKiroku
	local kiroku = kirikomiKiroku[butaiId]
	if not kiroku then
		kiroku = { osen = 0, kae = 0, kirikomiByo = 0, oikakeByo = 0, sogoByo = 0, todokuByo = 0 }
		kirikomiKiroku[butaiId] = kiroku
	end
	return kiroku
end

-- 前に数えてから dt 秒の、相手を持つ個体の時間を記録に足す（相手が控えか・互いに狙い合うか・攻撃が届く距離か）
local function noteKirikomiByo(aims: { [Enemy]: Target }, dt: number)
	for _, enemy in enemies do
		local kirikomi = enemy.kirikomi
		local butaiId = enemy.butai
		if not kirikomi or not butaiId or enemy.humanoid.Health <= 0 then
			continue
		end
		local aite = kirikomi.aite
		local kiroku = kirokuOf(butaiId)
		kiroku.kirikomiByo += dt
		local aiteKirikomi = aite.kirikomi
		if not aiteKirikomi and not aims[aite] then
			kiroku.oikakeByo += dt
		elseif aiteKirikomi and aiteKirikomi.aite == enemy then
			kiroku.sogoByo += dt
		end
		if horizontalDistance(enemy.root.Position, aite.root.Position) <= enemy.def.AttackRange then
			kiroku.todokuByo += dt
		end
	end
end

-- 個体戦（#89）の相手を決める。交戦中の部隊の生きている個体のうち、プレイヤーを狙っていないものは、今の相手を続けられれば
-- 続け（Kotaisen.tsuzukeru。相手の部隊がまだ交戦の相手のどれかなら）、続けられなければ交戦の相手の部隊（同時にいくつもあれば
-- その全部。#89 の PM判断 2026-10-22 18:41）の生きている個体から選び直す（Kotaisen.erabu。近づけなかった
-- 相手は外す）。相手を続ける個体を先に数え、選び直す個体は、狙われている数が MaxPerAite 未満の相手のうち、自分を狙っている
-- 相手を先に選ぶ（1対1の斬り合いの組にする）。交戦していない個体とプレイヤーを狙っている個体は、相手を持たない。
-- 選び直す個体（相手を持たない控えと、相手を失った個体）は、自分を狙っている相手が届くところにいれば、その相手がほかの個体に
-- MaxPerAite 体まで狙われていても応戦する（#89 の PM判断 2026-10-22 13:45）。その相手を片側だけで狙うほかの個体を1体
-- （Kotaisen.hazusu）外し、外れた個体も同じ判断の中で選び直させる（組として1体の相手を狙う数は MaxPerAite のまま。斬り合いの組は
-- 外さない）。撤退か突破で動いている部隊は交戦していない（kosenOf が nil）ので、応戦で足止めしない。
-- 追う将の斬りかかる枠に入った伏兵の個体（kotei が true。Tanki.semeKotei。#113）は、相手を持たない（自分から選ばず、応戦もしない。
-- ほかの個体の相手の候補には残る）。個体戦の相手を持つ伏兵の個体を追う将の枠の空きへ回すのは、この後の assignSeme
local function assignKirikomi(
	aims: { [Enemy]: Target },
	kosenOf: (butaiId: string?) -> KosenInfo?,
	kotei: (enemy: Enemy) -> boolean,
	now: number
)
	-- 軍ごとの見通し（道の障壁と、その軍を止める落石の岩。#114）
	local mitooshiByGun: { [Gun.Gun]: Kotaisen.Mitooshi? } = {
		Mikatagun = mitooshiOf("Mikatagun"),
		Tekigun = mitooshiOf("Tekigun"),
	}
	-- 部隊 ID ごとの、生きている個体（相手の候補）
	local byButai: { [string]: { Enemy } } = {}
	for _, enemy in enemies do
		local butaiId = enemy.butai
		if butaiId and enemy.humanoid.Health > 0 then
			local list = byButai[butaiId]
			if not list then
				list = {}
				byButai[butaiId] = list
			end
			table.insert(list, enemy)
		end
	end
	-- 相手の個体の名前ごとの、狙われている数と、狙っている個体の名前と個体
	local nerawareta: { [string]: number } = {}
	local mukauOf: { [string]: { [string]: boolean } } = {}
	local nerauKotai: { [string]: { Enemy } } = {}
	local function nerau(attacker: Enemy, aite: Enemy)
		local name = aite.model.Name
		nerawareta[name] = (nerawareta[name] or 0) + 1
		local mukau = mukauOf[name]
		if not mukau then
			mukau = {}
			mukauOf[name] = mukau
		end
		mukau[attacker.model.Name] = true
		local list = nerauKotai[name]
		if not list then
			list = {}
			nerauKotai[name] = list
		end
		table.insert(list, attacker)
	end
	local function hanasu(attacker: Enemy, aite: Enemy)
		local name = aite.model.Name
		nerawareta[name] = math.max((nerawareta[name] or 0) - 1, 0)
		local mukau = mukauOf[name]
		if mukau then
			mukau[attacker.model.Name] = nil
		end
		local list = nerauKotai[name]
		local index = if list then table.find(list, attacker) else nil
		if list and index then
			table.remove(list, index)
		end
	end
	type Erabinaoshi = { enemy: Enemy, info: KosenInfo, nozoku: string? }
	local erabinaoshi: { Erabinaoshi } = {}
	for _, enemy in enemies do
		local info = kosenOf(enemy.butai)
		if not info or aims[enemy] or enemy.humanoid.Health <= 0 or kotei(enemy) then
			enemy.kirikomi = nil
			continue
		end
		local kirikomi = enemy.kirikomi
		local nozoku: string? = nil
		if kirikomi then
			local aite = kirikomi.aite
			local aiteButai = aite.butai
			local alive = enemies[aite.model] == aite
				and aite.humanoid.Health > 0
				and aiteButai ~= nil
				and info.aite[aiteButai] ~= nil
			local p = enemy.root.Position
			local there: Kotaisen.Point? = nil
			if alive then
				local q = aite.root.Position
				there = { x = q.X, z = q.Z }
			end
			if Kotaisen.tsuzukeru({ x = p.X, z = p.Z }, there, now - kirikomi.since, mitooshiByGun[enemy.gun]) then
				kirikomi.damage = info.aite[aiteButai :: string]
				nerau(enemy, aite)
				continue
			end
			if alive then
				nozoku = aite.model.Name
				if enemy.butai then
					kirokuOf(enemy.butai).kae += 1
				end
			end
		end
		enemy.kirikomi = nil
		table.insert(erabinaoshi, { enemy = enemy, info = info, nozoku = nozoku })
	end
	-- 自分の部隊ごとの候補（交戦の相手の部隊すべての生きている個体。要るときだけ作る）
	local kouhoOf: { [string]: { Kotaisen.Kouho } } = {}
	local byName: { [string]: Enemy } = {}
	-- 応戦で外れた個体を後ろに足しながら、順に選び直す（応戦のたびに斬り合いの組が1つ増え、組は崩さないので終わる）
	local index = 0
	while index < #erabinaoshi do
		index += 1
		local item = erabinaoshi[index]
		local jibunButai = item.enemy.butai :: string
		local kouho = kouhoOf[jibunButai]
		if not kouho then
			local list: { Kotaisen.Kouho } = {}
			for aiteId in item.info.aite do
				for _, other in byButai[aiteId] or {} do
					if other.gun ~= item.enemy.gun then
						local q = other.root.Position
						table.insert(list, { id = other.model.Name, x = q.X, z = q.Z })
						byName[other.model.Name] = other
					end
				end
			end
			kouhoOf[jibunButai] = list
			kouho = list
		end
		local p = item.enemy.root.Position
		local id, osen = Kotaisen.erabu(
			{ x = p.X, z = p.Z },
			kouho :: { Kotaisen.Kouho },
			nerawareta,
			mukauOf[item.enemy.model.Name],
			mitooshiByGun[item.enemy.gun],
			nil,
			item.nozoku
		)
		local aite = if id then byName[id] else nil
		if aite and osen then
			-- 応戦。aite を片側だけで狙うほかの個体（aite の相手は自分）から1体外し、同じ判断の中で選び直させる
			local hokaKouho: { Kotaisen.Kouho } = {}
			local hokaByName: { [string]: Enemy } = {}
			for _, other in nerauKotai[aite.model.Name] or {} do
				if other ~= item.enemy then
					local q = other.root.Position
					table.insert(hokaKouho, { id = other.model.Name, x = q.X, z = q.Z })
					hokaByName[other.model.Name] = other
				end
			end
			local q = aite.root.Position
			local hazusuName = Kotaisen.hazusu({ x = q.X, z = q.Z }, hokaKouho)
			local hazureta = if hazusuName then hokaByName[hazusuName] else nil
			local hazuretaInfo = if hazureta then kosenOf(hazureta.butai) else nil
			if hazureta and hazuretaInfo then
				hanasu(hazureta, aite)
				hazureta.kirikomi = nil
				if hazureta.butai then
					kirokuOf(hazureta.butai).kae += 1
				end
				if item.enemy.butai then
					kirokuOf(item.enemy.butai).osen += 1
				end
				table.insert(erabinaoshi, { enemy = hazureta, info = hazuretaInfo, nozoku = nil })
			else
				-- 外せる個体がいなければ（数え違い）、1体の相手を狙う数を超えないよう選ばない
				aite = nil
			end
		end
		local damage = if aite and aite.butai then item.info.aite[aite.butai] else nil
		if aite and damage then
			item.enemy.kirikomi = { aite = aite, since = now, damage = damage }
			item.enemy.nextKirikomi = nil
			nerau(item.enemy, aite)
		end
	end
	-- 前に数えてからの、相手を持つ個体の時間を記録に足す（考える間隔の遅れで大きく足さないよう 1 秒までにする）
	local last = lastKirokuAt
	lastKirokuAt = now
	if last then
		noteKirikomiByo(aims, math.clamp(now - last, 0, 1))
	end
end

-- プレイヤーを持たない部隊の下忍の個体のうち、単騎の上忍の個体 matos へ斬りかかる個体を決める（#102。決め方は Tanki.semeOf）。
-- 個体戦の相手を持つ個体は、部隊が将を追っている（伏兵の追撃）個体だけを候補にし、追う将の枠の空きに入ったら個体戦の組を外して
-- 斬りかかりへ回す（#113。2026-10-24 18 時台の Studio で、枠の 4 体が倒れた後、残りの伏兵の個体が全員将のいる拠点の守備の個体と
-- 組を持っていて、枠が空いたまま埋まらなかった）。その個体を個体戦の相手にしていた個体の組も外し（次の判断で、今までの決まりで
-- 相手を選び直す。相手を替えた回数 kae に数える）、回った数を部隊ごとに数える（kosenKaraSeme）。将へ走る増援の部隊と撤退か
-- 突破で動いている部隊（osae が true）の個体と、倒れている・反応の最中の個体は斬りかからない（反応の最中の個体は今の上忍を続ける）
local function assignSeme(
	aims: { [Enemy]: Target },
	matos: { TankiMato },
	osae: (butaiId: string?) -> boolean,
	tsuigekiOf: (butaiId: string) -> string?,
	now: number
)
	local list: { Tanki.SemeKotai } = {}
	local byName: { [string]: Enemy } = {}
	for _, enemy in enemies do
		local seme = enemy.seme
		if
			enemy.kind ~= "Genin"
			or not enemy.butai
			or enemy.humanoid.Health <= 0
			or aims[enemy]
			or #matos == 0
			or osae(enemy.butai)
		then
			enemy.seme = nil
			continue
		end
		local tsuigeki = tsuigekiOf(enemy.butai :: string)
		local kosen = enemy.kirikomi ~= nil
		-- 個体戦の相手を持つ個体は、将を追う部隊の個体だけが追う将の枠の空きの候補になる
		if kosen and not tsuigeki then
			enemy.seme = nil
			continue
		end
		local p = enemy.root.Position
		table.insert(list, {
			id = enemy.model.Name,
			gun = enemy.gun,
			x = p.X,
			z = p.Z,
			ima = if seme and not kosen then seme.id else nil,
			machi = if seme and not kosen then now - seme.since else 0,
			tsuigeki = tsuigeki,
			kosen = if kosen then true else nil,
			butai = enemy.butai,
		})
		byName[enemy.model.Name] = enemy
	end
	if #list == 0 then
		return
	end
	local semeMato: { Tanki.SemeMato } = {}
	for _, mato in matos do
		local q = mato.root.Position
		table.insert(
			semeMato,
			{ id = mato.id, gun = mato.gun, x = q.X, z = q.Z, waku = mato.waku, eraberu = mato.eraberu }
		)
	end
	-- 見通しは道の障壁の壁と、個体の軍を止める落石の岩（#114）
	local kekka = Tanki.semeOf(list, semeMato, shohekiMitooshi(), nil, nil, iwaByGun)
	-- 個体戦の組を外して追う将の斬りかかりへ回る個体
	local mawaru: { [Enemy]: boolean } = {}
	local mawaruAru = false
	for name, enemy in byName do
		local id = kekka[name]
		local seme = enemy.seme
		local kosen = enemy.kirikomi ~= nil
		if not id then
			enemy.seme = nil
		elseif kosen or not seme or seme.id ~= id then
			enemy.seme = { id = id, since = now }
			enemy.nextKirikomi = nil
		end
		if id and kosen then
			enemy.kirikomi = nil
			mawaru[enemy] = true
			mawaruAru = true
			local butaiId = enemy.butai :: string
			kosenKaraSeme[butaiId] = (kosenKaraSeme[butaiId] or 0) + 1
		end
	end
	if not mawaruAru then
		return
	end
	-- 回った個体を個体戦の相手にしていた個体（互いに狙い合う組の相手と、片側だけで追っている個体）の組を外す
	for _, enemy in enemies do
		local kirikomi = enemy.kirikomi
		if kirikomi and mawaru[kirikomi.aite] then
			enemy.kirikomi = nil
			if enemy.butai then
				kirokuOf(enemy.butai).kae += 1
			end
		end
	end
end

-- 加勢（#645）。交戦中の部隊の個体のうち、プレイヤーも斬り合いの相手も斬りかかる上忍も持たないものに、もう狙われている相手を
-- 持たせる（Kotaisen.kaseiErabu）。斬り合いの組（kirikomi）とは別に持つので、組の選び方・斬りかかりの候補は変わらない。
-- 実際に斬り合っているので、交戦と将を削る計算からは組と同じく除く（kirikomiCountOf）。続けられる間は同じ相手に加勢し、次の判断で空いた相手が出れば組へ移る。プレイヤーを狙う
-- 敵軍の個体は、プレイヤーも 1 人に数える（プレイヤーの相手へ群がらない）
local function assignKasei(aims: { [Enemy]: Target }, kosenOf: (butaiId: string?) -> KosenInfo?, now: number)
	local nerawareta: { [string]: number } = {}
	local byButai: { [string]: { Enemy } } = {}
	local byName: { [string]: Enemy } = {}
	local function kazoeru(aite: Enemy)
		local name = aite.model.Name
		nerawareta[name] = (nerawareta[name] or 0) + 1
	end
	for _, enemy in enemies do
		if enemy.humanoid.Health <= 0 then
			continue
		end
		if enemy.kirikomi then
			kazoeru(enemy.kirikomi.aite)
		end
		if aims[enemy] then
			kazoeru(enemy)
		end
		local butaiId = enemy.butai
		if butaiId then
			local list = byButai[butaiId] or {}
			byButai[butaiId] = list
			table.insert(list, enemy)
			byName[enemy.model.Name] = enemy
		end
	end
	-- 今の加勢を続けられる個体を先に数える
	local erabu: { { enemy: Enemy, info: KosenInfo, nozoku: string? } } = {}
	for _, enemy in enemies do
		local kasei = enemy.kasei
		enemy.kasei = nil
		local info = kosenOf(enemy.butai)
		if not info or aims[enemy] or enemy.kirikomi or enemy.seme or enemy.humanoid.Health <= 0 then
			continue
		end
		local nozoku: string? = nil
		if kasei then
			local aite = kasei.aite
			local damage = if aite.butai then info.aite[aite.butai] else nil
			if enemies[aite.model] == aite and aite.humanoid.Health > 0 and damage then
				local p, q = enemy.root.Position, aite.root.Position
				local jibun, there = { x = p.X, z = p.Z }, { x = q.X, z = q.Z }
				nozoku = aite.model.Name
				if
					(nerawareta[nozoku] or 0) < Config.Zensen.KaseiPerAite
					and Kotaisen.tsuzukeru(jibun, there, now - kasei.since, mitooshiOf(enemy.gun))
				then
					kasei.damage = damage
					enemy.kasei = kasei
					kazoeru(aite)
					continue
				end
			end
		end
		table.insert(erabu, { enemy = enemy, info = info, nozoku = nozoku })
	end
	-- 自分の部隊ごとの候補（交戦の相手の部隊すべての生きている個体）
	local kouhoOf: { [string]: { Kotaisen.Kouho } } = {}
	for _, item in erabu do
		local enemy, info = item.enemy, item.info
		local butaiId = enemy.butai :: string
		local kouho = kouhoOf[butaiId]
		if not kouho then
			local list: { Kotaisen.Kouho } = {}
			for aiteId in info.aite do
				for _, other in byButai[aiteId] or {} do
					if other.gun ~= enemy.gun then
						local q = other.root.Position
						table.insert(list, { id = other.model.Name, x = q.X, z = q.Z })
					end
				end
			end
			kouhoOf[butaiId] = list
			kouho = list
		end
		local p = enemy.root.Position
		local jibun = { x = p.X, z = p.Z }
		local id = Kotaisen.kaseiErabu(jibun, kouho, nerawareta, mitooshiOf(enemy.gun), nil, item.nozoku)
		local aite = if id then byName[id] else nil
		local damage = if aite and aite.butai then info.aite[aite.butai] else nil
		if aite and damage then
			enemy.kasei = { aite = aite, since = now, damage = damage }
			enemy.nextKirikomi = nil
			kazoeru(aite)
		end
	end
end

-- 追跡を絞る部隊の個体の追跡の様子を、この判断でプレイヤーを追うか ou で決め直し、変わったら知らせる。
-- 担当の位置の周りの自分の位置から HomeRadius の内にいれば、戻り終えたとみなす
local function updateTsuiseki(enemy: Enemy, tsuiseki: TsuisekiInfo, ou: boolean)
	-- 将の体の周りの穴（#196）の中の戻る位置は、歩く先と同じく穴の縁へ出した点で見る（将が戻る位置に立つ間も着ける）
	local ana = Kasanari.shoAna(enemy.radius)
	local home = tsuiseki.tanto + enemy.offset
	if #ana > 0 then
		local soto = EnemySpacing.anaSoto({ x = home.X, z = home.Z }, ana, enemy.spin)
		home = Vector3.new(soto.x, home.Y, soto.z)
	end
	local tsuita = horizontalDistance(enemy.root.Position, home) <= Config.GeninKotai.HomeRadius
	local jotai, henka = HonjinBunri.tsuisekiNext(enemy.tsuiseki, ou, tsuita)
	enemy.tsuiseki = jotai
	if henka and enemy.butai then
		tsuisekiChangedEvent:Fire(enemy.model, enemy.butai, henka)
	end
end

-- 道の障壁を置いている間、飛んでも倒れてもいない生きている体が範囲の外（壁の上や外）にいたら、範囲の中の一番近い点へ戻す
local function michiFukki(enemy: Enemy, now: number)
	if not MichiShohekiService.isActive() or enemy.humanoid.Health <= 0 or Hanno.busy(enemy.body, now) then
		return
	end
	local position = enemy.root.Position
	if not MichiShohekiService.isOutside(position.X, position.Z) then
		return
	end
	local x, z = MichiShohekiService.clamp(position.X, position.Z)
	-- その軍を止める落石の岩の並びの中なら、戻す前にいた側の岩の外へ寄せる
	x, z = iwaSoto(enemy.gun, x, z, position.X, position.Z, "Fukki")
	if Ground.placeCharacter(enemy.model, x, z) then
		stopWalking(enemy)
		MichiShohekiService.noteFukki(
			if enemy.kind == "Genin" then "Genin" else "Jonin",
			enemy.model.Name,
			position.X,
			position.Z,
			x,
			z
		)
	end
end

-- 持ち場の席（#425）をもらっている個体が倒れたら、倒れた時刻を覚えて席を返す（#532。その席は SekiMachi 秒のあいだ空けたまま）。
-- 倒れたことの知らせ（onEnemyDied）と席を配る判断（sekiWoKubaru）の、先に気づいたほうから呼ぶ（2 度目は席が無いので何もしない）
local function sekiDeTaoreru(enemy: Enemy)
	local butaiId, seki = enemy.butai, enemy.mochibaSeki
	if not butaiId or not seki then
		return
	end
	local taoreta = sekiTaoreta[butaiId]
	if not taoreta then
		taoreta = {}
		sekiTaoreta[butaiId] = taoreta
	end
	taoreta[seki] = os.clock()
	enemy.mochibaSeki = nil
end

-- 考える間隔ごとに、敵軍の体ごとに狙うプレイヤーを決め、攻撃トークンを渡し、交戦中の部隊の個体の個体戦の相手を決めてから
-- 動かす。味方軍の下忍の個体はプレイヤーを狙わず、攻撃トークンの候補にも入らない（部隊について歩くか、交戦中なら個体戦）。
-- 交戦中の部隊の敵軍の個体は、Zensen 節の AggroRange 以内のプレイヤーだけを狙い、狙っている間は個体戦の相手を持たない。
-- 将へ走る増援の部隊の個体は、両軍ともプレイヤーも個体戦の相手も狙わない（#181）
-- 持ち場の並び（#425。様子の narabi。HeiKumiNarabi.luau）の席を配る。判断のたびに、生きている個体から数え直す:
-- 並びのある隊の生きている個体は、もらっている席をそのまま持ち（同じ席を 2 体が持っていたら後の 1 体は取り直す）、席の無い
-- 個体は、空いていて、将の体の周りの穴（Kasanari.shoAna。updateEnemy が避ける円）と並びの箱（遮る物）に掛からない席のうち、
-- 番号のいちばん小さい席をもらう（HeiKumiNarabi.sekiErabu。列は穴の所で割れて、その左右に並ぶ）。もらった席が後から掛かった
-- 個体（将が列の中へ来た・並びの向きが替わった）は、掛かったまま AnaMachi 秒が過ぎたら席を返して取り直す。
-- 倒れた個体・並びの無い（無くなった）隊の個体・動きを止めている間は、席を返す。配る席は sekiKazuOf まで（前の Retsu 列か、
-- 席の四角の中）で、もらえなかった個体は席無しのまま後ろで待ち、次の判断で空いた席をもらう（#425）。席の個体が倒れた席は、
-- SekiMachi 秒のあいだ誰にも配らない（#532。sekiTaoreta。HeiKumiNarabi.aketeMatsu）。
-- mochibaOf は部隊 ID から持ち場の様子を引く関数（判断の中で部隊ごとに 1 回だけ引く表）。登録が無ければ何もしない
local function sekiWoKubaru(mochibaOf: (butaiId: string?) -> MochibaInfo?, now: number)
	if not mochibaProvider then
		return
	end
	local umatta: { [string]: { [number]: boolean } } = {}
	local motoOf: { [string]: HeiKumiNarabi.Point | false } = {}
	local machi: { Enemy } = {}
	for _, enemy in enemies do
		if enemy.humanoid.Health <= 0 then
			sekiDeTaoreru(enemy)
		end
		local butaiId = enemy.butai
		local mochiba = if butaiId and aiEnabled and enemy.humanoid.Health > 0 then mochibaOf(butaiId) else nil
		local narabi = if mochiba then mochiba.narabi else nil
		if not butaiId or not narabi then
			enemy.mochibaSeki = nil
			enemy.mochibaKakari = nil
			continue
		end
		local hyo = umatta[butaiId]
		if not hyo then
			hyo = {}
			umatta[butaiId] = hyo
			local home = if homeProvider then homeProvider(butaiId) else nil
			motoOf[butaiId] = if home then { x = home.X, z = home.Z } else false
		end
		local seki = enemy.mochibaSeki
		local moto = motoOf[butaiId]
		if seki and moto and HeiKumiNarabi.sekiKakaruKa(narabi, moto, seki, Kasanari.shoAna(enemy.radius)) then
			-- 席が穴か箱に掛かっている: 掛かり始めた時刻を覚え、AnaMachi 秒そのままなら席を返す
			local kara = enemy.mochibaKakari or now
			enemy.mochibaKakari = kara
			if now - kara >= narabi.params.AnaMachi then
				seki = nil
			end
		else
			enemy.mochibaKakari = nil
		end
		if seki and not hyo[seki] and seki <= HeiKumiNarabi.sekiKazuOf(narabi) then
			hyo[seki] = true
		else
			enemy.mochibaSeki = nil
			enemy.mochibaKakari = nil
			table.insert(machi, enemy)
		end
	end
	-- 席の個体が倒れてから SekiMachi 秒の席は、空けたままにする（#532）
	for butaiId, hyo in umatta do
		local taoreta = sekiTaoreta[butaiId]
		local mochiba = if taoreta then mochibaOf(butaiId) else nil
		local narabi = if mochiba then mochiba.narabi else nil
		if taoreta and narabi then
			HeiKumiNarabi.aketeMatsu(hyo, taoreta, now, narabi.params.SekiMachi)
			if next(taoreta) == nil then
				sekiTaoreta[butaiId] = nil
			end
		end
	end
	-- 配れる席が無くなった隊（この判断の中では、席は埋まるだけなので、もう探さない）
	local mitsu: { [string]: boolean } = {}
	for _, enemy in machi do
		local butaiId = enemy.butai :: string
		local mochiba = mochibaOf(butaiId)
		local narabi = if mochiba then mochiba.narabi else nil
		local hyo = umatta[butaiId]
		if narabi and hyo and not mitsu[butaiId] then
			local seki = HeiKumiNarabi.sekiErabu(narabi, motoOf[butaiId] or nil, hyo, Kasanari.shoAna(enemy.radius))
			if seki then
				hyo[seki] = true
				enemy.mochibaSeki = seki
			else
				mitsu[butaiId] = true
			end
		end
	end
end

local function thinkOnce(now: number)
	-- 落石の岩の並びは、この判断の間（と、次の判断までの攻撃の当たり）で同じものを使う
	refreshIwa()
	local aims: { [Enemy]: Target } = {}
	local candidates: { [Player]: { KogekiToken.Candidate } } = {}
	-- 部隊 ID ごとの、将へ走る増援の部隊で個体の狙いを抑えるか。この判断の中で部隊ごとに1回だけ引く
	local zoenCache: { [string]: boolean } = {}
	local function zoenOf(butaiId: string?): boolean
		local provider = zoenProvider
		if not butaiId or not provider then
			return false
		end
		local cached = zoenCache[butaiId]
		if cached == nil then
			local ok, result = pcall(provider, butaiId)
			cached = ok and result == true
			zoenCache[butaiId] = cached
		end
		return cached == true
	end
	-- 部隊 ID ごとの、持ち場で構える部隊の様子（#403。飛び道具を撃てる間の隊）。この判断の中で部隊ごとに1回だけ引く
	-- （構えなければ false）。登録が無ければ何も引かない（今までどおり）
	local mochibaCache: { [string]: MochibaInfo | false } = {}
	local function mochibaOf(butaiId: string?): MochibaInfo?
		local provider = mochibaProvider
		if not butaiId or not provider then
			return nil
		end
		local cached = mochibaCache[butaiId]
		if cached == nil then
			local ok, result = pcall(provider, butaiId)
			cached = if ok and type(result) == "table" then result else false
			mochibaCache[butaiId] = cached
		end
		return if cached then cached else nil
	end
	-- 部隊 ID ごとの交戦の様子。この判断の中で部隊ごとに1回だけ引く（交戦していなければ false）。将へ走る増援の部隊の個体は
	-- 個体戦の相手を持たないので、交戦していないとみなす（#181）。持ち場で構える部隊の個体も同じ（#403）
	local kosenCache: { [string]: KosenInfo | false } = {}
	local function kosenOf(butaiId: string?): KosenInfo?
		local provider = kosenProvider
		if not butaiId or not provider then
			return nil
		end
		local cached = kosenCache[butaiId]
		if cached == nil then
			cached = if zoenOf(butaiId) or mochibaOf(butaiId) then false else provider(butaiId) or false
			kosenCache[butaiId] = cached
		end
		return if cached then cached else nil
	end
	-- 部隊 ID ごとの追跡を絞る様子。この判断の中で部隊ごとに1回だけ引く（絞らなければ false）
	local tsuisekiCache: { [string]: TsuisekiInfo | false } = {}
	local function tsuisekiOf(butaiId: string?): TsuisekiInfo?
		local provider = tsuisekiProvider
		if not butaiId or not provider then
			return nil
		end
		local cached = tsuisekiCache[butaiId]
		if cached == nil then
			cached = provider(butaiId) or false
			tsuisekiCache[butaiId] = cached
		end
		return if cached then cached else nil
	end
	-- 部隊 ID ごとの、撤退か突破で行き先へ動いているか。この判断の中で部隊ごとに1回だけ引く
	local tettaiCache: { [string]: boolean } = {}
	local function tettaiOf(butaiId: string?): boolean
		local provider = tettaiProvider
		if not butaiId or not provider then
			return false
		end
		local cached = tettaiCache[butaiId]
		if cached == nil then
			local ok, result = pcall(provider, butaiId)
			cached = ok and result == true
			tettaiCache[butaiId] = cached
		end
		return cached == true
	end
	-- 部隊 ID ごとの、追っている将（伏兵の追撃。#113）。この判断の中で部隊ごとに1回だけ引く（追っていなければ false）
	local tsuigekiCache: { [string]: string | false } = {}
	local function tsuigekiOf(butaiId: string): string?
		local provider = tsuigekiProvider
		if not provider then
			return nil
		end
		local cached = tsuigekiCache[butaiId]
		if cached == nil then
			local ok, result = pcall(provider, butaiId)
			cached = if ok and type(result) == "string" then result else false
			tsuigekiCache[butaiId] = cached
		end
		return if cached then cached else nil
	end
	-- 斬りかかられる単騎の上忍の個体（#102）。この判断の中で1回だけ引く
	local matos: { TankiMato } = {}
	local provider = tankiProvider
	if provider then
		local ok, result = pcall(provider)
		if ok and type(result) == "table" then
			matos = result
		end
	end
	-- 守る人物の体（#159）と壊せる物（#564）も同じ的に足す（表は写して、登録した側の表を書き換えない。名前の順）
	local namae: { string } = {}
	for name in matoProviders do
		table.insert(namae, name)
	end
	table.sort(namae)
	local utsushita = false
	for _, name in namae do
		local ok, result = pcall(matoProviders[name])
		if ok and type(result) == "table" and #result > 0 then
			if not utsushita then
				matos = table.clone(matos)
				utsushita = true
			end
			for _, mato in result do
				table.insert(matos, mato)
			end
		end
	end
	table.clear(matoById)
	for _, mato in matos do
		matoById[mato.id] = mato
	end
	-- 位置 position から SearchRange 以内で見通せる（道の障壁の壁と、軍 gun を止める落石の岩の向こうでない）、軍 gun の相手の軍の
	-- 単騎の上忍の個体がいるか
	local function matoChikaku(gun: Gun.Gun, position: Vector3, butaiId: string?): boolean
		local mitooshi = mitooshiOf(gun)
		for _, mato in matos do
			if mato.gun ~= gun and (not mato.eraberu or mato.eraberu(butaiId)) then
				local q = mato.root.Position
				if
					horizontalDistance(position, q) <= Config.Zensen.SearchRange
					and (not mitooshi or mitooshi(position.X, position.Z, q.X, q.Z))
				then
					return true
				end
			end
		end
		return false
	end
	-- 敵軍の体 enemy が、距離 range までのプレイヤーを狙う（見つかれば aims と攻撃トークンの候補に入れる）。追跡を絞る部隊の個体の
	-- 追跡の様子は、狙うプレイヤーが見つかったときか、kakutei のとき（この判断の最後の狙い直し）に決め直す。見つかれば true
	local function nerau(enemy: Enemy, range: number, kakutei: boolean): boolean
		-- 追跡を絞る部隊の個体は、担当の位置から追う範囲の内のプレイヤーだけを追う（追っているプレイヤーは幅の分まで）
		local tsuiseki = tsuisekiOf(enemy.butai)
		local allow: ((player: Player, root: BasePart) -> boolean)? = nil
		if tsuiseki then
			allow = function(player: Player, root: BasePart): boolean
				local oitsuzuke = enemy.tsuiseki == "Tsuiseki" and enemy.target == player
				local distance = horizontalDistance(root.Position, tsuiseki.tanto)
				return HonjinBunri.canOu(distance, oitsuzuke, tsuiseki.hani, tsuiseki.haba)
			end
		end
		-- 道の障壁を置いている間は壁の向こうの、自分の軍を止める落石の岩があれば岩の向こうのプレイヤーを狙わない（#114）
		local mitooshi = mitooshiOf(enemy.gun)
		if mitooshi then
			local inner = allow
			local here = enemy.root.Position
			allow = function(player: Player, root: BasePart): boolean
				if inner and not inner(player, root) then
					return false
				end
				local there = root.Position
				return mitooshi(here.X, here.Z, there.X, there.Z)
			end
		end
		local player, root = findNearestTarget(enemy.root.Position, range, allow)
		if player or kakutei then
			if tsuiseki then
				updateTsuiseki(enemy, tsuiseki, player ~= nil)
			else
				enemy.tsuiseki = nil
			end
		end
		if not (player and root) then
			return false
		end
		aims[enemy] = { player = player, root = root }
		if enemy.kind == "Genin" and not isDowned(enemy) then
			local list = candidates[player]
			if not list then
				list = {}
				candidates[player] = list
			end
			table.insert(list, {
				id = enemy.model.Name,
				distance = horizontalDistance(enemy.root.Position, root.Position),
			})
		end
		return true
	end
	if aiEnabled and not SentoTomari.chuKa() then
		-- 単騎の味方軍の上忍の個体の近くで、近くのプレイヤーを狙わなかった体（斬りかかる枠に入らなければ、ふだんの距離で狙い直す）
		local yobi: { Enemy } = {}
		for _, enemy in enemies do
			if enemy.gun == AITE_GUN and enemy.humanoid.Health > 0 then
				-- 交戦中の部隊の個体と、単騎の味方軍の上忍の個体の近くの部隊の個体（#102）は、近くのプレイヤーだけを狙う
				-- （窓口の SetKosenAggro false の間は、交戦中の部隊の個体は狙わない）
				local range = Config.EnemyAI.AggroRange
				local kosen = kosenOf(enemy.butai) ~= nil
				local chikaku = not kosen
					and enemy.butai ~= nil
					and matoChikaku(enemy.gun, enemy.root.Position, enemy.butai)
				if kosen then
					range = if kosenAggro then Config.Zensen.AggroRange else 0
				elseif chikaku then
					range = Config.Zensen.AggroRange
				end
				-- 撤退か突破で行き先へ動いている部隊の個体は、プレイヤーを狙わずに部隊について歩く（#102）。将へ走る増援の部隊の
				-- 個体も、合流するまでプレイヤーを狙わずに部隊について将へ走る（#181）
				-- 持ち場で構える部隊の個体（#403）も、プレイヤーを狙わずに部隊の位置の周りの自分の位置で構える
				if tettaiOf(enemy.butai) or zoenOf(enemy.butai) or mochibaOf(enemy.butai) then
					range = 0
					chikaku = false
				end
				if not nerau(enemy, range, not chikaku) and chikaku then
					table.insert(yobi, enemy)
				end
			end
		end
		-- 追う将の斬りかかる枠に入った伏兵の個体は、個体戦の相手を新しく持たずに斬りかかりを続ける（#113）。個体戦の相手を持つ
		-- 伏兵の個体は、枠に空きがあれば assignSeme が組を外して枠へ回す
		assignKirikomi(aims, kosenOf, function(enemy: Enemy): boolean
			local seme = enemy.seme
			local butaiId = enemy.butai
			return seme ~= nil
				and butaiId ~= nil
				and Tanki.semeKotei(tsuigekiOf(butaiId), seme.id, matoById[seme.id] ~= nil)
		end, now)
		assignSeme(aims, matos, function(butaiId: string?): boolean
			return zoenOf(butaiId) or tettaiOf(butaiId) or mochibaOf(butaiId) ~= nil
		end, tsuigekiOf, now)
		-- 単騎の味方軍の上忍の近くでも、斬りかかる枠（Tanki 節の Kogekisha）に入らなかった体は、ふだんの距離のプレイヤーを狙う
		-- （#102。上忍のそばで棒立ちにしない）。斬りかかる体は狙わない
		for _, enemy in yobi do
			nerau(enemy, if enemy.seme then 0 else Config.EnemyAI.AggroRange, true)
		end
		assignKasei(aims, kosenOf, now)
		updateTokens(candidates, now)
	else
		-- 動きを止めている間（窓口か、見せ場で戦場を止めている間 #680）は斬りかからない（上忍がデータの上の戦いを止めたままに
		-- ならないよう、選んだ上忍も外す）
		for _, enemy in enemies do
			enemy.seme = nil
			enemy.kasei = nil
		end
	end
	sekiWoKubaru(mochibaOf, now)
	for _, enemy in enemies do
		michiFukki(enemy, now)
		local aim = aims[enemy]
		enemy.target = if aim then aim.player else nil
		-- 持ち場で構える部隊の生きている個体には、体に印（部隊 ID）を書く（#403。変わった時だけ。動きを止めている間は外す）
		local mochiba = if aiEnabled and enemy.humanoid.Health > 0 then mochibaOf(enemy.butai) else nil
		shirusuMochiba(
			enemy,
			if mochiba then enemy.butai else nil,
			mochiba ~= nil
				and (
					HeiKumiNarabi.machiKa(mochiba.narabi, enemy.mochibaSeki) and enemy.uchi == nil
					-- 斉射の間の、撃ち手でない体（#532）
					or mochiba.isseiMade ~= nil and now < mochiba.isseiMade and enemy.uchi == nil
				)
		)
		updateEnemy(enemy, now, aim, mochiba)
	end
end

-- 考える間隔ごとに呼ぶ。1回の失敗で体の動きが止まらないよう、失敗は警告にして次の間隔で続ける。
-- 負荷の記録の間は、かかった時間を知らせる
local function think(now: number)
	-- 決着の演出の間は考えない（体は残っているが、狙いも歩く先も決めない。#126）
	if StageService.getPhase() == "Ketchaku" then
		return
	end
	local started = os.clock()
	local ok, err = pcall(thinkOnce, now)
	if not ok then
		warn(`EnemyService: 体の動きを決められなかった: {err}`)
	end
	local listener = fukaListener
	if listener then
		pcall(listener.think, (os.clock() - started) * 1000)
	end
end

-- 体をプールのフォルダに、戦場から離れた位置で固定して置く。Humanoid は自分で力を出さない状態（Physics）にして、
-- 置いている間は歩かせず、状態も変えさせない
local function park(model: Model)
	local rig = rigs[model] :: Rig
	-- プールの間は、遠くに置いてもクライアントの読み込みから外さない（外れると、取り出したときに体全体を送り直す）。
	-- 遠くへ移す前に切り替える
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	rig.root.Anchored = true
	model:PivotTo(parkCFrame)
	model.Parent = poolFolder
	rig.humanoid:ChangeState(Enum.HumanoidStateType.Physics)
end

-- 体が壊されていないか（奈落の下で部品が消えた体や、ほかで壊された体は false）。骨の体は char1 も見る（#142）。
-- 作ったばかりで親の無い体は true
local function isIntact(model: Model, rig: Rig): boolean
	local part = rig.part
	return rig.root.Parent == model and rig.humanoid.Parent == model and (part == nil or part.Parent == model)
end

-- 体を壊し、作った体の表から外す
local function destroyBody(model: Model)
	rigs[model] = nil
	model:Destroy()
end

-- 使い終えた体をプールへ返す。プールが上限（MaxIdle）まで埋まっていれば壊す。
-- 出ている間に壊された体（部品が消えた体）は、壊した数に数えて表から外す
local function putBack(model: Model)
	local rig = rigs[model]
	if not rig then
		return
	end
	if not isIntact(model, rig) then
		rigs[model] = nil
		KotaiPool.discard(rig.template.pool)
		model:Destroy()
		return
	end
	-- 次に出すときに何も流れていない状態から始めるよう、モーションをすべて止める
	stopMotions(rig)
	if KotaiPool.put(rig.template.pool, model) then
		park(model)
	else
		destroyBody(model)
	end
end

-- 出していた体を使い終える。反応（Hanno）を止め、毒の煙と兵站切断の表示を消してから、プールへ返す
local function recycle(enemy: Enemy)
	Hanno.forget(enemy.body)
	removePoisonLook(enemy)
	-- 持ち場の印（#403）は、プールの体に残さない
	if enemy.mochiba ~= nil then
		enemy.mochiba = nil
		enemy.model:SetAttribute(HeiKumi.KOTAI_ATTRIBUTE, nil)
	end
	if enemy.mochibaMachi then
		enemy.mochibaMachi = nil
		enemy.model:SetAttribute(HeiKumi.MACHI_ATTRIBUTE, nil)
	end
	enemy.mochibaSeki = nil
	enemy.mochibaKakari = nil
	enemy.uchi = nil
	CollectionService:RemoveTag(enemy.model, HeitanSetsudan.TAG)
	putBack(enemy.model)
end

-- 倒れた姿を CorpseLifetime 秒だけ見せてから、プールへ返す（片付けや奈落で先に返していたら何もしない）。
-- 倒す前に倒れた体の表へ入れる（寝かせたときの反応の知らせ onHannoChanged は、表に無い体には流さない。#142）
local function nokosu(enemy: Enemy)
	corpses[enemy.model] = enemy
	-- Humanoid を自分で力を出さない状態にして、その場に倒す（Dead の状態にしない体を、Dead のときと同じように倒す）。
	-- 待機と移動と攻撃のモーションは止める（被弾の反応のモーションは、倒れたまま残す間も続ける）。
	-- 骨の体は物理では倒れ込まない（char1 が地面に沈んで立ったまま残る）ので、先にその場で固定する（#142）。
	-- 固定すると倒れるモーションが流れる（のけぞっていない体を倒したときも、両腕を広げた姿にしない）
	local rig = rigs[enemy.model]
	if rig and isIntact(enemy.model, rig) then
		stopActing(rig)
		enemy.ikisaki = nil
		if rig.part and not enemy.tobasu then
			Hanno.nekasu(enemy.body, os.clock())
		end
		enemy.humanoid:ChangeState(Enum.HumanoidStateType.Physics)
	end
	task.delay(Config.EnemyAI.CorpseLifetime, function()
		if corpses[enemy.model] == enemy then
			corpses[enemy.model] = nil
			recycle(enemy)
		end
	end)
end

local function onEnemyDied(enemy: Enemy)
	-- 片付けで先に表から外した敵と、倒れたときの処理を終えた敵は数え直さない
	if enemies[enemy.model] ~= enemy then
		return
	end
	enemies[enemy.model] = nil
	aliveCount -= 1
	sekiDeTaoreru(enemy)
	-- 持っていた攻撃トークンは、次に考えるときに近い下忍へ渡る
	local owner = KogekiToken.ownerOf(tokens, enemy.model.Name)
	KogekiToken.forget(tokens, enemy.model.Name)
	if owner then
		local holder = Players:GetPlayerByUserId(tonumber(owner) or 0)
		local count = KogekiToken.count(tokens, owner)
		logToken(
			`{if holder then holder.Name else owner}: {enemy.model.Name} が倒れて返した（持っている {count} 体）`
		)
	end
	-- 毒の間に倒れたら、毒の煙を消す。兵站切断の表示も残さない
	enemy.poison = nil
	removePoisonLook(enemy)
	CollectionService:RemoveTag(enemy.model, HeitanSetsudan.TAG)

	local attacker = enemy.lastHitBy
	local living = if attacker and attacker.Parent then attacker else nil
	local position = enemy.root.Position
	if living then
		PlayerService.addGekihasu(living)
		gekihaEvent:Fire(enemy.kind, enemy.gun, position, living, enemy.butai)
	end
	-- 将（上忍・首領の型、付いてくる人物の型）のとどめで倒れた数を、将の ID ごとに数える（確認用。窓口の DumpShoGekiha。
	-- #207 の PM判断 2026-11-29 13:10 の do 1「ハヤテの撃破/分を令と同じ測り方で。数える窓口が無ければ足す」）
	if living == nil and enemy.kotaisenHit ~= true and enemy.lastHitSho then
		EnemyService.shoGekiha[enemy.lastHitSho] = (EnemyService.shoGekiha[enemy.lastHitSho] or 0) + 1
	end
	-- 部隊の下忍の個体は、倒した人によらず知らせる（兵数を1減らす。個体戦で倒れたら、そのことを添える）。
	-- 交戦の計算の損害で倒した個体は、兵数を交戦の計算で減らし終えているので知らせない（倒した人もいないので、
	-- 上の撃破にも数えない）
	if enemy.butai and not enemy.kosenSongai then
		kotaiDefeatedEvent:Fire(
			enemy.model,
			enemy.butai,
			enemy.gun,
			position,
			living,
			enemy.lastHitSilent,
			living == nil and enemy.kotaisenHit == true,
			if living == nil and enemy.kotaisenHit ~= true then enemy.lastHitSho else nil
		)
	elseif enemy.butai then
		zensenDefeatedEvent:Fire(enemy.model, enemy.butai, enemy.gun, position)
	end

	nokosu(enemy)
end

-- 奈落に落ちた体（飛んでいる体は Hanno が、歩いて落ちた体は sweepFallen が呼ぶ）。倒れたことにして
-- （倒れたときの処理は1回だけ）、倒れた姿を見せずにすぐプールへ返す（部品が消えていれば壊す）。
-- 奈落の扱いは 3 通りのまま残す（PM の仮の判断 2026-12-01 #226。将を落として倒す近道を作らない）。下忍とプレイヤーは倒れ、
-- 将は無傷で戻り（JoninKotaiService の onFell）、付いてくる人物は体力のまま出直す（TsuijuService の onFell）
local function onFell(enemy: Enemy)
	if enemies[enemy.model] == enemy then
		local rig = rigs[enemy.model]
		if rig and isIntact(enemy.model, rig) then
			enemy.humanoid.Health = 0
		end
		onEnemyDied(enemy)
	end
	if corpses[enemy.model] == enemy then
		corpses[enemy.model] = nil
		recycle(enemy)
	end
end

-- ひな形から体を1つ作る（プールが空のときと、先読み）。体力が 0 になっても Dead の状態にしない
local function createBody(template: Template): Model
	local model = template.model:Clone()
	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
	-- Dead の状態にしないので Died は来ない。倒れたことは体力で見る（出ている間、つまり敵の表にある間だけ受ける）。
	-- 知らせが遅れて届いても使い回した後の体を倒さないよう、知らせの値でなく今の体力を見る
	humanoid.HealthChanged:Connect(function()
		local enemy = enemies[model]
		if enemy and humanoid.Health <= 0 then
			onEnemyDied(enemy)
		end
	end)
	local motion: MotionState = {
		tracks = {},
		locomotion = nil,
		locomotionTrack = nil,
		stillSince = nil,
		attackTrack = nil,
		reactionTrack = nil,
		reactionItem = nil,
	}
	-- 骨の体は、骨を持つ部品（char1）も覚える（壊されていないかを見る。#142）
	local part = if template.karada then model:FindFirstChild(Karada.PART) :: BasePart? else nil
	rigs[model] = {
		template = template,
		humanoid = humanoid,
		root = root,
		part = part,
		kemono = model:GetAttribute(Karada.KEMONO_ATTRIBUTE) ~= nil,
		model = model,
		uses = 0,
		motion = motion,
	}
	-- 体を壊したら、読み込んだトラックを手放す
	model.Destroying:Once(function()
		table.clear(motion.tracks)
	end)
	return model
end

-- ひな形のプールから体を1つ取り出す（無ければ作る）。2つ目の返り値は、プールから取り出したか。
-- プールに置いている間に壊された体（部品が消えた体）は使わずに、壊した数に数えて次の体を取り出す。
-- 負荷の記録の間は、新しく作った体と作るのにかかった時間を知らせる
local function takeBody(template: Template): (Model, boolean)
	local function make(): Model
		local started = os.clock()
		local model = createBody(template)
		local listener = fukaListener
		if listener then
			pcall(listener.fresh, template.gun, (os.clock() - started) * 1000)
		end
		return model
	end
	local model, reused = KotaiPool.take(template.pool, make)
	while reused and not isIntact(model, rigs[model] :: Rig) do
		rigs[model] = nil
		KotaiPool.discard(template.pool)
		model:Destroy()
		model, reused = KotaiPool.take(template.pool, make)
	end
	return model, reused
end

-- 使い回した体から、前に出ていたときに付けたもの（攻撃を当てたときのハイライト・毒の煙）を外し、
-- 部品の衝突のグループをひな形のグループにそろえる
local function cleanBody(model: Model, group: string)
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			if descendant.CollisionGroup ~= group then
				descendant.CollisionGroup = group
			end
		elseif descendant:IsA("Highlight") or (descendant:IsA("Fire") and descendant.Name == POISON_NAME) then
			descendant:Destroy()
		end
	end
end

-- (x, z) の地面の上に、軍 gun の体を1体出す。体はひな形のプールから取り出し、無ければ作る。
-- その軍を止める落石の岩の並びの中なら、岩の外へ寄せて出す（#99）。地面が無ければ出さずに nil を返す。
-- butai を渡すと部隊の下忍の個体にする（戦う相手がいなければ部隊の位置の周りへ戻る）。color は体の色、clan は体のクラン
-- （下忍はクランの型紙の骨の体を組めていれば骨の体で出す。#142）、heiKarada は部隊の兵の体の型紙（#383 #384。templateFor）
local function spawnEnemy(
	kind: string,
	gun: Gun.Gun,
	x: number,
	z: number,
	butai: string?,
	color: Color3?,
	clan: Characters.ClanId?,
	heiKarada: string?
): Model?
	x, z = iwaSoto(gun, x, z, nil, nil, "Karada")
	-- 地面が無ければ、体を取り出さない
	if not Ground.heightAt(x, z) then
		return nil
	end
	local def = ENEMY_DEFS[kind]
	local template = templateFor(kind, gun, color, clan, heiKarada)
	local model, reused = takeBody(template)
	local rig = rigs[model] :: Rig
	local humanoid, root = rig.humanoid, rig.root
	if not Ground.placeCharacter(model, x, z) then
		putBack(model)
		return nil
	end
	model.Name = `{kind}{nextNumber}`
	nextNumber += 1

	-- 新しく作った体と同じ状態にする（使い回した体に、前に出ていたときの状態を残さない）
	applyDef(humanoid, kind, def)
	if reused then
		cleanBody(model, template.group)
		-- プールへ返すときに止めたモーションが、残っていないようにする
		stopMotions(rig)
	end
	model.Parent = enemiesFolder
	if rig.part and not rig.kemono then
		yomikomuTaore(rig)
	end
	-- 出ている間の読み込みの扱いは、新しく作った体と同じに戻す（Persistent はプールの間だけ）
	model.ModelStreamingMode = template.model.ModelStreamingMode
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
	root.Anchored = false
	-- ノックバックの挙動を安定させるため物理はサーバーが持つ
	pcall(function()
		root:SetNetworkOwner(nil)
	end)
	-- 倒れたときや吹き飛んだときの速さを残さない
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
	if reused then
		-- プールでは自分で力を出さない状態（Physics）にしてあるので、固定を外してから立たせる
		humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
	end
	-- 出すたびに変わる印（useOf）
	rig.uses += 1

	local reaction = Config.EnemyReaction
	-- 獣の体（#383 #384）は倒れても立った高さのまま回さず、倒れる姿は動き（Taoreru）で見せる
	local neTakasa, neKatamuki = Kemono.neOf(humanoid.HipHeight, root.Size.Y)
	local body = Hanno.newBody(model, humanoid, root, {
		lieHeight = if rig.kemono then neTakasa else LIE_HEIGHT * def.Scale,
		liePitch = if rig.kemono then neKatamuki else nil,
		taore = rig.part ~= nil and not rig.kemono,
		scale = if kind == "Jonin" then reaction.JoninScale else 1,
		futtobi = if kind == "Jonin" then "Jonin" else "Genin",
		-- 上忍は、上忍と首領の個体と同じのけぞりの窓（通常の上忍）でのけぞるか踏ん張るかを決める（#99 の PM判断 2026-10-30）
		hirumi = if kind == "Jonin" then Config.Hirumi.Jonin else nil,
		pushDistance = if kind == "Jonin" then reaction.JoninFlinchPush else reaction.FlinchPush,
		radius = radii[kind],
	})
	local enemy: Enemy = {
		kind = kind,
		gun = gun,
		color = template.color,
		clan = clan,
		heiKarada = heiKarada,
		model = model,
		humanoid = humanoid,
		root = root,
		def = def,
		radius = radii[kind],
		spin = math.random() * math.pi * 2,
		lastHitBy = nil,
		body = body,
		hits = 0,
		firstHitAt = nil,
		poison = nil,
		butai = butai,
		offset = Vector3.zero,
		lastHitSilent = false,
	}
	-- 奈落に落ちたら、倒れたことにしてプールへ返す
	body.onFell = function()
		onFell(enemy)
	end
	if reused then
		-- 前に出ていたときの歩く先を消す
		Hanno.stopWalking(body)
		-- 前に出ていたときの歩く速さ（増援の速さ・兵站切断の倍率）を持ち越さない
		humanoid.WalkSpeed = def.WalkSpeed
	end
	if butai then
		-- 部隊の位置の周り（GeninKotai 節の Spread の円の中）に、戦う相手がいないときに戻る自分の位置を決める
		local angle = math.random() * math.pi * 2
		local reach = math.sqrt(math.random()) * Config.GeninKotai.Spread
		enemy.offset = Vector3.new(math.cos(angle) * reach, 0, math.sin(angle) * reach)
	end
	enemies[model] = enemy
	aliveCount += 1
	-- 反応が始まったら、斬る瞬間を待っている斬りをやめる。下忍は、反応の状態が変わったら被弾の反応のモーションを流し、
	-- 待機のモーションから始める
	body.onStateChanged = function(state, previous)
		if state then
			yameKiri(enemy)
			-- 狙っている撃ち手が崩れたら、撃つのも取り消す（#532。帯は TobidoguService が uchiteKa で見て消す）
			enemy.uchi = nil
			-- 反応の最中は歩かない（Hanno が止めた歩く先を、骨の体の歩きの速さを寄せる先に残さない）
			enemy.ikisaki = nil
		end
		if kind == "Genin" then
			onHannoChanged(enemy, state, previous)
		end
	end
	if kind == "Genin" then
		refreshLocomotion(enemy, os.clock())
	end
	return model
end

-- 敵を1体消す（部隊の下忍の個体を部隊へ戻すとき）。倒れたことにしない（撃破数・兵数・知らせは動かない）。体はプールへ返す
local function removeEnemy(enemy: Enemy)
	if enemies[enemy.model] ~= enemy then
		return
	end
	enemies[enemy.model] = nil
	aliveCount -= 1
	KogekiToken.forget(tokens, enemy.model.Name)
	recycle(enemy)
end

-- 軍 gun の部隊の下忍の個体を1体、(x, z) の地面の上に出す。color は体の色（クランの色。敵軍は渡しても軍の色で塗る）、
-- clan は体のクラン（そのクランの型紙の骨の体を組めていれば骨の体で出し、塗らない。#142）。heiKarada は部隊の兵の体の型紙
-- （配置の heiKarada。#383 #384。組めていればクランの型紙の代わりに使う）。地面が無ければ出さずに nil
function EnemyService.spawnKotai(
	butaiId: string,
	gun: Gun.Gun,
	x: number,
	z: number,
	color: Color3?,
	clan: Characters.ClanId?,
	heiKarada: string?
): Model?
	return spawnEnemy("Genin", gun, x, z, butaiId, color, clan, heiKarada)
end

-- 部隊の下忍の個体 model の、戦う相手がいないときに戻る自分の位置（部隊の位置からのずれ）を zure にする（並び方のある部隊の
-- 席。#356。GeninKotaiService）。nil なら、出したときと同じ決め方（部隊の位置の周りの Spread の円の中）で選び直す。
-- 部隊の個体でないか、表にいなければ false
function EnemyService.setKotaiZure(model: Model, zure: Vector3?): boolean
	local enemy = enemies[model]
	if not enemy or not enemy.butai then
		return false
	end
	if zure then
		enemy.offset = Vector3.new(zure.X, 0, zure.Z)
	else
		local angle = math.random() * math.pi * 2
		local reach = math.sqrt(math.random()) * Config.GeninKotai.Spread
		enemy.offset = Vector3.new(math.cos(angle) * reach, 0, math.sin(angle) * reach)
	end
	return true
end

-- 生きている敵を消す（部隊の下忍の個体を部隊へ戻す）。倒れたことにしない。消したら true
function EnemyService.remove(model: Model): boolean
	local enemy = enemies[model]
	if not enemy or enemy.humanoid.Health <= 0 then
		return false
	end
	removeEnemy(enemy)
	return true
end

-- 生きている敵を、歩かせずに (x, z) へ移す（橋が落ちた時。#666）。元の位置と移した先に登場と同じ煙を出す。吹き飛んでいる・
-- 倒れている間か、置けなければ移さずに false
function EnemyService.utsusu(model: Model, x: number, z: number): boolean
	local enemy = enemies[model]
	if not enemy or enemy.humanoid.Health <= 0 or Hanno.busy(enemy.body, os.clock()) then
		return false
	end
	local kara = enemy.root.Position
	if not Ground.placeCharacter(model, x, z) then
		return false
	end
	Hanno.stopWalking(enemy.body)
	enemy.root.AssemblyLinearVelocity = Vector3.zero
	Vfx.smoke(kara)
	Vfx.smoke(enemy.root.Position)
	return true
end

-- 生きている敵を、origin から外へ吹き飛ばして消す（制圧した拠点に残っていた兵。#637）。remove と同じで、倒れたことにしない
-- （撃破数・兵数・知らせは動かない）。飛び方はとどめの吹き飛び（Hanno.shitome）で、飛ばさない体（獣・R15 の体）はすぐ消す。
-- 消したら true
function EnemyService.chirasu(model: Model, origin: Vector3): boolean
	local enemy = enemies[model]
	if not enemy or enemy.humanoid.Health <= 0 then
		return false
	end
	local rig = rigs[model]
	if not rig or not isIntact(model, rig) or not Hanno.shitomeKa(enemy.body) then
		removeEnemy(enemy)
		return true
	end
	-- 先に表から外す（体力 0 の知らせ onEnemyDied が、倒れた兵として数えない）
	enemies[model] = nil
	aliveCount -= 1
	KogekiToken.forget(tokens, model.Name)
	enemy.poison = nil
	removePoisonLook(enemy)
	CollectionService:RemoveTag(model, HeitanSetsudan.TAG)
	enemy.tobasu = true
	enemy.humanoid.Health = 0
	nokosu(enemy)
	local seiatsu = Config.EnemyReaction.Shitome.Seiatsu
	Hanno.shitome(enemy.body, { reaction = seiatsu.Reaction, origin = origin, force = seiatsu.Tsuyosa }, os.clock())
	return true
end

-- 生きている敵か（消えた・倒れた敵は false）
function EnemyService.isAlive(model: Model): boolean
	local enemy = enemies[model]
	return enemy ~= nil and enemy.humanoid.Health > 0
end

-- まだ敵の表にいるか。倒れた敵は、倒れたことを知らせる（kotaiDefeated）ときに表から外れる。
-- 体力が 0 になってから倒れたことを知らせるまでの間も true（部隊の個体の数と兵数をずらさないため）
function EnemyService.isPresent(model: Model): boolean
	return enemies[model] ~= nil
end

-- 体の種類（Genin・Jonin）。ここの体でなければ（プレイヤー、上忍と首領の個体）nil。攻城兵器の着弾（HeikiService。#345）が、
-- 下忍の個体だけを選ぶのに使う
function EnemyService.kindOf(model: Model): string?
	local enemy = enemies[model]
	return if enemy then enemy.kind else nil
end

-- 体を出した回の印（体を出すたびに変わる）。出ていない体と、ここの体でないもの（プレイヤー、上忍と首領の個体）は nil。
-- 遅れて届く攻撃（飛び道具）は、判定を出したときの印を覚えておき、届いたときに印が変わっていたら当てない
-- （届くまでに体を部隊へ戻して、使い回した体を別の場所に出し直していることがある）
function EnemyService.useOf(ref: Instance): number?
	if not ref:IsA("Model") then
		return nil
	end
	local rig = rigs[ref]
	return if rig and enemies[ref] then rig.uses else nil
end

-- 下忍の体を (x, z) に出すと、出ている生きている体（両軍の下忍の個体と窓口で出した敵）のどれかに重なるか（体の中心の
-- 水平の距離が半径の和より近い。Rakuseki.kasanaru）。下忍の個体を出す位置を落石の岩の外へ寄せた先に、体を集めて重ねないのに
-- 使う（#99。GeninKotaiService）
function EnemyService.kasanaru(x: number, z: number): boolean
	local radius = radii.Genin or 0
	local list: { Rakuseki.Karada } = {}
	for _, enemy in enemies do
		if enemy.humanoid.Health > 0 then
			local p = enemy.root.Position
			local reach = enemy.radius + radius
			if math.abs(p.X - x) < reach and math.abs(p.Z - z) < reach then
				table.insert(list, { x = p.X, z = p.Z, r = enemy.radius })
			end
		end
	end
	return Rakuseki.kasanaru(list, x, z, radius)
end

-- 生きている敵の位置。いなければ nil
function EnemyService.positionOf(model: Model): Vector3?
	local enemy = enemies[model]
	if not enemy or enemy.humanoid.Health <= 0 then
		return nil
	end
	return enemy.root.Position
end

-- 生きている部隊の下忍の個体の、点 (x, z)（将の位置）から見た様子（#181 の合流を待つ上限で合流したときの、届かなかった理由の
-- 手がかり。Zoen.todokanaiRiyuOf）。狙いは最後の判断で狙ったプレイヤーの名前か個体戦の相手の個体の名前、自分の位置までの距離は
-- 部隊の位置の周りの戻る位置（道の障壁の範囲の中へ寄せた点）まで、道の障壁は置いている間に点との間を壁が隔てるか。
-- 部隊の個体でないか、出ていなければ nil。動きは変えない
function EnemyService.kotaiYosuOf(model: Model, x: number, z: number): Zoen.KotaiYosu?
	local enemy = enemies[model]
	if not enemy or not enemy.butai or enemy.humanoid.Health <= 0 then
		return nil
	end
	local position = enemy.root.Position
	local kirikomi = enemy.kirikomi or enemy.kasei
	local nerai = if enemy.target then enemy.target.Name elseif kirikomi then kirikomi.aite.model.Name else nil
	local butaiId = enemy.butai :: string
	local home = if homeProvider then homeProvider(butaiId) else nil
	-- 持ち場の並びの席をもらっている個体の戻る位置は、席（#425）
	local sekiZure: Vector3? = nil
	local provider = mochibaProvider
	if enemy.mochibaSeki and provider then
		local ok, mochiba = pcall(provider, butaiId)
		sekiZure = if ok then sekiZureOf(enemy, mochiba, home) else nil
	end
	local dx, dz = position.X - x, position.Z - z
	return {
		kyori = math.sqrt(dx * dx + dz * dz),
		nerai = nerai,
		hanno = Hanno.kindOf(enemy.body),
		kiri = enemy.kiri ~= nil,
		hayasa = horizontalSpeedOf(enemy.root),
		ichiKyori = if home
			then horizontalDistance(position, modoriIchi(enemy, home, Kasanari.shoAna(enemy.radius), sekiZure))
			else nil,
		shoheki = MichiShohekiService.isActive() and not MichiShohekiService.mitooshi(position.X, position.Z, x, z),
	}
end

-- 部隊 ID から部隊の位置（水平。高さは問わない）を引く関数を登録する。戦う相手がいない部隊の下忍の個体は、そこに自分の位置の
-- ずれを足した所へ戻る（落石の岩のそばでは、GeninKotaiService が岩の外へ寄せた位置を返す。#99）
function EnemyService.setHomeProvider(provider: (butaiId: string) -> Vector3?)
	homeProvider = provider
end

-- 軍と位置を受け、その軍の体を止める落石の岩の並びの中なら岩の外へ寄せた位置を返す関数を登録する（RakusekiService が
-- sotoOf を渡す。nil で外す）。体を出す位置と、道の障壁の範囲の外から戻す位置を寄せる（#99）
function EnemyService.setIwaSotoProvider(provider: IwaSotoProvider?)
	iwaSotoProvider = provider
end

-- 軍を受け、その軍の体を止める落石の岩の並びを返す関数を登録する（RakusekiService が登録する。#114）。個体が相手を選ぶ・続ける・
-- 攻撃を当てるときに、岩の向こうの相手を見通せないとみなす（mitooshiOf）
function EnemyService.setIwaProvider(provider: ((gun: Gun.Gun) -> { Rakuseki.Narabi })?)
	iwaProvider = provider
	if not provider then
		iwaByGun = { Mikatagun = {}, Tekigun = {} }
	end
end

-- 部隊 ID から交戦中の部隊の様子（交戦の相手の部隊 ID ごとの、個体戦の1回の攻撃のダメージ）を引く関数を登録する。
-- 交戦していなければ nil を返す。交戦中の部隊の個体は、相手の部隊（いくつもあればそのどれか）の個体と個体戦をする
function EnemyService.setKosenProvider(provider: (butaiId: string) -> KosenInfo?)
	kosenProvider = provider
end

-- 部隊 ID から追跡を絞る部隊の様子（担当の位置と、追う範囲と幅）を引く関数を登録する（nil で外す）。絞らなければ nil を返す。
-- 絞る部隊の敵軍の個体は、担当の位置から追う範囲の内のプレイヤーだけを追い、遠くへ出たら担当の位置へ戻る（#134 の比べる設定）
function EnemyService.setTsuisekiProvider(provider: ((butaiId: string) -> TsuisekiInfo?)?)
	tsuisekiProvider = provider
end

-- 部隊 ID から、撤退か突破で行き先へ動いている部隊か（#102）を引く関数を登録する（nil で外す）。true の部隊の敵軍の個体は、
-- プレイヤーを狙わず、部隊の位置の周りの自分の位置へ戻って部隊について歩く（交戦中なら個体戦）
function EnemyService.setTettaiProvider(provider: ((butaiId: string) -> boolean)?)
	tettaiProvider = provider
end

-- 部隊 ID から、将へ走る増援の部隊（合流する前）で個体の狙いを抑えるか（#181。Zoen.neraiOsaeOf）を引く関数を登録する（nil で外す）。
-- true の部隊の個体は、両軍ともプレイヤーも個体戦の相手も狙わず、部隊の位置の周りの自分の位置へ戻って部隊について歩く
function EnemyService.setZoenProvider(provider: ((butaiId: string) -> boolean)?)
	zoenProvider = provider
end

-- 部隊 ID から、持ち場で構える部隊の様子（#403。飛び道具を撃てる間の隊。TobidoguService）を引く関数を登録する（nil で外す）。
-- 様子を返した部隊の個体は、両軍ともプレイヤーも個体戦の相手も単騎の上忍も狙わず、部隊の位置の周りの自分の位置へ戻って
-- 止まり、様子の向きへ向き直る（斬りに行かない。攻撃は受ける）。体には印（HeiKumi.KOTAI_ATTRIBUTE）を書く。nil を返した
-- 部隊と、登録が無い間は、今までどおり動く
function EnemyService.setMochibaProvider(provider: ((butaiId: string) -> MochibaInfo?)?)
	mochibaProvider = provider
end

-- 部隊 butaiId の撃ち手の体の位置（#503。射線の帯の元にする）。生きていて、持ち場の印が付き、並びの席を待っていない
-- （mochibaMachi でない）、のけぞりなどの反応の最中でなく、個体戦・斬りかかり・斬りの最中でない体。自分の位置に着いて止まっている体があればその体だけ、無ければ
-- 席へ歩いている体も返す。1 人もいなければ空
-- 2 つ目の返り値は、同じ並びの体（撃ち手にする体。#532）
function EnemyService.kamaeOf(butaiId: string): ({ Vector3 }, { Model })
	local tsuita: { Vector3 } = {}
	local aruki: { Vector3 } = {}
	local tsuitaKarada: { Model } = {}
	local arukiKarada: { Model } = {}
	for _, enemy in enemies do
		if
			enemy.butai == butaiId
			and enemy.mochiba == butaiId
			and not enemy.mochibaMachi
			and enemy.humanoid.Health > 0
			and Hanno.kindOf(enemy.body) == nil
			and enemy.kirikomi == nil
			and enemy.kasei == nil
			and enemy.seme == nil
			and not enemy.kiri
		then
			table.insert(if enemy.mochibaTsuita then tsuita else aruki, enemy.root.Position)
			table.insert(if enemy.mochibaTsuita then tsuitaKarada else arukiKarada, enemy.model)
		end
	end
	if #tsuita > 0 then
		return tsuita, tsuitaKarada
	end
	return aruki, arukiKarada
end

-- 部隊 butaiId の体 model を撃ち手にする（#532）。時刻 made（os.clock）まで、その場で (mukiX, mukiZ) を向いて止まる。今すぐ止める
-- （次の判断を待つと、その間だけ歩く）。出ていない・別の部隊・倒れた・反応の最中の体なら何もせず false
function EnemyService.setUchite(model: Model, butaiId: string, mukiX: number, mukiZ: number, made: number): boolean
	local enemy = enemies[model]
	if
		not enemy
		or enemy.butai ~= butaiId
		or enemy.humanoid.Health <= 0
		or Hanno.kindOf(enemy.body) ~= nil
		or enemy.kiri
	then
		return false
	end
	enemy.uchi = { made = made, mukiX = mukiX, mukiZ = mukiZ }
	tomaru(enemy)
	mukeru(enemy, mukiX, mukiZ)
	return true
end

-- 体 model が、部隊 butaiId の撃ち手のままか（#532。倒れた・崩れた・部隊へ戻った・別の部隊へ移ったら false）
function EnemyService.uchiteKa(model: Model, butaiId: string): boolean
	local enemy = enemies[model]
	return enemy ~= nil and enemy.uchi ~= nil and enemy.butai == butaiId and enemy.humanoid.Health > 0
end

-- 撃ち手の体 model を放す（#532。隊が狙うのをやめた）。撃ち手でなければ何もしない
function EnemyService.hanasuUchite(model: Model)
	local enemy = enemies[model]
	if enemy then
		enemy.uchi = nil
	end
end

-- 部隊 butaiId の生きている個体のうち、持ち場の印の付いた数と、自分の位置に着いて止まっている数（#403 の確認用）
-- 並び（#425。様子の narabi）のある隊は、席をもらった数・列ごとの数と、席に着いて止まっている体の実際の場所（帯の元から見た
-- 並びの向きへの距離と横の幅・席からの距離の最大）も返す
function EnemyService.mochibaYosuOf(butaiId: string): MochibaYosu
	local yosu: MochibaYosu = { kotai = 0, shirushi = 0, tsuita = 0, seki = 0 }
	local provider = mochibaProvider
	local ok, mochiba = pcall(function(): MochibaInfo?
		return if provider then provider(butaiId) else nil
	end)
	local narabi = if ok and mochiba then mochiba.narabi else nil
	local home = if narabi and homeProvider then homeProvider(butaiId) else nil
	local function round1(value: number): number
		return math.round(value * 10) / 10
	end
	local taoreta = sekiTaoreta[butaiId]
	if narabi and taoreta then
		yosu.akete = HeiKumiNarabi.aketeMatsu({}, table.clone(taoreta), os.clock(), narabi.params.SekiMachi)
	end
	for _, enemy in enemies do
		if enemy.butai == butaiId and enemy.humanoid.Health > 0 then
			yosu.kotai += 1
			if enemy.mochiba ~= nil then
				yosu.shirushi += 1
				if enemy.mochibaTsuita then
					yosu.tsuita += 1
				end
			end
			local seki = enemy.mochibaSeki
			local retsuBan = if narabi and seki then HeiKumiNarabi.sekiRetsuOf(narabi, seki) else nil
			if narabi and narabi.shikaku then
				local position = enemy.root.Position
				if HeiKumiNarabi.shikakuNaiKa(narabi, { x = position.X, z = position.Z }) then
					yosu.shikaku = (yosu.shikaku or 0) + 1
				else
					yosu.shikaku = yosu.shikaku or 0
				end
			end
			if enemy.mochiba ~= nil and HeiKumiNarabi.machiKa(narabi, seki) then
				yosu.machi = (yosu.machi or 0) + 1
			end
			if narabi and seki and retsuBan then
				yosu.seki += 1
				local retsu = yosu.retsu or {}
				yosu.retsu = retsu
				for index = #retsu + 1, retsuBan do
					retsu[index] = 0
				end
				retsu[retsuBan] += 1
				local zure = sekiZureOf(enemy, mochiba, home)
				if not enemy.mochibaTsuita then
					local mada = yosu.mada or { hanno = 0, kakari = 0, tsumari = 0, aruki = 0 }
					yosu.mada = mada
					if Hanno.kindOf(enemy.body) ~= nil then
						mada.hanno += 1
					elseif
						home
						and HeiKumiNarabi.sekiKakaruKa(
							narabi,
							{ x = home.X, z = home.Z },
							seki,
							Kasanari.shoAna(enemy.radius)
						)
					then
						mada.kakari += 1
					elseif horizontalSpeedOf(enemy.root) < 0.5 then
						mada.tsumari += 1
					else
						mada.aruki += 1
					end
				end
				if home and zure and enemy.mochibaTsuita then
					local position = enemy.root.Position
					local dx, dz = position.X - home.X, position.Z - home.Z
					local mae = round1(dx * narabi.mukiX + dz * narabi.mukiZ)
					local yoko = round1(-dx * narabi.mukiZ + dz * narabi.mukiX)
					local hazure = round1(horizontalDistance(position, home + zure))
					yosu.hazure = math.max(yosu.hazure or 0, hazure)
					yosu.maeMin = math.min(yosu.maeMin or mae, mae)
					yosu.maeMax = math.max(yosu.maeMax or mae, mae)
					yosu.yokoMin = math.min(yosu.yokoMin or yoko, yoko)
					yosu.yokoMax = math.max(yosu.yokoMax or yoko, yoko)
				end
			end
		end
	end
	return yosu
end

-- 斬りかかられる守る人物の体の一覧を返す関数を登録する（nil で外す。TsuijuService が登録する。#159）。単騎の上忍の個体と
-- 同じく、相手の軍の部隊の下忍の個体のうち、個体戦の相手もプレイヤーも持たない個体が、近くの体へ Tanki 節の Kogekisha 体まで斬りかかる
function EnemyService.setGoeiProvider(provider: (() -> { TankiMato })?)
	EnemyService.setMatoProvider("Goei", provider)
end

-- 単騎の上忍の個体のほかに斬りかかられる的の一覧を返す関数を、名前 name で登録する（nil で外す。#564。何本でも）。
-- 守る人物の体（Goei）と壊せる物（Kowasemono）が使う
function EnemyService.setMatoProvider(name: string, provider: (() -> { TankiMato })?)
	matoProviders[name] = provider
end

-- 斬りかかられる単騎の上忍の個体の一覧を返す関数を登録する（nil で外す。JoninKotaiService が登録する。#102）。相手の軍の部隊の
-- 下忍の個体のうち、個体戦の相手もプレイヤーも持たない個体が、近くの上忍の個体へ Tanki 節の Kogekisha 体まで斬りかかる
function EnemyService.setTankiProvider(provider: (() -> { TankiMato })?)
	tankiProvider = provider
	if not provider then
		table.clear(matoById)
	end
end

-- 部隊 ID から、その部隊が追っている相手の軍の将のキャラクター ID を引く関数を登録する（nil で外す。FukuheiService が登録する。
-- #113）。その部隊の個体は、追う将の斬りかかる枠へほかの部隊の個体より先に入る
function EnemyService.setTsuigekiProvider(provider: ((butaiId: string) -> string?)?)
	tsuigekiProvider = provider
end

-- 部隊 butaiId の生きている下忍の個体の数（de）と、そのうち単騎の上忍 joninId の個体へ斬りかかっている数（seme。そのうち攻撃が
-- 届く距離にいる数 todoku）・ほかの上忍へ斬りかかっている数（hoka）・個体戦の相手を持つ数（kosen）と、この戦闘で個体戦の組を
-- 外して追う将の斬りかかりへ回った個体の数（kosenKara。倒れた個体も数える）（#113。窓口の DumpFukuhei の追撃の確認用）
function EnemyService.semeKazuOfButai(
	butaiId: string,
	joninId: string
): {
	de: number,
	seme: number,
	todoku: number,
	hoka: number,
	kosen: number,
	kosenKara: number,
}
	local result = { de = 0, seme = 0, todoku = 0, hoka = 0, kosen = 0, kosenKara = kosenKaraSeme[butaiId] or 0 }
	for _, enemy in enemies do
		if enemy.butai ~= butaiId or enemy.humanoid.Health <= 0 then
			continue
		end
		result.de += 1
		local seme = enemy.seme
		if seme and seme.id == joninId then
			result.seme += 1
			local mato = matoById[joninId]
			if mato and horizontalDistance(enemy.root.Position, mato.root.Position) <= enemy.def.AttackRange then
				result.todoku += 1
			end
		elseif seme then
			result.hoka += 1
		elseif enemy.kirikomi then
			result.kosen += 1
		end
	end
	return result
end

-- 単騎の上忍 id の個体へ斬りかかっている、生きている下忍の個体の数（#102。JoninKotaiService がデータの上の戦いを止めるかに使う）
function EnemyService.semeKazuOf(id: string): number
	local count = 0
	for _, enemy in enemies do
		local seme = enemy.seme
		if seme and seme.id == id and enemy.humanoid.Health > 0 then
			count += 1
		end
	end
	return count
end

-- 負荷の記録に知らせる関数を登録する（nil で外す。記録の間だけ KotaiFukaService が登録する）
function EnemyService.setFukaListener(listener: FukaListener?)
	fukaListener = listener
end

-- 負荷の記録が数える、生きている体の数（部隊の下忍の個体は軍ごと、窓口で出した体はまとめて）・倒れた姿を見せている体の数・
-- プールにある下忍の体の数（ひな形の軍ごと）と、敵軍の生きている下忍の体の位置
function EnemyService.fukaSnapshot(): FukaSnapshot
	local kotai: { [Gun.Gun]: number } = { Mikatagun = 0, Tekigun = 0 }
	local madoguchi = 0
	local tekiGenin: { Vector3 } = {}
	for _, enemy in enemies do
		if enemy.humanoid.Health > 0 then
			if enemy.butai then
				kotai[enemy.gun] += 1
			else
				madoguchi += 1
			end
			if enemy.gun == AITE_GUN and enemy.kind == "Genin" then
				table.insert(tekiGenin, enemy.root.Position)
			end
		end
	end
	local taoreta = 0
	for _ in corpses do
		taoreta += 1
	end
	local pool: { [Gun.Gun]: number } = { Mikatagun = 0, Tekigun = 0 }
	for _, template in templates do
		if template.kind == "Genin" then
			pool[template.gun] += #template.pool.idle
		end
	end
	return { kotai = kotai, madoguchi = madoguchi, taoreta = taoreta, pool = pool, tekiGenin = tekiGenin }
end

-- 出ている部隊の下忍の個体の部隊 ID。窓口で出した敵と、出ていない体は nil
function EnemyService.butaiOf(model: Model): string?
	local enemy = enemies[model]
	return if enemy then enemy.butai else nil
end

-- 出ている部隊の下忍の個体を、部隊 butaiId の個体にする（#181 の PM判断 2026-10-23 00:38。増援の部隊が将の部隊に合流したとき、
-- 個体を消さずに、そのまま合流した部隊の位置の周りの自分の位置へ歩かせる。GeninKotaiService.transfer が呼ぶ）。
-- 個体戦の相手は次に考えるときに合流した部隊の交戦で選び直す。部隊の個体でないか、出ていなければ false
function EnemyService.setButaiOf(model: Model, butaiId: string): boolean
	local enemy = enemies[model]
	if not enemy or not enemy.butai then
		return false
	end
	enemy.butai = butaiId
	return true
end

-- 個体の歩く速さを当て直す。増援の速さ（kotaiSpeed）か種類の速さに、兵站切断の倍率を1度だけ掛ける（#101）。流している走りの
-- モーションの再生の速さも合わせ直す
local function applyKotaiSpeed(enemy: Enemy)
	local value = (enemy.kotaiSpeed or enemy.def.WalkSpeed) * HeitanSetsudan.idoOf(enemy.heitanSetsudan == true)
	enemy.humanoid.WalkSpeed = value
	local rig = rigs[enemy.model]
	local track = if rig then rig.motion.locomotionTrack else nil
	if rig and track and rig.motion.locomotion == "Run" then
		track:AdjustSpeed(Motions.geninRunPlaybackOf(value, Config.GeninMotion.RunSpeed))
	end
end

-- 出ている部隊の下忍の個体の歩く速さを speed（スタッド/秒）にする。nil なら種類の速さ（Genin 節の WalkSpeed）に戻す。
-- #181 の PM判断 2026-10-23 朝: 将へ走る増援の部隊の個体だけ、走る間を増援の部隊の速さ（Zoen 節の Speed）にそろえ、合流したら戻す
-- （GeninKotaiService が呼ぶ。全下忍は速くしない）。流している走りのモーションの再生の速さも、歩く速さに合わせ直す。
-- 出ていなければ false
function EnemyService.setKotaiSpeed(model: Model, speed: number?): boolean
	local enemy = enemies[model]
	if not enemy then
		return false
	end
	enemy.kotaiSpeed = speed
	applyKotaiSpeed(enemy)
	return true
end

-- 部隊の下忍の個体へ兵站切断の状態を写す（#101。HeitanSetsudan.luau。HeitanSetsudanService が間隔ごとに呼ぶ。setsudanOf は部隊 ID を受けて、
-- 部隊の位置が自軍の切断の区域かを返す）。同じ部隊の個体は同じ状態で、遠近の切り替えで出し直した個体も次の間隔でそろう。倍率は状態から毎回
-- 求めるので重ならない。変わった個体だけ歩く速さを当て直し、表示のタグ（HeitanSetsudan.TAG）を付け外しする（PM判断 2026-11-05 18:29 で全員に
-- 付ける。負荷はクライアントの AuraController が軽い帯と数を絞った縁取りで抑える）
function EnemyService.syncHeitanSetsudan(setsudanOf: (butaiId: string) -> boolean)
	local jotai: { [string]: boolean } = {}
	for model, enemy in enemies do
		local butaiId = enemy.butai
		local setsudan = false
		if butaiId then
			local known = jotai[butaiId]
			if known == nil then
				known = setsudanOf(butaiId)
				jotai[butaiId] = known
			end
			setsudan = known :: boolean
		end
		if (enemy.heitanSetsudan == true) ~= setsudan then
			enemy.heitanSetsudan = if setsudan then true else nil
			applyKotaiSpeed(enemy)
			if setsudan then
				CollectionService:AddTag(model, HeitanSetsudan.TAG)
			else
				CollectionService:RemoveTag(model, HeitanSetsudan.TAG)
			end
		end
	end
end

-- 兵站切断の個体の様子（窓口の DumpHeitanSetsudan。#101）。部隊 ID から引く、出ている個体の数・そのうち切断の数・表示のタグを付けた数・
-- 切断の個体の歩く速さ
function EnemyService.heitanSetsudanKotai(): { [string]: { [string]: any } }
	local list: { [string]: { [string]: any } } = {}
	for _, enemy in enemies do
		local butaiId = enemy.butai
		if butaiId then
			local item = list[butaiId] or { kotai = 0, setsudan = 0, hyoji = 0 }
			list[butaiId] = item
			item.kotai += 1
			if enemy.heitanSetsudan then
				item.setsudan += 1
				item.walkSpeed = math.round(enemy.humanoid.WalkSpeed * 100) / 100
			end
			if CollectionService:HasTag(enemy.model, HeitanSetsudan.TAG) then
				item.hyoji += 1
			end
		end
	end
	return list
end

-- 交戦中の部隊の敵軍の個体が、近くのプレイヤーを狙うかを切り替える（確認用。止めると、個体戦の攻撃が
-- プレイヤーに当たらないことを、攻撃トークンの攻撃と分けて確かめられる）
function EnemyService.setKosenAggro(enabled: boolean)
	kosenAggro = enabled
end

-- 部隊の生きている個体のうち、個体戦の相手を持つ個体・加勢する個体（#645）・単騎の上忍の個体へ斬りかかる個体（#102）の数（交戦の
-- 計算にも、将を削る計算にも入れない兵の数。ButaiService が引く）
function EnemyService.kirikomiCountOf(butaiId: string): number
	local count = 0
	for _, enemy in enemies do
		if enemy.butai == butaiId and (enemy.kirikomi or enemy.kasei or enemy.seme) and enemy.humanoid.Health > 0 then
			count += 1
		end
	end
	return count
end

-- 交戦の計算の損害を出ていない兵で受けきれない分（Kotaisen.step の kotai）だけ、部隊の生きている個体のうち個体戦の相手を
-- 持たない個体（交戦の計算の担当）を count 体まで倒れさせ、倒れさせた個体のモデルと、その個体が受けていたダメージの割合の和を
-- 返す（足りなければいる分だけ）。選び方は Kotaisen.taoresaseru（プレイヤーを狙っていない個体を先に、体力の多い順、同じなら
-- 相手の部隊の位置 toward に近い順。#89 の PM判断 2026-10-22 11:45）。割合の和は、呼んだ側が交戦の計算の端数に足す
-- （GeninKotaiService。計算の損害1人を満ちた兵1人分に数え、受けていたダメージを消さない）。部隊の兵数は交戦の計算で
-- 減らし終えているので、倒れても撃破数・兵数・拠点の耐久・救援数に数えない（倒した人を持たせず、kotaiDefeated でも知らせない）
function EnemyService.defeatKotai(butaiId: string, count: number, toward: Vector3): ({ Model }, number)
	local kouho: { Kotaisen.Taoresaseru } = {}
	local byName: { [string]: Enemy } = {}
	for model, enemy in enemies do
		if
			enemy.butai == butaiId
			and not enemy.kirikomi
			and not enemy.kasei
			and not enemy.seme
			and enemy.humanoid.Health > 0
		then
			table.insert(kouho, {
				id = model.Name,
				health = enemy.humanoid.Health,
				maxHealth = enemy.humanoid.MaxHealth,
				player = enemy.target ~= nil,
				distance = horizontalDistance(enemy.root.Position, toward),
			})
			byName[model.Name] = enemy
		end
	end
	local ids, hidan = Kotaisen.taoresaseru(kouho, count)
	local fallen = {}
	for _, id in ids do
		local enemy = byName[id]
		if enemy then
			Vfx.hit(enemy.model)
			enemy.kosenSongai = true
			enemy.lastHitBy = nil
			enemy.lastHitSilent = false
			enemy.kotaisenHit = false
			enemy.humanoid.Health = 0
			table.insert(fallen, enemy.model)
		end
	end
	return fallen, hidan
end

-- 部隊の生きている個体の、個体戦の様子（攻めている相手の個体・相手までの距離と攻撃が届く距離か・狙ったプレイヤー・今の体力・
-- 狙われている数・互いに狙い合うか・控えを追っているか）を名前の順に返す（窓口の確認用）
function EnemyService.kosenKotaiOf(butaiId: string): { KosenKotai }
	-- 個体ごとの、個体戦で狙っている相手の個体の数
	local nerawareta: { [Enemy]: number } = {}
	for _, other in enemies do
		local kirikomi = other.kirikomi or other.kasei
		if kirikomi and other.humanoid.Health > 0 then
			nerawareta[kirikomi.aite] = (nerawareta[kirikomi.aite] or 0) + 1
		end
	end
	local list: { KosenKotai } = {}
	for model, enemy in enemies do
		if enemy.butai == butaiId and enemy.humanoid.Health > 0 then
			local kirikomi = enemy.kirikomi or enemy.kasei
			local aite = if kirikomi then kirikomi.aite else nil
			local distance = if aite then horizontalDistance(enemy.root.Position, aite.root.Position) else nil
			local aiteKirikomi = if aite then aite.kirikomi else nil
			table.insert(list, {
				name = model.Name,
				aite = if aite then aite.model.Name else nil,
				aiteButai = if aite then aite.butai else nil,
				distance = distance,
				todoku = if distance then distance <= enemy.def.AttackRange else nil,
				player = enemy.target,
				health = enemy.humanoid.Health,
				nerawareta = nerawareta[enemy] or 0,
				sogo = aiteKirikomi ~= nil and aiteKirikomi.aite == enemy,
				oikake = aite ~= nil and aiteKirikomi == nil and aite.target == nil,
				kasei = enemy.kasei ~= nil,
			})
		end
	end
	table.sort(list, function(a, b)
		return a.name < b.name
	end)
	return list
end

-- 部隊の個体の、この交戦の個体戦の相手の選び方の記録（応戦した回数・相手を替えた回数・相手を持つ時間とその内訳）の写しを返す
-- （窓口の確認用。まだ無ければ 0）
function EnemyService.kirikomiKirokuOf(butaiId: string): KirikomiKiroku
	local kiroku = kirikomiKiroku[butaiId]
	if kiroku then
		return table.clone(kiroku)
	end
	return { osen = 0, kae = 0, kirikomiByo = 0, oikakeByo = 0, sogoByo = 0, todokuByo = 0 }
end

-- 部隊の個体戦の相手の選び方の記録を数え直す（交戦を始めたとき。GeninKotaiService）
function EnemyService.resetKirikomiKiroku(butaiId: string)
	kirikomiKiroku[butaiId] = nil
end

-- 生きている体が受けているダメージの割合（0〜1。体力が満タンなら 0。Kotaisen.hidanOf）。いなければ 0。
-- 交戦中の部隊へ戻す個体の体力の減りを、交戦の計算の端数へ引き継ぐのに使う（GeninKotaiService）
function EnemyService.hidanOf(model: Model): number
	local enemy = enemies[model]
	if not enemy then
		return 0
	end
	return Kotaisen.hidanOf(enemy.humanoid.Health, enemy.humanoid.MaxHealth)
end

-- 攻撃側から呼ばれる被ダメージ処理。撃破数はとどめを刺したプレイヤーに付く。
-- hit を渡すと、反応（のけぞり・吹き飛び・打ち上げ）を始める。当てたら true。
-- silent なら、とどめになったときの部隊の兵数の減少を拠点の耐久に数えない（秘計の爆破罠。ButaiService.changeHeisu の silent）。
-- sho は攻撃した将（上忍・首領）のキャラクター ID（JoninKotaiService の型。とどめになったら kotaiDefeated に添える。#102）。
-- 見せ場で戦場を止めている間（#680）は、プレイヤーの攻撃（先に出した技）だけを通す
function EnemyService.damage(
	model: Model,
	amount: number,
	attacker: Player?,
	hit: Hit?,
	silent: boolean?,
	sho: string?
): boolean
	local enemy = enemies[model]
	if not enemy or enemy.humanoid.Health <= 0 or StageService.getPhase() == "Ketchaku" then
		return false
	end
	if attacker == nil and SentoTomari.chuKa() then
		return false
	end

	-- とどめを刺した人の撃破に数える。攻撃した人がいなければ（NPC の秘計、味方軍の上忍と首領の型など）、
	-- 前に攻撃した人の撃破にもしない
	enemy.lastHitBy = attacker
	enemy.lastHitSilent = silent == true
	enemy.kotaisenHit = false
	enemy.lastHitSho = sho
	enemy.hits += 1
	enemy.firstHitAt = enemy.firstHitAt or os.clock()
	-- プレイヤーか将の攻撃のとどめは、その場に倒さずに飛ばす（#633）。体力の知らせ（onEnemyDied）が TakeDamage の中で来ても
	-- 後で来てもよいよう、倒す前に決めておく
	enemy.tobasu = hit ~= nil
		and (attacker ~= nil or sho ~= nil)
		and amount >= enemy.humanoid.Health
		and Hanno.shitomeKa(enemy.body)
	enemy.humanoid:TakeDamage(amount)
	if hit then
		if enemy.tobasu and enemy.humanoid.Health <= 0 then
			Hanno.shitome(enemy.body, hit, os.clock())
		else
			Hanno.react(enemy.body, hit, os.clock())
		end
	end
	return true
end

-- 決着の演出の始め（#126）と、見せ場で戦場を止める始め（#680）に、全部の体の歩く先を消してその場で止める。飛んでいる体と倒れて
-- いく体はそのまま落ちる
function EnemyService.tomeruAll()
	for _, enemy in enemies do
		stopWalking(enemy)
	end
end

-- 毒にする。毒の間は Config.luau の Poison 節の間隔ごとにダメージを与え、とどめは attacker の撃破に数える。
-- 毒の間にもう一度付けたら、残りの時間を Duration に戻す。倒れた敵は毒にしない（false）
function EnemyService.poison(model: Model, attacker: Player?): boolean
	local enemy = enemies[model]
	if not enemy or enemy.humanoid.Health <= 0 then
		return false
	end
	local now = os.clock()
	local current = enemy.poison
	if current then
		current.untilTime = now + Config.Poison.Duration
		current.attacker = attacker or current.attacker
		return true
	end
	enemy.poison = {
		attacker = attacker,
		nextTick = now + Config.Poison.Interval,
		untilTime = now + Config.Poison.Duration,
	}
	if not enemy.root:FindFirstChild(POISON_NAME) then
		local fire = Instance.new("Fire")
		fire.Name = POISON_NAME
		fire.Color = POISON_COLOR
		fire.SecondaryColor = POISON_SECONDARY_COLOR
		fire.Size = 3 * enemy.def.Scale
		fire.Heat = 2
		fire.Parent = enemy.root
	end
	return true
end

-- 攻撃判定の対象にする、軍 gun の生きている体の位置と半径。当てる側が、相手の軍を渡す
function EnemyService.getTargets(gun: Gun.Gun): { HitShape.Target<Model> }
	local targets = {}
	for model, enemy in enemies do
		if enemy.gun == gun and enemy.humanoid.Health > 0 then
			table.insert(targets, { ref = model, position = enemy.root.Position, radius = enemy.radius })
		end
	end
	return targets
end

-- Hanno を通らずに奈落へ落ちた体（歩いて区画の端から落ちた体など）を、奈落に落ちたときと同じ扱いにする。
-- 体が消える高さ（FallenPartsDestroyHeight）の下でエンジンに workspace から外された体（HumanoidRootPart が
-- workspace に無い体）と、部品が消えた体を見る
local function sweepFallen()
	for model, enemy in table.clone(enemies) do
		local rig = rigs[model]
		if not rig or not isIntact(model, rig) or not rig.root:IsDescendantOf(workspace) then
			onFell(enemy)
		end
	end
end

-- 物理を進める前（PreSimulation）に、出ている骨の体の下忍の水平の速さを、目標の速さへ Appearance 節の BoneIdoKasoku で寄せる
-- （#142。ヘッダーの「骨の体の下忍」。自分のキャラクターの KaradaIdoController と同じ寄せ方を、物理の持ち主のサーバーで行う）。
-- 目標の速さは、歩く先（ikisaki）へ向かう WalkSpeed（歩く先の ARRIVAL_GAP 以内なら 0。KaradaIdo.mokuhyoOf）で、止めた体・
-- 反応の最中・斬りの最中は 0。固定している体（飛ぶ・倒れる・プール）と、寄せない Humanoid の状態では寄せない。上下の速さは変えない。
-- R15 の体は寄せない
local function yoseIdo(dt: number)
	local maxDelta = Config.Appearance.BoneIdoKasoku * dt
	for model, enemy in enemies do
		local rig = rigs[model]
		local root = enemy.root
		if not rig or not rig.part or root.Anchored then
			continue
		end
		local humanoid = enemy.humanoid
		if not KaradaIdo.yoseruka(humanoid:GetState().Name, humanoid.Health, false) then
			continue
		end
		local position = root.Position
		local ikisaki = if enemy.body.state == nil and enemy.kiri == nil then enemy.ikisaki else nil
		local tx, tz = 0, 0
		if ikisaki then
			tx, tz = KaradaIdo.mokuhyoOf(position.X, position.Z, ikisaki.X, ikisaki.Z, humanoid.WalkSpeed, ARRIVAL_GAP)
		end
		local velocity = root.AssemblyLinearVelocity
		local x, z = KaradaIdo.yose(velocity.X, velocity.Z, tx, tz, maxDelta)
		root.AssemblyLinearVelocity = Vector3.new(x, velocity.Y, z)
	end
end

-- 出ている敵をすべて片付けて、体をプールへ返す。倒れた姿を見せている体も返し、撃破数には数えない
local function removeAll()
	for _, enemy in enemies do
		recycle(enemy)
	end
	table.clear(enemies)
	for _, enemy in corpses do
		recycle(enemy)
	end
	table.clear(corpses)
	table.clear(sekiTaoreta)
	aliveCount = 0
	-- 表に無いものがフォルダに残っていれば消す
	enemiesFolder:ClearAllChildren()
	nextNumber = 1
	KogekiToken.reset(tokens)
	table.clear(lastCandidates)
	table.clear(kirikomiKiroku)
	table.clear(kosenKaraSeme)
	lastKirokuAt = nil
end

-- 出撃したステージの両軍の下忍の個体の体を、先読みの数（Prewarm。ステージの個体の上限に合わせた数）まで作ってプールに置く。
-- まとめて作って負荷の山を作らないよう、1フレームに PrewarmPerFrame 体ずつ作る。ひな形は起動時に作ってあるので、
-- 複製するだけで待たない（軍のクランの骨の体を組んでいる途中の時だけ、組み終わりを待ってから始める）。
-- 出し入れの判断が先に体を使っても、作ってまだ壊していない体を数えて足りない分だけ作る。
-- そのステージで使わないひな形（味方軍のほかのクランの色や窓口で出した上忍）のプールの体は壊す。窓口で出した下忍は
-- 敵軍の部隊の下忍の個体と同じ軍の色のひな形なので、同じプールを使う。軍のクランの型紙の骨の体を組めていれば（代役も数える）、
-- 骨の体のひな形を先読みする（#142。窓口で出した下忍も、出撃しているステージの敵軍のクランの骨の体で同じプールを使う）。
-- 部隊の兵の体（配置の heiKarada。#383 #384）のひな形は先読みしない（数の決まりが無く、出る兵は軍の上限の一部。初めて出すときに
-- ひな形を作り、空のプールから複製する）。前のステージで作った兵の体のプールは、使わないひな形として壊す
local function prewarm(stageId: string, touchAri: boolean)
	local stage = Stages.get(stageId)
	if not stage then
		return
	end
	prewarmRun += 1
	local run = prewarmRun
	prewarmStage = stageId
	prewarming = true
	task.spawn(function()
		local ok, err = pcall(function()
			-- 軍のクランの型紙の骨の体を組んでいる途中なら、組み終わるまで待ってからひな形を決める（新しいサーバーに着いて
			-- すぐ出撃すると、R15 の体のひな形を先読みし、後から出る骨の体が先読みなしになる）。組み終えていれば待たず、
			-- 下の上限と壊す処理まで出撃と同じコマで済む。待つ上限は出現の待ちと同じ（KaradaService.bodyOf）。
			-- 待っている間に出る体は、今までどおりその時のひな形から作る
			for _, gun in Gun.list do
				-- 敵軍は赤い体（#578）を先に待つ（同じ順で templateFor が選ぶ。最初の波がクランの体で出てプールが分かれないように）
				local koho = Karada.geninKohoOf("Genin", gun, Stages.clanOf(stage, gun))
				if koho[1] then
					KaradaService.bodyOf(koho[1])
				end
			end
			-- 待っている間に出撃し直したら、新しい先読みに任せる
			if run ~= prewarmRun then
				return
			end
			local targets: { [Template]: number } = {}
			for _, gun in Gun.list do
				local clan = Stages.clanOf(stage, gun)
				local template = templateFor("Genin", gun, Colors.Clan[clan], clan)
				-- 先読みの数と置ける数の上限は、そのステージの個体の上限に合わせる（GeninKotai.poolOf。#203。既定の上限の
				-- ステージは Config.luau の KotaiPool 節のまま）。前のステージの上限で多く置いてあった体は壊す
				-- 出撃メンバーにタッチの端末がいれば、端末の倍率を掛けた上限に合わせる（#204）
				local target, limit = GeninKotai.poolOf(stageId, gun, nil, nil, touchAri)
				targets[template] = target
				for _, model in KotaiPool.setLimit(template.pool, limit) do
					destroyBody(model)
				end
			end
			prewarmTargets = targets
			for _, template in templates do
				if not targets[template] then
					for _, model in KotaiPool.drain(template.pool) do
						destroyBody(model)
					end
				end
			end
			-- 出撃し直したら（run が変わったら）、前のステージの先読みはやめる
			while run == prewarmRun do
				local made = 0
				for template, target in targets do
					local budget = Config.KotaiPool.PrewarmPerFrame - made
					made += KotaiPool.fill(template.pool, target, budget, function()
						local model = createBody(template)
						park(model)
						return model
					end)
				end
				if made == 0 then
					break
				end
				task.wait()
			end
		end)
		if not ok then
			warn(`EnemyService: 下忍の個体の体を先に作れなかった: {err}`)
		end
		if run == prewarmRun then
			prewarming = false
		end
	end)
end

function EnemyService.start()
	-- 見せ場で戦場を止める始めに、歩いている体をその場で止める（#680）
	SentoTomari.onHajime(EnemyService.tomeruAll)
	enemiesFolder = Instance.new("Folder")
	enemiesFolder.Name = "Enemies"
	enemiesFolder.Parent = workspace
	-- 使い終えた体を置くフォルダ。区画とロビーから遠い地面の下で、体が消える高さ（FallenPartsDestroyHeight）より上に置く
	poolFolder = Instance.new("Folder")
	poolFolder.Name = "KotaiPool"
	poolFolder.Parent = workspace
	parkCFrame = CFrame.new(POOL_X, workspace.FallenPartsDestroyHeight + POOL_LIFT, POOL_Z)
	-- 飛んでいる敵の光線を、ほかの敵とプールの体に当てない
	Hanno.excludeFolder(enemiesFolder)
	Hanno.excludeFolder(poolFolder)
	-- 道の障壁の窓口（DumpMichiShoheki）が、出ている体と部隊 ID を引く
	MichiShohekiService.setKotaiLister(function(): { MichiShohekiService.KotaiItem }
		local list = {}
		for model, enemy in enemies do
			table.insert(list, { model = model, butai = enemy.butai, alive = enemy.humanoid.Health > 0 })
		end
		return list
	end)

	-- 戦闘のフェーズが終わったら片付ける（体はプールへ返す）
	StageService.phaseChanged:Connect(function(next: StagePhase.Phase)
		-- 決着の演出の間は体を残す（tomeruAll で止める。#126）
		if next ~= "Battle" and next ~= "Ketchaku" then
			removeAll()
		end
	end)
	-- 出撃したら、そのステージの両軍の体を先に作っておく（開始のイベントシーンの間に作り終える）
	StageService.started:Connect(function(info: StageService.StartInfo)
		prewarm(info.stageId, CameraViewService.touchAri(info.members))
	end)

	for kind in ENEMY_DEFS do
		-- 腕まで含めた横幅の半分を半径にする（空間クエリで体のパーツに当てていたときと同じ広さ。軍と色によらない）。
		-- R15 の体のひな形の武器を付ける前の大きさで測り、骨の体の下忍も同じ半径にする（命中と被ダメージを体と武器で変えない。#142）
		local size = templateFor(kind, AITE_GUN).sunpo
		radii[kind] = math.max(size.X, size.Z) / 2
	end
	-- 部隊の下忍の個体の体のひな形（ステージごとの両軍のクランの色。敵軍はどのステージも軍の色の1つ）を先に作る
	-- （ひな形を作る処理は待つことがあり、出し入れの判断と先読みの途中で待たないように）。R15 の体のひな形だけを作る。
	-- 骨の体のひな形は、組んだ体の写しで待たないので、初めて使うときに作る（#142）
	for _, stage in Stages.definitions do
		for _, gun in Gun.list do
			templateFor("Genin", gun, Colors.Clan[Stages.clanOf(stage, gun)])
		end
	end

	DebugCommand.register(
		"SpawnEnemy",
		"<Genin|Jonin> <x> <z>",
		"地面の高さに合わせて敵（敵軍。部隊に属さない）を1体出す。下忍は、出撃しているステージの敵軍のクランの型紙の骨の体を"
			.. "組めていれば（SetKaradaDaiyaku の代役も数える）骨の体で出し、出したことを添える（#142）",
		function(kind, x, z)
			if type(kind) ~= "string" or not ENEMY_DEFS[kind] then
				error("種類は Genin か Jonin で指定する", 0)
			end
			local model = spawnEnemy(
				kind,
				AITE_GUN,
				DebugCommand.toNumber(x, "x"),
				DebugCommand.toNumber(z, "z"),
				nil,
				nil,
				madoguchiClanOf()
			)
			if not model then
				return "地面が見つからず出せなかった"
			end
			local position = model:GetPivot().Position
			local rig = rigs[model]
			local karada = if rig then rig.template.karada else nil
			return string.format(
				"%s を (%.1f, %.1f, %.1f) に出した%s",
				model.Name,
				position.X,
				position.Y,
				position.Z,
				if karada then `（{karada} の骨の体）` else ""
			)
		end
	)

	DebugCommand.register(
		"DumpShoGekiha",
		"[reset]",
		"将（上忍・首領の型、付いてくる人物の型）のとどめで倒れた下忍の個体の数を、将の ID ごとに JSON で返す（確認用。#207）。"
			.. "byo は数え始めてからの秒。reset を渡すと、返した後に数え直す",
		function(reset)
			local result = HttpService:JSONEncode({
				byo = math.floor((os.clock() - EnemyService.shoGekihaHajime) * 10 + 0.5) / 10,
				sho = EnemyService.shoGekiha,
			})
			if reset == "reset" then
				EnemyService.shoGekiha = {}
				EnemyService.shoGekihaHajime = os.clock()
			end
			return result
		end
	)
	DebugCommand.register(
		"DumpEnemies",
		"",
		"生きている体（両軍の下忍の個体と窓口で出した敵。名前・種類・軍・体の色の RGB・部隊の下忍の個体なら部隊 ID・体力・"
			.. "受けた攻撃の数・最初に受けてからの秒数・反応の状態・最後に地上でのけぞりの攻撃を受けたときの押し戻し（oshi。"
			.. "押し戻す距離 kyori・壁で打ち切った後の距離 ugoki・踏ん張ったか funbari・受けてからの秒数 mae）・"
			.. "窓口で出した上忍ならのけぞりの窓（hirumi。DumpJoninKotai と同じ。#99）・"
			.. "毒の残り秒数・攻撃トークンを持っている相手のプレイヤー・"
			.. "最後の判断で狙ったプレイヤー（target。撤退か突破で動く部隊の個体（#102）と、将へ走る合流する前の増援の部隊の"
			.. "個体（#181）は狙わない）・位置・"
			.. "体を出した回数（uses。2 以上ならプールから使い回した体）・Humanoid の状態（state）・固定しているか（anchored）・"
			.. "骨の体なら写した組んだ体の名前（karada。#142。R15 の体は無い））を JSON で返す",
		function()
			local list = {}
			local now = os.clock()
			for model, enemy in enemies do
				if enemy.humanoid.Health > 0 then
					local position = enemy.root.Position
					local poison = enemy.poison
					local firstHitAt = enemy.firstHitAt
					local owner = KogekiToken.ownerOf(tokens, model.Name)
					local holder = if owner then Players:GetPlayerByUserId(tonumber(owner) or 0) else nil
					local color = enemy.color
					local rig = rigs[model]
					table.insert(list, {
						name = model.Name,
						kind = enemy.kind,
						gun = enemy.gun,
						color = { math.round(color.R * 255), math.round(color.G * 255), math.round(color.B * 255) },
						butai = enemy.butai,
						health = math.round(enemy.humanoid.Health * 10) / 10,
						hits = enemy.hits,
						firstHitAgo = if firstHitAt then math.round((now - firstHitAt) * 100) / 100 else nil,
						hanno = Hanno.kindOf(enemy.body),
						oshi = Hanno.oshiKirokuOf(enemy.body, now),
						hirumi = Hanno.hirumiKirokuOf(enemy.body, now),
						poison = if poison then math.max(math.round((poison.untilTime - now) * 10) / 10, 0) else nil,
						token = if holder then holder.Name else nil,
						target = if enemy.target then enemy.target.Name else nil,
						position = { math.round(position.X), math.round(position.Y), math.round(position.Z) },
						uses = if rig then rig.uses else nil,
						state = enemy.humanoid:GetState().Name,
						anchored = enemy.root.Anchored,
						karada = if rig then rig.template.karada else nil,
					})
				end
			end
			table.sort(list, function(a, b)
				return a.name < b.name
			end)
			return HttpService:JSONEncode(list)
		end
	)
	DebugCommand.register(
		"DumpGeninPool",
		"",
		"下忍の個体の体のプールを、ひな形（種類・軍・体の色の RGB。骨の体のひな形は写した組んだ体の名前 karada も。#142）ごとに、"
			.. "先読みの数（prewarm）・置ける数の上限（limit）・"
			.. "作った数（created）・取り出した数（taken。使い回した数）・返した数（returned）・壊した数（destroyed）・"
			.. "今プールにある数（idle）・出ている数（inUse。倒れた姿を見せている体も入る）で返す。先読みしたステージ（prewarmStage）・"
			.. "先読みの途中か（prewarming）・プールのフォルダに置いている体の数（parked）を添えて JSON で返す",
		function()
			local pools = {}
			for key, template in templates do
				local stats = KotaiPool.stats(template.pool)
				local color = template.color
				table.insert(pools, {
					key = key,
					kind = template.kind,
					gun = template.gun,
					color = { math.round(color.R * 255), math.round(color.G * 255), math.round(color.B * 255) },
					karada = template.karada,
					prewarm = prewarmTargets[template] or 0,
					limit = template.pool.limit,
					created = stats.created,
					taken = stats.taken,
					returned = stats.returned,
					destroyed = stats.destroyed,
					idle = stats.idle,
					inUse = stats.inUse,
				})
			end
			table.sort(pools, function(a, b)
				return a.key < b.key
			end)
			return HttpService:JSONEncode({
				prewarmStage = prewarmStage,
				prewarming = prewarming,
				parked = #poolFolder:GetChildren(),
				pools = pools,
			})
		end
	)
	local geninItems = table.concat(Motions.GENIN_ITEMS, "・")
	DebugCommand.register(
		"SetGeninMotion",
		"<項目> <アニメーション ID|0|一時 ID> [区間の頭（秒） 区間の終わり（秒）]",
		`下忍のモーションの項目（{geninItems}）のアニメーション ID を差し替える。0 にするとその項目は流さない。`
			.. "公開していないクリップは、KeyframeSequenceProvider:RegisterKeyframeSequence が返す一時 ID（32 桁の16進）も渡せる。"
			.. "攻撃と被弾の反応は、区間を渡せばその区間を流し、渡さなければ丸ごと流す（待機と移動は区間を使わない）。"
			.. "差し替えはサーバーを止めるまで続き、Motions.luau は変わらない。待機と移動は流している体もすぐ流し直し、"
			.. "攻撃と被弾の反応は次に流すときから使う（Studio で候補のモーションを試す用。確認用）",
		function(item, value, from, to)
			if type(item) ~= "string" or not Motions.isGeninItem(item) then
				error(`項目は {geninItems} のどれかで指定する（{tostring(item)}）`, 0)
			end
			local temp = Motions.isTempContent(value)
			local id = if temp then 0 else DebugCommand.toNumber(value, "アニメーション ID")
			if id < 0 or id ~= math.floor(id) then
				error(
					`アニメーション ID は 0 以上の整数か一時 ID で指定する（{tostring(value)}）`,
					0
				)
			end
			local source: Motions.MeshySource? = nil
			if from ~= nil or to ~= nil then
				local head = DebugCommand.toNumber(from, "区間の頭")
				local tail = DebugCommand.toNumber(to, "区間の終わり")
				if head < 0 or tail <= head then
					error(`区間は 0 以上で、終わりを頭より後ろにする（{head}〜{tail}）`, 0)
				end
				local original = Motions.geninSourceOf(item)
				source = { clip = 0, from = head, to = tail, strip = if original then original.strip else "xz" }
			end
			local previous = Motions.GeninTestContents[item] or tostring(Motions.geninIdOf(item))
			if temp then
				Motions.setGeninContent(item, value :: string, source)
			else
				Motions.setGeninId(item, id, source)
			end
			if Motions.isGeninLocomotion(item) then
				-- その項目を流している体は、新しい ID で流し直す（0 なら止める）
				for model in enemies do
					local rig = rigs[model]
					if rig and rig.motion.locomotion == item then
						setLocomotion(rig, item, true)
					end
				end
			end
			local range = if source then `区間 {source.from}〜{source.to} 秒` else "丸ごと"
			return `下忍のモーション {item} を {if temp then value else id} にした（前は {previous}、{range}）`
		end
	)
	DebugCommand.register(
		"DumpGeninMotion",
		"",
		"下忍のモーションの項目ごとの ID（ids。0 は流さない）と、その項目を今流している下忍の体の数（playing）を JSON で返す。"
			.. "攻撃と被弾の反応の項目ごとの区間（segments。from〜to 秒か whole）と、流している体の1体目のトラックの位置と速さ"
			.. "（sample。position 秒・speed。区間の終わりの姿で残しているときは speed 0）・"
			.. "出ている下忍の体の数（bodies。倒れた姿を見せている体も入る）・そのうち生きている数（alive）・"
			.. "待機と移動を止めている数（locomotionStopped。倒れた後・飛んでいる間・倒れている間）・"
			.. "プールにある下忍の体の数（pooled）とそのうち何かを流している数（pooledPlaying。0 になる）・"
			.. "下忍の移動のモーションを流す速さ（runPlayback）・一時 ID に差し替えた項目（temp）を添える。"
			.. "骨の体の下忍に流す ID と区間は boneIds・boneSegments（#142）",
		function()
			local ids: { [string]: number } = {}
			local boneIds: { [string]: number } = {}
			local playing: { [string]: number } = {}
			local segments: { [string]: any } = {}
			local boneSegments: { [string]: any } = {}
			local sample: { [string]: any } = {}
			for _, item in Motions.GENIN_ITEMS do
				ids[item] = Motions.geninIdOf(item)
				boneIds[item] = Motions.geninIdOf(item, "Bone")
				playing[item] = 0
				if not Motions.isGeninLocomotion(item) then
					local source = Motions.geninSourceOf(item)
					segments[item] = if source then { from = source.from, to = source.to } else "whole"
					local boneSource = Motions.geninSourceOf(item, "Bone")
					boneSegments[item] = if boneSource then { from = boneSource.from, to = boneSource.to } else "whole"
				end
			end
			local bodies, alive, stopped, pooled, pooledPlaying = 0, 0, 0, 0, 0
			for model, rig in rigs do
				if rig.template.kind ~= "Genin" then
					continue
				end
				local enemy = enemies[model] or corpses[model]
				local busy = false
				for item, loaded in rig.motion.tracks do
					local track = loaded.track
					if track.IsPlaying then
						busy = true
						if enemy then
							playing[item] = (playing[item] or 0) + 1
							if sample[item] == nil and not Motions.isGeninLocomotion(item) then
								sample[item] = {
									position = math.floor(track.TimePosition * 100 + 0.5) / 100,
									speed = math.floor(track.Speed * 100 + 0.5) / 100,
								}
							end
						end
					end
				end
				if enemy then
					bodies += 1
					if enemy.humanoid.Health > 0 then
						alive += 1
					end
					if rig.motion.locomotion == nil then
						stopped += 1
					end
				else
					pooled += 1
					if busy then
						pooledPlaying += 1
					end
				end
			end
			return HttpService:JSONEncode({
				ids = ids,
				boneIds = boneIds,
				playing = playing,
				segments = segments,
				boneSegments = boneSegments,
				sample = sample,
				bodies = bodies,
				alive = alive,
				locomotionStopped = stopped,
				pooled = pooled,
				pooledPlaying = pooledPlaying,
				runPlayback = Motions.geninRunPlaybackOf(Config.Genin.WalkSpeed, Config.GeninMotion.RunSpeed),
				temp = Motions.GeninTestContents,
				fade = {
					action = Config.GeninMotion.ActionFade,
					land = landFadeOverride or Config.GeninMotion.LandFade,
					landOverridden = landFadeOverride ~= nil,
				},
			})
		end
	)
	DebugCommand.register(
		"SetGeninLandFade",
		"<秒|default>",
		"下忍の被弾の反応のモーションを、吹き飛び・打ち上げからダウンへ移すときに重ねる秒数を差し替える（ほかの移り方は"
			.. " GeninMotion 節の ActionFade のまま）。default で Config.luau の LandFade に戻す。差し替えはサーバーを止めるまで続く"
			.. "（#88 の 0.1 秒と 0 秒を同じクリップで比べる用。確認用）",
		function(value)
			if type(value) == "string" and string.lower(value) == "default" then
				landFadeOverride = nil
				return `吹き飛び・打ち上げからダウンへ重ねる秒数を Config.luau の {Config.GeninMotion.LandFade} 秒に戻した`
			end
			local seconds = DebugCommand.toNumber(value, "秒数")
			if not (seconds >= 0 and seconds <= 1) then
				error(`秒数は 0〜1 で指定する（{tostring(value)}）`, 0)
			end
			landFadeOverride = seconds
			return `吹き飛び・打ち上げからダウンへ重ねる秒数を {seconds} 秒にした（ほかは {Config.GeninMotion.ActionFade} 秒のまま）`
		end
	)
	DebugCommand.register(
		"SetEnemyAI",
		"<true|false>",
		"体（両軍の下忍の個体と窓口で出した敵）が動くか（敵軍の体はプレイヤーに近づいて攻撃するか、部隊の下忍の個体は"
			.. "部隊について歩くか）を切り替える。止めてもその場で攻撃の反応（のけぞり・吹き飛び・ダウン）と毒は進む（確認用）",
		function(value)
			aiEnabled = value == true or value == "true"
			if not aiEnabled then
				for _, enemy in enemies do
					if not enemy.body.state then
						stopWalking(enemy)
					end
				end
			end
			return `敵の動きと攻撃を{if aiEnabled then "再開した" else "止めた"}`
		end
	)
	DebugCommand.register(
		"ClearEnemies",
		"",
		"生きている体を片付ける。両軍の部隊の下忍の個体は部隊へ戻し（兵数は変わらない）、窓口で出した敵は倒す（撃破数には数えない）。"
			.. "出し入れを続けていると個体はまた出るので、先に SetSpawning false を打つ",
		function()
			local returned, defeated = 0, 0
			for _, enemy in table.clone(enemies) do
				if enemy.humanoid.Health > 0 then
					if enemy.butai then
						removeEnemy(enemy)
						returned += 1
					else
						enemy.lastHitBy = nil
						enemy.humanoid.Health = 0
						defeated += 1
					end
				end
			end
			return `敵を {defeated} 体倒し、部隊の下忍の個体を {returned} 体部隊へ戻した`
		end
	)

	DebugCommand.register(
		"DefeatEnemies",
		"<プレイヤー名> [半径]",
		"プレイヤーの周り（既定は半径 30 スタッド）の生きている敵軍の体を倒し、そのプレイヤーの撃破に数える。"
			.. "味方軍の下忍の個体は倒さない（確認用）",
		function(name, radius)
			local player = DebugCommand.findPlayer(name)
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if not root then
				return `{player.Name} のキャラクターがいない`
			end
			local range = if radius ~= nil then DebugCommand.toNumber(radius, "半径") else 30
			local count = 0
			for _, enemy in enemies do
				if
					enemy.gun == AITE_GUN
					and enemy.humanoid.Health > 0
					and (enemy.root.Position - root.Position).Magnitude <= range
				then
					enemy.lastHitBy = player
					enemy.humanoid.Health = 0
					count += 1
				end
			end
			return `{player.Name} の周り {range} スタッドの敵を {count} 体倒した`
		end
	)

	DebugCommand.register(
		"DefeatEnemy",
		"<敵の名前>",
		"体を名前（DumpEnemies の name）で1体倒す。味方軍の下忍の個体も倒せる。撃破数には数えない。"
			.. "部隊の下忍の個体なら兵数を1減らす（確認用）",
		function(enemyName)
			for model, enemy in enemies do
				if model.Name == enemyName and enemy.humanoid.Health > 0 then
					enemy.lastHitBy = nil
					enemy.humanoid.Health = 0
					return `{model.Name} を倒した`
				end
			end
			return `生きている敵 {tostring(enemyName)} はいない`
		end
	)

	DebugCommand.register(
		"RecycleEnemy",
		"<敵の名前> [x] [z]",
		"体を名前（DumpEnemies の name）で1体選び、倒さずにプールへ返して、同じ体をすぐ (x, z)（省くと今の位置）に出し直す。"
			.. "部隊の下忍の個体は同じ部隊の個体として、窓口で出した敵は窓口で出した敵として出す（兵数と撃破数は変わらない）。"
			.. "体を出した回の印（useOf）が変わるので、出し直す前に判定を出した飛び道具は、届いても当たらない（確認用）",
		function(enemyName, xValue, zValue)
			local found: Enemy? = nil
			for model, enemy in enemies do
				if model.Name == enemyName and enemy.humanoid.Health > 0 then
					found = enemy
					break
				end
			end
			if not found then
				return `生きている敵 {tostring(enemyName)} はいない`
			end
			local enemy = found :: Enemy
			local model = enemy.model
			local before = (rigs[model] :: Rig).uses
			local position = enemy.root.Position
			local x = if xValue ~= nil then DebugCommand.toNumber(xValue, "x") else position.X
			local z = if zValue ~= nil then DebugCommand.toNumber(zValue, "z") else position.Z
			removeEnemy(enemy)
			local spawned =
				spawnEnemy(enemy.kind, enemy.gun, x, z, enemy.butai, enemy.color, enemy.clan, enemy.heiKarada)
			if not spawned then
				return `{enemyName} をプールへ返したが、地面が見つからず出し直せなかった`
			end
			local at = spawned:GetPivot().Position
			local where = string.format("(%.1f, %.1f, %.1f)", at.X, at.Y, at.Z)
			if spawned ~= model then
				-- プールが上限で埋まっていて返した体を壊したときは、別の体を出す
				return `{enemyName} をプールへ返し、別の体 {spawned.Name} を {where} に出した`
			end
			local after = (rigs[model] :: Rig).uses
			return `{enemyName} をプールへ返し、同じ体を {spawned.Name} として {where} に出し直した（uses {before}→{after}）`
		end
	)

	DebugCommand.register(
		"SpawnEnemies",
		"<プレイヤー名> <数> [距離]",
		"プレイヤーの周りの円（既定は半径 20 スタッド）に、敵軍の下忍（部隊に属さない）を等しい間隔で出す。出撃しているステージの"
			.. "敵軍のクランの型紙の骨の体を組めていれば骨の体で出す（#142）（確認用）",
		function(name, countValue, distanceValue)
			local player = DebugCommand.findPlayer(name)
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if not root then
				return `{player.Name} のキャラクターがいない`
			end
			local count = math.floor(DebugCommand.toNumber(countValue, "数"))
			local distance = if distanceValue ~= nil then DebugCommand.toNumber(distanceValue, "距離") else 20
			local names = {}
			-- 出撃しているステージの敵軍のクランの骨の体を組めていれば、骨の体で出す（#142）
			local clan = madoguchiClanOf()
			local karada: string? = nil
			for index = 1, count do
				local angle = (index - 1) / count * math.pi * 2
				local model = spawnEnemy(
					"Genin",
					AITE_GUN,
					root.Position.X + math.cos(angle) * distance,
					root.Position.Z + math.sin(angle) * distance,
					nil,
					nil,
					clan
				)
				if model then
					table.insert(names, model.Name)
					local rig = rigs[model]
					karada = karada or (if rig then rig.template.karada else nil)
				end
			end
			local list = table.concat(names, "、")
			local karadaText = if karada then `。{karada} の骨の体` else ""
			return `{player.Name} の周り {distance} スタッドに下忍を {#names} 体出した（{list}{karadaText}）`
		end
	)

	DebugCommand.register(
		"DumpKogekiToken",
		"",
		"プレイヤーごとの攻撃トークン（持っている下忍の名前と距離、待っている下忍の数、攻撃して休んでいる下忍の数、"
			.. "攻撃して返されてまだ渡せない攻撃トークンの数）を JSON で返す",
		function()
			local now = os.clock()
			local result = {}
			for _, player in Players:GetPlayers() do
				local key = keyOf(player)
				local distances: { [string]: number } = {}
				local waiting, resting = 0, 0
				for _, candidate in lastCandidates[key] or {} do
					distances[candidate.id] = candidate.distance
					if not KogekiToken.holds(tokens, key, candidate.id) then
						if KogekiToken.isResting(tokens, candidate.id, now) then
							resting += 1
						else
							waiting += 1
						end
					end
				end
				local holders = {}
				for _, id in KogekiToken.holderIds(tokens, key) do
					local distance = distances[id]
					table.insert(holders, {
						name = id,
						distance = if distance then math.round(distance * 10) / 10 else nil,
					})
				end
				table.insert(result, {
					player = player.Name,
					perPlayer = Config.KogekiToken.PerPlayer,
					holders = holders,
					waiting = waiting,
					resting = resting,
					cooling = KogekiToken.coolingCount(tokens, key, now),
				})
			end
			return HttpService:JSONEncode(result)
		end
	)

	DebugCommand.register(
		"LogKogekiToken",
		"<true|false>",
		"攻撃トークンの受け渡しと、攻撃トークンを持つ下忍の攻撃を出力に出す（確認用）",
		function(value)
			logTokens = value == true or value == "true"
			return `攻撃トークンの記録を{if logTokens then "出す" else "止めた"}`
		end
	)

	DebugCommand.register(
		"DumpKiri",
		"[reset]",
		"下忍の斬り（プレイヤーへの攻撃と個体戦の攻撃。#99 の踏み込みと斬る瞬間の命中）の結果の数（当てた atari・斬る瞬間に"
			.. "届かなかった todokazu・斬る前に反応した・倒れた・消えた chudan）と、最近の斬り（名前・個体戦か kotaisen・結果 kekka・"
			.. "打ち切った踏み込みの距離 kyoka・動いた距離 ugoita・打ち切った理由 riyu（Kabe・Ashiba・Hani））を JSON で返す。"
			.. "reset を渡すと数え直す（確認用）",
		function(option)
			if option == "reset" then
				for kekka in kiriKazu do
					kiriKazu[kekka] = 0
				end
				table.clear(kiriRireki)
				return "斬りの記録を数え直した"
			end
			return HttpService:JSONEncode({
				atari = kiriKazu.Atari,
				todokazu = kiriKazu.Todokazu,
				chudan = kiriKazu.Chudan,
				saikin = kiriRireki,
			})
		end
	)

	DebugCommand.register(
		"DumpTankiSeme",
		"",
		"単騎の上忍の個体へ斬りかかっている下忍の個体（#102）を、上忍ごとに JSON で返す。個体ごとに名前・部隊 butai・上忍までの"
			.. "水平の距離 kyori・攻撃が届く距離か todoku・今の体力 health・部隊がその上忍を追っている伏兵部隊か tsuigeki（#113）。"
			.. "斬りかかられる上忍の一覧 mato も返す（確認用）",
		function()
			local byJonin: { [string]: { { [string]: any } } } = {}
			local provider = tsuigekiProvider
			for model, enemy in enemies do
				local seme = enemy.seme
				local mato = if seme then matoById[seme.id] else nil
				if seme and enemy.humanoid.Health > 0 then
					local list = byJonin[seme.id]
					if not list then
						list = {}
						byJonin[seme.id] = list
					end
					local kyori = if mato then horizontalDistance(enemy.root.Position, mato.root.Position) else nil
					local butaiId = enemy.butai
					local saki: string? = nil
					if provider and butaiId then
						local ok, result = pcall(provider, butaiId)
						saki = if ok and type(result) == "string" then result else nil
					end
					table.insert(list, {
						name = model.Name,
						butai = butaiId,
						kyori = if kyori then math.round(kyori * 10) / 10 else nil,
						todoku = if kyori then kyori <= enemy.def.AttackRange else nil,
						health = math.round(enemy.humanoid.Health * 10) / 10,
						tsuigeki = if saki == seme.id then true else nil,
					})
				end
			end
			for _, list in byJonin do
				table.sort(list, function(a, b)
					return a.name < b.name
				end)
			end
			local ids = {}
			for id in matoById do
				table.insert(ids, id)
			end
			table.sort(ids)
			return HttpService:JSONEncode({ mato = ids, seme = byJonin })
		end
	)

	DebugCommand.register(
		"SpawnNpc",
		"<キャラクター ID> <x> <z>",
		"仮の見た目の NPC を地面の高さに合わせて1体出す（キャラクターの色と表示名の名札の、役者と同じ見た目。"
			.. "戦場の上忍・首領の個体の軍と役目の名札・体力バーと、敵軍の個体の軍の赤の胴（#142）は付かない）",
		function(characterId, x, z)
			if type(characterId) ~= "string" or not Characters.get(characterId) then
				error(`キャラクター ID {tostring(characterId)} は定義表に無い`, 0)
			end
			local model = Appearance.createModel(characterId)
			if not Ground.placeCharacter(model, DebugCommand.toNumber(x, "x"), DebugCommand.toNumber(z, "z")) then
				model:Destroy()
				return "地面が見つからず出せなかった"
			end
			local folder = workspace:FindFirstChild("Npcs") or Instance.new("Folder")
			folder.Name = "Npcs"
			folder.Parent = workspace
			model.Parent = folder
			return `{characterId} を出した`
		end
	)

	-- いなくなったプレイヤーの攻撃トークンを返す
	Players.PlayerRemoving:Connect(function(player)
		KogekiToken.removePlayer(tokens, keyOf(player))
		lastCandidates[keyOf(player)] = nil
	end)

	task.spawn(function()
		while true do
			task.wait(Config.EnemyAI.AITickInterval)
			think(os.clock())
		end
	end)

	-- 歩いて奈落へ落ちた体を、考える間隔ごとに見つける（1回の失敗で止まらないよう、失敗は警告にする）
	task.spawn(function()
		while true do
			task.wait(Config.EnemyAI.AITickInterval)
			local ok, err = pcall(sweepFallen)
			if not ok then
				warn(`EnemyService: 奈落に落ちた体を片付けられなかった: {err}`)
			end
		end
	end)

	-- 下忍の体の待機と移動のモーションを、間隔ごとに体の速さで選び直す（1回の失敗で止まらないよう、失敗は警告にする）
	task.spawn(function()
		while true do
			task.wait(Config.GeninMotion.Interval)
			local ok, err = pcall(updateLocomotion, os.clock())
			if not ok then
				warn(`EnemyService: 下忍の待機と移動のモーションを選べなかった: {err}`)
			end
		end
	end)

	-- 骨の体の下忍の歩きの速さを、物理を進める前に毎フレーム寄せる（#142）
	RunService.PreSimulation:Connect(yoseIdo)
end

return EnemyService
