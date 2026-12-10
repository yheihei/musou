--!strict
local Config = require("./Config")
local Serifu = require("./Serifu")
local Tobidogu = require("./Tobidogu")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- 値を固定した行（Config.luau の値を調整してもテストが揺れないように）
local TEPPO: Tobidogu.Shurui = {
	Nerai = 1.2,
	Komenaoshi = 3.5,
	Midare = 20,
	Shatei = 80,
	Nagasa = 90,
	Haba = 5,
	Hon = 3,
	Hirogari = 12,
	Iryoku = 30,
	Reaction = "Flinch",
	GuardWaru = true,
	HeisuSongai = 2,
	Oto = "ZanbatoHit",
}

local function senOf(x1: number, z1: number, x2: number, z2: number, haba: number): Tobidogu.Sen
	return { x1 = x1, z1 = z1, x2 = x2, z2 = z2, haba = haba }
end

test(
	"鉄砲の行は、狙う 1.2 秒・込め直し 3.5 秒・乱れ 20 秒・ガードを割る、帯は同時に 8 本まで（親 #398 の決まり）",
	function()
		local teppo = Tobidogu.shuruiOf("Teppo")
		assert(teppo, "鉄砲の行が無い")
		expect(teppo.Nerai).toBe(1.2)
		expect(teppo.Komenaoshi).toBe(3.5)
		expect(teppo.Midare).toBe(20)
		expect(teppo.GuardWaru).toBe(true)
		expect(Config.Tobidogu.ObiMax).toBe(8)
		expect(Tobidogu.shuruiOf("Nai")).toBe(nil)
		-- 帯は射程より長く、射程の端の相手にも届く
		expect(teppo.Nagasa >= teppo.Shatei).toBe(true)
		-- 帯を出す距離は射程と帯の長さより遠い（帯を出さない隊の射線に、撃つまでの間に人が入らない）
		expect(Config.Tobidogu.ObiKyori > teppo.Nagasa + 60).toBe(true)
	end
)

test("周期は、狙う → 撃つ → 込め直す → 狙う、の順に進む", function()
	local tai = Tobidogu.newTai()
	local bai = Tobidogu.newBairitsu()
	local nerai, kome = Tobidogu.neraiByoOf(TEPPO, bai), Tobidogu.komenaoshiByoOf(TEPPO, bai)
	expect(nerai).toBe(1.2)
	expect(kome).toBe(3.5)
	-- 相手がいなければ待ったまま
	expect(Tobidogu.susumu(tai, 0, true, false, nerai, kome)).toBe(nil)
	expect(tai.jotai).toBe("Machi")
	expect(Tobidogu.susumu(tai, 10, true, true, nerai, kome)).toBe("Nerau")
	expect(tai.jotai).toBe("Nerai")
	expect(Tobidogu.susumu(tai, 11.1, true, true, nerai, kome)).toBe(nil)
	expect(Tobidogu.susumu(tai, 11.2, true, true, nerai, kome)).toBe("Utsu")
	expect(tai.jotai).toBe("Komenaoshi")
	-- 込め直しの間は狙わない（飛び込める間）
	expect(Tobidogu.susumu(tai, 12, true, true, nerai, kome)).toBe(nil)
	expect(Tobidogu.susumu(tai, 14.6, true, true, nerai, kome)).toBe(nil)
	expect(tai.jotai).toBe("Komenaoshi")
	expect(Tobidogu.susumu(tai, 14.7, true, true, nerai, kome)).toBe("Nerau")
	expect(tai.made).toBeNear(15.9, 1e-9)
end)

test(
	"込め直しが明けても、相手がいないか枠が無ければ待ち、取れた時に狙い始める",
	function()
		local tai = Tobidogu.newTai()
		expect(Tobidogu.susumu(tai, 0, true, true, 1.2, 3.5)).toBe("Nerau")
		expect(Tobidogu.susumu(tai, 1.2, true, true, 1.2, 3.5)).toBe("Utsu")
		expect(Tobidogu.susumu(tai, 5, true, false, 1.2, 3.5)).toBe(nil)
		expect(tai.jotai).toBe("Machi")
		expect(Tobidogu.susumu(tai, 9, true, true, 1.2, 3.5)).toBe("Nerau")
		expect(tai.made).toBeNear(10.2, 1e-9)
	end
)

test(
	"撃てない間（乱れ・雨）は狙い始めず、狙う間に撃てなくなったら撃たずにやめる",
	function()
		local tai = Tobidogu.newTai()
		expect(Tobidogu.susumu(tai, 0, false, true, 1.2, 3.5)).toBe(nil)
		expect(tai.jotai).toBe("Machi")
		expect(Tobidogu.susumu(tai, 1, true, true, 1.2, 3.5)).toBe("Nerau")
		expect(Tobidogu.susumu(tai, 1.5, false, true, 1.2, 3.5)).toBe("Yameru")
		expect(tai.jotai).toBe("Machi")
		-- 撃つ時刻を過ぎても、撃てないままなら撃たない
		expect(Tobidogu.susumu(tai, 3, false, true, 1.2, 3.5)).toBe(nil)
		-- 撃てるようになったら、狙い直す（1.2 秒の帯をもう一度出す）
		expect(Tobidogu.susumu(tai, 21, true, true, 1.2, 3.5)).toBe("Nerau")
		expect(Tobidogu.susumu(tai, 22.2, true, true, 1.2, 3.5)).toBe("Utsu")
		-- 込め直しの間に撃てなくなっても、込め直しは進む
		expect(Tobidogu.susumu(tai, 30, false, true, 1.2, 3.5)).toBe(nil)
		expect(tai.jotai).toBe("Machi")
	end
)

test(
	"倍率は込め直しの秒と狙う秒に掛かる（火薬蔵 3.5 → 6 秒、三段撃ち 1.5 秒、物見 1.2 → 1.6 秒）",
	function()
		local bai = Tobidogu.newBairitsu()
		expect(bai.komenaoshi).toBe(1)
		expect(bai.nerai).toBe(1)
		expect(bai.minimap).toBe(false)
		bai.komenaoshi = 6 / 3.5
		expect(Tobidogu.komenaoshiByoOf(TEPPO, bai)).toBeNear(6, 1e-9)
		bai.komenaoshi = 1.5 / 3.5
		expect(Tobidogu.komenaoshiByoOf(TEPPO, bai)).toBeNear(1.5, 1e-9)
		bai.nerai = 1.6 / 1.2
		expect(Tobidogu.neraiByoOf(TEPPO, bai)).toBeNear(1.6, 1e-9)
		bai.nerai = -1
		expect(Tobidogu.neraiByoOf(TEPPO, bai)).toBe(0)
	end
)

test("雨の間は撃てず、屋根の下の印がある隊だけは雨でも撃てる", function()
	expect(Tobidogu.uteru(false, false)).toBe(true)
	expect(Tobidogu.uteru(false, true)).toBe(true)
	expect(Tobidogu.uteru(true, false)).toBe(false)
	expect(Tobidogu.uteru(true, true)).toBe(true)
end)

test("帯の枠は、全部の隊を合わせて上限まで", function()
	expect(Tobidogu.wakuOf(0)).toBe(8)
	expect(Tobidogu.wakuOf(6)).toBe(2)
	expect(Tobidogu.wakuOf(8)).toBe(0)
	expect(Tobidogu.wakuOf(11)).toBe(0)
end)

test(
	"狙う相手は射程の内から、プレイヤー → 将 → 部隊の順、同じなら近い順に選ぶ",
	function()
		local koho: { Tobidogu.Koho } = {
			{ x = 0, z = 30, jun = 3 },
			{ x = 0, z = 70, jun = 1 },
			{ x = 50, z = 0, jun = 1 },
			{ x = 0, z = 20, jun = 2 },
			{ x = 0, z = 81, jun = 1 },
		}
		expect(Tobidogu.matoErabu(0, 0, koho, 80, 3)).toEqual({
			{ x = 50, z = 0 },
			{ x = 0, z = 70 },
			{ x = 0, z = 20 },
		})
		expect(#Tobidogu.matoErabu(0, 0, koho, 80, 9)).toBe(4)
		expect(#Tobidogu.matoErabu(0, 0, koho, 10, 3)).toBe(0)
		expect(#Tobidogu.matoErabu(0, 0, koho, 80, 0)).toBe(0)
	end
)

test("相手が 1 人なら、1 本はまっすぐ、残りは左右へ開いて並べる", function()
	local sen = Tobidogu.obiNarabe(0, 0, { { x = 0, z = -40 } }, TEPPO, 3)
	expect(#sen).toBe(3)
	expect(sen[1]).toEqual(senOf(0, 0, 0, -90, 5))
	local rad = math.rad(12)
	expect(sen[2].x2).toBeNear(90 * math.sin(rad), 1e-6)
	expect(sen[2].z2).toBeNear(-90 * math.cos(rad), 1e-6)
	expect(sen[3].x2).toBeNear(-90 * math.sin(rad), 1e-6)
	expect(sen[3].z2).toBeNear(-90 * math.cos(rad), 1e-6)
	-- 開いた帯の間は空く（40 スタッド先で、帯の中心どうしが幅より離れる）
	expect(40 * math.tan(rad) > TEPPO.Haba).toBe(true)
end)

test(
	"相手が何人かいれば 1 人に 1 本ずつ向け、帯の数は行の Hon と枠の小さいほうまで",
	function()
		local mato = { { x = 0, z = -40 }, { x = 40, z = 0 } }
		local sen = Tobidogu.obiNarabe(10, 10, mato, TEPPO, 3)
		expect(#sen).toBe(3)
		expect(sen[1].x1).toBe(10)
		expect(sen[1].z1).toBe(10)
		-- 2 本目は 2 人目へまっすぐ
		local dx, dz = 30, -10
		local nagasa = math.sqrt(dx * dx + dz * dz)
		expect(sen[2].x2).toBeNear(10 + dx / nagasa * 90, 1e-6)
		expect(sen[2].z2).toBeNear(10 + dz / nagasa * 90, 1e-6)
		expect(#Tobidogu.obiNarabe(0, 0, mato, TEPPO, 1)).toBe(1)
		expect(#Tobidogu.obiNarabe(0, 0, mato, TEPPO, 8)).toBe(3)
		expect(#Tobidogu.obiNarabe(0, 0, mato, TEPPO, 0)).toBe(0)
		expect(#Tobidogu.obiNarabe(0, 0, {}, TEPPO, 3)).toBe(0)
		-- 隊の位置に重なった相手にも帯を出す
		expect(Tobidogu.obiNarabe(0, 0, { { x = 0, z = 0 } }, TEPPO, 1)[1]).toEqual(senOf(0, 0, 0, -90, 5))
	end
)

test("帯の中にいれば当たり、横へ出るか帯の先・手前にいれば当たらない", function()
	local sen = senOf(0, 0, 0, -90, 5)
	expect(Tobidogu.obiNoNaka(sen, 0, -40, 0)).toBe(true)
	expect(Tobidogu.obiNoNaka(sen, 2.5, -40, 0)).toBe(true)
	expect(Tobidogu.obiNoNaka(sen, 2.6, -40, 0)).toBe(false)
	expect(Tobidogu.obiNoNaka(sen, -3, -89, 0)).toBe(false)
	expect(Tobidogu.obiNoNaka(sen, 0, -91, 0)).toBe(false)
	expect(Tobidogu.obiNoNaka(sen, 0, 1, 0)).toBe(false)
	-- 半径のある相手は、半径の分だけ幅を広げて測る
	expect(Tobidogu.obiNoNaka(sen, 4, -40, 2)).toBe(true)
	expect(Tobidogu.obiNoNaka(sen, 5, -40, 2)).toBe(false)
	-- 斜めの帯
	local naname = senOf(0, 0, 60, 60, 4)
	expect(Tobidogu.obiNoNaka(naname, 30, 30, 0)).toBe(true)
	expect(Tobidogu.obiNoNaka(naname, 30, 34, 0)).toBe(false)
	-- 長さの無い帯には誰もいない
	expect(Tobidogu.obiNoNaka(senOf(0, 0, 0, 0, 5), 0, 0, 1)).toBe(false)
end)

test("遮る物の箱は、帯の中心の線が最初に当たる所で帯を切る", function()
	-- 北へ 40 の所に、東西に幅 16・奥行き 3 の竹束
	local take: Tobidogu.Hako = { x = 0, z = -40, ux = 1, uz = 0, hx = 8, hz = 1.5 }
	expect(Tobidogu.hakoMade({ take }, 0, 0, 0, -1, 90)).toBeNear(38.5, 1e-9)
	-- 横を通る線は切らない
	expect(Tobidogu.hakoMade({ take }, 10, 0, 0, -1, 90)).toBe(90)
	-- 手前で終わる線は切らない
	expect(Tobidogu.hakoMade({ take }, 0, 0, 0, -1, 30)).toBe(30)
	-- 逆向きの線は切らない
	expect(Tobidogu.hakoMade({ take }, 0, 0, 0, 1, 90)).toBe(90)
	-- 2 つあれば手前で切る
	local temae: Tobidogu.Hako = { x = 0, z = -20, ux = 1, uz = 0, hx = 2, hz = 1 }
	expect(Tobidogu.hakoMade({ take, temae }, 0, 0, 0, -1, 90)).toBeNear(19, 1e-9)
	-- 箱の中から撃てば 0
	expect(Tobidogu.hakoMade({ take }, 0, -40, 0, -1, 90)).toBe(0)
	expect(Tobidogu.hakoMade({}, 0, 0, 0, -1, 90)).toBe(90)
end)

test("壁や岩で見通せなくなる手前で帯を切る", function()
	-- z が -30 より北は見通せない壁
	local function kabe(_ax: number, _az: number, _bx: number, bz: number): boolean
		return bz > -30
	end
	expect(Tobidogu.mitooshiMade(kabe, 0, 0, 0, -1, 90, 2)).toBe(28)
	expect(Tobidogu.mitooshiMade(kabe, 0, 0, 0, -1, 20, 2)).toBe(20)
	expect(Tobidogu.mitooshiMade(kabe, 0, 0, 1, 0, 90, 2)).toBe(90)
	expect(Tobidogu.mitooshiMade(kabe, 0, -40, 0, -1, 90, 2)).toBe(0)
	expect(Tobidogu.mitooshiMade(nil, 0, 0, 0, -1, 90, 2)).toBe(90)
	expect(Tobidogu.mitooshiMade(kabe, 0, 0, 0, -1, 0, 2)).toBe(0)
end)

test("隊と相手の間に遮る物の箱があれば当てない（陰に入る）", function()
	local take: Tobidogu.Hako = { x = 0, z = -40, ux = 1, uz = 0, hx = 8, hz = 1.5 }
	-- 竹束の向こう（陰）
	expect(Tobidogu.hakoSaegiru({ take }, 0, 0, 0, -45)).toBe(true)
	expect(Tobidogu.hakoSaegiru({ take }, 0, 0, 5, -45)).toBe(true)
	-- 竹束の手前
	expect(Tobidogu.hakoSaegiru({ take }, 0, 0, 0, -35)).toBe(false)
	-- 竹束の横へ出た
	expect(Tobidogu.hakoSaegiru({ take }, 0, 0, 12, -45)).toBe(false)
	-- 斜めに置いた箱（幅の向きが北東）
	local s = math.sqrt(0.5)
	local naname: Tobidogu.Hako = { x = 20, z = -20, ux = s, uz = -s, hx = 6, hz = 1 }
	expect(Tobidogu.hakoSaegiru({ naname }, 0, 0, 10, -10)).toBe(false)
	expect(Tobidogu.hakoSaegiru({ naname }, 0, 0, 30, -30)).toBe(true)
	expect(Tobidogu.hakoSaegiru({ naname }, 0, -40, 40, 0)).toBe(true)
	expect(Tobidogu.hakoSaegiru({ naname }, 0, -40, 14, -26)).toBe(false)
	-- 長さの無い線分は、箱の中の点だけ
	expect(Tobidogu.hakoSaegiru({ take }, 0, -40, 0, -40)).toBe(true)
	expect(Tobidogu.hakoSaegiru({ take }, 0, 0, 0, 0)).toBe(false)
end)

test("結の花吹雪は、輪なら全周、扇なら開きの内を通る射線を遮る", function()
	local wa: Tobidogu.En = { x = 0, z = -40, hankei = 20 }
	expect(Tobidogu.enSaegiru(wa, 0, 0, 0, -80)).toBe(true)
	expect(Tobidogu.enSaegiru(wa, 0, 0, 0, -25)).toBe(true)
	expect(Tobidogu.enSaegiru(wa, 0, 0, 0, -19)).toBe(false)
	expect(Tobidogu.enSaegiru(wa, 25, 0, 25, -80)).toBe(false)
	-- 北を向いた片側 45 度の扇。扇の内を通る線は遮り、背中の側を通る線は遮らない
	local ogi: Tobidogu.En = { x = 0, z = 0, hankei = 16, mukiX = 0, mukiZ = -1, hirogari = 45 }
	expect(Tobidogu.enSaegiru(ogi, -30, -10, 30, -10)).toBe(true)
	expect(Tobidogu.enSaegiru(ogi, -30, 10, 30, 10)).toBe(false)
	expect(Tobidogu.enSaegiru(ogi, -30, -20, 30, -20)).toBe(false)
	-- 扇の内に立つ相手へ、背中の側から中心を通って届く線は遮る
	expect(Tobidogu.enSaegiru(ogi, 0, 30, 0, -8)).toBe(true)
	-- 中心の真後ろの相手へは遮らない
	expect(Tobidogu.enSaegiru(ogi, 0, 30, 0, 8)).toBe(false)
end)

test(
	"帯 1 本が部隊の出ていない兵に与える損害は、行の数まで（出ていない兵より多くは減らさない）",
	function()
		expect(Tobidogu.heisuSongai(TEPPO, 30)).toBe(2)
		expect(Tobidogu.heisuSongai(TEPPO, 1)).toBe(1)
		expect(Tobidogu.heisuSongai(TEPPO, 0)).toBe(0)
		expect(Tobidogu.heisuSongai(TEPPO, -3)).toBe(0)
	end
)

test(
	"クライアントへ知らせる文字列は、書いた帯を読み戻せ、8 本で止まり、読めない組は飛ばす",
	function()
		local obi: { Tobidogu.Obi } = {}
		for index = 1, 10 do
			obi[index] = {
				x1 = index,
				y1 = 3.5,
				z1 = -index,
				x2 = index + 90,
				y2 = 4,
				z2 = -index - 0.5,
				haba = 5,
				utsuAt = 1765432100.25 + index,
			}
		end
		local text = Tobidogu.obiTextOf(7, obi)
		local yonda = Tobidogu.obiOf(text)
		expect(#yonda).toBe(8)
		expect(yonda[1]).toEqual(obi[1])
		expect(yonda[8]).toEqual(obi[8])
		-- 帯が無い時も番号だけは変わる（消した知らせ）
		expect(Tobidogu.obiTextOf(8, {})).toBe("8|")
		expect(#Tobidogu.obiOf("8|")).toBe(0)
		expect(Tobidogu.obiTextOf(7, obi) == Tobidogu.obiTextOf(8, obi)).toBe(false)
		-- 読めない値
		expect(#Tobidogu.obiOf(nil)).toBe(0)
		expect(#Tobidogu.obiOf(12)).toBe(0)
		expect(#Tobidogu.obiOf("abc")).toBe(0)
		expect(#Tobidogu.obiOf("1|1,2,3;0,0,0,90,0,0,5,10;x,0,0,90,0,0,5,10")).toBe(1)
	end
)

test(
	"銃の帯（#476。種類の行の Juko）は 9 つ目の値で知らせ、読み戻せる。銃でない帯の文字列は前と同じ 8 つの値。鉄砲と孫市の狙撃は銃、忍びいろはは銃でない",
	function()
		local obi: { Tobidogu.Obi } = {
			{ x1 = 1, y1 = 2, z1 = 3, x2 = 91, y2 = 2, z2 = 3, haba = 5, utsuAt = 100.5, juko = true },
			{ x1 = 1, y1 = 2, z1 = 3, x2 = 91, y2 = 2, z2 = 3, haba = 5, utsuAt = 100.5 },
		}
		local text = Tobidogu.obiTextOf(3, obi)
		expect(text).toBe("3|1.0,2.0,3.0,91.0,2.0,3.0,5.0,100.50,1;1.0,2.0,3.0,91.0,2.0,3.0,5.0,100.50")
		local yonda = Tobidogu.obiOf(text)
		expect(#yonda).toBe(2)
		expect(yonda[1].juko).toBe(true)
		expect(yonda[2].juko).toBe(nil)
		-- 9 つ目が 1 でない組は銃でない帯として読む。10 個の組は読めない
		expect(Tobidogu.obiOf("1|0,0,0,90,0,0,5,10,0")[1].juko).toBe(nil)
		expect(#Tobidogu.obiOf("1|0,0,0,90,0,0,5,10,1,1")).toBe(0)
		local params = Config.Tobidogu
		expect(params.Shurui.Teppo.Juko).toBe(true)
		local sogeki = params.Sogeki :: { [string]: Config.TobidoguSogeki }
		expect(sogeki.Ippatsu.Juko).toBe(true)
		expect(sogeki.Iroha.Juko).toBe(nil)
	end
)

test(
	"雨が降り出した時の一言は、雨で撃てなくなる隊の話せる将が言う。近くに出撃メンバーがいる隊が先で、いなければ言わない（#404）",
	function()
		local function koho(jonin: string?, over: { [string]: any }?): Tobidogu.AmeKoho
			local item: Tobidogu.AmeKoho =
				{ jonin = jonin, serifu = "TobidoguHinawa", yane = false, heisu = 30, hanaseru = true, chikai = false }
			for key, value in over or {} do
				(item :: any)[key] = value
			end
			return item
		end
		expect({ Tobidogu.ameWashaOf({}) }).toEqual({})
		expect({ Tobidogu.ameWashaOf({ koho("A") }) }).toEqual({ "A", "TobidoguHinawa" })
		-- 並びの先が言う。近くに出撃メンバーがいる隊があれば、その隊
		expect({ Tobidogu.ameWashaOf({ koho("A"), koho("B") }) }).toEqual({ "A", "TobidoguHinawa" })
		expect({ Tobidogu.ameWashaOf({ koho("A"), koho("B", { chikai = true }), koho("C", { chikai = true }) }) }).toEqual({
			"B",
			"TobidoguHinawa",
		})
		-- 将のいない隊・倒れた将・兵の残っていない隊・屋根の下の隊（雨でも撃てる）・台詞の無い種類は言わない
		expect({
			Tobidogu.ameWashaOf({
				koho(nil, { chikai = true }),
				koho("B", { hanaseru = false, chikai = true }),
				koho("C", { heisu = 0, chikai = true }),
				koho("D", { yane = true, chikai = true }),
				koho("E", { serifu = false, chikai = true }),
			}),
		}).toEqual({})
		expect({
			Tobidogu.ameWashaOf({ koho("D", { yane = true, chikai = true }), koho("F") }),
		}).toEqual({ "F", "TobidoguHinawa" })
		-- 鉄砲の行の台詞は Serifu.luau の表にある
		local teppo = Tobidogu.shuruiOf("Teppo")
		assert(teppo and teppo.AmeSerifu, "鉄砲の行に雨の台詞が無い")
		expect(Serifu.textOf(teppo.AmeSerifu) ~= nil).toBe(true)
	end
)

-- 値を固定した狙撃の行（#405）
local IPPATSU: Tobidogu.SogekiShurui = {
	Hajime = 6,
	Kankaku = 10,
	Kaisu = 3,
	Nerai = 3,
	Nagasa = 45,
	Haba = 6,
	Iryoku = 30,
	Reaction = "Flinch",
	GuardWaru = true,
	MatoWariai = 0.34,
	Oto = "ZanbatoHit",
}

test(
	"狙撃（#405）: n 発目は Hajime + (n − 1) × Kankaku 秒に狙い始め、Nerai 秒後に撃つ。帯は、狙う将から撃つ将の向きへ Nagasa 戻った所から、狙う将まで",
	function()
		expect({ Tobidogu.sogekiByoOf(IPPATSU, 1) }).toEqual({ 6, 9 })
		expect({ Tobidogu.sogekiByoOf(IPPATSU, 2) }).toEqual({ 16, 19 })
		expect({ Tobidogu.sogekiByoOf(IPPATSU, 3) }).toEqual({ 26, 29 })
		-- 撃つ将が真北に 1000 離れていても、帯は狙う将の北 45 から狙う将まで
		local sen = Tobidogu.sogekiSenOf(IPPATSU, 100, -1000, 100, 0) :: Tobidogu.Sen
		expect(sen).toEqual({ x1 = 100, z1 = -45, x2 = 100, z2 = 0, haba = 6 })
		-- 斜めでも、長さは Nagasa
		local naname = Tobidogu.sogekiSenOf(IPPATSU, -300, -400, 0, 0) :: Tobidogu.Sen
		expect(naname.x1).toBeNear(-27, 1e-9)
		expect(naname.z1).toBeNear(-36, 1e-9)
		expect({ naname.x2, naname.z2 }).toEqual({ 0, 0 })
		-- 2 人が Nagasa より近ければ、撃つ将の所から
		local chikai = Tobidogu.sogekiSenOf(IPPATSU, 0, -20, 0, 0) :: Tobidogu.Sen
		expect({ chikai.x1, chikai.z1, chikai.x2, chikai.z2 }).toEqual({ 0, -20, 0, 0 })
		-- 同じ所にいれば帯は無い
		expect(Tobidogu.sogekiSenOf(IPPATSU, 5, 5, 5, 5)).toBe(nil)
		-- Config の行は引ける。無い種類は nil
		expect(Tobidogu.sogekiShuruiOf("Ippatsu")).toBe((Config.Tobidogu.Sogeki :: any).Ippatsu)
		expect(Tobidogu.sogekiShuruiOf("Nai")).toBe(nil)
	end
)

test(
	"同じ将の狙撃の帯は同時に 1 本まで（#409）: 段の表の行が狙っている間と、型の狙う秒の内に行が次の発を狙い始める間は、狙撃の型が掛かる",
	function()
		-- 段の表の行は、番から 6・16・26 秒に狙い始める（sogekiHajimeruKa）
		expect(Tobidogu.sogekiHajimeruKa(IPPATSU, 5.9, 0)).toBe(false)
		expect(Tobidogu.sogekiHajimeruKa(IPPATSU, 6, 0)).toBe(true)
		expect(Tobidogu.sogekiHajimeruKa(IPPATSU, 15, 1)).toBe(false)
		expect(Tobidogu.sogekiHajimeruKa(IPPATSU, 16, 1)).toBe(true)
		expect(Tobidogu.sogekiHajimeruKa(IPPATSU, 40, 3)).toBe(false)
		-- 狙っている間は掛かる（番の外の、窓口で狙わせた発も）
		expect(Tobidogu.sogekiKakaruKa(IPPATSU, 7, 1, true, 3)).toBe(true)
		expect(Tobidogu.sogekiKakaruKa(IPPATSU, nil, 0, true, 3)).toBe(true)
		-- 番の外で狙っていなければ掛からない
		expect(Tobidogu.sogekiKakaruKa(IPPATSU, nil, 0, false, 3)).toBe(false)
		-- 3 秒の型は、次の発の 3 秒前を過ぎたら掛かる（3 秒ちょうどは型が撃ってから狙い始めるので掛からない）
		expect(Tobidogu.sogekiKakaruKa(IPPATSU, 3, 0, false, 3)).toBe(false)
		expect(Tobidogu.sogekiKakaruKa(IPPATSU, 3.1, 0, false, 3)).toBe(true)
		expect(Tobidogu.sogekiKakaruKa(IPPATSU, 9, 1, false, 3)).toBe(false)
		expect(Tobidogu.sogekiKakaruKa(IPPATSU, 13.1, 1, false, 3)).toBe(true)
		-- 狙い始める時を過ぎてまだ狙っていない発（この周期に狙い始める）も掛かる
		expect(Tobidogu.sogekiKakaruKa(IPPATSU, 6, 0, false, 0)).toBe(true)
		-- 全部の発を撃ち終えたら掛からない
		expect(Tobidogu.sogekiKakaruKa(IPPATSU, 29, 3, false, 3)).toBe(false)
	end
)

test(
	"射線に割って入る（#405）: 帯の中にいる人のうち、帯の元にいちばん近い 1 人が受ける。帯の横に外れた人・狙う将より奥の人・帯の元より手前の人は数えない。誰もいなければ狙う将が、体力の上限の割合を失う",
	function()
		-- 帯は北 (0, -45) から狙う将 (0, 0) へ。幅 6（中心から 3 まで）
		local sen = Tobidogu.sogekiSenOf(IPPATSU, 0, -1000, 0, 0) :: Tobidogu.Sen
		local function kabau(hito: { { number } }): number?
			local list: { Tobidogu.Ten } = {}
			for _, ten in hito do
				table.insert(list, { x = ten[1], z = ten[2] })
			end
			return Tobidogu.kabauOf(sen, list, 0)
		end
		expect(kabau({})).toBe(nil)
		-- 帯の真ん中に 1 人
		expect(kabau({ { 0, -20 } })).toBe(1)
		-- 幅の縁（3）までは中、少しでも外れたら外
		expect(kabau({ { 3, -20 } })).toBe(1)
		expect(kabau({ { 3.1, -20 } })).toBe(nil)
		-- 狙う将の真上（帯の先）は中。将より奥（南）と、帯の元より手前（北）は外
		expect(kabau({ { 0, 0 } })).toBe(1)
		expect(kabau({ { 0, 2 } })).toBe(nil)
		expect(kabau({ { 0, -46 } })).toBe(nil)
		-- 2 人が入っていれば、帯の元（撃つ側）に近い人が受ける。並びの順は関係ない
		expect(kabau({ { 0, -10 }, { 1, -30 } })).toBe(2)
		expect(kabau({ { 1, -30 }, { 0, -10 } })).toBe(1)
		expect(kabau({ { 9, -40 }, { 0, -10 }, { -2, -25 } })).toBe(3)
		-- 半径を足すと、その分だけ横に広く受ける
		expect(Tobidogu.kabauOf(sen, { { x = 4, z = -20 } }, 0)).toBe(nil)
		expect(Tobidogu.kabauOf(sen, { { x = 4, z = -20 } }, 1)).toBe(1)
		-- 誰も割って入らなかった時に狙う将が失う体力: 上限の 0.34。3 発とも通ると上限を超える（倒れる）。2 発なら残る
		expect(Tobidogu.sogekiDamageOf(IPPATSU, 1000)).toBe(340)
		expect(Tobidogu.sogekiDamageOf(IPPATSU, 1000) * 3 >= 1000).toBe(true)
		expect(Tobidogu.sogekiDamageOf(IPPATSU, 1000) * 2 < 1000).toBe(true)
		expect(Tobidogu.sogekiDamageOf(IPPATSU, -5)).toBe(0)
		-- 狙う将に当たるか: 狙い始めにいた所（帯の先）から、帯の幅の半分 + 半径（3 + 2）の内。少し奥や横へ動いても当たり、
		-- 帯の中へ寄っても当たる。それより離れていれば外れる
		expect(Tobidogu.sogekiAtaruKa(sen, 0, 0, 2)).toBe(true)
		expect(Tobidogu.sogekiAtaruKa(sen, 0, 4.9, 2)).toBe(true)
		expect(Tobidogu.sogekiAtaruKa(sen, 3, -4, 2)).toBe(true)
		expect(Tobidogu.sogekiAtaruKa(sen, 0, -30, 2)).toBe(true)
		expect(Tobidogu.sogekiAtaruKa(sen, 0, 5.1, 2)).toBe(false)
		expect(Tobidogu.sogekiAtaruKa(sen, 6, 1, 2)).toBe(false)
		-- 斜めの帯でも、帯の先の将には当たる（帯の長さの端の丸めで外れない）
		for _, ten in { { -300, -400 }, { 137, -1021 }, { -0.3, 977.7 } } do
			local naname = Tobidogu.sogekiSenOf(IPPATSU, ten[1], ten[2], 130.25, 519.5) :: Tobidogu.Sen
			expect(Tobidogu.sogekiAtaruKa(naname, 130.25, 519.5, 0)).toBe(true)
		end
	end
)

test(
	"斉射の音と煙だけを出す隊（段の効果 TobidoguKarauchi。#405）: 書いた部隊と、その軍団の作り直した部隊のうち、兵が残り、飛び道具の欄があり、天気で撃てる隊。欄のある部隊が無いステージでは空",
	function()
		local function koho(
			id: string,
			heisu: number,
			gundan: string?,
			setsu: boolean,
			yane: boolean?
		): Tobidogu.KarauchiKoho
			return { id = id, heisu = heisu, gundan = gundan, setsu = setsu, yane = yane == true }
		end
		local senjo = {
			koho("TekiTeppo1", 1000, "TekiTeppo1", true),
			koho("TekiTeppo2", 800, "TekiTeppo2", true),
			-- 全滅した隊は出さない
			koho("TekiTeppo3", 0, "TekiTeppo3", true),
			-- 書いていない鉄砲隊と、飛び道具の欄の無い部隊は出さない
			koho("TekiTeppo4", 1000, "TekiTeppo4", true),
			koho("TekiSakuNaka", 45, "TekiSakuNaka", false),
			-- 増援で作り直した部隊は、軍団の ID で引く（配置の欄を引き継ぐ）
			koho("Zoen12", 300, "TekiTeppo3", true),
			-- 屋根の下の隊
			koho("TekiTeppo6", 1000, "TekiTeppo6", true, true),
		}
		local saku = { "TekiTeppo1", "TekiTeppo2", "TekiTeppo3" }
		expect(Tobidogu.karauchiOf(saku, senjo, false)).toEqual({ "TekiTeppo1", "TekiTeppo2", "Zoen12" })
		-- 雨の間は、屋根の下の隊だけ
		expect(Tobidogu.karauchiOf(saku, senjo, true)).toEqual({})
		expect(Tobidogu.karauchiOf({ "TekiTeppo1", "TekiTeppo6" }, senjo, true)).toEqual({ "TekiTeppo6" })
		-- 同じ部隊を 2 度書いても 1 回。書いた順でなく戦場の並びの順
		expect(Tobidogu.karauchiOf({ "TekiTeppo2", "TekiTeppo1", "TekiTeppo2" }, senjo, false)).toEqual({
			"TekiTeppo1",
			"TekiTeppo2",
		})
		-- 飛び道具の欄の無い部隊を書いても出さない。軍団の帳簿に無い部隊（gundan が nil）は部隊 ID だけで引く
		expect(Tobidogu.karauchiOf({ "TekiSakuNaka", "Inai" }, senjo, false)).toEqual({})
		expect(Tobidogu.karauchiOf({ "Kari" }, { koho("Kari", 10, nil, true) }, false)).toEqual({ "Kari" })
		-- 書いていない・戦場に部隊がいない・飛び道具の欄のある部隊が 1 つも無いステージ（伊賀1〜3）では何も起きない
		expect(Tobidogu.karauchiOf({}, senjo, false)).toEqual({})
		expect(Tobidogu.karauchiOf(saku, {}, false)).toEqual({})
		expect(Tobidogu.karauchiOf(saku, { koho("TekiTeppo1", 100, "TekiTeppo1", false) }, false)).toEqual({})
	end
)

-- 狙撃の知らせ（#478）の Attribute の値は、連番・狙う将の軍・文のキーを書いて読み戻せる。形の違う値は nil
test("狙撃の知らせの値を書いて読める", function()
	local text = Tobidogu.sogekiShiraseTextOf(3, "Mikatagun", "Tobidogu.Sogeki.Ukero")
	expect(Tobidogu.sogekiShiraseOf(text)).toEqual({ gun = "Mikatagun", key = "Tobidogu.Sogeki.Ukero" })
	expect(Tobidogu.sogekiShiraseTextOf(4, "Mikatagun", "Tobidogu.Sogeki.Ukero") ~= text).toBe(true)
	expect(Tobidogu.sogekiShiraseOf(nil)).toBe(nil)
	expect(Tobidogu.sogekiShiraseOf("")).toBe(nil)
	expect(Tobidogu.sogekiShiraseOf("Mikatagun:Tobidogu.Sogeki.Ukero")).toBe(nil)
end)
