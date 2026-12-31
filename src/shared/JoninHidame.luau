--!strict
-- 上忍・首領が受けたダメージの、当てた側ごとの集計（確認用。窓口 DumpJoninHidame。#197 の「味方だけでどれだけ削り、誰が
-- 止めを刺したか」）。足し算と止めの記録だけを持ち、体力の減り方は変えない（JoninService.setHealth が減った分を渡す）。
--
-- 名札 moto は「区分:ID」。区分 kubunOf は最初の「:」の前
-- - Player:<プレイヤー名>          プレイヤーの攻撃（技・奥義）
-- - Hito:<キャラクター ID>         付いてくる味方の人物の斬り（TsuijuService）
-- - Jonin:<キャラクター ID>        将の個体の型（味方軍の将の加勢。JoninKotaiService）
-- - Hei:<部隊 ID>                  下忍の個体の斬り（EnemyService の斬りかかり）
-- - Keisan:<相手を + でつないだ並び>  データの計算（部隊の交戦の上忍同士・単騎の戦い・伏兵の追撃）。相手は Jonin:<ID> と
--   Butai:<部隊 ID>。1 回の間隔に何人かが同時に削った分は分けず、つないだ名札 1 つに足す。kazu は当たりでなく間隔の数
-- - Sonota:<種類>                  秘計（Daikakei・Bakuhawana）・毒（Doku）・窓口（Madoguchi）・消去（Kesu）・名札なし（-）・
--   窮地で囲む伏兵の減り（Kyuchi。#339）・型の代償（Daisho。#693）

local JoninHidame = {}

export type Shukei = { kazu: number, ryo: number }

export type Todome = {
	-- 体力を 0 にした当たりの名札
	moto: string,
	-- 記録を始めてからの秒
	byo: number,
	-- その当たりで減った体力
	ryo: number,
}

export type Kiroku = {
	moto: { [string]: Shukei },
	-- 直近の当たり。[秒, 名札, 量, 残りの体力]
	saikin: { { any } },
	todome: Todome?,
}

-- 直近の当たりを残す数
JoninHidame.SAIKIN = 20
-- 名札の無い減り
JoninHidame.FUMEI = "Sonota:-"

local KEISAN = "Keisan:"

local function maru(value: number): number
	return math.round(value * 10) / 10
end

function JoninHidame.new(): Kiroku
	return { moto = {}, saikin = {}, todome = nil }
end

-- 名札の区分（最初の「:」の前。無ければ全体）
function JoninHidame.kubunOf(moto: string): string
	return string.match(moto, "^([^:]*):") or moto
end

-- 表示できる ASCII だけにする（窓口の返り値に日本語を入れない。ほかの文字は ?）
function JoninHidame.ascii(text: string): string
	return (string.gsub(text, "[^\33-\126]", "?"))
end

-- データの計算の名札。削った部隊 butai（いなければ nil）と、削った上忍の並び jonin から作る。並びは名前の順
function JoninHidame.keisanOf(butai: string?, jonin: { string }?): string
	local names: { string } = {}
	if butai then
		table.insert(names, "Butai:" .. butai)
	end
	if jonin then
		for _, id in jonin do
			table.insert(names, "Jonin:" .. id)
		end
	end
	if #names == 0 then
		return KEISAN .. "-"
	end
	table.sort(names)
	return KEISAN .. table.concat(names, "+")
end

-- 減った体力 ryo を名札 moto に足す。byo は記録を始めてからの秒、nokori は減った後の体力、taoshita は体力が 0 になったか。
-- 0 以下の ryo は足さない。データの計算の同じ名札が続く間は、直近の当たりを 1 行にまとめる（間隔ごとに行を増やさない）
function JoninHidame.kaku(kiroku: Kiroku, moto: string, ryo: number, byo: number, nokori: number, taoshita: boolean)
	if ryo <= 0 then
		return
	end
	local shukei = kiroku.moto[moto]
	if not shukei then
		shukei = { kazu = 0, ryo = 0 }
		kiroku.moto[moto] = shukei
	end
	shukei.kazu += 1
	shukei.ryo += ryo
	local saikin = kiroku.saikin
	local mae = saikin[#saikin]
	if mae and mae[2] == moto and string.sub(moto, 1, #KEISAN) == KEISAN then
		mae[1] = byo
		mae[3] += ryo
		mae[4] = nokori
	else
		table.insert(saikin, { byo, moto, ryo, nokori })
		if #saikin > JoninHidame.SAIKIN then
			table.remove(saikin, 1)
		end
	end
	if taoshita then
		kiroku.todome = { moto = moto, byo = byo, ryo = ryo }
	end
end

export type Matome = {
	-- 区分ごとの合計
	kubun: { [string]: Shukei },
	moto: { [string]: Shukei },
	saikin: { { any } },
	todome: { moto: string, kubun: string, byo: number, ryo: number }?,
}

-- 窓口で返す形にまとめる。名札は ASCII だけにし、量と秒は小数 1 桁に丸める。区分ごとの合計 kubun も付ける。
-- 記録は書き換えない
function JoninHidame.matome(kiroku: Kiroku): Matome
	local kubun: { [string]: Shukei } = {}
	local moto: { [string]: Shukei } = {}
	for key, shukei in kiroku.moto do
		local name = JoninHidame.ascii(key)
		moto[name] = { kazu = shukei.kazu, ryo = maru(shukei.ryo) }
		local k = JoninHidame.kubunOf(name)
		local goukei = kubun[k]
		if not goukei then
			goukei = { kazu = 0, ryo = 0 }
			kubun[k] = goukei
		end
		goukei.kazu += shukei.kazu
		goukei.ryo += shukei.ryo
	end
	for _, goukei in kubun do
		goukei.ryo = maru(goukei.ryo)
	end
	local saikin: { { any } } = {}
	for _, gyo in kiroku.saikin do
		table.insert(saikin, { maru(gyo[1]), JoninHidame.ascii(gyo[2]), maru(gyo[3]), maru(gyo[4]) })
	end
	local todome = kiroku.todome
	return {
		kubun = kubun,
		moto = moto,
		saikin = saikin,
		todome = if todome
			then {
				moto = JoninHidame.ascii(todome.moto),
				kubun = JoninHidame.kubunOf(JoninHidame.ascii(todome.moto)),
				byo = maru(todome.byo),
				ryo = maru(todome.ryo),
			}
			else nil,
	}
end

return JoninHidame
