--!strict
-- 結果の画面（#636 の PM判断 2026-12-25）の、置き場所と出す時刻の計算。Roblox の API は使わない。描くのはクライアントの
-- KekkaGamen、値は Config.luau の Kekka 節。ステージと人物では分けない。
--
-- - 左の列に、勝敗と理由・撃破数・敵将と時間と傷・仲間の撃破数の行と開放した戦の絵札を上から積み、画面の縦の中央に置く。
--   評価の印は撃破数の右（左の列の右端）。右は使った人物の立ち絵の面で、その右下にロビーへ戻るボタン（リーダーでない人は
--   待ちの文）を置く
-- - 大きい画面（Pc）と小さい画面（Tab）の決め方と、組む大きさ・倍率は、出撃前の画面と同じ（SentakuMaki.haichiOf）
-- - 出す順は、幕・勝敗・撃破数の数え上げ・敵将・時間と傷・評価の印・絵札・ボタン。出さないもの（敗北の印と絵札、欄の無い敵将と
--   傷）の分は詰める。どの部品も、始めてからの秒だけで今の姿が決まる（途中で書き直しても、始めからにならない）

local Config = require("./Config")
local GekihaEnshutsu = require("./GekihaEnshutsu")
local PanelYohaku = require("./PanelYohaku")
local SentakuMaki = require("./SentakuMaki")

local KekkaNarabi = {}

export type Rect = SentakuMaki.Rect

-- 出すもの
export type Mono = {
	-- 自分の撃破数
	gekihasu: number,
	-- 討ち取った敵将の数と受けた傷（サーバーの欄が無ければ出さない）
	sho: boolean,
	kizu: boolean,
	-- 評価の印
	hanko: boolean,
	-- 仲間の行の数（自分を除く）と、開放した戦の絵札の数
	nakama: number,
	fuda: number,
}

-- 出始める時刻（始めてからの秒）。出さないものは nil
export type Jikan = {
	midashi: number,
	-- 撃破数の数え始めと数え終わり
	kazoe: number,
	kazoeOwari: number,
	sho: number?,
	-- 時間と傷
	toki: number,
	hanko: number?,
	fuda: number?,
	botan: number,
	-- 全部が収まる時刻
	owari: number,
}

-- 鳴らす音 1 つ（始めてからの秒と、登録表の名前）
export type Oto = { at: number, name: string }

-- 置き場所
export type Narabi = {
	sunpo: Config.KekkaSunpo,
	-- 左の列の場所（組む大きさのピクセル）と、中の部品に掛ける倍率
	retsu: Rect,
	retsuBai: number,
	-- ここから 7 つは、左の列の中の場所（倍率を掛ける前のピクセル）
	midashi: Rect,
	riyu: Rect,
	-- 撃破の組（右上の撃破数の枠に Gekiha の倍率を掛けた大きさ）
	gekiha: Rect,
	-- 敵将・時間・傷の場所（出すものを左から詰める）
	komoku: { Rect },
	hanko: Rect,
	gyo: { Rect },
	-- 開放した戦の題と絵札
	dai: Rect,
	fuda: { Rect },
	-- 人物の面と立ち絵、右下のボタンと待ちの文（組む大きさのピクセル）
	men: Rect,
	tachie: Rect,
	botan: Rect,
	machi: Rect,
}

-- 敵将・時間・傷を並べる欄の数
local KOMOKU = 3

local function rect(x: number, y: number, width: number, height: number): Rect
	return { x = x, y = y, width = width, height = height }
end

function KekkaNarabi.jikanOf(mono: Mono): Jikan
	local j = Config.Kekka.Jikan
	local midashi = j.Maku
	local kazoe = midashi + j.Midashi
	-- 1 体も倒していなければ数え上げを待たせない
	local kazoeOwari = kazoe + (if mono.gekihasu > 0 then j.Kazoe else 0)
	local tsugi = if mono.gekihasu > 0 then kazoeOwari else kazoe + j.Aida
	local sho: number? = nil
	if mono.sho then
		sho = tsugi
		tsugi += j.Aida
	end
	local toki = tsugi
	tsugi += j.Aida
	local owari = 0
	local hanko: number? = nil
	if mono.hanko then
		hanko = tsugi
		owari = tsugi + j.Hanko + j.Hikari
		tsugi += j.Aida
	end
	local fuda: number? = nil
	if mono.fuda > 0 then
		fuda = tsugi
		tsugi += j.Deru
	end
	return {
		midashi = midashi,
		kazoe = kazoe,
		kazoeOwari = kazoeOwari,
		sho = sho,
		toki = toki,
		hanko = hanko,
		fuda = fuda,
		botan = tsugi,
		owari = math.max(owari, tsugi + j.Deru),
	}
end

-- 鳴らす音（Sounds.luau の登録表の名前）と時刻を、早い順に並べる（#638）。出さないものの音は入れない。印は捺された時に鳴らす
function KekkaNarabi.otoOf(jikan: Jikan, mono: Mono): { Oto }
	local list: { Oto } = {}
	local function ireru(at: number?, name: string)
		if at then
			table.insert(list, { at = at, name = name })
		end
	end
	ireru(0, "KekkaMaku")
	if mono.gekihasu > 0 then
		ireru(jikan.kazoe, "KekkaKazoe")
		ireru(jikan.kazoeOwari, "KekkaTome")
	end
	ireru(jikan.sho, "KekkaKomoku")
	ireru(jikan.toki, "KekkaKomoku")
	ireru(if jikan.hanko then jikan.hanko + Config.Kekka.Jikan.Hanko else nil, "KekkaHanko")
	ireru(jikan.fuda, "KekkaFuda")
	table.sort(list, function(a, b)
		return a.at < b.at
	end)
	return list
end

-- 時刻 t の、at から nagasa 秒の間の進み（0〜1）
function KekkaNarabi.susumi(t: number, at: number, nagasa: number): number
	if nagasa <= 0 then
		return if t >= at then 1 else 0
	end
	return math.clamp((t - at) / nagasa, 0, 1)
end

-- 進み p の数え上げの数。速く増え、kazu に近づくほどゆっくりになる
function KekkaNarabi.kazoeOf(kazu: number, p: number): number
	if p >= 1 then
		return kazu
	end
	return math.floor(kazu * (1 - (1 - p) ^ 2))
end

-- 組む大きさ h に置く。amari は、組む大きさの下に残る画面の高さ（組む大きさのピクセル。立ち絵の下端を画面の下端に合わせる）。
-- 左の列は、出すものが少なくて縦が空く時は、横に収まるところまで RetsuBai を上限に拡大する
function KekkaNarabi.narabiOf(h: SentakuMaki.Haichi, mono: Mono, amari: number): Narabi
	local pc = h.kata == "Pc"
	local s = if pc then Config.Kekka.Pc else Config.Kekka.Tab
	local gyo, fuda = s.Gyo, s.Fuda
	local menX = h.width - s.Men
	local zentai = menX - s.MenAida - s.Hidari

	-- 下の段。仲間の行を左に、絵札を残りの幅に並べる（入らなければ絵札を縮める）
	local fudaX = if mono.nakama > 0 then gyo.Haba + s.MenAida else 0
	local gyoTakasa = math.max(mono.nakama * (gyo.Takasa + gyo.Aida) - gyo.Aida, 0)
	-- 列の中の幅 haba の時の、絵札の幅と高さ、下の段の高さ
	local function shitaOf(haba: number): (number, number, number)
		if mono.fuda <= 0 then
			return 0, 0, gyoTakasa
		end
		local fudaHaba = math.min(fuda.Haba, math.floor((haba - fudaX - (mono.fuda - 1) * fuda.Aida) / mono.fuda))
		local fudaTakasa = math.floor(fudaHaba * 9 / 16)
		return fudaHaba, fudaTakasa, math.max(gyoTakasa, fuda.DaiTakasa + fudaTakasa)
	end

	local gekihaHaba = GekihaEnshutsu.PC_WAKU_WIDTH * s.Gekiha
	local gekihaTakasa = GekihaEnshutsu.PC_WAKU_HEIGHT * s.Gekiha
	local ue = s.MidashiTakasa + s.RiyuTakasa + s.RiyuShita + gekihaTakasa + s.GekihaShita + s.NaTakasa + s.KazuTakasa
	local _, _, shitaMikomi = shitaOf(zentai)
	-- 絵札が FudaSaisho より細くなる拡大はしない
	local fudaSaisho = fudaX + mono.fuda * (fuda.Haba * Config.Kekka.FudaSaisho + fuda.Aida) - fuda.Aida
	local retsuBai = math.min(
		Config.Kekka.RetsuBai,
		zentai / (gekihaHaba + s.MenAida + s.Hanko),
		if mono.fuda > 0 then math.max(zentai / fudaSaisho, 1) else Config.Kekka.RetsuBai,
		(h.height - s.Joge * 2) / (ue + (if shitaMikomi > 0 then s.KazuShita + shitaMikomi else 0))
	)
	local haba = zentai / retsuBai
	local fudaHaba, fudaTakasa, shita = shitaOf(haba)
	local takasa = (ue + (if shita > 0 then s.KazuShita + shita else 0)) * retsuBai

	-- 縦の中央に置く。上下は見た目でそろえる（先頭は見出しの字、末尾は数の字か、枠いっぱいの行と絵札）
	local retsuY = PanelYohaku.jogeOf(
		(h.height - takasa) / 2,
		PanelYohaku.jiUeOf(s.MidashiTakasa, s.Midashi) * retsuBai,
		if shita > 0 then 0 else PanelYohaku.jiShitaOf(s.KazuTakasa, s.Kazu) * retsuBai
	)

	local y = 0
	local midashi = rect(0, y, haba, s.MidashiTakasa)
	y += s.MidashiTakasa
	local riyu = rect(0, y, haba - (if mono.hanko then s.Hanko + s.MenAida else 0), s.RiyuTakasa)
	y += s.RiyuTakasa + s.RiyuShita
	local gekiha = rect(0, y, gekihaHaba, gekihaTakasa)
	-- 印は、傾けた角が下の段の字に掛からないよう、撃破数の下端にそろえる
	local hanko = rect(haba - s.Hanko, y + gekihaTakasa - s.Hanko, s.Hanko, s.Hanko)
	y += gekihaTakasa + s.GekihaShita
	local komoku: { Rect } = {}
	for index = 1, KOMOKU do
		komoku[index] = rect((index - 1) * haba / KOMOKU, y, haba / KOMOKU, s.NaTakasa + s.KazuTakasa)
	end
	y += s.NaTakasa + s.KazuTakasa + s.KazuShita
	local gyoRects: { Rect } = {}
	for index = 1, mono.nakama do
		gyoRects[index] = rect(0, y + (index - 1) * (gyo.Takasa + gyo.Aida), gyo.Haba, gyo.Takasa)
	end
	local fudaRects: { Rect } = {}
	for index = 1, mono.fuda do
		fudaRects[index] = rect(fudaX + (index - 1) * (fudaHaba + fuda.Aida), y + fuda.DaiTakasa, fudaHaba, fudaTakasa)
	end

	local kijun = if pc then SentakuMaki.PC else SentakuMaki.TAB
	-- 立ち絵は画面が高いほど大きくする。横いっぱいに描いた絵の端が切れないよう、右端は組む大きさの中に収める
	local tachie = math.min(s.Tachie * h.height / kijun.height, s.TachieMax)
	local botan = s.Botan
	local botanY = h.height - botan.Shita - botan.Takasa
	return {
		sunpo = s,
		retsu = rect(s.Hidari, retsuY, zentai, takasa),
		retsuBai = retsuBai,
		midashi = midashi,
		riyu = riyu,
		gekiha = gekiha,
		komoku = komoku,
		hanko = hanko,
		gyo = gyoRects,
		dai = rect(fudaX, y, haba - fudaX, fuda.DaiTakasa),
		fuda = fudaRects,
		men = rect(menX, 0, s.Men, h.height),
		tachie = rect(
			math.min(menX + (s.Men - tachie) / 2, h.width - tachie),
			h.height + amari - tachie,
			tachie,
			tachie
		),
		botan = rect(h.width - botan.Migi - botan.Haba, botanY, botan.Haba, botan.Takasa),
		machi = rect(menX + s.MenAida, botanY, s.Men - s.MenAida - botan.Migi, botan.Takasa),
	}
end

return KekkaNarabi
