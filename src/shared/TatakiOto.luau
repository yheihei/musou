--!strict
-- 棍棒が地面に届いた音（#138 の PM判断 2026-11-04 07:34。本人の添付音）。Roblox の API は使わない。鳴らすのは SoundPlayer.playTataki、
-- 値は Config.luau の TatakiOto 節にある。
--
-- - 敵将の型のうち Settchi の付いた型（JoninKotaiService）の、最初の判定の時刻に 1 回だけ鳴らす。逢魔刻の輪のように判定が続いても 1 打撃 1 回
-- - Id を nil にすると、登録済みの低い打撃音（Config.luau の TatakiOto 節の Daiyaku）で代える
-- - 登録済みの別の音で鳴る時と回数を試せる（窓口の SetTatakiOtoShiken が、このモジュールの Attribute の ShikenId に書く）

local Kanki = require("./Kanki")

local TatakiOto = {}

-- 素材。出典と規約は README の「クレジット」にも書く。原本は Git の外（~/musou-work/sounds）に置く
TatakiOto.SOZAI = {
	-- OtoLogic の公式ページの曲名
	name = "大砲01-1",
	file = "Cannon01-1.mp3",
	-- 素材の長さ（秒）。鳴らし終えた Sound を消す時刻に使う
	nagasa = 3.881,
	source = "OtoLogic",
	page = "https://otologic.jp/free/se/guns01.html",
	license = "CC BY 4.0",
	licensePage = "https://otologic.jp/free/license.html",
}

-- 確認用に、登録の前に試す音のアセット ID を書く、このモジュールの Attribute
TatakiOto.SHIKEN_ATTRIBUTE = "ShikenId"

-- 接地音に鳴らす音のアセット ID。確認用に試す音（shikenId）があればそれを、無ければ登録した素材（configId）を返す。どちらも無ければ nil（代わりの音）
function TatakiOto.idOf(configId: unknown, shikenId: unknown): number?
	return Kanki.idOf(configId, shikenId)
end

return TatakiOto
