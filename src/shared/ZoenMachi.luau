--!strict
-- 将へ走る増援が止まって待つ間の記録（#114 の PM判断 2026-10-27 13:51 の3「将にも帰還先にも道がない増援の一時待機は、瞬間移動・
-- 消失・二重返却を避けるため暫定維持」「永続岩などで戦闘中ずっと行き場がない場合の長期停滞は未解決として、通常戦闘で発生する
-- 条件・兵数・継続時間を記録し、兵力枯渇や試合停滞が実測されたら見直す」）。Roblox の API は使わない。記録だけで、動きは変えない
-- （待つか・帰るか・返すか・合流するかは Zoen.michiHandanOf と ZoenService が決める）。時刻は呼ぶ側が渡す（os.clock）。
-- 戦場は ZoenService、窓口は DumpGundan の zoenMachi。
--
-- - 待ちの種類（Kind。Zoen の MichiJotai と同じ名前）: KeiroNashi は将へも帰る拠点へも向かえずにその場で待つ（行き場の無い待ち）、
--   Matsu は将への道が落石の岩のためだけに無いので岩の手前で待つ
-- - 増援ごとに、待ち始めた時刻・兵数・条件（呼ぶ側が既存の値から求める Joken）を覚え、待ちが解けたら待った秒と解け方（Owari）と
--   そのときの兵数を残す。1つの増援が開く待ちは同時に1つで、待ちの種類が替わったら前の待ちを閉じて（解け方は替わった先の種類）、
--   新しい待ちを開く
-- - 解け方: Gouryu は待ったまま将に合流した（将が来た）、Ukai は岩の手前の待ちから迂回路へ引き直して将へ走った、Fukki はその場の
--   待ちから将への道ができて走り直した、Kikan は帰る拠点への道ができて帰り始めた、Henkyaku は返却で外した（予備兵へ戻した）、
--   Matsu・KeiroNashi は待ちの種類が替わった、Gekiha は将が撃破された（増援は上忍なしの部隊として残る）、Haiso は増援の部隊が
--   倒れたか陥落で敗走した、Ketchaku は決着で待ったまま打ち切った
-- - まとめ（matomeOf）: 種類ごとに、待ち始めた回数・待ち始めたときの兵の合計・待った秒の合計・一番長い待ち（今待っているものも）・
--   解け方ごとの回数・今待っている数と兵と一番長い今の秒。1行の文（bunOf）でも読める
-- - まとめは閉じるたびに足すので、記録の一覧を上限で捨てても変わらない（一覧は古い閉じた記録から捨てる）

local Zoen = require("./Zoen")

export type Point = Zoen.Point

export type Kind = "Matsu" | "KeiroNashi"

export type Owari =
	"Gouryu"
	| "Ukai"
	| "Fukki"
	| "Kikan"
	| "Henkyaku"
	| "Matsu"
	| "KeiroNashi"
	| "Gekiha"
	| "Haiso"
	| "Ketchaku"

-- 待ち始めたときの条件（呼ぶ側が戦場の既存の値から求める）
export type Joken = {
	-- 増援の部隊のデータの位置と、将（率いる部隊があれば部隊）の位置と、その間のまっすぐの距離
	ichi: Point,
	sho: Point,
	kyori: number,
	-- 増援と将がいる拠点（範囲の中なら。外なら nil）
	kyoten: string?,
	shoKyoten: string?,
	-- 増援の軍を止める落石の岩（落石地点 ID と、試合の終わりまで残す岩か）
	iwa: { { chiten: string, nokosu: boolean } },
	-- 相手の軍が持つ拠点（ID の順）
	aite: { string },
	-- 待ち始める前の道の様子（Hashiru・Matsu・Kikan・KeiroNashi）と、拠点の所属が変わった間隔か
	mae: Zoen.MichiJotai,
	shozoku: boolean,
}

-- 1回の待ち
export type Machi = {
	butai: string,
	gundan: string,
	kind: Kind,
	-- 待ち始めた時刻と、そのときの兵数と条件
	at: number,
	heisu: number,
	joken: Joken,
	-- 解け方と時刻と、そのときの兵数（分からなければ nil）。待っている間は nil
	owari: Owari?,
	owariAt: number?,
	nokori: number?,
}

-- 種類ごとの、閉じた待ちの足し合わせ（今待っている分は matomeOf で足す）
type Ruikei = {
	kaisu: number,
	heisu: number,
	byo: number,
	saicho: Machi?,
	owari: { [string]: number },
}

export type State = {
	-- 待ちの記録（古い順。上限 max を超えたら古い閉じた記録から捨てる）と、増援の部隊 ID から引く今待っている記録
	kiroku: { Machi },
	openOf: { [string]: Machi },
	ruikei: { [string]: Ruikei },
	max: number,
}

-- 一番長い待ち。owari が nil なら今も待っている
export type Saicho = { byo: number, heisu: number, butai: string, gundan: string, owari: Owari? }

-- 種類ごとのまとめ。kaisu は待ち始めた回数（今待っているものも）、heisu は待ち始めたときの兵の合計、byo は待った秒の合計（今待って
-- いるものは今まで）、saicho は一番長い待ち、owari は解け方ごとの回数、ima・imaHeisu は今待っている数と兵（待ち始めたときの兵数）、
-- imaSaicho は今待っている中で一番長い秒（いなければ nil）
export type Matome = {
	kaisu: number,
	heisu: number,
	byo: number,
	saicho: Saicho?,
	owari: { [string]: number },
	ima: number,
	imaHeisu: number,
	imaSaicho: number?,
}

-- 今待っている増援1つ（imaOf）
export type Ima = { butai: string, gundan: string, kind: Kind, byo: number, heisu: number }

-- 道の様子の移りの入力（utsuri）。ato は判断の後の道の様子、heisu は今の兵数、joken は待ち始めるときだけ呼ぶ
export type UtsuriInput = {
	butai: string,
	gundan: string,
	ato: Zoen.MichiJotai,
	now: number,
	heisu: number,
	joken: () -> Joken,
}

local ZoenMachi = {}

-- まとめと文に出す種類の順（行き場の無い待ちを先に）
ZoenMachi.kindList = { "KeiroNashi", "Matsu" } :: { Kind }

-- 記録の一覧の上限を省いたときの値（窓口に出す件数。まとめは捨てた分も数える）
local MAX_KIROKU = 40

-- 文に出す種類の名前
local KIND_TEXT: { [Kind]: string } = {
	KeiroNashi = "行き場なし",
	Matsu = "岩の手前",
}

local function round(value: number): number
	return math.round(value * 10) / 10
end

local function newRuikei(): Ruikei
	return { kaisu = 0, heisu = 0, byo = 0, saicho = nil, owari = {} }
end

-- 空の記録。max は記録の一覧の上限（省くと 40）
function ZoenMachi.new(max: number?): State
	local ruikei: { [string]: Ruikei } = {}
	for _, kind in ZoenMachi.kindList do
		ruikei[kind] = newRuikei()
	end
	return { kiroku = {}, openOf = {}, ruikei = ruikei, max = math.max(max or MAX_KIROKU, 1) }
end

-- 道の様子が待ちか（Matsu・KeiroNashi）
function ZoenMachi.isMachi(jotai: Zoen.MichiJotai): boolean
	return jotai == "Matsu" or jotai == "KeiroNashi"
end

-- 種類 kind の待ちから、道の様子が ato へ移ったときの解け方。移っていなければ nil。将へ走る（Hashiru）なら、岩の手前の待ちは
-- 迂回路へ引き直した（Ukai）、その場の待ちは走り直した（Fukki。ZoenService の出来事と同じ名前）
function ZoenMachi.owariOf(kind: Kind, ato: Zoen.MichiJotai): Owari?
	if ato == kind then
		return nil
	elseif ato == "Hashiru" then
		return if kind == "Matsu" then "Ukai" else "Fukki"
	elseif ato == "Kikan" then
		return "Kikan"
	elseif ato == "Matsu" then
		return "Matsu"
	end
	return "KeiroNashi"
end

-- 待ち machi の待った秒（閉じていれば閉じた時刻まで、待っていれば now まで。0 より小さくしない）
function ZoenMachi.byoOf(machi: Machi, now: number): number
	return math.max((machi.owariAt or now) - machi.at, 0)
end

-- 一覧が上限を超えたら、古い閉じた記録から捨てる（今待っている記録は捨てない）
local function trim(state: State)
	while #state.kiroku > state.max do
		local index: number? = nil
		for i, machi in state.kiroku do
			if machi.owari ~= nil then
				index = i
				break
			end
		end
		if not index then
			return
		end
		table.remove(state.kiroku, index)
	end
end

local function close(state: State, machi: Machi, owari: Owari, now: number, nokori: number?): Machi
	machi.owari = owari
	machi.owariAt = math.max(now, machi.at)
	machi.nokori = nokori
	state.openOf[machi.butai] = nil
	local ruikei = state.ruikei[machi.kind]
	local byo = ZoenMachi.byoOf(machi, now)
	ruikei.byo += byo
	ruikei.owari[owari] = (ruikei.owari[owari] or 0) + 1
	local saicho = ruikei.saicho
	if not saicho or byo > ZoenMachi.byoOf(saicho, now) then
		ruikei.saicho = machi
	end
	return machi
end

-- 増援 butai の今待っている記録（待っていなければ nil）
function ZoenMachi.machiOf(state: State, butai: string): Machi?
	return state.openOf[butai]
end

-- 増援の道の様子の移りを記録に渡す（判断のたびに呼んでよい）。今待っている記録の種類が ato と違えば閉じ（解け方は owariOf、兵数は
-- heisu）、ato が待ち（Matsu・KeiroNashi）で待っていなければ、条件を求めて待ちを開く。閉じた記録と開いた記録を返す（無ければ nil）
function ZoenMachi.utsuri(state: State, input: UtsuriInput): (Machi?, Machi?)
	local closed: Machi? = nil
	local open = state.openOf[input.butai]
	if open then
		local owari = ZoenMachi.owariOf(open.kind, input.ato)
		if owari then
			closed = close(state, open, owari, input.now, input.heisu)
		end
	end
	local opened: Machi? = nil
	local ato = input.ato
	if ZoenMachi.isMachi(ato) and state.openOf[input.butai] == nil then
		local kind = ato :: Kind
		local machi: Machi = {
			butai = input.butai,
			gundan = input.gundan,
			kind = kind,
			at = input.now,
			heisu = math.max(math.floor(input.heisu), 0),
			joken = input.joken(),
		}
		state.openOf[input.butai] = machi
		local ruikei = state.ruikei[kind]
		ruikei.kaisu += 1
		ruikei.heisu += machi.heisu
		table.insert(state.kiroku, machi)
		trim(state)
		opened = machi
	end
	return closed, opened
end

-- 増援 butai の待ちを、道の様子の移りの外の出来事（合流・返却・敗走・将の撃破）で閉じる。nokori はそのときの兵数（分からなければ
-- nil）。待っていなければ何もしない（二重に閉じない）。閉じた記録を返す
function ZoenMachi.owari(state: State, butai: string, owari: Owari, now: number, nokori: number?): Machi?
	local open = state.openOf[butai]
	if not open then
		return nil
	end
	return close(state, open, owari, now, nokori)
end

-- 決着で、待ったままの記録を全部打ち切る（解け方 Ketchaku）。nokoriOf は増援の部隊 ID から今の兵数を引く（省くと nil）。
-- 閉じた数を返す
function ZoenMachi.ketchaku(state: State, now: number, nokoriOf: ((butai: string) -> number?)?): number
	local list: { Machi } = {}
	for _, machi in state.openOf do
		table.insert(list, machi)
	end
	for _, machi in list do
		close(state, machi, "Ketchaku", now, if nokoriOf then nokoriOf(machi.butai) else nil)
	end
	return #list
end

local function saichoOf(machi: Machi, now: number): Saicho
	return {
		byo = ZoenMachi.byoOf(machi, now),
		heisu = machi.heisu,
		butai = machi.butai,
		gundan = machi.gundan,
		owari = machi.owari,
	}
end

-- 種類ごとのまとめ（Matome。決まりは冒頭のコメント）。今待っている記録は now までの秒で足し、一番長い待ちとも比べる
function ZoenMachi.matomeOf(state: State, now: number): { [Kind]: Matome }
	local result: { [Kind]: Matome } = {}
	for _, kind in ZoenMachi.kindList do
		local ruikei = state.ruikei[kind]
		local saicho = ruikei.saicho
		local matome: Matome = {
			kaisu = ruikei.kaisu,
			heisu = ruikei.heisu,
			byo = ruikei.byo,
			saicho = if saicho then saichoOf(saicho, now) else nil,
			owari = table.clone(ruikei.owari),
			ima = 0,
			imaHeisu = 0,
			imaSaicho = nil,
		}
		result[kind] = matome
	end
	for _, machi in state.openOf do
		local matome = result[machi.kind]
		local byo = ZoenMachi.byoOf(machi, now)
		matome.byo += byo
		matome.ima += 1
		matome.imaHeisu += machi.heisu
		local imaSaicho = matome.imaSaicho
		if imaSaicho == nil or byo > imaSaicho then
			matome.imaSaicho = byo
		end
		local saicho = matome.saicho
		if saicho == nil or byo > saicho.byo then
			matome.saicho = saichoOf(machi, now)
		end
	end
	return result
end

-- 今待っている増援（長く待っている順）
function ZoenMachi.imaOf(state: State, now: number): { Ima }
	local list: { Ima } = {}
	for _, machi in state.openOf do
		table.insert(list, {
			butai = machi.butai,
			gundan = machi.gundan,
			kind = machi.kind,
			byo = ZoenMachi.byoOf(machi, now),
			heisu = machi.heisu,
		})
	end
	table.sort(list, function(a, b)
		if a.byo ~= b.byo then
			return a.byo > b.byo
		end
		return a.butai < b.butai
	end)
	return list
end

-- まとめ matome を1行の文にする（「行き場なし 2 回・10 兵・計 41.5 秒・最長 30.5 秒（5 兵・Teki1Zoen3・Ketchaku）・待機中 0
-- ／岩の手前 0 回」。秒は小数1桁。一番長い待ちが今も待っていれば「待機中」と書く）
function ZoenMachi.bunOf(matome: { [Kind]: Matome }): string
	local parts: { string } = {}
	for _, kind in ZoenMachi.kindList do
		local item = matome[kind]
		local name = KIND_TEXT[kind]
		if not item or item.kaisu <= 0 then
			table.insert(parts, `{name} 0 回`)
			continue
		end
		local text = `{name} {item.kaisu} 回・{item.heisu} 兵・計 {round(item.byo)} 秒`
		local saicho = item.saicho
		if saicho then
			text ..= `・最長 {round(saicho.byo)} 秒（{saicho.heisu} 兵・{saicho.butai}・{saicho.owari or "待機中"}）`
		end
		local imaSaicho = item.imaSaicho
		if item.ima > 0 and imaSaicho then
			text ..= `・待機中 {item.ima}（{item.imaHeisu} 兵・最長 {round(imaSaicho)} 秒）`
		else
			text ..= "・待機中 0"
		end
		table.insert(parts, text)
	end
	return table.concat(parts, "／")
end

return ZoenMachi
