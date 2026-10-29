# 固有名の対訳

キャラクター・クラン・奥義・武器・ステージ・拠点の名前と、戦場の上忍と首領の名前の英訳案。
キャラクター・奥義・武器の英名は、NINJAMCP の `get_character` で照合した（2026-10-18）。
クランの英名は NINJAMCP に無いので、本作の暫定表示にし、状態は未照合のまま残した。
英名は表示名で、識別子（`Characters.luau` などの ID）とは別物である（ADR 0005）。
出典の行は `210076b` の時点のもの（拠点の名前は `3ec2748`、`dddeaa4` で足した試験用ステージの拠点の名前は `0697f7a`、`14f76de` で足した試験の上忍4・5と伊賀1・敗北確認は `2787d49`、`54b5fc5` で足した戦場の上忍と首領の名前は `ed76ce1` の時点。そのあとでずれた行は README の「差分の追跡」）。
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
#119 の `54b5fc5` から、戦場の上忍と首領は、頭上の名札・ミニマップの詳細（部隊名と部隊を失った上忍の1行目）・交戦と迎え撃ちの相手・秘計の知らせの `{user}` に、この表の表示名でなく、軍と役目の表記を付けた戦場の名前（下の「戦場の上忍と首領の名前」）を出す。
`c5be953`（#119）から、戦闘中の台詞の話者も、話者が今の戦場の上忍か首領なら同じ戦場の名前にする。
`d34df4b`（#125）から、戦闘のフェーズを離れたら戦闘中の台詞の枠を隠して順番待ちを捨てるので、話者の名前（戦場の名前とプレイヤーのキャラクターの表示名）は、リザルト・ロビー・次の戦闘へ持ち越さない（README の「出る場面が変わった文言」）。
試験の首領と試験の上忍1〜5は、戦場の名前では「試験の上忍」を番号に縮める（敵将1・味方将3・敵首領）ので、この表の表示名は今の戦場の画面には出ない（戦場にいない話者の台詞と、窓口の文に残る）。
ハヤテは、戦場では正式な名前を残して「味方首領 ハヤテ」と出す。
頭上の名札とミニマップの詳細の1行目の見積もりは、`54b5fc5` から戦場の名前の行（`Senjo.*`）で数える。
`c87b3ba`（#139）から、刃（キャラクターを選ぶ前の人も刃）は骨の体の型紙から組んだ体で出るので、刃の頭上の名札は頭の骨に付き、高さに BoneHeadLift（0.5 スタッド）を足す（組めなければ前と同じ R15 の体。ほかのキャラクターは R15 の体のまま）。文と名札の大きさ（160px・18px）は同じで、名札のずらしも同じく効く（README の「出る場面が変わった文言」）。

| ID（仮） | 画面 | 日本語 | 英訳案 | 差込変数 | 出典 | 状態 | 備考 |
|---|---|---|---|---|---|---|---|
| `Character.Jin.Name` | キャラクターの名前 | 刃 | Jin | なし | `src/shared/Characters.luau:53` | 訳案 | NINJAMCP #001 |
| `Character.Torika.Name` | キャラクターの名前 | 酉花 | Torika | なし | `src/shared/Characters.luau:62` | 訳案 | NINJAMCP #012 |
| `Character.Sekishusai.Name` | キャラクターの名前 | 石舟斎 | Sekishusai | なし | `src/shared/Characters.luau:71` | 訳案 | NINJAMCP #038、推定超過（札の名前 約94px・18px、英語は約96px） |
| `Character.KanaOni.Name` | キャラクターの名前 | 金鬼 | Kana-Oni | なし | `src/shared/Characters.luau:80` | 訳案 | NINJAMCP #005、識別子は `KanaOni`（ハイフンなし） |
| `Character.Hayate.Name` | キャラクターの名前 | ハヤテ | Hayate | なし | `src/shared/Characters.luau:89` | 訳案 | NINJAMCP #014、伊賀第1ステージでは味方軍の首領（NPC） |
| `Character.ShikenShuryo.Name` | キャラクターの名前 | 試験の首領 | Test Commander | なし | `src/shared/Characters.luau:96` | 訳案 | 用語 首領、本作の試験用の NPC（NINJAMCP に無い）、`54b5fc5` から戦場の頭上の名札には戦場の名前（下の `Senjo.Hyoki.Tekigun.Shuryo` の敵首領）を出すので、名札の見積もり（前はぎりぎり。160px・18px に英語は約150px）は当てはまらなくなり、印を外した |
| `Character.ShikenJonin1.Name` | キャラクターの名前 | 試験の上忍1 | Test Jonin 1 | なし | `src/shared/Characters.luau:104` | 訳案 | 用語 上忍、本作の試験用の NPC |
| `Character.ShikenJonin2.Name` | キャラクターの名前 | 試験の上忍2 | Test Jonin 2 | なし | `src/shared/Characters.luau:112` | 訳案 | 用語 上忍、本作の試験用の NPC |
| `Character.ShikenJonin3.Name` | キャラクターの名前 | 試験の上忍3 | Test Jonin 3 | なし | `src/shared/Characters.luau:120` | 訳案 | 用語 上忍、本作の試験用の NPC、今のステージの味方軍の上忍、`54b5fc5` から部隊を失った上忍のミニマップの詳細の1行目には戦場の名前（下の `Senjo.NameBango` の味方将3）を出すので、詳細の見積もり（前はぎりぎり。札を出す間の約116px に ◆ Test Jonin 3 で英語は約112px）は当てはまらなくなり、印を外した |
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

## 戦場の上忍と首領の名前

#119 の `54b5fc5`（PM判断 2026-10-21 19:42、本人の「名前でわかりやすく味方か敵か判断できるように」）から、戦場の上忍と首領の名前の頭に、実際の軍と役目の短い表記を付ける（`Characters.senjoNameOf`）。
色を見なくても、名前だけで味方か敵か、首領か上忍かを言い分けるためである。
表記は顔ぶれの軍と首領かで決め、クランや番号から推し量らない。
正式な名前は、表記の後ろに半角の空白で区切って残す（味方首領 ハヤテ）。
試験用の NPC は「試験の上忍」を番号に縮めて表記にすぐ続け（敵将1・味方将3）、番号の無い試験の首領は表記だけにする（敵首領）。
今のステージの戦場の名前は、敵将1・敵将2（伊賀1・敗北確認は敵将4・敵将5も）・味方将3・敵首領・味方首領 ハヤテである。
上忍のデータの名前（`Jonin.luau` の displayName）をこの名前にし、再起しても変えない。
出すのは、頭上の名札（`JoninKotaiService.luau` が個体を出すたびに `Appearance.setNameTagText` で書く）、ミニマップの詳細の部隊名（hud.md の `Minimap.Shosai.ButaiName.Jonin` の `{jonin}`。`62fd618` から「の部隊」を付けず、名前だけを出す。`c62fef9` から増援の部隊名の `Minimap.Shosai.ButaiName.Zoen` の `{jonin}` も）と部隊を失った上忍の1行目、交戦と迎え撃ちの相手（`Minimap.Shosai.Jotai.Kosen` の `{aite}`・`Minimap.Shosai.Jotai.Geigeki` の `{ikisaki}`。`441f09e` から、増援を待つ防衛の上忍の迎え撃ちの相手も）、`c62fef9` から将のもとへ走る増援の部隊の2行目の合流先（`Minimap.Shosai.Jotai.IdouTo` の「合流 → {上忍の名前}」の `{mokuhyo}`）、秘計の知らせの `{user}` である。
`ed7399d`（#181）からの上忍の一時退避と再出撃の知らせの `{name}`（hud.md の `GundanNotice.*`。`d2035c6` から `a02297d` の前までは補充の帰還の知らせも）と、`c5be953`（#119）からの戦闘中の台詞の話者にも出す。
`fb600bc`（#138）からは、敵将の撃破の知らせ（hud.md の `GundanNotice.Uchitori.Title`）の `{name}` にも出す。
`e8ffeeb`（#119）からミニマップの詳細は上段に味方軍、下段に敵軍の2段になったので、敵軍の上忍の部隊名・増援の部隊名と、部隊を失った敵の上忍の1行目にも出す（前は味方の上忍だけ）。
`31b71bc`（#119）から詳細の2段は武将（倒れていない上忍と首領）とその軍団だけになり、首領も段の1行目（「◆ 敵首領」「◆ 味方首領 ハヤテ」）に出す。
`e85a537`（#119）から、段に出すのは自分から 120 以内の武将を注目にしたときと、その相手として反対側の段に入るときなので、本陣にとどまる首領の名前は、離れていると段に出ない。
`e15e186`（#119）から、注目がいなくなったときは、反対側の段の武将の次に、自分から 120 以内で一番近い武将を両軍から選ぶので（まだ選んでいないときは、カメラの向きの角度の中に武将がいなければ一番近い武将）、足元の敵将の名前が、戦いと関係の無い近くの味方将の名前より先に段に出ることがある（前は味方将を先にした）。
`6fd1338`（#119）から、注目がいなくなったときは、カメラの向きの角度の中に別の武将がいてもこの順ですぐ移し、角度の中の武将の名前は猶予（ChumokuDelay の 0.6 秒）の後に段に出す（`3b1f015` から `6fd1338` の前までは、待たずにその武将の名前を出し、反対側の段に出していた名前は出なくなった）。
`866d584`（#119）から、スマホの小さい画面ではミニマップの詳細の2段を出さないので、その画面では戦場の名前は段の1行目と交戦・迎え撃ちの相手に出ない（頭上の名札・知らせ・台詞の話者には今までどおり出す）。
`5347911`（#119）から、スマホの小さい画面は安全な範囲の短い辺が 480 未満の画面になり（前は幅 1000 未満か高さ 480 未満）、900×700 などの小さいタブレットでは、`866d584` の前と同じく段の1行目と相手に出す。
走る間の増援の部隊は段に出ないので、増援の部隊名の `{jonin}` と、2行目の合流先の上忍の名前は、1行目と2行目に出なくなった（増援の印を外した部隊の名前として、交戦と迎え撃ちの相手に入るときだけ）。
`8bdaf15`（#113）から、きっかけの敵将を追う味方軍の伏兵部隊の迎え撃ちの行き先にも上忍の名前を書くが、伏兵部隊は段に出ないので画面には出ない。
`62fd618`（#119 の PM判断 2026-10-29）から、上忍が率いる部隊の部隊名は「の部隊」を付けない戦場の名前そのもの（「◆ 味方将3」、2行目の相手は「交戦 vs 敵将1」「迎撃 → 敵将1」）なので、部隊を率いる上忍と部隊を失った上忍の1行目は同じ字になる（英語も Allied Jonin 3 などで、's Unit を付けない。前は「◆ 味方将3の部隊」）。
プレイヤーの名前・操作キャラクターの名札・ミニマップの丸の頭文字・出撃前の画面は、上の表の表示名のまま出す。
`c5be953` から、頭上の名札の名前の文字が画面の上で重なるときだけ、各自の画面で名前を1段 24 ピクセルずつ2段まで上へずらし、収まらない名前は見ている対象と近い名前を残して文字を一時的に抑える（文と文字の大きさは変わらない）。

英語の表記は、上忍の Jonin と首領の Commander（glossary.md）に、名札の2行目（hud.md の `Label.Kyoten.Detail.*`）と同じく Forces を省いた Allied・Enemy を前に付けた。
将は上忍の短い表記なので、glossary.md の上忍の Jonin にした（General は首領の Commander と紛れる）。
連結で組む文は文ごと1つの Key にする方がよいので（README の「英訳案の書き方」）、表記4つと、名前の付く形・番号の付く形の2つを行に分けた。
英語は表記と番号の間に半角の空白を入れる（Enemy Jonin 1。日本語は空白を入れない）ので、連結の作りを言語で替える仕組みが要る。
頭上の名札は 160px・18px の太字（`Appearance.luau` の GothamBold）で、縮めずに出す。
台詞の枠の話者名（PC は約332px、タッチの配置は約264px、18px の太字）には、英語の一番長い Allied Commander Hayate（約232px）も収まる見込みなので、印は名札とミニマップの詳細で付けた。

| ID（仮） | 画面 | 日本語 | 英訳案 | 差込変数 | 出典 | 状態 | 備考 |
|---|---|---|---|---|---|---|---|
| `Senjo.Hyoki.Mikatagun.Jonin` | 戦場の名前の頭の表記（味方軍の上忍） | 味方将 | Allied Jonin | なし | `src/shared/Characters.luau:194` | 訳案 | 用語 上忍・軍、今は試験の上忍3（`Senjo.NameBango` の味方将3）だけに付く |
| `Senjo.Hyoki.Mikatagun.Shuryo` | 戦場の名前の頭の表記（味方軍の首領） | 味方首領 | Allied Commander | なし | `src/shared/Characters.luau:194` | 訳案 | 用語 首領・軍、今はハヤテ（`Senjo.Name` の味方首領 ハヤテ）だけに付く |
| `Senjo.Hyoki.Tekigun.Jonin` | 戦場の名前の頭の表記（敵軍の上忍） | 敵将 | Enemy Jonin | なし | `src/shared/Characters.luau:195` | 訳案 | 用語 上忍・軍、今は試験の上忍1・2・4・5（`Senjo.NameBango` の敵将1など）に付く |
| `Senjo.Hyoki.Tekigun.Shuryo` | 戦場の名前の頭の表記（敵軍の首領）。番号の無い試験の首領は、この表記だけを名前にする | 敵首領 | Enemy Commander | なし | `src/shared/Characters.luau:195` | 訳案 | 用語 首領・軍、試験の首領の頭上の名札と秘計の知らせの `{user}` はこの文だけになる、推定超過（頭上の名札 160px・18px の太字で縮めない、英語は約166px、日本語は約54px）、`31b71bc` から首領の段の1行目（約184px・18px から 14px の太字で、札は無い）にも出し、◆ Enemy Commander は 14px で約148px で、16px で入る見込み（日本語の ◆ 敵首領は約61px） |
| `Senjo.Name` | 戦場の上忍と首領の名前（試験用でない NPC） | {hyoki} {name} | {hyoki} {name} | `{hyoki}` 軍と役目の表記（`Senjo.Hyoki.*`）、`{name}` キャラクターの名前（上の `Character.*.Name`。定義に無い ID はその ID） | `src/shared/Characters.luau:215` | 訳案 | 正式な名前を半角の空白で区切って後ろに残す、今は伊賀第1ステージの仮版などの味方首領 ハヤテだけ、推定超過（頭上の名札 160px・18px の太字で縮めない、Allied Commander Hayate で英語は約232px、日本語は味方首領 ハヤテで約131px）、`31b71bc` から首領の段の1行目（約184px・18px から 14px の太字で、札は無い）にも出し、◆ Allied Commander Hayate は 14px でも約199px で末尾を切る見込み（日本語の ◆ 味方首領 ハヤテは約121px で 18px で入る） |
| `Senjo.NameBango` | 戦場の上忍と首領の名前（試験用の NPC） | {hyoki}{bango} | {hyoki} {bango} | `{hyoki}` 軍と役目の表記（`Senjo.Hyoki.*`）、`{bango}` 試験用の NPC の番号（`Characters.luau` の bango。試験の上忍1〜5は 1〜5、試験の首領は持たないので `{hyoki}` だけ） | `src/shared/Characters.luau:212`（番号は `src/shared/Characters.luau:119,128,137,147,156`） | 訳案 | 「試験の」を落として番号だけを残すので、glossary.md の語順の Test {Term} は使わない、英語は表記と番号の間に半角の空白を入れる、頭上の名札は英語の Enemy Jonin 1 で約137px で収まる見込み（推定。9割の約144px に届かない）、推定超過（部隊を失った味方の上忍（`e8ffeeb` からは下段の敵の上忍も）のミニマップの詳細の1行目で、札（`ed7399d` から全ステージの帳簿の戦いの軍団の状態。`31b71bc` から部隊を失った上忍の段に出る札は突撃だけ）を出す間は約116px・14px の太字で末尾を切る、◆ Allied Jonin 3 で英語は約122px、日本語は ◆ 味方将3で約69px。`e8ffeeb` からの ◆ Enemy Jonin 1 は約126px（日本語の ◆ 敵将1は約56px）。札が無ければ約184px の1行に収まる。`62fd618` から上忍が率いる部隊の1行目（hud.md の `Minimap.Shosai.ButaiName.Jonin`）も同じ字で、見積もりも同じ）、`0713a02` から詳細の1行目は 18px から 14px まで縮めて選ぶ（欄は同じ。英語は札が無ければ 18px、札を出す間は 14px で末尾を切る。日本語の ◆ 味方将3はどちらも 18px） |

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
| `Ougi.PoisonShuriken.Name` | 奥義の名前 | 毒手裏剣 | Poison Shuriken | なし | `src/shared/Characters.luau:42` | 訳案 | NINJAMCP #012 の忍術、識別子は `PoisonShuriken`、推定超過（札の詳細 約94px・14px の2行、英語は2行に折れて武器と合わせて3行） |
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
`e8ffeeb`（#119）から `31b71bc`（#119）の前までは、カメラで指した拠点を出す詳細の拠点の段の1行目（「◆ {拠点の名前}」。hud.md から消した `Minimap.Shosai.Fuda.Kyoten.*` の札と並んだ）にも出た。
`8ed17bf`（#134）から、陥落の後に取った拠点の守備の部隊名（hud.md の `Minimap.Shosai.ButaiName.Shubi`）にも入り、交戦の相手の名前に出うる。
`9da0aae`（#134）から、防衛の部隊の無い拠点の開始時と制圧の直後は、範囲の中にほかの部隊がいる間も守備の部隊名に入る。
`46eabd8`（#134）から、取り返した拠点で元の防衛の部隊が担当を続けていれば守備の部隊を作らないので、伊賀1の峠のふもとなどを元の防衛の部隊が取り返した後は、新しい守備の部隊名に入らない（元の防衛の部隊が倒れきった後は、今までどおり入る。崖下の上忍のいない防衛の部隊は、前から「崖下の守備」の名前）。
`866d584`（#119）から、スマホの小さい画面ではミニマップの詳細の2段を出さないので、その画面では詳細の2行目の行き先・守る拠点と、交戦の相手の守備の部隊名に入らない。同じ画面の固定札は詳細を避けずに置くので、`5364c9b` の前までは、省スペース版から通常の固定札の1行目に替わる画面があった（hud.md の「中にいる拠点の固定札」）。
`5347911`（#119）から、スマホの小さい画面は安全な範囲の短い辺が 480 未満の画面になり、900×700 などの小さいタブレットでは、`866d584` の前と同じく詳細の2行目の行き先・守る拠点と守備の部隊名にも入る。
`5364c9b`（#119）から、スマホの小さい画面の固定札は省スペース版だけになるので、スマホの横画面のほとんどで、拠点の名前は省スペース版の固定札の1行目（16〜14px。英語の状態の札が出ると名前の欄は約53〜56px）に出て、英語の長い名前は末尾が切れる見込みである（`Kyoten.Test.TekiHonjin.Name` の推定超過と hud.md の `KoteiFuda.Jotai.*` の備考）。
`d6fc3eb`（#119）から、スマホの小さい画面では中にいない拠点のワールドの名札を出さない（注目の拠点も選ばない）ので、その画面では拠点の名前は名札の1行目に出ず、中にいる拠点の省スペース版の固定札の1行目と、知らせ・墨帯の説明にだけ出る（固定札を出せない画面と、窓口の `SetKoteiFuda` で止めている間は、中にいる拠点の名札の1行目にも出す。hud.md の「拠点と秘計の地点の名札」）。
`557d1a9`（#182）から、味方軍が制圧した拠点の名前は、拠点制圧の知らせの下の文（hud.md の `SeiatsuNotice.Detail*`）にも入る。
`f842cd1`（#182）から、爆破罠を仕掛けた拠点の名前は、爆破罠の実際の爆発の墨帯の説明（hud.md の `HikeiHakka.Setsumei.Bakuhatsu`）にも入る。
`d2035c6`（#181）から `a02297d` の前までは、上忍が補充に戻る再編先の名前は、上忍の軍団の知らせの下の文（hud.md から消した `GundanNotice.Kikan.Detail`）にも入っていた。
`66675f3` で、伊賀第1ステージの仮版（#179）の構成（`Haichi.luau` の `Iga1`）に名前が入った。
伊賀1・敗北確認（`14f76de`、#134）と伊賀1・軍団の帳簿（試作）（`761741f`、#181）は仮版の拠点の表をそのまま引くので、同じ名前を出す。
試験用ステージの拠点は、`dddeaa4`（#181 #180）で名前（味方本陣・西・中央・東・敵本陣）を持った。
前は名前が無く、名札・固定札・守備の部隊名・上忍の再出撃の知らせ・拠点制圧の知らせなどに拠点の識別子（`MikataHonjin` など）を出していた。
名前の無い拠点に拠点 ID を出す作りは残るが、今のステージに名前の無い拠点は無い。
試験用ステージは、出撃前の画面の開発確認用の欄（`Stages.SHIKEN_ENTRY`）か窓口の `Shutsugeki` から出撃するステージで、一般公開（#163）の前に出撃前の画面から外す（`Stage.Test.Name`）。
伊賀の本陣・門前・竹林・川辺は開始時に味方軍、峠のふもと・崖下・川上・風魔の本陣は敵軍の拠点である。
名前は本作の配置図（`docs/map/iga-1.md`）のもので、NINJAMCP には無い。
`search_lore` で門前・本陣・竹林・峠・川・崖を引いて、どれも0件だった（2026-10-18）。
拠点 ID はステージの構成の中の ID なので、ID（仮）にステージ ID も入れた。
「{clan}の本陣」は、クランの名前を前に置き、's を付けない（glossary.md の語順の {分類}の{用語}。{clan} Story と同じ形）。
試験用ステージの味方本陣・敵本陣は、伊賀の本陣・風魔の本陣と取り違えないよう日本語も軍で書いた形（`dddeaa4`）なので、英語も軍を前に置いた Allied Main Camp・Enemy Main Camp にした（本陣は glossary.md の Main Camp。軍は上忍の表記と同じく Forces を省いた Allied・Enemy。HQ は本陣の Avoid）。
西・中央・東は、位置の語の West・Center・East にした。
名札の1行目は、18px から 12px まで縮めて収める（`TextScaled`）。
英語で一番長い Foot of the Pass は、18px で約155px と内側の幅（約154px）をわずかに超える。
少し縮めれば収まる見込みなので（12px なら約103px）、はみ出しの印は付けていない（12px でも収まらない名札の文だけに印を付ける。README の「はみ出しの推定と対処案」）。
`38641dd`（#180）から、中にいる拠点1つの名前は、画面の決まった位置の固定札の1行目にも出す（hud.md の「中にいる拠点の固定札」）。
固定札の1行目は、内側の幅 約184px・高さ 20px（`593a441` の前は 22px）の欄に 18px から 12px まで縮めて収める。
Foot of the Pass は 18px で約155px で、縮めずに収まる見込みである（推定）。
`e3c1abe`（#180）から、通常の固定札を置けない画面では、省スペース版の固定札の1行目に出す（hud.md の「中にいる拠点の固定札」）。
省スペース版の1行目は、内側の幅 124px・高さ 18px の欄に 16px から 12px まで縮めて収める。
日本語で一番長い峠のふもと（伊賀の本陣・風魔の本陣も同じ字数）は、Studio で測って 16px で 55px だった（2026-10-20）。
Foot of the Pass は 16px で約138px で内側の幅を超えるが、約14px に縮めて収まる見込みである（推定）。
`ead10a9`（#182）から、固定札の1行目は名前を左にそろえ、右端に孤立と兵糧庫の状態の札（hud.md の `KoteiFuda.Jotai.*`）を出し、札の左の欄に入る一番大きい文字（通常の形は 18〜14px、省スペース版は 16〜14px）で名前を出し、14px でも入らなければ末尾を切る（`TextScaled` で 12px まで縮めるのをやめた）。
札が無ければ英語の名前はどれも収まる見込みで、通常の形は 18px、省スペース版は Foot of the Pass と Fuma Main Camp だけ 14px になる（推定）。
英語の札（Isolated 約61px・Granary 約58px）を出すと、名前の欄は通常の形で約105〜108px、省スペース版で約53〜56px に狭まり、通常の形では Foot of the Pass と Fuma Main Camp、省スペース版では Upriver のほかの名前の末尾が切れる見込みである（推定。印は札の `KoteiFuda.Jotai.*` に付けた）。
`e8ffeeb` から `31b71bc` の前までのミニマップの詳細の拠点の段の1行目は、頭に「◆ 」を付けて約184px の1行に 18px から 14px の太字で出し、孤立・兵糧庫の札（64px）を出す間は名前の欄が約116px に狭まる。
札が無ければどの名前も入るが、札を出す間は 14px で ◆ Foot of the Pass（約140px）・◆ Fuma Main Camp（約137px）・◆ Iga Main Camp・◆ Bamboo Grove・◆ Below the Cliff（約122px）と、試験用ステージの ◆ Allied Main Camp・◆ Enemy Main Camp の末尾が切れる見込みだった（推定。印は札の `Minimap.Shosai.Fuda.Kyoten.*` に付けたが、`31b71bc` で拠点の段を外したので、行ごと hud.md から消した。日本語の ◆ 峠のふもとは約89px で入る）。

`dddeaa4` の試験用ステージの Enemy Main Camp は、英語の拠点の名前で一番長い（14px で約118px、Foot of the Pass は約112px）。
見積もりの「一番長い名前」は、今までどおり伊賀1の名前（Foot of the Pass と Fuma Main Camp）で数えた（試験用ステージは開発確認用の欄から出撃するステージで、2つの名前を並べる文では伊賀1の名前のほうが長い）。
Enemy Main Camp でも、ミニマップの詳細と知らせの並びの印は変わらない見込みである（推定。名前の入る行は前から推定超過か、`SeiatsuNotice.Detail` の Captured Enemy Main Camp で約182px のように約210px の9割に届かない）。
名札の1行目は 18px の太字で約163px で、少し縮めて収まる見込みである（推定）。
通常の固定札の1行目は、札が無ければ 18px で収まり、札が出ると Allied Main Camp と Enemy Main Camp も末尾が切れる見込みである（推定）。
省スペース版の固定札の1行目は、札が無くても Enemy Main Camp が 14px で約128px（余裕 2px を含む）で 124px を超え、末尾が切れる見込みなので（Enemy Main Ca…）、`Kyoten.Test.TekiHonjin.Name` に推定超過の印を付けた（推定。名前の末尾の省略は PM判断 2026-10-22 13:45 で許す）。
Allied Main Camp は 14px で約124px で、ちょうど入る見込みである（推定）。
日本語の4字までの名前（味方本陣など）は、伊賀1の5字の名前より短い。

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
| `Kyoten.Test.MikataHonjin.Name` | 拠点の名前（試験用ステージ） | 味方本陣 | Allied Main Camp | なし | `src/shared/Haichi.luau:162` | 訳案 | `dddeaa4`（#181 #180）で足した、用語 本陣、軍は上忍の表記と同じく Forces を省いた、省スペース版の固定札の1行目は 14px で約124px で、札が無ければちょうど入る見込み（推定） |
| `Kyoten.Test.Nishi.Name` | 拠点の名前（試験用ステージ） | 西 | West | なし | `src/shared/Haichi.luau:163` | 訳案 | `dddeaa4` で足した |
| `Kyoten.Test.Chuo.Name` | 拠点の名前（試験用ステージ） | 中央 | Center | なし | `src/shared/Haichi.luau:164` | 訳案 | `dddeaa4` で足した |
| `Kyoten.Test.Higashi.Name` | 拠点の名前（試験用ステージ） | 東 | East | なし | `src/shared/Haichi.luau:165` | 訳案 | `dddeaa4` で足した |
| `Kyoten.Test.TekiHonjin.Name` | 拠点の名前（試験用ステージ） | 敵本陣 | Enemy Main Camp | なし | `src/shared/Haichi.luau:166` | 訳案 | `dddeaa4` で足した、用語 本陣、英語の拠点の名前で一番長い、推定超過（省スペース版の固定札の1行目 124px で、名前は 16px から 14px まで縮め、14px でも入らなければ末尾を切る。札が無くても 14px で約128px（余裕 2px を含む）で末尾が切れる見込み。日本語は約44px） |
