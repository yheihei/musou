--!strict
-- プレイヤーの記録の読み込みと読み直しの決まり（#190 の PM判断 2026-11-14 14:54）。Roblox の API は使わない。
-- 読み書きするのは PlayerStore で、ここは「取りに行くか・読んだ結果を採るか・溜めた変更をどう重ねるか」と、読み込みの様子の
-- 名前だけを決める。
--
-- - 読めている記録と、読み込みの途中の記録は、取りに行かない（同じ人・同じストアの読み込みを重ねない）
-- - 読み込む間に保存が成功していたら、読んだ結果は捨てる（書いた記録の方が新しい。古い結果で上書きしない）
-- - 溜めた変更は消さない。読んだ記録にもう当たっている分（書けたのに応答がエラーだった分）だけ、重ねない
-- - 保存済みの記録が無かった正常な読み込み（Shinki）と、読み込めずに仮の空の記録で続けている（Kari）を分ける
-- - 読み直しが済んでも、終わった帰還の試行は動かさない（送るかは、次の本人の操作で KobetsuKikan が見直す。
--   IdoService は読み込みの終わりを聞いていない）

local YomiNaoshi = {}

-- 記録 1 つの読み込みの様子
export type Jotai =
	"Chu" -- 読み込みの途中（入室のときの読み込みも、読み直しも）
	| "Atta" -- 読めて、保存済みの記録があった
	| "Shinki" -- 読めて、保存済みの記録が無かった（新規。正常）
	| "Kowareta" -- 読めたが、記録として読めない値だった（新規として扱っている）
	| "Kari" -- 読み込めなかった（仮の空の記録で続けている）
	| "Kaita" -- 読み込めないまま保存できた（書いて返った記録を保存済みの記録にしている）
	| "Keshita" -- 窓口で消して新規にした

-- 読み直しを始めるか
export type Toru =
	"Toru" -- 取りに行く
	| "Inai" -- その人の記録が無い（入室していない）
	| "Chu" -- 読み込みの途中（入室のときの読み込みか、前の読み直し）。重ねない
	| "Sumi" -- もう読めている（か、保存できている）。取り直さない

-- 読んだ結果の扱い
export type Saiyo =
	"Toru" -- 取り込む
	| "Suteru" -- 読み込む間に保存が成功していた（か、その人が抜けた）。捨てる

-- 読み直しを始めるか。iru はその人の記録があるか、ready は入室のときの読み込みを終えたか、loaded は保存済みの記録を
-- 読めているか（一度でも保存できたときも）、yomiChu は読み直しの途中か
function YomiNaoshi.toru(input: { iru: boolean, ready: boolean, loaded: boolean, yomiChu: boolean }): Toru
	if not input.iru then
		return "Inai"
	elseif not input.ready or input.yomiChu then
		return "Chu"
	elseif input.loaded then
		return "Sumi"
	end
	return "Toru"
end

-- 読んだ結果を取り込むか。iru は読み始めたときの記録が今もその人の記録か、loaded は今、保存済みの記録を読めているか
-- （読み込む間に保存が成功すると true になる）
function YomiNaoshi.saiyo(input: { iru: boolean, loaded: boolean }): Saiyo
	return if input.iru and not input.loaded then "Toru" else "Suteru"
end

-- 読んだ記録に重ねない、溜めた変更の先頭の件数。applied は読んだ記録にこの入室の変更が何件目まで当たっているか、
-- written は書けたと確かめた件数、pending は溜めている件数。残りは消さずに、読んだ記録へ受けた順に当て直す
function YomiNaoshi.tobasu(applied: number, written: number, pending: number): number
	return math.clamp(applied - written, 0, pending)
end

-- 読んだ結果の名前。yometa は読めたか、nashi は保存済みの値が無かったか（DataStore の値が nil）、
-- kiroku は読んだ値を記録にできたか
function YomiNaoshi.kekka(yometa: boolean, nashi: boolean, kiroku: boolean): Jotai
	if not yometa then
		return "Kari"
	elseif nashi then
		return "Shinki"
	end
	return if kiroku then "Atta" else "Kowareta"
end

-- 画面と窓口に出す今の様子。ready は入室のときの読み込みを終えたか、yomiChu は読み直しの途中か、saigo は最後に採った結果
function YomiNaoshi.ima(ready: boolean, yomiChu: boolean, saigo: Jotai): Jotai
	return if not ready or yomiChu then "Chu" else saigo
end

-- 保存できたときの、最後に採った結果の名前。読めていた記録（loaded）はそのまま、読めていなかった記録は Kaita
function YomiNaoshi.kaita(loaded: boolean, saigo: Jotai): Jotai
	return if loaded then saigo else "Kaita"
end

-- 保存済みの記録を読めた扱いにするか（サーバーを移る前の検査。Kari だけが読み込めていない）
function YomiNaoshi.yometa(jotai: Jotai): boolean
	return jotai ~= "Chu" and jotai ~= "Kari"
end

-- 窓口に出す 1 つの記録の様子（名前:様子/読み込みの世代/捨てた結果の数/見送った読み直しの数）
function YomiNaoshi.bun(name: string, jotai: Jotai, sedai: number, suteta: number, miokutta: number): string
	return string.format("%s:%s/%d/%d/%d", name, jotai, sedai, suteta, miokutta)
end

return YomiNaoshi
