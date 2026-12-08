--!strict
local Config = require("./Config")
local Stages = require("./Stages")
local Tenki = require("./Tenki")
local Tobidogu = require("./Tobidogu")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- 値を固定した節（Config.luau の値を調整してもテストが揺れないように。Kae は景色の側の spec が確かめる）
local P: Config.TenkiSection = {
	Kirikae = 4,
	Ame = { FuriMachi = 2, FuriByo = 2, YamiByo = 4 },
	Kaminari = { At = { 1, 1.5 }, Hikari = 0.4, HikariYowai = 0.1, Byo = 0.5, Oto = "TenkiKaminari" },
	Tsubu = {
		Texture = "",
		Rate = 200,
		OmoiBai = 0.5,
		ChiisaiBai = 0.5,
		Haba = 80,
		Takasa = 2,
		Ue = 30,
		Mae = 20,
		Jumyo = { 0.5, 0.6 },
		Hayasa = { 80, 100 },
		Kaze = { 0, 0, 0 },
		Okisa = 0.3,
		Nobashi = 2,
		Toumei = 0.5,
		Iro = { 255, 255, 255 },
		Hikari = 0,
	},
	SerifuMachi = 0.5,
	Kae = {},
}

-- 時刻 100 に晴れから雨へ切り替えた状態
local function ameNi(): Tenki.Jotai
	return Tenki.kaeru(Tenki.newJotai(), "Ame", 100)
end

test("天気は晴れ・曇り・雨の 3 つ。窓口の文字は大文字と小文字を問わない", function()
	expect(Tenki.narabi()).toEqual({ "Hare", "Kumori", "Ame" })
	for _, tenki in Tenki.narabi() do
		expect(Tenki.isTenki(tenki)).toBe(true)
		expect(Tenki.parse(string.lower(tenki))).toBe(tenki)
		expect(Tenki.parse(string.upper(tenki))).toBe(tenki)
	end
	expect(Tenki.isTenki("Yuki")).toBe(false)
	expect(Tenki.isTenki(nil)).toBe(false)
	expect(Tenki.parse("yuki")).toBe(nil)
	expect(Tenki.parse(1)).toBe(nil)
	expect(Tenki.parse(nil)).toBe(nil)
end)

test("ステージの始めの天気は欄の値。欄が無い・天気でない値は晴れ", function()
	expect(Tenki.hajimeOf(nil)).toBe("Hare")
	expect(Tenki.hajimeOf("Ame")).toBe("Ame")
	expect(Tenki.hajimeOf("Kumori")).toBe("Kumori")
	expect(Tenki.hajimeOf("Yuki")).toBe("Hare")
	expect(Tenki.hajimeOf(3)).toBe("Hare")
end)

test(
	"伊賀1〜3 に天気の欄は無く、晴れで始まる（今までどおり）。欄を書くステージは天気の名前で書く",
	function()
		for id, stage in Stages.definitions do
			if stage.tenki ~= nil then
				expect(Tenki.isTenki(stage.tenki)).toBe(true)
			end
			expect(Stages.tenkiOf(id)).toBe(stage.tenki)
		end
		for _, id in { "Iga1", "Iga2Shin", "Iga3" } do
			expect(Stages.get(id) ~= nil).toBe(true)
			expect(Stages.tenkiOf(id)).toBe(nil)
			expect(Tenki.hajimeOf(Stages.tenkiOf(id))).toBe("Hare")
		end
		expect(Stages.tenkiOf(nil)).toBe(nil)
		expect(Stages.tenkiOf("Nai")).toBe(nil)
	end
)

test("始めからの天気は、切り替わった時刻が 0 で、経過は無限（演出なし）", function()
	local hare = Tenki.newJotai()
	expect(hare).toEqual({ tenki = "Hare", mae = "Hare", kawattaAt = 0 })
	expect(Tenki.keikaOf(hare, 50)).toBe(math.huge)
	local ame = Tenki.newJotai("Ame")
	expect(ame).toEqual({ tenki = "Ame", mae = "Ame", kawattaAt = 0 })
	expect(Tenki.soraOf(ame, 50, P)).toBe(1)
	expect(Tenki.furiOf(ame, 50, P)).toBe(1)
	expect(Tenki.futteiruKa(ame, 50, P)).toBe(true)
	expect(Tenki.kaminariOf(ame, nil, math.huge, P)).toEqual({})
	expect(Tenki.kaminariOf(ame, 0, math.huge, P)).toEqual({})
end)

test(
	"切り替えると前の天気と時刻を覚える。同じ天気への切り替えは何も変えない",
	function()
		local ame = ameNi()
		expect(ame).toEqual({ tenki = "Ame", mae = "Hare", kawattaAt = 100 })
		expect(Tenki.kaeru(ame, "Ame", 130)).toBe(ame)
		expect(Tenki.kaeru(ame, "Kumori", 130)).toEqual({ tenki = "Kumori", mae = "Ame", kawattaAt = 130 })
		expect(Tenki.keikaOf(ame, 103.5)).toBe(3.5)
		-- 画面の時刻がサーバーより遅れていても負にしない
		expect(Tenki.keikaOf(ame, 99)).toBe(0)
	end
)

test("状態は 1 つの文字列で書いて読み戻せる。形の合わない値は始めから晴れ", function()
	local ame = Tenki.kaeru(Tenki.newJotai("Kumori"), "Ame", 1765152000.125)
	local text = Tenki.textOf(ame)
	expect(text).toBe("Ame;Kumori;1765152000.125")
	expect(Tenki.yomu(text)).toEqual(ame)
	expect(Tenki.yomu(Tenki.textOf(Tenki.newJotai()))).toEqual(Tenki.newJotai())
	for _, warui in { nil, 1, "", "Ame", "Ame;Hare", "Yuki;Hare;1", "Ame;Yuki;1", "Ame;Hare;x", "Ame;Hare;1;2" } do
		expect(Tenki.yomu(warui)).toEqual(Tenki.newJotai())
	end
end)

test("空・霧・光は、Kirikae 秒でなめらかに前の天気の姿から今の天気の姿へ寄る", function()
	local ame = ameNi()
	expect(Tenki.soraOf(ame, 100, P)).toBe(0)
	expect(Tenki.soraOf(ame, 102, P)).toBeNear(0.5, 1e-9)
	expect(Tenki.soraOf(ame, 104, P)).toBe(1)
	expect(Tenki.soraOf(ame, 500, P)).toBe(1)
	local mae = 0
	for i = 1, 40 do
		local w = Tenki.soraOf(ame, 100 + i / 10, P)
		expect(w >= mae).toBe(true)
		mae = w
	end
end)

test(
	"雨へ切り替わると FuriMachi 秒待ってから降り出し、FuriByo 秒で降りきる。サーバーの「雨」も同じ時に始まる",
	function()
		local ame = ameNi()
		expect(Tenki.furiOf(ame, 100, P)).toBe(0)
		expect(Tenki.furiOf(ame, 101.9, P)).toBe(0)
		expect(Tenki.futteiruKa(ame, 101.9, P)).toBe(false)
		expect(Tenki.futteiruKa(ame, 102, P)).toBe(true)
		expect(Tenki.furiOf(ame, 103, P)).toBeNear(0.5, 1e-9)
		expect(Tenki.furiOf(ame, 104, P)).toBe(1)
		expect(Tenki.furiOf(ame, 900, P)).toBe(1)
		expect(Tenki.futteiruKa(ame, 900, P)).toBe(true)
		-- 画面の粒が出ている間（強さ > 0）は、サーバーも雨（鉄砲が撃たない）
		for i = 0, 60 do
			local now = 100 + i / 10
			if Tenki.furiOf(ame, now, P) > 0 then
				expect(Tenki.futteiruKa(ame, now, P)).toBe(true)
			end
		end
	end
)

test(
	"雨からほかの天気へ切り替わると、サーバーの「雨」はすぐ終わり、粒は YamiByo 秒で消える。雨の絡まない切り替わりは降らない",
	function()
		local hare = Tenki.kaeru(Tenki.newJotai("Ame"), "Hare", 200)
		expect(Tenki.futteiruKa(hare, 200, P)).toBe(false)
		expect(Tenki.furiOf(hare, 200, P)).toBe(1)
		expect(Tenki.furiOf(hare, 202, P)).toBeNear(0.5, 1e-9)
		expect(Tenki.furiOf(hare, 204, P)).toBe(0)
		expect(Tenki.furiOf(hare, 999, P)).toBe(0)
		local kumori = Tenki.kaeru(Tenki.newJotai(), "Kumori", 200)
		for _, now in { 200, 201, 210 } do
			expect(Tenki.furiOf(kumori, now, P)).toBe(0)
			expect(Tenki.futteiruKa(kumori, now, P)).toBe(false)
		end
		expect(Tenki.furiOf(Tenki.newJotai(), 5, P)).toBe(0)
		expect(Tenki.futteiruKa(Tenki.newJotai(), 5, P)).toBe(false)
	end
)

test(
	"雨の間、屋根の下の印の無い飛び道具の隊は撃てない（#402 の決まりへ渡す）",
	function()
		local ame = ameNi()
		expect(Tobidogu.uteru(Tenki.futteiruKa(ame, 101, P), false)).toBe(true)
		expect(Tobidogu.uteru(Tenki.futteiruKa(ame, 103, P), false)).toBe(false)
		expect(Tobidogu.uteru(Tenki.futteiruKa(ame, 103, P), true)).toBe(true)
		expect(Tobidogu.uteru(Tenki.futteiruKa(Tenki.newJotai(), 103, P), false)).toBe(true)
	end
)

test(
	"雷は、雨へ切り替わった経過が雷の時刻をまたいだ瞬間を見た時だけ鳴らす。途中から見た画面・ほかの天気では鳴らさない",
	function()
		local ame = ameNi()
		expect(Tenki.kaminariOf(ame, 0, 0.9, P)).toEqual({})
		expect(Tenki.kaminariOf(ame, 0.9, 1, P)).toEqual({ 1 })
		expect(Tenki.kaminariOf(ame, 1, 1.2, P)).toEqual({})
		expect(Tenki.kaminariOf(ame, 1.2, 1.6, P)).toEqual({ 1.5 })
		-- 画面が止まっていた間の雷も、またいだ時に 1 回ずつ
		expect(Tenki.kaminariOf(ame, 0.5, 3, P)).toEqual({ 1, 1.5 })
		expect(Tenki.kaminariOf(ame, 3, 9, P)).toEqual({})
		-- 途中参加・範囲へ入り直した画面（まだ見ていなかった）は鳴らさない
		expect(Tenki.kaminariOf(ame, nil, 1.2, P)).toEqual({})
		expect(Tenki.kaminariOf(ame, nil, 40, P)).toEqual({})
		-- 全部を順に見ても、鳴るのは At の数だけ
		local kazu, mae = 0, 0
		for i = 1, 100 do
			local keika = i * 0.05
			kazu += #Tenki.kaminariOf(ame, mae, keika, P)
			mae = keika
		end
		expect(kazu).toBe(2)
		local kumori = Tenki.kaeru(Tenki.newJotai(), "Kumori", 100)
		expect(Tenki.kaminariOf(kumori, 0, 9, P)).toEqual({})
		local hare = Tenki.kaeru(Tenki.newJotai("Ame"), "Hare", 100)
		expect(Tenki.kaminariOf(hare, 0, 9, P)).toEqual({})
	end
)

test(
	"雷の光は鳴った瞬間がいちばん強く、Byo 秒で消える。動きを減らす設定では弱い",
	function()
		expect(Tenki.hikariOf(0, false, P)).toBe(0.4)
		expect(Tenki.hikariOf(0.25, false, P)).toBeNear(0.2, 1e-9)
		expect(Tenki.hikariOf(0.5, false, P)).toBe(0)
		expect(Tenki.hikariOf(3, false, P)).toBe(0)
		expect(Tenki.hikariOf(-1, false, P)).toBe(0)
		expect(Tenki.hikariOf(0, true, P)).toBe(0.1)
		expect(Tenki.hikariOf(0.25, true, P)).toBeNear(0.05, 1e-9)
	end
)

test("雨の粒は、重い端末と小さい画面で減らす。降っていなければ 0", function()
	expect(Tenki.tsubuRateOf(1, false, false, P)).toBe(200)
	expect(Tenki.tsubuRateOf(1, true, false, P)).toBe(100)
	expect(Tenki.tsubuRateOf(1, false, true, P)).toBe(100)
	expect(Tenki.tsubuRateOf(1, true, true, P)).toBe(50)
	expect(Tenki.tsubuRateOf(0.5, false, false, P)).toBe(100)
	expect(Tenki.tsubuRateOf(0, false, false, P)).toBe(0)
	expect(Tenki.tsubuRateOf(0, true, true, P)).toBe(0)
	expect(Tenki.tsubuRateOf(7, false, false, P)).toBe(200)
	expect(Tenki.tsubuDojiOf(false, false, P)).toBeNear(120, 1e-9)
	expect(Tenki.tsubuDojiOf(true, true, P)).toBeNear(30, 1e-9)
end)

test(
	"雨の粒の太さと透明度は、小さい画面だけ別の値（欄が無ければ PC と同じ）。重い端末かどうかでは変わらない（#401）",
	function()
		-- 欄の無い節は、どの画面も同じ
		local a, b = Tenki.tsubuMitameOf(false, P)
		expect({ a, b }).toEqual({ 0.3, 0.5 })
		a, b = Tenki.tsubuMitameOf(true, P)
		expect({ a, b }).toEqual({ 0.3, 0.5 })
		local q = table.clone(P)
		q.Tsubu = table.clone(P.Tsubu)
		q.Tsubu.ChiisaiOkisa = 0.9
		q.Tsubu.ChiisaiToumei = 0.2
		a, b = Tenki.tsubuMitameOf(false, q)
		expect({ a, b }).toEqual({ 0.3, 0.5 })
		a, b = Tenki.tsubuMitameOf(true, q)
		expect({ a, b }).toEqual({ 0.9, 0.2 })
		-- 片方だけ書いた節
		q.Tsubu.ChiisaiToumei = nil
		a, b = Tenki.tsubuMitameOf(true, q)
		expect({ a, b }).toEqual({ 0.9, 0.5 })
		-- 粒の数は変えない（太さと濃さだけ）
		expect(Tenki.tsubuRateOf(1, true, true, q)).toBe(Tenki.tsubuRateOf(1, true, true, P))
		-- Config の値: 小さい画面は PC より太く濃い。粒の数（スマホ幅 93.6）は増やしていない
		local p = Config.Tenki.Tsubu
		local okisa, toumei = Tenki.tsubuMitameOf(false)
		expect({ okisa, toumei }).toEqual({ p.Okisa, p.Toumei })
		local cOkisa, cToumei = Tenki.tsubuMitameOf(true)
		expect(cOkisa > okisa).toBe(true)
		expect(cToumei < toumei and cToumei >= 0).toBe(true)
		expect(Tenki.tsubuRateOf(1, true, true) <= 93.6 + 1e-6).toBe(true)
	end
)

test(
	"Config の値: 雷は降り出す前に鳴り、粒は ParticleEmitter 1 つで同時に 200 個まで、スマホは PC の半分より少ない",
	function()
		local p = Config.Tenki
		expect(p.Kirikae > 0).toBe(true)
		expect(p.Ame.FuriMachi > 0).toBe(true)
		expect(p.Ame.FuriByo > 0).toBe(true)
		expect(p.Ame.YamiByo > 0).toBe(true)
		expect(#p.Kaminari.At >= 1).toBe(true)
		local mae = 0
		for _, at in p.Kaminari.At do
			expect(at > mae).toBe(true)
			-- 光と光が重ならない
			expect(at - mae >= p.Kaminari.Byo).toBe(true)
			expect(at <= p.Ame.FuriMachi).toBe(true)
			mae = at
		end
		expect(p.Kaminari.Hikari > p.Kaminari.HikariYowai).toBe(true)
		expect(p.Kaminari.HikariYowai >= 0).toBe(true)
		expect(p.Kaminari.Hikari <= 0.6).toBe(true)
		expect(p.Tsubu.OmoiBai > 0 and p.Tsubu.OmoiBai < 1).toBe(true)
		expect(p.Tsubu.ChiisaiBai > 0 and p.Tsubu.ChiisaiBai < 1).toBe(true)
		expect(Tenki.tsubuDojiOf(false, false) <= 200).toBe(true)
		expect(Tenki.tsubuDojiOf(true, false) < Tenki.tsubuDojiOf(false, false)).toBe(true)
		expect(Tenki.tsubuDojiOf(true, true) < Tenki.tsubuDojiOf(false, false) / 2).toBe(true)
		expect(p.Tsubu.Nobashi >= -3 and p.Tsubu.Nobashi < 0).toBe(true)
		expect(p.Tsubu.Toumei >= 0 and p.Tsubu.Toumei < 1).toBe(true)
		expect(p.Tsubu.Jumyo[1] <= p.Tsubu.Jumyo[2]).toBe(true)
		expect(p.Tsubu.Hayasa[1] <= p.Tsubu.Hayasa[2]).toBe(true)
		-- 粒は地面より下まで落ちきる（カメラの上の箱から、寿命の間に箱の高さの 1.5 倍より長く落ちる）
		expect(p.Tsubu.Hayasa[1] * p.Tsubu.Jumyo[1] >= p.Tsubu.Ue * 1.5).toBe(true)
		expect(p.SerifuMachi >= 0).toBe(true)
		-- 晴れの変え方は書かない（晴れは行の姿のまま）
		expect(p.Kae.Hare).toBe(nil)
		expect(p.Kae.Kumori ~= nil).toBe(true)
		expect(p.Kae.Ame ~= nil).toBe(true)
	end
)
