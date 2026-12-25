--!strict
-- 知らせの帯（画面の左右いっぱいの 1 行。本人 2026-12-25「左下の情報のカードが目立たない」「色で良い情報悪い情報分けてね」）の、
-- 色・太さ・出しておく秒・名前の色・字を置ける幅を決める計算。Roblox の API は使わない。描くのは ShiraseObiHyoji、
-- 知らせの順番と消える時刻は HikeiNoticeController。値は Config.luau の ShiraseObi 節
--
-- - 色は 4 つ。良い（藍）・悪い（朱）・目標（墨に金）・どちらでもない（墨）。良し悪しは知らせの音と同じ表（HokokuOto.KEI）で決める
-- - 軽い知らせ（再出撃・補充へ戻る・士気・秘計の失敗と時間切れ）は、細く短い帯にする（本人 2026-12-26）
-- - 出しておく秒は、台詞を読む目安（Config.luau の KaiwaWaku 節の BubunJikan・BubunPerChar）を文の長さに掛けて決め、今までの
--   一律の秒（Hikei 節の NoticeTime）より長くはしない（本人 2026-12-26）

local Config = require("./Config")
local HokokuOto = require("./HokokuOto")

local ShiraseObi = {}

export type Iro = "Yoi" | "Warui" | "Mokuhyo" | "Futsu"
-- 帯の色と、細く短い帯にするか
export type Sugata = { iro: Iro, hosoi: boolean }
-- 色を付ける名前と、その軍
export type Namae = { na: string, gun: string }

local KEI_IRO: { [string]: Iro } = { Ryoho = "Yoi", Akuho = "Warui" }

-- 細い帯にする、上忍の軍団の知らせ（GundanNotice の kind）
local HOSOI_GUNDAN: { [string]: boolean } = { Saishutsugeki = true, Kikan = true }

-- 目標の指示の帯
ShiraseObi.MOKUHYO = { iro = "Mokuhyo", hosoi = false } :: Sugata

-- 札に持たせる音 oto（HokokuOto）から、軍 playerGun のプレイヤーに見せる帯の姿を決める。表に無い種類は、どちらでもない細い帯
function ShiraseObi.sugataOf(oto: HokokuOto.Oto, playerGun: string): Sugata
	local shurui = oto.shurui
	if shurui == "Gundan" or shurui == "Shiki" then
		local kind = oto.kind or ""
		local kei = HokokuOto.keiOf(shurui, kind, oto.gun or "", playerGun)
		return {
			iro = if kei then KEI_IRO[kei] else "Futsu",
			hosoi = shurui == "Shiki" or HOSOI_GUNDAN[kind] == true,
		}
	end
	local kei = if shurui == "Saku" then HokokuOto.KEI.Saku[oto.kind or ""] else HokokuOto.KEI.Itsumo[shurui]
	return { iro = if kei then KEI_IRO[kei] else "Futsu", hosoi = kei == nil }
end

-- 秘計の知らせ（HikeiNotice の kind、発動者の軍 gun）の帯の姿。発動は味方なら良い・敵なら悪い、打ち消されたのはその逆。
-- 失敗と時間切れは、どちらでもない細い帯
function ShiraseObi.sugataOfHikei(kind: string, gun: string, playerGun: string): Sugata
	if kind == "Hatsudo" then
		return { iro = if gun == playerGun then "Yoi" else "Warui", hosoi = false }
	elseif kind == "Uchikeshi" then
		return { iro = if gun == playerGun then "Warui" else "Yoi", hosoi = false }
	end
	return { iro = "Futsu", hosoi = true }
end

-- 文の長さ（漢字とかなを 1、英数字と記号を HankakuHaba と数える）。読む秒と、測り終えるまでの幅の見込みに使う
function ShiraseObi.nagasaOf(text: string): number
	local nagasa = 0
	for _, code in utf8.codes(text) do
		nagasa += if code >= 0x2E80 then 1 else Config.ShiraseObi.HankakuHaba
	end
	return nagasa
end

-- 文 text の帯を出しておく秒
function ShiraseObi.byoOf(text: string): number
	local p = Config.KaiwaWaku
	return math.min(p.BubunJikan + ShiraseObi.nagasaOf(text) * p.BubunPerChar, Config.Hikei.NoticeTime)
end

local NIGASU = { ["&"] = "&amp;", ["<"] = "&lt;", [">"] = "&gt;", ['"'] = "&quot;", ["'"] = "&apos;" }

-- RichText の文にする時に、記号をそのまま出る書き方へ直す（プレイヤーの名前が混ざる）
function ShiraseObi.nigasu(text: string): string
	return (string.gsub(text, "[&<>\"']", NIGASU))
end

-- 文 text の中の名前 namae に、軍ごとの色 iro（"#a5ccff" など）を付けた RichText の文。長い名前から探し、見つからない
-- 名前はそのまま。名前の無い文も、記号を直した RichText で返す
function ShiraseObi.nuruOf(text: string, namae: { Namae }, iro: { [string]: string }): string
	local narabi = table.clone(namae)
	table.sort(narabi, function(a, b)
		return #a.na > #b.na
	end)
	local function nuru(bun: string, ban: number): string
		local each = narabi[ban]
		if not each then
			return ShiraseObi.nigasu(bun)
		end
		local kara, made: number? = nil, nil
		if each.na ~= "" and iro[each.gun] then
			kara, made = string.find(bun, each.na, 1, true)
		end
		if not kara or not made then
			return nuru(bun, ban + 1)
		end
		return nuru(string.sub(bun, 1, kara - 1), ban + 1)
			.. `<font color="{iro[each.gun]}">{ShiraseObi.nigasu(each.na)}</font>`
			.. nuru(string.sub(bun, made + 1), ban)
	end
	return nuru(text, 1)
end

-- 画面の高さ takasa の、帯の高さ（太い帯・細い帯）
function ShiraseObi.takasaOf(takasa: number): (number, number)
	local p = Config.ShiraseObi
	local futoi = math.round(math.clamp(takasa * p.TakasaWariai, p.TakasaMin, p.TakasaMax))
	return futoi, math.min(math.max(math.round(futoi * p.HosoiBai), p.HosoiMin), futoi)
end

export type Shikaku = { x: number, y: number, width: number, height: number }

-- 帯の字を置ける横の範囲（左端と幅）。操作ボタンを出している画面では、スティックの場所（左の StickWariai）と、字の高さ
-- （上端 ue・下端 shita）に掛かる操作ボタン botan のうち左端の前までにする。出していなければ（botan が nil）画面の幅いっぱい
function ShiraseObi.akiOf(haba: number, ue: number, shita: number, botan: { Shikaku }?): (number, number)
	local p = Config.ShiraseObi
	local hidari = if botan then haba * p.StickWariai else 0
	local migi = haba
	for _, each in botan or {} do
		if each.y < shita and each.y + each.height > ue and each.x > hidari then
			migi = math.min(migi, each.x)
		end
	end
	return hidari + p.Yohaku, math.max(migi - hidari - p.Yohaku * 2, 0)
end

-- 字の大きさ。takasa は帯の高さ、haba は字を置ける幅、hi は文の幅の、字の大きさに対する比。入らなければ縮める
function ShiraseObi.mojiOf(takasa: number, haba: number, hi: number): number
	local p = Config.ShiraseObi
	return math.max(math.min(math.floor(takasa * p.MojiBai), math.floor(haba / math.max(hi, 0.5))), p.MojiMin)
end

return ShiraseObi
