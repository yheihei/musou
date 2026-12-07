--!strict
-- 墨帯のカットイン（#182 の PM判断 2026-10-22 15:37・15:47）。撃破の節目と自分の秘計の発動に、本人提供の見本（HTML の A
-- 「墨斬り」の千人撃破・秘計発動と、本人の GIF）の、画面の上寄りを横切る短い墨の帯を出す。置き場所と大きさ、各段の時刻の
-- 見え方、秘計の帯に出す文と名前の段の並べ方を決める。Roblox の API は使わない。表示はクライアントの SumiobiHyoji、値は
-- Config.luau の Sumiobi 節。
--
-- - 位置と大きさは見本の画面（1280×720）のピクセルで持ち、画面の大きさに合わせた倍率（scale）を掛ける。帯の長さ（nagasa）は
--   見本と同じく画面の幅の割合（節目は約 86%、秘計は約 82%）にする
-- - 節目の帯は画面の真ん中にそろえ、見本の上から 187 の高さを箱の縦の真ん中にする。墨の払いが左から約 0.12 秒で伸び、
--   0.08 秒から白から薄い金の大見出しが左から現れ（約 0.22 秒）、1.08 倍から戻る。0.12 秒から金の飛沫が広がって薄れる。
--   出しておく秒数（GekihaEnshutsu 節の FushimeTime）の後に Kieru 秒で薄くしながら少し上へ動かして消す。100ごと・500ごとは
--   見本の千人撃破より小さく出す（Kaku）
-- - 秘計の帯は画面の左端から、見本の上から 200 の高さを帯の縦の真ん中にする。帯が左から約 0.12 秒で伸び、0.08 秒から顔が
--   左から寄って現れ、0.14 秒から朱の「秘計」の印・秘計の名前・系統の札が左から現れ、0.26 秒から説明が現れる。HikeiTime 秒の後に
--   Kieru 秒で薄くしながら右へ動かして消す
-- - 置き場所は、ほかの部品（obstacles）と間をあけ、箱の下端を画面の高さの Soko の割合より下にしない（真ん中の主人公の体を
--   覆わない）。見本の高さに置けなければ、ほかの部品の下へずらし、入らなければ帯を短くし（NagasaMin まで）、文字ごと縮める
--   （大きい文字が TouchMojiMin を下回るまで）。それでも置けなければ nil（呼ぶ側は今までどおり端に縮める）
-- - PC は戦況・左下の体力の枠・右下の撃破と秘計の枚などを避け、ミニマップ・秘計の知らせ・固定札・部隊の詳細には
--   重ねてよい（見本の帯もミニマップと固定札の下の辺りに重なる。ミニマップより上、台詞と知らせより下に描く）。
--   タッチの配置は、操作ボタン・ジャンプボタン・秘計の枚・撃破・戦況・体力の枠を避ける（秘計の枚が左上にあるので、帯は
--   たいてい枚の下になる）
-- - 画面の上部の会話の枠（戦闘中の台詞と勝利の会話。KaiwaWaku）を出している間は、枠にも重ねない（#125 の PM判断 2026-11-10
--   18:03「会話は墨帯などと重ねない」）。枠を避ける部品の1つに足して置くので、帯は枠の下へ寄り、Soko より下へは出ず、入らなければ
--   縮め、それでも置けなければ nil（pcOkibaOf・touchOkibaOf の kaiwa）。枠を出していない間の置き場所は変えない。出している帯に
--   後から枠が掛かったか（kaiwaKakaruOf）と、枠を避けて下へ寄った高さ（kaiwaOshiOf）もここで決める
-- - 秘計の帯の説明は1行。読める下限の大きさでも入らない狭い画面（タッチの配置で、帯の右に操作ボタンが来て帯が短くなる画面）は、
--   末尾を省かずに折り返し、帯を下へ伸ばして中に入れる（setsumeiOkiOf。#144 の PM判断 2026-11-12）。
--   操作ボタンを出している配置（タッチの配置。端末の判断を渡さない、タッチ付きの PC の配置も）では、伸ばした帯と真下の押す
--   ボタンやほかの部品の間を ButtonAida 以上あける（#144 の PM判断 2026-11-13）。この配置では帯を消え際に右へ動かさず、
--   その場で薄れて消す（hikeiYokoNashiOf。PM判断 2026-11-13 13:47）ので、横は帯の範囲で比べる。部品の上端は整数の
--   ピクセルへ切り下げて数える（PM判断 2026-11-13 11:46）。下へ伸ばしきれない画面
--   （会話の枠の下へ縮めて置いた 4:3 に近い小さい画面など。枠との間をあけているのは帯の上へはみ出す顔なので、帯の上は空いて
--   いる）は、足りない分だけ帯と名前の段と説明を上へ寄せる（顔は動かさず、顔の上端より上へは出さない。上の部品との間は置く
--   ときと同じ）。上へ寄せても入らない画面（会話の枠 4 行と通常攻撃に挟まれる 39 画面）は、同じ候補の順で全文が入る
--   置き場所を選び直す（touchHikeiOkibaOf。帯を短くするか、少し小さく低くする。ほかの画面の置き場所は変えない）。どの候補でも
--   入らなければ、今までどおり1行で末尾を省く（総当たりの範囲には無い。Sumiobi.spec）。伸ばした帯は Soko（目安）を超えることがある。操作ボタンの無い PC の配置は 2026-11-12 の
--   決まりのまま（下へだけ伸ばし、ButtonAida も上へ伸ばす決まりも使わない。pcNobiYochiOf）
-- - 演出の軽減の間（節目だけ）は、伸ばす・寄せる・広げる・飛沫・動かすを止め、KeigenIn 秒で薄く出して Kieru 秒で薄く消す
-- - 上の大演出か危機で打ち切ったら、その時の見え方から Uchikiri 秒で薄くして消す

local BattleStatus = require("./BattleStatus")
local Config = require("./Config")
local Hikei = require("./Hikei")
local Jukurendo = require("./Jukurendo")
local KaoGraphic = require("./KaoGraphic")
local Moji = require("./Moji")
local TouchLayout = require("./TouchLayout")

export type Shurui = "Fushime" | "Hikei"
export type Rect = TouchLayout.Rect

-- 帯の置き場所
export type Okiba = {
	-- 箱の左上（画面のピクセル。安全な範囲の左上から）
	x: number,
	y: number,
	-- 見本のピクセルに掛ける倍率（画面のピクセル / 見本のピクセル）
	scale: number,
	-- 箱の幅（見本のピクセル）。帯の長さ
	nagasa: number,
}

-- 節目の帯の、時刻ごとの見え方
export type FushimeJotai = {
	-- 出しているか（消えきったら false）
	mieru: boolean,
	-- 全体の濃さ（0 は見えない、1 は見本どおり）
	koi: number,
	-- 墨の払いと大見出しの、左から見えている割合
	obi: number,
	moji: number,
	-- 大見出しの倍率
	mojiScale: number,
	-- 箱を縦に動かす距離（見本のピクセル。上へは負）
	zureY: number,
	-- 金の飛沫の濃さ（0 なら出さない）と倍率
	shibuki: number,
	shibukiScale: number,
}

-- 秘計の帯の、時刻ごとの見え方
export type HikeiJotai = {
	mieru: boolean,
	-- 帯・名前の段・説明の濃さ
	koi: number,
	-- 帯と名前の段の、左から見えている割合
	obi: number,
	mei: number,
	-- 帯・名前の段・説明を横に動かす距離（見本のピクセル）
	zureX: number,
	-- 顔の濃さと、横に動かす距離（見本のピクセル）
	kao: number,
	kaoX: number,
	-- 説明の濃さ（koi を掛ける前）
	setsumei: number,
}

-- 秘計の帯に出す文
export type HikeiMoji = {
	-- 秘計の名前・系統の札（系統の無い秘計は nil）・説明
	mei: string,
	fuda: string?,
	setsumei: string,
}

-- 秘計の帯の名前の段（朱の印・名前・系統の札）の並べ方（見本のピクセル）
export type MeiDan = {
	-- 左から出す切り抜きの左端（名前の段の左端 MeiX から。左へは負）と幅
	kiriX: number,
	kiriHaba: number,
	-- 切り抜きの中の、朱の印・名前・札の左端（札が無ければ fudaX は nil）
	inX: number,
	meiX: number,
	fudaX: number?,
}

local Sumiobi = {}

-- 秘計の帯の顔の表情（見本の GIF の金鬼は怒りの顔）
Sumiobi.KAO_HYOJO = "Ikari" :: KaoGraphic.Hyojo
-- 朱の印の文（日本語は縦に2字。文字の表の Sumiobi.In。#392）
function Sumiobi.inMoji(): string
	return Moji.get("Sumiobi.In")
end

-- 朱の印の幅（見本のピクセル）。今の言語の印の文の、いちばん長い行の幅（BattleStatus.textWidth の見積もり）に左右の余白
-- （日本語の印の InHaba から 1 字ぶんを引いた分）を足した幅で、InHaba より狭くはしない（#392。日本語の印は今までと同じ
-- 幅。英語の「Stratagem」は 1 字ぶんの幅に入らない）。言語では分けず、文の幅だけを今の言語で測る
function Sumiobi.inHabaOf(): number
	local h = Config.Sumiobi.Hikei
	local haba = 0
	for _, gyo in string.split(Sumiobi.inMoji(), "\n") do
		haba = math.max(haba, BattleStatus.textWidth(gyo, h.InSize))
	end
	return math.max(h.InHaba, haba + (h.InHaba - h.InSize))
end
-- 朱の印と系統の札の縁（UIStroke の Border。枠の外へ太さの分を描く）の太さ（見本のピクセル）
Sumiobi.IN_FUCHI = 2
Sumiobi.FUDA_FUCHI = 1
-- 名前の段の切り抜きで、縁の外に足す余裕（画面のピクセル）。部品の左端と大きさを画面のピクセルへ丸めると、端が 1 ずつずれる
local KIRI_YOYU = 2
-- 帯の長さが画面の幅に占める割合（見本の 1100 / 1280 と 1050 / 1280）
local function habaOf(shurui: Shurui): number
	local p = Config.Sumiobi
	return (if shurui == "Fushime" then p.Fushime.Haba else p.Hikei.Haba) / p.MihonWidth
end

-- 箱の高さ（見本のピクセル）
function Sumiobi.takasaOf(shurui: Shurui): number
	local p = Config.Sumiobi
	return if shurui == "Fushime" then p.Fushime.Takasa else p.Hikei.Takasa
end

-- 大きい文字（節目の大見出し・秘計の名前）の大きさ（見本のピクセル）
function Sumiobi.mojiSizeOf(shurui: Shurui): number
	local p = Config.Sumiobi
	return if shurui == "Fushime" then p.Fushime.MojiSize else p.Hikei.MeiSize
end

-- 節目の格 kaku（GekihaEnshutsu.kakuOf）の大きさの割合。秘計は 1
function Sumiobi.kakuScaleOf(shurui: Shurui, kaku: number?): number
	if shurui ~= "Fushime" then
		return 1
	end
	local list = Config.Sumiobi.Fushime.Kaku
	return list[math.clamp(kaku or #list, 1, #list)]
end

-- 箱の縦の真ん中にあたる、見本の画面の高さ（節目は箱の真ん中、秘計は帯の真ん中）と、それが箱の上端から何ピクセル下か
local function chushinOf(shurui: Shurui): (number, number)
	local p = Config.Sumiobi
	if shurui == "Fushime" then
		return p.Fushime.Chushin, p.Fushime.Takasa / 2
	end
	return p.Hikei.Chushin, p.Hikei.ObiUe + p.Hikei.ObiTakasa / 2
end

-- 画面（幅 width、高さ height）に見本を合わせる倍率。見本の画面の幅と高さの比の小さいほう（ScaleMax まで）
function Sumiobi.scaleOf(width: number, height: number): number
	local p = Config.Sumiobi
	return math.min(width / p.MihonWidth, height / p.MihonHeight, p.ScaleMax)
end

-- 箱の範囲（画面のピクセル）
function Sumiobi.hakoOf(shurui: Shurui, okiba: Okiba): Rect
	return {
		x = okiba.x,
		y = okiba.y,
		width = okiba.nagasa * okiba.scale,
		height = Sumiobi.takasaOf(shurui) * okiba.scale,
	}
end

-- 帯の範囲（画面のピクセル）。節目は墨の払い、秘計は墨の帯
function Sumiobi.obiOf(shurui: Shurui, okiba: Okiba): Rect
	local p = Config.Sumiobi
	local top, height
	if shurui == "Fushime" then
		top, height = p.Fushime.ObiUe, p.Fushime.ObiTakasa
	else
		top, height = p.Hikei.ObiUe, p.Hikei.ObiTakasa
	end
	return {
		x = okiba.x,
		y = okiba.y + top * okiba.scale,
		width = okiba.nagasa * okiba.scale,
		height = height * okiba.scale,
	}
end

-- 横の範囲 left から right のうち、縦の範囲 y から y + h で obstacles と gap 以上あけられる区間（左から順）
local function akiOf(
	y: number,
	h: number,
	left: number,
	right: number,
	obstacles: { Rect },
	gap: number
): { { number } }
	local spans: { { number } } = { { left, right } }
	for _, o in obstacles do
		if not (o.y < y + h + gap and y < o.y + o.height + gap) then
			continue
		end
		local a, b = o.x - gap, o.x + o.width + gap
		local nextSpans: { { number } } = {}
		for _, span in spans do
			if b <= span[1] or a >= span[2] then
				table.insert(nextSpans, span)
			else
				if a > span[1] then
					table.insert(nextSpans, { span[1], a })
				end
				if b < span[2] then
					table.insert(nextSpans, { b, span[2] })
				end
			end
		end
		spans = nextSpans
	end
	return spans
end

-- 秘計の帯の顔の範囲（箱の左上 x, y、倍率 k。obstacles と同じ座標）。顔は帯の上へはみ出す
local function kaoRectOf(x: number, y: number, k: number): Rect
	local h = Config.Sumiobi.Hikei
	return { x = x + h.KaoX * k, y = y, width = h.KaoSize * k, height = h.Takasa * k }
end

-- 画面（幅 width・高さ height。obstacles と同じ座標）に、見本の大きさ（節目は千人撃破の大きさ）の帯を置く。real は画面の
-- ピクセルへ直す倍率（タッチの配置の倍率。PC は 1）。見本の大きさから Chijimi ずつ縦横そろえて縮め、大きい文字が実際の画面で
-- TouchMojiMin を下回る手前まで試す。縦は見本の高さ（ほかの部品に掛かれば、その下へずらす）、横は節目は真ん中、秘計は左端から。
-- 帯はほかの部品を避けて、見本の長さから NagasaMin まで短くしてよい。節目は箱（大見出しは帯より背が高い）、秘計は帯と顔
-- （帯の上へはみ出す）がほかの部品と間をあける。置けなければ nil。ukeru を渡すと、それが true を返す最初の候補を返す
-- （候補の順は同じ。渡さなければ最初の候補）
local function okibaOf(
	shurui: Shurui,
	width: number,
	height: number,
	obstacles: { Rect },
	gap: number,
	margin: number,
	real: number,
	ukeru: ((Okiba) -> boolean)?
): Okiba?
	local p = Config.Sumiobi
	local base = Sumiobi.scaleOf(width, height)
	local chushin, chushinInHako = chushinOf(shurui)
	local takasa = Sumiobi.takasaOf(shurui)
	local mojiSize = Sumiobi.mojiSizeOf(shurui)
	-- 避ける範囲の上端（箱の上端から）。節目は箱、秘計は帯（顔は別に確かめる）
	local ue = if shurui == "Fushime" then 0 else p.Hikei.ObiUe
	local soko = height * p.Soko
	local f = 1
	while f > 1e-9 do
		local k = base * f
		if mojiSize * k * real < p.TouchMojiMin - 1e-9 then
			break
		end
		local h = takasa * k
		-- 帯の長さ（このとき画面で占める幅）と、短くしてよい下限
		local want = habaOf(shurui) * width * f
		local least = want * p.NagasaMin
		local preferred = chushin * (height / p.MihonHeight) - chushinInHako * k
		local ys = { preferred }
		for _, o in obstacles do
			local below = o.y + o.height + gap
			for _, offset in { 0, ue * k } do
				if below - offset > preferred then
					table.insert(ys, below - offset)
				end
			end
		end
		table.sort(ys)
		for _, y in ys do
			if y < 0 or y + h > soko + 1e-9 then
				continue
			end
			if shurui == "Hikei" then
				local kao = kaoRectOf(0, y, k)
				local blocked = false
				for _, o in obstacles do
					if TouchLayout.overlaps(kao, o, gap - 1e-6) then
						blocked = true
						break
					end
				end
				if blocked then
					continue
				end
			end
			local left = if shurui == "Fushime" then margin else 0
			for _, span in akiOf(y + ue * k, h - ue * k, left, width - margin, obstacles, gap) do
				local spanWidth = span[2] - span[1]
				if spanWidth < least - 1e-9 then
					continue
				end
				local w = math.min(want, spanWidth)
				local x
				if shurui == "Fushime" then
					-- 真ん中にそろえ、空きの中へ寄せる。右の限りは span[1] からの余り（0 以上）で数える。span[2] - w で数えると、
					-- 空きをちょうど使い切る帯（w が spanWidth）で端数が span[1] をわずかに下回り、math.clamp が「max が min より
					-- 小さい」で止まった（#144。タブレットの詰めた操作ボタンの左に帯を置く 930x485 など）
					x = span[1] + math.clamp((width - w) / 2 - span[1], 0, spanWidth - w)
				elseif span[1] > 0 then
					-- 秘計の帯は画面の左端から出す
					continue
				else
					x = 0
				end
				local okiba: Okiba = { x = x * real, y = y * real, scale = k * real, nagasa = w / k }
				if not ukeru or ukeru(okiba) then
					return okiba
				end
			end
		end
		f -= p.Chijimi
	end
	return nil
end

-- 節目の格の大きさ kakuScale の置き場所。千人撃破の大きさの置き場所 okiba の箱の真ん中を動かさずに、帯の長さ（見本の
-- ピクセル）はそのままで縮める（小さい箱は千人撃破の箱の中に収まるので、ほかの部品にも掛からない）
function Sumiobi.kakuOkibaOf(shurui: Shurui, okiba: Okiba, kakuScale: number): Okiba
	if kakuScale == 1 then
		return okiba
	end
	local takasa = Sumiobi.takasaOf(shurui)
	local cx = okiba.x + okiba.nagasa * okiba.scale / 2
	local cy = okiba.y + takasa * okiba.scale / 2
	local scale = okiba.scale * kakuScale
	return {
		x = cx - okiba.nagasa * scale / 2,
		y = cy - takasa * scale / 2,
		scale = scale,
		nagasa = okiba.nagasa,
	}
end

-- PC の窓で避ける部品（安全な範囲のピクセル）。戦況・左下の体力の枠・右下の撃破と秘計の枚（左下の枠の上の
-- 操作の案内は #182 の PM判断 2026-10-22 18:46 で消した）。
-- ミニマップ・秘計の知らせ・固定札・部隊の詳細には重ねてよい（見本の帯もミニマップに重なる）。出している会話の枠は
-- pcOkibaOf が足す
function Sumiobi.pcObstaclesOf(width: number, height: number, hikeiCount: number): { Rect }
	local screens = TouchLayout.pcScreensOf(width, height, hikeiCount)
	local list: { Rect } = {}
	for _, name in { "BattleStatus", "Status", "Gekihasu", "Hikei" } do
		local r = screens[name]
		if r then
			table.insert(list, r)
		end
	end
	return list
end

-- PC の窓（安全な範囲の実際の大きさ width x height）での帯の置き場所。hikeiCount は右下に出している秘計の枚の数、kaku は
-- 節目の格（秘計は省く）、kaiwa は出している会話の枠の範囲（安全な範囲のピクセル。出していなければ省く）で、避ける部品に足す
function Sumiobi.pcOkibaOf(
	shurui: Shurui,
	width: number,
	height: number,
	hikeiCount: number,
	kaku: number?,
	kaiwa: Rect?
): Okiba?
	local obstacles = Sumiobi.pcObstaclesOf(width, height, hikeiCount)
	if kaiwa then
		table.insert(obstacles, kaiwa)
	end
	local okiba = okibaOf(shurui, width, height, obstacles, Config.SmallScreen.Gap, Config.SmallScreen.Margin, 1)
	return if okiba then Sumiobi.kakuOkibaOf(shurui, okiba, Sumiobi.kakuScaleOf(shurui, kaku)) else nil
end

-- タッチの配置で避ける部品（設計の大きさ）と、その名前。操作ボタン・ジャンプボタン（右下の角まで）・秘計の枚・撃破・戦況・
-- 体力の枠
local function touchObstaclesOf(layout: TouchLayout.Layout): ({ Rect }, { string })
	local jump = layout.jump
	local list: { Rect } = {
		layout.attack,
		layout.chargeKogeki,
		layout.guard,
		layout.ougi,
		{ x = jump.x, y = jump.y, width = layout.width - jump.x, height = layout.height - jump.y },
	}
	local names = { "Attack", "ChargeKogeki", "Guard", "Ougi", "Jump" }
	for i, card in layout.hikei do
		table.insert(list, card)
		table.insert(names, `Hikei{i}`)
	end
	local screens = TouchLayout.screensOf(layout.width, layout.height, nil, layout.scale)
	for _, name in { "BattleStatus", "Gekihasu", "Status" } do
		table.insert(list, screens[name])
		table.insert(names, name)
	end
	return list, names
end

-- タッチの配置で避ける部品（設計の大きさ）
function Sumiobi.touchObstaclesOf(layout: TouchLayout.Layout): { Rect }
	return (touchObstaclesOf(layout))
end

-- タッチの配置（TouchLayout.compute の結果）での帯の置き場所（画面のピクセル）。置けなければ nil。kaiwa は出している会話の枠の
-- 範囲（画面のピクセル。出していなければ省く）で、設計の大きさに直して避ける部品に足す
function Sumiobi.touchOkibaOf(shurui: Shurui, layout: TouchLayout.Layout, kaku: number?, kaiwa: Rect?): Okiba?
	local p = Config.TouchControls
	local obstacles = Sumiobi.touchObstaclesOf(layout)
	if kaiwa then
		local s = layout.scale
		table.insert(
			obstacles,
			{ x = kaiwa.x / s, y = kaiwa.y / s, width = kaiwa.width / s, height = kaiwa.height / s }
		)
	end
	local okiba = okibaOf(shurui, layout.width, layout.height, obstacles, p.Gap, p.Margin, layout.scale)
	return if okiba then Sumiobi.kakuOkibaOf(shurui, okiba, Sumiobi.kakuScaleOf(shurui, kaku)) else nil
end

-- 置き場所 okiba に出している帯が、会話の枠 kaiwa（画面のピクセル。出していなければ nil）に掛かるか。節目は箱、秘計は帯と顔
-- （置くときに間をあける範囲と同じ）。出している帯に後から枠が出た・伸びたときに、置き直すかを決める。nobi と ue は、説明を
-- 折り返して秘計の帯を伸ばした高さと、そのうち上へ伸ばした分（見本のピクセル。省くと伸ばしていない帯）
function Sumiobi.kaiwaKakaruOf(shurui: Shurui, okiba: Okiba, kaiwa: Rect?, nobi: number?, ue: number?): boolean
	if not kaiwa then
		return false
	end
	if shurui == "Fushime" then
		return TouchLayout.overlaps(Sumiobi.hakoOf(shurui, okiba), kaiwa)
	end
	return TouchLayout.overlaps(Sumiobi.nobiObiOf(okiba, nobi or 0, ue), kaiwa)
		or TouchLayout.overlaps(kaoRectOf(okiba.x, okiba.y, okiba.scale), kaiwa)
end

-- 会話の枠を避けた置き場所 okiba の帯が、枠を出していないときの置き場所 moto から下へ寄った高さ（画面のピクセル。帯の上端で
-- 測る。寄っていなければ 0）
function Sumiobi.kaiwaOshiOf(shurui: Shurui, okiba: Okiba, moto: Okiba): number
	return Sumiobi.obiOf(shurui, okiba).y - Sumiobi.obiOf(shurui, moto).y
end

-- 出しておく秒数（消し始めるまで）と、消えきるまでの秒数。節目は格 kaku の秒数
function Sumiobi.jikanOf(shurui: Shurui, kaku: number?): (number, number)
	local kieru = Config.DaiEnshutsu.Kieru
	if shurui == "Hikei" then
		local hold = Config.DaiEnshutsu.HikeiTime
		return hold, hold + kieru
	end
	local times = Config.GekihaEnshutsu.FushimeTime
	local hold = times[math.clamp(kaku or #times, 1, #times)]
	return hold, hold + kieru
end

local function clamp01(value: number): number
	return math.clamp(value, 0, 1)
end

-- 見本の時間指定の、終わりへ向けて緩める動き（1 - (1 - u)^3。Roblox の Cubic の Out と同じ）
function Sumiobi.easeOut(u: number): number
	local v = clamp01(u)
	return 1 - (1 - v) ^ 3
end

-- 節目の帯の、出し始めてから t 秒の見え方。hold は出しておく秒数、keigen は演出の軽減の間か
function Sumiobi.fushimeJotaiOf(t: number, hold: number, keigen: boolean): FushimeJotai
	local p = Config.Sumiobi
	local f = p.Fushime
	local kieru = Config.DaiEnshutsu.Kieru
	local jotai: FushimeJotai = {
		mieru = t >= 0 and t < hold + kieru,
		koi = 0,
		obi = 0,
		moji = 0,
		mojiScale = 1,
		zureY = 0,
		shibuki = 0,
		shibukiScale = f.ShibukiScale[1],
	}
	if not jotai.mieru then
		return jotai
	end
	local u = if t > hold then clamp01((t - hold) / kieru) else 0
	if keigen then
		jotai.obi, jotai.moji = 1, 1
		jotai.koi = if t > hold then 1 - u else clamp01(t / p.KeigenIn)
		return jotai
	end
	jotai.koi = 1 - u
	jotai.zureY = -f.Zure * u
	jotai.obi = Sumiobi.easeOut(t / f.ObiIn)
	jotai.moji = Sumiobi.easeOut((t - f.MojiAt) / f.MojiIn)
	jotai.mojiScale = f.MojiScale - (f.MojiScale - 1) * Sumiobi.easeOut((t - f.MojiAt) / f.MojiScaleTime)
	if t >= f.ShibukiAt and t <= f.ShibukiAt + f.ShibukiTime then
		local s = (t - f.ShibukiAt) / f.ShibukiTime
		jotai.shibuki = 1 - s
		jotai.shibukiScale = f.ShibukiScale[1] + (f.ShibukiScale[2] - f.ShibukiScale[1]) * Sumiobi.easeOut(s)
	end
	return jotai
end

-- 秘計の帯の、出し始めてから t 秒の見え方。hold は出しておく秒数
function Sumiobi.hikeiJotaiOf(t: number, hold: number): HikeiJotai
	local h = Config.Sumiobi.Hikei
	local kieru = Config.DaiEnshutsu.Kieru
	local jotai: HikeiJotai = {
		mieru = t >= 0 and t < hold + kieru,
		koi = 0,
		obi = 0,
		mei = 0,
		zureX = 0,
		kao = 0,
		kaoX = -h.KaoZure,
		setsumei = 0,
	}
	if not jotai.mieru then
		return jotai
	end
	local kieteiru = t > hold
	local u = if kieteiru then clamp01((t - hold) / kieru) else 0
	local zure = if kieteiru then Sumiobi.hikeiZureOf() * Sumiobi.easeOut(u) else 0
	jotai.koi = 1 - u
	jotai.zureX = zure
	jotai.obi = Sumiobi.easeOut(t / h.ObiIn)
	jotai.mei = Sumiobi.easeOut((t - h.MeiAt) / h.MeiIn)
	jotai.setsumei = clamp01((t - h.SetsumeiAt) / h.SetsumeiFade)
	if t < h.KaoAt then
		jotai.kao = 0
		jotai.kaoX = -h.KaoZure
	elseif kieteiru then
		jotai.kao = 1 - u
		jotai.kaoX = zure
	else
		jotai.kao = clamp01((t - h.KaoAt) / h.KaoFade)
		jotai.kaoX = -h.KaoZure + h.KaoZure * Sumiobi.easeOut((t - h.KaoAt) / h.KaoSlide)
	end
	return jotai
end

-- 節目の墨の払いの形（見本の HTML の千人撃破の SVG。幅 1100・高さ 130 の中の道筋）。上の縁は左端 (0, 74) から 2本の3次ベジェで
-- 右端 (1100, 48) へ、右の先は (1090, 66) へ折り返し、下の縁は3本の3次ベジェで左端へ戻る。左が丸く太く、右へ細く尖る
local OBI_UE: { { number } } = {
	{ 0, 74, 120, 44, 300, 34, 520, 38 },
	{ 520, 38, 760, 42, 960, 30, 1100, 48 },
}
local OBI_SHITA: { { number } } = {
	{ 1090, 66, 960, 74, 820, 82, 640, 88 },
	{ 640, 88, 420, 96, 200, 102, 30, 104 },
	{ 30, 104, 14, 102, 4, 90, 0, 74 },
}
-- 金の細線（見本の M12 68 C300 36, 700 40, 1088 50）
local KIN_SEN: { number } = { 12, 68, 300, 36, 700, 40, 1088, 50 }
-- 墨の払いを縦に切る幅。両端の丸みと尖りは細かく、真ん中は粗く切る（見本の SVG のピクセル）
local KIRI_HASHI = 6
local KIRI_HASHI_HABA = 60
local KIRI_NAKA = 20

-- 見本の SVG の幅（墨の払いの形の横の長さ）
Sumiobi.OBI_SVG_HABA = 1100

-- 3次ベジェ（c は始点・2つの制御点・終点の x, y を並べたもの）の t の点
local function bezier(c: { number }, t: number): (number, number)
	local u = 1 - t
	local a, b, d, e = u * u * u, 3 * u * u * t, 3 * u * t * t, t * t * t
	return a * c[1] + b * c[3] + d * c[5] + e * c[7], a * c[2] + b * c[4] + d * c[6] + e * c[8]
end

-- 曲線の並び curves をたどった点（x の順）
local function tenOf(curves: { { number } }, extra: { { number } }?): { { number } }
	local list: { { number } } = {}
	for _, c in curves do
		for step = 0, 40 do
			local x, y = bezier(c, step / 40)
			table.insert(list, { x, y })
		end
	end
	for _, point in extra or {} do
		table.insert(list, point)
	end
	table.sort(list, function(a, b)
		return a[1] < b[1]
	end)
	return list
end

-- 点の並び（x の順）の、横の位置 x の高さ（線でつなぐ）
local function takasaAt(list: { { number } }, x: number): number
	if x <= list[1][1] then
		return list[1][2]
	end
	for index = 2, #list do
		local a, b = list[index - 1], list[index]
		if x <= b[1] then
			if b[1] - a[1] < 1e-9 then
				return b[2]
			end
			return a[2] + (b[2] - a[2]) * (x - a[1]) / (b[1] - a[1])
		end
	end
	return list[#list][2]
end

export type Kiri = {
	-- 縦に切った1枚の左端と幅、上端と下端（見本の SVG のピクセル）
	x: number,
	width: number,
	top: number,
	bottom: number,
}

-- 節目の墨の払いの形を、縦に切った長方形の並びにしたもの（左から順。隣とすき間なく並ぶ）。1枚の上端と下端は、その幅の中の
-- 縁の一番外側（形を少し大きめに覆う）
function Sumiobi.fushimeKatachiOf(): { Kiri }
	local ue = tenOf(OBI_UE)
	local shita = tenOf(OBI_SHITA, { { 1100, 48 } })
	local xs: { number } = {}
	local x = 0
	while x < Sumiobi.OBI_SVG_HABA - 1e-9 do
		table.insert(xs, x)
		local hashi = x < KIRI_HASHI_HABA or x >= Sumiobi.OBI_SVG_HABA - KIRI_HASHI_HABA
		x = math.min(x + (if hashi then KIRI_HASHI else KIRI_NAKA), Sumiobi.OBI_SVG_HABA)
	end
	table.insert(xs, Sumiobi.OBI_SVG_HABA)
	local list: { Kiri } = {}
	for index = 1, #xs - 1 do
		local a, b = xs[index], xs[index + 1]
		local top = math.min(takasaAt(ue, a), takasaAt(ue, b), takasaAt(ue, (a + b) / 2))
		local bottom = math.max(takasaAt(shita, a), takasaAt(shita, b), takasaAt(shita, (a + b) / 2))
		table.insert(list, { x = a, width = b - a, top = top, bottom = math.max(bottom, top) })
	end
	return list
end

-- 節目の金の細線を count 本の直線に分けた、それぞれの端（x1, y1, x2, y2。見本の SVG のピクセル）
function Sumiobi.fushimeKinSenOf(count: number): { { number } }
	local list: { { number } } = {}
	local px, py = bezier(KIN_SEN, 0)
	for step = 1, count do
		local x, y = bezier(KIN_SEN, step / count)
		table.insert(list, { px, py, x, y })
		px, py = x, y
	end
	return list
end

-- 打ち切ってから dt 秒の、濃さに掛ける割合（Uchikiri 秒で 0）
function Sumiobi.uchikiriOf(dt: number): number
	return 1 - clamp01(dt / Config.Sumiobi.Uchikiri)
end

-- 秘計 id の帯に出す文。名前、系統の札（熟練度の系統の名前。見本の兵糧庫の「堅牢」）、説明。説明は選択画面の全文
-- （Hikei.describe）でなく、効果と対象が分かる短い一文（Hikei.tanbunOf。#182 の PM判断 2026-10-22 17:45）。発動のほかの
-- 場面で別の短い文を出すときは setsumei に渡す。定義に無い秘計は nil
function Sumiobi.hikeiMojiOf(id: string, setsumei: string?): HikeiMoji?
	local definition = Hikei.get(id)
	if not definition then
		return nil
	end
	local keito = Jukurendo.keitoOf(id)
	return {
		mei = Hikei.nameOf(id),
		fuda = if keito then Jukurendo.names[keito] else nil,
		setsumei = setsumei or Hikei.tanbunOf(id),
	}
end

-- 秘計の帯の顔の画像。操作キャラクター characterId（Player の Attribute の CharacterId）の怒りの表情。登録の無いキャラクターは nil
function Sumiobi.kaoOf(characterId: unknown): string?
	if type(characterId) ~= "string" then
		return nil
	end
	return KaoGraphic.imageOf(characterId, Sumiobi.KAO_HYOJO)
end

-- 太さ fuchi（見本のピクセル）の縁を、倍率 scale の画面で切り抜きの内に入れる余白（見本のピクセル）。縁の画面での太さに
-- KIRI_YOYU を足して倍率で割り戻す。縁が UIScale で細くならない場合も入るよう、倍率が 1 より小さい画面でも縁は縮めずに数える
local function kiriYoyuOf(fuchi: number, scale: number): number
	return (math.ceil(fuchi * math.max(scale, 1)) + KIRI_YOYU) / scale
end

-- 秘計の帯の名前の段を並べる。meiHaba は名前の欄の幅（文の幅と縁取りの分）、fudaHaba は系統の札の幅（文の幅と内側の余白。
-- 縁を含まない。札が無ければ nil）、scale は倍率。印・名前・札は MeiX から Kan ずつあけて詰める。左から出す切り抜きは、
-- 印の左の縁と札の右の縁（札が無ければ名前の右端）の外に余白をとり、画面のピクセルへ丸めても縁を切らない（#182。前は印の左に
-- 余白が無く、札の右は見本の 1 ピクセルで、縁の外側が切れた）。切り抜きを左へ広げた分だけ中の部品を右へずらし、画面での
-- 位置は変えない
function Sumiobi.meiDanOf(meiHaba: number, fudaHaba: number?, scale: number): MeiDan
	local h = Config.Sumiobi.Hikei
	local hidari = kiriYoyuOf(Sumiobi.IN_FUCHI, scale)
	local meiX = hidari + Sumiobi.inHabaOf() + h.Kan
	local migi = meiX + meiHaba
	local fudaX: number? = nil
	if fudaHaba then
		local x = migi + h.Kan
		fudaX = x
		migi = x + fudaHaba
	end
	return {
		kiriX = -hidari,
		kiriHaba = migi + kiriYoyuOf(Sumiobi.FUDA_FUCHI, scale),
		inX = hidari,
		meiX = meiX,
		fudaX = fudaX,
	}
end

-- 説明の文字の大きさ（見本のピクセル）。text を、帯の長さ nagasa の SetsumeiHaba までに入れる。入らなければ実際の画面で読める
-- 下限（SmallScreen 節の MinTextSize を scale で割った大きさ）まで縮め、それでも入らなければ下限のまま（呼ぶ側が末尾を省く）。
-- measure は見本のピクセルの文字の大きさで測った文の幅。2つ目の戻り値は、説明を入れる幅（見本のピクセル）
function Sumiobi.setsumeiSizeOf(
	text: string,
	nagasa: number,
	scale: number,
	measure: (string, number) -> number
): (number, number)
	local h = Config.Sumiobi.Hikei
	local box = nagasa * h.SetsumeiHaba - h.MeiX
	local size = h.SetsumeiSize
	local floor = Config.SmallScreen.MinTextSize / scale
	local least = math.max(size, floor)
	local width = measure(text, least)
	if width <= box or width <= 0 then
		return least, box
	end
	return math.max(floor, math.floor(least * box / width)), box
end

-- 説明の置き方（見本のピクセル）
export type SetsumeiOki = {
	-- 文字の大きさと、説明を入れる幅
	size: number,
	box: number,
	-- 折り返すか（1行に入らない）と、説明の高さ（1行なら文字の大きさ）
	orikaeshi: boolean,
	takasa: number,
	-- 帯を伸ばす高さ（折り返した説明を帯の中に入れる。折り返さなければ 0）
	nobi: number,
	-- 伸ばす高さのうち、上へ伸ばす分（帯の上端・名前の段・説明を上へ寄せる高さ。下へ伸ばしきれる画面は 0）
	ue: number,
	-- 末尾を省くか（1行に入らず、帯を伸ばす余地も無い。今までどおり1行で末尾を省く）
	habuku: boolean,
}

-- 説明 text の置き方。1行に入る（setsumeiSizeOf の大きさで欄の幅 box 以下）なら今までどおり1行。読める下限の大きさでも
-- 入らなければ、末尾を省かずに下限の大きさのまま折り返し、説明の下に SetsumeiShita をあけるだけ帯を下へ伸ばす（#144 の PM判断
-- 2026-11-12「通知側を折り返して全文を読めるようにする。本文を削らない」）。置き場所（Okiba）は文によらず変えない（実発火の
-- つなぎと会話の枠の置き直しが、出している帯の文だけを替えるため）。measure は setsumeiSizeOf と同じ、takasaOf は文字の大きさ
-- size で幅 box に折り返した文の高さ（どちらも見本のピクセル）。yochi は帯を下へ伸ばせる高さ、yochiUe は上へ伸ばせる高さ
-- （pcNobiYochiOf・touchNobiYochiOf の1つ目と2つ目。yochi を省くと限りなし、yochiUe を省くと上へは伸ばさない）。伸ばす高さが
-- yochi を超えるなら、超えた分だけ上へ伸ばし（ue。#144 の PM判断 2026-11-13「置き場所で合わせ、文字の削除・縮小で合わせない」）、
-- それも yochiUe を超えるなら、押すボタンやほかの部品に掛けずに、今までどおり1行で末尾を省く（habuku）。yochi が負（伸ばす前の
-- 帯の下端が、もう真下の部品に ButtonAida より近い。touchNobiYochiOf）なら、ue は nobi を超え、帯の下端もその分だけ上がる
function Sumiobi.setsumeiOkiOf(
	text: string,
	nagasa: number,
	scale: number,
	measure: (string, number) -> number,
	takasaOf: (string, number, number) -> number,
	yochi: number?,
	yochiUe: number?
): SetsumeiOki
	local h = Config.Sumiobi.Hikei
	local size, box = Sumiobi.setsumeiSizeOf(text, nagasa, scale, measure)
	if measure(text, size) <= box then
		return { size = size, box = box, orikaeshi = false, takasa = size, nobi = 0, ue = 0, habuku = false }
	end
	local takasa = math.max(takasaOf(text, size, box), size)
	local nobi = math.max(h.SetsumeiY + takasa + h.SetsumeiShita - h.Takasa, 0)
	local ue = 0
	if yochi and nobi > yochi + 1e-6 then
		ue = nobi - yochi
		if ue > (yochiUe or 0) + 1e-6 then
			return { size = size, box = box, orikaeshi = false, takasa = size, nobi = 0, ue = 0, habuku = true }
		end
	end
	return { size = size, box = box, orikaeshi = true, takasa = takasa, nobi = nobi, ue = ue, habuku = false }
end

-- PC の窓（操作ボタンを出していない配置）で、置き場所 okiba の秘計の帯を下へ伸ばせる高さ（見本のピクセル）。帯の下端から、
-- 帯と横が重なる真下の部品 obstacles（画面のピクセル）の上端か、画面の下端 height まで。帯の横にある部品は数えない。
-- ButtonAida・消え際の横ずれ・丸め・上へ伸ばす決まりは、操作ボタンを出している配置だけ（#144 の PM判断 2026-11-13 11:46。
-- ここは 2026-11-12 の決まりのまま）
local function pcYochiOf(okiba: Okiba, obstacles: { Rect }, height: number): number
	local obi = Sumiobi.obiOf("Hikei", okiba)
	local shita = obi.y + obi.height
	local yochi = height - shita
	for _, o in obstacles do
		if o.x < obi.x + obi.width and obi.x < o.x + o.width and o.y + o.height > shita then
			yochi = math.min(yochi, o.y - shita)
		end
	end
	return math.max(yochi, 0) / okiba.scale
end

-- PC の窓（pcOkibaOf と同じ引数）で、置き場所 okiba の秘計の帯を下へ伸ばせる高さと、上へ伸ばせる高さ（見本のピクセル）。
-- 操作ボタンの無い配置は上へ伸ばさない（2つ目はいつも 0。下へ伸ばしきれなければ、今までどおり1行で末尾を省く）
function Sumiobi.pcNobiYochiOf(
	okiba: Okiba,
	width: number,
	height: number,
	hikeiCount: number,
	kaiwa: Rect?
): (number, number)
	local obstacles = Sumiobi.pcObstaclesOf(width, height, hikeiCount)
	if kaiwa then
		table.insert(obstacles, kaiwa)
	end
	return pcYochiOf(okiba, obstacles, height), 0
end

-- 部品の範囲 o（画面のピクセル）が、秘計の帯の範囲 hani と横に重なるか。実際の画面では操作ボタンの左上が
-- 整数のピクセルへ切り下がる（560x465 の Studio の実測で、チャージ攻撃の上端 262.5 が 262、ガードの左端 325.5 が 325）ので、
-- 部品の左端は切り下げて比べる
local function yokoKasanaru(hani: Rect, o: Rect): boolean
	return math.floor(o.x) < hani.x + hani.width and hani.x < o.x + o.width
end

-- タッチの配置（操作ボタンを出している配置）で、置き場所 okiba の秘計の帯を下へ伸ばせる高さと、上へ伸ばせる高さ（画面の
-- ピクセル）。buhin は部品（画面のピクセル）、height は画面の高さ、gap は置くときにほかの部品とあける間。
-- - 横は、帯の範囲で比べる。操作ボタンを出している配置では、消え際に帯を右へ動かさない（薄れるだけ。hikeiYokoNashiOf。
--   #144 の PM判断 2026-11-13 13:47）ので、出始めから消えるまで帯の範囲は変わらない
-- - 下は、帯の下端から、真下の部品（上端が帯の下端より下）の上端の ButtonAida 手前か、画面の下端まで。部品の上端は整数の
--   ピクセルへ切り下げて数える（帯は小数のまま出るので、帯の下端が「切り下げた上端 - ButtonAida」以下なら、実際の画面で測っても
--   ButtonAida 以上あく）。伸ばす前の帯の下端がもう ButtonAida より近ければ負（帯の下端をその分だけ上げる。setsumeiOkiOf）
-- - 上は、帯の上端から、顔の上端（箱の上端）か、真上の部品（下端が帯の上端より上で、横が gap より近い）の下端の gap 手前まで
--   （部品の下端は切り上げて数える）
local function touchYochiOf(okiba: Okiba, buhin: { Rect }, height: number, gap: number): (number, number)
	local hani = Sumiobi.obiOf("Hikei", okiba)
	local shita = hani.y + hani.height
	local aida = Config.Sumiobi.Hikei.ButtonAida
	local yochi = math.floor(height) - shita
	local ue = hani.y - math.max(okiba.y, 0)
	for _, o in buhin do
		local soko = o.y + o.height
		if yokoKasanaru(hani, o) and o.y >= shita - 1e-6 then
			yochi = math.min(yochi, math.floor(o.y) - aida - shita)
		end
		if
			soko <= hani.y + 1e-6
			and math.floor(o.x) < hani.x + hani.width + gap - 1e-6
			and hani.x - gap + 1e-6 < o.x + o.width
		then
			ue = math.min(ue, hani.y - math.ceil(soko) - gap)
		end
	end
	return yochi, math.max(ue, 0)
end

-- タッチの配置の部品（画面のピクセル）と名前。kaiwa は出している会話の枠（画面のピクセル）
local function touchBuhinOf(layout: TouchLayout.Layout, kaiwa: Rect?): ({ Rect }, { string })
	local s = layout.scale
	local list: { Rect } = {}
	local obstacles, names = touchObstaclesOf(layout)
	for _, o in obstacles do
		table.insert(list, { x = o.x * s, y = o.y * s, width = o.width * s, height = o.height * s })
	end
	if kaiwa then
		table.insert(list, kaiwa)
		table.insert(names, "Kaiwa")
	end
	return list, names
end

-- タッチの配置（touchOkibaOf と同じ引数。操作ボタンを出している配置）で、置き場所 okiba の秘計の帯を下へ伸ばせる高さと、
-- 上へ伸ばせる高さ（見本のピクセル）。押すボタンの範囲は見えるボタンと同じ（TouchControlsController はボタンの枠をそのまま
-- 押す範囲にする）。下へ伸ばせる高さは、伸ばす前の帯がもう真下の部品に ButtonAida より近ければ負
function Sumiobi.touchNobiYochiOf(okiba: Okiba, layout: TouchLayout.Layout, kaiwa: Rect?): (number, number)
	local s = layout.scale
	local buhin = touchBuhinOf(layout, kaiwa)
	local yochi, ue = touchYochiOf(okiba, buhin, layout.height * s, Config.TouchControls.Gap * s)
	return yochi / okiba.scale, ue / okiba.scale
end

-- タッチの配置（操作ボタンを出している配置）での説明の置き方（setsumeiOkiOf と同じ。text・measure・takasaOf も同じ）。
-- 入らなければ、今までどおり1行で末尾を省く（habuku。置き場所を選び直すのは touchHikeiOkibaOf）
function Sumiobi.touchSetsumeiOkiOf(
	text: string,
	okiba: Okiba,
	layout: TouchLayout.Layout,
	kaiwa: Rect?,
	measure: (string, number) -> number,
	takasaOf: (string, number, number) -> number
): SetsumeiOki
	local yochi, yochiUe = Sumiobi.touchNobiYochiOf(okiba, layout, kaiwa)
	return Sumiobi.setsumeiOkiOf(text, okiba.nagasa, okiba.scale, measure, takasaOf, yochi, yochiUe)
end

-- タッチの配置（操作ボタンを出している配置）で、説明 text を出す秘計の帯の置き場所（画面のピクセル。置けなければ nil）。
-- いつもの置き場所（touchOkibaOf）で全文が入ればそれ。入らない画面（会話の枠 4 行と通常攻撃に挟まれる画面など）だけ、
-- まず倍率と高さはそのままで帯を短くし（文字の大きさを変えない）、それでも入らなければ、いつもと同じ候補の順（見本の
-- 高さから下へ、次に Chijimi ずつ縮める）で、全文が入る最初の置き場所を選ぶ（#144 の PM判断 2026-11-13 13:47「通知側の
-- 置き場所を変える」。操作ボタン・文字の下限・本文・会話の枠は変えない。縮める候補は帯の文字が 5〜15% 小さくなる）。
-- どの候補でも入らなければ、いつもの置き場所のまま（1行で末尾を省く）
function Sumiobi.touchHikeiOkibaOf(
	text: string,
	layout: TouchLayout.Layout,
	kaiwa: Rect?,
	measure: (string, number) -> number,
	takasaOf: (string, number, number) -> number
): Okiba?
	local moto = Sumiobi.touchOkibaOf("Hikei", layout, nil, kaiwa)
	if not moto then
		return nil
	end
	local function hairu(okiba: Okiba): boolean
		return not Sumiobi.touchSetsumeiOkiOf(text, okiba, layout, kaiwa, measure, takasaOf).habuku
	end
	if hairu(moto) then
		return moto
	end
	-- 先に、倍率と高さはそのままで帯を短くする（文字の大きさを変えない）。真下の部品の左端の ButtonAida 手前まで短くすると、
	-- その部品が真下から外れ、下へ伸ばせる。右の部品から順に試し、NagasaMin より短くはしない
	local s = layout.scale
	local obi = Sumiobi.obiOf("Hikei", moto)
	local shita = obi.y + obi.height
	local saitei = habaOf("Hikei")
		* layout.width
		* Config.Sumiobi.NagasaMin
		/ Sumiobi.scaleOf(layout.width, layout.height)
	local hidari: { number } = {}
	for _, o in (touchBuhinOf(layout, kaiwa)) do
		if yokoKasanaru(obi, o) and o.y >= shita - 1e-6 then
			table.insert(hidari, math.floor(o.x))
		end
	end
	table.sort(hidari, function(a, b)
		return a > b
	end)
	for _, x in hidari do
		local nagasa = (x - Config.Sumiobi.Hikei.ButtonAida - moto.x) / moto.scale
		if nagasa < saitei - 1e-9 then
			break
		end
		local mijikai: Okiba = { x = moto.x, y = moto.y, scale = moto.scale, nagasa = nagasa }
		if hairu(mijikai) then
			return mijikai
		end
	end
	local p = Config.TouchControls
	local obstacles = Sumiobi.touchObstaclesOf(layout)
	if kaiwa then
		table.insert(
			obstacles,
			{ x = kaiwa.x / s, y = kaiwa.y / s, width = kaiwa.width / s, height = kaiwa.height / s }
		)
	end
	return okibaOf("Hikei", layout.width, layout.height, obstacles, p.Gap, p.Margin, layout.scale, hairu) or moto
end

-- タッチの配置で、nobi（上へ寄せた高さは ue。見本のピクセル）伸ばした秘計の帯の真下の部品のうち、一番近い部品の名前（Attack・
-- ChargeKogeki・Guard・Ougi・Jump・Hikei1〜・BattleStatus・Gekihasu・Status・Kaiwa）と、帯の下端からその部品の上端（整数の
-- ピクセルへ切り下げ）までの間（画面のピクセル）。真下に部品が無ければ nil。横は touchNobiYochiOf と同じ範囲で比べる。
-- 確かめる用（SumiobiHyoji が Attribute に書く）
function Sumiobi.touchShitaOf(
	okiba: Okiba,
	layout: TouchLayout.Layout,
	kaiwa: Rect?,
	nobi: number,
	ue: number
): (string?, number?)
	local buhin, names = touchBuhinOf(layout, kaiwa)
	local hani = Sumiobi.obiOf("Hikei", okiba)
	local motoShita = hani.y + hani.height
	local shita = motoShita + (nobi - ue) * okiba.scale
	local name: string? = nil
	local aida: number? = nil
	for i, o in buhin do
		if yokoKasanaru(hani, o) and o.y >= motoShita - 1e-6 then
			local each = math.floor(o.y) - shita
			if not aida or each < aida then
				name, aida = names[i], each
			end
		end
	end
	return name, aida
end

-- 説明の範囲（画面のピクセル）。置き場所 okiba の帯に、置き方 oki で出した説明
function Sumiobi.setsumeiRectOf(okiba: Okiba, oki: SetsumeiOki): Rect
	local h = Config.Sumiobi.Hikei
	return {
		x = okiba.x + h.MeiX * okiba.scale,
		y = okiba.y + (h.SetsumeiY - oki.ue) * okiba.scale,
		width = oki.box * okiba.scale,
		height = oki.takasa * okiba.scale,
	}
end

-- 秘計の帯を nobi（見本のピクセル）伸ばしたときの帯の範囲（画面のピクセル）。ue は、そのうち上へ伸ばした分（省くと 0。残りは下へ）
function Sumiobi.nobiObiOf(okiba: Okiba, nobi: number, ue: number?): Rect
	local obi = Sumiobi.obiOf("Hikei", okiba)
	obi.y -= (ue or 0) * okiba.scale
	obi.height += nobi * okiba.scale
	return obi
end

-- 秘計の帯を消すときに右へ動かす距離の一番大きい値（見本のピクセル。hikeiJotaiOf の zureX はこれを超えない。帯・名前の段・
-- 説明・顔がそろって動く。左へは動かない）。操作ボタンの無い PC の配置だけ
function Sumiobi.hikeiZureOf(): number
	return Config.Sumiobi.Hikei.Zure
end

-- 操作ボタンを出している配置での秘計の帯の見え方。jotai（hikeiJotaiOf・HikeiHakka.tsunagiJotaiOf）から、消え際の右への動き
-- （帯・名前の段・説明の zureX と、顔の kaoX の正の分）だけを取る。薄れ方・出始めの顔の左からの入り・ほかの値は変えない
-- （#144 の PM判断 2026-11-13 13:47。帯の右のガードなどに掛からないよう、動かさずに薄れて消す）
function Sumiobi.hikeiYokoNashiOf(jotai: HikeiJotai): HikeiJotai
	local kaeri = table.clone(jotai)
	kaeri.zureX = 0
	kaeri.kaoX = math.min(jotai.kaoX, 0)
	return kaeri
end

-- 出している秘計の帯を、タッチの配置が整うまで隠して待つか。dt は配置が最後に変わってからの秒数（変わっていなければ nil）。
-- キーボードとタッチの切り替えの途中は、配置が仮の大きさを 1 度通ってから整う（操作ボタンの画面を出した直後の大きさの
-- 知らせ）。変わるたびに数え直し、HaichiMachi 秒変わらなければ整ったとして、帯を今の配置へ置き直して出す（#144 の PM判断
-- 2026-11-13 15:46「最終配置へ整ってから通知を描く」。仮の配置に帯を見せない）
function Sumiobi.haichiMachiOf(dt: number?): boolean
	return dt ~= nil and dt >= 0 and dt < Config.Sumiobi.Hikei.HaichiMachi
end

return Sumiobi
