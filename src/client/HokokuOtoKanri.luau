--!strict
-- 右上の戦況報告の良報・悪報の音を鳴らす（#138 の PM判断 2026-10-22）。判断は ReplicatedStorage.Shared.HokokuOto、最短の間隔は
-- Config.luau の Sound 節の HokokuKankaku にある。上忍の軍団の知らせ（HikeiNoticeController）・拠点の制圧と陥落
-- （BattleStatusController。前から鳴らしていた音）・秘計の発動の音（HikeiNoticeController）を1つの状態で見て、別々に鳴らして
-- 重ねない。
--
-- - 鳴らせるかは呼ぶ側が渡す（戦闘のフェーズの出撃メンバーで、イベントシーンを再生していない間）
-- - 秘計の発動の音（HikeiHatsudo）は呼ぶ側が今までどおり鳴らし、鳴らした時刻だけをここに知らせる
-- - 戦闘のフェーズの外に出たら、撃破のまとめと間隔を忘れる（次の出撃に持ち越さない）
-- - テストプレイでの確認用に、このモジュール（PlayerScripts.Client.HokokuOtoKanri）の Attribute に、良報・悪報の音を鳴らした回数
--   （NarashitaKaisu）・系統のある報告を鳴らさなかった回数（OsaetaKaisu）・最後の判断（SaigoHokoku）・最後の KIROKU_MAX 件の判断
--   （HokokuKiroku。1行に「{workspace:GetServerTimeNow の時刻} {出所} {系統} {結果} {音}」。秘計の発動の音も Hikei.Hatsudo の行で
--   残す）を書く。窓口の LogSound true の間は、同じ行を [Hokoku] の行でも出す（鳴らした音は SoundPlayer の [Sound] の行にも出る）

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Gun = require(ReplicatedStorage.Shared.Gun)
local HokokuOto = require(ReplicatedStorage.Shared.HokokuOto)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local PartyClient = require(script.Parent.PartyClient)

local HokokuOtoKanri = {}

-- プレイヤーの軍（出撃メンバーはいつも味方軍）
local PLAYER_GUN: Gun.Gun = "Mikatagun"
-- 確認用の Attribute に残す判断の件数
local KIROKU_MAX = 12

local state = HokokuOto.new()
local narashitaKaisu = 0
local osaetaKaisu = 0
local kiroku: { string } = {}
local started = false

-- 判断1行（時刻・出所・系統・結果・音）を確認用の Attribute に足す。窓口の LogSound true の間は [Hokoku] の行でも出す
local function kaku(dedokoro: string, kei: string, kekka: string, oto: string)
	local line = string.format("%.2f %s %s %s %s", workspace:GetServerTimeNow(), dedokoro, kei, kekka, oto)
	table.insert(kiroku, line)
	while #kiroku > KIROKU_MAX do
		table.remove(kiroku, 1)
	end
	script:SetAttribute("SaigoHokoku", line)
	script:SetAttribute("HokokuKiroku", table.concat(kiroku, "\n"))
	if SoundPlayer.isLogging() then
		print(`[Hokoku] {line}`)
	end
end

-- 報告を判断して、鳴らすと決めたら鳴らす。中立（系統の無い報告）は記録しない
local function handan(dedokoro: string, hokoku: HokokuOto.Hokoku, kanou: boolean)
	local oto, kekka = HokokuOto.handan(state, hokoku, os.clock(), kanou)
	if kekka == "Chuuritsu" then
		return
	end
	if oto then
		SoundPlayer.playUi(oto)
		narashitaKaisu += 1
		script:SetAttribute("NarashitaKaisu", narashitaKaisu)
	else
		osaetaKaisu += 1
		script:SetAttribute("OsaetaKaisu", osaetaKaisu)
	end
	kaku(dedokoro, hokoku.kei or "-", kekka, oto or "-")
end

-- 上忍の軍団の知らせ（種類 kind、上忍の軍 gun と表示名 name）が届いた。kanou は今鳴らせるか
function HokokuOtoKanri.gundan(kind: string, gun: string, name: string, kanou: boolean)
	handan(`Gundan.{kind}`, HokokuOto.gundanOf(kind, gun, name, PLAYER_GUN), kanou)
end

-- 拠点の軍が before から after に変わった。自分の軍の制圧と陥落だけ鳴らす。kanou は今鳴らせるか
function HokokuOtoKanri.kyoten(before: unknown, after: unknown, kanou: boolean)
	local hokoku = HokokuOto.kyotenOf(before, after, PLAYER_GUN)
	if hokoku then
		handan(if hokoku.kei == "Ryoho" then "Kyoten.Seiatsu" else "Kyoten.Kanraku", hokoku, kanou)
	end
end

-- 秘計の発動の音（HikeiHatsudo）を鳴らした（鳴らすのは呼ぶ側）。少しの間、良報と悪報の音を重ねない
function HokokuOtoKanri.hikeiHatsudo()
	HokokuOto.hikeiHatsudo(state, os.clock())
	kaku("Hikei.Hatsudo", "-", "Hatsudo", "HikeiHatsudo")
end

function HokokuOtoKanri.start()
	if started then
		return
	end
	started = true
	PartyClient.changed:Connect(function()
		local partyState = PartyClient.get()
		if not partyState or partyState.phase ~= "Battle" then
			state = HokokuOto.new()
		end
	end)
end

return HokokuOtoKanri
