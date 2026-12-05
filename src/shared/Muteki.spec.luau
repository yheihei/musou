--!strict
local Muteki = require("./Muteki")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

test("どれか 1 つでも理由が残っていれば無敵。全部切れたら無敵でない", function()
	local jotai: Muteki.Jotai = {}
	expect(Muteki.ka(jotai, 0)).toBe(false)
	expect(Muteki.ka(nil, 0)).toBe(false)
	Muteki.kakeru(jotai, "Kyoteki", 70)
	Muteki.kakeru(jotai, "Musou", 35)
	expect(Muteki.ka(jotai, 30)).toBe(true)
	expect(Muteki.riyuOf(jotai, 30)).toEqual({ "Kyoteki", "Musou" })
	-- 無双の期限が切れても、強敵の理由が残る
	expect(Muteki.ka(jotai, 35)).toBe(true)
	expect(Muteki.riyuOf(jotai, 35)).toEqual({ "Kyoteki" })
	expect(Muteki.ka(jotai, 69.9)).toBe(true)
	-- 期限ちょうどで切れる（前の「この時刻まで」と同じ）
	expect(Muteki.ka(jotai, 70)).toBe(false)
	expect(Muteki.riyuOf(jotai, 70)).toEqual({})
	expect(Muteki.riyuOf(nil, 0)).toEqual({})
end)

test(
	"強敵の無敵の間に無双を出し終えても無敵のまま（#310。前は無双の終わりが強敵の無敵まで外した）",
	function()
		local jotai: Muteki.Jotai = {}
		-- 現れた時に強敵の理由で 70 秒
		Muteki.kakeru(jotai, "Kyoteki", 70)
		-- 30 秒に無双を出す（判定の終わりは 34 秒）。強敵の期限を短い値で上書きしない
		Muteki.kakeru(jotai, "Musou", 34)
		expect(jotai.Kyoteki).toBe(70)
		expect(Muteki.ka(jotai, 33)).toBe(true)
		-- 無双をやめた・終えた時に、無双の理由だけ外す
		Muteki.kakeru(jotai, "Musou", nil)
		expect(jotai.Kyoteki).toBe(70)
		for t = 34, 69 do
			expect(Muteki.ka(jotai, t)).toBe(true)
		end
		-- 2 回目の無双でも同じ
		Muteki.kakeru(jotai, "Musou", 55)
		Muteki.kakeru(jotai, "Musou", nil)
		expect(Muteki.ka(jotai, 56)).toBe(true)
	end
)

test(
	"強敵の秒が尽きたら外れる。強敵の理由を外したら、その場で外れる（無双の途中なら無双の終わりまで残る）",
	function()
		local jotai: Muteki.Jotai = {}
		Muteki.kakeru(jotai, "Kyoteki", 70)
		expect(Muteki.ka(jotai, 70)).toBe(false)
		-- 切れない期限（段が済むまで倒せない行）は、外すまでずっと無敵
		Muteki.kakeru(jotai, "Kyoteki", math.huge)
		expect(Muteki.ka(jotai, 1e9)).toBe(true)
		Muteki.kakeru(jotai, "Kyoteki", nil)
		expect(Muteki.ka(jotai, 0)).toBe(false)
		-- 無双の途中に倒せるようになった: 強敵の理由だけ外れ、無双の判定の終わりまでは無敵
		Muteki.kakeru(jotai, "Kyoteki", math.huge)
		Muteki.kakeru(jotai, "Musou", 104)
		Muteki.kakeru(jotai, "Kyoteki", nil)
		expect(Muteki.ka(jotai, 103)).toBe(true)
		expect(Muteki.ka(jotai, 104)).toBe(false)
	end
)

test("無双だけの将は今までどおり: 判定の終わりまで無敵で、やめたら外れる", function()
	local jotai: Muteki.Jotai = {}
	Muteki.kakeru(jotai, "Musou", 12)
	expect(Muteki.ka(jotai, 11.9)).toBe(true)
	expect(Muteki.ka(jotai, 12)).toBe(false)
	-- のけぞりなどで型をやめた時は、期限の前でも外れる
	Muteki.kakeru(jotai, "Musou", 20)
	expect(Muteki.ka(jotai, 15)).toBe(true)
	Muteki.kakeru(jotai, "Musou", nil)
	expect(Muteki.ka(jotai, 15)).toBe(false)
	expect(next(jotai)).toBe(nil)
	-- 掛けていない理由を外しても何も起きない
	Muteki.kakeru(jotai, "Kyoteki", nil)
	expect(Muteki.ka(jotai, 0)).toBe(false)
end)

test("将の無敵を書く所は、どこも理由を付けて JoninService.setMuteki を呼ぶ", function()
	local fs = require("@lune/fs")
	expect(Muteki.riyuList).toEqual({ "Musou", "Kyoteki" })
	local kazu: { [string]: number } = {}
	local function miru(path: string)
		for _, name in fs.readDir(path) do
			local full = `{path}/{name}`
			if fs.isDir(full) then
				miru(full)
			elseif string.match(name, "%.luau$") then
				local source = fs.readFile(full)
				-- 定義（function JoninService.setMuteki(…)）は除き、呼ぶ所だけを見る
				local yobu = string.gsub(source, "function JoninService%.setMuteki", "")
				for hikisu in string.gmatch(yobu, "JoninService%.setMuteki(%b())") do
					-- 2 つ目の引数は理由の文字列
					local riyu = string.match(hikisu, '^%([^,]+,%s*"(%a+)"')
					expect(riyu ~= nil).toBe(true)
					expect(table.find(Muteki.riyuList, riyu :: string) ~= nil).toBe(true)
					kazu[riyu :: string] = (kazu[riyu :: string] or 0) + 1
				end
			end
		end
	end
	miru("src/server")
	-- 無双は出す時と、やめた時。強敵は現れた時と、倒せるようになった時・去る時・撃破で終えた時
	expect(kazu.Musou).toBe(2)
	expect(kazu.Kyoteki).toBe(4)
	-- 無双の終わりは無双の理由だけを外す
	local kotai = fs.readFile("src/server/Services/JoninKotaiService.luau")
	expect(string.find(kotai, 'JoninService.setMuteki(kotai.id, "Musou", nil)', 1, true) ~= nil).toBe(true)
	expect(string.find(kotai, 'JoninService.setMuteki(kotai.id, "Musou", run.taeruMade)', 1, true) ~= nil).toBe(true)
end)
