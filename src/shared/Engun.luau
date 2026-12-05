--!strict
-- 近くの味方への短い加勢（#102 の PM判断 2026-11-21・2026-11-27）。Roblox の API は使わない。
--
-- 味方軍の上忍と首領は、持ち場（率いる部隊の位置）を守りながら、近くで実戦の最中の敵軍の将（上忍・首領）へ短く加勢する。
-- - 候補: 敵軍の将が実戦の最中（jissenKa。狙う相手を持つか、Kioku 秒以内に攻撃を受けた）で、加勢する側から KohoHani 以内
-- - 続ける: いったん加勢に入った相手（枠を持っている）は、RidatsuHani まで離れても続ける。超えたら離れる
--   （持ち場からの上限は、呼ぶ側の追いかける範囲がそのまま効く）
-- - 枠: 敵軍の将 1 人に、味方軍の将は ShoWaku 人まで（全軍で囲まない）。空いたら近くの別の将が入れる
-- - 兵の枠（HeiWaku）は、部隊を率いる敵軍の将へ斬りかかる味方軍の下忍の体の上限（単騎の将の Tanki 節の Kogekisha とは別）
-- 与えるダメージは、将の型の威力に ShoBairitsu を掛けて、将への正規の被ダメージの受け口（JoninService.damage）へ渡す
--
-- ほかに戦う相手のいない将（#361 の PM判断 2026-12-05 20:21。本人「岩爺だけになったとき、餡音・結・令・紫苑は戦わず近くで
-- 棒立ちしていた」）。決まりは 1 つ:「狙える敵の下忍の体がいない将は、近くの敵将へ向かう」（neraiOf）。
-- - 上の候補・枠（道中の決まり）は、ほかに戦う相手（狙える敵軍の下忍の体）がいる将にだけ効かせる（道中は今のまま）
-- - ほかに戦う相手のいない将は、枠を数えず、候補の距離（KohoHani）と実戦の最中の条件も受けずに、AiteNashiHani 以内の
--   敵軍の将へ向かう（上忍と首領の個体は、持ち場からの上限 = 呼ぶ側の追いかける範囲がそのまま効く）
-- - 味方軍の上忍と首領の個体（JoninKotaiService）と、付いてくる人物（TsuijuService。Tsuiju.hitoSakiOf）が同じ neraiOf を通る。
--   付いてくる人物の道中の決まりは、陣からの距離（Tsuiju 節の SemeHani）。ステージ・人物・敵軍の将では分けない
-- - 威力は、同じ敵軍の将へ向かっている味方軍の将の人数で 1 人分（ShoBairitsu）を割る（iryokuOf の ninzu。合計を今と大きく
--   変えない）。ほかに戦う相手がいなくて向かった将は、とどめを刺さない（呼ぶ側が Tsuiju.shoHeDamageOf を通す。#214）

local Config = require("./Config")

local Engun = {}

export type Params = Config.EngunSection

-- 敵軍の将ごとの、加勢に入っている味方軍の将の ID の一覧（入った順）
export type Waku = { [string]: { string } }

-- 敵軍の将が実戦の最中か。neratteiru は狙う相手を持つか、lastAttackedAt は最後に攻撃を受けた時刻（無ければ nil）
function Engun.jissenKa(neratteiru: boolean, now: number, lastAttackedAt: number?, params: Params?): boolean
	local p = params or Config.Engun
	if neratteiru then
		return true
	end
	return lastAttackedAt ~= nil and now - lastAttackedAt <= p.Kioku
end

-- 加勢する側から距離 kyori の敵軍の将が、加勢の相手になるか。motteiru はその将の枠をすでに持っているか
function Engun.kohoKa(kyori: number, motteiru: boolean, jissen: boolean, params: Params?): boolean
	local p = params or Config.Engun
	if not jissen then
		return false
	end
	return kyori <= (if motteiru then p.RidatsuHani else p.KohoHani)
end

-- 枠 waku の中で、敵軍の将 teki の枠を味方軍の将 mikata が持っているか
function Engun.motteiru(waku: Waku, teki: string, mikata: string): boolean
	local list = waku[teki]
	return list ~= nil and table.find(list, mikata) ~= nil
end

-- 敵軍の将 teki の枠に、味方軍の将 mikata が入れるか（すでに持っているか、空きがある）
function Engun.haireru(waku: Waku, teki: string, mikata: string, params: Params?): boolean
	local p = params or Config.Engun
	local list = waku[teki]
	if not list then
		return p.ShoWaku > 0
	end
	return table.find(list, mikata) ~= nil or #list < p.ShoWaku
end

-- 味方軍の将 mikata の持つ枠を、敵軍の将 teki だけにする（teki が nil ならぜんぶ手放す）。waku を書き換える。
-- 入れなければ（枠がいっぱい）何も持たせず false
function Engun.kimeru(waku: Waku, mikata: string, teki: string?, params: Params?): boolean
	for id, list in waku do
		if id ~= teki then
			local at = table.find(list, mikata)
			if at then
				table.remove(list, at)
			end
			if #list == 0 then
				waku[id] = nil
			end
		end
	end
	if not teki then
		return true
	end
	if not Engun.haireru(waku, teki, mikata, params) then
		return false
	end
	local list = waku[teki]
	if not list then
		list = {}
		waku[teki] = list
	end
	if not table.find(list, mikata) then
		table.insert(list, mikata)
	end
	return true
end

-- 集合 teki（場にいる敵軍の将の ID）に無い将の枠と、集合 mikata（場にいる味方軍の将の ID）に無い将の持つ枠を捨てる。
-- waku を書き換える
function Engun.soji(waku: Waku, teki: { [string]: boolean }, mikata: { [string]: boolean })
	for id, list in waku do
		if not teki[id] then
			waku[id] = nil
			continue
		end
		for i = #list, 1, -1 do
			if not mikata[list[i]] then
				table.remove(list, i)
			end
		end
		if #list == 0 then
			waku[id] = nil
		end
	end
end

-- 将の型の威力 power から、敵軍の将へ渡す威力（防御で軽減する前）。ninzu は、同じ敵軍の将へ向かっている味方軍の将の人数
-- （自分を含む。省くか 1 以下なら 1 人分のまま）。2 人以上なら 1 人分を人数で割る（#361。向かっている全員の合計が 1 人分。
-- 受け口の与ダメージの下限 = Stats 節の MinDamage は 1 撃ごとに効くので、割った後が下限より小さい型は合計が増える）
function Engun.iryokuOf(power: number, params: Params?, ninzu: number?): number
	local p = params or Config.Engun
	local waru = ninzu or 1
	if waru < 1 then
		waru = 1
	end
	return math.max(0, power * p.ShoBairitsu / waru)
end

-- 味方の将（上忍と首領の個体・付いてくる人物）が敵軍の将を狙う理由（#361）。Dochu は道中の決まり（ほかに戦う相手がいても
-- 狙える。上忍と首領の個体は加勢の枠、付いてくる人物は陣からの距離）、AiteNashi は、ほかに戦う相手がいないので向かう
export type Nerai = "Dochu" | "AiteNashi"

export type NeraiJokyo = {
	-- 味方の将から敵軍の将までの水平の距離
	kyori: number,
	-- ほかに戦う相手（狙える敵軍の下忍の体）がいるか
	aiteAri: boolean,
	-- 道中の決まりで狙えるか（呼ぶ側の今までの決まり。上忍と首領の個体は kohoKa と haireru、付いてくる人物は陣から
	-- SemeHani 以内）
	dochu: boolean,
	-- 瀕死か（付いてくる人物。瀕死の間は近づかない。上忍と首領の個体は false）
	hinshi: boolean,
}

-- 味方の将が敵軍の将を狙ってよいかと、その理由（狙わなければ nil）。上忍と首領の個体も付いてくる人物もここを通る（#361）。
-- - 瀕死の間は狙わない
-- - ほかに戦う相手がいなければ、AiteNashiHani 以内の敵軍の将を狙う（AiteNashi。枠・候補の距離・実戦の最中・陣からの距離を
--   見ない。枠も持たない）
-- - それ以外は、道中の決まりで狙える相手だけ（Dochu。ほかに戦う相手のいる将は、今までの決まりのまま）
function Engun.neraiOf(jokyo: NeraiJokyo, params: Params?): Nerai?
	local p = params or Config.Engun
	if jokyo.hinshi then
		return nil
	end
	if not jokyo.aiteAri and jokyo.kyori <= p.AiteNashiHani then
		return "AiteNashi"
	end
	return if jokyo.dochu then "Dochu" else nil
end

-- 味方軍の将 mikata が、敵軍の将 teki を理由 nerai で狙う（teki か nerai が nil なら、敵軍の将を狙わない）ときの枠の持ち直しと、
-- 持ち直した後の理由。枠を持つのは道中の決まり（Dochu）で入った将だけで、枠がいっぱいで入れなければ理由も nil（狙っても
-- 当てない）。ほかに戦う相手がいなくて向かった将（AiteNashi）は、持っていた枠を手放して、枠を数えない。waku を書き換える
function Engun.neraiKimeru(waku: Waku, mikata: string, teki: string?, nerai: Nerai?, params: Params?): Nerai?
	local riyu = if teki then nerai else nil
	local motta = Engun.kimeru(waku, mikata, if riyu == "Dochu" then teki else nil, params)
	return if riyu == "Dochu" and not motta then nil else riyu
end

-- 理由 nerai で向かった将が、とどめを刺さない側か（#361。ほかに戦う相手がいなくて向かった将。呼ぶ側が Tsuiju.shoHeDamageOf を
-- 通す）。道中の決まりで入った味方軍の将の加勢は今までどおり（#214 の PM判断 2026-11-30 の「今のまま」）
function Engun.todomeNashi(nerai: Nerai?): boolean
	return nerai == "AiteNashi"
end

return Engun
