--!strict
-- 城の見た目の部品の表の登録簿（ShiroHyo.luau）の検査（#159 の PM判断 2026-12-02）。ステージの定義の城の欄（Stages.luau の
-- shiro）から部品の表が引けること、欄の無いステージでは引けない（サーバーが組まない）こと、登録簿に無い名前を検査が見つける
-- ことを確かめる。組み上がりは Iga2ShinShiroKumitate.spec.luau、部品の並びは Iga2ShinShiro.spec.luau・Iga3Shiro.spec.luau
local Haichi = require("./Haichi")
local Iga2ShinShiro = require("./Iga2ShinShiro")
local Iga3Shiro = require("./Iga3Shiro")
local ShiroHyo = require("./ShiroHyo")
local Stages = require("./Stages")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- ステージ ID → 城の欄の名前（欄を持つステージだけ）
local function shiroOf(): { [string]: string }
	local result = {}
	for stageId, stage in Stages.definitions do
		if stage.shiro then
			result[stageId] = stage.shiro
		end
	end
	return result
end

local function haichiOf(stageId: string): any?
	return Haichi.definitions[stageId]
end

test(
	"城の欄を持つステージをたどる。どのステージでも、定義の名前で登録簿から部品の表が引け、配置の構成から部品の並びが作れる",
	function()
		expect(ShiroHyo.check(shiroOf(), haichiOf)).toEqual({})
		local motsu = 0
		for stageId, stage in Stages.definitions do
			expect(Stages.shiroOf(stageId)).toBe(stage.shiro)
			if not stage.shiro then
				continue
			end
			motsu += 1
			local hyo = ShiroHyo.get(Stages.shiroOf(stageId)) :: ShiroHyo.Hyo
			expect(hyo ~= nil).toBe(true)
			local kosei = hyo.koseiOf(Haichi.definitions[stageId])
			expect(kosei ~= nil).toBe(true)
			local list = hyo.buhinOf(kosei)
			expect(#list > 0 and #list <= hyo.BUHIN_MAX).toBe(true)
			-- Folder の名前と印は空でなく、版は文字
			expect(#hyo.FOLDER > 0 and #hyo.MARK > 0 and #hyo.VERSION > 0).toBe(true)
		end
		expect(motsu).toBe(2)
	end
)

test(
	"伊賀3 の城の欄は、甲賀の城の部品の表（#240）。伊賀2 の表とは別のモジュールで、Folder の名前は同じ・印は別",
	function()
		expect(Stages.shiroOf("Iga3")).toBe("Iga3Shiro")
		local hyo = ShiroHyo.get(Stages.shiroOf("Iga3"))
		expect(hyo).toBe(Iga3Shiro :: any)
		expect(hyo ~= (Iga2ShinShiro :: any)).toBe(true)
		-- 区画の下の Folder の名前は伊賀2 と同じ Shiro（区画が違うので重ならない）。印は表ごと
		expect(Iga3Shiro.FOLDER).toBe("Shiro")
		expect(Iga3Shiro.MARK).toBe("Iga3Shiro")
		-- 版は部品の並びを変えたら上げる。プレースへ置いた後は、道具（tools/place/iga3_kukaku.luau）で置き直す
		expect(Iga3Shiro.VERSION).toBe("2026-12-06.4")
	end
)

test(
	"伊賀2 の新しい配置の城の欄は、伊賀2 の城の部品の表。プレースに置いた城の名前と印は変えない",
	function()
		expect(Stages.shiroOf("Iga2Shin")).toBe("Iga2ShinShiro")
		local hyo = ShiroHyo.get(Stages.shiroOf("Iga2Shin"))
		expect(hyo).toBe(Iga2ShinShiro :: any)
		-- プレースの Workspace.Stages.Iga2Shin.Shiro に、印 Iga2ShinShiro（値は版）つきで置いてある。名前か印が変わると、
		-- サーバーが無視するか 2 つ目を作る
		expect(Iga2ShinShiro.FOLDER).toBe("Shiro")
		expect(Iga2ShinShiro.MARK).toBe("Iga2ShinShiro")
		-- 版は部品の並びを変えたら上げる（2026-12-03 の炎上の手直し #253）。サーバーは版を照らさない: プレースに区画があれば、
		-- 置いてある城（前の版 2026-11-27.1 でも）をそのまま使い、警告も組み直しもしない。プレースの城は道具で置き直す
		expect(Iga2ShinShiro.VERSION).toBe("2026-12-05.1")
	end
)

test(
	"ステージの定義に城の欄が無いステージ・無いステージ ID では、部品の表が引けない（サーバーは組まない）",
	function()
		local nashi = 0
		for stageId, stage in Stages.definitions do
			if not stage.shiro then
				nashi += 1
				expect(Stages.shiroOf(stageId)).toBe(nil)
				expect(ShiroHyo.get(Stages.shiroOf(stageId))).toBe(nil)
			end
		end
		expect(nashi >= 1).toBe(true)
		expect(Stages.shiroOf(nil)).toBe(nil)
		expect(Stages.shiroOf("Nowhere")).toBe(nil)
		expect(ShiroHyo.get(nil)).toBe(nil)
		expect(ShiroHyo.get(Stages.shiroOf("Nowhere"))).toBe(nil)
		-- サーバー（KukakuService）は、この引き方で表が引けたステージだけ組む（起動時も窓口も）
		local server = testkit.readFile("src/server/Services/KukakuService.luau") :: string
		expect(string.find(server, "return ShiroHyo.get(Stages.shiroOf(stageId))", 1, true) ~= nil).toBe(true)
		expect(
			string.find(server, 'return 0, "ステージの定義に城の見た目の欄が無い"', 1, true) ~= nil
		).toBe(true)
	end
)

test(
	"検査は、登録簿に無い名前・欄の足りない表・配置の構成の無いステージを見つける（仮のステージ ID と仮の表）",
	function()
		-- 仮のステージ ID（本物の表にステージを足さない）
		local KARI = "ShiroHyoKariStage"
		expect(Stages.get(KARI)).toBe(nil)
		-- 登録簿に無い名前
		local nai = shiroOf()
		nai[KARI] = "NaiShiro"
		expect(ShiroHyo.get("NaiShiro")).toBe(nil)
		expect(ShiroHyo.check(nai, haichiOf)).toEqual({
			`{KARI} の城の見た目の部品の表 NaiShiro が登録簿（ShiroHyo.luau）に無い`,
		})
		-- 登録簿にある名前でも、配置の構成（門）の無いステージでは部品の並びが作れない
		local haichiNashi = shiroOf()
		haichiNashi[KARI] = "Iga2ShinShiro"
		expect(ShiroHyo.check(haichiNashi, haichiOf)).toEqual({
			`{KARI} の配置の構成から、城の部品の表 Iga2ShinShiro の読む形を作れない`,
		})
		-- 仮のステージに伊賀2 の配置を渡せば、同じ表で作れる（表はステージに縛られない）
		expect(ShiroHyo.check(haichiNashi, function(stageId)
			return Haichi.definitions[if stageId == KARI then "Iga2Shin" else stageId]
		end)).toEqual({})
		-- 欄の足りない表（仮の登録簿）
		local toroku = {
			Iga2ShinShiro = Iga2ShinShiro,
			Iga3Shiro = Iga3Shiro,
			KariShiro = { FOLDER = "KariShiro", MARK = "", VERSION = "kari.1", HIRATAI = 0.5, BUHIN_MAX = 10 },
		}
		expect(ShiroHyo.check(shiroOf(), haichiOf, toroku)).toEqual({
			"城の部品の表 KariShiro に欄 MARK・takasaOf・koseiOf・buhinOf が無い",
		})
		-- 部品の数の上限を超える表（仮の登録簿。伊賀2 の表の上限だけを下げた写し）
		local semai = table.clone(Iga2ShinShiro) :: any
		semai.BUHIN_MAX = 10
		local problems = ShiroHyo.check(shiroOf(), haichiOf, { Iga2ShinShiro = semai, Iga3Shiro = Iga3Shiro })
		expect(#problems).toBe(1)
		expect(string.find(problems[1], "上限 10", 1, true) ~= nil).toBe(true)
	end
)
