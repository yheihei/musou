--!strict
-- 型の速さ（#426 の本人の依頼 2026-12-08「伊賀3の名前付きの敵武将、全体的な速度を今の1.2倍にして」）。将の強さの組
-- （Config.luau の Stats 節の TsuyosaKumi。部隊の tsuyosa と、首領の shuryoTsuyosa）の欄 KataHayasa で、型の表の秒を書き換えずに
-- 型を速く出す。人物・ステージでは分けない（同じ人物の同じ表でも、組の無い出方は今までどおり）。Roblox の API は使わない
-- （個体へ Attribute を読み書きする関数は、渡された個体の GetAttribute・SetAttribute を呼ぶだけ）。
--
-- - 速さは「型の実時間 → 元の表の時間」の区分的な写し（Utsushi）1 つで決める。始めの tobai 秒は等倍（実時間 = 表の時間）で、
--   その後は実時間 1 秒で表の時間が hayasa 秒進む
-- - 通常の型は tobai が 0（全体が hayasa 倍）。大技（見てから避ける型。型の欄の MusouHatsudo か Charge。ogataKa）は tobai が
--   予備動作の長さで、予兆は今の長さのまま、判定と後隙だけが hayasa 倍になる（PM方針「敵の大技は予兆から着弾まで見える」）
-- - サーバーの判定の秒（Kata.timelineOf が timelineOf で写す）・骨の動きの流す秒（UgokiController が motoOf で引く）・型の演出の
--   秒（描く側が Kata.timelineOf に同じ速さを渡す）は、どれもこの写しを通る。判定の実時間を motoOf で戻すと表の判定の時刻に
--   なるので、当たりの瞬間の骨の姿は速さ 1 の時と同じ（KataHayasa.spec.luau）
-- - 折れ目（tobai）は予備動作の終わりより後に置かない。判定はどれも予備動作の後に出るので、判定の遅れ（Delay）と間隔
--   （Interval）は一律に hayasa で割った値になり、今までのタイムラインの形（Startup + Delay + 回数 × Interval）で表せる
-- - サーバーは型の始めに、写しを個体の Attribute（HAYASA・TOBAI）に書く（JoninKotaiService）。等倍の型では消す。型の演出と
--   骨の動きの始めの Attribute（Kusari.AT・Ugoki.AT）より先に書く

local ActionState = require("./ActionState")
local Config = require("./Config")
local Stats = require("./Stats")

local KataHayasa = {}

-- 型の実時間から元の表の時間への写し。tobai は等倍の間（型を出し始めてからの秒）、hayasa はその後の速さ（1 より大きいと速い）
export type Utsushi = {
	tobai: number,
	hayasa: number,
}

-- 強さの組の欄の名前（Config.luau の Stats 節の TsuyosaKumi の組に書く。能力値ではない）
KataHayasa.KOMOKU = "KataHayasa"

-- 個体の Attribute。型の速さ（等倍なら無い）と、等倍の間の秒（無ければ 0）
KataHayasa.HAYASA = "KataHayasa"
KataHayasa.TOBAI = "KataTobai"

-- 人物 hitoId の型の速さ。人物の標準の速さ（Stats 節の HitoHayasa の KataHayasa）があればそれ、無ければ強さの組 tsuyosa の値
-- （bairitsuOf）。標準の速さを持つ人物は、ステージや立場（組）によらず同じ型の速さ
function KataHayasa.hitoBairitsuOf(hitoId: string, tsuyosa: string?): number
	local hito = Stats.hitoHayasaOf(hitoId)
	if hito and hito.KataHayasa > 0 then
		return hito.KataHayasa
	end
	return KataHayasa.bairitsuOf(tsuyosa)
end

-- 強さの組 tsuyosa の型の速さ。組の無い将・表に無い組・欄の無い組・正でない値は 1（今までどおり）
function KataHayasa.bairitsuOf(tsuyosa: string?, hyo: { [string]: { [string]: number } }?): number
	local kumi = if tsuyosa then (hyo or Config.Stats.TsuyosaKumi)[tsuyosa] else nil
	local hayasa = if kumi then kumi[KataHayasa.KOMOKU] else nil
	return if hayasa and hayasa > 0 then hayasa else 1
end

-- 型 def が大技（見てから避ける型）か。無双乱舞（発動音の型。MusouHatsudo）とチャージ扱いの型（Charge）と、狙撃の帯を引く型
-- （Sogeki。#409。帯の秒は飛び道具の行の値で、速い組でも縮めない。#483）。人物では分けない
function KataHayasa.ogataKa(def: Config.KataDef): boolean
	return def.MusouHatsudo == true or def.Charge == true or def.Sogeki ~= nil
end

-- 予備動作が yobi 秒（攻撃の速さで割った後）の型を、速さ hayasa で出すときの写し。大技（ogata）は予備動作の間を等倍にする。
-- 速さが 1・無い・正でないなら nil（写さない。今までどおり）
function KataHayasa.utsushiOf(ogata: boolean, yobi: number, hayasa: number?): Utsushi?
	if not hayasa or hayasa == 1 or hayasa <= 0 then
		return nil
	end
	return { tobai = if ogata then math.max(yobi, 0) else 0, hayasa = hayasa }
end

-- 型を出し始めてからの実時間 jitsu 秒の、元の表の時間（骨の動きを引く秒）。写しが無ければそのまま
function KataHayasa.motoOf(utsushi: Utsushi?, jitsu: number): number
	if not utsushi or jitsu <= utsushi.tobai then
		return jitsu
	end
	return utsushi.tobai + (jitsu - utsushi.tobai) * utsushi.hayasa
end

-- 元の表の時間 moto 秒が来る、型を出し始めてからの実時間（motoOf の逆）。写しが無ければそのまま
function KataHayasa.jitsuOf(utsushi: Utsushi?, moto: number): number
	if not utsushi or moto <= utsushi.tobai then
		return moto
	end
	return utsushi.tobai + (moto - utsushi.tobai) / utsushi.hayasa
end

-- 元の表の時間の区間 kara〜made に、実時間が何倍の速さで進むか（区間の表の長さ ÷ 実時間の長さ）。長さの無い区間は 1。
-- 型の中の向き直り（追尾）の速さに掛けて、秒が縮んでも向き直れる角度を同じにする
function KataHayasa.hiOf(utsushi: Utsushi?, kara: number, made: number): number
	local jitsu = KataHayasa.jitsuOf(utsushi, made) - KataHayasa.jitsuOf(utsushi, kara)
	return if made > kara and jitsu > 0 then (made - kara) / jitsu else 1
end

-- 元の表のタイムライン moto（攻撃の速さで割った後）を、写しで実時間に直したタイムライン。写しが無ければ moto をそのまま返す。
-- 予備動作・判定・後隙の境と判定の時刻を 1 つずつ jitsuOf で写すので、実時間の判定の時刻を motoOf で戻すと表の時刻になる
function KataHayasa.timelineOf(moto: ActionState.Timeline, utsushi: Utsushi?): ActionState.Timeline
	if not utsushi then
		return moto
	end
	local function jitsu(t: number): number
		return KataHayasa.jitsuOf(utsushi, t)
	end
	local yobi = moto.Startup
	local hantei = yobi + moto.Active
	local utsushita = table.clone(moto)
	utsushita.Startup = jitsu(yobi)
	utsushita.Active = jitsu(hantei) - jitsu(yobi)
	utsushita.Recovery = jitsu(hantei + moto.Recovery) - jitsu(hantei)
	utsushita.CancelFrom = jitsu(moto.CancelFrom)
	utsushita.AdvanceFrom = if moto.AdvanceFrom then jitsu(moto.AdvanceFrom) else nil
	local hits = moto.Hits
	if hits then
		local list = {}
		for index, hit in hits do
			local copy = table.clone(hit)
			local deru = yobi + (hit.Delay or 0)
			copy.Delay = if hit.Delay then jitsu(deru) - jitsu(yobi) else nil
			copy.Interval = if hit.Interval then jitsu(deru + hit.Interval) - jitsu(deru) else nil
			list[index] = copy
		end
		utsushita.Hits = list
	end
	return utsushita
end

-- 個体 model に、今から出す型の写しを書く（等倍なら消す）。型の始めごとに必ず呼ぶ（前の型の写しを残さない）
function KataHayasa.kaku(model: any, utsushi: Utsushi?)
	model:SetAttribute(KataHayasa.HAYASA, if utsushi then utsushi.hayasa else nil)
	model:SetAttribute(KataHayasa.TOBAI, if utsushi and utsushi.tobai > 0 then utsushi.tobai else nil)
end

-- 個体 model に書いてある型の速さ（Attribute の HAYASA）。無ければ nil（等倍）。型の演出を描く側が Kata.timelineOf に渡す
function KataHayasa.hayasaOf(model: any): number?
	local hayasa = model:GetAttribute(KataHayasa.HAYASA)
	return if type(hayasa) == "number" and hayasa > 0 and hayasa ~= 1 then hayasa else nil
end

-- 個体 model に書いてある写し（Attribute の HAYASA・TOBAI）。無ければ nil（等倍）。骨の動きを流す側が motoOf に渡す
function KataHayasa.yomu(model: any): Utsushi?
	local hayasa = KataHayasa.hayasaOf(model)
	if not hayasa then
		return nil
	end
	local tobai = model:GetAttribute(KataHayasa.TOBAI)
	return { tobai = if type(tobai) == "number" and tobai > 0 then tobai else 0, hayasa = hayasa }
end

return KataHayasa
