--!strict
-- 伊賀3「甲賀の城攻め」の骨組み（#159 の PM判断 2026-12-03 14:20。Stages.luau・Haichi.luau・Dankai.luau の Iga3）が、今ある
-- 仕組みの定義だけで通ることを確かめる。定義の検査（Haichi.validate・Dankai.check）は Haichi.spec・Dankai.spec が全ステージを
-- たどるので、ここでは伊賀3 の中身（本番の選択に出ない・連合のクラン・3 つの戦線・同じ線に並ぶ門・6 段・甲賀の仮の将）と、
-- 足した決まりがほかのステージを変えないことを見る。Studio の出撃と通しの確かめの代わりにはしない
local Characters = require("./Characters")
local Config = require("./Config")
local Dankai = require("./Dankai")
local Gundan = require("./Gundan")
local Haichi = require("./Haichi")
local Hoshin = require("./Hoshin")
local JoninKarada = require("./JoninKarada")
local KaoGraphic = require("./KaoGraphic")
local Kata = require("./Kata")
local Mon = require("./Mon")
local SelectionRules = require("./SelectionRules")
local Serifu = require("./Serifu")
local Shiki = require("./Shiki")
local Shohai = require("./Shohai")
local Stages = require("./Stages")
local TaihiSerifu = require("./TaihiSerifu")
local Ugoki = require("./Ugoki")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local STAGE_ID = "Iga3"
local stage = Stages.get(STAGE_ID) :: Stages.Stage
local haichi = Haichi.get(STAGE_ID) :: Haichi.Haichi
local mejirushi = haichi.shikenMejirushi :: Haichi.ShikenMejirushi
local monList = mejirushi.mon :: { Haichi.MonIchi }
local teigi = Dankai.get(STAGE_ID) :: Dankai.Teigi

-- 門の外（開始時に、門をくぐらずに連合の本陣から歩いて着ける拠点）
local SOTO = { RengoJin = true, ZensenJin = true, NishiTake = true, HigashiSawa = true }
-- 味方の部隊の将と、戦線の最初の目標・兵数（本人の確定 2026-12-03 の仮の値）
local MIKATA: { [string]: { jonin: string, yusen: string, heisu: number } } = {
	MikataKarma = { jonin = "Karma", yusen = "NishiTake", heisu = 150 },
	MikataRei = { jonin = "KariRei", yusen = "NishiTake", heisu = 200 },
	MikataYui = { jonin = "KariYui", yusen = "NishiTake", heisu = 150 },
	MikataAtoza = { jonin = "Atoza", yusen = "ZensenJin", heisu = 400 },
	MikataAun = { jonin = "Aun", yusen = "HigashiSawa", heisu = 250 },
	MikataAnne = { jonin = "KariAnne", yusen = "HigashiSawa", heisu = 150 },
	MikataShion = { jonin = "KariShion", yusen = "HigashiSawa", heisu = 100 },
}

local function butaiOf(id: string): Haichi.Butai
	for _, butai in haichi.butai do
		if butai.id == id then
			return butai
		end
	end
	error(`伊賀3 の配置に部隊 {id} が無い`)
end

local function monOfTsunagari(kyotenA: string, kyotenB: string): Haichi.MonIchi?
	for _, mon in monList do
		if Haichi.pairKey(mon.kyotenA, mon.kyotenB) == Haichi.pairKey(kyotenA, kyotenB) then
			return mon
		end
	end
	return nil
end

test(
	"伊賀3 は試験用ステージで、本番の選択画面に並ばず選択も断る。ストーリーの順と伊賀2 の次は変えない",
	function()
		expect(stage.shiken).toBe(true)
		expect(stage.naibu).toBe(nil)
		expect(stage.order).toBe(0)
		expect(stage.next).toBe(nil)
		expect(stage.clan).toBe("Iga")
		expect(stage.tekigun).toBe("Koga")
		expect(stage.shuryo).toEqual({ mikatagun = "Hayate", tekigun = nil })
		-- ストーリーは伊賀1 → 伊賀2 のまま（本編に入れる時に、shiken を外して order 3・伊賀2 の next を書く）
		local story = {}
		for _, item in Stages.storyOf("Iga") do
			table.insert(story, item.id)
		end
		expect(story).toEqual({ "Iga1", "Iga2Shin" })
		expect((Stages.get("Iga1") :: Stages.Stage).next).toBe("Iga2Shin")
		expect((Stages.get("Iga2Shin") :: Stages.Stage).next).toBe(nil)
		expect(Stages.nextOf("Iga2Shin")).toBe(nil)
		-- 本番（開発確認用の欄を出さない）では並ばず、開放済みの一覧に書いてあっても選べない。Studio では選べる
		expect(Stages.shikenEntryOf(false)).toBe(false)
		local moto = Stages.SHIKEN_ENTRY
		Stages.SHIKEN_ENTRY = false
		local honban = {}
		for _, item in Stages.sentakuOf("Iga") do
			table.insert(honban, item.id)
		end
		local kotowaru = SelectionRules.checkStageId(STAGE_ID, { "Iga1", "Iga2Shin", STAGE_ID })
		Stages.SHIKEN_ENTRY = true
		local studio = SelectionRules.checkStageId(STAGE_ID, {})
		Stages.SHIKEN_ENTRY = moto
		expect(honban).toEqual({ "Iga1", "Iga2Shin" })
		expect(kotowaru).toBe("UnknownStage")
		expect(studio).toBe(nil)
		-- 区画は灰箱だけなので、本番のサーバーには作らない（出撃も断られる）
		expect(table.find(Haichi.kariKukakuWake(false).tsukuranai, STAGE_ID) ~= nil).toBe(true)
		expect(table.find(Haichi.kariKukakuWake(true).tsukuru, STAGE_ID) ~= nil).toBe(true)
		-- 伊賀2 だけの欄は写していない（UI・カメラ・HUD・道の障壁・城の見た目・イベントシーンを足していない）
		expect(stage.shiro).toBe(nil)
		expect(stage.eyecatch).toBe(nil)
		expect(stage.eventScenes).toEqual({})
		expect(stage.michiShoheki).toBe(nil)
		expect(stage.tekiHojuNashi).toBe(nil)
		expect(stage.shuryoDoko).toBe(nil)
		expect(stage.goeiButai).toBe(nil)
		expect(stage.koritsuNashi).toBe(nil)
		expect(stage.playerSetsudanNashi).toBe(nil)
		expect(stage.gundan).toBe(true)
	end
)

test(
	"連合のクラン（rengo）は伊賀3 の味方軍の風魔だけ。外すと、風魔の 3 人は味方軍の部隊の将にできない",
	function()
		for id, item in Stages.definitions do
			if id ~= STAGE_ID then
				expect(item.rengo).toBe(nil)
			end
			-- 軍のクランは、どのステージでも今までどおり通る
			expect(Stages.joninClanKa(item, "Mikatagun", item.clan)).toBe(true)
			expect(Stages.joninClanKa(item, "Tekigun", item.tekigun)).toBe(true)
		end
		expect(stage.rengo).toEqual({ mikatagun = { "Fuma" } })
		expect(Stages.joninClanKa(stage, "Mikatagun", "Fuma")).toBe(true)
		expect(Stages.joninClanKa(stage, "Mikatagun", "Koga")).toBe(false)
		expect(Stages.joninClanKa(stage, "Tekigun", "Koga")).toBe(true)
		expect(Stages.joninClanKa(stage, "Tekigun", "Fuma")).toBe(false)
		expect(Stages.joninClanKa(stage, "Tekigun", "Iga")).toBe(false)
		-- 伊賀1 では、風魔は敵軍だけ
		local iga1 = Stages.get("Iga1") :: Stages.Stage
		expect(Stages.joninClanKa(iga1, "Mikatagun", "Fuma")).toBe(false)
		-- 連合を外した定義では、クランの検査に 3 人が掛かる（ほかの問題は出ない）
		local hazushita = table.clone(stage)
		hazushita.rengo = nil
		local problems = Haichi.validate(haichi, hazushita)
		table.sort(problems)
		expect(problems).toEqual({
			"部隊 MikataAtoza の上忍 Atoza のクランが Mikatagun のクランと違う",
			"部隊 MikataAun の上忍 Aun のクランが Mikatagun のクランと違う",
			"部隊 MikataKarma の上忍 Karma のクランが Mikatagun のクランと違う",
		})
		expect(Haichi.validate(haichi, stage)).toEqual({})
	end
)

test(
	"味方の 7 人は配置の部隊の将で、戦線ごとの最初の目標へ攻略で出る。兵数は確定の仮の値で合計 1600。ハヤテは首領のまま",
	function()
		local goukei = Haichi.heisuOf(STAGE_ID, "MikataHonjin") :: number
		expect(goukei).toBe(200)
		local honjin = butaiOf("MikataHonjin")
		expect(honjin.jonin).toBe(nil)
		expect(honjin.hoshin).toBe("Boei")
		expect(honjin.kyoten).toBe("RengoJin")
		local kazu = 0
		for id, kitai in MIKATA do
			kazu += 1
			local butai = butaiOf(id)
			expect(butai.gun).toBe("Mikatagun")
			expect(butai.jonin).toBe(kitai.jonin)
			expect(butai.hoshin).toBe("Koryaku")
			expect(butai.kyoten).toBe("RengoJin")
			expect(butai.machi).toBe(nil)
			-- 優先の攻略目標は門の外（たどれなくなると外れて戻らないので、閉じた門の向こうに置かない）
			expect(butai.yusen).toBe(kitai.yusen)
			expect(SOTO[kitai.yusen]).toBe(true)
			expect(Haichi.heisuOf(STAGE_ID, id)).toBe(kitai.heisu)
			goukei += kitai.heisu
			expect(table.find(stage.npcs, kitai.jonin) ~= nil).toBe(true)
		end
		expect(kazu).toBe(7)
		expect(goukei).toBe(1600)
		-- 味方軍の部隊はこの 8 つだけ。付いてくる人物（tsuiju）は置かない
		local mikata = 0
		for _, butai in haichi.butai do
			if butai.gun == "Mikatagun" then
				mikata += 1
				expect(butai.jonin ~= "Hayate").toBe(true)
			end
		end
		expect(mikata).toBe(8)
		expect(teigi.tsuiju).toBe(nil)
		expect(teigi.gunMokuhyo).toBe(nil)
		expect(teigi.oiteMugen).toBe(nil)
		-- 開始の士気は敵 80・味方 50。ほかのステージの値は今までどおり
		expect(Shiki.shokiOf(STAGE_ID, "Tekigun")).toBe(80)
		expect(Shiki.shokiOf(STAGE_ID, "Mikatagun")).toBe(50)
		expect(Shiki.shokiOf("Iga2Shin", "Tekigun")).toBe(60)
		expect(Shiki.shokiOf("Iga2Shin", "Mikatagun")).toBe(Config.Shiki.Initial)
		expect(Shiki.shokiOf("Iga1", "Tekigun")).toBe(Config.Shiki.Initial)
		-- 軍団の帳簿が組める。画面の両軍総兵力に数える将の軍団は、味方 7（配置兵の 3 倍 = 予備兵 2 倍込み）と敵の咲耶・岩爺
		local state, problems = Gundan.forStage(STAGE_ID)
		expect(problems).toEqual({})
		expect(Gundan.shokiOf(state :: Gundan.State, "Mikatagun")).toBe((1600 - 200) * (1 + Config.Gundan.YobiheiRate))
		expect(Gundan.shokiOf(state :: Gundan.State, "Tekigun")).toBe((120 + 180) * (1 + Config.Gundan.YobiheiRate))
	end
)

test(
	"敵軍は甲賀。岩爺は本丸、咲耶は東曲輪の防衛の将で、仮の将 5 人は門の外の拠点に待つ（狐白は置かない）",
	function()
		local tekiJonin: { [string]: Haichi.Butai } = {}
		for _, butai in haichi.butai do
			local jonin = butai.jonin
			if butai.gun == "Tekigun" and jonin then
				tekiJonin[jonin] = butai
				local character = Characters.get(jonin) :: Characters.Character
				expect(character.clan).toBe("Koga")
				expect(character.kari).toBe(true)
			end
		end
		expect(tekiJonin.KariGanziJo.kyoten).toBe("Honmaru")
		expect(tekiJonin.KariGanziJo.hoshin).toBe("Boei")
		expect(tekiJonin.KariGanziJo.machi).toBe(nil)
		expect(Haichi.honjinOf(haichi, "Tekigun")).toBe("Honmaru")
		expect(tekiJonin.KariSakuyaJo.kyoten).toBe("HigashiKuruwa")
		expect(tekiJonin.KariSakuyaJo.machi).toBe(nil)
		local machi = 0
		for _, id in { "KariOto", "KariUka", "KariKogaBan1", "KariKogaBan2", "KariKogaBan3" } do
			machi += 1
			local butai = tekiJonin[id]
			expect(butai.machi).toBe(true)
			expect(butai.saikiNashi).toBe(true)
			-- 門の外の拠点に出る（門が閉じていても、プレイヤーが着ける）
			expect(SOTO[butai.kyoten]).toBe(true)
			-- 体は甲賀の下忍の型紙を借りる（新しい体は作らない）
			expect(Stages.karadaOf(STAGE_ID)[id]).toBe(nil)
			expect(JoninKarada.kariKaradaOf(id, "Tekigun")).toBe("GeninKoga")
			expect(TaihiSerifu.kumiNameOf(id)).toBe("Koga")
		end
		expect(machi).toBe(5)
		-- 後から出る 5 人は攻略の部隊（伊賀2 の追手と同じ出し方。防衛の部隊は開始時からいる咲耶と岩爺だけ）
		for _, id in { "KariOto", "KariUka", "KariKogaBan1", "KariKogaBan2", "KariKogaBan3" } do
			expect(tekiJonin[id].hoshin).toBe("Koryaku")
			expect(tekiJonin[id].yusen).toBe(nil)
		end
		expect(tekiJonin.KariOto.kyoten).toBe("NishiTake")
		expect(tekiJonin.KariUka.kyoten).toBe("HigashiSawa")
		for _, id in stage.npcs do
			expect(Characters.honninOf(id) ~= "KariKohaku").toBe(true)
		end
		-- 開始時に孤立している拠点は無い（門は兵站線を切らない）
		expect(haichi.koritsuKa).toBe(nil)
	end
)

test(
	"甲賀の城の岩爺・咲耶は伊賀2 と同じ人物で、体・型・はめの見張り・動き・顔・退避の台詞の組が同じ。味方の 4 人も伊賀2 と同じ体",
	function()
		local kojin = Config.Kata.Kojin :: { [string]: any }
		local hamari = Config.Kata.Hamari :: { [string]: any }
		local kari = Config.Kata.Kari :: Config.KariKataSection
		local iga2 = Stages.karadaOf("Iga2Shin")
		for jo, moto in { KariGanziJo = "KariGanzi", KariSakuyaJo = "KariSakuya" } do
			expect(Characters.honninOf(jo)).toBe(moto)
			expect(Stages.karadaOf(STAGE_ID)[jo]).toBe(iga2[moto])
			expect(kojin[jo] ~= nil and kojin[jo] == kojin[moto]).toBe(true)
			expect(hamari[jo] ~= nil and hamari[jo] == hamari[moto]).toBe(true)
			expect(kari.Yaku[jo]).toBe(kari.Yaku[moto])
			expect(Kata.kariBukiNashi(jo)).toBe(Kata.kariBukiNashi(moto))
			expect(Kata.listOf(false, nil, jo, true)).toEqual(Kata.listOf(false, nil, moto, true))
			expect(Ugoki.hitoOf(jo)).toBe(Ugoki.hitoOf(moto))
			expect(Ugoki.hitoOf(jo) ~= nil).toBe(true)
			expect(KaoGraphic.get(jo, "Tsujo")).toBe(KaoGraphic.get(moto, "Tsujo"))
			expect(TaihiSerifu.kumiNameOf(jo)).toBe(TaihiSerifu.kumiNameOf(moto))
			expect(JoninKarada.scaleOf(jo, Stages.karadaOf(STAGE_ID)[jo])).toBe(1)
		end
		-- 人物の型を、出撃したときから入れておく（伊賀2 と同じ）
		expect(Kata.kariKiteiOf(STAGE_ID)).toBe(true)
		for _, id in { "KariRei", "KariYui", "KariAnne", "KariShion" } do
			expect(Stages.karadaOf(STAGE_ID)[id]).toBe(iga2[id])
			expect(Ugoki.hitoOf(id) ~= nil).toBe(true)
			-- 部隊の将としての人物の型はまだ無い（付いてくる人物の型は Tsuiju 節）。上忍の共通の型で戦う
			expect(kojin[id]).toBe(nil)
			expect(Kata.listOf(false, nil, id)).toEqual(Kata.listOf(false))
			expect(TaihiSerifu.kumiNameOf(id)).toBe("Iga")
		end
		-- 風魔の 3 人は自分の体と型のまま。アトザは退避の台詞の組を持たない（伊賀1 の首領のアトザを変えない）
		for _, id in { "Atoza", "Aun", "Karma" } do
			expect(Stages.karadaOf(STAGE_ID)[id]).toBe(nil)
			expect(JoninKarada.kariKaradaOf(id, "Mikatagun")).toBe(nil)
			expect(kojin[id] ~= nil).toBe(true)
		end
		expect(TaihiSerifu.kumiNameOf("Karma")).toBe("Karma")
		expect(TaihiSerifu.kumiNameOf("Aun")).toBe("Aun")
		expect(TaihiSerifu.kumiNameOf("Atoza")).toBe(nil)
	end
)

test(
	"門は 5 つとも開始時は閉じて味方軍のつながりを止める。搦手門・大手門・水門は同じ線に並び、3 つの壁を合わせると区画を端から端まで仕切って口だけが開く",
	function()
		expect(#monList).toBe(5)
		local hashi = mejirushi.kukakuSizeX / 2
		local sen: { [number]: { Haichi.MonIchi } } = {}
		for _, mon in monList do
			expect(mon.aki).toBe(false)
			expect(mon.tojiTomeru).toEqual({ "Mikatagun" })
			sen[mon.z] = sen[mon.z] or {}
			table.insert(sen[mon.z], mon)
		end
		local narabi = {}
		for z, list in sen do
			table.sort(list, function(a, b)
				return a.x < b.x
			end)
			local ids = {}
			for _, mon in list do
				table.insert(ids, mon.id)
			end
			table.insert(narabi, `{z}:{table.concat(ids, ",")}`)
			-- 線ごとに、壁と口を西から東へ並べると、すき間も重なりも無く区画の幅になる
			local kukan: { { nishi: number, higashi: number } } = {}
			for _, mon in list do
				local kabe = Mon.kabeOf(mon, mejirushi.kukakuSizeX, monList)
				expect(#kabe).toBe(2)
				for _, shikaku in kabe do
					expect(shikaku.z).toBe(z)
					expect(shikaku.sizeX > 0).toBe(true)
					table.insert(
						kukan,
						{ nishi = shikaku.x - shikaku.sizeX / 2, higashi = shikaku.x + shikaku.sizeX / 2 }
					)
				end
				table.insert(kukan, { nishi = mon.x - mon.haba / 2, higashi = mon.x + mon.haba / 2 })
			end
			table.sort(kukan, function(a, b)
				return a.nishi < b.nishi
			end)
			expect(kukan[1].nishi).toBe(-hashi)
			expect(kukan[#kukan].higashi).toBe(hashi)
			for index = 2, #kukan do
				expect(kukan[index].nishi).toBe(kukan[index - 1].higashi)
			end
		end
		table.sort(narabi)
		expect(narabi).toEqual({ "-155:NinomaruMon", "-305:HonmaruMon", "65:KarameteMon,OteMon,SuiMon" })
		-- 同じ線の壁の分け目は、隣の口との真ん中
		local karamete, ote, sui = sen[65][1], sen[65][2], sen[65][3]
		expect({ Mon.hashiOf(karamete, 800, monList) }).toEqual({ -400, -120 })
		expect({ Mon.hashiOf(ote, 800, monList) }).toEqual({ -120, 130 })
		expect({ Mon.hashiOf(sui, 800, monList) }).toEqual({ 130, 400 })
		expect(Mon.onajiSen(karamete, ote)).toBe(true)
		expect(Mon.onajiSen(ote, ote)).toBe(false)
		expect(Mon.onajiSen(ote, sen[-155][1])).toBe(false)
	end
)

test(
	"門をくぐるつながりは、門の線を口の中でまっすぐ南北に横切る（口へ斜めに入らない）。門の無いつながりは線を横切らない",
	function()
		local kugutta = 0
		for _, tsunagari in mejirushi.tsunagari do
			local ten = { mejirushi.kyoten[tsunagari.kyotenA] :: { x: number, z: number } }
			for _, point in tsunagari.keiyuten do
				table.insert(ten, point)
			end
			table.insert(ten, mejirushi.kyoten[tsunagari.kyotenB])
			local mon = monOfTsunagari(tsunagari.kyotenA, tsunagari.kyotenB)
			for _, sen in monList do
				local yokogiri = 0
				for index = 2, #ten do
					local a, b = ten[index - 1], ten[index]
					if (a.z - sen.z) * (b.z - sen.z) < 0 then
						yokogiri += 1
						local x = a.x + (b.x - a.x) * (sen.z - a.z) / (b.z - a.z)
						-- 横切るのは自分の門の線だけで、口の中心をまっすぐ
						expect(mon ~= nil and mon.id == sen.id or (mon ~= nil and Mon.onajiSen(mon, sen))).toBe(true)
						if mon and mon.id == sen.id then
							expect(a.x).toBe(b.x)
							expect(x).toBe(mon.x)
						end
					end
					expect(a.z ~= sen.z and b.z ~= sen.z).toBe(true)
				end
				if mon and mon.id == sen.id then
					expect(yokogiri).toBe(1)
					kugutta += 1
				elseif mon and Mon.onajiSen(mon, sen) then
					-- 同じ線の隣の門の線は、自分の口で 1 回だけ横切る（同じ z なので、上の検査と同じ区間）
					expect(yokogiri).toBe(1)
				else
					expect(yokogiri).toBe(0)
				end
			end
		end
		expect(kugutta).toBe(#monList)
	end
)

test(
	"同じ線に並べる決まりと閉じている間に止める軍は、ほかのステージの門を変えない（門が 1 つの線の壁は今までどおり）",
	function()
		local kazu = 0
		for stageId, item in Haichi.definitions do
			local mon = if item.shikenMejirushi then item.shikenMejirushi.mon else nil
			if stageId == STAGE_ID or not item.shikenMejirushi or not mon then
				continue
			end
			for _, ichi in mon do
				kazu += 1
				expect(ichi.tojiTomeru).toBe(nil)
				for _, tonari in mon do
					expect(Mon.onajiSen(ichi, tonari)).toBe(false)
				end
				local sizeX = item.shikenMejirushi.kukakuSizeX
				expect(Mon.kabeOf(ichi, sizeX, mon)).toEqual(Mon.kabeOf(ichi, sizeX))
				expect({ Mon.hashiOf(ichi, sizeX, mon) }).toEqual({ -sizeX / 2, sizeX / 2 })
			end
		end
		expect(kazu).toBe(6)
		-- 灰箱の区画どうしは、ワールドで重ならない（伊賀2 の新しい配置と伊賀3）
		local kukaku = {}
		for stageId, item in Haichi.definitions do
			local m = item.shikenMejirushi
			if m and m.kariKukaku then
				table.insert(
					kukaku,
					{ id = stageId, x = m.kariKukaku.x, z = m.kariKukaku.z, sx = m.kukakuSizeX, sz = m.kukakuSizeZ }
				)
			end
		end
		for i, a in kukaku do
			for j, b in kukaku do
				if i < j then
					local kasanaru = math.abs(a.x - b.x) < (a.sx + b.sx) / 2 and math.abs(a.z - b.z) < (a.sz + b.sz) / 2
					expect(`{a.id} {b.id} {kasanaru}`).toBe(`{a.id} {b.id} false`)
				end
			end
		end
		expect(mejirushi.kukakuSizeX).toBe(800)
		expect(mejirushi.kukakuSizeZ).toBe(1000)
	end
)

test(
	"段は 6 つ。前線の陣 → 奇襲の 2 人 → 門の前の 3 人（外の門 3 つが開く）→ 三の丸の 3 拠点（二の丸門）→ 二の丸の 3 拠点のうち 2 つ（本丸門）→ 岩爺で、敵軍の首領を討ち取った勝ち",
	function()
		local ids = {}
		for _, dan in teigi.dan do
			table.insert(ids, dan.id)
			expect(Serifu.textOf(dan.mokuhyo) ~= nil).toBe(true)
		end
		expect(ids).toEqual({ "Kaisen", "Kishu", "Kojo", "Sannomaru", "Ninomaru", "Honmaru" })
		expect(teigi.shori).toBe("TekigunShuryoGekiha")
		expect(Shohai.isVictory(teigi.shori)).toBe(true)
		expect(Dankai.kachiTomeru(STAGE_ID)).toBe(true)
		-- 効果は門を開けるのと待つ部隊を出すのだけ（今ある効果）。5 つの門を 1 回ずつ開け、待つ 5 部隊を 1 回ずつ出す
		local aketa: { string } = {}
		local dashita: { string } = {}
		for _, dan in teigi.dan do
			for _, koka in dan.koka or {} do
				if koka.shurui == "MonAkeru" then
					table.insert(aketa, `{dan.id}:{koka.mon}`)
				elseif koka.shurui == "Shutsugen" then
					for _, id in koka.butai or {} do
						table.insert(dashita, `{dan.id}:{id}`)
					end
				else
					error(`伊賀3 の段 {dan.id} に、門と出現のほかの効果 {koka.shurui} がある`)
				end
			end
		end
		expect(aketa).toEqual({
			"Kojo:KarameteMon",
			"Kojo:OteMon",
			"Kojo:SuiMon",
			"Sannomaru:NinomaruMon",
			"Ninomaru:HonmaruMon",
		})
		expect(dashita).toEqual({
			"Kaisen:TekiOto",
			"Kaisen:TekiUka",
			"Kishu:TekiBan1",
			"Kishu:TekiBan2",
			"Kishu:TekiBan3",
		})
		-- 通しでたどる
		local state = Dankai.new(STAGE_ID) :: Dankai.State
		local kekka = Dankai.susumu(state, false)
		expect(kekka.sunda).toEqual({})
		expect((kekka.tsugi :: Dankai.Dan).id).toBe("Kaisen")
		expect(Dankai.taishoListOf(state)).toEqual({ "ZensenJin" })
		Dankai.seiatsu(state, "ZensenJin")
		kekka = Dankai.susumu(state, false)
		expect(kekka.sunda).toEqual({ "Kaisen" })
		expect((kekka.tsugi :: Dankai.Dan).id).toBe("Kishu")
		expect(Dankai.taishoListOf(state)).toEqual({ "KariOto", "KariUka" })
		Dankai.okiru(state, "KariOto")
		expect(Dankai.susumu(state, false).sunda).toEqual({})
		Dankai.okiru(state, "KariUka")
		kekka = Dankai.susumu(state, false)
		expect(kekka.sunda).toEqual({ "Kishu" })
		expect((kekka.tsugi :: Dankai.Dan).id).toBe("Kojo")
		for _, id in { "KariKogaBan1", "KariKogaBan2", "KariKogaBan3" } do
			expect(Dankai.susumu(state, false).sunda).toEqual({})
			Dankai.okiru(state, id)
		end
		kekka = Dankai.susumu(state, false)
		expect(kekka.sunda).toEqual({ "Kojo" })
		expect((kekka.tsugi :: Dankai.Dan).id).toBe("Sannomaru")
		Dankai.seiatsu(state, "OteKuruwa")
		Dankai.seiatsu(state, "NishiKuruwa")
		expect(Dankai.susumu(state, false).sunda).toEqual({})
		expect(Dankai.taishoListOf(state)).toEqual({ "HigashiKuruwa" })
		Dankai.seiatsu(state, "HigashiKuruwa")
		kekka = Dankai.susumu(state, false)
		expect(kekka.sunda).toEqual({ "Sannomaru" })
		expect((kekka.tsugi :: Dankai.Dan).id).toBe("Ninomaru")
		-- 二の丸は 3 つのうち 2 つで済む（#246。条件の表は Dankai.spec.luau）。1 つ目の後は残りの 2 つが対象のまま
		expect((Dankai.imaOf(state) :: Dankai.Dan).joken.kazu).toBe(2)
		expect(Dankai.taishoListOf(state)).toEqual({ "Ninomaru", "NinoNishi", "NinoHigashi" })
		Dankai.seiatsu(state, "NinoHigashi")
		expect(Dankai.susumu(state, false).sunda).toEqual({})
		expect(Dankai.taishoListOf(state)).toEqual({ "Ninomaru", "NinoNishi" })
		Dankai.seiatsu(state, "Ninomaru")
		kekka = Dankai.susumu(state, false)
		expect(kekka.sunda).toEqual({ "Ninomaru" })
		expect((kekka.tsugi :: Dankai.Dan).id).toBe("Honmaru")
		expect(kekka.owari).toBe(false)
		expect(Dankai.taishoListOf(state)).toEqual({ "KariGanziJo" })
		-- 本丸（敵軍の本陣）を落としても、岩爺を倒すまでは終わらない
		Dankai.seiatsu(state, "Honmaru")
		expect(Dankai.susumu(state, false).owari).toBe(false)
		Dankai.okiru(state, "KariGanziJo")
		kekka = Dankai.susumu(state, false)
		expect(kekka.sunda).toEqual({ "Honmaru" })
		expect(kekka.owari).toBe(true)
		-- 咲耶は段の対象ではない（倒しても倒さなくても進む）
		for _, dan in teigi.dan do
			expect(dan.joken.jonin ~= "KariSakuyaJo").toBe(true)
			expect(table.find(dan.joken.joninList or {}, "KariSakuyaJo")).toBe(nil)
		end
	end
)

-- 方針の判断（Hoshin.luau）に渡す、伊賀3 の拠点とつながり。toji は閉じている門の ID の集合（閉じている門のつながりは、
-- tojiTomeru の軍に通れない。MonService が HeitansenService.block で止めるのと同じ）、gun は開始時から替えた所属
local function hoshinNyuryoku(
	toji: { [string]: boolean },
	gun: { [string]: any }
): ({ Hoshin.Kyoten }, { Hoshin.Tsunagari })
	local kyotenList: { Hoshin.Kyoten } = {}
	for _, item in haichi.kyoten do
		local at = mejirushi.kyoten[item.id]
		table.insert(kyotenList, {
			id = item.id,
			gun = gun[item.id] or item.gun,
			x = at.x,
			z = at.z,
			taikyuRate = 1,
			kogeki = false,
			honjin = item.honjin,
		})
	end
	local tsunagariList: { Hoshin.Tsunagari } = {}
	for _, item in mejirushi.tsunagari do
		local nagasa = 0
		local mae = mejirushi.kyoten[item.kyotenA] :: { x: number, z: number }
		local keiyuten: { Hoshin.Point } = {}
		for _, point in item.keiyuten do
			nagasa += math.sqrt((point.x - mae.x) ^ 2 + (point.z - mae.z) ^ 2)
			mae = point
			table.insert(keiyuten, { x = point.x, z = point.z })
		end
		local saki = mejirushi.kyoten[item.kyotenB]
		nagasa += math.sqrt((saki.x - mae.x) ^ 2 + (saki.z - mae.z) ^ 2)
		local mon = monOfTsunagari(item.kyotenA, item.kyotenB)
		local blocked: { [any]: boolean }? = nil
		if mon and toji[mon.id] then
			blocked = {}
			for _, tomeru in mon.tojiTomeru or {} do
				blocked[tomeru] = true
			end
		end
		table.insert(tsunagariList, {
			kyotenA = item.kyotenA,
			kyotenB = item.kyotenB,
			length = nagasa,
			blocked = blocked,
			heitansen = blocked,
			keiyuten = keiyuten,
		})
	end
	return kyotenList, tsunagariList
end

-- 味方の部隊 id を、拠点 at の中にとどまっている部隊として判断する（yusen を渡すのは、優先の攻略目標を外す前だけ）
local function handan(
	id: string,
	at: string,
	yusen: boolean,
	kyotenList: { Hoshin.Kyoten },
	tsunagariList: { Hoshin.Tsunagari }
): Hoshin.Decision
	local butai = butaiOf(id)
	local ichi = mejirushi.kyoten[at]
	return Hoshin.decide({
		id = id,
		gun = butai.gun,
		position = { x = ichi.x, z = ichi.z },
		hoshin = butai.hoshin,
		tanto = butai.kyoten,
		kyoten = at,
		mokutekiKyoten = nil,
		atKyoten = true,
		heisu = Haichi.heisuOf(STAGE_ID, id),
		yusen = if yusen then butai.yusen else nil,
	}, kyotenList, tsunagariList, {})
end

local ZENBU = { KarameteMon = true, OteMon = true, SuiMon = true, NinomaruMon = true, HonmaruMon = true }
local SOTO_OCHITA = { ZensenJin = "Mikatagun", NishiTake = "Mikatagun", HigashiSawa = "Mikatagun" }
local SENSEN = {
	MikataKarma = { soto = "NishiTake", kuruwa = "NishiKuruwa" },
	MikataRei = { soto = "NishiTake", kuruwa = "NishiKuruwa" },
	MikataYui = { soto = "NishiTake", kuruwa = "NishiKuruwa" },
	MikataAtoza = { soto = "ZensenJin", kuruwa = "OteKuruwa" },
	MikataAun = { soto = "HigashiSawa", kuruwa = "HigashiKuruwa" },
	MikataAnne = { soto = "HigashiSawa", kuruwa = "HigashiKuruwa" },
	MikataShion = { soto = "HigashiSawa", kuruwa = "HigashiKuruwa" },
}

test(
	"開始時、味方の 7 部隊は 3 つの戦線に分かれて門の外の目標へ向かう。門が閉じている間は、門の向こうの拠点を目指さない",
	function()
		local kyotenList, tsunagariList = hoshinNyuryoku(ZENBU, {})
		local saki: { [string]: number } = {}
		for id, sensen in SENSEN do
			local decision = handan(id, "RengoJin", true, kyotenList, tsunagariList)
			expect(decision.kind).toBe("Kyoten")
			expect(decision.kyoten).toBe(sensen.soto)
			expect(decision.riyu).toBe("Koryaku")
			expect(decision.yusenKaijo).toBe(nil)
			saki[sensen.soto] = (saki[sensen.soto] or 0) + 1
		end
		expect(saki).toEqual({ NishiTake = 3, ZensenJin = 1, HigashiSawa = 3 })
		-- 門の外の 3 拠点を落とした後。門が閉じている間は、攻める先が無いので本陣へ戻って待つ（閉じた門を抜けない）
		kyotenList, tsunagariList = hoshinNyuryoku(ZENBU, SOTO_OCHITA)
		for id, sensen in SENSEN do
			local decision = handan(id, sensen.soto, false, kyotenList, tsunagariList)
			expect(decision.kyoten).toBe("RengoJin")
			expect(decision.riyu).toBe("Kikan")
		end
		-- 止めていなければ（tojiTomeru が無ければ）、閉じた門の向こうの曲輪をデータの上で攻めに行く。止める理由
		local akeppanashi, tsunagariAke = hoshinNyuryoku({}, SOTO_OCHITA)
		for id, sensen in SENSEN do
			expect(handan(id, sensen.soto, false, akeppanashi, tsunagariAke).kyoten).toBe(sensen.kuruwa)
		end
		-- 外の門 3 つが開いた時に戦線の拠点にいる部隊は、自分の戦線の曲輪へ進む。二の丸門が閉じている間は、その先へ行かない
		local nakaToji = { NinomaruMon = true, HonmaruMon = true }
		kyotenList, tsunagariList = hoshinNyuryoku(nakaToji, SOTO_OCHITA)
		for id, sensen in SENSEN do
			local decision = handan(id, sensen.soto, false, kyotenList, tsunagariList)
			expect(decision.kyoten).toBe(sensen.kuruwa)
			expect(decision.riyu).toBe("Koryaku")
		end
		local sannomaru = table.clone(SOTO_OCHITA)
		for _, id in { "NishiKuruwa", "OteKuruwa", "HigashiKuruwa" } do
			sannomaru[id] = "Mikatagun"
		end
		kyotenList, tsunagariList = hoshinNyuryoku(nakaToji, sannomaru)
		for id, sensen in SENSEN do
			local decision = handan(id, sensen.kuruwa, false, kyotenList, tsunagariList)
			expect(decision.kyoten ~= "Ninomaru").toBe(true)
			expect(decision.riyu).toBe("Kikan")
		end
		-- 二の丸門が開けば二の丸へ
		kyotenList, tsunagariList = hoshinNyuryoku({ HonmaruMon = true }, sannomaru)
		for id, sensen in SENSEN do
			expect(handan(id, sensen.kuruwa, false, kyotenList, tsunagariList).kyoten).toBe("Ninomaru")
		end
	end
)

test(
	"後から出る敵の将の部隊は、出た拠点が味方軍に落ちていればその場で攻め、まだ敵軍の拠点なら連合の本陣へ攻め上がる",
	function()
		local function tekiHandan(id: string, gun: { [string]: any }): Hoshin.Decision
			local butai = butaiOf(id)
			local kyotenList, tsunagariList = hoshinNyuryoku(ZENBU, gun)
			local ichi = mejirushi.kyoten[butai.kyoten]
			return Hoshin.decide({
				id = id,
				gun = butai.gun,
				position = { x = ichi.x, z = ichi.z },
				hoshin = butai.hoshin,
				tanto = butai.kyoten,
				kyoten = butai.kyoten,
				mokutekiKyoten = nil,
				atKyoten = true,
				heisu = Haichi.heisuOf(STAGE_ID, id),
			}, kyotenList, tsunagariList, {})
		end
		for _, id in { "TekiOto", "TekiUka", "TekiBan1", "TekiBan2", "TekiBan3" } do
			local butai = butaiOf(id)
			-- 門の外の 3 拠点が味方軍に落ちた後に出たら、出た拠点の中で攻める（閉じた門は敵軍を止めないが、動かない）
			local naka = tekiHandan(id, SOTO_OCHITA)
			expect(naka.kyoten).toBe(butai.kyoten)
			expect(naka.next).toBe(nil)
			expect(naka.riyu).toBe("Koryaku")
		end
		-- 前線の陣だけが落ちた時（1 段が済んだ時）に出る於兎と宇迦は、竹林・沢がまだ敵軍の拠点なら連合の本陣へ
		for _, id in { "TekiOto", "TekiUka" } do
			local seme = tekiHandan(id, { ZensenJin = "Mikatagun" })
			expect(seme.kyoten).toBe("RengoJin")
			expect(seme.riyu).toBe("Koryaku")
		end
	end
)

test(
	"今の決まりの限り: 門が開いた時に本陣へ戻っていた部隊は、道のりが一番近い大手曲輪へそろって向かう（戦線ごとの次の目標は、部隊の仕組みにまだ無い）",
	function()
		local kyotenList, tsunagariList = hoshinNyuryoku({ NinomaruMon = true, HonmaruMon = true }, SOTO_OCHITA)
		for id in SENSEN do
			local decision = handan(id, "RengoJin", false, kyotenList, tsunagariList)
			expect(decision.kyoten).toBe("OteKuruwa")
			expect(decision.next).toBe("ZensenJin")
		end
	end
)

-- 伊賀3 の配置を写し、門の並びを kaeru で書き換えたものの検査の問題
local function monKaete(kaeru: (mon: { Haichi.MonIchi }) -> ()): { string }
	local mon = {}
	for _, ichi in monList do
		table.insert(mon, table.clone(ichi))
	end
	kaeru(mon)
	local m = table.clone(mejirushi)
	m.mon = mon
	local copy = table.clone(haichi)
	copy.shikenMejirushi = m
	local problems = Haichi.validate(copy, stage)
	table.sort(problems)
	return problems
end

test(
	"門の検査: 同じ線の門は口が重ならず別のつながりをくぐる。線の違う門の壁をほかのつながりが抜ける配置と、止める軍の誤りは今までどおり見つかる",
	function()
		expect(monKaete(function() end)).toEqual({})
		-- 水門だけ線をずらすと、壁は区画の端から端までなので、隣の戦線のつながりがお互いの壁を門の外で抜ける
		expect(monKaete(function(mon)
			mon[3].z = 60
		end)).toEqual({
			"つながり HigashiSawa・HigashiKuruwa が門 KarameteMon の壁を門の外で抜ける",
			"つながり HigashiSawa・HigashiKuruwa が門 OteMon の壁を門の外で抜ける",
			"つながり NishiTake・NishiKuruwa が門 SuiMon の壁を門の外で抜ける",
			"つながり ZensenJin・OteKuruwa が門 SuiMon の壁を門の外で抜ける",
		})
		-- 同じ線で口が重なる（間に壁が残らない）
		expect(monKaete(function(mon)
			mon[2].x = -205
		end)).toEqual({
			"門 KarameteMon と門 OteMon の口が重なる",
			"門 OteMon と門 KarameteMon の口が重なる",
		})
		-- 同じ線の 2 つの門が同じつながりをくぐる
		expect(monKaete(function(mon)
			mon[3].kyotenA = mon[2].kyotenA
			mon[3].kyotenB = mon[2].kyotenB
		end)).toEqual({
			"つながり HigashiSawa・HigashiKuruwa が門 KarameteMon の壁を門の外で抜ける",
			"つながり HigashiSawa・HigashiKuruwa が門 OteMon の壁を門の外で抜ける",
			"つながり HigashiSawa・HigashiKuruwa が門 SuiMon の壁を門の外で抜ける",
			"門 OteMon と門 SuiMon が同じつながりをくぐる",
			"門 SuiMon と門 OteMon が同じつながりをくぐる",
		})
		-- 閉じている間に止める軍は、軍の名前だけ
		expect(monKaete(function(mon)
			mon[1].tojiTomeru = { "Mikatagun", "Dareka" :: any }
		end)).toEqual({ "門 KarameteMon の閉じている間に止める軍 Dareka は無い" })
	end
)

test(
	"勝ちの決着は、敵軍の首領を置かないままで組める（伊賀軍勝利！ → リザルト「敵軍の首領を討ち取った」）。負けの表示は甲賀軍",
	function()
		local Ketchaku = require("./Ketchaku")
		local ResultMessage = require("./ResultMessage")
		local kachi = Ketchaku.planOf(stage, true, teigi.shori)
		expect(kachi.victory).toBe(true)
		expect(kachi.title).toBe("伊賀軍勝利！")
		-- 締め台詞・勝利の会話は、まだ無い（台詞は後の作業）
		expect(kachi.serifu).toBe(nil)
		expect(kachi.speaker).toBe(nil)
		expect(kachi.kaiwa).toBe(nil)
		expect(Ketchaku.totalOf(kachi) > 0).toBe(true)
		expect(ResultMessage.reasons[teigi.shori]).toBe("敵軍の首領を討ち取った")
		local make = Ketchaku.planOf(stage, false, "MikatagunShuryoGekiha")
		expect(make.title).toBe("ハヤテ敗走！")
		expect(make.sub).toBe("甲賀軍勝利")
		expect(Ketchaku.planOf(stage, false, "MikatagunHonjinKanraku").title).toBe("本陣陥落！")
	end
)

test(
	"伊賀1 の目標の指示と戦況の台詞はステージで引くので、伊賀3 には出ない（アウン・アトザが味方でも「アウンを撃破せよ！」やハヤテの受けの行を出さない）",
	function()
		local Mokuhyo = require("./Mokuhyo")
		local SenkyoSerifu = require("./SenkyoSerifu")
		expect(stage.senkyoSerifu).toBe(nil)
		expect(Mokuhyo.entriesOf(STAGE_ID)).toEqual({})
		expect(SenkyoSerifu.entriesOf(STAGE_ID)).toEqual({})
		expect(#Mokuhyo.entriesOf("Iga1")).toBe(2)
		expect(#SenkyoSerifu.entriesOf("Iga1") > 0).toBe(true)
		-- 人物で引くのは退避の台詞の組だけ。アウンとカルマは、伊賀3 でも伊賀1 と同じ最終離脱の行を言う（台詞を決める時に見直す）
		expect(TaihiSerifu.kumi.Aun.saigo[1].id).toBe("Iga1B12")
		expect(TaihiSerifu.kumi.Karma.saigo[1].id).toBe("Iga1B13")
	end
)
