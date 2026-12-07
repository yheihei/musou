--!strict
local Moji = require("./Moji")
local MojiHyo = require("./MojiHyo")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- 試しの表（言語 → キー → 文）
local SHIKEN: Moji.Data = {
	ja = {
		["Shiken.Dochira"] = "どちらにもある",
		["Shiken.JaDake"] = "日本語にだけある",
		["Shiken.Stage"] = "第{order}ステージ　{stage}",
		["Shiken.Zoen"] = "{name}の増援",
	},
	en = {
		["Shiken.Dochira"] = "In both",
		["Shiken.EnDake"] = "English only",
		["Shiken.Stage"] = "{stage} (Stage {order})",
		["Shiken.Zoen"] = "Reinforcements for {name}",
	},
}

-- 表・warn の口・今の言語を替えて fn を呼び、終わったら（失敗しても）元へ戻す。ほかの spec は ja の既定のまま走る。
-- 返すのは出た warn の並び
local function tameshi(fn: () -> ()): { string }
	local deta: { string } = {}
	Moji.setHyo(Moji.jimaeOf(SHIKEN))
	Moji.setWarn(function(message: string)
		table.insert(deta, message)
	end)
	Moji.wasureru()
	local ok, err = pcall(fn)
	Moji.setHyo(nil)
	Moji.setWarn(nil)
	Moji.wasureru()
	Moji.setGengo(Moji.KITEI)
	if not ok then
		error(err, 0)
	end
	return deta
end

test("言語は、上書きが無ければ Roblox の言語が日本語なら ja、それ以外は en", function()
	local hyo: { { any } } = {
		{ "ja", "ja" },
		{ "ja-jp", "ja" },
		{ "ja-JP", "ja" },
		{ "JA_JP", "ja" },
		{ "ja_jp", "ja" },
		{ "en-us", "en" },
		{ "en", "en" },
		{ "ko-kr", "en" },
		{ "zh-cn", "en" },
		-- ja で始まるだけの別の言語（ジャワ語の jv、仮の jax）は日本語にしない
		{ "jv-id", "en" },
		{ "jax", "en" },
		{ "", "en" },
	}
	for _, gyo in hyo do
		expect(Moji.gengoOf(gyo[1], nil)).toBe(gyo[2])
		expect(Moji.gengoOf(gyo[1], "auto")).toBe(gyo[2])
	end
	-- 言語が読めない時は en
	expect(Moji.gengoOf(nil, nil)).toBe("en")
	expect(Moji.gengoOf(1, nil)).toBe("en")
end)

test(
	"言語の上書き（窓口の SetGengo）は Roblox の言語より先。読めない値は上書きなしと同じ",
	function()
		expect(Moji.gengoOf("ja-jp", "en")).toBe("en")
		expect(Moji.gengoOf("en-us", "ja")).toBe("ja")
		expect(Moji.gengoOf(nil, "ja")).toBe("ja")
		expect(Moji.gengoOf("ja-jp", "EN")).toBe("en")
		for _, uwagaki in { "auto", "Auto", "fr", "", 1, true } :: { any } do
			expect(Moji.gengoOf("ja-jp", uwagaki)).toBe("ja")
			expect(Moji.gengoOf("en-us", uwagaki)).toBe("en")
		end
	end
)

test("窓口の言語の指定は ja・en・auto（大文字と小文字は問わない）", function()
	expect(Moji.parseUwagaki("ja")).toBe("ja")
	expect(Moji.parseUwagaki("EN")).toBe("en")
	expect(Moji.parseUwagaki("Auto")).toBe("auto")
	for _, value in { "jp", "english", "", 1, true, {} } :: { any } do
		expect(Moji.parseUwagaki(value)).toBe(nil)
	end
	expect(Moji.parseUwagaki(nil)).toBe(nil)
end)

test("キーから日本語と英語の文が引ける", function()
	local deta = tameshi(function()
		expect(Moji.hiku("ja", "Shiken.Dochira")).toBe("どちらにもある")
		expect(Moji.hiku("en", "Shiken.Dochira")).toBe("In both")
	end)
	expect(#deta).toBe(0)
end)

test("差込は名前で埋めるので、日本語と英語で語順が違ってよい", function()
	tameshi(function()
		local vars = { order = 3, stage = "甲賀の城" }
		expect(Moji.hiku("ja", "Shiken.Stage", vars)).toBe("第3ステージ　甲賀の城")
		expect(Moji.hiku("en", "Shiken.Stage", vars)).toBe("甲賀の城 (Stage 3)")
		expect(Moji.hiku("ja", "Shiken.Zoen", { name = "令" })).toBe("令の増援")
		expect(Moji.hiku("en", "Shiken.Zoen", { name = "Rei" })).toBe("Reinforcements for Rei")
	end)
end)

test("渡されなかった差込は {name} のまま残し、余った値は捨てる", function()
	tameshi(function()
		expect(Moji.hiku("ja", "Shiken.Stage", { order = 1 })).toBe("第1ステージ　{stage}")
		expect(Moji.hiku("ja", "Shiken.Stage")).toBe("第{order}ステージ　{stage}")
		expect(Moji.hiku("ja", "Shiken.Dochira", { name = "余り" })).toBe("どちらにもある")
	end)
end)

test("差込の値の % と {} は、そのまま文字として出す", function()
	expect(Moji.sashikomu("{a} と {b}", { a = "100%", b = "%1" })).toBe("100% と %1")
	-- 埋めた値の中の {name} をもう一度埋めない
	expect(Moji.sashikomu("{a}{b}", { a = "{b}", b = "x" })).toBe("{b}x")
	expect(Moji.sashikomu("{time}", { time = "0:05" })).toBe("0:05")
	expect(Moji.sashikomu("値なし", nil)).toBe("値なし")
end)

test("表に無いキーは、英語の表 → 日本語の表 → キーそのもの の順で落とす", function()
	local deta = tameshi(function()
		-- 英語に無ければ日本語の文
		expect(Moji.hiku("en", "Shiken.JaDake")).toBe("日本語にだけある")
		-- 日本語に無ければ英語の文
		expect(Moji.hiku("ja", "Shiken.EnDake")).toBe("English only")
		-- どちらにも無ければキーそのもの（画面を空にしない）
		expect(Moji.hiku("en", "Shiken.Nai")).toBe("Shiken.Nai")
		expect(Moji.hiku("ja", "Shiken.Nai2")).toBe("Shiken.Nai2")
	end)
	expect(#deta).toBe(4)
end)

test("落とした文にも差込を埋める", function()
	tameshi(function()
		expect(Moji.hiku("en", "Shiken.Nai {name}", { name = "x" })).toBe("Shiken.Nai x")
	end)
end)

test("表に無いキーの warn は、同じキーで 1 回だけ出す", function()
	local deta = tameshi(function()
		for _ = 1, 5 do
			Moji.hiku("en", "Shiken.JaDake")
			Moji.hiku("en", "Shiken.Nai")
		end
		-- 表にあるキーでは出さない
		Moji.hiku("en", "Shiken.Dochira")
		Moji.hiku("ja", "Shiken.Dochira")
	end)
	expect(#deta).toBe(2)
	expect(string.find(deta[1], "Shiken.JaDake", 1, true) ~= nil).toBe(true)
	expect(string.find(deta[2], "Shiken.Nai", 1, true) ~= nil).toBe(true)
end)

test("今の言語の既定は ja（サーバーと Lune のテストはこのまま）", function()
	expect(Moji.KITEI).toBe("ja")
	expect(Moji.gengo()).toBe("ja")
end)

test("get は今の言語で引き、setGengo は変わった時だけ true を返す", function()
	tameshi(function()
		expect(Moji.get("Shiken.Dochira")).toBe("どちらにもある")
		expect(Moji.setGengo("ja")).toBe(false)
		expect(Moji.setGengo("en")).toBe(true)
		expect(Moji.gengo()).toBe("en")
		expect(Moji.get("Shiken.Dochira")).toBe("In both")
		expect(Moji.get("Shiken.Zoen", { name = "Rei" })).toBe("Reinforcements for Rei")
		expect(Moji.setGengo("en")).toBe(false)
	end)
	-- 試した後は既定へ戻っている
	expect(Moji.gengo()).toBe("ja")
end)

test("表を引く口は差し替えられる（呼ぶ側は変わらない）", function()
	local yobareta: { string } = {}
	Moji.setHyo({
		hiku = function(gengo: Moji.Gengo, key: string): string?
			table.insert(yobareta, `{gengo}:{key}`)
			return if gengo == "en" then `<{key}>` else nil
		end,
	})
	local ok, err = pcall(function()
		expect(Moji.hiku("en", "Result.Headline.Victory")).toBe("<Result.Headline.Victory>")
	end)
	Moji.setHyo(nil)
	if not ok then
		error(err, 0)
	end
	expect(yobareta).toEqual({ "en:Result.Headline.Victory" })
	-- 戻した後は自前の表
	expect(Moji.hiku("en", "Result.Headline.Victory")).toBe("Victory")
end)

-- 文の中の差込の名前（並べ替えた並び）
local function sashikomiOf(bun: string): { string }
	local names: { string } = {}
	for name in string.gmatch(bun, "{([%w_]+)}") do
		table.insert(names, name)
	end
	table.sort(names)
	return names
end

test("自前の表は、ja と en でキーの集合と差込の名前がそろっている", function()
	local kazu = 0
	for key, bun in MojiHyo.ja do
		kazu += 1
		local eigo = MojiHyo.en[key]
		if eigo == nil then
			error(`{key} が en の表に無い`, 0)
		end
		if #bun == 0 or #eigo == 0 then
			error(`{key} の文が空`, 0)
		end
		expect(sashikomiOf(eigo)).toEqual(sashikomiOf(bun))
	end
	for key in MojiHyo.en do
		if MojiHyo.ja[key] == nil then
			error(`{key} が ja の表に無い`, 0)
		end
	end
	expect(kazu > 0).toBe(true)
end)

test(
	"自前の表のキーは、画面.部品 か データ.ID.項目 の形（英数字を . でつなぐ）",
	function()
		for key in MojiHyo.ja do
			if string.match(key, "^%u%w*%.[%w%.]*%w$") == nil then
				error(`{key} の形が違う`, 0)
			end
		end
	end
)

test(
	"リザルトの見出しと経過時間は、日本語で移す前と同じ文、英語で英訳案の文",
	function()
		expect(Moji.hiku("ja", "Result.Headline.Victory")).toBe("勝利")
		expect(Moji.hiku("ja", "Result.Headline.Defeat")).toBe("敗北")
		expect(Moji.hiku("ja", "Result.Elapsed", { time = "12:34" })).toBe("経過時間　12:34")
		expect(Moji.hiku("en", "Result.Headline.Victory")).toBe("Victory")
		expect(Moji.hiku("en", "Result.Headline.Defeat")).toBe("Defeat")
		expect(Moji.hiku("en", "Result.Elapsed", { time = "12:34" })).toBe("Time  12:34")
	end
)
