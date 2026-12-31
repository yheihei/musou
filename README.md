# musou

三国無双ライクな Roblox アクションゲーム。
大量の下忍をコンボでなぎ倒し、奥義ゲージを溜めて奥義を放つ。

## 遊び方

PC・ゲームパッド・スマホ（横画面）で遊ぶ。割り当ては `src/shared/InputMap.luau` の対応表にある（スマホの操作ボタンは `src/client/Controllers/TouchControlsController.luau`）。

| 操作 | PC | ゲームパッド | スマホ |
|---|---|---|---|
| 通常攻撃（長押しで連続）。最大 6 段コンボで、段の中身は武器種ごとに違う | 左クリック・Z | X | 攻撃 |
| チャージ攻撃。それまでの通常攻撃の段数で C1〜C6 に変わる | 右クリック・X・E | Y | チャージ |
| ジャンプ | Space | A | 標準のジャンプボタン |
| ガード（ガード中に方向を入れると緊急回避） | Shift | L1 | ガード（ガード中にサムスティックを倒すと緊急回避） |
| 奥義。奥義ゲージを1本使って出す（最大4本まで溜まる）。発動中は無敵。刃の火遁、酉花の毒手裏剣、石舟斎の大典太乱舞、金鬼の金遁がある | Q | B | 奥義（右上の数がストックの本数） |
| 秘計 | 1〜3 | 十字キーの左・上・右 | 左上の秘計の枚 |

- 右ドラッグでカメラを回す。右クリックは、ドラッグせずに離したときだけチャージ攻撃になる
- ガードを押すと、体の向きはそのままで、カメラが体の正面の向きへ短く回る。押すたびに1回で、回る途中に視点を動かすとそちらを優先する
- ガードと長押しの通常攻撃は、割り当てのどれか（ガードは左右の Shift・L1・スマホのガード）を押している間続き、全部を離したときに終わる。窓の焦点が外れたとき・Roblox のメニューを開いたとき・チャットの入力欄を選んだとき・ゲームパッドが外れたときは離したことになり、押したまま戻ったら押し直して始める
- スマホでは、移動は Roblox 標準のサムスティック、ジャンプは標準のジャンプボタンを使う。操作ボタンは戦闘中だけ、右下（秘計の枚は左上）に出る。タブレットの戦闘中は、右下の操作ボタンを標準のジャンプボタンごと詰める
- Studio のテストプレイでマウスのクリックがタッチとして届く環境では、Z と X で攻撃する
- 戦闘中は、敵から離れて 2 秒ほど走り続けると足が速くなる（疾走。#639）。攻撃・ガード・緊急回避をするか、攻撃を受けるか、止まると元の速さに戻る
- 地上の攻撃（通常攻撃とチャージ攻撃）の最中は走らず、段ごとに決まった分だけ踏み込む。段の始めに方向を入れていればその向きへ向き直り、振る前は ±20 度、振り始めてからさらに ±10 度まで入れた方向へ向きを直す。横に入れると1段に 0.5 スタッドまで横へずれる。手裏剣を投げる段とその場で溜める・回る技はその場で止まる（値は仮。#99）
- ガード中は動けず、向きも変わらない。正面からの攻撃は被ダメージ 0、背後と側面からは通常どおり受ける。ガードを離した後は、受けた硬直が残っていても正面からも通常どおり受ける（#56）
- 緊急回避はガード中に方向を入れた向きへ動き、動き出しは無敵。続けて出すほど後隙が伸びる。ガードで受けた硬直の間に入れた方向は、硬直が明けてガードへ戻った直後に1回だけ出る。ガードを押したまま続けて受けて硬直がやり直されても、通常攻撃を押しっぱなしにしていても取り消さず、入れたときの硬直が明ける時刻に出る（ガードを離す・のけぞる・入れてから 0.4 秒たつと取り消す。方向を入れなければ出ない。#56）
- ガード中に正面から受ける瞬間（0.15 秒前〜0.25 秒後）にチャージ攻撃を押すと、成功の音とともに約 1 秒かけて受けて溜め、ガードカウンターで前方の敵を吹き飛ばす（成功から命中の 0.2 秒後まで無敵）。外れたらガードのまま。ガード中のチャージ攻撃はガードカウンターだけで、C1〜C6 はガードを離してから出す（値は仮。#56）
- 秘計は、持ち込んだ枚を1戦に1回ずつ使える。伏兵・落石・大火計・兵糧庫・爆破罠・挑発・鬼神化・大喝・全軍補給の9種がある
- 秘計は系統（武勇・知略・堅牢）に分かれ、最初から全種類を選べる（持ち込みは 3 枚まで、パーティーの中で重ねない）。成長要素（特技ツリー・巻物・熟練度）は無く、進行の報酬はクリアによる次のステージの開放だけ

## 開発環境

ソースは Rojo で管理し、Roblox Studio へ同期する。
Studio 上で直接スクリプトを編集しても Git には残らないので、必ず `src/` を編集する。

### ツールのインストール

[Rokit](https://github.com/rojo-rbx/rokit) でバージョンを固定している。

```bash
rokit install
```

Homebrew で入れる場合は `brew install rojo selene stylua lune`（バージョンは `rokit.toml` に合わせる）。

### Studio と同期する

1. Rojo プラグインを Studio に入れる（初回のみ）

   ```bash
   rojo plugin install
   ```

2. 同期サーバーを起動する

   ```bash
   rojo serve
   ```

3. Studio でプレースを開き、プラグインタブの Rojo → Connect を押す

### Lint・フォーマット・テスト・ビルド

```bash
stylua src
selene src
lune run test
rojo build -o musou.rbxl
```

`.lune`・`tools` を触ったときは `stylua .lune tools` も通す。`tools` は `selene tools` も通す。
CI（`.github/workflows/ci.yml`）で同じチェックを main への push ごとに実行する。

### 単体テスト

Roblox に依存しない計算は `src/shared` に置き、[Lune](https://lune-org.github.io/docs) でテストする。

- テストは対象と同じ場所に `*.spec.luau` で置く（`Actions.luau` なら `Actions.spec.luau`）
- spec は `default.project.json` の `globIgnorePaths` で同期とビルドから外している
- `test` と `expect` は `require("@testkit")` で読む（中身は `.lune/lib/testkit.luau`）
- `expect` で使えるのは `toBe`・`toEqual`・`toBeNear`・`toThrow`
- `src/shared` の中の `require` は文字列のパス（`require("./Config")`）で書く
- 文字列のパスは Roblox と Lune のどちらでも同じモジュールを指す
- `lune run test Actions` のように引数を渡すと、パスにその文字列を含む spec だけを実行する
- `tools` の下の Studio で流す道具の spec（`tools/place/iga1_kari.spec.luau`）も同じく実行する。道具は `game` が無いと（Lune から読むと）関数の表を返す

```lua
--!strict
local Actions = require("./Actions")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

test("定義にない文字列は拒否する", function()
	expect(Actions.isValid("Jump")).toBe(false)
end)
```

### テスト用のサーバーコマンド

動いているサーバーのサービスを、`ServerStorage.DebugCommand`（BindableFunction）から操作できる。
テストプレイ中のコマンドバー（サーバー表示）か、公開サーバーの開発者コンソールのサーバーのコマンドから呼ぶ。
`ServerStorage` はクライアントへ複製されず、公開サーバーの開発者コンソールでサーバーのコマンドを実行できるのは所有者だけ。

```lua
local DebugCommand = game:GetService("ServerStorage").DebugCommand
print(DebugCommand:Invoke("Help")) -- 登録済みのコマンドの一覧
print(DebugCommand:Invoke("SetOugiGauge", "Player1", 100))
```

- 未登録の名前を渡すと、登録済みのコマンドの一覧が返る
- コマンドが失敗したときは、エラーを投げずに失敗の内容を文字列で返す
- プレイヤーは名前（`Player.Name`）で指定する。Studio のテストプレイでは自分のユーザー名になる

Studio MCP の `execute_luau`（Server）からも `Invoke` で呼べる（2026-10-02 は Capabilities で拒否されたが、10-10 と 10-12 は通った）。
拒否されたときのために、Studio では `ServerStorage.DebugCommand` の Attribute `Request` に命令を書くと、サーバーが窓口を呼んで結果を `Response` に書く入口も残してある。

```lua
-- execute_luau（Server）の1回目で命令を書く
local HttpService = game:GetService("HttpService")
local DebugCommand = game:GetService("ServerStorage").DebugCommand
DebugCommand:SetAttribute("Request", HttpService:JSONEncode({ id = "1", args = { "DumpParty" } }))
```

```lua
-- 2回目で結果を読む（{"id":"1","results":[...]}）
return game:GetService("ServerStorage").DebugCommand:GetAttribute("Response")
```

- 入口は Studio だけで受け付ける
- `execute_luau` の中で結果を待つとタイムアウトするので、書く呼び出しと読む呼び出しを分ける
- 命令は1つずつ書き、`Response` の `id` が変わってから次を書く

コマンドは各サービスが `DebugCommand.register(名前, 引数の説明, 説明, 関数)` で登録する（`src/server/DebugCommand.luau`）。

- 名前は動詞から始める PascalCase にする（`SetOugiGauge`、`DumpParty`）
- Remote と同じ処理を呼ぶコマンドは、Remote と同じ名前にする（`SelectStage`、`Shutsugeki`）
- プレイヤーを対象にするコマンドは、1つ目の引数をプレイヤーの名前にする
- 戻り値は、何をしたかが読める文字列か、`HttpService:JSONEncode` で文字列にできる表にする

`SetKyotenGun` は拠点の軍だけを替え、その拠点にいる相手の軍の守備の隊（配置の隊と拠点兵）は残す。残った隊が拠点を取り返すので、拠点を味方軍のまま保って確かめる時（攻城兵器の護衛など。#357）は、続けて `RemoveButai <部隊 ID>` で守備の隊も消す。
兵站切断（#101）の確認は、`SetKyotenGun` で占領を変え（`BlockTsunagari` で拠点のつなぎを切り、`UnblockTsunagari` で戻す。位置が無いので境目は未確定の中点。岩の位置で確かめるのは `UseHikei` の落石）、`WarpToKyoten` か `WarpToMichi <プレイヤー名> <拠点 ID> <拠点 ID> <割合>`（1つ目の拠点から道のりの割合だけ進んだ位置）で移し、`DumpHeitanSetsudan` で読む。
軍ごとの拠点の区分（`kubun`）、孤立した拠点（`koritsu`）、プレイヤーと上忍と首領と部隊の位置（`ichi`）・切断か（`setsudan`）・区分（`kubun`）・理由（`riyu`）・いる拠点（`kyoten`）か道（`michi`）・今の能力値（`stats`）と基準（`kihon`）・体力・体に当たっている歩く速さ（`walkSpeed`）、部隊の進む速さ（`speed`）と個体の数（`kotai`）、倍率（`bairitsu`）と押す力の倍率（`oshi`）、プレースの版（`placeVersion`）が出る。
`[x z]` を渡すと、その地点の軍ごとの判定（`at`）も出る。

弱体の免除（#202。段の効果 `SetsudanMenjo`。免除の軍は孤立していない時と同じに扱う。決まりは `HeitanSetsudan.luau` の「弱体の免除」）の確認は、`DumpSetsudanMenjo <拠点 ID> [上忍 ID ...]` で、免除の軍（`menjo`）、拠点の区分・兵站線から孤立しているか（`koritsuHeitansen`）・孤立として扱うか（`koritsu`）・札の値（`fuda`。Attribute の `Koritsu`）・支配エリアを持つか（`shihaiArea`）・守備を補充できるか（`hoju`）、拠点の軍の将と部隊の切断・支配エリア・倍率を 1 回で読む（値は ASCII だけ）。掛け外しは `SetSetsudanMenjo <軍> <true|false>`（将の能力値は次の部隊を進める間隔、下忍の個体は次の見回りで変わる）。孤立として扱わないステージ（`Stages.luau` の `koritsuNashi`。#212。今は伊賀2 の `Iga2Shin` だけ）は、両軍が出撃の間ずっと免除の軍で、`DumpSetsudanMenjo` の `joji` に両軍が並ぶ（`SetSetsudanMenjo` で `false` にしても外れない。「孤立した」の台詞を出してよいかは `kyoten.koritsuShirase`）。将の大技（無双）の予兆の記録は `DumpYochoRireki [件数|reset]`（将・型・予兆の開始のサーバー時刻 `at`・長さ `nagasa`・1 つ前からの秒 `kankaku`・ほかの将の大技と重なっている数 `yocho` と `atari`）。

拠点の耐久の重なりの比較（#102）は、`SetKyotenJufuku <on|off|default>`（既定 off）で個体の撃破と交戦の計算の重なりを個体側へ寄せ、`DumpGensho` の `dedokoro`（出どころごとの兵数）と `jufuku`（`tsumi`・`kasanari`・`kazoenai`。off でも記録する）で on と off を比べる。

疾走（#639）は、`DumpShissou` で、使っているか（`yuko`）・倍率（`bai`）・フェーズ（`phase`）と、プレイヤーごと（`players`）の、疾走中か（`shissou`）・サーバーから見た体の水平の速さ（`hayasa`）・今の歩く速さ（`walkSpeed`）・入る前の続けて走った秒（`hashiri`）・戦いのそばで数え直している間か（`tatakai`）・最後に戦ってからの秒（`saigo`）・入った回数（`kaisuu`）・疾走していた秒（`byo`）・最後に解けた理由（`riyu`）を返す。`SetShissou <on|off|default>` で切り替える（off は今までの速さ、default は Config の値）。

助けた後にリーダーへ付いてくる人物（#159。`src/shared/Tsuiju.luau`、TsuijuService）は、`DumpTsuiju` で人物ごとの状態（`tsuiju`）・位置（`ichi`）・追っている相手（`aite`）・相手の近くへ直接移した回数（`utsushita`）・体力（`health`・`maxHealth`）・倒れたか（`taoreta`）・瀕死の合図を出したか（`hinshi`）・出どころごとの減った量（`hidame`。`TekiHei` 敵軍の下忍・`Sho` 敵軍の上忍と首領・`Madoguchi` 窓口）・今斬りかかっている下忍の数（`seme`）を JSON で返す。 人物が出す型の ID は `DumpTsuijuKata [キャラクター ID]` で 1 行に並べる（`KariRei=ReiKaeshi,ReiMawari,ReiNagi`。#332）。令・結・餡音・紫苑の型の表は `Config.luau` の Kata 節の MikataKojin の 1 つだけで、伊賀2 の付いてくる人物（`Tsuiju.kataListOf`）も伊賀3 の部隊の将（JoninKotaiService）も同じ口（`Kata.kojinOf`・`Kata.listOf`）から読む。伊賀3 では `UseKata KariRei ReiNagi` のように窓口で 1 つずつ出せる。上忍と首領の個体が出し始めた型の数は `DumpKataKazu [reset|キャラクター ID...]` で 1 行に並べる（#332。`src/shared/KataKazoe.luau`。`byo=60.0 KariRei=ReiKaeshi:4,ReiMawari:1,ReiNagi:5 KariYui=- ugokiNashi=0`。判定のある型も見た目だけの型も数える。人物ごとの骨の動きを書かなかった型は回数の後ろに `!` が付き、`ugokiNashi` がその合計。骨の動きの無い型を出しても個体の `UgokiMei` は前の値のまま残るので、共通の型を出していないかは `UgokiMei` でなくこの 1 行で読む）。`DumpKataKazu reset` → `SetJoninAI true` で 60 秒 → `DumpKataKazu KariRei KariYui KariAnne KariShion` で、4 人が人物の型だけを出したかを確かめる。`DumpTsuiju` の `speed` は、体の今の歩く速さ（小数 1 桁）。
体力（#159 の PM判断 2026-11-21）は `Config.luau` の `Tsuiju.Tairyoku`。誰か 1 人が 0 になると、守る人物の敗北（`GoeiShibo`）で決着する。囲まれている人物（段の表の `kakomare`。#199）は、助けられる前は体力が時間で減り（`hidame.Kakomare`）、時間の減りでも `DamageTsuiju` でも下限（`DumpTsuiju` の `kagen`）で止まって負けにならない。減る速さは人ごと（`DumpTsuiju` の `heruByo`。`Tsuiju.Kakomare` の `HeruByo`・`HitoHeruByo`）。助けた時（`SetTsuiju <キャラクターID> true` か段・制圧）に体力が上限の `TasukeModoshiRate`（5 割）より少なければそこまで戻し（`DumpTsuiju` の `tasuketaMae`・`tasuketaAto`。0 にすると戻さない）、助けた後は 0 まで減る。`DamageTsuiju <キャラクター ID> <量>` は敵の攻撃と同じ入口から減らし（`DamageTsuiju KariRei 100`）、`SetTsuijuTairyoku <キャラクター ID> <体力>` は倒れていない人の体力を決まった値にする。
`SetTsuiju <キャラクター ID> <true|false>` で、付いてくる状態を手で切り替える（`SetTsuiju KariRei true`）。
`WarpTsuiju <キャラクター ID|all> <x> <z>` で、人物の体とその部隊をワールドの位置（道の障壁の範囲の中へ寄せる）へ移す（#334 の確認用。`all` は体の出ている倒れていない全員と、同行する首領のとどまる範囲の中心・データの位置・直属の部隊。個体として出ている首領の体は動かさない。返り値は `ok KariRei,KariYui x=60 z=-4600` か `none`）。`DumpTsuijuIchi` は、位置だけを短い 1 行で返す（`iwa=<味方軍を止める落石の岩の並びの鍵。無ければ ->` に続けて、人物ごとに `<ID> <x>,<z> mok=<目指す拠点か将> butai=<部隊の位置>`、首領は `c=<中心> p=<データの位置> butai=<直属の部隊の位置>`）。付いてくる人物と同行する首領は、落とされた落石の岩にかかる道筋を、岩を除いた迂回路で歩く（#334。`MichiShohekiService.nextPointUkai` と `ButaiService.setMokutekichi` の `ukai`。岩が無い・道筋が岩にかからない間は前と同じ）。
人物は自分の部隊を率いて戦う（#197。部隊が役割 `Mamori`・`Kasei`・`Shugo` と行き先を選び、人物は部隊の位置を陣にして近くの敵軍の下忍へ近づく。`DumpTsuiju` の人物ごとの `butai` に、役割 `yakuwari`・向かっている相手の部隊 `aite`・陣が部隊の位置か `jin`・敵へ近づいているか `semeru`、全体の `butai` に、交戦をやめて追った回数 `ridatsu` と加勢へ切り替えた回数 `kasei` を出す。決まりは `docs/map/iga-2.md`）。人物の部隊（#159 の PM判断 2026-11-21 18:58。`Stages.luau` の `goeiButai`、数値は `Config.luau` の `Tsuiju.Butai`）は、囲まれている人物の部隊の兵数に下限を置ける（`Tsuiju.Kakomare.HeisuKagenRate`。今は 0 で下限なし。#159 の PM判断 2026-11-27 17:10 で 0.5 = 兵 20 にし、名札の兵数と見えている兵の数が食い違ったので同じ日の夜に戻した。割合を置くと、助けられる前は下限より下へ減らず、助けた後は 0 まで減る。`DumpTsuiju` の人物ごとの `butai.kagen`、`DumpButai` の `heisuKagen`）。付いてくる人物 1 人に兵 40 の味方軍の部隊（`Goei<キャラクター ID>`。将なし・帳簿の外・補充なし）を付ける。出撃メンバーが部隊から `SentoHani` 以内にいる間だけ交戦し、離れている間は兵が減らない。拠点の攻め手・守り手には数えない。付いてくる間は人物を追い、閉じた門の壁は越えない。名札は「<名前> 兵<残り>」。`DumpTsuiju` の人物ごとの `butai`（`heisu`・交戦待ちか `machi`・交戦の相手 `kosen`・位置 `ichi`。全滅の後は `zenmetsu`）と、全体の `butai`（足した数 `tashita`・行き先を渡した回数 `susunda`・閉じた門で止めた回数 `mon`）で読む。同行する首領ハヤテにも、同じ値の直属隊（`GoeiHayate`。兵 40・将なし・帳簿の外・補充なし。2026-11-27 の本人の指示。`TsuijuService` の `dokoButaiSusumeru`）が付き、`DumpTsuiju` の `doko.butai`（`id`・`heisu`・`aite`・`tashita`・`susunda`）で読む。

ステージの本番の体（#193 の PM判断 2026-11-21）は、`Stages.luau` のステージの `karada`（キャラクター ID → 型紙の ID）に書く。出撃のときに JoninKotaiService が `KaradaService.setStageKarada` で表を入れ替え、`KaradaService.readyBodyOf` が「窓口の代役 → ステージの体 → 自分の型紙」の順に引く（上忍と首領の個体と、付いてくる人物の体。イベントシーンの役者は替えない）。本番の体は大きくしない（`JoninKarada.scaleOf` に型紙の ID を渡す。下忍の型紙を借りるときだけ 1.2 倍）。今は `Iga2Shin` だけが持ち、仮の役 13 人（2026-11-27 に十一の砦の罠の岩爺 3 人を足した。前は 10 人）に取り込み済みの 7 体（咲耶・狐白・岩爺・令・結・餡音・紫苑）を着せる。`DumpKarada` のキャラクター ID の項目の `stage`（着せる型紙）と `stageReady`（組めたか）で読める。

仮の役の試験用の型（#194。上の「上忍と首領の個体」の項）は、`SetKariKata <on|off>` で切り替える（引数なしで今の値。返り値に仮の役ごとの型 ID が並ぶ。既定はステージごとで、出撃のたびに決め直す。伊賀2 の新しい配置 `Iga2Shin` は on、ほかは off。#194 の PM追記 2026-11-23、`Config.luau` の Kata 節の `Kari.Stage`）。出ている個体にも次に型を選ぶときから効き、on にしたときにクリップを先に読み込み、off にすると出している試験用の型をやめる。on の間は、咲耶と岩爺の仮の役の右手の代役の刀を見えなくし（on の間に出た個体も）、off で戻す。狐白の変わり身の候補の横への移動は、`DumpJoninKotai` の `kawashi`（左と右へ動ける距離 `hidari`・`migi`、選んだ側 `gawa`、動いた距離 `ugoita`、打ち切った理由 `riyu`）で読む。
1 つずつ見るには `SetJoninAI false` の後に `UseKata <仮の役の ID> <型 ID>`（off のままでも、その人物の仮の役にだけ出せる。`UseKata KariSakuya KariSakuyaNage`）。`UseKata` の 4 つ目に向き（度）を渡すと、相手の方から上から見て時計回りにその角度だけ回した向きへ出す（`UseKata KariGanzi KariGanziJutsu - 90` で相手に左側を見せる。-90 で右側、180 で背中。相手の名前を省くときは `-`。`SetJoninAI false` の間だけ）。本番の体で見るには、出撃の前に `SetKaradaDaiyaku KariSakuya Sakuya` のように体を着せる。

伊賀2 の新しい配置の七の砦の 3 人が追う境界（#159 の PM判断 2026-11-20 15:45。上の「上忍と首領の個体」の項）は、`SetOiKyokai <on|off|default>` で切り替える（既定 on。`default` で `Config.luau` の Kata 節の `OiKyokai` の `Yuko` へ戻す。引数なしで今の値。返り値に外す距離・戻す距離・境界のある個体の ID が並ぶ。サーバーを立て直すと既定へ戻る）。off の間は境界の無い個体と同じに狙う。`DumpJoninKotai` の `oiKyokai`（効かせているか `yuko`・外す距離 `deru`・戻す距離 `modoru`・最後の判断で外だったプレイヤーの名前 `soto`・出撃メンバーごとの今の軸の距離 `s`。境界の無い個体には無い）で確かめる。

伊賀2 の新しい配置（`Iga2Shin`。#159）の門（区画を東西に仕切る壁と扉。位置は `Haichi.luau` の `mon`、計算は `src/shared/Mon.luau`、置くのは MonService、数値は `Config.luau` の Mon 節）は、`SetMon <門 ID> <true|false>` で開け閉めする（`true` で開ける。開いている門を閉じると「後から閉じた門」になり、敵軍の兵站線のつながりを止め、戦闘の間は外（`kyotenA` の側）に残った出撃メンバーを 0.5 秒おきに中（`kyotenB` の側の口の内側）へ移す）。
`DumpMon` で、門ごとの開閉（`aki`）・位置・後から閉じたか（`atoKara`）・敵軍の兵站線を止めているか（`tometa`）・配置の `tojiTomeru` で止めている軍（`tojiTometa`）・プレイヤーだけが通れる門か（`playerDake`。#694。口に残る見えない板は `Workspace.Mon.<門 ID>Kotai`）・各メンバーの側（`gawa`）と、外から中へ移した記録（`kiroku`）を読める。同じ z に並べた門は 1 枚の壁に口が並ぶ（伊賀3 の搦手門・大手門・水門。門ごとの壁は隣の口との真ん中で分ける。`Mon.hashiOf`）。配置の門に `tojiTomeru`（閉じている間に止める軍）を書くと、開始時から閉じている門でも、閉じている間はその軍の部隊がそのつながりを経路に選ばない（伊賀3 は 5 つの門とも味方軍。開けると戻る。書いていない伊賀2 の門は今までどおり）。壁と扉は `Workspace.Mon` に置き（扉の Attribute の `Aki`）、プレースには保存しない。扉の見た目は、配置の門の欄 `mitame`（`Mon.mitameOf`。#371）で決める。省くと両開きの門扉（`Config.luau` の Mon 節の `Monpi`。形は `Mon.monpiOf`）、門扉にしない門は `mitame = "Ita"`（今までの、閉じて赤い板・開いて緑の透かし。今は使う門が無い）。門扉は、閉じている間は当たりの扉を濃い木の板目の扉板に見せ、扉 2 枚の飾り（鉄の帯・赤い帯・乳鋲・合わせ目）と閂を重ねる。開いている間は当たりの扉を消し、扉 2 枚を B の側（城の内側）へ開いた姿にする（口の外に収まる）。部品は `Workspace.Mon.<門 ID>Monpi` の Model にまとめ、全部、当たり・光線・接触なし（門 1 つ 22 個）。開く動き（`AkuByo` 秒）と衝車の打つ揺れは、クライアントの `MonEgakuController` が部品の Attribute（`Yure`・`Shime`・`Jiku`・`Kakudo`、Model の `Aki`）から自分の画面でだけ描く。`DumpMon` の `mitame`（見た目の種類）・`monpi`（門扉の部品の数）・`monpiMieru`（見えている数。閉じて 20、開いて 21）・`tobira.transparency` で読む。
拠点を落とすと開く門（#691。配置の門の欄 `akuKyoten`）は、`SetMonKyoten <門 ID> <拠点 ID>` で、この出撃の間だけ仮に付けられる（返り値は「門:拠点:Aki か Shimari」）。`SetKyotenGun <拠点 ID> Mikatagun` でその拠点を味方の物にすると、その門だけが開く。`DumpMon` の `akuKyoten`・`kyotenSumi` で読む。

伊賀2 の新しい配置の無限の追手（#212 の本人の依頼 2026-11-29。襲来の段が済んだ後、八の砦から 60 秒に 1 回、追手の将が部隊を連れて出て、いちばん近い出撃メンバーを追う。五の砦の岩爺を倒すまでは名の無い上忍（同時に 2 人まで）、倒した後は咲耶と狐白を交互に（同じ人物が戦場に生きて出ている間は出さない）。表は `Dankai.luau` の `oiteMugen`、判断は `src/shared/OiteMugen.luau`、動かすのは OiteMugenService、数値は `Config.luau` の OiteMugen 節）は、`DumpOiteMugen` で、次の判断までの秒（`nokori`）・出した回数（`kaisu`）・最後に出した部隊（`saigo`）・見送った理由（`miokuri`・`miokuriBun`）・切り替えの上忍が撃破されたか（`kirikae`）・八の砦が敵軍の拠点か（`kyotenAri`）・枠ごとの様子（`waku` の `jotai`。`Machi` まだ出していない・`Aki` 出し直せる・`Deteiru` 出ている・`Nokori` 兵が残っている・`Katazuke` 外したばかり）と追う先（`saki`。兵を失って単騎で追う将は `tankiSaki`）・記録（`kiroku`）を読める。 追手の咲耶・狐白が生きている間に、同じ人物の別の出会い（七の砦の 2 度目）が出たら、追手の側が退く（#212 の PM判断 2026-12-01。`OiteMugen.shirizokuOf`。将は `JoninService.kesu` で幻として消え、撃破の札・歓声・撃破数は出ない。兵は敗走。記録 `kiroku` の出来事は `Shirizoku`）。 兵を失って単騎になった追手の将が、落石の岩で道を切られて、どの出撃メンバーへも歩いて行けない（回り道の途中の拠点が味方軍。上忍は相手の拠点を通り抜けない）まま 4 秒（`OiteMugen` 節の `TankiKireMachi`）続いたら、同じ退かせ方で退いて枠が空く（#334 の PM判断 2026-12-05 13:20。追う相手は歩いて行ける出撃メンバーから選ぶ。判断は `OiteMugen.tankiKouhoOf`・`kireHajimeOf`・`tankiShirizokuKa`）。`DumpOiteMugen` の枠の `tankiKire` が切られてからの秒で、退くと記録に `TankiShirizoku`・`Shirizoku` が続けて残る。場面は、追手を出してから `DamageButai <TekiMugen1 など> 9999` で兵を 0 にして将だけにし、`SetKyotenGun Toride5 Mikatagun` で回り道を無くす。
`SusumeOiteMugen` で、60 秒を待たずに次の判断を今すぐ起こす（出した・残った兵を片付けた・待つ・見送ったのどれかを文で返す。襲来の段の前でも始まる。`SusumeDankai` で襲来の段を進めても始まる）。
敵の将を常に決めた数だけ出しておく追手（#667。段の表の `oiteMugen` に欄 `doji` を書いたステージ）は、`HajimeOiteMugen` で段を待たずに始め、`OwariOiteMugen` で終わらせる。`SusumeOiteMugen` は、空いてから次を出すまでの秒を待たずに 1 体出す。`DumpOiteMugen` の `ima`（今出ている数）・`waku` の `nerai`（枠ごとの狙う将）・`nerai`（狙われる将の体力）・記録の `Tsuita`（出してから相手を狙える距離に着くまでの秒）で確かめる。 逃げる道をたどって追う段（#682。段の行の `oikake`）では、`DumpOiteMugen` の枠の `chokko` と `DumpKyoteki` の `ouYosu` の中の `oikake` に、直行中か戦い中か（`ugoki` が `Chokko` か `Ou`）と目指す拠点 `kyoten` が出る。
無限の追手が出撃するたびに（名の無い上忍の回も）、右上の知らせの並びに「八の砦から増援が来襲！」が出て、悪報の太鼓が鳴る（#330。拠点の名前は配置から引く。文と決まりは `src/shared/RaishuNotice.luau`、送るのは `GundanService.raishuAizu`。新しい Remote は無く、`NotifyGundan` の合図に載せる）。咲耶・狐白の回は狐白の一言の後に出る。サーバーは `DumpOiteMugen` の `kiroku` の出来事 `Raishu`（`<部隊>:<拠点>`）と `DumpGundan` の `raishuAizu`（送った回数）、クライアントは `PlayerGui.HikeiNotice.List` の Attribute の `RaishuAizuKaisu`（届いた数）・`RaishuMachiKaisu`（台詞を待たせた数）・`RaishuKaisu`（出した数）・`SaigoRaishu`（最後の文）と、`PlayerScripts.Client.HokokuOtoKanri` の `KikiKaisu`（太鼓の数）で確かめる。
追手として出た部隊の将は攻撃と体力が 1.5 倍（#232。強さの組。`Haichi.luau` の部隊と `Dankai.luau` の `oiteMugen` の `tsuyosa`、倍率は `Config.luau` の `Stats.TsuyosaKumi`）で、`DumpJonin` の `tsuyosa`（組の無い将には出ない）・`maxHealth`・`attack`・`kihon` で読める。追手の将に近づいた時のハヤテの一言（`Iga2ShinOiteSoguu`。将の 1 回の出撃につき 1 回、45 秒は空ける）は、`DumpSenkyoSerifu` の行の `kurikaeshi`（出した回数 `kaisu`・次に出せるまでの秒 `nokori`・今の出撃でもう出した将 `zumi`）で読める。 同行する味方首領（伊賀2 のハヤテ）も同じ仕組みで、ステージの `shuryoTsuyosa`（`Stages.luau`）の組 `Doko` が体力だけに掛かる（#228。上限 1500 × 0.56 × 0.9 = 756。付いてくる 4 人は 600。ほかのステージのハヤテは 1350 のまま）。`DumpJonin` のハヤテの `tsuyosa`・`maxHealth` で読める。

置物の当たり（#129 の PM判断 2026-11-20。区画の蔵（`Stages.<区画>.Kura`）の胴と拠点の低い柵（`Stages.<区画>.KariSenjo.Saku`）に置く、プレイヤーだけを止める見えない当たり。どの区画にも置き、置かない区画だけを `Config.luau` の OkimonoAtari 節の `Hazusu` に理由と一緒に書く（#223 の PM判断 2026-12-01。今は空。前は置く区画を書く表で、伊賀1 だけだった。判断は `OkimonoAtari.okuKa`）。計算は `src/shared/OkimonoAtari.luau`、置くのは OkimonoAtariService、数値は `Config.luau` の OkimonoAtari 節）は、`SetOkimonoAtari <on|off|default>` で使うかを上書きする（出撃している間に打つとすぐ置くか外す。default で `Yuko` に戻す）。
当たりにしない区間のある柵（伊賀の本陣の南と東西。退避地点への通路 3 本）は、出撃の間だけ見える柵も同じ区間で切る（PM判断 2026-11-20 11:45。`Saku.Kiru`。元の部品を見えなくし、残りの区間に同じ見た目の部品を `Workspace.OkimonoAtari.SakuMieru` に置く。当たりを外す・作り直す・ロビーへ戻るときに元へ戻す）。
プレースの本陣の柵に退避の口を切った後（`tools/place/iga1_kari.luau` の `MODE` の `"mon"` か、版 2026-11-20.1 での置き直し。PM判断 2026-11-20 11:45 と同じ日の本人の了承）は、当たりにしない区間が無くなるので、実行時に切る物は無い（`saku.nuke`・`saku.kitta` は空、`SakuMieru` と `kakushita` は 0、退避の通路の口は門のある口 `mon` に数える）。処理と `Saku.Kiru` は残し、口の無い柵を通路が横切るときに働く。
`DumpOkimonoAtari` で、置いているか（`oiteiru`）・置いたときに道の障壁があったか（`shoheki`）・数（`kazu` の `Kura`・`Saku`・`SakuMieru`）・当たりにしなかった柵の区間（`saku.nuke`。部品の名前と、長さの向き `jiku` の座標 `a`〜`b`）・口の区間で切った柵（`saku.kitta`。見える区間 `mieru`・置いた見える部品の数 `oita`・元の部品の Transparency `moto`）・今見えなくしている元の部品の数（`kakushita`。当たりを外した後は 0）・道が柵の線を横切る口（`kuchi`。門のある口の数 `mon` と、門が無く柵を当たりにしなかった口 `nuke`）・衝突のグループがぶつかる相手（`group`。`Player` だけ true）・当たりから 2 より近い出撃地点と拠点の中心と退避地点（`chiten`。空が正しい）・出撃メンバーの位置と一番近い当たりまでの水平の距離（`member`）・作るときの問題（`mondai`）を見る。

障害物の当たり（本人 2026-12-15。`Config.luau` の Shogai 節の `Kukaku` に書いた区画（今は伊賀4 と伊賀1。陣は区画の直下か Keshiki の下を読む）の、木の幹・竹束・陣幕・木の柵と、陣の建物（蔵・櫓・幕舎・井戸）・逆茂木・置き盾に置く見えない当たり。建物は `Tatemono` の部品の名前で、地面に立つ部品をまとめた箱。プレイヤーと両軍の個体を止め、個体は次に歩く点（`MichiShohekiService.nextPoint`）で回り込む。陣幕・柵で個体を止めないときは `KabeKotai` を false。計算は `src/shared/Shogai.luau`、置くのは ShogaiService。幹の太さとずれは木のメッシュごとに `Miki`）は、`SetShogai <on|off|default>` で使うかを上書きし、`MieruShogai <on|off>` で当たりを半透明の赤で見せる。`DumpShogai` で、置いているか・数（`kazu` の `ki`・`takezaba`・`kabe`・`tatemono`・個体を止める `tomeru`）・出撃メンバーと一番近い当たりまでの距離（`member`）・作るときの問題（`mondai`。表に無い木のメッシュなど）を見る。

部隊の飛び道具（#402。伊賀4 の鉄砲隊。配置の部隊の省ける欄 `tobidogu`、計算は `src/shared/Tobidogu.luau`、動かすのは TobidoguService、数値は `Config.luau` の Tobidogu 節）は、`DumpTobidogu` で読む。`tai` は飛び道具のある部隊ごとの種類・様子（`jotai`。`Machi`・`Nerai`・`Komenaoshi`・`Midare`・`Ame`）・残り秒・乱れの残り秒・狙っている帯の数・撃った回数と、持ち場で構える様子（#403。鉄砲の組）: モーションの組 `kumi`・個体が今流す姿 `sugata`（`Kamae`・`Nerai`・`Utsu`・`Komenaoshi`。構えていなければ `false`）・持ち場で構えているか `mochiba`（雨で撃てない間は `false` = 刀に持ち替えて斬りに来る）・体が向く向き `muki`・個体の並びの向き `narabi`（#425。横の列はこの向きと直角。並びが無ければ `false`）・個体の数 `kotai`（生きている `kotai`・持ち場の印の付いた `shirushi`・自分の位置に着いて止まっている `tsuita`・並びの席をもらった `seki`・列ごとの数 `retsu`・席に着いた体の席からの距離の最大 `hazure`・帯の元から見た場所の幅 `maeMin`〜`maeMax`（並びの向きへの距離。負は後ろ）と `yokoMin`〜`yokoMax`（横）・席に着いていない体の内訳 `mada`（反応の最中 `hanno`・席が将の穴か遮る物に掛かっている `kakari`・止まったまま着いていない `tsumari`・歩いている `aruki`。全員が着いていれば無い））、`kumi`（`tai` の外）は端末へ知らせている隊の合図の文字列（`<番号>|<部隊 ID>,<組>,<様子>,<始まりの時刻>,<終わりの時刻>;…`。個体を出している隊だけ）、`obi` は今出している帯の合計（上限 `obiMax` は 8）、`hako` は読んだ遮る物の目印の数、`en` は時間で消える遮る領域（結の花吹雪）の数、`kiroku` は最近の斉射（プレイヤーごとの結果 `player` は `Hit`・`Guard`・`GuardWare`（ガードを割った）・`Invulnerable`（緊急回避などの無敵）・`Saegiri`（竹束などに遮られた）。帯の外にいた人は載らない。ほかに遮られた数・当てた下忍の個体と将の数・減らした兵数）。 撃ち手（#503）は `tai.<部隊 ID>` の `uchite`（構えた体の数。帯を出す隊はこれが 0 だと撃たない）・`kuchi`（そのうち建物の撃ち口に立つ数）・`yobu`（体を先に出させている）・`moto`（狙っている帯の元 `[x, z]` の並び。構えた体の位置か撃ち口の点）で読む。
試験用ステージ（`Shutsugeki <プレイヤー名> Test`）は東の拠点の守備（`Teki2`。率いる試験の上忍2 が鉄砲頭の役）が鉄砲隊で、東の拠点の中心から中央へ 45 スタッドの所に竹束（`Workspace.TobidoguSaegiri.Taketaba1`。目印は `<区画>.Mejirushi.Saegiri`）がある。`SetTobidogu <部隊 ID> <Teppo|off> [屋根の下か]` で、どの部隊にも飛び道具を付け外しできる。
`SetTobidoguBairitsu <込め直しの倍率> <予兆の倍率>`（策の側が書く状態。鉄砲は 3.5 秒と 1.2 秒に掛ける）、`SetTobidoguMinimap <true|false>`（射線をミニマップに出すか）、`SetTobidoguAme <true|false>`（天気を変えずに、飛び道具から見た天気だけを雨にする。屋根の下の印の無い隊は撃たない。天気ごと変えるのは下の `SetTenki`）、`MidasuTobidogu <部隊 ID> [秒]`（率いる将を倒された時と同じ乱れ。省くと 20 秒）で、策と天気の側の状態を試す。`SaegiruTobidogu <プレイヤー名> [半径] [秒]` で、プレイヤーの位置に結の花吹雪と同じ遮る領域を置く（結のいないステージで、遮る領域の読み方を試す）。プレイヤーが受けた当たりは `DumpHidame <プレイヤー名>` の名札 `Tobidogu:<部隊 ID>` でも読める。
鉄砲の組（#403。撃てる間、隊の下忍の個体が持ち場で構える・狙う・撃つ・込め直す）は、サーバーの側を `DumpTobidogu` の `tai.<部隊 ID>` の `sugata`・`mochiba`・`kotai` で読む（狙う間は `Nerai`、撃った直後の 0.5 秒は `Utsu`、その後の込め直しの間は `Komenaoshi`、待つ・乱れは `Kamae`。`kotai.shirushi` が `kotai.kotai` と同じで、`tsuita` が増えていけば個体は持ち場に着いている）。`SetTenki ame`（か `SetTobidoguAme true`）で `mochiba` が `false`・`sugata` が `false`・`kotai.shirushi` が 0 になり、個体は刀で斬りに来る。晴れへ戻すと持ち場へ戻って構える。クライアントの側は、自分の画面の `workspace.HeiKumiKiroku` の Attribute で読む: 印のある体の数 `Kazu`・鉄砲を持たせている数 `Mochimono`・このコマに骨を書いた体の数 `Kaku`・姿を始めた回数 `Teppo_Kamae`・`Teppo_Nerai`・`Teppo_Utsu`・`Teppo_Komenaoshi`。鉄砲のモデル（`HeiKumiBuki`）はこのフォルダの子で、体には `HeiKumiButai`（部隊 ID）の Attribute が付く。モーションの組の中身（骨の表か公開済みのクリップか）は `src/shared/Motions.luau` の `HeiKumi` の ID で選ぶ（0 は骨の表）。
鉄砲の組の並べ方と銃口の火（#425。数値は `Config.luau` の Tobidogu 節の `Kumi` の `Narabi`・`Hi`。組の ID ごとの行で、行の無い組は今までどおり）: 隊が 1 度狙うと、個体は帯の元（隊の位置）の後ろに、狙った向きと直角の横 2 列で並ぶ（計算は `src/shared/HeiKumiNarabi.luau`、席を配るのは EnemyService）。`DumpTobidogu` の `tai.<部隊 ID>` の `narabi` が並びの向き、`kotai.seki` が `kotai.shirushi` と同じで、`kotai.retsu` が `[15,15]`（30 体の時。前の列・後ろの列）、`kotai.maeMax` が負（どの体も帯の元の後ろ。前の列は約 -6、後ろの列は約 -9）、`kotai.tsuita` が `kotai.seki` と同じで `kotai.hazure` が 0.6 以下なら並び終えている（`kotai.mada` が無い。席をもらった体は、プレイヤーやほかの体と重なっても席を譲らない）。将の体の周りの穴（将の体から 5 + 余裕 0.7）と遮る物（竹束・土塁）に掛かる席は配らず、掛からない席を真ん中から外へ順に使うので、将が列の中に立っていれば、列はその左右に割れる（`kotai.retsu` は前後の列の数で、`[14,16]` のように前後で違ってよい。列の数は 2 のまま）。もらった席が後から掛かった体（将が列の中へ来て立ち止まった）は、2 秒後に席を返して外側の席を取り直す。並び終えない時は `kotai.mada` で切り分ける: `tsumari` が残るなら歩く先の手前で止まっている（2026-12-08 に、穴を回る点の手前で止まって 30 体のうち 11 体が着かなかった。回る点も席と同じく少し先を目指すように直した）、`kakari` が 2 秒より長く残るなら席を取り直せていない。1 列の席は 24 まで（`Narabi` の `Yoko`。2 列で 48 席）で、席は前の 2 列だけに配る。それより多い体は、帯の元から並びの向きの後ろへ 22（`MachiUshiro`）の所を中心にした今までの円（半径 10）で待ち（`kotai.machi`）、前の体が倒れて席が空くと次の判断で埋める（#425 の PM判断 2026-12-08 13:15）。待つ体は鉄砲を持ったまま構えの動きをせず（下忍の待機と走りのまま）、銃口の火にも選ばない（体の Attribute `HeiKumiMachi` が true。#425 の PM判断 2026-12-09 13:09）。席の四角のある隊（配置の欄 `tobidogu.shikaku`。伊賀4 の本山の鉄砲櫓の隊 TekiTeppo6 は屋根の下の四角 2 つ）は、四角の中だけに席を配り（四角ごとに長い辺に沿った列を 2 まで）、`kotai.shikaku` が四角の中に立つ体の数。席は道の障壁の通れる範囲へ寄せて置き、寄って重なる席は配らない（櫓の屋根は拠点の範囲の南の縁から 3.5 はみ出すので、今は四角ごとに 1 列 7 席の 14 席）。狙う向きが並びの向きから 30 度より大きく外れると、次に狙い始めた時に並び直す。斉射の瞬間は、カメラに近い 8 体までの銃口に 0.12 秒の火（長さ 2.4・太さ 1 の光る玉）を端末が出す（煙と音は今までどおり 1 隊に 1 つ）。自分の画面の `workspace.HeiKumiKiroku` の Attribute で読む: 火を出した斉射の数 `HiIssei`・最後の斉射で出した火の数 `HiSaigo`（上限 8。席の無い待つ体は選ばない）・印のある体のうち待つ体の数 `Machi`・出した火の合計 `Hi`・今出ている火の数 `HiDeteiru`。火の部品（`HeiKumiHi`）もこのフォルダの子。段の効果の空撃ち（`KarauchiTobidogu`）は合図を変えないので、火は出ない（煙と音だけ）。
鉄砲の組の体の上限と席の待ち（#532。数値は `Config.luau` の Tobidogu 節の `Kumi` の `Narabi` の `KotaiJogen`・`SekiMachi`）: 1 つの隊が一度に場に出す下忍の個体は 6 体まで（構える 4 + 後ろで待つ 2）で、空いた個体の枠はほかの部隊へ回る（計算は `src/shared/GeninKotai.luau` の「出す数の上限」。隊の兵数は減らさない）。席の体が倒れると、その席は 10 秒空いたままで、その間は帯がその分だけ減り、過ぎると後ろで待つ体が歩いて入る。増援が合流する時も、走ってくる体と合わせて 6 体まで。撃ち手は狙い始めてから撃つ姿が終わるまでその場を動かず、撃つ前に倒れる・のけぞると、その人の帯だけが消えて撃たない（取り消した帯の合計が `tai.<部隊 ID>` の `torikeshi`）。`DumpTobidogu` の `tai.<部隊 ID>` の `jogen` が上限、`kotai.kotai` が出ている体の数、`kotai.akete` が空けて待っている席の数、`obi` が今の帯の数。`SetHeiKumiJogen <組の ID> <上限か off> [秒]` で替えて前と比べる（前の動きは `SetHeiKumiJogen Teppo off 0`。返り値は `Set:off:0`。テストプレイを止めれば戻る）。
天気（#404。晴れ・曇り・雨。ステージの状態の 1 つで、計算は `src/shared/Tenki.luau`、持つのは TenkiService、数値は `Config.luau` の Tenki 節）は、`SetTenki <hare|kumori|ame> [sugu]` で切り替える。返り値は `Tenki:<Hare|Kumori|Ame>`（天気の名前でなければ `BadTenki`）。切り替わった時刻（サーバーの時刻）を `workspace` の Attribute `Tenki`（`<今の天気>;<前の天気>;<時刻>`）に書き、全員の画面がその時刻からの経過で同じに進む（雨は、空が暗くなる → 雷 2 回 → 2 秒後に降り出す）。`sugu` を付けると、演出なしで始めからその天気にする（重さを測る時）。出撃の時はステージの定義の省ける欄 `tenki`（無ければ晴れ）で始め、ロビーへ戻ると晴れに戻す。
`DumpTenki` は、今の天気 `tenki`・前の天気 `mae`・切り替わってからの秒 `keika`（始めからの天気は -1）・雨が降っているか `ame`（降り出した後に true。飛び道具が撃てない）・ステージの始めの天気 `hajime` を返す。雨の間、屋根の下の印の無い飛び道具の隊は `DumpTobidogu` の `jotai` が `Ame` になる。戦闘の中で雨が降り出すと、雨で撃てなくなる隊の将（試験用ステージは東の試験の上忍2）が「火縄が…！」と言い（仮の文。`Config.luau` の Tobidogu 節の鉄砲の行の `AmeSerifu`）、`DumpTobidogu` の `ameSerifu`（出した回数）が増える。将が倒れている・将のいない隊だけの時は言わない。
画面の側は、クライアントで `game.Lighting:GetAttribute("TenkiFuri")`（雨の強さ 0〜1。降っていなければ無い）・`game.Lighting:GetAttribute("TenkiTsubu")`（雨の粒の Rate。PC 260、重い端末は 0.6 倍、小さい画面はさらに 0.6 倍）・`workspace.CurrentCamera.TenkiAme.Tsubu.Size.Keypoints[1].Value` と `.Transparency.Keypoints[1].Value`（粒の太さと透明度。PC は 1 と 0.4、小さい画面は粒の数を増やさずに 2 と 0.25。#401。画面の大きさが変わると降っている間にも替わる）・`workspace.CurrentCamera.TenkiAme.Tsubu.Rate`（粒の ParticleEmitter。箱は降っている間だけある）・`game.Lighting:GetAttribute("KeshikiTenki")`（空・霧・光に当てている天気）・`game.SoundService.Kankyo:GetAttribute("Tenki")`（鳴らしている天気の環境音）を読む。雨・雷・雨の音は、体が出撃した区画の範囲の中にいる画面にだけ出る（ロビーで待つ人には出ない）。

画面の文字の言語（#391。言語ごとの表から引く画面。`src/shared/Moji.luau`、入口の使い方は [docs/i18n/README.md](docs/i18n/README.md) の「文を引く入口」）は、`SetGengo <プレイヤー名> <en|ja|auto>` で本人の分だけ替える（Player の Attribute の `Gengo`。`auto` で消し、Roblox の言語が日本語なら日本語、それ以外は英語に戻す。出しているリザルトの見出しと経過時間の行はその場で替わる）。

段の効果 `Seiatsu`（拠点を軍に取らせる）の遅れ（欄 `okure`。#691）は、`OkosuSeiatsu <拠点 ID> <Mikatagun|Tekigun> [秒]` で、段を進めずに起こせる。続けて呼ぶと、それぞれの秒で順に取られる。

火をつける所（#702。段の条件 `HiTsuke`。表は `src/shared/HiTsuke.luau`、数値は `Config.luau` の HiTsuke 節）は、`HiTsukeKari <プレイヤー名> [距離] [済む数]` で試す。段階の目標のあるステージの戦闘中に呼ぶと、プレイヤーの前・左・右の 20 スタッド（`距離` で変える）に仮の篝火が 3 つ立ち、今の段の条件が「その 3 か所に火をつける」に替わる（ロビーへ戻るか出撃し直すと戻る。返り値は「立てた ID:段の ID」）。攻撃を当てると篝火が倒れて燃え、周りの 40 四方の敵が大火計と同じだけ焼ける。3 つ目（`済む数` を渡せばその数）で段が済む。`TsukeruHi <所の ID> [プレイヤー名]` は攻撃しないで火をつける（番でなければ `NoBan`、もうついていれば `Sumi`）。`DumpHiTsuke` は所ごとの、今倒せるか `ban`・火がついたか `tsuita`・つけた人 `dare`・位置・焼ける範囲を、`DumpDankai` の `hi`・`hiAto` は火のついた所とあと何か所かを返す。

策の成功と失敗（#405。伊賀4 の雨乞いまでの策の連鎖。`Shutsugeki <プレイヤー名> Iga4`。段と効果は `docs/map/iga-4.md`）は、段の窓口で確かめる。`SusumeDankai` は今の段を成功として進め、`SusumeDankai shippai` は失敗しうる段（制限時間のある段・耐える段）を失敗として進める（「段 ID:Shippai」を返し、失敗の効果が起きる）。`SetDankaiNokori <秒>` は、今の段の制限時間（耐える段は済むまで）の残りをこの秒にする（0 で、次の評価に時間切れ・耐え切りになる。「段 ID:残りの秒」を返す。時間で進まない段は `NoByo`）。`DumpDankai` の `saku` に済んだ策の済み方（「Monomi:Seiko,Yodo:Shippai」。workspace の Attribute `DankaiSaku` と同じ。策の成否の札（#472）の段は workspace の Attribute `DankaiSakuFuda`（「Iga4|Monomi:Seiko,…」。四方の灯も入る）で、段が済むたびに知らせの並びへ「物見 成功」と変わったことの 1 行の札が出る。クライアントは `PlayerGui.HikeiNotice.List` の Attribute の `SakuFudaKaisu`・`SaigoSakuFuda`、音は `HokokuOtoKanri` の `SakuKaisu`）、`seigenNokori` に今の段の残りの秒、`kiroku` に起きた効果（`TobidoguKarauchi`・`HeisuSongai`・`ShikiAgeru`・`ShikiSageru`・`TobidoguKae`・`HeikiKae`・`Tenki`・`Serifu`・`Shutsugen`。条件が合わず起こさなかった効果は `KokaTobashi`）。効果の結果は、士気が `DumpShiki`、鉄砲の倍率とミニマップが `DumpTobidogu` の `bairitsu`、天気が `DumpTenki`、祭壇の灯が `DumpHeiki`（兵器ごとの値の組 `kumi`・守る秒 `mamoruByo`・出し直しの秒 `dashiNaoshiByo`。`SetHeikiNokori <灯の ID> 0` で待たずに点し、`SetHeikiTaikyu <灯の ID> 0` で壊す）。
狙撃（#405。段の表の欄 `sogeki`。今は使っているステージが無い。伊賀4 の最後の祈りの孫市の狙撃 `MagoichiInori` は #505 でやめ、イチヤが率いる鉄砲隊に替えた）は、`DumpTobidogu` の `sogeki` で読む（行ごとの、番が来てからの秒 `keika`・狙い始めた発の数 `sunda`・狙っているか `nerai`・撃つまでの秒 `nokori`・発ごとの結果 `kiroku`。`kekka` は `Kabau`（プレイヤーが射線に割って入って受けた。`player` と受け方 `uke`）・`Mato`（狙う将が受けた。体力 `mae` → `ato`）・`Saegiri`（花吹雪などに遮られた）・`Hazure`（将が帯の外）・`Nashi`（撃つ将か狙う将が倒れていて撃てなかった））。`SogekiNerau <狙撃の行の ID>` で、段の番を待たずに 1 発を今から狙わせる（`Nerai:<撃つまでの秒>`。回数には数えない）。
孫市の一発必中の狙撃の型（#409。型の欄 `Sogeki`。`UseKata KariMagoichi MagoichiSogeki <プレイヤー名>` で出せる）は、`DumpTobidogu` の `kataSogeki` で読む（狙っている発 `nerai`（撃つ将の ID → 相手 `mato`・撃つまでの秒 `nokori`・帯が止まるまでの秒 `kotei`）と、最近の発の結果 `kiroku`（`kekka` は上と同じに、相手が帯の外へ出た `Hazure`・型をやめた `Yameta`））。弁天の祝詞の型（#410。型の欄 `Norito`）で光らせた鉄砲隊は、`DumpTobidogu` の `hagemashi`（出撃からの秒 `t`・光らせた隊の数 `kazu`）。イチヤの忍びいろは（#412。`UseKata KariIchiya IchiyaIroha <プレイヤー名>`）は同じ `kataSogeki` に出る（行は `Iroha`。狙う間はイチヤの頭の上に光る字 `SogekiMoji`、撃つ時に帯の先へ飛ぶ）。瀬織の呪いの釘（#414。`UseKata KariSeori SeoriKugi <プレイヤー名>`。判定の欄 `Noroi`）でまともに受けた呪いは、罠の呪いと同じ `DumpWana` の `noroi`（`Kugi` → `Player:<UserId>` → 残りの秒）と記録 `KataNoroi`（「将:呪い:プレイヤー」）、歩く速さは `DumpPlayerStats <プレイヤー名>`。
凪紗の影分身の術（#411。型の欄 `Kagebunshin`。`UseKata KariNagisa NagisaKagebunshin <プレイヤー名>` で出せる）は、`DumpKagebunshin` で読む（将ごとの型 `kata`・出すまでの秒 `deru`・消えるまでの秒 `nokoriByo`・残っている写し `nokori`（`1` が残る）と、最近の記録 `kiroku`（`kekka` は `Deta`・`Kieta`（攻撃が届いた写しの番 `kieta`）・`Mikiri`（本体に届いて全部消えた）・`Zenbu`・`Owari`・`Hontai`（本体が倒れた・個体が消えた）・`Yameta`・`Kakinaoshi`））。写しの描画はクライアントの `workspace.BunshinMitame` の `Bunshin`（Attribute `Moto`）と本体の足元の印 `KageShirushi`。久遠の猫の目・鬼火（#413。型の欄 `Oki`。`UseKata KariKuon KuonNekonome <プレイヤー名>`・`UseKata KariKuon KuonOnibi <プレイヤー名>`）は、`DumpKataOki` で読む（将ごとの型 `kata`・種類 `kind`・様子 `jotai`（`Yobi`・`Oi`・`Shirushi`）・当たるまでの秒 `nokori`・鬼火の位置 `tama` と、最近の結果 `kiroku`（`Hanatta`・`Atari`（`ateta` にプレイヤー名と受け方）・`Hazure`・`Yameta`・`Kieta`・`Nashi`））。
将の奥義の共通の仕組み（#693。体力で 1 度だけ出す・代償・順に出る予兆・続けて置く当たり）は、出ている敵将に試験用の型を持たせて確かめる。`SetTairyokuWaza <ID> KariOugiShiken 0.3 20` で、体力が 3 割を切ると 20 スタッドの中のプレイヤーへ 1 度だけ出す（割合に 1.1 を渡すと、体力が減っていなくてもすぐ出す）。`SetJoninHealth <ID> <体力>` で割合の下へ減らす。`DumpKataOugi` の `kiroku` に `Dashita`（出した）→ `Yocho`（予兆を描いた。判定の番号 `ban` と型の始めからの秒 `byo`）→ `Sumi`（予備動作が明けた）→ `Daisho`（代償。前後の体力 `mae`・`ato`）と並び、のけぞりを抜けた時は初めに `Okita〜` が付く。続けて置く当たりは `DumpKataOki` の `oki` の `oku`（置く時刻）と、`kiroku` の `ban`・`kekka` で読む。`SetTairyokuWaza <ID> off` で外し、`default` で `Config.luau` の行へ戻す（どちらも、もう一度出せるようになる）。その出撃の間だけ効く。
斉射の音と煙だけ（#405。段の効果 `TobidoguKarauchi`。伊賀4 は 1 段が済んだ時の、柵の列の 3 隊）は、`KarauchiTobidogu <部隊 ID> [部隊 ID…]` で段を待たずに出せる（返り値は出した隊の数と ID「3:TekiTeppo1,TekiTeppo2,TekiTeppo3」。戦場にいない隊・飛び道具の欄の無い隊・雨で撃てない隊は入らない。射線の帯は出ず、誰にも当たらない）。段の効果で出した時は `DumpDankai` の `kiroku` の `TobidoguKarauchi` に同じ形で残る。

見せ場の間に戦場を止める様子（#680。甲賀2 の橋の爆破。決まりは [設計メモ](docs/sekkei-memo/stage-kyoten.md) の「見せ場の間は戦場を止める」）は、`DumpSentoTome` で、止めているか（`chu`）・戻るまでの秒（`nokori`）・止めた回数（`kaisu`）・始まりと終わりの処理の失敗の数（`shippai`。0 でなければ警告を見る）・最後に止めた間（`saigo`。予定の秒 `yotei`・止めていた秒 `byo`・終わり方 `owari` の `Yotei` か `Tochu`）を読む。`MisebaHashi 4` で、橋を落とさずに見せ場だけを出して、敵味方が止まるかを見られる。

## ディレクトリ構成

```
src/
  shared/   ReplicatedStorage.Shared    サーバー・クライアント共通（Config など）
  server/   ServerScriptService.Server  ゲームロジック本体
    DebugCommand  テスト用のサーバーコマンドの窓口
    CollisionGroups  キャラクターの物理の衝突のグループ（両軍の下忍と上忍・首領の個体は、プレイヤーにもほかの個体にもぶつからない）
    Kasanari  体の重なりをよけるための近くの体の一覧（上忍と首領・付いてくる人物・プレイヤー。下忍と将の歩く先を重なった分だけずらす。#196）
    PlayerStore  プレイヤーごとの記録を DataStore に保存する共通の部品（読み込みのやり直し、変更を保存済みの記録に当てて書く UpdateAsync、同じ変更を一度だけ当てる履歴、書けるまでの書き直し、退室時と BindToClose の保存、未保存の知らせ、Studio で DataStore を使えないときのメモリ）。進行と特技と秘計の熟練度の記録が使う
    Services/  KukakuService / HaichiService / PartyService / ProgressService / JukurendoService / SelectionService / TokugiService / StageService / ButaiService / KyotenService / HeitansenService / MichiShohekiService / OkimonoAtariService / ShogaiService / SaishutsugekiService / JoninService / JoninKotaiService / ShohaiService / ShihaiAreaService / HoshinService / MinimapService / SerifuService / PlayerService / ActionService / DamageService / CameraViewService / EnemyService / GeninKotaiService / CombatService / KotaiFukaService / HikeiService / HyorokoService / RakusekiService / FukuheiService / KishinkaService / DaikatsuService / ZengunhokyuService / DaikakeiService / BakuhawanaService / ChohatsuService / HikeiHandanService / SenkyoSerifuService / UchitoriService / GundanService / ZoenService / HonjinBunriService
      KukakuService  ロビーと区画（Workspace.Lobby・Workspace.Stages）の目印の取得と、欠けたときの警告
      HaichiService  ステージの配置（拠点・つながり・部隊・首領）を構成と目印から読み込む。試験用ステージの目印を作る
      ProgressService  プレイヤーごとの進行（開放済みとクリア済みのステージ）の保存（PlayerStore）
      JukurendoService  秘計の系統ごとの熟練度と覚えた秘計の保存（PlayerStore）、決着したときの熟練度、M1 から遊ぶ人の扱い
      SelectionService  出撃前の選択（ストーリー・ステージ・キャラクター・秘計）の受け付けと PartyState への反映。秘計は覚えた秘計だけ
      TokugiService  特技ツリーによる成長。キャラクターごとの巻物と覚えた特技の保存（PlayerStore）、覚える要求の検証、出撃したときの補正の固定、決着したときの巻物
      StageService  出撃からロビー帰還までのステージの進行（フェーズ、出撃地点への移動、イベントシーンの同期とスキップ、勝敗の結果）
      ButaiService  戦場の部隊のデータ（位置・兵数・士気）と部隊どうしの交戦。配置から作り、目的地へ位置だけを進め、ReplicatedStorage.Butai の Attribute で複製する。交戦の計算には、相手の部隊の個体と斬り合っている下忍の個体を入れない（個体戦）
      KyotenService  戦場の拠点の耐久と所属と守備。範囲の中で拠点の軍の下忍が倒れると耐久を減らし、0 で相手の軍に制圧させる。その拠点所属の拠点兵が目標を下回ったら短い待ちの後に不足分を補充し、守備のいない拠点は攻める軍がいる間に耐久を減らす。プレイヤーの制圧数と救援数を数える。ReplicatedStorage.Kyoten の Attribute で複製する
      HeitansenService  兵站線と孤立。拠点の所属とつながりから軍ごとの兵站線を求め直し、孤立を KyotenService へ渡す（名札の「孤立」に使う。守備の補充は孤立で変わらない）。つながりを通れなくする API と、孤立しない拠点の指定の API と、兵站線の末端の拠点かを引く API を持つ。ReplicatedStorage.Tsunagari の Attribute で複製する
      MichiShohekiService  道の障壁（#129 の可逆の試験）。出撃している間だけ、通れる範囲（拠点の広場・つながりの道・出撃と退避の足場）の外側に柵と岩壁を置き、範囲の外へ出た出撃メンバーを中へ戻す。個体と部隊のデータが範囲に合わせて歩く先・道筋を引く API を持つ
      OkimonoAtariService  置物の当たり（#129）。出撃している間、区画の蔵の胴と拠点の低い柵に、プレイヤーだけを止める見えない当たりを Workspace.OkimonoAtari に置く（プレースの部品は変えない。両軍の個体は通り抜ける）。道が柵を横切り柵に門の無い所（伊賀の本陣の退避地点への通路）は当たりにせず、出撃の間だけ見える柵もそこで切る（元の部品は見えなくして、片付けるときに戻す）
      ShogaiService  障害物の当たり。出撃している間、Config の Shogai 節の区画の木の幹・竹束・陣幕・木の柵・建物に、プレイヤーと両軍の個体を止める見えない当たりを Workspace.Shogai に置き（プレースの部品は変えない）、個体の次に歩く点を回り込ませる
      SaishutsugekiService  兵力と再出撃。倒れた出撃メンバーを兵站線につながった最寄りの安全な味方の拠点の足場から再出撃させ、立たせられたら兵力を1使う。安全な拠点が無ければ本陣の退避地点か退避側から保護付きで出す。兵力0で倒れたら heiryokuZero で知らせる。ソロの戦いは兵力を持たず、戦闘中に倒れたら再出撃させずに soloShibo で知らせる
      JoninService  上忍と首領のデータ（能力値・体力・率いる部隊）と被ダメージの受け口。上忍は部隊とともに動き（目的地を差し替えると部隊を離れて歩く）、首領は本陣にとどまる。ReplicatedStorage.Jonin の Attribute で複製する
      JoninKotaiService  実体化圏で上忍と首領（両軍）の個体を出し入れする。個体は名札と体力バーを付け、データの位置と体力に合わせる。敵軍の個体は出撃メンバーを、味方軍の個体は敵軍の下忍を狙い、予備動作の後に型を出して戦う
      ShohaiService  勝敗の判定。首領の撃破・本陣の制圧・ソロの戦いで倒れたこと・兵力0で倒れたことを受け、同じ再開の中で起きた条件をまとめて判定してステージを終える（同時なら負けを優先）
      HoshinService  上忍が部隊を率いて、配置で決めた方針（攻略・防衛・救援）に沿って部隊の目的地を決める
      MinimapService  ミニマップに出す区画の範囲と、出撃メンバーの位置と向きを Attribute で複製する。味方軍が仕掛けた秘計（伏兵・爆破罠）の×も複製する。部隊の状態と仕掛けの×を確かめる窓口も持つ
      ShihaiAreaService  支配エリア。兵站線につながった拠点の周りを支配エリアとし、その軍の部隊の交戦の押す力と、上忍と首領の攻撃と防御を上げる。ReplicatedStorage.ShihaiArea の Attribute で複製する
      SerifuService  戦闘中の台詞を画面の端に出す（戦況の台詞は出撃メンバーにだけ、窓口の PlaySerifu は全員に）。話者が今の戦場の上忍と首領なら、名札と同じ名前を送る。クライアントは戦闘のフェーズを離れたら出している台詞と順番待ちを捨てる
      HikeiService  秘計の発動の入口（持ち込み・使用記録・効果の時間管理）。秘計ごとの処理は各サービスが register で登録する。敵軍の上忍と首領の持ち込みは配置の構成から決める
      HyorokoService  秘計の兵糧庫。中にいる味方の通常拠点を、兵站線が切れても孤立しない拠点にする
      RakusekiService  秘計の落石。近くの落石地点に岩を落とし、その区間を相手の軍の兵站線から外す。岩はプレイヤーと両軍の移動を止める。岩を試合の終わりまで残す比べる設定（#114）
      FukuheiService  秘計の伏兵。足元に伏兵部隊を潜ませ、近づいた相手（部隊・上忍と首領の本人・プレイヤー）を奇襲して士気を下げる。奇襲した味方軍の伏兵部隊は、きっかけの敵将が近くにいる間はその将を追って攻め、その後は攻略の方針に入れる
      KishinkaService  秘計の鬼神化。発動者の攻撃と防御を上げ、のけぞらなくする
      DaikatsuService  秘計の大喝。周りの相手の強化の秘計を打ち消し、相手を動揺させる
      ZengunhokyuService  秘計の全軍補給。使った人の軍の倒れていない上忍・首領とプレイヤーの体力を、最大体力の割合（Config.luau の Zengunhokyu 節）だけ戻す（#524）
      DaikakeiService  秘計の大火計。近くの大火計地域に火を放ち、地域の中の相手にまとめてダメージを与える
      BakuhawanaService  秘計の爆破罠。中にいる味方の拠点に罠を仕掛け、耐久が3分の1を下回ったら爆発させて拠点の中の相手を吹き飛ばす
      ChohatsuService  秘計の挑発。周りの相手の上忍を、効果時間の間、発動者のもとへ誘い出して部隊から引き離す
      HikeiHandanService  秘計の判断。敵軍の上忍と首領が、戦場の様子を見て持ち込んだ秘計を使う（味方軍は使わない）
      SenkyoSerifuService  戦況の台詞。戦闘中の戦況の変化（制圧・孤立・接近・上忍の撃破・秘計など）を拾い、出撃したステージの発火の表から台詞を選んで出す。倒れた上忍本人の一時退避と最終離脱の台詞（TaihiSerifu）も出す
      MokuhyoService  目標の指示（#184。「アウンを撃破せよ！」など）を、出撃ごとに1回、台詞の後ろに並べて出撃メンバーへ送る。対象が最終離脱した将は Attribute で知らせる
      MonService     伊賀2 の新しい配置（#159）の門。壁と扉を置き、段の効果で開け閉めし、後から閉じた門の外に残った人を中へ移す
      TsuijuService  伊賀2 の味方の人物（令・結・餡音・紫苑とアトザ。#159）を拠点に立たせ、助けた後は自分の部隊と進ませる。型で戦い、攻撃を受けた反応とガードは上忍の個体と同じ部品（Combat/ShoUke・Kamae）
      DankaiService  段階の目標（#159。伊賀2の灰箱の襲来 → 救出 → 脱出）を進め、番の来た段の目標の指示を送り、最後の段が済んだら勝ちの理由を ShohaiService へ知らせる
      HeikiService  攻城兵器（#244。伊賀3 の 3 段の投石機・衝車・火矢台）を置物として出し、壊しに来る隊のダメージ・守り切った時の働き（門・士気）・壊された後の出し直しを進める
      HiTsukeService  火をつける所（#702）。段の番の間、攻撃で倒せる篝火を立て、倒れたら範囲の敵を大火計と同じ計算で焼き、段へ知らせる
      OiteMugenService  無限の追手（#212。伊賀2 の八の砦から 60 秒に 1 回、追手の将を出して出撃メンバーを追わせる。倒された枠は同じ ID で出し直す）
      UchitoriService  再起できない敵将の最終撃破（#138）で、撃破したプレイヤーのキャラクターに「敵将、討ち取った！！」を言わせる（撃破の帰属を覚え、撃破の知らせの専用の音の後に戦闘中の台詞で出す）
      GundanService  軍団の帳簿（#181）。帳簿を使うステージ（`Stages.luau` の `gundan`。今の全4ステージ）の間、兵数の損耗・補充と守備・陥落・伏兵・上忍の撃破と再起・増援を軍団の有限の兵で回し、両軍の総兵力と軍団の様子を Attribute で複製して、上忍の一時退避と再出撃を知らせ、部隊を失った上忍を単騎で戦わせる
      ZoenService  増援（#181）。部隊を率いる上忍の兵が定員より少ないとき、同じ軍団の予備兵から増援の部隊を将の後方寄りの道に出し、将まで走らせて合流させる（GundanService が帳簿を進める間隔ごとに呼ぶ）
      HonjinBunriService  本陣の守備と首領を離す比較（#134 の B 案）と、B を土台にした比べる設定（守備の追跡と戻り・首領の迎え撃ち）の一時の設定と、首領戦の記録（首領に当たった攻撃・体力の推移・巻き添え・本陣の耐久・本陣の中と外の時間・空待ち・首領の初反応・守備の追跡・首領のそばの守備）
      ActionService  行動の状態遷移（入力、先行入力、被弾による中断）
      ShissouService  疾走（#639）。走り続けているプレイヤーの歩く速さを上げ、行動の始まり・立ち止まり・足止めで解く
      DamageService  プレイヤーの被ダメージの窓口
      CameraViewService  クライアントが送るカメラ（視界）の検証と保持。下忍を出撃メンバーの視界の外に出すために引く
      EnemyService  両軍の下忍の個体と窓口で出した敵（下忍と上忍）の体（Humanoid）・動き・モーション・攻撃トークン・被ダメージ。体ごとに軍を持ち、攻撃判定の対象は軍で絞る。交戦中の部隊の個体を、相手の部隊の近くの個体へ歩かせて斬り合わせる（個体戦）。使い終えた体はひな形ごとのプールへ返して使い回し、出撃したときにそのステージの両軍の体を先に作っておく。描き方が変わったらここを差し替える
      GeninKotaiService  実体化圏で両軍の部隊の下忍を個体として出し入れする。部隊ごとの個体の数（兵数からの借り出しと返却）、撃破での兵数の減少（個体戦で倒された分は交戦の損害にも数える）、交戦の計算の損害を受ける個体、全体の上限のまとまりごとの枠と味方軍の割合、味方軍の個体を出すための枠の返却の求め
      CombatService  攻撃の中身と当たり判定
      KotaiFukaService  下忍の個体の上限を比べる負荷の記録（#76）。窓口の StartKotaiFuka から DumpKotaiFuka まで、個体の数・上限に届かない理由・出撃メンバーの周りの敵軍の下忍・近くに攻撃できる下忍がいない連続の秒（空白）とその中の移動・手待ち・撃破の後の空白（増援の再出現の時間）・時間の内訳（交戦・上忍と首領・移動・手待ち）・上限の滞在・需要の山・撃破/分・一撃の巻き込み数・Heartbeat の間隔・考える処理の時間・メモリを数え、出撃メンバーのクライアントにも同じ区間の描画と入力の反応を数えさせる（動きは変えない）
    Combat/    当たり判定・攻撃を受けた個体の反応（Hanno）・将の体の共通の受け（ShoUke）とガードの構え（Kamae）・無双の最終段の吹き飛びの値と記録（Futtobi）・攻撃する NPC の踏み込み（FumikomiDosa）・仮エフェクト
  client/   StarterPlayerScripts.Client 入力・HUD・モーションの再生・画面・BGM
    Selection/  出撃前の画面（人数・シナリオ・ステージ・キャラ・忍計の画面と、出撃の帯）の窓と画面（`Maki*`）。特技の欄と特技ツリーの窓（`TokugiSection`・`TokugiWindow`・`LobbyWindow`）は、どの画面からも開かない（#150）
    Dialogue    イベントシーンの会話窓
    GekihaHyoji  HUD の撃破数の表示と撃破の演出（加算・節目の墨帯を出す判断・撃破の音）
    SumiobiHyoji  撃破の節目と自分の秘計の発動の、画面の上寄りを横切る墨帯のカットイン
    UchitoriEnshutsu  敵将の討ち取りのカットインと、敵の首領の最後の一撃（判定と置き場所は src/shared/UchitoriMiseba）
    OugiAizu    奥義がたまった合図（左下のストックの丸とゲージ・タッチの奥義のボタン。音は HokokuOto の Ougi）
    DaiEnshutsuKanri  HUD の大演出（節目の墨帯・自分の秘計の枚の光と墨帯・拠点の制圧の知らせの払い・敵将の討ち取り）を同時に1件にし、危機の間は端に縮める順番
    HudIsho     戦闘の HUD の共通の意匠（暗い半透明の帯・薄い金属の縁・斜めの切り込み・白から薄い金への太字）
    AntenClient  戦場へ出るときの暗転（組み上がる途中の戦場を幕で隠し、組み上がったら明ける。出撃は障子が開き、再出撃は黒のフェード。#352・#605）
    KuroMaku    画面を覆う幕の部品（見出しと状態の 1 行と 3 つの点。地は黒か障子。移動の覆いと暗転が同じ形で使う）
    ShutsujinMaku  出撃が決まったときの一枚絵の幕（絵と題字を出し、三味線の後に障子が閉まる。#605）
    ShojiE      画面いっぱいの障子の絵（左右から閉まる・開く）
assets/
  oto/      計算で作った効果音の道具（出撃の幕の太鼓・三味線・障子、攻撃が当たった音、奥義・討ち取り・結果の画面・疾走の音、人物ごとの奥義と武器の振りの音）
  weapons/  武器の仮のモデル（Rojo の JSON モデル）。ReplicatedStorage.Weapons に置く
  karada/   骨の体の型紙（rbxmx。tools/karada/build.luau で書き出す）。ServerStorage.Karada に置く
.lune/      Lune のスクリプト（test.luau がテストの実行、lib/testkit.luau が test と expect）
default.project.json  Rojo のインスタンスツリー定義（Remotes・ServerStorage.DebugCommand・ServerStorage.Karada もここ）
```

マップ（ロビー・区画・地形・建物・目印）は Rojo の管理外で、プレースに保存する。Git には残らない。
ロビーは `Workspace.Lobby`、区画は `Workspace.Stages` の下に置き、目印の形式は [ADR 0006](docs/adr/0006-positions-as-markers-composition-in-code.md) に従う。
`default.project.json` の Workspace にはパーツを足さない。
道の障壁（#129 の可逆の試験）は、正式な地形ができるまでの仮版の一時の仕組みで、出撃している間だけサーバーがコードで置く（プレースには保存しない）。

## 設計メモ

実装の決まり（どのサービスが何を持つか、計算の場所、確認の窓口）は、話題ごとに [docs/sekkei-memo/](docs/sekkei-memo/) にある。追記はそのファイルへ書く。
ゲーム全体の仕様は [docs/design.md](docs/design.md)。

| ファイル | 中身 |
|---|---|
| [攻撃・操作・ダメージ](docs/sekkei-memo/kogeki-sosa.md) | 攻撃の受け付け、段の前進、ダメージ、ガードカウンター、体の重なり、敵の反応、奥義、入力 |
| [下忍の個体](docs/sekkei-memo/genin-kotai.md) | 個体の出し入れと上限、端末ごとの間引き、斬り、当たりの記録の窓口 |
| [将（上忍・首領）](docs/sekkei-memo/sho.md) | 将のデータと個体、無敵、オーラ、強敵、窮地、人物ごとの型、加勢 |
| [軍の方針・交戦・軍団](docs/sekkei-memo/gun-kosen.md) | 部隊の方針、孤立と撤退、交戦、軍団の帳簿、単騎、増援、補充 |
| [ステージ・拠点・兵站・勝敗](docs/sekkei-memo/stage-kyoten.md) | 配置、道の障壁、進行、拠点、兵站、勝敗、人数の調整、士気、伊賀2〜4、段、景色 |
| [秘計](docs/sekkei-memo/hikei.md) | 秘計の登録と中身、敵軍の判断、伏兵、爆破罠、落石 |
| [画面（HUD・ミニマップ・名札・タッチ・リザルト）](docs/sekkei-memo/gamen.md) | 撃破数、体力と奥義の枠、墨帯、戦況の表示、ミニマップ、名札、タッチのボタン、リザルト |
| [台詞・知らせ・会話](docs/sekkei-memo/serifu-shirase.md) | イベントシーン、戦況の台詞、目標の指示、足元の帯、知らせの並び、会話の枠 |
| [パーティー・ロビー・サーバーの移動](docs/sekkei-memo/lobby-ido.md) | パーティー、出撃と帰還の移動、読み込み表示、暗転、募集、タイトル画面 |
| [記録と成長](docs/sekkei-memo/kiroku-seicho.md) | クリアの記録、DataStore、特技ツリー、秘計の熟練度 |
| [音](docs/sekkei-memo/oto.md) | 効果音の登録、歓声と太鼓、知らせの音、BGM、環境音 |
| [武器・見た目・モーション](docs/sekkei-memo/mitame-motion.md) | 武器、判定の見た目、カメラ、骨の体、待機と構え、モーションの流し方 |
| [ファネルの記録（#441）](docs/sekkei-memo/funnel.md) | オンボーディングのファネルの段と送り方 |

## クレジット

ゲームの画面には出していない（本人 2026-12-14）。CC BY 4.0 の OtoLogic は表記が要るので、公開の前に「表記」の列の文をゲームページの説明文などに載せる。

| 素材 | 出典 | 規約 | 表記 | 使っているか |
|---|---|---|---|---|
| OtoLogic「Cheer-Crowd02-3(Short)」（祝賀・良報の歓声） | https://otologic.jp/free/se/applause-cheer01.html | CC BY 4.0（https://otologic.jp/free/license.html） | 効果音：OtoLogic（CC BY 4.0）／一部編集 | 使っている（2026-10-30 から）。使ったファイルは公式ページの「歓声　群衆02」の MP3 の zip（`Cheer-Crowd02-mp3.zip`）の中の `Cheer-Crowd02-3(Short).mp3` で、ファイルは切らずに Roblox に登録した（アセット ID 122653341021654、本人のアカウント）。編集した所は、ゲームの中で場面ごとに 0.35〜2.2 秒だけ鳴らし、末尾の 0.25 秒で音量を 0 へ下げること（`Config.luau` の Kanki 節）。場面は敵将の最終撃破・自分の軍の拠点の制圧・上忍の軍団の知らせの良報（2026-10-30 から）と、撃破数の節目（2026-10-31 から。同じ区間・フェード・音量）。最初のタイトル画面の「はじめる」の下に表記を出す |
| OtoLogic「シャキーン04-2（短）」（無双乱舞の発動音） | https://otologic.jp/free/se/syakiin01.html | CC BY 4.0（https://otologic.jp/free/license.html） | 効果音：OtoLogic（CC BY 4.0）／一部編集（歓声と同じ行。切らずに使う） | 使っている（2026-11-04 から。アセット ID 87007318225151、本人のアカウント。ファイルは切らずに登録。#138） |
| OtoLogic「大砲01-1」（棍棒の接地音） | https://otologic.jp/free/se/guns01.html | CC BY 4.0（https://otologic.jp/free/license.html） | 効果音：OtoLogic（CC BY 4.0）／一部編集（歓声と同じ行。切らずに使う） | 使っている（2026-11-04 から。アセット ID 80194997072859、本人のアカウント。ファイルは公式ページの `Cannon01-mp3.zip` の中の `Cannon01-1.mp3` と同じ名前で、ファイルの中の表記も OtoLogic。公式の zip との中身の照合はしていない。#138） |
