--!strict
-- 効果音を名前で鳴らす。素材は Sounds.luau の登録表、音量と聞こえる距離は Config.luau の Sound 節から引く。
-- Roblox の API を使うので、Lune のテストからは読まない。
--
-- - 戦闘の効果音はサーバーの演出から playAt で鳴らす。その場所に Sound を置いて鳴らし、全員に聞かせる
-- - 画面の効果音はクライアントから playUi で鳴らす。本人にだけ聞こえる
-- - クライアントは起動時に preload で全部の効果音を読み込んでおく
-- - 登録表に無い名前は警告を出して鳴らさない
-- - Config.luau の Sound 節の Hajime にある効果音は、素材の途中（Sounds.hajimeOf の秒）から鳴らす。playAt は Sound を作るときに
--   TimePosition に入れ（Play は最後に書いた TimePosition から鳴らす）、playUi は使い回す Sound を毎回その位置に戻して Play で鳴らす
-- - 無双乱舞の発動音（MusouOto.luau）は登録表に入れず、playMusouHatsudo で鳴らす。素材が無ければ鳴らさず false を返す（#138）
-- - 棍棒の接地音（TatakiOto.luau）も登録表に入れず、playTataki で鳴らす。素材が無ければ登録済みの音で代える（#138）
-- - ガードカウンターの成功音（GuardCounterEnshutsu.seikoOtoOf）は playSeiko で鳴らす。本人が選んだ音を登録してあればその音、
--   無ければ登録表の音（#56）
-- - 画面の効果音は stopUi で止められる（目標の指示の音を、戦闘のフェーズを離れた後へ残さない。#184）。tsuzukeru は、上げ下げして
--   くり返し鳴らす（疾走の風。#638）
-- - 環境音（#338。場面ごとの表は Sounds.luau の kankyo）は setKankyo で切り替える。クライアントの BgmController が、BGM と同じ
--   場面を渡す。その場面の環境音を本人にだけ鳴らし（鳴らし続ける音は Fade 秒で上げ、時々鳴らす音は Kankaku の間隔で鳴らす）、
--   場面を離れたら Fade 秒で下げて止める。Sound は SoundService の Kankyo フォルダに置き、鳴らしている場面を Attribute の
--   Scene に書く（テストプレイでの確認用。環境音の無い場面は空）
-- - 天気の環境音（#404。Sounds.luau の tenkiKankyo。雨の音）は setKankyoTenki で切り替える。クライアントの TenkiController が、
--   出撃した区画の範囲の中で雨が降っている間だけ天気を渡す。場面の環境音とは別に、Fade 秒で上げ下げする（場面の環境音の
--   鳴り方は変えない）。鳴らしている天気を Kankyo フォルダの Attribute の Tenki に書く
-- - アセット ID が 0 の効果音（素材をまだ決めていない欄。Sounds.aruKa）は、鳴らさず、読み込まず、警告も出さない
-- - setLogging(true) の間は、鳴らした効果音を [Sound] の行でコンソールに出す（テストプレイでは音を聞けないので、確認用）。
--   切り替えはこのモジュールの Attribute の Log に書き、サーバーから書けばクライアントにも複製される

local ContentProvider = game:GetService("ContentProvider")
local Debris = game:GetService("Debris")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Config = require("./Config")
local GuardCounterEnshutsu = require("./GuardCounterEnshutsu")
local MusouOto = require("./MusouOto")
local Sounds = require("./Sounds")
local TatakiOto = require("./TatakiOto")

local SoundPlayer = {}

-- 鳴らし終えた Sound を消すまでに、効果音の長さへ足す秒数
local CLEANUP_MARGIN = 1
-- 鳴らした効果音をコンソールに出すかを書く、このモジュールの Attribute
local LOG_ATTRIBUTE = "Log"

-- クライアントで画面の効果音を鳴らすための Sound（名前から引く）
local localSounds: { [string]: Sound } = {}

-- 鳴らした効果音を、名前・鳴らした側・時刻（workspace:GetServerTimeNow）・場所の1行でコンソールに出す。
-- 時刻はキャラクターの Attribute の ActionStartedAt と同じ時計
local function log(name: string, place: string)
	if script:GetAttribute(LOG_ATTRIBUTE) ~= true then
		return
	end
	local side = if RunService:IsServer() then "サーバー" else "クライアント"
	print(string.format("[Sound] %s %s %.2f %s", name, side, workspace:GetServerTimeNow(), place))
end

-- 鳴らした効果音をコンソールに出すかを切り替える。サーバーから呼ぶと、サーバーとクライアントの両方が切り替わる
function SoundPlayer.setLogging(on: boolean)
	script:SetAttribute(LOG_ATTRIBUTE, on)
end

-- 鳴らした効果音をコンソールに出しているか（戦況報告の音の判断の [Hokoku] の行も、同じ切り替えで出す）
function SoundPlayer.isLogging(): boolean
	return script:GetAttribute(LOG_ATTRIBUTE) == true
end

local function create(name: string, definition: Sounds.Definition): Sound
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = `rbxassetid://{definition.id}`
	sound.Volume = Config.Sound.Volume[name] or 0.5
	sound.PlaybackSpeed = Config.Sound.Hayasa[name] or 1
	local hajime = Sounds.hajimeOf(name)
	if hajime > 0 then
		sound.TimePosition = hajime
	end
	return sound
end

local function definitionOf(name: string): Sounds.Definition?
	local definition = Sounds.get(name)
	if not definition then
		warn(`SoundPlayer: 効果音 {name} は登録表に無い`)
		return nil
	end
	-- 素材をまだ決めていない欄（ID が 0）は鳴らさない
	return if Sounds.aruKa(name) then definition else nil
end

-- 作った Sound を where（パーツか位置）で鳴らし、lifetime 秒で消す
local function narasu(name: string, sound: Sound, lifetime: number, where: BasePart | Vector3)
	sound.RollOffMode = Enum.RollOffMode.InverseTapered
	local todoku = Config.Sound.Todoku[name]
	sound.RollOffMinDistance = if todoku then todoku[1] else Config.Sound.RollOffMinDistance
	sound.RollOffMaxDistance = if todoku then todoku[2] else Config.Sound.RollOffMaxDistance
	local place: string
	if typeof(where) == "Vector3" then
		local attachment = Instance.new("Attachment")
		attachment.Name = "SoundAt"
		attachment.WorldPosition = where
		attachment.Parent = workspace.Terrain
		Debris:AddItem(attachment, lifetime)
		sound.Parent = attachment
		place = string.format("(%.1f, %.1f, %.1f)", where.X, where.Y, where.Z)
	else
		sound.Parent = where
		place = where:GetFullName()
	end
	sound:Play()
	Debris:AddItem(sound, lifetime)
	log(name, place)
end

-- 効果音 name を where（パーツか位置）で鳴らす。サーバーから呼ぶと全員に聞こえる。volume を渡すと、登録表の音量の代わりにそれで鳴らす。
-- kara を渡すと素材のその秒から鳴らす（Config の Sound 節の Hajime の代わり）。鳴らした Sound を返す（途中で止める時に使う）
function SoundPlayer.playAt(name: string, where: BasePart | Vector3, volume: number?, kara: number?): Sound?
	local definition = definitionOf(name)
	if not definition then
		return nil
	end
	local sound = create(name, definition)
	if volume then
		sound.Volume = volume
	end
	if kara then
		sound.TimePosition = kara
	end
	narasu(name, sound, definition.duration + CLEANUP_MARGIN, where)
	return sound
end

-- 無双乱舞の発動音のアセット ID。試す音があればそれ、無ければ登録した素材。どちらも無ければ nil
local function musouHatsudoId(): number?
	return MusouOto.idOf(Config.MusouOto.Id, script.Parent.MusouOto:GetAttribute(MusouOto.SHIKEN_ATTRIBUTE))
end

-- 無双乱舞の発動音を where で鳴らす。サーバーから呼ぶと全員に聞こえる。素材が無ければ鳴らさず false を返す
function SoundPlayer.playMusouHatsudo(where: BasePart | Vector3): boolean
	local id = musouHatsudoId()
	if not id then
		return false
	end
	local sound = Instance.new("Sound")
	sound.Name = "MusouHatsudo"
	sound.SoundId = `rbxassetid://{id}`
	sound.Volume = Config.MusouOto.Volume
	sound.TimePosition = Config.MusouOto.Hajime
	narasu(sound.Name, sound, MusouOto.SOZAI.nagasa + CLEANUP_MARGIN, where)
	return true
end

-- 棍棒の接地音を where で鳴らす（TatakiOto.luau。#138）。サーバーから呼ぶと全員に聞こえる。素材か試す音が無ければ、登録済みの代わりの音を鳴らす。
-- どちらもコンソールの行は TatakiSettchi で出す（鳴らした回数を数える）
function SoundPlayer.playTataki(where: BasePart | Vector3)
	local section = Config.TatakiOto
	local id = TatakiOto.idOf(section.Id, script.Parent.TatakiOto:GetAttribute(TatakiOto.SHIKEN_ATTRIBUTE))
	local sound = Instance.new("Sound")
	sound.Name = "TatakiSettchi"
	local lifetime = TatakiOto.SOZAI.nagasa + CLEANUP_MARGIN
	if id then
		sound.SoundId = `rbxassetid://{id}`
		sound.Volume = section.Volume
		sound.TimePosition = section.Hajime
	else
		local definition = definitionOf(section.Daiyaku)
		if not definition then
			sound:Destroy()
			return
		end
		sound.SoundId = `rbxassetid://{definition.id}`
		sound.Volume = Config.Sound.Volume[section.Daiyaku] or 0.5
		lifetime = definition.duration + CLEANUP_MARGIN
	end
	narasu(sound.Name, sound, lifetime, where)
end

-- ガードカウンターの成功音 oto（GuardCounterEnshutsu.seikoOtoOf。#56）を where で鳴らす。サーバーから呼ぶと全員に聞こえる。
-- 登録したアセット ID があればその音を、無ければ登録表の名前の音を鳴らす。鳴らした音（「id:アセット ID」か登録表の名前）を返す。
-- コンソールの行はどちらも登録表の名前で出す（鳴らした回数を数える）
function SoundPlayer.playSeiko(oto: GuardCounterEnshutsu.SeikoOto, where: BasePart | Vector3): string
	local id = oto.id
	if not id then
		SoundPlayer.playAt(oto.name, where)
		return oto.name
	end
	local sound = Instance.new("Sound")
	sound.Name = oto.name
	sound.SoundId = `rbxassetid://{id}`
	sound.Volume = oto.volume or Config.Sound.Volume[oto.name] or 0.5
	local hajime = oto.hajime or 0
	if hajime > 0 then
		sound.TimePosition = hajime
	end
	local definition = Sounds.get(oto.name)
	narasu(oto.name, sound, (oto.nagasa or if definition then definition.duration else 0) + CLEANUP_MARGIN, where)
	return `id:{id}`
end

local function localSound(name: string): Sound?
	local sound = localSounds[name]
	if sound then
		return sound
	end
	local definition = definitionOf(name)
	if not definition then
		return nil
	end
	local created = create(name, definition)
	created.Parent = SoundService
	localSounds[name] = created
	return created
end

-- 画面の効果音 name を本人にだけ鳴らす。クライアントから呼ぶ。tomerareru が true なら、後から stopUi で止められるように
-- Play で鳴らす（目標の指示の音。#184）。kara を渡すと、素材のその秒から鳴らす（入りを早めた演出に合わせる）
function SoundPlayer.playUi(name: string, tomerareru: boolean?, kara: number?)
	local sound = localSound(name)
	if sound then
		local hajime = kara or Sounds.hajimeOf(name)
		if hajime > 0 or tomerareru then
			-- PlayLocalSound が TimePosition を守るかは確かめていないので、途中から鳴らす効果音は Play で鳴らす（クライアントで
			-- 作った Sound なので、聞こえるのは本人だけ）
			sound.TimePosition = hajime
			sound:Play()
		else
			SoundService:PlayLocalSound(sound)
		end
		log(name, "画面")
	end
end

-- 攻撃が当たった音 name を、音量 volume・速さ hayasa で鳴らす。クライアントから呼ぶ（MeichuOtoController）。where を渡すとその
-- 場所から、省くと本人に距離で小さくならない音で鳴らす
function SoundPlayer.playMeichu(name: string, volume: number, hayasa: number, where: BasePart?)
	local definition = definitionOf(name)
	if not definition then
		return
	end
	if where then
		local sound = create(name, definition)
		sound.Volume = volume
		sound.PlaybackSpeed = hayasa
		narasu(name, sound, definition.duration / hayasa + CLEANUP_MARGIN, where)
		return
	end
	local sound = localSound(name)
	if sound then
		sound.Volume = volume
		sound.PlaybackSpeed = hayasa
		sound.TimePosition = 0
		sound:Play()
		log(name, "画面")
	end
end

-- playUi で tomerareru を付けて鳴らしている画面の効果音 name を止める（長い音を、場面が変わった後へ残さない。目標の指示の音。
-- #184）。鳴っていなければ何もしない。同じ名前を tomerareru なしで鳴らした音（SoundService:PlayLocalSound）は止めない
function SoundPlayer.stopUi(name: string)
	local sound = localSounds[name]
	if sound and sound.IsPlaying then
		sound:Stop()
		log(`{name}（止めた）`, "画面")
	end
end

-- 鳴らし続ける画面の音の、音量を動かしている Tween
local tsuzukiTweens: { [string]: Tween } = {}

-- 画面の効果音 name をくり返し鳴らし続けるか（naru が true）、下げて止める（false）。音量を byo 秒で動かす。本人にだけ聞こえる。
-- クライアントから呼ぶ（疾走の風。#638）。同じ向きで何度呼んでも、鳴り直さない
function SoundPlayer.tsuzukeru(name: string, naru: boolean, byo: number)
	local sound = localSound(name)
	if not sound or not (naru or sound.IsPlaying) then
		return
	end
	local mae = tsuzukiTweens[name]
	if mae then
		mae:Cancel()
	end
	if naru and not sound.IsPlaying then
		sound.Looped = true
		sound.Volume = 0
		sound:Play()
		log(name, "画面")
	end
	local tween = TweenService:Create(
		sound,
		TweenInfo.new(byo, Enum.EasingStyle.Linear),
		{ Volume = if naru then Config.Sound.Volume[name] or 0.5 else 0 }
	)
	tsuzukiTweens[name] = tween
	tween.Completed:Connect(function(state: Enum.PlaybackState)
		if state == Enum.PlaybackState.Completed and not naru and tsuzukiTweens[name] == tween then
			sound:Stop()
		end
	end)
	tween:Play()
end

-- 環境音（#338）。名前から引く Sound（SoundService の Kankyo フォルダの下）と、音量を動かしている Tween
local kankyoFolder: Folder? = nil
local kankyoSounds: { [string]: Sound } = {}
local kankyoTweens: { [string]: Tween } = {}
-- 今の場面と、場面を切り替えた回数（時々鳴らす音の繰り返しを、場面が替わったら止める）
local kankyoScene: string? = nil
local kankyoKai = 0
-- 今の天気の環境音（#404。鳴らしていなければ nil）
local kankyoTenki: string? = nil

local function kankyoFolderOf(): Folder
	local folder = kankyoFolder
	if not folder then
		local created = Instance.new("Folder")
		created.Name = "Kankyo"
		created.Parent = SoundService
		kankyoFolder = created
		folder = created
	end
	return folder :: Folder
end

local function kankyoSound(name: string): Sound?
	local sound = kankyoSounds[name]
	if sound then
		return sound
	end
	local definition = definitionOf(name)
	if not definition then
		return nil
	end
	local created = create(name, definition)
	created.Volume = 0
	created.Parent = kankyoFolderOf()
	kankyoSounds[name] = created
	return created
end

local function kankyoTomeru(name: string)
	local tween = kankyoTweens[name]
	if tween then
		kankyoTweens[name] = nil
		tween:Cancel()
	end
end

-- 環境音 name の音量を Fade 秒かけて volume にする。0 まで下げきったら止める
local function kankyoFade(name: string, sound: Sound, volume: number)
	kankyoTomeru(name)
	local tween = TweenService:Create(
		sound,
		TweenInfo.new(Config.Sound.Kankyo.Fade, Enum.EasingStyle.Linear),
		{ Volume = volume }
	)
	kankyoTweens[name] = tween
	tween.Completed:Connect(function(state: Enum.PlaybackState)
		if kankyoTweens[name] ~= tween then
			return
		end
		kankyoTweens[name] = nil
		if state == Enum.PlaybackState.Completed and volume == 0 then
			sound:Stop()
		end
	end)
	tween:Play()
end

-- 環境音を場面 scene（Bgm.luau の Scene。無ければ nil）のものに切り替える（#338）。クライアントから呼ぶ。その場面の環境音
-- （Sounds.kankyoOf）を本人にだけ鳴らし、ほかの場面の環境音は下げて止める。同じ場面なら何もしない
function SoundPlayer.setKankyo(scene: string?)
	if scene == kankyoScene then
		return
	end
	kankyoScene = scene
	kankyoKai += 1
	local kai = kankyoKai
	local list = Sounds.kankyoOf(scene)
	local iru: { [string]: boolean } = {}
	for _, item in list do
		local sound = kankyoSound(item.name)
		if not sound then
			continue
		end
		local name = item.name
		local volume = Config.Sound.Volume[name] or 0.5
		iru[name] = true
		if item.loop then
			sound.Looped = true
			if not sound.IsPlaying then
				sound.Volume = 0
				sound:Play()
			end
			kankyoFade(name, sound, volume)
		else
			task.spawn(function()
				while kankyoKai == kai do
					local machi = Sounds.kankyoKankakuOf(name, math.random())
					if not machi then
						return
					end
					task.wait(machi)
					if kankyoKai ~= kai then
						return
					end
					kankyoTomeru(name)
					sound.Volume = volume
					sound.TimePosition = Sounds.hajimeOf(name)
					sound:Play()
					log(name, "環境")
				end
			end)
		end
	end
	-- 天気の環境音（#404）は場面で止めない（setKankyoTenki が上げ下げする）
	for _, item in Sounds.tenkiKankyoOf(kankyoTenki) do
		iru[item.name] = true
	end
	for name, sound in kankyoSounds do
		if not iru[name] and sound.IsPlaying then
			kankyoFade(name, sound, 0)
		end
	end
	kankyoFolderOf():SetAttribute("Scene", if #list > 0 then scene else nil)
	log(`環境音 {if #list > 0 and scene then scene else "なし"}`, "画面")
end

-- 天気の環境音を天気 tenki（Tenki.luau の天気の名前。鳴らさなければ nil）のものに切り替える（#404）。クライアントから呼ぶ。
-- その天気の環境音（Sounds.tenkiKankyoOf。鳴らし続ける音）を本人にだけ Fade 秒で上げ、前の天気の環境音は下げて止める。
-- 場面の環境音（setKankyo）には触らない。同じ天気なら何もしない
function SoundPlayer.setKankyoTenki(tenki: string?)
	if tenki == kankyoTenki then
		return
	end
	local mae = Sounds.tenkiKankyoOf(kankyoTenki)
	kankyoTenki = tenki
	local list = Sounds.tenkiKankyoOf(tenki)
	local iru: { [string]: boolean } = {}
	for _, item in list do
		local sound = kankyoSound(item.name)
		if not sound then
			continue
		end
		iru[item.name] = true
		sound.Looped = true
		if not sound.IsPlaying then
			sound.Volume = 0
			sound:Play()
		end
		kankyoFade(item.name, sound, Config.Sound.Volume[item.name] or 0.5)
	end
	for _, item in mae do
		local sound = kankyoSounds[item.name]
		if sound and not iru[item.name] and sound.IsPlaying then
			kankyoFade(item.name, sound, 0)
		end
	end
	kankyoFolderOf():SetAttribute("Tenki", if #list > 0 then tenki else nil)
	log(`天気の環境音 {if #list > 0 and tenki then tenki else "なし"}`, "画面")
end

-- 登録表の全部の効果音を読み込む。読み込めた数と全体の数を返す。クライアントの起動時に別スレッドで呼ぶ
function SoundPlayer.preload(): (number, number)
	local sounds = {}
	for _, name in Sounds.names() do
		local sound = localSound(name)
		if sound then
			table.insert(sounds, sound)
		end
	end
	local hatsudo = musouHatsudoId()
	if hatsudo then
		local sound = Instance.new("Sound")
		sound.Name = "MusouHatsudo"
		sound.SoundId = `rbxassetid://{hatsudo}`
		sound.Parent = SoundService
		table.insert(sounds, sound)
	end
	-- 接地音は判定の瞬間に鳴るので、読み込みで遅れないように先に読む（2026-11-04 の Studio で、読まないと 1 回目だけ約 0.35 秒遅れた。#138）
	local tataki = TatakiOto.idOf(Config.TatakiOto.Id, script.Parent.TatakiOto:GetAttribute(TatakiOto.SHIKEN_ATTRIBUTE))
	if tataki then
		local sound = Instance.new("Sound")
		sound.Name = "TatakiSettchi"
		sound.SoundId = `rbxassetid://{tataki}`
		sound.Parent = SoundService
		table.insert(sounds, sound)
	end
	ContentProvider:PreloadAsync(sounds)
	local loaded = 0
	for _, sound in sounds do
		if sound.IsLoaded then
			loaded += 1
		else
			warn(`SoundPlayer: 効果音 {sound.Name}（{sound.SoundId}）を読み込めなかった`)
		end
	end
	return loaded, #sounds
end

return SoundPlayer
