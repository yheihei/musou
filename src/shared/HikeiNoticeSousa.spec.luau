--!strict
local HikeiNoticeHoji = require("./HikeiNoticeHoji")
local HikeiNoticeSousa = require("./HikeiNoticeSousa")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local function ken(shurui: string, dare: string?, sousa: number?, uketa: number): HikeiNoticeSousa.Ken
	return { shurui = shurui, dare = dare, sousa = sousa, uketa = uketa }
end

test("本人の操作の連番は 1 から 1 ずつ増える", function()
	expect(HikeiNoticeSousa.bangoOf(nil)).toBe(1)
	expect(HikeiNoticeSousa.bangoOf(1)).toBe(2)
	expect(HikeiNoticeSousa.bangoOf(41)).toBe(42)
end)

test(
	"届いた本人の操作の結果で、いちばん新しい連番が進む。順に届く失敗と発動は抑止しない",
	function()
		local j = HikeiNoticeSousa.new()
		expect(HikeiNoticeSousa.kirokuOf(j)).toBe("saishin=0 yokushi=FuruiSousa:0,FuruiKoka:0")
		expect(HikeiNoticeSousa.uketaOf(j, ken("Shippai", "Honnin", 1, 10))).toBe(nil)
		expect(j.saishin).toBe(1)
		expect(HikeiNoticeSousa.uketaOf(j, ken("Hatsudo", "Honnin", 2, 11))).toBe(nil)
		expect(j.saishin).toBe(2)
		expect(j.saishinJikoku).toBe(11)
		-- 同じ理由の失敗でも、連番が新しければ別の操作の結果として出す
		expect(HikeiNoticeSousa.uketaOf(j, ken("Shippai", "Honnin", 3, 12))).toBe(nil)
		expect(HikeiNoticeSousa.uketaOf(j, ken("Shippai", "Honnin", 4, 13))).toBe(nil)
		expect(j.saishin).toBe(4)
		expect(HikeiNoticeSousa.kazuOf(j)).toBe(0)
	end
)

test(
	"遅れて届いた古い操作の失敗の理由は出さない（FuruiSousa）。いちばん新しい連番は戻らない。他人の知らせ・連番の無い知らせは抑止しない",
	function()
		local j = HikeiNoticeSousa.new()
		expect(HikeiNoticeSousa.uketaOf(j, ken("Hatsudo", "Honnin", 5, 20))).toBe(nil)
		local riyu = HikeiNoticeSousa.uketaOf(j, ken("Shippai", "Honnin", 4, 20.5))
		expect(riyu).toBe("FuruiSousa")
		HikeiNoticeSousa.kazoeru(j, riyu :: string)
		expect(j.saishin).toBe(5)
		expect(j.saishinJikoku).toBe(20)
		expect(HikeiNoticeSousa.kirokuOf(j)).toBe("saishin=5 yokushi=FuruiSousa:1,FuruiKoka:0")
		-- 同じ連番の結果（その操作の結果そのもの）は出す
		expect(HikeiNoticeSousa.uketaOf(j, ken("Shippai", "Honnin", 5, 21))).toBe(nil)
		-- 連番の無い失敗（古いサーバー）・敵や味方の知らせ
		expect(HikeiNoticeSousa.uketaOf(j, ken("Shippai", "Honnin", nil, 21))).toBe(nil)
		expect(HikeiNoticeSousa.uketaOf(j, ken("Shippai", nil, 1, 21))).toBe(nil)
		expect(HikeiNoticeSousa.uketaOf(j, ken("Hatsudo", "Teki", nil, 21))).toBe(nil)
		expect(j.saishin).toBe(5)
		-- 古い連番の発動は抑止しない（発動は抑止の対象でない）
		expect(HikeiNoticeSousa.uketaOf(j, ken("Hatsudo", "Honnin", 3, 22))).toBe(nil)
		expect(j.saishin).toBe(5)
	end
)

test(
	"保持している失敗は、新しい操作の結果が届いたら出さない。保持している打ち消し・期限切れも、受け取った後に新しい操作の結果が届いたら出さない（FuruiKoka）",
	function()
		local j = HikeiNoticeSousa.new()
		local shippai = ken("Shippai", "Honnin", 1, 10)
		local kigen = ken("Kigengire", "Teki", nil, 11)
		local uchikeshi = ken("Uchikeshi", "Honnin", 1, 11.5)
		expect(HikeiNoticeSousa.uketaOf(j, shippai)).toBe(nil)
		expect(HikeiNoticeSousa.uketaOf(j, kigen)).toBe(nil)
		expect(HikeiNoticeSousa.uketaOf(j, uchikeshi)).toBe(nil)
		-- 新しい操作の結果が届くまでは、保持していても出してよい
		expect(HikeiNoticeSousa.furuiOf(j, shippai)).toBe(nil)
		expect(HikeiNoticeSousa.furuiOf(j, kigen)).toBe(nil)
		expect(HikeiNoticeSousa.furuiOf(j, uchikeshi)).toBe(nil)
		-- 14 秒後に次の操作の結果が届いた
		local atarashii = ken("Shippai", "Honnin", 2, 24)
		expect(HikeiNoticeSousa.uketaOf(j, atarashii)).toBe(nil)
		expect(HikeiNoticeSousa.furuiOf(j, shippai)).toBe("FuruiSousa")
		expect(HikeiNoticeSousa.furuiOf(j, kigen)).toBe("FuruiKoka")
		expect(HikeiNoticeSousa.furuiOf(j, uchikeshi)).toBe("FuruiKoka")
		-- 新しい結果そのものと、その後に届いた期限切れは出す
		expect(HikeiNoticeSousa.furuiOf(j, atarashii)).toBe(nil)
		local ato = ken("Kigengire", "Honnin", 1, 25)
		expect(HikeiNoticeSousa.uketaOf(j, ato)).toBe(nil)
		expect(HikeiNoticeSousa.furuiOf(j, ato)).toBe(nil)
		-- 保持している発動は抑止しない
		expect(HikeiNoticeSousa.furuiOf(j, ken("Hatsudo", "Teki", nil, 5))).toBe(nil)
		HikeiNoticeSousa.kazoeru(j, "FuruiSousa")
		HikeiNoticeSousa.kazoeru(j, "FuruiKoka")
		HikeiNoticeSousa.kazoeru(j, "FuruiKoka")
		expect(HikeiNoticeSousa.kazuOf(j)).toBe(3)
		expect(HikeiNoticeSousa.kirokuOf(j)).toBe("saishin=2 yokushi=FuruiSousa:1,FuruiKoka:2")
	end
)

test(
	"集約の鍵: 連番を渡さなければ今までと同じ鍵。渡すと、種類・秘計・理由が同じでも別の操作の結果は別の鍵になり、同じ操作の同じ結果だけがまとまる",
	function()
		local n = { kind = "Shippai", hikei = nil, userName = "Player1", gun = "Mikatagun", reason = "NoSlot" }
		expect(HikeiNoticeHoji.kagiOf(n)).toBe("Shippai||Mikatagun|NoSlot|Player1")
		local ichi = table.clone(n) :: any
		ichi.sousa = 1
		local ni = table.clone(n) :: any
		ni.sousa = 2
		expect(HikeiNoticeHoji.kagiOf(ichi)).toBe("Shippai||Mikatagun|NoSlot|Player1|#1")
		expect(HikeiNoticeHoji.kagiOf(ichi) == HikeiNoticeHoji.kagiOf(ni)).toBe(false)
		local j = HikeiNoticeHoji.new()
		HikeiNoticeHoji.hajimeru(j, 1, "Shippai", 213, 48, "x/y", 0, HikeiNoticeHoji.kagiOf(ichi))
		expect(HikeiNoticeHoji.matomeOf(j, HikeiNoticeHoji.kagiOf(ni))).toBe(nil)
		expect(HikeiNoticeHoji.matomeOf(j, HikeiNoticeHoji.kagiOf(ichi))).toBe(1)
	end
)

test("知らせの記録: 連番と分類の理由は、あるときだけ末尾に付く", function()
	local k: HikeiNoticeHoji.Shirase = {
		id = 3,
		shurui = "Shippai",
		basho = "E",
		machi = 0.02,
		mikaiketsu = "",
		kasane = 0,
		yuko = true,
	}
	expect(HikeiNoticeHoji.shiraseOf(k)).toBe("3:Shippai basho=E machi=0.02 mk=- matome=0 yuko=1")
	k.sousa = 7
	expect(HikeiNoticeHoji.shiraseOf(k)).toBe("3:Shippai basho=E machi=0.02 mk=- matome=0 yuko=1 op=7")
	k.bunrui = "Sousa"
	expect(HikeiNoticeHoji.shiraseOf(k)).toBe("3:Shippai basho=E machi=0.02 mk=- matome=0 yuko=1 op=7 bn=Sousa")
end)
