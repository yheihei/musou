# ゲームページの登録内容

2026-12-12、[Creator Hub](https://create.roblox.com/dashboard/creations/experiences/10768324706/game-details) に保存（[#443](https://github.com/yheihei/musou/issues/443)）。[日本語のゲームページ](https://www.roblox.com/ja/games/115094692564083/CryptoNinja-1000-Slash) でも名前・説明・ジャンル・最大人数を確認した。アクセスは本人と共同制作者のみ。プレースの公開はしていない。

## 1. 名前

```text
CryptoNinja: 1000 Slash
```

英語・日本語のゲームページで同じ名前を使う（#148、#443）。ゲーム内のタイトル画面は 2026-12-14 に「:」を除いた。[透過ロゴと告知用の横長画像](../../assets/store/logo/README.md)。

## 2. 説明文

2026-12-23 に公開中の文と照合した。末尾の OtoLogic（CC BY 4.0）の表記は消さない（#610）。

### 英語（元の言語、604 字）

```text
Team up with your allies and take on a massive ninja army!
A ninja war action game you can play solo or in a team of up to four.

Pick your favorite ninja and capture bases alongside your allies. Switch between six Charge Attacks, and when your gauge fills, unleash your Ougi to turn the tide in one stroke! Heal your allies, hide ambush units, and master the right Stratagems for each battle to win the war!

Rescue your comrades from a burning castle, and march together to Koga Castle—

Every stage you clear begins the next chapter of the story.

Sound effects by OtoLogic (CC BY 4.0), partly edited.
```

### 日本語（手動翻訳、239 字）

```text
仲間と力を合わせて忍者の大軍に挑もう！
ひとりでも最大四人のチームでも遊べる忍者大戦アクション。

好きな忍者を選んだら、味方と一緒に拠点を取ろう。六種類のチャージ攻撃を使い分け、ゲージがたまったら奥義で一気に形勢逆転！ 仲間の体力を回復したり伏兵を潜ませたりなど、戦況にあった忍計を使いこなし戦に勝利しよう！

燃える城から仲間を救い出し、みんなで甲賀の城へ――

ステージをクリアするたびに、次の物語が始まります。

効果音：OtoLogic（CC BY 4.0）／一部編集
```

直す場所は言語で違う（2026-12-23）。

- 英語は[開始プレースの基本設定](https://create.roblox.com/dashboard/creations/experiences/10768324706/places/115094692564083/configure)。翻訳の画面で英語を開いても保存できない
- 日本語は[翻訳の画面](https://create.roblox.com/dashboard/creations/experiences/10768324706/localization/translation?activeTranslationKey=ja)の「詳細」
- 「ゲームの詳細」の説明欄は、画面が日本語だと日本語の訳が出る。そのまま保存すると英語を上書きするおそれがあるので使わない（保存は試していない）

日本語の長文案は 2026-12-12 の保存時の審査で差し戻されたため、遊び方と物語に絞った。Meshy の表記は、今の説明文にもゲーム内にもない（ゲーム内は 2026-12-14 に消した）。初回のステージ数は明記せず、勝つと次の面が開くことを伝えた。

## 3. ゲームの詳細と翻訳

| 欄 | 保存内容・確認範囲 |
|---|---|
| Promotional Text | `Solo & Co-op` |
| ジャンル | Action / Battlegrounds & Fighting（戦場・戦闘）。画面では次の変更は 2027-01-11 以降 |
| 開始プレース | 115094692564083。最大人数を 50 → 4 に変更（#4）。組の初期人数は従来どおり 1 |
| 言語 | 元の言語を英語に変更し、日本語の名前と説明を手入力。自動翻訳は利用不可の表示でオフのまま。ゲーム内は引き続き `Moji.luau` で出し分ける |
| 説明に載せる端末 | PC、スマホ、タブレット。実物のゲームパッド・Console・VR は未確認のため説明には含めていない |
| [詳細設定](https://create.roblox.com/dashboard/creations/experiences/10768324706/advanced-settings) の現状 | デスクトップ、モバイル、タブレット、VR が有効。コンソールは無効。VR は未検証のため、公開前に対象に含めるか確認する |
| 公開設定の現状 | 全地域、年齢の手動制限なし、無料プレイ。おすすめからの除外とプライベートサーバーはオフ。年齢は[既存の区分と実際の表示](content-rating.md)も確認する |

## 4. 掲載画像

2026-12-14、[詳細ページの画像](https://create.roblox.com/dashboard/creations/experiences/10768324706/places/115094692564083/thumbnails)を差し替えた（本人の指示。#443）。日本語のゲームページで 7 枚の読み込みを確認し、順番と英語の代替テキストを保存後に照合した。3〜6 は[伊賀4 のマルチプレイの録画](../../assets/store/screens/README.md#伊賀4-のマルチプレイの録画から2026-12-14)から切り出した日本語の画面。

2026-12-26、古い出撃準備の画面を外し、今の[ステージ選択](../../assets/store/screens/README.md#ステージ選択2026-12-26)を先頭に置いた（本人の指示。表紙は 2 枚目へ下がった）。保存後に公開側の API で 7 枚の順番・審査・代替テキストを照合した。

| 用途 | 画像 | アセット ID |
|---|---|---|
| [アイコン](https://create.roblox.com/dashboard/creations/experiences/10768324706/places/115094692564083/icon) | [刃の顔](../../assets/store/icon/face.png) | `85528479380894` |
| 詳細 1 | [ステージ選択](../../assets/store/screens/10-stage-select.jpg) | `107019897109244` |
| 詳細 2 | [ロゴ入りの表紙](../../assets/store/title/cover-1920x1080.jpg) | `107191160306089` |
| 詳細 3 | [300撃破](../../assets/store/screens/09-iga4-300-kos.jpg) | `102290792528913` |
| 詳細 4 | [会話](../../assets/store/screens/05-iga4-kaiwa.jpg) | `118849231591728` |
| 詳細 5 | [伏兵](../../assets/store/screens/07-iga4-fukuhei.jpg) | `78885643689159` |
| 詳細 6 | [雨乞いの成功](../../assets/store/screens/08-iga4-ame.jpg) | `137789262790118` |
| 詳細 7 | [刃とカルマ](../../assets/store/thumbnail/warning.png) | `135499131709010` |

1. The stage select screen with four illustrated Iga stages: a ninja with a hawk at a moonlit gate, a burning castle, a castle siege, and a gunfight in the rain.
2. Jin clashes with the horned Atoza as Iga ninja charge in and the fox-masked Kohaku looms before the moon, beside the CryptoNinja 1000 Slash logo.
3. A 300 KO banner flashes across the screen as Jin's explosions blow away a crowd of enemy ninja.
4. Ganzi and Rei stand by a shrine light while Atoza speaks in a story scene.
5. Enemies spring an ambush in tall grass. Karma calls out as Jin and Torika rush to save three allies.
6. Rain pours over the battlefield after Ganzi's prayer succeeds, and Jin stands before a heap of fallen enemies.
7. Jin faces a white-haired ninja. A glowing red circle marks the reach of the next attack.

- API で上げた画像は Open Use でないと詳細ページに登録できない。2〜6 は本人の了承を得て Open Use にした（元には戻せない）。Creator Hub の詳細ページのタブから上げた画像（1・7）は、Open Use の操作なしで登録できた。上げると先頭に入り、保存を押さなくても公開側に出る
- 差し替えは Studio MCP の `open_cloud_invoke` で `PATCH /assets/v1/assets/<プレースの ID>?updateMask=previews`。全部の画像を並べ直して送る。受け付けた後の成否は operation で見る
- 外した画像は消していない: [2 人での出撃準備](../../assets/store/screens/06-lobby-party.jpg) `136831272224987`、刃と大軍 `97965870254881`、打ち上げ `99390702524116`、100撃破 `117871325403792`、伊賀3 `88923833456243`

ホームは 3 枚を出し分ける（2026-12-17、本人が[ホームのサムネイル](https://create.roblox.com/dashboard/creations/experiences/10768324706/places/115094692564083/thumbnails)に上げた。審査は 3 枚とも Approved）。

| ホーム | 画像 | アセット ID |
|---|---|---|
| 有効 | [ロゴ入りの表紙](../../assets/store/title/cover-1920x1080.jpg) | `127916960228753` |
| 有効 | 「:」付きの刃と大軍 | `80040259278220` |
| 有効 | 刃とカルマ | `72277983523815` |
| 無効 | 刃と大軍（前の版） | `105179052457138` |

12/14 の「刃と大軍は新しい表紙へ替える」は、表紙を足して刃と大軍も残す形になった。非公開中のため、おすすめ欄での実配信は未確認。ゲーム内のタイトル背景は[ロゴなしの絵](../../assets/store/title/README.md)を使う。

伊賀4 を初日から含めるかは #417・#445 で確認する。現状のコードは伊賀3 に勝つと伊賀4 が開く。

### 動画（手元の候補、未掲載）

[ビデオの登録画面](https://create.roblox.com/dashboard/creations/experiences/10768324706/places/115094692564083/videos) はバーチャル空間が非公開の間アップロードできない。公開操作・投稿はしていない。

- `CryptoNinja_1000_Slash_Gameplay.mp4`。伊賀3 のプレイ録画 7 カット。元のゲーム音、通常速度、字幕や宣伝文の追加なし。元の画角を保ち、左右に暗い余白を置いた
- H.264、1280×720、60 fps、1,407 フレーム、AAC 48 kHz、映像・音声とも 23.45 秒。32,708,270 バイト。全編デコード、各カットの両端、音のつなぎを確認
- ゲームの版や UI が変わった場合は、掲載前に映像と公開版の差を再確認する。[Roblox の動画ガイドライン](https://create.roblox.com/docs/production/publishing/thumbnails#videos)

### 翻訳での注意

遊ぶ人が自分の設定で自動翻訳を入れていると、作者が切っていても名前・説明・ゲーム内の文が訳される。
ゲームの画面は `AutoLocalize` を false にして防いでいる（`src/client/GengoKanri.luau:124`、頭の上の札は `src/shared/MojiFuda.luau:17`）。
ワールドの札のうち、攻城兵器の名前（`HeikiService.luau`）、罠の札（`WanaService.luau`）、部隊の目印（`ButaiService.luau`）は、この 2 つを通っていない。機械の訳が当たるかは試していない。

## 確かめた所

「コード」は main を読んだだけ、「Studio」はテストプレイの記録、「実機」は本人が本物の端末で遊んだ記録。
実機の記録が、どのサーバーでどの版を遊んだものかは書き残していない。公開サーバーでの保存と 2 人以上の移動は未確認（#78）。

| 説明の文 | 根拠 | どこまで |
|---|---|---|
| Cut through hundreds of enemies | 伊賀1 の自動の通しで、ソロの撃破が 443 と 533、4 人の合計が 1303（[#134](https://github.com/yheihei/musou/issues/134#issuecomment-6886245691)、2026-11-14）。同時に出る敵味方の下忍は最大 160 体（`Config.luau:7419`） | Studio |
| a team of up to four | `Config.luau:3848`（`MaxMembers = 4`）。人数の上限は初め 1 人で、リーダーが出撃前の画面で 4 人まで増やす（`src/client/Selection/MakiObi.luau`、#191）。同じ #134 で 4 クライアントの通し | Studio。本番で 2 人以上が戦場へ移る所は未確認（[checklist.md](checklist.md)、#78・#137） |
| PvE | プレイヤーの攻撃は敵軍にだけ当たる（`src/server/Services/CombatService.luau` の頭） | コード |
| capture bases | `docs/design.md`「拠点・兵站線・支配エリア」、`KyotenService.luau` | Studio |
| six charge attacks・block and counter・Ougi の間は無敵 | README「遊び方」、`Combo.luau`・`GuardCounter.luau`・`CombatService.luau` | コード |
| 4 人の忍者と武器 | `Characters.luau:86`〜`:123`（`playable = true` は 4 人だけ）、英名は `MojiHyoNames.luau:7`〜`:10` | コード |
| 勝つと次が開く | `Stages.luau` の `Iga1`・`Iga2Shin`・`Iga3`・`Iga4`（`order` 1〜4 と `next`）、`Progress.luau` | Studio（伊賀3 の勝利 → 伊賀4 が開く → 伊賀4 の勝利。[#417](https://github.com/yheihei/musou/issues/417)、2026-12-11。段は窓口で送った） |
| 1 風魔の襲撃 | `Stages.luau` の `Iga1`（風魔襲来） | Studio（#134 の自動の通しで勝利）。スマホ実機は [#145](https://github.com/yheihei/musou/issues/145#issuecomment-6385502699) で勝つ所まで遊んだが、ステージの名前は書いていない |
| 2 仲間を救って燃える城から脱出 | `Dankai.luau:510` からの段（`Kyushutsu`・`Dasshutsu`） | Studio（体力を戻しながらの通しで、脱出して勝利。[#159](https://github.com/yheihei/musou/issues/159#issuecomment-7332950789)、2026-12-02） |
| 3 攻城兵器を守って甲賀の城を攻める | `Dankai.luau:674` からの段（`Kojo`・`Honmaru`）、`Heiki.luau:188`〜`:217` | 実機（スマホ。[#319](https://github.com/yheihei/musou/issues/319)、2026-12-07） |
| 未掲載の伊賀4 | `Dankai.luau:893` からの段、`Tobidogu.luau` | Studio（#417）。スマホ実機の重さは未確認（#455） |
| 3 of 9 stratagems と 3 つの例 | `Hikei.luau` の `MOCHIKOMI_MAX`・`ORDER`、最初から全部選べる（`JukurendoService.luau` の `getLearned`）、文は `MojiHyoHikeiTokugi.luau`。例は場所を選ばない 3 つ（伏兵・鬼神化・全軍補給）にした。落石は伊賀1・2、大火計は伊賀1 でしか使えない（`Haichi.luau` の `rakusekiChiten`・`daikakeiChiiki`） | コード |
| computer, phone, or tablet | `TouchControlsController.luau`、[#145](https://github.com/yheihei/musou/issues/145#issuecomment-6385502699)・[#204](https://github.com/yheihei/musou/issues/204#issuecomment-7250313991)・[#15](https://github.com/yheihei/musou/issues/15#issuecomment-7484347784) | 実機（スマホとタブレット）。パソコンは Studio |

まだ遊べないので書かなかったもの。甲賀・風魔・雑賀のストーリー（#157・#160・#161）と、伊賀以外の操作キャラクター（#153）。

## 公開前に残っている確認

- 現在の [Studio のコピー](checklist.md#プレースの大きさ) はロビーと伊賀 1〜4 を収録。公開する版を替えたら区画の欠落（`KukakuMissing`）がないか照合し直す
- 2 人以上で本番の戦場へ移れるか（#78・#137）。駄目なら、日英の説明と Promotional Text から協力プレイを外す
- クランの英名（Fuma・Koga・Saika）の確認（#395）。変わったら英語の説明も直す

## #437 で参照した仕様（2026-12-12）

| 項目 | 今の内容 | 出典 |
|---|---|---|
| 説明文の長さ | 公式の案内に「1000 character count」とある。最初の約 160 字が、検索結果とスマホアプリの折りたたみで見える。この案内は「実験中、一部の作者向け」の但し書きつき | https://create.roblox.com/docs/production/publishing/descriptions |
| 説明文の書き方 | 1 文目で何のゲームか書く。関係する言葉は入れ、繰り返しと無関係な言葉は避ける（表示が下がることがある） | https://create.roblox.com/docs/production/publishing/publish-experiences-and-places |
| ジャンル | 17 種。1 つ選び、サブジャンルは任意。変更は 30 日に 1 回。Roblox が直すことがあり、異議を出せる | https://create.roblox.com/docs/production/publishing/experience-genres |
| Promotional Text | 2026-11-03 からベータで、全部の作者が使える。出る場所と見た目は変わることがあり、今は一部の人にだけ見える | https://devforum.roblox.com/t/beta-promotional-text/4973915 |
| 自動翻訳 | Experience Information は名前と説明、Experience Strings & Products はゲーム内の文。言語ごとに切り替える。文字数 × 言語数で枠を使う。18 言語 | https://create.roblox.com/docs/production/localization/automatic-translations |
| 元の言語と手入力の訳 | 元の言語の既定はアカウントの言語。手入力の訳がいつも優先される | https://create.roblox.com/docs/production/localization |
