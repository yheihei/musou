# タイトル画面とロビーの文言

タイトル画面（効果音のクレジットを含む）・ロビーの非公式の表記・待機中の表示と、サーバーが満員のときの切断の文と、募集エリアの札の満員の印と、定員で断られた人への満員の案内（#191）と、サーバーを移る間の読み込み表示の文（#187）。
出典の行は `210076b` の時点のもの（`26e757b` で足した `Title.Credit` は `26e757b` の時点のもの。ずれた行は README の「差分の追跡」）。
列と状態の意味は [README](README.md) にある。

## タイトル画面

#138 の `26e757b`（PM判断 2026-10-30）から、祝賀・良報の音に OtoLogic の歓声（CC BY 4.0）を使う間は、はじめるの下にクレジットを1行出す（`Title.creditsOf`）。
`26e757b` では素材が未登録で、窓口の `SetKankiShiken` で試す間だけ出た。
`e0bc177` で素材を登録したので、入室したときのタイトル画面にいつも出る（`Config.luau` の Kanki 節の Id を nil に戻すと出さない）。
`3993f43` から、無双乱舞の発動音の素材（同じ OtoLogic。`Config.luau` の MusouOto 節の Id。`2a43721` で登録した）を入れるか、窓口の `SetMusouOtoShiken` で試す間も同じ1行を出す（歓声の Id が入っているので、出る時は変わらない）。
`953a11b` で、`2a43721` から鳴らしている棍棒の接地音の素材（`Config.luau` の TatakiOto 節の Id）も同じ OtoLogic の「大砲01-1」（CC BY 4.0）と記録し、README.md の「クレジット」で同じ1行の対象にした。
出す条件（`TitleController.luau` の `refreshCredit`）は歓声か発動音で、接地音は入っていない。歓声と発動音の Id が入っている今は、いつも出る。

| ID（仮） | 画面 | 日本語 | 英訳案 | 差込変数 | 出典 | 状態 | 備考 |
|---|---|---|---|---|---|---|---|
| `Title.Name` | タイトル画面の題 | クリプト忍者バトルロイヤル | Crypto Ninja Battle Royale | なし | `src/shared/Title.luau:14,15` | 訳案 | 題は仮（#148）で、正式な英題は決まっていない、英語の題はコードにあり今は副題として出している、誤解のおそれは下の「題の英語（#148）」 |
| `Title.Hajimeru` | タイトル画面のボタン | はじめる | Start | なし | `src/client/Controllers/TitleController.luau:44,237` | 訳案 | キーボードでは全角空白に続けてキーの表記を出す（はじめる　Enter） |
| `Title.Credit` | タイトル画面のはじめるの下のクレジット（歓声か無双乱舞の発動音の素材を使う間だけ） | 効果音：OtoLogic（CC BY 4.0）／一部編集 | Sound effects: OtoLogic (CC BY 4.0) / Partially edited | なし | `src/shared/Kanki.luau:46` | 訳案 | `26e757b` で足した、配布元の OtoLogic とライセンスの名前 CC BY 4.0 は訳さない、CC BY 4.0 が求める変更の表示なので Partially edited は省かない、文は `Kanki.CREDIT` で `Title.creditsOf` が返し `TitleController.luau` の `refreshCredit` がタイトル画面を開くたびに書く、18px で折り返す行、英語は約463px、日本語は約365px（README の「足した文言」）、`953a11b`（#138）から棍棒の接地音の素材（OtoLogic「大砲01-1」。`2a43721` で登録）も同じ1行で表記する（文は同じ） |

## 題の英語（#148）

正式な英題は #148 で決める。
ここでは改題せず、今の英題 `Crypto Ninja Battle Royale` の誤解のおそれを記録する（PM判断 2026-10-18）。

| おそれ | 中身 |
|---|---|
| 綴り | 公式の表記は CryptoNinja（1語）で、今の英題の Crypto Ninja（2語）と違う。非公式の表記の文（`Notice.Unofficial.*`）は CryptoNinja と書いている |
| Battle Royale の意味 | 英語の Battle Royale は、大勢が戦って最後の1人が残る対戦（PvP）を連想させる。本作は最大4人のパーティーが味方軍として敵軍と戦う協力プレイで、中身と食い違う |

日本語の題「クリプト忍者バトルロイヤル」も、バトルロイヤルの語を使っている。
題が決まったら、`src/shared/Title.luau` の2行と `Title.Name` の行を直す。

## 非公式の表記と待機中の表示

非公式の表記は、タイトル画面とロビーの両方に同じ文を出す（`TitleController.luau`・`NoticeController.luau`）。

| ID（仮） | 画面 | 日本語 | 英訳案 | 差込変数 | 出典 | 状態 | 備考 |
|---|---|---|---|---|---|---|---|
| `Notice.Unofficial.Title` | 非公式の表記の見出し | 非公式ファンゲーム | Unofficial Fan Game | なし | `src/shared/Notice.luau:9` | 訳案 |  |
| `Notice.Unofficial.Line1` | 非公式の表記の1行目 | このゲームは CryptoNinja のファンが作った非公式のゲームです。 | This is an unofficial game made by CryptoNinja fans. | なし | `src/shared/Notice.luau:11` | 訳案 |  |
| `Notice.Unofficial.Line2` | 非公式の表記の2行目 | CryptoNinja 公式とは関係ありません。 | It is not affiliated with the official CryptoNinja project. | なし | `src/shared/Notice.luau:12` | 訳案 |  |
| `Notice.Unofficial.Line3` | 非公式の表記の3行目 | 物語と設定は、公式と異なるパラレル設定です。 | The story and setting are an alternate version that differs from the official one. | なし | `src/shared/Notice.luau:13` | 訳案 |  |
| `Notice.Waiting.Title` | ロビーの待機中の表示の見出し | 待機中 | Waiting | なし | `src/shared/Notice.luau:19` | 訳案 |  |
| `Notice.Waiting.Body` | ロビーの待機中の表示の本文 | パーティーが出撃中です。ステージが終わるとロビーで合流できます。 | Your party is currently deployed. You can join them in the lobby when the stage ends. | なし | `src/shared/Notice.luau:20` | 訳案 | 用語 出撃（出撃中は deployed） |

## サーバーが満員のとき

| ID（仮） | 画面 | 日本語 | 英訳案 | 差込変数 | 出典 | 状態 | 備考 |
|---|---|---|---|---|---|---|---|
| `Party.ServerFull` | Roblox の切断の画面（`Player:Kick` の文） | このサーバーは満員です（{max}人まで） | This server is full (up to {max} players) | `{max}` パーティーの上限人数（`Config.luau` の Party 節の `MaxMembers`、4） | `src/server/Services/PartyService.luau:99` | 訳案 |  |

## 募集エリアの札

ロビーの募集エリアの頭上の札（`BoshuService.luau` の BillboardGui。`TextScaled` で枠に合わせて縮む）は、組がいる間「人数/上限」の数（`Boshu.fuda`）を出す。数だけなので訳さない。
`12783b1`（#191 の PM判断 2026-11-12）から、満員の組の札は、数を赤くして下へ寄せ、数の上に満員の印を出す。`4d28b87` の前までは、設定人数がそろうまで出撃できない検査（旗 `Config.luau` の Boshu 節の `SoroiYukou`（既定は無効。窓口 `SetNinzuSoroi`））が有効な間だけで（`NinzuHyoji.maninOf`）、検査が無効な間は数だけの札だった。
`4d28b87`（#191 の PM判断 2026-11-13）から、満員の印は検査の旗と切り離し、満員の組（在籍の人数が上限と同じで、これ以上は人が入れない。`Boshu.manin`）の札にいつも出す（検査が無効でも、上限まで埋まった組には入れないため）。
`d255318`（#191。本人 2026-11-13「デフォルト配置は1人」）から、募集エリアに入って作る組の上限の初期値は 1 なので（`Config.luau` の Boshu 節の `KiteiJogen`）、1 人で作ったばかりの組の札には、リーダーが人数を増やすまで満員の印が付く。
募集の旗（`Config.luau` の Boshu 節の `Yukou`）が有効なサーバーだけで、Studio のテストは `YukouStudio` で無効のまま。
出典は `43a2639` の時点の行である（`12783b1` では `NinzuHyoji.luau:22`、出すのは `BoshuService.luau:101`。`4d28b87` でずれた）。英訳案は仮訳で、コードを読んで書いた。画面では確かめていない。幅は見積もっていない（`TextScaled`）。

| ID（仮） | 画面 | 日本語 | 英訳案 | 差込変数 | 出典 | 状態 | 備考 |
|---|---|---|---|---|---|---|---|
| `Boshu.Fuda.Manin` | 募集エリアの頭上の札（満員の組。数の上） | 満員 | Full | なし | `src/shared/NinzuHyoji.luau:23`（出すのは `src/server/Services/BoshuService.luau:111`） | 訳案 | 仮訳、`12783b1` で足した、`4d28b87`（#191 の PM判断 2026-11-13）から検査の旗によらず満員の組（在籍の人数が上限と同じ）の札にいつも出す（前は検査が有効な間だけ）、`Party.ServerFull` の full と同じ語、赤い太字、幅は見積もっていない |

### 定員で断られた人への満員の案内

#191 の `4d28b87`（PM判断 2026-11-13）から、募集エリアの組に入ろうとして定員で断られた本人（`PartyDaicho` の理由 `Manin`）にだけ、満員の案内を出す（`BoshuAnnaiController.luau`。PlayerGui の `BoshuAnnai`）。
サーバー（`BoshuService.luau`）が、断っている間だけ本人の Player の Attribute（`BoshuManin`）に断った組の上限を書き、画面はその値を見て出す。組に入れたとき、エリアの余白の外へ出たとき、断った組が消えたか空きができたときに消える。
断られている間は出したままで、エリアの中での入り直しのたびに出し直さず、音も鳴らさない。タイトル画面を出している間は出さない。出撃した後の組など、ほかの理由で入れなかったときは出さない。
見出しの下の添える文は、断った組の上限が設定できる最大の人数（`Config.luau` の Party 節の `MaxMembers`、4）より小さいときだけ出す（`Boshu.annaiText`）。
置き場所は、大きい画面では画面の上から 22% 下げた中央（幅 360px）、小さい画面では出撃前の画面の場所（`SmallScreen.lobbyOf` の `waiting`。幅 360〜460px）で、左右の余白は 12px ずつである。
人数そろいの検査の旗（`SoroiYukou`）とは別で、検査が無効でも出す。募集の旗（`Config.luau` の Boshu 節の `Yukou`）が有効なサーバーだけで、Studio のテストは `YukouStudio` で無効のまま。
出典は `43a2639` の時点の行である（`4d28b87` と同じ行）。英訳案は仮訳で、コードを読んで書いた。画面では確かめていない。

| ID（仮） | 画面 | 日本語 | 英訳案 | 差込変数 | 出典 | 状態 | 備考 |
|---|---|---|---|---|---|---|---|
| `Boshu.Annai.Manin` | 満員の案内の見出し（募集の組に入ろうとして定員で断られた本人だけ） | 満員です | This party is full | なし | `src/shared/Boshu.luau:36`（出すのは `src/client/Controllers/BoshuAnnaiController.luau:39,104`） | 訳案 | 仮訳、`4d28b87` で足した（#191 の PM判断 2026-11-13）、`Party.ServerFull` の This server is full と形をそろえた（組は画面の語のパーティーで party）、赤い 24px の太字の1行（折り返さない）、欄は約336px、英語は約204px・日本語は約96px（推定） |
| `Boshu.Annai.Fuyaseru` | 満員の案内の添える文（断った組の上限が最大の人数より小さいときだけ） | リーダーが人数を増やせます | The leader can increase the party size | なし | `src/shared/Boshu.luau:37`（出すのは `src/client/Controllers/BoshuAnnaiController.luau:51,105`） | 訳案 | 仮訳、`4d28b87` で足した、用語 リーダー、人数は `Selection.Ninzu.Title` の Party Size（文の中は `Reject.NinzuChoka` と同じ party size）、18px で折り返して高さが伸びる（`AutomaticSize`）ので印を付けていない、英語は約337px で、欄の約336px では2行になる見込み（日本語は約234px で1行。推定） |

## サーバーを移る間の読み込み表示

#187 の PM判断（2026-11-12 08:50）で足した、出撃と帰還でサーバーを移る間の覆いの文（`IdoHyoji.luau`、画面は `IdoClient.luau`）。
覆いは、見出し（24px の太字）と状態の 1 行（18px）を画面の中央に、幅の 86% で折り返して出す。
移れなかったときは覆いを外し、理由の文と今いる場所の文を「。」でつないで、画面の上の札（幅の 86%、最大 560px、18px、折り返す）に出す。
理由と今いる場所をつなぐ形（`Ido.Shippai`）は、引用符の中の日本語が「。」だけで、README の文字列の一覧のコマンドには当たらないので、`shippaiBun` を読んで行にした。
経路の旗（`Config.luau` の Ido 節の `Yukou`）は、`ecc428a`（#185 #188 #187）から本番のサーバーでは既定で有効なので、本番の出撃と帰還で出る。Studio のテストは `YukouStudio` で無効のままで、窓口 `SetYoyakuIdo` で有効にした間だけ出る。
覆いの見出しと状態は、折り返す幅が画面の幅の 86% で、一番狭いタッチの配置の 560×320 でも約482px ある。英語の見出しは Heading to the battlefield が約312px、Returning to the lobby が約273px（日本語は約144px・約168px）、状態は英語の一番長い Connecting to the server が約212px（日本語の一番長い「サーバーへ接続しています」は約216px）で、どれも1行に入る見込みなので、印を付けていない（推定。実測は無い）。
上の札は、左右の余白 14px を引いた文の幅が最大 532px（560×320 では約454px）で、折り返して高さが文に合わせて伸びる。組み合わせの上で一番長いのは `Ido.Riyu.Hozon` と `Ido.Basho.Lobby` をつないだ文で、英語は約896px（532px で2行、約454px では2〜3行）、日本語は約738px（2行）である。この組が実際に出るかは確かめていない。はみ出さずに行が増えるだけなので、印を付けていない（推定）。
英訳案は仮訳で、英語の表示は入れていない。受付・記録・公開ロビー・移動は glossary.md の用語の表に無い語である（受付は待つ相手の server、記録は `Selection.Stage.HintUnsaved` などの saved に合わせた progress、移動は `Reject.IdoShippai` と同じ move にした）。
出典の行は `0a7fd5e` の時点のもの。コードを読んで書いた。画面では確かめていない。
`9fffcea`（#187）から、戦闘のサーバーのロビーに残った人は、出撃前の画面の「公開ロビーへ戻る」（selection.md の `Selection.Kikan.*`）からも帰還の覆いと失敗の文を出す。
`12783b1`（#187）から、出撃前の画面を出している間は、移れなかったときの文を画面の上の札でなく出撃前の画面のパネルの中に出す（大きい画面は下の拒否の理由の欄 436px・18px の2行、小さい画面は欄のいちばん上の行で、太字・折り返して高さが伸びる）。2行の欄に対する見積もりは `Ido.Shippai` の備考と README の「はみ出しの推定と対処案」にある。
出典の行は、`9fffcea` で23行、`12783b1` でさらに26行後ろへずれた（README の「出典の行のずれ」）。

| ID（仮） | 画面 | 日本語 | 英訳案 | 差込変数 | 出典 | 状態 | 備考 |
|---|---|---|---|---|---|---|---|
| `Ido.Midashi.Shutsugeki` | 覆いの見出し | 戦場へ移動中 | Heading to the battlefield | なし | `src/shared/IdoHyoji.luau:357` | 訳案 | 仮訳 |
| `Ido.Midashi.Kikan` | 覆いの見出し | ロビーへ帰還中 | Returning to the lobby | なし | `src/shared/IdoHyoji.luau:357` | 訳案 | 仮訳 |
| `Ido.Jotai.Oshita` | 覆いの状態 | 受付を待っています | Waiting for the server | なし | `src/shared/IdoHyoji.luau:361` | 訳案 | 仮訳、押した直後（サーバーの返事の前） |
| `Ido.Jotai.Hozon` | 覆いの状態 | 記録を保存しています | Saving your progress | なし | `src/shared/IdoHyoji.luau:362` | 訳案 | 仮訳 |
| `Ido.Jotai.Yomikomi` | 覆いの状態 | 記録を読み込んでいます | Loading your progress | なし | `src/shared/IdoHyoji.luau`（`JOTAI.Yomikomi`） | 訳案 | 仮訳、#190 の PM判断 2026-11-14 14:54 で足した、出撃を中止した後の本人だけの帰還で、送る前に本人の記録の読み込みを待つ間（保存の待ち `Ido.Jotai.Hozon` と分ける）、progress は `Ido.Jotai.Hozon` と同じ |
| `Ido.Jotai.Setsuzoku` | 覆いの状態 | サーバーへ接続しています | Connecting to the server | なし | `src/shared/IdoHyoji.luau:363` | 訳案 | 仮訳、Roblox の移動画面に引き継ぐ絵にも出す |
| `Ido.Jotai.Yarinaoshi` | 覆いの状態 | 接続をやり直しています | Retrying the connection | なし | `src/shared/IdoHyoji.luau:364` | 訳案 | 仮訳 |
| `Ido.Jotai.JunbiShutsugeki` | 覆いの状態 | 戦場を準備しています | Preparing the battlefield | なし | `src/shared/IdoHyoji.luau:365` | 訳案 | 仮訳、着いた後 |
| `Ido.Jotai.JunbiKikan` | 覆いの状態 | ロビーを準備しています | Preparing the lobby | なし | `src/shared/IdoHyoji.luau:366` | 訳案 | 仮訳、着いた後 |
| `Ido.Riyu.Hozon` | 上の札（理由） | 記録を保存できなかったため、移動をやめました | Your progress couldn't be saved, so the move was canceled | なし | `src/shared/IdoHyoji.luau:380` | 訳案 | 仮訳 |
| `Ido.Riyu.Yomikomi` | 上の札（理由） | 記録を読み込めるまで、公開ロビーへは戻れません | You can't return to the public lobby until your progress loads | なし | `src/shared/IdoHyoji.luau`（`RIYU.Yomikomi`） | 訳案 | 仮訳、#190 の PM判断 2026-11-14（中止後は各自の帰還）で足した、着いた戦闘のサーバーが出撃を中止した後の本人だけの帰還で、本人の記録の読み込みが終わらないか読み込めなかったので移さなかったとき（今いる場所は `Ido.Basho.ImaLobby`）、progress は `Ido.Riyu.Hozon` と同じ、幅は見積もっていない、出撃前の画面の中止の帯には PM判断 2026-11-14 14:54 から `Ido.KobetsuRiyu.Yomikomi` を出す。PM判断 2026-11-14 19:54 の後、帯の文の 1 文目と同じ言い回しにそろえた（前は「記録を読み込めていないため、移動をやめました」。訳も帯の 1 文目に合わせた） |
| `Ido.KobetsuRiyu.Yomikomi` | 出撃前の画面の中止の帯（「公開ロビーへ戻る」の下） | 記録を読み込めるまで、公開ロビーへは戻れません。もう一度お試しください | You can't return to the public lobby until your progress loads. Please try again | なし | `src/shared/IdoHyoji.luau`（`KOBETSU_RIYU.Yomikomi`） | 訳案 | 仮訳、#190 の PM判断 2026-11-14 14:54 で足した、本人だけの帰還が記録の読み込みで止まったとき（`YomikomiShippai`・`YomikomiJikangire`）に帯へ常設する、記録を読み込めない間は帰れない制約を明示する、幅は見積もっていない |
| `Ido.KobetsuRiyu.Setsuzoku` | 出撃前の画面の中止の帯（「公開ロビーへ戻る」の下） | サーバーへ接続できなかったため、公開ロビーへ戻れませんでした | Couldn't return to the public lobby because the server connection failed | なし | `src/shared/IdoHyoji.luau`（`KOBETSU_RIYU.Setsuzoku`） | 訳案 | 仮訳、同じ PM判断、本人だけの帰還が接続で止まったとき（`Teleport`・`InitFailed`・`IdoKigen`）、幅は見積もっていない |
| `Ido.Riyu.Shutsugeki` | 上の札（理由） | 戦場へ移動できませんでした | Couldn't move to the battlefield | なし | `src/shared/IdoHyoji.luau:381` | 訳案 | 仮訳、`Reject.IdoShippai` の前半と同じ訳 |
| `Ido.Riyu.Kikan` | 上の札（理由） | 公開ロビーへ帰還できませんでした | Couldn't return to the public lobby | なし | `src/shared/IdoHyoji.luau:382` | 訳案 | 仮訳 |
| `Ido.Riyu.OutoNashi` | 上の札（理由） | サーバーから応答がありませんでした | No response from the server | なし | `src/shared/IdoHyoji.luau:383` | 訳案 | 仮訳 |
| `Ido.Riyu.HyojiKigen` | 上の札（理由） | 移動が終わりませんでした | The move didn't finish | なし | `src/shared/IdoHyoji.luau:384` | 訳案 | 仮訳 |
| `Ido.Riyu.Junbi` | 上の札（理由） | 出撃の準備ができませんでした | Couldn't get the deployment ready | なし | `src/shared/IdoHyoji.luau:385` | 訳案 | 仮訳、用語 出撃 |
| `Ido.Riyu.Chushi` | 上の札（理由） | 全員がそろわなかったため、出撃を中止しました | Not everyone arrived, so the deployment was canceled | なし | `src/shared/IdoHyoji.luau:447` | 訳案 | 仮訳、#190 の PM判断 2026-11-14 で足した、着いた戦闘のサーバーが期待メンバーがそろわずに出撃を中止したとき（今いる場所は `Ido.Basho.ImaLobby`）、用語 出撃、canceled は `Ido.Riyu.Hozon` と同じ、幅は見積もっていない |
| `Ido.Basho.Lobby` | 上の札（今いる場所） | ロビーにいます。もう一度出撃できます | You're in the lobby. You can deploy again | なし | `src/shared/IdoHyoji.luau:389` | 訳案 | 仮訳、用語 出撃 |
| `Ido.Basho.Koko` | 上の札（今いる場所） | このサーバーで出撃します | Deploying on this server | なし | `src/shared/IdoHyoji.luau:390` | 訳案 | 仮訳、用語 出撃 |
| `Ido.Basho.ImaLobby` | 上の札（今いる場所） | 今のサーバーのロビーにいます | You're in this server's lobby | なし | `src/shared/IdoHyoji.luau:391` | 訳案 | 仮訳、公開ロビーへ帰還できなかったときと、着いた先が出撃をあきらめたとき |
| `Ido.Basho.Ima` | 上の札（今いる場所） | 今の場所のままです | You're still where you were | なし | `src/shared/IdoHyoji.luau:392` | 訳案 | 仮訳、今いる場所が表に無いときもこの文 |
| `Ido.Shippai` | 上の札（理由と今いる場所をつなぐ形） | {riyu}。{basho} | {riyu}. {basho} | `{riyu}` `Ido.Riyu.*` の文、`{basho}` `Ido.Basho.*` の文（連結で組む文） | `src/shared/IdoHyoji.luau:416`（出すのは `src/client/IdoClient.luau:372`） | 訳案 | 仮訳、英語は半角のピリオドと空白でつなぎ、文の終わりのピリオドは省く。`Ido.Basho.Lobby` は文の中にも「。」がある。LocalizationTable では、理由と場所の組ごとに1つの Key にする方がよい（README の「英訳案の書き方」）、推定超過（`12783b1` から、出撃前の画面を出している間は大きい画面で出撃前の画面の下の文 436px・18px の2行に出る。一番長い `Ido.Riyu.Hozon` と `Ido.Basho.Lobby` の組で英語は約896px の3行、日本語は約738px の2行。コードの上では、出撃で送る前の記録の保存に失敗したときにこの組になる。`IdoService.luau:230,301`。画面では確かめていない） |
