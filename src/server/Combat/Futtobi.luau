--!strict
-- 無双の最終段の吹き飛びの、サーバーの値と記録（#108 の PM判断 2026-11-04 21:04。計算は ReplicatedStorage.Shared.MusouFuttobi）。
-- 値は Config.luau の MusouFuttobi 節で、窓口の SetMusouFuttobi でテストプレイの間だけ上書きできる（Combat/Hanno と DamageService が読む）。
-- 飛びの記録は、NPC の吹き飛びと打ち上げ（Combat/Hanno。C4 を受けた下忍の基準も測れるよう Futtobi でない当たりも）とプレイヤーの飛び
-- （DamageService）を新しい順に KIROKU_MAX 件残し、窓口の DumpMusouFuttobi で返す。距離・高さは飛び始めから測った実際の値で、見積もり
-- mitsumori は平らな地面の計算値。壁や岩で止まった飛びは kabe が true（基準に足りないのと混同しないため。PM判断の review）。
-- プレイヤーの kabe はサーバーが見た飛ぶ向きの先の壁（DamageService。止めるのはクライアントの物理で、PushController と同じ見方）。
-- プレイヤーはサーバーに複製された位置で測るので、正確な値はクライアントの LocalPlayer の Attribute（MusouFuttobi.LOG_ATTRIBUTE）を見る

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local MusouFuttobi = require(ReplicatedStorage.Shared.MusouFuttobi)
local DebugCommand = require(script.Parent.Parent.DebugCommand)

-- 飛びの記録 1 件
export type Kiroku = {
	taisho: string,
	shurui: MusouFuttobi.Taisho,
	hanno: string,
	futtobi: boolean,
	force: number,
	bairitsu: number,
	mitsumori: MusouFuttobi.Mitsumori,
	at: number,
	from: Vector3,
	saiko: number,
	suihei: number,
	taiku: number?,
	kabe: boolean,
	owari: string?,
}

local Futtobi = {}

-- 覚えておく飛びの件数
local KIROKU_MAX = 40
-- 記録を返すときの既定の件数
local DUMP_KISOKU = 10

-- 今の値（Config の写しに上書きを重ねたもの）
local params: MusouFuttobi.Params = table.clone(Config.MusouFuttobi)
-- 新しい順の飛びの記録
local kirokuList: { Kiroku } = {}

-- 今の値
function Futtobi.params(): MusouFuttobi.Params
	return params
end

-- 受ける側 taisho の今の倍率
function Futtobi.bairitsuOf(taisho: MusouFuttobi.Taisho): number
	return MusouFuttobi.bairitsuOf(taisho, params)
end

-- 飛びを記録し始める。velocity は初速、now は呼ぶ側の時計の今の時刻
function Futtobi.hajime(
	taisho: string,
	shurui: MusouFuttobi.Taisho,
	hanno: string,
	futtobi: boolean,
	force: number,
	bairitsu: number,
	velocity: vector,
	from: Vector3,
	now: number
): Kiroku
	local kiroku: Kiroku = {
		taisho = taisho,
		shurui = shurui,
		hanno = hanno,
		futtobi = futtobi,
		force = force,
		bairitsu = bairitsu,
		mitsumori = MusouFuttobi.mitsumoriOf(velocity),
		at = now,
		from = from,
		saiko = from.Y,
		suihei = 0,
		taiku = nil,
		kabe = false,
		owari = nil,
	}
	table.insert(kirokuList, 1, kiroku)
	while #kirokuList > KIROKU_MAX do
		table.remove(kirokuList)
	end
	return kiroku
end

-- 飛んでいる途中の位置を記録に足す
function Futtobi.susumu(kiroku: Kiroku, position: Vector3)
	kiroku.saiko = math.max(kiroku.saiko, position.Y)
	local from = kiroku.from
	kiroku.suihei = Vector3.new(position.X - from.X, 0, position.Z - from.Z).Magnitude
end

-- 飛びを終える。naze は Chakuchi（着地）・Yarinaoshi（空中で飛ばされ直した）・Naraku（奈落）・Kieta（体が消えた）など
function Futtobi.owaru(kiroku: Kiroku, now: number, position: Vector3, naze: string)
	if kiroku.owari then
		return
	end
	Futtobi.susumu(kiroku, position)
	kiroku.taiku = now - kiroku.at
	kiroku.owari = naze
end

local function maruku(value: number): number
	return math.round(value * 100) / 100
end

local function mitsumoriOf(mitsumori: MusouFuttobi.Mitsumori): { [string]: number }
	return {
		suihei = maruku(mitsumori.suihei),
		takasa = maruku(mitsumori.takasa),
		taiku = maruku(mitsumori.taiku),
	}
end

-- 窓口の SetMusouFuttobi。name を value に上書きする。default なら全部 Config へ戻す
local function setUwagaki(name: unknown, value: unknown)
	if name == "default" then
		params = table.clone(Config.MusouFuttobi)
		return
	end
	local section: { [string]: any } = Config.MusouFuttobi :: any
	local base = if type(name) == "string" then section[name] else nil
	if base == nil then
		local names = {}
		for key in section do
			table.insert(names, key)
		end
		table.sort(names)
		error(`名前は {table.concat(names, "、")} か default（{tostring(name)}）`, 0)
	end
	local next: { [string]: any } = table.clone(params) :: any
	if name == "Jotai" then
		if value == "default" then
			next.Jotai = Config.MusouFuttobi.Jotai
		elseif type(value) == "string" and table.find(MusouFuttobi.JOTAI, value) then
			next.Jotai = value
		else
			error(`Jotai は {table.concat(MusouFuttobi.JOTAI, "、")} のどれか（{tostring(value)}）`, 0)
		end
	elseif value == "default" then
		next[name :: string] = base
	else
		local number = DebugCommand.toNumber(value, name :: string)
		if number < 0 then
			error(`{name} は 0 以上の数`, 0)
		end
		next[name :: string] = number
	end
	params = next :: any
end

-- 窓口を登録する（DamageService が呼ぶ）
function Futtobi.registerDebugCommands()
	DebugCommand.register(
		"SetMusouFuttobi",
		"<Genin|Jonin|Shuryo|Player|Jotai|Chikara|Saidai|Okure|ChakuchiDown|HoldMax|default> [値|default]",
		"無双の最終段の吹き飛びの値（Config.luau の MusouFuttobi 節）をテストプレイの間だけ上書きする。"
			.. "Genin・Jonin・Shuryo・Player は受ける側の倍率、Jotai は飛んでいる間の Humanoid の扱い（Mama|PlatformStand|Physics）",
		function(name, value)
			setUwagaki(name, value)
			return HttpService:JSONEncode(params)
		end
	)
	DebugCommand.register(
		"DumpMusouFuttobi",
		"[件数]",
		`最近の飛びの記録を新しい順に JSON で返す（既定 {DUMP_KISOKU} 件）。NPC の吹き飛びと打ち上げとプレイヤーの飛びで、`
			.. "水平の距離 suihei・最高点 takasa（飛び始めから）・滞空 taiku・壁や岩に当たったか kabe・終わり方 owari と、平地の見積もり mitsumori。"
			.. "kijun は基準（プレイヤーの C4 を受けた下忍）の見積もり",
		function(kazu)
			local limit = if kazu ~= nil then DebugCommand.toNumber(kazu, "件数") else DUMP_KISOKU
			local list = {}
			for index, kiroku in kirokuList do
				if index > limit then
					break
				end
				list[index] = {
					taisho = kiroku.taisho,
					shurui = kiroku.shurui,
					hanno = kiroku.hanno,
					futtobi = kiroku.futtobi,
					force = kiroku.force,
					bairitsu = maruku(kiroku.bairitsu),
					suihei = maruku(kiroku.suihei),
					takasa = maruku(kiroku.saiko - kiroku.from.Y),
					taiku = if kiroku.taiku then maruku(kiroku.taiku) else nil,
					kabe = kiroku.kabe,
					owari = kiroku.owari,
					mitsumori = mitsumoriOf(kiroku.mitsumori),
				}
			end
			return HttpService:JSONEncode({
				kijun = mitsumoriOf(MusouFuttobi.kijun()),
				params = params,
				kiroku = list,
			})
		end
	)
	DebugCommand.register("ClearMusouFuttobi", "", "飛びの記録を消す", function()
		table.clear(kirokuList)
		return "飛びの記録を消した"
	end)
end

return Futtobi
