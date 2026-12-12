--!strict
-- 門（#159 の PM判断 2026-11-20。伊賀2 の新しい配置）の計算。区画を東西に端から端まで仕切る壁と、口を塞ぐ扉の位置と大きさ、
-- 人が門のどちらの側にいるか、門の外に残った人を移す先を求める。位置は Haichi.luau の mon、数値は Config.luau の Mon 節、
-- 壁と扉を置いて開け閉めするのは MonService。
--
-- - 座標は区画の中心からのスタッド（X は東、Z は南が +）。Haichi.luau の mon・kyoten と同じ
-- - 門のある壁は、z の位置で区画を東西に端から端まで（kukakuSizeX）仕切り、x を中心に幅 haba の口を開ける
-- - 同じ z に門を並べると、1 枚の壁に口が並ぶ（#159 の伊賀3。搦手門・大手門・水門）。門ごとの壁は、隣の門との間を 2 つの口の
--   真ん中で分けて持つ（hashiOf）。合わせると区画を端から端まで仕切る 1 枚で、口ごとに扉が付く。門が 1 つの線は今までどおり
-- - 門の側は、壁を挟んで kyotenA の拠点がある側（A）と kyotenB の拠点がある側（B）。向き（mukiOf）は、門の線から見た
--   kyotenA の側の Z の向き（+1 は南、-1 は北）
-- - 門の線から B の側へ、扉の厚みの半分と余裕（GawaYoyu）より先にいなければ A の側とみなす（扉に埋まった人も A の側）
-- - 移す先は、口の中心から B の側へ UtsusuKyori。出撃の順番ごとに東西へ UtsusuKankaku ずつずらし（中心、東、西、東…）、
--   口の端から UtsusuFuchi より内側に収める

local Config = require("./Config")

local Mon = {}

-- 壁と扉を置くフォルダー（Workspace の下。MonService が置く）の名前と、門 id の扉の部品の名前。クライアントの描き手
-- （OkimonoEgakuController。衝車が打つたびに扉を揺らす。#312）も同じ名前で扉を探す
Mon.FOLDER = "Mon"

function Mon.tobiraNameOf(id: string): string
	return `{id}Tobira`
end

-- 門の位置（Haichi.MonIchi と同じ形のうち、計算に使う分）
-- mitame は見た目の種類（Mon.MITAME。省くと Config の Mon 節の Monpi の Kitei。#371）
export type Ichi = {
	id: string,
	x: number,
	z: number,
	haba: number,
	kyotenA: string,
	kyotenB: string,
	mitame: string?,
	zai: string?, -- 門扉の縦材。省くと従来の扉板（Config.Mon.Monpi.Zai）
}
-- 水平の四角（中心と、東西・南北の大きさ）
export type Shikaku = { x: number, z: number, sizeX: number, sizeZ: number }
export type Gawa = "A" | "B"

-- 門の線から見た kyotenA の側の Z の向き（+1 は南、-1 は北）。kyotenA の拠点の位置で決め、門の線の上か無ければ
-- kyotenB の拠点の反対の側、それも決まらなければ南
function Mon.mukiOf(mon: Ichi, kyoten: { [string]: { x: number, z: number } }): number
	local a = kyoten[mon.kyotenA]
	if a and a.z ~= mon.z then
		return if a.z > mon.z then 1 else -1
	end
	local b = kyoten[mon.kyotenB]
	if b and b.z ~= mon.z then
		return if b.z > mon.z then -1 else 1
	end
	return 1
end

-- 門 mon の壁が受け持つ東西の範囲（西の端と東の端の x）。ふつうは区画の端から端まで。narabi（同じ配置の門の並び）に
-- 同じ z の門があれば、その門との間は、2 つの口の向かい合う端の真ん中まで（同じ線の門の壁が重ならず、すき間も空かない）
function Mon.hashiOf(mon: Ichi, kukakuSizeX: number, narabi: { Ichi }?): (number, number)
	local nishi, higashi = -kukakuSizeX / 2, kukakuSizeX / 2
	for _, tonari in narabi or {} do
		if tonari.id ~= mon.id and tonari.z == mon.z then
			if tonari.x < mon.x then
				nishi = math.max(nishi, (tonari.x + tonari.haba / 2 + mon.x - mon.haba / 2) / 2)
			else
				higashi = math.min(higashi, (mon.x + mon.haba / 2 + tonari.x - tonari.haba / 2) / 2)
			end
		end
	end
	return nishi, higashi
end

-- 門 a と門 b が同じ線（同じ z）に並ぶか
function Mon.onajiSen(a: Ichi, b: Ichi): boolean
	return a.id ~= b.id and a.z == b.z
end

-- 門 mon の壁が、区画の西の端・東の端まで届くか（hashiOf の端が区画の端か）。同じ線に並ぶ門のうち、いちばん西の門だけが
-- 西の端に、いちばん東の門だけが東の端に届く。門が 1 つの線は両方 true
function Mon.hashiKa(mon: Ichi, kukakuSizeX: number, narabi: { Ichi }?): (boolean, boolean)
	local nishi, higashi = Mon.hashiOf(mon, kukakuSizeX, narabi)
	return nishi <= -kukakuSizeX / 2, higashi >= kukakuSizeX / 2
end

-- 門の線（同じ z に並ぶ門のまとまり。壁 1 枚）。mon は西（x が小さい方）から順
export type Sen = { z: number, mon: { Ichi } }

-- 門の並び narabi を、線（同じ z）ごとにまとめる。線は北（z が小さい方）から順。城の見た目（Iga2ShinShiro.luau・
-- Iga3Shiro.luau）が、壁の線の数で決まる物（外周の壁の切れ目・曲輪の地面の帯）を、門の数でなく線の数で数えるのに使う
function Mon.senOf(narabi: { Ichi }): { Sen }
	local sorted = table.clone(narabi)
	table.sort(sorted, function(a, b)
		if a.z ~= b.z then
			return a.z < b.z
		end
		if a.x ~= b.x then
			return a.x < b.x
		end
		return a.id < b.id
	end)
	local result: { Sen } = {}
	for _, mon in sorted do
		local saigo = result[#result]
		if saigo and saigo.z == mon.z then
			table.insert(saigo.mon, mon)
		else
			table.insert(result, { z = mon.z, mon = { mon } })
		end
	end
	return result
end

-- 口の左右（西・東）の壁。壁が受け持つ範囲の端（hashiOf。ふつうは区画の端）から口の端まで。口が端に届いて幅が残らない
-- 側は返さない。narabi は同じ配置の門の並び（省くと、同じ線のほかの門を見ない）
function Mon.kabeOf(mon: Ichi, kukakuSizeX: number, narabi: { Ichi }?): { Shikaku }
	local atsusa = Config.Mon.Atsusa
	local nishiHashi, higashiHashi = Mon.hashiOf(mon, kukakuSizeX, narabi)
	local nishi, higashi = mon.x - mon.haba / 2, mon.x + mon.haba / 2
	local result = {}
	if nishi > nishiHashi then
		table.insert(result, { x = (nishiHashi + nishi) / 2, z = mon.z, sizeX = nishi - nishiHashi, sizeZ = atsusa })
	end
	if higashi < higashiHashi then
		table.insert(
			result,
			{ x = (higashi + higashiHashi) / 2, z = mon.z, sizeX = higashiHashi - higashi, sizeZ = atsusa }
		)
	end
	return result
end

-- 口を塞ぐ扉
function Mon.tobiraOf(mon: Ichi): Shikaku
	return { x = mon.x, z = mon.z, sizeX = mon.haba, sizeZ = Config.Mon.Atsusa }
end

-- 門の見た目の種類（#371）。Monpi は両開きの門扉（Mon.monpiOf）、Ita は今までの板 1 枚（閉じて赤、開いて緑の透かし）
Mon.MITAME = { Monpi = true, Ita = true }

-- 門扉の部品をまとめる Model の名前（MonService が Workspace.Mon の下に置く。クライアントの MonEgakuController も同じ名前で探す）
function Mon.monpiNameOf(id: string): string
	return `{id}Monpi`
end

-- 門 mon の見た目の種類。配置の欄 mitame を省いた門は、Config.luau の Mon 節の Monpi の Kitei
function Mon.mitameOf(mon: Ichi): string
	return mon.mitame or Config.Mon.Monpi.Kitei
end

-- 門 mon を門扉で組むか
function Mon.monpiKa(mon: Ichi): boolean
	return Mon.mitameOf(mon) == "Monpi"
end

-- 門扉の部品 1 つ。閉じた姿の四角い箱で、x・z は区画の中心からの位置、y は地面からの中心の高さ。ha は付く扉（1 は西の扉、
-- 2 は東の扉。0 はどちらにも付かない閂）。shurui は Ita（扉板。閉じている間は隠し、当たりの扉が板に見える）・Tetsu（鉄の帯）・
-- Obi（赤い帯）・Byo（乳鋲。扉を貫く円柱で、軸は Z。sizeZ が長さ）・Awase（合わせ目）・Kannuki（閂）
export type MonpiBuhin = {
	shurui: string,
	ha: number,
	x: number,
	y: number,
	z: number,
	sizeX: number,
	sizeY: number,
	sizeZ: number,
}
-- 扉 1 枚の蝶番。jikuX・jikuZ は区画の中心からの位置、kakudo は開いた時に Y 軸まわりに回す角度（度。Roblox の
-- CFrame.Angles(0, θ, 0) と同じ向き）
export type MonpiHa = { jikuX: number, jikuZ: number, kakudo: number }
export type Monpi = { ha: { MonpiHa }, buhin: { MonpiBuhin } }

-- 門 mon の門扉（#371）。muki は mukiOf の値。扉の幅は口の半分で、閉じた扉板は当たりの扉（tobiraOf）と同じ箱。
-- 開くと B の側へ回り、口の端の内側に沿う（蝶番は下の ha）
function Mon.monpiOf(mon: Ichi, muki: number): Monpi
	local settei = Config.Mon
	local monpi = settei.Monpi
	local han = mon.haba / 2
	local atsusa = settei.Atsusa
	local deru = math.max(monpi.ByoDeppari, monpi.Deppari)
	local jikuZ = mon.z + muki * (atsusa / 2 + deru)
	-- 扉の局所（u は蝶番から口の真ん中へ、v は蝶番から B の側へ）の箱を、区画の中心からの箱にする
	local buhin: { MonpiBuhin } = {}
	local function oku(
		shurui: string,
		ha: number,
		u0: number,
		u1: number,
		v0: number,
		v1: number,
		y: number,
		sizeY: number
	)
		local muke = if ha == 2 then -1 else 1
		local hashi = if ha == 2 then mon.x + han else mon.x - han
		table.insert(buhin, {
			shurui = shurui,
			ha = ha,
			x = hashi + muke * (u0 + u1) / 2,
			y = y,
			z = jikuZ - muki * (v0 + v1) / 2,
			sizeX = u1 - u0,
			sizeY = sizeY,
			sizeZ = v1 - v0,
		})
	end
	local takasa = settei.Takasa + settei.Shizumi
	local omote, ura = deru, deru + atsusa
	local zai = if mon.zai then monpi.Zai[mon.zai] else nil
	local byoKazu = if zai then zai.ByoKazu else monpi.ByoKazu
	for ha = 1, 2 do
		oku("Ita", ha, 0, han, omote, ura, settei.Takasa - takasa / 2, takasa)
		if zai and mon.zai then
			local pitch = han / zai.Kazu
			local haba = if mon.zai == "Maruta" then atsusa + 2 * zai.Deppari else pitch - zai.Suki
			for i = 1, zai.Kazu do
				local u = (i - 0.5) * pitch
				oku(
					mon.zai,
					ha,
					u - haba / 2,
					u + haba / 2,
					omote - zai.Deppari,
					ura + zai.Deppari,
					settei.Takasa - takasa / 2,
					takasa
				)
			end
		end
		for _, y in monpi.TetsuTakasa do
			oku("Tetsu", ha, 0, han, omote - monpi.Deppari, ura + monpi.Deppari, y, monpi.TetsuHaba)
		end
		oku("Obi", ha, 0, han, omote - monpi.Deppari, ura + monpi.Deppari, monpi.ObiTakasa, monpi.ObiHaba)
		for _, y in monpi.TetsuTakasa do
			for bango = 1, byoKazu do
				local u = han * (bango - 0.5) / byoKazu
				oku(
					"Byo",
					ha,
					u - monpi.ByoOkisa / 2,
					u + monpi.ByoOkisa / 2,
					omote - monpi.ByoDeppari,
					ura + monpi.ByoDeppari,
					y,
					monpi.ByoOkisa
				)
			end
		end
	end
	oku(
		"Awase",
		1,
		han - monpi.AwaseHaba,
		han,
		omote - monpi.Deppari,
		ura + monpi.Deppari,
		settei.Takasa / 2,
		settei.Takasa
	)
	-- 閂は B の側の面に、口の真ん中を挟んで渡す（扉に付かない。開いたら外れて消える）
	local nagasa = mon.haba * monpi.KannukiNagasa
	table.insert(buhin, {
		shurui = "Kannuki",
		ha = 0,
		x = mon.x,
		y = monpi.KannukiTakasa,
		z = jikuZ - muki * (ura + monpi.KannukiAtsusa / 2),
		sizeX = nagasa,
		sizeY = monpi.KannukiHaba,
		sizeZ = monpi.KannukiAtsusa,
	})
	-- 蝶番は口の端の B の側の面（いちばん出た乳鋲の面）。開くと扉は口の端の内側に沿って B の側へ伸びる（城の櫓門は口の
	-- 外が袖の石垣で、外へ回すと石垣に埋まって見えない。#371 の Studio の画）。通り道は両側で扉の厚みの分だけ狭まる
	local bJikuZ = jikuZ - muki * ura
	return {
		ha = {
			{ jikuX = mon.x - han, jikuZ = bJikuZ, kakudo = monpi.AkuKakudo * muki },
			{ jikuX = mon.x + han, jikuZ = bJikuZ, kakudo = -monpi.AkuKakudo * muki },
		},
		buhin = buhin,
	}
end

-- 位置 (x, z) を、蝶番 ha のまわりに、開いた角度の wariai（0 は閉じた姿、1 は開いた姿）だけ回した位置
function Mon.mawasu(ha: MonpiHa, x: number, z: number, wariai: number): (number, number)
	local kakudo = math.rad(ha.kakudo * wariai)
	local c, s = math.cos(kakudo), math.sin(kakudo)
	local dx, dz = x - ha.jikuX, z - ha.jikuZ
	return ha.jikuX + dx * c + dz * s, ha.jikuZ - dx * s + dz * c
end

-- 部品 buhin を、付く扉の蝶番のまわりに wariai だけ回した時の、水平の囲み（西の端・東の端・北の端・南の端）。扉に付かない
-- 部品は閉じた姿のまま
function Mon.monpiKakomiOf(monpi: Monpi, buhin: MonpiBuhin, wariai: number): (number, number, number, number)
	local ha = monpi.ha[buhin.ha]
	local nishi, higashi, kita, minami = math.huge, -math.huge, math.huge, -math.huge
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			local x, z = buhin.x + sx * buhin.sizeX / 2, buhin.z + sz * buhin.sizeZ / 2
			if ha then
				x, z = Mon.mawasu(ha, x, z, wariai)
			end
			nishi, higashi = math.min(nishi, x), math.max(higashi, x)
			kita, minami = math.min(kita, z), math.max(minami, z)
		end
	end
	return nishi, higashi, kita, minami
end

-- 位置 z の人が門のどちらの側にいるか（muki は mukiOf の値）
function Mon.gawaOf(mon: Ichi, muki: number, z: number): Gawa
	local settei = Config.Mon
	return if (z - mon.z) * muki > -(settei.Atsusa / 2 + settei.GawaYoyu) then "A" else "B"
end

-- 門の外（A の側）に残った人を移す先。bango は出撃の順番（1 から）
function Mon.utsusuSakiOf(mon: Ichi, muki: number, bango: number): (number, number)
	local settei = Config.Mon
	local dan = math.floor(math.max(bango, 1) / 2)
	local zure = dan * settei.UtsusuKankaku * (if bango % 2 == 0 then 1 else -1)
	local haba = math.max(mon.haba / 2 - settei.UtsusuFuchi, 0)
	return mon.x + math.clamp(zure, -haba, haba), mon.z - muki * settei.UtsusuKyori
end

return Mon
