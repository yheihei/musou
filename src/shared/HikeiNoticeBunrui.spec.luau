--!strict
local Config = require("./Config")
local Hikei = require("./Hikei")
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
		-- 大喝は動揺が続くので今も対応が要る（先頭）。大火計は受けた瞬間に終わるので、本人の操作の結果の次
		local daikatsu = bunrui("Hatsudo", "Daikatsu", "Teki", "Jibun")
		local daikakei = bunrui("Hatsudo", "Daikakei", "Teki", "Jibun")
		local sousa = bunrui("Hatsudo", "Kishinka", "Honnin", nil)
		expect(daikatsu.riyu).toBe("UketaIma")
		expect(daikakei.riyu).toBe("UketaSumi")
		expect(daikatsu.yusen < sousa.yusen).toBe(true)
		expect(sousa.yusen < daikakei.yusen).toBe(true)
		expect(daikakei.yusen < bunrui("Hatsudo", "Fukuhei", "Teki", nil).yusen).toBe(true)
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
			expect(b.yusen > bunrui("Hatsudo", "Daikakei", "Teki", "Jibun").yusen).toBe(true)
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
	"分類を付けない保持（切り替え off）は今までと同じ。付けた保持は、容量を超えたとき 種類の表の低い知らせ → 種類の表の重要 → 未確定 → 受けて終わった結果 → 本人の操作の結果 → 受けて続いている結果 の順に落とす",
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
		expect(HikeiNoticeHoji.bunruiKirokuOf(j)).toBe("Kiken:0,UketaIma:1,Sousa:1,UketaSumi:0,Mikakutei:1,Shurui:2")
		expect(HikeiNoticeHoji.bunruiRiyuOf(j, 3)).toBe("Mikakutei")
		local ochita: { number } = {}
		for max = 4, 1, -1 do
			local id = HikeiNoticeHoji.afureOf(j, max) :: number
			table.insert(ochita, id)
			HikeiNoticeHoji.suteru(j, id, "Yoryo", 10)
		end
		expect(table.concat(ochita, ",")).toBe("5,4,3,2")
		-- 低い知らせ 1 件のほかは重要として落としたので、未解決（Yoryo）に 3 件
		expect(j.mikaiketsu.Yoryo).toBe(3)
		expect(HikeiNoticeHoji.kazuOf(j)).toBe(1)
		expect(HikeiNoticeHoji.hojiChu(j, 1)).toBe(true)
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
