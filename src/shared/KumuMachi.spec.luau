--!strict
local Config = require("./Config")
local KumuMachi = require("./KumuMachi")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

type Oki = { name: string }

test("入れた順に 1 つずつ取り出す。空なら nil", function()
	local machi = KumuMachi.atarashii() :: KumuMachi.Machi<Oki>
	local a, b, c = { name = "Tosekiki" }, { name = "Shosha" }, { name = "Hiyadai" }
	KumuMachi.ireru(machi, a, "Mamoru", nil)
	KumuMachi.ireru(machi, b, "Mamoru", nil)
	KumuMachi.ireru(machi, c, "Mamoru", nil)
	expect(KumuMachi.kazu(machi)).toBe(3)
	local key, yotei = KumuMachi.dasu(machi)
	expect(key).toBe(a)
	expect(yotei).toEqual({ jotai = "Mamoru" })
	expect((KumuMachi.dasu(machi))).toBe(b)
	expect((KumuMachi.dasu(machi))).toBe(c)
	expect(KumuMachi.kazu(machi)).toBe(0)
	local nai, naiYotei = KumuMachi.dasu(machi)
	expect(nai).toBe(nil)
	expect(naiYotei).toBe(nil)
end)

test(
	"待っている置物をもう一度入れたら、順番はそのままで予定だけ新しくする",
	function()
		local machi = KumuMachi.atarashii() :: KumuMachi.Machi<Oki>
		local a, b = { name = "Yagura1" }, { name = "Yagura2" }
		KumuMachi.ireru(machi, a, "Tatsu", nil)
		KumuMachi.ireru(machi, b, "Tatsu", nil)
		KumuMachi.ireru(machi, a, "Kuzureta", 12.5)
		expect(KumuMachi.kazu(machi)).toBe(2)
		local key, yotei = KumuMachi.dasu(machi)
		expect(key).toBe(a)
		expect(yotei).toEqual({ jotai = "Kuzureta", ichidoAt = 12.5 })
	end
)

test(
	"同じ状態の描き直しは、待っている一度きりの動きを消さない。違う状態に替わったら消す",
	function()
		local machi = KumuMachi.atarashii() :: KumuMachi.Machi<Oki>
		local a = { name = "Tosekiki" }
		KumuMachi.ireru(machi, a, "Hataraita", 3)
		-- 場所や撃つ先の Attribute が届いて描き直す
		KumuMachi.ireru(machi, a, "Hataraita", nil)
		expect(KumuMachi.yoteiOf(machi, a)).toEqual({ jotai = "Hataraita", ichidoAt = 3 })
		-- 組む前に次の状態へ変わった（働いた後に壊れた）
		KumuMachi.ireru(machi, a, "Owari", nil)
		expect(KumuMachi.yoteiOf(machi, a)).toEqual({ jotai = "Owari" })
		-- 状態の無い描き直し（形を消す）も予定として持つ
		KumuMachi.ireru(machi, a, nil, nil)
		expect(KumuMachi.yoteiOf(machi, a)).toEqual({})
		expect(KumuMachi.kazu(machi)).toBe(1)
	end
)

test(
	"組む前に消えた置物は外す（取り出さない）。無い置物を外しても何もしない",
	function()
		local machi = KumuMachi.atarashii() :: KumuMachi.Machi<Oki>
		local a, b, c = { name = "Tosekiki" }, { name = "Shosha" }, { name = "Hiyadai" }
		KumuMachi.ireru(machi, a, "Mamoru", nil)
		KumuMachi.ireru(machi, b, "Mamoru", nil)
		KumuMachi.ireru(machi, c, "Mamoru", nil)
		KumuMachi.nozoku(machi, b)
		KumuMachi.nozoku(machi, b)
		KumuMachi.nozoku(machi, { name = "Nai" })
		expect(KumuMachi.kazu(machi)).toBe(2)
		expect(KumuMachi.yoteiOf(machi, b)).toBe(nil)
		expect((KumuMachi.dasu(machi))).toBe(a)
		expect((KumuMachi.dasu(machi))).toBe(c)
		expect(KumuMachi.kazu(machi)).toBe(0)
	end
)

test(
	"1 フレームに OkimonoKumu（1）つずつ組むと、同じ時に出た 3 つは 3 フレームに分かれる",
	function()
		expect(Config.Omosa.OkimonoKumu).toBe(1)
		local machi = KumuMachi.atarashii() :: KumuMachi.Machi<Oki>
		for _, name in { "Tosekiki", "Shosha", "Hiyadai" } do
			KumuMachi.ireru(machi, { name = name }, "Mamoru", nil)
		end
		local frames: { string } = {}
		while KumuMachi.kazu(machi) > 0 do
			local kunda: { string } = {}
			for _ = 1, Config.Omosa.OkimonoKumu do
				local key = KumuMachi.dasu(machi)
				if key then
					table.insert(kunda, key.name)
				end
			end
			table.insert(frames, table.concat(kunda, ","))
		end
		expect(frames).toEqual({ "Tosekiki", "Shosha", "Hiyadai" })
	end
)
