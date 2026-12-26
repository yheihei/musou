--!strict
-- 祝賀・良報の短い歓声を本人にだけ鳴らす（#138 の PM判断 2026-10-30）。場面・区間・フェード・まとめの計算は
-- ReplicatedStorage.Shared.Kanki、値は Config.luau の Kanki 節にある。呼ぶのは右上の戦況報告の音の HokokuOtoKanri と、撃破数の
-- 節目の音の GekihaHyoji（#182 の PM判断 2026-10-31 09:24）。
--
-- - 歓声の素材（Kanki 節の Id）が無い間だけ、鳴らさずに false を返し、呼ぶ側が今までの音を鳴らす
-- - 素材を読み込めたか（IsLoaded・TimeLength）は、鳴らすかどうかの判断に使わない。前は読めていなければ false を返していたので、
--   スマホとタブレットで敵将の撃破が金属音（Guard。金鬼の金遁と同じ素材）になっていた（#519・#655。本人 2026-12-26）。読み込む前に
--   Play した Sound は、鳴らし始めの位置のまま待ち、読めた時にそこから鳴る。区間とフェードの時計は、実際に鳴り始めた
--   （TimePosition が進んだ）時から数える。Config.Kanki.OkureMax 秒の内に鳴り始めなければ止める（代わりの音は鳴らさない）
-- - 歓声は1つの Sound を使い回す。場面の鳴らし始めの位置から鳴らし、鳴らす長さの終わりに止め、末尾のフェードの間は音量を
--   直線で 0 へ下げる（毎フレームの Heartbeat で書く）
-- - 鳴らしている歓声がフェードに入る前に次の歓声が来たら、鳴らし直さずにまとめる（true を返し、今までの音も鳴らさない）。
--   フェードの間と鳴らし終えた後は、新しい場面の区間で鳴らし直す（歓声を重ねない）。節目と良報のように呼ぶ側が違っても、
--   同じ1つの歓声にまとめる
-- - 敵の将が倒された合図の歓声（narasu の naosu が true。本人の指示 2026-11-30「撃破時はいかなるときも歓声を鳴らす」）は
--   まとめず、鳴らしている歓声（節目や良報）を止めて、撃破の場面の区間で頭から鳴らし直す（歓声は重ねない）
-- - tomeru は、1つの場面の歓声だけを止める（GekihaHyoji が、戦闘の出撃メンバーの間から外れたときに節目の歓声を止め、リザルトと
--   イベントシーンへ持ち越さない）。鳴らしている歓声にほかの場面もまとめていたら止めない（Kanki.tomeruKa）
-- - 確認用に、このモジュール（PlayerScripts.Client.KankiKanri）の Attribute に、鳴らした回数（KankiKaisu）・まとめた回数
--   （KankiMatomeKaisu）・読み込む前に頼まれた回数（KankiMiyomikomiKaisu）・鳴り始めずに止めた回数（KankiOkureKaisu。実機の
--   開発者コンソールで読めるよう warn も出す）・最後に鳴り始めるまでの秒数（KankiMachi）・tomeru で止めた回数（KankiTomeKaisu）・
--   最後の行（SaigoKanki。「{時刻} {場面} {Narasu|Matome|Okure|Tome} {アセット ID} {始め}〜{終わり} {フェード}」）を書く。
--   窓口の LogSound true の間は [Sound] の行でも出す
-- - 窓口の SetKankiShiken が ReplicatedStorage.Shared.Kanki の Attribute の ShikenId に書いた音を、登録した素材より先に使う（確認用）

local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local Config = require(ReplicatedStorage.Shared.Config)
local Kanki = require(ReplicatedStorage.Shared.Kanki)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)

local KankiKanri = {}

type Narashichu = {
	kukan: Kanki.Kukan,
	-- 鳴らし始めた場面と、まとめた場面（まとめた順）
	bamen: { Kanki.Bamen },
	volume: number,
	-- 鳴り始めた時刻（os.clock）。まだ鳴り始めていない（読み込みを待っている）間は nil
	hajimeta: number?,
	connection: RBXScriptConnection?,
}

local KANKI_MODULE = ReplicatedStorage.Shared:WaitForChild("Kanki")

-- 歓声を鳴らす Sound（初めて使うときに作る）と、鳴らしている歓声
local sound: Sound? = nil
local narashichu: Narashichu? = nil
local kaisu = 0
local matomeKaisu = 0
local miyomikomiKaisu = 0
local okureKaisu = 0
local tomeKaisu = 0
local started = false
-- 読み込みの試み（#519）。読み直しのループを回している間は true。試みた回数と最後の結果は確認用の Attribute
-- （KankiYomikomiKaisu・KankiYomikomiJotai。Jotai は AssetFetchStatus の名前か Loaded）
local yomikomichu = false
local yomikomiKaisu = 0

-- 今の歓声のアセット ID（確認用に試す音か、登録した素材。無ければ nil）
local function currentId(): number?
	return Kanki.idOf(Config.Kanki.Id, KANKI_MODULE:GetAttribute(Kanki.SHIKEN_ATTRIBUTE))
end

local function stop()
	local current = narashichu
	narashichu = nil
	if current and current.connection then
		current.connection:Disconnect()
	end
	if sound then
		sound:Stop()
	end
end

local function yometa(target: Sound): boolean
	return target.IsLoaded and target.TimeLength > 0
end

-- 歓声の素材を読み込む。読めるまで Config.Kanki.Yomikomi の回数と間で投げ直す（失敗・遅れで 1 回きりにしない。#519）。
-- 回している間にもう一度呼ばれても重ねない
local function yomikomu(target: Sound)
	if yomikomichu or yometa(target) then
		return
	end
	yomikomichu = true
	task.spawn(function()
		local p = Config.Kanki.Yomikomi
		for i = 1, p.Kaisu do
			yomikomiKaisu += 1
			script:SetAttribute("KankiYomikomiKaisu", yomikomiKaisu)
			local jotai = "Error"
			pcall(function()
				ContentProvider:PreloadAsync({ target }, function(_, status: Enum.AssetFetchStatus)
					jotai = status.Name
				end)
			end)
			script:SetAttribute("KankiYomikomiJotai", jotai)
			if not yometa(target) and i < p.Kaisu then
				task.wait(p.Aida)
			end
			if yometa(target) then
				script:SetAttribute("KankiYomikomiJotai", "Loaded")
				break
			end
		end
		yomikomichu = false
	end)
end

-- アセット id の歓声を鳴らす Sound。id が替わったら鳴らしている歓声を止めて差し替え、読み込み始める
local function soundFor(id: number): Sound
	local soundId = `rbxassetid://{id}`
	local current = sound
	if not current then
		local created = Instance.new("Sound")
		created.Name = "Kanki"
		created.Parent = SoundService
		sound = created
		current = created
	end
	local result = current :: Sound
	if result.SoundId ~= soundId then
		stop()
		result.SoundId = soundId
		yomikomu(result)
	end
	return result
end

-- 判断1行を確認用の Attribute に書く。LogSound true の間は [Sound] の行でも出す
local function kaku(bamen: Kanki.Bamen, kekka: string, id: number, kukan: Kanki.Kukan?)
	local kukanText = if kukan then string.format("%.2f〜%.2f %.2f", kukan.hajime, kukan.owari, kukan.fade) else "-"
	local line = string.format("%.2f %s %s %s %s", workspace:GetServerTimeNow(), bamen, kekka, tostring(id), kukanText)
	script:SetAttribute("SaigoKanki", line)
	if SoundPlayer.isLogging() then
		print(`[Sound] Kanki クライアント {line}`)
	end
end

-- 場面 bamen の歓声を本人にだけ鳴らす。鳴らした（まとめた）なら true。歓声の素材が無ければ鳴らさずに false を返すので、
-- 呼ぶ側が今までの音を鳴らす。naosu が true なら、鳴らしている歓声にまとめずに頭から鳴らし直す
function KankiKanri.narasu(bamen: Kanki.Bamen, naosu: boolean?): boolean
	local id = currentId()
	if not id then
		return false
	end
	local target = soundFor(id)
	if not yometa(target) then
		miyomikomiKaisu += 1
		script:SetAttribute("KankiMiyomikomiKaisu", miyomikomiKaisu)
	end
	local now = os.clock()
	local params = Kanki.paramsOf(bamen)
	local kukan = Kanki.kukanOf(params, if target.TimeLength > 0 then target.TimeLength else Kanki.SOZAI.nagasa)
	local current = narashichu
	-- 鳴り始めるのを待っている歓声は、鳴らし始め（0 秒）として比べる
	local keika = if current and current.hajimeta then now - current.hajimeta else 0
	if current and not naosu and Kanki.matomeru(current.kukan, keika, kukan) then
		table.insert(current.bamen, bamen)
		matomeKaisu += 1
		script:SetAttribute("KankiMatomeKaisu", matomeKaisu)
		kaku(bamen, "Matome", id, current.kukan)
		return true
	end
	stop()
	local entry: Narashichu =
		{ kukan = kukan, bamen = { bamen }, volume = params.Volume, hajimeta = nil, connection = nil }
	target.TimePosition = kukan.hajime
	target.Volume = Kanki.volumeAt(kukan, entry.volume, 0)
	target:Play()
	entry.connection = RunService.Heartbeat:Connect(function()
		if narashichu ~= entry then
			return
		end
		local hajimeta = entry.hajimeta
		if not hajimeta then
			local machi = os.clock() - now
			local susunda = target.TimePosition - kukan.hajime
			if susunda > 0 then
				hajimeta = os.clock() - susunda
				entry.hajimeta = hajimeta
				script:SetAttribute("KankiMachi", machi)
			elseif machi < Config.Kanki.OkureMax then
				return
			else
				okureKaisu += 1
				script:SetAttribute("KankiOkureKaisu", okureKaisu)
				kaku(bamen, "Okure", id, kukan)
				warn(
					string.format(
						"KankiKanri: 歓声 %d が %.1f 秒で鳴り始めなかった（IsLoaded %s・TimeLength %.2f・読み込み %s）",
						id,
						machi,
						tostring(target.IsLoaded),
						target.TimeLength,
						tostring(script:GetAttribute("KankiYomikomiJotai"))
					)
				)
				stop()
				-- 試し終えていても読み直しを始め直す（次の場面で鳴らせるように。#519）
				yomikomu(target)
				return
			end
		end
		local t = os.clock() - (hajimeta :: number)
		if Kanki.owatta(kukan, t) then
			stop()
		else
			target.Volume = Kanki.volumeAt(kukan, entry.volume, t)
		end
	end)
	narashichu = entry
	kaisu += 1
	script:SetAttribute("KankiKaisu", kaisu)
	kaku(bamen, "Narasu", id, kukan)
	return true
end

-- 鳴らしている歓声が場面 bamen だけで鳴らした（まとめた）ものなら止める（ほかの場面もまとめていたら止めない）。止めたら true
function KankiKanri.tomeru(bamen: Kanki.Bamen): boolean
	local current = narashichu
	if not current or not Kanki.tomeruKa(current.bamen, bamen) then
		return false
	end
	stop()
	tomeKaisu += 1
	script:SetAttribute("KankiTomeKaisu", tomeKaisu)
	kaku(bamen, "Tome", currentId() or 0, current.kukan)
	return true
end

-- 歓声の素材があれば先に読み込んでおき、確認用に試す音が替わったら読み込み直す
function KankiKanri.start()
	if started then
		return
	end
	started = true
	local function sakiniYomu()
		local id = currentId()
		if id then
			soundFor(id)
		end
	end
	KANKI_MODULE:GetAttributeChangedSignal(Kanki.SHIKEN_ATTRIBUTE):Connect(sakiniYomu)
	sakiniYomu()
end

return KankiKanri
