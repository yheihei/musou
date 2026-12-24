--!strict
-- プレイヤーの攻撃が敵に当たったときの音の決め方。Roblox の API は使わない。値は Config.luau の Sound 節の Meichu。
-- 当たりはサーバー（CombatService）が決めて、当てた人の Player の Attribute に 1 行で書き（kaku）、クライアントの MeichuOtoController が
-- 読んで（yomu）鳴らす。当てた本人には距離で小さくならない音で、ほかの人には当てた人の所から小さく鳴らす
--
-- - 重さは 2 つ。通常の 1〜5 段目・チャージの途中・奥義の途中は軽い音（Karui）、締めの当たり（通常の 6 段目・C1〜C6 の最後・
--   ガードカウンターの返し・奥義の最後の一段）は重い音（Omoi）
-- - 軽い音は刃物（Kiri）と打撃（Uchi）で分け、重い音はどの武器種も同じ
-- - 当てた数だけ鳴らさず、判定 1 つに 1 回（ninzuOf で少し大きくする）。重い音は間引かず、1 回の技に 1 回だけ鳴らす
-- - 同じ音の繰り返しに聞こえないよう、別テイク（TAKE 本）を続けて選ばない（takeOf）

local Config = require("./Config")

local MeichuOto = {}

-- 当てた人の Player に書く Attribute の名前
MeichuOto.ATTRIBUTE = "MeichuOto"
-- 音の種類ごとの別テイクの数（Sounds.luau の登録表の名前は「Meichu + 種類 + 番号」）
MeichuOto.TAKE = 3

export type Omosa = "Karui" | "Omoi"
export type Shurui = "KaruiKiri" | "KaruiUchi" | "Omoi"

-- 1 人の当たりの音の覚え。karuiAt・omoiAt は最後に鳴らした時刻、waza は最後に重い音を鳴らした技
export type State = {
	karuiAt: number,
	omoiAt: number,
	waza: string?,
}

function MeichuOto.new(): State
	return { karuiAt = -math.huge, omoiAt = -math.huge, waza = nil }
end

-- 時刻 now の当たりで鳴らす音の重さ。鳴らさないなら nil。shime は締めの当たりか、waza は 1 回の技を見分ける文字列、ougi は奥義か
function MeichuOto.omosaOf(state: State, now: number, shime: boolean, waza: string, ougi: boolean): Omosa?
	local def = Config.Sound.Meichu
	if shime then
		if state.waza == waza then
			return nil
		end
		state.waza = waza
		state.omoiAt = now
		return "Omoi"
	end
	-- 重い音の頭に軽い音を重ねない
	if now - state.omoiAt < def.OmoiNoAto then
		return nil
	end
	if now - state.karuiAt < (if ougi then def.KankakuOugi else def.Kankaku) then
		return nil
	end
	state.karuiAt = now
	return "Karui"
end

-- 武器種 bukishu の、重さ omosa の音の種類
function MeichuOto.shuruiOf(bukishu: string, omosa: Omosa): Shurui
	if omosa == "Omoi" then
		return "Omoi"
	end
	return if Config.Sound.Meichu.Uchi[bukishu] then "KaruiUchi" else "KaruiKiri"
end

-- 判定 1 つで当てた数 kazu と、奥義の途中かで変える音量の倍率
function MeichuOto.bairitsuOf(omosa: Omosa, kazu: number, ougi: boolean): number
	local def = Config.Sound.Meichu
	local db = 0
	for _, dan in def.Ninzu do
		if kazu >= dan.Kazu then
			db = dan.Db
		end
	end
	if ougi and omosa == "Karui" then
		db += def.OugiDb
	end
	return 10 ^ (db / 20)
end

-- Attribute に書く 1 行。bango は当たりごとに変わる番号（同じ中身が続いても、クライアントが変化を受け取れるように）
function MeichuOto.kaku(bango: number, shurui: Shurui, bairitsu: number): string
	return string.format("%d:%s:%.2f", bango, shurui, bairitsu)
end

-- Attribute の値から、音の種類と音量の倍率を読む。形が違えば nil
function MeichuOto.yomu(value: unknown): (Shurui?, number)
	if type(value) ~= "string" then
		return nil, 0
	end
	local shurui, bairitsu = string.match(value, "^%d+:(%a+):([%d%.]+)$")
	local kazu = tonumber(bairitsu)
	if not kazu or not (shurui == "KaruiKiri" or shurui == "KaruiUchi" or shurui == "Omoi") then
		return nil, 0
	end
	return shurui :: Shurui, kazu
end

-- 次に鳴らす別テイクの番号（1〜TAKE）。mae は前の番号、rand は 0 以上 1 未満の乱数。前と同じ番号は選ばない
function MeichuOto.takeOf(mae: number?, rand: number): number
	if not mae then
		return 1 + math.floor(rand * MeichuOto.TAKE)
	end
	local zure = 1 + math.floor(rand * (MeichuOto.TAKE - 1))
	return (mae - 1 + zure) % MeichuOto.TAKE + 1
end

return MeichuOto
