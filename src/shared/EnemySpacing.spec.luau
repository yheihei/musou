--!strict
local Config = require("./Config")
local EnemySpacing = require("./EnemySpacing")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local PLAYER = { x = 0, z = 0 }

test("遠くの敵は、プレイヤーから見て自分の側の、手前の距離の位置へ向かう", function()
	local goal = EnemySpacing.goal({ x = 20, z = 0 }, 2, PLAYER, 4, {})
	expect(goal.point.x).toBeNear(4, 1e-9)
	expect(goal.point.z).toBeNear(0, 1e-9)
	expect(goal.distance).toBeNear(20, 1e-9)
	expect(goal.shifted).toBe(false)
	expect(EnemySpacing.shouldMove(goal, 4)).toBe(true)
end)

test("プレイヤーの中に入った敵は、手前の距離まで下がる", function()
	local goal = EnemySpacing.goal({ x = 0, z = 1 }, 2, PLAYER, 4, {})
	expect(goal.point.x).toBeNear(0, 1e-9)
	expect(goal.point.z).toBeNear(4, 1e-9)
	expect(EnemySpacing.shouldMove(goal, 4)).toBe(true)
end)

test("プレイヤーとまったく同じ位置の敵も、手前の距離まで下がる", function()
	local goal = EnemySpacing.goal({ x = 0, z = 0 }, 2, PLAYER, 4, {})
	local dx, dz = goal.point.x, goal.point.z
	expect(math.sqrt(dx * dx + dz * dz)).toBeNear(4, 1e-9)
end)

test("止まる位置の近くにいて、ほかの敵と重なっていなければ歩かない", function()
	local goal = EnemySpacing.goal({ x = 4.5, z = 0 }, 2, PLAYER, 4, { { x = -4, z = 0, radius = 2 } })
	expect(goal.shifted).toBe(false)
	expect(EnemySpacing.shouldMove(goal, 4)).toBe(false)
end)

test("近くの敵と体が重なっていたら、重なった分だけ離れる向きへずらす", function()
	local goal = EnemySpacing.goal({ x = 4, z = 1 }, 2, PLAYER, 4, { { x = 4, z = -1, radius = 2 } })
	expect(goal.shifted).toBe(true)
	-- 半径の和 4、間 2 なので、2 だけ +z へずらす
	local standX = 4 / math.sqrt(17) * 4
	local standZ = 1 / math.sqrt(17) * 4
	expect(goal.point.x).toBeNear(standX, 1e-9)
	expect(goal.point.z).toBeNear(standZ + 2, 1e-9)
	expect(EnemySpacing.shouldMove(goal, 4)).toBe(true)
end)

test("同じ位置に重なった敵どうしは、プレイヤーの周りを横へずれる", function()
	local goal = EnemySpacing.goal({ x = 4, z = 0 }, 2, PLAYER, 4, { { x = 4, z = 0, radius = 2 } })
	expect(goal.shifted).toBe(true)
	expect(goal.point.x).toBeNear(4, 1e-9)
	expect(math.abs(goal.point.z)).toBeNear(4, 1e-9)
end)

test(
	"ほかの敵に内側へ押されても、プレイヤーの中心から手前の距離より内側へは行かない",
	function()
		-- 外側の敵が、プレイヤーの方へ押す位置にいる
		local goal = EnemySpacing.goal({ x = 4, z = 0 }, 2, PLAYER, 4, { { x = 6, z = 0, radius = 2 } })
		expect(goal.shifted).toBe(true)
		local dx, dz = goal.point.x, goal.point.z
		expect(math.sqrt(dx * dx + dz * dz) >= 4 - 1e-9).toBe(true)
	end
)

test("プレイヤーの中の敵が周りの敵に押されても、手前の距離まで外へ出る", function()
	local goal = EnemySpacing.goal(
		{ x = 1, z = 0 },
		2,
		PLAYER,
		4,
		{ { x = 3, z = 0, radius = 2 }, { x = 1, z = 2, radius = 2 } }
	)
	local dx, dz = goal.point.x, goal.point.z
	expect(math.sqrt(dx * dx + dz * dz) >= 4 - 1e-9).toBe(true)
end)

test("同じ位置に重なった2体は、敵ごとの向きが違えば違う向きへずれる", function()
	local a = EnemySpacing.goal({ x = 4, z = 0 }, 2, PLAYER, 4, { { x = 4, z = 0, radius = 2 } }, 0)
	local b = EnemySpacing.goal({ x = 4, z = 0 }, 2, PLAYER, 4, { { x = 4, z = 0, radius = 2 } }, math.pi)
	local dx, dz = a.point.x - b.point.x, a.point.z - b.point.z
	expect(math.sqrt(dx * dx + dz * dz) > 1).toBe(true)
end)

test(
	"輪の上を回り込むときは少しずつ進み、途中でもプレイヤーの中へ入らない",
	function()
		-- 輪の上の (4, 0) から (0, 4) へ向かう。まっすぐ歩くと中心から 2.83 まで近づく
		local step = EnemySpacing.stepToward({ x = 4, z = 0 }, { x = 0, z = 4 }, PLAYER, 4, 1.5)
		local reach = math.sqrt(step.x * step.x + step.z * step.z)
		expect(reach >= 4 - 1e-9).toBe(true)
		local moved = math.sqrt((step.x - 4) ^ 2 + step.z ^ 2)
		expect(moved > 0.5 and moved <= 1.5 + 1e-9).toBe(true)
	end
)

test("向かう位置が近ければ、その位置へそのまま向かう", function()
	local step = EnemySpacing.stepToward({ x = 10, z = 0 }, { x = 9, z = 0 }, PLAYER, 4, 3)
	expect(step.x).toBeNear(9, 1e-9)
	expect(step.z).toBeNear(0, 1e-9)
end)

-- 狙う相手のいない体と、上忍・首領・付いてくる人物の体の重なり（#196）
test(
	"zure は、重なっていなければ 0、重なっていれば重なった分だけ相手から離れる向き",
	function()
		local sx, sz = EnemySpacing.zure({ x = 0, z = 0 }, 1, { { x = 5, z = 0, radius = 1 } })
		expect(sx).toBe(0)
		expect(sz).toBe(0)
		sx, sz = EnemySpacing.zure({ x = 0, z = 0 }, 1, { { x = 1.5, z = 0, radius = 1 } })
		expect(sx).toBeNear(-0.5, 1e-9)
		expect(sz).toBeNear(0, 1e-9)
		-- 2 体に挟まれたら、両方の分を足す
		sx, sz = EnemySpacing.zure(
			{ x = 0, z = 0 },
			1,
			{ { x = 1.5, z = 0, radius = 1 }, { x = 0, z = 1, radius = 1 } }
		)
		expect(sx).toBeNear(-0.5, 1e-9)
		expect(sz).toBeNear(-1, 1e-9)
	end
)

test(
	"まったく同じ位置に重なった体は、体ごとの向きへずれる。番号や ID が違えば向きが違う",
	function()
		local onaji = { { x = 3, z = 4, radius = 2 } }
		local ax, az = EnemySpacing.zure({ x = 3, z = 4 }, 2, onaji, 0)
		expect(ax).toBeNear(4, 1e-9)
		expect(az).toBeNear(0, 1e-9)
		-- 向きを渡さなければ、渡した決まった向き（省くと東）
		local bx, bz = EnemySpacing.zure({ x = 3, z = 4 }, 2, onaji, nil, 0, -1)
		expect(bx).toBeNear(0, 1e-9)
		expect(bz).toBeNear(-4, 1e-9)
		local seen: { number } = {}
		for bango = 1, 40 do
			local spin = EnemySpacing.spinOf(bango)
			expect(spin >= 0 and spin < 2 * math.pi).toBe(true)
			for _, other in seen do
				expect(math.abs(spin - other) > 0.05).toBe(true)
			end
			table.insert(seen, spin)
		end
		-- 同じ ID はいつも同じ向き。一緒に出る将どうしは向きが違う
		expect(EnemySpacing.spinOfId("KariSakuya")).toBe(EnemySpacing.spinOfId("KariSakuya"))
		local kumi = {
			{ "KariSakuya", "KariKohaku" },
			{ "KariGanzi", "KariGoei1", "KariGoei2" },
			{ "KariGanziAto", "KariSakuyaAto", "KariKohakuAto" },
			{ "KariOite1", "KariOite2", "KariOite3" },
			{ "Aun", "Karma", "Atoza", "Hayate" },
			{ "KariRei", "KariYui", "KariAnne", "KariShion" },
		}
		for _, ids in kumi do
			for i = 1, #ids do
				for j = i + 1, #ids do
					local sa = math.abs(EnemySpacing.spinOfId(ids[i]) - EnemySpacing.spinOfId(ids[j]))
					sa = math.min(sa, 2 * math.pi - sa)
					-- 向きが少しでも違えば、最初の 1 歩で 2 人の位置が分かれ、次からは互いに離れる向きへずれる
					if sa < 0.01 then
						error(`{ids[i]} と {ids[j]} のずれる向きが近い（{sa}）`)
					end
				end
			end
		end
	end
)

test(
	"modoriSaki は、重なっていなければ戻る位置へ歩き、着いていれば歩かない（今までと同じ）",
	function()
		local saki, aruku = EnemySpacing.modoriSaki({ x = 0, z = 0 }, 1, { x = 20, z = 0 }, 6, {}, 0, 0.3, 6)
		expect(aruku).toBe(true)
		expect(saki).toEqual({ x = 20, z = 0 })
		saki, aruku = EnemySpacing.modoriSaki({ x = 16, z = 0 }, 1, { x = 20, z = 0 }, 6, {}, 0, 0.3, 6)
		expect(aruku).toBe(false)
		expect(saki).toEqual({ x = 16, z = 0 })
		-- 重なりが MinZure より小さければ、立っている体はよけない
		saki, aruku = EnemySpacing.modoriSaki(
			{ x = 16, z = 0 },
			1,
			{ x = 20, z = 0 },
			6,
			{ { x = 17.9, z = 0, radius = 1 } },
			0,
			0.3,
			6
		)
		expect(aruku).toBe(false)
	end
)

test(
	"modoriSaki は、重なっていれば重なった分だけよける。歩いている間は戻る位置をずらし、着いていれば今の位置から 1 歩よける",
	function()
		local tonari = { { x = 0, z = 1, radius = 1 } }
		local saki, aruku = EnemySpacing.modoriSaki({ x = 0, z = 0 }, 1, { x = 20, z = 0 }, 6, tonari, 0, 0.3, 6)
		expect(aruku).toBe(true)
		-- 歩く向きの mae（省くと homeRadius の 6）先の点を、重なった分（1）だけずらす
		expect(saki.x).toBeNear(6, 1e-9)
		expect(saki.z).toBeNear(-1, 1e-9)
		-- 道を回り込む次の点があれば、その向きへ進む。近ければその点をずらす
		local michi = { x = 0, z = -30 }
		saki, aruku = EnemySpacing.modoriSaki({ x = 0, z = 0 }, 1, { x = 20, z = 0 }, 6, tonari, 0, 0.3, 6, michi, 4)
		expect(saki.x).toBeNear(0, 1e-9)
		expect(saki.z).toBeNear(-5, 1e-9)
		michi = { x = 2, z = 0 }
		saki, aruku = EnemySpacing.modoriSaki({ x = 0, z = 0 }, 1, { x = 20, z = 0 }, 6, tonari, 0, 0.3, 6, michi, 4)
		expect(saki.x).toBeNear(2, 1e-9)
		expect(saki.z).toBeNear(-1, 1e-9)
		-- 重なっていなければ、道を回り込む次の点そのもの
		michi = { x = 0, z = -30 }
		saki, aruku = EnemySpacing.modoriSaki({ x = 0, z = 0 }, 1, { x = 20, z = 0 }, 6, {}, 0, 0.3, 6, michi, 4)
		expect(saki).toEqual({ x = 0, z = -30 })
		saki, aruku = EnemySpacing.modoriSaki(
			{ x = 18, z = 0 },
			1,
			{ x = 20, z = 0 },
			6,
			{ { x = 18, z = 1, radius = 1 } },
			0,
			0.3,
			6
		)
		expect(aruku).toBe(true)
		expect(saki.x).toBeNear(18, 1e-9)
		expect(saki.z).toBeNear(-1, 1e-9)
		-- 大勢に囲まれても、ずらす量は上限まで
		local oozei = {}
		for _ = 1, 10 do
			table.insert(oozei, { x = 0.1, z = 0, radius = 2 })
		end
		saki, aruku = EnemySpacing.modoriSaki({ x = 0, z = 0 }, 2, { x = 0, z = 0 }, 6, oozei, 0, 0.3, 6)
		expect(aruku).toBe(true)
		expect(math.sqrt(saki.x * saki.x + saki.z * saki.z)).toBeNear(6, 1e-6)
	end
)

-- 同じ点から同じ戻る位置 home へ同じ速さで歩く 2 人（ID は ids）を、判断の刻みごとに進める。歩き始めの 2 秒を過ぎた後の
-- 一番近い距離、最後の距離、最後に続けて 2 人とも歩かなかった判断の回数、戻る位置から一番遠い人の距離を返す
local function futariAruku(ids: { string }, radius: number, start: EnemySpacing.Point, home: EnemySpacing.Point)
	local p = Config.Kasanari
	local homeRadius = Config.Jittaikaken.HomeRadius
	local ichi = { { x = start.x, z = start.z }, { x = start.x, z = start.z } }
	local hohaba = Config.Jonin.WalkSpeed * Config.Jittaikaken.Interval
	local tomatta = 0
	local saisho, kyori = math.huge, 0
	for koma = 1, 400 do
		local tsugi = {}
		local ugoita = false
		for i = 1, 2 do
			local aite = ichi[3 - i]
			local saki, aruku = EnemySpacing.modoriSaki(
				ichi[i],
				radius,
				home,
				homeRadius,
				{ { x = aite.x, z = aite.z, radius = radius + p.ShoYoyu } },
				EnemySpacing.spinOfId(ids[i]),
				p.MinZure,
				p.MaxZure,
				nil,
				p.Mae
			)
			if aruku then
				ugoita = true
				local dx, dz = saki.x - ichi[i].x, saki.z - ichi[i].z
				local nagasa = math.sqrt(dx * dx + dz * dz)
				local susumu = math.min(nagasa, hohaba)
				tsugi[i] = { x = ichi[i].x + dx / nagasa * susumu, z = ichi[i].z + dz / nagasa * susumu }
			else
				tsugi[i] = ichi[i]
			end
		end
		ichi = tsugi
		kyori = math.sqrt((ichi[1].x - ichi[2].x) ^ 2 + (ichi[1].z - ichi[2].z) ^ 2)
		if koma > 8 then
			saisho = math.min(saisho, kyori)
		end
		tomatta = if ugoita then 0 else tomatta + 1
	end
	local tooi = 0
	for i = 1, 2 do
		tooi = math.max(tooi, math.sqrt((ichi[i].x - home.x) ^ 2 + (ichi[i].z - home.z) ^ 2))
	end
	return saisho, kyori, tomatta, tooi
end

test(
	"同じ点から同じ戻る位置へ同じ速さで歩く 2 人は、歩く間に離れ、着いた後は重ならずに止まる（#196 の咲耶と狐白）",
	function()
		local p = Config.Kasanari
		local kumi = {
			{
				ids = { "KariSakuya", "KariKohaku" },
				radius = 1.4,
				start = { x = 40, z = 80 },
				home = { x = 0, z = -120 },
			},
			-- ずれる向きが一番近い 2 人
			{ ids = { "KariYui", "KariAnne" }, radius = 1.4, start = { x = 40, z = 80 }, home = { x = 0, z = -120 } },
			{ ids = { "Aun", "Karma" }, radius = 2, start = { x = 0, z = 0 }, home = { x = 300, z = 10 } },
			-- 戻る位置のすぐ近くに 2 人が重なって出た（歩かずに、その場でよける）
			{
				ids = { "KariGanziAto", "KariSakuyaAto" },
				radius = 1.4,
				start = { x = 0, z = 0 },
				home = { x = 3, z = 3 },
			},
		}
		for _, each in kumi do
			local saisho, saigo, tomatta, tooi = futariAruku(each.ids, each.radius, each.start, each.home)
			-- 歩き始めの 2 秒（8 回の判断）を過ぎたら、体の縁の重なりは 0.5 スタッドまで（同じ点へ向かう 2 人が戻る位置へ着く
			-- 間際に、1 回の判断ぶんだけ寄る。次の判断でよける）
			expect(saisho >= each.radius * 2 - 0.5).toBe(true)
			-- 止まった後は体の縁が触れない
			expect(saigo >= each.radius * 2).toBe(true)
			-- 最後の 20 回の判断は 2 人とも歩かず、戻る位置の近くにいる
			expect(tomatta >= 20).toBe(true)
			expect(tooi <= Config.Jittaikaken.HomeRadius + p.MaxZure).toBe(true)
		end
	end
)

test(
	"Kasanari 節は、よける間が止まる幅より大きく、一覧を作り直す間隔が判断の刻みより短い",
	function()
		local p = Config.Kasanari
		expect(p.PlayerHankei > 0).toBe(true)
		expect(p.ShoYoyu > EnemySpacing.TOLERANCE).toBe(true)
		expect(p.MinZure > 0 and p.MinZure < p.ShoYoyu).toBe(true)
		-- 下忍の間は、攻撃の届く位置（プレイヤーの手前の間）を越えない
		expect(p.HeiYoyu >= 0 and p.HeiYoyu < Config.EnemyAI.PlayerGap).toBe(true)
		expect(p.MaxZure >= Config.Jittaikaken.HomeRadius).toBe(true)
		-- 歩く向きの先の点は、1 回の判断で歩く距離より先
		expect(p.Mae > Config.Jonin.WalkSpeed * Config.Jittaikaken.Interval).toBe(true)
		expect(p.Mae > Config.Genin.WalkSpeed * Config.EnemyAI.AITickInterval).toBe(true)
		expect(p.SaikiHanare > 0 and p.SaikiHanare <= Config.KaseiJonin.Zure).toBe(true)
		expect(p.Kioku > 0 and p.Kioku < Config.EnemyAI.AITickInterval).toBe(true)
		expect(p.Kioku < Config.Jittaikaken.Interval).toBe(true)
	end
)

test(
	"akiOf は、空いていればその位置、重なるなら体ごとの向きから 60 度ずつの隣、どこも重なるなら元の位置",
	function()
		local point = { x = 10, z = -20 }
		expect(EnemySpacing.akiOf(point, 1.5, 1, 0, function(): boolean
			return false
		end)).toEqual(point)
		-- 元の位置だけ重なる。向き 0（東）へ、体 2 つぶんと余分な間（3 + 1）だけ離れた点
		local aki = EnemySpacing.akiOf(point, 1.5, 1, 0, function(x: number, z: number): boolean
			return math.abs(x - 10) < 0.01 and math.abs(z + 20) < 0.01
		end)
		expect(aki.x).toBeNear(14, 1e-9)
		expect(aki.z).toBeNear(-20, 1e-9)
		-- 東の隣も重なるなら、60 度回した隣
		aki = EnemySpacing.akiOf(point, 1.5, 1, 0, function(x: number, _z: number): boolean
			return x > 9.99 and (x < 10.01 or x > 13.9)
		end)
		expect(aki.x).toBeNear(10 + 4 * math.cos(math.pi / 3), 1e-9)
		expect(aki.z).toBeNear(-20 + 4 * math.sin(math.pi / 3), 1e-9)
		expect(EnemySpacing.akiOf(point, 1.5, 1, 0, function(): boolean
			return true
		end)).toEqual(point)
	end
)

-- 将の体の周りの穴（#196 の PM判断 2026-11-28 20:20）
local ANA: { EnemySpacing.Neighbor } = { { x = 0, z = 0, radius = 5 } }

test("穴が無ければ、戻る位置も歩く先も今までのまま（ShoAna が 0 の時と同じ）", function()
	local point = { x = 1, z = 2 }
	expect(EnemySpacing.anaSoto(point, {})).toEqual(point)
	local saki, aruku = EnemySpacing.anaYoke({ x = 0, z = 0 }, { x = 9, z = 0 }, true, {}, 0, 8)
	expect(saki).toEqual({ x = 9, z = 0 })
	expect(aruku).toBe(true)
	saki, aruku = EnemySpacing.anaYoke({ x = 3, z = 4 }, { x = 3, z = 4 }, false, {}, 0, 8)
	expect(saki).toEqual({ x = 3, z = 4 })
	expect(aruku).toBe(false)
end)

test(
	"穴の中の戻る位置は、中心から離れる向きの縁へ出す。外の点と縁の上の点は動かさない",
	function()
		local soto = EnemySpacing.anaSoto({ x = 3, z = 0 }, ANA)
		expect(soto.x).toBeNear(5, 1e-9)
		expect(soto.z).toBeNear(0, 1e-9)
		soto = EnemySpacing.anaSoto({ x = 0, z = -1 }, ANA)
		expect(soto.x).toBeNear(0, 1e-9)
		expect(soto.z).toBeNear(-5, 1e-9)
		-- 中心と同じ点は、体ごとの向きへ
		soto = EnemySpacing.anaSoto({ x = 0, z = 0 }, ANA, math.pi / 2)
		expect(soto.x).toBeNear(0, 1e-9)
		expect(soto.z).toBeNear(5, 1e-9)
		expect(EnemySpacing.anaSoto({ x = 6, z = 0 }, ANA)).toEqual({ x = 6, z = 0 })
		expect(EnemySpacing.anaSoto({ x = 5, z = 0 }, ANA)).toEqual({ x = 5, z = 0 })
	end
)

test("重なった 2 つの穴の中の戻る位置は、どちらの穴の中にも残さない", function()
	local futatsu: { EnemySpacing.Neighbor } = { { x = 0, z = 0, radius = 5 }, { x = 5, z = 0, radius = 5 } }
	for _, point in { { x = 1, z = 0.5 }, { x = 4, z = -0.5 }, { x = 2.5, z = 1 }, { x = -1, z = 2 } } do
		local soto = EnemySpacing.anaSoto(point, futatsu, 1)
		for _, a in futatsu do
			local d = math.sqrt((soto.x - a.x) ^ 2 + (soto.z - a.z) ^ 2)
			expect(d >= a.radius - 0.06).toBe(true)
		end
	end
end)

test(
	"歩く線が穴を横切るなら、穴の中心から線のある側へ半径だけ離れた点へ回る",
	function()
		-- 中心が線の左（歩く向き +X の左は +Z）にあれば右（-Z）へ
		local saki, aruku = EnemySpacing.anaYoke({ x = -7, z = -1 }, { x = 7, z = -1 }, true, ANA, 0, 8)
		expect(aruku).toBe(true)
		expect(saki.x).toBeNear(0, 1e-9)
		expect(saki.z).toBeNear(-5, 1e-9)
		-- 右にあれば左へ
		saki = EnemySpacing.anaYoke({ x = -7, z = 1 }, { x = 7, z = 1 }, true, ANA, 0, 8)
		expect(saki.z).toBeNear(5, 1e-9)
		-- 真上なら、体ごとの向きで決めた側（どちらでも、中心から半径だけ離れる）
		saki = EnemySpacing.anaYoke({ x = -7, z = 0 }, { x = 7, z = 0 }, true, ANA, 0, 8)
		expect(math.abs(saki.z)).toBeNear(5, 1e-9)
		local ura = EnemySpacing.anaYoke({ x = -7, z = 0 }, { x = 7, z = 0 }, true, ANA, -1, 8)
		expect(ura.z).toBeNear(-saki.z, 1e-9)
	end
)

test(
	"歩く線が穴を横切らない・穴が後ろ・見る距離より先なら、歩く先を変えない",
	function()
		local here = { x = -7, z = 6 }
		local saki = EnemySpacing.anaYoke(here, { x = 7, z = 6 }, true, ANA, 0, 8)
		expect(saki).toEqual({ x = 7, z = 6 })
		-- 穴が後ろ
		saki = EnemySpacing.anaYoke({ x = 6, z = 0 }, { x = 12, z = 0 }, true, ANA, 0, 8)
		expect(saki).toEqual({ x = 12, z = 0 })
		-- 見る距離（8）より先で横切る
		saki = EnemySpacing.anaYoke({ x = -20, z = 0 }, { x = 20, z = 0 }, true, ANA, 0, 8)
		expect(saki).toEqual({ x = 20, z = 0 })
		-- 縁の上の戻る位置へは、まっすぐ歩く
		saki = EnemySpacing.anaYoke({ x = -9, z = 0 }, { x = -5, z = 0 }, true, ANA, 0, 8)
		expect(saki).toEqual({ x = -5, z = 0 })
		-- 立っていて穴の外なら、歩かない
		local tatsu, aruku = EnemySpacing.anaYoke(here, here, false, ANA, 0, 8)
		expect(tatsu).toEqual(here)
		expect(aruku).toBe(false)
	end
)

test(
	"穴の中に立っていれば中心から離れる向きの縁へ、歩いていれば歩く向きの横の縁へ出る",
	function()
		local saki, aruku = EnemySpacing.anaYoke({ x = 0, z = 2 }, { x = 0, z = 2 }, false, ANA, 0, 8)
		expect(aruku).toBe(true)
		expect(saki.x).toBeNear(0, 1e-9)
		expect(saki.z).toBeNear(5, 1e-9)
		-- 将が後ろから追い付いてきた（中心が後ろ）時も、歩く向きの横へ出る
		saki, aruku = EnemySpacing.anaYoke({ x = 2, z = 0.5 }, { x = 8, z = 0.5 }, true, ANA, 0, 8)
		expect(aruku).toBe(true)
		expect(saki.x).toBeNear(0, 1e-9)
		expect(saki.z).toBeNear(5, 1e-9)
	end
)

-- 同じ向きへ歩く将（速さ 14）の列の上の戻る位置へ歩く下忍（速さ 12）を、判断の刻みごとに進めたときの、将との間の最小
local function narabuSaishou(ana: number, zurashi: number): number
	local p = Config.Kasanari
	local hohaba = Config.Genin.WalkSpeed * Config.EnemyAI.AITickInterval
	local shoHaba = Config.Jonin.WalkSpeed * Config.EnemyAI.AITickInterval
	local butaiHaba = 10 * Config.EnemyAI.AITickInterval
	local sho = { x = -6, z = 0 }
	local genin = { x = 0, z = zurashi }
	local chushin = 0
	local saishou = math.huge
	for koma = 1, 240 do
		chushin += butaiHaba
		-- 将は、部隊の位置から HomeRadius より遅れたら歩いて追い付く
		if chushin - sho.x > Config.Jittaikaken.HomeRadius then
			sho.x += shoHaba
		end
		local hole: { EnemySpacing.Neighbor } = if ana > 0
			then { { x = sho.x, z = sho.z, radius = 2 + 2 + ana } }
			else {}
		local home = EnemySpacing.anaSoto({ x = chushin - 3, z = zurashi }, hole, 1)
		local saki, aruku = EnemySpacing.modoriSaki(
			genin,
			2,
			home,
			Config.GeninKotai.HomeRadius,
			{ { x = sho.x, z = sho.z, radius = 2 + p.HeiYoyu } },
			1,
			p.MinZure,
			p.MaxZure,
			home,
			p.Mae
		)
		saki, aruku = EnemySpacing.anaYoke(genin, saki, aruku, hole, 1, p.ShoAnaMiru)
		if aruku then
			genin = EnemySpacing.stepToward(genin, saki, saki, 0, hohaba)
		end
		if koma > 8 then
			saishou = math.min(saishou, math.sqrt((genin.x - sho.x) ^ 2 + (genin.z - sho.z) ^ 2))
		end
	end
	return saishou
end

test(
	"部隊と一緒に進む将の列の上に戻る位置を持つ下忍は、穴があれば将の体に重ならず、穴が無ければ通り抜けられる",
	function()
		-- 穴なし（前の動き）は、列の真上と少し横の下忍が、将が追い付くたびに 1 未満まで寄る
		for _, zurashi in { 0, 0.4 } do
			expect(narabuSaishou(0, zurashi) < 1).toBe(true)
		end
		-- 穴あり（Config の値）は、体の半径の和（4）より内へ入らない
		for _, zurashi in { 0, 0.4, -1, 2 } do
			expect(narabuSaishou(Config.Kasanari.ShoAna, zurashi) >= 4).toBe(true)
		end
	end
)

test("Kasanari 節の穴と、同じ位置の将のずらしの値", function()
	local p = Config.Kasanari
	expect(p.ShoAna >= 0).toBe(true)
	-- 見る距離は、1 回の判断で歩く距離より長い
	expect(p.ShoAnaMiru > Config.Genin.WalkSpeed * Config.EnemyAI.AITickInterval).toBe(true)
	expect(p.ShoAnaMiru > Config.Jonin.WalkSpeed * Config.EnemyAI.AITickInterval).toBe(true)
	-- ずらした将の体の縁が触れず（半径 2 × 2 + ShoYoyu）、下忍の散らばりの円（Spread）の中に収まる
	expect(p.DoshinZure == 0 or p.DoshinZure >= 4 + p.ShoYoyu).toBe(true)
	expect(p.DoshinZure <= Config.GeninKotai.Spread).toBe(true)
	expect(p.DoshinHanare > 0 and p.DoshinHanare < p.DoshinZure).toBe(true)
end)
