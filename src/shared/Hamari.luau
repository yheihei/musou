--!strict
-- 上忍と首領の個体の「はめ」の見張り（#108 の PM判断 2026-11-03 07:30、本人 11/02「カルマをはめて無限に蹂躙できそうな時」に無双）。
-- プレイヤーの攻撃の反応で動けない時間が長く続いたら、抜け出す型（カルマの無双、アウンの巨人の一撃、アトザの逢魔刻）を1回だけ用意する。普段のコンボを罰しない。
-- 体を動かして型を出すのは JoninKotaiService で、ここは時刻と状態だけを扱い、Roblox の API は使わない。数値は Config.luau の
-- Kata 節の Hamari（持つキャラクターだけ）。
--
-- - 数えるのは、プレイヤーの攻撃で始まった反応（のけぞり・飛んでいる間・倒れている間・起き上がり）で動けない秒（Kosoku）だけ。
--   ダメージ・毒・当たった回数は数えない。自分の型・後隙・待ちは動ける秒（Jiyu）で、プレイヤー以外で始まった反応（Hoka）は
--   どちらにも数えない
-- - 動ける秒が続けて Kaiho に達したら、合計を 0 に戻す（本当に解放された）。それより短い切れ目では合計を消さない
-- - 実際に構えで防いだ当たりも、窓（Mado 秒）の中に Kaisu 回に達したら同じ用意を始める（#108 の PM判断 2026-11-04 20:48「連続ガード時も不意に無双乱舞」。値は Config.luau の
--   TekiGuard 節の Hamari）。防いだ当たりは反応を起こさないので動けない秒に入らず、同じ命中を二重に数えない。構えの間は guard を渡さず、解いてから判断する（JoninKotaiService）。空振りは数えない。出したかやめたら数え直す
-- - 合計が Genkai に達しても（防いだ回数が Kaisu に達しても）、前にはめで出した後の待ち（無双の 45 秒）が明けるまでは用意しない。普段の抽選で出した分は数えない
-- - 用意（junbi）の間は飛ばされ直さない。のけぞり・倒れ・起き上がりの途中なら待たずに今すぐ立ち、飛んでいれば今の軌道のまま落ちて
--   着地で立つ（本人 2026-11-03。瞬間移動・即死級の当たり・プレイヤーの入力の取り消しはしない）。立ったら、相手が Todoku の中なら
--   型を出す。相手が離れていたら出さず、気絶している相手がいる間は待つ。
--   用意は Kigen 秒で切れる（いつまでも持ち越さない）。個体が消えたら状態ごと無くなる
-- - 出したら合計を 0 に戻す。無双はどう出しても判定の終わりまで無敵で、後隙は反撃の機会なので無敵にしない（JoninKotaiService）

local Config = require("./Config")

export type Params = Config.HamariDef
-- 防いだ当たりの数の決まり（Config.luau の TekiGuard 節の Hamari）
export type GuardParams = { Kaisu: number, Mado: number }

-- 今の個体の様子。Kosoku はプレイヤーの攻撃の反応で動けない、Jiyu は動ける、Hoka はそれ以外の反応で動けない
export type Yosu = "Kosoku" | "Jiyu" | "Hoka"

-- 個体ごとの状態。関数は書き換えずに新しい状態を返す
export type Jotai = {
	-- 今の連なりで動けなかった秒の合計
	tsumi: number,
	-- 続けて動ける秒
	jiyu: number,
	-- 前に進めた時刻。まだ進めていなければ nil
	at: number?,
	-- 用意を始めた時刻。用意の間でなければ nil
	junbi: number?,
	-- 合計が Genkai に達して待ちで見送ったことを記録したか（連なりごとに1回）
	miokuri: boolean,
	-- 窓の中で構えで防いだ当たりの時刻（古い順）
	guard: { number },
}

-- 型を出す時の判断。Dasu は出す、Matsu は相手の気絶が明けるのを待つ、Todokanai は相手が離れたので用意をやめる
export type Handan = "Dasu" | "Matsu" | "Todokanai"

local Hamari = {}

-- まだ何も数えていない状態
function Hamari.new(): Jotai
	return { tsumi = 0, jiyu = 0, at = nil, junbi = nil, miokuri = false, guard = {} }
end

-- 時刻 now まで、様子 yosu のまま進めた状態。guard は防いだ当たりの窓（見送りの印を消してよいかの判断に使う）
function Hamari.susumu(params: Params, jotai: Jotai, now: number, yosu: Yosu, guard: GuardParams?): Jotai
	local tsugi = table.clone(jotai)
	local dt = if jotai.at then math.max(0, now - jotai.at) else 0
	tsugi.at = now
	if yosu == "Kosoku" then
		tsugi.tsumi += dt
		tsugi.jiyu = 0
	elseif yosu == "Jiyu" then
		tsugi.jiyu += dt
		-- 用意の間（気絶が明けるのを待つ間）は数え直さない。用意は Kigen で切れる
		if tsugi.jiyu >= params.Kaiho and tsugi.junbi == nil then
			tsugi.tsumi = 0
			-- 防いだ当たりが窓に残っている間は、見送りの記録を数え直さない（構えの間は動ける秒が続き、見張りのたびに記録が増えた）
			local nokori = if guard then Hamari.guardKazu(guard, tsugi, now) else #tsugi.guard
			if nokori == 0 then
				tsugi.miokuri = false
			end
		end
	end
	return tsugi
end

-- 時刻 now に窓の中で構えで防いだ当たりの数
function Hamari.guardKazu(guard: GuardParams, jotai: Jotai, now: number): number
	local kazu = 0
	for _, at in jotai.guard do
		if now - at < guard.Mado then
			kazu += 1
		end
	end
	return kazu
end

-- 時刻 now に構えで当たりを防いだ状態。窓の外の時刻は捨てる
function Hamari.guardUketa(guard: GuardParams, jotai: Jotai, now: number): Jotai
	local tsugi = table.clone(jotai)
	tsugi.guard = {}
	for _, at in jotai.guard do
		if now - at < guard.Mado then
			table.insert(tsugi.guard, at)
		end
	end
	table.insert(tsugi.guard, now)
	return tsugi
end

-- 時刻 now に用意を始めるか。出している型が無く（kataChu が false）、合計が Genkai に達するか防いだ当たりが Kaisu 回に達し（guard を渡したときだけ）、
-- はめの待ちが明けて（machiAt より後）いれば true。第2の返り値は、達したのに待ちで見送っているか
function Hamari.hajimeru(
	params: Params,
	jotai: Jotai,
	now: number,
	machiAt: number?,
	kataChu: boolean,
	guard: GuardParams?
): (boolean, boolean)
	local tatta = jotai.tsumi >= params.Genkai or (guard ~= nil and Hamari.guardKazu(guard, jotai, now) >= guard.Kaisu)
	if jotai.junbi ~= nil or kataChu or not tatta then
		return false, false
	end
	if machiAt ~= nil and now < machiAt then
		return false, true
	end
	return true, false
end

-- 待ちで見送ったことを記録した状態
function Hamari.miokutta(jotai: Jotai): Jotai
	local tsugi = table.clone(jotai)
	tsugi.miokuri = true
	return tsugi
end

-- 時刻 now に用意を始めた状態
function Hamari.junbi(jotai: Jotai, now: number): Jotai
	local tsugi = table.clone(jotai)
	tsugi.junbi = now
	return tsugi
end

-- 時刻 now に用意が切れているか
function Hamari.kireta(params: Params, jotai: Jotai, now: number): boolean
	local junbi = jotai.junbi
	return junbi ~= nil and now - junbi >= params.Kigen
end

-- 立って動ける個体が型を出すかの判断。chikai は一番近い相手までの水平の距離（相手がいなければ nil）、kizetsu は Todoku の中に
-- 気絶している相手がいるか（明けた後に Yobi ぶんの逃げる時間を残すため、待つ）
function Hamari.handan(params: Params, chikai: number?, kizetsu: boolean): Handan
	if chikai == nil or chikai > params.Todoku then
		return "Todokanai"
	end
	return if kizetsu then "Matsu" else "Dasu"
end

-- 型を出したか、用意をやめた後の状態。合計と防いだ当たりを 0 から数え直す
function Hamari.owari(jotai: Jotai): Jotai
	local tsugi = table.clone(jotai)
	tsugi.tsumi = 0
	tsugi.guard = {}
	tsugi.jiyu = 0
	tsugi.junbi = nil
	tsugi.miokuri = false
	return tsugi
end

return Hamari
