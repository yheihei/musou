--!strict
-- 画面に出した情報（足元の帯の知らせの札・上の目標の行・戦況の拠点の色）に添える音の、ただ 1 つの口（#381。本人 2026-12-06
-- 「情報表示時に音がなるように共通のインターフェース作って」）。何を鳴らすかは ReplicatedStorage.Shared.HokokuOto の hyojiOf、
-- 良し悪しは同じ所の表 KEI、最短の間隔は Config.luau の Sound 節の HokokuKankaku にある。
--
-- - 知らせを出す側は、情報を画面に出した時に hyoji へ音の札（HokokuOto.Oto）を渡す。合図や Remote を受けた時には呼ばない。
--   足元の帯の札は、HikeiNoticeController の showPanel に音の札を渡すと、札が初めて画面に見えたコマで hyoji が呼ばれる
--   （出さなかった札は鳴らない）。札の出ない出来事（札の出ない敵将の撃破・自分の軍の拠点の陥落）と、上の目標の行の音は、
--   その出来事を画面に出す所から呼ぶ
-- - SoundPlayer.playUi・KankiKanri.narasu で知らせの音を直接鳴らさない（tools/shirase_oto/shirase_oto.spec.luau が見張る）
-- - 1 つの状態で良報・悪報・秘計の発動の音の間隔を見て、別々に鳴らして重ねない。戦闘のフェーズの外に出たら間隔を忘れる
--   （次の出撃に持ち越さない）
-- - 敵の将（上忍と首領）が倒された合図（Remotes.NotifyGundan の 2 つ目の値 GundanNotice.GEKIHA_AIZU）は、3 つ目の値が
--   「この撃破で札を送った」（GundanNotice.gekihaFudaOf）なら鳴らさない（札が出た時に札が撃破の歓声を鳴らす）。札を送らなかった
--   撃破（首領・帳簿を使わないステージ・札を黙らせる人物の一時退避）だけ、届いた時に撃破の歓声を鳴らす（本人の指示 2026-11-30
--   「撃破時はいかなるときも歓声を鳴らすのを仕様として」）
-- - 札の代わりに討ち取りのカットイン（UchitoriEnshutsu。#635）を出す撃破は、カットインが初めて見えたコマで hyoji を呼ぶ。もう
--   鳴らした撃破に重ねないよう、撃破の歓声を最後に鳴らした時刻を覚えておく（gekihaNattaKa）
-- - プレイヤーにとっての良報は、歓声の素材があれば KankiKanri に場面の歓声を頼む（#138 の PM判断 2026-10-30）。素材が無い間と
--   読み込めていない間は、法螺貝（敵将の撃破は専用の短い金属音。Config.luau の Uchitori 節の Oto を、登録済みの音の登録と
--   音量を変えずに、このモジュールが SoundService に置く自分の Sound（Uchitori）で鳴らす）
-- - 確認用に、このモジュール（PlayerScripts.Client.HokokuOtoKanri）の Attribute に、鳴らした回数（NarashitaKaisu）・系統の
--   ある音を抑えた回数（OsaetaKaisu）・種類ごとに鳴らした回数（GundanKaisu・ShikiKaisu・KikiKaisu・SeiatsuKaisu・HikeiKaisu・
--   ShoGekihaKaisu（札の出ない撃破）・MokuhyoKaisu・KanrakuKaisu・OugiKaisu）・札を送った撃破の合図の数（GekihaFudaAriKaisu）・最後の判断
--   （SaigoHokoku）・最後の KIROKU_MAX 件の判断（HokokuKiroku。1 行に「{workspace:GetServerTimeNow の時刻} {出所} {系統}
--   {結果} {音}」。歓声なら音は Kanki）を書く。足元の帯の時刻の記録（ObiKanri.rireki。ObiRireki）にも「O {出所} {結果} {音}」
--   を残す（札を出した N>・まとめた N= と同じ時計）。窓口の LogSound true の間は [Hokoku] の行でも出す

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Config = require(ReplicatedStorage.Shared.Config)
local GundanNotice = require(ReplicatedStorage.Shared.GundanNotice)
local HokokuOto = require(ReplicatedStorage.Shared.HokokuOto)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local Sounds = require(ReplicatedStorage.Shared.Sounds)
local KankiKanri = require(script.Parent.KankiKanri)
local ObiKanri = require(script.Parent.ObiKanri)
local PartyClient = require(script.Parent.PartyClient)

local HokokuOtoKanri = {}

-- プレイヤーの軍（出撃メンバーはいつも味方軍）
local PLAYER_GUN = "Mikatagun"
-- 確認用の Attribute に残す判断の件数
local KIROKU_MAX = 12
-- 種類ごとに鳴らした回数を書く Attribute の名前
local KAISU_ATTRIBUTE: { [HokokuOto.OtoShurui]: string } = {
	Gundan = "GundanKaisu",
	Shiki = "ShikiKaisu",
	Kiki = "KikiKaisu",
	Seiatsu = "SeiatsuKaisu",
	Hikei = "HikeiKaisu",
	Gekiha = "ShoGekihaKaisu",
	Mokuhyo = "MokuhyoKaisu",
	Kanraku = "KanrakuKaisu",
	-- 策の成否の札（#472）
	Saku = "SakuKaisu",
	-- 奥義がたまった合図（#634）
	Ougi = "OugiKaisu",
	Shouri = "ShouriKaisu",
}

local state = HokokuOto.new()
local narashitaKaisu = 0
local osaetaKaisu = 0
local fudaAriKaisu = 0
local kaisuOf: { [string]: number } = {}
local kiroku: { string } = {}
local started = false
-- 敵将の撃破の歓声（撃破を伝える札・札の出ない撃破）を最後に鳴らした時刻（os.clock）
local gekihaAt: number? = nil
-- 最終撃破の専用の音を鳴らす Sound（初めて鳴らすときに作る）
local uchitoriSound: Sound? = nil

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

-- 最終撃破の専用の音（Config.luau の Uchitori 節の Oto）を本人にだけ鳴らす。登録済みの音の登録と音量を変えないよう、自分の
-- Sound に決めた速さと音量を置いて鳴らす（撃破の演出の音と同じ書き方）
local function playUchitori()
	local oto = Config.Uchitori.Oto
	local definition = Sounds.get(oto.Sound)
	if not definition then
		warn(`HokokuOtoKanri: 最終撃破の音 {oto.Sound} は登録表に無い`)
		return
	end
	local sound = uchitoriSound
	if not sound then
		local created = Instance.new("Sound")
		created.Name = "Uchitori"
		created.Parent = SoundService
		uchitoriSound = created
		sound = created
	end
	local playing = sound :: Sound
	playing.SoundId = `rbxassetid://{definition.id}`
	playing.Volume = oto.Volume
	playing.PlaybackSpeed = oto.Speed
	playing:Play()
	if SoundPlayer.isLogging() then
		print(string.format("[Sound] %s クライアント %.2f 討ち取り", oto.Sound, workspace:GetServerTimeNow()))
	end
end

-- 情報を画面に出した。その音の札 oto を鳴らす（#381。何を鳴らすかは HokokuOto.hyojiOf）。kanou は今鳴らせるか（戦闘の
-- 出撃メンバーで、イベントシーンの外。省くと鳴らせる）。中立（鳴らす音の無い札）は記録しない。判断の結果を返す。
-- 合図や Remote を受けた時に呼ばない（情報を出した時だけ）
function HokokuOtoKanri.hyoji(oto: HokokuOto.Oto, kanou: boolean?): HokokuOto.Kekka
	local kettei = HokokuOto.hyojiOf(state, oto, os.clock(), kanou ~= false, PLAYER_GUN)
	if kettei.kekka == "Chuuritsu" then
		return kettei.kekka
	end
	local naru = kettei.oto
	local kirokuOto = naru or "-"
	if naru then
		if kettei.uchitori then
			gekihaAt = os.clock()
		end
		local kanki = kettei.kanki
		if kanki and KankiKanri.narasu(kanki, kettei.naosu) then
			kirokuOto = "Kanki"
		elseif kettei.uchitori then
			playUchitori()
		else
			SoundPlayer.playUi(naru, kettei.tomerareru)
		end
		narashitaKaisu += 1
		script:SetAttribute("NarashitaKaisu", narashitaKaisu)
		local name = KAISU_ATTRIBUTE[oto.shurui]
		kaisuOf[name] = (kaisuOf[name] or 0) + 1
		script:SetAttribute(name, kaisuOf[name])
	else
		osaetaKaisu += 1
		script:SetAttribute("OsaetaKaisu", osaetaKaisu)
	end
	kaku(kettei.dedokoro, kettei.kei, kettei.kekka, kirokuOto)
	ObiKanri.rireki(`O {kettei.dedokoro} {kettei.kekka} {kirokuOto}`)
	return kettei.kekka
end

-- 敵将の撃破の歓声を、今から byo 秒の内に鳴らしたか
function HokokuOtoKanri.gekihaNattaKa(byo: number): boolean
	local at = gekihaAt
	return at ~= nil and os.clock() - at <= byo
end

function HokokuOtoKanri.start()
	if started then
		return
	end
	started = true
	KankiKanri.start()
	task.spawn(function()
		local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("NotifyGundan") :: RemoteEvent
		remote.OnClientEvent:Connect(function(_notice: unknown, aizu: unknown, fuda: unknown)
			if not GundanNotice.isGekihaAizu(aizu) then
				return
			end
			-- この撃破で札を送ったなら、札が出た時に札が撃破の歓声を鳴らす（ここでは鳴らさない）。札の出ない撃破だけ、倒した時に
			-- 鳴らす（倒した事実が画面に出ているのはこの時だけ）
			if GundanNotice.gekihaFudaOf(fuda) then
				fudaAriKaisu += 1
				script:SetAttribute("GekihaFudaAriKaisu", fudaAriKaisu)
				kaku("Sho.Gekiha", HokokuOto.KEI.Itsumo.Gekiha, "Fuda", "-")
				return
			end
			HokokuOtoKanri.hyoji(HokokuOto.otoOf("Gekiha"))
		end)
	end)
	PartyClient.changed:Connect(function()
		local partyState = PartyClient.get()
		if not partyState or partyState.phase ~= "Battle" then
			state = HokokuOto.new()
		end
	end)
end

return HokokuOtoKanri
