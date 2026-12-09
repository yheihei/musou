--!strict
-- 伊賀4 の陣・柵・櫓・蔵・祭壇の建物と門の見た目の部品の並び（Iga4Jin.luau）の検査（#423）。配置の構成（Haichi.luau の Iga4）と
-- 地形の高さの関数（Iga4Chikei.luau）から組んだ部品が、位置と高さを決め打ちしていないこと（構成をずらす・高さを差し替えると
-- 付いてくる）、拠点の台の内に立ち地面に沈めてあること、道の口・門の口・サーバーが置く物の周り・拠点の中を塞がないこと、
-- 門の壁の露出している所を化粧が覆うこと、本山を軽く作ってあること、雑賀の布と紋・屋根の下の印を確かめる。
-- Studio の見た目の確かめの代わりにはしない
local Config = require("./Config")
local Haichi = require("./Haichi")
local Heiki = require("./Heiki")
local Iga2ShinShiro = require("./Iga2ShinShiro")
local Iga3Komono = require("./Iga3Komono")
local Iga4Chikei = require("./Iga4Chikei")
local Iga4Jin = require("./Iga4Jin")
local Mon = require("./Mon")
local Moyo = require("./Moyo")
local ShiroHyo = require("./ShiroHyo")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local STAGE = "Iga4"
local haichi = Haichi.get(STAGE) :: Haichi.Haichi
local mejirushi = haichi.shikenMejirushi :: Haichi.ShikenMejirushi
local kosei = Iga4Jin.koseiOf(haichi) :: Iga4Jin.Kosei
local list = Iga4Jin.buhinOf(kosei)
local uchiwake = Iga4Jin.uchiwakeOf(kosei)
local kumi = Iga2ShinShiro.dogu.kumiOf(kosei, 1)

local function takasaOf(dan: number): Iga4Jin.Takasa
	local takasa = Iga4Chikei.takasaOf(dan)
	return function(x: number, z: number): number
		return (takasa(x, z))
	end
end

local function shita(buhin: Iga4Jin.Buhin): number
	return (Iga4Jin.takasaOf(buhin))
end

local function ue(buhin: Iga4Jin.Buhin): number
	local _, top = Iga4Jin.takasaOf(buhin)
	return top
end

local function mieru(buhin: Iga4Jin.Buhin): boolean
	return (buhin.transparency or 0) < 1
end

-- まとまりの名前 → 拠点 ID（Jin<拠点 ID> と、遠くからも見せる建物 <建物><拠点 ID>）。拠点のまとまりでなければ nil
local function kyotenOfGroup(group: string): string?
	for id in mejirushi.kyoten do
		if group == `Jin{id}` then
			return id
		end
	end
	for mono in Iga4Jin.TATEMONO do
		for id in mejirushi.kyoten do
			if group == `{mono}{id}` then
				return id
			end
		end
	end
	return nil
end

local function monOfGroup(group: string): (string?, string?)
	for _, mon in mejirushi.mon or {} do
		if group == `Mon{mon.id}` then
			return mon.id, "Mon"
		elseif group == `Kabe{mon.id}` then
			return mon.id, "Kabe"
		end
	end
	return nil, nil
end

local function monById(id: string): Haichi.MonIchi
	for _, mon in mejirushi.mon or {} do
		if mon.id == id then
			return mon
		end
	end
	error(`門 {id} は無い`)
end

-- 道の真ん中から空ける幅: 地形の道の平らな幅（左右 12）に、兵の広がりの余裕 4
local MICHI_AKI = Iga4Chikei.MICHI_HABA + 4

-- 部品の水平の箱（四隅・真ん中と、長い辺に沿って 4 おき）が、つながりの道の真ん中から MICHI_AKI より近いか
local function michiNiKakaru(x0: number, x1: number, z0: number, z1: number): boolean
	local nx = math.max(1, math.ceil((x1 - x0) / 4))
	local nz = math.max(1, math.ceil((z1 - z0) / 4))
	for i = 0, nx do
		for j = 0, nz do
			local x, z = x0 + (x1 - x0) * i / nx, z0 + (z1 - z0) * j / nz
			if Iga2ShinShiro.dogu.senKyori(kumi, x, z) < MICHI_AKI then
				return true
			end
		end
	end
	return false
end

-- 構成を (dx, dz) だけずらした写し（拠点・つながりの経由点・門・出撃地点）
local function zurasu(dx: number, dz: number): any
	local m: any = table.clone(mejirushi)
	m.kyoten = {}
	for id, item in mejirushi.kyoten do
		m.kyoten[id] = { x = item.x + dx, z = item.z + dz, sizeX = item.sizeX, sizeZ = item.sizeZ }
	end
	m.tsunagari = {}
	for _, item in mejirushi.tsunagari do
		local keiyuten = {}
		for _, ten in item.keiyuten do
			table.insert(keiyuten, { x = ten.x + dx, z = ten.z + dz })
		end
		table.insert(m.tsunagari, { kyotenA = item.kyotenA, kyotenB = item.kyotenB, keiyuten = keiyuten })
	end
	m.mon = {}
	for _, item in mejirushi.mon or {} do
		local mon: any = table.clone(item)
		mon.x, mon.z = item.x + dx, item.z + dz
		table.insert(m.mon, mon)
	end
	m.shutsugekiChiten = {}
	for _, item in mejirushi.shutsugekiChiten or {} do
		table.insert(m.shutsugekiChiten, { x = item.x + dx, z = item.z + dz, facing = item.facing })
	end
	local h: any = table.clone(haichi)
	h.shikenMejirushi = m
	return h
end

test(
	"城の見た目の表と同じ形の欄を持ち（組み立て Iga2ShinShiroKumitate がそのまま組める）、部品・明かり・炎は上限の内",
	function()
		expect(ShiroHyo.check({ Iga4 = "Iga4Jin" }, function()
			return haichi
		end, { Iga4Jin = Iga4Jin })).toEqual({})
		expect(Iga4Jin.STAGE).toBe(STAGE)
		expect(Iga4Jin.KABE_TAKASA).toBe(Config.Mon.Takasa)
		expect(Iga4Jin.KABE_ATSUSA).toBe(Config.Mon.Atsusa)
		expect(Iga4Jin.SEN).toBe(Config.MichiShoheki.KyotenYoyu)
		expect(#list > 1200).toBe(true)
		expect(#list <= Iga4Jin.BUHIN_MAX).toBe(true)
		-- 景色（地形の道具の Keshiki 1967）と合わせて、伊賀3 並み（約 4000）
		expect(Iga4Jin.BUHIN_MAX <= 2033).toBe(true)
		local kazu = Iga4Jin.kazuOf(list)
		expect(kazu.akari <= Iga4Jin.AKARI_MAX).toBe(true)
		expect(kazu.honoo <= Iga4Jin.HONOO_MAX).toBe(true)
		expect(kazu.honoo > 0).toBe(true)
		expect(kazu.kemuri).toBe(0)
		-- 伊賀3 の城（明かり 66・炎 51 まで）より少ない
		expect(Iga4Jin.AKARI_MAX < Iga2ShinShiro.AKARI_MAX and Iga4Jin.HONOO_MAX < Iga2ShinShiro.HONOO_MAX).toBe(true)
	end
)

test(
	"同じ構成と同じ高さからは同じ並びを返す。数の内訳は拠点 20・門 7 の全部にあり、合計と合う",
	function()
		expect(Iga4Jin.buhinOf(kosei)).toEqual(list)
		local wa = 0
		local kyotenKazu, monKazu = 0, 0
		for id in mejirushi.kyoten do
			kyotenKazu += 1
			expect((uchiwake.kyoten[id] or 0) >= 25).toBe(true)
			wa += uchiwake.kyoten[id]
		end
		for _, mon in mejirushi.mon or {} do
			monKazu += 1
			expect((uchiwake.mon[mon.id] or 0) >= 15).toBe(true)
			expect((uchiwake.kabe[mon.id] or 0) >= 10).toBe(true)
			wa += uchiwake.mon[mon.id] + uchiwake.kabe[mon.id]
		end
		expect({ kyotenKazu, monKazu }).toEqual({ 20, 7 })
		expect(wa).toBe(#list)
		-- まとまりの名前から数えても同じ
		local kazoe: { [string]: number } = {}
		for _, buhin in list do
			local id = kyotenOfGroup(buhin.group)
			local monId, shurui = monOfGroup(buhin.group)
			local key = if id then `K:{id}` elseif monId then `{shurui}:{monId}` else "?"
			kazoe[key] = (kazoe[key] or 0) + 1
		end
		expect(kazoe["?"]).toBe(nil)
		for id, kazu in uchiwake.kyoten do
			expect(kazoe[`K:{id}`]).toBe(kazu)
		end
		for id, kazu in uchiwake.mon do
			expect(kazoe[`Mon:{id}`]).toBe(kazu)
		end
		for id, kazu in uchiwake.kabe do
			expect(kazoe[`Kabe:{id}`]).toBe(kazu)
		end
	end
)

test(
	"名前は ASCII で、まとまりの中で重ならない。表の行（JIN・MON・建物・道具）は配置と共通の道具にある",
	function()
		local mita: { [string]: boolean } = {}
		for _, buhin in list do
			expect(string.match(buhin.group .. buhin.name, "^[%w]+$") ~= nil).toBe(true)
			local key = `{buhin.group}/{buhin.name}`
			expect(mita[key]).toBe(nil)
			mita[key] = true
		end
		for id, gyo in Iga4Jin.JIN do
			expect(mejirushi.kyoten[id] ~= nil).toBe(true)
			for _, chumon in gyo.tatemono or {} do
				expect(Iga4Jin.TATEMONO[chumon.mono] ~= nil).toBe(true)
				expect(string.match(chumon.hen or "N", "^[NSEW]+$") ~= nil).toBe(true)
			end
			for _, name in gyo.dogu or {} do
				expect(Iga3Komono.DOGU[name] ~= nil).toBe(true)
			end
		end
		for id in mejirushi.kyoten do
			expect(Iga4Jin.JIN[id] ~= nil).toBe(true)
		end
		local shurui = { Saku = 0, Yama = 0, Kido = 0 }
		for _, mon in mejirushi.mon or {} do
			local kata = Iga4Jin.MON[mon.id]
			expect(shurui[kata] ~= nil).toBe(true)
			shurui[kata] += 1
		end
		-- 柵 3・門 2・山の木戸 2（docs/map/iga-4.md の「門（7）」）
		expect(shurui).toEqual({ Saku = 3, Yama = 2, Kido = 2 })
		for id in Iga4Jin.MON do
			expect(monById(id).id).toBe(id)
		end
	end
)

test(
	"高さを決め打ちしていない: 高さの関数を差し替えると、その分だけ全部品が上下する。拠点 1 つの台だけ上げると、その拠点の部品だけが上がる",
	function()
		local moto = takasaOf(1)
		-- 全体を 7.25 上げる
		local ageta = Iga4Jin.buhinOf(kosei, function(x: number, z: number): number
			return moto(x, z) + 7.25
		end)
		expect(#ageta).toBe(#list)
		for index, buhin in list do
			local b = ageta[index]
			expect(b.group .. b.name).toBe(buhin.group .. buhin.name)
			expect(b.x).toBe(buhin.x)
			expect(b.z).toBe(buhin.z)
			expect(b.y).toBeNear(buhin.y + 7.25, 1e-6)
		end
		-- 本山の鉄砲櫓の台（範囲と、その外へ 8）だけを 10 上げる
		local yagura = mejirushi.kyoten.Yagura
		local yoyu = Iga4Chikei.DAI_YOYU
		local hitotsu = Iga4Jin.buhinOf(kosei, function(x: number, z: number): number
			local naka = math.abs(x - yagura.x) <= yagura.sizeX / 2 + yoyu
				and math.abs(z - yagura.z) <= yagura.sizeZ / 2 + yoyu
			return moto(x, z) + (if naka then 10 else 0)
		end)
		expect(#hitotsu).toBe(#list)
		local agatta = 0
		for index, buhin in list do
			local sa = if kyotenOfGroup(buhin.group) == "Yagura" then 10 else 0
			agatta += if sa > 0 then 1 else 0
			expect(hitotsu[index].y).toBeNear(buhin.y + sa, 1e-6)
		end
		expect(agatta).toBe(uchiwake.kyoten.Yagura)
		-- 平らな地面（高さ 10）でも組める。拠点のまとまりのいちばん下は、地面から沈みと根の分だけ下
		local taira = Iga4Jin.buhinOf(kosei, function(): number
			return 10
		end)
		local soko: { [string]: number } = {}
		for _, buhin in taira do
			local id = kyotenOfGroup(buhin.group)
			if id then
				soko[id] = math.min(soko[id] or math.huge, shita(buhin))
			end
		end
		for id in mejirushi.kyoten do
			expect(soko[id]).toBeNear(10 - Iga4Jin.SHIZUMI - Iga4Jin.NE, 0.01)
		end
	end
)

test(
	"位置を決め打ちしていない: 構成（拠点・経由点・門・出撃地点）を東へ 8・南へ 6 ずらすと、拠点の陣と門の構えの部品が同じだけ動く",
	function()
		local function taira(): number
			return 10
		end
		local a = Iga4Jin.buhinOf(kosei, taira)
		local b = Iga4Jin.buhinOf(Iga4Jin.koseiOf(zurasu(8, 6)) :: Iga4Jin.Kosei, taira)
		-- 比べないのは、区画の縁まで延びる門の壁の化粧と、区画の中心から決まるサーバーの置物（祭壇の灯）を避ける祭壇
		local function hikaku(buhin: Iga4Jin.Buhin): boolean
			local _, shurui = monOfGroup(buhin.group)
			return shurui ~= "Kabe" and kyotenOfGroup(buhin.group) ~= "Saidan"
		end
		local la: { Iga4Jin.Buhin }, lb: { Iga4Jin.Buhin } = {}, {}
		for _, buhin in a do
			if hikaku(buhin) then
				table.insert(la, buhin)
			end
		end
		for _, buhin in b do
			if hikaku(buhin) then
				table.insert(lb, buhin)
			end
		end
		expect(#la > 1200).toBe(true)
		expect(#lb).toBe(#la)
		for index, buhin in la do
			local ato = lb[index]
			expect(ato.group .. ato.name).toBe(buhin.group .. buhin.name)
			expect(ato.x).toBeNear(buhin.x + 8, 0.002)
			expect(ato.z).toBeNear(buhin.z + 6, 0.002)
			expect(ato.y).toBe(buhin.y)
		end
	end
)

-- 段の倍率 dan の地形で組んだ並びの、置き場所の決まり
local function okibaKensa(dan: number)
	local takasa = takasaOf(dan)
	local narabi = if dan == Iga4Chikei.DAN_BAIRITSU then list else Iga4Jin.buhinOf(kosei, takasa)
	local yoyu = Iga4Chikei.DAI_YOYU
	local hanX, hanZ = mejirushi.kukakuSizeX / 2, mejirushi.kukakuSizeZ / 2
	local soko: { [string]: number } = {}
	for _, buhin in narabi do
		local x0, x1, z0, z1 = Iga4Jin.hakoOf(buhin)
		-- 区画の内
		expect(x0 >= -hanX and x1 <= hanX and z0 >= -hanZ and z1 <= hanZ).toBe(true)
		local bottom, top = Iga4Jin.takasaOf(buhin)
		local id = kyotenOfGroup(buhin.group)
		if id then
			local kyoten = mejirushi.kyoten[id]
			local jimen = takasa(kyoten.x, kyoten.z)
			soko[id] = math.min(soko[id] or math.huge, bottom)
			-- 拠点の台（範囲と、その外へ 8）の内。軒と物見櫓の屋根だけ、台の縁から 0.5 まで出る
			local dx = math.max(kyoten.x - kyoten.sizeX / 2 - x0, x1 - kyoten.x - kyoten.sizeX / 2)
			local dz = math.max(kyoten.z - kyoten.sizeZ / 2 - z0, z1 - kyoten.z - kyoten.sizeZ / 2)
			local soto = math.max(dx, dz)
			expect(soto <= yoyu + 0.5).toBe(true)
			-- 地面に着く物（下の端が地面から 3 より低い。見えない板は除く）は、台の縁から 1 より内で、足もとの四隅の地面が
			-- 台の高さ
			if bottom < jimen + 3 and mieru(buhin) then
				expect(soto <= yoyu - 1).toBe(true)
				for _, ten in { { x0, z0 }, { x0, z1 }, { x1, z0 }, { x1, z1 } } do
					expect(takasa(math.floor(ten[1] + 0.5), math.floor(ten[2] + 0.5))).toBe(jimen)
				end
			end
			-- 地面より下へは、沈みと根の分までしか入らない。地面より上に、どの部品も頭を出す
			expect(bottom >= jimen - Iga4Jin.SHIZUMI - Iga4Jin.NE - 0.01).toBe(true)
			expect(top > jimen).toBe(true)
			-- 拠点の範囲の中へは、縁から 3 まで（屋根と高い物は 4.5 まで）。戦う広さを削らない: 範囲を縁から縮めた四角に
			-- 部品の箱がかからない
			local fukasa = if bottom >= jimen + 9 then 4.5 else 3
			local ux, uz = kyoten.sizeX / 2 - fukasa, kyoten.sizeZ / 2 - fukasa
			local kakaru = x0 < kyoten.x + ux and x1 > kyoten.x - ux and z0 < kyoten.z + uz and z1 > kyoten.z - uz
			expect(kakaru and mieru(buhin)).toBe(false)
		end
		-- 道の真ん中から MICHI_AKI の内に、門の扉の高さより下の物を置かない。サーバーが置く物の周りにも置かない
		local monId = monOfGroup(buhin.group)
		local yuka = if monId
			then takasa(monById(monId).x, monById(monId).z)
			elseif id then takasa(mejirushi.kyoten[id].x, mejirushi.kyoten[id].z)
			else 0
		if bottom < yuka + Iga4Jin.KABE_TAKASA - 1 then
			expect(michiNiKakaru(x0, x1, z0, z1)).toBe(false)
			for _, s in kosei.sakeru or {} do
				expect(x0 < s[2] and x1 > s[1] and z0 < s[4] and z1 > s[3]).toBe(false)
			end
		end
	end
	-- 拠点のまとまりのいちばん下は、地面から沈みと根の分だけ下（浮いていない）
	for id, kyoten in mejirushi.kyoten do
		expect(soko[id]).toBeNear(takasa(kyoten.x, kyoten.z) - Iga4Jin.SHIZUMI - Iga4Jin.NE, 0.01)
	end
end

test(
	"拠点の物は台の内に立ち、地面に沈めてある。拠点の中・道の帯・サーバーが置く物の周りを塞がない（地形の既定の段）",
	function()
		okibaKensa(Iga4Chikei.DAN_BAIRITSU)
	end
)

test("段の倍率 0 の地形（歩く面が全部平野の高さ）でも、同じ決まりで組める", function()
	okibaKensa(0)
end)

test(
	"サーバーが置く祭壇の灯 4 つ・出撃地点・ずれて出る隊の周りを空ける四角を持つ",
	function()
		local sakeru = kosei.sakeru or {}
		local function naka(x: number, z: number): boolean
			for _, s in sakeru do
				if x > s[1] and x < s[2] and z > s[3] and z < s[4] then
					return true
				end
			end
			return false
		end
		local tomoshibi = Heiki.listOf(STAGE)
		expect(#tomoshibi).toBe(4)
		for _, teigi in tomoshibi do
			expect(naka(teigi.x, teigi.z)).toBe(true)
		end
		for _, chiten in mejirushi.shutsugekiChiten or {} do
			expect(naka(chiten.x, chiten.z)).toBe(true)
		end
		local zure = 0
		for _, butai in haichi.butai do
			local d = butai.deruZure
			if d then
				zure += 1
				local kyoten = mejirushi.kyoten[butai.kyoten]
				expect(naka(kyoten.x + d.x, kyoten.z + d.z)).toBe(true)
			end
		end
		expect(zure > 0).toBe(true)
	end
)

test(
	"門の構えは、口の中と扉の開く側を空け、口の両脇の袖が壁を覆う。壁の化粧は門の壁と同じ範囲で、露出している所を両面と上から包む",
	function()
		local takasa = takasaOf(1)
		local atsusa, kabeTakasa = Config.Mon.Atsusa, Config.Mon.Takasa
		local K = Iga4Jin.KABE
		for _, mon in mejirushi.mon or {} do
			local yuka = takasa(mon.x, mon.z)
			local han = mon.haba / 2
			local nishi, higashi = Mon.hashiOf(mon :: any, mejirushi.kukakuSizeX, mejirushi.mon :: any)
			-- 壁を包む部品（板塀・丸太の柵の板・袖の板）の東西の区間
			local tsutsumu: { { number } } = {}
			local sodeNishi, sodeHigashi = false, false
			for _, buhin in list do
				local id, shurui = monOfGroup(buhin.group)
				if id ~= mon.id then
					continue
				end
				local x0, x1, z0, z1 = Iga4Jin.hakoOf(buhin)
				local bottom, top = Iga4Jin.takasaOf(buhin)
				-- 口の中（幅 haba）は、扉の高さより下に何も置かない（南北どちらへも）
				if bottom < yuka + kabeTakasa then
					expect(x1 <= mon.x - han + 0.01 or x0 >= mon.x + han - 0.01).toBe(true)
				end
				-- 門の線の帯（前後 8。口と同じ高さの平らな地面）の内に立つ
				expect(z0 >= mon.z - Iga4Chikei.MON_OKU and z1 <= mon.z + Iga4Chikei.MON_OKU).toBe(true)
				-- 壁と扉の沈み（3）より下へは出ない
				expect(bottom >= yuka - Config.Mon.Shizumi - 0.01).toBe(true)
				if shurui == "Kabe" then
					-- 化粧は、この門の壁が受け持つ範囲（Mon.hashiOf）の内
					expect(x0 >= nishi - 0.5 and x1 <= higashi + 0.5).toBe(true)
				end
				local name = string.gsub(buhin.name, "%d+$", "")
				if name == "Itabei" or name == "SakuIta" or name == "SodeItabei" or name == "SodeIta" then
					-- 壁の両面より 0.2 以上外へ出て、壁の上の端の近くまで届く
					expect(z0 <= mon.z - atsusa / 2 - 0.2 and z1 >= mon.z + atsusa / 2 + 0.2).toBe(true)
					expect(top >= yuka + kabeTakasa - 1.5).toBe(true)
					table.insert(tsutsumu, { x0, x1 })
					if name == "SodeItabei" or name == "SodeIta" then
						if buhin.x < mon.x then
							sodeNishi = true
						else
							sodeHigashi = true
						end
					end
				end
			end
			expect(sodeNishi and sodeHigashi).toBe(true)
			-- 壁の上の端より上に、屋根か笠木がかぶる（黒い壁の天端を見せない。壁の両面の真上のどちらにも）
			local function kaburu(x: number): boolean
				for _, men in { -1, 1 } do
					local z = mon.z + men * atsusa / 2
					local aru = false
					for _, buhin in list do
						local id = monOfGroup(buhin.group)
						if id == mon.id and ue(buhin) >= yuka + kabeTakasa + 0.15 then
							local x0, x1, z0, z1 = Iga4Jin.hakoOf(buhin)
							aru = aru or (x >= x0 and x <= x1 and z >= z0 and z <= z1)
						end
					end
					if not aru then
						return false
					end
				end
				return true
			end
			-- 壁（口の左右。Mon.kabeOf）を 4 おきに歩き、露出している所（どちらかの面の地面が、壁の上の端 − 1 より低い）が
			-- 包まれているか
			local deta = 0
			for _, kabe in Mon.kabeOf(mon :: any, mejirushi.kukakuSizeX, mejirushi.mon :: any) do
				local x = math.ceil(kabe.x - kabe.sizeX / 2) + 1
				while x <= kabe.x + kabe.sizeX / 2 - 1 do
					local hikui = math.min(takasa(x, mon.z - K.men), takasa(x, mon.z + K.men))
					if hikui < yuka + kabeTakasa - K.deru then
						deta += 1
						local aru = false
						for _, ku in tsutsumu do
							aru = aru or (x >= ku[1] - 0.01 and x <= ku[2] + 0.01)
						end
						expect(aru).toBe(true)
						expect(kaburu(x)).toBe(true)
					end
					x += 4
				end
			end
			expect(deta > 0).toBe(true)
		end
	end
)

test(
	"本山（軽く作る 4 拠点と木戸 2 つとその壁）は、見える部品の材質が 3 つだけで、炎・明かり・光る部品が無い。数と種類は上限の内",
	function()
		local yurusu = { WoodPlanks = true, Fabric = true, Cobblestone = true }
		-- 描く材質は、材質と模様の材質の組で決まる。組もちょうど 3 つ（模様なしの板・石を混ぜない）
		local zairyoKumi: { [string]: boolean } = {}
		local kazu = 0
		local shurui: { [string]: boolean } = {}
		local shuruiKazu = 0
		local zairyo: { [string]: boolean } = {}
		for _, buhin in list do
			local id = kyotenOfGroup(buhin.group)
			local monId = monOfGroup(buhin.group)
			local karui = (id ~= nil and Iga4Jin.KARUI[id] == true)
				or (monId ~= nil and Iga4Jin.KARUI_MON[Iga4Jin.MON[monId]] == true)
			if not karui then
				continue
			end
			kazu += 1
			expect(buhin.honoo).toBe(nil)
			expect(buhin.akari).toBe(nil)
			if mieru(buhin) then
				expect(yurusu[buhin.material]).toBe(true)
				zairyo[buhin.material] = true
				zairyoKumi[`{buhin.material}+{buhin.materialVariant or "-"}`] = true
				local key = `{buhin.material}:{buhin.color[1]},{buhin.color[2]},{buhin.color[3]}`
				if not shurui[key] then
					shurui[key] = true
					shuruiKazu += 1
				end
			end
		end
		expect(zairyo).toEqual(yurusu)
		expect(zairyoKumi).toEqual({ ["WoodPlanks+Ita"] = true, ["Cobblestone+Ishigaki"] = true, ["Fabric+-"] = true })
		expect(kazu > 200).toBe(true)
		expect(kazu <= Iga4Jin.KARUI_MAX.buhin).toBe(true)
		expect(shuruiKazu <= Iga4Jin.KARUI_MAX.shurui).toBe(true)
		-- 本山の 4 拠点（鉄砲櫓・祝詞の陣・絵巻蔵・雑賀の本陣）と木戸 2 つ
		for _, id in { "Norito", "Yagura", "Emakigura", "SaikaHonjin" } do
			expect(Iga4Jin.KARUI[id]).toBe(true)
		end
		for _, id in { "HonzanKido", "HonjinKido" } do
			expect(Iga4Jin.KARUI_MON[Iga4Jin.MON[id]]).toBe(true)
		end
		-- 炎と明かりは、連合の本陣と祭壇と、両翼の山の門だけ
		local hi: { [string]: number } = {}
		for _, buhin in list do
			if buhin.honoo or buhin.akari then
				hi[buhin.group] = (hi[buhin.group] or 0) + 1
			end
		end
		expect(hi).toEqual({ JinRengoJin = 2, JinSaidan = 4, MonOneMon = 2, MonHigashiMon = 2 })
	end
)

test(
	"雑賀の布と紋: 雑賀の本陣・門 7 つ・鉄砲櫓に、橙に黒の二つ引きの替えない布とクラン Saika の紋の面がある。通常拠点の布は所属で替える印を持つ",
	function()
		local source = testkit.readFile("src/shared/Colors.luau") :: string
		local c = Iga4Jin.SAIKA_IRO
		expect(string.find(source, `Saika = Color3.fromRGB({c[1]}, {c[2]}, {c[3]})`, 1, true) ~= nil).toBe(true)
		local function saikaIro(buhin: Iga4Jin.Buhin): boolean
			return buhin.color[1] == c[1] and buhin.color[2] == c[2] and buhin.color[3] == c[3]
		end
		local nuno: { [string]: number } = {}
		local mon: { [string]: number } = {}
		local kuran: { [string]: boolean } = {}
		local iro: { [string]: number } = {}
		local maku: { [string]: number } = {}
		for _, buhin in list do
			if buhin.material == "Fabric" and saikaIro(buhin) and not buhin.kyotenIro then
				nuno[buhin.group] = (nuno[buhin.group] or 0) + 1
			end
			local men = buhin.mon
			if men then
				expect(men.men).toEqual({ "Front", "Back" })
				if men.kamon then
					-- 替えない紋: 所属で替える印を持たない
					expect(buhin.kyotenIro).toBe(nil)
					kuran[men.kamon] = true
					if men.kamon == "Saika" then
						mon[buhin.group] = (mon[buhin.group] or 0) + 1
					end
				else
					-- 空の紋の面: 所属の軍の紋に替わる
					expect(buhin.kyotenIro ~= nil).toBe(true)
				end
			end
			local id = kyotenOfGroup(buhin.group)
			if buhin.kyotenIro then
				expect(buhin.kyotenIro).toBe(id)
				iro[buhin.kyotenIro] = (iro[buhin.kyotenIro] or 0) + 1
			end
			if id and string.match(buhin.name, "^Maku%d*$") then
				maku[id] = (maku[id] or 0) + 1
				expect(buhin.material).toBe("Fabric")
			end
		end
		-- 替えない紋のクランは、連合（伊賀・風魔・甲賀）と雑賀だけ
		expect(kuran).toEqual({ Iga = true, Fuma = true, Koga = true, Saika = true })
		for _, group in { "JinSaikaHonjin", "OyaguraSaikaHonjin", "JinYagura" } do
			expect((nuno[group] or 0) >= 2).toBe(true)
			expect((mon[group] or 0) >= 1).toBe(true)
		end
		for _, item in mejirushi.mon or {} do
			expect((nuno[`Mon{item.id}`] or 0) >= 2).toBe(true)
			expect((mon[`Mon{item.id}`] or 0) >= 2).toBe(true)
		end
		-- 拠点 20 すべてに陣幕。通常拠点 18 は所属で替える布、本陣 2 つは替えない布
		for id in mejirushi.kyoten do
			expect((maku[id] or 0) >= 2).toBe(true)
			local honjin = kosei.honjin[id]
			expect((iro[id] or 0) > 0).toBe(not honjin)
		end
		expect(Iga4Jin.JIN.RengoJin.honjin).toEqual({ "Iga", "Fuma", "Koga" })
		expect(Iga4Jin.JIN.SaikaHonjin.honjin).toEqual({ "Saika" })
		-- 伊賀3 の甲賀の城の布（緑）と瓦・漆喰の材質は、雑賀の本陣と門に無い
		for _, buhin in list do
			local monId = monOfGroup(buhin.group)
			if monId or kyotenOfGroup(buhin.group) == "SaikaHonjin" then
				local name = string.gsub(buhin.name, "%d+$", "")
				local ishi = name == "IshigakiUe" or name == "Nemaki"
				expect(buhin.material ~= "Plaster" and (buhin.material ~= "Slate" or ishi)).toBe(true)
			end
		end
	end
)

test(
	"本山の鉄砲櫓は屋根付き: 屋根の下の四角を返し、同じ所に見えない板 YaneShita があり、その上を屋根が覆う",
	function()
		local yane = Iga4Jin.yaneShitaOf(kosei)
		expect(#yane).toBe(2)
		local kyoten = mejirushi.kyoten.Yagura
		local jimen = takasaOf(1)(kyoten.x, kyoten.z)
		local yoyu = Iga4Chikei.DAI_YOYU
		local ita: { Iga4Jin.Buhin } = {}
		for _, buhin in list do
			if buhin.group == "JinYagura" and string.match(buhin.name, "^YaneShita%d*$") then
				table.insert(ita, buhin)
				expect(buhin.transparency).toBe(1)
			end
		end
		expect(#ita).toBe(#yane)
		for index, item in yane do
			expect(item.kyoten).toBe("Yagura")
			-- 拠点の台の内で、木戸へ向く南の縁
			expect(math.abs(item.x - kyoten.x) + item.sizeX / 2 <= kyoten.sizeX / 2 + yoyu).toBe(true)
			expect(math.abs(item.z - kyoten.z) + item.sizeZ / 2 <= kyoten.sizeZ / 2 + yoyu).toBe(true)
			expect(item.z > kyoten.z + kyoten.sizeZ / 2 - 8).toBe(true)
			expect(item.shita).toBeNear(jimen - Iga4Jin.SHIZUMI, 0.01)
			expect(item.ue - item.shita >= 12).toBe(true)
			-- 見えない板と同じ四角
			local b = ita[index]
			local x0, x1, z0, z1 = Iga4Jin.hakoOf(b)
			expect({ (x0 + x1) / 2, (z0 + z1) / 2 }).toEqual({ item.x, item.z })
			expect(x1 - x0).toBeNear(item.sizeX, 0.01)
			expect(z1 - z0).toBeNear(item.sizeZ, 0.01)
			expect(shita(b)).toBeNear(item.shita, 0.01)
			expect(ue(b)).toBeNear(item.ue, 0.01)
			-- 四角の真ん中の上に、屋根の部品がある
			local ooi = false
			for _, buhin in list do
				if buhin.group == "JinYagura" and buhin.shape == "Wedge" and shita(buhin) >= item.ue - 0.1 then
					local a0, a1, c0, c1 = Iga4Jin.hakoOf(buhin)
					ooi = ooi or (a0 <= item.x - 8 and a1 >= item.x + 8 and c0 <= item.z + 5 and c1 >= item.z - 5)
				end
			end
			expect(ooi).toBe(true)
		end
		-- 部隊の欄の屋根の下の印（Haichi の tobidogu.yane）が付くのは、この拠点の鉄砲隊
		local yaneButai = 0
		for _, butai in haichi.butai do
			if butai.tobidogu and butai.tobidogu.yane then
				yaneButai += 1
				expect(butai.kyoten).toBe("Yagura")
			end
		end
		expect(yaneButai).toBe(1)
		-- 櫓の隊の席を配る四角（部隊の欄 tobidogu.shikaku。#425）は、屋根の下の四角と同じ（拠点の中心から見た位置）
		local shikaku: { Haichi.SekiShikaku } = {}
		for _, butai in haichi.butai do
			for _, item in (if butai.tobidogu then butai.tobidogu.shikaku else nil) or {} do
				expect(butai.id).toBe("TekiTeppo6")
				table.insert(shikaku, item)
			end
		end
		local kitai: { Haichi.SekiShikaku } = {}
		for _, item in yane do
			local kyotenIchi = mejirushi.kyoten[item.kyoten]
			table.insert(kitai, {
				kyoten = item.kyoten,
				x = item.x - kyotenIchi.x,
				z = item.z - kyotenIchi.z,
				sizeX = item.sizeX,
				sizeZ = item.sizeZ,
			})
		end
		expect(shikaku).toEqual(kitai)
	end
)

test("模様の材質の名前は表（Moyo.luau）にあり、元の材質が部品の材質と同じ", function()
	local base: { [string]: string } = {}
	for _, item in Moyo.LIST do
		base[item.name] = item.base
	end
	local tsuita = 0
	for _, buhin in list do
		local moyo = buhin.materialVariant
		if moyo then
			tsuita += 1
			expect(base[moyo]).toBe(buhin.material)
		end
	end
	expect(tsuita > 300).toBe(true)
end)
