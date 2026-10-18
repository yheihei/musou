# 固有名の対訳

キャラクター・クラン・奥義・武器・ステージの名前の英訳案。
キャラクター・奥義・武器の英名は、NINJAMCP の `get_character` で照合した（2026-10-18）。
クランの英名は NINJAMCP に無いので、本作の暫定表示にし、状態は未照合のまま残した。
英名は表示名で、識別子（`Characters.luau` などの ID）とは別物である（ADR 0005）。
出典の行は `210076b` の時点のもの。
列と状態の意味は [README](README.md) にある。

## キャラクター

名前は、出撃前の画面の札と出撃の帯・特技の欄と窓・リザルト・頭上の名札・会話窓と戦闘中の台詞の話者に出す。
札の名前は約94px・18px、頭上の名札は 160px・18px。

| ID（仮） | 画面 | 日本語 | 英訳案 | 差込変数 | 出典 | 状態 | 備考 |
|---|---|---|---|---|---|---|---|
| `Character.Jin.Name` | キャラクターの名前 | 刃 | Jin | なし | `src/shared/Characters.luau:53` | 訳案 | NINJAMCP #001 |
| `Character.Torika.Name` | キャラクターの名前 | 酉花 | Torika | なし | `src/shared/Characters.luau:62` | 訳案 | NINJAMCP #012 |
| `Character.Sekishusai.Name` | キャラクターの名前 | 石舟斎 | Sekishusai | なし | `src/shared/Characters.luau:71` | 訳案 | NINJAMCP #038、はみ出し注意（推定。札の名前 約94px・18px、英語は約96px） |
| `Character.KanaOni.Name` | キャラクターの名前 | 金鬼 | Kana-Oni | なし | `src/shared/Characters.luau:80` | 訳案 | NINJAMCP #005、識別子は `KanaOni`（ハイフンなし） |
| `Character.Hayate.Name` | キャラクターの名前 | ハヤテ | Hayate | なし | `src/shared/Characters.luau:89` | 訳案 | NINJAMCP #014、伊賀第1ステージでは味方軍の首領（NPC） |
| `Character.ShikenShuryo.Name` | キャラクターの名前 | 試験の首領 | Test Commander | なし | `src/shared/Characters.luau:96` | 訳案 | 用語 首領、本作の試験用の NPC（NINJAMCP に無い）、ぎりぎり（推定。頭上の名札 160px・18px、英語は約150px） |
| `Character.ShikenJonin1.Name` | キャラクターの名前 | 試験の上忍1 | Test Jonin 1 | なし | `src/shared/Characters.luau:104` | 訳案 | 用語 上忍、本作の試験用の NPC |
| `Character.ShikenJonin2.Name` | キャラクターの名前 | 試験の上忍2 | Test Jonin 2 | なし | `src/shared/Characters.luau:112` | 訳案 | 用語 上忍、本作の試験用の NPC |
| `Character.ShikenJonin3.Name` | キャラクターの名前 | 試験の上忍3 | Test Jonin 3 | なし | `src/shared/Characters.luau:120` | 訳案 | 用語 上忍、本作の試験用の NPC |

## ミニマップの頭文字

上忍と首領の丸に添える1字（`Characters.initialOf`）。
`initial` の無いキャラクターは表示名の1字目を使うので、英語では英名の頭の1字になる。

| ID（仮） | 画面 | 日本語 | 英訳案 | 差込変数 | 出典 | 状態 | 備考 |
|---|---|---|---|---|---|---|---|
| `Character.ShikenShuryo.Initial` | ミニマップの頭文字 | 首 | C | なし | `src/shared/Characters.luau:100` | 訳案 | 用語 首領、Commander の C |
| `Character.ShikenJonin1.Initial` | ミニマップの頭文字 | 一 | 1 | なし | `src/shared/Characters.luau:108` | 訳案 |  |
| `Character.ShikenJonin2.Initial` | ミニマップの頭文字 | 二 | 2 | なし | `src/shared/Characters.luau:116` | 訳案 |  |
| `Character.ShikenJonin3.Initial` | ミニマップの頭文字 | 三 | 3 | なし | `src/shared/Characters.luau:124` | 訳案 |  |

## クラン

クランの名前は、出撃前の画面のストーリーのボタンと、欄の案内の `{clan}` に出す。
英訳案の Iga・Koga・Fuma・Saika は、本作の暫定表示としてそろえた（PM判断 2026-10-18）。
公式の英名とは照合していない。
綴りは識別子（`Iga` など）と同じだが、英訳案は表示名で、識別子とは別に持つ（ADR 0005）。
マクロン（Kōga・Fūma）は付けていない。

| ID（仮） | 画面 | 日本語 | 英訳案 | 差込変数 | 出典 | 状態 | 備考 |
|---|---|---|---|---|---|---|---|
| `Clan.Iga.Name` | クランの名前 | 伊賀 | Iga | なし | `src/shared/Characters.luau:33` | 未照合 | 本作の暫定表示、NINJAMCP に英名が無い |
| `Clan.Koga.Name` | クランの名前 | 甲賀 | Koga | なし | `src/shared/Characters.luau:34` | 未照合 | 本作の暫定表示、NINJAMCP に英名が無い |
| `Clan.Fuma.Name` | クランの名前 | 風魔 | Fuma | なし | `src/shared/Characters.luau:35` | 未照合 | 本作の暫定表示、NINJAMCP に英名が無い |
| `Clan.Saika.Name` | クランの名前 | 雑賀 | Saika | なし | `src/shared/Characters.luau:36` | 未照合 | 本作の暫定表示、NINJAMCP に英名が無い |

## 奥義

奥義の名前は、出撃前の画面のキャラクターの札の詳細に出す（1行目が武器、2行目が奥義）。
詳細は約94px・14px の2行。

| ID（仮） | 画面 | 日本語 | 英訳案 | 差込変数 | 出典 | 状態 | 備考 |
|---|---|---|---|---|---|---|---|
| `Ougi.Katon.Name` | 奥義の名前 | 火遁 | Katon | なし | `src/shared/Characters.luau:41` | 訳案 | NINJAMCP #001 の忍術 |
| `Ougi.PoisonShuriken.Name` | 奥義の名前 | 毒手裏剣 | Poison Shuriken | なし | `src/shared/Characters.luau:42` | 訳案 | NINJAMCP #012 の忍術、識別子は `PoisonShuriken`、はみ出し注意（推定。札の詳細 約94px・14px の2行、英語は2行に折れて武器と合わせて3行） |
| `Ougi.MutoDori.Name` | 奥義の名前 | 無刀取り | Muto Dori | なし | `src/shared/Characters.luau:43` | 訳案 | NINJAMCP #038 の忍術、識別子は `MutoDori` |
| `Ougi.Kinton.Name` | 奥義の名前 | 金遁 | Kinton | なし | `src/shared/Characters.luau:44` | 訳案 | NINJAMCP #005 の忍術 |

## 武器

武器の名前は、出撃前の画面のキャラクターの札の詳細の1行目に出す。

| ID（仮） | 画面 | 日本語 | 英訳案 | 差込変数 | 出典 | 状態 | 備考 |
|---|---|---|---|---|---|---|---|
| `Buki.Shuriken.Name` | 武器の名前 | 手裏剣 | Shuriken | なし | `src/shared/Buki.luau:24` | 訳案 | NINJAMCP #001・#012 の武器 |
| `Buki.Oodenta.Name` | 武器の名前 | 大典太 | Oodenta | なし | `src/shared/Buki.luau:25` | 訳案 | NINJAMCP #038 の武器 |
| `Buki.Gyuto.Name` | 武器の名前 | 牛刀 | Gyuto | なし | `src/shared/Buki.luau:26` | 訳案 | NINJAMCP #005 の武器 |

## ステージ

ステージの名前は、出撃前の画面のステージの行と、リザルトの開放したステージの行に出す。

| ID（仮） | 画面 | 日本語 | 英訳案 | 差込変数 | 出典 | 状態 | 備考 |
|---|---|---|---|---|---|---|---|
| `Stage.Iga1.Name` | ステージの名前 | 風魔襲来 | The Fuma Raid | なし | `src/shared/Stages.luau:56` | 未照合 | 風魔は暫定表示の Fuma（未照合）、題は台本の下書き（`docs/story/iga-1.md`、#14） |
| `Stage.Test.Name` | ステージの名前 | 試験用ステージ | Test Stage | なし | `src/shared/Stages.luau:73` | 訳案 | 一般公開（#163）の前に出撃前の画面から外す |
