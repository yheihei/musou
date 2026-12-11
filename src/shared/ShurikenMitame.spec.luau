--!strict
local ActionState = require("./ActionState")
local Buki = require("./Buki")
local Config = require("./Config")
local HitShape = require("./HitShape")
local Kata = require("./Kata")
local KogekiYotei = require("./KogekiYotei")
local ShurikenMitame = require("./ShurikenMitame")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local v = vector.create

-- 原点に立って -Z を向いている
local ORIGIN: HitShape.Origin = { position = v(0, 0, 0), look = v(0, 0, -1) }

-- 手裏剣セットの3段目の判定（1枚投げる）
local NAGE = (Config.Bukishu.Shuriken.Attack[3].Hits :: { Config.HitDef })[1]
local LINE = HitShape.fromDef(NAGE.Shape, Config.Hitbox.Height) :: HitShape.Line

-- Config の中で見た目 Shuriken を持つ判定の場所を集める（斬る・蹴る判定の Kiseki などは Kiseki.spec.luau で確かめる）
local function collectMitame(value: any, path: string, found: { [string]: string })
	if type(value) ~= "table" then
		return
	end
	if value.Mitame == "Shuriken" then
		found[path] = value.Mitame
	end
	for key, child in value do
		collectMitame(child, `{path}.{key}`, found)
	end
end

test(
	"見た目 Shuriken は手裏剣セットの手裏剣を投げる直線（3段目・5段目・C5・C6）にだけ付き、斬る・蹴る判定、C6 の締め、奥義・刀セットには付けない",
	function()
		local found = {}
		collectMitame(Config, "Config", found)
		local expected: { [string]: string } = { ["Config.Bukishu.Shuriken.Attack.3.Hits.1"] = "Shuriken" }
		for index = 1, 3 do
			expected[`Config.Bukishu.Shuriken.Attack.5.Hits.{index}`] = "Shuriken"
		end
		for index = 1, 8 do
			expected[`Config.Bukishu.Shuriken.ChargeKogeki.5.Hits.{index}`] = "Shuriken"
		end
		for index = 1, 5 do
			expected[`Config.Bukishu.Shuriken.ChargeKogeki.6.Hits.{index}`] = "Shuriken"
		end
		-- 毒の武器種（酉花。#141）は手裏剣セットの写しで同じ判定に付き、奥義の毒手裏剣の 12 方向にも付く
		for path, mitame in table.clone(expected) do
			expected[string.gsub(path, "Bukishu.Shuriken", "Bukishu.Doku")] = mitame
		end
		for index = 1, 12 do
			expected[`Config.Ougi.Timelines.PoisonShuriken.Hits.{index}`] = "Shuriken"
		end
		-- 上忍と首領の手裏剣打ち（#108）
		expected["Config.Kata.Jonin.Shurikenuchi.Hits.1"] = "Shuriken"
		-- 伊賀3 の甲賀の敵将（#251）は上忍の共通の型を写して持つ
		-- （人物の通常の型を持つ人物には写さない。#294〜#298）
		for _, id in { "KariOto", "KariUka", "KariOen", "KariKogaBan2", "KariKogaBan4" } do
			if (Config.Kata.Kojin :: any)[id].Shurikenuchi then
				expected[`Config.Kata.Kojin.{id}.Shurikenuchi.Hits.1`] = "Shuriken"
			end
		end
		-- イズナの管狐の弾（#279）は、手裏剣ではなく狐火の光る玉を飛ばす（Kitsunebi。#293。下の検査）
		-- 咲耶の投げの候補（#194 の試験用の型。手裏剣打ちの判定の借り物で、既定では出さない）
		expected["Config.Kata.Kari.Kata.Sakuya.KariSakuyaNage.Hits.1"] = "Shuriken"
		-- 咲耶の通常の 3 段（#194 の本人の試遊 2026-11-24。2 度目の出会いも同じ表）
		for _, id in { "KariSakuya", "KariSakuyaAto", "KariSakuyaJo", "KariSakuyaRen" } do
			for _, kataId in { "SakuyaUchi", "SakuyaKaeshi", "SakuyaTobi" } do
				expected[`Config.Kata.Kojin.{id}.{kataId}.Hits.1`] = "Shuriken"
			end
		end
		expect(found).toEqual(expected)
		-- どれも直線で、太さは3段目と同じ（写して大きくした手裏剣の先端から先端とそろう）
		local set = Config.Bukishu.Shuriken
		for _, timeline in { set.Attack[3], set.Attack[5], set.ChargeKogeki[5], set.ChargeKogeki[6] } do
			for _, hit in timeline.Hits :: { Config.HitDef } do
				if hit.Mitame == "Shuriken" then
					expect(hit.Shape.Kind).toBe("Line")
					expect(hit.Shape.Width).toBe(NAGE.Shape.Width)
				end
			end
		end
		-- C6 の締めの球は手裏剣を出さない（衝撃の輪の Shogeki）
		local c6 = set.ChargeKogeki[6].Hits :: { Config.HitDef }
		expect(c6[#c6].Shape.Kind).toBe("Sphere")
		expect(c6[#c6].Mitame).toBe("Shogeki")
	end
)

test("直線の中の敵に当たりが届く秒に、手裏剣はその敵の前への距離にいる", function()
	local hits = HitShape.query(LINE, ORIGIN, {
		{ ref = "mae", position = v(0, 0, -2) },
		{ ref = "naka", position = v(0.5, 0, -12.5) },
		{ ref = "oku", position = v(0, 0, -LINE.length) },
	})
	expect(#hits).toBe(3)
	for _, hit in hits do
		expect(ShurikenMitame.kyoriOf(LINE.length, LINE.speed, hit.delay)).toBeNear(hit.distance)
	end
end)

test("飛び終える秒は直線の端の敵に当たりが届く秒と同じで、3段目は 0.25 秒", function()
	local seconds = ShurikenMitame.jikanOf(LINE.length, LINE.speed)
	expect(seconds).toBeNear(30 / 120)
	local hits = HitShape.query(LINE, ORIGIN, { { ref = "oku", position = v(0, 0, -LINE.length) } })
	expect(hits[1].delay).toBeNear(seconds)
	expect(ShurikenMitame.jikanOf(30, 0)).toBe(0)
end)

test("投げる前は原点にいて、端に着いた後は直線の長さで止まる", function()
	expect(ShurikenMitame.kyoriOf(30, 120, -0.1)).toBe(0)
	expect(ShurikenMitame.kyoriOf(30, 120, 0)).toBe(0)
	expect(ShurikenMitame.kyoriOf(30, 120, 0.1)).toBeNear(12)
	expect(ShurikenMitame.kyoriOf(30, 120, 0.25)).toBeNear(30)
	expect(ShurikenMitame.kyoriOf(30, 120, 1)).toBe(30)
end)

test(
	"回る角度は秒に比例し、1コマ（30 fps）で4枚刃の半分の 45 度より小さく、飛ぶ間に 90 度より多く回る",
	function()
		expect(ShurikenMitame.kaitenOf(0)).toBe(0)
		expect(ShurikenMitame.kaitenOf(-1)).toBe(0)
		expect(ShurikenMitame.kaitenOf(0.5)).toBeNear(2 * ShurikenMitame.kaitenOf(0.25))
		expect(math.deg(ShurikenMitame.kaitenOf(1 / 30)) < 45).toBe(true)
		local seconds = ShurikenMitame.jikanOf(LINE.length, LINE.speed)
		expect(math.deg(ShurikenMitame.kaitenOf(seconds)) > 90).toBe(true)
	end
)

type Node = {
	Name: string?,
	ClassName: string,
	Properties: { [string]: any }?,
	Children: { Node }?,
}

local PART_CLASSES = { Part = true, WedgePart = true, MeshPart = true }

test(
	"武器の手裏剣のモデルは薄い向きが X で、写して大きくした先端から先端は3段目の判定の太さと同じ",
	function()
		expect(Buki.isBuki("Shuriken")).toBe(true)
		local model: Node = testkit.readJson("assets/weapons/Shuriken.model.json")
		-- 部品ごとの、原点からの軸ごとの一番遠い所（回した部品の寸法を軸に映して足す）
		local extent = { 0, 0, 0 }
		for _, part in model.Children or {} do
			if PART_CLASSES[part.ClassName] then
				local properties = part.Properties :: { [string]: any }
				local size = properties.Size
				local cframe = properties.CFrame.CFrame
				for axis = 1, 3 do
					local row = cframe.orientation[axis]
					local half = 0
					for index = 1, 3 do
						half += math.abs(row[index]) * size[index] / 2
					end
					extent[axis] = math.max(extent[axis], math.abs(cframe.position[axis]) + half)
				end
			end
		end
		-- 刃は Y と Z の面に並ぶ（Vfx は X を上へ向けて水平に寝かせる）
		expect(extent[1] < 0.2).toBe(true)
		expect(extent[2] * 2).toBeNear(2, 1e-3)
		expect(extent[3] * 2).toBeNear(2, 1e-3)
		expect(extent[3] * 2 * ShurikenMitame.OKISA).toBeNear(LINE.width, 1e-3)
	end
)

local SET = Config.Bukishu.Shuriken

-- 予定の様子ごとの数
local function countOf(yotei: { ShurikenMitame.Yotei }): { [string]: number }
	local counts: { [string]: number } = { Mada = 0, Tobu = 0, Owari = 0 }
	for _, entry in yotei do
		counts[entry.jotai] += 1
	end
	return counts
end

test(
	"投げる手裏剣は見た目 Shuriken の直線の判定だけを投げる順に並べ、斬る・蹴る判定と C6 の締めの球は入れない",
	function()
		expect(#ShurikenMitame.nageOf(SET.Attack[1])).toBe(0)
		expect(#ShurikenMitame.nageOf(SET.Attack[4])).toBe(0)

		local san = ShurikenMitame.nageOf(SET.Attack[3])
		expect(#san).toBe(1)
		expect(san[1].at).toBeNear(SET.Attack[3].Startup)
		expect(san[1].yaw).toBe(0)
		expect(san[1].length).toBe(30)
		expect(san[1].speed).toBe(120)

		-- 5段目の扇の3枚は同じ時刻で、向きは左 15 度・正面・右 15 度（同じ時刻の並びは決めないので、向きは並べ替えて比べる）
		local go = ShurikenMitame.nageOf(SET.Attack[5])
		expect(#go).toBe(3)
		local yaws = {}
		for _, nage in go do
			expect(nage.at).toBeNear(SET.Attack[5].Startup)
			expect(nage.length).toBe(28)
			table.insert(yaws, nage.yaw)
		end
		table.sort(yaws)
		expect(yaws).toEqual({ -15, 0, 15 })

		-- C5 は八方へ3回の 24 枚、C6 は前へ5本の3回の 15 枚（締めの球は入れない）
		expect(#ShurikenMitame.nageOf(SET.ChargeKogeki[5])).toBe(24)
		local c6 = ShurikenMitame.nageOf(SET.ChargeKogeki[6])
		expect(#c6).toBe(15)
		for index, nage in c6 do
			expect(nage.length).toBe(34)
			if index > 1 then
				expect(nage.at >= c6[index - 1].at).toBe(true)
			end
		end
		expect(c6[1].at).toBeNear(0.15)
		expect(c6[15].at).toBeNear(0.35)
	end
)

test(
	"攻撃の速さで伸び縮みさせたタイムライン（KogekiYotei）では、投げる時刻だけが伸び縮みし、長さと速さは変わらない",
	function()
		local base = SET.ChargeKogeki[6]
		local slow = KogekiYotei.of("Jin", "ChargeKogeki", 6, ActionState.duration(base) * 2) :: ActionState.Timeline
		local times: { [number]: number } = {}
		for _, nage in ShurikenMitame.nageOf(slow) do
			local key = math.floor(nage.at * 1000 + 0.5)
			times[key] = (times[key] or 0) + 1
			expect(nage.length).toBe(34)
			expect(nage.speed).toBe(120)
		end
		-- 0.15・0.25・0.35 が倍の 0.3・0.5・0.7 になり、どれも5本
		expect(times).toEqual({ [300] = 5, [500] = 5, [700] = 5 })

		local fast =
			KogekiYotei.of("Jin", "Attack", 3, ActionState.duration(SET.Attack[3]) / 1.25) :: ActionState.Timeline
		local nage = ShurikenMitame.nageOf(fast)
		expect(#nage).toBe(1)
		expect(nage[1].at).toBeNear(SET.Attack[3].Startup / 1.25)
	end
)

test(
	"投げる前・飛んでいる間・飛び終えた後を、投げる時刻と飛び終える秒で分ける",
	function()
		-- 3段目（30 スタッドを 120 スタッド/秒。0.25 秒で飛び終える）
		local jotai, keika = ShurikenMitame.jotaiOf(10, 9.95, 30, 120)
		expect(jotai).toBe("Mada")
		expect(keika).toBeNear(-0.05)
		jotai, keika = ShurikenMitame.jotaiOf(10, 10, 30, 120)
		expect(jotai).toBe("Tobu")
		expect(keika).toBe(0)
		jotai, keika = ShurikenMitame.jotaiOf(10, 10.2, 30, 120)
		expect(jotai).toBe("Tobu")
		expect(keika).toBeNear(0.2)
		expect((ShurikenMitame.jotaiOf(10, 10.25, 30, 120))).toBe("Owari")
		expect((ShurikenMitame.jotaiOf(10, 11, 30, 120))).toBe("Owari")
		-- 速さが 0 の直線は飛ばない
		expect((ShurikenMitame.jotaiOf(10, 10, 30, 0))).toBe("Owari")
	end
)

test(
	"判定の時刻より前に知った手裏剣は、投げる時刻（行動を始めた時刻 + 判定の時刻）を待つ",
	function()
		local yotei = ShurikenMitame.yoteiOf(SET.Attack[3], 100, 100.03)
		expect(#yotei).toBe(1)
		expect(yotei[1].jotai).toBe("Mada")
		expect(yotei[1].hassha).toBeNear(100.08)
		expect(yotei[1].keika).toBeNear(-0.05)
	end
)

test(
	"投げた後に知った手裏剣は手元から飛ばし直さず、投げてからの秒の位置（体から離れた所）から出す",
	function()
		-- 3段目を判定の時刻の 0.084 秒後に知った（Studio の 15 fps で測った知った時刻の遅れくらい）
		local yotei = ShurikenMitame.yoteiOf(SET.Attack[3], 100, 100.164)
		expect(yotei[1].jotai).toBe("Tobu")
		expect(yotei[1].keika).toBeNear(0.084)
		expect(ShurikenMitame.kyoriOf(30, 120, yotei[1].keika)).toBeNear(10.08)
	end
)

test("知ったときに飛び終えていた手裏剣は出さない", function()
	-- 3段目を飛び終えた（投げて 0.25 秒）すぐ後に知った
	local yotei = ShurikenMitame.yoteiOf(SET.Attack[3], 100, 100.08 + 0.26)
	expect(yotei[1].jotai).toBe("Owari")
	-- C6 を始めて 0.45 秒後に知った。1回目（0.15 に投げ、34 スタッドを 0.283 秒で飛ぶ）は飛び終え、2回目と3回目は飛んでいる途中
	local c6 = ShurikenMitame.yoteiOf(SET.ChargeKogeki[6], 100, 100.45)
	expect(countOf(c6)).toEqual({ Mada = 0, Tobu = 10, Owari = 5 })
	for _, entry in c6 do
		if entry.jotai == "Tobu" then
			expect(entry.keika > 0).toBe(true)
			expect(entry.keika < ShurikenMitame.jikanOf(34, 120)).toBe(true)
		end
	end
	-- C6 を始めて 0.2 秒後に知った。1回目は飛んでいる途中、2回目と3回目はまだ
	expect(countOf(ShurikenMitame.yoteiOf(SET.ChargeKogeki[6], 100, 100.2))).toEqual({ Mada = 10, Tobu = 5, Owari = 0 })
end)

test(
	"行動が投げる時刻より前に変わっていればサーバーは投げず、後に変わったか変わっていなければ投げている",
	function()
		local hassha = 100 + SET.Attack[3].Startup
		expect(ShurikenMitame.nagetaOf(hassha, nil)).toBe(true)
		-- 発生の前に被弾で中断した
		expect(ShurikenMitame.nagetaOf(hassha, 100.05)).toBe(false)
		-- 受付（CancelFrom）で次の段に移った
		expect(ShurikenMitame.nagetaOf(hassha, 100 + SET.Attack[3].CancelFrom)).toBe(true)
	end
)

test("手裏剣打ちの型は1枚投げ、手元から判定の直線の端へ飛ぶ（#108）", function()
	local timeline = Kata.timelineOf((Kata.get("Shurikenuchi", Config.Kata) :: Kata.Entry).def, 1)
	local nage = ShurikenMitame.nageOf(timeline)
	expect(#nage).toBe(1)
	expect(nage[1].length).toBe(30)
	expect(nage[1].speed).toBe(90)

	local forward, kyori = ShurikenMitame.kataMichiOf(v(2, 1, 0), v(0, 0, 0), v(0, 0, -1), 30)
	local hashi = v(2, 1, 0) + forward * kyori
	expect(math.abs(hashi.x) < 1e-6 and math.abs(hashi.y) < 1e-6 and math.abs(hashi.z + 30) < 1e-6).toBe(true)
	expect(kyori > 30).toBe(true)

	local kasanaru, zero = ShurikenMitame.kataMichiOf(v(0, 0, -30), v(0, 0, 0), v(0, 0, -1), 30)
	expect(kasanaru.z).toBe(-1)
	expect(zero).toBe(0)
end)

-- Config の中で見た目 Kitsunebi を持つ判定の場所を集める
local function collectKitsunebi(value: any, path: string, found: { [string]: boolean })
	if type(value) ~= "table" then
		return
	end
	if value.Mitame == "Kitsunebi" then
		found[path] = true
	end
	for key, child in value do
		collectKitsunebi(child, `{path}.{key}`, found)
	end
end

test("飛ぶ物の見た目は Shuriken と Kitsunebi で、回すのは手裏剣だけ（#293）", function()
	expect(ShurikenMitame.tobuOf("Shuriken")).toBe(true)
	expect(ShurikenMitame.tobuOf("Kitsunebi")).toBe(true)
	expect(ShurikenMitame.mawaruOf("Shuriken")).toBe(true)
	expect(ShurikenMitame.mawaruOf("Kitsunebi")).toBe(false)
	for _, mitame in { "Kiseki", "Kemuri", "Shogeki", "Hankyu", "Funshutsu", "Hanafubuki", "Shiranai" } do
		expect(ShurikenMitame.tobuOf(mitame)).toBe(false)
		expect(ShurikenMitame.mawaruOf(mitame)).toBe(false)
	end
	expect(ShurikenMitame.tobuOf(nil)).toBe(false)
	expect(ShurikenMitame.mawaruOf(nil)).toBe(false)
	-- 宙に書いた字（#487）も飛ぶ物で、回さない（字が読めなくなる）
	expect(ShurikenMitame.tobuOf("Moji")).toBe(true)
	expect(ShurikenMitame.mawaruOf("Moji")).toBe(false)
	-- 手裏剣セットの手裏剣は見た目 Shuriken のまま届く
	expect(ShurikenMitame.nageOf(SET.Attack[3])[1].mitame).toBe("Shuriken")
end)

test(
	"見た目 Otonami（三味線の音の波。#488）は狐火と同じく飛んで回さず、大きさは判定の直線の幅で決まる",
	function()
		expect(ShurikenMitame.tobuOf("Otonami")).toBe(true)
		expect(ShurikenMitame.mawaruOf("Otonami")).toBe(false)
		local def = Config.Kata.Otonami
		-- 幅が Kijun の時が 1 倍で、幅に比べて大きくなる。ほかの飛ぶ物と幅の分からない時は 1
		expect(ShurikenMitame.okisaOf("Otonami", def.Kijun)).toBe(1)
		expect(ShurikenMitame.okisaOf("Otonami", def.Kijun * 2)).toBe(2)
		expect(ShurikenMitame.okisaOf("Otonami", nil)).toBe(1)
		expect(ShurikenMitame.okisaOf("Otonami", 0)).toBe(1)
		expect(ShurikenMitame.okisaOf("Kitsunebi", 8)).toBe(1)
		expect(ShurikenMitame.okisaOf(nil, 8)).toBe(1)
		-- 弧の両端は判定の幅の内
		expect(def.Hiraki > 0 and def.Hiraki <= 1).toBe(true)
		expect(def.Kazu >= 1 and def.Onpu.Kazu >= 0 and #def.Onpu.Moji >= 1).toBe(true)
		for _, iro in { def.Iro, def.AtoIro, def.Hikari.Iro, def.Onpu.Iro, def.Kona.Iro } do
			expect(#iro).toBe(3)
		end
		-- 見た目 Otonami は弁天の型の直線にだけ付く
		local found: { [string]: boolean } = {}
		local function collect(value: any, path: string)
			if type(value) ~= "table" then
				return
			end
			if value.Mitame == "Otonami" then
				expect({ path, value.Shape.Kind } :: { any }).toEqual({ path, "Line" } :: { any })
				found[path] = true
			end
			for key, child in value do
				collect(child, `{path}.{key}`)
			end
		end
		collect(Config, "Config")
		for path in found do
			expect({ path, string.find(path, "Config.Kata.Kojin.KariBenten.", 1, true) == 1 } :: { any }).toEqual(
				{ path, true } :: { any }
			)
		end
		expect(found["Config.Kata.Kojin.KariBenten.BentenBachi.Hits.1"]).toBe(true)
		-- 続けて飛ばす発は、幅も同じものだけ数える
		local function nageOf(haba: number): ShurikenMitame.Nage
			return { at = 1, yaw = 0, length = 16, speed = 80, mitame = "Otonami", haba = haba }
		end
		local ni = nageOf(3.5)
		ni.at = 1.3
		expect(ShurikenMitame.renshaOf({ nageOf(3.5), ni })).toBe(2)
		local futoi = nageOf(8)
		futoi.at = 1.3
		expect(ShurikenMitame.renshaOf({ nageOf(3.5), futoi })).toBe(1)
	end
)

test(
	"見た目 Kitsunebi はイズナの管狐の弾の直線にだけ付き、0.3 秒おきに 3 発を狐火の玉で投げる（#293）",
	function()
		local found = {}
		collectKitsunebi(Config, "Config", found)
		expect(found).toEqual({
			["Config.Kata.Kojin.KariKogaBan4.IzunaKudagitsune.Hits.1"] = true,
			-- イズナの通常の 3 段目の狐火（#298）も、同じ狐火の玉を 1 発投げる
			["Config.Kata.Kojin.KariKogaBan4.IzunaKitsunebi.Hits.1"] = true,
		})

		local def = (Kata.get("IzunaKudagitsune", Config.Kata) :: Kata.Entry).def
		-- 判定・秒・予兆は手裏剣のモデルを仮に飛ばしていたときのまま
		expect(def.YobiDosa).toBe(1.2)
		expect(def.Active).toBe(0.9)
		expect(def.Hits[1].Shape).toEqual({ Kind = "Line", Length = 36, Width = 4, Speed = 70 })
		expect(def.Hits[1].Repeat).toBe(3)
		expect(def.Hits[1].Interval).toBe(0.3)

		local nage = ShurikenMitame.nageOf(Kata.timelineOf(def, 1))
		expect(#nage).toBe(3)
		for index, item in nage do
			expect(item.at).toBeNear(1.2 + (index - 1) * 0.3)
			expect(item.yaw).toBe(0)
			expect(item.length).toBe(36)
			expect(item.speed).toBe(70)
			expect(item.mitame).toBe("Kitsunebi")
		end
		local kazu, ma = ShurikenMitame.renshaOf(nage)
		expect(kazu).toBe(3)
		expect(ma).toBeNear(0.3)
		-- 人物の動きの秒に合わせる型（Tosoku。#298）なので、攻撃の速さが違っても数も間隔も同じ
		expect(def.Tosoku).toBe(true)
		local hayaiKazu, hayaiMa = ShurikenMitame.renshaOf(ShurikenMitame.nageOf(Kata.timelineOf(def, 1.5)))
		expect(hayaiKazu).toBe(3)
		expect(hayaiMa).toBeNear(0.3)
		-- 攻撃の速さで割る型なら数は同じで、間隔だけ縮む
		local waru = table.clone(def)
		waru.Tosoku = nil
		local waruKazu, waruMa = ShurikenMitame.renshaOf(ShurikenMitame.nageOf(Kata.timelineOf(waru, 1.5)))
		expect(waruKazu).toBe(3)
		expect(waruMa).toBeNear(0.2)

		-- 玉の芯は判定の直線の太さより細く、包む玉は芯より大きい。尾と火の粉は飛ぶ間（長さ ÷ 速さ）より短く残る
		local mitame = Config.Kata.Kitsunebi
		expect(mitame.Shin > 0 and mitame.Shin < (def.Hits[1].Shape.Width :: number)).toBe(true)
		expect(mitame.Soto > mitame.Shin).toBe(true)
		expect(mitame.SotoTomei > 0 and mitame.SotoTomei < 1).toBe(true)
		local tobu = ShurikenMitame.jikanOf(36, 70)
		expect(mitame.O.Byo > 0 and mitame.O.Byo < tobu).toBe(true)
		expect(mitame.O.Haba > 0 and mitame.O.Haba <= mitame.Soto).toBe(true)
		expect(mitame.Kona.Jumyo[1] > 0 and mitame.Kona.Jumyo[1] <= mitame.Kona.Jumyo[2]).toBe(true)
		expect(mitame.Kona.Jumyo[2] < tobu).toBe(true)
		expect(mitame.Kona.Hayasa[1] <= mitame.Kona.Hayasa[2]).toBe(true)
		expect(mitame.Kona.Rate > 0).toBe(true)
		expect(mitame.Hikari.Akarusa > 0 and mitame.Hikari.Todoku > 0).toBe(true)
		for _, iro in
			{ mitame.ShinIro, mitame.SotoIro, mitame.Hikari.Iro, mitame.O.Iro, mitame.O.SakiIro, mitame.Kona.Iro }
		do
			expect(#iro).toBe(3)
			-- 青白い（青が赤より強い）
			expect(iro[3] >= iro[1]).toBe(true)
		end
	end
)

test(
	"続けて投げる数と間隔は、初発と同じ向き・長さ・速さ・見た目で同じ間隔の発だけを数える（#293）",
	function()
		local function nageAt(at: number, yaw: number?, mitame: Config.Mitame?): ShurikenMitame.Nage
			return { at = at, yaw = yaw or 0, length = 30, speed = 90, mitame = mitame or "Shuriken", haba = 3 }
		end
		local kara, karaMa = ShurikenMitame.renshaOf({})
		expect(kara).toBe(0)
		expect(karaMa).toBe(0)
		-- 手裏剣打ちは 1 発で、間隔は 0
		local uchi =
			ShurikenMitame.nageOf(Kata.timelineOf((Kata.get("Shurikenuchi", Config.Kata) :: Kata.Entry).def, 1))
		local hitotsu, hitotsuMa = ShurikenMitame.renshaOf(uchi)
		expect(hitotsu).toBe(1)
		expect(hitotsuMa).toBe(0)
		-- 同じ時刻の扇（向きが違う）は 1 発と数える（今までどおり初発だけを描く）
		local ogi = ShurikenMitame.renshaOf({ nageAt(1, -15), nageAt(1, 0), nageAt(1, 15) })
		expect(ogi).toBe(1)
		local onaji = ShurikenMitame.renshaOf({ nageAt(1), nageAt(1) })
		expect(onaji).toBe(1)
		-- 間隔が途中で変わったら、そこまで
		local kawaru, kawaruMa = ShurikenMitame.renshaOf({ nageAt(1), nageAt(1.3), nageAt(1.6), nageAt(2.5) })
		expect(kawaru).toBe(3)
		expect(kawaruMa).toBeNear(0.3)
		-- 見た目が途中で変わったら、そこまで
		local mitame = ShurikenMitame.renshaOf({ nageAt(1), nageAt(1.3, 0, "Kitsunebi") })
		expect(mitame).toBe(1)
	end
)

test(
	"発ごとの投げる時刻は初発から間隔ごとに並び、時刻の来た数を数えられる（#293）",
	function()
		expect(ShurikenMitame.kataHasshaOf(100, 3, 0.3)).toEqual({ 100, 100.3, 100.6 })
		expect(ShurikenMitame.kataHasshaOf(100, 1, 0)).toEqual({ 100 })
		-- 数が届いていない（0 以下）ときも初発は投げる
		expect(ShurikenMitame.kataHasshaOf(100, 0, 0.3)).toEqual({ 100 })
		expect(ShurikenMitame.sugitaOf(100, 3, 0.3, 99.9)).toBe(0)
		expect(ShurikenMitame.sugitaOf(100, 3, 0.3, 100)).toBe(1)
		expect(ShurikenMitame.sugitaOf(100, 3, 0.3, 100.45)).toBe(2)
		expect(ShurikenMitame.sugitaOf(100, 3, 0.3, 105)).toBe(3)
		expect(ShurikenMitame.sugitaOf(100, 1, 0, 99)).toBe(0)
		expect(ShurikenMitame.sugitaOf(100, 1, 0, 100.1)).toBe(1)
	end
)

test(
	"型をやめたら投げなかった最初の発から後だけを取り消し、先に投げた発は残す（#293）",
	function()
		-- 1 発の型は今までどおり、投げる前なら投げる時刻を知らせ、投げた後は知らせない
		expect(ShurikenMitame.yametaOf(100, 1, 0, 0)).toBe(100)
		expect(ShurikenMitame.yametaOf(100, 1, 0, 1)).toBe(nil)
		-- 3 発の型で 1 発投げた後にやめたら、2 発目の時刻を知らせる
		expect(ShurikenMitame.yametaOf(100, 3, 0.3, 0)).toBe(100)
		expect(ShurikenMitame.yametaOf(100, 3, 0.3, 1)).toBeNear(100.3)
		expect(ShurikenMitame.yametaOf(100, 3, 0.3, 2)).toBeNear(100.6)
		expect(ShurikenMitame.yametaOf(100, 3, 0.3, 3)).toBe(nil)
		local yameta = ShurikenMitame.yametaOf(100, 3, 0.3, 1) :: number
		local kesu = {}
		for _, hassha in ShurikenMitame.kataHasshaOf(100, 3, 0.3) do
			table.insert(kesu, ShurikenMitame.torikesuOf(100, hassha, yameta))
		end
		expect(kesu).toEqual({ false, true, true })
		-- 1 発の型は、知らせと同じ時刻の 1 枚を消す
		expect(ShurikenMitame.torikesuOf(100, 100, 100)).toBe(true)
		-- 前の型で投げた発（もっと前の時刻）は消さない
		expect(ShurikenMitame.torikesuOf(90, 90, yameta)).toBe(false)
		-- やめた型の次に出した型（初発が知らせより後）の発は消さない
		expect(ShurikenMitame.torikesuOf(100.9, 100.9, yameta)).toBe(false)
		expect(ShurikenMitame.torikesuOf(100.9, 101.2, yameta)).toBe(false)
	end
)

test(
	"イチヤのチャージの字（#487）は、判定の直線に沿って飛び、字は判定の欄 Ji で届き、書いた所から同じ高さで水平に飛ぶ",
	function()
		local kata = (Config.Kata.Kojin :: { [string]: { [string]: Config.KataDef } }).KariIchiya.IchiyaOmoji
		local list = ShurikenMitame.nageOf(Kata.timelineOf(kata, 1))
		expect(#list).toBe(1)
		expect(list[1].mitame).toBe("Moji")
		expect(list[1].ji).toBe("伝")
		expect(list[1].length).toBe(28)
		expect(list[1].speed).toBe(140)
		-- 1 発だけ
		expect({ ShurikenMitame.renshaOf(list) }).toEqual({ 1, 0 })
		local moji = Config.Kata.Moji
		local moto = vector.create(10, 3, 5)
		local muki = vector.create(0, 0, -1)
		local hajime = ShurikenMitame.mojiMotoOf(moto, muki)
		expect(vector.magnitude(hajime - vector.create(10, 3 + moji.Ue, 5 - moji.Mae)) < 1e-6).toBe(true)
		local forward, kyori = ShurikenMitame.kataMichiOf(hajime, ShurikenMitame.mojiHashiOf(moto), muki, 28)
		expect(math.abs(forward.y) < 1e-6).toBe(true)
		expect(math.abs(kyori - (28 - moji.Mae)) < 1e-6).toBe(true)
	end
)
