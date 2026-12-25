--!strict
-- とどめの吹き飛び（#633・#635）。プレイヤーか将の攻撃で下忍か将を倒した時だけ、その場に倒れる代わりに、当たった向きへ飛ばす。
-- Roblox の API は使わない。体を動かすのは Combat/Hanno（shitome）、値は Config.luau の EnemyReaction 節の Shitome。
--
-- - 初速は、倒した当たりの反応（のけぞり・吹き飛び・打ち上げ）ごとに決める（shosokuOf）。生きている敵の飛び方は変えない
-- - 当たった姿で少し止めてから、攻撃元に近い体から順に飛ばす（okureOf）。空中で倒した体は止めない
-- - 空中では後ろへ反り、ひねりと横の傾きを 1 体ごとに変える。打ち上げで倒した体の一部は、後ろへ宙返りする（kimeru）。乱数は
--   呼ぶ側が渡す（0〜1 を返す関数）ので、同じ数を渡せば同じ飛び方になる
-- - 着地は、反った体の下の端で見る（ashiOf）。落ちる速さが足りていれば 1 回だけ小さく跳ね（haneOf）、最後は滑って仰向けになる

local Config = require("./Config")
local Trajectory = require("./Trajectory")

local Shitome = {}

export type Params = Config.ShitomeSection

-- 1 体の飛び方。shosoku は初速、okure は飛び始めるまで止める秒、sori は後ろへの反り・hineri は縦の軸のひねり・katamuki は横の
-- 傾き・kaiten は宙返りの角度（度）、taiku は平らな地面に着くまでの見込みの秒（宙返りはこの秒で 1 回転する）
export type Tobi = {
	shosoku: vector,
	okure: number,
	sori: number,
	hineri: number,
	katamuki: number,
	kaiten: number,
	taiku: number,
}

-- 反応 reaction、攻撃元から受ける側への向き muki（水平の成分だけ使う）、技の吹き飛ばす強さ force で倒した時の初速。sho は将の体か
function Shitome.shosokuOf(
	reaction: Config.Reaction,
	muki: vector,
	force: number,
	params: Params?,
	sho: boolean?
): vector
	local p = params or Config.EnemyReaction.Shitome
	local yoko, ue = p.Nokezori.Yoko, p.Nokezori.Ue
	if sho then
		-- 将は、下忍の下限を使わない（重いので、弱い当たりでは近くに落ちる）
		yoko, ue = p.Sho.Yoko[1], p.Sho.Ue[1]
	end
	if reaction == "Knockback" then
		yoko = math.clamp(force * p.Fukitobi.YokoBai, yoko, p.Fukitobi.YokoJogen)
		ue = math.clamp(force * p.Fukitobi.UeBai, ue, p.Fukitobi.UeJogen)
	elseif reaction == "Launch" then
		yoko = math.min(math.max(force * p.Uchiage.YokoBai, p.Uchiage.YokoKagen), yoko)
		ue = math.clamp(force * p.Uchiage.UeBai, ue, p.Uchiage.UeJogen)
	end
	if sho then
		yoko = math.clamp(yoko, p.Sho.Yoko[1], p.Sho.Yoko[2])
		ue = math.clamp(ue, p.Sho.Ue[1], p.Sho.Ue[2])
	end
	local flat = vector.create(muki.x, 0, muki.z)
	local mukau = if vector.magnitude(flat) < 1e-6 then vector.zero else vector.normalize(flat)
	return mukau * yoko + vector.create(0, ue, 0)
end

-- 当たった姿で止める秒。攻撃元からの水平の離れ kyori が遠いほど遅く飛ばす。空中の体と寝ている体は止めない。将は長く止める
function Shitome.okureOf(kyori: number, tomenai: boolean, params: Params?, sho: boolean?): number
	local p = params or Config.EnemyReaction.Shitome
	if tomenai then
		return 0
	end
	return math.min((if sho then p.Sho.Tome else p.Tome) + kyori / p.Nami, p.OkureJogen)
end

-- 1 体の飛び方を決める。tomenai は当たった姿で止めない体（空中・寝ている）か、takasa は立っている時の地面から体の中心までの高さ、
-- ransu は 0〜1 の乱数を返す関数、sho は将の体か
function Shitome.kimeru(
	reaction: Config.Reaction,
	muki: vector,
	force: number,
	kyori: number,
	tomenai: boolean,
	takasa: number,
	ransu: () -> number,
	params: Params?,
	sho: boolean?
): Tobi
	local p = params or Config.EnemyReaction.Shitome
	local function haba(range: number): number
		return (ransu() * 2 - 1) * range
	end
	local moto = Shitome.shosokuOf(reaction, muki, force, p, sho)
	local bai = 1 + haba(p.Barake.Hayasa)
	local kaku = math.rad(haba(p.Barake.Muki))
	local c, s = math.cos(kaku), math.sin(kaku)
	local shosoku = vector.create(
		(moto.x * c - moto.z * s) * bai,
		moto.y * (1 + haba(p.Barake.Hayasa)),
		(moto.x * s + moto.z * c) * bai
	)
	local chuugaeri = reaction == "Launch" and ransu() < p.Uchiage.Chuugaeri
	local sori = p.Sori[1] + ransu() * (p.Sori[2] - p.Sori[1])
	-- 反った体は、立った体より低い所まで落ちてから着く
	local taiku = Trajectory.landingTime(
		Trajectory.new(vector.create(0, takasa, 0), shosoku),
		Shitome.ashiOf(takasa, p.Ne.Takasa, sori)
	) or 0
	return {
		shosoku = shosoku,
		okure = Shitome.okureOf(kyori, tomenai, p, sho),
		sori = sori,
		hineri = haba(p.Hineri),
		katamuki = haba(p.Katamuki),
		-- 速すぎる宙返りは、複製の間隔で粗く見える
		kaiten = if chuugaeri and taiku > 0 and 360 / taiku <= p.KaitenJogen then 360 else 0,
		taiku = taiku,
	}
end

-- 飛び始めてから t 秒の、後ろへの反り・ひねり・横の傾き（度）
function Shitome.katachiOf(tobi: Tobi, t: number, params: Params?): (number, number, number)
	local p = params or Config.EnemyReaction.Shitome
	if t <= 0 then
		return 0, 0, 0
	end
	local yose = 1 - math.exp(-3 * t / p.SoriByo)
	local mawari = if tobi.kaiten > 0 and tobi.taiku > 0 then tobi.kaiten * math.min(t / tobi.taiku, 1) else 0
	return tobi.sori * yose + mawari, tobi.hineri * yose, tobi.katamuki * yose
end

-- 後ろへ sori 度反った体の、中心から下の端までの長さ。takasa は立っている時、ne は寝ている時の中心の高さ
function Shitome.ashiOf(takasa: number, ne: number, sori: number): number
	return ne + math.max(takasa - ne, 0) * math.abs(math.cos(math.rad(sori)))
end

-- 速さ velocity で落ちた体が跳ね返る初速。落ちる速さが足りないか、もう跳ねた（kaisu）なら nil
function Shitome.haneOf(velocity: vector, kaisu: number, params: Params?): vector?
	local p = params or Config.EnemyReaction.Shitome
	if kaisu >= 1 or -velocity.y < p.Hane.Saitei then
		return nil
	end
	return vector.create(velocity.x * p.Hane.Yoko, -velocity.y * p.Hane.Ue, velocity.z * p.Hane.Yoko)
end

-- 着地の土けむりの合図（Combat/Chakuchi が workspace に書き、クライアントの ChakuchiController が読む）
Shitome.CHAKUCHI_ATTRIBUTE = "Chakuchi"

-- 着地した所（世界の位置）の並び list を、番号 bango の 1 行にする
function Shitome.kemuriKaku(bango: number, list: { vector }): string
	local parts = { tostring(bango) }
	for _, ichi in list do
		table.insert(parts, string.format("%.1f,%.1f,%.1f", ichi.x, ichi.y, ichi.z))
	end
	return table.concat(parts, ";")
end

-- 合図の 1 行から、着地した所の並び。形が違えば空
function Shitome.kemuriYomu(value: unknown): { vector }
	local list = {}
	if type(value) == "string" then
		for x, y, z in string.gmatch(value, ";(-?[%d%.]+),(-?[%d%.]+),(-?[%d%.]+)") do
			table.insert(list, vector.create(tonumber(x) or 0, tonumber(y) or 0, tonumber(z) or 0))
		end
	end
	return list
end

return Shitome
