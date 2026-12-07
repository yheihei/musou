--!strict
local Config = require("./Config")
local Dankai = require("./Dankai")
local Haichi = require("./Haichi")
local OiteMugen = require("./OiteMugen")
local RaishuNotice = require("./RaishuNotice")
local Moji = require("./Moji")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

test(
	"伊賀2 の無限の追手の出撃は「八の砦から増援が来襲！」（拠点の名前は配置から引く。#330）",
	function()
		local teigi = OiteMugen.teigiOf("Iga2Shin") :: Dankai.OiteMugen
		expect(RaishuNotice.kyotenMeiOf("Iga2Shin", teigi.kyoten)).toBe("八の砦")
		local notice = RaishuNotice.of("Iga2Shin", teigi.kyoten, "Tekigun", nil) :: RaishuNotice.Notice
		-- 名前は名前の符号で送り（#392）、受けた画面が今の言語の名前に解く（yomu）
		expect(notice.name).toBe(RaishuNotice.kyotenFugoOf("Iga2Shin", teigi.kyoten))
		expect(RaishuNotice.yomu(notice)).toEqual({ kyoten = "Toride8", name = "八の砦", gun = "Tekigun" })
		expect(RaishuNotice.titleOf(notice)).toBe("八の砦から増援が来襲！")
	end
)

test(
	"無限の追手の表のあるどのステージも、出撃する拠点の名前を引けて、枠の軍は相手の軍（名の無い追手も名のある追手も知らせを送る）",
	function()
		local kazu = 0
		for stageId, teigi in Dankai.definitions do
			local oite = teigi.oiteMugen
			if oite then
				kazu += 1
				local name = RaishuNotice.kyotenMeiOf(stageId, oite.kyoten)
				expect(type(name) == "string" and #(name :: string) > 0).toBe(true)
				local hyo = OiteMugen.wakuOf(stageId) :: OiteMugen.WakuHyo
				expect(#hyo.mumei + #hyo.namae > 0).toBe(true)
				for _, narabi in { hyo.mumei, hyo.namae } do
					for _, waku in narabi do
						expect(RaishuNotice.okuruKa(waku.gun, "Mikatagun")).toBe(true)
						expect(RaishuNotice.of(stageId, oite.kyoten, waku.gun, nil) ~= nil).toBe(true)
					end
				end
			end
		end
		expect(kazu >= 1).toBe(true)
	end
)

test("拠点の名前は、ステージごとの配置の name をそのまま使う", function()
	for _, stageId in { "Iga1", "Iga2Shin", "Iga3", "Test" } do
		local haichi = Haichi.get(stageId) :: Haichi.Haichi
		for _, kyoten in haichi.kyoten do
			expect(RaishuNotice.kyotenMeiOf(stageId, kyoten.id)).toBe(kyoten.name)
		end
	end
	expect(RaishuNotice.titleOf(RaishuNotice.of("Iga1", "Fumoto", "Tekigun", nil) :: RaishuNotice.Notice)).toBe(
		"峠のふもとから増援が来襲！"
	)
end)

test("配置か拠点が無ければ知らせを作らない（拠点 ID を画面に出さない）", function()
	expect(RaishuNotice.kyotenMeiOf("Nai", "Toride8")).toBe(nil)
	expect(RaishuNotice.kyotenMeiOf("Iga2Shin", "Nai")).toBe(nil)
	expect(RaishuNotice.of("Nai", "Toride8", "Tekigun", nil)).toBe(nil)
	expect(RaishuNotice.of("Iga2Shin", "Nai", "Tekigun", nil)).toBe(nil)
end)

test("送るのは相手の軍の出撃だけ", function()
	expect(RaishuNotice.okuruKa("Tekigun", "Mikatagun")).toBe(true)
	expect(RaishuNotice.okuruKa("Mikatagun", "Tekigun")).toBe(true)
	expect(RaishuNotice.okuruKa("Mikatagun", "Mikatagun")).toBe(false)
	expect(RaishuNotice.okuruKa("Nai", "Mikatagun")).toBe(false)
end)

test("出撃に付けた台詞の ID を添える（伊賀2 は狐白の一言）", function()
	local teigi = OiteMugen.teigiOf("Iga2Shin") :: Dankai.OiteMugen
	local serifu = teigi.serifu :: { speaker: string, hyojo: string, id: string }
	expect(serifu.id).toBe("Iga2ShinOiteMugen")
	local notice = RaishuNotice.of("Iga2Shin", teigi.kyoten, "Tekigun", serifu.id) :: RaishuNotice.Notice
	expect(notice.serifu).toBe("Iga2ShinOiteMugen")
	expect(RaishuNotice.isNotice(notice)).toBe(true)
end)

test("台詞の付かない知らせ（名の無い追手）は、届いた時に出す", function()
	expect(RaishuNotice.matsuOf(nil, nil, {}, true, 0, 20)).toBe(false)
	expect(RaishuNotice.matsuOf(nil, "A", { "B" }, true, 0, 20)).toBe(false)
	expect(RaishuNotice.matsuOf(nil, "A", { "B" }, false, 0, 20)).toBe(false)
end)

test("台詞が順番を待っている間は、知らせを持っておく（先に出さない）", function()
	for _, obi in { true, false } do
		expect(RaishuNotice.matsuOf("S", "A", { "B", "S" }, obi, 0, 20)).toBe(true)
		expect(RaishuNotice.matsuOf("S", nil, { "S" }, obi, 19.9, 20)).toBe(true)
	end
end)

test(
	"台詞が出たら、帯を使う画面では帯の待ちへ入れる（その台詞の後に出る）。使わない画面では消えるまで持つ",
	function()
		expect(RaishuNotice.matsuOf("S", "S", {}, true, 1, 20)).toBe(false)
		expect(RaishuNotice.matsuOf("S", "S", { "B" }, true, 1, 20)).toBe(false)
		expect(RaishuNotice.matsuOf("S", "S", {}, false, 1, 20)).toBe(true)
		expect(RaishuNotice.matsuOf("S", "S", { "B" }, false, 1, 20)).toBe(true)
	end
)

test("台詞が消えた・出ずに外れたら出す。上限の秒を超えても出す", function()
	for _, obi in { true, false } do
		expect(RaishuNotice.matsuOf("S", nil, {}, obi, 1, 20)).toBe(false)
		expect(RaishuNotice.matsuOf("S", "B", { "C" }, obi, 1, 20)).toBe(false)
		expect(RaishuNotice.matsuOf("S", "A", { "S" }, obi, 20, 20)).toBe(false)
		expect(RaishuNotice.matsuOf("S", "S", {}, obi, 25, 20)).toBe(false)
	end
end)

test("合図と知らせの形を確かめる", function()
	expect(RaishuNotice.isAizu(RaishuNotice.AIZU)).toBe(true)
	expect(RaishuNotice.isAizu("Gekiha")).toBe(false)
	expect(RaishuNotice.isAizu("Seiatsu")).toBe(false)
	expect(RaishuNotice.isAizu(nil)).toBe(false)
	expect(RaishuNotice.isNotice({ kyoten = "Toride8", name = "八の砦", gun = "Tekigun" })).toBe(true)
	expect(RaishuNotice.isNotice({ kyoten = "Toride8", name = "八の砦", gun = "Tekigun", serifu = "S" })).toBe(true)
	expect(RaishuNotice.isNotice(nil)).toBe(false)
	expect(RaishuNotice.isNotice("八の砦")).toBe(false)
	expect(RaishuNotice.isNotice({ kyoten = "Toride8", name = "", gun = "Tekigun" })).toBe(false)
	expect(RaishuNotice.isNotice({ kyoten = "Toride8", gun = "Tekigun" })).toBe(false)
	expect(RaishuNotice.isNotice({ name = "八の砦", gun = "Tekigun" })).toBe(false)
	expect(RaishuNotice.isNotice({ kyoten = "Toride8", name = "八の砦", gun = "Nai" })).toBe(false)
	expect(RaishuNotice.isNotice({ kyoten = "Toride8", name = "八の砦", gun = "Tekigun", serifu = 1 })).toBe(false)
end)

test("台詞を待つ秒数の上限は、知らせを古くしすぎない長さ（Raishu 節）", function()
	expect(Config.Raishu).toEqual({ SerifuMachiMax = 20 })
	-- 待っている知らせを捨てる秒（KaiwaObi 節の ShiraseMachiMax）より長く、出撃の間隔（OiteMugen 節の Kankaku）より短い
	expect(Config.Raishu.SerifuMachiMax > Config.KaiwaObi.ShiraseMachiMax).toBe(true)
	expect(Config.Raishu.SerifuMachiMax < Config.OiteMugen.Kankaku).toBe(true)
end)

test(
	"今の言語が en なら、来襲の知らせは英語で出る。拠点の名前が符号でも今の言語で解く（#392）",
	function()
		Moji.setGengo("en")
		local ok, err = pcall(function()
			expect(RaishuNotice.titleOf({ kyoten = "A", name = "Gate", gun = "Tekigun" })).toBe(
				"Reinforcements incoming from Gate!"
			)
			local fugo = Moji.fugo("RaishuNotice.Title", { name = "X" })
			expect(RaishuNotice.titleOf({ kyoten = "A", name = fugo, gun = "Tekigun" })).toBe(
				"Reinforcements incoming from Reinforcements incoming from X!!"
			)
		end)
		-- ほかの spec は既定の ja で走る
		Moji.setGengo(Moji.KITEI)
		if not ok then
			error(err, 0)
		end
	end
)
