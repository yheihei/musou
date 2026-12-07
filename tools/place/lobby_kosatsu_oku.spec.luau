--!strict
-- ロビーの高札 2 枚を出陣の庭の奥へ下げる道具（lobby_kosatsu_oku.luau）の検査（#422）。置く場所の決まり（光の柱の線と絵の継ぎ目）、
-- 絵（ImageLabel）に触れないこと、控えと戻し、ほかの道具（lobby_teien・lobby_kosatsu2・lobby_deru_muki）と同じ値・同じ式で
-- あることを確かめる。Studio での見え方（出た直後の画で読めるか）の確かめの代わりにはしない
local KosatsuE = require("../../src/shared/KosatsuE")
local LobbyDeruMuki = require("./lobby_deru_muki")
local LobbyKosatsu2 = require("./lobby_kosatsu2")
local LobbyKosatsuOku = require("./lobby_kosatsu_oku")
local LobbyTeien = require("./lobby_teien")
local Config = require("../../src/shared/Config")
local roblox = require("@lune/roblox")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect
local Instance, Vector3, CFrame = roblox.Instance, roblox.Vector3, roblox.CFrame

local OKU, NIWA = LobbyKosatsuOku.OKU, LobbyKosatsuOku.NIWA

local function part(name: string, cframe: any, size: any, parent: any): any
	local created = Instance.new("Part")
	created.Name = name
	created.Size = size
	created.CFrame = cframe
	created.Anchored = true
	created.Parent = parent
	return created
end

-- 高札の Model。板に SurfaceGui「E」と絵（名前は KosatsuE.HYO と同じ）を入れる
local function fudaOku(lobby: any, name: string, list: { any }): any
	local model = Instance.new("Model")
	model.Name = name
	for _, b in list do
		part(b.name, b.cframe, b.size, model)
	end
	local gui = Instance.new("SurfaceGui")
	gui.Name = KosatsuE.GUI
	gui.PixelsPerStud = 64
	gui.Parent = model.Ita
	local mai: { string } = {}
	for label in KosatsuE.HYO[name] do
		table.insert(mai, label)
	end
	table.sort(mai)
	for i, label in mai do
		local e = Instance.new("ImageLabel")
		e.Name = label
		e.Image = `rbxassetid://{#name}{i}`
		e.Parent = gui
	end
	model.Parent = lobby
	return model
end

-- 動かす前のプレースと同じ形（2026-12-05 に Edit で読んだ値）。出る位置は原点で北向き、操作の高札（#277）は板の中心
-- (3, 10.5, -16)、2 枚目（#335）はその右どなり（間 4）。出陣の庭は左手で、庭園に Jin1〜3・Jinmaku・Jindaiko とほかの物
local function makePlace(): any
	local workspace = Instance.new("Folder")
	local serverStorage = Instance.new("Folder")
	local lobby = Instance.new("Folder")
	lobby.Name = "Lobby"
	lobby.Parent = workspace
	local spawn = part("SpawnLocation", CFrame.new(0, 1.5, 0), Vector3.new(12, 1, 12), lobby)
	local motoCFrame, motoSize = CFrame.new(3, 10.5, -16), Vector3.new(32, 16, 0.6)
	local kosatsu = fudaOku(lobby, "Kosatsu", LobbyKosatsuOku.buhinOf(motoCFrame, 16, 2, 0.6, 0))
	local kosatsu2 = fudaOku(
		lobby,
		"Kosatsu2",
		LobbyKosatsu2.haichi(motoCFrame, motoSize, { sukima = 4, muki = 0, takasa = 0 }).buhin
	)
	local boshu = Instance.new("Folder")
	boshu.Name = "Boshu"
	for i, p in { { -30, -4 }, { -50, -4 }, { -40, -24 } } do
		part(`Niwa{i}`, CFrame.new(p[1], 1.12, p[2]), Vector3.new(14, 0.2, 14), boshu)
	end
	boshu.Parent = lobby
	local teien = Instance.new("Folder")
	teien.Name = "Teien"
	for _, name in { "Jimen", "Jin1", "Jin2", "Jin3", "Jinmaku", "Jindaiko", "Matsu1" } do
		local model = Instance.new("Model")
		model.Name = name
		part("Buhin", CFrame.new(-40, 2, -10), Vector3.new(1, 1, 1), model)
		model.Parent = teien
	end
	teien.Parent = lobby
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

-- Model の写し（部品の名前・場所・大きさ、絵の入れ物の px と絵の ID）
local function utsushi(model: any): { any }
	local out = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			local p, s = d.CFrame.Position, d.Size
			table.insert(out, { d.Name, p.X, p.Y, p.Z, s.X, s.Y, s.Z })
		elseif d:IsA("SurfaceGui") then
			table.insert(out, { d.Name, d.PixelsPerStud })
		elseif d:IsA("ImageLabel") then
			table.insert(out, { d.Name, d.Image })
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

local function expectNear(a: any, b: any)
	expect((a.Position - b.Position).Magnitude < 1e-3).toBe(true)
	expect((a.LookVector - b.LookVector).Magnitude < 1e-4).toBe(true)
end

test(
	"庭の列の値は lobby_teien の募集エリアと同じ。カメラと庭の手前の値、高札の名前も同じ",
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
		for i, f in LobbyKosatsuOku.FUDA_HYO do
			expect(LobbyTeien.KOSATSU[i]).toBe(f.name)
			-- 絵の枚数は、英語の絵の表（#394）の枚数と同じ
			local mai = 0
			for _ in KosatsuE.HYO[f.name] do
				mai += 1
			end
			expect(mai).toBe(f.mai)
		end
		expect(LobbyKosatsuOku.HASHIRA).toBe(LobbyKosatsu2.HASHIRA)
		expect(LobbyKosatsuOku.HASHIRA_UE).toBe(LobbyKosatsu2.HASHIRA_UE)
		expect(LobbyKosatsuOku.E_PX).toBe(LobbyKosatsu2.E_PX)
		expect(LobbyKosatsuOku.PLACE_ID).toBe(LobbyTeien.PLACE_ID)
	end
)

test(
	"板は庭の奥。出た直後のカメラから見て、操作の高札は左と真ん中の柱の間に収まり、2 枚目は真ん中の継ぎ目が右の柱の線",
	function()
		local cam = LobbyKosatsuOku.CAMERA
		local sen = LobbyKosatsuOku.sen(OKU, NIWA)
		-- カメラ (0, 12.1) と右の庭の柱 (22, -20) を通る線が、板の面 z -42 を通る x
		expect(sen).toBeNear(22 * 54.1 / 32.1, 1e-9)
		local x1, x2 = LobbyKosatsuOku.xOf(OKU, NIWA)
		expect(x1).toBeNear(-sen / 2, 1e-9)
		expect(x2).toBeNear(sen, 1e-9)
		-- 庭の奥の縁（z -27）より 10 以上奥（近くで読む広場）で、表門の腰の屋根の先（z -39 - MON_OKU）より手前
		expect(OKU.z <= NIWA.z - 7 - 10).toBe(true)
		expect(OKU.z - 1.5 > -39 - LobbyTeien.MON_OKU).toBe(true)
		-- 柱と札の値は Config と BoshuService のまま
		expect(LobbyKosatsuOku.HASHIRA_FUTOSA).toBe(Config.Boshu.Hikari.Futosa)
		expect(LobbyKosatsuOku.CHIKA).toBe(Config.Boshu.Hikari.ChikaKyori)
		expect(LobbyKosatsuOku.FUDA.ue - LobbyKosatsuOku.FUDA.shita).toBe(3)
		expect((LobbyKosatsuOku.FUDA.ue + LobbyKosatsuOku.FUDA.shita) / 2).toBeNear(7.1, 0.05)
		-- 絵の中身（左右の枠と余白 92 px を除く）の範囲
		local yohaku = 16 * LobbyKosatsuOku.YOHAKU
		expect(yohaku).toBeNear(1.4375, 1e-9)
		local k0, k1 = x1 - 16 + yohaku, x1 + 16 - yohaku
		local n0, n1 = x2 - 32 + yohaku, x2 + 32 - yohaku
		-- 柱が中身を隠す幅
		local function kakusu(k: any, a: number, b: number): number
			return math.max(0, math.min(k.x + k.han, b) - math.max(k.x - k.han, a))
		end
		-- 出た直後: 3 本とも操作の高札の中身に掛からない。2 枚目に掛かるのは右の柱だけで、真ん中の継ぎ目（1・2 枚目は丸ごと見える）
		local deta = LobbyKosatsuOku.kasanariOf(OKU, NIWA, 0, cam.ushiro)
		expect(#deta).toBe(3)
		expect(deta[1].x).toBeNear(-sen, 1e-9)
		expect(deta[2].x).toBeNear(0, 1e-9)
		expect(deta[3].x).toBeNear(sen, 1e-9)
		expect(deta[2].han).toBeNear(2 * 54.1 / 32.1, 1e-9)
		for _, k in deta do
			expect(kakusu(k, k0, k1)).toBe(0)
		end
		-- 柱の縁から絵の中身までの余りは 0.5 以上（出る位置の上で体が左右に 0.7 ずれても掛からない）
		expect(k0 - (deta[1].x + deta[1].han) > 0.5).toBe(true)
		expect((deta[2].x - deta[2].han) - k1 > 0.5).toBe(true)
		expect(kakusu(deta[1], n0, n1)).toBe(0)
		expect(kakusu(deta[2], n0, n1)).toBe(0)
		expect(deta[3].x).toBeNear((n0 + n1) / 2, 1e-9)
		-- 右の柱が隠すのは、継ぎ目の両わき 3.4 ずつ（絵 1 枚 16 の 2 割ほど）
		expect(deta[3].han).toBeNear(3.37, 0.01)
		-- 2 枚の板は重ならず、笠木（板より 3 ずつ長い）も当たらない
		expect((x2 - 32) - (x1 + 16) > 6).toBe(true)
		-- 札「出陣」が板に掛かるのは下の端から 1.6 まで（枠と下の余白）
		expect(deta[2].fudaUe - OKU.shita < 1.6).toBe(true)
		-- 庭の手前（自分の庭の柱は消える）: 左と真ん中の庭の手前からは操作の高札に、右の庭の手前からは 2 枚目に、柱が掛からない
		local temae = NIWA.z + 7 + LobbyKosatsuOku.TEMAE + cam.ushiro
		for i = -1, 1 do
			local miru = LobbyKosatsuOku.kasanariOf(OKU, NIWA, i * NIWA.aida, temae)
			expect(miru[i + 2].han).toBe(0)
			for _, k in miru do
				if i <= 0 then
					expect(kakusu(k, k0, k1)).toBe(0)
				else
					expect(kakusu(k, n0, n1)).toBe(0)
				end
			end
		end
		-- 板の上の端と屋根は、出た直後も庭の手前に立っても画面の上の端（水平から 20 度）より下
		local ue = OKU.shita + 16 + 3.1 - cam.takasa
		expect(math.deg(math.atan2(ue, cam.ushiro - OKU.z)) < cam.ue).toBe(true)
		expect(math.deg(math.atan2(ue - 3.1, temae - OKU.z)) < cam.ue).toBe(true)
		-- 操作の高札は iPad の画面の端（カメラから 45 度）の内、2 枚目の 3 枚目までは 16:9 の端（51 度）の内
		expect(math.deg(math.atan2(-(x1 - 16), cam.ushiro - OKU.z)) < 45).toBe(true)
		expect(math.deg(math.atan2(x2 + 16, cam.ushiro - OKU.z)) < 51).toBe(true)
	end
)

test(
	"部品の表は lobby_kosatsu2 の haichi と同じ式。操作の高札（#277 の記録）もこの式で、柱だけ地面の下まで延ばす",
	function()
		local ita = CFrame.new(3, 10.5, -16)
		-- #277 の記録（板 32 × 16 × 0.6、柱 1.4 × 20、笠木 38 × 1 × 3、屋根 36 × 0.6 × 2、貫 32 × 0.8 × 0.9）
		local byName: { [string]: any } = {}
		for _, b in LobbyKosatsuOku.buhinOf(ita, 16, 2, 0.6, 0) do
			byName[b.name] = b
		end
		expectSize(byName.Ita.size, 32, 16, 0.6)
		expect(byName.HashiraHidari.size.Y).toBeNear(20, 1e-4)
		expect(byName.HashiraHidari.cframe.Position.X).toBeNear(-13.7, 1e-4)
		expect(byName.HashiraHidari.cframe.Position.Y).toBeNear(10, 1e-4)
		expect(byName.HashiraMigi.cframe.Position.X).toBeNear(19.7, 1e-4)
		expectSize(byName.Kasagi.size, 38, 1, 3)
		expect(byName.Kasagi.cframe.Position.Y).toBeNear(20.5, 1e-4)
		expect(byName.Yane.size.X).toBe(36)
		expect(byName.Yane.cframe.Position.Y).toBeNear(21.3, 1e-4)
		expect(byName.Nuki.size.X).toBe(32)
		-- 2 枚目（絵 4 枚）: 同じ板・同じ柱の長さを渡した haichi と、名前・大きさ・場所が同じ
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
			expect((b.size - haichi.buhin[i].size).Magnitude < 1e-4).toBe(true)
			expectNear(b.cframe, haichi.buhin[i].cframe)
		end
	end
)

test("MODE check は何も変えず、置く場所と柱の線の重なり・見え方を ASCII で返す", function()
	local place = makePlace()
	local mae = { utsushi(place.kosatsu), utsushi(place.kosatsu2) }
	local out = LobbyKosatsuOku.run(makeEnv(place), "check", false, OKU, NIWA)
	expect(aru(out, "spawn (0.0, 1.5, 0.0) ground y 1.00")).toBe(true)
	expect(aru(out, "pillar lines from the spawn camera x -37.08 / 0 / 37.08")).toBe(true)
	expect(aru(out, "Kosatsu.Ita: now (3.0, 10.5, -16.0) 32.0 x 16.0 -> (-18.54, 16.00, -42.00) 32.0 x 16.0")).toBe(
		true
	)
	expect(aru(out, "Kosatsu2.Ita: now (57.8, 10.5, -16.0) 64.0 x 16.0 -> (37.08, 16.00, -42.00) 64.0 x 16.0")).toBe(
		true
	)
	-- 出た直後: 柱が絵の中身を隠すのは、2 枚目の真ん中の継ぎ目（u 0.50）だけ
	expect(aru(out, "the pillar edge is 0.83 inside the board, 0.61 short of the picture (frame and margin 1.44)")).toBe(
		true
	)
	expect(aru(out, "from spawn (camera 54.1 from the boards)")).toBe(true)
	local deta = string.match(out, "from spawn.-\nfrom front of area 1") :: string
	expect(aru(deta, "  pillar 3 on Kosatsu2 at u 0.50: pillar hides 6.7 wide")).toBe(true)
	expect(select(2, string.gsub(deta, "pillar hides [1-9]", ""))).toBe(1)
	-- 左の庭の手前: 操作の高札に柱は掛からない（自分の庭の柱は消え、札の下の端だけが掛かる）
	local hidari = string.match(out, "from front of area 1.-\nfrom front of area 2") :: string
	expect(aru(hidari, "pillar 1 on Kosatsu at u 0.39: pillar hides 0.0 wide")).toBe(true)
	expect(select(2, string.gsub(hidari, "on Kosatsu at u [%d.-]+: pillar hides [1-9]", ""))).toBe(0)
	expect(aru(out, "size on screen from the spawn camera: 0.52 x the size now")).toBe(true)
	expect(aru(out, "not moved yet")).toBe(true)
	expect(aru(out, "check: nothing changed")).toBe(true)
	expect(string.find(out, "[\128-\255]")).toBe(nil)
	expect({ utsushi(place.kosatsu), utsushi(place.kosatsu2) }).toEqual(mae)
	expect(#place.serverStorage:GetChildren()).toBe(0)
	expect(place.kosatsu:GetAttribute(LobbyKosatsuOku.HAN)).toBe(nil)
end)

test(
	"MODE place は、動かす前の高札・目印・庭の飾りの写しを控えてから、高札の部品だけを動かす。絵には触れない",
	function()
		local place = makePlace()
		local mae = { utsushi(place.kosatsu), utsushi(place.kosatsu2) }
		local e = place.kosatsu.Ita.E
		local out = LobbyKosatsuOku.run(makeEnv(place), "place", false, OKU, NIWA)
		expect(aru(out, "copied 8 objects to ServerStorage.LobbyNiwaHokan.kai1")).toBe(true)
		expect(aru(out, "moved Kosatsu\nmoved Kosatsu2")).toBe(true)
		expect(string.find(out, "[\128-\255]")).toBe(nil)
		-- 控え: 高札 2 枚・目印・Jin1〜3・Jinmaku・Jindaiko の写し（元の場所のまま）。ほかの庭の物は写さない
		local kai = place.serverStorage.LobbyNiwaHokan.kai1
		local namae = {}
		for _, child in kai:GetChildren() do
			table.insert(namae, child.Name)
		end
		table.sort(namae)
		expect(namae).toEqual({ "Boshu", "Jin1", "Jin2", "Jin3", "Jindaiko", "Jinmaku", "Kosatsu", "Kosatsu2" })
		expect({ utsushi(kai.Kosatsu), utsushi(kai.Kosatsu2) }).toEqual(mae)
		expect(#kai.Boshu:GetChildren()).toBe(3)
		-- ロビーの物は減らない（写しを控えただけ）
		expect(place.lobby.Boshu.Niwa1.CFrame.Position.X).toBe(-30)
		expect(#place.lobby.Teien:GetChildren()).toBe(7)
		-- 高札は同じ Model・同じ絵の入れ物のまま、板が決めた場所へ動く
		expect(place.lobby.Kosatsu).toBe(place.kosatsu)
		expect(place.kosatsu.Ita.E).toBe(e)
		local p1, p2 = place.kosatsu.Ita.CFrame.Position, place.kosatsu2.Ita.CFrame.Position
		expect(p1.X).toBeNear(-18.5389, 1e-3)
		expect(p1.Y).toBeNear(1 + OKU.shita + 8, 1e-4)
		expect(p1.Z).toBeNear(-42, 1e-4)
		expect(p2.X).toBeNear(37.0779, 1e-3)
		expect(p2.Y).toBeNear(p1.Y, 1e-4)
		expect(p2.Z).toBeNear(-42, 1e-4)
		expectSize(place.kosatsu.Ita.Size, 32, 16, 0.6)
		expectSize(place.kosatsu2.Ita.Size, 64, 16, 0.6)
		-- 柱は地面（y 1）の 1 下から、板の上 1.5 まで
		for _, model in { place.kosatsu, place.kosatsu2 } do
			for _, name in { "HashiraHidari", "HashiraMigi" } do
				local h = model[name]
				expect(h.CFrame.Position.Y - h.Size.Y / 2).toBeNear(0, 1e-4)
				expect(h.CFrame.Position.Y + h.Size.Y / 2).toBeNear(p1.Y + 8 + 1.5, 1e-4)
			end
			expect(model:GetAttribute(LobbyKosatsuOku.HAN)).toBe(LobbyKosatsuOku.VERSION)
		end
		-- 絵の入れ物と絵（日本語の ID。英語は KosatsuController が同じ ImageLabel に書く）は変わらない
		for i, model in { place.kosatsu, place.kosatsu2 } do
			local ato = utsushi(model)
			for j, gyo in ato do
				if #gyo == 2 then
					expect(gyo).toEqual(mae[i][j])
				end
			end
			local gui = model[KosatsuE.ITA][KosatsuE.GUI]
			expect(gui.PixelsPerStud).toBe(64)
			for label in KosatsuE.HYO[model.Name] do
				expect(gui[label].ClassName).toBe("ImageLabel")
			end
		end
	end
)

test(
	"動かした後の 2 枚目は、lobby_kosatsu2 が今の場所から読む置き方と同じ（置き直しても、言語を替えても場所がずれない）",
	function()
		local place = makePlace()
		LobbyKosatsuOku.run(makeEnv(place), "place", false, OKU, NIWA)
		local ita, ita2 = place.kosatsu.Ita, place.kosatsu2.Ita
		local sukima = LobbyKosatsu2.sukimaOf(ita.CFrame, ita.Size, ita2.CFrame, ita2.Size)
		expect(sukima).toBeNear(1.5 * LobbyKosatsuOku.sen(OKU, NIWA) - 48 - 2.8, 1e-3)
		local mae = utsushi(place.kosatsu2)
		-- 既定（SUKIMA 負）で置き直すと、同じ場所・同じ柱の長さになる
		local out = LobbyKosatsu2.run(
			makeEnv(place, { placeId = LobbyKosatsu2.PLACE_ID }),
			"place",
			false,
			{ "rbxassetid://41", "rbxassetid://42", "rbxassetid://43", "rbxassetid://44" },
			{ sukima = -1, muki = 0, takasa = 0 }
		)
		expect(aru(out, "placed Workspace.Lobby.Kosatsu2")).toBe(true)
		expect(aru(out, string.format("sukima %.2f, posts 8.00 below the board", sukima))).toBe(true)
		local atarashii = place.lobby.Kosatsu2
		expect(atarashii == place.kosatsu2).toBe(false)
		for _, gyo in mae do
			if #gyo == 7 then
				local p, s = atarashii[gyo[1]].CFrame.Position, atarashii[gyo[1]].Size
				for i, v in { p.X, p.Y, p.Z, s.X, s.Y, s.Z } do
					expect(v).toBeNear(gyo[i + 1], 1e-3)
				end
			end
		end
		-- 動かす道具をもう一度流しても、置き直した 2 枚目はその場のまま
		local p = atarashii.Ita.CFrame.Position
		LobbyKosatsuOku.run(makeEnv(place), "place", false, OKU, NIWA)
		expect((atarashii.Ita.CFrame.Position - p).Magnitude < 1e-3).toBe(true)
	end
)

test(
	"値を直して流し直すと、その場所へ動く（控えは増えない）。板の高さを変えると幅と絵の px も合う",
	function()
		local place = makePlace()
		LobbyKosatsuOku.run(makeEnv(place), "place", false, OKU, NIWA)
		local oku = { z = -43, shita = 6, takasa = 20, zure = -8, zure2 = 4 }
		local out = LobbyKosatsuOku.run(makeEnv(place), "place", false, oku, NIWA)
		expect(aru(out, "already moved (OkuHan")).toBe(true)
		expect(aru(out, "copied")).toBe(false)
		expect(#place.serverStorage.LobbyNiwaHokan:GetChildren()).toBe(1)
		local sen = 22 * (12.1 + 43) / 32.1
		local ita, ita2 = place.kosatsu.Ita, place.kosatsu2.Ita
		expectSize(ita.Size, 40, 20, 0.6)
		expectSize(ita2.Size, 80, 20, 0.6)
		expect(ita.CFrame.Position.X).toBeNear(-sen / 2 - 8, 1e-3)
		expect(ita2.CFrame.Position.X).toBeNear(sen + 4, 1e-3)
		expect(ita.CFrame.Position.Y).toBeNear(1 + 6 + 10, 1e-4)
		expect(ita.CFrame.Position.Z).toBeNear(-43, 1e-4)
		-- 絵は 1024 px のまま板いっぱい
		expect(ita.E.PixelsPerStud).toBeNear(51.2, 1e-6)
		expect(ita2.E.PixelsPerStud).toBeNear(51.2, 1e-6)
		expect(place.kosatsu.Kasagi.Size.X).toBe(46)
		expect(place.kosatsu2.Nuki.Size.X).toBe(80)
	end
)

test("MODE modosu は、控えの場所・大きさ・絵の px へ戻す。控えは残す", function()
	local place = makePlace()
	local mae = { utsushi(place.kosatsu), utsushi(place.kosatsu2) }
	local nashi = LobbyKosatsuOku.run(makeEnv(place), "modosu", false, OKU, NIWA)
	expect(aru(nashi, "STOP: no copy of the boards in ServerStorage.LobbyNiwaHokan. nothing changed")).toBe(true)
	LobbyKosatsuOku.run(makeEnv(place), "place", false, OKU, NIWA)
	LobbyKosatsuOku.run(makeEnv(place), "place", false, { z = -43, shita = 6, takasa = 20, zure = -8, zure2 = 4 }, NIWA)
	local out = LobbyKosatsuOku.run(makeEnv(place), "modosu", false, OKU, NIWA)
	expect(aru(out, "restored Kosatsu from ServerStorage.LobbyNiwaHokan.kai1: Ita (3.0, 10.5, -16.0)")).toBe(true)
	expect(aru(out, "restored Kosatsu2 from ServerStorage.LobbyNiwaHokan.kai1: Ita (57.8, 10.5, -16.0)")).toBe(true)
	expect({ utsushi(place.kosatsu), utsushi(place.kosatsu2) }).toEqual(mae)
	expect(place.kosatsu:GetAttribute(LobbyKosatsuOku.HAN)).toBe(nil)
	expect(place.kosatsu2:GetAttribute(LobbyKosatsuOku.HAN)).toBe(nil)
	expect(#place.serverStorage.LobbyNiwaHokan:GetChildren()).toBe(1)
	expect(#place.serverStorage.LobbyNiwaHokan.kai1:GetChildren()).toBe(8)
	-- 戻した後にまた動かすと、新しい回の控えができる（古い回は残る）。戻すのはいつもいちばん古い回
	LobbyKosatsuOku.run(makeEnv(place), "place", false, OKU, NIWA)
	expect(#place.serverStorage.LobbyNiwaHokan:GetChildren()).toBe(2)
	LobbyKosatsuOku.run(makeEnv(place), "modosu", false, OKU, NIWA)
	expect({ utsushi(place.kosatsu), utsushi(place.kosatsu2) }).toEqual(mae)
end)

test("出る位置が回ったままなら止まり、lobby_deru_muki の modosu の後は通る", function()
	local place = makePlace()
	local env = { placeId = LobbyDeruMuki.PLACE_ID, isRunning = false, workspace = place.workspace }
	LobbyDeruMuki.run(env, "place", 25)
	local out = LobbyKosatsuOku.run(makeEnv(place), "place", false, OKU, NIWA)
	expect(aru(out, "STOP: SpawnLocation does not face -Z. run lobby_deru_muki.luau MODE modosu first")).toBe(true)
	expect(place.kosatsu.Ita.CFrame.Position.Z).toBe(-16)
	expect(#place.serverStorage:GetChildren()).toBe(0)
	LobbyDeruMuki.run(env, "modosu", 25)
	local out2 = LobbyKosatsuOku.run(makeEnv(place), "place", false, OKU, NIWA)
	expect(aru(out2, "moved Kosatsu2")).toBe(true)
end)

test(
	"プレースがちがう・テストプレイ中・高札が無い・知らない部品がある・値がおかしいときは、何も変えずに止まる",
	function()
		for _, overrides in { { placeId = 1 }, { isRunning = true } } :: { any } do
			local place = makePlace()
			local out = LobbyKosatsuOku.run(makeEnv(place, overrides), "place", false, OKU, NIWA)
			expect(aru(out, "STOP:")).toBe(true)
			expect(place.kosatsu.Ita.CFrame.Position.Z).toBe(-16)
			expect(#place.serverStorage:GetChildren()).toBe(0)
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
				part("Kanban", CFrame.new(0, 5, -16), Vector3.new(1, 1, 1), place.kosatsu2)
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
			function(_place)
				-- 庭の奥の縁より手前
				return { z = -26, shita = 5, takasa = 0, zure = 0, zure2 = 0 }
			end,
			function(_place)
				-- 2 枚が重なる
				return { z = -42, shita = 7, takasa = 0, zure = 4, zure2 = -4 }
			end,
		}
		for _, fn in kowasu do
			local place = makePlace()
			local oku = fn(place)
			local out = LobbyKosatsuOku.run(makeEnv(place), "place", false, oku, NIWA)
			expect(aru(out, "STOP:")).toBe(true)
			expect(aru(out, "\nmoved ")).toBe(false)
			expect(place.kosatsu.Ita.CFrame.Position.Z).toBe(-16)
			expect(#place.serverStorage:GetChildren()).toBe(0)
		end
		local place = makePlace()
		expect(aru(LobbyKosatsuOku.run(makeEnv(place), "oku", false, OKU, NIWA), "STOP: MODE is oku")).toBe(true)
	end
)

test("TAMESHI はテストプレイのサーバーでだけ通る（プレース ID は問わない）", function()
	local place = makePlace()
	local edit = LobbyKosatsuOku.run(makeEnv(place), "place", true, OKU, NIWA)
	expect(aru(edit, "STOP:")).toBe(true)
	local play = LobbyKosatsuOku.run(makeEnv(place, { isRunning = true, placeId = 0 }), "place", true, OKU, NIWA)
	expect(aru(play, "moved Kosatsu2")).toBe(true)
	expect(place.kosatsu.Ita.CFrame.Position.Z).toBeNear(-42, 1e-4)
end)

test("道具は ASCII だけを返し、絵の ID・スクリプトを作る行が無い", function()
	local source = testkit.readFile("tools/place/lobby_kosatsu_oku.luau") :: string
	for _, kotoba in { "rbxassetid", '"Script"', "ImageLabel%.new", '"ImageLabel"' } do
		expect(string.find(source, kotoba)).toBe(nil)
	end
end)
