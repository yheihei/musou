--!strict
local Config = require("./Config")
local Dankai = require("./Dankai")
local EngunMon = require("./EngunMon")
local Haichi = require("./Haichi")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- Config.luau の値を調整しても変わらないよう、判断のテストでは決まった値を使う
local PARAMS: EngunMon.Params = { Interval = 10, Heisu = 10, Jogen = 1.5, TsukuHeisu = 30 }
local MON: EngunMon.Mon = { mon = "NinoNishi", gun = "Tekigun", dan = "Ninomaru", saki = "Ninomaru" }

local function danIdsOf(stageId: string): { string }?
	local teigi = Dankai.get(stageId)
	if not teigi then
		return nil
	end
	local ids = {}
	for _, dan in teigi.dan do
		table.insert(ids, dan.id)
	end
	return ids
end

local function yosu(hajimatta: boolean, monGun: string?, sakiGun: string?, heisu: number?, moto: number?): EngunMon.Yosu
	return { hajimatta = hajimatta, monGun = monGun, sakiGun = sakiGun, heisu = heisu, moto = moto }
end

test(
	"Config の値（仮）: 門 1 つが 10 秒ごとに 10 人、送り先の守備は配置の兵数の 1.5 倍まで。行き来する将の門は着くたびに 30 人",
	function()
		expect(Config.EngunMon).toEqual({ Interval = 10, Heisu = 10, Jogen = 1.5, TsukuHeisu = 30 })
	end
)

test(
	"拠点の持ち主と補充の表: 門が敵軍のものなら出る / 味方軍が取ると止まる / 取り返されると戻る。段の番の前と、送り先が落ちた後は出ない",
	function()
		-- 5 段の番で、門も送り先も敵軍のもの → 出る
		expect(EngunMon.handanOf(MON, yosu(true, "Tekigun", "Tekigun", 80, 80), PARAMS)).toBe("Dasu")
		expect(EngunMon.ryoOf(MON, yosu(true, "Tekigun", "Tekigun", 80, 80), PARAMS)).toBe(10)
		-- 味方軍が門の拠点を取った（門を閉じた）→ 止まる
		expect(EngunMon.handanOf(MON, yosu(true, "Mikatagun", "Tekigun", 80, 80), PARAMS)).toBe("Tojita")
		expect(EngunMon.ryoOf(MON, yosu(true, "Mikatagun", "Tekigun", 80, 80), PARAMS)).toBe(0)
		-- 取り返された → 戻る
		expect(EngunMon.ryoOf(MON, yosu(true, "Tekigun", "Tekigun", 60, 80), PARAMS)).toBe(10)
		-- 段の番の前は出ない
		expect(EngunMon.handanOf(MON, yosu(false, "Tekigun", "Tekigun", 80, 80), PARAMS)).toBe("Mae")
		expect(EngunMon.ryoOf(MON, yosu(false, "Tekigun", "Tekigun", 80, 80), PARAMS)).toBe(0)
		-- 送り先が味方軍のもの・送り先の守備の部隊がいない → 出ない
		expect(EngunMon.handanOf(MON, yosu(true, "Tekigun", "Mikatagun", 80, 80), PARAMS)).toBe("SakiNashi")
		expect(EngunMon.handanOf(MON, yosu(true, "Tekigun", "Tekigun", nil, nil), PARAMS)).toBe("SakiNashi")
		expect(EngunMon.ryoOf(MON, yosu(true, "Tekigun", "Tekigun", nil, nil), PARAMS)).toBe(0)
		-- 拠点が無い（持ち主が引けない）→ 閉じた扱い
		expect(EngunMon.handanOf(MON, yosu(true, nil, "Tekigun", 80, 80), PARAMS)).toBe("Tojita")
	end
)

test(
	"送り先の守備は、配置の兵数 × 1.5（切り上げ）まで。上限までの残りより多くは足さない",
	function()
		expect(EngunMon.jogenOf(80, PARAMS)).toBe(120)
		expect(EngunMon.jogenOf(45, PARAMS)).toBe(68)
		expect(EngunMon.ryoOf(MON, yosu(true, "Tekigun", "Tekigun", 109, 80), PARAMS)).toBe(10)
		expect(EngunMon.ryoOf(MON, yosu(true, "Tekigun", "Tekigun", 114, 80), PARAMS)).toBe(6)
		expect(EngunMon.handanOf(MON, yosu(true, "Tekigun", "Tekigun", 120, 80), PARAMS)).toBe("Ippai")
		expect(EngunMon.ryoOf(MON, yosu(true, "Tekigun", "Tekigun", 120, 80), PARAMS)).toBe(0)
		expect(EngunMon.ryoOf(MON, yosu(true, "Tekigun", "Tekigun", 130, 80), PARAMS)).toBe(0)
	end
)

test(
	"段の番: 欄の段の番と、その後の段と、全部済んだ後は始まっている。前の段と、並びに無い段は始まっていない",
	function()
		local ids = { "Kaisen", "Kishu", "Kojo", "Sannomaru", "Ninomaru", "Honmaru" }
		expect(EngunMon.hajimattaKa(ids, "Kaisen", "Ninomaru")).toBe(false)
		expect(EngunMon.hajimattaKa(ids, "Sannomaru", "Ninomaru")).toBe(false)
		expect(EngunMon.hajimattaKa(ids, "Ninomaru", "Ninomaru")).toBe(true)
		expect(EngunMon.hajimattaKa(ids, "Honmaru", "Ninomaru")).toBe(true)
		expect(EngunMon.hajimattaKa(ids, nil, "Ninomaru")).toBe(true)
		expect(EngunMon.hajimattaKa(ids, "Ninomaru", "Nai")).toBe(false)
		expect(EngunMon.hajimattaKa({}, nil, "Ninomaru")).toBe(false)
	end
)

test(
	"援軍の門があるのは伊賀3 の二の丸西・二の丸東（敵軍。5 段の番から、二の丸の守備へ）と、伊賀4 の中の柵・鉄砲櫓（#406。イチヤの伝令。2 段の番から互いの守備へ、イチヤが生きている間）だけ。伊賀1・伊賀2 とほかの配置には無く、欄に誤りが無い",
	function()
		local ari = {}
		for stageId, haichi in Haichi.definitions do
			local list = EngunMon.listOf(haichi)
			if #list > 0 then
				table.insert(ari, stageId)
			end
			expect(EngunMon.check(haichi, danIdsOf(stageId))).toEqual({})
		end
		table.sort(ari)
		expect(ari).toEqual({ "Iga3", "Iga4" })
		expect(EngunMon.listOf(nil)).toEqual({})
		expect(EngunMon.listOf(Haichi.get("Iga3"))).toEqual({
			{ mon = "NinoNishi", gun = "Tekigun", dan = "Ninomaru", saki = "Ninomaru" },
			{ mon = "NinoHigashi", gun = "Tekigun", dan = "Ninomaru", saki = "Ninomaru" },
		})
		expect(EngunMon.listOf(Haichi.get("Iga4"))).toEqual({
			{ mon = "SakuNaka", gun = "Tekigun", dan = "Monomi", saki = "Yagura", jonin = "KariIchiya" },
			{ mon = "Yagura", gun = "Tekigun", dan = "Monomi", saki = "SakuNaka", jonin = "KariIchiya" },
		})
		-- 送り先の二の丸の守備の部隊は、配置の兵数 22.5 に伊賀3 の敵軍の倍率 2（#321）を掛けた 45（#388。上限 68）
		expect(Haichi.heisuOf("Iga3", "TekiNinomaru")).toBe(45)
		expect(EngunMon.jogenOf(45)).toBe(68)
		expect(EngunMon.jogenOf(80)).toBe(120)
	end
)

test(
	"欄の誤り: 無い段・無い送り先・軍の違う送り先・自分・つながっていない送り先",
	function()
		local haichi = table.clone(Haichi.get("Iga3") :: Haichi.Haichi)
		local function kaeru(ran: { dan: string, saki: string }): { string }
			haichi.kyoten = table.clone((Haichi.get("Iga3") :: Haichi.Haichi).kyoten)
			for index, kyoten in haichi.kyoten do
				if kyoten.id == "NinoNishi" then
					local utsushi = table.clone(kyoten)
					utsushi.engunMon = ran
					haichi.kyoten[index] = utsushi
				end
			end
			return EngunMon.check(haichi, danIdsOf("Iga3"))
		end
		expect(#kaeru({ dan = "Nai", saki = "Ninomaru" })).toBe(1)
		expect(#kaeru({ dan = "Ninomaru", saki = "Nai" })).toBe(2)
		expect(#kaeru({ dan = "Ninomaru", saki = "RengoJin" })).toBe(2)
		expect(#kaeru({ dan = "Ninomaru", saki = "NinoNishi" })).toBe(2)
		expect(#kaeru({ dan = "Ninomaru", saki = "Honmaru" })).toBe(1)
		expect(kaeru({ dan = "Ninomaru", saki = "Ninomaru" })).toEqual({})
		-- 段階の目標の無いステージに書いた門は、段が無い
		expect(#EngunMon.check(haichi, nil)).toBe(2)
		-- 補充を運ぶ将（#406）は、配置の部隊の上忍で、門と同じ軍
		expect(kaeru({ dan = "Ninomaru", saki = "Ninomaru", jonin = "Nai" } :: any)).toEqual({
			"Iga3 の援軍の門 NinoNishi の将 Nai が配置の部隊の上忍に無い",
		})
		expect(kaeru({ dan = "Ninomaru", saki = "Ninomaru", jonin = "KariRei" } :: any)).toEqual({
			"Iga3 の援軍の門 NinoNishi の将 KariRei は門と軍が違う",
		})
	end
)

test(
	"補充を運ぶ将のある門（#406。伊賀4 のイチヤの伝令）: 将が戦場にいて倒れていない間だけ補充する。いない・倒れた間は Inai（段の番の前は Mae のまま）。将の欄の無い門は将を見ない",
	function()
		local mon: EngunMon.Mon =
			{ mon = "SakuNaka", gun = "Tekigun", dan = "Monomi", saki = "Yagura", jonin = "KariIchiya" }
		local function yosuJonin(iru: boolean?): EngunMon.Yosu
			local y = yosu(true, "Tekigun", "Tekigun", 80, 80)
			y.joninIru = iru
			return y
		end
		expect(EngunMon.handanOf(mon, yosuJonin(true), PARAMS)).toBe("Dasu")
		expect(EngunMon.ryoOf(mon, yosuJonin(true), PARAMS) > 0).toBe(true)
		expect(EngunMon.handanOf(mon, yosuJonin(false), PARAMS)).toBe("Inai")
		expect(EngunMon.handanOf(mon, yosuJonin(nil), PARAMS)).toBe("Inai")
		expect(EngunMon.ryoOf(mon, yosuJonin(false), PARAMS)).toBe(0)
		local mae = yosuJonin(false)
		mae.hajimatta = false
		expect(EngunMon.handanOf(mon, mae, PARAMS)).toBe("Mae")
		-- 将がいても、門を取られれば止まる
		local tojita = yosuJonin(true)
		tojita.monGun = "Mikatagun"
		expect(EngunMon.handanOf(mon, tojita, PARAMS)).toBe("Tojita")
		-- 将の欄の無い門は、joninIru を見ない
		expect(EngunMon.handanOf(MON, yosuJonin(false), PARAMS)).toBe("Dasu")
	end
)

test(
	"将が着いた時に足す門（#452。イチヤの伝令）: 行き来する将の門だけが着いた時の門。着いた拠点が門の拠点の門を 1 回、TsukuHeisu 人（上限までの残りまで）",
	function()
		local list = EngunMon.listOf(Haichi.get("Iga4"))
		local ikikiJonin = { KariIchiya = true }
		for _, mon in list do
			expect(EngunMon.tsukuKa(mon, ikikiJonin)).toBe(true)
		end
		-- 将の欄の無い門（伊賀3）と、行き来しない将の門は、今までどおり Interval ごと
		expect(EngunMon.tsukuKa(MON, ikikiJonin)).toBe(false)
		expect(EngunMon.tsukuKa(list[1], {})).toBe(false)
		-- 中の柵に着いたら中の柵の門（送り先は鉄砲櫓）、鉄砲櫓に着いたら鉄砲櫓の門（送り先は中の柵）。ほかの将・拠点は無い
		local saku = EngunMon.tsukuMonOf(list, "SakuNaka", "KariIchiya")
		expect(#saku).toBe(1)
		expect(saku[1].saki).toBe("Yagura")
		local yagura = EngunMon.tsukuMonOf(list, "Yagura", "KariIchiya")
		expect(#yagura).toBe(1)
		expect(yagura[1].saki).toBe("SakuNaka")
		expect(EngunMon.tsukuMonOf(list, "SakuNishi", "KariIchiya")).toEqual({})
		expect(EngunMon.tsukuMonOf(list, "Yagura", "KariRei")).toEqual({})
		-- 着いた時の量は TsukuHeisu。上限までの残りより多くは足さない。将が倒れていれば 0
		local function yosuJonin(iru: boolean, heisu: number): EngunMon.Yosu
			local y = yosu(true, "Tekigun", "Tekigun", heisu, 80)
			y.joninIru = iru
			return y
		end
		expect(EngunMon.ryoOf(saku[1], yosuJonin(true, 80), PARAMS, true)).toBe(30)
		expect(EngunMon.ryoOf(saku[1], yosuJonin(true, 80), PARAMS)).toBe(10)
		expect(EngunMon.ryoOf(saku[1], yosuJonin(true, 110), PARAMS, true)).toBe(10)
		expect(EngunMon.ryoOf(saku[1], yosuJonin(false, 80), PARAMS, true)).toBe(0)
	end
)
