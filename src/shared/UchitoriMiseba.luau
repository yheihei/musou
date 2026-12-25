--!strict
-- 敵将の討ち取りのカットインと、敵の首領の最後の一撃の、出すかの判定・まとめ・置き場所・時刻ごとの見え方（#635 の PM判断
-- 2026-12-25）。Roblox の API は使わない。表示はクライアントの UchitoriEnshutsu、値は Config.luau の UchitoriEnshutsu 節。
--
-- - 出すのは、自分が倒した敵将の最終撃破だけ（「{名前}を撃破！」の札 GundanNotice の Uchitori で、倒した人 by が自分のもの。
--   一時退避・味方の将や部隊が倒した撃破・後から残った兵が尽きた撃破は、今までどおり札）。敵の首領は、決着の演出で全員に出す
--   （RemoteSchema.ketchakuShuryoOf）
-- - MatomeByo 秒の内の撃破は 1 枚にまとめる。名は撃破した順に並べ、顔は最後の 1 人（matomeru）。並べた名を 1 行に収めると画面で
--   NaMin ピクセルより小さくなる時（英語の長い名と狭い画面）は、先に倒した将の名から省いて人数を添える（naOf）
-- - 名を隠している将（甲賀1 の「？？？」）と、顔の絵の無い名無しの上忍は、顔を出さずに文字だけにする（kaoOf）。名は札と同じ
--   表示名をそのまま出すので、正体は漏れない
-- - 出し方（Kata）は 3 つ。ふつう・危機の間の短い版（入りを早め、画角・色・揺れを付けない）・演出の軽減（帯と文字だけを、
--   動かさずに薄く出す）
-- - 位置と大きさは墨帯と同じ見本の画面（1280×720）のピクセルで持ち、画面に合わせた倍率を掛ける（okibaOf）。帯は画面の左端から
--   伸ばし、ほかの部品と、真ん中の自分の体（karadaOf）を避ける。名が読めない大きさまで縮めても置けなければ nil（呼ぶ側は
--   今までどおり札と台詞を出す）

local Characters = require("./Characters")
local Config = require("./Config")
local GundanNotice = require("./GundanNotice")
local KaoGraphic = require("./KaoGraphic")
local Moji = require("./Moji")
local Sumiobi = require("./Sumiobi")
local TouchLayout = require("./TouchLayout")

export type Kata = "Futsu" | "Mijikai" | "Keigen"
export type Rect = TouchLayout.Rect
-- 置き場所（箱の左上・見本のピクセルに掛ける倍率・帯の長さ。墨帯と同じ形）
export type Okiba = Sumiobi.Okiba

-- 1 枚にまとめた討ち取り
export type Matome = {
	-- 名と人数
	uchitori: GundanNotice.UchitoriMatome,
	-- 顔を出す将（最後に倒した 1 人）のキャラクター ID（分からなければ nil）と、表示名（名を省く時も、この名は残す）
	jonin: string?,
	na: string,
	-- 最後に倒した時刻
	at: number,
}

-- 時刻ごとの見え方
export type Jotai = {
	-- 出しているか（消えきったら false）
	mieru: boolean,
	-- 全体の濃さ（0 は見えない）と、帯の左から見えている割合
	koi: number,
	obi: number,
	-- 顔の濃さと、横に動かす距離（見本のピクセル）
	kao: number,
	kaoX: number,
	-- 一閃で割れたか、割れた顔が上下で逆へずれた距離（見本のピクセル）、一閃の進み（0〜1。走っていない間は nil）
	wareta: boolean,
	ware: number,
	issen: number?,
	-- 「討ち取り」の濃さと倍率、名の濃さ
	midashi: number,
	midashiScale: number,
	na: number,
}

local UchitoriMiseba = {}

-- 倒された将の顔の表情（公式原画のある人物は、どの表情も公式の 1 枚）
UchitoriMiseba.KAO_HYOJO = "Kumon" :: KaoGraphic.Hyojo
-- 名を並べる人数（札の見出しと同じ。超えた分は人数で添える）
local NARABU = 3
-- 字の幅の見積もりの、半角の字の幅（字の大きさに対する割合。明朝の極太の大文字の平均。全角は 1）
local HANKAKU = 0.72

local function clamp01(value: number): number
	return math.clamp(value, 0, 1)
end

-- 敵将の撃破の知らせ notice を、UserId が jibun の人の画面でカットインにするか
function UchitoriMiseba.dasuKa(notice: GundanNotice.Notice, jibun: number): boolean
	return notice.kind == "Uchitori" and notice.by == jibun
end

-- 出し方。kiki は危機の間（DaiEnshutsu）、keigen は演出の軽減の間
function UchitoriMiseba.kataOf(kiki: boolean, keigen: boolean): Kata
	return if keigen then "Keigen" elseif kiki then "Mijikai" else "Futsu"
end

-- 将 jonin（キャラクター ID）の顔の画像。名を隠している将と、顔の絵の無い上忍は nil（文字だけの形にする）
function UchitoriMiseba.kaoOf(jonin: string?): string?
	if not jonin or Characters.naKakushiKa(jonin) then
		return nil
	end
	return KaoGraphic.imageOf(jonin, UchitoriMiseba.KAO_HYOJO)
end

-- 時刻 now の撃破 notice を、前の 1 枚 mae にまとめる（前の撃破から MatomeByo 秒の内。過ぎていれば新しい 1 枚）。まとめた 1 枚と、
-- 将が増えたかを返す。同じ将の 2 回目（首領の札と決着の演出など）は増やさない
function UchitoriMiseba.matomeru(mae: Matome?, notice: GundanNotice.Notice, now: number): (Matome, boolean)
	local matome: Matome = if mae and now - mae.at <= Config.UchitoriEnshutsu.MatomeByo
		then mae
		else { uchitori = GundanNotice.uchitoriNew(), jonin = nil, na = notice.name, at = now }
	-- 決着の演出の首領には軍団 ID が無いので、将はキャラクター ID で見分ける
	local sho = table.clone(notice)
	sho.id = notice.jonin or notice.id
	local fueta = GundanNotice.uchitoriIreru(matome.uchitori, sho)
	if fueta then
		matome.jonin = notice.jonin
		matome.na = notice.name
		matome.at = now
	end
	return matome, fueta
end

-- 撃破 notice の将が、1 枚 matome にもう入っているか（残った兵が尽きた時の 2 回目の札など。同じ中身を重ねて出さない）
function UchitoriMiseba.haitteruKa(matome: Matome, notice: GundanNotice.Notice): boolean
	local kagi = notice.jonin or notice.id or notice.name
	return matome.uchitori.sho[kagi] == true
end

-- まとめた 1 枚に出す名の候補（naOf が、読める大きさで入る最初のものを選ぶ）。NARABU 人まで並べた名から始め、先に倒した将の名を
-- 1 人ずつ省き（顔を出す将の名は残す）、最後は顔を出す将の名だけにする。名だけで人数が分からない時（同じ名・並べきれない人数）は
-- 人数を添える。最後の候補だけは、名を読ませるために人数も省く
local function naKohoOf(matome: Matome): { string }
	local names, kazu = matome.uchitori.names, matome.uchitori.kazu
	local koho: { string } = {}
	local function ireru(narabu: { string })
		local na = GundanNotice.narabiOf(narabu)
		table.insert(
			koho,
			if kazu > #narabu then Moji.get("UchitoriEnshutsu.NaKazu", { name = na, count = kazu }) else na
		)
	end
	ireru(table.move(names, 1, math.min(#names, NARABU), 1, {}))
	local nokori = table.clone(names)
	while #nokori > 1 do
		table.remove(nokori, if nokori[1] == matome.na then 2 else 1)
		if #nokori < NARABU then
			ireru(nokori)
		end
	end
	table.insert(koho, matome.na)
	return koho
end

-- 文 text を字の大きさ size で 1 行に並べた幅（見積もり）
function UchitoriMiseba.mojiHabaOf(text: string, size: number): number
	local em = 0
	for _, code in utf8.codes(text) do
		em += if code < 0x80 then HANKAKU else 1
	end
	return em * size
end

-- 文 text を幅 haba に 1 行で収める字の大きさ（見積もり。元の大きさ size より大きくしない）
function UchitoriMiseba.mojiSizeOf(text: string, size: number, haba: number): number
	local hyojun = UchitoriMiseba.mojiHabaOf(text, size)
	return if hyojun > haba then size * haba / hyojun else size
end

-- 文字の左端と、使える幅（見本のピクセル）。nagasa は帯の長さ、kaoAri は顔を出す形か
function UchitoriMiseba.mojiHaniOf(nagasa: number, kaoAri: boolean): (number, number)
	local p = Config.UchitoriEnshutsu
	local x = if kaoAri then p.MojiX else p.MojiXNashi
	return x, math.max(nagasa - p.MojiMigi - x, 1)
end

-- まとめた 1 枚に出す名と、その字の大きさ（見本のピクセル）。haba は使える幅（mojiHaniOf）、scale は置き場所の倍率。幅に収めた字が
-- 画面で NaMin より小さくなる名は使わず、次の候補にする（naKohoOf。どれも小さければ、顔を出す将の名だけ）
function UchitoriMiseba.naOf(matome: Matome, haba: number, scale: number): (string, number)
	local p = Config.UchitoriEnshutsu
	local na, size = matome.na, p.NaSize
	for _, koho in naKohoOf(matome) do
		na, size = koho, UchitoriMiseba.mojiSizeOf(koho, p.NaSize, haba)
		if size * scale >= p.NaMin - 1e-9 then
			break
		end
	end
	return na, size
end

-- 帯の範囲（画面のピクセル）
function UchitoriMiseba.obiOf(okiba: Okiba): Rect
	local p = Config.UchitoriEnshutsu
	return {
		x = okiba.x,
		y = okiba.y + p.ObiUe * okiba.scale,
		width = okiba.nagasa * okiba.scale,
		height = p.ObiTakasa * okiba.scale,
	}
end

-- 顔の範囲（画面のピクセル）。帯の上へはみ出す。顔を出さない形でも、同じ所を空けて置く（まとめて顔が出ても帯が動かない）
function UchitoriMiseba.kaoHaniOf(okiba: Okiba): Rect
	local p = Config.UchitoriEnshutsu
	return {
		x = okiba.x + p.KaoX * okiba.scale,
		y = okiba.y,
		width = p.KaoSize * okiba.scale,
		height = p.Takasa * okiba.scale,
	}
end

-- 画面（幅 width・高さ height）の真ん中に映る自分の体の範囲（既定の戦闘のカメラでの見込み）
function UchitoriMiseba.karadaOf(width: number, height: number): Rect
	local p = Config.UchitoriEnshutsu
	local haba = height * p.KaradaHaba
	return { x = (width - haba) / 2, y = height * p.KaradaUe, width = haba, height = height * (1 - p.KaradaUe) }
end

-- 画面（幅 width・高さ height。obstacles と同じ座標）への置き場所。gap はほかの部品との間、margin は画面の右端との間、real は
-- 画面のピクセルへ直す倍率（タッチの配置の倍率。PC は 1）、bairitsu は見本の大きさに掛ける倍率（首領は大きい）。
-- 墨帯（Sumiobi の秘計の帯）と同じ決まりで、見本の高さから、ほかの部品と自分の体に掛かればその下へずらし、入らなければ帯を短くし、
-- 文字ごと縮める。帯の長さは倍率では伸ばさない（画面の幅を超えない）。名が NaMin を下回っても置けなければ nil
function UchitoriMiseba.okibaOf(
	width: number,
	height: number,
	obstacles: { Rect },
	gap: number,
	margin: number,
	real: number,
	bairitsu: number
): Okiba?
	local p = Config.UchitoriEnshutsu
	local s = Config.Sumiobi
	local base = Sumiobi.scaleOf(width, height)
	local soko = height * s.Soko
	local yokeru = table.clone(obstacles)
	table.insert(yokeru, UchitoriMiseba.karadaOf(width, height))
	local f = bairitsu
	while f > 1e-9 and p.NaSize * base * f * real >= p.NaMin - 1e-9 do
		local k = base * f
		local h = p.Takasa * k
		local want = p.Haba / s.MihonWidth * width * math.min(f, 1)
		local least = want * p.NagasaMin
		local preferred = math.max(p.Chushin * height / s.MihonHeight - (p.ObiUe + p.ObiTakasa / 2) * k, 0)
		-- 縦の候補は、見本の高さと、ほかの部品の下（顔の上端を下へそろえる所と、帯の上端を下へそろえる所）
		local ys = { preferred }
		for _, o in yokeru do
			for _, ue in { 0, p.ObiUe * k } do
				local y = o.y + o.height + gap - ue
				if y > preferred then
					table.insert(ys, y)
				end
			end
		end
		table.sort(ys)
		for _, y in ys do
			if y + h > soko + 1e-9 then
				break
			end
			local okiba: Okiba = { x = 0, y = y, scale = k, nagasa = 0 }
			local kao, obi = UchitoriMiseba.kaoHaniOf(okiba), UchitoriMiseba.obiOf(okiba)
			local fusagaru = false
			-- 帯は左端から、同じ高さの部品の手前まで
			local migi = width - margin
			for _, o in yokeru do
				fusagaru = fusagaru or TouchLayout.overlaps(kao, o, gap - 1e-6)
				if o.y < obi.y + obi.height + gap - 1e-6 and obi.y < o.y + o.height + gap - 1e-6 then
					migi = math.min(migi, o.x - gap)
				end
			end
			if not fusagaru and migi >= least - 1e-9 then
				return { x = 0, y = y * real, scale = k * real, nagasa = math.min(want, migi) / k }
			end
		end
		f -= s.Chijimi
	end
	return nil
end

-- 出しておく秒（消し始めるまで）と、消えきるまでの秒。危機の間は短い
function UchitoriMiseba.jikanOf(kiki: boolean): (number, number)
	local hold = if kiki then Config.UchitoriEnshutsu.MijikaiTime else Config.DaiEnshutsu.UchitoriTime
	return hold, hold + Config.DaiEnshutsu.Kieru
end

-- 出し方 kata の、入りの動きを早める倍率
local function hayasaOf(kata: Kata): number
	return if kata == "Mijikai" then Config.UchitoriEnshutsu.MijikaiHayasa else 1
end

-- 一閃の音を、素材の何秒目から鳴らすか。素材の一閃は IssenAt にあるので、入りを早めた短い版では、その分だけ先から鳴らす
function UchitoriMiseba.otoKaraOf(kata: Kata): number
	local at = Config.UchitoriEnshutsu.IssenAt
	return at - at / hayasaOf(kata)
end

-- 出し始めてから t 秒の 1 枚に、次の撃破をまとめる時の、続ける時刻。一閃の前なら中身だけを替えてそのまま進め、一閃の後なら
-- 顔の入りから流し直す（帯は伸びたまま）。演出の軽減では、現れきった所から出しておく秒を数え直す
function UchitoriMiseba.tsuzukiOf(t: number, kata: Kata): number
	local p = Config.UchitoriEnshutsu
	if kata == "Keigen" then
		return math.min(t, Config.Sumiobi.KeigenIn)
	end
	local hayasa = hayasaOf(kata)
	return if t * hayasa < p.IssenAt then t else p.KaoAt / hayasa
end

-- 出し始めてから t 秒の見え方。hold は出しておく秒、nobita はまとめて流し直した時（帯は伸びきっている）
function UchitoriMiseba.jotaiOf(t: number, hold: number, kata: Kata, nobita: boolean?): Jotai
	local p = Config.UchitoriEnshutsu
	local kieru = Config.DaiEnshutsu.Kieru
	local kie = clamp01((t - hold) / kieru)
	local jotai: Jotai = {
		mieru = t < hold + kieru,
		koi = 1 - kie,
		obi = 1,
		kao = 0,
		kaoX = 0,
		wareta = false,
		ware = 0,
		issen = nil,
		midashi = 1,
		midashiScale = 1,
		na = 1,
	}
	if kata == "Keigen" then
		jotai.koi *= clamp01(t / Config.Sumiobi.KeigenIn)
		return jotai
	end
	-- 短い版は、入りの動きを早めて、名を読ませる秒を残す
	local s = t * hayasaOf(kata)
	jotai.obi = if nobita then 1 else Sumiobi.easeOut(s / p.ObiIn)
	jotai.kao = clamp01((s - p.KaoAt) / p.KaoIn)
	jotai.kaoX = -p.KaoZure * (1 - Sumiobi.easeOut((s - p.KaoAt) / p.KaoIn))
	jotai.wareta = s >= p.IssenAt
	jotai.ware = p.WareZure * Sumiobi.easeOut((s - p.IssenAt) / p.WareByo) + p.WareKieru * kie
	local issen = (s - p.IssenAt) / p.IssenByo
	jotai.issen = if issen >= 0 and issen < 1 then issen else nil
	-- 叩き付け。始めはゆっくり、着く間際に速く
	local u = clamp01((s - p.MidashiAt) / p.MidashiIn)
	jotai.midashi = clamp01(u * 2)
	jotai.midashiScale = p.MidashiScale + (1 - p.MidashiScale) * u * u
	jotai.na = clamp01((s - p.NaAt) / p.NaIn)
	return jotai
end

return UchitoriMiseba
