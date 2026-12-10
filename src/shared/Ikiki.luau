--!strict
-- 持ち場を行き来する将（#452 の PM判断。伊賀4 のイチヤの伝令）。配置の部隊の欄 ikiki（Haichi.luau。拠点 ID の並び）を書いた
-- 防衛の上忍の部隊は、並びの拠点を順に回る。人物・ステージ ID では分けない（欄のある部隊だけ動く）。Roblox に依存しない。
--
-- - 今の行き先は並びの番 ban の拠点。将がその拠点の中心から Config.luau の Ikiki 節の TsukuHankei の内に入ったら「着いた」で、
--   次の番（最後の次は最初）へ向かう。行き先になってから一度もその内の外に出ていなければ着いたに数えない（詰まりで行き先が
--   替わった時に、その拠点に立ったままの将が着いたことにならない）
-- - 並びの拠点のうち将の軍のものでない拠点は飛ばす。将の軍のものが 2 つより少なければ行き来しない（行き先 nil。呼ぶ側は配置の
--   担当の拠点のまま、今までどおりの防衛にする）
-- - 向かい始めてから Config.luau の Ikiki 節の TsumariByo 秒たっても着かなければ「詰まり」で、着いたとせずに次の番へ向かう
--   （道で止まった・閉じた扉に当たった・長い交戦。着いた時の補充を流さない）
-- - 戦場にいない間（倒れた・まだ着いていない）は数えない（tomeru）。戦場に戻ったら、いる拠点を着いたに数えずに次から向かう
--   （hajimeru。始まりの拠点・再起した拠点で補充を流さない）
-- - 道・迎え撃ち・交戦は防衛の部隊のまま（HoshinService が判断の担当の拠点を今の行き先に替える）。動かすのは IkikiService

local Config = require("./Config")
local Haichi = require("./Haichi")

export type Params = Config.IkikiSection

-- 将ごとの状態。ban は今の行き先の並びの番、mukaiAt は今の行き先へ向かい始めた時刻（秒）、soto は今の行き先になってから
-- 将がその拠点の着いた内の外にいたことがあるか
export type Jotai = { ban: number, mukaiAt: number, soto: boolean }

-- Tsuita は行き先に着いた、Tsumari は TsumariByo 秒たっても着かずに次へ向かった
export type Kekka = "Tsuita" | "Tsumari"

-- 配置から引いた、行き来する将 1 人。butai は配置の部隊 ID、tanto は配置の拠点
export type Shogun = { butai: string, jonin: string, gun: string, tanto: string, narabi: { string } }

local Ikiki = {}

-- 配置 haichi の行き来する将（部隊の並びの順）。欄の無い配置は空。欄があっても率いる上忍のいない部隊は入れない
function Ikiki.listOf(haichi: Haichi.Haichi?): { Shogun }
	local list: { Shogun } = {}
	for _, butai in if haichi then haichi.butai else {} do
		local narabi = butai.ikiki
		local jonin = butai.jonin
		if narabi and jonin then
			table.insert(
				list,
				{ butai = butai.id, jonin = jonin, gun = butai.gun, tanto = butai.kyoten, narabi = narabi }
			)
		end
	end
	return list
end

-- 並び narabi の番 ban から順に（最後の次は最初へ回って）見て、jibun(拠点 ID) が true の最初の番。jibun が true の拠点が
-- 2 つより少なければ nil（行き来しない）
function Ikiki.banOf(narabi: { string }, ban: number, jibun: (string) -> boolean): number?
	local kazu = 0
	for _, id in narabi do
		if jibun(id) then
			kazu += 1
		end
	end
	if kazu < 2 then
		return nil
	end
	for i = 0, #narabi - 1 do
		local tsugi = (ban - 1 + i) % #narabi + 1
		if jibun(narabi[tsugi]) then
			return tsugi
		end
	end
	return nil
end

-- 始める（戦場に出た・戻った時）。naka は将が今いる並びの拠点（範囲の中。いなければ nil）で、その次の番から向かう（いる拠点を
-- 着いたに数えない）。いなければ番はそのまま。向かい始めの時刻を now にする
function Ikiki.hajimeru(jotai: Jotai, narabi: { string }, naka: string?, now: number)
	local ban = if naka then table.find(narabi, naka) else nil
	if ban then
		jotai.ban = ban % #narabi + 1
	end
	jotai.mukaiAt = now
	jotai.soto = false
end

-- 始まりの状態（配置の拠点 tanto にいるものとして、その次の番から）
function Ikiki.new(narabi: { string }, tanto: string, now: number): Jotai
	local jotai = { ban = 1, mukaiAt = now, soto = false }
	Ikiki.hajimeru(jotai, narabi, tanto, now)
	return jotai
end

-- 数えない間（戦場にいない・行き来しない）。戻った時にすぐ詰まりにしないよう、向かい始めの時刻を now に寄せ続ける
function Ikiki.tomeru(jotai: Jotai, now: number)
	jotai.mukaiAt = now
end

-- 今の行き先の拠点 ID（行き来しない間は nil）
function Ikiki.ikisakiOf(jotai: Jotai, narabi: { string }, jibun: (string) -> boolean): string?
	local ban = Ikiki.banOf(narabi, jotai.ban, jibun)
	return if ban then narabi[ban] else nil
end

-- 時刻 now まで進める。tsuita(拠点 ID) は将がその拠点の着いた内（中心から TsukuHankei）にいるか。返り値は結果（着いた・詰まり。どちらでもなければ
-- nil）と、その時の行き先（結果が nil なら今の行き先。行き来しない間は nil）
function Ikiki.susumeru(
	jotai: Jotai,
	narabi: { string },
	jibun: (string) -> boolean,
	tsuita: (string) -> boolean,
	now: number,
	params: Params?
): (Kekka?, string?)
	local p = params or Config.Ikiki
	local ban = Ikiki.banOf(narabi, jotai.ban, jibun)
	if not ban then
		Ikiki.tomeru(jotai, now)
		return nil, nil
	end
	if ban ~= jotai.ban then
		-- 行き先が将の軍のものでなくなったので、次の拠点へ向かい直す
		jotai.ban = ban
		jotai.mukaiAt = now
		jotai.soto = false
	end
	local saki = narabi[ban]
	local kekka: Kekka? = nil
	if not tsuita(saki) then
		jotai.soto = true
	elseif jotai.soto then
		kekka = "Tsuita"
	end
	if not kekka and now - jotai.mukaiAt >= p.TsumariByo then
		kekka = "Tsumari"
	end
	if kekka then
		jotai.ban = ban % #narabi + 1
		jotai.mukaiAt = now
		jotai.soto = false
	end
	return kekka, saki
end

return Ikiki
