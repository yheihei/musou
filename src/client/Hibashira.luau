--!strict
-- 火柱の描き方（#544 で、宇迦の描き手 KataEgaku/Uka から移した）。宇迦の型と、当たりの所に立つ火柱（判定の見た目 Hibashira。
-- 久遠の鬼火・猫の目）が共通に使う。
--
-- - tateru は柱を並べて立てる（外の炎の色の柱と、白い芯）。部品は呼ぶ側の道具（KataEgakuDogu.Dogu）で作って動かす
-- - start は、サーバーが判定の中心に置いた目印（HibashiraMitame の TAG。Combat/Vfx.hibashira）を見張り、その場所へ柱を立てる。
--   並びと大きさは ReplicatedStorage.Shared.HibashiraMitame（判定の円の外へ出さない）
-- - 描くだけで、判定・ダメージ・予兆の印には触らない

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local HibashiraMitame = require(ReplicatedStorage.Shared.HibashiraMitame)
local KataEgakuDogu = require(script.Parent.KataEgakuDogu)

type Dogu = KataEgakuDogu.Dogu

-- 火柱（外の炎の色の柱と、白い芯）。ichi は地面の位置、futosa は太さ、takasa は高さ、okure は立ち始めるまでの秒
export type Hashira = { ichi: Vector3, futosa: number, takasa: number, okure: number }

local Hibashira = {}

-- 火柱が立ち上がりきる秒
local TATSU = 0.09
-- 火柱がカメラと操作キャラの間に立っても、体と足元の予兆が柱ごしに見えるようにする値（#307。前は外の柱が太さいっぱいで
-- 透明度 0.4、芯が太さの 0.4 倍で、柱 1 本が操作キャラの体を隠した）。外の柱は太さを HASHIRA_SOTO 倍に細くして大きく透かし、
-- 明るいのは細い芯だけにする。明かりも弱める。判定には関係しない
local HASHIRA_SOTO = 0.72
local HASHIRA_SOTO_TOUMEI = 0.82
local HASHIRA_SHIN = 0.2
local HASHIRA_AKARI = 0.8
-- カメラから見て操作キャラの手前に重なる柱（dogu.temaeOf）は、さらに透かす。重なりきった時の外の柱と芯の透明度と、
-- 重なりを見る幅に足す体の幅の半分
local HASHIRA_TEMAE_SOTO = 0.96
local HASHIRA_TEMAE_SHIN = 0.9
Hibashira.TEMAE_KARADA = 1.6
-- 火の粉と煙も、手前に重なる時は減らす（残す割合）
Hibashira.TEMAE_KONA = 0.15

-- 火柱を立てる。TATSU 秒で立ち上がり、揺らぎながら細って nokori 秒で消える。iro は外の柱、shinIro は芯の色。akari なら芯に明かりを付ける
function Hibashira.tateru(dogu: Dogu, iro: Color3, shinIro: Color3, nokori: number, list: { Hashira }, akari: boolean)
	local items: { { soto: Part, shin: Part, hashira: Hashira } } = {}
	local saigo = 0
	for index, hashira in list do
		local soto = dogu.buhin(Vector3.new(0.2, hashira.futosa * HASHIRA_SOTO, hashira.futosa * HASHIRA_SOTO), iro, 1)
		soto.Shape = Enum.PartType.Cylinder
		local shin =
			dogu.buhin(Vector3.new(0.2, hashira.futosa * HASHIRA_SHIN, hashira.futosa * HASHIRA_SHIN), shinIro, 1)
		shin.Shape = Enum.PartType.Cylinder
		if akari then
			local light = Instance.new("PointLight")
			light.Color = iro
			light.Range = 12
			light.Brightness = HASHIRA_AKARI
			light.Parent = shin
		end
		items[index] = { soto = soto, shin = shin, hashira = hashira }
		saigo = math.max(saigo, hashira.okure)
	end
	dogu.tasu({
		hajime = os.clock(),
		nagasa = saigo + TATSU + nokori,
		koshin = function(t: number)
			for index, item in items do
				local u = t - item.hashira.okure
				if u < 0 then
					continue
				end
				local nobi = math.clamp(u / TATSU, 0, 1)
				local kosa = 1 - math.clamp((u - TATSU) / nokori, 0, 1)
				local takasa = math.max(item.hashira.takasa * (1 - (1 - nobi) ^ 2), 0.2)
				local futosa = item.hashira.futosa * (0.4 + 0.6 * kosa) * (1 + 0.1 * math.sin(u * 42 + index * 2.1))
				local ichi = item.hashira.ichi
				item.soto.Size = Vector3.new(takasa, futosa * HASHIRA_SOTO, futosa * HASHIRA_SOTO)
				item.soto.CFrame = CFrame.new(ichi + Vector3.new(0, takasa / 2, 0)) * CFrame.Angles(0, 0, math.pi / 2)
				local temae = dogu.temaeOf(ichi, item.hashira.futosa * HASHIRA_SOTO / 2 + Hibashira.TEMAE_KARADA)
				local sotoToumei = HASHIRA_SOTO_TOUMEI + (HASHIRA_TEMAE_SOTO - HASHIRA_SOTO_TOUMEI) * temae
				item.soto.Transparency = dogu.toumeiOf(sotoToumei, kosa)
				local shinTakasa = takasa * 0.9
				item.shin.Size = Vector3.new(shinTakasa, futosa * HASHIRA_SHIN, futosa * HASHIRA_SHIN)
				item.shin.CFrame = CFrame.new(ichi + Vector3.new(0, shinTakasa / 2, 0))
					* CFrame.Angles(0, 0, math.pi / 2)
				item.shin.Transparency = dogu.toumeiOf(0.05 + (HASHIRA_TEMAE_SHIN - 0.05) * temae, kosa)
			end
		end,
		kesu = function()
			for _, item in items do
				item.soto:Destroy()
				item.shin:Destroy()
			end
		end,
	})
end

-- 目印の部品 shirushi の所に柱を立てる
local function shirushiWoEgaku(dogu: Dogu, shirushi: Instance)
	local hankei = shirushi:GetAttribute(HibashiraMitame.HANKEI)
	local iro = shirushi:GetAttribute(HibashiraMitame.IRO)
	if not shirushi:IsA("BasePart") or type(hankei) ~= "number" or typeof(iro) ~= "Color3" then
		return
	end
	local def = Config.Kata.Hibashira
	local moto = shirushi.Position
	local mannaka: { Hashira } = {}
	local mawari: { Hashira } = {}
	for index, item in HibashiraMitame.narabiOf(hankei) do
		table.insert(if index == 1 then mannaka else mawari, {
			ichi = moto + Vector3.new(item.x, 0, item.z),
			futosa = item.futosa,
			takasa = item.takasa,
			okure = item.okure,
		})
	end
	local shin = dogu.iroOf(def.Shin)
	-- 明かりは真ん中の 1 本だけ
	Hibashira.tateru(dogu, iro, shin, def.Nokori, mannaka, true)
	Hibashira.tateru(dogu, iro, shin, def.Nokori, mawari, false)
	local temae = dogu.temaeOf(moto, hankei / 2 + Hibashira.TEMAE_KARADA)
	local kona = math.floor(def.Kona * (1 - (1 - Hibashira.TEMAE_KONA) * temae) + 0.5)
	if kona > 0 then
		dogu.chirasu(moto + Vector3.new(0, 2, 0), dogu.KIRAMEKI, iro, kona, 0.9, hankei * 1.5)
	end
end

-- サーバーの目印を見張る
function Hibashira.start(dogu: Dogu)
	CollectionService:GetInstanceAddedSignal(HibashiraMitame.TAG):Connect(function(instance: Instance)
		shirushiWoEgaku(dogu, instance)
	end)
end

return Hibashira
