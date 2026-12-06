--!strict
-- 獣の体の動き（#383 #384）。表の形と読み方、決めの姿を合わせる時間の読み替え、動きの選び方を確かめる

local Config = require("./Config")
local Kata = require("./Kata")
local Kemono = require("./Kemono")
local Motions = require("./Motions")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local MEI = { "Hashiru", "Hirumu", "Kamitsuki", "Shippo", "Taiki", "Taoreru", "Totsugeki" }

local function near(a: number, b: number, haba: number?): boolean
	return math.abs(a - b) <= (haba or 1e-6)
end

-- SetAttribute と GetAttribute だけを持つ体の代わり
local function fakeModel(): any
	local attrs: { [string]: any } = {}
	return {
		attrs = attrs,
		SetAttribute = function(_, name: string, value: any)
			attrs[name] = value
		end,
		GetAttribute = function(_, name: string): any
			return attrs[name]
		end,
	}
end

test(
	"狐火と管狐の表は 7 つの動きを持ち、コマの数と 1 行の長さが骨の数に合う",
	function()
		local ids: { string } = {}
		for id in Kemono.HYO do
			table.insert(ids, id)
		end
		table.sort(ids)
		expect(ids).toEqual({ "KitsuneBi", "Kudagitsune" })
		for id, hyo in Kemono.HYO do
			local names: { string } = {}
			for name in hyo.clips do
				table.insert(names, name)
			end
			table.sort(names)
			expect(names).toEqual(MEI)
			expect(#hyo.hone > 20).toBe(true)
			expect(hyo.hone[1]).toBe("root")
			expect(hyo.hashiru > 1).toBe(true)
			for name, clip in hyo.clips do
				expect(clip.fps).toBe(30)
				expect(#clip.koma).toBe(math.round(clip.length * clip.fps) + 1)
				for _, text in clip.koma do
					if #text ~= #hyo.hone * 8 + 9 then
						error(`{id} の {name} の行の長さが {#text}`)
					end
				end
				expect(clip.loop).toBe(name == "Taiki" or name == "Hashiru")
				expect(clip.hold == true).toBe(name == "Taoreru")
				local utsu = clip.utsu
				expect(utsu ~= nil).toBe(not clip.loop)
				if utsu then
					expect(utsu > 0 and utsu < clip.length).toBe(true)
				end
			end
			local furi = hyo.clips.Shippo.furi :: { number }
			expect(furi[1] < (hyo.clips.Shippo.utsu :: number) and (hyo.clips.Shippo.utsu :: number) < furi[2]).toBe(
				true
			)
		end
	end
)

test("コマの文字を回転と根の位置に読む", function()
	-- (0, 0, 0, 1) と位置 (0, 0, 0)、(1, 0, 0, 0) と位置 (-1.5, 0.25, 7.9999)
	local hyo: Kemono.Hyo = {
		hone = { "root" },
		hashiru = 1,
		clips = {
			Taiki = {
				fps = 30,
				length = 1 / 30,
				loop = true,
				koma = { "UeUeUezIKoKKoKKoK", "zIUeUeUeGuOLSefcd" },
			},
		},
	}
	local clip = hyo.clips.Taiki
	expect(Kemono.ataiKazuOf(hyo)).toBe(7)
	expect(Kemono.komaOf(hyo, clip, 1)).toEqual({ 0, 0, 0, 1, 0, 0, 0 })
	local b = Kemono.komaOf(hyo, clip, 2)
	expect(b[1]).toBe(1)
	expect(b[4]).toBe(0)
	expect(near(b[5], -1.5)).toBe(true)
	expect(near(b[6], 0.25)).toBe(true)
	expect(near(b[7], 7.9999)).toBe(true)
	-- 半分の所は回転を混ぜて長さ 1 に直し、位置は線形
	local out = table.create(7, 0)
	Kemono.yomu(hyo, clip, 0.5 / 30, out)
	expect(near(out[1], math.sqrt(0.5), 1e-4)).toBe(true)
	expect(near(out[4], math.sqrt(0.5), 1e-4)).toBe(true)
	expect(near(out[5], -0.75)).toBe(true)
end)

test("表のコマの回転はどれも長さ 1、根の位置は 3 スタッドの内", function()
	for id, hyo in Kemono.HYO do
		local kaiten = #hyo.hone * 4
		for name, clip in hyo.clips do
			for index = 1, #clip.koma do
				local koma = Kemono.komaOf(hyo, clip, index)
				for i = 1, kaiten, 4 do
					local nagasa = math.sqrt(koma[i] ^ 2 + koma[i + 1] ^ 2 + koma[i + 2] ^ 2 + koma[i + 3] ^ 2)
					if math.abs(nagasa - 1) > 2e-3 then
						error(
							`{id} の {name} の {index} コマ目の骨 {(i + 3) // 4} の回転の長さが {nagasa}`
						)
					end
				end
				for i = kaiten + 1, kaiten + 3 do
					expect(math.abs(koma[i]) < 3.5).toBe(true)
				end
			end
		end
	end
end)

test("くり返す動きは終わりから始めへ混ぜ、くり返さない動きは端で止まる", function()
	local clip = Kemono.HYO.KitsuneBi.clips.Taiki
	local kazu = #clip.koma
	local mae, ato = Kemono.ichiOf(clip, clip.length + 0.01)
	expect(mae < kazu).toBe(true)
	expect(ato).toBe(mae + 1)
	local taore = Kemono.HYO.KitsuneBi.clips.Taoreru
	local a, b, w = Kemono.ichiOf(taore, taore.length + 5)
	expect({ a, b, w }).toEqual({ #taore.koma, #taore.koma, 0 })
	local c, d = Kemono.ichiOf(taore, -1)
	expect({ c, d }).toEqual({ 1, 2 })
end)

test(
	"決めの姿を合わせる秒へ、始めから決めの姿までを縮めて（伸ばして）流し、後は等速",
	function()
		local params = Config.Kemono.MaeHayasa
		-- 合わせないときと、同じ秒のときはそのまま
		expect(Kemono.jikanOf(nil, 0.3, 0.2)).toBe(0.2)
		expect(Kemono.jikanOf(0.45, nil, 0.2)).toBe(0.2)
		expect(near(Kemono.jikanOf(0.45, 0.45, 0.2), 0.2)).toBe(true)
		-- 上限の内で縮める（0.45 を 0.3 へ。1.5 倍）
		expect(params.Max >= 1.5).toBe(true)
		expect(near(Kemono.jikanOf(0.45, 0.3, 0), 0)).toBe(true)
		expect(near(Kemono.jikanOf(0.45, 0.3, 0.15), 0.225)).toBe(true)
		expect(near(Kemono.jikanOf(0.45, 0.3, 0.3), 0.45)).toBe(true)
		-- 上限を超えるときは始めの溜めを飛ばす（1.4 を 0.3 へ）
		local tobasu = 1.4 - 0.3 * params.Max
		expect(near(Kemono.jikanOf(1.4, 0.3, 0), tobasu)).toBe(true)
		expect(near(Kemono.jikanOf(1.4, 0.3, 0.3), 1.4)).toBe(true)
		-- 下限を下回るときは始めの姿で待つ（0.3 を 1.0 へ）
		local matsu = 1 - 0.3 / params.Min
		expect(near(Kemono.jikanOf(0.3, 1, matsu * 0.5), 0)).toBe(true)
		expect(near(Kemono.jikanOf(0.3, 1, 1), 0.3)).toBe(true)
		-- 決めの姿の後は等速
		expect(near(Kemono.jikanOf(0.3, 1, 1.5), 0.8)).toBe(true)
		expect(near(Kemono.jikanOf(1.4, 0, 0), 1.4)).toBe(true)
	end
)

test(
	"重みは Iri 秒で入り、止めない動きは終わりの De 秒で抜け、倒れる動きは終わりの姿のまま",
	function()
		local params = Config.Kemono
		local hyo = Kemono.HYO.KitsuneBi
		local kami = hyo.clips.Kamitsuki
		expect(Kemono.omomiOf(kami, -0.1, 0)).toBe(0)
		expect(near(Kemono.omomiOf(kami, params.Iri / 2, 0.1), 0.5)).toBe(true)
		expect(Kemono.omomiOf(kami, 0.5, 0.5)).toBe(1)
		expect(near(Kemono.omomiOf(kami, 1, kami.length - params.De / 2), 0.5)).toBe(true)
		expect(Kemono.omomiOf(kami, 2, kami.length)).toBe(0)
		local taore = hyo.clips.Taoreru
		expect(Kemono.omomiOf(taore, 10, taore.length + 5)).toBe(1)
		expect(Kemono.omomiOf(hyo.clips.Taiki, 10, 10)).toBe(1)
	end
)

test("尻尾の炎は尻尾振りの furi の間だけ", function()
	local hyo = Kemono.HYO.KitsuneBi
	local furi = hyo.clips.Shippo.furi :: { number }
	expect(Kemono.furiChuka(hyo.clips.Shippo, (furi[1] + furi[2]) / 2)).toBe(true)
	expect(Kemono.furiChuka(hyo.clips.Shippo, furi[1] - 0.1)).toBe(false)
	expect(Kemono.furiChuka(hyo.clips.Kamitsuki, 0.4)).toBe(false)
end)

test(
	"待機と走りは下忍と同じ速さの境で選び、止まってからしばらくは走りのまま",
	function()
		local params = Config.GeninMotion
		expect(Kemono.idoOf(nil, params.MoveThreshold + 0.1, 0)).toBe("Hashiru")
		expect(Kemono.idoOf("Taiki", 0, 5)).toBe("Taiki")
		expect(Kemono.idoOf("Hashiru", 0, params.IdleDelay / 2)).toBe("Hashiru")
		expect(Kemono.idoOf("Hashiru", 0, params.IdleDelay + 0.1)).toBe("Taiki")
	end
)

test(
	"走りの速さの倍率は、体の速さとクリップの足の速さ（体の縮尺を掛ける）の比を下限と上限で抑える",
	function()
		local params = Config.Kemono.HashiruBai
		local hyo = Kemono.HYO.KitsuneBi
		expect(near(Kemono.hashiruBaiOf(hyo, hyo.hashiru * 2.2, 2.2), 1)).toBe(true)
		expect(Kemono.hashiruBaiOf(hyo, 0, 2.2)).toBe(params.Min)
		expect(Kemono.hashiruBaiOf(hyo, 1000, 2.2)).toBe(params.Max)
		-- 大きい体（将）は同じ速さでもゆっくり流す
		expect(Kemono.hashiruBaiOf(hyo, 12, 3.3) < Kemono.hashiruBaiOf(hyo, 12, 2.2)).toBe(true)
	end
)

test("下忍の攻撃は重みで噛みつきか飛びかかりを引く", function()
	local kogeki = Config.Kemono.Kogeki
	local goukei = kogeki.Kamitsuki + kogeki.Totsugeki
	expect(Kemono.kogekiMeiOf(0)).toBe("Kamitsuki")
	expect(Kemono.kogekiMeiOf(kogeki.Kamitsuki / goukei - 0.01)).toBe("Kamitsuki")
	expect(Kemono.kogekiMeiOf(kogeki.Kamitsuki / goukei + 0.01)).toBe("Totsugeki")
	expect(Kemono.kogekiMeiOf(0.9999)).toBe("Totsugeki")
end)

test("将の型は型 ID の表、無双乱舞・チャージ・ほかの順に動きを選ぶ", function()
	expect(Kemono.kataMeiOf("Senpu", true, false)).toBe("Shippo")
	expect(Kemono.kataMeiOf("Renzan", false, false)).toBe("Totsugeki")
	expect(Kemono.kataMeiOf("Kesagiri", false, false)).toBe("Kamitsuki")
	expect(Kemono.kataMeiOf("Daichiwari", true, false)).toBe("Totsugeki")
	expect(Kemono.kataMeiOf("Nanika", true, true)).toBe("Shippo")
end)

test("狐火頭（共通の上忍の型）は噛みつき・飛びかかり・尻尾振りを全部出す", function()
	local deru: { [string]: boolean } = {}
	for _, entry in Kata.listOf(false, nil, "KariKakomi2") do
		local mei = Kemono.kataMeiOf(entry.id, entry.def.Charge == true, entry.def.MusouHatsudo == true)
		expect(Kemono.HYO.KitsuneBi.clips[mei] ~= nil).toBe(true)
		deru[mei] = true
	end
	expect(deru).toEqual({ Kamitsuki = true, Totsugeki = true, Shippo = true })
end)

test("Config の Kemono 節の動きの名前はどの表にもある", function()
	local params = Config.Kemono
	local names: { string } = { params.Kata.Futsu, params.Kata.Charge, params.Kata.Musou }
	for _, mei in params.Kata.Kobetsu do
		table.insert(names, mei)
	end
	for _, mei in params.Hanno do
		table.insert(names, mei)
	end
	for mei in params.Kogeki do
		table.insert(names, mei)
	end
	for mei in params.HannoUtsu do
		table.insert(names, mei)
	end
	for _, hyo in Kemono.HYO do
		for _, mei in names do
			if not hyo.clips[mei] then
				error(`動き {mei} が表に無い`)
			end
		end
	end
	for id in params.Honoo.Hone do
		expect(Kemono.HYO[id] ~= nil).toBe(true)
	end
end)

test(
	"被弾の反応はのけぞり・飛ぶ間は怯み、倒れている間は倒れる、起き上がりと反応の外は流さない",
	function()
		for _, item in { "Flinch", "Knockback", "Launch" } do
			expect(Kemono.hannoMeiOf(item)).toBe("Hirumu")
		end
		for _, kind in { "Down" } do
			expect(Kemono.hannoMeiOf(Motions.geninReactionOf(kind, nil, nil))).toBe("Taoreru")
		end
		expect(Kemono.hannoMeiOf("Taore")).toBe("Taoreru")
		expect(Kemono.hannoMeiOf("TaoreChakuchi")).toBe("Taoreru")
		expect(Kemono.hannoMeiOf("GetUp")).toBe(nil)
		expect(Kemono.hannoMeiOf(nil)).toBe(nil)
	end
)

test("寝姿は立った高さのまま、仰向けの 90 度を打ち消す", function()
	local takasa, katamuki = Kemono.neOf(2, 2)
	expect(takasa).toBe(3)
	expect(katamuki).toBe(-90)
end)

test("体の Attribute に動きを書き、やめ、攻撃だけをやめると反応の動きは残る", function()
	local model = fakeModel()
	model.attrs[Kemono.ATTRIBUTE] = "KitsuneBi"
	expect(Kemono.idOf(model)).toBe("KitsuneBi")
	expect(Kemono.hyoOf(model)).toBe(Kemono.HYO.KitsuneBi)
	Kemono.kaku(model, "Kamitsuki", 100, 0.3)
	expect(model.attrs[Kemono.MEI]).toBe("Kamitsuki")
	expect(model.attrs[Kemono.AT]).toBe(100)
	expect(model.attrs[Kemono.UTSU]).toBe(0.3)
	Kemono.kogekiWoKesu(model)
	expect(model.attrs[Kemono.AT]).toBe(nil)
	Kemono.hannoWo(model, "Flinch", 101)
	expect(model.attrs[Kemono.MEI]).toBe("Hirumu")
	expect(model.attrs[Kemono.UTSU]).toBe(Config.Kemono.HannoUtsu.Hirumu)
	Kemono.kogekiWoKesu(model)
	expect(model.attrs[Kemono.AT]).toBe(101)
	Kemono.hannoWo(model, "GetUp", 102)
	expect(model.attrs[Kemono.AT]).toBe(nil)
	local hito = fakeModel()
	expect(Kemono.idOf(hito)).toBe(nil)
	hito.attrs[Kemono.ATTRIBUTE] = "Nai"
	expect(Kemono.hyoOf(hito)).toBe(nil)
end)
