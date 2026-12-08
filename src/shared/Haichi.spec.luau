--!strict
local Config = require("./Config")
local Gun = require("./Gun")
local Haichi = require("./Haichi")
local Heitansen = require("./Heitansen")
local Hikei = require("./Hikei")
local Stages = require("./Stages")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local TEST_STAGE = Stages.get("Test") :: Stages.Stage

-- 試験用ステージの配置を写し、changes で一部を書き換えたもの
local function testHaichi(changes: ((Haichi.Haichi) -> ())?): Haichi.Haichi
	local source = Haichi.get("Test") :: Haichi.Haichi
	local copy: Haichi.Haichi = {
		stageId = source.stageId,
		kyoten = table.clone(source.kyoten),
		tsunagari = table.clone(source.tsunagari),
		butai = {},
		mochikomi = Haichi.mochikomiOf(source.stageId),
		shikenMejirushi = nil,
	}
	for _, butai in source.butai do
		table.insert(copy.butai, table.clone(butai))
	end
	if changes then
		changes(copy)
	end
	return copy
end

local function contains(problems: { string }, fragment: string): boolean
	for _, problem in problems do
		if string.find(problem, fragment, 1, true) then
			return true
		end
	end
	return false
end

test("定義表の配置はステージの定義表にあり、検証の問題が無い", function()
	for stageId, haichi in Haichi.definitions do
		expect(haichi.stageId).toBe(stageId)
		local stage = Stages.get(stageId)
		expect(stage ~= nil).toBe(true)
		expect(Haichi.validate(haichi, stage :: Stages.Stage)).toEqual({})
	end
end)

test("試験用ステージは拠点5つで、両軍に本陣が1つずつある", function()
	local haichi = Haichi.get("Test") :: Haichi.Haichi
	expect(#haichi.kyoten).toBe(5)
	expect(Haichi.honjinOf(haichi, "Mikatagun")).toBe("MikataHonjin")
	expect(Haichi.honjinOf(haichi, "Tekigun")).toBe("TekiHonjin")
	expect(TEST_STAGE.shiken).toBe(true)
end)

test(
	"どのステージの拠点にも画面に出す名前があり、同じステージの中で重ならず、拠点 ID をそのまま名前にしない",
	function()
		local missing: { string } = {}
		for stageId, haichi in Haichi.definitions do
			local seen: { [string]: string } = {}
			for _, kyoten in haichi.kyoten do
				local name = kyoten.name
				if not name or name == "" or name == kyoten.id then
					table.insert(missing, `{stageId} {kyoten.id}`)
				elseif seen[name] then
					error(`{stageId} の拠点 {seen[name]} と {kyoten.id} の名前「{name}」が重なる`)
				else
					seen[name] = kyoten.id
				end
			end
		end
		expect(missing).toEqual({})
		-- 試験用ステージは位置と開始時の軍の短い名前（伊賀1の本陣の名前と取り違えない）
		local names: { [string]: string } = {}
		for _, kyoten in (Haichi.get("Test") :: Haichi.Haichi).kyoten do
			names[kyoten.id] = kyoten.name :: string
		end
		expect(names).toEqual({
			MikataHonjin = "味方本陣",
			Nishi = "西",
			Chuo = "中央",
			Higashi = "東",
			TekiHonjin = "敵本陣",
		})
	end
)

test(
	"伊賀第1ステージの仮版は、両軍に本陣1つ、通常拠点は味方軍に3つ・敵軍に6つ、敵軍に首領と上忍3人、味方軍に攻略の2部隊と本陣の守備がある",
	function()
		local haichi = Haichi.get("Iga1") :: Haichi.Haichi
		local stage = Stages.get("Iga1") :: Stages.Stage
		expect(Haichi.isReady("Iga1")).toBe(true)
		expect(#haichi.kyoten).toBe(11)
		for _, gun in { "Mikatagun", "Tekigun" } do
			local honjin, tsujo = 0, 0
			for _, kyoten in haichi.kyoten do
				if kyoten.gun == gun then
					if kyoten.honjin then
						honjin += 1
					else
						tsujo += 1
					end
				end
				-- 拠点の板に出す名前がある
				expect(kyoten.name ~= nil and #(kyoten.name :: string) > 0).toBe(true)
			end
			expect(honjin).toBe(1)
			expect(tsujo).toBe(if gun == "Tekigun" then 6 else 3)
		end
		expect(Haichi.honjinOf(haichi, "Mikatagun")).toBe("IgaHonjin")
		expect(Haichi.honjinOf(haichi, "Tekigun")).toBe("FumaHonjin")
		expect(stage.shuryo.tekigun ~= nil).toBe(true)
		expect(stage.kyotenBan).toBe(true)

		local tekigunJonin, mikataKoryaku, mikataHonjinShubi = {}, {}, 0
		for _, butai in haichi.butai do
			if butai.gun == "Tekigun" and butai.jonin then
				table.insert(tekigunJonin, butai.jonin)
			end
			if butai.gun == "Mikatagun" and butai.hoshin == "Koryaku" then
				table.insert(mikataKoryaku, butai.id)
			end
			if
				butai.gun == "Mikatagun"
				and butai.hoshin == "Boei"
				and butai.kyoten == "IgaHonjin"
				and not butai.jonin
			then
				mikataHonjinShubi += 1
			end
		end
		expect(#tekigunJonin).toBe(3)
		expect(#mikataKoryaku).toBe(2)
		expect(mikataHonjinShubi).toBe(1)
		-- 通常の伊賀1は秘計を持ち込まない（#135 の PM判断 10/20 朝。敵の秘計は敗北確認用で確かめる）
		expect(Haichi.mochikomiOf("Iga1")).toEqual({})
		-- 位置はプレースの目印に持つ（試験用ステージのようにコードに持たない）
		expect(haichi.shikenMejirushi).toBe(nil)
	end
)

test(
	"伊賀1・敗北確認は仮版と同じ拠点とつながりで、崖下と川上の部隊に上忍を足し、敵軍の上忍4人がそろって攻略へ向かう",
	function()
		local iga1 = Haichi.get("Iga1") :: Haichi.Haichi
		local haiboku = Haichi.get("Iga1Haiboku") :: Haichi.Haichi
		expect(Haichi.isReady("Iga1Haiboku")).toBe(true)
		-- 同じ区画の目印（仮版の構成で置いたもの）をそのまま読むので、拠点とつながりは仮版と同じ
		expect(haiboku.kyoten).toEqual(iga1.kyoten)
		expect(haiboku.tsunagari).toEqual(iga1.tsunagari)
		local names = {}
		for _, kyoten in iga1.kyoten do
			table.insert(names, kyoten.id)
		end
		expect(Haichi.compareMejirushi(haiboku, names, iga1.tsunagari)).toEqual({})
		expect(haiboku.shikenMejirushi).toBe(nil)

		-- 部隊は仮版の前の顔ぶれの 7 つで、同じ部隊は開始の拠点が仮版と同じ。味方軍の 2 つは仮版と同じ。兵数は Config.luau の Butai 節の
		-- Heisu.Iga1Haiboku の値で、仮版の将の増量（#117 の PM判断 2026-11-04 09:02）と伊賀1の敵軍の倍率（HeisuBairitsu）は掛けない
		local byId: { [string]: Haichi.Butai } = {}
		for _, butai in haiboku.butai do
			byId[butai.id] = butai
		end
		expect(#haiboku.butai).toBe(7)
		for _, butai in iga1.butai do
			local same = byId[butai.id]
			if same then
				expect(same.gun).toBe(butai.gun)
				expect(same.kyoten).toBe(butai.kyoten)
				if butai.gun == "Mikatagun" then
					expect(same).toEqual(butai)
				end
			end
		end
		for _, id in { "Mikata1", "Teki1", "Teki2", "Teki4", "Teki5" } do
			expect(Haichi.heisuOf("Iga1Haiboku", id)).toBe(30)
		end
		for _, id in { "Mikata2", "Teki3" } do
			expect(Haichi.heisuOf("Iga1Haiboku", id)).toBe(40)
		end
		expect(byId.Teki4.jonin).toBe("ShikenJonin4")
		expect(byId.Teki5.jonin).toBe("ShikenJonin5")
		local koryaku = {}
		for _, butai in haiboku.butai do
			if butai.gun == "Tekigun" and butai.jonin then
				expect(butai.hoshin).toBe("Koryaku")
				table.insert(koryaku, butai.id)
			end
		end
		table.sort(koryaku)
		expect(koryaku).toEqual({ "Teki1", "Teki2", "Teki4", "Teki5" })
		-- 敵軍の本陣の守備は残す
		expect(byId.Teki3.hoshin).toBe("Boei")
		expect(byId.Teki3.jonin).toBe(nil)
	end
)

test(
	"伊賀1・敗北確認だけ、敵軍の上忍1・2と首領が秘計を持ち込み、通常の伊賀1は持ち込みなしのまま（#135 の PM判断 10/20 朝の案B）",
	function()
		expect(Haichi.mochikomiOf("Iga1Haiboku")).toEqual({
			ShikenJonin1 = { "Chohatsu", "Rakuseki" },
			ShikenJonin2 = { "Hyoroko", "Bakuhawana" },
			ShikenShuryo = { "Kishinka", "Daikatsu", "Fukuhei" },
		})
		-- 試験の上忍4・5 は持たない
		local haibokuMochikomi = Haichi.mochikomiOf("Iga1Haiboku")
		expect(haibokuMochikomi.ShikenJonin4).toBe(nil)
		expect(haibokuMochikomi.ShikenJonin5).toBe(nil)
		-- 拠点とつながりの表を仮版と共有していても、持ち込みは通常の伊賀1へ漏れない
		local iga1 = Haichi.get("Iga1") :: Haichi.Haichi
		expect(iga1.mochikomi).toBe(nil)
		expect(Haichi.mochikomiOf("Iga1")).toEqual({})
		-- 返すのは写しなので、書き換えても構成は変わらない
		table.insert(haibokuMochikomi.ShikenJonin1, "Daikakei")
		haibokuMochikomi.ShikenJonin4 = { "Daikakei" }
		expect(Haichi.mochikomiOf("Iga1Haiboku").ShikenJonin1).toEqual({ "Chohatsu", "Rakuseki" })
		expect(Haichi.mochikomiOf("Iga1Haiboku").ShikenJonin4).toBe(nil)
		expect(Haichi.mochikomiOf("Iga1")).toEqual({})
	end
)

test(
	"配置の表の秘計の場所の数。伊賀3 は落石地点も大火計地域も無く、伊賀2 は落石地点だけ。目印をプレースに持つ伊賀1 は表からは分からない（#359）",
	function()
		expect(Haichi.hikeiBashoOf("Iga3")).toEqual({ rakusekiChiten = 0, daikakeiChiiki = 0 })
		expect(Haichi.hikeiBashoOf("Iga2Shin")).toEqual({ rakusekiChiten = 1, daikakeiChiiki = 0 })
		expect(Haichi.hikeiBashoOf("Test")).toEqual({ rakusekiChiten = 2, daikakeiChiiki = 2 })
		-- 伊賀4 の罠の地域（#407）は罠だけの地域（wanaDake）なので、大火計の使える場所に数えない（大火計の枚を渡さない）
		expect(#((Haichi.get("Iga4") :: Haichi.Haichi).shikenMejirushi :: Haichi.ShikenMejirushi).daikakeiChiiki > 0).toBe(
			true
		)
		expect(Haichi.hikeiBashoOf("Iga4")).toEqual({ rakusekiChiten = 0, daikakeiChiiki = 0 })
		expect(Hikei.tsukaeruOf({ "Daikakei", "Rakuseki" }, Haichi.hikeiBashoOf("Iga4") :: Hikei.Basho)).toEqual({})
		expect(Haichi.daikakeiMatoKazu({ {}, { wanaDake = true }, { wanaDake = false } })).toBe(2)
		-- 罠だけの地域の印を持つのは伊賀4 だけ（伊賀1〜3 と試験用ステージの地域は今までどおり）
		for stageId, haichi in Haichi.definitions do
			local mejirushi = haichi.shikenMejirushi
			for _, chiiki in if mejirushi then mejirushi.daikakeiChiiki else {} do
				expect({ stageId, chiiki.id, chiiki.wanaDake } :: { any }).toEqual(
					{ stageId, chiiki.id, if stageId == "Iga4" then true else nil } :: { any }
				)
			end
		end
		-- 伊賀1 と、同じ区画を使う確認用の 2 つは、落石地点と大火計地域をプレースの目印に持つ（サーバーが出撃の時に数える）
		for _, stageId in { "Iga1", "Iga1Haiboku", "Iga1Gundan" } do
			expect(Haichi.hikeiBashoOf(stageId)).toBe(nil)
		end
		expect(Haichi.hikeiBashoOf("Nowhere")).toBe(nil)
	end
)

test(
	"戦場の枚は使える場所のある秘計だけ。伏兵・落石・大火計の持ち込みは、伊賀3 で伏兵だけ、伊賀2 で伏兵と落石、伊賀1 は 3 枚のまま（#359）",
	function()
		local mochikomi = { "Fukuhei", "Rakuseki", "Daikakei" }
		local iga3 = Haichi.hikeiBashoOf("Iga3") :: Hikei.Basho
		expect(Hikei.tsukaeruOf(mochikomi, iga3)).toEqual({ "Fukuhei" })
		-- 伊賀3 で外れるのは落石と大火計だけ。ほかの秘計はどれも残る
		for _, id in Hikei.selectable() do
			expect(Hikei.bashoAru(id, iga3)).toBe(id ~= "Rakuseki" and id ~= "Daikakei")
		end
		expect(Hikei.tsukaeruOf({ "Rakuseki", "Daikakei" }, iga3)).toEqual({})

		-- 伊賀2 は抜け道の落石地点 R1（#334）があり、大火計地域は無い。大火計は今も対象が無くて使えない秘計なので外れる
		local iga2 = Haichi.hikeiBashoOf("Iga2Shin") :: Hikei.Basho
		expect(Hikei.tsukaeruOf(mochikomi, iga2)).toEqual({ "Fukuhei", "Rakuseki" })
		for _, id in Hikei.selectable() do
			expect(Hikei.bashoAru(id, iga2)).toBe(id ~= "Daikakei")
		end

		-- 伊賀1 の目印（docs/map/iga-1.md。落石地点 R1〜R5、大火計地域 D1〜D3）はプレースにあり、今までどおり全部の秘計が残る
		local iga1: Hikei.Basho = { rakusekiChiten = 5, daikakeiChiiki = 3 }
		expect(Hikei.tsukaeruOf(mochikomi, iga1)).toEqual(mochikomi)
		expect(Hikei.tsukaeruOf(Hikei.selectable(), iga1)).toEqual(Hikei.selectable())
		-- 試験用ステージも両方あり、全部残る
		expect(Hikei.tsukaeruOf(mochikomi, Haichi.hikeiBashoOf("Test") :: Hikei.Basho)).toEqual(mochikomi)
	end
)

test(
	"灰箱の区画（kariKukaku。#159）を持つ配置は、出撃地点もコードに持ち、区画の名前はプレースの区画（Iga1・Test）と重ならない",
	function()
		local count = 0
		for stageId, haichi in Haichi.definitions do
			local mejirushi = haichi.shikenMejirushi
			if mejirushi and mejirushi.kariKukaku then
				count += 1
				local stage = Stages.get(stageId) :: Stages.Stage
				-- サーバーが作る区画には出撃地点が無いので、構成の位置から作れること（KukakuService は起動時の検査を省く）
				expect(mejirushi.shutsugekiChiten ~= nil).toBe(true)
				expect(stage.kukaku ~= "Iga1" and stage.kukaku ~= "Test").toBe(true)
			end
		end
		-- 伊賀2 の新しい配置と、伊賀3 の骨組み（#159）と、伊賀4 の骨組み（#362）
		expect(count).toBe(3)
	end
)

test(
	"灰箱の区画は、開発確認用の欄を出している間（Studio）だけ作り、出していない本番のサーバーには作らない（#159 の PM判断 2026-11-17 19:54）",
	function()
		expect(Haichi.kariKukakuWake(true)).toEqual({ tsukuru = { "Iga2Shin", "Iga3", "Iga4" }, tsukuranai = {} })
		expect(Haichi.kariKukakuWake(false)).toEqual({ tsukuru = {}, tsukuranai = { "Iga2Shin", "Iga3", "Iga4" } })
		-- 起動のときに決まる開発確認用の欄の出し分け（Stages.shikenEntryOf）と同じ向き。Studio では作り、本番では作らない
		expect(Haichi.kariKukakuWake(Stages.shikenEntryOf(true)).tsukuru).toEqual({ "Iga2Shin", "Iga3", "Iga4" })
		expect(Haichi.kariKukakuWake(Stages.shikenEntryOf(false)).tsukuru).toEqual({})
		-- プレースに区画のある試験用ステージ（Test など）は、どちらにも入らない
		for _, wake in { Haichi.kariKukakuWake(true), Haichi.kariKukakuWake(false) } do
			expect(table.find(wake.tsukuru, "Test")).toBe(nil)
			expect(table.find(wake.tsukuranai, "Test")).toBe(nil)
		end
	end
)

test(
	"敵軍が秘計を持ち込む試験用ステージと伊賀1・敗北確認では、同じ秘計を2人が持たず、7種を持つ（同じ秘計はパーティーで1人だけ、の決まりを敵軍にも当てる。#135 の PM判断 10/20 11:45）",
	function()
		local stageIds = {}
		for stageId in Haichi.definitions do
			if next(Haichi.mochikomiOf(stageId)) ~= nil then
				table.insert(stageIds, stageId)
			end
		end
		table.sort(stageIds)
		expect(stageIds).toEqual({ "Iga1Haiboku", "Test" })
		local duplicates = {}
		local kindsOf: { [string]: { string } } = {}
		for _, stageId in stageIds do
			local holders: { [string]: { string } } = {}
			for joninId, ids in Haichi.mochikomiOf(stageId) do
				for _, hikeiId in ids do
					local list = holders[hikeiId] or {}
					table.insert(list, joninId)
					holders[hikeiId] = list
				end
			end
			local kinds = {}
			for hikeiId, list in holders do
				table.insert(kinds, hikeiId)
				if #list > 1 then
					table.sort(list)
					table.insert(duplicates, `{stageId} の {hikeiId}: {table.concat(list, "・")}`)
				end
			end
			table.sort(kinds)
			kindsOf[stageId] = kinds
		end
		expect(duplicates).toEqual({})
		-- 持ち込む秘計は7種（大火計は持たない）。伊賀3 は持ち込まない（於兎の伏兵は窮地に置き換えて外した。#339。宇迦の
		-- 大火計も外した。#342）
		local sevenKinds = { "Bakuhawana", "Chohatsu", "Daikatsu", "Fukuhei", "Hyoroko", "Kishinka", "Rakuseki" }
		expect(kindsOf).toEqual({ Iga1Haiboku = sevenKinds, Test = sevenKinds })
	end
)

test("試験用ステージの目印の位置は、すべて試験用区画の範囲に収まる", function()
	local haichi = Haichi.get("Test") :: Haichi.Haichi
	local mejirushi = haichi.shikenMejirushi :: Haichi.ShikenMejirushi
	local halfX, halfZ = mejirushi.kukakuSizeX / 2, mejirushi.kukakuSizeZ / 2
	for _, ichi in mejirushi.kyoten do
		expect(math.abs(ichi.x) + ichi.sizeX / 2 <= halfX).toBe(true)
		expect(math.abs(ichi.z) + ichi.sizeZ / 2 <= halfZ).toBe(true)
	end
	for _, tsunagari in mejirushi.tsunagari do
		for _, point in tsunagari.keiyuten do
			expect(math.abs(point.x) <= halfX and math.abs(point.z) <= halfZ).toBe(true)
		end
	end
end)

test("向きの度を水平の向きにする（北は z の -、東は x の +）", function()
	local function rounded(degrees: number): { number }
		local x, z = Haichi.facingOf(degrees)
		return { math.round(x * 1000) / 1000, math.round(z * 1000) / 1000 }
	end
	expect(rounded(0)).toEqual({ 0, -1 })
	expect(rounded(90)).toEqual({ 1, 0 })
	expect(rounded(180)).toEqual({ 0, 1 })
	expect(rounded(270)).toEqual({ -1, 0 })
end)

test("区画からはみ出すイベントシーンの目印を見つける", function()
	local haichi = testHaichi(function(copy)
		local source = (Haichi.get("Test") :: Haichi.Haichi).shikenMejirushi :: Haichi.ShikenMejirushi
		local shikenMejirushi = table.clone(source)
		shikenMejirushi.eventScene = {
			Shiken = {
				camera = { Zenkei = { x = 0, y = 10, z = 450, lookX = 0, lookY = 0, lookZ = 0 } },
				yakusha = { Hayate = { x = -500, z = 0, facing = 0 } },
			},
		}
		copy.shikenMejirushi = shikenMejirushi
	end)
	local problems = Haichi.validate(haichi, TEST_STAGE)
	expect(contains(problems, "イベントシーン Shiken のカメラ Zenkei が区画の範囲からはみ出す")).toBe(
		true
	)
	expect(contains(problems, "イベントシーン Shiken の役者 Hayate が区画の範囲からはみ出す")).toBe(
		true
	)
end)

test(
	"区画からはみ出す出撃地点と、パーティーの上限人数と違う数の出撃地点を見つける",
	function()
		local haichi = testHaichi(function(copy)
			local source = (Haichi.get("Test") :: Haichi.Haichi).shikenMejirushi :: Haichi.ShikenMejirushi
			local shikenMejirushi = table.clone(source)
			shikenMejirushi.shutsugekiChiten = {
				{ x = 0, z = 112, facing = 0 },
				{ x = 0, z = 450, facing = 0 },
			}
			copy.shikenMejirushi = shikenMejirushi
		end)
		local problems = Haichi.validate(haichi, TEST_STAGE)
		expect(
			contains(
				problems,
				`出撃地点が 2 個で、パーティーの上限人数 {Config.Party.MaxMembers} と違う`
			)
		).toBe(true)
		expect(contains(problems, "出撃地点 2 が区画の範囲からはみ出す")).toBe(true)
		expect(contains(problems, "出撃地点 1 が")).toBe(false)
	end
)

-- #117。出撃した直後に、正面に敵軍の部隊の群れと拠点が見え、すぐには襲われない
test(
	"試験用ステージの出撃地点は、敵軍の部隊の開始の拠点を正面の実体化圏の内に見て、狙われない距離にある",
	function()
		local haichi = Haichi.get("Test") :: Haichi.Haichi
		local mejirushi = haichi.shikenMejirushi :: Haichi.ShikenMejirushi
		local chiten = mejirushi.shutsugekiChiten :: { Haichi.ShutsugekiIchi }
		expect(#chiten).toBe(Config.Party.MaxMembers)
		-- 個体は部隊の位置から Spread の円の中に出て、戦う相手がいなければ自分の位置から HomeRadius の内へ戻る
		local reach = Config.GeninKotai.Spread + Config.GeninKotai.HomeRadius
		for _, ichi in chiten do
			local facingX, facingZ = Haichi.facingOf(ichi.facing)
			local seen = {}
			for _, butai in haichi.butai do
				local kyoten = mejirushi.kyoten[butai.kyoten]
				local dx, dz = kyoten.x - ichi.x, kyoten.z - ichi.z
				local distance = math.sqrt(dx * dx + dz * dz)
				if butai.gun == "Tekigun" then
					expect(distance - reach > Config.EnemyAI.AggroRange).toBe(true)
				end
				if distance <= Config.Jittaikaken.AppearRadius then
					table.insert(seen, butai.id)
					-- 部隊の広がりの縁でも PopDistance より遠いので、視界の中に個体を出せる
					expect(distance - Config.GeninKotai.Spread > Config.GeninKotai.PopDistance).toBe(true)
					-- 体の向きから 30 度の内（出撃した直後のカメラは体の後ろから同じ向きを見る）
					expect((dx * facingX + dz * facingZ) / distance > math.cos(math.rad(30))).toBe(true)
				end
			end
			expect(seen).toEqual({ "Teki1" })
		end
	end
)

test("区画からはみ出す目印の位置を見つける", function()
	local haichi = testHaichi(function(copy)
		local source = (Haichi.get("Test") :: Haichi.Haichi).shikenMejirushi :: Haichi.ShikenMejirushi
		local kyoten = table.clone(source.kyoten)
		kyoten.Higashi = { x = 380, z = 0, sizeX = 80, sizeZ = 80 }
		copy.shikenMejirushi = {
			kukakuSizeX = source.kukakuSizeX,
			kukakuSizeZ = source.kukakuSizeZ,
			kyoten = kyoten,
			tsunagari = source.tsunagari,
			rakusekiChiten = source.rakusekiChiten,
			daikakeiChiiki = source.daikakeiChiiki,
		}
	end)
	expect(
		contains(Haichi.validate(haichi, TEST_STAGE), "拠点 Higashi の目印が区画の範囲からはみ出す")
	).toBe(true)
end)

test("存在しない拠点を指すつながりと部隊を見つける", function()
	local haichi = testHaichi(function(copy)
		table.insert(copy.tsunagari, { kyotenA = "Chuo", kyotenB = "Nowhere" })
		copy.butai[1].kyoten = "Nowhere"
	end)
	local problems = Haichi.validate(haichi, TEST_STAGE)
	expect(contains(problems, "つながり Chuo-Nowhere の拠点 Nowhere が無い")).toBe(true)
	expect(contains(problems, "部隊 Mikata1 の拠点 Nowhere が無い")).toBe(true)
end)

test("重複した拠点 ID・つながり・部隊 ID を見つける", function()
	local haichi = testHaichi(function(copy)
		table.insert(copy.kyoten, { id = "Chuo", honjin = false, gun = "Tekigun" })
		table.insert(copy.tsunagari, { kyotenA = "Nishi", kyotenB = "MikataHonjin" })
		table.insert(copy.butai, table.clone(copy.butai[2]))
	end)
	local problems = Haichi.validate(haichi, TEST_STAGE)
	expect(contains(problems, "拠点 Chuo が2つある")).toBe(true)
	expect(contains(problems, "つながり MikataHonjin-Nishi が2つある")).toBe(true)
	expect(contains(problems, "部隊 Mikata2 が2つある")).toBe(true)
end)

test("本陣が1つでない軍と、開始時に孤立した拠点を見つける", function()
	local haichi = testHaichi(function(copy)
		copy.kyoten[1] = { id = "MikataHonjin", honjin = false, gun = "Mikatagun" }
	end)
	local problems = Haichi.validate(haichi, TEST_STAGE)
	expect(contains(problems, "Mikatagun の本陣が 0 個ある")).toBe(true)
	expect(contains(problems, "開始時に Mikatagun の拠点 Nishi が孤立している")).toBe(true)
end)

test("相手の軍の拠点から始まる部隊を見つける", function()
	local haichi = testHaichi(function(copy)
		copy.butai[1].kyoten = "Chuo"
	end)
	expect(
		contains(
			Haichi.validate(haichi, TEST_STAGE),
			"部隊 Mikata1（Mikatagun）が Tekigun の拠点 Chuo から始まる"
		)
	).toBe(true)
end)

test(
	"優先の攻略目標は伊賀1のカルマの Teki2 だけにあり（竹林。部隊の表を共有する伊賀1・軍団の帳簿も同じ）、敗北確認と試験用ステージには無い",
	function()
		local function yusenOf(stageId: string): { [string]: string }
			local result = {}
			for _, butai in (Haichi.get(stageId) :: Haichi.Haichi).butai do
				result[butai.id] = butai.yusen
			end
			return result
		end
		expect(yusenOf("Iga1")).toEqual({ Teki2 = "Chikurin" })
		expect(yusenOf("Iga1Gundan")).toEqual({ Teki2 = "Chikurin" })
		expect(yusenOf("Iga1Haiboku")).toEqual({})
		expect(yusenOf("Test")).toEqual({})
		for _, butai in (Haichi.get("Iga1") :: Haichi.Haichi).butai do
			if butai.id == "Teki2" then
				-- 防衛から攻略へ（#117 の PM判断追記 2026-11-10）。率いる上忍・始まる拠点・兵数は変えない
				expect(butai.jonin).toBe("Karma")
				expect(butai.hoshin).toBe("Koryaku")
				expect(butai.kyoten).toBe("Fumoto")
			end
		end
		expect(Haichi.heisuOf("Iga1", "Teki2")).toBe(Haichi.heisuOf("Iga1", "Teki1"))
	end
)

test(
	"優先の攻略目標にとどまる印（yusenTodomaru）は、伊賀2 の新しい配置の最初の咲耶と狐白の部隊だけにある（#159 の本人の依頼 2026-11-24）",
	function()
		local aru: { string } = {}
		for stageId, haichi in Haichi.definitions do
			for _, butai in haichi.butai do
				if butai.yusenTodomaru then
					table.insert(aru, `{stageId}.{butai.id}`)
					-- 味方拠点（令と結の持ち場）を攻める攻略の部隊
					expect(butai.hoshin).toBe("Koryaku")
					expect(butai.yusen).toBe("MikataKyoten")
				end
			end
		end
		table.sort(aru)
		expect(aru).toEqual({ "Iga2Shin.TekiKohaku", "Iga2Shin.TekiSakuya" })
		-- 七の砦の 2 度目の出会いと追手には付けない
		for _, butai in (Haichi.get("Iga2Shin") :: Haichi.Haichi).butai do
			if butai.jonin == "KariSakuyaAto" or butai.jonin == "KariKohakuAto" or butai.jonin == "KariGanziAto" then
				expect(butai.yusenTodomaru).toBe(nil)
			end
		end
		-- 優先の攻略目標の無い部隊と、攻略でない部隊には書けない
		local haichi = testHaichi(function(copy)
			copy.butai[3].yusen = "Nishi"
			copy.butai[3].yusenTodomaru = true
		end)
		expect(#Haichi.validate(haichi, TEST_STAGE)).toBe(0)
		haichi = testHaichi(function(copy)
			copy.butai[3].yusenTodomaru = true
			copy.butai[4].yusenTodomaru = true
		end)
		local problems = Haichi.validate(haichi, TEST_STAGE)
		for _, id in { "Teki1", "Teki2" } do
			expect(
				contains(
					problems,
					`部隊 {id} の yusenTodomaru は、優先の攻略目標（yusen）のある攻略の部隊にしか書けない`
				)
			).toBe(true)
		end
	end
)

test(
	"再起してよい回数（saikiKaisu）と再起先の候補（saikiSaki）は上忍の部隊にだけ書ける。回数は 0 以上の整数で、再起させない印と両方は書けない。候補は在る拠点を 1 回ずつ（#366）",
	function()
		-- 試験用ステージの 3 つ目の部隊（上忍が率いる）に書けば、問題は無い
		local haichi = testHaichi(function(copy)
			expect(copy.butai[3].jonin ~= nil).toBe(true)
			copy.butai[3].saikiKaisu = 1
			copy.butai[3].saikiSaki = { "Chuo", "TekiHonjin" }
		end)
		expect(Haichi.validate(haichi, TEST_STAGE)).toEqual({})
		haichi = testHaichi(function(copy)
			copy.butai[3].saikiKaisu = 0
		end)
		expect(Haichi.validate(haichi, TEST_STAGE)).toEqual({})
		-- 誤り
		haichi = testHaichi(function(copy)
			copy.butai[3].saikiKaisu = 1.5
			copy.butai[3].saikiSaki = { "Chuo", "Nai", "Chuo" }
			copy.butai[4].saikiKaisu = -1
			copy.butai[4].saikiNashi = true
			copy.butai[4].saikiSaki = {}
			for _, butai in copy.butai do
				if not butai.jonin then
					butai.saikiKaisu = 1
					butai.saikiSaki = { "Chuo" }
					return
				end
			end
			error("試験用ステージに上忍のいない部隊が無い")
		end)
		local problems = Haichi.validate(haichi, TEST_STAGE)
		local id3, id4 = haichi.butai[3].id, haichi.butai[4].id
		for _, fragment in
			{
				`部隊 {id3} の再起してよい回数（saikiKaisu）が 0 以上の整数でない`,
				`部隊 {id3} の再起先の候補の拠点 Nai が無い`,
				`部隊 {id3} の再起先の候補に拠点 Chuo が 2 回ある`,
				`部隊 {id4} の再起してよい回数（saikiKaisu）が 0 以上の整数でない`,
				`部隊 {id4} に再起させない印（saikiNashi）と再起してよい回数（saikiKaisu）の両方がある`,
				`部隊 {id4} の再起先の候補（saikiSaki）が空`,
				"に率いる上忍がいない（再起するのは上忍だけ）",
				"再起してよい回数のある部隊",
				"再起先の候補のある部隊",
			}
		do
			expect({ fragment, contains(problems, fragment) } :: { any }).toEqual({ fragment, true })
		end
		-- 今のステージで欄を書いているのは伊賀3 の 4 部隊だけ（ほかのステージの再起は今までどおり）
		local kaita = {}
		for stageId, teigi in Haichi.definitions do
			for _, butai in teigi.butai do
				if butai.saikiKaisu ~= nil or butai.saikiSaki ~= nil then
					table.insert(kaita, `{stageId}:{butai.id}`)
				end
			end
		end
		table.sort(kaita)
		expect(kaita).toEqual({ "Iga3:TekiBan4", "Iga3:TekiOen", "Iga3:TekiOto", "Iga3:TekiUka" })
	end
)

test(
	"持ち場で待つ部隊（mochiba。#367）は上忍の部隊にだけ書け、待つ部隊（machi）と両方は書けない。持ち場のずれ（deruZure）は待つ部隊か持ち場で待つ部隊にだけ書ける",
	function()
		-- 試験用ステージの 3 つ目の部隊（上忍が率いる攻略の部隊）に書けば、問題は無い（ずれは省ける = 拠点の中心）
		local haichi = testHaichi(function(copy)
			copy.butai[3].mochiba = true
		end)
		expect(Haichi.validate(haichi, TEST_STAGE)).toEqual({})
		haichi = testHaichi(function(copy)
			copy.butai[3].mochiba = true
			copy.butai[3].deruZure = { x = 0, z = -20 }
		end)
		expect(Haichi.validate(haichi, TEST_STAGE)).toEqual({})
		-- 誤り
		haichi = testHaichi(function(copy)
			copy.butai[3].mochiba = true
			copy.butai[3].machi = true
			copy.butai[4].deruZure = { x = 0, z = -20 }
			for _, butai in copy.butai do
				if not butai.jonin then
					butai.mochiba = true
					return
				end
			end
			error("試験用ステージに上忍のいない部隊が無い")
		end)
		local problems = Haichi.validate(haichi, TEST_STAGE)
		local id3, id4 = haichi.butai[3].id, haichi.butai[4].id
		for _, fragment in
			{
				`部隊 {id3} に待つ部隊（machi）と持ち場で待つ部隊（mochiba）の両方がある`,
				`部隊 {id4} の出る場所のずれ（deruZure）は、待つ部隊（machi）か持ち場で待つ部隊（mochiba）にしか書けない`,
				"に率いる上忍がいない（持ち場で待つのは上忍の部隊だけ）",
			}
		do
			expect({ fragment, contains(problems, fragment) } :: { any }).toEqual({ fragment, true })
		end
		-- 今のステージで欄を書いているのは伊賀3 の 4 部隊と、伊賀4 の西の陽動の風魔の 3 部隊（#399。伊賀1・伊賀2 の出方は
		-- 今までどおり）
		local kaita = {}
		for stageId, teigi in Haichi.definitions do
			for _, butai in teigi.butai do
				if butai.mochiba ~= nil then
					table.insert(kaita, `{stageId}:{butai.id}`)
				end
			end
		end
		table.sort(kaita)
		expect(kaita).toEqual({
			"Iga3:TekiBan1",
			"Iga3:TekiBan2",
			"Iga3:TekiBan3",
			"Iga3:TekiBan4",
			"Iga4:MikataAtoza",
			"Iga4:MikataAun",
			"Iga4:MikataKarma",
		})
	end
)

test(
	"優先の攻略目標の誤り（攻略でない部隊、無い拠点、開始時に自分の軍の拠点）を見つける",
	function()
		-- 試験用ステージの Teki1 は攻略（中央から）、Teki2 は防衛（東）
		local haichi = testHaichi(function(copy)
			copy.butai[3].yusen = "Nishi"
		end)
		expect(#Haichi.validate(haichi, TEST_STAGE)).toBe(0)
		haichi = testHaichi(function(copy)
			copy.butai[3].yusen = "Nai"
			copy.butai[4].yusen = "Nishi"
		end)
		local problems = Haichi.validate(haichi, TEST_STAGE)
		expect(contains(problems, "部隊 Teki1 の優先の攻略目標 Nai が無い")).toBe(true)
		expect(
			contains(problems, "部隊 Teki2 の優先の攻略目標 Nishi は攻略の部隊にしか書けない")
		).toBe(true)
		haichi = testHaichi(function(copy)
			copy.butai[3].yusen = "Higashi"
		end)
		expect(
			contains(
				Haichi.validate(haichi, TEST_STAGE),
				"部隊 Teki1 の優先の攻略目標 Higashi は開始時に自分の軍の拠点"
			)
		).toBe(true)
	end
)

test(
	"追う境界は伊賀2 の新しい配置の七の砦の 3 部隊だけにあり（七の砦から六の砦へ）、ほかの部隊・ほかのステージには無い",
	function()
		-- #159 の PM判断 2026-11-20 15:45「E7-only boss pursuit boundary」
		local function oiKyokaiOf(stageId: string): { [string]: string }
			local result = {}
			for _, butai in (Haichi.get(stageId) :: Haichi.Haichi).butai do
				local oiKyokai = butai.oiKyokai
				if oiKyokai then
					result[butai.id] = `{oiKyokai.moto}>{oiKyokai.saki}`
				end
			end
			return result
		end
		expect(oiKyokaiOf("Iga2Shin")).toEqual({
			TekiGanziAto = "Toride7>Toride6",
			TekiSakuyaAto = "Toride7>Toride6",
			TekiKohakuAto = "Toride7>Toride6",
		})
		local kazu = 0
		for stageId in Stages.definitions do
			if Haichi.get(stageId) and stageId ~= "Iga2Shin" then
				kazu += 1
				expect(oiKyokaiOf(stageId)).toEqual({})
			end
		end
		expect(kazu >= 4).toBe(true)
		local haichi = Haichi.get("Iga2Shin") :: Haichi.Haichi
		for _, butai in haichi.butai do
			if butai.oiKyokai then
				-- 七の砦から始まる、待つ上忍の部隊。再起の決まりは変えない
				expect(butai.jonin ~= nil).toBe(true)
				expect(butai.kyoten).toBe("Toride7")
				expect(butai.machi).toBe(true)
				expect(butai.saikiNashi).toBe(nil)
			end
		end
		expect(#Haichi.validate(haichi, Stages.get("Iga2Shin") :: Stages.Stage)).toBe(0)
	end
)

test(
	"追う境界の誤り（率いる上忍がいない、無い拠点、moto と saki が同じ）を見つける",
	function()
		-- 試験用ステージの Teki2 は試験の上忍2 の部隊（東）、Teki3 は上忍のいない本陣の守備
		local haichi = testHaichi(function(copy)
			copy.butai[4].oiKyokai = { moto = "Higashi", saki = "Chuo" }
		end)
		expect(#Haichi.validate(haichi, TEST_STAGE)).toBe(0)
		haichi = testHaichi(function(copy)
			copy.butai[5].oiKyokai = { moto = "TekiHonjin", saki = "Chuo" }
		end)
		expect(
			contains(
				Haichi.validate(haichi, TEST_STAGE),
				"追う境界のある部隊 Teki3 に率いる上忍がいない"
			)
		).toBe(true)
		haichi = testHaichi(function(copy)
			copy.butai[4].oiKyokai = { moto = "Nai", saki = "Doko" }
		end)
		local problems = Haichi.validate(haichi, TEST_STAGE)
		expect(contains(problems, "部隊 Teki2 の追う境界の拠点 Nai が無い")).toBe(true)
		expect(contains(problems, "部隊 Teki2 の追う境界の拠点 Doko が無い")).toBe(true)
		haichi = testHaichi(function(copy)
			copy.butai[4].oiKyokai = { moto = "Higashi", saki = "Higashi" }
		end)
		expect(contains(Haichi.validate(haichi, TEST_STAGE), "部隊 Teki2 の追う境界の拠点が両方 Higashi")).toBe(
			true
		)
	end
)

test(
	"上忍の誤り（NPC に無い、操作キャラクター、首領、2つの部隊を率いる、クラン違い）を見つける",
	function()
		local haichi = testHaichi(function(copy)
			copy.butai[1].jonin = "Jin"
			copy.butai[3].jonin = "ShikenShuryo"
			copy.butai[4].jonin = "ShikenJonin3"
			copy.butai[5].jonin = "ShikenJonin3"
		end)
		local problems = Haichi.validate(haichi, TEST_STAGE)
		expect(contains(problems, "部隊 Mikata1 の上忍 Jin は操作キャラクター")).toBe(true)
		expect(contains(problems, "部隊 Mikata1 の上忍 Jin がステージの NPC に無い")).toBe(true)
		expect(contains(problems, "部隊 Teki1 の上忍 ShikenShuryo は首領")).toBe(true)
		expect(contains(problems, "上忍 ShikenJonin3 が部隊 Teki2 と Teki3 を率いている")).toBe(true)
		expect(contains(problems, "部隊 Teki2 の上忍 ShikenJonin3 のクランが Tekigun のクランと違う")).toBe(
			true
		)
	end
)

test("兵数が Config.Butai.Heisu に無い部隊を見つける", function()
	local haichi = testHaichi(function(copy)
		copy.butai[1].id = "Mikata9"
	end)
	expect(
		contains(Haichi.validate(haichi, TEST_STAGE), "部隊 Mikata9 の兵数が Config.Butai.Heisu.Test に無い")
	).toBe(true)
	expect(Haichi.heisuOf("Test", "Mikata1")).toBe(30)
	expect(Haichi.heisuOf("Nowhere", "Mikata1")).toBe(nil)
end)

test(
	"伊賀1の敵軍だけ、部隊の開始時の兵数に倍率 1.5 を掛ける（#134 の PM判断 2026-10-24）: 将の部隊は 68、本陣の首領の配下は 90、"
		.. "将のいない守備は 45（#117 の PM判断 2026-11-04 09:02）、味方軍と伊賀1・敗北確認・伊賀1・軍団の帳簿・試験用ステージは表の値のまま",
	function()
		expect(Haichi.bairitsuOf("Iga1", "Tekigun")).toBe(1.5)
		expect(Haichi.bairitsuOf("Iga1", "Mikatagun")).toBe(1)
		for _, stageId in { "Iga1Haiboku", "Iga1Gundan", "Test", "Nowhere" } do
			expect(Haichi.bairitsuOf(stageId, "Tekigun")).toBe(1)
			expect(Haichi.bairitsuOf(stageId, "Mikatagun")).toBe(1)
		end
		local iga1 = {}
		for _, butai in (Haichi.get("Iga1") :: Haichi.Haichi).butai do
			iga1[butai.id] = Haichi.heisuOf("Iga1", butai.id)
		end
		expect(iga1).toEqual({
			Mikata1 = 36,
			Mikata2 = 48,
			Mikata3 = 36,
			Teki1 = 68,
			Teki2 = 68,
			Teki3 = 90,
			Teki4 = 45,
			Teki5 = 45,
			Teki6 = 68,
			Teki7 = 45,
			Teki8 = 45,
			Teki9 = 45,
		})
		for _, stageId in { "Iga1Haiboku", "Iga1Gundan", "Test" } do
			for _, butai in (Haichi.get(stageId) :: Haichi.Haichi).butai do
				expect(Haichi.heisuOf(stageId, butai.id)).toBe(Config.Butai.Heisu[stageId][butai.id])
			end
		end
		-- 配置に無い部隊には倍率を掛けない
		expect(Haichi.heisuOf("Nowhere", "Teki1")).toBe(nil)
	end
)

test(
	"開始時の兵力の倍率は四捨五入で整数にし（0 は 0）、倍率が 1 なら値のまま",
	function()
		-- 伊賀1の敵軍（1.5）
		expect(Haichi.shokiHeiryokuOf("Iga1", "Tekigun", 0)).toBe(0)
		expect(Haichi.shokiHeiryokuOf("Iga1", "Tekigun", 1)).toBe(2)
		expect(Haichi.shokiHeiryokuOf("Iga1", "Tekigun", 3)).toBe(5)
		expect(Haichi.shokiHeiryokuOf("Iga1", "Tekigun", 30)).toBe(45)
		expect(Haichi.shokiHeiryokuOf("Iga1", "Tekigun", 40)).toBe(60)
		expect(Haichi.shokiHeiryokuOf("Iga1", "Tekigun", 90)).toBe(135)
		-- 倍率 1（伊賀1の味方軍・ほかのステージ）
		expect(Haichi.shokiHeiryokuOf("Iga1", "Mikatagun", 90)).toBe(90)
		expect(Haichi.shokiHeiryokuOf("Test", "Tekigun", 90)).toBe(90)
	end
)

test(
	"開始時の兵力の倍率（Config.luau の Butai 節の HeisuBairitsu）は、兵数の表と配置のあるステージに、軍の名前で 0 より大きく書く",
	function()
		for stageId, list in Config.Butai.HeisuBairitsu do
			expect(Config.Butai.Heisu[stageId] ~= nil).toBe(true)
			expect(Haichi.get(stageId) ~= nil).toBe(true)
			for gun, value in list do
				expect(table.find(Gun.list, gun :: Gun.Gun) ~= nil).toBe(true)
				expect(value > 0).toBe(true)
			end
		end
	end
)

test("つながりは向きに関係なく同じキーになる", function()
	expect(Haichi.pairKey("Nishi", "Chuo")).toBe(Haichi.pairKey("Chuo", "Nishi"))
	expect(Haichi.pairKey("Chuo", "Nishi")).toBe("Chuo-Nishi")
end)

test("構成と目印がそろっていれば食い違いは無い", function()
	local haichi = Haichi.get("Test") :: Haichi.Haichi
	local names = {}
	for _, kyoten in haichi.kyoten do
		table.insert(names, kyoten.id)
	end
	local tsunagariPairs = {}
	for _, tsunagari in haichi.tsunagari do
		-- 目印のフォルダの向きは逆でもよい
		table.insert(tsunagariPairs, { kyotenA = tsunagari.kyotenB, kyotenB = tsunagari.kyotenA })
	end
	expect(Haichi.compareMejirushi(haichi, names, tsunagariPairs)).toEqual({})
end)

test("構成にあって目印が無いもの、目印にあって構成に無いものを返す", function()
	local haichi = Haichi.get("Test") :: Haichi.Haichi
	local names = { "MikataHonjin", "Nishi", "Chuo", "Higashi", "Extra" }
	local tsunagariPairs = {
		{ kyotenA = "MikataHonjin", kyotenB = "Nishi" },
		{ kyotenA = "MikataHonjin", kyotenB = "Chuo" },
		{ kyotenA = "Nishi", kyotenB = "Chuo" },
		{ kyotenA = "Chuo", kyotenB = "Higashi" },
		{ kyotenA = "Chuo", kyotenB = "TekiHonjin" },
		{ kyotenA = "Higashi", kyotenB = "TekiHonjin" },
	}
	expect(Haichi.compareMejirushi(haichi, names, tsunagariPairs)).toEqual({
		"拠点 TekiHonjin の目印が無い",
		"目印の拠点 Extra は構成に無い",
		"つながり Nishi-TekiHonjin の目印が無い（拠点の間をまっすぐ結ぶ）",
		"目印のつながり Higashi-TekiHonjin は構成に無い",
	})
end)

test(
	"構成の拠点とつながりの目印が2個以上あれば、数を添えて返す（Studio の複製は同じ名前のまま増える）",
	function()
		local haichi = Haichi.get("Test") :: Haichi.Haichi
		local names = { "MikataHonjin", "Nishi", "Chuo", "Higashi", "TekiHonjin", "Chuo", "Extra", "Extra", "Chuo" }
		local tsunagariPairs = {}
		for _, tsunagari in haichi.tsunagari do
			table.insert(tsunagariPairs, { kyotenA = tsunagari.kyotenA, kyotenB = tsunagari.kyotenB })
		end
		-- 向きが逆のフォルダも同じつながりに数える
		table.insert(tsunagariPairs, { kyotenA = "Nishi", kyotenB = "MikataHonjin" })
		expect(Haichi.compareMejirushi(haichi, names, tsunagariPairs)).toEqual({
			"拠点 Chuo の目印が 3 個ある（1個だけ使う）",
			"目印の拠点 Extra は構成に無い",
			"つながり MikataHonjin-Nishi の目印が 2 個ある（1個だけ使う）",
		})
	end
)

test("落石地点の目印は、つながりで結ばれた区間を指すものだけ使える", function()
	local haichi = Haichi.get("Test") :: Haichi.Haichi
	local usable, problems = Haichi.checkRakusekiChiten(haichi, {
		{ id = "R1", kyotenA = "Chuo", kyotenB = "Higashi" },
		-- 目印の向きは逆でもよい
		{ id = "R2", kyotenA = "Nishi", kyotenB = "MikataHonjin" },
	})
	expect(usable).toEqual({ R1 = true, R2 = true })
	expect(problems).toEqual({})
end)

test(
	"落石地点の ID の重複、存在しない拠点、結ばれていない区間、Attribute の欠けを見つける",
	function()
		local haichi = Haichi.get("Test") :: Haichi.Haichi
		local usable, problems = Haichi.checkRakusekiChiten(haichi, {
			{ id = "R1", kyotenA = "Chuo", kyotenB = "Higashi" },
			{ id = "R1", kyotenA = "Chuo", kyotenB = "TekiHonjin" },
			{ id = "R2", kyotenA = "Chuo", kyotenB = "Nowhere" },
			{ id = "R3", kyotenA = "Higashi", kyotenB = "TekiHonjin" },
			{ id = "R4", kyotenA = "Chuo", kyotenB = nil },
		})
		expect(usable).toEqual({ R1 = true })
		expect(problems).toEqual({
			"落石地点 R1 が2つある",
			"落石地点 R2 の拠点 Nowhere が無い",
			"落石地点 R3 の区間 Higashi-TekiHonjin はつながりで結ばれていない",
			"落石地点 R4 に Attribute の KyotenA・KyotenB が無い",
		})
	end
)

test("退避地点の目印は、本陣を指すものだけ使える", function()
	local haichi = Haichi.get("Test") :: Haichi.Haichi
	local usable, problems = Haichi.checkTaihiChiten(haichi, {
		{ id = "T1", kyoten = "MikataHonjin" },
		{ id = "T1", kyoten = "MikataHonjin" },
		{ id = "T2", kyoten = "Nishi" },
		{ id = "T3", kyoten = "Nowhere" },
		{ id = "T4", kyoten = nil },
		{ id = "T5", kyoten = "TekiHonjin" },
	})
	expect(usable).toEqual({ T1 = true, T5 = true })
	expect(problems).toEqual({
		"退避地点 T1 が2つある",
		"退避地点 T2 の拠点 Nishi は本陣でない",
		"退避地点 T3 の拠点 Nowhere が無い",
		"退避地点 T4 に Attribute の Kyoten が無い",
	})
end)

test(
	"試験用ステージの退避地点は、味方軍の本陣の範囲の外で、敵の体の危険の距離より遠い",
	function()
		local mejirushi = (Haichi.get("Test") :: Haichi.Haichi).shikenMejirushi :: Haichi.ShikenMejirushi
		local chiten = mejirushi.taihiChiten :: { Haichi.TaihiIchi }
		expect(#chiten > 0).toBe(true)
		local honjin = mejirushi.kyoten.MikataHonjin
		for _, ichi in chiten do
			expect(ichi.kyoten).toBe("MikataHonjin")
			local insideX = math.abs(ichi.x - honjin.x) <= honjin.sizeX / 2
			local insideZ = math.abs(ichi.z - honjin.z) <= honjin.sizeZ / 2
			expect(insideX and insideZ).toBe(false)
			local distance = math.sqrt((ichi.x - honjin.x) ^ 2 + (ichi.z - honjin.z) ^ 2)
			expect(distance > Config.Stage.SaishutsugekiKiken).toBe(true)
		end
	end
)

test("大火計地域の ID の重複を見つけ、2つ目は使わない", function()
	local usable, problems = Haichi.checkDaikakeiChiiki({ "D1", "D2", "D1" })
	expect(usable).toEqual({ D1 = true, D2 = true })
	expect(problems).toEqual({ "大火計地域 D1 が2つある" })
end)

test(
	"試験用ステージの落石地点と大火計地域の位置を見つけ、区画からはみ出すものを見つける",
	function()
		local mejirushi = (Haichi.get("Test") :: Haichi.Haichi).shikenMejirushi :: Haichi.ShikenMejirushi
		expect(#mejirushi.rakusekiChiten > 0).toBe(true)
		expect(#mejirushi.daikakeiChiiki > 0).toBe(true)
		local haichi = testHaichi(function(copy)
			local source = (Haichi.get("Test") :: Haichi.Haichi).shikenMejirushi :: Haichi.ShikenMejirushi
			copy.shikenMejirushi = {
				kukakuSizeX = source.kukakuSizeX,
				kukakuSizeZ = source.kukakuSizeZ,
				kyoten = source.kyoten,
				tsunagari = source.tsunagari,
				rakusekiChiten = { { id = "R9", kyotenA = "Chuo", kyotenB = "Higashi", x = 500, z = 0 } },
				daikakeiChiiki = { { id = "D9", x = 380, z = 0, sizeX = 60, sizeZ = 60 } },
			}
		end)
		local problems = Haichi.validate(haichi, TEST_STAGE)
		expect(contains(problems, "落石地点 R9 が区画の範囲からはみ出す")).toBe(true)
		expect(contains(problems, "大火計地域 D9 が区画の範囲からはみ出す")).toBe(true)
	end
)

test(
	"試験用ステージの敵軍の上忍と首領の秘計の持ち込みは、伊賀1・敗北確認と同じ割り当て（#135 の PM判断 10/20 11:45）",
	function()
		expect(Haichi.mochikomiOf("Test")).toEqual({
			ShikenJonin1 = { "Chohatsu", "Rakuseki" },
			ShikenJonin2 = { "Hyoroko", "Bakuhawana" },
			ShikenShuryo = { "Kishinka", "Daikatsu", "Fukuhei" },
		})
	end
)

test(
	"持ち込みは写しで返し、配置の構成の無いステージは空。持ち込みが無くても検証は通る",
	function()
		local first = Haichi.mochikomiOf("Test")
		table.insert(first.ShikenJonin2, "Kishinka")
		first.ShikenJonin3 = { "Kishinka" }
		expect(Haichi.mochikomiOf("Test").ShikenJonin2).toEqual({ "Hyoroko", "Bakuhawana" })
		expect(Haichi.mochikomiOf("Test").ShikenJonin3).toBe(nil)
		expect(Haichi.mochikomiOf("Nowhere")).toEqual({})
		local haichi = testHaichi(function(copy)
			copy.mochikomi = nil
		end)
		expect(Haichi.validate(haichi, TEST_STAGE)).toEqual({})
	end
)

test(
	"秘計を持ち込む味方軍の上忍と首領、配置にいないキャラクターを見つける",
	function()
		local haichi = testHaichi(function(copy)
			local mochikomi = copy.mochikomi :: { [string]: { string } }
			mochikomi.ShikenJonin3 = { "Kishinka" }
			mochikomi.Hayate = { "Daikatsu" }
			mochikomi.Jin = { "Chohatsu" }
		end)
		expect(Haichi.validate(haichi, TEST_STAGE)).toEqual({
			"秘計を持ち込む Hayate は敵軍の上忍でも首領でもない",
			"秘計を持ち込む Jin は敵軍の上忍でも首領でもない",
			"秘計を持ち込む ShikenJonin3 は敵軍の上忍でも首領でもない",
		})
	end
)

test("上限を超える持ち込み、重なり、定義に無い秘計を見つける", function()
	local haichi = testHaichi(function(copy)
		local mochikomi = copy.mochikomi :: { [string]: { string } }
		mochikomi.ShikenJonin1 = { "Kishinka", "Chohatsu", "Daikatsu", "Fukuhei" }
		mochikomi.ShikenJonin2 = { "Daikatsu", "Daikatsu" }
		mochikomi.ShikenShuryo = { "Kishinka", "Nowhere" }
	end)
	expect(Haichi.validate(haichi, TEST_STAGE)).toEqual({
		"ShikenJonin1 の秘計の持ち込みを受け付けない（HikeiLimit）",
		"ShikenJonin2 の秘計の持ち込みを受け付けない（HikeiDuplicate）",
		"ShikenShuryo の秘計の持ち込みを受け付けない（UnknownHikei）",
	})
end)

test(
	"配置の構成があり、拠点と部隊のあるステージだけを出撃できる準備ができたとみなす",
	function()
		expect(Haichi.isReady("Test")).toBe(true)
		expect(Haichi.isReady("Nowhere")).toBe(false)
		for id in Stages.definitions do
			local haichi = Haichi.get(id)
			expect(Haichi.isReady(id)).toBe(haichi ~= nil and #haichi.kyoten > 0 and #haichi.butai > 0)
		end
	end
)

test(
	"伊賀1・軍団の帳簿は伊賀第1ステージの仮版と同じ拠点・つながり・部隊と、倍率を掛ける前の兵数で、秘計を持ち込まない",
	function()
		local iga1 = Haichi.get("Iga1") :: Haichi.Haichi
		local gundan = Haichi.get("Iga1Gundan") :: Haichi.Haichi
		expect(Haichi.isReady("Iga1Gundan")).toBe(true)
		expect(gundan.kyoten).toEqual(iga1.kyoten)
		expect(gundan.tsunagari).toEqual(iga1.tsunagari)
		expect(gundan.butai).toEqual(iga1.butai)
		-- 兵数は仮版の表の値と同じで、伊賀1の敵軍の倍率（#134 の PM判断 2026-10-24）は掛けない。味方軍は伊賀1と同じ数
		for _, butai in iga1.butai do
			expect(Haichi.heisuOf("Iga1Gundan", butai.id)).toBe(Config.Butai.Heisu.Iga1[butai.id])
			if butai.gun == "Mikatagun" then
				expect(Haichi.heisuOf("Iga1Gundan", butai.id)).toBe(Haichi.heisuOf("Iga1", butai.id))
			end
		end
		expect(Haichi.mochikomiOf("Iga1Gundan")).toEqual({})
		expect(gundan.shikenMejirushi).toBe(nil)
	end
)

test(
	"人数を渡すと、敵将の部隊（配置の上忍と加勢の上忍）の開始時の兵数だけ 1・1.2・1.5・2 倍になり、ステージの倍率と一緒に 1 回だけ四捨五入する",
	function()
		expect(Config.PartySize.JoninHeisu).toEqual({ 1, 1.2, 1.5, 2 })
		-- 伊賀1の敵将 45 × 1.5（ステージ）× 人数
		for ninzu, heisu in { 68, 81, 101, 135 } do
			for _, id in { "Teki1", "Teki2", "Teki6", "TekiKasei1" } do
				expect(Haichi.heisuOf("Iga1", id, ninzu)).toBe(heisu)
			end
		end
		-- 人数を省くと 1 人と同じ。人数は 1〜4 に収める
		expect(Haichi.heisuOf("Iga1", "Teki1")).toBe(68)
		expect(Haichi.heisuOf("Iga1", "Teki1", 9)).toBe(135)
		expect(Haichi.heisuOf("Iga1", "Teki1", 0)).toBe(68)
		-- 首領の配下・守備・味方軍は変えない
		for _, id in { "Teki3", "Teki4", "Teki7", "Mikata1", "Mikata2", "Mikata3" } do
			expect(Haichi.heisuOf("Iga1", id, 4)).toBe(Haichi.heisuOf("Iga1", id))
		end
	end
)

-- 配置の開始時の孤立（軍ごとの、孤立した拠点 ID の名前の順）。tsunagari は兵站線の計算に使うつながり
local function koritsuOf(haichi: Haichi.Haichi, tsunagari: { Haichi.Tsunagari }): { [string]: { string } }
	local kyotenList: { Heitansen.Kyoten } = {}
	for _, kyoten in haichi.kyoten do
		table.insert(kyotenList, { id = kyoten.id, gun = kyoten.gun, honjin = kyoten.honjin })
	end
	local result = Heitansen.compute(kyotenList, tsunagari)
	local koritsu = {}
	for _, gun in Gun.list do
		local ids = {}
		for id in result[gun].isolated do
			table.insert(ids, id)
		end
		table.sort(ids)
		koritsu[gun] = ids
	end
	return koritsu
end

test(
	"Iga2Shin は一の砦—八の砦と三の砦—八の砦を兵站だけでつなぎ、敵軍に開始時の孤立が無い。城の中の味方拠点と脱出地点は孤立のまま（#159）",
	function()
		local haichi = Haichi.get("Iga2Shin") :: Haichi.Haichi
		local pairs = {}
		for _, tsunagari in haichi.heitanTsunagari or {} do
			table.insert(pairs, Haichi.pairKey(tsunagari.kyotenA, tsunagari.kyotenB))
		end
		table.sort(pairs)
		expect(pairs).toEqual({ "Toride1-Toride8", "Toride3-Toride8" })
		-- 兵站線（兵站だけのつながりも入れる）
		expect(koritsuOf(haichi, Haichi.heitanMichiOf(haichi))).toEqual({
			Mikatagun = { "DasshutsuChi", "MikataKyoten" },
			Tekigun = {},
		})
		expect(haichi.koritsuKa).toEqual({ "MikataKyoten", "DasshutsuChi" })
		-- 歩く道（tsunagari）だけでは、一〜三の砦は切れたまま（道を足していない）
		expect(koritsuOf(haichi, haichi.tsunagari).Tekigun).toEqual({ "Toride1", "Toride2", "Toride3" })
		-- 終盤の延長（2026-11-27）の九・十・十一の砦は、七の砦から道でつながるので兵站だけのつながりは足していない。
		-- 13 本に、八の砦 → 七の砦の抜け道（#334）
		expect(#haichi.tsunagari).toBe(14)
		for _, tsunagari in haichi.heitanTsunagari or {} do
			local key = Haichi.pairKey(tsunagari.kyotenA, tsunagari.kyotenB)
			for _, michi in haichi.tsunagari do
				expect(Haichi.pairKey(michi.kyotenA, michi.kyotenB) == key).toBe(false)
			end
			-- 目印の道（歩く経由点）と門にも入れない
			local mejirushi = haichi.shikenMejirushi :: Haichi.ShikenMejirushi
			for _, michi in mejirushi.tsunagari do
				expect(Haichi.pairKey(michi.kyotenA, michi.kyotenB) == key).toBe(false)
			end
			for _, mon in mejirushi.mon or {} do
				expect(Haichi.pairKey(mon.kyotenA, mon.kyotenB) == key).toBe(false)
			end
		end
		-- 兵站だけのつながりを持つのはこのステージだけ
		for stageId, other in Haichi.definitions do
			if stageId ~= "Iga2Shin" then
				expect(other.heitanTsunagari).toBe(nil)
				expect(#Haichi.heitanMichiOf(other)).toBe(#other.tsunagari)
			end
		end
	end
)

test(
	"兵站だけのつながりは、拠点が無い・両端が同じ・道のつながりと重なる・二重、を検証で見つける。孤立の許可は兵站線で測り直す",
	function()
		local source = Haichi.get("Iga2Shin") :: Haichi.Haichi
		local stage = Stages.get("Iga2Shin") :: Stages.Stage
		local function kaeta(changes: (Haichi.Haichi) -> ()): { string }
			local copy = table.clone(source)
			changes(copy)
			return Haichi.validate(copy, stage)
		end
		expect(contains(
			kaeta(function(haichi)
				haichi.heitanTsunagari = { { kyotenA = "Toride1", kyotenB = "Nai" } }
			end),
			"兵站だけのつながり Nai-Toride1 の拠点が無い"
		)).toBe(true)
		expect(contains(
			kaeta(function(haichi)
				haichi.heitanTsunagari = { { kyotenA = "Toride1", kyotenB = "Toride1" } }
			end),
			"兵站だけのつながり Toride1-Toride1 の両端が同じ拠点"
		)).toBe(true)
		expect(contains(
			kaeta(function(haichi)
				haichi.heitanTsunagari = { { kyotenA = "Toride2", kyotenB = "Toride1" } }
			end),
			"兵站だけのつながり Toride1-Toride2 は道のつながりにもある"
		)).toBe(true)
		expect(contains(
			kaeta(function(haichi)
				haichi.heitanTsunagari = {
					{ kyotenA = "Toride1", kyotenB = "Toride8" },
					{ kyotenA = "Toride8", kyotenB = "Toride1" },
					{ kyotenA = "Toride3", kyotenB = "Toride8" },
				}
			end),
			"兵站だけのつながり Toride1-Toride8 が重なっている"
		)).toBe(true)
		-- 兵站だけのつながりを外すと、一〜三の砦の孤立が誤りになる（許可の表は計算し直した値）
		local nashi = kaeta(function(haichi)
			haichi.heitanTsunagari = nil
		end)
		for _, id in { "Toride1", "Toride2", "Toride3" } do
			expect(contains(nashi, `開始時に Tekigun の拠点 {id} が孤立している`)).toBe(true)
		end
		-- 一の砦—八の砦だけでは、三の砦が切れたまま
		local ippon = kaeta(function(haichi)
			haichi.heitanTsunagari = { { kyotenA = "Toride1", kyotenB = "Toride8" } }
		end)
		expect(ippon).toEqual({ "開始時に Tekigun の拠点 Toride3 が孤立している" })
	end
)

test(
	"Iga2Shin の終盤の延長: 七の砦の先に九・十・十一の砦と北へ移した脱出地点が並び、五の門と六の門（どちらも開始時は閉）が十一の砦を挟む（本人の指示 2026-11-27、#199）",
	function()
		local haichi = Haichi.get("Iga2Shin") :: Haichi.Haichi
		local mejirushi = haichi.shikenMejirushi :: Haichi.ShikenMejirushi
		expect(Haichi.validate(haichi, Stages.get("Iga2Shin") :: Stages.Stage)).toEqual({})
		expect(mejirushi.kukakuSizeX).toBe(800)
		expect(mejirushi.kukakuSizeZ).toBe(2000)
		expect(mejirushi.kyoten.Toride9).toEqual({ x = -120, z = -560, sizeX = 90, sizeZ = 90 })
		expect(mejirushi.kyoten.Toride10).toEqual({ x = 80, z = -560, sizeX = 90, sizeZ = 90 })
		expect(mejirushi.kyoten.Toride11).toEqual({ x = 80, z = -750, sizeX = 100, sizeZ = 100 })
		expect(mejirushi.kyoten.DasshutsuChi).toEqual({ x = 80, z = -930, sizeX = 80, sizeZ = 80 })
		local gun: { [string]: string } = {}
		local namae: { [string]: string } = {}
		for _, kyoten in haichi.kyoten do
			gun[kyoten.id] = kyoten.gun
			namae[kyoten.id] = kyoten.name
		end
		expect({ gun.Toride9, gun.Toride10, gun.Toride11, gun.DasshutsuChi }).toEqual({
			"Tekigun",
			"Tekigun",
			"Tekigun",
			"Mikatagun",
		})
		expect({ namae.Toride9, namae.Toride10, namae.Toride11 }).toEqual({ "九の砦", "十の砦", "十一の砦" })
		-- 道は 七の砦 — 九の砦 — 十の砦 — 十一の砦 — 脱出地点 の一本道
		local michi: { [string]: boolean } = {}
		for _, tsunagari in haichi.tsunagari do
			michi[Haichi.pairKey(tsunagari.kyotenA, tsunagari.kyotenB)] = true
		end
		for _, pair in
			{
				{ "Toride7", "Toride9" },
				{ "Toride9", "Toride10" },
				{ "Toride10", "Toride11" },
				{ "Toride11", "DasshutsuChi" },
			}
		do
			expect(michi[Haichi.pairKey(pair[1], pair[2])]).toBe(true)
		end
		expect(michi[Haichi.pairKey("Toride7", "DasshutsuChi")]).toBe(nil)
		-- 門は 6 つ。最後の門は九の砦へ、五の門は十の砦と十一の砦の間（閉じると A の側＝十の砦の側の出撃メンバーを中へ移す）、
		-- 六の門は十一の砦と脱出地点の間
		local mon: { [string]: Haichi.MonIchi } = {}
		local kazu = 0
		for _, item in mejirushi.mon :: { Haichi.MonIchi } do
			mon[item.id] = item
			kazu += 1
		end
		-- 一〜六の門と、三の門の壁の西の抜け道の門（#334）
		expect(kazu).toBe(7)
		expect(mon.Mon4.kyotenB).toBe("Toride9")
		expect(mon.Mon5).toEqual({
			id = "Mon5",
			x = 80,
			z = -655,
			haba = 40,
			kyotenA = "Toride10",
			kyotenB = "Toride11",
			-- 開始時は閉じていて、九の砦と十の砦を両方落とすと開く（#199）
			aki = false,
		})
		expect(mon.Mon6).toEqual({
			id = "Mon6",
			x = 80,
			z = -845,
			haba = 40,
			kyotenA = "Toride11",
			kyotenB = "DasshutsuChi",
			aki = false,
		})
		-- 罠の 3 隊は十一の砦に待ち、岩爺が 3 人（幻術）。再起しない
		for index = 1, 3 do
			local found = false
			for _, butai in haichi.butai do
				if butai.id == `TekiWana{index}` then
					found = true
					expect(butai.jonin).toBe(`KariGanziGen{index}`)
					expect(butai.kyoten).toBe("Toride11")
					expect(butai.machi).toBe(true)
					expect(butai.saikiNashi).toBe(true)
				end
			end
			expect(found).toBe(true)
		end
		-- アトザ（風魔）は配置の部隊の将にしない（付いてくる人物として味方に付く。Dankai.luau の tsuiju）
		for _, butai in haichi.butai do
			expect(butai.jonin == "Atoza").toBe(false)
		end
	end
)

test(
	"Iga2Shin の両軍の開始時の兵と段の効果で出る兵は前の 2 倍（敵軍 1100・うち将 240、追手 300・五の砦 240・七の砦 280、味方軍 40・120、付いてくる 4 人の部隊 40）。倍率は掛けず、個体の上限と守備の補充は変えない（#159 の PM判断 2026-11-22）",
	function()
		local haichi = Haichi.get("Iga2Shin") :: Haichi.Haichi
		local function wa(ids: { string }): number
			local sum = 0
			for _, id in ids do
				sum += Haichi.heisuOf("Iga2Shin", id) :: number
			end
			return sum
		end
		local shoki = { Tekigun = 0, Mikatagun = 0 }
		local sho = 0
		local machi = 0
		for _, butai in haichi.butai do
			local heisu = Haichi.heisuOf("Iga2Shin", butai.id) :: number
			if butai.machi then
				machi += heisu
			else
				shoki[butai.gun] += heisu
				if butai.gun == "Tekigun" and butai.jonin then
					sho += heisu
				end
			end
		end
		-- 終盤の延長（2026-11-27）で、九・十・十一の砦の守備 100・100・120 と、罠の岩爺 3 人の 120 ずつが増えた
		-- （七の砦までの兵は前のまま）
		-- 2026-11-28 の #203 で、砦の守備（Teki1〜Teki11）だけを 1.5 倍にした（1180 → 1770。将の部隊は変えていない）
		-- 2026-11-29 の #205 で、砦の守備（Teki1〜Teki11）をどれも伊賀1 の将のいない守備と同じ 45 にした（1770 → 495。
		-- 将の部隊と段の効果で出る兵は変えていない）
		for i = 1, 11 do
			expect(Haichi.heisuOf("Iga2Shin", `Teki{i}`)).toBe(45)
		end
		expect(Haichi.heisuOf("Iga1", "Teki4")).toBe(45)
		expect(wa({ "Teki9", "Teki10", "Teki11" })).toBe(135)
		expect(wa({ "Teki1", "Teki2", "Teki3", "Teki4", "Teki5", "Teki6", "Teki7", "Teki8" })).toBe(360)
		expect(shoki.Tekigun).toBe(495 + 240)
		expect(sho).toBe(240)
		expect(wa({ "TekiWana1", "TekiWana2", "TekiWana3" })).toBe(360)
		expect(Haichi.heisuOf("Iga2Shin", "TekiWana1")).toBe(Haichi.heisuOf("Iga2Shin", "TekiGanziAto"))
		-- 無限の追手の名の無い上忍の枠 2 つ（#212。追手と同じ 100 ずつ。出るたびにこの数で、出し直しでも同じ）で 200
		expect(machi).toBe(820 + 360 + 200)
		expect(Haichi.heisuOf("Iga2Shin", "TekiMugen1")).toBe(Haichi.heisuOf("Iga2Shin", "TekiOite1"))
		expect(Haichi.heisuOf("Iga2Shin", "TekiMugen2")).toBe(Haichi.heisuOf("Iga2Shin", "TekiOite1"))
		expect(wa({ "TekiOite1", "TekiOite2", "TekiOite3" })).toBe(300)
		expect(wa({ "TekiGanzi", "TekiGoei1", "TekiGoei2" })).toBe(240)
		expect(wa({ "TekiGanziAto", "TekiSakuyaAto", "TekiKohakuAto" })).toBe(280)
		expect(Haichi.heisuOf("Iga2Shin", "Mikata1")).toBe(40)
		expect(Haichi.heisuOf("Iga2Shin", "Mikata2")).toBe(120)
		expect(shoki.Mikatagun).toBe(160)
		expect(Config.Tsuiju.Butai.Heisu).toBe(40)
		expect(Config.Tsuiju.Butai.KaseiMinHeisu).toBe(5)
		-- 表の数が 2 倍にした後の値で、倍率を重ねない
		expect(Config.Butai.HeisuBairitsu.Iga2Shin).toBe(nil)
		expect(Haichi.bairitsuOf("Iga2Shin", "Tekigun")).toBe(1)
		expect(Haichi.bairitsuOf("Iga2Shin", "Mikatagun")).toBe(1)
		-- 据え置き: 個体の上限と味方軍の枠、守備の補充、砦の耐久。個体の上限は兵を 2 倍にしたときは 80 のままで、
		-- 後の 2026-11-27 の本人の指示（全ステージ共通）で 160 にした
		expect(Config.GeninKotai.MaxKotai).toBe(160)
		-- このステージだけの個体の上限 200（#203）は、#205（2026-11-29）で消して 160 に戻した
		expect((Config.GeninKotai.MaxKotaiStage :: { [string]: number }).Iga2Shin).toBe(nil)
		expect(Config.GeninKotai.MikataRate).toBe(0.25)
		expect(Config.Kyoten.ShubiMokuhyo).toBe(10)
		expect(Config.Kyoten.HojuMachi).toBe(0.5)
		expect(Config.Kyoten.Shubi).toEqual({ Kyoten = 30, Honjin = 40 })
		expect(Config.Kyoten.StageTaikyu.Iga2Shin).toEqual({
			Tekigun = { Kyoten = 80, Honjin = 300, ById = { Toride5 = 200 } },
		})
	end
)

test(
	"強さの組は、上忍の率いる部隊にだけ書けて、Config の表にある組だけ（#232）",
	function()
		-- 組の無い配置は今までどおり通る
		expect(Haichi.validate(testHaichi(), TEST_STAGE)).toEqual({})
		local function tameshi(tsuyosa: string, joninNashi: boolean): { string }
			return Haichi.validate(
				testHaichi(function(copy)
					for _, butai in copy.butai do
						if (butai.jonin == nil) == joninNashi then
							butai.tsuyosa = tsuyosa
							return
						end
					end
				end),
				TEST_STAGE
			)
		end
		expect(tameshi("Oite", false)).toEqual({})
		expect(contains(tameshi("Inai", false), "の強さの組 Inai が Config.Stats.TsuyosaKumi に無い")).toBe(
			true
		)
		expect(
			contains(
				tameshi("Oite", true),
				"に率いる上忍がいない（組が掛かるのは上忍の能力値だけ）"
			)
		).toBe(true)
	end
)

test(
	"部隊の兵の体（heiKarada）は、配置の同じ ID の部隊、無ければ属する軍団の部隊の欄で引き、空の欄は検証の問題（#383 #384）",
	function()
		local butai: { Haichi.Butai } = {
			{ id = "TekiA", gun = "Tekigun", jonin = "X", hoshin = "Boei", kyoten = "K", heiKarada = "KitsuneBi" },
			{ id = "TekiB", gun = "Tekigun", jonin = "Y", hoshin = "Boei", kyoten = "K" },
		}
		-- 配置の部隊はその欄（欄の無い部隊は nil で、軍団の欄を見ない）
		expect(Haichi.heiKaradaOf(butai, "TekiA", nil)).toBe("KitsuneBi")
		expect(Haichi.heiKaradaOf(butai, "TekiA", "TekiA")).toBe("KitsuneBi")
		expect(Haichi.heiKaradaOf(butai, "TekiB", "TekiA")).toBe(nil)
		-- 再編・増援で作り直した部隊（配置に無い ID）は、属する軍団（ID は配置の部隊と同じ）の欄
		expect(Haichi.heiKaradaOf(butai, "TekiASaihen", "TekiA")).toBe("KitsuneBi")
		expect(Haichi.heiKaradaOf(butai, "TekiAZoen3", "TekiA")).toBe("KitsuneBi")
		expect(Haichi.heiKaradaOf(butai, "TekiBZoen1", "TekiB")).toBe(nil)
		-- 帳簿に無い部隊・守備の軍団の部隊は nil（クランの下忍の体）
		expect(Haichi.heiKaradaOf(butai, "Shubi1", nil)).toBe(nil)
		expect(Haichi.heiKaradaOf(butai, "Shubi1", "ShubiK")).toBe(nil)
		-- 欄の無い配置は今までどおり通り、空の欄は問題
		expect(Haichi.validate(testHaichi(), TEST_STAGE)).toEqual({})
		local problems = Haichi.validate(
			testHaichi(function(copy)
				copy.butai[1].heiKarada = ""
			end),
			TEST_STAGE
		)
		expect(contains(problems, "の兵の体の型紙（heiKarada）が空")).toBe(true)
		expect(Haichi.validate(
			testHaichi(function(copy)
				copy.butai[1].heiKarada = "KitsuneBi"
			end),
			TEST_STAGE
		)).toEqual({})
	end
)

test(
	"部隊の兵の体（heiKarada）は伊賀3 の宇迦の伏兵（狐火）とイズナの隊（管狐）だけにある（#383 #384）",
	function()
		local aru: { [string]: string } = {}
		for stageId, haichi in Haichi.definitions do
			for _, butai in haichi.butai do
				if butai.heiKarada then
					aru[`{stageId}/{butai.id}`] = butai.heiKarada
				end
			end
		end
		expect(aru).toEqual({ ["Iga3/TekiKyuchi2"] = "KitsuneBi", ["Iga3/TekiBan4"] = "Kudagitsune" })
	end
)

test(
	"部隊の飛び道具（tobidogu）は、配置の同じ ID の部隊、無ければ属する軍団の部隊の欄で引き、種類が無ければ検証の問題（#402）",
	function()
		local butai: { Haichi.Butai } = {
			{
				id = "TekiA",
				gun = "Tekigun",
				jonin = "X",
				hoshin = "Boei",
				kyoten = "K",
				tobidogu = { shurui = "Teppo" },
			},
			{ id = "TekiB", gun = "Tekigun", jonin = "Y", hoshin = "Boei", kyoten = "K" },
			{
				id = "TekiC",
				gun = "Tekigun",
				jonin = nil,
				hoshin = "Boei",
				kyoten = "K",
				tobidogu = { shurui = "Teppo", yane = true },
			},
		}
		expect(Haichi.tobidoguOf(butai, "TekiA", nil)).toEqual({ shurui = "Teppo" })
		expect(Haichi.tobidoguOf(butai, "TekiB", "TekiA")).toBe(nil)
		expect(Haichi.tobidoguOf(butai, "TekiC", "TekiC")).toEqual({ shurui = "Teppo", yane = true })
		-- 再編・増援で作り直した部隊（配置に無い ID）は、属する軍団の欄
		expect(Haichi.tobidoguOf(butai, "TekiASaihen", "TekiA")).toEqual({ shurui = "Teppo" })
		expect(Haichi.tobidoguOf(butai, "TekiBZoen1", "TekiB")).toBe(nil)
		-- 帳簿に無い部隊は nil（撃たない）
		expect(Haichi.tobidoguOf(butai, "Shubi1", nil)).toBe(nil)
		expect(Haichi.tobidoguOf(butai, "Shubi1", "ShubiK")).toBe(nil)
		local problems = Haichi.validate(
			testHaichi(function(copy)
				copy.butai[1].tobidogu = { shurui = "Nai" }
			end),
			TEST_STAGE
		)
		expect(contains(problems, "の飛び道具の種類 Nai が Config.Tobidogu.Shurui に無い")).toBe(true)
	end
)

test(
	"部隊の飛び道具（tobidogu）は試験用ステージの東の守備（Teki2）と、伊賀4 の鉄砲頭 8 隊・祭壇へ来る鉄砲隊 3 隊（#405）・伏せ鉄砲 2 隊（#407）にあり、伊賀1〜3 の部隊には無い（#402）",
	function()
		local aru: { [string]: string } = {}
		for stageId, haichi in Haichi.definitions do
			for _, butai in haichi.butai do
				if butai.tobidogu then
					aru[`{stageId}/{butai.id}`] = butai.tobidogu.shurui .. (if butai.tobidogu.yane then ":yane" else "")
				end
			end
		end
		expect(aru).toEqual({
			["Test/Teki2"] = "Teppo",
			["Iga4/TekiTeppo1"] = "Teppo",
			["Iga4/TekiTeppo2"] = "Teppo",
			["Iga4/TekiTeppo3"] = "Teppo",
			["Iga4/TekiTeppo4"] = "Teppo",
			["Iga4/TekiTeppo5"] = "Teppo",
			-- 本山の鉄砲櫓は屋根の下（雨でも撃てる）で、広い射線の種類（#407）
			["Iga4/TekiTeppo6"] = "TeppoYagura:yane",
			["Iga4/TekiTeppo7"] = "Teppo",
			["Iga4/TekiTeppo8"] = "Teppo",
			["Iga4/TekiYobi"] = "Teppo",
			["Iga4/TekiFuse"] = "Teppo",
			["Iga4/TekiBetsu"] = "Teppo",
			-- 罠の伏せ鉄砲（窮地の伏兵の頭の部隊。#407）
			["Iga4/TekiFuseNishi"] = "Teppo",
			["Iga4/TekiFuseHigashi"] = "Teppo",
		})
	end
)

test(
	"試験用ステージの竹束は、東の鉄砲隊と中央の間の、射程の内にある（#402）",
	function()
		local haichi = Haichi.get("Test")
		local mejirushi = haichi and haichi.shikenMejirushi
		assert(haichi and mejirushi and mejirushi.saegiri, "試験用ステージに遮る物が無い")
		local take = mejirushi.saegiri[1]
		local higashi = mejirushi.kyoten.Higashi
		local kyori = math.sqrt((take.x - higashi.x) ^ 2 + (take.z - higashi.z) ^ 2)
		expect(kyori).toBeNear(45, 0.5)
		expect(kyori < Config.Tobidogu.Shurui.Teppo.Shatei).toBe(true)
		-- 竹束の奥行きの向き（facing）は、東の拠点から中央の拠点への向き
		local fx, fz = Haichi.facingOf(take.facing)
		local chuo = mejirushi.kyoten.Chuo
		local dx, dz = chuo.x - higashi.x, chuo.z - higashi.z
		local nagasa = math.sqrt(dx * dx + dz * dz)
		expect(fx * dx / nagasa + fz * dz / nagasa > 0.99).toBe(true)
	end
)

test(
	"戦線の攻める先の並び（sensen）は伊賀3 の味方の 7 部隊だけにあり、伊賀1・伊賀2 とほかのステージの部隊には無い（#243）",
	function()
		local aru: { string } = {}
		for stageId, haichi in Haichi.definitions do
			for _, butai in haichi.butai do
				if butai.sensen then
					table.insert(aru, `{stageId}.{butai.id}`)
					expect(butai.gun).toBe("Mikatagun")
					expect(butai.hoshin).toBe("Koryaku")
				end
			end
		end
		table.sort(aru)
		expect(aru).toEqual({
			"Iga3.MikataAnne",
			"Iga3.MikataAtoza",
			"Iga3.MikataAun",
			"Iga3.MikataKarma",
			"Iga3.MikataRei",
			"Iga3.MikataShion",
			"Iga3.MikataYui",
			-- 伊賀4（#399）の味方の攻略の 7 部隊（祭壇を守る岩爺・結は防衛で、並びが無い）
			"Iga4.MikataAnne",
			"Iga4.MikataAtoza",
			"Iga4.MikataAun",
			"Iga4.MikataKarma",
			"Iga4.MikataRei",
			"Iga4.MikataSakuya",
			"Iga4.MikataShion",
		})
	end
)

test(
	"戦線の並びの誤り（攻略でない部隊、空、無い拠点、同じ拠点が2つ、開始時に自分の軍の拠点、yusen が先頭と違う、yusenTodomaru と一緒）を見つける",
	function()
		-- 試験用ステージの Teki1 は攻略（中央から）、Teki2 は防衛（東）。西と味方の本陣は、敵軍から見て相手の軍の拠点
		local haichi = testHaichi(function(copy)
			copy.butai[3].sensen = { "Nishi", "MikataHonjin" }
		end)
		expect(Haichi.validate(haichi, TEST_STAGE)).toEqual({})
		-- yusen は、並びの先頭と同じ拠点なら一緒に書ける
		haichi = testHaichi(function(copy)
			copy.butai[3].sensen = { "Nishi", "MikataHonjin" }
			copy.butai[3].yusen = "Nishi"
		end)
		expect(Haichi.validate(haichi, TEST_STAGE)).toEqual({})
		haichi = testHaichi(function(copy)
			copy.butai[3].sensen = { "Nishi", "Nai", "Nishi", "Higashi" }
			copy.butai[3].yusen = "MikataHonjin"
			copy.butai[3].yusenTodomaru = true
			copy.butai[4].sensen = {}
		end)
		local problems = Haichi.validate(haichi, TEST_STAGE)
		table.sort(problems)
		expect(problems).toEqual({
			"部隊 Teki1 の yusenTodomaru は、戦線（sensen）のある部隊に書けない",
			"部隊 Teki1 の優先の攻略目標 MikataHonjin が戦線（sensen）の先頭と違う",
			"部隊 Teki1 の戦線（sensen）に拠点 Nishi が2つある",
			"部隊 Teki1 の戦線（sensen）の拠点 Higashi は開始時に自分の軍の拠点",
			"部隊 Teki1 の戦線（sensen）の拠点 Nai が無い",
			"部隊 Teki2 の戦線（sensen）が空",
			"部隊 Teki2 の戦線（sensen）は攻略の部隊にしか書けない",
		})
	end
)
