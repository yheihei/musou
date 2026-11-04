--!strict
local ActionState = require("./ActionState")
local Config = require("./Config")
local HojuTempo = require("./HojuTempo")
local Kata = require("./Kata")
local Kyoten = require("./Kyoten")
local KyotenKogeki = require("./KyotenKogeki")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- Config.luau の値を調整してもテストが揺れないよう、寄り方の値を固定する（ゲームの既定と同じ値から始める）
local PARAMS: KyotenKogeki.Params = { Gensho = 6, Maai = 5, TsumariByo = 2 }

-- 敵軍の単騎の上忍（部隊を率いず、どこへも歩いていない）
local function shogunOf(fields: { [string]: any }?): KyotenKogeki.Shogun
	local f = fields or {}
	return {
		gun = f.gun or "Tekigun",
		shuryo = f.shuryo == true,
		taoreta = f.taoreta == true,
		butai = f.butai == true,
		chohatsu = f.chohatsu == true,
		ikisaki = f.ikisaki,
	}
end

-- 味方軍が取った守備のいない崖下で、将が範囲の中にいる
local function matoOf(fields: { [string]: any }?): KyotenKogeki.Mato
	local f = fields or {}
	return {
		id = f.id or "Gakeshita",
		gun = f.gun or "Mikatagun",
		shubi = f.shubi or 0,
		naka = if f.naka == nil then true else f.naka,
	}
end

test(
	"部隊を率いない相手の将は、守備のいない拠点の範囲の中なら拠点を攻撃してよい（両軍）",
	function()
		expect(KyotenKogeki.fukaOf(shogunOf(), matoOf())).toBe(nil)
		-- 味方軍の単騎の上忍も、守備のいない敵軍の拠点を攻撃する
		expect(KyotenKogeki.fukaOf(shogunOf({ gun = "Mikatagun" }), matoOf({ gun = "Tekigun" }))).toBe(nil)
		-- この拠点へ歩いている途中（中心へ向かう道筋）も攻撃してよい
		expect(KyotenKogeki.fukaOf(shogunOf({ ikisaki = "Gakeshita" }), matoOf())).toBe(nil)
	end
)

test(
	"首領・部隊を率いる将・挑発で誘い出された将・ほかの拠点へ向かう将・倒れた将は、拠点を攻撃しない",
	function()
		-- 首領は今の AI のまま本陣の範囲にとどまる（ボス戦の手応えを変えない）
		expect(KyotenKogeki.fukaOf(shogunOf({ shuryo = true }), matoOf())).toBe("Shuryo")
		-- 部隊を率いる将は、部隊の攻めとして時間の減りのまま
		expect(KyotenKogeki.fukaOf(shogunOf({ butai = true }), matoOf())).toBe("Butai")
		expect(KyotenKogeki.fukaOf(shogunOf({ chohatsu = true }), matoOf())).toBe("Chohatsu")
		-- 通り抜けて先の拠点へ向かう将は止まって攻撃しない
		expect(KyotenKogeki.fukaOf(shogunOf({ ikisaki = "FumaHonjin" }), matoOf())).toBe("Ikisaki")
		expect(KyotenKogeki.fukaOf(shogunOf({ taoreta = true }), matoOf())).toBe("Taoreta")
	end
)

test(
	"拠点を取った・守備が来た・範囲の外へ出たら、攻撃をやめ、判定の時刻でも当たらない",
	function()
		-- 取った（拠点が将の軍のものになった）
		expect(KyotenKogeki.fukaOf(shogunOf(), matoOf({ gun = "Tekigun" }))).toBe("Gun")
		-- 守備（データ）が1人でも来たら、今までどおり下忍が倒れると減る拠点に戻る
		expect(KyotenKogeki.fukaOf(shogunOf(), matoOf({ shubi = 1 }))).toBe("Shubi")
		expect(KyotenKogeki.fukaOf(shogunOf(), matoOf({ naka = false }))).toBe("Soto")
	end
)

test("拠点の中心から Maai の手前へ寄り、Maai の内に着いたら構える", function()
	local center = { x = 100, z = 0 }
	-- 中心から 30 離れている。歩く先は中心から 5 の手前（将の側）で、まだ構えない
	local goal, kamae, yori = KyotenKogeki.yoru({ x = 130, z = 0 }, center, nil, 0, PARAMS)
	expect(goal.x).toBeNear(105)
	expect(goal.z).toBeNear(0)
	expect(kamae).toBe(false)
	-- 近づき続ける間は構えない（詰まりとみなさない）
	goal, kamae, yori = KyotenKogeki.yoru({ x = 120, z = 0 }, center, yori, 1.5, PARAMS)
	expect(kamae).toBe(false)
	goal, kamae, yori = KyotenKogeki.yoru({ x = 110, z = 0 }, center, yori, 3, PARAMS)
	expect(kamae).toBe(false)
	-- 歩く先から少し手前（余りの内）で止まっても構える
	goal, kamae, yori = KyotenKogeki.yoru({ x = 105.6, z = 0 }, center, yori, 3.5, PARAMS)
	expect(kamae).toBe(true)
	-- Maai の内なら歩く先は今の位置
	goal, kamae = KyotenKogeki.yoru({ x = 103, z = 0 }, center, yori, 4, PARAMS)
	expect({ goal.x, goal.z, kamae }).toEqual({ 103, 0, true })
end)

test(
	"建物などに阻まれて TsumariByo 秒近づけなければその場で構え、飛ばされて離れたら寄り直す",
	function()
		local center = { x = 0, z = 0 }
		local _, kamae, yori = KyotenKogeki.yoru({ x = 0, z = 20 }, center, nil, 10, PARAMS)
		expect(kamae).toBe(false)
		-- 1 スタッドに届かない揺れは近づいたとみなさない
		_, kamae, yori = KyotenKogeki.yoru({ x = 0, z = 19.5 }, center, yori, 11, PARAMS)
		expect(kamae).toBe(false)
		expect(yori).toEqual({ kyori = 20, at = 10 })
		-- 2 秒たっても近づけなければ構える（寄り切れずに、攻撃も時間の減りも止まったままにならない）
		_, kamae, yori = KyotenKogeki.yoru({ x = 0, z = 19.6 }, center, yori, 12, PARAMS)
		expect(kamae).toBe(true)
		-- 飛ばされて 1 スタッドより離れたら、そこから数え直して寄り直す
		_, kamae, yori = KyotenKogeki.yoru({ x = 0, z = 30 }, center, yori, 13, PARAMS)
		expect(kamae).toBe(false)
		expect(yori).toEqual({ kyori = 30, at = 13 })
	end
)

test(
	"構えて攻撃している将は、時間に比例した減りの攻める軍に数えない（二重に数えない）",
	function()
		expect(KyotenKogeki.jikanKogekiOf(1, 1)).toBe(0)
		-- 部隊やプレイヤーの攻め・遠くの将は、今までどおり時間の減りに数える
		expect(KyotenKogeki.jikanKogekiOf(3, 1)).toBe(2)
		expect(KyotenKogeki.jikanKogekiOf(2, 0)).toBe(2)
		expect(KyotenKogeki.jikanKogekiOf(0, 0)).toBe(0)
		-- 時間の減りに数える攻める軍が 0 なら、守備のいない減り（C も A も）は起きない。攻撃の当たりだけで減る
		local settei = HojuTempo.defaultSettei()
		local jikan = KyotenKogeki.jikanKogekiOf(1, 1)
		expect({ HojuTempo.mushubiDamage(0, jikan, 0, false, 1, settei) }).toEqual({ 0, false })
		-- 構えている将のほかに部隊がいれば、その分の時間の減り（守る者がいなければ C）は続く
		expect({ HojuTempo.mushubiDamage(0, KyotenKogeki.jikanKogekiOf(2, 1), 0, false, 1, settei) }).toEqual({
			Config.HojuTempo.Mushubi.Gensho,
			true,
		})
	end
)

test(
	"1回の判定の減り Gensho は将の攻撃の拍子から決め、平均の速さは今の C（毎秒 3）と大きく変わらない",
	function()
		local c = Config.HojuTempo.Mushubi.Gensho
		local rate = KyotenKogeki.heikinGensho(
			Config.Stats.Jonin.AttackSpeed,
			Config.Jittaikaken.Interval,
			Config.Kyoten.JoninKogeki
		)
		-- 毎秒約 2.9（C の 1 割の内）
		expect(math.abs(rate - c) <= c * 0.1).toBe(true)
		expect(rate).toBeNear(2.88, 0.01)
		-- 味方軍の通常拠点 60 を約 21 秒、敵軍の通常拠点 80 を約 28 秒、味方軍の本陣 120 を約 42 秒、敵軍の本陣 300 を約 104 秒
		-- （遠くの C は 20・約 27・40・100 秒）
		local mikata = Config.Kyoten.Taikyu.Mikatagun.Kyoten
		local teki = Config.Kyoten.Taikyu.Tekigun.Kyoten
		local honjin = Config.Kyoten.Taikyu.Mikatagun.Honjin
		local tekiHonjin = Config.Kyoten.Taikyu.Tekigun.Honjin
		expect(mikata / rate).toBeNear(20.8, 0.1)
		expect(teki / rate).toBeNear(27.7, 0.1)
		expect(honjin / rate).toBeNear(41.6, 0.1)
		expect(tekiHonjin / rate).toBeNear(104, 0.1)
		-- 攻撃の速さが上がると速く減る（秘計・支配エリアの補正は今の型の速さのまま）
		expect(KyotenKogeki.heikinGensho(1.25, Config.Jittaikaken.Interval) > rate).toBe(true)
	end
)

-- 決まった乱数の並び（Park–Miller の線形合同法。掛け算が倍精度の整数に収まる）。型の選び方と次の型までの秒の乱数に使う
local function rollsOf(seed: number): () -> number
	local state = seed
	return function(): number
		state = (state * 16807) % 2147483647
		return state / 2147483647
	end
end

-- 構えた将1人が seconds 秒のあいだ型を出し続けたときの、判定の時刻の並び（JoninKotaiService と同じ拍子。考える間隔ごとに、
-- 型の最中でなく型を選べる時刻を過ぎていれば、間合いを問わず重みで型を選んで出す。判定は型を出し始めてから ActionState.hits の時刻）
local function hitTimesOf(seed: number, seconds: number): { number }
	local kangaeru = Config.Jittaikaken.Interval
	local attackSpeed = Config.Stats.Jonin.AttackSpeed
	local roll = rollsOf(seed)
	local times: { number } = {}
	local now, nextKataAt, runEnd = 0, 0, -1
	while now < seconds do
		if runEnd >= 0 and now >= runEnd then
			nextKataAt = Kata.nextTime(runEnd, roll())
			runEnd = -1
		end
		if runEnd < 0 and now >= nextKataAt then
			local kataId = Kata.choose(Kata.listOf(false), 0, roll()) :: string
			local timeline = Kata.timelineOf((Kata.get(kataId) :: Kata.Entry).def, attackSpeed)
			for _, scheduled in ActionState.hits(timeline) do
				table.insert(times, now + scheduled.at)
			end
			runEnd = now + ActionState.duration(timeline)
		end
		now += kangaeru
	end
	return times
end

test(
	"型の選び方と拍子のとおりに型を出し続けると、判定ごとの減りの平均は見積もり（heikinGensho）に合い、取った拠点 60 を約 20 秒で取り返す",
	function()
		local gensho = Config.Kyoten.JoninKogeki.Gensho
		local heikin = KyotenKogeki.heikinGensho(Config.Stats.Jonin.AttackSpeed, Config.Jittaikaken.Interval)
		-- 長く続けた平均は見積もりの 5% の内
		local nagai = 0
		for _, at in hitTimesOf(1, 3000) do
			if at < 3000 then
				nagai += gensho
			end
		end
		expect(math.abs(nagai / 3000 - heikin) <= heikin * 0.05).toBe(true)
		-- 取った崖下（味方軍の通常拠点 60）を、構えた単騎の敵将1人が当たりで取り返すまで。乱数の並び 10 通りの平均は約 20 秒
		-- （遠くの C の 20 秒とほぼ同じ）で、どの並びも 15〜25 秒
		local goukei = 0
		for seed = 1, 10 do
			local kyoten = Kyoten.new("Gakeshita", false, "Tekigun", nil, "Iga1")
			Kyoten.seiatsu(kyoten, "Mikatagun")
			expect(kyoten.taikyu).toBe(Config.Kyoten.Taikyu.Mikatagun.Kyoten)
			local ochita: number? = nil
			for _, at in hitTimesOf(seed, 60) do
				if Kyoten.damage(kyoten, gensho) then
					ochita = at
					break
				end
			end
			local byo = ochita :: number
			expect(byo >= 15 and byo <= 25).toBe(true)
			expect(kyoten.gun).toBe("Tekigun")
			goukei += byo
		end
		expect(goukei / 10).toBeNear(20, 1.5)
	end
)
