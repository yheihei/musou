--!strict
-- 首領の居場所を別の拠点へ移す（段の効果 ShuryoIdo。#657。甲賀2 で、岩爺が橋を渡ってしんがりに立つ）。
--
-- - 効果が起きたら、首領のとどまる範囲の中心（JoninService.setDoko）を、今いる所から拠点の中心まで、首領の歩く速さで進める。
--   直接は移さない。着いたらそこにとどまる（個体は範囲の中の敵と戦い、相手がいなければ中心へ戻る）
-- - 道は、最後にいた拠点（はじめは配置の本陣）と行き先を結ぶつながりの経由点をたどる（橋の両端など）。つながりが無ければ
--   まっすぐ向かう。道の障壁は MichiShohekiService の歩きで回り込む
-- - 首領の個体が出ていない間は、データの位置も同じ速さで中心へ進める。出ている間は、体が中心から Tsuiju 節の ShuryoOkure
--   より遅れたら、追いつくまで中心を進めない（データの位置は範囲の縁へ寄せられるので、中心だけ先へ行くと川の中になりうる）
-- - 続けて起こせば、今いる所から次の拠点へ向かい直す。首領が倒れたら止める。出撃が終わったら忘れる
-- - 欄 chokko が true なら、行き先の拠点の範囲に体が入るまで、途中で戦わずに歩く（#682。味方と一緒に退く時に、道の途中の敵へ
--   向かって足を止めない）。隊の直行（HoshinService.chokkoSaseru）と同じく、個体は相手を狙わず、プレイヤーに斬られた時だけしばらく
--   向き直り、攻める軍にも数えない。関が閉じている道へ向かわせる段には書かない（手前で待つ間も戦わないため）
-- - 負けの決まり（首領の撃破・本陣の陥落）は変えない
-- - 付いてくる首領（Stages.luau の shuryoDoko）の範囲は TsuijuService が動かすので、そのステージでは使わない

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Butai = require(ReplicatedStorage.Shared.Butai)
local Config = require(ReplicatedStorage.Shared.Config)
local Dankai = require(ReplicatedStorage.Shared.Dankai)
local Jonin = require(ReplicatedStorage.Shared.Jonin)
local StagePhase = require(ReplicatedStorage.Shared.StagePhase)
local Stages = require(ReplicatedStorage.Shared.Stages)
local Tsuiju = require(ReplicatedStorage.Shared.Tsuiju)
local SentoTomari = require(script.Parent.Parent.SentoTomari)
local DankaiService = require(script.Parent.DankaiService)
local JoninKotaiService = require(script.Parent.JoninKotaiService)
local JoninService = require(script.Parent.JoninService)
local KyotenService = require(script.Parent.KyotenService)
local MichiShohekiService = require(script.Parent.MichiShohekiService)
local StageService = require(script.Parent.StageService)

local ShuryoIdoService = {}

-- 進めている首領 1 人の様子
type Ido = {
	-- 向かっている（着いた後は、とどまっている）拠点
	kyoten: string,
	-- まだ通っていない点（経由点と、最後に拠点の中心）
	michi: { Butai.Point },
	-- とどまる範囲の今の中心
	ichi: Butai.Point,
	-- 前に進めた時刻（os.clock）
	at: number,
	-- 行き先の範囲に入るまで、途中で戦わずに歩いているか（段の効果の欄 chokko。#682）
	chokko: boolean?,
}

-- 首領のキャラクター ID → 進めている様子
local idoOf: { [string]: Ido } = {}

-- 拠点 from から拠点 to への経由点（つながりが無ければ空）
local function keiyutenOf(from: string?, to: string): { Butai.Point }
	local haichi = KyotenService.getHaichi()
	if not haichi or not from then
		return {}
	end
	local tsunagariList: { Butai.Tsunagari } = {}
	for _, tsunagari in haichi.tsunagari do
		local keiyuten: { Butai.Point } = {}
		for _, point in tsunagari.keiyuten do
			table.insert(keiyuten, { x = point.X, z = point.Z })
		end
		table.insert(tsunagariList, { kyotenA = tsunagari.kyotenA, kyotenB = tsunagari.kyotenB, keiyuten = keiyuten })
	end
	return Butai.keiyutenBetween(tsunagariList, from, to) or {}
end

-- 軍 gun の首領を拠点 kyotenId へ進め始める。chokko が true なら、着くまで途中で戦わせない（#682）。首領がいないか、倒れているか、
-- 拠点が無ければ false
function ShuryoIdoService.hajimeru(gun: string, kyotenId: string, chokko: boolean?): boolean
	local stage = Stages.get(StageService.getStage())
	local shuryo = if stage then (if gun == "Mikatagun" then stage.shuryo.mikatagun else stage.shuryo.tekigun) else nil
	local jonin = if shuryo then JoninService.get(shuryo) else nil
	local center = KyotenService.centerOf(kyotenId)
	if not shuryo or not jonin or Jonin.isDefeated(jonin) or not center then
		return false
	end
	local mae = idoOf[shuryo]
	local ichi = if mae then mae.ichi else { x = jonin.position.x, z = jonin.position.z }
	local saki = { x = center.x, z = center.z }
	local moto = if mae then mae.kyoten else jonin.kyoten
	local michi: { Butai.Point }
	if mae and #mae.michi > 0 then
		-- 前の移動の途中なら、残りの点（最後が前の拠点の中心）を通ってから次へ向かう。まっすぐ向かうと、間の関門の壁に当たって
		-- 止まる（甲賀2 の退き道で、前の段が早く済んだ時。#678）
		michi = table.clone(mae.michi)
		if kyotenId ~= mae.kyoten then
			table.move(keiyutenOf(moto, kyotenId), 1, 100, #michi + 1, michi)
			table.insert(michi, saki)
		end
	else
		local motoCenter = KyotenService.centerOf(moto)
		michi = keiyutenOf(moto, kyotenId)
		if motoCenter and #michi > 0 then
			michi = Butai.keiyutenAhead({ x = motoCenter.x, z = motoCenter.z }, michi, saki, ichi)
		end
		table.insert(michi, saki)
	end
	idoOf[shuryo] = {
		kyoten = kyotenId,
		michi = michi,
		ichi = ichi,
		at = os.clock(),
		chokko = if chokko then true else nil,
	}
	return true
end

-- 首領 id が、途中で戦わずに歩いている間か（段の効果の欄 chokko。#682）
function ShuryoIdoService.tochuKa(id: string): boolean
	local ido = idoOf[id]
	return ido ~= nil and ido.chokko == true and StageService.getPhase() == "Battle"
end

-- 首領 id を、歩かせずに拠点 kyotenId の点 point へ移す（橋が落ちた時。#666）。とどまる範囲の中心も移すので、そのままそこに
-- とどまる。体は JoninKotaiService.utsusu が移す（範囲を先に替えないと、データの位置が元の範囲へ寄せられる）。
-- 首領でないか、いないか、倒れていれば false
function ShuryoIdoService.utsusu(id: string, kyotenId: string, point: Butai.Point): boolean
	local ichi = { x = point.x, z = point.z }
	if not JoninService.setDoko(id, ichi, Config.Tsuiju.Doko.Hani) then
		return false
	end
	idoOf[id] = { kyoten = kyotenId, michi = {}, ichi = ichi, at = os.clock() }
	return JoninKotaiService.utsusu(id, point.x, point.z)
end

-- 首領 id の体が、範囲の中心 ichi から離れすぎているか（体が出ていなければ false）
local function karadaOkureKa(id: string, ichi: Butai.Point): boolean
	local karada = if JoninService.isKotai(id) then JoninKotaiService.modelOf(id) else nil
	local root = if karada then karada.PrimaryPart else nil
	if not root then
		return false
	end
	return Butai.distance({ x = root.Position.X, z = root.Position.Z }, ichi) > Config.Tsuiju.ShuryoOkure
end

-- 首領 id の様子を dt 秒ぶん進める
local function susumeru(id: string, ido: Ido, now: number)
	local dt = math.clamp(now - ido.at, 0, 1)
	ido.at = now
	-- 見せ場で戦場を止めている間（#680）は進めない。時刻は上で進めておき、戻った時に止めていた分を進めない
	if SentoTomari.chuKa() then
		return
	end
	local jonin = JoninService.get(id)
	if not jonin or Jonin.isDefeated(jonin) then
		return
	end
	local speed = jonin.stats.WalkSpeed
	local tsugi = ido.michi[1]
	if tsugi and not karadaOkureKa(id, ido.ichi) then
		local x, z = MichiShohekiService.nextPointUkai(ido.ichi.x, ido.ichi.z, tsugi.x, tsugi.z, jonin.gun)
		ido.ichi = Tsuiju.susumuIchiOf(ido.ichi, { x = x, z = z }, speed, dt)
		if ido.ichi.x == tsugi.x and ido.ichi.z == tsugi.z then
			table.remove(ido.michi, 1)
		end
	end
	-- 途中で戦わない移動（chokko。#682）は、体が行き先の拠点の範囲に入ったら終え、そこから戦う
	if ido.chokko and KyotenService.contains(ido.kyoten, jonin.position) then
		ido.chokko = nil
	end
	JoninService.setDoko(id, ido.ichi, Config.Tsuiju.Doko.Hani)
	if not JoninService.isKotai(id) then
		local here = { x = jonin.position.x, z = jonin.position.z }
		local x, z = MichiShohekiService.nextPointUkai(here.x, here.z, ido.ichi.x, ido.ichi.z, jonin.gun)
		JoninService.setPosition(id, Tsuiju.susumuIchiOf(here, { x = x, z = z }, speed, dt))
	end
end

function ShuryoIdoService.start()
	JoninService.shuryoTochuKa = ShuryoIdoService.tochuKa
	DankaiService.setKokaUke("ShuryoIdo", function(koka: Dankai.Koka): string?
		local gun, kyotenId = koka.gun :: string, koka.kyoten :: string
		if ShuryoIdoService.hajimeru(gun, kyotenId, koka.chokko) then
			return `{gun}:{kyotenId}`
		end
		warn(`[ShuryoIdo] {gun} の首領を {kyotenId} へ進められなかった`)
		return `Shippai:{gun}:{kyotenId}`
	end)
	StageService.started:Connect(function(_info: StageService.StartInfo)
		table.clear(idoOf)
	end)
	StageService.phaseChanged:Connect(function(next: StagePhase.Phase)
		if next == "Lobby" then
			table.clear(idoOf)
		end
	end)
	task.spawn(function()
		while true do
			task.wait(Config.Tsuiju.Kankaku)
			if StageService.getPhase() ~= "Battle" then
				continue
			end
			local now = os.clock()
			for id, ido in idoOf do
				-- 1 人の失敗で、繰り返しを止めない
				local ok, problem = pcall(susumeru, id, ido, now)
				if not ok then
					warn(`[ShuryoIdo] {id} を進められなかった: {problem}`)
				end
			end
		end
	end)
end

return ShuryoIdoService
