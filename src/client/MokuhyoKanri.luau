--!strict
-- 目標の指示（#184 の PM判断 2026-11-11。「アウンを撃破せよ！」「アトザを撃破せよ！」）の、クライアントの取りまとめ。
-- 戦闘中の台詞の順番待ち（SerifuController）から順番の来た目標を受け取り、文字の表示・効果音・ミニマップの丸い強調を
-- 一組で始めさせる。表と判断は ReplicatedStorage.Shared.Mokuhyo、数値は Config.luau の Mokuhyo 節。
--
-- - teiji で、対象が最終離脱していなければ（workspace の Attribute の Mokuhyo.OWARI_ATTRIBUTE。サーバーが書く）出す。
--   出したら teijiSareta を知らせ、HikeiNoticeController が知らせの並びに文を出して効果音を鳴らす
-- - 丸い強調は MinimapController が maruOf で読み、対象の将の丸に重ねて描く（描き直すたびに将の今の位置を追う）。
--   出してから MaruTime 秒の間だけ。対象が最終離脱したら、その時から出さない
-- - kesu で、出している丸い強調をやめる（戦闘の出撃メンバーの間から外れたとき。HikeiNoticeController が文と音と一緒に片付ける）
-- - 確認用に、Players.LocalPlayer の Attribute に、出した回数（MokuhyoKaisu）・最後に出した対象（SaigoMokuhyo）・対象の
--   最終離脱で出さなかった回数（MokuhyoMiokuri）を書く（クライアントだけの値で、サーバーには届かない）

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Mokuhyo = require(ReplicatedStorage.Shared.Mokuhyo)

local MokuhyoKanri = {}

local player = Players.LocalPlayer

local teijiEvent = Instance.new("BindableEvent")
-- 目標の指示を出した（対象の将のキャラクター ID、文、目標の ID）
MokuhyoKanri.teijiSareta = teijiEvent.Event

-- 出している丸い強調の対象と、出し始めた時刻（os.clock）
local maru: { taisho: string, at: number }? = nil
local kaisu = 0
local miokuri = 0

local function owari(): { [string]: boolean }
	return Mokuhyo.owariOf(workspace:GetAttribute(Mokuhyo.OWARI_ATTRIBUTE))
end

-- 順番の来た目標 serifuId（Mokuhyo.luau の表の ID）を出す。出したら true。目標の ID でないときと、対象が最終離脱して
-- いたときは出さずに false
function MokuhyoKanri.teiji(serifuId: string): boolean
	local taisho = Mokuhyo.taishoOf(serifuId)
	local text = Mokuhyo.textOf(serifuId)
	if not taisho or not text then
		return false
	end
	if not Mokuhyo.dasuKa(taisho, owari()) then
		miokuri += 1
		player:SetAttribute("MokuhyoMiokuri", miokuri)
		return false
	end
	maru = { taisho = taisho, at = os.clock() }
	kaisu += 1
	player:SetAttribute("SaigoMokuhyo", taisho)
	player:SetAttribute("MokuhyoKaisu", kaisu)
	teijiEvent:Fire(taisho, text, serifuId)
	return true
end

-- 将 joninId のミニマップの丸に、今、丸い強調を重ねるなら、出してからの秒数。重ねないなら nil。
-- mieru は、ミニマップにその将の丸が出ているか
function MokuhyoKanri.maruOf(joninId: string, mieru: boolean): number?
	local current = maru
	if not current or current.taisho ~= joninId then
		return nil
	end
	local keika = os.clock() - current.at
	if not Mokuhyo.maruTsuzuku(keika, joninId, owari(), mieru) then
		return nil
	end
	return keika
end

-- 出している丸い強調をやめる
function MokuhyoKanri.kesu()
	maru = nil
end

return MokuhyoKanri
