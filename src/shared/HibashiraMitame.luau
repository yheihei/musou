--!strict
-- 当たりの所に立つ火柱（判定の見た目 Hibashira。#544）の決まり。Roblox の API は使わない。値は Config.luau の Kata 節の Hibashira。
-- サーバー（Combat/Vfx.hibashira）は、判定の中心の地面に目印の部品（タグ TAG と、半径・色の Attribute）を置くだけで、描くのは
-- 各クライアントの Hibashira.luau（カメラと操作キャラの間に立つ柱を、その画面だけで透かすため。#307）

local Config = require("./Config")

local HibashiraMitame = {}

HibashiraMitame.TAG = "Hibashira"
-- 目印の Attribute の名前。判定の半径（数）と、柱の色（Color3）
HibashiraMitame.HANKEI = "Hankei"
HibashiraMitame.IRO = "Iro"

-- 柱 1 本。x・z は判定の中心からのずれ
export type Hashira = { x: number, z: number, futosa: number, takasa: number, okure: number }

-- 半径 hankei の円の中に立てる柱。真ん中の太い 1 本（最初の要素）と、周りの細い Kazu 本。どれも円の外へ出さない
function HibashiraMitame.narabiOf(hankei: number, def: Config.HibashiraDef?): { Hashira }
	local d = def or Config.Kata.Hibashira
	local list: { Hashira } = {
		{ x = 0, z = 0, futosa = hankei * d.Futosa, takasa = d.Takasa, okure = 0 },
	}
	local futosa = hankei * d.MawariFutosa
	local kyori = math.min(hankei * d.MawariKyori, hankei - futosa / 2)
	for index = 1, d.Kazu do
		local kaku = (index - 0.5) / d.Kazu * math.pi * 2
		table.insert(list, {
			x = math.cos(kaku) * kyori,
			z = math.sin(kaku) * kyori,
			futosa = futosa,
			takasa = d.MawariTakasa,
			okure = d.Okure,
		})
	end
	return list
end

return HibashiraMitame
