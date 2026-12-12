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
-- - 1 列の席は Yoko まで。配る席は Retsu × Yoko まで（#425 の PM判断 2026-12-08 13:15 の (b)。前の Retsu 列だけ）。
--   席をもらえなかった体は、帯の元から MachiUshiro 後ろを中心にした今までの円（GeninKotai 節の Spread）の中の自分の位置で
--   待ち、前の体が倒れて席が空いたら、次の判断で席をもらう（EnemyService）。retsuOf・ichiOf は Retsu × Yoko より多い番号にも
--   同じ決まりで後ろの列の場所を返すが、その席は配らない
-- - 席の四角（shikaku。部隊の配置の欄 tobidogu の shikaku を、拠点の中心から世界の位置へ直したもの。伊賀4 の本山の鉄砲櫓の
--   屋根の下）のある隊は、帯の元の後ろの列の代わりに、四角の中だけに席を配る（shikakuSekiOf）。四角ごとに、長い辺に沿った
--   列を Retsu まで（四角に入る数まで）、列の中は Aida ずつ真ん中から左右へ。いちばん前の列は並びの向きの側。席の番号は、
--   前の列から、四角を交互に真ん中から外へ。四角の縁から Aida の半分より内だけに置く。入りきらない体は、上と同じく後ろで待つ。
--   体の行き先を寄せる関数（yoseru。道の障壁の通れる範囲へ寄せる MichiShohekiService.clamp）を渡すと、席を寄せた先に置き、
--   寄せた先が四角の外の席と、前の席と Aida より近くなった席は配らない（伊賀4 の櫓の屋根は、拠点の範囲の縁から 3.5 だけ
--   はみ出して、後ろの列が前の列の上へ寄る）
-- - 席の体が倒れたら、その席は SekiMachi 秒のあいだ空けたままにする（aketeMatsu。#532。倒すと隊の帯が減り、しばらく戻らない）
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

-- 席を配る四角（世界の水平の位置。東西 sizeX・南北 sizeZ。向きは世界の軸のまま）
export type Shikaku = { x: number, z: number, sizeX: number, sizeZ: number }

-- 四角の中の席（世界の水平の位置と、列の番号。1 がいちばん前）
export type SekiTen = { x: number, z: number, retsu: number }

-- 隊の並び。mukiX・mukiZ は並びの向き（水平。長さ 1。帯の向き）、params は組の並べ方の行、hako は席を配らない箱（省ける）、
-- shikaku は席を配る四角（省ける。あれば四角の中だけに配る）、yoseru は体の行き先を寄せる関数（省ける。四角の席だけに使う）。
-- sekiTen は shikaku から作った席の覚え（shikakuSekiOf が書く）
export type Narabi = {
	mukiX: number,
	mukiZ: number,
	params: Params,
	hako: { Hako }?,
	shikaku: { Shikaku }?,
	yoseru: ((x: number, z: number) -> (number, number))?,
	sekiTen: { SekiTen }?,
}

local HeiKumiNarabi = {}

-- 組 kumi の並べ方の行。組が無い・行が無ければ nil（今までどおりの円）。section は Tobidogu 節の Kumi（省くと Config.luau の値）
function HeiKumiNarabi.paramsOf(kumi: unknown, section: Config.TobidoguKumi?): Params?
	if type(kumi) ~= "string" then
		return nil
	end
	local hyo = (section or Config.Tobidogu.Kumi).Narabi
	return if hyo then hyo[kumi] else nil
end

-- 組 kumi の隊が一度に場に出す下忍の個体の数の上限（#532。並べ方の行の KotaiJogen）。行が無い・欄が無い・1 より小さければ nil
-- （上限なし）
function HeiKumiNarabi.kotaiJogenOf(kumi: unknown, section: Config.TobidoguKumi?): number?
	local params = HeiKumiNarabi.paramsOf(kumi, section)
	local jogen = if params then params.KotaiJogen else nil
	return if jogen and jogen >= 1 then math.floor(jogen) else nil
end

-- 体が倒れてから machi 秒が過ぎていない席を、席の表 umatta に埋まっている席として書く（#532。その間は誰にも配らない）。taoreta は
-- 席の番号 → 倒れた時刻で、過ぎた席は消す。空けて待っている席の数を返す
function HeiKumiNarabi.aketeMatsu(
	umatta: { [number]: boolean },
	taoreta: { [number]: number },
	now: number,
	machi: number
): number
	local kazu = 0
	for seki, at in taoreta do
		if now - at < machi then
			umatta[seki] = true
			kazu += 1
		else
			taoreta[seki] = nil
		end
	end
	return kazu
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

-- 真ん中から左右へ交互に並べた、列の中の横の位置（0, -1, +1, -2, +2… に Aida を掛けて zurasu を足す）のうち、絶対値が
-- haba の内のもの
local function yokoNarabe(zurasu: number, aida: number, haba: number): { number }
	local list: { number } = {}
	if aida <= 0 then
		return list
	end
	local ban = 0
	while true do
		local k = if ban % 2 == 0 then ban / 2 else -(ban + 1) / 2
		local u = zurasu + k * aida
		if math.abs(k) * aida - math.abs(zurasu) > haba + 1e-9 then
			break
		end
		if math.abs(u) <= haba + 1e-9 then
			table.insert(list, u)
		end
		ban += 1
	end
	return list
end

-- 四角の中の席（narabi.shikaku から作り、narabi.sekiTen に覚える）。四角が無ければ nil
function HeiKumiNarabi.shikakuSekiOf(narabi: Narabi): { SekiTen }?
	local shikaku = narabi.shikaku
	if not shikaku then
		return nil
	end
	local oboe = narabi.sekiTen
	if oboe then
		return oboe
	end
	local params = narabi.params
	local fuchi = math.max(params.Aida, 0) / 2
	-- 四角ごと・列ごとの、席の世界の位置（真ん中から外への順）
	local hyo: { { { SekiTen } } } = {}
	local retsuMax = 0
	for index, s in shikaku do
		local nagaiX = s.sizeX >= s.sizeZ
		local nagai, mijikai = if nagaiX then s.sizeX else s.sizeZ, if nagaiX then s.sizeZ else s.sizeX
		local haba = nagai / 2 - fuchi
		local fukasa = math.max(mijikai / 2 - fuchi, 0)
		local retsuAida = math.max(params.RetsuAida, 0)
		local hairu = if retsuAida > 0 then math.floor(fukasa * 2 / retsuAida + 1e-9) + 1 else 1
		local kazu = math.max(math.min(math.floor(params.Retsu), hairu), 1)
		-- いちばん前の列は、短い辺の向きのうち並びの向きの側
		local mae = if nagaiX then narabi.mukiZ else narabi.mukiX
		local fugo = if mae < 0 then -1 else 1
		local retsuList: { { SekiTen } } = {}
		for r = 1, kazu do
			local v = fugo * ((kazu - 1) / 2 - (r - 1)) * retsuAida
			local zurasu = if r % 2 == 0 then params.Chidori * params.Aida else 0
			-- retsu には四角の番号を一時に入れる（寄せた先が四角の中かを見る）
			local list: { SekiTen } = {}
			if haba >= 0 then
				for _, u in yokoNarabe(zurasu, params.Aida, haba) do
					table.insert(
						list,
						if nagaiX
							then { x = s.x + u, z = s.z + v, retsu = index }
							else { x = s.x + v, z = s.z + u, retsu = index }
					)
				end
			end
			retsuList[r] = list
		end
		hyo[index] = retsuList
		retsuMax = math.max(retsuMax, kazu)
	end
	local seki: { SekiTen } = {}
	local yoseru = narabi.yoseru
	local chikai = math.max(params.Aida, 0) - 1e-6
	for r = 1, retsuMax do
		local nagasa = 0
		for _, retsuList in hyo do
			nagasa = math.max(nagasa, if retsuList[r] then #retsuList[r] else 0)
		end
		for ban = 1, nagasa do
			for _, retsuList in hyo do
				local ten = if retsuList[r] then retsuList[r][ban] else nil
				if ten then
					local x, z = ten.x, ten.z
					if yoseru then
						x, z = yoseru(x, z)
					end
					local s = shikaku[ten.retsu]
					local okeru = math.abs(x - s.x) <= s.sizeX / 2 + 1e-9 and math.abs(z - s.z) <= s.sizeZ / 2 + 1e-9
					for _, mae in seki do
						if not okeru then
							break
						end
						local dx, dz = x - mae.x, z - mae.z
						okeru = dx * dx + dz * dz >= chikai * chikai
					end
					if okeru then
						table.insert(seki, { x = x, z = z, retsu = r })
					end
				end
			end
		end
	end
	narabi.sekiTen = seki
	return seki
end

-- 配る席の数（Retsu × Yoko。席の四角があれば、四角の中の席の数とその小さいほう）
function HeiKumiNarabi.sekiKazuOf(narabi: Narabi): number
	local kazu = math.max(math.floor(narabi.params.Retsu), 1) * math.max(math.floor(narabi.params.Yoko), 1)
	local sekiTen = HeiKumiNarabi.shikakuSekiOf(narabi)
	if sekiTen then
		-- 四角の席も Retsu × Yoko まで（#504。構える体の数 = 帯の数をそろえる。席の番号は前の列の真ん中から外へ）
		return math.min(#sekiTen, kazu)
	end
	return kazu
end

-- 配る席 seki の列の番号（1 がいちばん前）。配る席でなければ nil
function HeiKumiNarabi.sekiRetsuOf(narabi: Narabi, seki: number): number?
	if seki < 1 or seki % 1 ~= 0 or seki > HeiKumiNarabi.sekiKazuOf(narabi) then
		return nil
	end
	local sekiTen = HeiKumiNarabi.shikakuSekiOf(narabi)
	if sekiTen then
		return sekiTen[seki].retsu
	end
	return (HeiKumiNarabi.retsuOf(seki, narabi.params))
end

-- 点 ten が、席の四角のどれかの中にあるか（四角が無ければ false）
function HeiKumiNarabi.shikakuNaiKa(narabi: Narabi, ten: Point): boolean
	for _, s in narabi.shikaku or {} do
		if math.abs(ten.x - s.x) <= s.sizeX / 2 and math.abs(ten.z - s.z) <= s.sizeZ / 2 then
			return true
		end
	end
	return false
end

-- 席 seki の場所の、帯の元（隊の位置）からのずれ。席が無ければ nil。席の四角のある隊の席は世界の位置で決まるので、
-- 帯の元 moto が要る（無ければ nil）
function HeiKumiNarabi.zureOf(narabi: Narabi, seki: number, moto: Point?): Point?
	local sekiTen = HeiKumiNarabi.shikakuSekiOf(narabi)
	if sekiTen then
		local ten = if seki >= 1 and seki % 1 == 0 then sekiTen[seki] else nil
		if not ten or not moto then
			return nil
		end
		return { x = ten.x - moto.x, z = ten.z - moto.z }
	end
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
	local zure = HeiKumiNarabi.zureOf(narabi, seki, moto)
	if not zure then
		return false
	end
	return HeiKumiNarabi.kakaruKa({ x = moto.x + zure.x, z = moto.z + zure.z }, ana, narabi.hako, narabi.params)
end

-- 配る席: 配る席（sekiKazuOf まで）のうち、空いていて、席を配らない所（穴 ana と、並びの箱）に掛からない席のうち、番号の
-- いちばん小さい席（= 真ん中に近い席）。umatta は席の番号 → 埋まっているか、moto は帯の元（隊の位置。分からなければ nil で、
-- 掛かるかを見ない）。そういう席が無ければ nil（後ろで待つ。掛かる席へは配らない）
function HeiKumiNarabi.sekiErabu(narabi: Narabi, moto: Point?, umatta: { [number]: boolean }, ana: { Ana }): number?
	local miru = moto ~= nil and (#ana > 0 or (narabi.hako ~= nil and #narabi.hako > 0))
	for seki = 1, HeiKumiNarabi.sekiKazuOf(narabi) do
		if not umatta[seki] and not (miru and HeiKumiNarabi.sekiKakaruKa(narabi, moto :: Point, seki, ana)) then
			return seki
		end
	end
	return nil
end

-- 並び narabi のある隊の体が、席をもらえずに後ろで待つ体か（#425）。seki は体のもらった席の番号（無ければ nil）。並びが
-- 無ければ false（今までどおりの円で、どの体も構える）。配る席でない番号（sekiRetsuOf が nil）を持つ体も待つ体に数える
function HeiKumiNarabi.machiKa(narabi: Narabi?, seki: number?): boolean
	if not narabi then
		return false
	end
	return seki == nil or HeiKumiNarabi.sekiRetsuOf(narabi, seki) == nil
end

-- 席をもらえなかった体が待つ円の中心の、帯の元からのずれ（並びの向きの後ろへ MachiUshiro）
function HeiKumiNarabi.machiZureOf(narabi: Narabi): Point
	local ushiro = math.max(narabi.params.MachiUshiro, 0)
	return { x = -narabi.mukiX * ushiro, z = -narabi.mukiZ * ushiro }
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
