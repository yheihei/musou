--!strict
-- 兵の組の並べ方（#425。鉄砲の組の横 2 列）。持ち場で構える部隊（HeiKumi.luau。#403）の下忍の個体が立つ席を決める計算だけを持つ。
-- Roblox の API は使わない。位置は水平の (x, z)。数値は Config.luau の Tobidogu 節の Kumi の Narabi（組の ID → 行）。
--
-- 決まり（どの部隊でも同じ。ステージ・人物では分けない）
-- - どの並べ方を使うかは組で選ぶ: 部隊の飛び道具の種類の行の Kumi（組の ID）に Narabi の行があれば、その行で並ぶ。行の無い組・
--   組の無い種類・飛び道具の欄の無い部隊（伊賀1〜3 の下人）は paramsOf が nil で、今までどおり部隊の位置の周りの円
--   （GeninKotai 節の Spread）の中の自分の位置へ戻る
-- - 席は 1 番から。帯の元（隊の位置）の後ろに、並びの向き（帯の向き）と直角の横の列を Retsu 列。いちばん前の列は帯の元から
--   Ushiro 後ろ、列の間は RetsuAida。列の中は真ん中から左右へ交互に Aida ずつ広がる（席の番号の小さい順に、前の列 → 後ろの列 →
--   その隣…）。1 つおきの列は横へ Chidori × Aida ずらす（前の列の体の間から後ろの列が撃つ）。席の場所は席の番号だけで決まり、
--   個体の数で変わらない（倒れて席が空いても、ほかの体は動かない。真ん中の席から埋まるので、列はいつも帯の元を中心に並ぶ）
-- - 1 列の席は Yoko まで。Retsu × Yoko より多い席は、同じ決まりでその後ろの列に並ぶ
-- - 席を配る時（sekiErabu）は、将の体の周りの穴（円。半径に AnaYoyu を足す）と遮る物の箱（HakoYoyu 広げる）に掛かる席を
--   飛ばし、掛からない席を番号の小さい順（= 真ん中から外へ）に使う。列は穴の所で割れて、その左右に並ぶ（穴の縁へ寄せて
--   重ねない。飛ばした分だけ外側の席を使い、列の数は変わらない）。穴も箱も無ければ、番号の小さい順のまま。
--   もらった席が後から掛かった体（将が列の中へ来た）は、AnaMachi 秒そのままなら席を返して取り直す（EnemyService）
-- - 並びの向きは、狙う向きが今の並びの向きから MukiKae 度より大きく外れた時だけ、狙う向きへ替える（mukiOf。狙うたびには
--   並び直さない）。まだ狙ったことの無い隊には並びの向きが無く、今までどおりの円のまま
-- - 席を配るのと歩かせるのはサーバーの EnemyService、並びの向きを持つのは TobidoguService

local Config = require("./Config")

export type Params = Config.TobidoguKumiNarabi
export type Point = { x: number, z: number }

-- 席を配らない円（将の体の周りの穴。EnemySpacing の Neighbor と同じ形）
export type Ana = { x: number, z: number, radius: number }

-- 席を配らない箱（遮る物。Tobidogu.luau の Hako と同じ形）。中心 (x, z)、横の向き (ux, uz)（長さ 1）、半分の大きさ hx（横）・hz
export type Hako = { x: number, z: number, ux: number, uz: number, hx: number, hz: number }

-- 隊の並び。mukiX・mukiZ は並びの向き（水平。長さ 1。帯の向き）、params は組の並べ方の行、hako は席を配らない箱（省ける）
export type Narabi = { mukiX: number, mukiZ: number, params: Params, hako: { Hako }? }

-- 席を探す数の上限（穴と箱がどの席にも掛かる時に、探し続けない）
local SAGASU_MAX = 400

local HeiKumiNarabi = {}

-- 組 kumi の並べ方の行。組が無い・行が無ければ nil（今までどおりの円）。section は Tobidogu 節の Kumi（省くと Config.luau の値）
function HeiKumiNarabi.paramsOf(kumi: unknown, section: Config.TobidoguKumi?): Params?
	if type(kumi) ~= "string" then
		return nil
	end
	local hyo = (section or Config.Tobidogu.Kumi).Narabi
	return if hyo then hyo[kumi] else nil
end

-- 席 seki（1 から）の、列の番号（1 がいちばん前）と、列の中の横の番号（0 が真ん中寄り、1・2 がその左右…）。席が無ければ nil
function HeiKumiNarabi.retsuOf(seki: number, params: Params): (number?, number?)
	if seki < 1 or seki % 1 ~= 0 then
		return nil, nil
	end
	local retsu = math.max(math.floor(params.Retsu), 1)
	local yoko = math.max(math.floor(params.Yoko), 1)
	local i = seki - 1
	local narabi = math.floor(i / retsu)
	return math.floor(narabi / yoko) * retsu + i % retsu + 1, narabi % yoko
end

-- 席 seki の、帯の元から見た場所: 並びの向きへの距離 mae（後ろは負）と、右（並びの向きを時計回りに 90 度回した向き）への
-- 距離 yoko。席が無ければ nil
function HeiKumiNarabi.ichiOf(seki: number, params: Params): (number?, number?)
	local retsu, ban = HeiKumiNarabi.retsuOf(seki, params)
	if not retsu or not ban then
		return nil, nil
	end
	-- 真ん中から左右へ交互に: 0, -1, +1, -2, +2…。ずらす列は +0.5, -0.5, +1.5…（Chidori が 0.5 の時）
	local k = if ban % 2 == 0 then ban / 2 else -(ban + 1) / 2
	local zurasu = if retsu % 2 == 0 then params.Chidori else 0
	return -(math.max(params.Ushiro, 0) + (retsu - 1) * params.RetsuAida), (zurasu + k) * params.Aida
end

-- 席 seki の場所の、帯の元（隊の位置）からのずれ。席が無ければ nil
function HeiKumiNarabi.zureOf(narabi: Narabi, seki: number): Point?
	local mae, yoko = HeiKumiNarabi.ichiOf(seki, narabi.params)
	if not mae or not yoko then
		return nil
	end
	local mx, mz = narabi.mukiX, narabi.mukiZ
	-- 右は (-mz, mx)（北 = z の - を向いた時に東 = x の +）
	return { x = mx * mae - mz * yoko, z = mz * mae + mx * yoko }
end

-- 空いている席のうち、番号のいちばん小さい席。umatta は席の番号 → 埋まっているか
function HeiKumiNarabi.akiOf(umatta: { [number]: boolean }): number
	local seki = 1
	while umatta[seki] do
		seki += 1
	end
	return seki
end

-- 点 ten が、席を配らない所に掛かるか: 穴 ana（半径に AnaYoyu を足した円の内）か、箱 hako（HakoYoyu 広げた箱の内）
function HeiKumiNarabi.kakaruKa(ten: Point, ana: { Ana }, hako: { Hako }?, params: Params): boolean
	local anaYoyu = math.max(params.AnaYoyu, 0)
	for _, a in ana do
		local dx, dz = ten.x - a.x, ten.z - a.z
		local hankei = a.radius + anaYoyu
		if dx * dx + dz * dz < hankei * hankei then
			return true
		end
	end
	if hako then
		local hakoYoyu = math.max(params.HakoYoyu, 0)
		for _, h in hako do
			local dx, dz = ten.x - h.x, ten.z - h.z
			if
				math.abs(dx * h.ux + dz * h.uz) < h.hx + hakoYoyu
				and math.abs(-dx * h.uz + dz * h.ux) < h.hz + hakoYoyu
			then
				return true
			end
		end
	end
	return false
end

-- 帯の元 moto の隊の席 seki が、席を配らない所（穴 ana と、並びの箱）に掛かるか。席が無ければ false
function HeiKumiNarabi.sekiKakaruKa(narabi: Narabi, moto: Point, seki: number, ana: { Ana }): boolean
	local zure = HeiKumiNarabi.zureOf(narabi, seki)
	if not zure then
		return false
	end
	return HeiKumiNarabi.kakaruKa({ x = moto.x + zure.x, z = moto.z + zure.z }, ana, narabi.hako, narabi.params)
end

-- 配る席: 空いていて、席を配らない所（穴 ana と、並びの箱）に掛からない席のうち、番号のいちばん小さい席（= 真ん中に近い席）。
-- umatta は席の番号 → 埋まっているか、moto は帯の元（隊の位置。分からなければ nil で、掛かるかを見ない）。
-- 掛からない席が見つからなければ（穴と箱が広い）、空いている番号のいちばん小さい席
function HeiKumiNarabi.sekiErabu(narabi: Narabi, moto: Point?, umatta: { [number]: boolean }, ana: { Ana }): number
	if moto and (#ana > 0 or (narabi.hako ~= nil and #narabi.hako > 0)) then
		for seki = 1, SAGASU_MAX do
			if not umatta[seki] and not HeiKumiNarabi.sekiKakaruKa(narabi, moto, seki, ana) then
				return seki
			end
		end
	end
	return HeiKumiNarabi.akiOf(umatta)
end

-- 並びの向き。今の並びの向き (imaX, imaZ)（まだ無ければ nil）と、狙う向き (neraiX, neraiZ) から決める。狙う向きが今の向きから
-- MukiKae 度より大きく外れた時と、今の向きが無い時だけ、狙う向き（長さ 1 に直す）へ替える。狙う向きに長さが無ければ今のまま
function HeiKumiNarabi.mukiOf(
	imaX: number?,
	imaZ: number?,
	neraiX: number,
	neraiZ: number,
	params: Params
): (number?, number?)
	local nagasa = math.sqrt(neraiX * neraiX + neraiZ * neraiZ)
	if nagasa < 1e-6 or nagasa ~= nagasa then
		return imaX, imaZ
	end
	local nx, nz = neraiX / nagasa, neraiZ / nagasa
	if not imaX or not imaZ then
		return nx, nz
	end
	if imaX * nx + imaZ * nz < math.cos(math.rad(math.clamp(params.MukiKae, 0, 180))) then
		return nx, nz
	end
	return imaX, imaZ
end

-- 席 (sx, sz) へ歩く体（今 (hx, hz)）に渡す歩く先。歩く体は歩く先の手前 nobasu（スタッド）で止まるので、席の先へ nobasu だけ
-- 延ばした点を目指す（席の上で止まる）。席と同じ点にいれば席のまま
function HeiKumiNarabi.sakiOf(hx: number, hz: number, sx: number, sz: number, nobasu: number): (number, number)
	local dx, dz = sx - hx, sz - hz
	local kyori = math.sqrt(dx * dx + dz * dz)
	if kyori < 1e-6 or nobasu <= 0 then
		return sx, sz
	end
	return sx + dx / kyori * nobasu, sz + dz / kyori * nobasu
end

return HeiKumiNarabi
