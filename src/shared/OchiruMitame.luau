--!strict
-- 続けて置く当たり（型の欄 Oki の Ashimoto）の、印の所へ上から落ちる物の見た目（#696。型の欄 Oki.Ochiru）の決まり。Roblox の API は
-- 使わない。サーバー（Combat/Vfx.ochiru）は、印の中心の地面に目印の部品（タグ TAG と、下の Attribute）を印と同じ時に置くだけで、
-- 描くのは各クライアントの OchiruMono.luau。目印が落ちる前に消えたら（型をやめた）、物も落とさずに消す。当たりは変えない

local OchiruMitame = {}

OchiruMitame.TAG = "OchiruMono"
-- 目印の Attribute の名前。型 ID（重さの記録 workspace.KataOmosa をこの型に数える）、形（KataOchiruDef の Kind）、判定の半径、
-- 物の長さ、落ち始めてから届くまでの秒、印が出た時刻と地面に届く時刻（workspace:GetServerTimeNow()）、刺さった時の音の名前と音量
-- （無ければ書かない）
OchiruMitame.KATA = "Kata"
OchiruMitame.KIND = "Kind"
OchiruMitame.HANKEI = "Hankei"
OchiruMitame.OOKISA = "Ookisa"
OchiruMitame.BYO = "Byo"
OchiruMitame.DETA = "Deta"
OchiruMitame.TODOKU = "Todoku"
OchiruMitame.OTO = "Oto"
OchiruMitame.ONRYO = "Onryo"

-- 届くまであと nokori 秒の、地面からの高さ。kara は落ち始める高さ、byo は落ちる秒（始めは遅く、だんだん速い）。まだ落ち始めて
-- いなければ nil、届いた後は 0
function OchiruMitame.takasaOf(nokori: number, byo: number, kara: number): number?
	if nokori <= 0 then
		return 0
	end
	if byo <= 0 or nokori > byo then
		return nil
	end
	local ochita = 1 - nokori / byo
	return kara * (1 - ochita * ochita)
end

return OchiruMitame
