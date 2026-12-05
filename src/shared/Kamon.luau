--!strict
-- クランの紋（家紋）の画像の表（#351）。陣幕・幟・旗に貼る紋を、クランの ID から引く。Roblox に依存しない。
-- 門（Mon.luau）とは別の物。
--
-- - 軍 → 紋は、ステージの定義の「軍 → クラン」（Stages.clanOf。味方軍は clan、敵軍は tekigun）を通して、この表で引く。
--   伊賀1 は 伊賀 と 風魔、伊賀3 は 伊賀 と 甲賀。ステージ ID の分岐は書かない
-- - 画像は白 1 色の紋（地は透明の正方形）。貼る面（Decal）の Color3 を IRO にして、色を付ける。布の色は紋とは別に塗る
-- - 画像の ID が空（""）のクランは、紋なし（面の Texture が空になり、布の色だけが見える）。画像を登録したら、GAZO の
--   その行の ID を書き換えるだけで済む
--
-- 使う所
-- - 拠点の所属で替える紋: 区画の装飾のうち、タグ KyotenIro（Mejirushi.KYOTEN_IRO）の部品の子で、名前が MEN の Decal。
--   出撃している間、KyotenService が、布の色を塗るのと同じ見回りで、拠点の今の所属の軍の紋に張り替える。
--   紋の面を持たない布（伊賀1 の拠点の陣幕・幟）は、今までどおり色だけが替わる
-- - 替えない紋（本陣の陣幕と幟）: 置く時にこの表から引いて貼る（伊賀1 の景色の道具 tools/place/iga1_keshiki.luau の MON、
--   城の見た目の組み立て Iga2ShinShiroKumitate.luau）

local Kamon = {}

-- クラン ID → 紋の画像。伊賀は丸に手裏剣、風魔は丸に風の巴（fal で作った白い紋を Roblox に上げた画像。伊賀1 の景色の
-- 道具の MON から移した。#129）。甲賀は丸に亀甲に苦無（白 1 色・透明の地・1024 × 1024。#351）。
-- 行の ID を空（""）にすると、そのクランは紋なし（色だけ）で動く
Kamon.GAZO = {
	Iga = "rbxassetid://140684420660618",
	Fuma = "rbxassetid://94582445217497",
	Koga = "rbxassetid://84262795077386",
} :: { [string]: string }

-- 紋の面（Decal）の名前。KyotenService は、タグ KyotenIro の部品の子のうち、この名前の面だけを張り替える
Kamon.MEN = "Kamon"

-- 紋の面の Color3（RGB。白い紋を生成りの白に寄せる。伊賀1 の景色の道具の紋の板と同じ値）
Kamon.IRO = { 240, 236, 226 }

-- クラン clan の紋の画像。クランが無い・表に無い・画像が未登録なら空の文字列（紋なし）
function Kamon.gazoOf(clan: string?): string
	return if clan then Kamon.GAZO[clan] or "" else ""
end

-- クラン clan の紋の画像があるか
function Kamon.aru(clan: string?): boolean
	return Kamon.gazoOf(clan) ~= ""
end

return Kamon
