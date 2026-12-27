--!strict
-- 当たりの手応えの合図。サーバーの CombatService が、判定 1 つで敵か壊せる物（罠の置物）に当てたときに 1 回だけ、当てた人の Player の
-- Attribute に 1 行で書き（kaku）、本人の画面の TegotaeController が読んで（yomu）、体の動きの止め（AtariTome）・カメラの揺れ（KameraYure）・画角の
-- 一押し（Gakaku）に配る。値は Config.luau の Tegotae 節と KameraYure 節。Roblox の API は使わない
--
-- - 重さは 4 つ。通常の 1〜5 段目とチャージの途中は Karui、通常の 6 段目とガードカウンターの返しは Shime、溜めて放つチャージの
--   締め（C1〜C6 の最後）は Tame、奥義の最後の一段は Ougi。Shime・Tame・Ougi をまとめて締めと呼ぶ。締めの直前（Aida 秒の中）に離れて出る当たりも締めに含める（C6 の、衝撃の前の重い一撃。連打の
--   続きの当たりは含めない）
-- - 次の判定がすぐ（Aida 秒より早く）来る途中の当たりは知らせない（多段の技がずっと止まって見えないように）
-- - 締めは行動ごとに 1 回。途中の当たりで全員を倒し、最後の一段に相手が残っていなくても、当てた行動なら知らせる
-- - 奥義の途中・相手の残っていない締め・遅れて届く締め（飛び道具）は、体を止めない合図（hajime が TOMENAI）にする。
--   揺れと画角だけを動かし、続けて振る体と、投げ終えた体は止めない
-- - 当たりの音の合図（MeichuOto）とは分ける。あちらは音が重ならないように間引く

local Config = require("./Config")

local Tegotae = {}

-- 当てた人の Player に書く Attribute の名前
Tegotae.ATTRIBUTE = "Tegotae"

export type Omosa = "Karui" | "Shime" | "Tame" | "Ougi"

-- 体を止めない合図の hajime
Tegotae.TOMENAI = 0

-- 判定 1 つの当たり。kazu は当てた数、taoshita はそのうち倒した下忍の数、sho は将か首領に当てたか、hajime は行動を始めた時刻
-- （キャラクターの Attribute の ActionStartedAt。体を止めない合図は TOMENAI）
export type Aizu = {
	omosa: Omosa,
	kazu: number,
	taoshita: number,
	sho: boolean,
	hajime: number,
}

-- 確かめる用に、手応えの種類ごとの倍率を変える workspace の Attribute（窓口の SetTegotae が書く。無ければ 1、0 なら出さない）
Tegotae.BAI = { Tome = "TegotaeTome", Yure = "TegotaeYure", Gakaku = "TegotaeGakaku" }

local OMOSA: { [string]: Omosa } = { Karui = "Karui", Shime = "Shime", Tame = "Tame", Ougi = "Ougi" }
-- 行動を始めた時刻を同じとみなす差（秒）。文字列にするときの丸めより広い
local ONAJI = 0.001

-- 行動の判定の時刻 times のうち、時刻 at の判定の重さ。知らせない判定なら nil。shimeAt は締めの時刻（奥義は最後の一段。無ければ
-- nil）、shimeOmosa はその行動の締めの重さ、hayasa は攻撃の速さ（times は速さで割った後の秒なので、判定の間は割る前の秒に戻して Aida と比べる。
-- 速さの特技で、手応えの出る回数を変えない）
function Tegotae.omosaOf(times: { number }, at: number, shimeAt: number?, shimeOmosa: Omosa, hayasa: number?): Omosa?
	local aida = Config.Tegotae.Aida / math.max(hayasa or 1, 0.01) - ONAJI
	if shimeAt and at <= shimeAt + ONAJI and at >= shimeAt - math.max(aida, ONAJI) then
		local renda = false
		if at < shimeAt - ONAJI then
			for _, mae in times do
				renda = renda or (mae < at - ONAJI and at - mae < aida)
			end
		end
		if not renda then
			return shimeOmosa
		end
	end
	for _, tsugi in times do
		if tsugi > at + ONAJI and tsugi - at < aida then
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
