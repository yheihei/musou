--!strict
local Config = require("./Config")
local GuardCamera = require("./GuardCamera")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- Config.luau の値を調整してもテストが揺れないよう、値を固定する
local PARAMS: GuardCamera.Params = {
	Duration = 0.2,
	MinAngle = 3,
}

-- 水平の角度 degrees 度の向き（atan2(x, z)。z の + が 0 度、x の + が 90 度）を、縦の成分 y で
local function look(degrees: number, y: number?): vector
	return GuardCamera.lookOf(math.rad(degrees), y or 0)
end

local function degreesOf(direction: vector): number
	return math.deg(GuardCamera.yawOf(direction) :: number)
end

test("水平の角度は z の + が 0 度、x の + が 90 度で、縦の成分は見ない", function()
	expect(degreesOf(vector.create(0, 0, 1))).toBeNear(0)
	expect(degreesOf(vector.create(1, 0, 0))).toBeNear(90)
	expect(degreesOf(vector.create(-1, 0, 0))).toBeNear(-90)
	expect(math.abs(degreesOf(vector.create(0, 0, -1)))).toBeNear(180)
	expect(degreesOf(vector.create(1, -0.8, 1))).toBeNear(45)
	-- 真上・真下は決められない
	expect(GuardCamera.yawOf(vector.create(0, 1, 0))).toBe(nil)
	expect(GuardCamera.yawOf(vector.create(0, -1, 0))).toBe(nil)
end)

test("最短の向きへ回す（180 度を越えて逆回りしない）", function()
	local function delta(from: number, to: number): number
		return math.deg(GuardCamera.shortestDelta(math.rad(from), math.rad(to)))
	end
	expect(delta(0, 90)).toBeNear(90)
	expect(delta(0, -90)).toBeNear(-90)
	-- 170 度から -170 度へは +20 度（-340 度ではない）
	expect(delta(170, -170)).toBeNear(20)
	expect(delta(-170, 170)).toBeNear(-20)
	-- 1周を越えた角度も同じ向きに直す
	expect(delta(10, 370 + 30)).toBeNear(30)
	expect(delta(0, 0)).toBeNear(0)
	-- 真後ろは +180 度（-180 度にはしない）
	expect(delta(0, 180)).toBeNear(180)
	expect(delta(90, -90)).toBeNear(180)
end)

test("向きは水平の角度と縦の成分から作り、長さは 1", function()
	local v = look(90, -0.25)
	expect(vector.magnitude(v)).toBeNear(1)
	expect(v.y).toBeNear(-0.25)
	expect(v.z).toBeNear(0)
	expect(v.x).toBeNear(math.sqrt(1 - 0.25 * 0.25))
end)

test(
	"カメラが横を向いていれば、キャラクターの正面へ最短の向きで回し始める",
	function()
		-- カメラは東（90 度）、キャラクターは北（z の -、180 度）。最短は +90 度
		local turn = GuardCamera.begin(look(90, -0.26), vector.create(0, 0, -1), 10, PARAMS)
		expect(turn ~= nil).toBe(true)
		if turn then
			expect(math.deg(turn.from)).toBeNear(90)
			expect(math.deg(turn.delta)).toBeNear(90)
			expect(turn.startedAt).toBe(10)
			expect(turn.duration).toBe(0.2)
		end
		-- カメラが北東から少し西寄り（-170 度）、キャラクターが 170 度なら -20 度
		local near = GuardCamera.begin(look(-170), look(170), 0, PARAMS)
		expect(near ~= nil).toBe(true)
		if near then
			expect(math.deg(near.delta)).toBeNear(-20)
		end
	end
)

test("差が MinAngle 度より小さいか、水平の向きが決められなければ回さない", function()
	expect(GuardCamera.begin(look(0), look(2.9), 0, PARAMS)).toBe(nil)
	expect(GuardCamera.begin(look(179), look(-179), 0, PARAMS)).toBe(nil)
	expect(GuardCamera.begin(look(0), look(3.1), 0, PARAMS) ~= nil).toBe(true)
	expect(GuardCamera.begin(vector.create(0, -1, 0), look(90), 0, PARAMS)).toBe(nil)
	expect(GuardCamera.begin(look(0), vector.create(0, 1, 0), 0, PARAMS)).toBe(nil)
end)

test("回し終わりの時刻にちょうど正面になり、その後は動かない", function()
	local turn = GuardCamera.begin(look(90), look(180), 5, PARAMS) :: GuardCamera.Turn
	local startYaw, startDone = GuardCamera.yawAt(turn, 5)
	expect(math.deg(startYaw)).toBeNear(90)
	expect(startDone).toBe(false)
	-- 始めが速く終わりがゆっくり（半分の時刻で 3/4 まで回る）
	local halfYaw, halfDone = GuardCamera.yawAt(turn, 5.1)
	expect(math.deg(halfYaw)).toBeNear(90 + 90 * 0.75)
	expect(halfDone).toBe(false)
	local endYaw, endDone = GuardCamera.yawAt(turn, 5.2)
	expect(math.deg(endYaw)).toBeNear(180)
	expect(endDone).toBe(true)
	local laterYaw, laterDone = GuardCamera.yawAt(turn, 9)
	expect(math.deg(laterYaw)).toBeNear(180)
	expect(laterDone).toBe(true)
	-- 始める前の時刻は回し始めのまま
	expect(math.deg((GuardCamera.yawAt(turn, 4)))).toBeNear(90)
end)

test("回す割合は時刻とともに増え続け、行き過ぎない", function()
	local turn = GuardCamera.begin(look(-90), look(90), 0, PARAMS) :: GuardCamera.Turn
	local last = -1
	for i = 0, 20 do
		local p = GuardCamera.progress(turn, i * 0.01)
		expect(p >= last).toBe(true)
		expect(p >= 0 and p <= 1).toBe(true)
		last = p
	end
	expect(last).toBe(1)
	-- 長さ 0 ならすぐ終わる
	local instant: GuardCamera.Turn = { from = 0, delta = 1, startedAt = 0, duration = 0 }
	expect(GuardCamera.progress(instant, 0)).toBe(1)
end)

test(
	"書いた向きのまま進めば打ち切らず、手動で回した・上下を変えたら打ち切る",
	function()
		local written = look(30, -0.2)
		-- 丸めの誤差は手動の操作とみなさない
		expect(GuardCamera.moved(written, look(30 + 1e-5, -0.2))).toBe(false)
		expect(GuardCamera.moved(written, written)).toBe(false)
		-- マウスの1ピクセル（0.5 度）の回転
		expect(GuardCamera.moved(written, look(30.5, -0.2))).toBe(true)
		expect(GuardCamera.moved(written, look(29.5, -0.2))).toBe(true)
		-- 上下だけを変えた
		expect(GuardCamera.moved(written, look(30, -0.25))).toBe(true)
		-- 180 度の境目をまたいでも、角度の差で比べる
		expect(GuardCamera.moved(look(179.99), look(-179.99))).toBe(false)
		expect(GuardCamera.moved(look(179.9), look(-179.4))).toBe(true)
	end
)

test("押下1回につき、ガードが始まったときに1回だけそろえる", function()
	local arm = GuardCamera.press()
	local fire: boolean
	-- 待機から押して、ガードが始まった
	arm, fire = GuardCamera.observe(arm, "Guard", 1)
	expect(fire).toBe(true)
	-- 押したまま、ガードで受けた硬直からガードへ戻った
	arm, fire = GuardCamera.observe(arm, "GuardHit", 1.5)
	expect(fire).toBe(false)
	arm, fire = GuardCamera.observe(arm, "Guard", 1.75)
	expect(fire).toBe(false)
	-- 緊急回避の後にガードへ戻った
	arm, fire = GuardCamera.observe(arm, "KinkyuKaihi", 2)
	expect(fire).toBe(false)
	arm, fire = GuardCamera.observe(arm, "Guard", 2.4)
	expect(fire).toBe(false)
	-- 離して押し直したら、もう1回
	arm = GuardCamera.release(arm, 3)
	arm, fire = GuardCamera.observe(arm, nil, 3.05)
	expect(fire).toBe(false)
	arm = GuardCamera.press()
	arm, fire = GuardCamera.observe(arm, "Guard", 3.3)
	expect(fire).toBe(true)
end)

test("攻撃中の先行入力は、攻撃の後に実際にガードが始まったときにそろえる", function()
	local arm = GuardCamera.press()
	local fire: boolean
	arm, fire = GuardCamera.observe(arm, "Attack", 0.1)
	expect(fire).toBe(false)
	-- 押したまま被弾してのけぞった後に、ガードが始まった
	arm, fire = GuardCamera.observe(arm, "Flinch", 0.3)
	expect(fire).toBe(false)
	arm, fire = GuardCamera.observe(arm, nil, 0.8)
	expect(fire).toBe(false)
	arm, fire = GuardCamera.observe(arm, "Guard", 0.9)
	expect(fire).toBe(true)
	expect(arm.armed).toBe(false)
end)

test(
	"すぐ離しても、離してから RELEASE_GRACE 秒の内にガードが始まったと届けばそろえる",
	function()
		local grace = GuardCamera.RELEASE_GRACE
		local arm = GuardCamera.release(GuardCamera.press(), 10)
		expect(arm.releasedAt).toBe(10)
		-- 2回離しても、最初に離した時刻から数える
		expect(GuardCamera.release(arm, 10.2).releasedAt).toBe(10)
		local fired, fire = GuardCamera.observe(arm, "Guard", 10 + grace)
		expect(fire).toBe(true)
		expect(fired.armed).toBe(false)
		-- 攻撃中の先行入力を離して、ガードが始まらなかった。後でほかの行動が届けば押下を忘れる
		local expired, expiredFire = GuardCamera.observe(arm, "Attack", 10 + grace + 0.01)
		expect(expiredFire).toBe(false)
		expect(expired.armed).toBe(false)
		local _, lateFire = GuardCamera.observe(arm, "Guard", 10 + grace + 0.01)
		expect(lateFire).toBe(false)
	end
)

test("押下を覚えていなければ、ガードが始まってもそろえない", function()
	local arm = GuardCamera.newArm()
	local fire: boolean
	-- 窓口の Action など、このクライアントの押下でないガード
	arm, fire = GuardCamera.observe(arm, "Guard", 0)
	expect(fire).toBe(false)
	-- 押していないときに離しても覚えない
	arm = GuardCamera.release(arm, 1)
	expect(arm.armed).toBe(false)
	arm, fire = GuardCamera.observe(arm, "Guard", 1.1)
	expect(fire).toBe(false)
end)

test(
	"回している途中に緊急回避が始まったら打ち切り、ほかの行動では打ち切らない",
	function()
		expect(GuardCamera.cancels("KinkyuKaihi")).toBe(true)
		-- ガードのまま・受けた硬直（Guard のまま）・攻撃・待機に戻った知らせでは回し続ける
		expect(GuardCamera.cancels("Guard")).toBe(false)
		expect(GuardCamera.cancels("Attack")).toBe(false)
		expect(GuardCamera.cancels("ChargeKogeki")).toBe(false)
		expect(GuardCamera.cancels(nil)).toBe(false)
	end
)

test(
	"回避の後にガードへ戻っても、押し直すまでそろえ直さない（押しっぱなしで再回転しない）",
	function()
		local arm = GuardCamera.press()
		local fire: boolean
		arm, fire = GuardCamera.observe(arm, "Guard", 0)
		expect(fire).toBe(true)
		-- そろえている途中に緊急回避（打ち切り）→ 押したままガードへ戻る
		arm, fire = GuardCamera.observe(arm, "KinkyuKaihi", 0.1)
		expect(fire).toBe(false)
		arm, fire = GuardCamera.observe(arm, "Guard", 0.6)
		expect(fire).toBe(false)
		-- 押し直せば、次にガードが始まったときにそろえる
		arm = GuardCamera.press()
		arm, fire = GuardCamera.observe(arm, "Guard", 1)
		expect(fire).toBe(true)
	end
)

test("Config の値は PM判断の範囲に収まる", function()
	local p = Config.GuardCamera
	-- 短く滑らかに（仮 0.15〜0.2 秒）
	expect(p.Duration >= 0.15 and p.Duration <= 0.2).toBe(true)
	expect(p.MinAngle >= 0 and p.MinAngle < 90).toBe(true)
end)

-- 標準のカメラの設定（既定は、開発側が UserChoice、利用者が Default）
local function settei(overrides: { [string]: any }?): GuardCamera.Settei
	local s: GuardCamera.Settei = {
		touch = false,
		ichininsho = false,
		devTouch = "UserChoice",
		userTouch = "Default",
		devComputer = "UserChoice",
		userComputer = "Default",
	}
	for key, value in overrides or {} do
		(s :: any)[key] = value
	end
	return s
end

test(
	"タッチの端末の既定の標準のカメラは Follow、キーボードとマウスとゲームパッドの既定は Classic（#56 の PM判断 2026-10-31）",
	function()
		expect(GuardCamera.isFollow(settei({ touch = true }))).toBe(true)
		expect(GuardCamera.isFollow(settei())).toBe(false)
	end
)

test(
	"利用者や開発側が Follow を選べば、タッチでなくても Follow。Classic を選べばタッチでも Classic",
	function()
		expect(GuardCamera.isFollow(settei({ userComputer = "Follow" }))).toBe(true)
		expect(GuardCamera.isFollow(settei({ devComputer = "Follow" }))).toBe(true)
		expect(GuardCamera.isFollow(settei({ touch = true, userTouch = "Classic" }))).toBe(false)
		expect(GuardCamera.isFollow(settei({ touch = true, devTouch = "Classic" }))).toBe(false)
		-- 開発側の設定が UserChoice でなければ、利用者の設定より先
		expect(GuardCamera.isFollow(settei({ touch = true, devTouch = "Classic", userTouch = "Follow" }))).toBe(false)
		expect(GuardCamera.isFollow(settei({ devComputer = "Follow", userComputer = "Classic" }))).toBe(true)
		expect(GuardCamera.isFollow(settei({ touch = true, devTouch = "Follow" }))).toBe(true)
		-- タッチの間はタッチの設定だけを見る
		expect(GuardCamera.isFollow(settei({ touch = true, userTouch = "Classic", userComputer = "Follow" }))).toBe(
			false
		)
		-- タッチでない間はタッチの設定を見ない
		expect(GuardCamera.isFollow(settei({ devTouch = "Follow" }))).toBe(false)
	end
)

test("一人称に固定しているなら、ほかの設定によらず Classic", function()
	expect(GuardCamera.isFollow(settei({ touch = true, ichininsho = true }))).toBe(false)
	expect(GuardCamera.isFollow(settei({ devComputer = "Follow", ichininsho = true }))).toBe(false)
end)

test("Orbital・CameraToggle・Scriptable は Follow とみなさない", function()
	expect(GuardCamera.isFollow(settei({ userComputer = "CameraToggle" }))).toBe(false)
	expect(GuardCamera.isFollow(settei({ touch = true, userTouch = "Orbital" }))).toBe(false)
	expect(GuardCamera.isFollow(settei({ devComputer = "Scriptable" }))).toBe(false)
	expect(GuardCamera.isFollow(settei({ touch = true, devTouch = "Scriptable" }))).toBe(false)
end)
