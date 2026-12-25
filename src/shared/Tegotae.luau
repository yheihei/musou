--!strict
-- 当たりの手応えの合図。サーバーの CombatService が、判定 1 つで敵に当てたときに 1 回だけ、当てた人の Player の Attribute に 1 行で
-- 書き（kaku）、本人の画面の TegotaeController が読んで（yomu）、体の動きの止め（AtariTome）・カメラの揺れ（KameraYure）・画角の
-- 一押し（Gakaku）に配る。値は Config.luau の Tegotae 節と KameraYure 節。Roblox の API は使わない
--
-- - 重さは 3 つ。通常の 1〜5 段目とチャージの途中は Karui、締め（通常の 6 段目・C1〜C6 の最後・ガードカウンターの返し）は Shime、
--   奥義の最後の一段は Ougi
-- - 奥義の途中と、次の判定がすぐ（Aida 秒より早く）来る途中の当たりは知らせない（多段の技がずっと止まって見えないように）
-- - 遅れて届く当たり（飛び道具）は知らせない（投げた後の体を止めない）
-- - 当たりの音の合図（MeichuOto）とは分ける。あちらは音が重ならないように間引く

local Config = require("./Config")

local Tegotae = {}

-- 当てた人の Player に書く Attribute の名前
Tegotae.ATTRIBUTE = "Tegotae"

export type Omosa = "Karui" | "Shime" | "Ougi"

-- 判定 1 つの当たり。kazu は当てた数、taoshita はそのうち倒した下忍の数、sho は将か首領に当てたか、hajime は行動を始めた時刻
-- （キャラクターの Attribute の ActionStartedAt）
export type Aizu = {
	omosa: Omosa,
	kazu: number,
	taoshita: number,
	sho: boolean,
	hajime: number,
}

-- 確かめる用に、手応えの種類ごとの倍率を変える workspace の Attribute（窓口の SetTegotae が書く。無ければ 1、0 なら出さない）
Tegotae.BAI = { Tome = "TegotaeTome", Yure = "TegotaeYure", Gakaku = "TegotaeGakaku" }

local OMOSA: { [string]: Omosa } = { Karui = "Karui", Shime = "Shime", Ougi = "Ougi" }
-- 行動を始めた時刻を同じとみなす差（秒）。文字列にするときの丸めより広い
local ONAJI = 0.001

-- 行動の判定の時刻 times（早い順）のうち、時刻 at の判定の重さ。知らせない判定なら nil。shime は締めの当たりか、ougi は奥義か
function Tegotae.omosaOf(times: { number }, at: number, shime: boolean, ougi: boolean): Omosa?
	if shime then
		return if ougi then "Ougi" else "Shime"
	end
	if ougi then
		return nil
	end
	for _, tsugi in times do
		if tsugi > at + ONAJI and tsugi - at < Config.Tegotae.Aida then
			return nil
		end
	end
	return "Karui"
end

-- Attribute に書く 1 行。bango は当たりごとに変わる番号（同じ中身が続いても、クライアントが変化を受け取れるように）
function Tegotae.kaku(bango: number, aizu: Aizu): string
	return string.format(
		"%d:%s:%d:%d:%d:%.4f",
		bango,
		aizu.omosa,
		aizu.kazu,
		aizu.taoshita,
		if aizu.sho then 1 else 0,
		aizu.hajime
	)
end

-- Attribute の値から当たりを読む。形が違えば nil
function Tegotae.yomu(value: unknown): Aizu?
	if type(value) ~= "string" then
		return nil
	end
	local moji, kazu, taoshita, sho, hajime = string.match(value, "^%d+:(%a+):(%d+):(%d+):([01]):(%d+%.%d+)$")
	local omosa = if moji then OMOSA[moji] else nil
	local kazuAtai, taoshitaAtai, hajimeAtai = tonumber(kazu), tonumber(taoshita), tonumber(hajime)
	if not omosa or not kazuAtai or not taoshitaAtai or not hajimeAtai then
		return nil
	end
	return { omosa = omosa, kazu = kazuAtai, taoshita = taoshitaAtai, sho = sho == "1", hajime = hajimeAtai }
end

-- 行動を始めた時刻 a と b が、同じ行動のものか
function Tegotae.onajiKa(a: number, b: number): boolean
	return math.abs(a - b) <= ONAJI
end

-- 武器種 bukishu の当たり aizu で、体の動きを止める秒
function Tegotae.tomeOf(bukishu: string, aizu: Aizu): number
	local def = Config.Tegotae.Tome
	local omosa = def.Bukishu[bukishu] or def.Kihon
	local byo = omosa[aizu.omosa]
	if aizu.omosa ~= "Karui" and aizu.kazu >= def.Ninzu.Kazu then
		byo += def.Ninzu.Tasu
	end
	return byo
end

return Tegotae
