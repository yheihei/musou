--!strict
-- 右上の戦況報告（秘計の知らせの並び。HikeiNoticeController）と拠点の制圧・陥落に添える、プレイヤーの側から見た良い報告
-- （良報）と悪い報告（悪報）の音の決まり（#138 の PM判断 2026-10-22。本人の、良い報告と悪い報告を耳で聞き分けたいという感想）。
-- Roblox の API は使わない。鳴らすのはクライアントの HokokuOtoKanri。最短の間隔は Config.luau の Sound 節の HokokuKankaku にある。
--
-- - 素材は足さず、良報は拠点の制圧の法螺貝（Sounds.luau の Seiatsu）、悪報は拠点の陥落の太鼓（Kanraku）を使い回す
-- - 良し悪しは、知らせの陣営と出来事の種類で決める（画面の文では決めない）。上忍の軍団の知らせ（Remotes.NotifyGundan）は、
--   その上忍の軍から見た良し悪し（GUNDAN_KEI。撃破から続く一時退避・再出撃不可・撤退は悪く、再出撃は良い）を、上忍が
--   プレイヤーの軍でなければ裏返す。敵将の撃破（一時退避）・再出撃不可・撤退と味方の再出撃は良報、味方将の撃破（一時退避）・
--   再出撃不可・撤退と敵の再出撃は悪報
-- - 拠点は、自分の軍が制圧したら良報、自分の軍の拠点が陥落したら悪報（Sounds.kyotenSceneFor と同じ事実で、前と同じ音）
-- - 表に無い種類（知らない上忍の軍団の知らせ。秘計の知らせや撃破の札はここへ渡さない）は中立で、音を足さない
-- - 同じ上忍の撃破から続く一時退避・再出撃不可・撤退は同じ出来事として、最初の1件だけを音の候補にする（再出撃でまとめを解く）
-- - 同じ系統の音は HokokuKankaku 秒に1回まで。悪報を良報より先にし、良報を抑えている間でも新しい悪報は鳴らす（悪報を鳴らした
--   後の HokokuKankaku 秒は良報も鳴らさない）。秘計の発動の音（HikeiHatsudo）は今までどおり鳴らし、その後の HokokuKankaku 秒は
--   良報も悪報も重ねない
-- - 抑えた音は待たせず、後から鳴らさない（知らせの文は消さない）
-- - 鳴らせない間（戦闘の出撃メンバーでない間・イベントシーンの間）は鳴らさないが、そのときの撃破もまとめには数える

local Config = require("./Config")
local Gun = require("./Gun")
local Sounds = require("./Sounds")

-- 良報か悪報か
export type Kei = "Ryoho" | "Akuho"

-- 判断の結果。鳴らす・中立（音を足さない）・同じ出来事の続き・鳴らせない間・同じ系統か上の系統の間隔の中・秘計の発動の音の後
export type Kekka = "Narasu" | "Chuuritsu" | "Matome" | "Mienai" | "Kankaku" | "Hikei"

-- 音を決める報告1件
export type Hokoku = {
	-- 良報か悪報か。中立は nil
	kei: Kei?,
	-- 同じ出来事の続きをまとめる鍵（上忍の撃破から続く知らせ）。nil ならまとめない
	matome: string?,
	-- まとめを解く鍵（上忍の再出撃）。nil なら解かない
	tokeru: string?,
}

export type State = {
	-- 系統ごとに最後に鳴らした時刻
	naratta: { [Kei]: number },
	-- 最後に秘計の発動の音を鳴らした時刻
	hikei: number,
	-- 撃破から続く知らせを1件にまとめている上忍の鍵
	matome: { [string]: boolean },
}

local HokokuOto = {}

-- 系統ごとの音（Sounds.luau の登録表の名前）
HokokuOto.OTO = { Ryoho = "Seiatsu", Akuho = "Kanraku" } :: { [Kei]: string }

-- 系統の順（大きいほど先。先の系統を鳴らした後の間隔の中は、後の系統も鳴らさない）
local SAKI: { [Kei]: number } = { Ryoho = 1, Akuho = 2 }

-- 上忍の軍団の知らせの種類ごとの、その上忍の軍から見た良し悪し。プレイヤーの軍の上忍ならこのまま、相手の軍の上忍なら裏返す。
-- 表に無い種類は中立（音を足さない）。上忍の軍団の知らせの種類を足したら、ここに1行足す
HokokuOto.GUNDAN_KEI = {
	Taihi = "Akuho",
	Fuka = "Akuho",
	Tettai = "Akuho",
	Saishutsugeki = "Ryoho",
	-- 兵を失った生存将が補充のため戻り始めた（#181 の PM判断 2026-10-22 18:46。味方の戦線離脱は悪報、敵は良報）
	Kikan = "Akuho",
} :: { [string]: Kei }

-- 同じ上忍の撃破から続く知らせの種類（最初の1件だけを音の候補にする）と、まとめを解く種類
HokokuOto.GEKIHA_TSUZUKI = { Taihi = true, Fuka = true, Tettai = true } :: { [string]: boolean }
HokokuOto.MATOME_KAIJO = { Saishutsugeki = true } :: { [string]: boolean }

local URAGAESHI: { [Kei]: Kei } = { Ryoho = "Akuho", Akuho = "Ryoho" }

function HokokuOto.new(): State
	return { naratta = {}, hikei = -math.huge, matome = {} }
end

-- 上忍の軍団の知らせ（種類 kind、上忍の軍 gun）が、軍 playerGun のプレイヤーにとって良報か悪報か。中立は nil
function HokokuOto.keiOfGundan(kind: string, gun: string, playerGun: string): Kei?
	local kei = HokokuOto.GUNDAN_KEI[kind]
	if not kei or not Gun.isGun(gun) then
		return nil
	end
	return if gun == playerGun then kei else URAGAESHI[kei]
end

-- 上忍の軍団の知らせ（種類 kind、上忍の軍 gun と表示名 name）の報告。同じ上忍の撃破の続きは軍と表示名でまとめる
function HokokuOto.gundanOf(kind: string, gun: string, name: string, playerGun: string): Hokoku
	local kagi = `{gun}/{name}`
	return {
		kei = HokokuOto.keiOfGundan(kind, gun, playerGun),
		matome = if HokokuOto.GEKIHA_TSUZUKI[kind] then kagi else nil,
		tokeru = if HokokuOto.MATOME_KAIJO[kind] then kagi else nil,
	}
end

-- 拠点の軍が before から after に変わったときの、軍 playerGun のプレイヤーへの報告。自分の軍の制圧は良報、自分の軍の拠点の
-- 陥落は悪報。どちらでもなければ（軍が変わっていない・最初に軍が届いた・相手どうし）nil
function HokokuOto.kyotenOf(before: unknown, after: unknown, playerGun: Gun.Gun): Hokoku?
	local scene = Sounds.kyotenSceneFor(before, after, playerGun)
	if scene == "Seiatsu" then
		return { kei = "Ryoho" }
	elseif scene == "Kanraku" then
		return { kei = "Akuho" }
	end
	return nil
end

-- 時刻 now に秘計の発動の音（HikeiHatsudo）を鳴らした。その後の間隔の中は良報も悪報も重ねない
function HokokuOto.hikeiHatsudo(state: State, now: number)
	state.hikei = now
end

-- 系統 kei の音を時刻 now に鳴らすと、同じ系統か先の系統の音に kankaku 秒より近いか
local function kankakuNoNaka(state: State, kei: Kei, now: number, kankaku: number): boolean
	for other, at in state.naratta do
		if SAKI[other] >= SAKI[kei] and now - at < kankaku then
			return true
		end
	end
	return false
end

-- 時刻 now に届いた報告 hokoku に鳴らす音（Sounds.luau の登録表の名前。鳴らさなければ nil）と、判断の結果。kanou は今鳴らせるか
-- （戦闘の出撃メンバーで、イベントシーンの外）。鳴らすと決めたら、その系統の鳴らした時刻を覚える。kankaku は最短の間隔
-- （省くと Config.luau の Sound 節の HokokuKankaku）
function HokokuOto.handan(state: State, hokoku: Hokoku, now: number, kanou: boolean, kankaku: number?): (string?, Kekka)
	local interval = kankaku or Config.Sound.HokokuKankaku
	local tokeru = hokoku.tokeru
	if tokeru then
		state.matome[tokeru] = nil
	end
	local kei = hokoku.kei
	if not kei then
		return nil, "Chuuritsu"
	end
	local matome = hokoku.matome
	if matome then
		if state.matome[matome] then
			return nil, "Matome"
		end
		-- 鳴らせない間や間隔の中で鳴らさなくても、この撃破の音の機会は使ったことにする
		state.matome[matome] = true
	end
	if not kanou then
		return nil, "Mienai"
	end
	if now - state.hikei < interval then
		return nil, "Hikei"
	end
	if kankakuNoNaka(state, kei, now, interval) then
		return nil, "Kankaku"
	end
	state.naratta[kei] = now
	return HokokuOto.OTO[kei], "Narasu"
end

return HokokuOto
