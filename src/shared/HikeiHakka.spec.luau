--!strict
local Config = require("./Config")
local Hikei = require("./Hikei")
local HikeiHakka = require("./HikeiHakka")
local Sumiobi = require("./Sumiobi")
local Moji = require("./Moji")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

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

test(
	"実発火のある秘計は伏兵（奇襲）と爆破罠（爆発）で、どちらも秘計の定義にある",
	function()
		expect(HikeiHakka.kindOf("Fukuhei")).toBe("Kishu")
		expect(HikeiHakka.kindOf("Bakuhawana")).toBe("Bakuhatsu")
		for id in HikeiHakka.KIND_OF do
			expect(Hikei.get(id) ~= nil).toBe(true)
		end
		for _, id in { "Rakuseki", "Daikakei", "Hyoroko", "Chohatsu", "Kishinka", "Daikatsu" } do
			expect(HikeiHakka.kindOf(id)).toBe(nil)
		end
	end
)

test("正しい形の実発火の知らせだけを受け付ける", function()
	expect(HikeiHakka.isHakka({ hikei = "Fukuhei", kind = "Kishu" })).toBe(true)
	expect(HikeiHakka.isHakka({ hikei = "Bakuhawana", kind = "Bakuhatsu", kyoten = "Nishi" })).toBe(true)
	expect(HikeiHakka.isHakka(nil)).toBe(false)
	expect(HikeiHakka.isHakka("Kishu")).toBe(false)
	-- 秘計と種類が合わない・実発火の無い秘計・定義に無い秘計
	expect(HikeiHakka.isHakka({ hikei = "Fukuhei", kind = "Bakuhatsu" })).toBe(false)
	expect(HikeiHakka.isHakka({ hikei = "Kishinka", kind = "Kishu" })).toBe(false)
	expect(HikeiHakka.isHakka({ hikei = "Musou", kind = "Kishu" })).toBe(false)
	-- 拠点は文字列で、空でも長すぎてもいけない
	expect(HikeiHakka.isHakka({ hikei = "Bakuhawana", kind = "Bakuhatsu", kyoten = 1 })).toBe(false)
	expect(HikeiHakka.isHakka({ hikei = "Bakuhawana", kind = "Bakuhatsu", kyoten = "" })).toBe(false)
	expect(HikeiHakka.isHakka({ hikei = "Bakuhawana", kind = "Bakuhatsu", kyoten = string.rep("a", 65) })).toBe(false)
end)

test(
	"実発火の帯は、大きい文字に実発火の短文、札に秘計の名前、説明に何が起きたかを出す",
	function()
		expect(HikeiHakka.mojiOf({ hikei = "Fukuhei", kind = "Kishu", kyoten = nil })).toEqual({
			mei = "奇襲開始",
			fuda = "伏兵",
			setsumei = "潜ませた部隊が敵に襲いかかった",
		})
		expect(HikeiHakka.mojiOf({ hikei = "Bakuhawana", kind = "Bakuhatsu", kyoten = "Nishi" }, "西の砦")).toEqual({
			mei = "罠が炸裂",
			fuda = "爆破罠",
			setsumei = "西の砦に仕掛けた罠で敵を吹き飛ばした",
		})
		-- 拠点の表示名が分からなければ入れない
		local moji =
			HikeiHakka.mojiOf({ hikei = "Bakuhawana", kind = "Bakuhatsu", kyoten = "Nishi" }) :: Sumiobi.HikeiMoji
		expect(moji.setsumei).toBe("仕掛けた罠で拠点の敵を吹き飛ばした")
		-- 種類が合わない・実発火の無い秘計は出さない
		expect(HikeiHakka.mojiOf({ hikei = "Fukuhei", kind = "Bakuhatsu", kyoten = nil })).toBe(nil)
		expect(HikeiHakka.mojiOf({ hikei = "Kishinka", kind = "Kishu", kyoten = nil } :: any)).toBe(nil)
	end
)

test(
	"実発火の帯の名前の段（朱の印・短文・札）は、全角1字を文字の大きさの幅と見て、帯の濃い部分に入る",
	function()
		local h = Config.Sumiobi.Hikei
		for kind, mei in HikeiHakka.MEI do
			local hikeiId = if kind == "Kishu" then "Fukuhei" else "Bakuhawana"
			local fuda = (Hikei.get(hikeiId) :: any).displayName
			local width = h.MeiX
				+ h.InHaba
				+ h.Kan
				+ (utf8.len(mei) :: number) * h.MeiSize
				+ h.Kan
				+ (utf8.len(fuda) :: number) * h.FudaSize
				+ 14
			expect(width <= h.Haba * h.ObiKoi).toBe(true)
		end
	end
)

test("同じ仕掛けの実発火は1回だけ知らせる", function()
	local zumi = HikeiHakka.newZumi()
	local wana = {}
	local fukuhei = {}
	expect(HikeiHakka.ichidoDake(zumi, wana)).toBe(true)
	expect(HikeiHakka.ichidoDake(zumi, wana)).toBe(false)
	expect(HikeiHakka.ichidoDake(zumi, fukuhei)).toBe(true)
	expect(HikeiHakka.ichidoDake(zumi, fukuhei)).toBe(false)
	expect(HikeiHakka.ichidoDake(zumi, wana)).toBe(false)
end)

test("設置の帯を薄れ始める前ならつなぎ、薄れ始めていたら新しい帯にする", function()
	local hold = Sumiobi.jikanOf("Hikei")
	expect(HikeiHakka.tsunaguOf(0, hold)).toBe(true)
	expect(HikeiHakka.tsunaguOf(0.2, hold)).toBe(true)
	expect(HikeiHakka.tsunaguOf(hold, hold)).toBe(true)
	expect(HikeiHakka.tsunaguOf(hold + 0.01, hold)).toBe(false)
end)

test(
	"つないだ帯は、帯と顔を出し始めからの見え方のまま、名前の段と説明だけを替えた時から出し直し、出しておく秒数をそこから数え直す",
	function()
		local h = Config.Sumiobi.Hikei
		local hikeiTime, total = Sumiobi.jikanOf("Hikei")
		local kieru = total - hikeiTime
		for _, tsunagi in { 0.05, 0.2, 0.9, hikeiTime } do
			local hold = tsunagi + hikeiTime
			local t = 0
			while t < hold + kieru + 0.2 do
				local jotai = HikeiHakka.tsunagiJotaiOf(t, hold, tsunagi)
				local moto = Sumiobi.hikeiJotaiOf(t, hold)
				-- 帯・顔・濃さ・動きは、出しておく秒数を延ばした帯と同じ
				expect(jotai.mieru).toBe(moto.mieru)
				if jotai.mieru then
					expect(jotai.obi).toBeNear(moto.obi)
					expect(jotai.kao).toBeNear(moto.kao)
					expect(jotai.kaoX).toBeNear(moto.kaoX)
					expect(jotai.koi).toBeNear(moto.koi)
					expect(jotai.zureX).toBeNear(moto.zureX)
					if t < tsunagi then
						expect(jotai.mei).toBeNear(moto.mei)
						expect(jotai.setsumei).toBeNear(moto.setsumei)
					else
						local dt = t - tsunagi
						expect(jotai.mei).toBeNear(Sumiobi.easeOut(dt / h.MeiIn))
						local setsumeiAt = h.SetsumeiAt - h.MeiAt
						expect(jotai.setsumei).toBeNear(math.clamp((dt - setsumeiAt) / h.SetsumeiFade, 0, 1))
					end
					-- 替えてから出しておく秒数の間は薄れない
					if t <= hold then
						expect(jotai.koi).toBeNear(1)
					end
				end
				t += 0.01
			end
			-- 替えた直後は名前の段が見えず、MeiIn 秒で現れきる。消えきるのは替えてから HikeiTime + Kieru 秒
			expect(HikeiHakka.tsunagiJotaiOf(tsunagi, hold, tsunagi).mei).toBeNear(0)
			expect(HikeiHakka.tsunagiJotaiOf(tsunagi + h.MeiIn, hold, tsunagi).mei).toBeNear(1)
			expect(HikeiHakka.tsunagiJotaiOf(tsunagi + hikeiTime + kieru - 0.01, hold, tsunagi).mieru).toBe(true)
			expect(HikeiHakka.tsunagiJotaiOf(tsunagi + hikeiTime + kieru, hold, tsunagi).mieru).toBe(false)
		end
	end
)

test(
	"実発火を知らせるのは伏兵の奇襲と爆破罠の爆発の1か所ずつで、知らせるだけで使用記録と効果に触れない",
	function()
		local fukuhei = sourceOf("src/server/Services/FukuheiService.luau")
		expect(countOf(fukuhei, "HikeiService.hakka(")).toBe(1)
		expect(string.find(fukuhei, 'HikeiService.hakka(entry.effect, "Kishu")', 1, true) ~= nil).toBe(true)
		local bakuhawana = sourceOf("src/server/Services/BakuhawanaService.luau")
		expect(countOf(bakuhawana, "HikeiService.hakka(")).toBe(1)
		expect(string.find(bakuhawana, 'HikeiService.hakka(trap.effect, "Bakuhatsu", kyotenId)', 1, true) ~= nil).toBe(
			true
		)
		-- 実発火の知らせは本人にだけ送り、使用記録（markUsed）は秘計の発動の1か所だけ
		local service = sourceOf("src/server/Services/HikeiService.luau")
		expect(countOf(service, "Hikei.markUsed(")).toBe(1)
		expect(string.find(service, "hakkaRemote:FireClient(player, hakka)", 1, true) ~= nil).toBe(true)
		expect(countOf(service, "hakkaRemote:FireClient(")).toBe(1)
	end
)

test(
	"実発火の帯だけが味方部隊の苦戦を危機に数えず、設置の帯は今までどおり苦戦も危機に数える",
	function()
		local controller = sourceOf("src/client/Controllers/HikeiHakkaController.luau")
		-- 出すかと出し始めは、実発火の帯として DaiEnshutsuKanri に伝える
		expect(countOf(controller, 'DaiEnshutsuKanri.katachiOf("Hikei", true)')).toBe(1)
		expect(countOf(controller, 'DaiEnshutsuKanri.hajimeru("Hikei", jikan, true)')).toBe(1)
		expect(countOf(controller, "DaiEnshutsuKanri.hajimeru(")).toBe(1)
		-- 設置の帯（PC の枚とスマホの枚）は実発火の帯として伝えない
		for _, path in
			{ "src/client/Controllers/HUDController.luau", "src/client/Controllers/TouchControlsController.luau" }
		do
			local source = sourceOf(path)
			expect(countOf(source, 'DaiEnshutsuKanri.hajimeru("Hikei", jikan or HikeiMai.HIKARI_TIME)')).toBe(1)
			expect(countOf(source, 'DaiEnshutsuKanri.katachiOf("Hikei", true)')).toBe(0)
		end
		-- 苦戦は部隊の Kusen の出来事として見張り、孤立と上忍の退避・撤退はほかの出来事。体力は苦戦を数えずに見る
		local kanri = sourceOf("src/client/DaiEnshutsuKanri.luau")
		expect(countOf(kanri, 'watchFolder(BUTAI_FOLDER, "Kusen", "Kusen")')).toBe(1)
		expect(countOf(kanri, 'watchFolder(KYOTEN_FOLDER, "Koritsu", "Koritsu")')).toBe(1)
		expect(countOf(kanri, 'dekigoto("Gundan")')).toBe(1)
		expect(countOf(kanri, "DaiEnshutsu.tairyokuUchikiri(")).toBe(1)
	end
)

test("今の言語が en なら、実発火の帯の文は英語で出る（#392）", function()
	Moji.setGengo("en")
	local ok, err = pcall(function()
		expect(HikeiHakka.MEI.Kishu).toBe("Surprise Attack")
		local moji = HikeiHakka.mojiOf({ hikei = "Bakuhawana", kind = "Bakuhatsu" }, "Gate")
		assert(moji, "moji")
		expect(moji.mei).toBe("Trap Detonated")
		expect(moji.setsumei).toBe("Your trap at Gate blasted away enemies")
	end)
	-- ほかの spec は既定の ja で走る
	Moji.setGengo(Moji.KITEI)
	if not ok then
		error(err, 0)
	end
end)
