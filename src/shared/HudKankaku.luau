--!strict
-- 戦闘の HUD の間隔の決まり（#182 の PM判断 10/21）。枠と帯の内側の余白と、枠の中の項目どうしの間を、どの部品でも
-- この値にそろえる。値は 4 の倍数の段階（4・8・12・16）から選ぶ。Roblox の API は使わない（並べ方を Lune で確かめる
-- BattleStatus.luau と、クライアントの HUD の部品が同じ値を読む）。
--
-- - 枠と帯の内側は、左右に WakuYoko、上下に WakuTate 以上をあける。狭い画面（タッチの配置で縮め、文字を読める下限まで
--   上げたとき）で段が入らなければ、上下の余白から詰める（文字を下限より小さくしない）
-- - 秘計の枚のような小さい札の内側は、左右に FudaYoko、上下に FudaTate をあける
-- - 枠の中は、段と段の間を Dan、名前の札と数・ゲージのようなひとまとまりの項目の中を Kumi、
--   まとまりどうし（中央の列と両脇の欄、ゲージと数の欄）を Retsu あける
-- - 部品と部品の間と、画面の端からの余白は、役割ごとの値（Hashi・Tsumi〜・Narabi・Tonari〜）を今の値のまま置く（#182 の
--   PM判断 10/21 11:50。一律 12 にはしない）。4 の倍数の段階には入れない。クライアントの部品と TouchLayout.luau・
--   GekihaEnshutsu.luau が同じ値を読むので、変えると PC とタッチの配置と固定札の置き場所が一緒に動く
--   （TouchLayout.spec.luau と GekihaEnshutsu.spec.luau の配置の検査で確かめてから変える）
-- - 役割が同じで値が違う所は、狭い画面の実描画を見てからそろえるかを決める（そろえる候補）。左下の枠の上に積む保護の表示
--   （TsumiHogo 6）と PC の台詞（TsumiSerifu 12）、隣の部品との間（TonariShosai 6・TonariShirase 12・
--   TonariKazari 8・固定札の KoteiGap 6）、PC の秘計の枚どうし（Narabi 6）とタッチの配置の枚どうし（TouchControls 節の Gap 12）
-- - PC の右下の秘計の枚・連続撃破の帯・撃破の合計は、近い一群に見せるため、間を TonariRenzoku（4）だけにする（#182 の PM判断
--   10/21 20:52。本人の資料の A「墨斬り」の右下の並び）。そろえる候補には入れない
-- - 次の間隔は Config.luau に置いたまま（タッチの配置と小さい画面の仮の値として調整するため）
--   - TouchControls 節の Margin（24。タッチの配置の画面の端。Hashi と同じ値）と Gap（12。ボタンどうし・秘計の枚どうしと、
--     ほかの部品との間）
--   - SmallScreen 節の Margin・Gap（8。小さい画面の画面の端と部品どうし。PC の固定札の追加の候補の画面の端も）
--   - LabelSentaku 節の KoteiGap（6。PC の窓での中にいる拠点の固定札とほかの部品の間）
-- - 上部の戦況の帯の上端（BattleStatusController の TOP 8）と、ミニマップの上端（Ui.Minimap の Top 84。戦況の帯の下に 8 あける）は、
--   ここに入れていない

local HudKankaku = {}

-- 枠と帯の内側の、左右の余白と上下の余白（上下は下限）
HudKankaku.WakuYoko = 16
HudKankaku.WakuTate = 8
-- 小さい札の内側の、左右の余白と上下の余白
HudKankaku.FudaYoko = 8
HudKankaku.FudaTate = 4
-- 枠の中の段と段の間
HudKankaku.Dan = 4
-- ひとまとまりの項目の中の間（名前の札と数・ゲージ）
HudKankaku.Kumi = 8
-- 項目のまとまりどうしの間（中央の列と両脇の欄、ゲージと数の欄）
HudKankaku.Retsu = 12

-- 幅の狭い枠（ミニマップの下の見ている対象の詳細。幅はミニマップと同じ 200）の内側の左右（#182 の HUD 監査の 16）。
-- 枠と帯の WakuYoko では、名前の行に札（幅 64）を並べる間の名前の欄が足りないので、小さい札と同じ段階にする。
-- 上下はこの決まりに入れない（詳細の高さを変えると TouchLayout.luau の置き場所が動くので、今の 6 のまま）
HudKankaku.SemaiWakuYoko = 8

-- 画面の端と HUD の部品の間（左下の体力の枠・右下の撃破の表示・台詞・ミニマップの右。PC とタッチの配置で同じ）
HudKankaku.Hashi = 24
-- 左下の体力の枠と、その上に積む部品の間。再出撃の保護の表示と、PC の戦闘中の台詞（SerifuController。#182 の PM判断
-- 2026-10-22 18:46 で枠の上の操作の案内を消し、台詞を枠の上へ下げた。前の台詞と案内の間と同じ 12）。
-- 保護の間に台詞を上へ寄せる高さは、保護の表示の高さ + TsumiHogo
HudKankaku.TsumiHogo = 6
HudKankaku.TsumiSerifu = 12
-- 同じ部品を並べる間。PC の右下の秘計の枚どうしと、ミニマップの左に積む秘計の知らせどうし
HudKankaku.Narabi = 6
-- 隣の部品との間。ミニマップとその下の見ている部隊の詳細（PC の詳細はほかの部品ともこの幅をあける）、ミニマップとその左の
-- 秘計の知らせ、撃破の飾り（節目の大見出し）とほかの部品（PC）
HudKankaku.TonariShosai = 6
HudKankaku.TonariShirase = 12
HudKankaku.TonariKazari = 8
-- PC の右下の一群の間。上から秘計の枚の並び・連続撃破の帯・撃破の表示を、この間で縦に積む（#182 の PM判断 10/21 20:52）
HudKankaku.TonariRenzoku = 4

return HudKankaku
