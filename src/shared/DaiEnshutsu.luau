--!strict
-- 戦闘の HUD の大演出の順番（#182 の PM判断 2026-10-21 20:52。本人の資料の A「墨斬り」の演出表を移した仮の決まり）。
-- 大演出（撃破の節目の墨帯、自分の秘計の枚の光と墨帯、拠点の制圧の知らせの払い）は同時に1件にし、危機を祝賀より先にする。
-- 節目と自分の秘計は、2026-10-22 15:37 の PM判断で画面の上寄りを横切る墨帯のカットイン（Sumiobi）にした。
-- Roblox の API は使わない。
-- 判断はクライアントの DaiEnshutsuKanri が持ち、節目は GekihaHyoji、秘計の枚は HUDController（タッチの配置は
-- TouchControlsController）、帯は SumiobiHyoji、拠点の制圧は HikeiNoticeController が出す。秒数は Config.luau の DaiEnshutsu 節と
-- GekihaEnshutsu 節の FushimeTime にある。
--
-- - 順番は、危機（Kiki）・敵将の討ち取り（Uchitori）・自分の秘計（Hikei）・自分の奥義（Ougi）・拠点の制圧（Seiatsu）・
--   節目（Fushime）の順。自分の入力の手応えを先にし、戦況の変化を撃破の祝賀より先にする。敵将の討ち取りは 1 戦に数回の一番の
--   見せ場なので、入力の手応えよりも先にする（#632 の PM判断 2026-12-25）。危機は画面に新しい大演出を出さず、今の表示（体力の赤・残り時間の赤・ミニマップ・
--   台詞・秘計の知らせの並び）を隠さないために、ほかの大演出を端に縮める
-- - 拠点の制圧（味方軍が拠点を取った。#182 の PM判断 10/22 朝の、資料の「拠点制圧 1.4 + 0.3 秒」）は、画面の真ん中に出さず、
--   今ある秘計の知らせの並び（右上、ミニマップの左）に「拠点制圧」の知らせを出し、大演出の間だけ払いと金の線と飛沫を添える。
--   端に縮めるときは払いを出さず、知らせだけを出す。知らせを出している間の次の制圧は1件にまとめる（seiatsuTextOf）
-- - 自分の奥義は帯を出さず、発動で寄って、最後の一撃の直前だけ画面を沈めるので、大演出に数えない（#642）。出している節目と制圧の
--   帯を打ち切らない。順番は、危機か上の大演出の間に寄せず・沈めないため（ueGaDeteiru）だけに使う
-- - 危機は、続く状態（自分の体力が KIKEN_TAIRYOKU 以下、残り時間の危険の赤）と、出来事（味方軍の拠点の孤立・味方部隊の苦戦・
--   味方の上忍の一時退避・再出撃不可・撤退）の後の KikiTime + Kieru 秒
-- - 大演出を出すときに、それより上の大演出か危機があれば端に縮める（Hashi。節目は文を出さずに数字の飾りだけにし、秘計は使用済みの
--   印だけを出す）。上の大演出を始めたら、出している下の大演出は打ち切って薄く消す（待たせて後から出さない）
-- - 撃破数の実数・秘計の使用済みの印は、大演出の順番によらずすぐ出す（ここで決めるのは飾りだけ）
-- - 遅れて効く秘計の実発火の帯（伏兵の奇襲・爆破罠の爆発。HikeiHakka。順番は自分の秘計）だけは、危機のうち味方部隊の苦戦
--   （出来事の Kusen）を数えない（#182 の PM判断 2026-10-23 11:45。奇襲した伏兵部隊自身がすぐ苦戦になって見せ場が消えるため）。
--   苦戦の間でも出し（isKiki の hakka）、出している間に苦戦が始まっても打ち切らない（kikiUchikiri の Kusen）。孤立・味方の上忍の
--   一時退避・再出撃不可・撤退・自分の体力・残り時間の危険の赤は今までどおり危機で、出さず、出していれば打ち切る。設置の帯と
--   ほかの大演出は苦戦も危機に数える。苦戦の知らせ（ミニマップの「!」など）はそのまま

local BattleStatus = require("./BattleStatus")
local Config = require("./Config")
local GundanNotice = require("./GundanNotice")
local Moji = require("./Moji")

export type Shurui = "Hikei" | "Seiatsu" | "Fushime" | "Ougi" | "Uchitori"
export type Katachi = "Midashi" | "Hashi"
-- 危機の出来事の種類。味方軍の拠点の孤立（Koritsu）、味方部隊の苦戦（Kusen）、味方の上忍の一時退避・再出撃不可・撤退（Gundan）
export type KikiDekigoto = "Koritsu" | "Kusen" | "Gundan"

export type State = {
	-- 出している大演出と、消えきる時刻
	dashite: { [Shurui]: number },
	-- 苦戦のほかの出来事の危機が続く時刻
	kikiUntil: number,
	-- 味方部隊の苦戦の危機が続く時刻
	kusenUntil: number,
	-- 出している自分の秘計の大演出が、遅れて効く秘計の実発火の帯か
	hakka: boolean,
}

local DaiEnshutsu = {}

-- 自分の体力の割合がこれ以下なら危機（HUD の体力のゲージを赤くする割合。HUDController が読む。危険の判定の 30% は変えない）
DaiEnshutsu.KIKEN_TAIRYOKU = 0.3

-- 大演出の順番（大きいほど先）
DaiEnshutsu.YUSEN = { Fushime = 1, Seiatsu = 2, Ougi = 3, Hikei = 4, Uchitori = 5 } :: { [Shurui]: number }

-- 体力 health（上限 maxHealth）が危険か（HUD の体力のゲージと体力の数を赤くする。危険の割合は KIKEN_TAIRYOKU。上限が 0 なら
-- 危険とみなす）。大演出の危機（isKiki）と違い、倒れている間（体力 0）も危険にする
function DaiEnshutsu.kikenTairyokuOf(health: number, maxHealth: number): boolean
	local ratio = if maxHealth > 0 then math.clamp(health / maxHealth, 0, 1) else 0
	return ratio <= DaiEnshutsu.KIKEN_TAIRYOKU
end

-- 危機にする上忍の軍団の知らせの種類（一時退避・再出撃不可・撤退。再出撃と補充の帰還（Kikan。生きて補充へ戻るだけ）は危機にしない）。
-- 窮地（#339）の「伏兵に囲まれた」「敗走」も、自分の軍の将なら危機（待たせるときも先に出す）
local KIKI_GUNDAN: { [GundanNotice.Kind]: boolean } =
	{ Taihi = true, Fuka = true, Tettai = true, Kyuchi = true, Utareta = true }

function DaiEnshutsu.new(): State
	return { dashite = {}, kikiUntil = -math.huge, kusenUntil = -math.huge, hakka = false }
end

-- 大演出 shurui を出す秒数（消すのにかける Kieru 秒を足した、消えきるまでの秒数）。節目は格 kaku の秒数
function DaiEnshutsu.jikanOf(shurui: Shurui, kaku: number?): number
	local p = Config.DaiEnshutsu
	if shurui == "Hikei" then
		return p.HikeiTime + p.Kieru
	elseif shurui == "Seiatsu" then
		return p.SeiatsuTime + p.Kieru
	elseif shurui == "Uchitori" then
		return p.UchitoriTime + p.Kieru
	end
	local times = Config.GekihaEnshutsu.FushimeTime
	return times[math.clamp(kaku or 1, 1, #times)] + p.Kieru
end

-- 時刻 now に出来事 dekigoto（省くと苦戦のほか）の危機を始める（KikiTime + Kieru 秒続ける。続いている間に起きたら延ばす）
function DaiEnshutsu.kikiDekigoto(state: State, now: number, dekigoto: KikiDekigoto?)
	local p = Config.DaiEnshutsu
	local untilAt = now + p.KikiTime + p.Kieru
	if dekigoto == "Kusen" then
		state.kusenUntil = math.max(state.kusenUntil, untilAt)
	else
		state.kikiUntil = math.max(state.kikiUntil, untilAt)
	end
end

-- 時刻 now が危機か。remaining は戦闘の残り時間（秒。戦闘の外は nil）、tairyoku は自分の体力の割合（キャラクターがいなければ nil）。
-- hakka は遅れて効く秘計の実発火の帯の判定で、味方部隊の苦戦を数えない
function DaiEnshutsu.isKiki(state: State, now: number, remaining: number?, tairyoku: number?, hakka: boolean?): boolean
	if now < state.kikiUntil then
		return true
	end
	if not hakka and now < state.kusenUntil then
		return true
	end
	if BattleStatus.remainingEmphasis(remaining) == "Danger" then
		return true
	end
	return tairyoku ~= nil and tairyoku > 0 and tairyoku <= DaiEnshutsu.KIKEN_TAIRYOKU
end

-- 上忍の軍団の知らせ（Remotes.NotifyGundan）が危機の出来事か。自分の軍 playerGun の上忍の一時退避・再出撃不可・撤退
function DaiEnshutsu.isKikiGundan(kind: GundanNotice.Kind, gun: string, playerGun: string): boolean
	return gun == playerGun and KIKI_GUNDAN[kind] == true
end

-- 出している間の大演出か（時刻 now に消えきっていない）
local function isDashite(state: State, shurui: Shurui, now: number): boolean
	local untilAt = state.dashite[shurui]
	return untilAt ~= nil and now < untilAt
end

-- 時刻 now に大演出 shurui を出すときの出し方。危機（kiki）か、それより上の大演出を出している間は Hashi（端に縮める）。
-- 同じ種類を出している間に出し直すのは Midashi（新しいほうに替える）
function DaiEnshutsu.katachiOf(state: State, shurui: Shurui, now: number, kiki: boolean): Katachi
	if kiki then
		return "Hashi"
	end
	local yusen = DaiEnshutsu.YUSEN[shurui]
	for other, otherYusen in DaiEnshutsu.YUSEN do
		if other ~= shurui and otherYusen > yusen and isDashite(state, other, now) then
			return "Hashi"
		end
	end
	return "Midashi"
end

-- 大演出 shurui を出していない扱いにする（自分の秘計なら、実発火の帯の印も外す）
local function nozoku(state: State, shurui: Shurui)
	state.dashite[shurui] = nil
	if shurui == "Hikei" then
		state.hakka = false
	end
end

-- 時刻 now に大演出 shurui を duration 秒（消えきるまで）出し始める。出している下の大演出を打ち切り、その種類を返す
-- （呼ぶ側が薄く消す）。hakka は自分の秘計の大演出が遅れて効く秘計の実発火の帯か（設置の帯からつないだときも真。設置の帯と
-- ほかの大演出は偽か省く）
function DaiEnshutsu.hajimeru(state: State, shurui: Shurui, now: number, duration: number, hakka: boolean?): { Shurui }
	local cut: { Shurui } = {}
	local yusen = DaiEnshutsu.YUSEN[shurui]
	for other, otherYusen in DaiEnshutsu.YUSEN do
		if other ~= shurui and otherYusen < yusen and isDashite(state, other, now) then
			nozoku(state, other)
			table.insert(cut, other)
		end
	end
	state.dashite[shurui] = now + duration
	if shurui == "Hikei" then
		state.hakka = hakka == true
	end
	return cut
end

-- 時刻 now に遅れて効く秘計の実発火の帯を出しているか
function DaiEnshutsu.hakkaDashiteOf(state: State, now: number): boolean
	return state.hakka and isDashite(state, "Hikei", now)
end

-- 時刻 now に危機になったときに打ち切る、出している大演出（呼ぶ側が薄く消す）。dekigoto は危機にした出来事（体力などの続く危機は
-- 省く）。味方部隊の苦戦（Kusen）では、出している実発火の帯は打ち切らない
function DaiEnshutsu.kikiUchikiri(state: State, now: number, dekigoto: KikiDekigoto?): { Shurui }
	local cut: { Shurui } = {}
	for shurui in DaiEnshutsu.YUSEN do
		if not isDashite(state, shurui, now) then
			continue
		end
		if dekigoto == "Kusen" and shurui == "Hikei" and state.hakka then
			continue
		end
		nozoku(state, shurui)
		table.insert(cut, shurui)
	end
	return cut
end

-- 自分の体力の割合が mae から ima に変わったときに打ち切る、出している大演出（呼ぶ側が薄く消す）。体力の危機が始まって、
-- 実発火の帯の危機（味方部隊の苦戦を数えない）が新しく始まったら全部を打ち切る。苦戦の間に体力の危機が始まっても、出している
-- 実発火の帯を打ち切る。remaining は戦闘の残り時間
function DaiEnshutsu.tairyokuUchikiri(
	state: State,
	now: number,
	remaining: number?,
	mae: number?,
	ima: number?
): { Shurui }
	if
		DaiEnshutsu.isKiki(state, now, remaining, mae, true) or not DaiEnshutsu.isKiki(state, now, remaining, ima, true)
	then
		return {}
	end
	return DaiEnshutsu.kikiUchikiri(state, now)
end

-- 大演出 shurui を止める（戦闘の外に出た・配置を替えたなど）
function DaiEnshutsu.owaru(state: State, shurui: Shurui)
	nozoku(state, shurui)
end

-- 添える文に名前を並べる拠点の数（超えた分は「ほか N か所」）
local SEIATSU_NAMES = 2

-- 拠点の制圧の知らせの見出しと添える文。names は1件にまとめた制圧した拠点の表示名（制圧した順）。2か所からは見出しに
-- 数を添え、添える文は SEIATSU_NAMES か所まで名前を並べる（知らせの枠の幅に収める）。文は文字の表の SeiatsuNotice.*
-- （#392。名前が符号でも Moji が今の言語で解く）
function DaiEnshutsu.seiatsuTextOf(names: { string }): (string, string)
	local count = #names
	local title = if count >= 2
		then Moji.get("SeiatsuNotice.TitleCount", { count = count })
		else Moji.get("SeiatsuNotice.Title")
	if count > SEIATSU_NAMES then
		return title,
			Moji.get(
				"SeiatsuNotice.DetailHoka",
				{ kyoten1 = names[1], kyoten2 = names[2], count = count - SEIATSU_NAMES, others = count - 1 }
			)
	elseif count == 2 then
		return title, Moji.get("SeiatsuNotice.DetailNi", { kyoten1 = names[1], kyoten2 = names[2] })
	end
	return title, Moji.get("SeiatsuNotice.Detail", { kyoten = names[1] or "" })
end

-- 拠点の制圧の知らせの、帯（ShiraseObi）に出す 1 行。名前の並べ方は seiatsuTextOf と同じ
function DaiEnshutsu.seiatsuObiOf(names: { string }): string
	local count = #names
	if count > SEIATSU_NAMES then
		return Moji.get(
			"SeiatsuNotice.ObiHoka",
			{ kyoten1 = names[1], kyoten2 = names[2], count = count - SEIATSU_NAMES }
		)
	elseif count == 2 then
		return Moji.get("SeiatsuNotice.ObiNi", { kyoten1 = names[1], kyoten2 = names[2] })
	end
	return Moji.get("SeiatsuNotice.Obi", { kyoten = names[1] or "" })
end

-- 知らせの並び（右上、ミニマップの左。HikeiNoticeController）に出している知らせの種類。Kiki は危機の知らせ（自分の軍の上忍の
-- 一時退避・再出撃不可・撤退。isKikiGundan）、Tsujo はほか（秘計・拠点の制圧・上忍の再出撃・敵軍の上忍の知らせ）
export type ShiraseShurui = "Kiki" | "Tsujo"

-- 上忍の軍団の知らせ（Remotes.NotifyGundan）の、知らせの並びでの種類
function DaiEnshutsu.shiraseShuruiOfGundan(kind: GundanNotice.Kind, gun: string, playerGun: string): ShiraseShurui
	return if DaiEnshutsu.isKikiGundan(kind, gun, playerGun) then "Kiki" else "Tsujo"
end

-- 秘計の使用済みの一覧が mae から ima に変わったときに、新しく使った秘計（ima にあって mae に無い ID）。初めて読んだとき
-- （mae が nil）は無し（出撃の初期化・途中参加・使用記録を空にしたときに大演出を出さない）
function DaiEnshutsu.shinkiShiyoOf(mae: { string }?, ima: { string }): { string }
	if mae == nil then
		return {}
	end
	local result: { string } = {}
	for _, id in ima do
		if not table.find(mae, id) then
			table.insert(result, id)
		end
	end
	return result
end

return DaiEnshutsu
