--!strict
-- 画面の文字の表の領域: 秘計・系統と熟練度・特技・能力値（docs/i18n/hikei-tokugi.md）。
-- 1 行は「{ キー, 日本語, 英語 }」。まとめるのは MojiHyo、引くのは Moji（書き方の決まりは MojiHyo の頭）。

local gyo: { { string } } = {
	-- 秘計の名前（Hikei.nameOf。日本語は Hikei.luau の定義と同じ）
	{ "Hikei.Fukuhei.Name", "伏兵", "Ambush" },
	{ "Hikei.Rakuseki.Name", "落石", "Rockfall" },
	{ "Hikei.Daikakei.Name", "大火計", "Great Fire" },
	{ "Hikei.Hyoroko.Name", "兵糧庫", "Granary" },
	{ "Hikei.Bakuhawana.Name", "爆破罠", "Blast Trap" },
	{ "Hikei.Chohatsu.Name", "挑発", "Taunt" },
	{ "Hikei.Kishinka.Name", "鬼神化", "Demon Form" },
	{ "Hikei.Daikatsu.Name", "大喝", "War Cry" },
	-- 系統の名前と、数えたものの名前（Jukurendo.nameOf・countNameOf。日本語は Jukurendo.luau の定義と同じ）
	{ "Keito.Buyu.Name", "武勇", "Valor" },
	{ "Keito.Buyu.Count", "撃破数", "KOs" },
	{ "Keito.Chiryaku.Name", "知略", "Cunning" },
	{ "Keito.Chiryaku.Count", "制圧数", "Captures" },
	{ "Keito.Kenro.Name", "堅牢", "Fortitude" },
	{ "Keito.Kenro.Count", "救援数", "Relief KOs" },
}

return gyo
