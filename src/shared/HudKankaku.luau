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
-- - 部品と部品の間と、画面の端からの余白はこの決まりに入れていない（撃破数と秘計の枚の間など。変えると TouchLayout.luau の
--   配置と固定札の置き場所が動くため、今の値のまま）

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

return HudKankaku
