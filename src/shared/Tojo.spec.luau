--!strict
local Config = require("./Config")
local Tojo = require("./Tojo")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- Config.luau の値を調整しても変わらないよう、判断のテストでは決まった値を使う
local PARAMS: Tojo.Params = { Okure = 0.2, Takasa = 2.5, Kasane = true }
-- 体の出し入れを確かめる間隔（Jittaikaken 節の Interval と同じ形）
local KANKAKU = 0.25

-- 体を出し入れする側（JoninKotaiService.step）をなぞる。appearAt は時刻 → 見える所か、karadaMade は倒れた体が残る時刻まで。
-- 時刻ごとの判断と、体を出したか（印が無く見える所ならすぐ出す、印があれば判断が Dasu の時）を返す
type Koma = { t: number, handan: Tojo.Handan, kemuri: boolean, dasu: boolean }
local function nagasu(
	hyo: Tojo.Hyo,
	id: string,
	kaisu: number,
	appear: (t: number) -> boolean,
	karadaMade: number?
): { Koma }
	local koma: { Koma } = {}
	local deta = false
	for index = 1, kaisu do
		local t = index * KANKAKU
		local karada = deta or (karadaMade ~= nil and t < karadaMade)
		local mieru = appear(t)
		local handan = Tojo.susumeru(hyo, id, t, mieru, karada, PARAMS)
		local dasu = mieru and not karada and not Tojo.matsuKa(handan)
		if dasu then
			deta = true
		end
		table.insert(koma, { t = t, handan = handan, kemuri = handan == "Kemuri", dasu = dasu })
	end
	return koma
end

local function itsumo(_t: number): boolean
	return true
end

test(
	"印は登場（tochaku・saiki）の時だけ立つ。印の無い将は今までどおりすぐ出る",
	function()
		local hyo = Tojo.new()
		-- 印が無い: 近づいたので出す・奈落から戻す。煙なしで、最初の回に体が出る
		local koma = nagasu(hyo, "A", 3, itsumo)
		expect(koma[1].handan).toBe("Sonomama")
		expect(koma[1].kemuri).toBe(false)
		expect(koma[1].dasu).toBe(true)
		expect(hyo.saigo.A).toBe(nil)
		-- 見える所でなくても、印が無ければ何も起きない
		expect(Tojo.handan(nil, 0, false, false, PARAMS)).toBe("Sonomama")
		expect(Tojo.handan(nil, 0, true, true, PARAMS)).toBe("Sonomama")
		-- 登場の種類は 2 つだけ
		expect(Tojo.shuruiList).toEqual({ "Tochaku", "Saiki" })
		for _, shurui in Tojo.shuruiList do
			local h = Tojo.new()
			Tojo.tateru(h, "A", shurui, 0)
			expect(h.shirushi.A.shurui).toBe(shurui)
			expect(h.shirushi.A.kemuriAt).toBe(nil)
			expect(h.saigo.A).toBe(`{shurui}:Tatsu`)
		end
	end
)

test(
	"JoninService は tochaku と saiki の 2 か所でだけ印を立てる（ほかの道は立てない）",
	function()
		local fs = require("@lune/fs")
		local source = fs.readFile("src/server/Services/JoninService.luau")
		local function bodyOf(name: string): string
			local s = string.find(source, `\nfunction JoninService.{name}(`, 1, true)
			expect(s ~= nil).toBe(true)
			local e = string.find(source, "\nend\n", s :: number, true)
			return string.sub(source, s :: number, e :: number)
		end
		local function kazuOf(text: string, needle: string): number
			local kazu, from = 0, 1
			while true do
				local s, e = string.find(text, needle, from, true)
				if not s then
					return kazu
				end
				kazu += 1
				from = (e :: number) + 1
			end
		end
		expect(kazuOf(source, ".tateru(JoninService.tojo")).toBe(2)
		expect(kazuOf(bodyOf("tochaku"), '.tateru(JoninService.tojo, id, "Tochaku"')).toBe(1)
		expect(kazuOf(bodyOf("saiki"), '.tateru(JoninService.tojo, id, "Saiki"')).toBe(1)
		-- 体を出し入れする側は、印を進めるだけで立てない。幻の紫の煙（maboroshiKemuri）の道にも挟まない
		local kotai = fs.readFile("src/server/Services/JoninKotaiService.luau")
		expect(kazuOf(kotai, ".tateru(")).toBe(0)
		expect(kazuOf(kotai, ".susumeru(JoninService.tojo")).toBe(1)
		expect(kazuOf(kotai, "Vfx.maboroshiKemuri(")).toBe(1)
		-- 段・追手・再起・兵器の側は印を知らない（tochaku・saiki を呼ぶだけ）
		for _, name in { "DankaiService", "OiteMugenService", "TochakuService", "GundanService", "HeikiService" } do
			local text = fs.readFile(`src/server/Services/{name}.luau`)
			expect(kazuOf(text, "Tojo")).toBe(0)
		end
	end
)

test(
	"見える所に登場した将は、煙が先に出て、Okure 秒の後（次の回）に体が出る",
	function()
		for _, shurui in Tojo.shuruiList do
			local hyo = Tojo.new()
			Tojo.tateru(hyo, "A", shurui, 0.1)
			local koma = nagasu(hyo, "A", 4, itsumo)
			-- 1 回目: 煙だけ。体は出ない
			expect(koma[1].handan).toBe("Kemuri")
			expect(koma[1].dasu).toBe(false)
			-- 2 回目（0.25 秒後）: 体が出て、印は外れる
			expect(koma[2].handan).toBe("Dasu")
			expect(koma[2].dasu).toBe(true)
			expect(hyo.shirushi.A).toBe(nil)
			expect(hyo.saigo.A).toBe(`{shurui}:Dasu`)
			-- その後は印が無い（出ている体には何もしない）
			expect(koma[3].handan).toBe("Sonomama")
			expect(koma[3].kemuri).toBe(false)
			-- 煙は 1 回だけ
			local kemuri = 0
			for _, k in koma do
				kemuri += if k.kemuri then 1 else 0
			end
			expect(kemuri).toBe(1)
		end
		-- 煙から体までは 0.2〜0.3 秒（本文の目安）。Okure は出し入れの間隔以下で、次の回に体が出る
		expect(Config.Tojo.Okure >= 0.2 and Config.Tojo.Okure <= 0.3).toBe(true)
		expect(Config.Tojo.Okure <= Config.Jittaikaken.Interval).toBe(true)
		-- 煙は 0.6 秒で消える（Vfx.smoke）。体はその前に出る
		expect(Config.Jittaikaken.Interval < 0.6).toBe(true)
	end
)

test(
	"Okure 秒が過ぎるまでは待つ（出し入れの間隔が短くても、煙のすぐ後には出さない）",
	function()
		local shirushi: Tojo.Shirushi = { at = 0, shurui = "Tochaku", kemuriAt = 1 }
		expect(Tojo.handan(shirushi, 1, true, false, PARAMS)).toBe("Matsu")
		expect(Tojo.handan(shirushi, 1.19, true, false, PARAMS)).toBe("Matsu")
		expect(Tojo.handan(shirushi, 1.25, true, false, PARAMS)).toBe("Dasu")
		expect(Tojo.matsuKa("Kemuri")).toBe(true)
		expect(Tojo.matsuKa("Matsu")).toBe(true)
		for _, handan in { "Sonomama", "Horyu", "Suteru", "Dasu" } :: { Tojo.Handan } do
			expect(Tojo.matsuKa(handan)).toBe(false)
		end
	end
)

test("見える所でない登場は印を捨てる。後で近づいて体が出る時は煙が出ない", function()
	local hyo = Tojo.new()
	Tojo.tateru(hyo, "A", "Tochaku", 0)
	-- 2 秒まで遠く、その後に近づく
	local koma = nagasu(hyo, "A", 12, function(t: number): boolean
		return t >= 2
	end)
	expect(koma[1].handan).toBe("Suteru")
	expect(hyo.saigo.A).toBe("Tochaku:Suteru")
	for _, k in koma do
		expect(k.kemuri).toBe(false)
	end
	-- 近づいた回に、待たずに体が出る
	expect(koma[7].dasu).toBe(false)
	expect(koma[8].t).toBe(2)
	expect(koma[8].handan).toBe("Sonomama")
	expect(koma[8].dasu).toBe(true)
	-- 経過の秒では決めない: 登場からどれだけ後に最初に見ても、見える所なら煙が出る（戦闘の外で立った印）
	local osoi = Tojo.new()
	Tojo.tateru(osoi, "A", "Tochaku", 0)
	expect(Tojo.susumeru(osoi, "A", 100, true, false, PARAMS)).toBe("Kemuri")
end)

test("倒れた体が残っている間の再起は持ち越し、体が消えてから煙 → 体", function()
	local hyo = Tojo.new()
	Tojo.tateru(hyo, "A", "Saiki", 0)
	-- 倒れた体が 1 秒まで残る
	local koma = nagasu(hyo, "A", 7, itsumo, 1)
	for index = 1, 3 do
		expect(koma[index].handan).toBe("Horyu")
		expect(koma[index].dasu).toBe(false)
	end
	expect(hyo.saigo.A).toBe("Saiki:Dasu")
	expect(koma[4].handan).toBe("Kemuri")
	expect(koma[5].handan).toBe("Dasu")
	expect(koma[5].dasu).toBe(true)
end)

test("煙の後に見える所でなくなったら印を捨て、出し直しても重ならない", function()
	local hyo = Tojo.new()
	Tojo.tateru(hyo, "A", "Tochaku", 0)
	expect(Tojo.susumeru(hyo, "A", 1, true, false, PARAMS)).toBe("Kemuri")
	expect(Tojo.susumeru(hyo, "A", 1.25, false, false, PARAMS)).toBe("Suteru")
	expect(hyo.shirushi.A).toBe(nil)
	-- 幻として消えた・倒れた将の印は外す（最後の出来事は残る）
	Tojo.tateru(hyo, "B", "Saiki", 2)
	Tojo.hazusu(hyo, "B")
	expect(hyo.shirushi.B).toBe(nil)
	expect(hyo.saigo.B).toBe("Saiki:Tatsu")
	expect(Tojo.susumeru(hyo, "B", 3, true, false, PARAMS)).toBe("Sonomama")
	-- 同じ将が出し直されたら、前の印を置き換える（煙は 1 回）
	Tojo.tateru(hyo, "C", "Tochaku", 4)
	expect(Tojo.susumeru(hyo, "C", 4.25, true, false, PARAMS)).toBe("Kemuri")
	Tojo.tateru(hyo, "C", "Saiki", 4.3)
	expect(hyo.shirushi.C.kemuriAt).toBe(nil)
	expect(Tojo.susumeru(hyo, "C", 4.5, true, false, PARAMS)).toBe("Kemuri")
	expect(Tojo.susumeru(hyo, "C", 4.75, true, false, PARAMS)).toBe("Dasu")
	-- 出撃ごとに空にする
	Tojo.clear(hyo)
	expect(next(hyo.shirushi)).toBe(nil)
	expect(next(hyo.saigo)).toBe(nil)
end)

test(
	"現れの演出は同じ印に載る（#331 が使う欄。印を立てる時に渡し、煙の回に読める）",
	function()
		local hyo = Tojo.new()
		Tojo.tateru(hyo, "A", "Tochaku", 0, "Kitsunebi")
		expect(hyo.shirushi.A.araware).toBe("Kitsunebi")
		expect(Tojo.susumeru(hyo, "A", 0.25, true, false, PARAMS)).toBe("Kemuri")
		expect(hyo.shirushi.A.araware).toBe("Kitsunebi")
		-- 省けば無い
		Tojo.tateru(hyo, "B", "Saiki", 0)
		expect(hyo.shirushi.B.araware).toBe(nil)
	end
)

test("値は Config の Tojo 節（仮）", function()
	expect(Config.Tojo).toEqual({ Okure = 0.2, Takasa = 2.5, Kasane = true })
end)
