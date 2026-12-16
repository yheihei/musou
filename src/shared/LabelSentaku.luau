--!strict
-- 拠点と秘計の地点（落石地点・大火計地域）の名札（ラベル）を、クライアントごとに選ぶ計算と、名札の文（#180）。
-- 名札はクライアントの LabelSentakuController が自分の画面にだけ出す。選ぶのも自分の画面の中だけで、ほかの人の名札は変えない。
-- 値は Config.luau の LabelSentaku 節にある。Roblox の API は使わない。
--
-- 選び方（choose）
-- - 候補は、カメラの前にあり、名札の中心が画面の中にあるもののうち、次のどれか
--   - 中にいる拠点。プレイヤーが範囲の中にいる拠点（敵軍の拠点なら攻略中、味方軍の拠点なら守っている最中）
--   - 注目の拠点。カメラの水平の向きから左右 FocusAngle 度以内にある拠点のうち、プレイヤーから一番近いもの
--     （中にいる拠点は除く）。NearDistance より遠い拠点が候補になるのは、注目の拠点のときだけ（いつも1つまで）
--   - 今使える秘計の地点。その地点を対象にする秘計を持ち込んでまだ使っておらず、地点が秘計の対象になる距離
--     （Hikei 節の TargetRange）の内にある落石地点と大火計地域（usable）。秘計に使えない地点（tsukaeru。誰も入れない
--     大火計地域（#124 の PM判断 2026-10-27 の暫定 C）と、岩が落ちている落石地点（#114 の PM判断 2026-10-27 11:46））は除く
--   - 近くのもの。プレイヤーから NearDistance 以内の拠点と秘計の地点（大火計地域は範囲の縁までの距離）
-- - 中にいる拠点、注目の拠点、今使える秘計の地点、近くのもの（近い順）の順に置き、置いた名札と画面の上で重なる名札は
--   出さない。出すのは拠点と秘計の地点の合計で MaxCount まで。注目の拠点を今使える秘計の地点と近くのものより先にするのは、
--   わざわざ向いた攻略先の名札が、秘計を使えるだけの地点や近くの名札に、件数と重なりで押し出されないように
--   （行き先が分からなくならないように。#180 の PM判断 10/19）
-- - カメラの小さな動きで点滅させないよう、切り替えに猶予を置く
--   - 出している名札は、距離が NearDistance + NearMargin まで、中心が画面の中にある間は候補に残す。
--     新しく出す名札は、中心が画面の縁から ScreenMargin 内側にあるときだけ出す
--   - 新しく出す名札は、置いた名札から OverlapMargin 離れていなければ出さない。出している名札は重なるまで残す
--   - 近い順は、出している名札を StickyDistance だけ近いとみなして並べる（注目の拠点を選ぶときも、今の注目を同じだけ近いとみなす）
--   - 注目は、ほかの拠点が FocusDelay 秒続けて一番になってから移す（注目の無いときも同じ）。
--     注目の拠点は、左右 FocusKeepAngle 度まで注目のまま
--   - 出す理由が無くなった名札も、HoldTime 秒は出したまま残す。中心が画面の中にあり、件数と重なりの決まりを守れる間だけ
--
-- 固定札（chooseKotei・chooseWithKotei。#180 の PM判断 10/19）
-- - 中にいる拠点を1つだけ選び、カメラの向きによらず画面の決まった位置の札（固定札）に、名札と同じ文（kyotenText）で出す。
--   カメラを動かしながら戦っても、攻略・防衛している拠点の所属と耐久を読めるように。置き場所は TouchLayout.luau が決め、
--   通常の固定札を置けない画面では、同じ文の省スペース版（#180 の PM判断 10/20）を試す。それも置けない画面では固定札を
--   出さない（中にいる拠点は今までどおりワールドの名札で出す）
-- - 中にいる拠点が2つ以上なら、範囲の中心に一番近いもの。出している拠点は KoteiStickyDistance だけ近いとみなし、
--   それでも同じなら出している拠点、それも同じなら拠点 ID の順（同じ位置で対象を揺らさない）
-- - 範囲を出ても、ほかの拠点の範囲の中にいなければ KoteiHoldTime 秒は残す（範囲の縁で出入りしても点滅させない）。
--   拠点が無くなったら（拠点の板を消したときなど）すぐ消す。倒れた間と戦闘の画面の外では、クライアントが状態ごと消す
-- - 固定札を出している間は、その拠点のワールドの名札を出さず、固定札を1件に数えて名札は MaxCount - 1 件までにする
--   （スマホの小さい画面では、ほかの名札も出さない。下の節）
-- - Config.luau の KoteiFuda と、窓口の SetKoteiFuda が書く Player の Attribute（KOTEI_ATTRIBUTE）で、固定札だけを止められる
--
-- スマホの小さい画面（sumahoDasu・sumahoKohoOf。SmallScreen.isSumaho。#119 の PM判断 2026-10-24 23:36）
-- - 本人がスマホの実機で、遠くの注目の拠点の名前と耐久の名札が戦場の中央の敵や進路を隠し、大火計地域の名札が秘計の枚に
--   重なると報告した。スマホの小さい画面では、中にいない拠点（注目の拠点・近くの拠点・出す理由が無くなった後の猶予）と、
--   秘計の地点（落石地点・大火計地域）のワールドの名札を出さない。注目の拠点も選ばない（候補から外すので、件数と重なりの
--   枠も使わない）。秘計の地点の名札は、1行目がいつも地点の名前で、地点は旗と枠が地面に示し、秘計は秘計の枚が名前を出すので、
--   重なる地域名として今使える地点の名札も出さない。地点の旗と枠・秘計の枚・発動の演出と効果（炎の範囲・岩）は残す
-- - 中にいる拠点は固定札1枚で分かるので、固定札を出している間はその拠点（と、ほかに中にいる拠点）のワールドの名札を重ねない。
--   固定札を出せないとき（置き場所の無い画面と、固定札を止めている間）だけ、今までどおり中にいる拠点の名札を出す
-- - 秘計の兵糧庫の札（HyorokoService が拠点の米俵の上に置く「兵糧庫」）も出さない（中にいる拠点なら固定札の状態の札、
--   外の拠点ならミニマップの金の縁で分かる（MinimapMoji.luau）。米俵は残す）
-- - スマホの小さい画面でないとき（タブレットと PC）は、今までと同じ
--
-- 名札の文（kyotenText・chitenText）
-- - 拠点は1行目に名前（名前の無い拠点は拠点 ID）、2行目に所属の軍と耐久、孤立していれば「孤立」
-- - 秘計の地点は1行目に役割（落石地点・大火計地域）を出す。何ができる地点かの説明は、今その秘計を使える地点（usable。
--   持ち込んでまだ使っておらず、地点が秘計の対象になる距離（Hikei 節の TargetRange）の内にある）だけ2行目に出す。
--   使えない地点の説明は役割の名前と同じことなので出さない（#182 の PM判断 10/21 06:57。持ち込んだ秘計の中身は出撃前の画面にある）。
--   近づいて使えるようになると名札が2行になり、使えることが分かる
-- - 地点 ID（R1・D1 など）と拠点 ID は、開発確認用（窓口の ShowLabelId）のときだけ1行目に添える

local Config = require("./Config")
local Gun = require("./Gun")
local Kyoten = require("./Kyoten")
local Mejirushi = require("./Mejirushi")
local Moji = require("./Moji")

export type Params = Config.LabelSentakuSection

-- 名札の種類。拠点・落石地点・大火計地域
export type Kind = "Kyoten" | "Rakuseki" | "Daikakei"

-- 名札を出す理由。中にいる拠点・注目の拠点・今使える秘計の地点・近くのもの・出す理由が無くなった後の猶予
export type Reason = "Inside" | "Focus" | "Usable" | "Near" | "Hold"

-- スマホの小さい画面で出すかを決める、ワールドの名札の種類（sumahoDasu）。名札の種類と、秘計の兵糧庫の札
export type WorldFuda = Kind | "Hyoroko"

-- 名札の候補1つ。位置と大きさは画面のピクセル（左上が 0, 0）
export type Candidate = {
	-- 名札を見分ける名前。種類をまたいで重ならないよう keyOf で作る
	key: string,
	kind: Kind,
	-- プレイヤーからの水平の距離（スタッド）。大火計地域は範囲の縁までの距離（中なら 0）
	distance: number,
	-- プレイヤーが範囲の中にいる拠点か（秘計の地点はいつも false）
	inside: boolean,
	-- 今使える秘計の地点か（usable。拠点はいつも false）
	usable: boolean,
	-- カメラの水平の向きと、カメラから名札への水平の向きの間の角度（度。yawAngle）
	angle: number,
	-- 名札がカメラの前にあるか
	front: boolean,
	-- 名札の中心の画面の位置と、名札の大きさ
	x: number,
	y: number,
	width: number,
	height: number,
}

-- クライアントごとの選び方の状態。newState で作り、choose に毎回同じ表を渡す
export type State = {
	-- 出している名札
	shown: { [string]: boolean },
	-- 出している名札のうち、出す理由が無くなった時刻
	lostAt: { [string]: number },
	-- 注目の拠点
	focus: string?,
	-- 注目を移そうとしている拠点と、一番になった時刻
	pending: string?,
	pendingAt: number,
}

export type Selected = {
	key: string,
	reason: Reason,
}

export type Result = {
	-- 出す名札（置いた順）
	selected: { Selected },
	-- 注目の拠点（重なりで名札を出せなくても入れる）。無ければ nil
	focus: string?,
}

-- 拠点の名札に出す、拠点の今の様子
export type KyotenInfo = {
	id: string,
	-- 拠点の名前（Haichi.luau の name）。無ければ拠点 ID を出す
	name: string?,
	gun: Gun.Gun,
	-- 今の耐久（端数を含む）と耐久の上限
	taikyu: number,
	maxTaikyu: number,
	koritsu: boolean,
	-- 閉じた拠点か（配置の tojiru。拠点の Attribute の Tojita）。省くと開いている
	tojita: boolean?,
}

-- 固定札の候補。拠点の板を出している間の拠点ごとに1つ
export type KoteiKoho = {
	-- 拠点 ID
	id: string,
	-- プレイヤーから範囲の中心までの水平の距離（スタッド）
	distance: number,
	-- プレイヤーが範囲の中にいるか（insideKyoten）
	inside: boolean,
}

-- クライアントごとの固定札の選び方の状態。newKoteiState で作り、chooseKotei に毎回同じ表を渡す
export type KoteiState = {
	-- 固定札に出している拠点 ID
	current: string?,
	-- 出している拠点の範囲を出た時刻（範囲の中にいる間は nil）
	lostAt: number?,
}

local LabelSentaku = {}

-- 窓口の ShowLabelId が書く Player の Attribute。true なら名札に拠点 ID と地点 ID を添える（開発確認用）
LabelSentaku.ID_ATTRIBUTE = "LabelId"
-- クライアントが選んだ名札（describe）と注目の拠点を書く LocalPlayer の Attribute。確認用で、サーバーへは複製しない
LabelSentaku.RESULT_ATTRIBUTE = "LabelSentaku"
LabelSentaku.FOCUS_ATTRIBUTE = "LabelSentakuFocus"
-- 窓口の SetKoteiFuda が書く Player の Attribute。true か false なら、Config.luau の KoteiFuda の代わりに使う（確認用）。
-- KOTEI_COMPACT_VALUE なら固定札を出し、どの画面でも省スペース版の形にする（置き場所は変えない。形と文の収まりを見る用）
LabelSentaku.KOTEI_ATTRIBUTE = "KoteiFuda"
LabelSentaku.KOTEI_COMPACT_VALUE = "compact"
-- クライアントが、固定札に出している拠点 ID（出していなければ空）と、固定札の置き場所（TouchLayout の候補の名前。
-- 置けない画面なら KOTEI_BASHO_NONE、固定札を止めていれば KOTEI_BASHO_OFF）と、その画面の固定札が省スペース版か
-- （true か false）を書く LocalPlayer の Attribute。確認用で、サーバーへは複製しない
LabelSentaku.KOTEI_RESULT_ATTRIBUTE = "LabelSentakuKotei"
LabelSentaku.KOTEI_BASHO_ATTRIBUTE = "LabelSentakuKoteiBasho"
LabelSentaku.KOTEI_COMPACT_ATTRIBUTE = "LabelSentakuKoteiCompact"
LabelSentaku.KOTEI_BASHO_NONE = "None"
LabelSentaku.KOTEI_BASHO_OFF = "Off"

-- 理由ごとの優先（小さいほど先に置く）
local TIER: { [Reason]: number } = { Inside = 1, Focus = 2, Usable = 3, Near = 4, Hold = 5 }

-- 所属の軍の書き方（文は文字の表にあり、読むたびに今の言語で引く。#392）
local GUN_NAMES: { [Gun.Gun]: string } = Moji.hyoOf({
	Mikatagun = "KoteiFuda.Gun.Mikatagun",
	Tekigun = "KoteiFuda.Gun.Tekigun",
}) :: any

-- 秘計の地点の役割と、何ができる地点かの説明（文字の表のキー）。hikei はその地点を対象にする秘計
type ChitenDef = { role: string, setsumei: string, hikei: string }

local CHITEN: { [Kind]: ChitenDef } = {
	-- 落石の説明は「道を塞ぎ、敵の兵站を切る」を基準にする（#114 の PM判断 2026-10-24 15:45。前の「落石で敵の道を塞げる」は、
	-- 岩が自軍も止めるのに自軍は通れるように読めた）
	Rakuseki = { role = "Label.Rakuseki.Title", setsumei = "Label.Rakuseki.Detail", hikei = "Rakuseki" },
	Daikakei = { role = "Label.Daikakei.Title", setsumei = "Label.Daikakei.Detail", hikei = "Daikakei" },
}

LabelSentaku.chitenKinds = { "Rakuseki", "Daikakei" } :: { Kind }

type Rect = { left: number, top: number, right: number, bottom: number }

type Ranked = {
	candidate: Candidate,
	reason: Reason,
	-- 近い順に並べるときの距離（出している名札は StickyDistance だけ近いとみなす）
	order: number,
}

function LabelSentaku.newState(): State
	return { shown = {}, lostAt = {}, focus = nil, pending = nil, pendingAt = 0 }
end

-- 名札を見分ける名前（「種類/ID」）
function LabelSentaku.keyOf(kind: Kind, id: string): string
	return `{kind}/{id}`
end

-- 注目の拠点の ID を、中にいる拠点（kotei。chooseKotei の結果）、カメラの向きの先の拠点（focus。choose の結果の名札の key）の順に
-- 並べる。ミニマップの文字を絞る画面の札と輪に使う（MinimapMoji.luau）。スマホの小さい画面は focus を選ばないので kotei だけ
function LabelSentaku.chumokuKyotenOf(kotei: string?, focus: string?): { string }
	local list: { string } = {}
	if kotei then
		table.insert(list, kotei)
	end
	local prefix = LabelSentaku.keyOf("Kyoten", "")
	if focus and string.sub(focus, 1, #prefix) == prefix and #focus > #prefix then
		local id = string.sub(focus, #prefix + 1)
		if id ~= kotei then
			table.insert(list, id)
		end
	end
	return list
end

-- カメラの水平の向き (lookX, lookZ) と、カメラの位置 (fromX, fromZ) から (toX, toZ) への水平の向きの間の角度
-- （度、0〜180）。どちらかの向きが決まらなければ 180（注目にしない）
function LabelSentaku.yawAngle(
	fromX: number,
	fromZ: number,
	lookX: number,
	lookZ: number,
	toX: number,
	toZ: number
): number
	local lookLength = math.sqrt(lookX * lookX + lookZ * lookZ)
	local dx, dz = toX - fromX, toZ - fromZ
	local length = math.sqrt(dx * dx + dz * dz)
	if lookLength < 1e-6 or length < 1e-6 then
		return 180
	end
	local cos = (lookX * dx + lookZ * dz) / (lookLength * length)
	return math.deg(math.acos(math.clamp(cos, -1, 1)))
end

-- (x, z) が拠点の範囲の中か（水平だけを見る。縁の上は中に含める）。centerX・centerZ は範囲の中心、
-- sizeX・sizeZ は範囲の大きさ、yaw は範囲の向き（北から時計回りの度。拠点の Attribute の Yaw）
function LabelSentaku.insideKyoten(
	x: number,
	z: number,
	centerX: number,
	centerZ: number,
	sizeX: number,
	sizeZ: number,
	yaw: number
): boolean
	local angle = math.rad(yaw)
	-- 範囲の前の向き。北は z の -、東は x の +。右は前を時計回りに 90 度回した向き
	local lookX, lookZ = math.sin(angle), -math.cos(angle)
	local dx, dz = x - centerX, z - centerZ
	local localX = dx * -lookZ + dz * lookX
	local localZ = -(dx * lookX + dz * lookZ)
	return Mejirushi.insideBounds(localX, localZ, sizeX, sizeZ)
end

local function rectOf(candidate: Candidate): Rect
	local halfWidth, halfHeight = candidate.width / 2, candidate.height / 2
	return {
		left = candidate.x - halfWidth,
		top = candidate.y - halfHeight,
		right = candidate.x + halfWidth,
		bottom = candidate.y + halfHeight,
	}
end

-- 2つの名札の間が gap より狭いか（gap が 0 なら重なるときだけ。辺が接するだけなら重ならない）
local function tooClose(a: Rect, b: Rect, gap: number): boolean
	return a.left < b.right + gap and b.left < a.right + gap and a.top < b.bottom + gap and b.top < a.bottom + gap
end

-- 注目の拠点を選ぶときに、a を b より先にするか。プレイヤーに近い方（今の注目は StickyDistance だけ近いとみなす）、
-- 同じなら角度の小さい方、それも同じなら名前の順
local function focusBefore(a: Candidate, b: Candidate, state: State, p: Params): boolean
	local da = a.distance - (if a.key == state.focus then p.StickyDistance else 0)
	local db = b.distance - (if b.key == state.focus then p.StickyDistance else 0)
	if da ~= db then
		return da < db
	end
	if a.angle ~= b.angle then
		return a.angle < b.angle
	end
	return a.key < b.key
end

-- 注目の拠点を決め直す。左右 FocusAngle 度（今の注目の拠点は FocusKeepAngle 度）以内の、中にいない拠点のうち
-- プレイヤーに一番近いものを一番とし、一番が今の注目と違えば、FocusDelay 秒続けて一番だったときに移す。
-- 移すまでの間に今の注目が角度から外れたら、注目を無くす
local function updateFocus(visible: { [string]: Candidate }, state: State, now: number, p: Params)
	local best: Candidate? = nil
	for key, candidate in visible do
		if candidate.kind ~= "Kyoten" or candidate.inside then
			continue
		end
		local limit = if key == state.focus then p.FocusKeepAngle else p.FocusAngle
		if candidate.angle > limit then
			continue
		end
		if best == nil or focusBefore(candidate, best, state, p) then
			best = candidate
		end
	end
	if best == nil then
		state.focus = nil
		state.pending = nil
		return
	end
	if best.key == state.focus then
		state.pending = nil
		return
	end
	if state.pending ~= best.key then
		state.pending = best.key
		state.pendingAt = now
	end
	if now - state.pendingAt >= p.FocusDelay then
		state.focus = best.key
		state.pending = nil
		return
	end
	local current = if state.focus then visible[state.focus] else nil
	if not current or current.inside or current.angle > p.FocusKeepAngle then
		state.focus = nil
	end
end

local function rankBefore(a: Ranked, b: Ranked): boolean
	if TIER[a.reason] ~= TIER[b.reason] then
		return TIER[a.reason] < TIER[b.reason]
	end
	if a.order ~= b.order then
		return a.order < b.order
	end
	return a.candidate.key < b.candidate.key
end

-- 出す名札を選ぶ。candidates は今の候補、screenWidth・screenHeight は画面の大きさ（ピクセル）、
-- state はこのクライアントの選び方の状態（書き換える）、now は今の時刻（秒）
function LabelSentaku.choose(
	candidates: { Candidate },
	screenWidth: number,
	screenHeight: number,
	state: State,
	now: number,
	params: Params?
): Result
	local p = params or Config.LabelSentaku
	local margin = math.clamp(p.ScreenMargin, 0, math.max(math.min(screenWidth, screenHeight) / 2, 0))

	-- カメラの前にあり、中心が画面の中にある候補。出している名札は画面の縁まで、新しく出す名札は縁から margin 内側まで
	local visible: { [string]: Candidate } = {}
	for _, candidate in candidates do
		local inset = if state.shown[candidate.key] then 0 else margin
		if
			candidate.front
			and candidate.x >= inset
			and candidate.x <= screenWidth - inset
			and candidate.y >= inset
			and candidate.y <= screenHeight - inset
		then
			visible[candidate.key] = candidate
		end
	end

	updateFocus(visible, state, now, p)

	local function orderOf(candidate: Candidate): number
		return candidate.distance - (if state.shown[candidate.key] then p.StickyDistance else 0)
	end

	local ranked: { Ranked } = {}
	for key, candidate in visible do
		local reason: Reason? = nil
		if candidate.kind == "Kyoten" and candidate.inside then
			reason = "Inside"
		elseif key == state.focus then
			reason = "Focus"
		elseif candidate.kind ~= "Kyoten" and candidate.usable then
			reason = "Usable"
		elseif candidate.distance <= p.NearDistance + (if state.shown[key] then p.NearMargin else 0) then
			reason = "Near"
		end
		if reason then
			table.insert(ranked, { candidate = candidate, reason = reason, order = orderOf(candidate) })
		end
	end
	table.sort(ranked, rankBefore)

	local placed: { Rect } = {}
	local selected: { Selected } = {}
	local chosen: { [string]: boolean } = {}
	-- 件数と重なりの決まりを守れれば置く。gap は置いた名札から離す幅
	local function place(candidate: Candidate, reason: Reason, gap: number)
		if #selected >= p.MaxCount then
			return
		end
		local rect = rectOf(candidate)
		for _, other in placed do
			if tooClose(rect, other, gap) then
				return
			end
		end
		table.insert(placed, rect)
		table.insert(selected, { key = candidate.key, reason = reason })
		chosen[candidate.key] = true
	end

	for _, item in ranked do
		local key = item.candidate.key
		place(item.candidate, item.reason, if state.shown[key] then 0 else p.OverlapMargin)
	end

	-- 出していて今回置けなかった名札を、出す理由が無くなってから HoldTime 秒の間は残す（画面の中にあるものだけ）
	local held: { Ranked } = {}
	for key in state.shown do
		local candidate = visible[key]
		if chosen[key] or not candidate then
			continue
		end
		local lostAt = state.lostAt[key] or now
		if now - lostAt < p.HoldTime then
			table.insert(held, { candidate = candidate, reason = "Hold", order = orderOf(candidate) })
		end
	end
	table.sort(held, rankBefore)
	for _, item in held do
		place(item.candidate, "Hold", 0)
	end

	local shown: { [string]: boolean } = {}
	local lostAt: { [string]: number } = {}
	for _, item in selected do
		shown[item.key] = true
		if item.reason == "Hold" then
			lostAt[item.key] = state.lostAt[item.key] or now
		end
	end
	state.shown = shown
	state.lostAt = lostAt
	return { selected = selected, focus = state.focus }
end

-- 固定札を出している間の名札の選び方。kotei は固定札に出している拠点の名札の名前（keyOf("Kyoten", 拠点 ID)）。
-- その拠点の名札は候補から外し、固定札を1件に数えて、名札は MaxCount - 1 件までにする（固定札と合わせて MaxCount 件まで）。
-- kotei が nil なら choose と同じ
function LabelSentaku.chooseWithKotei(
	candidates: { Candidate },
	screenWidth: number,
	screenHeight: number,
	state: State,
	now: number,
	kotei: string?,
	params: Params?
): Result
	local p = params or Config.LabelSentaku
	if not kotei then
		return LabelSentaku.choose(candidates, screenWidth, screenHeight, state, now, p)
	end
	local rest: { Candidate } = {}
	for _, candidate in candidates do
		if candidate.key ~= kotei then
			table.insert(rest, candidate)
		end
	end
	local reduced = table.clone(p)
	reduced.MaxCount = math.max(p.MaxCount - 1, 0)
	return LabelSentaku.choose(rest, screenWidth, screenHeight, state, now, reduced)
end

-- スマホの小さい画面（sumaho。SmallScreen.isSumaho）で、ワールドの名札を出してよいか（#119 の PM判断 2026-10-24 23:36）。
-- inside は中にいる拠点の名札か、kotei は固定札を出しているか。スマホの小さい画面では、固定札を出せないときの中にいる拠点の
-- 名札だけを出す。スマホの小さい画面でなければいつも出してよい（今までと同じ）
function LabelSentaku.sumahoDasu(shurui: WorldFuda, inside: boolean, kotei: boolean, sumaho: boolean): boolean
	if not sumaho then
		return true
	end
	return shurui == "Kyoten" and inside and not kotei
end

-- スマホの小さい画面で、名札の候補から出さない名札（sumahoDasu）を除く。choose・chooseWithKotei に渡す前に除くので、
-- 除いた名札は注目の拠点にならず、猶予でも残らず（切り替えたら次の選び直しで消える）、件数と重なりの枠も使わない。
-- kotei は固定札を出しているか。スマホの小さい画面でなければ candidates をそのまま返す
function LabelSentaku.sumahoKohoOf(candidates: { Candidate }, kotei: boolean, sumaho: boolean): { Candidate }
	if not sumaho then
		return candidates
	end
	local result: { Candidate } = {}
	for _, candidate in candidates do
		if LabelSentaku.sumahoDasu(candidate.kind, candidate.inside, kotei, true) then
			table.insert(result, candidate)
		end
	end
	return result
end

function LabelSentaku.newKoteiState(): KoteiState
	return { current = nil, lostAt = nil }
end

-- 固定札を出すか。override は窓口の SetKoteiFuda が書いた Player の Attribute（true か false でなければ、Config.luau の KoteiFuda）。
-- 省スペース版の形にする値（KOTEI_COMPACT_VALUE）も、出すとみなす
function LabelSentaku.koteiEnabled(override: unknown, params: Params?): boolean
	if type(override) == "boolean" then
		return override
	end
	if override == LabelSentaku.KOTEI_COMPACT_VALUE then
		return true
	end
	local p = params or Config.LabelSentaku
	return p.KoteiFuda
end

-- どの画面でも、固定札を省スペース版の形にするか（窓口の SetKoteiFuda の compact。確認用）。置き場所は変えない
function LabelSentaku.koteiCompactForced(override: unknown): boolean
	return override == LabelSentaku.KOTEI_COMPACT_VALUE
end

-- 固定札に出す拠点を選ぶときに、a を b より先にするか。範囲の中心に近い方（出している拠点は KoteiStickyDistance だけ
-- 近いとみなす）、同じなら出している拠点、それも同じなら拠点 ID の順
local function koteiBefore(a: KoteiKoho, b: KoteiKoho, state: KoteiState, p: Params): boolean
	local da = a.distance - (if a.id == state.current then p.KoteiStickyDistance else 0)
	local db = b.distance - (if b.id == state.current then p.KoteiStickyDistance else 0)
	if da ~= db then
		return da < db
	end
	if (a.id == state.current) ~= (b.id == state.current) then
		return a.id == state.current
	end
	return a.id < b.id
end

-- 固定札に出す拠点 ID を選ぶ。kohoList は拠点の板を出している間の拠点（出していなければ空）、state はこのクライアントの
-- 固定札の状態（書き換える）、now は今の時刻（秒）。中にいる拠点のうち範囲の中心に一番近いものを選び、中にいる拠点が
-- 無ければ、出していた拠点を範囲を出てから KoteiHoldTime 秒だけ残す。kohoList から消えた拠点はすぐ外す。無ければ nil
function LabelSentaku.chooseKotei(kohoList: { KoteiKoho }, state: KoteiState, now: number, params: Params?): string?
	local p = params or Config.LabelSentaku
	local best: KoteiKoho? = nil
	local listed = false
	for _, koho in kohoList do
		if koho.id == state.current then
			listed = true
		end
		if koho.inside and (best == nil or koteiBefore(koho, best, state, p)) then
			best = koho
		end
	end
	if best then
		state.current = best.id
		state.lostAt = nil
		return best.id
	end
	local current = state.current
	if current and listed then
		local lostAt = state.lostAt or now
		state.lostAt = lostAt
		if now - lostAt < p.KoteiHoldTime then
			return current
		end
	end
	state.current = nil
	state.lostAt = nil
	return nil
end

-- 拠点の名札の名前（ReplicatedStorage.Kyoten の拠点の Attribute の DisplayName。サーバーは名前の符号で書く。#392）を、今の言語の
-- 名前で読む。名前が無ければ拠点 ID。知らせ（拠点制圧・拠点の危機）に名前を差し込む所は、これで読む
function LabelSentaku.kyotenNameOf(attribute: unknown, id: string): string
	local name = Moji.tokuMoshi(attribute)
	return if name and name ~= "" then name else id
end

-- 拠点の名札の文。1行目は名前（名前の無い拠点は拠点 ID）、2行目は所属の軍と耐久（端数は切り上げる）、
-- 孤立していれば「孤立」を足す。showId なら1行目に拠点 ID を添える
function LabelSentaku.kyotenText(info: KyotenInfo, showId: boolean): (string, string)
	local title = info.id
	-- 名前（サーバーが符号で書いた名前も）は今の言語で出す（#392）
	local name = if info.name then Moji.toku(info.name) else nil
	if name and name ~= "" then
		title = if showId then `{name} {info.id}` else name
	end
	local parts = LabelSentaku.kyotenDetailParts(info)
	local vars = {
		gun = parts.gun,
		midashi = parts.taikyuMidashi,
		taikyu = parts.taikyu,
		taikyuMax = parts.maxTaikyu,
		koritsu = parts.koritsuMoji,
	}
	return title, Moji.get(if parts.koritsu then "Label.Kyoten.DetailKoritsu" else "Label.Kyoten.Detail", vars)
end

-- 拠点の名札の2行目を、強弱を付けて書き分けるための部分（固定札の RichText。#182 の PM判断 2026-10-22 朝で見比べた
-- A「墨斬り」の固定札にそろえ、軍の名前と「耐久」と上限と今の耐久を別の色にする）。つなげると kyotenText の2行目と同じ文
export type KyotenDetailParts = {
	gun: string,
	taikyuMidashi: string,
	taikyu: string,
	maxTaikyu: string,
	koritsu: boolean,
	koritsuMoji: string,
	tojita: boolean,
	tojitaMoji: string,
}

function LabelSentaku.kyotenDetailParts(info: KyotenInfo): KyotenDetailParts
	return {
		gun = GUN_NAMES[info.gun],
		taikyuMidashi = Moji.get("Label.Kyoten.Taikyu"),
		taikyu = tostring(Kyoten.displayTaikyu(info.taikyu)),
		maxTaikyu = tostring(info.maxTaikyu),
		koritsu = info.koritsu,
		koritsuMoji = Moji.get("KoteiFuda.Jotai.Koritsu"),
		tojita = info.tojita == true,
		tojitaMoji = Moji.get("KoteiFuda.Jotai.Tojita"),
	}
end

-- 中にいる拠点の固定札の耐久のゲージの長さの割合（0〜1。#182 の PM判断 10/21 20:52 の「固定札は陣営の左帯＋名前＋耐久ゲージ/
-- 実数」）。2行目の数（Kyoten.displayTaikyu。端数は切り上げる）と同じ値で数え、数が上限なら満ちる。上限が 0 以下なら 0
function LabelSentaku.taikyuWariaiOf(taikyu: number, maxTaikyu: number): number
	if maxTaikyu <= 0 then
		return 0
	end
	return math.clamp(Kyoten.displayTaikyu(taikyu) / maxTaikyu, 0, 1)
end

-- 秘計の地点の名札の文。1行目は役割、2行目は何ができる地点かの説明（今その秘計を使える地点 usable のときだけ。
-- 出さなければ nil）。showId なら1行目に地点 ID を添える。秘計の地点でない種類は、地点 ID だけを返す
function LabelSentaku.chitenText(kind: Kind, id: string, usable: boolean, showId: boolean): (string, string?)
	local definition = CHITEN[kind]
	if not definition then
		return id, nil
	end
	local role = Moji.get(definition.role)
	local title = if showId then `{role} {id}` else role
	return title, if usable then Moji.get(definition.setsumei) else nil
end

-- 秘計の地点を対象にする秘計を、持ち込んでいてまだ使っていないか。mochikomi と used は秘計 ID の一覧
function LabelSentaku.holds(kind: Kind, mochikomi: { string }, used: { string }): boolean
	local definition = CHITEN[kind]
	return definition ~= nil
		and table.find(mochikomi, definition.hikei) ~= nil
		and table.find(used, definition.hikei) == nil
end

-- 秘計の地点が、今その秘計に使える地点か（usable に渡す）。hairenai と iwa は地点 ID の集合で、大火計地域は hairenai だけを、
-- 落石地点は iwa だけを見る。
-- - hairenai は、道の障壁の通れる範囲と重ならない（誰も入れない）大火計地域。大火計が対象に選ばない（#124 の PM判断
--   2026-10-27 の暫定 C）
-- - iwa は、岩が落ちている落石地点（試合の終わりまで残す岩も）。岩のある地点には重ねて落とせず、AlreadyActive で断られる
--   （#114 の PM判断 2026-10-27 11:46）。岩が消えたら使える地点に戻る
function LabelSentaku.tsukaeru(
	kind: Kind,
	id: string,
	hairenai: { [string]: boolean },
	iwa: { [string]: boolean }
): boolean
	if kind == "Daikakei" then
		return not hairenai[id]
	elseif kind == "Rakuseki" then
		return not iwa[id]
	end
	return true
end

-- 秘計の地点の、秘計の対象になる距離（Config.luau の Hikei 節の TargetRange）。秘計の地点でなければ nil
local function rangeOf(kind: Kind): number?
	local definition = CHITEN[kind]
	return if definition then Config.Hikei.TargetRange[definition.hikei] else nil
end

-- 今使える秘計の地点か。その地点を対象にする秘計を持ち込んでまだ使っておらず（held）、地点までの距離が
-- 秘計の対象になる距離以内のとき。名札の説明もこのときだけ出す（chitenText）。
-- tsukaeru が false の地点（秘計に使えない地点。誰も入れない大火計地域と、岩が落ちている落石地点。LabelSentaku.tsukaeru）は
-- 使える地点にしない。省くと使える
function LabelSentaku.usable(kind: Kind, distance: number, held: boolean, tsukaeru: boolean?): boolean
	local range = rangeOf(kind)
	return held and tsukaeru ~= false and range ~= nil and distance <= range
end

-- 選んだ名札を「名前:理由」のカンマ区切りにする（確認用に LocalPlayer の Attribute に書く）
function LabelSentaku.describe(result: Result): string
	local parts = {}
	for _, item in result.selected do
		table.insert(parts, `{item.key}:{item.reason}`)
	end
	return table.concat(parts, ",")
end

return LabelSentaku
