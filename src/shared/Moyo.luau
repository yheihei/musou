--!strict
-- 模様の材質（MaterialVariant）の表（#349）。Roblox に依存しない。石垣・漆喰・瓦・木の板・土・砂利・石畳・草の、継ぎ目の
-- ない模様（fal の google/nano-banana-2.1 で作り、継ぎ目を手元で直し、色の平均をそろえ、法線と粗さを明るさから作って
-- Roblox に上げた画像。作り方と並べた画は #349）。
--
-- - MaterialVariant は MaterialService に置く物で、プレースで管理する（Rojo の同期の外。default.project.json に足さない）。
--   置く道具は tools/place/moyo.luau（この表を Shared の写しから読み、無ければ作り、あれば値を合わせる）
-- - 区画ごとに切り替えず、名前で共有する。部品は MaterialVariant に名前を入れ、Material を表の base にする（違う Material の
--   部品には効かない）。MaterialService に無い名前の部品は、元の材質のまま見える
-- - 色の画像は、部品の Color を掛けて使う前提の明るい灰色（どの画像も、赤・緑・青それぞれの平均を HEIKIN にそろえた）。
--   色は部品の Color が決め、模様は明暗と少しの色むらだけを足す。だから 1 つの画像を、色の違う部品（濃い石・薄い石、
--   木の色いろいろ）に使える（部品の Color が模様に掛かるのは Studio の画で確かめる。掛からなければ画像を作り直す）
-- - 法線の画像は OpenGL の向き（緑が上）。粗さの画像は白いほど粗い（目地・溝ほど粗い）
-- - 低い画質・スマホで模様がつぶれて汚く見えないよう、タイルを大きめにする（studsPerTile）。地面は Organic（並びの
--   繰り返しを目立たせない）
-- - どの部品の行に付けるかは、城の見た目の表（Iga3Shiro.luau の MOYO）が、行の材質と色で決める

local Moyo = {}

-- 表の版（道具が、置いた MaterialVariant の Attribute MARK に書く）
Moyo.VERSION = "2026-12-06.1"
-- 道具が置いた印（Attribute の名前）。印の無い同じ名前の MaterialVariant（手で作った物）は、道具が上書きしない
Moyo.MARK = "Moyo"
-- 色の画像の、赤・緑・青それぞれの平均（0〜1。部品の Color に掛かる）
Moyo.HEIKIN = 0.8

export type Gazo = {
	-- 何の模様か（日本語）
	nani: string,
	color: string,
	normal: string,
	roughness: string,
}

export type Moyo = {
	-- MaterialVariant の名前（部品の MaterialVariant に入れる名前）
	name: string,
	-- 元の材質（Enum.Material の名前）。部品の Material と同じでないと効かない
	base: string,
	-- 画像の組（GAZO のキー）
	gazo: string,
	-- 模様 1 枚が覆うスタッド
	studsPerTile: number,
	-- 並べ方（Enum.MaterialPattern の名前）
	pattern: "Regular" | "Organic",
}

-- 画像の組（color は色、normal は法線、roughness は粗さ。どれも 1024 × 1024 の Image）
Moyo.GAZO = {
	Ishigaki = {
		nani = "石垣（打込み接ぎの花崗岩）",
		color = "rbxassetid://136022020239643",
		normal = "rbxassetid://84412878298870",
		roughness = "rbxassetid://114305392639175",
	},
	Shikkui = {
		nani = "漆喰の壁",
		color = "rbxassetid://102503557974347",
		normal = "rbxassetid://107273800875027",
		roughness = "rbxassetid://128940009770996",
	},
	Kawara = {
		nani = "瓦（本瓦葺き）",
		color = "rbxassetid://85751341301790",
		normal = "rbxassetid://93968396478373",
		roughness = "rbxassetid://98921957191267",
	},
	Ita = {
		nani = "木の板",
		color = "rbxassetid://108493202075773",
		normal = "rbxassetid://89814462034813",
		roughness = "rbxassetid://130161886470081",
	},
	Tsuchi = {
		nani = "土の道",
		color = "rbxassetid://73387381820752",
		normal = "rbxassetid://127740621995594",
		roughness = "rbxassetid://103227734066255",
	},
	Jari = {
		nani = "砂利",
		color = "rbxassetid://115167391768146",
		normal = "rbxassetid://71960529961976",
		roughness = "rbxassetid://81678804949724",
	},
	Ishidatami = {
		nani = "石畳",
		color = "rbxassetid://78416575571544",
		normal = "rbxassetid://130651496781792",
		roughness = "rbxassetid://133521624697172",
	},
	Kusa = {
		nani = "草の地面",
		color = "rbxassetid://75405759167960",
		normal = "rbxassetid://102405115607138",
		roughness = "rbxassetid://111479314651116",
	},
} :: { [string]: Gazo }

-- MaterialVariant の並び。名前はどれも違う（同じ画像を元の材質の違う 2 つに使う石垣は、名前を分ける）
Moyo.LIST = {
	{ name = "Ishigaki", base = "Cobblestone", gazo = "Ishigaki", studsPerTile = 24, pattern = "Regular" },
	{ name = "IshigakiSlate", base = "Slate", gazo = "Ishigaki", studsPerTile = 24, pattern = "Regular" },
	{ name = "Shikkui", base = "Plaster", gazo = "Shikkui", studsPerTile = 24, pattern = "Organic" },
	{ name = "Kawara", base = "Slate", gazo = "Kawara", studsPerTile = 12, pattern = "Regular" },
	{ name = "Ita", base = "WoodPlanks", gazo = "Ita", studsPerTile = 12, pattern = "Regular" },
	{ name = "Tsuchi", base = "Ground", gazo = "Tsuchi", studsPerTile = 24, pattern = "Organic" },
	{ name = "Jari", base = "Pebble", gazo = "Jari", studsPerTile = 16, pattern = "Organic" },
	{ name = "Ishidatami", base = "Cobblestone", gazo = "Ishidatami", studsPerTile = 20, pattern = "Regular" },
	{ name = "Kusa", base = "Grass", gazo = "Kusa", studsPerTile = 32, pattern = "Organic" },
} :: { Moyo }

-- 名前 name の MaterialVariant の行（無ければ nil）
function Moyo.get(name: string): Moyo?
	for _, moyo in Moyo.LIST do
		if moyo.name == name then
			return moyo
		end
	end
	return nil
end

-- 行 moyo の画像の組
function Moyo.gazoOf(moyo: Moyo): Gazo
	return Moyo.GAZO[moyo.gazo]
end

return Moyo
