--!strict
local ActionState = require("./ActionState")
local Config = require("./Config")
local Fumikomi = require("./Fumikomi")
local Kata = require("./Kata")
local KataHayasa = require("./KataHayasa")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- 比べる時の許す差（秒・スタッド）。値の表は持たず、同じ実行の中で、組を付けない時の値と比べる
local SA = 1e-9

-- 型の例（Config の値に寄らない）。通常の型と、同じ秒の大技（チャージ）と、続けて当たる大技（無双乱舞）
local function kataOf(ogata: string?, hits: { Config.HitDef }): Config.KataDef
	return {
		Tosoku = true,
		Maai = 8,
		Weight = 1,
		YobiDosa = 0.6,
		Active = 0.9,
		Recovery = 1.2,
		Fumikomi = 2,
		Tsuibi = 20,
		Charge = if ogata == "Charge" then true else nil,
		MusouHatsudo = if ogata == "Musou" then true else nil,
		Hits = hits,
	}
end
local HITOTSU: { Config.HitDef } = {
	{ Shape = { Kind = "Box", Range = 8, Width = 6 }, Power = 1, Reaction = "Flinch", Knockback = 5 },
}
local RENZOKU: { Config.HitDef } = {
	{
		Shape = { Kind = "Sector", Radius = 12, Angle = 360, Height = 10 },
		Delay = 0.15,
		Repeat = 3,
		Interval = 0.3,
		Power = 1,
		Reaction = "Flinch",
		Knockback = 5,
	},
}

test(
	"写しは、等倍の間はそのまま、その後は速さの分だけ表の時間が速く進む。実時間へ戻す関数と逆になり、写しが無ければそのまま",
	function()
		expect(KataHayasa.motoOf(nil, 0.7)).toBe(0.7)
		expect(KataHayasa.jitsuOf(nil, 0.7)).toBe(0.7)
		-- 通常の型（等倍の間が無い）。全体が 2 倍
		local zentai: KataHayasa.Utsushi = { tobai = 0, hayasa = 2 }
		expect(KataHayasa.motoOf(zentai, 0)).toBe(0)
		expect(KataHayasa.motoOf(zentai, 0.25)).toBeNear(0.5, SA)
		expect(KataHayasa.jitsuOf(zentai, 0.5)).toBeNear(0.25, SA)
		-- 大技（予備動作 1 秒が等倍）。1 秒までは同じで、その後だけ 2 倍
		local ogata: KataHayasa.Utsushi = { tobai = 1, hayasa = 2 }
		expect(KataHayasa.motoOf(ogata, 0.4)).toBe(0.4)
		expect(KataHayasa.motoOf(ogata, 1)).toBe(1)
		expect(KataHayasa.motoOf(ogata, 1.5)).toBeNear(2, SA)
		expect(KataHayasa.jitsuOf(ogata, 0.4)).toBe(0.4)
		expect(KataHayasa.jitsuOf(ogata, 2)).toBeNear(1.5, SA)
		-- 行って戻ると元の秒（折れ目の前後どちらでも）
		for _, utsushi in { zentai, ogata, { tobai = 0.6, hayasa = 1.2 } } do
			for step = 0, 40 do
				local t = step * 0.1
				expect(KataHayasa.jitsuOf(utsushi, KataHayasa.motoOf(utsushi, t))).toBeNear(t, SA)
				expect(KataHayasa.motoOf(utsushi, KataHayasa.jitsuOf(utsushi, t))).toBeNear(t, SA)
			end
		end
		-- 区間の速さの比（向き直りの速さに掛ける）。等倍の間は 1、その後は速さ、またぐ区間はその間
		expect(KataHayasa.hiOf(nil, 0, 1)).toBe(1)
		expect(KataHayasa.hiOf(zentai, 0, 0.5)).toBeNear(2, SA)
		expect(KataHayasa.hiOf(ogata, 0, 0.8)).toBeNear(1, SA)
		expect(KataHayasa.hiOf(ogata, 1, 2)).toBeNear(2, SA)
		expect(KataHayasa.hiOf(ogata, 0, 2)).toBeNear(2 / 1.5, SA)
		expect(KataHayasa.hiOf(ogata, 0.5, 0.5)).toBe(1)
	end
)

test(
	"写しを作るのは速さが 1 でない時だけ。大技（無双乱舞とチャージ）は予備動作の間が等倍で、通常の型は等倍の間が無い",
	function()
		expect(KataHayasa.utsushiOf(false, 0.6, nil)).toBe(nil)
		expect(KataHayasa.utsushiOf(true, 0.6, 1)).toBe(nil)
		expect(KataHayasa.utsushiOf(true, 0.6, 0)).toBe(nil)
		expect(KataHayasa.utsushiOf(false, 0.6, 1.2)).toEqual({ tobai = 0, hayasa = 1.2 })
		expect(KataHayasa.utsushiOf(true, 0.6, 1.2)).toEqual({ tobai = 0.6, hayasa = 1.2 })
		-- 大技かどうかは型の欄で見分ける（人物では分けない）
		expect(KataHayasa.ogataKa(kataOf(nil, HITOTSU))).toBe(false)
		expect(KataHayasa.ogataKa(kataOf("Charge", HITOTSU))).toBe(true)
		expect(KataHayasa.ogataKa(kataOf("Musou", RENZOKU))).toBe(true)
		-- Kata の口も同じ写しを返す。攻撃の速さで割る型は、割った後の予備動作が等倍の間
		expect(Kata.utsushiOf(kataOf(nil, HITOTSU), 1, 1.5)).toEqual({ tobai = 0, hayasa = 1.5 })
		expect(Kata.utsushiOf(kataOf("Charge", HITOTSU), 3, 1.5)).toEqual({ tobai = 0.6, hayasa = 1.5 })
		local waru = kataOf("Charge", HITOTSU)
		waru.Tosoku = nil
		expect((Kata.utsushiOf(waru, 3, 1.5) :: KataHayasa.Utsushi).tobai).toBeNear(0.2, SA)
		expect(Kata.utsushiOf(waru, 3, nil)).toBe(nil)
		expect(Kata.utsushiOf(waru, 3, 1)).toBe(nil)
	end
)

test(
	"型の速さを渡すと、割らない型（Tosoku）も速くなる。通常の型は全体が、大技は予備動作の後だけが速さで割った秒になる",
	function()
		local hayasa = 1.5
		-- 通常の型
		local futsu = kataOf(nil, RENZOKU)
		local moto = Kata.timelineOf(futsu, 3)
		local hayai = Kata.timelineOf(futsu, 3, hayasa)
		-- 攻撃の速さでは割れない（今までどおり）
		expect(moto.Startup).toBe(futsu.YobiDosa)
		expect(hayai.Startup).toBeNear(moto.Startup / hayasa, SA)
		expect(hayai.Active).toBeNear(moto.Active / hayasa, SA)
		expect(hayai.Recovery).toBeNear(moto.Recovery / hayasa, SA)
		expect(hayai.CancelFrom).toBeNear(moto.CancelFrom / hayasa, SA)
		expect(ActionState.duration(hayai)).toBeNear(ActionState.duration(moto) / hayasa, SA)
		local motoHits, hayaiHits = ActionState.hits(moto), ActionState.hits(hayai)
		expect(#hayaiHits).toBe(3)
		for index, hit in hayaiHits do
			expect(hit.at).toBeNear(motoHits[index].at / hayasa, SA)
		end
		-- 大技。予備動作は同じで、判定の時刻は予備動作の後の分だけが縮む
		for _, shurui in { "Charge", "Musou" } do
			local ogata = kataOf(shurui, RENZOKU)
			local m = Kata.timelineOf(ogata, 3)
			local h = Kata.timelineOf(ogata, 3, hayasa)
			expect(h.Startup).toBe(m.Startup)
			expect(h.Active).toBeNear(m.Active / hayasa, SA)
			expect(h.Recovery).toBeNear(m.Recovery / hayasa, SA)
			expect(h.CancelFrom).toBeNear(m.Startup + (m.Active + m.Recovery) / hayasa, SA)
			local mh, hh = ActionState.hits(m), ActionState.hits(h)
			for index, hit in hh do
				expect(hit.at).toBeNear(m.Startup + (mh[index].at - m.Startup) / hayasa, SA)
			end
		end
		-- 攻撃の速さで割る型は、割った後に型の速さを掛ける
		local waru = kataOf(nil, HITOTSU)
		waru.Tosoku = nil
		expect(Kata.timelineOf(waru, 3, hayasa).Startup).toBeNear(futsu.YobiDosa / 3 / hayasa, SA)
		-- 速さが 1・無い時は、今までの呼び方と同じタイムライン。型の表は書き換えない
		expect(Kata.timelineOf(futsu, 3, 1)).toEqual(moto)
		expect(Kata.timelineOf(futsu, 3, nil)).toEqual(moto)
		expect(futsu.YobiDosa).toBe(0.6)
		expect(RENZOKU[1].Delay).toBe(0.15)
		expect(RENZOKU[1].Interval).toBe(0.3)
		-- 判定の形・威力・反応は同じ表（速さで変えない）
		local hit = (hayai.Hits :: { Config.HitDef })[1]
		expect(hit.Shape).toBe(RENZOKU[1].Shape)
		expect(hit.Repeat).toBe(3)
		expect(hit.Power).toBe(1)
		expect(hit.Reaction).toBe("Flinch")
		expect(hit.Delay :: number).toBeNear(0.15 / hayasa, SA)
		expect(hit.Interval :: number).toBeNear(0.3 / hayasa, SA)
	end
)

test(
	"踏み込みは、秒が縮んでも進む距離が同じで、区間は表の時間の同じ所に重なる。向き直りは縮んだ分だけ速くなる",
	function()
		local params = Config.Kata
		local hayasa = 1.5
		for _, shurui in { "Futsu", "Charge", "Musou" } do
			local def = kataOf(if shurui == "Futsu" then nil else shurui, RENZOKU)
			local utsushi = Kata.utsushiOf(def, 1, hayasa)
			local moto = Kata.timelineOf(def, 1)
			local hayai = Kata.timelineOf(def, 1, hayasa)
			local motoPlan, motoLock, motoBai = Kata.fumikomiOf(def, moto, params)
			local plan, lockAt, bai = Kata.fumikomiOf(def, hayai, params, utsushi)
			expect(motoBai).toBe(1)
			expect(#plan).toBe(#motoPlan)
			expect(#plan).toBe(3)
			expect(Fumikomi.total(plan)).toBe(Fumikomi.total(motoPlan))
			for index, kukan in plan do
				expect(kukan.distance).toBe(motoPlan[index].distance)
				expect(kukan.start).toBeNear(KataHayasa.jitsuOf(utsushi, motoPlan[index].start), SA)
				expect(kukan.finish).toBeNear(KataHayasa.jitsuOf(utsushi, motoPlan[index].finish), SA)
			end
			-- 判定の時刻ごとの、踏み込んだ距離は同じ（判定は同じ位置から出る）
			local motoHits, hits = ActionState.hits(moto), ActionState.hits(hayai)
			for index, hit in hits do
				expect(Fumikomi.offsetAt(plan, hit.at)).toBeNear(Fumikomi.offsetAt(motoPlan, motoHits[index].at), SA)
			end
			-- 狙いを固定する時刻も写し、固定までに向き直れる角度（速さ × 秒）は同じ
			expect(lockAt).toBeNear(KataHayasa.jitsuOf(utsushi, motoLock), SA)
			expect(motoLock > 0).toBe(true)
			expect(lockAt * bai).toBeNear(motoLock, SA)
			if shurui == "Futsu" then
				expect(bai).toBeNear(hayasa, SA)
			else
				-- 大技は予備動作の間に狙いを固定するので、向き直りは今の速さのまま
				expect(motoLock <= moto.Startup).toBe(true)
				expect(bai).toBeNear(1, SA)
				expect(lockAt).toBeNear(motoLock, SA)
			end
		end
	end
)

test(
	"個体の Attribute に写しを書いて読むと同じ写しになる。等倍の型では消す（前の型の写しを残さない）",
	function()
		local atai: { [string]: any } = {}
		local model = {
			SetAttribute = function(_self: any, name: string, value: any)
				atai[name] = value
			end,
			GetAttribute = function(_self: any, name: string): any
				return atai[name]
			end,
		}
		expect(KataHayasa.yomu(model)).toBe(nil)
		expect(Kata.kotaiHayasaOf(model)).toBe(nil)
		-- 大技
		KataHayasa.kaku(model, { tobai = 2.2, hayasa = 1.2 })
		expect(atai).toEqual({ [KataHayasa.HAYASA] = 1.2, [KataHayasa.TOBAI] = 2.2 })
		expect(KataHayasa.yomu(model)).toEqual({ tobai = 2.2, hayasa = 1.2 })
		expect(Kata.kotaiHayasaOf(model)).toBe(1.2)
		-- 次の通常の型（等倍の間を残さない）
		KataHayasa.kaku(model, { tobai = 0, hayasa = 1.2 })
		expect(atai).toEqual({ [KataHayasa.HAYASA] = 1.2 })
		expect(KataHayasa.yomu(model)).toEqual({ tobai = 0, hayasa = 1.2 })
		-- 等倍の型
		KataHayasa.kaku(model, nil)
		expect(atai).toEqual({})
		expect(KataHayasa.yomu(model)).toBe(nil)
		-- 描く側は、個体の速さを Kata.timelineOf に渡せば、サーバーが使った写しと同じ秒になる
		local def = kataOf("Musou", RENZOKU)
		KataHayasa.kaku(model, Kata.utsushiOf(def, 1, 1.5))
		expect(Kata.timelineOf(def, 1, Kata.kotaiHayasaOf(model))).toEqual(Kata.timelineOf(def, 1, 1.5))
		expect(KataHayasa.yomu(model)).toEqual(Kata.utsushiOf(def, 1, 1.5))
	end
)

test(
	"骨の動き・型の見た目を描く側とサーバーは、同じ写しの口を通る（表の秒を直に読んで時刻を決めない）",
	function()
		local fs = require("@lune/fs")
		local function yomu(path: string): string
			return fs.readFile(path)
		end
		local function aru(text: string, sagasu: string): boolean
			return string.find(text, sagasu, 1, true) ~= nil
		end
		-- 骨の動きは、判定の秒を作るのと同じモジュールの写しで動きの秒を引く
		local ugoki = yomu("src/client/Controllers/UgokiController.luau")
		expect(aru(ugoki, "current.t = KataHayasa.motoOf(current.utsushi, serverNow - at)")).toBe(true)
		expect(aru(ugoki, "current.t = serverNow - at")).toBe(false)
		expect(aru(yomu("src/shared/Kata.luau"), "return KataHayasa.timelineOf(moto, KataHayasa.utsushiOf(")).toBe(true)
		-- 型の秒を個体の Attribute から引き直す描く側は、どれも個体の型の速さを渡す
		for _, name in { "KataEnshutsu", "Kusari", "Kyojin", "Omagatoki", "Yami" } do
			local text = yomu(`src/client/Controllers/{name}Controller.luau`)
			local yobu, watasu = 0, 0
			for _ in string.gmatch(text, "Kata%.timelineOf%(") do
				yobu += 1
			end
			for _ in string.gmatch(text, "Kata%.kotaiHayasaOf%(") do
				watasu += 1
			end
			expect({ name, yobu, watasu } :: { any }).toEqual({ name, 1, 1 } :: { any })
		end
		-- 型の見た目は、縮めた定義を描き手へ渡す
		expect(
			aru(yomu("src/client/Controllers/KataEnshutsuController.luau"), "def = KataEnshutsu.hayasaDe(def, hayasa)")
		).toBe(true)
		-- 人物ごとの描き手は、型の表の秒（YobiDosa・Active・Recovery・判定の Delay・Interval）を直に読まない
		-- （秒は bamen.timeline と bamen.def から読む。KataEgakuDogu.luau）
		local egakite = 0
		for _, name in fs.readDir("src/client/KataEgaku") do
			if not string.match(name, "%.luau$") then
				continue
			end
			egakite += 1
			local text = yomu(`src/client/KataEgaku/{name}`)
			for _, kagi in { "%.YobiDosa", "kata%.Active", "kata%.Recovery", "%.Delay", "%.Interval" } do
				expect({ name, kagi, string.find(text, kagi) } :: { any }).toEqual({ name, kagi, nil } :: { any })
			end
		end
		expect(egakite >= 5).toBe(true)
		-- サーバーは、将の個体の型を出す時に必ず写しを書く口（kataTimelineOf）を通る
		local kotai = yomu("src/server/Services/JoninKotaiService.luau")
		expect(aru(kotai, "local timeline, utsushi = JoninKotaiService.kataTimelineOf(kotai, jonin, entry)")).toBe(true)
		expect(aru(kotai, "local timeline = JoninKotaiService.kataTimelineOf(kotai, jonin, entry)")).toBe(true)
		expect(aru(kotai, "Kata.timelineOf(entry.def, jonin.stats.AttackSpeed)")).toBe(false)
		expect(
			aru(yomu("src/server/Services/TsuijuService.luau"), "Kata.timelineOf(entry.def, jonin.stats.AttackSpeed)")
		).toBe(false)
	end
)
