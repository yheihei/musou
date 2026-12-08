--!strict
local Config = require("./Config")
local Dankai = require("./Dankai")
local Haichi = require("./Haichi")
local Kosen = require("./Kosen")
local KotaiNarabi = require("./KotaiNarabi")
local Kyuchi = require("./Kyuchi")
local RemoteSchema = require("./RemoteSchema")
local Serifu = require("./Serifu")
local Shiki = require("./Shiki")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- Config.luau の値を調整しても変わらないよう、流れのテストでは決まった値を使う
local P: Kyuchi.Params = {
	Interval = 0.5,
	YochoByo = 1,
	SukueMaByo = 2.5,
	YochoKazu = 4,
	YochoHankei = 9,
	KashiraZure = 7,
	DojiJogen = 3,
	KasanenaiByo = 10,
	WaHankei = 10,
	WaKazu = 14,
	Tsuyosa = { Futsu = { TaoreruByo = 80, KashiraWari = 0.5 } },
	Shiki = { Futsu = { Tasuketa = 8, Utareta = 15, UtaretaTeki = 10 } },
	Mitame = { Fukuhei = { Araware = "Tsuchikemuri" }, Ito = { Araware = "Kumoito" } },
}

-- 作り物の表。段は Mae → Ban（罠の段）→ Ato。地域は中心 (0, 0)・(100, 0)…に 40 四方
local function teigiOf(id: string, kouho: { string }?): Dankai.Kyuchi
	return {
		id = id,
		dan = "Ban",
		chiiki = { kyoten = "K", zure = { x = 0, z = 0 }, size = { x = 40, z = 40 } },
		fukuhei = `Teki{id}`,
		aite = { kimekata = "Saisho", kouho = kouho },
		tsuyosa = "Futsu",
		shiki = "Futsu",
		mitame = "Fukuhei",
	}
end

local function stateOf(rows: { Dankai.Kyuchi }): Kyuchi.State
	local list: { Kyuchi.Wana } = {}
	for _, row in rows do
		table.insert(list, { teigi = row, jotai = "Machi" :: Kyuchi.Jotai, haitta = {}, tame = 0, heriGokei = 0 })
	end
	return { stageId = "Tsukurimono", danJun = { Mae = 1, Ban = 2, Ato = 3 }, list = list }
end

local function sho(id: string, x: number, z: number, health: number?): Kyuchi.Sho
	return { id = id, butai = `Mikata{id}`, x = x, z = z, health = health or 1000, heisu = 100 }
end

local function nyuryoku(fields: { [string]: any }): Kyuchi.Nyuryoku
	return {
		now = fields.now or 0,
		dt = fields.dt or 0.5,
		dan = fields.dan,
		zenbuSunda = fields.zenbuSunda,
		sho = fields.sho or {},
		chushin = fields.chushin or { A = { x = 0, z = 0 } },
		fukuhei = fields.fukuhei or {},
		nushiTaoreta = fields.nushiTaoreta,
	}
end

local function shuruiOf(dekigoto: { Kyuchi.Dekigoto }): { string }
	local list = {}
	for _, d in dekigoto do
		table.insert(list, `{d.shurui}:{d.wana}`)
	end
	return list
end

-- 罠 A を、将 Rei を相手に囲んだところまで進める（時刻 0 に発動、1 に囲む。伏兵は兵 40）
local function kakomu(state: Kyuchi.State, health: number?): Kyuchi.Sho
	local rei = sho("Rei", 5, 5, health)
	expect(shuruiOf(Kyuchi.susumeru(state, nyuryoku({ now = 0, dan = "Ban", sho = { rei } }), P))).toEqual({
		"Yocho:A",
	})
	expect(shuruiOf(Kyuchi.susumeru(state, nyuryoku({ now = 1, dan = "Ban", sho = { rei } }), P))).toEqual({
		"Kakomu:A",
	})
	return rei
end

test(
	"重ねない欄（#339）: 欄を書いた罠は、同じ段のほかの窮地が予兆・囲みの間と、済んでから KasanenaiByo 秒の間は発動しない",
	function()
		local a, b = teigiOf("A", { "Rei" }), teigiOf("B", { "Shion" })
		a.kasanenai, b.kasanenai = true, true
		local state = stateOf({ a, b })
		local chushin = { A = { x = 0, z = 0 }, B = { x = 100, z = 0 } }
		local rei, shion = sho("Rei", 0, 0), sho("Shion", 100, 0)
		local function susumu(now: number, fukuhei: { [string]: Kyuchi.Fukuhei }?): { string }
			return shuruiOf(
				Kyuchi.susumeru(
					state,
					nyuryoku({ now = now, dan = "Ban", sho = { rei, shion }, chushin = chushin, fukuhei = fukuhei }),
					P
				)
			)
		end
		-- 同じ見回りで 2 人とも中にいても、発動するのは 1 つだけ（同じ時刻は表の順）
		expect(susumu(0)).toEqual({ "Yocho:A" })
		-- 予兆・囲みの間は、もう 1 つは待つ
		expect(susumu(1)).toEqual({ "Kakomu:A" })
		local iru = { A = { kashira = true, heisu = 40 } }
		expect(
			shuruiOf(
				Kyuchi.susumeru(
					state,
					nyuryoku({ now = 2, dt = 0, dan = "Ban", sho = { rei, shion }, chushin = chushin, fukuhei = iru }),
					P
				)
			)
		).toEqual({})
		expect(Kyuchi.kasanenaiMachiKa(state, state.list[2], 2, P)).toBe(true)
		-- 頭を倒して救えた（時刻 20）。そこから 10 秒は空ける
		expect(susumu(20, { A = { kashira = false, heisu = 40 } })).toEqual({ "Tasuketa:A" })
		expect(susumu(29.5)).toEqual({})
		expect(Kyuchi.kasanenaiMachiKa(state, state.list[2], 29.9, P)).toBe(true)
		expect(Kyuchi.kasanenaiMachiKa(state, state.list[2], 30, P)).toBe(false)
		expect(susumu(30)).toEqual({ "Yocho:B" })
	end
)

test(
	"重ねない欄: 先に将が入った罠が先に出る（表の順は後でも）。倒されて済んだ時も空ける。欄の無い行は今までどおり重ねる",
	function()
		local a, b = teigiOf("A", { "Rei" }), teigiOf("B", { "Shion" })
		a.kasanenai, b.kasanenai = true, true
		local state = stateOf({ a, b })
		local chushin = { A = { x = 0, z = 0 }, B = { x = 100, z = 0 } }
		local rei, shion = sho("Rei", 0, 0), sho("Shion", 100, 0)
		-- 段の番が来る前から B の地域に紫苑、A の地域の外に令。番が来た見回りで B だけが入り、次に令が入る
		local soto = sho("Rei", 50, 0)
		expect(
			shuruiOf(
				Kyuchi.susumeru(state, nyuryoku({ now = 0, dan = "Ban", sho = { soto, shion }, chushin = chushin }), P)
			)
		).toEqual({ "Yocho:B" })
		-- 令が後から入っても、B が済むまで A は待つ
		expect(
			shuruiOf(
				Kyuchi.susumeru(state, nyuryoku({ now = 1, dan = "Ban", sho = { rei, shion }, chushin = chushin }), P)
			)
		).toEqual({ "Kakomu:B" })
		-- 紫苑が倒された（入力から消える）→ B は Utareta。A は 10 秒空けてから
		expect(shuruiOf(Kyuchi.susumeru(
			state,
			nyuryoku({
				now = 5,
				dan = "Ban",
				sho = { rei },
				chushin = chushin,
				fukuhei = { B = { kashira = true, heisu = 40 } },
			}),
			P
		))).toEqual({ "Utareta:B" })
		expect(
			shuruiOf(Kyuchi.susumeru(state, nyuryoku({ now = 14.5, dan = "Ban", sho = { rei }, chushin = chushin }), P))
		).toEqual({})
		expect(
			shuruiOf(Kyuchi.susumeru(state, nyuryoku({ now = 15, dan = "Ban", sho = { rei }, chushin = chushin }), P))
		).toEqual({
			"Yocho:A",
		})

		-- 同じ見回りで両方が発動できる時は、相手が入ったのが早い行から（A は表で先でも、紫苑が先に入っていれば B）
		local c, d = teigiOf("A", { "Rei" }), teigiOf("B", { "Shion" })
		c.kasanenai, d.kasanenai = true, true
		local jun = stateOf({ c, d })
		-- 上限 0 で発動を止めたまま、入った時刻だけ覚えさせる
		local tomeru = table.clone(P)
		tomeru.DojiJogen = 0
		expect(
			Kyuchi.susumeru(jun, nyuryoku({ now = 0, dan = "Ban", sho = { soto, shion }, chushin = chushin }), tomeru)
		).toEqual({})
		expect(
			Kyuchi.susumeru(jun, nyuryoku({ now = 1, dan = "Ban", sho = { rei, shion }, chushin = chushin }), tomeru)
		).toEqual({})
		expect(
			shuruiOf(
				Kyuchi.susumeru(jun, nyuryoku({ now = 2, dan = "Ban", sho = { rei, shion }, chushin = chushin }), P)
			)
		).toEqual({ "Yocho:B" })

		-- 欄の無い行は、同じ見回りで 2 つとも発動する（山場の同時の窮地。#343）
		local kasaneru = stateOf({ teigiOf("A", { "Rei" }), teigiOf("B", { "Shion" }) })
		expect(
			shuruiOf(
				Kyuchi.susumeru(
					kasaneru,
					nyuryoku({ now = 0, dan = "Ban", sho = { rei, shion }, chushin = chushin }),
					P
				)
			)
		).toEqual({ "Yocho:A", "Yocho:B" })
		expect(Kyuchi.kasanenaiMachiKa(kasaneru, kasaneru.list[2], 0, P)).toBe(false)
		-- 欄を片方だけに書くと、書いた行だけが待つ
		local e = teigiOf("B", { "Shion" })
		e.kasanenai = true
		local katahou = stateOf({ teigiOf("A", { "Rei" }), e })
		expect(
			shuruiOf(
				Kyuchi.susumeru(katahou, nyuryoku({ now = 0, dan = "Ban", sho = { rei, shion }, chushin = chushin }), P)
			)
		).toEqual({ "Yocho:A" })
	end
)

test(
	"発動 → 予兆 → 囲む → 救えた: 段の番が来るまでは何も起きず、番の間に相手の将が地域の中にいれば予兆、YochoByo 秒後に囲み、伏兵の頭が倒れたら救えた",
	function()
		local state = stateOf({ teigiOf("A", { "Rei" }) })
		local rei = sho("Rei", 5, 5)
		-- 前の段の間は、地域の中にいても発動しない
		expect(Kyuchi.susumeru(state, nyuryoku({ now = 0, dan = "Mae", sho = { rei } }), P)).toEqual({})
		expect(state.list[1].jotai).toBe("Machi")
		-- 番が来た時にもう中にいる将で発動する（外から入り直さなくてよい）
		local d = Kyuchi.susumeru(state, nyuryoku({ now = 10, dan = "Ban", sho = { rei } }), P)
		expect(d).toEqual({
			{ shurui = "Yocho", wana = "A", sho = "Rei", butai = "MikataRei", ichi = { x = 5, z = 5 } },
		} :: { Kyuchi.Dekigoto })
		-- 予兆の間は囲まない
		expect(Kyuchi.susumeru(state, nyuryoku({ now = 10.5, dan = "Ban", sho = { rei } }), P)).toEqual({})
		d = Kyuchi.susumeru(state, nyuryoku({ now = 11, dan = "Ban", sho = { rei } }), P)
		expect(d).toEqual({
			{ shurui = "Kakomu", wana = "A", sho = "Rei", butai = "MikataRei", ichi = { x = 5, z = 5 } },
		} :: { Kyuchi.Dekigoto })
		expect(state.list[1].hajimeHealth).toBe(1000)
		expect(#Kyuchi.kakomiListOf(state)).toBe(1)
		-- 囲んでいる間は体力が減る（兵が減っていなければ、1000 / 80 秒 = 毎秒 12.5。0.5 秒で 6.25 → 6 と端数）
		local fukuhei = { A = { kashira = true, heisu = 40 } }
		d = Kyuchi.susumeru(state, nyuryoku({ now = 11.5, dan = "Ban", sho = { rei }, fukuhei = fukuhei }), P)
		expect(d).toEqual({ { shurui = "Heri", wana = "A", sho = "Rei", ryo = 6 } } :: { Kyuchi.Dekigoto })
		-- 伏兵の頭が倒れたら救えた
		d = Kyuchi.susumeru(
			state,
			nyuryoku({ now = 12, dan = "Ban", sho = { rei }, fukuhei = { A = { kashira = false, heisu = 30 } } }),
			P
		)
		expect(d).toEqual({
			{
				shurui = "Tasuketa",
				wana = "A",
				sho = "Rei",
				butai = "MikataRei",
				ichi = { x = 5, z = 5 },
				riyu = "Kashira",
			},
		} :: { Kyuchi.Dekigoto })
		expect(state.list[1].jotai).toBe("Tasuketa")
		expect(state.list[1].owariAt).toBe(12)
		-- 終わった罠は二度と発動しない
		expect(Kyuchi.susumeru(state, nyuryoku({ now = 13, dan = "Ban", sho = { rei } }), P)).toEqual({})
	end
)

test("囲む兵を全部倒しても救えた（兵数が 0・伏兵の部隊が無くなった）", function()
	local state = stateOf({ teigiOf("A", { "Rei" }) })
	local rei = kakomu(state)
	local fukuhei = { A = { kashira = true, heisu = 40 } }
	Kyuchi.susumeru(state, nyuryoku({ now = 1.5, dan = "Ban", sho = { rei }, fukuhei = fukuhei }), P)
	local d = Kyuchi.susumeru(
		state,
		nyuryoku({ now = 2, dan = "Ban", sho = { rei }, fukuhei = { A = { kashira = true, heisu = 0 } } }),
		P
	)
	expect(shuruiOf(d)).toEqual({ "Tasuketa:A" })
	expect(d[1].riyu).toBe("Zenmetsu")
	-- 部隊ごと無くなった時（入力に無い）も同じ
	state = stateOf({ teigiOf("A", { "Rei" }) })
	rei = kakomu(state)
	Kyuchi.susumeru(state, nyuryoku({ now = 1.5, dan = "Ban", sho = { rei }, fukuhei = fukuhei }), P)
	d = Kyuchi.susumeru(state, nyuryoku({ now = 2, dan = "Ban", sho = { rei } }), P)
	expect(shuruiOf(d)).toEqual({ "Tasuketa:A" })
	expect(d[1].riyu).toBe("Zenmetsu")
	-- 出したはずの伏兵が 1 度も見えなければ、救えたにせず消す（士気を動かさない）
	state = stateOf({ teigiOf("A", { "Rei" }) })
	rei = kakomu(state)
	d = Kyuchi.susumeru(state, nyuryoku({ now = 1.5, dan = "Ban", sho = { rei } }), P)
	expect(shuruiOf(d)).toEqual({ "Kieta:A" })
	expect(d[1].riyu).toBe("FukuheiNashi")
end)

test(
	"救えなかった: 何もしなければ、囲まれた時の体力が TaoreruByo 秒で尽き、将が倒された見回りで終わる。兵が減ると減りは KashiraWari まで緩む",
	function()
		local state = stateOf({ teigiOf("A", { "Rei" }) })
		local rei = kakomu(state, 800)
		local fukuhei = { A = { kashira = true, heisu = 40 } }
		local now = 1
		local owari: { Kyuchi.Dekigoto }? = nil
		for _ = 1, 400 do
			now += 0.5
			local list = if rei.health > 0 then { rei } else {}
			local d = Kyuchi.susumeru(state, nyuryoku({ now = now, dan = "Ban", sho = list, fukuhei = fukuhei }), P)
			for _, item in d do
				if item.shurui == "Heri" then
					rei.health -= item.ryo :: number
				else
					owari = d
				end
			end
			if owari then
				break
			end
		end
		-- 体力 800 が毎秒 10 で減って 80 秒で尽き、次の見回りで倒されたと分かる
		expect(shuruiOf(owari :: { Kyuchi.Dekigoto })).toEqual({ "Utareta:A" })
		expect(now).toBe(1 + 80 + 0.5)
		expect(state.list[1].heriGokei).toBe(800)
		expect(state.list[1].riyu).toBe("Utareta")
		-- 減りの速さ: 兵が満ちていれば 体力 / TaoreruByo、半分なら 0.75 倍、0 でも頭の分（0.5 倍）が残る
		local t = P.Tsuyosa.Futsu
		expect(Kyuchi.hayasaOf(800, 40, 40, t)).toBe(10)
		expect(Kyuchi.hayasaOf(800, 20, 40, t)).toBe(7.5)
		expect(Kyuchi.hayasaOf(800, 0, 40, t)).toBe(5)
		-- 端数は持ち越す（0.5 秒に 6.25 ずつ → 6・6・6・7）
		local tame = 0
		local ryo: { number } = {}
		for _ = 1, 4 do
			local r, nokori = Kyuchi.heriOf(tame, 0.5, 1000, 40, 40, t)
			tame = nokori
			table.insert(ryo, r)
		end
		expect(ryo).toEqual({ 6, 6, 6, 7 })
	end
)

test(
	"時間では決まらない: 体力が残っている限り、どれだけ経っても囲んだままで、救えたにも救えなかったにもならない（制限時間なし。本人 2026-12-05 12:03）",
	function()
		local state = stateOf({ teigiOf("A", { "Rei" }) })
		local rei = kakomu(state)
		local fukuhei = { A = { kashira = true, heisu = 40 } }
		-- 体力を減らさずに（無敵・回復で減りが効かない場合）1 時間ぶん進める
		for i = 1, 7200 do
			local d = Kyuchi.susumeru(
				state,
				nyuryoku({ now = 1 + i * 0.5, dan = "Ban", sho = { rei }, fukuhei = fukuhei }),
				P
			)
			for _, item in d do
				expect(item.shurui).toBe("Heri")
			end
		end
		expect(state.list[1].jotai).toBe("Kakomi")
		-- 囲んでいる間に段が進んでも、決着まで続く（消えるのは発動していない罠だけ）
		local d = Kyuchi.susumeru(
			state,
			nyuryoku({ now = 4000, dan = "Ato", sho = { rei }, fukuhei = { A = { kashira = false, heisu = 5 } } }),
			P
		)
		expect(shuruiOf(d)).toEqual({ "Tasuketa:A" })
	end
)

test(
	"味方の将が来ないまま段が進んだ罠は、その段の終わりで消える。段が全部済んだ時も消える。番の前の罠は消えない",
	function()
		local state = stateOf({ teigiOf("A", { "Rei" }) })
		local soto = sho("Rei", 500, 500)
		expect(Kyuchi.susumeru(state, nyuryoku({ now = 0, dan = "Mae", sho = { soto } }), P)).toEqual({})
		expect(Kyuchi.susumeru(state, nyuryoku({ now = 1, dan = "Ban", sho = { soto } }), P)).toEqual({})
		local d = Kyuchi.susumeru(state, nyuryoku({ now = 2, dan = "Ato", sho = { soto } }), P)
		expect(shuruiOf(d)).toEqual({ "Kieta:A" })
		expect(d[1].riyu).toBe("DanOwari")
		-- 消えた後は、地域に入っても発動しない
		expect(Kyuchi.susumeru(state, nyuryoku({ now = 3, dan = "Ato", sho = { sho("Rei", 0, 0) } }), P)).toEqual({})
		-- 段が全部済んだ（今の段が無い）時も消える。今の段がまだ読めないだけ（zenbuSunda でない）なら消さない
		state = stateOf({ teigiOf("A", { "Rei" }) })
		expect(Kyuchi.susumeru(state, nyuryoku({ now = 0, dan = nil, sho = { sho("Rei", 0, 0) } }), P)).toEqual({})
		expect(state.list[1].jotai).toBe("Machi")
		d = Kyuchi.susumeru(state, nyuryoku({ now = 1, dan = nil, zenbuSunda = true }), P)
		expect(shuruiOf(d)).toEqual({ "Kieta:A" })
	end
)

test(
	"操作キャラでは発動しない。相手に書いていない将・部隊を失った将・兵の尽きた部隊・地域の外の将でも発動しない",
	function()
		local state = stateOf({ teigiOf("A", { "Rei" }) })
		-- 入力に並ぶのは味方の部隊を率いる将だけ（操作キャラは並ばない）。誰もいなければ何も起きない
		expect(Kyuchi.susumeru(state, nyuryoku({ now = 0, dan = "Ban" }), P)).toEqual({})
		-- 相手に書いていない将（カルマ）が中にいても発動しない
		expect(Kyuchi.susumeru(state, nyuryoku({ now = 1, dan = "Ban", sho = { sho("Karma", 0, 0) } }), P)).toEqual({})
		-- 部隊を失った将・兵の尽きた部隊
		local hitori = sho("Rei", 0, 0)
		hitori.butai = nil
		expect(Kyuchi.susumeru(state, nyuryoku({ now = 2, dan = "Ban", sho = { hitori } }), P)).toEqual({})
		local kara = sho("Rei", 0, 0)
		kara.heisu = 0
		expect(Kyuchi.susumeru(state, nyuryoku({ now = 3, dan = "Ban", sho = { kara } }), P)).toEqual({})
		-- 地域の外（縁は中）
		expect(Kyuchi.susumeru(state, nyuryoku({ now = 4, dan = "Ban", sho = { sho("Rei", 20.5, 0) } }), P)).toEqual({})
		expect(Kyuchi.chiikiNaka({ x = 0, z = 0 }, { x = 40, z = 40 }, 20, -20)).toBe(true)
		expect(Kyuchi.chiikiNaka({ x = 0, z = 0 }, { x = 40, z = 40 }, 0, 20.1)).toBe(false)
		-- 地域の中心がまだ読めない罠も発動しない
		expect(Kyuchi.susumeru(state, nyuryoku({ now = 5, dan = "Ban", sho = { sho("Rei", 0, 0) }, chushin = {} }), P)).toEqual({})
		expect(state.list[1].jotai).toBe("Machi")
	end
)

test(
	"近くにほかの味方の部隊がいても断られない（#320 の NearTeki）。相手を書かない罠は、最初に地域に入った将を囲む",
	function()
		-- 相手の将（令）と同じ所に、先に着いたカルマと結の隊がいても、令で発動する
		local state = stateOf({ teigiOf("A", { "Rei" }) })
		local d = Kyuchi.susumeru(
			state,
			nyuryoku({ now = 0, dan = "Ban", sho = { sho("Karma", 0, 0), sho("Yui", 1, 1), sho("Rei", 2, 2) } }),
			P
		)
		expect(shuruiOf(d)).toEqual({ "Yocho:A" })
		expect(d[1].sho).toBe("Rei")
		-- 相手を書かない罠: 先に入った将。同じ見回りで入ったら ID の順
		state = stateOf({ teigiOf("A", nil) })
		Kyuchi.susumeru(state, nyuryoku({ now = 0, dan = "Mae", sho = { sho("Yui", 0, 0) } }), P)
		d = Kyuchi.susumeru(
			state,
			nyuryoku({ now = 1, dan = "Ban", sho = { sho("Yui", 0, 0), sho("Karma", 0, 0) } }),
			P
		)
		expect(d[1].sho).toBe("Karma")
		-- 上限で待たされている間に入った順を覚える（先に入った結が先）
		local p2 = table.clone(P)
		p2.DojiJogen = 0
		state = stateOf({ teigiOf("A", nil) })
		Kyuchi.susumeru(state, nyuryoku({ now = 0, dan = "Ban", sho = { sho("Yui", 0, 0) } }), p2)
		Kyuchi.susumeru(state, nyuryoku({ now = 1, dan = "Ban", sho = { sho("Yui", 0, 0), sho("Karma", 0, 0) } }), p2)
		d = Kyuchi.susumeru(
			state,
			nyuryoku({ now = 2, dan = "Ban", sho = { sho("Yui", 0, 0), sho("Karma", 0, 0) } }),
			P
		)
		expect(d[1].sho).toBe("Yui")
		-- 相手を何人か書いた罠が同じ見回りで見つけたら、書いた順
		state = stateOf({ teigiOf("A", { "Shion", "Anne" }) })
		d = Kyuchi.susumeru(
			state,
			nyuryoku({ now = 0, dan = "Ban", sho = { sho("Anne", 0, 0), sho("Shion", 0, 0) } }),
			P
		)
		expect(d[1].sho).toBe("Shion")
	end
)

test(
	"同時に窮地の将は DojiJogen 人まで（予兆の間も数える）。4 つ目の罠は仕掛かったまま待ち、1 人が決着したら発動する。同じ将を 2 つの罠が囲まない",
	function()
		local rows = { teigiOf("A", nil), teigiOf("B", nil), teigiOf("C", nil), teigiOf("D", nil) }
		local chushin = {
			A = { x = 0, z = 0 },
			B = { x = 100, z = 0 },
			C = { x = 200, z = 0 },
			D = { x = 300, z = 0 },
		}
		local shoList = { sho("S1", 0, 0), sho("S2", 100, 0), sho("S3", 200, 0), sho("S4", 300, 0) }
		local state = stateOf(rows)
		local d = Kyuchi.susumeru(state, nyuryoku({ now = 0, dan = "Ban", sho = shoList, chushin = chushin }), P)
		expect(shuruiOf(d)).toEqual({ "Yocho:A", "Yocho:B", "Yocho:C" })
		expect(Kyuchi.dojiOf(state)).toBe(3)
		d = Kyuchi.susumeru(state, nyuryoku({ now = 1, dan = "Ban", sho = shoList, chushin = chushin }), P)
		expect(shuruiOf(d)).toEqual({ "Kakomu:A", "Kakomu:B", "Kakomu:C" })
		expect(state.list[4].jotai).toBe("Machi")
		-- B が救われた見回りで、待っていた D が発動する
		local fukuhei = {
			A = { kashira = true, heisu = 40 },
			B = { kashira = false, heisu = 40 },
			C = { kashira = true, heisu = 40 },
		}
		d = Kyuchi.susumeru(
			state,
			nyuryoku({ now = 1.5, dan = "Ban", dt = 0, sho = shoList, chushin = chushin, fukuhei = fukuhei }),
			P
		)
		expect(shuruiOf(d)).toEqual({ "Tasuketa:B", "Yocho:D" })
		expect(Kyuchi.dojiOf(state)).toBe(3)
		-- 同じ地域に重ねた 2 つの罠は、同じ将を囲まない（将が 1 人なら 1 つだけ発動）
		state = stateOf({ teigiOf("A", nil), teigiOf("B", nil) })
		d = Kyuchi.susumeru(
			state,
			nyuryoku({
				now = 0,
				dan = "Ban",
				sho = { sho("S1", 0, 0) },
				chushin = { A = { x = 0, z = 0 }, B = { x = 0, z = 0 } },
			}),
			P
		)
		expect(shuruiOf(d)).toEqual({ "Yocho:A" })
		expect(Kyuchi.aiteChuKa(state, "S1")).toBe(true)
	end
)

test(
	"窓口の発動（okosu）は、段と地域を見ずに待っている罠を発動させる。終わった罠・もう相手の将・部隊の無い将・同時の上限では発動しない",
	function()
		local state = stateOf({ teigiOf("A", { "Rei" }), teigiOf("B", { "Rei" }) })
		local rei = sho("Rei", 900, 900)
		local d, riyu = Kyuchi.okosu(state, "A", rei, 5, P)
		-- 返すのは出来事の並び（台詞を持たない将なので、予兆の 1 つだけ。台詞を持つ将は下の #365 のテスト）
		expect({ d, riyu } :: { any }).toEqual({
			{ { shurui = "Yocho", wana = "A", sho = "Rei", butai = "MikataRei", ichi = { x = 900, z = 900 } } },
		} :: { any })
		-- 予兆から先は見回りと同じ（番の前の段でも囲む）
		expect(shuruiOf(Kyuchi.susumeru(state, nyuryoku({ now = 6, dan = "Mae", sho = { rei } }), P))).toEqual({
			"Kakomu:A",
		})
		expect({ Kyuchi.okosu(state, "A", rei, 7, P) } :: { any }).toEqual({ nil, "JotaiKakomi" } :: { any })
		expect({ Kyuchi.okosu(state, "B", rei, 7, P) } :: { any }).toEqual({ nil, "AiteChu" } :: { any })
		expect({ Kyuchi.okosu(state, "Nai", rei, 7, P) } :: { any }).toEqual({ nil, "NoWana" } :: { any })
		local hitori = sho("Yui", 0, 0)
		hitori.butai = nil
		expect({ Kyuchi.okosu(state, "B", hitori, 7, P) } :: { any }).toEqual({ nil, "NoButai" } :: { any })
		local p2 = table.clone(P)
		p2.DojiJogen = 1
		expect({ Kyuchi.okosu(state, "B", sho("Yui", 0, 0), 7, p2) } :: { any }).toEqual(
			{ nil, "DojiJogen" } :: { any }
		)
	end
)

test(
	"予兆の間に将が倒れたら、囲まずに待ちへ戻る（部隊を放す）。また入れば発動する",
	function()
		local state = stateOf({ teigiOf("A", { "Rei" }) })
		Kyuchi.susumeru(state, nyuryoku({ now = 0, dan = "Ban", sho = { sho("Rei", 0, 0) } }), P)
		local d = Kyuchi.susumeru(state, nyuryoku({ now = 0.5, dan = "Ban" }), P)
		expect(d).toEqual(
			{ { shurui = "Modosu", wana = "A", sho = "Rei", butai = "MikataRei" } } :: { Kyuchi.Dekigoto }
		)
		expect(state.list[1].jotai).toBe("Machi")
		expect(state.list[1].sho).toBe(nil)
		d = Kyuchi.susumeru(state, nyuryoku({ now = 50, dan = "Ban", sho = { sho("Rei", 0, 0) } }), P)
		expect(shuruiOf(d)).toEqual({ "Yocho:A" })
	end
)

test(
	"名前と目標の文は 1 本にまとめる。予兆の点は将の周りに等しく並び、伏兵の頭は将から地域の中心の側に出る",
	function()
		expect(Kyuchi.matomeNameOf({ "令" })).toBe("令")
		expect(Kyuchi.matomeNameOf({ "令", "紫苑" })).toBe("令・紫苑")
		expect(Kyuchi.mokuhyoTextOf({ "令" })).toBe("令を救え！")
		expect(Kyuchi.mokuhyoTextOf({ "令", "紫苑", "餡音" })).toBe("令・紫苑・餡音を救え！")
		expect(Kyuchi.mokuhyoTextOf({})).toBe(nil)
		local ten = Kyuchi.yochoTenOf({ x = 10, z = 20 }, P)
		expect(#ten).toBe(4)
		for _, t in ten do
			local kyori = math.sqrt((t.x - 10) ^ 2 + (t.z - 20) ^ 2)
			expect(math.abs(kyori - 9) < 1e-6).toBe(true)
		end
		expect(Kyuchi.kashiraIchiOf({ x = 0, z = 50 }, { x = 0, z = 0 }, P)).toEqual({ x = 0, z = 43 })
		-- 将が中心にいれば北
		expect(Kyuchi.kashiraIchiOf({ x = 3, z = 4 }, { x = 3, z = 4 }, P)).toEqual({ x = 3, z = -3 })
		-- 囲まれた将が倒された時に窮地が足す士気は、将が倒れた時の共通の上下を引いた残り（合計が組の値になる）
		local mikata, teki = Kyuchi.utaretaTashiOf(P.Shiki.Futsu, 5)
		expect({ mikata, teki }).toEqual({ 10, 5 })
		mikata, teki = Kyuchi.utaretaTashiOf(P.Shiki.Futsu, 20)
		expect({ mikata, teki }).toEqual({ 0, 0 })
	end
)

-- 伊賀3 の検査に渡す、配置から引く表
local function machiOf(stageId: string): { [string]: string }
	local result = {}
	for _, butai in (Haichi.get(stageId) :: Haichi.Haichi).butai do
		if butai.machi and butai.jonin then
			result[butai.id] = butai.jonin
		end
	end
	return result
end

local function kensa(stageId: string, list: { Dankai.Kyuchi }): { string }
	local haichi = Haichi.get(stageId) :: Haichi.Haichi
	local danIds = {}
	for _, dan in (Dankai.get(stageId) :: Dankai.Teigi).dan do
		table.insert(danIds, dan.id)
	end
	return Kyuchi.kensa(
		list,
		danIds,
		function(id)
			for _, kyoten in haichi.kyoten do
				if kyoten.id == id then
					return true
				end
			end
			return false
		end,
		machiOf(stageId),
		function(id)
			for _, butai in haichi.butai do
				if butai.gun == "Mikatagun" and butai.jonin == id then
					return true
				end
			end
			return false
		end,
		function(butaiId)
			return Haichi.heisuOf(stageId, butaiId)
		end,
		function(id)
			return Serifu.textOf(id) ~= nil
		end
	)
end

test(
	"表: 窮地の罠を持つステージの行に誤りが無い。伊賀3 は 2 段に 2 か所（西は於兎の伏兵が令を、東は宇迦の伏兵が狐火の見た目で紫苑を囲む）と、5 段の大伏兵の 3 行",
	function()
		for stageId, teigi in Dankai.definitions do
			if teigi.kyuchi then
				expect({ stageId, kensa(stageId, teigi.kyuchi) } :: { any }).toEqual({ stageId, {} } :: { any })
				expect(Kyuchi.new(stageId) ~= nil).toBe(true)
			else
				expect(Kyuchi.new(stageId)).toBe(nil)
			end
		end
		-- 伊賀3 は 2 段の 2 行と、5 段（奥曲輪）の大伏兵の 3 行（#343。下の検査）
		expect(#Dankai.kyuchiOf("Iga3")).toBe(5)
		local rows: { Dankai.Kyuchi } = {}
		for _, row in Dankai.kyuchiOf("Iga3") do
			if row.dan == "Kishu" then
				table.insert(rows, row)
			end
		end
		expect(#rows).toBe(2)
		-- 2 段の 2 か所は重ねない（1 つずつ救える並び。#339 の PM判断 2026-12-05 17:15）。空ける秒は 10
		expect({ rows[1].kasanenai, rows[2].kasanenai } :: { any }).toEqual({ true, true } :: { any })
		expect(Config.Kyuchi.KasanenaiByo).toBe(10)
		local nishi, higashi = rows[1], rows[2]
		expect({ nishi.id, nishi.dan, nishi.fukuhei, nishi.mitame }).toEqual({
			"OtoFukuhei",
			"Kishu",
			"TekiKyuchi1",
			"Fukuhei",
		})
		expect({ higashi.id, higashi.dan, higashi.fukuhei, higashi.mitame }).toEqual({
			"UkaFukuhei",
			"Kishu",
			"TekiKyuchi2",
			"Kitsunebi",
		})
		expect(nishi.aite).toEqual({ kimekata = "Saisho", kouho = { "KariRei" } })
		expect(higashi.aite).toEqual({ kimekata = "Saisho", kouho = { "KariShion" } })
		-- 伏兵の頭は名の無い甲賀の上忍で、再起せず、表に無いステージの罠は空
		local haichi = Haichi.get("Iga3") :: Haichi.Haichi
		for _, butai in haichi.butai do
			if butai.id == "TekiKyuchi1" or butai.id == "TekiKyuchi2" then
				expect({ butai.gun, butai.machi, butai.saikiNashi } :: { any }).toEqual(
					{ "Tekigun", true, true } :: { any }
				)
			end
		end
		expect(Dankai.kyuchiOf("Iga1")).toEqual({})
		expect(Dankai.kyuchiOf(nil)).toEqual({})
		-- 地域は、本陣から拠点へ向かう道の曲がり角（前の於兎の伏兵の場所 -260, 290 と、東の 305, 300）と拠点の中心を覆い、
		-- 2 つは重ならない。相手の将の部隊は、その拠点を最初の攻略の目標（yusen）にしている（道の上を通る）
		local mejirushi = haichi.shikenMejirushi :: Haichi.ShikenMejirushi
		local function chushinOf(row: Dankai.Kyuchi): Kyuchi.Point
			local kyoten = mejirushi.kyoten[row.chiiki.kyoten]
			return { x = kyoten.x + row.chiiki.zure.x, z = kyoten.z + row.chiiki.zure.z }
		end
		local kado = { OtoFukuhei = { x = -260, z = 290 }, UkaFukuhei = { x = 305, z = 300 } }
		for _, row in rows do
			local c = chushinOf(row)
			local k = kado[row.id]
			local kyoten = mejirushi.kyoten[row.chiiki.kyoten]
			expect(Kyuchi.chiikiNaka(c, row.chiiki.size, k.x, k.z)).toBe(true)
			expect(Kyuchi.chiikiNaka(c, row.chiiki.size, kyoten.x, kyoten.z)).toBe(true)
			-- 連合の本陣（味方の将が再出撃する所）は地域の外
			local honjin = mejirushi.kyoten.RengoJin
			expect(Kyuchi.chiikiNaka(c, row.chiiki.size, honjin.x, honjin.z)).toBe(false)
			for _, aiteId in row.aite.kouho :: { string } do
				local found = false
				for _, butai in haichi.butai do
					if butai.jonin == aiteId then
						found = true
						expect(butai.yusen).toBe(row.chiiki.kyoten)
					end
				end
				expect(found).toBe(true)
			end
		end
		local a, b = chushinOf(nishi), chushinOf(higashi)
		expect(math.abs(a.x - b.x) > (nishi.chiiki.size.x + higashi.chiiki.size.x) / 2).toBe(true)
	end
)

test("表の誤り（段・拠点・伏兵・相手・組・見た目）を弾く", function()
	local moto = Dankai.kyuchiOf("Iga3")[1]
	local function kaeta(fields: { [string]: any }): { Dankai.Kyuchi }
		local row = table.clone(moto) :: any
		for key, value in fields do
			row[key] = value
		end
		return { row }
	end
	expect(kensa("Iga3", { moto, moto })).toEqual({
		"窮地 OtoFukuhei が重なっている",
		"窮地 OtoFukuhei の伏兵 TekiKyuchi1 は OtoFukuhei も使う",
	})
	expect(kensa("Iga3", kaeta({ dan = "Nai" }))).toEqual({ "窮地 OtoFukuhei の段 Nai は段の表に無い" })
	expect(kensa("Iga3", kaeta({ chiiki = { kyoten = "Nai", zure = { x = 0, z = 0 }, size = { x = 0, z = 10 } } }))).toEqual({
		"窮地 OtoFukuhei の地域の拠点 Nai が配置に無い",
		"窮地 OtoFukuhei の地域の大きさが 0 以下",
	})
	-- 伏兵は、将の率いる待つ部隊（開始時からいる部隊や、将のいない部隊は書けない）
	expect(kensa("Iga3", kaeta({ fukuhei = "TekiChikurin" }))).toEqual({
		"窮地 OtoFukuhei の伏兵 TekiChikurin が、将の率いる待つ部隊に無い",
	})
	expect(kensa("Iga3", kaeta({ aite = { kimekata = "Saisho", kouho = { "KariOto" } } }))).toEqual({
		"窮地 OtoFukuhei の相手 KariOto が味方軍の部隊の将に無い",
		"窮地 OtoFukuhei の相手 KariOto のお礼の台詞が無い",
		"窮地 OtoFukuhei の相手 KariOto の不覚の台詞（見た目 Fukuhei）が無い",
	})
	expect(kensa("Iga3", kaeta({ tsuyosa = "Nai", shiki = "Nai", mitame = "Nai" }))).toEqual({
		"窮地 OtoFukuhei の相手 KariRei の不覚の台詞（見た目 Nai）が無い",
		"窮地 OtoFukuhei の tsuyosa Nai は Kyuchi 節の Tsuyosa に無い",
		"窮地 OtoFukuhei の shiki Nai は Kyuchi 節の Shiki に無い",
		"窮地 OtoFukuhei の mitame Nai は Kyuchi 節の Mitame に無い",
	})
end)

test(
	"値: 予兆は 1 秒、同時は 3 人、何もしなければ 60〜90 秒で倒れる速さ。士気は救えた +8、倒された 味方 −15・敵 +10（将が倒れた時の共通の上下を含む合計）。見た目は伏兵・糸・狐火と、伊賀4 の伏せ鉄砲（#407）",
	function()
		local p = Config.Kyuchi
		expect(p.YochoByo).toBe(1)
		-- 不覚の台詞から「救え」までの間（#365。仮の値）は 2.5 秒で、予兆の 1 秒を含む（囲む前には出ない）
		expect(p.SukueMaByo).toBe(2.5)
		expect(p.SukueMaByo >= p.YochoByo).toBe(true)
		-- 見回りの間隔は、台詞の出だしをずらす秒（SukueMaByo）を割り切る（2 人目・3 人目の台詞が、出だしちょうどの見回りで出る）
		expect((p.SukueMaByo / p.Interval) % 1).toBe(0)
		expect(p.DojiJogen).toBe(3)
		for _, tsuyosa in p.Tsuyosa do
			expect(tsuyosa.TaoreruByo >= 60 and tsuyosa.TaoreruByo <= 90).toBe(true)
			expect(tsuyosa.KashiraWari > 0 and tsuyosa.KashiraWari <= 1).toBe(true)
		end
		expect(p.Shiki.Futsu).toEqual({ Tasuketa = 8, Utareta = 15, UtaretaTeki = 10 })
		local mikata, teki = Kyuchi.utaretaTashiOf(p.Shiki.Futsu, Config.Shiki.Dekigoto.JoninGekiha.Gun)
		-- 共通の上下（倒した側 +5、倒された側 −5 × 味方軍の下がりの倍率 1）に足して、合計が −15・+10
		expect(Shiki.sageRyo("Mikatagun", Config.Shiki.Dekigoto.JoninGekiha.Gun + mikata)).toBe(15)
		expect(Config.Shiki.Dekigoto.JoninGekiha.Gun + teki).toBe(10)
		local mitame = {}
		for name, row in p.Mitame do
			table.insert(mitame, name)
			expect(Config.Aura.Araware[row.Araware] ~= nil).toBe(true)
		end
		table.sort(mitame)
		expect(mitame).toEqual({ "Fukuhei", "FuseTeppo", "Ito", "Kitsunebi" })
		-- 伏せ鉄砲（#407）の演出は伏兵と同じ土煙で、弱体は無い
		expect(p.Mitame.FuseTeppo).toEqual(p.Mitame.Fukuhei)
		-- 予兆の点は、下忍の広がりの内（伏兵の兵が出る辺り）
		expect(p.YochoHankei <= Config.GeninKotai.Spread).toBe(true)
		-- お礼の台詞は台詞の表にある
		for _, orei in Kyuchi.OREI do
			expect(Serifu.textOf(orei.id) ~= nil).toBe(true)
		end
	end
)

test(
	"伊賀3 の 2 か所: 味方の部隊との交戦（データの計算）だけでは、将が倒れる前に伏兵は尽きない（囲まれた部隊だけ・同じ手の 3 部隊が道でそろって・拠点で守備と奇襲の将の隊もいる、のどれでも。操作キャラが救いに行かなければ救えなかったになる）。倒れるまでは 60〜90 秒",
	function()
		local p = Config.Kyuchi
		local kosen = Config.Kosen
		local haichi = Haichi.get("Iga3") :: Haichi.Haichi
		local function heisuOf(butaiId: string): number
			return Haichi.heisuOf("Iga3", butaiId) :: number
		end
		-- 味方の部隊 mikata（先頭が囲まれた将の部隊）と敵の部隊 teki（先頭が伏兵）が、みんな互いに組んで交戦する。
		-- 将の体力（囲まれた時 1000）が尽きるか、伏兵が尽きるまで進めて、秒と、将が先に倒れたか、囲まれた部隊の残りを返す
		local function nagasu(row: Dankai.Kyuchi, mikata: { string }, teki: { string }): (number, boolean, number)
			local sides: { [string]: Kosen.Side } = {}
			local kumi: { Kosen.Pair } = {}
			for _, id in mikata do
				sides[id] = {
					heisu = heisuOf(id),
					shiki = Shiki.shokiOf("Iga3", "Mikatagun"),
					strength = kosen.GunStrength.Mikatagun,
				}
			end
			for _, id in teki do
				sides[id] = {
					heisu = heisuOf(id),
					shiki = Shiki.shokiOf("Iga3", "Tekigun"),
					strength = kosen.GunStrength.Tekigun,
				}
				for _, m in mikata do
					table.insert(kumi, { a = m, b = id })
				end
			end
			local fukuhei = sides[row.fukuhei]
			local hajimeHeisu = fukuhei.heisu
			local health, tame, byo = 1000, 0, 0
			local dt = p.Interval
			while health > 0 and fukuhei.heisu > 0 and byo < 600 do
				byo += dt
				for id, kekka in Kosen.senjoStep(sides, kumi, dt) do
					sides[id].heisu = kekka.heisu
					sides[id].fraction = kekka.fraction
				end
				local ryo, nokori = Kyuchi.heriOf(tame, dt, 1000, fukuhei.heisu, hajimeHeisu, p.Tsuyosa[row.tsuyosa])
				tame = nokori
				health -= ryo
			end
			return byo, health <= 0 and fukuhei.heisu > 0, sides[mikata[1]].heisu
		end
		for _, row in Dankai.kyuchiOf("Iga3") do
			-- 2 段の 2 か所だけ（5 段の大伏兵は、3 人同時の山場で、値は遊んで決める。#343）
			if row.dan ~= "Kishu" then
				continue
			end
			local shoId = (row.aite.kouho :: { string })[1]
			-- 囲まれる将の部隊と、同じ拠点を最初の攻略の目標にする同じ手の部隊。敵は、その拠点から始まる守備と、そこに出る
			-- 奇襲の将の隊
			local shoButai: string? = nil
			local nakama: { string } = {}
			local tekiKyoten: { string } = { row.fukuhei }
			for _, butai in haichi.butai do
				if butai.jonin == shoId then
					shoButai = butai.id
				elseif butai.gun == "Mikatagun" and butai.yusen == row.chiiki.kyoten then
					table.insert(nakama, butai.id)
				elseif butai.gun == "Tekigun" and butai.kyoten == row.chiiki.kyoten and butai.id ~= row.fukuhei then
					if heisuOf(butai.id) ~= nil and butai.hoshin == "Boei" then
						table.insert(tekiKyoten, butai.id)
					end
				end
			end
			expect(#nakama).toBe(2)
			-- 守備・奇襲の将の隊・伏兵
			expect(#tekiKyoten).toBe(3)
			local sannin = { shoButai :: string, nakama[1], nakama[2] }
			local bamen = {
				{ "hitori", { shoButai :: string }, { row.fukuhei } },
				{ "michi", sannin, { row.fukuhei } },
				{ "kyoten", sannin, tekiKyoten },
			}
			for _, b in bamen :: { any } do
				local byo, utareta = nagasu(row, b[2], b[3])
				expect({ row.id, b[1], utareta } :: { any }).toEqual({ row.id, b[1], true } :: { any })
				expect({ row.id, b[1], byo >= 60 and byo <= 90 } :: { any }).toEqual({ row.id, b[1], true } :: { any })
			end
		end
	end
)

test(
	"囲んでいる間に囲む部隊へ付ける欄（#356）: 個体の並び方は囲まれた将を中心にした輪、枠の優先は輪の席の数。輪は一周つながって見える間で、将の体の周りの穴の外",
	function()
		local narabi = Kyuchi.narabiOf("KariRei", P)
		expect(narabi).toEqual({ shurui = "Wa", jonin = "KariRei", hankei = 10, kazu = 14 })
		expect(Kyuchi.wakuSakiOf(P)).toBe(14)
		-- 既定の値（仮）。半径 10・14 体
		local kitei = Kyuchi.narabiOf("KariShion")
		expect({ kitei.hankei, kitei.kazu }).toEqual({ Config.Kyuchi.WaHankei, Config.Kyuchi.WaKazu })
		expect({ kitei.hankei, kitei.kazu }).toEqual({ 10, 14 })
		expect(Kyuchi.wakuSakiOf()).toBe(kitei.kazu)
		-- 隣どうしの体の中心の間は、下忍の体の幅（腕まで 4）+ 重なりをよける下限（Kasanari 節の MinZure）より広く、
		-- すき間は体 1 つぶんより狭い（一周つながって見える）
		local aida = KotaiNarabi.aidaOf(kitei)
		expect(aida >= 4 + Config.Kasanari.MinZure).toBe(true)
		expect(aida < 5).toBe(true)
		-- 輪は、将の体の周りの穴（将の体の半径 2 + 下忍の体の半径 2 + ShoAna）の外で、下忍の広がり（Spread）の外へは出ない
		expect(kitei.hankei > 2 + 2 + Config.Kasanari.ShoAna).toBe(true)
		expect(kitei.hankei <= Config.GeninKotai.Spread).toBe(true)
		-- 個体の上限の中（タッチの端末の 1 人で、敵軍の枠は 上限 × 0.7 × (1 − 味方軍の割合)。その半分より少ない）
		local tekiWaku = Config.GeninKotai.MaxKotai
			* Config.GeninKotai.TouchBairitsu
			* (1 - Config.GeninKotai.MikataRate)
		expect(kitei.kazu <= tekiWaku / 2).toBe(true)
	end
)

-- 罠の主と、窮地を待つ段（#343）

-- 作り物の表。同じ地域に 3 行（罠の主 N。重ねない欄は無い）。行ごとに囲む相手が違う
local function nushiRows(): { Dankai.Kyuchi }
	local rows: { Dankai.Kyuchi } = {}
	for _, item in { { "A", { "Rei", "Yui" } }, { "B", { "Atoza" } }, { "C", { "Shion" } } } :: { any } do
		local row = teigiOf(item[1], item[2])
		row.mitame = "Ito"
		row.nushi = "N"
		table.insert(rows, row)
	end
	return rows
end

local SAN_CHUSHIN = { A = { x = 0, z = 0 }, B = { x = 0, z = 0 }, C = { x = 0, z = 0 } }

test(
	"罠の主（#343）: 重ねない欄の無い 3 行は、戦線ごとに、その戦線の将が地域へ入った所から発動する（3 つそろうのを待たない）。3 人同時に囲める",
	function()
		local state = stateOf(nushiRows())
		local rei, atoza, shion = sho("Rei", 5, 5), sho("Atoza", -5, 5), sho("Shion", 5, -5)
		-- 大手の将だけが入った: B だけが発動する
		local d = Kyuchi.susumeru(
			state,
			nyuryoku({
				now = 0,
				dan = "Ban",
				sho = { atoza, sho("Rei", 500, 0), sho("Shion", 500, 0) },
				chushin = SAN_CHUSHIN,
			}),
			P
		)
		-- 大手のアトザは糸の不覚の台詞を持つので、予兆と同じ見回りで言う（#365）。作り物の Rei・Shion は持たない
		expect(shuruiOf(d)).toEqual({ "Yocho:B", "Serifu:B" })
		-- 0.5 秒後に西と東の将も入った: A・C も発動する（B の予兆・囲みを待たない）
		d = Kyuchi.susumeru(
			state,
			nyuryoku({ now = 0.5, dan = "Ban", sho = { rei, atoza, shion }, chushin = SAN_CHUSHIN }),
			P
		)
		expect(shuruiOf(d)).toEqual({ "Yocho:A", "Yocho:C" })
		expect(Kyuchi.dojiOf(state)).toBe(3)
		d = Kyuchi.susumeru(
			state,
			nyuryoku({ now = 1.5, dan = "Ban", sho = { rei, atoza, shion }, chushin = SAN_CHUSHIN }),
			P
		)
		expect(shuruiOf(d)).toEqual({ "Kakomu:A", "Kakomu:B", "Kakomu:C" })
		-- 行の相手でない将は囲まない（西の行は Rei・Yui だけ）
		expect({ state.list[1].sho, state.list[2].sho, state.list[3].sho } :: { any }).toEqual(
			{ "Rei", "Atoza", "Shion" } :: { any }
		)
		expect(#Kyuchi.kakomiListOf(state)).toBe(3)
		expect(Kyuchi.nushiListOf(state)).toEqual({ "N" })
	end
)

test(
	"罠の主（#343）: 主が倒されると、囲まれている将は全員自由になる（救えた・理由 Nushi）。予兆の間の行は囲まずに消え、まだ発動していない行も消える",
	function()
		local state = stateOf(nushiRows())
		local rei, atoza, shion = sho("Rei", 5, 5), sho("Atoza", -5, 5), sho("Shion", 5, -5)
		local fukuhei = { A = { kashira = true, heisu = 40 }, B = { kashira = true, heisu = 40 } }
		-- A を囲み（時刻 0 に発動、1 に囲む）、B は予兆の間（時刻 1.5 に発動）、C は相手が来ていない
		Kyuchi.susumeru(state, nyuryoku({ now = 0, dan = "Ban", sho = { rei }, chushin = SAN_CHUSHIN }), P)
		Kyuchi.susumeru(state, nyuryoku({ now = 1, dan = "Ban", sho = { rei }, chushin = SAN_CHUSHIN }), P)
		Kyuchi.susumeru(
			state,
			nyuryoku({ now = 1.5, dan = "Ban", sho = { rei, atoza }, chushin = SAN_CHUSHIN, fukuhei = fukuhei }),
			P
		)
		expect({ state.list[1].jotai, state.list[2].jotai, state.list[3].jotai } :: { any }).toEqual(
			{ "Kakomi", "Yocho", "Machi" } :: { any }
		)
		-- 主が生きている間は、今までどおり（減りだけ）
		local d = Kyuchi.susumeru(
			state,
			nyuryoku({
				now = 2,
				dan = "Ban",
				sho = { rei, atoza },
				chushin = SAN_CHUSHIN,
				fukuhei = fukuhei,
				nushiTaoreta = {},
			}),
			P
		)
		expect(shuruiOf(d)).toEqual({ "Heri:A" })
		-- 主が倒された
		d = Kyuchi.susumeru(
			state,
			nyuryoku({
				now = 2.2,
				dan = "Ban",
				sho = { rei, atoza, shion },
				chushin = SAN_CHUSHIN,
				fukuhei = fukuhei,
				nushiTaoreta = { N = true },
			}),
			P
		)
		expect(shuruiOf(d)).toEqual({ "Tasuketa:A", "Modosu:B", "Kieta:B", "Kieta:C" })
		expect({ d[1].riyu, d[1].sho, d[3].riyu, d[4].riyu } :: { any }).toEqual(
			{ "Nushi", "Rei", "NushiNashi", "NushiNashi" } :: { any }
		)
		-- 予兆の間だった行は、止めた部隊を放す出来事（Modosu）に将の部隊を持つ
		expect({ d[2].sho, d[2].butai } :: { any }).toEqual({ "Atoza", "MikataAtoza" } :: { any })
		expect({ state.list[1].jotai, state.list[2].jotai, state.list[3].jotai } :: { any }).toEqual(
			{ "Tasuketa", "Kieta", "Kieta" } :: { any }
		)
		expect(Kyuchi.dojiOf(state)).toBe(0)
		-- その後は、相手が地域にいても何も起きない
		d = Kyuchi.susumeru(
			state,
			nyuryoku({
				now = 3,
				dan = "Ban",
				sho = { rei, atoza, shion },
				chushin = SAN_CHUSHIN,
				nushiTaoreta = { N = true },
			}),
			P
		)
		expect(d).toEqual({})
	end
)

test(
	"罠の主（#343）: 3 人とも囲まれている時に主が倒されると、3 人とも同じ見回りで自由になる。同じ見回りで倒された将は救えなかったのまま。主の欄の無い行と、別の主の行には効かない",
	function()
		local state = stateOf(nushiRows())
		local rei, atoza, shion = sho("Rei", 5, 5), sho("Atoza", -5, 5), sho("Shion", 5, -5)
		local fukuhei = {
			A = { kashira = true, heisu = 40 },
			B = { kashira = true, heisu = 40 },
			C = { kashira = true, heisu = 40 },
		}
		Kyuchi.susumeru(
			state,
			nyuryoku({ now = 0, dan = "Ban", sho = { rei, atoza, shion }, chushin = SAN_CHUSHIN }),
			P
		)
		Kyuchi.susumeru(
			state,
			nyuryoku({ now = 1, dan = "Ban", sho = { rei, atoza, shion }, chushin = SAN_CHUSHIN }),
			P
		)
		expect(Kyuchi.dojiOf(state)).toBe(3)
		-- 紫苑は同じ見回りで倒されていた（入力にいない）: 救えなかった。残りの 2 人は自由になる
		local d = Kyuchi.susumeru(
			state,
			nyuryoku({
				now = 5,
				dan = "Ban",
				sho = { rei, atoza },
				chushin = SAN_CHUSHIN,
				fukuhei = fukuhei,
				nushiTaoreta = { N = true },
			}),
			P
		)
		expect(shuruiOf(d)).toEqual({ "Tasuketa:A", "Tasuketa:B", "Utareta:C" })
		expect({ d[1].riyu, d[2].riyu, d[3].riyu } :: { any }).toEqual({ "Nushi", "Nushi", "Utareta" } :: { any })

		-- 主の欄の無い行（今までの行）と、別の主の行は、そのまま続く
		local rows = nushiRows()
		rows[1].nushi = nil
		rows[2].nushi = "M"
		local betsu = stateOf(rows)
		Kyuchi.susumeru(
			betsu,
			nyuryoku({ now = 0, dan = "Ban", sho = { rei, atoza, shion }, chushin = SAN_CHUSHIN }),
			P
		)
		Kyuchi.susumeru(
			betsu,
			nyuryoku({ now = 1, dan = "Ban", sho = { rei, atoza, shion }, chushin = SAN_CHUSHIN }),
			P
		)
		d = Kyuchi.susumeru(
			betsu,
			nyuryoku({
				now = 5,
				dan = "Ban",
				sho = { rei, atoza, shion },
				chushin = SAN_CHUSHIN,
				fukuhei = fukuhei,
				nushiTaoreta = { N = true },
			}),
			P
		)
		expect(shuruiOf(d)).toEqual({ "Heri:A", "Heri:B", "Tasuketa:C" })
		expect(Kyuchi.nushiListOf(betsu)).toEqual({ "M", "N" })
	end
)

test(
	"済む時に窮地を起こす段（#343）: 段が済んだ時、待っている行を地域を見ずにその場で発動させる（相手は行の kouho の順。場所は将の今の位置）。発動した行は、段が進んでも消えずに囲みへ進み、頭を倒す・主を倒すで救える",
	function()
		local state = stateOf(nushiRows())
		-- どの将も地域の外。並びは kouho の順と逆にしておく
		local yui, rei, atoza, shion =
			sho("Yui", 300, 20), sho("Rei", 500, 0), sho("Atoza", 600, 10), sho("Shion", 700, -30)
		local minna = { yui, rei, atoza, shion, sho("Karma", 0, 0) }
		-- ほかの段が済んでも、何も起きない
		expect(Kyuchi.danOwariOkosu(state, "Mae", minna, 7, nil, P)).toEqual({})
		expect(Kyuchi.dojiOf(state)).toBe(0)
		local d = Kyuchi.danOwariOkosu(state, "Ban", minna, 7, nil, P)
		expect(d).toEqual({
			{ shurui = "Yocho", wana = "A", sho = "Rei", butai = "MikataRei", ichi = { x = 500, z = 0 } },
			{ shurui = "Yocho", wana = "B", sho = "Atoza", butai = "MikataAtoza", ichi = { x = 600, z = 10 } },
			{ shurui = "Yocho", wana = "C", sho = "Shion", butai = "MikataShion", ichi = { x = 700, z = -30 } },
			-- 台詞を持つ将（アトザ・糸）は、発動と同じ呼び出しで不覚の台詞を言う（#365。1 人だけなので出しておく秒は無い）
			{
				shurui = "Serifu",
				wana = "B",
				sho = "Atoza",
				serifu = { hyojo = "Kumon", id = "KyuchiFukakuItoAtoza" },
			},
		} :: { any })
		expect(Kyuchi.dojiOf(state)).toBe(3)
		for _, wana in state.list do
			expect({ wana.jotai, wana.yochoAt } :: { any }).toEqual({ "Yocho", 7 } :: { any })
		end
		-- もう 1 度呼んでも、発動している行には触らない
		expect(Kyuchi.danOwariOkosu(state, "Ban", minna, 7.2, nil, P)).toEqual({})
		-- 段は次へ進んでいる。予兆の行は、段の終わりの掃除で消えない
		d = Kyuchi.susumeru(state, nyuryoku({ now = 7.5, dan = "Ato", sho = minna, chushin = SAN_CHUSHIN }), P)
		expect(d).toEqual({})
		-- 予兆の秒が過ぎると、次の段の番の間でも囲む
		d = Kyuchi.susumeru(state, nyuryoku({ now = 8, dan = "Ato", sho = minna, chushin = SAN_CHUSHIN }), P)
		expect(shuruiOf(d)).toEqual({ "Kakomu:A", "Kakomu:B", "Kakomu:C" })
		expect(#Kyuchi.kakomiListOf(state)).toBe(3)
		-- 囲みも、段の終わりの掃除で消えない。A の頭を倒すと A の将が救える
		local fukuhei = {
			A = { kashira = false, heisu = 40 },
			B = { kashira = true, heisu = 40 },
			C = { kashira = true, heisu = 40 },
		}
		d = Kyuchi.susumeru(
			state,
			nyuryoku({ now = 9, dan = "Ato", sho = minna, chushin = SAN_CHUSHIN, fukuhei = fukuhei }),
			P
		)
		expect(shuruiOf(d)).toEqual({ "Tasuketa:A", "Heri:B", "Heri:C" })
		expect(d[1].riyu).toBe("Kashira")
		-- 主を倒すと、残りの 2 人も自由になる（全部の段が済んだ後でも）
		d = Kyuchi.susumeru(
			state,
			nyuryoku({
				now = 10,
				zenbuSunda = true,
				sho = minna,
				chushin = SAN_CHUSHIN,
				fukuhei = fukuhei,
				nushiTaoreta = { N = true },
			}),
			P
		)
		expect(shuruiOf(d)).toEqual({ "Tasuketa:B", "Tasuketa:C" })
		expect({ d[1].riyu, d[2].riyu } :: { any }).toEqual({ "Nushi", "Nushi" } :: { any })
	end
)

test(
	"済む時に窮地を起こす段（#343）: 相手の将（生きて兵のいる部隊を率いている）のいない行は発動せず、次の見回りで消える（今までどおり）。もう予兆・囲みの行は相手も時刻もそのまま",
	function()
		local state = stateOf(nushiRows())
		-- B は、段の番の間に地域へ入ったアトザをもう囲んでいる
		local atoza = sho("Atoza", 0, 0)
		Kyuchi.susumeru(state, nyuryoku({ now = 0, dan = "Ban", sho = { atoza }, chushin = SAN_CHUSHIN }), P)
		Kyuchi.susumeru(state, nyuryoku({ now = 1, dan = "Ban", sho = { atoza }, chushin = SAN_CHUSHIN }), P)
		expect(state.list[2].jotai).toBe("Kakomi")
		-- A の相手（Rei・Yui）は、部隊を失った・兵がいない。C の相手（Shion）は倒れている。行の相手でない将（Karma）は数えない
		local butaiNashi = sho("Rei", 500, 0)
		butaiNashi.butai = nil
		local heiNashi = sho("Yui", 500, 0)
		heiNashi.heisu = 0
		local inai = { butaiNashi, heiNashi, atoza, sho("Shion", 500, 0, 0), sho("Karma", 500, 0) }
		expect(Kyuchi.danOwariOkosu(state, "Ban", inai, 5, nil, P)).toEqual({})
		expect({ state.list[1].jotai, state.list[2].jotai, state.list[3].jotai } :: { any }).toEqual(
			{ "Machi", "Kakomi", "Machi" } :: { any }
		)
		expect({ state.list[2].sho, state.list[2].yochoAt, state.list[2].kakomiAt } :: { any }).toEqual(
			{ "Atoza", 0, 1 } :: { any }
		)
		-- 次の見回り（段は進んでいる）で、待ちのままの行だけが消える。囲みは続く
		local d = Kyuchi.susumeru(
			state,
			nyuryoku({
				now = 5.5,
				dan = "Ato",
				sho = inai,
				chushin = SAN_CHUSHIN,
				fukuhei = { B = { kashira = true, heisu = 40 } },
			}),
			P
		)
		expect(shuruiOf(d)).toEqual({ "Heri:B", "Kieta:A", "Kieta:C" })
		expect({ d[2].riyu, d[3].riyu } :: { any }).toEqual({ "DanOwari", "DanOwari" } :: { any })
		expect(state.list[2].jotai).toBe("Kakomi")

		-- 相手のいる行だけが発動する（A は 2 人目の Yui）。予兆の行（B）はそのまま
		local betsu = stateOf(nushiRows())
		Kyuchi.susumeru(betsu, nyuryoku({ now = 4.5, dan = "Ban", sho = { atoza }, chushin = SAN_CHUSHIN }), P)
		expect(betsu.list[2].jotai).toBe("Yocho")
		d = Kyuchi.danOwariOkosu(betsu, "Ban", { butaiNashi, sho("Yui", 300, 0), atoza }, 5, nil, P)
		expect(shuruiOf(d)).toEqual({ "Yocho:A" })
		expect({ betsu.list[1].sho, betsu.list[2].sho, betsu.list[2].yochoAt } :: { any }).toEqual(
			{ "Yui", "Atoza", 4.5 } :: { any }
		)
		d = Kyuchi.susumeru(
			betsu,
			nyuryoku({ now = 5.5, dan = "Ato", sho = { sho("Yui", 300, 0), atoza }, chushin = SAN_CHUSHIN }),
			P
		)
		expect(shuruiOf(d)).toEqual({ "Kakomu:B", "Kieta:C" })

		-- 主が倒されている行は発動しない（次の見回りで、主のいない行として消える）
		local nushiNashi = stateOf(nushiRows())
		local minna = { sho("Rei", 500, 0), atoza, sho("Shion", 500, 0) }
		expect(Kyuchi.danOwariOkosu(nushiNashi, "Ban", minna, 5, { N = true }, P)).toEqual({})
		d = Kyuchi.susumeru(
			nushiNashi,
			nyuryoku({ now = 5.5, dan = "Ato", sho = minna, chushin = SAN_CHUSHIN, nushiTaoreta = { N = true } }),
			P
		)
		expect(shuruiOf(d)).toEqual({ "Kieta:A", "Kieta:B", "Kieta:C" })
		expect(d[1].riyu).toBe("NushiNashi")
	end
)

test(
	"済む時に窮地を起こす段（#343）: ほかの罠の相手になっている将は選ばない（同じ将を 2 つの行で囲まない）。重ねない欄は見ない。同時の上限は守り、超えた行は次の見回りで消える",
	function()
		-- A・B とも Rei を先頭に持つ。A が Rei を取ったら、B は次の Yui
		local kasanari = stateOf({ teigiOf("A", { "Rei" }), teigiOf("B", { "Rei", "Yui" }) })
		local rei, yui = sho("Rei", 500, 0), sho("Yui", 500, 0)
		local d = Kyuchi.danOwariOkosu(kasanari, "Ban", { yui, rei }, 3, nil, P)
		expect(shuruiOf(d)).toEqual({ "Yocho:A", "Yocho:B" })
		expect({ kasanari.list[1].sho, kasanari.list[2].sho } :: { any }).toEqual({ "Rei", "Yui" } :: { any })
		-- Rei しかいなければ、B は発動しない
		local hitori = stateOf({ teigiOf("A", { "Rei" }), teigiOf("B", { "Rei", "Yui" }) })
		expect(shuruiOf(Kyuchi.danOwariOkosu(hitori, "Ban", { rei }, 3, nil, P))).toEqual({ "Yocho:A" })
		expect(hitori.list[2].jotai).toBe("Machi")
		-- kouho の無い行は、キャラクター ID の順
		local daredemo = stateOf({ teigiOf("A") })
		Kyuchi.danOwariOkosu(daredemo, "Ban", { yui, rei, sho("Atoza", 0, 0) }, 3, nil, P)
		expect(daredemo.list[1].sho).toBe("Atoza")

		-- 重ねない欄の行も、待つ次が無いので、同時に発動させる
		local rowA, rowB = teigiOf("A", { "Rei" }), teigiOf("B", { "Yui" })
		rowA.kasanenai = true
		rowB.kasanenai = true
		local kasanenai = stateOf({ rowA, rowB })
		expect(shuruiOf(Kyuchi.danOwariOkosu(kasanenai, "Ban", { rei, yui }, 3, nil, P))).toEqual({
			"Yocho:A",
			"Yocho:B",
		})

		-- 同時の上限 2: 表の順に 2 行まで。3 行目は待ちのまま残り、次の見回りで消える
		local jogen = table.clone(P)
		jogen.DojiJogen = 2
		local state = stateOf(nushiRows())
		local minna = { rei, sho("Atoza", 500, 0), sho("Shion", 500, 0) }
		expect(shuruiOf(Kyuchi.danOwariOkosu(state, "Ban", minna, 3, nil, jogen))).toEqual({
			"Yocho:A",
			"Yocho:B",
			"Serifu:B",
		})
		expect(state.list[3].jotai).toBe("Machi")
		d = Kyuchi.susumeru(state, nyuryoku({ now = 3.5, dan = "Ato", sho = minna, chushin = SAN_CHUSHIN }), jogen)
		expect(shuruiOf(d)).toEqual({ "Kieta:C" })
		expect(d[1].riyu).toBe("DanOwari")
	end
)

test(
	"表の誤り（罠の主が待つ部隊に無い・兵数が無い・伏兵の頭の部隊と同じ）を弾く（#343）",
	function()
		local moto = Dankai.kyuchiOf("Iga3")[3]
		expect(moto.nushi).toBe("TekiOen")
		local function kaeta(nushi: string): { Dankai.Kyuchi }
			local row = table.clone(moto)
			row.nushi = nushi
			return { row }
		end
		expect(kensa("Iga3", { moto })).toEqual({})
		-- 開始時からいる部隊（待つ部隊でない）・将のいない部隊・無い部隊
		expect(kensa("Iga3", kaeta("TekiSakuyaJo"))).toEqual({
			"窮地 OenNishi の罠の主 TekiSakuyaJo が、将の率いる待つ部隊に無い",
		})
		expect(kensa("Iga3", kaeta("Nai"))).toEqual({
			"窮地 OenNishi の罠の主 Nai が、将の率いる待つ部隊に無い",
		})
		-- 自分やほかの行の伏兵の頭の部隊は主にできない
		expect(kensa("Iga3", kaeta("TekiKyuchi3"))).toEqual({
			"窮地 OenNishi の罠の主 TekiKyuchi3 は、窮地 OenNishi の伏兵の部隊",
		})
	end
)

test(
	"伊賀3 の 5 段（奥曲輪）の大伏兵（#343）: 戦線ごとに 1 行の 3 行。見た目は糸、主はおえん、重ねない欄は無い。地域は奥曲輪の 3 拠点を覆い、曲輪と二の丸にはかからない。体力の減りは将ごとにずらす",
	function()
		local rows: { Dankai.Kyuchi } = {}
		for _, row in Dankai.kyuchiOf("Iga3") do
			if row.dan == "Okukuruwa" then
				table.insert(rows, row)
			end
		end
		expect(#rows).toBe(3)
		local haichi = Haichi.get("Iga3") :: Haichi.Haichi
		local mejirushi = haichi.shikenMejirushi :: Haichi.ShikenMejirushi
		local nishi, ote, higashi = rows[1], rows[2], rows[3]
		expect({ nishi.id, ote.id, higashi.id }).toEqual({ "OenNishi", "OenOte", "OenHigashi" })
		expect({ nishi.fukuhei, ote.fukuhei, higashi.fukuhei }).toEqual({ "TekiKyuchi3", "TekiKyuchi4", "TekiKyuchi5" })
		for _, row in rows do
			expect({ row.mitame, row.nushi, row.kasanenai, row.shiki } :: { any }).toEqual(
				{ "Ito", "TekiOen", nil, "Futsu" } :: { any }
			)
			-- 士気は #339 の値のまま（救えた +8、倒された 味方 −15・敵 +10）
			expect(Config.Kyuchi.Shiki[row.shiki]).toEqual({ Tasuketa = 8, Utareta = 15, UtaretaTeki = 10 })
			-- 地域は奥曲輪の 3 拠点の範囲の 4 隅まで覆う
			local c = mejirushi.kyoten[row.chiiki.kyoten]
			local chushin = { x = c.x + row.chiiki.zure.x, z = c.z + row.chiiki.zure.z }
			for _, id in { "OkuNishi", "OkuNaka", "OkuHigashi" } do
				local k = mejirushi.kyoten[id]
				for _, sx in { -1, 1 } do
					for _, sz in { -1, 1 } do
						expect(
							Kyuchi.chiikiNaka(chushin, row.chiiki.size, k.x + sx * k.sizeX / 2, k.z + sz * k.sizeZ / 2)
						).toBe(true)
					end
				end
			end
			-- 4 段の 3 つの曲輪と、6 段の二の丸・連合の本陣の範囲にはかからない（4 段の間に曲輪で戦う将・再出撃した将を囲まない）
			for _, id in
				{ "NishiKuruwa", "OteKuruwa", "HigashiKuruwa", "Ninomaru", "NinoNishi", "NinoHigashi", "RengoJin" }
			do
				local k = mejirushi.kyoten[id]
				local hanareX = math.abs(k.x - chushin.x) - (k.sizeX + row.chiiki.size.x) / 2
				local hanareZ = math.abs(k.z - chushin.z) - (k.sizeZ + row.chiiki.size.z) / 2
				expect({ id, hanareX > 0 or hanareZ > 0 } :: { any }).toEqual({ id, true } :: { any })
			end
		end
		-- 囲む相手は、その戦線の将の全員（戦線の並びに、西の馬出しがあれば西の手、東の蔵屋敷があれば東の手、どちらも
		-- 無ければ大手）。7 人の誰も、2 つの行の相手にならない
		local sen: { [string]: { string } } = { OenNishi = {}, OenOte = {}, OenHigashi = {} }
		for _, butai in haichi.butai do
			if butai.gun == "Mikatagun" and butai.jonin and butai.sensen then
				local gyo = if table.find(butai.sensen, "OkuNishi")
					then "OenNishi"
					elseif table.find(butai.sensen, "OkuHigashi") then "OenHigashi"
					else "OenOte"
				-- どの戦線の並びにも中の櫓台がある（3 拠点が先に落ちていても、戦線の将は中の櫓台 = 地域の中へ来る）
				expect(table.find(butai.sensen, "OkuNaka") ~= nil).toBe(true)
				table.insert(sen[gyo], butai.jonin)
			end
		end
		for _, row in rows do
			local kouho = table.clone(row.aite.kouho :: { string })
			table.sort(kouho)
			table.sort(sen[row.id])
			expect({ row.id, kouho } :: { any }).toEqual({ row.id, sen[row.id] } :: { any })
		end
		expect(#sen.OenNishi + #sen.OenOte + #sen.OenHigashi).toBe(7)
		-- 体力の減り: 大手が速く（60 秒）、西の手（70 秒）、東の手が遅い（80 秒）。仮の値
		local t = Config.Kyuchi.Tsuyosa
		expect({ t[ote.tsuyosa].TaoreruByo, t[nishi.tsuyosa].TaoreruByo, t[higashi.tsuyosa].TaoreruByo }).toEqual({
			60,
			70,
			80,
		})
		-- 2 段の値は変えない
		expect(t.Futsu).toEqual({ TaoreruByo = 75, KashiraWari = 0.7 })
		-- 伏兵の頭は名の無い甲賀の上忍の待つ部隊で、兵は 2 段と同じ 200（配置 100 × 倍率 2）
		local mita = 0
		for _, butai in haichi.butai do
			if table.find({ "TekiKyuchi3", "TekiKyuchi4", "TekiKyuchi5" }, butai.id) then
				mita += 1
				expect({ butai.gun, butai.machi, butai.saikiNashi } :: { any }).toEqual(
					{ "Tekigun", true, true } :: { any }
				)
				expect(Haichi.heisuOf("Iga3", butai.id)).toBe(200)
			end
		end
		expect(mita).toBe(3)
	end
)

test(
	"伊賀3: おえんは 5 段の大伏兵の主で、中の櫓台に待つ（#343）。4 段（三の丸）の条件と守備は今までどおりで、おえんの撃破を待つ段は無い",
	function()
		local haichi = Haichi.get("Iga3") :: Haichi.Haichi
		local teigi = Dankai.get("Iga3") :: Dankai.Teigi
		local oen: Haichi.Butai? = nil
		local ote = 0
		for _, butai in haichi.butai do
			if butai.jonin == "KariOen" then
				oen = butai
			end
			if butai.gun == "Tekigun" and butai.kyoten == "OteKuruwa" and not butai.machi then
				ote += 1
				expect(butai.id).toBe("TekiOte")
			end
		end
		local butai = oen :: Haichi.Butai
		expect({ butai.id, butai.kyoten, butai.machi, butai.saikiKaisu, butai.hoshin } :: { any }).toEqual(
			{ "TekiOen", "OkuNaka", true, 1, "Boei" } :: { any }
		)
		-- 大手曲輪に開始時からいる敵軍は、守備の部隊だけ
		expect(ote).toBe(1)
		-- 段の条件と効果のどこにも、おえんとおえんの部隊は無い（出すのは窮地。倒すのを待つ段は無い）
		for _, dan in teigi.dan do
			expect(dan.joken.jonin ~= "KariOen").toBe(true)
			expect(table.find(dan.joken.joninList or {}, "KariOen")).toBe(nil)
			for _, koka in dan.koka or {} do
				expect(table.find(koka.butai or {}, "TekiOen")).toBe(nil)
				expect(table.find(koka.jonin or {}, "KariOen")).toBe(nil)
			end
		end
		-- 4 段は 3 つの曲輪の制圧のまま。5 段は 3 拠点の制圧で、済む時にまだ発動していない窮地を起こす（待たない）
		local sannomaru = Dankai.danOf("Iga3", "Sannomaru") :: Dankai.Dan
		expect(sannomaru.joken).toEqual({
			shurui = "Seiatsu",
			kyotenList = { "NishiKuruwa", "OteKuruwa", "HigashiKuruwa" },
		})
		expect(sannomaru.kyuchiOkosu).toBe(nil)
		local oku = Dankai.danOf("Iga3", "Okukuruwa") :: Dankai.Dan
		expect(oku.joken).toEqual({ shurui = "Seiatsu", kyotenList = { "OkuNishi", "OkuNaka", "OkuHigashi" } })
		expect(oku.kyuchiOkosu).toBe(true)
		-- 済む時に窮地を起こす段は、5 段と 2 段（#367。於兎と宇迦が開始時からいるので、1 段のうちに倒されても 2 段の窮地が
		-- 飛ばないように）
		for _, dan in teigi.dan do
			if dan.id ~= "Okukuruwa" then
				expect(dan.kyuchiOkosu).toBe(if dan.id == "Kishu" then true else nil)
			end
		end
		-- おえんの出る時の一言と、倒れた時の台詞は今のまま
		expect(Serifu.textOf("Iga3OenDeru")).toBe("糸を張れと言われたから張るだけ。恨まないでね")
	end
)

test(
	"伊賀3: 操作キャラが 4 段のうちに奥曲輪の 3 拠点を先に落としても、5 段は待たずに済み、済む時に 3 行ともその場で発動して 3 人とも囲まれる。6 段へ進んだ後も囲みは続き、頭を倒す・おえんを倒すで救える。遅れた戦線・将のいない戦線も同じ決まり（#343）",
	function()
		local haichi = Haichi.get("Iga3") :: Haichi.Haichi
		local mejirushi = haichi.shikenMejirushi :: Haichi.ShikenMejirushi
		local yochoByo = Config.Kyuchi.YochoByo
		-- 味方の 7 将（生きて部隊を率いている）。場所は引数で置く。nashi に書いた将は部隊を失っている
		local function shoList(ichi: { [string]: { x: number, z: number } }, nashi: { string }?): { Kyuchi.Sho }
			local list: { Kyuchi.Sho } = {}
			for _, butai in haichi.butai do
				if butai.gun == "Mikatagun" and butai.jonin then
					local p = ichi[butai.jonin] or { x = 0, z = 425 }
					local ushinatta = table.find(nashi or {}, butai.jonin) ~= nil
					table.insert(list, {
						id = butai.jonin,
						butai = if ushinatta then nil else butai.id,
						x = p.x,
						z = p.z,
						health = 1000,
						heisu = if ushinatta then 0 else 100,
					})
				end
			end
			return list
		end
		local chushin: { [string]: Kyuchi.Point } = {}
		for _, wana in Dankai.kyuchiOf("Iga3") do
			local k = mejirushi.kyoten[wana.chiiki.kyoten]
			chushin[wana.id] = { x = k.x + wana.chiiki.zure.x, z = k.z + wana.chiiki.zure.z }
		end
		-- 4 段（三の丸）の番まで進めた記録（2 段の窮地は、将が地域に来ないまま消える）
		local function sannomaruMade(): (Dankai.State, Kyuchi.State)
			local dankai = Dankai.new("Iga3") :: Dankai.State
			local kyuchi = Kyuchi.new("Iga3") :: Kyuchi.State
			Dankai.seiatsu(dankai, "ZensenJin")
			Dankai.okiru(dankai, "KariOto")
			Dankai.okiru(dankai, "KariUka")
			for _, id in { "Tosekiki", "Shosha", "Hiyadai" } do
				Dankai.hataraita(dankai, id)
			end
			-- 2 段も済む時に窮地を起こす段（#367）。ここでは起こさずに進める（下の見回りで、来ないまま消える）
			local kekka = Dankai.susumu(dankai, false)
			expect(kekka.kyuchiOkosu).toEqual({ "Kishu" })
			expect((Dankai.imaOf(dankai) :: Dankai.Dan).id).toBe("Sannomaru")
			Kyuchi.susumeru(
				kyuchi,
				{ now = 0, dt = 0.5, dan = "Sannomaru", sho = shoList({}), chushin = chushin, fukuhei = {} }
			)
			return dankai, kyuchi
		end
		local function imaOf(dankai: Dankai.State): string?
			local dan = Dankai.imaOf(dankai)
			return if dan then dan.id else nil
		end
		-- 済んだ段のうち、窮地を起こす段の未発動の行を発動させる（DankaiService → KyuchiService と同じ順）
		local function okosu(kyuchi: Kyuchi.State, kekka: Dankai.Kekka, ima: { Kyuchi.Sho }, now: number): { string }
			local list: { string } = {}
			for _, danId in kekka.kyuchiOkosu do
				for _, d in Kyuchi.danOwariOkosu(kyuchi, danId, ima, now) do
					table.insert(list, `{d.shurui}:{d.wana}:{tostring(d.sho)}`)
				end
			end
			return list
		end
		local function oenJotai(kyuchi: Kyuchi.State): { string }
			return { kyuchi.list[3].jotai, kyuchi.list[4].jotai, kyuchi.list[5].jotai }
		end
		local function owariOf(d: { Kyuchi.Dekigoto }): { string }
			local list: { string } = {}
			for _, item in d do
				-- 終わりの出来事だけ（体力の減りと、不覚の台詞 = #365 は下のテストで見る）
				if item.shurui ~= "Heri" and item.shurui ~= "Serifu" then
					table.insert(list, `{item.shurui}:{item.wana}:{tostring(item.riyu)}`)
				end
			end
			return list
		end
		local fukuhei = {
			OenNishi = { kashira = true, heisu = 200 },
			OenOte = { kashira = true, heisu = 200 },
			OenHigashi = { kashira = true, heisu = 200 },
		}

		-- 先に落とした回: 4 段のうちに、操作キャラが奥曲輪の 3 拠点を落とした。戦線の将は、まだ誰も奥曲輪に着いていない
		local dankai, kyuchi = sannomaruMade()
		for _, id in { "OkuNishi", "OkuNaka", "OkuHigashi" } do
			Dankai.seiatsu(dankai, id)
		end
		expect(Dankai.susumu(dankai, false).sunda).toEqual({})
		expect(imaOf(dankai)).toBe("Sannomaru")
		-- 3 つの曲輪が落ちて 4 段が済む。5 段も同じ呼び出しで済み（待たない）、6 段の番になる
		for _, id in { "NishiKuruwa", "OteKuruwa", "HigashiKuruwa" } do
			Dankai.seiatsu(dankai, id)
		end
		local ima = shoList({
			Karma = { x = -200, z = 40 },
			Atoza = { x = 0, z = 60 },
			Aun = { x = 210, z = 45 },
		})
		local kekka = Dankai.susumu(dankai, false)
		expect(kekka.sunda).toEqual({ "Sannomaru", "Okukuruwa" })
		expect(kekka.kyuchiOkosu).toEqual({ "Okukuruwa" })
		expect(imaOf(dankai)).toBe("Ninomaru")
		-- 済む時に、3 行とも、戦線の将のいる所で発動する（奥曲輪の範囲の外でも。相手は行の kouho の先頭）
		-- 不覚の台詞（#365）は、行の表の順で 1 人目のカルマがこの場で言う（アトザ・アウンは後の見回り）
		expect(okosu(kyuchi, kekka, ima, 10)).toEqual({
			"Yocho:OenNishi:Karma",
			"Yocho:OenOte:Atoza",
			"Yocho:OenHigashi:Aun",
			"Serifu:OenNishi:Karma",
		})
		expect(kyuchi.list[3].ichi).toEqual({ x = -200, z = 40 })
		expect(Kyuchi.dojiOf(kyuchi)).toBe(3)
		-- 6 段の番の見回りで、予兆の行は消えず、予兆の秒の後に 3 人とも囲まれる
		local d = Kyuchi.susumeru(
			kyuchi,
			{ now = 10 + yochoByo / 2, dt = 0.5, dan = "Ninomaru", sho = ima, chushin = chushin, fukuhei = {} }
		)
		expect(d).toEqual({})
		d = Kyuchi.susumeru(
			kyuchi,
			{ now = 10 + yochoByo, dt = 0.5, dan = "Ninomaru", sho = ima, chushin = chushin, fukuhei = {} }
		)
		expect(shuruiOf(d)).toEqual({ "Kakomu:OenNishi", "Kakomu:OenOte", "Kakomu:OenHigashi" })
		expect(oenJotai(kyuchi)).toEqual({ "Kakomi", "Kakomi", "Kakomi" })
		-- 6 段の番の間も囲みは続く。大手の伏兵の頭を倒すと、アトザが救える
		d = Kyuchi.susumeru(
			kyuchi,
			{ now = 20, dt = 0.5, dan = "Ninomaru", sho = ima, chushin = chushin, fukuhei = fukuhei }
		)
		expect(owariOf(d)).toEqual({})
		expect(oenJotai(kyuchi)).toEqual({ "Kakomi", "Kakomi", "Kakomi" })
		local oteNashi = table.clone(fukuhei)
		oteNashi.OenOte = { kashira = false, heisu = 150 }
		d = Kyuchi.susumeru(
			kyuchi,
			{ now = 25, dt = 0.5, dan = "Ninomaru", sho = ima, chushin = chushin, fukuhei = oteNashi }
		)
		expect(owariOf(d)).toEqual({ "Tasuketa:OenOte:Kashira" })
		-- おえん（罠の主）を倒すと、残りの 2 人も自由になる
		d = Kyuchi.susumeru(kyuchi, {
			now = 30,
			dt = 0.5,
			dan = "Ninomaru",
			sho = ima,
			chushin = chushin,
			fukuhei = fukuhei,
			nushiTaoreta = { TekiOen = true },
		})
		expect(owariOf(d)).toEqual({ "Tasuketa:OenNishi:Nushi", "Tasuketa:OenHigashi:Nushi" })

		-- 遅れた戦線: 5 段の番の間に大手のアトザだけが奥曲輪へ着いて囲まれ、西・東の手が着く前に 3 拠点が落ちた
		local dankai2, kyuchi2 = sannomaruMade()
		for _, id in { "NishiKuruwa", "OteKuruwa", "HigashiKuruwa" } do
			Dankai.seiatsu(dankai2, id)
		end
		kekka = Dankai.susumu(dankai2, false)
		expect(kekka.sunda).toEqual({ "Sannomaru" })
		expect(kekka.kyuchiOkosu).toEqual({})
		local okure = shoList({ Atoza = { x = 0, z = -60 }, KariYui = { x = -180, z = 30 } }, { "Karma" })
		d = Kyuchi.susumeru(
			kyuchi2,
			{ now = 20, dt = 0.5, dan = "Okukuruwa", sho = okure, chushin = chushin, fukuhei = {} }
		)
		expect(shuruiOf(d)).toEqual({ "Yocho:OenOte", "Serifu:OenOte" })
		d = Kyuchi.susumeru(
			kyuchi2,
			{ now = 20 + yochoByo, dt = 0.5, dan = "Okukuruwa", sho = okure, chushin = chushin, fukuhei = {} }
		)
		expect(shuruiOf(d)).toEqual({ "Kakomu:OenOte" })
		for _, id in { "OkuNishi", "OkuNaka", "OkuHigashi" } do
			Dankai.seiatsu(dankai2, id)
		end
		kekka = Dankai.susumu(dankai2, false)
		expect(kekka.sunda).toEqual({ "Okukuruwa" })
		expect(imaOf(dankai2)).toBe("Ninomaru")
		-- 済む時に、残りの 2 行が発動する（西の手は、部隊を失ったカルマの次の結）。囲まれているアトザの行はそのまま
		expect(okosu(kyuchi2, kekka, okure, 40)).toEqual({
			"Yocho:OenNishi:KariYui",
			"Yocho:OenHigashi:Aun",
			"Serifu:OenNishi:KariYui",
		})
		expect(oenJotai(kyuchi2)).toEqual({ "Yocho", "Kakomi", "Yocho" })
		expect({ kyuchi2.list[4].sho, kyuchi2.list[4].kakomiAt } :: { any }).toEqual(
			{ "Atoza", 20 + yochoByo } :: { any }
		)

		-- 将のいない戦線: 西の手の 3 将が部隊を失っていれば、西の行は発動せず、次の見回りで消える（今までどおり）
		local dankai3, kyuchi3 = sannomaruMade()
		for _, id in { "NishiKuruwa", "OteKuruwa", "HigashiKuruwa", "OkuNishi", "OkuNaka", "OkuHigashi" } do
			Dankai.seiatsu(dankai3, id)
		end
		local nishiNashi = shoList({}, { "Karma", "KariYui", "KariRei" })
		kekka = Dankai.susumu(dankai3, false)
		expect(okosu(kyuchi3, kekka, nishiNashi, 10)).toEqual({
			"Yocho:OenOte:Atoza",
			"Yocho:OenHigashi:Aun",
			"Serifu:OenOte:Atoza",
		})
		d = Kyuchi.susumeru(
			kyuchi3,
			{ now = 10, dt = 0.5, dan = "Ninomaru", sho = nishiNashi, chushin = chushin, fukuhei = {} }
		)
		expect(owariOf(d)).toEqual({ "Kieta:OenNishi:DanOwari" })
		expect(oenJotai(kyuchi3)).toEqual({ "Kieta", "Yocho", "Yocho" })

		-- 窓口で 5 段を飛ばした時は起こさない（3 行は、今までどおり次の見回りで消える）
		local dankai4, kyuchi4 = sannomaruMade()
		Dankai.tobasu(dankai4)
		kekka = Dankai.tobasu(dankai4)
		expect(kekka.sunda).toEqual({ "Okukuruwa" })
		expect(okosu(kyuchi4, kekka, ima, 10)).toEqual({})
		d = Kyuchi.susumeru(
			kyuchi4,
			{ now = 10, dt = 0.5, dan = "Ninomaru", sho = ima, chushin = chushin, fukuhei = {} }
		)
		expect(owariOf(d)).toEqual({
			"Kieta:OenNishi:DanOwari",
			"Kieta:OenOte:DanOwari",
			"Kieta:OenHigashi:DanOwari",
		})

		-- 通常の順（3 拠点が敵軍のまま 5 段に入る）: 西・大手・東の将が奥曲輪の範囲へ入った所から、3 行とも発動する
		local tsujo = Kyuchi.new("Iga3") :: Kyuchi.State
		-- 2 段の 2 行は、4 段までに消えている
		Kyuchi.susumeru(tsujo, { now = 0, dt = 0.5, dan = "Sannomaru", sho = {}, chushin = chushin, fukuhei = {} })
		local sannin = shoList({
			Karma = { x = -149, z = -100 },
			KariRei = { x = -152, z = -100 },
			Atoza = { x = 0, z = -51 },
			KariAnne = { x = 149, z = -100 },
		})
		d = Kyuchi.susumeru(
			tsujo,
			{ now = 0, dt = 0.5, dan = "Okukuruwa", sho = sannin, chushin = chushin, fukuhei = {} }
		)
		expect(shuruiOf(d)).toEqual({ "Yocho:OenNishi", "Yocho:OenOte", "Yocho:OenHigashi", "Serifu:OenNishi" })
		d = Kyuchi.susumeru(
			tsujo,
			{ now = 1, dt = 0.5, dan = "Okukuruwa", sho = sannin, chushin = chushin, fukuhei = {} }
		)
		expect(shuruiOf(d)).toEqual({ "Kakomu:OenNishi", "Kakomu:OenOte", "Kakomu:OenHigashi" })
		expect({ tsujo.list[3].sho, tsujo.list[4].sho, tsujo.list[5].sho } :: { any }).toEqual(
			{ "Karma", "Atoza", "KariAnne" } :: { any }
		)
		-- 目標の文は 3 人を 1 本にまとめる（#339 の共通の出し方）
		expect(Kyuchi.mokuhyoTextOf({ "カルマ", "アトザ", "餡音" })).toBe("カルマら3人を救え！")
		-- おえん（罠の主）を倒すと、3 人とも自由になる
		d = Kyuchi.susumeru(tsujo, {
			now = 30,
			dt = 0.5,
			dan = "Okukuruwa",
			sho = sannin,
			chushin = chushin,
			fukuhei = fukuhei,
			nushiTaoreta = { TekiOen = true },
		})
		expect(shuruiOf(d)).toEqual({ "Tasuketa:OenNishi", "Tasuketa:OenOte", "Tasuketa:OenHigashi" })
		for _, item in d do
			expect(item.riyu).toBe("Nushi")
		end
		-- お礼の台詞は 7 人ぶんある
		for _, butai in haichi.butai do
			if butai.gun == "Mikatagun" and butai.jonin then
				local orei = Kyuchi.oreiOf(butai.jonin)
				expect({ butai.jonin, orei ~= nil and Serifu.textOf((orei :: any).id) ~= nil } :: { any }).toEqual(
					{ butai.jonin, true } :: { any }
				)
			end
		end
	end
)

test(
	"伊賀3 の 5 段の大伏兵（#343）: 開始時の士気と兵数では、味方の部隊との交戦（データの計算）だけでは、将が倒れる前に伏兵は尽きない（囲まれた部隊だけでも、同じ戦線の部隊がそろっても。操作キャラが救いに行くか、おえんを倒さなければ救えなかったになる）。倒れるまでは 55〜100 秒で、大手・西の手・東の手の順に早い",
	function()
		local p = Config.Kyuchi
		local kosen = Config.Kosen
		local haichi = Haichi.get("Iga3") :: Haichi.Haichi
		local function heisuOf(butaiId: string): number
			return Haichi.heisuOf("Iga3", butaiId) :: number
		end
		-- 味方の部隊 mikata（先頭が囲まれた将の部隊）が、みんな伏兵と組んで交戦する。将の体力（囲まれた時 1000）が尽きるか、
		-- 伏兵が尽きるまで進めて、秒と、将が先に倒れたかを返す
		local function nagasu(row: Dankai.Kyuchi, mikata: { string }): (number, boolean)
			local sides: { [string]: Kosen.Side } = {}
			local kumi: { Kosen.Pair } = {}
			sides[row.fukuhei] = {
				heisu = heisuOf(row.fukuhei),
				shiki = Shiki.shokiOf("Iga3", "Tekigun"),
				strength = kosen.GunStrength.Tekigun,
			}
			for _, id in mikata do
				sides[id] = {
					heisu = heisuOf(id),
					shiki = Shiki.shokiOf("Iga3", "Mikatagun"),
					strength = kosen.GunStrength.Mikatagun,
				}
				table.insert(kumi, { a = id, b = row.fukuhei })
			end
			local fukuhei = sides[row.fukuhei]
			local hajimeHeisu = fukuhei.heisu
			local health, tame, byo = 1000, 0, 0
			local dt = p.Interval
			while health > 0 and fukuhei.heisu > 0 and byo < 600 do
				byo += dt
				for id, kekka in Kosen.senjoStep(sides, kumi, dt) do
					sides[id].heisu = kekka.heisu
					sides[id].fraction = kekka.fraction
				end
				local ryo, nokori = Kyuchi.heriOf(tame, dt, 1000, fukuhei.heisu, hajimeHeisu, p.Tsuyosa[row.tsuyosa])
				tame = nokori
				health -= ryo
			end
			return byo, health <= 0 and fukuhei.heisu > 0
		end
		-- 行ごとの、いちばん早い秒といちばん遅い秒
		local hayai: { [string]: number } = {}
		local osoi: { [string]: number } = {}
		for _, row in Dankai.kyuchiOf("Iga3") do
			if row.dan ~= "Okukuruwa" then
				continue
			end
			local sen: { string } = {}
			for _, butai in haichi.butai do
				if
					butai.gun == "Mikatagun"
					and butai.jonin
					and table.find(row.aite.kouho :: { string }, butai.jonin)
				then
					table.insert(sen, butai.id)
				end
			end
			for _, shoButai in sen do
				local zenin = { shoButai }
				for _, other in sen do
					if other ~= shoButai then
						table.insert(zenin, other)
					end
				end
				for _, bamen in { { "hitori", { shoButai } }, { "sen", zenin } } :: { any } do
					local byo, utareta = nagasu(row, bamen[2])
					expect({ row.id, shoButai, bamen[1], utareta } :: { any }).toEqual(
						{ row.id, shoButai, bamen[1], true } :: { any }
					)
					expect({ row.id, shoButai, bamen[1], byo >= 55 and byo <= 100 } :: { any }).toEqual(
						{ row.id, shoButai, bamen[1], true } :: { any }
					)
					hayai[row.id] = math.min(hayai[row.id] or math.huge, byo)
					osoi[row.id] = math.max(osoi[row.id] or 0, byo)
				end
			end
		end
		-- 囲まれた部隊だけの時（いちばん早い時）で比べて、大手 → 西の手 → 東の手の順に危なくなる
		expect(hayai.OenOte < hayai.OenNishi).toBe(true)
		expect(hayai.OenNishi < hayai.OenHigashi).toBe(true)
	end
)

-- 不覚の台詞（#365）のテストで使う、作り物の行（相手の将を 1 人だけ書く。見た目の種類は引数）
local function fukakuTeigiOf(id: string, aite: string, mitame: string, nushi: string?): Dankai.Kyuchi
	local row = teigiOf(id, { aite })
	row.mitame = mitame
	row.nushi = nushi
	return row
end

test(
	"不覚の台詞の表（#365）: fukakuOf は見た目の種類と将で引ける。同じ将でも見た目で違う。表に無い組み合わせは nil。表情と台詞の ID は正しく、文は本文の 9 本と、伊賀4 の罠（#407）の 6 本",
	function()
		expect(Kyuchi.fukakuOf("KariRei", "Fukuhei")).toEqual({ hyojo = "Odoroki", id = "KyuchiFukakuFukuheiRei" })
		expect(Kyuchi.fukakuOf("KariRei", "Ito")).toEqual({ hyojo = "Kumon", id = "KyuchiFukakuItoRei" })
		expect(Kyuchi.fukakuOf("KariShion", "Kitsunebi")).toEqual({
			hyojo = "Odoroki",
			id = "KyuchiFukakuKitsunebiShion",
		})
		expect(Kyuchi.fukakuOf("KariShion", "Ito")).toEqual({ hyojo = "Odoroki", id = "KyuchiFukakuItoShion" })
		expect(Kyuchi.fukakuOf("Aun", "Ito")).toEqual({ hyojo = "Ikari", id = "KyuchiFukakuItoAun" })
		-- 表に無い組み合わせ（その見た目では囲まれない将・無い見た目・無い将）
		expect(Kyuchi.fukakuOf("KariShion", "Fukuhei")).toBe(nil)
		expect(Kyuchi.fukakuOf("KariRei", "Kitsunebi")).toBe(nil)
		expect(Kyuchi.fukakuOf("KariYui", "Fukuhei")).toBe(nil)
		-- 伊賀4 の罠（#407）: 久遠の伏兵（見た目は伏兵）の 3 人と、伏せ鉄砲の 3 人
		expect(Kyuchi.fukakuOf("Karma", "Fukuhei")).toEqual({ hyojo = "Kumon", id = "KyuchiFukakuFukuheiKarma" })
		expect(Kyuchi.fukakuOf("KariShion", "FuseTeppo")).toEqual({
			hyojo = "Odoroki",
			id = "KyuchiFukakuFuseTeppoShion",
		})
		expect(Kyuchi.fukakuOf("Karma", "FuseTeppo")).toBe(nil)
		expect(Kyuchi.fukakuOf("KariRei", "Nai")).toBe(nil)
		expect(Kyuchi.fukakuOf("Nai", "Ito")).toBe(nil)
		local kazu = 0
		local ids: { [string]: boolean } = {}
		for mitame, row in Kyuchi.FUKAKU do
			-- 見た目の種類は Kyuchi 節の Mitame にある
			expect({ mitame, Config.Kyuchi.Mitame[mitame] ~= nil } :: { any }).toEqual({ mitame, true } :: { any })
			for _, fukaku in row do
				kazu += 1
				expect({ fukaku.id, ids[fukaku.id] == nil } :: { any }).toEqual({ fukaku.id, true } :: { any })
				ids[fukaku.id] = true
				expect({ fukaku.id, Serifu.textOf(fukaku.id) ~= nil } :: { any }).toEqual(
					{ fukaku.id, true } :: { any }
				)
				expect(table.find(RemoteSchema.hyojo, fukaku.hyojo) ~= nil).toBe(true)
				-- 不覚の台詞は全部「先に出す」台詞（順番待ちの後ろに回って「救え」より後に出ない。Serifu.luau の sakidashiIds）
				expect({ fukaku.id, Serifu.isSakidashi(fukaku.id) } :: { any }).toEqual({ fukaku.id, true } :: { any })
			end
		end
		expect(kazu).toBe(9 + 6)
		-- お礼の台詞は「先に出す」台詞ではない（救えた後の一言は順番どおり）
		for _, orei in Kyuchi.OREI do
			expect({ orei.id, Serifu.isSakidashi(orei.id) } :: { any }).toEqual({ orei.id, false } :: { any })
		end
		expect(Serifu.textOf("KyuchiFukakuFukuheiRei")).toBe(
			"くっ、不覚…！ こんな所に兵が潜んでいたなんて"
		)
		expect(Serifu.textOf("KyuchiFukakuItoAtoza")).toBe("ちっ…不覚。糸の罠か、囲まれた")
	end
)

-- 出来事の並びから、不覚の台詞（Serifu）だけを「罠:将:台詞 ID:出しておく秒」で並べる
local function serifuOf(dekigoto: { Kyuchi.Dekigoto }): { string }
	local list = {}
	for _, d in dekigoto do
		if d.shurui == "Serifu" then
			local serifu = d.serifu :: { hyojo: string, id: string }
			table.insert(list, `{d.wana}:{tostring(d.sho)}:{serifu.id}:{tostring(d.byo)}`)
		end
	end
	return list
end

test(
	"不覚の台詞（#365）: 1 人だけの時は、予兆と同じ呼び出しで台詞の出来事を 1 回返す（出しておく秒は付けない）。「救え」（目標と知らせ）は台詞の出だしから SukueMaByo 秒後。その前は囲んでいても出ない",
	function()
		local state = stateOf({ fukakuTeigiOf("A", "KariRei", "Fukuhei") })
		local wana = state.list[1]
		local rei = sho("KariRei", 5, 5)
		local d = Kyuchi.susumeru(state, nyuryoku({ now = 0, dan = "Ban", sho = { rei } }), P)
		expect(d).toEqual({
			{ shurui = "Yocho", wana = "A", sho = "KariRei", butai = "MikataKariRei", ichi = { x = 5, z = 5 } },
			{
				shurui = "Serifu",
				wana = "A",
				sho = "KariRei",
				serifu = { hyojo = "Odoroki", id = "KyuchiFukakuFukuheiRei" },
			},
		} :: { any })
		-- 台詞の出だしは予兆の時刻。1 人だけなので、出しておく秒は無い（台詞の仕組みの今の秒）
		expect({ wana.serifuAt, wana.hanashitaAt, wana.serifuByo } :: { any }).toEqual({ 0, 0, nil } :: { any })
		-- 予兆の間は、その時刻の前でも後でも出ない。台詞は 2 度言わない
		expect({ Kyuchi.sukueDeruKa(wana, 0, P), Kyuchi.sukueDeruKa(wana, 3, P) }).toEqual({ false, false })
		expect(Kyuchi.susumeru(state, nyuryoku({ now = 0.5, dan = "Ban", sho = { rei } }), P)).toEqual({})
		-- 囲み（体力の減り・交戦の始まり）は今までどおり YochoByo 秒後。「救え」はまだ出ない
		d = Kyuchi.susumeru(state, nyuryoku({ now = 1, dan = "Ban", sho = { rei } }), P)
		expect(shuruiOf(d)).toEqual({ "Kakomu:A" })
		expect({ wana.jotai, wana.kakomiAt } :: { any }).toEqual({ "Kakomi", 1 } :: { any })
		expect(#Kyuchi.kakomiListOf(state)).toBe(1)
		for _, now in { 1, 1.5, 2, 2.4 } do
			expect({ now, Kyuchi.sukueDeruKa(wana, now, P) } :: { any }).toEqual({ now, false } :: { any })
			expect(#Kyuchi.sukueListOf(state, now, P)).toBe(0)
			expect(#Kyuchi.shiraseToru(state, now, { A = true }, P)).toBe(0)
		end
		expect(wana.shiraseAt).toBe(nil)
		-- SukueMaByo 秒を過ぎた見回りで出る。知らせは 1 回だけ取り出せる
		expect(Kyuchi.sukueDeruKa(wana, 2.5, P)).toBe(true)
		expect(Kyuchi.sukueListOf(state, 2.5, P)).toEqual({ wana })
		expect(Kyuchi.shiraseToru(state, 2.5, { A = true }, P)).toEqual({ wana })
		expect(wana.shiraseAt).toBe(2.5)
		expect(#Kyuchi.shiraseToru(state, 3, { A = true }, P)).toBe(0)
		expect(Kyuchi.sukueDeruKa(wana, 30, P)).toBe(true)
		-- 秒を省くと Config.luau の値
		expect(Kyuchi.sukueDeruKa(wana, Config.Kyuchi.SukueMaByo - 0.1)).toBe(false)
		expect(Kyuchi.sukueDeruKa(wana, Config.Kyuchi.SukueMaByo)).toBe(true)
		-- 囲んでいる間の減りは、「救え」を待たせている間も今までどおり（見せ方だけ遅らせる）
		local hikaku = stateOf({ teigiOf("A") })
		local hito = kakomu(hikaku)
		local fukuhei = { A = { kashira = true, heisu = 40 } }
		local a = Kyuchi.susumeru(state, nyuryoku({ now = 1.5, dan = "Ban", sho = { rei }, fukuhei = fukuhei }), P)
		local b = Kyuchi.susumeru(hikaku, nyuryoku({ now = 1.5, dan = "Ban", sho = { hito }, fukuhei = fukuhei }), P)
		expect(shuruiOf(a)).toEqual({ "Heri:A" })
		expect({ a[1].shurui, a[1].ryo } :: { any }).toEqual({ b[1].shurui, b[1].ryo } :: { any })
		-- 窓口の発動と、段が済む時の発動も、同じ呼び出しで台詞を返す（予兆の 1 か所）
		local mado = stateOf({ fukakuTeigiOf("A", "KariRei", "Fukuhei") })
		local okoshita = Kyuchi.okosu(mado, "A", rei, 5, P) :: { Kyuchi.Dekigoto }
		expect(shuruiOf(okoshita)).toEqual({ "Yocho:A", "Serifu:A" })
		expect(mado.list[1].serifuAt).toBe(5)
		local dan = stateOf({ fukakuTeigiOf("A", "KariRei", "Fukuhei") })
		expect(shuruiOf(Kyuchi.danOwariOkosu(dan, "Ban", { rei }, 7, nil, P))).toEqual({ "Yocho:A", "Serifu:A" })
		expect(dan.list[1].serifuAt).toBe(7)
	end
)

test(
	"不覚の台詞（#365）: 台詞の無い行（表に無い組み合わせ）と、台詞を出せなかった行は、今までどおり囲んだらすぐ「救え」。伏兵を出せなかった罠は知らせない",
	function()
		-- 表に無い将
		local state = stateOf({ teigiOf("A") })
		local wana = state.list[1]
		local rei = sho("Rei", 5, 5)
		local d = Kyuchi.susumeru(state, nyuryoku({ now = 0, dan = "Ban", sho = { rei } }), P)
		expect(shuruiOf(d)).toEqual({ "Yocho:A" })
		expect({ wana.serifuAt, wana.hanashitaAt } :: { any }).toEqual({ nil, nil } :: { any })
		expect(Kyuchi.sukueDeruKa(wana, 0.5, P)).toBe(false)
		Kyuchi.susumeru(state, nyuryoku({ now = 1, dan = "Ban", sho = { rei } }), P)
		expect(Kyuchi.sukueDeruKa(wana, 1, P)).toBe(true)
		expect(Kyuchi.sukueListOf(state, 1, P)).toEqual({ wana })
		-- 伏兵を出せなかった罠（次の見回りで消える）は、知らせない。出せた罠は囲んだ見回りで知らせる
		expect(#Kyuchi.shiraseToru(state, 1, {}, P)).toBe(0)
		expect(wana.shiraseAt).toBe(nil)
		expect(Kyuchi.shiraseToru(state, 1, { A = true }, P)).toEqual({ wana })
		expect(#Kyuchi.shiraseToru(state, 1.5, { A = true }, P)).toBe(0)
		-- 表にある将でも、見た目の種類が違えば台詞は無い
		local chigau = stateOf({ fukakuTeigiOf("A", "KariRei", "Kitsunebi") })
		d = Kyuchi.susumeru(chigau, nyuryoku({ now = 0, dan = "Ban", sho = { sho("KariRei", 5, 5) } }), P)
		expect(shuruiOf(d)).toEqual({ "Yocho:A" })
		expect(chigau.list[1].serifuAt).toBe(nil)
		-- 台詞を持つ将でも、台詞を出せなかった時（動かす側が出だしを忘れさせる）は、囲んだらすぐ。後の見回りで言い直さない
		local dasenai = stateOf({ fukakuTeigiOf("A", "KariRei", "Fukuhei") })
		local kariRei = sho("KariRei", 5, 5)
		d = Kyuchi.susumeru(dasenai, nyuryoku({ now = 0, dan = "Ban", sho = { kariRei } }), P)
		expect(shuruiOf(d)).toEqual({ "Yocho:A", "Serifu:A" })
		Kyuchi.serifuWasureru(dasenai, "A")
		Kyuchi.serifuWasureru(dasenai, "Nai")
		expect(dasenai.list[1].serifuAt).toBe(nil)
		d = Kyuchi.susumeru(dasenai, nyuryoku({ now = 1, dan = "Ban", sho = { kariRei } }), P)
		expect(shuruiOf(d)).toEqual({ "Kakomu:A" })
		expect(Kyuchi.sukueDeruKa(dasenai.list[1], 1, P)).toBe(true)
	end
)

test(
	"不覚の台詞（#365）: 「救え」の前に片付いた行（救えた・主が倒された・将が倒れた・予兆の間に将が倒れた・主がいない・伏兵を出せなかった）は、SukueMaByo の前でも後でも「救え」も知らせも出ない",
	function()
		local fukuhei = { A = { kashira = true, heisu = 40 } }
		-- 台詞を言った所（時刻 0 に予兆）から、tsuzuki で片付ける。その後はどの時刻でも出ない
		local function tashikameru(
			namae: string,
			jotai: Kyuchi.Jotai,
			riyu: Kyuchi.Riyu?,
			tsuzuki: (state: Kyuchi.State, rei: Kyuchi.Sho) -> ()
		)
			local state = stateOf({ fukakuTeigiOf("A", "KariRei", "Fukuhei", "TekiNushi") })
			local wana = state.list[1]
			local rei = sho("KariRei", 5, 5)
			local d = Kyuchi.susumeru(state, nyuryoku({ now = 0, dan = "Ban", sho = { rei } }), P)
			expect(shuruiOf(d)).toEqual({ "Yocho:A", "Serifu:A" })
			tsuzuki(state, rei)
			expect({ namae, wana.jotai, wana.riyu } :: { any }).toEqual({ namae, jotai, riyu } :: { any })
			for _, now in { 2, 2.4, 2.5, 3, 30 } do
				expect({ namae, now, Kyuchi.sukueDeruKa(wana, now, P) } :: { any }).toEqual(
					{ namae, now, false } :: { any }
				)
				expect(#Kyuchi.sukueListOf(state, now, P)).toBe(0)
				expect(#Kyuchi.shiraseToru(state, now, { A = true }, P)).toBe(0)
			end
			expect(wana.shiraseAt).toBe(nil)
		end
		-- 予兆の間に将が倒れた（Modosu。待ちへ戻り、台詞の出だしも言った印も忘れる）
		tashikameru("Modosu", "Machi", nil, function(state)
			local d = Kyuchi.susumeru(state, nyuryoku({ now = 0.5, dan = "Ban", sho = {} }), P)
			expect(shuruiOf(d)).toEqual({ "Modosu:A" })
			expect({ state.list[1].serifuAt, state.list[1].hanashitaAt } :: { any }).toEqual({ nil, nil } :: { any })
		end)
		-- 予兆の間に罠の主が倒された（NushiNashi）
		tashikameru("NushiNashi", "Kieta", "NushiNashi", function(state, rei)
			local d = Kyuchi.susumeru(
				state,
				nyuryoku({ now = 0.5, dan = "Ban", sho = { rei }, nushiTaoreta = { TekiNushi = true } }),
				P
			)
			expect(shuruiOf(d)).toEqual({ "Modosu:A", "Kieta:A" })
		end)
		-- 囲んだ後、SukueMaByo の前に伏兵の頭が倒れた（救えた）
		tashikameru("Tasuketa", "Tasuketa", "Kashira", function(state, rei)
			Kyuchi.susumeru(state, nyuryoku({ now = 1, dan = "Ban", sho = { rei } }), P)
			Kyuchi.susumeru(state, nyuryoku({ now = 1.5, dan = "Ban", sho = { rei }, fukuhei = fukuhei }), P)
			local d = Kyuchi.susumeru(
				state,
				nyuryoku({ now = 2, dan = "Ban", sho = { rei }, fukuhei = { A = { kashira = false, heisu = 40 } } }),
				P
			)
			expect(shuruiOf(d)).toEqual({ "Tasuketa:A" })
		end)
		-- 囲んだ後、SukueMaByo の前に罠の主が倒された（救えた・理由 Nushi）
		tashikameru("Nushi", "Tasuketa", "Nushi", function(state, rei)
			Kyuchi.susumeru(state, nyuryoku({ now = 1, dan = "Ban", sho = { rei } }), P)
			local d = Kyuchi.susumeru(
				state,
				nyuryoku({
					now = 1.5,
					dan = "Ban",
					sho = { rei },
					fukuhei = fukuhei,
					nushiTaoreta = { TekiNushi = true },
				}),
				P
			)
			expect(shuruiOf(d)).toEqual({ "Tasuketa:A" })
		end)
		-- 囲んだ後、SukueMaByo の前に将が倒された
		tashikameru("Utareta", "Utareta", "Utareta", function(state, rei)
			Kyuchi.susumeru(state, nyuryoku({ now = 1, dan = "Ban", sho = { rei } }), P)
			local d = Kyuchi.susumeru(state, nyuryoku({ now = 1.5, dan = "Ban", sho = {}, fukuhei = fukuhei }), P)
			expect(shuruiOf(d)).toEqual({ "Utareta:A" })
		end)
		-- 伏兵を出せなかった（囲んだ次の見回りで消える）
		tashikameru("FukuheiNashi", "Kieta", "FukuheiNashi", function(state, rei)
			Kyuchi.susumeru(state, nyuryoku({ now = 1, dan = "Ban", sho = { rei } }), P)
			local d = Kyuchi.susumeru(state, nyuryoku({ now = 1.5, dan = "Ban", sho = { rei } }), P)
			expect(shuruiOf(d)).toEqual({ "Kieta:A" })
		end)
		-- 「救え」を出した後に救えた行は、そこで消える（知らせは重ねない）
		local state = stateOf({ fukakuTeigiOf("A", "KariRei", "Fukuhei") })
		local wana = state.list[1]
		local rei = sho("KariRei", 5, 5)
		Kyuchi.susumeru(state, nyuryoku({ now = 0, dan = "Ban", sho = { rei } }), P)
		Kyuchi.susumeru(state, nyuryoku({ now = 1, dan = "Ban", sho = { rei } }), P)
		Kyuchi.susumeru(state, nyuryoku({ now = 2.5, dan = "Ban", sho = { rei }, fukuhei = fukuhei }), P)
		expect(Kyuchi.shiraseToru(state, 2.5, { A = true }, P)).toEqual({ wana })
		Kyuchi.susumeru(
			state,
			nyuryoku({ now = 5, dan = "Ban", sho = { rei }, fukuhei = { A = { kashira = false, heisu = 40 } } }),
			P
		)
		expect({ wana.jotai, Kyuchi.sukueDeruKa(wana, 5, P) } :: { any }).toEqual({ "Tasuketa", false } :: { any })
		expect(#Kyuchi.shiraseToru(state, 5, { A = true }, P)).toBe(0)
		-- 予兆の間に倒れて待ちへ戻った罠は、また発動すれば台詞からやり直す（前の時刻は残らない）
		local modoru = stateOf({ fukakuTeigiOf("A", "KariRei", "Fukuhei") })
		Kyuchi.susumeru(modoru, nyuryoku({ now = 0, dan = "Ban", sho = { rei } }), P)
		Kyuchi.susumeru(modoru, nyuryoku({ now = 0.5, dan = "Ban", sho = {} }), P)
		local d = Kyuchi.susumeru(modoru, nyuryoku({ now = 20, dan = "Ban", sho = { rei } }), P)
		expect(shuruiOf(d)).toEqual({ "Yocho:A", "Serifu:A" })
		expect({ modoru.list[1].serifuAt, modoru.list[1].hanashitaAt } :: { any }).toEqual({ 20, 20 } :: { any })
	end
)

test(
	"不覚の台詞（#365。本人 2026-12-06「3人とも話させて」）: 同じ見回りで何人も予兆に入った時、台詞を持つ将が行の表の順に 1 人ずつ言う。出だしは 0・SukueMaByo・× 2 にずれ、見回りごとに 1 人ずつ台詞の出来事が返り、「救え」も 1 人ずつ出る。台詞の無い将は順に数えず、囲んだらすぐ。知らせは組の全員がそろった見回りで 1 本（#372）",
	function()
		-- A は台詞の無い将、B は令（伏兵）、C は紫苑（狐火）、D はアウン（糸）。地域は 100 ずつ離す
		local state = stateOf({
			teigiOf("A", { "Rei" }),
			fukakuTeigiOf("B", "KariRei", "Fukuhei"),
			fukakuTeigiOf("C", "KariShion", "Kitsunebi"),
			fukakuTeigiOf("D", "Aun", "Ito"),
		})
		local a, b, c, dd = state.list[1], state.list[2], state.list[3], state.list[4]
		local chushin = {
			A = { x = 0, z = 0 },
			B = { x = 100, z = 0 },
			C = { x = 200, z = 0 },
			D = { x = 300, z = 0 },
		}
		local yonin = { sho("Rei", 0, 0), sho("KariRei", 100, 0), sho("KariShion", 200, 0), sho("Aun", 300, 0) }
		local pp = table.clone(P)
		pp.DojiJogen = 4
		-- 紫苑とアウンが先に地域へ入って待っていた（同時の上限 0 で発動を止めておく）。発動の出来事は入った順（C・D が先）
		local tome = table.clone(P)
		tome.DojiJogen = 0
		expect(
			Kyuchi.susumeru(
				state,
				nyuryoku({ now = -1, dan = "Ban", sho = { yonin[3], yonin[4] }, chushin = chushin }),
				tome
			)
		).toEqual({})
		local d = Kyuchi.susumeru(state, nyuryoku({ now = 0, dan = "Ban", sho = yonin, chushin = chushin }), pp)
		-- 台詞の順は、出来事の並びの順（C・D・A・B）ではなく行の表の順。先頭の A は台詞が無いので、B の令が 1 人目
		expect(shuruiOf(d)).toEqual({ "Yocho:C", "Yocho:D", "Yocho:A", "Yocho:B", "Serifu:B" })
		expect({ a.serifuAt, b.serifuAt, c.serifuAt, dd.serifuAt } :: { any }).toEqual({ nil, 0, 2.5, 5 } :: { any })
		-- 何人も並べた組の台詞には、出しておく秒（次の将までの間 + 見回りの間隔）を付ける。台詞の無い行には付けない
		local byo = Kyuchi.serifuByoOf(pp)
		expect(byo).toBe(3)
		expect({ a.serifuByo, b.serifuByo, c.serifuByo, dd.serifuByo } :: { any }).toEqual(
			{ nil, byo, byo, byo } :: { any }
		)
		expect(serifuOf(d)).toEqual({ "B:KariRei:KyuchiFukakuFukuheiRei:3" })
		-- 次の見回りまでは誰も言わない。囲みは 4 人とも予兆の 1 秒後（今までどおり）
		expect(Kyuchi.susumeru(state, nyuryoku({ now = 0.5, dan = "Ban", sho = yonin, chushin = chushin }), pp)).toEqual({})
		d = Kyuchi.susumeru(state, nyuryoku({ now = 1, dan = "Ban", sho = yonin, chushin = chushin }), pp)
		expect(shuruiOf(d)).toEqual({ "Kakomu:A", "Kakomu:B", "Kakomu:C", "Kakomu:D" })
		local deta = { A = true, B = true, C = true, D = true }
		local hei = { kashira = true, heisu = 40 }
		local fukuhei = { A = hei, B = hei, C = hei, D = hei }
		-- 時刻 now の見回りを進めて、その見回りの台詞・「救え」を出している行・知らせを取り出した行を読む
		local function mimawaru(now: number): ({ string }, { string }, { string })
			local dekigoto = Kyuchi.susumeru(
				state,
				nyuryoku({ now = now, dan = "Ban", sho = yonin, chushin = chushin, fukuhei = fukuhei }),
				pp
			)
			local sukue, shirase = {}, {}
			for _, wana in Kyuchi.sukueListOf(state, now, pp) do
				table.insert(sukue, wana.teigi.id)
			end
			for _, wana in Kyuchi.shiraseToru(state, now, deta, pp) do
				table.insert(shirase, wana.teigi.id)
			end
			return serifuOf(dekigoto), sukue, shirase
		end
		-- 台詞の無い A は、囲んだらすぐ「救え」。知らせは同じ組（同じ呼び出しで予兆に入った 4 人）がそろうまで待つ（#372）
		expect({ mimawaru(1.5) } :: { any }).toEqual({ {}, { "A" }, {} } :: { any })
		expect({ mimawaru(2) } :: { any }).toEqual({ {}, { "A" }, {} } :: { any })
		-- 2.5 秒: 2 人目（紫苑）が言い、1 人目（令）の「救え」が足される
		expect({ mimawaru(2.5) } :: { any }).toEqual({
			{ "C:KariShion:KyuchiFukakuKitsunebiShion:3" },
			{ "A", "B" },
			{},
		} :: { any })
		for _, now in { 3, 3.5, 4, 4.5 } do
			expect({ now, mimawaru(now) } :: { any }).toEqual({ now, {}, { "A", "B" }, {} } :: { any })
		end
		-- 5 秒: 3 人目（アウン）が言い、2 人目の「救え」が足される
		expect({ mimawaru(5) } :: { any }).toEqual({
			{ "D:Aun:KyuchiFukakuItoAun:3" },
			{ "A", "B", "C" },
			{},
		} :: { any })
		expect({ mimawaru(7) } :: { any }).toEqual({ {}, { "A", "B", "C" }, {} } :: { any })
		-- 7.5 秒: 3 人目の「救え」。組の 4 人がそろったので、知らせを 4 人ぶん一緒に取り出す。台詞はもう誰も言わない（1 人 1 回）
		expect({ mimawaru(7.5) } :: { any }).toEqual({ {}, { "A", "B", "C", "D" }, { "A", "B", "C", "D" } } :: { any })
		expect({ mimawaru(20) } :: { any }).toEqual({ {}, { "A", "B", "C", "D" }, {} } :: { any })
		expect({ b.hanashitaAt, c.hanashitaAt, dd.hanashitaAt } :: { any }).toEqual({ 0, 2.5, 5 } :: { any })
		expect({ a.shiraseAt, b.shiraseAt, c.shiraseAt, dd.shiraseAt } :: { any }).toEqual(
			{ 7.5, 7.5, 7.5, 7.5 } :: { any }
		)
		-- sukueDeruKa は行ごとに、その行の台詞の出だし + SukueMaByo を見る
		expect({ Kyuchi.sukueDeruKa(c, 4.9, pp), Kyuchi.sukueDeruKa(c, 5, pp) }).toEqual({ false, true })
		expect({ Kyuchi.sukueDeruKa(dd, 7.4, pp), Kyuchi.sukueDeruKa(dd, 7.5, pp) }).toEqual({ false, true })
	end
)

test(
	"不覚の台詞（#365）: 順番が来る前に片付いた行（救えた・予兆の間に将が倒れた）は言わない。後ろの行の出だしは詰めない。次の見回りで予兆に入った将は別の組で、自分の予兆の時に言う",
	function()
		local state = stateOf({
			fukakuTeigiOf("B", "KariRei", "Fukuhei"),
			fukakuTeigiOf("C", "KariShion", "Kitsunebi"),
			fukakuTeigiOf("D", "Aun", "Ito"),
			fukakuTeigiOf("E", "Karma", "Ito"),
		})
		local chushin = {
			B = { x = 100, z = 0 },
			C = { x = 200, z = 0 },
			D = { x = 300, z = 0 },
			E = { x = 400, z = 0 },
		}
		local rei, shion, aun, karma =
			sho("KariRei", 100, 0), sho("KariShion", 200, 0), sho("Aun", 300, 0), sho("Karma", 400, 0)
		local pp = table.clone(P)
		pp.DojiJogen = 4
		local hei = { kashira = true, heisu = 40 }
		local d =
			Kyuchi.susumeru(state, nyuryoku({ now = 0, dan = "Ban", sho = { rei, shion, aun }, chushin = chushin }), pp)
		expect(shuruiOf(d)).toEqual({ "Yocho:B", "Yocho:C", "Yocho:D", "Serifu:B" })
		-- 3 人目のアウンが予兆の間に倒れた: 待ちへ戻り、順番（5 秒）が来ても言わない
		d = Kyuchi.susumeru(state, nyuryoku({ now = 0.5, dan = "Ban", sho = { rei, shion }, chushin = chushin }), pp)
		expect(shuruiOf(d)).toEqual({ "Modosu:D" })
		expect({ state.list[3].serifuAt, state.list[3].serifuByo } :: { any }).toEqual({ nil, nil } :: { any })
		d = Kyuchi.susumeru(state, nyuryoku({ now = 1, dan = "Ban", sho = { rei, shion }, chushin = chushin }), pp)
		expect(shuruiOf(d)).toEqual({ "Kakomu:B", "Kakomu:C" })
		Kyuchi.susumeru(
			state,
			nyuryoku({ now = 1.5, dan = "Ban", sho = { rei, shion }, chushin = chushin, fukuhei = { B = hei, C = hei } }),
			pp
		)
		-- 2 人目の紫苑が、順番（2.5 秒）の前に救えた: 言わない。「救え」も知らせも出ない
		d = Kyuchi.susumeru(
			state,
			nyuryoku({
				now = 2,
				dan = "Ban",
				sho = { rei, shion },
				chushin = chushin,
				fukuhei = { B = hei, C = { kashira = false, heisu = 40 } },
			}),
			pp
		)
		expect(shuruiOf(d)).toEqual({ "Heri:B", "Tasuketa:C" })
		for _, now in { 2.5, 3, 5, 7.5 } do
			d = Kyuchi.susumeru(
				state,
				nyuryoku({ now = now, dan = "Ban", sho = { rei, shion }, chushin = chushin, fukuhei = { B = hei } }),
				pp
			)
			expect({ now, serifuOf(d) } :: { any }).toEqual({ now, {} } :: { any })
			expect(Kyuchi.sukueDeruKa(state.list[2], now, pp)).toBe(false)
		end
		expect(state.list[2].hanashitaAt).toBe(nil)
		expect(Kyuchi.sukueListOf(state, 7.5, pp)).toEqual({ state.list[1] })
		-- 同じ見回りで片付いた行は、その見回りが順番でも言わない（状態の移りの後に台詞を決める）
		local onaji =
			stateOf({ fukakuTeigiOf("B", "KariRei", "Fukuhei"), fukakuTeigiOf("C", "KariShion", "Kitsunebi") })
		Kyuchi.susumeru(onaji, nyuryoku({ now = 0, dan = "Ban", sho = { rei, shion }, chushin = chushin }), pp)
		Kyuchi.susumeru(onaji, nyuryoku({ now = 1, dan = "Ban", sho = { rei, shion }, chushin = chushin }), pp)
		d = Kyuchi.susumeru(
			onaji,
			nyuryoku({ now = 2.5, dan = "Ban", sho = { rei }, chushin = chushin, fukuhei = { B = hei, C = hei } }),
			pp
		)
		expect(shuruiOf(d)).toEqual({ "Heri:B", "Utareta:C" })
		-- 次の見回りで予兆に入った将（カルマ）は別の組: 自分の予兆の時に言い、出しておく秒は付かない（1 人だけ）
		d = Kyuchi.susumeru(
			state,
			nyuryoku({ now = 8, dan = "Ban", sho = { rei, shion, karma }, chushin = chushin, fukuhei = { B = hei } }),
			pp
		)
		expect(serifuOf(d)).toEqual({ "E:Karma:KyuchiFukakuItoKarma:nil" })
		expect({ state.list[4].serifuAt, state.list[4].serifuByo } :: { any }).toEqual({ 8, nil } :: { any })
	end
)

test(
	"伊賀3 の 5 段の大伏兵（#365）: 段が済む時に 3 人が同時に予兆に入ると、西の手・大手・東の手の順に 1 人ずつ言う（0・SukueMaByo・× 2 秒）。「救え」は 1 人ずつ伸びる（カルマ → カルマ・アトザ → カルマら3人）。知らせは 3 人目の「救え」の時に 3 人で 1 本（#372。糸脈の弱体）",
	function()
		local haichi = Haichi.get("Iga3") :: Haichi.Haichi
		local shoList: { Kyuchi.Sho } = {}
		for _, butai in haichi.butai do
			if butai.gun == "Mikatagun" and butai.jonin then
				table.insert(
					shoList,
					{ id = butai.jonin, butai = butai.id, x = 0, z = 425, health = 1000, heisu = 100 }
				)
			end
		end
		local state = Kyuchi.new("Iga3") :: Kyuchi.State
		local ma = Config.Kyuchi.SukueMaByo
		-- 出しておく秒は、次の将までの間より見回りの間隔だけ長く（次の台詞が届く前に帯を空けない）、今の 1 本の秒より短い
		local byo = Kyuchi.serifuByoOf()
		expect(byo).toBe(ma + Config.Kyuchi.Interval)
		expect(byo > ma and byo < Config.Serifu.BattleTime).toBe(true)
		local d = Kyuchi.danOwariOkosu(state, "Okukuruwa", shoList, 100)
		expect(shuruiOf(d)).toEqual({ "Yocho:OenNishi", "Yocho:OenOte", "Yocho:OenHigashi", "Serifu:OenNishi" })
		expect(serifuOf(d)).toEqual({ `OenNishi:Karma:KyuchiFukakuItoKarma:{byo}` })
		local oen = { state.list[3], state.list[4], state.list[5] }
		expect({ oen[1].serifuAt, oen[2].serifuAt, oen[3].serifuAt } :: { any }).toEqual(
			{ 100, 100 + ma, 100 + ma * 2 } :: { any }
		)
		local deta = { OenNishi = true, OenOte = true, OenHigashi = true }
		local hei = { kashira = true, heisu = 200 }
		local fukuhei = { OenNishi = hei, OenOte = hei, OenHigashi = hei }
		-- 時刻 now の見回り（6 段の番）の台詞と、「救え」を出している将、知らせを取り出した将（取り出した罠は toridashi に残す）
		local toridashi: { Kyuchi.Wana } = {}
		local function mimawaru(now: number, mieta: boolean): ({ string }, { string }, { string })
			local dekigoto = Kyuchi.susumeru(state, {
				now = now,
				dt = 0.5,
				dan = "Ninomaru",
				sho = shoList,
				chushin = {},
				fukuhei = if mieta then fukuhei else {},
			})
			local sukue, shirase = {}, {}
			for _, wana in Kyuchi.sukueListOf(state, now) do
				table.insert(sukue, wana.sho :: string)
			end
			toridashi = Kyuchi.shiraseToru(state, now, deta)
			for _, wana in toridashi do
				table.insert(shirase, wana.sho :: string)
			end
			return serifuOf(dekigoto), sukue, shirase
		end
		-- 囲みは今までどおり 3 人とも予兆の YochoByo 秒後。「救え」はまだ誰も出ない
		expect({ mimawaru(100 + Config.Kyuchi.YochoByo, false) } :: { any }).toEqual({ {}, {}, {} } :: { any })
		expect(Kyuchi.kakomiListOf(state)).toEqual(oen)
		expect({ mimawaru(100 + ma - 0.5, true) } :: { any }).toEqual({ {}, {}, {} } :: { any })
		-- SukueMaByo 秒後: アトザが言い、「カルマを救え！」
		expect({ mimawaru(100 + ma, true) } :: { any }).toEqual({
			{ `OenOte:Atoza:KyuchiFukakuItoAtoza:{byo}` },
			{ "Karma" },
			{},
		} :: { any })
		-- × 2 秒後: アウンが言い、「カルマ・アトザを救え！」
		expect({ mimawaru(100 + ma * 2, true) } :: { any }).toEqual({
			{ `OenHigashi:Aun:KyuchiFukakuItoAun:{byo}` },
			{ "Karma", "Atoza" },
			{},
		} :: { any })
		-- × 3 秒後: 「カルマら3人を救え！」と、3 人の知らせを 1 本（糸の罠は糸脈の弱体）。台詞はもう出ない
		expect({ mimawaru(100 + ma * 3, true) } :: { any }).toEqual({
			{},
			{ "Karma", "Atoza", "Aun" },
			{ "Karma", "Atoza", "Aun" },
		} :: { any })
		expect(Kyuchi.shiraseMatomeOf(toridashi)).toEqual({
			{ jakutai = "Shimyaku", sho = { "Karma", "Atoza", "Aun" } },
		})
		expect({ mimawaru(100 + ma * 4, true) } :: { any }).toEqual({ {}, { "Karma", "Atoza", "Aun" }, {} } :: { any })
		expect(Kyuchi.mokuhyoTextOf({ "カルマ" })).toBe("カルマを救え！")
		expect(Kyuchi.mokuhyoTextOf({ "カルマ", "アトザ" })).toBe("カルマ・アトザを救え！")
		expect(Kyuchi.mokuhyoTextOf({ "カルマ", "アトザ", "アウン" })).toBe("カルマら3人を救え！")
	end
)

test(
	"表の誤り（不覚の台詞の書き漏れ。#365）を弾く。窮地の行を持つステージは、行の kouho の将 × 行の見た目の種類の台詞が全部そろう",
	function()
		local moto = Dankai.kyuchiOf("Iga3")[1]
		-- 行の見た目の種類を変えると、その見た目の台詞が無い
		local row = table.clone(moto)
		row.mitame = "Kitsunebi"
		expect(kensa("Iga3", { row })).toEqual({
			"窮地 OtoFukuhei の相手 KariRei の不覚の台詞（見た目 Kitsunebi）が無い",
		})
		-- 相手に将を足すと、その将の台詞が無い（糸の台詞は持っていても、伏兵の台詞は無い）
		row = table.clone(moto)
		row.aite = { kimekata = "Saisho", kouho = { "KariRei", "KariYui" } }
		expect(kensa("Iga3", { row })).toEqual({
			"窮地 OtoFukuhei の相手 KariYui の不覚の台詞（見た目 Fukuhei）が無い",
		})
		-- 表の台詞の ID が台詞の表に無い
		local saved = Kyuchi.FUKAKU.Fukuhei.KariRei
		Kyuchi.FUKAKU.Fukuhei.KariRei = { hyojo = "Odoroki", id = "NaiSerifu" }
		local mondai = kensa("Iga3", { moto })
		Kyuchi.FUKAKU.Fukuhei.KariRei = saved
		expect(mondai).toEqual({
			"窮地 OtoFukuhei の相手 KariRei の不覚の台詞 NaiSerifu が台詞の表に無い",
		})
		expect(kensa("Iga3", { moto })).toEqual({})
		-- 窮地の行を持つ定義（伊賀3 と、伊賀4 の罠 #407）は、kouho × mitame が全部そろい、文もある
		local stages: { string } = {}
		local kumi = 0
		local kumiOf: { [string]: number } = {}
		for stageId, teigi in Dankai.definitions do
			if teigi.kyuchi then
				table.insert(stages, stageId)
				expect({ stageId, kensa(stageId, teigi.kyuchi) } :: { any }).toEqual({ stageId, {} } :: { any })
				for _, wana in teigi.kyuchi do
					for _, aite in wana.aite.kouho or {} do
						kumi += 1
						kumiOf[stageId] = (kumiOf[stageId] or 0) + 1
						local fukaku = Kyuchi.fukakuOf(aite, wana.mitame)
						expect({ wana.id, aite, fukaku ~= nil and Serifu.textOf((fukaku :: any).id) ~= nil } :: { any }).toEqual(
							{ wana.id, aite, true } :: { any }
						)
					end
				end
			end
		end
		table.sort(stages)
		expect(stages).toEqual({ "Iga3", "Iga4" })
		-- 伊賀3 は 2 段の令・紫苑と、5 段の 3 + 1 + 3 人。伊賀4 は 2 段の餡音・咲耶と紫苑、3 段のアトザ・アウン・カルマ
		expect(kumiOf.Iga3).toBe(9)
		expect(kumiOf.Iga4).toBe(6)
		expect(kumi).toBe(9 + 6)
	end
)

test(
	"知らせのまとめ（#372）: 同じ呼び出しで予兆に入った組は、全員が出せるまで待って 1 本。片付いた行と伏兵を出せずに消えた行は待たない。別の見回りの将は別の組",
	function()
		local state = stateOf({
			fukakuTeigiOf("B", "KariRei", "Fukuhei"),
			fukakuTeigiOf("C", "KariShion", "Ito"),
			fukakuTeigiOf("D", "Aun", "Ito"),
		})
		local chushin = { B = { x = 0, z = 0 }, C = { x = 100, z = 0 }, D = { x = 200, z = 0 } }
		local rei, shion, aun = sho("KariRei", 0, 0), sho("KariShion", 100, 0), sho("Aun", 200, 0)
		local hei = { kashira = true, heisu = 40 }
		local deta = { B = true, C = true }
		-- 令と紫苑が同じ組。アウンは後の見回りで別の組
		Kyuchi.susumeru(state, nyuryoku({ now = 0, dan = "Ban", sho = { rei, shion }, chushin = chushin }), P)
		Kyuchi.susumeru(state, nyuryoku({ now = 1, dan = "Ban", sho = { rei, shion }, chushin = chushin }), P)
		expect(state.list[3].jotai).toBe("Machi")
		Kyuchi.susumeru(
			state,
			nyuryoku({
				now = 2,
				dan = "Ban",
				sho = { rei, shion, aun },
				chushin = chushin,
				fukuhei = { B = hei, C = hei },
			}),
			P
		)
		expect(state.list[3].jotai).toBe("Yocho")
		-- 2.5 秒: 令は出せるが紫苑（台詞の出だし 2.5）はまだ。組を待つ
		expect(#Kyuchi.shiraseToru(state, 2.5, deta, P)).toBe(0)
		-- 紫苑が救えた（片付いた）ら、令は待たずに 1 人で出る
		state.list[2].jotai = "Tasuketa"
		expect(Kyuchi.shiraseToru(state, 3, deta, P)).toEqual({ state.list[1] })
		-- アウン（別の組。囲んだが伏兵が見えない間は出さない。見えたら自分の台詞の SukueMaByo 秒後に 1 人で出る）
		Kyuchi.susumeru(
			state,
			nyuryoku({ now = 3, dan = "Ban", sho = { rei, shion, aun }, chushin = chushin, fukuhei = { B = hei } }),
			P
		)
		expect(state.list[3].jotai).toBe("Kakomi")
		expect(#Kyuchi.shiraseToru(state, 4.5, deta, P)).toBe(0)
		deta.D = true
		expect(Kyuchi.shiraseToru(state, 4.5, deta, P)).toEqual({ state.list[3] })
	end
)

test(
	"知らせの中身（#372）: 取り出した行を弱体（見た目の種類の欄 Jakutai）ごとに 1 本にまとめる。弱体の無い行は「囲まれた！」の 1 本。将は行の順",
	function()
		local pp = table.clone(P)
		pp.Mitame = {
			Fukuhei = { Araware = "Tsuchikemuri" },
			Ito = { Araware = "Kumoito", Jakutai = "Shimyaku" },
		}
		local state = stateOf({
			fukakuTeigiOf("A", "Karma", "Ito"),
			fukakuTeigiOf("B", "KariRei", "Fukuhei"),
			fukakuTeigiOf("C", "Atoza", "Ito"),
		})
		state.list[1].sho, state.list[2].sho, state.list[3].sho = "Karma", "KariRei", "Atoza"
		expect(Kyuchi.jakutaiOf(state.list[1].teigi, pp)).toBe("Shimyaku")
		expect(Kyuchi.jakutaiOf(state.list[2].teigi, pp)).toBe(nil)
		expect(Kyuchi.shiraseMatomeOf(state.list, pp)).toEqual({
			{ jakutai = "Shimyaku", sho = { "Karma", "Atoza" } },
			{ sho = { "KariRei" } },
		})
		expect(Kyuchi.shiraseMatomeOf({}, pp)).toEqual({})
		-- 定義表: 糸の見た目は糸脈、伏兵・狐火は弱体なし
		expect(Config.Kyuchi.Mitame.Ito.Jakutai).toBe("Shimyaku")
		expect(Config.Kyuchi.Mitame.Fukuhei.Jakutai).toBe(nil)
		expect(Config.Kyuchi.Mitame.Kitsunebi.Jakutai).toBe(nil)
	end
)

test(
	"表の誤り（#372）: 弱体の定義が無い見た目と、罠の主で解ける弱体なのに主の無い行を弾く。伊賀3 の糸の 3 行は主（おえん）を持つ",
	function()
		local list = Dankai.kyuchiOf("Iga3")
		local ito = 0
		for _, row in list do
			if row.mitame == "Ito" then
				ito += 1
				expect(row.nushi).toBe("TekiOen")
			end
		end
		expect(ito).toBe(3)
		local nashi = table.clone(list)
		local kawari: { Dankai.Kyuchi } = {}
		for _, row in nashi do
			local copy = table.clone(row)
			if copy.id == "OenNishi" then
				copy.nushi = nil
			end
			table.insert(kawari, copy)
		end
		expect(kensa("Iga3", kawari)).toEqual({
			"窮地 OenNishi の弱体 Shimyaku は罠の主で解けるが、行に罠の主 nushi が無い",
		})
	end
)
