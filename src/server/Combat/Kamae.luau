--!strict
-- 将の体のガードの構え（#108。上忍と首領の個体と、伊賀2 の味方の人物の体の共通の作り）。相手の攻撃の機会に 1 回引き、
-- 当たったら反応の猶予の後に構えて、構えの正面の当たりを被ダメージ 0・反応なしで防ぎ、押し戻される。決まりの計算は
-- ReplicatedStorage.Shared.TekiGuard、数値は Config.luau の TekiGuard 節。ここは体を動かすところ（構えのモーションと光、
-- 解く時刻の見届け、防いだときの音・輪・押し戻し）と、窓口で読む数だけを受け持つ。
-- 誰の体でも同じ決まりで構える（本人の依頼 2026-11-29「特別扱いの処理があったらやめて、共通化するように」）。体の持ち主
-- （JoninKotaiService・TsuijuService）は、機会かどうか（届く距離・向き・見通し）と、持ち主ごとの構えられない理由、構える前に
-- やめさせるもの（出している型）を渡す。
--
-- - 構える体は、持ち主の記録そのもの（Mi の欄を持つ表）。状態はその欄に書く
-- - 引く（hiku）: 構えられない理由があれば数えるだけ。当たったら、反応の猶予の後に構える（その間に構えられなくなったら消える）
-- - 構える（hajimeru）: その場に止まり、骨の体はガードのモーションをくり返し流し、モーションの無い体は体を光らせる。解く時刻は
--   防いだ当たりで延びるので、着いたら見直す。1 回でも防いでいて、持ち主が反撃すると答えたら、次の判断まで構えたまま渡す
-- - 受ける（ukeru）: 防げる種類の正面の当たりなら、ガードの音と輪を出して押し戻し、true を返す（持ち主は体力を減らさない）
-- - 解く（yameru）: 構えのモーションと光を止める。反応の猶予の間でも解ける

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Appearance = require(ReplicatedStorage.Shared.Appearance)
local Config = require(ReplicatedStorage.Shared.Config)
local GuardOshi = require(ReplicatedStorage.Shared.GuardOshi)
local Hamari = require(ReplicatedStorage.Shared.Hamari)
local MotionPlayer = require(ReplicatedStorage.Shared.MotionPlayer)
local Motions = require(ReplicatedStorage.Shared.Motions)
local Oshimodoshi = require(ReplicatedStorage.Shared.Oshimodoshi)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local TekiGuard = require(ReplicatedStorage.Shared.TekiGuard)
local Hanno = require(script.Parent.Hanno)
local Vfx = require(script.Parent.Vfx)

local Kamae = {}

-- 構えのモーションを切り替える秒
local MOTION_FADE_TIME = 0.1
-- ガードのモーションの無い体の、構えの光の色
local KAMAE_COLOR = Color3.fromRGB(150, 210, 255)

-- 構える体（持ち主の記録が持つ欄）
export type Mi = {
	id: string,
	model: Model,
	humanoid: Humanoid,
	root: BasePart,
	radius: number,
	body: Hanno.Body,
	-- ガードの状態。nil の体は構えない
	tekiGuard: TekiGuard.Jotai?,
	-- 構えのモーションと光、構えを数える連番（古い見届けを捨てる）
	kamaeTrack: AnimationTrack?,
	kamaeHikari: Instance?,
	kamaeBan: number,
	-- 防いだときの押し戻しの状態
	guardOshi: GuardOshi.Jotai,
	-- 解いた後に反撃するか（持ち主が次の判断で読んで消す）
	hangeki: boolean?,
}

-- 体の持ち主が渡すもの
export type Yado = {
	-- その体がまだ出ているか（消えた・出し直した後の古い見届けを捨てる）
	iru: (mi: Mi) -> boolean,
	-- 今、構えられない理由。構えられるなら nil（Kamae.riyuOf に持ち主ごとの理由を足して返す）
	riyu: (mi: Mi, now: number) -> string?,
	-- 引いた時と構える時に、出している型をやめさせる。kamaeru は構える時か（拠点の攻撃など、構えの間だけ止めるものもやめさせる）
	yamesaseru: (mi: Mi, now: number, kamaeru: boolean) -> (),
	-- 体のアニメーションの ID からトラックを引く
	trackOf: (mi: Mi, content: string) -> AnimationTrack,
	-- 1 回でも防いで構えを解くときに、反撃するか（する体は、次の判断まで構えたまま hangeki を立てて渡す）
	hangekiSuru: (mi: Mi) -> boolean,
	-- 正面で防いだときに呼ぶ（攻撃した相手を覚える、はめの見張りに数える）。choufuku は同じ命中の重複か
	fuseida: ((mi: Mi, attacker: Player?, now: number, choufuku: boolean) -> ())?,
}

-- 受ける当たり（防げるかを決めるのに要る分）
export type Uke = {
	-- 当たりの種類（Config.luau の TekiGuard 節の Fusegu の鍵）。種類の無い当たりは防がない
	kogeki: string?,
	origin: Vector3,
	reaction: Config.Reaction,
}

-- ガードの数（窓口 DumpTekiGuard・DumpTsuiju。キャラクター ID ごとで、体が消えても残す。#108）。kikai は引いた回数（ataru + hazure）、
-- kamae は構えた回数、kieta は当たったが構える前に反応や型で消えた回数、fuseida は防いだ当たりの数（同じ命中の重複は choufuku）、
-- soku は構えの間に正面の外から受けた当たりの数、dekinai は機会だったが構えられなかった理由ごとの数
export type Kazu = {
	kikai: number,
	ataru: number,
	hazure: number,
	kamae: number,
	kieta: number,
	fuseida: number,
	choufuku: number,
	soku: number,
	dekinai: { [string]: number },
	-- 反撃に出したチャージの型の ID ごとの数と、届く型が無くふだんの決まりへ戻した数
	hangeki: { [string]: number },
	hangekiNashi: number,
	-- 最後の構えの、実際に防いでいた秒（反撃へ渡す Tsunagi の間を含む。最大 TekiGuard.saidaiByo）と、始めてから解く判断までの秒、防いだ数。
	-- 最後の反撃の判断の結果（出したチャージの型の ID か Nashi）と、その時の次の型を選べる時刻までの秒（負ならもう選べる）
	saigoByo: number?,
	saigoKetteiByo: number?,
	saigoFuseida: number?,
	saigoHangeki: string?,
	saigoTsugiKata: number?,
}

Kamae.kazu = {} :: { [string]: Kazu }
-- 窓口 SetTekiGuard で上書きした開始率（キャラクター ID ごとと、全員の all）と、SetTekiGuardByo で上書きした構えの秒と間隔
-- （テストプレイを止めれば消える）
Kamae.ritsu = {} :: { [string]: number }
-- 出撃したステージの階級ごとの率の上書き（Config の TekiGuard 節の StageRitsu。出撃ごとに JoninKotaiService が入れ替える）
Kamae.stageRitsu = nil :: { [string]: number }?
Kamae.byo = {} :: {
	keizoku: number?,
	kankaku: number?,
	hanno: number?,
	hamari: Hamari.GuardParams?,
	iji: number?,
	joshi: number?,
}

-- キャラクター id のガードの数
function Kamae.kazuOf(id: string): Kazu
	local kazu = Kamae.kazu[id]
	if not kazu then
		kazu = {
			kikai = 0,
			ataru = 0,
			hazure = 0,
			kamae = 0,
			kieta = 0,
			fuseida = 0,
			choufuku = 0,
			soku = 0,
			dekinai = {},
			hangeki = {},
			hangekiNashi = 0,
		}
		Kamae.kazu[id] = kazu
	end
	return kazu
end

-- キャラクター id の今の開始率（窓口の上書きがあればそれ）。shuryo は役目（首領か）。mikata が true なら味方の将と付いてくる
-- 人物の率（Ritsu の Mikata。2026-12-15 の本人「味方の将はガード率50%」）
function Kamae.ritsuOf(id: string, shuryo: boolean, mikata: boolean?): number
	local params = Config.TekiGuard
	local kaita = Kamae.ritsu[id] or Kamae.ritsu.all
	if kaita then
		return kaita
	end
	if mikata then
		return params.Ritsu.Mikata
	end
	local kaikyu = TekiGuard.kaikyuOf(params, id, shuryo)
	local stage = Kamae.stageRitsu
	return if stage and stage[kaikyu] then stage[kaikyu] else params.Ritsu[kaikyu]
end

-- 体 mi が今、構えられない理由。構えられるなら nil（型・反応・飛んでいる間をキャンセルしない）。kataChu は型を出している最中か、
-- hoka は持ち主ごとの理由を返す関数（はめの用意・無敵・後ずさり・撤退など。無ければ nil）
function Kamae.riyuOf(mi: Mi, now: number, kataChu: boolean, hoka: (() -> string?)?): string?
	if mi.humanoid.Health <= 0 then
		return "Taore"
	elseif kataChu then
		return "Kata"
	elseif Hanno.busy(mi.body, now) then
		return "Hanno"
	end
	local riyu = if hoka then hoka() else nil
	if riyu then
		return riyu
	elseif mi.root.Anchored or mi.humanoid.FloorMaterial == Enum.Material.Air then
		return "Kuchu"
	end
	return nil
end

-- 構えを解く（反応の猶予の間でも）。構えのモーションと光を止める
function Kamae.yameru(mi: Mi, now: number)
	local jotai = mi.tekiGuard
	if not jotai or not (jotai.yoteiAt or jotai.kamaeMade) then
		return
	end
	mi.kamaeBan += 1
	-- 構えを解くのはここだけなので、実際に防いでいた秒（反撃へ渡す Tsunagi の間も含む）をここで残す
	local kamaeAt = jotai.kamaeAt
	if kamaeAt then
		local kazu = Kamae.kazuOf(mi.id)
		kazu.saigoByo = math.round((now - kamaeAt) * 100) / 100
		kazu.saigoFuseida = jotai.fuseida
	end
	mi.tekiGuard = TekiGuard.yameru(jotai, now, Kamae.byo.kankaku or Config.TekiGuard.Kankaku)
	local track = mi.kamaeTrack
	if track then
		mi.kamaeTrack = nil
		track:Stop(MOTION_FADE_TIME)
	end
	local hikari = mi.kamaeHikari
	if hikari then
		mi.kamaeHikari = nil
		hikari:Destroy()
	end
end

-- 構えを byo 秒始める。その場に止まり、骨の体はガードのモーションをくり返し流し、ID が 0 の体は体を光らせる
function Kamae.hajimeru(yado: Yado, mi: Mi, now: number, byo: number)
	local jotai = mi.tekiGuard
	if not jotai then
		return
	end
	yado.yamesaseru(mi, now, true)
	mi.kamaeBan += 1
	local ban = mi.kamaeBan
	local joshi = Kamae.byo.joshi or Config.TekiGuard.Joshi
	mi.tekiGuard = TekiGuard.kamaeru(jotai, now, byo, joshi)
	mi.hangeki = nil
	local kazu = Kamae.kazuOf(mi.id)
	kazu.kamae += 1
	Hanno.stopWalking(mi.body)
	local content, source = Motions.kamaeOf(mi.id, Appearance.motionBodyOf(mi.model))
	if content then
		local track = yado.trackOf(mi, content)
		track.Priority = Enum.AnimationPriority.Action
		MotionPlayer.play(track, { source = source, fade = MOTION_FADE_TIME, looped = true, hold = false })
		mi.kamaeTrack = track
	else
		mi.kamaeHikari = Vfx.glow(mi.model, KAMAE_COLOR, math.max(byo, joshi))
	end
	-- 解く時刻は防いだ当たりで延びるので、着いたら見直す。解いた時に 1 回でも防いでいたら、次の判断で反撃する
	local function mitodoke()
		if not yado.iru(mi) or mi.kamaeBan ~= ban then
			return
		end
		local at = os.clock()
		local ima = mi.tekiGuard
		if not ima then
			return
		end
		if TekiGuard.kamaeChu(ima, at) then
			task.delay((ima.kamaeMade :: number) - at, mitodoke)
			return
		end
		kazu.saigoKetteiByo = math.round((at - now) * 100) / 100
		if TekiGuard.hangekiSuru(ima) and yado.hangekiSuru(mi) then
			-- 反撃は次の判断で出す。その間（Tsunagi 秒まで）も構えたまま正面を防ぐ（解いた直後の 1 発でのけぞって反撃が消えないように。
			-- 2026-11-04 の Studio の連打で、アトザの反撃が 22 秒で 0 回だった）
			mi.hangeki = true
			local tsunagi = Config.TekiGuard.Tsunagi
			mi.tekiGuard = TekiGuard.tsunagu(ima, at, tsunagi)
			task.delay(tsunagi, function()
				if yado.iru(mi) and mi.kamaeBan == ban then
					Kamae.yameru(mi, os.clock())
				end
			end)
			return
		end
		Kamae.yameru(mi, at)
	end
	task.delay(byo, mitodoke)
end

-- 相手（位置 aite・攻撃の向き aiteMuki）が始めた攻撃の段 timeline が、体 mi のガードを引く機会か（届く距離で向き合っていて、
-- 見通せる。TekiGuard.hikuKikai）。mitooshi は、その体の軍の見通し（道の障壁の壁と、その軍を止める落石の岩。持ち主が渡す）。
-- 誰の体でも、壁や岩の向こうの相手には構えない（#215）
function Kamae.kikaiKa(
	mi: Mi,
	timeline: Config.ActionTimeline,
	aite: Vector3,
	aiteMuki: Vector3,
	mitooshi: (ax: number, az: number, bx: number, bz: number) -> boolean
): boolean
	local root = mi.root
	return TekiGuard.hikuKikai(
		Config.TekiGuard,
		root.Position,
		root.CFrame.LookVector,
		mi.radius,
		aite,
		aiteMuki,
		timeline,
		mitooshi
	)
end

-- 機会になった体 mi のガードを 1 回引く（機会かどうかは持ち主が先に確かめる。Kamae.kikaiKa）。ritsu は開始率、roll は 0 以上 1 未満の乱数。
-- 構えられないときの理由は数えるだけで引かない。当たったら、反応の猶予の後に構える
function Kamae.hiku(yado: Yado, mi: Mi, now: number, ritsu: number, roll: number)
	local jotai = mi.tekiGuard
	if not jotai then
		return
	end
	local params = Config.TekiGuard
	local hanno = Kamae.byo.hanno or params.Hanno
	local kazu = Kamae.kazuOf(mi.id)
	local riyu = yado.riyu(mi, now)
	if riyu then
		kazu.dekinai[riyu] = (kazu.dekinai[riyu] or 0) + 1
		return
	end
	local tsugi, kuji = TekiGuard.hiku(jotai, now, ritsu, roll, hanno)
	if kuji == "Mada" then
		return
	end
	kazu.kikai += 1
	if kuji == "Hazure" then
		kazu.hazure += 1
		return
	end
	kazu.ataru += 1
	-- ここで型の最中なのは、構えを妨げない型だけ。反応の猶予の間も振り続けないよう、引いた時にやめる（#102）
	yado.yamesaseru(mi, now, false)
	mi.tekiGuard = tsugi
	mi.kamaeBan += 1
	local ban = mi.kamaeBan
	task.delay(hanno, function()
		if not yado.iru(mi) or mi.kamaeBan ~= ban then
			return
		end
		local at = os.clock()
		if yado.riyu(mi, at) then
			Kamae.kazuOf(mi.id).kieta += 1
			Kamae.yameru(mi, at)
		else
			Kamae.hajimeru(yado, mi, at, Kamae.byo.keizoku or params.Keizoku)
		end
	end)
end

-- 構えで当たり hit を受ける（持ち主が体力を減らす前に聞く。#108）。防げる種類の正面の当たりなら、ガードの音と輪を出して
-- 押し戻し、true を返す（持ち主はダメージ 0・反応なしにする）。同じ命中の重複は音も押し戻しも数えもせず、防いだことだけ返す。
-- 正面の外の当たりと、構えていないときは false（今までどおり被弾する）
function Kamae.ukeru(yado: Yado, mi: Mi, hit: Uke, attacker: Player?): boolean
	local jotai = mi.tekiGuard
	local params = Config.TekiGuard
	if not jotai or not TekiGuard.fusegeru(params, hit.kogeki) then
		return false
	end
	local now = os.clock()
	local root = mi.root
	local position = root.Position
	local kazu = Kamae.kazuOf(mi.id)
	if not TekiGuard.fusegu(params, jotai, now, position, root.CFrame.LookVector, hit.origin) then
		if TekiGuard.kamaeChu(jotai, now) then
			kazu.soku += 1
		end
		return false
	end
	local oshiJotai, kekka = GuardOshi.kimeru(Config.Guard.Oshi, mi.guardOshi, now, hit.origin, hit.reaction)
	mi.guardOshi = oshiJotai
	local fuseida = yado.fuseida
	if fuseida then
		fuseida(mi, attacker, now, kekka.choufuku)
	end
	if kekka.choufuku then
		kazu.choufuku += 1
		return true
	end
	kazu.fuseida += 1
	-- 後の段で引き直さず、防ぐたびに残りを延ばす（上限まで）
	mi.tekiGuard = TekiGuard.uketa(jotai, now, Kamae.byo.iji or params.Iji)
	SoundPlayer.playAt("Guard", root)
	Vfx.tekiGuard(position, Oshimodoshi.direction(position, hit.origin, root.CFrame.LookVector), mi.radius)
	Hanno.guardOshi(mi.body, hit.origin, now, kekka.kyori, kekka.byo)
	return true
end

return Kamae
