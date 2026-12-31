--!strict
-- 加勢の上忍（#134 の PM判断 2026-11-11）。出撃したときのパーティーの人数に応じて、敵軍の拠点へ足す汎用の上忍と、
-- その率いる部隊の開始時の編成を決める。数値は Config.luau の KaseiJonin 節にある。Roblox の API は使わない。
--
-- - 足す人数は、出撃人数 N に N−1 人（1・2・3・4 人で 0・1・2・3 人。Ninzu の表）。人数は既存の人数による調整
--   （PartySize.luau）と同じく出撃したときの人数で、1 から表の長さまでに収める。用意した上忍の数（joninIds）を超えない
-- - 上忍は物語を持たない汎用の上忍（Characters.luau の KaseiJonin1〜3）。配置の上忍・首領・ステージの NPC と同じ ID は使わない
--   （重なる ID は飛ばす）。部隊 ID は Haichi.KASEI_BUTAI_PREFIX に番号（TekiKasei1〜）。番号は上忍の番号と同じ
-- - 敵軍のクランの上忍を用意してあれば（下の clanIds。#694 の伊賀）、その上忍を足す。書いていないクランは KaseiJonin1〜3
-- - 置く拠点は、開始時に敵軍の拠点。通常拠点を先に、開始時にいる将（配置の上忍）の少ない拠点から、同じ数なら配置の表の順に
--   1人ずつ別々の拠点へ置く。通常拠点が足りなければ敵軍の本陣、それでも足りなければ同じ順でもう一度使う。
--   敵軍の拠点が1つも無ければ足さない。加勢を置かない印（配置の拠点の kaseiNashi。#694）のある拠点は候補に入れない
-- - 同じ拠点に先に将（配置の上忍・本陣の首領・先に置いた加勢の上忍）がいれば、その数を narabi に持ち、体が重ならないよう
--   拠点の中心からずらして置く（ichiOf。地面と壁の確かめはサーバーが関数で渡す）
-- - 配置の表（Haichi.luau の定義）は書き換えない。haichiOf は部隊の並びだけを写して足した新しい表を返す
--   （Iga1 と Iga1Gundan は同じ部隊の表を引くので、書き換えるとほかのステージと次の出撃へ残る）。
--   渡した配置に加勢の部隊がすでに入っていれば除いてから足すので、何度通しても積み重ならない
-- - 加勢の上忍は、配置の上忍と同じ登録の道（部隊・上忍・軍団の帳簿・方針）に乗せる。途中で着く将の条件（Tochaku.luau）・
--   戦況の台詞の話者・勝敗（首領の撃破）には入れない。倒れた時の退避・最終離脱の台詞だけは、名の無い敵の上忍と同じ組を言う
--   （TaihiSerifu.luau の KUMI_OF。#219 の PM判断 2026-12-01）

local Characters = require("./Characters")
local Config = require("./Config")
local Gun = require("./Gun")
local Haichi = require("./Haichi")
local KawariJonin = require("./KawariJonin")
local PartySize = require("./PartySize")
local Stages = require("./Stages")

export type Params = Config.KaseiJoninSection
export type Point = { x: number, z: number }

-- 足す上忍1人ぶんの編成
export type Hensei = {
	-- 上忍のキャラクター ID
	jonin: string,
	-- 率いる部隊（配置の部隊と同じ形）
	butai: Haichi.Butai,
	-- 置く拠点に先にいる将の数（配置の上忍・本陣の首領・先に置いた加勢の上忍）。0 なら拠点の中心に置く
	narabi: number,
}

local KaseiJonin = {}

-- 用意した汎用の上忍のキャラクター ID（番号の順）
KaseiJonin.joninIds = { "KaseiJonin1", "KaseiJonin2", "KaseiJonin3" }

-- 敵軍のクラン（Stages.luau の tekigun）ごとの、代わりに使う名の無い上忍（番号の順。#694）。旗・体・名札を敵軍にそろえる。
-- 書いていないクランは上の joninIds
KaseiJonin.clanIds = {
	Iga = { "KaseiIga1", "KaseiIga2", "KaseiIga3" },
} :: { [Characters.ClanId]: { string } }

local JONIN_BANGO: { [string]: number } = {}
for index, id in KaseiJonin.joninIds do
	JONIN_BANGO[id] = index
end
for _, ids in KaseiJonin.clanIds do
	for index, id in ids do
		JONIN_BANGO[id] = index
	end
end

-- ステージ stage の敵軍に足す加勢の上忍の ID（番号の順）
local function idsOf(stage: Stages.Stage?): { string }
	return if stage then KaseiJonin.clanIds[stage.tekigun] or KaseiJonin.joninIds else KaseiJonin.joninIds
end

-- キャラクター ID が加勢の上忍か
function KaseiJonin.isJonin(characterId: string): boolean
	return JONIN_BANGO[characterId] ~= nil
end

-- 部隊 ID が加勢の上忍の率いる部隊か
function KaseiJonin.isButai(butaiId: string): boolean
	return Haichi.isKaseiButai(butaiId)
end

-- 人数 partySize で出撃したときに足す上忍の数。表が空か、人数が数でなければ 0
function KaseiJonin.ninzuOf(partySize: number, params: Params?): number
	local p = params or Config.KaseiJonin
	if #p.Ninzu == 0 or partySize ~= partySize then
		return 0
	end
	local count = math.floor(PartySize.multiplier(p.Ninzu, partySize))
	return math.clamp(count, 0, #KaseiJonin.joninIds)
end

-- 配置 haichi の、加勢の部隊を除いた部隊の並び（表は写し）
local function motoButaiOf(haichi: Haichi.Haichi): { Haichi.Butai }
	local result = {}
	for _, butai in haichi.butai do
		if not Haichi.isKaseiButai(butai.id) then
			table.insert(result, butai)
		end
	end
	return result
end

-- 配置 haichi で加勢の上忍を置く拠点 ID の順。開始時に敵軍の通常拠点を、開始時にいる配置の上忍の少ない順（同じなら配置の表の順）に
-- 並べ、後ろに敵軍の本陣を続ける。加勢を置かない拠点（kaseiNashi）は入れない。敵軍の拠点が無ければ空
function KaseiJonin.kouhoOf(haichi: Haichi.Haichi): { string }
	local shoOf: { [string]: number } = {}
	for _, butai in motoButaiOf(haichi) do
		if butai.jonin then
			shoOf[butai.kyoten] = (shoOf[butai.kyoten] or 0) + 1
		end
	end
	local tsujo: { { id: string, sho: number, jun: number } } = {}
	local honjin: { string } = {}
	for index, kyoten in haichi.kyoten do
		if kyoten.gun ~= "Tekigun" or kyoten.kaseiNashi then
			continue
		end
		if kyoten.honjin then
			table.insert(honjin, kyoten.id)
		else
			table.insert(tsujo, { id = kyoten.id, sho = shoOf[kyoten.id] or 0, jun = index })
		end
	end
	table.sort(tsujo, function(a, b)
		if a.sho ~= b.sho then
			return a.sho < b.sho
		end
		return a.jun < b.jun
	end)
	local result: { string } = {}
	for _, item in tsujo do
		table.insert(result, item.id)
	end
	for _, id in honjin do
		table.insert(result, id)
	end
	return result
end

-- 配置 haichi に人数 partySize で足す上忍の編成（置く順）。stage を渡すと、ステージの NPC と首領に使っている ID も避ける。
-- 足す人数が 0 か、敵軍の拠点が無ければ空。配置は書き換えない
function KaseiJonin.henseiOf(
	haichi: Haichi.Haichi,
	partySize: number,
	params: Params?,
	stage: Stages.Stage?
): { Hensei }
	local p = params or Config.KaseiJonin
	local ninzu = KaseiJonin.ninzuOf(partySize, p)
	local kouho = KaseiJonin.kouhoOf(haichi)
	local result: { Hensei } = {}
	if ninzu <= 0 or #kouho == 0 then
		return result
	end
	local moto = motoButaiOf(haichi)
	-- 使っている ID と、拠点に開始時にいる将の数
	local butaiIds: { [string]: boolean } = {}
	local joninIds: { [string]: boolean } = {}
	local shoOf: { [string]: number } = {}
	for _, butai in moto do
		butaiIds[butai.id] = true
		if butai.jonin then
			joninIds[butai.jonin] = true
			shoOf[butai.kyoten] = (shoOf[butai.kyoten] or 0) + 1
		end
	end
	if stage then
		for _, id in stage.npcs do
			joninIds[id] = true
		end
		if stage.shuryo.mikatagun then
			joninIds[stage.shuryo.mikatagun] = true
		end
		if stage.shuryo.tekigun then
			joninIds[stage.shuryo.tekigun] = true
		end
		-- 本陣には首領がいる
		if stage.shuryo.tekigun then
			local honjin = Haichi.shuryoKyotenOf(haichi, stage, "Tekigun")
			if honjin then
				shoOf[honjin] = (shoOf[honjin] or 0) + 1
			end
		end
	end
	local oita = 0
	for bango, joninId in idsOf(stage) do
		if #result >= ninzu then
			break
		end
		local butaiId = `{Haichi.KASEI_BUTAI_PREFIX}{bango}`
		if joninIds[joninId] or butaiIds[butaiId] then
			continue
		end
		local kyotenId = kouho[oita % #kouho + 1]
		oita += 1
		local narabi = shoOf[kyotenId] or 0
		shoOf[kyotenId] = narabi + 1
		table.insert(result, {
			jonin = joninId,
			butai = {
				id = butaiId,
				gun = "Tekigun" :: "Tekigun",
				jonin = joninId,
				hoshin = p.Hoshin,
				kyoten = kyotenId,
			},
			narabi = narabi,
		})
	end
	return result
end

-- 配置 haichi に、人数 partySize の加勢の上忍の部隊を足した配置。足す部隊が無く、渡した配置に加勢の部隊も無ければ、渡した配置を
-- そのまま返す。足すときは、部隊の並びだけを写して後ろへ足した新しい表を返し（拠点・つながり・持ち込み・目印は同じ表を引く）、
-- 渡した配置とその部隊の並びは書き換えない。
-- kawari（StartInfo の kawari。#595）を渡すと、操作キャラクターに選ばれた味方の将を、代わりの上忍に代える（KawariJonin.luau）
function KaseiJonin.haichiOf(
	haichi: Haichi.Haichi,
	partySize: number,
	params: Params?,
	stage: Stages.Stage?,
	kawari: KawariJonin.Hyo?
): Haichi.Haichi
	haichi = KawariJonin.haichiOf(haichi, kawari)
	local hensei = KaseiJonin.henseiOf(haichi, partySize, params, stage)
	local moto = motoButaiOf(haichi)
	if #hensei == 0 and #moto == #haichi.butai then
		return haichi
	end
	for _, item in hensei do
		table.insert(moto, item.butai)
	end
	local result = table.clone(haichi)
	result.butai = moto
	return result
end

-- ステージ stageId の、人数 partySize で出撃したときの配置（Haichi.get に加勢の上忍の部隊を足したもの）。配置が無ければ nil
-- （kawari は haichiOf と同じ）
function KaseiJonin.haichiOfStage(
	stageId: string,
	partySize: number,
	params: Params?,
	kawari: KawariJonin.Hyo?
): Haichi.Haichi?
	local haichi = Haichi.get(stageId)
	if not haichi then
		return nil
	end
	return KaseiJonin.haichiOf(haichi, partySize, params, Stages.get(stageId), kawari)
end

-- ステージ stageId に人数 partySize で足す上忍の編成（henseiOf にステージの配置と定義を渡したもの）。配置が無ければ空
function KaseiJonin.henseiOfStage(stageId: string, partySize: number, params: Params?): { Hensei }
	local haichi = Haichi.get(stageId)
	if not haichi then
		return {}
	end
	return KaseiJonin.henseiOf(haichi, partySize, params, Stages.get(stageId))
end

-- 配置 haichi の将の率いる部隊（加勢の上忍の部隊と、段の効果で後から出す machi の部隊を除く）の、始まる拠点での並びの番号
-- （#196。部隊の ID → 番号）。同じ拠点から始まる 2 隊目からは 1、2…で、拠点の中心からずらして置く（zureOf・ichiOf。前は全部
-- 中心に置いて、率いる将の体が同じ点に重なって出た）。本陣には首領がいるので、本陣から始まる部隊は 1 から。
-- 加勢の上忍の narabi（henseiOf）は、配置の将の数から始まるので、この番号と重ならない
function KaseiJonin.motoNarabiOf(haichi: Haichi.Haichi, stage: Stages.Stage?): { [string]: number }
	local result: { [string]: number } = {}
	local shoOf: { [string]: number } = {}
	if stage then
		for _, gun in { "Mikatagun", "Tekigun" } :: { Gun.Gun } do
			local shuryo = if gun == "Mikatagun" then stage.shuryo.mikatagun else stage.shuryo.tekigun
			local honjin = if shuryo then Haichi.shuryoKyotenOf(haichi, stage, gun) else nil
			if honjin then
				shoOf[honjin] = (shoOf[honjin] or 0) + 1
			end
		end
	end
	for _, butai in motoButaiOf(haichi) do
		-- 持ち場のずれのある部隊（Haichi.luau の mochiba と deruZure。#367）は、拠点の中心でなく持ち場から始まるので数えない
		if butai.jonin and not butai.machi and not butai.deruZure then
			local narabi = shoOf[butai.kyoten] or 0
			shoOf[butai.kyoten] = narabi + 1
			result[butai.id] = narabi
		end
	end
	return result
end

-- 拠点の中心 center に将を出すときの、空いた位置（#196。再起した上忍）。先にいる将 saki のどれも center から hanare より
-- 離れていれば中心。近くにいれば、並びの 1 番から 1 周ぶん（ZureKazu か所）のうち、saki のどれからも hanare 以上離れていて
-- yoi が true を返す（渡さなければ見ない）最初の位置。どこも駄目なら中心
function KaseiJonin.akiOf(
	center: Point,
	sizeX: number,
	sizeZ: number,
	saki: { Point },
	hanare: number,
	yoi: ((point: Point) -> boolean)?,
	params: Params?
): Point
	local p = params or Config.KaseiJonin
	local function aki(point: Point): boolean
		for _, other in saki do
			local dx, dz = other.x - point.x, other.z - point.z
			if dx * dx + dz * dz < hanare * hanare then
				return false
			end
		end
		return true
	end
	if aki(center) then
		return { x = center.x, z = center.z }
	end
	for index = 1, math.max(math.floor(p.ZureKazu), 1) do
		local dx, dz = KaseiJonin.zureOf(index, sizeX, sizeZ, p)
		local point = { x = center.x + dx, z = center.z + dz }
		if aki(point) and (not yoi or yoi(point)) then
			return point
		end
	end
	return { x = center.x, z = center.z }
end

-- 並びの番号 narabi（1 から）の、拠点の中心からのずれ。sizeX・sizeZ は拠点の範囲の大きさ。1周に ZureKazu 人ずつ並べ、
-- 2周目からは半歩ずらして外へ広げる。距離は範囲の短い辺 × ZureWariai を超えない。0 以下は中心（0, 0）
function KaseiJonin.zureOf(narabi: number, sizeX: number, sizeZ: number, params: Params?): (number, number)
	local p = params or Config.KaseiJonin
	local kazu = math.max(math.floor(p.ZureKazu), 1)
	local index = math.floor(narabi)
	if index <= 0 then
		return 0, 0
	end
	local shu = (index - 1) // kazu
	local kaku = ((index - 1) % kazu + shu * 0.5) / kazu * 2 * math.pi
	local kyori = math.min(p.Zure * (shu + 1), math.max(math.min(sizeX, sizeZ) * p.ZureWariai, 0))
	-- 北（-Z）から時計回り
	return math.sin(kaku) * kyori, -math.cos(kaku) * kyori
end

-- 同じ位置の部隊を率いる将が 2 人以上いるときの、将 id の体の戻る位置の、部隊の位置からのずれ（#196）。doshin は同じ位置の
-- 部隊を率いるほかの将の ID（自分は入れない）。ID の順でいちばん前の将は部隊の位置のまま（0, 0）、2 人目からは zureOf と
-- 同じ並べ方（北から時計回りに 1 周 ZureKazu 人、2 周目からは半歩ずらして外へ）で kyori ずつ離す。kyori が 0 以下ならずらさない
function KaseiJonin.doshinZureOf(id: string, doshin: { string }, kyori: number, params: Params?): (number, number)
	if kyori <= 0 then
		return 0, 0
	end
	local mae = 0
	for _, other in doshin do
		if other < id then
			mae += 1
		end
	end
	if mae <= 0 then
		return 0, 0
	end
	local p = params or Config.KaseiJonin
	local kazu = math.max(math.floor(p.ZureKazu), 1)
	local shu = (mae - 1) // kazu
	local kaku = ((mae - 1) % kazu + shu * 0.5) / kazu * 2 * math.pi
	local hanare = kyori * (shu + 1)
	return math.sin(kaku) * hanare, -math.cos(kaku) * hanare
end

-- 加勢の上忍の部隊を置く位置。center は拠点の中心、narabi は編成の narabi。narabi が 0 なら中心。1 以上なら、narabi 番目のずれから
-- 順に1周ぶん（ZureKazu か所）を見て、yoi が true を返す最初の位置（yoi を渡さなければ narabi 番目）。どこも駄目なら中心。
-- 位置と、選んだ並びの番号（中心は 0）を返す
function KaseiJonin.ichiOf(
	center: Point,
	sizeX: number,
	sizeZ: number,
	narabi: number,
	yoi: ((point: Point) -> boolean)?,
	params: Params?
): (Point, number)
	local p = params or Config.KaseiJonin
	local first = math.floor(narabi)
	if first <= 0 then
		return { x = center.x, z = center.z }, 0
	end
	local kazu = math.max(math.floor(p.ZureKazu), 1)
	for index = first, first + kazu - 1 do
		local dx, dz = KaseiJonin.zureOf(index, sizeX, sizeZ, p)
		local point = { x = center.x + dx, z = center.z + dz }
		if not yoi or yoi(point) then
			return point, index
		end
	end
	return { x = center.x, z = center.z }, 0
end

return KaseiJonin
