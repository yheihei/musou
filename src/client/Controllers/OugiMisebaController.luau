--!strict
-- 自分の奥義の発動の見せ場をまとめる（#634 #642。本人 2026-12-25「奥義は頻繁に出すので帯にしない方がいいかも」「特別感を出すのは賛成」）。
-- 自分のキャラクターの行動の Attribute（Action・ActionDuration・ActionStartedAt）で奥義の始まりを知り、画面の色（GamenIro）・画角
-- （Gakaku）・曲（BgmOnryo）に配る。画面の上に重ねる物（帯・立ち絵・名前）も、自分に当てる光も出さない。当たる時刻は奥義のタイムライン
-- （KogekiYotei）から読み、人物やステージで分けない。判定と命中はサーバーが決め、ここは出した本人の画面と曲だけを動かす。
-- 決め方は ReplicatedStorage.Shared.OugiMiseba、値は Config.luau の OugiMiseba 節。
--
-- - 発動で少し寄り、最初の当たりで開く。曲は最後の一撃の少し後まで下げる。技の間、画面の色は変えない（技の絵を本来の色で見せる）
-- - 最後の一撃の直前だけ、画面を沈めて曲をさらに引き、当たった合図で一気に開く。その奥義でまだ 1 体にも当てていなければ沈めない
--   （外した技が決まったように見える）
-- - 続けて出した奥義・危機・演出の軽減・上の大演出の間は、寄り・曲・直前の間のどれもしない。危機と上の大演出は、沈める直前にも見直す
-- - 最後の一撃が当たった合図で、直前に沈めたかによらず、1 回の奥義に 1 回だけ光らせ、圧と風の音（OugiShime。#638）を重ねる。合図は、
--   サーバーが Player に書く Tegotae（#633）の「奥義の最後の一段」。1 体にも当てていない奥義では書かれない。同じ合図で、画角は
--   TegotaeController が開く
-- - 途中で止まった・倒れた・戦闘の外に出た（イベントシーンと決着も。GekihaHyoji.isActive）ら、色・画角・曲を戻す
-- - 確かめるための値を workspace の OugiKiroku に書く。SaigoMiseba は最後の発動で寄りと間を許したか、SaigoYose は寄せた秒（寄らなければ
--   0）、MaKaisu は最後の一撃の直前に沈めた回数、SaigoYoru はその時に夜の場面にしたか、HikariKaisu は最後の一撃で光らせた回数、
--   ChudanKaisu は途中で止めた回数

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AtariFurue = require(ReplicatedStorage.Shared.AtariFurue)
local Characters = require(ReplicatedStorage.Shared.Characters)
local Config = require(ReplicatedStorage.Shared.Config)
local KogekiYotei = require(ReplicatedStorage.Shared.KogekiYotei)
local OugiMiseba = require(ReplicatedStorage.Shared.OugiMiseba)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local Tegotae = require(ReplicatedStorage.Shared.Tegotae)
local BgmOnryo = require(script.Parent.Parent.BgmOnryo)
local DaiEnshutsuKanri = require(script.Parent.Parent.DaiEnshutsuKanri)
local Gakaku = require(script.Parent.Parent.Gakaku)
local GamenIro = require(script.Parent.Parent.GamenIro)
local GekihaHyoji = require(script.Parent.Parent.GekihaHyoji)
local YamiController = require(script.Parent.YamiController)

local OugiMisebaController = {}

local player = Players.LocalPlayer
local P = Config.OugiMiseba
-- 大演出の順番を尋ねる時と、画面の色・画角・曲へ渡す名前。最後の一撃の光は直前の沈みが戻りきる前に、直前に引く曲は発動で下げた曲に
-- 重なるので、別の名前にする
local NAMAE = "Ougi"
local HIKARI = "OugiHikari"
local KYOKU_MA = "OugiMa"

-- 追っている奥義 1 回。hajime は始めた時刻（サーバーの時計）、ateta は 1 体にでも当てたか、shizunda は最後の一撃の直前に沈めたか、
-- hikatta は最後の一撃の合図を受けたか
type Kai = {
	hajime: number,
	yotei: OugiMiseba.Yotei,
	ateta: boolean,
	shizunda: boolean,
	hikatta: boolean,
}

local kai: Kai? = nil
-- 前の奥義を始めた時刻（サーバーの時計）
local maeHajime: number? = nil
local maKaisu, hikariKaisu, chudanKaisu = 0, 0, 0
-- 確かめるための値を書く所
local kiroku = Instance.new("Folder")

-- 操作キャラクターの ID。先に渡したものの CharacterId を使う
local function characterIdOf(list: { Instance }): string
	for _, instance in list do
		local id = instance:GetAttribute("CharacterId")
		if type(id) == "string" and Characters.get(id) then
			return id
		end
	end
	return Characters.DEFAULT_ID
end

-- 奥義を途中でやめた。色・画角・曲を戻す。何も出していなければ何もしない
local function yameru()
	kai = nil
	GamenIro.modosu(NAMAE, P.Yameru)
	Gakaku.oku(NAMAE, 0, P.Yameru)
	BgmOnryo.modosu(NAMAE, P.Kyoku.Modoshi)
	BgmOnryo.modosu(KYOKU_MA, P.Yameru)
end

-- 最後の一撃の直前の間。画面を沈め、曲をさらに引く。当たりの合図（tegotaeGaKita）で開き、来なければひとりでに戻る。最後の一撃が
-- 前へ飛ぶ技では、遠い敵に届くまで、上限の秒だけ長く沈めておく（先に戻ると、明るくなった後に光る）
local function shizumeru(k: Kai)
	local ma = P.Ma
	local yoru = OugiMiseba.yoruKa(Lighting.ClockTime, YamiController.omo())
	local bai = if yoru then ma.Yoru else 1
	local tamotsu = ma.Mae - ma.Iri + ma.Ato + math.min(k.yotei.tobu, ma.Tobu)
	GamenIro.osu(NAMAE, { Akarusa = ma.Akarusa * bai, Kontorasuto = ma.Kontorasuto * bai }, ma.Iri, tamotsu, ma.Modoshi)
	BgmOnryo.sageru(KYOKU_MA, ma.KyokuBai, ma.Iri, tamotsu, ma.Modoshi)
	k.shizunda = true
	maKaisu += 1
	kiroku:SetAttribute("MaKaisu", maKaisu)
	kiroku:SetAttribute("SaigoYoru", yoru)
end

-- 発動の寄りと曲を出し、最後の一撃の直前の間を予約する。okure は発動の知らせが届くまでに過ぎた秒
local function miseru(k: Kai, okure: number)
	local yotei = k.yotei
	local iri, tamotsu = OugiMiseba.yoseOf(yotei.saisho, okure)
	if iri then
		Gakaku.osu(NAMAE, P.Gakaku.Do, iri, tamotsu, P.Gakaku.Modoshi)
	end
	kiroku:SetAttribute("SaigoYose", iri or 0)
	local kyoku = P.Kyoku
	BgmOnryo.sageru(
		NAMAE,
		kyoku.Bai,
		kyoku.Iri,
		math.max(yotei.saigo + kyoku.Ato - kyoku.Iri - okure, 0),
		kyoku.Modoshi
	)
	-- 当たりの合図も発動の知らせと同じだけ遅れて届くので、間の始まりから okure は引かない（引くと、遅れの分だけ暗い間が延びる）
	task.delay(math.max(yotei.saigo - P.Ma.Mae, 0), function()
		if
			kai == k
			and k.ateta
			and not k.hikatta
			and not DaiEnshutsuKanri.isKiki()
			and not DaiEnshutsuKanri.ueGaDeteiru(NAMAE)
		then
			shizumeru(k)
		end
	end)
end

-- 自分のキャラクターが、時刻 hajime に奥義を始めた
local function hajimeru(character: Model, hajime: number)
	if not GekihaHyoji.isActive() then
		return
	end
	local id = characterIdOf({ character, player })
	local nagasa = character:GetAttribute("ActionDuration")
	local timeline = KogekiYotei.of(id, "Ougi", nil, if type(nagasa) == "number" then nagasa else nil)
	local yotei = if timeline then OugiMiseba.yoteiOf(timeline) else nil
	if not yotei then
		return
	end
	local okure = math.max(workspace:GetServerTimeNow() - hajime, 0)
	if okure >= yotei.saigo then
		return
	end
	local yurusu = OugiMiseba.miseruKa(
		if maeHajime then hajime - maeHajime else nil,
		DaiEnshutsuKanri.isKiki(),
		GekihaHyoji.isKeigen(),
		DaiEnshutsuKanri.ueGaDeteiru(NAMAE)
	)
	maeHajime = hajime
	local k: Kai = { hajime = hajime, yotei = yotei, ateta = false, shizunda = false, hikatta = false }
	kai = k
	kiroku:SetAttribute("SaigoMiseba", yurusu)
	if yurusu then
		miseru(k, okure)
	end
end

-- 自分のキャラクターの行動が変わった（待機に戻った時も、ActionStartedAt は変わる）
local function kawatta(character: Model)
	local hajime = character:GetAttribute("ActionStartedAt")
	local k = kai
	if type(hajime) ~= "number" or (k and k.hajime == hajime) then
		return
	end
	if k and hajime < k.hajime + k.yotei.saigo then
		chudanKaisu += 1
		kiroku:SetAttribute("ChudanKaisu", chudanKaisu)
		yameru()
	end
	if character:GetAttribute("Action") == "Ougi" then
		hajimeru(character, hajime)
	end
end

-- 自分の攻撃の当たりの合図が届いた。奥義の最後の一段なら、追っている奥義に 1 回だけ、沈めた画面と曲を開いて光らせる。体を止めない合図
-- （届くのが遅れる飛び道具・途中の当たりで全員を倒した時）は始めた時刻を持たないので、時刻では照らさない
local function tegotaeGaKita()
	local k = kai
	if not k or k.hikatta then
		return
	end
	local aizu = Tegotae.yomu(player:GetAttribute(Tegotae.ATTRIBUTE))
	if not aizu or aizu.omosa ~= "Ougi" then
		return
	end
	k.hikatta = true
	SoundPlayer.playUi("OugiShime")
	GamenIro.modosu(NAMAE, P.Ma.Hiraku)
	BgmOnryo.modosu(KYOKU_MA, P.Ma.KyokuHiraku)
	if GekihaHyoji.isKeigen() then
		return
	end
	GamenIro.hikari(HIKARI, if k.shizunda then P.Hikari.Ma else P.Hikari.Tsuyosa, P.Hikari.Byo)
	hikariKaisu += 1
	kiroku:SetAttribute("HikariKaisu", hikariKaisu)
end

-- 自分の当たりの光が付いた（サーバーの Vfx.hit）。追っている奥義で 1 体にでも当てたことにする
local function ateta(hikari: Instance)
	local k = kai
	if k and hikari:GetAttribute(AtariFurue.DARE) == player.UserId then
		k.ateta = true
	end
end

local setsuzoku: { RBXScriptConnection } = {}
local function mimamoru(character: Model)
	for _, connection in setsuzoku do
		connection:Disconnect()
	end
	table.clear(setsuzoku)
	yameru()
	table.insert(
		setsuzoku,
		character:GetAttributeChangedSignal("ActionStartedAt"):Connect(function()
			kawatta(character)
		end)
	)
	local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
	if humanoid and player.Character == character then
		table.insert(setsuzoku, humanoid.Died:Connect(yameru))
	end
end

function OugiMisebaController.start()
	kiroku.Name = "OugiKiroku"
	kiroku:SetAttribute("MaKaisu", 0)
	kiroku:SetAttribute("HikariKaisu", 0)
	kiroku:SetAttribute("ChudanKaisu", 0)
	kiroku.Parent = workspace
	GekihaHyoji.onHazureru(yameru)
	player:GetAttributeChangedSignal(Tegotae.ATTRIBUTE):Connect(tegotaeGaKita)
	CollectionService:GetInstanceAddedSignal(AtariFurue.TAG):Connect(ateta)
	player.CharacterAdded:Connect(mimamoru)
	player.CharacterRemoving:Connect(yameru)
	local character = player.Character
	if character then
		task.spawn(mimamoru, character)
	end
end

return OugiMisebaController
