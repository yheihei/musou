--!strict
-- 区画の景色の計算（夜明け前から朝日への進み・2つの姿の混ぜ方・範囲の中か）。

local Config = require("./Config")
local Dankai = require("./Dankai")
local Keshiki = require("./Keshiki")
local Stages = require("./Stages")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local DEF = Config.Keshiki.Iga1

test("景色は区画の名前で引き、名前でない値と景色の無い区画は nil", function()
	expect(Keshiki.of("Iga1")).toBe(DEF)
	expect(Keshiki.of("Test")).toBe(nil)
	expect(Keshiki.of(nil)).toBe(nil)
	expect(Keshiki.of(1)).toBe(nil)
end)

test("時間では JikanSusumi まで進み、勝つと KattaByo 秒で朝日になる", function()
	local zentai = Config.Stage.TimeLimit
	expect(Keshiki.susumiOf(DEF, zentai, zentai, nil)).toBe(0)
	expect(Keshiki.susumiOf(DEF, nil, zentai, nil)).toBe(0)
	expect(Keshiki.susumiOf(DEF, 0, zentai, nil)).toBeNear(DEF.JikanSusumi, 1e-9)
	expect(Keshiki.susumiOf(DEF, zentai / 2, zentai, nil)).toBeNear(DEF.JikanSusumi / 2, 1e-9)
	local hajime = Keshiki.susumiOf(DEF, zentai / 2, zentai, 0)
	expect(hajime).toBeNear(DEF.JikanSusumi / 2, 1e-9)
	local naka = Keshiki.susumiOf(DEF, zentai / 2, zentai, DEF.KattaByo / 2)
	expect(naka > hajime and naka < 1).toBe(true)
	expect(Keshiki.susumiOf(DEF, zentai / 2, zentai, DEF.KattaByo)).toBeNear(1, 1e-9)
	expect(Keshiki.susumiOf(DEF, zentai / 2, zentai, DEF.KattaByo * 3)).toBeNear(1, 1e-9)
end)

test("混ぜると 0 は始めの姿、1 は終わりの姿、間はその間", function()
	local a = Keshiki.mazeru(DEF.Hajime, DEF.Owari, 0)
	local b = Keshiki.mazeru(DEF.Hajime, DEF.Owari, 1)
	local naka = Keshiki.mazeru(DEF.Hajime, DEF.Owari, 0.5)
	expect(a.ClockTime).toBe(DEF.Hajime.ClockTime)
	expect(b.ClockTime).toBe(DEF.Owari.ClockTime)
	expect(naka.ClockTime).toBeNear((DEF.Hajime.ClockTime + DEF.Owari.ClockTime) / 2, 1e-9)
	expect(b.Kiri.Color[2]).toBe(DEF.Owari.Kiri.Color[2])
	expect(a.Iro.TintColor[3]).toBe(DEF.Hajime.Iro.TintColor[3])
	expect(Keshiki.mazeru(DEF.Hajime, DEF.Owari, 2).Brightness).toBe(DEF.Owari.Brightness)
end)

test("目標へは byo 秒で 0 から 1 まで動く速さを超えずに寄る", function()
	expect(Keshiki.yoseru(0, 1, 0.1, 1)).toBeNear(0.1, 1e-9)
	expect(Keshiki.yoseru(1, 0, 0.1, 1)).toBeNear(0.9, 1e-9)
	expect(Keshiki.yoseru(0.95, 1, 0.1, 1)).toBe(1)
	expect(Keshiki.yoseru(0.3, 0.7, 0.1, 0)).toBe(0.7)
end)

test("範囲の中は中心から大きさの半分まで", function()
	expect(Keshiki.hannaiOf(3000, -110, 3000, -110, 1100, 1620)).toBe(true)
	expect(Keshiki.hannaiOf(3549, 699, 3000, -110, 1100, 1620)).toBe(true)
	expect(Keshiki.hannaiOf(3551, 0, 3000, -110, 1100, 1620)).toBe(false)
	expect(Keshiki.hannaiOf(0, 0, 3000, -110, 1100, 1620)).toBe(false)
end)

test("伊賀1は日の出の前に始まり、朝日は日の出の後。色は 0〜255", function()
	expect(DEF.Hajime.ClockTime < 6).toBe(true)
	expect(DEF.Owari.ClockTime > 6).toBe(true)
	expect(DEF.JikanSusumi >= 0 and DEF.JikanSusumi <= 1).toBe(true)
	for _, sugata in { DEF.Hajime, DEF.Owari } do
		for _, rgb in
			{
				sugata.Ambient,
				sugata.OutdoorAmbient,
				sugata.Kiri.Color,
				sugata.Kiri.Decay,
				sugata.Iro.TintColor,
				sugata.Kumo.Color,
			}
		do
			expect(#rgb).toBe(3)
			for _, value in rgb do
				expect(value >= 0 and value <= 255).toBe(true)
			end
		end
	end
	for _, item in DEF.Tadayoi do
		expect(item.Rate >= 0).toBe(true)
		expect(item.Jumyo[1] <= item.Jumyo[2]).toBe(true)
		expect(item.Hayasa[1] <= item.Hayasa[2]).toBe(true)
	end
end)

test(
	"伊賀2 の新しい配置は夜のまま時間では進まず、勝つと夜明け前へ進む。ほかの区画には景色を足していない（#154）",
	function()
		local def = Config.Keshiki.Iga2Shin
		expect(Keshiki.of("Iga2Shin")).toBe(def)
		-- 試験用ステージは今までどおり景色なし
		expect(Keshiki.of("Test")).toBe(nil)
		local kukaku = {}
		for name in Config.Keshiki do
			table.insert(kukaku, name)
		end
		table.sort(kukaku)
		-- 伊賀3 の行は #341 で足した（下の検査）
		-- ロビーの行は #338 で足した（下の検査）
		-- 伊賀4 の行は #401 で足した（末尾の検査）
		expect(kukaku).toEqual({ "Iga1", "Iga2Shin", "Iga3", "Iga4", "Lobby" })
		-- 夜（日の出の前）で、時間では進まない
		expect(def.Hajime.ClockTime < 4 or def.Hajime.ClockTime > 20).toBe(true)
		expect(def.JikanSusumi).toBe(0)
		expect(Keshiki.susumiOf(def, 0, 2400, nil)).toBe(0)
		expect(Keshiki.susumiOf(def, 100, 2400, def.KattaByo)).toBe(1)
		-- 暗くても道と人が読めるよう、外の環境光は伊賀1 の夜明け前の 7 割より落とさない
		local iga1 = Config.Keshiki.Iga1.Hajime.OutdoorAmbient
		for index = 1, 3 do
			expect(def.Hajime.OutdoorAmbient[index] >= iga1[index] * 0.7).toBe(true)
		end
		-- 月明かりの当たる漆喰や石垣がにじまず、炎と窓の灯りだけがにじむしきい値（画面で合わせた。0.95 では白い壁が飛ぶ）
		expect(def.Hajime.Bloom.Threshold >= 1 and def.Hajime.Bloom.Threshold <= 1.2).toBe(true)
	end
)

-- 段で進む前（#341 の前）の進みの式。伊賀1・伊賀2 の進みが変わっていないことを、今の関数と照らす
local function maeNoSusumi(def: Keshiki.Def, nokori: number?, zentai: number?, kattaKara: number?): number
	local jikan = 0
	if nokori and zentai and zentai > 0 then
		jikan = math.clamp(1 - nokori / zentai, 0, 1) * def.JikanSusumi
	end
	if kattaKara and kattaKara >= 0 then
		local x = math.clamp(kattaKara / def.KattaByo, 0, 1)
		return jikan + (1 - jikan) * (x * x * (3 - 2 * x))
	end
	return jikan
end

test(
	"伊賀1・伊賀2 は時間で進むまま。進みの元を選ぶ口でも前と同じ値で、今の段を渡しても変わらない（#341）",
	function()
		local zentai = Config.Stage.TimeLimit
		-- 進みに関わる値は前のまま
		expect(Config.Keshiki.Iga1.JikanSusumi).toBe(0.45)
		expect(Config.Keshiki.Iga1.KattaByo).toBe(10)
		expect(Config.Keshiki.Iga2Shin.JikanSusumi).toBe(0)
		expect(Config.Keshiki.Iga2Shin.KattaByo).toBe(12)
		for _, name in { "Iga1", "Iga2Shin" } do
			local def = Config.Keshiki[name]
			expect(def.SusumiMoto).toBe(nil)
			expect(def.DanSusumi).toBe(nil)
			expect(def.SusumiByo).toBe(nil)
			expect(def.Honoo).toBe(nil)
			expect(Keshiki.danDeSusumu(def)).toBe(false)
			expect(Keshiki.susumiByoOf(def)).toBe(3)
			expect(Keshiki.honooOf(name)).toBe(nil)
			-- 今の段を読んでも、段の進みは前の値のまま
			expect(Keshiki.danSusumiOf(def, "Honmaru", 0)).toBe(0)
			expect(Keshiki.danSusumiOf(def, "Kaisen", 0.3)).toBe(0.3)
			for _, nokori in { false, 0, zentai * 0.25, zentai * 0.5, zentai, zentai * 2 } :: { any } do
				for _, katta in { false, 0, 1, def.KattaByo / 2, def.KattaByo, def.KattaByo * 3 } :: { any } do
					local n: number? = if nokori == false then nil else nokori
					local k: number? = if katta == false then nil else katta
					local mae = maeNoSusumi(def, n, zentai, k)
					expect(Keshiki.susumiOf(def, n, zentai, k)).toBeNear(mae, 1e-12)
					for _, dan in { false, 0, 0.5, 1 } :: { any } do
						local d: number? = if dan == false then nil else dan
						local ima = Keshiki.susumiMotoOf(def, { nokori = n, zentai = zentai, dan = d, kattaKara = k })
						expect(ima).toBeNear(mae, 1e-12)
					end
				end
			end
			-- 漂う粒の量は進みで変わらない
			for _, item in def.Tadayoi do
				expect(item.RateOwari).toBe(nil)
				for _, susumi in { 0, 0.4, 1 } do
					expect(Keshiki.tadayoiRateOf(item, susumi)).toBe(item.Rate)
				end
			end
		end
	end
)

test(
	"伊賀3 は段で進む。今の段の並びの全部に進みがあり、段の順に減らない（#341）",
	function()
		local stage = Stages.get("Iga3")
		local teigi = Dankai.get("Iga3")
		assert(stage and teigi, "伊賀3 のステージと段の表が無い")
		local def = Keshiki.of(stage.kukaku)
		assert(def, "伊賀3 の区画の景色が無い")
		local hyo = def.DanSusumi
		assert(hyo, "伊賀3 の景色に段ごとの進みが無い")
		expect(Keshiki.danDeSusumu(def)).toBe(true)
		-- 表の段は、今の段の並び（奥曲輪を足した 7 段。#340）とちょうど同じ
		local ids = {}
		local mae = -1
		for _, dan in teigi.dan do
			local value = hyo[dan.id]
			expect(type(value)).toBe("number")
			expect(value >= mae).toBe(true)
			expect(value >= 0 and value < 1).toBe(true)
			mae = value
			ids[dan.id] = true
		end
		for id in hyo do
			expect(ids[id]).toBe(true)
		end
		local saisho = teigi.dan[1].id
		local saigo = teigi.dan[#teigi.dan].id
		expect(saigo).toBe("Honmaru")
		expect(hyo[saisho]).toBe(0)
		-- 段ごとに進みが違う（どの段でも景色が動く）
		for index = 2, #teigi.dan do
			expect(hyo[teigi.dan[index].id] > hyo[teigi.dan[index - 1].id]).toBe(true)
		end
		-- 今の段の進み。読めない値（全部済んだ後の空の文字列・無い ID・文字列でない値）は前の値のまま
		expect(Keshiki.danSusumiOf(def, saisho, 0.5)).toBe(0)
		expect(Keshiki.danSusumiOf(def, "Sannomaru", 0)).toBe(hyo.Sannomaru)
		expect(Keshiki.danSusumiOf(def, "", hyo.Honmaru)).toBe(hyo.Honmaru)
		expect(Keshiki.danSusumiOf(def, nil, 0.3)).toBe(0.3)
		expect(Keshiki.danSusumiOf(def, "Nai", 0.3)).toBe(0.3)
		expect(Keshiki.danSusumiOf(def, 3, 0.3)).toBe(0.3)
		-- 時間では進まず、段の進みがそのまま景色の進み。勝つと、最後の段の進みから KattaByo 秒で残光（1）へ
		local zentai = Config.Stage.TimeLimit
		for _, dan in teigi.dan do
			local d = hyo[dan.id]
			for _, nokori in { 0, zentai / 2, zentai } do
				expect(Keshiki.susumiMotoOf(def, { nokori = nokori, zentai = zentai, dan = d })).toBe(d)
			end
		end
		expect(Keshiki.susumiMotoOf(def, { dan = nil })).toBe(0)
		local honmaru = hyo.Honmaru
		expect(Keshiki.susumiMotoOf(def, { dan = honmaru, kattaKara = 0 })).toBeNear(honmaru, 1e-9)
		local naka = Keshiki.susumiMotoOf(def, { dan = honmaru, kattaKara = def.KattaByo / 2 })
		expect(naka > honmaru and naka < 1).toBe(true)
		expect(Keshiki.susumiMotoOf(def, { dan = honmaru, kattaKara = def.KattaByo })).toBeNear(1, 1e-9)
		-- 進みを寄せる速さは、段 1 つぶんが一瞬で変わらない遅さ
		expect(Keshiki.susumiByoOf(def) >= 10).toBe(true)
	end
)

test(
	"伊賀3 は昼に始まり、本丸の段で日の入りの前の夕暮れ、勝つと残光。暗くしすぎず、霧は伊賀1 より薄い（#341）",
	function()
		local def = Config.Keshiki.Iga3
		local hyo = def.DanSusumi
		assert(hyo, "伊賀3 の景色に段ごとの進みが無い")
		local function jikoku(susumi: number): number
			return Keshiki.mazeru(def.Hajime, def.Owari, susumi).ClockTime
		end
		-- 昼（正午の前後）から始まる
		expect(def.Hajime.ClockTime >= 11 and def.Hajime.ClockTime <= 14).toBe(true)
		-- 本丸の段は夕暮れ（日の入り 18 の前で、日がまだ地平の上にある時刻）。三の丸の段はまだ午後の半ば。
		-- Studio で見ると、空が橙に変わるのは 17.6 時を過ぎてから（17.3 時は青いまま。2026-12-05 #341）
		expect(jikoku(hyo.Honmaru) >= 17.55 and jikoku(hyo.Honmaru) <= 17.75).toBe(true)
		expect(jikoku(hyo.Sannomaru) >= 14 and jikoku(hyo.Sannomaru) <= 16).toBe(true)
		-- 勝った後の残光も、日の入りの前（夜にしない。月明かりに替わる 18 を越えない）
		expect(def.Owari.ClockTime > jikoku(hyo.Honmaru) and def.Owari.ClockTime < 18).toBe(true)
		-- 日の向き（緯度）は変えない（途中で影の向きが南北に振れない）。北半球の高め（日が南の本陣の側から差す）
		expect(def.Hajime.GeographicLatitude).toBe(def.Owari.GeographicLatitude)
		expect(def.Hajime.GeographicLatitude > 23.5).toBe(true)
		for _, sugata in { def.Hajime, def.Owari } do
			-- 霧は伊賀1（スマホの基準）より濃くしない
			expect(sugata.Kiri.Density <= Config.Keshiki.Iga1.Owari.Kiri.Density).toBe(true)
			for _, rgb in
				{
					sugata.Ambient,
					sugata.OutdoorAmbient,
					sugata.Kiri.Color,
					sugata.Kiri.Decay,
					sugata.Iro.TintColor,
					sugata.Kumo.Color,
				}
			do
				expect(#rgb).toBe(3)
				for _, value in rgb do
					expect(value >= 0 and value <= 255).toBe(true)
				end
			end
		end
		-- 夕暮れでも敵・予兆・名札が読める明るさ: 外の環境光は、夜の伊賀2 より明るく、伊賀1 の夜明け前より暗くしない
		local yoru = Config.Keshiki.Iga2Shin.Hajime.OutdoorAmbient
		local yoake = Config.Keshiki.Iga1.Hajime.OutdoorAmbient
		local function akarusa(rgb: { number }): number
			return rgb[1] + rgb[2] + rgb[3]
		end
		expect(akarusa(def.Owari.OutdoorAmbient) > akarusa(yoru)).toBe(true)
		expect(akarusa(def.Owari.OutdoorAmbient) >= akarusa(yoake) * 0.9).toBe(true)
		expect(def.Owari.Brightness >= 2).toBe(true)
		-- 炎がにじむしきいは、夕暮れへ向けて下がる（昼は漆喰をにじませない）
		expect(def.Owari.Bloom.Threshold < def.Hajime.Bloom.Threshold).toBe(true)
		expect(def.Owari.Bloom.Threshold >= 1).toBe(true)
		-- 火の粉は昼には出さず、夕暮れへ向けて増える
		local hinoko = def.Tadayoi[1]
		expect(hinoko.Name).toBe("Hinoko")
		expect(Keshiki.tadayoiRateOf(hinoko, 0)).toBe(0)
		expect(Keshiki.tadayoiRateOf(hinoko, 0.5)).toBeNear((hinoko.RateOwari or 0) / 2, 1e-9)
		expect(Keshiki.tadayoiRateOf(hinoko, 1)).toBe(hinoko.RateOwari)
		expect(Keshiki.tadayoiRateOf(hinoko, 2)).toBe(hinoko.RateOwari)
		for _, item in def.Tadayoi do
			expect(item.Jumyo[1] <= item.Jumyo[2]).toBe(true)
			expect(item.Hayasa[1] <= item.Hayasa[2]).toBe(true)
		end
	end
)

test(
	"伊賀3 の炎の基準は、夕焼けの霧と雲の色より白っぽく明るい。照り返しは上限の内（#341。#348・#345 が読む）",
	function()
		local stage = Stages.get("Iga3")
		assert(stage, "伊賀3 のステージが無い")
		local honoo = Keshiki.honooOf(stage.kukaku)
		assert(honoo, "伊賀3 の炎の基準が無い")
		expect(honoo).toBe(Config.Keshiki.Iga3.Honoo)
		expect(Keshiki.honooOf("Test")).toBe(nil)
		expect(Keshiki.honooOf(nil)).toBe(nil)
		local owari = Config.Keshiki.Iga3.Owari
		-- 芯は、空の色（霧・雲）のどの成分よりも暗くなく、いちばん暗い成分（青）がはっきり高い（白っぽい）
		for _, sora in { owari.Kiri.Color, owari.Kumo.Color } do
			for index = 1, 3 do
				expect(honoo.Shin[index] >= sora[index]).toBe(true)
			end
			expect(honoo.Shin[3] - sora[3] >= 60).toBe(true)
		end
		local iro = { honoo.Shin, honoo.Naka, honoo.Saki, honoo.Hinoko, honoo.Terikaeshi.Color }
		for _, rgb in honoo.Kata do
			table.insert(iro, rgb)
		end
		for _, rgb in iro do
			expect(#rgb).toBe(3)
			for _, value in rgb do
				expect(value >= 0 and value <= 255).toBe(true)
			end
		end
		-- 炎の形の光る部品の色は 4 つ（舌 4 つ。ShiroHonoo の並びと同じ数）
		expect(#honoo.Kata).toBe(4)
		-- 照り返しは橙（赤 > 緑 > 青）で、届く距離は炎の大きさで伸び、Roblox の上限 60 まで
		local t = honoo.Terikaeshi
		expect(t.Color[1] > t.Color[2] and t.Color[2] > t.Color[3]).toBe(true)
		expect(t.Brightness > 0).toBe(true)
		expect(Keshiki.terikaeshiOf(honoo, 0)).toBe(t.Range)
		expect(Keshiki.terikaeshiOf(honoo, 1)).toBe(t.Range + t.RangeOkisa)
		expect(Keshiki.terikaeshiOf(honoo, 2) > Keshiki.terikaeshiOf(honoo, 1)).toBe(true)
		expect(Keshiki.terikaeshiOf(honoo, 100)).toBe(60)
		expect(Keshiki.terikaeshiOf(honoo, -5)).toBe(t.Range)
	end
)

test(
	"体がいる所の行は、出撃した区画の範囲の中ならその区画、外ならロビー（#338）",
	function()
		expect(Keshiki.LOBBY).toBe("Lobby")
		expect(Keshiki.of(Keshiki.LOBBY)).toBe(Config.Keshiki.Lobby)
		-- 出撃した区画の中
		expect(Keshiki.irubekiOf("Iga1", true)).toBe("Iga1")
		expect(Keshiki.irubekiOf("Iga2Shin", true)).toBe("Iga2Shin")
		expect(Keshiki.irubekiOf("Iga3", true)).toBe("Iga3")
		-- 景色の無い区画（試験用ステージ）の中には、何も当てない（ロビーの光を戦場へ持ち込まない）
		expect(Keshiki.irubekiOf("Test", true)).toBe(nil)
		expect(Keshiki.irubekiOf(nil, true)).toBe(nil)
		expect(Keshiki.irubekiOf(3, true)).toBe(nil)
		-- 範囲の外: ロビーで待つ人（誰かが出撃している）・誰も出撃していない間・ロビーへ戻った後
		expect(Keshiki.irubekiOf("Iga1", false)).toBe("Lobby")
		expect(Keshiki.irubekiOf("Test", false)).toBe("Lobby")
		expect(Keshiki.irubekiOf(nil, false)).toBe("Lobby")
		expect(Keshiki.irubekiOf(3, false)).toBe("Lobby")
		-- ロビーの行の名前は、出撃する区画の名前と重ならない（区画の名前を書く Attribute にロビーは書かない）
		for _, stage in Stages.definitions do
			expect(stage.kukaku ~= Keshiki.LOBBY).toBe(true)
		end
	end
)

test(
	"行の切り替え: ロビーと戦場は乗り換え（進みを始めに戻す）、景色の無い所へは元の景色へ戻してから外す（#338）",
	function()
		-- 同じ行のまま
		local a, omomi, norikae = Keshiki.kirikaeOf("Lobby", "Lobby", 0.4)
		expect(a).toBe("Lobby")
		expect(omomi).toBe(1)
		expect(norikae).toBe(false)
		a, omomi, norikae = Keshiki.kirikaeOf(nil, nil, 0)
		expect(a).toBe(nil)
		expect(omomi).toBe(0)
		expect(norikae).toBe(false)
		-- 何も当てていない所から（起動した直後のロビー）
		a, omomi, norikae = Keshiki.kirikaeOf(nil, "Lobby", 0)
		expect(a).toBe("Lobby")
		expect(omomi).toBe(1)
		expect(norikae).toBe(false)
		-- ロビー → 出撃した区画、区画 → ロビー。重みの途中でも、すぐ乗り換える
		for _, w in { 0, 0.3, 1 } do
			a, omomi, norikae = Keshiki.kirikaeOf("Lobby", "Iga1", w)
			expect(a).toBe("Iga1")
			expect(omomi).toBe(1)
			expect(norikae).toBe(true)
			a, omomi, norikae = Keshiki.kirikaeOf("Iga3", "Lobby", w)
			expect(a).toBe("Lobby")
			expect(omomi).toBe(1)
			expect(norikae).toBe(true)
		end
		-- 景色の無い所（試験用ステージ）へ: 重みが 0 になるまで今の行を下げ、なったら外す
		a, omomi, norikae = Keshiki.kirikaeOf("Lobby", nil, 0.6)
		expect(a).toBe("Lobby")
		expect(omomi).toBe(0)
		expect(norikae).toBe(false)
		a, omomi, norikae = Keshiki.kirikaeOf("Lobby", nil, 0)
		expect(a).toBe(nil)
		expect(omomi).toBe(0)
		expect(norikae).toBe(false)
	end
)

-- KeshikiController の毎フレームの流れを、行の名前・重み・勝ちの進みだけで写した物（切り替えの決まりは Keshiki.luau）
local function nagasu(
	jotai: { ima: string?, omomi: number, katta: boolean },
	kukaku: string?,
	hannai: boolean,
	byo: number
): { string }
	local kiroku: { string } = {}
	local dt = 0.1
	for _ = 1, math.round(byo / dt) do
		local iru = Keshiki.irubekiOf(kukaku, hannai)
		local tsugi, mokuhyo, norikae = Keshiki.kirikaeOf(jotai.ima, iru, jotai.omomi)
		if tsugi ~= jotai.ima then
			if norikae then
				jotai.omomi = 0
			end
			jotai.ima = tsugi
			-- 進みの状態を始めに戻す
			jotai.katta = false
			table.insert(kiroku, tsugi or "-")
		end
		local def = Keshiki.of(jotai.ima)
		if def then
			jotai.omomi = Keshiki.yoseru(jotai.omomi, mokuhyo, dt, def.Kirikae)
		end
	end
	return kiroku
end

test(
	"出撃 → 勝ち → ロビーへ戻る → 次の出撃で、区画の光とロビーの光が切り替わり、勝ちの進みを持ち越さない（#338）",
	function()
		local jotai = { ima = nil :: string?, omomi = 0, katta = false }
		-- 起動した直後: ロビーの光が Kirikae 秒で当たる。当たりきるまで暗転に待ってもらう
		expect(nagasu(jotai, nil, false, 0.5)).toEqual({ "Lobby" })
		expect(jotai.omomi < 1).toBe(true)
		expect(Keshiki.matsuKa(jotai.ima, "Lobby", jotai.omomi)).toBe(true)
		nagasu(jotai, nil, false, 2)
		expect(jotai.omomi).toBe(1)
		expect(Keshiki.matsuKa(jotai.ima, "Lobby", jotai.omomi)).toBe(false)
		-- 仲間が出撃しても、ロビーで待つ人（範囲の外）はロビーのまま
		expect(nagasu(jotai, "Iga1", false, 1)).toEqual({})
		expect(jotai.ima).toBe("Lobby")
		-- 自分が戦場へ出る: 伊賀1 の行へ乗り換え、重み 0 から当て直す。その間、暗転に待ってもらう
		expect(Keshiki.matsuKa(jotai.ima, "Iga1", jotai.omomi)).toBe(true)
		expect(nagasu(jotai, "Iga1", true, 0.3)).toEqual({ "Iga1" })
		expect(jotai.omomi > 0 and jotai.omomi < 1).toBe(true)
		expect(Keshiki.matsuKa(jotai.ima, "Iga1", jotai.omomi)).toBe(true)
		nagasu(jotai, "Iga1", true, 2)
		expect(jotai.omomi).toBe(1)
		expect(Keshiki.matsuKa(jotai.ima, "Iga1", jotai.omomi)).toBe(false)
		-- 勝って朝日へ進んだ後、ロビーへ戻る: ロビーの行へ乗り換え、勝ちの進みは始めに戻る
		jotai.katta = true
		expect(nagasu(jotai, nil, false, 2)).toEqual({ "Lobby" })
		expect(jotai.katta).toBe(false)
		expect(jotai.omomi).toBe(1)
		-- 次の出撃（伊賀3）。前の戦闘の進みは残っていない
		expect(nagasu(jotai, "Iga3", true, 2)).toEqual({ "Iga3" })
		expect(jotai.katta).toBe(false)
		-- 景色の無い区画（試験用ステージ）へ出ると、ロビーの光を下げきってから外す。戻るとロビーの光
		nagasu(jotai, nil, false, 2)
		expect(nagasu(jotai, "Test", true, 0.5)).toEqual({})
		expect(jotai.ima).toBe("Lobby")
		expect(jotai.omomi < 1).toBe(true)
		expect(Keshiki.matsuKa(jotai.ima, nil, jotai.omomi)).toBe(false)
		expect(nagasu(jotai, "Test", true, 2)).toEqual({ "-" })
		expect(jotai.ima).toBe(nil)
		expect(nagasu(jotai, nil, false, 2)).toEqual({ "Lobby" })
		expect(jotai.omomi).toBe(1)
	end
)

test(
	"ロビーは秋の昼下がり。時間でも勝ちでも進まず、霧は伊賀1 より薄く、漂う粒は出さない（#338）",
	function()
		local def = Config.Keshiki.Lobby
		-- 始めと終わりは同じ姿（進みが何でも同じ画）
		expect(def.Owari).toBe(def.Hajime)
		expect(def.JikanSusumi).toBe(0)
		expect(Keshiki.danDeSusumu(def)).toBe(false)
		expect(Keshiki.honooOf("Lobby")).toBe(nil)
		for _, susumi in { 0, 0.5, 1 } do
			expect(Keshiki.mazeru(def.Hajime, def.Owari, susumi)).toEqual(Keshiki.mazeru(def.Hajime, def.Hajime, 0))
		end
		local sugata = def.Hajime
		-- 昼下がり（正午を過ぎ、夕暮れの前）。日は少し傾く
		expect(sugata.ClockTime >= 14 and sugata.ClockTime <= 16).toBe(true)
		-- 暖かい色の日差しと霞（赤 ≥ 緑 ≥ 青）
		for _, rgb in { sugata.Iro.TintColor, sugata.Kiri.Color, sugata.OutdoorAmbient } do
			expect(rgb[1] >= rgb[2] and rgb[2] >= rgb[3]).toBe(true)
		end
		for _, rgb in
			{
				sugata.Ambient,
				sugata.OutdoorAmbient,
				sugata.Kiri.Color,
				sugata.Kiri.Decay,
				sugata.Iro.TintColor,
				sugata.Kumo.Color,
			}
		do
			expect(#rgb).toBe(3)
			for _, value in rgb do
				expect(value >= 0 and value <= 255).toBe(true)
			end
		end
		-- 薄い霞（伊賀1 より濃くしない）。光の効果は区画の行と同じ種類だけで、漂う粒は無い（スマホで重くしない）
		expect(sugata.Kiri.Density <= Config.Keshiki.Iga1.Owari.Kiri.Density).toBe(true)
		expect(#def.Tadayoi).toBe(0)
		expect(sugata.Bloom.Threshold >= 1).toBe(true)
		expect(def.Kirikae > 0).toBe(true)
	end
)

-- 天気（#404）が景色の姿に掛ける変え方
local AME_KAE = Config.Tenki.Kae.Ame
local KUMORI_KAE = Config.Tenki.Kae.Kumori

test(
	"天気の変え方は、行の欄 Tenki があればその値、無ければ共通の値。晴れ・名前でない値・変え方の無い天気は nil（#404）",
	function()
		expect(Keshiki.tenkiKaeOf(nil, "Ame")).toBe(AME_KAE)
		expect(Keshiki.tenkiKaeOf(nil, "Kumori")).toBe(KUMORI_KAE)
		expect(Keshiki.tenkiKaeOf(DEF, "Ame")).toBe(AME_KAE)
		for _, nashi in { "Hare", "Yuki", 1, false } do
			expect(Keshiki.tenkiKaeOf(nil, nashi)).toBe(nil)
			expect(Keshiki.tenkiKaeOf(DEF, nashi)).toBe(nil)
		end
		expect(Keshiki.tenkiKaeOf(DEF, nil)).toBe(nil)
		-- 行に欄を書くと、その天気だけ行の値（ほかの天気は共通の値のまま）
		local gyo = table.clone(DEF)
		local kae = table.clone(AME_KAE)
		kae.Akarusa = 0.2
		gyo.Tenki = { Ame = kae }
		expect(Keshiki.tenkiKaeOf(gyo, "Ame")).toBe(kae)
		expect(Keshiki.tenkiKaeOf(gyo, "Kumori")).toBe(KUMORI_KAE)
		expect(Keshiki.tenkiKaeOf(gyo, "Hare")).toBe(nil)
	end
)

test(
	"今の景色の行に天気の欄は無い（伊賀1〜3 とロビーの晴れの姿は変えていない）。欄を書くなら天気の名前で、晴れは書かない（#404）",
	function()
		for name, def in Config.Keshiki do
			for tenki in def.Tenki or {} do
				expect(tenki == "Kumori" or tenki == "Ame").toBe(true)
			end
			if name == "Lobby" or name == "Iga1" or name == "Iga2Shin" or name == "Iga3" then
				expect(def.Tenki).toBe(nil)
			end
		end
	end
)

test(
	"晴れの間は姿を変えない（入力の表をそのまま返す）。晴れへ寄せきった後も同じ（#404）",
	function()
		for _, def in { DEF, Config.Keshiki.Iga2Shin, Config.Keshiki.Iga3, Config.Keshiki.Lobby } do
			for _, s in { def.Hajime, def.Owari } do
				expect(Keshiki.tenkiSugataOf(s, def, "Hare", "Hare", 1)).toBe(s)
				expect(Keshiki.tenkiSugataOf(s, def, "Hare", "Hare", 0)).toBe(s)
				expect(Keshiki.tenkiSugataOf(s, nil, "Hare", "Hare", 0.5)).toBe(s)
				expect(Keshiki.tenkiSugataOf(s, def, "Ame", "Hare", 1)).toBe(s)
				expect(Keshiki.tenkiSugataOf(s, def, nil, nil, 1)).toBe(s)
			end
		end
		expect(Keshiki.tenkiKikuKa(nil, "Hare", "Hare", 0)).toBe(false)
		expect(Keshiki.tenkiKikuKa(nil, "Hare", "Hare", 1)).toBe(false)
		expect(Keshiki.tenkiKikuKa(nil, "Ame", "Hare", 1)).toBe(false)
		expect(Keshiki.tenkiKikuKa(nil, "Ame", "Hare", 0.99)).toBe(true)
		expect(Keshiki.tenkiKikuKa(nil, "Hare", "Ame", 0)).toBe(true)
		expect(Keshiki.tenkiKikuKa(nil, "Ame", "Ame", 1)).toBe(true)
		expect(Keshiki.tenkiKikuKa(DEF, "Hare", "Kumori", 0.3)).toBe(true)
	end
)

test(
	"雨は、前の天気の姿（重み 0）から雨の姿（重み 1）へ混ぜる。日の向きは変えず、暗く・霧は濃く・雲は厚くなる（#404）",
	function()
		for _, def in { DEF, Config.Keshiki.Iga2Shin, Config.Keshiki.Iga3 } do
			for _, s in { def.Hajime, def.Owari } do
				local hajime = Keshiki.tenkiSugataOf(s, def, "Hare", "Ame", 0)
				local owari = Keshiki.tenkiSugataOf(s, def, "Hare", "Ame", 1)
				local nakaba = Keshiki.tenkiSugataOf(s, def, "Hare", "Ame", 0.5)
				expect(hajime).toEqual(s)
				expect(owari).toEqual(Keshiki.tenkiKakeru(s, AME_KAE))
				for _, sugata in { hajime, nakaba, owari } do
					expect(sugata.ClockTime).toBe(s.ClockTime)
					expect(sugata.GeographicLatitude).toBe(s.GeographicLatitude)
				end
				expect(owari.Brightness < s.Brightness).toBe(true)
				expect(nakaba.Brightness).toBeNear((s.Brightness + owari.Brightness) / 2, 1e-9)
				expect(owari.Kiri.Density >= s.Kiri.Density and owari.Kiri.Density <= 1).toBe(true)
				expect(owari.Kumo.Cover >= s.Kumo.Cover and owari.Kumo.Cover >= AME_KAE.KumoCover).toBe(true)
				expect(owari.SunRays.Intensity <= s.SunRays.Intensity).toBe(true)
				expect(owari.Iro.Saturation < s.Iro.Saturation).toBe(true)
				for _, rgb in
					{ owari.Ambient, owari.OutdoorAmbient, owari.Kiri.Color, owari.Iro.TintColor, owari.Kumo.Color }
				do
					expect(#rgb).toBe(3)
					for _, value in rgb do
						expect(value >= 0 and value <= 255).toBe(true)
					end
				end
				-- 雨から晴れへは逆向きに戻る
				expect(Keshiki.tenkiSugataOf(s, def, "Ame", "Hare", 0)).toEqual(owari)
				-- 曇りは雨ほど暗くしない
				local kumori = Keshiki.tenkiSugataOf(s, def, "Hare", "Kumori", 1)
				expect(kumori.Brightness < s.Brightness and kumori.Brightness > owari.Brightness).toBe(true)
				-- 曇りから雨へは、曇りの姿から雨の姿へ
				expect(Keshiki.tenkiSugataOf(s, def, "Kumori", "Ame", 0)).toEqual(kumori)
				expect(Keshiki.tenkiSugataOf(s, def, "Kumori", "Ame", 1)).toEqual(owari)
			end
		end
	end
)

test(
	"天気を当てるのは、出撃した区画の行と、行の無い区画の範囲の中だけ。ロビーの行と範囲の外には当てない（#404）",
	function()
		expect(Keshiki.tenkiAteruKa("Iga1", true)).toBe(true)
		expect(Keshiki.tenkiAteruKa("Iga3", false)).toBe(true)
		expect(Keshiki.tenkiAteruKa(Keshiki.LOBBY, true)).toBe(false)
		expect(Keshiki.tenkiAteruKa(Keshiki.LOBBY, false)).toBe(false)
		expect(Keshiki.tenkiAteruKa(nil, true)).toBe(true)
		expect(Keshiki.tenkiAteruKa(nil, false)).toBe(false)
	end
)

test("共通の変え方の値は、色が RGB、寄せる割合が 0〜1、倍率が 0 以上（#404）", function()
	for _, kae in Config.Tenki.Kae do
		for _, rgb in { kae.KiriIro, kae.Tint, kae.KumoIro } do
			expect(#rgb).toBe(3)
			for _, value in rgb do
				expect(value >= 0 and value <= 255).toBe(true)
			end
		end
		for _, wari in { kae.KiriMaze, kae.TintMaze, kae.KumoMaze, kae.KumoCover, kae.KumoDensity } do
			expect(wari >= 0 and wari <= 1).toBe(true)
		end
		for _, bai in { kae.Akarusa, kae.Ambient, kae.Kankyo, kae.KiriGlare, kae.Bloom, kae.SunRays } do
			expect(bai >= 0 and bai <= 1).toBe(true)
		end
		expect(kae.KiriDensity >= 0).toBe(true)
		expect(kae.KiriHaze >= 0).toBe(true)
		expect(kae.Saido <= 0).toBe(true)
	end
end)

----------------------------------------------------------------------------------------------------------------------
-- 伊賀4「雑賀の山の決戦」の行（#401）。画面で合わせる値そのものは照らさず、行が守る決まりだけを照らす

local IGA4 = Config.Keshiki.Iga4

-- 霞み方が「濃さ × 距離」で決まると見た時の、濃さの上限。プレースの元の霧（濃さ 0.3）で 500 先は青くかすんで見え、
-- 730〜1000 先は空に溶けた（#400 の 2026-12-08 の画）。kyori 先が「0.3 の 500 先」より霞まない濃さ
local function kiriJogen(kyori: number): number
	return 0.3 * 500 / kyori
end

local function wa(rgb: { number }): number
	return rgb[1] + rgb[2] + rgb[3]
end

-- 伊賀4 の行に、天気 tenki を掛けきった姿（進み susumi）
local function iga4Sugata(susumi: number, tenki: string?): Keshiki.Sugata
	local s = Keshiki.mazeru(IGA4.Hajime, IGA4.Owari, susumi)
	return if tenki then Keshiki.tenkiSugataOf(s, IGA4, "Hare", tenki, 1) else s
end

test(
	"伊賀4 は段で進む。表の ID は今の段にあり、段の順に減らず、戦いの間は半分までで、勝つと終わりの姿まで進む（#401）",
	function()
		local stage = Stages.get("Iga4")
		local teigi = Dankai.get("Iga4")
		assert(stage and teigi, "伊賀4 のステージと段の表が無い")
		expect(Keshiki.of(stage.kukaku)).toBe(IGA4)
		expect(Keshiki.danDeSusumu(IGA4)).toBe(true)
		expect(IGA4.JikanSusumi).toBe(0)
		local hyo = IGA4.DanSusumi
		assert(hyo, "伊賀4 の景色に段ごとの進みが無い")
		-- 表の ID はどれも今の段。段が後から増えても落ちないよう、全部の段に行があることは求めない（表に無い段は前の段の
		-- 値のまま。Keshiki.danSusumiOf）
		local ids: { [string]: boolean } = {}
		for _, dan in teigi.dan do
			ids[dan.id] = true
		end
		for id in hyo do
			expect(ids[id]).toBe(true)
		end
		expect(hyo[teigi.dan[1].id]).toBe(0)
		local mae = 0
		for _, dan in teigi.dan do
			local ima = Keshiki.danSusumiOf(IGA4, dan.id, mae)
			expect(ima >= mae).toBe(true)
			-- 戦いの間は曇りを保つ（勝った時に雲が大きく切れるぶんを残す）
			expect(ima <= 0.5).toBe(true)
			mae = ima
		end
		-- 段の進みがそのまま景色の進みで、時間では進まない。勝つと KattaByo 秒で終わりの姿へ
		local zentai = Config.Stage.TimeLimit
		expect(Keshiki.susumiMotoOf(IGA4, { nokori = 0, zentai = zentai, dan = mae })).toBe(mae)
		expect(Keshiki.susumiMotoOf(IGA4, { dan = mae, kattaKara = IGA4.KattaByo })).toBeNear(1, 1e-9)
		expect(Keshiki.susumiByoOf(IGA4) >= 10).toBe(true)
	end
)

test(
	"伊賀4 の霧は伊賀3 の昼より薄く、雨と曇りを掛けても、本陣から 730 先の本山の肩が空に溶けない濃さ（#401。#400 の画が基準）",
	function()
		for _, susumi in { 0, 0.2, 0.5, 1 } do
			local hare = iga4Sugata(susumi)
			-- 伊賀3 の昼より薄い（伊賀3 は 800 × 1000、伊賀4 は 1000 × 1200 で、見上げる山が遠い）
			expect(hare.Kiri.Density < Config.Keshiki.Iga3.Hajime.Kiri.Density).toBe(true)
			expect(hare.Kiri.Haze > 0).toBe(true)
			for _, tenki in { "Ame", "Kumori" } do
				local s = iga4Sugata(susumi, tenki)
				expect(s.Kiri.Density >= hare.Kiri.Density).toBe(true)
				expect(s.Kiri.Density <= kiriJogen(730) + 1e-9).toBe(true)
			end
		end
		-- 共通の変え方（行に欄が無い時の値）をそのまま掛けると、この上限を越える（だから行に書く）
		local kyotsu = Keshiki.tenkiKakeru(IGA4.Hajime, Config.Tenki.Kae.Ame)
		expect(kyotsu.Kiri.Density > kiriJogen(730)).toBe(true)
		-- Offset は途中で変えない（天気の変え方も Offset を変えないので、山の輪郭の残り方が段と天気で跳ばない）
		expect(IGA4.Hajime.Kiri.Offset).toBe(IGA4.Owari.Kiri.Offset)
	end
)

test(
	"伊賀4 は朝の重い曇りに始まり、勝つと雲が切れて西日が差す。戦いの間は橙にしない。日の向きの決まりは伊賀3 と同じ（#401）",
	function()
		local hajime, owari = IGA4.Hajime, IGA4.Owari
		-- 朝（日は東の低い所）から、勝った後は雨上がりの西日（Studio で空が橙に変わる 17.6 時を過ぎ、月明かりに替わる 18 の
		-- 前。#401 の PM判断 2026-12-09 17:10）
		expect(hajime.ClockTime >= 7 and hajime.ClockTime <= 11).toBe(true)
		expect(owari.ClockTime > 17.6 and owari.ClockTime < 18).toBe(true)
		-- 戦いの間（段の進みのいちばん先まで）は、空が橙に変わる前の昼
		local saigo = 0
		for _, susumi in IGA4.DanSusumi or {} do
			saigo = math.max(saigo, susumi)
		end
		local senchu = Keshiki.mazeru(hajime, owari, saigo).ClockTime
		expect(senchu >= 11 and senchu < 17).toBe(true)
		-- 緯度は途中で変えず、伊賀3 と同じ側（北半球の高め。日は南の本陣の側を低く回る）
		expect(hajime.GeographicLatitude).toBe(owari.GeographicLatitude)
		expect(hajime.GeographicLatitude > 23.5).toBe(true)
		-- 始めは厚い雲と弱い日（伊賀3 の昼より暗い）、光の筋は無い。終わりは雲が切れて明るく、光の筋が出る
		expect(hajime.Kumo.Cover >= 0.8).toBe(true)
		expect(hajime.Brightness < Config.Keshiki.Iga3.Hajime.Brightness).toBe(true)
		expect(hajime.SunRays.Intensity).toBe(0)
		expect(owari.Kumo.Cover <= hajime.Kumo.Cover - 0.2).toBe(true)
		expect(owari.Brightness > hajime.Brightness).toBe(true)
		expect(owari.SunRays.Intensity > 0).toBe(true)
		expect(owari.Kiri.Glare > hajime.Kiri.Glare).toBe(true)
		-- 色調は伊賀3 と変える: 始めは彩度を落とした冷たい色（赤 < 青）、伊賀3 は暖かい色（赤 > 青）
		expect(hajime.Iro.Saturation < 0).toBe(true)
		expect(hajime.Iro.TintColor[1] < hajime.Iro.TintColor[3]).toBe(true)
		local iga3 = Config.Keshiki.Iga3.Hajime.Iro
		expect(iga3.Saturation > 0 and iga3.TintColor[1] > iga3.TintColor[3]).toBe(true)
		for _, sugata in { hajime, owari } do
			for _, rgb in
				{
					sugata.Ambient,
					sugata.OutdoorAmbient,
					sugata.Kiri.Color,
					sugata.Kiri.Decay,
					sugata.Iro.TintColor,
					sugata.Kumo.Color,
				}
			do
				expect(#rgb).toBe(3)
				for _, value in rgb do
					expect(value >= 0 and value <= 255).toBe(true)
				end
			end
			expect(sugata.Kumo.Cover >= 0 and sugata.Kumo.Cover <= 1).toBe(true)
			expect(sugata.Kumo.Density >= 0 and sugata.Kumo.Density <= 1).toBe(true)
		end
	end
)

test(
	"伊賀4 の天気の欄は雨と曇り。雨は暗く・霧は青く濃く、曇りは雨ほど暗くしない。どの姿でも外の環境光は夜の伊賀2 より落とさない（#401）",
	function()
		local ran = IGA4.Tenki
		assert(ran, "伊賀4 の景色に天気の欄が無い")
		expect(Keshiki.tenkiKaeOf(IGA4, "Ame")).toBe(ran.Ame)
		expect(Keshiki.tenkiKaeOf(IGA4, "Kumori")).toBe(ran.Kumori)
		expect(Keshiki.tenkiKaeOf(IGA4, "Hare")).toBe(nil)
		-- 値の形は共通の変え方と同じ決まり
		for _, kae in ran do
			for _, rgb in { kae.KiriIro, kae.Tint, kae.KumoIro } do
				expect(#rgb).toBe(3)
				for _, value in rgb do
					expect(value >= 0 and value <= 255).toBe(true)
				end
			end
			for _, wari in { kae.KiriMaze, kae.TintMaze, kae.KumoMaze, kae.KumoCover, kae.KumoDensity } do
				expect(wari >= 0 and wari <= 1).toBe(true)
			end
			for _, bai in { kae.Akarusa, kae.Ambient, kae.Kankyo, kae.KiriGlare, kae.Bloom, kae.SunRays } do
				expect(bai >= 0 and bai <= 1).toBe(true)
			end
			expect(kae.KiriDensity >= 0).toBe(true)
			expect(kae.KiriHaze >= 0).toBe(true)
			expect(kae.Saido <= 0).toBe(true)
		end
		local yoru = wa(Config.Keshiki.Iga2Shin.Hajime.OutdoorAmbient)
		for _, susumi in { 0, 0.2, 0.5, 1 } do
			local hare = iga4Sugata(susumi)
			local ame = iga4Sugata(susumi, "Ame")
			local kumori = iga4Sugata(susumi, "Kumori")
			-- 日の向きは天気で変わらない
			expect(ame.ClockTime).toBe(hare.ClockTime)
			expect(ame.GeographicLatitude).toBe(hare.GeographicLatitude)
			expect(ame.Brightness < kumori.Brightness and kumori.Brightness < hare.Brightness).toBe(true)
			-- 雨の霧は青い側へ（青 > 赤）
			expect(ame.Kiri.Color[3] > ame.Kiri.Color[1]).toBe(true)
			expect(ame.Iro.Saturation < hare.Iro.Saturation).toBe(true)
			-- 敵・予兆・名札が読める明るさ
			for _, s in { hare, ame, kumori } do
				expect(wa(s.OutdoorAmbient) >= yoru).toBe(true)
				expect(s.Brightness > 0).toBe(true)
			end
		end
	end
)

test(
	"伊賀4 は、雨のまま勝っても雲が切れて見える（天気の雲の下限が始めの雲より低く、終わりの姿に光の筋が残る。#401）",
	function()
		for _, tenki in { "Ame", "Kumori" } do
			local kae = Keshiki.tenkiKaeOf(IGA4, tenki)
			assert(kae, "伊賀4 の天気の欄が無い")
			-- 戦いの間（始めの姿）は、行の厚い雲がそのまま残る
			expect(kae.KumoCover <= IGA4.Hajime.Kumo.Cover).toBe(true)
			local hajime = iga4Sugata(0, tenki)
			local owari = iga4Sugata(1, tenki)
			expect(hajime.Kumo.Cover).toBe(IGA4.Hajime.Kumo.Cover)
			expect(owari.Kumo.Cover <= hajime.Kumo.Cover - 0.15).toBe(true)
			expect(owari.Brightness > hajime.Brightness).toBe(true)
			expect(owari.SunRays.Intensity > 0).toBe(true)
			expect(wa(owari.Kumo.Color) > wa(hajime.Kumo.Color)).toBe(true)
		end
	end
)

test(
	"伊賀4 の漂う粒は伊賀3 より少ない（スマホの重さは伊賀3 並み。#401）。炎の基準と予兆の倍率は持たない",
	function()
		local function saidai(def: Keshiki.Def): number
			local goukei = 0
			for _, item in def.Tadayoi do
				goukei += math.max(Keshiki.tadayoiRateOf(item, 0), Keshiki.tadayoiRateOf(item, 1))
			end
			return goukei
		end
		expect(#IGA4.Tadayoi <= #Config.Keshiki.Iga1.Tadayoi).toBe(true)
		expect(saidai(IGA4) <= saidai(Config.Keshiki.Iga3)).toBe(true)
		for _, item in IGA4.Tadayoi do
			expect(item.Jumyo[1] <= item.Jumyo[2]).toBe(true)
			expect(item.Hayasa[1] <= item.Hayasa[2]).toBe(true)
			-- 足元と戦いを隠さない薄さ
			expect(item.Toumei[1] >= 0.9).toBe(true)
		end
		expect(IGA4.Honoo).toBe(nil)
		expect(IGA4.Yocho).toBe(nil)
		expect(Keshiki.honooOf("Iga4")).toBe(nil)
	end
)

test(
	"確認用の進みの決め打ちは、数なら 0〜1 に収めたその値、数でなければ今の進みのまま（#401）",
	function()
		expect(Keshiki.SUSUMI_KOTEI_ATTRIBUTE).toBe("KeshikiSusumiKotei")
		expect(Keshiki.susumiKoteiOf(nil, 0.3)).toBe(0.3)
		expect(Keshiki.susumiKoteiOf(false, 0.3)).toBe(0.3)
		expect(Keshiki.susumiKoteiOf("1", 0.3)).toBe(0.3)
		expect(Keshiki.susumiKoteiOf(0 / 0, 0.3)).toBe(0.3)
		expect(Keshiki.susumiKoteiOf(0, 0.3)).toBe(0)
		expect(Keshiki.susumiKoteiOf(0.5, 0.3)).toBe(0.5)
		expect(Keshiki.susumiKoteiOf(1, 0.3)).toBe(1)
		expect(Keshiki.susumiKoteiOf(7, 0.3)).toBe(1)
		expect(Keshiki.susumiKoteiOf(-2, 0.3)).toBe(0)
	end
)
