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
	{ "Hikei.Zengunhokyu.Name", "全軍補給", "Army Resupply" },
	-- 出撃前の画面の欄の見出し
	{ "Selection.Tokugi.Title", "特技", "Skills" },
	-- 秘計の説明（Hikei.describe。出撃前の画面の全文）と短い一文（Hikei.tanbunOf。墨帯のカットインと出撃前の札）。
	-- {seconds} は Config.luau の効果時間、{rate} は割合の文（Hikei.wariaiMojiOf）
	-- 期限は無く、その戦闘で奇襲するまで潜む（#113 の PM判断 2026-10-24。前は {秒} に 120 秒を入れていた）
	{
		"Hikei.Fukuhei.Description",
		"足元に味方の部隊を潜ませ、近づいた敵の部隊を奇襲して士気を下げる",
		"Hide an allied unit at your feet. It ambushes enemy units that approach and lowers their morale",
	},
	{
		"Hikei.Fukuhei.Tanbun",
		"足元に部隊を潜ませ、近づく敵を奇襲する",
		"Hide a unit at your feet to ambush approaching enemies",
	},
	{
		"Hikei.Rakuseki.Description",
		"落石地点の道を岩で塞ぎ、戦いの終わりまで敵の兵站線を切る（一本道は{seconds}秒）",
		"Block the road at a Rockfall point with rocks, cutting the enemy supply line until the battle ends ({seconds}s on the only road)",
	},
	-- 短い文は「道を塞ぎ、敵の兵站を切る」を基準にする（#114 の PM判断 2026-10-24 15:45。名札の2行目と同じ）
	{
		"Hikei.Rakuseki.Tanbun",
		"道を塞ぎ、敵の兵站を切る（一本道は{seconds}秒）",
		"Block the road to cut enemy supply ({seconds}s if only road)",
	},
	{
		"Hikei.Daikakei.Description",
		"決められた地域にいる敵へ、まとめて大ダメージを与える",
		"Deal heavy damage to all enemies in a set area",
	},
	{
		"Hikei.Daikakei.Tanbun",
		"大火計地域の敵にまとめて大ダメージを与える",
		"Deal heavy damage to all enemies in the Great Fire area",
	},
	{
		"Hikei.Hyoroko.Description",
		"中にいる味方の拠点を改築する。兵站線が切れても孤立しない",
		"Rebuild the allied base you're in. It won't be isolated even if its supply line is cut",
	},
	-- 対象は自分の軍の通常拠点だけ（本陣は NoTarget）。#136 の PM判断 2026-10-22 18:39 の文
	{
		"Hikei.Hyoroko.Tanbun",
		"味方の通常拠点を、兵站が切れても孤立しない兵糧庫にする",
		"Make a regular allied base a Granary that can't be isolated",
	},
	{
		"Hikei.Bakuhawana.Description",
		"中にいる味方の拠点に仕掛ける。耐久が3分の1まで減ると爆発し、拠点内の敵を吹き飛ばす",
		"Set a trap in the allied base you're in. When its durability falls to 1/3, it explodes and blasts away enemies inside",
	},
	{
		"Hikei.Bakuhawana.Tanbun",
		"耐久が{rate}で爆発し、拠点内の敵を吹き飛ばす",
		"Explodes at {rate} durability and blasts away enemies inside",
	},
	{
		"Hikei.Chohatsu.Description",
		"近くの敵の上忍を、{seconds}秒自分のところへ誘い出す",
		"Lure a nearby enemy Jonin to you for {seconds}s",
	},
	{
		"Hikei.Chohatsu.Tanbun",
		"近くの敵の上忍を、{seconds}秒自分へ誘い出す",
		"Lure a nearby enemy Jonin to you for {seconds}s",
	},
	{
		"Hikei.Kishinka.Description",
		"{seconds}秒、自分の攻撃と防御が上がり、のけぞらなくなる",
		"For {seconds}s, your Attack and Defense rise and you stop flinching",
	},
	{
		"Hikei.Kishinka.Tanbun",
		"{seconds}秒、攻撃と防御が上がり、のけぞらない",
		"For {seconds}s, Attack and Defense rise and you won't flinch",
	},
	{
		"Hikei.Daikatsu.Description",
		"敵の強化の秘計を打ち消し、周りの敵を{seconds}秒動揺させる",
		"Cancel enemy enhancement stratagems and leave nearby enemies Shaken for {seconds}s",
	},
	{
		"Hikei.Daikatsu.Tanbun",
		"周りの敵の強化を打ち消し、{seconds}秒動揺させる",
		"Cancel nearby enemy enhancements; Shaken for {seconds}s",
	},
	-- {rate} は Config.luau の Zengunhokyu 節の Rate（#524）
	{
		"Hikei.Zengunhokyu.Description",
		"味方の将と出撃メンバー全員の体力を、最大体力の{rate}回復する",
		"Restore {rate} of max HP to allied Jonin, Commanders, and all deployed members",
	},
	{
		"Hikei.Zengunhokyu.Tanbun",
		"味方の将とメンバーの体力を{rate}回復する",
		"All allies recover {rate} of max HP",
	},
	{ "Hikei.Wariai.Bunno", "{n}分の1", "1/{n}" },
	-- 持ち込む秘計が 0 枚になる理由（Hikei.fusokuTextOf。出撃前の秘計の欄）
	{
		"Selection.Hikei.Fusoku.Nokori",
		"覚えた秘計がほかのメンバーに渡り、秘計なしで出撃します。選び直すと調整できます",
		"Your stratagems go to other members, so you deploy without one. Change picks to adjust",
	},
	{
		"Selection.Hikei.Fusoku.Oboe",
		"覚えた秘計がないので、秘計なしで出撃します",
		"You have no learned stratagems, so you deploy without one",
	},
	-- 系統の名前・熟練度を上げる戦い方・その数の名前（Jukurendo.names・sourceNames・countNames）と、系統の見出し・熟練度の行
	{ "Keito.Buyu.Name", "武勇", "Valor" },
	{ "Keito.Chiryaku.Name", "知略", "Cunning" },
	{ "Keito.Kenro.Name", "堅牢", "Fortitude" },
	{ "Keito.Buyu.Source", "撃破", "KOs" },
	{ "Keito.Chiryaku.Source", "拠点の制圧", "capturing bases" },
	{ "Keito.Kenro.Source", "救援", "relief" },
	{ "Keito.Buyu.Count", "撃破数", "KOs" },
	{ "Keito.Chiryaku.Count", "制圧数", "Captures" },
	{ "Keito.Kenro.Count", "救援数", "Relief KOs" },
	{ "Keito.Title", "{keito}（{source}で上がる）", "{keito} (raised by {source})" },
	{ "Keito.ProgressAll", "熟練度 {jukurendo}　すべて覚えた", "Mastery {jukurendo}  All learned" },
	{
		"Keito.ProgressNext",
		"熟練度 {jukurendo}　あと {remaining} で{hikei}",
		"Mastery {jukurendo}  {remaining} more to {hikei}",
	},
	-- 特技の名前（Tokugi.names）と効果の文（Tokugi.describe。「攻撃 +3%」「防御 +1、+10%」）
	{ "Tokugi.Goriki1.Name", "剛力・壱", "Might I" },
	{ "Tokugi.Goriki2.Name", "剛力・弐", "Might II" },
	{ "Tokugi.Goriki3.Name", "剛力・参", "Might III" },
	{ "Tokugi.Ganken1.Name", "頑健・壱", "Vigor I" },
	{ "Tokugi.Ganken2.Name", "頑健・弐", "Vigor II" },
	{ "Tokugi.Teppeki1.Name", "鉄壁・壱", "Iron Wall I" },
	{ "Tokugi.Kenkyaku1.Name", "健脚・壱", "Swift Feet I" },
	{ "Tokugi.Hayawaza1.Name", "早業・壱", "Quick Hands I" },
	{ "Tokugi.Hayawaza2.Name", "早業・弐", "Quick Hands II" },
	{ "Tokugi.Gokui.Name", "極意", "Pinnacle" },
	{ "Tokugi.Effect", "{stat} {value}", "{stat} {value}" },
	{ "Tokugi.EffectBoth", "{stat} {add}、{multiply}", "{stat} {add}, {multiply}" },
	-- 能力値の名前（Stats.displayNames）
	{ "Stat.MaxHealth.Name", "体力", "HP" },
	{ "Stat.Attack.Name", "攻撃", "Attack" },
	{ "Stat.Defense.Name", "防御", "Defense" },
	{ "Stat.WalkSpeed.Name", "移動速度", "Move Speed" },
	{ "Stat.AttackSpeed.Name", "攻撃の速さ", "Attack Speed" },
	-- 特技の欄と特技ツリーの窓（通常の遊び方からは外してある。#150）
	{ "Selection.Tokugi.Open", "特技ツリーを開く", "Open Skill Tree" },
	{
		"Selection.Tokugi.Summary",
		"{character}　使える巻物 {available} 本　覚えた特技 {learned}/{total}",
		"{character}  Scrolls {available}  Skills {learned}/{total}",
	},
	{ "TokugiWindow.Title", "特技ツリー", "Skill Tree" },
	{ "TokugiWindow.TitleOf", "{character}の特技ツリー", "{character}'s Skill Tree" },
	{ "TokugiWindow.Status.Learned", "覚えた", "Learned" },
	{ "TokugiWindow.Status.Learnable", "覚えられる", "Can learn" },
	{ "TokugiWindow.Status.MakimonoShort", "巻物が足りない", "Not enough scrolls" },
	{ "TokugiWindow.Status.Zentei", "前提が足りない", "Prerequisites needed" },
	{ "TokugiWindow.Zentei", "前提　{zentei}", "Requires: {zentei}" },
	{ "TokugiWindow.ZenteiNone", "前提なし", "No prerequisites" },
	{ "TokugiWindow.Cost", "巻物 {makimono} 本", "Scrolls {makimono}" },
	{
		"TokugiWindow.Summary",
		"使える巻物 {available} 本（得た巻物の合計 {makimono} 本）　覚えた特技 {learned}/{total}",
		"Scrolls {available} (earned {makimono} in total)  Skills {learned}/{total}",
	},
	{
		"TokugiWindow.HintLoaded",
		"{summary}\n押すと巻物を使って覚える。覚えた特技は次の出撃から能力値に足す",
		"{summary}\nPress a skill to learn it with scrolls. Learned skills raise your stats from your next deployment",
	},
	{
		"TokugiWindow.HintFailed",
		"{summary}\n特技の記録を読み込めなかった。次の戦いは特技なしになる",
		"{summary}\nCouldn't load your skill records. Your next battle has no skills",
	},
	{
		"TokugiWindow.HintUnsaved",
		"{summary}\n巻物と特技の記録を保存できていない",
		"{summary}\nYour scrolls and skills aren't saved yet",
	},
	{
		"TokugiWindow.HintLoading",
		"{summary}\n特技の記録を読み込んでいる。読み込むまで覚えられない",
		"{summary}\nLoading your skill records. You can't learn skills until they load",
	},
	{ "TokugiWindow.ZenteiKugiri", "・", ", " },
}

return gyo
