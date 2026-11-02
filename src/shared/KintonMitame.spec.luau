--!strict
local ActionState = require("./ActionState")
local Config = require("./Config")
local HitShape = require("./HitShape")
local KintonMitame = require("./KintonMitame")
local Sounds = require("./Sounds")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local TIMELINE = Config.Ougi.Timelines.Kinton
local DEF = Config.KintonMitame
local YOTEI = KintonMitame.yoteiOf(TIMELINE) :: KintonMitame.Yotei
local ORIGIN = { position = vector.create(0, 0, 0), look = vector.create(0, 0, -1) }

local function near(a: number, b: number): boolean
	return math.abs(a - b) < 1e-6
end

test(
	"見た目の予定は判定の時刻と半径そのもの（輪が内から外へ、最後が締め）",
	function()
		local hits = ActionState.hits(TIMELINE)
		expect(#YOTEI.wa).toBe(#hits - 1)
		expect(#DEF.Wa).toBe(#hits - 1)
		for index, wa in YOTEI.wa do
			local shape = hits[index].hit.Shape
			expect(wa.at).toBeNear(hits[index].at)
			expect(wa.inner).toBe(shape.Inner or 0)
			expect(wa.outer).toBe(shape.Radius)
			if index > 1 then
				expect(wa.at > YOTEI.wa[index - 1].at).toBe(true)
				expect(wa.outer > YOTEI.wa[index - 1].outer).toBe(true)
				-- 外の輪ほど大きく、数も多い
				expect(wa.nagasa > YOTEI.wa[index - 1].nagasa).toBe(true)
				expect(wa.kazu > YOTEI.wa[index - 1].kazu).toBe(true)
			end
		end
		local last = hits[#hits]
		expect(YOTEI.okina.shime).toBeNear(last.at)
		expect(YOTEI.okina.hankei).toBe(last.hit.Shape.Radius)
		expect(YOTEI.bai).toBeNear(1)
	end
)

test("判定の形でないタイムラインからは予定を作らない", function()
	expect(KintonMitame.yoteiOf(Config.Ougi.Timelines.Katon)).toBe(nil)
	expect(#KintonMitame.otoOf(Config.Ougi.Timelines.Katon)).toBe(0)
end)

test(
	"輪の包丁の切っ先は判定の輪の外の半径まで届き、外へ出ず、根元は輪の内の半径より内へ入らない",
	function()
		for _, wa in YOTEI.wa do
			local haichi = KintonMitame.haichiOf(wa)
			expect(#haichi).toBe(wa.kazu)
			local farthest = 0
			for _, item in haichi do
				expect(item.saki <= wa.outer + 1e-6).toBe(true)
				expect(item.moto >= wa.inner - 1e-6).toBe(true)
				expect(item.moto >= DEF.Saisho - 1e-6).toBe(true)
				farthest = math.max(farthest, item.saki)
				-- 切っ先の水平の距離は、根元に全長の水平の分を足した所
				expect(item.saki).toBeNear(item.moto + item.nagasa * math.cos(item.mizuhei))
			end
			expect(farthest).toBeNear(wa.outer)
		end
	end
)

test("輪の包丁の切っ先は、その輪の判定に入る所にある", function()
	for index, wa in YOTEI.wa do
		local shape =
			HitShape.fromDef(ActionState.hits(TIMELINE)[index].hit.Shape, Config.Hitbox.Height) :: HitShape.Ring
		for _, item in KintonMitame.haichiOf(wa) do
			local position = vector.create(math.cos(item.kaku) * item.saki, 0, math.sin(item.kaku) * item.saki)
			-- vector は 32 ビットの浮動小数なので、外の半径ちょうどの切っ先を入れる丸めの分だけ半径を持たせる
			expect((HitShape.test(shape, ORIGIN, position, 1e-4))).toBe(true)
			-- 判定の外の半径より先には無い
			expect(vector.magnitude(position) <= wa.outer + 1e-4).toBe(true)
		end
	end
end)

test("輪の包丁は同じ輪で等間隔に並び、輪ごとに並びをずらす", function()
	for _, wa in YOTEI.wa do
		local haichi = KintonMitame.haichiOf(wa)
		for index = 2, #haichi do
			expect(haichi[index].kaku - haichi[index - 1].kaku).toBeNear(2 * math.pi / wa.kazu)
		end
		expect(haichi[1].kaku).toBeNear(math.rad(DEF.Zure) * (wa.bango - 1))
	end
end)

test(
	"包丁の形は全長ぴったりで、切っ先が一番先、幅広の刃と細い柄の段差がある",
	function()
		for _, nagasa in { 9, 18, 25 } do
			local parts = KintonMitame.katachiOf(nagasa)
			local minZ, maxZ, minY, maxY = math.huge, -math.huge, math.huge, -math.huge
			local names = {}
			for _, part in parts do
				names[part.name] = part
				if part.tilt == 0 then
					minZ = math.min(minZ, part.position.z - part.size.z / 2)
					maxZ = math.max(maxZ, part.position.z + part.size.z / 2)
					minY = math.min(minY, part.position.y - part.size.y / 2)
					maxY = math.max(maxY, part.position.y + part.size.y / 2)
				end
			end
			expect(minZ).toBeNear(-nagasa)
			expect(maxZ).toBeNear(0)
			-- 峰がまっすぐ上の端で、刃の側へ張り出す
			expect(maxY).toBeNear(0)
			expect(minY).toBeNear(-DEF.Katachi.Haba * nagasa)
			-- 刃の幅は柄の高さの 2 倍以上で、柄の下と刃の下に段差がある
			local mi, ha, tsuka = names.Mi, names.Ha, names.Tsuka
			local habaHaba = (mi.size.y + ha.size.y) / tsuka.size.y
			expect(habaHaba >= 2).toBe(true)
			expect(tsuka.position.y - tsuka.size.y / 2 > ha.position.y - ha.size.y / 2 + 0.1 * nagasa).toBe(true)
			-- 柄と刃先と刃の部品がある。切っ先は Wedge で、平らな面を峰へ向ける
			expect(names.Saki.kind).toBe("Wedge")
			expect(names.Saki.flip).toBe(true)
			expect(names.Kuchigane ~= nil).toBe(true)
			expect(names.Mune ~= nil).toBe(true)
		end
	end
)

test(
	"切っ先の斜めの白い帯は、斜めの辺の内側に収まり、切っ先の尖りを崩さない",
	function()
		local nagasa = 18
		local names = {}
		for _, part in KintonMitame.katachiOf(nagasa) do
			names[part.name] = part
		end
		local saki, ha = names.Saki, names.HaSaki
		local tip = saki.position.z - saki.size.z / 2
		local cosine, sine = math.cos(ha.tilt), math.sin(ha.tilt)
		-- 帯の長さの向き（切っ先の側）の端の、4つの角が刃の中（峰より下、切っ先より手前）にある
		for _, along in { -ha.size.z / 2, ha.size.z / 2 } do
			for _, across in { -ha.size.y / 2, ha.size.y / 2 } do
				-- CFrame.Angles(tilt, 0, 0) の上は (cos, sin)、後ろは (-sin, cos)（y, z の順）
				local y = ha.position.y + across * cosine - along * sine
				local z = ha.position.z + across * sine + along * cosine
				expect(y <= 1e-6).toBe(true)
				expect(z >= tip - 1e-6).toBe(true)
			end
		end
	end
)

test("大きな牛刀だけ、鎚の跡と柄の鋲を足す", function()
	local small = #KintonMitame.katachiOf(18)
	local large = #KintonMitame.katachiOf(18, true)
	expect(small).toBe(7)
	expect(large).toBe(12)
end)

test(
	"1人の奥義の部品の数は、同時の上限の半分に収まる（2人が重なっても出せる）",
	function()
		expect(KintonMitame.buhinKazuOf(YOTEI) <= DEF.BuhinJogen / 2).toBe(true)
		local hocho = 0
		for _, wa in YOTEI.wa do
			hocho += wa.kazu
		end
		-- 包丁1本は部品 7 と地面の割れ目 1
		expect(KintonMitame.buhinKazuOf(YOTEI)).toBe(hocho * 8 + 12 + 1)
	end
)

test(
	"包丁の軸は右手系で直交し、前が切っ先、上が峰で、回る向きの後ろへ向く",
	function()
		for _, camera in { vector.create(0, 0, 0), vector.create(30, 10, 5), vector.create(-20, 5, -40) } do
			for _, kaku in { 0, 1, 2.5, 4, 5.5 } do
				local mizuhei = KintonMitame.mizuheiOf()
				local right, up, back = KintonMitame.jikuOf(kaku, mizuhei, camera)
				expect(vector.magnitude(right)).toBeNear(1)
				expect(vector.magnitude(up)).toBeNear(1)
				expect(vector.magnitude(back)).toBeNear(1)
				expect(vector.dot(right, up)).toBeNear(0)
				expect(vector.dot(up, back)).toBeNear(0)
				local cross = vector.cross(right, up)
				expect(vector.magnitude(cross - back)).toBeNear(0)
				-- 切っ先は上へ立ち、外へ倒れる
				local saki = -back
				expect(saki.y).toBeNear(math.sin(mizuhei))
				expect(vector.dot(saki, KintonMitame.sotoOf(kaku))).toBeNear(math.cos(mizuhei))
				expect(vector.dot(up, KintonMitame.ushiroOf(kaku)) > 0).toBe(true)
			end
		end
	end
)

test(
	"刃の面は、輪の内側の向きのままよりカメラへ向く（横の包丁が細い線に潰れない）",
	function()
		local camera = vector.create(0, 0, 1)
		for _, kaku in { 0, 0.5, 1.2, 2, math.pi, 4, 5, 6 } do
			local men = KintonMitame.menOf(kaku, camera)
			local mae = math.abs(vector.dot(KintonMitame.sotoOf(kaku), camera))
			expect(math.abs(vector.dot(men, camera)) >= mae - 1e-6).toBe(true)
			expect(vector.magnitude(men)).toBeNear(1)
		end
		-- 真横（面がカメラの向きと直交）でも、寄せた分だけ見える
		expect(math.abs(vector.dot(KintonMitame.menOf(0, camera), camera)) > 0.5).toBe(true)
		-- カメラの向きが水平に無ければ、輪の外の向きのまま
		expect(vector.magnitude(KintonMitame.menOf(1, vector.create(0, 1, 0)) - KintonMitame.sotoOf(1))).toBeNear(0)
	end
)

test("カメラとプレイヤーの間で視線に近い包丁だけ透かす", function()
	local temae = DEF.Temae
	expect(KintonMitame.temaeOf(10, 20, 0)).toBe(temae.Toumei)
	expect(KintonMitame.temaeOf(10, 20, -temae.Haba)).toBe(temae.Toumei)
	expect(KintonMitame.temaeOf(10, 20, temae.Haba + 1)).toBe(0)
	expect(KintonMitame.temaeOf(30, 20, 0)).toBe(0)
	-- カメラのすぐ前の包丁は隠す（横へ外れていれば隠さない）
	expect(KintonMitame.temaeOf(temae.Kin - 1, 20, 0)).toBe(1)
	expect(KintonMitame.temaeOf(temae.Kin + 1, 20, 0)).toBe(temae.Toumei)
	expect(KintonMitame.temaeOf(temae.Kin - 1, 20, temae.Haba + 1)).toBe(0)
	-- 見ている人の体がカメラのすぐ近くでも、すぐ前の包丁は隠す（ほかの人の金遁を見ていて、カメラの近くに立っているとき）
	expect(KintonMitame.temaeOf(temae.Kin - 1, temae.Kin - 3, 0)).toBe(1)
	expect(KintonMitame.temaeOf(temae.Kin - 1, -5, 0)).toBe(1)
end)

test("包丁は地面の下から抜け、少し行き過ぎて戻り、沈み切って終わる", function()
	local takasa = 18
	local zure, owari = KintonMitame.ageOf(0, takasa, 1)
	expect(zure).toBeNear(-takasa)
	expect(owari).toBe(false)
	-- 切っ先が地面に出るまでの深さから、行き過ぎは全長の 1 割ほどまで
	local highest = -math.huge
	for step = 0, 100 do
		local value = KintonMitame.ageOf(DEF.Agari * step / 100, takasa, 1)
		highest = math.max(highest, value)
	end
	expect(highest > 0).toBe(true)
	expect(highest < takasa * 0.15).toBe(true)
	expect((KintonMitame.ageOf(DEF.Agari, takasa, 1))).toBeNear(0)
	expect((KintonMitame.ageOf(DEF.Nokori, takasa, 1))).toBeNear(0)
	local sinking = KintonMitame.ageOf(DEF.Nokori + DEF.Shizumi / 2, takasa, 1)
	expect(sinking < 0 and sinking > -takasa).toBe(true)
	local last, done = KintonMitame.ageOf(DEF.Nokori + DEF.Shizumi + 1e-6, takasa, 1)
	expect(last).toBeNear(-takasa)
	expect(done).toBe(true)
	-- 途中で技が止まったら、その秒から沈む
	local early = KintonMitame.ageOf(DEF.Agari + DEF.Shizumi / 2, takasa, 1, DEF.Agari)
	expect(early < 0).toBe(true)
end)

test("抜けた包丁は焼けた鉄の色から冷めて鋼になる", function()
	expect(KintonMitame.atsusaOf(0, 1)).toBe(1)
	expect(KintonMitame.atsusaOf(DEF.Same / 2, 1)).toBeNear(0.5)
	expect(KintonMitame.atsusaOf(DEF.Same, 1)).toBe(0)
	expect(KintonMitame.atsusaOf(DEF.Same * 2, 1)).toBe(0)
end)

test("打ち上げた包丁は真上へ上がって消える", function()
	local age, kaiten, toumei, owari = KintonMitame.tobiOf(0, 1)
	expect(age).toBeNear(0)
	expect(kaiten).toBeNear(0)
	expect(toumei).toBeNear(0)
	expect(owari).toBe(false)
	age, kaiten, toumei, owari = KintonMitame.tobiOf(DEF.Tobi.Byo, 1)
	expect(age).toBeNear(DEF.Tobi.Takasa)
	expect(kaiten).toBeNear(math.rad(DEF.Tobi.Kaiten) * DEF.Tobi.Byo)
	expect(toumei).toBeNear(1)
	expect(owari).toBe(true)
end)

test(
	"内の輪は大きな牛刀を払い切る前に沈み、外の輪は締めの時刻に立っていて打ち上がる",
	function()
		local nokori = DEF.Nokori + DEF.Shizumi
		expect(YOTEI.wa[1].at + nokori < YOTEI.okina.shime).toBe(true)
		expect(YOTEI.wa[2].at + DEF.Nokori < YOTEI.okina.shime).toBe(true)
		-- 3 つ目と 4 つ目の輪は沈み始める前に締めの時刻が来る（2026-11-03 の Studio で、沈み始めが締めの時刻ちょうどの 3 つ目が打ち上がらなかった）
		for _, index in { 3, 4 } do
			expect(YOTEI.wa[index].at + DEF.Agari < YOTEI.okina.shime).toBe(true)
			expect(YOTEI.wa[index].at + DEF.Nokori > YOTEI.okina.shime + 0.01).toBe(true)
		end
	end
)

test(
	"大きな牛刀の切っ先は締めの判定の時刻に判定の半径へ届き、半径の外へ出ない",
	function()
		local okina = YOTEI.okina
		local kamae = 0.7
		local at = KintonMitame.okinaOf(okina, okina.shime, kamae) :: KintonMitame.OkinaJotai
		expect(at.saki).toBeNear(okina.hankei)
		for step = 0, 200 do
			local t = okina.deru + (okina.owari - okina.deru) * step / 200
			local jotai = KintonMitame.okinaOf(okina, t, kamae)
			if jotai then
				expect(jotai.saki <= okina.hankei + 1e-6).toBe(true)
			end
		end
		-- 全長は払いの傾きで半径に届く長さ
		expect(DEF.Okina.Hankei + okina.nagasa * math.cos(math.rad(DEF.Okina.Katamuki))).toBeNear(okina.hankei)
	end
)

test(
	"大きな牛刀は構えた向きから同じ回りで1周払い、締めの判定の時刻に回り切る",
	function()
		local okina = YOTEI.okina
		local kamae = -1
		local start = KintonMitame.okinaOf(okina, okina.deru, kamae) :: KintonMitame.OkinaJotai
		expect(start.kaku).toBe(kamae)
		-- 出始めは地面の下、構えの終わりは地面の上
		expect(start.age < -10).toBe(true)
		local poised = KintonMitame.okinaOf(okina, okina.harai, kamae) :: KintonMitame.OkinaJotai
		expect(poised.age).toBeNear(0)
		expect(poised.kaku).toBeNear(kamae)
		expect(poised.harau).toBe(true)
		local at = KintonMitame.okinaOf(okina, okina.shime, kamae) :: KintonMitame.OkinaJotai
		expect(at.kaku).toBeNear(kamae + 2 * math.pi)
		local last = kamae
		for step = 0, 100 do
			local t = okina.harai + (okina.owari - okina.harai) * step / 100
			local jotai = KintonMitame.okinaOf(okina, t, kamae)
			if jotai then
				expect(jotai.kaku >= last - 1e-6).toBe(true)
				last = jotai.kaku
			end
		end
		local yoin = KintonMitame.okinaOf(okina, okina.yoin, kamae) :: KintonMitame.OkinaJotai
		expect(yoin.kaku).toBeNear(kamae + 2 * math.pi + math.rad(DEF.Okina.Yoin))
		expect(yoin.harau).toBe(false)
		-- 出る前と消えた後は無い
		expect(KintonMitame.okinaOf(okina, okina.deru - 0.01, kamae)).toBe(nil)
		expect(KintonMitame.okinaOf(okina, okina.owari, kamae)).toBe(nil)
	end
)

test("大きな牛刀は行動の終わりまでに消える", function()
	local okina = YOTEI.okina
	expect(okina.owari <= ActionState.duration(TIMELINE) + 1e-6).toBe(true)
	expect(okina.deru >= YOTEI.wa[#YOTEI.wa].at - 1e-6).toBe(true)
	local before = KintonMitame.okinaOf(okina, okina.kieru, 0) :: KintonMitame.OkinaJotai
	expect(before.toumei).toBeNear(0)
	local near1 = KintonMitame.okinaOf(okina, okina.owari - 1e-3, 0) :: KintonMitame.OkinaJotai
	expect(near1.toumei > 0.9).toBe(true)
end)

test(
	"攻撃の速さで伸び縮みさせても、同じ倍率で秒が伸び縮みし、半径は変わらない",
	function()
		local fast = ActionState.scale(TIMELINE, 2)
		local yotei = KintonMitame.yoteiOf(fast) :: KintonMitame.Yotei
		expect(yotei.bai).toBeNear(0.5)
		expect(yotei.okina.shime).toBeNear(YOTEI.okina.shime / 2)
		expect(yotei.okina.owari).toBeNear(YOTEI.okina.owari / 2)
		expect(yotei.okina.hankei).toBe(YOTEI.okina.hankei)
		expect(yotei.wa[2].at).toBeNear(YOTEI.wa[2].at / 2)
		expect(yotei.wa[2].outer).toBe(YOTEI.wa[2].outer)
		expect(near(yotei.netsuMade, fast.Startup)).toBe(true)
		expect(yotei.netsuKara <= yotei.netsuMade).toBe(true)
		-- 打ち上げと熱さも同じ倍率で進む
		local _, _, toumei = KintonMitame.tobiOf(DEF.Tobi.Byo / 2, 0.5)
		expect(toumei).toBeNear(1)
		expect(KintonMitame.atsusaOf(DEF.Same / 2, 0.5)).toBe(0)
	end
)

test("足元の地面が焼けるのは最初の輪の前で、最初の輪の後に消える", function()
	expect(YOTEI.netsuKara < YOTEI.netsuMade).toBe(true)
	expect(YOTEI.netsuMade).toBeNear(YOTEI.wa[1].at)
	expect(YOTEI.netsuKie > YOTEI.wa[1].at).toBe(true)
end)

test("鳴らす音は登録済みで、輪ごと・払い始め・締めの時刻に鳴る", function()
	local list = KintonMitame.otoOf(TIMELINE)
	expect(#list).toBe(#YOTEI.wa + 2)
	for index, wa in YOTEI.wa do
		expect(list[index].at).toBeNear(wa.at)
		expect(list[index].name).toBe(DEF.Oto.Wa)
	end
	expect(list[#YOTEI.wa + 1].at).toBeNear(YOTEI.okina.harai)
	expect(list[#YOTEI.wa + 1].name).toBe(DEF.Oto.Harai)
	expect(list[#YOTEI.wa + 2].at).toBeNear(YOTEI.okina.shime)
	expect(list[#YOTEI.wa + 2].name).toBe(DEF.Oto.Shime)
	for _, oto in list do
		expect(Sounds.get(oto.name) ~= nil).toBe(true)
	end
end)
