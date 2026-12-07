--!strict
-- 秘計の知らせと、中にいる拠点の固定札を、小さい画面で同居させる配置の比較（#144 の PM判断 2026-11-14 23:00 の 1）。
-- Roblox の API は使わない。比較用で、画面へ効かせる切り替えは既定で off（Config.luau の TouchControls 節の
-- HikeiNoticeFudaKoho。窓口の SetHikeiNoticeFuda で本人ごとに切り替える）
--
-- 対象は、元の決まり（HikeiNoticeOrikaeshi.haichiOf の 元・上・絞り）で保持になる知らせ 1 件。480x410・会話なし・通常の形の
-- 固定札では、2 行に折り返した知らせ（実 173x60）の下端が、すぐ下の固定札の上端を 1.7px 越えるので保持になる（理由
-- KoteiFuda）。スマホの小さい画面（SmallScreen.isSumaho。固定札は省スペース版で左へ回る）では、同じ文が元の決まりで置ける
--
-- 候補（どれも、固定札の内容・文字の大きさ・形（通常か省スペース版か）と、知らせの文字の大きさ・全文を変えない。操作ボタン・
-- 会話の枠・移動スティックを出す範囲は動かさない）
-- - FudaYoke「固定札が知らせを避ける」: 知らせは並びの元の場所に元の幅で折り返して出し、固定札を、知らせの要る範囲も避けて
--   置き直す（置き直しは TouchLayout.compute の固定札の決まりそのまま。koteiHikaku の sakeru に知らせの要る範囲を足すだけ）
-- - Irekae「固定札を知らせの段へ上げ、知らせをその下へ」: 固定札を、知らせの並びの範囲を避けずに置き直し（同じ決まり。
--   koteiHikaku の shiraseNozoku。並びに残るほかの知らせは避ける）、知らせは置き直した固定札の下（HikeiNoticeOrikaeshi の
--   候補 F の決まり。戦闘の視界の検査もそのまま）
-- - FudaYoko「知らせを固定札の横へ」: 固定札は動かさず、知らせを固定札の右か左（上端か下端をそろえる）へ元の幅で置く
--
-- 成立（hairu）の条件
-- - GUI: 動かした後の固定札と知らせが、操作ボタン・ほかの HUD・会話の枠・移動スティックを出す範囲・並びに残る知らせ・安全な
--   範囲の外側に掛からない（guiHairu）。固定札の置き直しで、形（省スペース版か）・見ている対象の詳細の 2 段が変わるなら
--   成立にしない（Katachi・Shosai）
-- - 戦闘の視界: 新しく占める範囲（動かした後の範囲のうち、動かす前の範囲に入らない部分）が、戦闘の視界の障害物（画面上の
--   自分のキャラクター・近くの敵・秘計の仕掛けや演出。HikeiNoticeShikai）に重ならない。障害物が取れていなければ（nil）
--   成立にしない（shikai が Fumei。GUI の空きだけでは置かない。候補 F と同じ）
-- - 成立しないときは、要る幅と高さ・空きの幅と高さ・不足（実際のピクセル）を返す。空きの高さは「今の横の範囲のまま上下に
--   空いている高さ」、空きの幅は「今の縦の範囲のまま左右に空いている幅」（不足の高さは幅を保つときの値、不足の幅は高さを
--   保つときの値）
--
-- 実描画の値（省くと計算値。出どころを moto に残す）
-- - 固定札の範囲（fudaJitsu）、知らせ 1 件の大きさ（shiraseJitsu）、ジャンプの範囲（jump）、安全な範囲（anzen）、戦闘の視界の
--   障害物（shikai）、文の高さの測り方（titleTakasa・detailTakasa。クライアントは TextService、サーバーの窓口と spec は
--   文字数からの見積もり mitsumoriOf）、実描画で見積もりより多かった行数（detailTashi）

local Config = require("./Config")
local HikeiNotice = require("./HikeiNotice")
local HikeiNoticeOrikaeshi = require("./HikeiNoticeOrikaeshi")
local HudKankaku = require("./HudKankaku")
local KaiwaWaku = require("./KaiwaWaku")
local TouchLayout = require("./TouchLayout")

local HikeiNoticeFuda = {}

export type Rect = TouchLayout.Rect
export type Buhin = HikeiNoticeOrikaeshi.Buhin
export type Koho = "FudaYoke" | "Irekae" | "FudaYoko"

HikeiNoticeFuda.KOHO = { "FudaYoke", "Irekae", "FudaYoko" } :: { Koho }

-- 候補を本人ごとに切り替える Player の Attribute（窓口の SetHikeiNoticeFuda が書く。候補の名前か "Off"。無ければ Config.luau の
-- TouchControls 節の HikeiNoticeFudaKoho）
HikeiNoticeFuda.ATTRIBUTE = "HikeiNoticeFuda"
-- 候補で固定札を動かしている間の、固定札の左上（実際のピクセル。Vector2）を書く LocalPlayer の Attribute（HikeiNoticeController が
-- 書き、LabelSentakuController が読む。クライアントだけ。無ければ固定札は TouchLayout が決めた位置）
HikeiNoticeFuda.IDO_ATTRIBUTE = "HikeiNoticeFudaIdo"

-- 窓口の SetHikeiNoticeFuda の値（yoke・irekae・yoko・off と候補の名前。大文字と小文字は問わない）から ATTRIBUTE に書く値
function HikeiNoticeFuda.parse(value: unknown): string?
	local moji = if type(value) == "string" then string.lower(value) else nil
	if moji == "yoke" or moji == "fudayoke" then
		return "FudaYoke"
	elseif moji == "irekae" then
		return "Irekae"
	elseif moji == "yoko" or moji == "fudayoko" then
		return "FudaYoko"
	elseif moji == "off" then
		return "Off"
	end
	return nil
end

-- 試す候補（試さなければ nil）。value は ATTRIBUTE の値、kitei は既定（Config.luau の TouchControls 節の HikeiNoticeFudaKoho）
function HikeiNoticeFuda.kohoOf(value: unknown, kitei: string): Koho?
	local atai = if value == nil then kitei else value
	if atai == "FudaYoke" or atai == "Irekae" or atai == "FudaYoko" then
		return atai :: Koho
	end
	return nil
end

-- 知らせの配置が固定札の場所を避けるか（空きを予約するか。#144 の PM判断 2026-11-15 09:45）。mieruDake は切り替え
-- （Config.luau の TouchControls 節の HikeiNoticeFudaMieruDake。既定は off）、deteiru は固定札を今出しているか。切り替えが
-- off なら今までどおりいつも避け、on なら固定札を出している間だけ避ける
function HikeiNoticeFuda.sakeruOf(mieruDake: boolean, deteiru: boolean): boolean
	return not mieruDake or deteiru
end

-- 知らせと固定札の重なりを決め直すきっかけになる状態。fuda は固定札に出している拠点 ID（出していなければ空）、kaiwa は会話の
-- 枠を出しているか、kubun は端末の区分（kubunOf）
export type Joken = {
	fuda: string,
	kaiwa: boolean,
	kubun: string,
}

-- 端末の区分。タッチの配置でなければ PC、タッチの配置はスマホの小さい画面（Sumaho）・タブレット（Tablet）・ほか（Touch）
function HikeiNoticeFuda.kubunOf(touch: boolean, sumaho: boolean, tablet: boolean): string
	if not touch then
		return "PC"
	end
	return if sumaho then "Sumaho" elseif tablet then "Tablet" else "Touch"
end

-- 状態が mae から ato へ変わったときに、出ている知らせと固定札の重なりを決め直す理由（無ければ空。記録に書く順）。
-- Fuda は固定札が出た（再表示）、FudaKie は固定札が消えた（空いた場所へ保持している知らせを出せる・動かしていた固定札の位置を
-- 忘れる）、Kaiwa は会話の枠が出た、Kubun は端末の区分が変わった。出している拠点が替わっただけ・会話の枠が消えただけでは
-- 決め直さない（ほかの決まりが見る）。mae が無い（最初）なら空
function HikeiNoticeFuda.saihanteiOf(mae: Joken?, ato: Joken): { string }
	local riyu: { string } = {}
	if not mae then
		return riyu
	end
	if mae.fuda == "" and ato.fuda ~= "" then
		table.insert(riyu, "Fuda")
	elseif mae.fuda ~= "" and ato.fuda == "" then
		table.insert(riyu, "FudaKie")
	end
	if not mae.kaiwa and ato.kaiwa then
		table.insert(riyu, "Kaiwa")
	end
	if mae.kubun ~= ato.kubun then
		table.insert(riyu, "Kubun")
	end
	return riyu
end

-- 固定札（実描画の範囲。出していなければ nil）に重なっている知らせの数（shirase は見えている知らせの実描画の範囲。辺が
-- 接するだけ・0.5px 未満の重なりは数えない）
function HikeiNoticeFuda.kasanariOf(fuda: Rect?, shirase: { Rect }): number
	if not fuda then
		return 0
	end
	local kazu = 0
	for _, r in shirase do
		local yoko = math.min(r.x + r.width, fuda.x + fuda.width) - math.max(r.x, fuda.x)
		local tate = math.min(r.y + r.height, fuda.y + fuda.height) - math.max(r.y, fuda.y)
		if yoko >= 0.5 and tate >= 0.5 then
			kazu += 1
		end
	end
	return kazu
end

-- 文の高さの見積もり（文字数から。1 行の高さは文字の大きさ moji、全角は zenkaku 倍・半角は hankaku 倍の幅）。実際の行数は
-- Roblox の描画で決まる
function HikeiNoticeFuda.mitsumoriOf(moji: number, zenkaku: number, hankaku: number): HikeiNoticeOrikaeshi.Hakaru
	return function(text: string, haba: number): number
		local gyo, x = 1, 0
		for _, code in utf8.codes(text) do
			local w = (if code < 128 then hankaku else zenkaku) * moji
			if x + w > haba + 1e-9 then
				gyo += 1
				x = 0
			end
			x += w
		end
		return gyo * moji
	end
end

-- 見出し（Ui.Font.Heavy・Ui.TextSize.Large の 24）と添える文（Ui.Font.Body・Ui.TextSize.Small の 14）の見積もり
HikeiNoticeFuda.MITSUMORI_TITLE = HikeiNoticeFuda.mitsumoriOf(24, 1, 0.6)
HikeiNoticeFuda.MITSUMORI_DETAIL = HikeiNoticeFuda.mitsumoriOf(14, 0.75, 0.55)

export type Input = {
	-- 配置に使う画面の大きさ（TouchLayout.compute へ渡す実際のピクセル。窓口の SetScreenSize の仮の大きさならその大きさ）と、
	-- スマホの小さい画面か・タブレットか（同じく compute へ渡す値）
	gamenHaba: number,
	gamenTakasa: number,
	sumaho: boolean?,
	tablet: boolean?,
	-- 出している会話の枠（実際のピクセル。無ければ nil）
	kaiwa: Rect?,
	-- 並びの左上（実際のピクセル。会話の枠の下へ寄せる前。省くと TouchLayout の hikeiNotice の左上）
	narabiX: number?,
	narabiY: number?,
	-- 並びで、この知らせより上に出しているほかの枠の高さ（並びの単位。目標の指示など。上から）
	ue: { number }?,
	title: string,
	detail: string,
	detailKugiri: { string }?,
	titleTakasa: HikeiNoticeOrikaeshi.Hakaru,
	detailTakasa: HikeiNoticeOrikaeshi.Hakaru,
	-- 実描画で添える文が見積もりより多かった行数
	detailTashi: number?,
	-- 実際の置き場所の決定（HikeiNoticeController の haichiOf）がこの知らせに使った実描画の結果（motoNg・shiboriTashi・fNg
	-- など。渡すと detailTashi の代わりにそのまま使い、同じ入力から前の置き場所と要る範囲を決める）と、その決定の保持の理由
	-- （保持でなければ空。渡すと、決定が同じかを moto の haichi に Onaji・Chigau で残す）
	jitsuKen: HikeiNoticeOrikaeshi.HaichiKen?,
	haichiRiyu: string?,
	-- 実描画で測った値（どれも実際のピクセル。省くと計算値）。固定札の範囲（会話の枠の下へ寄せた後）、知らせ 1 件の大きさ、
	-- 標準のジャンプボタンの範囲、安全な範囲
	fudaJitsu: Rect?,
	shiraseJitsu: { haba: number, takasa: number }?,
	jump: Rect?,
	anzen: Rect?,
	-- 戦闘の視界の障害物（HikeiNoticeShikai.haniOf。取れていなければ nil。空の表は「取れていて、何も無い」）
	shikai: { Buhin }?,
}

-- 占める範囲（実際のピクセル）。shirase は知らせ（出していなければ nil）、fuda は固定札（置けなければ nil）
export type Senyu = {
	shirase: Rect?,
	fuda: Rect?,
}

export type Kekka = {
	namae: Koho,
	-- 元の決まりで置けている（比べる必要が無い。mae と ato は同じ。固定札に重なって出る知らせは入れない）
	fuyo: boolean,
	-- 成立するか（GUI と戦闘の視界の両方）、GUI だけの結果、戦闘の視界の結果（重ならなければ "Nashi"、重なった障害物の名前を
	-- , でつなぐ、取れていなければ "Fumei"、GUI で成立せず見ていなければ "-"）
	hairu: boolean,
	guiHairu: boolean,
	shikai: string,
	-- 成立しない理由。元の決まりで出る知らせが固定札に重なっている MotoKasanari、固定札が無い FudaNashi、保持の理由が固定札でない FudaMukankei、固定札を置き直せない FudaOkenai、
	-- 固定札が動かない Ugokanai、置き直すと固定札の形が変わる Katachi、詳細の 2 段が変わる Shosai、知らせが保持のまま Shirase:理由（haichiOf の riyu）、見出しが 1 行で入らない
	-- Midashi、行数の上限を超える Gyo、掛かる部品 Fuda:名前・Shirase:名前、戦闘の視界 Shikai:名前・ShikaiFumei
	kakaru: { string },
	-- 知らせの置き場所（haichiOf の basho。FudaYoko の後は "Yoko"）と、固定札の置き場所の候補の名前・省スペース版か
	maeBasho: string,
	atoBasho: string,
	-- 元の決まりで保持になる理由（haichiOf の riyu。保持でなければ空）
	maeRiyu: string,
	fudaBashoMae: string,
	fudaBashoAto: string,
	fudaCompact: boolean,
	-- 前後の占める範囲と、元の場所に全文を出すのに要る範囲
	mae: Senyu,
	ato: Senyu,
	iru: Rect,
	-- 固定札を出していない間（拠点の外）に、固定札の場所を避けない元の決まりで置いた結果（別の計測。#144 の PM判断
	-- 2026-11-15 09:45。置き場所・保持の理由・占める範囲。Config.luau の TouchControls 節の HikeiNoticeFudaMieruDake のとき）
	soto: { basho: string, riyu: string, shirase: Rect? },
	-- 動かした後の固定札・知らせに掛かる部品の名前（操作ボタン・ほかの HUD・会話の枠 Kaiwa・移動スティックを出す範囲 Stick・
	-- 並びに残る知らせ Narabi・安全な範囲の外側 Anzen。間は見ない重なりだけ）
	kasanariFuda: { string },
	kasanariShirase: { string },
	-- 成立しないときの、足りない部品（"Fuda" か "Shirase"。成立すれば "-"）と、要る幅と高さ・空きの幅と高さ・不足
	fusokuNani: string,
	iruHaba: number,
	iruTakasa: number,
	akiHaba: number,
	akiTakasa: number,
	fusokuHaba: number,
	fusokuTakasa: number,
	-- 添える文が 1 行多くても成立するか
	ooiHairu: boolean,
	-- 値の出どころ（fuda・jump・anzen は Keisan か Jitsu、shikai は Ari か Fumei。shirase は Keisan（文の高さの測り方から）・
	-- Haichi（実際の置き場所の決定と同じ実描画の結果）・Jitsu（測った大きさ。行数も合わせた）・Jitsu(Mitsumori)（大きさは
	-- 測った値、行数は見積もりのまま）。haichi は、実際の置き場所の決定とここの計算の「前」が同じか（Onaji・Chigau。実際の
	-- 決定を渡していなければ -）
	moto: string,
}

local function scaled(r: Rect, s: number): Rect
	return { x = r.x * s, y = r.y * s, width = r.width * s, height = r.height * s }
end

local function onaji(a: Rect?, b: Rect?): boolean
	if a == nil or b == nil then
		return a == b
	end
	return math.abs(a.x - b.x) < 1e-6
		and math.abs(a.y - b.y) < 1e-6
		and math.abs(a.width - b.width) < 1e-6
		and math.abs(a.height - b.height) < 1e-6
end

-- hani に掛かる部品の名前（間は aida。重なりだけなら 0）
local function ataruOf(hani: Rect, buhin: { Buhin }, aida: number): { string }
	local ataru: { string } = {}
	for _, b in buhin do
		if TouchLayout.overlaps(hani, b.rect, aida) and not table.find(ataru, b.name) then
			table.insert(ataru, b.name)
		end
	end
	return ataru
end

-- hani のまわりの空き（実際のピクセル）。高さは、hani の横の範囲のまま上下に空いている高さ（横の範囲に aida 以内で掛かる
-- 部品と画面の端から aida あける）。幅は、hani の縦の範囲のまま左右に空いている幅。部品が hani の中心より上（左）にあれば
-- 上（左）の端、下（右）にあれば下（右）の端を狭める
function HikeiNoticeFuda.akiOf(
	hani: Rect,
	sakeru: { Buhin },
	aida: number,
	gamenHaba: number,
	gamenTakasa: number
): (number, number)
	local cx, cy = hani.x + hani.width / 2, hani.y + hani.height / 2
	local hidari, migi = aida, gamenHaba - aida
	local ue, shita = aida, gamenTakasa - aida
	for _, b in sakeru do
		local r = b.rect
		if r.x < hani.x + hani.width + aida and hani.x < r.x + r.width + aida then
			if r.y + r.height / 2 <= cy then
				ue = math.max(ue, r.y + r.height + aida)
			else
				shita = math.min(shita, r.y - aida)
			end
		end
	end
	-- 幅は、上下の空きに収まる縦の範囲で数える（上下を狭めた部品を、左右にも数えない）
	local obiUe, obiShita = math.max(hani.y, ue), math.min(hani.y + hani.height, shita)
	if obiShita <= obiUe then
		obiUe, obiShita = hani.y, hani.y + hani.height
	end
	for _, b in sakeru do
		local r = b.rect
		if r.y < obiShita + aida - 1e-6 and obiUe < r.y + r.height + aida - 1e-6 then
			if r.x + r.width / 2 <= cx then
				hidari = math.max(hidari, r.x + r.width + aida)
			else
				migi = math.min(migi, r.x - aida)
			end
		end
	end
	return math.max(migi - hidari, 0), math.max(shita - ue, 0)
end

-- 部品の並び buhin の固定札（名前 KoteiFuda）を fuda に替えた写し（fuda が nil なら固定札を除く）。fuda は会話の枠の下へ
-- 寄せた後の範囲
function HikeiNoticeFuda.hokaOf(buhin: { Buhin }, fuda: Rect?): { Buhin }
	local kawari: { Buhin } = {}
	for _, b in buhin do
		if b.name ~= "KoteiFuda" then
			table.insert(kawari, b)
		elseif fuda then
			table.insert(kawari, { name = "KoteiFuda", rect = fuda })
		end
	end
	return kawari
end

-- Irekae の知らせの上端を、置き直した固定札のすぐ下から下げてよい高さ（実際のピクセル）。固定札を上げた分まで（候補 F が
-- 元の固定札の下に置く高さを越えない）
function HikeiNoticeFuda.yoyuOf(mae: Rect, ato: Rect): number
	return math.max(mae.y - ato.y, 0)
end

-- 新しく占める範囲 ato（動かす前の範囲 mae に入らない部分）に重なる戦闘の視界の障害物の名前を、kasanaru に足す
local function shikaiTasu(kasanaru: { string }, shikai: { Buhin }, ato: Rect?, mae: Rect?)
	if not ato or onaji(ato, mae) then
		return
	end
	for _, b in shikai do
		local r = b.rect
		local hidari, ue = math.max(ato.x, r.x), math.max(ato.y, r.y)
		local migi = math.min(ato.x + ato.width, r.x + r.width)
		local shita = math.min(ato.y + ato.height, r.y + r.height)
		if migi - hidari <= 1e-6 or shita - ue <= 1e-6 then
			continue
		end
		local naka = mae ~= nil
			and hidari >= mae.x - 1e-6
			and ue >= mae.y - 1e-6
			and migi <= mae.x + mae.width + 1e-6
			and shita <= mae.y + mae.height + 1e-6
		if not naka and not table.find(kasanaru, b.name) then
			table.insert(kasanaru, b.name)
		end
	end
end

local function hikakuIkkai(input: Input, koho: Koho): Kekka
	local sumaho, tablet = input.sumaho, input.tablet
	local layout = TouchLayout.compute(input.gamenHaba, input.gamenTakasa, nil, sumaho, tablet)
	local s, ns = layout.scale, layout.hikeiNoticeScale
	local haba = layout.hikeiNoticeWidth
	local aida = Config.KaiwaWaku.Aida
	local gap = HikeiNoticeOrikaeshi.gapOf(layout)
	local gyoMax = Config.TouchControls.HikeiNoticeShiboriGyoMax
	local kaiwa = input.kaiwa
	local tashi = math.max(input.detailTashi or 0, 0)
	local titleH, detailH = input.titleTakasa, input.detailTakasa
	local jitsuKen = input.jitsuKen
	local jitsu = input.shiraseJitsu
	local ichi = if input.detail ~= "" then math.ceil(detailH(input.detail, math.huge) - 1e-6) else 0
	-- 実描画で測った知らせの大きさがあれば、行数もその大きさに合わせる（要る範囲だけ測った値にして、置き場所の決定を
	-- 見積もりのままにしない）。1 行なら折り返さない測り方に替え、見積もりより多ければ多い行数を足す。見積もりより少ない
	-- 2 行以上は合わせられないので見積もりのまま（moto の shirase が Jitsu(Mitsumori)）
	local jitsuAwase = "Jitsu"
	if jitsu and not jitsuKen then
		local mitsumori =
			HikeiNoticeOrikaeshi.gyoOf(haba, input.title, input.detail, input.detailKugiri, titleH, detailH)
		local gyoJitsu = 1
		if ichi > 0 then
			gyoJitsu = math.max(1 + math.round((jitsu.takasa / ns - HikeiNoticeOrikaeshi.HEIGHT) / ichi), 1)
		end
		if gyoJitsu == 1 then
			local t, d = titleH, detailH
			titleH = function(text: string, _: number): number
				return t(text, math.huge)
			end
			detailH = function(text: string, _: number): number
				return d(text, math.huge)
			end
			tashi = 0
		elseif gyoJitsu >= mitsumori.detailGyo then
			tashi = gyoJitsu - mitsumori.detailGyo
		else
			jitsuAwase = "Jitsu(Mitsumori)"
		end
	end
	local botan, hokaKeisan = HikeiNoticeOrikaeshi.buhinOf(layout, kaiwa)
	local maeFuda: Rect? = input.fudaJitsu
	if not maeFuda then
		for _, h in hokaKeisan do
			if h.name == "KoteiFuda" then
				maeFuda = h.rect
			end
		end
	end
	local hoka = HikeiNoticeFuda.hokaOf(hokaKeisan, maeFuda)
	local stick = HikeiNoticeOrikaeshi.stickOf(layout)
	local narabi = scaled(layout.hikeiNotice, s)
	local nx, ny = input.narabiX or narabi.x, input.narabiY or narabi.y
	-- 候補 E・F と同じ、知らせを新しい場所へ置くときに避ける部品（ジャンプは 1 つに決めた範囲か実物。安全な範囲の外側も）
	local function sakeruOf(fuda: Rect?): { Buhin }
		local sakeru = HikeiNoticeFuda.hokaOf(HikeiNoticeOrikaeshi.eSakeruOf(layout, kaiwa, input.jump), fuda)
		if input.anzen then
			local soto = HikeiNoticeOrikaeshi.anzenSotoOf(input.gamenHaba, input.gamenTakasa, input.anzen)
			for _, each in soto do
				table.insert(sakeru, each)
			end
		end
		return sakeru
	end

	local ue = input.ue or {}
	-- botanTashi は、操作ボタンと同じに知らせが避ける部品（Irekae の置き直した固定札。知らせの段に入った固定札の上へ、元の
	-- 場所・絞りで出さない）
	local function haichiOf(
		hokaIma: { Buhin },
		fKoho: boolean,
		fSakeru: { Buhin }?,
		botanTashi: Buhin?,
		fYoyu: number?
	): HikeiNoticeOrikaeshi.Haichi
		local botanIma = botan
		if botanTashi then
			botanIma = table.clone(botan)
			table.insert(botanIma, botanTashi)
		end
		local ken: { HikeiNoticeOrikaeshi.HaichiKen } = {}
		for _, takasa in ue do
			table.insert(ken, { hikei = false, takasa = takasa })
		end
		-- 実際の置き場所の決定（HikeiNoticeController）が使った実描画の結果があれば、そのまま使う（同じ入力から決める）
		local hikeiKen: HikeiNoticeOrikaeshi.HaichiKen = if jitsuKen
			then table.clone(jitsuKen)
			else { hikei = true, shiboriTashi = tashi, ueTashi = tashi, fTashi = tashi }
		hikeiKen.hikei = true
		hikeiKen.title = input.title
		hikeiKen.detail = input.detail
		hikeiKen.detailKugiri = input.detailKugiri
		table.insert(ken, hikeiKen)
		local kekka = HikeiNoticeOrikaeshi.haichiOf({
			x = nx,
			y = ny,
			haba = haba,
			scale = ns,
			narabiAida = HudKankaku.Narabi,
			kaiwa = kaiwa,
			senkyo = HikeiNoticeOrikaeshi.senkyoOf(layout),
			gamenHaba = input.gamenHaba,
			gamenTakasa = input.gamenTakasa,
			botan = botanIma,
			hoka = hokaIma,
			ueHoka = { stick },
			gap = gap,
			aida = aida,
			gyoMax = gyoMax,
			titleTakasa = titleH,
			detailTakasa = detailH,
			ken = ken,
			fKoho = fKoho,
			fSakeru = fSakeru,
			fShikai = input.shikai,
			fYoyu = fYoyu,
		})
		return kekka.ken[#ken]
	end
	local function haniOf(h: HikeiNoticeOrikaeshi.Haichi): Rect?
		if h.basho == "Hoji" then
			return nil
		end
		return { x = h.x, y = h.y, width = h.haba * ns, height = h.takasa * ns }
	end

	local maeH = haichiOf(hoka, false, nil)
	local sotoH = haichiOf(HikeiNoticeFuda.hokaOf(hokaKeisan, nil), false, nil)
	-- 元の場所に元の幅で全文を出すのに要る範囲（折り返した実際の行数の高さ。実描画で測った大きさがあればその大きさ）
	local gyo = HikeiNoticeOrikaeshi.gyoOf(haba, input.title, input.detail, input.detailKugiri, titleH, detailH)
	-- haichiOf と同じ決め方: 元の幅の 1 行に全文が入り、実描画でも入っていたなら 1 行の高さ。入らなければ折り返した高さに、
	-- 実描画で多かった行数（実描画で入らなかったのに見積もりが 1 行なら 1 行）を足す
	local mojiHaba = haba - HikeiNoticeOrikaeshi.YOKO
	local function ichigyoOf(hakaru: HikeiNoticeOrikaeshi.Hakaru, text: string): boolean
		return text == "" or hakaru(text, mojiHaba) <= hakaru(text, math.huge) + 1e-6
	end
	local ichigyo = ichigyoOf(titleH, input.title) and ichigyoOf(detailH, input.detail)
	local motoNg = jitsuKen ~= nil and jitsuKen.motoNg == true
	local iruTashi = if jitsuKen then jitsuKen.shiboriTashi or 0 else tashi
	if motoNg and ichigyo and iruTashi == 0 then
		iruTashi = 1
	end
	local iruTakasa = HikeiNoticeOrikaeshi.HEIGHT
	if not ichigyo or motoNg or iruTashi > 0 then
		iruTakasa = math.max(gyo.takasa + iruTashi * ichi, HikeiNoticeOrikaeshi.HEIGHT)
	end
	local iru: Rect = { x = maeH.x, y = maeH.y, width = haba * ns, height = iruTakasa * ns }
	if jitsu then
		iru.width, iru.height = jitsu.haba, jitsu.takasa
	end
	-- 実際の置き場所の決定が「固定札が理由の保持」なのに、ここの計算が保持にならないなら、入力が食い違っている。置けている
	-- （Fuyo）にはせず、実際の決定を前として候補を確かめる（moto の haichi が Chigau）
	local haichiRiyu = input.haichiRiyu
	local jitsuHoji = haichiRiyu ~= nil and string.find(haichiRiyu, "KoteiFuda", 1, true) ~= nil
	local haichiMoto = if haichiRiyu == nil
		then "-"
		elseif (maeH.basho == "Hoji") == (haichiRiyu ~= "") then "Onaji"
		else "Chigau"
	if jitsuHoji and maeH.basho ~= "Hoji" then
		maeH = table.clone(maeH)
		maeH.basho = "Hoji"
		maeH.riyu = haichiRiyu :: string
	end
	-- 並びに残るほかの枠（この知らせより上）の範囲
	local nokori: Buhin? = nil
	if #ue > 0 then
		nokori = {
			name = "Narabi",
			rect = {
				x = nx,
				y = ny,
				width = haba * ns,
				height = math.max(iru.y - ny - HudKankaku.Narabi * ns, 0),
			},
		}
	end

	local kakaru: { string } = {}
	local function tasu(name: string)
		if not table.find(kakaru, name) then
			table.insert(kakaru, name)
		end
	end
	local kekka: Kekka = {
		namae = koho,
		fuyo = maeH.basho ~= "Hoji",
		hairu = false,
		guiHairu = false,
		shikai = "-",
		kakaru = kakaru,
		maeBasho = maeH.basho,
		atoBasho = maeH.basho,
		maeRiyu = maeH.riyu,
		fudaBashoMae = if layout.koteiFuda then layout.koteiFudaBasho or "-" else "None",
		fudaBashoAto = if layout.koteiFuda then layout.koteiFudaBasho or "-" else "None",
		fudaCompact = layout.koteiFudaCompact,
		mae = { shirase = haniOf(maeH), fuda = maeFuda },
		ato = { shirase = haniOf(maeH), fuda = maeFuda },
		iru = iru,
		soto = { basho = sotoH.basho, riyu = sotoH.riyu, shirase = haniOf(sotoH) },
		kasanariFuda = {},
		kasanariShirase = {},
		fusokuNani = "-",
		iruHaba = iru.width,
		iruTakasa = iru.height,
		akiHaba = 0,
		akiTakasa = 0,
		fusokuHaba = 0,
		fusokuTakasa = 0,
		ooiHairu = false,
		moto = string.format(
			"fuda=%s shirase=%s jump=%s anzen=%s shikai=%s haichi=%s",
			if input.fudaJitsu then "Jitsu" else "Keisan",
			if jitsu then jitsuAwase elseif jitsuKen then "Haichi" else "Keisan",
			if input.jump then "Jitsu" else "Keisan",
			if input.anzen then "Jitsu" else "Keisan",
			if input.shikai then "Ari" else "Fumei",
			haichiMoto
		),
	}
	if kekka.fuyo then
		-- 元の決まりは、元の場所の知らせを固定札と比べない（並びのほかの枠の下へ下がった知らせは、保持にならずに固定札へ
		-- 重なることがある）。重なっていれば「置けている」にしない（MotoKasanari。候補は試さない: 保持になる知らせだけが対象）
		local shirase = kekka.mae.shirase
		if shirase and maeFuda and TouchLayout.overlaps(shirase, maeFuda, 0) then
			kekka.fuyo = false
			tasu("MotoKasanari")
			kekka.kasanariShirase = { "KoteiFuda" }
			-- 不足は、重なっている幅と高さ（空きは、知らせの大きさから重なりを引いた値）
			local kasanariHaba = math.min(shirase.x + shirase.width, maeFuda.x + maeFuda.width)
				- math.max(shirase.x, maeFuda.x)
			local kasanariTakasa = math.min(shirase.y + shirase.height, maeFuda.y + maeFuda.height)
				- math.max(shirase.y, maeFuda.y)
			kekka.fusokuNani = "Shirase"
			kekka.iruHaba, kekka.iruTakasa = shirase.width, shirase.height
			kekka.fusokuHaba, kekka.fusokuTakasa = kasanariHaba, kasanariTakasa
			kekka.akiHaba, kekka.akiTakasa = shirase.width - kasanariHaba, shirase.height - kasanariTakasa
			return kekka
		end
		kekka.hairu, kekka.guiHairu = true, true
		return kekka
	end
	if not maeFuda then
		tasu("FudaNashi")
		return kekka
	end
	-- 保持の理由に固定札が無い知らせ（操作ボタンに掛かるなど）は、この比較の対象にしない（固定札を動かさない）
	if not string.find(maeH.riyu, "KoteiFuda", 1, true) then
		tasu("FudaMukankei")
		return kekka
	end
	local fuda: Rect = maeFuda

	-- 足りない部品 nani の、範囲 hani のまわりの空きと不足を書く
	local function fusokuKaku(nani: string, hani: Rect, sakeru: { Buhin }, aki: number)
		local akiHaba, akiTakasa = HikeiNoticeFuda.akiOf(hani, sakeru, aki, input.gamenHaba, input.gamenTakasa)
		kekka.fusokuNani = nani
		kekka.iruHaba, kekka.iruTakasa = hani.width, hani.height
		kekka.akiHaba, kekka.akiTakasa = akiHaba, akiTakasa
		kekka.fusokuHaba = math.max(hani.width - akiHaba, 0)
		kekka.fusokuTakasa = math.max(hani.height - akiTakasa, 0)
	end
	-- 固定札が避ける部品（不足を数えるための写し。操作ボタン・ほかの HUD・移動スティックを出す範囲・台詞・並びに残る知らせ）
	local function fudaSakeruOf(): { Buhin }
		local sakeru: { Buhin } = table.clone(botan)
		for _, h in HikeiNoticeFuda.hokaOf(hoka, nil) do
			table.insert(sakeru, h)
		end
		table.insert(sakeru, stick)
		table.insert(sakeru, { name = "Serifu", rect = scaled(layout.serifu, s) })
		local hogo = TouchLayout.koteiHogoOf(layout)
		table.insert(sakeru, { name = "SerifuAge", rect = scaled(hogo[1], s) })
		table.insert(sakeru, { name = "Hogo", rect = scaled(hogo[2], s) })
		if nokori then
			table.insert(sakeru, nokori)
		end
		return sakeru
	end
	-- 置き直した固定札（実際のピクセル。会話の枠の下へ寄せた後）。大きさは、実描画で測った範囲があればその大きさ
	local function okinaoshiOf(ato: TouchLayout.Layout): Rect?
		local r = ato.koteiFuda
		if not r then
			return nil
		end
		local jitsuFuda = input.fudaJitsu
		local okinaoshi = scaled(r, s)
		if jitsuFuda then
			okinaoshi.width, okinaoshi.height = jitsuFuda.width, jitsuFuda.height
		end
		okinaoshi.y += KaiwaWaku.oshiOf(kaiwa, okinaoshi)
		return okinaoshi
	end
	-- 置き直しで変わってはいけないもの（固定札の形・詳細の 2 段）を確かめる
	local function kawaranaiOf(ato: TouchLayout.Layout): boolean
		local ok = true
		if ato.koteiFudaCompact ~= layout.koteiFudaCompact then
			tasu("Katachi")
			ok = false
		end
		if not onaji(ato.butaiShosai, layout.butaiShosai) or ato.butaiShosaiCompact ~= layout.butaiShosaiCompact then
			tasu("Shosai")
			ok = false
		end
		return ok
	end
	-- 動かした後の範囲の、GUI の重なりと戦闘の視界を確かめて結果を閉じる。shiraseMae は知らせの「動かす前の範囲」
	-- （並びの元の場所に出すなら、1 行の知らせの範囲。新しい場所なら nil）
	local function tojiru(atoFuda: Rect?, atoShirase: Rect?, shiraseMae: Rect?)
		kekka.ato = { shirase = atoShirase, fuda = atoFuda }
		local buhin = sakeruOf(nil)
		if nokori then
			table.insert(buhin, nokori)
		end
		if atoFuda then
			kekka.kasanariFuda = ataruOf(atoFuda, buhin, 0)
			if atoShirase and TouchLayout.overlaps(atoFuda, atoShirase, 0) then
				table.insert(kekka.kasanariFuda, "Shirase")
			end
			for _, name in kekka.kasanariFuda do
				tasu(`Fuda:{name}`)
			end
		end
		if atoShirase then
			kekka.kasanariShirase = ataruOf(atoShirase, buhin, 0)
			for _, name in kekka.kasanariShirase do
				tasu(`Shirase:{name}`)
			end
		end
		kekka.guiHairu = #kakaru == 0
		if not kekka.guiHairu then
			return
		end
		local shikai = input.shikai
		if not shikai then
			kekka.shikai = "Fumei"
			tasu("ShikaiFumei")
			return
		end
		local kasanaru: { string } = {}
		shikaiTasu(kasanaru, shikai, atoFuda, fuda)
		shikaiTasu(kasanaru, shikai, atoShirase, shiraseMae)
		kekka.shikai = if #kasanaru == 0 then "Nashi" else table.concat(kasanaru, ",")
		for _, name in kasanaru do
			tasu(`Shikai:{name}`)
		end
		kekka.hairu = #kakaru == 0
	end
	-- 並びの元の場所の、1 行の知らせの範囲（今も知らせが出る範囲。ここは新しく占める範囲に数えない）
	local motoIchigyo: Rect = { x = iru.x, y = iru.y, width = haba * ns, height = HikeiNoticeOrikaeshi.HEIGHT * ns }

	if koho == "FudaYoke" or koho == "Irekae" then
		local sakeru: { Rect } = {}
		if koho == "FudaYoke" then
			table.insert(sakeru, scaled(iru, 1 / s))
		elseif nokori then
			table.insert(sakeru, scaled(nokori.rect, 1 / s))
		end
		local ato = TouchLayout.compute(
			input.gamenHaba,
			input.gamenTakasa,
			nil,
			sumaho,
			tablet,
			{ sakeru = sakeru, shiraseNozoku = koho == "Irekae" }
		)
		local atoFuda = okinaoshiOf(ato)
		kekka.fudaBashoAto = if ato.koteiFuda then ato.koteiFudaBasho or "-" else "None"
		local kawaranai = kawaranaiOf(ato)
		if not atoFuda then
			tasu("FudaOkenai")
		elseif onaji(atoFuda, fuda) then
			tasu("Ugokanai")
		end
		if not atoFuda or not kawaranai or onaji(atoFuda, fuda) then
			-- 固定札の置き先が無い: 知らせのすぐ下（FudaYoke）・知らせの段（Irekae）に固定札を置くときの空きと不足
			local nozomu: Rect = {
				x = fuda.x,
				y = if koho == "FudaYoke" then iru.y + iru.height + gap else iru.y,
				width = fuda.width,
				height = fuda.height,
			}
			local fudaSakeru = fudaSakeruOf()
			if koho == "FudaYoke" then
				table.insert(fudaSakeru, { name = "Shirase", rect = iru })
			end
			fusokuKaku("Fuda", nozomu, fudaSakeru, gap)
			kekka.ato = { shirase = nil, fuda = atoFuda }
			return kekka
		end
		local okinaoshi = atoFuda :: Rect
		local hokaAto = HikeiNoticeFuda.hokaOf(hoka, okinaoshi)
		local fSakeru = sakeruOf(okinaoshi)
		local atoH = haichiOf(
			hokaAto,
			koho == "Irekae",
			fSakeru,
			if koho == "Irekae" then { name = "KoteiFuda", rect = okinaoshi } else nil,
			if koho == "Irekae" then HikeiNoticeFuda.yoyuOf(fuda, okinaoshi) else nil
		)
		kekka.atoBasho = atoH.basho
		if atoH.basho == "Hoji" then
			tasu(`Shirase:{atoH.riyu}`)
			kekka.ato = { shirase = nil, fuda = okinaoshi }
			local f = atoH.fOkiba
			local nozomu: Rect = if f then { x = f.x, y = f.y, width = iru.width, height = iru.height } else iru
			local shiraseSakeru = if f then fSakeru else HikeiNoticeFuda.hokaOf(hokaAto, okinaoshi)
			if not f then
				for _, b in botan do
					table.insert(shiraseSakeru, b)
				end
			end
			fusokuKaku("Shirase", nozomu, shiraseSakeru, if f then aida else 0)
			if f then
				kekka.guiHairu = f.guiHairu == true
				kekka.shikai = f.shikai or "-"
			end
			return kekka
		end
		local atoShirase = haniOf(atoH)
		tojiru(okinaoshi, atoShirase, if atoH.basho == "F" then nil else motoIchigyo)
		return kekka
	end

	-- FudaYoko: 固定札の右か左。上端をそろえる・下端をそろえるの順に、今の並びの左端に近い側から確かめる
	if gyo.titleGyo > 1 then
		tasu("Midashi")
	end
	if gyo.detailGyo + tashi > math.max(gyoMax, 1) then
		tasu("Gyo")
	end
	local sakeru = sakeruOf(fuda)
	if nokori then
		table.insert(sakeru, nokori)
	end
	local migi = math.ceil(fuda.x + fuda.width + aida - 1e-6)
	local hidari = math.floor(fuda.x - aida - iru.width + 1e-6)
	local xs = if math.abs(migi - iru.x) <= math.abs(hidari - iru.x) then { migi, hidari } else { hidari, migi }
	local ys = { math.ceil(fuda.y - 1e-6), math.floor(fuda.y + fuda.height - iru.height + 1e-6) }
	local guiOk: { Rect } = {}
	local saisho: Rect? = nil
	local saishoFusoku = math.huge
	for _, y in ys do
		for _, x in xs do
			local hani: Rect = { x = x, y = y, width = iru.width, height = iru.height }
			local naka = x >= aida - 1e-6
				and y >= aida - 1e-6
				and x + hani.width <= input.gamenHaba - aida + 1e-6
				and y + hani.height <= input.gamenTakasa - aida + 1e-6
			if naka and #ataruOf(hani, sakeru, aida - 1e-6) == 0 then
				table.insert(guiOk, hani)
				continue
			end
			local akiHaba, akiTakasa = HikeiNoticeFuda.akiOf(hani, sakeru, aida, input.gamenHaba, input.gamenTakasa)
			local fusoku = math.max(hani.width - akiHaba, 0) + math.max(hani.height - akiTakasa, 0)
			if fusoku < saishoFusoku then
				saisho, saishoFusoku = hani, fusoku
			end
		end
	end
	if #kakaru > 0 or #guiOk == 0 then
		local hani = saisho or guiOk[1]
		if hani then
			for _, name in ataruOf(hani, sakeru, aida - 1e-6) do
				tasu(`Shirase:{name}`)
			end
			if #kakaru == 0 then
				tasu("Shirase:Gamen")
			end
			fusokuKaku("Shirase", hani, sakeru, aida)
			kekka.kasanariShirase = ataruOf(hani, sakeru, 0)
		end
		return kekka
	end
	-- GUI で置ける位置のうち、戦闘の視界に重ならない最初の位置（無ければ最初の位置で、重なった障害物を残す）
	local erabu = guiOk[1]
	local shikai = input.shikai
	if shikai then
		for _, hani in guiOk do
			local kasanaru: { string } = {}
			shikaiTasu(kasanaru, shikai, hani, nil)
			if #kasanaru == 0 then
				erabu = hani
				break
			end
		end
	end
	kekka.atoBasho = "Yoko"
	tojiru(fuda, erabu, nil)
	return kekka
end

-- 候補 koho の比較の結果（前後の占める範囲・重なり・不足）
function HikeiNoticeFuda.hikakuOf(input: Input, koho: Koho): Kekka
	local kekka = hikakuIkkai(input, koho)
	local ooi = table.clone(input)
	ooi.detailTashi = math.max(input.detailTashi or 0, 0) + 1
	ooi.shiraseJitsu = nil
	if input.jitsuKen then
		local ken = table.clone(input.jitsuKen)
		ken.shiboriTashi = (ken.shiboriTashi or 0) + 1
		ken.fTashi = (ken.fTashi or 0) + 1
		ooi.jitsuKen = ken
	end
	local ooiKekka = hikakuIkkai(ooi, koho)
	kekka.ooiHairu = ooiKekka.hairu
	return kekka
end

-- 全部の候補の結果（KOHO の順）
function HikeiNoticeFuda.subeteOf(input: Input): { Kekka }
	local subete: { Kekka } = {}
	for _, koho in HikeiNoticeFuda.KOHO do
		table.insert(subete, HikeiNoticeFuda.hikakuOf(input, koho))
	end
	return subete
end

local function haniMoji(r: Rect?): string
	if not r then
		return "-"
	end
	return string.format("%.1f,%.1f %.1fx%.1f", r.x, r.y, r.width, r.height)
end

-- 記録の 1 行（HikeiNoticeController が List の Attribute の SaigoFudaKoho に書く）。
-- 「候補 Oku|Michi|Fuyo gui=Oku|Michi shikai=… basho=前>後 riyu=元の決まりで保持になる理由 fuda=前の置き場所>後の置き場所 mae=知らせ|固定札 ato=知らせ|固定札
-- iru=要る範囲 fusoku=部品:幅x高さ(要る幅x高さ/空きの幅x高さ) +1=Oku|Michi kakaru=理由 moto=値の出どころ」
function HikeiNoticeFuda.kirokuOf(k: Kekka): string
	return string.format(
		"%s %s gui=%s shikai=%s basho=%s>%s riyu=%s fuda=%s>%s mae=%s|%s ato=%s|%s iru=%s fusoku=%s:%.1fx%.1f(%.1fx%.1f/%.1fx%.1f) +1=%s kakaru=%s moto=%s",
		k.namae,
		if k.fuyo then "Fuyo" elseif k.hairu then "Oku" else "Michi",
		if k.guiHairu then "Oku" else "Michi",
		k.shikai,
		k.maeBasho,
		k.atoBasho,
		k.maeRiyu,
		k.fudaBashoMae,
		k.fudaBashoAto,
		haniMoji(k.mae.shirase),
		haniMoji(k.mae.fuda),
		haniMoji(k.ato.shirase),
		haniMoji(k.ato.fuda),
		haniMoji(k.iru),
		k.fusokuNani,
		k.fusokuHaba,
		k.fusokuTakasa,
		k.iruHaba,
		k.iruTakasa,
		k.akiHaba,
		k.akiTakasa,
		if k.ooiHairu then "Oku" else "Michi",
		table.concat(k.kakaru, ","),
		k.moto
	)
end

-- 窓口の DumpHikeiNoticeFuda の「名前=値」の引数を読む。4 つの数（x,y,幅,高さ）は範囲、2 つの数（幅,高さ）は大きさ。
-- shikai は「nashi」（取れていて何も無い）か「名前:x,y,幅,高さ」を ; でつなぐ。読めなければ nil と、読めなかった引数
export type DumpSettei = {
	sumaho: boolean?,
	tablet: boolean?,
	riyu: string?,
	tashi: number?,
	-- 元の場所に 1 行で出したら実描画で入らなかった（HikeiNoticeController の motoNg）
	motoNg: boolean?,
	ue: { number }?,
	kaiwa: Rect?,
	fuda: Rect?,
	shirase: { haba: number, takasa: number }?,
	jump: Rect?,
	anzen: Rect?,
	shikai: { Buhin }?,
}

local function kazuOf(moji: string): { number }?
	local kazu: { number } = {}
	for _, each in string.split(moji, ",") do
		local n = tonumber(each)
		if not n or n ~= n then
			return nil
		end
		table.insert(kazu, n)
	end
	return kazu
end

local function rectOf(moji: string): Rect?
	local kazu = kazuOf(moji)
	if not kazu or #kazu ~= 4 then
		return nil
	end
	return { x = kazu[1], y = kazu[2], width = kazu[3], height = kazu[4] }
end

function HikeiNoticeFuda.parseDump(args: { unknown }): (DumpSettei?, string?)
	local settei: DumpSettei = {}
	for _, arg in args do
		if type(arg) ~= "string" then
			return nil, tostring(arg)
		end
		local moji = arg :: string
		local kagi, atai = string.match(moji, "^(%a+)=(.*)$")
		local name = string.lower(kagi or moji)
		local value = (atai or "") :: string
		if name == "sumaho" and not kagi then
			settei.sumaho = true
		elseif name == "tablet" and not kagi then
			settei.tablet = true
		elseif name == "motong" and not kagi then
			settei.motoNg = true
		elseif name == "riyu" and value ~= "" then
			settei.riyu = value
		elseif name == "tashi" and tonumber(value) then
			settei.tashi = tonumber(value)
		elseif name == "ue" and kazuOf(value) then
			settei.ue = kazuOf(value)
		elseif name == "kaiwa" and rectOf(value) then
			settei.kaiwa = rectOf(value)
		elseif name == "fuda" and rectOf(value) then
			settei.fuda = rectOf(value)
		elseif name == "jump" and rectOf(value) then
			settei.jump = rectOf(value)
		elseif name == "anzen" and rectOf(value) then
			settei.anzen = rectOf(value)
		elseif name == "shirase" and kazuOf(value) and #(kazuOf(value) :: { number }) == 2 then
			local kazu = kazuOf(value) :: { number }
			settei.shirase = { haba = kazu[1], takasa = kazu[2] }
		elseif name == "shikai" and string.lower(value) == "nashi" then
			settei.shikai = {}
		elseif name == "shikai" and value ~= "" then
			local shikai: { Buhin } = {}
			for _, each in string.split(value, ";") do
				local namae, hani = string.match(each, "^(%a+):(.*)$")
				local rect = if hani then rectOf(hani :: string) else nil
				if not namae or not rect then
					return nil, moji
				end
				table.insert(shikai, { name = namae :: string, rect = rect })
			end
			settei.shikai = shikai
		else
			return nil, moji
		end
	end
	return settei, nil
end

local function haniHyo(r: Rect?): { number }?
	if not r then
		return nil
	end
	local function marume(n: number): number
		return math.round(n * 10) / 10
	end
	return { marume(r.x), marume(r.y), marume(r.width), marume(r.height) }
end

-- 窓口の DumpHikeiNoticeFuda の返り値（JSON にする表）。画面の大きさ haba x takasa と settei（parseDump）から、失敗の知らせ
-- （見出し「秘計」・理由 settei.riyu。省くと NoSlot）1 件の、全部の候補の結果。文の高さは文字数からの見積もり
-- （hakari = "Mitsumori"。実描画の行数は tashi と shirase で渡す）。範囲は { x, y, 幅, 高さ }（実際のピクセル。小数 1 桁）。
-- soto は、固定札を出していない間（拠点の外）に固定札の場所を避けずに置いた結果（通常の形の固定札・スマホの省スペース版
-- （sumaho）の候補とは別の計測）。理由が違えば nil
function HikeiNoticeFuda.dumpOf(haba: number, takasa: number, settei: DumpSettei): { [string]: any }?
	local riyu = settei.riyu or "NoSlot"
	local detail = (HikeiNotice.failureMessages :: { [string]: string })[riyu]
	if not detail then
		return nil
	end
	local input: Input = {
		gamenHaba = haba,
		gamenTakasa = takasa,
		sumaho = settei.sumaho,
		tablet = settei.tablet,
		kaiwa = settei.kaiwa,
		ue = settei.ue,
		title = HikeiNotice.titleOf({ kind = "Shippai", userName = "", gun = "Mikatagun", reason = riyu } :: any),
		detail = detail,
		detailKugiri = (HikeiNotice.failureKugiri :: { [string]: { string } })[riyu],
		titleTakasa = HikeiNoticeFuda.MITSUMORI_TITLE,
		detailTakasa = HikeiNoticeFuda.MITSUMORI_DETAIL,
		detailTashi = settei.tashi,
		jitsuKen = if settei.motoNg then { hikei = true, motoNg = true, shiboriTashi = settei.tashi } else nil,
		fudaJitsu = settei.fuda,
		shiraseJitsu = settei.shirase,
		jump = settei.jump,
		anzen = settei.anzen,
		shikai = settei.shikai,
	}
	local koho: { any } = {}
	local kiroku: { string } = {}
	local soto: { [string]: any }? = nil
	for _, k in HikeiNoticeFuda.subeteOf(input) do
		soto = soto or { basho = k.soto.basho, riyu = k.soto.riyu, shirase = haniHyo(k.soto.shirase) }
		table.insert(koho, {
			namae = k.namae,
			kekka = if k.fuyo then "Fuyo" elseif k.hairu then "Oku" else "Michi",
			gui = k.guiHairu,
			shikai = k.shikai,
			kakaru = k.kakaru,
			basho = { k.maeBasho, k.atoBasho },
			riyu = k.maeRiyu,
			fudaBasho = { k.fudaBashoMae, k.fudaBashoAto },
			fudaCompact = k.fudaCompact,
			mae = { shirase = haniHyo(k.mae.shirase), fuda = haniHyo(k.mae.fuda) },
			ato = { shirase = haniHyo(k.ato.shirase), fuda = haniHyo(k.ato.fuda) },
			iru = haniHyo(k.iru),
			kasanari = { fuda = k.kasanariFuda, shirase = k.kasanariShirase },
			fusoku = {
				nani = k.fusokuNani,
				haba = math.round(k.fusokuHaba * 10) / 10,
				takasa = math.round(k.fusokuTakasa * 10) / 10,
				iru = { math.round(k.iruHaba * 10) / 10, math.round(k.iruTakasa * 10) / 10 },
				aki = { math.round(k.akiHaba * 10) / 10, math.round(k.akiTakasa * 10) / 10 },
			},
			ooi = k.ooiHairu,
			moto = k.moto,
		})
		table.insert(kiroku, HikeiNoticeFuda.kirokuOf(k))
	end
	return {
		gamen = { haba, takasa },
		sumaho = settei.sumaho == true,
		tablet = settei.tablet == true,
		riyu = riyu,
		bun = detail,
		hakari = "Mitsumori",
		-- 固定札を出していない間（拠点の外）の、固定札の場所を避けない置き場所（候補とは別の計測）
		soto = soto,
		koho = koho,
		kiroku = kiroku,
	}
end

return HikeiNoticeFuda
