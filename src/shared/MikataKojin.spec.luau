--!strict
-- 味方の人物（令・結・餡音・紫苑）の型（#207・#208・#332）。人物ごとの型の定義は 1 つだけで、伊賀2 の付いてくる人物
-- （TsuijuService → Tsuiju.kataListOf）と伊賀3 の部隊の将（JoninKotaiService → Kata.listOf）が同じ口から同じ表を読む
local ActionState = require("./ActionState")
local Config = require("./Config")
local Haichi = require("./Haichi")
local Kata = require("./Kata")
local Motions = require("./Motions")
local Stats = require("./Stats")
local TekiGuard = require("./TekiGuard")
local Tsuiju = require("./Tsuiju")
local Ugoki = require("./Ugoki")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local YONIN = { "KariAnne", "KariRei", "KariShion", "KariYui" }
local MIKATA = Config.Kata.MikataKojin :: { [string]: { [string]: Config.KataDef } }
local KOJIN = Config.Kata.Kojin :: { [string]: { [string]: Config.KataDef } }

-- 付いてくる 4 人が出す型（型 ID の順）。口をまとめる前（main c3101c81）の Tsuiju.kataListOf の返り値を書き出したもの。
-- 伊賀2 の 4 人の型 ID・秒・間合い・重み・待ち・判定の形・威力・反応が変わっていないことを、この表で確かめる
local YONIN_MAE: { [string]: { any } } = {
	KariAnne = {
		{
			def = {
				Active = 0.1,
				Hits = {
					{
						Knockback = 10,
						Power = 1.2,
						Reaction = "Flinch",
						Shape = {
							Kind = "Box",
							Range = 9,
							Width = 10,
						},
					},
				},
				Maai = 10,
				Recovery = 0.35,
				Tosoku = true,
				Weight = 0,
				YobiDosa = 0.25,
			},
			id = "AnneHarai",
			shuryo = false,
		},
		{
			def = {
				Active = 0.1,
				Charge = true,
				HajimeMachi = 2,
				Hits = {
					{
						Futtobi = true,
						Knockback = 30,
						Power = 1.6,
						Reaction = "Knockback",
						Shape = {
							Height = 10,
							Inner = 0,
							Kind = "Ring",
							Radius = 12,
						},
					},
				},
				Maai = 12,
				Machi = 6,
				Recovery = 0.6,
				Tosoku = true,
				Weight = 3,
				YobiDosa = 0.6,
			},
			id = "AnneKagenui",
			shuryo = false,
		},
		{
			def = {
				Active = 0.1,
				Hits = {
					{
						Knockback = 6,
						Power = 1,
						Reaction = "Flinch",
						Shape = {
							Kind = "Box",
							Range = 11,
							Width = 6,
						},
					},
				},
				Maai = 9,
				Recovery = 0.2,
				Tosoku = true,
				Tsugi = "AnneHarai",
				Weight = 5,
				YobiDosa = 0.3,
			},
			id = "AnneTsuki",
			shuryo = false,
		},
	},
	KariRei = {
		{
			def = {
				Active = 0.1,
				Hits = {
					{
						Knockback = 10,
						Power = 1.2,
						Reaction = "Flinch",
						Shape = {
							Kind = "Box",
							Range = 9,
							Width = 9,
						},
					},
				},
				Maai = 10,
				Recovery = 0.35,
				Tosoku = true,
				Weight = 0,
				YobiDosa = 0.25,
			},
			id = "ReiKaeshi",
			shuryo = false,
		},
		{
			def = {
				Active = 0.1,
				Charge = true,
				HajimeMachi = 2,
				Hits = {
					{
						Futtobi = true,
						Knockback = 40,
						Power = 1.8,
						Reaction = "Knockback",
						Shape = {
							Height = 10,
							Inner = 0,
							Kind = "Ring",
							Radius = 11,
						},
					},
				},
				Maai = 8,
				Machi = 6,
				Recovery = 0.6,
				Tosoku = true,
				Weight = 3,
				YobiDosa = 0.6,
			},
			id = "ReiMawari",
			shuryo = false,
		},
		{
			def = {
				Active = 0.1,
				Hits = {
					{
						Knockback = 6,
						Power = 1,
						Reaction = "Flinch",
						Shape = {
							Kind = "Box",
							Range = 9,
							Width = 8,
						},
					},
				},
				Maai = 8,
				Recovery = 0.2,
				Tosoku = true,
				Tsugi = "ReiKaeshi",
				Weight = 5,
				YobiDosa = 0.3,
			},
			id = "ReiNagi",
			shuryo = false,
		},
	},
	KariShion = {
		{
			def = {
				Active = 0.1,
				Charge = true,
				HajimeMachi = 2,
				Hits = {
					{
						Futtobi = true,
						Knockback = 40,
						Power = 1.8,
						Reaction = "Knockback",
						Shape = {
							Height = 10,
							Inner = 0,
							Kind = "Ring",
							Radius = 10,
						},
					},
				},
				Maai = 8,
				Machi = 6,
				Recovery = 0.6,
				Tosoku = true,
				Weight = 3,
				YobiDosa = 0.55,
			},
			id = "ShionAzami",
			shuryo = false,
		},
		{
			def = {
				Active = 0.1,
				Hits = {
					{
						Knockback = 8,
						Power = 1.1,
						Reaction = "Flinch",
						Shape = {
							Kind = "Box",
							Range = 8,
							Width = 9,
						},
					},
				},
				Maai = 9,
				Recovery = 0.35,
				Tosoku = true,
				Weight = 0,
				YobiDosa = 0.2,
			},
			id = "ShionKaeshi",
			shuryo = false,
		},
		{
			def = {
				Active = 0.1,
				Hits = {
					{
						Knockback = 6,
						Power = 0.9,
						Reaction = "Flinch",
						Shape = {
							Kind = "Box",
							Range = 8,
							Width = 8,
						},
					},
				},
				Maai = 7,
				Recovery = 0.2,
				Tosoku = true,
				Tsugi = "ShionKaeshi",
				Weight = 5,
				YobiDosa = 0.25,
			},
			id = "ShionKaki",
			shuryo = false,
		},
	},
	KariYui = {
		{
			def = {
				Active = 0.1,
				Hits = {
					{
						Knockback = 10,
						Mitame = "Hanafubuki",
						Power = 1,
						Reaction = "Flinch",
						Shape = {
							Angle = 100,
							Kind = "Sector",
							Radius = 16,
						},
					},
				},
				Maai = 14,
				Recovery = 0.4,
				Tosoku = true,
				Tsugi = "YuiKaeshi",
				Weight = 5,
				YobiDosa = 0.4,
			},
			id = "YuiAogi",
			shuryo = false,
		},
		{
			def = {
				Active = 0.1,
				Charge = true,
				HajimeMachi = 2,
				Hits = {
					{
						Futtobi = true,
						Knockback = 45,
						Mitame = "Hanafubuki",
						Power = 2,
						Reaction = "Knockback",
						Shape = {
							Height = 10,
							Inner = 0,
							Kind = "Ring",
							Radius = 20,
						},
					},
				},
				Maai = 16,
				Machi = 7,
				Recovery = 0.7,
				Tosoku = true,
				Weight = 3,
				YobiDosa = 0.8,
			},
			id = "YuiHanafubuki",
			shuryo = false,
		},
		{
			def = {
				Active = 0.1,
				Hits = {
					{
						Knockback = 14,
						Mitame = "Hanafubuki",
						Power = 1.2,
						Reaction = "Flinch",
						Shape = {
							Angle = 120,
							Kind = "Sector",
							Radius = 18,
						},
					},
				},
				Maai = 16,
				Recovery = 0.45,
				Tosoku = true,
				Weight = 0,
				YobiDosa = 0.35,
			},
			id = "YuiKaeshi",
			shuryo = false,
		},
	},
}

test(
	"令・結・餡音・紫苑が付いてくる人物として出す型は、型 ID も値も口をまとめる前と同じ（#332。伊賀2 は変えない）",
	function()
		local kazu = 0
		for id, mae in YONIN_MAE do
			expect(Tsuiju.kataListOf(id)).toEqual(mae)
			kazu += #mae
		end
		expect(kazu).toBe(12)
	end
)

test(
	"人物の型の定義は Kata 節の MikataKojin の 1 つだけで、付いてくる人物（伊賀2）も部隊の将（伊賀3）も同じ口（Kata.listOf）から同じ表を読む（#332）",
	function()
		-- 表にあるのは 4 人だけ。前の置き場（Tsuiju 節の Kata の Kojin）はもう無く、敵軍の将の入れ物（Kojin）にも写していない
		local ids = {}
		for id in MIKATA do
			table.insert(ids, id)
		end
		table.sort(ids)
		expect(ids).toEqual(YONIN)
		expect((Config.Tsuiju.Kata :: any).Kojin).toBe(nil)
		for _, id in YONIN do
			expect(KOJIN[id]).toBe(nil)
			-- 口は 1 つ（Kata.kojinOf）で、返すのは Config の表そのもの（写しではない）
			expect(Kata.kojinOf(id)).toBe(MIKATA[id])
			-- 部隊の将（JoninKotaiService）が読む一覧。首領かどうか・仮の役の試験用の型を入れているかで変わらない
			local sho = Kata.listOf(false, nil, id)
			expect(#sho).toBe(3)
			for _, shuryo in { false, true } do
				for _, kari in { false, true } do
					expect(Kata.listOf(shuryo, nil, id, kari)).toEqual(sho)
				end
			end
			-- 付いてくる人物（TsuijuService）が読む一覧は、同じ一覧から無双乱舞を除いたもの（4 人は無双乱舞を持たないので同じ）
			local tsuiju = Tsuiju.kataListOf(id)
			expect(tsuiju).toEqual(Kata.musouNashi(sho))
			expect(tsuiju).toEqual(sho)
			for index, entry in sho do
				-- どちらの一覧の型も、Config の同じ表（同じ実体）
				expect(entry.def).toBe(MIKATA[id][entry.id])
				expect(tsuiju[index].def).toBe(entry.def)
				-- 型 ID から引いても同じ実体（JoninKotaiService の抽選の後・続きの型・窓口の UseKata）
				local hiita = Kata.get(entry.id) :: Kata.Entry
				expect(hiita.def).toBe(entry.def)
				expect(hiita.shuryo).toBe(false)
				expect(entry.def.MusouHatsudo).toBe(nil)
			end
		end
		-- 人物の型を持たない ID は nil（上忍の共通の型）、敵軍の将の型は今までどおり Kojin から
		expect(Kata.kojinOf(nil)).toBe(nil)
		expect(Kata.kojinOf("ShikenNanashi")).toBe(nil)
		expect(Kata.kojinOf("Karma")).toBe(KOJIN.Karma)
		expect(Kata.listOf(false, nil, "ShikenNanashi")).toEqual(Kata.listOf(false))
		-- 型で戦わない設定では、付いてくる人物だけが単発の攻撃に戻る（部隊の将の一覧は Tsuiju 節を見ない）
		local yameru = table.clone(Config.Tsuiju)
		yameru.Kata = table.clone(Config.Tsuiju.Kata)
		yameru.Kata.Suru = false
		expect(Tsuiju.kataListOf("KariRei", nil, yameru)).toEqual({})
		-- 渡した表でも、Kojin が先で、無ければ MikataKojin
		local kiri = { Maai = 1, Weight = 1, YobiDosa = 0, Active = 0, Recovery = 0, Hits = {} } :: any
		local params = table.clone(Config.Kata)
		params.Kojin = { A = { Kiri = kiri } }
		params.MikataKojin = { A = { Hoka = kiri }, B = { Nagi = kiri } }
		expect(Kata.kojinOf("A", params)).toBe((params.Kojin :: any).A)
		expect(Kata.kojinOf("B", params)).toBe((params.MikataKojin :: any).B)
		expect(Kata.kojinIds(params)).toEqual({ "A", "B" })
		expect((Kata.get("Nagi", params) :: Kata.Entry).def).toBe(kiri)
		expect(Tsuiju.kataListOf("B", params)).toEqual({ { id = "Nagi", def = kiri, shuryo = false } })
	end
)

test(
	"人物の型の ID は、共通の型・敵軍の将の型・試験用の型と重ならず、同じ人物を Kojin と MikataKojin の両方に置かない（#332）",
	function()
		local mita: { [string]: string } = {}
		local function kazoeru(basho: string, hyo: { [string]: any })
			for kataId in hyo do
				expect({ kataId, mita[kataId] } :: { any }).toEqual({ kataId, nil } :: { any })
				mita[kataId] = basho
			end
		end
		kazoeru("Jonin", Config.Kata.Jonin)
		kazoeru("Shuryo", Config.Kata.Shuryo)
		-- 同じ人物の別の出会い（…Ato・…Jo など）は同じ表を使うので、表ごとに 1 回だけ数える
		local kazoeta: { [any]: boolean } = {}
		for id, hyo in KOJIN do
			expect(MIKATA[id]).toBe(nil)
			if not kazoeta[hyo] then
				kazoeta[hyo] = true
				kazoeru(`Kojin.{id}`, hyo)
			end
		end
		for _, hyo in (Config.Kata.Kari :: Config.KariKataSection).Kata do
			kazoeru("Kari", hyo)
		end
		for id, hyo in MIKATA do
			kazoeru(`MikataKojin.{id}`, hyo)
		end
		-- 窓口の UseKata の一覧（JoninKotaiService の kataIds）に並べる人物は、両方の入れ物の全員
		local ids = Kata.kojinIds()
		for id in KOJIN do
			expect(table.find(ids, id) ~= nil).toBe(true)
		end
		for _, id in YONIN do
			expect(table.find(ids, id) ~= nil).toBe(true)
		end
		local narabi = table.clone(ids)
		table.sort(narabi)
		expect(ids).toEqual(narabi)
	end
)

test(
	"伊賀3 の部隊の将の令・結・餡音・紫苑は、通常の 2 段とチャージを人物の動きで出す。はめ抜けの無双と敵のガードの反撃の型は持たない（#332）",
	function()
		-- 伊賀3 の配置の部隊の将
		local sho: { [string]: boolean } = {}
		for _, butai in (Haichi.get("Iga3") :: Haichi.Haichi).butai do
			if butai.jonin and butai.gun == "Mikatagun" then
				sho[butai.jonin] = true
			end
		end
		local hamari = Config.Kata.Hamari :: { [string]: any }
		local attackSpeed = Config.Stats.Jonin.AttackSpeed
		for _, id in YONIN do
			expect({ id, sho[id] } :: { any }).toEqual({ id, true } :: { any })
			-- 能力値は、ほかの上忍と同じ役目の値のまま（人物ごとの倍率を持たない。型の威力に掛かる攻撃力は変えていない）
			expect(Stats.npcBaseOf(false, id)).toBe(Config.Stats.Jonin)
			local list = Kata.listOf(false, nil, id)
			local tsujo, tsuzuki, charge = 0, 0, 0
			for _, entry in list do
				local def = entry.def
				local label = `{id} {entry.id}`
				-- 人物の動き（UgokiRei・UgokiYui・UgokiAnne・UgokiShion）を、型 ID と同じ名前で引く（JoninKotaiService が型の始めに
				-- Ugoki.kataWo を呼ぶ）。公開済みのクリップ（上忍の共通の型のモーション）は流さない
				expect({ label, Ugoki.kataMeiOf(id, entry.id) } :: { any }).toEqual({ label, entry.id } :: { any })
				for _, body in { "Bone", "R15" } do
					expect({ label, (Motions.chooseKata(nil, id, entry.id, body :: any)) } :: { any }).toEqual(
						{ label, nil } :: { any }
					)
				end
				-- 秒は将の攻撃の速さで割らない（Tosoku）ので、動きの長さが型の長さと同じ（首領の速さ 1.44 を渡しても変わらない）
				local clip = Ugoki.clipOf(id, entry.id) :: Ugoki.Clip
				for _, hayasa in { attackSpeed, Config.Stats.Shuryo.AttackSpeed } do
					expect(ActionState.duration(Kata.timelineOf(def, hayasa))).toBeNear(clip.length, 1e-6)
				end
				if def.Charge then
					charge += 1
					expect(def.Weight > 0 and def.Machi ~= nil and def.HajimeMachi ~= nil).toBe(true)
				elseif def.Weight > 0 then
					tsujo += 1
					-- 通常の 1 段目から、間合いの中なら 2 段目へ続く（JoninKotaiService の tsugiWoDasu が Kata.tsugiOf で引く）
					local tsugi = Kata.tsugiOf(def, def.Maai) :: Kata.Entry
					expect(tsugi.id).toBe(def.Tsugi)
					expect(tsugi.def).toBe(MIKATA[id][def.Tsugi :: string])
					expect(tsugi.def.Weight).toBe(0)
					expect(Kata.tsugiOf(def, 99)).toBe(nil)
				else
					tsuzuki += 1
					expect(def.Tsugi).toBe(nil)
				end
			end
			expect({ tsujo, tsuzuki, charge }).toEqual({ 1, 1, 1 })
			-- 出てすぐの抽選は通常の 1 段目だけ（2 段目は重み 0、チャージは HajimeMachi 秒待つ）。待ちが明けたらチャージも出る
			local machi = Kata.machiOf(list, 0, id)
			local deta: { [string]: boolean } = {}
			for _, roll in { 0, 0.3, 0.6, 0.999 } do
				local hajime = Kata.get(Kata.choose(list, 5, roll, machi, 0) :: string) :: Kata.Entry
				expect(hajime.def.Tsugi ~= nil).toBe(true)
				deta[Kata.choose(list, 5, roll, machi, 10) :: string] = true
			end
			local kazu = 0
			for kataId in deta do
				kazu += 1
				expect(MIKATA[id][kataId].Weight > 0).toBe(true)
			end
			expect(kazu).toBe(2)
			-- はめの見張り（はめ抜けの無双）と、敵のガードの反撃が選ぶ型（TekiGuard 節の Charge）は持たない
			expect(hamari[id]).toBe(nil)
			expect(TekiGuard.chargeOf(Config.TekiGuard, list)).toEqual({})
		end
	end
)
