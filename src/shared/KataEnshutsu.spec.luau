--!strict
local ActionState = require("./ActionState")
local Config = require("./Config")
local Kata = require("./Kata")
local KataEnshutsu = require("./KataEnshutsu")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local function chikai(a: number, b: number)
	expect(math.abs(a - b) < 1e-6).toBe(true)
end

local KOJIN = Config.Kata.Kojin :: { [string]: { [string]: Config.KataDef } }
local SAKUYA = KOJIN.KariSakuya.SakuyaRanbu
local KOHAKU = KOJIN.KariKohaku.KohakuRanbu
local GANZI = KOJIN.KariGanzi.GanziShikkoku
local JUTSU = Config.Kata.Kari.Kata.Ganzi.KariGanziJutsu

-- 伊賀3 の甲賀の敵将 5 人（#294〜#298）。キャラクター ID → 人物
local KOGA = { KariOto = "Oto", KariUka = "Uka", KariOen = "Oen", KariKogaBan2 = "Konga", KariKogaBan4 = "Izuna" }

test(
	"見た目のある型は、伊賀2 の岩爺・咲耶・狐白の無双と岩爺の術、狐白の通常 3 段と抜き打ち（#431）、伊賀4 の孫市（#469）・弁天（#488〜#490）・凪紗（#470）・イチヤ（#486 #487 #470 の乱舞）・久遠・瀬織（#471）と、伊賀3 の甲賀の敵将 5 人の型だけ（#194 の本人の依頼 2026-11-24、#294〜#298）。後半の別の個体も同じ表を引く",
	function()
		local aru: { string } = {}
		local mita: { [any]: boolean } = {}
		local function miru(hyo: { [string]: Config.KataDef })
			for id, def in hyo do
				if def.Enshutsu and not mita[def] then
					mita[def] = true
					table.insert(aru, `{id}:{def.Enshutsu.Kind}`)
				end
			end
		end
		miru(Config.Kata.Jonin)
		miru(Config.Kata.Shuryo)
		for id, hyo in KOJIN do
			if not KOGA[id] then
				miru(hyo)
			end
		end
		for _, hyo in Config.Kata.Kari.Kata :: { [string]: { [string]: Config.KataDef } } do
			miru(hyo)
		end
		table.sort(aru)
		expect(aru).toEqual({
			-- 弁天の通常 3 段（#488。描き手は src/client/KataEgaku/Benten.luau、検査は BentenEnshutsu.spec.luau）
			"BentenBachi:BentenBachi",
			-- 弁天のチャージ（#489）
			"BentenGenha:BentenGenha",
			"BentenKaeshi:BentenKaeshi",
			-- 弁天の乱舞（#490）
			"BentenRanbu:BentenRanbu",
			"BentenTsurune:BentenTsurune",
			-- 岩爺の通常 3 段（#429。描き手は KataEgaku/Ganzi。決まりは GanziEnshutsu.spec.luau）
			"GanziHarai:GanziHarai",
			"GanziKaeshi:GanziKaeshi",
			"GanziKatsu:GanziKatsu",
			"GanziShikkoku:Shikkoku",
			-- イチヤの通常 3 段（#486。描き手は src/client/KataEgaku/Ichiya.luau、検査は IchiyaEnshutsu.spec.luau）
			"IchiyaHane:IchiyaHane",
			"IchiyaHarai:IchiyaHarai",
			"IchiyaHitofude:IchiyaHitofude",
			-- イチヤのチャージ（#487。書いた字は判定の Mitame の Moji で飛ぶ）と乱舞（#470）
			"IchiyaOmoji:IchiyaOmoji",
			"IchiyaRanbu:IchiyaRanbu",
			"KariGanziJutsu:Genjutsu",
			"KohakuIai:KohakuIai",
			"KohakuKesa:KohakuKesa",
			"KohakuNagi:KohakuNagi",
			"KohakuOroshi:KohakuOroshi",
			"KohakuRanbu:Zangeki",
			-- 久遠の通常 3 段・鬼火の輪・乱舞（#471。描き手は src/client/KataEgaku/Kuon.luau、検査は KuonEnshutsu.spec.luau）
			"KuonHarai:KuonHarai",
			"KuonHaze:KuonHaze",
			"KuonOnibiWa:KuonOnibiWa",
			"KuonRanbu:KuonRanbu",
			"KuonTsume:KuonTsume",
			-- 孫市の通常 3 段・込め撃ち・乱舞（#469。描き手は src/client/KataEgaku/Magoichi.luau、検査は MagoichiEnshutsu.spec.luau）
			"MagoichiJudai:MagoichiJudai",
			"MagoichiKomeuchi:MagoichiKomeuchi",
			"MagoichiNicho:MagoichiNicho",
			"MagoichiRanbu:MagoichiRanbu",
			"MagoichiRensha:MagoichiRensha",
			-- 凪紗の通常 3 段・影縫い・乱舞（#470。描き手は src/client/KataEgaku/Nagisa.luau、検査は NagisaEnshutsu.spec.luau）
			"NagisaHarai:NagisaHarai",
			"NagisaKagenui:NagisaKagenui",
			"NagisaMakiuchi:NagisaMakiuchi",
			"NagisaRanbu:NagisaRanbu",
			"NagisaUchi:NagisaUchi",
			-- 咲耶の通常 3 段（#430。描き手は src/client/KataEgaku/Sakuya.luau、検査は SakuyaEnshutsu.spec.luau）
			"SakuyaKaeshi:SakuyaKaeshi",
			"SakuyaRanbu:Shuriken",
			"SakuyaTobi:SakuyaTobi",
			"SakuyaUchi:SakuyaUchi",
			-- 瀬織の通常 3 段・祓え打ち・呪いの釘・乱舞（#471。描き手は src/client/KataEgaku/Seori.luau、検査は SeoriEnshutsu.spec.luau）
			"SeoriHarae:SeoriHarae",
			"SeoriKugi:SeoriKugi",
			"SeoriKuiuchi:SeoriKuiuchi",
			"SeoriNagi:SeoriNagi",
			"SeoriRanbu:SeoriRanbu",
			"SeoriUchi:SeoriUchi",
		})
		for _, id in { "KariSakuya", "KariKohaku", "KariGanzi" } do
			expect(KOJIN[id .. "Ato"]).toBe(KOJIN[id])
		end
		-- 狐白の表は、伊賀3 の狐白でない者と伊賀4 の副将も引く（#431。通常 3 段と抜き打ちの見た目も同じく出る）
		for _, id in { "KariKohakuJo", "KariKohakuSai" } do
			expect(KOJIN[id]).toBe(KOJIN.KariKohaku)
		end
	end
)

test(
	"見た目を足しても、判定の形・回数・間隔・威力・秒は前のまま（判定・ダメージは維持）",
	function()
		local function hantei(def: Config.KataDef): { any }
			local hit = def.Hits[1]
			local shape = hit.Shape :: any
			return {
				#def.Hits,
				shape.Kind,
				shape.Radius,
				shape.Angle,
				shape.Height,
				hit.Delay or 0,
				hit.Repeat or 1,
				hit.Interval or 0,
				hit.Power,
				def.YobiDosa,
				def.Active,
				def.Recovery,
			}
		end
		expect(hantei(SAKUYA)).toEqual({ 1, "Sector", 20, 360, 8, 0.1, 6, 0.3, 0.4, 2, 1.8, 2 })
		expect(hantei(KOHAKU)).toEqual({ 1, "Sector", 16, 360, 8, 0.1, 6, 0.3, 0.4, 2, 1.8, 2 })
		expect(hantei(GANZI)).toEqual({ 1, "Sector", 20, 360, 10, 0.1, 5, 0.35, 0.5, 2.2, 1.7, 2.1 })
		expect(hantei(JUTSU)).toEqual({ 1, "Sector", 14, 360, 10, 0, 1, 0, 2.2, 1.87, 0.1, 0.73 })
		-- 見た目の大きさの基準は、判定の半径
		expect(KataEnshutsu.hankeiOf(SAKUYA)).toBe(20)
		expect(KataEnshutsu.hankeiOf(KOHAKU)).toBe(16)
		expect(KataEnshutsu.hankeiOf(GANZI)).toBe(20)
		expect(KataEnshutsu.hankeiOf(JUTSU)).toBe(14)
	end
)

test(
	"見た目の値は、色が 0〜255 の 3 つで、当たりの見た目は次の判定までに広がりきる",
	function()
		for _, def in { SAKUYA, KOHAKU, GANZI, JUTSU } do
			local e = def.Enshutsu :: Config.KataEnshutsuDef
			for _, iro in { e.Iro, e.Iro2 } do
				expect(#iro).toBe(3)
				for _, value in iro do
					expect(value >= 0 and value <= 255).toBe(true)
				end
			end
			expect(e.Kazu >= 1).toBe(true)
			expect(e.Nobi > 0 and e.Nokori > 0).toBe(true)
			expect(e.Gamen >= 0 and e.Gamen <= 1).toBe(true)
			local kankaku = def.Hits[1].Interval
			if kankaku then
				expect(e.Nobi < kankaku).toBe(true)
			end
			-- 画面の色は 1 秒より短い（当たりの後の一瞬だけ。予兆を見る間は替えない）
			expect(e.GamenByo < 1).toBe(true)
		end
		-- 無双の締めと術の当たりは、カメラを少し揺らす
		expect((SAKUYA.Enshutsu :: Config.KataEnshutsuDef).Yure > 0).toBe(true)
		-- 画面の色を替えるのは岩爺の 2 つだけ（闇と幻術）
		expect((SAKUYA.Enshutsu :: Config.KataEnshutsuDef).Gamen).toBe(0)
		expect((KOHAKU.Enshutsu :: Config.KataEnshutsuDef).Gamen).toBe(0)
		expect((GANZI.Enshutsu :: Config.KataEnshutsuDef).Gamen > 0).toBe(true)
		expect((JUTSU.Enshutsu :: Config.KataEnshutsuDef).Gamen > 0).toBe(true)
	end
)

test(
	"当たりの見た目は、判定の時刻に出て、判定の半径ちょうどまで広がり、外へは出ない",
	function()
		local e = SAKUYA.Enshutsu :: Config.KataEnshutsuDef
		local hajime, kosa0 = KataEnshutsu.hirogariOf(e, 0)
		expect((hajime :: number) > 0 and (hajime :: number) < 0.5).toBe(true)
		expect(kosa0).toBe(1)
		local saidai = 0
		for step = 0, 100 do
			local hirogari, kosa = KataEnshutsu.hirogariOf(e, KataEnshutsu.nagasaOf(e) * step / 100)
			expect(hirogari ~= nil and kosa ~= nil).toBe(true)
			expect((hirogari :: number) <= 1 + 1e-9).toBe(true)
			expect((kosa :: number) >= 0 and (kosa :: number) <= 1).toBe(true)
			saidai = math.max(saidai, hirogari :: number)
		end
		chikai(saidai, 1)
		local todoita, koi = KataEnshutsu.hirogariOf(e, e.Nobi)
		chikai(todoita :: number, 1)
		expect(koi).toBe(1)
		-- 消えた後と、当たりの前は nil
		expect((KataEnshutsu.hirogariOf(e, KataEnshutsu.nagasaOf(e) + 0.01))).toBe(nil)
		expect((KataEnshutsu.hirogariOf(e, -0.01))).toBe(nil)
		-- 当たりの時刻は、型の判定の時刻（サーバーが判定を出すのと同じ並び）
		local times: { number } = {}
		for index, hit in ActionState.hits(Kata.timelineOf(SAKUYA, 1.44)) do
			times[index] = hit.at
		end
		expect(#times).toBe(6)
		chikai(times[1], 2.1)
		chikai(times[6], 3.6)
		expect(KataEnshutsu.kitaAtari(times, 2.05, 2.12, 0.3)).toEqual({ 1 })
		expect(KataEnshutsu.kitaAtari(times, 2.12, 2.3, 0.3)).toEqual({})
		-- 画面が止まっていた間に 2 つ過ぎたら、遅れの中のものを両方出す
		expect(KataEnshutsu.kitaAtari(times, 2.3, 2.72, 0.5)).toEqual({ 2, 3 })
		expect(KataEnshutsu.kitaAtari(times, 2.3, 2.75, 0.3)).toEqual({ 3 })
		-- 遅れて見え始めた型の古い当たりは出さない
		expect(KataEnshutsu.kitaAtari(times, 0, 3.05, 0.3)).toEqual({ 4 })
	end
)

test(
	"狐白の斬撃の弧は、当たりごとに向きと傾きと高さが替わり、締めは水平のひと回り",
	function()
		local e = KOHAKU.Enshutsu :: Config.KataEnshutsuDef
		local mae: KataEnshutsu.Ko? = nil
		for ban = 1, 5 do
			local ko = KataEnshutsu.koOf(e, ban, 6)
			chikai(ko.hiraki, math.rad(e.Kazu))
			expect(ko.hiraki < math.pi * 2).toBe(true)
			expect(ko.katamuki ~= 0).toBe(true)
			-- 人混みの頭（全高 5 ほど）に隠れない高さ
			expect(ko.takasa > 3 and ko.takasa < 6).toBe(true)
			if mae then
				expect(ko.hajime ~= mae.hajime).toBe(true)
				expect(ko.katamuki).toBe(-mae.katamuki)
			end
			mae = ko
		end
		local shime = KataEnshutsu.koOf(e, 6, 6)
		chikai(shime.hiraki, math.pi * 2)
		expect(shime.katamuki).toBe(0)
	end
)

test(
	"咲耶の手裏剣は、1 回に Kazu 枚が等間隔の放射で、回ごとに半刻みずれ、締めは倍の枚数",
	function()
		local e = SAKUYA.Enshutsu :: Config.KataEnshutsuDef
		local ichi = KataEnshutsu.shurikenMukiOf(e, 1, 6)
		local ni = KataEnshutsu.shurikenMukiOf(e, 2, 6)
		expect(#ichi).toBe(e.Kazu)
		expect(#ni).toBe(e.Kazu)
		local kizami = math.pi * 2 / e.Kazu
		for index = 2, #ichi do
			chikai(ichi[index] - ichi[index - 1], kizami)
		end
		chikai(ni[1] - ichi[1], kizami / 2)
		expect(#KataEnshutsu.shurikenMukiOf(e, 6, 6)).toBe(e.Kazu * 2)
	end
)

test("岩爺の闇の柱は、どれも判定の半径の中に立ち、締めは倍の本数", function()
	local e = GANZI.Enshutsu :: Config.KataEnshutsuDef
	for ban = 1, 5 do
		local list = KataEnshutsu.hashiraOf(e, ban, 5, 20)
		expect(#list).toBe(if ban == 5 then e.Kazu * 2 else e.Kazu)
		for _, ichi in list do
			local kyori = math.sqrt(ichi.x * ichi.x + ichi.z * ichi.z)
			expect(kyori > 20 * 0.25 and kyori < 20 * 0.9).toBe(true)
		end
	end
	-- 回ごとに位置が替わる
	local a = KataEnshutsu.hashiraOf(e, 1, 5, 20)[1]
	local b = KataEnshutsu.hashiraOf(e, 2, 5, 20)[1]
	expect(math.abs(a.x - b.x) + math.abs(a.z - b.z) > 1).toBe(true)
end)

test(
	"岩爺の術の陣は、溜めの 6 割までに判定の半径へ届き、当たりまでその大きさで回り続ける。鬼火は半径の半分より内側を、だんだん速く巡る",
	function()
		local yobi = JUTSU.YobiDosa
		chikai(KataEnshutsu.jinOf(yobi, 0).wa, 0)
		expect(KataEnshutsu.jinOf(yobi, yobi * 0.3).wa < 1).toBe(true)
		chikai(KataEnshutsu.jinOf(yobi, yobi * 0.6).wa, 1)
		chikai(KataEnshutsu.jinOf(yobi, yobi).wa, 1)
		chikai(KataEnshutsu.jinOf(yobi, yobi + 0.5).wa, 1)
		local maeWa, maeKakudo, maeOnibi = -1, -1, -1
		local maeSa = 0
		for step = 0, 20 do
			local t = yobi * step / 20
			local jin = KataEnshutsu.jinOf(yobi, t)
			expect(jin.wa >= maeWa and jin.wa <= 1).toBe(true)
			expect(jin.onibi <= 0.5 + 1e-9 and jin.onibi > 0).toBe(true)
			if step > 0 then
				expect(jin.kakudo > maeKakudo).toBe(true)
				local sa = jin.onibiKakudo - maeOnibi
				expect(sa > maeSa).toBe(true)
				maeSa = sa
			end
			maeWa, maeKakudo, maeOnibi = jin.wa, jin.kakudo, jin.onibiKakudo
		end
	end
)

test(
	"画面の色は、締めの当たりの直後がいちばん強く、近くにいるプレイヤーだけで、すぐ戻る",
	function()
		local e = JUTSU.Enshutsu :: Config.KataEnshutsuDef
		chikai(KataEnshutsu.gamenOf(e, 0, 5, 14), e.Gamen)
		expect(KataEnshutsu.gamenOf(e, e.GamenByo / 2, 5, 14) < e.Gamen / 2).toBe(true)
		expect(KataEnshutsu.gamenOf(e, e.GamenByo, 5, 14)).toBe(0)
		expect(KataEnshutsu.gamenOf(e, -0.1, 5, 14)).toBe(0)
		-- 判定の半径の 1.3 倍より外では替えない
		expect(KataEnshutsu.gamenOf(e, 0, 14 * 1.3 + 0.1, 14)).toBe(0)
		expect(KataEnshutsu.gamenOf(e, 0, 14 * 1.3, 14) > 0).toBe(true)
		-- 替えない型は 0
		expect(KataEnshutsu.gamenOf(SAKUYA.Enshutsu :: Config.KataEnshutsuDef, 0, 1, 20)).toBe(0)
	end
)

test(
	"伊賀3 の甲賀の敵将 5 人の見た目は、種類が人物の名前で始まり（ほかの人物と重ならない）、乱舞には必ず付き、値は決まりの範囲（#294〜#298）",
	function()
		local jonin = Config.Kata.Jonin :: { [string]: Config.KataDef }
		local shurui: { [string]: string } = {}
		for characterId, hito in KOGA do
			-- 上忍の共通の型を写している間（人物の通常の型がまだ無い）は、乱舞の見た目が無くてもよい
			local utsushi = false
			for kataId in KOJIN[characterId] do
				if jonin[kataId] then
					utsushi = true
				end
			end
			for kataId, def in KOJIN[characterId] do
				local label = `{characterId} {kataId}`
				local e = def.Enshutsu
				if not e then
					if def.MusouHatsudo and not utsushi then
						error(`{label} の乱舞に見た目（Enshutsu）が無い`)
					end
					continue
				end
				-- 写した共通の型には付けない
				expect({ label, jonin[kataId] == nil } :: { any }).toEqual({ label, true } :: { any })
				expect({ label, string.sub(e.Kind, 1, #hito) } :: { any }).toEqual({ label, hito } :: { any })
				-- 1 つの種類は 1 つの型だけ（型ごとに描き分ける）
				expect({ label, shurui[e.Kind] } :: { any }).toEqual({ label, nil } :: { any })
				shurui[e.Kind] = kataId
				for _, iro in { e.Iro, e.Iro2 } do
					expect(#iro).toBe(3)
					for _, value in iro do
						expect(value >= 0 and value <= 255).toBe(true)
					end
				end
				expect(e.Kazu >= 1).toBe(true)
				expect(e.Nobi > 0 and e.Nokori > 0).toBe(true)
				expect(e.Gamen >= 0 and e.Gamen <= 1).toBe(true)
				expect(e.GamenByo < 1).toBe(true)
				expect(e.Yure >= 0 and e.Yure <= 0.5).toBe(true)
				-- 続けて当たる型は、当たりの見た目が次の判定までに広がりきる
				local hit = def.Hits[1]
				if hit.Interval and (hit.Repeat or 1) > 1 then
					expect({ label, e.Nobi < hit.Interval } :: { any }).toEqual({ label, true } :: { any })
				end
				-- 見た目の大きさの基準（判定の半径か、前へ届く長さ）が引ける
				expect({ label, KataEnshutsu.hankeiOf(def) ~= nil } :: { any }).toEqual({ label, true } :: { any })
			end
		end
	end
)

test(
	"見た目の大きさの基準は、半径の無い形では前へ届く長さ（箱の Range・直線の Length）",
	function()
		local function kata(shape: any): Config.KataDef
			return {
				Maai = 1,
				Weight = 1,
				YobiDosa = 1,
				Active = 1,
				Recovery = 1,
				Hits = { { Shape = shape, Power = 1, Reaction = "Flinch", Knockback = 0 } },
			} :: any
		end
		expect(KataEnshutsu.hankeiOf(kata({ Kind = "Box", Range = 26, Width = 9 }))).toBe(26)
		expect(KataEnshutsu.hankeiOf(kata({ Kind = "Line", Length = 36, Width = 4, Speed = 70 }))).toBe(36)
		expect(KataEnshutsu.hankeiOf(kata({ Kind = "Ring", Inner = 0, Radius = 20 }))).toBe(20)
		expect(KataEnshutsu.hankeiOf(kata({ Kind = "Sector", Radius = 12, Angle = 90 }))).toBe(12)
	end
)

test(
	"カメラと操作キャラの間に立つ見た目は手前に重なり、横・奥・カメラの後ろは重ならない（#307）",
	function()
		-- カメラは (0, 12)、操作キャラは (0, 0)。北（-z）を向いている
		local function temae(x: number, z: number, haba: number): number
			return KataEnshutsu.temaeOf(0, 12, 0, 0, x, z, haba)
		end
		-- 線の上と、線から haba まで
		expect(temae(0, 4, 3)).toBe(1)
		expect(temae(3, 4, 3)).toBe(1)
		expect(temae(-3, 8, 3)).toBe(1)
		-- haba の 1.5 倍で半分、2 倍から外は 0
		expect(temae(4.5, 4, 3)).toBe(0.5)
		expect(temae(6, 4, 3)).toBe(0)
		expect(temae(-9, 4, 3)).toBe(0)
		-- 操作キャラの足もとまでは手前。その奥（将の側）は重ならない
		expect(temae(0, 0, 3)).toBe(1)
		expect(temae(0, -0.5, 3)).toBe(1)
		expect(temae(0, -0.6, 3)).toBe(0)
		expect(temae(0, -8, 3)).toBe(0)
		-- カメラの後ろ
		expect(temae(0, 12.1, 3)).toBe(0)
		-- カメラが操作キャラの真上（線分の長さ 0）と、幅 0 は 0
		expect(KataEnshutsu.temaeOf(0, 0, 0, 0, 0, 0, 3)).toBe(0)
		expect(temae(0, 4, 0)).toBe(0)
		-- 斜めのカメラでも同じ（カメラ (10, 10) → 操作キャラ (0, 0) の線の上の (5, 5)）
		expect(KataEnshutsu.temaeOf(10, 10, 0, 0, 5, 5, 2)).toBe(1)
		expect(KataEnshutsu.temaeOf(10, 10, 0, 0, 5, -5, 2)).toBe(0)
	end
)
