--!strict
-- サーバーが作る効果の台（Beam・粒・光の Attachment を付ける見えない部品）を、世界の原点に置かない（#449。前例 #428）。
-- 伊賀1〜4 の区画は原点から 4000 以上離れていて、原点の台は StreamingEnabled の読み込みの外になり、台ごとクライアントへ
-- 届かず何も出ない。src/server と src/shared のソースに、部品を原点に置く書き方が入っていないかを、文字で見張る。
-- 台は Vfx.luau の daiWoOku（効果の出る所に向きなしで置く）を通す。
-- 見張れないもの: 位置を一度も書かずに置いた部品（Instance.new の既定の位置は原点）。新しい台は daiWoOku で作る。
-- クライアントだけで作る台（KisekiController・JakutaiController など）は端末の中にあり、読み込みに関わらず出るので見ない
local fs = require("@lune/fs")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local ROOTS = { "src/server", "src/shared" }
local SERVER = "src/server"
-- 効果の台の共通の口
local VFX = "src/server/Combat/Vfx.luau"

local function collect(dir: string, found: { string })
	for _, name in fs.readDir(dir) do
		local path = `{dir}/{name}`
		if fs.isDir(path) then
			collect(path, found)
		elseif string.match(name, "%.luau$") and not string.match(name, "%.spec%.luau$") then
			table.insert(found, path)
		end
	end
end

-- コメントの行を除いたソース（説明の文に書いた名前は数えない）
local function codeOf(source: string): string
	local lines: { string } = {}
	for line in string.gmatch(source, "[^\n]*") do
		if not string.match(line, "^%s*%-%-") then
			table.insert(lines, line)
		end
	end
	return table.concat(lines, "\n")
end

local function files(roots: { string }): { string }
	local paths: { string } = {}
	for _, root in roots do
		collect(root, paths)
	end
	table.sort(paths)
	return paths
end

-- 部品（とモデル）を世界の原点に置く書き方
local GENTEN: { string } = {
	"%.CFrame%s*=%s*CFrame%.identity",
	"%.CFrame%s*=%s*CFrame%.new%(%s*%)",
	"%.CFrame%s*=%s*CFrame%.new%(%s*0%s*,%s*0%s*,%s*0%s*%)",
	"%.Position%s*=%s*Vector3%.zero",
	"%.Position%s*=%s*Vector3%.new%(%s*%)",
	"%.Position%s*=%s*Vector3%.new%(%s*0%s*,%s*0%s*,%s*0%s*%)",
	"PivotTo%(%s*CFrame%.identity%s*%)",
	"PivotTo%(%s*CFrame%.new%(%s*%)%s*%)",
}

local function gentenOf(code: string): { string }
	local found: { string } = {}
	for _, pattern in GENTEN do
		local at = string.match(code, `[%w_%.]*{pattern}`)
		if at then
			table.insert(found, at)
		end
	end
	return found
end

test(
	"見張りの形が、前の爪痕の台（世界の原点）を見つける（#428 の直す前の書き方）",
	function()
		local mae = 'local dai = Instance.new("Part")\n\tdai.CFrame = CFrame.identity\n\tdai.Parent = model'
		expect(#gentenOf(codeOf(mae))).toBe(1)
		expect(#gentenOf(codeOf("model:PivotTo(CFrame.new())"))).toBe(1)
		expect(#gentenOf(codeOf("part.Position = Vector3.new(0, 0, 0)"))).toBe(1)
		-- 説明の行と、効果の出る所に置く書き方は数えない
		expect(#gentenOf(codeOf("\t-- dai.CFrame = CFrame.identity"))).toBe(0)
		expect(#gentenOf(codeOf("dai.CFrame = CFrame.new(ichi)"))).toBe(0)
		expect(#gentenOf(codeOf("kata.Transform = kata.Transform:Lerp(CFrame.identity, omomi)"))).toBe(0)
	end
)

test("サーバーと共有のソースで、部品を世界の原点に置かない（#449）", function()
	local paths = files(ROOTS)
	-- 1 つも見つからないなら、場所が変わっている（何も確かめずに通さない）
	expect(#paths > 0).toBe(true)
	local ng: { string } = {}
	for _, path in paths do
		for _, at in gentenOf(codeOf(fs.readFile(path))) do
			table.insert(ng, `{path}: {at}`)
		end
	end
	if #ng > 0 then
		error(
			`効果の台は効果の出る所に置く（Vfx.luau の daiWoOku。原点だと遠い区画でクライアントへ届かない。#449）\n{table.concat(
				ng,
				"\n"
			)}`
		)
	end
end)

-- サーバーで Attachment・Beam・粒・光を作ってよいファイル。新しく足すときは、台を効果の出る所（daiWoOku）か体に付ける
local KOUKA_YOI: { [string]: boolean } = {
	[VFX] = true,
	-- 押し出しの拘束（体の root に付ける）
	["src/server/Combat/Push.luau"] = true,
	-- 体の飾り（骨に付ける）
	["src/server/Services/KaradaService.luau"] = true,
}
local KOUKA_KURASU = { "Attachment", "Beam", "ParticleEmitter", "PointLight", "SpotLight", "SurfaceLight", "Trail" }

test(
	"サーバーで効果の Attachment・Beam・粒・光を作るのは決まったファイルだけ（#449）",
	function()
		local paths = files({ SERVER })
		expect(#paths > 0).toBe(true)
		local ng: { string } = {}
		for _, path in paths do
			if not KOUKA_YOI[path] then
				local code = codeOf(fs.readFile(path))
				for _, kurasu in KOUKA_KURASU do
					if string.find(code, `Instance.new("{kurasu}")`, 1, true) then
						table.insert(ng, `{path}: {kurasu}`)
					end
				end
			end
		end
		if #ng > 0 then
			error(
				`サーバーの効果は Vfx.luau に置き、台は daiWoOku で効果の出る所に作る（#449）\n{table.concat(
					ng,
					"\n"
				)}`
			)
		end
	end
)

test("効果の台（Dai）は Vfx.luau の daiWoOku だけが作る（#449）", function()
	local ng: { string } = {}
	for _, path in files({ SERVER }) do
		local code = codeOf(fs.readFile(path))
		local _, kazu = string.gsub(code, 'Name%s*=%s*"Dai"', "")
		if kazu > 0 and path ~= VFX then
			table.insert(ng, path)
		end
	end
	if #ng > 0 then
		error(`効果の台は Vfx.luau の daiWoOku で作る（#449）\n{table.concat(ng, "\n")}`)
	end
	local vfx = codeOf(fs.readFile(VFX))
	local _, dai = string.gsub(vfx, 'Name%s*=%s*"Dai"', "")
	expect(dai).toBe(1)
	-- 口の中で、台を ichi（効果の出る所）に置く
	local kuchi = string.match(vfx, "local function daiWoOku%(.-\nend")
	expect(kuchi ~= nil).toBe(true)
	expect(string.find(kuchi :: string, 'Name = "Dai"', 1, true) ~= nil).toBe(true)
	expect(string.find(kuchi :: string, "dai.CFrame = CFrame.new(ichi)", 1, true) ~= nil).toBe(true)
	-- 爪痕と鋭い炸裂（#428）が口を通す
	local _, yobi = string.gsub(vfx, "daiWoOku%(model, position%)", "")
	expect(yobi >= 2).toBe(true)
end)
