--!strict
-- 戦場へ出るときの暗転の決まり（#352）。出撃・再出撃・途中参加で自分の体が戦場に現れるとき、組み上がる途中の戦場を黒で隠し、
-- 組み上がったらフェードで明ける。画面は src/client/AntenClient.luau、数値は Config.luau の Anten 節。
-- ステージ ID と入り方では分けない（伊賀1〜3 と、予約サーバーへの移動・同じサーバーの中の出撃・再出撃・途中参加で同じ道）。
--
-- - 黒にする合図は 1 つ（kuraku）。もう黒い間に重ねて呼んでも、上限の時計は進めたまま（体が出現し直すたびに延びない）。
--   呼ぶのは、出撃の切符を持って着いた起動時・自分のフェーズがロビーからロビー以外に変わったとき（sentoOf）・
--   戦闘のフェーズで自分の体が出現し直したとき（shutsugenOf）
-- - 明ける条件（Joken）は、自分が戦場にいる・サーバーの準備の合図・体が区画の中で足元に地面・読み込みが落ち着いた・
--   待ってほしい物が無い、が全部そろい、黒にしてから Saitei 秒が過ぎていること（Sorotta）
-- - 上限（Jogen 秒）は、ほかの条件より先に見る（jogenKita。黒のまま残さない）。画面の側は、条件の計算が失敗しても
--   これだけは別に見る
-- - 切符を持って着いた人は、まだロビーにいる間に黒にする。戦場にいるのを初めて見たときに 1 回だけ、上限と最低の秒を
--   数え直す（mita。フェーズがロビーへ戻らない限り 2 回目は無いので、黒の合計は Jogen の 2 倍を越えない）
-- - 戦場にいるのを見た後でロビーへ戻ったら（全員が抜けた・帰還）、すぐ明ける（Modotta）。戦場を見ないまま、着いた後の
--   準備が終わったら（出撃の中止など）、画面の側が yameru で明ける（Yameta）
-- - 明けて戦場が見えるようになったか（mietaOf。#358）は、画面の側が外へ知らせるのに使う。知らせを誰が何に使うかは、
--   ここも画面の側も知らない
-- - Roblox の API は使わない

local Config = require("./Config")

local Anten = {}

-- 暗転の段階。Nashi は出していない、Kuro は黒、Ake は明けるフェードの間
export type Dan = "Nashi" | "Kuro" | "Ake"

-- 明けた理由。Sorotta は条件がそろった、Jogen は上限の秒、Modotta は戦場からロビーへ戻った、
-- Yameta は戦場に出ないまま準備が終わった
export type Riyu = "Sorotta" | "Jogen" | "Modotta" | "Yameta"

-- 黒にした合図。Tochaku は出撃の切符を持って着いた起動時、Phase は自分のフェーズがロビーからロビー以外に変わった、
-- Shutsugen は戦闘中に自分の体が出現し直した。計測に残すだけで、決まりは分けない
export type Kikkake = "Tochaku" | "Phase" | "Shutsugen"

-- 明ける条件の今の値
export type Joken = {
	-- 自分が出撃メンバーとしてロビー以外のフェーズにいるか（sentoOf）
	sento: boolean,
	-- サーバーの準備の合図（workspace の Attribute の JUNBI_ATTRIBUTE が true）
	aizu: boolean,
	-- 自分の体が区画の範囲の中にいて、足元に地面があるか
	karada: boolean,
	-- 読み込みが落ち着いたか（ochitsuita）
	yomikomi: boolean,
	-- 待ってほしい物が無いか（machiNamae が空）
	matsu: boolean,
}

-- 条件ごとの、最後に満たした時刻（満たしていない間は nil）。計測に使う
export type Jikoku = {
	aizu: number?,
	karada: number?,
	yomikomi: number?,
	matsu: number?,
}

-- 見た目を組む部品が出した「待って」
export type Machi = {
	namae: string,
	at: number,
}

export type State = {
	dan: Dan,
	-- 暗転の番号（黒にするたびに 1 増える）
	ban: number,
	-- 黒にした時刻
	kuroAt: number,
	-- 上限と最低の秒を数え始めた時刻（黒にした時刻。戦場にいるのを初めて見たときに 1 回だけ数え直す）
	tokeiAt: number,
	-- この黒の間に、自分が戦場にいるのを見たか
	mita: boolean,
	-- 明け始めた時刻
	akeAt: number,
	riyu: Riyu?,
	kikkake: Kikkake?,
}

-- サーバーの準備の合図を置く workspace の Attribute。出撃のたびに false、StageService.started を受ける処理が一通り済んだ
-- 次のフレームで true、ロビーへ戻したら false（StageService）
Anten.JUNBI_ATTRIBUTE = "SentoJunbi"
-- 計測を置く LocalPlayer の Attribute。GAMEN は明けるたびの 1 行（keisokuBun）、JOTAI は今の段階と足りない条件
Anten.GAMEN_ATTRIBUTE = "AntenGamen"
Anten.JOTAI_ATTRIBUTE = "AntenJotai"

function Anten.new(): State
	return {
		dan = "Nashi",
		ban = 0,
		kuroAt = 0,
		tokeiAt = 0,
		mita = false,
		akeAt = 0,
		riyu = nil,
		kikkake = nil,
	}
end

-- 自分が出撃メンバーとしてロビー以外のフェーズにいるか。phase は PartyState のフェーズ（届いていなければ nil）、
-- iru は自分がメンバーにいるか、waiting は待機中（ロビーで待つ途中参加の人）か
function Anten.sentoOf(phase: string?, iru: boolean, waiting: boolean): boolean
	return phase ~= nil and phase ~= "Lobby" and iru and not waiting
end

-- 自分の体が出現し直したときに黒にするか。戦闘のフェーズで、出撃メンバーで、サーバーの準備の合図（aizu）が立っている間だけ
-- （再出撃）。決着の演出・終了のイベントシーン・リザルトの間の出現（倒れたまま決着した後など）と、ロビーへ戻す出現では
-- 黒にしない（勝敗の表示やリザルトを隠さない）。出撃と途中参加は、フェーズの変わり目（sentoOf）が受け持つ
function Anten.shutsugenOf(phase: string?, iru: boolean, waiting: boolean, aizu: boolean): boolean
	return phase == "Battle" and iru and not waiting and aizu
end

-- 位置 (x, z) が、区画の範囲（中心 (cx, cz)・ワールドの軸にそろえた大きさ (sx, sz)）の中か
function Anten.hannai(x: number, z: number, cx: number, cz: number, sx: number, sz: number): boolean
	return math.abs(x - cx) <= sx / 2 and math.abs(z - cz) <= sz / 2
end

-- 黒にする。もう黒い間は何も変えない（上限の時計を延ばさない）。明けるフェードの間なら、黒に戻して数え直す
function Anten.kuraku(state: State, now: number, sento: boolean, kikkake: Kikkake): State
	if state.dan == "Kuro" then
		return state
	end
	return {
		dan = "Kuro",
		ban = state.ban + 1,
		kuroAt = now,
		tokeiAt = now,
		mita = sento,
		akeAt = 0,
		riyu = nil,
		kikkake = kikkake,
	}
end

-- 明け始める。黒でなければ何も変えない
function Anten.akeru(state: State, now: number, riyu: Riyu): State
	if state.dan ~= "Kuro" then
		return state
	end
	local next = table.clone(state)
	next.dan = "Ake"
	next.akeAt = now
	next.riyu = riyu
	return next
end

-- 上限の秒までの残り。黒でなければ 0
function Anten.jogenNokori(state: State, now: number): number
	if state.dan ~= "Kuro" then
		return 0
	end
	return math.max(state.tokeiAt + Config.Anten.Jogen - now, 0)
end

-- 上限の秒が来たか。ほかの条件を読まずに決まる（画面の側は、これをほかの条件の計算より先に、別に見る）
function Anten.jogenKita(state: State, now: number): boolean
	return state.dan == "Kuro" and now - state.tokeiAt >= Config.Anten.Jogen
end

-- 条件が全部そろっているか
function Anten.sorotta(joken: Joken): boolean
	return joken.sento and joken.aizu and joken.karada and joken.yomikomi and joken.matsu
end

-- 時間がたった。黒の間は明けるかを決め、明けるフェードの間は終わりを見る。変わらなければ同じ表を返す
function Anten.toki(state: State, now: number, joken: Joken): State
	if state.dan == "Ake" then
		if now - state.akeAt < Config.Anten.Fade then
			return state
		end
		local owari = table.clone(state)
		owari.dan = "Nashi"
		return owari
	elseif state.dan ~= "Kuro" then
		return state
	end
	-- 上限は、ほかの条件より先に見る
	if Anten.jogenKita(state, now) then
		return Anten.akeru(state, now, "Jogen")
	end
	local current = state
	if joken.sento and not current.mita then
		-- 着いてから初めて戦場にいるのを見た。ここから組み上がりを待つので、1 回だけ数え直す
		current = table.clone(current)
		current.mita = true
		current.tokeiAt = now
	elseif current.mita and not joken.sento then
		return Anten.akeru(current, now, "Modotta")
	end
	if current.mita and now - current.tokeiAt >= Config.Anten.Saitei and Anten.sorotta(joken) then
		return Anten.akeru(current, now, "Sorotta")
	end
	return current
end

-- 戦場に出ないまま、着いた後の準備が終わった（出撃の中止・あきらめ・期限・もう戦いが始まっていた）。
-- 戦場にいるのを見た後の黒には効かない（条件か上限で明ける）
function Anten.yameru(state: State, now: number): State
	if state.dan ~= "Kuro" or state.mita then
		return state
	end
	return Anten.akeru(state, now, "Yameta")
end

-- 明けて、戦場が見えるようになったか（#358）。戦場にいるのを見た黒が、条件がそろうか上限の秒で明けたときだけ。
-- ロビーへ戻って明けた・戦場に出ないまま明けた・まだ黒い・出していない、は違う。画面の側は、明け始めたときにこれが
-- true なら「戦場が見えるようになった」と外へ知らせる（誰が聞くかは知らない）
function Anten.mietaOf(state: State): boolean
	return state.dan == "Ake" and state.mita and (state.riyu == "Sorotta" or state.riyu == "Jogen")
end

-- 黒の濃さ（1 で真っ黒、0 で出していない）。明けるフェードの間は、まっすぐ 0 へ下げる
function Anten.kurosa(state: State, now: number): number
	if state.dan == "Kuro" then
		return 1
	elseif state.dan == "Ake" then
		local fade = Config.Anten.Fade
		if fade <= 0 then
			return 0
		end
		return math.clamp(1 - (now - state.akeAt) / fade, 0, 1)
	end
	return 0
end

-- 読み込みの勢いの窓が 1 つ終わった。renzoku はそれまで続いた落ち着いた窓の数、kosu は窓の間に区画へ届いた部品の数、
-- nokori は模型と画像の読み込みの残り。続いた数を返す（落ち着いていない窓なら 0 に戻す）
function Anten.shizuka(renzoku: number, kosu: number, nokori: number): number
	if kosu <= Config.Anten.OchitsukiKosu and nokori <= Config.Anten.YomikomiNokori then
		return renzoku + 1
	end
	return 0
end

-- 読み込みが落ち着いたか（落ち着いた窓が続いた数から）
function Anten.ochitsuita(renzoku: number): boolean
	return renzoku >= Config.Anten.OchitsukiKaisu
end

-- まだ効いている「待って」の名前（出してから MatsuJogen 秒を過ぎた分は数えない）。名前の順で、同じ名前は 1 つにまとめる
function Anten.machiNamae(machi: { Machi }, now: number): { string }
	local aru: { [string]: boolean } = {}
	local namae: { string } = {}
	for _, item in machi do
		if now - item.at < Config.Anten.MatsuJogen and not aru[item.namae] then
			aru[item.namae] = true
			table.insert(namae, item.namae)
		end
	end
	table.sort(namae)
	return namae
end

-- 条件ごとの最後に満たした時刻を進める。変わらなければ同じ表を返す
function Anten.jikokuTsugi(jikoku: Jikoku, joken: Joken, now: number): Jikoku
	local function tsugi(mae: number?, ima: boolean): number?
		if not ima then
			return nil
		end
		return mae or now
	end
	local aizu = tsugi(jikoku.aizu, joken.aizu)
	local karada = tsugi(jikoku.karada, joken.karada)
	local yomikomi = tsugi(jikoku.yomikomi, joken.yomikomi)
	local matsu = tsugi(jikoku.matsu, joken.matsu)
	if aizu == jikoku.aizu and karada == jikoku.karada and yomikomi == jikoku.yomikomi and matsu == jikoku.matsu then
		return jikoku
	end
	return { aizu = aizu, karada = karada, yomikomi = yomikomi, matsu = matsu }
end

-- 足りない条件の名前（決まった順。全部そろっていれば "-"）
function Anten.tarinai(joken: Joken): string
	local list: { string } = {}
	if not joken.sento then
		table.insert(list, "sento")
	end
	if not joken.aizu then
		table.insert(list, "aizu")
	end
	if not joken.karada then
		table.insert(list, "karada")
	end
	if not joken.yomikomi then
		table.insert(list, "yomikomi")
	end
	if not joken.matsu then
		table.insert(list, "matsu")
	end
	return if #list > 0 then table.concat(list, ",") else "-"
end

-- 今の段階と足りない条件の 1 行（確認用。LocalPlayer の Attribute の JOTAI_ATTRIBUTE）。machi は効いている「待って」の名前
function Anten.jotaiBun(state: State, joken: Joken?, machi: { string }): string
	if state.dan ~= "Kuro" then
		return state.dan
	end
	return string.format(
		"Kuro ban=%d mita=%s tarinai=%s machi=%s",
		state.ban,
		tostring(state.mita),
		if joken then Anten.tarinai(joken) else "?",
		if #machi > 0 then table.concat(machi, "+") else "-"
	)
end

local function byo(value: number?, kara: number): string
	return if value then string.format("%.2f", math.max(value - kara, 0)) else "-"
end

-- 明けたときの計測の 1 行（確認用。LocalPlayer の Attribute の GAMEN_ATTRIBUTE と出力）。
-- riyu は明けた理由、kuro は黒だった秒、saigo は条件がそろって明けたときに最後にそろった条件（saitei は最低の秒）、
-- aizu・karada・yomikomi・matsu は黒にしてから各条件を最後に満たすまでの秒（明けたときに満たしていなければ -）、
-- machi は明けたときに効いていた「待って」の名前
function Anten.keisokuBun(state: State, jikoku: Jikoku, machi: { string }): string
	local kara = state.kuroAt
	local saigo = "-"
	if state.riyu == "Sorotta" then
		local osoi = state.tokeiAt + Config.Anten.Saitei
		saigo = "saitei"
		local narabi: { { string | number? } } = {
			{ "aizu", jikoku.aizu },
			{ "karada", jikoku.karada },
			{ "yomikomi", jikoku.yomikomi },
			{ "matsu", jikoku.matsu },
		}
		for _, item in narabi do
			local at = item[2]
			if type(at) == "number" and at > osoi then
				osoi = at
				saigo = item[1] :: string
			end
		end
	end
	return string.format(
		"ban=%d kikkake=%s riyu=%s kuro=%.2f saigo=%s aizu=%s karada=%s yomikomi=%s matsu=%s machi=%s",
		state.ban,
		state.kikkake or "-",
		state.riyu or "-",
		math.max(state.akeAt - kara, 0),
		saigo,
		byo(jikoku.aizu, kara),
		byo(jikoku.karada, kara),
		byo(jikoku.yomikomi, kara),
		byo(jikoku.matsu, kara),
		if #machi > 0 then table.concat(machi, "+") else "-"
	)
end

return Anten
