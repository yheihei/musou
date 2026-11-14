--!strict
-- 秘計の知らせ。Remotes.NotifyHikei を受けて、画面の右端に秘計の名前と、誰の秘計がどうなったかを出す。
-- 発動・打ち消し・期限切れは発動者の軍の色、失敗（本人にだけ届く）は灰色の帯を付ける。
-- 文は ReplicatedStorage.Shared.HikeiNotice、出しておく秒数は Config.luau の Hikei 節の NoticeTime にある。
-- 上忍の一時退避・再出撃・撤退と敵将の撃破の知らせ（Remotes.NotifyGundan。#181 の PM判断 2026-10-21 20:14）も、同じ並びに
-- 同じ枠と秒数で、上忍の軍の色の帯を付けて出す（文は ReplicatedStorage.Shared.GundanNotice。見出しは「{名前}が一時退避」の
-- 形で長くなるので、枠の幅に入らなければ添える文の大きさまで縮める。添える文の無い敵将の撃破「{名前}を撃破！」は、見出しを
-- 枠の高さの真ん中に置く）。軍団の知らせには、プレイヤーの側から見た良報（敵将の一時退避・予備兵なしと味方の再出撃。拠点の
-- 制圧の法螺貝 Seiatsu）か悪報（味方将の一時退避・予備兵なし・撤退と敵の再出撃。拠点の陥落の太鼓 Kanraku）の音を添え、
-- 再起できない敵将の最終撃破には専用の短い金属音を添える（#138 の PM判断 2026-10-22・2026-10-23 20:10。判断と間隔は
-- HokokuOtoKanri。同じ撃破の続きと続けて届いた同じ系統の知らせは鳴らさず、戦闘の出撃メンバーでない間（GekihaHyoji.isActive）も
-- 鳴らさない。撃破したプレイヤーの台詞はサーバーの UchitoriService が戦闘中の台詞で出す）
-- 途中で着いた将の鼓舞の士気の知らせ（Remotes.NotifyShiki。「敵の士気が上昇！」。#184 の PM判断追記 2026-11-10）も、同じ並びに
-- 同じ枠と秒数で、士気を上げた軍の色の帯を付けて見出しだけで出す（文は ReplicatedStorage.Shared.ShikiNotice。到着の台詞の
-- 順番待ちとは別の場所）。確認用に、List の Attribute に出した回数（ShikiShiraseKaisu）と最後の文（SaigoShikiShirase）を書く
-- 目標の指示（#184 の PM判断 2026-11-11。「アウンを撃破せよ！」「アトザを撃破せよ！」。MokuhyoKanri の teijiSareta）も、同じ並びに
-- 同じ枠と秒数で、金の帯と見出しだけで出し、効果音（Mokuhyo.OTO）を添える。ほかの知らせが続いても押し出さず（件数に数えない）、
-- 戦闘の出撃メンバーの間から外れたら（決着・リザルト）、枠をすぐ消して音を止め、ミニマップの丸い強調もやめさせる。
-- 確認用に、List の Attribute に出した回数（MokuhyoKaisu）と最後の文（SaigoMokuhyo）を、枠の Attribute の Mokuhyo に対象の将を書く
--
-- - 枠は #182 の HUD の一時の知らせの意匠（墨の地・角の丸み 4・薄い金属の縁。HudIsho.shirase）で、戦闘中の台詞と同じ系統に
--   そろえる（HUD 監査の 17）。消すときは地・帯・文字と一緒に縁も薄くする
-- - 右端の上寄り（ミニマップの左）に縦に積む。画面の上部の会話の枠（戦闘中の台詞。KaiwaMado）を出している間は、枠の下へ寄せる。新しい知らせを上に出す
-- - 右上のミニマップ（Ui.Minimap）と重ならないよう、ミニマップの左に、ミニマップの上端から積む
--   （ミニマップの下に積むと、低い画面で右下の HUD と重なるため）
-- - 出しておけるのは MAX_NOTICES 件まで。超えたら古いものから消す
-- - 入力を受け取らない表示だけなので、出している間も操作はそのまま
-- - 発動の知らせ（どちらの軍の秘計でも）には、秘計の発動の効果音（HikeiHatsudo）を添える（良報・悪報の音に替えない）。
--   鳴らしたことを HokokuOtoKanri に知らせ、少しの間、良報・悪報の音を重ねない。秘計のほかの知らせ・拠点の制圧の知らせ
--   （制圧の音は BattleStatusController が鳴らす）・撃破の札の枠には、ここでは音を足さない
-- - タッチの配置（スマホの戦闘の操作ボタンを出している間）では、画面の大きさに合わせて並びごと縮める（Ui.fitTouchLayout）。
--   ただし一番小さい文字（Detail の Ui.TextSize.Small）が読める下限（Config.luau の SmallScreen 節の MinTextSize）を
--   下回るほどは縮めず（TouchLayout.hikeiNoticeScaleOf）、その分、出しておく件数を Config.luau の TouchControls 節の
--   HikeiNoticeMax までにし、左の秘計の枚に近づく画面では幅を狭める（Ui.touchLayout の placement の hikeiNoticeWidth）。
--   操作ボタンは並びの下に置く（ReplicatedStorage.Shared.TouchLayout）
-- - 会話の枠の下へ寄せた秘計の知らせ（発動・打ち消し・期限切れ・失敗）がタッチの操作ボタンに掛かる画面だけ、その知らせの右端を
--   操作ボタンの手前までに絞り、文字の大きさと全文を保って折り返す（#144 の PM判断 2026-11-13 19:56 の 1。決まりは
--   ReplicatedStorage.Shared.HikeiNoticeOrikaeshi）。並びの枠は動かさず、知らせだけを並びの左端にそろえて狭める。掛からない
--   画面と、折り返しても入らない画面は今のまま。上忍の軍団・士気・目標の指示・拠点の制圧の知らせと撃破の札の枠は絞らない
--   （見出しを幅に合わせて縮める・飾りが幅で決まるため）。確認用に、List の Attribute の SaigoOrikaeshi に、並びのいちばん上の
--   秘計の知らせの最後の結果を書く（出したときに絞らなければ Nashi、入らなければ「Hairanai 理由」、絞ったら「Shiboru 幅x高さ
--   （並びの単位） 見出しの行数/添える文の行数 いちばん近い操作ボタン:間 | 実描画の幅x高さ 見出しと添える文の TextBounds の
--   高さ TextFits いちばん近い操作ボタン:間」。会話の枠や知らせが消えても、次の結果まで残す）
--   絞るのは、見出し（秘計の名前）が 1 行で入る幅を残せるときだけ（残らなければ「Hairanai Midashi」）。添える文は文の区切り
--   （HikeiNotice.detailKugiriOf）で折り返す（#144 の PM判断 2026-11-14 の a）。絞って出した次のコマに、実描画で見出しか
--   添える文が入りきっていなければ（TextFits が false。見積もりと実描画は 1〜2 行ずれることがある）、その幅で絞るのをやめて
--   元の幅へ戻し、絞っても入らない知らせと同じに扱う（「Hairanai Jitsu」。字を切らない）
-- - 絞っても入らない知らせ（Hairanai）は、並びに 1 件だけのとき、次の置き場所「上部の戦況の帯の下・会話の枠の上」（SenkyoShita。
--   #144 の PM判断 2026-11-14 09:00。HikeiNoticeOrikaeshi.senkyoShitaOf）を確かめ、戦況・会話・ミニマップ・詳細・固定札・
--   操作ボタン・移動スティックを出す範囲のどれにも掛からず、画面（安全な範囲）の中に元の文字の大きさで全文が入るときだけそこへ
--   移す（別の枠 Betsu へ付け替える。2 件目が出たら並びへ戻す）。置けるのは、会話の枠が左上の秘計の枚の下へ回って間が空く画面
--   （持ち込み 2〜3 枚の幅 560〜770 など。並びの枠は 4 件ぶんの高さで会話の枠に掛かるので、知らせは枠の下の操作ボタンの高さまで
--   寄っている）。会話の枠が戦況の帯のすぐ下に出る画面は高さが足りず、今のまま出る（未配置。部品を隠す・ずらす、文字を縮める、
--   文を省く、で合わせない）。List の Attribute の
--   SaigoOkiba に「SenkyoShita Oku|Michi 幅x高さ（並びの単位） 見出しの行数/添える文の行数 @左上（実際のピクセル） kakaru=足りない
--   向き（Takasa・Haba）と掛かる部品 obi=戦況の帯の下端から会話の枠の上端までの間 aki=空きの幅x高さ iru=要る幅x高さ
--   +1=添える文が 1 行多いときに要る高さ:それでも置けるか（どれも実際のピクセル）」と、置いたときは後ろに「| 実描画の左上 幅x高さ
--   TextBounds の高さ TextFits」を書く（Oku は置いた、Michi は未配置）
-- - 前の候補「体力の枠の上・左端」（TairyokuUe。HikeiNoticeOrikaeshi.tairyokuUeOf）は、移動スティックを出す範囲に掛かるので
--   採らない（入力を受けない表示でも、スティックや指で文字が隠れる。同じ PM判断）。見た目を確かめるときだけ、List の Attribute の
--   OkibaShiken を true にすると、上の置き場所に置けない知らせをこちらで確かめ、掛かるのが移動スティックを出す範囲だけなら置く
--   （SaigoOkiba は「TairyokuUe Oku|Shiken|Michi 幅x高さ 行数 @左上 kakaru=掛かる部品」。確認用で、既定では使わない）
-- - 味方軍が拠点を制圧したら（ReplicatedStorage.Kyoten の拠点ごとの Attribute の Gun が味方軍に変わった。制圧の効果音を鳴らす
--   BattleStatusController と同じ事実。新しい Remote は作らない）、同じ並びに「拠点制圧」の知らせを味方軍の色の帯と金の見出しで
--   出す（#182 の PM判断 10/22 朝。資料の A の「拠点制圧 1.4 + 0.3 秒」を、画面の真ん中でなく今ある知らせの並びに移した）。
--   大演出（ReplicatedStorage.Shared.DaiEnshutsu の Seiatsu。節目の墨帯・自分の秘計の墨帯と同時に1件）を出せるときだけ、
--   墨の払い・金の線・金の飛沫を Config.luau の DaiEnshutsu 節の SeiatsuTime 秒添えて Kieru 秒で消し、危機の間と自分の秘計の
--   帯の間と演出の軽減の間は知らせだけを出す。出している間に危機か自分の秘計の帯が始まったら、飾りだけを打ち切る。
--   出撃で拠点を作ったとき・途中で読み込んだとき・戦闘の出撃メンバーでない間（GekihaHyoji.isActive）は出さない。
--   戦闘の出撃メンバーの間から外れたら（決着でリザルトへ・イベントシーン。GekihaHyoji.onHazureru）、出している制圧の知らせを
--   払いだけでなく枠ごとすぐ消し、大演出の順番の記録からも外す（#182 の PM判断 2026-10-29 13:45。リザルトの幕の下へ持ち越さない。
--   秘計の知らせと上忍の軍団の知らせは消さない）。
--   知らせを出している間の次の制圧は、新しい知らせを積まずに同じ知らせへまとめる（同じ種類の知らせで並びを埋めない）。
--   テストプレイでの確認用に、PlayerGui.HikeiNotice.List の Attribute に、出した制圧の回数（SeiatsuKaisu）・最後の添える文
--   （SaigoSeiatsu）と出し方（SaigoSeiatsuKatachi。Midashi か Hashi）・その時の危機（SaigoSeiatsuKiki）・打ち切った飾りの回数
--   （SeiatsuUchikiriKaisu）を書く
-- - 撃破の表示の連続撃破の札を置けない画面（タッチの配置の多く。GekihaEnshutsu.fudaOkibaOf）では、連続撃破と端に縮めた節目の文を、
--   並びの先頭の枠に一時に出す（#182 の PM判断 2026-10-22 09:45。GekihaHyoji.setShiraseWaku で渡す）。枠は1つを書き換えて使い
--   （知らせを積まない）、連続撃破が途切れたら静かに消す。危機の知らせ（自分の軍の上忍の一時退避・再出撃不可・撤退）が出ている
--   間と、ほかの知らせで並びが埋まっている間は出さない（DaiEnshutsu.gekihaWakuOf。撃破の札でほかの知らせを消さず、知らせが
--   来たら隠して、空いたら連続撃破が続いていればまた出す）。確認用に、List の Attribute に出した回数（GekihaWakuKaisu）・
--   最後の文（SaigoGekihaWaku）・今見えているか（GekihaWakuMieru）を書く
-- - 撃破の札の枠も、撃破の表示の札と同じく小さい「連続撃破」の見出し（Midashi）と段階ごとに大きくする数（Suuji）に分け、段階が
--   上がったら数だけを 1.5 倍から 0.25 秒で戻す（端に縮めた節目の文は少しだけ広げる。広げた数が枠からはみ出す倍率は下げる。
--   並びは GekihaEnshutsu.shiraseNarabiOf）。段階が上がったときは、撃破の表示の札の墨の払い・短い朱の斬線（10 体から）・金の飛沫
--   （20 体から）を枠の中に収めて出す（GekihaEnshutsu.shiraseKazariOf。枠は右上のミニマップの左で、画面の真ん中を占めず、
--   操作ボタンは枠を避けて置かれている）。演出の軽減の間は広げず、飾りも出さない。確認用に、List の Attribute に最後に広げた
--   倍率（GekihaWakuPop。広げなければ 1）・飾りを出した回数（GekihaWakuKazariKaisu）・最後の飾り（SaigoGekihaWakuKazari。
--   Harai・Shu・Shibuki を + でつなぐ）を書く

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")
local TweenService = game:GetService("TweenService")

local Colors = require(ReplicatedStorage.Shared.Colors)
local Config = require(ReplicatedStorage.Shared.Config)
local DaiEnshutsu = require(ReplicatedStorage.Shared.DaiEnshutsu)
local GekihaEnshutsu = require(ReplicatedStorage.Shared.GekihaEnshutsu)
local Gun = require(ReplicatedStorage.Shared.Gun)
local GundanNotice = require(ReplicatedStorage.Shared.GundanNotice)
local HikeiNotice = require(ReplicatedStorage.Shared.HikeiNotice)
local HikeiNoticeOrikaeshi = require(ReplicatedStorage.Shared.HikeiNoticeOrikaeshi)
local HudKankaku = require(ReplicatedStorage.Shared.HudKankaku)
local KaiwaWaku = require(ReplicatedStorage.Shared.KaiwaWaku)
local Mokuhyo = require(ReplicatedStorage.Shared.Mokuhyo)
local ShikiNotice = require(ReplicatedStorage.Shared.ShikiNotice)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local Sounds = require(ReplicatedStorage.Shared.Sounds)
local TouchLayout = require(ReplicatedStorage.Shared.TouchLayout)
local DaiEnshutsuKanri = require(script.Parent.Parent.DaiEnshutsuKanri)
local GekihaHyoji = require(script.Parent.Parent.GekihaHyoji)
local HudIsho = require(script.Parent.Parent.HudIsho)
local HokokuOtoKanri = require(script.Parent.Parent.HokokuOtoKanri)
local MokuhyoKanri = require(script.Parent.Parent.MokuhyoKanri)
local Ui = require(script.Parent.Parent.Ui)

local HikeiNoticeController = {}

-- 画面の右端からの位置（ミニマップの左に、HUD の間隔の決まりの隣の部品との間 HudKankaku.TonariShirase をあける）と、
-- 知らせ1件の大きさと、知らせどうしの間（HudKankaku.Narabi）（ピクセル）。ReplicatedStorage.Shared.TouchLayout の
-- NOTICE_RIGHT・NOTICE_ITEM_HEIGHT も同じ間隔を読む（知らせの幅と高さを変えたら TouchLayout も直す）
local RIGHT = Ui.Minimap.Right + Ui.Minimap.Size + HudKankaku.TonariShirase
local WIDTH = 320
local HEIGHT = 56
local STRIPE = 6
local GAP = HudKankaku.Narabi
local MAX_NOTICES = 4
-- 消えるまでの時間（秒）
local FADE_TIME = 0.3
-- 見出しと添える文の枠（知らせの中の位置と高さ。ReplicatedStorage.Shared.HikeiNoticeOrikaeshi の UE・TITLE_TAKASA・
-- DETAIL_TAKASA・YOKO と同じ値）と、折り返す幅を測るときに引くゆとり（TextService と描画の幅の差の分）
local TITLE_Y = HikeiNoticeOrikaeshi.UE
local TITLE_HEIGHT = HikeiNoticeOrikaeshi.TITLE_TAKASA
local DETAIL_HEIGHT = HikeiNoticeOrikaeshi.DETAIL_TAKASA
local ORIKAESHI_YUTORI = 2

local FAILURE_COLOR = Ui.Color.Disabled

-- 拠点の Configuration を置くフォルダ（KyotenService.FOLDER）と、プレイヤーの軍（制圧の知らせは味方軍が取ったときだけ出す）
local KYOTEN_FOLDER = "Kyoten"
local PLAYER_GUN: Gun.Gun = "Mikatagun"
-- 拠点の制圧の大演出の飾り。墨の払いが右から左へ伸びる秒数と上下の余白、出している間に墨を薄める透明度、金の線の太さと
-- 枠の下端からの位置、金の飛沫の大きさ・飛ぶ秒数・飛ぶ向き（ピクセル）、打ち切ったときに飾りを消す秒数
local HARAI_IN = 0.12
local HARAI_INSET = 8
local HARAI_USUMERU = 0.45
local SEN_THICKNESS = 2
local SEN_BOTTOM = 5
local SHIBUKI_SIZE = 6
local SHIBUKI_TIME = 0.35
local SHIBUKI_MUKI = { Vector2.new(30, -14), Vector2.new(46, 4), Vector2.new(20, 18) }
local UCHIKIRI_FADE = 0.15
-- 撃破の札の枠。並びの一番上に置く LayoutOrder（知らせの LayoutOrder より小さい）、静かに消す秒数（撃破の表示の札と同じ）
local GEKIHA_ORDER = -2 ^ 30
local GEKIHA_FADE = 0.4

-- 出している拠点の制圧の知らせ。消し始めたら nil にし、出している間の次の制圧はこの知らせにまとめる
type Seiatsu = {
	panel: Frame,
	title: TextLabel,
	detail: TextLabel,
	-- まとめた拠点の表示名（制圧した順）
	names: { string },
	-- 大演出の飾り。墨の払い・金の線・金の飛沫
	harai: Frame,
	sen: Frame,
	shibuki: { Frame },
	tweens: { Tween },
	token: number,
}

-- 撃破の札の枠（1つを書き換えて使う）。fuda は出す中身（出さないときは nil）
type Gekiha = {
	panel: Frame,
	fuchi: UIStroke,
	stripe: Frame,
	-- 小さい「連続撃破」の見出しと、段階ごとに大きくする数（か端に縮めた節目の文）とその縁取り、数を広げる倍率
	midashi: TextLabel,
	midashiRinkaku: UIStroke,
	suuji: TextLabel,
	suujiRinkaku: UIStroke,
	pop: UIScale,
	-- 窓の残りの金の細線（連続撃破が途切れるまでに縮める）
	nokori: Frame,
	-- 段階が上がったときの飾り。墨の払い・短い朱の斬線・金の飛沫
	harai: Frame,
	shu: Frame,
	shibuki: { Frame },
	fuda: GekihaEnshutsu.Fuda?,
	tweens: { Tween },
	token: number,
	-- 飾りの Tween と、出し直したら古い処理を捨てる番号（文を書き換えても飾りは止めない）
	kazariTweens: { Tween },
	kazariToken: number,
}

local list: Frame
-- 会話の枠を出している間に、並びの中身を下へ寄せる余白
local oshiPad: UIPadding
-- 出している知らせ（新しい順）と、その種類（危機の知らせか）
local shown: { Frame } = {}
local shuruiOf: { [Frame]: DaiEnshutsu.ShiraseShurui } = {}
local gekiha: Gekiha
-- 撃破の札の枠に出した回数と、飾りを出した回数（確認用の Attribute に書く）
local gekihaKaisu = 0
local gekihaKazariKaisu = 0
local order = 0
local seiatsu: Seiatsu? = nil
-- 並びにある制圧の知らせの枠と、その飾り（消し始めたものも。seiatsu は消し始めたら外れる）。戦闘の外に出たらまとめて消す
local seiatsuOf: { [Frame]: Seiatsu } = {}
-- 出した制圧の知らせの回数（まとめた制圧も数える）と、打ち切った飾りの回数（確認用の Attribute に書く）
local seiatsuKaisu = 0
local seiatsuUchikiriKaisu = 0
-- 出した士気の知らせの回数（確認用の Attribute に書く）
local shikiKaisu = 0
-- 並びにある目標の指示の枠（#184。ほかの知らせで押し出さない。戦闘の外に出たらまとめて消す）と、出した回数（確認用の Attribute に書く）
local mokuhyoOf: { [Frame]: boolean } = {}
local mokuhyoKaisu = 0
-- 目標の指示の見出しの色（明るい金。ミニマップの丸い強調と同じ系統）
local MOKUHYO_COLOR = Color3.fromRGB(255, 226, 120)

-- 秘計の知らせ（発動・打ち消し・期限切れ・失敗）の見出しと添える文。操作ボタンに掛かる画面で、幅を絞って折り返す枠
-- bun は添える文（折り返す前）、kugiri はその区切り。jitsuHaba は、絞って出したら実描画で全文が入らなかった幅（並びの単位）
type OrikaeshiWaku = { title: TextLabel, detail: TextLabel, bun: string, kugiri: { string }?, jitsuHaba: number? }
local orikaeshiOf: { [Frame]: OrikaeshiWaku } = {}
-- 次の置き場所（戦況の帯の下・会話の枠の上。確認用の経路では体力の枠の上・左端）へ移した知らせを入れる枠と、その倍率
local betsu: Frame
local betsuScale: UIScale
local okibaToken = 0
-- 折り返しの結果を書き直す番号（実描画の値は次のコマで読むので、古い読み取りを捨てる）
local orikaeshiToken = 0

-- 出しておける件数と、知らせ1件の幅。タッチの配置では読める大きさで出すので、件数を減らし、狭い画面では幅も狭める
local function maxNotices(): number
	return if Ui.touchLayout().active then Config.TouchControls.HikeiNoticeMax else MAX_NOTICES
end

local function noticeWidth(): number
	local layout = Ui.touchLayout()
	local placement = layout.placement
	return if layout.active and placement then placement.hikeiNoticeWidth else WIDTH
end

local function takasaOf(font: Enum.Font, moji: number): HikeiNoticeOrikaeshi.Hakaru
	return function(text: string, haba: number): number
		local box = if haba == math.huge then 4096 else math.max(haba - ORIKAESHI_YUTORI, 1)
		return TextService:GetTextSize(text, moji, font, Vector2.new(box, 4096)).Y
	end
end
local titleTakasaOf = takasaOf(Ui.Font.Heavy, Ui.TextSize.Large)
local detailTakasaOf = takasaOf(Ui.Font.Body, Ui.TextSize.Small)

local function setOrikaeshi(value: string?)
	if list:GetAttribute("SaigoOrikaeshi") ~= value then
		list:SetAttribute("SaigoOrikaeshi", value)
	end
end

-- 絞った知らせの実描画の値（次のコマの大きさ・TextBounds・操作ボタンとの間）を、結果の後ろに足して書く。
-- 実描画で見出しか添える文が入りきらなければ（見積もりと実描画の行数のずれ）、hairanai を呼ぶ
local function kirokuJitsu(
	mitsumori: string,
	panel: Frame,
	labels: OrikaeshiWaku,
	botan: { HikeiNoticeOrikaeshi.Buhin },
	hairanai: () -> ()
)
	orikaeshiToken += 1
	local token = orikaeshiToken
	-- 同じ結果の実描画の値が書いてあれば、読み直すまで残す
	local mae = list:GetAttribute("SaigoOrikaeshi")
	if not (type(mae) == "string" and string.sub(mae, 1, #mitsumori) == mitsumori) then
		setOrikaeshi(mitsumori)
	end
	task.spawn(function()
		RunService.Heartbeat:Wait()
		RunService.Heartbeat:Wait()
		if token ~= orikaeshiToken or not panel.Parent then
			return
		end
		local position, size = panel.AbsolutePosition, panel.AbsoluteSize
		local hani = { x = position.X, y = position.Y, width = size.X, height = size.Y }
		local nokori, namae = math.huge, "-"
		for _, b in botan do
			local r = b.rect
			local aida = math.max(
				math.max(r.x - (hani.x + hani.width), hani.x - (r.x + r.width)),
				math.max(r.y - (hani.y + hani.height), hani.y - (r.y + r.height))
			)
			if aida < nokori then
				nokori, namae = aida, b.name
			end
		end
		setOrikaeshi(
			string.format(
				"%s | %.1fx%.1f %.1f/%.1f %s/%s %s:%.1f",
				mitsumori,
				size.X,
				size.Y,
				labels.title.TextBounds.Y,
				labels.detail.TextBounds.Y,
				tostring(labels.title.TextFits),
				tostring(labels.detail.TextFits),
				namae,
				nokori
			)
		)
		if not labels.title.TextFits or not labels.detail.TextFits then
			hairanai()
		end
	end)
end

local function setOkiba(value: string)
	if list:GetAttribute("SaigoOkiba") ~= value then
		list:SetAttribute("SaigoOkiba", value)
	end
end

-- 次の置き場所へ移した知らせを、並びへ戻す
local function betsuKaraModosu()
	for _, child in betsu:GetChildren() do
		if child:IsA("Frame") then
			child.Parent = list
		end
	end
end

-- 絞っても入らない知らせ1件を、次の置き場所「上部の戦況の帯の下・会話の枠の上」へ置けるか確かめ、置けるなら移す。置いたか。
-- hidari は今の並びの左端（実際のピクセル）。確認用の経路（List の Attribute の OkibaShiken が true）の間だけ、置けなければ
-- 「体力の枠の上・左端」も確かめる
local function applyOkiba(
	panel: Frame,
	labels: OrikaeshiWaku,
	placement: TouchLayout.Layout,
	scale: number,
	width: number,
	botan: { HikeiNoticeOrikaeshi.Buhin },
	hoka: { HikeiNoticeOrikaeshi.Buhin },
	hidari: number
): boolean
	local yokeru = table.clone(hoka)
	table.insert(yokeru, HikeiNoticeOrikaeshi.stickOf(placement))
	local gamenHaba, gamenTakasa = placement.width * placement.scale, placement.height * placement.scale
	local gap = HikeiNoticeOrikaeshi.gapOf(placement)
	local okiba = HikeiNoticeOrikaeshi.senkyoShitaOf({
		senkyo = HikeiNoticeOrikaeshi.senkyoOf(placement),
		kaiwa = Ui.kaiwaWaku(),
		gamenHaba = gamenHaba,
		gamenTakasa = gamenTakasa,
		x = hidari,
		haba = width,
		scale = scale,
		title = labels.title.Text,
		detail = labels.bun,
		detailKugiri = labels.kugiri,
		botan = botan,
		hoka = yokeru,
		gap = gap,
		aida = Config.KaiwaWaku.Aida,
		titleTakasa = titleTakasaOf,
		detailTakasa = detailTakasaOf,
	})
	local oku = okiba.hairu
	local kekka = string.format(
		"%s %s %dx%d %d/%d @%d,%d kakaru=%s obi=%.1f aki=%.1fx%.1f iru=%.1fx%.1f +1=%.1f:%s",
		okiba.namae,
		if oku then "Oku" else "Michi",
		okiba.haba,
		okiba.takasa,
		okiba.titleGyo,
		okiba.detailGyo,
		okiba.x,
		okiba.y,
		table.concat(okiba.kakaru, ","),
		okiba.obiTakasa or 0,
		okiba.akiHaba or 0,
		okiba.akiTakasa or 0,
		okiba.iruHaba or 0,
		okiba.iruTakasa or 0,
		okiba.ooiTakasa or 0,
		if okiba.ooiHairu then "Oku" else "Michi"
	)
	if not oku and list:GetAttribute("OkibaShiken") == true then
		okiba = HikeiNoticeOrikaeshi.tairyokuUeOf({
			status = HikeiNoticeOrikaeshi.statusOf(placement),
			gamenHaba = gamenHaba,
			gamenTakasa = gamenTakasa,
			haba = width,
			scale = scale,
			title = labels.title.Text,
			detail = labels.bun,
			detailKugiri = labels.kugiri,
			botan = botan,
			hoka = yokeru,
			gap = gap,
			titleTakasa = titleTakasaOf,
			detailTakasa = detailTakasaOf,
		})
		local shiken = #okiba.kakaru == 1 and okiba.kakaru[1] == "Stick"
		oku = okiba.hairu or shiken
		kekka = string.format(
			"%s %s %dx%d %d/%d @%d,%d kakaru=%s",
			okiba.namae,
			if okiba.hairu then "Oku" elseif shiken then "Shiken" else "Michi",
			okiba.haba,
			okiba.takasa,
			okiba.titleGyo,
			okiba.detailGyo,
			okiba.x,
			okiba.y,
			table.concat(okiba.kakaru, ",")
		)
	end
	okibaToken += 1
	local token = okibaToken
	local mae = list:GetAttribute("SaigoOkiba")
	if not (type(mae) == "string" and string.sub(mae, 1, #kekka) == kekka) then
		setOkiba(kekka)
	end
	if not oku then
		return false
	end
	-- 枠 Betsu の今の左上から、画面の原点（Position の Offset が 0 のときの AbsolutePosition）を出して合わせる
	local genten = betsu.AbsolutePosition - Vector2.new(betsu.Position.X.Offset, betsu.Position.Y.Offset)
	betsuScale.Scale = scale
	betsu.Position = UDim2.fromOffset(math.round(okiba.x - genten.X), math.round(okiba.y - genten.Y))
	panel.Parent = betsu
	panel.Size = UDim2.fromOffset(okiba.haba, okiba.takasa)
	labels.title.Size = UDim2.new(1, -(STRIPE + 20), 0, okiba.titleTakasa)
	labels.detail.Position = UDim2.fromOffset(STRIPE + 10, TITLE_Y + okiba.titleTakasa)
	labels.detail.Size = UDim2.new(1, -(STRIPE + 20), 0, okiba.detailTakasa)
	labels.detail.Text = okiba.detailBun
	labels.title.TextWrapped = true
	labels.detail.TextWrapped = true
	labels.detail.TextTruncate = Enum.TextTruncate.None
	task.spawn(function()
		RunService.Heartbeat:Wait()
		RunService.Heartbeat:Wait()
		if token ~= okibaToken or panel.Parent ~= betsu then
			return
		end
		local position, size = panel.AbsolutePosition, panel.AbsoluteSize
		setOkiba(
			string.format(
				"%s | %.1f,%.1f %.1fx%.1f %.1f/%.1f %s/%s",
				kekka,
				position.X,
				position.Y,
				size.X,
				size.Y,
				labels.title.TextBounds.Y,
				labels.detail.TextBounds.Y,
				tostring(labels.title.TextFits),
				tostring(labels.detail.TextFits)
			)
		)
	end)
	return true
end

-- 会話の枠の下へ寄せた秘計の知らせが操作ボタンに掛かるなら、その知らせだけ幅を絞って折り返す（HikeiNoticeOrikaeshi）。
-- 掛からない知らせ・入らない知らせ・操作ボタンの無い配置は、今までの幅・高さ・1行に戻す。並びの上から順に、絞って増えた高さを
-- 下の知らせの位置に足して決める。dashita は秘計の知らせを出した直後か（絞らない結果 Nashi は、出したときだけ書く。会話の枠が
-- 消えて元の幅に戻ったときは、最後の結果を残す）
local function applyOrikaeshi(dashita: boolean?)
	local layout = Ui.touchLayout()
	local placement = if layout.active then layout.placement else nil
	local scaler = list:FindFirstChild("TouchScale")
	local scale = if scaler and scaler:IsA("UIScale") then scaler.Scale else 1
	local width = noticeWidth()
	local position = list.AbsolutePosition
	local oshi = list:GetAttribute("KaiwaOshi")
	local y = position.Y + (if type(oshi) == "number" then oshi else 0)
	local botan: { HikeiNoticeOrikaeshi.Buhin }, hoka: { HikeiNoticeOrikaeshi.Buhin } = {}, {}
	if placement then
		botan, hoka = HikeiNoticeOrikaeshi.buhinOf(placement, Ui.kaiwaWaku())
	end
	local narabi: { Frame } = {}
	if gekiha.panel.Visible then
		table.insert(narabi, gekiha.panel)
	end
	for _, panel in shown do
		table.insert(narabi, panel)
	end
	local kaita = false
	-- 次の置き場所は、並びに 1 件だけのときに確かめる（連続表示は未対応）。使わない知らせは並びへ戻す
	local okuPanel: Frame? = nil
	for _, panel in narabi do
		local labels = orikaeshiOf[panel]
		local takasa = HEIGHT
		if labels then
			local kekka = if placement
				then HikeiNoticeOrikaeshi.orikaeshiOf({
					x = position.X,
					y = y,
					haba = width,
					scale = scale,
					title = labels.title.Text,
					detail = labels.bun,
					detailKugiri = labels.kugiri,
					botan = botan,
					hoka = hoka,
					gap = HikeiNoticeOrikaeshi.gapOf(placement),
					titleTakasa = titleTakasaOf,
					detailTakasa = detailTakasaOf,
				})
				else nil
			local shiboru = kekka ~= nil and kekka.shiboru
			-- 絞って出したら実描画で全文が入らなかった幅は、もう使わない（見積もりと実描画の行数のずれ。字を切らない）。
			-- 絞っても入らない知らせと同じに扱い、理由は Jitsu
			local jitsu = kekka ~= nil and shiboru and labels.jitsuHaba == kekka.haba
			if jitsu then
				shiboru = false
			end
			local riyu = if jitsu then "Jitsu" elseif kekka then kekka.riyu or "" else ""
			if
				kekka
				and placement
				and kekka.kakaru
				and (jitsu or not kekka.hairu)
				and #narabi == 1
				and applyOkiba(panel, labels, placement, scale, width, botan, hoka, position.X)
			then
				okuPanel = panel
				if not kaita then
					kaita = true
					orikaeshiToken += 1
					setOrikaeshi(`Hairanai {riyu}`)
				end
				continue
			end
			if panel.Parent == betsu then
				panel.Parent = list
			end
			if kekka and shiboru then
				takasa = kekka.takasa
				panel.Size = UDim2.fromOffset(kekka.haba, takasa)
				labels.title.Size = UDim2.new(1, -(STRIPE + 20), 0, kekka.titleTakasa)
				labels.detail.Position = UDim2.fromOffset(STRIPE + 10, TITLE_Y + kekka.titleTakasa)
				labels.detail.Size = UDim2.new(1, -(STRIPE + 20), 0, kekka.detailTakasa)
				labels.detail.Text = kekka.detailBun
			else
				panel.Size = UDim2.fromOffset(width, HEIGHT)
				labels.title.Size = UDim2.new(1, -(STRIPE + 20), 0, TITLE_HEIGHT)
				labels.detail.Position = UDim2.fromOffset(STRIPE + 10, TITLE_Y + TITLE_HEIGHT)
				labels.detail.Size = UDim2.new(1, -(STRIPE + 20), 0, DETAIL_HEIGHT)
				labels.detail.Text = labels.bun
			end
			labels.title.TextWrapped = shiboru
			labels.detail.TextWrapped = shiboru
			labels.detail.TextTruncate = if shiboru then Enum.TextTruncate.None else Enum.TextTruncate.AtEnd
			if not kaita then
				kaita = true
				if kekka and shiboru then
					local moto = if #kekka.moto > 0 then " moto=" .. table.concat(kekka.moto, ",") else ""
					local shibottaHaba = kekka.haba
					kirokuJitsu(
						string.format(
							"Shiboru %dx%d %d/%d %s:%.1f%s",
							kekka.haba,
							kekka.takasa,
							kekka.titleGyo,
							kekka.detailGyo,
							kekka.nokoriBuhin or "-",
							kekka.nokori or 0,
							moto
						),
						panel,
						labels,
						botan,
						function()
							labels.jitsuHaba = shibottaHaba
							applyOrikaeshi()
						end
					)
				elseif kekka and kekka.kakaru then
					orikaeshiToken += 1
					setOrikaeshi(`Hairanai {riyu}`)
				elseif dashita then
					orikaeshiToken += 1
					setOrikaeshi("Nashi")
				end
			end
		end
		y += (takasa + GAP) * scale
	end
	if not okuPanel then
		betsuKaraModosu()
	end
end

-- 撃破の札の枠を出すか決め直す。中身があり、危機の知らせが無く、ほかの知らせで並びが埋まっていなければ出す
local function refreshGekiha()
	local shurui: { DaiEnshutsu.ShiraseShurui } = {}
	for _, panel in shown do
		table.insert(shurui, shuruiOf[panel] or "Tsujo")
	end
	local mieru = gekiha.fuda ~= nil and DaiEnshutsu.gekihaWakuOf(shurui, maxNotices())
	gekiha.panel.Visible = mieru
	list:SetAttribute("GekihaWakuMieru", mieru)
	applyOrikaeshi()
end

local function remove(panel: Frame)
	if seiatsu and seiatsu.panel == panel then
		seiatsu = nil
	end
	local index = table.find(shown, panel)
	if index then
		table.remove(shown, index)
	end
	shuruiOf[panel] = nil
	orikaeshiOf[panel] = nil
	seiatsuOf[panel] = nil
	mokuhyoOf[panel] = nil
	panel:Destroy()
	refreshGekiha()
end

-- 出している知らせが上限を超えていたら、古いものから消す。目標の指示（#184）は件数に数えず、押し出さない
-- （出しておく秒数だけ並びが1件長くなる）
local function afureWoKesu()
	while true do
		local furui: Frame? = nil
		local kazu = 0
		for index = #shown, 1, -1 do
			if not mokuhyoOf[shown[index]] then
				kazu += 1
				furui = furui or shown[index]
			end
		end
		if kazu <= maxNotices() or not furui then
			break
		end
		remove(furui)
	end
end

-- 並びの幅と、出している知らせの幅と件数を、今の配置に合わせる
-- 画面の上部の会話の枠（Ui.kaiwaWaku）を出している間は、並びの中身を枠の下へ寄せる（#125 の PM判断 2026-11-10 18:03。会話と
-- 知らせを重ねない）。並びの枠（List）は動かさず、中の UIPadding（KaiwaOshi）の上の余白で寄せる（余白は並びの UIScale が掛かる
-- ので、倍率で割る）。寄せた高さ（実際のピクセル。枠に掛からなければ 0）を List の Attribute の KaiwaOshi に書く
local function applyOshi()
	local scaler = list:FindFirstChild("TouchScale")
	local scale = if scaler and scaler:IsA("UIScale") then scaler.Scale else 1
	local position, size = list.AbsolutePosition, list.AbsoluteSize
	local oshi = KaiwaWaku.oshiOf(Ui.kaiwaWaku(), { x = position.X, y = position.Y, width = size.X, height = size.Y })
	oshiPad.PaddingTop = UDim.new(0, oshi / math.max(scale, 0.01))
	if list:GetAttribute("KaiwaOshi") ~= oshi then
		list:SetAttribute("KaiwaOshi", oshi)
	end
	applyOrikaeshi()
end

local function applyLayout()
	local width = noticeWidth()
	list.Size = UDim2.fromOffset(width, (HEIGHT + GAP) * MAX_NOTICES)
	for _, panel in shown do
		panel.Size = UDim2.fromOffset(width, HEIGHT)
	end
	gekiha.panel.Size = UDim2.fromOffset(width, HEIGHT)
	afureWoKesu()
	refreshGekiha()
end

local function fadeOut(panel: Frame)
	if not panel.Parent then
		return
	end
	-- 消し始めた制圧の知らせには、次の制圧をまとめない
	if seiatsu and seiatsu.panel == panel then
		seiatsu = nil
	end
	local info = TweenInfo.new(FADE_TIME)
	TweenService:Create(panel, info, { BackgroundTransparency = 1 }):Play()
	for _, child in panel:GetDescendants() do
		if child:IsA("TextLabel") then
			TweenService:Create(child, info, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		elseif child:IsA("Frame") then
			TweenService:Create(child, info, { BackgroundTransparency = 1 }):Play()
		elseif child:IsA("UIStroke") then
			-- 薄い金属の縁も地と一緒に消す
			TweenService:Create(child, info, { Transparency = 1 }):Play()
		end
	end
	task.delay(FADE_TIME, function()
		if panel.Parent then
			remove(panel)
		end
	end)
end

-- 知らせを Config.luau の Hikei 節の NoticeTime 秒後に消す。出し直した（まとめた）知らせは、最後に出した時刻から数える
local function scheduleFade(panel: Frame)
	local at = os.clock() + Config.Hikei.NoticeTime
	panel:SetAttribute("KieruJikoku", at)
	task.delay(Config.Hikei.NoticeTime, function()
		if panel:GetAttribute("KieruJikoku") == at then
			fadeOut(panel)
		end
	end)
end

-- 知らせ1件を並びの一番上に出す。color は左端の帯の色（見出しは shippai でなければ白へ寄せた同じ色）、shippai は失敗の知らせか、
-- scaled は見出しを枠の幅に入らなければ縮めるか（上忍の軍団の知らせ。名前を切らない）、shurui は危機の知らせか（撃破の札の枠を
-- 出すかを決める）、mokuhyo は目標の指示か（件数に数えず、押し出さない）。枠と見出しと添える文を返す
local function showPanel(
	title: string,
	detail: string,
	color: Color3,
	shippai: boolean,
	scaled: boolean,
	shurui: DaiEnshutsu.ShiraseShurui,
	mokuhyo: boolean?
): (Frame, TextLabel, TextLabel)
	order -= 1
	local titleLabel = Ui.text({
		Name = "Title",
		Position = UDim2.fromOffset(STRIPE + 10, TITLE_Y),
		Size = UDim2.new(1, -(STRIPE + 20), 0, TITLE_HEIGHT),
		Font = Ui.Font.Heavy,
		TextSize = Ui.TextSize.Large,
		TextColor3 = if shippai then Ui.Color.Text else color:Lerp(Color3.new(1, 1, 1), 0.45),
		TextStrokeTransparency = 0.5,
		Text = title,
	})
	if scaled then
		-- 幅に入る間は秘計の知らせと同じ大きさ、入らなければ添える文の大きさまで縮める
		titleLabel.TextScaled = true
		Ui.create("UITextSizeConstraint", {
			MaxTextSize = Ui.TextSize.Large,
			MinTextSize = Ui.TextSize.Small,
			Parent = titleLabel,
		})
	end
	local detailLabel = Ui.text({
		Name = "Detail",
		Position = UDim2.fromOffset(STRIPE + 10, TITLE_Y + TITLE_HEIGHT),
		Size = UDim2.new(1, -(STRIPE + 20), 0, DETAIL_HEIGHT),
		TextSize = Ui.TextSize.Small,
		TextStrokeTransparency = 0.6,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Text = detail,
	})
	-- 枠は HUD の一時の知らせの意匠（墨の地・薄い金属の縁。HudIsho.shirase）。左端の帯で発動者の軍（失敗は灰色）を示す
	local panel = HudIsho.shirase({
		Name = "Notice",
		LayoutOrder = order,
		Size = UDim2.fromOffset(noticeWidth(), HEIGHT),
	}, {
		Ui.create("Frame", {
			Name = "Stripe",
			Size = UDim2.new(0, STRIPE, 1, 0),
			BackgroundColor3 = color,
			BorderSizePixel = 0,
		}),
		titleLabel,
		detailLabel,
	})
	panel.Parent = list
	table.insert(shown, 1, panel)
	shuruiOf[panel] = shurui
	if mokuhyo then
		mokuhyoOf[panel] = true
	end
	afureWoKesu()
	refreshGekiha()
	scheduleFade(panel)
	return panel, titleLabel, detailLabel
end

local function show(notice: HikeiNotice.Notice)
	local shippai = notice.kind == "Shippai"
	local color = if shippai then FAILURE_COLOR else Colors.Gun[notice.gun]
	local panel, title, detail =
		showPanel(HikeiNotice.titleOf(notice), HikeiNotice.detailOf(notice), color, shippai, false, "Tsujo")
	orikaeshiOf[panel] = {
		title = title,
		detail = detail,
		bun = detail.Text,
		kugiri = HikeiNotice.detailKugiriOf(notice),
	}
	applyOrikaeshi(true)
end

-- 上忍の軍団の知らせ（一時退避・再出撃・撤退・敵将の撃破）。帯は上忍の軍の色。自分の軍の上忍の一時退避・予備兵なし・撤退は
-- 危機の知らせ（撃破の札の枠より先にする）。添える文の無い知らせ（敵将の撃破）は、見出しを枠の高さの真ん中に置く
local function showGundan(notice: GundanNotice.Notice)
	local detail = GundanNotice.detailOf(notice)
	local _, title, detailLabel = showPanel(
		GundanNotice.titleOf(notice),
		detail,
		Colors.Gun[notice.gun],
		false,
		true,
		DaiEnshutsu.shiraseShuruiOfGundan(notice.kind, notice.gun, PLAYER_GUN)
	)
	if detail == "" then
		title.Position = UDim2.fromOffset(STRIPE + 10, (HEIGHT - title.Size.Y.Offset) / 2)
		detailLabel.Visible = false
	end
end

-- 途中で着いた将の鼓舞の士気の知らせ。帯は士気を上げた軍の色。添える文は無いので、見出しを枠の高さの真ん中に置く
local function showShiki(notice: ShikiNotice.Notice)
	local text = ShikiNotice.titleOf(notice, PLAYER_GUN)
	local _, title, detailLabel = showPanel(text, "", Colors.Gun[notice.gun], false, true, "Tsujo")
	title.Position = UDim2.fromOffset(STRIPE + 10, (HEIGHT - title.Size.Y.Offset) / 2)
	detailLabel.Visible = false
	shikiKaisu += 1
	list:SetAttribute("ShikiShiraseKaisu", shikiKaisu)
	list:SetAttribute("SaigoShikiShirase", text)
end

-- 目標の指示（#184 の PM判断 2026-11-11。「アウンを撃破せよ！」など）。金の帯と見出しだけで出し、効果音を添える。ほかの知らせで
-- 押し出さない（showPanel）。音は少しの間、良報・悪報の音を重ねない（秘計の発動の音と同じ扱い）
local function showMokuhyo(taisho: string, text: string)
	local panel, title, detailLabel = showPanel(text, "", MOKUHYO_COLOR, false, true, "Tsujo", true)
	panel:SetAttribute("Mokuhyo", taisho)
	title.Position = UDim2.fromOffset(STRIPE + 10, (HEIGHT - title.Size.Y.Offset) / 2)
	detailLabel.Visible = false
	SoundPlayer.playUi(Mokuhyo.OTO, true)
	HokokuOtoKanri.hikeiHatsudo()
	mokuhyoKaisu += 1
	list:SetAttribute("MokuhyoKaisu", mokuhyoKaisu)
	list:SetAttribute("SaigoMokuhyo", text)
end

-- 戦闘の出撃メンバーの間から外れた（決着・イベントシーン・リザルトへ）。目標の指示の文・音・ミニマップの丸い強調を残さない
local function mokuhyoKesu()
	local panels: { Frame } = {}
	for panel in mokuhyoOf do
		table.insert(panels, panel)
	end
	for _, panel in panels do
		remove(panel)
	end
	SoundPlayer.stopUi(Mokuhyo.OTO)
	MokuhyoKanri.kesu()
end

local function seiatsuTween(entry: Seiatsu, object: Instance, time: number, goals: { [string]: any })
	local tween =
		TweenService:Create(object, TweenInfo.new(time, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), goals)
	table.insert(entry.tweens, tween)
	tween:Play()
end

-- 制圧の知らせの飾りを止める。fade なら短く薄くして消し、そうでなければすぐ隠す
local function stopKazari(entry: Seiatsu, fade: boolean)
	for _, tween in entry.tweens do
		tween:Cancel()
	end
	table.clear(entry.tweens)
	entry.token += 1
	local token = entry.token
	local parts = { entry.harai, entry.sen }
	for _, dot in entry.shibuki do
		table.insert(parts, dot)
	end
	for _, part in parts do
		if fade and part.Visible then
			seiatsuTween(entry, part, UCHIKIRI_FADE, { BackgroundTransparency = 1 })
		else
			part.Visible = false
		end
	end
	if fade then
		task.delay(UCHIKIRI_FADE, function()
			if token == entry.token then
				for _, part in parts do
					part.Visible = false
				end
			end
		end)
	end
end

-- 制圧の知らせに大演出の飾りを SeiatsuTime 秒出して Kieru 秒で消す。墨の払いが右から左へ伸び（出している間に少し薄れる）、
-- 枠の下の縁に金の線が伸び、見出しの右から金の飛沫が飛ぶ
local function playKazari(entry: Seiatsu)
	stopKazari(entry, false)
	local token = entry.token
	local p = Config.DaiEnshutsu
	local width = noticeWidth()
	entry.harai.Size = UDim2.new(0, 0, 1, -HARAI_INSET)
	entry.harai.BackgroundTransparency = 0
	entry.harai.Visible = true
	seiatsuTween(entry, entry.harai, HARAI_IN, { Size = UDim2.new(1, -STRIPE, 1, -HARAI_INSET) })
	seiatsuTween(entry, entry.harai, p.SeiatsuTime, { BackgroundTransparency = HARAI_USUMERU })
	entry.sen.Size = UDim2.fromOffset(0, SEN_THICKNESS)
	entry.sen.BackgroundTransparency = 0
	entry.sen.Visible = true
	seiatsuTween(entry, entry.sen, HARAI_IN, { Size = UDim2.fromOffset(width - STRIPE - 20, SEN_THICKNESS) })
	-- 金の飛沫は、払いが伸びきったころに見出しの文字の右から飛ばす
	local title = entry.title
	local titleWidth = TextService:GetTextSize(title.Text, title.TextSize, title.Font, Vector2.new(4096, 4096)).X
	local origin = Vector2.new(STRIPE + 10 + titleWidth + 6, 16)
	for index, dot in entry.shibuki do
		local muki = SHIBUKI_MUKI[index]
		dot.Position = UDim2.fromOffset(origin.X, origin.Y)
		dot.BackgroundTransparency = 1
		dot.Visible = true
		task.delay(HARAI_IN, function()
			if token ~= entry.token then
				return
			end
			dot.BackgroundTransparency = 0
			seiatsuTween(entry, dot, SHIBUKI_TIME, {
				Position = UDim2.fromOffset(origin.X + muki.X, origin.Y + muki.Y),
				BackgroundTransparency = 1,
			})
		end)
	end
	task.delay(p.SeiatsuTime, function()
		if token ~= entry.token then
			return
		end
		seiatsuTween(entry, entry.harai, p.Kieru, { BackgroundTransparency = 1 })
		seiatsuTween(entry, entry.sen, p.Kieru, { BackgroundTransparency = 1 })
	end)
	task.delay(p.SeiatsuTime + p.Kieru, function()
		if token == entry.token then
			stopKazari(entry, false)
		end
	end)
end

-- 制圧の知らせの枠に、大演出の飾り（作るときは隠す）を足し、金の見出しにする
local function newSeiatsu(panel: Frame, title: TextLabel, detail: TextLabel): Seiatsu
	-- 見出しは成果の金（白から金へ移る太字に暗い縁取り）。出し方（大演出か知らせだけか）によらない
	HudIsho.kinMoji(title, 1.5, HudIsho.Color.Kin)
	local harai = HudIsho.obi({
		Name = "Harai",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.fromScale(1, 0.5),
		Size = UDim2.new(0, 0, 1, -HARAI_INSET),
		ZIndex = 0,
		Visible = false,
		Parent = panel,
	}, 0, "Left")
	local sen = HudIsho.kirikomi({
		Name = "KinSen",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 1, -SEN_BOTTOM),
		Size = UDim2.fromOffset(0, SEN_THICKNESS),
		ZIndex = 2,
		Visible = false,
		Parent = panel,
	}, HudIsho.Color.Kin, -1, "Left")
	local shibuki: { Frame } = {}
	for index = 1, #SHIBUKI_MUKI do
		table.insert(
			shibuki,
			Ui.create("Frame", {
				Name = `Shibuki{index}`,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Size = UDim2.fromOffset(SHIBUKI_SIZE, SHIBUKI_SIZE),
				Rotation = 45,
				BackgroundColor3 = HudIsho.Color.Kin,
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				ZIndex = 3,
				Visible = false,
				Parent = panel,
			})
		)
	end
	return {
		panel = panel,
		title = title,
		detail = detail,
		names = {},
		harai = harai,
		sen = sen,
		shibuki = shibuki,
		tweens = {},
		token = 0,
	}
end

-- 味方軍が拠点 name を制圧した。出している制圧の知らせがあればまとめ、無ければ新しく出す。大演出を出せるときだけ飾りを添える
local function showSeiatsu(name: string)
	local entry = seiatsu
	if entry then
		if not table.find(entry.names, name) then
			table.insert(entry.names, name)
		end
		-- まとめた知らせは並びの一番上へ上げ、最後の制圧から数えて消す
		order -= 1
		entry.panel.LayoutOrder = order
		local index = table.find(shown, entry.panel)
		if index then
			table.remove(shown, index)
		end
		table.insert(shown, 1, entry.panel)
		applyOrikaeshi()
		scheduleFade(entry.panel)
	else
		local panel, title, detail = showPanel("", "", Colors.Gun[PLAYER_GUN], false, false, "Tsujo")
		entry = newSeiatsu(panel, title, detail)
		table.insert(entry.names, name)
		seiatsu = entry
		seiatsuOf[panel] = entry
	end
	local current = entry :: Seiatsu
	local titleText, detailText = DaiEnshutsu.seiatsuTextOf(current.names)
	current.title.Text = titleText
	current.detail.Text = detailText
	local kiki = DaiEnshutsuKanri.isKiki()
	local katachi = DaiEnshutsuKanri.katachiOf("Seiatsu")
	if katachi == "Midashi" and not GekihaHyoji.isKeigen() then
		DaiEnshutsuKanri.hajimeru("Seiatsu", DaiEnshutsu.jikanOf("Seiatsu"))
		playKazari(current)
	else
		stopKazari(current, false)
	end
	seiatsuKaisu += 1
	list:SetAttribute("SeiatsuKaisu", seiatsuKaisu)
	list:SetAttribute("SaigoSeiatsu", detailText)
	list:SetAttribute("SaigoSeiatsuKatachi", katachi)
	list:SetAttribute("SaigoSeiatsuKiki", kiki)
end

-- 戦闘の出撃メンバーの間（GekihaHyoji.isActive）から外れた（決着でリザルトへ・イベントシーン）。並びにある制圧の知らせを、
-- 払いなどの飾りだけでなく枠ごとすぐ消し（消し始めていたものも）、大演出の順番の記録からも外す。遅れて走る飾りの処理は
-- 番号が変わって、消す時刻の処理は枠がもう無くて、何もしない（後から出し直さない）。秘計の知らせ・上忍の軍団の知らせは消さない
local function seiatsuKesu()
	local entries: { Seiatsu } = {}
	for _, entry in seiatsuOf do
		table.insert(entries, entry)
	end
	for _, entry in entries do
		stopKazari(entry, false)
		remove(entry.panel)
	end
	DaiEnshutsuKanri.owaru("Seiatsu")
end

local function gekihaTween(object: Instance, time: number, goals: { [string]: any }, style: Enum.EasingStyle?)
	local tween = TweenService:Create(
		object,
		TweenInfo.new(time, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		goals
	)
	table.insert(gekiha.tweens, tween)
	tween:Play()
end

local function gekihaStop()
	for _, tween in gekiha.tweens do
		tween:Cancel()
	end
	table.clear(gekiha.tweens)
	gekiha.token += 1
end

-- 文の幅（並びの倍率で縮める前のピクセル）
local function measure(text: string, size: number, font: Enum.Font): number
	return TextService:GetTextSize(text, size, font, Vector2.new(4096, 4096)).X
end

-- 撃破の札の枠の大きさ（並びの倍率で縮める前。左端の帯の幅も）
local function gekihaWakuOf(): GekihaEnshutsu.ShiraseWaku
	return { width = noticeWidth(), height = HEIGHT, obi = STRIPE }
end

local function kazariTween(
	object: Instance,
	time: number,
	goals: { [string]: any },
	style: Enum.EasingStyle?,
	direction: Enum.EasingDirection?
)
	local tween = TweenService:Create(
		object,
		TweenInfo.new(time, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out),
		goals
	)
	table.insert(gekiha.kazariTweens, tween)
	tween:Play()
end

-- 撃破の札の枠の飾りを止めて隠す
local function gekihaKazariStop()
	for _, tween in gekiha.kazariTweens do
		tween:Cancel()
	end
	table.clear(gekiha.kazariTweens)
	gekiha.kazariToken += 1
	gekiha.harai.Visible = false
	gekiha.shu.Visible = false
	for _, dot in gekiha.shibuki do
		dot.Visible = false
	end
end

-- 段階が上がったときの撃破の札の枠の飾り（撃破の表示の札の飾り GekihaEnshutsu.renzokuMieOf を、枠の中に移した置き場所
-- kazari に出す）。墨の払いが右から左へ伸びて薄れ、10 体からは数を斜めに切る短い朱の斬線、20 体からは数の右から金の飛沫。
-- 置き場所が枠に収まらない斬線と飛沫は出さない
local function gekihaKazari(mie: GekihaEnshutsu.RenzokuMie, kazari: GekihaEnshutsu.ShiraseKazari)
	gekihaKazariStop()
	local token = gekiha.kazariToken
	local function isCurrent(): boolean
		return token == gekiha.kazariToken
	end
	local haraiTime = GekihaEnshutsu.RENZOKU_HARAI_TIME
	local shuTime = GekihaEnshutsu.RENZOKU_SHU_TIME
	local parts: { string } = {}
	if mie.harai then
		local r = kazari.harai
		local harai = gekiha.harai
		harai.Position = UDim2.fromOffset(r.x + r.width, r.y)
		harai.Size = UDim2.fromOffset(0, r.height)
		harai.BackgroundTransparency = 0
		harai.Visible = true
		kazariTween(
			harai,
			haraiTime,
			{ Size = UDim2.fromOffset(r.width, r.height) },
			Enum.EasingStyle.Quart,
			Enum.EasingDirection.Out
		)
		task.delay(haraiTime, function()
			if isCurrent() then
				kazariTween(harai, shuTime, { BackgroundTransparency = 1 })
			end
		end)
		task.delay(haraiTime + shuTime, function()
			if isCurrent() then
				harai.Visible = false
			end
		end)
		table.insert(parts, "Harai")
	end
	local shuAt = kazari.shu
	if mie.shuZan and shuAt then
		local shu = gekiha.shu
		shu.Position = UDim2.fromOffset(shuAt.x, shuAt.y)
		shu.Size = UDim2.fromOffset(0, GekihaEnshutsu.RENZOKU_SHU_THICKNESS)
		shu.BackgroundTransparency = 0
		shu.Visible = true
		task.delay(haraiTime / 2, function()
			if not isCurrent() then
				return
			end
			kazariTween(
				shu,
				0.07,
				{ Size = UDim2.fromOffset(GekihaEnshutsu.RENZOKU_SHU_LENGTH, GekihaEnshutsu.RENZOKU_SHU_THICKNESS) }
			)
			kazariTween(shu, shuTime, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end)
		task.delay(haraiTime / 2 + shuTime, function()
			if isCurrent() then
				shu.Visible = false
			end
		end)
		table.insert(parts, "Shu")
	end
	local origin = kazari.shibuki
	if mie.kinShibuki and origin then
		for index, dot in gekiha.shibuki do
			local saki = kazari.shibukiSaki[index]
			if not saki then
				continue
			end
			dot.Position = UDim2.fromOffset(origin.x, origin.y)
			dot.BackgroundTransparency = 1
			dot.Visible = true
			task.delay(haraiTime, function()
				if not isCurrent() then
					return
				end
				dot.BackgroundTransparency = 0
				kazariTween(dot, SHIBUKI_TIME, {
					Position = UDim2.fromOffset(saki.x, saki.y),
					BackgroundTransparency = 1,
				})
			end)
			task.delay(haraiTime + SHIBUKI_TIME, function()
				if isCurrent() then
					dot.Visible = false
				end
			end)
		end
		table.insert(parts, "Shibuki")
	end
	gekihaKazariKaisu += 1
	list:SetAttribute("GekihaWakuKazariKaisu", gekihaKazariKaisu)
	list:SetAttribute("SaigoGekihaWakuKazari", table.concat(parts, "+"))
end

-- 撃破の札の枠に中身 fuda を出す（出している枠を書き換える）。撃破の表示の札と同じく、小さい金属の色の「連続撃破」の見出しと、
-- 段階ごとに大きくする数（GekihaEnshutsu.fudaMojiOf）を分けて置き（GekihaEnshutsu.shiraseNarabiOf）、端に縮めた節目は文だけに
-- する。pop（段階が上がったか節目。演出の軽減の間は来ない）なら数（か節目の文）だけを広げてから戻し、段階が上がったときは枠の
-- 中に飾りを出す。連続撃破は、途切れる時刻まで窓の残りの細線を縮める
local function gekihaDasu(fuda: GekihaEnshutsu.Fuda, pop: boolean)
	gekihaStop()
	gekiha.fuda = fuda
	local text = GekihaEnshutsu.fudaTextOf(fuda)
	local moji = GekihaEnshutsu.fudaMojiOf(fuda)
	local midashiText = moji.midashi
	local waku = gekihaWakuOf()
	local narabi = GekihaEnshutsu.shiraseNarabiOf(
		waku,
		fuda,
		measure(moji.suuji, moji.suujiSize, Ui.Font.Heavy),
		if midashiText then measure(midashiText, GekihaEnshutsu.RENZOKU_MIDASHI_SIZE, Ui.Font.Bold) else nil
	)
	local suuji = narabi.suuji
	gekiha.suuji.Text = moji.suuji
	gekiha.suuji.TextSize = moji.suujiSize
	gekiha.suuji.TextColor3 = GekihaHyoji.renzokuIroOf(moji.iro)
	-- 数は下の真ん中を要にして広げる。箱は縮めて描く字の丸めの分だけ左右に広げる（GekihaEnshutsu.suujiHakoOf）
	gekiha.suuji.Position = UDim2.fromOffset(suuji.x + suuji.width / 2, suuji.y + suuji.height)
	gekiha.suuji.Size = UDim2.fromOffset(GekihaEnshutsu.suujiHakoOf(suuji, moji.suuji).width, suuji.height)
	gekiha.suuji.TextTransparency = 0
	gekiha.suujiRinkaku.Transparency = 0.05
	local midashi = narabi.midashi
	gekiha.midashi.Visible = midashi ~= nil
	if midashi then
		gekiha.midashi.Text = midashiText or ""
		gekiha.midashi.Position = UDim2.fromOffset(midashi.x, midashi.y)
		gekiha.midashi.Size = UDim2.fromOffset(midashi.width, midashi.height)
	end
	gekiha.midashi.TextTransparency = 0
	gekiha.midashiRinkaku.Transparency = 0.05
	local wariai = GekihaEnshutsu.nokoriOf(fuda.made, os.clock())
	local nokoriLength = narabi.nokori.width
	gekiha.nokori.Visible = fuda.fushime == nil and wariai > 0
	gekiha.nokori.Size = UDim2.fromOffset(nokoriLength * wariai, GekihaEnshutsu.RENZOKU_NOKORI_THICKNESS)
	gekiha.nokori.BackgroundTransparency = 0
	if gekiha.nokori.Visible then
		gekihaTween(
			gekiha.nokori,
			wariai * Config.GekihaEnshutsu.RenzokuWindow,
			{ Size = UDim2.fromOffset(0, GekihaEnshutsu.RENZOKU_NOKORI_THICKNESS) },
			Enum.EasingStyle.Linear
		)
	end
	gekiha.panel.BackgroundTransparency = HudIsho.Shirase.Transparency
	gekiha.fuchi.Transparency = 0.25
	gekiha.stripe.BackgroundTransparency = 0
	gekiha.pop.Scale = 1
	refreshGekiha()
	local popScale = 1
	if pop and gekiha.panel.Visible then
		-- 段階が上がったときは数だけを 1.5 倍から戻す（資料の A。見出しと枠は動かさない）。端に縮めた節目の文は少しだけ広げる
		popScale = narabi.pop
		gekiha.pop.Scale = popScale
		gekihaTween(gekiha.pop, GekihaEnshutsu.RENZOKU_SUUJI_POP_TIME, { Scale = 1 }, Enum.EasingStyle.Cubic)
		if fuda.fushime == nil then
			gekihaKazari(GekihaEnshutsu.renzokuMieOf(fuda.dankai), GekihaEnshutsu.shiraseKazariOf(waku, narabi))
		end
	end
	-- 出した回数は最後に書く（回数の変化を見張れば、ほかの Attribute はもう書けている）
	list:SetAttribute("SaigoGekihaWaku", text)
	list:SetAttribute("GekihaWakuPop", popScale)
	gekihaKaisu += 1
	list:SetAttribute("GekihaWakuKaisu", gekihaKaisu)
end

-- 撃破の札の枠を消す。fade なら（見えていれば）静かに薄くして消す
local function gekihaKesu(fade: boolean)
	gekihaStop()
	if not (fade and gekiha.panel.Visible) then
		gekihaKazariStop()
		gekiha.fuda = nil
		refreshGekiha()
		return
	end
	local token = gekiha.token
	gekihaTween(gekiha.midashi, GEKIHA_FADE, { TextTransparency = 1 })
	gekihaTween(gekiha.midashiRinkaku, GEKIHA_FADE, { Transparency = 1 })
	gekihaTween(gekiha.suuji, GEKIHA_FADE, { TextTransparency = 1 })
	gekihaTween(gekiha.suujiRinkaku, GEKIHA_FADE, { Transparency = 1 })
	gekihaTween(gekiha.panel, GEKIHA_FADE, { BackgroundTransparency = 1 })
	gekihaTween(gekiha.fuchi, GEKIHA_FADE, { Transparency = 1 })
	gekihaTween(gekiha.stripe, GEKIHA_FADE, { BackgroundTransparency = 1 })
	gekihaTween(gekiha.nokori, GEKIHA_FADE, { BackgroundTransparency = 1 })
	task.delay(GEKIHA_FADE, function()
		if token == gekiha.token then
			gekihaKazariStop()
			gekiha.fuda = nil
			refreshGekiha()
		end
	end)
end

-- 撃破の札の枠を作る。知らせと同じ枠（HudIsho.shirase）で、左端の帯は琥珀（撃破の光の色）、中に小さい見出しと大きい数を
-- 置き（位置と大きさは gekihaDasu が決める）、下の縁の上に窓の残りの金の細線を引く。段階が上がったときの墨の払い（文字の下）・
-- 短い朱の斬線と金の飛沫（文字の上）を作り置く。並びの一番上に置き、出さない間は隠す（UIListLayout は隠した枠を並べない）
local function buildGekiha(): Gekiha
	local stripe: Frame = Ui.create("Frame", {
		Name = "Stripe",
		Size = UDim2.new(0, STRIPE, 1, 0),
		BackgroundColor3 = HudIsho.Color.Kohaku,
		BorderSizePixel = 0,
	})
	local midashi = Ui.text({
		Name = "Midashi",
		Font = Ui.Font.Bold,
		TextSize = GekihaEnshutsu.RENZOKU_MIDASHI_SIZE,
		TextColor3 = HudIsho.Color.Kinzoku,
		TextYAlignment = Enum.TextYAlignment.Bottom,
		ZIndex = 2,
	})
	local midashiRinkaku = HudIsho.rinkaku(midashi, 1.5)
	local suuji = Ui.text({
		Name = "Suuji",
		AnchorPoint = Vector2.new(0.5, 1),
		Font = Ui.Font.Heavy,
		TextSize = GekihaEnshutsu.RENZOKU_SUUJI_SIZES[1],
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Bottom,
		ZIndex = 2,
	})
	local suujiRinkaku = HudIsho.rinkaku(suuji, 1.5)
	local pop: UIScale = Ui.create("UIScale", { Name = "Pop", Parent = suuji })
	local nokori = HudIsho.kirikomi({
		Name = "Nokori",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 1, -SEN_BOTTOM),
		Size = UDim2.fromOffset(0, GekihaEnshutsu.RENZOKU_NOKORI_THICKNESS),
		ZIndex = 2,
		Visible = false,
	}, HudIsho.Color.Kin, 0, "Left")
	local harai = HudIsho.obi({
		Name = "Harai",
		AnchorPoint = Vector2.new(1, 0),
		ZIndex = 0,
		Visible = false,
	}, 0, "Left")
	local shu = HudIsho.kirikomi({
		Name = "Shu",
		Size = UDim2.fromOffset(0, GekihaEnshutsu.RENZOKU_SHU_THICKNESS),
		ZIndex = 3,
		Visible = false,
	}, HudIsho.Color.Shu, GekihaEnshutsu.RENZOKU_SHU_ANGLE, "None")
	local children: { Instance } = { stripe, harai, midashi, suuji, nokori, shu }
	local shibuki: { Frame } = {}
	for index = 1, #GekihaEnshutsu.SHIRASE_SHIBUKI_MUKI do
		local size = GekihaEnshutsu.SHIRASE_SHIBUKI_SIZE
		local dot: Frame = Ui.create("Frame", {
			Name = `Shibuki{index}`,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(size, size),
			Rotation = 45,
			BackgroundColor3 = HudIsho.Color.Kin,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ZIndex = 3,
			Visible = false,
		})
		table.insert(shibuki, dot)
		table.insert(children, dot)
	end
	local panel = HudIsho.shirase({
		Name = "Gekiha",
		LayoutOrder = GEKIHA_ORDER,
		Size = UDim2.fromOffset(noticeWidth(), HEIGHT),
		Visible = false,
	}, children)
	panel.Parent = list
	return {
		panel = panel,
		fuchi = panel:FindFirstChildOfClass("UIStroke") :: UIStroke,
		stripe = stripe,
		midashi = midashi,
		midashiRinkaku = midashiRinkaku,
		suuji = suuji,
		suujiRinkaku = suujiRinkaku,
		pop = pop,
		nokori = nokori,
		harai = harai,
		shu = shu,
		shibuki = shibuki,
		fuda = nil,
		tweens = {},
		token = 0,
		kazariTweens = {},
		kazariToken = 0,
	}
end

-- 拠点の Configuration の軍を見張り、味方軍が制圧したら知らせを出す。最初に見た軍（出撃で拠点を作ったときと、途中で
-- 読み込んだとき）は覚えるだけ。拠点の Configuration は決着とロビーへの戻りで消えるので、つないだ接続も一緒に切れる
local function watchKyoten(kyoten: Instance)
	local known = kyoten:GetAttribute("Gun")
	kyoten:GetAttributeChangedSignal("Gun"):Connect(function()
		local gun = kyoten:GetAttribute("Gun")
		local scene = Sounds.kyotenSceneFor(known, gun, PLAYER_GUN)
		known = gun
		if scene == "Seiatsu" and GekihaHyoji.isActive() then
			local name = kyoten:GetAttribute("DisplayName")
			showSeiatsu(if type(name) == "string" and name ~= "" then name else kyoten.Name)
		end
	end)
end

function HikeiNoticeController.start()
	HokokuOtoKanri.start()
	list = Ui.create("Frame", {
		Name = "List",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -RIGHT, 0, Ui.Minimap.Top),
		Size = UDim2.fromOffset(WIDTH, (HEIGHT + GAP) * MAX_NOTICES),
		BackgroundTransparency = 1,
	}, {
		-- 知らせは並びと同じ幅なので、左にそろえても位置は変わらない。幅を絞った知らせ（applyOrikaeshi）だけ左端に寄る
		Ui.create("UIListLayout", {
			SortOrder = Enum.SortOrder.LayoutOrder,
			HorizontalAlignment = Enum.HorizontalAlignment.Left,
			Padding = UDim.new(0, GAP),
		}),
	})
	oshiPad = Ui.create("UIPadding", { Name = "KaiwaOshi", Parent = list })
	-- 次の置き場所へ移した知らせを入れる枠（大きさ 0。左上を実際のピクセルで決め、並びと同じ倍率で縮める）
	betsu = Ui.create("Frame", {
		Name = "Betsu",
		Size = UDim2.fromOffset(0, 0),
		BackgroundTransparency = 1,
	})
	betsuScale = Ui.create("UIScale", { Name = "Scale", Parent = betsu }) :: UIScale
	Ui.screenGui("HikeiNotice", Ui.Layer.HikeiNotice, { list, betsu })
	gekiha = buildGekiha()
	Ui.fitTouchLayout(list, nil, nil, TouchLayout.hikeiNoticeScaleOf)
	Ui.onTouchLayoutChanged(applyLayout)
	applyLayout()
	Ui.onKaiwaWakuChanged(applyOshi)
	list:GetPropertyChangedSignal("AbsolutePosition"):Connect(applyOshi)
	list:GetPropertyChangedSignal("AbsoluteSize"):Connect(applyOshi)
	applyOshi()
	-- 撃破の表示の札を置けない画面で、札の代わりに並びの先頭の枠を使わせる
	GekihaHyoji.setShiraseWaku({ dasu = gekihaDasu, kesu = gekihaKesu })
	-- 戦闘の出撃メンバーの間から外れたら、拠点の制圧の知らせを枠ごと消す（リザルトの幕の下へ持ち越さない）
	GekihaHyoji.onHazureru(seiatsuKesu)
	-- 目標の指示（#184）。順番の来た目標を並びに出し、戦闘の出撃メンバーの間から外れたら文・音・丸い強調を片付ける
	MokuhyoKanri.teijiSareta:Connect(showMokuhyo)
	GekihaHyoji.onHazureru(mokuhyoKesu)

	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local remote = remotes:WaitForChild("NotifyHikei") :: RemoteEvent
	remote.OnClientEvent:Connect(function(notice: unknown)
		if not HikeiNotice.isNotice(notice) then
			warn("HikeiNoticeController: 秘計の知らせの形が正しくない")
			return
		end
		local received = notice :: HikeiNotice.Notice
		show(received)
		if received.kind == "Hatsudo" then
			SoundPlayer.playUi("HikeiHatsudo")
			HokokuOtoKanri.hikeiHatsudo()
		end
	end)
	local gundanRemote = remotes:WaitForChild("NotifyGundan") :: RemoteEvent
	gundanRemote.OnClientEvent:Connect(function(notice: unknown)
		if not GundanNotice.isNotice(notice) then
			warn("HikeiNoticeController: 上忍の軍団の知らせの形が正しくない")
			return
		end
		local received = notice :: GundanNotice.Notice
		showGundan(received)
		HokokuOtoKanri.gundan(received.kind, received.gun, received.name, GekihaHyoji.isActive())
	end)
	local shikiRemote = remotes:WaitForChild("NotifyShiki") :: RemoteEvent
	shikiRemote.OnClientEvent:Connect(function(notice: unknown)
		if not ShikiNotice.isNotice(notice) then
			warn("HikeiNoticeController: 士気の知らせの形が正しくない")
			return
		end
		showShiki(notice :: ShikiNotice.Notice)
	end)

	-- 危機か自分の秘計の帯が始まったら、出している制圧の知らせの飾りだけを打ち切る（知らせは残す）
	DaiEnshutsuKanri.onUchikiri("Seiatsu", function()
		local entry = seiatsu
		if entry and entry.harai.Visible then
			stopKazari(entry, true)
			seiatsuUchikiriKaisu += 1
			list:SetAttribute("SeiatsuUchikiriKaisu", seiatsuUchikiriKaisu)
		end
	end)
	task.spawn(function()
		local kyotenFolder = ReplicatedStorage:WaitForChild(KYOTEN_FOLDER)
		kyotenFolder.ChildAdded:Connect(watchKyoten)
		for _, kyoten in kyotenFolder:GetChildren() do
			watchKyoten(kyoten)
		end
	end)
end

return HikeiNoticeController
