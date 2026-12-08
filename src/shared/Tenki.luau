--!strict
-- 天気（#404。晴れ・曇り・雨）。ステージの状態の 1 つで、サーバー（TenkiService）が持ち、ほかの仕組みは状態を読むだけ
-- （飛び道具の雨で撃てない・景色の雨の空・雨の粒と音）。ステージ ID では分けない。値は Config.luau の Tenki 節。
-- Roblox の API は使わない。
--
-- - ステージの始めの天気は、ステージの定義の省ける欄 tenki（Stages.luau）。欄が無ければ晴れ（今までどおり。hajimeOf）
-- - サーバーは、今の天気・前の天気・切り替わった時刻（サーバーの時刻。workspace:GetServerTimeNow）を 1 つの文字列にして
--   workspace の Attribute（ATTRIBUTE）に書く（textOf・yomu。新しい Remote は無い。途中参加の画面にも届く）
-- - 全員の画面で同じ時に雨になるよう、切り替わりの演出（空が暗くなる → 雷 → 降り出す）は、切り替わった時刻からの経過
--   （keikaOf）だけで決める。サーバーの「雨で撃てない」（futteiruKa）と画面の降り始め（furiOf）は同じ FuriMachi 秒で始まる
-- - ステージの始めからの天気（切り替わった時刻が 0）は、演出なしで始めからその天気（経過は無限）
-- - 雷は、経過が雷の時刻をまたいだ瞬間を見た画面だけが鳴らす（kaminariOf。途中参加・範囲へ入り直した画面では鳴り直さない）

local Config = require("./Config")

local Tenki = {}

export type Tenki = "Hare" | "Kumori" | "Ame"

-- 今の天気・前の天気・切り替わった時刻（サーバーの時刻。0 は始めから）
export type Jotai = { tenki: Tenki, mae: Tenki, kawattaAt: number }

-- 天気を書く workspace の Attribute
Tenki.ATTRIBUTE = "Tenki"

Tenki.HARE = "Hare" :: Tenki
Tenki.KUMORI = "Kumori" :: Tenki
Tenki.AME = "Ame" :: Tenki

local NARABI: { Tenki } = { "Hare", "Kumori", "Ame" }

-- 天気の名前の並び（晴れ・曇り・雨の順）
function Tenki.narabi(): { Tenki }
	return table.clone(NARABI)
end

function Tenki.isTenki(value: unknown): boolean
	return value == "Hare" or value == "Kumori" or value == "Ame"
end

-- 窓口の文字（hare・kumori・ame。大文字と小文字は問わない）を天気にする。合わなければ nil
function Tenki.parse(value: unknown): Tenki?
	if type(value) ~= "string" then
		return nil
	end
	local text = string.lower(value)
	for _, tenki in NARABI do
		if string.lower(tenki) == text then
			return tenki
		end
	end
	return nil
end

-- ステージの始めの天気。ran はステージの定義の欄 tenki（無ければ nil）。欄が無い・天気でない値は晴れ
function Tenki.hajimeOf(ran: unknown): Tenki
	return if Tenki.isTenki(ran) then ran :: Tenki else "Hare"
end

-- 始めからその天気の状態（切り替わりの演出なし）
function Tenki.newJotai(tenki: Tenki?): Jotai
	local t: Tenki = tenki or "Hare"
	return { tenki = t, mae = t, kawattaAt = 0 }
end

-- 天気を tsugi に切り替えた状態。now はサーバーの時刻。同じ天気なら jotai のまま（切り替わった時刻を動かさない）
function Tenki.kaeru(jotai: Jotai, tsugi: Tenki, now: number): Jotai
	if jotai.tenki == tsugi then
		return jotai
	end
	return { tenki = tsugi, mae = jotai.tenki, kawattaAt = now }
end

-- Attribute に書く文字列（今の天気;前の天気;切り替わった時刻）
function Tenki.textOf(jotai: Jotai): string
	return `{jotai.tenki};{jotai.mae};{string.format("%.3f", jotai.kawattaAt)}`
end

-- Attribute の値を状態にする。文字列でない・形が合わない値は、始めから晴れ
function Tenki.yomu(text: unknown): Jotai
	if type(text) ~= "string" then
		return Tenki.newJotai()
	end
	local parts = string.split(text, ";")
	local at = tonumber(parts[3])
	if #parts ~= 3 or not Tenki.isTenki(parts[1]) or not Tenki.isTenki(parts[2]) or not at then
		return Tenki.newJotai()
	end
	return { tenki = parts[1] :: Tenki, mae = parts[2] :: Tenki, kawattaAt = at }
end

-- 切り替わってからの秒。始めからの天気（切り替わった時刻が 0 以下）は無限。時刻のずれで負になっても 0
function Tenki.keikaOf(jotai: Jotai, now: number): number
	if jotai.kawattaAt <= 0 then
		return math.huge
	end
	return math.max(now - jotai.kawattaAt, 0)
end

local function nameraka(w: number): number
	local x = math.clamp(w, 0, 1)
	return x * x * (3 - 2 * x)
end

-- 空・霧・光を、前の天気の姿（0）から今の天気の姿（1）へ寄せる重み。Kirikae 秒でなめらかに進む
function Tenki.soraOf(jotai: Jotai, now: number, params: Config.TenkiSection?): number
	local p = params or Config.Tenki
	if jotai.tenki == jotai.mae or p.Kirikae <= 0 then
		return 1
	end
	return nameraka(Tenki.keikaOf(jotai, now) / p.Kirikae)
end

-- サーバーから見て雨が降っているか（飛び道具が撃てなくなる時）。雨へ切り替わってから FuriMachi 秒（空が暗くなり雷が鳴る間）は
-- まだ降っていない。雨でなくなったら、その時から降っていない
function Tenki.futteiruKa(jotai: Jotai, now: number, params: Config.TenkiSection?): boolean
	local p = params or Config.Tenki
	return jotai.tenki == "Ame" and Tenki.keikaOf(jotai, now) >= p.Ame.FuriMachi
end

-- 画面の雨の強さ（0〜1。粒の数と雨の音に掛ける）。雨へ切り替わると FuriMachi 秒待ってから FuriByo 秒で降りきり、雨から
-- ほかの天気へ切り替わると YamiByo 秒でやむ。雨の絡まない切り替わりは 0
function Tenki.furiOf(jotai: Jotai, now: number, params: Config.TenkiSection?): number
	local p = params or Config.Tenki
	local keika = Tenki.keikaOf(jotai, now)
	if jotai.tenki == "Ame" then
		if jotai.mae == "Ame" then
			return 1
		elseif p.Ame.FuriByo <= 0 then
			return if keika >= p.Ame.FuriMachi then 1 else 0
		end
		return math.clamp((keika - p.Ame.FuriMachi) / p.Ame.FuriByo, 0, 1)
	elseif jotai.mae == "Ame" then
		if p.Ame.YamiByo <= 0 then
			return 0
		end
		return math.clamp(1 - keika / p.Ame.YamiByo, 0, 1)
	end
	return 0
end

-- 前に見た経過 maeKeika（この切り替わりをまだ見ていなければ nil）から今の経過 keika までの間に、鳴らす雷の時刻（切り替わって
-- からの秒）。雨へ切り替わった時だけで、時刻をまたいだ瞬間を見た時にだけ返す。まだ見ていなかった画面（途中参加・範囲へ
-- 入り直した・始めから雨）には返さない
function Tenki.kaminariOf(jotai: Jotai, maeKeika: number?, keika: number, params: Config.TenkiSection?): { number }
	local p = params or Config.Tenki
	local result: { number } = {}
	if jotai.tenki ~= "Ame" or jotai.mae == "Ame" or not maeKeika then
		return result
	end
	for _, at in p.Kaminari.At do
		if maeKeika < at and at <= keika then
			table.insert(result, at)
		end
	end
	return result
end

-- 雷の光の強さ（画面の明るさに足す値）。kara は雷が鳴ってからの秒。鳴った瞬間が Hikari（動きを減らす設定 yowaku では
-- HikariYowai）で、Byo 秒でまっすぐ 0 へ戻る
function Tenki.hikariOf(kara: number, yowaku: boolean, params: Config.TenkiSection?): number
	local p = (params or Config.Tenki).Kaminari
	if kara < 0 or p.Byo <= 0 or kara >= p.Byo then
		return 0
	end
	return (if yowaku then p.HikariYowai else p.Hikari) * (1 - kara / p.Byo)
end

-- 雨の粒の Rate（1 秒に出す粒の数）。furi は雨の強さ（furiOf）。重い端末（omoi。スマホ・タブレット）は OmoiBai 倍、
-- 小さい画面（chiisai）は ChiisaiBai 倍に減らす（両方なら両方を掛ける）
function Tenki.tsubuRateOf(furi: number, omoi: boolean, chiisai: boolean, params: Config.TenkiSection?): number
	local p = (params or Config.Tenki).Tsubu
	local rate = p.Rate * math.clamp(furi, 0, 1)
	if omoi then
		rate *= p.OmoiBai
	end
	if chiisai then
		rate *= p.ChiisaiBai
	end
	return rate
end

-- 雨の粒の太さと透明度（#401）。小さい画面（chiisai）は、粒の数を増やさずに、太く濃くして筋を見せる（節の ChiisaiOkisa・
-- ChiisaiToumei。無ければ PC と同じ）。重い端末かどうかでは変えない（粒の数だけが変わる）
function Tenki.tsubuMitameOf(chiisai: boolean, params: Config.TenkiSection?): (number, number)
	local p = (params or Config.Tenki).Tsubu
	if chiisai then
		return p.ChiisaiOkisa or p.Okisa, p.ChiisaiToumei or p.Toumei
	end
	return p.Okisa, p.Toumei
end

-- 画面に同時に出ている粒のおおよその上限（Rate × 寿命の上限）。重さの目安（spec と確認用）
function Tenki.tsubuDojiOf(omoi: boolean, chiisai: boolean, params: Config.TenkiSection?): number
	local p = (params or Config.Tenki).Tsubu
	return Tenki.tsubuRateOf(1, omoi, chiisai, params) * math.max(p.Jumyo[1], p.Jumyo[2])
end

return Tenki
