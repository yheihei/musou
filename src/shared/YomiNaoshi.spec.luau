--!strict
local YomiNaoshi = require("./YomiNaoshi")
local KobetsuKikan = require("./KobetsuKikan")
local Config = require("./Config")
local testkit = require("@testkit")

local test = testkit.test
local expect = testkit.expect

-- PlayerStore の記録 1 つの、読み込みに関わる部分だけの写し（PlayerStore と同じ順で YomiNaoshi を呼ぶ）
type Kiroku = {
	base: { string },
	pending: { string },
	data: { string },
	ready: boolean,
	loaded: boolean,
	yomiChu: boolean,
	written: number,
	sedai: number,
	suteta: number,
	miokutta: number,
	saigo: YomiNaoshi.Jotai,
}

local function atarashii(): Kiroku
	return {
		base = {},
		pending = {},
		data = {},
		ready = false,
		loaded = false,
		yomiChu = false,
		written = 0,
		sedai = 1,
		suteta = 0,
		miokutta = 0,
		saigo = "Chu",
	}
end

local function ateru(base: { string }, changes: { string }, from: number): { string }
	local result = table.clone(base)
	for index = from, #changes do
		table.insert(result, changes[index])
	end
	return result
end

-- 読んだ結果を取り込む（PlayerStore の torikomu と同じ）。stored は読めた記録（無ければ nil）、applied は読んだ記録に
-- 当たっているこの入室の変更の数
local function torikomu(kiroku: Kiroku, stored: { string }?, yometa: boolean, applied: number)
	if YomiNaoshi.saiyo({ iru = true, loaded = kiroku.loaded }) == "Suteru" then
		kiroku.suteta += 1
		return
	end
	if stored then
		kiroku.base = stored
	end
	kiroku.loaded = yometa
	kiroku.saigo = YomiNaoshi.kekka(yometa, stored == nil, stored ~= nil)
	local tobasu = YomiNaoshi.tobasu(applied, kiroku.written, #kiroku.pending)
	kiroku.data = ateru(kiroku.base, kiroku.pending, tobasu + 1)
end

-- 読み直しを始める（PlayerStore の yominaoshi の前半と同じ）。始めたら true
local function hajimeru(kiroku: Kiroku): boolean
	local toru = YomiNaoshi.toru({ iru = true, ready = kiroku.ready, loaded = kiroku.loaded, yomiChu = kiroku.yomiChu })
	if toru ~= "Toru" then
		kiroku.miokutta += 1
		return false
	end
	kiroku.yomiChu = true
	kiroku.sedai += 1
	return true
end

local function kaeru(kiroku: Kiroku, change: string)
	table.insert(kiroku.pending, change)
	table.insert(kiroku.data, change)
end

-- 溜めた変更を全部書けた（PlayerStore の save の成功と同じ）。written は DataStore に書けた記録
local function kaketa(kiroku: Kiroku, written: { string })
	kiroku.written += #kiroku.pending
	kiroku.pending = {}
	kiroku.base = written
	kiroku.saigo = YomiNaoshi.kaita(kiroku.loaded, kiroku.saigo)
	kiroku.loaded = true
	kiroku.data = table.clone(written)
end

test("読めている記録と、読み込みの途中の記録は取りに行かない", function()
	expect(YomiNaoshi.toru({ iru = false, ready = false, loaded = false, yomiChu = false })).toBe("Inai")
	-- 入室のときの読み込みの途中
	expect(YomiNaoshi.toru({ iru = true, ready = false, loaded = false, yomiChu = false })).toBe("Chu")
	-- 前の読み直しの途中（同じ人・同じストアの読み込みを重ねない）
	expect(YomiNaoshi.toru({ iru = true, ready = true, loaded = false, yomiChu = true })).toBe("Chu")
	-- 読めている（保存できたときも）
	expect(YomiNaoshi.toru({ iru = true, ready = true, loaded = true, yomiChu = false })).toBe("Sumi")
	-- 読み込めなかった記録だけ
	expect(YomiNaoshi.toru({ iru = true, ready = true, loaded = false, yomiChu = false })).toBe("Toru")
end)

test(
	"読み込みの世代は、実際に取りに行ったときだけ増える（連打と、読めた後の押し直しでは増えない）",
	function()
		local kiroku = atarashii()
		-- 入室のときの読み込みの途中に押した
		expect(hajimeru(kiroku)).toBe(false)
		expect(kiroku.sedai).toBe(1)
		torikomu(kiroku, nil, false, 0)
		kiroku.ready = true
		expect(kiroku.saigo).toBe("Kari")
		expect(hajimeru(kiroku)).toBe(true)
		expect(kiroku.sedai).toBe(2)
		-- 読み直しの途中の連打
		expect(hajimeru(kiroku)).toBe(false)
		expect(hajimeru(kiroku)).toBe(false)
		expect(kiroku.sedai).toBe(2)
		expect(kiroku.miokutta).toBe(3)
		kiroku.yomiChu = false
		torikomu(kiroku, { "a" }, true, 0)
		expect(kiroku.saigo).toBe("Atta")
		-- 読めた後は取り直さない
		expect(hajimeru(kiroku)).toBe(false)
		expect(kiroku.sedai).toBe(2)
	end
)

test("読み込む間に保存が成功したら、後から返った古い結果で上書きしない", function()
	local kiroku = atarashii()
	torikomu(kiroku, nil, false, 0)
	kiroku.ready = true
	expect(hajimeru(kiroku)).toBe(true)
	-- 読み直しが返る前に、変更を受けて保存が成功した（DataStore にあった a に b を当てた記録が返った）
	kaeru(kiroku, "b")
	kaketa(kiroku, { "a", "b" })
	expect(kiroku.saigo).toBe("Kaita")
	-- 読み直しは、保存の前の記録（a だけ）を持って返る
	kiroku.yomiChu = false
	torikomu(kiroku, { "a" }, true, 0)
	expect(kiroku.suteta).toBe(1)
	expect(kiroku.base).toEqual({ "a", "b" })
	expect(kiroku.data).toEqual({ "a", "b" })
	expect(kiroku.saigo).toBe("Kaita")
	expect(YomiNaoshi.saiyo({ iru = true, loaded = true })).toBe("Suteru")
	-- 読み込む間に抜けた人の結果も捨てる
	expect(YomiNaoshi.saiyo({ iru = false, loaded = false })).toBe("Suteru")
	expect(YomiNaoshi.saiyo({ iru = true, loaded = false })).toBe("Toru")
end)

test("溜めた変更は読み直しで消えず、読んだ記録に受けた順で一度だけ重なる", function()
	local kiroku = atarashii()
	torikomu(kiroku, nil, false, 0)
	kiroku.ready = true
	kaeru(kiroku, "x")
	kaeru(kiroku, "y")
	expect(hajimeru(kiroku)).toBe(true)
	kiroku.yomiChu = false
	torikomu(kiroku, { "a" }, true, 0)
	expect(#kiroku.pending).toBe(2)
	expect(kiroku.data).toEqual({ "a", "x", "y" })
end)

test(
	"書けたのに応答がエラーだった変更は、読んだ記録に入っているので重ねない（溜めた変更は残す）",
	function()
		local kiroku = atarashii()
		torikomu(kiroku, nil, false, 0)
		kiroku.ready = true
		kaeru(kiroku, "x")
		kaeru(kiroku, "y")
		expect(hajimeru(kiroku)).toBe(true)
		kiroku.yomiChu = false
		-- x は書けていた（履歴に 1 件目まで当たっている）。保存の応答は失敗で、written は 0 のまま
		torikomu(kiroku, { "a", "x" }, true, 1)
		expect(kiroku.data).toEqual({ "a", "x", "y" })
		expect(#kiroku.pending).toBe(2)
		expect(YomiNaoshi.tobasu(1, 0, 2)).toBe(1)
		-- 当たっている数が、書けたと確かめた数より少ないとき（履歴が古い）は飛ばさない
		expect(YomiNaoshi.tobasu(1, 3, 2)).toBe(0)
		-- 溜めた件数より多くは飛ばさない
		expect(YomiNaoshi.tobasu(9, 0, 2)).toBe(2)
	end
)

test(
	"保存済みの記録が無い正常な読み込みと、読み込めなかった仮の空の記録は別の名前",
	function()
		expect(YomiNaoshi.kekka(true, true, false)).toBe("Shinki")
		expect(YomiNaoshi.kekka(false, true, false)).toBe("Kari")
		expect(YomiNaoshi.kekka(true, false, true)).toBe("Atta")
		-- 値はあるが記録として読めない（新規として扱うが、無かったとは言わない）
		expect(YomiNaoshi.kekka(true, false, false)).toBe("Kowareta")
		-- 読み込めていないのは Kari だけ。途中は途中
		expect(YomiNaoshi.yometa("Shinki")).toBe(true)
		expect(YomiNaoshi.yometa("Atta")).toBe(true)
		expect(YomiNaoshi.yometa("Kowareta")).toBe(true)
		expect(YomiNaoshi.yometa("Kaita")).toBe(true)
		expect(YomiNaoshi.yometa("Keshita")).toBe(true)
		expect(YomiNaoshi.yometa("Kari")).toBe(false)
		expect(YomiNaoshi.yometa("Chu")).toBe(false)
		-- 途中の間は、最後に採った結果ではなく途中と出す
		expect(YomiNaoshi.ima(false, false, "Kari")).toBe("Chu")
		expect(YomiNaoshi.ima(true, true, "Kari")).toBe("Chu")
		expect(YomiNaoshi.ima(true, false, "Kari")).toBe("Kari")
		expect(YomiNaoshi.kaita(true, "Shinki")).toBe("Shinki")
		expect(YomiNaoshi.kaita(false, "Kari")).toBe("Kaita")
		expect(YomiNaoshi.bun("TokugiStudio", "Shinki", 1, 0, 2)).toBe("TokugiStudio:Shinki/1/0/2")
	end
)

test(
	"期限の後に読み直しが済んでも、終わった帰還の試行は送らない。次の本人の操作で見直して送る",
	function()
		local kiroku = atarashii()
		torikomu(kiroku, nil, false, 0)
		kiroku.ready = true
		-- 押した。読み直しを始めて、読み込みの途中として待つ
		expect(hajimeru(kiroku)).toBe(true)
		local function yosu(): KobetsuKikan.Kiroku
			local ima = YomiNaoshi.ima(kiroku.ready, kiroku.yomiChu, kiroku.saigo)
			return KobetsuKikan.kiroku(
				if ima == "Chu" then "Chu" elseif YomiNaoshi.yometa(ima) then "Yometa" else "Shippai",
				#kiroku.pending > 0,
				false
			)
		end
		expect(KobetsuKikan.matsu(yosu(), Config.Ido.HozonMachi - 0.1)).toBe("Matsu")
		-- 期限。試行はここで終わる（IdoService は待ちの輪を抜けて、もう記録を見ない）
		expect(KobetsuKikan.matsu(yosu(), Config.Ido.HozonMachi)).toBe("YomikomiJikangire")
		-- 期限の後に読めた。記録は読めた様子になるが、送る判断は誰も呼ばない
		kiroku.yomiChu = false
		torikomu(kiroku, { "a" }, true, 0)
		expect(yosu()).toBe("Sumi")
		-- 次の本人の操作（終わった直後の抑止の後）は新しい試行として受け付け、読み直さずにすぐ送る
		local uketsuke = KobetsuKikan.uketsuke({
			sento = true,
			phase = "Lobby",
			jotai = "Chushi",
			yokyu = 1,
			taisho = 1,
			iru = true,
			soshinChu = false,
			owatta = 10,
			now = 10 + Config.Ido.ModoruMachi,
		})
		expect(uketsuke).toBe("Ukeru")
		expect(hajimeru(kiroku)).toBe(false)
		expect(kiroku.sedai).toBe(2)
		expect(KobetsuKikan.matsu(yosu(), 0)).toBe("Okuru")
	end
)
