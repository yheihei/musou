--!strict
-- 画面に出した情報（足元の帯の知らせの札・上の目標の行・戦況の拠点の色）に添える、プレイヤーの側から見た良い報告（良報）と
-- 悪い報告（悪報）などの音の決まり（#138 の PM判断 2026-10-22。本人の、良い報告と悪い報告を耳で聞き分けたいという感想）。
-- Roblox の API は使わない。鳴らすのはクライアントの HokokuOtoKanri.hyoji。最短の間隔は Config.luau の Sound 節の HokokuKankaku。
--
-- - 音は、その情報が画面に出た時に鳴らす（#381。本人 2026-12-06「情報表示時に音がなるように共通のインターフェース」）。合図や
--   Remote を受けた時には鳴らさない。知らせを出す側は、出した情報の音の札（Oto。種類と軍だけ）を作り、出した時に
--   HokokuOtoKanri.hyoji へ渡す。足元の帯の札は、札に音を持たせ、札が初めて画面に見えたコマで鳴る（HikeiNoticeController の
--   showPanel の oto。出している札にまとめて文が増えた時も鳴る）。出さなかった札（帯の待ちで捨てた・ゆずった・押し出された・
--   戦闘の外）は鳴らさない。何を鳴らすかはここの hyojiOf が決める
-- - 良し悪しは、知らせの陣営と出来事の種類で決める（画面の文では決めない）。出来事の種類ごとの良し悪しは、下の表 KEI の
--   1 か所に置く（#355 の本人の依頼 2026-12-05「良いことが起きた時は歓声、悪いことが起きた時は悪い音と統一した挙動」）。
--   ステージ ID・人物 ID では分けない。新しい出来事は、表に 1 行足せば鳴る
-- - 素材は足さず、良報は拠点の制圧の法螺貝（Sounds.luau の Seiatsu）、悪報は拠点の陥落の太鼓（Kanraku）を使い回す。プレイヤーに
--   とっての良報には祝賀・良報の短い歓声の場面（Kanki.luau。#138 の PM判断 2026-10-30）を添え、歓声の素材があればクライアントが
--   法螺貝と専用の音の代わりに歓声を鳴らす（鳴らすか・間隔の判断はここのまま）。悪報には添えない
-- - 上忍の軍団の知らせ（Remotes.NotifyGundan）は、その上忍の軍から見た良し悪し（KEI の Gundan）を、上忍がプレイヤーの軍で
--   なければ裏返す。士気の知らせ（Remotes.NotifyShiki）も同じ形で、上がった時（Josho）だけ鳴らす（#355）
-- - 敵将の撃破を伝える札（「{名前}を撃破！」・敵将の「一時退避」「予備兵なし」。GEKIHA_FUDA）は、撃破の歓声（場面 Uchitori。
--   素材が無い間は専用の短い金属音 Config.luau の Uchitori 節の Oto）を、鳴らしている歓声を止めて頭から、いかなるときも鳴らす
--   （本人の指示 2026-11-30「撃破時はいかなるときも歓声を鳴らすのを仕様として」。gekiha）。札の出ない撃破（首領・帳簿を使わない
--   ステージ・札を黙らせる人物の一時退避）は、サーバーが撃破の合図に「札を送らなかった」を添え、クライアントが倒した時に同じ
--   歓声を鳴らす（Oto の Gekiha）。札を送った撃破は、合図では鳴らさず札が出た時に鳴らす
-- - 自分の軍の拠点の制圧の札「拠点制圧」と、危機の札（「{名前}が危ない！ 救援を」「{拠点}から増援が来襲！」）も、札が出た時に
--   いかなるときも鳴らす（#225 の PM判断 2026-11-30・#236 の PM判断 2026-12-02。seiatsu・kiki）
-- - 1 枚の札に 1 つの音（#381）。前は同じ上忍の撃破から続く知らせを 1 件にまとめて後の札を鳴らさなかったが、札は帯に 1 枚ずつ
--   出るので、出た札はどれも鳴らす
-- - 同じ系統の音は HokokuKankaku 秒に1回まで。悪報を良報より先にし、良報を抑えている間でも新しい悪報は鳴らす（悪報を鳴らした
--   後の HokokuKankaku 秒は良報も鳴らさない）。秘計の発動の音（HikeiHatsudo）の後の HokokuKankaku 秒は良報も悪報も重ねない。
--   帯の札は 1 枚ずつ出るのでふだんは掛からず、帯を使わない狭い画面で札が同時に出た時の重なりを防ぐ。抑えた音は後から鳴らさない
-- - 鳴らせない間（戦闘の出撃メンバーでない間・イベントシーンの間）は鳴らさない（いかなるときもの行は除く）
-- - 目標の指示の音（Mokuhyo.OTO）は中立で、上の目標の行の文が替わった時に鳴らす（#314。MokuhyoKanri.todoita）。間隔を取らない
--   （#355。この後の良報と悪報を消さない）
-- - 自分の軍の拠点の陥落は札が無く、戦況とミニマップの拠点の色が替わった時に鳴らす（BattleStatusController）
-- - 奥義がたまった合図（Ougi。#634 #638）は中立で、左下の丸かタッチのボタンに合図を出した時に鳴らす（OugiAizu）。満タンに
--   なった時だけ長い響きに替える。間隔を取らない（この後の良報と悪報を消さない）

local Config = require("./Config")
local Gun = require("./Gun")
local Kanki = require("./Kanki")
local Mokuhyo = require("./Mokuhyo")
local Sounds = require("./Sounds")

-- 良報か悪報か
export type Kei = "Ryoho" | "Akuho"

-- 判断の結果。鳴らす・中立（音を足さない）・鳴らせない間・同じ系統か上の系統の間隔の中・秘計の発動の音の後
export type Kekka = "Narasu" | "Chuuritsu" | "Mienai" | "Kankaku" | "Hikei"

-- 音を決める報告1件
export type Hokoku = {
	-- 良報か悪報か。中立は nil
	kei: Kei?,
	-- 敵将の撃破を伝える札（GEKIHA_FUDA）の鍵（上忍の軍と表示名）。あれば良報・悪報の音でなく、撃破の音をいかなるときも
	-- 鳴らす（gekiha）。nil なら普通の報告
	uchitori: string?,
	-- 鳴らすと決めたときに、歓声の素材があれば代わりに鳴らす祝賀・良報の歓声の場面。プレイヤーにとっての良報だけ。nil なら歓声にしない
	kanki: Kanki.Bamen?,
}

export type State = {
	-- 系統ごとに最後に鳴らした時刻
	naratta: { [Kei]: number },
	-- 最後に秘計の発動の音を鳴らした時刻
	hikei: number,
}

-- 画面に出した情報の音の種類（#381）。足元の帯の札（Gundan 上忍の軍団の知らせ・Shiki 士気の知らせ・Kiki 危機と来襲・
-- Seiatsu 拠点制圧・Hikei 秘計の発動）、札の出ない敵将の撃破（Gekiha）、上の目標の行（Mokuhyo）、戦況の拠点の色（Kanraku
-- 自分の軍の拠点の陥落）、策の成否の札（Saku。#472）、奥義がたまった合図（Ougi。#634）、勝ちの帯（Shouri。#638）
export type OtoShurui =
	"Gundan"
	| "Shiki"
	| "Kiki"
	| "Seiatsu"
	| "Hikei"
	| "Gekiha"
	| "Mokuhyo"
	| "Kanraku"
	| "Saku"
	| "Ougi"
	| "Shouri"

-- 画面に出した情報 1 件の音の札（#381）。知らせを出す側が作り、出した時に HokokuOtoKanri.hyoji へ渡す。kind・gun・name は
-- Gundan（上忍の軍団の知らせの種類・上忍の軍・表示名）と Shiki（士気の知らせの種類・士気を上げた軍）が使い、Saku（策の成否の
-- 札）は kind に済み方（Seiko・Shippai）、Ougi は kind に 1 本たまった（Tama）か満タン（Mantan）かを入れる
export type Oto = {
	shurui: OtoShurui,
	kind: string?,
	gun: string?,
	name: string?,
}

-- 音の札 1 件をどう鳴らすか（hyojiOf の返り値）
export type Kettei = {
	-- 鳴らす音（Sounds.luau の登録表の名前）。nil は鳴らさない
	oto: string?,
	kekka: Kekka,
	-- 歓声の素材があれば代わりに鳴らす場面。nil なら歓声にしない
	kanki: Kanki.Bamen?,
	-- 鳴らしている歓声を止めて、場面の区間で頭から鳴らし直すか（撃破と制圧。KankiKanri.narasu の naosu）
	naosu: boolean,
	-- 歓声に替えられない時に、登録表の音でなく専用の短い金属音（Config.luau の Uchitori 節の Oto）で鳴らすか
	uchitori: boolean,
	-- 後から止められる鳴らし方にするか（目標の音。SoundPlayer.playUi の tomerareru）
	tomerareru: boolean,
	-- 確認用の記録に書く出所（「Gundan.Taihi」など。ASCII）と系統（Ryoho・Akuho・-）
	dedokoro: string,
	kei: string,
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
-- - Kyoten（拠点の軍の変化。Sounds.kyotenSceneFor の場面）と Itsumo（いかなるときも鳴らす入口。札の出ない敵将の撃破 gekiha・
--   拠点制圧の札 seiatsu・危機の札と来襲の札 kiki）は、プレイヤーから見た良し悪し（軍で裏返さない）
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
	-- 策の成否の札（#472。SakuFuda。プレイヤーの軍の策なので軍で裏返さない）。成功は良報、失敗（時間切れも）は悪報
	Saku = {
		Seiko = "Ryoho",
		Shippai = "Akuho",
	},
} :: { [string]: { [string]: Kei } }

-- 敵将の撃破を伝える札の種類（#381）。プレイヤーにとっての良報（相手の軍の上忍）なら、撃破の歓声をいかなるときも鳴らす。
-- 「{名前}を撃破！」と、予備兵があって再起する敵将の「一時退避」・予備兵の無い「予備兵なし」（倒した時に出る札）
HokokuOto.GEKIHA_FUDA = { Uchitori = true, Taihi = true, Fuka = true } :: { [string]: boolean }
-- 秘計の発動の音（Sounds.luau の登録表の名前）
HokokuOto.HIKEI_OTO = "HikeiHatsudo"
-- 奥義がたまった合図の音（Sounds.luau の登録表の名前）
HokokuOto.OUGI_OTO = { Tama = "OugiTama", Mantan = "OugiMantan" } :: { [string]: string }

local URAGAESHI: { [Kei]: Kei } = { Ryoho = "Akuho", Akuho = "Ryoho" }

function HokokuOto.new(): State
	return { naratta = {}, hikei = -math.huge }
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
-- プレイヤーの軍なら良報（歓声の場面 Ryoho）、相手の軍なら悪報。上がっていない時は中立（kei が nil）。間隔と鳴らせない間は、
-- ほかの良報・悪報と同じに handan が見る
function HokokuOto.shikiOf(kind: string, gun: string, playerGun: string): Hokoku
	local kei = HokokuOto.keiOf("Shiki", kind, gun, playerGun)
	return { kei = kei, kanki = if kei == "Ryoho" then "Ryoho" else nil }
end

-- 上忍の軍団の知らせ（種類 kind、上忍の軍 gun）が、軍 playerGun のプレイヤーにとって敵将の撃破を伝える札（GEKIHA_FUDA の
-- 種類で、プレイヤーにとっての良報）か。足元の帯は、この札を捨てない（ObiJun.gundanShuruiOf の gekiha。#382）
function HokokuOto.gekihaFudaKa(kind: string, gun: string, playerGun: string): boolean
	return HokokuOto.GEKIHA_FUDA[kind] == true and HokokuOto.keiOfGundan(kind, gun, playerGun) == "Ryoho"
end

-- 上忍の軍団の知らせ（種類 kind、上忍の軍 gun と表示名 name）の報告。敵将の撃破を伝える札（gekihaFudaKa）は、撃破の音を
-- いかなるときも鳴らす。良報には歓声の場面（敵将の撃破は Uchitori、ほかは Ryoho）を添える
function HokokuOto.gundanOf(kind: string, gun: string, name: string, playerGun: string): Hokoku
	local kei = HokokuOto.keiOfGundan(kind, gun, playerGun)
	local uchitori = if HokokuOto.gekihaFudaKa(kind, gun, playerGun) then `{gun}/{name}` else nil
	local kanki: Kanki.Bamen? = nil
	if uchitori then
		kanki = "Uchitori"
	elseif kei == "Ryoho" then
		kanki = "Ryoho"
	end
	return { kei = kei, uchitori = uchitori, kanki = kanki }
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

-- 敵の将の撃破（敵将の撃破を伝える札と、札の出ない撃破）に時刻 now に鳴らす音（Sounds.luau の登録表の名前。歓声の素材が
-- あれば、クライアントが歓声の場面 Uchitori に替える）と、判断の結果。いかなるときも鳴らす（同じ将の 2 回目・同時の撃破・
-- 間隔・鳴らせない間で消さない）。鳴らしたら良報の音を鳴らしたことにする（間隔の中の法螺貝を重ねない）
function HokokuOto.gekiha(state: State, now: number): (string, Kekka)
	state.naratta[HokokuOto.KEI.Itsumo.Gekiha] = now
	return HokokuOto.UCHITORI_OTO, "Narasu"
end

-- 自分の軍の拠点の制圧の札「拠点制圧」（制圧の合図 GundanNotice.SEIATSU_AIZU で出す）が出た時に、時刻 now に鳴らす音（Sounds.luau の登録表の名前。
-- 歓声の素材があれば、クライアントが歓声の場面 Seiatsu に替える）と、判断の結果。いかなるときも鳴らす（#225 の PM判断
-- 2026-11-30。秘計の発動の音・撃破の音・ほかの良報と悪報の間隔・鳴らせない間で消さない）。鳴らしたら良報の音を
-- 鳴らしたことにする（間隔の中のほかの良報の法螺貝を重ねない。悪報は今までどおり鳴る）
function HokokuOto.seiatsu(state: State, now: number): (string, Kekka)
	local kei = HokokuOto.KEI.Itsumo.Seiatsu
	state.naratta[kei] = now
	return HokokuOto.OTO[kei], "Narasu"
end

-- 危機の札（「{名前}が危ない！ 救援を」。守る人物の瀕死・兵器・味方軍の拠点の危機の案内と、増援の来襲）が出た時に、時刻 now に鳴らす音
-- （Sounds.luau の登録表の名前。悪報の太鼓）と、判断の結果。札が出たら、いかなるときも鳴らす（#236 の PM判断 2026-12-02。
-- 本人 2026-12-02「あれが出るとき、悪いことがおこったときの音を鳴らして」。秘計の発動の音・撃破の音・ほかの良報と悪報の
-- 間隔で消さない。続けて出た札もそのたびに鳴らす）。鳴らしたら悪報の音を鳴らしたことにする（今までの決まりどおり、
-- 間隔の中のほかの悪報と良報の音を重ねない）
function HokokuOto.kiki(state: State, now: number): (string, Kekka)
	local kei = HokokuOto.KEI.Itsumo.Kiki
	state.naratta[kei] = now
	return HokokuOto.OTO[kei], "Narasu"
end

-- 時刻 now に出した報告 hokoku に鳴らす音（Sounds.luau の登録表の名前。鳴らさなければ nil）と、判断の結果。kanou は今鳴らせるか
-- （戦闘の出撃メンバーで、イベントシーンの外）。鳴らすと決めたら、その系統の鳴らした時刻を覚える。kankaku は最短の間隔
-- （省くと Config.luau の Sound 節の HokokuKankaku）。敵将の撃破を伝える札は、kanou と間隔を見ずに鳴らす（gekiha）
function HokokuOto.handan(state: State, hokoku: Hokoku, now: number, kanou: boolean, kankaku: number?): (string?, Kekka)
	local interval = kankaku or Config.Sound.HokokuKankaku
	local kei = hokoku.kei
	if not kei then
		return nil, "Chuuritsu"
	end
	if hokoku.uchitori then
		return HokokuOto.gekiha(state, now)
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

-- 上忍の軍団の知らせ（種類 kind、上忍の軍 gun、表示名 name）の札の音（#381）
function HokokuOto.otoGundan(kind: string, gun: string, name: string): Oto
	return { shurui = "Gundan", kind = kind, gun = gun, name = name }
end

-- 士気の知らせ（種類 kind、士気を上げた軍 gun）の札の音（#381）
function HokokuOto.otoShiki(kind: string, gun: string): Oto
	return { shurui = "Shiki", kind = kind, gun = gun }
end

-- 策の成否の札（#472）の音。kekka は済み方（Seiko・Shippai）
function HokokuOto.otoSaku(kekka: string): Oto
	return { shurui = "Saku", kind = kekka }
end

-- 奥義がたまった合図の音（#634）。mantan は満タンになった時
function HokokuOto.otoOugi(mantan: boolean): Oto
	return { shurui = "Ougi", kind = if mantan then "Mantan" else "Tama" }
end

-- 種類だけで決まる音の札（Kiki・Seiatsu・Hikei・Gekiha・Mokuhyo・Kanraku・Shouri。#381）
function HokokuOto.otoOf(shurui: OtoShurui): Oto
	return { shurui = shurui }
end

-- 拠点の軍が before から after に変わった時に、戦況の拠点の色に添える音の札。自分の軍（playerGun）の拠点の陥落だけ
-- Kanraku を返し、ほか（自分の軍の制圧は制圧の札が鳴らす。軍が変わっていない・最初に軍が届いた・相手どうし）は nil
function HokokuOto.otoKyoten(before: unknown, after: unknown, playerGun: Gun.Gun): Oto?
	local hokoku = HokokuOto.kyotenOf(before, after, playerGun)
	if hokoku and hokoku.kei == "Akuho" then
		return HokokuOto.otoOf("Kanraku")
	end
	return nil
end

-- 時刻 now に画面に出した情報の音の札 oto を、軍 playerGun のプレイヤーにどう鳴らすか（#381。本人 2026-12-06「情報表示時に
-- 音がなるように」）。kanou は今鳴らせるか（戦闘の出撃メンバーで、イベントシーンの外）。鳴らすと決めたら state の時刻を進める。
-- 呼ぶのは情報を出した時だけ（合図や Remote を受けた時に呼ばない）
function HokokuOto.hyojiOf(state: State, oto: Oto, now: number, kanou: boolean, playerGun: string): Kettei
	local shurui = oto.shurui
	local kettei: Kettei = {
		oto = nil,
		kekka = "Chuuritsu",
		kanki = nil,
		naosu = false,
		uchitori = false,
		tomerareru = false,
		dedokoro = shurui,
		kei = "-",
	}
	if shurui == "Gundan" or shurui == "Shiki" then
		local kind = oto.kind or "-"
		local gun = oto.gun or "-"
		local hokoku = if shurui == "Gundan"
			then HokokuOto.gundanOf(kind, gun, oto.name or "-", playerGun)
			else HokokuOto.shikiOf(kind, gun, playerGun)
		kettei.dedokoro = `{shurui}.{kind}`
		kettei.kei = hokoku.kei or "-"
		kettei.oto, kettei.kekka = HokokuOto.handan(state, hokoku, now, kanou)
		if kettei.oto then
			kettei.kanki = hokoku.kanki
			kettei.uchitori = hokoku.uchitori ~= nil
			kettei.naosu = hokoku.uchitori ~= nil
		end
	elseif shurui == "Gekiha" then
		kettei.oto, kettei.kekka = HokokuOto.gekiha(state, now)
		kettei.kei = HokokuOto.KEI.Itsumo.Gekiha
		kettei.kanki = "Uchitori"
		kettei.naosu = true
		kettei.uchitori = true
	elseif shurui == "Seiatsu" then
		kettei.oto, kettei.kekka = HokokuOto.seiatsu(state, now)
		kettei.kei = HokokuOto.KEI.Itsumo.Seiatsu
		kettei.kanki = "Seiatsu"
		kettei.naosu = true
	elseif shurui == "Kiki" then
		kettei.oto, kettei.kekka = HokokuOto.kiki(state, now)
		kettei.kei = HokokuOto.KEI.Itsumo.Kiki
	elseif shurui == "Saku" then
		-- 策の成否の札（#472）。ほかの良報・悪報と同じ間隔で見る（失敗の時に同時に出る「敵の士気が上昇！」の太鼓と重ねない）
		local kind = oto.kind or "-"
		local kei = HokokuOto.KEI.Saku[kind]
		kettei.dedokoro = `Saku.{kind}`
		kettei.kei = kei or "-"
		kettei.oto, kettei.kekka = HokokuOto.handan(state, { kei = kei }, now, kanou)
		if kettei.oto and kei == "Ryoho" then
			kettei.kanki = "Ryoho"
		end
	elseif shurui == "Kanraku" then
		local kei = HokokuOto.KEI.Kyoten.Kanraku
		kettei.kei = kei
		kettei.oto, kettei.kekka = HokokuOto.handan(state, { kei = kei }, now, kanou)
	elseif shurui == "Hikei" then
		HokokuOto.hikeiHatsudo(state, now)
		kettei.oto, kettei.kekka = HokokuOto.HIKEI_OTO, "Narasu"
	elseif shurui == "Shouri" then
		-- 勝ちの帯（#638）。決着のジングルに一番長い歓声を重ねる。戦闘の外なので、間隔も鳴らせない間も見ない
		kettei.oto, kettei.kekka = HokokuOto.OTO.Ryoho, "Narasu"
		kettei.kei = "Ryoho"
		kettei.kanki = "Shouri"
		kettei.naosu = true
	elseif shurui == "Ougi" then
		local kind = oto.kind or "-"
		kettei.dedokoro = `Ougi.{kind}`
		kettei.oto = HokokuOto.OUGI_OTO[kind]
		kettei.kekka = if kettei.oto then "Narasu" else "Chuuritsu"
	elseif shurui == "Mokuhyo" then
		HokokuOto.mokuhyo(state, now)
		kettei.oto, kettei.kekka = Mokuhyo.OTO, "Narasu"
		kettei.tomerareru = true
	end
	return kettei
end

return HokokuOto
