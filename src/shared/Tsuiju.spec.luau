--!strict
local Butai = require("./Butai")
local Characters = require("./Characters")
local Config = require("./Config")
local Dankai = require("./Dankai")
local Gundan = require("./Gundan")
local Hirumi = require("./Hirumi")
local Stages = require("./Stages")
local Stats = require("./Stats")
local Tsuiju = require("./Tsuiju")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local teigi = Dankai.get("Iga2Shin") :: Dankai.Teigi
local params = Config.Tsuiju

local function chikai(a: number, b: number)
	expect(math.abs(a - b) < 1e-6).toBe(true)
end

test(
	"伊賀2 の新しい配置の 4 人は、書いた順に並び、別々の拠点に 1 人ずつ立つ（#159、#199）",
	function()
		local hitobito = Tsuiju.narabu(teigi.tsuiju)
		local ids = {}
		for _, hito in hitobito do
			table.insert(ids, hito.id)
			expect(Characters.get(hito.id) ~= nil).toBe(true)
		end
		-- 5 人目はアトザ（岩爺 3 人が出た時 = 罠の段が済んだ時に付く。#202。付く前は脱出地点に 1 人で立つ。本人の指示 2026-11-27）
		expect(ids).toEqual({ "KariRei", "KariYui", "KariAnne", "KariShion", "Atoza" })
		expect({ hitobito[1].ban, hitobito[2].ban, hitobito[3].ban, hitobito[4].ban }).toEqual({ 1, 2, 3, 4 })
		expect({ hitobito[5].ban, hitobito[5].tachiBan, hitobito[5].tachiKazu }).toEqual({ 5, 1, 1 })
		expect(hitobito[5].teigi).toEqual({ id = "Atoza", kyoten = "DasshutsuChi", dan = "Wana" })
		expect(Tsuiju.butaiIdOf("Atoza")).toBe("GoeiAtoza")
		-- 4 人は別々の拠点（令は味方拠点、結は五の砦、餡音は十の砦、紫苑は九の砦）なので、どの拠点も 1 人
		local kyoten = {}
		for ban = 1, 4 do
			expect({ hitobito[ban].tachiBan, hitobito[ban].tachiKazu }).toEqual({ 1, 1 })
			table.insert(kyoten, hitobito[ban].teigi.kyoten)
		end
		expect(kyoten).toEqual({ "MikataKyoten", "Toride5", "Toride10", "Toride9" })
		-- 同じ拠点に 2 人を書いた表は、拠点での順番が分かれる
		local futari = Tsuiju.narabu({
			{ id = "KariRei", kyoten = "MikataKyoten", dan = "Shurai" },
			{ id = "KariYui", kyoten = "MikataKyoten", dan = "Shurai" },
		})
		expect({ futari[1].tachiBan, futari[1].tachiKazu }).toEqual({ 1, 2 })
		expect({ futari[2].tachiBan, futari[2].tachiKazu }).toEqual({ 2, 2 })
	end
)

test("付いてくる人物の無いステージは空の並び", function()
	expect(Tsuiju.narabu(nil)).toEqual({})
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
	local yui = (teigi.tsuiju :: { Dankai.Tsuiju })[2]
	local anne = (teigi.tsuiju :: { Dankai.Tsuiju })[3]
	expect(Tsuiju.danDeTsuku(rei, "Shurai")).toBe(true)
	expect(Tsuiju.danDeTsuku(rei, "Dasshutsu")).toBe(false)
	-- 結は、襲来の段ではなく、五の砦の 3 人を倒した段で付く（#199）
	expect(Tsuiju.danDeTsuku(yui, "Shurai")).toBe(false)
	expect(Tsuiju.danDeTsuku(yui, "Goban")).toBe(false)
	expect(Tsuiju.danDeTsuku(yui, "GobanGekiha")).toBe(true)
	expect(Tsuiju.danDeTsuku(anne, "Shurai")).toBe(false)
	expect(Tsuiju.danDeTsuku(anne, "Kyushutsu")).toBe(false)
end)

test("拠点の制圧で付く人物は、その拠点の味方軍の制圧でだけ付く", function()
	local rei = (teigi.tsuiju :: { Dankai.Tsuiju })[1]
	local anne = (teigi.tsuiju :: { Dankai.Tsuiju })[3]
	local shion = (teigi.tsuiju :: { Dankai.Tsuiju })[4]
	local yui = (teigi.tsuiju :: { Dankai.Tsuiju })[2]
	-- 餡音は十の砦、紫苑は九の砦（#199）。三の砦・四の砦では誰も付かない
	expect(Tsuiju.seiatsuDeTsuku(anne, "Toride10", "Mikatagun")).toBe(true)
	expect(Tsuiju.seiatsuDeTsuku(anne, "Toride10", "Tekigun")).toBe(false)
	expect(Tsuiju.seiatsuDeTsuku(anne, "Toride9", "Mikatagun")).toBe(false)
	expect(Tsuiju.seiatsuDeTsuku(shion, "Toride9", "Mikatagun")).toBe(true)
	for _, hito in { rei, yui, anne, shion } do
		expect(Tsuiju.seiatsuDeTsuku(hito, "Toride3", "Mikatagun")).toBe(false)
		expect(Tsuiju.seiatsuDeTsuku(hito, "Toride4", "Mikatagun")).toBe(false)
	end
	expect(Tsuiju.seiatsuDeTsuku(rei, "MikataKyoten", "Mikatagun")).toBe(false)
	-- 結は五の砦に立つが、五の砦の制圧では付かない（3 人を倒した段で付く）
	expect(Tsuiju.seiatsuDeTsuku(yui, "Toride5", "Mikatagun")).toBe(false)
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
	"囲まれている人物は、助けられる前は下限で止まり、助けた後は 0 まで減る。囲まれていない人物に下限は無い（#199）",
	function()
		local tairyoku = params.Tairyoku
		local kagen = tairyoku.Max * params.Kakomare.KagenRate
		expect(Tsuiju.kagenOf(true, false)).toBe(kagen)
		expect(Tsuiju.kagenOf(true, true)).toBe(0)
		expect(Tsuiju.kagenOf(false, false)).toBe(0)
		expect(Tsuiju.kagenOf(nil, false)).toBe(0)
		-- 下限は 0 より上で、上限の半分（苦戦の一言の線）より下
		expect(kagen > 0).toBe(true)
		expect(kagen < tairyoku.Max * Config.SenkyoSerifu.HanbunRate).toBe(true)
		-- 下限より下へは減らない（残りより大きい量は、下限までの分だけ減る）
		expect({ Tsuiju.ukeru(kagen + 5, 20, kagen) }).toEqual({ kagen, 5 })
		expect({ Tsuiju.ukeru(kagen, 20, kagen) }).toEqual({ kagen, 0 })
		expect({ Tsuiju.ukeru(kagen + 50, 20, kagen) }).toEqual({ kagen + 30, 20 })
		-- 下限より下にいる人物（窓口で下げた）は、減りも戻りもしない
		expect({ Tsuiju.ukeru(kagen - 10, 20, kagen) }).toEqual({ kagen - 10, 0 })
		-- 助けた後は下限 0（今までどおり 0 で倒れる）
		expect({ Tsuiju.ukeru(kagen, 9999, Tsuiju.kagenOf(true, true)) }).toEqual({ 0, kagen })
		-- 4 人は囲まれていて、アトザは囲まれていない
		local kakomare: { [string]: boolean } = {}
		for _, hito in teigi.tsuiju :: { Dankai.Tsuiju } do
			kakomare[hito.id] = hito.kakomare == true
		end
		expect(kakomare).toEqual({
			KariRei = true,
			KariYui = true,
			KariAnne = true,
			KariShion = true,
			Atoza = false,
		})
	end
)

test(
	"まだ戦場に出ていない人物の部隊は総兵力に数えない。囲まれている人物は付く前から数え、駆けつける人物は付いた時から数える（#200）",
	function()
		-- 囲まれている人物は、助けられる前から戦場で戦っている（出番の前ではない）
		expect(Tsuiju.debanMaeKa(true, false)).toBe(false)
		expect(Tsuiju.debanMaeKa(true, true)).toBe(false)
		-- 囲まれていない人物は、付くまでが出番の前
		expect(Tsuiju.debanMaeKa(nil, false)).toBe(true)
		expect(Tsuiju.debanMaeKa(false, false)).toBe(true)
		expect(Tsuiju.debanMaeKa(nil, true)).toBe(false)
		expect(Tsuiju.debanMaeKa(false, true)).toBe(false)
		-- 伊賀2 の新しい配置の味方軍の数（人物の部隊とハヤテの直属隊。各 40）。tsuita は付いた人物
		local heisu = params.Butai.Heisu
		local function sohei(tsuita: { [string]: boolean }): number
			-- ハヤテの直属隊は人物の部隊ではないので、いつも数える
			local soto: { { gun: "Mikatagun" | "Tekigun", heisu: number, debanMae: boolean? } } =
				{ { gun = "Mikatagun", heisu = heisu } }
			for _, hito in teigi.tsuiju :: { Dankai.Tsuiju } do
				table.insert(soto, {
					gun = "Mikatagun",
					heisu = heisu,
					debanMae = Tsuiju.debanMaeKa(hito.kakomare, tsuita[hito.id] == true),
				})
			end
			return Gundan.sotoHeiOf(soto, "Mikatagun")
		end
		-- 出撃直後は、囲まれている 4 人とハヤテの直属隊の 200（アトザの 40 は入らない）
		expect(sohei({})).toBe(heisu * 5)
		expect(heisu * 5).toBe(200)
		-- 4 人を助けても変わらない（前から数えている）
		expect(sohei({ KariRei = true, KariYui = true, KariAnne = true, KariShion = true })).toBe(heisu * 5)
		-- アトザが付く（駆けつける）と +40
		expect(sohei({ Atoza = true })).toBe(heisu * 6)
		expect(sohei({ KariRei = true, KariYui = true, KariAnne = true, KariShion = true, Atoza = true })).toBe(240)
	end
)

test(
	"人物は味方軍の将と同じ形で載る。出番の前は載らず、倒れたら体力 0（将と同じく印が消える）（#216）",
	function()
		local max = params.Tairyoku.Max
		local ichi = { x = 12, z = -34 }
		-- 囲まれている人物は、助けられる前から載る（位置・体力・率いる部隊）
		expect(Tsuiju.shoOf(true, false, false, 120, ichi, "GoeiKariRei")).toEqual({
			x = 12,
			z = -34,
			health = 120,
			maxHealth = max,
			butai = "GoeiKariRei",
		})
		-- 部隊を付けないステージと、部隊が全滅した後は、部隊を持たない将の形
		local nashi = Tsuiju.shoOf(true, true, false, 120, ichi, nil) :: Tsuiju.Sho
		expect(nashi.butai).toBe(nil)
		-- 駆けつける人物（アトザ）は、付くまで載らない（到着を待っている将と同じ）
		expect(Tsuiju.shoOf(nil, false, false, max, ichi, nil)).toBe(nil)
		expect((Tsuiju.shoOf(nil, true, false, max, ichi, nil) :: Tsuiju.Sho).health).toBe(max)
		-- 位置がまだ無い（体を出す前）なら載らない
		expect(Tsuiju.shoOf(true, false, false, max, nil, nil)).toBe(nil)
		-- 倒れた人物は体力 0（クライアントは体力が 0 以下の将を描かない）
		expect((Tsuiju.shoOf(true, true, true, 0, ichi, nil) :: Tsuiju.Sho).health).toBe(0)
		expect((Tsuiju.shoOf(true, true, true, 5, ichi, nil) :: Tsuiju.Sho).health).toBe(0)
		-- 伊賀2 の新しい配置の人物の出撃直後。囲まれている 4 人だけが載り、頭文字は 1 人ずつ違う
		local noru: { string } = {}
		local moji: { [string]: boolean } = {}
		for _, hito in teigi.tsuiju :: { Dankai.Tsuiju } do
			if Tsuiju.shoOf(hito.kakomare, false, false, max, ichi, nil) then
				table.insert(noru, hito.id)
			end
			local initial = Characters.initialOf(hito.id)
			expect(utf8.len(initial)).toBe(1)
			expect(moji[initial]).toBe(nil)
			moji[initial] = true
		end
		expect(noru).toEqual({ "KariRei", "KariYui", "KariAnne", "KariShion" })
	end
)

test(
	"囲まれている間の時間の減りは、端数を持ち越して整数で減り、止まった時間では減らない（#199）",
	function()
		local heruByo = params.Kakomare.HeruByo
		-- 見直しの間隔ごとに進めても、1 秒ぶんで HeruByo になる
		local tame, goukei = 0, 0
		for _ = 1, 400 do
			local heri
			heri, tame = Tsuiju.kakomareHeriOf(tame, 0.25)
			expect(heri).toBe(math.floor(heri))
			goukei += heri
		end
		expect(math.abs(goukei + tame - heruByo * 100) < 1e-6).toBe(true)
		expect(tame >= 0 and tame < 1).toBe(true)
		-- 0 秒・負の秒・数でない秒では減らず、端数もそのまま
		expect({ Tsuiju.kakomareHeriOf(0.4, 0) }).toEqual({ 0, 0.4 })
		expect({ Tsuiju.kakomareHeriOf(0.4, -3) }).toEqual({ 0, 0.4 })
		expect({ Tsuiju.kakomareHeriOf(0.4, 0 / 0) }).toEqual({ 0, 0.4 })
		-- 時間の減りだけで、半分を切るのは 5〜8 分の間、下限に着くのはその後（九の砦・十の砦へ着くころに半分。仮の目安）
		local tairyoku = params.Tairyoku
		local hanbunByo = tairyoku.Max * (1 - Config.SenkyoSerifu.HanbunRate) / heruByo
		local kagenByo = tairyoku.Max * (1 - params.Kakomare.KagenRate) / heruByo
		expect(hanbunByo >= 300 and hanbunByo <= 480).toBe(true)
		expect(kagenByo > hanbunByo).toBe(true)
	end
)

test(
	"囲まれている間の減る速さは人ごとで、結が先に半分を切り、紫苑と餡音の半分は 20 秒以上ずれる（#199 の PM判断 11/27 17:10）",
	function()
		local kakomare = params.Kakomare
		-- 書いていない人と、id を渡さないときは HeruByo
		expect(Tsuiju.heruByoOf(nil)).toBe(kakomare.HeruByo)
		expect(Tsuiju.heruByoOf("KariRei")).toBe(kakomare.HeruByo)
		expect(Tsuiju.heruByoOf("KariShion")).toBe(kakomare.HeruByo)
		expect(Tsuiju.heruByoOf("KariYui")).toBe(kakomare.HitoHeruByo.KariYui)
		expect(Tsuiju.heruByoOf("KariAnne")).toBe(kakomare.HitoHeruByo.KariAnne)
		-- 書いてある人は、段の表の囲まれている人物だけ
		local kakomareHito: { [string]: boolean } = {}
		for _, hito in teigi.tsuiju :: { Dankai.Tsuiju } do
			kakomareHito[hito.id] = hito.kakomare == true
		end
		for id, byo in kakomare.HitoHeruByo do
			expect(kakomareHito[id]).toBe(true)
			expect(byo > 0).toBe(true)
		end
		-- 同じ 10 秒で、人ごとの量だけ減る
		local function heru(id: string?, byo: number): number
			local tame, goukei = 0, 0
			for _ = 1, byo * 4 do
				local heri
				heri, tame = Tsuiju.kakomareHeriOf(tame, 0.25, id)
				goukei += heri
			end
			return goukei + tame
		end
		expect(math.abs(heru("KariYui", 10) - 20) < 1e-6).toBe(true)
		expect(math.abs(heru("KariAnne", 10) - 7) < 1e-6).toBe(true)
		expect(math.abs(heru("KariShion", 10) - 7.5) < 1e-6).toBe(true)
		expect(math.abs(heru(nil, 10) - 7.5) < 1e-6).toBe(true)
		-- 半分を切る秒: 結は五の砦へ着く前（3 分より前）、紫苑と餡音は 20 秒以上ずれる。結は 4 分で下限
		local tairyoku = params.Tairyoku
		local function hanbunByoOf(id: string): number
			return tairyoku.Max * (1 - Config.SenkyoSerifu.HanbunRate) / Tsuiju.heruByoOf(id)
		end
		expect(hanbunByoOf("KariYui") <= 180).toBe(true)
		expect(math.abs(hanbunByoOf("KariAnne") - hanbunByoOf("KariShion")) >= 20).toBe(true)
		expect(tairyoku.Max * (1 - kakomare.KagenRate) / Tsuiju.heruByoOf("KariYui")).toBe(240)
	end
)

test(
	"囲まれていた人物を助けた時、体力が決まった割合より少なければそこまで戻し、多ければそのまま。割合 0 で戻さない（#199）",
	function()
		local tairyoku = params.Tairyoku
		local kakomare = params.Kakomare
		local saki = math.floor(tairyoku.Max * kakomare.TasukeModoshiRate)
		local kagen = Tsuiju.kagenOf(true, false)
		-- 戻す先は、下限より上で、上限以下
		expect(saki > kagen).toBe(true)
		expect(saki <= tairyoku.Max).toBe(true)
		-- 下限で助けた人は戻す先まで戻る。戻す先より多い人は減らない
		expect(Tsuiju.tasuketaTairyokuOf(kagen, true)).toBe(saki)
		expect(Tsuiju.tasuketaTairyokuOf(saki - 1, true)).toBe(saki)
		expect(Tsuiju.tasuketaTairyokuOf(saki, true)).toBe(saki)
		expect(Tsuiju.tasuketaTairyokuOf(saki + 37, true)).toBe(saki + 37)
		expect(Tsuiju.tasuketaTairyokuOf(tairyoku.Max, true)).toBe(tairyoku.Max)
		-- 囲まれていない人物（アトザ）と、倒れた人物は戻さない
		expect(Tsuiju.tasuketaTairyokuOf(50, false)).toBe(50)
		expect(Tsuiju.tasuketaTairyokuOf(50, nil)).toBe(50)
		expect(Tsuiju.tasuketaTairyokuOf(0, true)).toBe(0)
		-- 割合を 0 にすると戻さない（本人が戻すときは Config の TasukeModoshiRate を 0 に）
		local moto = kakomare.TasukeModoshiRate
		kakomare.TasukeModoshiRate = 0
		expect(Tsuiju.tasuketaTairyokuOf(kagen, true)).toBe(kagen)
		-- 1 を超える割合は上限まで
		kakomare.TasukeModoshiRate = 3
		expect(Tsuiju.tasuketaTairyokuOf(kagen, true)).toBe(tairyoku.Max)
		kakomare.TasukeModoshiRate = moto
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
	"人物の部隊は兵数が有限で、名札は表示名だけ（#200）。出撃メンバーが範囲にいる間だけ交戦する（#159）",
	function()
		local butai = params.Butai
		expect(Tsuiju.butaiIdOf("KariRei")).toBe("GoeiKariRei")
		expect(Tsuiju.butaiIdOf("KariRei") == Tsuiju.butaiIdOf("KariYui")).toBe(false)
		expect(Tsuiju.nameTagOf("令")).toBe("令")
		expect(string.find(Tsuiju.nameTagOf("結"), "兵", 1, true)).toBe(nil)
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

-- 人物が自分の部隊を率いて戦う（#197）
test(
	"付いてくる前の部隊は、立つ位置の近くへ来た敵軍の部隊へ向かい、いなければ立つ位置を守る（#197）",
	function()
		local butai = params.Butai
		local tachi = { x = 0, z = 0 }
		local yakuwari, saki, aite = Tsuiju.butaiYakuwariOf(false, tachi, tachi, { x = 2, z = 0 }, {}, nil)
		expect(yakuwari).toBe("Mamori")
		expect(saki).toEqual(tachi)
		expect(aite).toBe(nil)
		-- 範囲の境目は入る。範囲の外の相手へは出ていかない
		local teki = { { id = "Teki3", x = butai.MamoriHani, z = 0 }, { id = "Tooi", x = butai.MamoriHani + 1, z = 0 } }
		yakuwari, saki, aite = Tsuiju.butaiYakuwariOf(false, tachi, tachi, { x = 2, z = 0 }, teki, nil)
		expect(yakuwari).toBe("Kasei")
		expect(saki).toEqual({ x = butai.MamoriHani, z = 0 })
		expect(aite).toBe("Teki3")
		yakuwari = Tsuiju.butaiYakuwariOf(false, tachi, tachi, { x = 2, z = 0 }, { teki[2] }, nil)
		expect(yakuwari).toBe("Mamori")
	end
)

test(
	"付いてきている部隊は、追う相手の近くの敵軍の部隊へ加勢し、いなければ相手の後ろの並びの位置へ集まる（#197）",
	function()
		local butai = params.Butai
		local leader = { x = 100, z = 100 }
		local narabi = { x = 85, z = 103 }
		local yakuwari, saki, aite = Tsuiju.butaiYakuwariOf(true, leader, narabi, { x = 80, z = 100 }, {}, nil)
		expect(yakuwari).toBe("Shugo")
		expect(saki).toEqual(narabi)
		expect(aite).toBe(nil)
		-- 追う相手から KaseiHani 以内の相手のうち、部隊に近いほうへ
		local teki = {
			{ id = "A", x = 100 + butai.KaseiHani, z = 100 },
			{ id = "B", x = 100, z = 100 - 30 },
			{ id = "Tooi", x = 100 + butai.KaseiHani + 1, z = 100 },
		}
		yakuwari, saki, aite = Tsuiju.butaiYakuwariOf(true, leader, narabi, { x = 80, z = 100 }, teki, nil)
		expect(yakuwari).toBe("Kasei")
		expect(aite).toBe("B")
		expect(saki).toEqual({ x = 100, z = 70 })
		-- 付いてくる前より広く探す
		expect(butai.KaseiHani > butai.MamoriHani).toBe(true)
		-- 遠い相手しかいなければ集まる
		yakuwari = Tsuiju.butaiYakuwariOf(true, leader, narabi, { x = 80, z = 100 }, { teki[3] }, nil)
		expect(yakuwari).toBe("Shugo")
		-- 兵が少ない部隊は、自分からは加勢に向かわない。付いてくる前は、兵が少なくても拠点を守って向かう
		yakuwari = Tsuiju.butaiYakuwariOf(true, leader, narabi, { x = 80, z = 100 }, teki, nil, butai.KaseiMinHeisu)
		expect(yakuwari).toBe("Shugo")
		yakuwari = Tsuiju.butaiYakuwariOf(true, leader, narabi, { x = 80, z = 100 }, teki, nil, butai.KaseiMinHeisu + 1)
		expect(yakuwari).toBe("Kasei")
		yakuwari = Tsuiju.butaiYakuwariOf(false, leader, leader, leader, { teki[2] }, nil, 1)
		expect(yakuwari).toBe("Kasei")
		expect(butai.KaseiMinHeisu >= 1 and butai.KaseiMinHeisu < butai.Heisu).toBe(true)
		-- 加勢の範囲は、交戦を始める距離より広い（向かった先で交戦が始まる）
		expect(butai.KaseiHani > Config.Kosen.StartDistance).toBe(true)
	end
)

test(
	"向かう相手は、別の相手が KirikaeSa 以上近いときだけ替える。前の相手が範囲から出たら替える（#197）",
	function()
		local butai = params.Butai
		local leader = { x = 0, z = 0 }
		local here = { x = 0, z = 0 }
		local teki = { { id = "Mae", x = 20, z = 0 }, { id = "Chikai", x = 0, z = 20 - butai.KirikaeSa + 1 } }
		local _, _, aite = Tsuiju.butaiYakuwariOf(true, leader, leader, here, teki, "Mae")
		expect(aite).toBe("Mae")
		teki[2].z = 20 - butai.KirikaeSa
		_, _, aite = Tsuiju.butaiYakuwariOf(true, leader, leader, here, teki, "Mae")
		expect(aite).toBe("Chikai")
		teki[1].x = butai.KaseiHani + 5
		teki[2].z = 30
		_, _, aite = Tsuiju.butaiYakuwariOf(true, leader, leader, here, teki, "Mae")
		expect(aite).toBe("Chikai")
	end
)

test(
	"付いてきている部隊は、追う相手が RidatsuKyori より離れたら交戦をやめて追う。付いてくる前はやめない（#197）",
	function()
		local butai = params.Butai
		expect(Tsuiju.ridatsuKa(true, butai.RidatsuKyori)).toBe(false)
		expect(Tsuiju.ridatsuKa(true, butai.RidatsuKyori + 1)).toBe(true)
		expect(Tsuiju.ridatsuKa(false, 999)).toBe(false)
		-- 加勢に向かった先（追う相手から KaseiHani、交戦は StartDistance 手前で始まる）で、すぐにはやめない
		expect(butai.RidatsuKyori > butai.KaseiHani).toBe(true)
		-- 人物を追う相手の近くへ直接移す距離より先に、部隊が追い始める
		expect(butai.RidatsuKyori < params.UtsusuKyori).toBe(true)
		expect(butai.RidatsuByo > 0).toBe(true)
		expect(butai.MamoriHani <= butai.SentoHani).toBe(true)
		expect(butai.KirikaeSa > 0).toBe(true)
	end
)

test(
	"人物の陣は、部隊がいて門に隔てられず追う相手から離れすぎていなければ部隊の位置。ほかは並びの位置（#197）",
	function()
		local butai = params.Butai
		local narabi = { x = 5, z = 5 }
		local ichi = { x = 30, z = -10 }
		local jin, jinButai = Tsuiju.jinOf(ichi, false, 20, narabi)
		expect(jin).toEqual(ichi)
		expect(jinButai).toBe(true)
		-- 付いてくる前（追う相手までの距離なし）も部隊の位置
		jin, jinButai = Tsuiju.jinOf(ichi, false, nil, narabi)
		expect(jinButai).toBe(true)
		-- 部隊が全滅・門の向こう・追う相手から遠い
		jin, jinButai = Tsuiju.jinOf(nil, false, nil, narabi)
		expect(jin).toEqual(narabi)
		expect(jinButai).toBe(false)
		jin, jinButai = Tsuiju.jinOf(ichi, true, 20, narabi)
		expect(jinButai).toBe(false)
		jin, jinButai = Tsuiju.jinOf(ichi, false, butai.RidatsuKyori + 1, narabi)
		expect(jin).toEqual(narabi)
		expect(jinButai).toBe(false)
	end
)

test(
	"人物は、陣の近くの敵軍の下忍へ自分から近づき、攻撃の届く手前で止まる。相手がいなければ陣の周りの自分の位置（#197）",
	function()
		local butai = params.Butai
		local jin = { x = 0, z = 0 }
		-- 陣から SemeHani 以内（体の縁まで）の相手だけ。人物に一番近い相手へ
		local mato = {
			{ x = butai.SemeHani + 1, z = 0, radius = 1 },
			{ x = 0, z = 12, radius = 1 },
			{ x = butai.SemeHani + 3, z = 0, radius = 1 },
		}
		local saki, aite = Tsuiju.hitoSakiOf({ x = 10, z = 0 }, jin, true, 1, mato, false)
		expect(aite).toBe(1)
		chikai(saki.x, butai.SemeHani + 1 - 1 - butai.SemeMaai)
		chikai(saki.z, 0)
		-- 止まる位置は、斬る瞬間に当たる距離の内
		expect(butai.SemeMaai < params.Kogeki.Todoku).toBe(true)
		expect(butai.SemeHani > params.Kogeki.Hani).toBe(true)
		-- もう手前の距離より近ければ動かない
		saki, aite = Tsuiju.hitoSakiOf({ x = 0, z = 12 - 1 - butai.SemeMaai + 0.5 }, jin, true, 1, mato, false)
		expect(aite).toBe(2)
		chikai(saki.x, 0)
		chikai(saki.z, 12 - 1 - butai.SemeMaai + 0.5)
		-- 範囲の外の相手しかいなければ、陣の周りの自分の位置。番号ごとに違う向き
		local tooi = { mato[3] }
		local seen: { Tsuiju.Point } = {}
		for ban = 1, 4 do
			local ichi, nashi = Tsuiju.hitoSakiOf({ x = 10, z = 0 }, jin, true, ban, tooi, false)
			expect(nashi).toBe(nil)
			chikai(math.sqrt(ichi.x * ichi.x + ichi.z * ichi.z), butai.JinZure)
			for _, other in seen do
				expect(math.sqrt((ichi.x - other.x) ^ 2 + (ichi.z - other.z) ^ 2) > 3).toBe(true)
			end
			table.insert(seen, ichi)
			-- 左右は、追う相手の後ろの並びの位置（Narabi の Yoko の符号）と同じ側
			expect(ichi.x * params.Narabi[ban].Yoko > 0).toBe(true)
		end
		-- 陣が並びの位置（部隊がいない）なら、陣そのもの
		saki, aite = Tsuiju.hitoSakiOf({ x = 10, z = 0 }, jin, false, 2, tooi, false)
		expect(saki).toEqual(jin)
	end
)

test("瀕死の人物は敵へ近づかず、陣の自分の位置で戦う（#197）", function()
	local butai = params.Butai
	local jin = { x = 0, z = 0 }
	local mato = { { x = 8, z = 0, radius = 1 } }
	local saki, aite = Tsuiju.hitoSakiOf({ x = 3, z = 0 }, jin, true, 1, mato, true)
	expect(aite).toBe(nil)
	chikai(math.sqrt(saki.x * saki.x + saki.z * saki.z), butai.JinZure)
end)

-- 敵軍の将へ近づく決まり（#361 の PM判断 2026-12-05 20:21「狙える敵の下忍の体がいない将は、近くの敵将へ向かう」。
-- 味方軍の上忍と首領の個体と同じ Engun.neraiOf を通る）

test(
	"下忍がいなければ、陣からの距離（SemeHani）で切らずに、人物から上限（Engun の AiteNashiHani）以内の敵軍の将へ近づく（#361）",
	function()
		local Engun = require("./Engun")
		local butai = params.Butai
		local seme = params.Kata.SemeHani
		local jogen = Config.Engun.AiteNashiHani
		local jin = { x = 0, z = 0 }
		-- 人物は陣から 30 離れた所、将は陣から SemeHani の外で、人物から 上限 − 1
		local here = { x = 30, z = 0 }
		local sho = { x = 30 + jogen - 1, z = 0, radius = 2, sho = true }
		expect(sho.x - sho.radius > seme).toBe(true)
		local saki, aite, nerai = Tsuiju.hitoSakiOf(here, jin, true, 1, { sho }, false, seme)
		expect(aite).toBe(1)
		expect(nerai).toBe("AiteNashi")
		chikai(saki.x, sho.x - sho.radius - butai.SemeMaai)
		-- 同じ状況を Engun.neraiOf に渡した結果と同じ（同じ関数を通る）
		expect(nerai).toBe(Engun.neraiOf({ kyori = jogen - 1, aiteAri = false, dochu = false, hinshi = false }))
		-- 上限より遠い将へは近づかない（陣の自分の位置）
		local toi = { x = 30 + jogen + 1, z = 0, radius = 2, sho = true }
		local modori, nashi, nashiNerai = Tsuiju.hitoSakiOf(here, jin, true, 1, { toi }, false, seme)
		expect(nashi).toBe(nil)
		expect(nashiNerai).toBe(nil)
		chikai(math.sqrt(modori.x * modori.x + modori.z * modori.z), butai.JinZure)
		expect(Engun.neraiOf({ kyori = jogen + 1, aiteAri = false, dochu = false, hinshi = false })).toBe(nil)
		-- 将の印（sho）の無い的は今までどおり、陣から SemeHani の外なら近づかない
		local genin = { x = sho.x, z = 0, radius = 2 }
		local _, geninAite = Tsuiju.hitoSakiOf(here, jin, true, 1, { genin }, false, seme)
		expect(geninAite).toBe(nil)
	end
)

test(
	"陣の近くに下忍がいる間は、道中のまま: 陣から SemeHani の外の将へは近づかず、内の将は下忍と同じに近い方へ（#361）",
	function()
		local seme = params.Kata.SemeHani
		local jin = { x = 0, z = 0 }
		local here = { x = 30, z = 0 }
		local genin = { x = 0, z = 20, radius = 1 }
		-- 将は人物のすぐ横（距離 15）だが、陣から SemeHani の外
		local soto = { x = 45, z = 0, radius = 2, sho = true }
		expect(soto.x - soto.radius > seme).toBe(true)
		local _, aite, nerai = Tsuiju.hitoSakiOf(here, jin, true, 1, { genin, soto }, false, seme)
		expect(aite).toBe(1)
		expect(nerai).toBe(nil)
		-- 陣から SemeHani の内の将は、下忍がいても今までどおり候補（人物に近い方へ）
		local uchi = { x = 38, z = 0, radius = 2, sho = true }
		local _, aite2, nerai2 = Tsuiju.hitoSakiOf(here, jin, true, 1, { genin, uchi }, false, seme)
		expect(aite2).toBe(2)
		expect(nerai2).toBe("Dochu")
		-- 陣から SemeHani の外の下忍は「ほかに戦う相手」に数えない（狙えない相手なので、将へ向かう）
		local toiGenin = { x = -seme - 20, z = 0, radius = 1 }
		local _, aite3, nerai3 = Tsuiju.hitoSakiOf(here, jin, true, 1, { toiGenin, soto }, false, seme)
		expect(aite3).toBe(2)
		expect(nerai3).toBe("AiteNashi")
	end
)

test(
	"瀕死の人物は、下忍がいなくても敵軍の将へ近づかない（#361。瀕死の決まりは今のまま）",
	function()
		local seme = params.Kata.SemeHani
		local jin = { x = 0, z = 0 }
		local sho = { x = 20, z = 0, radius = 2, sho = true }
		local saki, aite, nerai = Tsuiju.hitoSakiOf({ x = 10, z = 0 }, jin, true, 1, { sho }, true, seme)
		expect(aite).toBe(nil)
		expect(nerai).toBe(nil)
		chikai(math.sqrt(saki.x * saki.x + saki.z * saki.z), params.Butai.JinZure)
		-- 瀕死でなければ近づく
		local _, aite2, nerai2 = Tsuiju.hitoSakiOf({ x = 10, z = 0 }, jin, true, 1, { sho }, false, seme)
		expect(aite2).toBe(1)
		expect(nerai2).toBe("AiteNashi")
	end
)

-- #361 の PM判断 2026-12-06 03:20 の side 1・5（付いてくる人物の的）

test(
	"敵軍の将へ向かっている人物は、陣の近くに下忍が出ても、その将より近い下忍が出るまで将のまま（#361 side 1）",
	function()
		local seme = params.Kata.SemeHani
		local jin = { x = 0, z = 0 }
		-- 人物は陣から 60、将は人物から 6（陣から SemeHani の外）。前の判断で、ほかに戦う相手がいなくて向かっていた
		local here = { x = 60, z = 0 }
		local sho = { x = 66, z = 0, radius = 2, sho = true, mukatteiru = true }
		expect(sho.x - sho.radius > seme).toBe(true)
		-- 陣の近くに下忍が 1 体出た（人物から 40。将より遠い）→ 将のまま
		local toiGenin = { x = 20, z = 0, radius = 1 }
		local _, aite, nerai, handan = Tsuiju.hitoSakiOf(here, jin, true, 1, { toiGenin, sho }, false, seme)
		expect(aite).toBe(2)
		expect(nerai).toBe("AiteNashi")
		expect(handan.aiteAri).toBe(true)
		chikai(handan.geninKyori :: number, 40)
		expect(handan.sho[2].handan).toBe("MukauMama")
		chikai(handan.sho[2].kyori, 6)
		-- 向かっていなかった人物（印なし）は今までどおり、下忍がいる間は陣の外の将へ向かわない（下忍へ）
		local shoMae = { x = 66, z = 0, radius = 2, sho = true }
		local _, aite2, nerai2, handan2 = Tsuiju.hitoSakiOf(here, jin, true, 1, { toiGenin, shoMae }, false, seme)
		expect(aite2).toBe(1)
		expect(nerai2).toBe(nil)
		expect(handan2.sho[2].handan).toBe("Nashi")
		-- 将より近い下忍（陣の近くで、人物から 5）が出たら、下忍へ替える
		local jin2 = { x = 40, z = 0 }
		local sho2 = { x = 40 + seme + 5, z = 0, radius = 2, sho = true, mukatteiru = true }
		expect(sho2.x - sho2.radius - jin2.x > seme).toBe(true)
		local here2 = { x = sho2.x - 6, z = 0 }
		local chikaiGenin = { x = here2.x - 5, z = 0, radius = 1 }
		expect(chikaiGenin.x - chikaiGenin.radius - jin2.x <= seme).toBe(true)
		local _, aite3, nerai3, handan3 = Tsuiju.hitoSakiOf(here2, jin2, true, 1, { chikaiGenin, sho2 }, false, seme)
		expect(aite3).toBe(1)
		expect(nerai3).toBe(nil)
		expect(handan3.sho[2].handan).toBe("ChikaiGenin")
	end
)

test(
	"向かっている将は、体の大きい下忍が縁では近くても、中心の距離で遠ければ将のまま選ぶ（#361 side 1。比べ直さない）",
	function()
		local seme = params.Kata.SemeHani
		local jin = { x = 0, z = 0 }
		local here = { x = 30, z = 0 }
		-- 将は中心まで 8（縁まで 7.5）、下忍は中心まで 9（縁まで 4）
		local sho = { x = 38, z = 0, radius = 0.5, sho = true, mukatteiru = true }
		local genin = { x = 21, z = 0, radius = 5 }
		local _, aite, _, handan = Tsuiju.hitoSakiOf(here, jin, true, 1, { genin, sho }, false, seme)
		-- 陣から SemeHani の内の将なので道中の決まり（Dochu）でも狙えて、その時は今までどおり縁の近さで比べる
		expect(handan.sho[2].handan).toBe("Dochu")
		expect(aite).toBe(1)
		-- 陣から SemeHani の外の将（道中の決まりでは狙えない）は、向かっているなら将のまま
		local jinToi = { x = -22, z = 0 }
		expect(sho.x - sho.radius - jinToi.x > seme).toBe(true)
		expect(genin.x - genin.radius - jinToi.x <= seme).toBe(true)
		local _, aite2, nerai2, handan2 = Tsuiju.hitoSakiOf(here, jinToi, true, 1, { genin, sho }, false, seme)
		expect(handan2.sho[2].handan).toBe("MukauMama")
		expect(aite2).toBe(2)
		expect(nerai2).toBe("AiteNashi")
	end
)

test(
	"閉じた門の向こう・見通せない敵軍の将へは、下忍がいなくて上限の内でも近づかない（#361 side 5）",
	function()
		local seme = params.Kata.SemeHani
		local jin = { x = 0, z = 0 }
		local here = { x = 0, z = 10 }
		-- 閉じた門の壁の線が z = -5、将はその向こうの z = -20（人物から 30。上限 50 の内、陣から SemeHani の内）
		local kabe = { -5 }
		local saegi = Tsuiju.shoSaegiOf(here.z, -20, kabe, true)
		expect(saegi).toBe("MonNoMuko")
		local sho = { x = 0, z = -20, radius = 2, sho = true, saegi = saegi }
		local saki, aite, nerai, handan = Tsuiju.hitoSakiOf(here, jin, true, 1, { sho }, false, seme)
		expect(aite).toBe(nil)
		expect(nerai).toBe(nil)
		expect(handan.sho[1].handan).toBe("MonNoMuko")
		chikai(handan.sho[1].kyori, 30)
		-- 歩く先は陣の自分の位置（門の向こうへ歩かない）
		chikai(math.sqrt(saki.x * saki.x + saki.z * saki.z), params.Butai.JinZure)
		-- 門が開けば（壁の線が無ければ）近づく
		local aita = { x = 0, z = -20, radius = 2, sho = true, saegi = Tsuiju.shoSaegiOf(here.z, -20, {}, true) }
		local _, aite2, nerai2 = Tsuiju.hitoSakiOf(here, jin, true, 1, { aita }, false, seme)
		expect(aite2).toBe(1)
		expect(nerai2).toBe("AiteNashi")
		-- 見通せない将（道の障壁の壁・落石の岩の向こう）も同じ
		local mienai = { x = 0, z = -20, radius = 2, sho = true, saegi = Tsuiju.shoSaegiOf(here.z, -20, {}, false) }
		local _, aite3, nerai3, handan3 = Tsuiju.hitoSakiOf(here, jin, true, 1, { mienai }, false, seme)
		expect(aite3).toBe(nil)
		expect(nerai3).toBe(nil)
		expect(handan3.sho[1].handan).toBe("Mienai")
		-- 門の向こうの将は的にしないが、手前の下忍は今までどおり
		local genin = { x = 0, z = 20, radius = 1 }
		local _, aite4 = Tsuiju.hitoSakiOf(here, jin, true, 1, { sho, genin }, false, seme)
		expect(aite4).toBe(2)
	end
)

test(
	"将を的にできない訳は、門が先で、同じ側なら見通し（#361 side 5。Tsuiju.shoSaegiOf）",
	function()
		-- 同じ側（線をまたがない）で見通せる: 的にできる
		expect(Tsuiju.shoSaegiOf(10, 40, { -5 }, true)).toBe(nil)
		-- 線の上は隔てない（hedateKa と同じ）
		expect(Tsuiju.shoSaegiOf(-5, -40, { -5 }, true)).toBe(nil)
		-- 線をまたぐ: 門の向こう（見通せなくても門が先）
		expect(Tsuiju.shoSaegiOf(10, -40, { 100, -5 }, false)).toBe("MonNoMuko")
		-- 同じ側で見通せない
		expect(Tsuiju.shoSaegiOf(10, 40, { -5 }, false)).toBe("Mienai")
	end
)

test(
	"伊賀2 の場面の値: 兵のいない敵軍の将が人物から 30 にいて、下忍の体が無ければ AiteNashi で近づく（#361 の do 伊賀2）",
	function()
		-- 窓口 TsukuruShoBamen が作る場面（人物の体と部隊を将の南 30 へ。下忍の体は 0）。部隊の位置が陣
		local seme = params.Kata.SemeHani
		local sho = { x = 230, z = -100, radius = 2, sho = true }
		local here = { x = 230, z = -70 }
		local saki, aite, nerai, handan = Tsuiju.hitoSakiOf(here, { x = 230, z = -70 }, true, 1, { sho }, false, seme)
		expect(aite).toBe(1)
		expect(nerai).toBe("AiteNashi")
		expect(handan.aiteAri).toBe(false)
		chikai(saki.z, sho.z + sho.radius + params.Butai.SemeMaai)
		-- 前の回の場面（人物は味方拠点 (0, 100) の陣、岩爺は五の砦 (230, -100)。配置の値。操作キャラだけを岩爺へ寄せた）:
		-- 人物から 305 で上限 50 の外なので、的に入っていても近づかない（訳は Nashi = 遠い）
		local toi, nashi, nashiNerai, toiHandan = Tsuiju.hitoSakiOf(
			{ x = 0, z = 100 },
			{ x = 0, z = 100 },
			true,
			1,
			{ sho },
			false,
			seme
		)
		expect(nashi).toBe(nil)
		expect(nashiNerai).toBe(nil)
		expect(toiHandan.sho[1].handan).toBe("Nashi")
		chikai(toiHandan.sho[1].kyori, math.sqrt(230 * 230 + 200 * 200))
		chikai(math.sqrt(toi.x * toi.x + (toi.z - 100) * (toi.z - 100)), params.Butai.JinZure)
	end
)

-- 独立した軍団の目標（#197 の本人の依頼 2026-11-24「護衛兵みたいな扱いではなく、一個の軍団として、ストーリーに沿った動きをしてほしい。
-- プレイヤーに付き従う必要はない」）

-- 味方軍が 1 度落とした拠点の表 mikata で、段 danId の人物 hitoId の目標の拠点
local function mokuhyo(danId: string, hitoId: string, mikata: { [string]: boolean }): string?
	local hyo = teigi.gunMokuhyo :: { [string]: Dankai.GunMokuhyo }
	return Tsuiju.mokuhyoKyotenOf(hyo[danId], hitoId, function(kyotenId: string): boolean
		return mikata[kyotenId] == true
	end)
end

local YONIN = { "KariRei", "KariYui", "KariAnne", "KariShion" }

test(
	"独立した軍団の目標は、段ごとに物語の持ち場・救援・進軍の先で、4 人とも全部の段にある（#197 の本人の依頼 2026-11-24）",
	function()
		local hyo = teigi.gunMokuhyo :: { [string]: Dankai.GunMokuhyo }
		-- 全部の段に目標がある（どの段でも止まらない）
		for _, dan in teigi.dan do
			expect(hyo[dan.id] ~= nil).toBe(true)
			for _, hitoId in YONIN do
				expect(mokuhyo(dan.id, hitoId, {}) ~= nil).toBe(true)
			end
		end
		-- 襲来: 味方拠点（令の持ち場）
		for _, hitoId in YONIN do
			expect(mokuhyo("Shurai", hitoId, { MikataKyoten = true })).toBe("MikataKyoten")
			expect(mokuhyo("Shurai", hitoId, {})).toBe("MikataKyoten")
		end
		-- 四の砦（#199）: 助けた令は四の砦へ。落とした瞬間（段が進む前の 1 回）も四の砦のまま。三の砦へは向かわない
		for _, hitoId in YONIN do
			expect(mokuhyo("Yonban", hitoId, {})).toBe("Toride4")
			expect(mokuhyo("Yonban", hitoId, { Toride3 = true })).toBe("Toride4")
			expect(mokuhyo("Yonban", hitoId, { Toride4 = true })).toBe("Toride4")
		end
		-- 救出（#199）: 九の砦・十の砦の順。先に落ちた砦は飛ばして、残った砦へ（助けた紫苑は十の砦の餡音へ、助けた餡音は
		-- 九の砦の紫苑へ）。両方落とした瞬間は、五の門の向こうの十一の砦（門の手前で待つのは Tsuiju.shinroOf）
		for _, hitoId in YONIN do
			expect(mokuhyo("Kyushutsu", hitoId, {})).toBe("Toride9")
			expect(mokuhyo("Kyushutsu", hitoId, { Toride9 = true })).toBe("Toride10")
			expect(mokuhyo("Kyushutsu", hitoId, { Toride10 = true })).toBe("Toride9")
			expect(mokuhyo("Kyushutsu", hitoId, { Toride9 = true, Toride10 = true })).toBe("Toride11")
		end
		local ryoho = { Toride3 = true, Toride4 = true }
		-- 五の砦から先: 4 人そろって、五の砦・六の砦・七の砦・脱出地点の順に、まだ落としていない拠点へ（本人の依頼 2026-11-24
		-- 「脱出につながる敵拠点を順に狙う」）。到達の段が済むと、手前の拠点は並びから外れる
		for _, hitoId in YONIN do
			for _, mikata in { {}, ryoho } do
				expect(mokuhyo("Goban", hitoId, mikata)).toBe("Toride5")
				expect(mokuhyo("GobanGekiha", hitoId, mikata)).toBe("Toride5")
				expect(mokuhyo("Nanaban", hitoId, mikata)).toBe("Toride6")
				expect(mokuhyo("NanabanGekiha", hitoId, mikata)).toBe("Toride7")
				-- 終盤の延長（2026-11-27）: 九の砦・十の砦・十一の砦を順に。罠の将を倒す段は十一の砦（五の門の向こう）
				expect(mokuhyo("Wana", hitoId, mikata)).toBe("Toride9")
				expect(mokuhyo("WanaGekiha", hitoId, mikata)).toBe("Toride11")
				expect(mokuhyo("Dasshutsu", hitoId, mikata)).toBe("DasshutsuChi")
			end
			expect(mokuhyo("Wana", hitoId, { Toride9 = true })).toBe("Toride10")
			expect(mokuhyo("Wana", hitoId, { Toride9 = true, Toride10 = true })).toBe("Toride11")
			expect(mokuhyo("WanaGekiha", hitoId, { Toride11 = true })).toBe("DasshutsuChi")
			expect(mokuhyo("Goban", hitoId, { Toride5 = true })).toBe("Toride6")
			expect(mokuhyo("GobanGekiha", hitoId, { Toride5 = true, Toride6 = true })).toBe("Toride7")
			expect(mokuhyo("Nanaban", hitoId, { Toride6 = true })).toBe("Toride7")
			expect(mokuhyo("Nanaban", hitoId, { Toride6 = true, Toride7 = true })).toBe("Toride9")
			-- 六の砦を落とさずに七の砦へ着いた後は、六の砦へ戻らない
			expect(mokuhyo("NanabanGekiha", hitoId, {})).toBe("Toride7")
			expect(mokuhyo("NanabanGekiha", hitoId, { Toride7 = true })).toBe("Toride9")
		end
		-- アトザは、動き出す脱出の段で、脱出地点から十一の砦へ入って共闘する。十一の砦を味方軍が先に落としていても
		-- 十一の砦（脱出地点から動かないままにしない）
		expect(mokuhyo("Dasshutsu", "Atoza", {})).toBe("Toride11")
		expect(mokuhyo("Dasshutsu", "Atoza", { Toride11 = true })).toBe("Toride11")
		-- 進路（Tsuiju.shinroOf）: 脱出地点にいるアトザは、十一の砦がまだなら砦へ、落ちていれば残った岩爺へ、誰もいなければ砦へ
		local narabiAtoza = Tsuiju.shinroNarabiOf(teigi.gunMokuhyo.Dasshutsu, "Atoza") :: { string }
		expect(narabiAtoza).toEqual({ "Toride11" })
		local ima = { x = 80, z = -930 }
		local ganzi = { { id = "KariGanziGen2", x = 80, z = -750, kotai = false } }
		local function atozaSaki(sunda: boolean, sho: { Tsuiju.ShinroSho }): Tsuiju.Shinro?
			return Tsuiju.shinroOf(ima, { { id = "Toride11", x = 80, z = -750, sunda = sunda } }, sho, {}, nil, 16)
		end
		expect((atozaSaki(false, ganzi) :: Tsuiju.Shinro).id).toBe("Toride11")
		expect(atozaSaki(true, ganzi)).toEqual({ shurui = "Sho", id = "KariGanziGen2", x = 80, z = -750 })
		expect((atozaSaki(true, {}) :: Tsuiju.Shinro).id).toBe("Toride11")
		-- 目標の無い段（全部済んだ後）は nil。呼ぶ側が前の目標のままにする
		expect(Tsuiju.mokuhyoKyotenOf(nil, "KariRei", function()
			return false
		end)).toBe(nil)
		-- 人物ごとの並びを書いていない人物は、段の並び
		expect(
			Tsuiju.mokuhyoKyotenOf({ kyoten = { "A", "B" }, hito = { KariRei = { "B", "A" } } }, "KariYui", function()
				return false
			end)
		).toBe("A")
	end
)

test(
	"目標の持ち場は、拠点の中心をはさんで 4 人が重ならずに並ぶ（付いてくる前に立つ位置と同じ間隔）",
	function()
		local xs = {}
		for ban = 1, 4 do
			local x, z = Tsuiju.mokuhyoIchiOf(100, -200, ban, 4)
			table.insert(xs, x)
			chikai(z, -200)
		end
		for ban = 2, 4 do
			chikai(xs[ban] - xs[ban - 1], params.TachiKankaku)
		end
		-- 中心をはさんで左右に同じだけ
		chikai(xs[1] + xs[4], 200)
		-- 4 人の部隊の持ち場は、加勢の範囲（KaseiHani）の中に収まる（同じ敵の部隊へそろって向かえる）
		expect(xs[4] - xs[1] < params.Butai.KaseiHani).toBe(true)
	end
)

-- 独立した軍団の進路（本人の依頼 2026-11-24「脱出につながる敵拠点を順に狙う。途中で交戦可能な敵将がいれば足を止めて戦い、
-- 撃破または撤退後には再進軍。閉門なら手前で待機。最終拠点を取っても岩爺等の生存敵将がいれば棒立ちにならない」）

local shinro = params.Shinro
-- 伊賀2 の新しい配置の五の砦から先（区画の中心からの位置。Haichi.luau の shikenMejirushi と同じ値）
local GO = { id = "Toride5", x = 230, z = -100 }
local ROKU = { id = "Toride6", x = 100, z = -290 }
local NANA = { id = "Toride7", x = -120, z = -370 }
local DASSHUTSU = { id = "DasshutsuChi", x = -120, z = -560 }
local MON3 = { x = 100, z = -200 }
local MON4 = { x = -120, z = -470 }

local function narabi(sunda: { [string]: boolean }, ...: { id: string, x: number, z: number }): { Tsuiju.ShinroKyoten }
	local result: { Tsuiju.ShinroKyoten } = {}
	for _, each in { ... } do
		table.insert(result, { id = each.id, x = each.x, z = each.z, sunda = sunda[each.id] == true })
	end
	return result
end

test(
	"進路は、並びの先頭から、まだ落としていない拠点（門が開いていれば先の砦へ進む）",
	function()
		local ima = { x = 230, z = -60 }
		local saki = Tsuiju.shinroOf(ima, narabi({}, GO, ROKU, NANA, DASSHUTSU), {}, { MON3, MON4 }, nil, shinro.MonMae)
		expect(saki).toEqual({ shurui = "Kyoten", id = "Toride5", x = 230, z = -100 })
		-- 五の砦を落として三の門が開いていれば、六の砦へ
		saki = Tsuiju.shinroOf(
			ima,
			narabi({ Toride5 = true }, GO, ROKU, NANA, DASSHUTSU),
			{},
			{ MON4 },
			nil,
			shinro.MonMae
		)
		expect(saki).toEqual({ shurui = "Kyoten", id = "Toride6", x = 100, z = -290 })
		-- 並びが空なら nil
		expect(Tsuiju.shinroOf(ima, {}, {}, {}, nil, shinro.MonMae)).toBe(nil)
	end
)

test(
	"次の拠点が閉じた門の向こうで、近くに将がいなければ、門の手前で待つ（門を越えない）",
	function()
		local ima = { x = 230, z = -100 }
		local kyoten = narabi({ Toride5 = true }, GO, ROKU, NANA, DASSHUTSU)
		local saki = Tsuiju.shinroOf(ima, kyoten, {}, { MON3, MON4 }, nil, shinro.MonMae) :: Tsuiju.Shinro
		expect(saki.shurui).toBe("Mon")
		expect(saki.id).toBe(nil)
		-- 三の門の口の正面で、壁の線から MonMae だけ手前（軍のいる側）
		chikai(saki.x, MON3.x)
		chikai(saki.z, MON3.z + shinro.MonMae)
		expect(Tsuiju.hedateKa(ima.z, saki.z, { MON3.z })).toBe(false)
		-- 首領はもっと手前（人物の後ろ）
		local shuryo = Tsuiju.shinroOf(ima, kyoten, {}, { MON3, MON4 }, nil, shinro.ShuryoMonMae) :: Tsuiju.Shinro
		chikai(shuryo.z, MON3.z + shinro.ShuryoMonMae)
		expect(shinro.ShuryoMonMae > shinro.MonMae).toBe(true)
		-- 門の向こう側（南）から北へ向かう軍は、南の側で待つ
		local minami = Tsuiju.shinroOf({ x = 100, z = -290 }, narabi({}, GO), {}, { MON3 }, nil, shinro.MonMae) :: Tsuiju.Shinro
		chikai(minami.z, MON3.z - shinro.MonMae)
		-- 閉じた門が 2 つ挟まっていれば、軍に近い方の門の手前
		local futatsu = Tsuiju.shinroOf(ima, narabi({}, DASSHUTSU), {}, { MON4, MON3 }, nil, shinro.MonMae) :: Tsuiju.Shinro
		chikai(futatsu.x, MON3.x)
		chikai(futatsu.z, MON3.z + shinro.MonMae)
		-- 遠くの将（OiHani の外）と、門の向こうの将は相手にせず、門の手前で待つ
		local tooi = {
			{ id = "KariOite1", x = 0, z = 350, kotai = false },
			{ id = "KariGanziAto", x = -120, z = -370, kotai = true },
		}
		saki = Tsuiju.shinroOf(ima, kyoten, tooi, { MON3, MON4 }, nil, shinro.MonMae) :: Tsuiju.Shinro
		expect(saki.shurui).toBe("Mon")
	end
)

test(
	"砦を落としても、門の同じ側に生きている将が残っていれば、門の前に立たずに将へ向かう（個体が出ていなくても）",
	function()
		-- 五の砦を落として三の門の手前で待っていた軍。岩爺と上忍 2 人が五の砦に出た
		local ima = { x = 100, z = MON3.z + shinro.MonMae }
		local kyoten = narabi({ Toride5 = true }, GO, ROKU, NANA, DASSHUTSU)
		local sho = {
			{ id = "KariGanzi", x = 230, z = -100, kotai = false },
			{ id = "KariGoei1", x = 250, z = -90, kotai = false },
		}
		local saki = Tsuiju.shinroOf(ima, kyoten, sho, { MON3, MON4 }, nil, shinro.MonMae)
		expect(saki).toEqual({ shurui = "Sho", id = "KariGanzi", x = 230, z = -100 })
		-- 門の手前から五の砦の中心まで届く広さ
		expect(math.sqrt((230 - ima.x) ^ 2 + (-100 - ima.z) ^ 2) < shinro.OiHani).toBe(true)
		-- 七の砦（最後の砦）を落とした後も同じ。最後の門が閉じていて、岩爺たちが残っていれば向かう
		local nana = narabi({ Toride7 = true }, NANA, DASSHUTSU)
		local ato = { { id = "KariGanziAto", x = -100, z = -350, kotai = true } }
		saki = Tsuiju.shinroOf({ x = -120, z = -454 }, nana, ato, { MON4 }, nil, shinro.MonMae)
		expect(saki).toEqual({ shurui = "Sho", id = "KariGanziAto", x = -100, z = -350 })
		-- 並びを全部落としていて（門の向こうの拠点も無い）将が残っていれば、将へ
		saki = Tsuiju.shinroOf({ x = -120, z = -380 }, narabi({ Toride7 = true }, NANA), ato, {}, nil, shinro.MonMae)
		expect(saki).toEqual({ shurui = "Sho", id = "KariGanziAto", x = -100, z = -350 })
		-- 将がいなくなれば、並びの先頭の拠点にとどまる
		saki = Tsuiju.shinroOf({ x = -120, z = -380 }, narabi({ Toride7 = true }, NANA), {}, {}, nil, shinro.MonMae)
		expect(saki).toEqual({ shurui = "Kyoten", id = "Toride7", x = -120, z = -370 })
	end
)

test(
	"進軍の途中でも、個体として出ている将が近くにいれば足を止めて向かい、倒れるか退けば再進軍する",
	function()
		local ima = { x = 230, z = -20 }
		local kyoten = narabi({}, GO, ROKU, NANA, DASSHUTSU)
		local chikaku = { id = "KariOite1", x = 230, z = -20 + shinro.ShoHani - 1, kotai = true }
		local saki = Tsuiju.shinroOf(ima, kyoten, { chikaku }, { MON3, MON4 }, nil, shinro.MonMae)
		expect(saki).toEqual({ shurui = "Sho", id = "KariOite1", x = chikaku.x, z = chikaku.z })
		-- 個体が出ていない将（データだけ）と、範囲の外の将では止まらない
		local data = { id = "KariOite1", x = chikaku.x, z = chikaku.z, kotai = false }
		saki = Tsuiju.shinroOf(ima, kyoten, { data }, { MON3, MON4 }, nil, shinro.MonMae)
		expect((saki :: Tsuiju.Shinro).id).toBe("Toride5")
		local soto = { id = "KariOite1", x = 230, z = -20 + shinro.ShoHani + 1, kotai = true }
		saki = Tsuiju.shinroOf(ima, kyoten, { soto }, { MON3, MON4 }, nil, shinro.MonMae)
		expect((saki :: Tsuiju.Shinro).id).toBe("Toride5")
		-- 向かっていた将は、範囲を KirikaeSa だけ広げて見る（縁で行ったり来たりしない）。それより離れれば再進軍
		saki = Tsuiju.shinroOf(ima, kyoten, { soto }, { MON3, MON4 }, "KariOite1", shinro.MonMae)
		expect((saki :: Tsuiju.Shinro).id).toBe("KariOite1")
		local hanareta = { id = "KariOite1", x = 230, z = -20 + shinro.ShoHani + shinro.KirikaeSa + 1, kotai = true }
		saki = Tsuiju.shinroOf(ima, kyoten, { hanareta }, { MON3, MON4 }, "KariOite1", shinro.MonMae)
		expect((saki :: Tsuiju.Shinro).id).toBe("Toride5")
		-- 将が倒れた（一覧から消えた）ら、次の見直しで拠点へ
		saki = Tsuiju.shinroOf(ima, kyoten, {}, { MON3, MON4 }, "KariOite1", shinro.MonMae)
		expect((saki :: Tsuiju.Shinro).id).toBe("Toride5")
		-- 閉じた門の向こうの将は、近くても相手にしない
		local mukou = { id = "KariGanziAto", x = 100, z = MON3.z - 5, kotai = true }
		saki = Tsuiju.shinroOf({ x = 100, z = MON3.z + 5 }, kyoten, { mukou }, { MON3 }, nil, shinro.MonMae)
		expect((saki :: Tsuiju.Shinro).id).toBe("Toride5")
		-- 2 人いれば近い方。前の将との差が KirikaeSa より小さければ前の将のまま
		local a = { id = "A", x = ima.x + 20, z = ima.z, kotai = true }
		local b = { id = "B", x = ima.x - 20 + shinro.KirikaeSa / 2, z = ima.z, kotai = true }
		expect((Tsuiju.shinroOf(ima, kyoten, { a, b }, {}, nil, shinro.MonMae) :: Tsuiju.Shinro).id).toBe("B")
		expect((Tsuiju.shinroOf(ima, kyoten, { a, b }, {}, "A", shinro.MonMae) :: Tsuiju.Shinro).id).toBe("A")
		local c = { id = "C", x = ima.x + 20 - shinro.KirikaeSa - 1, z = ima.z, kotai = true }
		expect((Tsuiju.shinroOf(ima, kyoten, { a, c }, {}, "A", shinro.MonMae) :: Tsuiju.Shinro).id).toBe("C")
	end
)

test(
	"進路の並びは、人物は人物ごとの並び（無ければ段の並び）、首領は首領の並び（無ければ段の並び）",
	function()
		local hyo = teigi.gunMokuhyo :: { [string]: Dankai.GunMokuhyo }
		expect(Tsuiju.shinroNarabiOf(nil, "KariRei")).toBe(nil)
		-- 人物ごとの並びを書いているのは、脱出の段のアトザだけ（#199 で、救出の段の 4 人の受け持ちを外した）
		expect(Tsuiju.shinroNarabiOf(hyo.Shurai, "KariRei")).toEqual({ "MikataKyoten" })
		expect(Tsuiju.shinroNarabiOf(hyo.Kyushutsu, "KariRei")).toEqual({
			"Toride9",
			"Toride10",
			"Toride11",
			"DasshutsuChi",
		})
		expect(Tsuiju.shinroNarabiOf(hyo.Goban, "KariRei")).toEqual({
			"Toride5",
			"Toride6",
			"Toride7",
			"Toride9",
			"Toride10",
			"Toride11",
			"DasshutsuChi",
		})
		expect(Tsuiju.shinroNarabiOf(hyo.Dasshutsu, "Atoza")).toEqual({ "Toride11" })
		expect(Tsuiju.shinroNarabiOf(hyo.Dasshutsu, "KariRei")).toEqual({ "DasshutsuChi" })
		-- ハヤテは、襲来の段は陣から一の砦・二の砦を順に攻めて味方拠点へ。ほかの段は 4 人と同じ並び
		expect(Tsuiju.shinroNarabiOf(hyo.Shurai, nil)).toEqual({ "Toride1", "Toride2", "MikataKyoten" })
		expect(Tsuiju.shinroNarabiOf(hyo.Yonban, nil)).toEqual({ "Toride4" })
		expect(Tsuiju.shinroNarabiOf(hyo.Kyushutsu, nil)).toEqual({ "Toride9", "Toride10", "Toride11", "DasshutsuChi" })
		expect(Tsuiju.shinroNarabiOf(hyo.Nanaban, nil)).toEqual({
			"Toride6",
			"Toride7",
			"Toride9",
			"Toride10",
			"Toride11",
			"DasshutsuChi",
		})
	end
)

test(
	"進路の持ち場は、拠点と門の手前では 4 人が横に並び、将へ向かう間は将の位置",
	function()
		local xs = {}
		for ban = 1, 4 do
			local x, z = Tsuiju.shinroIchiOf({ shurui = "Mon", x = 100, z = -184 }, ban, 4)
			table.insert(xs, x)
			chikai(z, -184)
		end
		chikai(xs[1] + xs[4], 200)
		-- 門の口の幅（Haichi.luau の haba 40）の中に収まる
		expect(xs[4] - xs[1] < 40).toBe(true)
		local x, z = Tsuiju.shinroIchiOf({ shurui = "Sho", id = "KariGanzi", x = 12, z = 34 }, 3, 4)
		expect({ x, z }).toEqual({ 12, 34 })
	end
)

test(
	"人物の歩く速さは刃が基準。結と餡音は刃と同じ、令と紫苑は少し遅い。部隊も同じ速さで進む",
	function()
		local jin = Config.Stats.Characters.Jin.WalkSpeed
		expect(Tsuiju.speedOf("KariYui")).toBe(jin)
		expect(Tsuiju.speedOf("KariAnne")).toBe(jin)
		expect(Tsuiju.speedOf("KariRei") < jin).toBe(true)
		expect(Tsuiju.speedOf("KariShion")).toBe(Tsuiju.speedOf("KariRei"))
		-- 「少し」。刃の 9 割より速い
		expect(Tsuiju.speedOf("KariRei") >= jin * 0.9).toBe(true)
		for _, hitoId in YONIN do
			expect(Tsuiju.butaiSpeedOf(hitoId)).toBe(Tsuiju.speedOf(hitoId))
			-- 部隊の下忍の個体（KotaiSpeed）は、部隊のデータに置いていかれない
			expect(params.Butai.KotaiSpeed >= Tsuiju.butaiSpeedOf(hitoId)).toBe(true)
		end
		-- 表に無い人物は今までの値
		expect(Tsuiju.speedOf("Dareka")).toBe(params.WalkSpeed)
		expect(Tsuiju.butaiSpeedOf("Dareka")).toBe(params.Butai.Speed)
	end
)

test("首領の範囲の中心は、歩く速さの分だけ進み、行き過ぎない", function()
	local saki = Tsuiju.susumuIchiOf({ x = 0, z = 0 }, { x = 30, z = 40 }, 20, 0.5)
	chikai(saki.x, 6)
	chikai(saki.z, 8)
	expect(Tsuiju.susumuIchiOf({ x = 0, z = 0 }, { x = 3, z = 4 }, 20, 0.5)).toEqual({ x = 3, z = 4 })
	expect(Tsuiju.susumuIchiOf({ x = 1, z = 2 }, { x = 1, z = 2 }, 20, 0.5)).toEqual({ x = 1, z = 2 })
	expect(Tsuiju.susumuIchiOf({ x = 0, z = 0 }, { x = 10, z = 0 }, 20, 0)).toEqual({ x = 0, z = 0 })
end)

test(
	"囲まれている人物の部隊は、割合を置くと助けられる前は兵数も下限で止まり、助けた後は下限なし。今の割合 0 は下限なし（#159 の do 2）",
	function()
		-- 今の値は 0（2026-11-27 夜に 0.5 から戻した。下限なし）。仕組みは割合 0.5 を置いて確かめる
		local moto = params.Kakomare.HeisuKagenRate
		expect(moto).toBe(0)
		expect(Tsuiju.heisuKagenOf(true, false)).toBe(0)
		params.Kakomare.HeisuKagenRate = 0.5
		local kagen = math.floor(params.Butai.Heisu * params.Kakomare.HeisuKagenRate)
		expect(kagen > 0 and kagen < params.Butai.Heisu).toBe(true)
		expect(Tsuiju.heisuKagenOf(true, false)).toBe(kagen)
		expect(Tsuiju.heisuKagenOf(true, true)).toBe(0)
		expect(Tsuiju.heisuKagenOf(false, false)).toBe(0)
		expect(Tsuiju.heisuKagenOf(nil, false)).toBe(0)
		-- 下限より下へは減らない。下限より上の減りはそのまま。もう下限以下の部隊は減りも増えもしない
		expect(Butai.kagenDeTomeru(40, 37, kagen)).toBe(37)
		expect(Butai.kagenDeTomeru(kagen + 2, kagen - 5, kagen)).toBe(kagen)
		expect(Butai.kagenDeTomeru(kagen, 0, kagen)).toBe(kagen)
		expect(Butai.kagenDeTomeru(kagen - 3, 0, kagen)).toBe(kagen - 3)
		-- 増える変化と、下限なし（nil・0）はそのまま
		expect(Butai.kagenDeTomeru(10, 15, kagen)).toBe(15)
		expect(Butai.kagenDeTomeru(10, 0, nil)).toBe(0)
		expect(Butai.kagenDeTomeru(10, 0, 0)).toBe(0)
		-- 割合が 1 を超えても、下限は Butai の Heisu まで
		params.Kakomare.HeisuKagenRate = 2
		expect(Tsuiju.heisuKagenOf(true, false)).toBe(params.Butai.Heisu)
		params.Kakomare.HeisuKagenRate = moto
		expect(Tsuiju.heisuKagenOf(true, false)).toBe(0)
	end
)

test(
	"型で戦う人物は Kata 節の Kojin か MikataKojin に ID のある人物だけで、無双乱舞の型は出さない。アトザは伊賀1 と同じ型（#206）",
	function()
		local ids = {}
		for _, entry in Tsuiju.kataListOf("Atoza") do
			table.insert(ids, entry.id)
		end
		-- 伊賀1 の首領のアトザの型（Kata 節の Kojin の Atoza）から、逢魔刻（無双乱舞）を除いた 5 つ
		expect(ids).toEqual({ "AtozaHarai", "AtozaJiwari", "AtozaKachiage", "AtozaShogeki", "AtozaTataki" })
		for id in Config.Kata.Kojin.Atoza do
			if id ~= "AtozaOmagatoki" then
				expect(table.find(ids, id) ~= nil).toBe(true)
			end
		end
		expect(Tsuiju.kataMotsuka("Atoza")).toBe(true)
		-- 型の無い ID は空（単発の攻撃のまま）
		expect(Tsuiju.kataListOf("ShikenNanashi")).toEqual({})
		expect(Tsuiju.kataMotsuka("ShikenNanashi")).toBe(false)
		-- 型で戦わない設定は、型を持つ人物も空
		local yameru = table.clone(params)
		yameru.Kata = table.clone(params.Kata)
		yameru.Kata.Suru = false
		expect(Tsuiju.kataListOf("Atoza", nil, yameru)).toEqual({})
	end
)

test(
	"単発の攻撃は将の個体と同じ当て方へ通しても与ダメージが Damage のままで、反応はのけぞり（#215）",
	function()
		-- 当て方（JoninKotaiService.hitKarada）は Stats.damage の倍率 1・防御 0 で与ダメージを決める
		expect(Stats.damage(1, params.Kogeki.Damage, 0)).toBe(params.Kogeki.Damage)
		expect(params.Kogeki.Reaction).toBe("Flinch")
		expect(params.Kogeki.Knockback).toBe(0)
	end
)

test(
	"アトザののけぞりの窓は、付いてくる時（伊賀2）と敵軍の首領の時（伊賀1）で同じ値（首領の窓。#215）",
	function()
		-- 伊賀1: アトザは敵軍の首領（JoninService が shuryo = true で個体を作り、Hirumi.madoOf(true) を引く）
		local iga1 = Stages.get("Iga1")
		expect(iga1 ~= nil and iga1.shuryo.tekigun == "Atoza").toBe(true)
		local shuryoNoMado = Hirumi.madoOf(true)
		-- 伊賀2: 人物の欄（キャラクターの定義表の shuryoKaku。Characters.shuryoKakuKa）から同じ関数で引く
		local mita = 0
		for _, hito in Tsuiju.narabu(teigi.tsuiju) do
			local mado = Hirumi.madoOf(Tsuiju.shuryoKakuKa(hito.teigi))
			if hito.id == "Atoza" then
				mita += 1
				expect(Tsuiju.shuryoKakuKa(hito.teigi)).toBe(true)
				expect(mado).toBe(shuryoNoMado)
				expect(mado).toBe(Config.Hirumi.Shuryo)
			else
				-- 令・結・餡音・紫苑は上忍の窓のまま
				expect(Tsuiju.shuryoKakuKa(hito.teigi)).toBe(false)
				expect(mado).toBe(Config.Hirumi.Jonin)
			end
		end
		expect(mita).toBe(1)
		-- 欄は段の表の tsuiju でなく、キャラクターの定義表にある（#243。部隊の将の Jonin.shuryoKakuKa と同じ源）
		expect(Characters.shuryoKakuKa("Atoza")).toBe(true)
		for _, item in teigi.tsuiju :: { Dankai.Tsuiju } do
			expect((item :: any).shuryoKaku).toBe(nil)
		end
	end
)

test("アトザの型の威力と速さは伊賀1 の首領の値で、武器は右手の棍棒（#206）", function()
	expect(Tsuiju.kataKogekiOf("Atoza")).toBe(Config.Stats.Shuryo.Attack)
	expect(Tsuiju.kataHayasaOf("Atoza")).toBe(Config.Stats.Shuryo.AttackSpeed)
	expect(params.Kata.Buki.Atoza).toBe(true)
	expect(Characters.teBukiOf("Atoza")).toBe("Club")
	-- 書いていない人物は、単発の攻撃の Damage と同じ攻撃力と、速さ 1
	expect(Tsuiju.kataKogekiOf("ShikenNanashi")).toBe(params.Kogeki.Damage)
	expect(Tsuiju.kataHayasaOf("ShikenNanashi")).toBe(1)
end)

test(
	"型を選ぶ相手は、体の縁まで Nerau 以内で一番近い相手（同じ距離は先の番号）",
	function()
		local nerau = params.Kata.Nerau
		expect(Tsuiju.kataAiteOf(0, 0, {})).toBe(nil)
		expect(Tsuiju.kataAiteOf(0, 0, { { x = nerau + 1.1, z = 0, radius = 1 } })).toBe(nil)
		local ban, kyori = Tsuiju.kataAiteOf(0, 0, { { x = nerau + 1, z = 0, radius = 1 } })
		expect(ban).toBe(1)
		chikai(kyori, nerau)
		local mato = { { x = 20, z = 0, radius = 1 }, { x = 0, z = 8, radius = 1 }, { x = -8, z = 0, radius = 1 } }
		local ban2, kyori2 = Tsuiju.kataAiteOf(0, 0, mato)
		expect(ban2).toBe(2)
		chikai(kyori2, 7)
		-- 体が重なる相手は距離 0
		local ban3, kyori3 = Tsuiju.kataAiteOf(0, 0, { { x = 0.5, z = 0, radius = 2 } })
		expect(ban3).toBe(1)
		expect(kyori3).toBe(0)
	end
)

test(
	"型の当たりは敵軍の将へ小さい威力のままで、残りの体力を 1 より下へ減らさない（とどめはプレイヤー。#197・#206・#207）",
	function()
		local ryo = params.Shinro.ShoDamage
		expect(Tsuiju.shoHeDamageOf(1500, ryo)).toBe(ryo)
		expect(Tsuiju.shoHeDamageOf(ryo + 1, ryo)).toBe(ryo)
		expect(Tsuiju.shoHeDamageOf(ryo, ryo)).toBe(ryo - 1)
		expect(Tsuiju.shoHeDamageOf(2, ryo)).toBe(1)
		expect(Tsuiju.shoHeDamageOf(1, ryo)).toBe(0)
		expect(Tsuiju.shoHeDamageOf(0.5, ryo)).toBe(0)
		expect(Tsuiju.shoHeDamageOf(0, ryo)).toBe(0)
		-- 型の威力（首領の攻撃力 × 2 など）を将へは渡さない: 渡すのはいつも ShoDamage 以下
		expect(Tsuiju.shoHeDamageOf(1500, ryo) <= ryo).toBe(true)
	end
)

test(
	"とどめを刺さない側（人物の型・単発の攻撃・人物の部隊の下忍）の威力は、受け口の軽減と下限を通しても将を倒さない（#214）",
	function()
		-- 受け口（Jonin.damageOf）と同じ計算: 防御で軽減し（下限は MinDamage）、今の体力で切る
		local function nokori(health: number, damage: number, defense: number): number
			local ryo = Tsuiju.shoHeDamageOf(health, damage)
			if ryo <= 0 then
				return health
			end
			return health - math.min(Stats.damage(1, ryo, defense), health)
		end
		-- 下限が 1 を超えると、体力 1〜2 の将に下限の威力が入って倒れる
		expect(Config.Stats.MinDamage <= 1).toBe(true)
		local tairyokuList = { 0.25, 1, 1.0001, 1.5, 1.999, 2, 2.6, 3, 3.5, 4, 7.25, 600, 1500 }
		for _, damage in { params.Shinro.ShoDamage, params.Shinro.GoeiHeiShoDamage } do
			for _, defense in { 0, 12, 14.4, 200 } do
				for _, health in tairyokuList do
					local ato = nokori(health, damage, defense)
					-- 倒れない
					expect(ato > 0).toBe(true)
					-- 減らしすぎない（渡す威力はいつもの小さい威力まで）
					expect(health - ato <= math.max(damage, Config.Stats.MinDamage)).toBe(true)
					-- 体力 2 以上からは 1 より下へ行かない。もう 1 以下なら減らない
					if health >= 2 then
						expect(ato >= 1).toBe(true)
					elseif health <= 1 then
						expect(ato).toBe(health)
					end
				end
				-- 打ち続けても倒れない（体力 20 から 100 回）
				local health = 20
				for _ = 1, 100 do
					health = nokori(health, damage, defense)
				end
				expect(health > 0).toBe(true)
				expect(health <= 1).toBe(true)
			end
		end
	end
)

test(
	"型で戦う人物は、陣から広い距離（Kata の SemeHani）の敵へ自分から近づく（#207）",
	function()
		local butai = params.Butai
		local seme = params.Kata.SemeHani
		expect(seme > butai.SemeHani).toBe(true)
		local toi = { { x = butai.SemeHani + 10, z = 0, radius = 1 } }
		-- 単発の攻撃の人物は近づかない（陣の自分の位置）
		local _, aite = Tsuiju.hitoSakiOf({ x = 0, z = 0 }, { x = 0, z = 0 }, true, 1, toi, false)
		expect(aite).toBe(nil)
		-- 型で戦う人物は近づく
		local saki, aite2 = Tsuiju.hitoSakiOf({ x = 0, z = 0 }, { x = 0, z = 0 }, true, 1, toi, false, seme)
		expect(aite2).toBe(1)
		chikai(saki.x, butai.SemeHani + 10 - 1 - butai.SemeMaai)
		-- 瀕死の間は近づかない
		local _, aite3 = Tsuiju.hitoSakiOf({ x = 0, z = 0 }, { x = 0, z = 0 }, true, 1, toi, true, seme)
		expect(aite3).toBe(nil)
	end
)

test(
	"令・結・餡音・紫苑は人物ごとに、通常の 2 段（続き）と範囲のあるチャージを持ち、ハヤテ並みに広く当たる（#207）",
	function()
		local ActionState = require("./ActionState")
		local Kata = require("./Kata")
		local HitShape = require("./HitShape")
		for _, id in { "KariRei", "KariYui", "KariAnne", "KariShion" } do
			local entries = Tsuiju.kataListOf(id)
			expect(#entries).toBe(3)
			expect(Tsuiju.kataMotsuka(id)).toBe(true)
			-- 敵軍の将の型の入れ物（Kata 節の Kojin）には置かない（はめ抜けの無双などの決まりを掛けない）。味方の人物の入れ物
			-- （Kata 節の MikataKojin）に置き、上忍の個体と同じ口（Kata.listOf）から読む（#332）
			expect((Config.Kata.Kojin :: any)[id]).toBe(nil)
			expect((Config.Kata.MikataKojin :: any)[id] ~= nil).toBe(true)
			local tsujo, tsuzuki, charge = 0, 0, 0
			for _, entry in entries do
				local def = entry.def
				expect(def.MusouHatsudo).toBe(nil)
				-- 秒は書いたまま（モーションの長さと当たる時刻を合わせる）
				expect(def.Tosoku).toBe(true)
				expect(#def.Hits >= 1).toBe(true)
				local shape = HitShape.fromDef(def.Hits[1].Shape, Config.Hitbox.Height)
				if def.Charge then
					charge += 1
					-- チャージは全周で、単発の攻撃の届き（Todoku 7）より広く、吹き飛ばす
					expect(shape.kind).toBe("Ring")
					expect((shape :: any).outer >= 10).toBe(true)
					expect(def.Hits[1].Futtobi).toBe(true)
					expect(def.Machi ~= nil and def.Weight > 0).toBe(true)
				elseif def.Weight > 0 then
					tsujo += 1
					-- 通常の 1 段目は続きを持ち、続きは同じ人物の型で、1 段目の間合いから届く
					local tsugi = Tsuiju.kataTsugiOf(id, def, def.Maai)
					expect(tsugi ~= nil).toBe(true)
					expect((tsugi :: Kata.Entry).def.Weight).toBe(0)
					expect(def.Hits[1].Futtobi).toBe(nil)
				else
					tsuzuki += 1
					expect(Tsuiju.kataTsugiOf(id, def, 0)).toBe(nil)
				end
				-- 型 1 つは 2 秒より短い（前の単発の攻撃の間隔 2 秒より間が空かない）
				expect(ActionState.duration(Kata.timelineOf(def, Tsuiju.kataHayasaOf(id))) < 2).toBe(true)
			end
			expect({ tsujo, tsuzuki, charge }).toEqual({ 1, 1, 1 })
			-- 続きの型は、間合いの外なら出さない
			for _, entry in entries do
				if entry.def.Tsugi then
					expect(Tsuiju.kataTsugiOf(id, entry.def, 99)).toBe(nil)
				end
			end
			-- 攻撃力は単発の攻撃の Damage と同じ（1 撃の強さは上げず、当たる数と頻度で増やす）
			expect(Tsuiju.kataKogekiOf(id)).toBe(params.Kogeki.Damage)
			expect(Tsuiju.kataHayasaOf(id)).toBe(1)
		end
		-- 型を選ぶ相手を探す距離と近づく距離は、単発の攻撃（Hani 9・SemeHani 16）より広い
		expect(params.Kata.Nerau > params.Kogeki.Hani).toBe(true)
		expect(params.Kata.SemeHani > params.Butai.SemeHani).toBe(true)
	end
)

test(
	"結の型は扇形の広い花吹雪で、チャージは咲耶の乱舞と同じ半径 20 の全周（#208）",
	function()
		local HitShape = require("./HitShape")
		local yui = (Config.Kata.MikataKojin :: any).KariYui
		local aogi = HitShape.fromDef(yui.YuiAogi.Hits[1].Shape, Config.Hitbox.Height) :: any
		local kaeshi = HitShape.fromDef(yui.YuiKaeshi.Hits[1].Shape, Config.Hitbox.Height) :: any
		local hana = HitShape.fromDef(yui.YuiHanafubuki.Hits[1].Shape, Config.Hitbox.Height) :: any
		expect({ aogi.kind, kaeshi.kind, hana.kind }).toEqual({ "Sector", "Sector", "Ring" })
		-- 前方の扇形で半径 15〜20、全周は半径 20 前後（#208 の PM判断の目安）
		expect(aogi.radius >= 15 and aogi.radius <= 20).toBe(true)
		expect(kaeshi.radius >= 15 and kaeshi.radius <= 20).toBe(true)
		expect(hana.outer).toBe(20)
		local sakuya = ((Config.Kata.Kojin :: any).KariSakuya.SakuyaRanbu.Hits[1].Shape) :: any
		expect(hana.outer).toBe(sakuya.Radius)
	end
)
