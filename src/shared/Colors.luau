--!strict
-- 軍・クラン・キャラクターの色。画面、下忍、仮置きの見た目は色をここから引く。
-- Color3 を使うので、Lune のテストからは読まない。

local Characters = require("./Characters")
local Gun = require("./Gun")

local Colors = {}

-- 味方軍と敵軍。ミニマップや HUD で軍を見分ける
Colors.Gun = {
	Mikatagun = Color3.fromRGB(60, 130, 230),
	Tekigun = Color3.fromRGB(220, 60, 50),
}

-- 仮モデルの体を、クランとキャラクターの色の代わりに軍で塗る色（#142 の PM判断 2026-10-23「本番モデル導入までの
-- 敵味方識別を先行」）。敵軍の下忍の体（部隊の下忍の個体と窓口で出した敵。EnemyService）の頭巾・胴・腕と、敵軍の上忍・
-- 首領の個体（JoninKotaiService）の胴と腕をこの色で塗り、味方軍の青と名札を読む前に見分けさせる。
-- 味方軍は載せない（クランとキャラクターの色のまま）。操作キャラクター・役者・名札の縁取り・本番の4クランのモデルの色
-- （Colors.Clan）には使わない。本番モデルを採るとき、または赤が背景や演出に埋もれるときは、ここの色だけを見直す
Colors.Body = {
	Tekigun = Colors.Gun.Tekigun,
} :: { [Gun.Gun]: Color3? }

-- クランの色。下忍の見た目など、クランを見分けるところで使う（仮モデルの敵軍の下忍の体は Colors.Body）
Colors.Clan = {
	Iga = Color3.fromRGB(42, 47, 65),
	Koga = Color3.fromRGB(80, 130, 60),
	Fuma = Color3.fromRGB(100, 50, 120),
	Saika = Color3.fromRGB(200, 120, 40),
	NeNoKuni = Color3.fromRGB(96, 16, 28),
} :: { [Characters.ClanId]: Color3 }

-- 敵軍の下忍の装束の色（#578）。クランによらず敵軍の下忍はこの色の体（型紙 GeninTeki）を着る。少し暗い臙脂で、伊賀の紺より
-- 明るく甲賀の緑より暗い（赤と緑の見分けにくい人にも明るさで分かる）。型紙の絵は meshy-character の clan_colors.py が
-- ここから読んで塗る。変えたら絵を作り直して上げ直す
Colors.TekiGenin = Color3.fromRGB(165, 38, 48)

-- 根の国の下忍の装束の色（#587）。通常の敵の赤（TekiGenin）より暗い赤で、並べると別の軍と分かり、味方（クランの色）とは
-- 見間違えない。型紙 GeninNeNoKuni の絵は clan_colors.py が `--clans nenokuni=TekiGeninNeNoKuni` でここから読んで塗る。
-- 変えたら絵を作り直して上げ直す（Colors.Clan の NeNoKuni も同じ値にする）
Colors.TekiGeninNeNoKuni = Color3.fromRGB(96, 16, 28)

-- キャラクターの色。仮置きの見た目の色分けに使う（敵軍の上忍・首領の個体の体は Colors.Body）。NINJAMCP のイラストの背景色に合わせた
Colors.Character = {
	Jin = Color3.fromRGB(139, 30, 35),
	Torika = Color3.fromRGB(106, 46, 122),
	Sekishusai = Color3.fromRGB(43, 138, 150),
	KanaOni = Color3.fromRGB(190, 100, 45),
	-- 於兎の桃色（口寄せの兎の色）
	Oto = Color3.fromRGB(214, 110, 150),
	-- 宇迦の狐火の橙
	Uka = Color3.fromRGB(226, 104, 44),
	-- ネムの着物の紫
	Nemu = Color3.fromRGB(150, 84, 206),
	-- シャオランの着物の黄
	Shaoran = Color3.fromRGB(206, 154, 36),
	Hayate = Color3.fromRGB(52, 140, 90),
	-- 赤い瞳の瞳術（NINJAMCP）。軍の赤とは別の暗い赤
	Karma = Color3.fromRGB(140, 30, 60),
	-- 棍棒の兄弟。鬼のように赤い兄、土の色の弟
	Atoza = Color3.fromRGB(165, 50, 40),
	Aun = Color3.fromRGB(130, 90, 45),
	-- 試験用の NPC。敵軍は風魔に近い紫、味方軍は伊賀に近い青
	ShikenShuryo = Color3.fromRGB(90, 40, 100),
	ShikenJonin1 = Color3.fromRGB(130, 70, 140),
	ShikenJonin2 = Color3.fromRGB(150, 95, 165),
	ShikenJonin3 = Color3.fromRGB(70, 110, 180),
	-- 伊賀1・敗北確認で足す敵軍の上忍。上忍1・2と見分けるよう、赤みと青みに寄せた紫
	ShikenJonin4 = Color3.fromRGB(165, 70, 130),
	ShikenJonin5 = Color3.fromRGB(105, 75, 160),
	ShikenJonin6 = Color3.fromRGB(60, 130, 170),
	-- 加勢の上忍（#134）。敵軍に足す汎用の上忍。試験の上忍と見分けるよう、灰に寄せた紫
	KaseiJonin1 = Color3.fromRGB(120, 95, 135),
	KaseiJonin2 = Color3.fromRGB(135, 100, 120),
	KaseiJonin3 = Color3.fromRGB(105, 100, 145),
} :: { [string]: Color3 }

return Colors
