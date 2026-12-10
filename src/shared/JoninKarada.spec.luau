--!strict
local Characters = require("./Characters")
local Config = require("./Config")
local JoninKarada = require("./JoninKarada")
local Karada = require("./Karada")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

test(
	"雛形の鍵は、R15 の仮の見た目なら軍とキャラクター ID、骨の体なら組んだ体の型紙の ID を足す",
	function()
		expect(JoninKarada.templateKeyOf("Tekigun", "ShikenJonin1", nil)).toBe("Tekigun/ShikenJonin1")
		expect(JoninKarada.templateKeyOf("Mikatagun", "Hayate", "Jin")).toBe("Mikatagun/Hayate:Jin")
		-- 代役を外す（R15）・替える（別の型紙）・自分の型紙を足す、のどれでも前の雛形と鍵が重ならない
		local keys = {
			JoninKarada.templateKeyOf("Mikatagun", "Hayate", nil),
			JoninKarada.templateKeyOf("Mikatagun", "Hayate", "Jin"),
			JoninKarada.templateKeyOf("Mikatagun", "Hayate", "Hayate"),
			JoninKarada.templateKeyOf("Tekigun", "Hayate", "Jin"),
		}
		local seen = {}
		for _, key in keys do
			expect(seen[key]).toBe(nil)
			seen[key] = true
		end
	end
)

test("寝姿は決めた型紙だけ値を持ち、ほかの型紙と R15 の体は既定のまま", function()
	for _, karada in { "Karma", "Aun", "Atoza", "Hayate", "GeninIga", "GeninFuma" } do
		local takasa, katamuki = JoninKarada.neOf(karada)
		-- 今までの高さ 1 より低く、地面に沈めない。頭の側が下がる小さな傾き
		expect((takasa :: number) > 0.3 and (takasa :: number) < 1).toBe(true)
		expect((katamuki :: number) > 0 and (katamuki :: number) < 15).toBe(true)
	end
	-- 伊賀3 の甲賀の敵将 5 人（#286）。型紙があり、体の軸の回る所が肩の近くなので傾きは 0 か、脚を下げる小さな負の値
	for _, karada in { "KariOto", "KariUka", "KariOen", "Konga", "Izuna" } do
		local t, k = JoninKarada.neOf(karada)
		expect(`{karada} {(t :: number) > 0.3 and (t :: number) < 1}`).toBe(`{karada} true`)
		expect(`{karada} {(k :: number) >= -5 and (k :: number) <= 0}`).toBe(`{karada} true`)
		expect(testkit.readFile(`assets/karada/{karada}.rbxmx`) ~= nil).toBe(true)
	end
	local takasa, katamuki = JoninKarada.neOf("Jin")
	expect(takasa).toBe(nil)
	expect(katamuki).toBe(nil)
	takasa, katamuki = JoninKarada.neOf(nil)
	expect(takasa).toBe(nil)
	expect(katamuki).toBe(nil)
end)

test(
	"姿勢の遷移の高さは両端で向きに合い、倒れるときは遅く、起きるときは早く進む",
	function()
		for _, kudari in { true, false } do
			expect(JoninKarada.seniTakasaOf(0, kudari)).toBe(0)
			expect(JoninKarada.seniTakasaOf(1, kudari)).toBe(1)
			expect(JoninKarada.seniTakasaOf(-1, kudari)).toBe(0)
			expect(JoninKarada.seniTakasaOf(2, kudari)).toBe(1)
		end
		expect(JoninKarada.seniTakasaOf(0.5, true) < 0.5).toBe(true)
		expect(JoninKarada.seniTakasaOf(0.5, false) > 0.5).toBe(true)
	end
)

test("骨の体の個体は、反応の外の生きた体だけ速さで待機と走りを選ぶ", function()
	-- 閾値 0.75、止まってから 0.3 秒で待機
	expect(JoninKarada.idoOf(nil, nil, true, 12, 0, 0.75, 0.3)).toBe("Run")
	expect(JoninKarada.idoOf(nil, nil, true, 0, 0, 0.75, 0.3)).toBe("Idle")
	-- 走りは、止まってから IdleDelay 秒たつまで続ける（下忍の個体と同じ）
	expect(JoninKarada.idoOf("Run", nil, true, 0, 0.1, 0.75, 0.3)).toBe("Run")
	expect(JoninKarada.idoOf("Run", nil, true, 0, 0.3, 0.75, 0.3)).toBe("Idle")
end)

test("反応の最中と倒れた骨の体は、型紙の姿にせず待機のまま", function()
	for _, kind in { "Flinch", "Air", "Down", "GetUp" } do
		expect(JoninKarada.idoOf("Run", kind, true, 20, 0, 0.75, 0.3)).toBe("Idle")
	end
	expect(JoninKarada.idoOf("Run", nil, false, 20, 0, 0.75, 0.3)).toBe("Idle")
	expect(JoninKarada.idoOf(nil, "Down", false, 0, 0, 0.75, 0.3)).toBe("Idle")
end)

test(
	"型の最中と反応の最中は、水平の速さを 0 へ寄せる（止まるときに滑らない）",
	function()
		local x, z = JoninKarada.yoseSakiOf(1, 0, 16, true, 10, 0, 0.5)
		expect(x).toBe(0)
		expect(z).toBe(0)
	end
)

test("MoveDirection があれば、その向きの歩く速さへ寄せる", function()
	local x, z = JoninKarada.yoseSakiOf(0.6, -0.8, 10, false, 10, 0, 0.5)
	expect(x).toBe(6)
	expect(z).toBe(-8)
end)

test(
	"MoveDirection が無ければ（MoveTo で歩く個体）、向かう先の向きの歩く速さへ寄せ、着いた体は 0 へ寄せる",
	function()
		local x, z = JoninKarada.yoseSakiOf(0, 0, 16, false, 0.3, -0.4, 0.5)
		expect(x).toBe(0)
		expect(z).toBe(0)
		local fx, fz = JoninKarada.yoseSakiOf(0, 0, 10, false, 6, -8, 0.5)
		expect(fx).toBe(6)
		expect(fz).toBe(-8)
	end
)

-- 個体を出すサービスの書き方を読んで確かめる（Roblox の API を使うので require しない）
local function readSource(path: string): string
	local source = testkit.readFile(path)
	if not source then
		error(`{path} を読めない`)
	end
	return source
end

test(
	"上忍と首領の個体は、組み終えた骨の体を待たずに引き、写しに名札と武器を付けて雛形にする（#143）",
	function()
		local kotai = readSource("src/server/Services/JoninKotaiService.luau")
		-- 組むのを待たない（待つと出し入れが止まる）
		expect(string.find(kotai, "KaradaService.readyBodyOf(id)", 1, true) ~= nil).toBe(true)
		expect(string.find(kotai, "KaradaService.bodyOf(", 1, true)).toBe(nil)
		-- 雛形の鍵に組んだ体を足す（代役を替えるか外したら、次に出す個体から別の雛形）
		expect(
			string.find(kotai, "JoninKarada.templateKeyOf(gun, id, if body then body.Name else nil)", 1, true) ~= nil
		).toBe(true)
		-- 骨の体には ApplyDescription を当てない（HipHeight を書き換える）。名札と武器は付ける
		expect(string.find(kotai, "ApplyDescription(", 1, true)).toBe(nil)
		expect(string.find(kotai, "Appearance.attachNameTag(model, id)", 1, true) ~= nil).toBe(true)
		expect(string.find(kotai, "Appearance.attachBuki(model, id)", 1, true) ~= nil).toBe(true)
		-- 立っているところで倒れた骨の体は寝かせる（そのままだと HipHeight だけ地面へ沈む）
		expect(string.find(kotai, "Hanno.nekasu(kotai.body", 1, true) ~= nil).toBe(true)
		-- 待機と移動と歩きの寄せは物理を進める前
		expect(string.find(kotai, "RunService.PreSimulation:Connect(", 1, true) ~= nil).toBe(true)

		local hanno = readSource("src/server/Combat/Hanno.luau")
		expect(string.find(hanno, "function Hanno.nekasu(body: Body, now: number)", 1, true) ~= nil).toBe(true)
	end
)

test(
	"試験の上忍と首領は、軍の下忍の型紙を借りる。ほかのキャラクターは借りない（#143）",
	function()
		local count = 0
		for id, character in Characters.definitions do
			-- 本番の体がまだ無い仮の役（kari。#159）も借りる
			if character.shiken or character.kari then
				count += 1
				-- 仮の役は、自分のクランの行があればその下忍の型紙（甲賀の仮の将は甲賀の下忍。#159 の伊賀3）。試験の上忍と、
				-- 行の無いクランの仮の役は、今までどおり軍の下忍の型紙
				local clan = if character.kari then Config.Appearance.KariKaradaClan[character.clan] else nil
				expect(JoninKarada.kariKaradaOf(id, "Tekigun")).toBe(clan or "GeninFuma")
				expect(JoninKarada.kariKaradaOf(id, "Mikatagun")).toBe(clan or "GeninIga")
				if character.clan ~= "Koga" and character.clan ~= "Saika" then
					expect(clan).toBe(nil)
				end
			else
				expect(JoninKarada.kariKaradaOf(id, "Tekigun")).toBe(nil)
				expect(JoninKarada.kariKaradaOf(id, "Mikatagun")).toBe(nil)
			end
		end
		expect(count > 0).toBe(true)
		expect(JoninKarada.kariKaradaOf("Nobody", "Tekigun")).toBe(nil)
		-- 甲賀の仮の将は、どちらの軍に付いても甲賀の下忍の型紙を借り、借りた下忍の体は今までどおり大きくする
		-- 雑賀の仮の将（伊賀4 の敵将と鉄砲頭。#399）は雑賀の下忍の型紙
		expect(Config.Appearance.KariKaradaClan).toEqual({ Koga = "GeninKoga", Saika = "GeninSaika" })
		for _, id in { "KariMagoichi", "KariBenten", "KariTeppo1" } do
			expect(JoninKarada.kariKaradaOf(id, "Tekigun")).toBe("GeninSaika")
			expect(JoninKarada.scaleOf(id, "GeninSaika")).toBe(Config.Appearance.ShikenKaradaScale)
		end
		expect(JoninKarada.neOf("GeninSaika")).toBe(JoninKarada.neOf("GeninFuma"))
		for _, id in { "KariOto", "KariUka", "KariKogaBan1", "KariGanziJo" } do
			expect(JoninKarada.kariKaradaOf(id, "Tekigun")).toBe("GeninKoga")
			expect(JoninKarada.scaleOf(id, "GeninKoga")).toBe(Config.Appearance.ShikenKaradaScale)
		end
		expect(JoninKarada.scaleOf("KariGanziJo", "Ganzi")).toBe(1)
		expect(JoninKarada.neOf("GeninKoga")).toBe(JoninKarada.neOf("GeninFuma"))
		-- カルマとアウンとアトザは自分の型紙の体で、大きくしない（#143）
		for _, id in { "Karma", "Aun", "Atoza" } do
			expect(JoninKarada.kariKaradaOf(id, "Tekigun")).toBe(nil)
			expect(JoninKarada.scaleOf(id)).toBe(1)
			expect(testkit.readFile(`assets/karada/{id}.rbxmx`) ~= nil).toBe(true)
		end
	end
)

test("借りる型紙は assets/karada にある（#143）", function()
	for _, id in Config.Appearance.KariKaradaClan do
		expect(testkit.readFile(`assets/karada/{id}.rbxmx`) ~= nil).toBe(true)
	end
	for _, id in Config.Appearance.ShikenKarada do
		expect(testkit.readFile(`assets/karada/{id}.rbxmx`) ~= nil).toBe(true)
	end
end)

test(
	"見た目を大きくするのは下忍の型紙を借りるキャラクターだけで、目安の 1.15〜1.25 の中（#143）",
	function()
		for id, character in Characters.definitions do
			local scale = JoninKarada.scaleOf(id)
			if character.shiken or character.kari then
				expect(scale >= 1.15 and scale <= 1.25).toBe(true)
			else
				expect(scale).toBe(1)
			end
		end
		expect(JoninKarada.scaleOf("Nobody")).toBe(1)
	end
)

test(
	"本番の体（下忍の型紙でない体）を着せた仮の役は大きくしない。借りた下忍の型紙は今までどおり大きくする（#193）",
	function()
		local scale = Config.Appearance.ShikenKaradaScale
		for _, genin in Config.Appearance.ShikenKarada do
			expect(JoninKarada.scaleOf("KariSakuya", genin)).toBe(scale)
			expect(JoninKarada.scaleOf("KariRei", genin)).toBe(scale)
		end
		for _, honban in { "Sakuya", "Kohaku", "Ganzi", "Rei", "Yui", "Anne", "Shion" } do
			expect(JoninKarada.scaleOf("KariSakuya", honban)).toBe(1)
			expect(JoninKarada.scaleOf("KariRei", honban)).toBe(1)
		end
		-- 型紙を渡さなければ、キャラクターだけで決める（今までの呼び方）
		expect(JoninKarada.scaleOf("KariSakuya")).toBe(scale)
		-- 仮の役でも試験の将でもないキャラクターは、どの体でも 1
		expect(JoninKarada.scaleOf("Jin", "GeninIga")).toBe(1)
	end
)

test(
	"部隊の兵の体の型紙を着せた仮の役は、群れの頭と分かる倍率（KashiraKaradaScale）で大きくし、武器を持たない体には武器を付けない（#383 #384）",
	function()
		expect(Config.Appearance.KashiraKaradaScale).toEqual({ KitsuneBi = 1.5 })
		for karada, kashira in Config.Appearance.KashiraKaradaScale do
			-- 兵（下忍の個体。大きくしない）より、借りた下忍の型紙の将（ShikenKaradaScale）より大きい
			expect(kashira > Config.Appearance.ShikenKaradaScale).toBe(true)
			expect(JoninKarada.scaleOf("KariKakomi2", karada)).toBe(kashira)
			expect(JoninKarada.scaleOf("KariSakuya", karada)).toBe(kashira)
			-- 仮の役でも試験の将でもないキャラクター（代役で着せても）は 1
			expect(JoninKarada.scaleOf("Jin", karada)).toBe(1)
		end
		-- 管狐の型紙は将に着せないので、表に無い（着せても大きくしない本番の体の扱い）
		expect(JoninKarada.scaleOf("KariKogaBan4", "Kudagitsune")).toBe(1)
		-- 型紙を組めていない間に借りる下忍の型紙は、今までどおりの倍率
		expect(JoninKarada.scaleOf("KariKakomi2", "GeninKoga")).toBe(Config.Appearance.ShikenKaradaScale)
		expect(JoninKarada.scaleOf("KariKakomi2")).toBe(Config.Appearance.ShikenKaradaScale)
		-- 武器は、下忍の個体と同じ表で決める（R15 の体と人物の型紙は付ける）
		for _, karada in { "KitsuneBi", "Kudagitsune" } do
			expect(JoninKarada.bukiNashiKa(karada)).toBe(true)
			expect(JoninKarada.bukiNashiKa(karada)).toBe(Karada.bukiNashiKa(karada))
		end
		for _, karada in { "GeninKoga", "Izuna", "Sakuya" } do
			expect(JoninKarada.bukiNashiKa(karada)).toBe(false)
		end
		expect(JoninKarada.bukiNashiKa(nil)).toBe(false)
		-- 雛形は、武器を持たない体なら武器を付けず、ほかは今までどおり付けてから大きくする
		local kotai = readSource("src/server/Services/JoninKotaiService.luau")
		expect(
			string.find(
				kotai,
				"if not JoninKarada.bukiNashiKa(body.Name) then\n\t\tAppearance.attachBuki(model, id)",
				1,
				true
			) ~= nil
		).toBe(true)
	end
)

test(
	"大きくした体も、足もとが地面に着く（HipHeight と HumanoidRootPart は変えない。#143）",
	function()
		local hipHeight = Config.Appearance.BoneHipHeight
		local rootHeight = Config.Appearance.BoneRootSize[2]
		for _, partHeight in { 5, 5 * Config.Appearance.ShikenKaradaScale } do
			local rootY = hipHeight + rootHeight / 2
			local partY = rootY - Karada.rootLiftOf(partHeight, hipHeight, rootHeight)
			expect(math.abs(partY - partHeight / 2) < 1e-6).toBe(true)
		end
	end
)

test(
	"試験の上忍と首領の体の作り方（窓口の代役が優先、武器ごと大きくする、半径は R15。#143）",
	function()
		local kotai = readSource("src/server/Services/JoninKotaiService.luau")
		-- 窓口の代役と自分の型紙の体を先に引き、無ければ軍の下忍の型紙
		expect(
			string.find(
				kotai,
				"KaradaService.readyBodyOf(id) or (if kari then KaradaService.readyBodyOf(kari) else nil)",
				1,
				true
			) ~= nil
		).toBe(true)
		-- 武器は大きくする前に付けて一緒に大きくし、名札は大きくした後に付ける
		local buki = string.find(kotai, "Appearance.attachBuki(model, id)", 1, true) :: number
		local scale = string.find(kotai, "KaradaService.scaleBody(model, scale)", 1, true) :: number
		local nafuda = string.find(kotai, "Appearance.attachNameTag(model, id)", 1, true) :: number
		expect(buki ~= nil and scale ~= nil and nafuda ~= nil).toBe(true)
		expect(buki < scale and scale < nafuda).toBe(true)
		-- 当たりの半径は、個体の体（骨の体と武器）でなく、武器を持たない R15 の体で測る
		expect(string.find(kotai, "model:GetExtentsSize()", 1, true)).toBe(nil)
		expect(string.find(kotai, "r15:GetExtentsSize()", 1, true) ~= nil).toBe(true)
		expect(string.find(kotai, "hankei = round(kotai.radius)", 1, true) ~= nil).toBe(true)

		-- HumanoidRootPart と HipHeight は戻し、char1 の足もとを合わせ直す（KaradaService.scaleBody と KyojinController が使う）
		local appearance = readSource("src/shared/Appearance.luau")
		local scaleBody = string.match(appearance, "function Appearance%.scaleBoneBody.-\nend\n") :: string
		expect(scaleBody ~= nil).toBe(true)
		for _, line in
			{
				"model:ScaleTo(model:GetScale() * scale)",
				"humanoid.HipHeight = hipHeight",
				"root.Size = rootSize",
				"Karada.rootLiftOf(part.Size.Y, hipHeight, rootSize.Y)",
			}
		do
			expect(string.find(scaleBody, line, 1, true) ~= nil).toBe(true)
		end

		-- 下忍の武器を持つキャラクターは、下忍と同じ握り
		expect(
			string.find(appearance, "if bukiId == Buki.GENIN then\n\t\tAppearance.attachGeninBuki(model)", 1, true)
				~= nil
		).toBe(true)
	end
)

test(
	"イベントシーンの役者は、戦いの中と同じ体を着る: ステージの本番の体 → 自分の型紙 → 借りる下忍の型紙の順（#457）",
	function()
		local Stages = require("./Stages")
		-- 伊賀4 の勝った後のシーンとエンディングの役者。岩爺・令・狐白は伊賀2・3 と同じ型紙、アトザは自分の型紙、
		-- 孫市は伊賀4 の本番の体の型紙（#408）。組めていない間は雑賀の下忍の型紙を借りる
		expect(JoninKarada.yakushaKaradaOf("KariGanziRen")[1]).toBe("Ganzi")
		expect(JoninKarada.yakushaKaradaOf("KariRei")[1]).toBe("Rei")
		expect(JoninKarada.yakushaKaradaOf("KariKohakuSai")[1]).toBe("Kohaku")
		expect(JoninKarada.yakushaKaradaOf("Atoza")).toEqual({ "Atoza" })
		expect(JoninKarada.yakushaKaradaOf("KariMagoichi")).toEqual({ "Magoichi", "KariMagoichi", "GeninSaika" })
		-- 役者の雛形はステージを問わず使い回すので、同じキャラクター ID を別の型紙に当てるステージの行は無い
		local ate: { [string]: string } = {}
		for stageId in Stages.definitions do
			for characterId, karada in Stages.karadaOf(stageId) do
				expect(ate[characterId] == nil or ate[characterId] == karada).toBe(true)
				ate[characterId] = karada
			end
		end
		-- 本番の体の行のある役者は、行の型紙が先で、自分の型紙と借りる型紙は後ろ（組めていない間の控え）
		for characterId, karada in ate do
			local kohos = JoninKarada.yakushaKaradaOf(characterId)
			expect(kohos[1]).toBe(karada)
			expect(table.find(kohos, characterId) ~= nil).toBe(true)
		end
	end
)
