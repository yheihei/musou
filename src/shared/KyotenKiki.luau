--!strict
-- 味方軍の前線の拠点の危機の案内（#134 の PM判断 2026-11-15 11:45）の判断と、画面に出す文。Roblox の API は使わない。
-- 陥落の知らせではなく、陥落の前に「どの拠点へ救援が要るか」を1回だけ出す。数値と対象の拠点は Config.luau の KyotenKiki 節。
-- サーバーの KyotenKikiService が間隔ごとに拠点の標本（軍・耐久の割合・攻める軍がいるか）を渡し、出すと決まったら拠点の
-- Configuration の Attribute（ATTRIBUTE）に連番を書く。画面は秘計の知らせと同じ並び（HikeiNoticeController）に、拠点の制圧の
-- 知らせと同じく Attribute の変化を見て出す（新しい Remote と画面部品は作らない）。
--
-- - 危険は、自分の軍の拠点で、攻める軍が範囲の中にいて、耐久が上限の TaikyuRate 以下（既存の「救援が要る」と同じ材料）
-- - 危険が Tsuzuku 秒続いたら出す。危険が切れたら続いた秒を 0 から数え直す（軽い接触・点滅では出さない）
-- - 1回の出撃で拠点ごとに1回だけ（連打しない）。自分の軍の拠点でない間（陥落の後）は数えず、出さない
-- - 味方軍の拠点への接近の台詞（伊賀1は門前の B41・B42）を出してから SerifuMachi 秒の間は、出さずに保留する（1回を使わない）。
--   危険が続いていれば明けてから出し、保留の間に危険が切れたら数え直す
-- - 対象の拠点はステージごとの表（Taisho）にある拠点だけ。表に無いステージは何も出さない
-- - まとめる比較案（Matomeru。既定は切。#134 の PM判断 2026-11-15 13:45）: 短い間隔で危険になった拠点を、拠点名を残した1件
--   （「竹林・川辺が危ない！ 救援を」）にまとめる（susumeruMina）。1件目が出せるようになったとき、ほかの対象の拠点が危険の
--   数え中で、あと MatomeMachi 秒以内に続く秒へ届くなら、その秒数まで1件目を待たせ（集め待ち）、その間に届いた拠点と一緒に出す。
--   待つ間に数え中の拠点が無くなれば（相手の危険が切れた）その時点で1件目だけを出す。届く拠点が無ければ待たずにすぐ出す。台詞で保留していた複数の拠点は、
--   明けたときに1件にまとめる。出した案内は差し替えず、後から危険になった拠点は別の1件。待ちの間に危険が切れた拠点は
--   数え直す（台詞の保留と同じ）。拠点名は表（Taisho）の順に並べる

local Config = require("./Config")
local Gun = require("./Gun")
local GundanNotice = require("./GundanNotice")
local Moji = require("./Moji")

export type Params = Config.KyotenKikiSection

-- 間隔ごとの拠点の標本
export type Hyohon = {
	-- 拠点の今の軍
	gun: Gun.Gun?,
	-- 耐久の、今の所属の上限に対する割合
	taikyuRate: number,
	-- 攻める軍が範囲の中にいるか
	kogeki: boolean,
}

-- 拠点ごとの判断の状態
export type Jotai = {
	-- 前の標本が危険だったか
	kiken: boolean,
	-- 危険が続いた秒
	tsuzuki: number,
	-- 台詞と重なって保留した秒（危険が切れたら 0）
	horyu: number,
	-- この出撃でもう出したか
	sunda: boolean,
}

-- 集め待ちの状態（ステージに1つ）。machi は1件目が出せるようになってから待った秒（待っていなければ nil）
export type Matome = {
	machi: number?,
}

-- 出すと決まった1件の案内。ids は一緒に出す拠点（表の順。1つなら単独）、machi は集め待ちで待った秒
export type Annai = {
	ids: { string },
	machi: number,
}

local KyotenKiki = {}

-- 拠点の Configuration（ReplicatedStorage.Kyoten の下）に書く Attribute。値は案内の連番（数値）
KyotenKiki.ATTRIBUTE = "KikiAnnai"
-- まとめた案内で一緒に出す、ほかの拠点の ID（"," 区切りの文字列。単独なら空）。連番を書く拠点の Configuration に、連番より先に書く
KyotenKiki.ATTRIBUTE_ISSHO = "KikiAnnaiIssho"

function KyotenKiki.new(): Jotai
	return { kiken = false, tsuzuki = 0, horyu = 0, sunda = false }
end

function KyotenKiki.newMatome(): Matome
	return { machi = nil }
end

-- ステージの対象の拠点 ID。表に無ければ空
function KyotenKiki.taishoOf(stageId: string?, params: Params?): { string }
	local p = params or Config.KyotenKiki
	return if stageId then p.Taisho[stageId] or {} else {}
end

-- 標本が危険か（軍 playerGun の拠点で、攻める軍がいて、耐久が割合以下）
function KyotenKiki.kikenKa(hyohon: Hyohon, playerGun: Gun.Gun, params: Params?): boolean
	local p = params or Config.KyotenKiki
	return hyohon.gun == playerGun and hyohon.kogeki and hyohon.taikyuRate <= p.TaikyuRate
end

-- 味方軍の拠点への接近の台詞を出してからの秒 serifuKara（出していなければ nil）で、案内が台詞と重なるか
function KyotenKiki.kasanaruKa(serifuKara: number?, params: Params?): boolean
	local p = params or Config.KyotenKiki
	return serifuKara ~= nil and serifuKara < p.SerifuMachi
end

-- 前の標本から dt 秒たった標本で危険の続いた秒を進め、案内を出せる状態（危険が続く秒に届き、まだ出していない）かを返す
local function kazoeru(jotai: Jotai, hyohon: Hyohon, dt: number, playerGun: Gun.Gun, p: Params): boolean
	if not KyotenKiki.kikenKa(hyohon, playerGun, p) then
		jotai.kiken = false
		jotai.tsuzuki = 0
		jotai.horyu = 0
		return false
	end
	-- 危険になった最初の標本は 0 秒から数える
	if jotai.kiken then
		jotai.tsuzuki += math.max(dt, 0)
	end
	jotai.kiken = true
	return not jotai.sunda and jotai.tsuzuki >= p.Tsuzuku
end

-- 前の標本から dt 秒たった標本で状態を進め、今案内を出すかを返す（状態を書き換える）。kasanaru は台詞と重なるか
function KyotenKiki.susumeru(
	jotai: Jotai,
	hyohon: Hyohon,
	dt: number,
	kasanaru: boolean,
	playerGun: Gun.Gun,
	params: Params?
): boolean
	local p = params or Config.KyotenKiki
	if not kazoeru(jotai, hyohon, dt, playerGun, p) then
		return false
	end
	if kasanaru then
		jotai.horyu += math.max(dt, 0)
		return false
	end
	jotai.sunda = true
	return true
end

-- 対象の拠点 ids（表の順）をまとめて dt 秒進め、今出す案内を返す（状態を書き換える）。jotaiOf・hyohonOf は拠点 ID から引く
-- 状態と標本で、どちらかが無い拠点は飛ばす。Matomeru が切なら、拠点ごとの susumeru と同じ結果（拠点ごとに1件）。
-- 入なら、出せる拠点を1件にまとめる（先頭のコメントの「まとめる比較案」）
function KyotenKiki.susumeruMina(
	matome: Matome,
	ids: { string },
	jotaiOf: { [string]: Jotai },
	hyohonOf: { [string]: Hyohon },
	dt: number,
	kasanaru: boolean,
	playerGun: Gun.Gun,
	params: Params?
): { Annai }
	local p = params or Config.KyotenKiki
	local result: { Annai } = {}
	if not p.Matomeru then
		matome.machi = nil
		for _, id in ids do
			local jotai, hyohon = jotaiOf[id], hyohonOf[id]
			if jotai and hyohon and KyotenKiki.susumeru(jotai, hyohon, dt, kasanaru, playerGun, p) then
				table.insert(result, { ids = { id }, machi = 0 })
			end
		end
		return result
	end

	-- 先に全部の拠点の秒を進めてから決める（表の順で結果が変わらないように）
	local deseru: { string } = {}
	-- 数え中の拠点があるかと、その中で続く秒までの残りがいちばん短い秒
	local kazoechu = false
	local nokori = math.huge
	for _, id in ids do
		local jotai, hyohon = jotaiOf[id], hyohonOf[id]
		if not jotai or not hyohon then
			continue
		end
		if kazoeru(jotai, hyohon, dt, playerGun, p) then
			table.insert(deseru, id)
		elseif jotai.kiken and not jotai.sunda then
			kazoechu = true
			nokori = math.min(nokori, p.Tsuzuku - jotai.tsuzuki)
		end
	end
	if #deseru == 0 then
		matome.machi = nil
		return result
	end
	if kasanaru then
		-- 台詞の保留。集め待ちはやめ、明けたときに出せる拠点をまとめる
		matome.machi = nil
		for _, id in deseru do
			jotaiOf[id].horyu += math.max(dt, 0)
		end
		return result
	end
	local machi = matome.machi
	if machi == nil then
		-- 1件目が出せるようになった。待つかは、ここで1回だけ決める
		if kazoechu and nokori <= p.MatomeMachi then
			matome.machi = 0
			return result
		end
		machi = 0
	else
		machi += math.max(dt, 0)
		if kazoechu and machi < p.MatomeMachi then
			matome.machi = machi
			return result
		end
	end
	matome.machi = nil
	for _, id in deseru do
		jotaiOf[id].sunda = true
	end
	table.insert(result, { ids = deseru, machi = machi })
	return result
end

-- 画面に出す文。name は拠点の表示名
function KyotenKiki.titleOf(name: string): string
	return Moji.get("KyotenKiki.Title", { kyoten = name })
end

-- まとめた案内の文。names は拠点の表示名（表の順）。1つなら titleOf と同じ
function KyotenKiki.matomeTitleOf(names: { string }): string
	if #names == 2 then
		return Moji.get("KyotenKiki.TitleMatome", { kyoten1 = names[1], kyoten2 = names[2] })
	elseif #names > 2 then
		return Moji.get("KyotenKiki.TitleOoi", { kyoten = GundanNotice.narabiOf(names) })
	end
	return KyotenKiki.titleOf(names[1] or "")
end

-- 案内の文が入らない幅の時に使う短い文（「救援を」を省く）
function KyotenKiki.tanTitleOf(names: { string }): string
	return Moji.get("KyotenKiki.Tan", { kyoten = GundanNotice.narabiOf(names) })
end

-- 一緒に出す拠点の ID を Attribute（ATTRIBUTE_ISSHO）の文字列にする・戻す
function KyotenKiki.isshoToText(ids: { string }): string
	return table.concat(ids, ",")
end

function KyotenKiki.isshoFromText(text: unknown): { string }
	if type(text) ~= "string" or text == "" then
		return {}
	end
	return string.split(text, ",")
end

return KyotenKiki
