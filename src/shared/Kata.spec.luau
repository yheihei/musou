--!strict
local ActionState = require("./ActionState")
local Characters = require("./Characters")
local Config = require("./Config")
local Haichi = require("./Haichi")
local HitShape = require("./HitShape")
local Kata = require("./Kata")
local MichiShoheki = require("./MichiShoheki")
local Rakuseki = require("./Rakuseki")
local Stages = require("./Stages")
local Stats = require("./Stats")
local Ugoki = require("./Ugoki")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- Config.luau の値を調整してもテストが揺れないよう、距離・秒数・型を固定する
local PARAMS: Kata.Params = {
	AggroRange = 50,
	ChaseRadius = 40,
	TomeruOi = 0.75,
	AttackerMemory = 5,
	SwitchMargin = 6,
	Maai = 5,
	Interval = 1,
	IntervalRandom = 0.5,
	FumikomiJikan = 0.12,
	NeraiKotei = 0.3,
	TsuibiSokudo = 120,
	HanteiIro = { Mikatagun = { 1, 2, 3 }, Tekigun = { 4, 5, 6 } },
	Jonin = {
		Kiri = {
			Maai = 7,
			Weight = 3,
			YobiDosa = 0.5,
			Active = 0.1,
			Recovery = 0.6,
			Fumikomi = 1,
			Tsuibi = 20,
			Hits = {
				{ Shape = { Kind = "Box", Range = 8, Width = 7 }, Power = 1.2, Reaction = "Flinch", Knockback = 8 },
			},
		},
		Nage = {
			Maai = 20,
			Weight = 1,
			YobiDosa = 0.4,
			Active = 0.1,
			Recovery = 0.5,
			Hits = {
				{
					Shape = { Kind = "Line", Length = 30, Width = 3, Speed = 90 },
					Power = 1,
					Reaction = "Flinch",
					Knockback = 6,
				},
			},
		},
	},
	Shuryo = {
		Ookiri = {
			Maai = 8,
			Weight = 2,
			YobiDosa = 1,
			Active = 0.3,
			Recovery = 1,
			Hits = {
				{
					Shape = { Kind = "Sector", Radius = 12, Angle = 360 },
					Delay = 0.1,
					Repeat = 2,
					Interval = 0.2,
					Power = 2,
					Reaction = "Launch",
					Knockback = 50,
				},
			},
		},
	},
}

-- 狙う相手の候補（個体からの距離と、追いかける範囲の外へ出ている距離）
local function candidate(key: string, distance: number, beyond: number?): Kata.Candidate<string>
	return { key = key, distance = distance, beyond = beyond or 0 }
end

-- 範囲の外へ寄せない（どこまでも追いかける）
local function unlimited(point: Kata.Point): Kata.Point
	return point
end

test(
	"狙えるのは、個体から狙う距離以内で、追いかける範囲の外へ出ている距離が間合い以内の相手",
	function()
		expect(Kata.canTarget(candidate("A", 50, 5), PARAMS)).toBe(true)
		expect(Kata.canTarget(candidate("A", 50.1, 0), PARAMS)).toBe(false)
		expect(Kata.canTarget(candidate("A", 10, 5.1), PARAMS)).toBe(false)
	end
)

test(
	"迎え撃ちの間は、追いかける範囲の中の相手を狙う距離より遠くても狙い、範囲の外の相手は今までどおり",
	function()
		-- 本陣の中で 90 離れた相手（狙う距離 50 の外）
		expect(Kata.canTarget(candidate("A", 90, 0), PARAMS)).toBe(false)
		expect(Kata.canTarget(candidate("A", 90, 0), PARAMS, math.huge)).toBe(true)
		expect(Kata.canTarget(candidate("A", 90, 0), PARAMS, 80)).toBe(false)
		-- 範囲の目印の座標へ移して戻す変換の端数は、範囲の中とみなす
		expect(Kata.canTarget(candidate("A", 90, 0.002), PARAMS, math.huge)).toBe(true)
		-- 範囲の外へ出た相手は、迎え撃ちでも狙う距離と間合いの決まりのまま（範囲の外へ追わない）
		expect(Kata.canTarget(candidate("A", 60, 3), PARAMS, math.huge)).toBe(false)
		expect(Kata.canTarget(candidate("A", 40, 3), PARAMS, math.huge)).toBe(true)
		expect(Kata.canTarget(candidate("A", 40, 6), PARAMS, math.huge)).toBe(false)
		-- 選ぶときも、迎え撃ちの間だけ遠い範囲の中の相手を選ぶ
		local candidates = { candidate("A", 120, 0), candidate("B", 70, 8) }
		expect(Kata.chooseTarget(candidates, nil, nil, 0, PARAMS)).toBe(nil)
		expect(Kata.chooseTarget(candidates, nil, nil, 0, PARAMS, math.huge)).toBe("A")
	end
)

test("円の追いかける範囲は、中の位置をそのまま返し、外の位置を縁へ寄せる", function()
	local clamp = Kata.circle({ x = 10, z = 0 }, 40)
	local inside = clamp({ x = 30, z = 20 })
	expect(inside.x).toBe(30)
	expect(inside.z).toBe(20)
	local outside = clamp({ x = 10, z = -60 })
	expect(outside.x).toBeNear(10, 1e-9)
	expect(outside.z).toBeNear(-40, 1e-9)
end)

test("候補は、個体からの距離と、追いかける範囲の外へ出ている距離を持つ", function()
	local clamp = Kata.circle({ x = 0, z = 0 }, 40)
	local inside = Kata.candidateOf("A", { x = 0, z = 0 }, { x = 30, z = 0 }, clamp)
	expect(inside.key).toBe("A")
	expect(inside.distance).toBeNear(30, 1e-9)
	expect(inside.beyond).toBeNear(0, 1e-9)
	local outside = Kata.candidateOf("B", { x = 0, z = 30 }, { x = 0, z = -44 }, clamp)
	expect(outside.distance).toBeNear(74, 1e-9)
	expect(outside.beyond).toBeNear(4, 1e-9)
end)

test("攻撃してきた相手がいなければ、一番近い相手を狙う", function()
	local candidates = { candidate("A", 20), candidate("B", 12), candidate("C", 30) }
	expect(Kata.chooseTarget(candidates, nil, nil, 0, PARAMS)).toBe("B")
end)

test("狙える相手がいなければ、誰も狙わない", function()
	expect(Kata.chooseTarget({}, nil, nil, 0, PARAMS)).toBe(nil)
	local far = { candidate("A", 60), candidate("B", 20, 10) }
	expect(Kata.chooseTarget(far, "A", { key = "B", at = 0 }, 1, PARAMS)).toBe(nil)
end)

test("最後に攻撃してきた相手は、覚えている秒数の間、近い相手より先に狙う", function()
	local candidates = { candidate("A", 30), candidate("B", 5) }
	local attacker: Kata.Attacker<string> = { key = "A", at = 10 }
	expect(Kata.chooseTarget(candidates, "B", attacker, 12, PARAMS)).toBe("A")
	expect(Kata.chooseTarget(candidates, "B", attacker, 15, PARAMS)).toBe("A")
	-- 覚えている秒数を過ぎたら、一番近い相手に戻る（狙っていた A より 6 以上近い B）
	expect(Kata.chooseTarget(candidates, "A", attacker, 15.1, PARAMS)).toBe("B")
end)

test("攻撃してきた相手でも、狙えなければ一番近い相手を狙う", function()
	local candidates = { candidate("A", 20, 6), candidate("B", 15) }
	expect(Kata.chooseTarget(candidates, nil, { key = "A", at = 10 }, 11, PARAMS)).toBe("B")
end)

test(
	"狙っている相手は、一番近い相手より替える距離以上遠くなるまで替えない",
	function()
		expect(Kata.chooseTarget({ candidate("A", 15.9), candidate("B", 10) }, "A", nil, 0, PARAMS)).toBe("A")
		expect(Kata.chooseTarget({ candidate("A", 16), candidate("B", 10) }, "A", nil, 0, PARAMS)).toBe("B")
		-- 狙っている相手が狙えなくなったら、一番近い相手
		expect(Kata.chooseTarget({ candidate("A", 51), candidate("B", 40) }, "A", nil, 0, PARAMS)).toBe("B")
	end
)

test("近づく位置は、狙う相手の中心から間合いだけ手前（個体の側）", function()
	local point = Kata.approachPoint({ x = 30, z = 0 }, { x = 10, z = 0 }, unlimited, PARAMS)
	expect(point.x).toBeNear(15, 1e-9)
	expect(point.z).toBeNear(0, 1e-9)
	-- 相手の中まで入っていたら、間合いまで下がる
	local back = Kata.approachPoint({ x = 10, z = 1 }, { x = 10, z = 0 }, unlimited, PARAMS)
	expect(back.x).toBeNear(10, 1e-9)
	expect(back.z).toBeNear(5, 1e-9)
end)

test("相手と同じ位置にいたら、東へ間合いだけ離れる", function()
	local point = Kata.approachPoint({ x = 10, z = 10 }, { x = 10, z = 10 }, unlimited, PARAMS)
	expect(point.x).toBeNear(15, 1e-9)
	expect(point.z).toBeNear(10, 1e-9)
end)

test("追いかける範囲の外へは近づかず、範囲の縁で止まる", function()
	-- 相手は戻る位置から北へ 44。手前の位置は戻る位置から 49 になるので、円の縁（40）へ寄せる
	local clamp = Kata.circle({ x = 0, z = 0 }, 40)
	local point = Kata.approachPoint({ x = 0, z = -60 }, { x = 0, z = -44 }, clamp, PARAMS)
	expect(point.x).toBeNear(0, 1e-9)
	expect(point.z).toBeNear(-40, 1e-9)
	-- 首領は本陣の範囲（ここでは x と z が ±20 の四角）の縁で止まる
	local function square(p: Kata.Point): Kata.Point
		return { x = math.clamp(p.x, -20, 20), z = math.clamp(p.z, -20, 20) }
	end
	local edge = Kata.approachPoint({ x = 0, z = 0 }, { x = 30, z = 10 }, square, PARAMS)
	expect(edge.x).toBeNear(20, 1e-9)
	expect(edge.z).toBeNear(10 - 5 / math.sqrt(10), 1e-9)
end)

test("上忍は上忍の型だけを、首領は首領だけの型も、ID の順に並べる", function()
	local function idsOf(entries: { Kata.Entry }): { string }
		local ids = {}
		for _, entry in entries do
			table.insert(ids, entry.id)
		end
		return ids
	end
	expect(idsOf(Kata.listOf(false, PARAMS))).toEqual({ "Kiri", "Nage" })
	expect(idsOf(Kata.listOf(true, PARAMS))).toEqual({ "Kiri", "Nage", "Ookiri" })
	expect(Kata.listOf(true, PARAMS)[3].shuryo).toBe(true)
end)

test("型 ID から型と首領だけの型かを引き、無い ID は nil", function()
	local kiri = Kata.get("Kiri", PARAMS) :: Kata.Entry
	expect(kiri.def.Maai).toBe(7)
	expect(kiri.shuryo).toBe(false)
	expect((Kata.get("Ookiri", PARAMS) :: Kata.Entry).shuryo).toBe(true)
	expect(Kata.get("Nai", PARAMS)).toBe(nil)
end)

test("間合いに入っている型から、重みに比例して選ぶ", function()
	-- 距離 5 では Kiri（重み 3）と Nage（重み 1）が入る。乱数の 0〜0.75 が Kiri、0.75〜1 が Nage
	local entries = Kata.listOf(false, PARAMS)
	expect(Kata.choose(entries, 5, 0)).toBe("Kiri")
	expect(Kata.choose(entries, 5, 0.74)).toBe("Kiri")
	expect(Kata.choose(entries, 5, 0.75)).toBe("Nage")
	expect(Kata.choose(entries, 5, 0.999)).toBe("Nage")
end)

test("間合いの外の型は選ばず、どれも外なら選ばない", function()
	local entries = Kata.listOf(false, PARAMS)
	expect(Kata.choose(entries, 7, 0)).toBe("Kiri")
	expect(Kata.choose(entries, 7.1, 0)).toBe("Nage")
	expect(Kata.choose(entries, 20.1, 0)).toBe(nil)
end)

test("抽選で候補から外れる理由は、遠い・近すぎる・重み 0・待ちの順に見る", function()
	local nage = Kata.get("Nage", PARAMS) :: Kata.Entry
	local def = table.clone(nage.def)
	def.MaaiUchi = 6
	local entry: Kata.Entry = { id = "Nage", def = def, shuryo = false }
	expect(Kata.hazureRiyuOf(entry, 20.1)).toBe("Toi")
	expect(Kata.hazureRiyuOf(entry, 5.9)).toBe("Chikai")
	expect(Kata.hazureRiyuOf(entry, 6)).toBe(nil)
	expect(Kata.hazureRiyuOf(entry, 20)).toBe(nil)
	expect(Kata.hazureRiyuOf(entry, 10, { Nage = 5 }, 4.9)).toBe("Machi")
	expect(Kata.hazureRiyuOf(entry, 10, { Nage = 5 }, 5)).toBe(nil)
	-- 待ちより距離を先に見る（近すぎて外れた型は、待ちが明けても外れたまま）
	expect(Kata.hazureRiyuOf(entry, 5, { Nage = 5 }, 4)).toBe("Chikai")
	local omomi = table.clone(def)
	omomi.Weight = 0
	expect(Kata.hazureRiyuOf({ id = "Nage", def = omomi, shuryo = false }, 10)).toBe("Omomi")
	-- choose は同じ決まりで候補を決める
	expect(Kata.choose({ entry }, 5.9, 0)).toBe(nil)
	expect(Kata.choose({ entry }, 6, 0)).toBe("Nage")
end)

test(
	"抽選の記録は、型ごとに候補に入った回数と外れた理由と選んだ回数を数える",
	function()
		local entries = Kata.listOf(false, PARAMS)
		-- 距離 5: Kiri と Nage が候補、Kiri を選んだ
		local k = Kata.erabiKiroku(nil, entries, 5, nil, nil, false, "Kiri")
		-- 距離 9: Kiri は遠い、Nage は待ち。選ばない
		k = Kata.erabiKiroku(k, entries, 9, { Nage = 10 }, 3, false, nil)
		expect(k.kaisu).toBe(2)
		expect(k.kyoriWa).toBe(14)
		expect(k.kyoriMin).toBe(5)
		expect(k.kyoriMax).toBe(9)
		expect(k.kata.Kiri).toEqual({ Koho = 1, Eranda = 1, Toi = 1 })
		expect(k.kata.Nage).toEqual({ Koho = 1, Machi = 1 })
		-- 無双を選べない相手の間は、無双の型を MusouFuka と数える（ほかの型は今までどおり）
		local musou = table.clone((Kata.get("Nage", PARAMS) :: Kata.Entry).def)
		musou.MusouHatsudo = true
		local m = Kata.erabiKiroku(nil, { { id = "M", def = musou, shuryo = false } }, 5, nil, nil, true, nil)
		expect(m.kata.M).toEqual({ MusouFuka = 1 })
		-- 狙撃の型を選べない間（#409。同じ将の段の表の狙撃と重なる）は、候補に入るはずだった狙撃の型を SogekiFuka と数える。
		-- 間合いで外れた時は今までの理由
		local sogeki = table.clone((Kata.get("Nage", PARAMS) :: Kata.Entry).def)
		sogeki.Sogeki = "Ippatsu"
		local s = Kata.erabiKiroku(nil, { { id = "S", def = sogeki, shuryo = false } }, 5, nil, nil, false, nil, true)
		s = Kata.erabiKiroku(s, { { id = "S", def = sogeki, shuryo = false } }, 100, nil, nil, false, nil, true)
		s = Kata.erabiKiroku(s, { { id = "S", def = sogeki, shuryo = false } }, 5, nil, nil, false, "S", false)
		expect(s.kata.S).toEqual({ SogekiFuka = 1, Toi = 1, Koho = 1, Eranda = 1 })
	end
)

test(
	"狙撃の型（#409。欄 Sogeki）を抽選から除く一覧と、狙撃の型の狙う秒（長いほう）",
	function()
		local entries = Kata.listOf(false, PARAMS)
		expect(Kata.sogekiByoOf(entries)).toBe(nil)
		expect(#Kata.sogekiNashi(entries)).toBe(#entries)
		local kojin = Kata.listOf(true, nil, "KariMagoichi")
		local nashi = Kata.sogekiNashi(kojin)
		expect(#nashi).toBe(#kojin - 1)
		for _, entry in nashi do
			expect(entry.def.Sogeki).toBe(nil)
		end
		local sogeki = (Kata.kojinOf("KariMagoichi") :: { [string]: Config.KataDef }).MagoichiSogeki
		expect(Kata.sogekiByoOf(kojin)).toBe(sogeki.YobiDosa)
		expect(sogeki.YobiDosa).toBe(3)
	end
)

test(
	"人物の型を持つ人物の無双は、将が止まる距離で候補に入り、通常とチャージも 1 つ以上候補に入る",
	function()
		-- 将は狙う相手から Config.Kata.Maai の位置で止まって戦う（approachPoint）。そこで無双が MaaiUchi で外れると、
		-- 近接で戦う間は 1 回も出ない（#298。イズナの管狐乱舞が MaaiUchi 6 で外れていた）。待ちは見ない
		local tomaru = Config.Kata.Maai
		local kazu = 0
		for id in Config.Kata.Kojin :: { [string]: { [string]: Config.KataDef } } do
			local musou, hoka = 0, 0
			for _, entry in Kata.listOf(false, nil, id) do
				local riyu = Kata.hazureRiyuOf(entry, tomaru)
				if entry.def.MusouHatsudo then
					expect(riyu).toBe(nil)
					musou += 1
				elseif riyu == nil then
					hoka += 1
				end
			end
			expect(musou).toBe(1)
			expect(hoka >= 1).toBe(true)
			kazu += 1
		end
		expect(kazu >= 14).toBe(true)
	end
)

test(
	"敵軍の人物の型で、単独で出せて間合いが 12 より長い型は待ち（Machi）を持つ",
	function()
		-- 単独で出せて（重みがあり抽選で選ばれる）間合いの長い型に待ちが無いと、その距離に立つ相手へ近づかずに同じ型を続ける
		-- （#315。於兎を正面 13 に 70 秒で転がし巻 ×14、3 段の 1・2 段目は 0 回だった）。待ちの間は抽選から外れ（hazureRiyuOf）、
		-- 将は歩いて近づいて 1 段目かチャージへつなぐ。見るのは敵軍の将の型（Kojin）で、味方の人物の型（MikataKojin）は見ない。
		-- 今は除く型（型 ID と理由）。待ちを足したらここから消す
		local NOZOKU: { [string]: string } = {
			KarmaNage = "本人が伊賀1・伊賀2 で遊んだ挙動なので今は変えない。土曜に本人へ聞く（#315 の PM の決定）",
			AtozaTataki = "間合い 13。カルマと同じく本人が伊賀1 で遊んだ挙動なので、カルマと一緒に聞くまで変えない",
			SakuyaUchi = "通常の 1 段目。離れた所から 3 段を通しで出す人物で、同じ型だけが続かない（伊賀2 で確定した型）",
		}
		local saidaiKankaku = Config.Kata.Interval + Config.Kata.IntervalRandom
		local aruku = Config.Stats.Jonin.WalkSpeed
		local mita: { [string]: boolean } = {}
		local motsu: { string }, nai: { string }, mijikai: { string }, nozoita: { string } = {}, {}, {}, {}
		for _, kata in Config.Kata.Kojin :: { [string]: { [string]: Config.KataDef } } do
			for id, def in kata do
				if mita[id] or def.Weight <= 0 or def.Maai <= 12 then
					continue
				end
				mita[id] = true
				local machi = def.Machi
				if NOZOKU[id] then
					-- 待ちを足した型が除く表に残っていたら落とす
					expect(machi).toBe(nil)
					table.insert(nozoita, id)
				elseif machi == nil then
					table.insert(nai, id)
				else
					table.insert(motsu, id)
					-- 待ちは、型の長さ + 次の抽選までの一番長い間隔より長い（出した次の抽選で同じ型を選べない）。型を出し終えてから
					-- 待ちが明けるまでに、上忍の歩く速さで、間合いの端から将の止まる距離（Config.Kata.Maai）まで歩ける
					local nagasa = ActionState.duration(Kata.timelineOf(def))
					if machi <= nagasa + saidaiKankaku or (machi - nagasa) * aruku < def.Maai - Config.Kata.Maai then
						table.insert(mijikai, id)
					end
				end
			end
		end
		table.sort(nai)
		table.sort(mijikai)
		table.sort(nozoita)
		expect(nai).toEqual({})
		expect(mijikai).toEqual({})
		expect(nozoita).toEqual({ "AtozaTataki", "KarmaNage", "SakuyaUchi" })
		-- #315 で待ちを足した 3 つ（於兎・宇迦・おえんの 3 段目）
		for _, id in { "OtoKorogashi", "UkaKitsunebi", "OenKarame" } do
			expect(table.find(motsu, id) ~= nil).toBe(true)
		end
		-- 於兎で確かめる: 転がし巻を出した後の待ちの間は、正面 13 の抽選から外れる。3 段の続きは待ちを見ないで続く
		local korogashi = Kata.get("OtoKorogashi") :: Kata.Entry
		local ake = Kata.machiByoOf(korogashi.def, "KariOto") :: number
		local machi = { OtoKorogashi = ake }
		expect(Kata.hazureRiyuOf(korogashi, 13, machi, ake - 0.01)).toBe("Machi")
		expect(Kata.hazureRiyuOf(korogashi, 13, machi, ake)).toBe(nil)
		expect((Kata.tsugiOf((Kata.get("OtoKaeshi") :: Kata.Entry).def, 9) :: Kata.Entry).id).toBe("OtoKorogashi")
	end
)

test("首領は首領だけの型も重みで選ぶ", function()
	-- 距離 5 の重みは Kiri 3・Nage 1・Ookiri 2（合計 6）。乱数 0.9 は 5.4 で Ookiri
	local entries = Kata.listOf(true, PARAMS)
	expect(Kata.choose(entries, 5, 0.9)).toBe("Ookiri")
	expect(Kata.choose(entries, 5, 0.6)).toBe("Nage")
	-- 距離 8 では Kiri が外れ、Nage 1・Ookiri 2 から選ぶ
	expect(Kata.choose(entries, 8, 0.3)).toBe("Nage")
	expect(Kata.choose(entries, 8, 0.4)).toBe("Ookiri")
end)

test("型の判定は、予備動作の後に Delay 秒で出て、Interval 秒ごとに繰り返す", function()
	local def = (Kata.get("Ookiri", PARAMS) :: Kata.Entry).def
	local timeline = Kata.timelineOf(def)
	local hits = ActionState.hits(timeline)
	expect(#hits).toBe(2)
	expect(hits[1].at).toBeNear(1.1, 1e-9)
	expect(hits[2].at).toBeNear(1.3, 1e-9)
	expect(timeline.Startup).toBe(1)
	expect(ActionState.duration(timeline)).toBeNear(2.3, 1e-9)
end)

test("型の時間は攻撃の速さで割る", function()
	local def = (Kata.get("Ookiri", PARAMS) :: Kata.Entry).def
	local timeline = Kata.timelineOf(def, 2)
	local hits = ActionState.hits(timeline)
	expect(timeline.Startup).toBeNear(0.5, 1e-9)
	expect(hits[1].at).toBeNear(0.55, 1e-9)
	expect(hits[2].at).toBeNear(0.65, 1e-9)
	expect(ActionState.duration(timeline)).toBeNear(1.15, 1e-9)
end)

test("次の型は、出し終えてから間隔に乱数の秒数を足した時刻に選ぶ", function()
	expect(Kata.nextTime(10, 0, PARAMS)).toBeNear(11, 1e-9)
	expect(Kata.nextTime(10, 0.5, PARAMS)).toBeNear(11.25, 1e-9)
end)

test(
	"型の間隔の倍率は強さの組の欄（KataKankaku）。欄の無い組・組の無い将は 1、強敵は 0.7（= 1/1.4）で間隔だけが縮む（#331）",
	function()
		-- 欄の無い組・表に無い組・組の無い将は 1（今までどおり）
		expect(Kata.kankakuBairitsuOf(nil)).toBe(1)
		expect(Kata.kankakuBairitsuOf("Inai")).toBe(1)
		expect(Config.Stats.TsuyosaKumi.Oite.KataKankaku).toBe(nil)
		expect(Config.Stats.TsuyosaKumi.Doko.KataKankaku).toBe(nil)
		expect(Kata.kankakuBairitsuOf("Oite")).toBe(1)
		expect(Kata.kankakuBairitsuOf("Doko")).toBe(1)
		-- 強敵は 0.7（攻撃の速さ 1.4 の逆数を小数 1 桁に丸めた値）
		expect(Kata.KANKAKU_KOMOKU).toBe("KataKankaku")
		expect(Config.Stats.TsuyosaKumi.Kyoteki.KataKankaku).toBe(0.7)
		expect(Kata.kankakuBairitsuOf("Kyoteki")).toBe(0.7)
		expect(Kata.kankakuBairitsuOf("Kyoteki")).toBeNear(1 / 1.4, 0.02)
		-- 表を渡せば、どの組にも書ける（人物では分けない）
		local hyo = { Hayai = { KataKankaku = 0.5 }, Futsu = { Attack = 2 } }
		expect(Kata.kankakuBairitsuOf("Hayai", hyo)).toBe(0.5)
		expect(Kata.kankakuBairitsuOf("Futsu", hyo)).toBe(1)
		-- 倍率は、間隔（Interval + 乱数 × IntervalRandom）の全体に掛かる。省くと 1 倍
		expect(Kata.nextTime(10, 0, PARAMS, 1)).toBeNear(11, 1e-9)
		expect(Kata.nextTime(10, 0, PARAMS, 0.7)).toBeNear(10.7, 1e-9)
		expect(Kata.nextTime(10, 0.5, PARAMS, 0.7)).toBeNear(10 + 1.25 * 0.7, 1e-9)
		expect(Kata.nextTime(10, 0.5, PARAMS, nil)).toBe(Kata.nextTime(10, 0.5, PARAMS))
		-- 今の値では 1.2〜2.0 秒 → 0.84〜1.4 秒
		local bairitsu = Kata.kankakuBairitsuOf("Kyoteki")
		expect(Kata.nextTime(0, 0, nil, bairitsu)).toBeNear(Config.Kata.Interval * 0.7, 1e-9)
		expect(Kata.nextTime(0, 0, nil, bairitsu)).toBeNear(0.84, 1e-9)
		expect(Kata.nextTime(0, 1, nil, bairitsu)).toBeNear(1.4, 1e-9)
		expect(Kata.nextTime(0, 0)).toBeNear(1.2, 1e-9)
		-- 伊賀3 の「狐白でない者」の部隊の組は強敵。伊賀2 の狐白の部隊には組が無い（間隔は今までどおり）
		local function tsuyosaOf(stageId: string, joninId: string): string?
			for _, butai in (Haichi.get(stageId) :: Haichi.Haichi).butai do
				if butai.jonin == joninId then
					return butai.tsuyosa
				end
			end
			error(`{stageId} に {joninId} の部隊が無い`)
		end
		expect(Kata.kankakuBairitsuOf(tsuyosaOf("Iga3", "KariKohakuJo"))).toBe(0.7)
		expect(Kata.kankakuBairitsuOf(tsuyosaOf("Iga2Shin", "KariKohaku"))).toBe(1)
		-- 予兆・判定・後隙は倍率を受け取らない（timelineOf は攻撃の速さだけ。狐白の型は下の検査のとおり書いた秒のまま）。
		-- 型ごとの待ち（Machi・HajimeMachi）も、強さの組では変わらない
		local kojin = (Config.Kata.Kojin :: { [string]: { [string]: Config.KataDef } }).KariKohakuJo
		expect(Kata.machiByoOf(kojin.KohakuRanbu, "KariKohakuJo")).toBe(kojin.KohakuRanbu.Machi)
		expect(Kata.machiByoOf(kojin.KohakuIai, "KariKohakuJo")).toBe(kojin.KohakuIai.Machi)
	end
)

test(
	"個体の次の型の時刻は、どこで決めても強さの組の型の間隔の倍率を通す（#331。素の Kata.nextTime を残さない）",
	function()
		local fs = require("@lune/fs")
		local kotai = fs.readFile("src/server/Services/JoninKotaiService.luau")
		local kazu = 0
		for gyo in string.gmatch(kotai, "[^\n]+") do
			if string.find(gyo, "Kata.nextTime(", 1, true) then
				kazu += 1
				-- 4 つ目の引数（倍率）まで渡している
				expect(string.find(gyo, "Kata%.nextTime%(.+, nil, .+%)") ~= nil).toBe(true)
			end
		end
		-- 出たばかりの個体と、出し終えた・やめた後（tsugiKataAt）の 2 か所
		expect(kazu).toBe(2)
		expect(string.find(kotai, "Kata.kankakuBairitsuOf(jonin.tsuyosa)", 1, true) ~= nil).toBe(true)
		expect(string.find(kotai, "Kata.kankakuBairitsuOf(if jonin then jonin.tsuyosa else nil)", 1, true) ~= nil).toBe(
			true
		)
		local _, tsugi = string.gsub(kotai, "kotai%.nextKataAt = JoninKotaiService%.tsugiKataAt%(kotai, ", "")
		expect(tsugi).toBe(2)
		-- 人物 ID・組の名前では分けない
		for _, kinshi in { '"Kyoteki"', "KataKankaku" } do
			expect(string.find(kotai, kinshi, 1, true)).toBe(nil)
		end
	end
)

test(
	"型の間隔の記録は、引いた間隔と、出し終えてから次の型を出し始めるまでの実際の秒を数える（#331）",
	function()
		expect(Kata.kankakuDumpOf(nil)).toBe(nil)
		expect(Kata.kankakuHajime(nil, 5)).toBe(nil)
		-- 出し終えて 1.4 秒の間隔を引き、1.5 秒後に次の型を出し始めた
		local k = Kata.kankakuOwari(nil, 10, 11.4, 0.7)
		expect(Kata.kankakuDumpOf(k)).toEqual({
			bairitsu = 0.7,
			kaisu = 1,
			machi = 1.4,
			saigo = 1.4,
			akiKaisu = 0,
			aki = 0,
		})
		k = Kata.kankakuHajime(k, 11.5) :: Kata.KankakuKiroku
		expect(k.owariAt).toBe(nil)
		expect(Kata.kankakuDumpOf(k)).toEqual({
			bairitsu = 0.7,
			kaisu = 1,
			machi = 1.4,
			saigo = 1.4,
			akiKaisu = 1,
			aki = 1.5,
		})
		-- 出し終える前にもう一度出し始めても数えない（反撃・拠点の攻撃など、抽選でない型をはさんだ時）
		k = Kata.kankakuHajime(k, 12) :: Kata.KankakuKiroku
		expect(k.akiKaisu).toBe(1)
		-- 2 回目: 0.84 秒を引き、1 秒後に出し始めた。平均は (1.4 + 0.84) / 2 と (1.5 + 1) / 2
		k = Kata.kankakuOwari(k, 20, 20.84, 0.7)
		k = Kata.kankakuHajime(k, 21) :: Kata.KankakuKiroku
		expect(Kata.kankakuDumpOf(k)).toEqual({
			bairitsu = 0.7,
			kaisu = 2,
			machi = 1.12,
			saigo = 0.84,
			akiKaisu = 2,
			aki = 1.25,
		})
		-- 続けて出し終えた（やめて、また出し終えた）時は、最後の時刻から測る
		k = Kata.kankakuOwari(k, 30, 31, 1)
		k = Kata.kankakuOwari(k, 32, 33, 1)
		k = Kata.kankakuHajime(k, 33.5) :: Kata.KankakuKiroku
		local dump = Kata.kankakuDumpOf(k) :: { [string]: number }
		expect(dump.bairitsu).toBe(1)
		expect(dump.kaisu).toBe(4)
		expect(dump.akiKaisu).toBe(3)
		expect(dump.aki).toBeNear((1.5 + 1 + 1.5) / 3, 0.006)
	end
)

test(
	"Config の型は、上忍と首領で ID が重ならず、止まる距離から出せて、判定が予備動作と持続の間に出る",
	function()
		local params = Config.Kata
		for id in params.Shuryo do
			expect(params.Jonin[id]).toBe(nil)
		end
		for _, entry in Kata.listOf(true, params) do
			local def = entry.def
			expect(def.Maai > params.Maai).toBe(true)
			expect(def.Weight > 0).toBe(true)
			local hits = ActionState.hits(Kata.timelineOf(def))
			expect(#hits > 0).toBe(true)
			for _, scheduled in hits do
				expect(scheduled.at >= def.YobiDosa).toBe(true)
				expect(scheduled.at <= def.YobiDosa + def.Active + 1e-9).toBe(true)
			end
		end
	end
)

test("判定ごとの時刻は、Hits の順に、繰り返す回数だけ並べる", function()
	local def = (Kata.get("Ookiri", PARAMS) :: Kata.Entry).def
	local times = Kata.hitTimesOf(Kata.timelineOf(def))
	expect(#times).toBe(1)
	expect(#times[1]).toBe(2)
	expect(times[1][1]).toBeNear(1.1, 1e-9)
	expect(times[1][2]).toBeNear(1.3, 1e-9)
end)

test(
	"踏み込む型は、判定の時刻に終わる区間で1打ぶん踏み込み、狙いは最初の判定の決めた秒前に固定する",
	function()
		local def = (Kata.get("Kiri", PARAMS) :: Kata.Entry).def
		local plan, lockAt = Kata.fumikomiOf(def, Kata.timelineOf(def), PARAMS)
		expect(lockAt).toBeNear(0.2, 1e-9)
		expect(#plan).toBe(1)
		expect(plan[1].start).toBeNear(0.38, 1e-9)
		expect(plan[1].finish).toBeNear(0.5, 1e-9)
		expect(plan[1].distance).toBe(1)
		-- 攻撃の速さで判定が早まっても、固定より前には踏み込まない
		local fast, fastLock = Kata.fumikomiOf(def, Kata.timelineOf(def, 2), PARAMS)
		expect(fastLock).toBe(0)
		expect(fast[1].start).toBeNear(0.13, 1e-9)
		expect(fast[1].finish).toBeNear(0.25, 1e-9)
	end
)

test(
	"踏み込みと追従の無い型は踏み込まず、始めから狙いを固定する（今までどおり）",
	function()
		local def = (Kata.get("Ookiri", PARAMS) :: Kata.Entry).def
		local plan, lockAt = Kata.fumikomiOf(def, Kata.timelineOf(def), PARAMS)
		expect(#plan).toBe(0)
		expect(lockAt).toBe(0)
	end
)

test(
	"Config の型は、袈裟斬りと連斬だけが1打 1 スタッド踏み込み、狙いの固定は予備動作の中で、踏み込みより前",
	function()
		local params = Config.Kata
		expect(params.NeraiKotei >= params.FumikomiJikan).toBe(true)
		expect(params.FumikomiJikan > 0 and params.TsuibiSokudo > 0).toBe(true)
		for _, entry in Kata.listOf(true, params) do
			local def = entry.def
			local fumikomi = def.Fumikomi or 0
			if entry.id == "Kesagiri" or entry.id == "Renzan" then
				expect(fumikomi).toBe(1)
			else
				-- ほかの型は今のまま（#99 の PM判断 2026-10-23 は袈裟斬りと連斬から試す）
				expect(fumikomi).toBe(0)
				expect(def.Tsuibi or 0).toBe(0)
			end
			expect((def.Tsuibi or 0) >= 0 and (def.Tsuibi or 0) <= 45).toBe(true)
			local timeline = Kata.timelineOf(def)
			local plan, lockAt = Kata.fumikomiOf(def, timeline, params)
			expect(lockAt <= timeline.Startup).toBe(true)
			for _, kukan in plan do
				expect(kukan.start >= lockAt - 1e-9).toBe(true)
			end
		end
	end
)

-- 岩と道の障壁の壁に遮られる型（#91 の PM判断 2026-10-29 朝「将の手裏剣打ちと首領の衝撃波に限定し、命中候補へ既存の岩・道の壁の
-- 見通し判定を適用」）。判定を出す位置から見通す関数は JoninKotaiService の mitooshiOf と同じく、その軍を止める落石の岩の並びを
-- Rakuseki.mitooshiOf で、道の障壁の壁（置いていなければ nil）を重ねる

-- JoninKotaiService の fireHit と同じく、型 id の1つ目の判定を水平の位置 o から向き look へ出し、当てる候補（Kata.ateruKohoOf）の
-- うち形に入った相手の名前を並べる（mitooshi が nil なら岩も壁も無い）。相手の体の半径は 1.5
local function ataruOf(
	id: string,
	o: Kata.Point,
	look: Kata.Point,
	aite: { [string]: Kata.Point },
	mitooshi: Kata.Mitooshi?
): { string }
	local entry = Kata.get(id) :: Kata.Entry
	local hit = entry.def.Hits[1]
	local shape = HitShape.fromDef(hit.Shape, Config.Hitbox.Height)
	local origin: HitShape.Origin =
		{ position = vector.create(o.x, 0, o.z), look = vector.normalize(vector.create(look.x, 0, look.z)) }
	local targets: { HitShape.Target<string> } = {}
	for name, point in aite do
		table.insert(targets, { ref = name, position = vector.create(point.x, 0, point.z), radius = 1.5 })
	end
	local names: { string } = {}
	for _, item in HitShape.query(shape, origin, Kata.ateruKohoOf(entry.def, o.x, o.z, targets, mitooshi)) do
		table.insert(names, item.ref)
	end
	table.sort(names)
	return names
end

test(
	"Config の型は、手裏剣打ちと衝撃波だけが岩と道の障壁の壁に遮られる（#91）",
	function()
		local ids: { string } = {}
		for _, entry in Kata.listOf(true, Config.Kata) do
			if Kata.saegirareru(entry.def) then
				table.insert(ids, entry.id)
			end
		end
		expect(ids).toEqual({ "Shogekiha", "Shurikenuchi" })
		-- 手裏剣打ちは上忍の型（首領も出す）、衝撃波は首領だけの型
		expect((Kata.get("Shurikenuchi", Config.Kata) :: Kata.Entry).shuryo).toBe(false)
		expect((Kata.get("Shogekiha", Config.Kata) :: Kata.Entry).shuryo).toBe(true)
	end
)

test(
	"遮られる型は、判定を出す位置から見通せない相手を当てる候補から除き、ほかの型と、見通しの関数が無いときは一覧のまま",
	function()
		local a = { ref = "A", position = vector.create(0, 0, -5), radius = 1.5 }
		local b = { ref = "B", position = vector.create(0, 0, -19), radius = 1.5 }
		local targets = { a, b }
		-- z -12 の線を挟む2点は見通せない
		local function mitooshi(_ax: number, az: number, _bx: number, bz: number): boolean
			return (az > -12) == (bz > -12)
		end
		for _, entry in Kata.listOf(true, Config.Kata) do
			local koho = Kata.ateruKohoOf(entry.def, 0, 0, targets, mitooshi)
			if entry.id == "Shurikenuchi" or entry.id == "Shogekiha" then
				expect(#koho).toBe(1)
				expect(koho[1].ref).toBe("A")
			else
				expect(koho).toBe(targets)
			end
			expect(Kata.ateruKohoOf(entry.def, 0, 0, targets, nil)).toBe(targets)
		end
		-- 見通しは判定を出す位置から見る（線の向こうから出せば、線の向こうの B だけが残る）
		local shuriken = (Kata.get("Shurikenuchi", Config.Kata) :: Kata.Entry).def
		local mukou = Kata.ateruKohoOf(shuriken, 0, -13, targets, mitooshi)
		expect(#mukou).toBe(1)
		expect(mukou[1].ref).toBe("B")
	end
)

test(
	"岩（#91 の限定再現と同じく、手前の相手と、同じ線の上の岩の向こうの相手）: 手裏剣打ちと衝撃波なら手前だけに当たり、"
		.. "岩が消えれば両方に当たる。前は岩があっても両方に当たった",
	function()
		-- 原点から北（-z）へ。手前 A は 5 先、岩の並び（z -16〜-8）の向こうの B は 19 先
		local iwa: Rakuseki.Narabi = { x = 0, z = -12, ux = 1, uz = 0, hu = 16, hv = 4 }
		local mitooshi = Rakuseki.mitooshiOf({ iwa }, nil)
		local o, kita = { x = 0, z = 0 }, { x = 0, z = -1 }
		local aite = { A = { x = 0, z = -5 }, B = { x = 0, z = -19 } }
		expect(mitooshi ~= nil).toBe(true)
		for _, id in { "Shurikenuchi", "Shogekiha" } do
			expect(ataruOf(id, o, kita, aite, mitooshi)).toEqual({ "A" })
			-- 岩が無ければ（並びが空なら見通しの関数も nil）、どちらにも当たる
			expect(ataruOf(id, o, kita, aite, Rakuseki.mitooshiOf({}, nil))).toEqual({ "A", "B" })
		end
		-- 前の版と同じく見通しを見ずに形だけで決めると、岩の向こうの B にも当たる
		local def = (Kata.get("Shurikenuchi", Config.Kata) :: Kata.Entry).def
		local shape = HitShape.fromDef(def.Hits[1].Shape, Config.Hitbox.Height)
		local origin: HitShape.Origin = { position = vector.create(0, 0, 0), look = vector.create(0, 0, -1) }
		local all = HitShape.query(shape, origin, {
			{ ref = "A", position = vector.create(0, 0, -5), radius = 1.5 },
			{ ref = "B", position = vector.create(0, 0, -19), radius = 1.5 },
		})
		expect(#all).toBe(2)
	end
)

-- 試験用ステージに道の障壁を置いたときの通れる範囲（MichiShohekiService が出撃したときに区画の目印から作る入力と同じ。
-- Zoen.spec の shikenHani と同じ作り方）
local function shikenHani(): MichiShoheki.TsukoHani
	local haichi = Haichi.get("Test") :: Haichi.Haichi
	local mejirushi = haichi.shikenMejirushi :: Haichi.ShikenMejirushi
	local kyoten: { MichiShoheki.NyuryokuKyoten } = {}
	for _, item in haichi.kyoten do
		local ichi = mejirushi.kyoten[item.id]
		table.insert(kyoten, { id = item.id, x = ichi.x, z = ichi.z, sizeX = ichi.sizeX, sizeZ = ichi.sizeZ })
	end
	local tsunagari: { MichiShoheki.NyuryokuTsunagari } = {}
	for _, item in mejirushi.tsunagari do
		table.insert(tsunagari, { kyotenA = item.kyotenA, kyotenB = item.kyotenB, keiyuten = item.keiyuten })
	end
	local shutsugeki: { MichiShoheki.NyuryokuChiten } = {}
	for index, item in mejirushi.shutsugekiChiten or {} do
		table.insert(shutsugeki, { id = tostring(index), x = item.x, z = item.z })
	end
	local taihi: { MichiShoheki.NyuryokuChiten } = {}
	for _, item in mejirushi.taihiChiten or {} do
		table.insert(taihi, { id = item.id, x = item.x, z = item.z })
	end
	local rakuseki: { MichiShoheki.NyuryokuRakuseki } = {}
	for _, item in mejirushi.rakusekiChiten do
		table.insert(rakuseki, { id = item.id, kyotenA = item.kyotenA, kyotenB = item.kyotenB, x = item.x, z = item.z })
	end
	local hani = MichiShoheki.build({
		kyoten = kyoten,
		tsunagari = tsunagari,
		shutsugeki = shutsugeki,
		taihi = taihi,
		rakuseki = rakuseki,
	})
	expect(#hani.mondai).toBe(0)
	return hani
end

test(
	"道の壁: 道の障壁を置いた試験用ステージの味方本陣の北の門（x -20〜20）の東の岩壁（Iwakabe108）を挟んで、本陣の中の首領 (32, 229) から"
		.. "本陣の中の A (29, 227) と、同じ線の上の道の B (17, 219) へ出す衝撃波と手裏剣打ちは A だけに当たり、障壁を外せば両方に"
		.. "当たる。大地割り（遮られない型）は岩壁越しの道の B2 (17, 218) に (28, 226) から今までどおり当たる",
	function()
		local hani = shikenHani()
		local function kabe(ax: number, az: number, bx: number, bz: number): boolean
			return MichiShoheki.segmentClear(hani, ax, az, bx, bz, 0)
		end
		-- JoninKotaiService の mitooshiOf と同じ形（岩は無い）
		local mitooshi = Rakuseki.mitooshiOf({}, kabe) or kabe
		local p, a, b = { x = 32, z = 229 }, { x = 29, z = 227 }, { x = 17, z = 219 }
		for _, point in { p, a, b } do
			expect(MichiShoheki.contains(hani, point.x, point.z, 2)).toBe(true)
		end
		expect(kabe(p.x, p.z, a.x, a.z)).toBe(true)
		expect(kabe(p.x, p.z, b.x, b.z)).toBe(false)
		local look = { x = a.x - p.x, z = a.z - p.z }
		for _, id in { "Shogekiha", "Shurikenuchi" } do
			expect(ataruOf(id, p, look, { A = a, B = b }, mitooshi)).toEqual({ "A" })
			expect(ataruOf(id, p, look, { A = a, B = b }, nil)).toEqual({ "A", "B" })
		end
		local p2, b2 = { x = 28, z = 226 }, { x = 17, z = 218 }
		expect(kabe(p2.x, p2.z, b2.x, b2.z)).toBe(false)
		expect(ataruOf("Daichiwari", p2, { x = b2.x - p2.x, z = b2.z - p2.z }, { B2 = b2 }, mitooshi)).toEqual({ "B2" })
	end
)

test("飛び道具の届く長さは、遮られる型だけ見通しの境目までになる（#108）", function()
	-- x = 10 に壁がある
	local mitooshi = function(ax: number, _az: number, bx: number, _bz: number): boolean
		return (ax < 10) == (bx < 10)
	end
	local shuriken = (Kata.get("Shurikenuchi", Config.Kata) :: Kata.Entry).def
	local nagasa = Kata.todokuNagasaOf(shuriken, 0, 0, 1, 0, 30, mitooshi)
	expect(nagasa > 9.5 and nagasa < 10).toBe(true)
	-- 壁の無い向き・見通しを渡さないとき・遮られない型は長さのまま
	expect(Kata.todokuNagasaOf(shuriken, 0, 0, 0, 1, 30, mitooshi)).toBe(30)
	expect(Kata.todokuNagasaOf(shuriken, 0, 0, 1, 0, 30, nil)).toBe(30)
	local kesa = (Kata.get("Kesagiri", Config.Kata) :: Kata.Entry).def
	expect(Kata.todokuNagasaOf(kesa, 0, 0, 1, 0, 30, mitooshi)).toBe(30)
end)

local KARMA = (Config.Kata.Kojin :: { [string]: { [string]: Config.KataDef } }).Karma

test(
	"カルマはカルマの型だけを選び、ほかのキャラクターの型の並びは変わらない（#108）",
	function()
		local ids = {}
		for _, entry in Kata.listOf(false, nil, "Karma") do
			table.insert(ids, entry.id)
			expect(entry.shuryo).toBe(false)
		end
		expect(ids).toEqual({
			"KarmaHitomi",
			"KarmaKama",
			"KarmaKeri",
			"KarmaMawashi",
			"KarmaMusou",
			"KarmaNage",
		})
		local ids2 = {}
		for _, entry in Kata.listOf(false, nil, "ShikenJonin1") do
			table.insert(ids2, entry.id)
		end
		expect(ids2).toEqual({ "Kesagiri", "Renzan", "Senpu", "Shurikenuchi" })
		expect((Kata.get("KarmaNage") :: Kata.Entry).def).toBe(KARMA.KarmaNage)
	end
)

test(
	"カルマの通常は 鎌→蹴り→薙ぎ の3段で、続きだけで出す蹴りは選ばれず、相手が間合いの外なら続かない（#108）",
	function()
		expect(KARMA.KarmaKama.Tsugi).toBe("KarmaKeri")
		expect(KARMA.KarmaKeri.Tsugi).toBe("KarmaNage")
		expect(KARMA.KarmaNage.Tsugi).toBe(nil)
		expect(KARMA.KarmaKeri.Weight).toBe(0)
		local keri = Kata.tsugiOf(KARMA.KarmaKama, 5) :: Kata.Entry
		expect(keri.id).toBe("KarmaKeri")
		expect(Kata.tsugiOf(KARMA.KarmaKama, KARMA.KarmaKeri.Maai + 1)).toBe(nil)
		expect(Kata.tsugiOf(KARMA.KarmaNage, 1)).toBe(nil)
		-- 続きは MaaiUchi を見ない（蹴りの後に近くの相手へ薙ぐ）
		expect((Kata.tsugiOf(KARMA.KarmaKeri, 2) :: Kata.Entry).id).toBe("KarmaNage")
	end
)

test(
	"近すぎる相手へ出さない型と、待っている型は選ばない。待ち時間が過ぎたら選ぶ（#108）",
	function()
		local entries = Kata.listOf(false, nil, "Karma")
		local function chosenAt(distance: number, machi: { [string]: number }?, now: number?): { [string]: boolean }
			local found: { [string]: boolean } = {}
			for roll = 0, 0.999, 0.01 do
				local id = Kata.choose(entries, distance, roll, machi, now)
				if id then
					found[id] = true
				end
			end
			return found
		end
		-- 近い: 瞳術と単独の薙ぎは出さず、続きだけの蹴りも出さない
		expect(chosenAt(5)).toEqual({ KarmaKama = true, KarmaMawashi = true, KarmaMusou = true })
		-- 中くらい: 瞳術・薙ぎ・回し・無双。鎌は届かない
		expect(chosenAt(10)).toEqual({ KarmaHitomi = true, KarmaMawashi = true, KarmaNage = true, KarmaMusou = true })
		-- 遠い: 瞳術だけ
		expect(chosenAt(20)).toEqual({ KarmaHitomi = true })
		expect(chosenAt(21)).toEqual({})
		-- 出た直後の個体は、HajimeMachi の型を選ばない（無双は 30 秒たってから）
		local machi = Kata.machiOf(entries, 100)
		expect(chosenAt(5, machi, 100)).toEqual({ KarmaKama = true })
		expect(chosenAt(5, machi, 130).KarmaMusou).toBe(true)
		expect(chosenAt(5, machi, 100 + KARMA.KarmaMawashi.HajimeMachi :: number)).toEqual({
			KarmaKama = true,
			KarmaMawashi = true,
		})
	end
)

test(
	"カルマの大技は、予兆が足元の範囲と同じ判定で、見てから範囲の外へ出られ、後隙が反撃の機会になる（#108 の仮の値）",
	function()
		-- プレイヤーで一番遅い歩く速さ
		local aruki = Config.Stats.Characters.KanaOni.WalkSpeed
		-- カルマの攻撃の速さ（基本の能力値の 1.2 倍。実際の時間はこれで割った後）
		local hayasa = Stats.npcBaseOf(false, "Karma").AttackSpeed
		for _, id in { "KarmaNage", "KarmaMawashi", "KarmaMusou" } do
			local def = KARMA[id]
			local timeline = Kata.timelineOf(def, hayasa)
			local shape = def.Hits[1].Shape :: any
			local deru = shape.Radius / aruki
			-- 範囲の真ん中から歩いて出られる予備動作（無双は 28 スタッドの中心から）
			expect(timeline.Startup >= deru * 0.9).toBe(true)
			-- 2026-11-03 のテストプレイで出られた 1 秒を、速くしても切らない
			expect(timeline.Startup >= 1 - 1e-6).toBe(true)
			expect(timeline.Recovery >= 0.9).toBe(true)
		end
		-- 無双は、距離 4 で攻撃の残り 0.5 秒と反応 0.3 秒を使ってから歩き出しても、最初の当たりの前に円の外へ出られる（#108 の PM判断
		-- 2026-11-03 09:06。テストプレイの金鬼で 1.99 秒）
		local musou = Kata.timelineOf(KARMA.KarmaMusou, hayasa)
		local musouHit = (musou.Hits :: { any })[1]
		local deruMade = 0.5 + 0.3 + (musouHit.Shape.Radius - 4) / aruki
		expect(deruMade < musou.Startup + (musouHit.Delay or 0)).toBe(true)
		-- PM判断の 2.4 秒の予兆を、速くしても切らない
		expect(musou.Startup >= 2.4 - 1e-6).toBe(true)
		-- 瞳術は細い扇なので横へ出る距離は短く、予備動作は 1 秒以上
		expect(Kata.timelineOf(KARMA.KarmaHitomi, hayasa).Startup >= 1 - 1e-6).toBe(true)
		-- 無双は普段もたまに選ばれる（重みと待ちは Hamari.spec.luau）。のけぞらない当たりで、受けながら歩いて出られる
		expect(KARMA.KarmaMusou.Machi :: number >= 40).toBe(true)
		expect(KARMA.KarmaMusou.Hits[1].Reaction).toBe("Flinch")
		expect(KARMA.KarmaMusou.Hits[1].Tsuranuku).toBe(true)
		expect((KARMA.KarmaMusou.Hits[1].Saigo :: any).Reaction).toBe("Knockback")
		-- 回す型は判定の終わりまで予兆を残す
		expect(KARMA.KarmaMawashi.YochoNokoru).toBe(true)
		expect(KARMA.KarmaMusou.YochoNokoru).toBe(true)
	end
)

local AUN = (Config.Kata.Kojin :: { [string]: { [string]: Config.KataDef } }).Aun

test(
	"アウンは自分の型だけを出し、払い→返し→叩きつけと続き、大きい型は待ちで間を空ける（#108）",
	function()
		local ids: { string } = {}
		for _, entry in Kata.listOf(false, nil, "Aun") do
			table.insert(ids, entry.id)
		end
		table.sort(ids)
		expect(ids).toEqual({ "AunHarai", "AunKaeshi", "AunKyojin", "AunSenpu", "AunTataki" })
		expect(AUN.AunHarai.Tsugi).toBe("AunKaeshi")
		expect(AUN.AunKaeshi.Tsugi).toBe("AunTataki")
		expect(AUN.AunTataki.Tsugi).toBe(nil)
		expect(AUN.AunKaeshi.Weight).toBe(0)
		expect(AUN.AunSenpu.Machi ~= nil and AUN.AunKyojin.Machi ~= nil).toBe(true)
		-- 大きい型の後隙は、歩いて近づいて反撃できる長さ
		expect(AUN.AunKyojin.Recovery >= 2).toBe(true)
		expect(AUN.AunSenpu.Recovery >= 1).toBe(true)
		expect(AUN.AunTataki.Recovery >= 1).toBe(true)
	end
)

test(
	"型の当たりの種類は、無双だけ Musou で、ほかの型と分からない当たりは Kata。ガードは Kata だけ防げる",
	function()
		local TekiGuard = require("./TekiGuard")
		local musou, hoka = 0, 0
		for _, kata in Config.Kata.Kojin :: { [string]: { [string]: Config.KataDef } } do
			for _, def in kata do
				if def.MusouHatsudo then
					musou += 1
					expect(Kata.kogekiOf(def)).toBe("Musou")
				else
					hoka += 1
					expect(Kata.kogekiOf(def)).toBe("Kata")
				end
			end
		end
		expect(musou > 0).toBe(true)
		expect(hoka > 0).toBe(true)
		expect(Kata.kogekiOf(nil)).toBe("Kata")
		expect(TekiGuard.fusegeru(Config.TekiGuard, "Kata")).toBe(true)
		expect(TekiGuard.fusegeru(Config.TekiGuard, "Musou")).toBe(false)
		-- 種類の無い当たり（下忍の斬り）は今までどおり防がない
		expect(TekiGuard.fusegeru(Config.TekiGuard, nil)).toBe(false)
	end
)

test("無双を除いた一覧には発動音の型だけが無く、抽選でも選ばれない（#108）", function()
	for id, kata in Config.Kata.Kojin :: { [string]: { [string]: Config.KataDef } } do
		local list = Kata.listOf(id == "Atoza", nil, id)
		local nashi = Kata.musouNashi(list)
		local musou = 0
		for _, def in kata do
			if def.MusouHatsudo then
				musou += 1
			end
		end
		expect(musou).toBe(1)
		expect(#nashi).toBe(#list - 1)
		for _, entry in nashi do
			expect(entry.def.MusouHatsudo).toBe(nil)
		end
		for roll = 0, 0.99, 0.01 do
			local kataId = Kata.choose(nashi, 0, roll) :: string
			expect(kata[kataId].MusouHatsudo).toBe(nil)
		end
	end
end)

local ATOZA = (Config.Kata.Kojin :: { [string]: { [string]: Config.KataDef } }).Atoza

test(
	"アトザは自分の型だけを出し、払い→斬り上げ→叩き下ろしと続き、大きい型は待ちで間を空ける（#108）",
	function()
		local ids: { string } = {}
		for _, entry in Kata.listOf(true, nil, "Atoza") do
			table.insert(ids, entry.id)
		end
		table.sort(ids)
		expect(ids).toEqual({
			"AtozaHarai",
			"AtozaJiwari",
			"AtozaKachiage",
			"AtozaOmagatoki",
			"AtozaShogeki",
			"AtozaTataki",
		})
		expect(ATOZA.AtozaHarai.Tsugi).toBe("AtozaKachiage")
		expect(ATOZA.AtozaKachiage.Tsugi).toBe("AtozaTataki")
		expect(ATOZA.AtozaTataki.Tsugi).toBe(nil)
		expect(ATOZA.AtozaKachiage.Weight).toBe(0)
		for _, id in { "AtozaJiwari", "AtozaShogeki", "AtozaOmagatoki" } do
			expect(ATOZA[id].Machi ~= nil and ATOZA[id].Taeru).toBe(true)
		end
		-- 大きい型の後隙は、歩いて近づいて反撃できる長さ
		expect(ATOZA.AtozaOmagatoki.Recovery >= 2).toBe(true)
		expect(ATOZA.AtozaJiwari.Recovery >= 1).toBe(true)
		expect(ATOZA.AtozaShogeki.Recovery >= 1).toBe(true)
		expect(ATOZA.AtozaTataki.Recovery >= 1).toBe(true)
	end
)

test(
	"地割りも、攻撃の速さで割った後の予兆で、反応の後に円の外へ歩いて出られる（#108）",
	function()
		local radius = ATOZA.AtozaJiwari.Hits[1].Shape.Radius :: number
		expect(0.3 + (radius - 5 + 2) / 22 < ATOZA.AtozaJiwari.YobiDosa / Config.Stats.Shuryo.AttackSpeed).toBe(true)
	end
)

test(
	"首領の攻撃の速さ 1.44 で割っても、見てから避ける型の予兆と逢魔刻の秒は能力の変更の前の長さのまま（#108）",
	function()
		local hayasa = Config.Stats.Shuryo.AttackSpeed
		expect(hayasa).toBe(1.44)
		local shuryo = Config.Kata.Shuryo
		for _, case in
			{
				{ def = ATOZA.AtozaTataki, yobi = 1 },
				{ def = ATOZA.AtozaJiwari, yobi = 1.2 },
				{ def = ATOZA.AtozaShogeki, yobi = 1 },
				{ def = ATOZA.AtozaOmagatoki, yobi = 1.8 },
				{ def = shuryo.Daichiwari, yobi = 1.2 },
				{ def = shuryo.Shogekiha, yobi = 0.9 },
			}
		do
			expect(Kata.timelineOf(case.def, hayasa).Startup).toBeNear(case.yobi, 1e-9)
		end
		-- 逢魔刻は発動の後の隙も今までの長さ
		expect(Kata.timelineOf(ATOZA.AtozaOmagatoki, hayasa).Recovery).toBeNear(2, 1e-9)
		-- 普段の払いは速くなる
		expect(Kata.timelineOf(ATOZA.AtozaHarai, hayasa).Startup < ATOZA.AtozaHarai.YobiDosa).toBe(true)
	end
)

test(
	"強敵の攻撃の速さ 1.4 でも、狐白の型の予兆・判定・後隙は書いた秒のまま（見てから避ける長さを保つ。#331）",
	function()
		-- 強敵の強さの組（Stats 節の TsuyosaKumi の Kyoteki。伊賀3 の「狐白でない者」）の攻撃の速さ
		local hayasa = Stats.npcBaseOf(false, "KariKohakuJo", "Kyoteki").AttackSpeed
		expect(hayasa).toBeNear(1.4, 1e-9)
		-- 通常の出撃で抽選に入る型（人物の型と、仮の役の変わり身）は全部、秒を攻撃の速さで割らない（Tosoku）
		local list = Kata.listOf(false, nil, "KariKohakuJo", true)
		expect(#list >= 6).toBe(true)
		local yobi: { [string]: number } = {}
		for _, entry in list do
			local def = entry.def
			expect(def.Tosoku).toBe(true)
			local hayai = Kata.timelineOf(def, hayasa)
			local moto = Kata.timelineOf(def, 1)
			expect(hayai.Startup).toBe(def.YobiDosa)
			expect(hayai.Active).toBe(def.Active)
			expect(hayai.Recovery).toBe(def.Recovery)
			expect(Kata.hitTimesOf(hayai)).toEqual(Kata.hitTimesOf(moto))
			yobi[entry.id] = hayai.Startup
		end
		-- 見てから避ける型の予兆は今の長さ（居合 0.95 秒・乱舞 2 秒）
		expect(yobi.KohakuIai).toBe(0.95)
		expect(yobi.KohakuRanbu).toBe(2)
		-- 伊賀2 の狐白と同じ型の表（強敵の専用の型は無い）
		local kojin = Config.Kata.Kojin :: { [string]: any }
		expect(kojin.KariKohakuJo).toBe(kojin.KariKohaku)
		-- 秒を割る型（上忍の共通の型）は、同じ速さで短くなる（割らないのは Tosoku の型だけ）
		local kesagiri = Config.Kata.Jonin.Kesagiri
		expect(Kata.timelineOf(kesagiri, hayasa).Startup).toBeNear(kesagiri.YobiDosa / 1.4, 1e-9)
	end
)

test("先に狙う相手を狙える間は、その相手だけに絞る（#102）", function()
	local zone = Kata.circle({ x = 0, z = 0 }, 40)
	local here = { x = 0, z = 0 }
	local function isPlayer(key: string): boolean
		return string.sub(key, 1, 1) == "P"
	end
	local genin = Kata.candidateOf("G1", here, { x = 4, z = 0 }, zone)
	local chikai = Kata.candidateOf("P1", here, { x = 30, z = 0 }, zone)
	local toi = Kata.candidateOf("P2", here, { x = 60, z = 0 }, zone)
	-- 狙えるプレイヤーがいれば、近い下忍の体を外してプレイヤーだけにする
	local shibori = Kata.yusenKoho({ genin, chikai, toi }, isPlayer, PARAMS)
	expect(#shibori).toBe(1)
	expect(Kata.chooseTarget(shibori, "G1", nil, 0, PARAMS)).toBe("P1")
	-- プレイヤーが狙えない距離なら、候補のまま（下忍の体を狙う）
	local mama = Kata.yusenKoho({ genin, toi }, isPlayer, PARAMS)
	expect(#mama).toBe(2)
	expect(Kata.chooseTarget(mama, nil, nil, 0, PARAMS)).toBe("G1")
	-- プレイヤーがいなければ候補のまま、候補が空なら空
	expect(#Kata.yusenKoho({ genin }, isPlayer, PARAMS)).toBe(1)
	expect(#Kata.yusenKoho({}, isPlayer, PARAMS)).toBe(0)
	-- 迎え撃ちの間（uchi）は、範囲の中の遠いプレイヤーも先に狙う
	local naka = Kata.candidateOf("P3", here, { x = 0, z = 39 }, Kata.circle({ x = 0, z = 60 }, 40))
	local geninNaka = Kata.candidateOf("G2", here, { x = 3, z = 0 }, zone)
	local geigeki = Kata.yusenKoho({ geninNaka, naka }, isPlayer, { AggroRange = 10 } :: any, math.huge)
	expect(#geigeki).toBe(1)
	expect(geigeki[1].key).toBe("P3")
end)

-- 仮の役の試験用の型（#194 の PM判断 2026-11-20 11:45）
local KARI = Config.Kata.Kari :: Config.KariKataSection
local KARI_YAKU = {
	"KariGanzi",
	"KariGanziAto",
	-- 十一の砦の罠の岩爺 3 人（幻術。2026-11-27）
	"KariGanziGen1",
	"KariGanziGen2",
	"KariGanziGen3",
	-- 伊賀3 の甲賀の城の岩爺と咲耶（同じ人物の別の出会い。#159）
	"KariGanziJo",
	-- 伊賀4 の連合軍の岩爺と咲耶（同じ人物の別の出会い。#362）
	"KariGanziRen",
	"KariKohaku",
	"KariKohakuAto",
	"KariKohakuJo",
	-- 伊賀4 の雑賀の副将の狐白（同じ人物の別の出会い。#399）
	"KariKohakuSai",
	-- 伊賀4 の 9 段の裏切りで絵巻蔵に現れる狐白（同じ人物の別の出会い。#415）
	"KariKohakuUra",
	"KariSakuya",
	"KariSakuyaAto",
	"KariSakuyaJo",
	"KariSakuyaRen",
}
local KARI_KATA = { "KariGanziJutsu", "KariKohakuKawarimi", "KariSakuyaKuchiyose", "KariSakuyaNage" }

-- 一覧の型 ID の並び
local function idsOf(entries: { Kata.Entry }): { string }
	local ids = {}
	for _, entry in entries do
		table.insert(ids, entry.id)
	end
	return ids
end

-- 伊賀2 の襲来側 3 人の人物の型（Kojin。#194 の本人の試遊 2026-11-24）。型 ID の順
local SANNIN: { [string]: { string } } = {
	KariSakuya = { "SakuyaKaeshi", "SakuyaRanbu", "SakuyaTobi", "SakuyaUchi" },
	KariKohaku = { "KohakuIai", "KohakuKesa", "KohakuNagi", "KohakuOroshi", "KohakuRanbu" },
	KariGanzi = { "GanziHarai", "GanziKaeshi", "GanziKatsu", "GanziShikkoku" },
}
SANNIN.KariSakuyaAto = SANNIN.KariSakuya
SANNIN.KariKohakuAto = SANNIN.KariKohaku
SANNIN.KariGanziAto = SANNIN.KariGanzi
for index = 1, 3 do
	SANNIN[`KariGanziGen{index}`] = SANNIN.KariGanzi
end
SANNIN.KariGanziJo = SANNIN.KariGanzi
SANNIN.KariSakuyaJo = SANNIN.KariSakuya
SANNIN.KariKohakuJo = SANNIN.KariKohaku
SANNIN.KariGanziRen = SANNIN.KariGanzi
SANNIN.KariSakuyaRen = SANNIN.KariSakuya
SANNIN.KariKohakuSai = SANNIN.KariKohaku
SANNIN.KariKohakuUra = SANNIN.KariKohaku

test(
	"試験用の型は既定では誰の一覧にも入らず、仮の役は人物の型だけを出して共通の型を出さない（#194）",
	function()
		local yaku = {}
		for characterId in KARI.Yaku do
			table.insert(yaku, characterId)
			-- 仮の役は Characters にいる
			expect(Characters.get(characterId) ~= nil).toBe(true)
			expect(KARI.Kata[KARI.Yaku[characterId]] ~= nil).toBe(true)
		end
		table.sort(yaku)
		expect(yaku).toEqual(KARI_YAKU)
		local kojin = Config.Kata.Kojin :: { [string]: { [string]: Config.KataDef } }
		for _, shuryo in { false, true } do
			for _, characterId in KARI_YAKU do
				-- 首領でも上忍でも、人物の通常の 3 段・チャージ・乱舞だけ（本人の試遊 2026-11-24「通常攻撃とチャージが既製品のまま」）
				local moto = Kata.listOf(shuryo, nil, characterId)
				expect({ characterId, idsOf(moto) } :: { any }).toEqual({ characterId, SANNIN[characterId] } :: { any })
				expect(Kata.listOf(shuryo, nil, characterId, false)).toEqual(moto)
				for _, entry in moto do
					expect(entry.def).toBe(kojin[characterId][entry.id])
					expect(entry.shuryo).toBe(false)
					expect(Kata.kariYakuOf(entry.id)).toBe(nil)
					-- 共通の型（袈裟斬り・連斬・旋風・手裏剣打ち・大地割り・衝撃波）は 1 つも無い
					expect(Config.Kata.Jonin[entry.id]).toBe(nil)
					expect(Config.Kata.Shuryo[entry.id]).toBe(nil)
				end
			end
		end
		-- 2 度目の出会いは最初の出会いと同じ表
		for _, id in { "KariSakuya", "KariKohaku", "KariGanzi" } do
			expect(kojin[id .. "Ato"]).toBe(kojin[id])
		end
		-- ほかの上忍（護衛と追手の仮の役、試験の上忍）は今までどおり共通の型
		expect(idsOf(Kata.listOf(false))).toEqual({ "Kesagiri", "Renzan", "Senpu", "Shurikenuchi" })
		for _, characterId in { "KariGoei1", "KariOite1", "ShikenJonin1", "Hayate" } do
			for _, shuryo in { false, true } do
				expect(Kata.listOf(shuryo, nil, characterId)).toEqual(Kata.listOf(shuryo))
			end
		end
	end
)

test(
	"試験用の型は、入れた間だけ仮の役の人物の型に加わり、ほかのキャラクターには加わらない（#194）",
	function()
		-- 人物の型（Kojin）に、試験用の型を足して ID の順に並べたもの
		local function kuwaeta(characterId: string, kari: { string }): { string }
			local ids = table.clone(SANNIN[characterId])
			table.move(kari, 1, #kari, #ids + 1, ids)
			table.sort(ids)
			return ids
		end
		for _, shuryo in { false, true } do
			for _, characterId in { "KariSakuya", "KariSakuyaAto" } do
				expect(idsOf(Kata.listOf(shuryo, nil, characterId, true))).toEqual(
					kuwaeta(characterId, { "KariSakuyaKuchiyose", "KariSakuyaNage" })
				)
			end
			for _, characterId in { "KariGanzi", "KariGanziAto" } do
				expect(idsOf(Kata.listOf(shuryo, nil, characterId, true))).toEqual(
					kuwaeta(characterId, { "KariGanziJutsu" })
				)
			end
			for _, characterId in { "KariKohaku", "KariKohakuAto" } do
				expect(idsOf(Kata.listOf(shuryo, nil, characterId, true))).toEqual(
					kuwaeta(characterId, { "KariKohakuKawarimi" })
				)
			end
			-- 仮の役でないキャラクターは、入れても同じ（護衛と追手の仮の役、試験の上忍、キャラクターごとの型を持つ将）
			for _, characterId in { "KariGoei1", "KariOite1", "ShikenJonin1", "Hayate", "Karma", "Aun", "Atoza" } do
				expect(Kata.listOf(shuryo, nil, characterId, true)).toEqual(Kata.listOf(shuryo, nil, characterId))
			end
			expect(Kata.listOf(shuryo, nil, nil, true)).toEqual(Kata.listOf(shuryo))
		end
		-- 加えた型は首領だけの型ではない
		for _, entry in Kata.listOf(false, nil, "KariGanzi", true) do
			expect(entry.shuryo).toBe(false)
		end
	end
)

test(
	"試験用の型の ID は今の型と重ならず、その人物の仮の役だけが出せる（#194）",
	function()
		local ids = {}
		for yaku, list in KARI.Kata do
			for id, def in list do
				table.insert(ids, id)
				expect(Config.Kata.Jonin[id]).toBe(nil)
				expect(Config.Kata.Shuryo[id]).toBe(nil)
				for _, kojin in Config.Kata.Kojin :: { [string]: { [string]: Config.KataDef } } do
					expect(kojin[id]).toBe(nil)
				end
				local entry = Kata.get(id) :: Kata.Entry
				expect(entry.id).toBe(id)
				expect(entry.def).toBe(def)
				expect(entry.shuryo).toBe(false)
				expect(Kata.kariYakuOf(id)).toBe(yaku)
				for characterId, hito in KARI.Yaku do
					expect(Kata.kariDaseru(characterId, id)).toBe(hito == yaku)
				end
				for _, characterId in { "KariGoei1", "ShikenJonin1", "Karma", "Hayate" } do
					expect(Kata.kariDaseru(characterId, id)).toBe(false)
				end
			end
		end
		table.sort(ids)
		expect(ids).toEqual(KARI_KATA)
		-- 今の型は誰でも出せる（首領だけの型は呼ぶ側が確かめる）
		for _, id in { "Kesagiri", "Daichiwari", "KarmaMusou" } do
			expect(Kata.kariYakuOf(id)).toBe(nil)
			expect(Kata.kariDaseru("KariSakuya", id)).toBe(true)
			expect(Kata.kariDaseru("ShikenJonin1", id)).toBe(true)
		end
		expect(Kata.kariOf("ShikenJonin1")).toBe(nil)
		expect(Kata.kariOf(nil)).toBe(nil)
		-- Kari の表が無い設定でも今までどおり
		expect(Kata.kariOf("KariSakuya", PARAMS)).toBe(nil)
		expect(Kata.kariYakuOf("KariSakuyaNage", PARAMS)).toBe(nil)
		expect(Kata.get("KariSakuyaNage", PARAMS)).toBe(nil)
		expect(Kata.listOf(false, PARAMS, "KariSakuya", true)).toEqual(Kata.listOf(false, PARAMS))
	end
)

test("試験用の型の秒は攻撃の速さで割らず、今の型は今までどおり割る（#194）", function()
	for _, list in KARI.Kata do
		for _, def in list do
			expect(def.Tosoku).toBe(true)
			local moto = Kata.timelineOf(def)
			expect(moto.Startup).toBe(def.YobiDosa)
			for _, rate in { 1, 1.44, 0.8 } do
				expect(Kata.timelineOf(def, rate)).toEqual(moto)
			end
		end
	end
	-- 今の型は割らない印を持たず、予備動作がある（体の光を出さないのは予備動作 0 秒の型だけ）
	local function tashikameru(def: Config.KataDef)
		expect(def.Tosoku).toBe(nil)
		expect(def.YobiDosa > 0).toBe(true)
		expect(Kata.timelineOf(def, 1.44).Startup).toBeNear(def.YobiDosa / 1.44)
		expect(ActionState.duration(Kata.timelineOf(def, 0.8))).toBeNear(
			(def.YobiDosa + def.Active + def.Recovery) / 0.8
		)
	end
	for _, def in Config.Kata.Jonin do
		tashikameru(def)
	end
	for _, def in Config.Kata.Shuryo do
		tashikameru(def)
	end
	for characterId, kojin in Config.Kata.Kojin :: { [string]: { [string]: Config.KataDef } } do
		for _, def in kojin do
			-- 伊賀3 の甲賀の敵将 5 人（#294〜#298）の人物の型も同じ（人物の動きのある型に Tosoku が付くことは Ugoki.spec.luau が
			-- 確かめる。上忍の共通の型を写している間の、写した型と動きの無い大技は割る）
			local koga = Ugoki.hitoOf(characterId) ~= nil and not KARI.Yaku[characterId] and def.Tosoku == true
			-- 狙撃の型（#409）は秒を狙撃の行（段の表の狙撃と同じ 3 秒）から読むので、動きが無くても割らない。孫市・弁天（#409・#410 の
			-- PM判断 2026-12-10 08:45）は人物の動きが入る前から、表の全部の型を割らない（動きは後から表の秒に合わせる）
			local hyoGoto = characterId == "KariMagoichi" or characterId == "KariBenten"
			if KARI.Yaku[characterId] or koga or def.Sogeki or hyoGoto then
				-- 伊賀2 の襲来側 3 人の人物の型は、人物の動き（Ugoki.luau）の秒に合わせるので割らない。予備動作はある
				expect(def.Tosoku).toBe(true)
				expect(def.YobiDosa > 0).toBe(true)
				expect(Kata.timelineOf(def, 1.44)).toEqual(Kata.timelineOf(def))
			else
				tashikameru(def)
			end
		end
	end
end)

test(
	"試験用の型の当たり・間合い・重みは今の型からの借り物で、秒だけが違う（#194）",
	function()
		-- 借りた元の定義の秒だけを替え、割らない印を足したものと同じ
		local function karita(moto: Config.KataDef, yobiDosa: number, active: number, recovery: number): Config.KataDef
			local def = table.clone(moto)
			def.YobiDosa, def.Active, def.Recovery = yobiDosa, active, recovery
			def.Tosoku = true
			return def
		end
		expect(KARI.Kata.Sakuya.KariSakuyaNage).toEqual(karita(Config.Kata.Jonin.Shurikenuchi, 0.62, 0.1, 1.38))
		expect(KARI.Kata.Sakuya.KariSakuyaKuchiyose).toEqual(karita(Config.Kata.Jonin.Senpu, 0.9, 0.1, 0.87))
		-- 岩爺の術は、借りた型に幻術の見た目（Enshutsu。#194 の本人の依頼 2026-11-24）だけを足したもの。判定の形・威力・秒・
		-- 間合い・重みは借りた型のまま（足したのは見た目の欄 1 つ）
		local jutsu = karita(Config.Kata.Shuryo.Daichiwari, 1.87, 0.1, 0.73)
		jutsu.Enshutsu = KARI.Kata.Ganzi.KariGanziJutsu.Enshutsu
		expect(jutsu.Enshutsu ~= nil).toBe(true)
		expect((jutsu.Enshutsu :: Config.KataEnshutsuDef).Kind).toBe("Genjutsu")
		expect(KARI.Kata.Ganzi.KariGanziJutsu).toEqual(jutsu)
		-- 狐白の変わり身の候補は判定も予備動作も無く、間合いと重みは袈裟斬りと同じ。足したのは横への移動だけ（Kawarimi.spec.luau）
		local kawarimi = KARI.Kata.Kohaku.KariKohakuKawarimi
		expect(kawarimi).toEqual({
			Tosoku = true,
			Maai = Config.Kata.Jonin.Kesagiri.Maai,
			Weight = Config.Kata.Jonin.Kesagiri.Weight,
			YobiDosa = 0,
			Active = 0,
			Recovery = 1.2,
			Kawashi = { Kyori = 10, Hajime = 0.25, Jikan = 0.4, Saitei = 4 },
			Hits = {},
		})
		local timeline = Kata.timelineOf(kawarimi, 1.44)
		expect(#ActionState.hits(timeline)).toBe(0)
		expect(#Kata.hitTimesOf(timeline)).toBe(0)
		expect(ActionState.duration(timeline)).toBe(1.2)
		local plan, lockAt = Kata.fumikomiOf(kawarimi, timeline)
		expect(#plan).toBe(0)
		expect(lockAt).toBe(0)
		-- 投げは手裏剣打ちと同じく、向きを始めに固定する（追従と踏み込みが無い。手裏剣の見た目の向きを型の始めに書く）
		local nage = KARI.Kata.Sakuya.KariSakuyaNage
		expect(nage.Tsuibi).toBe(nil)
		expect(nage.Fumikomi).toBe(nil)
		-- 岩爺の術の円の予兆は、大地割りの割った後の 1.2 秒以上
		expect(KARI.Kata.Ganzi.KariGanziJutsu.YobiDosa >= Config.Kata.Shuryo.Daichiwari.YobiDosa / 1.44).toBe(true)
	end
)

test(
	"口寄せの候補の予兆は 0.8〜0.9 秒で旋風より短くなく、後隙は前より軽い（#194 の PM判断 2026-11-20 13:45）",
	function()
		local kuchiyose = KARI.Kata.Sakuya.KariSakuyaKuchiyose
		local senpu = Config.Kata.Jonin.Senpu
		-- 割らない型なので、どの攻撃の速さでも予兆はこの秒（前は 0.4 秒で避ける間が無かった）
		for _, rate in { 1, 1.44, 0.8 } do
			local timeline = Kata.timelineOf(kuchiyose, rate)
			expect(timeline.Startup >= 0.8 - 1e-9 and timeline.Startup <= 0.9 + 1e-9).toBe(true)
		end
		-- 借りた元の旋風（上忍は攻撃の速さ 1 で割る）の予兆より短くない
		expect(kuchiyose.YobiDosa >= senpu.YobiDosa / Config.Stats.Jonin.AttackSpeed).toBe(true)
		-- 当たりの後を延ばさない（前の 1.133 秒より短い）
		expect(kuchiyose.Recovery < 1.133).toBe(true)
		expect(kuchiyose.Active).toBe(senpu.Active)
	end
)

test(
	"試験用の型を入れている間に武器を見えなくするのは、咲耶と岩爺の仮の役だけ（#194 の PM判断 2026-11-20 13:45）",
	function()
		for _, characterId in { "KariSakuya", "KariSakuyaAto", "KariGanzi", "KariGanziAto" } do
			expect(Kata.kariBukiNashi(characterId)).toBe(true)
		end
		-- 狐白は刀の人物なので持ったまま。仮の役でないキャラクターも変えない
		for _, characterId in
			{ "KariKohaku", "KariKohakuAto", "KariGoei1", "KariOite1", "ShikenJonin1", "Hayate", "Karma" }
		do
			expect(Kata.kariBukiNashi(characterId)).toBe(false)
		end
		expect(Kata.kariBukiNashi(nil)).toBe(false)
		-- 見えなくする人物は Kari の人物（型を持つ）で、その仮の役は Characters で右手に武器を持つ
		for yaku in KARI.BukiNashi :: { [string]: boolean } do
			expect(KARI.Kata[yaku] ~= nil).toBe(true)
		end
		for characterId in KARI.Yaku do
			expect(Characters.teBukiOf(characterId) ~= nil).toBe(true)
		end
		-- Kari の表か BukiNashi が無い設定では誰も変えない
		expect(Kata.kariBukiNashi("KariSakuya", PARAMS)).toBe(false)
		local nashi = table.clone(Config.Kata) :: any
		nashi.Kari = { Yaku = KARI.Yaku, Kata = KARI.Kata }
		expect(Kata.kariBukiNashi("KariSakuya", nashi)).toBe(false)
	end
)

test("入れた間の抽選は、間合いに入った試験用の型も重みで選ぶ（#194）", function()
	local function erabu(characterId: string, distance: number): { [string]: boolean }
		local found = {}
		for roll = 0, 0.999, 0.001 do
			found[Kata.choose(Kata.listOf(false, nil, characterId, true), distance, roll) :: string] = true
		end
		return found
	end
	-- 近い相手には人物の通常と口寄せ・投げ、離れた相手には通常の 1 段目と投げ。共通の型は選ばない
	local chikai = erabu("KariSakuya", 5)
	expect(chikai.KariSakuyaKuchiyose and chikai.KariSakuyaNage and chikai.SakuyaUchi and chikai.SakuyaRanbu).toBe(true)
	expect(chikai.Kesagiri or chikai.Senpu or chikai.Shurikenuchi).toBe(nil)
	expect(erabu("KariSakuya", 20)).toEqual({ KariSakuyaNage = true, SakuyaUchi = true })
	expect(erabu("KariGanzi", 7.5)).toEqual({
		GanziHarai = true,
		GanziKatsu = true,
		GanziShikkoku = true,
		KariGanziJutsu = true,
	})
	expect(erabu("KariGanzi", 13)).toEqual({ GanziShikkoku = true })
	-- 岩爺は遠くへ届く型を持たない（前は手裏剣打ち）
	expect(Kata.choose(Kata.listOf(true, nil, "KariGanzi", true), 20, 0.5)).toBe(nil)
	expect(erabu("KariKohakuAto", 6.5).KariKohakuKawarimi).toBe(true)
	expect(erabu("KariKohakuAto", 7.5).KariKohakuKawarimi).toBe(nil)
end)

test(
	"伊賀2 の襲来側 3 人は、通常が 3 段でつながり、乱舞はカルマの無双と同じ重みと待ちで、見てから円の外へ出られる（#194 の本人の試遊 2026-11-24）",
	function()
		local kojin = Config.Kata.Kojin :: { [string]: { [string]: Config.KataDef } }
		local karma = kojin.Karma.KarmaMusou
		-- プレイヤーで一番遅い歩く速さ
		local aruki = Config.Stats.Characters.KanaOni.WalkSpeed
		local dan: { [string]: { string } } = {
			KariSakuya = { "SakuyaUchi", "SakuyaKaeshi", "SakuyaTobi" },
			KariKohaku = { "KohakuKesa", "KohakuNagi", "KohakuOroshi" },
			KariGanzi = { "GanziHarai", "GanziKaeshi", "GanziKatsu" },
		}
		for characterId, narabi in dan do
			local kata = kojin[characterId]
			local ichi, ni, san = kata[narabi[1]], kata[narabi[2]], kata[narabi[3]]
			-- 1 段目から選び、2 段目は続きだけ（Weight 0）。3 段目で吹き飛ばす
			expect(ichi.Weight > 0).toBe(true)
			expect(ichi.Tsugi).toBe(narabi[2])
			expect(ni.Weight).toBe(0)
			expect(ni.Tsugi).toBe(narabi[3])
			expect(san.Tsugi).toBe(nil)
			expect(ichi.Hits[1].Reaction).toBe("Flinch")
			expect(ni.Hits[1].Reaction).toBe("Flinch")
			expect(ni.Hits[1].Tsuranuku).toBe(true)
			expect(san.Hits[1].Reaction).toBe("Knockback")
			expect(san.Hits[1].Futtobi).toBe(true)
			-- 続きは、前の段の間合いの相手に届く（Kata.tsugiOf が続けられる）
			expect((Kata.tsugiOf(ichi, ichi.Maai) :: Kata.Entry).id).toBe(narabi[2])
			expect((Kata.tsugiOf(ni, ni.Maai) :: Kata.Entry).id).toBe(narabi[3])
			-- 3 段目の後隙は、近づいて反撃できる長さ
			expect(san.Recovery >= 0.8).toBe(true)
			-- 乱舞は 1 つだけで、重み・待ち・出てからの待ちはカルマの無双と同じ
			local ranbu: Config.KataDef? = nil
			for _, def in kata do
				if def.MusouHatsudo then
					expect(ranbu).toBe(nil)
					ranbu = def
				end
			end
			local musou = ranbu :: Config.KataDef
			expect(musou.Weight).toBe(karma.Weight)
			expect(musou.Machi).toBe(karma.Machi)
			expect(musou.HajimeMachi).toBe(karma.HajimeMachi)
			expect(musou.Taeru).toBe(true)
			expect(musou.YochoNokoru).toBe(true)
			-- 当たるたびにのけぞり、最後の 1 回で吹き飛ばす（カルマの無双と同じ）
			local hit = musou.Hits[1]
			expect(hit.Reaction).toBe("Flinch")
			expect(hit.Tsuranuku).toBe(true)
			expect((hit.Repeat :: number) >= 5).toBe(true)
			expect(hit.Saigo).toEqual(karma.Hits[1].Saigo)
			-- 距離 4 で攻撃の残り 0.5 秒と反応 0.3 秒を使ってから歩き出しても、最初の当たりの前に円の外へ出られる
			local timeline = Kata.timelineOf(musou, 1.44)
			local hankei = (hit.Shape :: any).Radius :: number
			expect(0.5 + 0.3 + (hankei - 4) / aruki < timeline.Startup + (hit.Delay or 0)).toBe(true)
			expect(timeline.Recovery >= 2).toBe(true)
			-- 判定は Active の中に収まる
			local saigoNoAtari = (hit.Delay or 0) + ((hit.Repeat :: number) - 1) * (hit.Interval :: number)
			expect(saigoNoAtari < musou.Active).toBe(true)
			-- 出た直後は乱舞を選ばず、30 秒たってから選ぶ。出したら 45 秒は選ばない
			local entries = Kata.listOf(false, nil, characterId, true)
			local machi = Kata.machiOf(entries, 100)
			local function erabareru(now: number): boolean
				for roll = 0, 0.999, 0.001 do
					local id = Kata.choose(entries, 5, roll, machi, now)
					if id and (Kata.get(id) :: Kata.Entry).def.MusouHatsudo then
						return true
					end
				end
				return false
			end
			expect(erabareru(100)).toBe(false)
			expect(erabareru(129.9)).toBe(false)
			expect(erabareru(130)).toBe(true)
			-- 乱舞を除いた一覧（プレイヤーを狙わないとき）には無い
			for _, entry in Kata.musouNashi(entries) do
				expect(entry.def.MusouHatsudo).toBe(nil)
			end
		end
		-- 狐白のチャージ（抜き打ち）は、扇の半径を歩いて出られる予備動作と、反撃できる後隙を持つ
		local iai = kojin.KariKohaku.KohakuIai
		expect(iai.Charge).toBe(true)
		expect(iai.YobiDosa >= (iai.Hits[1].Shape :: any).Radius / aruki * 0.9).toBe(true)
		expect(iai.Recovery >= 1).toBe(true)
		expect(iai.Machi ~= nil).toBe(true)
		-- 咲耶の通常は手裏剣を打つ。向きを始めに固定する（追従と踏み込みが無い。手裏剣の見た目の向きを型の始めに書く）
		for _, id in dan.KariSakuya do
			local def = kojin.KariSakuya[id]
			expect(def.Tsuibi).toBe(nil)
			expect(def.Fumikomi).toBe(nil)
			expect(def.Saegirareru).toBe(true)
			expect(#def.Hits).toBe(1)
			expect(def.Hits[1].Mitame).toBe("Shuriken")
		end
	end
)

test("向きを上から見て時計回りに回す（北 → 東 → 南 → 西。#194 の撮影用）", function()
	-- x は東、z は南が +。北は (0, -1)
	local x, z = Kata.mawasu(0, -1, 90)
	expect(x).toBeNear(1)
	expect(z).toBeNear(0)
	x, z = Kata.mawasu(0, -1, 180)
	expect(x).toBeNear(0)
	expect(z).toBeNear(1)
	x, z = Kata.mawasu(0, -1, -90)
	expect(x).toBeNear(-1)
	expect(z).toBeNear(0)
	-- 長さは変わらず、0 度はそのまま
	x, z = Kata.mawasu(3, 4, 0)
	expect(x).toBe(3)
	expect(z).toBe(4)
	x, z = Kata.mawasu(3, 4, 37)
	expect(math.sqrt(x * x + z * z)).toBeNear(5)
end)

test(
	"仮の役の試験用の型は、伊賀2 の新しい配置と、同じ人物（岩爺・咲耶）の出る伊賀3 の骨組みだけ出撃したときから入れておく（#194 の PM追記 2026-11-23、#159）",
	function()
		expect(Kata.kariKiteiOf("Iga2Shin")).toBe(true)
		expect(Kata.kariKiteiOf("Iga3")).toBe(true)
		expect(Kata.kariKiteiOf("Iga1")).toBe(false)
		expect(Kata.kariKiteiOf("Test")).toBe(false)
		expect(Kata.kariKiteiOf(nil)).toBe(false)
		-- 入れるステージは、試験用の型を持つ仮の役が出るステージ
		local kari = Config.Kata.Kari
		for stageId in (kari and kari.Stage or {}) :: { [string]: boolean } do
			local stage = Stages.get(stageId) :: Stages.Stage
			local iru = false
			for _, id in stage.npcs do
				if kari and kari.Yaku[id] ~= nil then
					iru = true
				end
			end
			expect(iru).toBe(true)
		end
	end
)

test(
	"型の待ちの倍率は、表にあるキャラクターの Machi と HajimeMachi にだけ掛かる。十一の砦の罠の岩爺 3 人は乱舞を短い間隔で出し、ほかの岩爺は変わらない（#202）",
	function()
		local shikkoku = ((Config.Kata.Kojin :: any).KariGanzi.GanziShikkoku) :: Config.KataDef
		local machi = shikkoku.Machi :: number
		local hajime = shikkoku.HajimeMachi :: number
		-- 表に無いキャラクターと、ID を渡さないときは 1
		expect(Kata.machiBairitsuOf(nil)).toBe(1)
		expect(Kata.machiBairitsuOf("KariGanzi")).toBe(1)
		expect(Kata.machiBairitsuOf("KariGanziAto")).toBe(1)
		expect(Kata.machiByoOf(shikkoku, "KariGanzi")).toBe(machi)
		expect(Kata.machiByoOf(shikkoku, nil)).toBe(machi)
		for index = 1, 3 do
			local id = `KariGanziGen{index}`
			local bairitsu = Kata.machiBairitsuOf(id)
			expect(bairitsu > 0 and bairitsu < 1).toBe(true)
			expect(Kata.machiByoOf(shikkoku, id)).toBeNear(machi * bairitsu, 1e-9)
			-- 型の表は岩爺と同じもの（型 ID を増やさない）。予兆と当たりは変わらない
			expect((Config.Kata.Kojin :: any)[id]).toBe((Config.Kata.Kojin :: any).KariGanzi)
			-- 出てから最初の 1 回までも同じ倍率
			local entries = Kata.listOf(false, nil, id, true)
			expect(Kata.machiOf(entries, 100, id).GanziShikkoku).toBeNear(100 + hajime * bairitsu, 1e-9)
			expect(Kata.machiOf(entries, 100).GanziShikkoku).toBe(100 + hajime)
			-- 短くしても、乱舞 1 回の長さ（予備動作 + 判定 + 後隙）よりは長い（出し終わる前に次を選ばない）
			local nagasa = (shikkoku.YobiDosa :: number) + (shikkoku.Active :: number) + (shikkoku.Recovery :: number)
			expect((Kata.machiByoOf(shikkoku, id) :: number) > nagasa).toBe(true)
		end
		-- Machi の無い型は nil
		local nashi = table.clone(shikkoku)
		nashi.Machi = nil
		expect(Kata.machiByoOf(nashi, "KariGanziGen1")).toBe(nil)
	end
)

test(
	"伊賀3 の甲賀の敵将の大技は、予兆の秒と当たりの秒が表から引ける（#251）",
	function()
		local kojin = Config.Kata.Kojin :: { [string]: { [string]: Config.KataDef } }
		-- 予兆（予備動作）の秒・最初の当たりの秒・最後の当たりの秒（攻撃の速さ 1）
		local kitai = {
			KariOto = { "OtoUsagi", 1.0, 1.0, 1.0 },
			KariUka = { "UkaKyubi", 1.4, 1.4, 2.1 },
			KariOen = { "OenIto", 1.5, 1.5, 1.8 },
			-- コンガ・イズナ（#279）
			KariKogaBan2 = { "KongaTosshin", 1.2, 1.2, 1.5 },
			KariKogaBan4 = { "IzunaKudagitsune", 1.2, 1.2, 1.8 },
		}
		for id, row in kitai do
			local kataId = row[1] :: string
			local def = kojin[id][kataId]
			expect(`{id}:{def ~= nil}`).toBe(`{id}:true`)
			expect(def.MusouHatsudo).toBe(true)
			expect(def.YochoNokoru).toBe(true)
			local timeline = Kata.timelineOf(def)
			local times = Kata.hitTimesOf(timeline)[1]
			expect(timeline.Startup).toBe(row[2])
			expect(math.abs(times[1] - (row[3] :: number)) < 1e-9).toBe(true)
			expect(math.abs(times[#times] - (row[4] :: number)) < 1e-9).toBe(true)
			-- 通常の型も持つ。人物の通常の型（#294〜#298）を持つ人物は自分の型だけ（通常の 3 段・チャージ・乱舞の 5 つ以上）、
			-- まだ持たない人物は上忍の共通の型
			local ids = {}
			local kazu = 0
			for _, entry in Kata.listOf(false, nil, id) do
				ids[entry.id] = true
				kazu += 1
			end
			expect(ids[kataId]).toBe(true)
			if ids.Kesagiri then
				expect(ids.Kesagiri and ids.Renzan).toBe(true)
			else
				expect({ id, kazu >= 5 } :: { any }).toEqual({ id, true } :: { any })
				for name in Config.Kata.Jonin :: { [string]: Config.KataDef } do
					expect({ id, name, ids[name] } :: { any }).toEqual({ id, name, nil } :: { any })
				end
			end
		end
	end
)

test(
	"判定の仮エフェクトの色は軍だけで決まり、味方軍は軍の色、敵軍は今までの橙（#332）",
	function()
		-- 表の値を軍で引くだけ（人物・ステージ・型を受け取らない）
		expect(Kata.hanteiIroOf("Mikatagun", PARAMS)).toEqual({ 1, 2, 3 })
		expect(Kata.hanteiIroOf("Tekigun", PARAMS)).toEqual({ 4, 5, 6 })
		-- 敵軍は直す前の値（JoninKotaiService の KATA_COLOR。255, 160, 80）のまま
		expect(Kata.hanteiIroOf("Tekigun")).toEqual({ 255, 160, 80 })
		-- 味方軍は軍の色（Colors.luau の Colors.Gun.Mikatagun。伊賀2 の付いてくる人物の仮エフェクトの色）と同じ値。
		-- Colors.luau は Color3 を使うので require せず、書いてある値を読んで比べる（新しい色を作っていない）
		local mikata = Kata.hanteiIroOf("Mikatagun")
		expect(mikata).toEqual({ 60, 130, 230 })
		local colors = testkit.readFile("src/shared/Colors.luau") :: string
		local gunStart = string.find(colors, "Colors.Gun = {", 1, true) :: number
		local gunEnd = string.find(colors, "}", gunStart, true) :: number
		local gun = string.sub(colors, gunStart, gunEnd)
		expect(string.find(gun, `Mikatagun = Color3.fromRGB({mikata[1]}, {mikata[2]}, {mikata[3]}),`, 1, true) ~= nil).toBe(
			true
		)
		-- 敵軍の色と取り違えていない
		expect(table.concat(mikata, ",") ~= table.concat(Kata.hanteiIroOf("Tekigun"), ",")).toBe(true)
	end
)

test(
	"上忍と首領の個体の仮エフェクトは 1 か所で軍の色を引き、付いてくる人物と同じ色・同じ透明度で出す（#332）",
	function()
		local function countOf(source: string, word: string): number
			local count, from = 0, 1
			while true do
				local found = string.find(source, word, from, true)
				if not found then
					return count
				end
				count += 1
				from = found + #word
			end
		end
		local kotai = testkit.readFile("src/server/Services/JoninKotaiService.luau") :: string
		-- 仮エフェクトを出すのは判定を出す 1 か所だけで、個体の軍で色を引く（人物 ID・ステージ ID を見ない）
		expect(countOf(kotai, "Vfx.shape(")).toBe(1)
		expect(countOf(kotai, "Vfx.shape(shape, origin, KATA_COLORS[kotai.gun], KATA_TOUMEI)")).toBe(1)
		-- 色は Kata.hanteiIroOf から作り、このファイルに色の値を書かない
		expect(countOf(kotai, 'Color3.fromRGB(table.unpack(Kata.hanteiIroOf("Tekigun")))')).toBe(1)
		expect(countOf(kotai, 'Color3.fromRGB(table.unpack(Kata.hanteiIroOf("Mikatagun")))')).toBe(1)
		expect(countOf(kotai, "Color3.fromRGB(255, 160, 80)")).toBe(0)
		expect(countOf(kotai, "local KATA_TOUMEI = 0.82\n")).toBe(1)
		-- 付いてくる人物（味方軍）は軍の色と同じ透明度で出している（こちらは変えていない）
		local tsuiju = testkit.readFile("src/server/Services/TsuijuService.luau") :: string
		expect(countOf(tsuiju, 'local GUN = "Mikatagun"\n')).toBe(1)
		expect(countOf(tsuiju, "Vfx.shape(shape, origin, Colors.Gun[GUN], 0.82)")).toBe(1)
	end
)

test(
	"持ち場に留めている将の追いかける範囲（#447）: 持ち場から、留める半径 × TomeruOi の円。円の外の相手へ近づく先も、円の外の点も、留める半径の中に収まる。ふだんの範囲（ChaseRadius の円）は変わらない",
	function()
		local mochiba = { x = 130, z = 520 }
		local hani = Kata.tomeruHaniOf(mochiba, 8, PARAMS)
		-- 円の中の点はそのまま、外の点は縁（半径 6）へ寄せる
		expect(hani({ x = 133, z = 524 })).toEqual({ x = 133, z = 524 })
		for _, ten in { { x = 130, z = 420 }, { x = 250, z = 520 }, { x = 10, z = 400 }, { x = 136.1, z = 520 } } do
			local yoseta = hani(ten)
			expect(Kata.distance(mochiba, yoseta) <= 8 * PARAMS.TomeruOi + 1e-6).toBe(true)
			expect(Kata.distance(mochiba, yoseta) <= 8).toBe(true)
			-- 相手へ近づいて止まる位置も、留める半径の中
			for _, here in { mochiba, { x = 134, z = 516 }, { x = 124, z = 520 } } do
				local saki = Kata.approachPoint(here, ten, hani)
				expect(Kata.distance(mochiba, saki) <= 8).toBe(true)
			end
		end
		-- 100 先の相手は、円の外へ Maai より出ているので狙わない（追わない）。円のすぐ外の相手は迎え撃つ
		local toi = Kata.candidateOf("toi", mochiba, { x = 130, z = 420 }, hani)
		expect(Kata.canTarget(toi, PARAMS)).toBe(false)
		local chikai = Kata.candidateOf("chikai", mochiba, { x = 130, z = 511 }, hani)
		expect(Kata.canTarget(chikai, PARAMS)).toBe(true)
		-- 既定の値でも留める半径の中（割合は 0〜1）
		expect(Config.Kata.TomeruOi > 0 and Config.Kata.TomeruOi <= 1).toBe(true)
		local kitei = Kata.tomeruHaniOf(mochiba, 8)
		expect(Kata.distance(mochiba, kitei({ x = 130, z = 0 })) <= 8).toBe(true)
		-- ふだんの範囲は今までどおり ChaseRadius の円
		local fudan = Kata.circle(mochiba, PARAMS.ChaseRadius)
		expect(fudan({ x = 130, z = 420 })).toEqual({ x = 130, z = 480 })
	end
)

test(
	"伊賀4 のイチヤ（#412）は人物の型だけを出し、忍びいろはは孫市の狙撃と同じ口で Iroha の行を読む（予備動作は行の Nerai で割らない、判定を持たない、光る字）",
	function()
		local KosenFuri = require("./KosenFuri")
		local Tobidogu = require("./Tobidogu")
		local kojin = Kata.kojinOf("KariIchiya") :: { [string]: Config.KataDef }
		expect(kojin ~= nil).toBe(true)
		-- 上忍の共通の型は写さない（首領の型も出さない）
		for _, shuryo in { false, true } do
			for _, entry in Kata.listOf(shuryo, nil, "KariIchiya") do
				expect(string.sub(entry.id, 1, 6)).toBe("Ichiya")
				expect(entry.def == kojin[entry.id]).toBe(true)
			end
		end
		-- 通常の 3 段は 1 段目から続く
		expect(kojin.IchiyaHarai.Tsugi).toBe("IchiyaHane")
		expect(kojin.IchiyaHane.Tsugi).toBe("IchiyaHitofude")
		expect(kojin.IchiyaHane.Weight).toBe(0)
		expect(kojin.IchiyaHitofude.Weight).toBe(0)
		expect(kojin.IchiyaOmoji.Charge).toBe(true)
		expect(kojin.IchiyaRanbu.MusouHatsudo).toBe(true)
		expect((Config.Kata.Hamari :: any).KariIchiya.Kata).toBe("IchiyaRanbu")
		-- 忍びいろは: 狙撃の型と同じ口（型の欄 Sogeki）で、孫市の行とは別の Iroha の行を読む
		local iroha = kojin.IchiyaIroha
		expect(iroha.Sogeki).toBe("Iroha")
		local gyo = Tobidogu.sogekiShuruiOf(iroha.Sogeki :: string) :: Tobidogu.SogekiShurui
		expect(gyo).toBe((Config.Tobidogu.Sogeki :: any).Iroha)
		expect(gyo == (Config.Tobidogu.Sogeki :: any).Ippatsu).toBe(false)
		-- 予備動作の秒は行の狙う秒で、攻撃の速さで割らない（首領の速さでも、字を書いて光る秒は同じ）
		expect(iroha.YobiDosa).toBe(gyo.Nerai)
		expect(iroha.Tosoku).toBe(true)
		expect(Kata.timelineOf(iroha).Startup).toBe(gyo.Nerai)
		expect(Kata.timelineOf(iroha, Config.Stats.Shuryo.AttackSpeed).Startup).toBe(gyo.Nerai)
		expect(#iroha.Hits).toBe(0)
		-- 帯が止まってから飛ぶまでに横へ出られる間がある（帯の幅の半分 + 体の半径を、上忍より遅くない足で抜ける）
		local kotei = gyo.Kotei :: number
		expect(kotei > 0 and kotei < gyo.Nerai).toBe(true)
		expect(kotei * Config.Stats.Jonin.WalkSpeed > gyo.Haba / 2 + Config.Tobidogu.PlayerHankei).toBe(true)
		-- 孫市の一発必中より弱く、ガードで防げる
		local ippatsu = (Config.Tobidogu.Sogeki :: any).Ippatsu :: Tobidogu.SogekiShurui
		expect(gyo.Iryoku < ippatsu.Iryoku).toBe(true)
		expect(gyo.GuardWaru).toBe(false)
		-- 光る字（見た目だけ）。書いて光る高さ・大きさ・飛ぶ速さと、1 字ごとに回す色
		local moji = gyo.Moji :: Config.TobidoguMoji
		expect(moji ~= nil).toBe(true)
		expect(moji.Takasa > 0 and moji.Okisa > 0 and moji.Hayasa > 0).toBe(true)
		expect(#moji.Iro > 0).toBe(true)
		for _, iro in moji.Iro do
			expect(#iro).toBe(3)
		end
		-- 帯の届く長さの内で、近い相手には出さない（近い間合いの 3 段と混ぜる）
		expect(iroha.Maai <= gyo.Nagasa).toBe(true)
		local uchi = iroha.MaaiUchi :: number
		expect(uchi >= kojin.IchiyaHane.Maai).toBe(true)
		expect(Kata.hazureRiyuOf({ id = "IchiyaIroha", def = iroha, shuryo = false }, uchi - 1) ~= nil).toBe(true)
		expect(Kata.hazureRiyuOf({ id = "IchiyaIroha", def = iroha, shuryo = false }, uchi + 1)).toBe(nil)
		expect(KosenFuri.daseru(iroha)).toBe(false)
	end
)

test(
	"伊賀4 の瀬織（#414）は人物の型だけを出し、呪いの釘の型は段 4 の呪いの釘の罠と同じ呪いの行を判定の欄 Noroi で読む",
	function()
		local Wana = require("./Wana")
		local kojin = Kata.kojinOf("KariSeori") :: { [string]: Config.KataDef }
		expect(kojin ~= nil).toBe(true)
		for _, shuryo in { false, true } do
			for _, entry in Kata.listOf(shuryo, nil, "KariSeori") do
				expect(string.sub(entry.id, 1, 5)).toBe("Seori")
				expect(entry.def == kojin[entry.id]).toBe(true)
			end
		end
		expect(kojin.SeoriUchi.Tsugi).toBe("SeoriNagi")
		expect(kojin.SeoriNagi.Tsugi).toBe("SeoriKuiuchi")
		expect(kojin.SeoriNagi.Weight).toBe(0)
		expect(kojin.SeoriKuiuchi.Weight).toBe(0)
		expect(kojin.SeoriHarae.Charge).toBe(true)
		expect(kojin.SeoriRanbu.MusouHatsudo).toBe(true)
		expect((Config.Kata.Hamari :: any).KariSeori.Kata).toBe("SeoriRanbu")
		-- 呪いの釘: 段 4 の罠の行（掛け手が瀬織）と同じ呪いの名前を、判定の欄 Noroi で読む（呪いの秒・倍率・色は 1 か所）
		local wanaNoroi: string? = nil
		for _, teigi in (Wana.get("Iga4") :: Wana.StageTeigi).list do
			if teigi.kakete == "KariSeori" then
				wanaNoroi = teigi.noroi
			end
		end
		expect(wanaNoroi ~= nil).toBe(true)
		local kugi = kojin.SeoriKugi
		expect(#kugi.Hits).toBe(1)
		expect(kugi.Hits[1].Noroi).toBe(wanaNoroi)
		expect(Wana.noroiOf(kugi.Hits[1].Noroi) ~= nil).toBe(true)
		-- 攻撃の速さ・型の速さで写した判定にも欄が残る（サーバーが当てる判定は ActionState.hits の写し）
		for _, rate in { 1, 1.44 } do
			for _, hayasa in { 1, 1.2 } do
				local list = ActionState.hits(Kata.timelineOf(kugi, rate, hayasa))
				expect(#list).toBe(1)
				for _, item in list do
					expect(item.hit.Noroi).toBe(wanaNoroi)
				end
			end
		end
		-- 呪いを持つ判定はこの型だけ（ほかの型・乱舞では掛けない）
		for kataId, def in kojin do
			for _, hit in def.Hits do
				expect(`{kataId} {hit.Noroi ~= nil}`).toBe(`{kataId} {kataId == "SeoriKugi"}`)
			end
		end
		-- 予兆の円が見えてから逃げられる長さで、打っている間にのけぞらせれば止まる（耐えない）。抽選に入り、待ちがある
		expect(kugi.YobiDosa >= 1).toBe(true)
		expect(kugi.Taeru).toBe(nil)
		-- 秒は人物の動き（UgokiSeori.luau。#463）に合わせて攻撃の速さで割らない
		expect(kugi.Tosoku).toBe(true)
		expect(kugi.Weight > 0).toBe(true)
		expect((kugi.Machi :: number) > 0).toBe(true)
		-- 間合いに入った相手は円の中（円の外へ出れば当たらない）
		local shape = kugi.Hits[1].Shape :: any
		expect(kugi.Maai < shape.Radius).toBe(true)
	end
)

test(
	"伊賀4 の孫市（#409）は人物の型だけを出し、一発必中の狙撃は段の表の狙撃と同じ行を読む（予備動作は行の Nerai、判定を持たない、離れた相手にだけ）",
	function()
		local KosenFuri = require("./KosenFuri")
		local Tobidogu = require("./Tobidogu")
		local kojin = Kata.kojinOf("KariMagoichi") :: { [string]: Config.KataDef }
		expect(kojin ~= nil).toBe(true)
		-- 上忍の共通の型は写さない（首領の型も出さない）
		for _, shuryo in { false, true } do
			for _, entry in Kata.listOf(shuryo, nil, "KariMagoichi") do
				expect(string.sub(entry.id, 1, 8)).toBe("Magoichi")
				expect(entry.def == kojin[entry.id]).toBe(true)
			end
		end
		-- 通常の 3 段は 1 段目から続く
		expect(kojin.MagoichiJudai.Tsugi).toBe("MagoichiNicho")
		expect(kojin.MagoichiNicho.Tsugi).toBe("MagoichiRensha")
		expect(kojin.MagoichiNicho.Weight).toBe(0)
		expect(kojin.MagoichiRensha.Weight).toBe(0)
		expect(kojin.MagoichiKomeuchi.Charge).toBe(true)
		expect(kojin.MagoichiRanbu.MusouHatsudo).toBe(true)
		expect((Config.Kata.Hamari :: any).KariMagoichi.Kata).toBe("MagoichiRanbu")
		-- 狙撃: 段の表の狙撃（伊賀4 の最後の祈り）と同じ行。予備動作の秒は行の狙う秒で、型の速さでは割らない値を 1 か所に書く
		local sogeki = kojin.MagoichiSogeki
		local gyo = Tobidogu.sogekiShuruiOf(sogeki.Sogeki :: string) :: Tobidogu.SogekiShurui
		expect(gyo).toBe((Config.Tobidogu.Sogeki :: any).Ippatsu)
		expect(sogeki.YobiDosa).toBe(gyo.Nerai)
		expect(Kata.timelineOf(sogeki).Startup).toBe(gyo.Nerai)
		-- 首領の攻撃の速さ（1.44）でも 3 秒のまま（段の表の狙撃と同じ秒）。型の速さの組（#426。KataHayasa）の将なら縮むが、
		-- 帯は型の予備動作の秒で撃つ（JoninKotaiService が予備動作の秒を渡す）ので、帯と撃つ時刻はずれない
		expect(sogeki.Tosoku).toBe(true)
		expect(Kata.timelineOf(sogeki, Config.Stats.Shuryo.AttackSpeed).Startup).toBe(gyo.Nerai)
		expect(#sogeki.Hits).toBe(0)
		-- 帯が止まってから撃つまでに横へ出られる間がある（帯の幅の半分 + 体の半径を、上忍より遅くない足で抜ける）
		local kotei = gyo.Kotei :: number
		expect(kotei > 0 and kotei < gyo.Nerai).toBe(true)
		expect(kotei * Config.Stats.Jonin.WalkSpeed > gyo.Haba / 2 + Config.Tobidogu.PlayerHankei).toBe(true)
		-- 帯の届く長さの内で、近い相手には出さない（近い間合いの 3 段・込め撃ちと混ぜる）
		expect(sogeki.Maai <= gyo.Nagasa).toBe(true)
		local uchi = sogeki.MaaiUchi :: number
		expect(uchi >= kojin.MagoichiKomeuchi.Maai).toBe(true)
		expect(Kata.hazureRiyuOf({ id = "MagoichiSogeki", def = sogeki, shuryo = false }, uchi - 1) ~= nil).toBe(true)
		expect(Kata.hazureRiyuOf({ id = "MagoichiSogeki", def = sogeki, shuryo = false }, uchi + 1)).toBe(nil)
		-- 見た目だけの型（上忍どうしの振り）にはならない（撃つのは TobidoguService）
		expect(KosenFuri.daseru(sogeki)).toBe(false)
	end
)

test(
	"伊賀4 の弁天（#410）は人物の型だけを出し、祝詞の型は抽選に出さず、段の表の祝詞の行（士気を上げる行）が出す",
	function()
		local Dankai = require("./Dankai")
		local KosenFuri = require("./KosenFuri")
		local kojin = Kata.kojinOf("KariBenten") :: { [string]: Config.KataDef }
		expect(kojin ~= nil).toBe(true)
		for _, shuryo in { false, true } do
			for _, entry in Kata.listOf(shuryo, nil, "KariBenten") do
				expect(string.sub(entry.id, 1, 6)).toBe("Benten")
				expect(entry.def == kojin[entry.id]).toBe(true)
			end
		end
		expect(kojin.BentenBachi.Tsugi).toBe("BentenKaeshi")
		expect(kojin.BentenKaeshi.Tsugi).toBe("BentenTsurune")
		expect(kojin.BentenGenha.Charge).toBe(true)
		expect(kojin.BentenRanbu.MusouHatsudo).toBe(true)
		expect((Config.Kata.Hamari :: any).KariBenten.Kata).toBe("BentenRanbu")
		-- 祝詞: 重み 0 なので、どの距離でも抽選に入らない。判定を持たず、見た目だけの型にもならない
		local norito = kojin.BentenNorito
		expect(norito.Weight).toBe(0)
		expect(#norito.Hits).toBe(0)
		expect(norito.Norito ~= nil).toBe(true)
		expect(KosenFuri.daseru(norito)).toBe(false)
		for _, kyori in { 0, 5, 10, 30, 50 } do
			expect(Kata.hazureRiyuOf({ id = "BentenNorito", def = norito, shuryo = false }, kyori) ~= nil).toBe(true)
		end
		-- 祝詞の行（#406。士気の量・間隔・上限は前のまま）が、士気を上げる時に弁天の祝詞の型を出す
		local gyo = Dankai.shikiJoninOf("Iga4")
		expect(#gyo).toBe(1)
		expect(gyo[1].jonin).toBe("KariBenten")
		expect(gyo[1].kata).toBe("BentenNorito")
		expect(Kata.get(gyo[1].kata :: string) ~= nil).toBe(true)
		expect((Kata.get(gyo[1].kata :: string) :: Kata.Entry).def).toBe(norito)
	end
)

test(
	"判定を持たない型（#409 の狙撃・#410 の祝詞・#411 の影分身・#413 の猫の目と鬼火）も、型を出す処理が読む計算を空のまま通る（当たる時刻・踏み込み・飛ぶ物は無い）",
	function()
		local Hirumi = require("./Hirumi")
		local KogekiYotei = require("./KogekiYotei")
		local ShurikenMitame = require("./ShurikenMitame")
		local kojin = Config.Kata.Kojin :: { [string]: { [string]: Config.KataDef } }
		for _, def in
			{
				kojin.KariIchiya.IchiyaIroha,
				kojin.KariMagoichi.MagoichiSogeki,
				kojin.KariBenten.BentenNorito,
				kojin.KariNagisa.NagisaKagebunshin,
				kojin.KariKuon.KuonNekonome,
				kojin.KariKuon.KuonOnibi,
			}
		do
			for _, rate in { 1, 1.44 } do
				for _, hayasa in { 1, 1.2 } do
					local timeline = Kata.timelineOf(def, rate, hayasa)
					local utsushi = Kata.utsushiOf(def, rate, hayasa)
					local plan = Kata.fumikomiOf(def, timeline, nil, utsushi)
					expect(#plan).toBe(0)
					expect(#Kata.hitTimesOf(timeline)).toBe(0)
					expect(#ActionState.hits(timeline)).toBe(0)
					expect(#KogekiYotei.timesOf(timeline)).toBe(0)
					expect(#ShurikenMitame.nageOf(timeline :: any)).toBe(0)
					local owari = Kata.hanteiOwariOf(def, timeline, rate)
					expect(owari >= timeline.Startup).toBe(true)
					expect(Kata.namiOwariOf(timeline, Kata.namiByoOf(def, rate))).toBe(nil)
					expect(Hirumi.kataTaeruMade(Hirumi.new(), 0, false, owari)).toBe(nil)
				end
			end
		end
	end
)

-- プレイヤーのキャラクターでいちばん遅い歩きの速さ（置く当たり・影分身を避けられるかを見る）
local function osoiAshi(): number
	local osoi = math.huge
	for _, stats in Config.Stats.Characters do
		osoi = math.min(osoi, stats.WalkSpeed)
	end
	return osoi
end

test(
	"伊賀4 の凪紗（#411）は人物の型だけを出し、影分身は判定を持たず予備動作の後に見た目だけの写しを残す（共通の型を写さない）",
	function()
		local kojin = Kata.kojinOf("KariNagisa") :: { [string]: Config.KataDef }
		expect(kojin ~= nil).toBe(true)
		for _, shuryo in { false, true } do
			for _, entry in Kata.listOf(shuryo, nil, "KariNagisa") do
				expect(string.sub(entry.id, 1, 6)).toBe("Nagisa")
				expect(entry.def == kojin[entry.id]).toBe(true)
			end
		end
		expect(kojin.NagisaUchi.Tsugi).toBe("NagisaHarai")
		expect(kojin.NagisaHarai.Tsugi).toBe("NagisaMakiuchi")
		expect(kojin.NagisaHarai.Weight).toBe(0)
		expect(kojin.NagisaMakiuchi.Weight).toBe(0)
		expect(kojin.NagisaKagenui.Charge).toBe(true)
		expect(kojin.NagisaRanbu.MusouHatsudo).toBe(true)
		expect((Config.Kata.Hamari :: any).KariNagisa.Kata).toBe("NagisaRanbu")
		-- 影分身: 判定を持たず、抽選に出る（重みと待ち）。写しは型を出し終えた後も残る
		local kage = kojin.NagisaKagebunshin
		local def = kage.Kagebunshin :: Config.KagebunshinDef
		expect(#kage.Hits).toBe(0)
		expect(kage.Weight > 0).toBe(true)
		expect((kage.Machi :: number) >= def.Nokoru).toBe(true)
		expect(def.Nokoru > ActionState.duration(Kata.timelineOf(kage))).toBe(true)
		expect(def.Kazu >= 1).toBe(true)
		-- 写しどうし・本体と写しの当たりの半径が重ならない（1 振りで全部を消さない）
		expect(def.Yoko > def.Hankei * 2).toBe(true)
		-- 秒は人物の動き（UgokiNagisa.luau。#463）に合わせて攻撃の速さで割らない
		expect(kage.Tosoku).toBe(true)
	end
)

test(
	"伊賀4 の久遠（#413）は人物の型だけを出し、猫の目と鬼火は型に判定を持たず置く当たり（Oki）で、印から当たりまでに円の外へ出られる",
	function()
		local kojin = Kata.kojinOf("KariKuon") :: { [string]: Config.KataDef }
		expect(kojin ~= nil).toBe(true)
		for _, shuryo in { false, true } do
			for _, entry in Kata.listOf(shuryo, nil, "KariKuon") do
				expect(string.sub(entry.id, 1, 4)).toBe("Kuon")
				expect(entry.def == kojin[entry.id]).toBe(true)
			end
		end
		expect(kojin.KuonTsume.Tsugi).toBe("KuonHarai")
		expect(kojin.KuonHarai.Tsugi).toBe("KuonHaze")
		expect(kojin.KuonOnibiWa.Charge).toBe(true)
		expect(kojin.KuonRanbu.MusouHatsudo).toBe(true)
		expect((Config.Kata.Hamari :: any).KariKuon.Kata).toBe("KuonRanbu")
		local ashi = osoiAshi()
		for _, id in { "KuonNekonome", "KuonOnibi" } do
			local kata = kojin[id]
			local oki = kata.Oki :: Config.KataOkiDef
			expect(#kata.Hits).toBe(0)
			expect(kata.Weight > 0).toBe(true)
			local atari = oki.Atari
			expect(atari.Shape.Kind).toBe("Ring")
			expect(atari.Repeat).toBe(nil)
			expect(atari.Saigo).toBe(nil)
			-- 大技は吹き飛ばす（敵の 3 段目・チャージ・無双の締めと同じ強さ）
			expect(atari.Futtobi).toBe(true)
			expect(atari.Reaction).toBe("Knockback")
			expect(atari.Knockback).toBe(55)
			-- 印が出てから当たるまでに、いちばん遅いプレイヤーでも円の真ん中から外へ出られる（首領の攻撃の速さでも）
			local hankei = (atari.Shape.Radius :: number) + 1.5
			local shirushiByo = if oki.Kind == "Yomi"
				then Kata.timelineOf(kata, Config.Stats.Shuryo.AttackSpeed).Startup
				else oki.Kotei :: number
			expect(shirushiByo * ashi > hankei).toBe(true)
		end
		-- 鬼火はプレイヤーの歩きより遅く追い、近い相手には出さない
		local onibi = kojin.KuonOnibi.Oki :: Config.KataOkiDef
		expect(onibi.Kind).toBe("Oi")
		expect((onibi.Hayasa :: number) < ashi).toBe(true)
		expect((onibi.Oi :: number) > 0).toBe(true)
		expect(kojin.KuonOnibi.MaaiUchi ~= nil).toBe(true)
		expect((kojin.KuonNekonome.Oki :: Config.KataOkiDef).Kind).toBe("Yomi")
	end
)
