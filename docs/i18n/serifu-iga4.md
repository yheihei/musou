# 伊賀第4ステージの台詞の対訳表

伊賀第4ステージ「雑賀の山の決戦」（`Iga4`）で出る台詞の英訳（1〜8 段は #416、9 段の裏切りから後は #415、窮地は #462）。
ここで足したのは 102 行（開始は #416 の PM判断 2026-12-09 17:10 で 6 行から 3 行にした。一時退避と最終離脱の 35 行は #484、雑賀の将 5 人の出会いの一言は #502、呪いの釘に掛かった風魔の将の一言は #511）。アウン・狐白・名の無い上忍の組の一時退避と最終離脱と、討ち取りは伊賀1・2 と同じ行で、[serifu-iga1.md](serifu-iga1.md)・[serifu-iga2.md](serifu-iga2.md) にある。
原稿は [`docs/map/iga-4.md`](../map/iga-4.md) の「台詞」で、日本語の文は `Serifu.luau` の表と 1 文字も変えていない。
英訳は開発の訳で、本人の確認は受けていない。仕組みは伊賀1（#393）のままで、足したのは表の行だけ。

## 直すとき

- 英訳の正は `src/shared/MojiHyoSerifu.luau` の行の 3 つ目（`{ キー, 日本語, 英語 }`）。画面はこの表から引く
- 直すのは 2 か所: `MojiHyoSerifu.luau` の行と、下の表の同じ行。食い違うと `MojiHyoSerifu.spec.luau` が落ちる
- 英語は印字できる ASCII だけで書く（三点リーダーは `...`）。波かっこと縦棒は書かない。台詞の中の引用は `'` で囲む
- 日本語の文は `Serifu.luau` が元。表の日本語は写しで、違えば同じ spec が落ちる
- 行を足す時は `MojiHyoSerifu.spec.luau` の `IGA4`（一時退避と最終離脱のほかの 59 行）・行数・`TAIYAKU` の `kazu`（94）を一緒に直す

## 出る場面

| 場面 | 行数 | 出し方 |
|---|---|---|
| 開始 | 3 | `SenkyoSerifu.luau` の `Iga4` のきっかけ `Kaishi`。対面（アトザ・孫市）→ 孫市の「撃て！」 |
| 段の済んだ時 | 23 | `Dankai.luau` の `Iga4` の段の効果 `Serifu`。策の成功と失敗で分かれる行は、どちらか一方だけ出る。物見を残した回の孫市の 1 行（#491）は 4 段が済んだ時 |
| 段の始め | 2 | `SenkyoSerifu.luau` の `Iga4` のきっかけ `Dankai`。3 段の始め（2 段が済んだ時）に久遠、6 段の始め（最後の祈りが済んで柵が開いた時。#501）に弁天 |
| 雑賀の将との出会い（#502） | 5 | `SenkyoSerifu.luau` の `Iga4` のきっかけ `Soguu`。久遠・弁天・瀬織・イチヤ・凪紗に初めて近づいた時（`SoguuKyori` 以内）に 1 出撃 1 回 |
| 9 段・追撃・10 段（#415） | 9 | 8 段が済んだ時の狐白の一言と、9 段・追撃が済んだ時の行（`Dankai.luau` の段の効果 `Serifu`）、追撃が済んだ時の孫市とアトザ（孫市の強敵の行の `taoseru`） |
| 勝利の会話・勝った後・エンディング（#415） | 8 | `EventScenes.luau` の `Iga4KachiKaiwa`（決着の演出の中）・`Iga4Kachi`（勝った後のシーン）・`Iga4Ending`（続けて流すエンディング。最後に暗転） |
| 一時退避と最終離脱（#484） | 35 | `TaihiSerifu.luau` のステージの組 `Iga4`（味方の将 8 人）と人物の組 `Kuon`。アウンは伊賀1 の組の行 |
| 窮地（#462） | 12 | `Dankai.luau` の `Iga4` の `kyuchi` の 5 行。罠にかかった将の不覚の台詞（`Kyuchi.luau` の `FUKAKU`）と、救われた時のお礼（`OREI`） |
| 何度も出る行 | 6 | 狐白に近づいた時（遭遇の繰り返しの行）、呪いの釘にかかった時（罠の行の呪い）、呪いの釘が味方の風魔の将に掛かった時の本人（`Wana.luau` の `NOROI_HITOKOTO`。罠でも瀬織の型でも、1 出撃に将ごと 1 回。#511）、雨で撃てなくなった鉄砲頭（飛び道具の種類の行の `AmeSerifu`） |

- 開始と敗北の会話のシーンは無い。開始は戦闘中の台詞の枠で流す。勝った時は勝利の会話と、勝った後のシーン・エンディング（#415）
- 段の目標の文（`DankaiIga4*` の 10 行と 9 段から後の 3 行）は、台詞の枠でなく上の目標の行と知らせに出る画面の文字で、この表には入れていない（英訳は `MojiHyoHud.luau`、対訳は [hud.md](hud.md) の「段階の目標（伊賀4）」）

## 口調

| 話者 | 英語の書き方 |
|---|---|
| ハヤテ（Hayate） | 伊賀1・2 と同じ。落ち着いた命令と断定 |
| アトザ（Atoza） | 伊賀1・2 と同じ。首領の重さ、短縮形なしの短い言い切り。孫市殿は Lord Magoichi |
| 孫市（Magoichi） | 雑賀の総大将。ヤンキーの口調（〜じゃねえ・〜やがる・てめえ・オラァ・上等じゃねえか）。英語は荒い俗語、短縮形あり（punks・'em・what the hell）。#509 |
| 岩爺（Ganzi） | 正気に戻った老人。わし・じゃの重さを I will・must の固さで出す |
| 令（Rei） | 伊賀2 と同じ。落ち着いた言い方、短縮形は少なめ |
| 餡音（Anne） | 伊賀2 と同じ軽口。短縮形を使う（gate's・Let's） |
| 咲耶（Sakuya） | 正気に戻った。天真爛漫で明るい、くだけた言い方（だよ・ね・〜ちゃった）。英語も短縮形を使う |
| 久遠（Kuon） | 雑賀の将。ロリババア。言い回しは老女（のじゃ・おる・わし。一人称は公式 #033 の「わし」）、調子は若い娘。英語は古風で若々しく（I shall・whelp・Heh heh）。狐白殿は Kohaku（殿は訳に出さない） |
| 弁天（Benten） | 雑賀の将。妙齢の花魁。〜かい？・〜だよ・〜おいき、一人称はあたし。余裕のある柔らかい言い方。英語は Well now・dear などのくだけた大人の言い方。狐白殿は Kohaku（殿は訳に出さない） |
| 狐白（Kohaku） | 伊賀2 と同じ。日本語が「…」で始まる行は `...` で始め、短く冷たく |
| 瀬織（Seori） | 雑賀の将。オタクで陰キャの女の子。吃る・「ふひっ」・ネットの言い回し（リアルの）。英語は Eek・heh-heh・言いよどみ |
| イチヤ（Ichiya） | 雑賀の将。すごく気のいい兄ちゃん。自分を「イチヤさん」と呼ぶ（「イチヤ様」は使わない）。英語は短縮形の多い気さくな言い方。#509 |
| 凪紗（Nagisa） | 雑賀の将。厨二病。我・闇・影・〜がいい。英語は芝居がかった大げさな言い方（Behold・born of darkness） |

## 用語

| 日本語 | 英語 | 根拠 |
|---|---|---|
| 絵巻 | scroll | glossary.md（決定 PM 2026-12-08） |
| 雑賀・風魔・伊賀 | Saika・Fuma・Iga | names.md のクラン |
| 殿 | Lord | 伊賀1 の様（Lord）と同じ扱い。狐白は性別の設定（NINJAMCP #003）に無いので、狐白殿は Kohaku とだけ書き、代名詞も使わない |
| 物見 | lookout | names.md の `Kyoten.Iga4.MonomiNishi.Name`（West Lookout） |
| 尾根口・尾根の砦・東の麓 | Ridge Mouth・Ridge Fort・East Foothill | names.md の `Kyoten.Iga4.*` |
| 火薬蔵 | powder store | names.md の `Kyoten.Iga4.KuraNishi.Name`（West Powder Store） |
| 祝詞 | chanting | 弁天の祝詞（台詞の中の祝詞そのもの）。拠点の祝詞の陣（Norito Camp）は #501 でなくした |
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
| `Serifu.Iga4Kaishi2` | 孫市 | 今度は伊賀とツルんで雑賀にカチコミかよ。ナメんじゃねえぞ。 | Now you're teaming up with Iga to raid Saika? Don't mess with me. | #509（口調の直し）。伊賀4 のセリフ一覧 Doc のコメント 2026-12-10）。前は案を 19 字に縮めた「伊賀を攻めた風魔が、今度は伊賀と組むか」。帯に収まらなければ台詞の枠が「。」で分けて順に出す（`KaiwaBunkatsu`） |
| `Serifu.Iga4Kaishi3` | 孫市 | 撃てオラァ！ 風魔なんざ一人も山に上げんじゃねえ！ | Open fire! Don't let a single Fuma punk up this mountain! | #509（口調の直し） |

### 段の行（25 行）

段が済んだ時の行（`Dankai.luau` の段の効果）と、段の始めの久遠・弁天の一言。成功と失敗で分かれる策（物見・陽動・火薬・最後の祈り）は、どちらか一方だけ出る。

| キー | 話者 | 日本語 | 英訳 | 備考 |
|---|---|---|---|---|
| `Serifu.Iga4Issei1` | 孫市 | 狐白の言ったとおりじゃねえか。風魔のヤロー、絵巻パクりに来やがった | Just like Kohaku said. Those Fuma punks came to swipe the scroll. | #509（口調の直し） |
| `Serifu.Iga4Issei2` | 令 | 種子島の弾幕がすごいわ。城に近づくのは無理ね。 | That matchlock barrage is fierce. No way we can get near the castle. | #509（城に）。種子島は matchlock |
| `Serifu.Iga4Issei3` | 岩爺 | 火縄は雨で無効化する。雨を呼ぶまで祭壇をまもってくれい。 | Rain will silence their matchlocks. Guard the altar until I call it down. | 本人の文（#484 で直した） |
| `Serifu.Iga4MonomiMikaeri` | 餡音 | 物見があると祭壇で何やってるかバレバレだね。よーし、物見をこわしちゃえ！ | With those lookouts up, they can see everything we do at the altar. Okay, let's smash them! | 物見の段の始め（1 段が済んだ時の孫市の行の直後、令の前）。見返りの行 `Dankai.Iga4Monomi.Mikaeri` と同じ中身（#477） |
| `Serifu.Iga4YodoMikaeri` | アトザ | 尾根口を取れば、尾根の鉄砲は風魔が引き受ける。祭壇へは行かせん | Take the Ridge Mouth and Fuma will hold the ridge guns. They won't reach the altar. | 陽動の段の始め（2 段が済んだ時。成否の行の直後、久遠の前）。`Dankai.Iga4Yodo.Mikaeri` と同じ中身（#477） |
| `Serifu.Iga4KayakuMikaeri` | 咲耶 | 火薬蔵を落とせば、鉄砲の込め直しが遅くなるはずだよ！ | Take the powder stores and their reloading should slow down! | 火薬の段の始め（3 段が済んだ時。成否の行の直後）。`Dankai.Iga4Kayaku.Mikaeri` と同じ中身（#477） |
| `Serifu.Iga4MonomiSeiko` | 餡音 | 物見、ぜんぶこわしたよ！ これで祭壇で何してるか、もうバレないね！ | All the lookouts are smashed! Now they can't see what we're up to at the altar! | 物見は lookout（names.md の West Lookout）。#491 で物見の意味を「祭壇の雨乞いを見張る物見」に替えた |
| `Serifu.Iga4MonomiShippai` | 岩爺 | 物見が残ったか…。これでは雨乞いがバレバレじゃ。祭壇へ兵が来るぞ | A lookout still stands... They'll see the ritual plain as day. Men will come for the altar. | 祭壇は altar（Rain Altar）。雨乞いは ritual（#491） |
| `Serifu.Iga4FuseKuru` | 孫市 | 物見から知らせだ。祭壇で雨乞いだぁ？ 上等じゃねえか、鉄砲回せ！ | Word from the lookouts. A rain dance at the altar? Bring it on. Send the guns! | #509（口調の直し）。物見を残した回だけ。4 段が済んで伏せ鉄砲が祭壇へ送られた 3 秒後（#491） |
| `Serifu.Iga4Kuon` | 久遠 | ふふん、やはり風魔が先陣か。狐白殿の読みどおりなのじゃ！ | Heh heh, so Fuma leads the charge! Just as Kohaku foretold, it is! | ロリババアの口調（#484）。狐白殿の殿は訳に出さない（性別の設定が無いので Lord・Lady を使わない） |
| `Serifu.Iga4YodoSeiko` | アトザ | 尾根口は取った。尾根の鉄砲は風魔が引き受ける！ | The Ridge Mouth is ours. Fuma will take on the ridge guns! | 尾根口は Ridge Mouth |
| `Serifu.Iga4YodoShippai` | アトザ | 尾根を取れなかった…。尾根の鉄砲が祭壇へ向くぞ | We failed to take the ridge... Its guns will turn on the altar. |  |
| `Serifu.Iga4KayakuSeiko` | 咲耶 | 火薬蔵、落としたよ！ これで鉄砲の込め直し、遅くなるはず！ | Powder stores down! Their reloading should slow now! | 火薬蔵は Powder Store。天真爛漫な言い方（#484） |
| `Serifu.Iga4KayakuShippai` | 岩爺 | 火薬が残ったか…。灯を守る時が長うなるぞ | Their powder remains... We must guard the lamps longer. | 灯は lamp |
| `Serifu.Iga4Tomoshibi` | 岩爺 | 四方に灯を点す。灯が点りきるまで、守ってくれ | I will light the four lamps. Guard them until they are lit. |  |
| `Serifu.Iga4Inori` | 岩爺 | 灯が点れば、もう隠せん。雑賀の鉄砲がわしを狙ってくるぞ。二分守り抜くか、寄せ手の将を討ち尽くしてくれい！ | With the lamps lit, we can't hide it now. Saika's guns will come for me. Hold two minutes, or fell all their captains! | #505 で孫市の狙撃から、イチヤが率いる鉄砲隊から 2 分守る文へ。頭の一言は #491。寄せ手の将を倒し切っても済むようにしたので、2026-12-28 に文を替えた |
| `Serifu.Iga4IchiyaInori` | イチヤ | おーい、じいちゃん！ 悪いね、雨はちょっと勘弁な。イチヤさんの鉄砲隊、狙ってこー！ | Hey there, gramps! Sorry, no rain today, okay? Ichiya's gunners, take aim! | #509（口調の直し）。#505。最後の祈りの始めの 4 秒後。話者は祭壇へ来るイチヤ（`KariIchiyaInori`。名前は `Character.KariIchiyaInori.Name`） |
| `Serifu.Iga4Inori2` | 岩爺 | 天よ、雨を…！ | Heaven, send rain...! |  |
| `Serifu.Iga4AmagoiSeiko` | 岩爺 | 来たぞ、雨じゃ！ 火縄はもう使えん！ | Here it comes, rain! Their matchcords are useless now! | 火縄は matchcord |
| `Serifu.Iga4AmagoiShippai1` | 孫市 | 雨乞いなんざ止めてやったぜ。雑賀の鉄砲、三段撃ちだオラァ！ | Your little rain dance is busted. Saika guns, three-rank volley! Let 'em have it! | #509（口調の直し）。三段撃ちは three-rank volley |
| `Serifu.Iga4AmagoiShippai2` | 令 | 雨は来ない…。このまま押し通るしかない！ | No rain is coming... We must push through as we are! |  |
| `Serifu.Iga4BentenKohaku` | 弁天 | 狐白殿の陣は、なんで動かないのかねぇ | Now why won't Kohaku's camp move, I wonder? | 花魁の口調に直した（#502）。#501 で 6 段の始め（最後の祈りが済んで柵が開いた時）へ移した |
| `Serifu.Iga4Benten` | 令 | 祝詞が止んだわ！ 雑賀の鉄砲が鈍るはずよ | The chanting has stopped! The Saika guns should slow. | 祝詞は chanting。雨乞いに失敗した回だけ出る（#648） |
| `Serifu.Iga4Uchu1` | 孫市 | 柵なんざくれてやる。山まで退け！ 尾根と麓でシメてやる | Forget the fences. Fall back to the mountain! We'll crush 'em at the ridge and foothill. | #509（口調の直し） |
| `Serifu.Iga4Uchu2` | 令 | 柵を抜けたわ！ 尾根の砦と東の麓を落とせば、本山へ登れる | We are through the fences! Take the Ridge Fort and East Foothill, and we can climb the main peak. | Ridge Fort・East Foothill は names.md |
| `Serifu.Iga4Yamazeme` | 餡音 | 木戸が開いたよ！ 鉄砲櫓まで、一気に登っちゃお！ | The gate's open! Let's race up to the gun tower! | #501 で祝詞の陣をなくし、鉄砲櫓だけにした |

### 雑賀の将との出会い（5 行。#502）

`SenkyoSerifu.luau` の `Iga4` のきっかけ `Soguu`（`jonin` は将の ID）。初めて近づいた時に 1 出撃 1 回の物語の行。話者の顔は `KaoGraphic.luau` の公式原画。

| キー | 話者 | 日本語 | 英訳 | 備考 |
|---|---|---|---|---|
| `Serifu.Iga4KuonSoguu` | 久遠 | ふふん、来おったな小童！ わしの猫の目には、おぬしの負けが見えておるのじゃ！ | Heh heh, here comes the whelp! My cat's eyes already see your defeat, they do! | 一人称は公式 #033 の「わし」（案は「わらわ」）。猫の目は忍術「猫の目の選択」 |
| `Serifu.Iga4BentenSoguu` | 弁天 | おや、伊賀のお客さんかい？ この柵を越えたきゃ、あたしの三味線を一曲聴いておいき | Well now, guests from Iga, are we? If you want past this fence, stay and hear a song on my shamisen first. | 武器の三味線（公式 #023） |
| `Serifu.Iga4SeoriSoguu` | 瀬織 | ひっ…リアルの伊賀忍者…。こ、こっち来ないで…。来たら、釘、打つから…ふひっ | Eek... real Iga ninja... D-don't come over here... If you do, I'm driving in the nail... heh-heh. | 釘は忍術「丑の刻参り」（公式 #032） |
| `Serifu.Iga4IchiyaSoguu` | イチヤ | よっ、伊賀のみんな！ 伝令のイチヤさんだよ。筆一本で相手するけど、恨みっこなしな！ | Hey there, Iga folks! Ichiya the messenger here. Just one brush from me, but no hard feelings, yeah? | #509（口調の直し）。伝令と筆（公式 #025） |
| `Serifu.Iga4NagisaSoguu` | 凪紗 | …ふっ、我が影に気づいたか。闇より出でし影分身、その目に焼き付けるがいい…！ | ...Heh. So you've noticed my shadow. Behold the doubles born of darkness, and burn them into your eyes...! | 影分身（公式 #008） |

### 何度も出る行（6 行）

物語の行でないので、後ろに 3 本以上待っていると 4 秒で送られる。

| キー | 話者 | 日本語 | 英訳 | 備考 |
|---|---|---|---|---|
| `Serifu.Iga4KohakuSoguu` | 狐白 | …まだその時ではない。 | ...It is not time yet. | 狐白の型どおり ... で始めて短く |
| `Serifu.Iga4NoroiKugi` | 瀬織 | ふひっ…踏んだ。その足、もう動かないよ。呪いの釘、だから… | Heh-heh... you stepped on it. That foot isn't moving now. Cursed nail, y'know... | オタクで陰キャの口調に直した（#502） |
| `Serifu.Iga4NoroiAtoza` | アトザ | くっ…足が重い。呪いか | Ngh... my legs are heavy. A curse? | #511。短縮形なし |
| `Serifu.Iga4NoroiAun` | アウン | なんだ、足が動かねえ！？ くそっ、呪いかよ！ | What!? My legs won't move! Damn it, a curse! | #511。伊賀1 と同じ荒い言い方 |
| `Serifu.Iga4NoroiKarma` | カルマ | …足が鈍い。呪いの類か、厄介だな | ...My legs are sluggish. Some kind of curse. Troublesome. | #511。伊賀1 と同じ静かな言い方 |
| `Serifu.TobidoguHinawa` | 鉄砲頭 | 火縄が…！ ええい、刀を抜け！ | Our matchcords...! Blast it, draw swords! | 伊賀4 の鉄砲頭のどれでも |

### 9 段・追撃・10 段（8 行。#415）

8 段が済んだ時の狐白の一言（`Dankai.luau` の強敵の行 `taoseru`）と、9 段・追撃が済んだ時の行（段の効果 `Serifu`）、追撃が済んで孫市が倒せるようになった時の 2 行（孫市の強敵の行 `taoseru`）。

| キー | 話者 | 日本語 | 英訳 | 備考 |
|---|---|---|---|---|
| `Serifu.Iga4KohakuTaoseru` | 狐白 | …そろそろ、か。 | ...So, it is time. | 8 段が済んだ時（狐白が陣を離れる）。強敵の行の taoseru |
| `Serifu.Iga4KohakuKieta` | 令 | えっ、狐白が陣から消えたわ！ どこへ行ったの？ | Wait, Kohaku's gone from the camp! Where to? | 8 段が済んだ時（狐白の一言の 2 秒後）。英訳で狐白に代名詞を使わない。#512 |
| `Serifu.Iga4Dan9Fukusho` | 孫市 | おう狐白、副将さんがやっと本陣に来やがったか | Well, Kohaku. My second in command finally shows up at HQ. | #509（口調の直し）。8 段が済んだ時（#415 の本文の文） |
| `Serifu.Iga4Dan9Kuru` | ハヤテ | 狐白が来るぞ。構えろ！ | Kohaku is coming. Be ready! | 8 段が済んだ時 |
| `Serifu.Iga4Dan9Ubau` | 狐白 | …雑賀の絵巻、もらった。 | ...The Saika scroll. Mine. | 9 段が済んだ時（先に。#513）（絵巻蔵が落ちる） |
| `Serifu.Iga4Dan9Magoichi` | 孫市 | 狐白、てめえ何してやがる。…あの流言もてめえの仕業か | Kohaku, what the hell are you doing? ...Was that rumor your doing too? | #509（口調の直し）。9 段が済んだ時（#415 の本文の文）。流言は rumor |
| `Serifu.Iga4TsuigekiSakuya` | 咲耶 | …狐白？ | ...Kohaku? | 追撃が済んだ時（狐白が消える。#415 の本文の文） |
| `Serifu.Iga4Dan10Kessen` | 孫市 | ハメられたのはこっちかよ。だがな、ここで引いたら雑賀の名がすたるんだよ | So we're the ones who got played. But if I back down now, the Saika name's done for. | #509（口調の直し）。追撃が済んだ時（孫市が倒せるようになる。強敵の行の taoseru。#415 の本文の文） |
| `Serifu.Iga4Dan10Atoza` | アトザ | ならば受けて立つ。雑賀の総大将、孫市！ | Then I accept. Face me, Magoichi, commander of Saika! | 追撃が済んだ時（孫市の後） |

### 勝利の会話・勝った後のシーン・エンディング（8 行。#415）

勝利の会話（`Stages.luau` の `kachiKaiwa`。決着の演出の中で戦闘画面のまま）、勝った後のシーン（`victory`）、エンディング（勝った後のシーンの `tsugi`）。キーはシーンの行の形（シーン ID.台本の ID）。

| キー | 話者 | 日本語 | 英訳 | 備考 |
|---|---|---|---|---|
| `Serifu.Iga4KachiKaiwa.K01` | 孫市 | …どうやら、てめえらの言うことがホントだったみてえだな | ...Looks like you lot were telling the truth after all. | 勝利の会話（決着の演出の中）。#514 |
| `Serifu.Iga4KachiKaiwa.K02` | 孫市 | …チッ、絵巻取り返すまでだ。鉄砲、貸してやるよ | ...Tch. Just till the scroll's back. Our guns are yours. | 勝利の会話（K01 の後）。#509 |
| `Serifu.Iga4Kachi.K01` | 孫市 | 風魔が攻めてくるってのは、狐白のガセだったのかよ | So 'Fuma's coming to attack' was just Kohaku's lie? | #509（口調の直し）。勝った後のシーン |
| `Serifu.Iga4Kachi.K02` | アトザ | そうだ。我らも狐白…いや、狐白に扮した何者かに絵巻を奪われたのだ | Yes. We too were robbed of our scroll by Kohaku... no, by someone disguised as Kohaku. | 勝った後のシーン |
| `Serifu.Iga4Kachi.K03` | 令 | 結…？ 結がいないわ！ | Yui...? Yui is gone! | 勝った後のシーン（祭壇へ戻る） |
| `Serifu.Iga4Kachi.K04` | 岩爺 | 狐白め…結を、伊賀の絵巻ごと連れ去ったか | Kohaku... took Yui, and the Iga scroll with her. | 勝った後のシーン。her は結 |
| `Serifu.Iga4Kachi.K05` | アトザ | 連合を雑賀へ呼べば、絵巻を持った結も付いてくる。…初めから、それが狙いか | Lure the alliance to Saika, and Yui follows with the scroll. ...That was the aim from the start. | 勝った後のシーン |
| `Serifu.Iga4Ending.N01` | 狐白 | …風魔、甲賀、雑賀、伊賀。四つの絵巻がそろった。これで滅びの術を使うことができる | ...Fuma, Koga, Saika, Iga. All four scrolls, gathered. Now the jutsu of ruin is ours to use. | エンディング |
| `Serifu.Iga4Ending.N02` | 狐白 | これで根の国の天下というわけだ… | The realm now belongs to Ne-no-Kuni... | エンディング |
| `Serifu.Iga4Ending.N03` | 岩爺 | 結…狐白… | Yui... Kohaku... | エンディング（#415 の本文の文）。この後に暗転 |

### 窮地（12 行。#462）

2 段の伏せ鉄砲（餡音・咲耶・紫苑）と 3 段の久遠の伏兵（アトザ・アウン・カルマ）の窮地（#407）。罠にかかった時の不覚の台詞と、救われた時のお礼。お礼の 5 行（咲耶のほか）は伊賀3 の窮地と同じ行で、伊賀3 の台詞（#421）では足し直さない。目標の文「{name}を救え！」（`Mokuhyo.Kyuchi`）は画面の文字で、[hud.md](hud.md) の「窮地の知らせと目標（伊賀3）」にある。

| キー | 話者 | 日本語 | 英訳 | 備考 |
|---|---|---|---|---|
| `Serifu.KyuchiFukakuFuseTeppoAnne` | 餡音 | わわっ、草むらから鉄砲！？ ふ、不覚…撃たれっぱなしだよ！ | Whoa, guns in the grass!? M-my bad... they keep shooting! | 2 段の伏せ鉄砲・西（予兆に入った時）。不覚は軽口の my bad |
| `Serifu.KyuchiFukakuFuseTeppoSakuya` | 咲耶 | えっ、鉄砲が隠れてたの！？ 囲まれちゃった、助けてー！ | Wait, hidden guns!? I'm surrounded, help me! | 2 段の伏せ鉄砲・東。伏せ鉄砲は hidden guns。天真爛漫な言い方（#484） |
| `Serifu.KyuchiFukakuFuseTeppoShion` | 紫苑 | ひっ…鉄砲が、沢の陰から…！ ふ、不覚です…！ | Eek... guns, from behind the stream...! H-how careless...! | 2 段の伏せ鉄砲・東（咲耶より先に紫苑が入った時） |
| `Serifu.KyuchiFukakuFukuheiAtoza` | アトザ | ちっ…不覚。久遠の伏兵か、囲まれた | Tch... careless. Kuon's ambush. I am surrounded. | 3 段の久遠の伏兵。伏兵は Ambush（glossary.md） |
| `Serifu.KyuchiFukakuFukuheiAun` | アウン | くそっ、伏兵だと！？ 尾根の下に潜んでやがったか！ | Damn, an ambush!? They were lurking below the ridge! | 3 段の久遠の伏兵 |
| `Serifu.KyuchiFukakuFukuheiKarma` | カルマ | …伏兵か。不覚だ、陽動を読まれていたな | ...An ambush. Careless of me. They read our feint. | 3 段の久遠の伏兵。陽動は feint |
| `Serifu.KyuchiOreiAnne` | 餡音 | ありがとー！ お礼に団子、半分あげるね！ | Thank youuu! Here, half my dumplings for you! | 救われた時（伊賀3 と同じ行） |
| `Serifu.KyuchiOreiSakuya` | 咲耶 | ありがとう、助かったー！ 次は伏せ鉄砲、ぜったい見つけるからね！ | Thanks, you saved me! Next time I'll find those hidden guns for sure! | 救われた時（#484 で天真爛漫な言い方に） |
| `Serifu.KyuchiOreiShion` | 紫苑 | あ、ありがとうございます…！ もう、だめかと思いました… | Th-thank you so much...! I thought it was the end... | 救われた時（伊賀3 と同じ行） |
| `Serifu.KyuchiOreiAtoza` | アトザ | …すまん、助かった。この借りは戦で返す | ...Forgive me. You saved me. I will repay this in battle. | 救われた時（伊賀3 と同じ行） |
| `Serifu.KyuchiOreiAun` | アウン | ちっ、手間をかけたな。助かったぜ！ | Tch, sorry for the trouble. Thanks, you saved me! | 救われた時（伊賀3 と同じ行） |
| `Serifu.KyuchiOreiKarma` | カルマ | 糸は見えていた。切れなかっただけだ。…礼を言う | I saw the threads. I just could not cut them. ...Thank you. | 救われた時（伊賀3 と同じ行。糸は伊賀3 の奥曲輪の罠の文のまま訳した） |

### 一時退避と最終離脱（35 行。#484）

`TaihiSerifu.luau` のステージの組 `Iga4`（岩爺・咲耶・アトザ・カルマ・令・結・餡音・紫苑）と、久遠の人物の組 `Kuon`。岩爺・咲耶・アトザ・カルマ・令の 1 本目と久遠は伊賀4 で足した文、ほかは伊賀3 の組の行（伊賀3 には対訳表が無いので、伊賀4 で出る行としてここに入れた）。アウンは伊賀1 の組の行（[serifu-iga1.md](serifu-iga1.md)）。

| キー | 話者 | 日本語 | 英訳 | 備考 |
|---|---|---|---|---|
| `Serifu.TaihiIga4Ganzi1` | 岩爺 | むう、不覚…。一度退くぞ | Hmph, careless of me... I must fall back. | 一時退避。正気に戻った岩爺（伊賀2・3 の「一時撤退する...」は操られていた時の文） |
| `Serifu.TaihiIga4Ganzi2` | 岩爺 | わしも、まだまだじゃな…。少し下がる | I still have much to learn... Pulling back a little. | 一時退避 |
| `Serifu.TaihiIga4Ganzi3` | 岩爺 | 息を整えたら、すぐ戻る | Once I catch my breath, I will return. | 一時退避（戻ると約束する文。予備兵なしでは選ばない） |
| `Serifu.SaigoGanziIga4` | 岩爺 | ここまでじゃ…。祭壇を、頼んだぞ | This is my limit... The altar is in your hands. | 最終離脱 |
| `Serifu.TaihiIga4Sakuya1` | 咲耶 | わわっ、やられちゃった！ ちょっとだけ下がるね！ | Whoa, they got me! Backing off for a bit! | 一時退避。天真爛漫 |
| `Serifu.TaihiIga4Sakuya2` | 咲耶 | もー、しつこいなあ！ いったん引くよ！ | Ugh, so pushy! I'm pulling back for now! | 一時退避 |
| `Serifu.TaihiIga4Sakuya3` | 咲耶 | すぐ戻るから、待っててね！ | I'll be right back, wait for me! | 一時退避（戻ると約束する文） |
| `Serifu.SaigoSakuyaIga4` | 咲耶 | うう、ここまでかぁ…。みんな、あとはよろしくね！ | Ugh, guess this is it... Everyone, it's up to you! | 最終離脱 |
| `Serifu.TaihiIga4Atoza1` | アトザ | ちっ…一度退く。尾根口は任せたぞ | Tch... I withdraw for now. The Ridge Mouth is yours. | 一時退避。伊賀3 の 1 本目（大手）を尾根口に替えた。尾根口は Ridge Mouth |
| `Serifu.TaihiAtoza2` | アトザ | 下がって兵をまとめる | I will fall back and gather my men. | 一時退避（伊賀3 の行） |
| `Serifu.TaihiAtoza3` | アトザ | 立て直したら、すぐ戻る | Once I regroup, I will return at once. | 一時退避（伊賀3 の行。戻ると約束する文） |
| `Serifu.SaigoAtoza` | アトザ | ここまでか…。借りは、まだ返し切れていない | So this is the end...? My debt is not yet fully repaid. | 最終離脱（伊賀3 の行） |
| `Serifu.TaihiIga4Karma1` | カルマ | 一度下がる。目はまだ、尾根を見ている | I will fall back. My eyes are still on the ridge. | 一時退避。伊賀3 の 1 本目（城）を尾根に替えた |
| `Serifu.TaihiKarmaMikata2` | カルマ | 間合いを取り直そう | Let me reset the distance. | 一時退避（伊賀3 の行） |
| `Serifu.TaihiKarmaMikata3` | カルマ | 見切った。次は外さない…すぐ戻る | I have read it. I will not miss next time... I return soon. | 一時退避（伊賀3 の行。戻ると約束する文） |
| `Serifu.SaigoKarmaIga3` | カルマ | 見えていたのに…。アウン様、後は頼みます | I saw it coming, and yet... Lord Aum, I leave the rest to you. | 最終離脱（伊賀3 の行）。アウン様は伊賀1 と同じ Lord Aum |
| `Serifu.TaihiIga4Rei1` | 令 | 少し下がるわ…。柵は、必ず破る | I'll fall back a little... We will break that fence. | 一時退避。伊賀3 の 1 本目（お父様のところへ）を柵に替えた |
| `Serifu.TaihiRei2` | 令 | ここで倒れるわけにはいかないの。一度退くわ | I cannot fall here. I will pull back for now. | 一時退避（伊賀3 の行） |
| `Serifu.TaihiRei3` | 令 | 隊を整えて、すぐ戻ります | I will regroup my unit and return soon. | 一時退避（伊賀3 の行。戻ると約束する文） |
| `Serifu.SaigoRei1` | 令 | ごめんなさい…。結、お父様をお願い | I am sorry... Yui, please look after Father. | 最終離脱（伊賀3 の行。祭壇で岩爺と結が並ぶので伊賀4 にも合う）。お父様は Father |
| `Serifu.TaihiYui1` | 結 | いったん引くね！ 前に出すぎちゃった… | Pulling back for now! I got too far ahead... | 一時退避（伊賀3 の行） |
| `Serifu.TaihiYui2` | 結 | ここは下がるよ。母様、無理しないで！ | I'm falling back. Mother, don't push yourself! | 一時退避（伊賀3 の行）。母様は Mother |
| `Serifu.TaihiYui3` | 結 | すぐ戻るから、待ってて！ | I'll be back soon, hang on! | 一時退避（伊賀3 の行。戻ると約束する文） |
| `Serifu.SaigoYui1` | 結 | ここまでみたい…。母様、あとはお願い | Looks like this is it... Mother, the rest is up to you. | 最終離脱（伊賀3 の行） |
| `Serifu.TaihiAnne1` | 餡音 | あいたた…ちょっと休憩！ | Ow ow ow... Break time! | 一時退避（伊賀3 の行） |
| `Serifu.TaihiAnne2` | 餡音 | うわっ、やられた！ いったん逃げるよー！ | Whoa, they got me! Running away for now! | 一時退避（伊賀3 の行） |
| `Serifu.TaihiAnne3` | 餡音 | 団子を食べたら、すぐ戻るからね！ | I'll be right back after some dumplings! | 一時退避（伊賀3 の行。戻ると約束する文） |
| `Serifu.SaigoAnne1` | 餡音 | もう動けない…。みんな、ごめん！ | Can't move anymore... Sorry, everyone! | 最終離脱（伊賀3 の行） |
| `Serifu.TaihiShion1` | 紫苑 | ひっ…ご、ごめんなさい。少し下がります…！ | Eek... I-I am sorry. Falling back a little...! | 一時退避（伊賀3 の行）。です・ますは短縮形なし |
| `Serifu.TaihiShion2` | 紫苑 | 爪が届かない…。いったん退きます | My claws cannot reach... I will withdraw for now. | 一時退避（伊賀3 の行） |
| `Serifu.TaihiShion3` | 紫苑 | すぐ…すぐ戻ります…！ | I will be back... right back...! | 一時退避（伊賀3 の行。戻ると約束する文） |
| `Serifu.SaigoShion1` | 紫苑 | ここまで、です…。令さま、ごめんなさい… | This is... as far as I go... Lady Rei, I am sorry... | 最終離脱（伊賀3 の行）。令さまは Lady Rei |
| `Serifu.TaihiKuon1` | 久遠 | むむっ、やりおるのう！ 一度退いてやるのじゃ | Hmph, you're a feisty one! I shall withdraw... for now! | 一時退避。ロリババアの口調 |
| `Serifu.TaihiKuon2` | 久遠 | おのれ、小童のくせに生意気なのじゃ！ | Curses! Rather cheeky for a whelp! | 一時退避。小童は whelp |
| `Serifu.SaigoKuon1` | 久遠 | ぐぬぬ…今日のところは、勘弁してやるのじゃ… | Grr... I shall let you off for today, I suppose... | 最終離脱 |

## 長さ

- 英語が 60 字を超える行（スマホ幅で 2 つに分かれる見込み。日本語も同じく分かれる見込み）: `Iga4Kaishi1`（81 字）・`Iga4Issei3`（73 字）・`Iga4Kuon`（66 字）・`KyuchiOreiSakuya`（69 字）・`Iga4YodoShippai`（63 字）・`Iga4Inori`（118 字）・`Iga4MonomiShippai`（91 字）・`Iga4MonomiSeiko`（79 字）・`Iga4FuseKuru`（65 字）・`Iga4MonomiMikaeri`（73 字）・`Iga4YodoMikaeri`（83 字）・`Iga4Uchu1`（86 字）・`Iga4Uchu2`（97 字）・`Iga4Yamazeme`（64 字）
- 字数の見積もりと実画面の幅は、Studio とスマホ実機で確かめていない

## 残したこと

- 段の目標の 10 行（`DankaiIga4Chakujin` など）の英訳は #416 で `MojiHyoHud.luau` に入れた（[hud.md](hud.md) の「段階の目標（伊賀4）」）。拠点の名前は前から `MojiHyoNames.luau` にある
- 雑賀の敵将のうち久遠のほかの 4 人と鉄砲頭の一時退避と最終離脱の組（雑賀の口調の行）はまだ無い。組が無いので退避の台詞を言わない
- Studio・スマホ実機・複数人では確かめていない
