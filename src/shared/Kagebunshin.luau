--!strict
-- 影分身の術（#411。凪紗。型の欄 Kagebunshin。Config.luau の KagebunshinDef）の決まり。Roblox の API は使わない。
-- 持つのはサーバーの KagebunshinService、描くのはクライアントの BunshinController。
--
-- - 写しは予備動作の終わりから Nokoru 秒、体の右・左・右…の順に Yoko ずつ離した所に並ぶ（並べ方は分身 Bunshin.yokoOf と同じ）。
--   並べる右の向きは写しを出した時の体の右で止め（migi）、位置は本体に付いて動く（ichiOf）
-- - 写しは見た目だけ。プレイヤーの攻撃の判定が写しの半径 Hankei に届くと、その写しは消える。本体に届くと全部消える（atariOf）
-- - 残っている写しは Attribute の文字列で渡す（"1" が残る・"0" が消えた。nokoriOf・mojiOf）

local Bunshin = require("./Bunshin")
local Config = require("./Config")
local HitShape = require("./HitShape")

export type Def = Config.KagebunshinDef

local Kagebunshin = {}

-- 個体の Attribute の名前。出した型 ID・写しの出るサーバーの時刻・消えるサーバーの時刻・並べる右の向き（Vector3。水平の単位）・
-- 残っている写し（"1" と "0" の並び）。消えたら全部 nil にする
Kagebunshin.KATA = "KageKata"
Kagebunshin.KARA = "KageKara"
Kagebunshin.MADE = "KageMade"
Kagebunshin.MIGI = "KageMigi"
Kagebunshin.NOKORI = "KageNokori"

-- 写しごとの、並べる右へのずれ（スタッド。左は負）。分身と同じ並べ方
function Kagebunshin.yokoOf(def: Def): { number }
	return Bunshin.yokoOf({ Kazu = def.Kazu, Yoko = def.Yoko, Tomei = def.Tomei })
end

-- 写しを描く時の分身の決まり（BunshinController の写しの作り方に渡す）
function Kagebunshin.bunshinOf(def: Def): Bunshin.Def
	return { Kazu = def.Kazu, Yoko = def.Yoko, Tomei = def.Tomei }
end

-- 予備動作の秒 yobiDosa の型を出し始めたサーバーの時刻 hajime からの、写しの出る時刻と消える時刻
function Kagebunshin.aidaOf(def: Def, hajime: number, yobiDosa: number): (number, number)
	local kara = hajime + math.max(yobiDosa, 0)
	return kara, kara + math.max(def.Nokoru, 0)
end

-- 本体の位置（x, z）と並べる右の向き（migiX, migiZ）から、写し index の水平の位置
function Kagebunshin.ichiOf(
	def: Def,
	index: number,
	x: number,
	z: number,
	migiX: number,
	migiZ: number
): (number, number)
	local yoko = Kagebunshin.yokoOf(def)[index] or 0
	return x + migiX * yoko, z + migiZ * yoko
end

-- 写しが全部残っている並び
function Kagebunshin.zenbuOf(def: Def): { boolean }
	local list: { boolean } = {}
	for index = 1, #Kagebunshin.yokoOf(def) do
		list[index] = true
	end
	return list
end

-- 残っている写しの並びを Attribute の文字列にする
function Kagebunshin.mojiOf(nokori: { boolean }): string
	local moji = {}
	for index, aru in nokori do
		moji[index] = if aru then "1" else "0"
	end
	return table.concat(moji)
end

-- Attribute の文字列から、残っている写しの並び（数は def の写しの数。足りない所は消えた扱い）
function Kagebunshin.nokoriOf(def: Def, moji: string?): { boolean }
	local list: { boolean } = {}
	for index = 1, #Kagebunshin.yokoOf(def) do
		list[index] = moji ~= nil and string.sub(moji, index, index) == "1"
	end
	return list
end

-- 残っている写しの数
function Kagebunshin.kazuOf(nokori: { boolean }): number
	local kazu = 0
	for _, aru in nokori do
		if aru then
			kazu += 1
		end
	end
	return kazu
end

-- プレイヤーの攻撃の判定（形 shape・原点 origin）が届いたか。本体（位置 x, z・高さ y・半径 hontaiHankei）に届けば hontai が
-- true（写しは全部消える）。届かなければ、届いた残っている写しの番号の並び kieta（写しの高さは本体と同じ）
function Kagebunshin.atariOf(
	def: Def,
	shape: HitShape.Shape,
	origin: HitShape.Origin,
	x: number,
	y: number,
	z: number,
	hontaiHankei: number,
	migiX: number,
	migiZ: number,
	nokori: { boolean }
): (boolean, { number })
	local kieta: { number } = {}
	if Kagebunshin.kazuOf(nokori) == 0 then
		return false, kieta
	end
	if HitShape.test(shape, origin, vector.create(x, y, z), hontaiHankei) then
		return true, kieta
	end
	for index, aru in nokori do
		if aru then
			local cx, cz = Kagebunshin.ichiOf(def, index, x, z, migiX, migiZ)
			if HitShape.test(shape, origin, vector.create(cx, y, cz), def.Hankei) then
				table.insert(kieta, index)
			end
		end
	end
	return false, kieta
end

return Kagebunshin
