--!strict
-- 敵軍の上忍と首領の個体のガード（#108 の PM判断 2026-11-04 20:48、本人「敵もガード」「上忍 < 名前あり武将 < 首領」「下忍はガードしない」）。
-- 構えを出し入れするのは JoninKotaiService で、ここは階級・機会・抽選・構えの時刻・防ぐかの判断だけを決める。
-- 数値は Config.luau の TekiGuard 節。時刻は引数で受け取り、Roblox の API は使わない。下忍はガードしない。
-- 味方軍の名前のある将と付いてくる人物も同じ決まりで構え、防いだら反撃する（2026-12-15 の本人の依頼。率は Ritsu の Mikata）。
--
-- - 階級は名前の文字列で決めない。役目（首領か）と、人物の定義（Characters.namaeAriKa。名前の無い役と試験用の NPC でない）で決める。
--   開始率は一般 < 名前あり = 首領（#108 の PM判断 2026-11-04 22:45、本人「アトザのガード比率が良く、カルマとアウンも同程度に」。
--   2026-12-15 の本人「伊賀1,2,3,4 共通の仕様として、ネームドの武将は伊賀1のアトザぐらいしっかりガード」で、表の 3 人から名前のある将の全員へ）
-- - 抽選は、目視できる攻撃の機会（プレイヤーの攻撃の段の開始）ごとに1回。毎フレームや1命中ごとに引き直さない。届く距離の中で、
--   相手が自分の正面にいて、相手の攻撃がこちらへ向いているときだけ機会になる。外れたらその機会では構えない
-- - 当たったら、反応の猶予（Hanno 秒）の後に構え、当たりが来なければ Keizoku 秒で解く。一度構えたら後の段では引かない。防いだら残りを
--   Iji 秒まで延ばし、始めてから Joshi 秒で打ち切る（#108 の PM判断 2026-11-04 22:45。連打で無限に延ばさない）。解いてから Kankaku 秒は引かない。
--   1 回でも防いでいたら、解いた後に反撃する（hangekiSuru。棒立ちにしない。チャージの型は Charge の表で、chargeOf が選ぶ。固有の無双を出すかははめの見張り）。
--   反撃を決めてから次の判断まで Tsunagi 秒は構えたままで（tsunagu）、1 回の構えは最大 Joshi + Tsunagi 秒（saidaiByo。#108 の PM判断 2026-11-05 07:30）。
--   構えられないとき（型の最中・後隙・のけぞり・ダウン・はめの用意など）に構えないのは呼ぶ側が見る
-- - 構えの間に正面（Kakudo 度。Guard.isFront）から来た、防げる種類の当たり（Fusegu。奥義と秘計は防がない案）を防ぐ。
--   移動しても次の当たりは今の位置と向きで測り直す。正面以外は今までどおり被弾する
-- - 関数は状態を書き換えず、新しい状態を返す

local Characters = require("./Characters")
local Config = require("./Config")
local Guard = require("./Guard")

export type Params = Config.TekiGuardSection

-- 階級。Ippan は一般の上忍、Namae は名前あり武将、Shuryo は首領
export type Kaikyu = "Ippan" | "Namae" | "Shuryo"

-- 抽選の結果。Ataru は構える予定にした、Hazure はこの機会では構えない、Mada は構えの途中か間隔の中で引かなかった
export type Kuji = "Ataru" | "Hazure" | "Mada"

export type Jotai = {
	-- 反応の猶予の間なら、構える時刻
	yoteiAt: number?,
	-- 構えの間なら、始めた時刻と解く時刻と、防いでも延ばせない上限の時刻
	kamaeAt: number?,
	kamaeMade: number?,
	kamaeJoshi: number?,
	-- 今の構えで防いだ当たりの数（反撃するかを決める）
	fuseida: number,
	-- 次に引ける時刻
	tsugiAt: number,
}

local TekiGuard = {}

function TekiGuard.new(): Jotai
	return { yoteiAt = nil, kamaeAt = nil, kamaeMade = nil, kamaeJoshi = nil, fuseida = 0, tsugiAt = -math.huge }
end

-- キャラクター id の階級。shuryo は役目（首領か）
function TekiGuard.kaikyuOf(_params: Params, id: string, shuryo: boolean): Kaikyu
	if shuryo then
		return "Shuryo"
	end
	return if Characters.namaeAriKa(id) then "Namae" else "Ippan"
end

-- 種類 kogeki（Attack・ChargeKogeki・GuardCounter・Ougi・Hikei）の当たりを防げるか。種類の無い当たり（毒・データの戦い・下忍の斬り）は防がない。
-- 下忍の斬りを、プレイヤーはガードできる（Damage.isGuarded）が、将と付いてくる人物はガードしない。この差は残す
-- （PM の仮の判断 2026-12-01 #226。「下忍の斬りで将を止めない」（#99 の PM判断 2026-10-30）と同じ向き）
function TekiGuard.fusegeru(params: Params, kogeki: string?): boolean
	return kogeki ~= nil and params.Fusegu[kogeki] == true
end

-- 攻撃の段 timeline の届く距離（判定の形の一番遠い所に前進量を足す）。判定が無ければ 0
function TekiGuard.todokuOf(timeline: Config.ActionTimeline): number
	local far = 0
	for _, hit in timeline.Hits or {} do
		local shape = hit.Shape
		far = math.max(far, shape.Range or 0, shape.Radius or 0, shape.Length or 0)
	end
	return if far > 0 then far + timeline.Advance else 0
end

-- 目視できる攻撃の機会か。position と facing は受ける側の位置と向き、aite と aiteMuki は攻撃する相手の位置と攻撃の向き、todoku は届く距離
function TekiGuard.kikai(
	params: Params,
	position: vector,
	facing: vector,
	aite: vector,
	aiteMuki: vector,
	todoku: number
): boolean
	local dx, dz = aite.x - position.x, aite.z - position.z
	if dx * dx + dz * dz > todoku * todoku then
		return false
	end
	return Guard.isFront(position, facing, aite, params.Kakudo)
		and Guard.isFront(aite, aiteMuki, position, params.MukiKakudo)
end

-- 相手（位置 aite・攻撃の向き aiteMuki）が始めた攻撃の段 timeline が、受ける側の体（位置 position・向き facing・水平の半径
-- radius）のガードを引く機会か。届く距離（段の届く距離 + 体の半径 + TodokuYoyu。TodokuJoshi まで）の中で向き合っていて（kikai）、
-- 2 点の間を見通せる（mitooshi。壁や岩の向こうの相手には構えない）ときだけ機会になる。将の個体も付いてくる人物も、
-- 構える体はここで機会を決める（#215。前は人物の側だけ見通しを見ていなかった）
function TekiGuard.hikuKikai(
	params: Params,
	position: vector,
	facing: vector,
	radius: number,
	aite: vector,
	aiteMuki: vector,
	timeline: Config.ActionTimeline,
	mitooshi: (ax: number, az: number, bx: number, bz: number) -> boolean
): boolean
	local todoku = math.min(TekiGuard.todokuOf(timeline) + radius + params.TodokuYoyu, params.TodokuJoshi)
	return TekiGuard.kikai(params, position, facing, aite, aiteMuki, todoku)
		and mitooshi(position.x, position.z, aite.x, aite.z)
end

-- 構えの間か
function TekiGuard.kamaeChu(jotai: Jotai, now: number): boolean
	local made = jotai.kamaeMade
	return made ~= nil and now < made
end

-- 反応の猶予の間か、解くまでの構えの間か（型を選ばず、歩かない。解く時刻を過ぎても、解いて反撃を決めるまでは動かない）
function TekiGuard.ugokanai(jotai: Jotai): boolean
	return jotai.yoteiAt ~= nil or jotai.kamaeMade ~= nil
end

-- はめの見張りが、防いだ数で用意を始めるのを待つか。反応の猶予の間と構えの間は待つ。解いて反撃へ進むと決めた後（hangeki。次の判断までは構えたまま）は待たない
-- （待つと、条件を満たしていても固有の無双より先にチャージの型が出る。#108）
function TekiGuard.hamariWoMatsu(jotai: Jotai, hangeki: boolean?): boolean
	return TekiGuard.ugokanai(jotai) and not hangeki
end

-- 時刻 now の機会に、開始率 ritsu で引く。roll は 0 以上 1 未満の乱数
function TekiGuard.hiku(jotai: Jotai, now: number, ritsu: number, roll: number, hanno: number): (Jotai, Kuji)
	if TekiGuard.ugokanai(jotai) or now < jotai.tsugiAt then
		return jotai, "Mada"
	end
	if roll >= ritsu then
		return jotai, "Hazure"
	end
	local tsugi = table.clone(jotai)
	tsugi.yoteiAt = now + hanno
	return tsugi, "Ataru"
end

-- 時刻 now に byo 秒の構えを始めた状態。防いでも始めてから joshi 秒（byo が長ければ byo 秒）より先へは延ばさない
function TekiGuard.kamaeru(jotai: Jotai, now: number, byo: number, joshi: number): Jotai
	local tsugi = table.clone(jotai)
	tsugi.yoteiAt = nil
	tsugi.kamaeAt = now
	tsugi.kamaeMade = now + byo
	tsugi.kamaeJoshi = now + math.max(byo, joshi)
	tsugi.fuseida = 0
	return tsugi
end

-- 時刻 now に構えの正面で当たりを防いだ状態。防いだ数を足し、残りを iji 秒まで延ばす（上限まで。短くはしない）
function TekiGuard.uketa(jotai: Jotai, now: number, iji: number): Jotai
	local made, joshi = jotai.kamaeMade, jotai.kamaeJoshi
	if not made or not joshi then
		return jotai
	end
	local tsugi = table.clone(jotai)
	tsugi.fuseida += 1
	tsugi.kamaeMade = math.max(made, math.min(now + iji, joshi))
	return tsugi
end

-- 今の構えを解くときに反撃するか（1 回でも防いでいたら）
function TekiGuard.hangekiSuru(jotai: Jotai): boolean
	return jotai.fuseida > 0
end

-- 時刻 at に解いて反撃すると決めた後、次の判断まで tsunagi 秒だけ構えたままにする状態（解いた直後の 1 発で反撃が消えないように）。防いでもこの期限は延びない
function TekiGuard.tsunagu(jotai: Jotai, at: number, tsunagi: number): Jotai
	local tsugi = table.clone(jotai)
	tsugi.kamaeMade = at + tsunagi
	tsugi.kamaeJoshi = at + tsunagi
	return tsugi
end

-- 1 回の構えが正面を防ぐ一番長い秒。防いで延ばせる上限 Joshi に、反撃へ渡す Tsunagi を足す（#108 の PM判断 2026-11-05 07:30）
function TekiGuard.saidaiByo(params: Params): number
	return params.Joshi + params.Tsunagi
end

-- 型の一覧 entries のうち、反撃に使うチャージの型（Config の Charge の表）
function TekiGuard.chargeOf<T>(params: Params, entries: { T & { id: string } }): { T & { id: string } }
	local list = {}
	for _, entry in entries do
		if params.Charge[entry.id] then
			table.insert(list, entry)
		end
	end
	return list
end

-- 時刻 now に構えを解いた状態。構えていたら kankaku 秒は引かない（反応の猶予の間に解いたら間隔を空けない）
function TekiGuard.yameru(jotai: Jotai, now: number, kankaku: number): Jotai
	local tsugi = table.clone(jotai)
	if tsugi.kamaeMade ~= nil then
		tsugi.tsugiAt = now + kankaku
	end
	tsugi.yoteiAt = nil
	tsugi.kamaeAt = nil
	tsugi.kamaeMade = nil
	tsugi.kamaeJoshi = nil
	tsugi.fuseida = 0
	return tsugi
end

-- 時刻 now の構えで、攻撃元 origin からの当たりを正面で防ぐか
function TekiGuard.fusegu(
	params: Params,
	jotai: Jotai,
	now: number,
	position: vector,
	facing: vector,
	origin: vector
): boolean
	return TekiGuard.kamaeChu(jotai, now) and Guard.isFront(position, facing, origin, params.Kakudo)
end

return TekiGuard
