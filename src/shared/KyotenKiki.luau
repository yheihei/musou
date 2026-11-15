--!strict
-- 味方軍の前線の拠点の危機の案内（#134 の PM判断 2026-11-15 11:45）の判断と、画面に出す文。Roblox の API は使わない。
-- 陥落の知らせではなく、陥落の前に「どの拠点へ救援が要るか」を1回だけ出す。数値と対象の拠点は Config.luau の KyotenKiki 節。
-- サーバーの KyotenKikiService が間隔ごとに拠点の標本（軍・耐久の割合・攻める軍がいるか）を渡し、出すと決まったら拠点の
-- Configuration の Attribute（ATTRIBUTE）に連番を書く。画面は秘計の知らせと同じ並び（HikeiNoticeController）に、拠点の制圧の
-- 知らせと同じく Attribute の変化を見て出す（新しい Remote と画面部品は作らない）。
--
-- - 危険は、自分の軍の拠点で、攻める軍が範囲の中にいて、耐久が上限の TaikyuRate 以下（既存の「救援が要る」と同じ材料）
-- - 危険が Tsuzuku 秒続いたら出す。危険が切れたら続いた秒を 0 から数え直す（軽い接触・点滅では出さない）
-- - 1回の出撃で拠点ごとに1回だけ（連打しない）。自分の軍の拠点でない間（陥落の後）は数えず、出さない
-- - 味方軍の拠点への接近の台詞（伊賀1は門前の B41・B42）を出してから SerifuMachi 秒の間は、出さずに保留する（1回を使わない）。
--   危険が続いていれば明けてから出し、保留の間に危険が切れたら数え直す
-- - 対象の拠点はステージごとの表（Taisho）にある拠点だけ。表に無いステージは何も出さない

local Config = require("./Config")
local Gun = require("./Gun")

export type Params = Config.KyotenKikiSection

-- 間隔ごとの拠点の標本
export type Hyohon = {
	-- 拠点の今の軍
	gun: Gun.Gun?,
	-- 耐久の、今の所属の上限に対する割合
	taikyuRate: number,
	-- 攻める軍が範囲の中にいるか
	kogeki: boolean,
}

-- 拠点ごとの判断の状態
export type Jotai = {
	-- 前の標本が危険だったか
	kiken: boolean,
	-- 危険が続いた秒
	tsuzuki: number,
	-- 台詞と重なって保留した秒（危険が切れたら 0）
	horyu: number,
	-- この出撃でもう出したか
	sunda: boolean,
}

local KyotenKiki = {}

-- 拠点の Configuration（ReplicatedStorage.Kyoten の下）に書く Attribute。値は案内の連番（数値）
KyotenKiki.ATTRIBUTE = "KikiAnnai"

function KyotenKiki.new(): Jotai
	return { kiken = false, tsuzuki = 0, horyu = 0, sunda = false }
end

-- ステージの対象の拠点 ID。表に無ければ空
function KyotenKiki.taishoOf(stageId: string?, params: Params?): { string }
	local p = params or Config.KyotenKiki
	return if stageId then p.Taisho[stageId] or {} else {}
end

-- 標本が危険か（軍 playerGun の拠点で、攻める軍がいて、耐久が割合以下）
function KyotenKiki.kikenKa(hyohon: Hyohon, playerGun: Gun.Gun, params: Params?): boolean
	local p = params or Config.KyotenKiki
	return hyohon.gun == playerGun and hyohon.kogeki and hyohon.taikyuRate <= p.TaikyuRate
end

-- 味方軍の拠点への接近の台詞を出してからの秒 serifuKara（出していなければ nil）で、案内が台詞と重なるか
function KyotenKiki.kasanaruKa(serifuKara: number?, params: Params?): boolean
	local p = params or Config.KyotenKiki
	return serifuKara ~= nil and serifuKara < p.SerifuMachi
end

-- 前の標本から dt 秒たった標本で状態を進め、今案内を出すかを返す（状態を書き換える）。kasanaru は台詞と重なるか
function KyotenKiki.susumeru(
	jotai: Jotai,
	hyohon: Hyohon,
	dt: number,
	kasanaru: boolean,
	playerGun: Gun.Gun,
	params: Params?
): boolean
	local p = params or Config.KyotenKiki
	if not KyotenKiki.kikenKa(hyohon, playerGun, p) then
		jotai.kiken = false
		jotai.tsuzuki = 0
		jotai.horyu = 0
		return false
	end
	-- 危険になった最初の標本は 0 秒から数える
	if jotai.kiken then
		jotai.tsuzuki += math.max(dt, 0)
	end
	jotai.kiken = true
	if jotai.sunda or jotai.tsuzuki < p.Tsuzuku then
		return false
	end
	if kasanaru then
		jotai.horyu += math.max(dt, 0)
		return false
	end
	jotai.sunda = true
	return true
end

-- 画面に出す文。name は拠点の表示名
function KyotenKiki.titleOf(name: string): string
	return `{name}が危ない！ 救援を`
end

return KyotenKiki
