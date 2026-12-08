--!strict
-- ガードカウンターの演出の案（#56 の PM判断 2026-11-10）の検査
local Config = require("./Config")
local GuardCounterEnshutsu = require("./GuardCounterEnshutsu")
local GuardCounterJikan = require("./GuardCounterJikan")
local HitShape = require("./HitShape")
local Sounds = require("./Sounds")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local C4 = Config.GuardCounter.C4
local HIRAMEKI = Config.GuardCounter.Hirameki
-- 武器種で共通の判定の形。武器種ごとの形は GuardCounterJikan.hanteiOf（判定と同じ口。#428）
local HANTEI = Config.GuardCounter.Timeline.Hits[1].Shape
local BUKISHU = { "Shuriken", "Doku", "Katana", "Zanbato" }

test(
	"演出の案は Genko と C4 と Hirameki で、既定は Hirameki。案の名前でない値は既定になる",
	function()
		expect(GuardCounterEnshutsu.KIHON).toBe("Hirameki")
		expect(GuardCounterEnshutsu.ENSHUTSUS).toEqual({ "Genko", "C4", "Hirameki" })
		expect(GuardCounterEnshutsu.of(nil)).toBe("Hirameki")
		expect(GuardCounterEnshutsu.of("Genko")).toBe("Genko")
		expect(GuardCounterEnshutsu.of("C4")).toBe("C4")
		expect(GuardCounterEnshutsu.of("Hirameki")).toBe("Hirameki")
		expect(GuardCounterEnshutsu.of("Ichibyo")).toBe("Hirameki")
		expect(GuardCounterEnshutsu.of(1)).toBe("Hirameki")
		expect(GuardCounterEnshutsu.isEnshutsu("Genko")).toBe(true)
		expect(GuardCounterEnshutsu.isEnshutsu("Hirameki")).toBe(true)
		expect(GuardCounterEnshutsu.isEnshutsu("genko")).toBe(false)
		-- 閃きの案の動きと弧の形は C4 参考案と同じ。省くと現行
		expect(GuardCounterEnshutsu.ugokiOf("Hirameki")).toBe("C4")
		expect(GuardCounterEnshutsu.ugokiOf("C4")).toBe("C4")
		expect(GuardCounterEnshutsu.ugokiOf("Genko")).toBe("Genko")
		expect(GuardCounterEnshutsu.ugokiOf(nil)).toBe("Genko")
		for _, bukishu in BUKISHU do
			expect(GuardCounterEnshutsu.koDefsOf(bukishu, "Hirameki")).toBe(
				GuardCounterEnshutsu.koDefsOf(bukishu, "C4")
			)
		end
		-- 時間の案とは別の Attribute
		expect(GuardCounterEnshutsu.ATTRIBUTE ~= GuardCounterJikan.AN_ATTRIBUTE).toBe(true)
	end
)

test("扇に内接する円は、弧と両の辺に接し、原点の後ろへ出ない", function()
	for _, kakudo in { 60, 90, 140, 180, 360 } do
		local oku, en = GuardCounterEnshutsu.naisetsuOf(8, kakudo)
		local s = math.sin(math.rad(math.min(kakudo, 180) / 2))
		expect(oku + en).toBeNear(8)
		expect(en).toBeNear(oku * s)
		expect(oku > 0 and en > 0 and en <= oku).toBe(true)
	end
	local oku, en = GuardCounterEnshutsu.naisetsuOf(8, 140)
	expect(oku).toBeNear(4.124, 1e-3)
	expect(en).toBeNear(3.876, 1e-3)
	expect({ GuardCounterEnshutsu.naisetsuOf(0, 140) }).toEqual({ 0, 0 })
	expect({ GuardCounterEnshutsu.naisetsuOf(8, 0) }).toEqual({ 0, 0 })
end)

test(
	"C4 参考案の効果の円は、その武器種の反撃の判定の扇（前方 140 度・半径 8。刃は半径 12）の中に収まり、自分の体に重ならず、後ろと横の敵に掛からない",
	function()
		expect(HANTEI.Kind).toBe("Sector")
		expect(C4.Wariai > 0 and C4.Wariai <= 1).toBe(true)
		local origin: HitShape.Origin = { position = vector.create(0, 0, 0), look = vector.create(0, 0, -1) }
		local en = 0
		for _, bukishu in BUKISHU do
			local hantei = GuardCounterJikan.hanteiOf(bukishu)
			local oku: number
			oku, en = GuardCounterEnshutsu.kokaEnOf(hantei.Radius :: number, hantei.Angle :: number)
			local shape = HitShape.fromDef(hantei, Config.Hitbox.Height)
			-- 円の縁の点はどれも判定の扇の中（前は -z）
			for kaku = 0, 345, 15 do
				local x = math.sin(math.rad(kaku)) * en * 0.999
				local z = -oku + math.cos(math.rad(kaku)) * en * 0.999
				local naka = HitShape.query(shape, origin, { { ref = kaku, position = vector.create(x, 0, z) } })
				expect(#naka).toBe(1)
			end
			-- 体の中心（原点）は円の外で、円はすべて前の側
			expect(oku - en > 0.5).toBe(true)
			-- 効果の煙は C4 の煙玉（半径 11）より小さい
			expect(en < 11 / 2).toBe(true)
		end
		-- 刃と酉花は C4 と同じ煙玉、金鬼は地面の衝撃の輪、石舟斎は弧だけ。現行は何も出さない
		expect(GuardCounterEnshutsu.kokaOf("Shuriken", "C4")).toBe("Kemuri")
		expect(GuardCounterEnshutsu.kokaOf("Doku", "C4")).toBe("Kemuri")
		expect(GuardCounterEnshutsu.kokaOf("Katana", "C4")).toBe(nil)
		expect(GuardCounterEnshutsu.kokaOf("Zanbato", "C4")).toBe("Shogeki")
		for _, bukishu in BUKISHU do
			expect(GuardCounterEnshutsu.kokaOf(bukishu, "Genko")).toBe(nil)
			-- サーバーが球で描ける見た目だけ
			local koka = GuardCounterEnshutsu.kokaOf(bukishu, "C4")
			expect(koka == nil or koka == "Kemuri" or koka == "Shogeki").toBe(true)
		end
	end
)

test(
	"C4 参考案の返しの弧は武器種ごとに決めてあり、現行は Furinuki 節の決め方のまま",
	function()
		local seen: { [string]: boolean } = {}
		for _, bukishu in BUKISHU do
			expect(GuardCounterEnshutsu.koDefsOf(bukishu, "Genko")).toBe(nil)
			expect(GuardCounterEnshutsu.koDefsOf(bukishu, nil)).toBe(nil)
			local defs = GuardCounterEnshutsu.koDefsOf(bukishu, "C4") :: { Config.FurinukiKoDef }
			expect(#defs).toBe(1)
			local def = defs[1]
			expect(def.Hit).toBe(1)
			expect(def.Kaeshi).toBe(true)
			-- 突きの弧を全員へ貼らない（払う・斬る・叩く動きに合わせた払い）
			expect(def.Ugoki).toBe("Harai")
			local hade = def.Hade
			local kagi = `{def.Men}:{def.Kara}:{def.Made}:{def.Katamuki or 0}:{def.Futosa or 1}:{if hade
				then hade.Mawashi or 0
				else 0}`
			expect(seen[kagi]).toBe(nil)
			seen[kagi] = true
		end
		expect(GuardCounterEnshutsu.koDefsOf(nil, "C4")).toBe(nil)
		expect(GuardCounterEnshutsu.koDefsOf("Nai", "C4")).toBe(nil)
	end
)

test(
	"返しの音は判定の時刻の少し前に1回、命中の締めの音は最初に当てた1体でだけ鳴らし、どれも登録済みの音（現行は鳴らさない）",
	function()
		for _, an in GuardCounterJikan.ANS do
			local timeline = GuardCounterJikan.timelineOf(an)
			local machi = GuardCounterEnshutsu.furiOtoMachiOf("C4", timeline.Startup) :: number
			expect(machi).toBeNear(timeline.Startup - C4.OtoMae)
			-- 溜めの後（振り出しの後）で、無敵の中
			expect(machi > GuardCounterJikan.kugiriOf(an).Furi).toBe(true)
			expect(GuardCounterJikan.isMuteki(timeline, machi)).toBe(true)
			expect(GuardCounterEnshutsu.furiOtoMachiOf("C4", timeline.Startup, 0.16)).toBeNear(timeline.Startup - 0.16)
			expect(GuardCounterEnshutsu.furiOtoMachiOf("Genko", timeline.Startup)).toBe(nil)
		end
		expect(GuardCounterEnshutsu.furiOtoMachiOf("C4", 0.05)).toBe(0)
		for _, bukishu in BUKISHU do
			-- 返しの音は武器種のチャージ攻撃（C4）の音
			expect(Sounds.get(Sounds.bukishuOtoOf(bukishu, "ChargeKogeki")) ~= nil).toBe(true)
			expect(GuardCounterEnshutsu.meichuOtoOf(bukishu, "C4", 0)).toBe(nil)
			expect(GuardCounterEnshutsu.meichuOtoOf(bukishu, "C4", 2)).toBe(nil)
			expect(GuardCounterEnshutsu.meichuOtoOf(bukishu, "Genko", 1)).toBe(nil)
			local name = GuardCounterEnshutsu.meichuOtoOf(bukishu, "C4", 1)
			if name then
				expect(Sounds.get(name) ~= nil).toBe(true)
				-- 武器種の命中の音と同じ素材を重ねない
				expect(name ~= Sounds.bukishuOtoOf(bukishu, "Hit")).toBe(true)
			end
		end
		expect(GuardCounterEnshutsu.meichuOtoOf("Zanbato", "C4", 1)).toBe(nil)
		expect(C4.MeichuOnryo > 0 and C4.MeichuOnryo <= 1).toBe(true)
	end
)

-- 武器種 bukishu（省くと武器種で共通）の判定の扇と、その原点（前は -z）。判定と同じ口（GuardCounterJikan.hanteiOf）から引く
local function ogiOf(bukishu: string?): (HitShape.Shape, HitShape.Origin, number, number)
	local hantei = GuardCounterJikan.hanteiOf(bukishu)
	local shape = HitShape.fromDef(hantei, Config.Hitbox.Height)
	local origin: HitShape.Origin = { position = vector.create(0, 0, 0), look = vector.create(0, 0, -1) }
	return shape, origin, hantei.Radius :: number, hantei.Angle :: number
end

-- 体の正面から yaw 度（右が正）の水平の向き（前は -z、右は +x）
local function mukiOf(yaw: number): vector
	return vector.create(math.sin(math.rad(yaw)), 0, -math.cos(math.rad(yaw)))
end

test(
	"閃きの案は丸い効果を出さない（受けの集中光と手元の光を止め、煙玉と輪の代わりに爪痕と破片、命中は体を光らせるだけ）",
	function()
		for _, bukishu in BUKISHU do
			local kae = GuardCounterEnshutsu.furinukiKaeOf(bukishu, "Hirameki") :: GuardCounterEnshutsu.FurinukiKae
			expect(kae.ukeNashi).toBe(true)
			expect(kae.auraNashi).toBe(true)
			expect(kae.yaku).toBe(HIRAMEKI.Yaku[bukishu])
			expect(kae.yaku ~= nil).toBe(true)
			-- ほかの案は今までどおり（受けの集中光と手元の光を出す）
			expect(GuardCounterEnshutsu.furinukiKaeOf(bukishu, "C4")).toBe(nil)
			expect(GuardCounterEnshutsu.furinukiKaeOf(bukishu, "Genko")).toBe(nil)
			expect(GuardCounterEnshutsu.furinukiKaeOf(bukishu, nil)).toBe(nil)
			expect(GuardCounterEnshutsu.yakuOf(bukishu, "C4")).toBe(nil)
			-- 前へ出す効果は、球で描く見た目（煙玉 Kemuri・輪 Shogeki）ではない
			local koka = GuardCounterEnshutsu.kokaOf(bukishu, "Hirameki")
			expect(koka ~= "Kemuri" and koka ~= "Shogeki").toBe(true)
			-- 命中の光は武器種ごとの色で、敵の予兆の光を長く隠さない短さ
			local meichu = GuardCounterEnshutsu.meichuOf(bukishu, "Hirameki") :: Config.GuardCounterMeichuDef
			expect(#meichu.Iro).toBe(3)
			expect(meichu.Nokori > 0 and meichu.Nokori <= 0.15).toBe(true)
			expect(meichu.Toumei >= 0 and meichu.Toumei < 1).toBe(true)
			expect(GuardCounterEnshutsu.meichuOf(bukishu, "C4")).toBe(nil)
			expect(GuardCounterEnshutsu.meichuOf(bukishu, "Genko")).toBe(nil)
		end
		-- 刃は爪痕（#428。前への鋭い炸裂から置き換えた。重ねない）
		expect(GuardCounterEnshutsu.kokaOf("Shuriken", "Hirameki")).toBe(GuardCounterEnshutsu.TSUMEATO)
		expect(GuardCounterEnshutsu.TSUMEATO ~= GuardCounterEnshutsu.SAKURETSU).toBe(true)
		for _, bukishu in BUKISHU do
			expect(GuardCounterEnshutsu.kokaOf(bukishu, "Hirameki") ~= GuardCounterEnshutsu.SAKURETSU).toBe(true)
		end
		expect(GuardCounterEnshutsu.kokaOf("Zanbato", "Hirameki")).toBe(GuardCounterEnshutsu.HAHEN)
		expect(GuardCounterEnshutsu.kokaOf("Doku", "Hirameki")).toBe(nil)
		expect(GuardCounterEnshutsu.kokaOf("Katana", "Hirameki")).toBe(nil)
		expect(GuardCounterEnshutsu.furinukiKaeOf("Nai", "Hirameki")).toEqual({ ukeNashi = true, auraNashi = true })
		expect(GuardCounterEnshutsu.meichuOf("Nai", "Hirameki")).toBe(nil)
	end
)

test(
	"閃きの案の返しの弧と命中の光は 4 人とも違い、酉花は薄く長く、石舟斎は細く短く、金鬼は太い",
	function()
		local yaku = HIRAMEKI.Yaku
		local iro: { [string]: boolean } = {}
		local hikari: { [string]: boolean } = {}
		for _, bukishu in BUKISHU do
			local def = yaku[bukishu]
			local kagi = table.concat(def.Iro, ",")
			expect(iro[kagi]).toBe(nil)
			iro[kagi] = true
			local meichu = table.concat(HIRAMEKI.Meichu[bukishu].Iro, ",")
			expect(hikari[meichu]).toBe(nil)
			hikari[meichu] = true
			-- 手元の光（玉）は膨らませない
			expect(def.AuraFukurami).toBe(0)
			-- 金の暈（現行の返しの太い光）より細い
			expect(def.Haba < Config.Furinuki.Hade.Yaku.Kaeshi.Haba).toBe(true)
		end
		-- 酉花は一番薄く、一番長く残る（薄い毒の軌跡）
		for _, bukishu in { "Shuriken", "Katana", "Zanbato" } do
			expect(yaku.Doku.Toumei > yaku[bukishu].Toumei).toBe(true)
			expect(yaku.Doku.Nokori > yaku[bukishu].Nokori).toBe(true)
		end
		-- 石舟斎は一番細く、一番早く消える（細く切れる斬撃）
		for _, bukishu in { "Shuriken", "Doku", "Zanbato" } do
			expect(yaku.Katana.Haba < yaku[bukishu].Haba).toBe(true)
			expect(yaku.Katana.Nokori < yaku[bukishu].Nokori).toBe(true)
		end
		-- 金鬼は一番太い（重い刃の軌道。弧の決め方の Futosa も掛かる）
		for _, bukishu in { "Shuriken", "Doku", "Katana" } do
			expect(yaku.Zanbato.Haba > yaku[bukishu].Haba).toBe(true)
		end
	end
)

test(
	"成功の合図の閃きは、成功の確定から短い斜めの線を伸ばして消し、少しの火花を前と上へ散らして落とす",
	function()
		local sen, chiri = HIRAMEKI.Sen, HIRAMEKI.Chiri
		local mado = GuardCounterEnshutsu.hiramekiMadoOf("Hirameki") :: GuardCounterEnshutsu.Mado
		expect(mado.from).toBe(0)
		expect(mado.to).toBeNear(sen.Okure)
		expect(GuardCounterEnshutsu.hiramekiMadoOf("C4")).toBe(nil)
		expect(GuardCounterEnshutsu.hiramekiMadoOf("Genko")).toBe(nil)
		expect(GuardCounterEnshutsu.hiramekiMadoOf(nil)).toBe(nil)
		local nagasa = GuardCounterEnshutsu.hiramekiNagasaOf()
		expect(nagasa).toBeNear(math.max(sen.Nokori, chiri.Nokori))
		-- どの時間の案でも、遅れて出した閃きまで溜めの間に消える（振り出しと命中に重ねない。反復して光らせない）
		for _, an in GuardCounterJikan.ANS do
			expect(mado.to + nagasa < GuardCounterJikan.kugiriOf(an).Furi).toBe(true)
		end
		-- 線：出始めから見える長さで、Nobi 秒で伸び切り、Nokori 秒で消える
		local l0, k0 = GuardCounterEnshutsu.senOf(0)
		expect(l0).toBeNear(sen.Nagasa * sen.Hajime)
		expect(k0).toBe(1)
		local l1, k1 = GuardCounterEnshutsu.senOf(sen.Nobi)
		expect(l1).toBeNear(sen.Nagasa)
		expect(k1).toBe(1)
		local mae = 1
		for i = 1, 10 do
			local t = sen.Nobi + (sen.Nokori - sen.Nobi) * i / 10
			local l, k = GuardCounterEnshutsu.senOf(t - 1e-6)
			expect(l).toBeNear(sen.Nagasa)
			expect(k <= mae and k >= 0).toBe(true)
			mae = k
		end
		expect(mae < 0.01).toBe(true)
		expect({ GuardCounterEnshutsu.senOf(sen.Nokori) }).toEqual({ 0, 0 })
		expect({ GuardCounterEnshutsu.senOf(-0.01) }).toEqual({ 0, 0 })
		-- 斜め（水平でも垂直でもない）で、体の正面に直交する面の中
		local muki = GuardCounterEnshutsu.senMukiOf()
		expect(vector.magnitude(muki)).toBeNear(1)
		expect(math.abs(muki.x) > 0.3 and math.abs(muki.y) > 0.3).toBe(true)
		expect(muki.z).toBe(0)
		-- 体と顔を覆わない細さ（現行の受けの集中光の玉の直径より十分細い）
		expect(sen.Haba <= 0.6 and sen.Haba < Config.Furinuki.Hade.Uke.ShinMitsu / 3).toBe(true)
		-- 火花は少量
		expect(chiri.Kazu >= 3 and chiri.Kazu <= 6).toBe(true)
		local seen: { [string]: boolean } = {}
		for index = 1, chiri.Kazu do
			local ichi, susumu, koi = GuardCounterEnshutsu.chiriOf(index, 0)
			expect(vector.magnitude(ichi :: vector)).toBeNear(0)
			expect(koi).toBe(1)
			-- 出始めは上と前へ（後ろへ飛ばさない。前は -z）
			expect((susumu :: vector).y > 0 and (susumu :: vector).z < 0).toBe(true)
			local kagi = string.format("%.3f,%.3f", (susumu :: vector).x, (susumu :: vector).y)
			expect(seen[kagi]).toBe(nil)
			seen[kagi] = true
			-- 途中は細い棒の向き（単位ベクトル）で進み、薄れていく。終わりには落ち始めている
			local naka, nakaMuki, nakaKoi = GuardCounterEnshutsu.chiriOf(index, chiri.Nokori / 2)
			expect(vector.magnitude(nakaMuki :: vector)).toBeNear(1)
			expect(nakaKoi).toBeNear(0.5)
			expect(vector.magnitude(naka :: vector) > 0.3).toBe(true)
			local _, owariMuki = GuardCounterEnshutsu.chiriOf(index, chiri.Nokori - 1e-6)
			expect((owariMuki :: vector).y < (susumu :: vector).y).toBe(true)
			-- 体から離れすぎない（閃きの近くだけ）
			local owari = GuardCounterEnshutsu.chiriOf(index, chiri.Nokori - 1e-6) :: vector
			expect(vector.magnitude(owari) < 3).toBe(true)
			expect({ GuardCounterEnshutsu.chiriOf(index, chiri.Nokori) }).toEqual({ nil, nil, 0 } :: { any })
			expect({ GuardCounterEnshutsu.chiriOf(index, -0.01) }).toEqual({ nil, nil, 0 } :: { any })
		end
		expect({ GuardCounterEnshutsu.chiriOf(0, 0.01) }).toEqual({ nil, nil, 0 } :: { any })
		expect({ GuardCounterEnshutsu.chiriOf(chiri.Kazu + 1, 0.01) }).toEqual({ nil, nil, 0 } :: { any })
	end
)

test(
	"溜めの間の細い残光は、閃きの後から振り出しの時刻までで、時間の案に合わせて縮む",
	function()
		local tame = HIRAMEKI.Tame
		for _, an in GuardCounterJikan.ANS do
			local timeline = GuardCounterJikan.timelineOf(an)
			local nagasa = timeline.Startup + timeline.Active + timeline.Recovery
			local mado = GuardCounterEnshutsu.tameOf("Hirameki", nagasa) :: GuardCounterEnshutsu.Mado
			expect(mado.from).toBeNear(tame.Kara)
			expect(mado.to).toBeNear(GuardCounterJikan.kugiriOf(an).Furi)
			expect(mado.to > mado.from).toBe(true)
			-- 振り出しは判定の前
			expect(mado.to < timeline.Startup).toBe(true)
			expect(GuardCounterEnshutsu.tameOf("C4", nagasa)).toBe(nil)
			expect(GuardCounterEnshutsu.tameOf("Genko", nagasa)).toBe(nil)
		end
		-- 長さが分からなければ既定の時間の案
		local kihon = GuardCounterEnshutsu.tameOf("Hirameki", nil) :: GuardCounterEnshutsu.Mado
		expect(kihon.to).toBeNear(GuardCounterJikan.kugiriOf(GuardCounterJikan.KIHON).Furi)
		-- 残光は細く薄く短い（全面を光らせない）
		expect(tame.Haba < 1 and tame.Toumei >= 0.4 and tame.Nokori <= 0.15).toBe(true)
	end
)

-- 前への鋭い炸裂が、武器種 bukishu（省くと武器種で共通）の判定の扇の中か
local function sakuretsuWoMiru(bukishu: string?)
	local shape, origin, hankei, kakudo = ogiOf(bukishu)
	local def = HIRAMEKI.Sakuretsu
	local toge = GuardCounterEnshutsu.sakuretsuOf(hankei, kakudo)
	expect(#toge).toBe(def.Kazu)
	local saidai = 0
	for index, hon in toge do
		expect(math.abs(hon.yaw) <= kakudo / 2 * def.Hirogari + 1e-6).toBe(true)
		expect(hon.made > hon.kara).toBe(true)
		-- 左右対称に広げる
		expect(hon.yaw).toBeNear(-toge[#toge + 1 - index].yaw)
		local moto = mukiOf(0) * hon.moto
		local muki = mukiOf(hon.yaw)
		local yoko = vector.create(-muki.z, 0, muki.x)
		-- 根元（太さの半分を両側へ）から先まで、どの点も扇の中
		for k = 0, 10 do
			local kyori = hon.kara + (hon.made - hon.kara) * k / 10
			local haba = def.Haba / 2 * (1 - k / 10)
			for _, zure in { -haba, 0, haba } do
				local ten = moto + muki * kyori + yoko * zure
				expect((HitShape.test(shape, origin, ten))).toBe(true)
				-- 体の前だけ
				expect(ten.z < 0).toBe(true)
			end
		end
		local saki = moto + muki * hon.made
		expect(vector.magnitude(saki) <= hankei * HIRAMEKI.Wariai + 1e-6).toBe(true)
		saidai = math.max(saidai, vector.magnitude(saki))
	end
	-- 真ん中の筋が一番遠くまで届き、判定の届く広さを見せる
	expect(saidai).toBeNear(hankei * HIRAMEKI.Wariai)
	-- 短く消す
	expect(def.Nokori <= 0.2 and def.Nobi < def.Nokori).toBe(true)
	expect(#GuardCounterEnshutsu.sakuretsuOf(0, 140)).toBe(0)
	expect(#GuardCounterEnshutsu.sakuretsuOf(8, 0)).toBe(0)
	expect(#GuardCounterEnshutsu.sakuretsuOf(def.Moto, 140)).toBe(0)
end

test(
	"前への鋭い炸裂（今は使う武器種が無い）は、根元から先まで判定の扇（前方 140 度・半径 8。刃は半径 12）の中で、後ろと横へ出ない",
	function()
		sakuretsuWoMiru(nil)
		for _, bukishu in BUKISHU do
			sakuretsuWoMiru(bukishu)
		end
	end
)

test(
	"刃の爪痕は、斜めの太い裂け目 3〜4 本を平行に、太さを入れても刃の判定の扇（前方 140 度・半径 12）の中へ、扇の幅いっぱいに出す（#428）",
	function()
		local def = HIRAMEKI.Tsumeato
		-- 太い 3〜4 本。1 回の反撃で Beam は裂け目の 2 倍（スマホで重くしない。粒は使わない）
		expect(def.Kazu >= 3 and def.Kazu <= 4).toBe(true)
		expect(def.Haba >= 1 and def.Haba > HIRAMEKI.Sakuretsu.Haba).toBe(true)
		-- 地面の近くから胸の高さへ
		expect(def.Uki >= 0 and def.Uki < 1).toBe(true)
		expect(def.Takasa >= 2.5 and def.Takasa <= 4).toBe(true)
		-- 一度に出して、少し保ってから短く消す（鋭い炸裂より長く残す）
		expect(def.Tamotsu > 0 and def.Tamotsu < def.Nokori).toBe(true)
		expect(def.Nokori > HIRAMEKI.Sakuretsu.Nokori and def.Nokori <= 0.4).toBe(true)
		-- 刃の青白い色（刃の返しの弧と同じ水色）
		expect(def.Iro).toEqual(HIRAMEKI.Yaku.Shuriken.Iro)
		-- 斜め（真正面へでも真横へでもない）
		local naname = math.abs(def.Naname)
		expect(naname >= 30 and naname <= 80).toBe(true)
		-- 刃の扇と、武器種で共通の扇（爪痕を使う武器種を替えても扇の中）
		local todoku: { number } = {}
		for index, bukishu in { "Shuriken", "Katana" } do
			local shape, origin, hankei, kakudo = ogiOf(bukishu)
			local kizu = GuardCounterEnshutsu.tsumeatoOf(hankei, kakudo)
			expect(#kizu).toBe(def.Kazu)
			local muki0: vector? = nil
			local saidai, hidari, migi = 0, 0, 0
			for _, hon in kizu do
				local moto = vector.create(hon.motoMigi, 0, -hon.motoMae)
				local saki = vector.create(hon.sakiMigi, 0, -hon.sakiMae)
				local nagasa = vector.magnitude(saki - moto)
				expect(nagasa >= def.Mijikai).toBe(true)
				-- 体に近い端が低い端（moto）
				expect(hon.motoMae < hon.sakiMae).toBe(true)
				-- どの裂け目も平行で、決めた斜めの向き
				local muki = (saki - moto) / nagasa
				local kijun = muki0 or muki
				muki0 = kijun
				expect(vector.dot(muki, kijun)).toBeNear(1, 1e-4)
				expect(muki.x).toBeNear(math.sin(math.rad(def.Naname)), 1e-4)
				expect(-muki.z).toBeNear(math.cos(math.rad(def.Naname)), 1e-4)
				local yoko = vector.create(-muki.z, 0, muki.x)
				-- 端から端まで、太さ（真ん中が太く、両端が尖る）の縁まで扇の中で、体の前だけ
				for k = 0, 20 do
					local wari = k / 20
					local haba = def.Haba / 2 * (1 - math.abs(wari * 2 - 1))
					for _, zure in { -haba, 0, haba } do
						local ten = moto + (saki - moto) * wari + yoko * zure
						expect((HitShape.test(shape, origin, ten))).toBe(true)
						expect(ten.z < 0).toBe(true)
						expect(vector.magnitude(ten) <= hankei).toBe(true)
						-- 自分の体（原点の近く）に重ねない
						expect(vector.magnitude(ten) > 1).toBe(true)
					end
				end
				for _, ten in { moto, saki } do
					-- 真ん中の線は、効果を収める円（半径の Wariai 倍）の中（vector は単精度なので、差を少し見込む）
					expect(vector.magnitude(ten) <= hankei * HIRAMEKI.Wariai + 1e-3).toBe(true)
					saidai = math.max(saidai, vector.magnitude(ten))
					local yaw = math.deg(math.atan2(ten.x, -ten.z))
					hidari = math.min(hidari, yaw)
					migi = math.max(migi, yaw)
				end
			end
			-- 扇の幅いっぱい（左右とも、扇の半分の開きの 6 割より外まで）で、判定の届く広さを見せる（効果を収める円まで届く）
			expect(hidari <= -kakudo / 2 * 0.6 and migi >= kakudo / 2 * 0.6).toBe(true)
			expect(saidai >= hankei * HIRAMEKI.Wariai * 0.95).toBe(true)
			todoku[index] = saidai
		end
		-- 判定の扇から決めるので、広げた刃の扇では爪痕も遠くまで届く（共通の扇の半径より先）
		expect(todoku[1] > todoku[2]).toBe(true)
		expect(todoku[1] > (HANTEI.Radius :: number)).toBe(true)
		expect(#GuardCounterEnshutsu.tsumeatoOf(0, 140)).toBe(0)
		expect(#GuardCounterEnshutsu.tsumeatoOf(8, 0)).toBe(0)
		-- 細い扇では、収まる裂け目だけ（外へ出さない）
		for _, kakudo in { 30, 60, 90, 180, 360 } do
			local shape =
				HitShape.fromDef({ Kind = "Sector", Radius = 12, Angle = math.min(kakudo, 180) }, Config.Hitbox.Height)
			local origin: HitShape.Origin = { position = vector.create(0, 0, 0), look = vector.create(0, 0, -1) }
			for _, hon in GuardCounterEnshutsu.tsumeatoOf(12, kakudo) do
				for _, ten in
					{ vector.create(hon.motoMigi, 0, -hon.motoMae), vector.create(hon.sakiMigi, 0, -hon.sakiMae) }
				do
					expect((HitShape.test(shape, origin, ten))).toBe(true)
				end
			end
		end
	end
)

test(
	"酉花・石舟斎・金鬼の反撃は、判定の扇も前へ出す効果も今までのまま（刃の扇と爪痕で変わらない。#428）",
	function()
		for _, bukishu in { "Doku", "Katana", "Zanbato" } do
			-- 判定の扇は武器種で共通の表そのもの
			expect(GuardCounterJikan.hanteiOf(bukishu)).toBe(HANTEI)
			for _, an in GuardCounterJikan.ANS do
				expect(GuardCounterJikan.timelineOf(an, bukishu)).toBe(GuardCounterJikan.timelineOf(an))
			end
			-- 爪痕は出さない
			for _, enshutsu in GuardCounterEnshutsu.ENSHUTSUS do
				expect(GuardCounterEnshutsu.kokaOf(bukishu, enshutsu) ~= GuardCounterEnshutsu.TSUMEATO).toBe(true)
			end
		end
		expect(HANTEI).toEqual({ Kind = "Sector", Radius = 8, Angle = 140 })
		-- 酉花と石舟斎は弧だけ、金鬼は地面の破片（共通の扇から決めた破片と同じ）
		expect(GuardCounterEnshutsu.kokaOf("Doku", "Hirameki")).toBe(nil)
		expect(GuardCounterEnshutsu.kokaOf("Katana", "Hirameki")).toBe(nil)
		expect(GuardCounterEnshutsu.kokaOf("Zanbato", "Hirameki")).toBe(GuardCounterEnshutsu.HAHEN)
		local _, _, hankei, kakudo = ogiOf("Zanbato")
		expect(GuardCounterEnshutsu.hahenOf(hankei, kakudo)).toEqual(
			GuardCounterEnshutsu.hahenOf(HANTEI.Radius :: number, HANTEI.Angle :: number)
		)
		expect(HIRAMEKI.Koka).toEqual({ Shuriken = "Tsumeato", Zanbato = "Hahen" })
		expect(C4.Koka).toEqual({ Shuriken = "Kemuri", Doku = "Kemuri", Zanbato = "Shogeki" })
	end
)

test("金鬼の地面の破片は、跳ねた後まで判定の扇の中で、小さく少なく短い", function()
	local shape, origin, hankei, kakudo = ogiOf("Zanbato")
	local def = HIRAMEKI.Hahen
	local kakera = GuardCounterEnshutsu.hahenOf(hankei, kakudo)
	expect(#kakera).toBe(def.Kazu)
	expect(def.Kazu <= 8).toBe(true)
	local kyoris: { [number]: boolean } = {}
	for _, ko in kakera do
		expect(math.abs(ko.yaw) <= kakudo / 2 * def.Hirogari + 1e-6).toBe(true)
		expect(ko.okisa >= def.OkisaSaisho - 1e-6 and ko.okisa <= def.Okisa + 1e-6).toBe(true)
		local muki = mukiOf(ko.yaw)
		local yoko = vector.create(-muki.z, 0, muki.x)
		-- 出た所と、外へ動いた後の所で、欠片の縁まで扇の中
		for _, kyori in { ko.kyori, ko.kyori + def.Tobi } do
			for _, zure in { -ko.okisa / 2, 0, ko.okisa / 2 } do
				local ten = muki * (kyori + ko.okisa / 2) + yoko * zure
				expect((HitShape.test(shape, origin, ten))).toBe(true)
				expect(vector.magnitude(ten) <= hankei * HIRAMEKI.Wariai + ko.okisa).toBe(true)
			end
		end
		-- 自分の体（原点の近く）に重ねない
		expect(ko.kyori - ko.okisa / 2 > 2).toBe(true)
		kyoris[math.round(ko.kyori * 100)] = true
	end
	-- 距離を散らす（1 本の輪に並べない）
	local shurui = 0
	for _ in kyoris do
		shurui += 1
	end
	expect(shurui >= 3).toBe(true)
	-- 予兆を隠さない大きさと短さ
	expect(def.Okisa <= 1 and def.Nokori <= 0.4).toBe(true)
	expect(#GuardCounterEnshutsu.hahenOf(0, 140)).toBe(0)
	expect(#GuardCounterEnshutsu.hahenOf(8, 0)).toBe(0)
end)

test(
	"閃きの案の音は 成功の合図 → 振り → 命中 の順で、成功音は登録した ID があればそれ、無ければ登録済みの音",
	function()
		local seiko = HIRAMEKI.SeikoOto
		expect(Sounds.get(seiko.Daiyaku) ~= nil).toBe(true)
		for _, an in GuardCounterJikan.ANS do
			-- 時間の案ごとに ID の欄がある（まだ登録していないので nil）
			local def = seiko.An[an]
			expect(def ~= nil).toBe(true)
			expect(def.Id).toBe(nil)
			expect(def.Volume > 0 and def.Volume <= 1 and def.Hajime >= 0 and def.Nagasa > 0).toBe(true)
			-- ID が無い間は登録済みの音を、今までの音量で
			expect(GuardCounterEnshutsu.seikoOtoOf("Hirameki", an)).toEqual({ name = seiko.Daiyaku })
			-- ほかの案は今までの音
			expect(GuardCounterEnshutsu.seikoOtoOf("C4", an)).toEqual({ name = "GuardCounterSeiko" })
			expect(GuardCounterEnshutsu.seikoOtoOf("Genko", an)).toEqual({ name = "GuardCounterSeiko" })
			-- 振りの音は、成功音の後（振り出しの後）で判定の前
			local timeline = GuardCounterJikan.timelineOf(an)
			local machi = GuardCounterEnshutsu.furiOtoMachiOf("Hirameki", timeline.Startup) :: number
			expect(machi).toBeNear(timeline.Startup - HIRAMEKI.OtoMae)
			expect(machi > GuardCounterJikan.kugiriOf(an).Furi and machi < timeline.Startup).toBe(true)
			expect(GuardCounterJikan.isMuteki(timeline, machi)).toBe(true)
		end
		-- ID を入れれば、その時間の案だけ差し替わる（音量・頭を飛ばす秒・長さも一緒に）
		local hyo = {
			Ichibyo = { Id = 123456789, Volume = 0.6, Hajime = 0.1, Nagasa = 1.829 },
			Tanshuku = { Id = nil, Volume = 0.8, Hajime = 0, Nagasa = 1.776 },
		}
		expect(GuardCounterEnshutsu.seikoOtoOf("Hirameki", "Ichibyo", hyo)).toEqual({
			name = seiko.Daiyaku,
			id = 123456789,
			volume = 0.6,
			hajime = 0.1,
			nagasa = 1.829,
		})
		expect(GuardCounterEnshutsu.seikoOtoOf("Hirameki", "Tanshuku", hyo)).toEqual({ name = seiko.Daiyaku })
		expect(GuardCounterEnshutsu.seikoOtoOf("C4", "Ichibyo", hyo)).toEqual({ name = "GuardCounterSeiko" })
		-- ID として使えない値と、表に無い時間の案は登録済みの音
		for _, id in { 0, -5, 1.5 } do
			local warui = { Ichibyo = { Id = id, Volume = 0.6, Hajime = 0, Nagasa = 1 } }
			expect(GuardCounterEnshutsu.seikoOtoOf("Hirameki", "Ichibyo", warui)).toEqual({ name = seiko.Daiyaku })
		end
		expect(GuardCounterEnshutsu.seikoOtoOf("Hirameki", "Nai")).toEqual({ name = seiko.Daiyaku })
		-- 振りの音は武器種ごとの登録済みの音。現行は鳴らさない
		expect(GuardCounterEnshutsu.furiOtoOf("Genko")).toBe(nil)
		expect(GuardCounterEnshutsu.furiOtoOf("C4")).toBe("ChargeKogeki")
		local furi = GuardCounterEnshutsu.furiOtoOf("Hirameki") :: string
		local furiSeen: { [string]: boolean } = {}
		local meichuSeen: { [string]: boolean } = {}
		for _, bukishu in BUKISHU do
			local furiName = Sounds.bukishuOtoOf(bukishu, furi)
			expect(Sounds.get(furiName) ~= nil).toBe(true)
			expect(furiSeen[furiName]).toBe(nil)
			furiSeen[furiName] = true
			-- 命中の音は当てた最初の1体でだけ重ね（空振りと2体目からは鳴らさない）、4 人とも違う組み合わせ
			expect(GuardCounterEnshutsu.meichuOtoOf(bukishu, "Hirameki", 0)).toBe(nil)
			expect(GuardCounterEnshutsu.meichuOtoOf(bukishu, "Hirameki", 2)).toBe(nil)
			local hit = Sounds.bukishuOtoOf(bukishu, "Hit")
			local kasane = GuardCounterEnshutsu.meichuOtoOf(bukishu, "Hirameki", 1)
			if kasane then
				expect(Sounds.get(kasane) ~= nil).toBe(true)
				expect(kasane ~= hit).toBe(true)
			end
			local kagi = `{hit}+{kasane or ""}`
			expect(meichuSeen[kagi]).toBe(nil)
			meichuSeen[kagi] = true
		end
		expect(GuardCounterEnshutsu.meichuOnryoOf("Hirameki")).toBe(HIRAMEKI.MeichuOnryo)
		expect(GuardCounterEnshutsu.meichuOnryoOf("C4")).toBe(C4.MeichuOnryo)
	end
)
