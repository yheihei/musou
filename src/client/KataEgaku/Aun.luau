--!strict
-- アウン（伊賀1 の敵将。棍棒。#573）の通常 3 段とチャージの見た目の描き手。種類（型の Enshutsu の Kind）→ 描き手の表を返す。
-- 形と道具は KataEgakuDogu.luau、呼ぶのは KataEnshutsuController（種類で引くだけ）。描くだけで、判定・ダメージ・予兆には触らない。
-- 乱舞（AunArashi）は別の描き手で、ここでは触らない。味方として出る時も同じ型なので同じに出る。
--
-- 見分けは「重い棍棒が風を巻いて薙ぐ」赤橙と、叩いた土の茶。前はサーバーの仮の見た目（橙の箱・黄色い放射の棒）だった。
-- - AunHarai（払い）: 当たりで、体の右から左へ走る太いかすれの弧（判定の箱の幅まで）と、振り抜いた先の閃光
-- - AunKaeshi（返し）: 当たりで、左から右へ走る同じ弧
-- - AunTataki（叩きつけ）: 当たりで、叩いた所の閃光と、前へ走る地割れ（Kazu 本）と土のつぶて
-- - AunSenpu（旋風。チャージ）: 当たりで、体の周りを一周する太いかすれの弧 3 本（判定の半径の内）が続けて走り、縁に土煙が
--   立つ。カメラの揺れ
-- 大きさは判定の形から決める（前へ届く長さは bamen.hankei、箱の幅は判定の Width）。判定の外へは描かない

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local KataEnshutsu = require(ReplicatedStorage.Shared.KataEnshutsu)
local ArashiDogu = require(script.Parent.Parent.ArashiDogu)
local KataEgakuDogu = require(script.Parent.Parent.KataEgakuDogu)
local KataKazari = require(script.Parent.Parent.KataKazari)
local KataWare = require(script.Parent.Parent.KataWare)

type Dogu = KataEgakuDogu.Dogu
type Bamen = KataEgakuDogu.Bamen

-- 旋風。弧の本数（3 本で一周）、真ん中を通す半径（判定の半径に対する割合）、幅。足もとの閃光は共通の層（KataHade）に任せる
-- （重ねると当たりの瞬間に体が隠れた）
local SENPU_HON = 3
local SENPU_HANKEI = 0.62
local SENPU_HABA0 = 2.6
local SENPU_HABA1 = 5.5
-- 旋風の弧の面の傾き（度。水平だと普段のカメラから細く見えるため、前を少し下げる）
local SENPU_KATAMUKI = 14

local function harai(dogu: Dogu, bamen: Bamen, _ban: number, _kazu: number)
	KataWare.harau(dogu, bamen, false)
end

local function kaeshi(dogu: Dogu, bamen: Bamen, _ban: number, _kazu: number)
	KataWare.harau(dogu, bamen, true)
end

local function tataki(dogu: Dogu, bamen: Bamen, _ban: number, _kazu: number)
	KataWare.tatakiWaru(dogu, bamen)
end

-- 旋風: 体の周りを一周する弧 3 本が続けて走り（前から始まって一回り）、縁に土煙が立つ
local function senpu(dogu: Dogu, bamen: Bamen, _ban: number, _kazu: number)
	local def = bamen.def
	local muki = KataWare.mukiOf(bamen.root)
	local here = bamen.root.Position
	local ashi = Vector3.new(here.X, bamen.ashimoto, here.Z)
	local chushin = ashi + Vector3.new(0, KataWare.TAKASA, 0)
	local hankei = bamen.hankei
	local akarui = dogu.iroOf(def.Iro)
	local tsuchi = dogu.iroOf(def.Iro2)
	local r = hankei * SENPU_HANKEI
	local hiraki = math.pi * 2 / SENPU_HON
	local base = CFrame.lookAt(chushin, chushin + muki) * CFrame.Angles(math.rad(-SENPU_KATAMUKI), 0, 0)
	local obis: { KataKazari.Obi } = {}
	for index = 1, SENPU_HON do
		-- 1 本目は右の前から左の前へ、続けて左から後ろ、後ろから右を通って前へ戻る（上から見て左回り）
		obis[index] = KataKazari.koObi(
			dogu,
			base,
			r,
			(index - 1) * hiraki,
			hiraki,
			SENPU_HABA0,
			SENPU_HABA1,
			KataKazari.E.OMOI,
			akarui,
			KataWare.HIKARI
		)
	end
	local ippon = math.max(def.Nobi / SENPU_HON, 0.01)
	dogu.tasu({
		hajime = os.clock(),
		nagasa = KataEnshutsu.nagasaOf(def),
		koshin = function(t: number)
			local _, kosa = KataEnshutsu.hirogariOf(def, t)
			local toumei = dogu.toumeiOf(KataWare.TOUMEI, kosa or 0)
			for index, obi in obis do
				KataKazari.obiWoMiseru(obi, math.clamp((t - (index - 1) * ippon) / ippon, 0, 1), toumei)
			end
		end,
		kesu = function()
			for _, obi in obis do
				obi.dai:Destroy()
			end
		end,
	})
	-- 縁の土煙（判定の半径の内側に 8 か所）
	local moto = math.atan2(muki.X, muki.Z)
	local jimenOf = ArashiDogu.jimenOf(bamen.ashimoto)
	for index = 1, 8 do
		local kakudo = moto + index / 8 * math.pi * 2
		local ten = KataWare.jimenE(jimenOf, ashi + Vector3.new(math.sin(kakudo), 0, math.cos(kakudo)) * hankei * 0.82)
		dogu.chirasu(ten + Vector3.new(0, 0.8, 0), dogu.KEMURI, tsuchi, 4, 1.8, 6)
	end
	dogu.shime(def, here, hankei)
end

local Aun: { [string]: KataEgakuDogu.Egakite } = {
	AunHarai = { atari = harai },
	AunKaeshi = { atari = kaeshi },
	AunTataki = { atari = tataki },
	AunSenpu = { atari = senpu },
}

return Aun
