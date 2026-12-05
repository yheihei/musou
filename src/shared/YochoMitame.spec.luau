--!strict
local Config = require("./Config")
local YochoMitame = require("./YochoMitame")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local DEF = Config.Kata.YochoMitame
local YAMI = Config.Kata.YamiMitame

local function chikai(a: number, b: number): boolean
	return math.abs(a - b) < 1e-9
end

local function keshikiNo(yocho: Config.KeshikiYocho?): Config.KeshikiDef
	local moto = Config.Keshiki.Iga1
	return {
		Hajime = moto.Hajime,
		Owari = moto.Owari,
		JikanSusumi = moto.JikanSusumi,
		KattaByo = moto.KattaByo,
		Kirikae = moto.Kirikae,
		Tadayoi = {},
		Yocho = yocho,
	}
end

test("闇の外（濃さ 0）では 1 倍で、何も変えない（#318）", function()
	local bai = YochoMitame.yamiOf(YAMI, 0, false)
	expect(bai).toEqual({ futosa = 1, akarusa = 1, fuchi = 0 })
	expect(YochoMitame.ichiKa(bai)).toBe(true)
	expect(YochoMitame.ichiKa(YochoMitame.ichi())).toBe(true)
	-- 負の濃さも 1 倍
	expect(YochoMitame.yamiOf(YAMI, -1, false)).toEqual({ futosa = 1, akarusa = 1, fuchi = 0 })
end)

test(
	"闇が濃いほど線は太く明るく、縁は濃くなり、いちばん濃い時に YamiMitame の Yocho の値",
	function()
		local mae = YochoMitame.yamiOf(YAMI, 0, false)
		for i = 1, 10 do
			local bai = YochoMitame.yamiOf(YAMI, i / 10, false)
			expect(bai.futosa > mae.futosa).toBe(true)
			expect(bai.akarusa > mae.akarusa).toBe(true)
			expect(bai.fuchi > mae.fuchi).toBe(true)
			expect(YochoMitame.ichiKa(bai)).toBe(false)
			mae = bai
		end
		expect(chikai(mae.futosa, YAMI.Yocho.Futosa)).toBe(true)
		expect(chikai(mae.akarusa, YAMI.Yocho.Akarusa)).toBe(true)
		expect(chikai(mae.fuchi, YAMI.Yocho.Fuchi)).toBe(true)
		-- 濃さは 1 で切る
		expect(YochoMitame.yamiOf(YAMI, 3, false)).toEqual(mae)
		-- 半分の濃さは、1 倍と欄の値の真ん中
		local naka = YochoMitame.yamiOf(YAMI, 0.5, false)
		expect(chikai(naka.futosa, (1 + YAMI.Yocho.Futosa) / 2)).toBe(true)
	end
)

test("動きを減らす設定の端末は、闇を弱めたのと同じだけ倍率も弱める", function()
	local futsu = YochoMitame.yamiOf(YAMI, 1, false)
	local herasu = YochoMitame.yamiOf(YAMI, 1, true)
	expect(chikai(herasu.futosa, 1 + (YAMI.Yocho.Futosa - 1) * YAMI.HerasuBai)).toBe(true)
	expect(herasu.futosa < futsu.futosa and herasu.futosa > 1).toBe(true)
	expect(herasu.fuchi < futsu.fuchi and herasu.fuchi > 0).toBe(true)
end)

test("闇の欄の値は、線を太く明るくする向きで、上限の中", function()
	expect(YAMI.Yocho.Futosa > 1 and YAMI.Yocho.Futosa <= DEF.Jogen.Futosa).toBe(true)
	expect(YAMI.Yocho.Akarusa > 1 and YAMI.Yocho.Akarusa <= DEF.Jogen.Akarusa).toBe(true)
	expect(YAMI.Yocho.Fuchi > 0 and YAMI.Yocho.Fuchi <= 1).toBe(true)
	expect(DEF.Jogen.Futosa > 1 and DEF.Jogen.Akarusa > 1).toBe(true)
	expect(DEF.Kizami >= 1).toBe(true)
	expect(DEF.Fuchi.Haba > 0).toBe(true)
	expect(DEF.Fuchi.Tomei >= 0 and DEF.Fuchi.Tomei < 1).toBe(true)
	expect(DEF.Fuchi.BoMaze >= 0 and DEF.Fuchi.BoMaze <= 1).toBe(true)
	-- 縁の色は闇の紫（青が強い）と重ならない黄白（赤と緑が青より強い）
	local iro = DEF.Fuchi.Iro
	expect(#iro).toBe(3)
	expect(iro[1] > iro[3] and iro[2] > iro[3]).toBe(true)
	expect(YAMI.Iro[3] > YAMI.Iro[1] and YAMI.Iro[3] > YAMI.Iro[2]).toBe(true)
end)

test(
	"景色の行が無い・行に欄が無い時は 1 倍（ロビー・伊賀1・伊賀2 は、どの進みでも今までどおり）",
	function()
		expect(YochoMitame.keshikiOf(nil, 1, 1)).toEqual({ futosa = 1, akarusa = 1, fuchi = 0 })
		expect(YochoMitame.keshikiOf(keshikiNo(nil), 1, 1)).toEqual({ futosa = 1, akarusa = 1, fuchi = 0 })
		for _, name in { "Lobby", "Iga1", "Iga2Shin" } do
			local row = Config.Keshiki[name]
			expect(row ~= nil).toBe(true)
			expect(row.Yocho).toBe(nil)
			for i = 0, 10 do
				expect(YochoMitame.ichiKa(YochoMitame.keshikiOf(row, i / 10, 1))).toBe(true)
			end
		end
	end
)

test(
	"景色の行に欄を書くなら、進みの範囲は 0〜1 で Kara <= Made、値は 1 倍以上で上限の中",
	function()
		for _, row in Config.Keshiki do
			local yocho = row.Yocho
			if yocho then
				expect(yocho.Kara >= 0 and yocho.Kara <= yocho.Made and yocho.Made <= 1).toBe(true)
				expect(yocho.Futosa >= 1 and yocho.Futosa <= DEF.Jogen.Futosa).toBe(true)
				expect(yocho.Akarusa >= 1 and yocho.Akarusa <= DEF.Jogen.Akarusa).toBe(true)
				expect(yocho.Fuchi >= 0 and yocho.Fuchi <= 1).toBe(true)
			end
		end
	end
)

test(
	"景色の行の欄は、進みが Kara までは 1 倍、Made で欄の値、その間はまっすぐ混ぜる",
	function()
		local row = keshikiNo({ Kara = 0.74, Made = 0.96, Futosa = 1.8, Akarusa = 1.4, Fuchi = 0.6 })
		expect(YochoMitame.ichiKa(YochoMitame.keshikiOf(row, 0, 1))).toBe(true)
		expect(YochoMitame.ichiKa(YochoMitame.keshikiOf(row, 0.74, 1))).toBe(true)
		local naka = YochoMitame.keshikiOf(row, 0.85, 1)
		expect(chikai(naka.futosa, 1.4)).toBe(true)
		expect(chikai(naka.akarusa, 1.2)).toBe(true)
		expect(chikai(naka.fuchi, 0.3)).toBe(true)
		local made = YochoMitame.keshikiOf(row, 0.96, 1)
		expect(chikai(made.futosa, 1.8) and chikai(made.akarusa, 1.4) and chikai(made.fuchi, 0.6)).toBe(true)
		-- 勝った後（進み 1）も欄の値のまま
		expect(YochoMitame.keshikiOf(row, 1, 1)).toEqual(made)
		-- 行の入れ替えの重み（区画に入る・出る間）も掛かる
		local hanbun = YochoMitame.keshikiOf(row, 1, 0.5)
		expect(chikai(hanbun.futosa, 1.4) and chikai(hanbun.fuchi, 0.3)).toBe(true)
		expect(YochoMitame.ichiKa(YochoMitame.keshikiOf(row, 1, 0))).toBe(true)
		-- Made が Kara 以下なら、Kara から先は欄の値
		local dan = keshikiNo({ Kara = 0.5, Made = 0.5, Futosa = 2, Akarusa = 1, Fuchi = 1 })
		expect(YochoMitame.ichiKa(YochoMitame.keshikiOf(dan, 0.49, 1))).toBe(true)
		expect(YochoMitame.keshikiOf(dan, 0.5, 1)).toEqual({ futosa = 2, akarusa = 1, fuchi = 1 })
		-- 1 より小さい値を書いても、線を細く暗くはしない
		local chiisai = keshikiNo({ Kara = 0, Made = 0, Futosa = 0.5, Akarusa = 0.2, Fuchi = -1 })
		expect(YochoMitame.ichiKa(YochoMitame.keshikiOf(chiisai, 1, 1))).toBe(true)
	end
)

test(
	"闇と景色の両方がある時は、欄ごとに大きいほうを使い（掛け合わせない）、上限で切る",
	function()
		local yami = { futosa = 2, akarusa = 1.2, fuchi = 0.4 }
		local keshiki = { futosa = 1.5, akarusa = 1.6, fuchi = 1 }
		expect(YochoMitame.awaseru(DEF, yami, keshiki)).toEqual({ futosa = 2, akarusa = 1.6, fuchi = 1 })
		expect(YochoMitame.awaseru(DEF, keshiki, yami)).toEqual({ futosa = 2, akarusa = 1.6, fuchi = 1 })
		-- 片方が 1 倍なら、もう片方のまま。両方 1 倍なら 1 倍
		expect(YochoMitame.awaseru(DEF, yami, YochoMitame.ichi())).toEqual(yami)
		expect(YochoMitame.ichiKa(YochoMitame.awaseru(DEF, YochoMitame.ichi(), YochoMitame.ichi()))).toBe(true)
		-- 上限
		local ookii = YochoMitame.awaseru(DEF, { futosa = 99, akarusa = 99, fuchi = 99 }, YochoMitame.ichi())
		expect(ookii).toEqual({ futosa = DEF.Jogen.Futosa, akarusa = DEF.Jogen.Akarusa, fuchi = 1 })
		-- いちばん濃い闇と、上限いっぱいの景色でも上限を越えない
		local ryoho = YochoMitame.awaseru(
			DEF,
			YochoMitame.yamiOf(YAMI, 1, false),
			{ futosa = DEF.Jogen.Futosa, akarusa = DEF.Jogen.Akarusa, fuchi = 1 }
		)
		expect(ryoho.futosa).toBe(DEF.Jogen.Futosa)
		expect(ryoho.akarusa).toBe(DEF.Jogen.Akarusa)
	end
)

test("試しの値は Vector3 の 3 つの数で、数でない値は読まない", function()
	expect(YochoMitame.tameshiOf(2, 1.5, 1)).toEqual({ futosa = 2, akarusa = 1.5, fuchi = 1 })
	expect(YochoMitame.tameshiOf(0.5, 0, 3)).toEqual({ futosa = 1, akarusa = 1, fuchi = 1 })
	expect(YochoMitame.tameshiOf(nil, 1, 1)).toBe(nil)
	expect(YochoMitame.tameshiOf("2", 1, 1)).toBe(nil)
	expect(YochoMitame.tameshiOf(0 / 0, 1, 1)).toBe(nil)
	-- 試しの値も上限で切る
	local bai = YochoMitame.awaseru(DEF, YochoMitame.ichi(), YochoMitame.tameshiOf(50, 50, 1) :: YochoMitame.Bai)
	expect(bai.futosa).toBe(DEF.Jogen.Futosa)
	expect(type(YochoMitame.TAMESHI_ATTRIBUTE)).toBe("string")
end)

test("倍率は刻みで丸め、闇が付く間に書き直す回数を刻みの数までに抑える", function()
	local kizami = math.floor(DEF.Kizami)
	local mae = YochoMitame.kizamu(DEF, YochoMitame.yamiOf(YAMI, 0, false))
	expect(YochoMitame.ichiKa(mae)).toBe(true)
	local kawatta = 0
	for i = 1, 600 do
		local bai = YochoMitame.kizamu(DEF, YochoMitame.yamiOf(YAMI, i / 600, false))
		if not YochoMitame.onajiKa(bai, mae) then
			kawatta += 1
			mae = bai
		end
	end
	-- 太さ・明るさ・縁の 3 つの欄がそれぞれ刻みの数まで
	local habaFutosa = (YAMI.Yocho.Futosa - 1) * kizami
	local habaAkarusa = (YAMI.Yocho.Akarusa - 1) * kizami
	local habaFuchi = YAMI.Yocho.Fuchi * kizami
	expect(kawatta > 0 and kawatta <= habaFutosa + habaAkarusa + habaFuchi + 3).toBe(true)
	-- いちばん濃い時は欄の値（刻みに乗る値）
	expect(chikai(mae.futosa, math.round(YAMI.Yocho.Futosa * kizami) / kizami)).toBe(true)
	expect(YochoMitame.kizamu(DEF, { futosa = 1.04, akarusa = 1.26, fuchi = 0.04 })).toEqual({
		futosa = 1,
		akarusa = math.round(1.26 * kizami) / kizami,
		fuchi = 0,
	})
end)

test(
	"足す縁は、太さの倍率で幅が広がり、縁の濃さで透明度が決まる。棒へ混ぜる色は縁の濃さに比例する",
	function()
		local haba0, toumei0 = YochoMitame.fuchiOf(DEF, YochoMitame.ichi())
		expect(haba0).toBe(DEF.Fuchi.Haba)
		expect(toumei0).toBe(1)
		local haba1, toumei1 = YochoMitame.fuchiOf(DEF, { futosa = 2, akarusa = 1, fuchi = 1 })
		expect(chikai(haba1, DEF.Fuchi.Haba * 2)).toBe(true)
		expect(chikai(toumei1, DEF.Fuchi.Tomei)).toBe(true)
		local _, toumeiNaka = YochoMitame.fuchiOf(DEF, { futosa = 1, akarusa = 1, fuchi = 0.5 })
		expect(toumeiNaka > toumei1 and toumeiNaka < 1).toBe(true)
		expect(YochoMitame.boMazeOf(DEF, YochoMitame.ichi())).toBe(0)
		expect(chikai(YochoMitame.boMazeOf(DEF, { futosa = 1, akarusa = 1, fuchi = 1 }), DEF.Fuchi.BoMaze)).toBe(true)
	end
)
