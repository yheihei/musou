# 戦闘中の画面の文言

戦闘中の HUD（撃破の演出を含む）・ボタン表記・画面上部の戦況・ミニマップ・秘計の知らせ（上忍の一時退避と再出撃の知らせと、拠点制圧の知らせを含む）・タッチの操作ボタン・イベントシーンのスキップ・戦場の札・拠点と秘計の地点の名札（中にいる拠点の固定札も同じ文）の文。
秘計の名前は [hikei-tokugi.md](hikei-tokugi.md)、キャラクターの名前と頭文字は [names.md](names.md) にある。
出典の行は `210076b` の時点のもの。
列と状態の意味は [README](README.md) にある。

## 画面下部の HUD

`HUDController.luau` の文。
体力の数（`120 / 120`）と撃破数の数は訳さない（体力の数は `8386c6d` から 20px）。
#182 の `76ef647` から、体力の数の「 / {上限}」を 14px の金属の色にした RichText で出し、`ecabfe5` から危険の体力（30% 以下）の間は今の体力の数を薄い赤にする（数と色だけで、文字は増えない）。
`b58efe7`（#178）で、左下の枠の見出し（`Hud.HealthLabel`・`Hud.OugiLabel`）の欄が 48px から 40px に狭まった。
`b566d68`（#182 #178）で、見出しは 18px の白い太字から 14px の金属の色の太字になり、欄は2字ぶんの 28px になった（ゲージとの間は 8px）。
`Hud.OugiLabel` の英語は、40px の欄に続いて 28px の欄も超える見込みである（推定。README の「はみ出しの推定と対処案」）。

撃破の表示（右下。タッチの配置では左上）は、#182 の `b58efe7` から `GekihaHyoji.luau` が出す。
見出しは「撃破数」から「撃破」に変わり、数の右に小さく出す（タッチの配置では数の左。`Hud.Gekihasu`。README の「直した文言」）。
`b566d68` で、撃破の帯を上部の戦況の帯と同じ高さで枠の上端から描くようにし、PC の「撃破」と数の間を 6px から 8px にした（タッチの配置は前から 8px）。
「撃破」の欄（44px・20px の太字）と文は変わらない。
#182 の `8386c6d`（PM判断 2026-10-21 20:52、本人の資料の A「墨斬り」）から、PC は 64px の数字のすぐ右に、縦書きの「撃\n破」（22px の太字。`Hud.GekihasuTate`）を寄せる。
縦書きの箱は幅 24px・高さ 48px（文字の大きさ＋2px と、2倍＋4px）で、日本語は改行で1字ずつ積む（`GekihaEnshutsu.wakuOf`）。
タッチの配置は今までどおり、数の左に読める横書きの「撃破」（`Hud.Gekihasu`）を出す。
英語の KOs は縦に積まないので、縦書きの箱の幅を超える見込みである（推定。README の「はみ出しの推定と対処案」）。
撃破数が増えたときの飾りの文は、下の「撃破の表示」にある。

再出撃の保護の表示（`Hud.Hogo.*`）は #117 の `5277aa6` で足した。
文は共有のモジュール `Saishutsugeki.luau` にあり、`HUDController.luau` が体力の枠の上に出す。
出典は `513c0fb` の時点の行である（`5277aa6` の時点の行と、`38641dd`・`19b5547`・`b58efe7`・`2a0f0a5`・`b566d68`・`df93b01`・`d3c1410`・`624e5ac` でずれた行は README の「差分の追跡」）。
`b566d68` で、保護の表示の文の左右の余白を 12px から 16px にしたので、文の欄は 276px から 268px に狭まった（文と文字の大きさは変わらない）。
残り秒数の `{seconds}` は、0.1 秒単位で切り上げた小数1桁の数（`3.0` など）。
`Hud.Hogo.Time` の英訳案は、PM判断（2026-10-18 対訳差分）で仮採用した Respawn Protection で書いた（glossary.md の再出撃の保護）。
`19b5547`（#109）から、ソロの初回死亡敗北が効いている出撃では、戦闘中に再出撃しないので保護の表示も出ない（README の「出る場面が変わった文言」）。
`29050e3`（#182）で、秘計の枚を共通の意匠にし、使用済みの枚に斜めに切る線の印を足した（文字ではないので訳さない）。
「使用済み」の文（`Hud.HikeiUsed`）と、枚の大きさと置き場所は変わらない（出典の行は README の「差分の追跡」）。
`b566d68` で、枚の内側の余白を HUD の間隔の決まり（`HudKankaku.luau`）の値で書き直したが、値は前と同じ 8px と 4px で、「使用済み」の欄（60px）も変わらない。
`624e5ac`（#182 #178）で、枚の地と縁の透明度・角の丸み・線の傾きを、スマホの秘計の枚と同じ値（`HudIsho.Mai`）にまとめたが、値と「使用済み」の欄は変わらない。
`df93b01`（#182 #178）で、奥義のストックの丸と満タンの奥義ゲージを金の系統にし、空の丸は塗らずに縁だけにした（色と塗りだけで、文字は出さない）。
#182 の `8386c6d` で、PC の右下を秘計の枚・連続撃破の帯・撃破の合計の近い一群にし、秘計の枚は撃破の直上の帯の上に並べる（枚は 26px 上がった）。
枚の中は、名前（18px の太字。前は 24px）を主にし、切るボタンの表記を小さいキーの札（14px）にして名前の隣に置く（並びは `HikeiMai.luau`）。
キーの札と名前が1行に入る表記（キーボードの 1・2・3）は左にキーの札・右に名前（名前の欄 66px）、入らない表記（ゲームパッドの十字キー左など。下の `Input.Label.Hikei*.Gamepad`）はキーの札を上の段・名前を下の段に置く（名前の欄 96px）。
英語の名前は、Taunt のほかは1行の欄に入らず2段になる見込みで、見積もりは hikei-tokugi.md の `Hikei.*.Name` にある。
ゲームパッドの表記は、英語の一番長い D-Pad Right でも 14px で約80px で、キーの札（96px まで）に収まる見込みである（推定）。
使用済みの枚は、右上の「使用済み」（`Hud.HikeiUsed`）の代わりに、キーの札に短い「済」（`Hud.HikeiSumi`）を弱い金属の色で出す（「使用済み」は消した。README の「消した文言」）。
キーの札の幅は入力の表記と「済」の広いほう（`HikeiMai.keyWidthOf`）なので、使用済みになっても並びは動かない。
斜めに切る線の印と、地と縁を薄くして文字を灰色にする減彩は今までどおりで、色だけに頼らない。
使用済みは秘計の使用済みの Attribute（サーバーの確定値）が変わったらすぐ出す。
自分の秘計を使った枚に出す墨の払いと金の線（1.5 秒と消える 0.3 秒）は、形と色だけで文字を出さない。
`8386c6d` では、タッチの秘計のボタンの「使用済み」（`TouchControls.HikeiUsed`）は変えていなかった。
#182 の `57790bb`（PM判断 2026-10-22 朝）から、タッチの秘計のボタンの使用済みも、同じ「済」（`HikeiMai.SUMI_TEXT`）を名前の下の札で出すので、`Hud.HikeiSumi` の行にまとめた（`TouchControls.HikeiUsed` は消した。下の「タッチの操作ボタン」）。
#182 の `ecabfe5`（PM判断 2026-10-22 09:45 の原案比較）から、PC で自分の秘計を使った枚を金に光らせて 0.25 秒で引き、キーの札の「済」を 1.6 倍から 0.15 秒で戻す（判子のように押す。`HikeiMai.sumiPopOf`）。
広げる倍率は札が枚からはみ出さない倍率まで下げるので、英語の Used で札が広がっても枚の内で広げる見込みである。
広げるのは一瞬で、文・文字の大きさ・札の幅は変わらないので、見積もりは変わらない（タッチの秘計のボタンの札は広げない）。

| ID（仮） | 画面 | 日本語 | 英訳案 | 差込変数 | 出典 | 状態 | 備考 |
|---|---|---|---|---|---|---|---|
| `Hud.HealthLabel` | 左下の枠の見出し | 体力 | HP | なし | `src/client/Controllers/HUDController.luau:246` | 訳案 | 枠 28px・14px の太字（`b566d68` で 40px・18px から直した。`b58efe7` の前は 48px）、英語は約21px、日本語は約28px |
| `Hud.OugiLabel` | 左下の枠の見出し | 奥義 | Ougi | なし | `src/client/Controllers/HUDController.luau:252` | 訳案 | 用語 奥義、枠 28px・14px の太字（`b566d68` で 40px・18px から直した。`b58efe7` の前は 48px）、推定超過（英語は約33px、日本語は約28px。ゲージの左端までは約36px あり、ゲージには重ならない見込み。40px・18px の欄でも英語は約43px で超えていた）、見直すときの候補の Secret Art は約71px で収まらない |
| `Hud.Gekihasu` | 撃破の表示の見出し（タッチの配置の左上の表示の数の左。`8386c6d` の前は PC の右下の表示の数の右にも） | 撃破 | KOs | なし | `src/client/GekihaHyoji.luau:358`（`ed76ce1` の時点。部品を作るときの 1350 行の「撃破」は、置き場所を決めるときにこの行か縦書きの 346 行が書き換える） | 訳案 | 用語 撃破、`b58efe7` で「撃破数」から直した、`8386c6d` から PC は縦書きの `Hud.GekihasuTate` を出す（README の「直した文言」）、ぎりぎり（推定。タッチの配置は欄が文字の大きさの2倍＋4px で、文字は 20px から読める下限まで上げる。20px（欄 44px）で英語は約43px、日本語は約40px、一番小さい倍率（文字 32px・欄 68px）では英語は約69px） |
| `Hud.GekihasuTate` | 右下の撃破の表示の見出し（PC。64px の数字のすぐ右に縦書き） | 撃\n破 | KOs | なし | `src/client/GekihaHyoji.luau:346` | 訳案 | 用語 撃破、`8386c6d` で足した（#182 の PM判断 2026-10-21 20:52 の墨斬り）、日本語は改行で1字ずつ縦に積む、英語は字を1字ずつ積むと読みにくいので縦にせず、横書きの KOs にした、推定超過（縦書きの箱 幅 24px・高さ 48px・22px の太字、英語は横書きで約47px で幅を超える。文字を90度回して縦の箱に入れれば約47px で高さ 48px にぎりぎり入る見込み。日本語は1字 22px で幅に、2字で約44px で高さに収まる） |
| `Hud.HikeiSumi` | 秘計の枚のキーの札（使用済み。入力の表記の代わり）と、`57790bb` からのタッチの秘計のボタンの名前の下の札（使用済み） | 済 | Used | なし | `src/shared/HikeiMai.luau:46`（出すのは `src/client/Controllers/HUDController.luau:697`・`src/client/Controllers/TouchControlsController.luau:282`） | 訳案 | `8386c6d` で、消した `Hud.HikeiUsed`（使用済み）の代わりに足した、使えない枚なので入力の表記の代わりに弱い金属の色で出す、タッチの秘計のボタンの `TouchControls.HikeiUsed` と同じ Used にした、キーの札の幅は入力の表記と「済」の広いほう（`HikeiMai.keyWidthOf`。一番狭くて 22px）なので、14px で約35px の Used でも札が広がって入る（PC は印なし。キーボードの1行の名前の欄は 66px から約43px に狭まり、英語の名前は2段になる）、日本語は約14px、`57790bb` からタッチの秘計のボタンにも同じ定数の「済」を出す（消した `TouchControls.HikeiUsed` の代わり。秘計の名前の枚とボタンと同じく1つの Key にした）、推定超過（タッチの札は「済」1字に合わせた幅で、文字の大きさ＋12px・太字（`HikeiMai.touchSumiOf`。縮めない画面は 18px で 30px、667×317 は 25px で 37px、560×240 は 32px で 44px。どれも設計の大きさ）、英語は 18px で約48px、25px で約67px、32px で約86px で札の幅を超える。日本語は1字で文字の大きさちょうど） |
| `Hud.Hogo.Time` | 体力の枠の上（再出撃の保護の間） | 再出撃保護中 {seconds}秒 | Respawn Protection {seconds}s | `{seconds}` 保護の残りの秒数 | `src/shared/Saishutsugeki.luau:777`（出すのは `src/client/Controllers/HUDController.luau:491`） | 訳案 | 用語 再出撃・再出撃の保護、状態の名前なので Respawn Protection は大文字、欄 268px・18px の太字（`b566d68` で 276px から狭めた）、英語は約230px で収まる（推定。9割の約241px より短い） |
| `Hud.Hogo.Kaijo` | 体力の枠の上（再出撃の保護の間） | 攻撃・奥義・秘計を使うと解除 | Ends when you attack, use Ougi, or use a stratagem | なし | `src/shared/Saishutsugeki.luau:769`（出すのは `src/client/Controllers/HUDController.luau:274`） | 訳案 | 用語 奥義・秘計、推定超過（欄 268px・14px で折り返さない（`b566d68` で 276px から狭めた）、英語は約356px、日本語は約196px） |

### 撃破の表示

#182 の `07c4000` で撃破の演出の判断と文を足し、`b58efe7` からその文を画面に出す。
文は共有のモジュール `GekihaEnshutsu.luau` にあり、`GekihaHyoji.luau` が出す。
出典は `5172960` の時点の行である（`b58efe7` と同じ行。`GekihaEnshutsu.luau` は `07c4000` とも同じ行。`b566d68` でずれた `GekihaHyoji.luau` の行は README の「差分の追跡」）。
撃破数の数字と、2体以上をまとめた加算の「+{N}」は数なので訳さない（README の「範囲」）。
`b566d68`（#182 #178）は撃破の帯の高さと「撃破」と数の間だけを変え、連続撃破の札と節目の大見出しの大きさと文は変えていない。

連続撃破は、最後の撃破から 3 秒（`Config.luau` の GekihaEnshutsu 節の RenzokuWindow）の内に続けた本人の撃破の数で、3体（RenzokuDankai の最初の区切り）から札を出す。
節目は、撃破数が 100 ごと・500 ごと・1000 ごと（FushimeInterval・FushimeStrong・FushimeMax）に達したことで、大見出しを出す。
1000 ごとの節目だけは、日本語を漢数字と「人撃破」で書く（千人撃破・二千人撃破・一万人撃破）。
大見出しを置けない画面と、残り時間の危険（警告）の間（`8386c6d` からは危機の間も）は、大見出しの代わりに連続撃破の札に節目の文を金色で出す。
連続撃破と節目の文は、演出の軽減（Roblox のモーションの軽減か窓口の `SetEnshutsuKeigen`）の間も出す。

#182 の `8386c6d` から、PC の連続撃破の札は、撃破の表示の直上にいつも空けた帯（`TouchLayout.pcScreensOf` の Renzoku）に右端をそろえて、縮めずに置く（前は撃破の左に、置けるときだけ縮めて置いた）。
札の文字は 3/10/20 体の段階で白・薄い金・金にし、段階が上がったときに墨の払い・短い朱の斬線・金の飛沫を足す（色と形だけで、文は変わらない）。
加算の「+{N}」は 24px・0.5 秒までにした（数なので訳さない）。
節目の大見出しは、出しておく秒数と入り方を変えた（0.9/1.05/1.6 秒と消える 0.3 秒）。
大演出（節目の大見出しと、自分の秘計を使った枚の払い）は同時に1件にし、危機の間は節目を大見出しの代わりに連続撃破の札に縮めて出す（`DaiEnshutsu.luau`）。
危機は、自分の体力 30% 以下・残り時間の赤・味方軍の拠点の孤立・味方部隊の苦戦・味方の上忍の一時退避と再出撃不可と撤退の知らせの後の 1.6 秒と消える 0.3 秒で、画面に出ている事実から読む。
連続撃破の札と節目の大見出しの大きさと文字の大きさは変わらないので、見積もりは変わらない。

#182 の `1fc2032`（PM判断 2026-10-22 09:45）から、連続撃破の札を置けないタッチの画面では、連続撃破と端に縮めた節目の文を、秘計の知らせの並び（右上、ミニマップの左）の先頭の枠に一時に出す（`GekihaEnshutsu.fudaOkibaOf`）。
前は、札を置けない画面では札の文も節目の文も出なかった。
タッチの配置は、ほとんどの画面で札を置けない（Lune の配置の計算で 560×240〜2600×1100 の 2092 通りのうち、`ecabfe5` の後に札を置けるのは 117 通り。667×317・844×390 のスマホも、1024×768・1366×1024 のタブレットも並びの枠になる）。
PC は札の帯をいつも空けているので、どの窓でも撃破の表示の札のままである。
並びの枠は1つを書き換えて使い、連続撃破が途切れたら 0.4 秒で消す。
危機の知らせ（自分の軍の上忍の一時退避・再出撃不可・撤退）が出ている間と、ほかの知らせで並びが埋まっている間（タッチの配置は1件）は出さず、ほかの知らせを押し出さない（`DaiEnshutsu.gekihaWakuOf`。下の「秘計の知らせ」）。

#182 の `ecabfe5`（PM判断 2026-10-22 09:45 の原案比較）から、連続撃破の札は「連続撃破」の見出し（14px の太字、金属の色。`GekihaEnshutsu.RENZOKU_MIDASHI`）と、その右の数（3/10/20 体の段階で 20・24・28px、段階の色）に分かれた。
文字列は見出しの「連続撃破」だけになり、数は別の部品なので訳さない（`Hud.Gekiha.Renzoku` の日本語と英訳案を見出しだけに直した。README の「直した文言」）。
英語も数と並べるラベルなので、見出しを左、数を右に置く今の並びのまま使える（KO Streak 100）。
並びの枠でも同じ強弱で、見出しを 14px の金属の色にした RichText（「{見出し} {数}」。空白と数は数の大きさ）で出す。
端に縮めた節目の文は、どちらでも見出しを出さずに 20px（前は 18px）の金で出す。
札の下の琥珀の斜めの線は、連続撃破が途切れるまでの残りを示す金の細線に替わった（形と色だけで、文字は出さない）。
札の一番小さい文字が 18px から見出しの 14px になり、タッチの配置で札を縮められる下限が上がったので、札を置ける画面が 132 通りから 117 通りに減り、減った画面は並びの枠になった（同じ計算）。

連続撃破の札は 168×28px で、右の余白 10px を除いた約158px に、数を右に寄せ、見出しを数の左に 8px（`HudKankaku.Kumi`）あけて置く（`GekihaEnshutsu.fudaNarabiOf`。`ecabfe5` の前は「連続撃破 {count}」の1つの文を 18px の太字で右に寄せた）。
見出しと数の幅は文の幅を測って決め、縮めず、末尾も切らない（見出しが約158px に入らなければ、札の左へはみ出す）。
並びの枠の文は、知らせの枠の幅から左右の 26px を除いた欄（設計の 320px で約294px）に左寄せで出し、縮めず、末尾も切らない。
タッチの配置では、並びは左の秘計の枚に近づかない幅まで狭まることがあり（`TouchLayout.hikeiNoticeOf`）、欄は 667×375 で約263px、640×360 で約251px、一番狭い 560×320 で約210px になる（並びの倍率で縮める前の大きさ）。
節目の大見出しは 320×80px で、文は幅 280px に 40px（100 ごと）・48px（500 ごと）・56px（1000 ごと）の太字で出し、入らなければ 40px まで縮める。
札と大見出しは置き場所に合わせて枠ごと縮め（`UIScale`）、並びの枠は並びの倍率で縮めるので、同じ見積もりになる。
連続撃破の数は3桁（100）で数えた。

| ID（仮） | 画面 | 日本語 | 英訳案 | 差込変数 | 出典 | 状態 | 備考 |
|---|---|---|---|---|---|---|---|
| `Hud.Gekiha.Renzoku` | 連続撃破の札の見出し（数の左。`ecabfe5` から。札を置けないタッチの画面では `1fc2032` から秘計の知らせの並びの先頭の枠） | 連続撃破 | KO Streak | なし（数は右の別の部品で、訳さない。`ecabfe5` の前は `{count}` を含む「連続撃破 {count}」の1つの文） | `src/shared/GekihaEnshutsu.luau:213`（`ecabfe5` の時点。出すのは `src/client/GekihaHyoji.luau:671`・`src/client/Controllers/HikeiNoticeController.luau:517`） | 訳案 | 用語 撃破、連続撃破は KOs にそろえた KO Streak（glossary.md の連続撃破）、`ecabfe5` で見出しと数に分かれたので「連続撃破 {count}」（KO Streak {count}）から直した（README の「直した文言」）、数と並べるラベルなので見出しを左・数を右のまま使える、札（約158px）では 14px の太字の見出しと 28px の3桁の数を 8px あけて、英語は 100 で約134px で収まる見込み（推定。4桁なら約152px で9割を超える。`ecabfe5` の前の 18px の1つの文でも約134px）、日本語は約118px（前は約113px）。並びの枠（約294px。タッチの配置で一番狭いと約210px）では英語は約135px、日本語は約119px |
| `Hud.Gekiha.Fushime` | 節目の大見出し（100 ごと・500 ごと）、置けないときは連続撃破の札（札を置けないタッチの画面では `1fc2032` から秘計の知らせの並びの先頭の枠） | {value}撃破 | {value} KOs | `{value}` 節目の撃破数（100 の倍数） | `src/shared/GekihaEnshutsu.luau:224`（出すのは `src/client/GekihaHyoji.luau:643,676`） | 訳案 | 用語 撃破、英語は 500 ごとの 48px の 1500 KOs で約243px で収まる見込み（推定）、札と並びの枠では `ecabfe5` から 20px で約101px（前の札は 18px で約91px）、日本語は 48px の 1500撃破で約220px、札と並びの枠では約92px |
| `Hud.Gekiha.FushimeSen` | 節目の大見出し（1000 ごと）、置けないときは連続撃破の札（札を置けないタッチの画面では `1fc2032` から秘計の知らせの並びの先頭の枠） | {value}人撃破 | {value} KOs | `{value}` 節目の撃破数（1000 の倍数）。日本語は漢数字で書き（千・二千・一万・一万二千 など。一〜九と十・百・千・万で、千の位だけの 1 には一を付けない）、英語は数字で書く | `src/shared/GekihaEnshutsu.luau:217,220,222`（出すのは `src/client/GekihaHyoji.luau:643,676`） | 訳案 | 用語 撃破、英語は漢数字を使わずに `Hud.Gekiha.Fushime` と同じ形にした、英語は 56px の 1000 KOs で約283px で、少し縮めて収まる見込み（推定。10000 KOs は約49px に縮める）、日本語の一万二千人撃破は 40px まで縮めて約280px、札と並びの枠（`ecabfe5` から 20px）では英語は 10000 KOs で約114px、日本語の一万二千人撃破は約140px で、札の約158px の9割に届かない |

## 操作の名前とボタン表記

HUD の操作の案内は「ボタン表記 操作の名前」を空白3つでつないで並べる（`HUDController.luau:60`）。
`b566d68`（#182 #178）から、案内の行は 12px（読める下限）の金属の色の太字で出す（前は 14px の白い太字。行の欄 820px と文は変わらない）。
ボタン表記は入力の種類で切り替える（`InputMap.luau`）。
英字だけの表記（Shift・Q・L1・Enter と、`d3c1410` の札の H など）は訳さないので、表に入れていない。

#182 #178 の `d3c1410` から、案内はいつも出さない（PM判断 2026-10-21 09:50。HUD の監査の 13）。
出撃の開始と、入力の種類が変わって表記（キーボードとマウスか、ゲームパッドか）が替わったときに 8 秒出し、0.5 秒で薄くして消す（`Config.luau` の SosaAnnai 節。仮の値）。
入力の種類で自動で出すのは、その出撃でまだ出していない表記だけである。
消えている間は、案内の行の左端に小さい「操作」の札（`Hud.SosaFuda`）を出す。
札をクリックかタッチで押すか、H・十字キー下（`InputMap.Sosa`）で出し直し、出している間に押すと消す。
タッチの配置では、前と同じく案内を出さず、札も出さない。
同じ commit で、案内から Roblox 標準のジャンプ（`Input.Hint.Jump`）を外した（README の「消した文言」）。
残りの5項目と、ボタン表記の文は変わらない。
`d3c1410` で足した2行の出典は、`c4b7f1f` の時点の行である。

案内の行の幅は、推定と実測を分けて書く（PM判断 2026-10-21 11:50）。
推定は README の見積もりの決まりで数えた値、実測は #182 の Studio の確認（2026-10-21）で測った値である。

| 表記 | 日本語の推定 | 日本語の実測 | 英語の推定 | 英語の実測 |
|---|---|---|---|---|
| キーボード | 約518px | 397px | 約542px（Left Click/Z Attack から 1-3 Stratagem まで） | 未測定 |
| ゲームパッド | 約381px | 273px | 約399px | 未測定 |

日本語は、測った幅でどちらも左下の枠の幅（460px）に収まる（ジャンプを外す前は、キーボードの表記で 478px、ゲームパッドの表記で 328px）。
日本語の見積もりは、測った幅より長めに出る。
PM判断（2026-10-21 11:50）で、英語の案内は左下の枠を超えてよいとは扱わず、実描画で収まらなければ操作の単位（「ボタン表記 操作の名前」の組）で2行に折り返すことを仮の方針にした。
文字を縮めず、操作を消さない。
英語のキーボードの表記は推定で左下の枠を超えるので、案内の行に推定超過の印を付けた（README の「はみ出しの推定と対処案」の `Input.Hint.*`（操作の案内の行））。
`ff42b35` までは、案内の欄（820px）には収まるので印を付けていなかった。
操作の単位で折り返すと、前の2つと後ろの3つで約315px と約215px、前の3つと後ろの2つで約395px と約135px で、どちらも左下の枠に収まる見込みである（推定）。
英語のゲームパッドの表記（約399px）は、左下の枠に収まる見込みである。
英語の実画面の幅と、2行のときに保護の表示（`Hud.Hogo.*`。体力の枠の上）・台詞・中にいる拠点の固定札と重ならないかは、英語の表示の仕組みが入った後に測る。
2行で戦場や操作を覆うなら、配置を比べ直してから短い語を決める（見直しの条件）。
「操作」の札は高さ 20px で、中身の幅に伸びる部品（`AutomaticSize`）なので、印を付けていない。

| ID（仮） | 画面 | 日本語 | 英訳案 | 差込変数 | 出典 | 状態 | 備考 |
|---|---|---|---|---|---|---|---|
| `Input.Hint.Attack` | HUD の操作の案内 | 通常攻撃 | Attack | なし | `src/shared/InputMap.luau:144` | 訳案 |  |
| `Input.Hint.ChargeKogeki` | HUD の操作の案内 | チャージ攻撃 | Charge Attack | なし | `src/shared/InputMap.luau:145` | 訳案 |  |
| `Input.Hint.Guard` | HUD の操作の案内 | ガード | Guard | なし | `src/shared/InputMap.luau:147` | 訳案 |  |
| `Input.Hint.Ougi` | HUD の操作の案内 | 奥義 | Ougi | なし | `src/shared/InputMap.luau:148` | 訳案 | 用語 奥義 |
| `Input.Hint.Hikei` | HUD の操作の案内 | 秘計 | Stratagem | なし | `src/shared/InputMap.luau:149` | 訳案 | 用語 秘計 |
| `Input.Label.Attack.Keyboard` | HUD の操作の案内（キーボード） | 左クリック・Z | Left Click/Z | なし | `src/shared/InputMap.luau:40` | 訳案 |  |
| `Input.Label.ChargeKogeki.Keyboard` | HUD の操作の案内（キーボード） | 右クリック・X・E | Right Click/X/E | なし | `src/shared/InputMap.luau:47` | 訳案 |  |
| `Input.Label.Hikei1.Gamepad` | HUD の秘計の枚・出撃前の秘計の欄（ゲームパッド） | 十字キー左 | D-Pad Left | なし | `src/shared/InputMap.luau:69` | 訳案 |  |
| `Input.Label.Hikei2.Gamepad` | HUD の秘計の枚・出撃前の秘計の欄（ゲームパッド） | 十字キー上 | D-Pad Up | なし | `src/shared/InputMap.luau:74` | 訳案 |  |
| `Input.Label.Hikei3.Gamepad` | HUD の秘計の枚・出撃前の秘計の欄（ゲームパッド） | 十字キー右 | D-Pad Right | なし | `src/shared/InputMap.luau:79` | 訳案 |  |
| `Input.Label.Kettei.Keyboard` | 出撃前の画面の操作の案内（キーボード） | クリック | Click | なし | `src/shared/InputMap.luau:109` | 訳案 |  |
| `Input.Label.Hikei.Keyboard` | HUD の操作の案内（キーボード） | 1〜3 | 1-3 | なし | `src/shared/InputMap.luau:134` | 訳案 |  |
| `Input.Label.Hikei.Gamepad` | HUD の操作の案内（ゲームパッド） | 十字キー | D-Pad | なし | `src/shared/InputMap.luau:134` | 訳案 |  |
| `Input.Label.Sosa.Gamepad` | HUD の「操作」の札（ゲームパッド） | 十字キー下 | D-Pad Down | なし | `src/shared/InputMap.luau:91` | 訳案 | `d3c1410` で足した、操作の案内を出し直すボタン（十字キーの下）の表記、秘計の十字キー左・上・右（`Input.Label.Hikei1.Gamepad` など）にそろえた、PM判断（2026-10-21 11:50）で仮訳として採った（文書の上の仮裁定）、キーボードの H は英字だけなので表に入れていない |
| `Hud.SosaFuda` | 案内の行の左端の「操作」の札（案内が消えている間。タッチの配置では出さない） | {key} 操作 | {key} Controls | `{key}` 出し直すボタンの表記（キーボードは H、ゲームパッドは `Input.Label.Sosa.Gamepad`）。表記は金、「操作」は金属の色の字で、RichText の font で色を分ける | `src/client/Controllers/HUDController.luau:127` | 訳案 | `d3c1410` で足した、押すと操作の案内を出し直し、案内を出している間に押すと消す、操作の一覧を出す札なので Controls にした（ボタンなので頭を大文字）、PM判断（2026-10-21 11:50）で仮訳として採った（文書の上の仮裁定）、ボタン表記と操作の名前を並べる案内と同じ語順、12px の太字で中身の幅に伸びる（`AutomaticSize`）ので印なし、英語は D-Pad Down Controls で約129px（H Controls は約65px）、日本語は十字キー下 操作で約88px（左右の余白 8px は含めない） |

## 画面上部の戦況

残り時間（`12:34`・`--:--`）は訳さない。
#109 の `19b5547` から、ソロ（1人で出撃した戦い）でソロの初回死亡敗北が効いている出撃では、中央に兵力を出さない。
`19b5547` から同じ場所に出していた「倒れたら敗北」（`BattleStatus.SoloShibo`）は、#182 #109 の `2a0f0a5` で画面に出さなくなり、2段目の中央を空ける（README の「消した文言」）。
倒れたら敗北になることは、出撃前の画面の出撃の帯で、1人で出撃するときに知らせる（selection.md の `Selection.Shutsugeki.SoloShibo`）。

#182 #119 の `08d6b03` から、軍団の帳簿（#181）が有効な戦闘では、1段目に両軍の総兵力を出す。
帳簿は、#181 の `ed7399d`（PM判断 2026-10-21 20:14）から全ステージの共通の仕様になった（前は試験用ステージの伊賀1・軍団の帳簿だけ）。
今のステージはどれも帳簿の戦いなので、この節の帳簿の無い戦いの文（`BattleStatus.Shiki.*`・`BattleStatus.ShikiMid.*`・`BattleStatus.Heiryoku`・`BattleStatus.HeiryokuNone`）と1段案は、今のステージでは出ない（帳簿を使わないステージの作りと窓口は残るので、行と印は残す。README の「出る場面が変わった文言」）。
#182 の `2a0f0a5` から、どちらの戦いも2段に組む（`7bbfe62` から `2dcbce7` までの帳簿の戦いは3段で、3段目に兵力差を出していた）。
帳簿の戦いは、1段目に残り時間の左右の「味方軍 {総兵力}」と「{総兵力} 敵軍」、2段目に両脇の「士気」と細いゲージと、2人以上の出撃では中央の再出撃の残り回数（`BattleStatus.Saishutsugeki`）である。
帳簿の無い戦いは、1段目に士気の太いゲージと残り時間、2段目に士気のゲージの名前（`BattleStatus.Shiki.*`）と、2人以上の出撃では中央の兵力（`BattleStatus.Heiryoku`）である。
兵力差（`BattleStatus.Sa`）は `2a0f0a5` で画面に出さなくなった（README の「消した文言」）。
差の数は確認用の Attribute（`PlayerGui.BattleStatus.Panel` の Sa）に、「兵力差 {sa}」の文は窓口 `SetSoheiryoku` の返す文にだけ残る。
入らない画面では上下の余白と段の間から詰め、それでも2段が入らなければ残り時間と中央の文だけを1段に並べる（`BattleStatus.luau` の ichidan）。
`2a0f0a5` で、総兵力の数を 26px から 28px、残り時間を 28px から 24px、帳簿の戦いの「士気」を 12px から 14px、帳簿の無い戦いの中央の兵力を 18px から 16px にした（総兵力の名前の札と、帳簿の無い戦いの士気のゲージの名前は 14px のまま）。
中央の列の幅は、残り時間と2段目の中央の文の見積もりの広いほうに 8px を足した幅で、CENTER_MIN（`2a0f0a5` で 136px から 96px）より狭くしない。両脇の欄の中央の側の端は、2段でこの幅にそろえる。
枠の内側の余白と項目の間は、`2a0f0a5` から HUD の間隔の決まり（`HudKankaku.luau`。左右 16px・段の間 4px・名前の札と数の間 8px・中央の列と両脇の間 12px）である。
`7bbfe62` から、窓口の `SetSoheiryoku` の試験値を出している間は、枠の右の外に「試験値」の札を添える（開発確認用なので表に入れない。README の「範囲」）。
`74fc5de` で、名前の札を数のすぐ外側に置き、「味方軍 1200」「950 敵軍」とひとまとまりに読ませる。
名前の札と士気のゲージの名前は、左右の両方が入る一番前の形を使う（味方軍 → 味方、味方軍の士気 → 味方の士気 → 士気）。
並べ方は `BattleStatus.luau` の `haichiOf` が、文の幅の見積もり（全角は文字の大きさ、半角は 0.66 倍、空白は 0.32 倍）で決める。
英語も同じ見積もりで短い形に替わるので、名前の札と士気のゲージの名前には印を付けていない（推定）。
#182 の `13abb33` から、窓口の `SetJokyoIchidan on` を入れている間（比べる設定の1段案。既定は `Config.luau` の BattleStatus 節の Ichidan で切）は、帳簿の無い戦いのソロだけ、士気の名前と太いゲージと残り時間を1段に並べ、帯を低くする（PC で 68 から 42。枠の大きさと置き場所は変えない）。
1段案の間の士気のゲージの名前は1段目の外側の端に出し、欄は選んだ書き方の長いほうの名前の幅ちょうど（`BattleStatus.textWidth` の見積もり）で、2段目の欄（PC で 204px）より狭い。
今の欄に英語を出すと超える見込みなので、`BattleStatus.Shiki.*`・`BattleStatus.ShikiMid.*` の4行に「推定超過（1段案の間だけ）」の印を付けた（README の「はみ出しの推定と対処案」）。
既定（切）の2段の形と、帳簿の有る戦い・2人以上の出撃は今までどおりで、印は当てはまらない。
1段案の間の欄の幅は次のとおりで、欄の幅と文字の大きさは設計の大きさ、画面の幅は画面のピクセルである。
英語は README の見積もりの決まりで数えた推定で、実測は英語の表示の仕組みが入った後に測る。

| 画面 | 名前 | 文字 | 欄の幅（設計） | 画面の幅 | 英語の推定（設計。画面） |
|---|---|---|---|---|---|
| PC | 味方軍の士気 | 14 | 84 | 84px | Allied Morale 約93・Enemy Morale 約98（93px・98px） |
| 倍率 0.714 | 味方軍の士気 | 17 | 102 | 約73px | 約113・約119（約81px・約85px） |
| 倍率 0.5 | 味方軍の士気 | 24 | 144 | 約72px | 約160・約168（約80px・約84px） |
| 667x317 | 味方軍の士気 | 25 | 150 | 約74px | 約167・約175（約82px・約86px） |
| 560x285 | 味方軍の士気 | 27 | 162 | 約72px | 約180・約189（約80px・約84px） |
| 560x240 | 味方の士気 | 32 | 160 | 約60px | 約213・約224（約80px・約84px） |

「味方の士気」を選ぶのは倍率 0.38〜0.42、「士気」は 0.37 以下だけで、上の画面では「士気」にならない（`13abb33` の `BattleStatus.haichiOf` を倍率 0.20〜1.00 で Lune で流した）。
日本語は、欄が見積もりの幅ちょうどなので、TextBounds で測るまで収まるかは確定しない。
総兵力の数は、10万（`Config.luau` の BattleStatus 節の ManMin）以上で「{N}万」に丸める（窓口の返す文の兵力差も同じ丸め）。
英語は万でなく、10万以上を千の位で丸めて「~{N}k」と書く（12万は ~120k。PM判断 2026-10-21 で採った下書き。下の「総兵力と兵力差の数の書き方」）。数の丸め方を言語で替える仕組みが要る。
兵力差は味方軍の総兵力から敵軍の総兵力を引いた数で、勝率や勝ち負けの見込みではない。
日本語の「兵力差」は、PM判断（2026-10-21）で採り、`CONTEXT.md` に総兵力の差を短く書く語として定義した（再出撃の残り回数の差には使わない。前は総兵力の _Avoid_ にあった。`2a0f0a5` で定義から「画面で」を外した）。英訳案は Troop Gap（同じ PM判断の仮採用）。
総兵力を出す間、再出撃の残り回数は「兵力」と書かず「再出撃 残り {N}」と書く（`BattleStatus.Saishutsugeki`）。英訳案は Respawns Left にした。
帳簿の無い戦いの「兵力 {N}」も、同じ PM判断で再出撃の Respawns 系の Respawns {N} に直した（PM判断 2026-10-18 の Reserves は予備兵の語にした。glossary.md の「兵の数と再出撃の数の読み分け」）。
`BattleStatus.Shiki.*` の2つの文は、`08d6b03` で `BattleStatusController.luau` から `BattleStatus.luau` の形の表（`SHIKI_TITLE`）に移ったので、出典を `0ec31c3` の行に直した（README の「直した文言」）。
`08d6b03` で足した行の出典は、`0ec31c3` の時点の行である。

| ID（仮） | 画面 | 日本語 | 英訳案 | 差込変数 | 出典 | 状態 | 備考 |
|---|---|---|---|---|---|---|---|
| `BattleStatus.Shiki.Mikatagun` | 左の士気のゲージの名前（帳簿の無い戦い） | 味方軍の士気 | Allied Morale | なし | `src/shared/BattleStatus.luau:228`（出すのは `src/client/Controllers/BattleStatusController.luau:297`。`5172960` までは `src/client/Controllers/BattleStatusController.luau:71`） | 訳案 | 入らなければ `BattleStatus.ShikiMid.Mikatagun`、さらに `BattleStatus.ShikiShort` に替わる、1段案の間だけ推定超過（欄は長いほうの日本語の名前の幅ちょうどで、PC は 84px・14px の太字、英語は約93px。上の「1段案」の表） |
| `BattleStatus.Shiki.Tekigun` | 右の士気のゲージの名前（帳簿の無い戦い） | 敵軍の士気 | Enemy Morale | なし | `src/shared/BattleStatus.luau:228`（出すのは `src/client/Controllers/BattleStatusController.luau:297`。`5172960` までは `src/client/Controllers/BattleStatusController.luau:72`） | 訳案 | 入らなければ `BattleStatus.ShikiMid.Tekigun`、さらに `BattleStatus.ShikiShort` に替わる、1段案の間だけ推定超過（PC は 84px の欄に英語は約98px） |
| `BattleStatus.ShikiMid.Mikatagun` | 左の士気のゲージの名前（帳簿の無い戦いで、`BattleStatus.Shiki.Mikatagun` が入らない狭い画面） | 味方の士気 | Allied Morale | なし | `src/shared/BattleStatus.luau:228`（出すのは `src/client/Controllers/BattleStatusController.luau:297`） | 訳案 | 英語は1つ目の形と同じ文にした（Allied より短い自然な形が無い）、入らなければ `BattleStatus.ShikiShort` に替わる、英語は約93px（14px の太字）、1段案の間だけ推定超過（560x240 は 32px で欄 160 に英語は約213。設計の大きさ） |
| `BattleStatus.ShikiMid.Tekigun` | 右の士気のゲージの名前（帳簿の無い戦いで、`BattleStatus.Shiki.Tekigun` が入らない狭い画面） | 敵の士気 | Enemy Morale | なし | `src/shared/BattleStatus.luau:228`（出すのは `src/client/Controllers/BattleStatusController.luau:297`） | 訳案 | 英語は1つ目の形と同じ文にした、入らなければ `BattleStatus.ShikiShort` に替わる、英語は約98px（14px の太字）、1段案の間だけ推定超過（560x240 は 32px で欄 160 に英語は約224） |
| `BattleStatus.ShikiShort` | 両脇の細い士気のゲージの名前（帳簿の戦い）と、士気のゲージの名前の一番短い形（帳簿の無い戦いの狭い画面） | 士気 | Morale | なし | `src/shared/BattleStatus.luau:226,228`（出すのは `src/client/Controllers/BattleStatusController.luau:297`） | 訳案 | 左右に同じ文を出し、どちらの軍かはゲージの位置と色で分ける、英語は約47px（14px の太字。`2a0f0a5` の前の帳簿の戦いの 12px では約40px） |
| `BattleStatus.Mei.Mikatagun` | 1段目の左の総兵力の名前の札（帳簿の戦い。数の左） | 味方軍 | Allied Forces | なし | `src/shared/BattleStatus.luau:225`（出すのは `src/client/Controllers/BattleStatusController.luau:297`） | 訳案 | 用語 軍（glossary.md の Allied Forces）、総兵力の語は出さず、軍の名前と数を並べる、入らなければ `BattleStatus.MeiShort.Mikatagun` に替わる、英語は約98px（14px の太字） |
| `BattleStatus.Mei.Tekigun` | 1段目の右の総兵力の名前の札（帳簿の戦い。数の右） | 敵軍 | Enemy Forces | なし | `src/shared/BattleStatus.luau:225`（出すのは `src/client/Controllers/BattleStatusController.luau:297`） | 訳案 | 用語 軍、入らなければ `BattleStatus.MeiShort.Tekigun` に替わる、英語は約102px（14px の太字） |
| `BattleStatus.MeiShort.Mikatagun` | 1段目の左の総兵力の名前の札（`BattleStatus.Mei.Mikatagun` が入らないとき） | 味方 | Allied | なし | `src/shared/BattleStatus.luau:225`（出すのは `src/client/Controllers/BattleStatusController.luau:297`） | 訳案 | 名札の2行目（`Label.Kyoten.Detail.*`）で Forces を省いた Allied にそろえた、英語は約42px |
| `BattleStatus.MeiShort.Tekigun` | 1段目の右の総兵力の名前の札（`BattleStatus.Mei.Tekigun` が入らないとき） | 敵 | Enemy | なし | `src/shared/BattleStatus.luau:225`（出すのは `src/client/Controllers/BattleStatusController.luau:297`） | 訳案 | 名札の2行目の Enemy にそろえた、英語は約47px |
| `BattleStatus.Man` | 1段目の総兵力の数（10万以上。`2a0f0a5` の前は兵力差の数にも） | {man}万 | ~{thousands}k | `{man}` 総兵力を万の位で切り捨てた数、`{thousands}` 千の位で切り捨てた数（英語の案） | `src/shared/BattleStatus.luau:264`（出すのは `src/client/Controllers/BattleStatusController.luau:386,387,390`） | 訳案 | 10万（ManMin）より小さい数は丸めず、訳さない（README の「範囲」の数と時間）、英語は万でなく千の位で丸め、近い数と分かるよう頭に ~ を付ける（PM判断 2026-10-21。12万は ~120k。下の「総兵力と兵力差の数の書き方」）、数の作り方を言語で替える仕組みが要る、兵力差は `2a0f0a5` から画面に出さない（PM判断の下書きでは ~ を符号の後ろに置く +~249k）、英語は ~120k で約90px（28px の太字。`2a0f0a5` の前の 26px では約84px。~ の無い 120k は約72px）、日本語は 12万で約64px |
| `BattleStatus.Saishutsugeki` | 2段目の中央（帳簿の戦いで、2人以上の出撃。`7bbfe62` の前は3段目） | 再出撃 残り {heiryoku} | Respawns Left {heiryoku} | `{heiryoku}` 兵力（端数は切り捨て） | `src/shared/BattleStatus.luau:286`（出すのは `src/client/Controllers/BattleStatusController.luau:370`） | 訳案 | 用語 再出撃・兵力、Respawns Left は PM判断（2026-10-21）の仮採用、総兵力と取り違えさせないため、帳簿の戦いでは `BattleStatus.Heiryoku` の代わりに出す、`2a0f0a5` からソロの出撃では出さない（前は同じ場所にソロの文を出した）、ラベルを前に置き数で形を変えない（glossary.md の複数形）、`7bbfe62` から 16px の太字で、英語は兵力 25 で約148px、中央の列は文の見積もりで約167px に広がって収まる（12px のときは約111px。日本語の列は約120px） |
| `BattleStatus.SaishutsugekiNone` | 2段目の中央（帳簿の戦いで、出撃していない。`7bbfe62` の前は3段目） | 再出撃 残り - | Respawns Left - | なし | `src/shared/BattleStatus.luau:284`（出すのは `src/client/Controllers/BattleStatusController.luau:370`） | 訳案 | 用語 再出撃・兵力、`BattleStatus.HeiryokuNone` の代わり、`2a0f0a5` からソロの出撃では出さない、英語は約132px（16px の太字。12px のときは約99px） |
| `BattleStatus.HeiryokuNone` | 中央の兵力（出撃していない。帳簿の戦いでは `BattleStatus.SaishutsugekiNone`） | 兵力 - | Respawns - | なし | `src/shared/BattleStatus.luau:74` | 訳案 | 用語 兵力（glossary.md の Respawns。PM判断 2026-10-21 で Reserves から直した）、`2a0f0a5` からソロの出撃では出さない |
| `BattleStatus.Heiryoku` | 中央の兵力（帳簿の無い戦いで、2人以上の出撃。帳簿の戦いでは `BattleStatus.Saishutsugeki`） | 兵力 {heiryoku} | Respawns {heiryoku} | `{heiryoku}` 兵力（端数は切り捨て） | `src/shared/BattleStatus.luau:76` | 訳案 | 用語 兵力（glossary.md の Respawns。PM判断 2026-10-21 で Reserves から直した。Reserves は予備兵の語）、帳簿の無い戦いの2段目の中央・16px の太字（`2a0f0a5` で 18px から直した）、`2a0f0a5` からソロの出撃では出さない（前は同じ場所にソロの文を出した）、中央の列は `haichiOf` が残り時間と文の見積もりの広いほうで決め、CENTER_MIN（`2a0f0a5` から 96px。`08d6b03` から 136px、その前は 120px）より狭くしない、英語は兵力 25 で約110px で、列は約119px に広がる（推定。`BattleStatus.Saishutsugeki` と同じく、列の幅を文の見積もりで決める部品なので印を付けていない。日本語の列は 96px）、見直すときの候補の Respawns Left は 25 で約148px で、列は約167px に広がる |

### 総兵力と兵力差の数の書き方

PM判断（2026-10-21）で採った下書きの決まりである。
英語の表示と、数の作り方を言語で替える仕組みはまだ無い。
日本語の画面の数の書き方（「{N}万」）は、この整理では変えていない。
#182 の `2a0f0a5` から兵力差は画面に出さないので、兵力差の決まり（差の求め方と符号）は、窓口の返す文と、兵力差をまた画面に出すときのために残す。

| 決まり | 中身 |
|---|---|
| 差は丸める前の整数から求める | 兵力差は、丸める前の両軍の総兵力から引く。今のコードもそうなっている（`0ec31c3` と `5724161` のコードで確かめた。`7bbfe62` から試験値は別の Attribute から読むが、差の求め方は同じ）。サーバーは帳簿の軍団の残兵力の合計（`Gundan.soheiryokuOf`。帳簿の数は 0 以上の整数）を workspace の Attribute に書き（`GundanService.luau`）、画面は `BattleStatus.soheiryokuOf` で端数を切り捨てた整数を読む。`BattleStatus.saOf` がその整数どうしで差を引いてから、`BattleStatus.saText` が符号を付け、大きさだけを `BattleStatus.kazuText` が丸める。`2a0f0a5` から、画面は差の数を Panel の Attribute の Sa に書くだけで、`saText` の文は窓口 `SetSoheiryoku` の返す文にだけ使う |
| 丸めは表示だけ | 総兵力と兵力差の値は丸めない。戦況の枠（PlayerGui.BattleStatus.Panel）の Attribute の Sa には、丸める前の差が入る |
| 小さい数は整数のまま | 10万（ManMin）より小さい数は、日本語も英語も丸めずに整数で書く（英語も区切りの「,」を付けない）。今の帳簿の総兵力は数百から数千なので、どれも整数のまま出る |
| 英語の大きい数 | 10万以上は、千の位で切り捨てて「~{N}k」と書く（120000 は ~120k、119990 は ~119k）。切り替えの境は日本語と同じ ManMin にし、切り捨ても日本語の万と同じにする |
| 兵力差の符号 | 符号を先に、大きさを後に書く（+~249k、-~249k）。符号は丸めない。10万より小さい差（+1・-1 など）は整数のまま出すので、0 でない差が 0 に見えることは無い。0 は同じ数のときだけ（`2a0f0a5` から画面には出さない） |
| 100万以上 | 同じ決まりで ~1000k になる。今の帳簿の値では出ず、試験の窓口（`SetSoheiryoku`）で書いたときだけ出るので、M で書くかは決めていない |

近い数の印は、≈ と比べて ~ にした。

- ~ は ASCII の字なので、今の字体のまま出せる。≈（U+2248）は、字体によってはほかの字体で描かれる
- `BattleStatus.textWidth` は ~ を数字と同じ半角で数えるので、~120k は丸める前の 99999 と同じ 93px（28px。`2a0f0a5` の前の 26px では 86px）になり、境（99999 → 100000）で数の欄の見積もりが変わらない。≈ は全角として数えるので、≈120k は 102px（26px では 95px）になる
- ≈ は小さい太字では = と見分けにくいおそれがある（実際に描いて確かめていない）

近い数どうしでは、出ている総兵力の数の差が、本当の差と合わないことがある。
120000 と 119990（差 10）は、英語では ~120k と ~119k、日本語では 12万と11万になる。
`2a0f0a5` の前は兵力差 +10 を並べて出したが、今は差を出さないので、丸めた後の左右の数だけで比べることになる。
英語は ~ で近い数と読めるが、日本語の「{N}万」には近い数の印が無い。
この形で差が読み取りにくければ、値を変えずに桁の書き方と語を見直す（PM判断 2026-10-21 の見直しの条件）。

桁の境目の幅の見積もりは次のとおりである。
PC の窓（scale 1）で、`BattleStatus.textWidth`（全角は文字の大きさ、半角は 0.66 倍、空白は 0.32 倍で切り上げ）と同じ考え方で数えた。
総兵力の数は 28px の文である（`2a0f0a5` で 26px から直した）。
兵力差の幅と中央の列の表（`7bbfe62` の3段目の 14px と、CENTER_MIN 136px の中央の列）は、`2a0f0a5` で兵力差を画面に出さなくなったので外した（`2dcbce7` の hud.md にある）。

| 総兵力 | 日本語 | 英語 |
|---|---|---|
| 100〜999（今の 950 など） | 950（56px） | 950（56px） |
| 1000〜9999（今の 1200 など） | 9999（74px） | 9999（74px） |
| 10000〜99999 | 10000・99999（93px） | 10000・99999（93px） |
| 100000〜999999 | 10万・99万（65px） | ~100k・~999k（93px） |
| 1000000 | 100万（84px） | ~1000k（111px） |

- 英語の名前の札は、`2a0f0a5` の並べ方を名前の組だけ英語に替えた写し（Lune で流した）で、PC の窓のソロの帳簿の戦い（中央の列 96px）では、長いほうの総兵力が4桁（9999）までは Allied Forces・Enemy Forces、5桁（12000 など）と k の形からは Allied・Enemy になる見込みである。2人以上の出撃では、中央の列が Respawns Left 25 で約167px に広がるので、3桁（480 など）から Allied・Enemy になる（日本語は、どちらも 100万まで味方軍・敵軍のまま）。`2dcbce7` までの並べ方では、4桁以上か k の形で Allied・Enemy になる見込みだった
- 2人以上の出撃で ~1000k（試験の窓口でだけ出る 100万以上）を出すと、英語は Allied と並べるために数を 14px まで小さくする見込みである（日本語の 100万は 28px のまま）
- どれも並べ方（`BattleStatus.haichiOf`）が使う推定で、README の「はみ出しの推定と対処案」の見積もり（字ごとの幅と、太字の 1.075 倍）とは数え方が違う。英語の実際の幅の合格は、英語を実際に描いてから決める

## ミニマップ

拠点の四角と北の印に重ねる1字（`MinimapController.luau`）。
英語も1字にした。

| ID（仮） | 画面 | 日本語 | 英訳案 | 差込変数 | 出典 | 状態 | 備考 |
|---|---|---|---|---|---|---|---|
| `Minimap.Honjin` | 本陣の四角の字 | 本 | M | なし | `src/client/Controllers/MinimapController.luau:321` | 訳案 | main camp の M |
| `Minimap.Hyoroko` | 兵糧庫の拠点の四角の字 | 糧 | G | なし | `src/client/Controllers/MinimapController.luau:321` | 訳案 | Granary の G |
| `Minimap.Koritsu` | 孤立した拠点の四角の字 | 孤 | I | なし | `src/client/Controllers/MinimapController.luau:321` | 訳案 | isolated の I |
| `Minimap.North` | 北の印 | 北 | N | なし | `src/client/Controllers/MinimapController.luau:552` | 訳案 | 20×16px |

### 見ている味方部隊の詳細

#119 の `3b1f015` で、見ている味方部隊1つの詳細を、ミニマップの下（タッチの配置ではミニマップの左）に4行で出すようになった。
`7316576` から、PC の窓でも、ほかの部品（右下の秘計の枚・撃破数、左下の台詞など）と重なって詳細を置けない窓では出さない（秘計を持ち込んでいれば高さ 562 ピクセルより低い窓など。`b0367d1` で見出しの行を足してから 552 ピクセルになり、`35e5a2b` で見出しの行を外して 536 ピクセルに戻り、`8386c6d` で右下の連続撃破の帯をいつも空けるようにして 562 ピクセルになった）。
`a37c59c` から、見ている味方部隊は、自分のキャラクターの位置から測ったカメラの向きの先の味方部隊にする（詳細の文は変わらない）。
キャラクターから 15 スタッド（`Config.luau` の Minimap 節の ChumokuMinDistance）以内の部隊は、向きでは選ばない。
`67ba100` から、そばでも、上忍に率いられた部隊と部隊を失った上忍だけは、画面の中央（6 度以内。ChumokuNearAngle）に 1.2 秒（ChumokuNearDelay）捉え続けたら選ぶ。
文は共有のモジュール `ButaiJotai.luau` にあり、`MinimapController.luau` が出す。
出典は `3b1f015` の時点の行である（`6632970`・`6cb9ed4`・`0051735` では「出すのは」の行が、`5172960`・`b566d68` などでは出典と「出すのは」の行がずれた。README の「差分の追跡」）。
`b0367d1` と `5172960` で足した行の出典は、`5172960` の時点の行である（`MinimapController.luau` の見出しと `Minimap.luau` の所在の行は、`35e5a2b` で消した）。
部隊名の3行（`Minimap.Shosai.ButaiName.*`）の日本語は、`87339fe` で用語集の避ける語（隊・守備隊・伏兵隊）を使わない形に直した後の文である（出典の行は変わらない。README の「差分の追跡」）。

1行目は「◆」と部隊名と札（苦戦・交戦終了。`5e0f6d3` から帳簿の戦いでは軍団の状態も）、2行目は状態と行き先か交戦の相手、3行目は兵数、4行目は士気と率いる上忍の体力である。
`35e5a2b` から、拠点の守備の部隊が担当の拠点を守っているだけなら2行目を出さず、名前・兵数・士気の3行にする。
部隊名は、交戦の相手の `{aite}` と、迎え撃つ相手の `{ikisaki}` にも入る。
窓口で足した部隊は部隊名の代わりに部隊 ID を出すが、開発確認用なので表に入れていない（README の「範囲」）。
ミニマップの部隊に添える苦戦の印「!」は記号だけなので、訳さない（README の「範囲」）。

`b0367d1` から `2dcbce7` までは、PC では4行の上に見出しの行（「◆ 注目中」と見ている対象の所在）を足し、タッチの配置では見出しを出さずに1行目の部隊名の頭に「◆ 」を付けていた。
#119 #182 の `35e5a2b` で、見出しの行と所在の文を外し（README の「消した文言」）、PC もタッチの配置も1行目を「◆ {部隊名}」にした（「◆」は `ButaiJotai.luau` の `CHUMOKU_MARK`。部隊名との間は半角の空白）。
同じ「◆」を、ミニマップの輪の上と、ワールドの見ている対象の上にも出す。
「◆」は記号だけなので、訳さない（README の「範囲」）。

`b0367d1` から、部隊を失って生き残った味方の上忍も、見ている対象の候補にする。
選んだときは、1行目に上忍の名前（`54b5fc5` から names.md の戦場の名前 `Senjo.*` の味方将3など。前は `Character.*.Name`。`35e5a2b` から PC でも頭に「◆ 」を付ける。札は帳簿の戦いでだけ、`5e0f6d3` から軍団の状態の札を並べる）、2行目に上忍の動き、3行目に `Minimap.Shosai.Heisu.ButaiNashi`、4行目に `Minimap.Shosai.Shiki.JoninOnly` を出す。
上忍の動きは、合流（`Minimap.Shosai.Jotai.IdouTo` の「合流 → {合流先}」）、防備（`Minimap.Shosai.Jotai.Bobi`・`Minimap.Shosai.Jotai.BobiAt`）、挑発に乗った（`Minimap.Shosai.Jotai.Chohatsu`）、理由のある待機（`Minimap.Shosai.Jotai.TaikiRiyu` と、`35e5a2b` からは待つ様子の語だけの `Minimap.Shosai.Taiki.*`）、理由の無い待機（`35e5a2b` から `Minimap.Shosai.Jotai.Taiki` の「待機」。前は消した `Minimap.Shosai.Jotai.TaikiButaiNashi` の「待機（部隊なし）」）のどれかである。

`b0367d1` から、待機と移動の2行目を、サーバーが部隊と上忍の Attribute に書いた理由で書く。
#102 の `dd6b51b` から、サーバーが部隊の理由（Riyu）と判断が目指す拠点（Mokuhyo）、部隊を失った上忍の動き・理由・合流先（Jotai・Riyu・Ikisaki）を書く。
`5172960` で、理由の文を #102 の理由のコードに合わせ、動きの理由（`Minimap.Shosai.Idou.*`）と待つ理由（`Minimap.Shosai.Taiki.*`）に分けた（`b0367d1` の理由の文は無くなった。README の「拾った commit」）。
動きの理由（攻略・救援・帰還・再接続・撤退・突破・合流）は、進軍の2行目を「{理由} → {目指す拠点}」にする（目指す拠点が無ければ理由だけ）。
目指す拠点は、部隊は判断が目指す拠点（無ければ次に向かう拠点）、部隊を失った上忍は合流先である。
待つ理由（守備・交戦の順番待ち・潜伏中・戦力不足・帰り道なし・行き先が危険・停止中。`43d9dfb` から選び直し中も）は、`2dcbce7` までは待機の2行目を「待機（{理由}）」にしていた。
#119 #182 の `35e5a2b` から、それ自体が待つ様子の語（交戦の順番待ち・潜伏中・停止中・選び直し中）は語だけを2行目に出し（`Minimap.Shosai.Taiki.*`）、ほか（戦力不足・帰り道なし・行き先が危険）を「待機（{理由}）」にする（`Minimap.Shosai.Jotai.TaikiRiyu`）。
守備は守る拠点を添えて「守備（{拠点}）」にする（`Minimap.Shosai.Jotai.ShubiAt`。守る拠点が分からなければ `Minimap.Shosai.Taiki.Shubi` の「守備」だけ）。
迎え撃ちは今までどおり `Minimap.Shosai.Jotai.Geigeki` で、目的地の差し替えと理由の無い進軍は `Minimap.Shosai.Jotai.ShingunTo`・`Minimap.Shosai.Jotai.Shingun`、理由の無い待機は `Minimap.Shosai.Jotai.Taiki` で出す。
拠点の守備の部隊は、目的地が無ければ「待機（守備）」になっていた。
`35e5a2b` から、担当の拠点を守っているだけ（守る拠点が無いか担当の拠点）なら2行目を出さず、ほかの拠点を守るときは「守備（{拠点}）」になる。
英語では、動きの理由は行の頭に出るので頭を大文字にした。
待つ理由は、括弧の中に出る3つ（戦力不足・帰り道なし・行き先が危険）を小文字にし、`35e5a2b` から語だけで行の頭に出る5つ（守備・交戦の順番待ち・潜伏中・停止中・選び直し中）は頭を大文字に直した（README の「直した文言」）。
撤退と突破は敵軍の部隊だけが使う（`Config.luau` の Hoshin 節の TettaiGun）ので、今の味方部隊の詳細には出ない。
行き先が危険は部隊を失った上忍だけが使い、停止中は窓口の `SetHoshinAI` で判断を止めている間だけ出る（開発確認用）。

詳細は 200×76px（`b0367d1` から `2dcbce7` までの PC は、見出しの行を足して 200×92px。`35e5a2b` から PC もタッチの配置も 200×76px で、2行目を出さない3行は 200×60px）で、1行は約184px・14px（部隊名の行だけ太字）で折り返さず、はみ出すと末尾を切る。
札は部隊名の行の右端に 64×16px・14px の太字で重ね、札を出す間は部隊名の欄を約116px に狭める。
札の文は縮めず、末尾も切らない。
#119 #182 の `0051735` で、枠の内側の左右の余白を 6px から 8px（`HudKankaku.luau` の SemaiWakuYoko）にした。
1行は約188px から約184px に、札を出す間の部隊名の欄は約120px から約116px に狭まった（上下の余白と枠の大きさは変わらない）。
同じ commit で、1行目の名前は白の太字のまま、2〜4行目を一段弱い金属の色の字にし、待機の文の灰色をやめた。
色を変えるのは、交戦の2行目の黄色と、上忍の体力の低下の赤だけである（文は変わらない）。
狭まった欄で、`Minimap.Shosai.Jotai.BobiAt` は1行をわずかに超え、`Minimap.Shosai.Heisu.PlainYobi` は1行の9割を超える見込みになった（推定。README の「はみ出しの推定と対処案」）。
札を出す間の `Minimap.Shosai.ButaiName.Fukuhei` と、部隊を失った上忍の名前（names.md の `Character.ShikenJonin3.Name`）も、部隊名の欄の9割を超える見込みである。
`54b5fc5` から、部隊を失った上忍の名前は戦場の名前（names.md の `Senjo.NameBango` の ◆ Allied Jonin 3、約122px）になり、札を出す間の欄を超える見込みである（推定）。
日本語も、`Minimap.Shosai.Shiki.Jonin` が1行をわずかに超える見込み（推定超過）になった。
TextBounds と TextFits で確かめるまでは、描画の不具合と確定しない（PM判断 2026-10-21 11:50）。
札の英訳案（At risk・Ended）は、PM判断（2026-10-19 09:45）で仮採用した短い案で書いた。
タッチの配置では詳細を枠ごと縮める（`UIScale`）ので、同じ見積もりになる。
部隊名は、頭の「◆ 」の分だけ約18px 長くなる（タッチの配置は `b0367d1` から、PC は `35e5a2b` から。`Minimap.Shosai.ButaiName.*` の備考）。
部隊名と拠点の名前の入る文は、今の英訳案で一番長い名前で数えた。
拠点は Foot of the Pass、部隊は Foot of the Pass Garrison と、上忍の部隊名である。
#119 の `54b5fc5` から、上忍の部隊名は戦場の名前（names.md の `Senjo.*`）で書くので、詳細の1行目の味方の部隊名は Allied Jonin 3's Unit（味方将3の部隊）、交戦と迎え撃ちの相手の敵の部隊名は Enemy Jonin 1's Unit（敵将1の部隊）で数え直した（前はどちらも Test Jonin 1's Unit と試験の上忍1の部隊）。
日本語は、拠点は峠のふもと、部隊は峠のふもとの守備と、上の上忍の部隊名で数えた。
「◆」は、日本語と同じ1倍の幅で数えた。

#119 #182 の `5e0f6d3` から、軍団の帳簿（#181）が有効な戦闘（`ed7399d` から全ステージ）では、見ている部隊と部隊を失った上忍の軍団の予備兵を3行目の兵数に添える（`Minimap.Shosai.Heisu.*Yobi`）。
交戦中は幅に入れるため、相手の兵数（「  敵兵 {aiteHeisu}」）を省く（相手の名前は2行目に出す）。
健在でない軍団の状態（帰還・帰還不能・再編中・防備・再起待ち・退場。再起待ちの札は `ed7399d` から「退避中」）は、1行目の札に鋼の青の地で出す（`Minimap.Shosai.Fuda.Gundan.*`）。
苦戦と交戦終了の札があれば、そちらを先に出す。部隊を失った上忍の詳細でも、軍団の状態の札を出す。
文は部隊と上忍の Configuration の Attribute（Gundan・GundanYobihei・GundanJotai）から書き、帳簿の無い戦いでは今までどおり出さない。
画面上部の総兵力とは、別の行と言葉で読み分ける（予備兵は短い欄なので Reserves にし、再出撃の残り回数の兵力は Respawns 系の語にして分けた。PM判断 2026-10-21。glossary.md の「兵の数と再出撃の数の読み分け」）。
区切りの「・」は、見出し（`35e5a2b` で消した `Minimap.Shosai.Midashi.Shozai`）と同じく「/」にした。
予備兵の入る文は、兵数 40・予備兵 80 で数えた（開始時の予備兵は、`Config.luau` の Gundan 節の YobiheiRate で部隊の開始時の兵数の2倍）。
札の英訳案は語の形を優先し、64px に入らない3つ（Returning・Regrouping・Defending）には短い案を備考に書いた。
`5e0f6d3` で足した行の出典は、`0ec31c3` の時点の行である。

#181 #119 の `57a983f` から、帳簿の戦いでは、上忍と上忍が率いる部隊の2行目を、軍団の実際の状態で書く（交戦・交戦の順番待ち・挑発・停止中が先）。
再編中は、再編先にとどまっていれば `Minimap.Shosai.Jotai.Saihen`、再編先へ動いていれば `Minimap.Shosai.Jotai.SaihenIdou` である。
再編中断（`d76d6e0` の、再編先を失ったなどで再編を諦めた状態）は、選び直した先があれば `Minimap.Shosai.Jotai.ChudanTo`、向かえる先が無ければ `Minimap.Shosai.Jotai.ChudanMachi` である。
札に再編中断（`Minimap.Shosai.Fuda.Gundan.SaihenChudan`）が増え、上忍の率いない部隊（上忍の撃破の後に残った部隊・伏兵部隊）には、上忍の状態の札（再起待ち・退場。再起待ちは `ed7399d` から退避中）だけを出す。
再起待ちで予備兵が無いときは、3行目の予備兵の数の代わりに「予備兵なし」を添える（`Minimap.Shosai.Heisu.*YobiNashi`）。
文は部隊と上忍の Configuration の Attribute（GundanRiyu・GundanChudan・GundanSaki）から書く。
`57a983f` で足した行の出典は、`5724161` の時点の行である。
英語の理由の文は、行の頭に出る中断の理由（`Minimap.Shosai.Chudan.*`）は頭を大文字に、区切りの後ろに出る待つ理由（`Minimap.Shosai.GundanRiyu.*`）は小文字にした。

#181 の `ed7399d`（PM判断 2026-10-21 20:14、本人の「退避したことが分かる表示」）から、上忍の撃破の後に残った部隊の2行目を、上忍の軍団の実際の状態で書く。
上忍が再起を待つなら「再出撃待ち」（`Minimap.Shosai.Jotai.SaishutsugekiMachi`）、再起先が無くて待つなら「再出撃待ち（{理由}）」（`Minimap.Shosai.Jotai.SaishutsugekiMachiRiyu`）、予備兵が無くて戻れないなら「再出撃不可」（`Minimap.Shosai.Jotai.SaishutsugekiFuka`。理由の予備兵なしは3行目）である。
交戦・交戦の順番待ち・潜伏・停止中の2行目が先で、その間は札の「退避中」（`Minimap.Shosai.Fuda.Gundan.Saikimachi`。前は「再起待ち」）で上忍がいないことを示す。
2行目が再出撃待ちか再出撃不可の間は、同じことを2度書かないよう札の退避中を出さない。
画面では再起を本人の言葉の「再出撃」と書く（`CONTEXT.md` の再起）ので、英語も再出撃の Respawn 系（Awaiting respawn・Can't respawn）にした（glossary.md の再起）。
括弧の中の理由は小文字のままにした（`Minimap.Shosai.Jotai.TaikiRiyu` と同じ形）。
`ed7399d` で足した行と直した札の出典は、`ed76ce1` の時点の行である。

#181 #119 #102 の `43d9dfb` から、目的地の差し替えを外して次の方針の判断を待つ部隊は、止まっていれば2行目を「待機（選び直し中）」にする（`Minimap.Shosai.Taiki.Erabinaoshi`。動いていれば今の進軍の文のまま。`35e5a2b` から「選び直し中」だけ）。
差し替えを外すのは、帳簿の戦いで再編を終えた部隊・再編中断の先で健在に戻った部隊・率いる上忍が倒れた部隊と、窓口の `OverrideMokutekichi <部隊 ID> off` で外した部隊である。
判断を止めている間（窓口の `SetHoshinAI`）は、外した部隊をその場で止めて「待機（停止中）」にし、再編中断の部隊も2行目を軍団の状態の文でなく進軍か「待機（停止中）」で書く（札は再編中断のまま。`35e5a2b` から「停止中」だけ）。
動きの理由と待つ理由の再編・再編中断（`57a983f` で足した4行）は無くなり、再編中と再編中断の2行目は上の軍団の状態の文だけで書く（README の「消した文言」）。
帳簿の戦いで Attribute の届く順が前後し、部隊・上忍のつながりと軍団が率いる部隊（GundanButai）が食い違う間や、上忍が率いる部隊の理由と軍団の状態が合わない間は、軍団の状態を札にも2行目にも出さない（兵数の行の予備兵は残す）。
`43d9dfb` で足した行の出典は、`a38d7cd` の時点の行である。

#119 #182 #181 の `35e5a2b` から、詳細は見ている対象の名前を1度だけ書き、同じことを2度書かない（#182 の PM判断 2026-10-21 06:57 の説明的な注釈の削減）。
見出しの「◆ 注目中」と所在の行は出さず、潜んでいる伏兵部隊と交戦の順番待ちの部隊の2行目と、部隊を失った上忍の理由の無い待機の2行目も、待機を重ねない文にした（どれも README の「消した文言」）。
帳簿の戦いでは、2行目がもう同じ状態を書き出しているとき（「再編中（{saki}）」「再編 → {saki}」「防備（{ikisaki}）」と、中断の理由が分からない「再編中断 → {saki}」）は、名前の行に同じ状態の札（`Minimap.Shosai.Fuda.Gundan.Saihen`・`Minimap.Shosai.Fuda.Gundan.Bobi`・`Minimap.Shosai.Fuda.Gundan.SaihenChudan`）を出さない。
交戦中の再編中などで2行目が別のことを書いているときは、今までどおり札を出す。
孤立・帰り道なし・再編中断・停止中・苦戦の語と、兵・士気の値は残した。
`35e5a2b` で足した行の出典は、`b566d68` の時点の行である（`ButaiJotai.luau` は `35e5a2b` と同じ行）。
`35e5a2b` で語だけを出すようになった待つ理由の5行（`Minimap.Shosai.Taiki.*`）は、英訳案の頭を大文字に直した（README の「直した文言」）。
再編中断の `{machi}` の `Minimap.Shosai.Jotai.Erabinaoshi` は区切りの後ろに出るので小文字の rerouting のままで、待つ理由の `Minimap.Shosai.Taiki.Erabinaoshi`（Rerouting）と英語の形が分かれたので、Key は2つのまま分けておく。

#181 #102 の `c4b7f1f` から、帳簿の戦いで窓口の `SetSeiatsuSaisetsuzoku on` を入れている間（比べる設定。既定は切）は、再編中断の部隊の2行目が変わる。
相手の制圧で向かえる再編先を失った再編中断の部隊は、つなぎ直す相手の拠点を取り返しに向かうか、自分の軍の拠点へ下がって待つ。
その間の2行目は、軍団の状態の文でなく、#102 の理由の文（「再接続 → {拠点}」「帰還 → {拠点}」「待機（戦力不足）」）で書く。
部隊の理由が軍団の状態と合わないので、`43d9dfb` の決まりで札（再編中断）を出さない。3行目の予備兵は残す。
画面の文は増えていない（README の「出る場面が変わった文言」）。

| ID（仮） | 画面 | 日本語 | 英訳案 | 差込変数 | 出典 | 状態 | 備考 |
|---|---|---|---|---|---|---|---|
| `Minimap.Shosai.ButaiName.Jonin` | 詳細の1行目の部隊名（上忍が率いる部隊） | {jonin}の部隊 | {jonin}'s Unit | `{jonin}` 率いる上忍の戦場の名前（`54b5fc5` から names.md の `Senjo.*`。前は `Character.*.Name`） | `src/shared/ButaiJotai.luau:138`（出すのは `src/client/Controllers/MinimapController.luau:798`） | 訳案 | 率いる上忍が倒れても変えない、頭に「◆ 」を付けて出す（タッチの配置は `b0367d1` から、PC は `35e5a2b` から）、推定超過（札を出す間は約116px・14px の太字で末尾を切る（`0051735` の前は約120px）、「◆ 」付きの ◆ Allied Jonin 3's Unit で英語は約169px で、札が無くても約184px の1行の9割を超える。日本語は ◆ 味方将3の部隊で約111px で、札を出す間も収まる。`54b5fc5` の前の ◆ Test Jonin 1's Unit は約159px、◆ 試験の上忍1の部隊は約140px で、日本語も札を出す間は超えていた。「◆ 」の無い形では英語は約149px、日本語は約93px） |
| `Minimap.Shosai.ButaiName.Fukuhei` | 詳細の1行目の部隊名（伏兵部隊） | 伏兵部隊 | Ambush Unit | なし | `src/shared/ButaiJotai.luau:140`（出すのは `src/client/Controllers/MinimapController.luau:798`） | 訳案 | 伏兵は秘計の名前の Ambush（glossary.md の伏兵部隊）、頭に「◆ 」を付けて出す、ぎりぎり（推定。札（苦戦・交戦終了と、帳簿の戦いの再起待ち・退場）を出す間は約116px・14px の太字で末尾を切る、◆ Ambush Unit で英語は約107px で9割の約104px を超える。`0051735` の前の約120px の欄では9割に届かなかった。札が無ければ約184px の1行に収まる、日本語は ◆ 伏兵部隊で約75px） |
| `Minimap.Shosai.ButaiName.Shubi` | 詳細の1行目の部隊名（拠点の守備の部隊） | {kyoten}の守備 | {kyoten} Garrison | `{kyoten}` 守備する拠点の名前（names.md の `Kyoten.*.Name`。名前の無い拠点は拠点 ID の識別子） | `src/shared/ButaiJotai.luau:142`（出すのは `src/client/Controllers/MinimapController.luau:798`） | 訳案 | 守備は Garrison（glossary.md の守備）、`35e5a2b` から、担当の拠点を守っているだけなら2行目を出さない（名前と同じことなので）、頭に「◆ 」を付けて出す（タッチの配置は `b0367d1` から、PC は `35e5a2b` から）、推定超過（約184px、札を出す間は約116px・14px の太字で末尾を切る（`0051735` の前は約188px と約120px）、「◆ 」付きの ◆ Foot of the Pass Garrison で英語は約204px で札が無くても超え、日本語も ◆ 峠のふもとの守備で約131px で札を出す間は超える。「◆ 」の無い形では英語は約185px、日本語は約112px） |
| `Minimap.Shosai.Fuda.Kusen` | 詳細の1行目の札（苦戦） | 苦戦 | At risk | なし | `src/shared/ButaiJotai.luau:78`（出すのは `src/client/Controllers/MinimapController.luau:801`） | 訳案 | 交戦中に兵数が交戦を始めたときの半分（KusenRate）以下になった部隊、PM判断（2026-10-19 09:45）で仮採用した短い案、判定は敵との優劣ではないので Losing は採らない、札だけでなく、3行目の兵数の変化（`Minimap.Shosai.Heisu.Kosen` の {kijun}→{heisu}）とミニマップの苦戦の印「!」と合わせて意味を伝える、英語は約47px で札に収まる見込み（推定。札 64px・14px の太字で縮めない。前の案の Struggling は約74px で札を超える見込みだった）、日本語は約28px |
| `Minimap.Shosai.Fuda.Owari` | 詳細の1行目の札（交戦終了） | 交戦終了 | Ended | なし | `src/shared/ButaiJotai.luau:79`（出すのは `src/client/Controllers/MinimapController.luau:801`） | 訳案 | 交戦が終わってから KosenOwariTime 秒だけ出す、交戦は glossary.md の交戦、PM判断（2026-10-19 09:45）で仮採用した短い案、2行目が Engaged vs … から進軍か待機に替わることと合わせて、交戦が終わったことを伝える、英語は約47px で札に収まる見込み（推定。札 64px・14px の太字で縮めない。前の案の Disengaged は約87px で札を超える見込みだった）、日本語は約56px |
| `Minimap.Shosai.Jotai.Kosen` | 詳細の2行目（交戦） | 交戦 vs {aite} | Engaged vs {aite} | `{aite}` 交戦の相手の部隊名（`Minimap.Shosai.ButaiName.*`。分からなければ `Minimap.Shosai.Jotai.AiteFallback`） | `src/shared/ButaiJotai.luau:155`（出すのは `src/client/Controllers/MinimapController.luau:805`） | 訳案 | 推定超過（約184px・14px で末尾を切る、相手が Foot of the Pass Garrison で英語は約258px、`54b5fc5` からの上忍の部隊の Enemy Jonin 1's Unit で約228px（前の Test Jonin 1's Unit は約216px）、日本語は峠のふもとの守備で約165px、敵将1の部隊で約132px（前の試験の上忍1の部隊は約174px で9割を超えた）） |
| `Minimap.Shosai.Jotai.AiteFallback` | 詳細の2行目の `{aite}` | 敵の部隊 | enemy unit | なし | `src/shared/ButaiJotai.luau:155` | 訳案 | 交戦の相手の部隊名が分からないときに入る（Engaged vs enemy unit は約157px） |
| `Minimap.Shosai.Jotai.Shingun` | 詳細の2行目（進軍、行き先の名前が無い） | 進軍 | Advancing | なし | `src/shared/ButaiJotai.luau:159`（出すのは `src/client/Controllers/MinimapController.luau:805`） | 訳案 |  |
| `Minimap.Shosai.Jotai.ShingunTo` | 詳細の2行目（進軍） | 進軍 → {ikisaki} | Advancing → {ikisaki} | `{ikisaki}` 向かっている拠点の名前（names.md の `Kyoten.*.Name`。名前の無い拠点は拠点 ID の識別子） | `src/shared/ButaiJotai.luau:161`（出すのは `src/client/Controllers/MinimapController.luau:805`） | 訳案 | 推定超過（約184px・14px で末尾を切る、Foot of the Pass で英語は約207px、日本語は約120px） |
| `Minimap.Shosai.Jotai.Geigeki` | 詳細の2行目（迎え撃ちに向かう進軍） | 迎撃 → {ikisaki} | Intercepting → {ikisaki} | `{ikisaki}` 迎え撃つ相手の部隊名（`Minimap.Shosai.ButaiName.*`） | `src/shared/ButaiJotai.luau:161`（出すのは `src/client/Controllers/MinimapController.luau:805`） | 訳案 | 推定超過（約184px・14px で末尾を切る、相手が `54b5fc5` からの上忍の部隊の Enemy Jonin 1's Unit で英語は約245px（前の Test Jonin 1's Unit は約232px）、日本語は敵将1の部隊で約129px（前の試験の上忍1の部隊は約171px で9割を超えた）） |
| `Minimap.Shosai.Jotai.Taiki` | 詳細の2行目（理由の無い待機） | 待機 | Holding | なし | `src/shared/ButaiJotai.luau:167`（出すのは `src/client/Controllers/MinimapController.luau:805`） | 訳案 | `35e5a2b` から、部隊を失った上忍の理由の無い待機もこの文だけにした（前は消した `Minimap.Shosai.Jotai.TaikiButaiNashi` の「待機（部隊なし）」。部隊を失ったことは3行目の `Minimap.Shosai.Heisu.ButaiNashi` で書く） |
| `Minimap.Shosai.Jotai.IdouTo` | 詳細の2行目（理由のある移動） | {riyu} → {mokuhyo} | {riyu} → {mokuhyo} | `{riyu}` 動きの理由（`Minimap.Shosai.Idou.*`）、`{mokuhyo}` 目指す拠点の名前（部隊は判断が目指す拠点の Mokuhyo、無ければ次に向かう拠点。部隊を失った上忍は合流先） | `src/shared/ButaiJotai.luau:214,278`（出すのは `src/client/Controllers/MinimapController.luau:887`） | 訳案 | 部隊の理由のある進軍と、部隊を失った上忍の合流で出す、目指す拠点が無ければ `{riyu}` だけを出す、推定超過（約184px・14px で末尾を切る、Breaking through → Foot of the Pass で英語は約249px、撤退と突破を出さない今の味方部隊でも Reconnecting → Foot of the Pass で約228px、日本語は再接続 → 峠のふもとで約134px） |
| `Minimap.Shosai.Jotai.TaikiRiyu` | 詳細の2行目（理由のある待機） | 待機（{riyu}） | Holding ({riyu}) | `{riyu}` 待つ理由のうち、戦力不足・帰り道なし・行き先が危険（`Minimap.Shosai.Taiki.Senryoku`・`Minimap.Shosai.Taiki.KeiroNashi`・`Minimap.Shosai.Taiki.Kiken`） | `src/shared/ButaiJotai.luau:223,285`（出すのは `src/client/Controllers/MinimapController.luau:887`） | 訳案 | 部隊の待機と、部隊を失った上忍の待機で出す、`35e5a2b` から、それ自体が待つ様子の語（守備・交戦の順番待ち・潜伏中・停止中・選び直し中）は括弧に入れずに語だけを出す（`Minimap.Shosai.Taiki.*` の行）、英語は Holding (too few troops) と Holding (danger ahead) で約157px で9割に届かない見込み（推定。約184px・14px。`35e5a2b` の前は、交戦の順番待ちの約182px でぎりぎりだった）、日本語は待機（行き先が危険）で約140px |
| `Minimap.Shosai.Jotai.ShubiAt` | 詳細の2行目（守る拠点がある守備） | 守備（{kyoten}） | Garrisoning {kyoten} | `{kyoten}` 守る拠点の名前（判断が目指す拠点の Mokuhyo。無ければ拠点の守備の部隊の担当の拠点。names.md の `Kyoten.*.Name`、名前の無い拠点は拠点 ID の識別子） | `src/shared/ButaiJotai.luau:431`（「守備」は `src/shared/ButaiJotai.luau:226` の `TAIKI.Shubi`。出すのは `src/client/Controllers/MinimapController.luau:908`） | 訳案 | `35e5a2b` で足した、上忍の部隊が拠点を守るときと、拠点の守備の部隊がほかの拠点を守るときに出す（担当の拠点を守るだけなら2行目を出さない）、守備は glossary.md の Garrison を動きの形にした（Guarding はガードの Guard と重なるので採らない）、括弧を使わずに Garrisoning の後ろに置いた（`Minimap.Shosai.Jotai.BobiAt` の Defending {ikisaki} と同じ形）、推定超過（約184px・14px で末尾を切る、Foot of the Pass で英語は約193px、日本語は峠のふもとで約126px） |
| `Minimap.Shosai.Jotai.Bobi` | 部隊を失った上忍の2行目（防備、守る先が無い） | 防備 | Defending | なし | `src/shared/ButaiJotai.luau:280`（出すのは `src/client/Controllers/MinimapController.luau:887`） | 訳案 | 合流先に着いた後にとどまる |
| `Minimap.Shosai.Jotai.BobiAt` | 部隊を失った上忍の2行目（防備） | 防備（{ikisaki}） | Defending {ikisaki} | `{ikisaki}` 合流先の拠点の名前 | `src/shared/ButaiJotai.luau:280`（出すのは `src/client/Controllers/MinimapController.luau:887`） | 訳案 | 合流先に着いた後にとどまる、括弧を使わずに Defending の後ろに置いた、推定超過（約184px・14px で末尾を切る、Foot of the Pass で英語は約185px で、`0051735` で狭まった1行をわずかに超える。前の約188px の1行ではぎりぎりだった。日本語は約126px） |
| `Minimap.Shosai.Jotai.Chohatsu` | 部隊を失った上忍の2行目（挑発で誘い出されている） | 挑発に乗った | Lured by Taunt | なし | `src/shared/ButaiJotai.luau:282`（出すのは `src/client/Controllers/MinimapController.luau:887`） | 訳案 | 挑発は秘計の名前の Taunt（hikei-tokugi.md の `Hikei.Chohatsu.Name`）、誘い出すは挑発の説明の Lure にそろえた、英語は約104px |
| `Minimap.Shosai.Heisu.Plain` | 詳細の3行目（進軍と待機） | 兵 {heisu} | Troops {heisu} | `{heisu}` 兵数（端数は切り捨て） | `src/shared/ButaiJotai.luau:172`（出すのは `src/client/Controllers/MinimapController.luau:810`） | 訳案 | 兵は兵数の Troops |
| `Minimap.Shosai.Heisu.Kosen` | 詳細の3行目（交戦） | 兵 {kijun}→{heisu}  敵兵 {aiteHeisu} | Troops {kijun}→{heisu}  Enemy Troops {aiteHeisu} | `{kijun}` 交戦を始めたときの兵数、`{heisu}` 今の兵数、`{aiteHeisu}` 交戦の相手の兵数（どれも端数は切り捨て） | `src/shared/ButaiJotai.luau:178,182`（出すのは `src/client/Controllers/MinimapController.luau:810`） | 訳案 | 「  敵兵 {aiteHeisu}」は相手の兵数が分かるときだけ足す、推定超過（約184px・14px で末尾を切る、兵数 40 で英語は約224px、日本語は約123px） |
| `Minimap.Shosai.Heisu.ButaiNashi` | 部隊を失った上忍の3行目 | 部隊なし | No unit | なし | `src/shared/ButaiJotai.luau:300`（出すのは `src/client/Controllers/MinimapController.luau:889`） | 訳案 | 兵数の代わりに出す、部隊は glossary.md の Unit |
| `Minimap.Shosai.Shiki.Plain` | 詳細の4行目（率いる上忍がいない） | 士気 {shiki} | Morale {shiki} | `{shiki}` 部隊の士気（四捨五入） | `src/shared/ButaiJotai.luau:195`（出すのは `src/client/Controllers/MinimapController.luau:811`） | 訳案 |  |
| `Minimap.Shosai.Shiki.Jonin` | 詳細の4行目（上忍が率いる部隊） | 士気 {shiki}  上忍 {joninHealth}/{joninMaxHealth} 低下 | Morale {shiki}  Jonin {joninHealth}/{joninMaxHealth} Low | `{shiki}` 部隊の士気（四捨五入）、`{joninHealth}` 率いる上忍の体力（端数は切り上げ）、`{joninMaxHealth}` 体力の上限 | `src/shared/ButaiJotai.luau:195,201,203`（出すのは `src/client/Controllers/MinimapController.luau:811`） | 訳案 | 用語 上忍、「 低下」は体力が上限の半分（JoninHealthLow）以下のときだけ足して行を赤くする、推定超過（約184px・14px で末尾を切る、士気 100・体力 600/600 で英語は約210px、日本語も約185px で、`0051735` で狭まった1行をわずかに超える。前の約188px の1行では9割を超えるだけだった。日本語の見積もりは測った幅より長めに出る。日本語も推定超過で、TextBounds と TextFits で確かめるまでは描画の不具合と確定しない（PM判断 2026-10-21 11:50）） |
| `Minimap.Shosai.Shiki.JoninOnly` | 部隊を失った上忍の4行目 | 上忍 {joninHealth}/{joninMaxHealth} 低下 | Jonin {joninHealth}/{joninMaxHealth} Low | `{joninHealth}` 上忍の体力（端数は切り上げ）、`{joninMaxHealth}` 体力の上限 | `src/shared/ButaiJotai.luau:291,293`（出すのは `src/client/Controllers/MinimapController.luau:890`） | 訳案 | 用語 上忍、士気は出さない、「 低下」は `Minimap.Shosai.Shiki.Jonin` と同じく上限の半分以下のときだけ足して行を赤くする、英語は 600/600 で約129px |
| `Minimap.Shosai.Idou.Koryaku` | 2行目の `{riyu}`（動きの理由） | 攻略 | Attacking | なし | `src/shared/ButaiJotai.luau:109` | 訳案 | 方針の攻略で、相手の拠点へ向かうか中で攻めている、行の頭に出るので頭を大文字にした（Attacking → {mokuhyo}） |
| `Minimap.Shosai.Idou.Kyuen` | 2行目の `{riyu}`（動きの理由） | 救援 | Relieving | なし | `src/shared/ButaiJotai.luau:110` | 訳案 | 用語 救援、救援が要る味方の拠点へ向かうか中にいる、行の頭に出るので頭を大文字にした |
| `Minimap.Shosai.Idou.Kikan` | 2行目の `{riyu}`（動きの理由） | 帰還 | Returning | なし | `src/shared/ButaiJotai.luau:111` | 訳案 | 担当の拠点か自分の軍の拠点へ戻る、行の頭に出るので頭を大文字にした |
| `Minimap.Shosai.Idou.Saisetsuzoku` | 2行目の `{riyu}`（動きの理由） | 再接続 | Reconnecting | なし | `src/shared/ButaiJotai.luau:112` | 訳案 | 孤立した部隊が、兵站をつなぎ直すための相手の拠点へ向かうか中で攻めている、行の頭に出るので頭を大文字にした |
| `Minimap.Shosai.Idou.Tettai` | 2行目の `{riyu}`（動きの理由） | 撤退 | Retreating | なし | `src/shared/ButaiJotai.luau:113` | 訳案 | 攻め先（本陣か、`5241b07` から通常拠点も）の後方を失った敵軍の部隊だけが使うので、今の味方部隊の詳細には出ない、行の頭に出るので頭を大文字にした |
| `Minimap.Shosai.Idou.Toppa` | 2行目の `{riyu}`（動きの理由） | 突破 | Breaking through | なし | `src/shared/ButaiJotai.luau:114` | 訳案 | `Minimap.Shosai.Idou.Tettai` と同じく今の味方部隊の詳細には出ない、行の頭に出るので頭を大文字にした |
| `Minimap.Shosai.Idou.Gouryu` | 2行目の `{riyu}`（動きの理由） | 合流 | Joining | なし | `src/shared/ButaiJotai.luau:115` | 訳案 | 部隊を失った上忍が合流先の拠点へ歩いている間に出す、行の頭に出るので頭を大文字にした、`CONTEXT.md` の再編（部隊の立て直し）と分けるため Regrouping にしなかった |
| `Minimap.Shosai.Taiki.Shubi` | 詳細の2行目（待つ理由の語だけ。守る拠点が分からない守備。`35e5a2b` の前は待機の `{riyu}`） | 守備 | Garrisoning | なし | `src/shared/ButaiJotai.luau:120` | 訳案 | 担当の拠点か自分の軍の拠点にとどまる、守備は glossary.md の Garrison、`35e5a2b` から括弧に入れずに行の頭に出すので、Garrison を動きの形にして頭を大文字にした（前は括弧の中の小文字の garrison で Holding (garrison)）、守る拠点が分かれば `Minimap.Shosai.Jotai.ShubiAt`、拠点の守備の部隊が担当の拠点を守るだけなら2行目を出さない、英語は約77px |
| `Minimap.Shosai.Taiki.Junban` | 詳細の2行目（待つ理由の語だけ。交戦中の敵の手前で待つ部隊。`35e5a2b` の前は待機の `{riyu}`） | 交戦の順番待ち | Waiting to engage | なし | `src/shared/ButaiJotai.luau:121` | 訳案 | 交戦は glossary.md の交戦、`35e5a2b` から括弧に入れずに行の頭に出すので頭を大文字にした（前は waiting to engage。消した `Minimap.Shosai.Jotai.TaikiJunban` の Holding (waiting to engage) の括弧の中と同じ訳）、英語は約119px、日本語は約98px |
| `Minimap.Shosai.Taiki.Senpuku` | 詳細の2行目（待つ理由の語だけ。潜んでいる伏兵部隊。`35e5a2b` の前は待機の `{riyu}`） | 潜伏中 | In hiding | なし | `src/shared/ButaiJotai.luau:122` | 訳案 | `35e5a2b` から括弧に入れずに行の頭に出すので頭を大文字にした（前は in hiding。消した `Minimap.Shosai.Jotai.TaikiSenpuku` の Holding (in hiding) の括弧の中と同じ訳）、英語は約59px、日本語は約42px |
| `Minimap.Shosai.Taiki.Senryoku` | 2行目の `{riyu}`（待つ理由） | 戦力不足 | too few troops | なし | `src/shared/ButaiJotai.luau:123` | 訳案 | 用語 兵数、孤立して、つなぎ直す拠点を攻める兵数が足りないので待つ、括弧の中に出るので小文字にした、英語は Holding (too few troops) で約157px |
| `Minimap.Shosai.Taiki.KeiroNashi` | 2行目の `{riyu}`（待つ理由） | 帰り道なし | no way back | なし | `src/shared/ButaiJotai.luau:124` | 訳案 | 行ける先が無いので待つ、括弧の中に出るので小文字にした |
| `Minimap.Shosai.Taiki.Kiken` | 2行目の `{riyu}`（待つ理由） | 行き先が危険 | danger ahead | なし | `src/shared/ButaiJotai.luau:125` | 訳案 | 部隊を失った上忍だけが使う（たどれる拠点がすべて危険）、直訳の destination unsafe は Holding (destination unsafe) で約190px で詳細の1行を超える見込みなので、短い形にした |
| `Minimap.Shosai.Taiki.Teishi` | 詳細の2行目（待つ理由の語だけ。`35e5a2b` の前は待機の `{riyu}`） | 停止中 | Halted | なし | `src/shared/ButaiJotai.luau:126` | 訳案 | 窓口の `SetHoshinAI` で判断を止めている間だけ出る（開発確認用）、`35e5a2b` から括弧に入れずに行の頭に出すので頭を大文字にした（前は括弧の中の小文字の halted）、英語は約43px |
| `Minimap.Shosai.Fuda.Gundan.Kikan` | 詳細の1行目の札（軍団の状態。帳簿の戦い） | 帰還 | Returning | なし | `src/shared/ButaiJotai.luau:128`（出すのは `src/client/Controllers/MinimapController.luau:902`） | 訳案 | 動きの理由の帰還（`Minimap.Shosai.Idou.Kikan`）と同じ訳にした、推定超過（札 64px・14px の太字で縮めない、英語は約69px、短い案の Return は約47px、日本語は約28px） |
| `Minimap.Shosai.Fuda.Gundan.KikanFuno` | 詳細の1行目の札（軍団の状態。帳簿の戦い） | 帰還不能 | Cut off | なし | `src/shared/ButaiJotai.luau:129`（出すのは `src/client/Controllers/MinimapController.luau:902`） | 訳案 | 再編できる味方の拠点へ戻れない、直訳に近い Stranded は約65px で札を超える見込みなので短い形にした、孤立（Isolated。兵站線が切れた拠点）とは別の語にした、英語は約47px、日本語は約56px |
| `Minimap.Shosai.Fuda.Gundan.Saihen` | 詳細の1行目の札（軍団の状態。帳簿の戦い） | 再編中 | Regrouping | なし | `src/shared/ButaiJotai.luau:130`（出すのは `src/client/Controllers/MinimapController.luau:902`） | 訳案 | 用語 再編（glossary.md の Regroup）、合流（Joining）とは別の語、`35e5a2b` から、2行目が「再編中（{saki}）」「再編 → {saki}」で同じ状態を書き出しているときは出さない（交戦中などで2行目が別のことを書いていれば出す）、推定超過（札 64px・14px の太字で縮めない、英語は約83px、短い案の Regroup は約60px でぎりぎり、日本語は約42px） |
| `Minimap.Shosai.Fuda.Gundan.Bobi` | 詳細の1行目の札（軍団の状態。帳簿の戦い） | 防備 | Defending | なし | `src/shared/ButaiJotai.luau:131`（出すのは `src/client/Controllers/MinimapController.luau:902`） | 訳案 | 部隊を失った上忍の2行目の防備（`Minimap.Shosai.Jotai.Bobi`）と同じ訳にした、`35e5a2b` から、2行目が「防備（{ikisaki}）」「防備」で同じ状態を書き出しているときは出さない、推定超過（札 64px・14px の太字で縮めない、英語は約74px、短い案の Defend は約51px、日本語は約28px） |
| `Minimap.Shosai.Fuda.Gundan.Saikimachi` | 詳細の1行目の札（軍団の状態の再起待ち。帳簿の戦い） | 退避中 | Withdrawn | なし | `src/shared/ButaiJotai.luau:185`（`ed76ce1` の時点。出すのは `src/client/Controllers/MinimapController.luau:910`） | 訳案 | `ed7399d`（#181 の PM判断 2026-10-21 20:14）で「再起待ち」（Rallying）から直した（README の「直した文言」）、上忍がいないことを示す札で、戻るかは2行目（`Minimap.Shosai.Jotai.Saishutsugeki*`）で書き、その2行目の間は出さない、一時退避（glossary.md の Withdraw）の様子の形で、上忍の軍団の知らせの `GundanNotice.Taihi.Title`（withdrew）にそろえた、予備兵が無いときも同じ札、推定超過（札 64px・14px の太字で縮めない、英語は約69px、短い案の Away は約38px、日本語は約42px。前の Rallying は約60px でぎりぎりだった） |
| `Minimap.Shosai.Fuda.Gundan.Taijo` | 詳細の1行目の札（軍団の状態。帳簿の戦い） | 退場 | Out | なし | `src/shared/ButaiJotai.luau:133`（出すのは `src/client/Controllers/MinimapController.luau:902`） | 訳案 | 用語 退場（glossary.md の Out）、全滅・消滅に当たる Eliminated・Destroyed は採らない（`CONTEXT.md` の退場の _Avoid_）、英語は約24px |
| `Minimap.Shosai.Heisu.PlainYobi` | 詳細の3行目（帳簿の戦いの進軍と待機） | 兵 {heisu} ・ 予備 {yobihei} | Troops {heisu} / Reserves {yobihei} | `{heisu}` 兵数、`{yobihei}` 部隊が属する軍団の予備兵（どちらも端数は切り捨て） | `src/shared/ButaiJotai.luau:273,275`（「 ・ 予備 {yobihei}」は `src/shared/ButaiJotai.luau:137,263`。出すのは `src/client/Controllers/MinimapController.luau:911`） | 訳案 | 用語 予備兵（glossary.md の Reserve Troops。短い欄なので Reserves）、兵力は Respawns にして分けた、ぎりぎり（推定。約184px・14px で末尾を切る、兵数 40・予備兵 80 で英語は約167px で、`0051735` で狭まった1行の9割（約166px）をわずかに超える。前の約188px の1行では9割に届かなかった。PM判断 2026-10-21 の前の Standby では約158px）、日本語は約106px |
| `Minimap.Shosai.Heisu.KosenYobi` | 詳細の3行目（帳簿の戦いの交戦） | 兵 {kijun}→{heisu} ・ 予備 {yobihei} | Troops {kijun}→{heisu} / Reserves {yobihei} | `{kijun}` 交戦を始めたときの兵数、`{heisu}` 今の兵数、`{yobihei}` 部隊が属する軍団の予備兵（どれも端数は切り捨て） | `src/shared/ButaiJotai.luau:279,283`（「 ・ 予備 {yobihei}」は `src/shared/ButaiJotai.luau:137,263`。出すのは `src/client/Controllers/MinimapController.luau:911`） | 訳案 | 用語 予備兵、相手の兵数は省く、推定超過（約184px・14px で末尾を切る、兵数 40・予備兵 80 で英語は約197px（Standby では約189px）、日本語は約137px）、短い案の Spare は会計の語として使わない（PM判断 2026-10-21） |
| `Minimap.Shosai.Heisu.ButaiNashiYobi` | 部隊を失った上忍の3行目（帳簿の戦い） | 部隊なし ・ 予備 {yobihei} | No unit / Reserves {yobihei} | `{yobihei}` 上忍の軍団の予備兵（端数は切り捨て） | `src/shared/ButaiJotai.luau:356`（「 ・ 予備 {yobihei}」は `src/shared/ButaiJotai.luau:137,263`。出すのは `src/client/Controllers/MinimapController.luau:911`） | 訳案 | 用語 予備兵、`Minimap.Shosai.Heisu.ButaiNashi` に予備兵を添えた形、英語は約146px（Standby では約137px）、日本語は約127px |
| `Minimap.Shosai.Fuda.Gundan.SaihenChudan` | 詳細の1行目の札（軍団の状態。帳簿の戦い） | 再編中断 | Disrupted | なし | `src/shared/ButaiJotai.luau:142`（出すのは `src/client/Controllers/MinimapController.luau:910`） | 訳案 | 用語 再編中断（glossary.md の Disrupted）、`57a983f` で足した、選び直した先へ向かう間も、向かえずに待つ間も同じ札、`35e5a2b` から、中断の理由が分からず2行目が「再編中断 → {saki}」「再編中断・{machi}」で始まるときは出さない、停止中（`Minimap.Shosai.Taiki.Teishi`。`35e5a2b` から語だけの Halted、前は括弧の中の halted）と重なる Halted は採らない、推定超過（札 64px・14px の太字で縮めない、英語は約69px、短い案の Stalled は約51px、日本語は約56px） |
| `Minimap.Shosai.Jotai.Saihen` | 詳細の2行目（上忍と上忍が率いる部隊。軍団が再編中で、再編先にとどまっている） | 再編中（{saki}） | Regrouping at {saki} | `{saki}` 軍団の再編先の拠点の名前（無ければ部隊が目指す拠点か上忍の行き先。どれも無ければ「再編中」だけで、英語は Regrouping） | `src/shared/ButaiJotai.luau:167,288`（出すのは `src/client/Controllers/MinimapController.luau:917`） | 訳案 | 用語 再編、部隊を失った上忍の詳細の2行目にも出す、括弧を使わずに at でつないだ、推定超過（約184px・14px で末尾を切る、Foot of the Pass で英語は約210px、日本語は峠のふもとで約140px） |
| `Minimap.Shosai.Jotai.SaihenIdou` | 詳細の2行目（軍団が再編中で、再編先へ動いている） | 再編 → {saki} | Regrouping → {saki} | `{saki}` 再編先（`Minimap.Shosai.Jotai.Saihen` と同じ。無ければ「再編」だけ） | `src/shared/ButaiJotai.luau:168,288`（出すのは `src/client/Controllers/MinimapController.luau:917`） | 訳案 | 用語 再編、札の再編中（`Minimap.Shosai.Fuda.Gundan.Saihen`）と同じ Regrouping（同じ訳にした動きの理由の再編 `Minimap.Shosai.Idou.Saihen` は `43d9dfb` で消した）、合流（Joining）とは別の語、推定超過（Foot of the Pass で英語は約211px、日本語は約120px） |
| `Minimap.Shosai.Jotai.ChudanTo` | 詳細の2行目（軍団が再編中断で、選び直した先へ向かう） | {chudan} → {saki} | {chudan} → {saki} | `{chudan}` 中断の理由（`Minimap.Shosai.Chudan.*`。分からなければ札の「再編中断」）、`{saki}` 選び直した再編先の拠点の名前 | `src/shared/ButaiJotai.luau:294`（出すのは `src/client/Controllers/MinimapController.luau:917`） | 訳案 | 推定超過（約184px・14px で末尾を切る、Base lost → Foot of the Pass で英語は約199px、日本語は拠点喪失 → 峠のふもとで約148px） |
| `Minimap.Shosai.Jotai.ChudanMachi` | 詳細の2行目（軍団が再編中断で、向かえる先が無い） | {chudan}・{machi} | {chudan} / {machi} | `{chudan}` 中断の理由、`{machi}` 待つ理由（`Minimap.Shosai.GundanRiyu.*`。分からなければ `Minimap.Shosai.Jotai.Erabinaoshi`） | `src/shared/ButaiJotai.luau:301`（出すのは `src/client/Controllers/MinimapController.luau:917`） | 訳案 | 区切りの「・」は「/」にした、道が切れてほかにも向かえる先が無い（中断の理由も待つ理由も経路なし）ときは `{chudan}` だけ、ぎりぎり（推定。約184px・14px、Base lost / no destination で英語は約174px、日本語は拠点喪失・行き先なしで約140px） |
| `Minimap.Shosai.Jotai.Erabinaoshi` | 2行目の `{machi}`（再編中断で、向かう先をまだ選んでいない間） | 選び直し中 | rerouting | なし | `src/shared/ButaiJotai.luau:170` | 訳案 | 方針の判断の間隔まで出る、区切りの後ろなので小文字にした、`43d9dfb` から待つ理由の `Minimap.Shosai.Taiki.Erabinaoshi` も同じ文（`35e5a2b` から、待つ理由のほうは行の頭に出るので Rerouting。英語の形が分かれたので Key は分けたままにする） |
| `Minimap.Shosai.Chudan.Soshitsu` | 2行目の `{chudan}`（再編中断の理由） | 拠点喪失 | Base lost | なし | `src/shared/ButaiJotai.luau:152` | 訳案 | 再編先の拠点を失った、行の頭に出るので頭を大文字にした |
| `Minimap.Shosai.Chudan.Koritsu` | 2行目の `{chudan}`（再編中断の理由） | 孤立 | Isolated | なし | `src/shared/ButaiJotai.luau:153` | 訳案 | 再編先が兵站線から切れた、孤立は glossary.md の Isolated |
| `Minimap.Shosai.Chudan.Kiken` | 2行目の `{chudan}`（再編中断の理由） | 危険 | Danger | なし | `src/shared/ButaiJotai.luau:154` | 訳案 | 再編先の範囲に相手の部隊がいる、待つ理由の行き先が危険（danger ahead）と語をそろえた |
| `Minimap.Shosai.Chudan.NoRoute` | 2行目の `{chudan}`（再編中断の理由） | 経路なし | No route | なし | `src/shared/ButaiJotai.luau:155` | 訳案 | 再編先への道が切れた |
| `Minimap.Shosai.GundanRiyu.NoCandidate` | 2行目の `{machi}`（再編中断で向かえる先が無い理由） | 行き先なし | no destination | なし | `src/shared/ButaiJotai.luau:160` | 訳案 | 区切りの後ろなので小文字にした |
| `Minimap.Shosai.GundanRiyu.Kiken` | 2行目の `{machi}` | 行き先が危険 | danger ahead | なし | `src/shared/ButaiJotai.luau:161` | 訳案 | `Minimap.Shosai.Taiki.Kiken` と同じ文で、同じ訳にした |
| `Minimap.Shosai.GundanRiyu.NoRoute` | 2行目の `{machi}` | 帰り道なし | no way back | なし | `src/shared/ButaiJotai.luau:162` | 訳案 | `Minimap.Shosai.Taiki.KeiroNashi` と同じ文で、同じ訳にした |
| `Minimap.Shosai.GundanRiyu.NoYobihei` | 2行目の `{machi}` | 予備兵なし | no reserves | なし | `src/shared/ButaiJotai.luau:163` | 訳案 | 用語 予備兵（短い欄なので Reserves） |
| `Minimap.Shosai.Heisu.PlainYobiNashi` | 詳細の3行目（帳簿の戦いの進軍と待機。再起待ちで予備兵が無い） | 兵 {heisu} ・ 予備兵なし | Troops {heisu} / No reserves | `{heisu}` 兵数（端数は切り捨て） | `src/shared/ButaiJotai.luau:362`（「 ・ 予備兵なし」は `src/shared/ButaiJotai.luau:174,346`。出すのは `src/client/Controllers/MinimapController.luau:919`） | 訳案 | 用語 予備兵、英語は約162px、日本語は約127px |
| `Minimap.Shosai.Heisu.KosenYobiNashi` | 詳細の3行目（帳簿の戦いの交戦。再起待ちで予備兵が無い） | 兵 {kijun}→{heisu} ・ 予備兵なし | Troops {kijun}→{heisu} / No reserves | `{kijun}` 交戦を始めたときの兵数、`{heisu}` 今の兵数 | `src/shared/ButaiJotai.luau:368`（「 ・ 予備兵なし」は `src/shared/ButaiJotai.luau:174,346`。出すのは `src/client/Controllers/MinimapController.luau:919`） | 訳案 | 用語 予備兵、相手の兵数は省く、推定超過（約184px・14px で末尾を切る、兵数 40 で英語は約193px、日本語は約158px） |
| `Minimap.Shosai.Heisu.ButaiNashiYobiNashi` | 部隊を失った上忍の3行目（帳簿の戦い。再起待ちで予備兵が無い） | 部隊なし ・ 予備兵なし | No unit / No reserves | なし | `src/shared/ButaiJotai.luau:453`（「 ・ 予備兵なし」は `src/shared/ButaiJotai.luau:174,346`。出すのは `src/client/Controllers/MinimapController.luau:919`） | 訳案 | 用語 予備兵、英語は約141px、日本語は約148px |
| `Minimap.Shosai.Taiki.Erabinaoshi` | 詳細の2行目（待つ理由の語だけ。`35e5a2b` の前は待機の `{riyu}`） | 選び直し中 | Rerouting | なし | `src/shared/ButaiJotai.luau:215`（文は `src/shared/ButaiJotai.luau:187` の `ERABINAOSHI`） | 訳案 | `43d9dfb` で足した、目的地の差し替えを外した部隊が止まって次の方針の判断を待つ間に出す（方針の判断の間隔まで）、再編中断の `{machi}` の `Minimap.Shosai.Jotai.Erabinaoshi` と同じ文で、同じ訳の rerouting にした、`35e5a2b` から括弧に入れずに行の頭に出すので頭を大文字にした（前は Holding (rerouting) で約123px。区切りの後ろの `{machi}` は小文字のまま）、英語は約64px、日本語は約70px |
| `Minimap.Shosai.Jotai.SaishutsugekiMachi` | 詳細の2行目（上忍の撃破の後に残った部隊。上忍が再出撃を待つ） | 再出撃待ち | Awaiting respawn | なし | `src/shared/ButaiJotai.luau:215,405`（出すのは `src/client/Controllers/MinimapController.luau:919`） | 訳案 | 用語 再出撃（`ed7399d` から上忍の再起も画面では再出撃と書く。glossary.md の再起）、`ed7399d` で足した、交戦・交戦の順番待ち・潜伏・停止中の間は出さない、上忍の軍団の知らせの下の文（`GundanNotice.Taihi.Detail`）と同じ訳、英語は約115px、日本語は約70px |
| `Minimap.Shosai.Jotai.SaishutsugekiMachiRiyu` | 詳細の2行目（上忍の撃破の後に残った部隊。再起先が無くて待つ） | 再出撃待ち（{riyu}） | Awaiting respawn ({riyu}) | `{riyu}` 待つ理由（`Minimap.Shosai.GundanRiyu.*` の行き先なし・行き先が危険・帰り道なし） | `src/shared/ButaiJotai.luau:405` | 訳案 | 用語 再出撃、`ed7399d` で足した、括弧の中の理由は小文字のまま（`Minimap.Shosai.Jotai.TaikiRiyu` と同じ形）、推定超過（約184px・14px で末尾を切る、Awaiting respawn (no destination) で英語は約224px、日本語は再出撃待ち（行き先が危険）で約182px で9割を超える） |
| `Minimap.Shosai.Jotai.SaishutsugekiFuka` | 詳細の2行目（上忍の撃破の後に残った部隊。予備兵が無くて上忍が戻れない） | 再出撃不可 | Can't respawn | なし | `src/shared/ButaiJotai.luau:216,402` | 訳案 | 用語 再出撃、`ed7399d` で足した、理由の予備兵なしは3行目（`Minimap.Shosai.Heisu.*YobiNashi`）に出す、上忍の軍団の知らせの見出し（`GundanNotice.Fuka.Title`）と同じ語、英語は約94px、日本語は約70px |

## 秘計の知らせ

画面の右上（ミニマップの左）に積む知らせ（`HikeiNotice.luau`）。
見出しは秘計の名前で、下の文は約294px・14px の1行（はみ出すと末尾を切る）。
`a0057e6`（#182）で、知らせの枠を HUD の一時の知らせの意匠（墨の地・薄い金属の縁。`HudIsho.shirase`）にしたが、枠の大きさと位置、左端の軍の色の帯と文は変わらない。
#182 の `1fc2032` から、連続撃破の札を置けないタッチの画面では、並びの一番上の枠に連続撃破と端に縮めた節目の文を一時に出す（琥珀の左端の帯。上の「撃破の表示」）。
危機の知らせ（自分の軍の上忍の一時退避・再出撃不可・撤退）が出ている間と、ほかの知らせで並びが埋まっている間は出さず、知らせが来たら隠すので、知らせの文と出る数は変わらない（README の「出る場面が変わった文言」）。
タッチの配置の並びは、左の秘計の枚に近づかない幅まで狭まることがある（`TouchLayout.hikeiNoticeOf`）。
下の文の欄は 667×375 で約263px、640×360 で約251px、一番狭い 560×320 で約210px になる（並びの倍率で縮める前の大きさ）。
この節と次の2つの節の見積もり（約294px）は狭まる前の幅で数えたもので、狭まった幅では数え直していない（README の「はみ出しの推定と対処案」）。
敵軍の上忍と首領が秘計を使ったときも、発動・打ち消し・期限切れの知らせを出撃メンバー全員に出す（失敗の知らせは、プレイヤーの本人だけに出す）。
敵軍が秘計を持ち込むのは、試験用ステージと、`6cb9ed4`（#135）からの伊賀1・敗北確認だけである（窓口の `SetHikeiMochikomi` で入れたときを除く）。
`eda2f60`（#135）から、試験用ステージの持ち込みも伊賀1・敗北確認と同じ割り当てになった。
試験の上忍1は挑発・落石、試験の上忍2は兵糧庫・爆破罠、試験の首領は鬼神化・大喝・伏兵を持つ。
どちらのステージでも、敵軍の鬼神化と大喝の知らせの `{user}` に入るのは試験の首領だけである。
通常の伊賀1の敵軍は持ち込まない（README の「出る場面が変わった文言」）。
#119 の `54b5fc5` から、上忍と首領の `{user}` は戦場の名前（names.md の `Senjo.*`）で、試験の上忍1は敵将1、試験の上忍2は敵将2、試験の首領は敵首領と出す。
`{user}` の見積もりは、今までどおり一番長いプレイヤーの名前（20字）で数えた。

| ID（仮） | 画面 | 日本語 | 英訳案 | 差込変数 | 出典 | 状態 | 備考 |
|---|---|---|---|---|---|---|---|
| `HikeiNotice.Failure.NoSlot` | 知らせの下の文（失敗の理由） | その番号の秘計は持ち込んでいません | No stratagem in that slot | なし | `src/shared/HikeiNotice.luau:31` | 訳案 | 用語 秘計 |
| `HikeiNotice.Failure.Used` | 知らせの下の文（失敗の理由） | この戦いで使用済みです | Already used in this battle | なし | `src/shared/HikeiNotice.luau:32` | 訳案 |  |
| `HikeiNotice.Failure.NotBattle` | 知らせの下の文（失敗の理由） | 戦闘中だけ使えます | Only usable during battle | なし | `src/shared/HikeiNotice.luau:33` | 訳案 |  |
| `HikeiNotice.Failure.Down` | 知らせの下の文（失敗の理由） | 倒れている間は使えません | Can't use while down | なし | `src/shared/HikeiNotice.luau:34` | 訳案 |  |
| `HikeiNotice.Failure.NotReady` | 知らせの下の文（失敗の理由） | この秘計はまだ使えません | This stratagem can't be used yet | なし | `src/shared/HikeiNotice.luau:35` | 訳案 | 用語 秘計 |
| `HikeiNotice.Failure.NoTarget` | 知らせの下の文（失敗の理由） | 近くに対象がありません | No target nearby | なし | `src/shared/HikeiNotice.luau:36` | 訳案 |  |
| `HikeiNotice.Failure.AlreadyActive` | 知らせの下の文（失敗の理由） | すでに効果が出ています | Already in effect | なし | `src/shared/HikeiNotice.luau:37` | 訳案 |  |
| `HikeiNotice.Failure.LowTaikyu` | 知らせの下の文（失敗の理由） | 拠点の耐久が減りすぎています | The base's durability is too low | なし | `src/shared/HikeiNotice.luau:38` | 訳案 |  |
| `HikeiNotice.Failure.NoYobihei` | 知らせの下の文（失敗の理由） | 予備兵がいません | No reserve troops | なし | `src/shared/HikeiNotice.luau:39` | 訳案 | 用語 予備兵（glossary.md の Reserve Troops。文なので小文字）、`5fb7610`（#181）で足した、帳簿の戦いで伏兵を出す軍団の予備兵が 0 のときに出る（使用回数は消費しない）、兵力は Respawns にして分けた、英語は約119px |
| `HikeiNotice.TitleFallback` | 知らせの見出し（秘計の無い失敗） | 秘計 | Stratagem | なし | `src/shared/HikeiNotice.luau:67` | 訳案 | 用語 秘計 |
| `HikeiNotice.Hatsudo` | 知らせの下の文（発動） | {user}が発動 | {user} activated it | `{user}` 発動者の名前（プレイヤーは `Player.DisplayName`、上忍と首領は `54b5fc5` から戦場の名前（names.md の `Senjo.*`）。前はキャラクターの名前） | `src/shared/HikeiNotice.luau:73` | 訳案 |  |
| `HikeiNotice.Uchikeshi` | 知らせの下の文（打ち消された） | {user}の効果が打ち消された | {user}'s effect was dispelled | `{user}` 発動者の名前 | `src/shared/HikeiNotice.luau:75` | 訳案 | 推定超過（約294px・14px で末尾を切る、20字の名前で英語は約317px、日本語でも約296px） |
| `HikeiNotice.Kigengire` | 知らせの下の文（効果が切れた） | {user}の効果が切れた | {user}'s effect wore off | `{user}` 発動者の名前 | `src/shared/HikeiNotice.luau:77` | 訳案 | ぎりぎり（推定。約294px・14px、20字の名前で英語は約288px） |
| `HikeiNotice.DetailFallback` | 知らせの下の文（理由の無い失敗） | 使えません | Can't use | なし | `src/shared/HikeiNotice.luau:80` | 訳案 |  |

### 上忍の一時退避と再出撃の知らせ

#181 の `ed7399d`（PM判断 2026-10-21 20:14、本人の「退避したことが分かる表示」）から、上忍の軍団の様子が移ったら、出撃メンバー全員に1回だけ知らせる（`Remotes.NotifyGundan`）。
文は共有のモジュール `GundanNotice.luau` にあり、`HikeiNoticeController.luau` が秘計の知らせと同じ並び・枠・秒数で、上忍の軍の色の帯を付けて出す（効果音は鳴らさない）。
撃破されて再起を待つと一時退避、再起したら再出撃、予備兵が無くて戻れなければ再出撃不可、軍団が退場したら撤退を出す。
部隊を失って生きたまま帰還する上忍と、再起しない首領は知らせない。
`{name}` は上忍の戦場の名前（names.md の `Senjo.*`。敵将1・味方将3など）で、陣営の語を足さない。
画面では再起を本人の言葉の「再出撃」と書く（`CONTEXT.md` の再起）ので、英語も再出撃の Respawn 系にした（glossary.md の再起）。
一時退避は、ミニマップの詳細の札の退避中（`Minimap.Shosai.Fuda.Gundan.Saikimachi` の Withdrawn）にそろえて withdrew にした。
撤退は退場（glossary.md の Out）の知らせで、日本語は撤退と書くので、動きの理由の撤退（`Minimap.Shosai.Idou.Tettai` の Retreating）と同じ語の retreated にした。
区切りの「・」は、ミニマップの詳細の予備兵（`Minimap.Shosai.Heisu.*Yobi`）と同じく「/」にし、予備兵は数と並べる短いラベルの Reserves にした。
見出しは秘計の知らせと同じ 24px の太字で、枠の幅（約294px）に入らなければ 14px まで縮める（`TextScaled` と `UITextSizeConstraint`）。
下の文は秘計の知らせと同じ約294px・14px の1行で、はみ出すと末尾を切る。
`{name}` は今のステージの戦場の名前で数え、`{saki}` は一番長い Foot of the Pass、`{yobihei}` は 80 で数えた。
出典は `ed76ce1` の時点の行である。

| ID（仮） | 画面 | 日本語 | 英訳案 | 差込変数 | 出典 | 状態 | 備考 |
|---|---|---|---|---|---|---|---|
| `GundanNotice.Taihi.Title` | 上忍の軍団の知らせの見出し（一時退避） | {name}が一時退避 | {name} withdrew | `{name}` 上忍の戦場の名前（names.md の `Senjo.*`） | `src/shared/GundanNotice.luau:79`（出すのは `src/client/Controllers/HikeiNoticeController.luau:173`） | 訳案 | 撃破されて再起を待つ間に出す、英語は Enemy Jonin 1 withdrew で 24px で約292px で縮めずに収まる見込み（推定）、日本語は 24px で約206px |
| `GundanNotice.Saishutsugeki.Title` | 上忍の軍団の知らせの見出し（再出撃） | {name}が再出撃 | {name} respawned | `{name}` 上忍の戦場の名前 | `src/shared/GundanNotice.luau:81`（出すのは `src/client/Controllers/HikeiNoticeController.luau:173`） | 訳案 | 用語 再出撃、上忍が再起したときに出す、英語は Allied Jonin 3 respawned で 24px で約315px で、少し縮めて収まる見込み（推定。14px なら約184px）、日本語は 24px で約182px |
| `GundanNotice.Fuka.Title` | 上忍の軍団の知らせの見出し（再出撃不可） | {name}は再出撃不可 | {name} can't respawn | `{name}` 上忍の戦場の名前 | `src/shared/GundanNotice.luau:83`（出すのは `src/client/Controllers/HikeiNoticeController.luau:173`） | 訳案 | 用語 再出撃、予備兵が無くて再起できないときに出す、英語は Enemy Jonin 1 can't respawn で 24px で約361px で、約19px に縮めて収まる見込み（推定。14px なら約211px）、日本語は 24px で約206px |
| `GundanNotice.Tettai.Title` | 上忍の軍団の知らせの見出し（撤退） | {name}が撤退 | {name} retreated | `{name}` 上忍の戦場の名前 | `src/shared/GundanNotice.luau:85`（出すのは `src/client/Controllers/HikeiNoticeController.luau:173`） | 訳案 | 軍団が退場した（残兵力が尽きた）ときに出す、英語は Enemy Jonin 1 retreated で 24px で約299px で、少し縮めて収まる見込み（推定） |
| `GundanNotice.Taihi.Detail` | 上忍の軍団の知らせの下の文（一時退避） | 再出撃待ち ・ 予備兵 {yobihei} | Awaiting respawn / Reserves {yobihei} | `{yobihei}` 知らせを送ったときの軍団の予備兵（端数は切り捨て） | `src/shared/GundanNotice.luau:91` | 訳案 | 用語 再出撃・予備兵（短いラベルなので Reserves、ラベルを前に置き数で形を変えない）、再出撃待ちはミニマップの詳細の `Minimap.Shosai.Jotai.SaishutsugekiMachi` と同じ訳、英語は約213px、日本語は約155px |
| `GundanNotice.Saishutsugeki.Detail` | 上忍の軍団の知らせの下の文（再出撃。出た拠点が分かる） | {saki}から ・ 予備兵 {yobihei} | From {saki} / Reserves {yobihei} | `{saki}` 再出撃した拠点の名前（names.md の `Kyoten.*.Name`。名前の無い拠点は拠点 ID の識別子）、`{yobihei}` 軍団の予備兵 | `src/shared/GundanNotice.luau:94`（「予備兵 {yobihei}」は `src/shared/GundanNotice.luau:93`） | 訳案 | 用語 予備兵、英語は From Foot of the Pass / Reserves 80 で約245px で収まる見込み（推定）、日本語は約183px |
| `GundanNotice.Saishutsugeki.DetailNoSaki` | 上忍の軍団の知らせの下の文（再出撃。出た拠点が分からない） | 予備兵 {yobihei} | Reserves {yobihei} | `{yobihei}` 軍団の予備兵 | `src/shared/GundanNotice.luau:93` | 訳案 | 用語 予備兵、`GundanNotice.Saishutsugeki.Detail` の「{saki}から ・ 」の無い形 |
| `GundanNotice.Fuka.Detail` | 上忍の軍団の知らせの下の文（再出撃不可） | 予備兵なし | No reserves | なし | `src/shared/GundanNotice.luau:96` | 訳案 | 用語 予備兵、ミニマップの詳細の `Minimap.Shosai.Heisu.*YobiNashi` の No reserves と同じ訳 |
| `GundanNotice.Tettai.Detail` | 上忍の軍団の知らせの下の文（撤退） | 再出撃不可（兵が尽きた） | Can't respawn (out of troops) | なし | `src/shared/GundanNotice.luau:98` | 訳案 | 用語 再出撃・兵数（Troops）、英語は約190px、日本語は約168px |

### 拠点制圧の知らせ

#182 の `557d1a9`（PM判断 2026-10-22 朝。10/21 20:52 の転記仕様の「拠点制圧は 1.4＋0.3 秒、既存の安全な通知帯で表現する」）から、味方軍が拠点を制圧したら、秘計の知らせと同じ並びに「拠点制圧」の知らせを出す。
文は共有のモジュール `DaiEnshutsu.luau` の `seiatsuTextOf` にあり、`HikeiNoticeController.luau` が秘計の知らせと同じ枠と秒数で、味方軍の色の帯と金の見出しで出す。
きっかけは制圧の効果音と同じ拠点の軍の変化で、各自の画面で出す（新しい Remote は無い）。
敵軍の制圧のときと、出撃で拠点を作ったとき・途中で読み込んだとき・戦闘の出撃メンバーでない間は出さない。
大演出を出せるときだけ、墨の払い・金の線・金の飛沫を 1.4 秒添えて 0.3 秒で消す（形と色だけで、文字は出さない）。
知らせを出している間の次の制圧は同じ知らせにまとめ、2か所からは見出しに数を添える。
下の文は2か所まで名前を並べ、3か所からは残りを数で書く。
`{kyoten}` は拠点の名札の1行目と同じ拠点の名前（names.md の `Kyoten.*.Name`）で、名前の無い試験用ステージの拠点は拠点 ID の識別子（`Chuo` など）をそのまま出す。
拠点は glossary.md の Base、制圧は Capture にし、見出しは Base Captured、下の文はリザルトの理由（result.md の `Result.Reason.TekigunHonjinSeiatsu`）と同じ動詞の Captured {kyoten} にした。
名前の区切りの「・」は文の中なので、2か所は and、3か所からは「, 」と and で並べた（英語は名前の数で並べ方が変わる）。
見出しの数は、数と並べるラベルの決まりで、数で形を変えない（Base Captured ×2）。
見出しは秘計の知らせと同じ 24px の太字で、上忍の軍団の知らせと違って縮めない。
下の文は約294px・14px の1行で、はみ出すと末尾を切る。
`{kyoten}` は一番長い2つの名前（Foot of the Pass と Fuma Main Camp）で、見出しの数は1桁で数えた。
英語の下の文は、名前を2つ並べる形から1行を超える見込みである（推定。README の「はみ出しの推定と対処案」）。
タッチの配置では知らせを1件だけ出すので、制圧の知らせが出ると前の知らせは押し出される（README の「出る場面が変わった文言」）。
出典は `9d375a1` の時点の行である。

| ID（仮） | 画面 | 日本語 | 英訳案 | 差込変数 | 出典 | 状態 | 備考 |
|---|---|---|---|---|---|---|---|
| `SeiatsuNotice.Title` | 拠点制圧の知らせの見出し（1か所） | 拠点制圧 | Base Captured | なし | `src/shared/DaiEnshutsu.luau:137`（出すのは `src/client/Controllers/HikeiNoticeController.luau:417`） | 訳案 | 用語 拠点・制圧、見出しなので語の頭を大文字にした、英語は 24px の太字で約183px で収まる見込み（推定）、日本語は約96px |
| `SeiatsuNotice.TitleCount` | 拠点制圧の知らせの見出し（まとめた2か所から） | 拠点制圧 ×{count} | Base Captured ×{count} | `{count}` まとめた制圧の数（2から） | `src/shared/DaiEnshutsu.luau:145`（出すのは `src/client/Controllers/HikeiNoticeController.luau:417`） | 訳案 | 用語 拠点・制圧、数と並べるラベルなので数で形を変えない（Bases にしない）、英語は ×8 で約222px で収まる見込み（推定）、日本語は約132px |
| `SeiatsuNotice.Detail` | 拠点制圧の知らせの下の文（1か所） | {kyoten}を制圧した | Captured {kyoten} | `{kyoten}` 制圧した拠点の名前（names.md の `Kyoten.*.Name`。名前の無い拠点は拠点 ID の識別子） | `src/shared/DaiEnshutsu.luau:150`（出すのは `src/client/Controllers/HikeiNoticeController.luau:418`） | 訳案 | 用語 制圧、リザルトの理由の `Result.Reason.TekigunHonjinSeiatsu` と同じ動詞、英語は Captured Foot of the Pass で約176px、日本語は峠のふもとを制圧したで約140px |
| `SeiatsuNotice.DetailNi` | 拠点制圧の知らせの下の文（まとめた2か所） | {kyoten1}・{kyoten2}を制圧した | Captured {kyoten1} and {kyoten2} | `{kyoten1}`・`{kyoten2}` 制圧した順の拠点の名前（日本語は「・」でつなぐ） | `src/shared/DaiEnshutsu.luau:146,150` | 訳案 | 用語 制圧、区切りの「・」は文の中なので and にした、推定超過（約294px・14px で末尾を切る、英語は Captured Foot of the Pass and Fuma Main Camp で約319px、日本語は約224px） |
| `SeiatsuNotice.DetailHoka` | 拠点制圧の知らせの下の文（まとめた3か所から） | {kyoten1}・{kyoten2}ほか{count}か所を制圧した | Captured {kyoten1}, {kyoten2}, and {count} more | `{kyoten1}`・`{kyoten2}` 最初に制圧した2か所の名前、`{count}` 名前を並べなかった残りの数（1から） | `src/shared/DaiEnshutsu.luau:146,148,150` | 訳案 | 用語 制圧、「ほか{count}か所」は数で形を変えない {count} more にした、推定超過（約294px・14px で末尾を切る、英語は Captured Foot of the Pass, Fuma Main Camp, and 1 more で約374px、日本語は峠のふもと・風魔の本陣ほか1か所を制圧したで約288px で9割を超える） |

## タッチの操作ボタン

スマホの戦闘の操作ボタン（`TouchControlsController.luau`）。
通常攻撃・チャージ攻撃・ガード・奥義は丸いボタンで、文字をボタンの大きさに合わせて縮めない。
`624e5ac`（#182 #178）で、ボタンと秘計のボタンを HUD の共通の意匠（墨の地と薄い金属の縁）にし、使用済みの秘計のボタンには名前を斜めに切る線の印を足した（文字ではないので訳さない）。
同じ commit で、秘計のボタンの内側の左右の余白を 6px から 8px（`HudKankaku.luau` の FudaYoko）にしたので、名前と「使用済み」の欄は 128px から 124px に狭まった（ボタンの大きさ 140×96px と文字の大きさは変わらない。秘計の名前の見積もりは hikei-tokugi.md）。
`df93b01`（#182 #178）で、奥義のボタンの本数の札を、本数があれば金の地に墨の数字、0 本なら弱い金属の色の縁と数字にした（色だけで、数は訳さない）。
丸いボタンの大きさと文は、どちらの commit でも変わらない（出典の行は README の「差分の追跡」）。
`8386c6d`（#182）で PC の秘計の枚の使用済みを「済」（`Hud.HikeiSumi`）にしたが、タッチの秘計のボタンは「使用済み」（`TouchControls.HikeiUsed`）のままだった。
#182 の `57790bb`（PM判断 2026-10-22 朝。10/21 20:52 の転記仕様の「済」の短い印と、文字 12px 以上）から、タッチの秘計のボタンも「使用済み」をやめ、名前の下の真ん中に PC と同じ「済」の札（弱い金属の色の字と縁）を出す。
前の「使用済み」は 18px で、戦闘の画面の倍率で縮めると一番小さいスマホで約7px になっていた。
札の文字は 18px を基に、縮めた画面でも 12px を下回らない大きさまで上げる（667×317 で 25px、560×285 で 27px、560×240 で 32px。`HikeiMai.touchSumiOf`）。
文は PC のキーの札と同じ定数（`HikeiMai.SUMI_TEXT`）なので、表の行は `Hud.HikeiSumi` にまとめ、`TouchControls.HikeiUsed` を消した（README の「消した文言」）。
札の幅は「済」1字に合わせた文字の大きさ＋12px なので、英語の Used は入らない見込みである（推定。`Hud.HikeiSumi` の備考）。
名前を斜めに切る線・地と縁を薄くすること・ボタンの大きさは変わらない。

| ID（仮） | 画面 | 日本語 | 英訳案 | 差込変数 | 出典 | 状態 | 備考 |
|---|---|---|---|---|---|---|---|
| `TouchControls.Attack` | 通常攻撃のボタン | 攻撃 | Attack | なし | `src/client/Controllers/TouchControlsController.luau:194` | 訳案 | 推定超過（直径 140px の丸・44px の太字、英語は約158px） |
| `TouchControls.ChargeKogeki` | チャージ攻撃のボタン | チャージ | Charge | なし | `src/client/Controllers/TouchControlsController.luau:199` | 訳案 | 直径 110px・24px |
| `TouchControls.Guard` | ガードのボタン | ガード | Guard | なし | `src/client/Controllers/TouchControlsController.luau:200` | 訳案 | 直径 94px・24px |
| `TouchControls.Ougi` | 奥義のボタン | 奥義 | Ougi | なし | `src/client/Controllers/TouchControlsController.luau:205` | 訳案 | 用語 奥義、直径 94px・24px、見直すときの候補の Secret Art は約138px で収まらない |

## イベントシーンのスキップ

再生中に右上へ出すボタン（`SkipController.luau`）。

| ID（仮） | 画面 | 日本語 | 英訳案 | 差込変数 | 出典 | 状態 | 備考 |
|---|---|---|---|---|---|---|---|
| `Skip.Done` | スキップのボタン（押した後） | スキップ済み {count}/{total} | Skipped {count}/{total} | `{count}` スキップした人数、`{total}` 全体の人数（届く前は「-」） | `src/client/Controllers/SkipController.luau:43,45` | 訳案 |  |
| `Skip.Touch` | スキップのボタン（タッチ） | スキップ {count}/{total} | Skip {count}/{total} | `{count}` スキップした人数、`{total}` 全体の人数 | `src/client/Controllers/SkipController.luau:43,49` | 訳案 |  |
| `Skip.WithKey` | スキップのボタン（キーボードとゲームパッド） | スキップ {count}/{total}　{key} | Skip {count}/{total}  {key} | `{count}` スキップした人数、`{total}` 全体の人数、`{key}` スキップのボタン表記（F か R1） | `src/client/Controllers/SkipController.luau:43,52` | 訳案 |  |

## 戦場の札

戦場に立てる札（`BillboardGui`）。
どれも下限の大きさ（`MinTextSize`）を持たずに縮めて収める（`TextScaled`）ので、はみ出しの印は付けていない。
拠点の板の文（`Senjo.KyotenBan`）は、`2787d49`（#180）で下の「拠点と秘計の地点の名札」に替わった。
落石地点と大火計地域の仮の目印の文（`Senjo.RakusekiChiten`・`Senjo.DaikakeiChiiki`）も、同じく名札に替わった。
3行とも画面に出なくなったので、表から消した（README の「差分の追跡」の「消した文言」）。

| ID（仮） | 画面 | 日本語 | 英訳案 | 差込変数 | 出典 | 状態 | 備考 |
|---|---|---|---|---|---|---|---|
| `Senjo.Hyoroko` | 兵糧庫にした拠点の札 | 兵糧庫 | Granary | なし | `src/server/Services/HyorokoService.luau:92` | 訳案 | `Hikei.Hyoroko.Name` とは別に書いている |
| `Senjo.Fukuhei` | 味方軍の伏兵部隊の札 | 伏兵 {heisu} | Ambush {heisu} | `{heisu}` 伏兵部隊の兵数 | `src/server/Services/FukuheiService.luau:112` | 訳案 | `Hikei.Fukuhei.Name` とは別に書いている |
| `Senjo.Bakuhawana` | 味方軍が仕掛けた爆破罠の札 | 爆破罠 | Blast Trap | なし | `src/server/Services/BakuhawanaService.luau:130` | 訳案 | `Hikei.Bakuhawana.Name` とは別に書いている |
| `Senjo.Doyo` | 大喝を受けたプレイヤーの頭上 | 動揺 | Shaken | なし | `src/server/Services/DaikatsuService.luau:145` | 訳案 |  |

## 拠点と秘計の地点の名札

拠点と、落石地点・大火計地域の上に出す名札の文（`LabelSentakuController.luau`）。
#180 の `2787d49` で、拠点の板の文と、落石地点・大火計地域の仮の目印の文に替わった。
文は共有のモジュール `LabelSentaku.luau` にあり、出典は `2787d49` の時点の行である（`Label.Kyoten.Detail.*` は `76ef647` の時点。`6632970`・`38641dd`・`40ed1c1`・`6c866dd`・`76ef647` でずれた行は README の「差分の追跡」）。

名札は自分の画面にだけ出す。
#182 #180 の `dec3c0e` から、名札の枠は HUD の共通の意匠で、拠点の軍の色（秘計の地点は旗の布と枠の色）は縁でなく左端の帯（幅 3）で示す（色だけで文字は出さない。文と欄の幅は変わらない）。
中にいる拠点・注目の拠点・今使える秘計の地点・近くのものの順に、合計3件までを重ならないように選ぶ。
注目の拠点を今使える秘計の地点より先に置くのは、`f666517` からである。
拠点の名札は、拠点の板を出している間（試験用ステージと伊賀第1ステージと伊賀1・敗北確認の3つのステージと、窓口の `ShowKyoten`）だけ出す。
拠点の名札の1行目は拠点の名前（names.md の `Kyoten.*.Name`）で、表に行は作っていない。
名前の無い拠点は、拠点 ID の識別子（試験用ステージの `MikataHonjin` など）をそのまま出す。
秘計の地点の説明は、#180 #182 の `6c866dd` から、今その秘計を使える地点（持ち込んでまだ使っておらず、地点が秘計の対象になる距離（`Config.luau` の Hikei 節の TargetRange）の内にある）だけに出す。
前は、その秘計を持ち込んでまだ使っていないときと、地点が秘計の対象になる距離の内にいるときのどちらでも出した。
説明を出さない名札は1行に縮める。
拠点 ID と地点 ID（`R1` など）を添える表示は、窓口の `ShowLabelId` を入れた人の画面だけに出る。
開発確認用なので、表に入れていない（README の「範囲」）。

名札は 160×44px（説明を出さない名札は 128×26px）で、内側の幅は約154px（1行の名札は約122px）。
1行目は高さ 20px の欄に 18px から、2行目は高さ 18px の欄に 14px から、どちらも 12px まで縮めて収める（`TextScaled` と `UITextSizeConstraint`）。
PM判断（2026-10-19 09:45）で、12px まで縮めても収まらない2行目は、縮めて収める部品でも推定超過の印に数えることにした。
同じ判断で、拠点の2行目は軍の Forces を省いて Allied・Enemy にし、秘計の地点の説明は短い案（Blocks enemy routes・Burns enemies inside）にした（仮採用）。
耐久と上限と孤立は文で残し、孤立を色だけで示すことはしない。
今の英訳案では、拠点の2行目は孤立したときに 12px でも収まらず、秘計の地点の説明は収まる見込みである（推定。README の「はみ出しの推定と対処案」）。
PM判断（2026-10-19 10時）で、孤立したときだけ Isolated を別の行へ折り返す案を仮採用した（README の「PM判断（2026-10-19 10時）の仮採用」）。
孤立していない通常時の名札は今の2行のままで、名札を約50px に高くするのは試す目安で、確定の寸法ではない。
英語の表示はまだ無いので、実画面で測るまで、`Label.Kyoten.Detail.*` の2行の推定超過は残す。

#134 の `d05558b`（PM判断 2026-10-21 19:45、本人の「耐久力80ぐらい。本陣はもっと多く」）から、伊賀1系（伊賀第1ステージ・伊賀1・敗北確認・伊賀1・軍団の帳簿）の今の所属が敵軍の拠点は、耐久の上限が通常拠点 80・本陣 120 になった（`Config.luau` の Kyoten 節の StageTaikyu。仮の値）。
味方軍の拠点と試験用ステージは、今までどおり 30・50 である。
2行目の `{taikyuMax}` は今の所属の上限で書く（文は変わらない）ので、敵軍の2行目（`Label.Kyoten.Detail.Tekigun`）の見積もりを 120/120 で数え直した。
英語の Enemy Durability 120/120 は、孤立していなくても 12px で約157px で、内側の幅（約154px）をわずかに超える見込みである（推定）。
孤立したときは 12px で約212px である（推定）。
PM判断（2026-10-19 10時）の折り返し（孤立したときだけ Isolated を下の段へ）でも、上の段の Enemy Durability 120/120 が同じく約157px で、わずかに超える見込みである。
日本語の「敵軍 耐久 120/120 孤立」は 14px で約155px で、少し縮めて収まる見込みである（推定）。

| ID（仮） | 画面 | 日本語 | 英訳案 | 差込変数 | 出典 | 状態 | 備考 |
|---|---|---|---|---|---|---|---|
| `Label.Kyoten.Detail.Mikatagun` | 拠点の名札と固定札の2行目（味方軍の拠点） | 味方軍 耐久 {taikyu}/{taikyuMax} 孤立 | Allied Durability {taikyu}/{taikyuMax} Isolated | `{taikyu}` 耐久（端数は切り上げ）、`{taikyuMax}` 耐久の上限 | `src/shared/LabelSentaku.luau:162,546,550`（`76ef647` の時点。2行目を組むのは `src/shared/LabelSentaku.luau:525,527`、固定札の RichText は `src/client/Controllers/LabelSentakuController.luau:203-206`） | 訳案 | 「 孤立」は孤立したときだけ足す（英語も「 Isolated」）、`76ef647` から2行目を部分（軍の名前・耐久・今の耐久・上限・孤立。`LabelSentaku.kyotenDetailParts`）に分けて組み、固定札では部分ごとに色を変える RichText で出す（つなげた文は同じ。README の「直した文言」）、軍は Forces を省いて Allied にした（PM判断 2026-10-19 09:45 で仮採用。前の案の Allied Forces Durability … は 12px でも約240px）、耐久と上限と孤立は文で残す（孤立を色だけで示さない）、孤立したときだけ Isolated を別の行へ折り返す（PM判断 2026-10-19 10時で仮採用。通常時は2行のまま、名札を約50px に高くするのは試す目安で確定の寸法ではなく、固定札の高さと折り返しは別に測る）、`38641dd` から中にいる拠点の固定札にも、`e3c1abe` から省スペース版の固定札にも出す、推定超過（実画面で測るまで残す。名札の2行目は約154px・高さ 18px の欄で 14px から 12px まで縮める、英語は孤立したとき 12px でも約192px、孤立なしは約138px で約13px に縮めて収まる、日本語は 14px で約152px。固定札の2行目は約184px・高さ 18px の欄で 14px から 12px まで縮める、英語は孤立したとき 12px でも約192px、孤立なしは 14px で約161px で縮めずに収まる、日本語は 14px で約152px。省スペース版の固定札の2行目は 124px・高さ 16px の欄で 14px から 12px まで縮める、英語は孤立なしでも 12px で約138px で収まらない、日本語は Studio で測って 14px で 114px（孤立あり、2026-10-20）） |
| `Label.Kyoten.Detail.Tekigun` | 拠点の名札と固定札の2行目（敵軍の拠点） | 敵軍 耐久 {taikyu}/{taikyuMax} 孤立 | Enemy Durability {taikyu}/{taikyuMax} Isolated | `{taikyu}` 耐久（端数は切り上げ）、`{taikyuMax}` 今の所属の耐久の上限（`d05558b` から伊賀1系の敵軍の拠点は通常拠点 80・本陣 120、試験用ステージは 30・50） | `src/shared/LabelSentaku.luau:163,546,550`（`76ef647` の時点。2行目を組むのは `src/shared/LabelSentaku.luau:525,527`、固定札の RichText は `src/client/Controllers/LabelSentakuController.luau:203-206`） | 訳案 | 「 孤立」は孤立したときだけ足す（英語も「 Isolated」）、`76ef647` から2行目を部分に分けて組み、固定札では部分ごとに色を変える RichText で出す（つなげた文は同じ）、軍は Forces を省いて Enemy にした（PM判断 2026-10-19 09:45 で仮採用。前の案の Enemy Forces Durability … は 12px でも約244px）、耐久と上限と孤立は文で残す（孤立を色だけで示さない）、孤立したときだけ Isolated を別の行へ折り返す（PM判断 2026-10-19 10時で仮採用。通常時は2行のまま、名札を約50px に高くするのは試す目安で確定の寸法ではなく、固定札の高さと折り返しは別に測る）、`38641dd` から中にいる拠点の固定札にも、`e3c1abe` から省スペース版の固定札にも出す、推定超過（実画面で測るまで残す。`d05558b` から耐久 120/120 で数えた。名札の2行目は約154px・高さ 18px の欄で 14px から 12px まで縮める、英語は孤立したとき 12px でも約212px、孤立なしも 12px で約157px でわずかに超え、折り返した上の段も同じく超える、日本語は 14px で約155px で少し縮めて収まる。固定札の2行目は約184px・高さ 18px の欄で 14px から 12px まで縮める、英語は孤立したとき 12px でも約212px、孤立なしは 14px で約184px で少し縮めて収まる、日本語は 14px で約155px。省スペース版の固定札の2行目は 124px・高さ 16px の欄で 14px から 12px まで縮める、英語は孤立なしでも 12px で約157px で収まらない、日本語は 14px で約155px で、Studio で測った味方軍の文（見積もり約152px に対して 114px）とほぼ同じ長さ。`d05558b` の前の 50/50 では、英語は孤立したとき約196px、孤立なしは名札で約142px・固定札で約166px・省スペース版で約142px、日本語は約138px） |
| `Label.Rakuseki.Title` | 落石地点の名札の1行目 | 落石地点 | Rockfall Point | なし | `src/shared/LabelSentaku.luau:125` | 訳案 | 落石は秘計の名前の Rockfall、地点は Point（glossary.md の落石地点） |
| `Label.Rakuseki.Detail` | 落石地点の名札の2行目（今その秘計を使える地点。`6c866dd` の前は、持ち込んでいるときか近いとき） | 落石で敵の道を塞げる | Blocks enemy routes | なし | `src/shared/LabelSentaku.luau:125` | 訳案 | PM判断（2026-10-19 09:45）で仮採用した短い案、秘計の名前は1行目の Rockfall Point で読める、道は route にした（秘計の説明の `Hikei.Rakuseki.Description` は road）、英語は 14px で約151px で縮めずに収まる見込み（推定。12px なら約129px。前の案の Rockfall can block the enemy's road は 12px でも約226px）、日本語は 14px で約140px |
| `Label.Daikakei.Title` | 大火計地域の名札の1行目 | 大火計地域 | Great Fire Area | なし | `src/shared/LabelSentaku.luau:126` | 訳案 | 大火計は秘計の名前の Great Fire、地域は Area（glossary.md の大火計地域） |
| `Label.Daikakei.Detail` | 大火計地域の名札の2行目（今その秘計を使える地点。`6c866dd` の前は、持ち込んでいるときか近いとき） | 大火計で中の敵を焼ける | Burns enemies inside | なし | `src/shared/LabelSentaku.luau:126` | 訳案 | PM判断（2026-10-19 09:45）で仮採用した短い案、秘計の名前は1行目の Great Fire Area で読める、英語は 14px で約155px で、少し縮めて収まる見込み（推定。12px なら約133px。前の案の Great Fire can burn enemies inside は 12px でも約215px）、日本語は 14px で約154px |

### 中にいる拠点の固定札

#180 の `38641dd` から、中にいる拠点1つを、カメラの向きによらず画面の決まった位置の固定札（ScreenGui `KoteiFuda`）にも出す。
文は名札と同じ `LabelSentaku.kyotenText` で、1行目は拠点の名前（names.md の `Kyoten.*.Name`）、2行目は上の表の `Label.Kyoten.Detail.*` である。
固定札で増えた文言は無いので、表に行は足していない。
#182 #180 の `dec3c0e` から、固定札（通常の形と省スペース版）の枠も HUD の共通の意匠で、軍の色は左端の帯（幅 4）で示す（文と欄の幅は変わらない）。
出典は上の表と同じで、`38641dd` と `40ed1c1` では名札の文の行がずれた（README の「差分の追跡」）。
固定札も、拠点の板を出している間だけ出す。
固定札を出している拠点のワールドの名札は出さず、名札は固定札と合わせて3件までにする。
`f49ac82` から、固定札の5つの定位置（戦況の真下など）がどれも埋まる画面では、ほかの部品の縁に沿う空き領域（`FreeSpace`）にも置く。
タッチの配置では、`b0107c5` から通常の固定札も、移動のサムスティックの範囲と Gap 以上あけて置く（この節の後ろの段落）。
通常の固定札をどこにも置けない画面では、`e3c1abe` から省スペース版の固定札にする（この節の後ろの段落）。
省スペース版も置けない画面と、固定札を止めている間（`Config.luau` の LabelSentaku 節の KoteiFuda と窓口の `SetKoteiFuda`）は、中にいる拠点を今までどおりワールドの名札で出す。
省スペース版も置けないのは、PC の 640×360 などの小さい窓と、タッチの配置で安全な範囲の幅が 568 ピクセル以下か高さが 233 ピクセル以下の画面の一部である（`b0107c5` でも変わらない。README の「出る場面が変わった文言」）。
窓口の `ShowLabelId` を入れた人の固定札には、1行目に拠点 ID を添える（開発確認用。README の「範囲」）。

固定札は 200×50px で、左右の余白は 8px（内側の幅は約184px）。
1行目は高さ 20px の欄（`593a441` の前は 22px）に 18px から、2行目は高さ 18px の欄に 14px から、どちらも 12px まで縮めて収める（名札と同じ `TextScaled` と `UITextSizeConstraint`）。
タッチの配置では固定札を枠ごと縮める（`UIScale`）ので、同じ見積もりになる。
縮める倍率は `TouchLayout.koteiFudaScaleOf` の読める下限で止めた倍率で、2行目は 12〜12.8px 前後になる画面がある。
固定札の2行目の英語は、孤立していなければ 14px で約161〜166px で、縮めずに収まる見込みである（推定。敵軍の約166px は内側の幅の9割とほぼ同じ）。
`d05558b`（#134）からの伊賀1系の敵軍の 120/120 は、孤立していなければ 14px で約184px で、少し縮めて収まる見込みである（推定）。
孤立したときは 12px でも約192〜196px（敵軍の 120/120 は約212px）で、内側の幅を超える（推定）。
日本語の2行目は、孤立したときも 14px で約138〜152px で収まる。
1行目の拠点の名前は、英語で一番長い Foot of the Pass でも 18px で約155px で、縮めずに収まる見込みである（推定。names.md の「拠点」）。
固定札の文は名札と同じ文言 ID なので、推定超過の印は増やしていない（README の「はみ出しの推定と対処案」）。
固定札は名札とは別の表示なので、PM判断（2026-10-19 10時）に沿って、名札の約50px の案をそのまま固定札の寸法に流用しない。
固定札の英語の高さと折り返しは、英語を出す段階で名札とは別に測って決める。

#182 の `593a441`（PM判断 2026-10-22 朝。10/21 20:52 の転記仕様の「固定札は陣営の左帯＋名前＋耐久ゲージ/実数」）から、通常の固定札の2行の下に、拠点の軍の色の細い耐久のゲージ（太さ 3px）を出す。
ゲージは形と色だけで、文字は出さない（長さは2行目の耐久の数と同じ値の割合。`LabelSentaku.taikyuWariaiOf`）。
札の大きさ 200×50px・内側の幅・2行の文と文字の大きさは変えず、上の余白を 5px から 4px、1行目の欄の高さを 22px から 20px に詰めて、2行目の下に 2px あけてゲージを置く（下の縁との間は 3px）。
1行目は 18px から縮めるので、20px の欄でも見積もりは変わらない。
省スペース版には出さない。
50px の高さは2行とゲージで埋まるので、英語で孤立したときに Isolated を折り返して3行にするなら、ゲージの置き場所も合わせて決める（README の「PM判断（2026-10-19 10時）の仮採用」の #180 の固定札）。

#182 の `76ef647`（PM判断 2026-10-22 朝。本人の資料の A「墨斬り」と並べた見比べ）から、固定札（通常の形と省スペース版）の2行目は、軍の名前を軍の文字の色、「耐久」と「/{上限}」を金属の色、今の耐久を白、「孤立」を薄い赤にした RichText で出す（`LabelSentakuController.luau` の `koteiDetailOf`）。
部分は `LabelSentaku.kyotenDetailParts` で、つなげるとワールドの名札の2行目と同じ文になる（名札は今までどおり1つの色の文）。
文・文字の大きさ・欄は変わらないので、見積もりは変わらない（2026-10-20 に Studio で測った日本語の 114px は RichText の前の値で、色だけの違いなので同じ幅の見込み。測り直していない）。
英語も軍・Durability・数・Isolated の順で、部分の並びは同じである。
翻訳の表では、文ごと1つの Key にして色の札（`font` のタグ）を訳文に持たせるか、部分ごとの Key（軍の名前・耐久・孤立）にするかを決める必要がある（README の「決めること」）。

`e3c1abe` から、通常の固定札をどこにも置けない画面では、幅・高さ・内側の余白を詰めた省スペース版の固定札にする（#180 の PM判断 2026-10-20 07:30）。
2行と文は通常の固定札と同じで、省スペース版で増えた文言は無い。
置き場所は通常の固定札と同じ順に、同じ部品と余白で試す（`b0107c5` からは、タッチの配置ではどちらもサムスティックの範囲に重ねない）。
安全な範囲が 560×240・567×261・568×262 の一番低いスマホの横画面と、`b0107c5` からの 640×302 のスマホでは、下の段の真ん中（左下の体力の枠とチャージ攻撃のボタンの間）に置く。
PC では、通常の固定札を置けない 760×480・900×420 などの窓で、縮めずに出す。
667×317・667×375 のスマホ、PC の 780×500 の窓、1179×761 のタブレットは、通常の固定札のままである（667×317 の置き場所は `b0107c5` で変わった。次の段落）。
窓口の `SetKoteiFuda` の `compact` を入れた人の画面では、どの画面でも省スペース版の形にする（置き場所は変えない。開発確認用）。

`b0107c5` から、タッチの配置では通常の固定札も、省スペース版と同じく移動のサムスティックの範囲と Gap 以上あけて置く（#180 の PM判断 2026-10-20 朝）。
サムスティックの範囲は、画面の左から幅の4割で、上から高さの3分の1より下である。
`40ed1c1` までは通常の固定札はこの範囲に重ねてよく、667×317 のスマホでは下の段の真ん中の固定札が範囲に約19px 入っていた。
今は範囲の外の空き領域に通常の固定札を置き、置けなければ省スペース版にする。
安全な範囲が 667×317・750×311・814×351 のスマホとタッチの配置の 780×500 では、画面の中ほどの、部隊の詳細と攻撃のボタンの間に置く。
667×317 では、部隊の詳細の下で、チャージ攻撃と通常攻撃のボタンの上になる。
800×302 のスマホでは、戦況の下で、左上の秘計のボタンの右に置く。
640×302 のスマホは範囲の外に通常の固定札を置けず、省スペース版になった（上の段落）。
範囲から Gap 以上離れていた画面（667×375 のスマホ、1179×761 のタブレット、一番低いスマホの省スペース版など）と、PC の窓の置き場所は変わらない。
固定札の大きさ・文字の大きさ・縮める倍率は変えていないので、英語と日本語の見積もりは変わらない（README の「出る場面が変わった文言」）。

省スペース版は 132×38px（縮める前）で、左右の余白は 4px（内側の幅は 124px）、上下の余白は 2px。
1行目は高さ 18px の欄に 16px から、2行目は高さ 16px の欄に 14px から、どちらも 12px まで縮めて収める（通常の固定札と同じ `TextScaled` と `UITextSizeConstraint`）。
タッチの配置では、通常の固定札と同じ倍率で枠ごと縮める（`UIScale`）。
一番低いスマホの横画面と 640×302 のスマホでは倍率は約0.857 で、約113×33px になり、2行目の 14px は 12px になる。

日本語の文は、2026-10-20 に Studio のテストプレイのクライアントで測った。
2行目で一番長い「味方軍 耐久 30/30 孤立」（耐久 50/50 と同じ字数）は、倍率 1 では縮めずに 14px で 114×14px になり、内側の 124×16px の欄に収まった。
倍率 0.857 では 12px で 102×12px になり、約106.3×13.7px の欄に収まった（`TextFits` が true）。
1行目の峠のふもとは、倍率 1 では縮めずに 16px で 55×16px になり、倍率 0.857 でも収まった。
README の見積もりの決まり（日本語は文字の大きさの1倍）で数えた2行目（14px で約152px）より、測った幅は短い。

英語の2行目は、孤立していなくても 12px で約138〜142px（`d05558b` からの伊賀1系の敵軍の 120/120 は約157px）で、内側の幅 124px を超える見込みである（推定）。
孤立したときは、12px で約192〜196px（敵軍の 120/120 は約212px）である（推定）。
日本語の敵軍の 120/120（敵軍 耐久 120/120 孤立）は、見積もりで 14px で約155px で、上で測った味方軍の文（見積もり約152px）とほぼ同じ長さである（測っていない）。
1行目の Foot of the Pass は、16px で約138px で内側の幅を超えるが、約14px に縮めて収まる見込みである（推定）。
省スペース版の文も名札と同じ文言 ID なので、推定超過の印は増やしていない（README の「はみ出しの推定と対処案」）。
省スペース版の英語の並べ方（折り返し・3行など）は決めておらず、英語を出す段階で通常の固定札とは別に決める。
