--!strict
local ActionState = require("./ActionState")
local AmiEnshutsu = require("./AmiEnshutsu")
local Config = require("./Config")
local Kata = require("./Kata")
local KataEnshutsu = require("./KataEnshutsu")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local function chikai(a: number, b: number)
	expect(math.abs(a - b) < 1e-6).toBe(true)
end

type Ami = { id: string, def: Config.KataDef, e: Config.KataEnshutsuDef }

-- 締まる網の見た目（Enshutsu に Shime のある型）。型の表から引く（別の個体が同じ表を引いていても 1 回だけ）
local function amiNoKata(): { Ami }
	local list: { Ami } = {}
	local mita: { [any]: boolean } = {}
	for _, hyo in Config.Kata.Kojin :: { [string]: { [string]: Config.KataDef } } do
		for id, def in hyo do
			local e = def.Enshutsu
			if e and e.Shime and not mita[def] then
				mita[def] = true
				table.insert(list, { id = id, def = def, e = e })
			end
		end
	end
	table.sort(list, function(a, b)
		return a.id < b.id
	end)
	return list
end

-- 型を出し始めてから t 秒の、網の見た目の半径（放射の糸の先が届く所のうち、いちばん短いもの。スタッド）
local function mitameHankei(ami: Ami, t: number): number
	local hankei = assert(KataEnshutsu.hankeiOf(ami.def), "判定の半径が引けない")
	local timeline = Kata.timelineOf(ami.def)
	local hits = ActionState.hits(timeline)
	local kazu = AmiEnshutsu.sujiKazuOf(ami.e)
	local nobi = 1
	for ban = 1, kazu do
		nobi = math.min(nobi, AmiEnshutsu.sujiNobiOf(timeline.Startup, ban, kazu, t))
	end
	return hankei * nobi * AmiEnshutsu.bairitsuOf(ami.e, hits[#hits].at, t)
end

test(
	"締まる網の見た目は、おえんの乱舞（糸脈・千筋）とチャージ（糸罠）。判定の時刻と半径は型の表のまま（#306）",
	function()
		local narabi: { any } = {}
		for _, ami in amiNoKata() do
			local times: { number } = {}
			for index, scheduled in ActionState.hits(Kata.timelineOf(ami.def)) do
				-- 表の秒を 1/1000 秒に丸めて比べる
				times[index] = math.floor(scheduled.at * 1000 + 0.5)
				expect({ ami.id, (scheduled.hit.Shape :: any).Radius } :: { any }).toEqual({
					ami.id,
					KataEnshutsu.hankeiOf(ami.def),
				} :: { any })
			end
			table.insert(narabi, { ami.id, ami.e.Kind, KataEnshutsu.hankeiOf(ami.def), times } :: { any })
		end
		expect(narabi).toEqual({
			{ "OenIto", "OenSensuji", 22, { 1500, 1800 } },
			{ "OenItowana", "OenWana", 12, { 1300 } },
		} :: { any })
	end
)

test(
	"どの判定の時刻にも、網の見た目の半径は判定の半径以上（網の外に見える所で当たらない。#306）",
	function()
		for _, ami in amiNoKata() do
			for index, scheduled in ActionState.hits(Kata.timelineOf(ami.def)) do
				local label = `{ami.id} {index} 回目`
				local hantei = (scheduled.hit.Shape :: any).Radius :: number
				expect({ label, mitameHankei(ami, scheduled.at) >= hantei } :: { any }).toEqual(
					{ label, true } :: { any }
				)
			end
		end
	end
)

test(
	"網は、放射の糸が走りきってから最後の判定の ShimeMachi 秒後まで、ずっと判定の半径いっぱい（途中で縮まない）",
	function()
		for _, ami in amiNoKata() do
			local timeline = Kata.timelineOf(ami.def)
			local hits = ActionState.hits(timeline)
			local saigo = hits[#hits].at
			local hankei = assert(KataEnshutsu.hankeiOf(ami.def), "判定の半径が引けない")
			local hajime = AmiEnshutsu.shimeHajimeOf(ami.e, saigo)
			local machi = ami.e.ShimeMachi or 0
			chikai(hajime, saigo + machi)
			expect(machi >= 0 and machi <= 0.2).toBe(true)
			-- 型の始めから締まり始める時刻まで、倍率は 1 のまま（最後の判定の瞬間も、締まり始める瞬間も 1）
			for step = 0, 399 do
				local t = hajime * step / 400
				expect({ ami.id, step, AmiEnshutsu.bairitsuOf(ami.e, saigo, t) } :: { any }).toEqual(
					{ ami.id, step, 1 } :: { any }
				)
			end
			expect(AmiEnshutsu.bairitsuOf(ami.e, saigo, saigo)).toBe(1)
			expect(AmiEnshutsu.bairitsuOf(ami.e, saigo, hajime)).toBe(1)
			-- 放射の糸は、最初の判定よりも前（予備動作の 0.62 倍まで）に半径へ届ききる
			local todoku = timeline.Startup * 0.62
			expect(todoku < hits[1].at).toBe(true)
			for step = 0, 99 do
				local t = todoku + (hajime - todoku) * step / 100
				expect({ ami.id, step, mitameHankei(ami, t) } :: { any }).toEqual({ ami.id, step, hankei } :: { any })
			end
			expect(mitameHankei(ami, hajime)).toBe(hankei)
		end
	end
)

test(
	"網は、締まり始めてから Nobi 秒で Shime 倍へ締まる（始めが速く、戻らない）。型が片付く前に消えきる",
	function()
		for _, ami in amiNoKata() do
			local e = ami.e
			local shime = assert(e.Shime, "Shime が無い")
			local timeline = Kata.timelineOf(ami.def)
			local hits = ActionState.hits(timeline)
			local saigo = hits[#hits].at
			local hajime = AmiEnshutsu.shimeHajimeOf(e, saigo)
			expect(shime > 0 and shime < 1).toBe(true)
			local mae = 1
			for step = 1, 100 do
				local ima = AmiEnshutsu.bairitsuOf(e, saigo, hajime + e.Nobi * step / 100)
				expect(ima < mae).toBe(true)
				mae = ima
			end
			chikai(AmiEnshutsu.bairitsuOf(e, saigo, hajime + e.Nobi * 0.5), 1 - (1 - shime) * 0.75)
			chikai(AmiEnshutsu.bairitsuOf(e, saigo, hajime + e.Nobi), shime)
			chikai(AmiEnshutsu.bairitsuOf(e, saigo, hajime + e.Nobi + 5), shime)
			-- 締まって消える（Nobi + Nokori）までが、型の長さに収まる
			expect(hajime + e.Nobi + e.Nokori <= ActionState.duration(timeline)).toBe(true)
		end
	end
)

test(
	"Shime の無い見た目は締まらない。ShimeMachi の無い見た目は、最後の判定の直後から締まる",
	function()
		local e: Config.KataEnshutsuDef = {
			Kind = "X",
			Iro = { 255, 255, 255 },
			Iro2 = { 255, 255, 255 },
			Kazu = 8,
			Nobi = 0.2,
			Nokori = 0.3,
			Gamen = 0,
			GamenByo = 0,
			Yure = 0,
		}
		for _, t in { 0, 1, 2, 2.1, 5 } do
			expect(AmiEnshutsu.bairitsuOf(e, 2, t)).toBe(1)
		end
		e.Shime = 0.5
		expect(AmiEnshutsu.shimeHajimeOf(e, 2)).toBe(2)
		expect(AmiEnshutsu.bairitsuOf(e, 2, 2)).toBe(1)
		chikai(AmiEnshutsu.bairitsuOf(e, 2, 2.1), 1 - 0.5 * 0.75)
		chikai(AmiEnshutsu.bairitsuOf(e, 2, 2.2), 0.5)
		e.ShimeMachi = 0.1
		expect(AmiEnshutsu.bairitsuOf(e, 2, 2.1)).toBe(1)
		chikai(AmiEnshutsu.bairitsuOf(e, 2, 2.3), 0.5)
	end
)

test(
	"放射の糸の数は Kazu を 6〜18 に収める。糸は足もとから走り、予備動作の 0.62 倍までにどの糸も届ききる",
	function()
		local function kazuOf(kazu: number): number
			return AmiEnshutsu.sujiKazuOf({
				Kind = "X",
				Iro = { 0, 0, 0 },
				Iro2 = { 0, 0, 0 },
				Kazu = kazu,
				Nobi = 0.1,
				Nokori = 0.1,
				Gamen = 0,
				GamenByo = 0,
				Yure = 0,
			})
		end
		expect({ kazuOf(1), kazuOf(10), kazuOf(14.9), kazuOf(40) }).toEqual({ 6, 10, 14, 18 })
		for _, kazu in { 6, 10, 14, 18 } do
			for ban = 1, kazu do
				expect(AmiEnshutsu.sujiNobiOf(1.5, ban, kazu, 0)).toBe(0)
				expect(AmiEnshutsu.sujiNobiOf(1.5, ban, kazu, 1.5 * 0.62)).toBe(1)
				local mae = 0
				for step = 1, 62 do
					local ima = AmiEnshutsu.sujiNobiOf(1.5, ban, kazu, 1.5 * step / 100)
					expect(ima >= mae).toBe(true)
					mae = ima
				end
			end
		end
		-- 遅れの無い糸（ban × 5 が kazu で割り切れる）は、予備動作の半分で届く
		chikai(AmiEnshutsu.sujiNobiOf(1.5, 14, 14, 0.375), 0.75)
		expect(AmiEnshutsu.sujiNobiOf(1.5, 14, 14, 0.75)).toBe(1)
	end
)
