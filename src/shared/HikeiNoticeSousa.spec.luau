--!strict
local HikeiNoticeHoji = require("./HikeiNoticeHoji")
local HikeiNoticeSousa = require("./HikeiNoticeSousa")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local function ken(shurui: string, dare: string?, sousa: number?, uketa: number, tani: string?): HikeiNoticeSousa.Ken
	return { shurui = shurui, dare = dare, sousa = sousa, uketa = uketa, tani = tani }
end

local KISHINKA = "Honnin|Kishinka"
local DAIKATSU = "Honnin|Daikatsu"
local TEKI_RAKUSEKI = "Tekigun:敵首領|Rakuseki"

test("本人の操作の連番は 1 から 1 ずつ増える", function()
	expect(HikeiNoticeSousa.bangoOf(nil)).toBe(1)
	expect(HikeiNoticeSousa.bangoOf(1)).toBe(2)
	expect(HikeiNoticeSousa.bangoOf(41)).toBe(42)
end)

test(
	"単位は同じ発動者の同じ秘計。秘計の無い知らせ・だれの知らせか分からない知らせは単位が無い",
	function()
		expect(
			HikeiNoticeSousa.taniOf({ hikei = "Kishinka", dare = "Honnin", gun = "Mikatagun", userName = "Player1" })
		).toBe(KISHINKA)
		expect(HikeiNoticeSousa.taniOf({ hikei = "Rakuseki", dare = "Teki", gun = "Tekigun", userName = "敵首領" })).toBe(
			TEKI_RAKUSEKI
		)
		expect(
			HikeiNoticeSousa.taniOf({ hikei = "Rakuseki", dare = "Mikata", gun = "Mikatagun", userName = "Player2" })
		).toBe("Mikatagun:Player2|Rakuseki")
		-- 持ち込んでいない番号の失敗（秘計が無い）
		expect(HikeiNoticeSousa.taniOf({ hikei = nil, dare = "Honnin", gun = "Mikatagun", userName = "Player1" })).toBe(
			nil
		)
		-- だれの発動か載っていない知らせ（古いサーバー）
		expect(HikeiNoticeSousa.taniOf({ hikei = "Rakuseki", dare = nil, gun = "Tekigun", userName = "敵首領" })).toBe(
			nil
		)
	end
)

test(
	"届いた本人の操作の結果で、いちばん新しい連番が進む。順に届く失敗と発動は抑止しない",
	function()
		local j = HikeiNoticeSousa.new()
		expect(HikeiNoticeSousa.kirokuOf(j)).toBe("saishin=0 yokushi=FuruiSousa:0,Okikae:0")
		expect(HikeiNoticeSousa.uketaOf(j, ken("Shippai", "Honnin", 1, 10, KISHINKA))).toBe(nil)
		expect(j.saishin).toBe(1)
		expect(HikeiNoticeSousa.uketaOf(j, ken("Hatsudo", "Honnin", 2, 11, KISHINKA))).toBe(nil)
		expect(j.saishin).toBe(2)
		expect(j.saishinJikoku).toBe(11)
		-- 同じ理由の失敗でも、連番が新しければ別の操作の結果として出す
		expect(HikeiNoticeSousa.uketaOf(j, ken("Shippai", "Honnin", 3, 12, KISHINKA))).toBe(nil)
		expect(HikeiNoticeSousa.uketaOf(j, ken("Shippai", "Honnin", 4, 13, KISHINKA))).toBe(nil)
		expect(j.saishin).toBe(4)
		expect(HikeiNoticeSousa.kazuOf(j)).toBe(0)
	end
)

test(
	"遅れて届いた古い操作の失敗は、同じ秘計の新しい操作の結果が届いているときだけ出さない（FuruiSousa）。別の秘計の新しい操作では出す",
	function()
		local j = HikeiNoticeSousa.new()
		expect(HikeiNoticeSousa.uketaOf(j, ken("Hatsudo", "Honnin", 5, 20, KISHINKA))).toBe(nil)
		-- 同じ秘計（鬼神化）の古い操作の失敗
		local riyu = HikeiNoticeSousa.uketaOf(j, ken("Shippai", "Honnin", 4, 20.5, KISHINKA))
		expect(riyu).toBe("FuruiSousa")
		HikeiNoticeSousa.kazoeru(j, riyu :: string)
		expect(j.saishin).toBe(5)
		expect(j.saishinJikoku).toBe(20)
		expect(HikeiNoticeSousa.kirokuOf(j)).toBe("saishin=5 yokushi=FuruiSousa:1,Okikae:0")
		-- 別の秘計（大喝）の古い操作の失敗は、無関係な結果なので出す（前の決まりは、本人の新しい操作だけで捨てていた）
		expect(HikeiNoticeSousa.uketaOf(j, ken("Shippai", "Honnin", 3, 20.6, DAIKATSU))).toBe(nil)
		-- 秘計の無い失敗（持ち込んでいない番号）は単位が無いので出す
		expect(HikeiNoticeSousa.uketaOf(j, ken("Shippai", "Honnin", 2, 20.7, nil))).toBe(nil)
		-- 同じ連番の結果（その操作の結果そのもの）は出す
		expect(HikeiNoticeSousa.uketaOf(j, ken("Shippai", "Honnin", 5, 21, KISHINKA))).toBe(nil)
		-- 連番の無い失敗（古いサーバー）・敵や味方の知らせ
		expect(HikeiNoticeSousa.uketaOf(j, ken("Shippai", "Honnin", nil, 21, KISHINKA))).toBe(nil)
		expect(HikeiNoticeSousa.uketaOf(j, ken("Shippai", nil, 1, 21, nil))).toBe(nil)
		expect(HikeiNoticeSousa.uketaOf(j, ken("Hatsudo", "Teki", nil, 21, TEKI_RAKUSEKI))).toBe(nil)
		expect(j.saishin).toBe(5)
		-- 古い連番の発動・効果切れは、届いたときは抑止しない（今の出来事）
		expect(HikeiNoticeSousa.uketaOf(j, ken("Hatsudo", "Honnin", 3, 22, DAIKATSU))).toBe(nil)
		expect(HikeiNoticeSousa.uketaOf(j, ken("Kigengire", "Honnin", 1, 22.5, KISHINKA))).toBe(nil)
		expect(j.saishin).toBe(5)
	end
)

test(
	"保持している知らせは、本人の新しい操作が届いただけでは捨てない: 別の秘計の結果・他人の打ち消しと期限切れ・本人の打ち消しは残る",
	function()
		local j = HikeiNoticeSousa.new()
		local shippai = ken("Shippai", "Honnin", 1, 10, KISHINKA)
		local nashi = ken("Shippai", "Honnin", 2, 10.5, nil)
		local kigen = ken("Kigengire", "Teki", nil, 11, TEKI_RAKUSEKI)
		local uchikeshi = ken("Uchikeshi", "Honnin", 1, 11.5, DAIKATSU)
		for _, each in { shippai, nashi, kigen, uchikeshi } do
			expect(HikeiNoticeSousa.uketaOf(j, each)).toBe(nil)
		end
		-- 14 秒後に、別の秘計（大喝）の次の操作の結果が届いた
		local atarashii = ken("Shippai", "Honnin", 3, 24, DAIKATSU)
		expect(HikeiNoticeSousa.uketaOf(j, atarashii)).toBe(nil)
		-- 鬼神化の失敗・秘計の無い失敗・敵の落石の期限切れ・本人の大喝の打ち消しは、どれも置き換わっていない
		expect(HikeiNoticeSousa.furuiOf(j, shippai)).toBe(nil)
		expect(HikeiNoticeSousa.furuiOf(j, nashi)).toBe(nil)
		expect(HikeiNoticeSousa.furuiOf(j, kigen)).toBe(nil)
		expect(HikeiNoticeSousa.furuiOf(j, uchikeshi)).toBe(nil)
		expect(HikeiNoticeSousa.furuiOf(j, atarashii)).toBe(nil)
		-- 何秒たっても、時間だけでは捨てない
		expect(HikeiNoticeSousa.furuiOf(j, ken("Shippai", "Honnin", 1, -1000, KISHINKA))).toBe(nil)
		expect(HikeiNoticeSousa.kazuOf(j)).toBe(0)
	end
)

test(
	"保持している失敗は、同じ秘計の新しい操作の結果が届いたら置き換わる（Okikae）。置き換えた側の種類と連番が残る",
	function()
		local j = HikeiNoticeSousa.new()
		local shippai = ken("Shippai", "Honnin", 1, 10, KISHINKA)
		expect(HikeiNoticeSousa.uketaOf(j, shippai)).toBe(nil)
		expect(HikeiNoticeSousa.okikaeOf(j, shippai)).toBe(nil)
		-- 同じ秘計を発動し直して成功した
		expect(HikeiNoticeSousa.uketaOf(j, ken("Hatsudo", "Honnin", 2, 12, KISHINKA))).toBe(nil)
		expect(HikeiNoticeSousa.furuiOf(j, shippai)).toBe("Okikae")
		expect(HikeiNoticeSousa.okikaeOf(j, shippai)).toBe("Hatsudo#2")
		-- 連番の無い失敗（古いサーバー）・他人の失敗は置き換えない
		expect(HikeiNoticeSousa.furuiOf(j, ken("Shippai", "Honnin", nil, 10, KISHINKA))).toBe(nil)
		expect(HikeiNoticeSousa.furuiOf(j, ken("Shippai", "Mikata", 1, 10, KISHINKA))).toBe(nil)
		HikeiNoticeSousa.kazoeru(j, "Okikae")
		expect(HikeiNoticeSousa.kirokuOf(j)).toBe("saishin=2 yokushi=FuruiSousa:0,Okikae:1")
	end
)

test(
	"保持している発動は、同じ単位の打ち消し・期限切れ・新しい発動が届いても置き換わらない（対象と効果が同じだと確かめられない）",
	function()
		local j = HikeiNoticeSousa.new()
		-- 敵の落石: 発動を保持している間に期限切れが届いた
		local teki = ken("Hatsudo", "Teki", nil, 10, TEKI_RAKUSEKI)
		expect(HikeiNoticeSousa.uketaOf(j, teki)).toBe(nil)
		local kigen = ken("Kigengire", "Teki", nil, 40, TEKI_RAKUSEKI)
		expect(HikeiNoticeSousa.uketaOf(j, kigen)).toBe(nil)
		expect(HikeiNoticeSousa.okikaeOf(j, teki)).toBe(nil)
		expect(HikeiNoticeSousa.furuiOf(j, teki)).toBe(nil)
		expect(HikeiNoticeSousa.furuiOf(j, kigen)).toBe(nil)
		-- 同じ軍・同じ表示名の発動者の同じ秘計の発動がもう 1 回届いても、前の発動も期限切れも残る
		expect(HikeiNoticeSousa.uketaOf(j, ken("Hatsudo", "Teki", nil, 41, TEKI_RAKUSEKI))).toBe(nil)
		expect(HikeiNoticeSousa.furuiOf(j, teki)).toBe(nil)
		expect(HikeiNoticeSousa.furuiOf(j, kigen)).toBe(nil)

		-- 敵の大喝: 1 人ぶんの効果切れが届いても、発動の知らせは残る（だれの効果が切れたかは載っていない）
		local daikatsu = ken("Hatsudo", "Teki", nil, 50, "Tekigun:敵首領|Daikatsu")
		expect(HikeiNoticeSousa.uketaOf(j, daikatsu)).toBe(nil)
		expect(HikeiNoticeSousa.uketaOf(j, ken("Kigengire", "Teki", nil, 55, "Tekigun:敵首領|Daikatsu"))).toBe(nil)
		expect(HikeiNoticeSousa.furuiOf(j, daikatsu)).toBe(nil)

		-- 本人の鬼神化: 連番 2 の発動を保持。同じ連番の打ち消し・期限切れが届いても置き換わらない
		local hatsudo = ken("Hatsudo", "Honnin", 2, 60, KISHINKA)
		expect(HikeiNoticeSousa.uketaOf(j, hatsudo)).toBe(nil)
		expect(HikeiNoticeSousa.uketaOf(j, ken("Kigengire", "Honnin", 1, 61, KISHINKA))).toBe(nil)
		expect(HikeiNoticeSousa.uketaOf(j, ken("Uchikeshi", "Honnin", 2, 62, KISHINKA))).toBe(nil)
		expect(HikeiNoticeSousa.okikaeOf(j, hatsudo)).toBe(nil)
		-- 連番の新しい発動が届いても、前の発動は残る（対象が同じとは限らない）
		expect(HikeiNoticeSousa.uketaOf(j, ken("Hatsudo", "Honnin", 4, 63, KISHINKA))).toBe(nil)
		expect(HikeiNoticeSousa.furuiOf(j, hatsudo)).toBe(nil)
		expect(HikeiNoticeSousa.kazuOf(j)).toBe(0)
	end
)

test(
	"保持している打ち消し・期限切れは、同じ単位の新しい発動が届いても置き換わらない。打ち消し・期限切れは失敗も置き換えない",
	function()
		local j = HikeiNoticeSousa.new()
		local kigen = ken("Kigengire", "Honnin", 1, 10, KISHINKA)
		expect(HikeiNoticeSousa.uketaOf(j, kigen)).toBe(nil)
		expect(HikeiNoticeSousa.uketaOf(j, ken("Hatsudo", "Honnin", 2, 11, DAIKATSU))).toBe(nil)
		expect(HikeiNoticeSousa.uketaOf(j, ken("Hatsudo", "Honnin", 4, 13, KISHINKA))).toBe(nil)
		expect(HikeiNoticeSousa.okikaeOf(j, kigen)).toBe(nil)
		expect(HikeiNoticeSousa.furuiOf(j, kigen)).toBe(nil)
		-- 連番の付いた効果切れ（その発動の連番）は、本人の操作の結果ではないので、保持している失敗を置き換えず、遅れた失敗も
		-- 止めない
		local k = HikeiNoticeSousa.new()
		local shippai = ken("Shippai", "Honnin", 1, 20, DAIKATSU)
		expect(HikeiNoticeSousa.uketaOf(k, shippai)).toBe(nil)
		expect(HikeiNoticeSousa.uketaOf(k, ken("Kigengire", "Honnin", 3, 21, DAIKATSU))).toBe(nil)
		expect(HikeiNoticeSousa.furuiOf(k, shippai)).toBe(nil)
		expect(HikeiNoticeSousa.uketaOf(k, ken("Shippai", "Honnin", 2, 22, DAIKATSU))).toBe(nil)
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
