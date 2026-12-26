--!strict
-- 目標の指示（#184 の PM判断 2026-11-11。「アウンを撃破せよ！」「アトザを撃破せよ！」）の、クライアントの取りまとめ。
-- 戦闘中の台詞の順番待ち（SerifuController）から順番の来た目標を受け取り、文字の表示・効果音を一組で始めさせ、今の目標の
-- まだ済んでいない対象を返す。表と判断は ReplicatedStorage.Shared.Mokuhyo、数値は Config.luau の Mokuhyo 節。
--
-- - teiji で、対象が最終離脱していなければ（workspace の Attribute の Mokuhyo.OWARI_ATTRIBUTE。サーバーが書く）出す。
--   出したら teijiSareta を知らせ、HikeiNoticeController が知らせの並びに文を出す（効果音は届いた時に todoita が鳴らす）
-- - 段階の目標の指示（#159。Dankai.luau の表の ID）は、対象の将が最終離脱していても出す（残りの対象を示す。1 つの指示で
--   効果音は 1 回）
-- - 差し替えた目標の文の音の合図（#314。Dankai.KAE_MOKUHYO。兵器が手前の拠点を待つ間の「<拠点>を取り返せ！」へ替わった
--   時にサーバーが送る）は、サーバーが Attribute（Dankai.KAE_ATTRIBUTE）に書いた文が今の目標の文と同じなら、その文で
--   段階の目標の指示と同じに出す（知らせの並びは、残している枠と同じ文なので、枠を見せ直す）。違えば出さない
--   （待っている間に元の目標へ戻った。Dankai.kaeTodokiOf。出さなかった回数は MokuhyoMiokuri に足す）
-- - hikariTaisho で、今の目標のまだ済んでいない対象を返す。MokuhyoHikariController が戦場の光で（#201 の本人の依頼
--   2026-11-27）、MinimapController がミニマップの丸い強調（対象の印に重ねる金の輪）で示し、どちらも済むまで出し続ける
--   （輪は本人の依頼 2026-12-01、#234。前は指示を出してから 6 秒で消していた）。光と輪が同じ集合を読むので、出る時と
--   消える時がそろう。段階の目標のあるステージは今の段の対象の全部（サーバーが書く Attribute の Dankai.TAISHO_ATTRIBUTE。
--   済んだ対象はサーバーが外し、段が進んだら次の段の対象に替わる）、無いステージは teiji で出した目標の対象のうち最終離脱
--   していない将（Mokuhyo.hikariTaishoOf。ステージ ID では分けない）
-- - 出した対象は、kesu（戦闘の出撃メンバーの間から外れたとき。HikeiNoticeController が文と音と一緒に片付ける）と、戦闘と
--   途中のイベントシーンのフェーズを離れたとき（Mokuhyo.hikariOboeruOf）に忘れる（次の出撃へ持ち越さない）
-- - 目標の音（#314 の PM判断 2026-12-06 13:45）は、台詞の順番待ちを通さず、合図が届いたその時に鳴らす（todoita。
--   SerifuController が Remotes.PlaySerifu の受け口から、順番待ちに並べる前に呼ぶ）。サーバーは目標の文の Attribute を書いて
--   から合図を送るので、目標の文が替わった時（上の目標の行に出た時）に鳴る。音は知らせの音の共通の口 HokokuOtoKanri.hyoji
--   から鳴らす（#381。情報が画面に出た時に鳴らす決まり）。鳴らすかは Dankai.otoNaruOf（「取り返せ！」の合図・段の指示は今の目標の文と
--   同じ時だけ、伊賀1 の指示は対象が最終離脱していなければ）。届いた時に鳴らなかった合図は、順番が来た時に SerifuController が
--   もう一度だけ呼ぶ。teiji の文字の知らせでは鳴らさない（1 つの合図で
--   1 回）。確認用に、Players.LocalPlayer の Attribute に鳴らした回数（MokuhyoOtoKaisu）・時刻（MokuhyoOtoT。os.clock）・
--   合図の ID（MokuhyoOtoId）を書き、ObiKanri.rireki に「MO 合図の ID」を残す（目標の文が替わった時刻は MokuhyoGyoController
--   の MokuhyoBunT と「MB」。同じ時計）
-- - 確認用に、Players.LocalPlayer の Attribute に、出した回数（MokuhyoKaisu）・最後に出した対象（SaigoMokuhyo）・対象の
--   最終離脱で出さなかった回数（MokuhyoMiokuri）・最後に指示を出した時の対象の並び（SaigoMokuhyoTaisho。「,」でつなぐ）を
--   書く（クライアントだけの値で、サーバーには届かない）

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Dankai = require(ReplicatedStorage.Shared.Dankai)
local HokokuOto = require(ReplicatedStorage.Shared.HokokuOto)
local Mokuhyo = require(ReplicatedStorage.Shared.Mokuhyo)
local GekihaHyoji = require(script.Parent.GekihaHyoji)
local HokokuOtoKanri = require(script.Parent.HokokuOtoKanri)
local ObiKanri = require(script.Parent.ObiKanri)
local PartyClient = require(script.Parent.PartyClient)

local MokuhyoKanri = {}

local player = Players.LocalPlayer

local teijiEvent = Instance.new("BindableEvent")
-- 目標の指示を出した（対象の将のキャラクター ID、文、目標の ID）
MokuhyoKanri.teijiSareta = teijiEvent.Event

local kaisu = 0
local miokuri = 0
-- 目標の音を鳴らした回数（確認用。MokuhyoOtoKaisu）
local otoKaisu = 0
local otoSaigo: number? = nil -- 最後に目標の音を鳴らした時刻（os.clock。続けて届いた合図で 2 回鳴らさない）
-- この出撃で出した目標の対象（段階の目標でない指示。出した順）。戦場の光とミニマップの丸い強調で示す（hikariTaisho）。
-- kesu と、戦闘と途中のイベントシーンのフェーズを離れたときに忘れる
local hikari: { string } = {}
PartyClient.changed:Connect(function()
	local partyState = PartyClient.get()
	if not Mokuhyo.hikariOboeruOf(if partyState then partyState.phase else nil) then
		table.clear(hikari)
	end
end)

-- 段階の目標の指示の ID（Dankai.luau の表）
local DANKAI_MOKUHYO = Dankai.taishoOfMokuhyo()
local DAN_OF_MOKUHYO = Dankai.danOfMokuhyo()

-- 今の段の対象（サーバーが書く Attribute。変わったときだけ読み直す）
local dankaiTaisho: { [string]: boolean } = Dankai.taishoOfText(workspace:GetAttribute(Dankai.TAISHO_ATTRIBUTE))
workspace:GetAttributeChangedSignal(Dankai.TAISHO_ATTRIBUTE):Connect(function()
	dankaiTaisho = Dankai.taishoOfText(workspace:GetAttribute(Dankai.TAISHO_ATTRIBUTE))
end)

local function owari(): { [string]: boolean }
	return Mokuhyo.owariOf(workspace:GetAttribute(Mokuhyo.OWARI_ATTRIBUTE))
end

-- 段階の目標の指示 serifuId（文 text）を出す。対象は今の段のまだ済んでいない全部で、先頭の対象が最終離脱していても出す
-- （残りの対象を示す）。光と丸い強調は今の段の対象（dankaiTaisho）から出るので、ここでは始めない。今の段の文でない指示
-- （遅れて届いた前の段）は、知らせの側が出さずに数える（HikeiNoticeController の Dankai.todokiOf）
local function teijiDankai(serifuId: string, taisho: string, text: string): boolean
	if workspace:GetAttribute(Dankai.MOKUHYO_ATTRIBUTE) == text then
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
	if serifuId == Dankai.KAE_MOKUHYO then
		-- 差し替えた目標の文の音の合図（#314）。文は表のものでなく、サーバーが Attribute に書いた今の目標の文。対象は今の段の
		-- 対象の先頭（ID の順。無ければ合図の ID のまま）
		local kae = Dankai.kaeTodokiOf(
			workspace:GetAttribute(Dankai.KAE_ATTRIBUTE),
			workspace:GetAttribute(Dankai.MOKUHYO_ATTRIBUTE)
		)
		if not kae then
			miokuri += 1
			player:SetAttribute("MokuhyoMiokuri", miokuri)
			return false
		end
		local ids = {}
		for id in dankaiTaisho do
			table.insert(ids, id)
		end
		table.sort(ids)
		return teijiDankai(serifuId, ids[1] or taisho, kae)
	end
	if DANKAI_MOKUHYO[serifuId] then
		return teijiDankai(serifuId, taisho, text)
	end
	if not Mokuhyo.dasuKa(taisho, owari()) then
		miokuri += 1
		player:SetAttribute("MokuhyoMiokuri", miokuri)
		return false
	end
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

-- 目標の合図 serifuId（Mokuhyo.luau の表の ID）が Remotes.PlaySerifu で届いた。台詞の順番待ちに並べる前に、今の目標の文と
-- 照らして目標の音を鳴らす（#314 の PM判断 2026-12-06 13:45。Dankai.otoNaruOf）。鳴らしたら true。文字の知らせは順番が
-- 来た時に teiji が出す（そこでは鳴らさない）
function MokuhyoKanri.todoita(serifuId: string): boolean
	local taisho = Mokuhyo.taishoOf(serifuId)
	local text = Mokuhyo.textOf(serifuId)
	if not taisho or not text then
		return false
	end
	local shurui: Dankai.OtoShurui = if serifuId == Dankai.KAE_MOKUHYO
		then "Kae"
		elseif DANKAI_MOKUHYO[serifuId] then "Dankai"
		else "Hoka"
	-- 前の目標の音から OtoKasaneByo 秒の内に届いた合図は、鳴らさずに済ませる（true を返し、順番が来た時に鳴らし直さない）
	if Dankai.otoKasaneOf(shurui, if otoSaigo then os.clock() - otoSaigo else nil) then
		ObiKanri.rireki(`MK {serifuId}`)
		return true
	end
	local naru = Dankai.otoNaruOf(
		shurui,
		text,
		workspace:GetAttribute(Dankai.MOKUHYO_ATTRIBUTE),
		workspace:GetAttribute(Dankai.KAE_ATTRIBUTE),
		GekihaHyoji.isActive(),
		shurui ~= "Hoka" or Mokuhyo.dasuKa(taisho, owari()),
		DAN_OF_MOKUHYO[serifuId] ~= nil and DAN_OF_MOKUHYO[serifuId] == workspace:GetAttribute(Dankai.IMA_ATTRIBUTE)
	)
	if not naru then
		return false
	end
	-- 目標の音は、上の目標の行の文が替わった（画面に出た）この時に、知らせの音の共通の口から鳴らす（#381。サーバーは目標の文の
	-- Attribute を書いてから合図を送る）。秘計の発動の音ではないので、良報・悪報の間隔を取らない（#355）
	HokokuOtoKanri.hyoji(HokokuOto.otoOf("Mokuhyo"))
	otoKaisu += 1
	otoSaigo = os.clock()
	player:SetAttribute("MokuhyoOtoKaisu", otoKaisu)
	player:SetAttribute("MokuhyoOtoT", os.clock())
	player:SetAttribute("MokuhyoOtoId", serifuId)
	ObiKanri.rireki(`MO {serifuId}`)
	return true
end

-- 戦場の光とミニマップの丸い強調で示す、今の目標のまだ済んでいない対象（拠点か将の ID。ID の順。#201・#234）。済んだ
-- 対象は入らない。光と輪は必ずここから読む（別の集合を持たない）
function MokuhyoKanri.hikariTaisho(): { string }
	return Mokuhyo.hikariTaishoOf(workspace:GetAttribute(Dankai.MOKUHYO_ATTRIBUTE), dankaiTaisho, hikari, owari())
end

-- 対象の拠点の代わりに、光と丸い強調を出す所（世界の x・z。到達の段の欄 zure。#668）。拠点の所のままなら nil
function MokuhyoKanri.taishoIchi(): Vector2?
	local ichi = workspace:GetAttribute(Dankai.TAISHO_ICHI_ATTRIBUTE)
	return if typeof(ichi) == "Vector2" then ichi else nil
end

-- 出した目標の対象（hikari）を忘れる（戦闘の出撃メンバーの間から外れた。光と丸い強調の対象から外れる）
function MokuhyoKanri.kesu()
	table.clear(hikari)
end

return MokuhyoKanri
