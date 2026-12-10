# 伊賀第4ステージの台詞の対訳表

伊賀第4ステージ「雑賀の山の決戦」（`Iga4`）で出る台詞の英訳（1〜8 段は #416、9 段の裏切りから後は #415、窮地は #462）。
ここで足したのは 55 行（開始は #416 の PM判断 2026-12-09 17:10 で 6 行から 3 行にした）。一時退避と最終離脱（岩爺・咲耶・狐白と名の無い上忍の組）と討ち取りは伊賀1・2 と同じ行で、[serifu-iga1.md](serifu-iga1.md)・[serifu-iga2.md](serifu-iga2.md) にある。
原稿は [`docs/map/iga-4.md`](../map/iga-4.md) の「台詞」で、日本語の文は `Serifu.luau` の表と 1 文字も変えていない。
英訳は開発の訳で、本人の確認は受けていない。仕組みは伊賀1（#393）のままで、足したのは表の行だけ。

## 直すとき

- 英訳の正は `src/shared/MojiHyoSerifu.luau` の行の 3 つ目（`{ キー, 日本語, 英語 }`）。画面はこの表から引く
- 直すのは 2 か所: `MojiHyoSerifu.luau` の行と、下の表の同じ行。食い違うと `MojiHyoSerifu.spec.luau` が落ちる
- 英語は印字できる ASCII だけで書く（三点リーダーは `...`）。波かっこと縦棒は書かない。台詞の中の引用は `'` で囲む
- 日本語の文は `Serifu.luau` が元。表の日本語は写しで、違えば同じ spec が落ちる
- 行を足す時は `MojiHyoSerifu.spec.luau` の `IGA4`・行数（55）・`TAIYAKU` の `kazu` を一緒に直す

## 出る場面

| 場面 | 行数 | 出し方 |
|---|---|---|
| 開始 | 3 | `SenkyoSerifu.luau` の `Iga4` のきっかけ `Kaishi`。対面（アトザ・孫市）→ 孫市の「撃て！」 |
| 段の済んだ時 | 19 | `Dankai.luau` の `Iga4` の段の効果 `Serifu`。策の成功と失敗で分かれる行は、どちらか一方だけ出る |
| 段の始め | 2 | `SenkyoSerifu.luau` の `Iga4` のきっかけ `Dankai`。3 段の始め（2 段が済んだ時）に久遠、8 段の始め（7 段が済んだ時）に弁天 |
| 9 段・追撃・10 段（#415） | 8 | 8 段が済んだ時の狐白の一言と、9 段・追撃が済んだ時の行（`Dankai.luau` の段の効果 `Serifu`）、追撃が済んだ時の孫市とアトザ（孫市の強敵の行の `taoseru`） |
| 勝利の会話・勝った後・エンディング（#415） | 8 | `EventScenes.luau` の `Iga4KachiKaiwa`（決着の演出の中）・`Iga4Kachi`（勝った後のシーン）・`Iga4Ending`（続けて流すエンディング。最後に暗転） |
| 窮地（#462） | 12 | `Dankai.luau` の `Iga4` の `kyuchi` の 5 行。罠にかかった将の不覚の台詞（`Kyuchi.luau` の `FUKAKU`）と、救われた時のお礼（`OREI`） |
| 何度も出る行 | 3 | 狐白に近づいた時（遭遇の繰り返しの行）、呪いの釘にかかった時（罠の行の呪い）、雨で撃てなくなった鉄砲頭（飛び道具の種類の行の `AmeSerifu`） |

- 開始と敗北の会話のシーンは無い。開始は戦闘中の台詞の枠で流す。勝った時は勝利の会話と、勝った後のシーン・エンディング（#415）
- 段の目標の文（`DankaiIga4*` の 10 行と 9 段から後の 3 行）は、台詞の枠でなく上の目標の行と知らせに出る画面の文字で、この表には入れていない（英訳は `MojiHyoHud.luau`、対訳は [hud.md](hud.md) の「段階の目標（伊賀4）」）

## 口調

| 話者 | 英語の書き方 |
|---|---|
| ハヤテ（Hayate） | 伊賀1・2 と同じ。落ち着いた命令と断定 |
| アトザ（Atoza） | 伊賀1・2 と同じ。首領の重さ、短縮形なしの短い言い切り。孫市殿は Lord Magoichi |
| 孫市（Magoichi） | 雑賀の総大将。疑い深く荒い命令口調。短縮形なし |
| 岩爺（Ganzi） | 正気に戻った老人。わし・じゃの重さを I will・must の固さで出す |
| 令（Rei） | 伊賀2 と同じ。落ち着いた言い方、短縮形は少なめ |
| 餡音（Anne） | 伊賀2 と同じ軽口。短縮形を使う（gate's・Let's） |
| 咲耶（Sakuya） | 正気に戻った。はっきりした短い言い方 |
| 久遠・弁天（Kuon・Benten） | 雑賀の将。狐白殿は Kohaku（殿は訳に出さない） |
| 狐白（Kohaku） | 伊賀2 と同じ。日本語が「…」で始まる行は `...` で始め、短く冷たく |
| 瀬織（Seori） | からかう言い方 |

## 用語

| 日本語 | 英語 | 根拠 |
|---|---|---|
| 絵巻 | scroll | glossary.md（決定 PM 2026-12-08） |
| 雑賀・風魔・伊賀 | Saika・Fuma・Iga | names.md のクラン |
| 殿 | Lord | 伊賀1 の様（Lord）と同じ扱い。狐白は性別の設定（NINJAMCP #003）に無いので、狐白殿は Kohaku とだけ書き、代名詞も使わない |
| 物見 | lookout | names.md の `Kyoten.Iga4.MonomiNishi.Name`（West Lookout） |
| 尾根口・尾根の砦・東の麓 | Ridge Mouth・Ridge Fort・East Foothill | names.md の `Kyoten.Iga4.*` |
| 火薬蔵 | powder store | names.md の `Kyoten.Iga4.KuraNishi.Name`（West Powder Store） |
| 祝詞の陣 | Norito Camp | names.md の `Kyoten.Iga4.Norito.Name`。台詞の中の祝詞そのものは chanting |
| 鉄砲櫓 | gun tower | names.md の `Kyoten.Iga4.Yagura.Name`（Main Peak Gun Tower） |
| 祭壇・灯 | altar・lamp | names.md の `Kyoten.Iga4.Saidan.Name`（Rain Altar）。灯は開発の訳（glossary.md に足した） |
| 射線 | line of fire・line | 開発の訳 |
| 火縄 | matchcord | 開発の訳（glossary.md に足した） |
| 三段撃ち | three-rank volley | 開発の訳（glossary.md に足した） |
| 本山 | main peak | names.md の Main Peak Gun Tower に合わせた |

## 対訳表

### 開始（3 行）

`SenkyoSerifu.luau` の `Iga4` のきっかけ `Kaishi`。続けて最初の段の目標が出る。

| キー | 話者 | 日本語 | 英訳 | 備考 |
|---|---|---|---|---|
| `Serifu.Iga4Kaishi1` | アトザ | 孫市殿、狐白という者を止めに来た。雑賀の絵巻が狙われている | Lord Magoichi, we came to stop one called Kohaku. The Saika scroll is the target. | 殿は様と同じ Lord（孫市）。絵巻は scroll。狐白の性別は公式の設定に無いので、代名詞を使わない |
| `Serifu.Iga4Kaishi2` | 孫市 | 伊賀を攻めた風魔が、今度は伊賀と組むか | Fuma attacked Iga, and now you side with Iga? | 案の「風魔がそれを言うか。伊賀へ攻め入っておいて、今度は伊賀と組んで雑賀へ来た。信じろというほうが無理だ」（50 字）を、意味を保ってスマホ幅の帯 1 つに収まる 19 字に縮めた（#416 の PM判断 2026-12-09 17:10） |
| `Serifu.Iga4Kaishi3` | 孫市 | 撃て！ 風魔を一人も山へ上げるな | Fire! Not one Fuma sets foot on this mountain! |  |

### 段の行（21 行）

段が済んだ時の行（`Dankai.luau` の段の効果）と、段の始めの久遠・弁天の一言。成功と失敗で分かれる策（物見・陽動・火薬・最後の祈り）は、どちらか一方だけ出る。

| キー | 話者 | 日本語 | 英訳 | 備考 |
|---|---|---|---|---|
| `Serifu.Iga4Issei1` | 孫市 | 狐白の言ったとおりだ。風魔が絵巻を奪いに来た | Just as Kohaku said. Fuma came to steal the scroll. | 本人の文 |
| `Serifu.Iga4Issei2` | 令 | これでは近づけない | We cannot get close like this. | 本人の文 |
| `Serifu.Iga4Issei3` | 岩爺 | 雨を呼ぶ。それまで時を稼げ | I will call the rain. Buy time until then. | 本人の文 |
| `Serifu.Iga4MonomiSeiko` | 餡音 | 物見、ぜんぶ潰したよ！ これで射線が丸見えだね！ | All the lookouts are down! Now we can see every line of fire! | 物見は lookout（names.md の West Lookout） |
| `Serifu.Iga4MonomiShippai` | 岩爺 | 物見を残したか…。祭壇を狙われるぞ | A lookout still stands... They will aim at the altar. | 祭壇は altar（Rain Altar） |
| `Serifu.Iga4Kuon` | 久遠 | やはり風魔が先陣か。狐白殿の読みどおりだ | So Fuma leads the charge. Just as Kohaku foresaw. | 狐白殿の殿は訳に出さない（性別の設定が無いので Lord・Lady を使わない） |
| `Serifu.Iga4YodoSeiko` | アトザ | 尾根口は取った。尾根の鉄砲は風魔が引き受ける！ | The Ridge Mouth is ours. Fuma will take on the ridge guns! | 尾根口は Ridge Mouth |
| `Serifu.Iga4YodoShippai` | アトザ | 尾根を取れなかった…。尾根の鉄砲が祭壇へ向くぞ | We failed to take the ridge... Its guns will turn on the altar. |  |
| `Serifu.Iga4KayakuSeiko` | 咲耶 | 火薬蔵を落とした！ 込め直しが遅くなるはずよ | The powder stores are down! Their reloading should slow. | 火薬蔵は Powder Store |
| `Serifu.Iga4KayakuShippai` | 岩爺 | 火薬が残ったか…。灯を守る時が長うなるぞ | Their powder remains... We must guard the lamps longer. | 灯は lamp |
| `Serifu.Iga4Tomoshibi` | 岩爺 | 四方に灯を点す。灯が点りきるまで、守ってくれ | I will light the four lamps. Guard them until they are lit. |  |
| `Serifu.Iga4Inori` | 岩爺 | 灯は点った。祈りの間、孫市がわしを狙う。射線に入って受けてくれ！ | The lamps are lit. Magoichi will aim at me as I pray. Step into the line and take the shot! | 射線は line（line of fire） |
| `Serifu.Iga4Inori2` | 岩爺 | 天よ、雨を…！ | Heaven, send rain...! |  |
| `Serifu.Iga4AmagoiSeiko` | 岩爺 | 来たぞ、雨じゃ！ 火縄はもう使えん！ | Here it comes, rain! Their matchcords are useless now! | 火縄は matchcord |
| `Serifu.Iga4AmagoiShippai1` | 孫市 | 雑賀の鉄砲、三段撃ち！ | Saika guns, three-rank volley! | 本人の文。三段撃ちは three-rank volley |
| `Serifu.Iga4AmagoiShippai2` | 令 | 雨は来ない…。このまま押し通るしかない！ | No rain is coming... We must push through as we are! |  |
| `Serifu.Iga4Uchu1` | 孫市 | 柵は捨てよ。山へ退け！ 尾根と麓で迎え撃つ | Abandon the fences. Fall back to the mountain! We meet them at the ridge and foothill. |  |
| `Serifu.Iga4Uchu2` | 令 | 柵を抜けたわ！ 尾根の砦と東の麓を落とせば、本山へ登れる | We are through the fences! Take the Ridge Fort and East Foothill, and we can climb the main peak. | Ridge Fort・East Foothill は names.md |
| `Serifu.Iga4Yamazeme` | 餡音 | 木戸が開いたよ！ 鉄砲櫓と祝詞の陣まで、一気に登っちゃお！ | The gate's open! Let's race up to the gun tower and Norito Camp! | 祝詞の陣は Norito Camp |
| `Serifu.Iga4BentenKohaku` | 弁天 | 狐白殿の陣は、なぜ動かぬ | Why does Kohaku's camp not move? |  |
| `Serifu.Iga4Benten` | 令 | 祝詞が止んだわ！ 雑賀の鉄砲が鈍るはずよ | The chanting has stopped! The Saika guns should slow. | 祝詞は chanting |

### 何度も出る行（3 行）

物語の行でないので、後ろに 3 本以上待っていると 4 秒で送られる。

| キー | 話者 | 日本語 | 英訳 | 備考 |
|---|---|---|---|---|
| `Serifu.Iga4KohakuSoguu` | 狐白 | …まだその時ではない。 | ...It is not time yet. | 狐白の型どおり ... で始めて短く |
| `Serifu.Iga4NoroiKugi` | 瀬織 | 踏んだね。その足、呪いの釘が縫い止めるよ | You stepped on it. The cursed nail pins that foot down. |  |
| `Serifu.TobidoguHinawa` | 鉄砲頭 | 火縄が…！ ええい、刀を抜け！ | Our matchcords...! Blast it, draw swords! | 伊賀4 の鉄砲頭のどれでも |

### 9 段・追撃・10 段（8 行。#415）

8 段が済んだ時の狐白の一言（`Dankai.luau` の強敵の行 `taoseru`）と、9 段・追撃が済んだ時の行（段の効果 `Serifu`）、追撃が済んで孫市が倒せるようになった時の 2 行（孫市の強敵の行 `taoseru`）。

| キー | 話者 | 日本語 | 英訳 | 備考 |
|---|---|---|---|---|
| `Serifu.Iga4KohakuTaoseru` | 狐白 | …そろそろ、か。 | ...So, it is time. | 8 段が済んだ時（狐白が陣を離れる）。強敵の行の taoseru |
| `Serifu.Iga4Dan9Fukusho` | 孫市 | 副将がやっと来たか | So my second in command finally comes. | 8 段が済んだ時（#415 の本文の文） |
| `Serifu.Iga4Dan9Kuru` | ハヤテ | 狐白が来るぞ。構えろ！ | Kohaku is coming. Be ready! | 8 段が済んだ時 |
| `Serifu.Iga4Dan9Magoichi` | 孫市 | 狐白、何をしている。…あの流言もお前か | Kohaku, what are you doing? ...Was that rumor yours as well? | 9 段が済んだ時（#415 の本文の文）。流言は rumor |
| `Serifu.Iga4Dan9Ubau` | 狐白 | …雑賀の絵巻、もらった。 | ...The Saika scroll. Mine. | 9 段が済んだ時（絵巻蔵が落ちる） |
| `Serifu.Iga4TsuigekiSakuya` | 咲耶 | …狐白？ | ...Kohaku? | 追撃が済んだ時（狐白が消える。#415 の本文の文） |
| `Serifu.Iga4Dan10Kessen` | 孫市 | 乗せられたのはこちらか。だが、ここで引けば雑賀の名が立たん | So we were the ones deceived. But if I pull back now, the Saika name falls. | 追撃が済んだ時（孫市が倒せるようになる。強敵の行の taoseru。#415 の本文の文） |
| `Serifu.Iga4Dan10Atoza` | アトザ | ならば受けて立つ。雑賀の総大将、孫市！ | Then I accept. Face me, Magoichi, commander of Saika! | 追撃が済んだ時（孫市の後） |

### 勝利の会話・勝った後のシーン・エンディング（8 行。#415）

勝利の会話（`Stages.luau` の `kachiKaiwa`。決着の演出の中で戦闘画面のまま）、勝った後のシーン（`victory`）、エンディング（勝った後のシーンの `tsugi`）。キーはシーンの行の形（シーン ID.台本の ID）。

| キー | 話者 | 日本語 | 英訳 | 備考 |
|---|---|---|---|---|
| `Serifu.Iga4KachiKaiwa.K01` | 孫市 | 絵巻を取り返すまで、鉄砲を貸す | Until the scroll is recovered, our guns are yours. | 勝利の会話（決着の演出の中。#415 の本文の文） |
| `Serifu.Iga4Kachi.K01` | 孫市 | 風魔が攻めてくる、というのは狐白の流言だったか | So 'Fuma is coming to attack' was Kohaku's rumor. | 勝った後のシーン |
| `Serifu.Iga4Kachi.K02` | アトザ | 我らは狐白を止めに来ただけだ | We came only to stop Kohaku. | 勝った後のシーン |
| `Serifu.Iga4Kachi.K03` | 令 | 結…？ 結がいない！ | Yui...? Yui is gone! | 勝った後のシーン（祭壇へ戻る） |
| `Serifu.Iga4Kachi.K04` | 岩爺 | 狐白め…結を、伊賀の絵巻ごと連れ去ったか | Kohaku... took Yui, and the Iga scroll with her. | 勝った後のシーン。her は結 |
| `Serifu.Iga4Kachi.K05` | アトザ | 連合を雑賀へ呼べば、結も付いてくる。…初めから、それが狙いか | Lure the alliance to Saika, and Yui follows. ...That was the aim from the start. | 勝った後のシーン |
| `Serifu.Iga4Ending.N01` | 狐白 | …風魔、甲賀、雑賀、伊賀。四つ、そろった。 | ...Fuma, Koga, Saika, Iga. All four, gathered. | エンディング |
| `Serifu.Iga4Ending.N02` | 岩爺 | 結… | Yui... | エンディング（#415 の本文の文）。この後に暗転 |

### 窮地（12 行。#462）

2 段の伏せ鉄砲（餡音・咲耶・紫苑）と 3 段の久遠の伏兵（アトザ・アウン・カルマ）の窮地（#407）。罠にかかった時の不覚の台詞と、救われた時のお礼。お礼の 5 行（咲耶のほか）は伊賀3 の窮地と同じ行で、伊賀3 の台詞（#421）では足し直さない。目標の文「{name}を救え！」（`Mokuhyo.Kyuchi`）は画面の文字で、[hud.md](hud.md) の「窮地の知らせと目標（伊賀3）」にある。

| キー | 話者 | 日本語 | 英訳 | 備考 |
|---|---|---|---|---|
| `Serifu.KyuchiFukakuFuseTeppoAnne` | 餡音 | わわっ、草むらから鉄砲！？ ふ、不覚…撃たれっぱなしだよ！ | Whoa, guns in the grass!? M-my bad... they keep shooting! | 2 段の伏せ鉄砲・西（予兆に入った時）。不覚は軽口の my bad |
| `Serifu.KyuchiFukakuFuseTeppoSakuya` | 咲耶 | 伏せ鉄砲…！ 不覚、囲まれて撃たれている | Hidden guns...! Careless. Surrounded and under fire. | 2 段の伏せ鉄砲・東。伏せ鉄砲は hidden guns |
| `Serifu.KyuchiFukakuFuseTeppoShion` | 紫苑 | ひっ…鉄砲が、沢の陰から…！ ふ、不覚です…！ | Eek... guns, from behind the stream...! H-how careless...! | 2 段の伏せ鉄砲・東（咲耶より先に紫苑が入った時） |
| `Serifu.KyuchiFukakuFukuheiAtoza` | アトザ | ちっ…不覚。久遠の伏兵か、囲まれた | Tch... careless. Kuon's ambush. I am surrounded. | 3 段の久遠の伏兵。伏兵は Ambush（glossary.md） |
| `Serifu.KyuchiFukakuFukuheiAun` | アウン | くそっ、伏兵だと！？ 尾根の下に潜んでやがったか！ | Damn, an ambush!? They were lurking below the ridge! | 3 段の久遠の伏兵 |
| `Serifu.KyuchiFukakuFukuheiKarma` | カルマ | …伏兵か。不覚だ、陽動を読まれていたな | ...An ambush. Careless of me. They read our feint. | 3 段の久遠の伏兵。陽動は feint |
| `Serifu.KyuchiOreiAnne` | 餡音 | ありがとー！ お礼に団子、半分あげるね！ | Thank youuu! Here, half my dumplings for you! | 救われた時（伊賀3 と同じ行） |
| `Serifu.KyuchiOreiSakuya` | 咲耶 | 助かったわ。…鉄砲の伏せ勢、覚えておく | You saved me. ...I will remember those hidden guns. | 救われた時 |
| `Serifu.KyuchiOreiShion` | 紫苑 | あ、ありがとうございます…！ もう、だめかと思いました… | Th-thank you so much...! I thought it was the end... | 救われた時（伊賀3 と同じ行） |
| `Serifu.KyuchiOreiAtoza` | アトザ | …すまん、助かった。この借りは戦で返す | ...Forgive me. You saved me. I will repay this in battle. | 救われた時（伊賀3 と同じ行） |
| `Serifu.KyuchiOreiAun` | アウン | ちっ、手間をかけたな。助かったぜ！ | Tch, sorry for the trouble. Thanks, you saved me! | 救われた時（伊賀3 と同じ行） |
| `Serifu.KyuchiOreiKarma` | カルマ | 糸は見えていた。切れなかっただけだ。…礼を言う | I saw the threads. I just could not cut them. ...Thank you. | 救われた時（伊賀3 と同じ行。糸は伊賀3 の奥曲輪の罠の文のまま訳した） |

## 長さ

- 英語が 60 字を超える行（スマホ幅で 2 つに分かれる見込み。日本語も同じく分かれる見込み）: `Iga4Kaishi1`（81 字）・`Iga4MonomiSeiko`（61 字）・`Iga4YodoShippai`（63 字）・`Iga4Inori`（91 字）・`Iga4Uchu1`（86 字）・`Iga4Uchu2`（97 字）・`Iga4Yamazeme`（64 字）
- 字数の見積もりと実画面の幅は、Studio とスマホ実機で確かめていない

## 残したこと

- 段の目標の 10 行（`DankaiIga4Chakujin` など）の英訳は #416 で `MojiHyoHud.luau` に入れた（[hud.md](hud.md) の「段階の目標（伊賀4）」）。拠点の名前は前から `MojiHyoNames.luau` にある
- 雑賀の敵将と鉄砲頭の一時退避と最終離脱の組（雑賀の口調の行）はまだ無い。今は既定の組の行を言う
- Studio・スマホ実機・複数人では確かめていない
