--!strict
local Config = require("./Config")
local Heitansen = require("./Heitansen")
local HeitanSetsudan = require("./HeitanSetsudan")
local Jonin = require("./Jonin")
local Kosen = require("./Kosen")
local Kotaisen = require("./Kotaisen")
local Stats = require("./Stats")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local function near(a: number, b: number): boolean
	return math.abs(a - b) < 1e-9
end

-- 拠点は 40 × 40 の範囲で、x に並べる。道はまっすぐ
local SIZE = 40

type Teigi = { id: string, gun: any, honjin: boolean?, x: number, z: number?, neverIsolated: boolean? }

local function zuOf(teigi: { Teigi }, tsunagari: { any }): HeitanSetsudan.Zu
	local kyoten = {}
	local jotai = {}
	for _, item in teigi do
		table.insert(kyoten, { id = item.id, gun = item.gun, x = item.x, z = item.z or 0, sizeX = SIZE, sizeZ = SIZE })
		table.insert(
			jotai,
			{ id = item.id, gun = item.gun, honjin = item.honjin == true, neverIsolated = item.neverIsolated }
		)
	end
	local michi = {}
	local tsuna = {}
	for _, item in tsunagari do
		-- { "A", "B" } か、通れない軍や経由点や障害のある { a = "A", b = "B", blocked = ..., keiyuten = ..., shogai = ... }
		local a, b = item.a or item[1], item.b or item[2]
		table.insert(
			michi,
			{ kyotenA = a, kyotenB = b, keiyuten = item.keiyuten or {}, blocked = item.blocked, shogai = item.shogai }
		)
		table.insert(tsuna, { kyotenA = a, kyotenB = b, blocked = item.blocked })
	end
	return HeitanSetsudan.zuOf(kyoten, michi, Heitansen.compute(jotai, tsuna))
end

-- 味方の本陣 H(0) - 味方 M(200) - 敵 E1(400) - 敵 E2(600) - 敵の本陣 T(800)
local function retsu(): { Teigi }
	return {
		{ id = "H", gun = "Mikatagun", honjin = true, x = 0 },
		{ id = "M", gun = "Mikatagun", x = 200 },
		{ id = "E1", gun = "Tekigun", x = 400 },
		{ id = "E2", gun = "Tekigun", x = 600 },
		{ id = "T", gun = "Tekigun", honjin = true, x = 800 },
	}
end
local RETSU_MICHI = { { "H", "M" }, { "M", "E1" }, { "E1", "E2" }, { "E2", "T" } }

local function hantei(zu: HeitanSetsudan.Zu, gun: any, x: number, z: number?): HeitanSetsudan.Hantei
	return HeitanSetsudan.hanteiAt(zu, gun, x, z or 0)
end

test(
	"補給→交差拠点までは切断でなく、越えた先の道と奥の拠点は切断（固定の距離によらない）",
	function()
		local zu = zuOf(retsu(), RETSU_MICHI)
		local m = "Mikatagun"
		-- 補給の拠点と道
		expect(hantei(zu, m, 0).kubun).toBe("Hokyu")
		expect(hantei(zu, m, 100).kubun).toBe("Hokyu")
		expect(hantei(zu, m, 200).kubun).toBe("Hokyu")
		-- 交差拠点へ向かう道のどこでも通常（旧案の半径の外の道も）
		for x = 221, 379, 7 do
			local item = hantei(zu, m, x)
			expect(item.kubun).toBe("Zensen")
			expect(item.setsudan).toBe(false)
			expect(item.michi).toBe("M-E1")
		end
		-- 交差拠点の範囲の中は通常。縁までが範囲
		expect(hantei(zu, m, 400).kubun).toBe("Zensen")
		expect(hantei(zu, m, 400).kyoten).toBe("E1")
		expect(hantei(zu, m, 420).setsudan).toBe(false)
		-- 越えた直後から切断。道の途中で途切れない
		for x = 421, 579, 7 do
			local item = hantei(zu, m, x)
			expect(item.kubun).toBe("Oku")
			expect(item.setsudan).toBe(true)
		end
		-- 奥の拠点と、その先
		expect(hantei(zu, m, 600).kubun).toBe("Oku")
		expect(hantei(zu, m, 700).setsudan).toBe(true)
		expect(hantei(zu, m, 800).setsudan).toBe(true)
	end
)

test("敵も陣営を反転して対称に決まる", function()
	local zu = zuOf(retsu(), RETSU_MICHI)
	local t = "Tekigun"
	-- 敵の本陣から E1 までは補給
	expect(hantei(zu, t, 800).kubun).toBe("Hokyu")
	expect(hantei(zu, t, 500).kubun).toBe("Hokyu")
	expect(hantei(zu, t, 400).kubun).toBe("Hokyu")
	-- M が交差拠点で、そこまでの道も通常
	expect(hantei(zu, t, 300).kubun).toBe("Zensen")
	expect(hantei(zu, t, 200).kubun).toBe("Zensen")
	expect(hantei(zu, t, 200).setsudan).toBe(false)
	-- M を越えると切断
	expect(hantei(zu, t, 179).setsudan).toBe(true)
	expect(hantei(zu, t, 0).kubun).toBe("Oku")
	-- 2つの軍の間の道は、どちらから見ても通常
	expect(hantei(zu, "Mikatagun", 300).setsudan).toBe(false)
	expect(hantei(zu, t, 300).setsudan).toBe(false)
end)

test("占領で前線が動き、奪還で戻る", function()
	local kyoten = retsu()
	kyoten[3].gun = "Mikatagun"
	local zu = zuOf(kyoten, RETSU_MICHI)
	expect(HeitanSetsudan.kubunOf(zu, "Mikatagun", "E1")).toBe("Hokyu")
	expect(HeitanSetsudan.kubunOf(zu, "Mikatagun", "E2")).toBe("Zensen")
	expect(hantei(zu, "Mikatagun", 500).setsudan).toBe(false)
	expect(hantei(zu, "Mikatagun", 600).setsudan).toBe(false)
	expect(hantei(zu, "Mikatagun", 700).setsudan).toBe(true)
	-- 敵の側も動く。E1 が交差拠点で、M の道は切断
	expect(HeitanSetsudan.kubunOf(zu, "Tekigun", "E1")).toBe("Zensen")
	expect(hantei(zu, "Tekigun", 300).setsudan).toBe(true)
	-- 奪還
	kyoten[3].gun = "Tekigun"
	local back = zuOf(kyoten, RETSU_MICHI)
	expect(HeitanSetsudan.kubunOf(back, "Mikatagun", "E1")).toBe("Zensen")
	expect(hantei(back, "Mikatagun", 500).setsudan).toBe(true)
end)

test("自軍の孤立した拠点とそこへ着く道は切断で、0.8 は1度だけ", function()
	-- 敵の E1 を越えて M2 を取った形。M2 は孤立
	local kyoten: { Teigi } = {
		{ id = "H", gun = "Mikatagun", honjin = true, x = 0 },
		{ id = "M", gun = "Mikatagun", x = 200 },
		{ id = "E1", gun = "Tekigun", x = 400 },
		{ id = "M2", gun = "Mikatagun", x = 600 },
		{ id = "T", gun = "Tekigun", honjin = true, x = 800 },
	}
	local zu = zuOf(kyoten, {
		{ "H", "M" },
		{ "M", "E1" },
		{ "E1", "M2" },
		{ "M2", "T" },
	})
	local koritsu = hantei(zu, "Mikatagun", 600)
	expect(koritsu.kubun).toBe("Koritsu")
	expect(koritsu.setsudan).toBe(true)
	expect(hantei(zu, "Mikatagun", 500).kubun).toBe("Koritsu")
	expect(hantei(zu, "Mikatagun", 500).setsudan).toBe(true)
	expect(hantei(zu, "Mikatagun", 700).kubun).toBe("Koritsu")
	-- E1 は交差拠点のまま通常
	expect(hantei(zu, "Mikatagun", 400).setsudan).toBe(false)
	-- 状態は1つなので補正は4つで、それぞれ1度だけ
	expect(#HeitanSetsudan.modifiersOf(koritsu.setsudan)).toBe(4)
	-- 孤立した E1 の敵も、同じ道で切断。敵の M2 は T と隣り合う交差拠点
	expect(hantei(zu, "Tekigun", 400).kubun).toBe("Koritsu")
	expect(hantei(zu, "Tekigun", 500).setsudan).toBe(true)
	expect(hantei(zu, "Tekigun", 600).kubun).toBe("Zensen")
	-- 孤立した拠点の一覧は両軍の分
	local ids = {}
	for _, item in HeitanSetsudan.koritsuOf(zu) do
		table.insert(ids, item.id)
	end
	expect(ids).toEqual({ "E1", "M2" })
end)

test(
	"通れない道は補給を通さず、障害の位置が無ければ中点に仮置きして未確定と書く",
	function()
		local kyoten = retsu()
		local zu = zuOf(kyoten, {
			{ a = "H", b = "M", blocked = { Mikatagun = true } },
			{ "M", "E1" },
			{ "E1", "E2" },
			{ "E2", "T" },
		})
		-- 落石で M が孤立
		expect(hantei(zu, "Mikatagun", 200).kubun).toBe("Koritsu")
		local gawa = hantei(zu, "Mikatagun", 90)
		expect(gawa.setsudan).toBe(false)
		expect(gawa.michi).toBe("H-M")
		expect(string.find(gawa.riyu, "未確定", 1, true) ~= nil).toBe(true)
		local saki = hantei(zu, "Mikatagun", 110)
		expect(saki.setsudan).toBe(true)
		expect(saki.michi).toBe("H-M")
		expect(string.find(saki.riyu, "未確定", 1, true) ~= nil).toBe(true)
		-- 塞いだ軍には効かない。敵の側からは M が交差拠点で、そこへ着く道は通常のまま
		expect(hantei(zu, "Tekigun", 300).setsudan).toBe(false)
	end
)

test(
	"拠点の範囲の外で道が無ければ切断でない。表に無い拠点を指す道は使わない",
	function()
		local kyoten: { Teigi } = {
			{ id = "H", gun = "Mikatagun", honjin = true, x = 0 },
			{ id = "T", gun = "Tekigun", honjin = true, x = 800 },
		}
		local zu = zuOf(kyoten, { { "H", "Nai" } })
		local item = hantei(zu, "Mikatagun", 400)
		expect(item.kubun).toBe("Nashi")
		expect(item.setsudan).toBe(false)
		-- 相手の本陣の範囲は相手の拠点（つながりが無いので前線の先）
		expect(hantei(zu, "Mikatagun", 800).setsudan).toBe(true)
	end
)

test("オーラの帯は頭頂まで、粒は顔より下から出て、頭より上へ上がらない", function()
	local p = Config.HeitanSetsudan
	for _, ashi in { 2.5, 3 } do
		for _, atama in { 3.85, 4, 5, 5.5, 7, 9, 12 } do
			local kei = HeitanSetsudan.auraKeiOf(atama, ashi)
			-- 帯の上端は頭頂を越えない。下端は足の裏
			expect(kei.ueY <= atama - ashi).toBe(true)
			expect(kei.shitaY).toBe(-ashi)
			-- 粒の上の端は頭頂より下で、足の裏より上から出る
			local saijo = HeitanSetsudan.tsubuSaijoOf(kei)
			expect(saijo < kei.ueY).toBe(true)
			expect(kei.tsubuY > kei.shitaY).toBe(true)
			expect(near(saijo, kei.tsubuY + p.TsubuSize / 2)).toBe(true)
		end
	end
	-- 下向きからの傾きが 90 度に届くと上がるので、値はその手前
	expect(p.TsubuSpread < 90).toBe(true)
	local kei = HeitanSetsudan.auraKeiOf(5, 3)
	local yokomuki = table.clone(p)
	yokomuki.TsubuSpread = 120
	expect(HeitanSetsudan.tsubuSaijoOf(kei, yokomuki) > HeitanSetsudan.tsubuSaijoOf(kei)).toBe(true)
	-- 全高 5 の体で、顔（目の高さ 3.54〜4.07）は頭頂から KaoWariai の範囲に入り、粒はその下から出る
	expect(5 * (1 - p.KaoWariai) <= 3.54).toBe(true)
	expect(kei.tsubuY + 3 <= 3.54).toBe(true)
end)

test("経由点のある道は、道筋に沿って点を返し、向きはどちらでもよい", function()
	local kyoten: { Teigi } = {
		{ id = "A", gun = "Mikatagun", honjin = true, x = 0 },
		{ id = "B", gun = "Tekigun", honjin = true, x = 200, z = 200 },
	}
	local zu = zuOf(kyoten, { { a = "A", b = "B", keiyuten = { { x = 200, z = 0 } } } })
	local naka = HeitanSetsudan.michiTen(zu, "A", "B", 0.5) :: HeitanSetsudan.Point
	expect(near(naka.x, 200)).toBe(true)
	expect(near(naka.z, 0)).toBe(true)
	local ura = HeitanSetsudan.michiTen(zu, "B", "A", 0.25) :: HeitanSetsudan.Point
	expect(near(ura.x, 200)).toBe(true)
	expect(near(ura.z, 100)).toBe(true)
	expect(HeitanSetsudan.michiTen(zu, "A", "C", 0.5)).toBe(nil)
	-- 経由点の角の近くでも、最寄りの拠点でなく道で決まる
	expect(hantei(zu, "Mikatagun", 195, 5).michi).toBe("A-B")
end)

test(
	"全身の縁取りの枠は、自分・ほかのプレイヤー・将を先に、下忍はカメラに近い順に渡す",
	function()
		local JUNI = HeitanSetsudan.JUNI
		local koho: { HeitanSetsudan.HikariKoho } = {
			{ key = "genin1", juni = JUNI.Genin, kyori = 15, ima = false },
			{ key = "genin2", juni = JUNI.Genin, kyori = 30, ima = false },
			{ key = "sho", juni = JUNI.Sho, kyori = 100, ima = false },
			{ key = "nakama", juni = JUNI.Nakama, kyori = 80, ima = false },
			{ key = "jibun", juni = JUNI.Jibun, kyori = 12, ima = false },
		}
		local chosen = HeitanSetsudan.hikariSentaku(koho, 4)
		expect(chosen.jibun).toBe(true)
		expect(chosen.nakama).toBe(true)
		expect(chosen.sho).toBe(true)
		expect(chosen.genin1).toBe(true)
		expect(chosen.genin2).toBe(nil)
		-- 候補の表の順は変えない
		expect(koho[1].key).toBe("genin1")
		-- 枠が候補より多くても候補の分だけ
		local kazu = 0
		for _ in HeitanSetsudan.hikariSentaku(koho, 31) do
			kazu += 1
		end
		expect(kazu).toBe(5)
	end
)

test("体力以外の4項目だけを 0.8 倍にする（累積しない）", function()
	local base = Stats.baseOf("Jin") :: Stats.Values
	local modifiers = HeitanSetsudan.modifiersOf(true)
	expect(#modifiers).toBe(4)
	for _, modifier in modifiers do
		expect(modifier.stat == "MaxHealth").toBe(false)
		expect(modifier.multiply).toBe(0.8)
		expect(modifier.add).toBe(nil)
	end
	local stats = Stats.compute(base, modifiers)
	expect(stats.MaxHealth).toBe(base.MaxHealth)
	expect(near(stats.Attack, base.Attack * 0.8)).toBe(true)
	expect(near(stats.Defense, base.Defense * 0.8)).toBe(true)
	expect(near(stats.WalkSpeed, base.WalkSpeed * 0.8)).toBe(true)
	expect(near(stats.AttackSpeed, base.AttackSpeed * 0.8)).toBe(true)
	expect(#HeitanSetsudan.modifiersOf(false)).toBe(0)
end)

local function joninOf(id: string, gun: any): Jonin.Jonin
	local entry: Jonin.Entry = { id = id, gun = gun, butai = "B", shuryo = false, kyoten = "K" }
	return Jonin.new(entry, { x = 0, z = 0 })
end

test(
	"上忍は切り替えをくり返しても累積せず、体力の最大と今の体力は変わらない",
	function()
		local jonin = joninOf("ShikenJonin1", "Tekigun")
		local before = table.clone(jonin.stats :: any)
		Jonin.setHealth(jonin, 123)
		expect(Jonin.setHeitanSetsudan(jonin, true)).toBe(true)
		expect(Jonin.setHeitanSetsudan(jonin, true)).toBe(false)
		expect(near(jonin.stats.Attack, before.Attack * 0.8)).toBe(true)
		expect(near(jonin.stats.Defense, before.Defense * 0.8)).toBe(true)
		expect(near(jonin.stats.WalkSpeed, before.WalkSpeed * 0.8)).toBe(true)
		expect(near(jonin.stats.AttackSpeed, before.AttackSpeed * 0.8)).toBe(true)
		expect(jonin.stats.MaxHealth).toBe(before.MaxHealth)
		expect(jonin.health).toBe(123)
		for _ = 1, 5 do
			Jonin.setHeitanSetsudan(jonin, false)
			Jonin.setHeitanSetsudan(jonin, true)
		end
		expect(near(jonin.stats.Attack, before.Attack * 0.8)).toBe(true)
		Jonin.setHeitanSetsudan(jonin, false)
		for _, name in Stats.names do
			expect(near((jonin.stats :: any)[name], before[name])).toBe(true)
		end
		expect(jonin.health).toBe(123)
	end
)

test("下忍の個体の1撃に攻撃の倍率を1度だけ掛ける（兵数と士気は変えない）", function()
	local side: Kosen.Side = { heisu = 30, shiki = 50, strength = 1 }
	local cut: Kosen.Side = { heisu = 30, shiki = 50, strength = 1, setsudan = true }
	local opponent: Kosen.Side = { heisu = 30, shiki = 50 }
	expect(near(Kotaisen.damage(cut, opponent), Kotaisen.damage(side, opponent) * 0.8)).toBe(true)
	-- 受ける側の切断では与える1撃は変わらない（下忍の個体は防御を持たない）
	expect(near(Kotaisen.damage(side, cut), Kotaisen.damage(side, opponent))).toBe(true)
end)

test("下忍の個体の攻撃の間隔は攻撃の速さで割る", function()
	local p = Config.Zensen
	local now = 100
	expect(near(Kotaisen.saishoOf(now, nil, 1, nil, 0.8), now + (p.AttackInterval + p.AttackRandom) / 0.8)).toBe(true)
	expect(near(Kotaisen.saishoOf(now, now, 0, nil, 0.8), now + p.AttackInterval / 0.8)).toBe(true)
	-- 省くと今までどおり
	expect(near(Kotaisen.saishoOf(now, now, 0), now + p.AttackInterval)).toBe(true)
end)

test("交戦の押す力は 1撃 × 攻撃の頻度の倍率で、1度だけ掛かる", function()
	local side: Kosen.Side = { heisu = 30, shiki = 50, strength = 1 }
	local cut: Kosen.Side = { heisu = 30, shiki = 50, strength = 1, setsudan = true }
	local opponent: Kosen.Side = { heisu = 30, shiki = 50 }
	expect(HeitanSetsudan.pushOf(true)).toBe(Config.HeitanSetsudan.Attack * Config.HeitanSetsudan.AttackSpeed)
	expect(near(Kosen.push(cut, opponent), Kosen.push(side, opponent) * HeitanSetsudan.pushOf(true))).toBe(true)
	-- 兵数と端数の計算には入らない。損害が減るのは切断の側が与える分だけ
	local normal = Kosen.step(side, opponent, 1)
	local weak = Kosen.step(cut, opponent, 1)
	expect(near(weak.a.push, normal.a.push * HeitanSetsudan.pushOf(true))).toBe(true)
	expect(near(weak.b.push, normal.b.push)).toBe(true)
end)

test(
	"免除の軍は、孤立した拠点も切断の地点も、孤立していない時と同じに扱う（#202）",
	function()
		-- 敵の E1 を越えて M2 を取った形。M2（味方軍）と E1（敵軍）は孤立
		local zu = zuOf({
			{ id = "H", gun = "Mikatagun", honjin = true, x = 0 },
			{ id = "M", gun = "Mikatagun", x = 200 },
			{ id = "E1", gun = "Tekigun", x = 400 },
			{ id = "M2", gun = "Mikatagun", x = 600 },
			{ id = "T", gun = "Tekigun", honjin = true, x = 800 },
		}, { { "H", "M" }, { "M", "E1" }, { "E1", "M2" }, { "M2", "T" } })
		local teki = hantei(zu, "Tekigun", 400)
		local mikata = hantei(zu, "Mikatagun", 600)
		local menjo: HeitanSetsudan.Menjo = { Tekigun = true }
		-- 免除が無ければ今までどおり（表を渡さない・空の表・相手の軍だけの免除）
		for _, nashi in { false, {}, { Mikatagun = true } } :: { any } do
			local hyo = if nashi then nashi else nil
			expect(HeitanSetsudan.menjoKa(hyo, "Tekigun")).toBe(false)
			expect(HeitanSetsudan.setsudanKa(teki, "Tekigun", hyo)).toBe(true)
			expect(HeitanSetsudan.renketsuKa(false, "Tekigun", hyo)).toBe(false)
			expect(HeitanSetsudan.koritsuKa(true, "Tekigun", hyo)).toBe(true)
		end
		-- 免除の軍: 切断を掛けず、孤立した拠点も支配エリアを持ち、孤立として扱わない。地点の区分は変えない
		expect(teki.kubun).toBe("Koritsu")
		expect(HeitanSetsudan.menjoKa(menjo, "Tekigun")).toBe(true)
		expect(HeitanSetsudan.setsudanKa(teki, "Tekigun", menjo)).toBe(false)
		expect(HeitanSetsudan.renketsuKa(false, "Tekigun", menjo)).toBe(true)
		expect(HeitanSetsudan.koritsuKa(true, "Tekigun", menjo)).toBe(false)
		-- 相手の軍と、軍の無い拠点には効かない
		expect(HeitanSetsudan.setsudanKa(mikata, "Mikatagun", menjo)).toBe(true)
		expect(HeitanSetsudan.renketsuKa(false, "Mikatagun", menjo)).toBe(false)
		expect(HeitanSetsudan.koritsuKa(true, "Mikatagun", menjo)).toBe(true)
		expect(HeitanSetsudan.menjoKa(menjo, nil)).toBe(false)
		expect(HeitanSetsudan.renketsuKa(false, nil, menjo)).toBe(false)
		-- 元からつながっている拠点・切断でない地点・戦闘の外（判定なし）は、免除でも変わらない
		expect(HeitanSetsudan.renketsuKa(true, "Tekigun", menjo)).toBe(true)
		expect(HeitanSetsudan.koritsuKa(false, "Tekigun", menjo)).toBe(false)
		expect(HeitanSetsudan.setsudanKa(hantei(zu, "Mikatagun", 200), "Mikatagun", nil)).toBe(false)
		expect(HeitanSetsudan.setsudanKa(nil, "Tekigun", nil)).toBe(false)
	end
)
