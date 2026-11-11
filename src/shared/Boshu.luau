--!strict
-- ロビーの募集（#185 の分割案 1・2、#188）。旗と、募集エリア（四角）の計算。
-- 旗（既定は本番が Config.Boshu.Yukou、Studio が YukouStudio）が有効なロビーのサーバーでは、入室しても自動でパーティーに入らず、組（PartyDaicho）に入った人だけが
-- その組で出撃前の選択をする。戦闘のサーバー（#187）は旗が有効でも今までの1サーバー1パーティーのまま。
-- 募集エリアに入った人は、そのエリアの組（PartyDaicho）に入る。エリアの外へ出たら組を抜ける。
-- 境界の上で入ったり出たりをくり返さないよう、出るときは余白（Config.Boshu.DeruYohaku）の外まで出てから。
-- エリアはプレースの目印（Workspace.Lobby.Boshu の部品）から読む。目印が無い間は、ロビーの出現位置の前に仮のエリアを並べる。
-- Roblox の API は使わない。組へつなぐのは src/server/Services/BoshuService

local Config = require("./Config")

export type Area = {
	id: string,
	-- 中心（ワールドの x と z）と、辺の半分の長さ
	x: number,
	z: number,
	hx: number,
	hz: number,
}

local Boshu = {}

-- 募集の旗の既定。本番のサーバーと Studio のテストで別に持つ（Config.Boshu の Yukou と YukouStudio）
function Boshu.hata(isStudio: boolean): boolean
	return if isStudio then Config.Boshu.YukouStudio else Config.Boshu.Yukou
end

-- このサーバーで募集（複数の組）を使うか。hata は旗、sento は戦闘のサーバーか
function Boshu.yukou(hata: boolean, sento: boolean): boolean
	return hata and not sento
end

-- エリアの中か。yohaku は外側へ広げる幅
function Boshu.naka(area: Area, x: number, z: number, yohaku: number): boolean
	return math.abs(x - area.x) <= area.hx + yohaku and math.abs(z - area.z) <= area.hz + yohaku
end

function Boshu.get(areas: { Area }, id: string): Area?
	for _, area in areas do
		if area.id == id then
			return area
		end
	end
	return nil
end

-- 今いるエリア（ima。どこにもいなければ nil）と位置から、次にいるエリアを決める。
-- 今のエリアは余白の外へ出るまで続ける。出た後は、入っているエリアのうち並びの最初のもの
function Boshu.tsugi(areas: { Area }, ima: string?, x: number, z: number): string?
	local current = if ima then Boshu.get(areas, ima) else nil
	if current and Boshu.naka(current, x, z, Config.Boshu.DeruYohaku) then
		return current.id
	end
	for _, area in areas do
		if Boshu.naka(area, x, z, 0) then
			return area.id
		end
	end
	return nil
end

-- 目印が無い間の仮のエリア。中心 (x, z) から、向き (dx, dz)（長さ 1）の先 Kyori に、横一列に Kazu 個並べる
function Boshu.kariAreas(x: number, z: number, dx: number, dz: number): { Area }
	local kari = Config.Boshu.Kari
	local areas: { Area } = {}
	-- 横の向き（向きを右へ 90 度）
	local yx, yz = -dz, dx
	for index = 1, kari.Kazu do
		local yoko = (index - (kari.Kazu + 1) / 2) * kari.Aida
		table.insert(areas, {
			id = `Kari{index}`,
			x = x + dx * kari.Kyori + yx * yoko,
			z = z + dz * kari.Kyori + yz * yoko,
			hx = kari.Hen / 2,
			hz = kari.Hen / 2,
		})
	end
	return areas
end

-- エリアの札の文。組が無ければ空き、あれば「人数/上限」
function Boshu.fuda(ninzu: number, jogen: number): string
	return `{ninzu}/{jogen}`
end

return Boshu
