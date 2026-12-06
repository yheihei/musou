--!strict
-- 遅れて効く秘計の実発火のカットイン（#182 の PM判断 2026-10-22 18:47。本人の 18:45「爆破罠とか、伏兵とか、条件で後から発動する系の
-- やつは、その時も秘計カットインして！」）。Remotes.NotifyHikeiHakka（伏兵の実際の奇襲・爆破罠の実際の爆発。サーバーが仕掛けた
-- 本人にだけ送る。中身と文は ReplicatedStorage.Shared.HikeiHakka）を受けて、自分の秘計と同じ墨帯のカットイン（SumiobiHyoji.hakka。
-- 顔は操作キャラクター）を出す。
--
-- - 出す決まりは自分の秘計の帯と同じ。戦闘の出撃メンバーの間（GekihaHyoji.isActive）だけ、演出の軽減の間は出さず、大演出は同時に
--   1件で危機の間は出さない（DaiEnshutsuKanri の Hikei。出している節目の帯と制圧の払いは打ち切る）。入力を受け取る部品は持たない
-- - ただし危機のうち味方部隊の苦戦だけは数えない（#182 の PM判断 2026-10-23 11:45。奇襲した伏兵部隊自身がすぐ苦戦になって
--   見せ場が消えるため）。苦戦の間でも出し、出している間に苦戦が始まっても打ち切らない（DaiEnshutsuKanri の katachiOf と
--   hajimeru の hakka）。孤立・味方の上忍の一時退避・再出撃不可・撤退・自分の体力・残り時間の危険の赤では今までどおり出さず、
--   出していれば打ち切る
-- - 秘計の枚は光らせず、「済」の判子も押し直さない（使用回数を消費していないので、使い直したように見せない）。右上の秘計の知らせも
--   出さない
-- - 設置の帯を出している間に届いたら、SumiobiHyoji が2枚目を重ねずに実発火の文へつなぐ。設置と同じ瞬間の実発火で、設置の使用済み
--   （Player の Attribute の HikeiUsed）がまだ届いていなければ、届くまで MATSU_MAX 秒まで待ってから出す（設置の帯から実発火へつなぐ順に
--   そろえる）
-- - 実発火を知らせる音は、秘計の発動の効果音（HikeiHatsudo。設置のときは秘計の知らせが鳴らす）。帯を出せないとき（危機・軽減）も
--   鳴らす。設置から KANE_AKI 秒の内の実発火では、設置の音がまだ鳴っているので重ねて鳴らさない
-- - テストプレイでの確認用に、PlayerGui.Sumiobi の Attribute に、届いた実発火の回数（HakkaKaisu。最後に書く）・最後の種類
--   （SaigoHakkaKind）・出し方（SaigoHakkaKatachi。Midashi は新しい帯、Tsunagi は設置の帯からつないだ、Hashi は危機などで出さない、
--   Keigen は軽減で出さない、Okenai は置けない、Soto は戦闘の出撃メンバーでない）・音を鳴らしたか（SaigoHakkaOto）・設置の使用済みを
--   待った秒（SaigoHakkaMachi）・苦戦の危機を数えずに出したか（SaigoHakkaKusen。数えていれば出さなかった）と、実発火の帯を出して
--   いる間に苦戦が始まって打ち切らなかった回数（HakkaKusenKaisu）を書く

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Hikei = require(ReplicatedStorage.Shared.Hikei)
local HikeiHakka = require(ReplicatedStorage.Shared.HikeiHakka)
local HokokuOto = require(ReplicatedStorage.Shared.HokokuOto)
local DaiEnshutsuKanri = require(script.Parent.Parent.DaiEnshutsuKanri)
local GekihaHyoji = require(script.Parent.Parent.GekihaHyoji)
local HokokuOtoKanri = require(script.Parent.Parent.HokokuOtoKanri)
local SumiobiHyoji = require(script.Parent.Parent.SumiobiHyoji)

local HikeiHakkaController = {}

local player = Players.LocalPlayer

-- 拠点の状態を複製するフォルダ（KyotenService。拠点ごとの Attribute の DisplayName が名札の名前）
local KYOTEN_FOLDER = "Kyoten"
-- 設置の使用済みが届くのを待つ秒数の上限
local MATSU_MAX = 0.5
-- 設置の音（秘計の知らせの HikeiHatsudo）がまだ鳴っているとみなす秒数
local KANE_AKI = 1

local kaisu = 0
-- 自分の秘計の使用済みが最後に増えた時刻（os.clock。設置の音を鳴らした時刻とみなす）
local setchiAt = -math.huge
local lastUsed: { string }? = nil

local function usedList(): { string }
	return Hikei.decodeList(player:GetAttribute(Hikei.USED_ATTRIBUTE))
end

-- 拠点 kyotenId の名札の名前。分からなければ nil
local function kyotenNameOf(kyotenId: string?): string?
	if not kyotenId then
		return nil
	end
	local folder = ReplicatedStorage:FindFirstChild(KYOTEN_FOLDER)
	local config = folder and folder:FindFirstChild(kyotenId)
	local name = config and config:GetAttribute("DisplayName")
	return if type(name) == "string" and name ~= "" then name else nil
end

local function sumiobiOf(): Instance?
	local screen = player:FindFirstChildOfClass("PlayerGui")
	return screen and screen:FindFirstChild("Sumiobi")
end

-- kusen は、苦戦の危機を数えずに出したか（数えていれば出さなかった）
local function kiroku(hakka: HikeiHakka.Hakka, katachi: string, oto: boolean, machi: number, kusen: boolean?)
	local sumiobi = sumiobiOf()
	if not sumiobi then
		return
	end
	kaisu += 1
	sumiobi:SetAttribute("SaigoHakkaKind", hakka.kind)
	sumiobi:SetAttribute("SaigoHakkaKatachi", katachi)
	sumiobi:SetAttribute("SaigoHakkaOto", oto)
	sumiobi:SetAttribute("SaigoHakkaMachi", math.round(machi * 100) / 100)
	sumiobi:SetAttribute("SaigoHakkaKusen", kusen == true)
	sumiobi:SetAttribute("HakkaKaisu", kaisu)
end

-- 実発火の帯と音を出す。machi は設置の使用済みを待った秒
local function dasu(hakka: HikeiHakka.Hakka, machi: number)
	if not GekihaHyoji.isActive() then
		kiroku(hakka, "Soto", false, machi)
		return
	end
	local oto = os.clock() - setchiAt >= KANE_AKI
	if oto then
		-- 実発火（伏兵の奇襲・罠の炸裂が戦場で起きた）この時に、秘計の発動の音を知らせの音の共通の口から鳴らす（#381。
		-- 良報・悪報の音を直後に重ねないのも同じ口が見る。#138）
		HokokuOtoKanri.hyoji(HokokuOto.otoOf("Hikei"))
	end
	if GekihaHyoji.isKeigen() then
		kiroku(hakka, "Keigen", oto, machi)
		return
	end
	-- 味方部隊の苦戦は危機に数えない（孤立・上忍の退避と撤退・体力・残り時間の危機は数える）
	local katachi = DaiEnshutsuKanri.katachiOf("Hikei", true)
	if katachi ~= "Midashi" then
		kiroku(hakka, katachi, oto, machi)
		return
	end
	local kusen = DaiEnshutsuKanri.katachiOf("Hikei") ~= "Midashi"
	local moji = HikeiHakka.mojiOf(hakka, kyotenNameOf(hakka.kyoten))
	if not moji then
		kiroku(hakka, "Okenai", oto, machi, kusen)
		return
	end
	local jikan, tsunagi = SumiobiHyoji.hakka(hakka.kind, moji)
	if not jikan then
		kiroku(hakka, "Okenai", oto, machi, kusen)
		return
	end
	DaiEnshutsuKanri.hajimeru("Hikei", jikan, true)
	kiroku(hakka, if tsunagi then "Tsunagi" else "Midashi", oto, machi, kusen)
end

local function onHakka(value: unknown)
	if not HikeiHakka.isHakka(value) then
		warn("HikeiHakkaController: 実発火の知らせの形が正しくない")
		return
	end
	local hakka = value :: HikeiHakka.Hakka
	local startedAt = os.clock()
	-- 設置と同じ瞬間の実発火なら、設置の使用済みが届いて設置の帯が出るのを短く待つ
	while not table.find(usedList(), hakka.hikei) and os.clock() - startedAt < MATSU_MAX do
		task.wait()
	end
	dasu(hakka, os.clock() - startedAt)
end

function HikeiHakkaController.start()
	local kusenKaisu = 0
	DaiEnshutsuKanri.onKusenMushi(function()
		local sumiobi = sumiobiOf()
		if sumiobi then
			kusenKaisu += 1
			sumiobi:SetAttribute("HakkaKusenKaisu", kusenKaisu)
		end
	end)
	player:GetAttributeChangedSignal(Hikei.USED_ATTRIBUTE):Connect(function()
		local used = usedList()
		for _, id in used do
			if lastUsed and not table.find(lastUsed, id) then
				setchiAt = os.clock()
			end
		end
		lastUsed = used
	end)
	lastUsed = usedList()
	local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("NotifyHikeiHakka") :: RemoteEvent
	remote.OnClientEvent:Connect(function(value: unknown)
		task.spawn(onHakka, value)
	end)
end

return HikeiHakkaController
