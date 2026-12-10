--!strict
local BattleStatus = require("./BattleStatus")
local Buki = require("./Buki")
local Characters = require("./Characters")
local Config = require("./Config")
local Gun = require("./Gun")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

test("キャラクターの ID は表のキーと一致し、表示名がある", function()
	for key, character in Characters.definitions do
		expect(character.id).toBe(key)
		expect(#character.displayName > 0).toBe(true)
	end
end)

test("クランは4つのクランのどれか", function()
	for _, character in Characters.definitions do
		expect(table.find(Characters.clanIds, character.clan) ~= nil).toBe(true)
	end
end)

test("操作キャラクターは武器種と武器と奥義を持つ", function()
	for _, character in Characters.definitions do
		if character.playable then
			expect(character.bukishu ~= nil).toBe(true)
			expect(character.buki ~= nil).toBe(true)
			expect(character.ougi ~= nil).toBe(true)
		end
	end
end)

test(
	"刃は右手にクナイ、酉花は何も持たず、どちらも武器と武器種は持つ（#47・#141）",
	function()
		expect(Characters.teBukiOf("Jin")).toBe(Buki.KUNAI)
		expect(Characters.teBukiOf("Torika")).toBe(nil)
		expect(Characters.teBukiOf("Sekishusai")).toBe("Oodenta")
		expect(Characters.teBukiOf("KanaOni")).toBe("Gyuto")
		expect(Characters.teBukiOf("ShikenJonin1")).toBe(Buki.GENIN)
		expect(Characters.teBukiOf("Nobody")).toBe(nil)
		-- 伊賀4 の雑賀の敵将の持ち物（#408）。久遠は何も持たない（両手に鬼火をまとう）
		local IGA4_MOCHIMONO: { [string]: string | false } = {
			KariMagoichi = "Kenju",
			KariBenten = "Bachi",
			KariNagisa = "NagisaMakimono",
			KariKage1 = "NagisaMakimono",
			KariKage2 = "NagisaMakimono",
			KariIchiya = "Fude",
			KariKuon = false,
			KariSeori = "Kizuchi",
		}
		for id, mochimono in IGA4_MOCHIMONO do
			expect(`{id} {tostring(Characters.teBukiOf(id))}`).toBe(`{id} {if mochimono then mochimono else "nil"}`)
			if mochimono then
				expect(Buki.isBuki(mochimono)).toBe(true)
				expect(Buki.mitame[mochimono] ~= nil).toBe(true)
				expect(Buki.boneMountOf(mochimono) ~= nil).toBe(true)
			end
		end
		expect(Characters.hidariBukiOf("KariMagoichi")).toBe("Kenju")
		expect(Characters.hidariBukiOf("KariBenten")).toBe("Shamisen")
		for _, hidari in { "Kenju", "Shamisen" } do
			expect(Buki.boneHidari[hidari] ~= nil).toBe(true)
			expect(Buki.mitame[hidari] ~= nil).toBe(true)
		end
		for id, character in Characters.definitions do
			-- 結は右手に扇子（#208。付いてくる人物の体に付ける）
			expect(character.teBuki == nil).toBe(
				IGA4_MOCHIMONO[id] == nil
					and id ~= "Jin"
					and id ~= "Torika"
					and id ~= "Karma"
					and id ~= "KariYui"
					and id ~= "KariRei"
					and id ~= "KariShion"
					and id ~= "KariAnne"
					and id ~= "KariOto"
					and id ~= "KariUka"
					and id ~= "KariOen"
					and id ~= "KariKogaBan2"
					and id ~= "KariKogaBan4"
			)
		end
		-- 伊賀3 の甲賀の敵将の持ち物（#285）。コンガは拳、イズナは武器なしで、何も持たない
		expect(Characters.teBukiOf("KariOto")).toBe("Makimono")
		expect(Characters.teBukiOf("KariUka")).toBe("Gofu")
		expect(Characters.teBukiOf("KariOen")).toBe("OiIto")
		expect(Characters.teBukiOf("KariKogaBan2")).toBe(nil)
		expect(Characters.teBukiOf("KariKogaBan4")).toBe(nil)
		-- 餡音は右手に団子の串（#207）
		expect(Characters.teBukiOf("KariAnne")).toBe("Dango")
		expect(Characters.hidariBukiOf("KariAnne")).toBe(nil)
		expect(Buki.isBuki("Dango")).toBe(true)
		expect(Characters.teBukiOf("KariYui")).toBe("Sensu")
		expect(Characters.teBukiOf("KariRei")).toBe("Aikuchi")
		expect(Buki.isBuki("Aikuchi")).toBe(true)
		-- 紫苑は両手に鉤爪（#209）
		expect(Characters.teBukiOf("KariShion")).toBe("Kagizume")
		expect(Characters.hidariBukiOf("KariShion")).toBe("Kagizume")
		expect(Buki.boneHidari.Kagizume ~= nil).toBe(true)
		expect(Buki.isBuki("Sensu")).toBe(true)
		expect((Characters.get("Torika") :: Characters.Character).buki).toBe("DokuShuriken")
		expect((Characters.get("Torika") :: Characters.Character).bukishu).toBe("Doku")
		local jin = Characters.get("Jin")
		expect(jin and jin.buki).toBe("Shuriken")
		expect(jin and jin.bukishu).toBe("Shuriken")
	end
)

test("武器はモデルのある武器で、武器種はキャラクターの武器種と同じ", function()
	for _, character in Characters.definitions do
		local buki = character.buki
		if buki then
			expect(Buki.isBuki(buki)).toBe(true)
			expect(Buki.bukishuOf[buki]).toBe(character.bukishu)
		end
	end
end)

test("試験の上忍と首領は下忍と同じ武器を持ち、武器種は持たない（#143）", function()
	local count = 0
	for _, character in Characters.definitions do
		if character.shiken then
			count += 1
			expect(character.buki).toBe(Buki.GENIN)
			expect(character.bukishu).toBe(nil)
		end
	end
	expect(count > 0).toBe(true)
end)

test(
	"M1 の4人の武器は刃が手裏剣、酉花が毒の手裏剣、石舟斎が大典太、金鬼が牛刀",
	function()
		local bukiOf = {}
		for _, id in { "Jin", "Torika", "Sekishusai", "KanaOni" } do
			bukiOf[id] = (Characters.get(id) :: Characters.Character).buki
		end
		expect(bukiOf).toEqual({ Jin = "Shuriken", Torika = "DokuShuriken", Sekishusai = "Oodenta", KanaOni = "Gyuto" })
	end
)

test("金鬼は牛刀のまま、武器種は斬馬刀、石舟斎は刀のまま（#141）", function()
	local kanaOni = Characters.get("KanaOni") :: Characters.Character
	expect(kanaOni.buki).toBe("Gyuto")
	expect(kanaOni.bukishu).toBe("Zanbato")
	expect((Characters.get("Sekishusai") :: Characters.Character).bukishu).toBe("Katana")
	expect(Buki.names.Gyuto).toBe("牛刀")
	expect((Config.Bukishu :: any).Zanbato ~= nil).toBe(true)
end)

test("M1 の操作キャラクター4人は伊賀に属する", function()
	for _, id in { "Jin", "Torika", "Sekishusai", "KanaOni" } do
		local character = Characters.get(id)
		expect(character ~= nil).toBe(true)
		expect((character :: Characters.Character).clan).toBe("Iga")
		expect((character :: Characters.Character).playable).toBe(true)
	end
end)

test("選ぶ前のプレイヤーが使うキャラクターは操作キャラクター", function()
	local character = Characters.get(Characters.DEFAULT_ID)
	expect(character ~= nil).toBe(true)
	expect((character :: Characters.Character).playable).toBe(true)
end)

test("クランの操作キャラクターを ID の順に引ける", function()
	local ids = {}
	for _, character in Characters.playableOf("Iga") do
		table.insert(ids, character.id)
	end
	expect(ids).toEqual({ "Jin", "KanaOni", "Sekishusai", "Torika" })
	expect(Characters.playableOf("Koga")).toEqual({})
end)

test("奥義の技は、キャラクター定義の奥義の ID で置く", function()
	local ougiIds: { [string]: boolean } = {}
	for _, character in Characters.definitions do
		if character.ougi then
			ougiIds[character.ougi] = true
		end
	end
	for id in Config.Ougi.Timelines do
		expect(ougiIds[id]).toBe(true)
	end
	expect(Config.Ougi.Timelines[(Characters.get("Jin") :: Characters.Character).ougi :: string] ~= nil).toBe(true)
end)

test("4つのクランに画面に出す名前がある", function()
	for _, clan in Characters.clanIds do
		expect(#(Characters.clanNames[clan] or "") > 0).toBe(true)
	end
end)

test("操作キャラクターの武器と奥義には画面に出す名前がある", function()
	for _, character in Characters.definitions do
		if character.playable then
			expect(#(Buki.names[character.buki :: string] or "") > 0).toBe(true)
			expect(#(Characters.ougiNames[character.ougi :: string] or "") > 0).toBe(true)
		end
	end
	expect(Buki.names.Oodenta).toBe("大典太")
	expect(Characters.ougiNames.MutoDori).toBe("大典太乱舞")
end)

test("ミニマップの頭文字は、定義の頭文字か表示名の1文字目", function()
	expect(Characters.initialOf("Hayate")).toBe("ハ")
	expect(Characters.initialOf("Jin")).toBe("刃")
	expect(Characters.initialOf("ShikenJonin1")).toBe("一")
	expect(Characters.initialOf("ShikenShuryo")).toBe("首")
	expect(Characters.initialOf("Nobody")).toBe("N")
end)

-- 戦場の上忍と首領の名前（#119）。上忍は名前だけ（PM判断 2026-11-04 12:27。軍は色で分かる）、首領は軍と役目の短い表記を頭に付ける
local HYOKI_LIST = { "味方将", "味方首領", "敵将", "敵首領" }

-- text の中に word がいくつあるか
local function countOf(text: string, word: string): number
	local count, from = 0, 1
	while true do
		local first, last = string.find(text, word, from, true)
		if not first then
			return count
		end
		count += 1
		from = (last :: number) + 1
	end
end

test(
	"戦場の名前は、上忍は「カルマ」、試験の上忍は「上忍1」「上忍3」、首領は役目を残して「敵首領」「味方首領 ハヤテ」",
	function()
		expect(Characters.senjoNameOf("Karma", "Tekigun", false)).toBe("カルマ")
		expect(Characters.senjoNameOf("Aun", "Tekigun", false)).toBe("アウン")
		expect(Characters.senjoNameOf("ShikenJonin1", "Tekigun", false)).toBe("上忍1")
		expect(Characters.senjoNameOf("ShikenJonin2", "Tekigun", false)).toBe("上忍2")
		expect(Characters.senjoNameOf("ShikenJonin3", "Mikatagun", false)).toBe("上忍3")
		expect(Characters.senjoNameOf("ShikenJonin4", "Tekigun", false)).toBe("上忍4")
		expect(Characters.senjoNameOf("ShikenJonin5", "Tekigun", false)).toBe("上忍5")
		expect(Characters.senjoNameOf("ShikenJonin6", "Mikatagun", false)).toBe("上忍6")
		expect(Characters.senjoNameOf("ShikenShuryo", "Tekigun", true)).toBe("敵首領")
		expect(Characters.senjoNameOf("Hayate", "Mikatagun", true)).toBe("味方首領 ハヤテ")
		-- 正式な名前の上忍は軍で変わらない。定義に無い ID は ID を名前にする
		expect(Characters.senjoNameOf("Hayate", "Mikatagun", false)).toBe("ハヤテ")
		expect(Characters.senjoNameOf("Hayate", "Tekigun", false)).toBe("ハヤテ")
		expect(Characters.senjoNameOf("Nobody", "Tekigun", false)).toBe("Nobody")
		expect(Characters.senjoNameOf("Nobody", "Tekigun", true)).toBe("敵首領 Nobody")
		-- 表示名（台詞の話者・出撃前の画面・プレイヤーの名札）は変えない
		expect((Characters.get("ShikenJonin1") :: Characters.Character).displayName).toBe("試験の上忍1")
		expect((Characters.get("Hayate") :: Characters.Character).displayName).toBe("ハヤテ")
	end
)

test("首領の表記は実際の軍で決め、クランや番号から推し量らない", function()
	-- 伊賀の上忍3を敵軍に、風魔の上忍1と首領を味方軍に置いても、上忍の名前は同じで、首領は置いた軍の表記になる
	expect(Characters.senjoNameOf("ShikenJonin3", "Tekigun", false)).toBe("上忍3")
	expect(Characters.senjoNameOf("ShikenJonin1", "Mikatagun", false)).toBe("上忍1")
	expect(Characters.senjoNameOf("ShikenShuryo", "Mikatagun", true)).toBe("味方首領")
	expect(Characters.senjoNameOf("Hayate", "Tekigun", true)).toBe("敵首領 ハヤテ")
	expect(Characters.SHURYO_HYOKI.Mikatagun).toBe("味方首領")
	expect(Characters.SHURYO_HYOKI.Tekigun).toBe("敵首領")
end)

test(
	"全キャラクター×両軍×上忍と首領で、名前は1行で欠けず、上忍は軍の語なし、首領は表記を頭に1回だけ付け、試験の上忍の表示名を出さない",
	function()
		for id, character in Characters.definitions do
			for _, gun in Gun.list do
				for _, shuryo in { false, true } do
					local name = Characters.senjoNameOf(id, gun, shuryo)
					local hyoki: string? = if shuryo then Characters.SHURYO_HYOKI[gun] else nil
					local label = `{id}（{gun}、{if shuryo then "首領" else "上忍"}）の「{name}」`
					-- 空欄や裸の数字にしない
					if name == "" or tonumber(name) then
						error(`{label}が名前になっていない`)
					end
					if hyoki and string.sub(name, 1, #hyoki) ~= hyoki then
						error(`{label}が表記「{hyoki}」で始まらない`)
					end
					-- 表記は首領の頭の1つだけ（「敵将」「味方将」を付けない。「味方首領 味方首領」のように重ねない）
					for _, other in HYOKI_LIST do
						local count = countOf(name, other)
						if count ~= (if other == hyoki then 1 else 0) then
							error(`{label}に「{other}」が {count} 回ある`)
						end
					end
					if string.find(name, "\n", 1, true) then
						error(`{label}が1行でない`)
					end
					if character.shiken then
						expect(name).toBe((hyoki or "上忍") .. (character.bango or ""))
						if string.find(name, "試験", 1, true) then
							error(`{label}に「試験」が残る`)
						end
					elseif hyoki then
						expect(name).toBe(`{hyoki} {character.displayName}`)
					else
						expect(name).toBe(character.displayName)
					end
				end
			end
		end
	end
)

test("試験用の NPC の上忍は番号を持ち、番号と頭文字は重ならない", function()
	local bangoOf: { [string]: string } = {}
	for id, character in Characters.definitions do
		local bango = character.bango
		if character.shiken and string.find(id, "^ShikenJonin") then
			expect(bango ~= nil).toBe(true)
		end
		if bango then
			expect(character.shiken).toBe(true)
			expect(bangoOf[bango]).toBe(nil)
			bangoOf[bango] = id
		end
	end
	expect(bangoOf).toEqual({
		["1"] = "ShikenJonin1",
		["2"] = "ShikenJonin2",
		["3"] = "ShikenJonin3",
		["4"] = "ShikenJonin4",
		["5"] = "ShikenJonin5",
		["6"] = "ShikenJonin6",
		-- 加勢の上忍（#134）は試験の上忍の番号を続ける
		["7"] = "KaseiJonin1",
		["8"] = "KaseiJonin2",
		["9"] = "KaseiJonin3",
	})
end)

test(
	"全キャラクター×両軍×上忍と首領の名前が、ワールドの名札（幅 160、文字 18）に縮めずに入る",
	function()
		-- Appearance.luau の名札の幅と文字の大きさ（attachNameTag の tag.Size と label.TextSize）
		local NAFUDA_WIDTH = 160
		local NAFUDA_TEXT_SIZE = 18
		local source = testkit.readFile("src/shared/Appearance.luau") :: string
		expect(source ~= nil).toBe(true)
		for _, line in { "tag.Size = UDim2.fromOffset(160, 28)", "label.TextSize = 18" } do
			if not string.find(source, line, 1, true) then
				error(
					`Appearance.luau に「{line}」が無い（名札の大きさを変えたらこの検査も直す）`
				)
			end
		end
		for id in Characters.definitions do
			for _, gun in Gun.list do
				for _, shuryo in { false, true } do
					local name = Characters.senjoNameOf(id, gun, shuryo)
					local width = BattleStatus.textWidth(name, NAFUDA_TEXT_SIZE)
					if width > NAFUDA_WIDTH then
						error(`「{name}」（{width} ピクセル）が名札の幅 {NAFUDA_WIDTH} に入らない`)
					end
				end
			end
		end
	end
)

test(
	"仮の役（kari。#159）は NPC で、試験用の NPC とは別。戦場の名前は表示名のまま出し、「仮」の字は出さない（#195）",
	function()
		local count = 0
		for id, character in Characters.definitions do
			if character.kari then
				count += 1
				expect(character.playable).toBe(false)
				expect(character.shiken).toBe(nil)
				expect(string.sub(id, 1, 4)).toBe("Kari")
				expect(string.find(character.displayName, "仮", 1, true)).toBe(nil)
				expect(Characters.senjoNameOf(id, "Tekigun", false)).toBe(character.displayName)
			end
		end
		-- 十一の砦の罠の岩爺 3 人（KariGanziGen1〜3。2026-11-27）で 15 から 18。無限の追手の名の無い上忍の枠 2 人
		-- （KariMugen1・2。#212）で 20。伊賀3 の甲賀軍の仮の役 7 人（岩爺・咲耶の別の出会いと、於兎・宇迦・門の前の将 3 人。
		-- #159 の PM判断 2026-12-03）で 27。6 段の衝車を壊しに来る二丸番（#245）で 28。4 段の倒せない強敵（狐白の体。#249）で 29
		-- 罠を掛け直すおえん（#270）で 30。窮地の伏兵の頭 2 人（KariKakomi1・2。#339）で 32。奥曲輪の大伏兵の頭 3 人
		-- （KariKakomi3〜5。#343）で 35。伊賀4 の 17 人（連合軍の岩爺・咲耶と雑賀の副将の狐白の別の出会い、雑賀の敵将 6 人、
		-- 鉄砲頭 8 人。#399）で 52。伊賀4 の祭壇の灯を壊しに来る隊の将 5 人（伏せ鉄砲・尾根の別働・イチヤが呼ぶ鉄砲隊の頭と
		-- 凪紗の影分身 2 人。#405）で 57。伊賀4 の罠の窮地の伏兵の頭 5 人（伏せ鉄砲の鉄砲頭 2 人と久遠の伏兵の頭 3 人。#407）で 62。
		-- 伊賀4 の 9 段の裏切りで絵巻蔵に現れる狐白の別の出会い（#415）で 63
		expect(count).toBe(63)
		expect(Characters.senjoNameOf("KariGanzi", "Tekigun", true)).toBe("敵首領 岩爺")
	end
)

test(
	"別の出会いとして ID を分けた仮の役は、最初の出会いと同じ表示名で、honninOf が最初の出会いの ID を返す（#195）",
	function()
		local count = 0
		for id, character in Characters.definitions do
			expect(string.find(character.displayName, "仮", 1, true)).toBe(nil)
			if character.honnin then
				count += 1
				local moto = Characters.get(character.honnin) :: Characters.Character
				expect(moto.honnin).toBe(nil)
				expect(character.displayName).toBe(moto.displayName)
				expect(Characters.honninOf(id)).toBe(character.honnin)
				-- ミニマップの頭文字は出会いで分ける
				expect(Characters.initialOf(id) == Characters.initialOf(character.honnin)).toBe(false)
			else
				expect(Characters.honninOf(id)).toBe(id)
			end
		end
		-- 七の砦の 3 人と、十一の砦の罠の岩爺 3 人（幻術。2026-11-27）と、伊賀3 の甲賀の城の岩爺・咲耶（#159）と、伊賀3 の
		-- 4 段の倒せない強敵（狐白の体。#249）と、伊賀4 の連合軍の岩爺・咲耶（#362）と雑賀の副将の狐白（#399）と、9 段の
		-- 裏切りで絵巻蔵に現れる狐白（#415）
		expect(count).toBe(13)
		expect(Characters.honninOf("KariGanziRen")).toBe("KariGanzi")
		expect(Characters.honninOf("KariSakuyaRen")).toBe("KariSakuya")
		expect(Characters.honninOf("KariKohakuSai")).toBe("KariKohaku")
		expect(Characters.honninOf("KariKohakuJo")).toBe("KariKohaku")
		expect(Characters.honninOf("KariGanziJo")).toBe("KariGanzi")
		expect(Characters.honninOf("KariSakuyaJo")).toBe("KariSakuya")
		for index = 1, 3 do
			expect(Characters.honninOf(`KariGanziGen{index}`)).toBe("KariGanzi")
		end
		expect(Characters.honninOf("Inai")).toBe("Inai")
	end
)
