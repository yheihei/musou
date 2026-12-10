--!strict
-- Roblox のファネル（AnalyticsService。#441）に送る段と、送るかの決まり。Roblox の API は使わない（送るのはサーバーの
-- FunnelService の 1 か所。ここは段の表と、送ってよいかの純粋な判断だけを持つ）。
--
-- - 最初の数分（オンボーディング。LogOnboardingFunnelStepEvent）は 1 人 1 回のファネルで、段は ONBOARDING の 7 つ。
--   入室 → タイトルを抜けた → 出撃の準備の画面が出た → 出撃 → 最初の撃破 → 最初の敵将の撃破 → 最初のステージのクリア
-- - 同じ人に同じ段を二度送らない。送った一番後ろの段より後ろの段だけを送る（susumu。Roblox のファネルは後ろの段を送ると
--   前の段を済んだことにするので、前の段を後から送り直す意味は無い。敵将を倒さずにクリアした人は、最初の敵将の撃破も済んだ扱い）
-- - クリア済みのステージがある人（進行の記録で 1 つでもクリアしている人）は、オンボーディングを済ませた人として何も送らない
--   （kanryoOf。サーバーを移った後や入り直した後に、最初の段から送り直さない）
-- - ステージの進み（LogFunnelStepEvent）はステージごとのファネル（stageFunnelOf）で、出撃ごとに 1 つのセッション。段は
--   STAGE の 3 つ（出撃 → 決着まで残った → クリア）。ファネルは段が一続きなので、離脱は 1 → 2、敗北は 2 → 3 で止まった人の数で
--   読む（決着の時に勝てば 2 と 3、負ければ 2 だけを送る。stageDanOf）
-- - クライアントから知らせを受ける段はタイトルと出撃の準備の 2 つだけ（CLIENT_DAN。Remotes.Onboarding）

local Funnel = {}

-- オンボーディングの段（並びが段の番号）。name は Creator Hub に出す段の名前
export type OnboardingDan = "Nyushitsu" | "Title" | "Junbi" | "Shutsugeki" | "Gekiha" | "ShoGekiha" | "Clear"
Funnel.ONBOARDING = {
	{ dan = "Nyushitsu", name = "Joined" },
	{ dan = "Title", name = "Passed Title" },
	{ dan = "Junbi", name = "Sortie Prep" },
	{ dan = "Shutsugeki", name = "First Sortie" },
	{ dan = "Gekiha", name = "First KO" },
	{ dan = "ShoGekiha", name = "First General KO" },
	{ dan = "Clear", name = "First Stage Clear" },
} :: { { dan: OnboardingDan, name: string } }

-- ステージの進みの段（並びが段の番号）
export type StageDan = "Shutsugeki" | "Kecchaku" | "Clear"
Funnel.STAGE = {
	{ dan = "Shutsugeki", name = "Sortie" },
	{ dan = "Kecchaku", name = "Stayed to Result" },
	{ dan = "Clear", name = "Clear" },
} :: { { dan: StageDan, name: string } }

-- クライアントから知らせを受けるオンボーディングの段（Remotes.Onboarding の引数）
Funnel.CLIENT_DAN = { "Title", "Junbi" } :: { OnboardingDan }

-- ステージのファネルの名前の頭（後ろにステージ ID）
Funnel.STAGE_ATAMA = "Stage "

-- オンボーディングの段の番号と名前（表に無ければ nil）
function Funnel.onboardingOf(dan: string): (number?, string?)
	for index, each in Funnel.ONBOARDING do
		if each.dan == dan then
			return index, each.name
		end
	end
	return nil, nil
end

-- ステージの進みの段の番号と名前（表に無ければ nil）
function Funnel.stageOf(dan: string): (number?, string?)
	for index, each in Funnel.STAGE do
		if each.dan == dan then
			return index, each.name
		end
	end
	return nil, nil
end

-- 送った一番後ろの段 saigo（まだなら 0）の人に、段 dan を送るか。送るなら true と送った後の一番後ろの段。
-- 送らないなら false と saigo のまま（同じ段・前の段・表に無い段）
function Funnel.susumu(saigo: number, dan: string): (boolean, number)
	local ban = Funnel.onboardingOf(dan)
	if ban == nil or ban <= saigo then
		return false, saigo
	end
	return true, ban
end

-- クリア済みのステージ cleared がある人は、オンボーディングを済ませた人（何も送らない）
function Funnel.kanryoOf(cleared: { string }): boolean
	return #cleared > 0
end

-- クライアントから届いた段を受け付けるか
function Funnel.isClientDan(value: unknown): boolean
	return type(value) == "string" and table.find(Funnel.CLIENT_DAN, value :: any) ~= nil
end

-- ステージ stageId の進みのファネルの名前
function Funnel.stageFunnelOf(stageId: string): string
	return Funnel.STAGE_ATAMA .. stageId
end

-- 決着の時に送るステージの進みの段（勝てば決着とクリア、負ければ決着だけ）
function Funnel.stageDanOf(victory: boolean): { StageDan }
	return if victory then { "Kecchaku", "Clear" } else { "Kecchaku" }
end

-- 1 つの出撃（セッション）で送った段 okutta に、段 dan を送るか。同じセッションで同じ段は一度だけ
function Funnel.stageOkuruka(okutta: { [number]: boolean }, dan: string): boolean
	local ban = Funnel.stageOf(dan)
	return ban ~= nil and okutta[ban] ~= true
end

return Funnel
