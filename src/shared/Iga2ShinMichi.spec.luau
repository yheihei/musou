--!strict
-- 伊賀2 の新しい配置（Iga2Shin）の目印の位置（Haichi.luau の shikenMejirushi）で、道の障壁（MichiShoheki.luau。#154 の
-- PM判断 2026-11-21、本人「通路は通路以外通れないように塀をたてて」）の通れる範囲を作り、位置だけで決まることを確かめる。
-- つながりの道を行き来でき、拠点の戦う広さを削らず、門の壁は口の所だけで横切り、兵站だけのつながりには通路ができず、
-- 近道が無いこと。Studio の歩きと戦いの確かめの代わりにはしない
local Config = require("./Config")
local Haichi = require("./Haichi")
local MichiShoheki = require("./MichiShoheki")
local Stages = require("./Stages")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local haichi = Haichi.get("Iga2Shin") :: Haichi.Haichi
local mejirushi = haichi.shikenMejirushi :: Haichi.ShikenMejirushi

local function nyuryoku(): MichiShoheki.Nyuryoku
	local kyoten = {}
	for id, item in mejirushi.kyoten do
		table.insert(kyoten, { id = id, x = item.x, z = item.z, sizeX = item.sizeX, sizeZ = item.sizeZ })
	end
	table.sort(kyoten, function(a, b)
		return a.id < b.id
	end)
	local tsunagari = {}
	for _, item in mejirushi.tsunagari do
		table.insert(tsunagari, { kyotenA = item.kyotenA, kyotenB = item.kyotenB, keiyuten = item.keiyuten })
	end
	local shutsugeki = {}
	for index, chiten in mejirushi.shutsugekiChiten or {} do
		table.insert(shutsugeki, { id = tostring(index), x = chiten.x, z = chiten.z })
	end
	return { kyoten = kyoten, tsunagari = tsunagari, shutsugeki = shutsugeki, taihi = {}, rakuseki = {} }
end

local hani = MichiShoheki.build(nyuryoku())
local FUCHI = Config.MichiShoheki.KotaiFuchi

-- つながりの道筋（拠点の中心 → 経由点 → 相手の拠点の中心）
local function michisujiOf(item: Haichi.TsunagariIchi): { MichiShoheki.Point }
	local a, b = mejirushi.kyoten[item.kyotenA], mejirushi.kyoten[item.kyotenB]
	local points = { { x = a.x, z = a.z } }
	for _, point in item.keiyuten do
		table.insert(points, { x = point.x, z = point.z })
	end
	table.insert(points, { x = b.x, z = b.z })
	return points
end

test(
	"道の障壁を使うのは、伊賀1 の区画のステージと伊賀2 の新しい配置だけ（前の灰箱と試験用ステージは今までどおり）",
	function()
		for id, stage in Stages.definitions do
			local tsukau = stage.kukaku == "Iga1" or id == "Iga2Shin"
			expect(stage.michiShoheki == true).toBe(tsukau)
		end
	end
)

test(
	"つながりの道は、道筋の上のどこも範囲の中で、拠点の間を歩いて行き来できる",
	function()
		expect(#mejirushi.tsunagari).toBe(10)
		for _, item in mejirushi.tsunagari do
			local points = michisujiOf(item)
			for index = 1, #points - 1 do
				local p, q = points[index], points[index + 1]
				for step = 0, 20 do
					local t = step / 20
					local x, z = p.x + (q.x - p.x) * t, p.z + (q.z - p.z) * t
					expect(MichiShoheki.contains(hani, x, z, FUCHI)).toBe(true)
				end
			end
			-- 道筋をそのままたどれる（壁を回り込む必要が無い）
			local first = points[1]
			local nokori = {}
			for index = 2, #points do
				table.insert(nokori, points[index])
			end
			expect(MichiShoheki.route(hani, first.x, first.z, nokori, FUCHI)).toEqual(nokori)
		end
	end
)

test(
	"拠点の範囲は四隅まで通れる（戦う広さを削らない）。出撃地点も範囲の中",
	function()
		for _, item in mejirushi.kyoten do
			for _, kado in { { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 }, { 0, 0 } } do
				local x = item.x + kado[1] * (item.sizeX / 2 - 1)
				local z = item.z + kado[2] * (item.sizeZ / 2 - 1)
				expect(MichiShoheki.contains(hani, x, z, 0)).toBe(true)
			end
		end
		for _, chiten in mejirushi.shutsugekiChiten or {} do
			expect(MichiShoheki.contains(hani, chiten.x, chiten.z, FUCHI)).toBe(true)
		end
	end
)

test(
	"門の壁の線を範囲が横切るのは、門の口の幅の中だけ（口の外では壁の端が範囲に入らない）",
	function()
		for _, mon in mejirushi.mon or {} do
			local han = mon.haba / 2
			for x = -400, 400, 2 do
				local naka = MichiShoheki.contains(hani, x, mon.z, 0)
				if math.abs(x - mon.x) <= han - 1 then
					-- 口の中は通れる
					expect(naka).toBe(true)
				elseif math.abs(x - mon.x) >= han + 1 then
					if naka then
						error(`{mon.id} の壁の線 (x {x}, z {mon.z}) が口の外で範囲に入っている`)
					end
				end
			end
		end
	end
)

test(
	"兵站だけのつながりには通路ができない。開かない門 (-120, 0) とその南北は範囲の外",
	function()
		for _, item in haichi.heitanTsunagari or {} do
			for _, point in item.keiyuten or {} do
				expect(MichiShoheki.contains(hani, point.x, point.z, 0)).toBe(false)
			end
		end
		for _, z in { -30, 0, 30, 200 } do
			expect(MichiShoheki.contains(hani, -120, z, 0)).toBe(false)
		end
		-- 一の砦から八の砦へ、三の砦から八の砦へは、まっすぐ歩けない（範囲の外を通る）
		local function soto(ax: number, az: number, bx: number, bz: number): boolean
			for step = 1, 39 do
				local t = step / 40
				if not MichiShoheki.contains(hani, ax + (bx - ax) * t, az + (bz - az) * t, 0) then
					return true
				end
			end
			return false
		end
		local k = mejirushi.kyoten
		expect(soto(k.Toride1.x, k.Toride1.z, k.Toride8.x, k.Toride8.z)).toBe(true)
		expect(soto(k.Toride3.x, k.Toride3.z, k.Toride8.x, k.Toride8.z)).toBe(true)
		-- 段を飛ばす斜めの近道も無い（味方拠点から五の砦・八の砦、四の砦から六の砦）
		expect(soto(k.MikataKyoten.x, k.MikataKyoten.z, k.Toride8.x, k.Toride8.z)).toBe(true)
		expect(soto(k.MikataKyoten.x, k.MikataKyoten.z, k.Toride5.x, k.Toride5.z)).toBe(true)
		expect(soto(k.Toride4.x, k.Toride4.z, k.Toride6.x, k.Toride6.z)).toBe(true)
		expect(soto(k.Toride8.x, k.Toride8.z, k.Toride7.x, k.Toride7.z)).toBe(true)
	end
)

test("別のつながりの道どうしが、拠点の外で重なる近道は無い", function()
	expect(MichiShoheki.chikamichiOf(hani)).toEqual({})
end)
