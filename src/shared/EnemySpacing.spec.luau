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

-- 同じ相手を狙う将どうしの止まる位置（#196 の PM判断 2026-11-29 17:15）
local MAAI = Config.Kata.Maai
local SEME_HABA = EnemySpacing.semeHabaOf(Config.Kasanari.SemeAida, MAAI, 2)

type Sho = { id: string, x: number, z: number, mae: number?, gawaKiroku: { number } }

local function shoOf(id: string, x: number, z: number): Sho
	return { id = id, x = x, z = z, gawaKiroku = {} }
end

-- 将の体の半径（スタッド）と、体の間（縁の余分な間 ShoYoyu を足した、重なった分のずらしが効き始める距離）
local SHO_HANKEI = 2
local KARADA_AIDA = SHO_HANKEI * 2 + Config.Kasanari.ShoYoyu

-- 将 shoList が相手 center を狙う 1 回の判断（サーバーの Kasanari.shoSemeSaki と同じ順）。止まる位置を返し、ずらした側を覚える。
-- 止まる位置どうしの間が体の間以上なら、同じ相手を狙う将どうしにも重なった分のずらしを掛ける（PM判断 2026-11-29 20:11）
local function semeHandan(shoList: { Sho }, center: EnemySpacing.Point): { [string]: EnemySpacing.Point }
	local list: { EnemySpacing.Semete } = {}
	for _, sho in shoList do
		table.insert(list, { id = sho.id, kaku = EnemySpacing.kakuOf(center, sho), mae = sho.mae })
	end
	local aida, kasane = EnemySpacing.semeAidaOf(Config.Kasanari.SemeAida, KARADA_AIDA, MAAI, #list)
	local haba = EnemySpacing.semeHabaOf(aida, MAAI, #list)
	local narabi = EnemySpacing.semeNarabi(list, haba, Config.Kasanari.SemeNebari)
	-- 判断は全員が同じ時点の位置を見る（サーバーの近くの体の一覧は Kioku 秒ごとの写し）
	local ima: { EnemySpacing.Neighbor & { id: string } } = {}
	for _, sho in shoList do
		table.insert(ima, { id = sho.id, x = sho.x, z = sho.z, radius = SHO_HANKEI + Config.Kasanari.ShoYoyu })
	end
	local saki: { [string]: EnemySpacing.Point } = {}
	for _, sho in shoList do
		local n = narabi[sho.id]
		local neighbors: { EnemySpacing.Neighbor } = {}
		if kasane then
			for _, hoka in ima do
				if hoka.id ~= sho.id then
					table.insert(neighbors, hoka)
				end
			end
		end
		local kaku = if n.gawa ~= 0 then n.kaku else nil
		saki[sho.id] = if kaku or #neighbors > 0
			then EnemySpacing.goal(sho, SHO_HANKEI, center, MAAI, neighbors, EnemySpacing.spinOfId(sho.id), kaku).point
			else EnemySpacing.goal(sho, SHO_HANKEI, center, MAAI, {}).point
		sho.mae = if n.gawa ~= 0 then n.gawa else nil
		if n.gawa ~= 0 then
			table.insert(sho.gawaKiroku, n.gawa)
		end
	end
	return saki
end

-- 判断を kaisu 回くり返し、将を止まる位置へ歩かせる（1 回の判断で 3.5 まで。止まる位置の幅 0.75 の中なら歩かない。
-- JoninKotaiService の fight と同じ）。idoX・idoZ は判断ごとに相手の動く量
local function semeAruku(shoList: { Sho }, center: EnemySpacing.Point, kaisu: number, idoX: number?, idoZ: number?)
	for _ = 1, kaisu do
		local saki = semeHandan(shoList, center)
		for _, sho in shoList do
			local goal = saki[sho.id]
			local dx, dz = goal.x - sho.x, goal.z - sho.z
			local kyori = math.sqrt(dx * dx + dz * dz)
			if kyori > EnemySpacing.TOLERANCE then
				local susumu = math.min(kyori, 3.5)
				sho.x += dx / kyori * susumu
				sho.z += dz / kyori * susumu
			end
		end
		center.x += idoX or 0
		center.z += idoZ or 0
	end
end

local function saishouNoAida(shoList: { Sho }): number
	local saishou = math.huge
	for i = 1, #shoList do
		for j = i + 1, #shoList do
			local dx, dz = shoList[i].x - shoList[j].x, shoList[i].z - shoList[j].z
			saishou = math.min(saishou, math.sqrt(dx * dx + dz * dz))
		end
	end
	return saishou
end

-- ずらした側が、途中で逆の側へ替わっていないか
local function gawaGaKawaranai(shoList: { Sho }): boolean
	for _, sho in shoList do
		for _, gawa in sho.gawaKiroku do
			if gawa ~= sho.gawaKiroku[1] then
				return false
			end
		end
	end
	return true
end

-- 判断を kaisu 回くり返した間に、将がいちばん動いた量（止まっていれば 0）
local function semeUgoki(shoList: { Sho }, center: EnemySpacing.Point, kaisu: number): number
	local okii = 0
	for _ = 1, kaisu do
		local mae: { EnemySpacing.Point } = {}
		for i, sho in shoList do
			mae[i] = { x = sho.x, z = sho.z }
		end
		semeAruku(shoList, center, 1)
		for i, sho in shoList do
			local dx, dz = sho.x - mae[i].x, sho.z - mae[i].z
			okii = math.max(okii, math.sqrt(dx * dx + dz * dz))
		end
	end
	return okii
end

test(
	"goal は、向きを渡すと相手から見たその向きの、同じ距離の位置を返す（渡さなければ前と同じ）",
	function()
		local mae = EnemySpacing.goal({ x = 20, z = 0 }, 2, PLAYER, 5, {})
		local onaji = EnemySpacing.goal({ x = 20, z = 0 }, 2, PLAYER, 5, {}, nil, nil)
		expect(onaji.point.x).toBe(mae.point.x)
		expect(onaji.point.z).toBe(mae.point.z)
		local zurashi = EnemySpacing.goal({ x = 20, z = 0 }, 2, PLAYER, 5, {}, nil, math.pi / 2)
		expect(zurashi.point.x).toBeNear(0, 1e-9)
		expect(zurashi.point.z).toBeNear(5, 1e-9)
		expect(zurashi.distance).toBeNear(20, 1e-9)
	end
)

test("向きは東が 0 で、同じ点は東（Kata.approachPoint と同じ）", function()
	expect(EnemySpacing.kakuOf(PLAYER, { x = 3, z = 0 })).toBeNear(0, 1e-9)
	expect(EnemySpacing.kakuOf(PLAYER, { x = 0, z = 3 })).toBeNear(math.pi / 2, 1e-9)
	expect(EnemySpacing.kakuOf(PLAYER, { x = 0, z = 0 })).toBe(0)
end)

test(
	"あける角度は、輪の上の 2 点の間があける間になる角度で、輪に収まらない人数なら等分まで縮める",
	function()
		local haba = EnemySpacing.semeHabaOf(4.5, 5, 2)
		expect(2 * 5 * math.sin(haba / 2)).toBeNear(4.5, 1e-9)
		expect(EnemySpacing.semeHabaOf(0, 5, 2)).toBe(0)
		expect(EnemySpacing.semeHabaOf(4.5, 0, 2)).toBe(0)
		-- 輪の直径より長い間は、真向かい
		expect(EnemySpacing.semeHabaOf(20, 5, 2)).toBeNear(math.pi, 1e-9)
		expect(EnemySpacing.semeHabaOf(4.5, 5, 12)).toBeNear(2 * math.pi / 12, 1e-9)
	end
)

test("1 人だけで狙っている将は、今の向きのまま", function()
	local narabi = EnemySpacing.semeNarabi({ { id = "Aun", kaku = 1.2 } }, SEME_HABA, 0.5)
	expect(narabi.Aun.kaku).toBe(1.2)
	expect(narabi.Aun.gawa).toBe(0)
	-- 前の判断でずらしていても、1 人になれば戻る
	narabi = EnemySpacing.semeNarabi({ { id = "Aun", kaku = 1.2, mae = -1 } }, SEME_HABA, 0.5)
	expect(narabi.Aun.kaku).toBe(1.2)
	expect(narabi.Aun.gawa).toBe(0)
	-- 1 人の止まる位置は、今までの式（相手から見て今の側の Maai 手前）と同じ
	local sho = { shoOf("Aun", 12, 9) }
	local saki = semeHandan(sho, { x = 0, z = 0 })
	local moto = EnemySpacing.goal(sho[1], 2, PLAYER, MAAI, {}).point
	expect(saki.Aun.x).toBe(moto.x)
	expect(saki.Aun.z).toBe(moto.z)
end)

test(
	"あける角度より離れている将どうしと、あける角度が 0 のときは、全員が今の向きのまま",
	function()
		local list = {
			{ id = "A", kaku = 0 },
			{ id = "B", kaku = SEME_HABA + 0.01 },
			{ id = "C", kaku = -SEME_HABA - 0.01 },
			{ id = "D", kaku = math.pi },
		}
		for id, n in EnemySpacing.semeNarabi(list, SEME_HABA, 0.5) do
			expect(n.gawa).toBe(0)
			for _, s in list do
				if s.id == id then
					expect(n.kaku).toBe(s.kaku)
				end
			end
		end
		for _, n in EnemySpacing.semeNarabi({ { id = "A", kaku = 0 }, { id = "B", kaku = 0 } }, 0, 0.5) do
			expect(n.gawa).toBe(0)
			expect(n.kaku).toBe(0)
		end
	end
)

test(
	"ID の順でいちばん前の将は動かず、後の将が今いる側へあける角度まで離れる",
	function()
		local narabi = EnemySpacing.semeNarabi({ { id = "B", kaku = 0.1 }, { id = "A", kaku = 0 } }, SEME_HABA, 0.5)
		expect(narabi.A.gawa).toBe(0)
		expect(narabi.A.kaku).toBe(0)
		expect(narabi.B.gawa).toBe(1)
		expect(narabi.B.kaku).toBeNear(SEME_HABA, 1e-9)
		narabi = EnemySpacing.semeNarabi({ { id = "A", kaku = 0 }, { id = "B", kaku = -0.1 } }, SEME_HABA, 0.5)
		expect(narabi.B.gawa).toBe(-1)
		expect(narabi.B.kaku).toBeNear(-SEME_HABA, 1e-9)
		-- まったく同じ向きは、角度の増える側
		narabi = EnemySpacing.semeNarabi({ { id = "A", kaku = 2 }, { id = "B", kaku = 2 } }, SEME_HABA, 0.5)
		expect(narabi.B.gawa).toBe(1)
		expect(narabi.B.kaku).toBeNear(2 + SEME_HABA, 1e-9)
		-- ±π をまたいでも近い
		local matagu = { { id = "A", kaku = math.pi - 0.05 }, { id = "B", kaku = -math.pi + 0.05 } }
		narabi = EnemySpacing.semeNarabi(matagu, SEME_HABA, 0.5)
		expect(narabi.B.gawa).toBe(1)
		expect(math.cos(narabi.B.kaku - (math.pi - 0.05 + SEME_HABA))).toBeNear(1, 1e-9)
	end
)

test(
	"同じ向きに重なった 3〜4 人は、いちばん前の将の両側へ分かれ、互いにあける角度以上離れる",
	function()
		local list: { EnemySpacing.Semete } = {}
		for i, id in { "A", "B", "C", "D" } do
			table.insert(list, { id = id, kaku = 1 + i * 1e-4 })
			if i >= 2 then
				local narabi = EnemySpacing.semeNarabi(list, SEME_HABA, 0.5)
				for a = 1, i do
					for b = a + 1, i do
						local sa = math.abs(narabi[list[a].id].kaku - narabi[list[b].id].kaku)
						expect(sa >= SEME_HABA - 1e-6).toBe(true)
					end
				end
			end
		end
		local narabi = EnemySpacing.semeNarabi(list, SEME_HABA, 0.5)
		expect(narabi.A.gawa).toBe(0)
		expect(narabi.B.gawa).toBe(1)
		expect(narabi.C.gawa).toBe(-1)
	end
)

test(
	"先に置いた 2 人の間に入った将は、押す角度の小さい側の外へ出て、歩く間に側が入れ替わらない",
	function()
		-- A が 0、B が あける角度、C がその間の A 寄り。C は B の側ではなく A の外へ出る
		local narabi = EnemySpacing.semeNarabi(
			{ { id = "A", kaku = 0 }, { id = "B", kaku = SEME_HABA }, { id = "C", kaku = SEME_HABA * 0.4 } },
			SEME_HABA,
			0.5
		)
		expect(narabi.B.gawa).toBe(0)
		expect(narabi.C.gawa).toBe(-1)
		expect(narabi.C.kaku).toBeNear(-SEME_HABA, 1e-9)
		local center = { x = 0, z = 0 }
		local sho = {
			shoOf("A", MAAI, 0),
			shoOf("B", MAAI * math.cos(SEME_HABA), MAAI * math.sin(SEME_HABA)),
			shoOf("C", MAAI * math.cos(SEME_HABA * 0.45), MAAI * math.sin(SEME_HABA * 0.45)),
		}
		semeAruku(sho, center, 20)
		expect(gawaGaKawaranai(sho)).toBe(true)
		expect(saishouNoAida(sho) >= 3).toBe(true)
	end
)

test(
	"前の判断でずらした側は、逆の側が十分近くなるまで替えない（同じ将は同じ側）",
	function()
		local nebari = Config.Kasanari.SemeNebari
		-- 前は増える側。わずかに減る側へ揺れても、増える側のまま
		local yure = SEME_HABA * nebari / 2 * 0.9
		local list: { EnemySpacing.Semete } = { { id = "A", kaku = 0 }, { id = "B", kaku = -yure, mae = 1 } }
		local narabi = EnemySpacing.semeNarabi(list, SEME_HABA, nebari)
		expect(narabi.B.gawa).toBe(1)
		expect(narabi.B.kaku).toBeNear(SEME_HABA, 1e-9)
		list = { { id = "A", kaku = 0 }, { id = "B", kaku = yure, mae = -1 } }
		narabi = EnemySpacing.semeNarabi(list, SEME_HABA, nebari)
		expect(narabi.B.gawa).toBe(-1)
		-- 覚えが無ければ、今いる側
		list = { { id = "A", kaku = 0 }, { id = "B", kaku = -yure } }
		narabi = EnemySpacing.semeNarabi(list, SEME_HABA, nebari)
		expect(narabi.B.gawa).toBe(-1)
		-- 逆の側へ大きく動いていれば（型の踏み込みで相手の向こうへ抜けた）、近い側へ替える
		local ooki = SEME_HABA * nebari / 2 * 1.1
		list = { { id = "A", kaku = 0 }, { id = "B", kaku = -ooki, mae = 1 } }
		narabi = EnemySpacing.semeNarabi(list, SEME_HABA, nebari)
		expect(narabi.B.gawa).toBe(-1)
	end
)

test(
	"同じ点に重なって止まった 2〜4 人の将は、歩いた後に互いに 3 以上あき、相手からの距離は変わらない",
	function()
		for ninzu = 2, 4 do
			-- 相手から見て同じ線の上に、間 0.07 で並ぶ（重なった分だけずらす計算では離れなかった並び）
			for _, muki in { 0, 1.1, 2.5, -2.9 } do
				local center = { x = 30, z = -12 }
				local sho: { Sho } = {}
				for i, id in { "Jonin4", "KaseiJonin1", "KaseiJonin2", "Shuryo" } do
					if i <= ninzu then
						local kyori = MAAI + (i - 1) * 0.07
						table.insert(
							sho,
							shoOf(id, center.x + math.cos(muki) * kyori, center.z + math.sin(muki) * kyori)
						)
					end
				end
				expect(saishouNoAida(sho) < 0.1).toBe(true)
				semeAruku(sho, center, 20)
				expect(saishouNoAida(sho) >= 3).toBe(true)
				expect(gawaGaKawaranai(sho)).toBe(true)
				for _, s in sho do
					local dx, dz = s.x - center.x, s.z - center.z
					expect(math.abs(math.sqrt(dx * dx + dz * dz) - MAAI) <= EnemySpacing.TOLERANCE + 1e-9).toBe(true)
				end
				-- ID の順でいちばん前の将は、角度ではずらされない。動くのは重なった分だけ（PM判断 2026-11-29 20:11 で、同じ相手を
				-- 狙う将どうしにも重なった分のずらしを戻した。前は初めの位置から動かなかった）
				local mx, mz =
					sho[1].x - (center.x + math.cos(muki) * MAAI), sho[1].z - (center.z + math.sin(muki) * MAAI)
				expect(math.sqrt(mx * mx + mz * mz) <= KARADA_AIDA / 2).toBe(true)
				-- 止まった後は、判断をくり返しても動かない（行ったり来たりしない）
				local mae: { [string]: EnemySpacing.Point } = {}
				for _, s in sho do
					mae[s.id] = { x = s.x, z = s.z }
				end
				semeAruku(sho, center, 8)
				for _, s in sho do
					expect(s.x).toBe(mae[s.id].x)
					expect(s.z).toBe(mae[s.id].z)
				end
			end
		end
	end
)

test(
	"遠くから同じ側を追ってくる将どうしは、動く相手の周りでも側が入れ替わらず、止まれば 3 以上あく",
	function()
		for ninzu = 2, 4 do
			local center = { x = 0, z = 0 }
			local sho: { Sho } = {}
			for i, id in { "Jonin1", "Jonin2", "Jonin3", "Jonin4" } do
				if i <= ninzu then
					-- 相手の西 30 から、横に 0.5 ずつずれて追う
					table.insert(sho, shoOf(id, -30 - i, (i - 2) * 0.5))
				end
			end
			-- 相手は東へ逃げる（1 回の判断で 1.5。将の 3.5 より遅い）
			semeAruku(sho, center, 40, 1.5, 0)
			-- 3 人までは、追う間も側が入れ替わらない。4 人からは、重なった分のずらし（PM判断 2026-11-29 20:11）で向きが動き、
			-- 追う間に側が替わることがある（止まれば替わらない。下で止まった後に動かないことを見る）
			if ninzu <= 3 then
				expect(gawaGaKawaranai(sho)).toBe(true)
			end
			-- 相手が止まった後
			semeAruku(sho, center, 20)
			if ninzu <= 3 then
				expect(gawaGaKawaranai(sho)).toBe(true)
			end
			expect(saishouNoAida(sho) >= 3).toBe(true)
			expect(semeUgoki(sho, center, 10)).toBe(0)
		end
	end
)

test(
	"止まる位置どうしの間は、輪に空きが残る人数なら体の間まで広げて重なった分のずらしも掛け、残らない人数なら前のまま",
	function()
		-- 輪（半径 5）に体の間 5 で並べると 1 人 60 度。1 人ぶんの空きが残るのは 5 人まで
		for ninzu = 2, 5 do
			local aida, kasane = EnemySpacing.semeAidaOf(4.5, 5, 5, ninzu)
			expect(aida).toBe(5)
			expect(kasane).toBe(true)
		end
		for ninzu = 6, 12 do
			local aida, kasane = EnemySpacing.semeAidaOf(4.5, 5, 5, ninzu)
			expect(aida).toBe(4.5)
			expect(kasane).toBe(false)
		end
		-- 角度の間のほうが広ければ、その間のまま両方掛ける
		local hiroi, kasaneHiroi = EnemySpacing.semeAidaOf(6, 5, 5, 2)
		expect(hiroi).toBe(6)
		expect(kasaneHiroi).toBe(true)
		-- 大きい体（半径 3 × 2 + 1 = 7）は 1 人 89 度。空きが残るのは 3 人まで
		local okii, kasaneOkii = EnemySpacing.semeAidaOf(4.5, 7, 5, 3)
		expect(okii).toBe(7)
		expect(kasaneOkii).toBe(true)
		local semai, kasaneSemai = EnemySpacing.semeAidaOf(4.5, 7, 5, 4)
		expect(semai).toBe(4.5)
		expect(kasaneSemai).toBe(false)
		-- 輪の直径より広い体の間は、2 人でも空きが残らない
		local futoi, kasaneFutoi = EnemySpacing.semeAidaOf(4.5, 11, 5, 2)
		expect(futoi).toBe(4.5)
		expect(kasaneFutoi).toBe(false)
		-- ずらさない設定は、ずらさないまま
		for _, v in { { 0, 5, 5 }, { -1, 5, 5 }, { 4.5, 5, 0 } } do
			local aida, kasane = EnemySpacing.semeAidaOf(v[1], v[2], v[3], 2)
			expect(aida).toBe(0)
			expect(kasane).toBe(false)
		end
	end
)

test(
	"同じ相手を狙う将は、角度のずらしと重なった分のずらしの両方が掛かっても、止まった後は動かない（押し合って震えない）",
	function()
		local ids = { "KariGanziGen1", "KariGanziGen2", "KariGanziGen3", "KariOite1", "KariOite2", "KariOite3" }
		-- 始まりの並び: 同じ点・相手から見て同じ線の上・横並び・相手を挟む・相手のすぐそば
		local hajime: { (i: number) -> (number, number) } = {
			function(_i: number)
				return 30, 0
			end,
			function(i: number)
				return 12 + i * 4, 0
			end,
			function(i: number)
				return 20, (i - 2) * 1.5
			end,
			function(i: number)
				return if i % 2 == 0 then 18 else -18, i
			end,
			function(i: number)
				return 5 + i * 0.2, 0.1 * i
			end,
		}
		for ninzu = 2, 6 do
			for _, oku in hajime do
				local sho: { Sho } = {}
				for i = 1, ninzu do
					local x, z = oku(i)
					table.insert(sho, shoOf(ids[i], x, z))
				end
				local center = { x = 0, z = 0 }
				semeAruku(sho, center, 60)
				-- 止まった後の 20 回の判断で、誰も動かない
				expect(semeUgoki(sho, center, 20)).toBe(0)
				-- 止まった将どうしは 3 以上あく（止まる位置どうしは体の間 5、止まる位置の幅の手前で止まっても 3.5）
				expect(saishouNoAida(sho) >= 3).toBe(true)
				-- 相手からの距離は Maai の近く（止まる位置の幅の中で止まる）
				for _, s in sho do
					local kyori = math.sqrt(s.x * s.x + s.z * s.z)
					expect(math.abs(kyori - MAAI) <= EnemySpacing.TOLERANCE + 1e-9).toBe(true)
				end
			end
		end
	end
)

test(
	"同じ点に重なって止まった 2 人は、次の判断で離れる（角度のずらしが掛からない向きでも、重なった分でずれる）",
	function()
		-- 2 人が相手から見て haba 以上離れた向きにいるつもりで、体は重なっている（型と踏み込みで寄った後）
		local a, b = shoOf("KariGanziGen1", MAAI, 0), shoOf("KariGanziGen2", MAAI, 0.4)
		local center = { x = 0, z = 0 }
		semeAruku({ a, b }, center, 30)
		expect(saishouNoAida({ a, b }) >= 3).toBe(true)
		expect(semeUgoki({ a, b }, center, 10)).toBe(0)
	end
)

test("Kasanari 節の、同じ相手を狙う将の止まる位置の値", function()
	local p = Config.Kasanari
	-- 3 人（伊賀2 の岩爺 3 人）までは、体の間で並べて重なった分のずらしも掛ける（PM判断 2026-11-29 20:11）
	for ninzu = 2, 3 do
		local aida, kasane = EnemySpacing.semeAidaOf(p.SemeAida, KARADA_AIDA, MAAI, ninzu)
		expect(p.SemeAida == 0 or (kasane and aida >= KARADA_AIDA)).toBe(true)
	end
	-- 止まる位置の幅の手前で止まった 2 人の間が 3 以上
	expect(p.SemeAida == 0 or p.SemeAida - 2 * EnemySpacing.TOLERANCE >= 3).toBe(true)
	-- 4 人までは、相手の周りの輪（Kata 節の Maai）に縮めずに収まる
	expect(EnemySpacing.semeHabaOf(p.SemeAida, MAAI, 4)).toBe(EnemySpacing.semeHabaOf(p.SemeAida, MAAI, 2))
	expect(p.SemeNebari >= 0 and p.SemeNebari < 2).toBe(true)
end)
