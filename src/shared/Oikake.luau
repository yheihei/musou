--!strict
-- 逃げる相手を、道をたどって追う将の判断（#682 の本人の依頼 2026-12-27「さくや、こはく、その他の追撃武将も引き続き追ってきて。
-- なんか追ってくるのが遅かった」）。段の表の欄 oikake（OiteDan・KyotekiOu）の行の将が使う。Roblox の API は使わない。逃げる道は
-- 段の表の oikakeMichi（拠点 ID を逃げる順に並べたもの）、距離は Config.luau の OiteMugen 節（OiModori・OiHanare・KadoHanare・MonMae）と
-- Hoshin 節の MichiHanare、動かすのは ChokkoService.oikakeru
--
-- - 相手が近ければ（まっすぐの距離か、下の道のりの差の、短い方が OiModori まで詰めたら、OiHanare より離れるまで）、まっすぐ追って戦う。
--   道のりの差も見るのは、谷の端と端にいる時に、前後を決めて行き過ぎないため
-- - 離れていれば、相手のいる側の次の拠点へ直行する（途中で戦わない）。どちらが前かは、まっすぐの向きでなく、oikakeMichi の拠点の中心と
--   経由点をつないだ折れ線に自分と相手を写して、始めからの道のりの大小で決める（写し方は Butai.utsusu）。U 字の道では、まっすぐだと
--   尾根と関の壁に当たる
--   - 次の拠点は、相手の側へ道をたどって最初の、自分が範囲の中にいない拠点。途中で相手に近づけば、上の「近ければ」になる
--   - 次の拠点との間に閉じた関がある時と、その先に拠点が無い時は、道の曲がり角をたどって相手へ向かう。閉じた関の向こうへは行かず、
--     口の手前（MonMae）で待つ
-- - 折れ線から MichiHanare より離れた人は、道の外にいる。道の外とつながる口は道の始めの拠点だけとみなす（甲賀2 の橋向こうの陣）
--   - 自分だけ外なら始めの拠点へ直行する
--   - 相手が外なら（自分は外でも中でも）、ステージの全部の拠点のうち相手にいちばん近い拠点へ直行し、自分のいちばん近い拠点も同じに
--     なったら、まっすぐ追う。まっすぐだけだと尾根に当たり、始めの拠点へ戻してから追うと、その範囲を出るたびに戻って往復した。
--     いちばん近い拠点が同じ場所は凸なので、まっすぐ追う間に、判断が元へ戻らない
--   - 道の終わりより先へ出た人（いちばん近い所が道の終わり）は、離れていても道の上とみなす（始めの拠点へ戻らない）
-- - 相手が何人もいる時は、いちばん近い人（近ければまっすぐ、離れていれば道のりで測る）。道のりで選ぶので、向かっている間に相手が
--   入れ替わって行ったり来たりしない

local Butai = require("./Butai")
local Config = require("./Config")
local Mon = require("./Mon")
local OiteMugen = require("./OiteMugen")

local Oikake = {}

export type Ten = OiteMugen.Ten

-- 拠点の中心
export type Center = { id: string, x: number, z: number }

-- 逃げる道。ten は拠点の中心と経由点を順につないだ折れ線、s は ten ごとの始めからの道のり、kyoten は拠点の道のり（逃げる順）。
-- zenbu はステージの全部の拠点の中心（道の外の相手へ向かう時に使う）
export type Michi = { ten: { Ten }, s: { number }, kyoten: { { id: string, s: number } }, zenbu: { Center } }

export type Params = { OiHanare: number, OiModori: number, KadoHanare: number, MonMae: number, MichiHanare: number }

-- 判断の結果。kyoten があれば、その拠点へ直行する。無ければ saki へ向かいながら戦う。chikai は、近い相手をまっすぐ追っているか（次の判断に
-- 渡す）。aite は選んだ相手の位置、jibunS・aiteS は始めからの道のり（道の外なら nil。窓口用）
export type Handan = {
	kyoten: string?,
	saki: Ten?,
	chikai: boolean,
	aite: Ten,
	jibunS: number?,
	aiteS: number?,
}

local function kiteiParams(): Params
	local p = Config.OiteMugen
	return {
		OiHanare = p.OiHanare,
		OiModori = p.OiModori,
		KadoHanare = p.KadoHanare,
		MonMae = p.MonMae,
		MichiHanare = Config.Hoshin.MichiHanare,
	}
end

-- 拠点 ID の並び narabi を逃げる道にする。centerOf は拠点の中心、tsunagariList は経由点の入ったつながり。拠点が 2 つより少ない・
-- 配置に無い・隣どうしがつながっていなければ nil（表の検査は OiteMugen.check）。zenbu はステージの全部の拠点の ID
function Oikake.michiOf(
	narabi: { string },
	centerOf: (kyoten: string) -> Ten?,
	tsunagariList: { Butai.Tsunagari },
	zenbu: { string }
): Michi?
	local michi: Michi = { ten = {}, s = {}, kyoten = {}, zenbu = {} }
	for _, id in zenbu do
		local center = centerOf(id)
		if center then
			table.insert(michi.zenbu, { id = id, x = center.x, z = center.z })
		end
	end
	local function tasu(ten: Ten)
		local mae = michi.ten[#michi.ten]
		table.insert(michi.s, if mae then michi.s[#michi.s] + Butai.distance(mae, ten) else 0)
		table.insert(michi.ten, { x = ten.x, z = ten.z })
	end
	for index, id in narabi do
		local center = centerOf(id)
		local keiyuten = if index > 1 then Butai.keiyutenBetween(tsunagariList, narabi[index - 1], id) else {}
		if not center or not keiyuten then
			return nil
		end
		for _, ten in keiyuten do
			tasu(ten)
		end
		tasu(center)
		table.insert(michi.kyoten, { id = id, s = michi.s[#michi.s] })
	end
	return if #michi.kyoten >= 2 then michi else nil
end

-- 位置 ten の、道の始めからの道のり。道から hanare より離れていれば nil（道の外）。いちばん近い所が道の終わりなら、離れていても終わりの
-- 道のり
function Oikake.michinoriOf(michi: Michi, ten: Ten, hanare: number): number?
	local kukan, saki, gap = Butai.utsusu(michi.ten, ten)
	local s = michi.s[kukan] + saki
	return if gap <= hanare or s >= michi.s[#michi.s] then s else nil
end

-- 位置 ten にいちばん近い拠点（ステージの全部の拠点の中心から）。拠点が無ければ nil
local function moyoriOf(michi: Michi, ten: Ten): string?
	local id: string? = nil
	local chikasa = math.huge
	for _, kyoten in michi.zenbu do
		local kyori = Butai.distance(ten, kyoten)
		if kyori < chikasa then
			id, chikasa = kyoten.id, kyori
		end
	end
	return id
end

-- 道のり s から道のり made まで（どちら向きでも）の間にある折れ線の点を、たどる順に返す（両端は含まない）
local function aidaOf(michi: Michi, s: number, made: number): { Ten }
	local result: { Ten } = {}
	for index, ten in michi.ten do
		if michi.s[index] > math.min(s, made) and michi.s[index] < math.max(s, made) then
			table.insert(result, if made > s then #result + 1 else 1, ten)
		end
	end
	return result
end

-- 自分 jibun（範囲の中にいる拠点 naka。無ければ nil）が、道 michi で相手 aiteList を追う今の判断（先頭のコメント）。maeChikai は前の
-- 判断の chikai、tojitaMon は閉じている関の壁の線（michi と同じ座標）。相手がいなければ nil
function Oikake.handan(
	michi: Michi,
	jibun: Ten,
	naka: string?,
	aiteList: { Ten },
	maeChikai: boolean,
	tojitaMon: { Mon.Kabe },
	params: Params?
): Handan?
	local p = params or kiteiParams()
	local hajime = michi.ten[1]
	local jibunS = Oikake.michinoriOf(michi, jibun, p.MichiHanare)
	-- 大きい拠点の隅は、線から離れていても道の上
	for _, kyoten in michi.kyoten do
		if jibunS == nil and kyoten.id == naka then
			jibunS = kyoten.s
		end
	end

	local aite: Ten? = nil
	local aiteS: number? = nil
	local chikasa = math.huge
	for _, ten in aiteList do
		local s = Oikake.michinoriOf(michi, ten, p.MichiHanare)
		local kyori = Butai.distance(jibun, ten)
		if kyori > p.OiHanare then
			if jibunS and s then
				kyori = math.max(math.abs(s - jibunS), kyori)
			elseif jibunS then
				kyori = jibunS + Butai.distance(hajime, ten)
			elseif s then
				kyori = Butai.distance(jibun, hajime) + s
			end
		end
		if kyori < chikasa then
			aite, aiteS, chikasa = ten, s, kyori
		end
	end
	if not aite then
		return nil
	end
	local mato = aite :: Ten

	local function ou(saki: Ten, chikai: boolean): Handan
		return {
			kyoten = nil,
			saki = OiteMugen.oisakiOf(jibun, { saki }, tojitaMon, p.MonMae),
			chikai = chikai,
			aite = mato,
			jibunS = jibunS,
			aiteS = aiteS,
		}
	end
	local function chokko(kyoten: string): Handan
		return { kyoten = kyoten, saki = nil, chikai = false, aite = mato, jibunS = jibunS, aiteS = aiteS }
	end

	local sa = if jibunS and aiteS then math.abs(aiteS - jibunS) else math.huge
	if math.min(Butai.distance(jibun, mato), sa) <= (if maeChikai then p.OiHanare else p.OiModori) then
		return ou(mato, true)
	end
	if not aiteS then
		-- 道の外の相手: いちばん近い拠点まで直行し、同じ拠点のそばに来たら、まっすぐ
		local moyori = moyoriOf(michi, mato)
		return if not moyori
				or moyori == naka
				or moyori == moyoriOf(michi, jibun)
			then ou(mato, false)
			else chokko(moyori)
	end
	if not jibunS then
		return chokko(michi.kyoten[1].id)
	end

	-- 相手の側の、次の拠点。途中に閉じた関が無ければ直行する
	local mae = aiteS > jibunS
	local tsugi: { id: string, s: number }? = nil
	for _, kyoten in michi.kyoten do
		if kyoten.id == naka or (if mae then kyoten.s <= jibunS else kyoten.s >= jibunS) then
			continue
		end
		-- 前へは最初、後ろへは最後に見つかる拠点が、いちばん近い
		if not mae or not tsugi then
			tsugi = kyoten
		end
	end
	if tsugi then
		local ima = jibun
		local tojita = false
		local tochu = aidaOf(michi, jibunS, tsugi.s)
		table.insert(tochu, michi.ten[table.find(michi.s, tsugi.s) or 1])
		for _, ten in tochu do
			for _, mon in tojitaMon do
				tojita = tojita or Mon.hedateru(mon, ima.x, ima.z, ten.x, ten.z)
			end
			ima = ten
		end
		if not tojita then
			return chokko(tsugi.id)
		end
	end
	-- 直行できる拠点が無い: 曲がり角をたどって相手へ。もう着く角は飛ばして、その次へ
	for _, ten in aidaOf(michi, jibunS, aiteS) do
		if Butai.distance(jibun, ten) > p.KadoHanare then
			return ou(ten, false)
		end
	end
	return ou(mato, false)
end

return Oikake
