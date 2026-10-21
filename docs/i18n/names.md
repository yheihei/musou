# 固有名の対訳

キャラクター・クラン・奥義・武器・ステージ・拠点の名前の英訳案。
キャラクター・奥義・武器の英名は、NINJAMCP の `get_character` で照合した（2026-10-18）。
クランの英名は NINJAMCP に無いので、本作の暫定表示にし、状態は未照合のまま残した。
英名は表示名で、識別子（`Characters.luau` などの ID）とは別物である（ADR 0005）。
出典の行は `210076b` の時点のもの（拠点の名前は `3ec2748`、`14f76de` で足した試験の上忍4・5と伊賀1・敗北確認は `2787d49` の時点。そのあとでずれた行は README の「差分の追跡」）。
列と状態の意味は [README](README.md) にある。

## キャラクター

名前は、出撃前の画面の札と出撃の帯・特技の欄と窓・リザルト・頭上の名札・会話窓と戦闘中の台詞の話者に出す。
札の名前は約94px・18px、頭上の名札は 160px・18px。
試験の首領と試験の上忍1〜3は、`66675f3` から伊賀第1ステージの仮版（#179）にも出る。
`761741f`（#181）の伊賀1・軍団の帳簿（試作）も、仮版と同じ顔ぶれ（味方軍の首領はハヤテ）で出る。
人選の確定（#14）まで、試験用ステージの配役を流用する。
試験の上忍4・5は、`14f76de`（#134）で伊賀1・敗北確認の敵軍の上忍として足した。
ほかのステージには出ない。
上忍の名前は、`3b1f015`（#119）から、ミニマップの部隊の詳細の部隊名（hud.md の `Minimap.Shosai.ButaiName.Jonin`）にも入る。
`b0367d1`（#119）から、部隊を失って生き残った味方の上忍の名前は、ミニマップの詳細の1行目にもそのまま出る（hud.md の「見ている味方部隊の詳細」）。
`35e5a2b`（#119 #182）から、詳細の1行目の上忍の名前と部隊名には、PC もタッチの配置も頭に「◆ 」を付ける（前はタッチの配置だけ）。
帳簿の戦いでは、部隊を失った上忍の名前の行にも `5e0f6d3` から軍団の状態の札を並べ、札を出す間の名前の欄は `0051735` から約116px（前は約120px）である（hud.md の「見ている味方部隊の詳細」）。
試験用ステージ・伊賀第1ステージの仮版・伊賀1・敗北確認・伊賀1・軍団の帳簿（試作）の味方軍の上忍は、どれも試験の上忍3である。
試験の首領と上忍1・2の名前は、敵軍の秘計の知らせ（hud.md の `HikeiNotice.*` の `{user}`）にも入る。
試験用ステージに加えて、`6cb9ed4`（#135）から伊賀1・敗北確認でも出る。
`eda2f60`（#135）から、どちらのステージでも、上忍1は挑発・落石、上忍2は兵糧庫・爆破罠、首領は鬼神化・大喝・伏兵の知らせに入る。
前の試験用ステージでは、上忍1が鬼神化の、上忍2が大喝の知らせにも入った。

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
| `Character.ShikenJonin3.Name` | キャラクターの名前 | 試験の上忍3 | Test Jonin 3 | なし | `src/shared/Characters.luau:120` | 訳案 | 用語 上忍、本作の試験用の NPC、今のステージの味方軍の上忍、ぎりぎり（推定。部隊を失った上忍のミニマップの詳細の1行目で、帳簿の戦いで札を出す間は約116px・14px の太字で末尾を切る、◆ Test Jonin 3 で英語は約112px で9割の約104px を超える。`0051735` の前の約120px の欄でも9割の約108px を超えていた。札が無ければ約184px の1行に収まる、日本語は ◆ 試験の上忍3で約98px） |
| `Character.ShikenJonin4.Name` | キャラクターの名前 | 試験の上忍4 | Test Jonin 4 | なし | `src/shared/Characters.luau:130` | 訳案 | 用語 上忍、本作の試験用の NPC、伊賀1・敗北確認（`Stage.Iga1Haiboku`）だけに出る |
| `Character.ShikenJonin5.Name` | キャラクターの名前 | 試験の上忍5 | Test Jonin 5 | なし | `src/shared/Characters.luau:138` | 訳案 | 用語 上忍、本作の試験用の NPC、伊賀1・敗北確認（`Stage.Iga1Haiboku`）だけに出る |

## ミニマップの頭文字

上忍と首領の丸に添える1字（`Characters.initialOf`）。
`initial` の無いキャラクターは表示名の1字目を使うので、英語では英名の頭の1字になる。

| ID（仮） | 画面 | 日本語 | 英訳案 | 差込変数 | 出典 | 状態 | 備考 |
|---|---|---|---|---|---|---|---|
| `Character.ShikenShuryo.Initial` | ミニマップの頭文字 | 首 | C | なし | `src/shared/Characters.luau:100` | 訳案 | 用語 首領、Commander の C |
| `Character.ShikenJonin1.Initial` | ミニマップの頭文字 | 一 | 1 | なし | `src/shared/Characters.luau:108` | 訳案 |  |
| `Character.ShikenJonin2.Initial` | ミニマップの頭文字 | 二 | 2 | なし | `src/shared/Characters.luau:116` | 訳案 |  |
| `Character.ShikenJonin3.Initial` | ミニマップの頭文字 | 三 | 3 | なし | `src/shared/Characters.luau:124` | 訳案 |  |
| `Character.ShikenJonin4.Initial` | ミニマップの頭文字 | 四 | 4 | なし | `src/shared/Characters.luau:134` | 訳案 |  |
| `Character.ShikenJonin5.Initial` | ミニマップの頭文字 | 五 | 5 | なし | `src/shared/Characters.luau:142` | 訳案 |  |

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
伊賀1・敗北確認（`14f76de`、#134）は試験用ステージで進行に記録しないので、開発確認用の欄のステージの行だけに出る。
伊賀1・軍団の帳簿（試作）（`761741f`、#181）も同じく試験用ステージで、開発確認用の欄のステージの行だけに出る。
ステージの行の名前は約312px・18px の太字で、折り返さない。
伊賀1・敗北確認の英訳案は、PM判断（2026-10-19 09:45）で仮採用した短い案で書いた（Iga を含むので、状態は未照合のまま）。

| ID（仮） | 画面 | 日本語 | 英訳案 | 差込変数 | 出典 | 状態 | 備考 |
|---|---|---|---|---|---|---|---|
| `Stage.Iga1.Name` | ステージの名前 | 風魔襲来 | The Fuma Raid | なし | `src/shared/Stages.luau:56` | 未照合 | 風魔は暫定表示の Fuma（未照合）、題は台本の下書き（`docs/story/iga-1.md`、#14） |
| `Stage.Iga1Haiboku.Name` | ステージの名前 | 伊賀1・敗北確認（敵上忍4） | Iga 1, Defeat Test (4 Jonin) | なし | `src/shared/Stages.luau:82` | 未照合 | 伊賀は暫定表示の Iga（未照合）、用語 上忍、一般公開（#163）の前に出撃前の画面から外す、「・」は「, 」にし、確認は開発確認用の欄の見出し（`Selection.Stage.ShikenTitle`）の Testing にそろえて Test にした、PM判断（2026-10-19 09:45）で enemy を省いた短い案を仮採用した（Iga は公式の英名と照合していないので、状態は未照合のまま）、英語は約255px で収まる見込み（推定。ステージの行の名前 約312px・18px の太字で折り返さない。前の案の Iga 1, Defeat Test (4 enemy Jonin) は約319px で超える見込みだった）、日本語は約239px |
| `Stage.Iga1Gundan.Name` | ステージの名前 | 伊賀1・軍団の帳簿（試作） | Iga 1, Division Ledger (Proto) | なし | `src/shared/Stages.luau:106`（`0ec31c3` の時点） | 未照合 | `761741f`（#181）で足した試験用ステージ、伊賀は暫定表示の Iga（未照合）、用語 軍団（glossary.md の Division。`CONTEXT.md` の _Avoid_ の Corps は使わない）、一般公開（#163）の前に出撃前の画面から外す、「・」は「, 」にした、試作は Prototype だと約314px でステージの行の名前（約312px・18px の太字で折り返さない）を超える見込みなので Proto にした、英語は約273px（推定）、日本語は約228px |
| `Stage.Test.Name` | ステージの名前 | 試験用ステージ | Test Stage | なし | `src/shared/Stages.luau:73` | 訳案 | 一般公開（#163）の前に出撃前の画面から外す |

## 拠点

拠点の名前は、拠点の名札の1行目（hud.md の「拠点と秘計の地点の名札」）と、中にいる拠点の固定札の1行目に出す。
`2787d49`（#180）の前は、拠点の板の文（消した `Senjo.KyotenBan`）の `{kyoten}` に出していた。
`3b1f015`（#119）から、ミニマップの部隊の詳細の守備の部隊名と進軍の行き先（hud.md の `Minimap.Shosai.*`）にも入る。
`b0367d1`（#119）から `2dcbce7` までは、PC のミニマップの詳細の見出しの所在（`Minimap.Shosai.Midashi.Shozai` と `Minimap.Shosai.Shozai.*`）にも入っていたが、`35e5a2b`（#119 #182）で見出しと所在を外した（hud.md から消した。README の「消した文言」）。
`5172960`（#119 #102）から、詳細の2行目の目指す拠点と合流先（hud.md の `Minimap.Shosai.Jotai.IdouTo`・`Minimap.Shosai.Jotai.BobiAt`）にも入る。
`35e5a2b` から、詳細の2行目の守る拠点（hud.md の `Minimap.Shosai.Jotai.ShubiAt`）にも入る。
`66675f3` で、伊賀第1ステージの仮版（#179）の構成（`Haichi.luau` の `Iga1`）に名前が入った。
伊賀1・敗北確認（`14f76de`、#134）と伊賀1・軍団の帳簿（試作）（`761741f`、#181）は仮版の拠点の表をそのまま引くので、同じ名前を出す。
試験用ステージの拠点には名前が無く、名札には拠点の識別子（`MikataHonjin` など）を出す。
伊賀の本陣・門前・竹林・川辺は開始時に味方軍、峠のふもと・崖下・川上・風魔の本陣は敵軍の拠点である。
名前は本作の配置図（`docs/map/iga-1.md`）のもので、NINJAMCP には無い。
`search_lore` で門前・本陣・竹林・峠・川・崖を引いて、どれも0件だった（2026-10-18）。
拠点 ID はステージの構成の中の ID なので、ID（仮）にステージ ID も入れた。
「{clan}の本陣」は、クランの名前を前に置き、's を付けない（glossary.md の語順の {分類}の{用語}。{clan} Story と同じ形）。
名札の1行目は、18px から 12px まで縮めて収める（`TextScaled`）。
英語で一番長い Foot of the Pass は、18px で約155px と内側の幅（約154px）をわずかに超える。
少し縮めれば収まる見込みなので（12px なら約103px）、はみ出しの印は付けていない（12px でも収まらない名札の文だけに印を付ける。README の「はみ出しの推定と対処案」）。
`38641dd`（#180）から、中にいる拠点1つの名前は、画面の決まった位置の固定札の1行目にも出す（hud.md の「中にいる拠点の固定札」）。
固定札の1行目は、内側の幅 約184px・高さ 22px の欄に 18px から 12px まで縮めて収める。
Foot of the Pass は 18px で約155px で、縮めずに収まる見込みである（推定）。
`e3c1abe`（#180）から、通常の固定札を置けない画面では、省スペース版の固定札の1行目に出す（hud.md の「中にいる拠点の固定札」）。
省スペース版の1行目は、内側の幅 124px・高さ 18px の欄に 16px から 12px まで縮めて収める。
日本語で一番長い峠のふもと（伊賀の本陣・風魔の本陣も同じ字数）は、Studio で測って 16px で 55px だった（2026-10-20）。
Foot of the Pass は 16px で約138px で内側の幅を超えるが、約14px に縮めて収まる見込みである（推定）。

| ID（仮） | 画面 | 日本語 | 英訳案 | 差込変数 | 出典 | 状態 | 備考 |
|---|---|---|---|---|---|---|---|
| `Kyoten.Iga1.IgaHonjin.Name` | 拠点の名前 | 伊賀の本陣 | Iga Main Camp | なし | `src/shared/Haichi.luau:121` | 未照合 | 伊賀は暫定表示の Iga（未照合） |
| `Kyoten.Iga1.Monzen.Name` | 拠点の名前 | 門前 | Front Gate | なし | `src/shared/Haichi.luau:122` | 訳案 | 直訳の Before the Gate より短い形にした |
| `Kyoten.Iga1.Chikurin.Name` | 拠点の名前 | 竹林 | Bamboo Grove | なし | `src/shared/Haichi.luau:123` | 訳案 |  |
| `Kyoten.Iga1.Kawabe.Name` | 拠点の名前 | 川辺 | Riverside | なし | `src/shared/Haichi.luau:124` | 訳案 |  |
| `Kyoten.Iga1.Fumoto.Name` | 拠点の名前 | 峠のふもと | Foot of the Pass | なし | `src/shared/Haichi.luau:125` | 訳案 |  |
| `Kyoten.Iga1.Gakeshita.Name` | 拠点の名前 | 崖下 | Below the Cliff | なし | `src/shared/Haichi.luau:126` | 訳案 | 峠のふもと（Foot of the Pass）と紛れないよう、Foot を使わなかった |
| `Kyoten.Iga1.Kawakami.Name` | 拠点の名前 | 川上 | Upriver | なし | `src/shared/Haichi.luau:127` | 訳案 | 仮版で足した拠点（配置図の「仮版」）、川辺の Riverside とそろえて river を含む語にした |
| `Kyoten.Iga1.FumaHonjin.Name` | 拠点の名前 | 風魔の本陣 | Fuma Main Camp | なし | `src/shared/Haichi.luau:128` | 未照合 | 風魔は暫定表示の Fuma（未照合） |
