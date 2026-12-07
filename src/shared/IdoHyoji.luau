--!strict
-- 出撃と帰還でサーバーを移る間の、読み込み表示の決まり（#187 の PM判断 2026-11-12 08:50）。
-- サーバー（IdoService）は、送っている組のメンバーごとに、試行の番号と段階を Player の Attribute に置く。
-- クライアント（IdoClient）は、押したときの表示と、その Attribute と、着いたときの切符から、覆いを出すか・何と書くか・
-- いつ外すかをここで決める。Roblox の API は使わない。数値は Config の Ido 節。
--
-- - 試行はサーバーの番号（ban）で対応付ける。番号の小さい知らせ、終わった番号の知らせ、段階が戻る知らせは捨てる
-- - 押した直後（Oshita）は、サーバーの返事がまだ無い手元だけの段階。拒否で消えるのはこの段階だけで、サーバーが番号を
--   知らせた後の表示は、同じ番号の失敗の知らせか期限でしか消えない
-- - 期限は覆いと操作の止めを外すだけで、送り直さない
-- - 終わり方（Kekka）に理由と今いる場所を持つ。フェーズが変わったことは成功として扱わない

local Config = require("./Config")
local Moji = require("./Moji")

-- 読み込み表示の版。表示の決まりか計測の形を変えたら上げる（送った側と着いた側の版を計測に添える）
local HAN = 5

export type Shurui = "Shutsugeki" | "Kikan"

-- 覆いを出している間の段階
export type Dan =
	"Oshita" -- 押した。サーバーの返事を待っている（手元だけ）
	| "Hozon" -- 送る前の、記録の書き込みを待っている
	| "Yomikomi" -- 送る前の、記録の読み込みを待っている（本人だけの帰還。#190）
	| "Setsuzoku" -- 送り先のサーバーへつないでいる（Roblox の移動画面の手前まで）
	| "Junbi" -- 着いた。戦場かロビーの準備を待っている

-- サーバーが知らせる段階
export type TsuchiDan = "Hozon" | "Yomikomi" | "Setsuzoku" | "Shippai"

-- 終わった理由
export type Riyu =
	"HozonShippai" -- 保存に失敗した変更が残っていて、送らなかった（サーバー）
	| "HozonJikangire" -- 書き終わらず、送らなかった（サーバー）
	| "YomikomiShippai" -- 読み込めなかった記録があって、送らなかった（サーバー。本人だけの帰還。#190）
	| "YomikomiJikangire" -- 記録の読み込みが終わらず、送らなかった（サーバー。本人だけの帰還。#190）
	| "Teleport" -- 移動の呼び出しが失敗した（サーバー）
	| "InitFailed" -- 移動の初期化に失敗し、やり直しを使い切った（サーバー）
	| "IdoKigen" -- 送ってから期限が過ぎても残っていた（サーバー）
	| "Kyohi" -- 押した直後に断られた（手元。理由は出撃前の画面が出す）
	| "Kirikae" -- 押した直後に、同じサーバーの中でフェーズが変わった（手元。移動しない出撃と帰還）
	| "OutoNashi" -- 押してから期限が過ぎても返事が無かった（手元）
	| "HyojiKigen" -- サーバーの失敗の知らせが届かないまま、表示の期限が過ぎた（手元）
	| "Akirameta" -- 着いたサーバーが、切符からの出撃をあきらめた
	| "Chushi" -- 着いたサーバーが、期待メンバーがそろわなかったので出撃を中止した（#190）
	| "JunbiKigen" -- 着いた後の準備が期限までに済まなかった（手元）
	| "Dekita" -- 着いた後の準備が済んだ
	| "Yameta" -- 着いたときには、もう戦いが始まっていた

-- 終わったときに今いる場所
export type Basho =
	"Lobby" -- ロビーに残った（もう一度出撃できる）
	| "Koko" -- このサーバーの中で出撃する
	| "ImaLobby" -- 公開ロビーへは帰れず、今のサーバーのロビーにいる
	| "Ima" -- 動いていない（今の画面のまま）
	| "Sakino" -- 着いた先（準備が済んだ）

-- サーバーが Attribute に置く知らせ
export type Tsuchi = {
	-- 試行の番号（サーバーごとに 1 から増える）
	ban: number,
	shurui: Shurui,
	dan: TsuchiDan,
	-- 失敗の理由（dan が Shippai のときだけ）
	riyu: Riyu?,
	-- 失敗の後にいる場所（dan が Shippai のときだけ）
	basho: Basho?,
	-- 移動の初期化をやり直した回数
	kaisu: number,
	-- 記録の書き込みを待った秒（待ちが終わってから。まだなら nil）
	hozon: number?,
}

-- 終わった試行
export type Kekka = {
	shurui: Shurui,
	riyu: Riyu,
	basho: Basho,
	-- サーバーの番号。手元だけで終わったら 0
	ban: number,
}

-- クライアントの状態。変えずに、新しい表を返す
export type State = {
	-- 覆いを出している試行。出していなければ dan は nil
	shurui: Shurui?,
	dan: Dan?,
	-- 今の段階が始まった時刻（秒）
	hajime: number,
	-- 覆いを出した時刻（秒）
	saisho: number,
	-- サーバーが知らせた番号のうち、扱った最大（まだ無ければ 0）
	ban: number,
	-- 終わりを扱った番号の最大
	owatta: number,
	kaisu: number,
	-- 記録の書き込みを待った秒（サーバーの値。終わった後も、次に押すまで残す）
	hozon: number?,
	-- 最後に終わった試行（画面に出す文の元）。覆いを出し直しても、次に終わるまで残る
	kekka: Kekka?,
	-- 終わった回数（同じ終わり方が続いても、画面が出し直せるように）
	owari: number,
}

local IdoHyoji = {}

IdoHyoji.HAN = HAN
-- サーバーが知らせを置く Player の Attribute（文字列。IdoHyoji.kaku の形）
IdoHyoji.ATTRIBUTE = "IdoJotai"
-- サーバーが、経路の旗（窓口の上書きを含む）を置く workspace の Attribute（boolean）
IdoHyoji.YUKOU_ATTRIBUTE = "YoyakuIdo"
-- 戦闘のサーバーのロビーに残った人の、出撃前の画面のボタンの文
function IdoHyoji.modoruText(): string
	return Moji.get("Selection.Kikan.Modoru")
end
-- 「公開ロビーへ戻る」のすぐ下の 1 行。リーダー以外には押せない理由、2 人以上で移るリーダーには一緒に移る人
-- （文は文字の表の Selection.Kikan.LeaderDake・Selection.Kikan.Zenin。modoruSetsumei が今の言語で引く）
-- 着いたサーバーが出撃を中止した後の「公開ロビーへ戻る」のすぐ下の 1 行（人数によらず出す。ほかの人は移らない。#190）
-- （文は文字の表の Selection.Kikan.Jibun。modoruJibunSetsumei が今の言語で引く）
-- クライアントが、サーバーをまたいで計測を持ち越す TeleportService の設定の名前
IdoHyoji.KEISOKU_SETTING = "IdoKeisoku"

local SHURUI: { [string]: boolean } = { Shutsugeki = true, Kikan = true }
local TSUCHI_DAN: { [string]: boolean } = { Hozon = true, Yomikomi = true, Setsuzoku = true, Shippai = true }
local SERVER_RIYU: { [string]: boolean } = {
	HozonShippai = true,
	HozonJikangire = true,
	YomikomiShippai = true,
	YomikomiJikangire = true,
	Teleport = true,
	InitFailed = true,
	IdoKigen = true,
}
local SERVER_BASHO: { [string]: boolean } = { Lobby = true, Koko = true, ImaLobby = true }
-- 段階の順。同じ番号で、前の段階へ戻る知らせは捨てる。読み込みの待ちと保存の待ちは同じ順（同じ試行の中で入れ替わる）
local JUN: { [string]: number } = { Oshita = 0, Hozon = 1, Yomikomi = 1, Setsuzoku = 2 }

-- 知らせを Attribute の文字列にする
function IdoHyoji.kaku(tsuchi: Tsuchi): string
	return table.concat({
		tostring(tsuchi.ban),
		tsuchi.shurui,
		tsuchi.dan,
		tsuchi.riyu or "",
		tsuchi.basho or "",
		tostring(tsuchi.kaisu),
		if tsuchi.hozon then string.format("%.1f", tsuchi.hozon) else "",
	}, "|")
end

local function seisu(text: string): number?
	if not string.match(text, "^%d+$") or #text > 9 then
		return nil
	end
	return tonumber(text)
end

-- Attribute の値から知らせを読む。形が正しくなければ nil（知らせなしとして扱う）
function IdoHyoji.yomu(value: unknown): Tsuchi?
	if type(value) ~= "string" or #value > 80 then
		return nil
	end
	local parts = string.split(value, "|")
	if #parts ~= 7 then
		return nil
	end
	local ban, kaisu = seisu(parts[1]), seisu(parts[6])
	if not ban or ban < 1 or not kaisu then
		return nil
	end
	if not SHURUI[parts[2]] or not TSUCHI_DAN[parts[3]] then
		return nil
	end
	local riyu: Riyu? = nil
	local basho: Basho? = nil
	if parts[3] == "Shippai" then
		if not SERVER_RIYU[parts[4]] or not SERVER_BASHO[parts[5]] then
			return nil
		end
		riyu = parts[4] :: Riyu
		basho = parts[5] :: Basho
	elseif parts[4] ~= "" or parts[5] ~= "" then
		return nil
	end
	local hozon: number? = nil
	if parts[7] ~= "" then
		hozon = tonumber(parts[7])
		if not hozon or hozon ~= hozon or hozon < 0 then
			return nil
		end
	end
	return {
		ban = ban,
		shurui = parts[2] :: Shurui,
		dan = parts[3] :: TsuchiDan,
		riyu = riyu,
		basho = basho,
		kaisu = kaisu,
		hozon = hozon,
	}
end

function IdoHyoji.new(): State
	return {
		shurui = nil,
		dan = nil,
		hajime = 0,
		saisho = 0,
		ban = 0,
		owatta = 0,
		kaisu = 0,
		hozon = nil,
		kekka = nil,
		owari = 0,
	}
end

-- 覆いを外して、終わり方を残す
local function owaru(state: State, shurui: Shurui, riyu: Riyu, basho: Basho, ban: number): State
	local next = table.clone(state)
	next.shurui = nil
	next.dan = nil
	next.kaisu = 0
	next.owatta = math.max(state.owatta, ban)
	next.kekka = { shurui = shurui, riyu = riyu, basho = basho, ban = ban }
	next.owari = state.owari + 1
	return next
end

-- 覆いを出しているか（操作を止めるか）。二重の出撃と帰還はこれで抑える
function IdoHyoji.busy(state: State): boolean
	return state.dan ~= nil
end

-- 出撃前の画面を隠すか。押した直後（Oshita）は拒否の文を出撃前の画面に出すので隠さない
function IdoHyoji.kakusu(state: State): boolean
	return state.dan ~= nil and state.dan ~= "Oshita"
end

-- 押したら、移動になるか（押した直後から覆いを出すか）。sento は戦闘のサーバーか、yukou は経路の旗（サーバーが置いた値）、
-- kumi は募集の組にいるか、ninzu は出撃する人数。帰還は戦闘のサーバーからだけ、出撃は戦闘のサーバーの外からだけ移動する。
-- 外れても、サーバーの知らせが届けば覆いは出る
function IdoHyoji.idoSuru(shurui: Shurui, sento: boolean, yukou: boolean, kumi: boolean, ninzu: number): boolean
	if shurui == "Kikan" then
		return sento
	end
	return not sento and (kumi or (yukou and ninzu == 1))
end

-- 戦闘のサーバーのロビーに残った人（帰還の失敗、着いた後のあきらめ、もう一度挑むで戻った人）に、出撃前の画面で
-- 「公開ロビーへ戻る」を出すか（#187 の PM判断 2026-11-12）。sento はサーバーが置いた値（workspace の Attribute）、
-- phase は PartyState のフェーズ。公開ロビーでは出さない
function IdoHyoji.modoruDasu(sento: boolean, phase: string): boolean
	return sento and phase == "Lobby"
end

-- 戦闘のサーバーのロビーから、再戦なしで公開ロビーへの帰還を受け付けるか（サーバーの検査と、ボタンを明るくするか）。
-- leader は押した人がリーダーか（リザルトの帰還と同じ決まり）、machi は切符からの出撃を待っている間か、
-- chushi は着いたサーバーが出撃を中止した後か（その間は、リーダーが全員を移す帰還は受け付けない。各自が本人だけで帰る。
-- KobetsuKikan。#190 の PM判断 2026-11-14）。送っている最中の重なりは、送る側が 1 つの試行にまとめる
function IdoHyoji.modoreru(sento: boolean, phase: string, leader: boolean, machi: boolean, chushi: boolean?): boolean
	return IdoHyoji.modoruDasu(sento, phase) and leader and not machi and not chushi
end

-- 帰還の試行が終わった直後で、「公開ロビーへ戻る」をまだ受け付けない間か（すぐ失敗する送り先への連打で試行を重ねない）。
-- owatta は前の帰還の試行が終わった時刻（無ければ nil）、now は今の時刻（同じ時計の秒）。サーバーの検査とボタンの両方で使う。
-- ボタンは知らせが届いた時刻から数えるので、サーバーが受け付けない間は必ず押せない
function IdoHyoji.modoruMachi(owatta: number?, now: number): boolean
	return owatta ~= nil and now - owatta < Config.Ido.ModoruMachi
end

-- 受け付けるまでの残りの秒（待たなくてよければ 0）
function IdoHyoji.modoruNokori(owatta: number?, now: number): number
	if owatta == nil then
		return 0
	end
	return math.max(0, Config.Ido.ModoruMachi - (now - owatta))
end

-- 「公開ロビーへ戻る」のすぐ下に出す 1 行。ninzu は一緒に移る人数（待機中でない人）。出すものが無ければ nil（1 人のリーダー）
function IdoHyoji.modoruSetsumei(leader: boolean, ninzu: number): string?
	if not leader then
		return Moji.get("Selection.Kikan.LeaderDake")
	end
	return if ninzu >= 2 then Moji.get("Selection.Kikan.Zenin") else nil
end

-- 押した直後（Oshita）に、移動せずにフェーズが変わったか。oshita は押したときのフェーズ（分からなければ、出撃はロビー、
-- 帰還はリザルトから押したとみなす）。ロビーから押した帰還は、ロビーのままなら変わっていない
function IdoHyoji.kirikaeta(shurui: Shurui, oshita: string?, ima: string): boolean
	local moto = oshita or (if shurui == "Shutsugeki" then "Lobby" else "Result")
	return ima ~= moto
end

-- このサーバーから次に移るときの種類（Roblox の移動画面に引き継ぐ表示を、移動の前に決めておく）
function IdoHyoji.tsugi(sento: boolean): Shurui
	return if sento then "Kikan" else "Shutsugeki"
end

-- 出撃か帰還を押した。覆いを出している間は受け付けない（false を返す）
function IdoHyoji.osu(state: State, shurui: Shurui, now: number): (State, boolean)
	if state.dan ~= nil then
		return state, false
	end
	local next = table.clone(state)
	next.shurui = shurui
	next.dan = "Oshita"
	next.hajime = now
	next.saisho = now
	next.kaisu = 0
	next.hozon = nil
	return next, true
end

-- サーバーの知らせを受けた
function IdoHyoji.tsuchi(state: State, tsuchi: Tsuchi, now: number): State
	if tsuchi.ban < state.ban or tsuchi.ban <= state.owatta then
		-- 古い試行か、終わった試行の知らせ（遅れた知らせと重なった知らせ）
		return state
	end
	local atarashii = tsuchi.ban > state.ban
	if tsuchi.dan == "Shippai" then
		local next = owaru(state, tsuchi.shurui, tsuchi.riyu or "Teleport", tsuchi.basho or "Ima", tsuchi.ban)
		next.ban = tsuchi.ban
		next.hozon = tsuchi.hozon
		return next
	end
	local ima = state.dan
	if not atarashii and ima ~= nil and (JUN[tsuchi.dan] or 0) < (JUN[ima] or 0) then
		-- 同じ試行の、前の段階へ戻る知らせ
		return state
	end
	if not atarashii and ima == tsuchi.dan and state.kaisu == tsuchi.kaisu and state.hozon == tsuchi.hozon then
		return state
	end
	local next = table.clone(state)
	next.ban = tsuchi.ban
	next.shurui = tsuchi.shurui
	next.dan = tsuchi.dan
	next.kaisu = tsuchi.kaisu
	next.hozon = tsuchi.hozon
	if ima ~= tsuchi.dan then
		next.hajime = now
	end
	if ima == nil then
		-- 押していない人（同行者）と、手元の期限で覆いを外した後に届いた知らせ
		next.saisho = now
	end
	return next
end

-- 拒否が届いた。消すのは押した直後の表示だけ（サーバーが番号を知らせた後の表示は消さない）
function IdoHyoji.kyohi(state: State): State
	if state.dan ~= "Oshita" then
		return state
	end
	return owaru(state, state.shurui :: Shurui, "Kyohi", "Ima", 0)
end

-- 押した直後に、同じサーバーの中でフェーズが変わった（移動しない出撃と帰還）。成功とも失敗とも書かない
function IdoHyoji.kirikae(state: State): State
	if state.dan ~= "Oshita" then
		return state
	end
	return owaru(state, state.shurui :: Shurui, "Kirikae", "Ima", 0)
end

-- 切符を持って着いた。準備が済むまで覆いを出す
function IdoHyoji.tsuita(state: State, shurui: Shurui, now: number): State
	local next = table.clone(state)
	next.shurui = shurui
	next.dan = "Junbi"
	next.hajime = now
	next.saisho = now
	next.hozon = nil
	return next
end

-- 着いた後の準備が終わった。riyu は Dekita（済んだ）・Akirameta（サーバーがあきらめた）・Yameta（もう戦いが始まっていた）・
-- Chushi（期待メンバーがそろわず、サーバーが出撃を中止した）
function IdoHyoji.junbiOwari(state: State, riyu: "Dekita" | "Akirameta" | "Yameta" | "Chushi"): State
	if state.dan ~= "Junbi" then
		return state
	end
	local basho: Basho = if riyu == "Akirameta" or riyu == "Chushi" then "ImaLobby" else "Sakino"
	return owaru(state, state.shurui :: Shurui, riyu, basho, 0)
end

-- 着いたサーバーが出撃を中止した（workspace の Attribute の Chushi を見た。#190 の PM判断 2026-11-14）。
-- 出撃の準備の覆いを外し、理由と今いる場所を残す。覆いを出していない人（切符が読めずに着いた人）にも同じ文を出す。
-- 帰還を送っている間の表示には触らない
function IdoHyoji.chushi(state: State): State
	if state.dan ~= nil and not (state.dan == "Junbi" and state.shurui == "Shutsugeki") then
		return state
	end
	return owaru(state, "Shutsugeki", "Chushi", "ImaLobby", 0)
end

-- 今の段階の期限（段階が始まってからの秒）
function IdoHyoji.kigen(dan: Dan, shurui: Shurui): number
	if dan == "Oshita" then
		return Config.Ido.OutoMachi
	elseif dan == "Junbi" then
		return if shurui == "Shutsugeki" then Config.Ido.ErabiKigen else Config.Ido.KikanJunbiKigen
	end
	-- サーバーは保存を HozonMachi 秒まで待ち、送ってから IdoKigen 秒で落とす。その知らせが届かなかったときの備え
	return Config.Ido.HozonMachi + Config.Ido.IdoKigen + Config.Ido.HyojiYoyu
end

-- 時間がたった。期限が来た段階は、覆いを外して理由を残す（送り直さない）
function IdoHyoji.toki(state: State, now: number): State
	local dan, shurui = state.dan, state.shurui
	if dan == nil or shurui == nil or now - state.hajime < IdoHyoji.kigen(dan, shurui) then
		return state
	end
	if dan == "Oshita" then
		return owaru(state, shurui, "OutoNashi", "Ima", 0)
	elseif dan == "Junbi" then
		-- 帰還は公開ロビーに着いている。出撃は着いたサーバーのロビーにいる
		return owaru(state, shurui, "JunbiKigen", if shurui == "Shutsugeki" then "ImaLobby" else "Sakino", 0)
	end
	return owaru(state, shurui, "HyojiKigen", "Ima", state.ban)
end

-- 覆いの見出し
function IdoHyoji.midashi(shurui: Shurui): string
	return Moji.get(if shurui == "Shutsugeki" then "Ido.Midashi.Shutsugeki" else "Ido.Midashi.Kikan")
end

local JOTAI: { [string]: string } = Moji.hyoOf({
	Oshita = "Ido.Jotai.Oshita",
	Hozon = "Ido.Jotai.Hozon",
	Yomikomi = "Ido.Jotai.Yomikomi",
	Setsuzoku = "Ido.Jotai.Setsuzoku",
	Yarinaoshi = "Ido.Jotai.Yarinaoshi",
	JunbiShutsugeki = "Ido.Jotai.JunbiShutsugeki",
	JunbiKikan = "Ido.Jotai.JunbiKikan",
})

-- 覆いの状態の 1 行
function IdoHyoji.jotai(dan: Dan, shurui: Shurui, kaisu: number): string
	if dan == "Junbi" then
		return if shurui == "Shutsugeki" then JOTAI.JunbiShutsugeki else JOTAI.JunbiKikan
	elseif dan == "Setsuzoku" and kaisu > 0 then
		return JOTAI.Yarinaoshi
	end
	return JOTAI[dan]
end

local RIYU: { [string]: string } = Moji.hyoOf({
	Hozon = "Ido.Riyu.Hozon",
	Yomikomi = "Ido.Riyu.Yomikomi",
	Shutsugeki = "Ido.Riyu.Shutsugeki",
	Kikan = "Ido.Riyu.Kikan",
	OutoNashi = "Ido.Riyu.OutoNashi",
	HyojiKigen = "Ido.Riyu.HyojiKigen",
	Junbi = "Ido.Riyu.Junbi",
	Chushi = "Ido.Riyu.Chushi",
})

-- 着いたサーバーが出撃を中止した後の、本人だけの帰還が移れなかった理由（読み込み・保存・接続のどこで止まったか。#190 の
-- PM判断 2026-11-14 14:54）。読み込みは、記録を読み込めるまで帰れないことも 1 文で書く（読み込めていない記録を保存済みと
-- みなして送らない）。覆いが外れた直後の上の札（RIYU.Yomikomi と今いる場所）と同じ言い回しに、押し直しの案内を足す。
-- 保存は、今までの文（RIYU.Hozon）が保存で止まったと分かるので変えない
local KOBETSU_RIYU: { [string]: string } = Moji.hyoOf({
	Yomikomi = "Ido.KobetsuRiyu.Yomikomi",
	Setsuzoku = "Ido.KobetsuRiyu.Setsuzoku",
})

local BASHO: { [string]: string } = Moji.hyoOf({
	Lobby = "Ido.Basho.Lobby",
	Koko = "Ido.Basho.Koko",
	ImaLobby = "Ido.Basho.ImaLobby",
	Ima = "Ido.Basho.Ima",
})

-- 終わった試行について画面に出す理由の文（今いる場所は添えない）。出すものが無ければ nil（準備が済んだ、断られた、移動しなかった）
function IdoHyoji.riyuBun(kekka: Kekka): string?
	local riyu = kekka.riyu
	if riyu == "Dekita" or riyu == "Yameta" or riyu == "Kyohi" or riyu == "Kirikae" then
		return nil
	end
	if riyu == "JunbiKigen" and kekka.shurui == "Kikan" then
		-- 公開ロビーには着いている。準備の合図が期限までに読めなかっただけ
		return nil
	end
	local mae: string
	if riyu == "HozonShippai" or riyu == "HozonJikangire" then
		mae = RIYU.Hozon
	elseif riyu == "YomikomiShippai" or riyu == "YomikomiJikangire" then
		mae = RIYU.Yomikomi
	elseif riyu == "OutoNashi" or riyu == "HyojiKigen" then
		mae = RIYU[riyu]
	elseif riyu == "Akirameta" or riyu == "JunbiKigen" then
		mae = RIYU.Junbi
	elseif riyu == "Chushi" then
		mae = RIYU.Chushi
	else
		mae = RIYU[kekka.shurui]
	end
	return mae
end

-- 終わった試行について画面に出す文（理由と今いる場所）。出すものが無ければ nil（準備が済んだ、断られた、移動しなかった）。
-- 帰還できずに今のサーバーのロビーに残ったときは、公開ロビーへ帰還したとは書かない
function IdoHyoji.shippaiBun(kekka: Kekka): string?
	local mae = IdoHyoji.riyuBun(kekka)
	if not mae then
		return nil
	end
	return Moji.get("Ido.Shippai", { riyu = mae, basho = BASHO[kekka.basho] or BASHO.Ima })
end

-- 着いたサーバーが出撃を中止した後に、出撃前の画面に常設する文（理由と今いる場所。中止を見たときに出す文と同じ。#190）
function IdoHyoji.chushiBun(): string
	return Moji.get("Ido.Shippai", { riyu = RIYU.Chushi, basho = BASHO.ImaLobby })
end

-- 着いたサーバーが出撃を中止した後の「公開ロビーへ戻る」の下に常設する、本人の最後の帰還の試行が移れなかった理由
-- （覆いが外れた後も、画面を閉じて開き直しても読める。#190）。最後に終わった試行が帰還の失敗でなければ nil
function IdoHyoji.kikanShippaiBun(kekka: Kekka?): string?
	if not kekka or kekka.shurui ~= "Kikan" then
		return nil
	end
	local riyu = kekka.riyu
	if riyu == "YomikomiShippai" or riyu == "YomikomiJikangire" then
		return KOBETSU_RIYU.Yomikomi
	elseif riyu == "Teleport" or riyu == "InitFailed" or riyu == "IdoKigen" then
		return KOBETSU_RIYU.Setsuzoku
	end
	return IdoHyoji.riyuBun(kekka)
end

-- 着いたサーバーが出撃を中止した後の「公開ロビーへ戻る」のすぐ下の 1 行。人数によらず出す（1 人でも、移るのが本人だけで
-- あることは変わらない。#190 の PM判断 2026-11-14 14:54）
function IdoHyoji.modoruJibunSetsumei(): string
	return Moji.get("Selection.Kikan.Jibun")
end

-- 画面に出す文のすべて（対訳の照合と、はみ出しの確認用）
function IdoHyoji.bunIchiran(): { string }
	local list: { string } = {
		IdoHyoji.midashi("Shutsugeki"),
		IdoHyoji.midashi("Kikan"),
		IdoHyoji.modoruText(),
		Moji.get("Selection.Kikan.LeaderDake"),
		Moji.get("Selection.Kikan.Zenin"),
		Moji.get("Selection.Kikan.Jibun"),
	}
	for _, text in JOTAI do
		table.insert(list, text)
	end
	for _, text in RIYU do
		table.insert(list, text)
	end
	for _, text in KOBETSU_RIYU do
		table.insert(list, text)
	end
	for _, text in BASHO do
		table.insert(list, text)
	end
	table.sort(list)
	return list
end

-- 計測の 1 行。秒は小数 1 桁か 2 桁、無い値は -。
-- hyoji は操作から最初の表示、hozon は保存の待ち、ido は移動の開始から到着、junbi は到着から操作できるまで
function IdoHyoji.keisokuBun(values: {
	shurui: string,
	ban: number?,
	hyoji: number?,
	hozon: number?,
	ido: number?,
	junbi: number?,
	moto: string?,
	saki: string?,
	kekka: string?,
}): string
	local function byo(value: number?, keta: string): string
		return if value then string.format(keta, value) else "-"
	end
	return string.format(
		"shurui=%s ban=%s hyoji=%s hozon=%s ido=%s junbi=%s moto=%s saki=%s kekka=%s",
		values.shurui,
		if values.ban then tostring(values.ban) else "-",
		byo(values.hyoji, "%.3f"),
		byo(values.hozon, "%.1f"),
		byo(values.ido, "%.1f"),
		byo(values.junbi, "%.1f"),
		values.moto or "-",
		values.saki or "-",
		values.kekka or "-"
	)
end

return IdoHyoji
