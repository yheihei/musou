--!strict
-- ロビーの高札を出陣の庭の奥に 3 枚並べる道具（lobby_kosatsu_oku.luau）の検査（#422）。光の柱の見え方の式、置く場所の決まり
-- （字と絵が柱に掛からない・となりと当たらない）、絵 4 枚の 2 枚目を 2 枚に分けること、絵の ID に触れないこと、控えと戻し、
-- ほかの道具（lobby_teien・lobby_kosatsu2・lobby_deru_muki）・画面の側（KosatsuE）と同じ値であることを確かめる。
-- Studio での見え方（出た直後の画で読めるか）の確かめの代わりにはしない
local KosatsuE = require("../../src/shared/KosatsuE")
local LobbyDeruMuki = require("./lobby_deru_muki")
local LobbyKosatsu2 = require("./lobby_kosatsu2")
local LobbyKosatsuOku = require("./lobby_kosatsu_oku")
local LobbyTeien = require("./lobby_teien")
local Config = require("../../src/shared/Config")
local roblox = require("@lune/roblox")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect
local Instance, Vector3, CFrame, UDim2 = roblox.Instance, roblox.Vector3, roblox.CFrame, roblox.UDim2

local OKU, NIWA = LobbyKosatsuOku.OKU, LobbyKosatsuOku.NIWA
local HYO = LobbyKosatsuOku.FUDA_HYO

local function part(name: string, cframe: any, size: any, parent: any): any
	local created = Instance.new("Part")
	created.Name = name
	created.Size = size
	created.CFrame = cframe
	created.Anchored = true
	created.Parent = parent
	return created
end

-- 高札の Model（前の版の作り: 笠木は板 + 6、屋根は板 + 4）。板に SurfaceGui「E」と絵を左から並べる
local function fudaOku(lobby: any, name: string, x: number, z: number, e: { string }): any
	local model = Instance.new("Model")
	model.Name = name
	local w = 16 * #e
	for _, b in LobbyKosatsuOku.buhinOf(CFrame.new(x, 16, z), 16, #e, 0.6, 0) do
		local size = b.size
		if b.name == "Kasagi" then
			size = Vector3.new(w + 6, 1, 3)
		elseif b.name == "Yane" then
			size = Vector3.new(w + 4, 0.6, 2)
		end
		part(b.name, b.cframe, size, model)
	end
	local gui = Instance.new("SurfaceGui")
	gui.Name = KosatsuE.GUI
	gui.PixelsPerStud = 64
	gui.Parent = model.Ita
	for i, label in e do
		local created = Instance.new("ImageLabel")
		created.Name = label
		created.Image = `rbxassetid://{#name}{i}`
		created.Size = UDim2.fromScale(1 / #e, 1)
		created.Position = UDim2.fromScale((i - 1) / #e, 0)
		created.Parent = gui
	end
	model:SetAttribute(LobbyKosatsuOku.HAN, "2026-12-08.1")
	model.Parent = lobby
	return model
end

-- 分ける前のプレースと同じ形（2026-12-08 05:30 に置いた後。#422 の DEV の値）。出る位置は原点で北向き、高札は z -42 に 2 枚
-- （操作の板の中心 x -18.54、絵 4 枚の 2 枚目は 37.08）。前の回の控え（LobbyNiwaHokan）がある
local function makePlace(): any
	local workspace = Instance.new("Folder")
	local serverStorage = Instance.new("Folder")
	local lobby = Instance.new("Folder")
	lobby.Name = "Lobby"
	lobby.Parent = workspace
	local spawn = part("SpawnLocation", CFrame.new(0, 1.5, 0), Vector3.new(12, 1, 12), lobby)
	local kosatsu = fudaOku(lobby, "Kosatsu", -18.54, -42, { "Hidari", "Migi" })
	local kosatsu2 = fudaOku(lobby, "Kosatsu2", 37.08, -42, { "E1", "E2", "E3", "E4" })
	local mae = Instance.new("Folder")
	mae.Name = "LobbyNiwaHokan"
	local kai = Instance.new("Folder")
	kai.Name = "20261208-053007"
	kai.Parent = mae
	mae.Parent = serverStorage
	return {
		workspace = workspace,
		serverStorage = serverStorage,
		lobby = lobby,
		spawn = spawn,
		kosatsu = kosatsu,
		kosatsu2 = kosatsu2,
		clock = 0,
	}
end

local function makeEnv(place: any, overrides: { [string]: any }?): any
	local env: { [string]: any } = {
		placeId = LobbyKosatsuOku.PLACE_ID,
		isRunning = false,
		workspace = place.workspace,
		serverStorage = place.serverStorage,
		now = function(): string
			place.clock += 1
			return `kai{place.clock}`
		end,
	}
	for key, value in overrides or {} do
		env[key] = value
	end
	return env
end

local function aru(text: string, kotoba: string): boolean
	return string.find(text, kotoba, 1, true) ~= nil
end

-- Model の写し（部品の名前・場所・大きさ、絵の入れ物の px、絵の ID と並び）
local function utsushi(model: any): { any }
	local out = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			local p, s = d.CFrame.Position, d.Size
			table.insert(out, { d.Name, p.X, p.Y, p.Z, s.X, s.Y, s.Z })
		elseif d:IsA("SurfaceGui") then
			table.insert(out, { d.Name, d.PixelsPerStud })
		elseif d:IsA("ImageLabel") then
			table.insert(out, { d.Name, d.Image, d.Position.X.Scale, d.Size.X.Scale })
		end
	end
	table.sort(out, function(a, b)
		return a[1] < b[1]
	end)
	return out
end

local function expectSize(size: any, x: number, y: number, z: number)
	expect((size - Vector3.new(x, y, z)).Magnitude < 1e-4).toBe(true)
end

test(
	"庭の列・カメラ・高札の名前は lobby_teien と同じ。絵の名前は画面の側の表（KosatsuE）と同じで、目印の Attribute も同じ",
	function()
		local area = LobbyTeien.BOSHU_AREA
		expect(#area).toBe(3)
		for i, a in area do
			expect(a.z).toBe(NIWA.z)
			expect(a.x).toBe((i - 2) * NIWA.aida)
		end
		expect(LobbyTeien.BOSHU_HEN).toBe(LobbyKosatsuOku.BOSHU_HEN)
		expect(LobbyTeien.CAMERA.ushiro).toBe(LobbyKosatsuOku.CAMERA.ushiro)
		expect(LobbyTeien.CAMERA.takasa).toBe(LobbyKosatsuOku.CAMERA.takasa)
		expect(LobbyTeien.TEMAE).toBe(LobbyKosatsuOku.TEMAE)
		expect(LobbyKosatsuOku.PLACE_ID).toBe(LobbyTeien.PLACE_ID)
		expect(#LobbyTeien.KOSATSU).toBe(#HYO)
		-- 絵は高札をまたいで 1 つの名前で、どれも英語の絵の行がある（表の絵は全部どこかの高札に載る）
		local mita: { [string]: boolean } = {}
		local kazu = 0
		for i, f in HYO do
			expect(LobbyTeien.KOSATSU[i]).toBe(f.name)
			-- どの高札も絵 2 枚（PM判断 2026-12-08 09:10）
			expect(#f.e).toBe(2)
			for _, mai in f.e do
				expect(mita[mai] == nil).toBe(true)
				mita[mai] = true
				expect(KosatsuE.HYO[mai] ~= nil).toBe(true)
				kazu += 1
			end
		end
		for mai in KosatsuE.HYO do
			expect(mita[mai]).toBe(true)
		end
		expect(kazu).toBe(6)
		-- 2 枚目の 4 枚の絵は、前半 2 枚と後半 2 枚（後半の高札は 2 枚目の写しから作る）
		expect(HYO[2].e).toEqual({ "E1", "E2" })
		expect(HYO[3].e).toEqual({ "E3", "E4" })
		expect(HYO[3].moto).toBe(HYO[2].name)
		expect(LobbyKosatsu2.WAKETA).toBe(HYO[3].name)
		expect(KosatsuE.SHIRUSHI).toBe(LobbyKosatsuOku.HAN)
		expect(LobbyKosatsuOku.HASHIRA).toBe(LobbyKosatsu2.HASHIRA)
		expect(LobbyKosatsuOku.HASHIRA_UE).toBe(LobbyKosatsu2.HASHIRA_UE)
		expect(LobbyKosatsuOku.E_PX).toBe(LobbyKosatsu2.E_PX)
		-- 柱と札の値は Config と BoshuService のまま
		expect(LobbyKosatsuOku.HASHIRA_FUTOSA).toBe(Config.Boshu.Hikari.Futosa)
		expect(LobbyKosatsuOku.CHIKA).toBe(Config.Boshu.Hikari.ChikaKyori)
		-- 柱の太さは、この距離ではカメラからの距離で太らない（Mokuhyo.hikariFutosaOf。100 スタッドより手前は元の太さ）
		expect(60 * Config.Mokuhyo.Hikari.EnkeiFutosa < Config.Boshu.Hikari.Futosa).toBe(true)
	end
)

test(
	"絵の中身の端（naka・waku）は、絵を作る道具の配置の値より外へ出ない（字は柱から naka で測る）",
	function()
		local k1 = testkit.readFile("assets/kosatsu/kosatsu.py") :: string
		local k2 = testkit.readFile("assets/kosatsu/kosatsu2.py") :: string
		-- 操作の高札: 字は左右の端から SOTO、行の帯はそこから OBI_HAMIDASHI 外へ
		expect(aru(k1, "\nSOTO = 92 ")).toBe(true)
		expect(aru(k1, "\nOBI_HAMIDASHI = 10 ")).toBe(true)
		for _, v in { HYO[1].naka[1], HYO[1].naka[2], HYO[1].waku[1], HYO[1].waku[2] } do
			expect(v <= 92 - 10).toBe(true)
		end
		-- 2 枚目: 札の列は 100〜996・1052〜2020・2076〜3044。継ぎ目（1024 の倍数）の左右 24 には何も置かない
		expect(aru(k2, "\nFUDA_X = [(100, 996), (1052, 2020), (2076, 3044)]")).toBe(true)
		expect(aru(k2, "\nTSUGIME_AKI = 24 ")).toBe(true)
		expect(HYO[2].waku[1] <= 100).toBe(true)
		expect(HYO[2].waku[2] <= 2048 - 2020).toBe(true)
		expect(HYO[3].waku[1] <= 2076 - 2048).toBe(true)
		for _, f in HYO do
			for i = 1, 2 do
				expect(f.waku[i] >= 24).toBe(true)
				-- 字と絵は、札の枠より内
				expect(f.naka[i] >= f.waku[i]).toBe(true)
			end
		end
	end
)

test(
	"光の柱はカメラへ向く帯。板の面では、正面の柱より斜めの柱が広く、内より外が広い（画の px と合う）",
	function()
		local cam = LobbyKosatsuOku.CAMERA
		local d = cam.ushiro - OKU.z
		local deta = LobbyKosatsuOku.hashiraOf(OKU, NIWA, 0, cam.ushiro)
		expect(#deta).toBe(3)
		-- 軸の線: カメラ (0, 12.1) と庭の柱 (±22, -20) を通る線が板の面を通る x
		expect(deta[1].x).toBeNear(-22 * d / 32.1, 1e-9)
		expect(deta[2].x).toBeNear(0, 1e-9)
		expect(deta[3].x).toBeNear(22 * d / 32.1, 1e-9)
		-- 真ん中: 軸の左右に 太さの半分 × （板の面まで ÷ 柱まで）
		expect(deta[2].x1).toBeNear(2 * d / 32.1, 1e-9)
		expect(deta[2].x0).toBeNear(-2 * d / 32.1, 1e-9)
		-- 右の柱: 軸 (22, -20) から、見る線に垂直に 2 ずつ離れた点を、カメラから板の面へ延ばした x と同じ
		local nagasa = math.sqrt(22 * 22 + 32.1 * 32.1)
		local tx, tz = 32.1 / nagasa * 2, 22 / nagasa * 2
		expect(deta[3].x0).toBeNear((22 - tx) * d / (32.1 + tz), 1e-9)
		expect(deta[3].x1).toBeNear((22 + tx) * d / (32.1 - tz), 1e-9)
		expect(deta[1].x0).toBeNear(-deta[3].x1, 1e-9)
		expect(deta[1].x1).toBeNear(-deta[3].x0, 1e-9)
		-- 軸に垂直な幅 4 の箱（前の版の式）より、内へ 0.5 以上広い
		expect((deta[3].x - 2 * d / 32.1) - deta[3].x0 > 0.5).toBe(true)
		expect(deta[3].x1 - deta[3].x > deta[3].x - deta[3].x0).toBe(true)
		-- 画（docs/shots/422/2026-12-08-fuda-ipad-en.jpg）の柱の幅は真ん中 68 px・左右 80〜85 px（1.18〜1.25 倍）
		local hi = (deta[3].x1 - deta[3].x0) / (deta[2].x1 - deta[2].x0)
		expect(hi > 1.15 and hi < 1.3).toBe(true)
		-- 体が近い庭の柱は消える（帯の幅が 0）。庭の手前に立つと自分の庭だけ
		local temae = NIWA.z + 7 + LobbyKosatsuOku.TEMAE + cam.ushiro
		for i = -1, 1 do
			local miru = LobbyKosatsuOku.hashiraOf(OKU, NIWA, i * NIWA.aida, temae)
			for n, k in miru do
				expect(k.x1 > k.x0).toBe(n ~= i + 2)
			end
		end
		-- 札の値は BoshuService のまま（8 × 3、目印の 7 上）
		expect(LobbyKosatsuOku.FUDA.ue - LobbyKosatsuOku.FUDA.shita).toBe(3)
		expect((LobbyKosatsuOku.FUDA.ue + LobbyKosatsuOku.FUDA.shita) / 2).toBeNear(7.1, 0.05)
	end
)

test(
	"出た直後のカメラから、どの柱も 3 枚の板の字と絵に掛からない。間に置く 2 枚は字を縁と縁の真ん中に、外の 1 枚は枠を柱から離す",
	function()
		local cam = LobbyKosatsuOku.CAMERA
		local deta = LobbyKosatsuOku.hashiraOf(OKU, NIWA, 0, cam.ushiro)
		local oki = LobbyKosatsuOku.okiOf(OKU, NIWA, 16)
		expect(#oki).toBe(3)
		for i, o in oki do
			expect(o.x1 - o.x0).toBeNear(32, 1e-9)
			-- 字と絵に掛かる幅は 0
			local kakaru, amari = LobbyKosatsuOku.kakaruOf(deta, o.naka0, o.naka1)
			expect(kakaru).toBe(0)
			expect(amari > 0.25).toBe(true)
			expect(o.naka0).toBeNear(o.x0 + HYO[i].naka[1] / 64, 1e-9)
			expect(o.waku1).toBeNear(o.x1 - HYO[i].waku[2] / 64, 1e-9)
		end
		-- 操作: 左の柱と真ん中の柱の間。字（行の帯まで）の左右の余りが同じ
		expect(oki[1].naka0 - deta[1].x1).toBeNear(deta[2].x0 - oki[1].naka1, 1e-9)
		expect(oki[1].naka0 - deta[1].x1 > 0.25).toBe(true)
		-- 2 枚目の前半: 真ん中の柱と右の柱の間。字の左右の余りが同じで 0.5 以上（出る位置の上で体が左右に 0.7 ずれても掛からない）
		expect(oki[2].naka0 - deta[2].x1).toBeNear(deta[3].x0 - oki[2].naka1, 1e-9)
		expect(oki[2].naka0 - deta[2].x1 > 0.5).toBe(true)
		-- 2 枚目の後半: 右の柱の外。札の枠が柱の縁から soto
		expect(oki[3].waku0 - deta[3].x1).toBeNear(OKU.soto, 1e-9)
		expect(OKU.soto >= 0.5).toBe(true)
		-- 札の枠: 操作と後半は掛からない。前半は、切った側（右）の札の縁に右の柱が掛かる（字の無い所。札の枠まで入れた幅が
		-- 柱の間より広く、今の表門の場所では避けられない。道具の頭の説明）
		expect((LobbyKosatsuOku.kakaruOf(deta, oki[1].waku0, oki[1].waku1))).toBe(0)
		expect((LobbyKosatsuOku.kakaruOf(deta, oki[3].waku0, oki[3].waku1))).toBe(0)
		local wakuHaba = oki[2].waku1 - oki[2].waku0
		expect(deta[3].x0 - deta[2].x1 < wakuHaba).toBe(true)
		local kakaru = LobbyKosatsuOku.kakaruOf(deta, oki[2].waku0, oki[2].waku1)
		expect(kakaru > 0.5 and kakaru < 0.7).toBe(true)
		-- 掛かるのは右の縁だけで、字までは届かない（札の右の枠から字まで 75 px = 1.17）
		expect(oki[2].waku0 - deta[2].x1 > 0.5).toBe(true)
		expect(kakaru < (HYO[2].naka[2] - HYO[2].waku[2]) / 64 - 0.5).toBe(true)
		-- となりの板と笠木が当たらない。屋根は笠木より短い
		for i = 2, 3 do
			expect(oki[i].x0 - oki[i - 1].x1 >= LobbyKosatsuOku.KASAGI_DERU * 2 + LobbyKosatsuOku.KASAGI_AKI).toBe(true)
		end
		expect(LobbyKosatsuOku.YANE_DERU < LobbyKosatsuOku.KASAGI_DERU).toBe(true)
		-- 板は庭の奥の縁（z -27）より 10 以上奥（近くで読む広場）。表門の二階の屋根の先に笠木が当たらない所まで
		-- （当たらないことは lobby_teien の検査 overlap が、3 枚を置いたプレースで確かめる）
		expect(OKU.z <= NIWA.z - 7 - 10).toBe(true)
		expect(OKU.z >= -42.6).toBe(true)
		-- 札「出陣」が板に掛かるのは下の端から 1.6 まで（枠と下の余白）
		expect(deta[2].fudaUe - OKU.shita < 1.6).toBe(true)
		-- 板の上の端と屋根は、画面の上の端（水平から 20 度）より下
		local ue = OKU.shita + 16 + 3.1 - cam.takasa
		expect(math.deg(math.atan2(ue, cam.ushiro - OKU.z)) < cam.ue).toBe(true)
	end
)

test(
	"柱が字に掛からないのは、体が出る位置の真ん中から左右 0.3〜0.5 まで。出る位置の幅（左右 6）までは持たない",
	function()
		local cam = LobbyKosatsuOku.CAMERA
		local yurusu = LobbyKosatsuOku.zureOf(OKU, NIWA, 16)
		expect(yurusu >= 0.3 and yurusu <= 0.5).toBe(true)
		-- 体が右へ d ずれると、板の面の柱の線は左へ 0.70 × d 動く
		local d = cam.ushiro - OKU.z
		local zureta = LobbyKosatsuOku.hashiraOf(OKU, NIWA, 1, cam.ushiro)
		expect(zureta[2].x).toBeNear(1 - d / 32.1, 1e-9)
		expect(d / 32.1 - 1 > 0.69 and d / 32.1 - 1 < 0.71).toBe(true)
		-- #422 の画では体が真ん中から 2.7〜4.4 ずれていた（道具の頭の説明）。その幅では、どこかの板の字に柱が掛かる
		local oki = LobbyKosatsuOku.okiOf(OKU, NIWA, 16)
		for _, zure in { -2.9, 2.7, 4.4 } do
			local hashira = LobbyKosatsuOku.hashiraOf(OKU, NIWA, zure, cam.ushiro)
			local kakaru = 0
			for _, o in oki do
				kakaru = math.max(kakaru, (LobbyKosatsuOku.kakaruOf(hashira, o.naka0, o.naka1)))
			end
			expect(kakaru > 1).toBe(true)
		end
		expect(yurusu < 6).toBe(true)
	end
)

test(
	"出た直後の画面（iPad・PC・スマホ横）に、操作と前半の 2 枚は全部入る。右の外の 1 枚は一部だけ。操作の板は左上の札の外",
	function()
		local oki = LobbyKosatsuOku.okiOf(OKU, NIWA, 16)
		local naka = OKU.shita + 8
		-- 入る幅の割合（右の外の板）: iPad・PC・スマホ横
		local hani = { { 0.25, 0.35 }, { 0.6, 0.75 }, { 0.8, 0.9 } }
		for n, g in LobbyKosatsuOku.GAMEN do
			local yoko, tate = g[2], g[3]
			for i = 1, 2 do
				expect((LobbyKosatsuOku.gamenOf(OKU, oki[i].x0, naka, yoko, tate)) > 0).toBe(true)
				expect((LobbyKosatsuOku.gamenOf(OKU, oki[i].x1, naka, yoko, tate)) < yoko).toBe(true)
			end
			local a = LobbyKosatsuOku.gamenOf(OKU, oki[3].x0, naka, yoko, tate)
			local b = LobbyKosatsuOku.gamenOf(OKU, oki[3].x1, naka, yoko, tate)
			expect(a < yoko and b > yoko).toBe(true)
			local wariai = (yoko - a) / (b - a)
			expect(wariai > hani[n][1] and wariai < hani[n][2]).toBe(true)
			-- 左上の非公式の札（NoticeController。左上から 16、英語で 150 × 26。#422 の DEV 07:43）は、操作の板の左上より左
			local kx, ky = LobbyKosatsuOku.gamenOf(OKU, oki[1].x0, OKU.shita + 16, yoko, tate)
			expect(kx > 16 + 150).toBe(true)
			expect(ky > 0 and ky < tate / 4).toBe(true)
		end
		-- 画面の真ん中の高さ（カメラが見下ろす 15 度の線の上）は、縦の真ん中に写る
		local d = LobbyKosatsuOku.CAMERA.ushiro - OKU.z
		local y0 = LobbyKosatsuOku.CAMERA.takasa - d * math.tan(math.rad(15))
		local sx, sy = LobbyKosatsuOku.gamenOf(OKU, 0, y0, 1000, 500)
		expect(sx).toBeNear(500, 1e-6)
		expect(sy).toBeNear(250, 1e-6)
		-- 前の並び（板の面 z -42 の幅 64 の板。x 5〜69）は、PC の画（docs/shots/422/2026-12-08-fuda-pc-ja.jpg）で 4 枚目の途中で
		-- 切れていた（4 枚目は x 53〜69）
		local mae = { z = -42, shita = 7, takasa = 0, soto = 0.5 }
		local hidari = LobbyKosatsuOku.gamenOf(mae, 53.08, naka, 1365, 768)
		local migi = LobbyKosatsuOku.gamenOf(mae, 69.08, naka, 1365, 768)
		expect(hidari < 1365 and migi > 1365).toBe(true)
	end
)

test(
	"部品の表: 板・柱・貫は lobby_kosatsu2 の haichi と同じ式。笠木と屋根は、となりと当たらない長さ。柱は地面の下まで",
	function()
		local ita = CFrame.new(3, 10.5, -16)
		local byName: { [string]: any } = {}
		for _, b in LobbyKosatsuOku.buhinOf(ita, 16, 2, 0.6, 0) do
			byName[b.name] = b
		end
		expectSize(byName.Ita.size, 32, 16, 0.6)
		expect(byName.HashiraHidari.size.Y).toBeNear(20, 1e-4)
		expect(byName.HashiraHidari.cframe.Position.X).toBeNear(-13.7, 1e-4)
		expect(byName.HashiraHidari.cframe.Position.Y).toBeNear(10, 1e-4)
		expect(byName.HashiraMigi.cframe.Position.X).toBeNear(19.7, 1e-4)
		expectSize(byName.Kasagi.size, 32 + LobbyKosatsuOku.KASAGI_DERU * 2, 1, 3)
		expect(byName.Kasagi.cframe.Position.Y).toBeNear(20.5, 1e-4)
		expectSize(byName.Yane.size, 32 + LobbyKosatsuOku.YANE_DERU * 2, 0.6, 2)
		expect(byName.Yane.cframe.Position.Y).toBeNear(21.3, 1e-4)
		expect(byName.Nuki.size.X).toBe(32)
		-- 絵 4 枚の板で比べる（同じ板・同じ柱の長さを渡した haichi と、名前・場所が同じ。大きさは笠木と屋根のほか同じ）
		local ita2 = CFrame.new(36.39, 16, -41)
		local haichi = LobbyKosatsu2.haichi(
			ita2 * CFrame.new(-32 - 1.4 - 4 - 1.4 - 16, 0, 0),
			Vector3.new(32, 16, 0.6),
			{ sukima = 4, muki = 0, takasa = 0, shita = 8 }
		)
		local list = LobbyKosatsuOku.buhinOf(ita2, 16, 4, 0.6, 16 - 8 - 8)
		expect(#list).toBe(#haichi.buhin)
		for i, b in list do
			expect(b.name).toBe(haichi.buhin[i].name)
			expect((b.cframe.Position - haichi.buhin[i].cframe.Position).Magnitude < 1e-3).toBe(true)
			if b.name ~= "Kasagi" and b.name ~= "Yane" then
				expect((b.size - haichi.buhin[i].size).Magnitude < 1e-4).toBe(true)
			end
		end
	end
)

test(
	"MODE check は何も変えず、3 枚の板の中心と幅・柱からの余り・画面に入る幅を ASCII で返す",
	function()
		local place = makePlace()
		local mae = { utsushi(place.kosatsu), utsushi(place.kosatsu2) }
		local out = LobbyKosatsuOku.run(makeEnv(place), "check", false, OKU, NIWA)
		expect(aru(out, "[LobbyKosatsuOku] version 2026-12-08.2 MODE check")).toBe(true)
		expect(aru(out, "boards now: not split (Kosatsu2 has 4 pictures)")).toBe(true)
		expect(aru(out, "spawn (0.0, 1.5, 0.0) ground y 1.00")).toBe(true)
		expect(aru(out, "board plane z -42.50")).toBe(true)
		expect(aru(out, "-37.42 (-41.70..-33.44) / 0.00 (-3.40..3.40) / 37.42 (33.44..41.70)")).toBe(true)
		expect(
			aru(
				out,
				"Kosatsu.Ita: now (-18.54, 16.00, -42.00) 32.0 x 16.0 -> center (-18.43, 16.00, -42.50) 32.0 x 16.0, x -34.43..-2.43 from spawn, pictures Hidari,Migi"
			)
		).toBe(true)
		expect(
			aru(
				out,
				"Kosatsu2.Ita: now (37.08, 16.00, -42.00) 64.0 x 16.0 -> center (18.43, 16.00, -42.50) 32.0 x 16.0, x 2.43..34.43 from spawn, pictures E1,E2"
			)
		).toBe(true)
		expect(
			aru(
				out,
				"Kosatsu3.Ita: now none (split from Kosatsu2) -> center (57.79, 16.00, -42.50) 32.0 x 16.0, x 41.79..73.79 from spawn, pictures E3,E4"
			)
		).toBe(true)
		expect(aru(out, "text is 0.26 clear of the pillars. card frames: 0.26 clear")).toBe(true)
		expect(
			aru(
				out,
				"text is 0.56 clear of the pillars. card frames: a pillar covers 0.61 of the card edge (no text there)"
			)
		).toBe(true)
		expect(aru(out, "text is 0.58 clear of the pillars. card frames: 0.50 clear")).toBe(true)
		expect(
			aru(
				out,
				"sideways: no pillar covers text while the body stands within 0.35 of the spawn center line (the pillar lines move 0.70 per stud; the SpawnLocation is 12 wide)"
			)
		).toBe(true)
		expect(aru(out, "gap Kosatsu - Kosatsu2: 4.86")).toBe(true)
		expect(aru(out, "gap Kosatsu2 - Kosatsu3: 7.35")).toBe(true)
		expect(aru(out, "from front of area 2 (own pillar hidden): pillars cover text of Kosatsu3")).toBe(true)
		expect(aru(out, "screen ipad 1179x819: width inside Kosatsu 100%, Kosatsu2 100%, Kosatsu3 30%")).toBe(true)
		expect(aru(out, "screen pc 1365x768: width inside Kosatsu 100%, Kosatsu2 100%, Kosatsu3 68%")).toBe(true)
		expect(aru(out, "screen iphone_14 749x388: width inside Kosatsu 100%, Kosatsu2 100%, Kosatsu3 85%")).toBe(true)
		expect(aru(out, "size on screen from the spawn camera: 0.991 x the size now")).toBe(true)
		expect(aru(out, "check: nothing changed")).toBe(true)
		expect(string.find(out, "[\128-\255]")).toBe(nil)
		expect({ utsushi(place.kosatsu), utsushi(place.kosatsu2) }).toEqual(mae)
		expect(place.lobby:FindFirstChild("Kosatsu3")).toBe(nil)
		expect(place.serverStorage:FindFirstChild(LobbyKosatsuOku.HOKAN)).toBe(nil)
		expect(place.kosatsu:GetAttribute(LobbyKosatsuOku.HAN)).toBe("2026-12-08.1")
	end
)

test(
	"MODE place は、分ける前の高札 2 枚の写しを LobbyKosatsuHokan へ控えてから、2 枚目を絵 2 枚ずつに分けて 3 枚を置く。絵の ID は変えない",
	function()
		local place = makePlace()
		local mae = { utsushi(place.kosatsu), utsushi(place.kosatsu2) }
		local e, e2 = place.kosatsu.Ita.E, place.kosatsu2.Ita.E
		local out = LobbyKosatsuOku.run(makeEnv(place), "place", false, OKU, NIWA)
		expect(aru(out, "copied 2 boards to ServerStorage.LobbyKosatsuHokan.kai1")).toBe(true)
		expect(aru(out, "split Kosatsu3 (E3,E4) from Kosatsu2")).toBe(true)
		expect(aru(out, "placed Kosatsu\nplaced Kosatsu2\nplaced Kosatsu3")).toBe(true)
		expect(string.find(out, "[\128-\255]")).toBe(nil)
		-- 控え: 分ける前の 2 枚の写し（場所・大きさ・絵 4 枚のまま）。前の回の控え（LobbyNiwaHokan）には触れない
		local kai = place.serverStorage.LobbyKosatsuHokan.kai1
		expect(kai:GetAttribute("Nani")).toBe("place")
		expect(#kai:GetChildren()).toBe(2)
		expect({ utsushi(kai.Kosatsu), utsushi(kai.Kosatsu2) }).toEqual(mae)
		expect(#place.serverStorage.LobbyNiwaHokan:GetChildren()).toBe(1)
		expect(#place.serverStorage.LobbyNiwaHokan["20261208-053007"]:GetChildren()).toBe(0)
		-- 操作と前半は同じ Model・同じ絵の入れ物のまま。後半は新しい Model
		expect(place.lobby.Kosatsu).toBe(place.kosatsu)
		expect(place.lobby.Kosatsu2).toBe(place.kosatsu2)
		expect(place.kosatsu.Ita.E).toBe(e)
		expect(place.kosatsu2.Ita.E).toBe(e2)
		local kosatsu3 = place.lobby.Kosatsu3
		local oki = LobbyKosatsuOku.okiOf(OKU, NIWA, 16)
		for i, model in { place.kosatsu, place.kosatsu2, kosatsu3 } do
			local p = model.Ita.CFrame.Position
			expect(p.X).toBeNear((oki[i].x0 + oki[i].x1) / 2, 1e-3)
			expect(p.Y).toBeNear(1 + OKU.shita + 8, 1e-4)
			expect(p.Z).toBeNear(OKU.z, 1e-4)
			expectSize(model.Ita.Size, 32, 16, 0.6)
			expect(model.Kasagi.Size.X).toBeNear(32 + LobbyKosatsuOku.KASAGI_DERU * 2, 1e-4)
			expect(model.Yane.Size.X).toBeNear(32 + LobbyKosatsuOku.YANE_DERU * 2, 1e-4)
			-- 柱は地面（y 1）の 1 下から、板の上 1.5 まで
			for _, name in { "HashiraHidari", "HashiraMigi" } do
				local h = model[name]
				expect(h.CFrame.Position.Y - h.Size.Y / 2).toBeNear(0, 1e-4)
				expect(h.CFrame.Position.Y + h.Size.Y / 2).toBeNear(p.Y + 8 + 1.5, 1e-4)
			end
			-- 部品は 6 つ、絵は表の 2 枚だけ。板の半分ずつに左から並ぶ。絵の入れ物の px は変わらない
			local buhin = 0
			for _, child in model:GetChildren() do
				buhin += if child:IsA("BasePart") then 1 else 0
			end
			expect(buhin).toBe(6)
			local gui = model[KosatsuE.ITA][KosatsuE.GUI]
			expect(gui.PixelsPerStud).toBe(64)
			expect(#gui:GetChildren()).toBe(2)
			for n, mai in HYO[i].e do
				local label = gui[mai]
				expect(label.ClassName).toBe("ImageLabel")
				expect(label.Size.X.Scale).toBeNear(0.5, 1e-6)
				expect(label.Size.Y.Scale).toBeNear(1, 1e-6)
				expect(label.Position.X.Scale).toBeNear((n - 1) / 2, 1e-6)
			end
			-- 画面の側（KosatsuController）が読む目印
			expect(model:GetAttribute(KosatsuE.SHIRUSHI)).toBe(LobbyKosatsuOku.VERSION)
			expect(model.Parent).toBe(place.lobby)
		end
		-- 絵の ID は、分ける前にプレースに入っていた物のまま（操作 71・72、2 枚目 81〜84）
		expect(place.kosatsu.Ita.E.Hidari.Image).toBe("rbxassetid://71")
		expect(place.kosatsu.Ita.E.Migi.Image).toBe("rbxassetid://72")
		expect(place.kosatsu2.Ita.E.E1.Image).toBe("rbxassetid://81")
		expect(place.kosatsu2.Ita.E.E2.Image).toBe("rbxassetid://82")
		expect(kosatsu3.Ita.E.E3.Image).toBe("rbxassetid://83")
		expect(kosatsu3.Ita.E.E4.Image).toBe("rbxassetid://84")
		-- 2 枚目を立てた時の Attribute は後半の写しにも残る
		expect(kosatsu3.Name).toBe("Kosatsu3")
	end
)

test(
	"分けた後に流し直すと、値の場所へ動くだけ（控えは増えず、分け直さない）。板の高さを変えると幅と絵の px も合う",
	function()
		local place = makePlace()
		LobbyKosatsuOku.run(makeEnv(place), "place", false, OKU, NIWA)
		local kosatsu3 = place.lobby.Kosatsu3
		local ichi = kosatsu3.Ita.CFrame.Position
		local out = LobbyKosatsuOku.run(makeEnv(place), "place", false, OKU, NIWA)
		expect(aru(out, "boards now: split into 3 (OkuHan 2026-12-08.2). place moves them without a new copy")).toBe(
			true
		)
		expect(aru(out, "copied")).toBe(false)
		expect(aru(out, "split Kosatsu3")).toBe(false)
		expect(aru(out, "size on screen from the spawn camera: 1.000 x the size now")).toBe(true)
		expect(place.lobby.Kosatsu3).toBe(kosatsu3)
		expect((kosatsu3.Ita.CFrame.Position - ichi).Magnitude < 1e-4).toBe(true)
		expect(#place.serverStorage.LobbyKosatsuHokan:GetChildren()).toBe(1)
		-- 値を直す: 外の板を柱からもう少し離し、板を高くする
		local oku = { z = -42.5, shita = 6, takasa = 15, soto = 1.5 }
		local out2 = LobbyKosatsuOku.run(makeEnv(place), "place", false, oku, NIWA)
		expect(aru(out2, "placed Kosatsu3")).toBe(true)
		expect(#place.serverStorage.LobbyKosatsuHokan:GetChildren()).toBe(1)
		local oki = LobbyKosatsuOku.okiOf(oku, NIWA, 15)
		for i, model in { place.kosatsu, place.kosatsu2, kosatsu3 } do
			expectSize(model.Ita.Size, 30, 15, 0.6)
			expect(model.Ita.CFrame.Position.X).toBeNear((oki[i].x0 + oki[i].x1) / 2, 1e-3)
			expect(model.Ita.CFrame.Position.Y).toBeNear(1 + 6 + 7.5, 1e-4)
			-- 絵は 1024 px のまま板いっぱい
			expect(model.Ita.E.PixelsPerStud).toBeNear(1024 / 15, 1e-4)
			expect(model.Nuki.Size.X).toBe(30)
		end
	end
)

test(
	"MODE remove は、今の 3 枚を控えへ移し（消さない）、分ける前の控えの写しをロビーへ戻す。その後また place で分けられる",
	function()
		local place = makePlace()
		local mae = { utsushi(place.kosatsu), utsushi(place.kosatsu2) }
		-- 分ける前は止まる
		local nashi = LobbyKosatsuOku.run(makeEnv(place), "remove", false, OKU, NIWA)
		expect(aru(nashi, "STOP: the boards are not split. nothing changed")).toBe(true)
		expect(place.clock).toBe(0)
		LobbyKosatsuOku.run(makeEnv(place), "place", false, OKU, NIWA)
		local kosatsu3 = place.lobby.Kosatsu3
		local out = LobbyKosatsuOku.run(makeEnv(place), "remove", false, OKU, NIWA)
		expect(aru(out, "moved 3 boards to ServerStorage.LobbyKosatsuHokan.kai2")).toBe(true)
		expect(aru(out, "restored Kosatsu from ServerStorage.LobbyKosatsuHokan.kai1: Ita (-18.54, 16.00, -42.00)")).toBe(
			true
		)
		expect(aru(out, "restored Kosatsu2 from ServerStorage.LobbyKosatsuHokan.kai1: Ita (37.08, 16.00, -42.00)")).toBe(
			true
		)
		expect(string.find(out, "[\128-\255]")).toBe(nil)
		-- 3 枚は控えに残る（消さない）
		local kai2 = place.serverStorage.LobbyKosatsuHokan.kai2
		expect(kai2:GetAttribute("Nani")).toBe("remove")
		expect(kosatsu3.Parent).toBe(kai2)
		expect(place.kosatsu.Parent).toBe(kai2)
		expect(#kai2:GetChildren()).toBe(3)
		-- ロビーは分ける前と同じ（控えの写し。目印の Attribute も前の版のまま残り、画面の側は絵 4 枚の板として読める）
		expect(place.lobby:FindFirstChild("Kosatsu3")).toBe(nil)
		expect({ utsushi(place.lobby.Kosatsu), utsushi(place.lobby.Kosatsu2) }).toEqual(mae)
		expect(place.lobby.Kosatsu2:GetAttribute(KosatsuE.SHIRUSHI)).toBe("2026-12-08.1")
		-- 分ける前の控えは残る
		expect(#place.serverStorage.LobbyKosatsuHokan.kai1:GetChildren()).toBe(2)
		-- もう一度 place: 新しい回の控えができ、また分かれる。remove はいちばん新しい「分ける前」の回から戻す
		local out2 = LobbyKosatsuOku.run(makeEnv(place), "place", false, OKU, NIWA)
		expect(aru(out2, "copied 2 boards to ServerStorage.LobbyKosatsuHokan.kai3")).toBe(true)
		expect(place.lobby.Kosatsu3.Ita.E.E4.Image).toBe("rbxassetid://84")
		local out3 = LobbyKosatsuOku.run(makeEnv(place), "remove", false, OKU, NIWA)
		expect(aru(out3, "restored Kosatsu2 from ServerStorage.LobbyKosatsuHokan.kai3")).toBe(true)
		expect(#place.serverStorage.LobbyKosatsuHokan:GetChildren()).toBe(4)
		expect({ utsushi(place.lobby.Kosatsu), utsushi(place.lobby.Kosatsu2) }).toEqual(mae)
	end
)

test("remove は、分ける前の控えが無ければ何も動かさずに止まる", function()
	local place = makePlace()
	LobbyKosatsuOku.run(makeEnv(place), "place", false, OKU, NIWA)
	place.serverStorage.LobbyKosatsuHokan.Parent = nil
	local out = LobbyKosatsuOku.run(makeEnv(place), "remove", false, OKU, NIWA)
	expect(aru(out, "STOP: no copy of the boards before the split in ServerStorage.LobbyKosatsuHokan")).toBe(true)
	expect(place.lobby.Kosatsu3.Parent).toBe(place.lobby)
	expect(place.serverStorage:FindFirstChild("LobbyKosatsuHokan")).toBe(nil)
end)

test(
	"分けた後は、絵 4 枚の 2 枚目を立てる lobby_kosatsu2 の place と remove が止まる（check は通る）",
	function()
		local place = makePlace()
		local e = { "rbxassetid://41", "rbxassetid://42", "rbxassetid://43", "rbxassetid://44" }
		local okikata = { sukima = -1, muki = 0, takasa = 0 }
		LobbyKosatsuOku.run(makeEnv(place), "place", false, OKU, NIWA)
		local ichi = place.kosatsu2.Ita.CFrame.Position
		for _, mode in { "place", "remove" } do
			local out = LobbyKosatsu2.run(makeEnv(place), mode, false, e, okikata)
			expect(aru(out, "STOP: Workspace.Lobby.Kosatsu3 exists (the board is split in two, #422)")).toBe(true)
			expect(place.lobby.Kosatsu2).toBe(place.kosatsu2)
			expect((place.kosatsu2.Ita.CFrame.Position - ichi).Magnitude).toBe(0)
			expect(place.serverStorage:FindFirstChild(LobbyKosatsu2.HOKAN)).toBe(nil)
		end
		expect(aru(LobbyKosatsu2.run(makeEnv(place), "check", false, e, okikata), "check: nothing changed")).toBe(true)
		-- 分ける前へ戻せば、立て直せる
		LobbyKosatsuOku.run(makeEnv(place), "remove", false, OKU, NIWA)
		expect(aru(LobbyKosatsu2.run(makeEnv(place), "place", false, e, okikata), "placed Workspace.Lobby.Kosatsu2")).toBe(
			true
		)
	end
)

test("出る位置が回ったままなら止まり、lobby_deru_muki の modosu の後は通る", function()
	local place = makePlace()
	local env = { placeId = LobbyDeruMuki.PLACE_ID, isRunning = false, workspace = place.workspace }
	LobbyDeruMuki.run(env, "place", 25)
	local out = LobbyKosatsuOku.run(makeEnv(place), "place", false, OKU, NIWA)
	expect(aru(out, "STOP: SpawnLocation does not face -Z. run lobby_deru_muki.luau MODE modosu first")).toBe(true)
	expect(place.kosatsu.Ita.CFrame.Position.Z).toBe(-42)
	expect(place.serverStorage:FindFirstChild(LobbyKosatsuOku.HOKAN)).toBe(nil)
	LobbyDeruMuki.run(env, "modosu", 25)
	local out2 = LobbyKosatsuOku.run(makeEnv(place), "place", false, OKU, NIWA)
	expect(aru(out2, "placed Kosatsu3")).toBe(true)
end)

test(
	"プレースがちがう・テストプレイ中・高札や絵が表とちがう・知らない部品がある・値がおかしいときは、何も変えずに止まる",
	function()
		for _, overrides in { { placeId = 1 }, { isRunning = true } } :: { any } do
			local place = makePlace()
			local out = LobbyKosatsuOku.run(makeEnv(place, overrides), "place", false, OKU, NIWA)
			expect(aru(out, "STOP:")).toBe(true)
			expect(place.kosatsu.Ita.CFrame.Position.Z).toBe(-42)
			expect(place.serverStorage:FindFirstChild(LobbyKosatsuOku.HOKAN)).toBe(nil)
		end
		local kowasu: { (place: any) -> any } = {
			function(place)
				place.kosatsu2.Parent = nil
				return OKU
			end,
			function(place)
				place.kosatsu.HashiraMigi.Parent = nil
				return OKU
			end,
			function(place)
				part("Kanban", CFrame.new(0, 5, -42), Vector3.new(1, 1, 1), place.kosatsu2)
				return OKU
			end,
			function(place)
				place.kosatsu.Ita.Size = Vector3.new(30, 16, 0.6)
				return OKU
			end,
			function(place)
				-- 回した板（絵の面が +Z でない）は書き換えない
				place.kosatsu2.Ita.CFrame = place.kosatsu2.Ita.CFrame * CFrame.Angles(0, math.rad(20), 0)
				return OKU
			end,
			function(place)
				-- 2 枚目の絵が 4 枚そろっていない（分けられない）
				place.kosatsu2.Ita.E.E3.Parent = nil
				return OKU
			end,
			function(place)
				-- 絵の入れ物が無い
				place.kosatsu.Ita.E.Parent = nil
				return OKU
			end,
			function(_place)
				-- 庭の奥の縁より手前
				return { z = -26, shita = 5, takasa = 0, soto = 0.5 }
			end,
			function(_place)
				-- 板の面が手前すぎて、柱の間に字が収まらない
				return { z = -36, shita = 7, takasa = 0, soto = 0.5 }
			end,
			function(_place)
				-- 板が大きすぎて、柱の間に字が収まらない
				return { z = -42.5, shita = 7, takasa = 18, soto = 0.5 }
			end,
			function(_place)
				return { z = -42.5, shita = 7, takasa = 0, soto = -1 }
			end,
		}
		for _, fn in kowasu do
			local place = makePlace()
			local oku = fn(place)
			local out = LobbyKosatsuOku.run(makeEnv(place), "place", false, oku, NIWA)
			expect(aru(out, "STOP:")).toBe(true)
			expect(aru(out, "\nplaced ")).toBe(false)
			expect(place.kosatsu.Ita.CFrame.Position.Z).toBe(-42)
			expect(place.lobby:FindFirstChild("Kosatsu3")).toBe(nil)
			expect(place.serverStorage:FindFirstChild(LobbyKosatsuOku.HOKAN)).toBe(nil)
		end
		local place = makePlace()
		expect(aru(LobbyKosatsuOku.run(makeEnv(place), "modosu", false, OKU, NIWA), "STOP: MODE is modosu")).toBe(true)
		-- 板の面が手前だと、柱が字に掛かると返す
		local out =
			LobbyKosatsuOku.run(makeEnv(place), "check", false, { z = -36, shita = 7, takasa = 0, soto = 0.5 }, NIWA)
		expect(aru(out, "STOP: a pillar covers the text of a board from the spawn camera. move OKU.z back")).toBe(true)
	end
)

test("TAMESHI はテストプレイのサーバーでだけ通る（プレース ID は問わない）", function()
	local place = makePlace()
	local edit = LobbyKosatsuOku.run(makeEnv(place), "place", true, OKU, NIWA)
	expect(aru(edit, "STOP:")).toBe(true)
	local play = LobbyKosatsuOku.run(makeEnv(place, { isRunning = true, placeId = 0 }), "place", true, OKU, NIWA)
	expect(aru(play, "placed Kosatsu3")).toBe(true)
	expect(place.kosatsu.Ita.CFrame.Position.Z).toBeNear(OKU.z, 1e-4)
end)

test("道具は ASCII だけを返し、絵の ID・スクリプトを作る行が無い", function()
	local source = testkit.readFile("tools/place/lobby_kosatsu_oku.luau") :: string
	for _, kotoba in { "rbxassetid", '"Script"', "ImageLabel%.new", 'Instance%.new%("ImageLabel"%)', "%.Image = " } do
		expect(string.find(source, kotoba)).toBe(nil)
	end
end)
