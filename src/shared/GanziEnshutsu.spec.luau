--!strict
local ActionState = require("./ActionState")
local Config = require("./Config")
local GanziEnshutsu = require("./GanziEnshutsu")
local Kata = require("./Kata")
local KataEnshutsu = require("./KataEnshutsu")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- 割り算の端数の分だけの許し
local GOSA = 1e-9

local function chikai(a: number, b: number)
	expect(math.abs(a - b) < 1e-6).toBe(true)
end

local KOJIN = Config.Kata.Kojin :: { [string]: { [string]: Config.KataDef } }
local GANZI = KOJIN.KariGanzi
-- 岩爺の通常 3 段（#429）。型 ID の順は 1・2・3 段目
local SANDAN = { "GanziHarai", "GanziKaeshi", "GanziKatsu" }
-- 岩爺の同じ表を使う個体（伊賀2 の五・七・十一の砦、伊賀3 の首領、伊賀4 の連合軍）
local UTSUSHI = { "KariGanziAto", "KariGanziGen1", "KariGanziGen2", "KariGanziGen3", "KariGanziJo", "KariGanziRen" }

local function enshutsuOf(kataId: string): Config.KataEnshutsuDef
	return GANZI[kataId].Enshutsu :: Config.KataEnshutsuDef
end

local function hakoOf(kataId: string): GanziEnshutsu.Hako
	return GanziEnshutsu.hakoOf(GANZI[kataId]) :: GanziEnshutsu.Hako
end

-- 位置 ten に置いた、太さ（直径）futosa の部品が、箱の中にあるか（部品の太さの半分も箱の中）
local function nakaDa(label: string, hako: GanziEnshutsu.Hako, ten: GanziEnshutsu.Ten, futosa: number)
	local hanbun = futosa / 2
	if
		ten.mae - hanbun < -GOSA
		or ten.mae + hanbun > hako.range + GOSA
		or math.abs(ten.yoko) + hanbun > hako.width / 2 + GOSA
	then
		error(
			`{label}: 前 {ten.mae}・右 {ten.yoko}（太さ {futosa}）が箱 前 {hako.range}・幅 {hako.width} の外`
		)
	end
end

-- 型の秒。攻撃の速さを掛けた時（将の型を速くするステージ）も、同じ決まりで読めることを見る
local function timelineRetsu(kataId: string): { ActionState.Timeline }
	local def = GANZI[kataId]
	return { Kata.timelineOf(def, 1), Kata.timelineOf(def, 1.2), ActionState.scale(Kata.timelineOf(def, 1), 1.2) }
end

test(
	"岩爺の通常 3 段（払い・返し・喝）に見た目があり、種類は Ganzi で始まって型ごとに違い、値は決まりの範囲（#429）",
	function()
		local shurui: { [string]: string } = {}
		for _, kataId in SANDAN do
			local def = GANZI[kataId]
			local e = def.Enshutsu
			if not e then
				error(`{kataId} に見た目（Enshutsu）が無い`)
			end
			expect({ kataId, string.sub(e.Kind, 1, 5) } :: { any }).toEqual({ kataId, "Ganzi" } :: { any })
			expect({ kataId, shurui[e.Kind] } :: { any }).toEqual({ kataId, nil } :: { any })
			shurui[e.Kind] = kataId
			for _, iro in { e.Iro, e.Iro2 } do
				expect(#iro).toBe(3)
				for _, value in iro do
					expect(value >= 0 and value <= 255).toBe(true)
				end
				-- 紫の系統（青がいちばん強く、次に赤、緑がいちばん弱い。乱舞の漆黒と同じ並び）
				expect(iro[3] >= iro[1] and iro[1] > iro[2]).toBe(true)
			end
			expect(e.Kazu >= 1).toBe(true)
			expect(e.Nobi > 0 and e.Nokori > 0).toBe(true)
			-- 通常の 3 段は画面の色を替えない。カメラを揺らすのは吹き飛ばす喝だけで、小さく
			expect(e.Gamen).toBe(0)
			expect(e.GamenByo < 1).toBe(true)
			expect(e.Yure >= 0 and e.Yure <= 0.5).toBe(true)
			-- 見た目の大きさの基準（前へ届く長さ）と、判定の箱が引ける
			expect({ kataId, KataEnshutsu.hankeiOf(def) ~= nil } :: { any }).toEqual({ kataId, true } :: { any })
			expect({ kataId, GanziEnshutsu.hakoOf(def) ~= nil } :: { any }).toEqual({ kataId, true } :: { any })
			-- 当たりの見た目は、型が片付く前（硬直の終わり + 0.5 秒）に消えきる
			for _, timeline in timelineRetsu(kataId) do
				local saigo = 0
				for _, scheduled in ActionState.hits(timeline) do
					saigo = math.max(saigo, scheduled.at)
				end
				expect(saigo + e.Nobi + e.Nokori <= ActionState.duration(timeline) + 0.5).toBe(true)
			end
		end
		expect((enshutsuOf("GanziHarai")).Yure).toBe(0)
		expect((enshutsuOf("GanziKaeshi")).Yure).toBe(0)
		expect((enshutsuOf("GanziKatsu")).Yure > 0).toBe(true)
		-- 乱舞（幻術 漆黒）の見た目は今のまま
		expect((GANZI.GanziShikkoku.Enshutsu :: Config.KataEnshutsuDef).Kind).toBe("Shikkoku")
	end
)

test(
	"型の表は 1 つ。伊賀2・3・4 の岩爺は同じ表を引くので、どの岩爺にも同じ見た目が出る（#429）",
	function()
		for _, id in UTSUSHI do
			expect({ id, KOJIN[id] == GANZI } :: { any }).toEqual({ id, true } :: { any })
			for _, kataId in SANDAN do
				local entry = Kata.get(kataId)
				expect(entry ~= nil).toBe(true)
				expect((entry :: Kata.Entry).def.Enshutsu).toBe(GANZI[kataId].Enshutsu)
				local aru = false
				for _, kouho in Kata.listOf(false, nil, id) do
					if kouho.id == kataId and kouho.def.Enshutsu == GANZI[kataId].Enshutsu then
						aru = true
					end
				end
				expect({ id, kataId, aru } :: { any }).toEqual({ id, kataId, true } :: { any })
			end
		end
	end
)

test(
	"見た目を足しても、通常 3 段の判定の形・威力・反応・続きは前のまま（判定・ダメージは維持）",
	function()
		local function hantei(kataId: string): { any }
			local def = GANZI[kataId]
			local hit = def.Hits[1]
			local shape = hit.Shape
			return {
				#def.Hits,
				shape.Kind,
				shape.Range,
				shape.Width,
				hit.Power,
				hit.Reaction,
				hit.Knockback,
				def.Tsugi or "-",
			}
		end
		expect(hantei("GanziHarai")).toEqual({ 1, "Box", 9, 8, 1.1, "Flinch", 6, "GanziKaeshi" })
		expect(hantei("GanziKaeshi")).toEqual({ 1, "Box", 9, 8, 1.1, "Flinch", 8, "GanziKatsu" })
		expect(hantei("GanziKatsu")).toEqual({ 1, "Box", 12, 7, 1.7, "Knockback", 55, "-" })
		-- 3 段とも判定は 1 回（当たりの見た目は 1 回だけ出る）
		for _, kataId in SANDAN do
			for _, timeline in timelineRetsu(kataId) do
				expect(#ActionState.hits(timeline)).toBe(1)
			end
		end
	end
)

test(
	"念の弧（払い・返し）は判定の箱の中に収まり、払いは右から左へ、返しは左から右へ走る",
	function()
		for _, kataId in { "GanziHarai", "GanziKaeshi" } do
			local hako = hakoOf(kataId)
			local ko = GanziEnshutsu.koOf(hako)
			-- 太さは、帯の芯と珠の大きいほう
			local futosa = math.max(GanziEnshutsu.KO_FUTOSA, GanziEnshutsu.TAMA_OKISA)
			for _, hidariHe in { true, false } do
				local mae: number? = nil
				for kizami = 0, 40 do
					local u = kizami / 40
					local ten = GanziEnshutsu.koTenOf(ko, u, hidariHe)
					nakaDa(`{kataId} 弧 u={u}`, hako, ten, futosa)
					-- 走る向きへ進み続ける（払いは右から左へ、返しは左から右へ）
					if mae then
						expect(if hidariHe then ten.yoko < mae else ten.yoko > mae).toBe(true)
					end
					mae = ten.yoko
				end
				-- 左右に同じだけ開き、真ん中がいちばん前
				local hajime = GanziEnshutsu.koTenOf(ko, 0, hidariHe)
				local owari = GanziEnshutsu.koTenOf(ko, 1, hidariHe)
				local naka = GanziEnshutsu.koTenOf(ko, 0.5, hidariHe)
				chikai(hajime.yoko, -owari.yoko)
				chikai(hajime.mae, owari.mae)
				expect(if hidariHe then hajime.yoko > 0 else hajime.yoko < 0).toBe(true)
				expect(naka.mae > hajime.mae).toBe(true)
				chikai(naka.yoko, 0)
				-- 進みの外の値は端に止まる
				expect(GanziEnshutsu.koTenOf(ko, -1, hidariHe)).toEqual(hajime)
				expect(GanziEnshutsu.koTenOf(ko, 2, hidariHe)).toEqual(owari)
			end
			-- 弧は箱の幅の半分より広く開く（払った幅が読める）
			expect(GanziEnshutsu.koTenOf(ko, 0, true).yoko * 2 > hako.width / 2).toBe(true)
		end
	end
)

test(
	"念の弧の帯は、当たりの時刻に走り始め、Nobi 秒までに端へ届き、Nokori 秒で消える。珠は帯の先が通った後に灯る",
	function()
		for _, kataId in { "GanziHarai", "GanziKaeshi" } do
			local def = enshutsuOf(kataId)
			local nagasa = def.Nobi + def.Nokori
			expect(GanziEnshutsu.hashiriOf(def, -0.01)).toBe(nil)
			expect(GanziEnshutsu.hashiriOf(def, nagasa + 0.01)).toBe(nil)
			local saki0, kosa0 = GanziEnshutsu.hashiriOf(def, 0)
			expect(saki0).toBe(0)
			expect(kosa0).toBe(1)
			local sakiNobi, kosaNobi = GanziEnshutsu.hashiriOf(def, def.Nobi)
			expect(sakiNobi).toBe(1)
			expect(kosaNobi).toBe(1)
			local _, kosaOwari = GanziEnshutsu.hashiriOf(def, nagasa)
			expect((kosaOwari :: number) < 1e-6).toBe(true)
			-- 先は戻らず、濃さは増えない
			local maeSaki, maeKosa = 0, 1
			for kizami = 0, 60 do
				local saki, kosa = GanziEnshutsu.hashiriOf(def, nagasa * kizami / 60)
				expect((saki :: number) >= maeSaki and (kosa :: number) <= maeKosa).toBe(true)
				maeSaki, maeKosa = saki :: number, kosa :: number
			end
			-- 珠（Kazu 粒）は弧の上に端から順に並ぶ。帯の先が届く前は灯らず、灯った後は薄れ続けて、帯と一緒に消える
			local kazu = math.floor(def.Kazu)
			expect(kazu >= 3 and kazu <= 8).toBe(true)
			local maeU = 0
			for ban = 1, kazu do
				local u = GanziEnshutsu.tamaOf(def, kazu, ban, 0)
				expect(u > maeU and u < 1).toBe(true)
				maeU = u
				local tomotta = false
				local maeTama = 1
				for kizami = 0, 60 do
					local t = nagasa * kizami / 60
					local _, kosa = GanziEnshutsu.tamaOf(def, kazu, ban, t)
					local saki = GanziEnshutsu.hashiriOf(def, t) :: number
					expect(kosa >= 0 and kosa <= 1).toBe(true)
					if kosa > 0 then
						-- 灯っている珠は、帯の先より後ろにある
						expect(saki + GOSA >= u).toBe(true)
						expect(kosa <= maeTama + GOSA).toBe(true)
						maeTama = kosa
						tomotta = true
					end
				end
				expect({ kataId, ban, tomotta } :: { any }).toEqual({ kataId, ban, true } :: { any })
				local _, owari = GanziEnshutsu.tamaOf(def, kazu, ban, nagasa)
				expect(owari).toBe(0)
			end
		end
	end
)

test(
	"喝の予備動作: 念の筋は箱の両の縁の内側を伸び、予備動作の 6 割までに箱の先へ届いて、当たりまでそのまま（向きと幅が読める）",
	function()
		local hako = hakoOf("GanziKatsu")
		for _, timeline in timelineRetsu("GanziKatsu") do
			local yobi = timeline.Startup
			local atari = ActionState.hits(timeline)[1].at
			expect(yobi > 0 and atari >= yobi).toBe(true)
			local maeSaki = 0
			for kizami = 0, 80 do
				local t = atari * kizami / 80
				local suji = GanziEnshutsu.sujiOf(hako, yobi, t)
				for _, gawa in { 1, -1 } do
					nakaDa(`筋 t={t}`, hako, { mae = suji.moto, yoko = gawa * suji.yoko }, GanziEnshutsu.SUJI_FUTOSA)
					nakaDa(`筋 t={t}`, hako, { mae = suji.saki, yoko = gawa * suji.yoko }, GanziEnshutsu.SUJI_FUTOSA)
				end
				expect(suji.saki >= suji.moto and suji.saki + GOSA >= maeSaki).toBe(true)
				maeSaki = suji.saki
				if t >= yobi * 0.6 then
					chikai(suji.saki + GanziEnshutsu.SUJI_FUTOSA / 2, hako.range)
				end
			end
			-- 出し始めは体のそば。予備動作の半ばで、もう箱の先の 8 割より先まで見えている
			local hajime = GanziEnshutsu.sujiOf(hako, yobi, 0)
			chikai(hajime.saki, hajime.moto)
			expect(hajime.moto < hako.range / 4).toBe(true)
			expect(GanziEnshutsu.sujiOf(hako, yobi, yobi / 2).saki > hako.range * 0.8).toBe(true)
			-- 2 本の筋の間は、箱の幅の 8 割より広い（当たる幅がそのまま見える）
			expect(hajime.yoko * 2 > hako.width * 0.8).toBe(true)
			-- 当たりの後も先は箱の先のまま
			chikai(GanziEnshutsu.sujiOf(hako, yobi, atari + 1).saki + GanziEnshutsu.SUJI_FUTOSA / 2, hako.range)
		end
		-- 予備動作の無い型でも、筋は箱の中
		chikai(GanziEnshutsu.sujiOf(hako, 0, 0).saki + GanziEnshutsu.SUJI_FUTOSA / 2, hako.range)
	end
)

test(
	"喝の予備動作: 気の粒は箱の前のほうの左右から掌の前へ寄るのをくり返し、箱の外へ出ない",
	function()
		local hako = hakoOf("GanziKatsu")
		local def = enshutsuOf("GanziKatsu")
		local kazu = math.floor(def.Kazu)
		expect(kazu >= 2 and kazu <= 8).toBe(true)
		for _, timeline in timelineRetsu("GanziKatsu") do
			local yobi = timeline.Startup
			local migi, hidari = 0, 0
			for ban = 1, kazu do
				local meguri = 0
				local maeYori = -1
				for kizami = 0, 200 do
					local t = yobi * kizami / 200
					local ten, yori = GanziEnshutsu.kiOf(hako, yobi, kazu, ban, t)
					nakaDa(`気の粒 {ban} t={t}`, hako, ten, GanziEnshutsu.KI_OKISA)
					expect(yori >= 0 and yori < 1).toBe(true)
					if yori < maeYori then
						meguri += 1
					end
					maeYori = yori
				end
				-- 予備動作の間に 2 巡りは掌へ寄る
				expect({ ban, meguri >= 2 } :: { any }).toEqual({ ban, true } :: { any })
				-- 出た所は箱の前のほう（半ばより先）。左右は粒ごとに決まった側
				local deru: GanziEnshutsu.Ten? = nil
				for kizami = 0, 400 do
					local ten, yori = GanziEnshutsu.kiOf(hako, yobi, kazu, ban, yobi * kizami / 400)
					if yori < 0.001 then
						deru = ten
						break
					end
				end
				if deru then
					expect(deru.mae > hako.range * 0.4).toBe(true)
					if deru.yoko > 0 then
						migi += 1
					else
						hidari += 1
					end
				end
			end
			-- 右からも左からも寄る（幅が読める）
			expect(migi > 0 and hidari > 0).toBe(true)
		end
	end
)

test(
	"喝の当たり: 衝撃の波は掌の先から出て広がり、Nobi 秒で 1 枚目の前の縁が箱の先にちょうど届き、箱の外へは出ない",
	function()
		local hako = hakoOf("GanziKatsu")
		local def = enshutsuOf("GanziKatsu")
		local nagasa = def.Nobi + def.Nokori
		local atsumi = GanziEnshutsu.NAMI_ATSUMI
		expect(GanziEnshutsu.NAMI_MAI >= 1).toBe(true)
		for mai = 1, GanziEnshutsu.NAMI_MAI do
			expect(GanziEnshutsu.namiOf(hako, def, mai, -0.01)).toBe(nil)
			expect(GanziEnshutsu.namiOf(hako, def, mai, nagasa + 0.01)).toBe(nil)
			local maeSaki, maeHaba, maeKosa = 0, 0, 1
			local deta = false
			for kizami = 0, 120 do
				local t = nagasa * kizami / 120
				local nami = GanziEnshutsu.namiOf(hako, def, mai, t)
				if not nami then
					-- 出る前だけ（2 枚目からの遅れ）
					expect(deta).toBe(false)
					continue
				end
				deta = true
				for v = -10, 10 do
					nakaDa(`波 {mai} t={t} v={v / 10}`, hako, GanziEnshutsu.namiTenOf(nami, v / 10), atsumi)
				end
				-- 真ん中がいちばん前で、端は後ろへ反る。前へ進み続け、広がり続け、濃さは増えない
				local naka = GanziEnshutsu.namiTenOf(nami, 0)
				local hashi = GanziEnshutsu.namiTenOf(nami, 1)
				chikai(naka.mae, nami.saki)
				expect(hashi.mae < naka.mae).toBe(true)
				chikai(hashi.yoko, -GanziEnshutsu.namiTenOf(nami, -1).yoko)
				expect(nami.saki + GOSA >= maeSaki and nami.haba + GOSA >= maeHaba).toBe(true)
				expect(nami.kosa <= maeKosa + GOSA and nami.kosa >= 0).toBe(true)
				maeSaki, maeHaba, maeKosa = nami.saki, nami.haba, nami.kosa
				-- 後ろの波は、前の波を追い越さない
				if mai > 1 then
					local mae = GanziEnshutsu.namiOf(hako, def, mai - 1, t) :: GanziEnshutsu.Nami
					expect(nami.saki <= mae.saki + GOSA and nami.haba <= mae.haba + GOSA).toBe(true)
				end
			end
			expect(deta).toBe(true)
			expect(maeKosa < 1e-6).toBe(true)
		end
		-- 1 枚目は、当たりの時刻に掌の先（体のそば）で濃く、Nobi 秒で前の縁が箱の先に重なり、幅は箱の幅の 8 割より広い
		local hajime = GanziEnshutsu.namiOf(hako, def, 1, 0) :: GanziEnshutsu.Nami
		expect(hajime.kosa).toBe(1)
		expect(hajime.saki < hako.range / 4).toBe(true)
		local todoita = GanziEnshutsu.namiOf(hako, def, 1, def.Nobi) :: GanziEnshutsu.Nami
		chikai(todoita.saki + atsumi / 2, hako.range)
		expect(todoita.kosa).toBe(1)
		expect(todoita.haba * 2 > hako.width * 0.8).toBe(true)
		expect(todoita.haba > hajime.haba).toBe(true)
	end
)

test(
	"骨の位置から置く光は、箱の縁から決まった余裕だけ内側へ収める。箱でない形は箱を返さない",
	function()
		local hako = hakoOf("GanziKatsu")
		local function osameru(mae: number, yoko: number, yoyu: number): GanziEnshutsu.Ten
			return GanziEnshutsu.osameru(hako, { mae = mae, yoko = yoko }, yoyu)
		end
		-- 中の点はそのまま
		expect(osameru(3, 1, 0.8)).toEqual({ mae = 3, yoko = 1 })
		-- 体の後ろ・箱の先・左右の外は、縁から余裕だけ内側へ
		expect(osameru(-2, 0, 0.8)).toEqual({ mae = 0.8, yoko = 0 })
		expect(osameru(hako.range + 5, 0, 0.8)).toEqual({ mae = hako.range - 0.8, yoko = 0 })
		expect(osameru(3, 99, 0.8)).toEqual({ mae = 3, yoko = hako.width / 2 - 0.8 })
		expect(osameru(3, -99, 0.8)).toEqual({ mae = 3, yoko = -(hako.width / 2 - 0.8) })
		for _, ten in { osameru(-9, -9, 0.8), osameru(99, 99, 0.8), osameru(0, 0, 0.8) } do
			nakaDa("収めた点", hako, ten, 1.6)
		end
		-- 乱舞（円）は箱を返さない（この計算は通常 3 段の箱の型だけに使う）
		expect(GanziEnshutsu.hakoOf(GANZI.GanziShikkoku)).toBe(nil)
		for _, kataId in SANDAN do
			local def = GANZI[kataId]
			local shape = def.Hits[1].Shape
			expect(hakoOf(kataId)).toEqual({ range = shape.Range :: number, width = shape.Width :: number })
		end
	end
)

test(
	"描き手（KataEgaku/Ganzi.luau）は 3 つの種類を持ち、時刻は場面の型の秒から読む（型の定義の秒を直に読まない）",
	function()
		local source = testkit.readFile("src/client/KataEgaku/Ganzi.luau")
		expect(source ~= nil).toBe(true)
		local text = source :: string
		for _, kataId in SANDAN do
			local kind = enshutsuOf(kataId).Kind
			expect({ kind, string.find(text, `egakite.{kind} = `, 1, true) ~= nil } :: { any }).toEqual(
				{ kind, true } :: { any }
			)
		end
		expect(string.find(text, "bamen.timeline", 1, true) ~= nil).toBe(true)
		for _, kinshi in { "YobiDosa", ".Active", ".Recovery", "task.delay", "task.wait" } do
			expect({ kinshi, string.find(text, kinshi, 1, true) } :: { any }).toEqual({ kinshi, nil } :: { any })
		end
	end
)
