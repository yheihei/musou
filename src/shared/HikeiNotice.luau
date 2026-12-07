--!strict
-- 秘計の知らせ（Remotes.NotifyHikei）の中身と、画面に出す文。Roblox の API は使わない。
--
-- - 発動・打ち消し・期限切れは出撃メンバー全員に、失敗は発動しようとした本人だけに送る
-- - 画面には秘計の名前を見出しに、誰の秘計がどうなったかを添える。色は発動者の軍の色にする（失敗は灰色）

local Gun = require("./Gun")
local Hikei = require("./Hikei")
local Moji = require("./Moji")

-- 知らせの種類。発動、打ち消し、期限切れ、失敗
export type Kind = "Hatsudo" | "Uchikeshi" | "Kigengire" | "Shippai"

export type Notice = {
	kind: Kind,
	-- 秘計 ID。持ち込んでいない番号の失敗では nil
	hikei: string?,
	-- 画面に出す発動者の名前。プレイヤーは表示名、上忍と首領は戦場の名前（「カルマ」「敵首領」。#119）
	userName: string,
	-- 発動者の軍
	gun: Gun.Gun,
	-- 失敗の理由。失敗のときだけある
	reason: Hikei.UseFailure?,
	-- 受け取る本人から見た発動者（#144 の PM判断 2026-11-14 19:54。サーバーが受け取る人ごとに決める。Honnin は本人、Mikata は
	-- 味方の他人、Teki は敵。無ければ分からない）
	dare: Dare?,
	-- 本人の操作の連番（HikeiService が本人の発動の操作ごとに 1 から振る。本人の発動・失敗と、その発動で出た効果の打ち消し・
	-- 期限切れに付く。他人の知らせには無い）
	sousa: number?,
	-- 発動した瞬間に、受け取る本人がその秘計の効果を直接受けたか（Jibun は受けた、Nashi は受けていない。サーバーが効果を受けた
	-- プレイヤーを知っている秘計の発動にだけ付く。無ければ分からない。HikeiNoticeBunrui）
	eikyo: Eikyo?,
	-- 本人が受けた効果が、知らせが届いた後も続くか（Tsuzuku）、受けた瞬間に終わったか（Owari）。eikyo が Jibun で、サーバーが
	-- 受け取る本人の分を知っているときだけ付く（大喝で強化を打ち消されただけなら Owari）。無ければ秘計の表
	-- （HikeiNoticeBunrui.HYO の uketa）で決める
	uketa: Uketa?,
	-- 発動から当たりまでの秒（#287）。予兆のある発動（敵の罠の地域）の近くにいる受け手にだけ付く。付いた知らせは、当たるまで
	-- 並びから押し出さず、保持にも戻さない（HikeiNoticeController）
	yocho: number?,
}

export type Dare = "Honnin" | "Mikata" | "Teki"
export type Eikyo = "Jibun" | "Nashi"
export type Uketa = "Tsuzuku" | "Owari"

local HikeiNotice = {}

HikeiNotice.kinds = { "Hatsudo", "Uchikeshi", "Kigengire", "Shippai" } :: { Kind }
HikeiNotice.dare = { "Honnin", "Mikata", "Teki" } :: { Dare }
HikeiNotice.eikyo = { "Jibun", "Nashi" } :: { Eikyo }
HikeiNotice.uketa = { "Tsuzuku", "Owari" } :: { Uketa }

-- 文は文字の表（MojiHyoHud の HikeiNotice.*）にあり、読むたびに今の言語で引く（#392）。
-- 表の文には、狭い知らせで折り返してよい場所に区切りの印（KUGIRI）を入れてある。印を取ると全文、印で切ると区切りの並びになる
-- （日本語も英語も同じ決め方。英語は語の間の空白を区切りの前の側に持つので、つなぐと全文になる）
local KUGIRI = "|"

-- 表の文（区切りの印つき）を、区切りの並びにして差込を埋める。差込は切ってから埋める（名前の中の字を区切りと読まない）
local function kugiriOf(key: string, vars: Moji.Vars?): { string }
	local list = string.split(Moji.get(key), KUGIRI)
	for index, bun in list do
		list[index] = Moji.sashikomu(bun, vars)
	end
	return list
end

-- 表の文（区切りの印つき）の全文
local function zenbunOf(key: string, vars: Moji.Vars?): string
	return table.concat(kugiriOf(key, vars))
end

-- 「名前 → キー」の表から、読むたびに今の言語で引く表を作る（引き方は今までと同じ `hyo[name]`。表に無い名前は nil）。
-- yomu は全文（zenbunOf）か区切りの並び（kugiriOf）
local function hyoOf<T>(keys: { [string]: string }, yomu: (key: string) -> T): { [string]: T }
	return setmetatable({}, {
		__index = function(_, name: any): T?
			local key = keys[name]
			return if key ~= nil then yomu(key) else nil
		end,
	}) :: any
end

-- 失敗の理由のキー（全文と区切りは同じ行から作る）
local FAILURE_KEY: { [string]: string } = {}
-- 失敗の理由の短い文のキー
local FAILURE_TANBUN_KEY: { [string]: string } = {}
for _, reason in Hikei.useFailures do
	FAILURE_KEY[reason] = `HikeiNotice.Failure.{reason}`
	FAILURE_TANBUN_KEY[reason] = `HikeiNotice.FailureTanbun.{reason}`
end

-- 失敗の理由の文（「その番号の秘計は持ち込んでいません」など。見出しが秘計の名前の理由は、文に名前を繰り返さない）
local failureMessages: { [Hikei.UseFailure]: string } = hyoOf(FAILURE_KEY, zenbunOf) :: any

HikeiNotice.failureMessages = failureMessages

-- 失敗の理由の文の区切り（つなぐと failureMessages の文になる。狭い知らせで折り返す場所。#144）
local failureKugiri: { [Hikei.UseFailure]: { string } } = hyoOf(FAILURE_KEY, kugiriOf) :: any

HikeiNotice.failureKugiri = failureKugiri

-- 失敗の理由の短い文（#144 の PM判断 2026-11-15 15:45「小画面で全文が置けない時は、同じ失敗理由が分かる短文を既存の空きに
-- 出す比較から」。切り替え HikeiNoticeShippaiTanbun のときだけ、固定札に掛かって全文が置けない本人の失敗に使う）。
-- 理由ごとに違う文にし、全文の決め手の語（番号・近く・戦闘中・倒れ・拠点の耐久など）を残す。日本語はどれも元の幅の 1 行に入る
-- 長さ（全角 7 字まで）
local failureTanbun: { [Hikei.UseFailure]: string } = hyoOf(FAILURE_TANBUN_KEY, zenbunOf) :: any

HikeiNotice.failureTanbun = failureTanbun

-- 短い文の区切り（つなぐと failureTanbun の文になる）
local failureTanbunKugiri: { [Hikei.UseFailure]: { string } } = hyoOf(FAILURE_TANBUN_KEY, kugiriOf) :: any

HikeiNotice.failureTanbunKugiri = failureTanbunKugiri

-- 比較用の置き場所の候補を本人ごとに切り替える Player の Attribute（窓口の SetHikeiNoticeKoho が書く。"E" は候補 E（攻撃
-- ボタンの下）、"F" は候補 F（固定札の下・画面の中央）、"EF" は両方（E が先）を試す、"Off" は試さない、無ければ Config.luau の
-- TouchControls 節の HikeiNoticeEKoho・HikeiNoticeFKoho）
HikeiNotice.KOHO_ATTRIBUTE = "HikeiNoticeKoho"

-- 候補 E を試すか。value は KOHO_ATTRIBUTE の値、kitei は既定（Config.luau の TouchControls 節の HikeiNoticeEKoho）
function HikeiNotice.eKohoOf(value: unknown, kitei: boolean): boolean
	if value == "E" or value == "EF" then
		return true
	elseif value == "Off" or value == "F" then
		return false
	end
	return kitei
end

-- 候補 F を試すか。value は KOHO_ATTRIBUTE の値、kitei は既定（Config.luau の TouchControls 節の HikeiNoticeFKoho）
function HikeiNotice.fKohoOf(value: unknown, kitei: boolean): boolean
	if value == "F" or value == "EF" then
		return true
	elseif value == "Off" or value == "E" then
		return false
	end
	return kitei
end

-- 窓口の SetHikeiNoticeKoho の値（e・f・ef・off。大文字と小文字は問わない）から KOHO_ATTRIBUTE に書く値。ほかは nil
function HikeiNotice.parseKoho(value: unknown): string?
	local moji = if type(value) == "string" then string.lower(value) else nil
	if moji == "e" then
		return "E"
	elseif moji == "f" then
		return "F"
	elseif moji == "ef" or moji == "e+f" then
		return "EF"
	elseif moji == "off" then
		return "Off"
	end
	return nil
end

-- 比較用の切り替えを本人ごとに決める Player の Attribute（窓口の SetHikeiNoticeShiken が書く。無ければ Config.luau の
-- TouchControls 節の既定）。bunrui は分類を保留の容量と落とす順へ効かせるか（HikeiNoticeBunrui）、sousa は本人の操作との
-- 対応づけで別の操作の結果をまとめない・古い結果を出さないか（HikeiNoticeSousaYokushi）、jump は候補 E・F が避けるジャンプを
-- 保守的な大きい範囲にするか（HikeiNoticeJumpHoshu）、fuda は拠点の固定札を出している間だけ知らせの配置が固定札の場所を
-- 避けるか（HikeiNoticeFudaMieruDake）、sage は保持している間に本人が受けた効果が終わった知らせの優先を下げるか
-- （HikeiNoticeKeizokuSage。分類を効かせている間だけ効く）、mamoru は見えている本人の操作の結果を、後から届いた低い知らせに
-- 押し出させないか（HikeiNoticeSousaMamoru。分類を効かせている間だけ効く）、jun は新しく届いた知らせを、保持している
-- 知らせと同じ優先順で選ぶか（HikeiNoticeYusenJun）、koma はコマ単位の見張り（HikeiNoticeKoma）を動かすか
-- （HikeiNoticeKomaShindan。on・off は決め打ち、auto は既定と、比較用の切り替えのどれかが既定と違う間）、keizoku は見えている
-- 「本人が受けて今も続いている結果」を、効果が続いている間だけ、後から届いた低い知らせに押し出させないか
-- （HikeiNoticeKeizokuMamoru。分類を効かせている間だけ効く）、tanbun は固定札に掛かって全文が置けない本人の失敗を、同じ理由の
-- 短い文で既存の置き場所に出すか（HikeiNoticeShippaiTanbun）
HikeiNotice.SHIKEN_ATTRIBUTE = {
	bunrui = "HikeiNoticeBunrui",
	sousa = "HikeiNoticeSousa",
	jump = "HikeiNoticeJump",
	fuda = "HikeiNoticeFudaMieruDake",
	sage = "HikeiNoticeKeizokuSage",
	mamoru = "HikeiNoticeSousaMamoru",
	jun = "HikeiNoticeYusenJun",
	koma = "HikeiNoticeKomaShindan",
	keizoku = "HikeiNoticeKeizokuMamoru",
	tanbun = "HikeiNoticeShippaiTanbun",
} :: { [string]: string }
-- 窓口の SetHikeiNoticeShiken の項目（説明と断りの文に書く順）
HikeiNotice.SHIKEN_KOMOKU = { "bunrui", "sousa", "jump", "fuda", "sage", "mamoru", "jun", "koma", "keizoku", "tanbun" }

-- 窓口の SetHikeiNoticeShiken の項目と値（on・off・auto。jump は hoshu も on と同じ。大文字と小文字は問わない）から、書く
-- Attribute の名前と値（"On"・"Off"。auto は消すので値は nil）。項目か値が違えば名前が nil
function HikeiNotice.parseShiken(komoku: unknown, value: unknown): (string?, string?)
	local name = if type(komoku) == "string" then HikeiNotice.SHIKEN_ATTRIBUTE[string.lower(komoku)] else nil
	local moji = if type(value) == "string" then string.lower(value) else nil
	if not name then
		return nil, nil
	end
	if moji == "on" or (moji == "hoshu" and name == HikeiNotice.SHIKEN_ATTRIBUTE.jump) then
		return name, "On"
	elseif moji == "off" then
		return name, "Off"
	elseif moji == "auto" then
		return name, nil
	end
	return nil, nil
end

-- 切り替えが入っているか。value は SHIKEN_ATTRIBUTE の値、kitei は既定
function HikeiNotice.shikenOf(value: unknown, kitei: boolean): boolean
	if value == "On" then
		return true
	elseif value == "Off" then
		return false
	end
	return kitei
end

-- 比較用の切り替えのどれかが、既定と違う値で効いているか（コマ単位の見張りを動かす条件。#144 の PM判断 2026-11-15 13:45
-- 「毎フレームの詳細計測は比較・診断中に限る」）。atai は項目ごとの SHIKEN_ATTRIBUTE の値、kitei は項目ごとの既定。
-- 既定と同じ向きの決め打ち（既定 off の項目の "Off"）は数えない。kitei に無い項目は見ない
function HikeiNotice.hikakuChuOf(atai: { [string]: unknown }, kitei: { [string]: boolean }): boolean
	for komoku, moto in kitei do
		if HikeiNotice.shikenOf(atai[komoku], moto) ~= moto then
			return true
		end
	end
	return false
end

-- 届いた値を知らせとして受け付けるか（dare・sousa・eikyo・uketa は無くてもよい。あれば型を確かめる）
function HikeiNotice.isNotice(value: unknown): boolean
	if type(value) ~= "table" then
		return false
	end
	local notice = value :: { [string]: unknown }
	if not table.find(HikeiNotice.kinds, notice.kind :: any) or not Gun.isGun(notice.gun) then
		return false
	end
	if type(notice.userName) ~= "string" then
		return false
	end
	if notice.dare ~= nil and not table.find(HikeiNotice.dare, notice.dare :: any) then
		return false
	end
	if notice.sousa ~= nil and (type(notice.sousa) ~= "number" or notice.sousa ~= notice.sousa) then
		return false
	end
	if notice.eikyo ~= nil and not table.find(HikeiNotice.eikyo, notice.eikyo :: any) then
		return false
	end
	if notice.uketa ~= nil and not table.find(HikeiNotice.uketa, notice.uketa :: any) then
		return false
	end
	-- 当たりまでの秒（#287）は 0 以上の数
	if notice.yocho ~= nil and (type(notice.yocho) ~= "number" or not ((notice.yocho :: number) >= 0)) then
		return false
	end
	if notice.hikei ~= nil and (type(notice.hikei) ~= "string" or not Hikei.get(notice.hikei :: string)) then
		return false
	end
	if notice.kind == "Shippai" then
		return table.find(Hikei.useFailures, notice.reason :: any) ~= nil
	end
	return notice.hikei ~= nil
end

-- 届いた知らせの発動者の名前（上忍と首領は、サーバーが名前の符号で送る。#392。プレイヤーの名前はそのまま届く）を、今の言語の
-- 名前に解いた写しを返す。受けた所（HikeiNoticeController）で 1 回通す
function HikeiNotice.yomu(notice: Notice): Notice
	local yonda = table.clone(notice)
	yonda.userName = Moji.toku(notice.userName)
	return yonda
end

-- 見出しに出す秘計の名前。秘計の無い失敗は「秘計」
function HikeiNotice.titleOf(notice: Notice): string
	local id = notice.hikei
	return if id and Hikei.get(id) then Hikei.nameOf(id) else Moji.get("HikeiNotice.TitleFallback")
end

-- 発動・打ち消し・時間切れの添える文のキー（差込の user は発動者の名前。サーバーが符号で送った名前は Moji が今の言語で解く）
local DETAIL_KEY: { [string]: string } = {
	Hatsudo = "HikeiNotice.Hatsudo",
	Uchikeshi = "HikeiNotice.Uchikeshi",
	Kigengire = "HikeiNotice.Kigengire",
}

-- 見出しに添える文
function HikeiNotice.detailOf(notice: Notice): string
	local key = DETAIL_KEY[notice.kind]
	if key then
		return zenbunOf(key, { user = notice.userName })
	end
	local reason = notice.reason
	return if reason then failureMessages[reason] or reason else Moji.get("HikeiNotice.DetailFallback")
end

-- 失敗の知らせの短い文と区切り（failureTanbun・failureTanbunKugiri）。失敗でない知らせ・理由の無い失敗・短い文の無い理由・
-- 短い文が全文より短くない理由は nil（短い文へ替えない）
function HikeiNotice.tanbunOf(notice: Notice): (string?, { string }?)
	local reason = notice.reason
	if notice.kind ~= "Shippai" or not reason then
		return nil, nil
	end
	local tanbun = failureTanbun[reason]
	local zenbun = failureMessages[reason]
	if not tanbun or not zenbun or (utf8.len(tanbun) or 0) >= (utf8.len(zenbun) or 0) then
		return nil, nil
	end
	return tanbun, failureTanbunKugiri[reason] or { tanbun }
end

-- 本人が敵の効果を実際に受けたか（敵の発動で、サーバーが「受け取る本人に効果がかかった」と載せた知らせだけ。#144 の PM判断
-- 2026-11-15 09:45。だれの発動か分からない・本人や味方の発動・かかっていない（Nashi）・載っていない知らせは受けていない）
function HikeiNotice.uketaKa(notice: Notice): boolean
	return notice.kind == "Hatsudo" and notice.dare == "Teki" and notice.eikyo == "Jibun"
end

-- 本人が敵の効果を実際に受けた発動の知らせ（uketaKa）の添える文と区切り（#144 の PM判断 2026-11-14 23:00 の 5。「発動」
-- だけでは本人が受けたことが分からないので、受けた結果として書く。回避の予告・今も続く危険とは書かない: 受けた事実だけで、
-- 効果が終わった後に出しても状態と食い違わない）。見出しが秘計の名前なので、文には繰り返さない。当たらない知らせは nil。
-- 分類を効かせる切り替え（Config.luau の TouchControls 節の HikeiNoticeBunrui。既定は off）のときだけ使う
function HikeiNotice.uketaDetailOf(notice: Notice): string?
	if not HikeiNotice.uketaKa(notice) then
		return nil
	end
	return zenbunOf("HikeiNotice.Uketa", { user = notice.userName })
end

function HikeiNotice.uketaKugiriOf(notice: Notice): { string }?
	if not HikeiNotice.uketaKa(notice) then
		return nil
	end
	return kugiriOf("HikeiNotice.Uketa", { user = notice.userName })
end

-- 添える文の区切り（つなぐと detailOf の文になる）。狭い知らせは、発動者の名前と助詞の後・文節の間で折り返す（#144）
function HikeiNotice.detailKugiriOf(notice: Notice): { string }
	local key = DETAIL_KEY[notice.kind]
	if key then
		return kugiriOf(key, { user = notice.userName })
	end
	local reason = notice.reason
	return if reason and failureKugiri[reason] then failureKugiri[reason] else { HikeiNotice.detailOf(notice) }
end

return HikeiNotice
