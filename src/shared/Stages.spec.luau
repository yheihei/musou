--!strict
local Characters = require("./Characters")
local Stages = require("./Stages")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

test(
	"開始のイベントシーンだけを開始のシーンと判定する（シーンの後にカメラを体の後ろへ戻す。#117）",
	function()
		expect(Stages.isStartScene("Iga1Start")).toBe(true)
		for _, sceneId in { "Iga1Victory", "Iga1Defeat", "NaiScene" } do
			expect(Stages.isStartScene(sceneId)).toBe(false)
		end
	end
)

test("ステージの ID は表のキーと一致する", function()
	for key, stage in Stages.definitions do
		expect(stage.id).toBe(key)
	end
end)

test("次のステージは実在し、同じクランの次の順番になっている", function()
	for _, stage in Stages.definitions do
		if stage.next then
			local nextStage = Stages.get(stage.next)
			expect(nextStage ~= nil).toBe(true)
			local found = nextStage :: Stages.Stage
			expect(found.clan).toBe(stage.clan)
			expect(found.order).toBe(stage.order + 1)
		end
	end
end)

test("ストーリーの順番は1から欠けず、最後のステージだけが次を持たない", function()
	for _, clan in Characters.clanIds do
		local orders = {}
		for _, stage in Stages.definitions do
			if stage.clan == clan and not stage.shiken then
				expect(orders[stage.order]).toBe(nil)
				orders[stage.order] = stage
			end
		end
		local count = 0
		for _ in orders do
			count += 1
		end
		for order = 1, count do
			local stage = orders[order]
			expect(stage ~= nil).toBe(true)
			expect(stage.next == nil).toBe(order == count)
		end
	end
end)

test("首領と NPC のキャラクター ID は実在し、操作キャラクターではない", function()
	for _, stage in Stages.definitions do
		local ids = table.clone(stage.npcs)
		if stage.shuryo.mikatagun then
			table.insert(ids, stage.shuryo.mikatagun)
		end
		if stage.shuryo.tekigun then
			table.insert(ids, stage.shuryo.tekigun)
		end
		for _, id in ids do
			local character = Characters.get(id)
			expect(character ~= nil).toBe(true)
			expect((character :: Characters.Character).playable).toBe(false)
		end
	end
end)

test("首領はそれぞれの軍のクランに属する", function()
	for _, stage in Stages.definitions do
		local mikatagun = stage.shuryo.mikatagun and Characters.get(stage.shuryo.mikatagun)
		if mikatagun then
			expect(mikatagun.clan).toBe(stage.clan)
		end
		local tekigun = stage.shuryo.tekigun and Characters.get(stage.shuryo.tekigun)
		if tekigun then
			expect(tekigun.clan).toBe(stage.tekigun)
		end
	end
end)

test("敵軍はストーリーのクランと別で、区画名がある", function()
	for _, stage in Stages.definitions do
		expect(stage.tekigun ~= stage.clan).toBe(true)
		expect(#stage.kukaku > 0).toBe(true)
	end
end)

test("M1 の伊賀第1ステージは敵軍が風魔、味方軍の首領がハヤテ", function()
	local iga1 = Stages.get("Iga1") :: Stages.Stage
	expect(iga1.clan).toBe("Iga")
	expect(iga1.tekigun).toBe("Fuma")
	expect(iga1.shuryo.mikatagun).toBe("Hayate")
end)

test("軍のクランは、味方軍がストーリーのクラン、敵軍が敵軍のクラン", function()
	for _, id in { "Iga1", "Test" } do
		local stage = Stages.get(id) :: Stages.Stage
		expect(Stages.clanOf(stage, "Mikatagun")).toBe("Iga")
		expect(Stages.clanOf(stage, "Tekigun")).toBe("Fuma")
	end
end)

test("最初のステージと次のステージを引ける", function()
	local first = Stages.firstOf("Iga")
	expect(first and first.id).toBe("Iga1")
	expect(Stages.firstOf("Koga")).toBe(nil)
	local tsugi = Stages.nextOf("Iga1")
	expect(tsugi and tsugi.id).toBe("Iga2Shin")
	-- 伊賀2 の次は伊賀3（#319）、伊賀3 の次は伊賀4（#458）。伊賀4 がストーリーの最後
	local sono = Stages.nextOf("Iga2Shin")
	expect(sono and sono.id).toBe("Iga3")
	local yon = Stages.nextOf("Iga3")
	expect(yon and yon.id).toBe("Iga4")
	expect(Stages.nextOf("Iga4")).toBe(nil)
	expect(Stages.nextOf("NoSuchStage")).toBe(nil)
end)

test(
	"ストーリーの順番は 1 から続きの番号で、次のステージは順番が 1 つ後の同じストーリーのステージ（#319）",
	function()
		for _, clan in Characters.clanIds do
			local story = Stages.storyOf(clan)
			for index, stage in story do
				expect(stage.order).toBe(index)
				local tsugi = story[index + 1]
				expect(stage.next).toBe(if tsugi then tsugi.id else nil)
			end
		end
		-- 次に書けるのはストーリーのステージだけ（試験用ステージと内部の試験用ステージは次にならない）
		for _, stage in Stages.definitions do
			local tsugi = if stage.next then Stages.get(stage.next) else nil
			if stage.next then
				expect(tsugi ~= nil).toBe(true)
			end
			if tsugi then
				expect(tsugi.shiken).toBe(nil)
				expect(tsugi.naibu).toBe(nil)
				expect(tsugi.archived).toBe(nil)
				expect(tsugi.clan).toBe(stage.clan)
			end
		end
	end
)

test("試験用ステージはストーリーに属さず、順番は 0 で次を持たない", function()
	local count = 0
	for _, stage in Stages.definitions do
		if stage.shiken then
			count += 1
			expect(stage.order).toBe(0)
			expect(stage.next).toBe(nil)
		else
			expect(stage.order >= 1).toBe(true)
		end
	end
	expect(count > 0).toBe(true)
end)

test("ストーリーのステージを順番に引け、試験用ステージは入らない", function()
	local ids = {}
	for _, stage in Stages.storyOf("Iga") do
		table.insert(ids, stage.id)
	end
	-- 伊賀3 は 2026-12-05 から本編の 3 番目（#319）、伊賀4 は 2026-12-09 から 4 番目（#458。どちらも前は試験用ステージ）
	expect(ids).toEqual({ "Iga1", "Iga2Shin", "Iga3", "Iga4" })
	expect(Stages.storyOf("Koga")).toEqual({})
	local first = Stages.firstOf("Iga")
	expect(first and first.id).toBe("Iga1")
end)

test("ステージには選択画面に出す名前がある", function()
	for _, stage in Stages.definitions do
		expect(#stage.displayName > 0).toBe(true)
	end
end)

test("開発確認用の欄は Studio では出し、本番では出さない（#185）", function()
	expect(Stages.SHIKEN_HONBAN).toBe(false)
	expect(Stages.shikenEntryOf(true)).toBe(true)
	expect(Stages.shikenEntryOf(false)).toBe(false)
	-- 決め直す前（Lune のテスト）は出す
	expect(Stages.SHIKEN_ENTRY).toBe(true)
end)

test(
	"出撃前の画面に送って見せるステージは、伊賀1〜伊賀4・試験用の順。本番は伊賀1〜伊賀4 だけ（#319・#458）",
	function()
		local function idsOf(clan: any): { string }
			local ids = {}
			for _, stage in Stages.sentakuOf(clan) do
				table.insert(ids, stage.id)
			end
			return ids
		end
		-- 伊賀3（#159）は本編の 3 番目（#319）、伊賀4 は 4 番目（#458）。試験用ステージはその後ろ（ID の順）
		expect(idsOf("Iga")).toEqual({ "Iga1", "Iga2Shin", "Iga3", "Iga4", "Test" })
		expect(idsOf("Koga")).toEqual({})
		-- 絵と題と出撃先を同じ定義から引く
		local iga1, iga2, iga3 = Stages.get("Iga1"), Stages.get("Iga2Shin"), Stages.get("Iga3")
		expect(iga1 and iga1.eyecatch).toBe("Invasion")
		expect(iga1 and iga1.displayName).toBe("風魔襲来")
		expect(iga2 and iga2.eyecatch).toBe("BurningCastle")
		expect(iga2 and iga2.displayName).toBe("伊賀の城 炎上")
		expect(iga3 and iga3.eyecatch).toBe("Siege")
		expect(iga3 and iga3.displayName).toBe("甲賀の城 総攻め")
		-- 札の上の行は順番から作る（「第3ステージ」。ZenmenStage.luau）。試験用ステージの行にはならない
		expect(iga3 and iga3.order).toBe(3)
		expect(iga3 and iga3.shiken).toBe(nil)
		local moto = Stages.SHIKEN_ENTRY
		Stages.SHIKEN_ENTRY = false
		local honban = idsOf("Iga")
		Stages.SHIKEN_ENTRY = moto
		expect(honban).toEqual({ "Iga1", "Iga2Shin", "Iga3", "Iga4" })
	end
)

test("クランの試験用ステージを引け、ストーリーのステージは入らない", function()
	for _, clan in Characters.clanIds do
		for _, stage in Stages.shikenOf(clan) do
			expect(stage.clan).toBe(clan)
			expect(stage.shiken).toBe(true)
		end
	end
	local iga = {}
	for _, stage in Stages.shikenOf("Iga") do
		table.insert(iga, stage.id)
	end
	expect(table.find(iga, "Test") ~= nil).toBe(true)
end)

test(
	"伊賀1・敗北確認は伊賀第1ステージと同じ区画で試験の首領の試験用ステージで、開発確認用の欄にもストーリーにも入らない（#117）",
	function()
		local iga1 = Stages.get("Iga1") :: Stages.Stage
		local haiboku = Stages.get("Iga1Haiboku") :: Stages.Stage
		expect(haiboku.shiken).toBe(true)
		expect(haiboku.displayName).toBe("伊賀1・敗北確認（敵上忍4）")
		expect(haiboku.clan).toBe(iga1.clan)
		expect(haiboku.tekigun).toBe(iga1.tekigun)
		expect(haiboku.kukaku).toBe(iga1.kukaku)
		-- 敵軍の首領だけ試験の首領のまま（伊賀第1ステージはアトザ。#108）
		expect(haiboku.shuryo).toEqual({ mikatagun = (iga1.shuryo :: any).mikatagun, tekigun = "ShikenShuryo" })
		expect(haiboku.kyotenBan).toBe(true)
		-- 敗北確認は敵の顔ぶれが違うので、本人の台本のイベントシーンは流さない（#184）
		expect(haiboku.eventScenes).toEqual({})
		-- 戦況の台詞は伊賀第1ステージの表を引く
		expect(haiboku.senkyoSerifu).toBe("Iga1")
		expect(iga1.senkyoSerifu).toBe(nil)
		-- NPC は伊賀第1ステージの NPC（カルマの枠は試験の上忍2のまま）から左に足した味方の上忍を除き、足した敵軍の上忍を加えたもの
		for _, id in iga1.npcs do
			if id ~= "ShikenJonin6" then
				local kawari = if id == "Karma" then "ShikenJonin2" elseif id == "Aun" then "ShikenJonin1" else id
				expect(table.find(haiboku.npcs, kawari) ~= nil).toBe(true)
			end
		end
		expect(#haiboku.npcs).toBe(5)
		expect(table.find(haiboku.npcs, "ShikenJonin4") ~= nil).toBe(true)
		expect(table.find(haiboku.npcs, "ShikenJonin5") ~= nil).toBe(true)
		local shiken = {}
		for _, stage in Stages.shikenOf("Iga") do
			table.insert(shiken, stage.id)
		end
		expect(shiken).toEqual({ "Test" })
		-- 内部の試験用ステージ。定義は窓口の出撃のために残す
		expect(haiboku.naibu).toBe(true)
		expect((Stages.get("Iga1Gundan") :: Stages.Stage).naibu).toBe(true)
		expect(Stages.isAvailable("Iga2Shin")).toBe(true)
		-- 記録用の定義（archived）は今は無いので、見本を置いている間だけ確かめる。引けるが、出撃にも開発確認用の欄にも使わない
		local kiroku = table.clone(Stages.get("Test") :: Stages.Stage)
		kiroku.id = "Kiroku"
		kiroku.archived = true
		(Stages.definitions :: any).Kiroku = kiroku
		local available = Stages.isAvailable("Kiroku")
		local hikeru = Stages.get("Kiroku") ~= nil
		local narabi = {}
		for _, stage in Stages.shikenOf("Iga") do
			table.insert(narabi, stage.id)
		end
		(Stages.definitions :: any).Kiroku = nil
		expect(available).toBe(false)
		expect(hikeru).toBe(true)
		expect(narabi).toEqual({ "Test" })
		expect(Stages.isAvailable("Kiroku")).toBe(false)
		expect((Stages.get("Iga1") :: Stages.Stage).eyecatch).toBe("Invasion")
		expect((Stages.get("Iga2Shin") :: Stages.Stage).eyecatch).toBe("BurningCastle")
		expect((Stages.get("Iga3") :: Stages.Stage).eyecatch).toBe("Siege")
		for _, id in { "Iga1", "Iga2Shin", "Iga3", "Iga4", "Test" } do
			expect((Stages.get(id) :: Stages.Stage).naibu).toBe(nil)
		end
		for _, stage in Stages.storyOf("Iga") do
			expect(stage.id == "Iga1" or stage.id == "Iga2Shin" or stage.id == "Iga3" or stage.id == "Iga4").toBe(true)
		end
	end
)

test("ステージに出る首領と NPC のミニマップの頭文字は重ならない", function()
	for _, stage in Stages.definitions do
		local ids = table.clone(stage.npcs)
		if stage.shuryo.mikatagun then
			table.insert(ids, stage.shuryo.mikatagun)
		end
		if stage.shuryo.tekigun then
			table.insert(ids, stage.shuryo.tekigun)
		end
		local seen: { [string]: string } = {}
		for _, id in ids do
			local initial = Characters.initialOf(id)
			expect(seen[initial]).toBe(nil)
			seen[initial] = id
		end
	end
end)

test(
	"伊賀1・軍団の帳簿は伊賀第1ステージと同じ区画・首領・NPC の試験用ステージで、軍団の帳簿の使い方も伊賀1と同じ",
	function()
		local iga1 = Stages.get("Iga1") :: Stages.Stage
		local gundan = Stages.get("Iga1Gundan") :: Stages.Stage
		expect(gundan.shiken).toBe(true)
		expect(gundan.order).toBe(0)
		expect(gundan.clan).toBe(iga1.clan)
		expect(gundan.tekigun).toBe(iga1.tekigun)
		expect(gundan.kukaku).toBe(iga1.kukaku)
		expect(gundan.shuryo).toEqual(iga1.shuryo)
		expect(gundan.npcs).toEqual(iga1.npcs)
		expect(gundan.kyotenBan).toBe(true)
		expect(gundan.senkyoSerifu).toBe("Iga1")
		expect(gundan.gundan).toBe(iga1.gundan)
	end
)

test(
	"軍団の帳簿は全ステージの共通の仕様で、今のステージ（Iga1・Iga1Haiboku・Iga1Gundan・Test）はどれも帳簿を使う",
	function()
		for id, stage in Stages.definitions do
			if stage.gundan ~= true then
				error(
					`{id} が軍団の帳簿を使わない（2026-10-21 20:14 の PM判断で全ステージの共通の仕様）`
				)
			end
		end
		for _, id in { "Iga1", "Iga1Gundan", "Iga1Haiboku", "Test" } do
			expect((Stages.get(id) :: Stages.Stage).gundan).toBe(true)
		end
	end
)

test(
	"プレイヤーに兵站切断を掛けないのは、伊賀2 の新しい配置だけ（#159。ステージが無ければ掛ける）",
	function()
		for id, stage in Stages.definitions do
			expect(Stages.playerSetsudanNashiKa(id)).toBe(id == "Iga2Shin")
			expect(stage.playerSetsudanNashi == true).toBe(id == "Iga2Shin")
		end
		expect(Stages.playerSetsudanNashiKa(nil)).toBe(false)
		expect(Stages.playerSetsudanNashiKa("Nowhere")).toBe(false)
	end
)

test(
	"本番の体をステージ単位で着せるのは伊賀2 の新しい配置と伊賀3 の骨組みだけで、伊賀2 は仮の役 13 人に取り込み済みの型紙 7 体を着せる（#193）",
	function()
		for id, stage in Stages.definitions do
			-- 伊賀4 の骨組み（#362）も同じ型紙を着せる（Iga4.spec.luau）
			if id ~= "Iga2Shin" and id ~= "Iga3" and id ~= "Iga4" then
				expect(stage.karada).toBe(nil)
				expect(Stages.karadaOf(id)).toEqual({})
			end
		end
		-- 伊賀3 の骨組み（#159）は、伊賀2 と同じ人物に同じ型紙を着せる（甲賀の城の岩爺・咲耶と、味方の部隊の将の 4 人）。
		-- 於兎・宇迦・おえんは伊賀3 で初めて出る人物で、自分の ID の型紙を着せる（#250）
		local iga2, iga3 = Stages.karadaOf("Iga2Shin"), Stages.karadaOf("Iga3")
		expect(iga3).toEqual({
			KariGanziJo = "Ganzi",
			KariSakuyaJo = "Sakuya",
			KariKohakuJo = "Kohaku",
			KariRei = "Rei",
			KariYui = "Yui",
			KariAnne = "Anne",
			KariShion = "Shion",
			KariOto = "KariOto",
			KariUka = "KariUka",
			KariOen = "KariOen",
			KariKogaBan2 = "Konga",
			KariKogaBan4 = "Izuna",
			KariKakomi2 = "KitsuneBi",
		})
		-- コンガとイズナは、役で呼ぶ仮の将に人物の型紙を着せる（#250。コンガの門は仮の割り当て）
		local ATARASHII = { Konga = true, Izuna = true }
		-- 狐火頭は、率いる部隊の兵の体（Haichi.luau の heiKarada）の型紙を着る（#383）。型紙は後から取り込むので、リポジトリに
		-- まだ無くてよい（組めていない間は甲賀の下忍の型紙を借りる。Iga3.spec.luau が見る）
		local HEI_NO_KARADA = { KitsuneBi = true }
		for id, source in iga3 do
			local character = Characters.get(id) :: Characters.Character
			expect(character ~= nil and character.kari == true).toBe(true)
			if HEI_NO_KARADA[source] then
				expect(iga2[id]).toBe(nil)
			elseif source == id or ATARASHII[source] then
				expect(iga2[id]).toBe(nil)
				expect(testkit.readFile(`assets/karada/{source}.rbxmx`) ~= nil).toBe(true)
			else
				expect(iga2[Characters.honninOf(id)]).toBe(source)
			end
		end
		expect(Stages.karadaOf(nil)).toEqual({})
		expect(Stages.karadaOf("Nowhere")).toEqual({})
		local karada = Stages.karadaOf("Iga2Shin")
		expect(karada).toEqual({
			KariSakuya = "Sakuya",
			KariSakuyaAto = "Sakuya",
			KariKohaku = "Kohaku",
			KariKohakuAto = "Kohaku",
			KariGanzi = "Ganzi",
			KariGanziAto = "Ganzi",
			-- 十一の砦の罠の岩爺 3 人（幻術。2026-11-27）
			KariGanziGen1 = "Ganzi",
			KariGanziGen2 = "Ganzi",
			KariGanziGen3 = "Ganzi",
			KariRei = "Rei",
			KariYui = "Yui",
			KariAnne = "Anne",
			KariShion = "Shion",
		})
		local katagami: { [string]: boolean } = {}
		for id, source in karada do
			-- 着せる相手は、本番の体がまだ無い仮の役だけ（遊べるキャラクターや確定した将の体は替えない）
			local character = Characters.get(id) :: Characters.Character
			expect(character ~= nil and character.kari == true).toBe(true)
			-- 型紙がリポジトリにある（骨の体の型紙か、体を借りる飾りの型紙）
			local aru = testkit.readFile(`assets/karada/{source}.rbxmx`) ~= nil
				or testkit.readFile(`assets/karada/{source}.model.json`) ~= nil
			expect(aru).toBe(true)
			katagami[source] = true
		end
		local kazu = 0
		for _ in katagami do
			kazu += 1
		end
		expect(kazu).toBe(7)
		-- 岩爺の護衛と追手（無限の追手の名の無い上忍も。#212）は下忍の体のまま
		for _, id in { "KariGoei1", "KariGoei2", "KariOite1", "KariOite2", "KariOite3", "KariMugen1", "KariMugen2" } do
			expect(karada[id]).toBe(nil)
		end
	end
)

test(
	"敵軍に予備兵と拠点の補充を持たせないのは、伊賀2 の新しい配置だけ（#159。ステージが無ければ持たせる）",
	function()
		for id, stage in Stages.definitions do
			expect(Stages.tekiHojuNashiKa(id)).toBe(id == "Iga2Shin")
			expect(stage.tekiHojuNashi == true).toBe(id == "Iga2Shin")
		end
		expect(Stages.tekiHojuNashiKa(nil)).toBe(false)
		expect(Stages.tekiHojuNashiKa("Nowhere")).toBe(false)
	end
)

test(
	"付いてくる人物に部隊を付けるのは、伊賀2 の新しい配置だけ（#159。ステージが無ければ付けない）",
	function()
		for id, stage in Stages.definitions do
			expect(Stages.goeiButaiKa(id)).toBe(id == "Iga2Shin")
			expect(stage.goeiButai == true).toBe(id == "Iga2Shin")
		end
		expect(Stages.goeiButaiKa(nil)).toBe(false)
		expect(Stages.goeiButaiKa("Nowhere")).toBe(false)
	end
)

test(
	"味方軍の首領がリーダーに付いて行くのは、伊賀2 の新しい配置だけ（#159。ステージが無ければ付いて行かない）",
	function()
		for id, stage in Stages.definitions do
			expect(Stages.shuryoDokoKa(id)).toBe(id == "Iga2Shin")
			expect(stage.shuryoDoko == true).toBe(id == "Iga2Shin")
		end
		expect(Stages.shuryoDokoKa(nil)).toBe(false)
		expect(Stages.shuryoDokoKa("Nowhere")).toBe(false)
		-- 同行するのは首領のまま（敗北条件は変えない）
		expect((Stages.get("Iga2Shin") :: Stages.Stage).shuryo.mikatagun).toBe("Hayate")
	end
)
