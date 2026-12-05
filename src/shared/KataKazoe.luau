--!strict
-- 上忍と首領の個体が出し始めた型を、人物ごと・型ごとに数える（#332 の確認用。「部隊の将が人物の型だけを出し、上忍の共通の型を
-- 出していないか」を、戦わせた後の 1 行で読む）。数えるだけで、型の抽選・待ち・予兆・当たりは変えない。JoninKotaiService が
-- 型を出し始めた時（判定のある型も、見た目だけの型も）に書き、窓口の DumpKataKazu で読む。Roblox の API は使わない。
--
-- - 1 回ごとに、キャラクター ID・型 ID と、その時に個体へ書いた骨の動きの名前（Ugoki.luau の UgokiMei。書かなかったら nil）を渡す。
--   骨の動きを書かない型（上忍の共通の型など）を出しても個体の UgokiMei は前の値のまま残るので、UgokiMei だけを見ても
--   共通の型を出したかは分からない。型 ID で数え、骨の動きを書かなかった回数を別に持つ
-- - まとめ（matomeOf）は ASCII の 1 行。「byo=60.0 KariRei=ReiKaeshi:4,ReiMawari:1,ReiNagi:5 KariYui=- ugokiNashi=0」の形
--   （人物は渡した順か ID の順、型は ID の順）。骨の動きを書かなかった型は回数の後ろに !、書いた名前が型 ID と違う型は
--   「型 ID:回数/名前」。出していない人物は -。ugokiNashi は、並べた人物が骨の動きを書かずに出した型の回数の合計

export type Kiroku = {
	-- 出し始めた回数
	kai: number,
	-- 骨の動きを書かなかった回数
	nashi: number,
	-- 最後に書いた骨の動きの名前（書いたことが無ければ nil）
	mei: string?,
}

export type Hyo = {
	-- 数え始めた時刻（秒。呼ぶ側の時計）
	hajime: number,
	-- キャラクター ID → 型 ID → 記録
	hito: { [string]: { [string]: Kiroku } },
}

local KataKazoe = {}

-- 空の表。now は数え始めた時刻（秒）
function KataKazoe.new(now: number?): Hyo
	return { hajime = now or 0, hito = {} }
end

-- 数え直す（記録を消し、数え始めた時刻を now にする）。消した回数（出し始めた回数の合計）を返す
function KataKazoe.kesu(hyo: Hyo, now: number): number
	local kai = 0
	for _, kata in hyo.hito do
		for _, kiroku in kata do
			kai += kiroku.kai
		end
	end
	hyo.hito = {}
	hyo.hajime = now
	return kai
end

-- キャラクター characterId が型 kataId を出し始めた。mei はその時に個体へ書いた骨の動きの名前（書かなかったら nil）
function KataKazoe.kazoeru(hyo: Hyo, characterId: string, kataId: string, mei: string?)
	local kata = hyo.hito[characterId]
	if not kata then
		kata = {}
		hyo.hito[characterId] = kata
	end
	local kiroku = kata[kataId]
	if not kiroku then
		kiroku = { kai = 0, nashi = 0, mei = nil }
		kata[kataId] = kiroku
	end
	kiroku.kai += 1
	if mei then
		kiroku.mei = mei
	else
		kiroku.nashi += 1
	end
end

-- 並べた人物が、骨の動きを書かずに出した型の回数の合計。ids を省くと全員
function KataKazoe.ugokiNashiOf(hyo: Hyo, ids: { string }?): number
	local nashi = 0
	local function tasu(kata: { [string]: Kiroku }?)
		for _, kiroku in kata or {} do
			nashi += kiroku.nashi
		end
	end
	if ids then
		local mita: { [string]: boolean } = {}
		for _, id in ids do
			if not mita[id] then
				mita[id] = true
				tasu(hyo.hito[id])
			end
		end
	else
		for _, kata in hyo.hito do
			tasu(kata)
		end
	end
	return nashi
end

-- まとめの 1 行（ASCII。形はファイルの頭のとおり）。now は今の時刻（秒）。ids を省くと、出した人物の全員を ID の順に並べる
function KataKazoe.matomeOf(hyo: Hyo, now: number, ids: { string }?): string
	local narabi: { string } = {}
	if ids then
		narabi = ids
	else
		for id in hyo.hito do
			table.insert(narabi, id)
		end
		table.sort(narabi)
	end
	local parts = { string.format("byo=%.1f", math.max(now - hyo.hajime, 0)) }
	for _, id in narabi do
		local kata = hyo.hito[id] or {}
		local kataIds: { string } = {}
		for kataId in kata do
			table.insert(kataIds, kataId)
		end
		table.sort(kataIds)
		local list: { string } = {}
		for _, kataId in kataIds do
			local kiroku = kata[kataId]
			local ato = if kiroku.nashi > 0 then "!" elseif kiroku.mei ~= kataId then `/{kiroku.mei}` else ""
			table.insert(list, `{kataId}:{kiroku.kai}{ato}`)
		end
		table.insert(parts, `{id}={if #list > 0 then table.concat(list, ",") else "-"}`)
	end
	table.insert(parts, `ugokiNashi={KataKazoe.ugokiNashiOf(hyo, ids)}`)
	return table.concat(parts, " ")
end

return KataKazoe
