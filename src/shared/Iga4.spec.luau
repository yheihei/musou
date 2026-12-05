--!strict
-- 伊賀4「封印の岩戸」（題は仮）の骨組み（#362 の PM判断 2026-12-06 03:20。Stages.luau・Haichi.luau・Dankai.luau・Heiki.luau の
-- Iga4）の定義の検査。定義の整合（Haichi.validate・Dankai.check・Heiki.check・EngunMon.check）は Haichi.spec・Dankai.spec・
-- Heiki.spec・EngunMon.spec が全ステージをたどるので、ここでは伊賀4 の中身（選択画面と進行に出ない・区画と拠点 12・門 5 が地図
-- docs/map/iga-4.md のとおり・道筋がつながる・3 つの戦線・敵軍の見た目・1〜3 段・要石）と、岩爺・咲耶が確定した型を同じ表から
-- 読むことを見る。Studio の出撃と通しの確かめの代わりにはしない
local Characters = require("./Characters")
local Config = require("./Config")
local Dankai = require("./Dankai")
local EngunMon = require("./EngunMon")
local Haichi = require("./Haichi")
local Heiki = require("./Heiki")
local Jonin = require("./Jonin")
local JoninKarada = require("./JoninKarada")
local KaoGraphic = require("./KaoGraphic")
local Kata = require("./Kata")
local Keshiki = require("./Keshiki")
local Ketchaku = require("./Ketchaku")
local Mon = require("./Mon")
local Progress = require("./Progress")
local ResultMessage = require("./ResultMessage")
local SelectionRules = require("./SelectionRules")
local Serifu = require("./Serifu")
local Shiki = require("./Shiki")
local ShiroEnjo = require("./ShiroEnjo")
local Shohai = require("./Shohai")
local Stages = require("./Stages")
local TaihiSerifu = require("./TaihiSerifu")
local Ugoki = require("./Ugoki")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local STAGE_ID = "Iga4"
local stage = Stages.get(STAGE_ID) :: Stages.Stage
local haichi = Haichi.get(STAGE_ID) :: Haichi.Haichi
local mejirushi = haichi.shikenMejirushi :: Haichi.ShikenMejirushi
local monList = mejirushi.mon :: { Haichi.MonIchi }
local teigi = Dankai.get(STAGE_ID) :: Dankai.Teigi

-- 地図（docs/map/iga-4.md の「拠点（12）」「門（5）」「要石」の表）の写し。区画の中心からのスタッド（x は東、z は南が +）
local ZU_KYOTEN: { [string]: { any } } = {
	RengoJin = { 0, 510, 100, "Mikatagun", true },
	NishiSugi = { -250, 390, 90, "Tekigun", false },
	SanmonMae = { 0, 380, 90, "Tekigun", false },
	HigashiSawa = { 250, 390, 90, "Tekigun", false },
	SakeNishi = { -240, 180, 90, "Tekigun", false },
	SakeSando = { 0, 160, 90, "Tekigun", false },
	SakeHigashi = { 240, 180, 90, "Tekigun", false },
	KekkaiUchi = { 0, -60, 90, "Tekigun", false },
	HokoraNishi = { -200, -180, 80, "Tekigun", false },
	RoNoHora = { 240, -200, 80, "Tekigun", false },
	IwatoMae = { 0, -260, 80, "Tekigun", false },
	Iwato = { 0, -440, 100, "Tekigun", true },
}
local ZU_MON: { [string]: { any } } = {
	NishiKido = { -250, 300, 40, "NishiSugi", "SakeNishi" },
	Sanmon = { 0, 300, 40, "SanmonMae", "SakeSando" },
	HigashiKido = { 250, 300, 40, "HigashiSawa", "SakeHigashi" },
	KekkaiMon = { 0, 20, 60, "SakeSando", "KekkaiUchi" },
	IwatoMon = { 0, -340, 40, "IwatoMae", "Iwato" },
}
local ZU_KANAME: { [string]: { any } } = {
	KanameNishi = { -180, 100, "SakeNishi", "TekiIshi1" },
	KanameNaka = { 0, 80, "SakeSando", "TekiIshi2" },
	KanameHigashi = { 180, 100, "SakeHigashi", "TekiIshi3" },
}
-- 味方の部隊の将・最初の目標・兵数（docs/map/iga-4.md の仮の値）
local MIKATA: { [string]: { jonin: string, yusen: string, heisu: number } } = {
	MikataGanzi = { jonin = "KariGanziRen", yusen = "NishiSugi", heisu = 200 },
	MikataRei = { jonin = "KariRei", yusen = "NishiSugi", heisu = 200 },
	MikataYui = { jonin = "KariYui", yusen = "NishiSugi", heisu = 150 },
	MikataAtoza = { jonin = "Atoza", yusen = "SanmonMae", heisu = 400 },
	MikataAun = { jonin = "Aun", yusen = "SanmonMae", heisu = 250 },
	MikataSakuya = { jonin = "KariSakuyaRen", yusen = "HigashiSawa", heisu = 200 },
	MikataKarma = { jonin = "Karma", yusen = "HigashiSawa", heisu = 150 },
	MikataAnne = { jonin = "KariAnne", yusen = "HigashiSawa", heisu = 150 },
	MikataShion = { jonin = "KariShion", yusen = "HigashiSawa", heisu = 100 },
}
local SENSEN: { [string]: { string } } = {
	NishiSugi = { "NishiSugi", "SakeNishi", "KekkaiUchi", "HokoraNishi", "IwatoMae", "Iwato" },
	SanmonMae = { "SanmonMae", "SakeSando", "KekkaiUchi", "IwatoMae", "Iwato" },
	HigashiSawa = { "HigashiSawa", "SakeHigashi", "KekkaiUchi", "RoNoHora", "IwatoMae", "Iwato" },
}

local function butaiOf(id: string): Haichi.Butai
	for _, butai in haichi.butai do
		if butai.id == id then
			return butai
		end
	end
	error(`伊賀4 の配置に部隊 {id} が無い`)
end

local function kyoriOf(ax: number, az: number, bx: number, bz: number): number
	return math.sqrt((ax - bx) ^ 2 + (az - bz) ^ 2)
end

-- 区画の中（外周の壁の内側）か
local function kukakuNai(x: number, z: number): boolean
	local hanX = mejirushi.kukakuSizeX / 2 - Config.Mon.Atsusa
	local hanZ = mejirushi.kukakuSizeZ / 2 - Config.Mon.Atsusa
	return math.abs(x) < hanX and math.abs(z) < hanZ
end

-- 拠点 kara から、つながりをたどって着ける拠点の集合。tojita は通れないつながり（Haichi.pairKey）の集合
local function tadoreru(kara: string, tojita: { [string]: boolean }?): { [string]: boolean }
	local mita: { [string]: boolean } = { [kara] = true }
	local machi = { kara }
	while #machi > 0 do
		local ima = table.remove(machi) :: string
		for _, tsunagari in haichi.tsunagari do
			local key = Haichi.pairKey(tsunagari.kyotenA, tsunagari.kyotenB)
			if not (tojita and tojita[key]) then
				local saki = if tsunagari.kyotenA == ima
					then tsunagari.kyotenB
					elseif tsunagari.kyotenB == ima then tsunagari.kyotenA
					else nil
				if saki and not mita[saki] then
					mita[saki] = true
					table.insert(machi, saki)
				end
			end
		end
	end
	return mita
end

test(
	"伊賀4 は選択画面に出ず、本編の進行にも入らない（窓口の Shutsugeki だけ）。伊賀1〜3 の並び・次のステージ・開放は今までどおり",
	function()
		-- 内部の試験用ステージ（伊賀1・敗北確認と同じ決まり）。題は仮
		expect(stage.shiken).toBe(true)
		expect(stage.naibu).toBe(true)
		expect(stage.order).toBe(0)
		expect(stage.next).toBe(nil)
		expect(stage.archived).toBe(nil)
		expect(stage.displayName).toBe("封印の岩戸")
		expect(stage.clan).toBe("Iga")
		expect(stage.kukaku).toBe(STAGE_ID)
		-- 本編は伊賀1 → 伊賀2 → 伊賀3 のまま。伊賀3 の次は書いていない
		expect((Stages.get("Iga3") :: Stages.Stage).next).toBe(nil)
		expect(Stages.nextOf("Iga3")).toBe(nil)
		local moto = Stages.SHIKEN_ENTRY
		for _, entry in { false, true } do
			Stages.SHIKEN_ENTRY = entry
			local story, sentaku, shiken = {}, {}, {}
			for _, item in Stages.storyOf("Iga") do
				table.insert(story, item.id)
			end
			for _, clan in Characters.clanIds do
				for _, item in Stages.sentakuOf(clan) do
					table.insert(sentaku, item.id)
				end
				for _, item in Stages.shikenOf(clan) do
					table.insert(shiken, item.id)
				end
			end
			-- 開放済みと書いた保存データでも、選択と出撃を断る
			local erabu = SelectionRules.checkStageId(STAGE_ID, { "Iga1", "Iga2Shin", "Iga3", STAGE_ID })
			Stages.SHIKEN_ENTRY = moto
			expect(story).toEqual({ "Iga1", "Iga2Shin", "Iga3" })
			expect(table.find(sentaku, STAGE_ID)).toBe(nil)
			expect(table.find(shiken, STAGE_ID)).toBe(nil)
			expect({ sentaku[1], sentaku[2], sentaku[3] }).toEqual({ "Iga1", "Iga2Shin", "Iga3" })
			expect(erabu).toBe("UnknownStage")
		end
		-- 窓口の出撃のために、定義と配置は引ける
		expect(Stages.isAvailable(STAGE_ID)).toBe(true)
		expect(Haichi.isReady(STAGE_ID)).toBe(true)
		expect(Haichi.validate(haichi, stage)).toEqual({})
		-- 勝っても、クリアにも開放にも残らない。伊賀3 を勝っても伊賀4 は開かない
		local data = Progress.new()
		for _, id in { "Iga1", "Iga2Shin", "Iga3" } do
			data = Progress.recordClear(data, id)
		end
		expect(data.unlocked).toEqual({ "Iga1", "Iga2Shin", "Iga3" })
		local ato, newly = Progress.recordClear(data, STAGE_ID)
		expect(newly).toEqual({})
		expect(Progress.isCleared(ato, STAGE_ID)).toBe(false)
		expect(ato.unlocked).toEqual({ "Iga1", "Iga2Shin", "Iga3" })
		-- 伊賀4 だけの UI・カメラ・景色・炎上の行は無い（行が無ければ既定に落ちる）
		expect(stage.eyecatch).toBe(nil)
		expect(stage.eventScenes).toEqual({})
		expect(stage.shiro).toBe(nil)
		expect(stage.michiShoheki).toBe(nil)
		expect(stage.kataYami).toBe(nil)
		expect(stage.gundan).toBe(true)
		expect(Keshiki.of(STAGE_ID)).toBe(nil)
		expect(ShiroEnjo.of(STAGE_ID)).toBe(nil)
	end
)

test(
	"区画は 800 × 1200・中心 (0, -11500)。拠点 12・門 5 は地図（docs/map/iga-4.md）のとおりで、ほかの灰箱の区画（伊賀2・伊賀3）と 1024 以上離れる",
	function()
		expect(mejirushi.kukakuSizeX).toBe(800)
		expect(mejirushi.kukakuSizeZ).toBe(1200)
		expect(mejirushi.kariKukaku).toEqual({ x = 0, z = -11500 })
		-- 灰箱は Studio だけ作る（伊賀2・伊賀3 と同じ）
		expect(table.find(Haichi.kariKukakuWake(true).tsukuru, STAGE_ID) ~= nil).toBe(true)
		expect(table.find(Haichi.kariKukakuWake(false).tsukuranai, STAGE_ID) ~= nil).toBe(true)
		local kazu = 0
		for _, kyoten in haichi.kyoten do
			kazu += 1
			local zu = ZU_KYOTEN[kyoten.id]
			assert(zu, `拠点 {kyoten.id} が地図の写しに無い`)
			expect(mejirushi.kyoten[kyoten.id]).toEqual({ x = zu[1], z = zu[2], sizeX = zu[3], sizeZ = zu[3] })
			expect(kyoten.gun).toBe(zu[4])
			expect(kyoten.honjin).toBe(zu[5])
			-- 範囲ごと区画の内
			local han = zu[3] / 2
			expect(kukakuNai(zu[1] - han, zu[2] - han) and kukakuNai(zu[1] + han, zu[2] + han)).toBe(true)
		end
		expect(kazu).toBe(12)
		expect(#monList).toBe(5)
		for _, mon in monList do
			local zu = ZU_MON[mon.id]
			assert(zu, `門 {mon.id} が地図の写しに無い`)
			expect({ mon.x, mon.z, mon.haba, mon.kyotenA, mon.kyotenB } :: { any }).toEqual(zu)
			expect(kukakuNai(mon.x - mon.haba / 2, mon.z) and kukakuNai(mon.x + mon.haba / 2, mon.z)).toBe(true)
			-- 門の線は、どの拠点の範囲にも掛からない
			for id, ichi in mejirushi.kyoten do
				expect(`{mon.id} {id} {math.abs(ichi.z - mon.z) > ichi.sizeZ / 2}`).toBe(`{mon.id} {id} true`)
			end
		end
		-- 拠点の範囲は重ならない
		for a, ia in mejirushi.kyoten do
			for b, ib in mejirushi.kyoten do
				if a < b then
					local hanareru = math.abs(ia.x - ib.x) >= (ia.sizeX + ib.sizeX) / 2
						or math.abs(ia.z - ib.z) >= (ia.sizeZ + ib.sizeZ) / 2
					expect(`{a} {b} {hanareru}`).toBe(`{a} {b} true`)
				end
			end
		end
		-- 出撃地点は連合の本陣の中に 4 つ、北向き
		local chiten = mejirushi.shutsugekiChiten :: { Haichi.ShutsugekiIchi }
		expect(#chiten).toBe(Config.Party.MaxMembers)
		local honjin = mejirushi.kyoten.RengoJin
		for _, ichi in chiten do
			expect(ichi.z).toBe(530)
			expect(ichi.facing).toBe(0)
			expect(math.abs(ichi.x - honjin.x) < honjin.sizeX / 2 and math.abs(ichi.z - honjin.z) < honjin.sizeZ / 2).toBe(
				true
			)
		end
		-- ほかの灰箱の区画と、縁どうしが StreamingTargetRadius の既定（1024）以上離れる（ADR 0006）。ロビー（原点）からも
		local chushin = mejirushi.kariKukaku :: { x: number, z: number }
		local hikaku = 0
		for stageId, item in Haichi.definitions do
			local m = item.shikenMejirushi
			if stageId ~= STAGE_ID and m and m.kariKukaku then
				hikaku += 1
				local dx = math.abs(m.kariKukaku.x - chushin.x) - (m.kukakuSizeX + mejirushi.kukakuSizeX) / 2
				local dz = math.abs(m.kariKukaku.z - chushin.z) - (m.kukakuSizeZ + mejirushi.kukakuSizeZ) / 2
				expect(`{stageId} {math.max(dx, dz) >= 1024}`).toBe(`{stageId} true`)
			end
		end
		expect(hikaku).toBe(2)
		expect(math.abs(chushin.z) - mejirushi.kukakuSizeZ / 2 >= 1024).toBe(true)
	end
)

test(
	"道筋: つながりは 13 本で、全部の拠点が連合の本陣からたどれる。門 5 つは開始時に閉じて味方軍を止め、閉じている間は門の先へたどれない。門をくぐるつながりは口の中をまっすぐ南北に横切る",
	function()
		expect(#haichi.tsunagari).toBe(13)
		expect(#mejirushi.tsunagari).toBe(13)
		local zenbu = tadoreru("RengoJin")
		for _, kyoten in haichi.kyoten do
			expect(`{kyoten.id} {zenbu[kyoten.id] == true}`).toBe(`{kyoten.id} true`)
		end
		-- 門を全部閉じると、麓の 4 拠点だけ。麓の 3 つの門を開けると裂け目 3 つまで。結界の門を開けると岩戸前まで
		local keyOf: { [string]: string } = {}
		for _, mon in monList do
			expect(mon.aki).toBe(false)
			expect(mon.tojiTomeru).toEqual({ "Mikatagun" })
			keyOf[mon.id] = Haichi.pairKey(mon.kyotenA, mon.kyotenB)
		end
		local function kazoe(aita: { string }): { string }
			local tojita: { [string]: boolean } = {}
			for id, key in keyOf do
				if not table.find(aita, id) then
					tojita[key] = true
				end
			end
			local list = {}
			for id in tadoreru("RengoJin", tojita) do
				table.insert(list, id)
			end
			table.sort(list)
			return list
		end
		expect(kazoe({})).toEqual({ "HigashiSawa", "NishiSugi", "RengoJin", "SanmonMae" })
		local fumoto = { "NishiKido", "Sanmon", "HigashiKido" }
		expect(kazoe(fumoto)).toEqual({
			"HigashiSawa",
			"NishiSugi",
			"RengoJin",
			"SakeHigashi",
			"SakeNishi",
			"SakeSando",
			"SanmonMae",
		})
		expect(#kazoe({ "NishiKido", "Sanmon", "HigashiKido", "KekkaiMon" })).toBe(11)
		expect(table.find(kazoe({ "NishiKido", "Sanmon", "HigashiKido", "KekkaiMon" }), "Iwato")).toBe(nil)
		-- 麓の線（z 300）に 3 つ並び、3 つの壁を合わせると区画を端から端まで仕切る（分け目は x -125 と 125）
		local hashi = mejirushi.kukakuSizeX / 2
		expect({ Mon.hashiOf(monList[1], mejirushi.kukakuSizeX, monList) }).toEqual({ -hashi, -125 })
		expect({ Mon.hashiOf(monList[2], mejirushi.kukakuSizeX, monList) }).toEqual({ -125, 125 })
		expect({ Mon.hashiOf(monList[3], mejirushi.kukakuSizeX, monList) }).toEqual({ 125, hashi })
		expect({ Mon.hashiOf(monList[4], mejirushi.kukakuSizeX, monList) }).toEqual({ -hashi, hashi })
		expect({ Mon.hashiOf(monList[5], mejirushi.kukakuSizeX, monList) }).toEqual({ -hashi, hashi })
		-- 道の折れ線（拠点の中心 → 経由点 → 拠点の中心）は、門の線を、その門の口の中で x を変えずに横切る。門の無い
		-- つながりは、どの門の線も横切らない
		for _, ichi in mejirushi.tsunagari do
			local ten = { mejirushi.kyoten[ichi.kyotenA] :: { x: number, z: number } }
			for _, keiyu in ichi.keiyuten do
				table.insert(ten, keiyu)
				expect(kukakuNai(keiyu.x, keiyu.z)).toBe(true)
			end
			table.insert(ten, mejirushi.kyoten[ichi.kyotenB])
			local key = Haichi.pairKey(ichi.kyotenA, ichi.kyotenB)
			for _, mon in monList do
				-- 同じ線に並ぶほかの門のつながりは、その門の口をくぐる（その門の番で見る）
				local hokaNoMon = false
				for _, tonari in monList do
					if tonari.id ~= mon.id and tonari.z == mon.z and keyOf[tonari.id] == key then
						hokaNoMon = true
					end
				end
				if hokaNoMon then
					continue
				end
				local yokogiru = 0
				for index = 1, #ten - 1 do
					local a, b = ten[index], ten[index + 1]
					if (a.z - mon.z) * (b.z - mon.z) < 0 then
						yokogiru += 1
						expect(a.x).toBe(b.x)
						expect(math.abs(a.x - mon.x) < mon.haba / 2).toBe(true)
					end
				end
				expect(`{key} {mon.id} {yokogiru}`).toBe(`{key} {mon.id} {if keyOf[mon.id] == key then 1 else 0}`)
			end
		end
	end
)

test(
	"味方の 9 人は 3 つの戦線（西 = 岩爺・令・結、参道 = アトザ・アウン、東 = 咲耶・カルマ・餡音・紫苑）の部隊の将で、兵は合計 2000。ハヤテは首領のまま本陣。連合のクランは風魔と甲賀",
	function()
		expect(stage.shuryo).toEqual({ mikatagun = "Hayate", tekigun = nil })
		expect(stage.rengo).toEqual({ mikatagun = { "Fuma", "Koga" } })
		expect(stage.shuryoDoko).toBe(nil)
		expect(stage.goeiButai).toBe(nil)
		local gokei = Haichi.heisuOf(STAGE_ID, "MikataHonjin") :: number
		expect(gokei).toBe(200)
		expect(butaiOf("MikataHonjin").jonin).toBe(nil)
		local kazu = 0
		for _, butai in haichi.butai do
			if butai.gun ~= "Mikatagun" or butai.id == "MikataHonjin" then
				continue
			end
			kazu += 1
			local kitai = MIKATA[butai.id]
			assert(kitai, `味方の部隊 {butai.id} が期待の表に無い`)
			expect(butai.jonin).toBe(kitai.jonin)
			expect(butai.hoshin).toBe("Koryaku")
			expect(butai.kyoten).toBe("RengoJin")
			expect(butai.yusen).toBe(kitai.yusen)
			expect(butai.sensen).toEqual(SENSEN[kitai.yusen])
			expect(butai.machi).toBe(nil)
			expect(Haichi.heisuOf(STAGE_ID, butai.id)).toBe(kitai.heisu)
			gokei += kitai.heisu
			expect(table.find(stage.npcs, kitai.jonin) ~= nil).toBe(true)
			-- 戦線の並びは、隣どうしがつながりをたどって着ける（間に並びに無い拠点を挟むのは、結界の門へ集まる参道の裂け目だけ）
			local sensen = butai.sensen :: { string }
			for index = 1, #sensen - 1 do
				local chokusetsu = false
				for _, tsunagari in haichi.tsunagari do
					if
						Haichi.pairKey(tsunagari.kyotenA, tsunagari.kyotenB)
						== Haichi.pairKey(sensen[index], sensen[index + 1])
					then
						chokusetsu = true
					end
				end
				local sakeme = sensen[index] == "SakeNishi" or sensen[index] == "SakeHigashi"
				local modoru = sensen[index] == "HokoraNishi" or sensen[index] == "RoNoHora"
				expect(`{butai.id} {sensen[index]} {chokusetsu}`).toBe(
					`{butai.id} {sensen[index]} {not (sakeme or modoru)}`
				)
			end
		end
		expect(kazu).toBe(9)
		expect(gokei).toBe(2000)
		-- 敵軍の倍率は無い（書いた兵数のまま）
		expect(Haichi.bairitsuOf(STAGE_ID, "Tekigun")).toBe(1)
		-- 開始時の士気は敵 80・味方 60
		expect(Shiki.shokiOf(STAGE_ID, "Tekigun")).toBe(80)
		expect(Shiki.shokiOf(STAGE_ID, "Mikatagun")).toBe(60)
		-- 首領の格: 部隊の将のアトザと岩爺は首領の窓、ほかの将は上忍の窓
		for _, entry in Jonin.entriesOf(haichi, stage) do
			local kaku = entry.id == "Hayate" or entry.id == "Atoza" or entry.id == "KariGanziRen"
			expect(`{entry.id} {Jonin.shuryoKakuKa(entry)}`).toBe(`{entry.id} {kaku}`)
		end
	end
)

test(
	"岩爺・咲耶は伊賀2・3 と同じ人物の別の出会いで、確定した型・はめの見張り・動き・体・顔・退避の台詞の組を同じ表から読む（写していない）。令・結・餡音・紫苑も伊賀2 と同じ型と体",
	function()
		local kojin = Config.Kata.Kojin :: { [string]: { [string]: Config.KataDef } }
		local hamari = Config.Kata.Hamari :: { [string]: Config.HamariDef }
		local kari = Config.Kata.Kari :: Config.KariKataSection
		local iga2 = Stages.karadaOf("Iga2Shin")
		for ren, moto in { KariGanziRen = "KariGanzi", KariSakuyaRen = "KariSakuya" } do
			local character = Characters.get(ren) :: Characters.Character
			expect(character.kari).toBe(true)
			expect(character.clan).toBe("Koga")
			expect(Characters.honninOf(ren)).toBe(moto)
			expect(character.displayName).toBe((Characters.get(moto) :: Characters.Character).displayName)
			-- 型の表は同じ表そのもの（共通の口 Kata.kojinOf・Kata.listOf が同じ定義を返す）
			expect(Kata.kojinOf(ren) ~= nil and Kata.kojinOf(ren) == Kata.kojinOf(moto)).toBe(true)
			expect(kojin[ren] == kojin[moto]).toBe(true)
			expect(hamari[ren] ~= nil and hamari[ren] == hamari[moto]).toBe(true)
			expect(kari.Yaku[ren]).toBe(kari.Yaku[moto])
			expect(Kata.kariOf(ren) ~= nil and Kata.kariOf(ren) == Kata.kariOf(moto)).toBe(true)
			expect(Kata.kariBukiNashi(ren)).toBe(Kata.kariBukiNashi(moto))
			-- 武器の持ち方も同じ（右手・左手に持つ武器のモデル）
			expect(character.buki).toBe((Characters.get(moto) :: Characters.Character).buki)
			expect(Characters.teBukiOf(ren)).toBe(Characters.teBukiOf(moto))
			expect(Characters.hidariBukiOf(ren)).toBe(Characters.hidariBukiOf(moto))
			for _, shuryo in { false, true } do
				for _, ireru in { false, true } do
					local a, b = Kata.listOf(shuryo, nil, ren, ireru), Kata.listOf(shuryo, nil, moto, ireru)
					expect(#a > 0 and #a == #b).toBe(true)
					for index, entry in a do
						expect(entry.id).toBe(b[index].id)
						expect(entry.def == b[index].def).toBe(true)
						-- 骨の動きも同じ人物の同じ動き（共通の口 Ugoki.kataWo が引く、人物と動きの名前）
						expect(Ugoki.kataMeiOf(ren, entry.id)).toBe(Ugoki.kataMeiOf(moto, entry.id))
					end
				end
			end
			expect(Ugoki.hitoOf(ren) ~= nil and Ugoki.hitoOf(ren) == Ugoki.hitoOf(moto)).toBe(true)
			-- 体は伊賀2 と同じ型紙（大きさは変えない）、顔と退避の台詞の組は人物で引く
			expect(Stages.karadaOf(STAGE_ID)[ren]).toBe(iga2[moto])
			expect(JoninKarada.scaleOf(ren, Stages.karadaOf(STAGE_ID)[ren])).toBe(1)
			expect(KaoGraphic.get(ren, "Tsujo")).toBe(KaoGraphic.get(moto, "Tsujo"))
			expect(TaihiSerifu.kumiNameOf(ren, nil, STAGE_ID)).toBe(TaihiSerifu.kumiNameOf(moto))
			-- 伊賀3 の闇（総大将の岩爺の乱舞。ID で引く）は、味方の岩爺には掛からない
			for kataId in kojin[ren] do
				expect(Stages.kataYamiOf(ren, kataId)).toBe(nil)
			end
		end
		expect(Kata.kariKiteiOf(STAGE_ID)).toBe(true)
		-- 岩爺だけ首領の格（docs/map/iga-4.md）。伊賀2・3 の岩爺の ID は変えていない
		expect(Characters.shuryoKakuKa("KariGanziRen")).toBe(true)
		expect(Characters.shuryoKakuKa("KariSakuyaRen")).toBe(false)
		expect(Characters.shuryoKakuKa("KariGanzi")).toBe(false)
		expect(Characters.shuryoKakuKa("KariGanziJo")).toBe(false)
		-- 令・結・餡音・紫苑は、伊賀2・3 と同じ ID・同じ型の表（Kata 節の MikataKojin）・同じ体
		for _, id in { "KariRei", "KariYui", "KariAnne", "KariShion" } do
			expect(Stages.karadaOf(STAGE_ID)[id]).toBe(iga2[id])
			for _, entry in Kata.listOf(false, nil, id) do
				expect(entry.def == (Config.Kata.MikataKojin :: any)[id][entry.id]).toBe(true)
			end
		end
		-- アトザ・アウン・カルマは自分の体と型
		for _, id in { "Atoza", "Aun", "Karma" } do
			expect(Stages.karadaOf(STAGE_ID)[id]).toBe(nil)
			expect(kojin[id] ~= nil).toBe(true)
		end
	end
)

test(
	"敵軍は根の国（名前と色は仮の ID）。兵と仮の将の体は敵軍のクラン（風魔）の下忍の型紙を借りる。負けの表示は「根の国軍勝利」で、伊賀1〜3 の表示は今までどおり",
	function()
		expect(stage.tekigun).toBe("Fuma")
		expect(stage.tekigunMitame).toEqual({ id = "NeNoKuni", name = "根の国", iro = { 96, 64, 128 } })
		for id, item in Stages.definitions do
			if id ~= STAGE_ID then
				expect(item.tekigunMitame).toBe(nil)
			end
		end
		expect(Ketchaku.planOf(stage, false, "MikatagunShuryoGekiha").sub).toBe("根の国軍勝利")
		expect(Ketchaku.planOf(Stages.get("Iga1") :: Stages.Stage, false, "MikatagunShuryoGekiha").sub).toBe(
			"風魔軍勝利"
		)
		expect(Ketchaku.planOf(Stages.get("Iga2Shin") :: Stages.Stage, false, "MikatagunShuryoGekiha").sub).toBe(
			"風魔軍勝利"
		)
		expect(Ketchaku.planOf(Stages.get("Iga3") :: Stages.Stage, false, "MikatagunShuryoGekiha").sub).toBe(
			"甲賀軍勝利"
		)
		-- 敵軍の拠点の守備は 11（将なし）。要石を壊しに来る 3 隊は仮の上忍（名の無い上忍の共通の型・軍の下忍の型紙）
		local shubi, ishi = 0, {}
		for _, butai in haichi.butai do
			if butai.gun ~= "Tekigun" then
				continue
			end
			if butai.jonin then
				table.insert(ishi, `{butai.id}:{butai.jonin}:{butai.kyoten}:{butai.heiki}`)
				expect(butai.hoshin).toBe("Koryaku")
				expect(butai.machi).toBe(true)
				expect(butai.saikiNashi).toBe(true)
				local character = Characters.get(butai.jonin) :: Characters.Character
				expect(character.kari).toBe(true)
				expect(character.clan).toBe("Fuma")
				expect(Kata.kojinOf(butai.jonin)).toBe(nil)
				expect(Stages.karadaOf(STAGE_ID)[butai.jonin]).toBe(nil)
				expect(JoninKarada.kariKaradaOf(butai.jonin, "Tekigun")).toBe("GeninFuma")
				expect(TaihiSerifu.kumiNameOf(butai.jonin, nil, STAGE_ID)).toBe("Fuma")
			else
				shubi += 1
				expect(butai.hoshin).toBe("Boei")
				local heisu = Haichi.heisuOf(STAGE_ID, butai.id) :: number
				expect(heisu >= 60 and heisu <= 100).toBe(true)
			end
		end
		expect(shubi).toBe(11)
		expect(ishi).toEqual({
			"TekiIshi1:KariNeBan1:SakeNishi:KanameNishi",
			"TekiIshi2:KariNeBan2:SakeSando:KanameNaka",
			"TekiIshi3:KariNeBan3:SakeHigashi:KanameHigashi",
		})
		expect(Haichi.heisuOf(STAGE_ID, "TekiIshi1")).toBe(100)
		expect(Haichi.heisuOf(STAGE_ID, "TekiIshi2")).toBe(120)
		expect(Haichi.heisuOf(STAGE_ID, "TekiIshi3")).toBe(100)
		-- 3 人の名前は重ならず、3 字まで
		local namae = {}
		for index = 1, 3 do
			local character = Characters.get(`KariNeBan{index}`) :: Characters.Character
			table.insert(namae, character.displayName)
			expect(utf8.len(character.displayName) :: number <= 3).toBe(true)
		end
		expect(namae).toEqual({ "糸番", "参道番", "沢番" })
		-- 裂け目 3 つは援軍の門（2 段の番から。送り先は、つながっている拠点）
		expect(EngunMon.listOf(haichi)).toEqual({
			{ mon = "SakeNishi", gun = "Tekigun", dan = "Sakeme", saki = "SakeSando" },
			{ mon = "SakeSando", gun = "Tekigun", dan = "Sakeme", saki = "KekkaiUchi" },
			{ mon = "SakeHigashi", gun = "Tekigun", dan = "Sakeme", saki = "SakeSando" },
		})
	end
)

test(
	"段は 3 つ: 山門前の陣（麓の門 3 つが開く）→ 裂け目 3 つ（要石を壊しに来る 3 隊が出る）→ 要石 3 つ（結界の門が開く）。3 段が済むと表の勝ちの理由で終わる（仮の終わり）",
	function()
		local ids = {}
		for _, dan in teigi.dan do
			table.insert(ids, dan.id)
			expect(Serifu.textOf(dan.mokuhyo) ~= nil).toBe(true)
		end
		expect(ids).toEqual({ "Sanmon", "Sakeme", "Kanameishi" })
		expect(Serifu.textOf("DankaiIga4Sanmon")).toBe("山門前の陣を落とせ！")
		expect(Serifu.textOf("DankaiIga4Sakeme")).toBe("裂け目を閉じよ！")
		expect(Serifu.textOf("DankaiIga4Kanameishi")).toBe("要石を守り切れ！")
		expect(Shohai.isVictory(teigi.shori)).toBe(true)
		expect(ResultMessage.reasons[teigi.shori] ~= nil).toBe(true)
		expect(Dankai.kachiTomeru(STAGE_ID)).toBe(true)
		expect(teigi.tsuiju).toBe(nil)
		expect(teigi.kyoteki).toBe(nil)
		expect(teigi.kyuchi).toBe(nil)
		expect(teigi.oiteMugen).toBe(nil)
		local koka: { string } = {}
		for _, dan in teigi.dan do
			for _, item in dan.koka or {} do
				local nakami = if item.shurui == "MonAkeru" then item.mon else table.concat(item.butai or {}, ",")
				table.insert(koka, `{dan.id}:{item.shurui}:{nakami}`)
			end
		end
		expect(koka).toEqual({
			"Sanmon:MonAkeru:NishiKido",
			"Sanmon:MonAkeru:Sanmon",
			"Sanmon:MonAkeru:HigashiKido",
			"Sakeme:Shutsugen:TekiIshi1,TekiIshi2,TekiIshi3",
			"Kanameishi:MonAkeru:KekkaiMon",
		})
		-- 岩戸（5 段で開く予定）は、まだどの段も開けない
		expect(table.find(koka, "Kanameishi:MonAkeru:IwatoMon")).toBe(nil)
		-- 通しでたどる
		local state = Dankai.new(STAGE_ID) :: Dankai.State
		local kekka = Dankai.susumu(state, false)
		expect(kekka.sunda).toEqual({})
		expect((kekka.tsugi :: Dankai.Dan).id).toBe("Sanmon")
		expect(Dankai.taishoListOf(state)).toEqual({ "SanmonMae" })
		-- 西の杉林・東の沢を落としても 1 段は済まない
		Dankai.seiatsu(state, "NishiSugi")
		Dankai.seiatsu(state, "HigashiSawa")
		expect(Dankai.susumu(state, false).sunda).toEqual({})
		Dankai.seiatsu(state, "SanmonMae")
		kekka = Dankai.susumu(state, false)
		expect(kekka.sunda).toEqual({ "Sanmon" })
		expect((kekka.tsugi :: Dankai.Dan).id).toBe("Sakeme")
		expect(Dankai.taishoListOf(state)).toEqual({ "SakeNishi", "SakeSando", "SakeHigashi" })
		Dankai.seiatsu(state, "SakeHigashi")
		Dankai.seiatsu(state, "SakeNishi")
		expect(Dankai.susumu(state, false).sunda).toEqual({})
		expect(Dankai.taishoListOf(state)).toEqual({ "SakeSando" })
		Dankai.seiatsu(state, "SakeSando")
		kekka = Dankai.susumu(state, false)
		expect(kekka.sunda).toEqual({ "Sakeme" })
		expect((kekka.tsugi :: Dankai.Dan).id).toBe("Kanameishi")
		-- 3 段は要石（攻城兵器の仕組み）。壊しに来る 3 人を倒しても済まない。3 つとも働いたら済む
		expect((Dankai.imaOf(state) :: Dankai.Dan).joken).toEqual({
			shurui = "HeikiZenin",
			heikiList = { "KanameNishi", "KanameNaka", "KanameHigashi" },
		})
		for index = 1, 3 do
			Dankai.okiru(state, `KariNeBan{index}`)
		end
		expect(Dankai.susumu(state, false).sunda).toEqual({})
		expect(Dankai.nokoriOf(state)).toEqual({ "KanameNishi", "KanameNaka", "KanameHigashi" })
		expect(Dankai.taishoListOf(state)).toEqual({ "SakeNishi", "SakeSando", "SakeHigashi" })
		Dankai.hataraita(state, "KanameNaka")
		Dankai.hataraita(state, "KanameHigashi")
		kekka = Dankai.susumu(state, false)
		expect(kekka.sunda).toEqual({})
		expect(kekka.owari).toBe(false)
		expect(Dankai.nokoriOf(state)).toEqual({ "KanameNishi" })
		Dankai.hataraita(state, "KanameNishi")
		kekka = Dankai.susumu(state, false)
		expect(kekka.sunda).toEqual({ "Kanameishi" })
		expect(kekka.tsugi).toBe(nil)
		expect(kekka.owari).toBe(true)
		-- 窓口で段を進めても（SusumeDankai。条件を待たない）、同じ順に 3 つ済む
		local tobasu = Dankai.new(STAGE_ID) :: Dankai.State
		Dankai.susumu(tobasu, false)
		expect(Dankai.tobasu(tobasu).sunda).toEqual({ "Sanmon" })
		expect(Dankai.tobasu(tobasu).sunda).toEqual({ "Sakeme" })
		local saigo = Dankai.tobasu(tobasu)
		expect(saigo.sunda).toEqual({ "Kanameishi" })
		expect(saigo.owari).toBe(true)
		-- 勝ちの決着は、ステージの締め台詞の行と敵軍の首領が無いままで組める
		local kachi = Ketchaku.planOf(stage, true, teigi.shori)
		expect(kachi.victory).toBe(true)
		expect(kachi.title).toBe("伊賀軍勝利")
		expect(kachi.kaiwa).toBe(nil)
		expect(Ketchaku.totalOf(kachi) > 0).toBe(true)
	end
)

test(
	"要石 3 つは地図の場所（区画の内）に、3 段の番の間だけ、手前の裂け目が味方軍のものなら出る。守る秒・耐久・出し直しは伊賀3 の攻城兵器と同じ値で、働きに門を書かない（門は 3 つそろった時に段の効果で開く）",
	function()
		local list = Heiki.listOf(STAGE_ID)
		expect(#list).toBe(3)
		expect(Heiki.yaguraListOf(STAGE_ID)).toEqual({})
		for _, item in list do
			local zu = ZU_KANAME[item.id]
			assert(zu, `要石 {item.id} が地図の写しに無い`)
			expect({ item.x, item.z, item.kyoten } :: { any }).toEqual({ zu[1], zu[2], zu[3] })
			expect(item.dan).toBe("Kanameishi")
			expect(item.mitame).toBe("Kanameishi")
			expect(item.hataraki).toEqual({})
			expect(item.utsu).toBe(nil)
			expect(item.yagura).toBe(nil)
			expect(Heiki.nameOf(item.id)).toBe(item.name)
			expect(kukakuNai(item.x, item.z)).toBe(true)
			-- 閉じた結界の門の線（z 20）の外（南）で、麓の門の線（z 300）の内（北）。どの拠点の範囲にも入らない
			expect(item.z > 20 + Config.Mon.Atsusa and item.z < 300 - Config.Mon.Atsusa).toBe(true)
			for id, ichi in mejirushi.kyoten do
				local naka = math.abs(item.x - ichi.x) <= ichi.sizeX / 2 and math.abs(item.z - ichi.z) <= ichi.sizeZ / 2
				expect(`{item.id} {id} {naka}`).toBe(`{item.id} {id} false`)
			end
			-- 手前の裂け目から歩いて届く近さ
			local kyoten = mejirushi.kyoten[item.kyoten]
			expect(kyoriOf(item.x, item.z, kyoten.x, kyoten.z) <= 110).toBe(true)
			-- 出る → 60 秒守り切ると働く。壊されたら 60 秒後に出し直す（Config の Heiki 節。伊賀3 と同じ値）
			local state = Heiki.new(item.id)
			expect(Heiki.susumu(state, 1, { ban = false, kyotenMikata = true, damage = 0 })).toEqual({})
			expect(Heiki.susumu(state, 1, { ban = true, kyotenMikata = false, damage = 0 })).toEqual({})
			expect(Heiki.susumu(state, 1, { ban = true, kyotenMikata = true, damage = 0 })).toEqual({ "Deta" })
			expect(state.nokori).toBe(Config.Heiki.MamoruByo)
			local kowasu = Heiki.susumu(state, 1, { ban = true, kyotenMikata = true, damage = Config.Heiki.MaxTaikyu })
			expect(table.find(kowasu, "Kowasareta") ~= nil).toBe(true)
			expect(state.nokori).toBe(Config.Heiki.DashiNaoshiByo)
			expect(Heiki.susumu(state, Config.Heiki.DashiNaoshiByo, { ban = true, kyotenMikata = true, damage = 0 })).toEqual({
				"Deta",
			})
			expect(Heiki.susumu(state, Config.Heiki.MamoruByo, { ban = true, kyotenMikata = true, damage = 0 })).toEqual({
				"Hataraita",
			})
			-- 壊しに来る隊は、要石を壊せる距離の内（余裕 5）の、結界の門の口の側に出る。門の線の外（南）で、区画の内
			local butai = butaiOf(zu[4])
			expect(butai.heiki).toBe(item.id)
			expect(butai.kyoten).toBe(item.kyoten)
			local zure = butai.deruZure :: { x: number, z: number }
			local x, z = kyoten.x + zure.x, kyoten.z + zure.z
			local kuchi = monList[4]
			expect(kuchi.id).toBe("KekkaiMon")
			expect(kyoriOf(x, z, item.x, item.z) <= Config.Heiki.KogekiKyori - 5).toBe(true)
			expect(kyoriOf(x, z, kuchi.x, kuchi.z) < kyoriOf(item.x, item.z, kuchi.x, kuchi.z)).toBe(true)
			expect(z > kuchi.z + Config.Mon.Atsusa).toBe(true)
			expect(kukakuNai(x, z)).toBe(true)
			-- 守りに来るのは、その裂け目が戦線の並びにある味方の部隊（西 3・参道 2・東 4）
			local mamoru = 0
			for _, mikata in haichi.butai do
				if mikata.gun == "Mikatagun" and Heiki.mamoruKa(item, mikata.sensen) then
					mamoru += 1
				end
			end
			expect(mamoru).toBe(if item.id == "KanameNishi" then 3 elseif item.id == "KanameNaka" then 2 else 4)
		end
		expect(Config.Heiki.MamoruByo).toBe(60)
		expect(Config.Heiki.DashiNaoshiByo).toBe(60)
		-- 兵器を壊しに来ない部隊は、拠点の中心に出る
		for _, butai in haichi.butai do
			if not butai.heiki then
				expect(butai.deruZure).toBe(nil)
			end
		end
	end
)
