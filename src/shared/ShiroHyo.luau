--!strict
-- 城の見た目（#154）の部品の表の登録簿（#159 の PM判断 2026-12-02）。ステージの定義の城の欄（Stages.luau の shiro）に書いた
-- 名前から、部品の表のモジュールを引く。サーバー（KukakuService）は、ステージ ID と部品の表を直に書かず、区画を作った
-- ステージの定義の名前でここから引いた表を組む（組み立ては Iga2ShinShiroKumitate.luau）。Roblox に依存しない。
--
-- - 部品の表を足すとき: 表のモジュールを src/shared に置き、下の hyo に名前で足し、ステージの定義の shiro にその名前を書く
-- - 表のモジュールは Hyo の欄を持つ（名前・印・版は、プレースに置いた城の印と照らすので、置いた後は変えない）
-- - Stages.luau からはこのモジュールを読まない（Stages は名前の文字列だけを持つ。部品の表をクライアントに読ませない）
-- - 検査（check）は、ステージの定義の名前が登録簿にあること・表の欄がそろうこと・ステージの配置から部品の並びが作れることを見る

local Iga2ShinShiro = require("./Iga2ShinShiro")
local Iga3Shiro = require("./Iga3Shiro")

-- 部品 1 つ（どの部品の表も同じ形。組み立てが Part 1 つにする）
export type Buhin = Iga2ShinShiro.Buhin

-- 組み立て（Iga2ShinShiroKumitate.kumu）が引く欄
export type KumitateHyo = {
	-- 区画の下に置く Folder の名前
	FOLDER: string,
	-- Folder に書く印の Attribute の名前と、その値（版）
	MARK: string,
	VERSION: string,
	-- 上の端がこの高さ以下の部品は平たい物（影を落とさせない）
	HIRATAI: number,
	-- 部品の下の端と上の端の高さ
	takasaOf: (buhin: Buhin) -> (number, number),
}

-- 部品の表のモジュール。組み立ての欄に加えて、部品の数の上限と、配置の構成から部品の並びを作る関数
export type Hyo = {
	FOLDER: string,
	MARK: string,
	VERSION: string,
	HIRATAI: number,
	takasaOf: (buhin: Buhin) -> (number, number),
	-- 部品の数の上限（超えたら組まない）
	BUHIN_MAX: number,
	-- 配置の構成（Haichi.luau の定義）から、表の読む形を作る。読めなければ nil
	koseiOf: (haichi: any) -> any?,
	-- 構成から部品の並びを作る
	buhinOf: (kosei: any) -> { Buhin },
}

local ShiroHyo = {}

-- 名前 → 部品の表のモジュール
local hyo: { [string]: Hyo } = {
	Iga2ShinShiro = Iga2ShinShiro :: any,
	-- 伊賀3 の甲賀の城（#240・#283）
	Iga3Shiro = Iga3Shiro :: any,
}

-- 名前 name の部品の表。名前が無い（ステージの定義に城の欄が無い）か、登録簿に無ければ nil
function ShiroHyo.get(name: string?): Hyo?
	return if name then hyo[name] else nil
end

-- 表 item が Hyo の欄をそろえているか。足りない欄の名前を返す（そろっていれば空）
local function tarinaiOf(item: any): { string }
	local result = {}
	for _, ran in { "FOLDER", "MARK", "VERSION" } do
		if type(item[ran]) ~= "string" or item[ran] == "" then
			table.insert(result, ran)
		end
	end
	for _, ran in { "HIRATAI", "BUHIN_MAX" } do
		if type(item[ran]) ~= "number" then
			table.insert(result, ran)
		end
	end
	for _, ran in { "takasaOf", "koseiOf", "buhinOf" } do
		if type(item[ran]) ~= "function" then
			table.insert(result, ran)
		end
	end
	return result
end

-- ステージの定義の城の欄と登録簿の誤りを、日本語の文で返す。shiroOf はステージ ID → 城の欄の名前（欄を持つステージだけ。
-- Stages.luau の shiro）、haichiOf はステージ ID → 配置の構成（Haichi.luau の定義。無ければ nil）。toroku を渡すと、登録簿の
-- 代わりにその表で確かめる（検査用）
function ShiroHyo.check(
	shiroOf: { [string]: string },
	haichiOf: (stageId: string) -> any?,
	toroku: { [string]: any }?
): { string }
	local problems: { string } = {}
	local p: { [string]: any } = toroku or hyo
	local names = {}
	for name in p do
		table.insert(names, name)
	end
	table.sort(names)
	for _, name in names do
		local tarinai = tarinaiOf(p[name])
		if #tarinai > 0 then
			table.insert(problems, `城の部品の表 {name} に欄 {table.concat(tarinai, "・")} が無い`)
		end
	end
	local stageIds = {}
	for stageId in shiroOf do
		table.insert(stageIds, stageId)
	end
	table.sort(stageIds)
	for _, stageId in stageIds do
		local name = shiroOf[stageId]
		local item = p[name]
		if not item then
			table.insert(
				problems,
				`{stageId} の城の見た目の部品の表 {name} が登録簿（ShiroHyo.luau）に無い`
			)
			continue
		end
		if #tarinaiOf(item) > 0 then
			continue
		end
		local haichi = haichiOf(stageId)
		local kosei = if haichi then item.koseiOf(haichi) else nil
		if not kosei then
			table.insert(
				problems,
				`{stageId} の配置の構成から、城の部品の表 {name} の読む形を作れない`
			)
			continue
		end
		local kazu = #item.buhinOf(kosei)
		if kazu == 0 or kazu > item.BUHIN_MAX then
			table.insert(problems, `{stageId} の城の部品が {kazu}（1 以上、上限 {item.BUHIN_MAX}）`)
		end
	end
	return problems
end

return ShiroHyo
