# ゲームページの文案

Creator Hub の Publish Settings > Game Details に、上から順に貼る（入れるのは本人。#443）。
2026-12-12 の main（`eb851289`）の中身と、同じ日の公式ページで書いた（#437）。

## 1. 名前

```text
CryptoNinja: 1000 Slash
```

本人の決定（2026-11-26）。変えない。

## 2. 説明文

英語 942 字（改行を含む。公式の目安は 1000 字。980 字あたりで切れたという古い報告があるので、余らせた）。1 文目は 137 字（目安は約 160 字まで）。

```text
CryptoNinja: 1000 Slash is a ninja action game where you cut down hundreds of enemies in one battle, solo or in a co-op party of up to 4.

Every battle is PvE. Two clans fight over bases across the map, and you fight for yours. Combo length decides which of six charge attacks you get. Block, counter, and fill your gauge to use your ninja's Ougi. Nothing can hurt you while it lasts.

Choose your ninja:
- Jin, shuriken and fire
- Torika, poison shuriken
- Sekishusai, katana
- Kana-Oni, one huge blade

Clear 4 story stages. Each win unlocks the next.
1. Drive back a raid by the Fuma clan
2. Save your friends and escape a burning castle
3. Guard the siege weapons and storm Koga Castle
4. Take on the gunners of Saika Mountain

Bring up to 3 of 9 stratagems. Hide troops for an ambush, power up in Demon Form, or restore health to your whole party.

Play on computer, phone, or tablet.

Some 3D models and animations were made with Meshy.
```

日本語訳（本人が読むため。5 の日本語の手入力にも使える）。

```text
CryptoNinja: 1000 Slash は、1 回の戦いで何百もの敵を斬り倒す忍者アクション。1 人でも、最大 4 人の協力プレイでも遊べる。

戦いはすべて PvE。2 つのクランがマップ中の拠点を奪い合い、自分のクランのために戦う。コンボの長さで、6 種類のチャージ攻撃のどれが出るかが決まる。防いで、反撃して、ゲージを溜めて忍者ごとの奥義を放つ。奥義の間は無敵。

忍者を選ぶ:
- 刃。手裏剣と火
- 酉花。毒手裏剣
- 石舟斎。刀
- 金鬼。巨大な刃 1 本

ストーリーは 4 ステージ。勝つと次が開く。
1. 風魔のクランの襲撃を退ける
2. 仲間を救い、燃える城から脱出する
3. 攻城兵器を守り、甲賀の城を攻め落とす
4. 雑賀の山の鉄砲隊に挑む

秘計は 9 種類から 3 つまで持ち込める。兵を潜ませて奇襲する、鬼神化で強くなる、パーティー全員の体力を回復する。

パソコン、スマホ、タブレットで遊べる。

3D モデルとモーションの一部は Meshy で作成。
```

### 入れたもの・入れなかったもの

- Meshy の 1 行は入れる。[設計メモ](../design.md)の「Meshy と fal」が、説明欄かクレジットに書くと決めている。ゲーム内のクレジットは OtoLogic の 1 行だけで、Meshy の表記が無い。fal 経由で作ったモデルは無料プラン（CC BY 4.0、表記が要る）に当たるかがはっきりしない
- ゲーム内のクレジットに Meshy を足したら、この行は消してよい
- ゲームパッドは書かない。割り当てはコードにあるが、本物のコントローラーで遊んだ記録が見つからない。試した後は、端末の行を `Play on computer, phone, or tablet. Gamepads work too.` に替える（19 字増える）
- 操作の一覧とハッシュタグは書かない（公式の案内が勧めていない）
- 英語で遊べるとは書かない。伊賀3 の画面の文字と台詞に日本語が残る（#420・#421）

## 3. Promotional Text（ベータ）

```text
Solo or 4-Player Co-op
```

日本語訳は「ソロか 4 人協力」。名前の近くに出る短い補足の欄で、入れなくてもよい。
更新を出した時は、ステージや新しい忍者の名前に替える。

## 4. ジャンルと対応端末

| 欄 | 案 | 理由 |
|---|---|---|
| Genre | Action | 公式の説明が「体を使う挑戦と素早い反応。ふつうは戦闘を含む」 |
| Subgenre | Battlegrounds & Fighting | 公式の説明が「2 人以上のキャラクターの戦闘が中心。いろいろな戦闘の仕組みがある」。Action の残り 2 つ（Music & Rhythm、Open World Action）は合わない |
| 端末 | Computer・Phone・Tablet を入、Console・VR を切 | スマホとタブレットは本人が実機で遊んだ。Console と VR の記録は無い |

RPG の Action RPG は選ばない。能力値や装備の成長が無い。
ジャンルは 30 日に 1 回しか変えられない。

## 5. 自動翻訳

Creator Hub の Audience > Localization で入れる。

| 設定 | 案 | 理由 |
|---|---|---|
| Source Language | English | 貼る文が英語。既定はアカウントの言語なので、日本語になっていないか先に見る |
| Experience Information（名前と説明）の自動翻訳 | 入 | 英語と日本語以外の人にも説明が読める。ゲーム内の文には触らない。名前と説明は 1 つの設定なので、名前も機械の訳になる。名前を英語のままにしたい言語は、名前だけ手で入れる |
| 日本語の名前と説明 | 手で入れる | 手入力の訳は自動翻訳より優先される。説明は 2 の日本語訳を貼る。名前は下の「決めること」の 1 |
| Automatic Text Capture（Capture text from experience UI while users play） | 切 | ゲーム内の文は自前の表（`src/shared/Moji.luau`）が日本語と英語を出し分ける。入れると、画面の文が Roblox の表に溜まり、機械の訳と二重になるおそれがある |
| Experience Strings & Products の自動翻訳 | 全部の言語で切 | 同上 |
| Use Translated Content | 画面で見て決める | 公式は、訳を出すための設定と書いている。切った時に名前と説明の訳まで止まるかは未確認。止まるなら入れる（上の 2 つが切なら、ゲーム内の訳は増えない） |

切っても残ること。
遊ぶ人が自分の設定で自動翻訳を入れていると、作者が切っていても名前・説明・ゲーム内の文が訳される。
ゲームの画面は `AutoLocalize` を false にして防いでいる（`src/client/GengoKanri.luau:124`、頭の上の札は `src/shared/MojiFuda.luau:17`）。
ワールドの札のうち、攻城兵器の名前（`HeikiService.luau`）、罠の札（`WanaService.luau`）、部隊の目印（`ButaiService.luau`）は、この 2 つを通っていない。機械の訳が当たるかは試していない。

## 確かめた所

「コード」は main を読んだだけ、「Studio」はテストプレイの記録、「実機」は本人が本物の端末で遊んだ記録。
実機の記録が、どのサーバーでどの版を遊んだものかは書き残していない。公開サーバーでの保存と 2 人以上の移動は未確認（#78）。

| 説明の文 | 根拠 | どこまで |
|---|---|---|
| cut down hundreds of enemies in one battle | 伊賀1 の自動の通しで、ソロの撃破が 443 と 533、4 人の合計が 1303（[#134](https://github.com/yheihei/musou/issues/134#issuecomment-6886245691)、2026-11-14）。同時に出る敵味方の下忍は最大 160 体（`Config.luau:7419`） | Studio |
| co-op party of up to 4 | `Config.luau:3848`（`MaxMembers = 4`）。人数の上限は初め 1 人で、リーダーが出撃前の画面で 4 人まで増やす（`src/client/Selection/ZenmenNinzu.luau`、#191）。同じ #134 で 4 クライアントの通し | Studio。本番で 2 人以上が戦場へ移る所は未確認（[checklist.md](checklist.md)、#78・#137） |
| PvE | プレイヤーの攻撃は敵軍にだけ当たる（`src/server/Services/CombatService.luau` の頭） | コード |
| fight over bases | `docs/design.md`「拠点・兵站線・支配エリア」、`KyotenService.luau` | Studio |
| six charge attacks・block and counter・Ougi の間は無敵 | README「遊び方」、`Combo.luau`・`GuardCounter.luau`・`CombatService.luau` | コード |
| 4 人の忍者と武器 | `Characters.luau:86`〜`:123`（`playable = true` は 4 人だけ）、英名は `MojiHyoNames.luau:7`〜`:10` | コード |
| 4 story stages・勝つと次が開く | `Stages.luau` の `Iga1`・`Iga2Shin`・`Iga3`・`Iga4`（`order` 1〜4 と `next`）、`Progress.luau` | Studio（伊賀3 の勝利 → 伊賀4 が開く → 伊賀4 の勝利。[#417](https://github.com/yheihei/musou/issues/417)、2026-12-11。段は窓口で送った） |
| 1 風魔の襲撃 | `Stages.luau` の `Iga1`（風魔襲来） | Studio（#134 の自動の通しで勝利）。スマホ実機は [#145](https://github.com/yheihei/musou/issues/145#issuecomment-6385502699) で勝つ所まで遊んだが、ステージの名前は書いていない |
| 2 仲間を救って燃える城から脱出 | `Dankai.luau:510` からの段（`Kyushutsu`・`Dasshutsu`） | Studio（体力を戻しながらの通しで、脱出して勝利。[#159](https://github.com/yheihei/musou/issues/159#issuecomment-7332950789)、2026-12-02） |
| 3 攻城兵器を守って甲賀の城を攻める | `Dankai.luau:674` からの段（`Kojo`・`Honmaru`）、`Heiki.luau:188`〜`:217` | 実機（スマホ。[#319](https://github.com/yheihei/musou/issues/319)、2026-12-07） |
| 4 雑賀の山の鉄砲隊 | `Dankai.luau:893` からの段、`Tobidogu.luau` | Studio（#417）。スマホ実機の重さは未確認（#455） |
| 3 of 9 stratagems と 3 つの例 | `Hikei.luau` の `MOCHIKOMI_MAX`・`ORDER`、最初から全部選べる（`JukurendoService.luau` の `getLearned`）、文は `MojiHyoHikeiTokugi.luau`。例は場所を選ばない 3 つ（伏兵・鬼神化・全軍補給）にした。落石は伊賀1・2、大火計は伊賀1 でしか使えない（`Haichi.luau` の `rakusekiChiten`・`daikakeiChiiki`） | コード |
| computer, phone, or tablet | `TouchControlsController.luau`、[#145](https://github.com/yheihei/musou/issues/145#issuecomment-6385502699)・[#204](https://github.com/yheihei/musou/issues/204#issuecomment-7250313991)・[#15](https://github.com/yheihei/musou/issues/15#issuecomment-7484347784) | 実機（スマホとタブレット）。パソコンは Studio |

README には秘計が 8 種とあるが、2026-12-12 に全軍補給（#524）が入って 9 種になった。説明はコードの数で書いた。
まだ遊べないので書かなかったもの。甲賀・風魔・雑賀のストーリー（#157・#160・#161）と、伊賀以外の操作キャラクター（#153）。

貼る前に残っていること。

- 公開するプレースに 4 ステージの区画が入っているか。無いステージは出撃を断る（`KukakuMissing`）
- 2 人以上で本番の戦場へ移れるか（#78・#137）。駄目なら、説明の 1 文目と Promotional Text から協力プレイを外す
- クランの英名（Fuma・Koga・Saika）の確認（#395）。変わったら説明の 1・3・4 も直す

## Roblox の仕様（2026-12-12 に確認）

| 項目 | 今の内容 | 出典 |
|---|---|---|
| 説明文の長さ | 公式の案内に「1000 character count」とある。最初の約 160 字が、検索結果とスマホアプリの折りたたみで見える。この案内は「実験中、一部の作者向け」の但し書きつき | https://create.roblox.com/docs/production/publishing/descriptions |
| 説明文の書き方 | 1 文目で何のゲームか書く。関係する言葉は入れ、繰り返しと無関係な言葉は避ける（表示が下がることがある） | https://create.roblox.com/docs/production/publishing/publish-experiences-and-places |
| ジャンル | 17 種。1 つ選び、サブジャンルは任意。変更は 30 日に 1 回。Roblox が直すことがあり、異議を出せる | https://create.roblox.com/docs/production/publishing/experience-genres |
| Promotional Text | 2026-11-03 からベータで、全部の作者が使える。出る場所と見た目は変わることがあり、今は一部の人にだけ見える | https://devforum.roblox.com/t/beta-promotional-text/4973915 |
| 自動翻訳 | Experience Information は名前と説明、Experience Strings & Products はゲーム内の文。言語ごとに切り替える。文字数 × 言語数で枠を使う。18 言語 | https://create.roblox.com/docs/production/localization/automatic-translations |
| 元の言語と手入力の訳 | 元の言語の既定はアカウントの言語。手入力の訳がいつも優先される | https://create.roblox.com/docs/production/localization |

確かめられなかったこと。どれも Creator Hub の画面で見れば分かる。

- 説明文の欄が実際に受け付ける上限と、改行の数え方
- Promotional Text の文字数の上限
- 対応端末の欄の場所と名前（今の docs に説明が見つからない）

## 決めること

1. 日本語のページの名前。案は英語のまま「CryptoNinja: 1000 Slash」。ゲーム内の日本語の題「クリプト忍者バトルロイヤル」は仮（#148）で、バトルロイヤルと書くと対人戦のゲームに見える
2. サブジャンルを Battlegrounds & Fighting にするか、空にするか。案は前者。30 日は変えられない
3. 最初の公開を 4 ステージで出すか（#455 の試遊の後）。伊賀4 を外すなら、説明の `4 story stages` を 3 にして 4 の行を消す
