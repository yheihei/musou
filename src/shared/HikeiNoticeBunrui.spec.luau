--!strict
local Config = require("./Config")
local Hikei = require("./Hikei")
local HikeiNotice = require("./HikeiNotice")
local HikeiNoticeBunrui = require("./HikeiNoticeBunrui")
local HikeiNoticeHoji = require("./HikeiNoticeHoji")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local YORYO = Config.TouchControls.HikeiNoticeHoryuMax
local MAX = Config.TouchControls.HikeiNoticeHojiMax

local function bunrui(kind: string, hikei: string?, dare: string?, eikyo: string?): HikeiNoticeHoji.Bunrui
	return HikeiNoticeBunrui.bunruiOf({ kind = kind, hikei = hikei, dare = dare, eikyo = eikyo })
end

test(
	"表は選べる秘計をぜんぶ持ち、どの行も判定の仕方と使えるデータを書いている",
	function()
		local kazu = 0
		for _, id in Hikei.selectable() do
			local gyo = HikeiNoticeBunrui.HYO[id]
			expect(gyo ~= nil).toBe(true)
			expect(gyo.aru ~= "").toBe(true)
			-- 決められない行は、足りないデータを書いている
			if gyo.teki == "Kakushi" or gyo.teki == "Kijun" then
				expect(gyo.nai ~= "").toBe(true)
			end
			kazu += 1
		end
		expect(kazu).toBe(8)
		-- 初期の表（PM判断 2026-11-14 19:54）の危険の候補は、秘計の名前だけで危険にしない
		for _, id in { "Rakuseki", "Daikakei", "Bakuhawana", "Fukuhei" } do
			expect(HikeiNoticeBunrui.HYO[id].teki ~= "Nashi").toBe(true)
			expect(bunrui("Hatsudo", id, "Teki", nil).riyu).toBe("Mikakutei")
		end
	end
)

test(
	"本人の発動・失敗・打ち消し・期限切れは、本人の操作の結果（重要。種類の表より先）",
	function()
		for _, kind in { "Hatsudo", "Shippai", "Uchikeshi", "Kigengire" } do
			local b = bunrui(kind, "Kishinka", "Honnin", nil)
			expect(b.riyu).toBe("Sousa")
			expect(b.juyo).toBe(true)
			expect(b.yusen < 0).toBe(true)
		end
		-- 秘計の無い失敗（持ち込んでいない番号）も同じ
		expect(bunrui("Shippai", nil, "Honnin", nil).riyu).toBe("Sousa")
	end
)

test(
	"敵の発動: 効果を受けたプレイヤーをサーバーが知らせる秘計（大火計・大喝）は、本人が受けたら「受けた結果」（即時の危険の予告ではない）、受けていなければ種類の表のまま（低い）。知らせが無ければ未確定",
	function()
		-- 大喝は動揺が続くので今も対応が要る（先頭）。大火計は受けた瞬間に終わるので緊急として扱わず、未確定より後ろ
		-- （種類の表よりは先）
		local daikatsu = bunrui("Hatsudo", "Daikatsu", "Teki", "Jibun")
		local daikakei = bunrui("Hatsudo", "Daikakei", "Teki", "Jibun")
		local sousa = bunrui("Hatsudo", "Kishinka", "Honnin", nil)
		expect(daikatsu.riyu).toBe("UketaIma")
		expect(daikakei.riyu).toBe("UketaSumi")
		expect(daikatsu.yusen < sousa.yusen).toBe(true)
		expect(sousa.yusen < daikakei.yusen).toBe(true)
		expect(bunrui("Hatsudo", "Fukuhei", "Teki", nil).yusen < daikakei.yusen).toBe(true)
		expect(daikakei.yusen < HikeiNoticeHoji.yusenOf("Shiranai")).toBe(true)
		expect(daikakei.yusen < HikeiNoticeHoji.yusenOf("Shippai")).toBe(true)
		expect(HikeiNoticeBunrui.HYO.Daikatsu.uketa).toBe("Tsuzuku")
		expect(HikeiNoticeBunrui.HYO.Daikakei.uketa).toBe("Owari")
		for _, id in { "Daikakei", "Daikatsu" } do
			local jibun = bunrui("Hatsudo", id, "Teki", "Jibun")
			expect(jibun.riyu ~= "Kiken").toBe(true)
			expect(jibun.juyo).toBe(true)
			local nashi = bunrui("Hatsudo", id, "Teki", "Nashi")
			expect(nashi.riyu).toBe("Shurui")
			expect(nashi.juyo).toBe(false)
			expect(bunrui("Hatsudo", id, "Teki", nil).riyu).toBe("Mikakutei")
		end
	end
)

test(
	"敵の発動: 場所を隠す秘計（伏兵・爆破罠）と、だれに対応が要るかの基準が無い秘計（落石・鬼神化）は未確定。推測で低へ落とさず、重要として扱う",
	function()
		for _, id in { "Fukuhei", "Bakuhawana", "Rakuseki", "Kishinka" } do
			local b = bunrui("Hatsudo", id, "Teki", nil)
			expect(b.riyu).toBe("Mikakutei")
			expect(b.juyo).toBe(true)
			-- 危険・本人の操作の結果より後、種類の表より先
			expect(b.yusen > bunrui("Hatsudo", "Kishinka", "Honnin", nil).yusen).toBe(true)
			-- 受けてもう終わった結果（大火計）は、未確定より後ろ
			expect(b.yusen < bunrui("Hatsudo", "Daikakei", "Teki", "Jibun").yusen).toBe(true)
			expect(b.yusen > bunrui("Hatsudo", "Daikatsu", "Teki", "Jibun").yusen).toBe(true)
			expect(b.yusen < HikeiNoticeHoji.yusenOf("Shippai")).toBe(true)
			-- 「受けていない」が載っていても、表が決められない秘計は未確定のまま
			expect(bunrui("Hatsudo", id, "Teki", "Nashi").riyu).toBe("Mikakutei")
		end
	end
)

test(
	"敵の発動: プレイヤーが対象にならない秘計（兵糧庫・挑発）は種類の表のまま。ただしサーバーが「受けた」と載せれば、どの秘計でも本人が受けた結果（続き方が分からなければ、続いている扱い）",
	function()
		for _, id in { "Hyoroko", "Chohatsu" } do
			local b = bunrui("Hatsudo", id, "Teki", nil)
			expect(b.riyu).toBe("Shurui")
			expect(b.juyo).toBe(false)
			expect(bunrui("Hatsudo", id, "Teki", "Jibun").riyu).toBe("UketaIma")
		end
	end
)

test(
	"味方の他人の発動と、他人の打ち消し・期限切れは種類の表のまま。だれの発動か分からない・表に無い秘計の発動は未確定",
	function()
		expect(bunrui("Hatsudo", "Daikakei", "Mikata", nil).riyu).toBe("Shurui")
		expect(bunrui("Hatsudo", "Daikakei", "Mikata", "Jibun").riyu).toBe("Shurui")
		local uchikeshi = bunrui("Uchikeshi", "Kishinka", "Teki", nil)
		expect(uchikeshi.riyu).toBe("Shurui")
		expect(uchikeshi.juyo).toBe(true)
		expect(bunrui("Kigengire", "Kishinka", nil, nil).riyu).toBe("Shurui")
		expect(bunrui("Hatsudo", "Kishinka", nil, nil).riyu).toBe("Mikakutei")
		expect(bunrui("Hatsudo", "Shiranai", "Teki", nil).riyu).toBe("Mikakutei")
		expect(bunrui("Hatsudo", "Shiranai", "Teki", "Jibun").riyu).toBe("UketaIma")
	end
)

test("サーバーが載せる値: だれの発動かと、効果を直接受けたか", function()
	expect(HikeiNoticeBunrui.dareOf("12", "Mikatagun", "12", "Mikatagun")).toBe("Honnin")
	expect(HikeiNoticeBunrui.dareOf("13", "Mikatagun", "12", "Mikatagun")).toBe("Mikata")
	expect(HikeiNoticeBunrui.dareOf("Karma", "Tekigun", "12", "Mikatagun")).toBe("Teki")
	expect(HikeiNoticeBunrui.eikyoOf(false, true)).toBe(nil)
	expect(HikeiNoticeBunrui.eikyoOf(false, false)).toBe(nil)
	expect(HikeiNoticeBunrui.eikyoOf(true, true)).toBe("Jibun")
	expect(HikeiNoticeBunrui.eikyoOf(true, false)).toBe("Nashi")
end)

test(
	"分類を付けない保持（切り替え off）は今までと同じ。付けた保持は、容量を超えたとき 種類の表の低い知らせ → 種類の表の重要 → 受けて終わった結果 → 未確定 → 受けて続いている結果 → 本人の操作の結果 の順に落とす（受けた結果は本人の操作の結果を押し出さない）",
	function()
		-- off: 敵の発動（低）と本人の発動（低）は同じ扱いで、古いほうから落ちる
		local off = HikeiNoticeHoji.new()
		for id = 1, YORYO + 1 do
			HikeiNoticeHoji.hajimeru(off, id, "Hatsudo", 213, 48, "x/y", id)
		end
		expect(HikeiNoticeHoji.afureOf(off, YORYO)).toBe(1)
		expect(HikeiNoticeHoji.bunruiKirokuOf(off)).toBe("")
		expect(HikeiNoticeHoji.bunruiRiyuOf(off, 1)).toBe(nil)

		local j = HikeiNoticeHoji.new()
		local function tasu(id: number, kind: string, hikei: string, dare: string, eikyo: string?)
			HikeiNoticeHoji.hajimeru(j, id, kind, 213, 48, "x/y", id, nil, bunrui(kind, hikei, dare, eikyo))
		end
		tasu(1, "Hatsudo", "Daikatsu", "Teki", "Jibun")
		tasu(2, "Hatsudo", "Kishinka", "Honnin", nil)
		tasu(3, "Hatsudo", "Fukuhei", "Teki", nil)
		tasu(4, "Uchikeshi", "Kishinka", "Teki", nil)
		tasu(5, "Hatsudo", "Hyoroko", "Teki", nil)
		tasu(6, "Hatsudo", "Daikakei", "Teki", "Jibun")
		expect(HikeiNoticeHoji.bunruiKirokuOf(j)).toBe("Kiken:0,UketaIma:1,Sousa:1,UketaSumi:1,Mikakutei:1,Shurui:2")
		expect(HikeiNoticeHoji.bunruiRiyuOf(j, 3)).toBe("Mikakutei")
		local ochita: { number } = {}
		for max = 5, 1, -1 do
			local id = HikeiNoticeHoji.afureOf(j, max) :: number
			table.insert(ochita, id)
			HikeiNoticeHoji.suteru(j, id, "Yoryo", 10)
		end
		-- 最後まで残るのは本人の操作の結果（2）。受けて続いている大喝（1）も、その前に落ちる
		expect(table.concat(ochita, ",")).toBe("5,4,6,3,1")
		-- 低い知らせ 1 件のほかは重要として落としたので、未解決（Yoryo）に 4 件
		expect(j.mikaiketsu.Yoryo).toBe(4)
		expect(HikeiNoticeHoji.kazuOf(j)).toBe(1)
		expect(HikeiNoticeHoji.hojiChu(j, 2)).toBe(true)
	end
)

test(
	"受けた結果は本人の操作の結果を押し出さない: 容量 4 に本人の失敗と発動が入っていて、敵の大喝・大火計を続けて受けても、落ちるのは受けた結果のほう。見えている本人の操作の結果は表示枠をゆずらない",
	function()
		local j = HikeiNoticeHoji.new()
		local function tasu(id: number, kind: string, hikei: string, dare: string, eikyo: string?)
			HikeiNoticeHoji.hajimeru(j, id, kind, 213, 48, "x/y", id, nil, bunrui(kind, hikei, dare, eikyo))
		end
		tasu(1, "Shippai", "Kishinka", "Honnin", nil)
		tasu(2, "Hatsudo", "Hyoroko", "Honnin", nil)
		tasu(3, "Hatsudo", "Daikatsu", "Teki", "Jibun")
		tasu(4, "Hatsudo", "Daikakei", "Teki", "Jibun")
		expect(HikeiNoticeHoji.afureOf(j, YORYO)).toBe(nil)
		tasu(5, "Hatsudo", "Daikatsu", "Teki", "Jibun")
		-- 済んだ大火計が先に落ち、次は古い大喝。本人の失敗と発動は残る
		local ichi = HikeiNoticeHoji.afureOf(j, YORYO) :: number
		expect(ichi).toBe(4)
		HikeiNoticeHoji.suteru(j, ichi, "Yoryo", 10)
		expect(HikeiNoticeHoji.afureOf(j, YORYO - 1)).toBe(3)
		expect(HikeiNoticeHoji.afureOf(j, 2)).toBe(3)
		-- 出す順は、続いている大喝が先頭のまま（待っている中での優先）
		expect(table.concat(HikeiNoticeHoji.tsugiOf(j, 4), ",")).toBe("3,5,1,2")

		local sousa = bunrui("Hatsudo", "Kishinka", "Honnin", nil)
		local shippai = bunrui("Shippai", "Kishinka", "Honnin", nil)
		local ima = bunrui("Hatsudo", "Daikatsu", "Teki", "Jibun")
		local sumi = bunrui("Hatsudo", "Daikakei", "Teki", "Jibun")
		local mikakutei = bunrui("Hatsudo", "Fukuhei", "Teki", nil)
		-- 受けた結果は、見えている本人の操作の結果（発動・失敗）にゆずらせない
		expect(HikeiNoticeHoji.yuzuruOf(ima, sousa)).toBe(false)
		expect(HikeiNoticeHoji.yuzuruOf(sumi, sousa)).toBe(false)
		expect(HikeiNoticeHoji.yuzuruOf(ima, shippai)).toBe(false)
		-- ほかは今までどおりゆずる（本人の次の操作の結果・受けた結果どうし・未確定・分類なし）
		expect(HikeiNoticeHoji.yuzuruOf(sousa, sousa)).toBe(true)
		expect(HikeiNoticeHoji.yuzuruOf(sousa, ima)).toBe(true)
		expect(HikeiNoticeHoji.yuzuruOf(ima, sumi)).toBe(true)
		expect(HikeiNoticeHoji.yuzuruOf(mikakutei, sousa)).toBe(true)
		expect(HikeiNoticeHoji.yuzuruOf(ima, mikakutei)).toBe(true)
		expect(HikeiNoticeHoji.yuzuruOf(nil, sousa)).toBe(true)
		expect(HikeiNoticeHoji.yuzuruOf(ima, nil)).toBe(true)
	end
)

test(
	"サーバーが受け取る人ごとに送る知らせ: 足すのは本人についての値だけ。対象の一覧・ほかの人の ID・位置は入らない",
	function()
		local kyotsu: HikeiNotice.Notice =
			{ kind = "Hatsudo", hikei = "Daikatsu", userName = "敵首領", gun = "Tekigun" }
		-- 12 は動揺した、13 は強化を打ち消されただけ、14 は半径の外（かかっていない）
		local hokoku: HikeiNoticeBunrui.Hokoku = {
			hokoku = true,
			uketa = { ["12"] = true, ["13"] = true },
			owari = { ["13"] = true },
		}
		local yurusu = { "kind", "hikei", "userName", "gun", "reason", "dare", "sousa", "eikyo", "uketa" }
		local function okuru(ukete: string): HikeiNotice.Notice
			local n = HikeiNoticeBunrui.okuruOf(kyotsu, "Shuryo", ukete, "Mikatagun", nil, hokoku)
			for kagi, atai in n :: any do
				-- 許した欄だけで、値は文字列か数（表・位置・ほかの人の ID を入れない）
				expect(table.find(yurusu, kagi) ~= nil).toBe(true)
				expect(type(atai) == "string" or type(atai) == "number").toBe(true)
				for _, hoka in { "12", "13", "14" } do
					expect(atai == hoka).toBe(false)
				end
			end
			expect(HikeiNotice.isNotice(n)).toBe(true)
			return n
		end
		local doyo, kesareta, soto = okuru("12"), okuru("13"), okuru("14")
		expect(doyo.dare).toBe("Teki")
		expect(doyo.eikyo).toBe("Jibun")
		expect(doyo.uketa).toBe(nil)
		expect(HikeiNotice.uketaDetailOf(doyo)).toBe("敵首領から受けた")
		expect(HikeiNoticeBunrui.bunruiOf(doyo).riyu).toBe("UketaIma")
		-- 強化を打ち消されただけ: 受けたが、もう終わっている（優先しない）
		expect(kesareta.eikyo).toBe("Jibun")
		expect(kesareta.uketa).toBe("Owari")
		expect(HikeiNotice.uketaDetailOf(kesareta)).toBe("敵首領から受けた")
		expect(HikeiNoticeBunrui.bunruiOf(kesareta).riyu).toBe("UketaSumi")
		-- かかっていない人: 「受けた」にならず、今までの文と種類の表のまま
		expect(soto.eikyo).toBe("Nashi")
		expect(soto.uketa).toBe(nil)
		expect(HikeiNotice.uketaKa(soto)).toBe(false)
		expect(HikeiNotice.uketaDetailOf(soto)).toBe(nil)
		expect(HikeiNotice.uketaKugiriOf(soto)).toBe(nil)
		expect(HikeiNoticeBunrui.bunruiOf(soto).riyu).toBe("Shurui")
		-- 共通の中身は書き換えない（受け取る人ごとの写し）
		expect(kyotsu.dare).toBe(nil)
		expect(kyotsu.eikyo).toBe(nil)

		-- 処理が報告しない秘計・発動でない知らせには、かかったかを載せない（分からない）
		local rakuseki: HikeiNotice.Notice =
			{ kind = "Hatsudo", hikei = "Rakuseki", userName = "敵首領", gun = "Tekigun" }
		local nashi =
			HikeiNoticeBunrui.okuruOf(rakuseki, "Shuryo", "12", "Mikatagun", nil, { hokoku = false, uketa = {} })
		expect(nashi.eikyo).toBe(nil)
		expect(HikeiNotice.uketaDetailOf(nashi)).toBe(nil)
		local kigen: HikeiNotice.Notice =
			{ kind = "Kigengire", hikei = "Daikatsu", userName = "敵首領", gun = "Tekigun" }
		expect(HikeiNoticeBunrui.okuruOf(kigen, "Shuryo", "12", "Mikatagun", nil, hokoku).eikyo).toBe(nil)
		-- 本人の発動: 連番が付く。他人には付かない
		local jibun: HikeiNotice.Notice = { kind = "Hatsudo", hikei = "Kishinka", userName = "P1", gun = "Mikatagun" }
		local honnin = HikeiNoticeBunrui.okuruOf(jibun, "12", "12", "Mikatagun", 7, nil)
		expect(honnin.dare).toBe("Honnin")
		expect(honnin.sousa).toBe(7)
		local mikata = HikeiNoticeBunrui.okuruOf(jibun, "12", "13", "Mikatagun", 7, nil)
		expect(mikata.dare).toBe("Mikata")
		expect(mikata.sousa).toBe(nil)
	end
)

test(
	"「受けた」は実際に効果がかかったときだけ: 無敵・受けなかった当たりはかかっていない。本人や味方の発動・だれの発動か分からない知らせは「受けた」にしない",
	function()
		expect(HikeiNoticeBunrui.kakattaOf(nil)).toBe(false)
		expect(HikeiNoticeBunrui.kakattaOf({ result = "Invulnerable", amount = 0, action = nil })).toBe(false)
		expect(HikeiNoticeBunrui.kakattaOf({ result = "Hit", amount = 0, action = nil })).toBe(false)
		expect(HikeiNoticeBunrui.kakattaOf({ result = "Hit", amount = 120, action = "Down" })).toBe(true)
		expect(HikeiNoticeBunrui.kakattaOf({ result = "Hit", amount = 0, action = "Down" })).toBe(true)
		expect(HikeiNoticeBunrui.kakattaOf({ result = "Guard", amount = 12, action = "GuardHit" })).toBe(true)
		local n: HikeiNotice.Notice = {
			kind = "Hatsudo",
			hikei = "Daikakei",
			userName = "敵首領",
			gun = "Tekigun",
			dare = "Teki",
			eikyo = "Jibun",
		}
		expect(HikeiNotice.uketaKa(n)).toBe(true)
		for _, dare in { "Honnin", "Mikata" } do
			local hoka = table.clone(n)
			hoka.dare = dare :: any
			expect(HikeiNotice.uketaKa(hoka)).toBe(false)
			expect(HikeiNotice.uketaDetailOf(hoka)).toBe(nil)
		end
		local fumei = table.clone(n)
		fumei.dare = nil
		expect(HikeiNotice.uketaDetailOf(fumei)).toBe(nil)
		-- 知らせの uketa は型を確かめる
		local warui = table.clone(n) :: any
		warui.uketa = "Zutto"
		expect(HikeiNotice.isNotice(warui)).toBe(false)
		warui.uketa = "Owari"
		expect(HikeiNotice.isNotice(warui)).toBe(true)
	end
)

test(
	"分類を付けた保持: 出す順は 受けて続いている結果 → 本人の操作の結果 → 未確定 → 種類の表。本人の発動と未確定は保持の秒の目安で捨てず、未解決（Jikan）に数える",
	function()
		local j = HikeiNoticeHoji.new()
		HikeiNoticeHoji.hajimeru(j, 1, "Hatsudo", 213, 48, "x/y", 0, nil, bunrui("Hatsudo", "Hyoroko", "Teki", nil))
		HikeiNoticeHoji.hajimeru(j, 2, "Hatsudo", 213, 48, "x/y", 0, nil, bunrui("Hatsudo", "Bakuhawana", "Teki", nil))
		HikeiNoticeHoji.hajimeru(j, 3, "Hatsudo", 213, 48, "x/y", 0, nil, bunrui("Hatsudo", "Kishinka", "Honnin", nil))
		HikeiNoticeHoji.hajimeru(
			j,
			4,
			"Hatsudo",
			213,
			48,
			"x/y",
			0,
			nil,
			bunrui("Hatsudo", "Daikatsu", "Teki", "Jibun")
		)
		expect(table.concat(HikeiNoticeHoji.tsugiOf(j, 4), ",")).toBe("4,3,2,1")
		expect(table.concat(HikeiNoticeHoji.kigenOf(j, MAX, MAX), ",")).toBe("1")
		expect(table.concat(HikeiNoticeHoji.mikaiketsuOf(j, MAX, MAX), ",")).toBe("2,3,4")
	end
)

test(
	"知らせの中身から作った分類（画面と同じ入口）で: 敵の大喝を受けた知らせは待ち列の先頭、保持中に動揺が解けたら下げて、最初から終わっていた結果（打ち消されただけ）と同じ優先になる",
	function()
		local function shirase(kind: HikeiNotice.Kind, hikei: string, dare: HikeiNotice.Dare): HikeiNotice.Notice
			return {
				kind = kind,
				hikei = hikei,
				userName = if dare == "Honnin" then "Player1" else "敵将",
				gun = if dare == "Teki" then "Tekigun" else "Mikatagun",
				dare = dare,
			}
		end
		local daikatsu = shirase("Hatsudo", "Daikatsu", "Teki")
		daikatsu.eikyo = "Jibun"
		local uchikesare = table.clone(daikatsu)
		uchikesare.uketa = "Owari"
		local daikakei = shirase("Hatsudo", "Daikakei", "Teki")
		daikakei.eikyo = "Jibun"
		local muteki = shirase("Hatsudo", "Daikakei", "Teki")
		muteki.eikyo = "Nashi"
		local shippai = shirase("Shippai", "Hyoroko", "Honnin")
		shippai.reason = "NoTarget"
		local kigengire = shirase("Kigengire", "Daikatsu", "Teki")
		expect(HikeiNoticeBunrui.bunruiOf(daikatsu).riyu).toBe("UketaIma")
		expect(HikeiNoticeBunrui.bunruiOf(uchikesare).riyu).toBe("UketaSumi")
		expect(HikeiNoticeBunrui.bunruiOf(daikakei).riyu).toBe("UketaSumi")
		-- 無敵で受けなかった大火計は種類の表のまま（低い）、敵の大喝の期限切れも種類の表（重要）
		expect(HikeiNoticeBunrui.bunruiOf(muteki).riyu).toBe("Shurui")
		expect(HikeiNoticeBunrui.bunruiOf(muteki).juyo).toBe(false)
		expect(HikeiNoticeBunrui.bunruiOf(kigengire).riyu).toBe("Shurui")
		expect(HikeiNoticeBunrui.bunruiOf(kigengire).juyo).toBe(true)
		expect(HikeiNoticeBunrui.bunruiOf(shippai).riyu).toBe("Sousa")

		local j = HikeiNoticeHoji.new()
		for id, n in { shippai, muteki, daikakei, daikatsu } do
			HikeiNoticeHoji.hajimeru(j, id, n.kind, 200, 48, "Waku", 0, nil, HikeiNoticeBunrui.bunruiOf(n))
		end
		-- 出す順: 大喝（続いている）→ 本人の失敗 → 大火計（終わった結果）→ 無敵の大火計（低い）
		local tsugi = HikeiNoticeHoji.tsugiOf(j, math.huge)
		expect(table.concat(tsugi, ",")).toBe("4,1,3,2")
		-- 落とす順: 無敵の大火計 → 大火計 → 大喝 → 本人の失敗
		local ochita: { number } = {}
		local k = HikeiNoticeHoji.new()
		for id, n in { shippai, muteki, daikakei, daikatsu } do
			HikeiNoticeHoji.hajimeru(k, id, n.kind, 200, 48, "Waku", 0, nil, HikeiNoticeBunrui.bunruiOf(n))
		end
		for _ = 1, 4 do
			local id = HikeiNoticeHoji.afureOf(k, 0)
			if id then
				table.insert(ochita, id)
				HikeiNoticeHoji.suteru(k, id, "Yoryo", 1)
			end
		end
		expect(table.concat(ochita, ",")).toBe("2,3,4,1")

		-- 保持中に動揺が解けた: 下げた後は、打ち消されただけの知らせ（最初から Owari）と同じ値
		local ato = HikeiNoticeHoji.sageru(j, 4)
		local onaji = HikeiNoticeBunrui.bunruiOf(uchikesare)
		expect(ato ~= nil).toBe(true)
		if ato then
			expect(ato.riyu).toBe(onaji.riyu)
			expect(ato.juyo).toBe(onaji.juyo)
			expect(ato.yusen).toBe(onaji.yusen)
			expect(ato.otosu).toBe(onaji.otosu)
		end
		-- 出す順: 本人の失敗 → 大火計（id 3）→ 下げた大喝（id 4。同じ優先は古い順）→ 無敵の大火計
		expect(table.concat(HikeiNoticeHoji.tsugiOf(j, math.huge), ",")).toBe("1,3,4,2")
		-- 見えている本人の操作の結果には、下げる前も後も枠をゆずらせない。敵の期限切れ（種類の表）にはゆずる（今までどおり）
		local sousa = HikeiNoticeBunrui.bunruiOf(shippai)
		expect(HikeiNoticeHoji.yuzuruOf(HikeiNoticeBunrui.bunruiOf(daikatsu), sousa)).toBe(false)
		expect(HikeiNoticeHoji.yuzuruOf(ato, sousa)).toBe(false)
		expect(HikeiNoticeHoji.yuzuruOf(HikeiNoticeBunrui.bunruiOf(kigengire), sousa)).toBe(true)
	end
)

test(
	"予兆のある発動の近くにいた受け手にだけ、当たりまでの秒 yocho を載せる（#287）",
	function()
		local bakuha: HikeiNotice.Notice =
			{ kind = "Hatsudo", hikei = "Bakuhawana", userName = "爆破罠", gun = "Tekigun" }
		local hokoku = { hokoku = false, uketa = {}, yocho = { ["12"] = 2 } }
		expect(HikeiNoticeBunrui.okuruOf(bakuha, "Wana:Bakuha", "12", "Mikatagun", nil, hokoku).yocho).toBe(2)
		expect(HikeiNoticeBunrui.okuruOf(bakuha, "Wana:Bakuha", "13", "Mikatagun", nil, hokoku).yocho).toBe(nil)
		-- 発動でない知らせには載せない
		local kigen: HikeiNotice.Notice =
			{ kind = "Kigengire", hikei = "Bakuhawana", userName = "爆破罠", gun = "Tekigun" }
		expect(HikeiNoticeBunrui.okuruOf(kigen, "Wana:Bakuha", "12", "Mikatagun", nil, hokoku).yocho).toBe(nil)
	end
)

test("当たりまでの秒 yocho は 0 以上の数だけ正しい知らせ（#287）", function()
	local base = { kind = "Hatsudo", hikei = "Bakuhawana", userName = "爆破罠", gun = "Tekigun" }
	expect(HikeiNotice.isNotice(table.clone(base))).toBe(true)
	local ok = table.clone(base) :: any
	ok.yocho = 2
	expect(HikeiNotice.isNotice(ok)).toBe(true)
	local ng = table.clone(base) :: any
	ng.yocho = "2"
	expect(HikeiNotice.isNotice(ng)).toBe(false)
	ng.yocho = -1
	expect(HikeiNotice.isNotice(ng)).toBe(false)
end)
