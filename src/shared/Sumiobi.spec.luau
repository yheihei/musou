--!strict
local BattleStatus = require("./BattleStatus")
local Config = require("./Config")
local Hikei = require("./Hikei")
local HikeiHakka = require("./HikeiHakka")
local KaiwaWaku = require("./KaiwaWaku")
local KaoGraphic = require("./KaoGraphic")
local Sumiobi = require("./Sumiobi")
local TouchLayout = require("./TouchLayout")
local Moji = require("./Moji")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

type Rect = Sumiobi.Rect

local function expectRect(r: Rect, x: number, y: number, width: number, height: number)
	expect(r.x).toBeNear(x, 1e-6)
	expect(r.y).toBeNear(y, 1e-6)
	expect(r.width).toBeNear(width, 1e-6)
	expect(r.height).toBeNear(height, 1e-6)
end

-- 見本（本人提供の HTML の A）の時間指定をそのまま書き写したもの。千人撃破（sp は節目からの秒）と秘計発動（T は見本の再生の
-- 時刻。IN 0.36 から帯を出し、OUT 1.86 から消し始め、END 2.16 で消える）
local function cl(v: number): number
	return math.max(0, math.min(1, v))
end
local function eo(u: number): number
	return 1 - (1 - cl(u)) ^ 3
end
local function mihonSen(sp: number)
	local sen = { o = 0, y = 0, strokeClip = 100, textClip = 100, s = 1, splO = 0, splS = 0.4 }
	if sp >= 0 and sp <= 1.9 then
		sen.o = if sp > 1.6 then 1 - (sp - 1.6) / 0.3 else 1
		sen.y = if sp > 1.6 then -6 * ((sp - 1.6) / 0.3) else 0
		sen.strokeClip = 100 * (1 - eo(sp / 0.12))
		sen.textClip = 100 * (1 - eo((sp - 0.08) / 0.22))
		sen.s = 1.08 - 0.08 * eo((sp - 0.08) / 0.3)
		if sp >= 0.12 and sp <= 0.7 then
			local u = (sp - 0.12) / 0.58
			sen.splO = 1 - u
			sen.splS = 0.4 + 0.85 * eo(u)
		end
	end
	return sen
end
local function mihonHikei(T: number)
	local IN, OUT, END = 0.36, 1.86, 2.16
	local b = { o = 0, x = 0, clip = 100 }
	local p = { o = 0, x = -60 }
	local n = { clip = 100, effO = 0 }
	if T >= IN and T < END then
		b.clip = 100 * (1 - eo((T - IN) / 0.12))
		b.o = if T > OUT then 1 - (T - OUT) / 0.3 else 1
		b.x = if T > OUT then 40 * eo((T - OUT) / 0.3) else 0
		p.o = if T < IN + 0.08 then 0 elseif T > OUT then 1 - (T - OUT) / 0.3 else cl((T - IN - 0.08) / 0.1)
		p.x = if T > OUT then 40 * eo((T - OUT) / 0.3) else -60 + 60 * eo((T - IN - 0.08) / 0.18)
		n.clip = 100 * (1 - eo((T - 0.50) / 0.2))
		n.effO = cl((T - 0.62) / 0.15)
	end
	return b, p, n
end

test(
	"見本の画面（1280×720）では、節目と秘計の帯を見本の HTML の A と同じ位置と大きさに置く",
	function()
		local fushime = Sumiobi.pcOkibaOf("Fushime", 1280, 720, 3, 3) :: Sumiobi.Okiba
		expect(fushime.scale).toBeNear(1)
		expect(fushime.nagasa).toBeNear(1100)
		-- 千人撃破の告知レーン（左 90・上 112・1100×150）と、その中の墨の払い（上 12・高さ 130）
		expectRect(Sumiobi.hakoOf("Fushime", fushime), 90, 112, 1100, 150)
		expectRect(Sumiobi.obiOf("Fushime", fushime), 90, 124, 1100, 130)
		expect(Sumiobi.mojiSizeOf("Fushime") * fushime.scale).toBeNear(96)
		-- 秘計の帯（左 0・上 136・1050×128）と、帯の上へはみ出す顔（上 72）
		local hikei = Sumiobi.pcOkibaOf("Hikei", 1280, 720, 3) :: Sumiobi.Okiba
		expect(hikei.scale).toBeNear(1)
		expectRect(Sumiobi.hakoOf("Hikei", hikei), 0, 72, 1050, 192)
		expectRect(Sumiobi.obiOf("Hikei", hikei), 0, 136, 1050, 128)
		expect(Sumiobi.mojiSizeOf("Hikei") * hikei.scale).toBeNear(76)
	end
)

test(
	"PC の窓では、見本を画面の幅と高さの比の小さいほうで広げ、帯の長さは画面の幅の割合（約 86% と約 82%）にする",
	function()
		for _, size in { { 1920, 1080 }, { 1179, 819 }, { 996, 672 }, { 2560, 1080 }, { 1280, 542 } } do
			local width, height = size[1], size[2]
			local scale = Sumiobi.scaleOf(width, height)
			expect(scale).toBeNear(math.min(width / 1280, height / 720, Config.Sumiobi.ScaleMax))
			local fushime = Sumiobi.pcOkibaOf("Fushime", width, height, 3, 3) :: Sumiobi.Okiba
			local hikei = Sumiobi.pcOkibaOf("Hikei", width, height, 3) :: Sumiobi.Okiba
			expect(fushime.scale).toBeNear(scale)
			expect(hikei.scale).toBeNear(scale)
			local fushimeHako = Sumiobi.hakoOf("Fushime", fushime)
			expect(fushimeHako.width / width).toBeNear(1100 / 1280)
			-- 節目の帯は画面の真ん中にそろえる
			expect(fushimeHako.x + fushimeHako.width / 2).toBeNear(width / 2)
			local hikeiHako = Sumiobi.hakoOf("Hikei", hikei)
			expect(hikeiHako.x).toBe(0)
			expect(hikeiHako.width / width).toBeNear(1050 / 1280)
		end
		-- 大きい画面で広げる倍率は ScaleMax まで
		expect(Sumiobi.scaleOf(3840, 2160)).toBe(Config.Sumiobi.ScaleMax)
	end
)

test(
	"節目の帯は、100ごと・500ごとを千人撃破の 0.8・0.9 倍にし、箱の真ん中は動かさない",
	function()
		expect(Sumiobi.kakuScaleOf("Fushime", 1)).toBe(0.8)
		expect(Sumiobi.kakuScaleOf("Fushime", 2)).toBe(0.9)
		expect(Sumiobi.kakuScaleOf("Fushime", 3)).toBe(1)
		expect(Sumiobi.kakuScaleOf("Hikei", 1)).toBe(1)
		for _, size in { { 1280, 720 }, { 1179, 819 } } do
			local big = Sumiobi.hakoOf("Fushime", Sumiobi.pcOkibaOf("Fushime", size[1], size[2], 3, 3) :: Sumiobi.Okiba)
			for kaku = 1, 2 do
				local okiba = Sumiobi.pcOkibaOf("Fushime", size[1], size[2], 3, kaku) :: Sumiobi.Okiba
				local small = Sumiobi.hakoOf("Fushime", okiba)
				expect(small.x + small.width / 2).toBeNear(big.x + big.width / 2)
				expect(small.y + small.height / 2).toBeNear(big.y + big.height / 2)
				expect(small.width).toBeNear(big.width * Sumiobi.kakuScaleOf("Fushime", kaku))
			end
		end
	end
)

test(
	"出しておく秒数は、千人撃破 1.6 秒・秘計 1.5 秒で、消すのに 0.3 秒（見本の 1.9 秒と 1.8 秒）",
	function()
		local hold, total = Sumiobi.jikanOf("Fushime", 3)
		expect(hold).toBeNear(1.6)
		expect(total).toBeNear(1.9)
		hold, total = Sumiobi.jikanOf("Fushime", 1)
		expect(hold).toBeNear(0.9)
		expect(total).toBeNear(1.2)
		hold, total = Sumiobi.jikanOf("Hikei")
		expect(hold).toBeNear(1.5)
		expect(total).toBeNear(1.8)
	end
)

test("節目の帯の各段の見え方は、見本の千人撃破の時間指定と同じ", function()
	local hold = Sumiobi.jikanOf("Fushime", 3)
	local t = -0.05
	while t <= 2 do
		local jotai = Sumiobi.fushimeJotaiOf(t, hold, false)
		local sen = mihonSen(t)
		expect(jotai.mieru).toBe(t >= 0 and t < 1.9)
		if jotai.mieru then
			expect(jotai.koi).toBeNear(sen.o)
			expect(jotai.zureY).toBeNear(sen.y)
			expect(jotai.obi).toBeNear(1 - sen.strokeClip / 100)
			expect(jotai.moji).toBeNear(1 - sen.textClip / 100)
			expect(jotai.mojiScale).toBeNear(sen.s)
			expect(jotai.shibuki).toBeNear(sen.splO)
			if sen.splO > 0 then
				expect(jotai.shibukiScale).toBeNear(sen.splS)
			end
		end
		t += 0.01
	end
	-- 墨の払いは 0.12 秒で伸びきり、大見出しは 0.3 秒で現れきる（GIF でも 0.1 秒で帯の左半分、0.2 秒で大見出しまで）
	expect(Sumiobi.fushimeJotaiOf(0.12, hold, false).obi).toBeNear(1)
	expect(Sumiobi.fushimeJotaiOf(0.3, hold, false).moji).toBeNear(1)
	expect(Sumiobi.fushimeJotaiOf(0.05, hold, false).obi > 0.5).toBe(true)
end)

test(
	"秘計の帯の各段の見え方は、見本の秘計発動の時間指定と同じ（帯を出し始めた時刻から）",
	function()
		local hold = Sumiobi.jikanOf("Hikei")
		local IN = 0.36
		local t = -0.05
		while t <= 1.9 do
			local jotai = Sumiobi.hikeiJotaiOf(t, hold)
			local b, p, n = mihonHikei(IN + t)
			expect(jotai.mieru).toBe(t >= 0 and t < 1.8 - 1e-9)
			if jotai.mieru then
				expect(jotai.obi).toBeNear(1 - b.clip / 100)
				expect(jotai.koi).toBeNear(b.o)
				expect(jotai.zureX).toBeNear(b.x)
				expect(jotai.kao).toBeNear(p.o)
				expect(jotai.kaoX).toBeNear(p.x)
				expect(jotai.mei).toBeNear(1 - n.clip / 100)
				expect(jotai.setsumei).toBeNear(n.effO)
			end
			t += 0.01
		end
	end
)

test(
	"演出の軽減の間の節目の帯は、伸ばす・広げる・飛沫・動かすを止め、0.12 秒で薄く出して 0.3 秒で薄く消す",
	function()
		local hold = Sumiobi.jikanOf("Fushime", 3)
		for _, t in { 0, 0.05, 0.12, 0.5, 1.6, 1.7, 1.85 } do
			local jotai = Sumiobi.fushimeJotaiOf(t, hold, true)
			expect(jotai.obi).toBe(1)
			expect(jotai.moji).toBe(1)
			expect(jotai.mojiScale).toBe(1)
			expect(jotai.shibuki).toBe(0)
			expect(jotai.zureY).toBe(0)
		end
		expect(Sumiobi.fushimeJotaiOf(0.06, hold, true).koi).toBeNear(0.5)
		expect(Sumiobi.fushimeJotaiOf(0.5, hold, true).koi).toBe(1)
		expect(Sumiobi.fushimeJotaiOf(1.75, hold, true).koi).toBeNear(0.5)
		expect(Sumiobi.fushimeJotaiOf(1.9 + 1e-6, hold, true).mieru).toBe(false)
	end
)

test("打ち切ったら、その時の見え方から 0.15 秒で薄くして消す", function()
	expect(Sumiobi.uchikiriOf(0)).toBe(1)
	expect(Sumiobi.uchikiriOf(0.075)).toBeNear(0.5)
	expect(Sumiobi.uchikiriOf(0.15)).toBe(0)
	expect(Sumiobi.uchikiriOf(1)).toBe(0)
end)

test(
	"秘計の帯の文は、秘計の名前・熟練度の系統の札・選択画面の全文でない短い説明。見本の兵糧庫は「堅牢」",
	function()
		local hyoroko = Sumiobi.hikeiMojiOf("Hyoroko") :: Sumiobi.HikeiMoji
		expect(hyoroko.mei).toBe("兵糧庫")
		expect(hyoroko.fuda).toBe("堅牢")
		expect(hyoroko.setsumei).toBe(
			"味方の通常拠点を、兵站が切れても孤立しない兵糧庫にする"
		)
		local kishinka = Sumiobi.hikeiMojiOf("Kishinka") :: Sumiobi.HikeiMoji
		expect(kishinka.fuda).toBe("武勇")
		expect(kishinka.setsumei).toBe(Hikei.tanbunOf("Kishinka"))
		expect(string.find(kishinka.setsumei, "{秒}", 1, true)).toBe(nil)
		for _, id in Hikei.selectable() do
			local moji = Sumiobi.hikeiMojiOf(id) :: Sumiobi.HikeiMoji
			expect(moji.mei).toBe((Hikei.get(id) :: Hikei.Definition).displayName)
			expect(moji.fuda ~= nil).toBe(true)
			expect(moji.setsumei).toBe(Hikei.tanbunOf(id))
			expect(moji.setsumei ~= Hikei.describe(id)).toBe(true)
		end
		-- 発動のほかの場面の短い文を渡すと、説明はその文になる（名前と札は同じ）
		local hoka = Sumiobi.hikeiMojiOf("Fukuhei", "ほかの短い文") :: Sumiobi.HikeiMoji
		expect(hoka.mei).toBe("伏兵")
		expect(hoka.fuda).toBe("堅牢")
		expect(hoka.setsumei).toBe("ほかの短い文")
		expect(Sumiobi.hikeiMojiOf("Nai")).toBe(nil)
	end
)

test(
	"秘計の帯の顔は、操作キャラクターの怒りの表情（見本の GIF の金鬼）。登録の無いキャラクターは出さない",
	function()
		expect(Sumiobi.kaoOf("KanaOni")).toBe(KaoGraphic.imageOf("KanaOni", "Ikari"))
		expect(Sumiobi.kaoOf("Jin")).toBe(KaoGraphic.imageOf("Jin", "Ikari"))
		expect(Sumiobi.kaoOf("ShikenJonin1")).toBe(nil)
		expect(Sumiobi.kaoOf(nil)).toBe(nil)
	end
)

test("説明は帯の中に入る大きさまで縮め、実際の画面で 12px より小さくしない", function()
	-- 1字を文字の大きさの幅とみなす
	local function measure(text: string, size: number): number
		return utf8.len(text) :: number * size
	end
	local short = "兵站線が切れても孤立しない"
	local size, box = Sumiobi.setsumeiSizeOf(short, 1050, 1, measure)
	expect(size).toBe(17)
	expect(box).toBeNear(1050 * 0.93 - 336)
	local long = string.rep("長", 60)
	size = Sumiobi.setsumeiSizeOf(long, 1050, 1, measure)
	expect(size).toBe(math.max(12, math.floor(17 * box / (60 * 17))))
	expect(size * 1 >= 12).toBe(true)
	-- 縮めた画面（倍率 0.4）では、見本のピクセルで 30（画面で 12px）より小さくしない
	size = Sumiobi.setsumeiSizeOf(long, 1400, 0.4, measure)
	expect(size * 0.4).toBeNear(12)
end)

-- 説明の幅の見積もり（文字の大きさ size で測った幅）。広めの見積もりは、全角を文字の大きさで数える（BattleStatus.textWidth）
local function hiroiHaba(text: string, size: number): number
	return BattleStatus.textWidth(text, size)
end

local function emHaba(text: string, size: number, zenkaku: number, hankaku: number, kuhaku: number): number
	local em = 0
	for _, code in utf8.codes(text) do
		if code == 32 then
			em += kuhaku
		elseif code < 128 then
			em += hankaku
		else
			em += zenkaku
		end
	end
	return em * size
end

-- 墨帯の説明の、画面の描画に合わせた見積もり。10/22 の Studio（main 6a4ebb0）で説明の太字（GothamBold。日本語は Roblox の
-- 太いゴシック）の幅を TextService と描画の TextBounds で測ると、全角1字は文字の大きさの 0.69〜0.75 倍で、一番広いのは 12px
-- （1字 9px。兵糧庫の短い一文の 27字が 242px）だった。全角 0.75 倍・半角 0.55 倍・空白 0.28 倍にする（ShosaiWaku.spec の
-- Studio に近い見積もりの全角 0.72 倍より少し広い）
local function byogaHaba(text: string, size: number): number
	return emHaba(text, size, 0.75, 0.55, 0.28)
end

-- 10/22 の Studio で測ったときの文。伏兵は、#113 の PM判断 2026-10-24 で待機の期限を撤廃して秒数を外す前の文（120 秒を入れた文）で
-- 測ったので、その文で見積もりと比べる。ほかは今の文（Hikei.describe・Hikei.tanbunOf）
local SOKUTEI_BUN: { [string]: { describe: string, tanbun: string } } = {
	Fukuhei = {
		describe = "足元に味方の部隊を120秒潜ませ、近づいた敵の部隊を奇襲して士気を下げる",
		tanbun = "足元に部隊を120秒潜ませ、近づく敵を奇襲する",
	},
}

local function sokuteiDescribe(id: string): string
	local bun = SOKUTEI_BUN[id]
	return if bun then bun.describe else Hikei.describe(id)
end

local function sokuteiTanbun(id: string): string
	local bun = SOKUTEI_BUN[id]
	return if bun then bun.tanbun else Hikei.tanbunOf(id)
end

test(
	"墨帯の説明の描画に合わせた見積もりは、10/22 の Studio で測った説明の幅より狭くない",
	function()
		-- 文字の大きさ 11〜17px の兵糧庫と伏兵の短い一文（11・12・15px は UIScale で縮めた描画の TextBounds も同じ幅）
		local ookisaGoto = {
			Hyoroko = { 216, 242, 244, 270, 295, 298, 324 },
			Fukuhei = { 177, 197, 200, 220, 241, 242, 265 },
		}
		for id, list in ookisaGoto do
			for index, width in list do
				expect(byogaHaba(sokuteiTanbun(id), 10 + index) >= width).toBe(true)
			end
		end
		-- 17px の8種の選択画面の全文と短い一文
		local zenbun = {
			Fukuhei = { 421, 265 },
			Rakuseki = { 439, 259 },
			Daikakei = { 312, 252 },
			Hyoroko = { 336, 324 },
			Bakuhawana = { 495, 267 },
			Chohatsu = { 267, 219 },
			Kishinka = { 295, 235 },
			Daikatsu = { 307, 247 },
		}
		for id, pair in zenbun do
			expect(byogaHaba(sokuteiDescribe(id), 17) >= pair[1]).toBe(true)
			expect(byogaHaba(sokuteiTanbun(id), 17) >= pair[2]).toBe(true)
		end
	end
)

-- 説明を幅 box に折り返したときの高さの見積もり（文字の大きさ size。1行の高さは文字の大きさ）。measure で測った幅で1字ずつ
-- 詰め、入らない字から次の行へ送る（日本語は字の間で折り返す）
local function oriTakasaOf(measure: (string, number) -> number): (string, number, number) -> number
	return function(text: string, size: number, box: number): number
		local gyo, x = 1, 0
		for _, code in utf8.codes(text) do
			local w = measure(utf8.char(code), size)
			if x + w > box + 1e-9 then
				gyo += 1
				x = 0
			end
			x += w
		end
		return gyo * size
	end
end

-- 秘計の帯の説明に出す文。発動の短い一文（選べる8種）と、実発火の文（伏兵の奇襲、爆破罠の爆発。拠点の表示名はプレースに
-- あるので、全角 8 字までの名前を入れた文と、名前の無い文）
local function setsumeiBun(): { string }
	local list = {}
	for _, id in Hikei.selectable() do
		table.insert(list, Hikei.tanbunOf(id))
	end
	for id, kind in HikeiHakka.KIND_OF do
		for _, name in { "", "砦", "風魔の本陣の門前" } do
			local moji = HikeiHakka.mojiOf({ hikei = id, kind = kind }, name)
			table.insert(list, (moji :: Sumiobi.HikeiMoji).setsumei)
		end
	end
	return list
end

test(
	"説明が1行に入れば今までどおり1行で帯を伸ばさず、読める下限でも入らなければ末尾を省かずに折り返して、説明の下をあけるだけ帯を下へ伸ばし、下が足りない分は上へ伸ばす",
	function()
		local h = Config.Sumiobi.Hikei
		local function measure(text: string, size: number): number
			return utf8.len(text) :: number * size
		end
		local takasaOf = oriTakasaOf(measure)
		-- 1行に入る
		local oki = Sumiobi.setsumeiOkiOf("兵站線が切れても孤立しない", 1050, 1, measure, takasaOf)
		expect(oki).toEqual({
			size = 17,
			box = 1050 * h.SetsumeiHaba - h.MeiX,
			orikaeshi = false,
			takasa = 17,
			nobi = 0,
			ue = 0,
			habuku = false,
		})
		-- 縮めれば1行に入る文も今までどおり（折り返さない）
		local size, box = Sumiobi.setsumeiSizeOf(string.rep("長", 40), 1050, 1, measure)
		oki = Sumiobi.setsumeiOkiOf(string.rep("長", 40), 1050, 1, measure, takasaOf)
		expect(oki).toEqual({
			size = size,
			box = box,
			orikaeshi = false,
			takasa = size,
			nobi = 0,
			ue = 0,
			habuku = false,
		})
		-- 倍率 0.4 の画面（下限は見本のピクセルで 30）で、欄 408 に 20 字（600）は入らないので 2 行。説明の下端 154 + 60 に
		-- SetsumeiShita を足した高さまで、帯の下端 192 を伸ばす
		oki = Sumiobi.setsumeiOkiOf(string.rep("長", 20), 800, 0.4, measure, takasaOf)
		expect(oki.size).toBeNear(30)
		expect(oki.box).toBeNear(800 * h.SetsumeiHaba - h.MeiX)
		expect(oki.orikaeshi).toBe(true)
		expect(oki.takasa).toBeNear(60)
		expect(oki.nobi).toBeNear(h.SetsumeiY + 60 + h.SetsumeiShita - h.Takasa)
		expect(oki.ue).toBe(0)
		expect(oki.habuku).toBe(false)
		-- 下へ伸ばせる高さがちょうど足りれば下へだけ伸ばして折り返し、足りなければ（上へ伸ばせる高さを渡さないか、上も足りなければ）
		-- 伸ばさずに今までどおり1行で末尾を省く
		local habuku = {
			size = oki.size,
			box = oki.box,
			orikaeshi = false,
			takasa = oki.size,
			nobi = 0,
			ue = 0,
			habuku = true,
		}
		local long = string.rep("長", 20)
		expect(Sumiobi.setsumeiOkiOf(long, 800, 0.4, measure, takasaOf, oki.nobi)).toEqual(oki)
		expect(Sumiobi.setsumeiOkiOf(long, 800, 0.4, measure, takasaOf, oki.nobi, 50)).toEqual(oki)
		expect(Sumiobi.setsumeiOkiOf(long, 800, 0.4, measure, takasaOf, oki.nobi - 1)).toEqual(habuku)
		expect(Sumiobi.setsumeiOkiOf(long, 800, 0.4, measure, takasaOf, oki.nobi - 10, 9)).toEqual(habuku)
		-- 下が足りない分だけ上へ伸ばす（伸ばす高さの合計・文字の大きさ・行数は変えない。#144 の PM判断 2026-11-13）。下へ伸ばせる
		-- 高さが無ければ、すべて上へ
		local ue = Sumiobi.setsumeiOkiOf(long, 800, 0.4, measure, takasaOf, oki.nobi - 10, 10)
		expect(ue.ue).toBeNear(10)
		ue.ue = 0
		expect(ue).toEqual(oki)
		expect(Sumiobi.setsumeiOkiOf(long, 800, 0.4, measure, takasaOf, 0, oki.nobi).ue).toBeNear(oki.nobi)
		-- 下へ伸ばせる高さが負（伸ばす前の帯の下端が、もう真下の部品に近すぎる）なら、その分も上へ寄せる（帯の下端が上がる。
		-- #144 の PM判断 2026-11-13 11:46）。上が足りなければ省く
		local age = Sumiobi.setsumeiOkiOf(long, 800, 0.4, measure, takasaOf, -5, oki.nobi + 5)
		expect(age.ue).toBeNear(oki.nobi + 5)
		expect(age.nobi).toBeNear(oki.nobi)
		expect(age.habuku).toBe(false)
		expect(Sumiobi.setsumeiOkiOf(long, 800, 0.4, measure, takasaOf, -5, oki.nobi + 4)).toEqual(habuku)
		-- 1行に入る文は、伸ばせる高さが無くても省かない
		expect(Sumiobi.setsumeiOkiOf("兵站線が切れても孤立しない", 1050, 1, measure, takasaOf, 0).habuku).toBe(
			false
		)
		-- 説明と、伸ばした帯の範囲（画面のピクセル）
		local okiba = { x = 0, y = 100, scale = 0.4, nagasa = 800 }
		expectRect(Sumiobi.setsumeiRectOf(okiba, oki), h.MeiX * 0.4, 100 + h.SetsumeiY * 0.4, oki.box * 0.4, 24)
		local obi = Sumiobi.obiOf("Hikei", okiba)
		expectRect(Sumiobi.nobiObiOf(okiba, oki.nobi), obi.x, obi.y, obi.width, obi.height + oki.nobi * 0.4)
		expectRect(Sumiobi.nobiObiOf(okiba, 0), obi.x, obi.y, obi.width, obi.height)
		-- 上へ 10 伸ばした帯は、上端と説明が 10（画面で 4px）上がり、高さは同じ
		oki.ue = 10
		expectRect(Sumiobi.setsumeiRectOf(okiba, oki), h.MeiX * 0.4, 100 + h.SetsumeiY * 0.4 - 4, oki.box * 0.4, 24)
		expectRect(Sumiobi.nobiObiOf(okiba, oki.nobi, oki.ue), obi.x, obi.y - 4, obi.width, obi.height + oki.nobi * 0.4)
		-- 上へ寄せた高さが伸ばした高さを超えれば、帯の下端も上がる
		local ageta = Sumiobi.nobiObiOf(okiba, oki.nobi, oki.nobi + 5)
		expect(ageta.y + ageta.height).toBeNear(obi.y + obi.height - 2)
	end
)

test(
	"タッチの配置が変わってから HaichiMachi 秒は帯を隠して待ち、途中でまた変われば数え直すので、切り替えの途中の仮の配置（0.06 秒後に整う）には置かない（#144 の PM判断 2026-11-13 15:46）",
	function()
		local machi = Config.Sumiobi.Hikei.HaichiMachi
		-- 変わっていなければ待たない。変わった瞬間から待ち、HaichiMachi 秒たてば整ったとする
		expect(Sumiobi.haichiMachiOf(nil)).toBe(false)
		expect(Sumiobi.haichiMachiOf(0)).toBe(true)
		expect(Sumiobi.haichiMachiOf(machi - 0.001)).toBe(true)
		expect(Sumiobi.haichiMachiOf(machi)).toBe(false)
		expect(Sumiobi.haichiMachiOf(10)).toBe(false)
		-- 実測の切り替え（0.80 秒に仮の配置、0.86 秒に整った配置。47ffbae の Studio）を 1/60 秒刻みでなぞる。変わるたびに
		-- 数え直す呼ぶ側と同じ数え方で、置き直すのは整った配置になってからの 1 度だけ
		local kawari = { 0.80, 0.86 }
		local kawattaAt: number? = nil
		local matteru = false
		local oita: { number } = {}
		local kakushita = 0
		for koma = 0, 120 do
			local now = koma / 60
			for _, at in kawari do
				if at <= now and (kawattaAt == nil or at > kawattaAt) then
					kawattaAt = at
				end
			end
			if Sumiobi.haichiMachiOf(if kawattaAt then now - kawattaAt else nil) then
				matteru = true
				kakushita += 1
			elseif matteru then
				matteru = false
				table.insert(oita, now)
			end
		end
		expect(#oita).toBe(1)
		expect(oita[1] >= 0.86 + machi).toBe(true)
		expect(oita[1] < 0.86 + machi + 1 / 60 + 1e-9).toBe(true)
		-- 隠す間は、仮の配置の 0.06 秒と待ちの HaichiMachi 秒（合わせて 0.25 秒より短い）
		expect(kakushita / 60 < 0.25).toBe(true)
		-- 仮の配置の間（実測 0.06 秒）より長く待つ
		expect(machi > 0.06 * 2).toBe(true)
	end
)

test(
	"秘計の帯は、操作ボタンの無い PC の配置では消え際に右へずれ、操作ボタンを出している配置（hikeiYokoNashiOf）では出始めから消えるまで右へ動かず、薄れ方と出始めの顔の入りは同じ（#144 の PM判断 2026-11-13 13:47）",
	function()
		local h = Config.Sumiobi.Hikei
		-- PC の配置。消え際の横ずれは 0 から Zure まで（つないだ帯も同じ）。出している間は 0
		local hold = Sumiobi.jikanOf("Hikei")
		local kieru = Config.DaiEnshutsu.Kieru
		local saidai = 0
		local kaoHidari = 0
		for i = 0, 2000 do
			local t = (hold + kieru) * i / 2000
			for _, jotai in { Sumiobi.hikeiJotaiOf(t, hold), HikeiHakka.tsunagiJotaiOf(t, hold, hold / 2) } do
				expect(jotai.zureX >= 0 and jotai.zureX <= Sumiobi.hikeiZureOf() + 1e-9).toBe(true)
				expect(jotai.kaoX <= Sumiobi.hikeiZureOf() + 1e-9).toBe(true)
				if t <= hold then
					expect(jotai.zureX).toBe(0)
				end
				saidai = math.max(saidai, jotai.zureX)
				-- 操作ボタンを出している配置。帯は動かず、顔は左から入るだけ（右へは出ない）。ほかの値は PC と同じ
				local moto = table.clone(jotai)
				local nashi = Sumiobi.hikeiYokoNashiOf(jotai)
				expect(jotai).toEqual(moto)
				expect(nashi.zureX).toBe(0)
				expect(nashi.kaoX).toBe(math.min(jotai.kaoX, 0))
				kaoHidari = math.min(kaoHidari, nashi.kaoX)
				moto.zureX, moto.kaoX = 0, nashi.kaoX
				expect(nashi).toEqual(moto)
			end
		end
		expect(Sumiobi.hikeiZureOf()).toBe(h.Zure)
		expect(saidai > h.Zure * 0.99).toBe(true)
		expect(kaoHidari).toBe(-h.KaoZure)
		-- 2026-11-13（816a678）の PC の見え方の値のまま（消え際の真ん中で、右へ Zure × easeOut(0.5)、濃さ 0.5）
		local naka = Sumiobi.hikeiJotaiOf(hold + kieru / 2, hold)
		expect(naka.zureX).toBeNear(h.Zure * Sumiobi.easeOut(0.5), 1e-9)
		expect(naka.kaoX).toBeNear(naka.zureX, 1e-9)
		expect(naka.koi).toBeNear(0.5, 1e-9)
	end
)

test(
	"秘計の帯の短い説明は、PC の窓とよく使うスマホ・タブレットの横画面では8種とも読める 12px 以上で1行に入り、ほかのタッチの配置でも末尾を切らない（入らなければ 2 行に折り返す）",
	function()
		local h = Config.Sumiobi.Hikei
		local minText = Config.SmallScreen.MinTextSize
		local failures = {}
		local orikaeshi = 0
		-- 置き場所 okiba に説明 text を出して、末尾を切るか 12px を下回るなら failures に足す。chijimenai なら縮めたときも足す。
		-- ichigyo なら折り返したときも足す。PC の窓は yochi（帯を下へ伸ばせる高さ）、タッチの配置は layout を渡す（置き方は
		-- touchSetsumeiOkiOf。伸ばせなければ末尾を省くので failures に足す）
		local function check(
			name: string,
			okiba: Sumiobi.Okiba,
			measure: (string, number) -> number,
			chijimenai: boolean,
			ichigyo: boolean,
			yochi: number?,
			layout: TouchLayout.Layout?
		)
			for _, id in Hikei.selectable() do
				local text = Hikei.tanbunOf(id)
				local oki = if layout
					then (Sumiobi.touchSetsumeiOkiOf(text, okiba, layout, nil, measure, oriTakasaOf(measure)))
					else Sumiobi.setsumeiOkiOf(
						text,
						okiba.nagasa,
						okiba.scale,
						measure,
						oriTakasaOf(measure),
						yochi
					)
				if oki.habuku then
					table.insert(failures, `{name}: {text} の末尾を省く`)
				elseif oki.orikaeshi then
					orikaeshi += 1
					if ichigyo then
						table.insert(failures, `{name}: {text} を折り返す`)
					elseif oki.takasa > oki.size * 2 + 1e-6 then
						table.insert(failures, `{name}: {text} が 2 行に入らない`)
					end
				elseif measure(text, oki.size) > oki.box + 1e-6 then
					table.insert(failures, `{name}: {text} の末尾を切る`)
				end
				if oki.size * okiba.scale < minText - 1e-6 then
					table.insert(failures, `{name}: {text} が 12px より小さい`)
				end
				if chijimenai and oki.size < math.max(h.SetsumeiSize, minText / okiba.scale) - 1e-6 then
					table.insert(failures, `{name}: {text} を縮める`)
				end
			end
		end
		-- PC の窓（右下の秘計の枚 0〜3 枚）は、広めの見積もりでも縮めずに入る
		for count = 0, 3 do
			for width = 800, 2600, 40 do
				for height = 500, 1440, 20 do
					if width < height then
						continue
					end
					local okiba = Sumiobi.pcOkibaOf("Hikei", width, height, count)
					if okiba then
						local yochi = Sumiobi.pcNobiYochiOf(okiba, width, height, count)
						check(`PC {width}x{height} 枚{count}`, okiba, hiroiHaba, true, true, yochi)
					end
				end
			end
		end
		-- よく使うスマホとタブレットの横画面のタッチの配置は、描画に合わせた見積もりで8種とも1行に入る
		for _, size in
			{
				{ 560, 285 },
				{ 640, 360 },
				{ 667, 317 },
				{ 667, 375 },
				{ 736, 414 },
				{ 800, 360 },
				{ 812, 375 },
				{ 844, 390 },
				{ 852, 393 },
				{ 896, 414 },
				{ 915, 412 },
				{ 932, 430 },
				{ 1024, 768 },
				{ 1180, 820 },
				{ 1366, 1024 },
			}
		do
			local layout = TouchLayout.compute(size[1], size[2])
			local okiba = Sumiobi.touchOkibaOf("Hikei", layout) :: Sumiobi.Okiba
			check(`タッチ {size[1]}x{size[2]}`, okiba, byogaHaba, false, true, nil, layout)
		end
		-- 横長の 560x240〜2600x1100 のどのタッチの配置も、描画に合わせた見積もりで8種とも末尾を切らない。ガードを通常攻撃の
		-- すぐ上へ移した（#144 の PM判断 2026-11-12）ので、帯の右にガードが来る 4:3 に近い小さい画面などで帯が短くなり、
		-- 兵糧庫（27字）と爆破罠の説明が1行に入らない。前は欄を超える字数の上限（3 字、のち 5 字）で許していたが、
		-- 許さずに 2 行に折り返す（#144 の PM判断 2026-11-12「spec の許容文字数を増やしたことで合格としない」）。
		-- 端末の判断（スマホ・タブレット）を渡した配置と、ボタン・会話の枠との比較は下の「折り返した説明」の test
		for width = 560, 2600, 40 do
			for height = 240, 1100, 20 do
				if width < height then
					continue
				end
				local layout = TouchLayout.compute(width, height)
				local okiba = Sumiobi.touchOkibaOf("Hikei", layout)
				if okiba then
					check(`タッチ {width}x{height}`, okiba, byogaHaba, false, false, nil, layout)
				end
			end
		end
		expect(failures).toEqual({})
		-- 折り返す画面がある（この刻みで調べられている）
		expect(orikaeshi > 0).toBe(true)
	end
)

-- 帯と顔（秘計）か箱（節目）の範囲（画面のピクセル）
local function partsOf(shurui: Sumiobi.Shurui, okiba: Sumiobi.Okiba): { Rect }
	if shurui == "Fushime" then
		return { Sumiobi.hakoOf(shurui, okiba) }
	end
	local h = Config.Sumiobi.Hikei
	return {
		Sumiobi.obiOf(shurui, okiba),
		{
			x = okiba.x + h.KaoX * okiba.scale,
			y = okiba.y,
			width = h.KaoSize * okiba.scale,
			height = h.Takasa * okiba.scale,
		},
	}
end

-- r を倍率 s で縮めた範囲（設計の大きさから画面のピクセルへ）
local function scaled(r: Rect, s: number): Rect
	return { x = r.x * s, y = r.y * s, width = r.width * s, height = r.height * s }
end

test(
	"PC の窓では、戦況・左下の体力の枠・右下の撃破と秘計の枚と間をあけ、画面の高さの 55% より下へ出さない",
	function()
		local failures = {}
		for _, count in { 0, 3 } do
			for width = 800, 2600, 60 do
				for height = 500, 1440, 20 do
					if width < height then
						continue
					end
					local obstacles = Sumiobi.pcObstaclesOf(width, height, count)
					for _, shurui in { "Fushime", "Hikei" } :: { Sumiobi.Shurui } do
						local okiba = Sumiobi.pcOkibaOf(shurui, width, height, count, 3)
						if not okiba then
							table.insert(failures, `{width}x{height} {shurui}: 置けない`)
							continue
						end
						local hako = Sumiobi.hakoOf(shurui, okiba)
						if hako.y + hako.height > height * Config.Sumiobi.Soko + 1e-6 or hako.y < 0 then
							table.insert(failures, `{width}x{height} {shurui}: 高さの外`)
						end
						for _, part in partsOf(shurui, okiba) do
							for _, o in obstacles do
								if TouchLayout.overlaps(part, o, Config.SmallScreen.Gap - 1e-6) then
									table.insert(failures, `{width}x{height} {shurui}: 部品に重なる`)
								end
							end
						end
					end
				end
			end
		end
		expect(failures).toEqual({})
	end
)

test(
	"タッチの配置では、操作ボタン・ジャンプボタン・秘計の枚・撃破・戦況・体力の枠に掛からず、大きい文字は 16px 以上で、横長の 560x240〜2600x1100 のどの画面にも置ける",
	function()
		local failures = {}
		local placed = { Fushime = 0, Hikei = 0 }
		local all = 0
		for width = 560, 2600, 40 do
			for height = 240, 1100, 20 do
				if width < height then
					continue
				end
				all += 1
				local layout = TouchLayout.compute(width, height)
				local obstacles = Sumiobi.touchObstaclesOf(layout)
				for _, shurui in { "Fushime", "Hikei" } :: { Sumiobi.Shurui } do
					local okiba = Sumiobi.touchOkibaOf(shurui, layout, 3)
					if not okiba then
						continue
					end
					placed[shurui] += 1
					local hako = Sumiobi.hakoOf(shurui, okiba)
					if hako.y < 0 or hako.y + hako.height > height * Config.Sumiobi.Soko + 1e-6 then
						table.insert(failures, `{width}x{height} {shurui}: 高さの外`)
					end
					if hako.x < 0 or hako.x + hako.width > width + 1e-6 then
						table.insert(failures, `{width}x{height} {shurui}: 横の外`)
					end
					if Sumiobi.mojiSizeOf(shurui) * okiba.scale < Config.Sumiobi.TouchMojiMin - 1e-6 then
						table.insert(failures, `{width}x{height} {shurui}: 文字が小さい`)
					end
					for _, part in partsOf(shurui, okiba) do
						for _, o in obstacles do
							if
								TouchLayout.overlaps(
									part,
									scaled(o, layout.scale),
									Config.TouchControls.Gap * layout.scale - 1e-6
								)
							then
								table.insert(failures, `{width}x{height} {shurui}: 部品に重なる`)
							end
						end
					end
					-- 100ごと・500ごとの帯は千人撃破の箱の中
					if shurui == "Fushime" then
						for kaku = 1, 2 do
							local small =
								Sumiobi.hakoOf(shurui, Sumiobi.touchOkibaOf(shurui, layout, kaku) :: Sumiobi.Okiba)
							if
								small.x < hako.x - 1e-6
								or small.y < hako.y - 1e-6
								or small.x + small.width > hako.x + hako.width + 1e-6
								or small.y + small.height > hako.y + hako.height + 1e-6
							then
								table.insert(
									failures,
									`{width}x{height} 節目 {kaku}: 千人撃破の箱からはみ出す`
								)
							end
						end
					end
				end
			end
		end
		expect(failures).toEqual({})
		-- どの画面にも置ける（置けない画面では、呼ぶ側は今までどおり端に縮める）
		expect(placed.Fushime).toBe(all)
		expect(placed.Hikei).toBe(all)
		-- よく使うスマホの横画面には置ける
		for _, size in { { 667, 375 }, { 667, 317 }, { 844, 390 }, { 932, 430 }, { 560, 285 }, { 560, 240 } } do
			local layout = TouchLayout.compute(size[1], size[2])
			expect(Sumiobi.touchOkibaOf("Fushime", layout, 3) ~= nil).toBe(true)
			expect(Sumiobi.touchOkibaOf("Hikei", layout) ~= nil).toBe(true)
		end
	end
)

test(
	"タッチの配置の秘計の帯は、左上の秘計の枚の下に置き、画面の左端から出す",
	function()
		local layout = TouchLayout.compute(667, 375)
		local okiba = Sumiobi.touchOkibaOf("Hikei", layout) :: Sumiobi.Okiba
		expect(okiba.x).toBe(0)
		local cardBottom = 0
		for _, card in layout.hikei do
			cardBottom = math.max(cardBottom, card.y + card.height)
		end
		expect(okiba.y >= (cardBottom + Config.TouchControls.Gap) * layout.scale - 1e-6).toBe(true)
		-- 帯の名前は 16px 以上（667×375 では見本の 76px が約 34px）
		expect(Sumiobi.mojiSizeOf("Hikei") * okiba.scale >= 30).toBe(true)
	end
)

test(
	"節目の墨の払いの形は、見本の SVG の道筋を縦に切った並びで、すき間なく左の丸い端から右の尖った先まで覆う",
	function()
		local katachi = Sumiobi.fushimeKatachiOf()
		expect(katachi[1].x).toBe(0)
		local last = katachi[#katachi]
		expect(last.x + last.width).toBeNear(Sumiobi.OBI_SVG_HABA)
		local thickest, thickestX = 0, 0
		for index, kiri in katachi do
			if index > 1 then
				local prev = katachi[index - 1]
				expect(kiri.x).toBeNear(prev.x + prev.width)
			end
			expect(kiri.bottom > kiri.top).toBe(true)
			-- 見本の SVG の高さ 130 の中
			expect(kiri.top >= 0 and kiri.bottom <= 130).toBe(true)
			if kiri.bottom - kiri.top > thickest then
				thickest, thickestX = kiri.bottom - kiri.top, kiri.x
			end
		end
		-- 一番太いのは左寄りの胴（見本の道筋で約 60）、両端は細い
		expect(thickest > 55 and thickest < 62).toBe(true)
		expect(thickestX > 200 and thickestX < 500).toBe(true)
		expect(katachi[1].bottom - katachi[1].top < 20).toBe(true)
		expect(last.bottom - last.top < 15).toBe(true)
		-- 金の細線は見本の両端（12,68 と 1088,50）をつなぐ
		local kin = Sumiobi.fushimeKinSenOf(8)
		expect(#kin).toBe(8)
		expect(kin[1][1]).toBeNear(12)
		expect(kin[1][2]).toBeNear(68)
		expect(kin[8][3]).toBeNear(1088)
		expect(kin[8][4]).toBeNear(50)
	end
)

-- 秘計の帯の名前の段に並べる文（8種の秘計と、伏兵・爆破罠の実発火）の、名前の欄の幅と札の幅（見本のピクセル）。幅は全角を
-- 文字の大きさで数える見積もり（BattleStatus.textWidth）に、SumiobiHyoji の名前の縁取り（RINKAKU 2）と札の内側の余白
-- （FUDA_YOKO 7）の両側を足す
local function meiDanHabaOf(): { { meiHaba: number, fudaHaba: number } }
	local h = Config.Sumiobi.Hikei
	local list = {}
	local function add(mei: string, fuda: string)
		table.insert(list, {
			meiHaba = BattleStatus.textWidth(mei, h.MeiSize) + 2 * 2,
			fudaHaba = BattleStatus.textWidth(fuda, h.FudaSize) + 7 * 2,
		})
	end
	for _, id in Hikei.selectable() do
		local moji = Sumiobi.hikeiMojiOf(id) :: Sumiobi.HikeiMoji
		add(moji.mei, moji.fuda :: string)
	end
	for id, kind in HikeiHakka.KIND_OF do
		add(HikeiHakka.MEI[kind], (Hikei.get(id) :: Hikei.Definition).displayName)
	end
	return list
end

test(
	"秘計の帯の名前の段は、印・名前・札を前と同じ位置に Kan ずつあけて並べ、切り抜きを印の左と札の右の外へ広げる",
	function()
		local h = Config.Sumiobi.Hikei
		for _, s in { 0.25, 0.5, 0.921, 1, 1.5, 2 } do
			local dan = Sumiobi.meiDanOf(232, 40, s)
			-- 名前の段の左端（MeiX）からの位置は、前と同じ（印 0、名前は印と Kan の後、札は名前と Kan の後）
			expect(dan.kiriX + dan.inX).toBeNear(0)
			expect(dan.kiriX + dan.meiX).toBeNear(h.InHaba + h.Kan)
			expect(dan.kiriX + (dan.fudaX :: number)).toBeNear(h.InHaba + h.Kan + 232 + h.Kan)
			-- 切り抜きは印の左の縁と札の右の縁の外まで（縁の太さより広い）
			expect(-dan.kiriX > Sumiobi.IN_FUCHI).toBe(true)
			local migi = dan.kiriHaba - ((dan.fudaX :: number) + 40)
			expect(migi > Sumiobi.FUDA_FUCHI).toBe(true)
			-- 余白は画面で数ピクセル（見えない余白で、名前の段が左から現れる速さはほとんど変わらない）
			expect(-dan.kiriX * s <= 6 + 1e-9).toBe(true)
			expect(migi * s <= 6 + 1e-9).toBe(true)
		end
		-- 札の無い秘計は、名前の右端の外まで
		local nashi = Sumiobi.meiDanOf(232, nil, 1)
		expect(nashi.fudaX).toBe(nil)
		expect(nashi.kiriHaba > nashi.meiX + 232).toBe(true)
	end
)

-- 画面のピクセルへの丸め（左端と幅を別々に四捨五入する）。左端と右端
local function marume(left: number, width: number): (number, number)
	local l = math.floor(left + 0.5)
	return l, l + math.floor(width + 0.5)
end

-- 名前の段 dan（札の幅 fudaHaba）を倍率 s で画面の x0 から描いたとき、切り抜きで欠ける縁（"左" は朱の印の左の縁、"右" は
-- 札の右の縁）。縁は枠の外へ太さの分を描き、端のピクセルに少しでも掛かれば描く。切り抜きは端を画面のピクセルへ丸める。
-- 部品を画面のピクセルへ丸めてから描く場合と丸めない場合、縁の太さが UIScale で縮む場合と縮まない場合を、それぞれ数える
local function kakeruFuchiOf(dan: Sumiobi.MeiDan, fudaHaba: number, s: number, x0: number): { string }
	local h = Config.Sumiobi.Hikei
	local kiri = x0 + (h.MeiX + dan.kiriX) * s
	local fudaX = dan.fudaX :: number
	local kakeru = {}
	for _, marumeru in { true, false } do
		local kiriL, kiriR, inL, fudaR
		if marumeru then
			kiriL, kiriR = marume(kiri, dan.kiriHaba * s)
			inL = marume(kiri + dan.inX * s, h.InHaba * s)
			local _, right = marume(kiri + fudaX * s, fudaHaba * s)
			fudaR = right
		else
			kiriL, kiriR = math.floor(kiri + 0.5), math.floor(kiri + dan.kiriHaba * s + 0.5)
			inL, fudaR = kiri + dan.inX * s, kiri + (fudaX + fudaHaba) * s
		end
		for _, chijimu in { true, false } do
			local inFuchi = if chijimu then Sumiobi.IN_FUCHI * s else Sumiobi.IN_FUCHI
			local fudaFuchi = if chijimu then Sumiobi.FUDA_FUCHI * s else Sumiobi.FUDA_FUCHI
			if math.floor(inL - inFuchi + 1e-9) < kiriL then
				table.insert(kakeru, "左")
			end
			if math.ceil(fudaR + fudaFuchi - 1e-9) > kiriR then
				table.insert(kakeru, "右")
			end
		end
	end
	return kakeru
end

test(
	"名前の段の切り抜きは、画面のピクセルへ丸めても朱の印の左の縁と系統の札の右の縁を切らない（前の切り抜きは切った）",
	function()
		local h = Config.Sumiobi.Hikei
		local habaList = meiDanHabaOf()
		expect(#habaList).toBe(#Hikei.selectable() + 2)
		-- 倍率 0.2〜2（PC の窓とタッチの配置の帯の倍率を含む）と、画面の 1 ピクセルの中のずれ
		local failures = {}
		for step = 0, 360 do
			local s = 0.2 + step * 0.005
			for zure = 0, 19 do
				for _, haba in habaList do
					local dan = Sumiobi.meiDanOf(haba.meiHaba, haba.fudaHaba, s)
					local kakeru = kakeruFuchiOf(dan, haba.fudaHaba, s, zure / 20)
					if #kakeru > 0 and #failures < 10 then
						table.insert(failures, `倍率 {s} ずれ {zure / 20}: {table.concat(kakeru, "・")}`)
					end
				end
			end
		end
		expect(failures).toEqual({})
		-- 前の切り抜き（印の左に余白なし、札の右に見本の 1 ピクセル）は、10/22 の Studio の窓 1179×819（帯の倍率 0.921）で、
		-- 印の左の縁がいつも切れ、札の右の縁も画面のずれによって切れた
		local hidari, migi, kazu = 0, 0, 0
		for zure = 0, 19 do
			for _, haba in habaList do
				local fudaX = h.InHaba + h.Kan + haba.meiHaba + h.Kan
				local mae: Sumiobi.MeiDan = {
					kiriX = 0,
					kiriHaba = fudaX + haba.fudaHaba + 1,
					inX = 0,
					meiX = h.InHaba + h.Kan,
					fudaX = fudaX,
				}
				local kakeru = kakeruFuchiOf(mae, haba.fudaHaba, 0.921, zure / 20)
				kazu += 1
				if table.find(kakeru, "左") then
					hidari += 1
				end
				if table.find(kakeru, "右") then
					migi += 1
				end
			end
		end
		expect(hidari).toBe(kazu)
		expect(migi > 0).toBe(true)
	end
)

test(
	"墨帯の表示は、印と札の縁の太さと名前の段の並べ方を Sumiobi から使う（設置・実発火・自分の発動の帯は同じ並べ方）",
	function()
		local source = testkit.readFile("src/client/SumiobiHyoji.luau") :: string
		expect(source ~= nil).toBe(true)
		for _, line in
			{
				"Thickness = Sumiobi.IN_FUCHI,",
				"Thickness = Sumiobi.FUDA_FUCHI,",
				"local dan = Sumiobi.meiDanOf(meiHaba, fudaHaba, okiba.scale)",
				"g.meiClip.Position = UDim2.fromOffset(H.MeiX + dan.kiriX, H.MeiY - oki.ue)",
				"g.inFrame.Position = UDim2.fromOffset(dan.inX, (H.MeiTakasa - H.InTakasa) / 2)",
				"return dan.kiriHaba",
			}
		do
			if not string.find(source, line, 1, true) then
				error(`SumiobiHyoji.luau に「{line}」が無い`)
			end
		end
		-- 名前の段の切り抜きの幅は layoutHikei の戻り値だけから決める（自分の秘計の帯・実発火の帯・つなぎ・会話の枠を避ける
		-- 置き直し・操作ボタンが出た／消えたときの置き直しの5か所）
		local _, count = string.gsub(source, "layoutHikei%(g, [%w%.]+, moji%)", "")
		expect(count).toBe(5)
		expect(string.find(source, "fudaWidth + 1", 1, true)).toBe(nil)
	end
)

-- 画面の上部の会話の枠（KaiwaWaku。#125 の PM判断 2026-11-10 18:03「会話は墨帯などと重ねない」）を出している間の置き場所。
-- 枠は顔のある話者の、本文 gyo 行の高さ（KaiwaMado と同じ材料から。左上の秘計の枚は 3 枚）
local HASHI = 24
local function pcKaiwaOf(width: number, height: number, gyo: number): Rect
	local screens = TouchLayout.pcScreensOf(width, height, 3)
	local waku = KaiwaWaku.kihonOf({
		width = width,
		height = height,
		jokyo = screens.BattleStatus,
		minimap = screens.Minimap,
		hashi = HASHI,
	})
	local honbun = math.ceil(waku.moji * Config.KaiwaWaku.GyoTakasa) * gyo
	return KaiwaWaku.rectOf(waku, KaiwaWaku.takasaOf(waku, honbun, waku.moji, true))
end
-- mai は持ち込んだ秘計の枚の数（省くと 3 枚。KaiwaMado は、左上の撃破数と、持ち込んだ数だけの枚を囲む範囲を避ける。枚が
-- 少ないと、枠は左上の部品の下でなく右に置かれることがある）
local function touchKaiwaOf(layout: TouchLayout.Layout, gyo: number, mai: number?): Rect
	local k = layout.scale
	local screens = TouchLayout.screensOf(layout.width, layout.height, nil, k)
	local hidari = screens.Gekihasu
	local migi, shita = hidari.x + hidari.width, hidari.y + hidari.height
	for slot = 1, math.min(mai or #layout.hikei, #layout.hikei) do
		local each = layout.hikei[slot]
		migi = math.max(migi, each.x + each.width)
		shita = math.max(shita, each.y + each.height)
	end
	local waku = KaiwaWaku.kihonOf({
		width = layout.width * k,
		height = layout.height * k,
		jokyo = scaled(screens.BattleStatus, k),
		minimap = scaled(screens.Minimap, k),
		hidariue = scaled({ x = hidari.x, y = hidari.y, width = migi - hidari.x, height = shita - hidari.y }, k),
		hashi = HASHI * k,
	})
	local honbun = math.ceil(waku.moji * Config.KaiwaWaku.GyoTakasa) * gyo
	return KaiwaWaku.rectOf(waku, KaiwaWaku.takasaOf(waku, honbun, waku.moji, true))
end

-- 枠を避けた置き場所 okiba を確かめる。枠と間をあけ、箱は画面の中で Soko より下へ出ず、大きい文字は下限以上
local function kaiwaShippai(
	shurui: Sumiobi.Shurui,
	okiba: Sumiobi.Okiba,
	kaiwa: Rect,
	width: number,
	height: number,
	gap: number
): string?
	local hako = Sumiobi.hakoOf(shurui, okiba)
	if hako.y < 0 or hako.y + hako.height > height * Config.Sumiobi.Soko + 1e-6 then
		return "高さの外"
	end
	if hako.x < 0 or hako.x + hako.width > width + 1e-6 then
		return "横の外"
	end
	if Sumiobi.mojiSizeOf(shurui) * okiba.scale < Config.Sumiobi.TouchMojiMin - 1e-6 then
		return "文字が小さい"
	end
	for _, part in partsOf(shurui, okiba) do
		if TouchLayout.overlaps(part, kaiwa, gap - 1e-6) then
			return "会話の枠に重なる"
		end
	end
	if Sumiobi.kaiwaKakaruOf(shurui, okiba, kaiwa) then
		return "kaiwaKakaruOf が掛かると答える"
	end
	return nil
end

test(
	"会話の枠を出していないか、帯に掛からない所の枠なら、帯の置き場所は枠の無いときと同じ（常時は動かさない）",
	function()
		for _, shurui in { "Fushime", "Hikei" } :: { Sumiobi.Shurui } do
			for _, size in { { 1179, 761 }, { 986, 681 }, { 1920, 1022 } } do
				local width, height = size[1], size[2]
				local moto = Sumiobi.pcOkibaOf(shurui, width, height, 3, 3) :: Sumiobi.Okiba
				expect(Sumiobi.pcOkibaOf(shurui, width, height, 3, 3, nil)).toEqual(moto)
				-- 画面の下のほうの枠は帯に掛からない
				local shita = { x = 24, y = height * 0.7, width = width * 0.7, height = 100 }
				expect(Sumiobi.pcOkibaOf(shurui, width, height, 3, 3, shita)).toEqual(moto)
				expect(Sumiobi.kaiwaKakaruOf(shurui, moto, nil)).toBe(false)
				expect(Sumiobi.kaiwaKakaruOf(shurui, moto, shita)).toBe(false)
				expect(Sumiobi.kaiwaOshiOf(shurui, moto, moto)).toBe(0)
			end
			for _, c in { { 724, 354, true, false }, { 986, 681, false, true } } do
				local layout = TouchLayout.compute(c[1], c[2], nil, c[3], c[4])
				local moto = Sumiobi.touchOkibaOf(shurui, layout, 3) :: Sumiobi.Okiba
				expect(Sumiobi.touchOkibaOf(shurui, layout, 3, nil)).toEqual(moto)
				local shita = { x = 24, y = c[2] * 0.7, width = c[1] * 0.7, height = 60 }
				expect(Sumiobi.touchOkibaOf(shurui, layout, 3, shita)).toEqual(moto)
			end
		end
	end
)

test(
	"PC の窓（1179×761・986×681）で会話の枠を出している間は、帯は枠の下へ寄り、画面の高さの 55% より下へ出ず、縮まない（本文 2〜3 行）",
	function()
		-- { 幅, 高さ, 行, 節目の帯の上端と下端と寄った高さ, 秘計の帯の上端と下端と寄った高さ }
		for _, c in
			{
				-- 会話の枠を低くした後の値（KaiwaWaku 節の MotoBai 0.78。#159 の本人の決定 2026-11-24）。前は順に
				-- 159・279・19・207・325・55 / 190・310・50・238・356・86 / 205・305・77・245・344・105。
				-- 1179×761 の 2 行の枠は低くなって節目の帯に掛からなくなり、節目の帯は寄せない（寄った高さ 0）
				{ 1179, 761, 2, 140, 259, 0, 183, 301, 31 },
				{ 1179, 761, 3, 160, 280, 20, 208, 326, 56 },
				{ 986, 681, 2, 180, 280, 52, 220, 319, 80 },
			}
		do
			local width, height = c[1], c[2]
			local kaiwa = pcKaiwaOf(width, height, c[3])
			for index, shurui in { "Fushime", "Hikei" } :: { Sumiobi.Shurui } do
				local moto = Sumiobi.pcOkibaOf(shurui, width, height, 3, 3) :: Sumiobi.Okiba
				local at = 4 + (index - 1) * 3
				-- 枠の無いときの置き場所が枠に掛かる組は、寄せないと重なる。掛からない組（寄った高さ 0）は元の場所のまま
				local kakaru = c[at + 2] > 0
				expect(Sumiobi.kaiwaKakaruOf(shurui, moto, kaiwa)).toBe(kakaru)
				local okiba = Sumiobi.pcOkibaOf(shurui, width, height, 3, 3, kaiwa) :: Sumiobi.Okiba
				expect(kaiwaShippai(shurui, okiba, kaiwa, width, height, Config.SmallScreen.Gap)).toBe(nil)
				expect(okiba.scale).toBeNear(moto.scale, 1e-9)
				local obi = Sumiobi.obiOf(shurui, okiba)
				expect(obi.y).toBeNear(c[at], 1)
				expect(obi.y + obi.height).toBeNear(c[at + 1], 1)
				expect(Sumiobi.kaiwaOshiOf(shurui, okiba, moto)).toBeNear(c[at + 2], 1)
				if kakaru then
					-- 枠の下に Gap あけて箱を置く
					expect(Sumiobi.hakoOf(shurui, okiba).y).toBeNear(
						kaiwa.y + kaiwa.height + Config.SmallScreen.Gap,
						1e-6
					)
				else
					expect(okiba).toEqual(moto)
				end
			end
		end
	end
)

test(
	"タッチの配置で会話の枠を出している間は、画面のピクセルの枠を設計の大きさに直して避ける（模擬 986×681 は枠の下、模擬 724×354 は縮めて枠の下か枚の下）",
	function()
		-- { 幅, 高さ, スマホ, タブレット, 行, 節目の倍率と大きい文字, 秘計の倍率と大きい文字 }
		for _, c in
			{
				{ 986, 681, false, true, 2, 0.770, 73.9, 0.770, 58.5 },
				{ 986, 681, false, true, 3, 0.770, 73.9, 0.770, 58.5 },
				{ 724, 354, true, false, 2, 0.393, 37.8, 0.418, 31.8 },
				{ 724, 354, true, false, 3, 0.246, 23.6, 0.295, 22.4 },
			}
		do
			local width, height = c[1], c[2]
			local layout = TouchLayout.compute(width, height, nil, c[3], c[4])
			local kaiwa = touchKaiwaOf(layout, c[5])
			local gap = Config.TouchControls.Gap * layout.scale
			for index, shurui in { "Fushime", "Hikei" } :: { Sumiobi.Shurui } do
				local okiba = Sumiobi.touchOkibaOf(shurui, layout, 3, kaiwa) :: Sumiobi.Okiba
				expect(okiba ~= nil).toBe(true)
				expect(kaiwaShippai(shurui, okiba, kaiwa, width, height, gap)).toBe(nil)
				local at = 6 + (index - 1) * 2
				expect(okiba.scale).toBeNear(c[at], 0.002)
				expect(Sumiobi.mojiSizeOf(shurui) * okiba.scale).toBeNear(c[at + 1], 0.2)
				-- ほかの部品とも今までどおり間をあける
				for _, part in partsOf(shurui, okiba) do
					for _, o in Sumiobi.touchObstaclesOf(layout) do
						expect(TouchLayout.overlaps(part, scaled(o, layout.scale), gap - 1e-6)).toBe(false)
					end
				end
			end
		end
		-- 模擬 986×681 の節目は、枠の下に Gap あけて箱を置く（2 行の枠で帯の上端が 45 下へ寄る。枠を低くする前は 70）
		local layout = TouchLayout.compute(986, 681, nil, false, true)
		local kaiwa = touchKaiwaOf(layout, 2)
		local moto = Sumiobi.touchOkibaOf("Fushime", layout, 3) :: Sumiobi.Okiba
		local okiba = Sumiobi.touchOkibaOf("Fushime", layout, 3, kaiwa) :: Sumiobi.Okiba
		expect(Sumiobi.hakoOf("Fushime", okiba).y).toBeNear(
			kaiwa.y + kaiwa.height + Config.TouchControls.Gap * layout.scale,
			1e-6
		)
		expect(Sumiobi.kaiwaOshiOf("Fushime", okiba, moto)).toBeNear(45, 1)
	end
)

test(
	"どの大きさの画面でも、本文 2〜6 行の会話の枠を出している間の帯は、置けないか、枠にもほかの部品にも掛からず 55% より下へ出ない",
	function()
		local failures = {}
		for width = 800, 2600, 180 do
			for height = 500, 1440, 94 do
				if width < height then
					continue
				end
				local obstacles = Sumiobi.pcObstaclesOf(width, height, 3)
				for gyo = 2, 6 do
					local kaiwa = pcKaiwaOf(width, height, gyo)
					for _, shurui in { "Fushime", "Hikei" } :: { Sumiobi.Shurui } do
						local okiba = Sumiobi.pcOkibaOf(shurui, width, height, 3, 3, kaiwa)
						if not okiba then
							continue
						end
						local shippai = kaiwaShippai(shurui, okiba, kaiwa, width, height, Config.SmallScreen.Gap)
						if shippai then
							table.insert(failures, `PC {width}x{height} {gyo}行 {shurui}: {shippai}`)
						end
						for _, part in partsOf(shurui, okiba) do
							for _, o in obstacles do
								if TouchLayout.overlaps(part, o, Config.SmallScreen.Gap - 1e-6) then
									table.insert(failures, `PC {width}x{height} {gyo}行 {shurui}: 部品に重なる`)
								end
							end
						end
					end
				end
			end
		end
		for width = 560, 2600, 120 do
			for height = 240, 1100, 58 do
				if width < height then
					continue
				end
				local layout = TouchLayout.compute(width, height)
				local gap = Config.TouchControls.Gap * layout.scale
				local obstacles = Sumiobi.touchObstaclesOf(layout)
				for gyo = 2, 6 do
					local kaiwa = touchKaiwaOf(layout, gyo)
					for _, shurui in { "Fushime", "Hikei" } :: { Sumiobi.Shurui } do
						local okiba = Sumiobi.touchOkibaOf(shurui, layout, 3, kaiwa)
						if not okiba then
							continue
						end
						local shippai = kaiwaShippai(shurui, okiba, kaiwa, width, height, gap)
						if shippai then
							table.insert(failures, `タッチ {width}x{height} {gyo}行 {shurui}: {shippai}`)
						end
						for _, part in partsOf(shurui, okiba) do
							for _, o in obstacles do
								if TouchLayout.overlaps(part, scaled(o, layout.scale), gap - 1e-6) then
									table.insert(
										failures,
										`タッチ {width}x{height} {gyo}行 {shurui}: 部品に重なる`
									)
								end
							end
						end
					end
				end
			end
		end
		expect(failures).toEqual({})
	end
)

-- スマホの小さい画面のタッチの配置の会話の枠（右上の Ue か、戦況の帯の下の Yoko。置けなければ今までの置き方。KaiwaMado と
-- 同じ材料から。トップバーは 58）。右上のスキップのボタンを出すのは勝利の会話の間（タッチの配置を出していない）だけなので、
-- スキップのボタンは無い
local function sumahoKaiwaOf(layout: TouchLayout.Layout, mai: number?): Rect
	local k = layout.scale
	local screens = TouchLayout.screensOf(layout.width, layout.height, nil, k)
	local hidari = screens.Gekihasu
	local migi, shita = hidari.x + hidari.width, hidari.y + hidari.height
	for slot = 1, math.min(mai or #layout.hikei, #layout.hikei) do
		local each = layout.hikei[slot]
		migi = math.max(migi, each.x + each.width)
		shita = math.max(shita, each.y + each.height)
	end
	local fuda = layout.koteiFuda
	local waku = KaiwaWaku.kihonOf({
		width = layout.width * k,
		height = layout.height * k,
		jokyo = scaled(screens.BattleStatus, k),
		minimap = scaled(screens.Minimap, k),
		hidariue = scaled({ x = hidari.x, y = hidari.y, width = migi - hidari.x, height = shita - hidari.y }, k),
		hashi = HASHI * k,
		sumaho = true,
		topbar = { height = 58, left = 0, right = layout.width * k },
		yokeru = if fuda then { scaled(fuda, k) } else nil,
	})
	local honbun = math.ceil(waku.moji * Config.KaiwaWaku.GyoTakasa) * 2
	return KaiwaWaku.rectOf(waku, KaiwaWaku.takasaOf(waku, honbun, waku.moji, true))
end

-- 部品の範囲を、実際の画面の整数のピクセルへ外側に丸める（左上は切り下げ、右下は切り上げ）。操作ボタンは左上が整数へ
-- 切り下がって出る（560x465 の Studio の実測）ので、帯との間は丸めた範囲で確かめる
local function sotoOf(o: Rect): Rect
	local x, y = math.floor(o.x), math.floor(o.y)
	return {
		x = x,
		y = y,
		width = math.ceil(o.x + o.width - 1e-6) - x,
		height = math.ceil(o.y + o.height - 1e-6) - y,
	}
end

test(
	"説明は、スマホ・タブレット・端末の判断を渡さないタッチの配置のどの画面でも末尾を省かず、折り返して伸ばした帯が画面の中で、出始めから消えるまで操作ボタン・秘計の枚・戦況・体力の枠・会話の枠に掛からず、真下の部品とは丸めを含めて ButtonAida 以上あく。下へ伸ばしきれない画面は上へ寄せ、それでも入らない 39 画面（会話の枠 4 行・持ち込み 0〜2 枚）だけ置き場所を選び直す（#144 の PM判断 2026-11-13 13:47）",
	function()
		local h = Config.Sumiobi.Hikei
		local minText = Config.SmallScreen.MinTextSize
		local bun = setsumeiBun()
		local takasaOf = oriTakasaOf(byogaHaba)
		local failures = {}
		local kazu = { okiba = 0, orikaeshi = 0, gamen = 0, ue = 0, age = 0 }
		-- 伸ばした帯の下端と、真下の部品（丸めた上端）の間の一番小さい値（画面のピクセル）
		local aidaSaisho = math.huge
		local gyoSaidai = 1
		-- 置き場所を選び直した画面と、その数（画面と文の組）、選び直した置き場所の倍率の、いつもの置き場所に対する比の一番小さい値
		local erabiGamen: { [string]: boolean } = {}
		local chijimiGamen: { [string]: boolean } = {}
		local erabiKumi = 0
		local erabiHi = 1
		local okenai: { string } = {}
		local function miru(label: string, layout: TouchLayout.Layout, kaiwa: Rect?)
			local moto = Sumiobi.touchOkibaOf("Hikei", layout, nil, kaiwa)
			if not moto then
				table.insert(okenai, label)
				-- 会話の枠を避けて置けない画面は、今までどおり出さない
				expect(Sumiobi.touchHikeiOkibaOf(bun[1], layout, kaiwa, byogaHaba, takasaOf)).toBe(nil)
				return
			end
			kazu.okiba += 1
			local k = layout.scale
			local realWidth, realHeight = layout.width * k, layout.height * k
			local gap = Config.TouchControls.Gap * k
			local obstacles = {}
			for _, o in Sumiobi.touchObstaclesOf(layout) do
				table.insert(obstacles, sotoOf(scaled(o, k)))
			end
			if kaiwa then
				table.insert(obstacles, sotoOf(kaiwa))
			end
			local oreta = false
			for _, text in bun do
				-- いつもの置き場所で全文が入れば、置き場所は変えない（816a678 までと同じ touchOkibaOf の結果）
				local okiba = Sumiobi.touchHikeiOkibaOf(text, layout, kaiwa, byogaHaba, takasaOf) :: Sumiobi.Okiba
				if Sumiobi.touchSetsumeiOkiOf(text, moto, layout, kaiwa, byogaHaba, takasaOf).habuku then
					erabiGamen[label] = true
					erabiKumi += 1
					erabiHi = math.min(erabiHi, okiba.scale / moto.scale)
					if okiba.scale == moto.scale then
						-- 帯を短くした置き場所。倍率と高さは同じ（文字の大きさは変わらない）で、長さは 0.91 倍以上
						if okiba.y ~= moto.y or okiba.nagasa >= moto.nagasa or okiba.nagasa < moto.nagasa * 0.91 then
							table.insert(
								failures,
								`{label}: {text} の短くした帯が、高さか長さの決まりから外れる`
							)
						end
					else
						chijimiGamen[label] = true
					end
					-- 選び直した帯も、左端から出て、大きい文字は TouchMojiMin 以上、顔はほかの部品と Gap 以上あく
					if okiba.x ~= 0 then
						table.insert(failures, `{label}: {text} の選び直した帯が左端から出ない`)
					end
					if Sumiobi.mojiSizeOf("Hikei") * okiba.scale < Config.Sumiobi.TouchMojiMin - 1e-9 then
						table.insert(failures, `{label}: {text} の選び直した帯の大きい文字が小さい`)
					end
					local kao = {
						x = okiba.x + h.KaoX * okiba.scale,
						y = okiba.y,
						width = h.KaoSize * okiba.scale,
						height = h.Takasa * okiba.scale,
					}
					for _, o in Sumiobi.touchObstaclesOf(layout) do
						if TouchLayout.overlaps(kao, scaled(o, k), gap - 1e-6) then
							table.insert(failures, `{label}: {text} の選び直した帯の顔が部品に近い`)
						end
					end
					if kaiwa and TouchLayout.overlaps(kao, kaiwa, gap - 1e-6) then
						table.insert(failures, `{label}: {text} の選び直した帯の顔が会話の枠に近い`)
					end
				else
					expect(okiba).toEqual(moto)
				end
				local oki = Sumiobi.touchSetsumeiOkiOf(text, okiba, layout, kaiwa, byogaHaba, takasaOf)
				if oki.size * okiba.scale < minText - 1e-6 then
					table.insert(failures, `{label}: {text} が 12px より小さい`)
				end
				if oki.habuku then
					table.insert(failures, `{label}: {text} の末尾を省く`)
					continue
				end
				if not oki.orikaeshi then
					if byogaHaba(text, oki.size) > oki.box + 1e-6 then
						table.insert(failures, `{label}: {text} の末尾を切る`)
					end
					continue
				end
				oreta = true
				kazu.orikaeshi += 1
				gyoSaidai = math.max(gyoSaidai, math.round(oki.takasa / oki.size))
				if not kaiwa and oki.takasa > oki.size * 2 + 1e-6 then
					table.insert(failures, `{label}: {text} が 2 行に入らない`)
				end
				-- 説明は伸ばした帯の中（下に SetsumeiShita あく）で、伸ばした帯は画面の中。上へは顔の上端（箱の上端）まで
				local setsumei = Sumiobi.setsumeiRectOf(okiba, oki)
				local obi = Sumiobi.nobiObiOf(okiba, oki.nobi, oki.ue)
				local shita = obi.y + obi.height
				if
					setsumei.y + setsumei.height + h.SetsumeiShita * okiba.scale > shita + 1e-6
					or setsumei.y < obi.y
					or setsumei.x + setsumei.width > obi.x + obi.width + 1e-6
				then
					table.insert(failures, `{label}: {text} が帯の外`)
				end
				if obi.x < 0 or obi.x + obi.width > realWidth + 1e-6 or obi.y < 0 or shita > realHeight + 1e-6 then
					table.insert(failures, `{label}: {text} の帯が画面の外`)
				end
				if obi.y < okiba.y - 1e-6 then
					table.insert(failures, `{label}: {text} の帯が顔の上端より上`)
				end
				-- 帯は右へ動かさない（hikeiYokoNashiOf）ので、出始めから消えるまで同じ範囲
				local migi = obi.x + obi.width
				for _, o in obstacles do
					if TouchLayout.overlaps(obi, o) then
						-- 帯は、押すボタン・HUD の部品・会話の枠に掛からない（実際に押せる範囲）
						table.insert(failures, `{label}: {text} の帯が部品に重なる`)
					elseif o.x < migi and obi.x < o.x + o.width and o.y >= shita - 1e-6 then
						-- 真下の部品とは、丸めた実際の画面で ButtonAida 以上あく
						local aida = o.y - math.ceil(shita - 1e-6)
						aidaSaisho = math.min(aidaSaisho, aida)
						if aida < h.ButtonAida then
							table.insert(failures, `{label}: {text} の帯と真下の部品の間が {aida}px`)
						end
					end
					-- 上へ寄せた帯は、真上の部品と置くときの間（Gap）以上あく
					if
						oki.ue > 0
						and o.y + o.height <= obi.y + 1e-6
						and o.x < migi + gap - 1e-6
						and obi.x - gap + 1e-6 < o.x + o.width
						and obi.y - (o.y + o.height) < gap - 1e-6
					then
						table.insert(failures, `{label}: {text} の上へ寄せた帯が真上の部品に近い`)
					end
				end
				if Sumiobi.kaiwaKakaruOf("Hikei", okiba, kaiwa, oki.nobi, oki.ue) then
					table.insert(failures, `{label}: {text} の帯が会話の枠に掛かると答える`)
				end
				if oki.ue > 0 then
					kazu.ue += 1
				end
				if oki.ue > oki.nobi + 1e-6 then
					kazu.age += 1
				end
			end
			if oreta then
				kazu.gamen += 1
			end
		end
		-- 端末の判断（短い辺 480 未満はスマホ、以上はタブレット）と、窓口で決めたとき（どの大きさでもスマホ・タブレット）、
		-- 判断を渡さない配置（タッチの画面の PC でタッチしたときなど、スマホでもタブレットでもない画面に操作ボタンを出したとき。
		-- 実プレイで届く）。会話の枠は、持ち込んだ秘計の枚 0〜3 枚のそれぞれ（KaiwaMado は持ち込んだ数だけの枚を避けるので、
		-- 枚が少ないと枠が左上の部品の右に置かれる。同じ範囲になる枚数は 1 回だけ見る）。狭い画面（幅 560〜820・高さ 240〜520。
		-- 4:3 に近い小さい画面、高さ 260 未満、462〜478 を含む）は横 10・縦 5 刻み、ほかは横 40・縦 20 刻み
		local function sweep(width: number, height: number)
			local chiisai = math.min(width, height) < Config.SmallScreen.SumahoShortSide
			local haichi: { { any } } = {
				{ "端末", chiisai, not chiisai },
				{ "窓口スマホ", true, false },
				{ "窓口タブレット", false, true },
				{ "なし", nil, nil },
			}
			for _, each in haichi do
				local layout = TouchLayout.compute(width, height, nil, each[2], each[3])
				local label = `{each[1]} {width}x{height}`
				miru(label, layout, nil)
				local mita: { [string]: boolean } = {}
				for mai = 0, 3 do
					for gyo = 2, if each[2] then 2 else 4 do
						local kaiwa = if each[2] then sumahoKaiwaOf(layout, mai) else touchKaiwaOf(layout, gyo, mai)
						local key = `{kaiwa.x},{kaiwa.y},{kaiwa.width},{kaiwa.height}`
						if not mita[key] then
							mita[key] = true
							miru(`{label} 会話{gyo}行 枚{mai}`, layout, kaiwa)
						end
					end
				end
			end
		end
		for width = 560, 820, 10 do
			for height = 240, 520, 5 do
				sweep(width, height)
			end
		end
		for width = 560, 2600, 40 do
			for height = 240, 1100, 20 do
				if width >= height and not (width <= 820 and height <= 520) then
					sweep(width, height)
				end
			end
		end
		expect(failures).toEqual({})
		-- 折り返す画面がある（調べられている）。会話の枠を出していなければ 2 行まで（上で見た）、枠の下へ縮めた帯でも 3 行まで
		expect(kazu.okiba > 0 and kazu.gamen > 0 and kazu.orikaeshi > 0).toBe(true)
		expect(gyoSaidai <= 3).toBe(true)
		-- 伸ばした帯と真下の部品（ガード・通常攻撃・チャージなど）の間は、丸めた実際の画面で ButtonAida 以上（上で見た）
		expect(aidaSaisho >= h.ButtonAida).toBe(true)
		-- 上へ寄せる画面がある（調べられている）。上は顔の上端まで、真上の部品とは Gap 以上（上で見た）。帯を右へ動かさなく
		-- なったので、伸ばす前の帯がもう真下の部品に ButtonAida より近い画面（帯の下端を伸ばす前より上げる画面）は無くなった。
		-- 伸ばした帯が画面の高さの 55%（Soko。目安）を超えるかは合否にしない（#144 の PM判断 2026-11-13 11:46。判定は、全文が
		-- 出る・画面の中に収まる・操作ボタンと HUD に重ならない）
		expect(kazu.ue > 0).toBe(true)
		expect(kazu.age).toBe(0)
		-- 置き場所を選び直す画面は 39 画面（文との組は 41。816a678 まで末尾を省いていた画面）。端末の判断を渡さない配置で、
		-- 持ち込んだ枚が 0〜2 枚（会話の枠が左上の部品の右に置かれる）、会話の枠が 4 行、幅 650〜770・高さ 465〜475。いつもの
		-- 置き場所は帯が会話の枠（上。Gap ちょうど）と通常攻撃（真下）に挟まれる。20 画面は、倍率と高さはそのままで帯を通常攻撃の
		-- 左端の手前まで短くすると入る（文字の大きさは変わらない）。残りの 19 画面は短くしても入らず、Chijimi ずつ縮めた次の
		-- 候補（帯が小さく低くなる。倍率はいつもの 0.85〜0.95 倍）へ移す。ほかの画面の置き場所は変わらない（上で見た）
		local erabi = 0
		for label in erabiGamen do
			erabi += 1
			local w, t = string.match(label, "^なし (%d+)x(%d+) 会話4行 枚[012]$")
			local width, height = tonumber(w), tonumber(t)
			if not (width and height and width >= 650 and width <= 770 and height >= 465 and height <= 475) then
				error(`{label}: 置き場所を選び直す`)
			end
		end
		-- 会話の枠を出している間に帯を置けない組（出さない。出していた帯は打ち切って薄く消し、秘計の知らせだけが残る）は
		-- 15081（置ける組は 74531）。端末の判断のスマホは 0、小さい画面のタブレットの判断は 170（会話 3 行 34・4 行 136）、
		-- 窓口のタブレットは 7346、判断を渡さない配置は 7565（会話 2 行 1392・3 行 2679・4 行 3494）。会話なしはどの画面も置ける
		-- （#144 の PM判断 2026-11-13 15:46「全文通知を打ち切って欠落させる処理は別途確認」の数。減らしたら数を直す）
		-- 会話の枠を低くした後の数（KaiwaWaku 節の MotoBai 0.78。#159 の本人の決定 2026-11-24。枠が低くなった分、掛かる組が減った）:
		-- 置けない組 15081 → 15073、置ける組 74531 → 74539（上の文の内訳は低くする前）
		expect(#okenai).toBe(15073)
		expect(kazu.okiba).toBe(74539)
		for _, label in okenai do
			if not string.find(label, "会話%d行") or string.find(label, "^窓口スマホ") then
				error(`{label}: 帯を置けない`)
			end
		end
		expect(erabi).toBe(39)
		expect(erabiKumi).toBe(41)
		expect(erabiHi).toBeNear(0.85, 0.001)
		local chijimi = 0
		for _ in chijimiGamen do
			chijimi += 1
		end
		expect(chijimi).toBe(19)
	end
)

test(
	"操作ボタンの無い PC の配置は、帯を下へ伸ばせる高さが 2026-11-12（7b7b281）の値のままで、ButtonAida を引かず、上へは伸ばさない（#144 の PM判断 2026-11-13 11:46）",
	function()
		-- 期待値は 7b7b281 の pcNobiYochiOf の値（見本のピクセル。窓の幅・高さ・右下の秘計の枚・会話の枠 2 行を出しているか）。
		-- 800x500 は帯の真下に右下の撃破の表示、640x480 は右下の秘計の枚がある（撃破数を右下に置く窓）。#354 で、撃破の
		-- 表示の上に空けていた帯 4 + 28 を無くした分（実際のピクセルで 32）だけ、伸ばせる高さが増えた（前は 268.8・
		-- 186.352941 と 220・189.052632。800x500 は、a0967d7 では ButtonAida の分だけ小さい 262.4 だった）。
		-- 会話の枠を出している組の 1280x720・1000x760・1920x1080 は、枠を低くした（KaiwaWaku 節の MotoBai 0.78。#159 の
		-- 2026-11-24）分だけ帯が上にあり、伸ばせる高さが増えた（前は 292・468.48・348）。式は 7b7b281 のまま
		local cases: { { any } } = {
			{ 800, 500, 0, false, 320 },
			{ 800, 500, 0, true, 246.588235 },
			{ 1280, 720, 3, false, 360 },
			{ 1280, 720, 3, true, 316 },
			{ 1000, 760, 3, false, 515.697778 },
			{ 1000, 760, 3, true, 499.2 },
			{ 1920, 1080, 2, false, 392 },
			{ 1920, 1080, 2, true, 357.333333 },
			{ 640, 480, 1, false, 284 },
			{ 640, 480, 1, true, 256.421053 },
		}
		for _, c in cases do
			local kaiwa = if c[4] then pcKaiwaOf(c[1], c[2], 2) else nil
			local okiba = Sumiobi.pcOkibaOf("Hikei", c[1], c[2], c[3], nil, kaiwa) :: Sumiobi.Okiba
			local yochi, yochiUe = Sumiobi.pcNobiYochiOf(okiba, c[1], c[2], c[3], kaiwa)
			expect(yochi).toBeNear(c[5], 1e-5)
			expect(yochiUe).toBe(0)
		end
		-- 真下の部品の上端までを、間をあけず・丸めずに数える（7b7b281 の式）。800x500 は帯の真下が右下の撃破の表示
		local okiba = Sumiobi.pcOkibaOf("Hikei", 800, 500, 0) :: Sumiobi.Okiba
		local obi = Sumiobi.obiOf("Hikei", okiba)
		local gekihasu = TouchLayout.pcScreensOf(800, 500, 0).Gekihasu
		expect(TouchLayout.pcGekihasuOf(800, 500).migiue).toBe(false)
		expect((Sumiobi.pcNobiYochiOf(okiba, 800, 500, 0))).toBeNear((gekihasu.y - (obi.y + obi.height)) / okiba.scale)
		-- 下へ伸ばしきれない文は、上へ寄せずに、2026-11-12 のまま1行で末尾を省く
		local function measure(text: string, size: number): number
			return utf8.len(text) :: number * size
		end
		local yochi, yochiUe = Sumiobi.pcNobiYochiOf(okiba, 800, 500, 0)
		local long = string.rep("長", 600)
		local oki =
			Sumiobi.setsumeiOkiOf(long, okiba.nagasa, okiba.scale, measure, oriTakasaOf(measure), yochi, yochiUe)
		expect(oki.habuku).toBe(true)
		expect(oki.ue).toBe(0)
		local hairu = string.rep("長", 60)
		oki = Sumiobi.setsumeiOkiOf(hairu, okiba.nagasa, okiba.scale, measure, oriTakasaOf(measure), yochi, yochiUe)
		expect(oki.orikaeshi).toBe(true)
		expect(oki.ue).toBe(0)
	end
)

test(
	"560x465 の端末の判断を渡さない配置（会話の枠 2 行・持ち込み 2 枚）は、帯を右へ動かさないので通常攻撃が真下に入らず、伸ばした帯の下端をチャージ攻撃の上端の ButtonAida 手前で止める（#144 の Studio の実測の画面）",
	function()
		local h = Config.Sumiobi.Hikei
		local layout = TouchLayout.compute(560, 465)
		local k = layout.scale
		local kaiwa = touchKaiwaOf(layout, 2, 2)
		expectRect(kaiwa, 12, 102, 380, 79)
		local okiba = Sumiobi.touchOkibaOf("Hikei", layout, nil, kaiwa) :: Sumiobi.Okiba
		expect(okiba.y).toBeNear(187)
		expect(okiba.scale).toBeNear(0.35)
		expect(okiba.nagasa).toBeNear(880)
		-- 帯は x 0〜308・y 209.4〜254.2。816a678 までは消え際に右へ 14px ずれ、通常攻撃（x 314〜・上端 255）が真下に入っていた。
		-- 操作ボタンを出している配置では動かさないので、真下はチャージ攻撃（x 253〜308・上端 262.5 を 262 へ切り下げ）だけ
		expectRect(Sumiobi.obiOf("Hikei", okiba), 0, 209.4, 308, 44.8)
		expectRect(scaled(layout.attack, k), 314, 255, 70, 70)
		expectRect(scaled(layout.chargeKogeki, k), 253, 262.5, 55, 55)
		-- 下へ伸ばせる高さは 262 - 4 - 254.2 = 3.8px、上へは顔の上端まで 22.4px
		local yochi, yochiUe = Sumiobi.touchNobiYochiOf(okiba, layout, kaiwa)
		expect(yochi * okiba.scale).toBeNear(3.8)
		expect(yochiUe * okiba.scale).toBeNear(22.4)
		local takasaOf = oriTakasaOf(byogaHaba)
		for _, id in { "Hyoroko", "Bakuhawana" } do
			local oki = Sumiobi.touchSetsumeiOkiOf(Hikei.tanbunOf(id), okiba, layout, kaiwa, byogaHaba, takasaOf)
			expect(oki.habuku).toBe(false)
			expect(oki.takasa).toBeNear(oki.size * 2)
			-- 14.2px 伸ばし、10.4px 上へ寄せる（816a678 は 17.4px）。帯は y 199〜258、説明は y 230.5〜254.5
			expect(oki.nobi * okiba.scale).toBeNear(14.2)
			expect(oki.ue * okiba.scale).toBeNear(10.4)
			expectRect(Sumiobi.nobiObiOf(okiba, oki.nobi, oki.ue), 0, 199, 308, 59)
			expectRect(Sumiobi.setsumeiRectOf(okiba, oki), h.MeiX * 0.35, 230.5, oki.box * 0.35, 24)
			local name, aida = Sumiobi.touchShitaOf(okiba, layout, kaiwa, oki.nobi, oki.ue)
			expect(name).toBe("ChargeKogeki")
			expect(aida).toBeNear(h.ButtonAida)
			-- いつもの置き場所で全文が入るので、選び直さない
			expect(Sumiobi.touchHikeiOkibaOf(Hikei.tanbunOf(id), layout, kaiwa, byogaHaba, takasaOf)).toEqual(okiba)
		end
	end
)

test(
	"会話の枠は、持ち込んだ秘計の枚が少ないと左上の部品の右に置かれ、帯の置き場所も変わる（610x465 の Studio の実測は枠が y 49〜128。3 枚なら y 110〜189）",
	function()
		local layout = TouchLayout.compute(610, 465)
		-- 3 枚は、左上の部品の右に HabaSaishou の幅が取れず、部品の下へ回す。0〜2 枚は右に置く
		local san = touchKaiwaOf(layout, 2, 3)
		expect(san.y).toBeNear(110.39, 0.01)
		expect(san.y + san.height).toBeNear(189.39, 0.01)
		for mai = 0, 2 do
			local kaiwa = touchKaiwaOf(layout, 2, mai)
			expect(kaiwa.y).toBeNear(49.39, 0.01)
			expect(kaiwa.y + kaiwa.height).toBeNear(128.39, 0.01)
		end
		expect(touchKaiwaOf(layout, 2, 2).x).toBeNear(180.11, 0.01)
		expect(touchKaiwaOf(layout, 2, 0).x).toBeNear(151.79, 0.01)
		-- 2 枚の置き場所は、帯が y 137.9〜195.9。帯を右へ動かさないので右のガード（上端 197.3）は真下に入らず、真下は通常攻撃
		-- （上端 255）。下へだけ 11.3px 伸ばす（上へ 0。実測と同じ）
		local kaiwa = touchKaiwaOf(layout, 2, 2)
		local okiba = Sumiobi.touchOkibaOf("Hikei", layout, nil, kaiwa) :: Sumiobi.Okiba
		local obi = Sumiobi.obiOf("Hikei", okiba)
		expect(obi.y).toBeNear(137.9, 0.01)
		expect(obi.y + obi.height).toBeNear(195.85, 0.01)
		local oki = Sumiobi.touchSetsumeiOkiOf(
			Hikei.tanbunOf("Hyoroko"),
			okiba,
			layout,
			kaiwa,
			byogaHaba,
			oriTakasaOf(byogaHaba)
		)
		local name, aida = Sumiobi.touchShitaOf(okiba, layout, kaiwa, oki.nobi, oki.ue)
		expect(name).toBe("Attack")
		expect(aida).toBeNear(47.82, 0.01)
		expect(oki.habuku).toBe(false)
		expect(oki.orikaeshi).toBe(true)
		expect(oki.ue).toBe(0)
		expect(Sumiobi.setsumeiRectOf(okiba, oki).y).toBeNear(178.65, 0.01)
		-- 3 枚の置き場所は、帯が枠の下で、上へ寄せる
		local shita = Sumiobi.touchOkibaOf("Hikei", layout, nil, san) :: Sumiobi.Okiba
		oki =
			Sumiobi.touchSetsumeiOkiOf(Hikei.tanbunOf("Hyoroko"), shita, layout, san, byogaHaba, oriTakasaOf(byogaHaba))
		expect(oki.ue * shita.scale).toBeNear(11.73, 0.01)
	end
)

test(
	"タブレットの詰めた操作ボタンの配置でも、節目の帯の置き場所が止まらない（#144。空きをちょうど使い切る帯で math.clamp の max が min を下回った）",
	function()
		-- 再現する大きさ。クライアントは SumiobiHyoji.okibaOf → Sumiobi.touchOkibaOf("Fushime", Ui.touchLayout().placement, 格, 会話の枠)
		-- で呼び、placement は TouchControlsController が TouchLayout.compute(幅, 高さ, nil, sumaho, tablet) で決める。
		-- タブレット 930x485 は、左上の小さい秘計の枚の右から画面の右の余白までの空きを、帯がちょうど使い切る
		local layout = TouchLayout.compute(930, 485, nil, false, true)
		local okiba = Sumiobi.touchOkibaOf("Fushime", layout, 3) :: Sumiobi.Okiba
		local saigo = layout.hikei[#layout.hikei]
		local p = Config.TouchControls
		expect(okiba.x).toBeNear((saigo.x + saigo.width + p.Gap) * layout.scale, 1e-6)
		expect(okiba.x + okiba.nagasa * okiba.scale).toBeNear((layout.width - p.Margin) * layout.scale, 1e-6)
		-- タブレット（短い辺 480 以上）と、窓口でタブレットにした小さい画面のどの大きさでも、止まらずに置け、部品と間をあける
		local failures = {}
		local kazu = 0
		for width = 560, 2600, 10 do
			for height = 240, 1400, 5 do
				if width < height then
					continue
				end
				local each = TouchLayout.compute(width, height, nil, false, true)
				local obstacles = Sumiobi.touchObstaclesOf(each)
				local gap = p.Gap * each.scale
				for kaku = 1, 3 do
					local oita = Sumiobi.touchOkibaOf("Fushime", each, kaku)
					if not oita then
						continue
					end
					kazu += 1
					local hako = Sumiobi.hakoOf("Fushime", oita)
					if hako.x < -1e-6 or hako.x + hako.width > width + 1e-6 then
						table.insert(failures, `{width}x{height} 格{kaku}: 横の外`)
					end
					for _, o in obstacles do
						if TouchLayout.overlaps(hako, scaled(o, each.scale), gap - 1e-6) then
							table.insert(failures, `{width}x{height} 格{kaku}: 部品に重なる`)
						end
					end
				end
			end
		end
		expect(failures).toEqual({})
		expect(kazu > 0).toBe(true)
	end
)

test("今の言語が en なら、朱の印と秘計の帯の名前は英語で出る（#392）", function()
	Moji.setGengo("en")
	local ok, err = pcall(function()
		expect(Sumiobi.inMoji()).toBe("Stratagem")
		local moji = Sumiobi.hikeiMojiOf("Kishinka")
		assert(moji, "moji")
		expect(moji.mei).toBe(Hikei.nameOf("Kishinka"))
		expect(moji.mei ~= "鬼神化").toBe(true)
	end)
	-- ほかの spec は既定の ja で走る
	Moji.setGengo(Moji.KITEI)
	if not ok then
		error(err, 0)
	end
end)

test(
	"朱の印の幅は今の言語の文の幅。日本語は InHaba のまま、英語は印の文が入る幅に広げて名前を右から始める（#392）",
	function()
		local h = Config.Sumiobi.Hikei
		expect(Sumiobi.inHabaOf()).toBe(h.InHaba)
		local ja = Sumiobi.meiDanOf(232, 40, 1)
		Moji.setGengo("en")
		local ok, err = pcall(function()
			local haba = Sumiobi.inHabaOf()
			expect(haba > h.InHaba).toBe(true)
			expect(haba >= BattleStatus.textWidth(Sumiobi.inMoji(), h.InSize)).toBe(true)
			local en = Sumiobi.meiDanOf(232, 40, 1)
			-- 印の左端は同じで、名前と札と切り抜きの幅が、印を広げた分だけ右へ動く
			expect(en.inX).toBe(ja.inX)
			expect(en.meiX - ja.meiX).toBe(haba - h.InHaba)
			expect((en.fudaX :: number) - (ja.fudaX :: number)).toBe(haba - h.InHaba)
			expect(en.kiriHaba - ja.kiriHaba).toBe(haba - h.InHaba)
		end)
		-- ほかの spec は既定の ja で走る
		Moji.setGengo(Moji.KITEI)
		if not ok then
			error(err, 0)
		end
	end
)
