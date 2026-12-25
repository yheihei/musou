--!strict
-- 自分の奥義の発動の見せ場をまとめる（#634 の PM判断 2026-12-25。本人「より爽快により派手に」）。自分のキャラクターの行動の
-- Attribute（Action・ActionDuration・ActionStartedAt）で奥義の始まりを知り、帯（OugiObi）・画面の色（GamenIro）・画角（Gakaku）・
-- 曲（BgmOnryo）に配る。当たる時刻は奥義のタイムライン（KogekiYotei）から読み、人物やステージで分けない。判定と命中はサーバーが
-- 決め、ここは出した本人の画面と曲だけを動かす。決め方は ReplicatedStorage.Shared.OugiMiseba、値は Config.luau の OugiMiseba 節。
--
-- - 長い版だけ、画面を薄く沈め（夜の場面は弱める）、最初の当たりの少し前まで寄り、最後の一撃の少し後まで曲を下げる
-- - 最後の一撃が当たった合図で、どの版でも、1 回の奥義に 1 回だけ光らせ、圧と風の音（OugiShime。#638）を重ねる。合図は、サーバーが Player に書く Tegotae（#633）の
--   「奥義の最後の一段」。1 体にも当てていない奥義では書かれない。同じ合図で、画角は TegotaeController が開く
-- - 途中で止まった・倒れた・戦闘の外に出た（イベントシーンと決着も。GekihaHyoji.isActive）ら、帯はすぐ消し、色・画角・曲を戻す
-- - 立ち絵は、操作キャラクターが決まった時と戦闘に入った時に読んでおく（KaoSakiyomi が 1 回描く。透明のままだと読み込まれない）
-- - 確かめるための値を OugiObi の ScreenGui に書く。SaigoHan は最後の発動の版（帯を出さない Nashi も）、SaigoYose は溜めの画角を寄せた
--   秒（寄らなければ 0）、SaigoYoru は夜の場面にしたか、HikariKaisu は最後の一撃で光らせた回数、ChudanKaisu は途中で止めた回数

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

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
local KaoSakiyomi = require(script.Parent.Parent.KaoSakiyomi)
local OugiObi = require(script.Parent.Parent.OugiObi)
local YamiController = require(script.Parent.YamiController)

local OugiMisebaController = {}

local player = Players.LocalPlayer
local P = Config.OugiMiseba
-- 大演出の順番・画面の色・画角・曲へ渡す名前。最後の一撃の光は、溜めの色が戻りきる前に重なるので別の名前にする
local NAMAE = "Ougi"
local HIKARI = "OugiHikari"

-- 追っている奥義 1 回。hajime は始めた時刻（サーバーの時計）、nagai は長い版か、hikatta は最後の一撃で光らせたか
type Kai = {
	hajime: number,
	yotei: OugiMiseba.Yotei,
	nagai: boolean,
	hikatta: boolean,
}

local kai: Kai? = nil
-- 前の奥義を始めた時刻（サーバーの時計）
local maeHajime: number? = nil
local hikariKaisu, chudanKaisu = 0, 0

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

-- 人物 characterId の奥義の名前（今の言語）
local function meiOf(characterId: string): string
	local character = Characters.get(characterId)
	local ougi = character and character.ougi
	return if ougi then Characters.ougiNameOf(ougi) else ""
end

-- 奥義を途中でやめた。帯をすぐ消し、色・画角・曲を戻す。何も出していなければ何もしない
local function yameru()
	local k = kai
	kai = nil
	OugiObi.kesu()
	DaiEnshutsuKanri.owaru(NAMAE)
	GamenIro.modosu(NAMAE, P.Yameru)
	Gakaku.oku(NAMAE, 0, P.Yameru)
	-- 曲は、まだ下げている間だけ戻し始める（戻り終えた後に押すと、逆に下がる）
	if k and k.nagai and workspace:GetServerTimeNow() < k.hajime + k.yotei.saigo + P.Kyoku.Ato then
		BgmOnryo.sageru(NAMAE, P.Kyoku.Bai, 0, 0, P.Kyoku.Modoshi)
	end
end

-- 長い版の、画面の色・溜めの画角・曲。okure は発動の知らせが届くまでに過ぎた秒
local function shizumeru(yotei: OugiMiseba.Yotei, okure: number)
	local iro = P.Iro
	local yoru = OugiMiseba.yoruKa(Lighting.ClockTime, YamiController.omo())
	local bai = if yoru then iro.Yoru else 1
	GamenIro.osu(
		NAMAE,
		{ Akarusa = iro.Akarusa * bai, Kontorasuto = iro.Kontorasuto * bai, Saido = iro.Saido * bai },
		iro.Iri,
		iro.Tamotsu,
		iro.Modoshi
	)
	local iri, tamotsu = OugiMiseba.yoseOf(yotei.saisho, okure)
	if iri then
		Gakaku.osu(NAMAE, P.Gakaku.Do, iri, tamotsu, P.Gakaku.Modoshi)
	end
	local kyoku = P.Kyoku
	BgmOnryo.sageru(
		NAMAE,
		kyoku.Bai,
		kyoku.Iri,
		math.max(yotei.saigo + kyoku.Ato - kyoku.Iri - okure, 0),
		kyoku.Modoshi
	)
	OugiObi.shirusu("SaigoYoru", yoru)
	OugiObi.shirusu("SaigoYose", iri or 0)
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
	local keigen = GekihaHyoji.isKeigen()
	local han = OugiMiseba.hanOf(
		if maeHajime then hajime - maeHajime else nil,
		DaiEnshutsuKanri.isKiki(),
		keigen,
		DaiEnshutsuKanri.ueGaDeteiru(NAMAE)
	)
	maeHajime = hajime
	kai = { hajime = hajime, yotei = yotei, nagai = han == "Nagai", hikatta = false }
	OugiObi.shirusu("SaigoHan", han)
	-- 帯を置けない画面では帯だけを出さない（出さなかった帯のために、ほかの大演出を打ち切らない）
	if han ~= "Nashi" and OugiObi.dasu(han, id, meiOf(id), keigen) then
		local _, total = OugiMiseba.jikanOf(han)
		DaiEnshutsuKanri.hajimeru(NAMAE, total)
	end
	if han == "Nagai" then
		shizumeru(yotei, okure)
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
		OugiObi.shirusu("ChudanKaisu", chudanKaisu)
		yameru()
	end
	if character:GetAttribute("Action") == "Ougi" then
		hajimeru(character, hajime)
	end
end

-- 自分の攻撃の当たりの合図が届いた。奥義の最後の一段なら、追っている奥義に 1 回だけ光らせる。体を止めない合図（届くのが遅れる
-- 飛び道具・途中の当たりで全員を倒した時）は始めた時刻を持たないので、時刻では照らさない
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
	if GekihaHyoji.isKeigen() then
		return
	end
	GamenIro.hikari(HIKARI, P.Hikari.Tsuyosa, P.Hikari.Byo)
	hikariKaisu += 1
	OugiObi.shirusu("HikariKaisu", hikariKaisu)
end

-- 操作キャラクターの立ち絵を読み、帯に入れておく
local function sakiyomi()
	local id = characterIdOf({ player })
	KaoSakiyomi.yomuWasha({ id })
	OugiObi.junbi(id, meiOf(id))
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
	OugiObi.start()
	OugiObi.shirusu("HikariKaisu", 0)
	OugiObi.shirusu("ChudanKaisu", 0)
	-- 上の大演出か危機に譲る。曲は、最後の一撃まで下げたままにする
	DaiEnshutsuKanri.onUchikiri(NAMAE, function()
		OugiObi.uchikiri()
		GamenIro.modosu(NAMAE, Config.Sumiobi.Uchikiri)
		Gakaku.oku(NAMAE, 0, Config.Sumiobi.Uchikiri)
	end)
	GekihaHyoji.onHazureru(yameru)
	GekihaHyoji.onHairu(sakiyomi)
	player:GetAttributeChangedSignal("CharacterId"):Connect(sakiyomi)
	sakiyomi()
	player:GetAttributeChangedSignal(Tegotae.ATTRIBUTE):Connect(tegotaeGaKita)
	player.CharacterAdded:Connect(mimamoru)
	player.CharacterRemoving:Connect(yameru)
	local character = player.Character
	if character then
		task.spawn(mimamoru, character)
	end
end

return OugiMisebaController
