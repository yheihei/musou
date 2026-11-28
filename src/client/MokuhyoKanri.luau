--!strict
-- 目標の指示（#184 の PM判断 2026-11-11。「アウンを撃破せよ！」「アトザを撃破せよ！」）の、クライアントの取りまとめ。
-- 戦闘中の台詞の順番待ち（SerifuController）から順番の来た目標を受け取り、文字の表示・効果音・ミニマップの丸い強調を
-- 一組で始めさせる。表と判断は ReplicatedStorage.Shared.Mokuhyo、数値は Config.luau の Mokuhyo 節。
--
-- - teiji で、対象が最終離脱していなければ（workspace の Attribute の Mokuhyo.OWARI_ATTRIBUTE。サーバーが書く）出す。
--   出したら teijiSareta を知らせ、HikeiNoticeController が知らせの並びに文を出して効果音を鳴らす
-- - 丸い強調は MinimapController が maruOf で読み、対象の将の丸に重ねて描く（描き直すたびに将の今の位置を追う）。
--   出してから MaruTime 秒の間だけ。対象が最終離脱したら、その時から出さない
-- - 段階の目標の指示（#159。Dankai.luau の表の ID）は、今の段のまだ済んでいない対象の全部（倒していない将・落としていない
--   拠点・たどり着く拠点。サーバーが書く Attribute の Dankai.TAISHO_ATTRIBUTE）に重ねる（本人の依頼 2026-11-23。伊賀1 と
--   同じ輪。1 つの指示で効果音は 1 回）。対象が済んだら、その印の輪はその時に消える。段が進んだら全部消える
-- - kesu で、出している丸い強調をやめる（戦闘の出撃メンバーの間から外れたとき。HikeiNoticeController が文と音と一緒に片付ける）
-- - hikariTaisho で、今の目標のまだ済んでいない対象を返す（#201 の本人の依頼 2026-11-27。MokuhyoHikariController が戦場の光で
--   示し、済むまで光らせ続ける。丸い強調と違い、時間では消さない）。段階の目標のあるステージは今の段の対象の全部、無い
--   ステージは teiji で出した目標の対象のうち最終離脱していない将（Mokuhyo.hikariTaishoOf。ステージ ID では分けない）。
--   出した対象は丸い強調（6 秒）とは別に覚え、kesu（引数なし。戦闘の出撃メンバーの間から外れたとき）と、戦闘と途中の
--   イベントシーンのフェーズを離れたとき（Mokuhyo.hikariOboeruOf）に忘れる（次の出撃へ持ち越さない）
-- - 確認用に、Players.LocalPlayer の Attribute に、出した回数（MokuhyoKaisu）・最後に出した対象（SaigoMokuhyo）・対象の
--   最終離脱で出さなかった回数（MokuhyoMiokuri）・最後に輪を出した対象の並び（SaigoMokuhyoTaisho。「,」でつなぐ）を
--   書く（クライアントだけの値で、サーバーには届かない）

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Dankai = require(ReplicatedStorage.Shared.Dankai)
local Mokuhyo = require(ReplicatedStorage.Shared.Mokuhyo)
local PartyClient = require(script.Parent.PartyClient)

local MokuhyoKanri = {}

local player = Players.LocalPlayer

local teijiEvent = Instance.new("BindableEvent")
-- 目標の指示を出した（対象の将のキャラクター ID、文、目標の ID）
MokuhyoKanri.teijiSareta = teijiEvent.Event

-- 出している丸い強調。id は目標の ID、at は出し始めた時刻（os.clock）。taisho は対象の将（伊賀1 などの目標の表の指示）。
-- dankaiBun は、段階の目標の指示のときの目標の文（対象は workspace の Attribute の Dankai.TAISHO_ATTRIBUTE から読む）
local maru: { id: string, taisho: string, dankaiBun: string?, at: number }? = nil
local kaisu = 0
local miokuri = 0
-- この出撃で出した目標の対象（段階の目標でない指示。出した順）。戦場の光で示す（#201。hikariTaisho）。丸い強調は MaruTime 秒で
-- 消えるので、別に覚える。kesu（引数なし）と、戦闘と途中のイベントシーンのフェーズを離れたときに忘れる
local hikari: { string } = {}
PartyClient.changed:Connect(function()
	local partyState = PartyClient.get()
	if not Mokuhyo.hikariOboeruOf(if partyState then partyState.phase else nil) then
		table.clear(hikari)
	end
end)

-- 段階の目標の指示の ID（Dankai.luau の表）
local DANKAI_MOKUHYO = Dankai.taishoOfMokuhyo()

-- 今の段の対象（サーバーが書く Attribute。変わったときだけ読み直す）
local dankaiTaisho: { [string]: boolean } = Dankai.taishoOfText(workspace:GetAttribute(Dankai.TAISHO_ATTRIBUTE))
workspace:GetAttributeChangedSignal(Dankai.TAISHO_ATTRIBUTE):Connect(function()
	dankaiTaisho = Dankai.taishoOfText(workspace:GetAttribute(Dankai.TAISHO_ATTRIBUTE))
end)

local function owari(): { [string]: boolean }
	return Mokuhyo.owariOf(workspace:GetAttribute(Mokuhyo.OWARI_ATTRIBUTE))
end

-- 段階の目標の指示 serifuId（文 text）を出す。対象は今の段のまだ済んでいない全部で、先頭の対象が最終離脱していても出す
-- （残りの対象を示す）。今の段の文でない指示（遅れて届いた前の段）は、出ている丸い強調に触らない（知らせの側が出さずに
-- 数える。HikeiNoticeController の Dankai.todokiOf）
local function teijiDankai(serifuId: string, taisho: string, text: string): boolean
	if workspace:GetAttribute(Dankai.MOKUHYO_ATTRIBUTE) == text then
		maru = { id = serifuId, taisho = taisho, dankaiBun = text, at = os.clock() }
		local ids = {}
		for id in dankaiTaisho do
			table.insert(ids, id)
		end
		table.sort(ids)
		player:SetAttribute("SaigoMokuhyoTaisho", table.concat(ids, ","))
	end
	kaisu += 1
	player:SetAttribute("SaigoMokuhyo", taisho)
	player:SetAttribute("MokuhyoKaisu", kaisu)
	teijiEvent:Fire(taisho, text, serifuId)
	return true
end

-- 順番の来た目標 serifuId（Mokuhyo.luau の表の ID）を出す。出したら true。目標の ID でないときと、対象が最終離脱して
-- いたときは出さずに false
function MokuhyoKanri.teiji(serifuId: string): boolean
	local taisho = Mokuhyo.taishoOf(serifuId)
	local text = Mokuhyo.textOf(serifuId)
	if not taisho or not text then
		return false
	end
	if DANKAI_MOKUHYO[serifuId] then
		return teijiDankai(serifuId, taisho, text)
	end
	if not Mokuhyo.dasuKa(taisho, owari()) then
		miokuri += 1
		player:SetAttribute("MokuhyoMiokuri", miokuri)
		return false
	end
	maru = { id = serifuId, taisho = taisho, at = os.clock() }
	if not table.find(hikari, taisho) then
		table.insert(hikari, taisho)
	end
	kaisu += 1
	player:SetAttribute("SaigoMokuhyoTaisho", taisho)
	player:SetAttribute("SaigoMokuhyo", taisho)
	player:SetAttribute("MokuhyoKaisu", kaisu)
	teijiEvent:Fire(taisho, text, serifuId)
	return true
end

-- 将か拠点 id のミニマップの印に、今、丸い強調を重ねるなら、出してからの秒数。重ねないなら nil。
-- mieru は、ミニマップにその印が出ているか。段階の目標の指示は、今の段のまだ済んでいない対象（将と拠点）の全部に重ねる
function MokuhyoKanri.maruOf(id: string, mieru: boolean): number?
	local current = maru
	if not current then
		return nil
	end
	local keika = os.clock() - current.at
	local bun = current.dankaiBun
	if bun then
		if not Dankai.maruDasuOf(bun, workspace:GetAttribute(Dankai.MOKUHYO_ATTRIBUTE), dankaiTaisho, id) then
			return nil
		end
	elseif current.taisho ~= id then
		return nil
	end
	if not Mokuhyo.maruTsuzuku(keika, id, owari(), mieru) then
		return nil
	end
	return keika
end

-- 戦場の光で示す、今の目標のまだ済んでいない対象（拠点か将の ID。ID の順。#201）。済んだ対象は入らない
function MokuhyoKanri.hikariTaisho(): { string }
	return Mokuhyo.hikariTaishoOf(workspace:GetAttribute(Dankai.MOKUHYO_ATTRIBUTE), dankaiTaisho, hikari, owari())
end

-- 出している丸い強調をやめる。serifuId を渡すと、その目標の指示で出した丸い強調のときだけやめる。
-- 渡さないとき（戦闘の出撃メンバーの間から外れた）は、戦場の光で示す対象（hikari）も忘れる（#201）
function MokuhyoKanri.kesu(serifuId: string?)
	if serifuId == nil then
		table.clear(hikari)
	end
	local current = maru
	if current and (serifuId == nil or current.id == serifuId) then
		maru = nil
	end
end

return MokuhyoKanri
