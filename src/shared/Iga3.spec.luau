--!strict
-- 伊賀3「甲賀の城 総攻め」の骨組み（#159 の PM判断 2026-12-03 14:20。Stages.luau・Haichi.luau・Dankai.luau の Iga3）が、今ある
-- 仕組みの定義だけで通ることを確かめる。定義の検査（Haichi.validate・Dankai.check）は Haichi.spec・Dankai.spec が全ステージを
-- たどるので、ここでは伊賀3 の中身（本編の 3 番目で伊賀2 の次・連合のクラン・3 つの戦線・同じ線に並ぶ門・6 段・甲賀の仮の将）と、
-- 足した決まりがほかのステージを変えないことを見る。Studio の出撃と通しの確かめの代わりにはしない
local Butai = require("./Butai")
local Characters = require("./Characters")
local Config = require("./Config")
local Dankai = require("./Dankai")
local Gundan = require("./Gundan")
local Haichi = require("./Haichi")
local Heiki = require("./Heiki")
local Hoshin = require("./Hoshin")
local JoninKarada = require("./JoninKarada")
local KaoGraphic = require("./KaoGraphic")
local Kosen = require("./Kosen")
local Kyuchi = require("./Kyuchi")
local Kata = require("./Kata")
local Moji = require("./Moji")
local Mon = require("./Mon")
local Progress = require("./Progress")
local SelectionRules = require("./SelectionRules")
local Serifu = require("./Serifu")
local Shiki = require("./Shiki")
local Shohai = require("./Shohai")
local Stages = require("./Stages")
local TaihiSerifu = require("./TaihiSerifu")
local Tsuiju = require("./Tsuiju")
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
	"伊賀3 は本編の 3 番目で、伊賀2 の次。本番の選択画面にも並び、開放済みなら選べて、未開放なら断る（#319）",
	function()
		expect(stage.shiken).toBe(nil)
		expect(stage.naibu).toBe(nil)
		expect(stage.order).toBe(3)
		-- 次は伊賀4（#458）
		expect(stage.next).toBe("Iga4")
		expect(stage.clan).toBe("Iga")
		expect(stage.tekigun).toBe("Koga")
		-- 敵軍の首領は岩爺（#265。伊賀1 のアトザと同じ役目）。首領は NPC の並びに書かない（伊賀1 と同じ）
		expect(stage.shuryo).toEqual({ mikatagun = "Hayate", tekigun = "KariGanziJo" })
		expect(table.find(stage.npcs, "KariGanziJo")).toBe(nil)
		expect(table.find(stage.npcs, "KariSakuyaJo") ~= nil).toBe(true)
		-- ストーリーは伊賀1 → 伊賀2 → 伊賀3 → 伊賀4（2026-12-05 までは試験用ステージで、伊賀2 が最後だった。伊賀4 は #458）
		local story = {}
		for _, item in Stages.storyOf("Iga") do
			table.insert(story, item.id)
		end
		expect(story).toEqual({ "Iga1", "Iga2Shin", STAGE_ID, "Iga4" })
		expect((Stages.get("Iga1") :: Stages.Stage).next).toBe("Iga2Shin")
		expect((Stages.get("Iga2Shin") :: Stages.Stage).next).toBe(STAGE_ID)
		local tsugi = Stages.nextOf("Iga2Shin")
		expect(tsugi and tsugi.id).toBe(STAGE_ID)
		-- 本番（開発確認用の欄を出さない）でも Studio でも、並びと選べるかは同じ: 開放済みなら選べて、未開放なら StageLocked
		-- （前は試験用ステージで、Studio では開放を問わず選べ、本番では UnknownStage だった）
		expect(Stages.shikenEntryOf(false)).toBe(false)
		local moto = Stages.SHIKEN_ENTRY
		for _, entry in { false, true } do
			Stages.SHIKEN_ENTRY = entry
			local narabi = {}
			for _, item in Stages.sentakuOf("Iga") do
				table.insert(narabi, item.id)
			end
			local hiraita = SelectionRules.checkStageId(STAGE_ID, { "Iga1", "Iga2Shin", STAGE_ID })
			local tojita = SelectionRules.checkStageId(STAGE_ID, { "Iga1", "Iga2Shin" })
			Stages.SHIKEN_ENTRY = moto
			expect({ narabi[1], narabi[2], narabi[3] }).toEqual({ "Iga1", "Iga2Shin", STAGE_ID })
			expect(hiraita).toBe(nil)
			expect(tojita).toBe("StageLocked")
		end
		-- 灰箱の区画は、本番のサーバーには作らない（伊賀2 と同じ。プレースに区画 Workspace.Stages.Iga3 が要る。無ければ出撃は
		-- KukakuMissing。StageService の basho）。Studio はプレースに無い時だけ作る
		expect(table.find(Haichi.kariKukakuWake(false).tsukuranai, STAGE_ID) ~= nil).toBe(true)
		expect(table.find(Haichi.kariKukakuWake(false).tsukuranai, "Iga2Shin") ~= nil).toBe(true)
		expect(table.find(Haichi.kariKukakuWake(true).tsukuru, STAGE_ID) ~= nil).toBe(true)
		-- 伊賀2 だけの欄は写していない（UI・カメラ・HUD・イベントシーンを足していない）。城の見た目は、伊賀2 の
		-- 表でなく甲賀の城の部品の表（#240。Iga3Shiro.luau。ShiroHyo.spec.luau）。道の障壁は城に当たりを付けるために入れる（#282）
		expect(stage.shiro).toBe("Iga3Shiro")
		-- 選択画面の絵は伊賀3 の「城攻め」（#327）。伊賀2 の炎上する天守を借りない
		expect(stage.eyecatch).toBe("Siege")
		expect(stage.eventScenes).toEqual({})
		expect(stage.michiShoheki).toBe(true)
		expect(stage.tekiHojuNashi).toBe(nil)
		expect(stage.shuryoDoko).toBe(nil)
		expect(stage.goeiButai).toBe(nil)
		expect(stage.koritsuNashi).toBe(nil)
		expect(stage.playerSetsudanNashi).toBe(nil)
		expect(stage.gundan).toBe(true)
	end
)

test(
	"進行: 伊賀2 を勝つと伊賀3 が開き、伊賀3 の勝利はクリアに残る。伊賀2 までクリア済みの保存データでも、読んだ時に伊賀3 が開く（#319）",
	function()
		-- 新規の人は伊賀1 だけ。伊賀1 → 伊賀2 → 伊賀3 の順に開く
		local data = Progress.new()
		expect(data.unlocked).toEqual({ "Iga1" })
		expect(SelectionRules.checkStageId(STAGE_ID, data.unlocked)).toBe("StageLocked")
		local newly
		data, newly = Progress.recordClear(data, "Iga1")
		expect(newly).toEqual({ "Iga2Shin" })
		expect(Progress.isUnlocked(data, STAGE_ID)).toBe(false)
		data, newly = Progress.recordClear(data, "Iga2Shin")
		expect(newly).toEqual({ STAGE_ID })
		expect(SelectionRules.checkStageId(STAGE_ID, data.unlocked)).toBe(nil)
		-- リザルトの「新しく開放」の行（順番と名前は定義から）
		local ResultMessage = require("./ResultMessage")
		expect(ResultMessage.stageName(STAGE_ID)).toBe("第3ステージ　甲賀の城 総攻め")
		-- 伊賀3 の勝利は、試験用ステージだった時と違ってクリアに残る。次の伊賀4 が開く（#458）
		data, newly = Progress.recordClear(data, STAGE_ID)
		expect(newly).toEqual({ "Iga4" })
		expect(data.cleared).toEqual({ "Iga1", "Iga2Shin", STAGE_ID })
		expect(data.unlocked).toEqual({ "Iga1", "Iga2Shin", STAGE_ID, "Iga4" })
		-- 伊賀3 が本編に入る前に伊賀2 までクリアした人の保存データ（伊賀3 の開放は書かれていない）。保存の形は変えずに、
		-- 読んだ時にクリア済みのステージの次を開く（Progress.normalize）
		local mae = { version = 1, unlocked = { "Iga1", "Iga2Shin" }, cleared = { "Iga1", "Iga2Shin" } }
		local yonda = Progress.normalize(mae) :: Progress.Data
		expect(yonda.version).toBe(1)
		expect(yonda.cleared).toEqual({ "Iga1", "Iga2Shin" })
		expect(yonda.unlocked).toEqual({ "Iga1", "Iga2Shin", STAGE_ID })
		-- 伊賀1 だけクリアした人には開かない
		local ichi = Progress.normalize({ version = 1, unlocked = { "Iga1", "Iga2Shin" }, cleared = { "Iga1" } })
		expect((ichi :: Progress.Data).unlocked).toEqual({ "Iga1", "Iga2Shin" })
	end
)

test(
	"連合のクラン（rengo）は伊賀3 の味方軍の風魔と、敵軍の風魔（倒せない強敵。#249）だけ。外すと、風魔の 3 人は味方軍の部隊の将に、狐白の体の強敵は敵軍の部隊の将にできない",
	function()
		for id, item in Stages.definitions do
			-- 伊賀4 の骨組み（#362）の連合は Iga4.spec.luau
			if id ~= STAGE_ID and id ~= "Iga4" then
				expect(item.rengo).toBe(nil)
			end
			-- 軍のクランは、どのステージでも今までどおり通る
			expect(Stages.joninClanKa(item, "Mikatagun", item.clan)).toBe(true)
			expect(Stages.joninClanKa(item, "Tekigun", item.tekigun)).toBe(true)
		end
		-- 敵軍の風魔は、4 段の倒せない強敵（狐白の体。#249）のため
		expect(stage.rengo).toEqual({ mikatagun = { "Fuma" }, tekigun = { "Fuma" } })
		expect(Stages.joninClanKa(stage, "Mikatagun", "Fuma")).toBe(true)
		expect(Stages.joninClanKa(stage, "Mikatagun", "Koga")).toBe(false)
		expect(Stages.joninClanKa(stage, "Tekigun", "Fuma")).toBe(true)
		expect(Stages.joninClanKa(stage, "Tekigun", "Iga")).toBe(false)
		expect(Stages.joninClanKa(stage, "Tekigun", "Koga")).toBe(true)
		expect(Stages.joninClanKa(stage, "Tekigun", "Iga")).toBe(false)
		-- 伊賀1 では、風魔は敵軍だけ
		local iga1 = Stages.get("Iga1") :: Stages.Stage
		expect(Stages.joninClanKa(iga1, "Mikatagun", "Fuma")).toBe(false)
		-- 連合を外した定義では、クランの検査に 3 人と、敵軍の倒せない強敵（#249）が掛かる（ほかの問題は出ない）
		local hazushita = table.clone(stage)
		hazushita.rengo = nil
		local problems = Haichi.validate(haichi, hazushita)
		table.sort(problems)
		expect(problems).toEqual({
			"部隊 MikataAtoza の上忍 Atoza のクランが Mikatagun のクランと違う",
			"部隊 MikataAun の上忍 Aun のクランが Mikatagun のクランと違う",
			"部隊 MikataKarma の上忍 Karma のクランが Mikatagun のクランと違う",
			"部隊 TekiNise の上忍 KariKohakuJo のクランが Tekigun のクランと違う",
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
		-- 軍団の帳簿が組める。画面の両軍総兵力に数える将の軍団は、味方 7（配置兵の 3 倍 = 予備兵 2 倍込み）と、開始時から
		-- いる敵の将 7 人（咲耶・於兎・宇迦・門の前の将 3 人・二の丸番。#367。前は咲耶だけで、ほかは出た時に足した）。
		-- 岩爺は首領になったので（#265）、率いていた 180 は本丸の守備（首領の軍団）で、総兵力に数えない（前は 120 + 180 の 3 倍）
		local state, problems = Gundan.forStage(STAGE_ID)
		expect(problems).toEqual({})
		expect(Gundan.shokiOf(state :: Gundan.State, "Mikatagun")).toBe((1600 - 200) * (1 + Config.Gundan.YobiheiRate))
		-- 敵軍は開始時の兵力の倍率 2（#321。咲耶 120 → 240）。おえん（#270。兵 60）は 5 段の奥曲輪の大伏兵で出る待つ部隊に
		-- なったので（#343）、ほかの待つ将と同じく、出るまでは総兵力に数えない（前は開始時から大手曲輪にいて 120 + 60）
		expect(Haichi.bairitsuOf(STAGE_ID, "Tekigun")).toBe(2)
		expect(Haichi.bairitsuOf(STAGE_ID, "Mikatagun")).toBe(1)
		-- 開始時からいる将の配置兵は 咲耶 120 + 於兎 80 + 宇迦 80 + 門の前の将 100 × 3 + 二の丸番 100 = 680（#367。開始時の
		-- 敵軍の総兵力は 720 → 4080。味方軍は 4200 のまま。段が進んだ後の合計は前と同じ）
		expect(Gundan.shokiOf(state :: Gundan.State, "Tekigun")).toBe(680 * 2 * (1 + Config.Gundan.YobiheiRate))
	end
)

test(
	"敵軍は甲賀。岩爺は敵軍の首領で本丸（敵軍の本陣）から出て部隊を率いず、率いていた兵は本丸の守備に残る（#265）。咲耶は東曲輪の防衛の将で、仮の将 5 人は開始時から門の外にいる（#367。於兎・宇迦は竹林・沢を守り、門の前の将 3 人は持ち場で待つ。狐白は置かない）",
	function()
		local tekiJonin: { [string]: Haichi.Butai } = {}
		for _, butai in haichi.butai do
			local jonin = butai.jonin
			if butai.gun == "Tekigun" and jonin then
				tekiJonin[jonin] = butai
				local character = Characters.get(jonin) :: Characters.Character
				-- 4 段の倒せない強敵（#249）だけは狐白の体で風魔（敵軍の連合のクラン）
				expect(character.clan).toBe(if jonin == "KariKohakuJo" then "Fuma" else "Koga")
				expect(character.kari).toBe(true)
			end
		end
		-- 岩爺は部隊の将でない（首領は本陣から出す。Haichi.validate）。顔ぶれには、本丸にとどまる敵軍の首領として 1 回だけ入る
		expect(tekiJonin.KariGanziJo).toBe(nil)
		expect(Haichi.honjinOf(haichi, "Tekigun")).toBe("Honmaru")
		local Jonin = require("./Jonin")
		local ganzi = {}
		for _, entry in Jonin.entriesOf(haichi, stage) do
			if entry.id == "KariGanziJo" then
				table.insert(ganzi, entry)
			end
		end
		-- 首領の岩爺は、名前のある敵将と同じ強さの組で全体に 1.2 倍速い（#426）。ステージには書かず、敵軍の名前のある首領の
		-- 既定の組（Stats 節の TsuyosaKihon。#483）で付く。味方軍の首領には組を書かない
		expect(ganzi).toEqual({
			{
				id = "KariGanziJo",
				gun = "Tekigun",
				butai = nil,
				shuryo = true,
				kyoten = "Honmaru",
				tsuyosa = "Binsoku",
			} :: any,
		})
		expect(stage.shuryoTsuyosa).toBe(nil)
		expect(stage.tochaku).toBe(nil)
		expect(Characters.senjoNameOf("KariGanziJo", "Tekigun", true)).toBe("敵首領 岩爺")
		-- 岩爺が率いていた兵 180 は、将のいない本丸の守備の 2 隊目として残る。所属の拠点兵は先に書いた本丸の守備 100。
		-- どちらも首領の軍団（軍団長は岩爺）。兵は敵軍の倍率 2（#321）で 360 と 200
		local honmaru = {}
		for _, butai in haichi.butai do
			if butai.kyoten == "Honmaru" then
				expect(butai.gun).toBe("Tekigun")
				expect(butai.jonin).toBe(nil)
				expect(butai.hoshin).toBe("Boei")
				expect(butai.machi).toBe(nil)
				table.insert(honmaru, `{butai.id}:{Haichi.heisuOf(STAGE_ID, butai.id)}`)
			end
		end
		expect(honmaru).toEqual({ "TekiHonmaru:45", "TekiGanziJo:360" })
		expect(Haichi.shozokuButaiOf(haichi.butai).Honmaru).toBe("TekiHonmaru")
		local chobo = (Gundan.forStage(STAGE_ID)) :: Gundan.State
		for _, id in { "TekiHonmaru", "TekiGanziJo" } do
			local gundan = Gundan.ofButai(chobo, id) :: Gundan.Gundan
			expect(gundan.kind).toBe("Shuryo")
			expect(gundan.jonin).toBe("KariGanziJo")
			expect(gundan.kyoten).toBe("Honmaru")
		end
		expect(tekiJonin.KariSakuyaJo.kyoten).toBe("HigashiKuruwa")
		expect(tekiJonin.KariSakuyaJo.machi).toBe(nil)
		local JIBUN_NO_KARADA = { KariOto = "KariOto", KariUka = "KariUka", KariKogaBan2 = "Konga" }
		-- 6 段の衝車を壊しに来る隊の将はイズナの体（#250）
		expect(Stages.karadaOf(STAGE_ID).KariKogaBan4).toBe("Izuna")
		expect(JoninKarada.scaleOf("KariKogaBan4", "Izuna")).toBe(1)
		-- おえんも自分の型紙で、大きくしない（#250）
		expect(Stages.karadaOf(STAGE_ID).KariOen).toBe("KariOen")
		expect(JoninKarada.scaleOf("KariOen", "KariOen")).toBe(1)
		local machi = 0
		for _, id in { "KariOto", "KariUka", "KariKogaBan1", "KariKogaBan2", "KariKogaBan3" } do
			machi += 1
			local butai = tekiJonin[id]
			-- 5 人とも開始時から戦場にいる（待つ部隊でない。#367 の本人の依頼 2026-12-06）。於兎と宇迦は拠点の中心で守り、
			-- 門の前の将 3 人は持ち場（deruZure の場所）で待って、段の効果で動き出す（mochiba）
			expect(butai.machi).toBe(nil)
			if id == "KariOto" or id == "KariUka" then
				expect(butai.mochiba).toBe(nil)
				expect(butai.deruZure).toBe(nil)
			else
				expect(butai.mochiba).toBe(true)
				expect(butai.deruZure ~= nil).toBe(true)
			end
			-- 門の前の将 3 人は再起しない。於兎と宇迦は 1 回だけ再出撃する（#366。再起先は守っていた拠点、無ければ門の内の曲輪）
			if id == "KariOto" or id == "KariUka" then
				expect(butai.saikiNashi).toBe(nil)
				expect(butai.saikiKaisu).toBe(1)
				expect(butai.saikiSaki).toEqual(
					if id == "KariOto" then { "NishiTake", "NishiKuruwa" } else { "HigashiSawa", "HigashiKuruwa" }
				)
			else
				expect(butai.saikiNashi).toBe(true)
				expect(butai.saikiKaisu).toBe(nil)
				expect(butai.saikiSaki).toBe(nil)
			end
			-- 門の外の拠点にいる（門が閉じていても、プレイヤーが着ける）
			expect(SOTO[butai.kyoten]).toBe(true)
			-- 於兎と宇迦は自分の型紙、大手門の前の将はコンガの型紙（#250）。搦手門と水門の前の将は甲賀の下忍の型紙を
			-- 借りる。型紙を組めていない時の体は 5 人とも甲賀の下忍
			expect(Stages.karadaOf(STAGE_ID)[id]).toBe(JIBUN_NO_KARADA[id])
			expect(JoninKarada.kariKaradaOf(id, "Tekigun")).toBe("GeninKoga")
			-- 於兎・宇迦・コンガ（大手番）は人物の組、名の無い搦手番・水門番は名の無い甲賀の上忍の組（#324）
			local KUMI = { KariOto = "Oto", KariUka = "Uka", KariKogaBan2 = "Konga" }
			expect(TaihiSerifu.kumiNameOf(id)).toBe(KUMI[id] or "Koga")
		end
		expect(machi).toBe(5)
		-- 門の前の将 3 人は攻略の部隊（動き出した後の方針。持ち場で待つ間は使わない）。2 段の於兎・宇迦は、拠点（竹林・沢）を
		-- 守る防衛の部隊（#320。前は攻略で、連合の本陣の方へ出ていって孤立した）
		for _, id in { "KariKogaBan1", "KariKogaBan2", "KariKogaBan3" } do
			expect(tekiJonin[id].hoshin).toBe("Koryaku")
			expect(tekiJonin[id].yusen).toBe(nil)
		end
		for _, id in { "KariOto", "KariUka" } do
			expect(tekiJonin[id].hoshin).toBe("Boei")
			expect(tekiJonin[id].yusen).toBe(nil)
		end
		expect(tekiJonin.KariOto.kyoten).toBe("NishiTake")
		expect(tekiJonin.KariUka.kyoten).toBe("HigashiSawa")
		-- 狐白の体の人物は、4 段の倒せない強敵（#249）だけ
		for _, id in stage.npcs do
			expect(Characters.honninOf(id) ~= "KariKohaku" or id == "KariKohakuJo").toBe(true)
		end
		-- 開始時に孤立している拠点は無い（門は兵站線を切らない）
		expect(haichi.koritsuKa).toBe(nil)
	end
)

test(
	"甲賀の城の岩爺・咲耶は伊賀2 と同じ人物で、体・型・はめの見張り・動き・顔・退避の台詞の組が同じ。味方の 4 人も伊賀2 と同じ体・同じ型（#332）",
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
			-- 部隊の将としても、伊賀2 の付いてくる人物と同じ人物の型（通常の 2 段とチャージ）を同じ口から読む（#332。型の表は
			-- Kata 節の MikataKojin の 1 つだけ。上忍の共通の型では戦わない。細かい検査は MikataKojin.spec.luau）。
			-- 敵軍の将の入れ物（Kojin）とはめの見張りには入れず、無双乱舞は持たない
			expect(kojin[id]).toBe(nil)
			expect(hamari[id]).toBe(nil)
			local ichiran = Kata.listOf(false, nil, id)
			expect(ichiran).toEqual(Tsuiju.kataListOf(id))
			expect(#ichiran).toBe(3)
			for _, entry in ichiran do
				expect(entry.def).toBe((Config.Kata.MikataKojin :: any)[id][entry.id])
				expect(entry.def.MusouHatsudo).toBe(nil)
				expect(Ugoki.kataMeiOf(id, entry.id)).toBe(entry.id)
			end
			-- 退避の台詞は、人物の行は名の無い伊賀の上忍の組のままで、伊賀3 だけ人物の組（#328）
			expect(TaihiSerifu.kumiNameOf(id)).toBe("Iga")
			expect(TaihiSerifu.kumiNameOf(id, nil, "Iga2Shin")).toBe("Iga")
			expect(TaihiSerifu.kumiNameOf(id, nil, STAGE_ID)).toBe(`{string.sub(id, 5)}Iga3`)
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
	"奥曲輪（#340）: 拠点は 14。三の丸の曲輪 3 つと二の丸門の間に、西の馬出し・中の櫓台・東の蔵屋敷（80 × 80・敵軍）が東西に並び、つながりは 17 本。拠点の範囲は重ならず、門の線にかからない。井楼は中の櫓台の北寄り、二丸番はその先に出て、門の脇の櫓とも重ならない",
	function()
		expect(#haichi.kyoten).toBe(14)
		local oku = { OkuNishi = "西の馬出し", OkuNaka = "中の櫓台", OkuHigashi = "東の蔵屋敷" }
		local mita = 0
		for _, item in haichi.kyoten do
			if oku[item.id] then
				mita += 1
				expect({ item.name, item.gun, item.honjin } :: { any }).toEqual({ oku[item.id], "Tekigun", false })
			end
		end
		expect(mita).toBe(3)
		expect(mejirushi.kyoten.OkuNishi).toEqual({ x = -110, z = -100, sizeX = 80, sizeZ = 80 })
		expect(mejirushi.kyoten.OkuNaka).toEqual({ x = 0, z = -90, sizeX = 80, sizeZ = 80 })
		expect(mejirushi.kyoten.OkuHigashi).toEqual({ x = 110, z = -100, sizeX = 80, sizeZ = 80 })
		-- 大手曲輪だけ南へ 15 寄せた。西曲輪・東曲輪は動かしていない
		expect(mejirushi.kyoten.OteKuruwa).toEqual({ x = 0, z = 5, sizeX = 90, sizeZ = 90 })
		expect(mejirushi.kyoten.NishiKuruwa).toEqual({ x = -220, z = -30, sizeX = 90, sizeZ = 90 })
		expect(mejirushi.kyoten.HigashiKuruwa).toEqual({ x = 215, z = -30, sizeX = 90, sizeZ = 90 })
		-- 拠点の範囲どうしは 10 以上離れ、門の線（壁の真ん中）から 5 以上離れる
		local ids: { string } = {}
		for id in mejirushi.kyoten do
			table.insert(ids, id)
		end
		table.sort(ids)
		expect(#ids).toBe(14)
		local chikai = math.huge
		for i, a in ids do
			local ka = mejirushi.kyoten[a]
			for j, b in ids do
				if i < j then
					local kb = mejirushi.kyoten[b]
					local dx = math.abs(ka.x - kb.x) - (ka.sizeX + kb.sizeX) / 2
					local dz = math.abs(ka.z - kb.z) - (ka.sizeZ + kb.sizeZ) / 2
					local aida = math.max(dx, dz)
					if aida < 10 then
						error(`拠点 {a} と {b} の範囲の間が {aida}`)
					end
					chikai = math.min(chikai, aida)
				end
			end
			for _, mon in monList do
				local aida = math.abs(ka.z - mon.z) - ka.sizeZ / 2
				if aida < 5 then
					error(`拠点 {a} の範囲が門 {mon.id} の線から {aida}`)
				end
			end
		end
		-- いちばん近いのは、大手曲輪と中の櫓台の 10
		expect(chikai).toBe(10)
		-- つながり 17 本（前の 12 本から、大手曲輪—二の丸を中の櫓台—二の丸に替えて、奥曲輪の 5 本を足した）。構成と目印で同じ
		local function narabiOf(list: { any }): { string }
			local keys: { string } = {}
			for _, item in list do
				table.insert(keys, Haichi.pairKey(item.kyotenA, item.kyotenB))
			end
			table.sort(keys)
			return keys
		end
		local kitai: { string } = {}
		for _, pair in
			{
				{ "RengoJin", "ZensenJin" },
				{ "RengoJin", "NishiTake" },
				{ "RengoJin", "HigashiSawa" },
				{ "NishiTake", "NishiKuruwa" },
				{ "ZensenJin", "OteKuruwa" },
				{ "HigashiSawa", "HigashiKuruwa" },
				{ "NishiKuruwa", "OteKuruwa" },
				{ "HigashiKuruwa", "OteKuruwa" },
				{ "NishiKuruwa", "OkuNishi" },
				{ "OteKuruwa", "OkuNaka" },
				{ "HigashiKuruwa", "OkuHigashi" },
				{ "OkuNishi", "OkuNaka" },
				{ "OkuHigashi", "OkuNaka" },
				{ "OkuNaka", "Ninomaru" },
				{ "Ninomaru", "NinoNishi" },
				{ "Ninomaru", "NinoHigashi" },
				{ "Ninomaru", "Honmaru" },
			}
		do
			table.insert(kitai, Haichi.pairKey(pair[1], pair[2]))
		end
		table.sort(kitai)
		expect(#kitai).toBe(17)
		expect(narabiOf(haichi.tsunagari)).toEqual(kitai)
		expect(narabiOf(mejirushi.tsunagari)).toEqual(kitai)
		-- 西・東の曲輪から奥曲輪への道は、曲輪の真北へ出て、奥曲輪の通り（z -100）で折れる
		for _, item in mejirushi.tsunagari do
			local key = Haichi.pairKey(item.kyotenA, item.kyotenB)
			if key == Haichi.pairKey("NishiKuruwa", "OkuNishi") then
				expect(item.keiyuten).toEqual({ { x = -220, z = -100 } })
			elseif key == Haichi.pairKey("HigashiKuruwa", "OkuHigashi") then
				expect(item.keiyuten).toEqual({ { x = 215, z = -100 } })
			end
		end
		-- 二の丸門をくぐるのは、中の櫓台—二の丸
		local ninomaruMon = monOfTsunagari("OkuNaka", "Ninomaru") :: Haichi.MonIchi
		expect(ninomaruMon.id).toBe("NinomaruMon")
		expect(monOfTsunagari("OteKuruwa", "OkuNaka")).toBe(nil)
		-- 守備は曲輪と同じ数（配置 22.5。敵軍の倍率 2 で 45。#388）
		local shubi: { [string]: string } = {}
		for _, butai in haichi.butai do
			if oku[butai.kyoten] and butai.jonin == nil then
				shubi[butai.id] = `{butai.kyoten}:{butai.hoshin}:{Haichi.heisuOf(STAGE_ID, butai.id)}`
			end
		end
		expect(shubi).toEqual({
			TekiOkuNishi = "OkuNishi:Boei:45",
			TekiOkuNaka = "OkuNaka:Boei:45",
			TekiOkuHigashi = "OkuHigashi:Boei:45",
		})
		expect(Haichi.heisuOf(STAGE_ID, "TekiNishi")).toBe(45)
		expect(Haichi.heisuOf(STAGE_ID, "TekiOte")).toBe(45)
		-- 6 段の衝車は中の櫓台の範囲の北寄り（北の縁から 18）。二丸番は衝車から門の方へ 25（中の櫓台の北の縁の先、門の線の手前 18）
		local seiro = Heiki.get(STAGE_ID, "Seiro") :: Heiki.Teigi
		local naka = mejirushi.kyoten.OkuNaka
		expect({ seiro.kyoten, seiro.x, seiro.z, seiro.dan } :: { any }).toEqual({ "OkuNaka", 0, -112, "Ninomaru" })
		expect(seiro.z - (naka.z - naka.sizeZ / 2)).toBe(18)
		local ban4 = butaiOf("TekiBan4")
		local zure = ban4.deruZure :: { x: number, z: number }
		expect({ ban4.kyoten, naka.x + zure.x, naka.z + zure.z } :: { any }).toEqual({ "OkuNaka", 0, -137 })
		expect(seiro.z - (naka.z + zure.z)).toBe(25)
		expect((naka.z + zure.z) - ninomaruMon.z).toBe(18)
		-- 7 部隊とも、6 段の衝車を守りに来る（どの戦線の並びにも中の櫓台がある）
		for _, id in
			{ "MikataKarma", "MikataRei", "MikataYui", "MikataAtoza", "MikataAun", "MikataAnne", "MikataShion" }
		do
			expect(Heiki.mamoruKa(seiro, butaiOf(id).sensen)).toBe(true)
		end
		-- 門の脇の櫓（#311）は、拠点の範囲から 5 以上離れている
		for _, yagura in Heiki.yaguraListOf(STAGE_ID) do
			for id, k in mejirushi.kyoten do
				local dx = math.abs(yagura.x - k.x) - k.sizeX / 2
				local dz = math.abs(yagura.z - k.z) - k.sizeZ / 2
				if math.max(dx, dz) < 5 + 5.04 then
					error(`櫓 {yagura.id} が拠点 {id} の範囲に近い`)
				end
			end
		end
	end
)

test(
	"同じ線に並べる決まりと閉じている間に止める軍は、ほかのステージの門を変えない（門が 1 つの線の壁は今までどおり）",
	function()
		local kazu = 0
		for stageId, item in Haichi.definitions do
			local mon = if item.shikenMejirushi then item.shikenMejirushi.mon else nil
			-- 伊賀4 の骨組み（#362）の門は、伊賀3 と同じ決まり（同じ線に並ぶ・味方軍を止める）を使う。Iga4.spec.luau
			if stageId == STAGE_ID or stageId == "Iga4" or not item.shikenMejirushi or not mon then
				continue
			end
			for _, ichi in mon do
				kazu += 1
				-- 伊賀2 の三の門の壁には、西に抜け道の門を並べた（#334。同じ線の決まりを使う。閉じている間に両軍を止めるのは
				-- 抜け道の門だけ）。この 2 つは下で確かめ、ほかの門は今までどおり
				if ichi.id == "Mon3" or ichi.id == "NukeMon" then
					local aite = if ichi.id == "Mon3" then "NukeMon" else "Mon3"
					for _, tonari in mon do
						expect(Mon.onajiSen(ichi, tonari)).toBe(tonari.id == aite)
					end
					expect(ichi.tojiTomeru ~= nil).toBe(ichi.id == "NukeMon")
					continue
				end
				expect(ichi.tojiTomeru).toBe(nil)
				for _, tonari in mon do
					expect(Mon.onajiSen(ichi, tonari)).toBe(false)
				end
				local sizeX = item.shikenMejirushi.kukakuSizeX
				expect(Mon.kabeOf(ichi, sizeX, mon)).toEqual(Mon.kabeOf(ichi, sizeX))
				expect({ Mon.hashiOf(ichi, sizeX, mon) }).toEqual({ -sizeX / 2, sizeX / 2 })
			end
		end
		expect(kazu).toBe(7)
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
	"段は 7 つ（#340）。前線の陣 → 奇襲の 2 人 → 攻城兵器 3 つを守り切る（#244。外の門 3 つが開く）→ 三の丸の 3 拠点 → 奥曲輪の 3 拠点（二丸番が動き出す）→ 二の丸の 3 拠点のうち 2 つ（本丸門）→ 岩爺で、敵軍の首領を討ち取った勝ち",
	function()
		local ids = {}
		for _, dan in teigi.dan do
			table.insert(ids, dan.id)
			expect(Serifu.textOf(dan.mokuhyo) ~= nil).toBe(true)
		end
		expect(ids).toEqual({ "Kaisen", "Kishu", "Kojo", "Sannomaru", "Okukuruwa", "Ninomaru", "Honmaru" })
		expect(Serifu.textOf("DankaiIga3Okukuruwa")).toBe("奥曲輪を落とせ！")
		expect(teigi.shori).toBe("TekigunShuryoGekiha")
		expect(Shohai.isVictory(teigi.shori)).toBe(true)
		expect(Dankai.kachiTomeru(STAGE_ID)).toBe(true)
		-- 効果は門を開ける・待つ部隊を出す・持ち場で待つ部隊を動き出させる（#367）・返り討ちの士気（#248）だけ。5 つの門を
		-- 1 回ずつ開け、待つ部隊を 1 回ずつ出し、持ち場で待つ部隊を 1 回ずつ動き出させる
		local aketa: { string } = {}
		local dashita: { string } = {}
		local ugokashita: { string } = {}
		local sonota: { string } = {}
		for _, dan in teigi.dan do
			for _, koka in dan.koka or {} do
				if koka.shurui == "MonAkeru" then
					table.insert(aketa, `{dan.id}:{koka.mon}`)
				elseif koka.shurui == "Shutsugen" then
					for _, id in koka.butai or {} do
						table.insert(dashita, `{dan.id}:{id}`)
					end
				elseif koka.shurui == "Ugokidasu" then
					for _, id in koka.butai or {} do
						table.insert(ugokashita, `{dan.id}:{id}`)
					end
				elseif koka.shurui == "HikeiTsukau" then
					table.insert(sonota, `{dan.id}:{koka.shurui}:{table.concat(koka.jonin or {}, ",")}:{koka.hikei}`)
				elseif koka.shurui == "ShikiAgeru" then
					table.insert(sonota, `{dan.id}:{koka.shurui}:{koka.gun}`)
				else
					error(`伊賀3 の段 {dan.id} に、門と出現のほかの効果 {koka.shurui} がある`)
				end
			end
		end
		expect(aketa).toEqual({
			"Kojo:KarameteMon",
			"Kojo:OteMon",
			"Kojo:SuiMon",
			-- 二の丸門は 6 段の衝車が開ける（#245）。段の効果は、窓口で段を飛ばした時のために 6 段に残してある
			"Ninomaru:NinomaruMon",
			"Ninomaru:HonmaruMon",
		})
		-- 段の効果で出すのは、4 段の倒せない強敵だけ（#367。於兎・宇迦・門の前の将 3 人・二丸番は開始時からいる。前は
		-- 1 段・2 段・5 段の効果で出した。おえんと囲みの頭は窮地が出す）
		expect(dashita).toEqual({ "Kojo:TekiNise" })
		-- 持ち場で待つ部隊は、前に出していた段で動き出す（門の前の将 3 人は 2 段、二丸番は 5 段が済んだ時。#340）
		expect(ugokashita).toEqual({
			"Kishu:TekiBan1",
			"Kishu:TekiBan2",
			"Kishu:TekiBan3",
			"Okukuruwa:TekiBan4",
		})
		local mochibaButai = {}
		for _, butai in haichi.butai do
			if butai.mochiba then
				table.insert(mochibaButai, butai.id)
			end
		end
		expect(mochibaButai).toEqual({ "TekiBan1", "TekiBan2", "TekiBan3", "TekiBan4" })
		-- 開戦の段の効果は無い。2 段は、済む時にまだ発動していない窮地（令・紫苑の囲み）を起こす（於兎と宇迦が 1 段のうちに
		-- 倒されていても飛ばない。#343 の共通の欄）
		expect((Dankai.danOf(STAGE_ID, "Kaisen") :: Dankai.Dan).koka).toBe(nil)
		expect((Dankai.danOf(STAGE_ID, "Kishu") :: Dankai.Dan).kyuchiOkosu).toBe(true)
		expect((Dankai.danOf(STAGE_ID, "Sannomaru") :: Dankai.Dan).koka).toBe(nil)
		-- 於兎の伏兵の秘計を使う効果は、窮地（#339。段の表の kyuchi）に置き換えて外した
		expect(sonota).toEqual({ "Kishu:ShikiAgeru:Mikatagun" })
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
		-- 3 段は攻城兵器（#244。Heiki.luau）。門の前の将 3 人を倒しても済まない（門は開かない）。対象は、まだ働いていない
		-- 兵器の戦線の拠点（竹林・前線の陣・沢）で、働いた兵器の拠点から外れる。3 つとも働いたら済む
		expect((Dankai.imaOf(state) :: Dankai.Dan).joken).toEqual({
			shurui = "HeikiZenin",
			heikiList = { "Tosekiki", "Shosha", "Hiyadai" },
		})
		for _, id in { "KariKogaBan1", "KariKogaBan2", "KariKogaBan3" } do
			Dankai.okiru(state, id)
		end
		expect(Dankai.susumu(state, false).sunda).toEqual({})
		expect(Dankai.nokoriOf(state)).toEqual({ "Tosekiki", "Shosha", "Hiyadai" })
		expect(Dankai.taishoListOf(state)).toEqual({ "NishiTake", "ZensenJin", "HigashiSawa" })
		Dankai.hataraita(state, "Shosha")
		expect(Dankai.susumu(state, false).sunda).toEqual({})
		expect(Dankai.nokoriOf(state)).toEqual({ "Tosekiki", "Hiyadai" })
		expect(Dankai.taishoListOf(state)).toEqual({ "NishiTake", "HigashiSawa" })
		Dankai.hataraita(state, "Hiyadai")
		expect(Dankai.susumu(state, false).sunda).toEqual({})
		Dankai.hataraita(state, "Tosekiki")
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
		-- 5 段は奥曲輪（#340）。西の馬出し・中の櫓台・東の蔵屋敷の 3 つとも落とすと済む（順は問わない）
		expect((kekka.tsugi :: Dankai.Dan).id).toBe("Okukuruwa")
		expect((Dankai.imaOf(state) :: Dankai.Dan).joken).toEqual({
			shurui = "Seiatsu",
			kyotenList = { "OkuNishi", "OkuNaka", "OkuHigashi" },
		})
		expect(Dankai.taishoListOf(state)).toEqual({ "OkuNishi", "OkuNaka", "OkuHigashi" })
		Dankai.seiatsu(state, "OkuHigashi")
		Dankai.seiatsu(state, "OkuNishi")
		expect(Dankai.susumu(state, false).sunda).toEqual({})
		expect(Dankai.taishoListOf(state)).toEqual({ "OkuNaka" })
		Dankai.seiatsu(state, "OkuNaka")
		kekka = Dankai.susumu(state, false)
		expect(kekka.sunda).toEqual({ "Okukuruwa" })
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
		-- 最後の段の対象は敵軍の首領（#265）。条件は上忍の撃破と同じ書き方（JoninGekiha）
		expect((Dankai.imaOf(state) :: Dankai.Dan).joken).toEqual({
			shurui = "JoninGekiha",
			jonin = stage.shuryo.tekigun,
		})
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

-- 味方の部隊 id を、拠点 at の中にとどまっている部隊として判断する（yusen を渡すのは、優先の攻略目標を外す前だけ）。
-- 戦線の攻める先の並び（sensen。#243）は、HoshinService と同じくいつも渡す
local function handan(
	id: string,
	at: string,
	yusen: boolean,
	kyotenList: { Hoshin.Kyoten },
	tsunagariList: { Hoshin.Tsunagari },
	toji: { [string]: boolean }?
): Hoshin.Decision
	local butai = butaiOf(id)
	local ichi = mejirushi.kyoten[at]
	-- 門が開くまで攻めない戦線の拠点（sensenMon。#268）。HoshinService の sensenTojitaOf と同じく、閉じた門の拠点だけ渡す
	local tojita: { [string]: boolean }? = nil
	for kyoten, mon in butai.sensenMon or {} do
		if toji and toji[mon] then
			tojita = tojita or {}
			(tojita :: { [string]: boolean })[kyoten] = true
		end
	end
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
		sensen = butai.sensen,
		sensenTojita = tojita,
	}, kyotenList, tsunagariList, {})
end

local ZENBU = { KarameteMon = true, OteMon = true, SuiMon = true, NinomaruMon = true, HonmaruMon = true }
local SOTO_OCHITA = { ZensenJin = "Mikatagun", NishiTake = "Mikatagun", HigashiSawa = "Mikatagun" }
local SENSEN = {
	MikataKarma = { soto = "NishiTake", kuruwa = "NishiKuruwa", oku = "OkuNishi" },
	MikataRei = { soto = "NishiTake", kuruwa = "NishiKuruwa", oku = "OkuNishi" },
	MikataYui = { soto = "NishiTake", kuruwa = "NishiKuruwa", oku = "OkuNishi" },
	MikataAtoza = { soto = "ZensenJin", kuruwa = "OteKuruwa", oku = "OkuNaka" },
	MikataAun = { soto = "HigashiSawa", kuruwa = "HigashiKuruwa", oku = "OkuHigashi" },
	MikataAnne = { soto = "HigashiSawa", kuruwa = "HigashiKuruwa", oku = "OkuHigashi" },
	MikataShion = { soto = "HigashiSawa", kuruwa = "HigashiKuruwa", oku = "OkuHigashi" },
}

test(
	"開始時、味方の 7 部隊は 3 つの戦線に分かれて門の外の目標へ向かう。門が閉じている間は、門の向こうの拠点を目指さず、自分の戦線の拠点で待つ（#243）",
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
		-- 門の外の 3 拠点を落とした後。門が閉じている間は、落とした自分の戦線の拠点で待つ（閉じた門を抜けず、本陣へも戻らない。
		-- #243 の PM判断 2026-12-03 17:10 の do 1。前は攻める先が無いので本陣へ戻った）
		kyotenList, tsunagariList = hoshinNyuryoku(ZENBU, SOTO_OCHITA)
		for id, sensen in SENSEN do
			local decision = handan(id, sensen.soto, false, kyotenList, tsunagariList)
			expect(decision.kyoten).toBe(sensen.soto)
			expect(decision.next).toBe(nil)
			expect(decision.riyu).toBe("Shubi")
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
		-- 3 つの曲輪を落とした後。7 部隊は、自分の戦線の奥曲輪の拠点へ進む（#340。西 = 西の馬出し、大手 = 中の櫓台、
		-- 東 = 東の蔵屋敷。前は、二の丸門が開くまで大手曲輪で待った）。大手曲輪の攻めに加わっていた西・東の手は、大手曲輪から
		-- 自分の奥曲輪の拠点へ向かう
		for id, sensen in SENSEN do
			for _, at in { sensen.kuruwa, "OteKuruwa" } do
				local decision = handan(id, at, false, kyotenList, tsunagariList)
				expect({ decision.kyoten, decision.riyu } :: { any }).toEqual({ sensen.oku, "Koryaku" })
			end
		end
		local okukuruwa = table.clone(sannomaru)
		for _, id in { "OkuNishi", "OkuNaka", "OkuHigashi" } do
			okukuruwa[id] = "Mikatagun"
		end
		kyotenList, tsunagariList = hoshinNyuryoku(nakaToji, okukuruwa)
		-- 奥曲輪の 3 拠点を落とした後。二の丸門が開くまで、7 部隊とも中の櫓台（二の丸門の前）で待つ。西の手と東の手は、
		-- 馬出し・蔵屋敷から中の櫓台へ移る
		for id, sensen in SENSEN do
			local decision = handan(id, sensen.oku, false, kyotenList, tsunagariList)
			expect(decision.kyoten).toBe("OkuNaka")
			expect(decision.riyu).toBe(if sensen.oku == "OkuNaka" then "Shubi" else "Kikan")
			local tsuita = handan(id, "OkuNaka", false, kyotenList, tsunagariList)
			expect({ tsuita.kyoten, tsuita.riyu } :: { any }).toEqual({ "OkuNaka", "Shubi" })
		end
		-- 二の丸門が開けば、7 部隊とも二の丸へ（西の手と東の手も待たない。3 戦線が二の丸で 1 本になる）
		kyotenList, tsunagariList = hoshinNyuryoku({ HonmaruMon = true }, okukuruwa)
		for id, sensen in SENSEN do
			for _, at in { sensen.oku, "OkuNaka" } do
				local decision = handan(id, at, false, kyotenList, tsunagariList)
				expect({ decision.kyoten, decision.riyu } :: { any }).toEqual({ "Ninomaru", "Koryaku" })
			end
		end
	end
)

test(
	"大手門が開くまで、西・東の手は自分の曲輪から大手曲輪へ横から回らず、アトザは前線の陣で待つ（#268）",
	function()
		-- 欄の門は目印の門にある（Haichi.check は目印を見ないのでここで確かめる）
		for id in SENSEN do
			for _, mon in butaiOf(id).sensenMon or {} do
				local aru = false
				for _, ichi in mejirushi.mon or {} do
					aru = aru or ichi.id == mon
				end
				expect(`{id}:{mon}:{aru}`).toBe(`{id}:{mon}:true`)
			end
		end
		-- 投石機・火矢台が先に働いて搦手門・水門が開き、大手門だけ閉じている
		local toji = { OteMon = true, NinomaruMon = true, HonmaruMon = true }
		local kuruwa = table.clone(SOTO_OCHITA)
		kuruwa.NishiKuruwa = "Mikatagun"
		kuruwa.HigashiKuruwa = "Mikatagun"
		local kyotenList, tsunagariList = hoshinNyuryoku(toji, kuruwa)
		for id, sensen in SENSEN do
			-- 欄が無ければ、西・東の手は横の道で大手曲輪を攻める（直す前の動き）
			local mae = handan(id, sensen.kuruwa, false, kyotenList, tsunagariList)
			if sensen.kuruwa ~= "OteKuruwa" then
				expect(mae.kyoten).toBe("OteKuruwa")
			end
			local at = if sensen.kuruwa == "OteKuruwa" then sensen.soto else sensen.kuruwa
			local decision = handan(id, at, false, kyotenList, tsunagariList, toji)
			expect({ decision.kyoten, decision.riyu } :: { any }).toEqual({ at, "Shubi" })
		end
		-- 大手門が開けば、3 戦線とも大手曲輪へ
		local ake = { NinomaruMon = true, HonmaruMon = true }
		kyotenList, tsunagariList = hoshinNyuryoku(ake, kuruwa)
		for id, sensen in SENSEN do
			local at = if sensen.kuruwa == "OteKuruwa" then sensen.soto else sensen.kuruwa
			local decision = handan(id, at, false, kyotenList, tsunagariList, ake)
			expect({ decision.kyoten, decision.riyu } :: { any }).toEqual({ "OteKuruwa", "Koryaku" })
		end
	end
)

test(
	"後から出る門の前の将の部隊は、出た拠点が味方軍に落ちていればその場で攻める。於兎と宇迦は出た拠点を守り、連合の本陣へ出ていかない（#320）",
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
		for _, id in { "TekiBan1", "TekiBan2", "TekiBan3" } do
			local butai = butaiOf(id)
			-- 門の外の 3 拠点が味方軍に落ちた後に出たら、出た拠点の中で攻める（閉じた門は敵軍を止めないが、動かない）
			local naka = tekiHandan(id, SOTO_OCHITA)
			expect(naka.kyoten).toBe(butai.kyoten)
			expect(naka.next).toBe(nil)
			expect(naka.riyu).toBe("Koryaku")
		end
		for _, id in { "TekiOto", "TekiUka" } do
			local butai = butaiOf(id)
			-- 前線の陣だけが落ちた時（1 段が済んだ時）に出る於兎と宇迦は、竹林・沢にとどまって守る（#320。前は攻略で、
			-- 連合の本陣へ攻め上がった）
			local mamoru = tekiHandan(id, { ZensenJin = "Mikatagun" })
			expect(mamoru.kyoten).toBe(butai.kyoten)
			expect(mamoru.next).toBe(nil)
			expect(mamoru.riyu).toBe("Shubi")
			-- 出た拠点がもう味方軍に落ちていれば、その場で取り返しにかかる（よそへ出ていかない）
			local torikaesu = tekiHandan(id, SOTO_OCHITA)
			expect(torikaesu.kyoten).toBe(butai.kyoten)
			expect(torikaesu.next).toBe(nil)
			expect(torikaesu.riyu).toBe("Dakkai")
		end
	end
)

test(
	"門が開いた時に本陣にいる部隊（再編の後など）も、自分の戦線の曲輪へ向かう。戦線の並びを渡さなければ、前の決まりのとおり道のりが一番近い大手曲輪へそろって向かう（#243）",
	function()
		local kyotenList, tsunagariList = hoshinNyuryoku({ NinomaruMon = true, HonmaruMon = true }, SOTO_OCHITA)
		for id, sensen in SENSEN do
			local decision = handan(id, "RengoJin", false, kyotenList, tsunagariList)
			expect(decision.kyoten).toBe(sensen.kuruwa)
			expect(decision.next).toBe(sensen.soto)
			expect(decision.riyu).toBe("Koryaku")
			-- 並びの無い部隊の選び方は変えていない（欄の無い部隊は今までどおり）
			local butai = butaiOf(id)
			local ichi = mejirushi.kyoten.RengoJin
			local mae = Hoshin.decide({
				id = id,
				gun = butai.gun,
				position = { x = ichi.x, z = ichi.z },
				hoshin = butai.hoshin,
				tanto = butai.kyoten,
				kyoten = "RengoJin",
				mokutekiKyoten = nil,
				atKyoten = true,
				heisu = Haichi.heisuOf(STAGE_ID, id),
			}, kyotenList, tsunagariList, {})
			expect(mae.kyoten).toBe("OteKuruwa")
			expect(mae.next).toBe("ZensenJin")
		end
	end
)

test(
	"3 段の攻城兵器を壊しに来る 3 隊は、門の口の側の持ち場で開始時から待つ。兵器が拠点の範囲の外なら兵器を壊せる距離の内（持ち場で交戦になって動けなくても、兵器の耐久を減らせる）、範囲の中なら範囲の外（#244 の PM判断 2026-12-03 20:15・#367）",
	function()
		local function kyoriOf(ax: number, az: number, bx: number, bz: number): number
			return math.sqrt((ax - bx) ^ 2 + (az - bz) ^ 2)
		end
		local deru = {}
		for _, butai in haichi.butai do
			local heiki = if butai.heiki then Heiki.get(STAGE_ID, butai.heiki) else nil
			if not heiki then
				-- 兵器を壊しに来ない部隊は、今までどおり拠点の中心に出る（4 段の倒せない強敵だけは大手門をくぐった先。#249。
				-- 2 段の於兎も、守る竹林の中心に出る。#320）
				local zure = if butai.id == "TekiNise" then { x = 0, z = 25 } else nil
				expect(butai.deruZure).toEqual(zure)
				continue
			end
			-- 開始時から持ち場で待つ部隊（#367。前は待つ部隊で、段の効果で同じ場所に出た）
			expect({ butai.machi, butai.mochiba } :: { any }).toEqual({ nil, true } :: { any })
			local zure = butai.deruZure :: { x: number, z: number }
			local chushin = mejirushi.kyoten[butai.kyoten]
			local x, z = chushin.x + zure.x, chushin.z + zure.z
			table.insert(deru, `{butai.id}:{x},{z}`)
			local kyori = kyoriOf(x, z, heiki.x, heiki.z)
			local han = mejirushi.kyoten[heiki.kyoten]
			local heikiUchi = math.abs(heiki.x - han.x) <= han.sizeX / 2 and math.abs(heiki.z - han.z) <= han.sizeZ / 2
			if heikiUchi then
				-- 兵器が待つ拠点の範囲の中（火矢台）: 持ち場はその範囲の外で、兵器から 25 以上（#367 の PM判断 2026-12-06 13:45。
				-- 拠点を攻める味方の部隊と開始時から当たらない）。動き出してから兵器へ歩く
				expect(kyori >= 25).toBe(true)
			else
				-- 交戦した部隊は動かない（ButaiService）ので、出た所が、兵器を壊せる距離の内（余裕 5）
				expect(kyori <= Config.Heiki.KogekiKyori - 5).toBe(true)
			end
			-- 門の口の側（兵器より、その兵器が開ける門に近い）
			local mon: Haichi.MonIchi? = nil
			for _, hataraki in heiki.hataraki do
				for _, item in monList do
					if hataraki.shurui == "MonAkeru" and item.id == hataraki.mon then
						mon = item
					end
				end
			end
			local kuchi = mon :: Haichi.MonIchi
			expect(kyoriOf(x, z, kuchi.x, kuchi.z) < kyoriOf(heiki.x, heiki.z, kuchi.x, kuchi.z)).toBe(true)
			-- 門の線（壁）の外（南）で、区画の中
			expect(z > kuchi.z + Config.Mon.Atsusa).toBe(true)
			expect(math.abs(x) < (mejirushi.kukakuSizeX :: number) / 2).toBe(true)
			expect(math.abs(z) < (mejirushi.kukakuSizeZ :: number) / 2).toBe(true)
		end
		-- 二丸番は、中の櫓台の北の縁（z -130）の先・二の丸門の線（z -155）の手前（#340。前は 0,-125）
		expect(deru).toEqual({ "TekiBan1:-242,86", "TekiBan2:0,100", "TekiBan3:262,104", "TekiBan4:0,-137" })
		-- 待つ部隊でも持ち場で待つ部隊でもない部隊には書けない
		local utsushi = table.clone(haichi)
		utsushi.butai = table.clone(haichi.butai)
		for index, butai in utsushi.butai do
			if butai.id == "TekiZensen" then
				local kaeta = table.clone(butai)
				kaeta.deruZure = { x = 0, z = -30 }
				utsushi.butai[index] = kaeta
			end
		end
		expect(
			table.find(
				Haichi.validate(utsushi, stage),
				"部隊 TekiZensen の出る場所のずれ（deruZure）は、待つ部隊（machi）か持ち場で待つ部隊（mochiba）にしか書けない"
			) ~= nil
		).toBe(true)
	end
)

test(
	"出し直した兵器へ、壊しに来る 4 隊は同じ部隊 ID で出し直せる。兵は 200（配置 100 × 敵軍の倍率 2。#321）→ 120 → 72。将が倒れて兵が残る間は出し直せず、残りを敗走で外した後に出る（#267）",
	function()
		local state = Gundan.forStage(STAGE_ID) :: Gundan.State
		local mita = 0
		for _, heiki in Heiki.listOf(STAGE_ID) do
			local tai: { Haichi.Butai } = {}
			for _, butai in haichi.butai do
				if butai.heiki == heiki.id then
					table.insert(tai, butai)
				end
			end
			-- 兵器 1 つに、壊しに来る隊は 1 つ。敵軍の、将のいる持ち場で待つ部隊で、持ち場のずれがある（出し直しも同じ場所）
			expect(#tai).toBe(1)
			local entry = tai[1]
			-- 開始時から持ち場で待つ部隊（#367。帳簿には開始時からある）
			expect({ entry.gun, entry.mochiba } :: { any }).toEqual({ "Tekigun", true })
			expect(entry.machi).toBe(nil)
			-- 門の前の 3 隊は再起しない。二の丸番（イズナ）は 1 回だけ再起する（#366）
			local saikiSuru = entry.id == "TekiBan4"
			expect(entry.saikiNashi).toBe(if saikiSuru then nil else true)
			expect(entry.saikiKaisu).toBe(if saikiSuru then 1 else nil)
			expect(entry.jonin ~= nil and entry.deruZure ~= nil).toBe(true)
			local moto = Haichi.heisuOf(STAGE_ID, entry.id) :: number
			expect(moto).toBe(200)
			-- 将が倒れた。兵が残る間は再起待ちで、出し直せない（残りを片付ける）
			local gundan = Gundan.get(state, entry.id) :: Gundan.Gundan
			expect((Gundan.gekiha(state, entry.id, 100))).toBe("Saikimachi")
			expect(Gundan.dashinaosu(state, entry.id, entry.id, 60) ~= nil).toBe(true)
			-- 再起する隊は、再起を待つ間は戻るのを待つ（兵器の出し直しで出し直さない。Heiki.taiHandanOf の Matsu）。共通の秒で
			-- 再起し、2 回目の撃破でもう戻らない（予備兵を敗走の損耗にする）。再起しない隊は 1 回目からもう戻らない
			expect(Gundan.modoruMachiKa(gundan)).toBe(saikiSuru)
			if saikiSuru then
				expect(Gundan.saiki(state, entry.id, "OkuNaka", 100 + Config.Gundan.SaikiDelay, nil)).toBe(
					Config.Gundan.SaikiHealth
				)
				expect(gundan.jotai).toBe("Zoen")
				expect((Gundan.gekiha(state, entry.id, 190))).toBe("Saikimachi")
				expect(Gundan.dashinaosu(state, entry.id, entry.id, 60) ~= nil).toBe(true)
			end
			expect(Gundan.modoruMachiKa(gundan)).toBe(false)
			expect(gundan.yobihei).toBe(0)
			expect(Gundan.removeButai(state, entry.id, "Haiso")).toBe(moto)
			expect(gundan.jotai).toBe("Taijo")
			-- 退場した後は、壊された回数ぶん減らした兵で出し直せる。出し直した隊は、将が倒れたら残りが敗走する
			for kaisu, kitai in { 120, 72 } do
				local heisu = Heiki.dashiNaoshiTaiHeisuOf(moto, kaisu)
				expect(heisu).toBe(kitai)
				expect(Gundan.dashinaosu(state, entry.id, entry.id, heisu)).toBe(nil)
				expect(gundan.jotai).toBe("Kenzai")
				expect(gundan.heisu).toEqual({ [entry.id] = heisu })
				expect(gundan.gekihaHaiso).toBe(true)
				expect(gundan.dashinaoshi).toBe(kaisu)
				expect(Gundan.removeButai(state, entry.id, "Haiso")).toBe(heisu)
				expect((Gundan.gekiha(state, entry.id, 200 + kaisu))).toBe("Taijo")
			end
			mita += 1
		end
		expect(mita).toBe(4)
	end
)

test(
	"味方の 7 部隊は、自分の戦線の攻城兵器が守られている間、手前の拠点でなく兵器のそばで護衛する。兵器が済んだら拠点で待ち、手前の拠点を取り返されたら取り返しに行く（#244 の PM判断 2026-12-03 20:15・#346）",
	function()
		local kyotenList, tsunagariList = hoshinNyuryoku(ZENBU, SOTO_OCHITA)
		-- 守られている兵器の、手前の拠点 → 兵器の場所と名前（HeikiService.machiOf が HoshinService へ渡すのと同じ形）
		local machi: { [string]: Hoshin.Okimono } = {}
		for _, heiki in Heiki.listOf(STAGE_ID) do
			machi[heiki.kyoten] = { x = heiki.x, z = heiki.z, name = heiki.name }
		end
		-- 部隊 id を、位置 ichi にいる部隊として判断する（最後に着いた拠点は戦線の門の外の拠点）
		local function mamoruHandan(
			id: string,
			ichi: Hoshin.Point,
			hyo: { [string]: Hoshin.Okimono }?,
			kyoten: { Hoshin.Kyoten }
		): Hoshin.Decision
			local butai = butaiOf(id)
			local soto = SENSEN[id].soto
			local han = mejirushi.kyoten[soto]
			return Hoshin.decide({
				id = id,
				gun = butai.gun,
				position = { x = ichi.x, z = ichi.z },
				hoshin = butai.hoshin,
				tanto = butai.kyoten,
				kyoten = soto,
				mokutekiKyoten = nil,
				atKyoten = math.abs(ichi.x - han.x) <= han.sizeX / 2 and math.abs(ichi.z - han.z) <= han.sizeZ / 2,
				heisu = Haichi.heisuOf(STAGE_ID, id),
				sensen = butai.sensen,
				heikiMachi = hyo,
			}, kyoten, tsunagariList, {})
		end
		local torikaesareta, _ = hoshinNyuryoku(ZENBU, { ZensenJin = "Mikatagun", HigashiSawa = "Mikatagun" })
		local basho: { [string]: number } = {}
		for id, sensen in SENSEN do
			local chushin = mejirushi.kyoten[sensen.soto]
			local heiki = machi[sensen.soto]
			-- 手前の拠点から、兵器の場所へ（理由は護衛。札は「護衛 → {兵器の名前}」。#346）
			local decision = mamoruHandan(id, chushin, machi, kyotenList)
			expect(decision.kind).toBe("Butai")
			expect(decision.butai).toBe(nil)
			expect(decision.okimono).toEqual(heiki)
			-- 兵器の中心から、手前の拠点の側へ OkimonoTemae 離れた所（#291。兵器の箱に将の体が埋まらない）
			local temae = decision.position :: Hoshin.Point
			local kyori = math.sqrt((temae.x - heiki.x) ^ 2 + (temae.z - heiki.z) ^ 2)
			expect(math.abs(kyori - Config.Hoshin.OkimonoTemae) < 1e-6).toBe(true)
			expect(decision.riyu).toBe("Goei")
			basho[`{heiki.x},{heiki.z}`] = (basho[`{heiki.x},{heiki.z}`] or 0) + 1
			-- 兵器の場所に着いた後も、同じ判断のままとどまる（本陣へ戻らない）
			local tsuita = mamoruHandan(id, temae, machi, kyotenList)
			expect(tsuita.kind).toBe("Butai")
			expect(tsuita.position).toEqual(temae)
			-- 兵器が働いたか壊されたら（表が無くなったら）、兵器の場所から手前の拠点へ帰って待つ
			local modoru = mamoruHandan(id, heiki, nil, kyotenList)
			expect(modoru.kind).toBe("Kyoten")
			expect(modoru.kyoten).toBe(sensen.soto)
			expect(modoru.riyu == "Shubi" or modoru.riyu == "Kikan").toBe(true)
			-- 自分の戦線でない兵器だけが守られている間は、手前の拠点で待つ
			local hoka: { [string]: Hoshin.Okimono } = {}
			for kyotenId, point in machi do
				if kyotenId ~= sensen.soto then
					hoka[kyotenId] = point
				end
			end
			expect(mamoruHandan(id, chushin, hoka, kyotenList).kyoten).toBe(sensen.soto)
		end
		-- 西の手 3 部隊 → 投石機、大手 1 部隊 → 衝車、東の手 3 部隊 → 火矢台
		expect(basho).toEqual({ ["-244,110"] = 3, ["0,125"] = 1, ["312,200"] = 3 })
		-- 兵器が出た後に西の竹林を取り返されたら、西の手は兵器の場所から取り返しに行く（出し直しは拠点が味方軍のものの時だけ）
		for _, id in { "MikataKarma", "MikataRei", "MikataYui" } do
			local decision = mamoruHandan(id, machi.NishiTake, machi, torikaesareta)
			expect(decision.kind).toBe("Kyoten")
			expect(decision.kyoten).toBe("NishiTake")
			-- 本陣からつながっているので攻略（孤立していれば再接続）。どちらも西の竹林を取り返しに行く
			expect(decision.riyu == "Koryaku" or decision.riyu == "Saisetsuzoku").toBe(true)
		end
	end
)

-- 3 段の大手の、部隊のデータの動き（#346）。ButaiService.tick と同じ順（組を決める → 交戦していない部隊だけ進める。
-- 交戦の損害は数えない）を、本物の判断（Hoshin.decide）・進み方（Butai.step）・組の決め方（Kosen.match）で回す。
-- 衝車は初めから終わりまで守られている。アトザの部隊は、前線の陣の南で、落ちた陣の守備の残り（陣の範囲の外にいて敗走
-- しなかった隊。奪回で陣へ向かう）と交戦している。大手番の隊は出る場所（deruZure）から衝車へ向かう。
-- goei が true なら、護衛の判断のたびに HoshinService.goeiTsukeru と同じ扱い（Hoshin.goeiOf → 交戦を切り上げる・離したままに
-- する・交戦を始める）をする。false は #346 の前の動き。byo 秒の後の、アトザの部隊の衝車からの距離・交戦の相手・
-- 衝車のそば（GoeiHankei の内）に着いてからの一番遠い距離（着いていなければ nil）を返す
local function goeiSim(goei: boolean, byo: number): { kyori: number, aite: { [string]: boolean }, sobaSaidai: number? }
	local kyotenList, tsunagariList = hoshinNyuryoku(ZENBU, SOTO_OCHITA)
	local shosha = Heiki.get(STAGE_ID, "Shosha") :: Heiki.Teigi
	local okimono: Hoshin.Okimono = { x = shosha.x, z = shosha.z, name = shosha.name }
	local zensen = mejirushi.kyoten.ZensenJin
	local zure = butaiOf("TekiBan2").deruZure :: { x: number, z: number }
	type Tai = { butai: Butai.Butai, aite: { [string]: boolean } }
	local function tsukuru(id: string, x: number, z: number): Tai
		local entry = butaiOf(id)
		return {
			butai = {
				id = id,
				gun = entry.gun,
				position = { x = x, z = z },
				heisu = Haichi.heisuOf(STAGE_ID, id) or 1,
				shiki = 50,
				shikiHosei = 0,
				keiyuten = {},
				kyoten = "ZensenJin",
			},
			aite = {},
		}
	end
	local narabi = { "MikataAtoza", "TekiBan2", "TekiZensen" }
	local tai: { [string]: Tai } = {
		MikataAtoza = tsukuru("MikataAtoza", zensen.x, zensen.z + 60),
		TekiBan2 = tsukuru("TekiBan2", zensen.x + zure.x, zensen.z + zure.z),
		TekiZensen = tsukuru("TekiZensen", zensen.x, zensen.z + 30),
	}
	tai.MikataAtoza.aite.TekiZensen = true
	tai.TekiZensen.aite.MikataAtoza = true
	local function naka(kyotenId: string, at: Hoshin.Point): boolean
		local han = mejirushi.kyoten[kyotenId]
		return math.abs(at.x - han.x) <= han.sizeX / 2 and math.abs(at.z - han.z) <= han.sizeZ / 2
	end
	local function kyoriOf(id: string): number
		local at = tai[id].butai.position
		return math.sqrt((at.x - okimono.x) ^ 2 + (at.z - okimono.z) ^ 2)
	end
	-- 離したままにする相手（ButaiService の ridatsuOf と同じ。護衛の判断ごとに書き直す）
	local apart: { [string]: { [string]: boolean } } = {}
	local function kimeru(id: string)
		local butai, entry = tai[id].butai, butaiOf(id)
		local kyoten = butai.kyoten :: string
		local decision = Hoshin.decide({
			id = id,
			gun = butai.gun,
			position = butai.position,
			hoshin = entry.hoshin,
			tanto = entry.kyoten,
			kyoten = kyoten,
			mokutekiKyoten = butai.mokutekiKyoten,
			atKyoten = naka(kyoten, butai.position),
			heisu = butai.heisu,
			sensen = entry.sensen,
			sensenTojita = if entry.sensenMon then { OteKuruwa = true } else nil,
			heiki = if entry.heiki then { x = okimono.x, z = okimono.z } else nil,
			heikiMachi = if butai.gun == "Mikatagun" then { [shosha.kyoten] = okimono } else nil,
		}, kyotenList, tsunagariList, {})
		-- HoshinService の apply と同じ（つながりの経由点は、前線の陣の周りには無い）
		if decision.kind == "Kyoten" then
			local saki = decision.next or decision.kyoten :: string
			if decision.next or not naka(saki, butai.position) then
				local at = mejirushi.kyoten[saki]
				Butai.setMokutekichi(butai, { x = at.x, z = at.z }, {}, saki)
			else
				Butai.setMokutekichi(butai, nil)
			end
		elseif decision.kind == "Butai" then
			Butai.setMokutekichi(butai, decision.position)
		else
			Butai.setMokutekichi(butai, nil)
		end
		if not goei or decision.riyu ~= "Goei" then
			return
		end
		-- HoshinService.goeiTsukeru と同じ
		local aiteList: { Hoshin.GoeiAite } = {}
		for _, otherId in narabi do
			local other = tai[otherId]
			if other.butai.gun ~= butai.gun then
				table.insert(aiteList, {
					id = otherId,
					position = other.butai.position,
					kosen = tai[id].aite[otherId] == true,
				})
			end
		end
		local kekka = Hoshin.goeiOf(butai.position, decision.okimono :: Hoshin.Okimono, aiteList)
		if kekka.hanareru then
			for aiteId in tai[id].aite do
				tai[aiteId].aite[id] = nil
			end
			table.clear(tai[id].aite)
		end
		apart[id] = {}
		for _, aiteId in kekka.hanarete do
			apart[id][aiteId] = true
		end
		for _, aiteId in kekka.hajimeru do
			tai[id].aite[aiteId] = true
			tai[aiteId].aite[id] = true
		end
	end
	local dt = Config.Butai.MoveInterval
	local sobaSaidai: number? = nil
	for koma = 0, math.floor(byo / dt) do
		if koma % math.floor(Config.Hoshin.Interval / dt) == 0 then
			for _, id in narabi do
				kimeru(id)
			end
		end
		local units: { Kosen.Unit } = {}
		local engaged: { [string]: boolean } = {}
		for _, id in narabi do
			table.insert(units, { id = id, gun = tai[id].butai.gun, position = tai[id].butai.position })
			if next(tai[id].aite) ~= nil then
				engaged[id] = true
			end
		end
		for _, kumi in Kosen.match(units, engaged, Config.Kosen.StartDistance, apart).pairs do
			tai[kumi.a].aite[kumi.b] = true
			tai[kumi.b].aite[kumi.a] = true
		end
		for _, id in narabi do
			if next(tai[id].aite) == nil then
				Butai.step(tai[id].butai, Config.Butai.Speed, dt)
			end
		end
		local kyori = kyoriOf("MikataAtoza")
		if sobaSaidai or kyori <= Config.Hoshin.GoeiHankei then
			sobaSaidai = math.max(sobaSaidai or 0, kyori)
		end
	end
	return { kyori = kyoriOf("MikataAtoza"), aite = tai.MikataAtoza.aite, sobaSaidai = sobaSaidai }
end

test(
	"護衛（#346）: 衝車が出た時に離れた所で交戦していたアトザの部隊は、前は動かなかった。今は交戦を切り上げて衝車のそばへ行き、そばを離れずに大手番の隊と交戦する",
	function()
		-- 前（原因）: 交戦している部隊は動かない（ButaiService.tick）。判断は衝車の場所でも、陣の南で交戦したまま来ない
		local mae = goeiSim(false, 60)
		expect(mae.kyori > 200).toBe(true)
		expect(mae.aite).toEqual({ TekiZensen = true })
		expect(mae.sobaSaidai).toBe(nil)
		-- 今: 陣の守備の残りとの交戦を切り上げ、衝車まで約 205 を歩いて（速さ 12 で約 16 秒）そばに着き、大手番の隊と交戦する
		local ima = goeiSim(true, 30)
		expect(ima.kyori <= Config.Hoshin.GoeiHankei).toBe(true)
		expect(ima.aite).toEqual({ TekiBan2 = true })
		-- 着いた後は、兵器が守られている間ずっとそばを離れない（離れた相手を追わない）
		local ato = goeiSim(true, 120)
		expect(ato.aite).toEqual({ TekiBan2 = true })
		expect((ato.sobaSaidai :: number) <= Config.Hoshin.GoeiHankei).toBe(true)
		-- 大手番の隊は、衝車を壊せる距離の内で止まっている（壊しに来る隊の決まりは変えていない）
		expect(Config.Hoshin.GoeiAiteKyori).toBe(Config.Heiki.KogekiKyori)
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
	"勝ちの決着は、敵軍の首領の岩爺に締め台詞が無いままで組める（伊賀軍勝利 → リザルト「敵軍の首領を討ち取った」）。負けの表示は甲賀軍",
	function()
		local Ketchaku = require("./Ketchaku")
		local ResultMessage = require("./ResultMessage")
		local kachi = Ketchaku.planOf(stage, true, teigi.shori)
		expect(kachi.victory).toBe(true)
		expect(Moji.tokuMoshi(kachi.title)).toBe("伊賀軍勝利")
		-- 締め台詞は、倒れた岩爺の一言と、令・岩爺・アトザの続き（#252。Ketchaku.luau の stageShime）。勝利の会話のシーンは無い
		expect(kachi.serifu).toBe("Iga3GanziTaoreru")
		expect(kachi.speaker).toBe("KariGanziJo")
		expect(kachi.kaiwa).toBe(nil)
		expect(Ketchaku.totalOf(kachi) > 0).toBe(true)
		expect(ResultMessage.reasons[teigi.shori]).toBe("敵軍の首領を討ち取った")
		-- 岩爺が倒れると、首領の撃破のふだんの勝ちの条件が、表の勝ちの理由と同じ理由で届く（#265）。ShohaiService は、最後の段が
		-- 済んだ知らせが届いた判定でだけ表の勝ちの理由を残す（todoita。届いていなければ nil を渡して、勝ちを全部外す）
		local function hantei(conditions: { any }, todoita: boolean): Shohai.Shohai?
			return Shohai.judge(Shohai.kachiNozoku(conditions, if todoita then teigi.shori else nil))
		end
		expect(Shohai.shuryoGekihaOf("Tekigun")).toBe(teigi.shori)
		-- 最後の段の番より前に倒れた時（知らせなし）は勝ちにならない。撃破は段が覚えていて（段は進まない）、番が来た時に済む
		expect(hantei({ "TekigunShuryoGekiha" }, false)).toBe(nil)
		local saki = Dankai.new(STAGE_ID) :: Dankai.State
		Dankai.okiru(saki, "KariGanziJo")
		local sakiKekka = Dankai.susumu(saki, false)
		expect(sakiKekka.sunda).toEqual({})
		expect(sakiKekka.owari).toBe(false)
		expect((Dankai.imaOf(saki) :: Dankai.Dan).id).toBe("Kaisen")
		expect(saki.gekiha.KariGanziJo).toBe(true)
		expect(hantei({ "TekigunShuryoGekiha", "TekigunHonjinSeiatsu" }, false)).toBe(nil)
		-- 最後の段の番で倒れた時は、ふだんの条件と知らせの 2 つが届く。勝ちは 1 つで、理由は同じ
		expect(hantei({ "TekigunShuryoGekiha", "TekigunShuryoGekiha" }, true)).toEqual({
			victory = true,
			reason = "TekigunShuryoGekiha",
		})
		-- 本丸の制圧は今までどおり外れて勝ちにならず、同じ時の負けは負けが先
		expect(hantei({ "TekigunHonjinSeiatsu" }, true)).toBe(nil)
		expect(hantei({ "TekigunShuryoGekiha", "SoloShibo" }, true)).toEqual({ victory = false, reason = "SoloShibo" })
		expect(hantei({ "TekigunShuryoGekiha", "SoloShibo" }, false)).toEqual({ victory = false, reason = "SoloShibo" })
		-- 首領の撃破の決着なので、倒れた岩爺の体は決着の演出の間残る（伊賀1 のアトザと同じ決まり）
		expect(Ketchaku.shitaiWoNokosu(teigi.shori, true)).toBe(true)
		local make = Ketchaku.planOf(stage, false, "MikatagunShuryoGekiha")
		expect(Moji.tokuMoshi(make.title)).toBe("ハヤテ敗走！")
		expect(Moji.tokuMoshi(make.sub)).toBe("甲賀軍勝利")
		expect(Moji.tokuMoshi(Ketchaku.planOf(stage, false, "MikatagunHonjinKanraku").title)).toBe("本陣陥落！")
	end
)

test(
	"伊賀1 の目標の指示と戦況の台詞はステージで引くので、伊賀3 には出ない（アウン・アトザが味方でも「アウンを撃破せよ！」やハヤテの受けの行を出さない）",
	function()
		local Mokuhyo = require("./Mokuhyo")
		local SenkyoSerifu = require("./SenkyoSerifu")
		expect(stage.senkyoSerifu).toBe(nil)
		expect(Mokuhyo.entriesOf(STAGE_ID)).toEqual({})
		-- 伊賀3 の戦況の台詞は伊賀3 の表の行だけ（#252）。伊賀1 の行は混ざらない
		for _, entry in SenkyoSerifu.entriesOf(STAGE_ID) do
			expect(string.sub(entry.id, 1, 4)).toBe("Iga3")
		end
		expect(#Mokuhyo.entriesOf("Iga1")).toBe(2)
		expect(#SenkyoSerifu.entriesOf("Iga1") > 0).toBe(true)
		-- 退避の台詞の組は人物で引き、伊賀3 ではステージの組を先に引く（#252 の do 2）。アウンは伊賀1 と同じ「兄者、すまねえ」、
		-- カルマとアトザは伊賀3 の組
		expect(TaihiSerifu.kumi.Aun.saigo[1].id).toBe("Iga1B12")
		expect(TaihiSerifu.kumi.Karma.saigo[1].id).toBe("Iga1B13")
		expect(TaihiSerifu.kumiNameOf("Aun", nil, STAGE_ID)).toBe("Aun")
		expect(TaihiSerifu.kumiNameOf("Karma", nil, STAGE_ID)).toBe("KarmaIga3")
		expect(TaihiSerifu.kumiNameOf("Atoza", nil, STAGE_ID)).toBe("AtozaIga3")
		expect(TaihiSerifu.kumiNameOf("Atoza", nil, "Iga1")).toBe(nil)
	end
)

-- 戦線の攻める先の並び（部隊の sensen。#243 の PM判断 2026-12-03 17:10 の do 1）と、部隊の将の首領の格（do 2）。
-- 戦線ごとの拠点は、配置の欄から引かずにここへ書く（欄が自分の戦線の拠点と本丸だけかを、欄と別の表で確かめる）
local SENSEN_KYOTEN: { [string]: { string } } = {
	Nishi = { "NishiTake", "NishiKuruwa", "OkuNishi", "NinoNishi" },
	Ote = { "ZensenJin", "OteKuruwa", "OkuNaka", "Ninomaru" },
	Higashi = { "HigashiSawa", "HigashiKuruwa", "OkuHigashi", "NinoHigashi" },
}
-- 戦線の並び。西の手と東の手は、自分の曲輪の次に大手曲輪（#264 の案 B）、その次に自分の奥曲輪の拠点（#340）を攻め、
-- 二の丸西・二の丸東との間に、中の櫓台と二の丸を通る
local function narabiOf(sensen: string): { string }
	local jibun = SENSEN_KYOTEN[sensen]
	if sensen == "Ote" then
		return { jibun[1], jibun[2], jibun[3], jibun[4], "Honmaru" }
	end
	return { jibun[1], jibun[2], "OteKuruwa", jibun[3], "OkuNaka", "Ninomaru", jibun[4], "Honmaru" }
end
local SENSEN_BUTAI: { [string]: string } = {
	MikataKarma = "Nishi",
	MikataRei = "Nishi",
	MikataYui = "Nishi",
	MikataAtoza = "Ote",
	MikataAun = "Higashi",
	MikataAnne = "Higashi",
	MikataShion = "Higashi",
}

test(
	"戦線の欄: 味方の 7 部隊の攻める先の並びは、自分の戦線の拠点（手前から）と本丸。西の手と東の手は、自分の曲輪の次に大手曲輪（#264 の案 B）、自分の奥曲輪の拠点の次に中の櫓台と二の丸を通る（#340）。ほかの部隊には無い（#243）",
	function()
		local mita = 0
		for _, butai in haichi.butai do
			local sensen = SENSEN_BUTAI[butai.id]
			if not sensen then
				expect(butai.sensen).toBe(nil)
				continue
			end
			mita += 1
			local narabi = butai.sensen :: { string }
			-- 西 = 竹林 → 西曲輪 → 大手曲輪 → 西の馬出し → 中の櫓台 → 二の丸 → 二の丸西 /
			-- 大手 = 前線の陣 → 大手曲輪 → 中の櫓台 → 二の丸 /
			-- 東 = 沢 → 東曲輪 → 大手曲輪 → 東の蔵屋敷 → 中の櫓台 → 二の丸 → 二の丸東、最後は本丸
			expect(narabi).toEqual(narabiOf(sensen))
			-- 反対の手の拠点・前線の陣・連合の本陣は並びに無い（西の手と東の手が通る大手の拠点は、大手曲輪・中の櫓台・二の丸だけ）
			for hoka, kyotenList in SENSEN_KYOTEN do
				if hoka ~= sensen then
					for _, id in kyotenList do
						local toru = hoka == "Ote" and (id == "OteKuruwa" or id == "OkuNaka" or id == "Ninomaru")
						expect(table.find(narabi, id) ~= nil).toBe(toru)
					end
				end
			end
			expect(table.find(narabi, "RengoJin")).toBe(nil)
			-- 奥曲輪の拠点は、どの並びでも大手曲輪より後（3 つの曲輪が全部落ちるまで、どの戦線も奥曲輪を攻めない。味方の
			-- 部隊だけで、5 段の奥曲輪が 4 段の三の丸より先に済むことは無い。#340）。自分の曲輪は大手曲輪より前のまま
			local ote = table.find(narabi, "OteKuruwa") :: number
			for _, id in { "OkuNishi", "OkuNaka", "OkuHigashi" } do
				local at = table.find(narabi, id)
				expect(at == nil or at > ote).toBe(true)
			end
			expect(table.find(narabi, "OkuNaka") ~= nil).toBe(true)
			expect((table.find(narabi, SENSEN_KYOTEN[sensen][2]) :: number) <= ote).toBe(true)
			-- 最初の目標（yusen）は並びの先頭と同じ拠点で、門の外
			expect(butai.yusen).toBe(narabi[1])
			expect(SOTO[narabi[1]]).toBe(true)
			expect(butai.yusenTodomaru).toBe(nil)
		end
		expect(mita).toBe(7)
		-- 3 つの戦線の拠点と本丸・連合の本陣で、配置の 14 拠点をちょうど覆う
		local kazu = 2
		for _, kyotenList in SENSEN_KYOTEN do
			kazu += #kyotenList
		end
		expect(kazu).toBe(#haichi.kyoten)
		expect(kazu).toBe(14)
		expect(Haichi.validate(haichi, stage)).toEqual({})
	end
)

test(
	"戦線: 門と拠点が進むごとに、味方の 7 部隊は自分の戦線の並びの次の拠点を攻め、たどれない間は並びの一番先の味方軍の拠点で待つ。行き先（札に出る拠点）に、並びに無い拠点は出ない（#243・#264）",
	function()
		-- 場面ごとの、閉じている門・味方軍が落とした拠点・部隊のいる所と、戦線ごとの行き先と理由。拠点は戦線の何番目か
		-- （0 は連合の本陣、1 は門の外、2 は曲輪、3 は奥曲輪、4 は二の丸の自分の拠点、5 は本丸）か、拠点の ID
		type Doko = number | string
		type Kitai = { saki: Doko, riyu: string }
		type Bamen = {
			toji: { [string]: boolean },
			ochita: { string },
			iru: { [string]: Doko },
			kitai: { [string]: Kitai },
		}
		local function onaji(saki: Doko, riyu: string): { [string]: Kitai }
			local kitai = { saki = saki, riyu = riyu }
			return { Nishi = kitai, Ote = kitai, Higashi = kitai }
		end
		local function iruOnaji(doko: Doko): { [string]: Doko }
			return { Nishi = doko, Ote = doko, Higashi = doko }
		end
		local function tasu(moto: { string }, tashi: { string }): { string }
			local list = table.clone(moto)
			for _, id in tashi do
				table.insert(list, id)
			end
			return list
		end
		local soto = { "NishiTake", "ZensenJin", "HigashiSawa" }
		local jibunKuruwa = tasu(soto, { "NishiKuruwa", "HigashiKuruwa" })
		local kuruwa = tasu(jibunKuruwa, { "OteKuruwa" })
		local jibunOku = tasu(kuruwa, { "OkuNishi", "OkuHigashi" })
		local oku = tasu(jibunOku, { "OkuNaka" })
		local ninomaru = tasu(oku, { "Ninomaru" })
		local ninoZenbu = tasu(ninomaru, { "NinoNishi", "NinoHigashi" })
		local nakaToji = { NinomaruMon = true, HonmaruMon = true }
		local bamenList: { Bamen } = {
			-- 1 段: 開始時。門は全部閉じている。戦線ごとの門の外の拠点へ
			{ toji = ZENBU, ochita = {}, iru = iruOnaji(0), kitai = onaji(1, "Koryaku") },
			-- 2・3 段: 門の外を落とした後。外の門が開くまで、落とした拠点で待つ
			{ toji = ZENBU, ochita = soto, iru = iruOnaji(1), kitai = onaji(1, "Shubi") },
			-- 4 段: 外の門 3 つが開いた。西曲輪・大手曲輪・東曲輪へ分かれる
			{ toji = nakaToji, ochita = soto, iru = iruOnaji(1), kitai = onaji(2, "Koryaku") },
			-- 西曲輪と東曲輪を先に落とした。西の手と東の手は、待たずに大手曲輪の攻めへ加わる（#264 の案 B）。大手曲輪が落ちる
			-- まで、どの戦線も奥曲輪を攻めない（味方の部隊だけで 5 段が番の前に済まない。#340）
			{ toji = nakaToji, ochita = jibunKuruwa, iru = iruOnaji(2), kitai = onaji("OteKuruwa", "Koryaku") },
			-- 5 段: 3 つの曲輪を落とした後。3 戦線とも、自分の奥曲輪の拠点へ（大手曲輪にいた西・東の手も、自分の拠点へ分かれる）
			{ toji = nakaToji, ochita = kuruwa, iru = iruOnaji(2), kitai = onaji(3, "Koryaku") },
			{ toji = nakaToji, ochita = kuruwa, iru = iruOnaji("OteKuruwa"), kitai = onaji(3, "Koryaku") },
			-- 西の馬出しと東の蔵屋敷を先に落とした。西の手と東の手は、待たずに中の櫓台の攻めへ加わる
			{ toji = nakaToji, ochita = jibunOku, iru = iruOnaji(3), kitai = onaji("OkuNaka", "Koryaku") },
			-- 奥曲輪の 3 拠点を落とした後。二の丸門が開くまで、中の櫓台（二の丸門の前）で待つ。西の手と東の手は馬出し・蔵屋敷から移る
			{
				toji = nakaToji,
				ochita = oku,
				iru = iruOnaji(3),
				kitai = {
					Nishi = { saki = "OkuNaka", riyu = "Kikan" },
					Ote = { saki = "OkuNaka", riyu = "Shubi" },
					Higashi = { saki = "OkuNaka", riyu = "Kikan" },
				},
			},
			{ toji = nakaToji, ochita = oku, iru = iruOnaji("OkuNaka"), kitai = onaji("OkuNaka", "Shubi") },
			-- 6 段: 二の丸門が開いた。7 部隊とも二の丸へ（西の手と東の手も、中の櫓台からでも自分の奥曲輪の拠点からでも待たない）
			{
				toji = { HonmaruMon = true },
				ochita = oku,
				iru = iruOnaji("OkuNaka"),
				kitai = onaji("Ninomaru", "Koryaku"),
			},
			{ toji = { HonmaruMon = true }, ochita = oku, iru = iruOnaji(3), kitai = onaji("Ninomaru", "Koryaku") },
			-- 二の丸が落ちた。西は二の丸西、東は二の丸東へ分かれる。大手は本丸門が開くまで二の丸で待つ
			{
				toji = { HonmaruMon = true },
				ochita = ninomaru,
				iru = iruOnaji("Ninomaru"),
				kitai = {
					Nishi = { saki = 4, riyu = "Koryaku" },
					Ote = { saki = 4, riyu = "Shubi" },
					Higashi = { saki = 4, riyu = "Koryaku" },
				},
			},
			-- 二の丸の 3 拠点を落とした後。本丸門が開くまで、自分の戦線の二の丸の拠点で待つ
			{ toji = { HonmaruMon = true }, ochita = ninoZenbu, iru = iruOnaji(4), kitai = onaji(4, "Shubi") },
			-- 7 段: 本丸門が開いた。3 戦線とも本丸へ
			{ toji = {}, ochita = ninoZenbu, iru = iruOnaji(4), kitai = onaji(5, "Koryaku") },
		}
		for ban, bamen in bamenList do
			local gun: { [string]: any } = {}
			for _, id in bamen.ochita do
				gun[id] = "Mikatagun"
			end
			local kyotenList, tsunagariList = hoshinNyuryoku(bamen.toji, gun)
			for id, sensen in SENSEN_BUTAI do
				local jibun = SENSEN_KYOTEN[sensen]
				local function dokoOf(doko: Doko): string
					if type(doko) == "string" then
						return doko
					end
					return if doko == 0 then "RengoJin" elseif doko == 5 then "Honmaru" else jibun[doko]
				end
				local at = dokoOf(bamen.iru[sensen])
				local decision = handan(id, at, false, kyotenList, tsunagariList)
				local kitai = bamen.kitai[sensen]
				local saki = dokoOf(kitai.saki)
				expect({ ban, id, decision.kind, decision.kyoten, decision.riyu } :: { any }).toEqual({
					ban,
					id,
					"Kyoten",
					saki,
					kitai.riyu,
				} :: { any })
				-- 行き先は、自分の戦線の並びの拠点（札の「攻略 → 拠点」「帰還 → 拠点」に、並びに無い拠点が出ない）
				expect(table.find(narabiOf(sensen), decision.kyoten :: string) ~= nil).toBe(true)
				-- 優先の攻略目標（yusen）を渡しても同じ（並びのある部隊は yusen を見ず、外しもしない）
				local yusenAri = handan(id, at, true, kyotenList, tsunagariList)
				expect({ yusenAri.kyoten, yusenAri.riyu, yusenAri.yusenKaijo } :: { any }).toEqual({
					saki,
					kitai.riyu,
					nil,
				} :: { any })
			end
		end
	end
)

test(
	"戦線: 門が開いた後に自分の戦線の手前の拠点を取り返されたら、戻って取り返す。西曲輪—二の丸西・東曲輪—二の丸東のつながりは無いまま（#243）",
	function()
		-- 外の門が開き、3 つの曲輪を落とした後に、西の竹林だけ取り返された。西の手は西曲輪から竹林へ戻る。大手と東は、自分の
		-- 奥曲輪の拠点へ進む（#340）
		local gun = {
			ZensenJin = "Mikatagun",
			HigashiSawa = "Mikatagun",
			NishiKuruwa = "Mikatagun",
			OteKuruwa = "Mikatagun",
			HigashiKuruwa = "Mikatagun",
		}
		local kyotenList, tsunagariList = hoshinNyuryoku({ NinomaruMon = true, HonmaruMon = true }, gun)
		for id, sensen in SENSEN_BUTAI do
			local jibun = SENSEN_KYOTEN[sensen]
			local decision = handan(id, jibun[2], false, kyotenList, tsunagariList)
			if sensen == "Nishi" then
				expect({ decision.kyoten, decision.next, decision.riyu } :: { any }).toEqual({
					"NishiTake",
					"NishiTake",
					"Koryaku",
				})
			else
				expect({ decision.kyoten, decision.riyu } :: { any }).toEqual({ jibun[3], "Koryaku" })
			end
		end
		-- 辺は足していない（西と東の二の丸の拠点へは、中の櫓台と二の丸を通る）
		for _, pair in { { "NishiKuruwa", "NinoNishi" }, { "HigashiKuruwa", "NinoHigashi" } } do
			for _, tsunagari in haichi.tsunagari do
				expect(Haichi.pairKey(tsunagari.kyotenA, tsunagari.kyotenB) == Haichi.pairKey(pair[1], pair[2])).toBe(
					false
				)
			end
		end
	end
)

test(
	"部隊の将の首領の格: 伊賀3 のアトザは部隊を率いる将のまま（役目は首領でない）、のけぞりの窓は首領の窓。咲耶とほかの将は上忍の窓、首領のハヤテと岩爺（#265）は首領の窓（#243）",
	function()
		local Hirumi = require("./Hirumi")
		local Jonin = require("./Jonin")
		local kaku: { [string]: boolean } = {}
		for _, entry in Jonin.entriesOf(haichi, stage) do
			kaku[entry.id] = Jonin.shuryoKakuKa(entry)
			local mado = Hirumi.madoOf(Jonin.shuryoKakuKa(entry))
			if entry.id == "Atoza" then
				-- 役目は部隊の将（本陣にとどまらず、型の表・能力値・名前の表記も上忍のまま）
				expect(entry.shuryo).toBe(false)
				expect(entry.butai).toBe("MikataAtoza")
				expect(mado).toBe(Config.Hirumi.Shuryo)
			elseif entry.id == "Hayate" or entry.id == "KariGanziJo" then
				-- 役目が首領（本陣にとどまる）。人物の欄（shuryoKaku）は書かない
				expect(entry.shuryo).toBe(true)
				expect(entry.butai).toBe(nil)
				expect(mado).toBe(Config.Hirumi.Shuryo)
				expect(Characters.shuryoKakuKa(entry.id)).toBe(false)
			else
				expect(entry.shuryo).toBe(false)
				expect(mado).toBe(Config.Hirumi.Jonin)
			end
		end
		expect(kaku.Atoza).toBe(true)
		expect(kaku.Hayate).toBe(true)
		expect(kaku.KariGanziJo).toBe(true)
		expect(Config.Hirumi.Shuryo.Byo).toBe(0.25)
		expect(kaku.KariSakuyaJo).toBe(false)
		expect(kaku.Aun).toBe(false)
		expect(kaku.Karma).toBe(false)
		-- 人物の欄はキャラクターの定義表（伊賀2 の付いてくるアトザと同じ欄）
		expect(Characters.shuryoKakuKa("Atoza")).toBe(true)
	end
)

test(
	"戦線の欄は、サービスが読む配置（出撃した人数ぶんの加勢の上忍を足した配置。KaseiJonin.haichiOfStage）でも味方の 7 部隊に残る（#243）",
	function()
		local KaseiJonin = require("./KaseiJonin")
		for ninzu = 1, Config.Party.MaxMembers do
			local yomu = KaseiJonin.haichiOfStage(STAGE_ID, ninzu) :: Haichi.Haichi
			local mita = 0
			-- 攻城兵器を壊しに来る 3 隊の兵器と出る場所のずれ（#244）も、サービスが読む配置に残る（ButaiService.dasuMachi と
			-- HoshinService が読むのは、HaichiService.load がこの並びを写したもの）
			local deru = {}
			for _, butai in yomu.butai do
				local zure = butai.deruZure
				if butai.heiki or zure then
					table.insert(deru, `{butai.id}:{tostring(butai.heiki)}:{if zure then `{zure.x},{zure.z}` else "-"}`)
				end
			end
			expect(deru).toEqual({
				"TekiBan1:Tosekiki:18,-94",
				"TekiBan2:Shosha:0,-170",
				"TekiBan3:Hiyadai:-43,-86",
				"TekiNise:nil:0,25",
				"TekiBan4:Seiro:0,-47",
			})
			for _, butai in yomu.butai do
				local sensen = SENSEN_BUTAI[butai.id]
				if sensen then
					mita += 1
					expect(butai.sensen).toEqual(narabiOf(sensen))
				else
					-- 加勢の上忍の部隊（敵軍）には並びが無い（今までどおり、道のりが一番近い相手の拠点を攻める）
					expect(butai.sensen).toBe(nil)
				end
			end
			expect(mita).toBe(7)
		end
	end
)

test(
	"倒せない強敵（#249）: 4 段の番（3 段が済んだ時）に、大手門をくぐった先に狐白の体の「狐白でない者」が出る。180 秒で去り（#364）、現れた時に味方の士気 −10。アトザの部隊が足止めに向かう",
	function()
		expect(Config.Kyoteki).toEqual({ Byo = 180, ShikiSage = 10, OiKankaku = 3, MutekiYoyu = 10 })
		expect(Dankai.kyotekiOf(STAGE_ID)).toEqual({
			{
				jonin = "KariKohakuJo",
				ashidome = "MikataAtoza",
				-- 台詞の並び（#369）: 出た時は狐白 → アトザ、去る時は狐白 → アトザ → ハヤテ
				deru = {
					{ speaker = "KariKohakuJo", hyojo = "Tsujo", id = "Iga3KyotekiDeruKohaku", at = 0 },
					{ speaker = "Atoza", hyojo = "Ikari", id = "Iga3KyotekiDeru", at = 6 },
				},
				saru = {
					{ speaker = "KariKohakuJo", hyojo = "Tsujo", id = "Iga3KyotekiSaruKohaku", at = 0 },
					{ speaker = "Atoza", hyojo = "Odoroki", id = "Iga3KyotekiSaruAtoza", at = 7 },
					{ speaker = "Hayate", hyojo = "Ikari", id = "Iga3KyotekiSaruHayate", at = 13 },
				},
				aura = "Kyoteki",
				araware = "Kitsunebi",
			},
		})
		expect(Dankai.kyotekiOf("Iga1")).toEqual({})
		expect(Dankai.kyotekiOf("Iga2Shin")).toEqual({})
		expect(Dankai.kyotekiOf(nil)).toEqual({})
		-- 出るのは 3 段（攻城）の効果の Shutsugen。部隊は待つ部隊で、再起しない
		local kojo = Dankai.danOf(STAGE_ID, "Kojo") :: Dankai.Dan
		local deru = false
		for _, koka in kojo.koka or {} do
			if koka.shurui == "Shutsugen" and table.find(koka.butai or {}, "TekiNise") then
				deru = true
			end
		end
		expect(deru).toBe(true)
		local butai: Haichi.Butai? = nil
		for _, item in haichi.butai do
			if item.jonin == "KariKohakuJo" then
				butai = item
			end
		end
		local nise = butai :: Haichi.Butai
		expect({ nise.id, nise.gun, nise.kyoten, nise.machi, nise.saikiNashi } :: { any }).toEqual({
			"TekiNise",
			"Tekigun",
			"OteKuruwa",
			true,
			true,
		})
		-- 狐白の体・型・顔（同じ人物の別の出会い）
		expect(Characters.honninOf("KariKohakuJo")).toBe("KariKohaku")
		expect(Stages.karadaOf(STAGE_ID).KariKohakuJo).toBe("Kohaku")
		local kojin = Config.Kata.Kojin :: { [string]: any }
		expect(kojin.KariKohakuJo).toBe(kojin.KariKohaku)
		-- 足止めの部隊は味方軍のアトザ。台詞は表にある
		local ashidome: Haichi.Butai? = nil
		for _, item in haichi.butai do
			if item.id == "MikataAtoza" then
				ashidome = item
			end
		end
		expect((ashidome :: Haichi.Butai).gun).toBe("Mikatagun")
		for _, id in
			{
				"Iga3KyotekiDeruKohaku",
				"Iga3KyotekiDeru",
				"Iga3KyotekiSaruKohaku",
				"Iga3KyotekiSaruAtoza",
				"Iga3KyotekiSaruHayate",
			}
		do
			expect(Serifu.definitions[id] ~= nil).toBe(true)
		end
		expect(Serifu.definitions.Iga3KyotekiSaru).toBe(nil)
		-- 4 段の済みの条件（3 曲輪）は変えない
		expect((Dankai.danOf(STAGE_ID, "Sannomaru") :: Dankai.Dan).joken).toEqual({
			shurui = "Seiatsu",
			kyotenList = { "NishiKuruwa", "OteKuruwa", "HigashiKuruwa" },
		})
	end
)

test(
	"城内の敵拠点の耐久は 2 倍（#323）: 外の門の内側の曲輪 3・奥曲輪 3（#340）・二の丸 3 は 160、本丸は 600。城の外の 3 拠点は 80 のまま。味方軍が取れば共通の値",
	function()
		local Kyoten = require("./Kyoten")
		local function jogenOf(id: string, gun: "Mikatagun" | "Tekigun"): number
			return Kyoten.maxTaikyu(Kyoten.new(id, id == "Honmaru", gun, nil, STAGE_ID))
		end
		local mita = 0
		for id in mejirushi.kyoten do
			if id == "RengoJin" then
				continue
			end
			local kitai = if id == "Honmaru" then 600 elseif SOTO[id] then 80 else 160
			expect(jogenOf(id, "Tekigun")).toBe(kitai)
			-- 味方軍のものになった拠点は、全ステージ共通の味方軍の上限（上書きは敵軍のものの間だけ）
			local mikata = Config.Kyoten.Taikyu.Mikatagun
			expect(jogenOf(id, "Mikatagun")).toBe(if id == "Honmaru" then mikata.Honjin else mikata.Kyoten)
			mita += 1
		end
		expect(mita).toBe(13)
		for _, id in { "OkuNishi", "OkuNaka", "OkuHigashi" } do
			expect(jogenOf(id, "Tekigun")).toBe(160)
		end
		-- 上書きに書いた拠点 ID は、どれも配置の拠点
		local byId = Config.Kyoten.StageTaikyu.Iga3.Tekigun.ById :: { [string]: number }
		for id in byId do
			expect(mejirushi.kyoten[id] ~= nil).toBe(true)
		end
	end
)

test(
	"甲賀の敵将 5 人（於兎・宇迦・おえん・コンガ・イズナ）は、出る時・一時退避・最終離脱に人物ごとの固有の台詞を持つ。名の無い搦手番・水門番は名の無い甲賀の上忍の組のまま（#324）",
	function()
		local SenkyoSerifu = require("./SenkyoSerifu")
		local HITO = {
			KariOto = { kumi = "Oto", deru = "Iga3OtoDeru" },
			KariUka = { kumi = "Uka", deru = "Iga3UkaDeru" },
			KariOen = { kumi = "Oen", deru = "Iga3OenDeru" },
			KariKogaBan2 = { kumi = "Konga", deru = "Iga3KongaDeru" },
			KariKogaBan4 = { kumi = "Izuna", deru = "Iga3IzunaDeru" },
		}
		-- 文は人物の組ごとに別（同じ文が 2 人から出ない）。再起しないので、戻ると約束する文は無い
		local mita: { [string]: string } = {}
		for id, hito in HITO do
			expect(TaihiSerifu.kumiNameOf(id, nil, STAGE_ID)).toBe(hito.kumi)
			local kumi = TaihiSerifu.kumi[hito.kumi]
			expect(#kumi.taihi >= 1 and #kumi.saigo >= 1).toBe(true)
			for _, list in { kumi.taihi, kumi.saigo } do
				for _, line in list do
					local text = Serifu.textOf(line.id) :: string
					expect(mita[text]).toBe(nil)
					mita[text] = id
					expect(line.modoru).toBe(nil)
				end
			end
			-- 出る時の一言は本人が言う。顔の画がある
			local deru = Serifu.textOf(hito.deru) :: string
			expect(mita[deru]).toBe(nil)
			mita[deru] = id
			local gyo = SenkyoSerifu.pick(
				SenkyoSerifu.entriesOf(STAGE_ID),
				{ kikkake = "Shutsugen", jonin = id } :: any,
				{},
				{}
			)
			expect(#gyo).toBe(1)
			expect({ gyo[1].id, gyo[1].speaker } :: { any }).toEqual({ hito.deru, id })
		end
		-- 名の無い上忍の文は人物の組と重ならず、今までどおり
		for _, id in { "KariKogaBan1", "KariKogaBan3" } do
			expect(TaihiSerifu.kumiNameOf(id, nil, STAGE_ID)).toBe("Koga")
		end
		expect(Serifu.textOf("TaihiKoga1")).toBe("ここは退く。城は渡さぬ")
		expect(Serifu.textOf("SaigoKoga1")).toBe("兵が尽きたか…。甲賀の城へ下がる")
		for _, id in { "TaihiKoga1", "TaihiKoga2", "SaigoKoga1" } do
			expect(mita[Serifu.textOf(id) :: string]).toBe(nil)
		end
	end
)

test(
	"味方の武将（令・結・餡音・紫苑・カルマ）は、伊賀3 で人物ごとの固有の一時退避・最終離脱の台詞を持つ。同じ文が 2 人から出ず、名の無い上忍の文は変わらない（#328）",
	function()
		local HITO = {
			KariRei = "ReiIga3",
			KariYui = "YuiIga3",
			KariAnne = "AnneIga3",
			KariShion = "ShionIga3",
			Karma = "KarmaIga3",
		}
		local mita: { [string]: string } = {}
		-- 名の無い上忍（伊賀・風魔・甲賀）とアウン・アトザの文を先に並べ、人物の文がどれとも重ならないことを見る
		for _, name in { "Iga", "Fuma", "Koga", "Aun", "AtozaIga3", "Karma" } do
			for _, list in { TaihiSerifu.kumi[name].taihi, TaihiSerifu.kumi[name].saigo } do
				for _, line in list do
					mita[Serifu.textOf(line.id) :: string] = name
				end
			end
		end
		for id, name in HITO do
			expect(TaihiSerifu.kumiNameOf(id, nil, STAGE_ID)).toBe(name)
			local kumi = TaihiSerifu.kumi[name]
			-- 絞った組にしない（一時退避 3 本。戻ると約束する文は 1 本で、予備兵なしでも 2 本から選べる）
			expect(kumi.shibori).toBe(nil)
			expect(#kumi.taihi).toBe(3)
			local modoru = 0
			for _, list in { kumi.taihi, kumi.saigo } do
				for _, line in list do
					local text = Serifu.textOf(line.id) :: string
					expect(mita[text]).toBe(nil)
					mita[text] = name
					modoru += if line.modoru then 1 else 0
				end
			end
			expect(modoru).toBe(1)
			-- 顔の画がある（一時退避と最終離脱の表情）
			for _, list in { kumi.taihi, kumi.saigo } do
				for _, line in list do
					expect(KaoGraphic.get(id, line.hyojo) ~= nil).toBe(true)
				end
			end
		end
		-- 名の無い伊賀の上忍の文は今までどおり（本人「上忍はそのままでいい」）
		expect(Serifu.textOf("TaihiIga1")).toBe("不覚を取った。一度下がる")
		expect(Serifu.textOf("SaigoIga1")).toBe("兵が尽きた…。後は頼む")
		-- 伊賀1 のカルマ（敵）の一時退避は変えない
		expect(TaihiSerifu.kumiNameOf("Karma", nil, "Iga1")).toBe("Karma")
		expect(TaihiSerifu.kumi.Karma.taihi[1].id).toBe("TaihiKarma1")
	end
)

test(
	"於兎・宇迦・イズナ・おえんは、倒れた後 1 回だけ再出撃する（#366）。1 回目の撃破で再起を待ち、共通の秒で戻り、2 回目でもう戻らない。再起先は候補の並びの中の、敵軍の安全な最初の拠点。ほかの敵将は今までどおり",
	function()
		-- 再起する 4 部隊と、再起先の候補（拠点の名前で確かめる）
		local SAIKI: { [string]: { string } } = {
			TekiOto = { "西の竹林", "西曲輪" },
			TekiUka = { "東の沢", "東曲輪" },
			TekiBan4 = { "中の櫓台", "二の丸" },
			TekiOen = { "中の櫓台", "二の丸" },
		}
		local nameOf: { [string]: string } = {}
		for _, kyoten in haichi.kyoten do
			nameOf[kyoten.id] = kyoten.name :: string
		end
		local mita = 0
		for _, butai in haichi.butai do
			local kitai = SAIKI[butai.id]
			if kitai then
				mita += 1
				expect(butai.saikiNashi).toBe(nil)
				expect(butai.saikiKaisu).toBe(1)
				local names = {}
				for _, id in butai.saikiSaki :: { string } do
					table.insert(names, nameOf[id])
				end
				expect(names).toEqual(kitai)
				-- 候補の先頭は守る拠点（配置の拠点）
				expect((butai.saikiSaki :: { string })[1]).toBe(butai.kyoten)
			elseif butai.gun == "Tekigun" and butai.jonin then
				-- 咲耶は回数の欄も再起させない印も無い（今までどおり予備兵が尽きるまで）。ほかの将は再起しない
				expect(butai.saikiKaisu).toBe(nil)
				expect(butai.saikiSaki).toBe(nil)
				expect(butai.saikiNashi).toBe(if butai.id == "TekiSakuyaJo" then nil else true)
			else
				expect(butai.saikiKaisu).toBe(nil)
				expect(butai.saikiSaki).toBe(nil)
			end
		end
		expect(mita).toBe(4)
		-- 再出撃までの秒と体力は共通の値（伊賀3 専用の値は無い）
		expect({ Config.Gundan.SaikiDelay, Config.Gundan.SaikiHealth } :: { any }).toEqual({ 45, 1 })

		-- 再起先: 拠点の持ち主と安全を渡して選ぶ（GundanService.stepSaiki と同じ口）
		local function kouhoOf(mikata: { [string]: boolean }, kiken: { [string]: boolean }): { Gundan.Kouho }
			local list: { Gundan.Kouho } = {}
			for _, kyoten in haichi.kyoten do
				local ichi = mejirushi.kyoten[kyoten.id]
				local honmaru = mejirushi.kyoten.Honmaru
				table.insert(list, {
					id = kyoten.id,
					gun = if mikata[kyoten.id] then "Mikatagun" else kyoten.gun,
					honjin = kyoten.honjin,
					anzen = not kiken[kyoten.id],
					renketsu = true,
					kyori = math.sqrt((ichi.x - honmaru.x) ^ 2 + (ichi.z - honmaru.z) ^ 2),
				})
			end
			return list
		end
		-- 於兎・宇迦・イズナは開始時から帳簿にある（#367）。おえんは窮地が出す待つ部隊
		local state = Gundan.forStage(STAGE_ID) :: Gundan.State
		for id in SAIKI do
			expect(Gundan.get(state, id) ~= nil).toBe(id ~= "TekiOen")
		end
		expect(Gundan.dasuMachi(state, haichi, "TekiOen")).toBe(nil)
		local function sakiOf(id: string, mikata: { [string]: boolean }, kiken: { [string]: boolean }): string?
			local gundan = Gundan.get(state, id) :: Gundan.Gundan
			return (Gundan.saikisakiOf(kouhoOf(mikata, kiken), "Tekigun", gundan.saikiSaki))
		end
		-- 守っていた拠点が敵軍のもので安全ならそこ。味方軍に落ちているか、相手の部隊がいれば門の内の曲輪
		expect(sakiOf("TekiOto", {}, {})).toBe("NishiTake")
		expect(sakiOf("TekiOto", { NishiTake = true }, {})).toBe("NishiKuruwa")
		expect(sakiOf("TekiOto", {}, { NishiTake = true })).toBe("NishiKuruwa")
		expect(sakiOf("TekiUka", { HigashiSawa = true }, {})).toBe("HigashiKuruwa")
		expect(sakiOf("TekiBan4", {}, {})).toBe("OkuNaka")
		expect(sakiOf("TekiBan4", { OkuNaka = true }, {})).toBe("Ninomaru")
		expect(sakiOf("TekiOen", { OkuNishi = true, OkuNaka = true, OkuHigashi = true }, {})).toBe("Ninomaru")
		-- 候補がどれも使えなければ、今までどおりの選び方（敵軍の本陣 = 本丸に一番近い安全な通常拠点）
		expect(sakiOf("TekiOto", { NishiTake = true, NishiKuruwa = true }, {})).toBe("Ninomaru")
		-- 候補の無い咲耶は今までどおり
		expect((Gundan.get(state, "TekiSakuyaJo") :: Gundan.Gundan).saikiSaki).toBe(nil)

		-- 帳簿: 1 回目の撃破で再起を待ち（予備兵は残る）、SaikiDelay 秒で戻り、2 回目の撃破で予備兵を敗走の損耗にする
		for id in SAIKI do
			local gundan = Gundan.get(state, id) :: Gundan.Gundan
			local yobihei = gundan.yobihei
			expect(yobihei > 0).toBe(true)
			expect({ Gundan.saikiJogenOf(gundan), Gundan.saikiNokoriOf(gundan) } :: { any }).toEqual({ 1, 1 })
			expect((Gundan.gekiha(state, id, 100))).toBe("Saikimachi")
			expect({ gundan.reason, gundan.yobihei } :: { any }).toEqual({ nil, yobihei })
			expect(Gundan.isSaikiReady(gundan, 100 + Config.Gundan.SaikiDelay - 1)).toBe(false)
			expect(Gundan.isSaikiReady(gundan, 100 + Config.Gundan.SaikiDelay)).toBe(true)
			local saki = sakiOf(id, {}, {}) :: string
			expect(Gundan.saiki(state, id, saki, 100 + Config.Gundan.SaikiDelay, nil)).toBe(Config.Gundan.SaikiHealth)
			expect({ gundan.saikiCount, Gundan.saikiNokoriOf(gundan) } :: { any }).toEqual({ 1, 0 })
			expect((Gundan.gekiha(state, id, 300))).toBe("Saikimachi")
			expect({ gundan.reason, gundan.yobihei } :: { any }).toEqual({ "NoYobihei", 0 })
			expect(Gundan.isSaikiReady(gundan, 300 + Config.Gundan.SaikiDelay)).toBe(false)
			expect(Gundan.modoruMachiKa(gundan)).toBe(false)
		end
		-- 門の前の将は今までどおり、1 回目の撃破でもう戻らない
		local ban1 = Gundan.get(state, "TekiBan1") :: Gundan.Gundan
		expect({ Gundan.saikiJogenOf(ban1), Gundan.saikiNokoriOf(ban1) } :: { any }).toEqual({ 0, 0 })
		Gundan.gekiha(state, "TekiBan1", 100)
		expect({ ban1.reason, ban1.yobihei, Gundan.modoruMachiKa(ban1) } :: { any }).toEqual({ "NoYobihei", 0, false })
		-- 咲耶は上限なし
		local sakuya = Gundan.get(state, "TekiSakuyaJo") :: Gundan.Gundan
		expect({ Gundan.saikiJogenOf(sakuya), Gundan.saikiNokoriOf(sakuya) } :: { any }).toEqual({ nil, nil })
		expect(Gundan.kensa(state)).toEqual({})
	end
)

test(
	"再出撃があっても、2 段（於兎と宇迦を倒す）は 1 度ずつの撃破で済んだまま（#366。段の条件は撃破を覚える）",
	function()
		local state = Dankai.new(STAGE_ID) :: Dankai.State
		Dankai.seiatsu(state, "ZensenJin")
		expect(Dankai.susumu(state, false).sunda).toEqual({ "Kaisen" })
		Dankai.okiru(state, "KariOto")
		-- 於兎が再出撃して、もう 1 度倒されても、宇迦の分にはならない
		Dankai.okiru(state, "KariOto")
		expect(Dankai.susumu(state, false).sunda).toEqual({})
		expect(Dankai.nokoriJoninOf(state)).toEqual({ "KariUka" })
		Dankai.okiru(state, "KariUka")
		expect(Dankai.susumu(state, false).sunda).toEqual({ "Kishu" })
		-- 済んだ段は、2 人が再出撃して戦場に戻っても戻らない（番は 3 段のまま）
		expect((Dankai.imaOf(state) :: Dankai.Dan).id).toBe("Kojo")
		expect(Dankai.susumu(state, false).sunda).toEqual({})
		expect((Dankai.imaOf(state) :: Dankai.Dan).id).toBe("Kojo")
	end
)

test(
	"おえんが再出撃しても、大伏兵と囲みは戻らない（#366。罠の主は帳簿の「1 度倒れた」で覚える。Gundan.taoretaKotoAru）",
	function()
		local chobo = Gundan.forStage(STAGE_ID) :: Gundan.State
		expect(Gundan.dasuMachi(chobo, haichi, "TekiOen")).toBe(nil)
		local oen = Gundan.get(chobo, "TekiOen") :: Gundan.Gundan
		-- KyuchiService の nushiTaoretaOf と同じ読み方（戦場に出した主の、帳簿の「1 度倒れた」）
		local function taoreta(): { [string]: boolean }
			return if Gundan.taoretaKotoAru(oen) then { TekiOen = true } else {}
		end
		local function sho(id: string, butai: string): Kyuchi.Sho
			return { id = id, butai = butai, x = 0, z = -90, health = 1000, heisu = 100 }
		end
		local shoList = { sho("Karma", "MikataKarma"), sho("Atoza", "MikataAtoza"), sho("KariShion", "MikataShion") }
		local function nyuryoku(now: number, fukuhei: { [string]: Kyuchi.Fukuhei }): Kyuchi.Nyuryoku
			return {
				now = now,
				dt = 1,
				dan = "Okukuruwa",
				sho = shoList,
				chushin = {},
				fukuhei = fukuhei,
				nushiTaoreta = taoreta(),
			}
		end
		local function jotaiOf(state: Kyuchi.State): { string }
			local list = {}
			for _, id in { "OenNishi", "OenOte", "OenHigashi" } do
				local wana = Kyuchi.find(state, id) :: Kyuchi.Wana
				table.insert(list, `{wana.jotai}:{tostring(wana.riyu)}`)
			end
			return list
		end
		-- 大手の行だけ発動して囲んでいる間に、おえんが倒された: 囲まれた将は自由になり、発動していない行は消える
		local state = Kyuchi.new(STAGE_ID) :: Kyuchi.State
		expect(Kyuchi.okosu(state, "OenOte", shoList[2], 0) ~= nil).toBe(true)
		Kyuchi.susumeru(state, nyuryoku(Config.Kyuchi.YochoByo, {}))
		expect((Kyuchi.find(state, "OenOte") :: Kyuchi.Wana).jotai).toBe("Kakomi")
		expect(taoreta()).toEqual({})
		Gundan.gekiha(chobo, "TekiOen", 100)
		expect(taoreta()).toEqual({ TekiOen = true })
		Kyuchi.susumeru(state, nyuryoku(100, { OenOte = { kashira = true, heisu = 200 } }))
		expect(jotaiOf(state)).toEqual({ "Kieta:NushiNashi", "Tasuketa:Nushi", "Kieta:NushiNashi" })
		-- おえんが再出撃して戦場に戻った（倒れていない）。主は倒されたままで、行は戻らず、段が済む時にも起きない
		expect(Gundan.saiki(chobo, "TekiOen", "OkuNaka", 100 + Config.Gundan.SaikiDelay, nil)).toBe(
			Config.Gundan.SaikiHealth
		)
		expect(oen.jotai ~= "Saikimachi" and oen.jotai ~= "Taijo").toBe(true)
		expect(taoreta()).toEqual({ TekiOen = true })
		expect(Kyuchi.susumeru(state, nyuryoku(200, {}))).toEqual({})
		expect(Kyuchi.danOwariOkosu(state, "Okukuruwa", shoList, 200, taoreta())).toEqual({})
		expect(jotaiOf(state)).toEqual({ "Kieta:NushiNashi", "Tasuketa:Nushi", "Kieta:NushiNashi" })

		-- 見回りの前に戻っていても（どの行も待ちのまま）、主は倒されたままなので、段が済む時に起きず、次の見回りで消える
		local machi = Kyuchi.new(STAGE_ID) :: Kyuchi.State
		expect(Kyuchi.danOwariOkosu(machi, "Okukuruwa", shoList, 200, taoreta())).toEqual({})
		Kyuchi.susumeru(machi, nyuryoku(201, {}))
		expect(jotaiOf(machi)).toEqual({ "Kieta:NushiNashi", "Kieta:NushiNashi", "Kieta:NushiNashi" })
		-- 「今倒れているか」だけで見ると（主を渡さない）、戻った後に 3 行とも起きてしまう（予兆の出来事を数える。台詞の
		-- 出来事 #365 は数えない）
		local modoru = Kyuchi.new(STAGE_ID) :: Kyuchi.State
		local okita = 0
		for _, d in Kyuchi.danOwariOkosu(modoru, "Okukuruwa", shoList, 200, {}) do
			okita += if d.shurui == "Yocho" then 1 else 0
		end
		expect(okita).toBe(3)
	end
)

test(
	"伏兵でない敵将 6 人は開始時から戦場にいる（#367）。於兎・宇迦は竹林・沢を守り、門の前の将 3 人と二の丸番は持ち場で待って、段の効果で動き出す。岩爺・咲耶・強敵・おえん・囲みの頭の出方は今までどおり",
	function()
		-- 配置: 開始時からいる将（待つ部隊でない）と、待つ部隊
		local hajimeKara, machi, mochiba = {}, {}, {}
		for _, butai in haichi.butai do
			if butai.gun == "Tekigun" and butai.jonin then
				table.insert(if butai.machi then machi else hajimeKara, butai.id)
				if butai.mochiba then
					table.insert(mochiba, butai.id)
				end
			end
		end
		expect(hajimeKara).toEqual({
			"TekiSakuyaJo",
			"TekiOto",
			"TekiUka",
			"TekiBan1",
			"TekiBan2",
			"TekiBan3",
			"TekiBan4",
		})
		-- 待つのは、倒せない強敵（3 段の効果）・おえん（窮地の罠の主）・囲みの頭 5 人（窮地）だけ
		expect(machi).toEqual({
			"TekiNise",
			"TekiOen",
			"TekiKyuchi1",
			"TekiKyuchi2",
			"TekiKyuchi3",
			"TekiKyuchi4",
			"TekiKyuchi5",
		})
		expect(mochiba).toEqual({ "TekiBan1", "TekiBan2", "TekiBan3", "TekiBan4" })
		-- 開始時の帳簿に 6 人の軍団がある（兵数は配置のまま。待つ部隊は出るまで無い）
		local chobo, problems = Gundan.forStage(STAGE_ID)
		expect(problems).toEqual({})
		local state = chobo :: Gundan.State
		for _, id in { "TekiOto", "TekiUka", "TekiBan1", "TekiBan2", "TekiBan3", "TekiBan4" } do
			local gundan = Gundan.get(state, id) :: Gundan.Gundan
			expect({ gundan.kind, gundan.jotai, Gundan.genzaiheiOf(gundan) } :: { any }).toEqual({
				"Jonin",
				"Kenzai",
				Haichi.heisuOf(STAGE_ID, id),
			})
		end
		for _, id in machi do
			expect(Gundan.get(state, id)).toBe(nil)
		end
		expect(Haichi.heisuOf(STAGE_ID, "TekiOto")).toBe(160)
		expect(Haichi.heisuOf(STAGE_ID, "TekiBan1")).toBe(200)
		-- 将の顔ぶれにも開始時からいる（JoninService は、待つ部隊の将だけを後から出す）
		local Jonin = require("./Jonin")
		local kao: { [string]: string } = {}
		for _, entry in Jonin.entriesOf(haichi, stage) do
			kao[entry.id] = entry.butai or ""
		end
		expect({ kao.KariOto, kao.KariUka, kao.KariKogaBan1, kao.KariKogaBan4 } :: { any }).toEqual({
			"TekiOto",
			"TekiUka",
			"TekiBan1",
			"TekiBan4",
		})
		-- 拠点の所属の拠点兵は守備の部隊のまま（先に書いた防衛の部隊。於兎・宇迦は 2 隊目）
		local shozoku = Haichi.shozokuButaiOf(haichi.butai)
		expect({ shozoku.NishiTake, shozoku.HigashiSawa } :: { any }).toEqual({ "TekiChikurin", "TekiSawa" })
		-- 於兎・宇迦は拠点の中心から始まる 1 人目（並びのずらし無し）。持ち場のずれのある 4 隊は並びに数えない
		local KaseiJonin = require("./KaseiJonin")
		local narabi = KaseiJonin.motoNarabiOf(haichi, stage)
		expect({ narabi.TekiOto, narabi.TekiUka, narabi.TekiSakuyaJo } :: { any }).toEqual({ 0, 0, 0 })
		for _, id in mochiba do
			expect(narabi[id]).toBe(nil)
		end
	end
)

test(
	"持ち場で待つ 4 隊（#367）は、動き出すまで持ち場を離れない（攻めに出ず、兵器へも向かわず、MochibaGeigeki の内に来た相手だけ迎え撃つ）。動き出した後は配置の方針（兵器・攻略）",
	function()
		local kyotenList, tsunagariList = hoshinNyuryoku(ZENBU, {})
		local hani = Config.Hoshin.MochibaGeigeki
		for _, id in { "TekiBan1", "TekiBan2", "TekiBan3", "TekiBan4" } do
			local butai = butaiOf(id)
			local chushin = mejirushi.kyoten[butai.kyoten]
			local zure = butai.deruZure :: { x: number, z: number }
			local ichi = { x = chushin.x + zure.x, z = chushin.z + zure.z }
			local heiki = Heiki.get(STAGE_ID, butai.heiki :: string) :: Heiki.Teigi
			local han = mejirushi.kyoten[butai.kyoten]
			-- HoshinService の butaiInputOf と同じ形。machi は持ち場で待つ間か、heikiDeta は兵器が出て守られているか
			local function nyuryoku(position: Hoshin.Point, machi: boolean, heikiDeta: boolean): Hoshin.Butai
				return {
					id = id,
					gun = butai.gun,
					position = position,
					hoshin = butai.hoshin,
					tanto = butai.kyoten,
					kyoten = butai.kyoten,
					mokutekiKyoten = nil,
					atKyoten = math.abs(position.x - han.x) <= han.sizeX / 2
						and math.abs(position.z - han.z) <= han.sizeZ / 2,
					heisu = Haichi.heisuOf(STAGE_ID, id),
					mochiba = if machi then ichi else nil,
					heiki = if heikiDeta then { x = heiki.x, z = heiki.z } else nil,
				}
			end
			-- 待つ間: 持ち場にとどまる（兵器が出ていても向かわない）
			for _, heikiDeta in { false, true } do
				local d = Hoshin.decide(nyuryoku(ichi, true, heikiDeta), kyotenList, tsunagariList, {})
				expect({ d.kind, d.kyoten, d.butai, d.riyu } :: { any }).toEqual(
					{ "Butai", nil, nil, "Shubi" } :: { any }
				)
				expect(d.position).toEqual(ichi)
			end
			-- 迎え撃った後など持ち場から離れていれば、持ち場へ戻る
			local modoru = Hoshin.decide(
				nyuryoku({ x = ichi.x + 30, z = ichi.z + 20 }, true, false),
				kyotenList,
				tsunagariList,
				{}
			)
			expect(modoru.position).toEqual(ichi)
			-- 迎え撃つのは、持ち場から MochibaGeigeki の内の相手だけ。外の相手（味方の待つ拠点の中心など）へは出ない
			local function teki(kyori: number): { Hoshin.Teki }
				return { { id = "Aite", gun = "Mikatagun", position = { x = ichi.x, z = ichi.z + kyori } } }
			end
			local uchi = Hoshin.decide(nyuryoku(ichi, true, false), kyotenList, tsunagariList, teki(hani))
			expect({ uchi.kind, uchi.butai, uchi.riyu } :: { any }).toEqual({ "Butai", "Aite", "Geigeki" })
			local soto = Hoshin.decide(nyuryoku(ichi, true, false), kyotenList, tsunagariList, teki(hani + 1))
			expect({ soto.butai, soto.riyu } :: { any }).toEqual({ nil, "Shubi" } :: { any })
			expect(soto.position).toEqual(ichi)
			-- 自分の軍の部隊は相手にしない
			local mikata = Hoshin.decide(
				nyuryoku(ichi, true, false),
				kyotenList,
				tsunagariList,
				{ { id = "Nakama", gun = "Tekigun", position = { x = ichi.x, z = ichi.z + 5 } } }
			)
			expect(mikata.riyu).toBe("Shubi")
			-- 部隊を失った将も、動き出すまで持ち場にとどまる（増援でも突撃でも。歩きの行き先に担当の拠点を添える）
			for _, mode in { "Zoen", "Totsugeki" } do
				local tanki = Hoshin.decideTanki(
					{
						id = butai.jonin :: string,
						gun = "Tekigun",
						position = ichi,
						kyoten = butai.kyoten,
						atKyoten = false,
					},
					mode,
					nil,
					kyotenList,
					tsunagariList,
					{},
					nil,
					{ hoshin = butai.hoshin, tanto = butai.kyoten, mochiba = ichi }
				)
				expect({ tanki.kind, tanki.kyoten, tanki.riyu } :: { any }).toEqual({ "Butai", butai.kyoten, "Shubi" })
				expect(tanki.position).toEqual(ichi)
			end
			-- 動き出した後（持ち場を渡さない）: 兵器が出て守られていれば兵器へ、出ていなければ攻略で相手の拠点へ
			local heikiHe = Hoshin.decide(nyuryoku(ichi, false, true), kyotenList, tsunagariList, {})
			expect({ heikiHe.kind, heikiHe.riyu } :: { any }).toEqual({ "Butai", "Koryaku" })
			expect(heikiHe.position).toEqual(
				Hoshin.okimonoTemaeOf(nyuryoku(ichi, false, true), { x = heiki.x, z = heiki.z })
			)
			local seme = Hoshin.decide(nyuryoku(ichi, false, false), kyotenList, tsunagariList, {})
			expect({ seme.kind, seme.riyu } :: { any }).toEqual({ "Kyoten", "Koryaku" })
			expect(seme.position).toBe(nil)
		end
	end
)

test(
	"持ち場と味方の待つ場所の距離（#367。配置の座標と MochibaGeigeki から）: 4 人とも持ち場はどの拠点の範囲の外で、迎え撃つ範囲は味方の待つ拠点の中心に届かない。水門番は東の沢の中心から 90〜100、火矢台から 25 以上で、迎え撃つ範囲が沢の範囲にも届かない",
	function()
		local hani = Config.Hoshin.MochibaGeigeki
		-- 交戦を始める距離より広く、防衛の迎え撃ちより狭い
		expect(hani > Config.Kosen.StartDistance and hani < Config.Hoshin.GeigekiDistance).toBe(true)
		expect(hani).toBe(40)
		-- 持ち場 → 味方の部隊が待つ拠点（戦線の並びの、門の手前の拠点。二の丸番は 5 段に攻める中の櫓台）の中心までの距離
		local function kyoriOf(id: string): (number, boolean)
			local butai = butaiOf(id)
			local c = mejirushi.kyoten[butai.kyoten]
			local zure = butai.deruZure :: { x: number, z: number }
			local kyori = math.sqrt(zure.x ^ 2 + zure.z ^ 2)
			local naka = math.abs(zure.x) <= c.sizeX / 2 and math.abs(zure.z) <= c.sizeZ / 2
			return math.floor(kyori * 10 + 0.5) / 10, naka
		end
		-- 搦手番: 竹林の中心から 95.7（範囲の外）。迎え撃つ範囲 40 は、竹林の中心にも範囲の北の縁（持ち場から 49）にも届かない
		expect({ kyoriOf("TekiBan1") } :: { any }).toEqual({ 95.7, false })
		-- 大手番: 前線の陣の中心から 170（範囲の外）
		expect({ kyoriOf("TekiBan2") } :: { any }).toEqual({ 170, false })
		-- 二の丸番: 中の櫓台の中心から 47（範囲の北の縁の外 7）。中心へ向かう味方の部隊は迎え撃つ範囲の外だが、範囲の北寄りに
		-- 入った部隊は内
		expect({ kyoriOf("TekiBan4") } :: { any }).toEqual({ 47, false })
		for _, id in { "TekiBan1", "TekiBan2", "TekiBan4" } do
			expect((kyoriOf(id)) > hani).toBe(true)
		end
		-- 水門番: 沢の範囲の外の、水門へ向かう道の上（#367 の PM判断 2026-12-06 13:45。前は火矢台の 25 手前の沢の中 13.2 で、
		-- 沢を攻める味方の部隊と開始時から当たった）。沢の中心から 90〜100（搦手番の 95.7 と同じ程度）、火矢台から 25 以上。
		-- 迎え撃つ範囲 40 は、沢の中心にも沢の範囲（南の縁）にも届かない
		local ban3, naka3 = kyoriOf("TekiBan3")
		expect(naka3).toBe(false)
		expect(ban3 >= 90 and ban3 <= 100).toBe(true)
		local sawa = mejirushi.kyoten.HigashiSawa
		local zure3 = butaiOf("TekiBan3").deruZure :: { x: number, z: number }
		local x3, z3 = sawa.x + zure3.x, sawa.z + zure3.z
		local hiyadai = Heiki.get(STAGE_ID, "Hiyadai") :: Heiki.Teigi
		expect(math.sqrt((x3 - hiyadai.x) ^ 2 + (z3 - hiyadai.z) ^ 2) >= 25).toBe(true)
		-- 点から拠点の範囲（矩形）までの距離。中なら 0
		local function hankeiMadeOf(x: number, z: number, han: Haichi.KyotenIchi): number
			local dx = math.max(math.abs(x - han.x) - han.sizeX / 2, 0)
			local dz = math.max(math.abs(z - han.z) - han.sizeZ / 2, 0)
			return math.sqrt(dx * dx + dz * dz)
		end
		expect(hankeiMadeOf(x3, z3, sawa) > hani).toBe(true)
		-- 4 人とも、持ち場はどの拠点の範囲にも入らない（待つ間に、拠点を攻める味方の部隊と開始時から当たらない）
		for _, id in { "TekiBan1", "TekiBan2", "TekiBan3", "TekiBan4" } do
			local butai = butaiOf(id)
			local c = mejirushi.kyoten[butai.kyoten]
			local zure = butai.deruZure :: { x: number, z: number }
			for kyotenId, han in mejirushi.kyoten do
				local soto = hankeiMadeOf(c.x + zure.x, c.z + zure.z, han) > 0
				if not soto then
					print(`{id} の持ち場が {kyotenId} の範囲の中`)
				end
				expect(soto).toBe(true)
			end
		end
	end
)

test(
	"於兎と宇迦が 1 段のうちに倒されていても、2 段の窮地（令・紫苑の囲み）は飛ばない（#367。2 段が済む時に、まだ発動していない行を起こす）",
	function()
		local dankai = Dankai.new(STAGE_ID) :: Dankai.State
		local kyuchi = Kyuchi.new(STAGE_ID) :: Kyuchi.State
		Dankai.susumu(dankai, false)
		-- 1 段の番のうちに 2 人とも倒した（2 段はまだ番でない）
		Dankai.okiru(dankai, "KariOto")
		Dankai.okiru(dankai, "KariUka")
		local mae = Dankai.susumu(dankai, false)
		expect({ mae.sunda, mae.kyuchiOkosu } :: { any }).toEqual({ {}, {} } :: { any })
		-- 前線の陣を落とすと、1 段と 2 段が同じ呼び出しで済み、2 段の窮地を起こす段として返る
		Dankai.seiatsu(dankai, "ZensenJin")
		local kekka = Dankai.susumu(dankai, false)
		expect(kekka.sunda).toEqual({ "Kaisen", "Kishu" })
		expect(kekka.kyuchiOkosu).toEqual({ "Kishu" })
		expect((kekka.tsugi :: Dankai.Dan).id).toBe("Kojo")
		-- 令と紫苑が罠の地域に入っていなくても、その場で発動する（相手の将が生きて部隊を率いている行）
		local shoList: { Kyuchi.Sho } = {
			{ id = "KariRei", butai = "MikataRei", x = -100, z = 400, health = 1000, heisu = 100 },
			{ id = "KariShion", butai = "MikataShion", x = 100, z = 400, health = 1000, heisu = 100 },
		}
		-- 発動（予兆）の出来事だけを並べる（同じ呼び出しが返す不覚の台詞の出来事 #365 は見ない）
		local okita = {}
		for _, danId in kekka.kyuchiOkosu do
			for _, d in Kyuchi.danOwariOkosu(kyuchi, danId, shoList, 10) do
				if d.shurui == "Yocho" then
					table.insert(okita, `{d.shurui}:{d.wana}:{tostring(d.sho)}`)
				end
			end
		end
		expect(okita).toEqual({ "Yocho:OtoFukuhei:KariRei", "Yocho:UkaFukuhei:KariShion" })
		-- 2 段の番のうちに発動した行は、済む時に重ねて起こさない
		local futsu = Kyuchi.new(STAGE_ID) :: Kyuchi.State
		expect(Kyuchi.okosu(futsu, "OtoFukuhei", shoList[1], 0) ~= nil).toBe(true)
		local nokori = {}
		for _, d in Kyuchi.danOwariOkosu(futsu, "Kishu", shoList, 10) do
			if d.shurui == "Yocho" then
				table.insert(nokori, `{d.shurui}:{d.wana}:{tostring(d.sho)}`)
			end
		end
		expect(nokori).toEqual({ "Yocho:UkaFukuhei:KariShion" })
	end
)

test(
	"宇迦の伏兵の兵は狐火、頭の狐火頭も同じ型紙を大きく着る。イズナの隊の兵は管狐で、イズナの体は変えない。兵数は変えない（#383 #384）",
	function()
		local byId: { [string]: Haichi.Butai } = {}
		for _, butai in haichi.butai do
			byId[butai.id] = butai
		end
		local kitsune, izuna = byId.TekiKyuchi2, byId.TekiBan4
		expect({ kitsune.jonin, kitsune.heiKarada }).toEqual({ "KariKakomi2", "KitsuneBi" })
		expect({ izuna.jonin, izuna.heiKarada }).toEqual({ "KariKogaBan4", "Kudagitsune" })
		-- 兵数は見た目を変える前と同じ
		local heisu = Config.Butai.Heisu[STAGE_ID] :: { [string]: number }
		expect({ heisu.TekiKyuchi2, heisu.TekiBan4 }).toEqual({ 100, 100 })
		-- 再出撃したイズナの隊（帳簿の軍団の ID は配置の部隊の ID）と、作り直した部隊も同じ兵の体
		local chobo = (Gundan.forStage(STAGE_ID)) :: Gundan.State
		expect((Gundan.ofButai(chobo, "TekiBan4") :: Gundan.Gundan).id).toBe("TekiBan4")
		expect(Haichi.heiKaradaOf(haichi.butai, "TekiBan4", "TekiBan4")).toBe("Kudagitsune")
		expect(Haichi.heiKaradaOf(haichi.butai, "TekiBan4Saihen", "TekiBan4")).toBe("Kudagitsune")
		expect(Haichi.heiKaradaOf(haichi.butai, "TekiKyuchi2Zoen1", "TekiKyuchi2")).toBe("KitsuneBi")
		-- ほかの部隊の兵はクランの下忍の体のまま
		for id, butai in byId do
			if id ~= "TekiKyuchi2" and id ~= "TekiBan4" then
				expect(butai.heiKarada).toBe(nil)
			end
		end
		-- 狐火頭は兵と同じ型紙を、兵（大きくしない）よりはっきり大きく着る。型紙を組めていない間は、今までどおり甲賀の下忍の
		-- 型紙を借りて ShikenKaradaScale（KaradaService.readyBodyOf がステージの体 → 自分の型紙の順に引き、無ければ
		-- JoninKotaiService が kariKaradaOf の体を借りる）
		local karada = Stages.karadaOf(STAGE_ID)
		expect(karada.KariKakomi2).toBe(kitsune.heiKarada)
		expect(JoninKarada.scaleOf("KariKakomi2", "KitsuneBi")).toBe(1.5)
		expect(JoninKarada.kariKaradaOf("KariKakomi2", "Tekigun")).toBe("GeninKoga")
		expect(JoninKarada.scaleOf("KariKakomi2", "GeninKoga")).toBe(Config.Appearance.ShikenKaradaScale)
		expect(JoninKarada.bukiNashiKa("KitsuneBi")).toBe(true)
		-- イズナは自分の型紙のまま（大きくせず、武器も今までどおり）。西の伏兵の頭は甲賀の下忍の型紙を借りたまま
		expect(karada.KariKogaBan4).toBe("Izuna")
		expect(JoninKarada.scaleOf("KariKogaBan4", "Izuna")).toBe(1)
		expect(JoninKarada.bukiNashiKa("Izuna")).toBe(false)
		expect(karada.KariKakomi1).toBe(nil)
	end
)

test(
	"将のいない拠点の守備は、敵軍の 2 倍の後で伊賀1・伊賀2 と同じ 45。将の部隊と本丸の 2 隊目は 2 倍のまま（#388）",
	function()
		local shozoku = Haichi.shozokuButaiOf(haichi.butai)
		local byId: { [string]: Haichi.Butai } = {}
		for _, butai in haichi.butai do
			byId[butai.id] = butai
		end
		local kazu = 0
		for _, butaiId in shozoku do
			local butai = byId[butaiId]
			if butai.gun == "Tekigun" and butai.jonin == nil then
				kazu += 1
				expect({ butaiId, Haichi.heisuOf(STAGE_ID, butaiId) }).toEqual({ butaiId, 45 })
			end
		end
		expect(kazu).toBe(13)
		-- 伊賀1・伊賀2 の将のいない守備も 45
		for stageId, ids in { Iga1 = { "Teki4", "Teki5", "Teki7", "Teki8", "Teki9" }, Iga2Shin = { "Teki1", "Teki11" } } do
			for _, butaiId in ids do
				expect(Haichi.heisuOf(stageId, butaiId)).toBe(45)
			end
		end
		-- 本丸の 2 隊目（首領の岩爺の兵）と将の部隊は 2 倍のまま
		expect(Haichi.heisuOf(STAGE_ID, "TekiGanziJo")).toBe(360)
		expect(Haichi.heisuOf(STAGE_ID, "TekiSakuyaJo")).toBe(240)
	end
)
