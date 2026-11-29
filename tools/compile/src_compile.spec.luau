--!strict
-- src の下の全 .luau を Luau のコンパイラに通す（#159 の PM判断 do 1）。Studio で動いていても、1 つの関数（ファイルの
-- 最上位も 1 つの関数）のローカルが上限 200 を超えると「Out of local registers」でコンパイルできない。
-- stylua・selene・rojo build はこれを見ないので、ここで確かめる。設定は最適化 1・デバッグ情報 1
-- （最適化 0・デバッグ情報 2 では数値や文字列の定数もローカルに数えるので、もっと早く上限に届く）
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local ROOT = "src"

local function collect(dir: string, found: { string })
	for _, name in fs.readDir(dir) do
		local path = `{dir}/{name}`
		if fs.isDir(path) then
			collect(path, found)
		elseif string.match(name, "%.luau$") then
			table.insert(found, path)
		end
	end
end

test("src の全 .luau がコンパイルできる（ローカルの上限 200 を含む）", function()
	local paths: { string } = {}
	collect(ROOT, paths)
	table.sort(paths)
	-- 1 つも見つからないなら、場所が変わっている（何も確かめずに通さない）
	expect(#paths > 0).toBe(true)
	local ng: { string } = {}
	for _, path in paths do
		local ok, err = pcall(luau.compile, fs.readFile(path), { optimizationLevel = 1, debugLevel = 1 })
		if not ok then
			-- エラーの 1 行目が理由（後ろはスタックトレース）
			local riyu = string.match(tostring(err), "^[^\n]*") or tostring(err)
			table.insert(ng, `{path}: {riyu}`)
		end
	end
	if #ng > 0 then
		error(`コンパイルできないファイルが {#ng} 件（{#paths} 件中）\n{table.concat(ng, "\n")}`)
	end
end)
