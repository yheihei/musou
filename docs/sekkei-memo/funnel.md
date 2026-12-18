# ファネルの記録（#441）


最初の数分とステージの進みを、Roblox のファネル（`AnalyticsService`）に記録し、公開後に Creator Hub の Analytics で離脱を見る。外部の計測サービスは使わない。
送るのはサーバーの `FunnelService` の 1 か所で、ほかのサービスの出来事を受けて記録する（ステージや画面ごとの道は作らない）。段の表と送るかの決まりは `src/shared/Funnel.luau`（`Funnel.spec.luau`）。
Studio とクライアントからは届かない（呼び出しは `pcall` で包む）。Creator Hub に出るかは公開後に見る。

最初の数分（`LogOnboardingFunnelStepEvent`。1 人 1 回）は 7 段。

| 段 | 名前 | 受ける出来事 |
|---|---|---|
| 1 | Joined | 入室（`Players.PlayerAdded`。同じ体験の中でサーバーを移って着いた人（`GetJoinData` の `SourceGameId` がこの体験。戦闘のサーバーへの出撃と、ロビーへの帰還）は送らない。進行の読み込みを待つ） |
| 2 | Passed Title | タイトルの「はじめる」（クライアントの `Remotes.Onboarding` の `Title`。ロビーのフェーズだけ受ける） |
| 3 | Sortie Prep | 出撃の準備の画面が出た（`Remotes.Onboarding` の `Junbi`） |
| 4 | First Sortie | 出撃（`StageService.started`） |
| 5 | First KO | 出撃中に撃破数（Player の `Gekihasu`）が 1 以上になった（どの倒し方でも） |
| 6 | First General KO | 敵軍の上忍か首領を自分で倒した（`JoninService.defeated` の倒した人） |
| 7 | First Stage Clear | 勝って決着した（`StageService.ketchaku`） |

- 進行を読めるまでは、実際に通った段だけを 1 段 1 件まで保留し、読み込み成功時に入室から順に判定する（#531）。読み込みの失敗や 15 秒の経過だけで新しい人として送らない。退室で保留を破棄し、ステージごとの記録は保留しない
- 同じ人に同じ段を二度送らない。送った一番後ろの段より後ろの段だけを送る（`Funnel.susumu`）。Roblox は後ろの段を送ると前の段を済んだことにするので、敵将を倒さずにクリアした人は 6 も済んだ扱いになる
- クリア済みのステージがある人（進行の記録）は、オンボーディングを済ませた人として何も送らない（`Funnel.kanryoOf`）。送った段はサーバーのメモリにだけ持つので、まだクリアしていない人がサーバーを移るか入り直すと、同じ段をもう一度送る（Roblox は進みに数えない）

ステージの進み（`LogFunnelStepEvent`）はステージごとのファネル（名前は `Stage <ステージ ID>`）で、出撃ごとに 1 つのセッション（GUID）。

| 段 | 名前 | 送る時 |
|---|---|---|
| 1 | Sortie | 出撃した時 |
| 2 | Stayed to Result | 決着の時にまだ残っている人（勝ち負けとも） |
| 3 | Clear | 勝って決着した時 |

- 段は一続きなので、離脱（決着の前に抜けた）は 1 → 2、敗北は 2 → 3 で止まった人の数で読む。離脱は送らず、窓口の記録にだけ数える
- Creator Hub のファネルの画面は 10 本まで。ステージを足すと 1 本ずつ増える（今は最初の数分と 7 ステージ）

窓口 `DumpFunnel` で、送った記録（段ごとの回数 `kaisu`、最後の 50 件 `kiroku`。`ok` が false なら呼び出しが失敗した。Studio では送れないので false になりうる）と、決着の前に抜けた数 `ridatsu`、人ごとの様子 `hito`（送った一番後ろの段 `saigo`・クリア済みか `kanryo`・今の出撃のセッション）を JSON で読む。同じ段が 2 回呼ばれていれば `kaisu` が 2 になる。`ResetFunnel`（Studio だけ）で記録を消し、その後はクリア済みのステージがある人にも送り、いる人の入室の段を送り直すので、最初の段から見直せる。
