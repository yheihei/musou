--!strict
local ActionState = require("./ActionState")
local Config = require("./Config")
local Kata = require("./Kata")
local MusouFuttobi = require("./MusouFuttobi")
local Trajectory = require("./Trajectory")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local v = vector.create

-- プレイヤーの C4 を受けた下忍（本人の基準。#108 の PM判断 2026-11-04 21:04）
local KIJUN = MusouFuttobi.kijun()

-- Config の値を調整してもテストが揺れないよう、値を固定する
local PARAMS: MusouFuttobi.Params = {
	Genin = 1,
	Jonin = 0.9,
	Shuryo = 0.8,
	Player = 1,
	Jotai = "Mama",
	Chikara = 20000,
	Saidai = 1.2,
	Okure = 0.4,
	ChakuchiDown = 0.4,
	HoldMax = 5,
}

-- 無双の型（Kojin の MusouHatsudo）を、型の名前から引く
local function musouKata(): { [string]: any }
	local list = {}
	for _, kojin in Config.Kata.Kojin do
		for id, def in kojin do
			if def.MusouHatsudo then
				list[id] = def
			end
		end
	end
	return list
end

-- 判定の予定のうち、最後の時刻の判定と、それより前の判定
local function saigoTo(hits: { ActionState.ScheduledHit }): ({ Config.HitDef }, { Config.HitDef })
	local last = 0
	for _, scheduled in hits do
		last = math.max(last, scheduled.at)
	end
	local saigo, mae = {}, {}
	for _, scheduled in hits do
		table.insert(if math.abs(scheduled.at - last) < 1e-6 then saigo else mae, scheduled.hit)
	end
	return saigo, mae
end

local function near(mitsumori: MusouFuttobi.Mitsumori, suihei: number, takasa: number, taiku: number)
	expect(mitsumori.suihei).toBeNear(suihei, 0.01)
	expect(mitsumori.takasa).toBeNear(takasa, 0.01)
	expect(mitsumori.taiku).toBeNear(taiku, 0.001)
end

test(
	"基準はプレイヤーの C4 の下忍で、水平 約 20・最高点 約 2・滞空 約 0.37 秒（C4 の Knockback と JoninScale は変えない）",
	function()
		for _, name in { "Shuriken", "Doku", "Katana", "Zanbato" } do
			local c4 = (Config.Bukishu :: any)[name].ChargeKogeki[4]
			local hits = c4.Hits :: { Config.HitDef }
			expect(hits[#hits].Reaction).toBe("Knockback")
			expect(hits[#hits].Knockback).toBe(55)
			expect(hits[#hits].Futtobi).toBe(nil)
		end
		near(KIJUN, 20.17, 2.02, 0.367)
		expect(Config.EnemyReaction.JoninScale).toBe(0.5)
	end
)

test(
	"無双の Futtobi はプレイヤーの奥義と無双の型だけに付き、通常攻撃・チャージ攻撃・ほかの型には付かない",
	function()
		for _, bukishu in Config.Bukishu :: any do
			for _, group in { bukishu.Attack, bukishu.ChargeKogeki } do
				for _, timeline in group do
					for _, hit in timeline.Hits or {} do
						expect(hit.Futtobi).toBe(nil)
					end
				end
			end
		end
		local musou = musouKata()
		expect(musou.KarmaMusou ~= nil and musou.AunKyojin ~= nil and musou.AtozaOmagatoki ~= nil).toBe(true)
		for _, kojin in Config.Kata.Kojin do
			for id, def in kojin do
				if not musou[id] then
					for _, hit in def.Hits do
						expect(hit.Futtobi).toBe(nil)
						expect(hit.Saigo).toBe(nil)
					end
				end
			end
		end
	end
)

test(
	"プレイヤーの奥義は最後の時刻の判定だけ Futtobi で、各 tick は吹き飛ばさない",
	function()
		for _, timeline in Config.Ougi.Timelines do
			local saigo, mae = saigoTo(ActionState.hits(timeline))
			expect(#saigo >= 1).toBe(true)
			for _, hit in saigo do
				expect(hit.Futtobi).toBe(true)
				expect(hit.Reaction).toBe("Knockback")
				expect(hit.Saigo).toBe(nil)
			end
			for _, hit in mae do
				expect(hit.Futtobi == true).toBe(false)
			end
			-- 最後の判定は、下忍にも上忍にも首領にも基準以上に飛ぶ（毒手裏剣は 45 では基準に届かなかった）。基準の 2 倍までに収める
			for _, taisho in { "Genin", "Jonin", "Shuryo" } :: { MusouFuttobi.Taisho } do
				local velocity = MusouFuttobi.shosokuOf(v(1, 0, 0), saigo[1].Knockback, taisho) :: vector
				local mitsumori = MusouFuttobi.mitsumoriOf(velocity)
				expect(mitsumori.suihei >= KIJUN.suihei).toBe(true)
				expect(mitsumori.taiku >= KIJUN.taiku).toBe(true)
				expect(mitsumori.suihei < KIJUN.suihei * 2).toBe(true)
			end
		end
	end
)

test("カルマの無双は最後の 1 回だけ吹き飛ばし、前の tick はのけぞりのまま", function()
	local timeline = Kata.timelineOf(musouKata().KarmaMusou)
	local saigo, mae = saigoTo(ActionState.hits(timeline))
	expect(#saigo).toBe(1)
	expect(saigo[1].Futtobi).toBe(true)
	expect(saigo[1].Reaction).toBe("Knockback")
	expect(saigo[1].Tsuranuku).toBe(nil)
	expect(#mae).toBe(8)
	for _, hit in mae do
		expect(hit.Futtobi).toBe(nil)
		expect(hit.Reaction).toBe("Flinch")
		expect(hit.Tsuranuku).toBe(true)
	end
end)

test(
	"アウンの一撃は 1 回で、アトザの輪は Ikkai なので、どちらも当たった 1 回が吹き飛ぶ",
	function()
		local musou = musouKata()
		expect(#musou.AunKyojin.Hits).toBe(1)
		expect(musou.AunKyojin.Hits[1].Repeat).toBe(nil)
		expect(musou.AunKyojin.Hits[1].Futtobi).toBe(true)
		expect(musou.AtozaOmagatoki.Ikkai).toBe(true)
		for _, hit in musou.AtozaOmagatoki.Hits do
			expect(hit.Futtobi).toBe(true)
			expect(hit.Repeat).toBe(nil)
		end
	end
)

test("敵の無双は下忍もプレイヤーも基準と同じ飛び方にする", function()
	for _, def in musouKata() do
		for _, scheduled in ActionState.hits(Kata.timelineOf(def)) do
			local hit = scheduled.hit
			if hit.Futtobi then
				expect(hit.Knockback).toBe(55)
				for _, taisho in { "Genin", "Player" } :: { MusouFuttobi.Taisho } do
					local velocity = MusouFuttobi.shosokuOf(v(0, 0, -1), hit.Knockback, taisho) :: vector
					near(MusouFuttobi.mitsumoriOf(velocity), KIJUN.suihei, KIJUN.takasa, KIJUN.taiku)
				end
			end
		end
	end
end)

test("倍率は受ける側ごとで、初速は吹き飛びの軌道に倍率を掛けたもの", function()
	expect(MusouFuttobi.bairitsuOf("Jonin", PARAMS)).toBe(0.9)
	expect(MusouFuttobi.bairitsuOf("Shuryo", PARAMS)).toBe(0.8)
	local velocity = MusouFuttobi.shosokuOf(v(3, 7, 4), 50, "Jonin", PARAMS) :: vector
	local expected = Trajectory.initialVelocity("Knockback", v(3, 7, 4), 50, false, 0.9) :: vector
	expect(vector.magnitude(velocity - expected) < 1e-6).toBe(true)
	expect(MusouFuttobi.shosokuOf(v(1, 0, 0), 0, "Player", PARAMS)).toBe(nil)
end)

test("見積もりは軌道の着地の秒と同じ", function()
	local velocity = MusouFuttobi.shosokuOf(v(1, 0, 0), 55, "Player") :: vector
	local mitsumori = MusouFuttobi.mitsumoriOf(velocity)
	local trajectory = Trajectory.new(v(0, 0, 0), velocity)
	expect(Trajectory.landingTime(trajectory, 0) :: number).toBeNear(mitsumori.taiku, 1e-9)
	local at = Trajectory.positionAt(trajectory, mitsumori.taiku)
	expect(at.x).toBeNear(mitsumori.suihei, 1e-4)
	local top = Trajectory.positionAt(trajectory, mitsumori.taiku / 2)
	expect(top.y).toBeNear(mitsumori.takasa, 1e-4)
	-- 上へ飛ばない初速は飛ばない
	expect(MusouFuttobi.mitsumoriOf(v(10, -1, 0)).taiku).toBe(0)
	expect(MusouFuttobi.mitsumoriOf(v(10, 0, 0)).suihei).toBe(0)
end)

test("拘束の速さは水平がそのままで、上下は軌道と同じに減る", function()
	local velocity = v(50, 20, 10)
	local trajectory = Trajectory.new(v(0, 0, 0), velocity)
	local at = MusouFuttobi.sokudoAt(velocity, trajectory.gravity, 0.25)
	expect(vector.magnitude(at - Trajectory.velocityAt(trajectory, 0.25)) < 1e-6).toBe(true)
	expect(MusouFuttobi.sokudoAt(velocity, 120, -1).y).toBe(20)
end)

test("壁へ向かう水平の速さだけを消す", function()
	-- +X へ飛んで、-X を向いた面に当たる
	local kabe = MusouFuttobi.kabeSokudo(v(50, 10, 20), v(-1, 0, 0))
	expect(kabe.x).toBeNear(0, 1e-6)
	expect(kabe.y).toBe(10)
	expect(kabe.z).toBeNear(20, 1e-6)
	-- 離れる向きの面と、上を向いた面では変えない
	expect(MusouFuttobi.kabeSokudo(v(50, 10, 20), v(1, 0, 0)).x).toBe(50)
	expect(MusouFuttobi.kabeSokudo(v(50, 10, 20), v(0, 1, 0)).x).toBe(50)
end)

test(
	"サーバーは空中を見た後に地上へ戻ったら着地で、見ていなければ平地の滞空の後まで待つ",
	function()
		local taiku = 0.37
		expect(MusouFuttobi.chakuchiShitaka(true, true, 0.5, taiku, PARAMS)).toBe(false)
		expect(MusouFuttobi.chakuchiShitaka(false, true, 0.2, taiku, PARAMS)).toBe(true)
		-- 飛び始めは複製が遅れて地上に見える
		expect(MusouFuttobi.chakuchiShitaka(false, false, 0.2, taiku, PARAMS)).toBe(false)
		expect(MusouFuttobi.chakuchiShitaka(false, false, taiku + 0.4, taiku, PARAMS)).toBe(true)
	end
)

test("平地の滞空はダウンの秒の中に収まり、起き上がりの時刻は今までと同じ", function()
	local nagasa = ActionState.duration(Config.Action.Down)
	local taiku = KIJUN.taiku
	expect(taiku + Config.MusouFuttobi.ChakuchiDown <= nagasa).toBe(true)
	-- 空中を見ずに着地とする時刻も、ダウンの秒の中
	expect(taiku + Config.MusouFuttobi.Okure <= nagasa).toBe(true)
	expect(MusouFuttobi.downOwariOf(10, nagasa, 10 + taiku, 10 + taiku)).toBeNear(10 + nagasa, 1e-9)
	expect(MusouFuttobi.downOwariOf(10, nagasa, 10.1, nil)).toBeNear(10 + nagasa, 1e-9)
end)

test(
	"長く飛んだら着地までダウンが明けず、着地から ChakuchiDown 秒は寝ていて、HoldMax で打ち切る",
	function()
		local nagasa = 0.8
		-- 着地の前は今より少し先へ延ばし続ける
		expect(MusouFuttobi.downOwariOf(10, nagasa, 11.5, nil, PARAMS) > 11.5).toBe(true)
		-- 着地の後は着地から ChakuchiDown 秒
		expect(MusouFuttobi.downOwariOf(10, nagasa, 11.5, 11.5, PARAMS)).toBeNear(11.9, 1e-9)
		-- 復帰できなくならない
		expect(MusouFuttobi.downOwariOf(10, nagasa, 30, nil, PARAMS)).toBeNear(15, 1e-9)
		expect(MusouFuttobi.downOwariOf(10, nagasa, 30, 30, PARAMS)).toBeNear(15, 1e-9)
		-- HoldMax がダウンより短くても、ダウンの秒は短くしない
		local mijikai = table.clone(PARAMS)
		mijikai.HoldMax = 0.1
		expect(MusouFuttobi.downOwariOf(10, nagasa, 10.5, nil, mijikai)).toBeNear(10.8, 1e-9)
	end
)

test("窓口の Jotai の候補に Config の値がある", function()
	expect(table.find(MusouFuttobi.JOTAI, Config.MusouFuttobi.Jotai) ~= nil).toBe(true)
	for _, taisho in MusouFuttobi.TAISHO do
		expect(Config.MusouFuttobi[taisho] > 0).toBe(true)
	end
end)
