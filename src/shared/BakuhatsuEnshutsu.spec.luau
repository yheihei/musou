--!strict
local BakuhatsuEnshutsu = require("./BakuhatsuEnshutsu")
local Config = require("./Config")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- Config.luau の値を調整してもテストが揺れないよう、演出の秒と大きさを固定する
local PARAMS: BakuhatsuEnshutsu.Params = {
	Rate = 1 / 3,
	Power = 80,
	HeisuRate = 0.5,
	Knockback = 60,
	Enshutsu = {
		SenkoTime = 0.25,
		SenkoOkisa = 8,
		SenkoTakasa = 3,
		HashiraTime = 0.4,
		HashiraTakasa = 30,
		HashiraFuto = 1.5,
		WaTime = 0.55,
		WaHaba = 1.6,
		WaHankei = 24,
		WaUsusa = 0.1,
		KemuriTime = 0.9,
		KemuriKazu = 6,
		KemuriKyori = 8,
		KemuriAgari = 2,
		KemuriHajime = 3,
		KemuriOkisa = 8,
		KemuriUsusa = 0.4,
	},
}
local E = PARAMS.Enshutsu
local STEP = 0.01

local function sourceOf(path: string): string
	local source = testkit.readFile(path)
	if not source then
		error(`{path} が読めない`)
	end
	return source :: string
end

local function countOf(source: string, needle: string): number
	local count = 0
	local start = 1
	while true do
		local first, last = string.find(source, needle, start, true)
		if not first then
			return count
		end
		count += 1
		start = (last :: number) + 1
	end
end

-- ファイルの一番外の local function name の中身（定義の行から、行の頭の end まで）
local function bodyOf(source: string, name: string): string
	local first = string.find(source, `\nlocal function {name}(`, 1, true)
	if not first then
		error(`local function {name} が無い`)
	end
	local last = string.find(source, "\nend\n", first, true)
	if not last then
		error(`local function {name} の終わりが無い`)
	end
	return string.sub(source, first, last + 4)
end

test(
	"届いた値は、拠点の ID と有限の中心と、0 より大きい輪の半径のときだけ受け付ける",
	function()
		local ok = { kyoten = "Nishi", x = -3220, y = 12.5, z = 60, hankei = 40 }
		expect(BakuhatsuEnshutsu.isBakuhatsu(ok)).toBe(true)
		expect(BakuhatsuEnshutsu.isBakuhatsu(nil)).toBe(false)
		expect(BakuhatsuEnshutsu.isBakuhatsu("Nishi")).toBe(false)
		local function with(key: string, value: any): { [string]: any }
			local copy: { [string]: any } = table.clone(ok)
			copy[key] = value
			return copy
		end
		expect(BakuhatsuEnshutsu.isBakuhatsu(with("kyoten", ""))).toBe(false)
		expect(BakuhatsuEnshutsu.isBakuhatsu(with("kyoten", 1))).toBe(false)
		expect(BakuhatsuEnshutsu.isBakuhatsu(with("kyoten", "Ni shi"))).toBe(false)
		expect(BakuhatsuEnshutsu.isBakuhatsu(with("kyoten", string.rep("a", 65)))).toBe(false)
		expect(BakuhatsuEnshutsu.isBakuhatsu(with("x", "1"))).toBe(false)
		expect(BakuhatsuEnshutsu.isBakuhatsu(with("y", 0 / 0))).toBe(false)
		expect(BakuhatsuEnshutsu.isBakuhatsu(with("z", math.huge))).toBe(false)
		expect(BakuhatsuEnshutsu.isBakuhatsu(with("hankei", 0))).toBe(false)
		expect(BakuhatsuEnshutsu.isBakuhatsu(with("hankei", -5))).toBe(false)
		expect(BakuhatsuEnshutsu.isBakuhatsu(with("hankei", 1001))).toBe(false)
		expect(BakuhatsuEnshutsu.isBakuhatsu(with("hankei", nil))).toBe(false)
	end
)

test(
	"輪が広がりきる半径は拠点の範囲の縦と横の大きい方の半分で、大きさが分からなければ WaHankei",
	function()
		expect(BakuhatsuEnshutsu.hankeiOf(80, 80, PARAMS)).toBeNear(40)
		expect(BakuhatsuEnshutsu.hankeiOf(60, 100, PARAMS)).toBeNear(50)
		expect(BakuhatsuEnshutsu.hankeiOf(nil, nil, PARAMS)).toBeNear(24)
		expect(BakuhatsuEnshutsu.hankeiOf(0, 0, PARAMS)).toBeNear(24)
		expect(BakuhatsuEnshutsu.hankeiOf(nil, nil)).toBeNear(Config.Bakuhawana.Enshutsu.WaHankei)
	end
)

test(
	"短い演出で、閃光は 0.3 秒、全体は 1 秒の内に消えきり、それより後は何も見えない（画面を覆う長いフラッシュにしない）",
	function()
		local jikan = BakuhatsuEnshutsu.jikanOf(PARAMS)
		expect(jikan).toBeNear(0.9)
		for _, params in { PARAMS, Config.Bakuhawana } do
			local e = params.Enshutsu
			expect(e.SenkoTime <= 0.3).toBe(true)
			expect(BakuhatsuEnshutsu.jikanOf(params) <= 1).toBe(true)
		end
		expect(BakuhatsuEnshutsu.jotaiOf(0, 40, PARAMS).mieru).toBe(true)
		expect(BakuhatsuEnshutsu.jotaiOf(jikan - STEP, 40, PARAMS).mieru).toBe(true)
		for _, t in { jikan, jikan + 0.5, 10 } do
			local jotai = BakuhatsuEnshutsu.jotaiOf(t, 40, PARAMS)
			expect(jotai.mieru).toBe(false)
			expect(jotai.senko.mieru or jotai.hashira.mieru or jotai.wa.mieru or jotai.kemuri.mieru).toBe(false)
		end
		-- 閃光の玉と柱は、輪と煙より先に消える
		expect(BakuhatsuEnshutsu.jotaiOf(E.SenkoTime, 40, PARAMS).senko.mieru).toBe(false)
		expect(BakuhatsuEnshutsu.jotaiOf(E.HashiraTime, 40, PARAMS).hashira.mieru).toBe(false)
		expect(BakuhatsuEnshutsu.jotaiOf(E.HashiraTime, 40, PARAMS).wa.mieru).toBe(true)
		expect(BakuhatsuEnshutsu.jotaiOf(E.WaTime, 40, PARAMS).kemuri.mieru).toBe(true)
	end
)

test(
	"輪は中心から広がり、消えきる時に拠点の範囲の端に届いて越えず、広がるほど薄くなる",
	function()
		for _, hankei in { 24, 40, 60 } do
			local mae = BakuhatsuEnshutsu.jotaiOf(0, hankei, PARAMS).wa
			expect(mae.hankei).toBeNear(0)
			expect(mae.ususa).toBeNear(E.WaUsusa)
			local t = STEP
			while t < E.WaTime do
				local wa = BakuhatsuEnshutsu.jotaiOf(t, hankei, PARAMS).wa
				expect(wa.mieru).toBe(true)
				expect(wa.hankei >= mae.hankei).toBe(true)
				expect(wa.hankei <= hankei).toBe(true)
				expect(wa.ususa > mae.ususa).toBe(true)
				mae = wa
				t += STEP
			end
			expect(mae.hankei > hankei * 0.99).toBe(true)
			expect(BakuhatsuEnshutsu.jotaiOf(E.WaTime, hankei, PARAMS).wa.hankei).toBeNear(hankei)
		end
	end
)

test(
	"閃光の玉は初めが一番濃く、膨らみながら薄れ、縦の柱は伸びながら細くなって薄れる",
	function()
		local mae = BakuhatsuEnshutsu.jotaiOf(0, 40, PARAMS)
		expect(mae.senko.ususa).toBeNear(0)
		expect(mae.hashira.ususa).toBeNear(0)
		expect(mae.hashira.futosa).toBeNear(E.HashiraFuto)
		local t = STEP
		while t < E.HashiraTime do
			local jotai = BakuhatsuEnshutsu.jotaiOf(t, 40, PARAMS)
			if t < E.SenkoTime then
				expect(jotai.senko.okisa >= mae.senko.okisa).toBe(true)
				expect(jotai.senko.okisa <= E.SenkoOkisa).toBe(true)
				expect(jotai.senko.ususa >= mae.senko.ususa).toBe(true)
			end
			expect(jotai.hashira.takasa >= mae.hashira.takasa).toBe(true)
			expect(jotai.hashira.takasa <= E.HashiraTakasa).toBe(true)
			expect(jotai.hashira.futosa < mae.hashira.futosa).toBe(true)
			expect(jotai.hashira.ususa > mae.hashira.ususa).toBe(true)
			mae = jotai
			t += STEP
		end
	end
)

test(
	"閃光の玉と墨の煙は中心の近くに収まり、輪の内側にある（中心が見え、拠点の戦場を覆わない）",
	function()
		for _, params in { PARAMS, Config.Bakuhawana } do
			local e = params.Enshutsu
			local hankei = BakuhatsuEnshutsu.hankeiOf(nil, nil, params)
			local t = 0
			while t < BakuhatsuEnshutsu.jikanOf(params) do
				local jotai = BakuhatsuEnshutsu.jotaiOf(t, hankei, params)
				expect(jotai.senko.okisa / 2 <= hankei / 4).toBe(true)
				expect(jotai.kemuri.kyori + jotai.kemuri.okisa / 2 <= hankei / 2).toBe(true)
				expect(jotai.hashira.futosa <= e.HashiraFuto).toBe(true)
				t += STEP
			end
		end
	end
)

test(
	"墨の煙の玉は、中心の周りに等しい間で並び、下の面が上がった高さに来て、膨らみながら薄れる",
	function()
		local mae = BakuhatsuEnshutsu.jotaiOf(0, 40, PARAMS).kemuri
		expect(mae.kyori).toBeNear(E.KemuriKyori / 2)
		expect(mae.okisa).toBeNear(E.KemuriHajime)
		expect(mae.ususa).toBeNear(E.KemuriUsusa)
		local t = STEP
		while t < E.KemuriTime do
			local jotai = BakuhatsuEnshutsu.jotaiOf(t, 40, PARAMS)
			local kemuri = jotai.kemuri
			expect(kemuri.kyori >= mae.kyori and kemuri.kyori <= E.KemuriKyori).toBe(true)
			expect(kemuri.okisa >= mae.okisa and kemuri.okisa <= E.KemuriOkisa).toBe(true)
			expect(kemuri.ususa > mae.ususa).toBe(true)
			local angles = {}
			for index = 1, E.KemuriKazu do
				local dx, dy, dz = BakuhatsuEnshutsu.kemuriIchiOf(index, jotai, PARAMS)
				expect(math.sqrt(dx * dx + dz * dz)).toBeNear(kemuri.kyori)
				expect(dy - kemuri.okisa / 2).toBeNear(kemuri.agari)
				table.insert(angles, math.atan2(dz, dx) % (2 * math.pi))
			end
			table.sort(angles)
			for index = 2, #angles do
				expect(angles[index] - angles[index - 1]).toBeNear(2 * math.pi / E.KemuriKazu)
			end
			mae = kemuri
			t += STEP
		end
	end
)

test(
	"現地の演出は爆発の1か所だけで送り、罠を外した後に送る。割合を越えずに制圧で外すときとステージの終わりでは送らない",
	function()
		local service = sourceOf("src/server/Services/BakuhawanaService.luau")
		-- 前の仮の見た目（Explosion と広がる火の玉）は出さない
		expect(countOf(service, 'Instance.new("Explosion")')).toBe(0)
		expect(countOf(service, "showBlast")).toBe(0)
		-- 送るのは sendEnshutsu の1か所で、呼ぶのは爆発（explode）の1か所
		expect(countOf(service, "enshutsuRemote:FireClient(")).toBe(1)
		expect(countOf(bodyOf(service, "sendEnshutsu"), "enshutsuRemote:FireClient(")).toBe(1)
		expect(countOf(service, "sendEnshutsu(")).toBe(2)
		local explode = bodyOf(service, "explode")
		expect(countOf(explode, "sendEnshutsu(kyotenId, center, trap)")).toBe(1)
		-- 爆発は、仕掛けた罠の拠点の耐久が割合を上から下へ越えたときの1か所から呼び、呼んだら罠を先に外す（同じ罠で二度爆発しない）
		expect(countOf(service, "explode(")).toBe(2)
		expect(countOf(bodyOf(service, "onTaikyuChanging"), "explode(kyotenId, trap)")).toBe(1)
		local hazusu = string.find(explode, "traps[kyotenId] = nil", 1, true)
		local okuru = string.find(explode, "sendEnshutsu(", 1, true)
		expect(hazusu ~= nil and okuru ~= nil and (hazusu :: number) < (okuru :: number)).toBe(true)
		-- 墨帯のカットイン（実発火）も爆発の中で1回だけ
		expect(countOf(explode, 'HikeiService.hakka(trap.effect, "Bakuhatsu", kyotenId)')).toBe(1)
		-- 割合を越えない制圧（onSeiatsu）と、効果の終わり（finish。爆発の後・制圧・ステージの終わり）では、演出もカットインも出さない
		for _, name in { "onSeiatsu", "finish" } do
			local body = bodyOf(service, name)
			expect(countOf(body, "sendEnshutsu(")).toBe(0)
			expect(countOf(body, "explode(")).toBe(0)
			expect(countOf(body, "HikeiService.hakka(")).toBe(0)
		end
	end
)

test(
	"クライアントは知らせ1回に演出を1つ、戦場の中にだけ出し、カットインや画面を覆う板で代用しない",
	function()
		local controller = sourceOf("src/client/Controllers/BakuhatsuController.luau")
		expect(countOf(controller, "OnClientEvent:Connect(")).toBe(1)
		expect(countOf(controller, "BakuhatsuEnshutsu.isBakuhatsu(value)")).toBe(1)
		expect(countOf(controller, "dasu(bakuhatsu)")).toBe(1)
		-- 作るのは戦場の部品（Part）と、それをまとめる Model と Folder だけ（画面の部品は作らない）
		local made = {}
		for className in string.gmatch(controller, 'Instance%.new%("(%w+)"%)') do
			made[className] = true
		end
		expect(made).toEqual({ Folder = true, Model = true, Part = true })
		for _, needle in { "PlayerGui", "SumiobiHyoji", "DaiEnshutsuKanri" } do
			expect(countOf(controller, needle)).toBe(0)
		end
		-- 部品は当たり判定・接触・空間クエリ（カメラの寄り）から外す
		expect(countOf(controller, "part.CanCollide = false")).toBe(1)
		expect(countOf(controller, "part.CanTouch = false")).toBe(1)
		expect(countOf(controller, "part.CanQuery = false")).toBe(1)
		local init = sourceOf("src/client/init.client.luau")
		expect(countOf(init, "BakuhatsuController.start()")).toBe(1)
	end
)
