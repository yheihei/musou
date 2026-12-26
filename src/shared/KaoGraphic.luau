--!strict
-- 顔グラフィックの登録表。キャラクター ID と表情から、Roblox に登録した画像のアセット ID を引く。
-- 会話窓（#34）と戦闘中の台詞（#35）が話者の表情で、出撃前の画面のキャラクターの札が通常の表情で、秘計の発動の墨帯の
-- カットイン（Sumiobi.kaoOf）が操作キャラクターの怒りの表情で引く。Roblox の API は使わない。
--
-- - 顔は NINJAMCP の公式原画1枚にそろえ、表情の差分は出さない（#13 の PM判断 2026-10-30）。公式原画を登録した
--   キャラクターは、どの表情を求められても同じ1枚を返す。呼ぶ側の表情（RemoteSchema.hyojo）と台詞はそのまま残す
-- - 公式原画のアセット ID が 0（Roblox への登録待ち）のキャラクターと、公式原画の無いキャラクターは、旧の生成画像
--   （5表情）を返す（差し替えの保留）
-- - 登録表に無いキャラクターは nil を返す。画面は顔の枠を出さない
-- - 公式原画は assets/faces/<キャラクター ID の小文字>/kao.png、旧の生成画像は同じ場所の <表情の小文字>.png。
--   出典と作り方は assets/faces/prompt.md にある
-- - アセット ID は Studio MCP の upload_image で登録したときに返った値

local Characters = require("./Characters")
local RemoteSchema = require("./RemoteSchema")

export type Hyojo = RemoteSchema.Hyojo

-- 公式原画1枚の顔
export type Genga = {
	-- NINJAMCP のキャラクター ID（"#001" など）
	ninja: string,
	-- Roblox に登録した画像のアセット ID。0 は登録待ちで、旧の生成画像へ落ちる
	assetId: number,
}

local KaoGraphic = {}

-- 画像の1辺の大きさ（ピクセル）
KaoGraphic.SIZE = 512

-- 公式原画（NINJAMCP の get_character の image_url から切り抜いた kao.png）
local genga: { [string]: Genga } = {
	Jin = { ninja = "#001", assetId = 83032462007569 },
	Torika = { ninja = "#012", assetId = 94863058497132 },
	Sekishusai = { ninja = "#038", assetId = 101944848308322 },
	KanaOni = { ninja = "#005", assetId = 130959948282490 },
	Hayate = { ninja = "#014", assetId = 82317754071302 },
	-- カルマの戦況の台詞に先に顔を出す（#25 の PM判断 2026-11-03 15:03）。旧の生成画像は無い
	Karma = { ninja = "#024", assetId = 80644920848839 },
	-- 伊賀1の敵将の残り 2 人（#25。本人の許可で 2026-11-05 に登録）
	Aun = { ninja = "#029", assetId = 102114165498312 },
	Atoza = { ninja = "#013", assetId = 87622696829494 },
	-- 伊賀2 の新しい配置の 7 人（本人の依頼 2026-11-24「ゆい、れい、あんね、しおん、岩爺、咲耶、コハクの顔画像も公式絵からとって
	-- 設定してね」。同じ日に本人の承認で登録した）。七の砦の 2 度目の出会い（…Ato）は、最初の出会いの ID の顔を引く（get）
	KariRei = { ninja = "#019", assetId = 131432017129387 },
	KariYui = { ninja = "#017", assetId = 108713878810790 },
	KariAnne = { ninja = "#009", assetId = 106046011087500 },
	KariShion = { ninja = "#031", assetId = 134432367774380 },
	KariGanzi = { ninja = "#016", assetId = 85996151222303 },
	KariSakuya = { ninja = "#002", assetId = 70975733898983 },
	KariKohaku = { ninja = "#003", assetId = 131036815649335 },
	-- 伊賀3 の甲賀の敵将 5 人（#284 の PM判断 2026-12-05。公式原画の切り抜き。2026-12-05 に upload_image で登録）。
	-- コンガ・イズナは伊賀3 の大手番・二丸番（KariKogaBan2・KariKogaBan4）の人物
	KariOto = { ninja = "#006", assetId = 99780134091312 },
	KariUka = { ninja = "#015", assetId = 90078417691206 },
	KariOen = { ninja = "#036", assetId = 89521731149228 },
	KariKogaBan2 = { ninja = "#030", assetId = 120556447634959 },
	KariKogaBan4 = { ninja = "#037", assetId = 114471687433795 },
	KariMagoichi = { ninja = "#034", assetId = 132331448725889 },
	KariBenten = { ninja = "#023", assetId = 91560830737714 },
	KariNagisa = { ninja = "#008", assetId = 88260867172606 },
	KariIchiya = { ninja = "#025", assetId = 119742687110176 },
	KariKuon = { ninja = "#033", assetId = 77526447137185 },
	KariSeori = { ninja = "#032", assetId = 104217756861241 },
	-- 甲賀1 のゴコウ（#589。2026-12-23 に登録）
	KariGoko = { ninja = "#040", assetId = 71036663674805 },
	-- 甲賀2 のシンラ（#661。2026-12-27 に登録）
	KariShinra = { ninja = "#041", assetId = 106074613620374 },
	-- 操作キャラクターのネム（#598・#626。2026-12-25 に登録）
	Nemu = { ninja = "#026", assetId = 96546930527345 },
	-- 操作キャラクターのシャオラン（#599。2026-12-24 に登録）
	Shaoran = { ninja = "#028", assetId = 107046854331306 },
}

-- 旧の生成画像（Codex で作った5表情。公式原画を登録するまでの代わりと、戻すときのために残す）
local definitions: { [string]: { [Hyojo]: number } } = {
	Jin = {
		Tsujo = 119667347166445,
		Ikari = 70492578027112,
		Odoroki = 136271718831238,
		Yorokobi = 97817610100666,
		Kumon = 112857274841376,
	},
	Torika = {
		Tsujo = 82026969171918,
		Ikari = 118437542947732,
		Odoroki = 119070938502325,
		Yorokobi = 87897845512891,
		Kumon = 115212740890933,
	},
	Sekishusai = {
		Tsujo = 107125516000592,
		Ikari = 100158050095444,
		Odoroki = 107691271205626,
		Yorokobi = 114367648551421,
		Kumon = 100927867442411,
	},
	KanaOni = {
		Tsujo = 81602607214033,
		Ikari = 86227335673744,
		Odoroki = 84442008101799,
		Yorokobi = 81486463291878,
		Kumon = 78794366940724,
	},
	Hayate = {
		Tsujo = 109200682444912,
		Ikari = 110115348955101,
		Odoroki = 76308810832846,
		Yorokobi = 98856510080429,
		Kumon = 74121253873201,
	},
}

-- 会話の立ち絵（#516。#515 の左下の大きな顔）。公式原画を kao.png より広く（肩・胸まで）正方形に切り抜き、原画の地の色を
-- 抜いた透過の PNG（assets/faces/<ID の小文字>/tachie.png。作り方と切り抜きの値は assets/faces/prompt.md）。
-- アセット ID は Studio MCP の upload_image で登録したときに返った値。表に無い人物は nil（呼ぶ側は顔を出さないか kao に落とす）
local tachie: { [string]: number } = {
	-- 伊賀4 の 6 人と咲耶・狐白・令・岩爺（2026-12-11 登録。孫市はキセルを消した版から作った）
	KariMagoichi = 135550470156512,
	KariBenten = 70844068219917,
	KariNagisa = 129949869431407,
	KariIchiya = 105186181988936,
	KariKuon = 79840157158932,
	KariSeori = 71168672496066,
	KariSakuya = 82174162222774,
	KariKohaku = 88946714151111,
	KariRei = 84410278681255,
	KariGanzi = 132719831934944,
	-- 残りの 16 人（伊賀1〜3。同じ日に登録）
	Jin = 124676426687885,
	Torika = 92462153105856,
	Sekishusai = 88910195756520,
	KanaOni = 110583006812751,
	Hayate = 77414980549728,
	Karma = 111715754803424,
	Aun = 103997758768106,
	Atoza = 108839663997911,
	KariYui = 133877840618050,
	KariAnne = 120418465165754,
	KariShion = 118608896976044,
	KariOto = 124812343152369,
	KariUka = 91529177707508,
	KariOen = 134433151789086,
	KariKogaBan2 = 93989860004221,
	KariKogaBan4 = 104257283637594,
	-- 甲賀1 のゴコウ（#615。2026-12-23 に登録）
	KariGoko = 113283821903029,
	-- 甲賀2 のシンラ（#661。2026-12-27 に登録）
	KariShinra = 84480849382537,
	-- 操作キャラクターのネム（#626。2026-12-25 に登録）
	Nemu = 136281506067997,
	-- 操作キャラクターのシャオラン（#599。2026-12-24 に登録）
	Shaoran = 74415377787970,
}

KaoGraphic.genga = genga
KaoGraphic.definitions = definitions
KaoGraphic.tachie = tachie

-- 公式原画（kao.png）の地の色（16 進）。出撃前の画面（#603）の、キャラクターの面と席の地に敷く。操作キャラクターを足したら
-- ここにも足す。無ければ JI_KIHON
local ji: { [string]: string } = {
	Jin = "8c2323",
	KanaOni = "b4602a",
	Sekishusai = "2c7f8f",
	Torika = "673a7c",
	KariOto = "a9822b",
	Nemu = "892c49",
	Shaoran = "693374",
}
local JI_KIHON = "4a4438"

function KaoGraphic.jiOf(characterId: string): string
	return ji[characterId] or ji[Characters.honninOf(characterId)] or JI_KIHON
end

-- 会話の立ち絵（tachie.png）の、目の高さ（両目の瞳の中心の平均。絵の上端を 0、下端を 1 とした割合）。出撃前の画面の
-- キャラの面が、並べた人の目を同じ高さにそろえるのに使う。操作キャラクターを足したらここにも足す。無ければ ME_KIHON
local me: { [string]: number } = {
	Jin = 0.456,
	KanaOni = 0.450,
	Sekishusai = 0.488,
	Torika = 0.430,
	KariOto = 0.539,
	KariUka = 0.485,
	Nemu = 0.373,
	Shaoran = 0.401,
}
local ME_KIHON = 0.45

function KaoGraphic.meOf(characterId: string): number
	return me[characterId] or me[Characters.honninOf(characterId)] or ME_KIHON
end

-- キャラクターの表情の画像のアセット ID。公式原画を登録していれば表情に関わらずその1枚、無ければ旧の生成画像の
-- その表情。どちらも無ければ nil。
-- 同じ人物の別の出会いとして ID を分けた仮の役（Characters.luau の honnin。伊賀2 の新しい配置の七の砦の岩爺・咲耶・狐白）は、
-- 自分の ID に登録が無ければ、最初の出会いの ID の顔を使う（本人の依頼 2026-11-24。同じ人物に顔を 2 つ登録しない）
function KaoGraphic.get(characterId: string, hyojo: Hyojo): number?
	local id = characterId
	if not genga[id] and not definitions[id] then
		id = Characters.honninOf(id)
	end
	local official = genga[id]
	if official and official.assetId > 0 then
		return official.assetId
	end
	local images = definitions[id]
	return if images then images[hyojo] else nil
end

-- ImageLabel.Image に入れる画像の ID。登録表に無ければ nil
function KaoGraphic.imageOf(characterId: string, hyojo: Hyojo): string?
	local id = KaoGraphic.get(characterId, hyojo)
	return if id then `rbxassetid://{id}` else nil
end

-- 会話の立ち絵のアセット ID。七の砦の 2 度目の出会い（…Ato）は、get と同じく最初の出会いの ID の絵を引く。無ければ nil
function KaoGraphic.tachieOf(characterId: string): number?
	local id = tachie[characterId]
	if id then
		return id
	end
	return tachie[Characters.honninOf(characterId)]
end

-- キャラクターの会話に出うる画像の全部（立ち絵と、四角い顔。先読み用）。旧の生成画像の人物は表情ごとの絵を並べる
function KaoGraphic.zenbuOf(characterId: string): { string }
	local result: { string } = {}
	local tachieId = KaoGraphic.tachieOf(characterId)
	if tachieId then
		table.insert(result, `rbxassetid://{tachieId}`)
	end
	for _, hyojo in RemoteSchema.hyojo do
		local image = KaoGraphic.imageOf(characterId, hyojo)
		if image and not table.find(result, image) then
			table.insert(result, image)
		end
	end
	return result
end

-- リポジトリの中の立ち絵の置き場所
function KaoGraphic.tachiePathOf(characterId: string): string
	return `assets/faces/{string.lower(characterId)}/tachie.png`
end

-- リポジトリの中の公式原画の置き場所
function KaoGraphic.gengaPathOf(characterId: string): string
	return `assets/faces/{string.lower(characterId)}/kao.png`
end

-- リポジトリの中の旧の生成画像の置き場所
function KaoGraphic.pathOf(characterId: string, hyojo: Hyojo): string
	return `assets/faces/{string.lower(characterId)}/{string.lower(hyojo)}.png`
end

return KaoGraphic
