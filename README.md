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
| 奥義。奥義ゲージを1本使って出す（最大4本まで溜まる）。発動中は無敵。刃の火遁、酉花の毒手裏剣、石舟斎の無刀取り、金鬼の金遁がある | Q | B | 奥義（右上の数がストックの本数） |
| 秘計 | 1〜3 | 十字キーの左・上・右 | 左上の秘計の枚 |

- 右ドラッグでカメラを回す。右クリックは、ドラッグせずに離したときだけチャージ攻撃になる
- スマホでは、移動は Roblox 標準のサムスティック、ジャンプは標準のジャンプボタンを使う。操作ボタンは戦闘中だけ、右下（秘計の枚は左上）に出る
- Studio のテストプレイでマウスのクリックがタッチとして届く環境では、Z と X で攻撃する
- ガード中は動けず、向きも変わらない。正面からの攻撃は被ダメージ 0、背後と側面からは通常どおり受ける
- 緊急回避はガード中に方向を入れた向きへ動き、動き出しは無敵。続けて出すほど後隙が伸びる
- 秘計は、持ち込んだ枚を1戦に1回ずつ使える。伏兵・落石・大火計・兵糧庫・爆破罠・挑発・鬼神化・大喝の8種がある
- 秘計は系統（武勇・知略・堅牢）ごとの熟練度で覚える。熟練度は撃破・拠点の制圧・救援で上がり、出撃前に選べるのは覚えた秘計だけ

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

## ディレクトリ構成

```
src/
  shared/   ReplicatedStorage.Shared    サーバー・クライアント共通（Config など）
  server/   ServerScriptService.Server  ゲームロジック本体
    DebugCommand  テスト用のサーバーコマンドの窓口
    CollisionGroups  キャラクターの物理の衝突のグループ（両軍の下忍と上忍・首領の個体は、プレイヤーにもほかの個体にもぶつからない）
    PlayerStore  プレイヤーごとの記録を DataStore に保存する共通の部品（読み込みのやり直し、変更を保存済みの記録に当てて書く UpdateAsync、退室時と BindToClose の保存、DataStore を使えないときのメモリ）。特技と秘計の熟練度の記録が使う
    Services/  KukakuService / HaichiService / PartyService / ProgressService / JukurendoService / SelectionService / TokugiService / StageService / ButaiService / KyotenService / HeitansenService / SaishutsugekiService / JoninService / JoninKotaiService / ShohaiService / ShihaiAreaService / HoshinService / MinimapService / SerifuService / PlayerService / ActionService / DamageService / CameraViewService / EnemyService / GeninKotaiService / CombatService / HikeiService / HyorokoService / RakusekiService / FukuheiService / KishinkaService / DaikatsuService / DaikakeiService / BakuhawanaService / ChohatsuService / HikeiHandanService / SenkyoSerifuService
      KukakuService  ロビーと区画（Workspace.Lobby・Workspace.Stages）の目印の取得と、欠けたときの警告
      HaichiService  ステージの配置（拠点・つながり・部隊・首領）を構成と目印から読み込む。試験用ステージの目印を作る
      ProgressService  プレイヤーごとの進行（開放済みとクリア済みのステージ）の DataStore への保存
      JukurendoService  秘計の系統ごとの熟練度と覚えた秘計の保存（PlayerStore）、決着したときの熟練度、M1 から遊ぶ人の扱い
      SelectionService  出撃前の選択（ストーリー・ステージ・キャラクター・秘計）の受け付けと PartyState への反映。秘計は覚えた秘計だけ
      TokugiService  特技ツリーによる成長。キャラクターごとの巻物と覚えた特技の保存（PlayerStore）、覚える要求の検証、出撃したときの補正の固定、決着したときの巻物
      StageService  出撃からロビー帰還までのステージの進行（フェーズ、出撃地点への移動、イベントシーンの同期とスキップ、勝敗の結果）
      ButaiService  戦場の部隊のデータ（位置・兵数・士気）と部隊どうしの交戦。配置から作り、目的地へ位置だけを進め、ReplicatedStorage.Butai の Attribute で複製する。交戦の損害は addKosenLostListener で知らせる
      KyotenService  戦場の拠点の耐久と所属と守備。範囲の中で拠点の軍の下忍が倒れると耐久を減らし、0 で相手の軍に制圧させる。守備を補充し、守備のいない拠点は攻める軍がいる間に耐久を減らす。プレイヤーの制圧数と救援数を数える。ReplicatedStorage.Kyoten の Attribute で複製する
      HeitansenService  兵站線と孤立。拠点の所属とつながりから軍ごとの兵站線を求め直し、孤立した拠点の補充を止める。つながりを通れなくする API と、孤立しない拠点の指定の API と、兵站線の末端の拠点かを引く API を持つ。ReplicatedStorage.Tsunagari の Attribute で複製する
      SaishutsugekiService  兵力と再出撃。倒れた出撃メンバーを兵站線につながった最寄りの安全な味方の拠点の足場から再出撃させ、立たせられたら兵力を1使う。安全な拠点が無ければ本陣の退避地点か退避側から保護付きで出す。兵力0で倒れたら heiryokuZero で知らせる
      JoninService  上忍と首領のデータ（能力値・体力・率いる部隊）と被ダメージの受け口。上忍は部隊とともに動き（目的地を差し替えると部隊を離れて歩く）、首領は本陣にとどまる。ReplicatedStorage.Jonin の Attribute で複製する
      JoninKotaiService  実体化圏で上忍と首領（両軍）の個体を出し入れする。個体は名札と体力バーを付け、データの位置と体力に合わせる。敵軍の個体は出撃メンバーを、味方軍の個体は敵軍の下忍を狙い、予備動作の後に型を出して戦う
      ShohaiService  勝敗の判定。首領の撃破・本陣の制圧・兵力0で倒れたことを受け、同じ再開の中で起きた条件をまとめて判定してステージを終える（同時なら負けを優先）
      HoshinService  上忍が部隊を率いて、配置で決めた方針（攻略・防衛・救援）に沿って部隊の目的地を決める
      MinimapService  ミニマップに出す区画の範囲と、出撃メンバーの位置と向きを Attribute で複製する。部隊の状態を確かめる窓口も持つ
      ShihaiAreaService  支配エリア。兵站線につながった拠点の周りを支配エリアとし、その軍の部隊の交戦の押す力と、上忍と首領の攻撃と防御を上げる。ReplicatedStorage.ShihaiArea の Attribute で複製する
      SerifuService  戦闘中の台詞を画面の端に出す（戦況の台詞は出撃メンバーにだけ、窓口の PlaySerifu は全員に）
      HikeiService  秘計の発動の入口（持ち込み・使用記録・効果の時間管理）。秘計ごとの処理は各サービスが register で登録する。敵軍の上忍と首領の持ち込みは配置の構成から決める
      HyorokoService  秘計の兵糧庫。中にいる味方の通常拠点を、兵站線が切れても孤立しない拠点にする
      RakusekiService  秘計の落石。近くの落石地点に岩を落とし、その区間を相手の軍にとって通れなくする
      FukuheiService  秘計の伏兵。足元に伏兵部隊を潜ませ、近づいた相手を奇襲して士気を下げる
      KishinkaService  秘計の鬼神化。発動者の攻撃と防御を上げ、のけぞらなくする
      DaikatsuService  秘計の大喝。周りの相手の強化の秘計を打ち消し、相手を動揺させる
      DaikakeiService  秘計の大火計。近くの大火計地域に火を放ち、地域の中の相手にまとめてダメージを与える
      BakuhawanaService  秘計の爆破罠。中にいる味方の拠点に罠を仕掛け、耐久が3分の1を下回ったら爆発させて拠点の中の相手を吹き飛ばす
      ChohatsuService  秘計の挑発。周りの相手の上忍を、効果時間の間、発動者のもとへ誘い出して部隊から引き離す
      HikeiHandanService  秘計の判断。敵軍の上忍と首領が、戦場の様子を見て持ち込んだ秘計を使う（味方軍は使わない）
      SenkyoSerifuService  戦況の台詞。戦闘中の戦況の変化（制圧・孤立・接近・上忍の撃破・秘計など）を拾い、出撃したステージの発火の表から台詞を選んで出す
      ActionService  行動の状態遷移（入力、先行入力、被弾による中断）
      DamageService  プレイヤーの被ダメージの窓口
      CameraViewService  クライアントが送るカメラ（視界）の検証と保持。下忍を出撃メンバーの視界の外に出すために引く
      EnemyService  両軍の下忍の個体と窓口で出した敵（下忍と上忍）の体（Humanoid）・動き・モーション・攻撃トークン・被ダメージ。体ごとに軍を持ち、攻撃判定の対象は軍で絞る。交戦中の部隊の個体を前線と控えに並べ、前線の個体に攻撃の動作（当たり判定なし）をさせ、交戦の損害の演出で倒れさせる。使い終えた体はひな形ごとのプールへ返して使い回し、出撃したときにそのステージの両軍の体を先に作っておく。描き方が変わったらここを差し替える
      GeninKotaiService  実体化圏で両軍の部隊の下忍を個体として出し入れする。部隊ごとの個体の数（兵数からの借り出しと返却）、撃破での兵数の減少、交戦の損害で倒れさせる前線の個体、全体の上限のまとまりごとの枠と味方軍の割合、味方軍の個体を出すための枠の返却の求め
      CombatService  攻撃の中身と当たり判定
    Combat/    当たり判定・攻撃を受けた個体の反応（Hanno）・仮エフェクト
  client/   StarterPlayerScripts.Client 入力・HUD・モーションの再生・画面・BGM
    Selection/  出撃前の画面（ストーリーとステージ・キャラクター・特技・秘計の選択と出撃ボタン）の欄と、そこから開く窓（特技ツリー）
    Dialogue    イベントシーンの会話窓
    GekihaHyoji  HUD の撃破数の表示と撃破の演出（加算・連続撃破の札・節目の大見出し・撃破の音）
    HudIsho     戦闘の HUD の共通の意匠（暗い半透明の帯・薄い金属の縁・斜めの切り込み・白から薄い金への太字）
assets/
  weapons/  武器の仮のモデル（Rojo の JSON モデル）。ReplicatedStorage.Weapons に置く
.lune/      Lune のスクリプト（test.luau がテストの実行、lib/testkit.luau が test と expect）
default.project.json  Rojo のインスタンスツリー定義（Remotes・ServerStorage.DebugCommand もここ）
```

マップ（ロビー・区画・地形・建物・目印）は Rojo の管理外で、プレースに保存する。Git には残らない。
ロビーは `Workspace.Lobby`、区画は `Workspace.Stages` の下に置き、目印の形式は [ADR 0006](docs/adr/0006-positions-as-markers-composition-in-code.md) に従う。
`default.project.json` の Workspace にはパーツを足さない。

## 設計メモ

- クライアントは Remotes.Action で「攻撃したい」だけを送る。クールダウン・コンボ・当たり判定はサーバーが決める
- プレイヤーへのダメージは DamageService.damage（攻撃元の位置・威力・反応の種類）を通す。無敵・防御の軽減・のけぞりとダウン・奥義ゲージの増加はそこで決まる
- 行動の種類と引数の検証は `src/shared/Actions.luau` にあり、不正な値はサーバーが捨てる
- 両軍の下忍の個体と窓口で出した敵と、両軍の上忍・首領の個体は、体ではプレイヤーにもほかの個体にもぶつからない（`src/server/CollisionGroups.luau` の衝突のグループ。敵軍は Enemy、味方軍は Mikatagun）。敵は近づいて攻撃するだけである。敵が上に積み重なってプレイヤーが動けなくなるのを防ぐ。重ならないよう、敵はプレイヤーの手前（`Config.luau` の EnemyAI 節の `PlayerGap`）で止まり、ほかの敵とも離れて囲む（立ち位置の計算は `src/shared/EnemySpacing.luau`）。攻撃の当たりは計算で決めるので影響しない
- 両軍の部隊の下忍は、実体化圏で個体として出し入れする（GeninKotaiService。数の計算は `src/shared/GeninKotai.luau`、数値は `Config.luau` の GeninKotai 節、半径は Jittaikaken 節。味方軍の部隊は #82）。体はサーバーの Humanoid（#15 の案A。描き方は #15 で決める）で、体の生成・消去・動き・被ダメージは EnemyService が持つ。兵数は部隊の下忍の全体の数のままで、個体はそのうちの何人かを姿として出したもの（借り出し）。個体の数は兵数を超えず、消した個体は部隊に戻る（兵数は変わらない）。個体が倒れたら（倒した人によらず）兵数を1減らし（`EnemyService.kotaiDefeated`）、拠点の耐久にも数える（爆破罠のとどめは数えない）。部隊が出撃メンバーの誰かから AppearRadius 以内に入ったら出す対象にし、全員から DisappearRadius より離れるまで残す。サーバー全体の上限 MaxKotai（両軍とパーティー全体の合計で 40 体）を、先に近いメンバーのまとまりごとに人数の比で分け（#85。取り分）、取り分の MikataRate（25%。切り捨て）までを味方軍の個体にする（`GeninKotai.planWaku`。1人なら 10 体、離れた2人なら 5 体ずつ）。まとまりの枠は、取り分を近くの部隊の兵数（敵軍の兵数と、味方軍は味方軍の上限までの兵数）を超えないように分け直した数で、余った分はほかのまとまりへ回す（味方軍だけのまとまりの残りは、ほかのまとまりの敵軍が使う）。味方軍の目標はまとまりの味方軍の上限と枠を超えず、敵軍の目標は枠から味方軍が押さえている数（部隊ごとの max(出ている数, min(目標, 出ている数 + 返却の求め)) の和）を引いた残り。目標より多く視界の中に残る味方軍の個体も押さえている数に数えるので、その分は同じまとまりの敵軍が返す（ほかのまとまりの敵軍は減らない）。まとまりの中の部隊へは兵数の比で分ける。まだ出ていない味方軍の分では同じまとまりの敵軍を減らさないので、1人なら、近くに味方軍の部隊がいなければ（いても出ていなければ）敵軍は 40 体まで出せる（兵数が足りずにほかのまとまりへ回す余りからは、まだ出ていない味方軍の分も除く）。返却の求め（敵軍の個体に枠を返させる数）は、今出せる味方軍の部隊だけが持つ（`GeninKotai.updateRequests`）。今出せるのは、部隊の周りに出し入れしてよい位置があり、まとまりの味方軍の予算（味方軍の目標 − まとまりの味方軍の出ている数）が 1 以上のとき。今出せなくなったら求めを取り下げ、そのまとまりの敵軍の補充も止めない。求めは足りない数とまとまりの味方軍の予算を超えず、MikataReclaimStep（2）増やすのは、まとまりの前の返却が済んでいる（敵軍の出ている数 ≤ 今の求めで決めた敵軍の目標）ときの、足りない数の多い1部隊だけ。求めた分だけ敵軍の目標を減らす（部隊ごとの目標は兵数の比）ので、1回の判断で返すのは 2 体ずつ（待っている間に撃破で前の返却が済むと求めが1段増え、その後に返せるようになった判断では求めの数まで返す）。返却を求めている間は味方軍が待ち、そのまとまりの敵軍を補充しない。撃破などで空いた枠は、待っている味方軍に先に回る。味方軍の部隊が離れたら（目標が 0 になったら・部隊がいなくなったら）求めを取り消し、メンバーが1人も重ならないまとまりへ移ったら 0 から積み直す。目標より多い個体は、出撃メンバーから遠い個体から戻す。味方軍の枠を空けるために敵軍の個体を戻す分（`GeninKotai.returnCounts` の reclaim）は視界の外の個体だけを戻し、遠くても視界の中の個体は消さない（`GeninKotai.canReclaim`。戻せない間は味方軍が待つ）。まとまりの枠が減った・部隊がまとまりから外れたなど、味方軍によらない分（normal）は、出し入れの決まり（視界の外か、全員から PopDistance より遠い。`GeninKotai.canPop`）で戻す。味方軍の部隊と、どのまとまりにも入らない敵軍の部隊は部隊ごとに戻し、まとまりに入る敵軍は「まとまりの敵軍の部隊の出ている数の合計 − 目標の合計」を、まとまりの敵軍の全部隊の個体から遠い順に戻す（`GeninKotai.pickGroupReturns`。reclaim を先に視界の外の個体から選ぶ。ある部隊の個体がすべて視界の中でも、ほかの部隊の視界の外の個体から返す。敵軍の部隊ごとの目標は出す側にだけ使うので、目標より多い部隊と少ない部隊が残ることがある）。足りない部隊には味方軍の部隊から先に、部隊の位置の周り（Spread の円の中）に、まとまりの枠の残りと MaxKotai の残りまで、1回の判断で MaxPerTick 体まで出す（`GeninKotai.fill`）。味方軍は、まとまりの味方軍の目標の残りも超えない（目標が減った部隊の個体が視界の中で残る間に、同じまとまりのほかの部隊へ出さないため）。交戦で兵数が個体の数より少なくなったら多い分をすぐに戻し、部隊がいなくなったら個体を消す。体の色は軍のクランの色（味方軍はストーリーのクラン、敵軍は敵軍のクラン。`Stages.clanOf`。試験用ステージと伊賀第1ステージは、味方軍が伊賀の青、敵軍が風魔の紫）。敵軍の個体は、戦う相手（EnemyAI 節の AggroRange 以内のプレイヤー）がいなければ、部隊の位置の周りの自分の位置へ戻り、部隊について歩く。味方軍の個体はプレイヤーを狙わず、攻撃もせず（攻撃トークンの候補にも入らない）、いつも部隊について歩く（交戦していなければ、ほかの下忍とも戦わない。交戦中は前線に並ぶ。下の交戦の項目）。体の衝突は軍のグループ（敵軍は Enemy、味方軍は Mikatagun）で、プレイヤーにもほかの個体にもぶつからない。プレイヤーの攻撃（技・奥義・毒手裏剣の毒）と味方軍の上忍・首領の型は敵軍の体にだけ当たる（`EnemyService.getTargets` に軍を渡して絞る）。大火計と爆破罠は使った軍の相手の軍の体に当たり（敵軍の上忍が使えば、味方軍の下忍の個体にも当たる）、部隊の兵数の割合を個体として出ていない分にだけ掛け、個体は1体ずつダメージで倒す（二重に数えない。両軍で同じ）。プレイヤーが倒した体の撃破（`EnemyService.gekiha`）は、倒れた体の軍を渡す。窓口の `DumpGeninKotai`（両軍の部隊ごとの軍・兵数・個体の数・目標・まとまりの番号 `group`・味方軍の返却の求め `request` と、`cap`・`mikataRate`・軍ごとの個体の数 `totals`）・`DumpKotaiHaibun`（まとまりごとの取り分 `share`・枠 `quota`・味方軍の上限 `mikataCap` と目標 `mikataTarget`・押さえている数 `held`・敵軍の枠 `tekiQuota`・返却の求めの合計 `request`・補充の停止 `tekiHojuStopped`）・`DumpEnemies`（体ごとの `gun`）・`SetSpawning`（出し入れを止める）・`ClearEnemies`（両軍の個体を部隊へ戻す）・`LogSpawn`（倒れて兵数を減らした行と、枠の返却を求めた・減らした・取り下げた・外した・取り消した行、敵軍の補充を止めた・再開した行、まとまりごとに敵軍の個体を戻した・見送った行も、変わったときに出す）で確かめる
- 下忍の個体の出し入れは、出撃メンバーの視界の外で行う（#81）。クライアントは戦闘の間、カメラの位置・向き・縦の画角・画面の横と縦の比を `Remotes.ReportCameraView` で送り（`src/client/Controllers/CameraViewController.luau`、間隔は `Config.luau` の CameraView 節の Interval）、サーバーの CameraViewService が検証して持つ（判定は `src/shared/CameraView.luau`）。型・有限の値・向きの長さ・画角と比の範囲が合わない値と、キャラクターから MaxDistance より遠いカメラは捨てる。最後に届いてから Stale 秒を過ぎたら、キャラクターの頭の高さから体の向きを見ているとみなす。倒れた人も、体が残っている間は視界に数える。カメラから FarDistance より遠い位置は見えないとみなす。個体を出し入れする位置（地面の高さ）の周りの半径 GeninKotai 節の ViewMargin が誰かの視界にかかれば、その位置では出し入れしない。ただし、出撃メンバー全員から PopDistance より遠い位置（実体化圏の縁の遠く）なら、視界の中でも出し入れする（`GeninKotai.canPop`）。味方軍の枠を空けるために敵軍の個体を戻すとき（#82）だけは、遠くても視界の中では戻さない（`GeninKotai.canReclaim`）。出せる位置が無ければ次の判断まで見送る。窓口の `DumpCameraView`・`CheckCameraView`（8方向の地点が視界にかかるか）・`LogSpawn` で確かめる
- 下忍の個体の上限（`Config.luau` の GeninKotai 節の MaxKotai。両軍の合計）は、近い出撃メンバーのまとまりごとに人数の比で分ける（#85。計算は `src/shared/KotaiHaibun.luau`、距離は KotaiHaibun 節）。GroupDistance 以内のメンバーをたどってつないだものを1つのまとまりにする。離れた4人なら 1/4 ずつ、4人が1か所なら全部を1つのまとまりに使う。部隊は両軍とも一番近いメンバーのまとまりに数え、まとまりの枠は近くの部隊の兵数の合計（味方軍の兵数は、まとまりの味方軍の上限まで）を超えず、余った分はほかのまとまりへ回す。味方軍の個体は、まとまりの取り分の MikataRate までにする（両軍の分け方は上の下忍の個体の項）。倒れているメンバーは配分に数えない。窓口の `DumpKotaiHaibun` で確かめる
- 下忍の個体の体（EnemyService の Humanoid のモデル。窓口で出した敵も同じ）は、使い終えたら壊さずに、ひな形（種類・軍・色）ごとのプールへ返して使い回す（#83。数え方は `src/shared/KotaiPool.luau`、数値は `Config.luau` の KotaiPool 節）。返すのは、部隊へ戻したとき（`EnemyService.remove`・窓口の `ClearEnemies`）、倒れた姿を EnemyAI 節の CorpseLifetime 秒だけ見せ終えたとき、戦闘のフェーズが終わって片付けるときで、プールが MaxIdle まで埋まっていれば壊す。取り出した体は、新しく作った体と同じ状態（名前・体力・速さ・頭上の表示・Humanoid の状態・反応・毒の煙・ハイライト・衝突のグループ・固定・物理の持ち主・速度・読み込みの扱い）に戻してから出し、攻撃トークンの記録は返すときに消す。遅れて届く攻撃（技と型の飛び道具）は、判定を出したときの体の印（`EnemyService.useOf`。体を出すたびに変わる）を覚え、届いたときに印が変わっていたら当てない（届くまでに同じ体が別の場所に出し直されていることがあるため）。体は Humanoid の Dead の状態にしない（Dead になった Humanoid は体力を戻しても生き返らないことがあるため）。体力が 0 になったことを HealthChanged で受けて倒れたときの処理（撃破数・`gekiha`・`kotaiDefeated`・攻撃トークンの返却）を1回だけ走らせ、Physics の状態にしてその場に倒す（吹き飛んでいる体は今までどおり着地して倒れたまま残る）。奈落に落ちた体は倒れたことにして、すぐにプールへ返す（飛んでいる体は Hanno が、歩いて落ちた体は HumanoidRootPart が workspace から外れたことで見つける）。プールの体は workspace の `KotaiPool` フォルダに、区画とロビーから遠い地面の下（FallenPartsDestroyHeight より上）で固定して置き、プールに置いている間だけ体の ModelStreamingMode を Persistent にする（出ている間は新しく作った体と同じ扱い）。workspace の外に置くと取り出すたびに体全体をクライアントへ複製し直し、StreamingEnabled の読み込みから外れても読み込み直しで送り直すため（ADR 0003 の通信量）。プールの体は敵の表に入れないので、攻撃判定・狙い・攻撃トークン・窓口の対象にならない。出撃したら（`StageService.started`）、そのステージの両軍の体を Prewarm（敵軍 40・味方軍 10。個体の上限と同数）まで、1フレームに PrewarmPerFrame 体ずつ作ってプールに置き、そのステージで使わないひな形のプールの体は壊す。窓口の `DumpGeninPool`（ひな形ごとの先読みの数 `prewarm`・作った数 `created`・取り出した数 `taken`・返した数 `returned`・壊した数 `destroyed`・プールにある数 `idle`・出ている数 `inUse`）と、`DumpEnemies` の `uses`（2 以上なら使い回した体）・`state`（Humanoid の状態）・`anchored` で確かめる。窓口の `RecycleEnemy`（生きている体を1体プールへ返し、同じ体をすぐ出し直す）で、出し直す前に投げた飛び道具が当たらないことを確かめる
- 敵軍の下忍（下忍の個体と窓口で出した下忍）は、狙うプレイヤーの攻撃トークン（計算は `src/shared/KogekiToken.luau`、数値は `Config.luau` の KogekiToken 節）を持つときだけ攻撃する。味方軍の下忍の個体は攻撃トークンの候補に入らない。1人のプレイヤーの攻撃トークンは PerPlayer 個で、Range の内にいる下忍に近い順で渡す。持たない下忍は、攻撃する下忍より WaitGap だけ外で囲んで待つ。攻撃した下忍は攻撃トークンを返して Rest 秒休み、返した攻撃トークンは Interval 秒後に次の下忍へ渡る。倒れた下忍、吹き飛んで倒れている下忍、ほかのプレイヤーを狙った下忍、Range より離れた下忍も返す（すぐ次の下忍へ渡る）。受け取ってから MaxHold 秒たっても攻撃しない下忍は返して休む。攻撃する下忍は、待っている下忍を避けずに、Humanoid が目標の手前で止まる分（約 0.8 スタッド）だけ内側を目指し、攻撃が届く距離の内で止まる。上忍は攻撃トークンなしで攻撃する。窓口の `SpawnEnemies` で下忍を囲ませ、`DumpKogekiToken`・`LogKogekiToken`・`DefeatEnemy` と `DumpEnemies` の `token` で確かめる
- 攻撃を受けた敵（下忍の個体と窓口で出した敵と、上忍・首領の個体）の反応は `src/server/Combat/Hanno.luau` が決める（数値は `Config.luau` の EnemyReaction 節）。吹き飛びと打ち上げは物理演算に任せず、技の吹き飛ばす強さ（`Knockback`）から決めた初速と重力の軌道（`src/shared/Trajectory.luau`）で、HumanoidRootPart を固定してフレームごとに動かす。空中で受けた攻撃は軌道をやり直し（追撃で浮き直す）、足が地面（`Ground.raycast`）に届いたら仰向けに倒れ（ダウン）、しばらくして起き上がる。飛んでいる間は前のフレームの位置から光線を当て、壁や天井に当たったら面へ向かう速さを消して、面に沿って滑らせる（壁や屋根を通り抜けない。当たり判定の無い部品には当てない）。急な面には着地せず、5 秒たっても着地できなければその場に倒れる。地上でののけぞりは短く止まるだけ。上忍は反応を弱める倍率で短く飛び、のけぞらない。窓口の `DumpEnemies` で受けた攻撃の数（`hits`）と反応の状態（`hanno`）を確かめる。`SetEnemyAI false` で敵の動きと攻撃を止めると、決めた位置の敵に技を当てて確かめられる
- 奥義の中身は CombatService.registerOugi でキャラクター定義の `ougi` ごとに登録し、技（判定と時間）は `Config.luau` の Ougi 節の Timelines に置く。奥義は、地上ののけぞりとガードで受けた硬直の最中にも割り込んで出せ、ダウンと起き上がりの最中は出せない（判定は `src/shared/OugiHatsudo.luau`。#117 の仮採用）。奥義の入力の結果（出したか、出せなかった理由とそのときの行動・本数）は窓口の `DumpOugi <プレイヤー名>` で確かめる。酉花の毒手裏剣は周りの12方向へ毒手裏剣を撒き、当てた敵を毒にする（`EnemyService.poison`、数値は `Config.luau` の Poison 節）。近くでは直線が重なるので、技の `HitOnce` で同じ時刻の判定を1体に1回だけ当てる。毒の間は間隔ごとにダメージを与え、とどめは酉花の撃破に数える。窓口の `DumpEnemies` の `poison`（毒の残り秒数）で確かめる。石舟斎の無刀取りは、周りを打ち上げてから高さのある円柱の判定で空中の敵を斬り続け（空中で当たるたびに浮き直す）、最後の一撃で吹き飛ばす。空中への斬撃の段数は Timelines.MutoDori の2つ目の判定の `Repeat` で、`DumpEnemies` の `hits` で数える。金鬼の金遁は、長い溜めの後、輪の判定（`HitShape` の Ring。内側と外側の半径の間に当たる）を内側から外へ広げて打ち上げ、最後の輪で周り全体を吹き飛ばす。`DumpEnemies` の `firstHitAgo`（最初に当たってからの秒数）で、内側の敵ほど先に当たったことを確かめる
- 撃破数・制圧数・救援数と奥義ゲージは Player の Attribute（`Gekihasu`・`Seiatsusu`・`Kyuensu`、本数の `OugiStock`、次の1本までの量の `OugiGauge`）に持たせ、HUD は撃破数と奥義ゲージの変更を購読する。どれも出撃したときに 0（奥義ゲージは初めの値）に戻す。窓口の `SetGekihasu`・`SetSeiatsusu`・`SetKyuensu` で書き換える
- HUD の撃破数の表示と撃破の演出（#182）は GekihaHyoji が持つ（判断は `src/shared/GekihaEnshutsu.luau`、仮の値は `Config.luau` の GekihaEnshutsu 節、意匠は HudIsho）。数字は `Gekihasu` をすぐそのまま出し、増えた分だけを Matome 秒（0.08）の窓にまとめて飾る（1体は数字を小さく広げて斬線、2体以上は「+N」を数字へ吸い込ませる）。連続撃破（最後の撃破から RenzokuWindow 秒の内の本人の撃破）は表示だけの勢いで、撃破の左の札に出す。100 ごとの節目は大見出し（500 ごとは強め、1000 ごとは「千人撃破」）を、ほかの画面の部品と重ならない置き場所に出し、置けない画面と残り時間の危険（赤）の間は札に縮める。初めて読んだ値・減った値・同期の印（Player の Attribute の `GekihasuDoki`。出撃の初期化と `SetGekihasu` が撃破数と同じ値を書く）と、戦闘のフェーズの外・イベントシーン・待機中の増加は飾らない。窓口の `AddGekihasu <プレイヤー名> <数>` は撃破と同じ足し方で演出を出し、`SetGekihasu` は演出を出さずに書き換える。`SetEnshutsuKeigen <プレイヤー名> <on|off|auto>` で演出の軽減（Player の Attribute の `EnshutsuKeigen`。auto は Roblox の設定のモーションの軽減）を、`SetHealth <プレイヤー名> <体力|max>` で体力を決める。出した飾りは PlayerGui.HUD.Gekihasu の Attribute（`KasanKaisu`・`SaigoKasan`・`RenzokuDankai`・`FushimeKaisu`・`SaigoFushime`・`SaigoKatachi`・`Keigen`）で確かめる
- 数値調整は `src/shared/Config.luau` に集約している
- ステージの配置は、構成（拠点の種類と軍、つながり、部隊、敵軍の上忍と首領の秘計の持ち込み）を `src/shared/Haichi.luau` に、位置をプレースの目印に置く（ADR 0006）。試験用ステージ `Test` は目印の位置もコードに持ち、テストプレイ中に目印を作る。窓口の `Shutsugeki <プレイヤー名> Test` で出撃し、`DumpHaichi Test` で読み込んだ配置を見る
- ステージの進行は StageService が持つ。フェーズはロビー → 開始のイベントシーン → 戦闘 → 終了のイベントシーン → リザルト → ロビーの順に進み、遷移は `src/shared/StagePhase.luau` が決める。ほかのサービスは `StageService.started`・`finished`・`phaseChanged` を受けて、始める処理と片付けをする
- 戦場の部隊は ButaiService がデータで持ち（ADR 0003）、目的地へ経由点をたどって位置だけを進める（計算は `src/shared/Butai.luau`）。クライアントは `ReplicatedStorage.Butai` の部隊ごとの Configuration の Attribute（`Position`・`Gun`・`Heisu`・`Shiki`・`Jonin`、交戦の相手の `Kosen`、ミニマップに出す状態の `DisplayName`・`Jotai`・`Junban`・`Muki`・`Ikisaki`・`Geigeki`・`KosenHeisu`・`Kusen`・`KosenOwari`）を読む。窓口の `DumpButai`・`AddButai`・`MoveButai`・`SetButaiPosition`・`ShowButai`・`DumpKosen`・`DumpButaiJotai`・`LogButaiJotai` で確かめる
- 拠点は KyotenService がデータで持つ（計算は `src/shared/Kyoten.luau`、耐久の値は `Config.luau` の Kyoten 節）。範囲の中でその拠点の軍の下忍が倒れると耐久が減り、0 で相手の軍が制圧する。減らすのは部隊の兵数の減少（`ButaiService.heisuLost`。下忍の個体の撃破も兵数を減らす）と、窓口で出した部隊に属さない下忍の撃破（`EnemyService.gekiha`）。クライアントは `ReplicatedStorage.Kyoten` の拠点ごとの Configuration の Attribute（`Gun`・`Taikyu`・`MaxTaikyu`・`Honjin`・`Position`・`Size`・`Yaw`・`Bottom`・`DisplayName`・`Koritsu`・`NeverIsolated`）を読む。窓口の `DumpKyoten`・`SetKyotenTaikyu`・`SetKyotenGun`・`ShowKyoten`・`DefeatEnemies` で確かめる
- 拠点の守備（範囲の中にいるその拠点の軍の部隊）は、耐久が残る間、`Config.luau` の Kyoten 節の上限まで間隔ごとに補充する。守備のいない拠点は、攻める軍（相手の軍の部隊と、敵軍の拠点では出撃したプレイヤー）が範囲の中にいる間に耐久が減る。制圧は拠点の陥落として `ShikiService.notify` で士気に知らせる。窓口の `RemoveButai` で守備を外して確かめる
- 兵站線は HeitansenService が、拠点の制圧・つながりを通れなくしたとき・戻したとき・孤立しない拠点の指定のたびに求め直す（計算は `src/shared/Heitansen.luau`）。孤立した拠点は守備を補充しない。落石は `HeitansenService.block`、兵糧庫は `setNeverIsolated` を使う。兵站線の末端（本陣でない拠点のうち、兵站線に入っているつながりが1本だけの拠点。判定は `Heitansen.isMattan`）は `HeitansenService.isMattan` で引く。クライアントは拠点の Attribute の `Koritsu`・`NeverIsolated` と、`ReplicatedStorage.Tsunagari` のつながりごとの Configuration の Attribute（`KyotenA`・`KyotenB`・`Heitansen`・`BlockedMikatagun`・`BlockedTekigun`）を読む。窓口の `DumpHeitansen`・`BlockTsunagari`・`UnblockTsunagari`・`SetNeverIsolated`・`ShowHeitansen` で確かめる
- 落石地点と大火計地域は、区画の目印（`Mejirushi.RakusekiChiten`・`DaikakeiChiiki`）だけで完結させる。出撃したときに HaichiService が読み、構成の拠点とつながりと突き合わせて警告を出す。秘計の発動者から `Config.luau` の Hikei 節の `TargetRange` 以内で一番近い地点は `HaichiService.nearestRakusekiChiten`・`nearestDaikakeiChiiki` で引く。クライアントは仮の目印（旗と地面の枠）を出し、名札は拠点の名札と合わせて選んで出す（下の名札の項）。窓口の `DumpHikeiMejirushi`・`FindHikeiChiten` で確かめる
- 支配エリアは ShihaiAreaService が、兵站線を求め直すたびに求め直す（判定は `src/shared/ShihaiArea.luau`、半径と倍率は `Config.luau` の ShihaiArea 節）。兵站線につながった拠点の中心から半径以内がその拠点の軍の支配エリアで、重なる地点は中心が近い拠点の軍のものにする。孤立した拠点は持たない。自分の軍の支配エリアの中では、部隊の交戦の押す力と、上忍と首領の攻撃と防御が上がる。クライアントは `ReplicatedStorage.ShihaiArea` の拠点ごとの Configuration の Attribute（`Gun`・`Position`・`Radius`）を読む。窓口の `DumpShihaiArea`・`ShowShihaiArea` で確かめる。交戦の押す力と倍率は `DumpKosen`、上忍の攻撃と防御は `DumpJonin` に出る
- 上忍と首領は JoninService がデータで持つ（計算は `src/shared/Jonin.luau`）。上忍は率いる部隊の位置に合わせ、首領は本陣の中心に置く。能力値は `Config.luau` の Stats 節の Jonin・Shuryo。クライアントは `ReplicatedStorage.Jonin` のキャラクター ID ごとの Configuration の Attribute（`Position`・`Health`・`MaxHealth`・`Gun`・`Butai`・`Shuryo`・`DisplayName`・`Kotai`）を読む。窓口の `DumpJonin`・`SetJoninHealth` で確かめる。上忍の目的地は外から差し替えられる（`JoninService.overrideMokutekichi`。挑発が使う）。差し替えている間は部隊に合わせず、個体が出ていれば個体が目的地へ歩き、出ていなければデータの位置を上忍の歩く速さ（Stats 節の WalkSpeed）で部隊を進める間隔ごとに進める（計算は `Jonin.approach`）。目的地からは `Config.luau` の Jittaikaken 節の HomeRadius の距離で止まる。差し替えを外すと（`releaseMokutekichi`）、いきなり部隊の位置へ移さず、歩いて部隊へ戻ってから合わせ直す。差し替えている間と部隊へ戻る途中の上忍は、部隊の交戦で上忍同士の戦いに加わらない。`DumpJonin` の `mokutekichi`（差し替えた目的地）と `returning`（部隊へ戻る途中）で確かめる
- 上忍と首領の被ダメージの受け口は `JoninService.damage`（威力・攻撃したプレイヤー・反応）の1つで、プレイヤーの攻撃（CombatService）も秘計（大火計・爆破罠）もここを通す。与ダメージは威力を防御で軽減した値（`Stats.damage`）。倒れたら、率いていた部隊の士気を下げ、攻撃したプレイヤーの撃破数に1を足し、`JoninService.defeated`（キャラクター ID と倒したプレイヤー）で知らせる。士気の出来事（上忍の撃破）はこれを受けて ShikiService が知らせる。毒手裏剣の毒もデータの上で進む（`JoninService.poison`）。窓口の `DamageJonin`・`PoisonJonin` で確かめる
- 上忍と首領（両軍）の個体は JoninKotaiService が実体化圏で出し入れする（判定は `src/shared/Jittaikaken.luau`、半径は `Config.luau` の Jittaikaken 節）。出撃メンバーの誰かが AppearRadius 以内に近づくと、仮の見た目（`Appearance.createModel`）に軍の色の体力バーを付けて地面の高さ（`Ground.placeCharacter`）に出し、全員が DisappearRadius より離れると消す。体力はデータに残るので、離れて戻っても同じ体力で出直す。出ている間は個体の位置をデータへ写し、戦う相手がいなければ、戻る位置（`JoninService.homeOf`。率いる部隊の位置、首領は本陣の中心、目的地を差し替えた上忍はその目的地）から離れたら歩いて向かう。倒れた個体はその場に倒れ、CorpseLifetime 秒後に消える。敵軍の個体はプレイヤーの攻撃判定の対象になる（`JoninKotaiService.getTargets`）。窓口の `DumpJoninKotai` で確かめる
- 敵軍の上忍と首領の個体は、出撃メンバーと戦う（判断は `src/shared/Kata.luau`、型と数値は `Config.luau` の Kata 節）。考える間隔（Jittaikaken 節の Interval）ごとに、狙う相手（最後に攻撃してきた相手か、一番近い相手）を選んで間合いまで近づく。上忍は率いる部隊の位置から ChaseRadius の円の中、首領は本陣の範囲の中を追いかけ、外へは出ない。型を選べる時刻になったら、間合いに入っている型から重みで1つ選んで出す（首領は首領だけの型も選ぶ）。予備動作の間は狙う相手の方を向いて止まり、足元に判定の範囲を赤く描いて体を光らせる（`Vfx.area`・`Vfx.glow`）。判定は攻撃判定の形（HitShape）で出し、プレイヤーへのダメージは被ダメージの窓口（`DamageService.damage`。威力は 型の倍率 × 攻撃）を通すので、無敵・ガード・防御の軽減はほかの被ダメージと同じに決まる。型の最中も通常攻撃ではのけぞらず、吹き飛びと打ち上げを受けると型をやめる。型のモーションは武器種の行動のモーションを流用する（`Motions.forKata`）。戦う相手は軍ごとの相手（候補の一覧と攻撃の当て方。`JoninKotaiService.setAite`）で渡す。敵軍の上忍と首領が考えるたびに、`JoninKotaiService.setHikeiDecider` で登録した秘計の判断を呼ぶ（個体として出ていなくても呼ぶ）。窓口の `SetJoninAI false` で戦いと秘計の判断を止め、`UseKata` で型を1回出させ、`DumpJoninKotai` の `target`・`kata`・`lastHit` で確かめる
- 味方軍の上忍と首領の個体は、敵軍の下忍を狙い、敵軍の個体と同じ戦い方（狙う相手の選択・間合い・型）で戦う。敵軍の下忍の個体と窓口で出した敵（`EnemyService.getTargets` に敵軍を渡す）を狙う。プレイヤーと味方軍の下忍の個体と敵軍の上忍・首領の個体は狙わず、型の判定も当てない（上忍同士は部隊の交戦でデータの上で戦う）。下忍の個体は防御を持たないので、与ダメージは 型の倍率 × 攻撃 のまま。`EnemyService.damage` に攻撃したプレイヤーを渡さないので、倒しても誰の撃破数にも数えない（倒れた下忍の個体は部隊の兵数を1減らす）。予備動作の範囲と体の光は青で描き、敵軍の赤と見分ける。能力値は Stats 節の MikatagunScale で敵軍より低い。味方軍の上忍と首領は秘計を使わない（秘計の判断を呼ばない）。窓口の `UseKata` に敵軍の下忍の名前（`SpawnEnemy` が返す名前か `DumpEnemies` の `gun` が Tekigun の `name`）を渡して型を出させ、`DumpEnemies` の `health` と `DumpJoninKotai` の `lastHit` で確かめる
- 部隊の目的地は HoshinService が、配置で部隊ごとに決めた方針（攻略・防衛・救援）に沿って `Config.luau` の Hoshin 節の間隔ごとに決め直す（判断は `src/shared/Hoshin.luau`）。攻略はつながりの先の道のりが一番近い相手の拠点、防衛は担当の拠点に近づいた相手の部隊、救援は耐久が減って攻められている自分の軍の拠点を目指し、目指す先が無ければ担当の拠点へ戻る。つながりの経由点をたどり、その軍が通れないつながりは通らない。外から目的地を差し替える API（`HoshinService.overrideKyoten`・`overridePosition`・`release`）を持つ。首領は本陣の範囲にとどまる（`JoninService.setPosition` が範囲の縁へ寄せる）。窓口の `DumpHoshin`・`SetHoshinAI`・`SetHoshin`・`OverrideMokutekichi`・`SetJoninPosition` で確かめる。`SetHoshinAI false` で判断を止めると、方針で動く部隊はその場で止まる。方針で動く部隊を窓口で動かすときは `OverrideMokutekichi` を使う（`MoveButai` は次の判断で目的地が戻る）
- 孤立・撤退・部隊を失った上忍（#102）も HoshinService が同じ間隔で判断する（判断は `src/shared/Hoshin.luau` の `decide`・`decideJonin`、仮の値と判断の順は `Config.luau` の Hoshin 節）。相手の拠点を通らずに本陣へつながった自分の軍の拠点へ行けない攻略の部隊は、つなぎ直す最初の相手の拠点を兵数が足りれば攻め（再接続）、足りなければ自分の軍の拠点へ下がって待つ。味方の本陣を攻める敵軍の攻略の部隊は、後方の拠点を失ったら迂回路で撤退し、無ければ帰り道を開く拠点を突破し、どちらも無ければ待つ（撤退する間は、離れる拠点の中か後ろの相手との交戦と順番待ちから `ButaiService.ridatsu` で離れ、その相手とはしばらく交戦を始めない。前の相手とは戦う）。部隊を失った上忍は、本陣からの道のりが近い安全な自分の軍の拠点へ、つながりの道に沿って歩いて合流し（`JoninService.walkToKyoten`）、着いたら防備する。待つ・動く理由は部隊の Configuration の Attribute の `Riyu`（`Koryaku`・`Geigeki`・`Kyuen`・`Shubi`・`Kikan`・`Saisetsuzoku`・`Senryoku`・`Tettai`・`Toppa`・`KeiroNashi`・`Junban`・`Senpuku`・`Sashikae`・`Teishi`）と判断が目指す拠点の名前の `Mokuhyo`（次に向かう拠点の `Ikisaki` と別）、部隊を失った上忍の Configuration の Attribute の `Jotai`（動きのコード。`Gouryu`・`Bobi`・`Chohatsu`、その場で待つ間は `Taiki`）・`Riyu`（`Gouryu`・`Bobi`・`KeiroNashi`・`Kiken`・`Chohatsu`・`Teishi`）・`Ikisaki`（合流先の拠点の名前）で複製する。窓口の `DumpRiyu`（複製した状態・理由・行き先）・`DumpHoshin`（判断の理由 `riyu`・撤退の続きか `tettai`・一つ前に着いた拠点 `prevKyoten`・離れている残りの秒数 `ridatsu` と、部隊を失った上忍の判断 `jonin`）・`DumpJonin`（`jotai`・`riyu`・`ikisaki`・`kikan`）・`DumpButai`（`riyu`・`mokuhyo`・`ridatsu`）で確かめ、`WarpButai <部隊 ID> <拠点 ID> [一つ前の拠点 ID]`（部隊を拠点に着いたことにする）・`RemoveButai`（上忍を取り残す）・`SetKyotenGun`（門前を奪い返して兵站を切る）・`BlockTsunagari`・`UnblockTsunagari` で再現する
- 敵味方の部隊が近づくと交戦を始め、決着までその場にとどまる。相手は1部隊ずつで、交戦中の敵の手前に来た部隊は待つ。組み方と損害の計算は `src/shared/Kosen.luau`、距離と係数は `Config.luau` の Kosen 節。交戦の損害（交戦の計算で減った兵数）は、個体の撃破や秘計の減少と分けて `ButaiService.addKosenLostListener` で、兵数を減らした同じ処理の中で知らせる（BindableEvent の知らせは後の再開に回ることがあり、その間に個体の出し入れが多い分の個体を部隊へ戻してしまうため）。窓口の `DumpKosen` の `songai` に、交戦を始めてからの交戦の損害の合計を出す
- 交戦中の部隊の下忍の個体は、下忍同士が斬り合う姿で見せる（#89。並びの計算は `src/shared/Zensen.luau`、数値は `Config.luau` の Zensen 節）。勝敗と損害は部隊のデータの計算に従い、個体の攻撃は見た目だけである。EnemyService が考える間隔ごとに、交戦の組ごとに両部隊の個体を、2つの部隊の位置を結ぶ線の中ほど（前線）と、その後ろの控えの列に並べる。前線に並ぶのは部隊ごとに前線幅（Kosen 節の Zensenhaba、10 体）まで、両軍の前線の列は Gap だけ離れて向かい合い、個体はみな相手の部隊の方（自分の部隊から相手の部隊への向き）を向く。列は前線幅の数の決まった位置を持ち、個体は前の並びの位置を引き継ぐ（前の個体が倒れたら同じ位置の後ろの控えが前へ出て、ほかの個体は動かない。控えがいなければ空けたままにし、詰め直さない）。並ぶ位置に着いた前線の個体は、向かい合う相手（相手の前線の同じ位置の個体。いなければ隣の位置の個体）へ AttackInterval 秒（と乱数の秒数）ごとに攻撃の動作をする。攻撃の動作は `Motions.Genin.Attack` を個体の Animator で再生し、ID が 0 の間は正面に小さな斬撃の仮エフェクト（`Vfx.slash`。当たり判定・接触・空間クエリから外したパーツ）を出す。ダメージも反応も起こさず、プレイヤーにも当たらない。交戦の損害で兵数が減ったら、GeninKotaiService がその部隊の前線の個体を減った数だけ倒れさせる（`EnemyService.defeatZensen`。並ぶ位置に着いている向かい合う相手がその時に攻撃の動作をする。前線の個体が出ていない・足りなければ出ている分だけで、足りない分は数えるだけ）。倒れさせた個体はすぐに個体の表から外し、撃破数・兵数・拠点の耐久・救援数に数えない（`kotaiDefeated` も `gekiha` も知らせない。耐久は交戦の損害の `heisuLost` で減っている）。それでも兵数が個体の数より少なければ、多い分を部隊へ戻す。交戦中の敵軍の個体は、Zensen 節の AggroRange（15 スタッド）以内のプレイヤーを攻撃トークンに従って狙い、離れたら前線へ戻る。味方軍の個体はプレイヤーを狙わない。プレイヤーが倒した交戦中の個体は、ほかの個体と同じく部隊の兵数を1減らす。決着したら、残った個体は部隊について歩く（敵軍はプレイヤーを狙う）。窓口の `DumpKosenKotai`（交戦の組ごとの前線の個体の名前・正面と相手の部隊の方向の角度の差・向かい合う相手・控えの数・プレイヤーを狙う数・交戦の損害の合計 `songai`・演出で倒した数 `taoshita`・倒さなかった数 `fusoku`）と `LogSpawn`（演出で倒した行）で確かめる。`SetKosenAggro false` で交戦中の敵軍の個体がプレイヤーを狙うのを止めると、前線の攻撃の動作がプレイヤーに当たらないことを、攻撃トークンの攻撃と分けて確かめられる
- 戦闘のフェーズには制限時間（`Config.luau` の Stage 節）があり、終了予定の時刻を workspace の Attribute `BattleDeadline`（`workspace:GetServerTimeNow` の時刻）に置く。過ぎると時間切れで負ける。窓口の `SetDeadline <残り秒数>` で縮められる
- 勝敗は ShohaiService が判定する（計算は `src/shared/Shohai.luau`）。勝ちは敵軍の首領の撃破と敵軍の本陣の制圧、負けは味方軍の首領の撃破と本陣の陥落と、ソロ（1人で出撃した戦い）で戦闘中に倒れたこと（`SoloShibo`。リザルトは「力尽きた」）と、兵力0で倒れたこと。条件は `JoninService.defeated`・`KyotenService.seiatsu`・`SaishutsugekiService.soloShibo`・`SaishutsugekiService.heiryokuZero` で受けて溜め、`task.defer` で今の再開の終わりにまとめて判定し、`StageService.finish` を1回だけ呼ぶ。判定の時点でソロのプレイヤーが戦闘中に倒れて横たわっていれば（`SaishutsugekiService.soloShiboDown`。倒れた知らせの受け手がまだ動いていなくても）、`SoloShibo` も同時の条件に入れる。同じ再開の中で起きた条件は同時とみなして負けを優先し、勝ちどうし・負けどうしは首領の撃破・本陣・ソロで倒れた・兵力0・時間切れの順で理由を選ぶ。時間切れは StageService が決め、先に決着していれば finish を受け付けない。決着すると、部隊（ButaiService）・上忍と首領（JoninService）・その個体（JoninKotaiService）・下忍の個体（EnemyService・GeninKotaiService）を各サービスが片付ける。窓口の `DumpStage` の `result` で勝敗と理由を確かめる
- 人数による調整は、出撃したときのメンバーの数で決める（計算は `src/shared/PartySize.luau`、倍率は `Config.luau` の PartySize 節）。敵軍の上忍と首領の体力の最大（JoninService）と、出撃したときの兵力（SaishutsugekiService）に倍率を掛け、途中で抜けても変えない。味方軍の上忍と首領には掛けない。人数は `StageService.started` の `partySize` で渡す。窓口の `SetPartySize <人数>` で次の出撃から使う人数を上書きし、`DumpJonin`・`DumpHeiryoku`・`DumpStage` で確かめる
- プレイヤーの出現は PlayerService が行い、Roblox の自動の出現（`Players.CharacterAutoLoads`）は止めている。入室した人はロビーに出る。倒れた人は同じ節の秒数の後に、SaishutsugekiService が出現し直させる。戦闘中の出撃メンバーは、兵站線につながった味方の拠点のうち倒れた位置に一番近い安全な拠点から出て、パーティーで共有する兵力を1使う（計算は `src/shared/Saishutsugeki.luau`）。交戦中の拠点（敵軍の部隊が範囲の中にいるか、範囲の中の味方軍の部隊が交戦している）と、中心から `Config.luau` の Stage 節の SaishutsugekiKiken の中に敵の体（下忍の個体・窓口の敵・上忍と首領の個体）か SaishutsugekiButaiKiken の中に敵軍の部隊と上忍・首領のデータがいる拠点は選ばない。立たせる場所は足場を確かめる（`Saishutsugeki.ashibaOf`。真上から最初に当たる屋根・柵の上をそのまま使わず、Stage 節の SaishutsugekiAshiba〜 の傾き・面の上の空き・周りへ出られる向きを見て、目印の高さに一番近い立てる面を選ぶ）。立てない拠点は足場の理由で外す。安全な拠点が無ければ、味方軍の本陣の退避地点の目印（`<区画>.Mejirushi.TaihiChiten`）のうち安全で立てる地点（一番近い敵から一番遠いもの）、それも無ければ本陣の退避側（近くの敵の重心から一番遠い縁の手前）から出し、SaishutsugekiHogo 秒の保護（`DamageService.protect`。見える ForceField を付けて無敵にし、攻撃・奥義・秘計をサーバーが受け付けると、当たり判定や効果より先に外す。出せなかった入力では外さず、発動できなかった秘計では戻す。`ActionService.onOffense`・`beginOffense`）を付ける。保護の間は HUD の体力の枠の上に「再出撃保護中」と残りの秒数を出す。行き先は、出現位置の周りを読み込んだ後、出現し直す直前に選び直す（`PlayerService.spawnAtSpot` の resolve）。兵力は予約してから、選んだ行き先に地面へ立たせられたときだけ1使う（`Saishutsugeki.fukki`。立たせられなければ予約を取り消し、倒れたまま呼び直しを待つ）。再出撃のたびに出力へ `[Saishutsugeki]` の行（出した拠点・退避地点・決め方・外した拠点と退避地点と理由）を書く。兵力0で倒れたら負ける。戦闘の外の出撃メンバーは出撃地点から、ほかの人はロビーから出る。ソロの初回死亡敗北（#109 の PM判断 10/20）が効く戦い（出撃したときの実際の人数が1人で、`Config.luau` の Stage 節の SoloShiboHaiboku が true。判断は `Shohai.isSoloShibo`・`Shohai.taoreOf`）では兵力を持たず（Attribute `Heiryoku` も置かない）、戦闘のフェーズ中に倒れたら（`Humanoid.Died`）その場で `SaishutsugekiService.soloShibo` で知らせて負けにし、戦闘中は再出撃しない（`Saishutsugeki.fukki` の SoloShibo）。戦闘の外で倒れたとき・待機中の人・出現し直して入れ替わった古い体は数えない。決着した後は待ち時間の後に出撃地点から出る。2人以上で出撃したパーティーは今までどおり。窓口の `SetSoloShibo <true|false|default>` で次の出撃から切り替え（false で1人でも兵力と再出撃）、`DumpHeiryoku` の `soloShibo`（今の出撃に効いているか）・`soloShiboSwitch`（次の出撃に使う切り替え）・`soloShiboOverride`・`shibo`（ソロの死亡を知らせたか）で確かめる。出撃のたびに出力へ `[Saishutsugeki] <ステージ> に <人数> 人で出撃した（…）` を書く。兵力は workspace の Attribute `Heiryoku` で複製し、窓口の `SetHeiryoku`・`DumpHeiryoku` で確かめる（`DumpHeiryoku <プレイヤー名>` は、今の位置で倒れたときの行き先・立つ場所・外す拠点と退避地点と理由・保護の残り・直近の再出撃も返す）。退避地点は `DumpTaihiChiten`、足場の検査は `PlaceAshibaShiken`（柱か斜めの屋根を置く）で確かめる。出撃したときに、両軍の拠点と退避地点の目印ごとに、出撃した順の人を立たせる点（ずらした位置と中心）の足場を調べ（`src/shared/AshibaShindan.luau`）、どの順の人も立てない場所と一部の順の人が立てない場所を、拠点 ID・調べた位置・理由つきで出力の `[Saishutsugeki] 足場の診断` の警告に出す（地形だけを見て敵の近さは見ない。目印を読み込めていない拠点は検査未完了にして戦闘の始まりに調べ直す。同じ警告はサーバーが動いている間は重ねて出さない。出撃の拒否や負けの条件にはしない。#117）。最後の結果は窓口の `DumpAshibaShindan`（`true` で今の地形で調べ直す）で返す。保護の表示の間は、操作の案内と戦闘中の台詞を表示の高さだけ上へ寄せる。出撃地点と再出撃の拠点に立たせた体には、立たせた向きを Attribute `SpawnFacing` に書き、クライアントの SpawnCameraController がカメラを体の後ろへ戻す（Roblox 標準のカメラは、ロビーの出現地点で付いた向きのまま戦場に出るため。#117）
- 画面上部の戦況の表示（BattleStatusController）は、戦闘のフェーズの出撃メンバーにだけ、中央に残り時間と兵力、左右に味方軍と敵軍の軍全体の士気のゲージを出す。値は `ReplicatedStorage.Shiki` の Attribute（`Mikatagun`・`Tekigun`）と workspace の Attribute（`BattleDeadline`・`Heiryoku`）から読む。残り時間は `Config.luau` の BattleStatus 節のしきい値以下で黄色と赤、兵力0は赤で出す（判断と文は `src/shared/BattleStatus.luau`）。ソロの初回死亡敗北が効いている出撃では workspace の Attribute `SoloShibo` が true になり、兵力（`PlayerGui.BattleStatus.Panel.Heiryoku`）を隠して、同じ場所に「倒れたら敗北」（`Panel.SoloShibo`）を出す。窓口の `SetGunShiki`・`SetDeadline`・`SetHeiryoku`・`SetSoloShibo` で確かめる
- イベントシーンは、サーバーが出撃メンバーに `PlayEventScene` で流し、長さが過ぎるか全員がスキップを押すと次のフェーズへ進める。シーンの ID と長さは `src/shared/EventScenes.luau`、スキップの集計は `src/shared/SkipVote.luau` にある。窓口の `StartEventScene Shiken` で、試験用のシーンを流して出撃する
- 戦闘中の台詞のうち戦況の台詞は、SenkyoSerifuService が戦況の変化をきっかけに出撃メンバーに出す（#125）。発火の表（台詞 ID・きっかけと条件・話者・表情）はステージごとに `src/shared/SenkyoSerifu.luau`、文は `src/shared/Serifu.luau`、数値は `Config.luau` の SenkyoSerifu 節にある。きっかけは、戦闘の開始・拠点の制圧・拠点の孤立・相手の部隊の拠点への接近・拠点の耐久が半分を切った・上忍の部隊が交戦で押されている・上忍と首領の秘計と伏兵の奇襲・上忍と首領の撃破・首領の個体の出現・上忍と首領の体力が半分を切った・残り時間・兵力の13種。どの台詞も1回のステージで1回だけ出し、操作キャラクターの差し込みはそのキャラクターで出撃した人がいるときだけ出す。伊賀第1ステージは、台本の下書き（`docs/story/iga-1.md`）のうちハヤテと操作キャラクターの台詞だけを置いた（NPC の上忍と首領の台詞は人選が決まってから。#14・#117）。試験用ステージには、13種のきっかけを1本ずつ確かめる試験用の台詞を置いた。窓口の `DumpSenkyoSerifu`（発火の表と出したか）・`LogSenkyoSerifu`（拾った変化と出した台詞）・`SetSenkyoSerifu`（止める）・`ResetSenkyoSerifu`（出した記録を空にする）で確かめる
- パーティーとリーダーは PartyService が持つ（計算は `src/shared/Party.luau`）。リーダーは一番早く入った人で、プライベートサーバーでは、持ち主（`game.PrivateServerOwnerId`）がパーティーにいて待機中でなければ持ち主にする。出撃中に入った持ち主は待機中なので、リザルトのリトライとロビーへ戻る操作は出撃したリーダーが続け、ロビーに戻って合流した時点で持ち主がリーダーになる。進行を読み終える前の人がリーダーになったときは、読み終えてから選択を確かめ直す（SelectionService）。Studio ではプライベートサーバーを立てられないので、窓口の `SetPrivateServerOwner <プレイヤー名|UserId|なし>` で持ち主を上書きし（`なし` で上書きを外す）、`DumpParty` の `leader` と `privateServer`（`ownerId`・`override`・`privateServerOwnerId`）で確かめる。パーティーにいない UserId を渡すと、持ち主がいないときの決まりを1人で確かめられる
- タイトル画面（TitleController）は、入室するたびにロビーの画面より手前に出す（保存はしない）。タイトル（`src/shared/Title.luau`。今は仮で、決まったらここだけを直す）、非公式ファンゲームかつパラレル設定である旨（文言はロビーの表記と同じ `src/shared/Notice.luau`）、「はじめる」のボタンを並べる。はじめるはクリック・タッチ・Enter と、ゲームパッドの A・B・X・Y のどれでも押せ（`InputMap.luau` の Hajimeru。画面の選択を通さないので入室してすぐ押せる）、押すとロビーの画面に進む。押した後の 0.4 秒（`Ui.MENU_SWITCH_GUARD`）は同じボタンを受けて捨て、次の画面は A を離してから最初のボタンを選ぶ（連打と長押しで次の画面のボタンを押さないように）。サーバーへは何も送らない。出撃前の画面と非公式の表記は、タイトル画面を閉じるまで出さない（後ろのボタンをゲームパッドで選べないように）。入室直後に画面のボタンを選ぶと Studio が落ちるので、どの画面も `Ui.waitForSelectable` で入室から3秒たってキャラクターが出るまで待ってから選ぶ。窓口の `ShowTitle <プレイヤー名>` で、入り直さずにもう一度出せる（Player の Attribute の `TitleRequest` を書き換え、本人のクライアントが見て出す。出撃メンバーがステージに出ている間は出さない）
- 出撃前は、リーダーがストーリー（クラン）を選び、そのストーリーのステージを選ぶ（`SelectStory`・`SelectStage`）。選べるのはリーダーが開放したステージのあるストーリーだけで、判定は `src/shared/SelectionRules.luau` の `checkStory`。ステージを選ぶとストーリーもそのクランになり、別のストーリーを選ぶとステージの選択が外れる。窓口の `SelectStory <プレイヤー名> <クラン ID>` で確かめる
- 拠点と部隊の配置の構成（`src/shared/Haichi.luau`）が無いステージは、出撃しても敵も拠点も無い空の戦場になるので、準備中として選択と出撃を断る（`Haichi.isReady`、理由は `StageNotReady`。#117）。出撃前の画面のステージの欄の下には「開発確認用」の欄を置き、ストーリーのクランの試験用ステージ（Test）を並べる。リーダーなら開放を問わず選べ、通常の出撃の流れで出られる（`Stages.SHIKEN_ENTRY`。一般公開の前に false にする）。Test は区画が平らな床だけなので、出撃している間は拠点の範囲に軍の色の板を出し、拠点 ID と耐久の名札を選んで出す（Stages.luau の `kyotenBan`）
- 開発確認用の欄には、伊賀第1ステージの負ける流れを確かめる「伊賀1・敗北確認（敵上忍4）」（`Iga1Haiboku`。#134）も並べる。仮版と同じ区画・拠点・つながりで、崖下と川上の部隊に試験の上忍4・5を足し、試験の上忍1・2と合わせた敵軍の上忍4人を攻略へ向かわせる（配置は `src/shared/Haichi.luau`、兵数は `Config.luau` の `Butai.Heisu.Iga1Haiboku` で仮版と同じ）。試験用ステージなので進行に記録せず、伊賀第1ステージの構成とクリアの記録は変えない。戦況の台詞は伊賀第1ステージの表を引く（`Stages.luau` の `senkyoSerifu`）。窓口の `Shutsugeki <プレイヤー名> Iga1Haiboku` でも出撃できる
- 戦闘の操作（攻撃・チャージ・ガード・奥義・秘計・緊急回避）は、戦闘のフェーズの出撃メンバーだけが送れる。クライアントはそれ以外の間（ロビー・タイトル画面・リザルト・イベントシーン、待機中）は割り当てを外し（InputController）、サーバーもガードを離す入力のほかは捨てる（ActionService。窓口の `Action` も同じ）。外している間の B・十字キー・X・Y・L1 は画面の操作に使う（#148）
- 出撃前の画面のゲームパッドの操作は、A で決定、B で前の欄へ戻る、Y で出撃ボタンへ移る（`InputMap.luau` の Kettei・Modoru・ShutsugekiHe）。決定して選択が通ると、選ぶボタンが次の欄へ進む（ストーリー → ステージ → キャラクター → 秘計 → 出撃。特技は飛ばす。欄ごとのまとまりは `SectionKit.Step`）。特技ツリーの窓は B で閉じる。見出しの右に今の入力の種類の決定・戻る・出撃へを出し（MenuHint。ゲームパッドは `UserInputService:GetImageForKeyCode` のボタンの絵）、ゲームパッドで選んでいるボタンは水色の枠、確定した選択は金色の枠と背景と「選択中」で見分ける（#131）。Studio の模擬入力（`user_keyboard_input`）はキーボードの種類で届き、画面の決定（A）には効かないので、ゲームパッドの画面は窓口の `SetInputKind <プレイヤー名> <Keyboard|Gamepad|Touch|auto>` で表記を固定して確かめる（Player の Attribute の `InputKind`）
- ゲームパッドの入力の記録（InputLog）は、届いたボタンの KeyCode とそのときに選んでいた部品と、画面の操作が受けた入力を新しい順に、LocalPlayer の Attribute の `GamepadLog` に書く。Roblox がボタンの絵に使うゲームパッドの種類は `GamepadType`。どちらもテストプレイ中のコマンドバー（クライアント表示）で `print(game.Players.LocalPlayer:GetAttribute("GamepadLog"))` のように読む
- 勝ったら、出撃して残っている全員にクリアを記録し、新しく開放したステージを `StageResult` に載せる（対象は `src/shared/Progress.luau` の `clearTargets`）。リザルトでリーダーが `ReturnToLobby` を送るとストーリー以外の選択を外してロビーへ、`Retry` を送るとステージと選択を残してロビーへ戻る
- ミニマップ（MinimapController）は、戦闘のフェーズの出撃メンバーにだけ、画面の右上（戦況の表示の下）に出撃したステージの区画を北を上にして出す（出す条件は戦況の表示と同じ）。出している間は Roblox 標準のプレイヤー一覧を消す。支配エリア（軍の色の薄い円）、兵站線（入っている兵站線の軍の色の線。どちらにも入っていなければ灰色、塞がれたつながりは薄く）、拠点と本陣（軍の色。本陣は「本」、兵糧庫は「糧」、孤立した拠点は薄く「孤」）、部隊（軍の色の点。潜んでいる伏兵部隊は味方軍のものだけ薄く）、上忍と首領（軍の色の丸に頭文字。`Characters.initialOf`）、自分（黄色）と仲間（白）の位置と向き（針付きの丸）を描く。部隊の状態（#119）は色だけでなく形でも見分けさせる。進軍は向かう先へ向けた三角、交戦は黄色い×と黄色い縁、待機は点だけで、味方部隊の苦戦は赤い丸の「!」と赤と黄色に切り替わる縁。苦戦は、交戦中で兵数が交戦を始めたときの兵数（相手が替わったら取り直す）の `Config.luau` の Minimap 節の KusenRate 以下のときで、交戦を終えるか補充で割合を超えたら解く（判断は `src/shared/ButaiJotai.luau`、サーバーの ButaiService が部隊の Attribute で複製する）。見ている味方部隊（カメラの向きの先の味方部隊。切り替えは ChumokuDelay 秒の猶予を置き、向きの先にいない間は前の部隊のまま。まだ選んでいないか前の部隊がいなくなったら、自分に一番近い味方部隊）を白い輪で囲み、その1部隊だけの詳細（部隊名と苦戦・交戦終了の札、進軍の行き先・迎え撃つ相手・交戦の相手・待機の理由、交戦を始めたときからの兵数と相手の兵数、士気と率いる上忍の体力）をミニマップの下に出す。タッチの配置では詳細をミニマップの左の秘計の知らせの下に読める大きさで出し、ボタンや台詞と重なる画面では出さない。PC では詳細をミニマップの下に縮めずに出し、右下の秘計の枚・撃破数や左下の部品と重なる高さの足りない窓（秘計を持ち込んでいれば高さ 536 ピクセルより低い窓。`TouchLayout.pcButaiShosaiOf`）では出さない。どちらでもミニマップの状態の印と輪は出したまま。窓口の `SetChumoku <プレイヤー名> <部隊 ID|off>` で見ている味方部隊を決め、`DumpButaiJotai`（複製した状態と、率いる上忍の体力、下忍の個体の数）と `LogButaiJotai <true|false> [秒数]`（状態の移り変わりと交戦の様子を出力に出す）で確かめる。戦場の様子は `ReplicatedStorage` の ShihaiArea・Tsunagari・Kyoten・Butai・Jonin の Attribute から読み、部隊は下忍の個体を見ずに部隊のデータから描く。つながりの経由点は Tsunagari の Attribute（`KeiyutenCount`・`Keiyuten1`…）で複製する。範囲は workspace の Attribute（`MinimapCenter`・`MinimapSize`）、仲間の位置と向きは Player の Attribute（`MinimapPosition`・`MinimapFacing`）から読む。StreamingEnabled のため、どちらもサーバーの MinimapService が書く。描き直す間隔は `Config.luau` の Minimap 節、計算は `src/shared/Minimap.luau`、大きさと位置は `Ui.Minimap`。範囲は区画の範囲の目印を囲むワールドの軸にそろえた四角で、拠点は目印の向き（拠点の Attribute の `Yaw`）に回して描く。秘計の知らせはミニマップの左に積む
- 拠点と秘計の地点（落石地点・大火計地域）の名札（LabelSentakuController。#180）は、全部をいつも出さず、各自の画面で選んで出す（出す条件は戦況の表示と同じ。ほかの人の名札は変えない）。候補は、カメラの前にあり名札の中心が画面の中にあるもののうち、中にいる拠点（攻略中・防衛中）、注目の拠点（カメラの水平の向きの左右 `FocusAngle` 度以内で、プレイヤーに一番近い拠点。遠い拠点が候補になるのはこの1つだけ）、今使える秘計の地点（持ち込んでまだ使っていない秘計の対象になる距離の内）、プレイヤーから `NearDistance` 以内の拠点と秘計の地点で、この順に置き、画面の上で重なる名札は優先の低い方を出さず、合計 `MaxCount` までにする。距離・角度・画面の縁・重なり・並びの順・注目の移り・消すまでの時間に猶予を置き、カメラの小さな動きで点滅させない（値は `Config.luau` の LabelSentaku 節、選び方と文は `src/shared/LabelSentaku.luau`）。拠点の名札は名前と所属の軍・耐久・孤立で、`ReplicatedStorage.Kyoten` の Attribute から作り、拠点の板を出している間（フォルダの Attribute の `Ban`）だけ出す。秘計の地点の名札は役割（落石地点・大火計地域）で、その秘計を持ち込んでまだ使っていないときと、秘計の対象になる距離（Hikei 節の `TargetRange`）の内にいるときだけ説明を添える。地点 ID（`R1`・`D1` など）と拠点 ID は、窓口の `ShowLabelId` で添える（開発確認用）。中にいる拠点は1つだけ（範囲の中心に一番近いもの。出している拠点は `KoteiStickyDistance` だけ近いとみなす）を、カメラの向きによらず画面の決まった位置の固定札（#180 の PM判断 10/19。名札と同じ名前と所属の軍・耐久・孤立）にも出し、その拠点のワールドの名札は出さず、名札は固定札と合わせて合計 `MaxCount` までにする。範囲を出ても `KoteiHoldTime` 秒は残し、倒れた間とロビー・リザルト・イベントシーンではすぐ消す。置き場所は `src/shared/TouchLayout.luau` が、戦況の真下の中央 → 戦況の真下で戦況の左端にそろえた位置 → 戦況の右（ミニマップの上）→ 画面の左端の戦況の真下の高さ → 下の段の真ん中の順に、ほかの画面の部品（再出撃の保護の間に上へ寄せた操作の案内と台詞、保護の表示も）と間をあけられる最初の位置を選ぶ。PC は安全な範囲の実際の大きさで縮めずに、タッチの配置は読める下限で止めた倍率で置き、5つの定位置が埋まる画面ではほかの部品の縁に沿う空き領域（`FreeSpace`）も探す。通常の固定札を置けない画面（一番低いスマホの横画面など）では、2行と文は同じまま幅・高さ・内側の余白を詰めた省スペース版（#180 の PM判断 10/20。縮める前 132×38、文字は縮めても 12 ピクセル以上）を同じ順で試し、タッチの配置ではサムスティックの範囲にも重ねない。それも置けない画面では固定札を出さず、中にいる拠点はワールドの名札で出す。固定札だけを `Config.luau` の LabelSentaku 節の `KoteiFuda` か、窓口の `SetKoteiFuda <プレイヤー名> <true|false|compact|default>`（Player の Attribute の `KoteiFuda`）で止められる。`compact` は固定札を出し、どの画面でも省スペース版の形にする（置き場所は変えない。PC の窓で形と文の収まりを見る確認用）。選んだ名札と注目の拠点は、確認用に LocalPlayer の Attribute の `LabelSentaku`・`LabelSentakuFocus` に、固定札に出している拠点 ID（無ければ空）と置き場所（候補の名前 `BelowStatus`・`BelowStatusLeft`・`TopRight`・`TopLeft`・`BottomCenter`・`FreeSpace`、置けない画面なら `None`、止めていれば `Off`）と、その画面の固定札が省スペース版か（true・false）を `LabelSentakuKotei`・`LabelSentakuKoteiBasho`・`LabelSentakuKoteiCompact` に書く（複製しない）
- スマホ横画面の戦闘の操作ボタン（TouchControlsController）は、タッチで遊んでいる人のうち戦闘のフェーズの出撃メンバーにだけ出す（出す条件は戦況の表示と同じ。判断は `src/shared/TouchControls.luau`）。タッチで遊んでいるかは `UserInputService.PreferredInput`（使えなければ最後の入力の種類）で決め、キーボードとマウスやゲームパッドに切り替えたら消す。Studio のテストプレイでは、マウスのクリックがタッチとして届き、キーボードの無い端末と報告する環境があるので、Auto ではタッチとみなさない（Studio で確かめるときは `SetTouchControls` で On にする）。押した入力は InputController の行動の入口（キーとゲームパッドと同じ関数）を通し、Remotes.Action だけを送る。ジャンプは標準のジャンプボタンで、ガード中にサムスティックを倒すと緊急回避になる（PC と同じく `Humanoid.MoveDirection` から判定する）。出している間は戦闘の画面をタッチの配置にする（`Ui.setTouchLayout`）。戦闘の画面を、縮める前の大きさが `Config.luau` の TouchControls 節の DesignWidth x DesignHeight 以上になる倍率で縮め、HUD の秘計の枚と操作の案内を隠して撃破数を左上へ移す。ボタンの配置は `src/shared/TouchLayout.luau` が、標準のジャンプボタン・標準のサムスティックの範囲・ほかの戦闘の画面の部品を避けて決める（ほかの部品の位置は各コントローラーの定数を写している）。画面は横向きに固定する。窓口の `SetTouchControls <プレイヤー名> <on|off|auto>` で出すかを強制し（Player の Attribute の `TouchControls`）、`DumpAction <プレイヤー名>` でサーバーが受け取った行動を確かめる。ボタンは PlayerGui.TouchControls の Attack・ChargeKogeki・Guard・Ougi・Hikei1〜3 で読める
- リザルト画面（ResultController）は、`StageResult` を受けた人にだけ、勝敗と理由・経過時間・全員の撃破数・本人が得た巻物・本人の上がった熟練度と新しく覚えた秘計・本人が開放したステージを出す。`Retry` と `ReturnToLobby` のボタンはリーダーにだけ出し、ほかの人には待ちの文を出す。文は `src/shared/ResultMessage.luau` にある。窓口の `SendStageResult Iga1` で、開放したステージを差し替えた結果を送り直して確かめる
- 進行は DataStore に UserId ごとに保存し、保存済みの記録と和集合にして書く（計算は `src/shared/Progress.luau`）。Studio のテストプレイは本番と別の DataStore（`ProgressStudio`）を使う。DataStore を使えないとき（Studio から API サービスへのアクセスを許していないときなど）は、警告を出してサーバーのメモリにだけ保存する
- 特技ツリーによる成長は TokugiService が持つ（計算は `src/shared/Tokugi.luau`、ツリーの形と値と巻物の数は `Config.luau` の Tokugi 節、特技の名前は `Tokugi.names`）。記録はプレイヤーごと・キャラクターごとの、得た巻物の合計と覚えた特技（どちらも増えるだけ）で、使える巻物は合計から覚えた特技の巻物の数を引いて求める。進行とは別の DataStore（Studio は `TokugiStudio`）に、共通の部品 `src/server/PlayerStore.luau` で保存する。PlayerStore は記録の変更（巻物を得た・特技を覚えた）を溜め、UpdateAsync で保存済みの記録に当てて書くので、読み込みに失敗したまま保存しても記録は消えない。DataStore を使えないときはメモリにだけ保存する。特技は、出撃前の画面の特技の欄から開く特技ツリーの画面（`src/client/Selection/TokugiWindow.luau`）で押して覚える（`Remotes.LearnTokugi`）。覚えられるのはロビーのフェーズで、記録を読めた後、まだ覚えておらず、前提を覚えていて、巻物が足りる特技だけ（`Tokugi.checkLearn`）。拒否の理由は `SelectionRejected` で返す。本人の記録は `TokugiState` で本人にだけ送る（クライアントは `src/client/TokugiClient.luau` で持つ）。出撃するときに StageService が、使うキャラクターの覚えた特技の補正を固定し（`TokugiService.lock`。体力の最大は出現したときに当てるので、出現し直させる前に呼ぶ）、`PlayerService.addModifierProvider` で能力値に足す。ロビーのフェーズに戻ると固定を外す。決着したときは、勝ち負けによらず出撃して残っている全員（`Progress.remaining`）に、そのとき使っているキャラクターの巻物（撃破数に応じた数と、勝ちなら上乗せ。`Tokugi.makimonoFor`）を渡し、`StageResult` のメンバーごとの `character`・`makimono` に書いてリザルトに出す。試験用ステージでも渡す。窓口の `AddMakimono`・`LearnTokugi`・`DumpTokugi`・`ResetTokugi` と、能力値の `DumpPlayerStats` で確かめる
- 秘計の系統と熟練度は JukurendoService が持つ（計算は `src/shared/Jukurendo.luau`、系統ごとの秘計と覚える熟練度・倍率・上限は `Config.luau` の Jukurendo 節）。系統は武勇（鬼神化・大喝・挑発）・知略（落石・大火計）・堅牢（伏兵・兵糧庫・爆破罠）で、熟練度を上げる戦い方はそれぞれ撃破数・制圧数・救援数。記録はプレイヤーごとの、系統ごとの熟練度と覚えた秘計（どちらも増えるだけ）で、覚えた秘計は記録の覚えた秘計に熟練度が覚える値に達した秘計を合わせたもの（`Jukurendo.learned`。覚える値が 0 の各系統の最初の1枚は最初から覚えている）。進行とも特技とも別の DataStore（Studio は `JukurendoStudio`）に PlayerStore で保存するので、読み込みに失敗したまま保存しても記録は消えない。決着したときは、勝ち負けによらず出撃して残っている全員に、Player の Attribute の撃破数・制圧数・救援数に倍率を掛けた熟練度（1回のステージの上限あり。`Jukurendo.gainOf`）を足し（`JukurendoService.award`）、`StageResult` のメンバーごとの `seiatsusu`・`kyuensu`・`jukurendo`・`newlyLearned` に書いてリザルトに出す。試験用ステージでも足す。制圧数は、味方軍が拠点を制圧したときに範囲の中にいた倒れていない出撃メンバーに、救援数は、救援が要る味方軍の拠点（耐久が Hoshin 節の KyuenRate 以下に減り、攻める軍が範囲の中にいる拠点。`Hoshin.needsKyuen`）の範囲の中で敵軍の下忍・上忍・首領を倒したプレイヤーに、KyotenService が足す。出撃前に選べるのは覚えた秘計だけで、覚えていない秘計の `SelectHikei` は `HikeiNotLearned`、熟練度の記録を読み終える前は `HikeiNotLoaded` で拒否する（`SelectionRules.applyHikei`）。1枚も選ばずに出撃した人に配る秘計も、その人が覚えた秘計だけから選ぶ（`Hikei.assignMochikomi`）。敵軍の上忍と首領の持ち込みは変えない。M1 から遊ぶ人の扱いとして、熟練度の記録を読めて、まだ確かめておらず、進行も読めたら、進行にクリア済みのステージがある人に M1 の8種を覚えた秘計に加え、確かめたことを記録に残す（`Jukurendo.m1ChangeOf`）。本人の記録は `JukurendoState` で本人にだけ送り（クライアントは `src/client/JukurendoClient.luau` で持つ）、出撃前の画面の秘計の欄（`src/client/Selection/HikeiSection.luau`）が系統ごとの熟練度と次に覚える秘計までの値を見出しに出し、覚えた秘計だけを並べる。決着するたびに、1戦の記録（ステージ・勝敗・経過時間・系統ごとの数と足した熟練度と上限で切り捨てた分・新しく覚えた秘計）を出力に `[Jukurendo] <名前> の1戦（…）` の1行で出し、このサーバーにいる間だけ人ごとに 20 戦まで残す（保存はしない）。窓口の `AddJukurendo`・`DumpJukurendo`（`battles` が1戦の記録）・`ResetJukurendo`（`m1` を付けると記録の無い人の扱いにして M1 から遊ぶ人かを確かめ直す）と、`SelectHikei`、`SetSeiatsusu`・`SetKyuensu`、拠点の救援が要るかを出す `DumpKyoten` の `kyuen` で確かめる
- 秘計の中身は秘計ごとのサービスが `HikeiService.register` で登録する（兵糧庫は HyorokoService）。発動できないとき（対象が無い、重ねがけなど）は失敗の理由を返し、枚は使わずに残る。見た目は `workspace.Hikei` の下の秘計ごとのフォルダ（`HikeiService.folderOf`）に置く。兵糧庫は、発動者が中にいる味方の通常拠点を孤立しない拠点にし（`HeitansenService.setNeverIsolated`）、拠点の中心に米俵と札を置く。制圧されると効果を終える。落石は、発動者から `Config.luau` の Hikei 節の TargetRange.Rakuseki 以内で一番近い落石地点に岩を落とし、その区間を相手の軍にとって通れなくする（`HeitansenService.block`）。岩は相手の軍の下忍と上忍の個体だけを止める衝突のグループ（`CollisionGroups.rakusekiGroupOf`）で、プレイヤーは通り抜ける。効果時間が過ぎると岩が消えて区間が戻る。伏兵は、発動者の足元に伏兵部隊（兵数は `Config.luau` の Fukuhei 節）を潜ませる。潜んでいる部隊は Butai の `fukuhei` の印を持ち、交戦の相手・方針の迎え撃つ相手・拠点の守備と攻める軍に数えない（部隊の Attribute の `Fukuhei`）。相手が KishuRadius 以内に来たら奇襲し（判定は `src/shared/Fukuhei.luau`）、相手の部隊の士気を KishuShiki だけずっと下げて交戦を始める。鬼神化は、効果時間（Hikei 節の Duration.Kishinka）の間、発動者の攻撃と防御に `Config.luau` の Kishinka 節の倍率を掛け、のけぞらなくする（吹き飛びと打ち上げはダウンになる）。プレイヤーは能力値の補正（`PlayerService.addModifierProvider`）とのけぞらない状態（`DamageService.addNoFlinchProvider`）、上忍と首領は能力値の補正（`JoninService.setHikeiHosei`）で効かせ、倒れたら解除する。大喝は、発動者から `Config.luau` の Daikatsu 節の Radius 以内の相手の上忍・首領・プレイヤー・部隊（潜んでいる伏兵部隊を除く。選び方は `src/shared/Daikatsu.luau`）を対象にし、上忍・首領・プレイヤーにかかった強化の秘計を打ち消して（`HikeiService.dispelKyoka`）、効果時間（Hikei 節の Duration.Daikatsu）の間、動揺させる。対象が1つも無ければ NoTarget、対象がすべてもう動揺していて打ち消すものも無ければ AlreadyActive で、枚は使わない。動揺した上忍・首領・プレイヤーは攻撃と防御が下がり、部隊は士気が下がる（`ButaiService.setDoyo`、部隊の Attribute の `Doyo`）。窓口の `WarpToJonin` で上忍のいる位置へ移って、上忍に使わせた秘計を確かめる。大火計は、発動者から Hikei 節の TargetRange.Daikakei 以内で一番近い大火計地域の中の相手の上忍・首領（`JoninService.damage`）・プレイヤー（ガードできない攻撃。`Damage.Attack` の `guardable`）・相手の軍の下忍の個体に `Config.luau` の Daikakei 節の威力のダメージを与え、部隊の兵数を、個体として出ていない分の HeisuRate の割合だけ減らす（個体はダメージで1体ずつ倒れ、兵数を1ずつ減らす）。発動者がプレイヤーなら、倒した数を撃破数に足す。窓口の `DumpEnemies` で下忍の個体の体力を確かめる。爆破罠は、発動者が中にいる自分の軍の拠点（本陣も含む）に罠を仕掛け、耐久が上限の `Config.luau` の Bakuhawana 節の Rate を上から下へ越えるとき、耐久を書き換える前（一度に 0 まで減るときは制圧の前）に1回だけ爆発させる（判定は `src/shared/Bakuhawana.luau`、`KyotenService.addTaikyuListener`）。爆発は拠点の範囲の中の相手の上忍・首領・プレイヤー（ガードできない吹き飛び）・相手の軍の下忍の個体にダメージを与えて吹き飛ばし、部隊の兵数を、個体として出ていない分の割合だけ減らす（爆発で倒れた個体の分も、拠点の耐久には数えない）。罠の目印は仕掛けた軍にだけ見せ、耐久が割合をもう下回った拠点には仕掛けられない（`LowTaikyu`）。挑発は、発動者から `Config.luau` の Chohatsu 節の Radius 以内の相手の上忍（首領は除く。選び方は `src/shared/Chohatsu.luau`）の目的地を、効果時間（Hikei 節の Duration.Chohatsu）の間、発動者の今の位置に差し替える（`JoninService.overrideMokutekichi`）。部隊は誘い出さず、方針どおりに動く。対象が無ければ NoTarget、範囲の中の上忍がすべてもう誘い出されていれば AlreadyActive で、枚は使わない。効果時間が過ぎるか、発動者か上忍が倒れるか、プレイヤーの発動者の姿が入れ替わったら差し替えを外し（`releaseMokutekichi`）、上忍は歩いて部隊へ戻る。敵軍の上忍と首領が使うと、味方軍の上忍を誘い出す。窓口の `SetHikeiMochikomi`・`UseHikei`・`WarpToKyoten`・`WarpToHikeiChiten`・`SetHikeiRemaining`・`DumpPlayerStats` で確かめる
- 敵軍の上忍と首領は、秘計の判断（HikeiHandanService。判断は `src/shared/HikeiHandan.luau`、間隔と割合は `Config.luau` の HikeiHandan 節）で秘計を使う。持ち込みは配置の構成（`Haichi.luau` の `mochikomi`。キャラクター ID から引く）に置き、出撃したときに HikeiService が持ち込みを空にした後で決める。持ち込めるのは敵軍の上忍と首領だけで、上限と重なりはプレイヤーと同じ検証（`Hikei.checkMochikomi`）を `Haichi.validate` で通す。判断は JoninKotaiService の考える間隔ごとに呼ばれ（`setHikeiDecider`）、上忍と首領ごとに Interval 秒に1回、使える秘計（まだ使っておらず、試し直しを待っていない枚）を枚の順に見て、条件のそろった最初の秘計を秘計の入口（`HikeiService.useByJonin`）で使う。鬼神化は率いる部隊が交戦中か首領の体力が上限の ShuryoHealthRate 以下のとき、大喝は Daikatsu 節の Radius 以内に強化の秘計の効果中の相手がいるとき、挑発は Chohatsu 節の Radius 以内に誘い出されていない相手の上忍（首領は除く）がいるときに使う。敵軍のだれかが使ったら（`HikeiService.activated`。窓口の `UseHikei` も含む）、UseInterval 秒の間は敵軍のだれも判断しない。発動できなかった秘計は、RetryInterval 秒の間、同じ上忍か首領は選ばない。味方軍の上忍と首領は使わない。使ったときと使えなかったときは、コンソールに `[HikeiHandan]` の行を出す。窓口の `DumpHikeiHandan`（判断の様子）・`DecideHikei`（間隔を待たずに判断させる）・`ResetHikeiHandan`（使用間隔の待ちを外す）で確かめる
- 秘計の判断の伏兵は、自分の軍の拠点の範囲の中にいて、その拠点の中心から `Config.luau` の HikeiHandan 節の FukuheiDistance 以内に相手の部隊かプレイヤーが来たときに使う。その拠点の範囲の中に自分の軍の伏兵部隊がもう潜んでいれば重ねない。落石は、落石の発動と同じ選び方（`HaichiService.nearestRakusekiChiten`）で選んだ一番近い落石地点の区間が、相手の軍の兵站線に入っているとき（`HeitansenService.gunOf`）に使う。岩がもうある地点（`RakusekiService.isActive`）には使わない。大火計は、大火計の発動と同じ選び方（`HaichiService.nearestDaikakeiChiiki`）で選んだ一番近い大火計地域の中の相手が DaikakeiAite 以上のときに使う。相手はプレイヤー・上忍・首領・部隊を1つずつ数え（地域の中かは発動と同じ `DaikakeiService.contains`）、伏兵と大火計のどちらも、潜んでいる伏兵部隊と兵数の無い部隊は相手に入れない。様子はデータの位置から作るので、個体として出ていない上忍と首領も同じに判断する。窓口の `DumpHikeiHandan` の `kyoten`（`aiteDistance` は拠点の中心から一番近い相手までの距離）・`rakuseki`・`daikakei`（`aiteCount` は中の相手の数）で確かめる
- 拠点を使う秘計の判断は、上忍か首領が範囲の中にいる拠点（秘計の発動と同じ `KyotenService.kyotenAt` でデータの位置から引く）の様子で決める。兵糧庫は、その拠点が自分の軍の通常拠点で、兵站線の末端（`HeitansenService.isMattan`）のときに使う。爆破罠は、その拠点が自分の軍の拠点（本陣も含む）で、拠点の中心から `Config.luau` の HikeiHandan 節の BakuhawanaRadius 以内にプレイヤーがいるときに使う。もう兵糧庫の拠点（`HyorokoService.isHyoroko`）、もう罠のある拠点（`BakuhawanaService.hasTrap`）、耐久が爆発する割合をもう下回った拠点では使わない。どちらも発動の確かめ（`Hikei.checkHyoroko`・`checkBakuhawana`）に同じ値を渡すので、判断で選んだら発動できる。試験用ステージでは、試験の上忍2 が東（敵軍の兵站線の末端）で兵糧庫を使い、プレイヤーが東に近づいたら爆破罠を使う。`DumpHikeiHandan` の `kyoten`（中にいる拠点の末端か・兵糧庫か・罠があるか・耐久・中心から一番近いプレイヤーまでの距離）で確かめる
- 効果音は `src/shared/Sounds.luau` の登録表に置き、`src/shared/SoundPlayer.luau` で名前を指定して鳴らす。戦闘の音はサーバーが場所を指定して鳴らし、画面の音はクライアントが本人にだけ鳴らす。音量は `Config.luau` の Sound 節。戦闘の音は、技（`Swing`・`ChargeKogeki`・`Ougi`）と命中（`Hit`）を CombatService、プレイヤーの被弾（`Hurt`）・ガードで受けたとき（`Guard`）・ダウン（`Down`）を DamageService、緊急回避（`KinkyuKaihi`）を ActionService が鳴らす。敵のダウンには鳴らさない（まとめて吹き飛ばした敵の着地が続けて重なるため）。画面の音は、決定（`Confirm`）・取り消し（`Cancel`）を出撃前の画面とリザルト、ゲームパッドやキーの操作で選んでいるボタンが移ったとき（`Cursor`）を出撃前の画面とリザルト（`Ui.onSelectionMoved`）、自分の軍の拠点の制圧（`Seiatsu`）と陥落（`Kanraku`）を戦況の表示（拠点の Attribute の `Gun` の変化。判断は `Sounds.kyotenSceneFor`）、秘計の発動（`HikeiHatsudo`）を秘計の知らせ（`NotifyHikei` の発動）が鳴らす。窓口の `PlaySound <効果音の名前> <プレイヤー名>` で鳴らし、`LogSound true` で鳴らした効果音（名前・鳴らした側・`workspace:GetServerTimeNow` の時刻・場所）をサーバーとクライアントのコンソールに `[Sound]` の行で出す（テストプレイでは音を聞けないので、鳴ったかはこれで確かめる）
- BGM は `src/shared/Bgm.luau` の登録表に場面（ロビー・イベントシーン・戦闘・勝利・敗北）ごとに置き、クライアントの BgmController が本人にだけ流す。場面は `Bgm.sceneFor` が PartyState のフェーズと StageResult の勝敗から決め、待機中の人はロビーの曲にする。切り替えはフェードで、音量とフェードの長さは `Config.luau` の Bgm 節。流している場面は `SoundService.Bgm` の Attribute `Scene` で確かめる
- 武器は `src/shared/Appearance.luau` が、キャラクター定義の武器のモデルを右手の握りの Attachment に溶接して持たせる。見た目専用で、当たり判定は持たない
- モーションの ID は `src/shared/Motions.luau` の一覧に置く。待機と移動は Roblox 公式の Ninja パックで、仮の見た目の HumanoidDescription に入れて当てる
- 攻撃・ガード・被弾・奥義と、下忍の攻撃・被弾の反応のモーションは、Meshy のモーションライブラリ（fal 経由）のクリップから取る。取得元（クリップの番号と、行動に合う区間）は `Motions.luau` の `MeshySources` に項目ごとに置き、クリップの名前と長さは `MeshyClips` に置く（#67・#68・#120・#121・#88）。Roblox へはクリップを切らずに丸ごと公開し、同じクリップを使う項目には同じ ID を入れる。区間はコードで切り出して流す（`src/shared/MotionPlayer.luau`。区間と速さの計算は `Motions.segmentOf`）。区間の頭から、区間の長さを行動の長さに合わせた速さで流し、区間の終わりで止める（自分の行動と下忍の被弾の反応は終わりの姿で次まで残し、上忍と首領の型と下忍の攻撃は止める。ガードはくり返す）。端から 0.05 秒以内はクリップの端にそろえる。窓口の `DumpMotions`（引数なしで公開するクリップの一覧と ID の入ったクリップの数、`Shuriken`・`Katana`・`Ougi`・`Genin` で項目ごとの ID・クリップ・区間と ID の入っていない項目の数）で確かめる
- 行動のモーションは、クライアントの MotionController が自分のキャラクターの Attribute（`Action`・`ActionStep`・`ActionDuration`・`ActionStartedAt`）を見て、項目の区間を行動の長さに合わせた速さで再生する。判定の時刻と移動量は `Config.luau` のままで、モーションには左右されない。窓口の `SetMotion <項目> <ID|0> [区間の頭 区間の終わり]`（`off` で全部消す）で、武器種の行動と奥義の項目（`DumpMotions` の slot の名前）の ID と区間をサーバーを止めるまで差し替えられる。差し替えは `Motions` の ModuleScript の Attribute `Test` に JSON で入ってクライアントにも複製され、自分の行動と、その項目を流用する上忍と首領の型の両方に効く。流れているモーションの ID・位置・速さは、自分の行動は `DumpMotionPlay <プレイヤー名>`（クライアントから複製されたトラック）、上忍と首領の型は `DumpJoninKotai` の `motion` で確かめる
- 下忍の体（両軍の部隊の下忍の個体と窓口で出した下忍）のモーションは、EnemyService がサーバーで体の Animator に流す（#88。#15 の案A。項目と ID は `Motions.luau` の Genin、数値は `Config.luau` の GeninMotion 節）。待機（Idle）と移動（Run）は Ninja パックのアニメーションで、Interval ごとに体の水平の速さが MoveThreshold を超えたら移動、止まって IdleDelay 秒たったら待機にし（のけぞりと起き上がりの間と、止まって攻撃するときはすぐ待機）、移動は歩く速さと RunSpeed の比の速さで流す。攻撃（Attack）はプレイヤーを攻撃したときと前線の攻撃の動作で流す。被弾の反応（Flinch・Knockback・Launch・Down・GetUp）は、反応（Hanno）の状態が変わったとき（`onStateChanged`）に攻撃より上の優先度で流し、反応が終わったら止める。吹き飛びと打ち上げは、Hanno の飛んでいる間の状態に持たせた、飛ばした攻撃の反応（`reaction`）で分ける。ID が 0 の項目は流さない（前線の攻撃の動作だけは仮の斬撃を出す）。飛んでいる間と倒れている間と倒れた後は待機と移動を止め、体をプールへ返すときはすべて止める。読み込んだトラックは体ごと・項目ごとに使い回す。攻撃と被弾の反応は項目の区間を等速で流し、攻撃は区間の終わりで止め、被弾の反応は区間の終わりの姿で反応が終わるまで残す。反応のモーションは ActionFade 秒だけ重ねて移るが、吹き飛び・打ち上げからダウンへ移るときだけ LandFade 秒（仮に 0。`Motions.geninReactionFadeOf`。窓口の `SetGeninLandFade <秒|default>` で差し替えて比べる）。窓口の `SetGeninMotion`（サーバーを止めるまで項目の ID を差し替える。区間を渡さなければ丸ごと流す。公開していないクリップは `KeyframeSequenceProvider:RegisterKeyframeSequence` が返す一時 ID も渡せる）と `DumpGeninMotion`（項目ごとの ID・区間・流している体の数と1体目の位置と速さ、プールの体で流しているものが無いこと）で確かめる
