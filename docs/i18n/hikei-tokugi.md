# 秘計と特技の文言

秘計の名前と説明、系統と熟練度、特技と能力値の名前と、それを出す出撃前の秘計と特技の欄・特技ツリーの窓の文。
秘計の知らせと戦場の札は [hud.md](hud.md) にある。
出典の行は `210076b` の時点のもの。
列と状態の意味は [README](README.md) にある。
#242 から、出撃前の画面は全画面の配置の 1 つだけになり、前の右寄せのパネルの秘計の欄（`HikeiSection.luau`）はコードから消した。秘計の欄は `MakiNinkei.luau`（#603 から。前は `ZenmenHikei.luau`）で、欄の案内（何枚まで・戦闘中に使うボタン）・札の「N枚目」とボタンの表記・長い効果の説明は出さず、札には短い説明（`Hikei.tanbunOf`）と選んだ順の番号を出す。`HikeiSection.luau` を出典にした行は消す前の時点のままで、照合はしていない。
`bda9337c`（#150・#151 の PM判断 2026-11-16）から、成長要素（特技ツリー・巻物・熟練度・秘計の習得条件）を通常の遊び方から外したので、系統の見出しの `Keito.Title`・`Keito.ProgressAll`・`Keito.ProgressNext`、特技の欄と特技ツリーの窓（`TokugiWindow.*`）の行 は画面に出ない（行と訳は残す。コードに文が残っているものもある）。
秘計の記録の読み込み中と読めなかったときの文（`Selection.Hikei.Loading`・`Selection.Hikei.LoadFailed`）の2行は、文が `HikeiSection.luau` から消えているので、PM判断（2026-11-18 13:48）で表から外した（README の「消した文言」）。

## 秘計の名前と効果の説明

名前は、出撃前の秘計の欄・HUD の秘計の枚・タッチの秘計のボタン・秘計の知らせ・リザルトに出す。
`ead10a9`（#182）から、兵糧庫の名前の文は、兵糧庫にした拠点の固定札の状態の札にも出る（hud.md の `KoteiFuda.Jotai.Hyoroko`。状態の名前として訳せるように Key は分けた）。
`e8ffeeb`（#119）から `31b71bc`（#119）の前までは、ミニマップの詳細の拠点の段の札にも出た（hud.md から消した `Minimap.Shosai.Fuda.Kyoten.Hyoroko`。同じく Key は分けていた）。
説明は出撃前の秘計の欄の札に出す。
#182 の `8688a48`（PM判断 2026-10-22 15:37）から、自分の秘計を使ったときの墨帯のカットインに、名前（76px の太字。縮めず、末尾も切らない）と系統の札（下の「系統と熟練度」の `Keito.*.Name`）と説明（1行）も出す（hud.md の「墨帯のカットイン」）。
墨帯の名前の段は、英語で一番長い Demon Form と Valor の札で約581px（見本のピクセル）で、帯に入る見込みである（帯を短くするタッチの配置の 30 通りでは、Demon Form・Blast Trap・Great Fire の段が帯の右端を少し越える。推定）。
墨帯の説明は、`8688a48` から `4b32085` の前までは、出撃前の秘計の欄と同じ説明の文（下の表の `Hikei.*.Description`）で、英語も日本語も8つとも、どこかの画面で末尾が切れる見込みだった（前の見積もりは各行の備考と README の「出る場面が変わった文言」）。
#182 の `4b32085`（PM判断 2026-10-22 17:45 の次作業の1つ目）から、墨帯の説明は、効果と対象が分かる演出専用の短い一文（下の表の `Hikei.*.Tanbun`。`Hikei.tanbunOf`）になった。
説明の8行（`Hikei.*.Description`）は出撃前の秘計の欄だけの文に戻ったので、墨帯の見積もりと印を短い一文の8行に移した。
短い一文は1行で、17px の太字から画面で 12px まで縮め、それでも入らなければ末尾を切るので、備考に PC の窓（4368 通り）とタッチの配置（8177 通り）で末尾が切れる見込みの数を書いた（推定。README の見積もりの決まり。日本語は Studio に近い見積もりと、`a889db1` の検査と同じ描画に合わせた見積もりの数も添えた）。
日本語は8つとも PC の窓では切れず、README の決まり（全角を文字の大きさの1倍）では狭いタッチの配置の 1〜272 通りで切れる見込みだが、Studio に近い見積もり（全角 0.72 倍・半角 0.55 倍）では兵糧庫の4通りだけ、描画に合わせた見積もり（`a889db1`。全角 0.75 倍・半角 0.55 倍）では兵糧庫の 12 通り（560×240 など一番狭い画面）だけが切れる（`4b32085` の 0.65 倍の見積もりは、元にした #136 の幅が倍率 0.921 を2回掛けた値だったので `a889db1` で直した。Studio でも 560×240 で 12px に描くと兵糧庫が 242px になり、欄 236px を超えた。#182 の 22時台の報告）。
英語の訳案は8つとも、タッチの配置の 31〜878 通り（大喝は PC の窓の 192 通りも。落石は `80a30e3` で訳案を直す前は PC の窓の 96 通りも）で切れる見込みで、30字台の短い訳ならどの画面にも入る見込みである（README の「対処案」）。
短い一文の8行は、README の決まりで英語も日本語も推定超過にした（日本語は狭いタッチの配置だけ。README の「はみ出しの推定と対処案」）。
#144 の `7b7b281`（PM判断 2026-11-12）から、短い一文が読める下限の大きさでも1行に入らない画面では、末尾を切らずに折り返して帯を伸ばす（どの置き方でも入らないときだけ末尾を切る。hud.md の「墨帯のカットイン」）。備考の「末尾が切れる」画面の数は `7b7b281` の前の決まりの見積もりで、折り返しでは数え直していない（印は残した。README の「決めること」）。
#182 の `f842cd1`（PM判断 2026-10-22 18:47）から、伏兵の実際の奇襲と爆破罠の実際の爆発の帯では、名前（`Hikei.Fukuhei.Name`・`Hikei.Bakuhawana.Name`）を系統の札の代わりの札（13px の太字）に出し、大きい文字と説明は実発火の文にする（hud.md の「墨帯のカットイン」の `HikeiHakka.*`）。
`{seconds}` は `Config.luau` の Hikei 節の Duration の秒数である。
コードは説明と短い一文の中の `{秒}` を置き換えている（`Hikei.describe`・`Hikei.tanbunOf`）。
短い一文の `{rate}`（コードの `{割合}`）は、`Config.luau` の Bakuhawana 節の Rate を `Hikei.wariaiMojiOf` で書いた割合（今は 1/3 で「3分の1」。下の表の `Hikei.Wariai.Bunno`）である。
`4b32085` で足した9行の出典は、`d53c771` の時点の行である（`Hikei.luau` は `4b32085` と同じ行。帯の文にする `Sumiobi.luau` は `d53c771` で1行ずれた）。
HUD の秘計の枚とタッチの秘計のボタンは、名前を枠の幅に合わせて縮めない。
`624e5ac`（#182 #178）で、タッチの秘計のボタンの内側の左右の余白を 6px から 8px にしたので、名前の欄は 128px から 124px に狭まった（ボタンの大きさ 140×96px と 32px の文字は変わらない）。
英語の名前の見積もりは変わらず、`Hikei.Daikatsu.Name` はぎりぎりから推定超過になった（README の「はみ出しの推定と対処案」）。
`8386c6d`（#182 の PM判断 2026-10-21 20:52）で、HUD の秘計の枚（112×58px）の名前を 24px から 18px の太字にし、切るボタンの表記を小さいキーの札（14px）にして名前の隣に置いた（並びは `HikeiMai.luau`）。
キーの札と名前が1行に入る表記（キーボードの 1・2・3）は左にキーの札・右に名前で、名前の欄は 66px である。
入らない表記（ゲームパッドの十字キー左など）は、キーの札を上の段・名前を下の段に置き、名前の欄は 96px である。
並びは名前の幅の見積もり（`BattleStatus.textWidth`）で選ぶので、英語の名前は Taunt のほかは1行の欄に入らず、2段（96px）になる見込みである。
HUD の英語の見積もりは、前の 24px の見積もりを 18/24 倍して 96px の欄と比べた（日本語は3字で約54px で、キーボードでも1行の欄に入る）。
HUD の枚で欄を超える見込みは大火計・爆破罠・鬼神化の3つになり、落石・兵糧庫・大喝は HUD では収まる見込みになった。
タッチの秘計のボタン（124px・32px）は変わらないので、6つの名前の推定超過の印は変わらない。
`887fc28`（#114）で、落石の説明を直した（README の「直した文言」）。
`80a30e3`（#114 #162）で、落石の短い一文の「兵站線」を「兵站」に直した（README の「直した文言」）。
`86f8b64`（#113 の PM判断 2026-10-24）で伏兵の期限を撤廃し、伏兵の説明と短い一文から期限の `{seconds}` を外した（README の「直した文言」。`Config.luau` の Hikei 節の Duration にも伏兵は無い）。
#119 の `3d84eac`（PM判断 2026-10-31。本人がタブレットで、左上の秘計の枚が大きく戦場を覆うと報告した）から、タブレットのタッチの秘計の枚は、実際の画面のピクセルの 88×56px の小さい枚になり（倍率が 88/140（約0.629）以下の画面は今までの枚）、名前は 20px の太字で、左右の余白 8px を除いた 72px の欄に出す（README の「はみ出しの推定と対処案」）。
#119 の `f07b25e`（PM判断 2026-10-31 17:45）から、キーボードをつないだタブレットなども、タッチで遊んで操作ボタンを出す間は同じ小さい枚になる（欄と見積もりは同じ）。
日本語の名前は3字で 60px で、欄に収まる。
英語の名前は、タッチの秘計のボタンの見積もりを 20/32 倍すると、前から推定超過の6つが約81〜120px で 72px の欄を超える。
Ambush は前に見積もりが無かったので README の決まりで数え、20px の太字で約80px（タッチの秘計のボタンの 32px でも約127px で、124px の欄を超える）になり、`Hikei.Fukuhei.Name` に推定超過の印を付けた。
Taunt は約60px（欄の約84%）で、印を付けていない。

| ID（仮） | 画面 | 日本語 | 英訳案 | 差込変数 | 出典 | 状態 | 備考 |
|---|---|---|---|---|---|---|---|
| `Hikei.Fukuhei.Name` | 秘計の名前 | 伏兵 | Ambush | なし | `src/shared/Hikei.luau:79` | 訳案 | 推定超過（`3d84eac` からのタブレットの小さい枚の名前の欄 72px・20px の太字で、英語は約80px。タッチの秘計のボタン 124px・32px でも約127px で約3px 超える（`3d84eac` の照らし直しで README の決まりで数えた。前は見積もりが無かった）。HUD の秘計の枚は2段の名前の欄 96px・18px で約72px で収まる見込み）、`f842cd1` から、伏兵の実際の奇襲の墨帯の札（13px の太字で縮めない）にも出す（hud.md の `HikeiHakka.Mei.Kishu`。段の見積もりはその行） |
| `Hikei.Fukuhei.Description` | 出撃前の秘計の欄の札の説明（`8688a48` から `4b32085` の前までは墨帯のカットインの説明にも） | 足元に味方の部隊を潜ませ、近づいた敵の部隊を奇襲して士気を下げる | Hide an allied unit at your feet. It ambushes enemy units that approach and lowers their morale | なし | `src/shared/Hikei.luau:97`（`86f8b64` の時点。前は `210076b` の80行） | 訳案 | 推定超過（説明の枠 約192×50px・14px で3行まで、英語は4〜5行。`86f8b64` の前の104字は5行）、`4b32085` から墨帯には出さない（墨帯は `Hikei.Fukuhei.Tanbun`。`8688a48` から `4b32085` の前までの墨帯では、英語は PC の窓の 1111 通り・タッチの配置の 2326 通り、日本語は PC の窓の 96 通り・タッチの配置の 772 通りで末尾が切れる見込みだった。この墨帯の数は、期限の秒を入れた前の文の見積もり）。#113 の PM判断 2026-10-24（伏兵の待機の期限の撤廃）の `86f8b64` で日本語と訳案から `{seconds}` を外した（README の「直した文言」。英語は104字から95字、日本語は36字から32字で3行に入る）、短い訳の Hide allies at your feet. They ambush enemy units and lower morale は3行に入る見込み（README の「対処案」） |
| `Hikei.Fukuhei.Tanbun` | 自分の秘計の墨帯のカットインの説明（1行。`4b32085`） | 足元に部隊を潜ませ、近づく敵を奇襲する | Hide a unit at your feet to ambush approaching enemies | なし | `src/shared/Hikei.luau:98`（`86f8b64` の時点。`d53c771` から `a320a09` までは95行。帯の文にするのは `src/shared/Sumiobi.luau:582`、出すのは `src/client/SumiobiHyoji.luau:614`） | 訳案 | `4b32085` で足した、帯の1行に入る短い文として選択画面の説明（`Hikei.Fukuhei.Description`）と別に持つ、推定超過（墨帯の説明は 17px の太字から画面で 12px まで縮め、入らなければ末尾を切る。英語は 54字で、1280×720 は 17px で入る（約76%）が、タッチの配置の 373 通りで切れ、667×375 は約120%。日本語は 19字で、タッチの配置の3通り（740×470・760×470・760×480）で切れる見込み（Studio に近い見積もりと描画に合わせた見積もりでは切れない）。`86f8b64` の前は、英語は 63字（120 を入れて）でタッチの配置の 648 通り・667×375 は約140%、日本語は 23字でタッチの配置の 37 通りだった）、奇襲は説明の英訳案と同じ ambush、短い訳は Hide a unit to ambush foes（26字。どの画面にも入る見込み。README の「対処案」）。#113 の PM判断 2026-10-24（伏兵の待機の期限の撤廃）の `86f8b64` で日本語と訳案から `{seconds}` を外した（README の「直した文言」） |
| `Hikei.Rakuseki.Name` | 秘計の名前 | 落石 | Rockfall | なし | `src/shared/Hikei.luau:87` | 訳案 | 推定超過（タッチの秘計のボタン 124px・32px で英語は約134px。HUD の秘計の枚は `8386c6d` から2段の名前の欄 96px・18px で約76px で収まる見込み。前の 96px・24px では約101px で超えた。`3d84eac` からのタブレットの小さい枚は名前の欄 72px・20px の太字で約84px（ボタンの見積もりの 20/32 倍）） |
| `Hikei.Rakuseki.Description` | 出撃前の秘計の欄の札の説明（`8688a48` から `4b32085` の前までは墨帯のカットインの説明にも） | 落石地点の道を岩で塞ぎ、戦いの終わりまで敵の兵站線を切る（一本道は{seconds}秒） | Block the road at a Rockfall point with rocks, cutting the enemy supply line until the battle ends ({seconds}s on the only road) | `{seconds}` 試合の終わりまで残さない岩の効果時間（90。一本道など） | `src/shared/Hikei.luau:98`（`ed76ce1` の時点） | 訳案 | `887fc28`（#114 の PM判断 2026-10-21 22:25）で直した（README の「直した文言」）、落石地点は glossary.md の Rockfall point、一本道（塞ぐと区間の両端がほかの道でつながらない道）は the only road にした、推定超過（説明の枠 約192×50px・14px で3行まで、英語は5行、日本語は約507px で3行ちょうど）、`4b32085` から墨帯には出さない（墨帯は `Hikei.Rakuseki.Tanbun`。前の墨帯では、英語は 1280×720 でも 12px で末尾が切れ、日本語もタッチの配置の 877 通りで末尾の「（一本道は{seconds}秒）」が切れる見込みだった）、#162 の PM判断（2026-10-24 17:45）で落石地点の名札の2行目（hud.md の `Label.Rakuseki.Detail`）の英語を道を塞ぐ語を省いた Cuts enemy supply にし、道を塞ぐ説明はこの説明の側に残すことにした（README の「判断の記録」） |
| `Hikei.Rakuseki.Tanbun` | 自分の秘計の墨帯のカットインの説明（1行。`4b32085`） | 道を塞ぎ、敵の兵站を切る（一本道は{seconds}秒） | Block the road and cut enemy supply ({seconds}s on the only road) | `{seconds}` 試合の終わりまで残さない岩の効果時間（90。一本道など） | `src/shared/Hikei.luau:105`（`80a30e3` の時点。帯の文にするのは `src/shared/Sumiobi.luau:599`、出すのは `src/client/SumiobiHyoji.luau:616`） | 訳案 | `4b32085` で足した、帯の1行に入る短い文として選択画面の説明（`Hikei.Rakuseki.Description`）と別に持つ、`80a30e3`（#114 #162 の PM判断 2026-10-24 15:45）で「道を塞ぎ、敵の兵站線を切る（一本道は{seconds}秒）」から直した（名札の2行目の hud.md の `Label.Rakuseki.Detail` と同じ「道を塞ぎ、敵の兵站を切る」を基準にした。README の「直した文言」）、英訳案も the enemy supply line を、短い訳と同じ enemy supply にした（兵站は glossary.md の兵站線の supply）、推定超過（墨帯の説明は 17px の太字から画面で 12px まで縮め、入らなければ末尾を切る。英語は 58字で、1280×720 は 17px で入る（約82%）が、タッチの配置の 503 通りで切れ、667×375 は約130%（PC の窓では切れない）。日本語は 21字で、タッチの配置の 12 通りで切れる見込み（Studio に近い見積もりと描画に合わせた見積もりでは切れない）。`80a30e3` の前は、英語は 67字で PC の窓の 96 通りとタッチの配置の 772 通り、日本語は 22字でタッチの配置の 26 通りで切れる見込みだった）、末尾の一本道の秒数を残す形（`4b32085` の狙い。日本語は前の説明の末尾が切れる見込みだった）、一本道は説明と同じ the only road、短い訳は Cut enemy supply (only road: {seconds}s)（秒数を残してどの画面にも入る見込み） |
| `Hikei.Daikakei.Name` | 秘計の名前 | 大火計 | Great Fire | なし | `src/shared/Hikei.luau:95` | 訳案 | 推定超過（HUD の秘計の枚は `8386c6d` から2段の名前の欄 96px・18px で約99px（前の 96px・24px では約132px）、タッチの秘計のボタン 124px・32px で約175px、`3d84eac` からのタブレットの小さい枚の名前の欄 72px・20px の太字で約109px） |
| `Hikei.Daikakei.Description` | 出撃前の秘計の欄の札の説明（`8688a48` から `4b32085` の前までは墨帯のカットインの説明にも） | 決められた地域にいる敵へ、まとめて大ダメージを与える | Deal heavy damage to all enemies in a set area | なし | `src/shared/Hikei.luau:96` | 訳案 | 出撃前の秘計の欄では収まるので印なし、`4b32085` から墨帯には出さない（墨帯は `Hikei.Daikakei.Tanbun`。`8688a48` から `4b32085` の前までは、墨帯のタッチの配置で英語は 129 通り・日本語は 217 通りで末尾が切れる見込みで、墨帯だけの推定超過にしていた） |
| `Hikei.Daikakei.Tanbun` | 自分の秘計の墨帯のカットインの説明（1行。`4b32085`） | 大火計地域の敵にまとめて大ダメージを与える | Deal heavy damage to all enemies in the Great Fire area | なし | `src/shared/Hikei.luau:113`（`d53c771` の時点。帯の文にするのは `src/shared/Sumiobi.luau:582`、出すのは `src/client/SumiobiHyoji.luau:614`） | 訳案 | `4b32085` で足した、帯の1行に入る短い文として選択画面の説明（`Hikei.Daikakei.Description`）と別に持つ、推定超過（墨帯の説明は 17px の太字から画面で 12px まで縮め、入らなければ末尾を切る。英語は 55字で、タッチの配置の 382 通りで切れる。日本語は 21字で、タッチの配置の 21 通りで切れる見込み（Studio に近い見積もりでは切れない））、大火計地域は glossary.md の Great Fire area（文の中）、短い訳は Heavy damage in Great Fire area（どの画面にも入る見込み） |
| `Hikei.Hyoroko.Name` | 秘計の名前 | 兵糧庫 | Granary | なし | `src/shared/Hikei.luau:103` | 訳案 | 推定超過（タッチの秘計のボタン 124px・32px で英語は約134px。HUD の秘計の枚は `8386c6d` から2段の名前の欄 96px・18px で約75px で収まる見込み。前の 96px・24px では約100px で超えた。`3d84eac` からのタブレットの小さい枚は名前の欄 72px・20px の太字で約84px（ボタンの見積もりの 20/32 倍）） |
| `Hikei.Hyoroko.Description` | 出撃前の秘計の欄の札の説明（`8688a48` から `4b32085` の前までは墨帯のカットインの説明にも） | 中にいる味方の拠点を改築する。兵站線が切れても孤立しない | Rebuild the allied base you're in. It won't be isolated even if its supply line is cut | なし | `src/shared/Hikei.luau:104` | 訳案 | 推定超過（説明の枠 約192×50px・14px で3行まで、英語は4行）、`4b32085` から墨帯には出さない（墨帯は `Hikei.Hyoroko.Tanbun`。前の墨帯では、英語は PC の窓の 523 通り・タッチの配置の 1345 通り、日本語はタッチの配置の 331 通りで末尾が切れる見込みだった） |
| `Hikei.Hyoroko.Tanbun` | 自分の秘計の墨帯のカットインの説明（1行。`4b32085`） | 味方の通常拠点を、兵站が切れても孤立しない兵糧庫にする | Turn a regular allied base into a Granary that can't be isolated | なし | `src/shared/Hikei.luau:123`（`d53c771` の時点。帯の文にするのは `src/shared/Sumiobi.luau:582`、出すのは `src/client/SumiobiHyoji.luau:614`） | 訳案 | `4b32085` で足した、帯の1行に入る短い文として選択画面の説明（`Hikei.Hyoroko.Description`）と別に持つ、推定超過（墨帯の説明は 17px の太字から画面で 12px まで縮め、入らなければ末尾を切る。英語は 64字で、タッチの配置の 594 通りで切れる。日本語は 27字で一番長く、タッチの配置の 272 通り（667×375 でも約114%）で切れる見込み（Studio に近い見積もりでは 560×250 などの4通り、`a889db1` の描画に合わせた見積もりでは 560×240 などの 12 通り。Studio でも 560×240 で欄を超えた））、`4b32085` で #136 の PM判断（2026-10-22 18:39）の「味方の通常拠点を、兵站が切れても孤立しない兵糧庫にする」にした、通常拠点は本陣が対象の外と分かるよう regular にした、兵糧庫は秘計の名前の Granary、兵站が切れても孤立しないは can't be isolated にまとめた（孤立は glossary.md の Isolated）、短い訳は Make a regular base a Granary（どの画面にも入る見込み。孤立しない効果は名前と固定札の Granary の札で読ませる） |
| `Hikei.Bakuhawana.Name` | 秘計の名前 | 爆破罠 | Blast Trap | なし | `src/shared/Hikei.luau:111` | 訳案 | 推定超過（HUD の秘計の枚は `8386c6d` から2段の名前の欄 96px・18px で約99px（前の 96px・24px では約132px）、タッチの秘計のボタン 124px・32px で約175px、`3d84eac` からのタブレットの小さい枚の名前の欄 72px・20px の太字で約109px）、`f842cd1` から、爆破罠の実際の爆発の墨帯の札（13px の太字で縮めない）にも出す（hud.md の `HikeiHakka.Mei.Bakuhatsu`。段の見積もりはその行） |
| `Hikei.Bakuhawana.Description` | 出撃前の秘計の欄の札の説明（`8688a48` から `4b32085` の前までは墨帯のカットインの説明にも） | 中にいる味方の拠点に仕掛ける。耐久が3分の1まで減ると爆発し、拠点内の敵を吹き飛ばす | Set a trap in the allied base you're in. When its durability falls to 1/3, it explodes and blasts away enemies inside | なし | `src/shared/Hikei.luau:112` | 訳案 | 推定超過（説明の枠 約192×50px・14px で3行まで、英語は5行、日本語でも4行）、`4b32085` から墨帯には出さない（墨帯は `Hikei.Bakuhawana.Tanbun`。前の墨帯では、英語は 1280×720 でも 12px で末尾が切れ、日本語もタッチの配置の 1277 通りで末尾が切れる見込みだった）、説明の「3分の1」は `4b32085` からも文の直書きのまま（短い一文の割合は `Config.luau` の値から書く） |
| `Hikei.Bakuhawana.Tanbun` | 自分の秘計の墨帯のカットインの説明（1行。`4b32085`） | 耐久が{rate}で爆発し、拠点内の敵を吹き飛ばす | Explodes at {rate} durability, blasting away enemies in the base | `{rate}` 爆発する耐久の割合（`Config.luau` の Bakuhawana 節の Rate を `Hikei.wariaiMojiOf` で書く。今は「3分の1」、英語は 1/3。`Hikei.Wariai.Bunno`） | `src/shared/Hikei.luau:132`（`d53c771` の時点。帯の文にするのは `src/shared/Sumiobi.luau:582`、出すのは `src/client/SumiobiHyoji.luau:614`） | 訳案 | `4b32085` で足した、帯の1行に入る短い文として選択画面の説明（`Hikei.Bakuhawana.Description`）と別に持つ、推定超過（墨帯の説明は 17px の太字から画面で 12px まで縮め、入らなければ末尾を切る。英語は 61字で、タッチの配置の 582 通りで切れる。日本語は 23字で、タッチの配置の 45 通りで切れる見込み（Studio に近い見積もりでは切れない））、主語の爆破罠は名前の段の秘計の名前で読める、耐久は glossary.md の Durability、吹き飛ばすは説明の英訳案と同じ blast away、短い訳は Blasts enemies at {rate} durability（どの画面にも入る見込み） |
| `Hikei.Chohatsu.Name` | 秘計の名前 | 挑発 | Taunt | なし | `src/shared/Hikei.luau:119` | 訳案 | 印なし（`3d84eac` からのタブレットの小さい枚の名前の欄 72px・20px の太字で英語は約60px（約84%）、タッチの秘計のボタン 124px・32px で約96px（約78%）で、どちらも9割に届かない。推定） |
| `Hikei.Chohatsu.Description` | 出撃前の秘計の欄の札の説明（`8688a48` から `4b32085` の前までは墨帯のカットインの説明にも） | 近くの敵の上忍を、{seconds}秒自分のところへ誘い出す | Lure a nearby enemy Jonin to you for {seconds}s | `{seconds}` 効果時間（15） | `src/shared/Hikei.luau:120` | 訳案 | 用語 上忍、出撃前の秘計の欄では収まるので印なし、`4b32085` から墨帯には出さない（墨帯は `Hikei.Chohatsu.Tanbun`。前の墨帯では、狭いタッチの配置で英語は 31 通り・日本語は 45 通りで末尾が切れる見込みで、墨帯の狭いタッチの画面だけの推定超過にしていた） |
| `Hikei.Chohatsu.Tanbun` | 自分の秘計の墨帯のカットインの説明（1行。`4b32085`） | 近くの敵の上忍を、{seconds}秒自分へ誘い出す | Lure a nearby enemy Jonin to you for {seconds}s | `{seconds}` 効果時間（15） | `src/shared/Hikei.luau:141`（`d53c771` の時点。帯の文にするのは `src/shared/Sumiobi.luau:582`、出すのは `src/client/SumiobiHyoji.luau:614`） | 訳案 | `4b32085` で足した、帯の1行に入る短い文として選択画面の説明（`Hikei.Chohatsu.Description`）と別に持つ、推定超過（墨帯の説明は 17px の太字から画面で 12px まで縮め、入らなければ末尾を切る。英語は 40字で、タッチの配置の 31 通りで切れる。日本語は 19字で、タッチの配置の1通りで切れる見込み（Studio に近い見積もりでは切れない））、用語 上忍、日本語は説明の「自分のところへ」を「自分へ」に縮めただけなので、英訳案は説明（`Hikei.Chohatsu.Description`）と同じ文にした、短い訳は Lure a nearby enemy Jonin for {seconds}s（to you を省く。どの画面にも入る見込み） |
| `Hikei.Kishinka.Name` | 秘計の名前 | 鬼神化 | Demon Form | なし | `src/shared/Hikei.luau:127` | 訳案 | 推定超過（HUD の秘計の枚は `8386c6d` から2段の名前の欄 96px・18px で約108px（前の 96px・24px では約144px）、タッチの秘計のボタン 124px・32px で約192px、`3d84eac` からのタブレットの小さい枚の名前の欄 72px・20px の太字で約120px） |
| `Hikei.Kishinka.Description` | 出撃前の秘計の欄の札の説明（`8688a48` から `4b32085` の前までは墨帯のカットインの説明にも） | {seconds}秒、自分の攻撃と防御が上がり、のけぞらなくなる | For {seconds}s, your Attack and Defense rise and you stop flinching | `{seconds}` 効果時間（60） | `src/shared/Hikei.luau:128` | 訳案 | ぎりぎり（推定。説明の枠 約192×50px・14px で3行まで、英語は3行ちょうど。`8688a48` の前と同じ）、`4b32085` から墨帯には出さない（墨帯は `Hikei.Kishinka.Tanbun`。`8688a48` から `4b32085` の前までは、墨帯のタッチの配置で英語は 558 通り・日本語は 129 通りで末尾が切れる見込みで、推定超過にしていた） |
| `Hikei.Kishinka.Tanbun` | 自分の秘計の墨帯のカットインの説明（1行。`4b32085`） | {seconds}秒、攻撃と防御が上がり、のけぞらない | For {seconds}s, Attack and Defense rise and you won't flinch | `{seconds}` 効果時間（60） | `src/shared/Hikei.luau:150`（`d53c771` の時点。帯の文にするのは `src/shared/Sumiobi.luau:582`、出すのは `src/client/SumiobiHyoji.luau:614`） | 訳案 | `4b32085` で足した、帯の1行に入る短い文として選択画面の説明（`Hikei.Kishinka.Description`）と別に持つ、推定超過（墨帯の説明は 17px の太字から画面で 12px まで縮め、入らなければ末尾を切る。英語は 53字で、タッチの配置の 323 通りで切れる。日本語は 20字で、タッチの配置の3通りで切れる見込み（Studio に近い見積もりでは切れない））、攻撃と防御は能力値の名前なので大文字、短い訳は {seconds}s: Attack/Defense up, no flinch（どの画面にも入る見込み） |
| `Hikei.Daikatsu.Name` | 秘計の名前 | 大喝 | War Cry | なし | `src/shared/Hikei.luau:135` | 訳案 | 推定超過（タッチの秘計のボタン 124px・32px で英語は約129px で、`624e5ac` で欄が 128px から狭まり、約5px 超える（前はぎりぎり）。HUD の秘計の枚は `8386c6d` から2段の名前の欄 96px・18px で約72px で収まる見込み（前の 96px・24px では約96px でぎりぎり）。`3d84eac` からのタブレットの小さい枚は名前の欄 72px・20px の太字で約81px（ボタンの見積もりの 20/32 倍）） |
| `Hikei.Daikatsu.Description` | 出撃前の秘計の欄の札の説明（`8688a48` から `4b32085` の前までは墨帯のカットインの説明にも） | 敵の強化の秘計を打ち消し、周りの敵を{seconds}秒動揺させる | Cancel enemy enhancement stratagems and leave nearby enemies Shaken for {seconds}s | `{seconds}` 効果時間（30） | `src/shared/Hikei.luau:136` | 訳案 | 用語 秘計・強化の秘計、推定超過（説明の枠 約192×50px・14px で3行まで、英語は4行（enhancement にしても4行））、`4b32085` から墨帯には出さない（墨帯は `Hikei.Daikatsu.Tanbun`。前の墨帯では、英語は PC の窓の 524 通り・タッチの配置の 1352 通り、日本語はタッチの配置の 177 通りで末尾が切れる見込みだった） |
| `Hikei.Daikatsu.Tanbun` | 自分の秘計の墨帯のカットインの説明（1行。`4b32085`） | 周りの敵の強化を打ち消し、{seconds}秒動揺させる | Cancel nearby enemies' enhancements and leave them Shaken for {seconds}s | `{seconds}` 効果時間（30） | `src/shared/Hikei.luau:159`（`d53c771` の時点。帯の文にするのは `src/shared/Sumiobi.luau:582`、出すのは `src/client/SumiobiHyoji.luau:614`） | 訳案 | `4b32085` で足した、帯の1行に入る短い文として選択画面の説明（`Hikei.Daikatsu.Description`）と別に持つ、推定超過（墨帯の説明は 17px の太字から画面で 12px まで縮め、入らなければ末尾を切る。英語は 65字で、1280×720 は 17px で入る（約96%）が、PC の窓の 192 通りとタッチの配置の 878 通りで切れる。日本語は 21字で、タッチの配置の 12 通りで切れる見込み（Studio に近い見積もりでは切れない））、強化は glossary.md の強化の秘計の enhancement（バフは Avoid）、動揺は状態の名前の Shaken、短い訳は Nullify enhancements, Shaken {seconds}s（どの画面にも入る見込み） |
| `Hikei.Zengunhokyu.Name` | 秘計の名前 | 全軍補給 | Resupply | なし | `src/shared/Hikei.luau`（#524） | 訳案 | 4字。英語は Army Resupply が HUD の枚（幅 112・字 18）からはみ出したので短くした（#524 の PM判断 2026-12-12 07:10） |
| `Hikei.Zengunhokyu.Description` | 出撃前の秘計の欄の札の説明 | 味方の将と出撃メンバー全員の体力を、最大体力の{rate}回復する | Restore {rate} of max HP to allied Jonin, Commanders, and all deployed members | `{rate}` 戻す割合（Zengunhokyu 節の Rate。0.3 で 30%） | `src/shared/Hikei.luau`（#524） | 訳案 | 用語 上忍 Jonin・首領 Commander・体力 HP。未見積もり |
| `Hikei.Zengunhokyu.Tanbun` | 自分の秘計の墨帯のカットインの説明（1行）と出撃前の札 | 味方の将とメンバーの体力を{rate}回復する | All allies recover {rate} of max HP | `{rate}` 戻す割合（30%） | `src/shared/Hikei.luau`（#524） | 訳案 | 未見積もり |
| `Hikei.Wariai.Bunno` | 短い一文の `{rate}`（1 を2以上の整数で割った割合） | {n}分の1 | 1/{n} | `{n}` 割合の逆数（今は爆破罠の 3） | `src/shared/Hikei.luau:185`（`d53c771` の時点。`Hikei.wariaiMojiOf`） | 訳案 | `4b32085` で足した、今は爆破罠の短い一文（`Hikei.Bakuhawana.Tanbun`）だけに入る、英語は説明の英訳案（`Hikei.Bakuhawana.Description` の 1/3）と同じ分数の形、整数分の1でない割合は百分率の「{p}%」で、数と記号だけなので表に入れていない（README の「範囲」の数と時間） |

## 系統と熟練度

系統の名前と、熟練度を上げる戦い方の名前（`Jukurendo.luau`）。
出撃前の秘計の欄の系統の見出しと、リザルトの熟練度の行に出す。
#182 の `8688a48` から、系統の名前（`Keito.*.Name`）は、墨帯のカットインの秘計の名前の右の札（13px の太字、札の幅は測った文の幅と左右の 7px）にも出す（hud.md の「墨帯のカットイン」。縮めず、末尾も切らない）。
札に出すのは秘計の系統で、伏兵・兵糧庫・爆破罠は堅牢、落石・大火計・全軍補給は知略、挑発・鬼神化・大喝は武勇である（`Jukurendo.keitoOf`）。
見出しは左の系統（約194px）と右の熟練度（約238px）に分け、どちらも収まらなければ末尾を切る。

| ID（仮） | 画面 | 日本語 | 英訳案 | 差込変数 | 出典 | 状態 | 備考 |
|---|---|---|---|---|---|---|---|
| `Keito.Buyu.Name` | 系統の名前 | 武勇 | Valor | なし | `src/shared/Jukurendo.luau:71` | 訳案 | 用語 武勇、`8688a48` から墨帯のカットインの秘計の名前の右の札にも出す（13px の太字で縮めない。札は測った幅） |
| `Keito.Chiryaku.Name` | 系統の名前 | 知略 | Cunning | なし | `src/shared/Jukurendo.luau:72` | 訳案 | 用語 知略、`8688a48` から墨帯のカットインの秘計の名前の右の札にも出す（13px の太字で縮めない。札は測った幅） |
| `Keito.Kenro.Name` | 系統の名前 | 堅牢 | Fortitude | なし | `src/shared/Jukurendo.luau:73` | 訳案 | 用語 堅牢、`8688a48` から墨帯のカットインの秘計の名前の右の札にも出す（13px の太字で縮めない。札は測った幅） |
| `Keito.Buyu.Source` | 系統の見出しの括弧の中 | 撃破 | KOs | なし | `src/shared/Jukurendo.luau:78` | 訳案 | 用語 撃破 |
| `Keito.Chiryaku.Source` | 系統の見出しの括弧の中 | 拠点の制圧 | capturing bases | なし | `src/shared/Jukurendo.luau:79` | 訳案 |  |
| `Keito.Kenro.Source` | 系統の見出しの括弧の中 | 救援 | relief | なし | `src/shared/Jukurendo.luau:80` | 訳案 | 用語 救援、救援が要る味方の拠点の範囲の中で敵を倒すこと（glossary.md の「救援数の意味」） |
| `Keito.Buyu.Count` | リザルトの熟練度の行の括弧の中 | 撃破数 | KOs | なし | `src/shared/Jukurendo.luau:85` | 訳案 | 用語 撃破 |
| `Keito.Chiryaku.Count` | リザルトの熟練度の行の括弧の中 | 制圧数 | Captures | なし | `src/shared/Jukurendo.luau:86` | 訳案 |  |
| `Keito.Kenro.Count` | リザルトの熟練度の行の括弧の中 | 救援数 | Relief KOs | なし | `src/shared/Jukurendo.luau:87` | 訳案 | 用語 救援数、救った人数ではなく、救援中（救援が要る味方の拠点の範囲の中）に倒した敵の数 |
| `Keito.Title` | 系統の見出し（左） | {keito}（{source}で上がる） | {keito} (raised by {source}) | `{keito}` 系統の名前、`{source}` 熟練度を上げる戦い方（`Keito.*.Source`） | `src/shared/Jukurendo.luau:404` | 訳案 | 推定超過（約194px・14px で末尾を切る、英語は知略で約251px、堅牢で約194px） |
| `Keito.ProgressAll` | 系統の見出し（右、全部覚えた） | 熟練度 {jukurendo}　すべて覚えた | Mastery {jukurendo}  All learned | `{jukurendo}` その系統の熟練度 | `src/shared/Jukurendo.luau:412` | 訳案 | 用語 熟練度 |
| `Keito.ProgressNext` | 系統の見出し（右） | 熟練度 {jukurendo}　あと {remaining} で{hikei} | Mastery {jukurendo}  {remaining} more to {hikei} | `{jukurendo}` 熟練度、`{remaining}` 次に覚える秘計までの値、`{hikei}` 次に覚える秘計の名前 | `src/shared/Jukurendo.luau:416` | 訳案 | 用語 熟練度、推定超過（約238px・14px で末尾を切る、英語は約243px、見直すときの候補の Proficiency では約276px） |

## 出撃前の秘計の欄

`HikeiSection.luau` の文。
札は2枚を横に並べ、1枚の幅は約212px。
`3f05891`（#144 #131）から、タッチで遊んでいる間（`Ui.isTouchInput`。戦闘でタッチの操作ボタンを出す判断と同じで、Studio のテストプレイはタッチとみなさない）は、案内と本人が選んだ枚の札にボタン表記を添えない形（`Selection.Hikei.HintTouch`・`Selection.Hikei.BadgeMineTouch`）を出す。
戦闘ではタッチの操作ボタンの枚（名前だけで、番号やキーの札は無い）を押し、1〜3 のキーが無いためである（前はタッチでもキーボードの表記の形を出した）。
入力の種類で文の形が変わるので、イベントシーンのスキップ（hud.md の `Skip.Touch`・`Skip.WithKey`）と同じく、タッチの形を別の行にした（README の「足した文言」「出る場面が変わった文言」）。

| ID（仮） | 画面 | 日本語 | 英訳案 | 差込変数 | 出典 | 状態 | 備考 |
|---|---|---|---|---|---|---|---|
| `Selection.Hikei.Title` | 欄の見出し | 秘計 | Stratagems | なし | `src/client/Selection/HikeiSection.luau:182` | 訳案 | 用語 秘計 |
| `Selection.Hikei.Hint` | 欄の案内（キーボードとゲームパッド） | {max}枚まで。選んだ順に、戦闘中は {keys} で使う | Up to {max}. In battle, use them in the order picked with {keys} | `{max}` 持ち込みの上限（3）、`{keys}` 枚ごとのボタン表記を「・」でつないだもの（英語は「/」） | `src/client/Selection/HikeiSection.luau:63` | 訳案 | 推定超過（432px・14px で折り返さない、英語はキーボードで約407px、ゲームパッドで約606px、日本語もゲームパッドで約493px） |
| `Selection.Hikei.HintTouch` | 欄の案内（タッチ） | {max}枚まで | Up to {max} | `{max}` 持ち込みの上限（3） | `src/client/Selection/HikeiSection.luau:64` | 訳案 | `3f05891` で足した、キーボードとゲームパッドの `Selection.Hikei.Hint` の前半と同じ語なので、英訳案も同じ Up to {max} にした、英語は約48px・日本語は約50px で、432px・14px の9割に届かない（推定） |
| `Selection.Hikei.Fusoku.Nokori` | 欄の文（本人が 0 枚になるとき。覚えた秘計がほかのメンバーに渡る） | 覚えた秘計がほかのメンバーに渡り、秘計なしで出撃します。選び直すと調整できます | Your stratagems go to other members, so you deploy without one. Change picks to adjust | なし | `src/shared/Hikei.luau:326` | 訳案 | 用語 秘計、`97a6c55` で足し `7b8ec28` で文を直した（#97 の PM判断 2026-11-04 17:43）。折り返す欄 |
| `Selection.Hikei.Fusoku.Oboe` | 欄の文（本人が 0 枚になるとき。覚えた秘計が無い） | 覚えた秘計がないので、秘計なしで出撃します | You have no learned stratagems, so you deploy without one | なし | `src/shared/Hikei.luau:324` | 訳案 | 用語 秘計、`97a6c55` で足した。折り返す欄 |
| `Selection.Hikei.BadgeMine` | 札の右上（本人が選んだ。キーボードとゲームパッド） | {slot}枚目  {key} | Slot {slot}  {key} | `{slot}` 選んだ順の番号、`{key}` その枚を使うボタン表記（`Input.Label.*`） | `src/client/Selection/HikeiSection.luau:275`（`3f05891` の時点。タッチの形と同じ行） | 訳案 | 推定超過（札の右上 約127px・14px で名前の行に重ねる、ゲームパッドの英語は約129px で名前とも重なる） |
| `Selection.Hikei.BadgeMineTouch` | 札の右上（本人が選んだ。タッチ） | {slot}枚目 | Slot {slot} | `{slot}` 選んだ順の番号 | `src/client/Selection/HikeiSection.luau:275` | 訳案 | `3f05891` で足した、キーボードとゲームパッドの `Selection.Hikei.BadgeMine` からボタン表記を除いた形なので、英訳案も Slot {slot} にした（README の「英訳案の書き方」の `Slot 1`）、英語は 14px の太字で約42px・日本語は約39px で、札の右上の約127px の9割に届かない（推定） |
| `Selection.Hikei.PickedBy` | 札の右上（ほかの人が選んだ） | {owner} が選択 | Picked by {owner} | `{owner}` 選んだメンバーの名前（`Player.Name`） | `src/client/Selection/HikeiSection.luau:270` | 訳案 | 推定超過（約127px・14px、10字の名前で英語は約148px、20字なら日本語でも約202px） |

## 特技と能力値の名前

特技の名前は特技ツリーの窓の札と前提の文に、能力値の名前は札の効果の文に出す。
効果の文は `Tokugi.describe` が「能力値 +3%」の形に組む（足す値と掛ける値が両方あれば「、」でつなぐ）。
特技の名前の「壱・弐・参」は I・II・III にした。

| ID（仮） | 画面 | 日本語 | 英訳案 | 差込変数 | 出典 | 状態 | 備考 |
|---|---|---|---|---|---|---|---|
| `Tokugi.Goriki1.Name` | 特技の名前 | 剛力・壱 | Might I | なし | `src/shared/Tokugi.luau:70` | 訳案 |  |
| `Tokugi.Goriki2.Name` | 特技の名前 | 剛力・弐 | Might II | なし | `src/shared/Tokugi.luau:71` | 訳案 |  |
| `Tokugi.Goriki3.Name` | 特技の名前 | 剛力・参 | Might III | なし | `src/shared/Tokugi.luau:72` | 訳案 |  |
| `Tokugi.Ganken1.Name` | 特技の名前 | 頑健・壱 | Vigor I | なし | `src/shared/Tokugi.luau:73` | 訳案 |  |
| `Tokugi.Ganken2.Name` | 特技の名前 | 頑健・弐 | Vigor II | なし | `src/shared/Tokugi.luau:74` | 訳案 |  |
| `Tokugi.Teppeki1.Name` | 特技の名前 | 鉄壁・壱 | Iron Wall I | なし | `src/shared/Tokugi.luau:75` | 訳案 |  |
| `Tokugi.Kenkyaku1.Name` | 特技の名前 | 健脚・壱 | Swift Feet I | なし | `src/shared/Tokugi.luau:76` | 訳案 |  |
| `Tokugi.Hayawaza1.Name` | 特技の名前 | 早業・壱 | Quick Hands I | なし | `src/shared/Tokugi.luau:77` | 訳案 |  |
| `Tokugi.Hayawaza2.Name` | 特技の名前 | 早業・弐 | Quick Hands II | なし | `src/shared/Tokugi.luau:78` | 訳案 |  |
| `Tokugi.Gokui.Name` | 特技の名前 | 極意 | Pinnacle | なし | `src/shared/Tokugi.luau:79` | 訳案 |  |
| `Stat.MaxHealth.Name` | 能力値の名前 | 体力 | HP | なし | `src/shared/Stats.luau:24` | 訳案 |  |
| `Stat.Attack.Name` | 能力値の名前 | 攻撃 | Attack | なし | `src/shared/Stats.luau:25` | 訳案 |  |
| `Stat.Defense.Name` | 能力値の名前 | 防御 | Defense | なし | `src/shared/Stats.luau:26` | 訳案 |  |
| `Stat.WalkSpeed.Name` | 能力値の名前 | 移動速度 | Move Speed | なし | `src/shared/Stats.luau:27` | 訳案 |  |
| `Stat.AttackSpeed.Name` | 能力値の名前 | 攻撃の速さ | Attack Speed | なし | `src/shared/Stats.luau:28` | 訳案 |  |

## 出撃前の特技の欄

| ID（仮） | 画面 | 日本語 | 英訳案 | 差込変数 | 出典 | 状態 | 備考 |
|---|---|---|---|---|---|---|---|
| `Selection.Tokugi.Title` | 欄の見出し | 特技 | Skills | なし | `src/client/Selection/TokugiSection.luau:24` | 訳案 | 用語 特技 |
| `Selection.Tokugi.Open` | 特技ツリーを開くボタン | 特技ツリーを開く | Open Skill Tree | なし | `src/client/Selection/TokugiSection.luau:42` | 訳案 | 用語 特技 |
| `Selection.Tokugi.Summary` | 欄の案内 | {character}　使える巻物 {available} 本　覚えた特技 {learned}/{total} | {character}  Scrolls {available}  Skills {learned}/{total} | `{character}` 出しているキャラクターの名前、`{available}` 使える巻物の数、`{learned}` 覚えた特技の数、`{total}` ツリーの特技の数 | `src/client/Selection/TokugiSection.luau:59` | 訳案 | 用語 特技 |

## 特技ツリーの窓

`TokugiWindow.luau` の文。
札は3枚を横に並べ、1枚の幅は約233px。

| ID（仮） | 画面 | 日本語 | 英訳案 | 差込変数 | 出典 | 状態 | 備考 |
|---|---|---|---|---|---|---|---|
| `TokugiWindow.Title` | 窓の見出し（キャラクターを出す前） | 特技ツリー | Skill Tree | なし | `src/client/Selection/TokugiWindow.luau:169` | 訳案 | 用語 特技 |
| `TokugiWindow.TitleOf` | 窓の見出し | {character}の特技ツリー | {character}'s Skill Tree | `{character}` 出しているキャラクターの名前 | `src/client/Selection/TokugiWindow.luau:213` | 訳案 | 用語 特技 |
| `TokugiWindow.Status.Learned` | 札の下の様子 | 覚えた | Learned | なし | `src/client/Selection/TokugiWindow.luau:38` | 訳案 |  |
| `TokugiWindow.Status.Learnable` | 札の下の様子 | 覚えられる | Can learn | なし | `src/client/Selection/TokugiWindow.luau:39` | 訳案 |  |
| `TokugiWindow.Status.MakimonoShort` | 札の下の様子 | 巻物が足りない | Not enough scrolls | なし | `src/client/Selection/TokugiWindow.luau:40` | 訳案 |  |
| `TokugiWindow.Status.Zentei` | 札の下の様子 | 前提が足りない | Prerequisites needed | なし | `src/client/Selection/TokugiWindow.luau:41` | 訳案 |  |
| `TokugiWindow.Zentei` | 札の前提の文 | 前提　{zentei} | Requires: {zentei} | `{zentei}` 前提の特技の名前を「・」でつないだもの（英語は「, 」） | `src/client/Selection/TokugiWindow.luau:72` | 訳案 | 特技の名前にも「・」があるので、英語では「, 」で区切る |
| `TokugiWindow.ZenteiNone` | 札の前提の文（前提なし） | 前提なし | No prerequisites | なし | `src/client/Selection/TokugiWindow.luau:72` | 訳案 |  |
| `TokugiWindow.Cost` | 札の右上（覚えるのに使う巻物） | 巻物 {makimono} 本 | Scrolls {makimono} | `{makimono}` 覚えるのに使う巻物の数 | `src/client/Selection/TokugiWindow.luau:98` | 訳案 | 札の名前と同じ行に右寄せで重ねる |
| `TokugiWindow.Summary` | 見出しの下の案内の1行目 | 使える巻物 {available} 本（得た巻物の合計 {makimono} 本）　覚えた特技 {learned}/{total} | Scrolls {available} (earned {makimono} in total)  Skills {learned}/{total} | `{available}` 使える巻物の数、`{makimono}` 得た巻物の合計、`{learned}` 覚えた特技の数、`{total}` ツリーの特技の数 | `src/client/Selection/TokugiWindow.luau:228` | 訳案 | 用語 特技 |
| `TokugiWindow.HintLoaded` | 見出しの下の案内（記録を読めた） | {summary}\n押すと巻物を使って覚える。覚えた特技は次の出撃から能力値に足す | {summary}\nPress a skill to learn it with scrolls. Learned skills raise your stats from your next deployment | `{summary}` `TokugiWindow.Summary` の文 | `src/client/Selection/TokugiWindow.luau:230` | 訳案 | 用語 特技・出撃 |
| `TokugiWindow.HintFailed` | 見出しの下の案内（記録を読めなかったとき） | {summary}\n特技の記録を読み込めなかった。次の戦いは特技なしになる | {summary}\nCouldn't load your skill records. Your next battle has no skills | `{summary}` `TokugiWindow.Summary` の文 | `src/shared/Tokugi.luau:400`（出すのは `src/client/Selection/TokugiWindow.luau:231`） | 訳案 | 用語 特技 |
| `TokugiWindow.HintUnsaved` | 見出しの下の案内（保存できていないとき） | {summary}\n巻物と特技の記録を保存できていない | {summary}\nYour scrolls and skills aren't saved yet | `{summary}` `TokugiWindow.Summary` の文 | `src/shared/Tokugi.luau:404`（出すのは `src/client/Selection/TokugiWindow.luau:232`） | 訳案 | 用語 巻物・特技 |
| `TokugiWindow.HintLoading` | 見出しの下の案内（記録を待つ間） | {summary}\n特技の記録を読み込んでいる。読み込むまで覚えられない | {summary}\nLoading your skill records. You can't learn skills until they load | `{summary}` `TokugiWindow.Summary` の文 | `src/client/Selection/TokugiWindow.luau:231` | 訳案 | 用語 特技 |
