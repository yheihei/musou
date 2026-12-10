--!strict
-- 伊賀4「雑賀の山の決戦」の土台（#398 の本人の確定 2026-12-07。#399。Stages.luau・Haichi.luau・Dankai.luau の Iga4）の定義の
-- 検査。定義の整合（Haichi.validate・Dankai.check・Heiki.check・EngunMon.check）は Haichi.spec・Dankai.spec・Heiki.spec・
-- EngunMon.spec が全ステージをたどるので、ここでは伊賀4 の中身（選択画面と進行に出ない・区画と拠点 20・門 7 が地図
-- docs/map/iga-4.md のとおり・道筋がつながる・味方の筋・雑賀の敵軍と兵数・1〜5 段と制限時間・雨乞いまでの策の連鎖 #405・
-- 祭壇の灯と壊しに来る隊）と、
-- 岩爺・咲耶・狐白が確定した型を同じ表から読むことを見る。Studio の出撃と通しの確かめの代わりにはしない
local Characters = require("./Characters")
local Config = require("./Config")
local Dankai = require("./Dankai")
local EngunMon = require("./EngunMon")
local Haichi = require("./Haichi")
local Heiki = require("./Heiki")
local Iga4Chikei = require("./Iga4Chikei")
local Jonin = require("./Jonin")
local JoninKarada = require("./JoninKarada")
local KaoGraphic = require("./KaoGraphic")
local Karada = require("./Karada")
local Kata = require("./Kata")
local Keshiki = require("./Keshiki")
local Ketchaku = require("./Ketchaku")
local Kosen = require("./Kosen")
local Kyoten = require("./Kyoten")
local Kyoteki = require("./Kyoteki")
local Kyuchi = require("./Kyuchi")
local Moji = require("./Moji")
local Mon = require("./Mon")
local OkimonoMitame = require("./OkimonoMitame")
local Progress = require("./Progress")
local ResultMessage = require("./ResultMessage")
local SelectionRules = require("./SelectionRules")
local SenkyoSerifu = require("./SenkyoSerifu")
local Serifu = require("./Serifu")
local Shiki = require("./Shiki")
local ShiroEnjo = require("./ShiroEnjo")
local Shohai = require("./Shohai")
local Stages = require("./Stages")
local Stats = require("./Stats")
local TaihiSerifu = require("./TaihiSerifu")
local Tobidogu = require("./Tobidogu")
local Ugoki = require("./Ugoki")
local Wana = require("./Wana")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local STAGE_ID = "Iga4"
local stage = Stages.get(STAGE_ID) :: Stages.Stage
local haichi = Haichi.get(STAGE_ID) :: Haichi.Haichi
local mejirushi = haichi.shikenMejirushi :: Haichi.ShikenMejirushi
local monList = mejirushi.mon :: { Haichi.MonIchi }
local teigi = Dankai.get(STAGE_ID) :: Dankai.Teigi

-- 雑賀の敵将と鉄砲頭に着せる本番の体の型紙（#408。2026-12-10 に取り込んだ）
local HONBAN_NO_KARADA: { [string]: string } = {
	KariMagoichi = "Magoichi",
	KariBenten = "Benten",
	KariNagisa = "Nagisa",
	KariIchiya = "Ichiya",
	KariKuon = "Kuon",
	KariSeori = "Seori",
}
for i = 1, 8 do
	HONBAN_NO_KARADA[`KariTeppo{i}`] = "Teppogashira"
end

-- 地図（docs/map/iga-4.md の「拠点（20）」「門（7）」の表）の写し。区画の中心からのスタッド（x は東、z は南が +）。
-- { x, z, 大きさ, 開始時の軍, 本陣か, 画面に出す名前 }
local ZU_KYOTEN: { [string]: { any } } = {
	RengoJin = { -110, 500, 100, "Mikatagun", true, "連合の本陣" },
	Saidan = { 130, 520, 80, "Mikatagun", false, "雨乞の祭壇" },
	SekiJin = { 0, 330, 90, "Tekigun", false, "関の陣" },
	MonomiNishi = { -180, 190, 90, "Tekigun", false, "西の物見台" },
	NakaHayashi = { 0, 80, 90, "Tekigun", false, "中の林" },
	HigashiSawa = { 180, 190, 90, "Tekigun", false, "東の沢" },
	SakuNishi = { -180, -100, 90, "Tekigun", false, "西の柵" },
	SakuNaka = { 0, -100, 90, "Tekigun", false, "中の柵" },
	SakuHigashi = { 180, -100, 90, "Tekigun", false, "東の柵" },
	OneGuchi = { -400, 260, 90, "Tekigun", false, "尾根口" },
	OneTeppo = { -400, 130, 80, "Tekigun", false, "尾根鉄砲陣" },
	KuraNishi = { -400, 10, 80, "Tekigun", false, "西の火薬蔵" },
	OneToride = { -400, -130, 90, "Tekigun", false, "尾根の砦" },
	HigashiFumoto = { 400, 150, 90, "Tekigun", false, "東の麓" },
	KuraHigashi = { 400, 20, 80, "Tekigun", false, "東の火薬蔵" },
	KohakuJin = { 400, -140, 90, "Tekigun", false, "狐白の陣" },
	Norito = { -200, -330, 80, "Tekigun", false, "祝詞の陣" },
	Yagura = { 0, -300, 90, "Tekigun", false, "本山鉄砲櫓" },
	Emakigura = { 220, -500, 80, "Tekigun", false, "絵巻蔵" },
	SaikaHonjin = { 0, -500, 100, "Tekigun", true, "雑賀の本陣" },
}
-- { x, z, 幅, くぐるつながりの南の拠点, 北の拠点 }
local ZU_MON: { [string]: { any } } = {
	OneMon = { -400, -40, 40, "KuraNishi", "OneToride" },
	SakuMonNishi = { -180, -40, 40, "MonomiNishi", "SakuNishi" },
	SakuMonNaka = { 0, -40, 40, "NakaHayashi", "SakuNaka" },
	SakuMonHigashi = { 180, -40, 40, "HigashiSawa", "SakuHigashi" },
	HigashiMon = { 400, -40, 40, "KuraHigashi", "KohakuJin" },
	HonzanKido = { 0, -220, 40, "SakuNaka", "Yagura" },
	HonjinKido = { 0, -410, 40, "Yagura", "SaikaHonjin" },
}
-- 門の線（z）と、その線に並ぶ門（西から）
local MON_SEN: { { any } } = {
	{ -40, { "OneMon", "SakuMonNishi", "SakuMonNaka", "SakuMonHigashi", "HigashiMon" } },
	{ -220, { "HonzanKido" } },
	{ -410, { "HonjinKido" } },
}
local SENSEN_NISHI =
	{ "OneGuchi", "OneTeppo", "KuraNishi", "OneToride", "SakuNishi", "SakuNaka", "Yagura", "SaikaHonjin" }
local SENSEN_HIGASHI =
	{ "SekiJin", "HigashiSawa", "HigashiFumoto", "KuraHigashi", "SakuHigashi", "SakuNaka", "Yagura", "SaikaHonjin" }
-- 味方の部隊の筋・将・方針・いる拠点・兵数（倍率の後。本人の確定 2026-12-07 の表）・戦線の並び（攻略の部隊だけ）
local MIKATA: { [string]: { suji: string, jonin: string, hoshin: string, kyoten: string, heisu: number, sensen: { string }? } } =
	{
		MikataGanzi = { suji = "祭壇", jonin = "KariGanziRen", hoshin = "Boei", kyoten = "Saidan", heisu = 400 },
		MikataYui = { suji = "祭壇", jonin = "KariYui", hoshin = "Boei", kyoten = "Saidan", heisu = 300 },
		MikataAtoza = {
			suji = "西",
			jonin = "Atoza",
			hoshin = "Koryaku",
			kyoten = "RengoJin",
			heisu = 800,
			sensen = SENSEN_NISHI,
		},
		MikataAun = {
			suji = "西",
			jonin = "Aun",
			hoshin = "Koryaku",
			kyoten = "RengoJin",
			heisu = 600,
			sensen = SENSEN_NISHI,
		},
		MikataKarma = {
			suji = "西",
			jonin = "Karma",
			hoshin = "Koryaku",
			kyoten = "RengoJin",
			heisu = 400,
			sensen = SENSEN_NISHI,
		},
		MikataRei = {
			suji = "中",
			jonin = "KariRei",
			hoshin = "Koryaku",
			kyoten = "RengoJin",
			heisu = 500,
			sensen = { "SekiJin", "NakaHayashi", "SakuNaka", "Yagura", "SaikaHonjin" },
		},
		MikataAnne = {
			suji = "中",
			jonin = "KariAnne",
			hoshin = "Koryaku",
			kyoten = "RengoJin",
			heisu = 300,
			sensen = { "SekiJin", "MonomiNishi", "SakuNishi", "SakuNaka", "Yagura", "SaikaHonjin" },
		},
		MikataSakuya = {
			suji = "東",
			jonin = "KariSakuyaRen",
			hoshin = "Koryaku",
			kyoten = "RengoJin",
			heisu = 400,
			sensen = SENSEN_HIGASHI,
		},
		MikataShion = {
			suji = "東",
			jonin = "KariShion",
			hoshin = "Koryaku",
			kyoten = "RengoJin",
			heisu = 300,
			sensen = SENSEN_HIGASHI,
		},
	}
-- 敵軍の将の部隊（部隊 ID → 将・拠点・名前・兵数（倍率の後））。総大将の孫市は敵軍の首領で、部隊の将でない
local TEKI_SHO: { [string]: { any } } = {
	TekiKohaku = { "KariKohakuSai", "KohakuJin", "狐白", 800 },
	TekiBenten = { "KariBenten", "Norito", "弁天", 600 },
	TekiNagisa = { "KariNagisa", "HigashiFumoto", "凪紗", 400 },
	TekiIchiya = { "KariIchiya", "SakuNaka", "イチヤ", 400 },
	TekiKuon = { "KariKuon", "OneToride", "久遠", 600 },
	TekiSeori = { "KariSeori", "KuraNishi", "瀬織", 400 },
	-- 鉄砲頭 8 人（柵 3・尾根 2・本山 2・狐白の陣 1）
	TekiTeppo1 = { "KariTeppo1", "SakuNishi", "西柵頭", 400 },
	TekiTeppo2 = { "KariTeppo2", "SakuNaka", "中柵頭", 400 },
	TekiTeppo3 = { "KariTeppo3", "SakuHigashi", "東柵頭", 400 },
	TekiTeppo4 = { "KariTeppo4", "OneGuchi", "尾口頭", 400 },
	TekiTeppo5 = { "KariTeppo5", "OneTeppo", "尾根頭", 400 },
	TekiTeppo6 = { "KariTeppo6", "Yagura", "櫓頭", 400 },
	TekiTeppo7 = { "KariTeppo7", "Norito", "祝詞頭", 400 },
	TekiTeppo8 = { "KariTeppo8", "KohakuJin", "東山頭", 400 },
}
-- 雨乞いの祭壇の灯を壊しに来る隊（#405。部隊 ID → 将・壊しに行く灯・名前・兵数（倍率の後）・出る場所（区画の中心から）・
-- 鉄砲隊か）。段の効果で出る待つ部隊
local TOMOSHIBI_TAI: { [string]: { any } } = {
	TekiKage1 = { "KariKage1", "TomoshibiHigashi", "影の壱", 32, 148, 400, false },
	TekiKage2 = { "KariKage2", "TomoshibiKita", "影の弐", 32, 142, 440, false },
	TekiYobi = { "KariYobi", "TomoshibiNishi", "増援頭", 40, 30, 512, true },
	-- 伏せ鉄砲は雨乞いがばれて送られた隊（#491）。祭壇の台の外の、東の沢からの道の上（影分身より北）に出て、南の灯へ歩いて来る
	TekiFuse = { "KariFuse", "TomoshibiMinami", "急襲頭", 40, 152, 377, true },
	TekiBetsu = { "KariBetsu", "TomoshibiNishi", "別働頭", 60, -10, 508, true },
}
-- 罠（#407）の窮地の伏兵の頭の部隊（部隊 ID → 将・担当の拠点・名前・兵数（倍率の後）・鉄砲隊か）。窮地の行が出す待つ部隊
local KYUCHI_TAI: { [string]: { any } } = {
	TekiFuseNishi = { "KariFuseKusa", "MonomiNishi", "草伏頭", 200, true },
	TekiFuseHigashi = { "KariFuseSawa", "HigashiSawa", "沢伏頭", 400, true },
	TekiKuonFuse1 = { "KariKuonFuse1", "OneGuchi", "伏の甲", 360, false },
	TekiKuonFuse2 = { "KariKuonFuse2", "OneGuchi", "伏の乙", 360, false },
	TekiKuonFuse3 = { "KariKuonFuse3", "OneGuchi", "伏の丙", 360, false },
}

local function butaiOf(id: string): Haichi.Butai
	for _, butai in haichi.butai do
		if butai.id == id then
			return butai
		end
	end
	error(`伊賀4 の配置に部隊 {id} が無い`)
end

-- 区画の中（外周の壁の内側）か
local function kukakuNai(x: number, z: number): boolean
	local hanX = mejirushi.kukakuSizeX / 2 - Config.Mon.Atsusa
	local hanZ = mejirushi.kukakuSizeZ / 2 - Config.Mon.Atsusa
	return math.abs(x) < hanX and math.abs(z) < hanZ
end

-- つながり a—b が配置にあるか
local function tsunagaru(a: string, b: string): boolean
	for _, tsunagari in haichi.tsunagari do
		if Haichi.pairKey(tsunagari.kyotenA, tsunagari.kyotenB) == Haichi.pairKey(a, b) then
			return true
		end
	end
	return false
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
	"伊賀4 は本編の 4 番目で、伊賀3 の次（#458）。選択画面に並び、開放済みなら選べて、未開放なら断る。伊賀3 を勝つと開く",
	function()
		-- 伊賀1〜3 と同じ本編のステージ（#458。2026-12-09 までは内部の試験用ステージ）
		expect(stage.shiken).toBe(nil)
		expect(stage.naibu).toBe(nil)
		expect(stage.order).toBe(4)
		-- 次のステージはまだ無いので、ストーリーの最後
		expect(stage.next).toBe(nil)
		expect(stage.archived).toBe(nil)
		expect(stage.displayName).toBe("雑賀の山の決戦")
		expect(stage.clan).toBe("Iga")
		expect(stage.kukaku).toBe(STAGE_ID)
		-- 本編は伊賀1 → 伊賀2 → 伊賀3 → 伊賀4
		expect((Stages.get("Iga3") :: Stages.Stage).next).toBe(STAGE_ID)
		local tsugi = Stages.nextOf("Iga3")
		expect(tsugi and tsugi.id).toBe(STAGE_ID)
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
			local erabu = SelectionRules.checkStageId(STAGE_ID, { "Iga1", "Iga2Shin", "Iga3", STAGE_ID })
			local shimatta = SelectionRules.checkStageId(STAGE_ID, { "Iga1", "Iga2Shin", "Iga3" })
			Stages.SHIKEN_ENTRY = moto
			expect(story).toEqual({ "Iga1", "Iga2Shin", "Iga3", STAGE_ID })
			expect(table.find(shiken, STAGE_ID)).toBe(nil)
			expect({ sentaku[1], sentaku[2], sentaku[3], sentaku[4] }).toEqual({ "Iga1", "Iga2Shin", "Iga3", STAGE_ID })
			expect(erabu).toBe(nil)
			expect(shimatta).toBe("StageLocked")
		end
		expect(Stages.isAvailable(STAGE_ID)).toBe(true)
		expect(Haichi.isReady(STAGE_ID)).toBe(true)
		expect(Haichi.validate(haichi, stage)).toEqual({})
		-- 伊賀3 を勝つと伊賀4 が開き、伊賀4 の勝利はクリアに残る。次は無いので新しく開くものは無い
		local data = Progress.new()
		local newly
		for _, id in { "Iga1", "Iga2Shin" } do
			data = Progress.recordClear(data, id)
		end
		expect(Progress.isUnlocked(data, STAGE_ID)).toBe(false)
		data, newly = Progress.recordClear(data, "Iga3")
		expect(newly).toEqual({ STAGE_ID })
		expect(data.unlocked).toEqual({ "Iga1", "Iga2Shin", "Iga3", STAGE_ID })
		expect(ResultMessage.stageName(STAGE_ID)).toBe("第4ステージ　雑賀の山の決戦")
		local ato
		ato, newly = Progress.recordClear(data, STAGE_ID)
		expect(newly).toEqual({})
		expect(Progress.isCleared(ato, STAGE_ID)).toBe(true)
		expect(ato.unlocked).toEqual({ "Iga1", "Iga2Shin", "Iga3", STAGE_ID })
		-- 伊賀4 が本編に入る前に伊賀3 までクリアした人の保存データ。読んだ時に開く（Progress.normalize）
		local mae = { version = 1, unlocked = { "Iga1", "Iga2Shin", "Iga3" }, cleared = { "Iga1", "Iga2Shin", "Iga3" } }
		local yonda = Progress.normalize(mae) :: Progress.Data
		expect(yonda.cleared).toEqual({ "Iga1", "Iga2Shin", "Iga3" })
		expect(yonda.unlocked).toEqual({ "Iga1", "Iga2Shin", "Iga3", STAGE_ID })
		-- 伊賀3 を勝っていない人には開かない
		local ni = Progress.normalize({
			version = 1,
			unlocked = { "Iga1", "Iga2Shin", "Iga3" },
			cleared = { "Iga1", "Iga2Shin" },
		})
		expect((ni :: Progress.Data).unlocked).toEqual({ "Iga1", "Iga2Shin", "Iga3" })
		-- 伊賀4 だけの UI・カメラ・炎上の行は無い（行が無ければ既定に落ちる）。景色の行は #401 で足した（検査は Keshiki.spec.luau）。
		-- 選択画面の絵は伊賀4 の「山の決戦」（#461）。伊賀3 の城攻めを借りない
		expect(stage.eyecatch).toBe("MountainStorm")
		-- イベントシーンは勝った時だけ（#415。勝利の会話と、勝った後のシーン → エンディング。Iga4Ato.spec.luau）
		expect(stage.eventScenes).toEqual({ kachiKaiwa = "Iga4KachiKaiwa", victory = "Iga4Kachi" })
		expect(stage.shiro).toBe(nil)
		expect(stage.michiShoheki).toBe(nil)
		expect(stage.kataYami).toBe(nil)
		expect(stage.gundan).toBe(true)
		expect(Keshiki.of(stage.kukaku)).toBe(Config.Keshiki.Iga4)
		expect(ShiroEnjo.of(STAGE_ID)).toBe(nil)
	end
)

test(
	"区画は 1000 × 1200・中心 (0, -11500)。拠点 20・門 7 は地図（docs/map/iga-4.md）のとおりで、ほかの灰箱の区画（伊賀2・伊賀3）と 1024 以上離れる",
	function()
		expect(mejirushi.kukakuSizeX).toBe(1000)
		expect(mejirushi.kukakuSizeZ).toBe(1200)
		expect(mejirushi.kariKukaku).toEqual({ x = 0, z = -11500 })
		-- 灰箱は Studio だけ作る（伊賀2・伊賀3 と同じ）
		expect(table.find(Haichi.kariKukakuWake(true).tsukuru, STAGE_ID) ~= nil).toBe(true)
		expect(table.find(Haichi.kariKukakuWake(false).tsukuranai, STAGE_ID) ~= nil).toBe(true)
		local kazu, mikata, honjin = 0, {}, {}
		for _, kyoten in haichi.kyoten do
			kazu += 1
			local zu = ZU_KYOTEN[kyoten.id]
			assert(zu, `拠点 {kyoten.id} が地図の写しに無い`)
			expect(mejirushi.kyoten[kyoten.id]).toEqual({ x = zu[1], z = zu[2], sizeX = zu[3], sizeZ = zu[3] })
			expect(kyoten.gun).toBe(zu[4])
			expect(kyoten.honjin).toBe(zu[5])
			expect(kyoten.name).toBe(zu[6])
			-- 画面に出す名前は 5 字まで（名札と再出撃の知らせの行に入る長さ）
			expect(utf8.len(kyoten.name :: string) :: number <= 5).toBe(true)
			if kyoten.gun == "Mikatagun" then
				table.insert(mikata, kyoten.id)
			end
			if kyoten.honjin then
				table.insert(honjin, kyoten.id)
			end
			-- 範囲ごと区画の内
			local han = zu[3] / 2
			expect(kukakuNai(zu[1] - han, zu[2] - han) and kukakuNai(zu[1] + han, zu[2] + han)).toBe(true)
		end
		expect(kazu).toBe(20)
		-- 連合の側は本陣と祭壇の 2 つ。本陣は両軍に 1 つずつ
		expect(mikata).toEqual({ "RengoJin", "Saidan" })
		expect(honjin).toEqual({ "RengoJin", "SaikaHonjin" })
		expect(#monList).toBe(7)
		for _, mon in monList do
			local zu = ZU_MON[mon.id]
			assert(zu, `門 {mon.id} が地図の写しに無い`)
			expect({ mon.x, mon.z, mon.haba, mon.kyotenA, mon.kyotenB } :: { any }).toEqual(zu)
			expect(kukakuNai(mon.x - mon.haba / 2, mon.z) and kukakuNai(mon.x + mon.haba / 2, mon.z)).toBe(true)
			-- 門の線は、どの拠点の範囲にも掛からない
			for id, ichi in mejirushi.kyoten do
				expect(`{mon.id} {id} {math.abs(ichi.z - mon.z) > ichi.sizeZ / 2}`).toBe(`{mon.id} {id} true`)
			end
			-- 門扉の既定の見た目（門扉にしない欄は書かない）
			expect(mon.mitame).toBe(nil)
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
		-- 南に連合の本陣と祭壇、北の本山に雑賀の本陣、西の尾根（x -400）と東の山（x 400）が両翼、平野の柵は真ん中の列
		local k = mejirushi.kyoten
		expect(k.RengoJin.z > 400 and k.Saidan.z > 400 and k.Saidan.x > k.RengoJin.x).toBe(true)
		expect(k.SaikaHonjin.z < -400 and k.Emakigura.z < -400).toBe(true)
		for _, id in { "OneGuchi", "OneTeppo", "KuraNishi", "OneToride" } do
			expect(k[id].x).toBe(-400)
		end
		for _, id in { "HigashiFumoto", "KuraHigashi", "KohakuJin" } do
			expect(k[id].x).toBe(400)
		end
		expect({ k.SakuNishi.z, k.SakuNaka.z, k.SakuHigashi.z }).toEqual({ -100, -100, -100 })
		expect({ k.SakuNishi.x, k.SakuNaka.x, k.SakuHigashi.x }).toEqual({ -180, 0, 180 })
		-- 出撃地点は連合の本陣の中に 4 つ、北向き
		local chiten = mejirushi.shutsugekiChiten :: { Haichi.ShutsugekiIchi }
		expect(#chiten).toBe(Config.Party.MaxMembers)
		local rengo = mejirushi.kyoten.RengoJin
		for _, ichi in chiten do
			expect(ichi.z).toBe(520)
			expect(ichi.facing).toBe(0)
			expect(math.abs(ichi.x - rengo.x) < rengo.sizeX / 2 and math.abs(ichi.z - rengo.z) < rengo.sizeZ / 2).toBe(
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
	"道筋: つながりは 27 本で、全部の拠点が連合の本陣からたどれる。門 7 つ（門 2・柵 3・山の木戸 2）は 3 本の線に並び、開始時に閉じて味方軍を止める。門をくぐるつながりは口の中をまっすぐ南北に横切る",
	function()
		expect(#haichi.tsunagari).toBe(27)
		expect(#mejirushi.tsunagari).toBe(27)
		local zenbu = tadoreru("RengoJin")
		for _, kyoten in haichi.kyoten do
			expect(`{kyoten.id} {zenbu[kyoten.id] == true}`).toBe(`{kyoten.id} true`)
		end
		local keyOf: { [string]: string } = {}
		for _, mon in monList do
			expect(mon.aki).toBe(false)
			expect(mon.tojiTomeru).toEqual({ "Mikatagun" })
			keyOf[mon.id] = Haichi.pairKey(mon.kyotenA, mon.kyotenB)
			-- 門は南の拠点（kyotenA）と北の拠点（kyotenB）の間
			expect(mejirushi.kyoten[mon.kyotenA].z > mon.z and mejirushi.kyoten[mon.kyotenB].z < mon.z).toBe(true)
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
		-- 門を全部閉じると、柵の線の手前（南）の 11 拠点だけ: 連合の側 2・関の陣・物見 3 つ・尾根口から西の火薬蔵まで・東の麓と
		-- 東の火薬蔵（1〜4 段で要る拠点は、柵が閉じたままで全部たどれる）
		local temae = {
			"HigashiFumoto",
			"HigashiSawa",
			"KuraHigashi",
			"KuraNishi",
			"MonomiNishi",
			"NakaHayashi",
			"OneGuchi",
			"OneTeppo",
			"RengoJin",
			"Saidan",
			"SekiJin",
		}
		expect(kazoe({})).toEqual(temae)
		for _, id in temae do
			expect(mejirushi.kyoten[id].z > -40).toBe(true)
		end
		-- 柵を 1 つでも開けると、柵の内（柵の拠点 3 つ・尾根の砦・狐白の陣）までたどれる。本山は木戸の先
		local saku = kazoe({ "SakuMonNaka" })
		expect(#saku).toBe(16)
		for _, id in { "SakuNishi", "SakuNaka", "SakuHigashi", "OneToride", "KohakuJin" } do
			expect(table.find(saku, id) ~= nil).toBe(true)
		end
		expect(#kazoe({ "OneMon" })).toBe(16)
		expect(#kazoe({ "HigashiMon" })).toBe(16)
		-- 本山の木戸を開けると鉄砲櫓と祝詞の陣、本陣の木戸を開けると雑賀の本陣と絵巻蔵
		local honzan = kazoe({ "SakuMonNaka", "HonzanKido" })
		expect(#honzan).toBe(18)
		expect(table.find(honzan, "Yagura") ~= nil and table.find(honzan, "Norito") ~= nil).toBe(true)
		expect(table.find(honzan, "SaikaHonjin")).toBe(nil)
		expect(#kazoe({ "SakuMonNaka", "HonzanKido", "HonjinKido" })).toBe(20)
		-- 3 本の線: 柵の線（z -40）に 5 つ（両端が両翼の山の門、間が平野の柵 3 つ）、本山の木戸（z -220）、本陣の木戸（z -410）。
		-- 同じ線の壁を合わせると区画を端から端まで仕切る（分け目は口と口の真ん中）
		local hashi = mejirushi.kukakuSizeX / 2
		local monOf: { [string]: Haichi.MonIchi } = {}
		for _, mon in monList do
			monOf[mon.id] = mon
		end
		local sen = 0
		for _, item in MON_SEN do
			local z: number, ids: { string } = item[1], item[2]
			local mae = -hashi
			for index, id in ids do
				sen += 1
				local mon = monOf[id]
				expect(mon.z).toBe(z)
				local hidari, migi = Mon.hashiOf(mon, mejirushi.kukakuSizeX, monList)
				expect(hidari).toBe(mae)
				local tsugi = ids[index + 1]
				expect(migi).toBe(if tsugi then (mon.x + monOf[tsugi].x) / 2 else hashi)
				mae = migi
			end
		end
		expect(sen).toBe(7)
		expect({ Mon.hashiOf(monOf.SakuMonNaka, mejirushi.kukakuSizeX, monList) }).toEqual({ -90, 90 })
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
	"味方は 9 将で 4000 + ハヤテ直属 400（#480 で前の 2/5）。筋は 祭壇 = 岩爺・結（防衛）、西 = アトザ・アウン・カルマ（持ち場で待つ陽動）、中 = 令・餡音、東 = 咲耶・紫苑。ハヤテは首領のまま本陣。連合のクランは風魔と甲賀",
	function()
		expect(stage.shuryo.mikatagun).toBe("Hayate")
		expect(stage.rengo).toEqual({ mikatagun = { "Fuma", "Koga" }, tekigun = { "Fuma" } })
		expect(stage.shuryoDoko).toBe(nil)
		expect(stage.goeiButai).toBe(nil)
		-- 兵数は案の数 × 倍率 2（本人の確定 2026-12-07「味方も敵も案の 5 倍」の後、#480 で 2/5 の倍率 2）
		expect(Haichi.bairitsuOf(STAGE_ID, "Mikatagun")).toBe(2)
		expect(Haichi.heisuOf(STAGE_ID, "MikataHonjin")).toBe(400)
		expect(butaiOf("MikataHonjin").jonin).toBe(nil)
		expect(butaiOf("MikataHonjin").hoshin).toBe("Boei")
		expect(butaiOf("MikataHonjin").kyoten).toBe("RengoJin")
		local kazu, gokei = 0, 0
		local honjin = mejirushi.kyoten.RengoJin
		for _, butai in haichi.butai do
			if butai.gun ~= "Mikatagun" or butai.id == "MikataHonjin" then
				continue
			end
			kazu += 1
			local kitai = MIKATA[butai.id]
			assert(kitai, `味方の部隊 {butai.id} が期待の表に無い`)
			expect(butai.jonin).toBe(kitai.jonin)
			expect(butai.hoshin).toBe(kitai.hoshin)
			expect(butai.kyoten).toBe(kitai.kyoten)
			expect(butai.sensen).toEqual(kitai.sensen)
			expect(butai.yusen).toBe(if kitai.sensen then kitai.sensen[1] else nil)
			expect(butai.machi).toBe(nil)
			expect(butai.heiki).toBe(nil)
			expect(Haichi.heisuOf(STAGE_ID, butai.id)).toBe(kitai.heisu)
			expect(Config.Butai.Heisu.Iga4[butai.id]).toBe(kitai.heisu / 2)
			gokei += kitai.heisu
			expect(table.find(stage.npcs, kitai.jonin) ~= nil).toBe(true)
			-- 西の陽動の 3 隊だけ、開始時から本陣の西の外の持ち場で待つ（2 段が済んだ時に動き出す）
			expect(butai.mochiba).toBe(if kitai.suji == "西" then true else nil)
			if kitai.suji == "西" then
				local zure = butai.deruZure :: { x: number, z: number }
				local x, z = honjin.x + zure.x, honjin.z + zure.z
				expect(x < honjin.x - honjin.sizeX / 2).toBe(true)
				expect(kukakuNai(x, z)).toBe(true)
				for id, ichi in mejirushi.kyoten do
					local naka = math.abs(x - ichi.x) <= ichi.sizeX / 2 and math.abs(z - ichi.z) <= ichi.sizeZ / 2
					expect(`{butai.id} {id} {naka}`).toBe(`{butai.id} {id} false`)
				end
			else
				expect(butai.deruZure).toBe(nil)
			end
			-- 戦線の並びは、いる拠点から先頭へ、隣どうしがつながっている（東の筋の東の火薬蔵 → 東の柵だけ、東の麓・東の沢へ
			-- 戻って柵をくぐる）。最後は雑賀の本陣
			local sensen = butai.sensen
			if sensen then
				expect(tsunagaru(butai.kyoten, sensen[1])).toBe(true)
				for index = 1, #sensen - 1 do
					local modoru = sensen[index] == "KuraHigashi"
					expect(`{butai.id} {sensen[index]} {tsunagaru(sensen[index], sensen[index + 1])}`).toBe(
						`{butai.id} {sensen[index]} {not modoru}`
					)
				end
				expect(sensen[#sensen]).toBe("SaikaHonjin")
				-- 狐白の陣（9 段まで動かない副将）と絵巻蔵は、どの並びにも入れない
				expect(table.find(sensen, "KohakuJin")).toBe(nil)
				expect(table.find(sensen, "Emakigura")).toBe(nil)
			end
		end
		expect(kazu).toBe(9)
		expect(gokei).toBe(4000)
		-- 西の持ち場は 3 人とも別の場所
		local basho = {}
		for _, id in { "MikataAtoza", "MikataAun", "MikataKarma" } do
			local zure = butaiOf(id).deruZure :: { x: number, z: number }
			table.insert(basho, `{zure.x},{zure.z}`)
		end
		expect(basho).toEqual({ "-80,-20", "-80,5", "-80,30" })
		-- 開始時の士気は敵 60・味方 60（#405 の PM判断 2026-12-08 09:10。前は敵 80）
		expect(Shiki.shokiOf(STAGE_ID, "Tekigun")).toBe(60)
		expect(Shiki.shokiOf(STAGE_ID, "Mikatagun")).toBe(60)
		-- 首領の格: 両軍の首領と、部隊の将のアトザと岩爺は首領の窓、ほかの将は上忍の窓
		for _, entry in Jonin.entriesOf(haichi, stage) do
			local kaku = entry.id == "Hayate"
				or entry.id == "KariMagoichi"
				or entry.id == "Atoza"
				or entry.id == "KariGanziRen"
			expect(`{entry.id} {Jonin.shuryoKakuKa(entry)}`).toBe(`{entry.id} {kaku}`)
		end
	end
)

test(
	"岩爺・咲耶・狐白は伊賀2・3 と同じ人物の別の出会いで、確定した型・はめの見張り・動き・体・顔・退避の台詞の組を同じ表から読む（写していない）。令・結・餡音・紫苑も伊賀2 と同じ型と体",
	function()
		local kojin = Config.Kata.Kojin :: { [string]: { [string]: Config.KataDef } }
		local hamari = Config.Kata.Hamari :: { [string]: Config.HamariDef }
		local kari = Config.Kata.Kari :: Config.KariKataSection
		local iga2 = Stages.karadaOf("Iga2Shin")
		for ren, moto in { KariGanziRen = "KariGanzi", KariSakuyaRen = "KariSakuya", KariKohakuSai = "KariKohaku" } do
			local character = Characters.get(ren) :: Characters.Character
			expect(character.kari).toBe(true)
			-- 連合軍の岩爺・咲耶は甲賀、雑賀の副将の狐白は風魔（どちらも連合のクランの欄で部隊の将になる）
			expect(character.clan).toBe(if ren == "KariKohakuSai" then "Fuma" else "Koga")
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
			-- 伊賀4 の岩爺・咲耶は、人物（honnin）で引くステージの組（正気に戻った文。#484）。狐白は伊賀2 と同じ組
			expect(TaihiSerifu.kumiNameOf(ren, nil, STAGE_ID)).toBe(
				TaihiSerifu.stageKumiOf[STAGE_ID][moto] or TaihiSerifu.kumiNameOf(moto)
			)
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
	"敵軍は雑賀で約 8400（#480 で前の 2/5）。総大将の孫市は敵軍の首領で雑賀の本陣、副将の狐白・弁天・凪紗・イチヤ・久遠・瀬織と鉄砲頭 8 人は拠点の防衛。将のいない拠点の守備は 18 隊とも倍率の後で 45（#388 と同じ引き方）",
	function()
		expect(stage.tekigun).toBe("Saika")
		expect(stage.shuryo.tekigun).toBe("KariMagoichi")
		expect(Moji.tokuMoshi(Ketchaku.planOf(stage, false, "MikatagunShuryoGekiha").sub)).toBe("雑賀軍勝利")
		expect(Moji.tokuMoshi(Ketchaku.planOf(Stages.get("Iga3") :: Stages.Stage, false, "MikatagunShuryoGekiha").sub)).toBe(
			"甲賀軍勝利"
		)
		-- 兵の体は雑賀の下忍の型紙（軍のクランで決まる。伊賀4 だけの行は無い）
		expect(Karada.geninKaradaOf("Genin", stage.tekigun)).toBe("GeninSaika")
		expect(Haichi.bairitsuOf(STAGE_ID, "Tekigun")).toBe(2)
		-- 総大将の孫市: 部隊の将でなく敵軍の首領。兵は本陣の守備の 2 隊目
		local magoichi = Characters.get("KariMagoichi") :: Characters.Character
		expect(magoichi.displayName).toBe("孫市")
		expect(magoichi.clan).toBe("Saika")
		expect(magoichi.kari).toBe(true)
		expect(table.find(stage.npcs, "KariMagoichi")).toBe(nil)
		-- 体は孫市の型紙（#408）。組めていない間は雑賀の下忍の型紙を借りる
		expect(Stages.karadaOf(STAGE_ID).KariMagoichi).toBe("Magoichi")
		expect(JoninKarada.kariKaradaOf("KariMagoichi", "Tekigun")).toBe("GeninSaika")
		expect(butaiOf("TekiMagoichi").jonin).toBe(nil)
		expect(butaiOf("TekiMagoichi").kyoten).toBe("SaikaHonjin")
		expect(Haichi.heisuOf(STAGE_ID, "TekiMagoichi")).toBe(1200)
		local shubi, sho, gokei, tomoshibiTai, kyuchiTai, uraTai = {}, 0, 0, 0, 0, 0
		local shubiKyoten: { [string]: number } = {}
		local namae: { [string]: boolean } = {}
		local initial: { [string]: boolean } = {}
		for _, butai in haichi.butai do
			if butai.gun ~= "Tekigun" then
				continue
			end
			local heisu = Haichi.heisuOf(STAGE_ID, butai.id) :: number
			gokei += heisu
			-- 祭壇の灯を壊しに来る隊（#405）は、下の「祭壇の灯を壊しに来る隊」の検査で見る
			if TOMOSHIBI_TAI[butai.id] then
				expect(heisu).toBe(TOMOSHIBI_TAI[butai.id][4])
				tomoshibiTai += 1
				continue
			end
			-- 罠の窮地の伏兵の頭の部隊（#407）は、下の「罠の窮地」の検査で見る
			if KYUCHI_TAI[butai.id] then
				expect(heisu).toBe(KYUCHI_TAI[butai.id][4])
				kyuchiTai += 1
				continue
			end
			-- 9 段の裏切りで絵巻蔵に現れる狐白の兵（#415。待つ部隊）は Iga4Ato.spec.luau で見る
			if butai.id == "TekiKohakuUra" then
				expect(heisu).toBe(200)
				uraTai += 1
				continue
			end
			-- ほかの敵軍の部隊は全部、開始時から拠点にいる防衛（待つ部隊・持ち場・兵器・再起の欄は無い）
			expect(butai.hoshin).toBe("Boei")
			expect(butai.machi).toBe(nil)
			expect(butai.mochiba).toBe(nil)
			expect(butai.heiki).toBe(nil)
			expect(butai.deruZure).toBe(nil)
			expect(butai.saikiNashi).toBe(nil)
			expect(butai.heiKarada).toBe(nil)
			expect(mejirushi.kyoten[butai.kyoten] ~= nil).toBe(true)
			if butai.jonin then
				sho += 1
				local kitai = TEKI_SHO[butai.id]
				assert(kitai, `敵軍の将の部隊 {butai.id} が期待の表に無い`)
				expect({ butai.jonin, butai.kyoten } :: { any }).toEqual({ kitai[1], kitai[2] })
				expect(heisu).toBe(kitai[4])
				local character = Characters.get(butai.jonin) :: Characters.Character
				expect(character.displayName).toBe(kitai[3])
				expect(character.kari).toBe(true)
				expect(table.find(stage.npcs, butai.jonin) ~= nil).toBe(true)
				-- 名前と頭文字は重ならず、名前は 3 字まで（イチヤ・鉄砲頭）
				expect(`{character.displayName} {namae[character.displayName] == nil}`).toBe(
					`{character.displayName} true`
				)
				namae[character.displayName] = true
				local moji = Characters.initialOf(butai.jonin)
				expect(`{butai.jonin} {moji} {initial[moji] == nil}`).toBe(`{butai.jonin} {moji} true`)
				initial[moji] = true
				expect(utf8.len(character.displayName) :: number <= 3).toBe(true)
				if butai.jonin == "KariKohakuSai" then
					-- 狐白は今の体（伊賀2 と同じ型紙）。風魔の人物で、敵軍の連合のクランの欄で将になる
					expect(character.clan).toBe("Fuma")
					expect(Stages.karadaOf(STAGE_ID)[butai.jonin]).toBe(Stages.karadaOf("Iga2Shin").KariKohaku)
				else
					-- 雑賀の敵将と鉄砲頭は自分の型紙（#408。鉄砲頭 8 人は 1 つの共通の体、大きくしない）。型紙を組めていない
					-- 間の体は、どの将も雑賀の下忍。型は名の無い上忍の共通の型で、イチヤ（#412）・瀬織（#414）・弁天（#410）・凪紗（#411）・
					-- 久遠（#413）は人物の型
					local kojinAri: { [string]: boolean } = {
						KariIchiya = true,
						KariSeori = true,
						KariBenten = true,
						KariNagisa = true,
						KariKuon = true,
					}
					expect(character.clan).toBe("Saika")
					expect(`{butai.jonin} {Kata.kojinOf(butai.jonin) ~= nil}`).toBe(
						`{butai.jonin} {kojinAri[butai.jonin] == true}`
					)
					local karada = Stages.karadaOf(STAGE_ID)[butai.jonin]
					expect(karada).toBe(HONBAN_NO_KARADA[butai.jonin])
					if karada then
						expect(testkit.readFile(`assets/karada/{karada}.rbxmx`) ~= nil).toBe(true)
						expect(JoninKarada.scaleOf(butai.jonin, karada)).toBe(1)
					end
					expect(JoninKarada.kariKaradaOf(butai.jonin, "Tekigun")).toBe("GeninSaika")
					-- 組は久遠だけ（#484。人物の組 Kuon）
					expect(TaihiSerifu.kumiNameOf(butai.jonin, nil, STAGE_ID)).toBe(
						if butai.jonin == "KariKuon" then "Kuon" else nil
					)
				end
			elseif butai.id ~= "TekiMagoichi" then
				table.insert(shubi, butai.id)
				shubiKyoten[butai.kyoten] = (shubiKyoten[butai.kyoten] or 0) + 1
				-- 将のいない拠点の守備は、倍率の後で伊賀1〜3 と同じ 45（配置の値 22.5。#480 の倍率 2）
				expect(Config.Butai.Heisu.Iga4[butai.id]).toBe(22.5)
				expect(heisu).toBe(45)
				expect(heisu).toBe(Haichi.heisuOf("Iga3", "TekiZensen"))
			end
		end
		-- 守備は敵軍の拠点 18 に 1 隊ずつ。その拠点の部隊の並びの先頭（所属の拠点兵）
		expect(#shubi).toBe(18)
		for _, kyoten in haichi.kyoten do
			expect(`{kyoten.id} {shubiKyoten[kyoten.id]}`).toBe(
				`{kyoten.id} {if kyoten.gun == "Tekigun" then 1 else nil}`
			)
			if kyoten.gun == "Tekigun" then
				for _, butai in haichi.butai do
					if butai.kyoten == kyoten.id then
						expect(butai.jonin).toBe(nil)
						expect(butai.id ~= "TekiMagoichi").toBe(true)
						break
					end
				end
			end
		end
		-- 首領の孫市を除いて、名前つきの将 6 人と鉄砲頭 8 人。鉄砲頭は柵 3・尾根 2・本山 2・狐白の陣 1
		expect(sho).toBe(14)
		local teppo: { [string]: number } = {}
		for index = 1, 8 do
			local butai = butaiOf(`TekiTeppo{index}`)
			expect(butai.jonin).toBe(`KariTeppo{index}`)
			local basho = if string.sub(butai.kyoten, 1, 4) == "Saku"
				then "柵"
				elseif string.sub(butai.kyoten, 1, 3) == "One" then "尾根"
				elseif butai.kyoten == "KohakuJin" then "狐白の陣"
				else "本山"
			teppo[basho] = (teppo[basho] or 0) + 1
		end
		expect(teppo).toEqual({ ["柵"] = 3, ["尾根"] = 2, ["本山"] = 2, ["狐白の陣"] = 1 })
		-- 鉄砲頭の隊は鉄砲隊（#402 の飛び道具）。本山の鉄砲櫓だけ屋根の下（雨でも撃てる）。ほかの防衛の部隊は撃たない
		for _, butai in haichi.butai do
			if butai.gun == "Tekigun" and not TOMOSHIBI_TAI[butai.id] and not KYUCHI_TAI[butai.id] then
				local kitai = if string.sub(butai.id, 1, 9) == "TekiTeppo"
					then {
						shurui = if butai.id == "TekiTeppo6" then "TeppoYagura" else "Teppo",
						yane = if butai.id == "TekiTeppo6" then true else nil,
						-- 櫓の隊の席は屋根の下の四角の中だけ（#425。四角は Iga4Jin.spec.luau が照らす）
						shikaku = if butai.id == "TekiTeppo6" then butai.tobidogu and butai.tobidogu.shikaku else nil,
					}
					else nil
				expect(butai.tobidogu).toEqual(kitai)
			end
		end
		-- 鉄砲櫓の一斉射撃（#407。8 段の罠）: 櫓の隊の種類は、鉄砲の行の写しに広い射線だけを書き替えた行。帯は鉄砲より
		-- 幅が広く、射程は本山の木戸の口から櫓の拠点の中心まで届き、平野の柵の線の手前（1〜5 段で味方が行ける所）へは
		-- 届かない。帯の数は鉄砲と同じ（同時の帯の上限は変えない）。ほかの値は鉄砲と同じで、雨でも撃てる（屋根の下の印）
		local teppoGyo = Tobidogu.shuruiOf("Teppo") :: Tobidogu.Shurui
		local yaguraGyo = Tobidogu.shuruiOf("TeppoYagura") :: Tobidogu.Shurui
		expect(yaguraGyo.Haba > teppoGyo.Haba * 2).toBe(true)
		expect(yaguraGyo.Hon).toBe(teppoGyo.Hon)
		expect(yaguraGyo.Nagasa >= yaguraGyo.Shatei).toBe(true)
		local kawaru = { Haba = true, Shatei = true, Nagasa = true }
		for key, value in teppoGyo :: any do
			if not kawaru[key] then
				expect({ key, (yaguraGyo :: any)[key] } :: { any }).toEqual({ key, value } :: { any })
			end
		end
		local yaguraIchi = mejirushi.kyoten.Yagura
		local kido: Haichi.MonIchi? = nil
		local saku: Haichi.MonIchi? = nil
		for _, mon in monList do
			if mon.id == "HonzanKido" then
				kido = mon
			elseif mon.id == "SakuMonNaka" then
				saku = mon
			end
		end
		expect(math.abs((kido :: Haichi.MonIchi).z - yaguraIchi.z) <= yaguraGyo.Shatei).toBe(true)
		-- 柵の線（1〜5 段で味方が行ける北の端）は、射程にも帯の先にも入らない
		local sakuKyori = math.abs((saku :: Haichi.MonIchi).z - yaguraIchi.z)
		expect(sakuKyori > yaguraGyo.Shatei and sakuKyori > yaguraGyo.Nagasa).toBe(true)
		local function yaneOf(butaiId: string): boolean
			local ran = butaiOf(butaiId).tobidogu :: { shurui: string, yane: boolean? }
			return ran.yane == true
		end
		expect(Tobidogu.uteru(true, yaneOf("TekiTeppo6"))).toBe(true)
		expect(Tobidogu.uteru(true, yaneOf("TekiTeppo5"))).toBe(false)
		-- 開始時からいる敵軍の合計は 8410（守備 810 + 孫市の兵 1200 + 将 6 隊 3200 + 鉄砲頭 8 隊 3200。#480 で倍率 2）。祭壇の灯を
		-- 壊しに来る 5 隊（段の効果で出る。32・32・40・40・60）、罠の窮地の伏兵の頭の 5 隊（#407。200・400・360 × 3）も倍率 2
		expect(tomoshibiTai).toBe(5)
		expect(kyuchiTai).toBe(5)
		expect(uraTai).toBe(1)
		-- 開始時からいる 8410・灯を壊しに来る隊 204・罠の窮地 1680・9 段の裏切りの狐白の兵 200（#415）
		expect(gokei).toBe(8410 + 204 + 1680 + 200)
		-- 援軍の門はイチヤの伝令の 2 つ（#406。中の柵と鉄砲櫓が互いへ。下の検査）。櫓はまだ無い
		expect(#EngunMon.listOf(haichi)).toBe(2)
		expect(Heiki.yaguraListOf(STAGE_ID)).toEqual({})
		expect(haichi.mochikomi).toBe(nil)
	end
)

-- 段の効果のうち、今の記録で起こす効果（条件 moshi の合う効果。Dankai.kokaOkoruKa）を「種類:中身」の文字列で並べる
local function okoruKoka(state: Dankai.State, danId: string): { string }
	local result: { string } = {}
	for _, koka in (Dankai.danOf(STAGE_ID, danId) :: Dankai.Dan).koka or {} do
		if Dankai.kokaOkoruKa(state, koka) then
			local nakami = koka.ryo
				or koka.tenki
				or koka.kumi
				or koka.mon
				or (if koka.butai then table.concat(koka.butai, ",") else nil)
				or (if koka.narabi then koka.narabi[1].id else nil)
				or `{koka.komenaoshi or "-"}/{koka.nerai or "-"}/{tostring(koka.minimap)}`
			table.insert(result, `{koka.shurui}:{nakami}`)
		end
	end
	return result
end

-- 策を全部成功させた回（拠点は秒の内に落とし、灯は 4 つとも点り、岩爺は倒れない）の記録。時刻は 1000 から
local function seikoNoKai(): Dankai.State
	local state = Dankai.new(STAGE_ID) :: Dankai.State
	Dankai.susumu(state, false, 1000)
	for _, id in { "SekiJin", "MonomiNishi", "NakaHayashi", "HigashiSawa", "OneGuchi", "KuraNishi", "KuraHigashi" } do
		Dankai.seiatsu(state, id)
	end
	Dankai.susumu(state, false, 1001)
	for _, id in { "TomoshibiKita", "TomoshibiHigashi", "TomoshibiMinami", "TomoshibiNishi" } do
		Dankai.hataraita(state, id)
	end
	Dankai.susumu(state, false, 1050)
	Dankai.susumu(state, false, 1080)
	return state
end

-- 策を全部落とした回（物見・陽動・火薬は時間切れ、灯は点り、最後の祈りの番の間に岩爺が倒れる）の記録
local function shippaiNoKai(): Dankai.State
	local state = Dankai.new(STAGE_ID) :: Dankai.State
	Dankai.susumu(state, false, 1000)
	Dankai.seiatsu(state, "SekiJin")
	Dankai.susumu(state, false, 1001)
	Dankai.susumu(state, false, 1001 + 180)
	Dankai.susumu(state, false, 1001 + 180 + 240)
	Dankai.susumu(state, false, 1001 + 180 + 240 + 240)
	for _, id in { "TomoshibiKita", "TomoshibiHigashi", "TomoshibiMinami", "TomoshibiNishi" } do
		Dankai.hataraita(state, id)
	end
	Dankai.susumu(state, false, 1800)
	Dankai.okiru(state, "KariGanziRen")
	Dankai.susumu(state, false, 1810)
	return state
end

test(
	"案の 1〜5 段（#405）: 着陣 → 物見の策（180 秒）→ 陽動の策（240 秒）→ 火薬の策（火薬蔵 2 つ・240 秒）→ 四方の灯（灯 4 つ）→ 最後の祈り（岩爺が 30 秒耐える）。策は落としても次へ進み、最後の祈りが済むと（雨乞い失敗でも）6 段へ進む。門は最後の祈りまで開けない",
	function()
		local ids, byo, joken = {}, {}, {}
		for _, dan in teigi.dan do
			table.insert(ids, dan.id)
			table.insert(byo, dan.seigenByo or 0)
			table.insert(joken, dan.joken.shurui)
			expect(Serifu.textOf(dan.mokuhyo) ~= nil).toBe(true)
			expect(dan.joken.kazu).toBe(nil)
		end
		expect(ids).toEqual({
			"Chakujin",
			"Monomi",
			"Yodo",
			"Kayaku",
			"Tomoshibi",
			"Inori",
			"Uchu",
			"Yamazeme",
			"Benten",
			"Chufuku",
			-- 9 段から後（#415。Iga4Ato.spec.luau）
			"Uragiri",
			"Tsuigeki",
			"Kessen",
		})
		expect(byo).toEqual({ 0, 180, 240, 240, 0, 0, 0, 0, 0, 0, 0, 0, 0 })
		expect(joken).toEqual({
			"Seiatsu",
			"Seiatsu",
			"Seiatsu",
			"Seiatsu",
			"HeikiZenin",
			"Taeru",
			"Seiatsu",
			"Seiatsu",
			"JoninGekiha",
			"Seiatsu",
			"Taeru",
			"Taeru",
			"JoninGekiha",
		})
		expect(Serifu.textOf("DankaiIga4Chakujin")).toBe("関の陣を落とせ！")
		expect(Serifu.textOf("DankaiIga4Monomi")).toBe("祭壇を見張る物見を 3 つ落とせ！")
		expect(Serifu.textOf("DankaiIga4Yodo")).toBe("西の尾根口を取れ！")
		expect(Serifu.textOf("DankaiIga4Kayaku")).toBe("火薬蔵を 2 つ落とせ！")
		expect(Serifu.textOf("DankaiIga4Tomoshibi")).toBe("祭壇の灯を 4 つ守り切れ！")
		expect(Serifu.textOf("DankaiIga4Inori")).toBe("孫市の狙撃から岩爺を守れ！")
		-- 火薬の策は西と東の火薬蔵、四方の灯は兵器の表の灯 4 つ、最後の祈りは岩爺が 30 秒（示すのは雨乞いの祭壇）
		expect((Dankai.danOf(STAGE_ID, "Kayaku") :: Dankai.Dan).joken.kyotenList).toEqual({ "KuraNishi", "KuraHigashi" })
		expect((Dankai.danOf(STAGE_ID, "Tomoshibi") :: Dankai.Dan).joken.heikiList).toEqual({
			"TomoshibiKita",
			"TomoshibiHigashi",
			"TomoshibiMinami",
			"TomoshibiNishi",
		})
		expect((Dankai.danOf(STAGE_ID, "Inori") :: Dankai.Dan).joken).toEqual({
			shurui = "Taeru",
			jonin = "KariGanziRen",
			byo = 30,
			kyoten = "Saidan",
			-- 番の間だけ、岩爺を祭壇の中心から 8 の中に留める（#447）
			tomeru = { hankei = 8 },
		})
		-- 岩爺は、開始時から雨乞いの祭壇を守る味方の将
		expect(butaiOf("MikataGanzi").jonin).toBe("KariGanziRen")
		expect(butaiOf("MikataGanzi").kyoten).toBe("Saidan")
		expect(Shohai.isVictory(teigi.shori)).toBe(true)
		expect(ResultMessage.reasons[teigi.shori] ~= nil).toBe(true)
		expect(Dankai.kachiTomeru(STAGE_ID)).toBe(true)
		expect(teigi.tsuiju).toBe(nil)
		-- 強敵は狐白の陣の狐白と、#415 の絵巻蔵の狐白・孫市
		expect(#(teigi.kyoteki :: { Dankai.Kyoteki })).toBe(3)
		-- 窮地は罠の 5 行（#407。下の「罠の窮地」の検査）
		expect(#(teigi.kyuchi :: { Dankai.Kyuchi })).toBe(5)
		expect(teigi.oiteMugen).toBe(nil)
		-- 門 7 つは、四方の灯までのどの段も開けない（最後の祈りから先は下の「6〜8 段」の検査）
		for index = 1, 5 do
			for _, item in teigi.dan[index].koka or {} do
				expect(item.shurui ~= "MonAkeru" and item.shurui ~= "MonShimeru").toBe(true)
			end
		end
		-- 通しでたどる（時刻を渡す。秒の内に条件を満たす）
		local state = Dankai.new(STAGE_ID) :: Dankai.State
		local kekka = Dankai.susumu(state, false, 0)
		expect(kekka.sunda).toEqual({})
		expect((kekka.tsugi :: Dankai.Dan).id).toBe("Chakujin")
		expect(Dankai.taishoListOf(state)).toEqual({ "SekiJin" })
		-- 1 段は制限時間が無い（いくら待っても進まない）
		expect(Dankai.nokoriByoOf(state, 0)).toBe(nil)
		expect(Dankai.susumu(state, false, 10000).sunda).toEqual({})
		Dankai.seiatsu(state, "SekiJin")
		kekka = Dankai.susumu(state, false, 10000)
		expect(kekka.sunda).toEqual({ "Chakujin" })
		expect((kekka.tsugi :: Dankai.Dan).id).toBe("Monomi")
		expect(Dankai.taishoListOf(state)).toEqual({ "MonomiNishi", "NakaHayashi", "HigashiSawa" })
		expect(Dankai.nokoriByoOf(state, 10000)).toBe(180)
		Dankai.seiatsu(state, "HigashiSawa")
		Dankai.seiatsu(state, "MonomiNishi")
		expect(Dankai.susumu(state, false, 10100).sunda).toEqual({})
		expect(Dankai.taishoListOf(state)).toEqual({ "NakaHayashi" })
		Dankai.seiatsu(state, "NakaHayashi")
		kekka = Dankai.susumu(state, false, 10179)
		expect(kekka.sunda).toEqual({ "Monomi" })
		expect(kekka.shippai).toEqual({})
		expect((kekka.tsugi :: Dankai.Dan).id).toBe("Yodo")
		expect(Dankai.taishoListOf(state)).toEqual({ "OneGuchi" })
		expect(Dankai.nokoriByoOf(state, 10179)).toBe(240)
		-- 3 段は尾根口。尾根の鉄砲陣を先に落としても済まない
		Dankai.seiatsu(state, "OneTeppo")
		expect(Dankai.susumu(state, false, 10200).sunda).toEqual({})
		Dankai.seiatsu(state, "OneGuchi")
		kekka = Dankai.susumu(state, false, 10418)
		expect(kekka.sunda).toEqual({ "Yodo" })
		expect((kekka.tsugi :: Dankai.Dan).id).toBe("Kayaku")
		expect(Dankai.taishoListOf(state)).toEqual({ "KuraNishi", "KuraHigashi" })
		expect(Dankai.nokoriByoOf(state, 10418)).toBe(240)
		-- 4 段は火薬蔵 2 つ（順は問わない）
		Dankai.seiatsu(state, "KuraHigashi")
		expect(Dankai.susumu(state, false, 10500).sunda).toEqual({})
		Dankai.seiatsu(state, "KuraNishi")
		kekka = Dankai.susumu(state, false, 10600)
		expect(kekka.sunda).toEqual({ "Kayaku" })
		expect((kekka.tsugi :: Dankai.Dan).id).toBe("Tomoshibi")
		-- 5 段（四方の灯）は制限時間が無く、灯 4 つが点るまで待つ。示すのは灯の手前の拠点（雨乞いの祭壇）
		expect(Dankai.nokoriByoOf(state, 10600)).toBe(nil)
		expect(Dankai.taishoListOf(state)).toEqual({ "Saidan" })
		expect(Dankai.susumu(state, false, 20000).sunda).toEqual({})
		for _, id in { "TomoshibiNishi", "TomoshibiKita", "TomoshibiMinami" } do
			Dankai.hataraita(state, id)
		end
		expect(Dankai.susumu(state, false, 20000).sunda).toEqual({})
		expect(Dankai.nokoriOf(state)).toEqual({ "TomoshibiHigashi" })
		Dankai.hataraita(state, "TomoshibiHigashi")
		kekka = Dankai.susumu(state, false, 20000)
		expect(kekka.sunda).toEqual({ "Tomoshibi" })
		expect((kekka.tsugi :: Dankai.Dan).id).toBe("Inori")
		-- 最後の祈り: 番が来てから 30 秒。岩爺が倒れなければ済む（雨）
		expect(Dankai.taishoListOf(state)).toEqual({ "Saidan" })
		expect(Dankai.nokoriByoOf(state, 20010)).toBe(20)
		expect(Dankai.susumu(state, false, 20029).sunda).toEqual({})
		kekka = Dankai.susumu(state, false, 20030)
		expect(kekka.sunda).toEqual({ "Inori" })
		expect(kekka.shippai).toEqual({})
		expect((kekka.tsugi :: Dankai.Dan).id).toBe("Uchu")
		expect(kekka.owari).toBe(false)
		expect(Dankai.sakuTextOf(state)).toBe("Monomi:Seiko,Yodo:Seiko,Kayaku:Seiko,Inori:Seiko")
		-- 策を落とす: 物見を 1 つ残したまま 180 秒、尾根口を取れないまま 240 秒、火薬蔵を 1 つ残したまま 240 秒が過ぎると、
		-- 時間切れで進む（負けにしない）
		local otosu = Dankai.new(STAGE_ID) :: Dankai.State
		Dankai.susumu(otosu, false, 0)
		Dankai.seiatsu(otosu, "SekiJin")
		Dankai.susumu(otosu, false, 50)
		Dankai.seiatsu(otosu, "MonomiNishi")
		Dankai.seiatsu(otosu, "HigashiSawa")
		expect(Dankai.susumu(otosu, false, 229).sunda).toEqual({})
		kekka = Dankai.susumu(otosu, false, 230)
		expect(kekka.sunda).toEqual({ "Monomi" })
		expect(kekka.shippai).toEqual({ "Monomi" })
		expect((kekka.tsugi :: Dankai.Dan).id).toBe("Yodo")
		expect(Dankai.susumu(otosu, false, 469).sunda).toEqual({})
		kekka = Dankai.susumu(otosu, false, 470)
		expect(kekka.sunda).toEqual({ "Yodo" })
		expect(kekka.shippai).toEqual({ "Yodo" })
		Dankai.seiatsu(otosu, "KuraNishi")
		expect(Dankai.susumu(otosu, false, 709).sunda).toEqual({})
		kekka = Dankai.susumu(otosu, false, 710)
		expect(kekka.sunda).toEqual({ "Kayaku" })
		expect(kekka.shippai).toEqual({ "Kayaku" })
		expect(kekka.owari).toBe(false)
		expect({
			Dankai.shippaiKa(otosu, "Chakujin"),
			Dankai.shippaiKa(otosu, "Monomi"),
			Dankai.shippaiKa(otosu, "Yodo"),
			Dankai.shippaiKa(otosu, "Kayaku"),
		}).toEqual({ false, true, true, true })
		-- 最後の祈りの番の前に岩爺が倒れていても（再起して戻る）、番の間に倒れなければ失敗にならない。番の間に倒れたら、
		-- 30 秒を待たずに、その時に失敗で進む（雨乞い失敗。やり直しは無い）
		Dankai.okiru(otosu, "KariGanziRen")
		for _, id in { "TomoshibiKita", "TomoshibiHigashi", "TomoshibiMinami", "TomoshibiNishi" } do
			Dankai.hataraita(otosu, id)
		end
		kekka = Dankai.susumu(otosu, false, 900)
		expect(kekka.sunda).toEqual({ "Tomoshibi" })
		expect(Dankai.susumu(otosu, false, 905).sunda).toEqual({})
		Dankai.okiru(otosu, "KariGanziRen")
		kekka = Dankai.susumu(otosu, false, 906)
		expect(kekka.sunda).toEqual({ "Inori" })
		expect(kekka.shippai).toEqual({ "Inori" })
		-- 雨乞い失敗でも、6 段（雨中の突破）へ進む
		expect((kekka.tsugi :: Dankai.Dan).id).toBe("Uchu")
		expect(kekka.owari).toBe(false)
		expect(Dankai.sakuTextOf(otosu)).toBe("Monomi:Shippai,Yodo:Shippai,Kayaku:Shippai,Inori:Shippai")
		-- 番の前に落としていた拠点も数える（関の陣の前に物見 3 つを落としていれば、1 段と一緒に 2 段も済む）
		local saki = Dankai.new(STAGE_ID) :: Dankai.State
		Dankai.susumu(saki, false, 0)
		for _, id in { "MonomiNishi", "NakaHayashi", "HigashiSawa", "SekiJin" } do
			Dankai.seiatsu(saki, id)
		end
		expect(Dankai.susumu(saki, false, 300).sunda).toEqual({ "Chakujin", "Monomi" })
		-- 窓口で段を進めても（SusumeDankai。条件を待たない）、同じ順に全部済む。shippai を渡すと、策を失敗として進める
		-- （失敗しない 1 段・四方の灯・6 段から先は、渡しても失敗にならない）
		local tobasu = Dankai.new(STAGE_ID) :: Dankai.State
		Dankai.susumu(tobasu, false, 0)
		local tobashita = {}
		for index = 1, #teigi.dan do
			local shippai = index % 2 == 1
			local susunda = Dankai.tobasu(tobasu, shippai)
			table.insert(tobashita, `{susunda.sunda[1]}:{#susunda.shippai}:{susunda.owari}`)
		end
		expect(tobashita).toEqual({
			"Chakujin:0:false",
			"Monomi:0:false",
			"Yodo:1:false",
			"Kayaku:0:false",
			"Tomoshibi:0:false",
			"Inori:0:false",
			"Uchu:0:false",
			"Yamazeme:0:false",
			"Benten:0:false",
			"Chufuku:0:false",
			-- 9 段から後（#415）。9 段と追撃は耐える段の形なので、窓口で失敗として飛ばすと失敗の記録になる（遊ぶ時は
			-- 狐白が倒れないので、いつも成功）
			"Uragiri:1:false",
			"Tsuigeki:0:false",
			"Kessen:0:true",
		})
		expect(Dankai.sakuTextOf(tobasu)).toBe(
			"Monomi:Seiko,Yodo:Shippai,Kayaku:Seiko,Inori:Seiko,Uragiri:Shippai,Tsuigeki:Seiko"
		)
		-- 2 段の効果で動き出す 3 隊は、配置の持ち場で待つ部隊の全部
		local mochiba = {}
		for _, butai in haichi.butai do
			if butai.mochiba then
				table.insert(mochiba, butai.id)
			end
		end
		expect(mochiba).toEqual({ "MikataAtoza", "MikataAun", "MikataKarma" })
		-- 1〜5 段の対象の拠点は、門が全部閉じたままでたどれる（柵の線の手前）
		for index = 1, 6 do
			for _, id in teigi.dan[index].joken.kyotenList or {} do
				expect(mejirushi.kyoten[id].z > -40).toBe(true)
			end
		end
		-- 勝ちの決着は、ステージの締め台詞の行が無いままで組める。勝利の会話（孫市の一言。#415）を流す
		local kachi = Ketchaku.planOf(stage, true, teigi.shori)
		expect(kachi.victory).toBe(true)
		expect(Moji.tokuMoshi(kachi.title)).toBe("伊賀軍勝利")
		expect(kachi.kaiwa).toBe("Iga4KachiKaiwa")
		expect(Ketchaku.totalOf(kachi) > 0).toBe(true)
	end
)

-- 段 index の番の時に開いている門（それより前の段の効果 MonAkeru。門を開ける効果に条件 moshi は付けない）
local function akuMonOf(index: number): { [string]: boolean }
	local aku: { [string]: boolean } = {}
	for mae = 1, index - 1 do
		for _, koka in teigi.dan[mae].koka or {} do
			if koka.shurui == "MonAkeru" then
				expect(koka.moshi).toBe(nil)
				aku[koka.mon :: string] = true
			end
		end
	end
	return aku
end

-- 開いている門 aku で、連合の本陣からつながりをたどれる拠点（閉じた門をくぐるつながりは通れない。拠点の持ち主は見ない）
local function tadoreruOf(aku: { [string]: boolean }): { [string]: boolean }
	local tojita: { [string]: boolean } = {}
	for _, mon in monList do
		if not aku[mon.id] then
			tojita[Haichi.pairKey(mon.kyotenA, mon.kyotenB)] = true
		end
	end
	return tadoreru("RengoJin", tojita)
end

-- 段 danId の表の行と、並びの番号
local function danGyoOf(danId: string): (Dankai.Dan, number)
	for index, dan in teigi.dan do
		if dan.id == danId then
			return dan, index
		end
	end
	error(`段 {danId} が無い`)
end

-- 段 danId の効果のうち、種類 shurui の効果
local function kokaOf(danId: string, shurui: string): { Dankai.Koka }
	local list: { Dankai.Koka } = {}
	for _, koka in (danGyoOf(danId)).koka or {} do
		if koka.shurui == shurui then
			table.insert(list, koka)
		end
	end
	return list
end

test(
	"6〜8 段（#406）: 最後の祈りが済むと（雨でも雨乞い失敗でも）平野の柵 3 つが開き、6 段の雨中の突破は柵 3 つを落とす（制限時間なし）→ 両翼の山の門が開く。どの段の対象の拠点も、その番に開いている門で連合の本陣からたどれる",
	function()
		-- 門を開ける効果は条件を付けない（雨乞い失敗の回も同じ門が開く）
		local monOf = function(danId: string): { string }
			local list: { string } = {}
			for _, koka in kokaOf(danId, "MonAkeru") do
				table.insert(list, koka.mon :: string)
			end
			return list
		end
		expect(monOf("Inori")).toEqual({ "SakuMonNishi", "SakuMonNaka", "SakuMonHigashi" })
		local uchu = danGyoOf("Uchu")
		expect(uchu.joken).toEqual({ shurui = "Seiatsu", kyotenList = { "SakuNishi", "SakuNaka", "SakuHigashi" } })
		expect(uchu.seigenByo).toBe(nil)
		expect(Serifu.textOf(uchu.mokuhyo)).toBe("平野の柵を 3 つ破れ！")
		expect(monOf("Uchu")).toEqual({ "OneMon", "HigashiMon" })
		-- 7 段の山攻め: 尾根の砦と東の麓（制限時間なし）→ 本山の木戸
		local yamazeme = danGyoOf("Yamazeme")
		expect(yamazeme.joken).toEqual({ shurui = "Seiatsu", kyotenList = { "OneToride", "HigashiFumoto" } })
		expect(yamazeme.seigenByo).toBe(nil)
		expect(Serifu.textOf(yamazeme.mokuhyo)).toBe("尾根の砦と東の麓を落とせ！")
		expect(monOf("Yamazeme")).toEqual({ "HonzanKido" })
		-- 8 段の本山の中腹: 弁天を倒す（倒した時にすぐ撃破の知らせ）→ 祝詞の陣と鉄砲櫓 → 雑賀の本陣の木戸
		local benten, bentenBan = danGyoOf("Benten")
		expect(benten.joken).toEqual({ shurui = "JoninGekiha", jonin = "KariBenten" })
		expect(benten.gekihaSugu).toBe(true)
		expect(Serifu.textOf(benten.mokuhyo)).toBe("祝詞の陣の弁天を倒せ！")
		expect(butaiOf("TekiBenten").jonin).toBe("KariBenten")
		expect(butaiOf("TekiBenten").kyoten).toBe("Norito")
		expect(tadoreruOf(akuMonOf(bentenBan)).Norito).toBe(true)
		local chufuku = danGyoOf("Chufuku")
		expect(chufuku.joken).toEqual({ shurui = "Seiatsu", kyotenList = { "Norito", "Yagura" } })
		expect(Serifu.textOf(chufuku.mokuhyo)).toBe("祝詞の陣と鉄砲櫓を落とせ！")
		expect(monOf("Chufuku")).toEqual({ "HonjinKido" })
		-- 8 段が済むと、門は 7 つとも開いている
		local zenbu = akuMonOf(#teigi.dan + 1)
		for _, mon in monList do
			expect({ mon.id, zenbu[mon.id] == true } :: { any }).toEqual({ mon.id, true } :: { any })
		end
		-- 弁天を倒した時の込め直し: 条件の無い効果で、その時の倍率に掛ける（火薬の策の成功・既定・三段撃ちのどの後でも延びる）
		local kae = kokaOf("Benten", "TobidoguKae")
		expect(#kae).toBe(1)
		expect({ kae[1].komenaoshi, kae[1].kakeru, kae[1].moshi } :: { any }).toEqual({
			"BentenKomenaoshi",
			true,
			nil,
		} :: { any })
		local bai = Dankai.ryoOf(STAGE_ID, "BentenKomenaoshi") :: number
		expect(bai > 1).toBe(true)
		local teppo = Config.Tobidogu.Shurui.Teppo.Komenaoshi
		for _, mae in
			{
				1,
				Dankai.ryoOf(STAGE_ID, "KayakuKomenaoshi") :: number,
				Dankai.ryoOf(STAGE_ID, "SandanKomenaoshi") :: number,
			}
		do
			expect(teppo * mae * bai > teppo * mae).toBe(true)
		end
		-- どの段の対象の拠点も、その番に開いている門でたどれる。閉じたままの門の向こうは段の対象にしない
		for index, dan in teigi.dan do
			local tsuku = tadoreruOf(akuMonOf(index))
			for _, id in dan.joken.kyotenList or {} do
				expect({ dan.id, id, tsuku[id] == true } :: { any }).toEqual({ dan.id, id, true } :: { any })
			end
		end
		-- 雨の回も雨乞い失敗の回も、6 段へ進み、柵 3 つを落とすと済む
		for _, state in { seikoNoKai(), shippaiNoKai() } do
			local ima = Dankai.imaOf(state) :: Dankai.Dan
			expect(ima.id).toBe("Uchu")
			expect(Dankai.taishoListOf(state)).toEqual({ "SakuNishi", "SakuNaka", "SakuHigashi" })
			Dankai.seiatsu(state, "SakuNaka")
			Dankai.seiatsu(state, "SakuNishi")
			expect(Dankai.susumu(state, false, 5000).sunda).toEqual({})
			Dankai.seiatsu(state, "SakuHigashi")
			expect(Dankai.susumu(state, false, 5001).sunda[1]).toBe("Uchu")
			-- 7 段: 尾根の砦だけでは済まない。東の麓は番の前（2 段から攻められる）に落としていても数え、取り返されても消えない
			expect(Dankai.taishoListOf(state)).toEqual({ "OneToride", "HigashiFumoto" })
			Dankai.seiatsu(state, "OneToride")
			expect(Dankai.susumu(state, false, 5100).sunda).toEqual({})
			Dankai.seiatsu(state, "HigashiFumoto")
			expect(Dankai.susumu(state, false, 5101).sunda[1]).toBe("Yamazeme")
		end
		local mae = shippaiNoKai()
		Dankai.seiatsu(mae, "HigashiFumoto")
		for _, id in { "SakuNishi", "SakuNaka", "SakuHigashi", "OneToride" } do
			Dankai.seiatsu(mae, id)
		end
		expect(Dankai.susumu(mae, false, 6000).sunda).toEqual({ "Uchu", "Yamazeme" })
		-- 8 段: 祝詞の陣と鉄砲櫓を先に落としていても、弁天を倒すまで済まない。倒すと 2 つとも済んで、9 段の裏切りへ（#415。
		-- 9 段から後は Iga4Ato.spec.luau）
		Dankai.seiatsu(mae, "Norito")
		Dankai.seiatsu(mae, "Yagura")
		expect(Dankai.susumu(mae, false, 6100).sunda).toEqual({})
		Dankai.okiru(mae, "KariBenten")
		local owari = Dankai.susumu(mae, false, 6101)
		expect(owari.sunda).toEqual({ "Benten", "Chufuku" })
		expect(owari.owari).toBe(false)
		expect((Dankai.imaOf(mae) :: Dankai.Dan).id).toBe("Uragiri")
	end
)

test(
	"策の連鎖（#405 の本文の表）: 全部成功させた回は、込め直しの倍率 → 灯を壊しに来る 3 隊 → 雨と士気（物見の成功の効果は無い。#491）。全部落とした回は、成功の報いが起きず、敵士気 +10・+15・+10、灯の守る秒が長い組、伏せ鉄砲（孫市の一言）と尾根の鉄砲隊の別働、敵士気 100 と三段撃ち",
	function()
		local seiko = seikoNoKai()
		expect((Dankai.imaOf(seiko) :: Dankai.Dan).id).toBe("Uchu")
		expect(Dankai.sakuTextOf(seiko)).toBe("Monomi:Seiko,Yodo:Seiko,Kayaku:Seiko,Inori:Seiko")
		expect(okoruKoka(seiko, "Chakujin")).toEqual({
			"TobidoguKarauchi:TekiTeppo1,TekiTeppo2,TekiTeppo3",
			"HeisuSongai:IsseiSongai",
			"Serifu:Iga4Issei1",
		})
		expect(okoruKoka(seiko, "Monomi")).toEqual({
			"Ugokidasu:MikataAtoza,MikataAun,MikataKarma",
			"Serifu:Iga4MonomiSeiko",
			-- 陽動の段の始めの見返り（#477。成功でも失敗でも）
			"Serifu:Iga4YodoMikaeri",
		})
		expect(okoruKoka(seiko, "Yodo")).toEqual({ "Serifu:Iga4YodoSeiko", "Serifu:Iga4KayakuMikaeri" })
		expect(okoruKoka(seiko, "Kayaku")).toEqual({
			"TobidoguKae:KayakuKomenaoshi/-/nil",
			"Serifu:Iga4KayakuSeiko",
			"Shutsugen:TekiKage1,TekiKage2,TekiYobi",
			"Serifu:Iga4Tomoshibi",
		})
		expect(okoruKoka(seiko, "Tomoshibi")).toEqual({ "Serifu:Iga4Inori" })
		local sakuAku = { "MonAkeru:SakuMonNishi", "MonAkeru:SakuMonNaka", "MonAkeru:SakuMonHigashi" }
		expect(okoruKoka(seiko, "Inori")).toEqual({
			sakuAku[1],
			sakuAku[2],
			sakuAku[3],
			"Tenki:Ame",
			"ShikiSageru:AmagoiTekiSage",
			"ShikiAgeru:AmagoiMikataAge",
			"Serifu:Iga4AmagoiSeiko",
		})
		local shippai = shippaiNoKai()
		expect((Dankai.imaOf(shippai) :: Dankai.Dan).id).toBe("Uchu")
		expect(Dankai.sakuTextOf(shippai)).toBe("Monomi:Shippai,Yodo:Shippai,Kayaku:Shippai,Inori:Shippai")
		-- 1 段は策でない（成功・失敗が無い）
		expect(okoruKoka(shippai, "Chakujin")).toEqual(okoruKoka(seiko, "Chakujin"))
		-- 物見を落としても、西の風魔の 3 隊は動き出す（進行に要る効果）
		expect(okoruKoka(shippai, "Monomi")).toEqual({
			"Ugokidasu:MikataAtoza,MikataAun,MikataKarma",
			"ShikiAgeru:MonomiShippaiShiki",
			"Serifu:Iga4MonomiShippai",
			"Serifu:Iga4YodoMikaeri",
		})
		expect(okoruKoka(shippai, "Yodo")).toEqual({
			"ShikiAgeru:YodoShippaiShiki",
			"Serifu:Iga4YodoShippai",
			"Serifu:Iga4KayakuMikaeri",
		})
		-- 火薬を落としても雨乞いは始まる。物見・陽動を落としていた分の隊が、ここで祭壇へ出る
		expect(okoruKoka(shippai, "Kayaku")).toEqual({
			"ShikiAgeru:KayakuShippaiShiki",
			"HeikiKae:TomoshibiNagai",
			"Serifu:Iga4KayakuShippai",
			"Shutsugen:TekiKage1,TekiKage2,TekiYobi",
			"Shutsugen:TekiFuse",
			"Serifu:Iga4FuseKuru",
			"Shutsugen:TekiBetsu",
			"Serifu:Iga4Tomoshibi",
		})
		expect(okoruKoka(shippai, "Inori")).toEqual({
			sakuAku[1],
			sakuAku[2],
			sakuAku[3],
			"ShikiAgeru:AmagoiShippaiShiki",
			"TobidoguKae:SandanKomenaoshi/-/nil",
			"Serifu:Iga4AmagoiShippai1",
		})
		-- 物見だけ落とした回: 伏せ鉄砲だけが足される（尾根の鉄砲隊の別働は出ない）
		local monomi = Dankai.new(STAGE_ID) :: Dankai.State
		Dankai.susumu(monomi, false, 0)
		Dankai.seiatsu(monomi, "SekiJin")
		Dankai.susumu(monomi, false, 1)
		Dankai.susumu(monomi, false, 181)
		for _, id in { "OneGuchi", "KuraNishi", "KuraHigashi" } do
			Dankai.seiatsu(monomi, id)
		end
		Dankai.susumu(monomi, false, 182)
		expect(Dankai.sakuTextOf(monomi)).toBe("Monomi:Shippai,Yodo:Seiko,Kayaku:Seiko")
		expect(okoruKoka(monomi, "Kayaku")).toEqual({
			"TobidoguKae:KayakuKomenaoshi/-/nil",
			"Serifu:Iga4KayakuSeiko",
			"Shutsugen:TekiKage1,TekiKage2,TekiYobi",
			"Shutsugen:TekiFuse",
			"Serifu:Iga4FuseKuru",
			"Serifu:Iga4Tomoshibi",
		})
		-- まだ済んでいない段を指した効果は起こさない（最後の祈りの効果のうち、条件の付いたものは番の間は 1 つも起きない。
		-- 残るのは条件の無い柵の門 3 つ）
		expect(okoruKoka(monomi, "Inori")).toEqual(sakuAku)
		-- 台詞の話者は、この戦場にいる人物（両軍の首領のハヤテと孫市と、配置の部隊の将）。文は全部ある
		local washa: { [string]: boolean } = { KariMagoichi = true, Hayate = true }
		for _, butai in haichi.butai do
			if butai.jonin then
				washa[butai.jonin] = true
			end
		end
		for _, dan in teigi.dan do
			for _, koka in dan.koka or {} do
				for _, gyo in koka.narabi or {} do
					expect(`{gyo.id} {washa[gyo.speaker] == true}`).toBe(`{gyo.id} true`)
					expect(Serifu.textOf(gyo.id) ~= nil).toBe(true)
				end
			end
		end
		-- 最初の一斉射撃の 3 行は本文の文
		expect(Serifu.textOf("Iga4Issei1")).toBe("狐白の言ったとおりだ。風魔が絵巻を奪いに来た")
		expect(Serifu.textOf("Iga4Issei2")).toBe("種子島の弾幕がすごいわ。近づくのは無理ね。")
		expect(Serifu.textOf("Iga4Issei3")).toBe(
			"火縄は雨で無効化する。雨を呼ぶまで祭壇をまもってくれい。"
		)
		expect(Serifu.textOf("Iga4AmagoiShippai1")).toBe("雑賀の鉄砲、三段撃ち！")
		-- 一斉射撃で兵が減るのは、関の陣へ出る中と東の 4 隊（開始時からいる味方の攻略の部隊）
		local chakujinKoka = (Dankai.danOf(STAGE_ID, "Chakujin") :: Dankai.Dan).koka :: { Dankai.Koka }
		local issei = chakujinKoka[2]
		expect(issei.shurui).toBe("HeisuSongai")
		for _, id in issei.butai :: { string } do
			expect(butaiOf(id).gun).toBe("Mikatagun")
			expect(butaiOf(id).yusen).toBe("SekiJin")
		end
		-- 一斉射撃の音と煙を出すのは、柵の列（西・中・東の柵）の鉄砲頭の 3 隊（#405 の PM判断 2026-12-08 09:10。射線の帯は
		-- 出さない。成功・失敗の条件は無い）
		local karauchi = chakujinKoka[1]
		expect(karauchi.shurui).toBe("TobidoguKarauchi")
		expect(karauchi.moshi).toBe(nil)
		local saku = {}
		for _, id in karauchi.butai :: { string } do
			local butai = butaiOf(id)
			expect(butai.gun).toBe("Tekigun")
			expect((butai.tobidogu :: { shurui: string }).shurui).toBe("Teppo")
			table.insert(saku, butai.kyoten)
		end
		expect(saku).toEqual({ "SakuNishi", "SakuNaka", "SakuHigashi" })
	end
)

test(
	"関の陣は固い（#405 の PM判断 2026-12-08 09:10）: 敵軍のものの間だけ耐久の上限が高く、ほかの敵軍の拠点は 80・本陣 300、味方軍の拠点は 60・本陣 120 のまま。味方軍が取った後の関の陣は 60。守備 45 と予備兵 90 は変えず、耐久はその合計より多い",
	function()
		local function jogenOf(id: string, honjin: boolean, gun: "Mikatagun" | "Tekigun", stageId: string?): number
			return Kyoten.maxTaikyu(Kyoten.new(id, honjin, gun, nil, stageId or STAGE_ID))
		end
		local byId = Config.Kyoten.StageTaikyu.Iga4.Tekigun.ById :: { [string]: number }
		local ids = {}
		for id in byId do
			table.insert(ids, id)
		end
		expect(ids).toEqual({ "SekiJin" })
		local seki = jogenOf("SekiJin", false, "Tekigun")
		expect(seki).toBe(byId.SekiJin)
		-- 開始時の耐久もこの上限から
		expect(Kyoten.new("SekiJin", false, "Tekigun", nil, STAGE_ID).taikyu).toBe(seki)
		for _, kyoten in haichi.kyoten do
			local kitai = if kyoten.id == "SekiJin"
				then seki
				elseif kyoten.gun == "Tekigun" then (if kyoten.honjin then 300 else 80)
				else (if kyoten.honjin then 120 else 60)
			expect(`{kyoten.id} {jogenOf(kyoten.id, kyoten.honjin, kyoten.gun)}`).toBe(`{kyoten.id} {kitai}`)
		end
		-- 味方軍が取った後は味方軍の通常拠点の上限。ほかのステージの同じ ID の拠点には掛からない
		expect(jogenOf("SekiJin", false, "Mikatagun")).toBe(60)
		expect(jogenOf("SekiJin", false, "Tekigun", "Iga3")).toBe(80)
		expect(jogenOf("SekiJin", false, "Tekigun", "Iga1")).toBe(80)
		-- 守備は 45 のまま（本人の確定 2026-12-07）。予備兵はその 2 倍。耐久はその合計（守備の兵が倒れて減る分）より多く、
		-- 残りは攻める軍が範囲にいる間の時間の減りで落ちる（見積もりは Config.luau の伊賀4 の節）
		local shubi = Haichi.heisuOf(STAGE_ID, "TekiSeki") :: number
		expect(shubi).toBe(45)
		expect(Config.Gundan.YobiheiRate).toBe(2)
		expect(seki > shubi * (1 + Config.Gundan.YobiheiRate)).toBe(true)
		expect(seki > Config.Kyoten.Taikyu.Tekigun.Kyoten).toBe(true)
	end
)

test(
	"策の値（#405 の本文の表。Config.Dankai.Ryo の Iga4）: 予兆は 1.2 秒のまま（物見の成功の 1.6 秒は #491 でやめた）、込め直し 3.5 → 6 秒、三段撃ち 1.5 秒。敵士気は 60 から +10・+15・+10（上限 100 に削られない）、雨で敵 −25・味方 +20、雨乞いの失敗で敵 100",
	function()
		local ryo = (Config.Dankai.Ryo :: { [string]: { [string]: number } }).Iga4
		local teppo = Config.Tobidogu.Shurui.Teppo
		expect(teppo.Nerai).toBe(1.2)
		expect(teppo.Komenaoshi).toBe(3.5)
		local function bairitsu(komenaoshi: number, nerai: number): Tobidogu.Bairitsu
			return { komenaoshi = komenaoshi, nerai = nerai, minimap = false }
		end
		-- 何も起きていない間
		expect(Tobidogu.neraiByoOf(teppo, Tobidogu.newBairitsu())).toBe(1.2)
		expect(Tobidogu.komenaoshiByoOf(teppo, Tobidogu.newBairitsu())).toBe(3.5)
		-- 物見の成功は飛び道具を変えない（#491。狙う秒の倍率もミニマップの射線も無い）。火薬の成功・雨乞いの失敗（三段撃ち）
		expect(Dankai.ryoOf(STAGE_ID, "MonomiNerai")).toBe(nil)
		for _, dan in teigi.dan do
			for _, koka in dan.koka or {} do
				if koka.shurui == "TobidoguKae" then
					expect(`{dan.id} {koka.nerai} {koka.minimap}`).toBe(`{dan.id} nil nil`)
				end
			end
		end
		expect(Tobidogu.komenaoshiByoOf(teppo, bairitsu(Dankai.ryoOf(STAGE_ID, "KayakuKomenaoshi") :: number, 1))).toBeNear(
			6,
			1e-9
		)
		expect(Tobidogu.komenaoshiByoOf(teppo, bairitsu(Dankai.ryoOf(STAGE_ID, "SandanKomenaoshi") :: number, 1))).toBeNear(
			1.5,
			1e-9
		)
		expect(ryo.IsseiSongai).toBe(0.2)
		-- 士気: 開始時は敵 60・味方 60（#405 の PM判断 2026-12-08 09:10）
		local zenShippai = Shiki.newGun(nil, STAGE_ID)
		expect(zenShippai).toEqual({ Mikatagun = 60, Tekigun = 60 })
		local ato = {}
		local fueta = {}
		for _, name in { "MonomiShippaiShiki", "YodoShippaiShiki", "KayakuShippaiShiki", "AmagoiShippaiShiki" } do
			local kekka = Shiki.ageru(zenShippai, "Tekigun", Dankai.ryoOf(STAGE_ID, name) :: number)
			table.insert(ato, kekka.ato)
			table.insert(fueta, kekka.ato - kekka.mae)
		end
		-- 物見 +10 で 70、陽動 +15 で 85、火薬 +10 で 95（3 つとも上限に削られずに出る）、雨乞いの失敗で 100
		expect({ ryo.MonomiShippaiShiki, ryo.YodoShippaiShiki, ryo.KayakuShippaiShiki }).toEqual({ 10, 15, 10 })
		expect(ato).toEqual({ 70, 85, 95, 100 })
		expect(fueta).toEqual({ 10, 15, 10, 5 })
		expect(zenShippai.Mikatagun).toBe(60)
		-- 雨乞いの失敗は、策を落としていない回でも敵士気を 100 にする
		local shippaiDake = Shiki.newGun(nil, STAGE_ID)
		expect(Shiki.ageru(shippaiDake, "Tekigun", ryo.AmagoiShippaiShiki).ato).toBe(100)
		-- 雨: 敵 −25（下がる側の軍の倍率 0.5 が掛かるので、量は 50）・味方 +20
		local seiko = Shiki.newGun(nil, STAGE_ID)
		local mae, sageta = Shiki.sageru(seiko, "Tekigun", Dankai.ryoOf(STAGE_ID, "AmagoiTekiSage") :: number)
		expect({ mae, sageta }).toEqual({ 60, 35 })
		expect(Shiki.ageru(seiko, "Mikatagun", Dankai.ryoOf(STAGE_ID, "AmagoiMikataAge") :: number).ato).toBe(80)
		expect(seiko).toEqual({ Mikatagun = 80, Tekigun = 35 })
		-- 表に無い名前・ほかのステージからは引けない
		expect(Dankai.ryoOf(STAGE_ID, "Nai")).toBe(nil)
		expect(Dankai.ryoOf("Iga3", "KayakuKomenaoshi")).toBe(nil)
	end
)

test(
	"祭壇の灯（#405）: 兵器の表に灯 4 つ（雨乞いの祭壇の中心から東西南北へ 26。見た目は要石、働きは無い）。値の組で 45 秒守ると点り、壊されたら 60 秒後に出し直す。火薬の策を落とした組は 60 秒。祭壇の台の平らな所にあり、竹束・土塁に掛からない",
	function()
		local list = Heiki.listOf(STAGE_ID)
		local ichi = {}
		local saidan = mejirushi.kyoten.Saidan
		local takasa = Iga4Chikei.takasaOf(1)
		local katamuki = Iga4Chikei.katamukiOf(1)
		for _, heiki in list do
			table.insert(ichi, `{heiki.id} {heiki.name} {heiki.x - saidan.x},{heiki.z - saidan.z}`)
			expect(heiki.dan).toBe("Tomoshibi")
			expect(heiki.kyoten).toBe("Saidan")
			expect(heiki.mitame).toBe("Kanameishi")
			expect(heiki.hataraki).toEqual({})
			expect(heiki.kumi).toBe("Tomoshibi")
			expect(heiki.utsu).toBe(nil)
			expect(heiki.yagura).toBe(nil)
			-- 祭壇の拠点の範囲の中の、台の高さ（12）の平らな所。竹束・土塁から離れている
			expect(Iga4Chikei.kyotenNoNaka(heiki.x, heiki.z)).toBe("Saidan")
			expect((takasa(heiki.x, heiki.z))).toBe(12)
			expect(katamuki(heiki.x, heiki.z)).toBe(0)
			expect(Iga4Chikei.okimonoKyori(heiki.x, heiki.z) > Iga4Chikei.OKIMONO_YOYU).toBe(true)
			expect(Heiki.nameOf(heiki.id)).toBe(heiki.name)
		end
		expect(ichi).toEqual({
			"TomoshibiKita 北の灯 0,-26",
			"TomoshibiHigashi 東の灯 26,0",
			"TomoshibiMinami 南の灯 0,26",
			"TomoshibiNishi 西の灯 -26,0",
		})
		-- 灯どうしは、壊しに来る隊のダメージの届く距離（30）より離れている（1 隊が 2 つの灯を同時には壊さないのは、
		-- 配置の欄 heiki で決まる。ここは置き場所の重なりだけを見る）
		for i, a in list do
			for j, b in list do
				if i < j then
					expect(math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2) > 30).toBe(true)
				end
			end
		end
		-- 値の組: 灯は 45 秒・60 秒・耐久 400・士気の上下なし。火薬の策を落とした組は 60 秒。組の無い兵器は節の値のまま
		local tomoshibi = Heiki.paramsOf("Tomoshibi")
		expect({
			tomoshibi.MamoruByo,
			tomoshibi.DashiNaoshiByo,
			tomoshibi.MaxTaikyu,
			tomoshibi.ShikiMamotta,
			tomoshibi.ShikiKowasareta,
		}).toEqual({ 45, 60, 400, 0, 0 })
		expect(Heiki.paramsOf("TomoshibiNagai").MamoruByo).toBe(60)
		expect(Heiki.paramsOf("TomoshibiNagai").DashiNaoshiByo).toBe(60)
		expect(Heiki.paramsOf(nil)).toBe(Config.Heiki)
		expect(Heiki.paramsOf("Nai")).toBe(Config.Heiki)
		expect(Config.Heiki.MamoruByo).toBe(60)
		expect(Config.Heiki.MaxTaikyu).toBe(750)
		-- 組の行に無い値（間隔・ダメージ・危機の割合）は節の値
		expect(tomoshibi.DamagePerHei).toBe(Config.Heiki.DamagePerHei)
		expect(tomoshibi.KikiRate).toBe(Config.Heiki.KikiRate)
		expect(Heiki.kumiAruKa("Tomoshibi")).toBe(true)
		expect(Heiki.kumiAruKa("Nai")).toBe(false)
		-- 灯の進み: 番で出て（耐久 400・残り 45 秒）、45 秒守ると点る。壊されたら 60 秒後に出し直す
		local function nyuryoku(damage: number): Heiki.Nyuryoku
			return { ban = true, kyotenMikata = true, damage = damage }
		end
		local state = Heiki.new("TomoshibiKita")
		expect(Heiki.susumu(state, 1, nyuryoku(0), tomoshibi)).toEqual({ "Deta" })
		expect({ state.jotai, state.taikyu, state.nokori } :: { any }).toEqual({ "Mamoru", 400, 45 })
		expect(Heiki.susumu(state, 44, nyuryoku(0), tomoshibi)).toEqual({})
		expect(Heiki.susumu(state, 1, nyuryoku(0), tomoshibi)).toEqual({ "Hataraita" })
		local kowasu = Heiki.new("TomoshibiNishi")
		Heiki.susumu(kowasu, 1, nyuryoku(0), tomoshibi)
		expect(Heiki.susumu(kowasu, 1, nyuryoku(400), tomoshibi)).toEqual({ "Kowasareta" })
		expect(kowasu.nokori).toBe(60)
		expect(Heiki.susumu(kowasu, 59, nyuryoku(0), tomoshibi)).toEqual({})
		expect(Heiki.susumu(kowasu, 1, nyuryoku(0), tomoshibi)).toEqual({ "Deta" })
		expect(kowasu.nokori).toBe(45)
		-- 火薬の策を落とした組は、出た時の残りが 60 秒
		local nagai = Heiki.new("TomoshibiKita")
		Heiki.susumu(nagai, 1, nyuryoku(0), Heiki.paramsOf("TomoshibiNagai"))
		expect(nagai.nokori).toBe(60)
		-- 要石の形は、形の表と秒の行にある（伊賀3 の攻城兵器と同じ仕組みで出す）
		local mitame = OkimonoMitame.get("Kanameishi")
		assert(mitame, "要石の形が形の表に無い")
		expect(mitame.shurui).toBe("Kanameishi")
		for _, jotai in { "Mamoru", "Hataraita", "Kowasareta" } do
			local katachi = OkimonoMitame.katachiOf("Kanameishi", jotai)
			assert(katachi, `要石の {jotai} の形が無い`)
			expect(#katachi.buhin > 0).toBe(true)
		end
		expect(Config.OkimonoMitame.Kanameishi.KamaeShuki).toBe(3)
		expect(Config.OkimonoMitame.Kanameishi.IchidoByo).toBe(1.5)
		-- 灯は働きの無い（狙う先の無い）兵器の行。サーバーが置く時に引く値（HeikiService の onStarted・okosu）が、働きが空でも
		-- 引ける: 狙う先は空、模型の向きは 0、働いた時に働きを起こすまでの待ちは無い（門へ進んで打つ動きが無い）
		local function nashi(_id: string): OkimonoMitame.Ten?
			return nil
		end
		for _, heiki in list do
			local nerai = OkimonoMitame.neraiOf(heiki.mitame, heiki.hataraki, nashi, nashi)
			expect(nerai).toEqual({})
			expect(OkimonoMitame.neraiMukiOf(heiki.x, heiki.z, nerai)).toBe(0)
			expect(OkimonoMitame.monAkeruMachiOf(heiki.mitame, 0)).toBe(0)
		end
		-- 兵器の表の検査（Heiki.check）に、灯の行の誤りは無い（段・拠点・値の組）
		local kyotenIds: { [string]: boolean } = {}
		for _, kyoten in haichi.kyoten do
			kyotenIds[kyoten.id] = true
		end
		local danIds: { [string]: boolean } = {}
		for _, dan in teigi.dan do
			danIds[dan.id] = true
		end
		local mondai = {}
		for _, bun in
			Heiki.check(function(stageId)
				return if stageId == STAGE_ID then kyotenIds else {}
			end, function()
				return {}
			end, function(stageId)
				return if stageId == STAGE_ID then danIds else {}
			end)
		do
			if string.find(bun, STAGE_ID, 1, true) then
				table.insert(mondai, bun)
			end
		end
		expect(mondai).toEqual({})
	end
)

test(
	"祭壇の灯を壊しに来る隊（#405）: 影分身 2 隊・イチヤが呼ぶ鉄砲隊はいつも、伏せ鉄砲は物見を、尾根の鉄砲隊の別働は陽動を落とした時だけ、4 段が済んだ時に出る。出る場所は祭壇のそばの、拠点の台か道の上（区画の中・傾きは上限まで・竹束と土塁に掛からない）",
	function()
		local takasa = Iga4Chikei.takasaOf(1)
		local katamuki = Iga4Chikei.katamukiOf(1)
		local saidan = mejirushi.kyoten.Saidan
		local kazu = 0
		local taisho: { [string]: number } = {}
		for _, butai in haichi.butai do
			local kitai = TOMOSHIBI_TAI[butai.id]
			if not kitai then
				expect(butai.heiki).toBe(nil)
				-- 待つ部隊は、灯を壊しに来る隊のほかは罠の窮地の伏兵の頭の部隊（#407）と、9 段の裏切りの狐白の兵（#415）だけ
				expect(butai.machi).toBe(if KYUCHI_TAI[butai.id] or butai.id == "TekiKohakuUra" then true else nil)
				continue
			end
			kazu += 1
			expect({ butai.jonin, butai.heiki } :: { any }).toEqual({ kitai[1], kitai[2] })
			expect(butai.gun).toBe("Tekigun")
			expect(butai.hoshin).toBe("Koryaku")
			expect(butai.machi).toBe(true)
			expect(butai.saikiNashi).toBe(true)
			expect(butai.tobidogu).toEqual(if kitai[7] then { shurui = "Teppo" } else nil)
			expect(Heiki.get(STAGE_ID, butai.heiki :: string) ~= nil).toBe(true)
			taisho[butai.heiki :: string] = (taisho[butai.heiki :: string] or 0) + 1
			-- 将は名の無い雑賀の上忍（共通の型）。名前は 3 字まで。体は雑賀の下忍の型紙を借り、凪紗の影分身だけは凪紗の型紙（#408）
			local character = Characters.get(butai.jonin :: string) :: Characters.Character
			expect(Stages.karadaOf(STAGE_ID)[butai.jonin :: string]).toBe(
				if string.find(butai.jonin :: string, "^KariKage") then "Nagisa" else nil
			)
			expect(character.displayName).toBe(kitai[3])
			expect(character.clan).toBe("Saika")
			expect(character.kari).toBe(true)
			expect(utf8.len(character.displayName) :: number <= 3).toBe(true)
			expect(table.find(stage.npcs, butai.jonin :: string) ~= nil).toBe(true)
			expect(Kata.kojinOf(butai.jonin :: string)).toBe(nil)
			expect(JoninKarada.kariKaradaOf(butai.jonin :: string, "Tekigun")).toBe("GeninSaika")
			-- 配置の拠点は開始時に敵軍の拠点（部隊は自分の軍の拠点から始まる決まり）。出る場所は、その中心からのずれ
			local kyoten = mejirushi.kyoten[butai.kyoten]
			for _, item in haichi.kyoten do
				if item.id == butai.kyoten then
					expect(item.gun).toBe("Tekigun")
				end
			end
			local zure = butai.deruZure :: { x: number, z: number }
			local x, z = kyoten.x + zure.x, kyoten.z + zure.z
			expect({ x, z }).toEqual({ kitai[5], kitai[6] })
			-- 区画の中で、祭壇の中心から 150 以内。祭壇の台（範囲 + 8）の上か、道の真ん中から 12 以内。傾きは道の上限まで
			expect(kukakuNai(x, z)).toBe(true)
			local kyori = math.sqrt((x - saidan.x) ^ 2 + (z - saidan.z) ^ 2)
			expect(kyori <= 150).toBe(true)
			local dai = math.abs(x - saidan.x) <= saidan.sizeX / 2 + Iga4Chikei.DAI_YOYU
				and math.abs(z - saidan.z) <= saidan.sizeZ / 2 + Iga4Chikei.DAI_YOYU
			expect(`{butai.id} {dai or Iga4Chikei.michiKyori(x, z) <= Iga4Chikei.MICHI_HABA}`).toBe(`{butai.id} true`)
			expect(`{butai.id} {katamuki(x, z) <= Iga4Chikei.KATAMUKI_MAX + 1e-6}`).toBe(`{butai.id} true`)
			expect(Iga4Chikei.okimonoKyori(x, z) > Iga4Chikei.OKIMONO_YOYU).toBe(true)
			expect(Iga4Chikei.sawaKyori(x, z) > 20).toBe(true)
			if dai then
				expect((takasa(x, z))).toBe(12)
			end
			-- 灯の上には出ない（灯から 15 以上）
			for _, heiki in Heiki.listOf(STAGE_ID) do
				expect(math.sqrt((x - heiki.x) ^ 2 + (z - heiki.z) ^ 2) >= 15).toBe(true)
			end
			-- 伏せ鉄砲（#491）は雨乞いがばれて送られた隊: 祭壇の台の外の道の上で、ほかの隊の出る場所から 15 以上離れ、
			-- 南の灯より遠い（雑賀の側から歩いて来る）
			if butai.id == "TekiFuse" then
				expect(dai).toBe(false)
				expect(Iga4Chikei.michiKyori(x, z) <= Iga4Chikei.MICHI_HABA).toBe(true)
				for id, hoka in TOMOSHIBI_TAI do
					if id ~= "TekiFuse" then
						expect(`{id} {math.sqrt((x - hoka[5]) ^ 2 + (z - hoka[6]) ^ 2) >= 15}`).toBe(`{id} true`)
					end
				end
				local minami = Heiki.get(STAGE_ID, "TomoshibiMinami") :: Heiki.Teigi
				expect(math.sqrt((x - minami.x) ^ 2 + (z - minami.z) ^ 2) > 100).toBe(true)
				expect(z < saidan.z - saidan.sizeZ / 2 - Iga4Chikei.DAI_YOYU).toBe(true)
			end
		end
		expect(kazu).toBe(5)
		-- 北・東・南の灯に 1 隊ずつ、西の灯に 2 隊（イチヤが呼ぶ鉄砲隊と、尾根の鉄砲隊の別働）
		expect(taisho).toEqual({ TomoshibiKita = 1, TomoshibiHigashi = 1, TomoshibiMinami = 1, TomoshibiNishi = 2 })
		-- 出すのは 4 段（火薬の策）の効果。いつも出る 3 隊と、物見・陽動を落とした時だけ出る 2 隊
		local dasu: { [string]: string } = {}
		for _, dan in teigi.dan do
			for _, koka in dan.koka or {} do
				if koka.shurui == "Shutsugen" then
					for _, id in koka.butai or {} do
						local moshi = koka.moshi
						dasu[id] = `{dan.id}:{if moshi then `{moshi.dan}:{moshi.shippai}` else "itsumo"}`
					end
				end
			end
		end
		expect(dasu).toEqual({
			TekiKage1 = "Kayaku:itsumo",
			TekiKage2 = "Kayaku:itsumo",
			TekiYobi = "Kayaku:itsumo",
			TekiFuse = "Kayaku:Monomi:true",
			TekiBetsu = "Kayaku:Yodo:true",
			-- 9 段の裏切りで絵巻蔵に現れる狐白の兵（#415。8 段が済んだ時）
			TekiKohakuUra = "Chufuku:itsumo",
		})
		-- 灯は道の障壁の無いステージに置く（全体に効く欄と重ならない）。遮る物の目印も無い
		expect(stage.michiShoheki).toBe(nil)
		expect(mejirushi.saegiri).toBe(nil)
	end
)

test(
	"最後の祈りの狙撃（#405）: 孫市が岩爺を 3 回狙う（6・16・26 秒に狙い始め、9・19・29 秒に撃つ。30 秒の祈りの内で、間は 10 秒）。帯は祭壇の台の上に収まり、3 発とも通ると岩爺が倒れる",
	function()
		local list = Dankai.sogekiOf(STAGE_ID)
		expect(list).toEqual({
			{
				id = "MagoichiInori",
				dan = "Inori",
				ite = "KariMagoichi",
				mato = "KariGanziRen",
				shurui = "Ippatsu",
				shirase = "Tobidogu.Sogeki.Ukero",
			},
		})
		-- 狙い始めの知らせ（#478）。岩爺は味方の将なので、画面に出る
		expect(Moji.hiku("ja", list[1].shirase :: string)).toBe("射線に入って受けろ！")
		expect(Moji.hiku("en", list[1].shirase :: string)).toBe("Step into the line!")
		local matoGun = nil
		for _, butai in haichi.butai do
			if butai.jonin == list[1].mato then
				matoGun = butai.gun
			end
		end
		expect(matoGun).toBe("Mikatagun")
		expect(Dankai.sogekiOf("Iga3")).toEqual({})
		expect(Dankai.sogekiOf(nil)).toEqual({})
		-- 撃つのは敵軍の首領の孫市、狙うのは最後の祈りの段で耐える将（岩爺）
		expect(stage.shuryo.tekigun).toBe(list[1].ite)
		local inori = Dankai.danOf(STAGE_ID, list[1].dan) :: Dankai.Dan
		expect(inori.joken.jonin).toBe(list[1].mato)
		local shurui = Tobidogu.sogekiShuruiOf(list[1].shurui) :: Tobidogu.SogekiShurui
		expect(shurui.Kaisu).toBe(3)
		local byo = {}
		for n = 1, shurui.Kaisu do
			local nerau, utsu = Tobidogu.sogekiByoOf(shurui, n)
			table.insert(byo, `{nerau}>{utsu}`)
			-- どの発も、祈りの秒の内に撃つ
			expect(utsu < (inori.joken.byo :: number)).toBe(true)
		end
		expect(byo).toEqual({ "6>9", "16>19", "26>29" })
		-- 狙撃の間は 10 秒（ガードを割られた隙より長い）
		expect(shurui.Kankaku).toBe(10)
		expect(shurui.GuardWaru).toBe(true)
		-- 3 発とも通ると倒れ、1 発でも受ければ残る
		expect(shurui.MatoWariai * 3 >= 1).toBe(true)
		expect(shurui.MatoWariai * 2 < 1).toBe(true)
		-- 帯（岩爺が祭壇の中心にいる時）: 雑賀の本陣の向きへ 45。両端とも祭壇の台（範囲 + 8）の上で、高さは台の 12
		local saidan, honjin = mejirushi.kyoten.Saidan, mejirushi.kyoten.SaikaHonjin
		local sen = Tobidogu.sogekiSenOf(shurui, honjin.x, honjin.z, saidan.x, saidan.z) :: Tobidogu.Sen
		expect(math.sqrt((sen.x2 - sen.x1) ^ 2 + (sen.z2 - sen.z1) ^ 2)).toBeNear(45, 1e-6)
		expect(sen.z1 < sen.z2).toBe(true)
		local takasa = Iga4Chikei.takasaOf(1)
		for _, ten in { { sen.x1, sen.z1 }, { (sen.x1 + sen.x2) / 2, (sen.z1 + sen.z2) / 2 }, { sen.x2, sen.z2 } } do
			expect(math.abs(ten[1] - saidan.x) <= saidan.sizeX / 2 + Iga4Chikei.DAI_YOYU).toBe(true)
			expect(math.abs(ten[2] - saidan.z) <= saidan.sizeZ / 2 + Iga4Chikei.DAI_YOYU).toBe(true)
			expect((takasa(ten[1], ten[2]))).toBeNear(12, 1e-6)
		end
	end
)

-- 罠（#407）の窮地の行の地域の中心（区画の中心から）
local function kyuchiChushinOf(row: Dankai.Kyuchi): Kyuchi.Point
	local kyoten = mejirushi.kyoten[row.chiiki.kyoten]
	return { x = kyoten.x + row.chiiki.zure.x, z = kyoten.z + row.chiiki.zure.z }
end

local function kyuchiOf(id: string): Dankai.Kyuchi
	for _, row in Dankai.kyuchiOf(STAGE_ID) do
		if row.id == id then
			return row
		end
	end
	error(`窮地 {id} が無い`)
end

test(
	"罠の窮地（#407）: 2 段に伏せ鉄砲・西と東（鉄砲隊が餡音、咲耶か紫苑を囲む。重ねない）、3 段に久遠の伏兵 3 つ（アトザ・アウン・カルマを 1 人ずつ、3 人同時）。伏兵の頭の部隊は窮地が出す待つ部隊で、2 段と 3 段は済む時に残りの行を起こす",
	function()
		local rows = Dankai.kyuchiOf(STAGE_ID)
		local narabi = {}
		for _, row in rows do
			table.insert(narabi, {
				row.id,
				row.dan,
				row.fukuhei,
				table.concat(row.aite.kouho :: { string }, ","),
				row.tsuyosa,
				row.mitame,
				row.kasanenai == true,
			})
			expect(row.aite.kimekata).toBe("Saisho")
			expect(row.shiki).toBe("Futsu")
			-- 罠の主は書かない（久遠は尾根の砦の防衛のまま。尾根の門が閉じている間は倒しに行けない）
			expect(row.nushi).toBe(nil)
		end
		expect(narabi :: { any }).toEqual({
			{ "FuseTeppoNishi", "Monomi", "TekiFuseNishi", "KariAnne", "Osoi", "FuseTeppo", true },
			{ "FuseTeppoHigashi", "Monomi", "TekiFuseHigashi", "KariSakuyaRen,KariShion", "Osoi", "FuseTeppo", true },
			{ "KuonAtoza", "Yodo", "TekiKuonFuse1", "Atoza", "Hayai", "Fukuhei", false },
			{ "KuonAun", "Yodo", "TekiKuonFuse2", "Aun", "Naka", "Fukuhei", false },
			{ "KuonKarma", "Yodo", "TekiKuonFuse3", "Karma", "Osoi", "Fukuhei", false },
		} :: { any })
		-- 久遠は開始時から尾根の砦を守る（待つ部隊にしていない）
		expect({ butaiOf("TekiKuon").kyoten, butaiOf("TekiKuon").machi } :: { any }).toEqual(
			{ "OneToride", nil } :: { any }
		)
		-- 済む時に残りの行を起こすのは 2 段と 3 段だけ
		for _, dan in teigi.dan do
			expect({ dan.id, dan.kyuchiOkosu } :: { any }).toEqual(
				{ dan.id, if dan.id == "Monomi" or dan.id == "Yodo" then true else nil } :: { any }
			)
		end
		-- 伏兵の頭の部隊: 敵軍の待つ部隊で再起しない。担当の拠点は地域の拠点。伏せ鉄砲だけ鉄砲隊（#402 の飛び道具。屋根の印は無い）。
		-- 頭は名の無い雑賀の上忍（体は雑賀の下忍の型紙、型は共通の型）で、名前と頭文字は敵軍の将と重ならない
		local namae: { [string]: string } = {}
		local initial: { [string]: string } = {}
		for _, butai in haichi.butai do
			if butai.gun == "Tekigun" and butai.jonin and not KYUCHI_TAI[butai.id] then
				namae[(Characters.get(butai.jonin) :: Characters.Character).displayName] = butai.id
				initial[Characters.initialOf(butai.jonin)] = butai.id
			end
		end
		for _, row in rows do
			local butai = butaiOf(row.fukuhei)
			local kitai = KYUCHI_TAI[row.fukuhei]
			expect({ butai.jonin, butai.kyoten } :: { any }).toEqual({ kitai[1], kitai[2] })
			expect(butai.kyoten).toBe(row.chiiki.kyoten)
			expect({ butai.gun, butai.hoshin, butai.machi, butai.saikiNashi } :: { any }).toEqual(
				{ "Tekigun", "Boei", true, true } :: { any }
			)
			expect({ butai.deruZure, butai.heiki, butai.mochiba } :: { any }).toEqual({} :: { any })
			expect(butai.tobidogu).toEqual(if kitai[5] then { shurui = "Teppo" } else nil)
			expect(Haichi.heisuOf(STAGE_ID, butai.id)).toBe(kitai[4])
			local character = Characters.get(butai.jonin :: string) :: Characters.Character
			expect(character.displayName).toBe(kitai[3])
			expect({ character.clan, character.kari } :: { any }).toEqual({ "Saika", true } :: { any })
			expect(table.find(stage.npcs, character.id) ~= nil).toBe(true)
			expect(Kata.kojinOf(character.id)).toBe(nil)
			expect(JoninKarada.kariKaradaOf(character.id, "Tekigun")).toBe("GeninSaika")
			expect({ character.displayName, namae[character.displayName] } :: { any }).toEqual(
				{ character.displayName, nil } :: { any }
			)
			namae[character.displayName] = butai.id
			local moji = Characters.initialOf(character.id)
			expect({ moji, initial[moji] } :: { any }).toEqual({ moji, nil } :: { any })
			initial[moji] = butai.id
			expect(utf8.len(character.displayName) :: number <= 3).toBe(true)
		end
		-- 囲む相手は味方の攻略の将で、地域の拠点を戦線の並びに持つ（道の上を通る）
		for _, row in rows do
			for _, aiteId in row.aite.kouho :: { string } do
				local found = false
				for _, butai in haichi.butai do
					if butai.jonin == aiteId then
						found = true
						expect(butai.gun).toBe("Mikatagun")
						expect(table.find(butai.sensen :: { string }, row.chiiki.kyoten) ~= nil).toBe(true)
					end
				end
				expect({ row.id, aiteId, found } :: { any }).toEqual({ row.id, aiteId, true } :: { any })
			end
		end
	end
)

test(
	"罠の窮地の地域（#407）: 伏せ鉄砲は、関の陣から物見へ向かう道の後ろ半分と物見の拠点を覆い、関の陣・連合の本陣・祭壇に掛からず、西と東は重ならない。久遠の伏兵は、尾根口の拠点とその南の登り道を覆い、陽動の持ち場と本陣から西へ出た角に掛からない",
	function()
		local function naka(row: Dankai.Kyuchi, x: number, z: number): boolean
			return Kyuchi.chiikiNaka(kyuchiChushinOf(row), row.chiiki.size, x, z)
		end
		-- 地域の四隅は区画の中
		for _, row in Dankai.kyuchiOf(STAGE_ID) do
			local c = kyuchiChushinOf(row)
			for _, sx in { -1, 1 } do
				for _, sz in { -1, 1 } do
					expect(kukakuNai(c.x + sx * row.chiiki.size.x / 2, c.z + sz * row.chiiki.size.z / 2)).toBe(true)
				end
			end
		end
		local seki, honjin, saidan = mejirushi.kyoten.SekiJin, mejirushi.kyoten.RengoJin, mejirushi.kyoten.Saidan
		local fuse = { kyuchiOf("FuseTeppoNishi"), kyuchiOf("FuseTeppoHigashi") }
		for _, row in fuse do
			local kyoten = mejirushi.kyoten[row.chiiki.kyoten]
			-- 物見の拠点の中心と、関の陣からの道の真ん中
			expect(naka(row, kyoten.x, kyoten.z)).toBe(true)
			expect(naka(row, (seki.x + kyoten.x) / 2, (seki.z + kyoten.z) / 2)).toBe(true)
			-- 関の陣の範囲（1 段のうちに味方の将が待つ所）には掛からない
			local c = kyuchiChushinOf(row)
			expect(math.abs(c.x - seki.x) > (row.chiiki.size.x + seki.sizeX) / 2).toBe(true)
			expect(naka(row, honjin.x, honjin.z)).toBe(false)
			expect(naka(row, saidan.x, saidan.z)).toBe(false)
		end
		local a, b = kyuchiChushinOf(fuse[1]), kyuchiChushinOf(fuse[2])
		expect(math.abs(a.x - b.x) > (fuse[1].chiiki.size.x + fuse[2].chiiki.size.x) / 2).toBe(true)
		-- 久遠の伏兵の 3 行は同じ地域
		local kuon = { kyuchiOf("KuonAtoza"), kyuchiOf("KuonAun"), kyuchiOf("KuonKarma") }
		expect(kuon[2].chiiki).toEqual(kuon[1].chiiki)
		expect(kuon[3].chiiki).toEqual(kuon[1].chiiki)
		local guchi = mejirushi.kyoten.OneGuchi
		local row = kuon[1]
		expect(naka(row, guchi.x, guchi.z)).toBe(true)
		-- 連合の本陣から尾根口への道（経由点は本陣から西へ出た角）の、角から尾根口への登りの真ん中は中、角は外
		local kado: Haichi.Keiyuten? = nil
		for _, tsunagari in mejirushi.tsunagari do
			if tsunagari.kyotenA == "RengoJin" and tsunagari.kyotenB == "OneGuchi" then
				kado = tsunagari.keiyuten[1]
			end
		end
		local kadoTen = kado :: Haichi.Keiyuten
		expect(naka(row, (kadoTen.x + guchi.x) / 2, (kadoTen.z + guchi.z) / 2)).toBe(true)
		expect(naka(row, kadoTen.x, kadoTen.z)).toBe(false)
		expect(naka(row, honjin.x, honjin.z)).toBe(false)
		-- 陽動の 3 人の持ち場（2 段が済むまで待つ所）は外（3 段の番が来た時に、持ち場で囲まれない）
		for _, id in { "MikataAtoza", "MikataAun", "MikataKarma" } do
			local butai = butaiOf(id)
			local zure = butai.deruZure :: { x: number, z: number }
			expect(butai.mochiba).toBe(true)
			expect(naka(row, honjin.x + zure.x, honjin.z + zure.z)).toBe(false)
		end
		-- 伏せ鉄砲の地域とは重ならない
		for _, other in fuse do
			local c, d = kyuchiChushinOf(row), kyuchiChushinOf(other)
			expect(math.abs(c.x - d.x) > (row.chiiki.size.x + other.chiiki.size.x) / 2).toBe(true)
		end
	end
)

-- 味方の部隊 mikata と敵の部隊 teki が、みんな互いに組んで交戦する（データの計算。Kosen.senjoStep）。kakomi は窮地の行で、
-- 行ごとに、将の体力（囲まれた時 1000）が尽きるか、その行の伏兵が尽きるまで進める。行の ID → { 秒, 将が先に倒れたか }
local function kyuchiNagasu(
	mikata: { string },
	teki: { string },
	kakomi: { Dankai.Kyuchi }
): { [string]: { byo: number, utareta: boolean } }
	local p = Config.Kyuchi
	local sides: { [string]: Kosen.Side } = {}
	local kumi: { Kosen.Pair } = {}
	for _, id in mikata do
		sides[id] = {
			heisu = Haichi.heisuOf(STAGE_ID, id) :: number,
			shiki = Shiki.shokiOf(STAGE_ID, "Mikatagun"),
			strength = Config.Kosen.GunStrength.Mikatagun,
		}
	end
	for _, id in teki do
		sides[id] = {
			heisu = Haichi.heisuOf(STAGE_ID, id) :: number,
			shiki = Shiki.shokiOf(STAGE_ID, "Tekigun"),
			strength = Config.Kosen.GunStrength.Tekigun,
		}
		for _, m in mikata do
			table.insert(kumi, { a = m, b = id })
		end
	end
	local jotai: { [string]: { health: number, tame: number, hajime: number } } = {}
	for _, row in kakomi do
		jotai[row.id] = { health = 1000, tame = 0, hajime = sides[row.fukuhei].heisu }
	end
	local kekka: { [string]: { byo: number, utareta: boolean } } = {}
	local nokori = #kakomi
	local byo, dt = 0, p.Interval
	while nokori > 0 and byo < 600 do
		byo += dt
		for id, step in Kosen.senjoStep(sides, kumi, dt) do
			sides[id].heisu = step.heisu
			sides[id].fraction = step.fraction
		end
		for _, row in kakomi do
			if kekka[row.id] then
				continue
			end
			local j = jotai[row.id]
			local fukuhei = sides[row.fukuhei]
			if fukuhei.heisu <= 0 then
				kekka[row.id] = { byo = byo, utareta = false }
				nokori -= 1
				continue
			end
			local ryo, tame = Kyuchi.heriOf(j.tame, dt, 1000, fukuhei.heisu, j.hajime, p.Tsuyosa[row.tsuyosa])
			j.tame = tame
			j.health -= ryo
			if j.health <= 0 then
				kekka[row.id] = { byo = byo, utareta = true }
				nokori -= 1
			end
		end
	end
	return kekka
end

test(
	"罠の窮地の兵数（#407。伊賀3 と同じ見方）: 開始時の士気と兵数では、味方の部隊との交戦（データの計算）だけでは、将が倒れる前に伏兵は尽きない（囲まれた部隊だけでも、同じ筋の部隊と拠点の守備がそろっても。操作キャラが救いに行かなければ救えなかったになる）。倒れるまでは 55〜100 秒で、久遠の伏兵はアトザ・アウン・カルマの順に早い",
	function()
		local function mikataOf(aiteId: string): string
			for _, butai in haichi.butai do
				if butai.jonin == aiteId then
					return butai.id
				end
			end
			error(`{aiteId} の部隊が無い`)
		end
		local function miru(na: string, row: Dankai.Kyuchi, kekka: { byo: number, utareta: boolean })
			expect({ na, row.id, kekka.utareta } :: { any }).toEqual({ na, row.id, true } :: { any })
			expect({ na, row.id, kekka.byo >= 55 and kekka.byo <= 100 } :: { any }).toEqual(
				{ na, row.id, true } :: { any }
			)
		end
		-- 伏せ鉄砲: 囲まれた部隊だけ・同じ行の相手の部隊がそろって・物見の拠点の守備もいる、のどれでも（鉄砲の当たりは
		-- 入れていない。当たりが足されると、将はこれより早く倒れる）
		for _, id in { "FuseTeppoNishi", "FuseTeppoHigashi" } do
			local row = kyuchiOf(id)
			local zenin: { string } = {}
			for _, aiteId in row.aite.kouho :: { string } do
				table.insert(zenin, mikataOf(aiteId))
				miru(`hitori {aiteId}`, row, kyuchiNagasu({ mikataOf(aiteId) }, { row.fukuhei }, { row })[row.id])
			end
			local shubi: string? = nil
			for _, butai in haichi.butai do
				if butai.gun == "Tekigun" and butai.kyoten == row.chiiki.kyoten and not butai.jonin then
					shubi = butai.id
				end
			end
			miru("zenin", row, kyuchiNagasu(zenin, { row.fukuhei }, { row })[row.id])
			miru("kyoten", row, kyuchiNagasu(zenin, { row.fukuhei, shubi :: string }, { row })[row.id])
		end
		-- 久遠の伏兵: 1 人ずつ（囲まれた部隊とその伏兵だけ）でも、3 人が同時に囲まれて 3 隊と伏兵 3 隊がみんな組んでも
		local kuon = { kyuchiOf("KuonAtoza"), kyuchiOf("KuonAun"), kyuchiOf("KuonKarma") }
		local sannin, fukuhei = {}, {}
		local hitori: { number } = {}
		for index, row in kuon do
			local butaiId = mikataOf((row.aite.kouho :: { string })[1])
			table.insert(sannin, butaiId)
			table.insert(fukuhei, row.fukuhei)
			local kekka = kyuchiNagasu({ butaiId }, { row.fukuhei }, { row })[row.id]
			miru("hitori", row, kekka)
			hitori[index] = kekka.byo
		end
		local doji = kyuchiNagasu(sannin, fukuhei, kuon)
		for _, row in kuon do
			miru("doji", row, doji[row.id])
		end
		expect(doji.KuonAtoza.byo < doji.KuonAun.byo and doji.KuonAun.byo < doji.KuonKarma.byo).toBe(true)
		expect(hitori[1] < hitori[2] and hitori[2] < hitori[3]).toBe(true)
	end
)

test(
	"罠の窮地の流れ（#407）: 3 段の番に陽動の 3 人が地域へ入ると 3 人とも予兆 → 囲み、頭を倒せば救える。3 段が条件を満たして済む時は、残りの行をその場で起こす。2 段の伏せ鉄砲がまだ囲んでいる間は、同時の上限（3 人）で久遠の伏兵は 2 つまでになり、起こせなかった行は消える（共通の決まり）",
	function()
		local p = Config.Kyuchi
		local guchi = mejirushi.kyoten.OneGuchi
		local function sho(id: string, butai: string, x: number, z: number): Kyuchi.Sho
			return { id = id, butai = butai, x = x, z = z, health = 1000, heisu = 500 }
		end
		-- 地域の中心は拠点の目印から（ここでは区画の中心からの値をそのまま使う）
		local chushin: { [string]: Kyuchi.Point } = {}
		for _, row in Dankai.kyuchiOf(STAGE_ID) do
			chushin[row.id] = kyuchiChushinOf(row)
		end
		local function nyuryoku(
			now: number,
			dan: string,
			list: { Kyuchi.Sho },
			fukuhei: { [string]: Kyuchi.Fukuhei }?
		): Kyuchi.Nyuryoku
			return { now = now, dt = p.Interval, dan = dan, sho = list, chushin = chushin, fukuhei = fukuhei or {} }
		end
		local function jotaiOf(state: Kyuchi.State): { string }
			local list = {}
			for _, wana in state.list do
				table.insert(list, `{wana.teigi.id}:{wana.jotai}`)
			end
			return list
		end
		-- 登り道の上（尾根口の南 60）に 3 人
		local yodo = {
			sho("Atoza", "MikataAtoza", guchi.x, guchi.z + 60),
			sho("Aun", "MikataAun", guchi.x - 5, guchi.z + 70),
			sho("Karma", "MikataKarma", guchi.x + 5, guchi.z + 80),
		}
		-- 2 段の間は久遠の伏兵は起きない。3 段の番が来た見回りで 3 人とも予兆、YochoByo 秒後に囲む
		local state = Kyuchi.new(STAGE_ID) :: Kyuchi.State
		Kyuchi.susumeru(state, nyuryoku(0, "Monomi", yodo))
		expect(jotaiOf(state)).toEqual({
			"FuseTeppoNishi:Machi",
			"FuseTeppoHigashi:Machi",
			"KuonAtoza:Machi",
			"KuonAun:Machi",
			"KuonKarma:Machi",
		})
		Kyuchi.susumeru(state, nyuryoku(1, "Yodo", yodo))
		expect(jotaiOf(state)).toEqual({
			"FuseTeppoNishi:Kieta",
			"FuseTeppoHigashi:Kieta",
			"KuonAtoza:Yocho",
			"KuonAun:Yocho",
			"KuonKarma:Yocho",
		})
		local ikiteru = { kashira = true, heisu = 900 }
		Kyuchi.susumeru(state, nyuryoku(1 + p.YochoByo, "Yodo", yodo))
		Kyuchi.susumeru(
			state,
			nyuryoku(2 + p.YochoByo, "Yodo", yodo, { KuonAtoza = ikiteru, KuonAun = ikiteru, KuonKarma = ikiteru })
		)
		expect(#Kyuchi.kakomiListOf(state)).toBe(3)
		-- アトザの伏兵の頭を倒すと、アトザだけ救えた
		Kyuchi.susumeru(
			state,
			nyuryoku(
				10,
				"Yodo",
				yodo,
				{ KuonAtoza = { kashira = false, heisu = 800 }, KuonAun = ikiteru, KuonKarma = ikiteru }
			)
		)
		expect((Kyuchi.find(state, "KuonAtoza") :: Kyuchi.Wana).jotai).toBe("Tasuketa")
		expect((Kyuchi.find(state, "KuonAtoza") :: Kyuchi.Wana).riyu).toBe("Kashira")
		expect(#Kyuchi.kakomiListOf(state)).toBe(2)

		-- 3 段が条件を満たして済む時（3 人はまだ地域の外）: 残りの 3 行をその場で起こす
		local soto = {
			sho("Atoza", "MikataAtoza", guchi.x + 200, guchi.z + 230),
			sho("Aun", "MikataAun", guchi.x + 200, guchi.z + 240),
			sho("Karma", "MikataKarma", guchi.x + 200, guchi.z + 250),
		}
		local owari = Kyuchi.new(STAGE_ID) :: Kyuchi.State
		Kyuchi.susumeru(owari, nyuryoku(1, "Yodo", soto))
		expect(#Kyuchi.danOwariOkosu(owari, "Yodo", soto, 2) > 0).toBe(true)
		expect(jotaiOf(owari)).toEqual({
			"FuseTeppoNishi:Kieta",
			"FuseTeppoHigashi:Kieta",
			"KuonAtoza:Yocho",
			"KuonAun:Yocho",
			"KuonKarma:Yocho",
		})

		-- 2 段の伏せ鉄砲・西がまだ餡音を囲んでいる間に 3 段が済むと、同時の上限（DojiJogen 3）で久遠の伏兵は 2 つまで。
		-- 起こせなかった行は、次の見回り（4 段の番）で消える
		expect(p.DojiJogen).toBe(3)
		local anne = sho("KariAnne", "MikataAnne", mejirushi.kyoten.MonomiNishi.x, mejirushi.kyoten.MonomiNishi.z)
		local minna = { anne, soto[1], soto[2], soto[3] }
		local kasanaru = Kyuchi.new(STAGE_ID) :: Kyuchi.State
		Kyuchi.susumeru(kasanaru, nyuryoku(0, "Monomi", minna))
		Kyuchi.susumeru(kasanaru, nyuryoku(p.YochoByo, "Monomi", minna))
		local fuse = { FuseTeppoNishi = { kashira = true, heisu = 500 } }
		Kyuchi.susumeru(kasanaru, nyuryoku(p.YochoByo + 1, "Monomi", minna, fuse))
		expect((Kyuchi.find(kasanaru, "FuseTeppoNishi") :: Kyuchi.Wana).jotai).toBe("Kakomi")
		Kyuchi.danOwariOkosu(kasanaru, "Yodo", minna, 20)
		expect(jotaiOf(kasanaru)).toEqual({
			"FuseTeppoNishi:Kakomi",
			"FuseTeppoHigashi:Machi",
			"KuonAtoza:Yocho",
			"KuonAun:Yocho",
			"KuonKarma:Machi",
		})
		Kyuchi.susumeru(kasanaru, nyuryoku(21, "Kayaku", minna, fuse))
		expect((Kyuchi.find(kasanaru, "KuonKarma") :: Kyuchi.Wana).jotai).toBe("Kieta")
		expect((Kyuchi.find(kasanaru, "FuseTeppoNishi") :: Kyuchi.Wana).jotai).toBe("Kakomi")
	end
)

-- 罠の地域の行（#407）の、地域（配置の罠だけの地域）と置物の場所（区画の中心から）
local function wanaOf(id: string): (Wana.Teigi, Haichi.DaikakeiIchi, number, number)
	for _, row in (Wana.get(STAGE_ID) :: Wana.StageTeigi).list do
		if row.id == id then
			for _, chiiki in mejirushi.daikakeiChiiki do
				if chiiki.id == row.chiiki then
					return row, chiiki, chiiki.x + row.okimono.x, chiiki.z + row.okimono.z
				end
			end
		end
	end
	error(`罠 {id} か、その地域が無い`)
end

-- 罠の置物の場所の決まり（#407）: 地域の外、区画の中、拠点 kyotenId の台（範囲 + 余裕）の上で平ら、竹束・土塁・沢・祭壇の灯に
-- 掛からない
local function wanaOkimonoMiru(id: string, kyotenId: string)
	local row, chiiki, x, z = wanaOf(id)
	local kyoten = mejirushi.kyoten[kyotenId]
	expect({ id, Wana.sotoKa(row, chiiki.sizeX, chiiki.sizeZ) } :: { any }).toEqual({ id, true } :: { any })
	expect(kukakuNai(x, z)).toBe(true)
	local han = OkimonoMitame.hankeiOf(row.mitame)
	expect(han > 0).toBe(true)
	expect(math.abs(x - kyoten.x) + han <= kyoten.sizeX / 2 + Iga4Chikei.DAI_YOYU).toBe(true)
	expect(math.abs(z - kyoten.z) + han <= kyoten.sizeZ / 2 + Iga4Chikei.DAI_YOYU).toBe(true)
	local takasa = Iga4Chikei.takasaOf(1)
	expect((takasa(x, z))).toBe((takasa(kyoten.x, kyoten.z)))
	expect(Iga4Chikei.okimonoKyori(x, z) > Iga4Chikei.OKIMONO_YOYU + han).toBe(true)
	expect(Iga4Chikei.sawaKyori(x, z) > 20).toBe(true)
	for _, heiki in Heiki.listOf(STAGE_ID) do
		expect(math.sqrt((x - heiki.x) ^ 2 + (z - heiki.z) ^ 2) >= 15 + han).toBe(true)
	end
end

test(
	"罠の火薬樽（#407。4 段）: 罠の地域の行で、東の火薬蔵の耐久が 4 割を下回った時に発動し、予兆の後、蔵の中心の地域で爆ぜる（爆破罠の地域の形）。4 段から出て、掛け直さない。地域は罠だけの地域で、蔵の範囲の内。置物は火薬樽の山で、地域の外の蔵の台の上",
	function()
		local wana = Wana.get(STAGE_ID) :: Wana.StageTeigi
		local row, chiiki = wanaOf("KayakuTaru")
		expect({ row.name, row.hikei, row.chiiki, row.dan, row.mitame } :: { any }).toEqual({
			"火薬樽",
			"Bakuhawana",
			"KayakuHigashi",
			"Kayaku",
			"KayakuTaru",
		} :: { any })
		expect(row.hatsudo).toEqual({ kyoten = "KuraHigashi", wariai = 0.4 })
		-- ステージの掛け手は書かない（火薬樽は 1 回きり）
		expect(wana.kakete).toBe(nil)
		-- 出るのは 4 段（火薬の策）から。1〜3 段の間は置物も地域の枠も出ない
		local jun: { string } = {}
		for _, dan in teigi.dan do
			table.insert(jun, dan.id)
		end
		local deru = {}
		for _, danId in jun do
			table.insert(deru, Wana.deteiruOf(row, jun, danId))
		end
		-- 4 段から後は出たまま
		for index, item in deru do
			expect({ jun[index], item } :: { any }).toEqual({ jun[index], index >= 4 } :: { any })
		end
		-- 4 段の条件は火薬蔵 2 つの制圧で、発動の条件の拠点はその 1 つ（開始時は敵軍の拠点）
		local kayaku = Dankai.danOf(STAGE_ID, "Kayaku") :: Dankai.Dan
		expect(table.find(kayaku.joken.kyotenList :: { string }, "KuraHigashi") ~= nil).toBe(true)
		for _, kyoten in haichi.kyoten do
			if kyoten.id == "KuraHigashi" then
				expect(kyoten.gun).toBe("Tekigun")
			end
		end
		-- 越える耐久は、敵軍の拠点の耐久の上限の 4 割（0 より上で、上限より下）
		local jogen = Kyoten.maxTaikyu(Kyoten.new("KuraHigashi", false, "Tekigun", nil, STAGE_ID))
		expect(jogen > 0).toBe(true)
		expect(Wana.hatsudoKoeta(row.hatsudo :: any, jogen, jogen * 0.4 - 1, jogen)).toBe(true)
		expect(Wana.hatsudoKoeta(row.hatsudo :: any, jogen, jogen * 0.4, jogen)).toBe(false)
		-- 地域: 罠だけの地域で、東の火薬蔵の中心にあり、蔵の範囲の内（拠点の外へはみ出さない）
		local kura = mejirushi.kyoten.KuraHigashi
		expect({ chiiki.x, chiiki.z, chiiki.wanaDake } :: { any }).toEqual({ kura.x, kura.z, true } :: { any })
		expect(chiiki.sizeX < kura.sizeX and chiiki.sizeZ < kura.sizeZ).toBe(true)
		-- 予兆（2 秒）の間に、地域の中心から歩いて外へ出られる広さ（地域の半分の幅 ÷ 予兆の秒が、操作キャラの歩く速さより小さい）
		local aruku = (Stats.baseOf(Characters.DEFAULT_ID) :: Stats.Values).WalkSpeed
		expect(chiiki.sizeX / 2 / Config.Wana.YochoByo < aruku).toBe(true)
		expect(chiiki.sizeZ / 2 / Config.Wana.YochoByo < aruku).toBe(true)
		-- 置物: 攻める側（南の東の麓）から来て、地域へ入る前に寄れる
		local _, _, _, oz = wanaOf("KayakuTaru")
		expect(oz > chiiki.z + chiiki.sizeZ / 2).toBe(true)
		wanaOkimonoMiru("KayakuTaru", "KuraHigashi")
		-- 秘計の大火計の的にならない（伊賀4 に大火計の使える場所は無いまま）
		expect((Haichi.hikeiBashoOf(STAGE_ID) :: any).daikakeiChiiki).toBe(0)
	end
)

test(
	"罠の呪いの釘（#407。4 段）: 罠の地域の行で、西の火薬蔵の中心の地域へ外から入ると、予兆の後、中にいる味方の足が鈍る（呪いの行 Kugi。歩く速さだけ半分・12 秒）。掛け手は西の火薬蔵を守る瀬織で、倒すと消える。4 段から出る。地域は罠だけの地域で、蔵の範囲の内。置物は藁人形の杭で、地域の外の蔵の台の上",
	function()
		local wana = Wana.get(STAGE_ID) :: Wana.StageTeigi
		local row, chiiki = wanaOf("NoroiKugi")
		expect({ row.name, row.hikei, row.noroi, row.chiiki, row.dan, row.mitame } :: { any }).toEqual({
			"呪いの釘",
			nil,
			"Kugi",
			"KugiNishi",
			"Kayaku",
			"NoroiKugi",
		} :: { any })
		-- 発動は地域へ入った時（発動の条件の欄は無い）
		expect(row.hatsudo).toBe(nil)
		-- 掛け手は瀬織（西の火薬蔵の防衛の将。開始時からいる）で、倒すと消える。火薬樽には掛け手が無い（1 回きり）
		expect({ row.kakete, row.kaketeKieru } :: { any }).toEqual({ "KariSeori", true } :: { any })
		expect(Wana.kaketeOf(wana, row)).toBe("KariSeori")
		expect({ butaiOf("TekiSeori").jonin, butaiOf("TekiSeori").kyoten } :: { any }).toEqual(
			{ "KariSeori", "KuraNishi" } :: { any }
		)
		local taru = wanaOf("KayakuTaru")
		expect(Wana.kaketeOf(wana, taru)).toBe(nil)
		expect(taru.kaketeKieru).toBe(nil)
		-- 罠の行は 3 つ（火薬樽・呪いの釘・尾根の落石 #406）で、地域は別
		local ids = {}
		for _, item in wana.list do
			table.insert(ids, `{item.id}:{item.chiiki}`)
		end
		expect(ids).toEqual({ "KayakuTaru:KayakuHigashi", "NoroiKugi:KugiNishi", "Rakuseki:RakusekiOne" })
		-- 出るのは 4 段（火薬の策）から
		local jun: { string } = {}
		for _, dan in teigi.dan do
			table.insert(jun, dan.id)
		end
		local deru = {}
		for _, danId in jun do
			table.insert(deru, Wana.deteiruOf(row, jun, danId))
		end
		-- 4 段から後は出たまま
		for index, item in deru do
			expect({ jun[index], item } :: { any }).toEqual({ jun[index], index >= 4 } :: { any })
		end
		-- 呪いの行: 歩く速さだけ半分。掛け手の一言は台詞の表にある
		local kugi = Wana.noroiOf(row.noroi) :: Config.WanaNoroi
		local moto = Stats.baseOf(Characters.DEFAULT_ID) :: Stats.Values
		local kakatta = Stats.compute(moto, Wana.noroiHoseiOf(kugi))
		expect(kakatta.WalkSpeed).toBe(moto.WalkSpeed * 0.5)
		expect({ kakatta.Attack, kakatta.Defense, kakatta.MaxHealth, kakatta.AttackSpeed } :: { any }).toEqual(
			{ moto.Attack, moto.Defense, moto.MaxHealth, moto.AttackSpeed } :: { any }
		)
		expect(Serifu.textOf(kugi.Serifu :: string) ~= nil).toBe(true)
		-- 掛け直しの間（ModoruByo）より短い（打ち直されるまでに、足は戻る）
		expect(kugi.Byo < Config.Wana.ModoruByo).toBe(true)
		-- 地域: 罠だけの地域で、西の火薬蔵の中心にあり、蔵の範囲の内。予兆の間に、中心から歩いて外へ出られる広さ
		local kura = mejirushi.kyoten.KuraNishi
		expect({ chiiki.x, chiiki.z, chiiki.wanaDake } :: { any }).toEqual({ kura.x, kura.z, true } :: { any })
		expect(chiiki.sizeX < kura.sizeX and chiiki.sizeZ < kura.sizeZ).toBe(true)
		expect(chiiki.sizeX / 2 / Config.Wana.YochoByo < moto.WalkSpeed).toBe(true)
		expect(chiiki.sizeZ / 2 / Config.Wana.YochoByo < moto.WalkSpeed).toBe(true)
		-- 置物: 攻める側（南の尾根の鉄砲陣）から来て、地域へ入る前に寄れる
		local _, _, _, oz = wanaOf("NoroiKugi")
		expect(oz > chiiki.z + chiiki.sizeZ / 2).toBe(true)
		wanaOkimonoMiru("NoroiKugi", "KuraNishi")
		-- 秘計の大火計の的にならない（伊賀4 に大火計の使える場所は無いまま）
		expect((Haichi.hikeiBashoOf(STAGE_ID) :: any).daikakeiChiiki).toBe(0)
		-- 伊賀4 の罠の行に誤りが無い（効果は秘計か呪いの 1 つ・掛け手は配置の将）
		expect(Wana.kensa(wana, function(id: string): boolean
			return mejirushi.kyoten[id] ~= nil
		end, function(id: string): boolean
			for _, butai in haichi.butai do
				if butai.jonin == id then
					return true
				end
			end
			return false
		end)).toEqual({})
	end
)

test(
	"罠の尾根の落石（#406。7 段）: 罠の地域の行で、尾根の砦の南の半分へ外から入ると、予兆の後、地域に岩が落ちる（秘計の落石の地域の形）。7 段の山攻めから出る。地域は罠だけの地域で、砦の範囲の内。置物は岩の山で、地域の外の砦の台の上（北の高い側）",
	function()
		local row, chiiki = wanaOf("Rakuseki")
		expect({ row.name, row.hikei, row.chiiki, row.dan, row.mitame } :: { any }).toEqual({
			"落石",
			"Rakuseki",
			"RakusekiOne",
			"Yamazeme",
			"Rakuseki",
		} :: { any })
		expect(row.hatsudo).toBe(nil)
		expect(row.noroi).toBe(nil)
		expect(row.kakete).toBe(nil)
		-- 出るのは 7 段（山攻め）から
		local jun: { string } = {}
		for _, dan in teigi.dan do
			table.insert(jun, dan.id)
		end
		local yamazeme = table.find(jun, "Yamazeme") :: number
		for index, danId in jun do
			expect({ danId, Wana.deteiruOf(row, jun, danId) } :: { any }).toEqual(
				{ danId, index >= yamazeme } :: { any }
			)
		end
		-- 7 段の条件に尾根の砦がある（落石は砦を攻める間に落ちる）
		local dan = Dankai.danOf(STAGE_ID, "Yamazeme") :: Dankai.Dan
		expect(table.find(dan.joken.kyotenList :: { string }, "OneToride") ~= nil).toBe(true)
		-- 地域: 罠だけの地域で、尾根の砦の範囲の内の南の半分（尾根の門の側）
		local toride = mejirushi.kyoten.OneToride
		expect(chiiki.wanaDake).toBe(true)
		expect(math.abs(chiiki.x - toride.x) + chiiki.sizeX / 2 <= toride.sizeX / 2).toBe(true)
		expect(math.abs(chiiki.z - toride.z) + chiiki.sizeZ / 2 <= toride.sizeZ / 2).toBe(true)
		expect(chiiki.z > toride.z).toBe(true)
		-- 予兆（2 秒）の間に、地域の中心から歩いて外へ出られる広さ
		local aruku = (Stats.baseOf(Characters.DEFAULT_ID) :: Stats.Values).WalkSpeed
		expect(chiiki.sizeX / 2 / Config.Wana.YochoByo < aruku).toBe(true)
		expect(chiiki.sizeZ / 2 / Config.Wana.YochoByo < aruku).toBe(true)
		-- 置物: 地域の北（砦の奥）
		local _, _, _, oz = wanaOf("Rakuseki")
		expect(oz < chiiki.z - chiiki.sizeZ / 2).toBe(true)
		wanaOkimonoMiru("Rakuseki", "OneToride")
		-- 秘計の大火計の的にならない
		expect((Haichi.hikeiBashoOf(STAGE_ID) :: any).daikakeiChiiki).toBe(0)
	end
)

test(
	"イチヤの伝令（#406。段2〜6）: 中の柵と本山の鉄砲櫓が互いへの援軍の門で、2 段の番から、イチヤが生きている間だけ守備に兵が足される。イチヤは中の柵の防衛で、6 段で中の柵を落とすと 2 つとも止まる",
	function()
		local list = EngunMon.listOf(haichi)
		expect(list).toEqual({
			{ mon = "SakuNaka", gun = "Tekigun", dan = "Monomi", saki = "Yagura", jonin = "KariIchiya" },
			{ mon = "Yagura", gun = "Tekigun", dan = "Monomi", saki = "SakuNaka", jonin = "KariIchiya" },
		})
		expect(butaiOf("TekiIchiya").jonin).toBe("KariIchiya")
		expect(butaiOf("TekiIchiya").kyoten).toBe("SakuNaka")
		-- 6 段の条件に中の柵がある（落とすと、中の柵の門は閉じ、鉄砲櫓の門の送り先は相手の軍のもの）
		local uchu = Dankai.danOf(STAGE_ID, "Uchu") :: Dankai.Dan
		expect(table.find(uchu.joken.kyotenList :: { string }, "SakuNaka") ~= nil).toBe(true)
		local function yosu(monGun: string, sakiGun: string, iru: boolean): EngunMon.Yosu
			return { hajimatta = true, joninIru = iru, monGun = monGun, sakiGun = sakiGun, heisu = 45, moto = 45 }
		end
		expect(EngunMon.handanOf(list[1], yosu("Tekigun", "Tekigun", true))).toBe("Dasu")
		expect(EngunMon.handanOf(list[1], yosu("Tekigun", "Tekigun", false))).toBe("Inai")
		expect(EngunMon.handanOf(list[1], yosu("Mikatagun", "Tekigun", true))).toBe("Tojita")
		expect(EngunMon.handanOf(list[2], yosu("Tekigun", "Mikatagun", true))).toBe("SakiNashi")
		-- 1 段（着陣）の間は始まらず、2 段から
		local jun: { string } = {}
		for _, dan in teigi.dan do
			table.insert(jun, dan.id)
		end
		expect(EngunMon.hajimattaKa(jun, "Chakujin", "Monomi")).toBe(false)
		expect(EngunMon.hajimattaKa(jun, "Monomi", "Monomi")).toBe(true)
		expect(EngunMon.check(haichi, jun)).toEqual({})
	end
)

test(
	"弁天の祝詞（#406。段1〜8）: 祝詞の陣の弁天が生きている間、雑賀の士気が 40 秒ごとに +2、65 まで上がる（仮の値。策を全部落とした +35 を足しても 100 に削られない）。倒すのは 8 段の最初の段で、倒すと込め直しが延びる",
	function()
		local list = Dankai.shikiJoninOf(STAGE_ID)
		expect(list).toEqual({
			{
				jonin = "KariBenten",
				gun = "Tekigun",
				ryo = "NoritoShiki",
				kankaku = "NoritoKankaku",
				jogen = "NoritoJogen",
				-- 上げる時に弁天が祝詞の型を出す（#410）
				kata = "BentenNorito",
			},
		})
		expect(butaiOf("TekiBenten").jonin).toBe("KariBenten")
		expect(butaiOf("TekiBenten").gun).toBe("Tekigun")
		expect(Dankai.ryoOf(STAGE_ID, "NoritoShiki")).toBe(2)
		expect(Dankai.ryoOf(STAGE_ID, "NoritoKankaku")).toBe(40)
		expect(Dankai.ryoOf(STAGE_ID, "NoritoJogen")).toBe(65)
		-- 開始時の 60 から上げ、上限の 65 で止まる。上限は士気の最大（100）より下で、雨乞い失敗の 100 を下げない
		local shoki = Config.Shiki.StageInitial.Iga4.Tekigun
		expect(Dankai.shikiJoninRyoOf(STAGE_ID, list[1], shoki)).toBe(2)
		expect(Dankai.shikiJoninRyoOf(STAGE_ID, list[1], 64)).toBe(1)
		expect(Dankai.shikiJoninRyoOf(STAGE_ID, list[1], 65)).toBe(0)
		expect(Dankai.shikiJoninRyoOf(STAGE_ID, list[1], 100)).toBe(0)
		-- 上限に策を全部落とした分（物見 +10・陽動 +15・火薬 +10）を足しても、士気の最大 100 を越えない（#405 の PM判断
		-- 2026-12-08 09:10 の「削られない」を崩さない）
		local shippaiAge = 0
		for _, name in { "MonomiShippaiShiki", "YodoShippaiShiki", "KayakuShippaiShiki" } do
			shippaiAge += Dankai.ryoOf(STAGE_ID, name) :: number
		end
		expect(65 + shippaiAge <= 100).toBe(true)
		-- 弁天の段は JoninGekiha（倒した時に段の効果で込め直しが延びる）
		expect((Dankai.danOf(STAGE_ID, "Benten") :: Dankai.Dan).joken.jonin).toBe("KariBenten")
	end
)

test(
	"狐白の陣が動かない（#406。段1〜8）: 狐白は狐白の陣の防衛で攻めて来ず、倒せない強敵として表の最後の段が済むまで無敵（秒では去らない）。近づくと「まだその時ではない」（何度でも出る遭遇の行）",
	function()
		local list = Dankai.kyotekiOf(STAGE_ID)
		-- 強敵の行は 3 つ（狐白の陣の狐白と、#415 の絵巻蔵の狐白・孫市。後の 2 つは Iga4Ato.spec.luau）
		expect(#list).toBe(3)
		local kohaku = list[#list]
		expect(kohaku.jonin).toBe("KariKohakuSai")
		expect(kohaku.ashidome).toBe(nil)
		expect(kohaku.deru).toBe(nil)
		-- 倒せるのは 8 段（Chufuku）が済んだ後（その時に陣を離れて消え、9 段の裏切りで絵巻蔵に別の出会いの狐白が現れる。
		-- #415）。秒では去らない
		expect(kohaku.taoseruDan).toBe("Chufuku")
		expect(Kyoteki.byoDeSaruKa(kohaku)).toBe(false)
		-- 開始からいるので、出た時の士気の下げと「強敵 現る」は出さない。強敵の気配（オーラ）は残す（#406 の PM判断
		-- 2026-12-09 13:09 の ask①・ask②）
		expect(kohaku.shizukaniDeru).toBe(true)
		expect(Kyoteki.arawareWoShiraseruKa(kohaku)).toBe(false)
		expect(Kyoteki.mitameOf(kohaku)).toEqual({ aura = "Kyoteki" })
		local jun: { string } = {}
		for _, dan in teigi.dan do
			table.insert(jun, dan.id)
		end
		expect(Kyoteki.kensa(list, jun)).toEqual({})
		local sunda: Kyoteki.Sunda = {}
		for index = 1, (table.find(jun, "Chufuku") :: number) - 1 do
			sunda[jun[index]] = true
			expect(Kyoteki.taosenaiKa(kohaku, sunda)).toBe(true)
		end
		-- 攻めて来ない: 狐白の陣の防衛の部隊（持ち場で待つ部隊でも、攻略の部隊でもない）
		local butai = butaiOf("TekiKohaku")
		expect({ butai.jonin, butai.hoshin, butai.kyoten, butai.mochiba } :: { any }).toEqual({
			"KariKohakuSai",
			"Boei",
			"KohakuJin",
			nil,
		} :: { any })
		-- 狐白の陣は、どの段の制圧の対象でもない
		for _, dan in teigi.dan do
			expect(table.find(dan.joken.kyotenList or {}, "KohakuJin")).toBe(nil)
		end
		-- 近づいた時の一言（何度でも出る遭遇の行）
		local gyo = nil
		for _, entry in SenkyoSerifu.entriesOf(STAGE_ID) do
			if entry.id == "Iga4KohakuSoguu" then
				gyo = entry
			end
		end
		assert(gyo, "狐白の遭遇の行が無い")
		expect({ gyo.kikkake, gyo.jonin, gyo.speaker, gyo.kurikaeshi } :: { any }).toEqual({
			"Soguu",
			"KariKohakuSai",
			"KariKohakuSai",
			true,
		} :: { any })
		expect(Serifu.textOf("Iga4KohakuSoguu")).toBe("…まだその時ではない。")
		expect(Serifu.textOf("Iga4KohakuTaoseru") ~= nil).toBe(true)
	end
)

test(
	"段5 の最後の祈りで、孫市の段の表の狙撃と狙撃の型の帯は重ならない（#409。同じ将の狙撃の帯は同時に 1 本まで）。段の 3 発は 9・19・29 秒のまま",
	function()
		local inori, ban = danGyoOf("Inori")
		-- 段の番号は着陣を 0 から数える（5 段目）
		expect(ban - 1).toBe(5)
		local byo = (inori.joken :: any).byo :: number
		expect(byo).toBe(30)
		local gyo: Dankai.Sogeki? = nil
		for _, item in Dankai.sogekiOf(STAGE_ID) do
			if item.dan == "Inori" then
				expect(gyo).toBe(nil)
				gyo = item
			end
		end
		local row = gyo :: Dankai.Sogeki
		expect(row.ite).toBe("KariMagoichi")
		local shurui = Tobidogu.sogekiShuruiOf(row.shurui) :: Tobidogu.SogekiShurui
		local kata = (Kata.kojinOf(row.ite) :: { [string]: Config.KataDef }).MagoichiSogeki
		local kataByo = kata.YobiDosa
		-- 0.1 秒ごとに進める。型は待ち（Machi）が明けていれば毎コマ選ぼうとする（相手がいつも遠い、いちばん重なりやすい場合）。
		-- 段の番の始めには型の待ちが明けているとする
		local sunda, danMade = 0, nil :: number?
		local kataMade, kataMachi = nil :: number?, 0
		local danUtta, kataUtta, yuzutta, saidai = {}, {}, 0, 0
		local eraberu: { string } = {}
		local mae: boolean? = nil
		for k = 0, byo * 10 do
			local t = k / 10
			if kataMade and t >= kataMade then
				table.insert(kataUtta, t)
				kataMade = nil
			end
			if danMade and t >= danMade then
				table.insert(danUtta, t)
				danMade = nil
			elseif not danMade and Tobidogu.sogekiHajimeruKa(shurui, t, sunda) then
				sunda += 1
				danMade = t + shurui.Nerai
				-- 行が狙い始めた時に型が狙っていたら、型を捨てる（TobidoguService。ここでは起きない）
				if kataMade then
					yuzutta += 1
					kataMade = nil
				end
			end
			-- 型を選べるか（TobidoguService.kataSogekiEraberuKa と同じ決まり）
			local kakaru = Tobidogu.sogekiKakaruKa(shurui, t, sunda, danMade ~= nil, kataByo)
			if kakaru ~= mae then
				table.insert(eraberu, `{t}:{if kakaru then "x" else "o"}`)
				mae = kakaru
			end
			if not kataMade and t >= kataMachi and not kakaru then
				kataMade = t + kataByo
				kataMachi = t + (kata.Machi :: number)
			end
			saidai = math.max(saidai, (if danMade then 1 else 0) + (if kataMade then 1 else 0))
		end
		-- 帯は同時に 1 本まで。段の行が型の狙いを捨てることも無い
		expect(saidai).toBe(1)
		expect(yuzutta).toBe(0)
		-- 段の 3 発は表どおり（6・16・26 秒に狙い始めて 3 秒後）
		expect(danUtta).toEqual({ 9, 19, 29 })
		-- 型は 0 秒に狙って 3 秒に撃ち、待ち 15 秒の後は 19 秒（段の 2 発目の後）に狙って 22 秒に撃つ
		expect(kataUtta).toEqual({ 3, 22 })
		-- 型を選べる間（o）と選べない間（x）の変わり目: 0〜3・9〜13・19〜23・29〜30 秒だけ選べる
		expect(eraberu).toEqual({ "0:o", "3.1:x", "9:o", "13.1:x", "19:o", "23.1:x", "29:o" })
		-- 抽選は TobidoguService の口を通して、選べない間は狙撃の型を除く
		local fs = require("@lune/fs")
		local server = fs.readFile("src/server/Services/JoninKotaiService.luau")
		expect(string.find(server, ".kataSogekiEraberuKa(kotai.id, sogekiByo)", 1, true) ~= nil).toBe(true)
		expect(string.find(server, "if sogekiFuka then Kata.sogekiNashi(list) else list", 1, true) ~= nil).toBe(true)
	end
)

test(
	"弁天の祝詞（#410）の見た目は、鉄砲隊の体の頭の上へ金の光の粒が昇る形で、地面に範囲を描かない（攻撃の予兆と見分ける）。描き手は共通の口 Vfx.noboruHikari",
	function()
		local fs = require("@lune/fs")
		local norito = (Kata.kojinOf("KariBenten") :: { [string]: Config.KataDef }).BentenNorito
		-- 輪の半径の欄は無い（色と届く広さだけ）
		expect(norito.Norito).toEqual({ Hankei = 60, Iro = { 255, 205, 110 } })
		local def = Config.Kata.NoboruHikari
		-- 粒は頭の上から出て、上へ昇り、出した秒の後に消える
		expect(def.Takasa > 2.5).toBe(true)
		expect(def.Rate > 0 and def.KaradaMax > 0).toBe(true)
		expect(def.Jumyo[1] > 0 and def.Jumyo[1] <= def.Jumyo[2]).toBe(true)
		expect(def.Hayasa[1] > 0 and def.Hayasa[1] <= def.Hayasa[2]).toBe(true)
		local function honbun(path: string, hajimari: string): string
			local text = fs.readFile(path)
			local hajime = string.find(text, hajimari, 1, true) :: number
			local owari = string.find(text, "\nend\n", hajime, true) :: number
			return string.sub(text, hajime, owari)
		end
		local hagemasu = honbun("src/server/Services/TobidoguService.luau", "function TobidoguService.hagemasu(")
		expect(string.find(hagemasu, "Vfx.noboruHikari(", 1, true) ~= nil).toBe(true)
		expect(string.find(hagemasu, "Vfx.area", 1, true)).toBe(nil)
		-- 描き手は出ている体に付け（台の部品を置かない）、端末へ写る Rate・Enabled で出して止める（作った直後の Emit は写らない）
		local kakite = honbun("src/server/Combat/Vfx.luau", "function Vfx.noboruHikari(")
		expect(string.find(kakite, "attachment.Parent = root", 1, true) ~= nil).toBe(true)
		expect(string.find(kakite, "emitter.Enabled = false", 1, true) ~= nil).toBe(true)
		expect(string.find(kakite, ":Emit(", 1, true)).toBe(nil)
		expect(string.find(kakite, 'Instance.new("Part")', 1, true)).toBe(nil)
		expect(string.find(kakite, "Enum.NormalId.Top", 1, true) ~= nil).toBe(true)
	end
)
