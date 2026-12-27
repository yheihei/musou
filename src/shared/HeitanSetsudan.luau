--!strict
-- 兵站切断（#101）。地点がその軍にとってどの区分かの判定と、能力値の補正を決める。Roblox の API は使わない。
-- 本人の言葉は「兵站が切れた場所で戦っているとHP以外の能力値が0.8倍」「敵も同じ」（PM判断 2026-11-04 20:49）と、
-- 「敵陣と味方陣の交差地点にある拠点までは弱体化しない。しかしそれ以降の道に進むと軒並み下がるイメージ」（PM判断 2026-11-05 18:30）。
-- 倍率は Config.luau の HeitanSetsudan 節にある。分類の図は ShihaiAreaService が持ち、プレイヤーと下忍の個体へは HeitanSetsudanService、
-- 上忍と首領へは JoninService が反映する。
--
-- 分類（可逆の案。docs/design.md の「拠点・兵站線・支配エリア」。固定の距離は持たない）
-- 拠点の区分。つながりと今の占領（Heitansen.compute の結果）から軍ごとに決める。敵味方それぞれ自軍から見るので両軍対称
-- - Hokyu（補給）: 本陣からたどり着ける自軍の拠点
-- - Zensen（交差拠点）: 補給の拠点と、その軍が通れるつながりで隣り合う、自軍でない拠点。枝ごとに決まるので、いくつあってもよい
-- - Oku（前線の先）: それ以外の自軍でない拠点
-- - Koritsu（孤立）: 自軍の孤立した拠点
-- - Hyoroko（切れた兵糧庫）: 本陣から切れた自軍の兵糧庫。孤立しないが、先へ補給を延ばさない（隣の相手の拠点は交差拠点にならない）。
--   地点の判定では、支配エリアの中も切断でない（下の地点の区分）
-- 道の区分。両端の拠点の区分で決まり、同じ道の途中で変わらない
-- - 補給と補給の道は Hokyu、補給と交差拠点の道は Zensen で、ここまで切断でない
-- - ほかは切断。孤立した拠点に着く道は Koritsu、それ以外（交差拠点から先の道、交差拠点どうしの道、切れた兵糧庫から出る道）は Oku
-- - その軍が通れない道（落石）は補給を通さない。両端が補給なら Hokyu。片端だけ補給なら、補給の側から見て最初の障害（落石の岩の位置）までが
--   Hokyu、その先が Oku（PM判断 2026-11-05 20:08）。障害の位置が無ければ（窓口の BlockTsunagari）未確定で、道のりの中点に仮に置き、riyu に
--   そう書く。ほかは上と同じ
-- 地点の区分
-- - 自軍の切れた兵糧庫が支配エリアの持ち主の地点（ShihaiArea.kyotenAt。ミニマップの円と 1.2 の決まりと同じ）は、道でも切断でない
--   （PM判断 2026-11-05 20:08「判定と表示を一致」。半径は支配エリアのまま。範囲の外の道は切断）
-- - 拠点の範囲の中なら、その拠点の区分。境目は拠点の範囲の縁
-- - 柵の内の帯（PM判断 2026-11-06 13:45）。道の障壁を置いている間（hanteiAt に saku を渡す）、拠点の範囲の外で、柵（範囲の縁から
--   saku 外。MichiShoheki の拠点の四角と同じ）の内側、かつどの道の通れる幅（MichiShoheki.MichiHaba）にも入らない所は、その拠点の
--   区分（未到達の拠点なら切断のまま）。道の口・道の通れる幅の中・柵の外は下の道の決まりのまま。帯が重なれば中心が近い拠点、同じ距離は
--   拠点の ID の順で決め、拠点の一覧の順によらない。障壁を置いていなければ帯は無い（今までどおり範囲の縁が境目）
-- - 範囲の外なら、一番近い道の区分。旧案の「半径 120 の中で最寄りの拠点」と違い、道から決まるので道の途中に穴ができない。切断でないほかの道が
--   その場所を通っていれば（道の通れる幅 MichiShoheki.MichiHaba の中か、一番近い道と同じ距離）、そちらを優先する。同じ距離は道の名前の順で
--   決め、道の一覧の順によらない
-- - 道が1本も無いステージの範囲の外は Nashi（切断でない）
-- 切断は Koritsu と Oku。1つの地点の状態は1つなので、孤立と前線の先が重なっても 0.8 は1度だけ掛かる
--
-- 効果
-- - プレイヤー・上忍・首領は、攻撃・防御・歩く速さ・攻撃の速さに各 0.8 を1度だけ掛ける（Stats の補正 modifiersOf）。補正は基本値から
--   毎回求め直すので、再入場・復旧・再出現・拠点の重なりで累積しない。体力の最大と今の体力は変えない。孤立で支配エリアの 1.2 が
--   消えるのは今までどおりで、その後の基準に 0.8 を掛ける。切断の間は、近くの拠点の支配エリアに入っていても 1.2 を足さない
--   （ShihaiAreaService）
-- - 防御 0.8 は防御の値の低下で、被ダメージ 0.8 ではない。攻撃の速さ 0.8 は速さの倍率で、秒数は攻撃の速さで割る既存の経路でだけ伸びる。
--   クールダウン・予兆の待ち・無敵の時間・ガードの受付・吹き飛びの距離・ジャンプ・秘計の回数・兵数・士気には掛けない
-- - 部隊の下忍は部隊の位置で決め（同じ部隊の個体は同じ状態）、下の4つへ1度ずつ反映する。下忍の個体は防御を持たないので防御には掛けない
--   (1) 個体の1撃（kogekiOf。プレイヤーへの Genin 節の Damage と、個体戦の Kotaisen.damage）
--   (2) 個体の攻撃の間隔（hayasaOf で割る。Genin 節の AttackCooldown と Zensen 節の AttackInterval・AttackRandom。斬る瞬間までの KiruMa は
--       モーションに合わせてあるので変えない）
--   (3) 歩く速さ（idoOf。個体の WalkSpeed と部隊の進む速さ）
--   (4) 交戦の計算の押す力（pushOf = 1撃の倍率 × 攻撃の間隔の倍率）。押す力は1秒あたりの損害の元で、個体の1撃 × 攻撃の頻度に当たるので、
--       個体戦と同じ割合にする（遠近の切り替えで強さが変わらない）。1人の兵は個体戦の担当か計算の担当のどちらかなので二重に掛からない

local Config = require("./Config")
local Gun = require("./Gun")
local Heitansen = require("./Heitansen")
local Mejirushi = require("./Mejirushi")
local ShihaiArea = require("./ShihaiArea")
local Stats = require("./Stats")

export type Params = Config.HeitanSetsudanSection

export type Point = { x: number, z: number }

export type Kyoten = {
	id: string,
	-- 所属の軍。どちらにも属さない拠点は nil（どちらの軍から見ても自軍でない）
	gun: Gun.Gun?,
	-- 中心の水平の位置
	x: number,
	z: number,
	-- 範囲の水平の大きさと向き（北から時計回りの度。省くと 0）
	sizeX: number,
	sizeZ: number,
	yaw: number?,
}

export type Michi = {
	kyotenA: string,
	kyotenB: string,
	-- kyotenA から kyotenB へたどる順の経由点
	keiyuten: { Point },
	-- 通れない軍（Heitansen.Tsunagari の blocked と同じ）
	blocked: { [Gun.Gun]: boolean }?,
	-- 塞いでいる障害の位置（落石の岩の中心）。塞がれた軍から引く。窓口の BlockTsunagari は位置を持たない
	shogai: { [Gun.Gun]: { Point } }?,
}

export type Kubun = "Hokyu" | "Zensen" | "Oku" | "Koritsu" | "Hyoroko" | "Nashi"

-- 地点の判定。読むだけの表で、同じ場所は同じ表を返す
export type Hantei = {
	setsudan: boolean,
	kubun: Kubun,
	-- 範囲の中にいる拠点。道の上なら nil
	kyoten: string?,
	-- いる道（kyotenA-kyotenB）。拠点の範囲の中なら nil
	michi: string?,
	-- 確認用の理由（窓口の DumpHeitanSetsudan）
	riyu: string,
}

type ZuKyoten = {
	id: string,
	gun: Gun.Gun?,
	x: number,
	z: number,
	sizeX: number,
	sizeZ: number,
	cos: number,
	sin: number,
}

type ZuMichi = {
	kyotenA: string,
	kyotenB: string,
	-- 道筋の点（kyotenA の中心、経由点、kyotenB の中心）と、点から次の点までの長さ、道のり
	ten: { Point },
	kukan: { number },
	zencho: number,
}

type ZuMichiHantei = {
	-- 道のり kyokai までが a、その先が b（分けない道は同じ表）
	a: Hantei,
	b: Hantei,
	kyokai: number,
}

type ZuGun = {
	kubunOf: { [string]: Kubun },
	kyoten: { [string]: Hantei },
	-- zu.michi と同じ順
	michi: { ZuMichiHantei },
	-- 自軍の切れた兵糧庫の支配エリアの判定（拠点 ID から引く）
	hogo: { [string]: Hantei },
	-- 柵の内の帯の判定（拠点 ID から引く。区分は拠点の範囲の中と同じ）
	obi: { [string]: Hantei },
}

-- 分類の図。占領かつながりが変わったら作り直す
export type Zu = {
	kyoten: { ZuKyoten },
	michi: { ZuMichi },
	gun: { [Gun.Gun]: ZuGun },
	-- 支配エリアを持つ拠点（ShihaiAreaService の sources と同じ決まりと順）
	shihai: { ShihaiArea.Kyoten },
}

-- 全身のオーラの形（auraKeiOf）。高さは HumanoidRootPart の中心から（スタッド）
export type AuraKei = {
	-- 足の裏から頭頂までの高さ
	takasa: number,
	-- 帯の上端（頭頂）と下端（足の裏）
	ueY: number,
	shitaY: number,
	-- 粒の出る点（顔より下）
	tsubuY: number,
	-- 帯の上端と下端の幅
	habaUe: number,
	habaShita: number,
}

-- 全身の縁取りの枠の候補
export type HikariKoho = {
	-- 呼ぶ側が見分ける値
	key: any,
	-- 渡す順（HeitanSetsudan.JUNI）
	juni: number,
	-- カメラからの距離
	kyori: number,
	-- 今、枠を持っているか
	ima: boolean,
}

local HeitanSetsudan = {}

-- 切断の状態の体に付けるタグ（CollectionService）。読み込みから外れて戻っても付いたままなので、StreamingEnabled でも読める
HeitanSetsudan.TAG = "HeitanSetsudan"

-- 全身の縁取り（Highlight）の枠を渡す順（AuraController）
HeitanSetsudan.JUNI = { Jibun = 1, Nakama = 2, Sho = 3, Genin = 4 }

-- 切断になる区分
local KIRE: { [Kubun]: boolean } = { Koritsu = true, Oku = true }

local KYOTEN_RIYU: { [Kubun]: string } = {
	Hokyu = "本陣につながる拠点",
	Zensen = "交差拠点（ここまで通常）",
	Oku = "前線の先の拠点",
	Koritsu = "自軍の孤立した拠点",
	Hyoroko = "本陣から切れた兵糧庫",
}

local NASHI: Hantei = { setsudan = false, kubun = "Nashi", riyu = "拠点の範囲の外で、道が無い" }

-- 同じ距離とみなす差（スタッド）
local ONAJI_KYORI = 1e-6

local function hanteiOf(kubun: Kubun, kyoten: string?, michi: string?, riyu: string): Hantei
	return { setsudan = KIRE[kubun] == true, kubun = kubun, kyoten = kyoten, michi = michi, riyu = riyu }
end

-- 拠点の区分を軍ごとに決める（上の決まり）
local function kubunOfGun(
	kyotenList: { Kyoten },
	michiList: { Michi },
	result: Heitansen.GunResult,
	gun: Gun.Gun
): { [string]: Kubun }
	local kubunOf: { [string]: Kubun } = {}
	for _, kyoten in kyotenList do
		local id = kyoten.id
		if result.honjinConnected[id] then
			kubunOf[id] = "Hokyu"
		elseif result.connected[id] then
			kubunOf[id] = "Hyoroko"
		elseif result.isolated[id] then
			kubunOf[id] = "Koritsu"
		else
			kubunOf[id] = "Oku"
		end
	end
	for _, michi in michiList do
		local blocked = michi.blocked
		if not (blocked and blocked[gun]) then
			local a, b = michi.kyotenA, michi.kyotenB
			if kubunOf[a] == "Hokyu" and kubunOf[b] == "Oku" then
				kubunOf[b] = "Zensen"
			elseif kubunOf[b] == "Hokyu" and kubunOf[a] == "Oku" then
				kubunOf[a] = "Zensen"
			end
		end
	end
	return kubunOf
end

-- 道の上で地点 (x, z) に一番近い点までの距離と、kyotenA からそこまでの道のり
local function chikaiTenOf(michi: ZuMichi, x: number, z: number): (number, number)
	local ten = michi.ten
	local bestDistance = math.huge
	local bestAlong = 0
	local along = 0
	for segment = 1, #ten - 1 do
		local from, to = ten[segment], ten[segment + 1]
		local ex, ez = to.x - from.x, to.z - from.z
		local length = michi.kukan[segment]
		local t = if length > 0
			then math.clamp(((x - from.x) * ex + (z - from.z) * ez) / (length * length), 0, 1)
			else 0
		local dx, dz = x - (from.x + ex * t), z - (from.z + ez * t)
		local distance = math.sqrt(dx * dx + dz * dz)
		if distance < bestDistance then
			bestDistance = distance
			bestAlong = along + length * t
		end
		along += length
	end
	return bestDistance, bestAlong
end

-- 塞がれた道の境目の道のり。補給の側（hokyuA なら kyotenA）から見て最初の障害。障害の位置が無ければ nil
local function kyokaiOf(zuMichi: ZuMichi, points: { Point }?, hokyuA: boolean): number?
	local kyokai: number? = nil
	for _, point in points or {} do
		local _, along = chikaiTenOf(zuMichi, point.x, point.z)
		if kyokai == nil or (if hokyuA then along < kyokai else along > kyokai) then
			kyokai = along
		end
	end
	return kyokai
end

-- 道の区分を軍ごとに決める（上の決まり）
local function michiHanteiOf(kubunOf: { [string]: Kubun }, michi: Michi, zuMichi: ZuMichi, gun: Gun.Gun): ZuMichiHantei
	local ka, kb = kubunOf[michi.kyotenA], kubunOf[michi.kyotenB]
	local name = `{michi.kyotenA}-{michi.kyotenB}`
	local function onaji(kubun: Kubun, riyu: string): ZuMichiHantei
		local hantei = hanteiOf(kubun, nil, name, riyu)
		return { a = hantei, b = hantei, kyokai = 0 }
	end
	if ka == "Hokyu" and kb == "Hokyu" then
		return onaji("Hokyu", "本陣につながる道")
	end
	local blocked = michi.blocked
	if blocked and blocked[gun] and (ka == "Hokyu" or kb == "Hokyu") then
		local shogai = michi.shogai
		local kyokai = kyokaiOf(zuMichi, shogai and shogai[gun], ka == "Hokyu")
		local tsuki = if kyokai then "" else "（障害の位置が無く未確定。道のりの中点に仮置き）"
		local gawa = hanteiOf("Hokyu", nil, name, `塞がれた道の補給の側{tsuki}`)
		local saki = hanteiOf("Oku", nil, name, `塞がれた道の先{tsuki}`)
		local at = kyokai or zuMichi.zencho / 2
		return if ka == "Hokyu" then { a = gawa, b = saki, kyokai = at } else { a = saki, b = gawa, kyokai = at }
	end
	if (ka == "Hokyu" and kb == "Zensen") or (ka == "Zensen" and kb == "Hokyu") then
		return onaji("Zensen", "交差拠点へ向かう道（ここまで通常）")
	end
	if ka == "Koritsu" or kb == "Koritsu" then
		return onaji("Koritsu", "孤立した拠点に着く道")
	end
	return onaji("Oku", "前線の先の道")
end

-- 分類の図を作る。kyotenList は拠点の位置と今の軍、michiList はつながりの道筋と通れない軍、heitansen はそれらから求めた兵站線。
-- 表に無い拠点を指す道は無視する（Heitansen.compute と同じ）
function HeitanSetsudan.zuOf(kyotenList: { Kyoten }, michiList: { Michi }, heitansen: Heitansen.Result): Zu
	local byId: { [string]: Kyoten } = {}
	local zuKyoten: { ZuKyoten } = {}
	for _, kyoten in kyotenList do
		byId[kyoten.id] = kyoten
		local yaw = math.rad(kyoten.yaw or 0)
		table.insert(zuKyoten, {
			id = kyoten.id,
			gun = kyoten.gun,
			x = kyoten.x,
			z = kyoten.z,
			sizeX = kyoten.sizeX,
			sizeZ = kyoten.sizeZ,
			cos = math.cos(yaw),
			sin = math.sin(yaw),
		})
	end
	local kept: { Michi } = {}
	local zuMichi: { ZuMichi } = {}
	for _, michi in michiList do
		local from, to = byId[michi.kyotenA], byId[michi.kyotenB]
		if from and to then
			table.insert(kept, michi)
			local ten: { Point } = { { x = from.x, z = from.z } }
			for _, point in michi.keiyuten do
				table.insert(ten, { x = point.x, z = point.z })
			end
			table.insert(ten, { x = to.x, z = to.z })
			local kukan: { number } = {}
			local zencho = 0
			for index = 1, #ten - 1 do
				local dx, dz = ten[index + 1].x - ten[index].x, ten[index + 1].z - ten[index].z
				local length = math.sqrt(dx * dx + dz * dz)
				table.insert(kukan, length)
				zencho += length
			end
			table.insert(
				zuMichi,
				{ kyotenA = michi.kyotenA, kyotenB = michi.kyotenB, ten = ten, kukan = kukan, zencho = zencho }
			)
		end
	end
	local shihaiKoho: { ShihaiArea.Kyoten } = {}
	for _, kyoten in kyotenList do
		local gun = kyoten.gun
		table.insert(shihaiKoho, {
			id = kyoten.id,
			gun = gun,
			x = kyoten.x,
			z = kyoten.z,
			connected = gun ~= nil and Heitansen.isConnected(heitansen, gun, kyoten.id),
		})
	end
	local zuGun = {} :: { [Gun.Gun]: ZuGun }
	for _, gun in Gun.list do
		local kubunOf = kubunOfGun(kyotenList, kept, heitansen[gun], gun)
		local hantei: { [string]: Hantei } = {}
		local hogo: { [string]: Hantei } = {}
		local obi: { [string]: Hantei } = {}
		for _, kyoten in kyotenList do
			local kubun = kubunOf[kyoten.id]
			hantei[kyoten.id] = hanteiOf(kubun, kyoten.id, nil, KYOTEN_RIYU[kubun])
			obi[kyoten.id] = hanteiOf(kubun, kyoten.id, nil, `{KYOTEN_RIYU[kubun]}（柵の内の帯）`)
			if kubun == "Hyoroko" then
				hogo[kyoten.id] = hanteiOf(kubun, nil, nil, `切れた兵糧庫 {kyoten.id} の支配エリアの中`)
			end
		end
		local michiHantei = {}
		for index, michi in kept do
			table.insert(michiHantei, michiHanteiOf(kubunOf, michi, zuMichi[index], gun))
		end
		zuGun[gun] = { kubunOf = kubunOf, kyoten = hantei, michi = michiHantei, hogo = hogo, obi = obi }
	end
	return { kyoten = zuKyoten, michi = zuMichi, gun = zuGun, shihai = ShihaiArea.sourcesOf(shihaiKoho) }
end

-- どちらを選ぶか。距離が近いほう、同じ距離なら道の名前の順（道の一覧の順によらない）
local function erabu(distance: number, hantei: Hantei, bestDistance: number, best: Hantei?): boolean
	if best == nil or distance < bestDistance - ONAJI_KYORI then
		return true
	end
	return distance <= bestDistance + ONAJI_KYORI and (hantei.michi :: string) < (best.michi :: string)
end

-- 地点 (x, z) がどれかの道の通れる幅の中か（切断かどうかによらない）
local function michiHabaNai(zu: Zu, x: number, z: number): boolean
	local haba = Config.MichiShoheki.MichiHaba / 2
	for _, michi in zu.michi do
		if chikaiTenOf(michi, x, z) <= haba then
			return true
		end
	end
	return false
end

-- 地点 (x, z) がいる柵の内の帯の拠点（上の決まり）。帯に無いか、道の通れる幅の中なら nil
local function obiKyotenOf(zu: Zu, x: number, z: number, saku: number): string?
	local found: string? = nil
	local foundDistance = math.huge
	for _, kyoten in zu.kyoten do
		if kyoten.sizeX <= 0 or kyoten.sizeZ <= 0 then
			continue
		end
		local dx, dz = x - kyoten.x, z - kyoten.z
		local localX = dx * kyoten.cos + dz * kyoten.sin
		local localZ = dz * kyoten.cos - dx * kyoten.sin
		if Mejirushi.insideBounds(localX, localZ, kyoten.sizeX + saku * 2, kyoten.sizeZ + saku * 2) then
			local distance = dx * dx + dz * dz
			if
				found == nil
				or distance < foundDistance - ONAJI_KYORI
				or (distance <= foundDistance + ONAJI_KYORI and kyoten.id < (found :: string))
			then
				found, foundDistance = kyoten.id, distance
			end
		end
	end
	if found == nil or michiHabaNai(zu, x, z) then
		return nil
	end
	return found
end

-- 軍 gun の者が地点 (x, z) にいるときの判定（上の決まり）。saku は道の障壁の柵の、拠点の範囲の縁からの距離
-- （Config.MichiShoheki.KyotenYoyu）。障壁を置いていなければ省く（柵の内の帯を作らない）
function HeitanSetsudan.hanteiAt(zu: Zu, gun: Gun.Gun, x: number, z: number, saku: number?): Hantei
	local zuGun = zu.gun[gun]
	-- 自軍の切れた兵糧庫の支配エリア（図と同じ持ち主の決まり）
	local hogo: Hantei? = nil
	if next(zuGun.hogo) ~= nil then
		local mochinushi = ShihaiArea.kyotenAt(zu.shihai, x, z)
		hogo = if mochinushi then zuGun.hogo[mochinushi.id] else nil
	end
	-- 拠点の範囲の中（KyotenService.contains と同じ縁の扱い）。重なっていれば中心が近い拠点
	local inside: string? = nil
	local insideDistance = math.huge
	for _, kyoten in zu.kyoten do
		local dx, dz = x - kyoten.x, z - kyoten.z
		local localX = dx * kyoten.cos + dz * kyoten.sin
		local localZ = dz * kyoten.cos - dx * kyoten.sin
		if Mejirushi.insideBounds(localX, localZ, kyoten.sizeX, kyoten.sizeZ) then
			local distance = dx * dx + dz * dz
			if distance < insideDistance then
				inside = kyoten.id
				insideDistance = distance
			end
		end
	end
	if inside then
		local hantei = zuGun.kyoten[inside]
		return if hantei.setsudan and hogo then hogo else hantei
	end
	-- 柵の内の帯（道の口と道の通れる幅の中は除く）は、その拠点の区分
	local obi = if saku and saku > 0 then obiKyotenOf(zu, x, z, saku) else nil
	if obi then
		local hantei = zuGun.obi[obi]
		return if hantei.setsudan and hogo then hogo else hantei
	end
	if hogo then
		return hogo
	end
	-- 切断の道と切断でない道の、それぞれ一番近いもの。tooru は通れる幅の中を通っている（一番近い点が道の端でない）切断でない道
	local kire: Hantei? = nil
	local kireDistance = math.huge
	local tsujo: Hantei? = nil
	local tsujoDistance = math.huge
	local tooru: Hantei? = nil
	local tooruDistance = math.huge
	local haba = Config.MichiShoheki.MichiHaba / 2
	for index, michi in zu.michi do
		local distance, along = chikaiTenOf(michi, x, z)
		local item = zuGun.michi[index]
		local hantei = if along <= item.kyokai then item.a else item.b
		if hantei.setsudan then
			if erabu(distance, hantei, kireDistance, kire) then
				kire, kireDistance = hantei, distance
			end
		else
			if erabu(distance, hantei, tsujoDistance, tsujo) then
				tsujo, tsujoDistance = hantei, distance
			end
			if
				distance <= haba
				and along > 0
				and along < michi.zencho
				and erabu(distance, hantei, tooruDistance, tooru)
			then
				tooru, tooruDistance = hantei, distance
			end
		end
	end
	-- 切断でない道がその場所を通っていれば、そちらを優先する
	if tooru then
		return tooru
	end
	if tsujo and tsujoDistance <= kireDistance + ONAJI_KYORI then
		return tsujo
	end
	return kire or NASHI
end

-- 拠点の区分。図に無い拠点は nil
function HeitanSetsudan.kubunOf(zu: Zu, gun: Gun.Gun, kyotenId: string): Kubun?
	return zu.gun[gun].kubunOf[kyotenId]
end

-- 軍から見た拠点の区分ごとの一覧（配置の順。窓口の DumpHeitanSetsudan）
function HeitanSetsudan.kubunListOf(zu: Zu, gun: Gun.Gun): { [Kubun]: { string } }
	local list: { [Kubun]: { string } } = {}
	for _, kyoten in zu.kyoten do
		local kubun = zu.gun[gun].kubunOf[kyoten.id]
		local ids = list[kubun] or {}
		list[kubun] = ids
		table.insert(ids, kyoten.id)
	end
	return list
end

-- 孤立した拠点の一覧（配置の順。窓口の DumpHeitanSetsudan）
function HeitanSetsudan.koritsuOf(zu: Zu): { { id: string, gun: Gun.Gun, x: number, z: number } }
	local list = {}
	for _, kyoten in zu.kyoten do
		local gun = kyoten.gun
		if gun and zu.gun[gun].kubunOf[kyoten.id] == "Koritsu" then
			table.insert(list, { id = kyoten.id, gun = gun, x = kyoten.x, z = kyoten.z })
		end
	end
	return list
end

-- 道の上の点。kyotenA から kyotenB へ道のりの割合 wariai（0〜1）だけ進んだ位置で、つながりの向きはどちらでもよい。道が無ければ nil
function HeitanSetsudan.michiTen(zu: Zu, kyotenA: string, kyotenB: string, wariai: number): Point?
	for _, michi in zu.michi do
		local junjo = michi.kyotenA == kyotenA and michi.kyotenB == kyotenB
		if junjo or (michi.kyotenA == kyotenB and michi.kyotenB == kyotenA) then
			local w = math.clamp(wariai, 0, 1)
			local nokori = (if junjo then w else 1 - w) * michi.zencho
			for segment, length in michi.kukan do
				if nokori <= length or segment == #michi.kukan then
					local from, to = michi.ten[segment], michi.ten[segment + 1]
					local t = if length > 0 then nokori / length else 0
					return { x = from.x + (to.x - from.x) * t, z = from.z + (to.z - from.z) * t }
				end
				nokori -= length
			end
		end
	end
	return nil
end

-- 全身のオーラの形。atama は足の裏から頭頂までの高さ（武器を含めない）、ashi は HumanoidRootPart の中心から足の裏までの深さ。
-- 帯は足の裏から頭頂まで（上へ余白を足さない）、粒は顔の下から出す
function HeitanSetsudan.auraKeiOf(atama: number, ashi: number, params: Params?): AuraKei
	local p = params or Config.HeitanSetsudan
	local takasa = math.clamp(atama, 1, p.AuraTakasaMax)
	local ueY = takasa - ashi
	return {
		takasa = takasa,
		ueY = ueY,
		shitaY = -ashi,
		tsubuY = ueY - takasa * p.KaoWariai,
		habaUe = takasa * p.ObiHabaUe,
		habaShita = takasa * p.ObiHabaShita,
	}
end

-- 粒の上の端が届く一番高い所（HumanoidRootPart の中心から）。粒は下へ出して下へ加速するので、傾きが 90 度に届くまでは出た点より上がらない
function HeitanSetsudan.tsubuSaijoOf(kei: AuraKei, params: Params?): number
	local p = params or Config.HeitanSetsudan
	local agari = if p.TsubuSpread < 90 then 0 else p.TsubuSpeedMax * p.TsubuSpeedMax / (2 * p.TsubuGravity)
	return kei.tsubuY + p.TsubuSize / 2 + agari
end

-- 全身の縁取りの枠を渡す候補（key の集合）を選ぶ。順の小さい候補から、同じ順ならカメラに近い候補から max まで。今持っている候補は HikariIji だけ
-- 近いとみなし、距離の小さな差で持ち主を替えない（点滅させない）
function HeitanSetsudan.hikariSentaku(kohoList: { HikariKoho }, max: number, params: Params?): { [any]: boolean }
	local p = params or Config.HeitanSetsudan
	local function kyoriOf(koho: HikariKoho): number
		return if koho.ima then koho.kyori - p.HikariIji else koho.kyori
	end
	local list = table.clone(kohoList)
	table.sort(list, function(a: HikariKoho, b: HikariKoho): boolean
		if a.juni ~= b.juni then
			return a.juni < b.juni
		end
		return kyoriOf(a) < kyoriOf(b)
	end)
	local chosen: { [any]: boolean } = {}
	for index = 1, math.min(max, #list) do
		chosen[list[index].key] = true
	end
	return chosen
end

-- 弱体の免除（#202。段の効果 SetsudanMenjo。本人「一時的に孤立による弱体もなしに」）。免除の軍（menjo に true）は、兵站線が
-- 切れていても、孤立していない時と同じに扱う。決まりは下の 3 つで、呼ぶ側は免除の軍の表（HeitansenService が持つ）を渡すだけ。
-- 兵站線そのもの（Heitansen.compute の結果・線の色・末端）と、拠点の区分の図（zuOf・hanteiAt の kubun）は変えない
-- (1) 切断の倍率を掛けない（setsudanKa。部隊・上忍と首領・下忍の個体。切断の間に外す支配エリアの補正も戻る）
-- (2) 孤立した拠点も支配エリアを持つ（renketsuKa）
-- (3) 孤立した拠点も「孤立」の札を出さない（koritsuKa。拠点の Attribute の Koritsu。守備の補充は、免除が無くても両軍とも孤立で
--     止まらない）
export type Menjo = { [Gun.Gun]: boolean }

-- 軍 gun が免除の軍か。軍の無い拠点（gun が nil）と、表を渡さないときは false
function HeitanSetsudan.menjoKa(menjo: Menjo?, gun: Gun.Gun?): boolean
	return menjo ~= nil and gun ~= nil and menjo[gun] == true
end

-- 軍 gun の者に切断を掛けるか。hantei はその者のいる地点の判定（戦闘の外は nil）。免除の軍は、切断の地点にいても false
function HeitanSetsudan.setsudanKa(hantei: Hantei?, gun: Gun.Gun, menjo: Menjo?): boolean
	return hantei ~= nil and hantei.setsudan and not HeitanSetsudan.menjoKa(menjo, gun)
end

-- 軍 gun の拠点を、兵站線につながった拠点として扱うか（支配エリアを持つか）。connected は兵站線でつながっているか。
-- 免除の軍の拠点は、孤立していても true
function HeitanSetsudan.renketsuKa(connected: boolean, gun: Gun.Gun?, menjo: Menjo?): boolean
	return connected or HeitanSetsudan.menjoKa(menjo, gun)
end

-- 軍 gun の拠点を、孤立した拠点として扱うか（「孤立」の札を出すか）。koritsu は兵站線から孤立しているか。
-- 免除の軍の拠点は、孤立していても false
function HeitanSetsudan.koritsuKa(koritsu: boolean, gun: Gun.Gun?, menjo: Menjo?): boolean
	return koritsu and not HeitanSetsudan.menjoKa(menjo, gun)
end

-- 常時の免除（#212。本人 2026-11-29「伊賀2は拠点の孤立オフ」「敵拠点も孤立なし」。ステージの定義 Stages.luau の koritsuNashi）。
-- 孤立として扱わないステージでは、両軍を出撃の間ずっと免除の軍にする（上の 3 つ。表は HeitansenService が持つ）。段の効果や
-- 窓口で「また掛ける」にしても外れない（menjoAtai）。常時の免除の軍には、上の 3 つに加えて
-- (4) 「孤立した」と知らせない（戦況の台詞のきっかけ Koritsu。koritsuKa に常時の免除の表を渡す。段の一時の免除では今までどおり
--     兵站線のままで知らせるので、掛け外しで重ねて出ない）
-- (5) 方針の判断（Hoshin.luau）で、拠点を本陣へつながった拠点に数え、部隊を孤立とみなさない（拠点の koritsuNashi）
-- (6) プレイヤーにも切断を掛けない（HeitanSetsudanService）
-- 兵站線そのもの・拠点の区分の図・再出撃する拠点の候補（Saishutsugeki.luau）・秘計の判断（兵站線の末端）は変えない

-- 常時の免除の表。孤立として扱わないステージ（koritsuNashi が true）なら両軍、そうでなければ空
function HeitanSetsudan.jojiMenjoOf(koritsuNashi: boolean?): Menjo
	local joji: Menjo = {}
	if koritsuNashi == true then
		for _, gun in Gun.list do
			joji[gun] = true
		end
	end
	return joji
end

-- 軍 gun に弱体を掛けない（on が true）・また掛ける（false）と決めた後の、免除の値。常時の免除（joji）の軍は、on が false でも
-- true のまま（伊賀2 の罠の段が済んで敵軍の免除を戻しても、孤立なしは切れない）
function HeitanSetsudan.menjoAtai(on: boolean, gun: Gun.Gun, joji: Menjo?): boolean
	return on or HeitanSetsudan.menjoKa(joji, gun)
end

-- プレイヤー・上忍・首領の能力値の補正。切断なら体力以外の4つを下げる補正、切断でなければ空
function HeitanSetsudan.modifiersOf(setsudan: boolean, params: Params?): { Stats.Modifier }
	if not setsudan then
		return {}
	end
	local p = params or Config.HeitanSetsudan
	return {
		{ stat = "Attack", multiply = p.Attack },
		{ stat = "Defense", multiply = p.Defense },
		{ stat = "WalkSpeed", multiply = p.WalkSpeed },
		{ stat = "AttackSpeed", multiply = p.AttackSpeed },
	}
end

-- 下忍の個体の1撃に掛ける倍率
function HeitanSetsudan.kogekiOf(setsudan: boolean, params: Params?): number
	local p = params or Config.HeitanSetsudan
	return if setsudan then p.Attack else 1
end

-- 下忍の個体の攻撃の間隔を割る倍率（攻撃の速さ）
function HeitanSetsudan.hayasaOf(setsudan: boolean, params: Params?): number
	local p = params or Config.HeitanSetsudan
	return if setsudan then p.AttackSpeed else 1
end

-- 下忍の個体の歩く速さと、部隊の進む速さに掛ける倍率
function HeitanSetsudan.idoOf(setsudan: boolean, params: Params?): number
	local p = params or Config.HeitanSetsudan
	return if setsudan then p.WalkSpeed else 1
end

-- 兵站切断の倍率の入った将の今の歩く速さ hayasa から、部隊と個体に当てる速さ（倍率の入る前の値。#682）。部隊の進む速さと個体の
-- 歩く速さには、使う所で idoOf が掛かるので、将の値をそのまま当てると 2 度掛かって将より遅くなる
function HeitanSetsudan.kakeruMaeOf(hayasa: number, setsudan: boolean, params: Params?): number
	return hayasa / HeitanSetsudan.idoOf(setsudan, params)
end

-- 交戦の計算の押す力に掛ける倍率（個体の1撃 × 攻撃の頻度）
function HeitanSetsudan.pushOf(setsudan: boolean, params: Params?): number
	local p = params or Config.HeitanSetsudan
	return if setsudan then p.Attack * p.AttackSpeed else 1
end

return HeitanSetsudan
