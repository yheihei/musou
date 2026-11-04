--!strict
-- キャラクターの定義表。ID は NINJAMCP の英名、奥義の ID は NINJAMCP の忍術の英名、
-- 武器の ID は NINJAMCP の武器の英名（武器のモデルの名前。Buki.luau）を使う。
-- 酉花の DokuShuriken だけは、NINJAMCP の手裏剣を毒の見た目と武器種にした本作の ID（#141 の PM判断 2026-11-01 16:07）。
-- 能力値は Config.luau にキャラクター ID ごとに置く。
-- NPC の上忍と首領は、ステージの人選が決まったら足す。
-- 本作の試験用の NPC（試験用ステージで使い、伊賀第1ステージの仮版も人選の確定まで流用する）は、
-- ID を Shiken で始め、shiken を true にする。武器は下忍と同じ忍者刀（体は軍の下忍の型紙。JoninKarada.luau。#143）。
-- 戦場の上忍と首領の名前（senjoNameOf。#119）は、軍と役目の短い表記を頭に付け、色を見なくても名前だけで所属を言い分けさせる。
-- 表記は実際の軍（配置の部隊の軍とステージの首領の軍）から決め、クランや番号から推し量らない。
-- プレイヤーの名前・操作キャラクターの名札・台詞の話者・出撃前の画面は、表示名（displayName）のまま出す。

local Gun = require("./Gun")

export type ClanId = "Iga" | "Koga" | "Fuma" | "Saika"
export type Bukishu = "Shuriken" | "Katana" | "Doku" | "Zanbato"

export type Character = {
	id: string,
	displayName: string,
	clan: ClanId,
	-- 操作キャラクターかどうか。false は NPC としてだけ登場する
	playable: boolean,
	-- 武器種・武器・奥義は操作キャラクターには必ず持たせる
	bukishu: Bukishu?,
	buki: string?,
	ougi: string?,
	-- 右手に持つ武器のモデル（teBukiOf）。省くと buki。false は何も持たない。手裏剣は手に持つと腕に刺さって見えるので、
	-- 刃はクナイ（2026-10-30 の本人の感想「刃の腕に手裏剣が刺さってる」と #47 の PM判断、#141 の PM判断 2026-11-02 16:12）、
	-- 酉花は何も持たない（同じ PM判断）。武器種・武器・技と、投げた手裏剣の見た目は変わらない
	teBuki: (string | false)?,
	-- 左手に持つ武器のモデル（hidariBukiOf）。省くと持たない
	hidariBuki: string?,
	-- 試験用ステージにだけ出る試験用の NPC か
	shiken: boolean?,
	-- ミニマップで上忍と首領に添える頭文字。省くと表示名の1文字目
	initial: string?,
	-- 試験用の NPC の番号。戦場の名前で「試験の上忍」の代わりに、軍と役目の表記へすぐ続けて書く（「敵将1」）。
	-- 首領に使う試験用の NPC は持たない（表記だけの「敵首領」）
	bango: string?,
}

local Characters = {}

Characters.clanIds = { "Iga", "Koga", "Fuma", "Saika" } :: { ClanId }

-- クランの画面に出す名前
Characters.clanNames = {
	Iga = "伊賀",
	Koga = "甲賀",
	Fuma = "風魔",
	Saika = "雑賀",
} :: { [ClanId]: string }

-- 奥義（忍術）の画面に出す名前。キャラクター定義の ougi の ID で引く
Characters.ougiNames = {
	Katon = "火遁",
	PoisonShuriken = "毒手裏剣",
	MutoDori = "大典太乱舞", -- 公式の刀の名前（NINJAMCP #038）から。周りを半球状に斬り刻む奥義で、公式の忍術の無刀取りは奥義の名前に合わない（本人の 2026-11-03）
	Kinton = "金遁",
} :: { [string]: string }

-- キャラクターを選ぶ前のプレイヤーが使うキャラクター
Characters.DEFAULT_ID = "Jin"

local definitions: { [string]: Character } = {
	Jin = {
		id = "Jin",
		displayName = "刃",
		clan = "Iga",
		playable = true,
		bukishu = "Shuriken",
		buki = "Shuriken",
		ougi = "Katon",
		teBuki = "Kunai",
	},
	Torika = {
		id = "Torika",
		displayName = "酉花",
		clan = "Iga",
		playable = true,
		bukishu = "Doku",
		buki = "DokuShuriken",
		ougi = "PoisonShuriken",
		teBuki = false,
	},
	Sekishusai = {
		id = "Sekishusai",
		displayName = "石舟斎",
		clan = "Iga",
		playable = true,
		bukishu = "Katana",
		buki = "Oodenta",
		ougi = "MutoDori",
	},
	KanaOni = {
		id = "KanaOni",
		displayName = "金鬼",
		clan = "Iga",
		playable = true,
		bukishu = "Zanbato",
		buki = "Gyuto",
		ougi = "Kinton",
	},
	Hayate = {
		id = "Hayate",
		displayName = "ハヤテ",
		clan = "Iga",
		playable = false,
	},
	-- カルマ（NINJAMCP #024 Karma。武器 鎖鎌）。伊賀第1ステージの敵軍の上忍（役は #143 の仮）。公式の絵のとおり左手に鎌、右手に分銅
	-- （#108 の PM判断 2026-11-02 23:00）。体は #143 の候補を取り込んだ型紙（assets/karada/Karma.rbxmx。頭は 0.60 倍、胴 0.78 倍、腕と脚 0.70 倍。採用は未決）
	Karma = {
		id = "Karma",
		displayName = "カルマ",
		clan = "Fuma",
		playable = false,
		buki = "Kama",
		teBuki = "Fundo",
		hidariBuki = "Kama",
	},
	-- アウン（NINJAMCP #029 Aum。武器 棍棒。アトザの弟）。伊賀第1ステージの敵軍の上忍（役は #143 の仮）。体を大きくして叩きつける
	-- 巨人の一撃を持つ（#108。カルマの次の1体）。体は #143 の候補を取り込んだ型紙（assets/karada/Aun.rbxmx。目の高さ 4.0、全高 5.50。
	-- 頭は 0.675 倍、胴と手足は 0.878 倍。採用は未決）
	Aun = {
		id = "Aun",
		displayName = "アウン",
		clan = "Fuma",
		playable = false,
		buki = "Club",
		initial = "ウ",
	},
	-- アトザ（NINJAMCP #013 Atoza。武器 棍棒。アウンの兄）。伊賀第1ステージの敵軍の首領（役は #143 の仮）。体は #143 の候補を取り込んだ
	-- 型紙（assets/karada/Atoza.rbxmx。目の高さ 4.0、全高 5.05。頭は 0.72 倍、胴と手足は 0.85 倍。採用は未決）
	Atoza = {
		id = "Atoza",
		displayName = "アトザ",
		clan = "Fuma",
		playable = false,
		buki = "Club",
		initial = "ト",
	},
	-- 試験用ステージの敵軍の首領と上忍、味方軍の上忍。表示名の1文字目がそろって「試」になるので、ミニマップの頭文字を分ける。
	-- 戦場の名前は「試験の上忍」を番号に縮めて「敵将1」「味方将3」、首領は「敵首領」（仮の名前。人選の確定で替える）
	ShikenShuryo = {
		id = "ShikenShuryo",
		displayName = "試験の首領",
		clan = "Fuma",
		playable = false,
		buki = "Ninjato",
		shiken = true,
		initial = "首",
	},
	ShikenJonin1 = {
		id = "ShikenJonin1",
		displayName = "試験の上忍1",
		clan = "Fuma",
		playable = false,
		buki = "Ninjato",
		shiken = true,
		initial = "一",
		bango = "1",
	},
	ShikenJonin2 = {
		id = "ShikenJonin2",
		displayName = "試験の上忍2",
		clan = "Fuma",
		playable = false,
		buki = "Ninjato",
		shiken = true,
		initial = "二",
		bango = "2",
	},
	ShikenJonin3 = {
		id = "ShikenJonin3",
		displayName = "試験の上忍3",
		clan = "Iga",
		playable = false,
		buki = "Ninjato",
		shiken = true,
		initial = "三",
		bango = "3",
	},
	-- 伊賀1・敗北確認（Stages.luau の Iga1Haiboku。#134）で足す敵軍の上忍。崖下と川上の部隊を率いる
	ShikenJonin4 = {
		id = "ShikenJonin4",
		displayName = "試験の上忍4",
		clan = "Fuma",
		playable = false,
		buki = "Ninjato",
		shiken = true,
		initial = "四",
		bango = "4",
	},
	ShikenJonin5 = {
		id = "ShikenJonin5",
		displayName = "試験の上忍5",
		clan = "Fuma",
		playable = false,
		buki = "Ninjato",
		shiken = true,
		initial = "五",
		bango = "5",
	},
	-- 伊賀1の左に足す味方の上忍（#117 の PM判断 2026-11-04 09:02 の仮配役。固有名と台詞は本人のシナリオ待ち）
	ShikenJonin6 = {
		id = "ShikenJonin6",
		displayName = "試験の上忍6",
		clan = "Iga",
		playable = false,
		buki = "Ninjato",
		shiken = true,
		initial = "六",
		bango = "6",
	},
}

Characters.definitions = definitions

function Characters.get(id: string): Character?
	return definitions[id]
end

-- クランの操作キャラクターを ID の順に返す
function Characters.playableOf(clan: ClanId): { Character }
	local result = {}
	for _, character in definitions do
		if character.playable and character.clan == clan then
			table.insert(result, character)
		end
	end
	table.sort(result, function(a, b)
		return a.id < b.id
	end)
	return result
end

-- ミニマップで上忍と首領に添える頭文字。定義に initial が無ければ表示名の1文字目、定義に無い ID は ID の1文字目
function Characters.initialOf(id: string): string
	local character = definitions[id]
	if character and character.initial then
		return character.initial
	end
	local name = if character then character.displayName else id
	local second = utf8.offset(name, 2)
	return if second then string.sub(name, 1, second - 1) else name
end

-- 戦場の上忍と首領の名前の頭に付ける、軍と役目の短い表記（#119 の PM判断 10/21 19:42）。
-- 首領は役目を残して「首領」、上忍は「将」と書く
Characters.GUN_HYOKI = {
	Mikatagun = { jonin = "味方将", shuryo = "味方首領" },
	Tekigun = { jonin = "敵将", shuryo = "敵首領" },
} :: { [Gun.Gun]: { jonin: string, shuryo: string } }

-- 軍 gun の上忍（shuryo が false）か首領（true）の表記
function Characters.gunHyokiOf(gun: Gun.Gun, shuryo: boolean): string
	local hyoki = Characters.GUN_HYOKI[gun]
	return if shuryo then hyoki.shuryo else hyoki.jonin
end

-- 戦場の上忍と首領の名前（#119）。名札・ミニマップの詳細・交戦の相手・秘計の知らせなど、NPC の名前を出す表示はこれにそろえる。
-- gun は実際の軍、shuryo は首領か。正式な名前は表記の後ろに半角の空白で区切って残す（「味方首領 ハヤテ」）。
-- 試験用の NPC は「試験の上忍」を番号（bango）に縮めて表記にすぐ続け（「敵将1」「味方将3」）、番号の無いものは表記だけ（「敵首領」）。
-- 定義に無い ID は ID を名前にする。表記を足すのはここで1回だけで、出来上がった名前に重ねて足さない
function Characters.senjoNameOf(id: string, gun: Gun.Gun, shuryo: boolean): string
	local hyoki = Characters.gunHyokiOf(gun, shuryo)
	local character = definitions[id]
	if character and character.shiken then
		return hyoki .. (character.bango or "")
	end
	local name = if character then character.displayName else id
	return `{hyoki} {name}`
end

-- キャラクター id が右手に持つ武器のモデルの ID。持たなければ nil
function Characters.teBukiOf(id: string): string?
	local character = Characters.get(id)
	if not character then
		return nil
	end
	if character.teBuki == nil then
		return character.buki
	end
	return character.teBuki or nil
end

-- キャラクター id が左手に持つ武器のモデルの ID。持たなければ nil
function Characters.hidariBukiOf(id: string): string?
	local character = Characters.get(id)
	return if character then character.hidariBuki else nil
end

return Characters
