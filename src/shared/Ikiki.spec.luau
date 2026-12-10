--!strict
local Config = require("./Config")
local Haichi = require("./Haichi")
local Ikiki = require("./Ikiki")
local KaseiJonin = require("./KaseiJonin")
local Stages = require("./Stages")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- Config.luau の値を調整しても変わらないよう、決まりのテストでは決まった値を使う
local PARAMS: Ikiki.Params = { TsukuHankei = 20, TsumariByo = 60 }
local NARABI = { "SakuNaka", "Yagura" }

local function zenbu(_id: string): boolean
	return true
end

-- 将が拠点の着いた内にいるか（naka の拠点だけ）
local function naka(id: string?): (string) -> boolean
	return function(kyoten: string): boolean
		return kyoten == id
	end
end

test(
	"Config の値（仮）: 拠点の中心から 20 の内で着いた、60 秒たっても着かなければ次の行き先へ",
	function()
		expect(Config.Ikiki).toEqual({ TsukuHankei = 20, TsumariByo = 60 })
	end
)

test(
	"配置の欄: 伊賀4 のイチヤだけが中の柵と本山の鉄砲櫓を行き来する（配置の拠点は中の柵）",
	function()
		expect(Ikiki.listOf(Haichi.get("Iga4"))).toEqual({
			{ butai = "TekiIchiya", jonin = "KariIchiya", gun = "Tekigun", tanto = "SakuNaka", narabi = NARABI },
		})
		-- 欄の無い将は今の動き（行き来する将がいない）
		for _, stageId in { "Iga1", "Iga2Shin", "Iga3" } do
			expect(Ikiki.listOf(Haichi.get(stageId))).toEqual({})
		end
		expect(Ikiki.listOf(nil)).toEqual({})
		-- サーバーが読む配置（出撃した人数ぶんの加勢の上忍を足した配置）にも欄が残る
		for _, ninzu in { 1, 4 } do
			expect(Ikiki.listOf(KaseiJonin.haichiOfStage("Iga4", ninzu))).toEqual({
				{ butai = "TekiIchiya", jonin = "KariIchiya", gun = "Tekigun", tanto = "SakuNaka", narabi = NARABI },
			})
		end
	end
)

test(
	"次の行き先: 配置の拠点の次から始め、着くたびに並びを回る。いる拠点を始まりの着いたに数えない",
	function()
		local jotai = Ikiki.new(NARABI, "SakuNaka", 0)
		expect(Ikiki.ikisakiOf(jotai, NARABI, zenbu)).toBe("Yagura")
		-- 中の柵の範囲にいても、行き先（鉄砲櫓）に着くまでは何も起きない
		local kekka, saki = Ikiki.susumeru(jotai, NARABI, zenbu, naka("SakuNaka"), 1, PARAMS)
		expect(kekka).toBe(nil)
		expect(saki).toBe("Yagura")
		-- 鉄砲櫓に着いた → 1 回だけ Tsuita。次は中の柵
		kekka, saki = Ikiki.susumeru(jotai, NARABI, zenbu, naka("Yagura"), 20, PARAMS)
		expect(kekka).toBe("Tsuita")
		expect(saki).toBe("Yagura")
		expect(Ikiki.ikisakiOf(jotai, NARABI, zenbu)).toBe("SakuNaka")
		-- 鉄砲櫓にとどまっている間は、もう着いたに数えない
		kekka = Ikiki.susumeru(jotai, NARABI, zenbu, naka("Yagura"), 21, PARAMS)
		expect(kekka).toBe(nil)
		kekka, saki = Ikiki.susumeru(jotai, NARABI, zenbu, naka("SakuNaka"), 40, PARAMS)
		expect(kekka).toBe("Tsuita")
		expect(saki).toBe("SakuNaka")
		-- 3 つの並びは最後の次が最初
		local mitsu = { "A", "B", "C" }
		local j3 = Ikiki.new(mitsu, "C", 0)
		expect(Ikiki.ikisakiOf(j3, mitsu, zenbu)).toBe("A")
	end
)

test(
	"着いた回数: 往復ごとに中の柵と鉄砲櫓で 1 回ずつ。途中（どちらの範囲にもいない）では数えない",
	function()
		local jotai = Ikiki.new(NARABI, "SakuNaka", 0)
		local tsuita: { string } = {}
		local michi =
			{ nil, "Yagura", "Yagura", nil, nil, "SakuNaka", nil, "Yagura", nil, "SakuNaka", "SakuNaka" } :: { string? }
		for i = 1, 11 do
			local kekka, saki = Ikiki.susumeru(jotai, NARABI, zenbu, naka(michi[i]), i * 5, PARAMS)
			if kekka == "Tsuita" then
				table.insert(tsuita, saki :: string)
			end
		end
		expect(tsuita).toEqual({ "Yagura", "SakuNaka", "Yagura", "SakuNaka" })
	end
)

test(
	"詰まり: 向かい始めから TsumariByo 秒たっても着かなければ、着いたとせずに次の行き先へ",
	function()
		local jotai = Ikiki.new(NARABI, "SakuNaka", 100)
		expect((Ikiki.susumeru(jotai, NARABI, zenbu, naka(nil), 159, PARAMS))).toBe(nil)
		local kekka, saki = Ikiki.susumeru(jotai, NARABI, zenbu, naka(nil), 160, PARAMS)
		expect(kekka).toBe("Tsumari")
		expect(saki).toBe("Yagura")
		expect(Ikiki.ikisakiOf(jotai, NARABI, zenbu)).toBe("SakuNaka")
		-- 次の行き先の時計は詰まった時から数え直す
		expect((Ikiki.susumeru(jotai, NARABI, zenbu, naka(nil), 219, PARAMS))).toBe(nil)
		expect((Ikiki.susumeru(jotai, NARABI, zenbu, naka(nil), 220, PARAMS))).toBe("Tsumari")
		-- 中の柵に立ったまま（交戦・扉の前）詰まりで行き先が中の柵に替わっても、着いたに数えない。一度出て戻ったら着いた
		local tachi = Ikiki.new(NARABI, "SakuNaka", 0)
		expect((Ikiki.susumeru(tachi, NARABI, zenbu, naka("SakuNaka"), 60, PARAMS))).toBe("Tsumari")
		for t = 61, 119 do
			expect((Ikiki.susumeru(tachi, NARABI, zenbu, naka("SakuNaka"), t, PARAMS))).toBe(nil)
		end
		-- 60 秒たってまた詰まり（行き先は鉄砲櫓へ）。中の柵で補充は流れない
		expect((Ikiki.susumeru(tachi, NARABI, zenbu, naka("SakuNaka"), 120, PARAMS))).toBe("Tsumari")
		expect((Ikiki.susumeru(tachi, NARABI, zenbu, naka(nil), 121, PARAMS))).toBe(nil)
		expect((Ikiki.susumeru(tachi, NARABI, zenbu, naka("Yagura"), 130, PARAMS))).toBe("Tsuita")
	end
)

test(
	"戦場にいない間は数えず、戻ったらいる拠点の次から向かう（再起した拠点を着いたに数えない）",
	function()
		local jotai = Ikiki.new(NARABI, "SakuNaka", 0)
		-- 倒れている間（tomeru）は時計を寄せ続けるので、戻った直後に詰まりにならない
		Ikiki.tomeru(jotai, 500)
		expect((Ikiki.susumeru(jotai, NARABI, zenbu, naka(nil), 501, PARAMS))).toBe(nil)
		-- 鉄砲櫓で戻った → 着いたに数えず、次は中の柵
		Ikiki.hajimeru(jotai, NARABI, "Yagura", 600)
		expect(Ikiki.ikisakiOf(jotai, NARABI, zenbu)).toBe("SakuNaka")
		expect((Ikiki.susumeru(jotai, NARABI, zenbu, naka("Yagura"), 601, PARAMS))).toBe(nil)
		-- 並びの外で戻ったら、番はそのまま
		Ikiki.hajimeru(jotai, NARABI, nil, 700)
		expect(Ikiki.ikisakiOf(jotai, NARABI, zenbu)).toBe("SakuNaka")
	end
)

test(
	"拠点を取られたら: 行き先が将の軍のものでなければ飛ばす。将の軍のものが 2 つより少なければ行き来しない（今の動き）",
	function()
		local jotai = Ikiki.new({ "A", "B", "C" }, "A", 0)
		local function jibun(id: string): boolean
			return id ~= "B"
		end
		-- B を取られた → 行き先は C
		expect(Ikiki.ikisakiOf(jotai, { "A", "B", "C" }, jibun)).toBe("C")
		local kekka, saki = Ikiki.susumeru(jotai, { "A", "B", "C" }, jibun, naka(nil), 1, PARAMS)
		expect(kekka).toBe(nil)
		expect(saki).toBe("C")
		-- 中の柵を取られた（6 段）→ 行き来しない
		local nibu = Ikiki.new(NARABI, "SakuNaka", 0)
		local function sakuNashi(id: string): boolean
			return id ~= "SakuNaka"
		end
		expect(Ikiki.ikisakiOf(nibu, NARABI, sakuNashi)).toBe(nil)
		kekka, saki = Ikiki.susumeru(nibu, NARABI, sakuNashi, naka("Yagura"), 100, PARAMS)
		expect(kekka).toBe(nil)
		expect(saki).toBe(nil)
		-- 行き来しない間は詰まりの時計を寄せるので、取り返した直後に詰まりにならない
		expect((Ikiki.susumeru(nibu, NARABI, zenbu, naka(nil), 101, PARAMS))).toBe(nil)
	end
)

test("配置の整合: 欄の誤りを知らせる", function()
	local stage = Stages.get("Iga4") :: Stages.Stage
	local haichi = Haichi.get("Iga4") :: Haichi.Haichi
	expect(Haichi.validate(haichi, stage)).toEqual({})
	local function kaeru(ikiki: { string }, kae: ((Haichi.Butai) -> ())?): { string }
		local copy = table.clone(haichi)
		copy.butai = {}
		for _, butai in haichi.butai do
			if butai.id == "TekiIchiya" then
				local b = table.clone(butai)
				b.ikiki = ikiki
				if kae then
					kae(b)
				end
				table.insert(copy.butai, b)
			else
				table.insert(copy.butai, butai)
			end
		end
		local result = {}
		for _, problem in Haichi.validate(copy, stage) do
			if string.find(problem, "ikiki", 1, true) then
				table.insert(result, problem)
			end
		end
		return result
	end
	expect(kaeru({ "SakuNaka" })).toEqual({
		"部隊 TekiIchiya の行き来（ikiki）は 2 つ以上で、配置の拠点 SakuNaka を含む",
	})
	expect(kaeru({ "Yagura", "Norito" })).toEqual({
		"部隊 TekiIchiya の行き来（ikiki）は 2 つ以上で、配置の拠点 SakuNaka を含む",
	})
	expect(kaeru({ "SakuNaka", "Nai" })).toEqual({
		"部隊 TekiIchiya の行き来（ikiki）の SakuNaka と Nai がつながっていない",
		"部隊 TekiIchiya の行き来（ikiki）の拠点 Nai が配置に無い",
	})
	expect(kaeru({ "SakuNaka", "SekiJin" })).toEqual({
		"部隊 TekiIchiya の行き来（ikiki）の SakuNaka と SekiJin がつながっていない",
	})
	expect(kaeru({ "SakuNaka", "Yagura" }, function(b)
		b.hoshin = "Koryaku"
	end)).toEqual({
		"部隊 TekiIchiya の行き来（ikiki）は、待たない防衛の上忍の部隊にしか書けない",
	})
end)
