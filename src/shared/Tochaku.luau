--!strict
-- 戦の途中で戦場へ着く将（#184）の、着く条件の計算。Roblox の API は使わない。流すのはサーバーの TochakuService。
-- 条件はステージの定義（Stages.luau の tochaku）に置く。
--
-- - tonari は、味方軍が敵軍の本陣の隣の拠点（配置のつながりで本陣と直接つながる拠点）のどれかを制圧したら着く
-- - taijo は、その将が最終離脱したら着く
-- - どの条件も、最初に起きた 1 回で着く

local Haichi = require("./Haichi")
local Gun = require("./Gun")
local Stages = require("./Stages")

local Tochaku = {}

-- 配置 haichi の、敵軍の本陣の隣の拠点 ID（集合）
function Tochaku.tonariOf(haichi: Haichi.Haichi): { [string]: boolean }
	local honjin: string? = nil
	for _, kyoten in haichi.kyoten do
		if kyoten.honjin and kyoten.gun == "Tekigun" then
			honjin = kyoten.id
			break
		end
	end
	local result: { [string]: boolean } = {}
	if not honjin then
		return result
	end
	for _, route in haichi.tsunagari do
		if route.kyotenA == honjin then
			result[route.kyotenB] = true
		elseif route.kyotenB == honjin then
			result[route.kyotenA] = true
		end
	end
	return result
end

-- 軍 gun が拠点 kyotenId を制圧したことで着くか
function Tochaku.seiatsuDeTsuku(
	joken: Stages.Tochaku,
	tonari: { [string]: boolean },
	kyotenId: string,
	gun: Gun.Gun
): boolean
	return joken.tonari == true and gun == "Mikatagun" and tonari[kyotenId] == true
end

-- 上忍 joninId の最終離脱で着くか
function Tochaku.taijoDeTsuku(joken: Stages.Tochaku, joninId: string): boolean
	return joken.taijo == joninId
end

return Tochaku
