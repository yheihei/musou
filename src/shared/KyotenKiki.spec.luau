--!strict
local Config = require("./Config")
local Haichi = require("./Haichi")
local KyotenKiki = require("./KyotenKiki")
local Moji = require("./Moji")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local PARAMS: KyotenKiki.Params = {
	Dasu = true,
	CheckInterval = 0.5,
	Tsuzuku = 4,
	TaikyuRate = 0.75,
	SerifuMachi = 10,
	Matomeru = false,
	MatomeMachi = 2.5,
	Taisho = { Iga1 = { "Chikurin", "Kawabe" } },
}

local function hyohon(rate: number, kogeki: boolean, gun: string?): KyotenKiki.Hyohon
	return { gun = (gun or "Mikatagun") :: any, taikyuRate = rate, kogeki = kogeki }
end

-- 同じ標本を dt 秒おきに kai 回渡し、案内を出した回（1 始まり）を返す
local function nagasu(jotai: KyotenKiki.Jotai, h: KyotenKiki.Hyohon, kai: number, kasanaru: boolean?): { number }
	local deta = {}
	for i = 1, kai do
		if KyotenKiki.susumeru(jotai, h, 0.5, kasanaru == true, "Mikatagun", PARAMS) then
			table.insert(deta, i)
		end
	end
	return deta
end

test("既定は出さず、まとめない", function()
	expect(Config.KyotenKiki.Dasu).toBe(false)
	expect(Config.KyotenKiki.Matomeru).toBe(false)
	-- 集め待ちは、危険が続く秒より短い（初報を大きく遅らせない）
	expect(Config.KyotenKiki.MatomeMachi > 0).toBe(true)
	expect(Config.KyotenKiki.MatomeMachi < Config.KyotenKiki.Tsuzuku).toBe(true)
end)

test("対象は伊賀1の竹林と川辺だけで、配置にある味方軍の通常拠点", function()
	expect(KyotenKiki.taishoOf("Iga1")).toEqual({ "Chikurin", "Kawabe" })
	expect(KyotenKiki.taishoOf("Test")).toEqual({})
	expect(KyotenKiki.taishoOf(nil)).toEqual({})
	for stageId, ids in Config.KyotenKiki.Taisho do
		local haichi = Haichi.get(stageId)
		expect(haichi ~= nil).toBe(true)
		for _, id in ids do
			local found = nil
			for _, kyoten in (haichi :: any).kyoten do
				if kyoten.id == id then
					found = kyoten
				end
			end
			expect(found ~= nil).toBe(true)
			expect((found :: any).gun).toBe("Mikatagun")
			expect((found :: any).honjin).toBe(false)
		end
	end
end)

test("危険は、自分の軍の拠点で攻める軍がいて耐久が割合以下", function()
	expect(KyotenKiki.kikenKa(hyohon(0.75, true), "Mikatagun", PARAMS)).toBe(true)
	expect(KyotenKiki.kikenKa(hyohon(0.76, true), "Mikatagun", PARAMS)).toBe(false)
	expect(KyotenKiki.kikenKa(hyohon(0.2, false), "Mikatagun", PARAMS)).toBe(false)
	expect(KyotenKiki.kikenKa(hyohon(0.2, true, "Tekigun"), "Mikatagun", PARAMS)).toBe(false)
	expect(KyotenKiki.kikenKa({ gun = nil, taikyuRate = 0.2, kogeki = true }, "Mikatagun", PARAMS)).toBe(false)
end)

test("危険が続いた秒に届いたときに1回だけ出す", function()
	local jotai = KyotenKiki.new()
	-- 最初の標本は 0 秒。0.5 秒おきで 4 秒に届くのは 9 回目
	expect(nagasu(jotai, hyohon(0.5, true), 20)).toEqual({ 9 })
	expect(jotai.sunda).toBe(true)
	-- 危険が切れて戻っても、もう出さない
	nagasu(jotai, hyohon(1, false), 3)
	expect(nagasu(jotai, hyohon(0.1, true), 20)).toEqual({})
end)

test("軽い接触と点滅では出さず、切れたら数え直す", function()
	local jotai = KyotenKiki.new()
	for _ = 1, 5 do
		expect(nagasu(jotai, hyohon(0.5, true), 8)).toEqual({})
		expect(jotai.tsuzuki).toBe(3.5)
		expect(nagasu(jotai, hyohon(0.5, false), 1)).toEqual({})
		expect(jotai.tsuzuki).toBe(0)
	end
	-- 耐久が割合より上の間は、攻める軍が居座っても数えない
	expect(nagasu(jotai, hyohon(0.9, true), 40)).toEqual({})
	expect(jotai.tsuzuki).toBe(0)
	expect(jotai.sunda).toBe(false)
	expect(nagasu(jotai, hyohon(0.5, true), 9)).toEqual({ 9 })
end)

test("自分の軍の拠点でない間は出さず、取り返した後は出せる", function()
	local jotai = KyotenKiki.new()
	nagasu(jotai, hyohon(0.5, true), 8)
	expect(nagasu(jotai, hyohon(1, true, "Tekigun"), 40)).toEqual({})
	expect(jotai.tsuzuki).toBe(0)
	expect(nagasu(jotai, hyohon(0.5, true), 9)).toEqual({ 9 })
end)

test("台詞と重なる間は保留し、明けてから出す", function()
	expect(KyotenKiki.kasanaruKa(nil, PARAMS)).toBe(false)
	expect(KyotenKiki.kasanaruKa(0, PARAMS)).toBe(true)
	expect(KyotenKiki.kasanaruKa(9.9, PARAMS)).toBe(true)
	expect(KyotenKiki.kasanaruKa(10, PARAMS)).toBe(false)

	local jotai = KyotenKiki.new()
	expect(nagasu(jotai, hyohon(0.5, true), 15, true)).toEqual({})
	expect(jotai.sunda).toBe(false)
	-- 9 回目から 15 回目までの 7 回を保留した
	expect(jotai.horyu).toBe(3.5)
	expect(nagasu(jotai, hyohon(0.5, true), 3)).toEqual({ 1 })

	-- 保留の間に危険が切れたら数え直す
	local kireta = KyotenKiki.new()
	nagasu(kireta, hyohon(0.5, true), 15, true)
	nagasu(kireta, hyohon(0.5, false), 1, true)
	expect(kireta.horyu).toBe(0)
	expect(nagasu(kireta, hyohon(0.5, true), 8)).toEqual({})
end)

test("文は拠点の名前と救援だけ", function()
	expect(KyotenKiki.titleOf("竹林")).toBe("竹林が危ない！ 救援を")
	expect(KyotenKiki.titleOf("川辺")).toBe("川辺が危ない！ 救援を")
end)

-- まとめる比較案（#134 の PM判断 2026-11-15 13:45）
local MATOME: KyotenKiki.Params = table.clone(PARAMS)
MATOME.Matomeru = true
local IDS = { "Chikurin", "Kawabe" }

type Kikan = { kara: number, made: number? }
type Nagare = { [string]: { Kikan } }
type Deta = { kai: number, ids: { string }, machi: number }

local function naka(kikan: { Kikan }?, t: number): boolean
	for _, k in kikan or {} do
		if t >= k.kara and (k.made == nil or t < k.made) then
			return true
		end
	end
	return false
end

-- 拠点ごとの危険な間（秒）と、台詞と重なる間（秒）で、dt 秒おきに owari 秒まで流す。
-- 出した案内を「何回目の標本か（0 始まり）・拠点・待った秒」で返す
local function nagasuMina(
	params: KyotenKiki.Params,
	nagare: Nagare,
	owari: number,
	serifu: Kikan?,
	dt: number?
): ({ Deta }, { [string]: KyotenKiki.Jotai })
	local d = dt or 0.5
	local matome = KyotenKiki.newMatome()
	local jotaiOf = {}
	for _, id in IDS do
		jotaiOf[id] = KyotenKiki.new()
	end
	local deta: { Deta } = {}
	local kai = 0
	while kai * d <= owari do
		local t = kai * d
		local hyohonOf = {}
		for _, id in IDS do
			hyohonOf[id] = hyohon(0.5, naka(nagare[id], t))
		end
		local kasanaru = serifu ~= nil and naka({ serifu }, t)
		for _, annai in KyotenKiki.susumeruMina(matome, IDS, jotaiOf, hyohonOf, d, kasanaru, "Mikatagun", params) do
			table.insert(deta, { kai = kai, ids = annai.ids, machi = annai.machi })
		end
		kai += 1
	end
	return deta, jotaiOf
end

test("まとめ: 単独の拠点は待たずに出す", function()
	local deta = nagasuMina(MATOME, { Kawabe = { { kara = 10 } } }, 30)
	-- 10 秒に危険、4 秒続いた 14 秒（28 回目）
	expect(deta).toEqual({ { kai = 28, ids = { "Kawabe" }, machi = 0 } })
end)

test("まとめ: 2 秒ほどの差なら、1件目を待たせて表の順の1件にまとめる", function()
	-- 川辺が先（実測と同じ向き）。川辺は 14 秒に出せて、竹林が 16 秒に届くまで 2 秒待つ
	local deta, jotaiOf = nagasuMina(MATOME, { Kawabe = { { kara = 10 } }, Chikurin = { { kara = 12 } } }, 40)
	expect(deta).toEqual({ { kai = 32, ids = { "Chikurin", "Kawabe" }, machi = 2 } })
	expect(jotaiOf.Chikurin.sunda).toBe(true)
	expect(jotaiOf.Kawabe.sunda).toBe(true)
	-- 竹林が先で、差が集め待ちの上限ちょうどでも同じ1件
	expect((nagasuMina(MATOME, { Chikurin = { { kara = 10 } }, Kawabe = { { kara = 12.5 } } }, 40))).toEqual({
		{ kai = 33, ids = { "Chikurin", "Kawabe" }, machi = 2.5 },
	})
	-- 同時なら待ちは 0
	expect((nagasuMina(MATOME, { Chikurin = { { kara = 10 } }, Kawabe = { { kara = 10 } } }, 40))).toEqual({
		{ kai = 28, ids = { "Chikurin", "Kawabe" }, machi = 0 },
	})
end)

test("まとめ: 見る間隔が半端（0.52 秒）でも、2.1 秒差は1件にまとめる", function()
	local nagare: Nagare = { Kawabe = { { kara = 63.6 - 4 } }, Chikurin = { { kara = 65.7 - 4 } } }
	local deta = nagasuMina(MATOME, nagare, 90, nil, 0.52)
	expect(#deta).toBe(1)
	expect(deta[1].ids).toEqual({ "Chikurin", "Kawabe" })
	expect(deta[1].machi <= MATOME.MatomeMachi + 0.52).toBe(true)
end)

test("まとめ: 間隔が集め待ちより長ければ、待たずに別件で出す", function()
	-- 竹林は 3 秒後。川辺が出せる 14 秒に竹林は残り 3 秒で、待たない
	expect((nagasuMina(MATOME, { Kawabe = { { kara = 10 } }, Chikurin = { { kara = 13 } } }, 40))).toEqual({
		{ kai = 28, ids = { "Kawabe" }, machi = 0 },
		{ kai = 34, ids = { "Chikurin" }, machi = 0 },
	})
	-- 出した後に危険になった拠点も別件（出した案内は差し替えない）
	expect((nagasuMina(MATOME, { Kawabe = { { kara = 10 } }, Chikurin = { { kara = 30 } } }, 40))).toEqual({
		{ kai = 28, ids = { "Kawabe" }, machi = 0 },
		{ kai = 68, ids = { "Chikurin" }, machi = 0 },
	})
end)

test("まとめ: 待つ間に相手の危険が切れたら、待ちをやめて1件目だけを出す", function()
	-- 竹林は 12 秒に危険、15 秒に切れる。川辺は 14 秒から待ち、15 秒に数え中の拠点が無くなって出す
	local nagare: Nagare = { Kawabe = { { kara = 10 } }, Chikurin = { { kara = 12, made = 15 } } }
	local deta, jotaiOf = nagasuMina(MATOME, nagare, 40)
	expect(deta).toEqual({ { kai = 30, ids = { "Kawabe" }, machi = 1 } })
	expect(jotaiOf.Chikurin.sunda).toBe(false)
end)

test(
	"まとめ: 待つ間に相手が切れてすぐ戻っても、1件目は切れた時点で出し、相手は別件",
	function()
		-- 竹林は 15 秒に切れて 15.5 秒にまた危険（0 から数え直し）。川辺は 14 秒から待ち、15 秒に単独で出す
		local nagare: Nagare = {
			Kawabe = { { kara = 10 } },
			Chikurin = { { kara = 12, made = 15 }, { kara = 15.5 } },
		}
		expect((nagasuMina(MATOME, nagare, 40))).toEqual({
			{ kai = 30, ids = { "Kawabe" }, machi = 1 },
			{ kai = 39, ids = { "Chikurin" }, machi = 0 },
		})
	end
)

test("まとめ: 待ちは集め待ちの上限まで。後から数え始めた拠点は待たない", function()
	-- 3 拠点。A は 14 秒に出せる。B（12 秒から）を待つ間、B が 15 秒に切れるのと同時に C が数え始める。
	-- C は上限までに届かないので、A は 14 + 2.5 秒で単独、C は 19 秒に別件
	local ids = { "A", "B", "C" }
	local matome = KyotenKiki.newMatome()
	local jotaiOf = { A = KyotenKiki.new(), B = KyotenKiki.new(), C = KyotenKiki.new() }
	local deta: { Deta } = {}
	for kai = 0, 60 do
		local t = kai * 0.5
		local hyohonOf = {
			A = hyohon(0.5, t >= 10),
			B = hyohon(0.5, t >= 12 and t < 15),
			C = hyohon(0.5, t >= 15),
		}
		for _, annai in KyotenKiki.susumeruMina(matome, ids, jotaiOf, hyohonOf, 0.5, false, "Mikatagun", MATOME) do
			table.insert(deta, { kai = kai, ids = annai.ids, machi = annai.machi })
		end
	end
	expect(deta).toEqual({
		{ kai = 33, ids = { "A" }, machi = 2.5 },
		{ kai = 38, ids = { "C" }, machi = 0 },
	})
end)

test("まとめ: 待つ間に1件目の危険が切れたら、出さずに数え直す", function()
	local nagare: Nagare = { Kawabe = { { kara = 10, made = 15 } }, Chikurin = { { kara = 12 } } }
	local deta, jotaiOf = nagasuMina(MATOME, nagare, 40)
	-- 川辺は 14 秒から待ち、15 秒に切れる。竹林は 16 秒に単独で出す
	expect(deta).toEqual({ { kai = 32, ids = { "Chikurin" }, machi = 0 } })
	expect(jotaiOf.Kawabe.sunda).toBe(false)
	expect(jotaiOf.Kawabe.tsuzuki).toBe(0)
end)

test("まとめ: 門前の台詞が先なら、保留が明けたときに1件にまとめる", function()
	-- 台詞は 13〜23 秒。川辺は 14 秒、竹林は 18 秒に出せるが保留し、23 秒に1件で出す（集め待ちは無し）
	local nagare: Nagare = { Kawabe = { { kara = 10 } }, Chikurin = { { kara = 14 } } }
	local deta, jotaiOf = nagasuMina(MATOME, nagare, 40, { kara = 13, made = 23 })
	expect(deta).toEqual({ { kai = 46, ids = { "Chikurin", "Kawabe" }, machi = 0 } })
	expect(jotaiOf.Kawabe.horyu).toBe(9)
	expect(jotaiOf.Chikurin.horyu).toBe(5)
	-- 集め待ちの途中で台詞が来ても、明けたときに1件
	local tochu: Nagare = { Kawabe = { { kara = 10 } }, Chikurin = { { kara = 12 } } }
	expect((nagasuMina(MATOME, tochu, 40, { kara = 15, made = 25 }))).toEqual({
		{ kai = 50, ids = { "Chikurin", "Kawabe" }, machi = 0 },
	})
end)

test(
	"まとめ: 案内が先で台詞が後なら、出した案内はそのままで、後の拠点は明けてから別件",
	function()
		-- 川辺は 14 秒に出す（竹林は残り 3 秒で待たない）。台詞は 15〜25 秒。竹林は 17 秒に出せるが 25 秒まで保留
		local nagare: Nagare = { Kawabe = { { kara = 10 } }, Chikurin = { { kara = 13 } } }
		expect((nagasuMina(MATOME, nagare, 40, { kara = 15, made = 25 }))).toEqual({
			{ kai = 28, ids = { "Kawabe" }, machi = 0 },
			{ kai = 50, ids = { "Chikurin" }, machi = 0 },
		})
	end
)

test("まとめ: 旗が切なら、拠点ごとの susumeru と同じ時刻に1件ずつ出す", function()
	local nagareList: { Nagare } = {
		{ Kawabe = { { kara = 10 } } },
		{ Kawabe = { { kara = 10 } }, Chikurin = { { kara = 12 } } },
		{ Kawabe = { { kara = 10 } }, Chikurin = { { kara = 10 } } },
		{ Kawabe = { { kara = 10, made = 15 } }, Chikurin = { { kara = 12 } } },
		{ Kawabe = { { kara = 10 } }, Chikurin = { { kara = 30 } } },
	}
	local serifuList: { Kikan | false } = { false, { kara = 13, made = 23 }, { kara = 15, made = 25 } }
	local kazu = 0
	for _, nagare in nagareList do
		for _, serifu in serifuList do
			local s: Kikan? = if serifu then serifu else nil
			local deta, jotaiOf = nagasuMina(PARAMS, nagare, 40, s)
			-- 拠点ごとに今までの susumeru で流した結果
			local moto: { Deta } = {}
			local motoJotai = { Chikurin = KyotenKiki.new(), Kawabe = KyotenKiki.new() }
			for kai = 0, 80 do
				local t = kai * 0.5
				local kasanaru = s ~= nil and naka({ s }, t)
				for _, id in IDS do
					local h = hyohon(0.5, naka(nagare[id], t))
					if KyotenKiki.susumeru(motoJotai[id], h, 0.5, kasanaru, "Mikatagun", PARAMS) then
						table.insert(moto, { kai = kai, ids = { id }, machi = 0 })
					end
				end
			end
			expect(deta).toEqual(moto)
			expect(jotaiOf).toEqual(motoJotai)
			kazu += #deta
		end
	end
	expect(kazu > 0).toBe(true)
	-- 2 秒差は2件のまま
	expect(#(nagasuMina(PARAMS, { Kawabe = { { kara = 10 } }, Chikurin = { { kara = 12 } } }, 40))).toBe(2)
end)

test("まとめた文は拠点の名前を「・」でつなぎ、1つなら単独の文と同じ", function()
	expect(KyotenKiki.matomeTitleOf({ "竹林", "川辺" })).toBe("竹林・川辺が危ない！ 救援を")
	expect(KyotenKiki.matomeTitleOf({ "川辺" })).toBe(KyotenKiki.titleOf("川辺"))
	expect(KyotenKiki.isshoToText({ "Kawabe" })).toBe("Kawabe")
	expect(KyotenKiki.isshoToText({})).toBe("")
	expect(KyotenKiki.isshoFromText("Kawabe,Mori")).toEqual({ "Kawabe", "Mori" })
	expect(KyotenKiki.isshoFromText("")).toEqual({})
	expect(KyotenKiki.isshoFromText(nil)).toEqual({})
end)

test("今の言語が en なら、拠点の危機の案内は英語で出る（#392）", function()
	Moji.setGengo("en")
	local ok, err = pcall(function()
		expect(KyotenKiki.titleOf("A")).toBe("A is in danger! Send help")
		expect(KyotenKiki.matomeTitleOf({ "A" })).toBe("A is in danger! Send help")
		expect(KyotenKiki.matomeTitleOf({ "A", "B" })).toBe("A and B are in danger! Send help")
		expect(KyotenKiki.matomeTitleOf({ "A", "B", "C" })).toBe("A, B, C are in danger! Send help")
	end)
	-- ほかの spec は既定の ja で走る
	Moji.setGengo(Moji.KITEI)
	if not ok then
		error(err, 0)
	end
end)
