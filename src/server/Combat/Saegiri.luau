--!strict
-- 飛び道具の射線を遮る、時間で消える領域の窓口（#402）。出す側（結の花吹雪 = Combat/Vfx.hanafubuki）が領域と秒を登録し、
-- 飛び道具の側（TobidoguService）が、隊と相手の間の線分が領域を横切るかを読む。出す側は飛び道具を知らず、飛び道具の側は
-- 花吹雪を知らない。領域の形と横切るかの計算は ReplicatedStorage.Shared.Tobidogu（En・enSaegiru）。
-- ほかの遮る技を足すときも、出す所で toroku を呼ぶだけにする

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Tobidogu = require(ReplicatedStorage.Shared.Tobidogu)

type Toroku = { en: Tobidogu.En, made: number }

local Saegiri = {}

local torokuList: { Toroku } = {}

-- 過ぎた領域を捨てる
local function suteru(now: number)
	for index = #torokuList, 1, -1 do
		if torokuList[index].made <= now then
			table.remove(torokuList, index)
		end
	end
end

-- 領域 en を、今から byo 秒の間、射線を遮る領域として登録する
function Saegiri.toroku(en: Tobidogu.En, byo: number)
	if byo <= 0 or en.hankei <= 0 then
		return
	end
	local now = os.clock()
	suteru(now)
	table.insert(torokuList, { en = en, made = now + byo })
end

-- 2 点 (ax, az)・(bx, bz) の間の線分が、今ある領域のどれかを横切るか
function Saegiri.saegiru(ax: number, az: number, bx: number, bz: number): boolean
	local now = os.clock()
	for _, item in torokuList do
		if item.made > now and Tobidogu.enSaegiru(item.en, ax, az, bx, bz) then
			return true
		end
	end
	return false
end

-- 今ある領域と残りの秒（確認用）
function Saegiri.list(): { { en: Tobidogu.En, nokori: number } }
	local now = os.clock()
	suteru(now)
	local result = {}
	for _, item in torokuList do
		table.insert(result, { en = item.en, nokori = item.made - now })
	end
	return result
end

-- 全部消す（出撃とロビーへ戻る時）
function Saegiri.kesu()
	table.clear(torokuList)
end

return Saegiri
