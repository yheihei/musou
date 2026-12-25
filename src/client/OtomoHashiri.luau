--!strict
-- 地面を走って付いてくる相棒（Config の Otomo 節の Hashiru。シャオランのリーリー。#599）の、居場所と姿を 1 フレームずつ進める。
-- 呼ぶのは Otomo だけで、見た目だけ。姿は骨（KataMesh の hone）の回転で作る。
--
-- - 主の横の場所（Migi・Mae）から Hajimeru より離れたら走り出し、Tomaru まで寄ったら止まる（主がその場で向きを変えても、すぐには回り込まない）
-- - 走る間は進む向きを、止まっている間は主と同じ向きを見る
-- - 足もとの地面を自分の所で読むので、主が跳んでも打ち上げられても地面に残る

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Ground = require(ReplicatedStorage.Shared.Ground)

local OtomoHashiri = {}

-- 地面を探す高さと深さ（前の足もとから。スタッド）と、除く物の一覧を作り直す間隔（秒）
local JIMEN_UE = 4
local JIMEN_SHITA = 9
local NOZOKU_KANKAKU = 1
-- 主が立っているとみなす上下の速さと、その間にこれより高さが違えば主の足もとから地面を探し直す高さ
local TATSU_HAYASA = 1
local TAKASA_CHIGAI = 4
-- 落ちる速さの増え方（スタッド/秒²）と、坂や段として滑らかに合わせる高さ・その速さ（1/秒）
local OCHIRU = 140
local DAN = 1.2
local DAN_YOSE = 25
-- 走る姿へ移る速さ（1/秒）
local SUGATA_YOSE = 12
-- 腕を振る時に、広げた腕を下げる角度（度）と、走る時に体に逆らって前を向く頭・ひねる腰と頭の角度
local UDE_SAGE = 28
local ATAMA_OKOSU = 10
local HINERI = 10
-- 立っている間の、1 往復の秒と、頭と腕を揺らす角度（度）
local TATSU_BYO = 1.4
local TATSU_ATAMA = 5
local TATSU_UDE = 12
-- 体の部隊と将の個体の置き場（サーバーが作る）。地面として数えない
local KOTAI = { "Enemies", "JoninKotai" }

export type Jotai = {
	ashi: Vector3,
	ochiru: number,
	hashiru: boolean,
	-- 歩み（1 で 1 歩）と、走る姿の重ね具合（0〜1）
	ho: number,
	omomi: number,
	muki: number,
}

-- 骨の名前ごとの回転（Bone.Transform）
export type Sugata = { [string]: CFrame }

-- 主の足もと・向き（度でなくラジアン）・上下の速さ
export type Aruji = { ashimoto: Vector3, yaw: number, joge: number }

local nozoku: { Instance } = {}
local nozokuAt = -math.huge

local function nozokuOf(): { Instance }
	local ima = os.clock()
	if ima - nozokuAt > NOZOKU_KANKAKU then
		nozokuAt = ima
		local list: { Instance } = {}
		for _, name in KOTAI do
			local folder = workspace:FindFirstChild(name)
			if folder then
				table.insert(list, folder)
			end
		end
		nozoku = Ground.excludedOf(list)
	end
	return nozoku
end

local function jimenOf(ichi: Vector3, takasa: number): number?
	local hit = Ground.raycast(
		Vector3.new(ichi.X, takasa + JIMEN_UE, ichi.Z),
		Vector3.new(0, -(JIMEN_UE + JIMEN_SHITA), 0),
		nozokuOf(),
		true
	)
	return if hit then hit.Position.Y else nil
end

local function suihei(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

local function kaiten(x: number, y: number, z: number): CFrame
	return CFrame.fromEulerAnglesYXZ(math.rad(x), math.rad(y), math.rad(z))
end

-- 歩み ho・走る姿の重ね具合 omomi の骨の回転。骨の前は +Z、左は +X
local function sugataOf(def: Config.OtomoHashiruDef, ho: number, omomi: number): Sugata
	local yoko, mae = math.sin(math.pi * ho) * omomi, math.cos(math.pi * ho) * omomi
	local tatsu = math.sin(os.clock() / TATSU_BYO * 2 * math.pi) * (1 - omomi)
	local sage = UDE_SAGE * omomi
	return {
		Koshi = kaiten(def.Maenomeri * omomi, HINERI * mae, def.Furu * yoko),
		Atama = kaiten(-ATAMA_OKOSU * omomi, -HINERI * mae, TATSU_ATAMA * tatsu - def.Furu * 0.7 * yoko),
		UdeL = kaiten(def.Ude * mae, 0, TATSU_UDE * tatsu - sage),
		UdeR = kaiten(-def.Ude * mae, 0, TATSU_UDE * tatsu + sage),
		-- 体の前傾の分を足から引き、前と後ろへ同じだけ踏み出す
		AshiL = kaiten(-def.Ashi * mae - def.Maenomeri * omomi, 0, 0),
		AshiR = kaiten(def.Ashi * mae - def.Maenomeri * omomi, 0, 0),
	}
end

-- 足もとが ashi、向きが muki の所から始める
function OtomoHashiri.hajime(ashi: Vector3, muki: number): Jotai
	return { ashi = ashi, ochiru = 0, hashiru = false, ho = 0, omomi = 0, muki = muki }
end

-- 1 フレーム進め、足もとの置き方と、骨の回転を返す
function OtomoHashiri.koshin(jotai: Jotai, def: Config.OtomoHashiruDef, aruji: Aruji, dt: number): (CFrame, Sugata)
	local saki = aruji.ashimoto + CFrame.Angles(0, aruji.yaw, 0):VectorToWorldSpace(Vector3.new(def.Migi, 0, -def.Mae))
	local ashi = jotai.ashi
	if (saki - ashi).Magnitude > def.Hanare then
		ashi = Vector3.new(saki.X, jimenOf(saki, aruji.ashimoto.Y) or aruji.ashimoto.Y, saki.Z)
		jotai.hashiru, jotai.ochiru, jotai.omomi, jotai.muki = false, 0, 0, aruji.yaw
	end

	-- 横の動き
	local sa = suihei(saki - ashi)
	local kyori = sa.Magnitude
	if kyori > def.Hajimeru then
		jotai.hashiru = true
	elseif kyori < def.Tomaru then
		jotai.hashiru = false
	end
	local hayasa = 0
	if jotai.hashiru and kyori > 0 then
		hayasa = math.min(kyori * def.Yose, def.Saidai)
		local tsugi = ashi + sa.Unit * math.min(hayasa * dt, kyori)
		-- 主の体を突き抜けず、横へよける
		local soto = suihei(tsugi - aruji.ashimoto)
		if soto.Magnitude < def.Yokeru and soto.Magnitude > 0.01 then
			tsugi += soto.Unit * (def.Yokeru - soto.Magnitude)
		end
		ashi = Vector3.new(tsugi.X, ashi.Y, tsugi.Z)
	end

	-- 足もとの高さ
	local tatsu = math.abs(aruji.joge) < TATSU_HAYASA
	local moto = if tatsu and math.abs(aruji.ashimoto.Y - ashi.Y) > TAKASA_CHIGAI then aruji.ashimoto.Y else ashi.Y
	local jimen = jimenOf(ashi, moto) or moto
	local y = ashi.Y
	if y - jimen > DAN then
		jotai.ochiru += OCHIRU * dt
		y = math.max(y - jotai.ochiru * dt, jimen)
	else
		jotai.ochiru = 0
		y += (jimen - y) * (1 - math.exp(-DAN_YOSE * dt))
	end
	ashi = Vector3.new(ashi.X, y, ashi.Z)
	jotai.ashi = ashi

	-- 向き
	local mokuhyo = if hayasa > def.Hayasa * 0.15 then math.atan2(-sa.X, -sa.Z) else aruji.yaw
	local chigai = (mokuhyo - jotai.muki + math.pi) % (2 * math.pi) - math.pi
	jotai.muki += chigai * (1 - math.exp(-def.MukiYose * dt))

	-- 走る姿。1 歩ごとに跳ねる
	local wariai = math.min(hayasa / def.Hayasa, 1)
	jotai.omomi += ((if jotai.hashiru then math.sqrt(wariai) else 0) - jotai.omomi) * (1 - math.exp(-SUGATA_YOSE * dt))
	if jotai.omomi < 0.02 then
		jotai.ho = 0
	else
		-- 姿が一番大きくなる速さより速い間は、歩幅が伸びて足が滑らないよう、歩数を速さに合わせて増やす（主の疾走。#639）
		local hosuu = def.HoSukunai + (def.HoOoi - def.HoSukunai) * wariai
		jotai.ho += dt * math.min(hosuu * math.max(hayasa / def.Hayasa, 1), def.HoSaidai)
	end
	local ue = def.Haneru * math.abs(math.sin(math.pi * jotai.ho)) * jotai.omomi
	return CFrame.new(ashi + Vector3.yAxis * ue) * CFrame.Angles(0, jotai.muki, 0), sugataOf(def, jotai.ho, jotai.omomi)
end

return OtomoHashiri
