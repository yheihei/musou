--!strict
-- 斬る・蹴る技の振り抜きの弧と手元の光（#49 の PM判断 2026-10-30 の本人の近接演出要望「手にオーラ」「攻撃に合わせてシュパーン」
-- 「短い手足に対して広い攻撃範囲を軌跡で」）。判定の見た目 Kiseki の技で、手足の先に短く小さい光（オーラ）を出し、判定の時刻に
-- 合わせて、判定の原点（体の中心）から判定の届く所まで広がる薄い弧を出す。描くのはクライアントの KisekiController で、
-- ここは弧の形と出す予定（行動の開始からの秒。サーバーの時間軸）を決める。判定と命中は変えない。Roblox の API は使わない
--
-- - 弧の決め方は Config.luau の Furinuki 節の Waza（武器種・行動・段ごと。技の Hits の何番目の判定に出すか、面、出し方、角度、
--   高さ）。面は水平（Yoko。前の軸の周りに Katamuki 度だけ傾けられる）か、前と上の縦（Tate）。出し方は、Kara から Made へ節を
--   順に出して払う Harai と、全体を内から外へ広げる突きの Tsuki
-- - 弧は、判定の届く距離（箱は奥行き、扇と球は半径）の HankeiWariai 倍の所に帯の外の縁が来る半径で描き、帯の太さ（真ん中が
--   Haba、両端は HabaSaisho 倍）の分まで含めて判定の形の中に収まる角度に縮める（koOf）。見た目が判定より外へ出て、届かない敵まで
--   当たりそうに見せないため。帯はクライアントでカメラへ向けるので、帯の中心の線から、線に直交するどの向きへ太さの半分ずらしても
--   判定の中に入るかで確かめる（箱・球・180 度までの扇は凸なので、節の両端が入れば節の間も入る）
-- - 座標は判定の原点から見た判定の向きの座標で、x が右、y が上、z が後ろ（前は -z。Roblox の CFrame の物の空間と同じ）。
--   クライアントは判定の向き（体の正面を判定の Yaw だけ右へ回した向き）の CFrame で世界の位置にする
-- - 時刻は、攻撃の速さで伸び縮みさせたタイムライン（KogekiYotei）の判定の時刻の Saki 秒前に出し始め、Hirogari 秒で広げ、
--   1つの節は満ちてから Nokori 秒で消す（どれも攻撃の速さ 1 のときの秒で、タイムラインと同じ倍率で伸び縮みさせる）。空振りでも出す
-- - 手元の光は、見た目 Kiseki の一番早い判定の Aura.Mae 秒前に出始めて判定の時刻に満ち、最後の判定の Aura.Ato 秒後に消える

local ActionState = require("./ActionState")
local Characters = require("./Characters")
local Config = require("./Config")
local HitShape = require("./HitShape")
local KogekiYotei = require("./KogekiYotei")

local Furinuki = {}

-- 弧を出す判定の見た目（Config.luau の判定の Mitame。Kiseki.MITAME と同じ）
local MITAME = "Kiseki" :: Config.Mitame
-- 弧を判定の中に収めるとき、角度を縮める刻み（度）と、帯の太さの半分をずらす向きの数
local KIZAMI = 1
local MUKI = 16
-- 消え終わる時刻ちょうどを消えたと見るための誤差（秒）
local GOSA = 1e-9
-- 判定の原点（判定の形を確かめるときの、原点から見た判定の向きの座標の原点。前は -z）
local GENTEN: HitShape.Origin = { position = vector.create(0, 0, 0), look = vector.create(0, 0, -1) }

export type Men = "Yoko" | "Tate"
export type Ugoki = "Harai" | "Tsuki"

-- 弧の形。hankei は帯の中心の線の半径、kara と made は角度（度。Yoko は右が正、Tate は上が正）、katamuki は Yoko の面を
-- 前の軸の周りに傾ける角度（度。右が上がる向きが正）、takasa は判定の原点からの高さ、haba は帯の真ん中の太さ（スタッド）
export type Katachi = {
	men: Men,
	ugoki: Ugoki,
	hankei: number,
	kara: number,
	made: number,
	katamuki: number,
	takasa: number,
	haba: number,
}

-- 判定1回の弧の予定（行動の開始からの秒）。hit は技の Hits の何番目の判定か、yaw は判定の向き（度。右が正）、at は判定の時刻、
-- hajime は出し始める時刻、hirogari は広げる秒、nokori は1つの節が満ちてから消えるまでの秒
export type Ko = {
	katachi: Katachi,
	hit: number,
	yaw: number,
	at: number,
	hajime: number,
	hirogari: number,
	nokori: number,
}

-- 手元の光を出す間（行動の開始からの秒）。from で出始め、mitsu で満ち、kieru から薄れて、to で消える
export type AuraMado = {
	from: number,
	mitsu: number,
	kieru: number,
	to: number,
}

-- 今の行動の弧（判定の時刻の順）と手元の光
export type Yotei = {
	ko: { Ko },
	aura: AuraMado,
}

-- 判定の形の届く距離（箱は奥行き、扇と球は半径、輪は外側の半径）。直線（飛び道具）は弧を出さないので nil
function Furinuki.todokuOf(shape: HitShape.Shape): number?
	if shape.kind == "Box" then
		return shape.range
	elseif shape.kind == "Sector" or shape.kind == "Sphere" then
		return shape.radius
	elseif shape.kind == "Ring" then
		return shape.outer
	end
	return nil
end

-- 弧の中の位置 u（0 が Kara の端、1 が Made の端）の角度（度）
local function kakudoOf(katachi: Katachi, u: number): number
	return katachi.kara + (katachi.made - katachi.kara) * u
end

-- 角度 kakudo（度）、半径 r の、帯の中心の線の点
local function tenAt(katachi: Katachi, kakudo: number, r: number): vector
	local angle = math.rad(kakudo)
	if katachi.men == "Tate" then
		return vector.create(0, katachi.takasa + r * math.sin(angle), -r * math.cos(angle))
	end
	local x = r * math.sin(angle)
	local tilt = math.rad(katachi.katamuki)
	return vector.create(x * math.cos(tilt), katachi.takasa + x * math.sin(tilt), -r * math.cos(angle))
end

-- 弧の中の位置 u の、帯の中心の線の点。scale は半径の倍率（突きの広がり。省くと 1）
function Furinuki.tenOf(katachi: Katachi, u: number, scale: number?): vector
	return tenAt(katachi, kakudoOf(katachi, u), katachi.hankei * (scale or 1))
end

-- 弧の中の位置 u の帯の太さ。真ん中が haba、両端が HabaSaisho 倍の三日月の形
function Furinuki.habaOf(katachi: Katachi, u: number): number
	local saisho = Config.Furinuki.HabaSaisho
	return katachi.haba * (saisho + (1 - saisho) * math.sin(math.pi * math.clamp(u, 0, 1)))
end

-- 弧を作る節の数（帯を区切る数。SetsuKakudo 度ごとに1つ、2つ以上）
function Furinuki.setsuOf(katachi: Katachi): number
	return math.max(math.ceil(math.abs(katachi.made - katachi.kara) / Config.Furinuki.SetsuKakudo), 2)
end

-- 角度 kakudo、半径 r の点の、帯の中心の線に直交する2つの向き（面の中の外向きと、面の法線）
local function chokkoOf(katachi: Katachi, kakudo: number): (vector, vector)
	local angle = math.rad(kakudo)
	if katachi.men == "Tate" then
		return vector.create(0, math.sin(angle), -math.cos(angle)), vector.create(1, 0, 0)
	end
	local tilt = math.rad(katachi.katamuki)
	local sotomuki = vector.create(math.sin(angle) * math.cos(tilt), math.sin(angle) * math.sin(tilt), -math.cos(angle))
	return sotomuki, vector.create(-math.sin(tilt), math.cos(tilt), 0)
end

-- 角度 kakudo・半径 r の点から、帯の中心の線に直交するどの向き（MUKI 個の向き）へ haba / 2 ずらしても判定の形の中か
function Furinuki.hairu(shape: HitShape.Shape, katachi: Katachi, kakudo: number, r: number, haba: number): boolean
	local center = tenAt(katachi, kakudo, r)
	local sotomuki, hosen = chokkoOf(katachi, kakudo)
	for index = 0, MUKI - 1 do
		local angle = index / MUKI * math.pi * 2
		local offset = (sotomuki * math.cos(angle) + hosen * math.sin(angle)) * (haba / 2)
		if not HitShape.test(shape, GENTEN, center + offset, 0) then
			return false
		end
	end
	return true
end

-- 判定の形 shape と弧の決め方 def から、弧の形を決める。帯の外の縁が届く距離の HankeiWariai 倍に来る半径にし、帯の真ん中の太さで
-- 判定の中に収まる角度まで、Kara と Made の真ん中から両側へ広げる（突きは広げ始めの TsukiKara 倍の半径でも確かめる。その間の
-- 半径の点は両方の点を結ぶ線の上にあるので、凸の形なら中に入る）。真ん中でも収まらないか、届く距離の無い形（直線）なら nil
function Furinuki.koOf(shape: HitShape.Shape, def: Config.FurinukiKoDef): Katachi?
	local todoku = Furinuki.todokuOf(shape)
	if not todoku then
		return nil
	end
	local section = Config.Furinuki
	local haba = section.Haba
	local hankei = todoku * section.HankeiWariai - haba / 2
	if hankei <= haba / 2 then
		return nil
	end
	local katachi: Katachi = {
		men = def.Men,
		ugoki = def.Ugoki,
		hankei = hankei,
		kara = def.Kara,
		made = def.Made,
		katamuki = def.Katamuki or 0,
		takasa = def.Takasa or 0,
		haba = haba,
	}
	local hankeis = if def.Ugoki == "Tsuki" then { hankei, hankei * section.TsukiKara } else { hankei }
	-- 角度 kakudo の点が、どの半径でも判定の中か
	local function ireru(kakudo: number): boolean
		for _, r in hankeis do
			if not Furinuki.hairu(shape, katachi, kakudo, r, haba) then
				return false
			end
		end
		return true
	end
	local mannaka = (def.Kara + def.Made) / 2
	if not ireru(mannaka) then
		return nil
	end
	-- 真ん中から端 hashi の向きへ、収まる所まで広げた角度
	local function hirogeru(hashi: number): number
		local sign = if hashi >= mannaka then 1 else -1
		local kakudo = mannaka
		while (hashi - kakudo) * sign > 0 do
			local tsugi = kakudo + sign * math.min(KIZAMI, math.abs(hashi - kakudo))
			if not ireru(tsugi) then
				break
			end
			kakudo = tsugi
		end
		return kakudo
	end
	katachi.kara = hirogeru(def.Kara)
	katachi.made = hirogeru(def.Made)
	return katachi
end

-- 弧 ko の i 番目（1 から節の数 n まで）の節の、行動の開始から keika 秒の様子。見えなければ nil、見えれば透明度と半径の倍率。
-- 払いは i 番目の節を始めから hirogari × (i − 1) / n 秒に出し、突きは全部の節を始めに内側（TsukiKara 倍の半径）に出して
-- hirogari 秒で外へ広げる。どちらも満ちてから nokori 秒で透明にする（満ちた後はしばらく濃く、終わりに速く薄れる）
function Furinuki.setsuJotaiOf(ko: Ko, i: number, n: number, keika: number): (number?, number)
	local section = Config.Furinuki
	local t = keika - ko.hajime
	if t < 0 then
		return nil, 1
	end
	local scale = 1
	local mitsuru: number
	if ko.katachi.ugoki == "Tsuki" then
		-- 広げている間も満ちた濃さで出す
		local susumi = if ko.hirogari > 0 then math.min(t / ko.hirogari, 1) else 1
		scale = section.TsukiKara + (1 - section.TsukiKara) * susumi
		mitsuru = ko.hirogari
	else
		mitsuru = ko.hirogari * (i - 1) / n
		if t < mitsuru then
			return nil, scale
		end
	end
	local age = t - mitsuru
	if age <= 0 then
		return section.Toumei, scale
	end
	if age >= ko.nokori - GOSA then
		return nil, scale
	end
	local wariai = age / ko.nokori
	return section.Toumei + (1 - section.Toumei) * wariai * wariai, scale
end

-- 弧 ko が消え終わる時刻（行動の開始からの秒）
function Furinuki.owariOf(ko: Ko): number
	return ko.hajime + ko.hirogari + ko.nokori
end

-- 手元の光の濃さ（0 は出さない、1 は満ちている）。行動の開始から keika 秒
function Furinuki.auraOf(mado: AuraMado, keika: number): number
	if keika < mado.from or keika > mado.to then
		return 0
	end
	if keika < mado.mitsu then
		return (keika - mado.from) / (mado.mitsu - mado.from)
	end
	if keika <= mado.kieru then
		return 1
	end
	if mado.to <= mado.kieru then
		return 1
	end
	return 1 - (keika - mado.kieru) / (mado.to - mado.kieru)
end

-- 武器種 bukishu の行動 action（段 step）の弧の決め方。決めていない技なら nil
function Furinuki.defsOf(bukishu: string?, action: string, step: number?): { Config.FurinukiKoDef }?
	local set = Config.Furinuki.Waza[bukishu or "Shuriken"]
	local list = set and set[action]
	if not list or type(step) ~= "number" then
		return nil
	end
	return list[step]
end

-- 伸び縮みさせたタイムライン timeline で、弧の決め方 defs の弧と手元の光を出す予定。base は伸び縮みさせる前のタイムライン
-- （Saki などの秒を同じ倍率で伸び縮みさせる）。見た目 Kiseki の判定が無ければ nil
function Furinuki.yoteiOf(
	timeline: ActionState.Timeline,
	base: ActionState.Timeline,
	defs: { Config.FurinukiKoDef }
): Yotei?
	local section = Config.Furinuki
	local duration = ActionState.duration(timeline)
	local baseDuration = ActionState.duration(base)
	local ratio = if baseDuration > 0 then duration / baseDuration else 1
	-- 判定の定義から、技の Hits の何番目か（ActionState.hits は timeline.Hits の表をそのまま返す）
	local bangoOf: { [Config.HitDef]: number } = {}
	for index, hit in timeline.Hits or {} do
		bangoOf[hit] = index
	end
	local ko: { Ko } = {}
	local first: number?, last: number? = nil, nil
	for _, scheduled in ActionState.hits(timeline) do
		local hit = scheduled.hit
		if hit.Mitame ~= MITAME then
			continue
		end
		first = first or scheduled.at
		last = scheduled.at
		local bango = bangoOf[hit]
		for _, def in defs do
			if def.Hit ~= bango then
				continue
			end
			local katachi = Furinuki.koOf(HitShape.fromDef(hit.Shape, Config.Hitbox.Height), def)
			if katachi then
				table.insert(ko, {
					katachi = katachi,
					hit = bango,
					yaw = hit.Yaw or 0,
					at = scheduled.at,
					hajime = math.max(scheduled.at - section.Saki * ratio, 0),
					hirogari = section.Hirogari * ratio,
					nokori = section.Nokori * ratio,
				})
			end
		end
	end
	if not first or not last then
		return nil
	end
	return {
		ko = ko,
		aura = {
			from = math.max(first - section.Aura.Mae * ratio, 0),
			mitsu = first,
			kieru = last,
			to = math.min(last + section.Aura.Ato * ratio, duration),
		},
	}
end

-- キャラクター characterId の今の行動（Attribute の Action・ActionStep・ActionDuration）の弧と手元の光。出さない技なら nil
function Furinuki.of(characterId: string, action: string, step: number?, duration: number?): Yotei?
	local character = Characters.get(characterId)
	if not character then
		return nil
	end
	local defs = Furinuki.defsOf(character.bukishu, action, step)
	local base = KogekiYotei.timelineOf(characterId, action, step)
	if not defs or not base then
		return nil
	end
	return Furinuki.yoteiOf(KogekiYotei.scaledOf(base, duration), base, defs)
end

return Furinuki
