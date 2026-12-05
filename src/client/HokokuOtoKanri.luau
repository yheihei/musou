--!strict
-- 右上の戦況報告の良報・悪報の音を鳴らす（#138 の PM判断 2026-10-22）。判断は ReplicatedStorage.Shared.HokokuOto、最短の間隔は
-- Config.luau の Sound 節の HokokuKankaku にある。上忍の軍団の知らせ（HikeiNoticeController）・拠点の制圧と陥落
-- （BattleStatusController。前から鳴らしていた音）・秘計の発動の音（HikeiNoticeController）を1つの状態で見て、別々に鳴らして
-- 重ねない。
--
-- - 鳴らせるかは呼ぶ側が渡す（戦闘のフェーズの出撃メンバーで、イベントシーンを再生していない間）
-- - 秘計の発動の音（HikeiHatsudo）は呼ぶ側が今までどおり鳴らし、鳴らした時刻だけをここに知らせる
-- - 戦闘のフェーズの外に出たら、撃破のまとめと間隔を忘れる（次の出撃に持ち越さない）
-- - 再起できない敵将の最終撃破（上忍の軍団の知らせの Uchitori。「{名前}を撃破！」。#138 の PM判断 2026-10-23 20:10）には、法螺貝
--   でなく専用の短い金属音を鳴らす（判断は HokokuOto の最終撃破の単位）。音は Config.luau の Uchitori 節の Oto（登録済みの Guard を、
--   Guard の登録と音量を変えずに、その速さと音量で）で、このモジュールが SoundService に置く自分の Sound（Uchitori）で鳴らす
-- - テストプレイでの確認用に、このモジュール（PlayerScripts.Client.HokokuOtoKanri）の Attribute に、良報・悪報の音を鳴らした回数
--   （NarashitaKaisu）・系統のある報告を鳴らさなかった回数（OsaetaKaisu）・最後の判断（SaigoHokoku）・最後の KIROKU_MAX 件の判断
--   （HokokuKiroku。1行に「{workspace:GetServerTimeNow の時刻} {出所} {系統} {結果} {音}」。秘計の発動の音も Hikei.Hatsudo の行で
--   残す）を書く。窓口の LogSound true の間は、同じ行を [Hokoku] の行でも出す（鳴らした音は SoundPlayer の [Sound] の行にも出る）
-- - 敵の将（上忍と首領）が倒された合図（Remotes.NotifyGundan の 2 つ目の値。GundanNotice.GEKIHA_AIZU）が届くたびに、歓声の
--   場面 Uchitori を頭から鳴らす（shoGekiha。本人の指示 2026-11-30「撃破時はいかなるときも歓声を鳴らすのを仕様として。共通
--   動作にしてね」）。札が出ない撃破（黙らせる人物・兵が残る軍団・首領）・同じ将の 2 回目・同時の撃破・イベントシーンの間・
--   ほかの音の間隔の中でも鳴らす。「{名前}を撃破！」の札も、回数と間隔と鳴らせない間で消さずに鳴らす（鳴らしている歓声が
--   あればまとめる）。歓声の素材が無い間と読み込めていない間は、専用の金属音を鳴らす。確認用に、合図で鳴らした回数を
--   Attribute の ShoGekihaKaisu に書く
-- - 自分の軍が拠点を制圧した合図（Remotes.NotifyGundan の 2 つ目の値。GundanNotice.SEIATSU_AIZU）が届くたびに、制圧の音
--   （歓声の素材があれば歓声の場面 Seiatsu を頭から。無ければ法螺貝）を鳴らす（seiatsu。#225 の PM判断 2026-11-30
--   「拠点制圧の音と札はいつも出す」）。秘計の発動の音・撃破の音・ほかの良報と悪報の間隔・戦況を出していない間でも鳴らす。
--   拠点の軍の変化（BattleStatusController）から鳴らすのは、自分の軍の拠点の陥落だけ。確認用に、合図で鳴らした回数を
--   Attribute の SeiatsuAizuKaisu に書く
-- - 危機の札（「{名前}が危ない！ 救援を」）を出すたびに、悪報の太鼓を鳴らす（kiki。#236 の PM判断 2026-12-02「危機の札が
--   出たら鳴らす」）。秘計の発動の音・撃破の音・ほかの良報と悪報の間隔の中でも鳴らす。確認用に、札で鳴らした回数を
--   Attribute の KikiKaisu に書く
-- - 士気の知らせ（「味方の士気が上昇！」「敵の士気が上昇！」。Remotes.NotifyShiki）を受けるたびに、種類と士気を上げた軍を
--   判断へ渡す（shiki。#355）。上げた軍がプレイヤーの軍なら良報の歓声（場面 Ryoho。素材が無い間は法螺貝）、相手の軍なら
--   悪報の太鼓。上がっていない時は中立で鳴らさない。良し悪しは HokokuOto の表 KEI で決め、ここでは決めない。間隔と
--   鳴らせない間は、上忍の軍団の知らせと同じに見る。呼ぶのは知らせを受けた所（HikeiNoticeController の NotifyShiki の
--   受け口。上忍の軍団の知らせ gundan と同じ所。#355 の PM判断 2026-12-05 20:20）で、札を出す所ではない。札は帯の順番を
--   待つので、札を出す時に鳴らすと、台詞の後へ遅れ、待ちの上限で札が捨てられると音も消えた。確認用に、鳴らした回数を
--   Attribute の ShikiKaisu に書き、HokokuKiroku に「Shiki.Josho Ryoho Narasu Kanki」の形の行を残す（受けた時刻の判断は、
--   呼んだ側が帯の時刻の記録 ObiRireki に印 H でも残す）
-- - 目標の指示の音（Mokuhyo.OTO）は呼ぶ側が鳴らし、鳴らしたことだけをここに知らせる（mokuhyo。#355）。秘計の発動の音と
--   違って間隔を取らないので、この後の良報と悪報は消えない。HokokuKiroku に Mokuhyo.Oto の行を残す
-- - プレイヤーにとっての良報（敵将の最終撃破・自分の軍の拠点の制圧・上忍の軍団の知らせの良報）を鳴らすと決めたら、報告の歓声の
--   場面（HokokuOto の kanki）で KankiKanri に祝賀・良報の短い歓声を頼む（#138 の PM判断 2026-10-30）。歓声の素材が無い間と
--   読み込めていない間は、今までどおり法螺貝と専用の金属音を鳴らす。歓声を鳴らした（まとめた）ら、判断の行の音は Kanki

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Config = require(ReplicatedStorage.Shared.Config)
local Gun = require(ReplicatedStorage.Shared.Gun)
local GundanNotice = require(ReplicatedStorage.Shared.GundanNotice)
local HokokuOto = require(ReplicatedStorage.Shared.HokokuOto)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local Sounds = require(ReplicatedStorage.Shared.Sounds)
local KankiKanri = require(script.Parent.KankiKanri)
local PartyClient = require(script.Parent.PartyClient)

local HokokuOtoKanri = {}

-- プレイヤーの軍（出撃メンバーはいつも味方軍）
local PLAYER_GUN: Gun.Gun = "Mikatagun"
-- 確認用の Attribute に残す判断の件数
local KIROKU_MAX = 12

local state = HokokuOto.new()
local narashitaKaisu = 0
local osaetaKaisu = 0
local shoGekihaKaisu = 0
local seiatsuAizuKaisu = 0
local kikiKaisu = 0
local shikiKaisu = 0
local kiroku: { string } = {}
local started = false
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

-- 報告を判断して、鳴らすと決めたら鳴らす。中立（系統の無い報告）は記録しない。判断の結果を返す
local function handan(dedokoro: string, hokoku: HokokuOto.Hokoku, kanou: boolean): HokokuOto.Kekka
	local oto, kekka = HokokuOto.handan(state, hokoku, os.clock(), kanou)
	if kekka == "Chuuritsu" then
		return kekka
	end
	if oto then
		local kanki = hokoku.kanki
		if kanki and KankiKanri.narasu(kanki) then
			oto = "Kanki"
		elseif hokoku.uchitori then
			playUchitori()
		else
			SoundPlayer.playUi(oto)
		end
		narashitaKaisu += 1
		script:SetAttribute("NarashitaKaisu", narashitaKaisu)
	else
		osaetaKaisu += 1
		script:SetAttribute("OsaetaKaisu", osaetaKaisu)
	end
	kaku(dedokoro, hokoku.kei or "-", kekka, oto or "-")
	return kekka
end

-- 敵の将（上忍と首領）が倒された合図が届いた。いかなるときも、歓声を頭から鳴らす（歓声の素材が無い間と読み込めていない
-- 間は専用の金属音）
function HokokuOtoKanri.shoGekiha()
	local oto, kekka = HokokuOto.gekiha(state, os.clock())
	if KankiKanri.narasu("Uchitori", true) then
		oto = "Kanki"
	else
		playUchitori()
	end
	narashitaKaisu += 1
	shoGekihaKaisu += 1
	script:SetAttribute("NarashitaKaisu", narashitaKaisu)
	script:SetAttribute("ShoGekihaKaisu", shoGekihaKaisu)
	kaku("Sho.Gekiha", HokokuOto.KEI.Itsumo.Gekiha, kekka, oto)
end

-- 自分の軍が拠点を制圧した合図が届いた。いかなるときも、制圧の音を鳴らす（歓声の素材があれば制圧の場面の歓声を頭から。
-- 無い間と読み込めていない間は法螺貝）。#225 の PM判断 2026-11-30
function HokokuOtoKanri.seiatsu()
	local oto, kekka = HokokuOto.seiatsu(state, os.clock())
	if KankiKanri.narasu("Seiatsu", true) then
		oto = "Kanki"
	else
		SoundPlayer.playUi(oto)
	end
	narashitaKaisu += 1
	seiatsuAizuKaisu += 1
	script:SetAttribute("NarashitaKaisu", narashitaKaisu)
	script:SetAttribute("SeiatsuAizuKaisu", seiatsuAizuKaisu)
	kaku("Kyoten.Seiatsu", HokokuOto.KEI.Itsumo.Seiatsu, kekka, oto)
end

-- 危機の札（「{名前}が危ない！ 救援を」。守る人物の瀕死と、味方軍の拠点の危機の案内）を出した。いかなるときも、悪報の
-- 太鼓を鳴らす（#236 の PM判断 2026-12-02。秘計の発動の音・撃破の音・ほかの良報と悪報の間隔で消さない）。呼ぶのは札を
-- 出す所（HikeiNoticeController の showKyotenKiki）なので、札が待たされた時は札と同じ時に鳴る
function HokokuOtoKanri.kiki()
	local oto, kekka = HokokuOto.kiki(state, os.clock())
	SoundPlayer.playUi(oto)
	narashitaKaisu += 1
	kikiKaisu += 1
	script:SetAttribute("NarashitaKaisu", narashitaKaisu)
	script:SetAttribute("KikiKaisu", kikiKaisu)
	kaku("Fuda.Kiki", HokokuOto.KEI.Itsumo.Kiki, kekka, oto)
end

-- 上忍の軍団の知らせ（種類 kind、上忍の軍 gun と表示名 name）が届いた。kanou は今鳴らせるか
function HokokuOtoKanri.gundan(kind: string, gun: string, name: string, kanou: boolean)
	handan(`Gundan.{kind}`, HokokuOto.gundanOf(kind, gun, name, PLAYER_GUN), kanou)
end

-- 拠点の軍が before から after に変わった。自分の軍の拠点の陥落（悪報）だけ鳴らす。kanou は今鳴らせるか。自分の軍の制圧
-- （良報）は、拠点の軍の変化でなく、サーバーの制圧の合図でいかなるときも鳴らす（seiatsu。#225。ここで重ねない）
function HokokuOtoKanri.kyoten(before: unknown, after: unknown, kanou: boolean)
	local hokoku = HokokuOto.kyotenOf(before, after, PLAYER_GUN)
	if hokoku and hokoku.kei == "Akuho" then
		handan("Kyoten.Kanraku", hokoku, kanou)
	end
end

-- 士気の知らせ（種類 kind、士気を上げた軍 gun）が届いた（#355。札を出した時ではなく、受けた時に呼ぶ。札が待たされても
-- 捨てられても鳴る）。kanou は今鳴らせるか。上がった時だけ、上げた軍がプレイヤーの軍なら良報（歓声）、相手の軍なら悪報
-- （太鼓）。上がっていない時は中立で、何も鳴らさず記録もしない。判断の結果を返す（呼んだ側が受けた時刻の記録に残す）
function HokokuOtoKanri.shiki(kind: string, gun: string, kanou: boolean): HokokuOto.Kekka
	local kekka = handan(`Shiki.{kind}`, HokokuOto.shikiOf(kind, gun, PLAYER_GUN), kanou)
	if kekka == "Narasu" then
		shikiKaisu += 1
		script:SetAttribute("ShikiKaisu", shikiKaisu)
	end
	return kekka
end

-- 秘計の発動の音（HikeiHatsudo）を鳴らした（鳴らすのは呼ぶ側）。少しの間、良報と悪報の音を重ねない
function HokokuOtoKanri.hikeiHatsudo()
	HokokuOto.hikeiHatsudo(state, os.clock())
	kaku("Hikei.Hatsudo", "-", "Hatsudo", "HikeiHatsudo")
end

-- 目標の指示の音 oto（Mokuhyo.OTO）を鳴らした（鳴らすのは呼ぶ側）。中立なので間隔を取らず、判断の行だけを残す（#355。
-- この後の良報と悪報は消さない）
function HokokuOtoKanri.mokuhyo(oto: string)
	HokokuOto.mokuhyo(state, os.clock())
	kaku("Mokuhyo.Oto", "-", "Mokuhyo", oto)
end

function HokokuOtoKanri.start()
	if started then
		return
	end
	started = true
	KankiKanri.start()
	task.spawn(function()
		local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("NotifyGundan") :: RemoteEvent
		remote.OnClientEvent:Connect(function(_notice: unknown, aizu: unknown)
			if GundanNotice.isGekihaAizu(aizu) then
				HokokuOtoKanri.shoGekiha()
			elseif GundanNotice.isSeiatsuAizu(aizu) then
				HokokuOtoKanri.seiatsu()
			end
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
