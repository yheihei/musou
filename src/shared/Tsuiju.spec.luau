--!strict
local Characters = require("./Characters")
local Config = require("./Config")
local Dankai = require("./Dankai")
local Tsuiju = require("./Tsuiju")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local teigi = Dankai.get("Iga2Shin") :: Dankai.Teigi
local params = Config.Tsuiju

local function chikai(a: number, b: number)
	expect(math.abs(a - b) < 1e-6).toBe(true)
end

test(
	"伊賀2 の新しい配置の 4 人は、書いた順に並び、同じ拠点の 2 人は拠点での順番が分かれる（#159）",
	function()
		local hitobito = Tsuiju.narabu(teigi.tsuiju)
		local ids = {}
		for _, hito in hitobito do
			table.insert(ids, hito.id)
			expect(Characters.get(hito.id) ~= nil).toBe(true)
		end
		expect(ids).toEqual({ "KariRei", "KariYui", "KariAnne", "KariShion" })
		expect({ hitobito[1].ban, hitobito[2].ban, hitobito[3].ban, hitobito[4].ban }).toEqual({ 1, 2, 3, 4 })
		expect({ hitobito[1].tachiBan, hitobito[1].tachiKazu }).toEqual({ 1, 2 })
		expect({ hitobito[2].tachiBan, hitobito[2].tachiKazu }).toEqual({ 2, 2 })
		expect({ hitobito[3].tachiBan, hitobito[3].tachiKazu }).toEqual({ 1, 1 })
		expect({ hitobito[4].tachiBan, hitobito[4].tachiKazu }).toEqual({ 1, 1 })
	end
)

test("付いてくる人物の無いステージは空の並び", function()
	expect(Tsuiju.narabu(nil)).toEqual({})
	expect(Tsuiju.narabu((Dankai.get("Iga2") :: Dankai.Teigi).tsuiju)).toEqual({})
end)

test(
	"拠点に立つ位置は、1 人なら中心、2 人なら中心をはさんで TachiKankaku 離れる",
	function()
		local x, z = Tsuiju.tachiOf(100, 50, 1, 1)
		expect({ x, z }).toEqual({ 100, 50 })
		local x1, z1 = Tsuiju.tachiOf(100, 50, 1, 2)
		local x2, z2 = Tsuiju.tachiOf(100, 50, 2, 2)
		chikai(x2 - x1, params.TachiKankaku)
		chikai((x1 + x2) / 2, 100)
		expect({ z1, z2 }).toEqual({ 50, 50 })
	end
)

test("段が済んで付く人物は、その段でだけ付く", function()
	local rei = (teigi.tsuiju :: { Dankai.Tsuiju })[1]
	local anne = (teigi.tsuiju :: { Dankai.Tsuiju })[3]
	expect(Tsuiju.danDeTsuku(rei, "Shurai")).toBe(true)
	expect(Tsuiju.danDeTsuku(rei, "Dasshutsu")).toBe(false)
	expect(Tsuiju.danDeTsuku(anne, "Shurai")).toBe(false)
end)

test("拠点の制圧で付く人物は、その拠点の味方軍の制圧でだけ付く", function()
	local rei = (teigi.tsuiju :: { Dankai.Tsuiju })[1]
	local anne = (teigi.tsuiju :: { Dankai.Tsuiju })[3]
	local shion = (teigi.tsuiju :: { Dankai.Tsuiju })[4]
	expect(Tsuiju.seiatsuDeTsuku(anne, "Toride3", "Mikatagun")).toBe(true)
	expect(Tsuiju.seiatsuDeTsuku(anne, "Toride3", "Tekigun")).toBe(false)
	expect(Tsuiju.seiatsuDeTsuku(anne, "Toride4", "Mikatagun")).toBe(false)
	expect(Tsuiju.seiatsuDeTsuku(shion, "Toride4", "Mikatagun")).toBe(true)
	expect(Tsuiju.seiatsuDeTsuku(rei, "MikataKyoten", "Mikatagun")).toBe(false)
end)

test(
	"追う相手は生きているリーダー。いなければ生きている先頭、誰もいなければ待つ",
	function()
		expect(Tsuiju.aiteOf({
			{ leader = false, ikiteiru = true },
			{ leader = true, ikiteiru = true },
		})).toBe(2)
		-- リーダーが倒れている
		expect(Tsuiju.aiteOf({
			{ leader = true, ikiteiru = false },
			{ leader = false, ikiteiru = false },
			{ leader = false, ikiteiru = true },
		})).toBe(3)
		-- リーダーが抜けた（出撃メンバーの中にいない）
		expect(Tsuiju.aiteOf({
			{ leader = false, ikiteiru = true },
			{ leader = false, ikiteiru = true },
		})).toBe(1)
		expect(Tsuiju.aiteOf({ { leader = true, ikiteiru = false } })).toBe(nil)
		expect(Tsuiju.aiteOf({})).toBe(nil)
	end
)

test("並びは人物ごとに違い、どれも相手の後ろ", function()
	local seen: { [string]: boolean } = {}
	for ban = 1, #params.Narabi do
		local ushiro, yoko = Tsuiju.narabiOf(ban)
		expect(ushiro > 0).toBe(true)
		local key = `{ushiro}/{yoko}`
		expect(seen[key]).toBe(nil)
		seen[key] = true
	end
	-- 並びの数より後の番号は、同じ横の位置で Retsu だけ後ろ
	local ushiro1, yoko1 = Tsuiju.narabiOf(1)
	local ushiroN, yokoN = Tsuiju.narabiOf(#params.Narabi + 1)
	expect(yokoN).toBe(yoko1)
	chikai(ushiroN - ushiro1, params.Retsu)
end)

test("向かう位置は相手の向きの後ろで、右への距離は相手の右に出る", function()
	local ushiro, yoko = Tsuiju.narabiOf(1)
	-- -z を向いた相手（右は +x）
	local x, z = Tsuiju.sakiOf(10, 20, 0, -1, 1)
	chikai(x, 10 + yoko)
	chikai(z, 20 + ushiro)
	-- +x を向いた相手（右は +z）。向きの長さは問わない
	x, z = Tsuiju.sakiOf(10, 20, 5, 0, 1)
	chikai(x, 10 - ushiro)
	chikai(z, 20 + yoko)
	-- 向きが取れなければ -z を向いているとみなす
	x, z = Tsuiju.sakiOf(10, 20, 0, 0, 1)
	chikai(x, 10 + yoko)
	chikai(z, 20 + ushiro)
end)

test("4 人の向かう位置は互いに TachiKankaku の半分より離れる", function()
	local saki = {}
	for ban = 1, 4 do
		local x, z = Tsuiju.sakiOf(0, 0, 0.6, 0.8, ban)
		table.insert(saki, { x = x, z = z })
	end
	for i = 1, 4 do
		for j = i + 1, 4 do
			local dx, dz = saki[i].x - saki[j].x, saki[i].z - saki[j].z
			expect(math.sqrt(dx * dx + dz * dz) > params.TachiKankaku / 2).toBe(true)
		end
	end
end)

test(
	"相手がその場で向きを変えただけでは位置を取り直さず、Torinaoshi より動いたら取り直す",
	function()
		expect(Tsuiju.torinaosuka(0, 0)).toBe(false)
		expect(Tsuiju.torinaosuka(params.Torinaoshi, 0)).toBe(false)
		expect(Tsuiju.torinaosuka(params.Torinaoshi + 0.1, 0)).toBe(true)
		expect(Tsuiju.torinaosuka(0, -(params.Torinaoshi + 0.1))).toBe(true)
	end
)

test("向かう位置に着いていれば歩かない", function()
	expect(Tsuiju.arukuka(0, 0)).toBe(false)
	expect(Tsuiju.arukuka(params.Tochaku, 0)).toBe(false)
	expect(Tsuiju.arukuka(params.Tochaku + 0.1, 0)).toBe(true)
end)

test("離れすぎ・高さの違いすぎ・遅れたままのどれかで直接移す", function()
	expect(Tsuiju.utsusuka(0, 0, 0)).toBe(false)
	expect(Tsuiju.utsusuka(params.UtsusuKyori, params.UtsusuTakasa, 0)).toBe(false)
	expect(Tsuiju.utsusuka(params.UtsusuKyori + 1, 0, 0)).toBe(true)
	expect(Tsuiju.utsusuka(0, params.UtsusuTakasa + 1, 0)).toBe(true)
	expect(Tsuiju.utsusuka(0, -(params.UtsusuTakasa + 1), 0)).toBe(true)
	expect(Tsuiju.utsusuka(0, 0, params.OkureByo)).toBe(true)
	expect(Tsuiju.okureteiru(params.OkureKyori)).toBe(false)
	expect(Tsuiju.okureteiru(params.OkureKyori + 1)).toBe(true)
end)

test(
	"数値の関係: プレイヤーの走りに置いていかれず、並びは遅れとみなす距離と直接移す距離の内側",
	function()
		local hayai = 0
		for _, stats in Config.Stats.Characters do
			hayai = math.max(hayai, stats.WalkSpeed)
		end
		expect(params.WalkSpeed > hayai).toBe(true)
		expect(params.Kankaku > 0).toBe(true)
		expect(params.Tochaku < params.Torinaoshi + params.TachiKankaku).toBe(true)
		for ban = 1, #params.Narabi do
			local ushiro, yoko = Tsuiju.narabiOf(ban)
			local kyori = math.sqrt(ushiro * ushiro + yoko * yoko)
			expect(kyori < params.OkureKyori).toBe(true)
			expect(kyori < params.UtsusuKyori).toBe(true)
		end
		expect(params.OkureKyori < params.UtsusuKyori).toBe(true)
	end
)

test(
	"攻撃は間隔が空いてから。狙うのは範囲の中で体の縁が一番近い相手で、範囲の外は狙わない（#159）",
	function()
		local kogeki = params.Kogeki
		expect(kogeki.Suru).toBe(true)
		expect(Tsuiju.kogekiDekiruka(nil, 0)).toBe(true)
		expect(Tsuiju.kogekiDekiruka(10, 10 + kogeki.Kankaku - 0.01)).toBe(false)
		expect(Tsuiju.kogekiDekiruka(10, 10 + kogeki.Kankaku)).toBe(true)
		expect(Tsuiju.kogekiAiteOf(0, 0, {})).toBe(nil)
		-- 範囲のすぐ外（体の縁まで Hani + 0.1）は狙わず、縁がちょうど Hani なら狙う
		expect(Tsuiju.kogekiAiteOf(0, 0, { { x = kogeki.Hani + 1.1, z = 0, radius = 1 } })).toBe(nil)
		expect(Tsuiju.kogekiAiteOf(0, 0, { { x = kogeki.Hani + 1, z = 0, radius = 1 } })).toBe(1)
		-- 中心は遠くても、体の大きい相手の縁のほうが近ければそちら
		local mato = {
			{ x = 6, z = 0, radius = 1 },
			{ x = 0, z = -7, radius = 3 },
			{ x = -8, z = 0, radius = 1 },
			{ x = 0, z = 4.5, radius = 0 },
		}
		expect(Tsuiju.kogekiAiteOf(0, 0, mato)).toBe(2)
		expect(Tsuiju.kogekiAiteOf(100, 100, mato)).toBe(nil)
		-- 同じ距離は先の番号
		expect(Tsuiju.kogekiAiteOf(0, 0, { { x = 5, z = 0, radius = 1 }, { x = -5, z = 0, radius = 1 } })).toBe(1)
		-- 斬る瞬間に届くのは Todoku まで（狙う範囲より狭い。離れた相手には空振りする）
		expect(kogeki.Todoku <= kogeki.Hani).toBe(true)
		expect(Tsuiju.todokuka(kogeki.Todoku + 1, 0, 1)).toBe(true)
		expect(Tsuiju.todokuka(kogeki.Todoku + 1.1, 0, 1)).toBe(false)
		expect(Tsuiju.todokuka(0, 0, 0)).toBe(true)
		-- 下忍を倒すのに 2 回以上かかる（1 回で消さない）
		expect(kogeki.Damage < Config.Genin.MaxHealth).toBe(true)
		expect(kogeki.KiruMa < kogeki.Kankaku).toBe(true)
	end
)

test(
	"体力は受けた分だけ減り、0 より下がらず、倒れた後と 0 以下の量では減らない。回復もしない（#159）",
	function()
		local tairyoku = params.Tairyoku
		local nokori, hetta = Tsuiju.ukeru(tairyoku.Max, tairyoku.TekiHeiDamage)
		expect(nokori).toBe(tairyoku.Max - tairyoku.TekiHeiDamage)
		expect(hetta).toBe(tairyoku.TekiHeiDamage)
		-- 残りより大きい量は、残りの分だけ減って 0
		expect({ Tsuiju.ukeru(5, 20) }).toEqual({ 0, 5 })
		-- 倒れた後は減らない（敗北を 2 度出さない）
		expect({ Tsuiju.ukeru(0, 20) }).toEqual({ 0, 0 })
		-- 0・負（回復）・数でない量は効かない
		expect({ Tsuiju.ukeru(100, 0) }).toEqual({ 100, 0 })
		expect({ Tsuiju.ukeru(100, -30) }).toEqual({ 100, 0 })
		expect({ Tsuiju.ukeru(100, 0 / 0) }).toEqual({ 100, 0 })
		-- 下忍の 1 撃で倒れない。囲まれ続けても 1 分はもつ（Tanki 節の Kogekisha 体が Zensen 節の AttackInterval ごとに斬る）
		local maiByo = Config.Tanki.Kogekisha * tairyoku.TekiHeiDamage / Config.Zensen.AttackInterval
		expect(tairyoku.Max / maiByo >= 60).toBe(true)
		expect(tairyoku.TekiHeiDamage >= 1).toBe(true)
	end
)

test(
	"敵軍の将の型の当たりは倍率を掛けて減らし、当たれば 1 は減る。瀕死は上限の割合以下で、倒れた人は瀕死に数えない（#159）",
	function()
		local tairyoku = params.Tairyoku
		expect(Tsuiju.shoDamageOf(40)).toBe(math.round(40 * tairyoku.ShoBairitsu))
		expect(Tsuiju.shoDamageOf(1)).toBe(1)
		expect(Tsuiju.shoDamageOf(0)).toBe(0)
		expect(Tsuiju.shoDamageOf(-5)).toBe(0)
		expect(tairyoku.ShoBairitsu > 0 and tairyoku.ShoBairitsu <= 1).toBe(true)
		local sakai = tairyoku.Max * tairyoku.HinshiRate
		expect(Tsuiju.hinshiKa(tairyoku.Max)).toBe(false)
		expect(Tsuiju.hinshiKa(sakai + 1)).toBe(false)
		expect(Tsuiju.hinshiKa(sakai)).toBe(true)
		expect(Tsuiju.hinshiKa(1)).toBe(true)
		expect(Tsuiju.hinshiKa(0)).toBe(false)
	end
)

test(
	"瀕死の合図の文字列は連番と人物を持ち、人物を読み戻せる。形の違う値は読まない（#159）",
	function()
		expect(Tsuiju.hinshiTextOf(3, "KariRei")).toBe("3:KariRei")
		expect(Tsuiju.hinshiIdOf(Tsuiju.hinshiTextOf(12, "KariShion"))).toBe("KariShion")
		-- 同じ人物でも連番が違えば別の値（出撃ごとに合図が出る）
		expect(Tsuiju.hinshiTextOf(1, "KariRei") == Tsuiju.hinshiTextOf(2, "KariRei")).toBe(false)
		expect(Tsuiju.hinshiIdOf(nil)).toBe(nil)
		expect(Tsuiju.hinshiIdOf(5)).toBe(nil)
		expect(Tsuiju.hinshiIdOf("KariRei")).toBe(nil)
		expect(Tsuiju.hinshiIdOf("3:")).toBe(nil)
		expect(Tsuiju.FOLDER).toBe("Tsuiju")
	end
)

test(
	"人物の部隊は兵数が有限で、名札に残りの兵数を書く。出撃メンバーが範囲にいる間だけ交戦する（#159）",
	function()
		local butai = params.Butai
		expect(Tsuiju.butaiIdOf("KariRei")).toBe("GoeiKariRei")
		expect(Tsuiju.butaiIdOf("KariRei") == Tsuiju.butaiIdOf("KariYui")).toBe(false)
		expect(Tsuiju.nameTagOf("仮令", nil)).toBe("仮令")
		expect(Tsuiju.nameTagOf("仮令", 20)).toBe("仮令 兵20")
		expect(Tsuiju.nameTagOf("仮令", 0)).toBe("仮令 兵0")
		expect(Tsuiju.nameTagOf("仮令", -3)).toBe("仮令 兵0")
		expect(Tsuiju.nameTagOf("仮令", 7.9)).toBe("仮令 兵7")
		-- 誰もいなければ交戦しない（離席だけで兵は減らない）。境目は入る
		expect(Tsuiju.chikaiKa(0, 0, {}, butai.SentoHani)).toBe(false)
		expect(Tsuiju.chikaiKa(0, 0, { { x = butai.SentoHani, z = 0 } }, butai.SentoHani)).toBe(true)
		expect(Tsuiju.chikaiKa(0, 0, { { x = butai.SentoHani + 1, z = 0 } }, butai.SentoHani)).toBe(false)
		expect(Tsuiju.chikaiKa(10, 10, { { x = 500, z = 0 }, { x = 20, z = 30 } }, butai.SentoHani)).toBe(true)
		-- 兵数は 1 以上。交戦の範囲は、交戦を始める距離より広く、個体を出す半径より狭い（見えない所で戦わない）
		expect(butai.Heisu >= 1 and butai.Heisu % 1 == 0).toBe(true)
		expect(butai.SentoHani > Config.Kosen.StartDistance).toBe(true)
		expect(butai.SentoHani < Config.Jittaikaken.AppearRadius).toBe(true)
		-- 付いてくる間、部隊と個体はプレイヤーの一番速い走りに置いていかれない
		local hayai = 0
		for _, stats in Config.Stats.Characters do
			hayai = math.max(hayai, stats.WalkSpeed)
		end
		expect(butai.Speed >= hayai).toBe(true)
		expect(butai.KotaiSpeed >= butai.Speed).toBe(true)
		expect(butai.Torinaoshi > 0).toBe(true)
	end
)

test(
	"閉じた門の壁の線が間にあるときだけ隔てる。線の上と同じ側は隔てない（#159）",
	function()
		expect(Tsuiju.hedateKa(10, -10, { 0 })).toBe(true)
		expect(Tsuiju.hedateKa(-10, 10, { 0 })).toBe(true)
		expect(Tsuiju.hedateKa(10, 5, { 0 })).toBe(false)
		expect(Tsuiju.hedateKa(10, 0, { 0 })).toBe(false)
		expect(Tsuiju.hedateKa(10, -10, {})).toBe(false)
		expect(Tsuiju.hedateKa(10, -10, { 50, -3 })).toBe(true)
		expect(Tsuiju.hedateKa(10, -10, { 50, -30 })).toBe(false)
	end
)
