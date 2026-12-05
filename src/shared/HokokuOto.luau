--!strict
-- 右上の戦況報告（秘計の知らせの並び。HikeiNoticeController）と拠点の制圧・陥落に添える、プレイヤーの側から見た良い報告
-- （良報）と悪い報告（悪報）の音の決まり（#138 の PM判断 2026-10-22。本人の、良い報告と悪い報告を耳で聞き分けたいという感想）。
-- Roblox の API は使わない。鳴らすのはクライアントの HokokuOtoKanri。最短の間隔は Config.luau の Sound 節の HokokuKankaku にある。
--
-- - 素材は足さず、良報は拠点の制圧の法螺貝（Sounds.luau の Seiatsu）、悪報は拠点の陥落の太鼓（Kanraku）を使い回す
-- - 良し悪しは、知らせの陣営と出来事の種類で決める（画面の文では決めない）。出来事の種類ごとの良し悪しは、下の表 KEI の
--   1 か所に置く（#355 の本人の依頼 2026-12-05「良いことが起きた時は歓声、悪いことが起きた時は悪い音と統一した挙動」）。
--   知らせを出す側（サーバーの各 Service・クライアントの札）は種類と軍を渡すだけで、ステージ ID・人物 ID では分けない。
--   新しい出来事は、表に 1 行足せば鳴る
-- - 上忍の軍団の知らせ（Remotes.NotifyGundan）は、その上忍の軍から見た良し悪し（KEI の Gundan。撃破から続く一時退避・
--   予備兵なしの一時退避（Fuka）・撤退と最終撃破は悪く、再出撃は良い）を、上忍がプレイヤーの軍でなければ裏返す。敵将の撃破
--   （一時退避）・予備兵なし・最終撃破と味方の再出撃は良報、味方将の撃破（一時退避）・予備兵なし・撤退と敵の再出撃は悪報
-- - 士気の知らせ（Remotes.NotifyShiki。ShikiNotice）も同じ形で、士気が上がった時（Josho）だけ、上げた軍から見て良い出来事と
--   して、プレイヤーの軍なら良報（歓声の場面 Ryoho）、相手の軍なら悪報の太鼓（KEI の Shiki。#355）。上がっていない時
--   （最高潮のまま Saikocho・低いまま Kawarazu）は表に無いので中立で、音を足さない。判断するのは知らせを受けた時（上忍の
--   軍団の知らせと同じ。#355 の PM判断 2026-12-05 20:20）。札は帯の順番を待ち、待ちの上限で捨てられることがあるが
--   （ObiJun.SUTERU_JUN の先頭）、音は札と別に、受けた時刻で今までの間隔の決まりのまま鳴らす
-- - 拠点は、自分の軍が制圧したら良報、自分の軍の拠点が陥落したら悪報（Sounds.kyotenSceneFor と同じ事実で、前と同じ音）
-- - 表に無い種類（知らない上忍の軍団の知らせ。秘計の知らせや撃破の札はここへ渡さない）は中立で、音を足さない
-- - 同じ上忍の撃破から続く一時退避・予備兵なし・撤退は同じ出来事として、最初の1件だけを音の候補にする（再出撃でまとめを解く）
-- - 同じ系統の音は HokokuKankaku 秒に1回まで。悪報を良報より先にし、良報を抑えている間でも新しい悪報は鳴らす（悪報を鳴らした
--   後の HokokuKankaku 秒は良報も鳴らさない）。秘計の発動の音（HikeiHatsudo）は今までどおり鳴らし、その後の HokokuKankaku 秒は
--   良報も悪報も重ねない
-- - 目標の指示の音（段が進んだ・目標の更新。Mokuhyo.OTO）は中立で、秘計の発動の音ではないので、間隔を取らない（mokuhyo。
--   #355。前は秘計の発動の音と同じに数えたので、「兵器が働く → 士気上昇 → 段が進む」が同時に起きると良報が消えた）。
--   目標の音の後でも、良報と悪報は今までの決まり（同じ系統は HokokuKankaku 秒に1回）で鳴る
-- - 抑えた音は待たせず、後から鳴らさない（知らせの文は消さない）
-- - 鳴らせない間（戦闘の出撃メンバーでない間・イベントシーンの間）は鳴らさないが、そのときの撃破もまとめには数える
-- - 敵の将の撃破は、いかなるときも鳴らす（本人の指示 2026-11-30「撃破時はいかなるときも歓声を鳴らすのを仕様として。共通
--   動作にしてね」。gekiha）。敵の将が倒された合図（GundanNotice.GEKIHA_AIZU。札が出なくても届く）と、「{名前}を撃破！」の
--   知らせ（上忍の軍団の知らせの Uchitori。#138 の PM判断 2026-10-23 20:10）のどちらにも、法螺貝でなく専用の短い金属音
--   （Config.luau の Uchitori 節の Oto。登録済みの Guard を仮に使う。歓声の素材があれば歓声）を鳴らす。同じ将の 2 回目
--   （出し直した追手・同じ名前の別の出会い）・同時の撃破・撃破から続く知らせのまとめ・良報と悪報と秘計の発動の音の間隔・
--   鳴らせない間（イベントシーンの間など）のどれでも消さない（前は上忍ごとに 1 回・専用の音どうしは HokokuKankaku 秒に
--   1 回・鳴らせない間は鳴らさない、だった）。撃破の音を鳴らした後の HokokuKankaku 秒は、ほかの良報の法螺貝を重ねない
--   （悪報は今までどおり鳴らす）。「{名前}を撃破！」の知らせは撃破の続きのまとめにも数え、この後に法螺貝を足さない
-- - 自分の軍の拠点の制圧も、いかなるときも鳴らす（#225 の PM判断 2026-11-30。本人 2026-11-30「おすすめですすめていいよ」。
--   seiatsu）。拠点の軍の変化でなく、サーバーの制圧の合図（GundanNotice.SEIATSU_AIZU）で鳴らし、秘計の発動の音・撃破の
--   音・ほかの良報と悪報の間隔・鳴らせない間（戦況を出していない間）で消さない。拠点の軍の変化（kyotenOf）から鳴らすのは
--   自分の軍の拠点の陥落（悪報）だけ（クライアントの HokokuOtoKanri.kyoten。陥落は今までどおり間隔と鳴らせない間を見る）
-- - 危機の札（「{名前}が危ない！ 救援を」）が出た時も、いかなるときも悪報の太鼓を鳴らす（#236 の PM判断 2026-12-02。kiki）。
--   札を出す所（クライアントの HikeiNoticeController の showKyotenKiki）から呼ぶので、札が待たされた時は札と同じ時に鳴る
-- - プレイヤーにとっての良報（敵将の最終撃破・自分の軍の拠点の制圧・上忍の軍団の知らせの良報）には、祝賀・良報の短い歓声の場面
--   （Kanki.luau。#138 の PM判断 2026-10-30）を添える。歓声の素材を登録したら、クライアントがこの場面で法螺貝と専用の音の
--   代わりに歓声を鳴らす（鳴らすか・間隔・まとめの判断はここのまま）。悪報には添えない

local Config = require("./Config")
local Gun = require("./Gun")
local Kanki = require("./Kanki")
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
	-- 敵将の撃破の知らせ（Uchitori）の鍵（上忍の軍と表示名）。あれば良報・悪報の音でなく、撃破の音をいかなるときも鳴らす
	-- （gekiha）。nil なら普通の報告
	uchitori: string?,
	-- 鳴らすと決めたときに、歓声の素材があれば代わりに鳴らす祝賀・良報の歓声の場面。プレイヤーにとっての良報だけ。nil なら歓声にしない
	kanki: Kanki.Bamen?,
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
-- 最終撃破の専用の音（Sounds.luau の登録表の名前。速さと音量は Config.luau の Uchitori 節の Oto）
HokokuOto.UCHITORI_OTO = Config.Uchitori.Oto.Sound

-- 系統の順（大きいほど先。先の系統を鳴らした後の間隔の中は、後の系統も鳴らさない）
local SAKI: { [Kei]: number } = { Ryoho = 1, Akuho = 2 }

-- 出来事の種類ごとの良し悪し（#355。分類はこの表 1 か所。docs/design.md の「良いことは歓声、悪いことは太鼓」の表と同じ）。
-- 表に無い種類は中立（音を足さない）。知らせの種類を足したら、ここに1行足す。
-- - Gundan（上忍の軍団の知らせ GundanNotice の kind）と Shiki（士気の知らせ ShikiNotice の kind）は、知らせの軍（上忍の軍・
--   士気を上げた軍）から見た良し悪し。プレイヤーの軍ならこのまま、相手の軍なら裏返す（keiOf）
-- - Kyoten（拠点の軍の変化。Sounds.kyotenSceneFor の場面）と Itsumo（いかなるときも鳴らす入口。敵将の撃破の合図 gekiha・
--   自分の軍の拠点の制圧の合図 seiatsu・危機の札と来襲の札 kiki）は、プレイヤーから見た良し悪し（軍で裏返さない）
HokokuOto.KEI = {
	Gundan = {
		Taihi = "Akuho",
		Fuka = "Akuho",
		Tettai = "Akuho",
		Saishutsugeki = "Ryoho",
		-- 兵を失った生存将が補充のため戻り始めた（#181 の PM判断 2026-10-22 18:46。味方の戦線離脱は悪報、敵は良報）
		Kikan = "Akuho",
		-- 再起できない最終の離脱（敵将の撃破。#138 の PM判断 2026-10-23 20:10）。プレイヤーにとっての良報だけ専用の音にする
		Uchitori = "Akuho",
		-- 倒せない強敵が現れた（#331。その軍には良く、相手には悪い。敵の強敵は悪報の太鼓）
		Kyoteki = "Ryoho",
		-- 窮地（#339）。味方の将が伏兵に囲まれた・囲まれた将が倒された（どちらも将の軍には悪報）
		Kyuchi = "Akuho",
		Utareta = "Akuho",
	},
	Shiki = {
		-- 軍全体の士気が上がった（攻城兵器が働いた・壊した、窮地の将を救えた・討った、奇襲を返り討ち、途中で着いた将の鼓舞）。
		-- 上げた軍には良い。上がっていない Saikocho・Kawarazu は載せない（中立）
		Josho = "Ryoho",
	},
	Kyoten = {
		Seiatsu = "Ryoho",
		Kanraku = "Akuho",
	},
	Itsumo = {
		Gekiha = "Ryoho",
		Seiatsu = "Ryoho",
		Kiki = "Akuho",
	},
} :: { [string]: { [string]: Kei } }

-- 同じ上忍の撃破から続く知らせの種類（最初の1件だけを音の候補にする）と、まとめを解く種類
-- 窮地で倒された知らせ（Utareta。#339）も同じ撃破から続く（すぐ後の撤退の札と音を重ねない）
HokokuOto.GEKIHA_TSUZUKI =
	{ Taihi = true, Fuka = true, Tettai = true, Uchitori = true, Utareta = true } :: { [string]: boolean }
HokokuOto.MATOME_KAIJO = { Saishutsugeki = true } :: { [string]: boolean }
-- 撃破の音をいかなるときも鳴らす、敵将の撃破の知らせの種類
HokokuOto.UCHITORI = { Uchitori = true } :: { [string]: boolean }

local URAGAESHI: { [Kei]: Kei } = { Ryoho = "Akuho", Akuho = "Ryoho" }

function HokokuOto.new(): State
	return { naratta = {}, hikei = -math.huge, matome = {} }
end

-- 系統 keito（KEI の Gundan か Shiki）の知らせ（種類 kind、知らせの軍 gun）が、軍 playerGun のプレイヤーにとって良報か悪報か。
-- 表に無い種類と、軍でない値は中立（nil）
function HokokuOto.keiOf(keito: string, kind: string, gun: string, playerGun: string): Kei?
	local hyo = HokokuOto.KEI[keito]
	local kei = if hyo then hyo[kind] else nil
	if not kei or not Gun.isGun(gun) then
		return nil
	end
	return if gun == playerGun then kei else URAGAESHI[kei]
end

-- 上忍の軍団の知らせ（種類 kind、上忍の軍 gun）が、軍 playerGun のプレイヤーにとって良報か悪報か。中立は nil
function HokokuOto.keiOfGundan(kind: string, gun: string, playerGun: string): Kei?
	return HokokuOto.keiOf("Gundan", kind, gun, playerGun)
end

-- 士気の知らせ（種類 kind。ShikiNotice の kind、士気を上げた軍 gun）の報告（#355）。上がった時（Josho）だけ、上げた軍が
-- プレイヤーの軍なら良報（歓声の場面 Ryoho）、相手の軍なら悪報。上がっていない時は中立（kei が nil）。まとめの鍵は持たない
-- （間隔と鳴らせない間は、ほかの良報・悪報と同じに handan が見る）
function HokokuOto.shikiOf(kind: string, gun: string, playerGun: string): Hokoku
	local kei = HokokuOto.keiOf("Shiki", kind, gun, playerGun)
	return { kei = kei, kanki = if kei == "Ryoho" then "Ryoho" else nil }
end

-- 上忍の軍団の知らせ（種類 kind、上忍の軍 gun と表示名 name）の報告。同じ上忍の撃破の続きは軍と表示名でまとめる。
-- 敵将の撃破（Uchitori）は、プレイヤーにとっての良報（敵将）なら撃破の音をいかなるときも鳴らす。良報には歓声の場面
-- （敵将の撃破は Uchitori、ほかは Ryoho）を添える
function HokokuOto.gundanOf(kind: string, gun: string, name: string, playerGun: string): Hokoku
	local kagi = `{gun}/{name}`
	local kei = HokokuOto.keiOfGundan(kind, gun, playerGun)
	local uchitori = if HokokuOto.UCHITORI[kind] and kei == "Ryoho" then kagi else nil
	local kanki: Kanki.Bamen? = nil
	if uchitori then
		kanki = "Uchitori"
	elseif kei == "Ryoho" then
		kanki = "Ryoho"
	end
	return {
		kei = kei,
		matome = if HokokuOto.GEKIHA_TSUZUKI[kind] then kagi else nil,
		tokeru = if HokokuOto.MATOME_KAIJO[kind] then kagi else nil,
		uchitori = uchitori,
		kanki = kanki,
	}
end

-- 拠点の軍が before から after に変わったときの、軍 playerGun のプレイヤーへの報告。自分の軍の制圧は良報（歓声の場面は
-- Seiatsu）、自分の軍の拠点の陥落は悪報。どちらでもなければ（軍が変わっていない・最初に軍が届いた・相手どうし）nil
function HokokuOto.kyotenOf(before: unknown, after: unknown, playerGun: Gun.Gun): Hokoku?
	local scene = Sounds.kyotenSceneFor(before, after, playerGun)
	local kei = if scene then HokokuOto.KEI.Kyoten[scene] else nil
	if not kei then
		return nil
	end
	return { kei = kei, kanki = if kei == "Ryoho" then "Seiatsu" else nil }
end

-- 時刻 now に秘計の発動の音（HikeiHatsudo）を鳴らした。その後の間隔の中は良報も悪報も重ねない
function HokokuOto.hikeiHatsudo(state: State, now: number)
	state.hikei = now
end

-- 時刻 now に目標の指示の音（Mokuhyo.OTO。段が進んだ・目標の更新）を鳴らした。目標の音は中立で、秘計の発動の音ではないので、
-- 間隔を取らない（#355。良報・悪報・秘計の発動の音のどの時刻も書き換えない）。この後の良報と悪報は、今までの決まりで鳴る
function HokokuOto.mokuhyo(_state: State, _now: number) end

-- 系統 kei の音を時刻 now に鳴らすと、同じ系統か先の系統の音に kankaku 秒より近いか
local function kankakuNoNaka(state: State, kei: Kei, now: number, kankaku: number): boolean
	for other, at in state.naratta do
		if SAKI[other] >= SAKI[kei] and now - at < kankaku then
			return true
		end
	end
	return false
end

-- 敵の将の撃破（敵の将が倒された合図と、「{名前}を撃破！」の知らせ）に時刻 now に鳴らす音（Sounds.luau の登録表の名前。
-- 歓声の素材があれば、クライアントが歓声の場面 Uchitori に替える）と、判断の結果。いかなるときも鳴らす（同じ将の 2 回目・
-- 同時の撃破・まとめ・間隔・鳴らせない間で消さない）。鳴らしたら良報の音を鳴らしたことにする（間隔の中の法螺貝を重ねない）
function HokokuOto.gekiha(state: State, now: number): (string, Kekka)
	state.naratta[HokokuOto.KEI.Itsumo.Gekiha] = now
	return HokokuOto.UCHITORI_OTO, "Narasu"
end

-- 自分の軍の拠点の制圧（制圧の合図。GundanNotice.SEIATSU_AIZU）に時刻 now に鳴らす音（Sounds.luau の登録表の名前。
-- 歓声の素材があれば、クライアントが歓声の場面 Seiatsu に替える）と、判断の結果。いかなるときも鳴らす（#225 の PM判断
-- 2026-11-30。秘計の発動の音・撃破の音・ほかの良報と悪報の間隔・鳴らせない間で消さない）。鳴らしたら良報の音を
-- 鳴らしたことにする（間隔の中のほかの良報の法螺貝を重ねない。悪報は今までどおり鳴る）
function HokokuOto.seiatsu(state: State, now: number): (string, Kekka)
	local kei = HokokuOto.KEI.Itsumo.Seiatsu
	state.naratta[kei] = now
	return HokokuOto.OTO[kei], "Narasu"
end

-- 危機の札（「{名前}が危ない！ 救援を」。守る人物の瀕死と、味方軍の拠点の危機の案内）が出た時に、時刻 now に鳴らす音
-- （Sounds.luau の登録表の名前。悪報の太鼓）と、判断の結果。札が出たら、いかなるときも鳴らす（#236 の PM判断 2026-12-02。
-- 本人 2026-12-02「あれが出るとき、悪いことがおこったときの音を鳴らして」。秘計の発動の音・撃破の音・ほかの良報と悪報の
-- 間隔で消さない。続けて出た札もそのたびに鳴らす）。鳴らしたら悪報の音を鳴らしたことにする（今までの決まりどおり、
-- 間隔の中のほかの悪報と良報の音を重ねない）
function HokokuOto.kiki(state: State, now: number): (string, Kekka)
	local kei = HokokuOto.KEI.Itsumo.Kiki
	state.naratta[kei] = now
	return HokokuOto.OTO[kei], "Narasu"
end

-- 時刻 now に届いた報告 hokoku に鳴らす音（Sounds.luau の登録表の名前。鳴らさなければ nil）と、判断の結果。kanou は今鳴らせるか
-- （戦闘の出撃メンバーで、イベントシーンの外）。鳴らすと決めたら、その系統の鳴らした時刻を覚える。kankaku は最短の間隔
-- （省くと Config.luau の Sound 節の HokokuKankaku）。敵将の撃破の知らせは、kanou と間隔を見ずに鳴らす（gekiha）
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
	if hokoku.uchitori then
		-- 撃破から続く知らせのまとめにも数えて、この後に法螺貝を足さない
		if matome then
			state.matome[matome] = true
		end
		return HokokuOto.gekiha(state, now)
	end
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
