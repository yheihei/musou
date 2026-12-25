--!strict
-- 曲（BGM）だけを一瞬下げる共通の口（#632）。奥義・敵将の討ち取りの間に、曲を下げて打撃と声を前に出す。
-- 曲の Sound を SoundGroup（Bgm）に束ね、その音量だけを動かす。BgmController が場面の切り替えで書く Sound の音量とは別なので、
-- どちらが先でもぶつからない。
--
-- - sageru は名前ごとに 1 つ。重なったら、一番低い値にする
-- - 済んだら元（1）へ戻す

local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local BgmOnryo = {}

type Sage = { bai: number, hajime: number, iri: number, tamotsu: number, modoshi: number }

local list: { [string]: Sage } = {}
local group: SoundGroup? = nil
local connection: RBXScriptConnection? = nil

-- 曲の Sound を入れる SoundGroup
function BgmOnryo.group(): SoundGroup
	local found = group
	if found then
		return found
	end
	local created = Instance.new("SoundGroup")
	created.Name = "Bgm"
	created.Volume = 1
	created.Parent = SoundService
	group = created
	return created
end

local function step()
	local now = os.clock()
	local saitei = 1
	for name, sage in list do
		local t = now - sage.hajime
		local fukasa: number
		if t < sage.iri then
			fukasa = t / sage.iri
		elseif t < sage.iri + sage.tamotsu then
			fukasa = 1
		elseif t < sage.iri + sage.tamotsu + sage.modoshi then
			fukasa = 1 - (t - sage.iri - sage.tamotsu) / sage.modoshi
		else
			list[name] = nil
			continue
		end
		saitei = math.min(saitei, 1 + (sage.bai - 1) * fukasa)
	end
	BgmOnryo.group().Volume = saitei
	if next(list) == nil and connection then
		connection:Disconnect()
		connection = nil
	end
end

-- 曲を bai 倍（0〜1）へ下げる。iri・tamotsu・modoshi は下げる・保つ・戻す秒
function BgmOnryo.sageru(name: string, bai: number, iri: number, tamotsu: number, modoshi: number)
	list[name] = {
		bai = math.clamp(bai, 0, 1),
		hajime = os.clock(),
		iri = math.max(iri, 1 / 240),
		tamotsu = tamotsu,
		modoshi = math.max(modoshi, 1 / 240),
	}
	if not connection then
		connection = RunService.Heartbeat:Connect(step)
	end
end

return BgmOnryo
