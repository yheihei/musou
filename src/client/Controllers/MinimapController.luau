--!strict
-- ミニマップ。画面の右上に、出撃したステージの区画を北を上にして描き、支配エリア・兵站線・拠点と本陣・部隊・上忍と首領・
-- 自分と仲間の位置と向きを出す。範囲は workspace の Attribute の MinimapCenter・MinimapSize、仲間の位置と向きは
-- Player の Attribute の MinimapPosition・MinimapFacing（どちらもサーバーの MinimapService が書く）、自分の位置と向きは
-- 自分のキャラクターから読む。戦場の様子は ReplicatedStorage の次の Configuration の Attribute から読む。
--
-- | 描くもの | 読むところ | 読む Attribute |
-- |---|---|---|
-- | 支配エリア | ReplicatedStorage.ShihaiArea の拠点ごと | Gun・Position・Radius |
-- | 兵站線とつながり | ReplicatedStorage.Tsunagari のつながりごと | KyotenA・KyotenB・Heitansen・BlockedMikatagun・BlockedTekigun・KeiyutenCount・Keiyuten1… |
-- | 拠点と本陣 | ReplicatedStorage.Kyoten の拠点ごと | Gun・Honjin・Position・Size・Koritsu・NeverIsolated |
-- | 部隊 | ReplicatedStorage.Butai の部隊ごと | Gun・Position・Kosen・Jotai・Muki・Kusen |
-- | 仕掛けた秘計の× | ReplicatedStorage.Shikake の仕掛けごと（Shikake.FOLDER） | Hikei・Position・Kyocho |
-- | 部隊の詳細 | ReplicatedStorage.Butai の段に出す武将が率いる部隊と交戦の相手 | DisplayName・Jotai・Junban・Ikisaki・Geigeki・Heisu・Kusen・KosenOwari・Shiki・Jonin・Riyu・Mokuhyo・Gundan・GundanYobihei・GundanZanheiryoku・GundanJotai・GundanRiyu・GundanChudan・GundanSaki・GundanButai |
-- | 部隊を失った上忍の詳細 | ReplicatedStorage.Jonin の段に出す上忍 | DisplayName・Butai・Jotai・Riyu・Ikisaki・Health・Gundan・GundanYobihei・GundanZanheiryoku・GundanJotai・GundanRiyu・GundanChudan・GundanSaki・GundanButai |
-- | 首領の詳細 | ReplicatedStorage.Jonin の段に出す首領と、ReplicatedStorage.Shiki | 首領の DisplayName・Health・Gundan・GundanYobihei・GundanZanheiryoku・GundanJotai と、軍の士気（Mikatagun・Tekigun） |
-- | 詳細の2段の候補 | ReplicatedStorage.Jonin の上忍と首領・率いる部隊と、ReplicatedStorage.Kyoten の拠点の範囲 | Gun・Position・Health・Butai と、部隊の Position・Kosen と、拠点の Gun・Position・Size・Yaw |
-- | 上忍と首領 | ReplicatedStorage.Jonin のキャラクターごと | Gun・Position・Shuryo・Health・MaxHealth・Butai |
--
-- 計算は ReplicatedStorage.Shared.Minimap、字の出し方は ReplicatedStorage.Shared.MinimapMoji、詳細の2段の対象の選び方は
-- ReplicatedStorage.Shared.ChumokuNidan、部隊と上忍と首領の
-- 詳細の文は ReplicatedStorage.Shared.ButaiJotai、詳細の並べ方と字の大きさは ReplicatedStorage.Shared.ShosaiWaku、大きさは Ui.Minimap、
-- 描き直す間隔と苦戦・見ている味方部隊の値は Config.luau の Minimap 節にある。
--
-- - 出すのは戦闘のフェーズの出撃メンバーだけ（画面上部の戦況と同じ条件。BattleStatus.isVisible）。
--   ロビー・イベントシーン・リザルトのフェーズと、待機中の人と、イベントシーンの再生中には出さない
-- - 画面上部の戦況の下に置く（Ui.Minimap）。出している間は、右上に重なる Roblox 標準のプレイヤー一覧を消し、
--   隠したら戻す。隠すときに描いた中身を片付け、次のステージで前の見た目を使い回さない
-- - タッチの配置（スマホの戦闘の操作ボタンを出している間と、画面が小さい人の戦闘の画面。Ui.touchLayout の active）では、画面の大きさに合わせて枠ごと縮める（Ui.fitTouchLayout）
-- - タッチの配置で地図の字が読める下限を下回る倍率の画面では、地図の字を絞る（MinimapMoji.shiboruOf。#178・#183 の PM判断
--   2026-11-05 17:45）。拠点の字・頭文字・「◆」・「!」・「北」を隠し、注目の武将（段に出す武将。注目が先）と注目の拠点（中にいる
--   拠点と、カメラの向きの先の拠点。LabelSentakuController.chumokuKyotenOf。スマホの小さい画面は中にいる拠点だけ）の字だけを、
--   軍の色に白い縁の札で下限以上に出す（drawMojiFuda。層の Moji）。札は枠の中に収め、札どうしと自分と仲間の印を隠さない
--   （MinimapMoji.haichiOf）。ほかの印は形と軍の色と縁で保つ。本陣は白い縁、兵糧庫は金の縁（字を隠す画面だけ）、孤立は薄い塗り。
--   注目の拠点は白い四角の輪で囲む。自分と仲間の印とつながりの線は、下限より小さくしない。枠の大きさと位置は変えない。
--   絞らないタッチの配置の大きい画面は、どの字も今の位置のまま下限まで上げる。PC は今のまま
-- - 背景は単色で、区画の範囲を少し明るい色で塗る。北の印を上端に出す
-- - 支配エリアは軍の色の薄い円で塗る。兵站線が切れて孤立した拠点の円は消える（支配エリアが縮む）
-- - つながりは経由点をたどる線で、入っている兵站線の軍の色、どちらにも入っていなければ灰色で引く。
--   落石で塞がれたつながりは薄くする
-- - 拠点は範囲の大きさの四角を軍の色で塗る。本陣は白い縁と「本」、兵糧庫は「糧」の字で見分ける。
--   孤立した拠点は薄く塗って「孤」の字を出す。制圧されたら次に描き直すときに色が変わる
-- - 部隊は軍の色の小さな点で描き、状態（#119。サーバーが ButaiJotai で決める）を色だけでなく形でも見分けさせる。
--   進軍は向かう先（Muki）へ向けた三角を点の前に、交戦は黄色い×と黄色い縁、待機は点だけ。
--   味方軍の苦戦は、赤い丸の「!」を添え、縁を Config.luau の Minimap 節の KusenBlink 秒ごとに赤と黄色で切り替える。
--   倒れていない上忍に率いられた部隊は上忍の丸が上に重なるので、三角・×・「!」・輪を丸の外まで出す。
--   部隊のデータから描き、下忍の個体は見ない。潜んでいる伏兵部隊は、どちらの軍のものもサーバーが複製しないので出ない
-- - 味方軍が仕掛けた秘計（潜んでいる伏兵・爆破罠）の場所は、白い×だけで出す（#113・#116 の PM判断 2026-10-24。世界には置物も
--   札も出さない）。サーバーの MinimapService が味方軍の仕掛けだけを複製するので、敵軍の伏兵と罠の位置は届かない。交戦の黄色い×
--   （部隊の点に付く細い×）と見分けられるよう、点を伴わない太い白の×に黒い縁を付け、部隊の点と上忍・首領の丸の上、自分と仲間の
--   印の下に重ねる（爆破罠の×は拠点の中心に置くので、守備の点や本陣の首領の丸の下に隠れないように。2026-10-25 の Studio で、
--   本陣の中心の×が味方の首領の丸にすっかり隠れていた）。
--   説明のラベルは付けない。伏兵の×は奇襲・撤去・戦闘の終わりで、爆破罠の×は爆発・制圧での撤去・戦闘の終わりでサーバーが消す。
--   爆破罠が爆発したら（Attribute の Kyocho に強調を始めた時刻）、元の×を橙にして大きくしてから薄れさせ、1回だけ強調する
--   （見え方は Shikake.kyochoOf、秒数と倍率は Config.luau の Minimap 節の ShikakeKyochoTime・ShikakeKyochoScale）
-- - 上忍と首領は軍の色の丸に頭文字（Characters.initialOf）を添える。首領は大きく、率いる部隊が交戦中なら黄色い縁、
--   率いる味方部隊が苦戦していれば部隊と同じく赤と黄色に切り替わる縁にする。倒れた上忍は出さない。小さい丸には頭文字だけを出し、
--   戦場の名前（「上忍3」。#119）は詳細の行に出す（詳細の部隊名・上忍の名前・交戦の相手はサーバーが複製した表示名）
-- - 付いてくる人物（令・結・餡音・紫苑・アトザ。TsuijuService）も、サーバーが上忍と同じ ReplicatedStorage.Jonin へ同じ形で
--   載せるので、上忍と同じ丸と頭文字・縁・詳細の2段の候補で出る（#216 の PM判断 2026-12-01。ここでは人物を見分けない。
--   倒れた人物は体力 0 で届き、倒れた上忍と同じく出さない。出番の前の人物は届かない）
-- - 今の目標のまだ済んでいない対象（将・拠点・脱出地点）の印に、広がりながら薄れる金の輪をくり返して重ね、その対象の
--   目標が済むまで出し続ける（本人の依頼 2026-12-01、#234。前は目標の指示が出てから 6 秒で消していた）。対象は戦場の光
--   （#201。MokuhyoHikariController）と同じ MokuhyoKanri.hikariTaisho で、描き直すたびに読んで合わせる（awaseMokuhyoMaru。
--   済んだ対象の輪はその時に消え、次の対象に出る。対象が複数なら全部に出す。ステージ ID では分けない）。輪は印の子で、
--   印の今の位置を追う。倒れて印の無い将には出ず、戻ればまた出る。確認用に、Jonin と Kyoten の層の Attribute の
--   MokuhyoMaru に、輪を出している対象の ID（ID の順。「,」でつなぐ。無ければ nil）を書く。火をつける所（#702）は地図に印が
--   無いので、Kyoten の層に点を足して輪を重ねる（火がつけば対象から外れて、点ごと消える）
-- - 自分は黄色の大きい丸、仲間は白い丸で、どちらも向きを示す針を付ける。範囲の外にいる仲間は地図の縁に出す
-- - 見ている対象の詳細を、ミニマップの下に上段（味方軍）と下段（敵軍）の2段で出す（#119 の PM判断 2026-10-23 20:01・21:14。
--   本人の UI の要望）。どちらの段も武将（倒れていない上忍と首領）とその軍団を1件ずつで、今ポイントしている場所の両軍の武将の
--   戦力を比べさせる。拠点と、武将のいない部隊（拠点の守備など）は武将の代わりに出さない（拠点の耐久は、中にいる拠点の固定札と
--   名札が出す）。選び方は ChumokuNidan.next（自分のキャラクターの位置から測ったカメラの向きの先の武将を注目にして、その軍の
--   段に出し、反対側の段には同じ地点の交戦相手の武将（率いる部隊どうしの交戦の相手と、同じ拠点の範囲の中の武将）か、注目の
--   周辺の近い武将を出す。遠くの関係の無い武将では埋めない。注目は自分から Config.luau の Minimap 節の ChumokuMaxDistance
--   以内の武将から選び、ChumokuKeepDistance より遠ざかったら外す。#119 の PM判断 2026-10-24 朝の見直し条件）。候補 ID は
--   将ごとなので、単騎の将が増援の合流で新しい部隊を
--   持っても同じ将の段のまま。窓口の SetChumoku で Player の Attribute の MinimapChumoku に武将の候補 ID（ChumokuNidan の ID）が
--   あれば、それを注目にする（確認用。次の出撃の始まりにサーバーが消す）。対象の無い段は出さず、下段を上段へ繰り上げない。
--   両段とも無ければ詳細を出さない。「対象なし」「注目中」「味方/敵」の見出しは足さない
-- - 両段は同じ形と文字の階層にする。部隊を率いる上忍の段は「◆」と部隊名と札・状態と行き先か交戦の相手か待つ理由・兵力と士気の
--   3行（文は ButaiJotai.shosaiOf。敵軍も同じ）。兵力は軍団の残兵力の数1つ（#119 の PM判断 2026-10-22 15:54。部隊の兵数の
--   変化・相手の兵数・予備兵の数・上忍の体力は敵軍にも出さない）。首領の段は「◆」と首領の名前、兵力（首領の軍団の残兵力）と
--   士気（軍全体の士気。ReplicatedStorage.Shiki）の2行（ButaiJotai.shuryoShosaiOf。本陣にとどまるので2行目を出さない）。
--   段の左端に軍の色の帯（固定札と同じ幅）を付け、段の位置でも軍を
--   書き分ける（色だけに頼らない。上忍の名前に軍の語は付けない。#119 の PM判断 2026-11-04 12:27）
-- - 段に出している武将を白い輪で囲み（部隊を率いる上忍は率いる部隊の点、ほかは上忍と首領の丸）、輪の上と、ワールドの武将の上
--   （地面から ChumokuMarkHeight の高さ）にも、詳細の1行目の頭と同じ「◆」（ButaiJotai.CHUMOKU_MARK）を出し、色だけに頼らずに
--   対応させる（#119）。「注目中」の見出しと所在の行は出さない（#119・#182 の PM判断 10/21 06:57。見ている対象は印と輪で示し、
--   対象の名前は1度だけ書く）。2行目を出さない段（首領）は、2行を段の枠の上下の真ん中に寄せる（段の高さは変えない）。
--   部隊を率いない上忍（部隊を失って生き残った上忍・単騎）の段は、上忍の動き・理由・行き先と、兵力と「部隊なし」を出す
--   （ButaiJotai.joninShosaiOf。動きと理由はサーバーが #102 の判断で上忍の Attribute に書く）
-- - 軍団の帳簿（#181）が有効な戦闘では、見ている部隊・上忍の軍団の残兵力（GundanZanheiryoku）を兵力の行に出し、健在でない
--   軍団の状態（帰還・帰還不能・再編中・防備・再編中断・退避中（再起待ち）・退場）を名前の行の札に、苦戦（赤）と交戦終了（灰色）と
--   別の色（鋼の青）で出す。上忍の率いない部隊には上忍の状態（退避中・退場）の札だけを出し（撃破の後に残った部隊の2行目は、
--   上忍が再起待ちなら「再出撃待ち」か「再出撃不可」。#181）、上忍と上忍が率いる部隊の2行目は、
--   再編中・再編中断の実際の状態（再編先、中断の理由と選び直した先か待つ理由）で書く（ButaiJotai.shosaiOf。Gundan の Attribute が
--   無い戦いでは今までどおり）。画面上部の両軍の総兵力とは別の行と言葉で読み分ける。Attribute の届く順が前後して、軍団が率いる
--   部隊（GundanButai）と部隊・上忍のつながり、部隊の理由と軍団の状態が食い違う間は、軍団の状態を札にも2行目にも出さない
--   （Attribute からの読み方と照らし方は ButaiJotai.shosaiInputOf・joninShosaiInputOf）。2行目がもう同じ状態を書いているとき
--   （「再編中（門前）」「防備（門前）」）は、その札を出さない
-- - ミニマップと詳細は、#182 の共通の意匠の薄い金属の縁（HudIsho.fuchi）と同じ地の色・丸みで、同じ縦の系統にそろえる
-- - 詳細の段の枠は前の4行の枠と同じ 200×76 で、外した行の分を残る字と行の高さに回す（ShosaiWaku.kumiOf）。2段の間は
--   ミニマップと詳細の間と同じ（ShosaiWaku.DAN_KAN）。
--   字は名前・状態・士気が 18、兵力が 20、札が 16 から、TextService で測った幅が欄に入る一番大きい段階にし、前の 14 より
--   小さくしない（入らなければ 14 で末尾を省く）。枠の内側の左右は、HUD の間隔の決まりの幅の狭い枠の余白（HudKankaku.SemaiWakuYoko）
--   にする。1行目の名前は白の太字、兵力は #182 の太字の数字の見た目（HudIsho.kinMoji。白から薄い金）、2行目（状態）と士気は
--   一段弱い金属の色（HudIsho.Color.Kinzoku）の字にして、名前と数と理由を読み分けさせる（#182 の HUD 監査の 16）。
--   色を変えるのは、交戦の2行目（黄色）だけ（上忍の体力による色は無い）。待機の文も同じ弱い色にし、
--   待機と移動は2行目の語とミニマップの形（三角と点）で見分けさせる
-- - タッチの配置では、詳細の2段をミニマップの左の秘計の知らせの並びの下に、読める大きさで出す（Ui.touchLayout の placement の
--   butaiShosai と butaiShosaiScale）。通常の2段を置けない画面では、両段とも2行目（状態）を出さない
--   省スペースの形（butaiShosaiCompact。ShosaiWaku の compact）にし、字は小さくしない。それも置けない画面（ボタンや台詞と重なる
--   画面）では出さない（スマホの小さい画面は、置けても下の決まりで出さない）
-- - タッチの配置でない画面（PC）では、詳細の2段をミニマップの下に縮めずに出す。通常の2段が右下の秘計の枚・撃破数や左下の
--   部品と重なる窓では省スペースの2段にし、それも重なる高さの足りない窓（TouchLayout.pcButaiShosaiOf が置けないとした窓。
--   秘計を持ち込んでいれば高さ 604 ピクセルより低い窓）では出さない。どちらでも、ミニマップの部隊の状態の印と見ている対象の輪は
--   出したまま
-- - スマホの小さい画面（Ui.isSumaho。タッチの端末で、安全な範囲の短い辺が 480 未満。SmallScreen.isSumaho。#119 の PM判断
--   2026-10-24 15:45）では、置ける画面でも詳細の2段を枠ごと出さない（#119 の PM判断 2026-10-24 13:41。本人がスマホで、右上の
--   武将の詳細が戦場を覆うと報告した）。スマホにゲームパッドをつないで PC の配置になっても出さない。出さない詳細はほかの部品の障害物にも空白にもしない。
--   画面上部の両軍の総兵力と士気・ミニマップ（状態の印と輪も）・中にいる拠点の固定札・左下の体力・操作ボタンは出したまま。
--   対象の選び方（MinimapNidan）は変えない。PC は今のまま
-- - タブレット（Ui.isTablet。タッチの端末で、スマホの小さい画面でない画面。SmallScreen.isTablet。#119 の PM判断 2026-10-31。
--   本人がタブレットで、スマホと同じく右上の情報を出さないよう求めた）でも、置ける画面でも詳細の2段を枠ごと出さない。
--   ゲームパッドをつないで PC の配置になっても出さない。ミニマップ（状態の印と輪も）と固定札は出したまま
-- - 出している間は Config.luau の Minimap 節の UpdateInterval ごとに描き直す
-- - テストプレイでの確認用に、PlayerGui.Minimap.Panel.Map の下の層（ShihaiArea・Tsunagari・Kyoten・Butai・Jonin・Shikake・Moji・Members）の
--   Frame（名前は拠点 ID・つながりのキー・仕掛けの名前（Shikake.nameOf。「Fukuhei_Fukuhei1」「Bakuhawana_Nishi」）・部隊 ID・
--   キャラクター ID・プレイヤー名）の Position・BackgroundColor3 で読める。文字を絞る画面かは Panel の Attribute の MojiShibori、
--   札は Map.Moji の Frame（名前は武将の候補 ID か拠点 ID）と、その下の Moji の Text・TextSize で読める。
--   仕掛けの×は、強調を始めたら Frame の Attribute の
--   Kyocho が true になり、強調を終えたら Visible が false になる。
--   部隊と上忍の Frame の下の Arrow（進軍の三角）・Cross（交戦の×）・Alert（苦戦の「!」）・Ring（段に出している武将の輪）の
--   Visible と、PlayerGui.Minimap.Shosai の段（Mikatagun が上段、Tekigun が下段。出さない段は Visible が false）の下の
--   Butai・Fuda・Jotai・Heisu・Shiki の Text・TextSize・TextFits（2行目を出さない間は Jotai の Visible が false）でも読める。
--   選んだ対象は LocalPlayer の Attribute の MinimapNidan（ChumokuNidan.describe。将の候補 ID で
--   「Chumoku=Jonin:ShikenJonin1;Mikatagun=Jonin:ShikenJonin3;Tekigun=Jonin:ShikenJonin1」。
--   サーバーへは複製しないので Client で読む）。ワールドの印は workspace.ChumokuMejirushi（クライアントだけの Folder）の
--   Mikatagun・Tekigun の部品の Position と、子の BillboardGui の Mark の Enabled で読める

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local TextService = game:GetService("TextService")

local BattleStatus = require(ReplicatedStorage.Shared.BattleStatus)
local ButaiJotai = require(ReplicatedStorage.Shared.ButaiJotai)
local Characters = require(ReplicatedStorage.Shared.Characters)
local ChumokuNidan = require(ReplicatedStorage.Shared.ChumokuNidan)
local Colors = require(ReplicatedStorage.Shared.Colors)
local Config = require(ReplicatedStorage.Shared.Config)
local Gun = require(ReplicatedStorage.Shared.Gun)
local Hikei = require(ReplicatedStorage.Shared.Hikei)
local HudKankaku = require(ReplicatedStorage.Shared.HudKankaku)
local Minimap = require(ReplicatedStorage.Shared.Minimap)
local MinimapMoji = require(ReplicatedStorage.Shared.MinimapMoji)
local Mokuhyo = require(ReplicatedStorage.Shared.Mokuhyo)
local Shikake = require(ReplicatedStorage.Shared.Shikake)
local ShosaiWaku = require(ReplicatedStorage.Shared.ShosaiWaku)
local TouchLayout = require(ReplicatedStorage.Shared.TouchLayout)
local HiTsukeKanri = require(script.Parent.Parent.HiTsukeKanri)
local HudIsho = require(script.Parent.Parent.HudIsho)
local MokuhyoKanri = require(script.Parent.Parent.MokuhyoKanri)
local PartyClient = require(script.Parent.Parent.PartyClient)
local Ui = require(script.Parent.Parent.Ui)
local Tobidogu = require(ReplicatedStorage.Shared.Tobidogu)
local MisebaMa = require(script.Parent.Parent.MisebaMa)
local EventSceneController = require(script.Parent.EventSceneController)
local LabelSentakuController = require(script.Parent.LabelSentakuController)

local MinimapController = {}

local player = Players.LocalPlayer

-- 戦場の Attribute を置くフォルダ（ReplicatedStorage の下。各サービスの FOLDER）
local KYOTEN_FOLDER = "Kyoten"
local SHIHAI_AREA_FOLDER = "ShihaiArea"
-- 軍全体の士気を置く Configuration（ShikiService.STATE。首領の詳細の士気）
local SHIKI_STATE = "Shiki"
local TSUNAGARI_FOLDER = "Tsunagari"
local BUTAI_FOLDER = "Butai"
local JONIN_FOLDER = "Jonin"
-- 枠の内側の余白と、地図の一辺（ピクセル）
local PADDING = 6
local MAP_SIZE = Ui.Minimap.Size - PADDING * 2
-- 拠点の四角の一辺の下限（ピクセル）
local KYOTEN_MIN = 8
-- 自分と仲間の丸の大きさと、向きの針の長さと太さ（ピクセル）
local SELF_DOT = 11
local MEMBER_DOT = 8
local NEEDLE_LENGTH = 10
local NEEDLE_WIDTH = 2
-- 部隊の点、上忍と首領の丸の大きさ、つながりの線の太さ（ピクセル）
local BUTAI_DOT = 6
local JONIN_DOT = 14
local SHURYO_DOT = 17
local LINE_WIDTH = 2
-- 上忍の丸の頭文字と、苦戦の「!」の字の大きさ（ピクセル）。首領の頭文字は MinimapMoji.KYOTEN_MOJI
local INITIAL_MOJI = 11
local ALERT_MOJI = 10
-- 部隊の状態の印（ピクセル）。進軍の三角の段（上から順の横幅。どの段も高さ ARROW_ROW）と、三角の中心を点の中心から
-- 前へ離す距離、交戦の×の長さと太さ、苦戦の「!」の丸の一辺と点の中心からのずれ、見ている味方部隊の輪の大きさ。
-- 倒れていない上忍に率いられた部隊（LARGE）は上忍の丸（JONIN_DOT）が上に重なるので、丸の外まで出す
local ARROW_ROWS = { 2, 4, 6, 8 }
local ARROW_ROW = 2
local ARROW_OFFSET = 8
local ARROW_OFFSET_LARGE = 12
local CROSS_LENGTH = 14
local CROSS_LENGTH_LARGE = 22
local CROSS_WIDTH = 2
local ALERT_SIZE = 11
local ALERT_OFFSET = 6
local ALERT_OFFSET_LARGE = 9
local RING_SIZE = 18
local RING_SIZE_LARGE = 26
-- 仕掛けた秘計の×（#113・#116）の枠の一辺と、棒の長さと太さ（ピクセル）。交戦の×（CROSS_LENGTH・CROSS_WIDTH）より太く短い
local BATSU_SIZE = 12
local BATSU_LENGTH = 14
local BATSU_WIDTH = 3
-- 部隊を率いない上忍と首領の丸を囲む、見ている対象の輪の、丸の大きさに足す幅（ピクセル）
local RING_PAD_JONIN = 8
-- 文字を絞る画面で注目の拠点を囲む四角の輪の、拠点の大きさに足す幅（ピクセル）
local RING_PAD_KYOTEN = 8
-- 見ている対象の印（#119。ButaiJotai.CHUMOKU_MARK）。ミニマップの輪の上・詳細の1行目の頭・ワールドの対象の上に同じ字を出し、
-- 色だけに頼らずに対応させる。輪の上の印の大きさ、ワールドの印の大きさ（ピクセル）
local CHUMOKU_MARK = ButaiJotai.CHUMOKU_MARK
local CHUMOKU_MARK_SIZE = 12
local WORLD_MARK_SIZE = 30
-- 見ている対象の詳細とミニマップとの間（ピクセル）。HUD の間隔の決まりの隣の部品との間（HudKankaku.TonariShosai。
-- ReplicatedStorage.Shared.TouchLayout の SHOSAI_GAP も読む）。詳細の段の枠の大きさと中の並べ方は ShosaiWaku（幅はミニマップの
-- 一辺と同じ 200、段の高さは 76、省スペースの形は 56。2段と間の高さで TouchLayout が置き場所を決める）
local SHOSAI_GAP = HudKankaku.TonariShosai
-- 詳細の段の左端の、軍の色の帯の幅（ピクセル。中にいる拠点の固定札の帯と同じ。内側の左の余白 ShosaiWaku.YOKO を超えない）と、
-- 段の角の丸み（ミニマップと同じ）
local DAN_STRIPE_WIDTH = 4
local DAN_CORNER = 8
-- 詳細の兵力の数の縁取りの太さ（HudIsho.kinMoji）
local HEIRYOKU_RINKAKU = 1
-- 文の幅を測る範囲と、測った幅を覚えておく件数（超えたら忘れる。描き直すたびに同じ文を測り直さない）
local MEASURE_BOUNDS = Vector2.new(4096, 4096)
local MEASURE_CACHE_MAX = 512
-- 札の角の丸み（ピクセル）
local FUDA_CORNER = 4

local BACKGROUND_COLOR = Color3.fromRGB(18, 22, 20)
local FIELD_COLOR = Color3.fromRGB(56, 66, 52)
local SELF_COLOR = Ui.Color.Selected
local MEMBER_COLOR = Color3.new(1, 1, 1)
local OUTLINE_COLOR = Color3.new(0, 0, 0)
-- 交戦中の部隊と上忍の縁の色
local KOSEN_COLOR = Ui.Color.Selected
-- 仕掛けた秘計の×の色（交戦の黄色と見分ける白）と、爆破罠が爆発して強調する間の色、×の黒い縁の透明度
local BATSU_COLOR = Color3.new(1, 1, 1)
local BATSU_KYOCHO_COLOR = Ui.Color.Gauge
local BATSU_STROKE_TRANSPARENCY = 0.1
-- 今の目標の対象の印に重ねる丸い強調の輪の色（#184。軍の色・交戦の黄色い縁と見分ける明るい金）
local MOKUHYO_MARU_COLOR = Color3.fromRGB(255, 226, 120)
-- 拠点でない所を示す目標の点の大きさ（#668・#702）
local MOKUHYO_ICHI_DOT = 6
-- どちらの兵站線にも入っていないつながりの線の色
local NEUTRAL_LINE_COLOR = Color3.fromRGB(150, 150, 150)
-- 苦戦の印の色と、見ている味方部隊の輪の色
local KUSEN_COLOR = Ui.Color.HealthLow
local CHUMOKU_COLOR = Color3.new(1, 1, 1)
-- 進軍の三角を軍の色から白へ寄せる割合（同じ軍の色の拠点や線の上でも見えるように）
local ARROW_LIGHTEN = 0.35
-- 詳細の2行目（状態）と3行目の右（士気）の字の色。1行目の名前（白の太字）より一段弱い金属の色にする（#182 の HUD 監査の 16）
local HOSOKU_TEXT_COLOR = HudIsho.Color.Kinzoku
-- 交戦終了の札の色
local OWARI_COLOR = Ui.Color.Disabled
-- 軍団の状態（帰還・再編中・退避中など）の札の地の色。苦戦の赤・交戦終了の灰色と見分ける鋼の青
local GUNDAN_FUDA_COLOR = Color3.fromRGB(52, 86, 122)
-- 札の種類ごとの地の色
local FUDA_IRO: { [ButaiJotai.FudaKind]: Color3 } = {
	Kusen = KUSEN_COLOR,
	Owari = OWARI_COLOR,
	Gundan = GUNDAN_FUDA_COLOR,
}
-- 選んだ対象を確認用に書く LocalPlayer の Attribute（ChumokuNidan.describe）
local NIDAN_ATTRIBUTE = "MinimapNidan"
-- ミニマップと詳細の縁（#182 の薄い金属の縁）の太さと透明度
local FUCHI_THICKNESS = 1
local FUCHI_TRANSPARENCY = 0.25
-- プレイヤーの軍。苦戦の印は、この軍の部隊にだけ出す
local PLAYER_GUN: Gun.Gun = "Mikatagun"
-- 拠点の縁（MinimapMoji.kyotenFuchiOf）
local KYOTEN_FUCHI: { [MinimapMoji.KyotenFuchi]: { color: Color3, thickness: number, transparency: number } } = {
	Honjin = { color = Color3.new(1, 1, 1), thickness = 2, transparency = 0 },
	Hyoroko = { color = HudIsho.Color.Kin, thickness = 2, transparency = 0 },
	Futsu = { color = OUTLINE_COLOR, thickness = 1, transparency = 0.3 },
}

-- 地図の層。後に並べたものほど上に重ねる
local LAYERS =
	{ "Field", "ShihaiArea", "Tsunagari", "Kyoten", "Butai", "Jonin", "Shikake", "Shasen", "Moji", "Members", "North" }
-- 描き直すたびに中身を作り直す層（北の印は作ったまま残す）
local DRAWN_LAYERS =
	{ "Field", "ShihaiArea", "Tsunagari", "Kyoten", "Butai", "Jonin", "Shikake", "Shasen", "Moji", "Members" }

-- 描くときの範囲。中心と縮尺
type View = {
	centerX: number,
	centerZ: number,
	scale: number,
}

-- 描き直すたびに部隊の Attribute から集める戦場の様子
type Jokyo = {
	-- 交戦中の部隊の ID
	kosen: { [string]: boolean },
	-- 苦戦している味方部隊の ID
	kusen: { [string]: boolean },
	-- 倒れていない上忍に率いられた部隊の ID（上忍の丸が上に重なるので、状態の印を丸の外まで出す）
	large: { [string]: boolean },
	-- 詳細の段に出している武将の輪で囲む印の ID（部隊を率いる上忍は率いる部隊 ID、ほかは上忍と首領の
	-- Minimap.joninChumokuIdOf）
	chumoku: { [string]: boolean },
	-- 苦戦の縁を赤くする間か（KusenBlink 秒ごとに切り替える）
	blink: boolean,
}

-- 見ている対象の詳細の1段の行
type Dan = {
	panel: Frame,
	-- 左端の軍の色の帯
	stripe: Frame,
	-- 1行目（「◆」と名前）と札、2行目（状態）、3行目の兵力と士気（部隊を失った上忍は「部隊なし」）
	butai: TextLabel,
	fuda: TextLabel,
	jotai: TextLabel,
	heisu: TextLabel,
	shiki: TextLabel,
}

-- 見ている対象の詳細。上段（味方軍）と下段（敵軍）の段を入れる枠
type Shosai = {
	panel: Frame,
	-- タッチの配置で縮める倍率
	scaler: UIScale,
	dan: { [Gun.Gun]: Dan },
}

type Gui = {
	screen: ScreenGui,
	panel: Frame,
	-- 北の印
	north: TextLabel,
	-- 層の名前から引く、層の Frame
	layers: { [string]: Frame },
	shosai: Shosai,
}

local gui: Gui
-- 段に出している対象の上に出す、ワールドの印（#119）。透明な小さい部品に「◆」の BillboardGui を付けて、対象の位置へ動かす。
-- 段ごとに1つ
type WorldMark = {
	part: Part,
	billboard: BillboardGui,
}
local worldMarks: { [Gun.Gun]: WorldMark }
-- ワールドの印の高さを決める、地面を探す光線（自分と仲間のキャラクターと印の部品は通り抜ける）
local markRay = RaycastParams.new()
markRay.FilterType = Enum.RaycastFilterType.Exclude
-- 詳細の2段の対象の選び方の状態（ChumokuNidan.next）と、最後に選んだときの候補 ID から引く候補の武将
local nidanState: ChumokuNidan.State = ChumokuNidan.newState()
local nidanKoho: { [string]: ChumokuNidan.Koho } = {}
-- 今の配置で詳細を出せるか（TouchLayout が置けないとした画面では出さない）と、省スペースの2段にするか
local shosaiPlaceable = true
local shosaiCompact = false
-- 今の配置の字の出し方（MinimapMoji）。タッチの配置か、戦闘の画面の倍率、字を絞るか
local mojiHaichi = { touch = false, scale = 1, shibori = false }
-- 札を前に置いた向き（MinimapMoji.haichiOf）
local mojiMae: { [string]: number } = {}
-- 測った文の幅（太さ・大きさ・文から引く）と、その件数
local measured: { [string]: number } = {}
local measuredCount = 0

-- 層の下の name の Frame。無ければ create で作って置く
local function childOf(layer: Frame, name: string, create: () -> Frame): Frame
	local existing = layer:FindFirstChild(name)
	if existing and existing:IsA("Frame") then
		return existing
	end
	local created = create()
	created.Name = name
	created.Parent = layer
	return created
end

-- 層の下で、今回描かなかった Frame を消す
local function removeUnseen(layer: Frame, seen: { [string]: boolean })
	for _, child in layer:GetChildren() do
		if not seen[child.Name] then
			child:Destroy()
		end
	end
end

-- 地図の中の字を、今の配置の出し方にする。字を絞る画面では隠し、絞らないタッチの配置では読める下限まで上げる。PC は size のまま
local function setMoji(label: TextLabel, size: number)
	label.Visible = not mojiHaichi.shibori
	label.TextSize = MinimapMoji.mojiSizeOf(size, mojiHaichi.touch, mojiHaichi.scale)
end

-- 出撃したステージの区画の範囲。まだ届いていなければ nil
local function viewOf(): View?
	local center = workspace:GetAttribute(Minimap.CENTER_ATTRIBUTE)
	local size = workspace:GetAttribute(Minimap.SIZE_ATTRIBUTE)
	if typeof(center) ~= "Vector2" or typeof(size) ~= "Vector2" then
		return nil
	end
	local scale = Minimap.scaleOf(size.X, size.Y, MAP_SIZE)
	if scale <= 0 then
		return nil
	end
	return { centerX = center.X, centerZ = center.Y, scale = scale }
end

local function drawField(view: View)
	local size = workspace:GetAttribute(Minimap.SIZE_ATTRIBUTE) :: Vector2
	local field = childOf(gui.layers.Field, "Kukaku", function()
		return Ui.create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			BackgroundColor3 = FIELD_COLOR,
			BorderSizePixel = 0,
		}, { Ui.create("UICorner", { CornerRadius = UDim.new(0, 4) }) })
	end)
	field.Size = UDim2.fromOffset(size.X * view.scale, size.Y * view.scale)
end

-- ReplicatedStorage の下のフォルダの子（無ければ空）
local function configsOf(folderName: string): { Instance }
	local folder = ReplicatedStorage:FindFirstChild(folderName)
	return if folder then folder:GetChildren() else {}
end

-- 地図の上の位置（ピクセル）
local function mapPoint(view: View, position: Vector2): (number, number)
	return Minimap.toMap(position.X, position.Y, view.centerX, view.centerZ, view.scale, MAP_SIZE)
end

-- 軍の色の丸。dot は直径（ピクセル）
local function newDot(dot: number, children: { Instance }?): Frame
	local list: { Instance } = { Ui.create("UICorner", { CornerRadius = UDim.new(0.5, 0) }) }
	for _, child in children or {} do
		table.insert(list, child)
	end
	return Ui.create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(dot, dot),
		BorderSizePixel = 0,
	}, list)
end

-- 支配エリアを軍の色の薄い円で描く
local function drawShihaiArea(view: View)
	local layer = gui.layers.ShihaiArea
	local seen: { [string]: boolean } = {}
	for _, config in configsOf(SHIHAI_AREA_FOLDER) do
		local gun = config:GetAttribute("Gun")
		local position = config:GetAttribute("Position")
		local radius = config:GetAttribute("Radius")
		if not Gun.isGun(gun) or typeof(position) ~= "Vector2" or type(radius) ~= "number" then
			continue
		end
		seen[config.Name] = true
		local circle = childOf(layer, config.Name, function()
			local created = newDot(0)
			created.BackgroundTransparency = 0.78
			return created
		end)
		local px, py = mapPoint(view, position)
		local diameter = radius * 2 * view.scale
		circle.Position = UDim2.fromOffset(px, py)
		circle.Size = UDim2.fromOffset(diameter, diameter)
		circle.BackgroundColor3 = Colors.Gun[gun :: Gun.Gun]
	end
	removeUnseen(layer, seen)
end

-- 線分を1本描く。container の下の name の Frame を使い回す
local function drawSegment(container: Frame, name: string, ax: number, ay: number, bx: number, by: number): Frame
	local segment = childOf(container, name, function()
		return Ui.create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			BorderSizePixel = 0,
		})
	end)
	local dx, dy = bx - ax, by - ay
	segment.Position = UDim2.fromOffset((ax + bx) / 2, (ay + by) / 2)
	local haba = MinimapMoji.senHabaOf(LINE_WIDTH, mojiHaichi.shibori, mojiHaichi.scale)
	segment.Size = UDim2.fromOffset(math.sqrt(dx * dx + dy * dy), haba)
	segment.Rotation = math.deg(math.atan2(dy, dx))
	return segment
end

-- つながりを経由点をたどる線で描く。入っている兵站線の軍の色、どちらにも入っていなければ灰色。塞がれたつながりは薄くする
local function drawTsunagari(view: View)
	local layer = gui.layers.Tsunagari
	local centers: { [string]: Vector2 } = {}
	for _, config in configsOf(KYOTEN_FOLDER) do
		local position = config:GetAttribute("Position")
		if typeof(position) == "Vector2" then
			centers[config.Name] = position
		end
	end
	local seen: { [string]: boolean } = {}
	for _, config in configsOf(TSUNAGARI_FOLDER) do
		local kyotenA = config:GetAttribute("KyotenA")
		local kyotenB = config:GetAttribute("KyotenB")
		local from = if type(kyotenA) == "string" then centers[kyotenA] else nil
		local to = if type(kyotenB) == "string" then centers[kyotenB] else nil
		if not from or not to then
			continue
		end
		local points: { Vector2 } = { from }
		local count = config:GetAttribute("KeiyutenCount")
		for index = 1, if type(count) == "number" then count else 0 do
			local point = config:GetAttribute(`Keiyuten{index}`)
			if typeof(point) == "Vector2" then
				table.insert(points, point)
			end
		end
		table.insert(points, to)
		local gun = config:GetAttribute("Heitansen")
		local blocked = config:GetAttribute("BlockedMikatagun") == true or config:GetAttribute("BlockedTekigun") == true
		local color = if Gun.isGun(gun) then Colors.Gun[gun :: Gun.Gun] else NEUTRAL_LINE_COLOR
		local transparency = if blocked then 0.7 elseif Gun.isGun(gun) then 0.1 else 0.4
		local heitanDake = config:GetAttribute("HeitanDake") == true
		seen[config.Name] = true
		local container = childOf(layer, config.Name, function()
			return Ui.create("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
		end)
		local segments: { [string]: boolean } = {}
		for index = 1, #points - 1 do
			local ax, ay = mapPoint(view, points[index])
			local bx, by = mapPoint(view, points[index + 1])
			local segment = drawSegment(container, tostring(index), ax, ay, bx, by)
			segment.BackgroundColor3 = color
			segment.BackgroundTransparency = transparency
			-- 兵站だけのつながり（歩けない。#159）は細い線にする
			if heitanDake then
				segment.Size = UDim2.fromOffset(segment.Size.X.Offset, math.max(1, segment.Size.Y.Offset / 2))
			end
			segments[tostring(index)] = true
		end
		removeUnseen(container, segments)
	end
	removeUnseen(layer, seen)
end

-- 見ている対象の輪。白い輪の上に、詳細の見出しとワールドの印と同じ「◆」を添える。size は輪の直径（ピクセル）
local function newChumokuRing(size: number): Frame
	return Ui.create("Frame", {
		Name = "Ring",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(size, size),
		BackgroundTransparency = 1,
		Visible = false,
		ZIndex = 1,
	}, {
		Ui.create("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
		Ui.create("UIStroke", { Color = CHUMOKU_COLOR, Thickness = 1.5 }),
		Ui.text({
			Name = "Mark",
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 0, 1),
			Size = UDim2.fromOffset(CHUMOKU_MARK_SIZE, CHUMOKU_MARK_SIZE),
			Font = Ui.Font.Heavy,
			TextSize = CHUMOKU_MARK_SIZE - 1,
			TextColor3 = CHUMOKU_COLOR,
			TextStrokeTransparency = 0.2,
			TextXAlignment = Enum.TextXAlignment.Center,
			Text = CHUMOKU_MARK,
		}),
	})
end

-- 輪の上の「◆」を、今の配置の出し方にする（setMoji）
local function setRingMark(ring: Frame)
	local mark = ring:FindFirstChild("Mark") :: TextLabel?
	if mark then
		setMoji(mark, CHUMOKU_MARK_SIZE - 1)
		mark.Size = UDim2.fromOffset(mark.TextSize + 1, mark.TextSize + 1)
	end
end

local function newKyoten(): Frame
	return Ui.create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		BorderSizePixel = 0,
	}, {
		Ui.create("UICorner", { CornerRadius = UDim.new(0, 2) }),
		Ui.create("UIStroke", { Name = "Stroke" }),
		Ui.text({
			Name = "Label",
			Size = UDim2.fromScale(1, 1),
			Font = Ui.Font.Heavy,
			TextSize = MinimapMoji.KYOTEN_MOJI,
			TextStrokeTransparency = 0.4,
			TextXAlignment = Enum.TextXAlignment.Center,
			Text = "",
		}),
		-- 文字を絞る画面の、注目の拠点の四角の輪
		Ui.create("Frame", {
			Name = "Ring",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(1, RING_PAD_KYOTEN, 1, RING_PAD_KYOTEN),
			BackgroundTransparency = 1,
			Visible = false,
		}, {
			Ui.create("UICorner", { CornerRadius = UDim.new(0, 2) }),
			Ui.create("UIStroke", { Color = CHUMOKU_COLOR, Thickness = 1.5 }),
		}),
	})
end

-- 今の目標の対象の印 dot（将の丸か拠点の四角）に、丸い強調の輪（始めの大きさは size）を重ねて出す。輪は印の子なので、
-- 描き直しで印が動けば今の位置を追う。見え方は Mokuhyo.maruJotaiOf（輪が広がりながら薄れるのをくり返す。どの輪も同じ
-- 時計で、拍がそろう）。秒数では終わらず（#234）、輪か印が消されるまで回る（awaseMokuhyoMaru が対象から外れた輪を消し、
-- 印が消えれば（対象が倒れた・ミニマップを隠した）一緒に消える）。Tween は作らず、輪 1 つに回す処理は 1 つ
local function playMokuhyoMaru(dot: Frame, size: number)
	local stroke = Ui.create("UIStroke", {
		Color = MOKUHYO_MARU_COLOR,
		Thickness = Config.Mokuhyo.MaruFutosa,
	}) :: UIStroke
	local maru = Ui.create("Frame", {
		Name = "MokuhyoMaru",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(size, size),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Parent = dot,
	}, {
		Ui.create("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
		stroke,
	}) :: Frame
	task.spawn(function()
		while maru.Parent do
			local jotai = Mokuhyo.maruJotaiOf(os.clock())
			local okisa = size * jotai.bairitsu
			maru.Size = UDim2.fromOffset(okisa, okisa)
			stroke.Transparency = 1 - jotai.koi
			RunService.RenderStepped:Wait()
		end
	end)
end

-- 印 dot の丸い強調を、今の目標のまだ済んでいない対象か（dasu）に合わせる。対象になったら出し、対象から外れたら
-- （済んだ・段が進んだ）その時に消す。出している対象の ID は deteiru に足す（層の確認用の Attribute に書く）
local function awaseMokuhyoMaru(dot: Frame, dasu: boolean, size: number, deteiru: { string })
	local maru = dot:FindFirstChild("MokuhyoMaru")
	if dasu then
		if not maru then
			playMokuhyoMaru(dot, size)
		end
		table.insert(deteiru, dot.Name)
	elseif maru then
		maru:Destroy()
	end
end

-- 層 layer の確認用の Attribute の MokuhyoMaru に、丸い強調を出している対象 ids（ID の順。「,」でつなぐ。無ければ nil）を書く
local function kakuMokuhyoMaru(layer: Frame, ids: { string })
	table.sort(ids)
	local text: string? = if #ids > 0 then table.concat(ids, ",") else nil
	if layer:GetAttribute("MokuhyoMaru") ~= text then
		layer:SetAttribute("MokuhyoMaru", text)
	end
end

-- 拠点でない所を示す目標の点（#668・#702）。丸い強調は呼ぶ側が重ねる
local function newMokuhyoTen(): Frame
	return Ui.create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(MOKUHYO_ICHI_DOT, MOKUHYO_ICHI_DOT),
		BackgroundColor3 = MOKUHYO_MARU_COLOR,
		BorderSizePixel = 0,
	}, { Ui.create("UICorner", { CornerRadius = UDim.new(0.5, 0) }) })
end

-- 拠点と本陣を軍の色で描く。本陣は白い縁と「本」、兵糧庫は「糧」、孤立した拠点は薄く塗って「孤」を出す。字を絞る画面では、
-- 字を隠して（注目の拠点の字は札で出す）、兵糧庫を金の縁にし、注目の拠点を白い四角の輪で囲む
local function drawKyoten(view: View, mokuhyo: { [string]: boolean })
	local layer = gui.layers.Kyoten
	local seen: { [string]: boolean } = {}
	local maruDeteiru: { string } = {}
	-- 拠点からずれた所へ向かう目標（#668）の丸は、拠点の印でなく、その所の点に出す
	local zure = MokuhyoKanri.taishoIchi()
	local zureDasu = false
	local chumoku: { [string]: boolean } = {}
	if mojiHaichi.shibori then
		for _, id in LabelSentakuController.chumokuKyotenOf() do
			chumoku[id] = true
		end
	end
	for _, config in configsOf(KYOTEN_FOLDER) do
		local gun = config:GetAttribute("Gun")
		local position = config:GetAttribute("Position")
		local size = config:GetAttribute("Size")
		if not Gun.isGun(gun) or typeof(position) ~= "Vector2" or typeof(size) ~= "Vector2" then
			continue
		end
		local honjin = config:GetAttribute("Honjin") == true
		local koritsu = config:GetAttribute("Koritsu") == true
		local hyoroko = config:GetAttribute("NeverIsolated") == true
		seen[config.Name] = true
		local frame = childOf(layer, config.Name, newKyoten)
		local px, py = mapPoint(view, position)
		local yaw = config:GetAttribute("Yaw")
		frame.Position = UDim2.fromOffset(px, py)
		frame.Size =
			UDim2.fromOffset(math.max(size.X * view.scale, KYOTEN_MIN), math.max(size.Y * view.scale, KYOTEN_MIN))
		frame.Rotation = if type(yaw) == "number" then yaw else 0
		frame.BackgroundColor3 = Colors.Gun[gun :: Gun.Gun]
		frame.BackgroundTransparency = if koritsu then 0.55 else 0.1
		local label = frame:FindFirstChild("Label") :: TextLabel?
		if label then
			label.Text = MinimapMoji.kyotenMojiOf(honjin, hyoroko, koritsu)
			setMoji(label, MinimapMoji.KYOTEN_MOJI)
		end
		local stroke = frame:FindFirstChild("Stroke") :: UIStroke?
		if stroke then
			local fuchi = KYOTEN_FUCHI[MinimapMoji.kyotenFuchiOf(honjin, hyoroko, mojiHaichi.shibori)]
			stroke.Color = fuchi.color
			stroke.Thickness = fuchi.thickness
			stroke.Transparency = fuchi.transparency
		end
		local ring = frame:FindFirstChild("Ring") :: Frame?
		if ring then
			ring.Visible = chumoku[config.Name] == true
		end
		-- 今の目標の対象の拠点（落とす砦・たどり着く砦と脱出地点）なら、将と同じ丸い強調を重ねる。輪の始めの
		-- 大きさは、拠点の四角の大きさによらず首領の丸と同じ（どの拠点でも伊賀1 の輪と同じ広がり方に見せる）
		local taisho = mokuhyo[config.Name] == true
		zureDasu = zureDasu or (taisho and zure ~= nil)
		awaseMokuhyoMaru(frame, taisho and zure == nil, SHURYO_DOT, maruDeteiru)
	end
	if zure and zureDasu then
		local ten = childOf(layer, "MokuhyoIchi", newMokuhyoTen)
		seen.MokuhyoIchi = true
		ten.Position = UDim2.fromOffset(mapPoint(view, zure))
		awaseMokuhyoMaru(ten, true, SHURYO_DOT, maruDeteiru)
	end
	-- まだ火のついていない所（#702）
	for id in mokuhyo do
		local ichi = if seen[id] then nil else HiTsukeKanri.ichiOf(id)
		if ichi then
			local ten = childOf(layer, id, newMokuhyoTen)
			seen[id] = true
			ten.Position = UDim2.fromOffset(mapPoint(view, Vector2.new(ichi.X, ichi.Z)))
			awaseMokuhyoMaru(ten, true, SHURYO_DOT, maruDeteiru)
		end
	end
	removeUnseen(layer, seen)
	kakuMokuhyoMaru(layer, maruDeteiru)
end

-- 部隊の Attribute から、交戦中の部隊・苦戦している味方部隊・上忍に率いられた部隊を集める（段に出す対象は後で決める）
local function jokyoOf(): Jokyo
	local kosen: { [string]: boolean } = {}
	local kusen: { [string]: boolean } = {}
	for _, config in configsOf(BUTAI_FOLDER) do
		if type(config:GetAttribute("Kosen")) == "string" then
			kosen[config.Name] = true
		end
		if config:GetAttribute("Gun") == PLAYER_GUN and config:GetAttribute("Kusen") == true then
			kusen[config.Name] = true
		end
	end
	local large: { [string]: boolean } = {}
	for _, config in configsOf(JONIN_FOLDER) do
		local butai = config:GetAttribute("Butai")
		local health = config:GetAttribute("Health")
		if type(butai) == "string" and type(health) == "number" and health > 0 then
			large[butai] = true
		end
	end
	return {
		kosen = kosen,
		kusen = kusen,
		large = large,
		chumoku = {},
		blink = math.floor(os.clock() / Config.Minimap.KusenBlink) % 2 == 0,
	}
end

-- 交戦の×の棒。cross の中心に、rotation 度回して置く
local function newCrossBar(name: string, rotation: number): Frame
	return Ui.create("Frame", {
		Name = name,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(CROSS_LENGTH, CROSS_WIDTH),
		Rotation = rotation,
		BackgroundColor3 = KOSEN_COLOR,
		BorderSizePixel = 0,
	}, { Ui.create("UIStroke", { Color = OUTLINE_COLOR, Thickness = 1, Transparency = 0.2 }) })
end

-- 部隊の点。状態の印（進軍の三角・交戦の×・苦戦の「!」・段に出している対象の輪）を子に持ち、描き直すときに出し分ける
local function newButai(): Frame
	local rows: { Instance } = {}
	for index, width in ARROW_ROWS do
		table.insert(
			rows,
			Ui.create("Frame", {
				Name = tostring(index),
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.new(0.5, 0, 0, (index - 1) * ARROW_ROW),
				Size = UDim2.fromOffset(width, ARROW_ROW),
				BorderSizePixel = 0,
			})
		)
	end
	-- 上を向いた三角。向かう先の向き（北から時計回りの度）だけ回す
	local arrow = Ui.create("Frame", {
		Name = "Arrow",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(ARROW_ROWS[#ARROW_ROWS], #ARROW_ROWS * ARROW_ROW),
		BackgroundTransparency = 1,
		Visible = false,
		ZIndex = 2,
	}, rows)
	local cross = Ui.create("Frame", {
		Name = "Cross",
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(0, 0),
		BackgroundTransparency = 1,
		Visible = false,
		ZIndex = 2,
	}, { newCrossBar("A", 45), newCrossBar("B", -45) })
	local alert = Ui.create("Frame", {
		Name = "Alert",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(ALERT_SIZE, ALERT_SIZE),
		BackgroundColor3 = KUSEN_COLOR,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 3,
	}, {
		Ui.create("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
		Ui.create("UIStroke", { Color = OUTLINE_COLOR, Thickness = 1 }),
		Ui.text({
			Name = "Mark",
			Size = UDim2.fromScale(1, 1),
			Font = Ui.Font.Heavy,
			TextSize = ALERT_MOJI,
			TextXAlignment = Enum.TextXAlignment.Center,
			Text = "!",
		}),
	})
	-- 段に出している対象の輪。三角と×の下に重ねる
	local ring = newChumokuRing(RING_SIZE)
	return newDot(BUTAI_DOT, { Ui.create("UIStroke", { Name = "Stroke" }), ring, arrow, cross, alert })
end

-- 部隊の点の下の状態の印を、今の状態に合わせて出し分ける
local function drawButaiJotai(dot: Frame, config: Instance, gun: Gun.Gun, jokyo: Jokyo)
	local large = jokyo.large[config.Name] == true
	local engaged = jokyo.kosen[config.Name] == true
	local alerted = jokyo.kusen[config.Name] == true
	local stroke = dot:FindFirstChild("Stroke") :: UIStroke?
	if stroke then
		stroke.Color = if alerted and jokyo.blink then KUSEN_COLOR elseif engaged then KOSEN_COLOR else OUTLINE_COLOR
		stroke.Thickness = if engaged then 2 else 1
	end
	-- 進軍は、向かう先へ向けた三角を点の前に出す
	local arrow = dot:FindFirstChild("Arrow") :: Frame?
	local muki = config:GetAttribute("Muki")
	if arrow then
		local shingun = config:GetAttribute("Jotai") == "Shingun" and type(muki) == "number"
		arrow.Visible = shingun
		if shingun then
			local facing = muki :: number
			local angle = math.rad(facing)
			local offset = if large then ARROW_OFFSET_LARGE else ARROW_OFFSET
			arrow.Position = UDim2.new(0.5, math.sin(angle) * offset, 0.5, -math.cos(angle) * offset)
			arrow.Rotation = facing
			local color = Colors.Gun[gun]:Lerp(Color3.new(1, 1, 1), ARROW_LIGHTEN)
			for _, row in arrow:GetChildren() do
				if row:IsA("Frame") then
					row.BackgroundColor3 = color
				end
			end
		end
	end
	-- 交戦は黄色い×
	local cross = dot:FindFirstChild("Cross") :: Frame?
	if cross then
		cross.Visible = engaged
		local length = if large then CROSS_LENGTH_LARGE else CROSS_LENGTH
		for _, bar in cross:GetChildren() do
			if bar:IsA("Frame") then
				bar.Size = UDim2.fromOffset(length, CROSS_WIDTH)
			end
		end
	end
	-- 苦戦は赤い丸の「!」を右上に添える
	local alert = dot:FindFirstChild("Alert") :: Frame?
	if alert then
		alert.Visible = alerted
		local offset = if large then ALERT_OFFSET_LARGE else ALERT_OFFSET
		alert.Position = UDim2.new(0.5, offset, 0.5, -offset)
		local mark = alert:FindFirstChild("Mark") :: TextLabel?
		if mark then
			setMoji(mark, ALERT_MOJI)
		end
	end
	-- 段に出している部隊は白い輪で囲む
	local ring = dot:FindFirstChild("Ring") :: Frame?
	if ring then
		ring.Visible = jokyo.chumoku[config.Name] == true
		local size = if large then RING_SIZE_LARGE else RING_SIZE
		ring.Size = UDim2.fromOffset(size, size)
		setRingMark(ring)
	end
end

-- 部隊を軍の色の点で描き、状態を形で添える（drawButaiJotai）。潜んでいる伏兵部隊はサーバーが複製しないので出ない
local function drawButai(view: View, jokyo: Jokyo)
	local layer = gui.layers.Butai
	local seen: { [string]: boolean } = {}
	for _, config in configsOf(BUTAI_FOLDER) do
		local gun = config:GetAttribute("Gun")
		local position = config:GetAttribute("Position")
		if not Gun.isGun(gun) or typeof(position) ~= "Vector2" then
			continue
		end
		seen[config.Name] = true
		local dot = childOf(layer, config.Name, newButai)
		local px, py = mapPoint(view, position)
		dot.Position = UDim2.fromOffset(px, py)
		dot.BackgroundColor3 = Colors.Gun[gun :: Gun.Gun]
		drawButaiJotai(dot, config, gun :: Gun.Gun, jokyo)
	end
	removeUnseen(layer, seen)
end

-- 仕掛けた秘計の×の棒。×の枠の中心に、rotation 度回して置く
local function newBatsuBar(name: string, rotation: number): Frame
	return Ui.create("Frame", {
		Name = name,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(BATSU_LENGTH, BATSU_WIDTH),
		Rotation = rotation,
		BackgroundColor3 = BATSU_COLOR,
		BorderSizePixel = 0,
	}, {
		Ui.create("UIStroke", { Color = OUTLINE_COLOR, Thickness = 1, Transparency = BATSU_STROKE_TRANSPARENCY }),
	})
end

-- 仕掛けた秘計の×。棒2本と、強調で大きくする UIScale を持つ透明の枠
local function newBatsu(): Frame
	return Ui.create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(BATSU_SIZE, BATSU_SIZE),
		BackgroundTransparency = 1,
	}, {
		Ui.create("UIScale", { Name = "Scale" }),
		newBatsuBar("A", 45),
		newBatsuBar("B", -45),
	})
end

-- 爆破罠が爆発した×を、強調を始めた時刻 at（サーバーの時計）から Shikake.kyochoOf の見え方で1回だけ強調し、終わったら隠す。
-- 消すのはサーバー（ShikakeKyochoTime 秒の後に複製を外す）で、次に描き直すときに Frame も消える
local function playKyocho(batsu: Frame, at: number)
	batsu:SetAttribute("Kyocho", true)
	local scaler = batsu:FindFirstChild("Scale") :: UIScale?
	local bars: { Frame } = {}
	for _, child in batsu:GetChildren() do
		if child:IsA("Frame") then
			child.BackgroundColor3 = BATSU_KYOCHO_COLOR
			table.insert(bars, child)
		end
	end
	task.spawn(function()
		while batsu.Parent do
			local scale, transparency = Shikake.kyochoOf(workspace:GetServerTimeNow() - at)
			if not scale or not transparency then
				break
			end
			if scaler then
				scaler.Scale = scale
			end
			for _, bar in bars do
				bar.BackgroundTransparency = transparency
				local stroke = bar:FindFirstChildOfClass("UIStroke")
				if stroke then
					stroke.Transparency = math.max(transparency, BATSU_STROKE_TRANSPARENCY)
				end
			end
			RunService.RenderStepped:Wait()
		end
		batsu.Visible = false
	end)
end

-- 味方軍が仕掛けた秘計（潜んでいる伏兵・爆破罠）の場所を白い×で描く。爆発した×は1回だけ強調する（playKyocho）
local function drawShikake(view: View)
	local layer = gui.layers.Shikake
	local seen: { [string]: boolean } = {}
	for _, config in configsOf(Shikake.FOLDER) do
		local position = config:GetAttribute(Shikake.POSITION_ATTRIBUTE)
		if typeof(position) ~= "Vector2" then
			continue
		end
		seen[config.Name] = true
		local batsu = childOf(layer, config.Name, newBatsu)
		local px, py = mapPoint(view, position)
		batsu.Position = UDim2.fromOffset(px, py)
		local at = config:GetAttribute(Shikake.KYOCHO_ATTRIBUTE)
		if type(at) == "number" and batsu:GetAttribute("Kyocho") ~= true then
			playKyocho(batsu, at)
		end
	end
	removeUnseen(layer, seen)
end

-- 部隊の飛び道具の射線（#402）。策の側が出すと決めている間（Tobidogu.MINIMAP_ATTRIBUTE が true）だけ、今狙っている帯を
-- 線で描く（撃つ時刻まで）。帯の知らせは地面の帯（ShasenController）と同じ Attribute
local function drawShasen(view: View)
	local layer = gui.layers.Shasen
	local seen: { [string]: boolean } = {}
	local shirase = ReplicatedStorage:FindFirstChild(Tobidogu.FOLDER)
	if shirase and shirase:GetAttribute(Tobidogu.MINIMAP_ATTRIBUTE) == true then
		local now = workspace:GetServerTimeNow()
		local iro = Config.Tobidogu.Obi.MinimapIro
		for index, obi in Tobidogu.obiOf(shirase:GetAttribute(Tobidogu.SHASEN_ATTRIBUTE)) do
			if obi.utsuAt > now then
				local name = tostring(index)
				seen[name] = true
				local ax, ay = mapPoint(view, Vector2.new(obi.x1, obi.z1))
				local bx, by = mapPoint(view, Vector2.new(obi.x2, obi.z2))
				drawSegment(layer, name, ax, ay, bx, by).BackgroundColor3 = Color3.fromRGB(iro[1], iro[2], iro[3])
			end
		end
	end
	removeUnseen(layer, seen)
end

-- 上忍と首領を軍の色の丸に頭文字を添えて描く。首領は大きく、率いる部隊が交戦中なら黄色い縁、
-- 率いる味方部隊が苦戦していれば赤と黄色に切り替わる縁。倒れた上忍は出さない。字を絞る画面では頭文字を隠す（段に出す武将の字は札で出す）
local function drawJonin(view: View, jokyo: Jokyo, mokuhyo: { [string]: boolean })
	local layer = gui.layers.Jonin
	local seen: { [string]: boolean } = {}
	local maruDeteiru: { string } = {}
	for _, config in configsOf(JONIN_FOLDER) do
		local gun = config:GetAttribute("Gun")
		local position = config:GetAttribute("Position")
		local health = config:GetAttribute("Health")
		if not Gun.isGun(gun) or typeof(position) ~= "Vector2" or type(health) ~= "number" or health <= 0 then
			continue
		end
		local shuryo = config:GetAttribute("Shuryo") == true
		seen[config.Name] = true
		local dot = childOf(layer, config.Name, function()
			local size = if shuryo then SHURYO_DOT else JONIN_DOT
			return newDot(size, {
				Ui.create("UIStroke", { Name = "Stroke" }),
				newChumokuRing(size + RING_PAD_JONIN),
				Ui.text({
					Name = "Initial",
					Size = UDim2.fromScale(1, 1),
					Font = Ui.Font.Heavy,
					TextSize = if shuryo then MinimapMoji.KYOTEN_MOJI else INITIAL_MOJI,
					TextStrokeTransparency = 0.4,
					TextXAlignment = Enum.TextXAlignment.Center,
					Text = Characters.initialOf(config.Name),
				}),
			})
		end)
		local px, py = mapPoint(view, position)
		dot.Position = UDim2.fromOffset(px, py)
		dot.BackgroundColor3 = Colors.Gun[gun :: Gun.Gun]
		local butai = config:GetAttribute("Butai")
		local engaged = type(butai) == "string" and jokyo.kosen[butai] == true
		local alerted = type(butai) == "string" and jokyo.kusen[butai] == true
		local stroke = dot:FindFirstChild("Stroke") :: UIStroke?
		if stroke then
			stroke.Color = if alerted and jokyo.blink
				then KUSEN_COLOR
				elseif engaged then KOSEN_COLOR
				else Color3.new(1, 1, 1)
			stroke.Thickness = if engaged or shuryo then 2 else 1
		end
		-- 部隊を率いない上忍と首領を段に出しているときは、部隊と同じ白い輪と「◆」で囲む
		local ring = dot:FindFirstChild("Ring") :: Frame?
		if ring then
			ring.Visible = jokyo.chumoku[Minimap.joninChumokuIdOf(config.Name)] == true
			setRingMark(ring)
		end
		local initial = dot:FindFirstChild("Initial") :: TextLabel?
		if initial then
			-- 頭文字は今の言語で引く（言語が変わったら、次の描き直しで替わる。#392）
			local moji = Characters.initialOf(config.Name)
			if initial.Text ~= moji then
				initial.Text = moji
			end
			setMoji(initial, if shuryo then MinimapMoji.KYOTEN_MOJI else INITIAL_MOJI)
		end
		-- 今の目標の対象の将なら、丸い強調を重ねる（済んでいない対象の全部に。倒れている間は印ごと出ない）
		awaseMokuhyoMaru(dot, mokuhyo[config.Name] == true, if shuryo then SHURYO_DOT else JONIN_DOT, maruDeteiru)
	end
	removeUnseen(layer, seen)
	kakuMokuhyoMaru(layer, maruDeteiru)
end

local function newMember(isSelf: boolean): Frame
	local dot = if isSelf then SELF_DOT else MEMBER_DOT
	local color = if isSelf then SELF_COLOR else MEMBER_COLOR
	return Ui.create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(dot, dot),
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		ZIndex = if isSelf then 2 else 1,
	}, {
		-- 字を絞る画面で、印を下限より小さくしない倍率（MinimapMoji.memberScaleOf）
		Ui.create("UIScale", { Name = "Scale" }),
		-- 形（丸か菱形）は applyKatachi が大きさ・角・回転で当てる
		Ui.create("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
		Ui.create("UIStroke", { Color = OUTLINE_COLOR, Thickness = 1 }),
		-- 向きの針。丸の中心から向きの方へ伸ばす（回転は針の中心で行うので、中心を針の長さの半分だけずらす）
		Ui.create("Frame", {
			Name = "Needle",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(NEEDLE_WIDTH, NEEDLE_LENGTH),
			BackgroundColor3 = color,
			BorderSizePixel = 0,
		}),
	})
end

-- プレイヤーの位置と向き。自分は自分のキャラクターから、仲間はサーバーが書いた Attribute から読む。無ければ nil
local function memberPose(target: Player): (Vector2?, number)
	if target == player then
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if humanoid and root and humanoid.Health > 0 then
			local look = root.CFrame.LookVector
			return Vector2.new(root.Position.X, root.Position.Z), Minimap.facingOf(look.X, look.Z)
		end
		return nil, 0
	end
	local position = target:GetAttribute(Minimap.POSITION_ATTRIBUTE)
	local facing = target:GetAttribute(Minimap.FACING_ATTRIBUTE)
	if typeof(position) ~= "Vector2" then
		return nil, 0
	end
	return position, if type(facing) == "number" then facing else 0
end

-- 自分か仲間の印の地図の上の位置と、大きさ（倍率を掛けた印の端から端まで。丸は直径、菱形は対角線）。縁に寄せた印が
-- 地図の外で切れないよう、中心から端までの長さだけ内側に収める
local function memberPoint(view: View, position: Vector2, isSelf: boolean): (number, number, number)
	local px, py = mapPoint(view, position)
	local katachi = MinimapMoji.memberKatachiOf(isSelf, mojiHaichi.shibori)
	local hankei = MinimapMoji.memberHankeiOf(katachi, if isSelf then SELF_DOT else MEMBER_DOT)
		* MinimapMoji.memberScaleOf(mojiHaichi.shibori, mojiHaichi.scale)
	px, py = Minimap.clampToMap(px, py, MAP_SIZE, hankei + 1)
	return px, py, hankei * 2
end

-- 印の形を当てる（MinimapMoji.memberKatachiOf。文字を絞る画面の仲間だけ菱形）。菱形は角を丸めない四角を 45 度回したもので、
-- 塗りと縁は丸と同じ。形は Attribute の Katachi（Maru・Hishi）で読める。返すのは印の回転（度）
local function applyKatachi(frame: Frame, isSelf: boolean): number
	local katachi = MinimapMoji.memberKatachiOf(isSelf, mojiHaichi.shibori)
	local hishi = katachi == "Hishi"
	if frame:GetAttribute("Katachi") ~= katachi then
		local hen = MinimapMoji.memberHenOf(katachi, if isSelf then SELF_DOT else MEMBER_DOT)
		frame.Size = UDim2.fromOffset(hen, hen)
		frame.Rotation = if hishi then 45 else 0
		local corner = frame:FindFirstChildOfClass("UICorner")
		if corner then
			corner.CornerRadius = if hishi then UDim.new(0, 0) else UDim.new(0.5, 0)
		end
		frame:SetAttribute("Katachi", katachi)
	end
	return if hishi then 45 else 0
end

-- 自分か仲間の印を 1 つ描く
local function drawMember(
	view: View,
	layer: Frame,
	name: string,
	position: Vector2,
	facing: number,
	isSelf: boolean,
	bairitsu: number
)
	local frame = childOf(layer, name, function()
		return newMember(isSelf)
	end)
	local kaiten = applyKatachi(frame, isSelf)
	local px, py = memberPoint(view, position, isSelf)
	frame.Position = UDim2.fromOffset(px, py)
	local scaler = frame:FindFirstChild("Scale") :: UIScale?
	if scaler then
		scaler.Scale = bairitsu
	end
	local needle = frame:FindFirstChild("Needle") :: Frame?
	if needle then
		-- 針は印の子なので、印を回した分だけ戻す（菱形でも向きは北から時計回りのまま）
		local angle = math.rad(facing - kaiten)
		needle.Rotation = facing - kaiten
		needle.Position = UDim2.new(0.5, math.sin(angle) * NEEDLE_LENGTH / 2, 0.5, -math.cos(angle) * NEEDLE_LENGTH / 2)
	end
end

-- 自分と仲間の位置と向きを描く。窓口の SetNiseNakama が書いた仮の仲間（確認用。Nise1、Nise2…）も仲間の印で足す
local function drawMembers(view: View)
	local layer = gui.layers.Members
	local seen: { [string]: boolean } = {}
	local bairitsu = MinimapMoji.memberScaleOf(mojiHaichi.shibori, mojiHaichi.scale)
	for _, target in Players:GetPlayers() do
		local position, facing = memberPose(target)
		if not position then
			continue
		end
		seen[target.Name] = true
		drawMember(view, layer, target.Name, position, facing, target == player, bairitsu)
	end
	if memberPose(player) then
		for index, point in Minimap.niseNakamaOf(player:GetAttribute(Minimap.NISE_NAKAMA_ATTRIBUTE)) do
			local name = `Nise{index}`
			seen[name] = true
			drawMember(view, layer, name, Vector2.new(point.x, point.z), 0, false, bairitsu)
		end
	end
	removeUnseen(layer, seen)
end

-- 文字列の Attribute。無いか文字列でなければ nil
local function stringOf(instance: Instance, name: string): string?
	local value = instance:GetAttribute(name)
	return if type(value) == "string" then value else nil
end

-- ReplicatedStorage の下のフォルダの、name の子。無ければ nil
local function configOf(folderName: string, name: string?): Instance?
	local folder = ReplicatedStorage:FindFirstChild(folderName)
	return if folder and name then folder:FindFirstChild(name) else nil
end

-- 詳細の2段の対象を決める（ChumokuNidan.next）。候補は両軍の武将（倒れていない上忍と首領）で、候補 ID は将の
-- Minimap.joninChumokuIdOf（率いる部隊が替わっても同じ将を追う。#119 の PM判断 2026-10-23 21:14）。部隊を率いる上忍（上忍の
-- Attribute の Butai の部隊が届いている）は率いる部隊の位置と交戦の相手で、部隊を率いない上忍（単騎）と首領は上忍の位置で選ぶ。拠点は候補に入れず、範囲だけを同じ地点の交戦相手を決めるのに渡す。
-- 向きと近さ（注目にする距離も）は自分のキャラクターの位置から測る（ズームでカメラが前後しても候補を変えない。キャラクターが
-- いなければ（倒れている間など）カメラの位置から測る）。窓口の SetChumoku で決めた武将がいればそれを注目にする。段ごとの候補 ID を返す
local function chooseNidan(): ChumokuNidan.Dan
	local kohoList: { ChumokuNidan.Koho } = {}
	for _, config in configsOf(JONIN_FOLDER) do
		local gun = config:GetAttribute("Gun")
		local position = config:GetAttribute("Position")
		local health = config:GetAttribute("Health")
		if not Gun.isGun(gun) or typeof(position) ~= "Vector2" or type(health) ~= "number" or health <= 0 then
			continue
		end
		local butaiId = stringOf(config, "Butai")
		local butai = configOf(BUTAI_FOLDER, butaiId)
		local butaiPosition = if butai then butai:GetAttribute("Position") else nil
		local at: Vector2 = if typeof(butaiPosition) == "Vector2" then butaiPosition else position
		local led = butai ~= nil and typeof(butaiPosition) == "Vector2"
		table.insert(kohoList, {
			id = Minimap.joninChumokuIdOf(config.Name),
			joninId = config.Name,
			gun = gun :: Gun.Gun,
			x = at.X,
			z = at.Y,
			butai = if led then butaiId else nil,
			kosen = if led and butai then stringOf(butai, "Kosen") else nil,
		})
	end
	local kyotenList: { ChumokuNidan.Kyoten } = {}
	for _, config in configsOf(KYOTEN_FOLDER) do
		local position = config:GetAttribute("Position")
		local size = config:GetAttribute("Size")
		local yaw = config:GetAttribute("Yaw")
		if typeof(position) == "Vector2" and typeof(size) == "Vector2" then
			table.insert(kyotenList, {
				id = config.Name,
				x = position.X,
				z = position.Y,
				sizeX = size.X,
				sizeZ = size.Y,
				yaw = if type(yaw) == "number" then yaw else 0,
			})
		end
	end
	local camera = workspace.CurrentCamera
	if not camera then
		return nidanState.dan
	end
	local eye = camera.CFrame.Position
	local look = camera.CFrame.LookVector
	local selfPosition = memberPose(player)
	local pinned = player:GetAttribute(Minimap.CHUMOKU_ATTRIBUTE)
	nidanState = ChumokuNidan.next(nidanState, {
		kohoList = kohoList,
		kyotenList = kyotenList,
		originX = if selfPosition then selfPosition.X else eye.X,
		originZ = if selfPosition then selfPosition.Y else eye.Z,
		lookX = look.X,
		lookZ = look.Z,
		pinned = if type(pinned) == "string" then pinned else nil,
		now = os.clock(),
	})
	table.clear(nidanKoho)
	for _, koho in kohoList do
		nidanKoho[koho.id] = koho
	end
	local describe = ChumokuNidan.describe(nidanState)
	if player:GetAttribute(NIDAN_ATTRIBUTE) ~= describe then
		player:SetAttribute(NIDAN_ATTRIBUTE, describe)
	end
	return nidanState.dan
end

-- Configuration の Attribute を名前で引く関数（ButaiJotai が詳細の様子を読む）。Configuration が無ければ nil
local function attributesOf(config: Instance?): ButaiJotai.Attributes?
	if not config then
		return nil
	end
	return function(name: string): any
		return config:GetAttribute(name)
	end
end

-- 詳細の文の幅（設計の大きさのピクセル。ShosaiWaku の並べ方に渡す）。太字は Ui.Font.Bold、本文は Ui.Font.Body で1行に書いた幅
local function measure(text: string, size: number, futosa: ShosaiWaku.Futosa): number
	local key = `{futosa}|{size}|{text}`
	local width = measured[key]
	if width then
		return width
	end
	if measuredCount >= MEASURE_CACHE_MAX then
		table.clear(measured)
		measuredCount = 0
	end
	local font = if futosa == "Bold" then Ui.Font.Bold else Ui.Font.Body
	width = TextService:GetTextSize(text, size, font, MEASURE_BOUNDS).X
	measured[key] = width
	measuredCount += 1
	return width
end

-- 詳細の1つの文を、並べ方の欄（ran。無ければ隠す）に置いて書く
local function placeLabel(label: TextLabel, ran: ShosaiWaku.Ran?, text: string)
	if not ran then
		label.Visible = false
		label.Text = ""
		return
	end
	label.Position = UDim2.fromOffset(ran.x, ran.y)
	label.Size = UDim2.fromOffset(ran.width, ran.height)
	label.TextSize = ran.textSize
	label.Text = text
	label.Visible = true
end

-- 詳細の1段に、決めた文を書く（部隊・部隊を失った上忍・首領で同じ書き方）。kosen は交戦中の部隊か（2行目を黄色にする）。
-- 並べ方と字の大きさは ShosaiWaku.kumiOf（測った文の幅で決める。省スペースの2段では2行目を出さない）
local function writeDan(dan: Dan, gun: Gun.Gun, text: ButaiJotai.Shosai, kosen: boolean)
	local kumi = ShosaiWaku.kumiOf(text, measure, shosaiCompact)
	placeLabel(dan.butai, kumi.butai, text.name)
	placeLabel(dan.fuda, kumi.fuda, text.fuda or "")
	dan.fuda.BackgroundColor3 = FUDA_IRO[text.fudaKind or "Owari"]
	placeLabel(dan.jotai, kumi.jotai, text.jotai or "")
	dan.jotai.TextColor3 = if kosen then KOSEN_COLOR else HOSOKU_TEXT_COLOR
	placeLabel(dan.heisu, kumi.heiryoku, text.heisu)
	placeLabel(dan.shiki, kumi.shiki, text.shiki)
	dan.stripe.BackgroundColor3 = Colors.Gun[gun]
	dan.panel.Size = UDim2.fromOffset(ShosaiWaku.WIDTH, kumi.height)
	dan.panel.Visible = true
end

-- 段に出す武将 koho（ChumokuNidan の候補）の文を、Attribute から読んで書く。部隊を率いる上忍は率いる部隊と上忍と交戦の相手の
-- Attribute、部隊を率いない上忍は上忍の Attribute（サーバーが #102 の判断で書く動き・理由・行き先）、首領は首領の Attribute と
-- 軍全体の士気から。書けたか（武将がいて、Attribute が届いていたか）を返す
local function writeDanOf(dan: Dan, gun: Gun.Gun, koho: ChumokuNidan.Koho): boolean
	local butai = koho.butai
	if butai then
		local config = configOf(BUTAI_FOLDER, butai)
		local attributes = attributesOf(config)
		local input = if config and attributes
			then ButaiJotai.shosaiInputOf(
				config.Name,
				attributes,
				attributesOf(configOf(JONIN_FOLDER, stringOf(config, "Jonin"))),
				attributesOf(configOf(BUTAI_FOLDER, stringOf(config, "Kosen"))),
				workspace:GetServerTimeNow()
			)
			else nil
		if not input then
			return false
		end
		writeDan(dan, gun, ButaiJotai.shosaiOf(input), input.jotai == "Kosen")
		return true
	end
	local config = configOf(JONIN_FOLDER, koho.joninId)
	local attributes = attributesOf(config)
	if not config or not attributes then
		return false
	end
	if config:GetAttribute("Shuryo") == true then
		local state = ReplicatedStorage:FindFirstChild(SHIKI_STATE)
		local gunShiki = if state then state:GetAttribute(koho.gun) else nil
		local input = ButaiJotai.shuryoShosaiInputOf(
			koho.joninId,
			attributes,
			if type(gunShiki) == "number" then gunShiki else nil
		)
		if not input then
			return false
		end
		writeDan(dan, gun, ButaiJotai.shuryoShosaiOf(input), false)
		return true
	end
	local input = ButaiJotai.joninShosaiInputOf(koho.joninId, attributes)
	if not input then
		return false
	end
	writeDan(dan, gun, ButaiJotai.joninShosaiOf(input), false)
	return true
end

-- 詳細の2段を書く。対象の無い段と、書けなかった段は隠す（下段を繰り上げない）。両段とも出さないか、今の配置で出せなければ
-- 詳細ごと隠す
local function drawShosai(dan: ChumokuNidan.Dan)
	local shosai = gui.shosai
	local shown = false
	for _, gun in ChumokuNidan.DAN_JUN do
		local waku = shosai.dan[gun]
		local id = dan[gun]
		local koho = if id then nidanKoho[id] else nil
		if shosaiPlaceable and koho and writeDanOf(waku, gun, koho) then
			shown = true
		else
			waku.panel.Visible = false
		end
	end
	shosai.panel.Visible = shown
end

-- 段に出している武将の上（部隊を率いる上忍は率いる部隊の位置）に「◆」を出す（段ごとに1つ）。高さは、その位置の地面（自分と
-- 仲間のキャラクターと印の部品は通り抜ける）から ChumokuMarkHeight 上。武将がいなければ消す
local function drawWorldMarks(dan: ChumokuNidan.Dan)
	local filter: { Instance } = {}
	for _, mark in worldMarks do
		table.insert(filter, mark.part)
	end
	for _, target in Players:GetPlayers() do
		if target.Character then
			table.insert(filter, target.Character)
		end
	end
	markRay.FilterDescendantsInstances = filter
	for gun, mark in worldMarks do
		local id = dan[gun]
		local koho = if id then nidanKoho[id] else nil
		if not koho then
			mark.billboard.Enabled = false
			continue
		end
		local hit = workspace:Raycast(Vector3.new(koho.x, 400, koho.z), Vector3.new(0, -800, 0), markRay)
		local ground = if hit then hit.Position.Y else 0
		mark.part.Position = Vector3.new(koho.x, ground + Config.Minimap.ChumokuMarkHeight, koho.z)
		mark.billboard.Enabled = true
	end
end

-- 字を絞る画面の札。軍の色の四角に、見ている対象の輪と同じ白い縁で字を出す
local function newMojiFuda(): Frame
	return Ui.create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		BorderSizePixel = 0,
	}, {
		Ui.create("UICorner", { CornerRadius = UDim.new(0, FUDA_CORNER) }),
		Ui.create("UIStroke", { Color = CHUMOKU_COLOR, Thickness = 1 }),
		Ui.text({
			Name = "Moji",
			Size = UDim2.fromScale(1, 1),
			Font = Ui.Font.Heavy,
			TextStrokeTransparency = 0.4,
			TextXAlignment = Enum.TextXAlignment.Center,
			Text = "",
		}),
	})
end

-- 字を絞る画面で、注目の武将（段に出す武将。注目が先）と注目の拠点の字だけを札で出す（MinimapMoji.haichiOf）。絞らない画面では札を消す
local function drawMojiFuda(view: View, dan: ChumokuNidan.Dan)
	local layer = gui.layers.Moji
	local seen: { [string]: boolean } = {}
	local mae = mojiMae
	mojiMae = {}
	local kohoList: { MinimapMoji.Koho } = {}
	local yokeList: { MinimapMoji.Yoke } = {}
	local iro: { [string]: Color3 } = {}
	if mojiHaichi.shibori then
		for _, id in MinimapMoji.junOf(nidanState.chumoku.current, dan) do
			local koho = nidanKoho[id]
			if koho then
				local px, py = mapPoint(view, Vector2.new(koho.x, koho.z))
				table.insert(kohoList, {
					id = id,
					moji = Characters.initialOf(koho.joninId),
					x = px,
					y = py,
					hankei = RING_SIZE_LARGE / 2,
				})
				table.insert(yokeList, { x = px, y = py, size = JONIN_DOT })
				iro[id] = Colors.Gun[koho.gun]
			end
		end
		for _, id in LabelSentakuController.chumokuKyotenOf() do
			local config = configOf(KYOTEN_FOLDER, id)
			if config then
				local gun = config:GetAttribute("Gun")
				local position = config:GetAttribute("Position")
				if Gun.isGun(gun) and typeof(position) == "Vector2" then
					local px, py = mapPoint(view, position)
					table.insert(kohoList, {
						id = id,
						moji = MinimapMoji.kyotenMojiOf(
							config:GetAttribute("Honjin") == true,
							config:GetAttribute("NeverIsolated") == true,
							config:GetAttribute("Koritsu") == true
						),
						x = px,
						y = py,
						hankei = 0,
					})
					iro[id] = Colors.Gun[gun :: Gun.Gun]
				end
			end
		end
		for _, target in Players:GetPlayers() do
			local position = memberPose(target)
			if position then
				local px, py, dot = memberPoint(view, position, target == player)
				table.insert(yokeList, { x = px, y = py, size = dot })
			end
		end
		local mojiSize, hako = MinimapMoji.fudaOf(mojiHaichi.scale)
		for _, fuda in MinimapMoji.haichiOf(kohoList, yokeList, MAP_SIZE, mojiHaichi.scale, mae) do
			seen[fuda.id] = true
			mojiMae[fuda.id] = fuda.muki
			local frame = childOf(layer, fuda.id, newMojiFuda)
			frame.Position = UDim2.fromOffset(fuda.x, fuda.y)
			frame.Size = UDim2.fromOffset(hako, hako)
			frame.BackgroundColor3 = iro[fuda.id]
			local label = frame:FindFirstChild("Moji") :: TextLabel?
			if label then
				label.TextSize = mojiSize
				label.Text = fuda.moji
			end
		end
	end
	removeUnseen(layer, seen)
end

-- 描いた中身を片付ける
local function clearDrawn()
	for _, name in DRAWN_LAYERS do
		gui.layers[name]:ClearAllChildren()
	end
	-- 印ごと丸い強調も消えたので、確認用の Attribute も空にする
	kakuMokuhyoMaru(gui.layers.Kyoten, {})
	kakuMokuhyoMaru(gui.layers.Jonin, {})
	gui.shosai.panel.Visible = false
	for _, mark in worldMarks do
		mark.billboard.Enabled = false
	end
	nidanState = ChumokuNidan.newState()
	table.clear(nidanKoho)
	table.clear(mojiMae)
	player:SetAttribute(NIDAN_ATTRIBUTE, nil)
end

-- Roblox 標準のプレイヤー一覧を出すか消す。読み込み直後は失敗することがあるので、通るまでやり直す
local function setPlayerList(enabled: boolean)
	task.spawn(function()
		for _ = 1, 20 do
			local ok = pcall(function()
				StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, enabled)
			end)
			if ok then
				return
			end
			task.wait(0.5)
		end
		warn("MinimapController: 標準のプレイヤー一覧を切り替えられなかった")
	end)
end

local function redraw()
	local view = viewOf()
	if not view then
		clearDrawn()
		return
	end
	local jokyo = jokyoOf()
	local dan = chooseNidan()
	for _, id in dan do
		-- 部隊を率いる上忍は率いる部隊の点、ほかは上忍と首領の丸を輪で囲む
		local koho = nidanKoho[id]
		if koho then
			jokyo.chumoku[koho.butai or Minimap.joninChumokuIdOf(koho.joninId)] = true
		end
	end
	-- 今の目標のまだ済んでいない対象（戦場の光と同じ集合。描き直しごとに 1 回だけ読む。#234）
	local mokuhyo: { [string]: boolean } = {}
	for _, id in MokuhyoKanri.hikariTaisho() do
		mokuhyo[id] = true
	end
	drawField(view)
	drawShihaiArea(view)
	drawTsunagari(view)
	drawKyoten(view, mokuhyo)
	drawShikake(view)
	drawShasen(view)
	drawButai(view, jokyo)
	drawJonin(view, jokyo, mokuhyo)
	drawMembers(view)
	drawMojiFuda(view, dan)
	drawShosai(dan)
	drawWorldMarks(dan)
end

-- 詳細の1つの文。位置・大きさ・字の大きさは書くとき（writeDan）に ShosaiWaku の並べ方で決める
local function shosaiLabel(name: string, font: Enum.Font, color: Color3, props: { [string]: any }?): TextLabel
	local label = Ui.text({
		Name = name,
		Font = font,
		TextSize = ShosaiWaku.TEXT_MIN,
		TextColor3 = color,
		TextStrokeTransparency = 0.5,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Text = "",
	})
	for key, value in props or {} do
		(label :: any)[key] = value
	end
	return label
end

-- 詳細の1段。名前は軍（Mikatagun・Tekigun）。3行（2行目を出さなければ2行を上下の真ん中に）で出す（中の並べ方は writeDan）
local function buildDan(name: Gun.Gun): Dan
	-- 1行目。ミニマップの輪とワールドの印と同じ「◆」を頭に付けた名前で、見ている対象の詳細だと分かるようにする。
	-- 白の太字にして、一段弱い色の2行目（状態）と士気、太字の数字の見た目の兵力と読み分けさせる
	local butai = shosaiLabel("Butai", Ui.Font.Bold, Ui.Color.Text)
	-- 苦戦と交戦終了と軍団の状態の札。名前の行の右端に出す
	local fuda = shosaiLabel("Fuda", Ui.Font.Bold, Ui.Color.Text, {
		BackgroundColor3 = KUSEN_COLOR,
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		TextStrokeTransparency = 1,
		TextXAlignment = Enum.TextXAlignment.Center,
		Visible = false,
	})
	Ui.create("UICorner", { CornerRadius = UDim.new(0, 4), Parent = fuda })
	local jotai = shosaiLabel("Jotai", Ui.Font.Body, HOSOKU_TEXT_COLOR)
	-- 3行目。左に兵力（#182 の太字の数字の見た目）、右に士気。大きさの違う字の下の線をそろえるよう、下端に寄せる
	local heisu = shosaiLabel("Heisu", Ui.Font.Bold, Ui.Color.Text, { TextYAlignment = Enum.TextYAlignment.Bottom })
	HudIsho.kinMoji(heisu, HEIRYOKU_RINKAKU)
	local shiki = shosaiLabel("Shiki", Ui.Font.Body, HOSOKU_TEXT_COLOR, {
		TextXAlignment = Enum.TextXAlignment.Right,
		TextYAlignment = Enum.TextYAlignment.Bottom,
	})
	-- 左端の軍の色の帯（固定札と同じ幅。内側の左の余白に収め、文に重ねない。段の角の丸みからはみ出さないよう、上下を
	-- 丸みの分だけあける）
	local stripe: Frame = Ui.create("Frame", {
		Name = "Stripe",
		Position = UDim2.fromOffset(0, DAN_CORNER),
		Size = UDim2.new(0, DAN_STRIPE_WIDTH, 1, -DAN_CORNER * 2),
		BackgroundColor3 = Colors.Gun[name],
		BorderSizePixel = 0,
	})
	local panel: Frame = Ui.create("Frame", {
		Name = name,
		Size = UDim2.fromOffset(ShosaiWaku.WIDTH, ShosaiWaku.HEIGHT),
		BackgroundColor3 = BACKGROUND_COLOR,
		BackgroundTransparency = 0.15,
		BorderSizePixel = 0,
		Visible = false,
	}, {
		Ui.create("UICorner", { CornerRadius = UDim.new(0, DAN_CORNER) }),
		HudIsho.fuchi(FUCHI_THICKNESS, FUCHI_TRANSPARENCY),
		stripe,
		butai,
		fuda,
		jotai,
		heisu,
		shiki,
	})
	return {
		panel = panel,
		stripe = stripe,
		butai = butai,
		fuda = fuda,
		jotai = jotai,
		heisu = heisu,
		shiki = shiki,
	}
end

-- 見ている対象の詳細。ミニマップの下に、上段（味方軍）と下段（敵軍）の段を縦に積む（置き方は placeShosai）。
-- 枠そのものは透明で、段ごとに地と縁を描く
local function buildShosai(): Shosai
	local scaler: UIScale = Ui.create("UIScale", { Name = "TouchScale" })
	local dan: { [Gun.Gun]: Dan } = {}
	local children: { Instance } = { scaler }
	for _, gun in ChumokuNidan.DAN_JUN do
		dan[gun] = buildDan(gun)
		table.insert(children, dan[gun].panel)
	end
	local panel: Frame = Ui.create("Frame", {
		Name = "Shosai",
		Size = UDim2.fromOffset(ShosaiWaku.WIDTH, ShosaiWaku.nidanHeightOf(false)),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Visible = false,
	}, children)
	return { panel = panel, scaler = scaler, dan = dan }
end

-- 段の位置と、2段の枠の大きさ（省スペースの2段かで変わる）。下段の位置は上段を出さないときも同じ
local function placeDan()
	local shosai = gui.shosai
	shosai.panel.Size = UDim2.fromOffset(ShosaiWaku.WIDTH, ShosaiWaku.nidanHeightOf(shosaiCompact))
	shosai.dan.Mikatagun.panel.Position = UDim2.fromOffset(0, 0)
	shosai.dan.Tekigun.panel.Position = UDim2.fromOffset(0, ShosaiWaku.gedanTopOf(shosaiCompact))
end

-- 詳細を置く。タッチの配置では TouchLayout が決めた位置（設計の大きさに戦闘の画面の倍率を掛ける）と倍率（読める下限で
-- 止めた倍率）と形（省スペースの2段か）にし、置けないとした画面では出さない。そうでなければミニマップの下に縮めずに出し、
-- 安全な範囲の実際の大きさと秘計の枚の数で TouchLayout.pcButaiShosaiOf が決めた形にする（置けないとした窓では出さない）。
-- スマホの小さい画面（Ui.isSumaho）とタブレット（Ui.isTablet）では、どちらの配置でも TouchLayout が置かないので出さない
-- （#119 の PM判断 2026-10-24 13:41・2026-10-31。確かめる用に、詳細の枠の Attribute の Sumaho と Tablet に書く）。
-- 形は次に描き直すときに段の中へ当てる
local function placeShosai()
	local shosai = gui.shosai
	local sumaho = Ui.isSumaho()
	local tablet = Ui.isTablet()
	shosai.panel:SetAttribute("Sumaho", sumaho)
	shosai.panel:SetAttribute("Tablet", tablet)
	local layout = Ui.touchLayout()
	local placement = layout.placement
	if layout.active and placement then
		local rect = placement.butaiShosai
		shosaiPlaceable = rect ~= nil
		shosaiCompact = placement.butaiShosaiCompact
		if rect then
			shosai.panel.AnchorPoint = Vector2.zero
			shosai.panel.Position = UDim2.fromOffset(rect.x * placement.scale, rect.y * placement.scale)
			shosai.scaler.Scale = placement.butaiShosaiScale
		else
			shosai.panel.Visible = false
		end
		placeDan()
		return
	end
	-- 右下の HUD は、持ち込んだ秘計の数だけ枚を出す（HUDController）
	local size = Ui.realSafeAreaSize()
	local hikeiCount = #Hikei.decodeList(player:GetAttribute(Hikei.MOCHIKOMI_ATTRIBUTE))
	local rect, compact = TouchLayout.pcButaiShosaiOf(size.X, size.Y, hikeiCount, sumaho, tablet)
	shosaiPlaceable = rect ~= nil
	shosaiCompact = compact
	shosai.panel.AnchorPoint = Vector2.new(1, 0)
	shosai.panel.Position = UDim2.new(1, -Ui.Minimap.Right, 0, Ui.Minimap.Top + Ui.Minimap.Size + SHOSAI_GAP)
	shosai.scaler.Scale = 1
	if not shosaiPlaceable then
		shosai.panel.Visible = false
	end
	placeDan()
end

local function buildGui(): Gui
	local layers: { [string]: Frame } = {}
	local layerFrames: { Instance } = {}
	for index, name in LAYERS do
		local layer: Frame = Ui.create("Frame", {
			Name = name,
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			ZIndex = index,
		})
		layers[name] = layer
		table.insert(layerFrames, layer)
	end
	local map = Ui.create("Frame", {
		Name = "Map",
		Position = UDim2.fromOffset(PADDING, PADDING),
		Size = UDim2.fromOffset(MAP_SIZE, MAP_SIZE),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
	}, layerFrames)
	-- 北の印。地図の上端の真ん中に出す
	local north: TextLabel = Ui.text({
		Name = "Label",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.fromOffset(20, 16),
		Font = Ui.Font.Bold,
		TextSize = Ui.TextSize.Small,
		TextStrokeTransparency = 0.3,
		TextXAlignment = Enum.TextXAlignment.Center,
		MojiKey = "Minimap.North",
		Parent = layers.North,
	})
	local panel = Ui.create("Frame", {
		Name = "Panel",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -Ui.Minimap.Right, 0, Ui.Minimap.Top),
		Size = UDim2.fromOffset(Ui.Minimap.Size, Ui.Minimap.Size),
		BackgroundColor3 = BACKGROUND_COLOR,
		BackgroundTransparency = 0.15,
		BorderSizePixel = 0,
	}, {
		Ui.create("UICorner", { CornerRadius = UDim.new(0, 8) }),
		HudIsho.fuchi(FUCHI_THICKNESS, FUCHI_TRANSPARENCY),
		map,
	})
	local shosai = buildShosai()
	local screen = Ui.screenGui("Minimap", Ui.Layer.Minimap, { panel, shosai.panel })
	screen.Enabled = false
	Ui.fitTouchLayout(panel)
	return { screen = screen, panel = panel, north = north, layers = layers, shosai = shosai }
end

-- 今の配置の字の出し方を決める（MinimapMoji.shiboruOf）。地図の中身は次に描き直すときに当てる。確かめる用に、枠の Attribute の
-- MojiShibori に書く
local function placeMoji()
	local layout = Ui.touchLayout()
	mojiHaichi = {
		touch = layout.active,
		scale = layout.scale,
		shibori = MinimapMoji.shiboruOf(layout.active, layout.scale),
	}
	gui.panel:SetAttribute("MojiShibori", mojiHaichi.shibori)
	setMoji(gui.north, MinimapMoji.KYOTEN_MOJI)
end

-- 段に出している対象のワールドの印（段ごとに1つ）。workspace.ChumokuMejirushi の下に軍の名前で置く。作ったときは出さない
local function buildWorldMark(gun: Gun.Gun, parent: Instance): WorldMark
	local billboard: BillboardGui = Ui.create("BillboardGui", {
		Name = "Mark",
		Size = UDim2.fromOffset(WORLD_MARK_SIZE, WORLD_MARK_SIZE),
		AlwaysOnTop = true,
		LightInfluence = 0,
		MaxDistance = Config.Minimap.ChumokuMarkMaxDistance,
		Enabled = false,
	}, {
		Ui.text({
			Name = "Label",
			Size = UDim2.fromScale(1, 1),
			Font = Ui.Font.Heavy,
			TextSize = WORLD_MARK_SIZE - 4,
			TextColor3 = CHUMOKU_COLOR,
			TextStrokeTransparency = 0,
			TextXAlignment = Enum.TextXAlignment.Center,
			Text = CHUMOKU_MARK,
		}),
	})
	local part: Part = Ui.create("Part", {
		Name = gun,
		Anchored = true,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		Transparency = 1,
		Size = Vector3.new(0.2, 0.2, 0.2),
	}, { billboard })
	part.Parent = parent
	return { part = part, billboard = billboard }
end

-- 詳細の段に出している武将のキャラクター ID（上忍と首領の ID）。上段・下段の順で、出していない段は入れない。
-- 頭上の名札の重なりで、段に出している武将の名前を先に残すのに使う（NafudaZurashiController。#119）
function MinimapController.chumokuListOf(): { string }
	local list: { string } = {}
	for _, gun in ChumokuNidan.DAN_JUN do
		local id = nidanState.dan[gun]
		local koho = if id then nidanKoho[id] else nil
		if koho then
			table.insert(list, koho.joninId)
		end
	end
	return list
end

function MinimapController.start()
	gui = buildGui()
	local markFolder = Instance.new("Folder")
	markFolder.Name = "ChumokuMejirushi"
	markFolder.Parent = workspace
	worldMarks = {}
	for _, gun in ChumokuNidan.DAN_JUN do
		worldMarks[gun] = buildWorldMark(gun, markFolder)
	end
	placeShosai()
	placeMoji()
	Ui.onTouchLayoutChanged(function()
		placeShosai()
		placeMoji()
	end)
	-- PC の配置で置けるかは、窓の大きさと秘計の枚の数で変わる
	Ui.onSafeAreaChanged(placeShosai)
	player:GetAttributeChangedSignal(Hikei.MOCHIKOMI_ATTRIBUTE):Connect(placeShosai)

	-- 渡される PartyState は、続けて届いたときに最新でないことがあるので、最新の写しで決める
	local misebaKakushi = false
	local function refreshVisible()
		local state = PartyClient.get()
		local me = PartyClient.me()
		local sento = BattleStatus.isVisible(
			if state then state.phase else nil,
			me == nil or me.waiting,
			EventSceneController.isPlaying()
		)
		-- 見せ場の間（#674）は地図だけを隠し、標準の参加者の一覧は出さない（間のうちに戦闘が終わったら出す）
		local visible = sento and not MisebaMa.isChu()
		if visible == gui.screen.Enabled then
			if misebaKakushi and not sento then
				misebaKakushi = false
				setPlayerList(true)
			end
			return
		end
		misebaKakushi = sento and not visible
		if visible then
			-- 出す前に描き直し、前のステージの地図を一瞬でも見せない。失敗しても出し、次の間隔で描き直す
			local ok, err = pcall(redraw)
			if not ok then
				warn(`MinimapController: ミニマップを描けなかった: {err}`)
			end
		else
			clearDrawn()
		end
		gui.screen.Enabled = visible
		setPlayerList(not sento)
	end

	PartyClient.changed:Connect(refreshVisible)
	EventSceneController.started:Connect(refreshVisible)
	EventSceneController.stopped:Connect(refreshVisible)
	MisebaMa.changed:Connect(refreshVisible)
	refreshVisible()

	task.spawn(function()
		while true do
			task.wait(Config.Minimap.UpdateInterval)
			if gui.screen.Enabled then
				-- 1回の失敗で描き直しが止まらないよう、失敗は警告にして次の間隔で続ける
				local ok, err = pcall(redraw)
				if not ok then
					warn(`MinimapController: ミニマップを描き直せなかった: {err}`)
				end
			end
		end
	end)
end

return MinimapController
