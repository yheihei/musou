--!strict
local Buki = require("./Buki")
local Config = require("./Config")
local Haichi = require("./Haichi")
local HeiKumi = require("./HeiKumi")
local Motions = require("./Motions")
local Stages = require("./Stages")
local Ugoki = require("./Ugoki")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- 値を固定した決まり（Config.luau の値を調整してもテストが揺れないように）
local PARAMS: HeiKumi.Params = { Utsuri = 0.15, UtsuUtsuri = 0.02, Iri = 0.2, MukiYurumi = 6, KakuKyori = 180 }
-- 撃つ姿と込め直しの姿の長さ（秒）
local UTSU, KOME = 0.5, 3

local function aizuOf(jotai: string, hajime: number, made: number): HeiKumi.Aizu
	return { kumi = "Teppo", jotai = jotai, hajime = hajime, made = made }
end

-- 2 つのコマの姿が近いか。回転は骨ごとに向きの符号を合わせて比べ（q と -q は同じ回転）、腰の位置は koshi の幅で比べる
-- （書き出しの刻みは回転 1/1900、腰の位置 0.01）
local function chikai(a: { number }, b: { number }, haba: number, koshi: number?): boolean
	for hone = 0, #Ugoki.BONES - 1 do
		local i = hone * 4
		local fugo = if a[i + 1] * b[i + 1] + a[i + 2] * b[i + 2] + a[i + 3] * b[i + 3] + a[i + 4] * b[i + 4] < 0
			then -1
			else 1
		for k = 1, 4 do
			if math.abs(a[i + k] - b[i + k] * fugo) > haba then
				return false
			end
		end
	end
	for index = Ugoki.KAITEN + 1, Ugoki.ATAI do
		if math.abs(a[index] - b[index]) > (koshi or 0.011) then
			return false
		end
	end
	return true
end

test(
	"組はどれも 4 つの姿の ID を持ち、ID が 0 の姿には骨の表がある（どちらを流すかは Motions.HeiKumi の 1 か所）",
	function()
		local kazu = 0
		for kumi, hyo in Motions.HeiKumi do
			kazu += 1
			expect(HeiKumi.aruKa(kumi)).toBe(true)
			for _, sugata in HeiKumi.SUGATA do
				local id = hyo[sugata]
				expect(type(id)).toBe("number")
				expect(HeiKumi.idOf(kumi, sugata)).toBe(id)
				if id == 0 then
					expect(HeiKumi.clipOf(kumi, sugata) ~= nil).toBe(true)
				end
			end
			-- 項目は 4 つの姿だけ
			for sugata in hyo do
				expect(table.find(HeiKumi.SUGATA, sugata) ~= nil).toBe(true)
			end
		end
		expect(kazu > 0).toBe(true)
		-- 骨の表と持ち物は、組のあるものだけ
		for kumi in HeiKumi.HYO do
			expect(HeiKumi.aruKa(kumi)).toBe(true)
		end
		for kumi in HeiKumi.BUKI do
			expect(HeiKumi.aruKa(kumi)).toBe(true)
		end
		expect(HeiKumi.aruKa("Nai")).toBe(false)
		expect(HeiKumi.aruKa(nil)).toBe(false)
		expect(HeiKumi.idOf("Nai", "Kamae")).toBe(0)
		expect(HeiKumi.clipOf("Nai", "Kamae")).toBe(nil)
		expect(HeiKumi.clipOf("Teppo", "Nai")).toBe(nil)
	end
)

test(
	"組は部隊のデータ（飛び道具の種類の行の Kumi）で選び、行の Kumi はどれも組にある",
	function()
		expect(Config.Tobidogu.Shurui.Teppo.Kumi).toBe("Teppo")
		for _, shurui in Config.Tobidogu.Shurui do
			if shurui.Kumi ~= nil then
				expect(HeiKumi.aruKa(shurui.Kumi)).toBe(true)
			end
		end
	end
)

test(
	"伊賀1〜3 の配置には飛び道具の欄のある部隊が無い（下人は今までどおり下忍の共通のモーションだけ）",
	function()
		local mita = 0
		for id in Stages.definitions do
			local haichi = Haichi.get(id)
			local prefix = string.sub(id, 1, 4)
			if haichi and (prefix == "Iga1" or prefix == "Iga2" or prefix == "Iga3") then
				mita += 1
				for _, butai in haichi.butai do
					expect(butai.tobidogu).toBe(nil)
				end
			end
		end
		expect(mita >= 3).toBe(true)
		-- 試験用ステージの東の守備は鉄砲隊（確認の場面）
		local shiken = Haichi.get("Test")
		local teki2 = nil
		for _, butai in if shiken then shiken.butai else {} do
			if butai.id == "Teki2" then
				teki2 = butai
			end
		end
		expect(teki2 ~= nil and teki2.tobidogu ~= nil and teki2.tobidogu.shurui == "Teppo").toBe(true)
	end
)

test(
	"持ち物は武器のモデルの ID で、骨の体の右手の握りがある（筒の先が指の向き、上が親指の向き）",
	function()
		for kumi, id in HeiKumi.BUKI do
			expect(HeiKumi.bukiOf(kumi)).toBe(id)
			expect(Buki.isBuki(id)).toBe(true)
			expect(Buki.bukishuOf[id]).toBe(nil)
			local mount = Buki.boneMountOf(id)
			expect(mount ~= nil).toBe(true)
			if mount then
				-- 右・上・前は直交し、右 × 上 = 後ろ（CFrame.fromMatrix の並び）
				expect(vector.dot(mount.migi, mount.ue)).toBeNear(0, 1e-6)
				expect(vector.dot(mount.ue, mount.mae)).toBeNear(0, 1e-6)
				expect(vector.magnitude(vector.cross(mount.migi, mount.ue) + mount.mae)).toBeNear(0, 1e-6)
			end
		end
		expect(HeiKumi.bukiOf("Nai")).toBe(nil)
		local teppo = Buki.boneMountOf("Teppo")
		expect(teppo ~= nil and teppo.mae.y == 1).toBe(true)
	end
)

test(
	"骨の表は、コマの数が長さとコマ数/秒に合い、1 コマが骨 22 本ぶんで、構えだけがくり返す",
	function()
		for _, hyo in HeiKumi.HYO do
			for _, sugata in HeiKumi.SUGATA do
				local clip = hyo[sugata]
				expect(clip ~= nil).toBe(true)
				local kazu = Ugoki.komaKazuOf(clip)
				expect(kazu).toBe(math.round(clip.length * clip.fps) + 1)
				expect(#clip.koshi).toBe(kazu * 3)
				for _, koma in clip.koma do
					expect(#koma).toBe(Ugoki.KAITEN * 2)
				end
				expect(clip.loop).toBe(sugata == HeiKumi.KAMAE)
				-- 回転は長さ 1（どのコマも読める）
				for index = 1, kazu do
					local atai = Ugoki.komaOf(clip, index)
					for hone = 0, #Ugoki.BONES - 1 do
						local i = hone * 4
						local nagasa = math.sqrt(atai[i + 1] ^ 2 + atai[i + 2] ^ 2 + atai[i + 3] ^ 2 + atai[i + 4] ^ 2)
						expect(nagasa).toBeNear(1, 0.01)
					end
				end
			end
		end
	end
)

test(
	"鉄砲の組の姿はつながる: 構え → 狙う → 撃つ → 込め直し → 構え の継ぎ目で同じ姿、構えの始めと終わりも同じ",
	function()
		local hyo = HeiKumi.HYO.Teppo
		local kamae, nerai, utsu, kome = hyo.Kamae, hyo.Nerai, hyo.Utsu, hyo.Komenaoshi
		local function owari(clip: Ugoki.Clip): { number }
			return Ugoki.komaOf(clip, Ugoki.komaKazuOf(clip))
		end
		local haba = 0.004
		expect(chikai(Ugoki.komaOf(kamae, 1), owari(kamae), haba)).toBe(true)
		expect(chikai(Ugoki.komaOf(nerai, 1), Ugoki.komaOf(kamae, 1), haba)).toBe(true)
		expect(chikai(Ugoki.komaOf(utsu, 1), owari(nerai), haba)).toBe(true)
		expect(chikai(Ugoki.komaOf(kome, 1), owari(utsu), haba)).toBe(true)
		expect(chikai(owari(kome), Ugoki.komaOf(kamae, 1), haba)).toBe(true)
		-- 狙う姿と構えは違う姿（上げた鉄砲）
		expect(chikai(owari(nerai), Ugoki.komaOf(kamae, 1), 0.05, 1)).toBe(false)
	end
)

test(
	"姿の長さは撃ち方の秒に収まる: 狙う姿は狙う秒の内に上げ終わり、撃つ姿は込め直しの秒より短い",
	function()
		local teppo = Config.Tobidogu.Shurui.Teppo
		local hyo = HeiKumi.HYO.Teppo
		expect(hyo.Nerai.length <= teppo.Nerai).toBe(true)
		expect(hyo.Utsu.length < teppo.Komenaoshi).toBe(true)
		-- 撃つ姿は合図の時刻（撃つ時刻）に始まる
		expect(hyo.Utsu.utsu).toBe(0)
		expect(HeiKumi.nagasaOf("Teppo", "Utsu")).toBe(hyo.Utsu.length)
		expect(HeiKumi.nagasaOf("Teppo", "Nai")).toBe(0)
		expect(HeiKumi.nagasaOf("Nai", "Utsu")).toBe(0)
		-- 込め直しの姿は、撃つ姿の後の残り（3 秒）を等速に近い速さで流せる長さ
		expect(hyo.Komenaoshi.length).toBeNear(teppo.Komenaoshi - hyo.Utsu.length, 0.5)
	end
)

test("待つ・乱れは構え。構えの秒は時刻そのまま（くり返す）", function()
	local sugata, t = HeiKumi.sugataOf(aizuOf("Machi", 100, 0), 123.4, UTSU, KOME)
	expect(sugata).toBe("Kamae")
	expect(t).toBe(123.4)
	sugata, t = HeiKumi.sugataOf(aizuOf("Midare", 100, 120), 105, UTSU, KOME)
	expect(sugata).toBe("Kamae")
	expect(t).toBe(105)
	-- 知らない様子も構え
	sugata = HeiKumi.sugataOf(aizuOf("Nai", 100, 120), 105, UTSU, KOME)
	expect(sugata).toBe("Kamae")
end)

test(
	"狙う間は狙う姿で、撃つ時刻を過ぎたら次の合図を待たずに撃つ姿。撃つ姿が終わっても合図が無ければ構え",
	function()
		local aizu = aizuOf("Nerai", 100, 101.2)
		local sugata, t = HeiKumi.sugataOf(aizu, 100, UTSU, KOME)
		expect(sugata).toBe("Nerai")
		expect(t).toBe(0)
		sugata, t = HeiKumi.sugataOf(aizu, 100.9, UTSU, KOME)
		expect(sugata).toBe("Nerai")
		expect(t).toBeNear(0.9, 1e-6)
		-- 合図が届く前の時刻でも 0 から
		sugata, t = HeiKumi.sugataOf(aizu, 99.5, UTSU, KOME)
		expect(sugata).toBe("Nerai")
		expect(t).toBe(0)
		sugata, t = HeiKumi.sugataOf(aizu, 101.2, UTSU, KOME)
		expect(sugata).toBe("Utsu")
		expect(t).toBeNear(0, 1e-6)
		sugata, t = HeiKumi.sugataOf(aizu, 101.5, UTSU, KOME)
		expect(sugata).toBe("Utsu")
		expect(t).toBeNear(0.3, 1e-6)
		sugata = HeiKumi.sugataOf(aizu, 101.8, UTSU, KOME)
		expect(sugata).toBe("Kamae")
	end
)

test(
	"込め直しは、始めの撃つ姿の後、残りの秒に合わせて込め直しの姿を伸び縮みさせる（撃つ時刻から続けて流れる）",
	function()
		-- 込め直し 3.5 秒: 撃つ姿 0.5 秒の後の 3 秒に、長さ 3 の姿を等速で
		local aizu = aizuOf("Komenaoshi", 101.2, 104.7)
		local sugata, t = HeiKumi.sugataOf(aizu, 101.5, UTSU, KOME)
		expect(sugata).toBe("Utsu")
		expect(t).toBeNear(0.3, 1e-6)
		sugata, t = HeiKumi.sugataOf(aizu, 101.7, UTSU, KOME)
		expect(sugata).toBe("Komenaoshi")
		expect(t).toBeNear(0, 1e-6)
		sugata, t = HeiKumi.sugataOf(aizu, 103.2, UTSU, KOME)
		expect(sugata).toBe("Komenaoshi")
		expect(t).toBeNear(1.5, 1e-6)
		-- 終わる時刻を過ぎても終わりの姿のまま（次の合図まで）
		sugata, t = HeiKumi.sugataOf(aizu, 106, UTSU, KOME)
		expect(sugata).toBe("Komenaoshi")
		expect(t).toBe(KOME)
		-- 込め直し 6 秒（火薬蔵を落とした倍率）: 残り 5.5 秒に同じ姿を伸ばす
		local nagai = aizuOf("Komenaoshi", 200, 206)
		sugata, t = HeiKumi.sugataOf(nagai, 203.25, UTSU, KOME)
		expect(sugata).toBe("Komenaoshi")
		expect(t).toBeNear(1.5, 1e-6)
		-- 撃つ姿より短い込め直しは、撃つ姿の後は構え
		local mijikai = aizuOf("Komenaoshi", 300, 300.4)
		sugata = HeiKumi.sugataOf(mijikai, 300.2, UTSU, KOME)
		expect(sugata).toBe("Utsu")
		sugata = HeiKumi.sugataOf(mijikai, 300.6, UTSU, KOME)
		expect(sugata).toBe("Kamae")
	end
)

test(
	"狙う合図の撃つ姿と、込め直しの合図の撃つ姿は同じ時刻から数える（合図が替わっても飛ばない）",
	function()
		-- サーバーは、込め直しの始まりを撃つ時刻（狙う様子の終わる時刻）で書く
		local nerai = aizuOf("Nerai", 100, 101.2)
		local kome = aizuOf("Komenaoshi", 101.2, 104.7)
		local s1, t1 = HeiKumi.sugataOf(nerai, 101.3, UTSU, KOME)
		local s2, t2 = HeiKumi.sugataOf(kome, 101.3, UTSU, KOME)
		expect(s1).toBe("Utsu")
		expect(s2).toBe("Utsu")
		expect(t1).toBeNear(t2, 1e-6)
	end
)

test("姿へ移る秒は、撃つ姿だけ短い。重みは移る秒で 0 から 1 へ", function()
	expect(HeiKumi.utsuriOf("Utsu", PARAMS)).toBe(0.02)
	expect(HeiKumi.utsuriOf("Kamae", PARAMS)).toBe(0.15)
	expect(HeiKumi.utsuriOf("Nerai", PARAMS)).toBe(0.15)
	expect(HeiKumi.utsuriOf("Komenaoshi", PARAMS)).toBe(0.15)
	expect(HeiKumi.utsuriOf("Utsu") < HeiKumi.utsuriOf("Nerai")).toBe(true)
	expect(HeiKumi.utsuriOmomi(0, 0.15)).toBe(0)
	expect(HeiKumi.utsuriOmomi(0.075, 0.15)).toBeNear(0.5, 1e-6)
	expect(HeiKumi.utsuriOmomi(1, 0.15)).toBe(1)
	expect(HeiKumi.utsuriOmomi(-1, 0.15)).toBe(0)
	expect(HeiKumi.utsuriOmomi(0, 0)).toBe(1)
end)

test(
	"合図の文字列は部隊 ID の順に並び、読むと同じ中身に戻る。同じ中身なら番号のほかは同じ",
	function()
		local aizu: { [string]: HeiKumi.Aizu } = {
			Teki2 = aizuOf("Nerai", 1765170000.12, 1765170001.32),
			Teki1 = aizuOf("Machi", 1765170000, 0),
			["Saihen:Teki2:1"] = aizuOf("Komenaoshi", 10.5, 14),
		}
		local text = HeiKumi.aizuTextOf(7, aizu)
		expect(text).toBe(
			"7|Saihen:Teki2:1,Teppo,Komenaoshi,10.50,14.00;Teki1,Teppo,Machi,1765170000.00,0.00;"
				.. "Teki2,Teppo,Nerai,1765170000.12,1765170001.32"
		)
		expect(HeiKumi.aizuOf(text)).toEqual(aizu)
		expect(string.sub(HeiKumi.aizuTextOf(8, aizu), 2)).toBe(string.sub(text, 2))
		expect(HeiKumi.aizuTextOf(1, {})).toBe("1|")
		expect(HeiKumi.aizuOf("1|")).toEqual({})
	end
)

test(
	"区切りの文字を含む部隊 ID・知らない様子・数でない時刻は書かず、読めない組は飛ばす",
	function()
		local text = HeiKumi.aizuTextOf(1, {
			["A,B"] = aizuOf("Machi", 1, 2),
			["A;B"] = aizuOf("Machi", 1, 2),
			["A|B"] = aizuOf("Machi", 1, 2),
			Hen = aizuOf("Nai", 1, 2),
			Nan = aizuOf("Machi", 0 / 0, 2),
			Yoi = aizuOf("Midare", 1, 2),
		})
		expect(text).toBe("1|Yoi,Teppo,Midare,1.00,2.00")
		expect(HeiKumi.aizuOf("3|Yoi,Teppo,Midare,1.00,2.00;Kake,Teppo,Machi,1;X,Teppo,Nai,1,2;Y,Teppo,Machi,a,2")).toEqual({
			Yoi = aizuOf("Midare", 1, 2),
		})
		expect(HeiKumi.aizuOf(nil)).toEqual({})
		expect(HeiKumi.aizuOf(12)).toEqual({})
		expect(HeiKumi.aizuOf("Teki2,Teppo,Machi,1,2")).toEqual({})
	end
)
