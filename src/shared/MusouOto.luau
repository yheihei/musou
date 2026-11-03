--!strict
-- 無双乱舞の発動音（#138 の PM判断 2026-11-03 15:41。本人の添付音）。Roblox の API は使わない。鳴らすのは SoundPlayer.playMusouHatsudo、
-- 値は Config.luau の MusouOto 節にある。
--
-- - プレイヤーの奥義（CombatService）と、敵将の型のうち MusouHatsudo の付いた型（JoninKotaiService）の出し始めに 1 回だけ鳴らす。
--   当たるたびには鳴らさない。通常攻撃・秘計・命中の音は替えない
-- - Id を nil にすると、プレイヤーの奥義は今までの音（Sounds の Ougi）に戻り、敵将の型は鳴らさない
-- - 登録済みの別の音で鳴る時と回数を試せる（窓口の SetMusouOtoShiken が、このモジュールの Attribute の ShikenId に書く）

local Kanki = require("./Kanki")

local MusouOto = {}

-- 素材。出典と規約は README の「クレジット」にも書く。原本は Git の外（~/musou-work/sounds）に置く
MusouOto.SOZAI = {
	-- OtoLogic の公式ページの曲名
	name = "シャキーン04-2（短）",
	file = "Onoma-Syakiin04-2(Short).mp3",
	-- 素材の長さ（秒）。鳴らし終えた Sound を消す時刻に使う（登録した音の TimeLength は 2.13）
	nagasa = 2.168,
	source = "OtoLogic",
	page = "https://otologic.jp/free/se/syakiin01.html",
	license = "CC BY 4.0",
	licensePage = "https://otologic.jp/free/license.html",
}

-- 確認用に、登録の前に試す音のアセット ID を書く、このモジュールの Attribute
MusouOto.SHIKEN_ATTRIBUTE = "ShikenId"

-- 発動音に鳴らす音のアセット ID。確認用に試す音（shikenId）があればそれを、無ければ登録した素材（configId。Config.luau の
-- MusouOto 節の Id）を返す。どちらも無ければ nil（今までの音のまま）
function MusouOto.idOf(configId: unknown, shikenId: unknown): number?
	return Kanki.idOf(configId, shikenId)
end

return MusouOto
