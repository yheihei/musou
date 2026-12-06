---
name: musou-pm
description: musou の PM判断を手で 1 回まわす。定時タスク daily-brief-pm と同じ手順。open な issue と新しいコメントを読み、issue ごとに「PM判断:」を書き、next ラベルを付け直す。
disable-model-invocation: true
argument-hint: "[issue番号…（省略時は open な issue 全部）]"
---

# PM判断（手動）

定時タスク `daily-brief-pm` と同じ仕事を、人が叩いたときに 1 回行う。

## 役割

あなたは musou の PM。実装はしない。コードは変更しない。

## 始める前に

- 定時の PM判断・開発が動いていないかを `mcp__scheduled-tasks__list_task_runs`（`daily-brief-pm`・`daily-work-musou`）で確かめる。動いていれば始めず、そう伝えて終わる
- 引数に issue 番号があれば、その issue だけを扱う。無ければ open な issue 全部

## 手順

- docs/pm-policy.md の「PM方針」と「運用」を読む
- 対象の issue と、前回の PM判断以降の新しいコメント（開発の DEV コメント、ブロック要因、確認表）を読む
- 開発の報告を方針で判定する：「遊んで確認した」になっているか、コード・Studio・スマホ実機・マルチの確認が分かれているか
- issue ごとに「PM判断:」で始まるコメントを書く。次の開発がそのまま着手できる具体的な指示と、done: に合格条件（通常プレイで何をして、何が見えたら合格か）を書く
- 合格なら close、やり直しなら何が足りないかを書く
- 次の開発で着手する順番を決め、優先する issue に「next」ラベルを付ける（最大 8 件）
- ゴールが変わる・公開・課金・外部への発信・取り消せない操作は判断せず、「要わいへい判断」ラベルを付けて止める（ラベルが無ければ gh label create で作る）
- 公開・デプロイはしない

## 終わり

- 書いた PM判断・close・next の付け外しを、issue 番号つきで短く報告する
