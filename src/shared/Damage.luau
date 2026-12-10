--!strict
-- プレイヤーの被ダメージの判定。受ける側の状態と攻撃から、無敵・防御の軽減・反応・奥義ゲージの増加を決める。
-- サーバーの被ダメージの窓口（DamageService）が使う。時刻は引数で受け取り、Roblox の API は使わない。
--
-- - 奥義の最中、緊急回避を始めてから Invulnerable 秒、ガードカウンターの成功から命中の HogoAto 秒後まで（行動の開始から数える。GuardCounterJikan。#56 の PM判断
--   2026-10-24 13:34）、出現直後の ForceField を持つ間は無敵で、何も起きない
-- - ガードを押している間の、ガードの最中（ガードで受けた硬直を含む）に正面から受けた攻撃は、被ダメージ 0 で短い硬直だけ起こす。
--   ガードできない攻撃（秘計の火や爆発）は、ガードの最中でも受ける。地上なら攻撃元から離れる水平の向き（oshimodoshi）も返す
--   （#56 の PM判断 2026-11-04 20:47。距離と秒は GuardOshi.luau、動かすのは窓口。防いだ同じ1撃を移動の後に測り直さない）
-- - ガードを離した後に残ったガードで受けた硬直の最中は、ガードの最中とみなさない。正面からの攻撃もガードしていないときと同じに
--   受け（被ダメージ・奥義ゲージと、のけぞり・ダウンの決まり）、硬直をやり直さない（#56 の PM判断 2026-10-27 13:51 の2。
--   離したのに硬直をやり直し続けて動けず、無傷のままにしない）。硬直そのものは縮めず、明けたら待機に戻る
-- - 与ダメージは Stats.damage で求め、威力を受ける側の防御で軽減する
-- - のけぞりは、明けてから FlinchImmunity 秒の間は起こさない（ダメージは受ける）。のけぞらない間を貫く攻撃（tsuranuku。連撃の 2 段目と
--   無双。#108 の PM判断 2026-11-04 07:34）は、その間でものけぞらせる。無敵・ガード・鬼神化は貫かない
-- - のけぞらない状態（秘計の鬼神化）では、のけぞりを起こさない（ダメージは受け、吹き飛びと打ち上げはダウンになる）。
--   のけぞりの攻撃を受けたら踏ん張ったこと（funbari）を返し、窓口が「当たったが耐えた」の見た目を出す
-- - 被弾では、地上でのけぞりを始めた当たりだけ、攻撃元から離れる水平の向き（oshimodoshi）を返し、窓口が小さく押し戻す
--   （#99 の PM判断 2026-10-23）。のけぞらない間・鬼神化・無敵・ダウン・空中・反応の無い攻撃では押し戻さないので、
--   囲まれて続けて当たっても、押し戻しはのけぞり1回に1回で、動けない時間（のけぞり）を延ばさない
-- - 吹き飛びと打ち上げはダウンにする。ダウンと起き上がりの間と、その後の GetUpInvulnerable 秒は無敵
-- - 吹き飛ばす当たり（futtobi。無双の最終段と、敵キャラの 3 段目とチャージ）でダウンしたら、攻撃元から離れる水平の向き（futtobi）を返し、窓口が体ごと飛ばす
--   （#108 の PM判断 2026-11-04 21:04・22:45。初速は MusouFuttobi.luau）。ガード・無敵・のけぞりの当たりでは飛ばさない
-- - 気絶の攻撃（カルマの瞳術。#108 の PM判断 2026-11-02 23:00）はその場で Kizetsu を始める（飛ばさない。#108 の PM判断 2026-11-05 18:38）。明けてから
--   （起こされてからも）KizetsuImmunity 秒の間は気絶せず、のけぞりの扱いにする。鬼神化は気絶せず、被害だけで踏ん張る。
--   気絶の間に攻撃を受けたら起きる（吹き飛びと打ち上げはダウン、ほかはのけぞり。のけぞらない間でも、鬼神化でものけぞる）ので、気絶のまま続けて当てられない
-- - 奥義ゲージは、受けたダメージ × GainPerDamageTaken だけ溜まる
-- 数値は Config.luau の Damage 節・Guard 節・GuardCounter 節・KinkyuKaihi 節・Action 節にある。

local ActionState = require("./ActionState")
local Config = require("./Config")
local Guard = require("./Guard")
local GuardCounter = require("./GuardCounter")
local GuardCounterJikan = require("./GuardCounterJikan")
local Stats = require("./Stats")

export type Reaction = Config.Reaction

-- 攻撃1回ぶん
export type Attack = {
	-- 攻撃元の位置
	origin: vector,
	-- 受ける側の防御で軽減する前のダメージ
	power: number,
	reaction: Reaction,
	-- ガードで防げるか。省くと true（秘計の火や爆発は false）
	guardable: boolean?,
	-- ガードを割る当たりか（#402。部隊の飛び道具の鉄砲）。省くと false。正面のガードで受けると、防ぐ代わりにガードが割れて
	-- 大きな隙（Config.luau の Action 節の GuardWare）ができる。ガードしていなければ、ほかの当たりと同じ
	guardWaru: boolean?,
	-- のけぞらない間（FlinchImmunity）を貫くか。省くと false
	tsuranuku: boolean?,
	-- 吹き飛ばす当たりなら、技の吹き飛ばす強さ（Knockback）。省くとその場で倒れる
	futtobi: number?,
	-- のけぞりの押し戻しの倍率（Config.luau の HitDef の Oshi。将の型の当たり。#251）。省くと 1。負なら攻撃元へ引き寄せる。
	-- 受け方（resolve）は変えず、動かす距離と向きだけを窓口（DamageService）が Oshimodoshi.oshiOf で決める
	oshi: number?,
	-- 攻撃した側の名札（確認用の記録だけに使う。受け方は変えない。下忍は「Genin:<部隊 ID>」。#159）
	moto: string?,
	-- 遠くからの当たりか（#476。部隊の飛び道具・狙撃）。省くと false。受け方は変えず、体力が減った時に窓口（DamageService）が
	-- 受けた人へ出どころ origin を知らせる（画面の端の撃たれた向きの印。UtaretaMuki.luau）
	tooku: boolean?,
}

-- 受ける側の状態
export type Defender = {
	-- 今の行動と、それを始めた時刻。action が nil なら待機
	action: string?,
	startedAt: number,
	-- 今の行動のタイムライン。ガードカウンターの無敵の長さを案ごとに決める。省くと既定の案
	timeline: Config.ActionTimeline?,
	defense: number,
	-- 出現直後の ForceField を持っているか
	forceField: boolean,
	-- 無敵が切れる時刻
	invulnerableUntil: number,
	-- のけぞらない間が切れる時刻
	flinchImmuneUntil: number,
	-- 気絶しない間が切れる時刻。省くと 0
	kizetsuImmuneUntil: number?,
	-- のけぞらない状態か（秘計の鬼神化）。省くと false
	noFlinch: boolean?,
	-- ガードのボタンを押しているか。省くと押している（ガードの最中なら押したまま）。false なら、ガードを離した後に残った
	-- ガードで受けた硬直の最中も、ガードで防がない
	guardHeld: boolean?,
	-- 受ける側の位置と向き。ガードの正面の判定と押し戻す向きに使う
	position: vector,
	facing: vector,
	-- ジャンプや落下で空中にいるか。省くと false（地上）。押し戻すのは地上だけ
	airborne: boolean?,
}

-- GuardWare は、ガードを割る当たりを正面のガードで受けて割られた（#402）
export type Result = "Hit" | "Invulnerable" | "Guard" | "GuardWare"

export type Outcome = {
	result: Result,
	-- 体力から引く量
	amount: number,
	-- 反応として始める行動（Flinch・Kizetsu・Down・GuardHit・GuardWare）。中断しないなら nil
	action: string?,
	-- 奥義ゲージの増加
	gauge: number,
	-- この攻撃を受けた後の、無敵とのけぞらない間が切れる時刻
	invulnerableUntil: number,
	flinchImmuneUntil: number,
	kizetsuImmuneUntil: number,
	-- 押し戻す水平の向き（長さ 1）。押し戻さないなら nil。距離と秒数は、のけぞりは Config.luau の Damage 節の
	-- OshimodoshiDistance・OshimodoshiDuration、ガード（result が Guard）は Guard 節の Oshi（GuardOshi.luau）
	oshimodoshi: vector?,
	-- 体ごと飛ばす水平の向き（長さ 1。吹き飛ばす当たりでダウンしたときだけ）。初速は MusouFuttobi.luau
	futtobi: vector?,
	-- のけぞらない状態（鬼神化）で、のけぞりの攻撃を受けて踏ん張ったか（「当たったが耐えた」の見た目を出す）
	funbari: boolean,
}

local Damage = {}

Damage.reactions = { "None", "Flinch", "Knockback", "Launch", "Kizetsu" } :: { Reaction }

local EPSILON = 1e-6

-- 最中は無敵になる行動
local INVULNERABLE_ACTIONS: { [string]: boolean } = {
	Ougi = true,
}

-- 最中は正面からの攻撃を防ぐ行動
local GUARD_ACTIONS: { [string]: boolean } = {
	Guard = true,
	GuardHit = true,
}

-- ガードを押している間のガードの最中に、正面から来たガードで防げる攻撃か。
-- 下忍の斬りは、プレイヤーはここで防げる。将と付いてくる人物は防がない（TekiGuard.fusegeru。種類の無い当たり）。この差は残す
-- （PM の仮の判断 2026-12-01 #226。「下忍の斬りで将を止めない」（#99 の PM判断 2026-10-30）と同じ向き）
function Damage.isGuarded(defender: Defender, attack: Attack): boolean
	if attack.guardable == false or defender.action == nil or not GUARD_ACTIONS[defender.action] then
		return false
	end
	if defender.guardHeld == false then
		-- ガードを離した後に残ったガードで受けた硬直（#56）
		return false
	end
	return Guard.isFront(defender.position, defender.facing, attack.origin, Config.Guard.Angle)
end

-- 攻撃を受け付けない状態か
function Damage.isInvulnerable(defender: Defender, now: number): boolean
	if defender.forceField or now < defender.invulnerableUntil then
		return true
	end
	if defender.action == "KinkyuKaihi" then
		return now - defender.startedAt < Config.KinkyuKaihi.Invulnerable
	elseif defender.action == GuardCounter.ACTION then
		return GuardCounterJikan.isMuteki(defender.timeline or GuardCounterJikan.timelineOf(), now - defender.startedAt)
	end
	return defender.action ~= nil and INVULNERABLE_ACTIONS[defender.action] == true
end

-- position に立って facing を向いている受ける側を、攻撃元 origin から離す水平の向き（長さ 1）。
-- 攻撃元と重なっているときは向いている向きの後ろ。どちらも決まらなければ nil
function Damage.oshimodoshiMuki(position: vector, facing: vector, origin: vector): vector?
	local away = vector.create(position.x - origin.x, 0, position.z - origin.z)
	if vector.magnitude(away) >= EPSILON then
		return vector.normalize(away)
	end
	local back = vector.create(-facing.x, 0, -facing.z)
	if vector.magnitude(back) >= EPSILON then
		return vector.normalize(back)
	end
	return nil
end

-- 攻撃を受けた結果。引数の表は書き換えない
function Damage.resolve(defender: Defender, attack: Attack, now: number): Outcome
	local outcome: Outcome = {
		result = "Invulnerable",
		amount = 0,
		action = nil,
		gauge = 0,
		invulnerableUntil = defender.invulnerableUntil,
		flinchImmuneUntil = defender.flinchImmuneUntil,
		kizetsuImmuneUntil = defender.kizetsuImmuneUntil or 0,
		oshimodoshi = nil,
		funbari = false,
	}
	if Damage.isInvulnerable(defender, now) then
		return outcome
	end
	if Damage.isGuarded(defender, attack) then
		-- ガードを割る当たりは、防ぐ代わりに割れて大きな隙ができる（#402）。押し戻さず、ガードの成功にもしない
		-- （ガードカウンターの機会にならない）。通すダメージは Guard 節の WareDamage の割合（0 なら通さない）
		if attack.guardWaru then
			outcome.result = "GuardWare"
			outcome.action = "GuardWare"
			outcome.amount = Stats.damage(1, attack.power, defender.defense) * math.max(Config.Guard.WareDamage, 0)
			outcome.gauge = outcome.amount * Config.Ougi.GainPerDamageTaken
			return outcome
		end
		outcome.result = "Guard"
		outcome.action = "GuardHit"
		if not defender.airborne then
			outcome.oshimodoshi = Damage.oshimodoshiMuki(defender.position, defender.facing, attack.origin)
		end
		return outcome
	end

	outcome.result = "Hit"
	outcome.amount = Stats.damage(1, attack.power, defender.defense)
	outcome.gauge = outcome.amount * Config.Ougi.GainPerDamageTaken

	local reaction = attack.reaction
	local kizetsuChu = defender.action == "Kizetsu"
	if reaction == "Kizetsu" then
		-- 鬼神化は気絶せず踏ん張る（#108 の PM判断 2026-11-05 18:38）。気絶の後に鬼神化した相手は、ほかの攻撃と同じに下で起きる
		if defender.noFlinch and not kizetsuChu then
			outcome.funbari = true
			return outcome
		end
		if now >= outcome.kizetsuImmuneUntil and not kizetsuChu then
			outcome.action = "Kizetsu"
			outcome.kizetsuImmuneUntil = now
				+ ActionState.duration(Config.Action.Kizetsu)
				+ Config.Damage.KizetsuImmunity
			return outcome
		end
		reaction = "Flinch"
	end
	-- 気絶の間に受けた攻撃は起こす。反応の無い攻撃（None）も、のけぞらない間でも
	if kizetsuChu and reaction ~= "Knockback" and reaction ~= "Launch" then
		outcome.action = "Flinch"
		outcome.flinchImmuneUntil = now + ActionState.duration(Config.Action.Flinch) + Config.Damage.FlinchImmunity
		-- 起こされた分だけ早く明けるので、気絶しない間は今から数え直す
		outcome.kizetsuImmuneUntil = now + ActionState.duration(Config.Action.Flinch) + Config.Damage.KizetsuImmunity
	elseif reaction == "Flinch" then
		if defender.noFlinch then
			-- 鬼神化は踏ん張る。のけぞらず、押し戻さない
			outcome.funbari = true
		elseif now >= defender.flinchImmuneUntil or attack.tsuranuku then
			outcome.action = "Flinch"
			outcome.flinchImmuneUntil = now + ActionState.duration(Config.Action.Flinch) + Config.Damage.FlinchImmunity
			if not defender.airborne then
				outcome.oshimodoshi = Damage.oshimodoshiMuki(defender.position, defender.facing, attack.origin)
			end
		end
	elseif reaction == "Knockback" or reaction == "Launch" then
		outcome.action = "Down"
		-- ダウンと起き上がりの間の無敵はプレイヤーだけ（この判定はプレイヤーの被ダメージにだけ使う）。将は倒れている間も当たる。
		-- この差は残す（PM の仮の判断 2026-12-01 #226。敵への追い打ちは残す）
		outcome.invulnerableUntil = now
			+ ActionState.duration(Config.Action.Down)
			+ ActionState.duration(Config.Action.GetUp)
			+ Config.Damage.GetUpInvulnerable
		if attack.futtobi then
			outcome.futtobi = Damage.oshimodoshiMuki(defender.position, defender.facing, attack.origin)
		end
	end
	return outcome
end

return Damage
