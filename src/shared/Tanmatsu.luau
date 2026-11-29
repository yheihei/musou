--!strict
-- 端末の種類（タッチの端末か PC か）。クライアントは種類だけをサーバーへ知らせ（Remotes.ReportCameraView の 5 つ目の値）、
-- サーバーが下忍の個体の上限に倍率を掛ける（GeninKotai.capOf。#204 の PM判断 2026-11-29、本人「タブレットとスマホで重いので、
-- 7掛けぐらいにできる？」）。個体はサーバーが出して全員に写るので、出撃メンバーに 1 人でもタッチの端末がいれば、その戦場の
-- 上限を下げる。ステージ ID では分けない

local Tanmatsu = {}

export type Kind = "Touch" | "Pc"
-- 窓口の SetTanmatsu の扱い。Auto はクライアントの知らせのまま
export type Atsukai = "Touch" | "Pc" | "Auto"

-- クライアントから届いた値を種類にする。合わなければ nil
function Tanmatsu.parse(value: unknown): Kind?
	if value == "Touch" or value == "Pc" then
		return value :: Kind
	end
	return nil
end

-- 窓口の文字（touch・pc・auto。大文字と小文字は問わない）を扱いにする。合わなければ nil
function Tanmatsu.parseAtsukai(value: unknown): Atsukai?
	if type(value) ~= "string" then
		return nil
	end
	local text = string.lower(value)
	if text == "touch" then
		return "Touch"
	elseif text == "pc" then
		return "Pc"
	elseif text == "auto" then
		return "Auto"
	end
	return nil
end

-- クライアントの判断（タッチの配置を出す端末か。TouchControls.tabletKonkyoOf が nil でない）を、知らせる種類にする
function Tanmatsu.kindOf(touch: boolean): Kind
	return if touch then "Touch" else "Pc"
end

-- 1 人の端末の種類。窓口の扱い（Touch・Pc）があればそれ、無ければ（nil・Auto）クライアントの知らせ、知らせも無ければ Pc
function Tanmatsu.kimeru(hokoku: Kind?, atsukai: Atsukai?): Kind
	if atsukai == "Touch" or atsukai == "Pc" then
		return atsukai
	end
	return hokoku or "Pc"
end

-- 種類の並びに、タッチの端末が 1 人でもいるか（誰もいなければ false）
function Tanmatsu.touchAri(kinds: { Kind }): boolean
	for _, kind in kinds do
		if kind == "Touch" then
			return true
		end
	end
	return false
end

return Tanmatsu
