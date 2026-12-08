--!strict
local ActionState = require("./ActionState")
local Config = require("./Config")
local HitShape = require("./HitShape")
local Kata = require("./Kata")
local KataEnshutsu = require("./KataEnshutsu")
local KohakuZan = require("./KohakuZan")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local function chikai(a: number, b: number)
	expect(math.abs(a - b) < 1e-6).toBe(true)
end

local KOJIN = Config.Kata.Kojin :: { [string]: { [string]: Config.KataDef } }
local KOHAKU = KOJIN.KariKohaku
-- 見た目を足した型（#431）と、その種類
local SHURUI = {
	KohakuKesa = KohakuZan.KESA,
	KohakuNagi = KohakuZan.NAGI,
	KohakuOroshi = KohakuZan.OROSHI,
	KohakuIai = KohakuZan.IAI,
}
local JUN = { "KohakuKesa", "KohakuNagi", "KohakuOroshi", "KohakuIai" }
-- 狐白の型の表を写して使う人物（伊賀2 の 2 度目・伊賀3 の狐白でない者・伊賀4 の副将）
local UTSUSHI = { "KariKohakuAto", "KariKohakuJo", "KariKohakuSai" }

local function enshutsuOf(kataId: string): Config.KataEnshutsuDef
	local e = KOHAKU[kataId].Enshutsu
	if not e then
		error(`{kataId} に見た目（Enshutsu）が無い`)
	end
	return e
end

local function koOf(kataId: string): KohakuZan.Ko
	local e = enshutsuOf(kataId)
	local ko = KohakuZan.koOf(e.Kind, KOHAKU[kataId].Hits[1].Shape, e.Kazu)
	if not ko then
		error(`{kataId} の弧が決まらない`)
	end
	return ko
end

-- 判定の原点（体の位置。前は -Z、右は +X）と、体の向きを前とした位置（前・右）が判定の形の水平の範囲に入っているか
local ORIGIN: HitShape.Origin = { position = vector.create(0, 0, 0), look = vector.create(0, 0, -1) }

local function nakaKa(kataId: string, mae: number, migi: number): boolean
	local shape = HitShape.fromDef(KOHAKU[kataId].Hits[1].Shape, Config.Hitbox.Height)
	return (HitShape.test(shape, ORIGIN, vector.create(migi, 0, -mae)))
end

local function vecOf(ten: KohakuZan.Ten): vector
	return vector.create(ten.migi, ten.takasa, -ten.mae)
end

test(
	"狐白の通常 3 段と抜き打ちに見た目があり、種類は Kohaku で始まって型ごとに違い、色は乱舞の白い刃の光と同じ（#431）",
	function()
		local ranbu = KOHAKU.KohakuRanbu.Enshutsu :: Config.KataEnshutsuDef
		for kataId, kind in SHURUI do
			local e = enshutsuOf(kataId)
			expect({ kataId, e.Kind } :: { any }).toEqual({ kataId, kind } :: { any })
			expect(string.sub(e.Kind, 1, 6)).toBe("Kohaku")
			-- 主の色は乱舞と同じ白。副の色は狐火の浅葱（青より緑が強い）
			expect(e.Iro).toEqual(ranbu.Iro)
			expect(#e.Iro2).toBe(3)
			for _, value in e.Iro2 do
				expect(value >= 0 and value <= 255).toBe(true)
			end
			expect(e.Iro2[2] > e.Iro2[1] and e.Iro2[3] > e.Iro2[1]).toBe(true)
			-- Kazu は弧の節の数（下限と上限の中）
			expect(KohakuZan.fushiOf(e.Kazu)).toBe(e.Kazu)
			expect(e.Nobi > 0 and e.Nokori > 0).toBe(true)
			-- 画面の色は替えない。カメラを揺らすのは、吹き飛ばす 3 段目と抜き打ちだけ
			expect(e.Gamen).toBe(0)
			expect(e.GamenByo).toBe(0)
			local futtobi = KOHAKU[kataId].Hits[1].Futtobi == true
			expect({ kataId, e.Yure > 0 } :: { any }).toEqual({ kataId, futtobi } :: { any })
			expect(e.Yure <= 0.5).toBe(true)
			-- 見た目の大きさの基準（箱の長さ・扇の半径）が引ける
			expect(KataEnshutsu.hankeiOf(KOHAKU[kataId]) ~= nil).toBe(true)
		end
		-- 乱舞の見た目は前のまま
		expect(ranbu).toEqual({
			Kind = "Zangeki",
			Iro = { 236, 246, 255 },
			Iro2 = { 110, 190, 255 },
			Kazu = 220,
			Nobi = 0.14,
			Nokori = 0.24,
			Gamen = 0,
			GamenByo = 0,
			Yure = 0.25,
		})
	end
)

test(
	"型の表を写して使う人物（伊賀2 の 2 度目・伊賀3 の狐白でない者・伊賀4 の副将）にも、同じ見た目が出る",
	function()
		for _, id in UTSUSHI do
			-- 同じ表そのもの（写しではない）なので、Enshutsu も同じ
			expect(KOJIN[id]).toBe(KOHAKU)
			local aru: { string } = {}
			for _, entry in Kata.listOf(false, nil, id) do
				if entry.def.Enshutsu then
					table.insert(aru, entry.id)
				end
			end
			table.sort(aru)
			expect(aru).toEqual({ "KohakuIai", "KohakuKesa", "KohakuNagi", "KohakuOroshi", "KohakuRanbu" })
			for kataId, kind in SHURUI do
				local entry = Kata.get(kataId) :: Kata.Entry
				expect(entry.def).toBe(KOJIN[id][kataId])
				expect((entry.def.Enshutsu :: Config.KataEnshutsuDef).Kind).toBe(kind)
			end
		end
	end
)

test("見た目を足しても、判定の形・威力・秒・続きは前のまま", function()
	local function hantei(def: Config.KataDef): { any }
		local hit = def.Hits[1]
		local shape = hit.Shape
		return {
			#def.Hits,
			shape.Kind,
			shape.Range or shape.Radius,
			shape.Width or shape.Angle,
			hit.Power,
			hit.Reaction,
			hit.Knockback,
			def.YobiDosa,
			def.Active,
			def.Recovery,
			def.Maai,
			def.Weight,
			def.Tsugi or "",
		}
	end
	expect(hantei(KOHAKU.KohakuKesa)).toEqual({ 1, "Box", 8, 7, 1, "Flinch", 6, 0.4, 0.1, 0.2, 7, 5, "KohakuNagi" })
	expect(hantei(KOHAKU.KohakuNagi)).toEqual({ 1, "Box", 8, 8, 1, "Flinch", 8, 0.3, 0.1, 0.2, 9, 0, "KohakuOroshi" })
	expect(hantei(KOHAKU.KohakuOroshi)).toEqual({ 1, "Box", 12, 5, 1.6, "Knockback", 55, 0.6, 0.1, 0.9, 12, 2, "" })
	expect(hantei(KOHAKU.KohakuIai)).toEqual({ 1, "Sector", 12, 160, 1.5, "Knockback", 55, 0.95, 0.1, 1.15, 9, 3, "" })
	-- 型の秒は攻撃の速さで割らない（Tosoku）。描き手は、この予備動作と判定の時刻から見た目の時刻を決める
	for _, kataId in JUN do
		local def = KOHAKU[kataId]
		local osoi, hayai = Kata.timelineOf(def, 1), Kata.timelineOf(def, 1.2)
		chikai(osoi.Startup, def.YobiDosa)
		chikai(hayai.Startup, def.YobiDosa)
		expect(#ActionState.hits(osoi)).toBe(1)
		chikai(ActionState.hits(osoi)[1].at, def.YobiDosa)
	end
end)

test(
	"弧の帯は、高さ・厚み・重ねの分を含めて判定の形の中に収まり、足もとより上・判定の高さより下にある",
	function()
		for _, kataId in JUN do
			local ko = koOf(kataId)
			local kazu = #ko.ten - 1
			expect(kazu).toBe(enshutsuOf(kataId).Kazu)
			local tatsu = vecOf(ko.tatsu)
			chikai(vector.magnitude(tatsu), 1)
			for index = 1, kazu do
				local a, b = vecOf(ko.ten[index]), vecOf(ko.ten[index + 1])
				local nagasa = vector.magnitude(b - a)
				expect(nagasa > 0.05).toBe(true)
				local muki = vector.normalize(b - a)
				-- 帯は振る面に垂直に立つ（弧の向きと直角）
				expect(math.abs(vector.dot(muki, tatsu)) < 1e-6).toBe(true)
				local yoko = vector.cross(muki, tatsu)
				-- 描き手が置く帯 1 枚: 節の真ん中の細りで、外の帯の高さ・内の帯の厚みのうち大きいほうまで
				local hosori = KohakuZan.hosoriOf((index - 0.5) / kazu)
				local tate = math.max(ko.obi.sotoTakasa * hosori, 0.05) / 2
				local atsusa = math.max(ko.obi.sotoAtsusa, ko.obi.uchiAtsusa) / 2
				expect(ko.obi.uchiTakasa < ko.obi.sotoTakasa).toBe(true)
				for step = 0, 4 do
					local naka = a + muki * (-KohakuZan.KASANE / 2 + (nagasa + KohakuZan.KASANE) * step / 4)
					for _, ue in { -1, 1 } do
						for _, soto in { -1, 1 } do
							local kado = naka + tatsu * (tate * ue) + yoko * (atsusa * soto)
							local label = `{kataId} 節{index} {step} {ue} {soto}`
							expect({ label, nakaKa(kataId, -kado.z, kado.x) } :: { any }).toEqual(
								{ label, true } :: { any }
							)
							expect({ label, kado.y > 0 and kado.y < Config.Hitbox.Height } :: { any }).toEqual(
								{ label, true } :: { any }
							)
						end
					end
				end
			end
		end
	end
)

test(
	"弧の先は判定の縁の近くまで届く（見た目が届く所と当たる所をそろえる）。真っ向は地面の裂け目が箱の先まで走る",
	function()
		for _, kataId in { "KohakuKesa", "KohakuNagi" } do
			local shape = KOHAKU[kataId].Hits[1].Shape
			local sakiMae, yokoMax = 0, 0
			for _, ten in koOf(kataId).ten do
				sakiMae = math.max(sakiMae, ten.mae)
				yokoMax = math.max(yokoMax, math.abs(ten.migi))
			end
			expect(sakiMae >= (shape.Range :: number) * 0.9).toBe(true)
			-- 箱の幅の 7 割より広く振る
			expect(yokoMax * 2 >= (shape.Width :: number) * 0.7).toBe(true)
		end
		-- 抜き打ちは、扇の縁の内側を、扇の開きの 9 割より広く走る
		local ogi = KOHAKU.KohakuIai.Hits[1].Shape
		local iai = koOf("KohakuIai").ten
		for _, ten in iai do
			local kyori = math.sqrt(ten.mae * ten.mae + ten.migi * ten.migi)
			expect(kyori >= (ogi.Radius :: number) * 0.9 and kyori < (ogi.Radius :: number)).toBe(true)
		end
		local hashi = iai[#iai]
		local hiraki = math.deg(math.atan2(hashi.migi, hashi.mae)) * 2
		expect(hiraki >= (ogi.Angle :: number) * 0.9 and hiraki < (ogi.Angle :: number)).toBe(true)
		-- 真っ向: 裂け目は斬り下ろした先（弧の終わり）から始まり、前へだけ進み、箱の先の 9 割より先まで届く。細い線のまま箱の中
		local hako = KOHAKU.KohakuOroshi.Hits[1].Shape
		local oroshi = koOf("KohakuOroshi")
		local sakeme = KohakuZan.sakemeOf(hako, oroshi)
		local moto = oroshi.ten[#oroshi.ten]
		chikai(sakeme[1].mae, moto.mae)
		chikai(sakeme[1].migi, moto.migi)
		expect(#sakeme >= 3).toBe(true)
		for index, ten in sakeme do
			expect(ten.takasa).toBe(0)
			if index > 1 then
				expect(ten.mae > sakeme[index - 1].mae).toBe(true)
			end
			for _, soto in { -1, 1 } do
				expect(nakaKa("KohakuOroshi", ten.mae, ten.migi + soto * KohakuZan.SAKEME_MOTO / 2)).toBe(true)
			end
		end
		expect(sakeme[#sakeme].mae >= (hako.Range :: number) * 0.9).toBe(true)
		expect(sakeme[#sakeme].migi).toBe(moto.migi)
		-- 細い線（予兆を覆わない）。先へ行くほど細い
		expect(KohakuZan.SAKEME_MOTO <= 0.5 and KohakuZan.SAKEME_SAKI < KohakuZan.SAKEME_MOTO).toBe(true)
	end
)

test(
	"弧の向きで型が読める: 袈裟は右上から左下、横薙ぎは左から右へ水平、真っ向は頭の上から前の地面へ、抜き打ちは左から右へ水平",
	function()
		local kesa = koOf("KohakuKesa")
		local nagi = koOf("KohakuNagi")
		local oroshi = koOf("KohakuOroshi")
		local iai = koOf("KohakuIai")
		for index = 2, #kesa.ten do
			-- 右から左へ、上から下へ
			expect(kesa.ten[index].migi < kesa.ten[index - 1].migi).toBe(true)
			expect(kesa.ten[index].takasa < kesa.ten[index - 1].takasa).toBe(true)
		end
		expect(kesa.ten[1].migi > 0 and kesa.ten[#kesa.ten].migi < 0).toBe(true)
		chikai(kesa.ten[1].migi, -kesa.ten[#kesa.ten].migi)
		-- 帯は斜めに立つ（上を向き、右上がりの面に垂直）
		expect(kesa.tatsu.takasa > 0 and kesa.tatsu.migi < 0).toBe(true)
		for _, ko in { nagi, iai } do
			for index = 2, #ko.ten do
				-- 左から右へ、同じ高さで
				expect(ko.ten[index].migi > ko.ten[index - 1].migi).toBe(true)
				expect(ko.ten[index].takasa).toBe(ko.ten[1].takasa)
			end
			expect(ko.ten[1].migi < 0).toBe(true)
			chikai(ko.ten[1].migi, -ko.ten[#ko.ten].migi)
			-- 周りを囲む下忍の頭より上（足もとから 3.6〜5.6。KataEgakuDogu.luau の決まり）
			expect(ko.ten[1].takasa >= 3.6 and ko.ten[1].takasa <= 5.6).toBe(true)
			expect(ko.tatsu).toEqual({ mae = 0, migi = 0, takasa = 1 })
		end
		-- 袈裟の真ん中も同じ高さの帯の中
		local naka = kesa.ten[(#kesa.ten + 1) // 2]
		expect(naka.takasa >= 3.6 and naka.takasa <= 5.6).toBe(true)
		-- 真っ向: 体の正面の縦の面の中。いちばん高い所は体（全高 5）の上、終わりは地面のすぐ上で、始めより前
		local ue = 0
		for _, ten in oroshi.ten do
			expect(ten.migi).toBe(0)
			ue = math.max(ue, ten.takasa)
		end
		expect(ue > 5.5).toBe(true)
		local owari = oroshi.ten[#oroshi.ten]
		expect(owari.takasa < 1 and owari.mae > oroshi.ten[1].mae).toBe(true)
		for index = 3, #oroshi.ten do
			-- 頭の上を過ぎたら、前へ出ながら下がる
			if oroshi.ten[index - 1].takasa < oroshi.ten[index - 2].takasa then
				expect(oroshi.ten[index].takasa < oroshi.ten[index - 1].takasa).toBe(true)
			end
			expect(oroshi.ten[index].mae > oroshi.ten[index - 1].mae).toBe(true)
		end
		-- 帯は横に立つ（正面から見て縦の一筋）
		expect(oroshi.tatsu).toEqual({ mae = 0, migi = 1, takasa = 0 })
	end
)

test(
	"弧は当たりの時刻から Nobi 秒より早く端まで走りきり、Nobi 秒まで濃いまま、Nokori 秒で消える。次の型の当たりまでに消える",
	function()
		for _, kataId in JUN do
			local e = enshutsuOf(kataId)
			expect(KohakuZan.miseruOf(e, 0)).toBe(0)
			expect(KohakuZan.miseruOf(e, e.Nobi)).toBe(1)
			expect(KohakuZan.miseruOf(e, e.Nobi * 0.5) < 1).toBe(true)
			local mae = -1
			for step = 0, 20 do
				local miseru = KohakuZan.miseruOf(e, e.Nobi * step / 20)
				expect(miseru >= mae and miseru <= 1).toBe(true)
				mae = miseru
			end
			expect(KohakuZan.kosaOf(e, -0.01)).toBe(0)
			expect(KohakuZan.kosaOf(e, 0)).toBe(1)
			expect(KohakuZan.kosaOf(e, e.Nobi)).toBe(1)
			local nakaba = KohakuZan.kosaOf(e, e.Nobi + e.Nokori / 2)
			expect(nakaba > 0 and nakaba < 1).toBe(true)
			chikai(KohakuZan.kosaOf(e, KataEnshutsu.nagasaOf(e)), 0)
			expect(KohakuZan.kosaOf(e, KataEnshutsu.nagasaOf(e) + 0.01)).toBe(0)
			-- 裂け目は、刀が地面へ届いてから走り始め、Nobi 秒で先まで届く（戻らない）
			expect(KohakuZan.sakemeSusumiOf(e, 0)).toBe(0)
			chikai(KohakuZan.sakemeSusumiOf(e, e.Nobi), 1)
			local maeSusumi = 0
			for step = 0, 20 do
				local susumi = KohakuZan.sakemeSusumiOf(e, KataEnshutsu.nagasaOf(e) * step / 20)
				expect(susumi >= maeSusumi and susumi <= 1).toBe(true)
				maeSusumi = susumi
			end
			-- 型を終える前に消える（抜き打ちの弧は型の間の見た目なので、型と一緒に片付く）
			local def = KOHAKU[kataId]
			local timeline = Kata.timelineOf(def, 1)
			local atari = ActionState.hits(timeline)[1].at
			local nokori = ActionState.duration(timeline) - atari
			local tsugi = if def.Tsugi then KOHAKU[def.Tsugi] else nil
			if tsugi then
				-- 続きの型の当たりの時刻より前に消える（前の段の弧と次の段の弧が重ならない）
				nokori += ActionState.hits(Kata.timelineOf(tsugi, 1))[1].at
			end
			expect({ kataId, KataEnshutsu.nagasaOf(e) < nokori } :: { any }).toEqual({ kataId, true } :: { any })
		end
	end
)

test(
	"抜き打ちの溜めは、予備動作の 6 割までに刃筋の線が扇の右の端へ届き、当たりまでそのまま。鞘口の光は当たりまで大きくなり、直前に閃く",
	function()
		local def = KOHAKU.KohakuIai
		local timeline = Kata.timelineOf(def, 1)
		local yobi = ActionState.hits(timeline)[1].at
		chikai(yobi, timeline.Startup)
		local hajime = KohakuZan.tameOf(yobi, 0)
		expect(hajime).toEqual({ sen = 0, hikari = 0, hirameki = 0 })
		expect(KohakuZan.tameOf(yobi, yobi * 0.3).sen < 1).toBe(true)
		chikai(KohakuZan.tameOf(yobi, yobi * 0.6).sen, 1)
		-- 線が届いた時、光はまだ溜まりきっていない（予備動作の後半は、扇の向きと広さが見えたまま溜めが続く）
		expect(KohakuZan.tameOf(yobi, yobi * 0.6).hikari < 1).toBe(true)
		expect(KohakuZan.tameOf(yobi, yobi * 0.6).hirameki).toBe(0)
		local owari = KohakuZan.tameOf(yobi, yobi)
		chikai(owari.sen, 1)
		chikai(owari.hikari, 1)
		chikai(owari.hirameki, 1)
		local mae = hajime
		for step = 1, 40 do
			local tame = KohakuZan.tameOf(yobi, yobi * step / 40)
			expect(tame.sen >= mae.sen and tame.sen <= 1).toBe(true)
			expect(tame.hikari > mae.hikari and tame.hikari <= 1 + 1e-9).toBe(true)
			expect(tame.hirameki >= mae.hirameki and tame.hirameki <= 1).toBe(true)
			mae = tame
		end
		-- 予備動作に対する割合で決まる（型の秒が替わっても同じ進み方。秒を持たない）
		for step = 0, 10 do
			local a = KohakuZan.tameOf(yobi, yobi * step / 10)
			local b = KohakuZan.tameOf(yobi / 1.2, yobi / 1.2 * step / 10)
			chikai(a.sen, b.sen)
			chikai(a.hikari, b.hikari)
			chikai(a.hirameki, b.hirameki)
		end
		-- 当たりの後と、予備動作の無い型は溜まりきった姿
		expect(KohakuZan.tameOf(yobi, yobi + 1)).toEqual(owari)
		expect(KohakuZan.tameOf(0, 0)).toEqual(owari)
	end
)

test(
	"節の数は 4〜14 に収め、1 つの型で作る部品は通常が 20 個より少なく、抜き打ちも 30 個より少ない（スマホの重さ）",
	function()
		expect(KohakuZan.fushiOf(1)).toBe(4)
		expect(KohakuZan.fushiOf(7.9)).toBe(7)
		expect(KohakuZan.fushiOf(100)).toBe(14)
		for _, kataId in JUN do
			local e = enshutsuOf(kataId)
			local kazu = KohakuZan.buhinKazuOf(e.Kind, e.Kazu)
			-- 帯 2 枚 × 節の数より多い（火花の元ほか）
			expect(kazu > e.Kazu * 2).toBe(true)
			expect({ kataId, kazu < (if kataId == "KohakuIai" then 30 else 20) } :: { any }).toEqual(
				{ kataId, true } :: { any }
			)
			-- 1 フレームに作る部品の上限（Omosa 節）の 4 分の 1 より少ない
			expect(kazu * 4 < Config.Omosa.Buhin).toBe(true)
		end
	end
)

test("ほかの種類と、形の合わない判定には弧を出さない", function()
	local hako: Config.ShapeDef = { Kind = "Box", Range = 8, Width = 7 }
	local ogi: Config.ShapeDef = { Kind = "Sector", Radius = 12, Angle = 160 }
	expect(KohakuZan.koOf("Zangeki", hako, 7)).toBe(nil)
	expect(KohakuZan.koOf(KohakuZan.KESA, ogi, 7)).toBe(nil)
	expect(KohakuZan.koOf(KohakuZan.OROSHI, ogi, 7)).toBe(nil)
	expect(KohakuZan.koOf(KohakuZan.IAI, hako, 7)).toBe(nil)
	-- 判定の形が替わっても、その形の中に収まる（狭い箱・狭い扇）
	local semai = KohakuZan.koOf(KohakuZan.NAGI, { Kind = "Box", Range = 5, Width = 3 }, 7) :: KohakuZan.Ko
	for _, ten in semai.ten do
		expect(ten.mae > 0 and ten.mae < 5 and math.abs(ten.migi) < 1.5).toBe(true)
	end
	local hosoi = KohakuZan.koOf(KohakuZan.IAI, { Kind = "Sector", Radius = 6, Angle = 60 }, 7) :: KohakuZan.Ko
	for _, ten in hosoi.ten do
		expect(math.sqrt(ten.mae * ten.mae + ten.migi * ten.migi) < 6).toBe(true)
		expect(math.deg(math.atan2(math.abs(ten.migi), ten.mae)) < 30).toBe(true)
	end
end)
