--!strict
-- 出撃したときの足場の診断（#117 の PM判断 10/18 11:24）。再出撃で人を立たせる場所（拠点と退避地点の目印）ごとに、
-- 出撃した順の人を立たせる点の候補（Saishutsugeki.kyotenPointsOf・taihiPointsOf。ずらした位置と、中心か目印の位置）の
-- 足場を調べ、どの順の人も立てない場所と、一部の順の人が立てない場所を開発用の警告の文にする。
-- Roblox の API は使わない（足場の面はサーバーが光線で調べて渡す。SaishutsugekiService）。
--
-- - 地形の不備だけを見る。敵の近さ（危険）は見ない（再出撃のたびに Saishutsugeki.ikisaki が見る）。
--   拠点はどちらの軍のものも調べる（制圧で持ち主が変わる）
-- - 順 i の人が立てないのは、再出撃と同じく、ずらした位置にも中心（目印の位置）にも立てないとき
-- - 位置を読み込めていない場所は調べず、検査未完了（Mikanryo）にする。地形の不備とは扱わない
-- - 同じ警告は重ねて出さない（keyOf の鍵を呼ぶ側が覚える）。診断は知らせるだけで、出撃の拒否や負けの条件にしない
-- - 本陣の退避側（Saishutsugeki.taihiOf）は敵の位置で変わるので調べない

local Config = require("./Config")
local Saishutsugeki = require("./Saishutsugeki")

-- 調べる場所。Kyoten は拠点、TaihiChiten は退避地点の目印
export type Kind = "Kyoten" | "TaihiChiten"

-- 診断の結果。Ok はどの順の人も立てる、Ichibu は立てない順の人がいる、Nashi はどの順の人も立てない、
-- Mikanryo は位置を読み込めず調べていない
export type Status = "Ok" | "Ichibu" | "Nashi" | "Mikanryo"

-- 調べた点。order はずらした位置の順（1から）で、0 は中心（退避地点は目印の位置）
export type Ten = {
	order: number,
	x: number,
	z: number,
	-- 立てる面の高さ。立てなければ nil
	y: number?,
	-- 立てない理由。立てれば nil
	reason: Saishutsugeki.AshibaReason?,
}

export type Kekka = {
	kind: Kind,
	id: string,
	status: Status,
	-- 立てない順（1から）
	tatenai: { number },
	-- 調べた点（ずらした位置を順に、最後に中心）
	ten: { Ten },
	-- 目印の高さ（足場はこの高さに一番近い面を選ぶ）。Mikanryo なら nil
	y: number?,
	-- 調べていない理由（Mikanryo のとき）
	mikanryo: string?,
}

-- (x, z) の面を上から順に返す
export type Probe = (x: number, z: number) -> { Saishutsugeki.Men }

local AshibaShindan = {}

-- 足場の理由の、警告に書く名前
AshibaShindan.REASON_LABELS = {
	NoGround = "地面なし",
	Slope = "傾き",
	Headroom = "頭上",
	NoExit = "出口なし",
} :: { [string]: string }

local KIND_LABELS: { [Kind]: string } = { Kyoten = "拠点", TaihiChiten = "退避地点" }
local CENTER_LABELS: { [Kind]: string } = { Kyoten = "中心", TaihiChiten = "目印の位置" }

local function sameAt(a: { x: number, z: number }, b: { x: number, z: number }): boolean
	return math.abs(a.x - b.x) < 1e-6 and math.abs(a.z - b.z) < 1e-6
end

local function shindanOf(
	kind: Kind,
	id: string,
	center: Saishutsugeki.Point,
	expectedY: number,
	pointsOf: (index: number) -> { Saishutsugeki.Point },
	probe: Probe,
	count: number,
	params: Saishutsugeki.Params?
): Kekka
	local ten: { Ten } = {}
	local function find(point: Saishutsugeki.Point): Ten?
		for _, done in ten do
			if sameAt(done, point) then
				return done
			end
		end
		return nil
	end
	-- 同じ点は1回だけ調べる
	local function check(point: Saishutsugeki.Point, order: number)
		if find(point) then
			return
		end
		local ashiba = Saishutsugeki.ashibaOf(probe(point.x, point.z), expectedY, params)
		table.insert(ten, { order = order, x = point.x, z = point.z, y = ashiba.y, reason = ashiba.reason })
	end
	for index = 1, count do
		for _, point in pointsOf(index) do
			if not sameAt(point, center) then
				check(point, index)
			end
		end
	end
	check(center, 0)

	local tatenai: { number } = {}
	for index = 1, count do
		local standable = false
		for _, point in pointsOf(index) do
			local done = find(point)
			if done and done.y ~= nil then
				standable = true
				break
			end
		end
		if not standable then
			table.insert(tatenai, index)
		end
	end
	local status: Status = if #tatenai == 0 then "Ok" elseif #tatenai >= count then "Nashi" else "Ichibu"
	return { kind = kind, id = id, status = status, tatenai = tatenai, ten = ten, y = expectedY, mikanryo = nil }
end

-- 拠点 kyoten の足場の診断。count は並べる人数（省くとパーティーの上限人数）
function AshibaShindan.kyoten(
	kyoten: Saishutsugeki.KyotenInput,
	probe: Probe,
	count: number?,
	params: Saishutsugeki.Params?
): Kekka
	return shindanOf(
		"Kyoten",
		kyoten.id,
		{ x = kyoten.x, z = kyoten.z },
		kyoten.y or 0,
		function(index: number): { Saishutsugeki.Point }
			return Saishutsugeki.kyotenPointsOf(kyoten, index)
		end,
		probe,
		count or Config.Party.MaxMembers,
		params
	)
end

-- 退避地点の目印 chiten の足場の診断。count は並べる人数（省くとパーティーの上限人数）
function AshibaShindan.taihi(
	chiten: Saishutsugeki.TaihiChitenInput,
	probe: Probe,
	count: number?,
	params: Saishutsugeki.Params?
): Kekka
	return shindanOf(
		"TaihiChiten",
		chiten.id,
		{ x = chiten.x, z = chiten.z },
		chiten.y,
		function(index: number): { Saishutsugeki.Point }
			return Saishutsugeki.taihiPointsOf(chiten, index)
		end,
		probe,
		count or Config.Party.MaxMembers,
		params
	)
end

-- 位置を読み込めず調べていない場所（検査未完了）
function AshibaShindan.mikanryo(kind: Kind, id: string, reason: string): Kekka
	return { kind = kind, id = id, status = "Mikanryo", tatenai = {}, ten = {}, y = nil, mikanryo = reason }
end

-- 同じ警告を重ねて出さないための鍵。立てる（Ok）なら nil。場所・結果・立てない順・点ごとの理由が同じなら同じ鍵
function AshibaShindan.keyOf(stageId: string, kekka: Kekka): string?
	if kekka.status == "Ok" then
		return nil
	end
	local parts =
		{ stageId, kekka.kind, kekka.id, kekka.status, table.concat(kekka.tatenai, ","), kekka.mikanryo or "" }
	for _, ten in kekka.ten do
		table.insert(parts, `{ten.order}:{ten.reason or "-"}`)
	end
	return table.concat(parts, "|")
end

local function tenText(kekka: Kekka, ten: Ten): string
	local label = if ten.order == 0 then CENTER_LABELS[kekka.kind] else `{ten.order}人目`
	local state = if ten.reason
		then `足場（{AshibaShindan.REASON_LABELS[ten.reason] or ten.reason}）`
		else "立てる"
	return string.format("%s (%.1f, %.1f, %.1f) %s", label, ten.x, kekka.y or 0, ten.z, state)
end

-- 立てない順の書き方（1・3人目）
local function ordersText(orders: { number }): string
	local parts = {}
	for _, order in orders do
		table.insert(parts, tostring(order))
	end
	return `{table.concat(parts, "・")}人目`
end

-- 開発用の警告の文。立てる（Ok）なら nil。位置は (x, 目印の高さ, z)
function AshibaShindan.textOf(stageId: string, kekka: Kekka): string?
	if kekka.status == "Ok" then
		return nil
	end
	local head = `[Saishutsugeki] 足場の診断（{stageId}）: {KIND_LABELS[kekka.kind]} {kekka.id} は`
	if kekka.status == "Mikanryo" then
		return `{head}、{kekka.mikanryo or "位置を読み込めていない"}ので調べていない（検査未完了）`
	end
	local center = CENTER_LABELS[kekka.kind]
	local parts = {}
	for _, ten in kekka.ten do
		-- 一部の順だけ立てないときは、その順のずらした位置と中心だけを書く
		if kekka.status == "Nashi" or ten.order == 0 or table.find(kekka.tatenai, ten.order) then
			table.insert(parts, tenText(kekka, ten))
		end
	end
	local detail = table.concat(parts, "、")
	if kekka.status == "Nashi" then
		return `{head}、どの順の人も、ずらした位置にも{center}にも立てない（{detail}）。再出撃の行き先にならない`
	end
	return `{head}、{ordersText(kekka.tatenai)}が、ずらした位置にも{center}にも立てない（{detail}）。その人はほかの場所から出る`
end

-- 診断の1行のまとめ。fresh は新しく出した警告の数、skipped は出した警告と同じで省いた数
function AshibaShindan.summaryOf(stageId: string, list: { Kekka }, fresh: number, skipped: number): string
	local places: { [Kind]: number } = { Kyoten = 0, TaihiChiten = 0 }
	local statuses: { [Status]: number } = { Ok = 0, Ichibu = 0, Nashi = 0, Mikanryo = 0 }
	for _, kekka in list do
		places[kekka.kind] += 1
		statuses[kekka.status] += 1
	end
	return `[Saishutsugeki] 足場の診断（{stageId}）: 拠点 {places.Kyoten} か所と退避地点 {places.TaihiChiten} か所を見た`
		.. `（どの順の人も立てない {statuses.Nashi}、一部の順の人が立てない {statuses.Ichibu}、検査未完了 {statuses.Mikanryo}）。`
		.. `新しい警告 {fresh}、出した警告と同じで省いた {skipped}`
end

return AshibaShindan
