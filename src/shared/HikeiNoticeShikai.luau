--!strict
-- 秘計の知らせの候補 F（画面の中央。HikeiNoticeOrikaeshi.fOf）が避ける、戦闘の視界の障害物の画面上の範囲（#144 の PM判断
-- 2026-11-14 19:54「中央の戦闘視界（自分・敵・照準や予兆）を覆う可能性も障害物として評価し、GUI の空きだけで合格にしない」）。
-- Roblox の API は使わない。HikeiNoticeController がカメラの座標へ直した点を渡す。
--
-- - 画面へ映す計算は、縦の画角と画面の幅・高さだけで決まる（toeiOf）。窓口の SetScreenSize の仮の画面では、3D の描画は実際の
--   窓の大きさのままなので、実際の描画の座標は仮の画面の HUD の座標と合わない。仮の画面のときは、同じカメラ・同じ縦の画角で
--   仮の幅・高さの画面へ映したとして計算する（見込み。実機の合格にはしない）
-- - 取れた障害物の種類（TORERU）と、今のゲームに無くて取れないもの（照準・攻撃や秘計の予兆の円は、表示そのものが無い）を
--   分けて残す
local HikeiNoticeShikai = {}

export type Rect = { x: number, y: number, width: number, height: number }
export type Ten = { x: number, y: number, z: number }

-- 取れる障害物の種類（記録に書く順）。Jibun は自分のキャラクター、Teki は近くの敵（下忍・上忍・首領の体）、Hikei は秘計の
-- 仕掛けや演出（落石の岩・大火計の炎・大喝の波・兵糧庫の俵・爆発の輪）
HikeiNoticeShikai.TORERU = { "Jibun", "Teki", "Hikei" }
-- 今のゲームに表示そのものが無く、取れないもの
HikeiNoticeShikai.TORENAI = { "Shojun", "Yocho" }

-- カメラの座標の点（右が +x、上が +y、前が -z）を、縦の画角 fov 度・幅 haba・高さ takasa の画面へ映す。画面の左上が (0, 0)。
-- カメラの前に無い点は mae が false
function HikeiNoticeShikai.toeiOf(ten: Ten, fov: number, haba: number, takasa: number): (number, number, boolean)
	if ten.z > -1e-3 or haba <= 0 or takasa <= 0 then
		return 0, 0, false
	end
	local t = math.tan(math.rad(fov) / 2)
	local ny = (ten.y / -ten.z) / t
	local nx = (ten.x / -ten.z) / (t * haba / takasa)
	return (nx * 0.5 + 0.5) * haba, (0.5 - ny * 0.5) * takasa, true
end

-- 点の集まり（箱の 8 つの角など。カメラの座標）を囲む画面上の範囲。画面（0,0 から haba x takasa）の中へ切り、画面に掛から
-- なければ nil。ぜんぶカメラの後ろなら nil。カメラの前と後ろにまたがる（すぐ近くの）箱は、範囲を決められないので画面ぜんぶ
-- （障害物を小さく見積もらない）
function HikeiNoticeShikai.haniOf(ten: { Ten }, fov: number, haba: number, takasa: number): Rect?
	local hidari, ue, migi, shita = math.huge, math.huge, -math.huge, -math.huge
	local mae, ushiro = 0, 0
	for _, each in ten do
		local x, y, ok = HikeiNoticeShikai.toeiOf(each, fov, haba, takasa)
		if ok then
			mae += 1
			hidari, ue = math.min(hidari, x), math.min(ue, y)
			migi, shita = math.max(migi, x), math.max(shita, y)
		else
			ushiro += 1
		end
	end
	if mae == 0 then
		return nil
	end
	if ushiro > 0 then
		return { x = 0, y = 0, width = haba, height = takasa }
	end
	hidari, ue = math.max(hidari, 0), math.max(ue, 0)
	migi, shita = math.min(migi, haba), math.min(shita, takasa)
	if migi - hidari <= 0 or shita - ue <= 0 then
		return nil
	end
	return { x = hidari, y = ue, width = migi - hidari, height = shita - ue }
end

-- 箱（中心が原点、大きさ sx x sy x sz）の 8 つの角
function HikeiNoticeShikai.kadoOf(sx: number, sy: number, sz: number): { Ten }
	local kado: { Ten } = {}
	for _, x in { -0.5, 0.5 } do
		for _, y in { -0.5, 0.5 } do
			for _, z in { -0.5, 0.5 } do
				table.insert(kado, { x = x * sx, y = y * sy, z = z * sz })
			end
		end
	end
	return kado
end

-- 記録（List の Attribute の FShikai）。toreta は取れた種類ごとの数（取れなかった種類は入れない）、giji は仮の画面へ映した
-- 見込みか。「toreta=Jibun:1,Teki:3,Hikei:0 torenai=Shojun,Yocho giji=0|1」。取れなかった種類は「種類:-」
function HikeiNoticeShikai.kirokuOf(toreta: { [string]: number }, giji: boolean): string
	local parts: { string } = {}
	for _, shurui in HikeiNoticeShikai.TORERU do
		local kazu = toreta[shurui]
		table.insert(parts, if kazu then `{shurui}:{kazu}` else `{shurui}:-`)
	end
	return string.format(
		"toreta=%s torenai=%s giji=%d",
		table.concat(parts, ","),
		table.concat(HikeiNoticeShikai.TORENAI, ","),
		if giji then 1 else 0
	)
end

-- 障害物がぜんぶ取れたか（1 種類でも取れていなければ、候補 F は置かない）
function HikeiNoticeShikai.zenbuOf(toreta: { [string]: number }): boolean
	for _, shurui in HikeiNoticeShikai.TORERU do
		if toreta[shurui] == nil then
			return false
		end
	end
	return true
end

return HikeiNoticeShikai
