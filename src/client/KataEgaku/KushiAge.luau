--!strict
-- 団子の串を天へ放つ、溜めの見た目（#696。種類 KushiAge）。続けて置く当たり（型の欄 Oki の Ashimoto）で串を降らせる型の、体の側の
-- 絵。1 本目の影が出る直前（Oki の Delay が無ければ溜めの終わり）に、頭の上から串が 3 本続けて空へ飛び上がり、この後に上から降る
-- ことを読ませる。降る串と影は、サーバーの目印から OchiruMono が描く（この種類が無くても出る）。色と数はこの描き手の値

local KataEgakuDogu = require(script.Parent.Parent.KataEgakuDogu)
local OchiruMono = require(script.Parent.Parent.OchiruMono)

type Dogu = KataEgakuDogu.Dogu
type Bamen = KataEgakuDogu.Bamen

-- 飛ぶ本数と、次の 1 本までの秒、最後の 1 本が飛んでから 1 本目の影が出るまでの秒
local KAZU = 3
local MA = 0.12
local NOKORI = 0.1
-- 串の長さ、飛び始めの高さ（足もとから串の真ん中まで）、上がる高さ、上がる秒、横への開き
local NAGASA = 6
local HAJIME = 9
local AGARU = 34
local BYO = 0.42
local HIRAKI = 4
local HIKARI = Color3.fromRGB(255, 226, 160)

local function hajime(dogu: Dogu, bamen: Bamen)
	local list: { { kushi: OchiruMono.Kushi, at: number, yoko: number, hikatta: boolean, kieta: boolean } } = {}
	-- 1 本目の影までの秒（Oki の Delay）は表の秒なので、型の速さで縮んだ分を Active の比で合わせる（bamen.kata の注意）
	local oki = bamen.kata.Oki
	local okure = if oki then oki.Delay or 0 else 0
	local chijimi = bamen.timeline.Active / math.max(bamen.kata.Active, 0.01)
	local saigo = bamen.timeline.Startup + okure * chijimi - NOKORI
	bamen.jotai.koshin = function(t: number, root: BasePart, ashimoto: number)
		for ban = 1, KAZU do
			local at = saigo - (KAZU - ban) * MA
			-- 1 本ずつ、飛ぶ少し前に作る
			if not list[ban] and t >= at - 0.2 then
				list[ban] = {
					kushi = OchiruMono.kushi(dogu, NAGASA),
					at = at,
					yoko = (ban - (KAZU + 1) / 2) * HIRAKI,
					hikatta = false,
					kieta = false,
				}
			end
		end
		for _, item in list do
			local u = (t - item.at) / BYO
			if u < 0 or item.kieta then
				continue
			end
			-- 上がりきった後も 1 度は描いて、透明にしてから止める（コマが飛んでも空に残さない）
			item.kieta = u >= 1
			local agari = 1 - (1 - math.clamp(u, 0, 1)) ^ 2
			local moto = CFrame.new(root.Position.X, ashimoto + HAJIME, root.Position.Z) * root.CFrame.Rotation
			if not item.hikatta and not item.kieta then
				item.hikatta = true
				dogu.chirasu(moto.Position, dogu.KIRAMEKI, HIKARI, 6, 0.9, 12)
			end
			local cf = moto
				* CFrame.new(item.yoko * agari, AGARU * agari, 0)
				* CFrame.Angles(0, 0, -math.rad(item.yoko * 2))
			item.kushi.oku(cf, math.clamp((u - 0.55) / 0.45, 0, 1))
		end
	end
	table.insert(bamen.jotai.kesu, function()
		for _, item in list do
			item.kushi.kesu()
		end
	end)
end

return { KushiAge = { hajime = hajime } } :: { [string]: KataEgakuDogu.Egakite }
