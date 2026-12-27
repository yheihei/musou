--!strict
-- 操作キャラクターのチャージ攻撃が、Skill charge-kogeki の決まりに合うかを Config の値から計算する。Studio は使わない（数秒）。
--   lune run .agents/skills/charge-kogeki/scripts/shindan.luau              操作キャラクターの全員
--   lune run .agents/skills/charge-kogeki/scripts/shindan.luau Jin Nemu     人物を選ぶ
-- 直す所は行の頭に「×」、見て決める所は「△」を付け、最後に数を出す。× があれば終了コード 1。
-- 秒はどれも、人物の攻撃の速さで割った実際の秒。溜めの姿の良し悪し・音の聞こえ方・見た目は数えられないので、録画で見る。
-- 表の「1体の威力」は、4 スタッド先の 1 体に当たる判定の合計。「敵が動けない」は、下忍が地上から飛んだ時の目安（宙で当て直す C3 は、実際より短く出る。将は飛ぶ高さが低い）。

local process = require("@lune/process")

local R = "../../../../src/shared/"
local ActionState = require(R .. "ActionState")
local AtariTome = require(R .. "AtariTome")
local Characters = require(R .. "Characters") :: any
local Config = require(R .. "Config") :: any
local HibanaHade = require(R .. "HibanaHade") :: any
local Hirumi = require(R .. "Hirumi")
local HitShape = require(R .. "HitShape")
local KameraYure = require(R .. "KameraYure")
local Motions = require(R .. "Motions") :: any
local Sounds = require(R .. "Sounds") :: any
local Tegotae = require(R .. "Tegotae")
local Ugoki = require(R .. "Ugoki") :: any

-- のけぞりの中につながる余裕（秒）。60 コマ/秒の約 5 コマ。短いと、通信の揺れや 1 コマの遅れで抜けることがある
local YOYU = 0.08
-- 飛び道具が届くまでの秒を数える距離（スタッド）。連撃が届く間合いの遠い側
local KYORI = 8
-- 1 体の威力を数える間合い（スタッド。近い間合い。八方の撒きは離れるほど当たる本数が減る）と、的の体の半径（スタッド）
local MAAI, HABA = 4, 1
-- 止めの遅れが、次の行動の受付まで残ってよい秒（今の 8 人の最大は 0.068）
local NOKORI = 0.08
-- 1 人に当て続けた時の、C4 までの連撃の威力の上限（通常の連打に対する割合）
local SHO_WARIAI = 1
-- 溜めの点（hari・kamae）の無いクリップを、当たりまで何倍に引き伸ばしてよいか
local NOBASU = 1.15
local GOSA = 0.0015
local OMOSA = { "Shime", "Tame", "Ougi" }

local dame, miru = 0, 0
local function iu(shirushi: string, bun: string)
	if shirushi == "×" then
		dame += 1
	elseif shirushi == "△" then
		miru += 1
	end
	print(string.format("  %s %s", shirushi, bun))
end

-- 判定が KYORI 先の相手に届くまでの秒（飛び道具だけ遅れる。HitShape.query）
local function todokuByo(hit: any): number
	local kata = hit.Shape
	return if kata.Kind == "Line" and kata.Speed then KYORI / kata.Speed else 0
end

-- 次の行動へ移れる時刻。CancelFrom が技の長さを過ぎていても、技が終われば移れる（ActionState の expire）
local function akeru(waza: any): number
	return math.min(waza.CancelFrom, ActionState.duration(waza))
end

-- 正面の MAAI 先に立つ 1 体に当たる威力の合計。向きの違う飛び道具（八方の撒きなど）は、当たる本数だけを数える
local GENTEN = { position = vector.create(0, 0, 0), look = vector.create(0, 0, -1) }
local MATO = vector.create(0, 0, -MAAI)
local function shomen(waza: any): number
	local wa = 0
	for _, h in ActionState.hits(waza) do
		local kata = HitShape.fromDef(h.hit.Shape, Config.Hitbox.Height)
		if HitShape.test(kata, HitShape.gentenOf(GENTEN, h.hit), MATO, HABA) then
			wa += h.hit.Power
		end
	end
	return wa
end

-- 締めが当たった下忍が動けない秒（のけぞり、または飛んで倒れて起きるまで）
local function mubobi(hit: any): number
	local teki = Config.EnemyReaction
	if hit.Reaction == "Flinch" then
		return teki.Flinch
	end
	local ue = (hit.Knockback or 0) * (if hit.Reaction == "Launch" then teki.LaunchLift else teki.KnockbackLift)
	return 2 * ue / teki.Gravity + teki.Down + teki.GetUp
end

-- 締めの重さの順（通常 6 段目 < チャージの締め < 奥義）
local function omosaNoJun(na: string, tsuyosaOf: (omosa: string, kazu: number) -> number)
	if tsuyosaOf("Ougi", 1) == 0 then
		iu("△", `{na}の奥義が 0。見た目の層が揺らしているか確かめる`)
	end
	for _, kazu in { 1, Config.Tegotae.Tome.Ninzu.Kazu, Config.KameraYure.Ninzu.Kazu } do
		local atai = {}
		for _, omosa in OMOSA do
			atai[omosa] = tsuyosaOf(omosa, kazu)
		end
		local moji = string.format("%s %d 体 %.3f < %.3f < %.3f", na, kazu, atai.Shime, atai.Tame, atai.Ougi)
		if atai.Tame <= atai.Shime then
			iu("×", moji .. " チャージの締めが通常 6 段目より重くない")
		elseif atai.Ougi > 0 and atai.Tame >= atai.Ougi then
			iu("×", moji .. " チャージの締めが奥義より軽くない")
		end
	end
end

-- 表に行があるか。多くは無くてもエラーにならず、黙って弱くなる
local function gyoOMiru(bukishu: string, dansu: number)
	local mitame = Config.WazaMitame.Bukishu[bukishu]
	if not (mitame and mitame.Tame) then
		iu("×", "WazaMitame.Bukishu の Tame が無い。溜めの合図の筆が出ない")
	elseif #mitame.Tame.Hone ~= dansu then
		iu("×", `WazaMitame の Tame.Hone が {#mitame.Tame.Hone} 段ぶん。チャージは {dansu} 段`)
	end
	if not (mitame and mitame.ChargeKogeki and #mitame.ChargeKogeki == dansu) then
		iu("×", "WazaMitame.Bukishu の ChargeKogeki が段の数だけ無い。技の軌跡が出ない")
	end
	if not Config.KameraYure.Bukishu[bukishu] then
		iu("×", "KameraYure.Bukishu の行が無い。カメラが揺れない")
	end
	if not Config.Tegotae.Tome.Bukishu[bukishu] then
		iu("・", "Tegotae.Tome.Bukishu の行が無いので Kihon の止め（重い武器だけ行を足す）")
	end
	local hanatsu = Config.Sound.Tame.Hanatsu[bukishu]
	if not hanatsu then
		iu(
			"×",
			"Sound.Tame.Hanatsu の行が無い。溜めの音が鳴らず、前からのチャージの音だけになる"
		)
		return
	end
	for _, na in hanatsu.Oto do
		if not Sounds.aruKa(na) then
			iu("×", `放つ音 {na} が Sounds.luau に登録されていない（か、ID が 0）。鳴らない`)
		elseif not Config.Sound.Volume[na] then
			iu("△", `放つ音 {na} の Sound.Volume が無い。0.5 で鳴る`)
		end
	end
end

-- 溜めの姿があるか。骨の表は、Config の時刻と長さに合っているか（Config だけ変えると、体と判定がずれる）
local function sugataOMiru(id: string, bukishu: string, dan: number, waza: any, hatsu: number)
	local mei = Ugoki.actionMeiOf("ChargeKogeki", dan)
	local function kuraberu(clip: any, nagasa: number, na: string)
		local utsu = ActionState.hits(waza)[1].at
		if math.abs(clip.length - nagasa) > GOSA or math.abs((clip.utsu or utsu) - utsu) > GOSA then
			iu(
				"×",
				string.format(
					"C%d %s の長さ %.3f・打つ時刻 %.3f が Config（%.3f・%.3f）と違う。書き出し直す",
					dan,
					na,
					clip.length,
					clip.utsu or utsu,
					nagasa,
					utsu
				)
			)
		end
	end
	local sosa, kasane = Ugoki.SOSA[id], Ugoki.TAME[id]
	if sosa then
		if not sosa[mei] then
			iu("×", `C{dan} Ugoki.SOSA に {mei} が無い。1 段目の動きで代わる`)
		else
			kuraberu(sosa[mei], ActionState.duration(waza), "Ugoki.SOSA")
		end
		return
	end
	if kasane then
		if not kasane[mei] then
			iu("×", `C{dan} Ugoki.TAME に {mei} が無い。溜めの姿が出ない`)
		else
			kuraberu(kasane[mei], waza.Startup, "Ugoki.TAME")
		end
		return
	end
	local moto = Motions.MeshySources.Bukishu[bukishu]
	local clip = moto and moto.ChargeKogeki and moto.ChargeKogeki[dan]
	if not clip then
		iu("×", `C{dan} 動きが無い（Ugoki.SOSA・Ugoki.TAME・Motions のどれにも無い）`)
	elseif not (clip.kamae and clip.hari) and hatsu > clip.utsu[1] * NOBASU then
		iu(
			"△",
			`C{dan} Motions の取得元に hari・kamae が無く、振りかぶりが遅回しになる。溜めに見えるか録画で見る`
		)
	end
end

local function shiraberu(id: string)
	local chara = Characters.get(id)
	local bukishu: string? = chara and chara.bukishu
	local stats = Config.Stats.Characters[id]
	local kumi = bukishu and Config.Bukishu[bukishu]
	print(`\n== {id}（{bukishu}）`)
	if not (chara and chara.playable and bukishu and stats and kumi) then
		iu(
			"×",
			"Characters（playable・bukishu）・Config.Stats.Characters・Config.Bukishu の行がそろっていない。先に足す"
		)
		return
	end
	local hayasa: number, kougeki: number = stats.AttackSpeed, stats.Attack
	print(`  攻撃 {kougeki} 速さ {hayasa}`)
	for i = 1, 6 do
		local futsu, charge = kumi.Attack[i], kumi.ChargeKogeki[i]
		if not (futsu and charge and #(futsu.Hits or {}) > 0 and #(charge.Hits or {}) > 0) then
			iu("×", `通常 {i} 段目か C{i} の行か Hits が無い。先に足す`)
			return
		end
	end

	gyoOMiru(bukishu, #kumi.ChargeKogeki)
	if Ugoki.SOSA[id] and not Ugoki.HITO[id] then
		iu("×", "Ugoki.HITO の行が無い。骨の表の動きが 1 つも出ない")
	end

	local osoi = 0
	for _, waza in kumi.Attack do
		osoi = math.max(osoi, ActionState.hits(waza)[1].at / hayasa)
	end
	local mitame = Config.WazaMitame.Bukishu[bukishu]
	print("        当たる  進み始め つながる余裕 1体の威力 敵が動けない 後の隙 差し引き")
	for dan, waza in kumi.ChargeKogeki do
		local hits = ActionState.hits(waza)
		local hajime, owari = hits[1], hits[#hits]
		local hatsu = hajime.at / hayasa
		local jiyu = (akeru(waza) - owari.at) / hayasa
		local tsunagari = "-"
		if dan > 1 then
			local mae = kumi.Attack[dan - 1]
			local maeHits = ActionState.hits(mae)
			local maeOwari = maeHits[#maeHits]
			local aida = (akeru(mae) - maeOwari.at) / hayasa - todokuByo(maeOwari.hit) + hatsu + todokuByo(hajime.hit)
			local yoyu = Config.EnemyReaction.Flinch - aida
			tsunagari = string.format("%.2f", yoyu)
			if yoyu <= 0 then
				iu("×", `C{dan} 通常 {dan - 1} 段目ののけぞりが先に明ける（余裕 {tsunagari} 秒）`)
			elseif yoyu < YOYU - GOSA then
				iu("△", `C{dan} のけぞりの余裕が {tsunagari} 秒しかない（目安 {YOYU} 秒）`)
			end
		end
		if hatsu <= osoi then
			iu(
				"×",
				string.format(
					"C%d 当たるまで %.2f 秒。通常で一番遅い段（%.2f 秒）より遅くない",
					dan,
					hatsu,
					osoi
				)
			)
		end
		if waza.CancelFrom > ActionState.duration(waza) + GOSA then
			iu(
				"×",
				`C{dan} CancelFrom が技の長さより長い。技が終われば動けるので、後の隙は延びない`
			)
		end
		if (waza.Advance or 0) ~= 0 and not waza.AdvanceFrom then
			iu(
				"△",
				`C{dan} AdvanceFrom が無く、溜めの間も体が進む。足が滑って見えないか録画で見る`
			)
		end
		if not HibanaHade.shimeWazaOf(bukishu, "ChargeKogeki", dan) then
			iu("×", `C{dan} HibanaHade.ShimeWaza に無い。締めの重さ・火花・音にならない`)
		end
		sugataOMiru(id, bukishu, dan, waza, hatsu)
		for _, so in (mitame and mitame.ChargeKogeki and mitame.ChargeKogeki[dan]) or {} do
			if (so.Yure or 0) > 0 then
				iu(
					"△",
					`C{dan} 見た目の層にも Yure {so.Yure} がある。締めの揺れと続いて 2 回揺れないか録画で見る`
				)
			end
		end
		if todokuByo(owari.hit) > 0 then
			iu(
				"△",
				`C{dan} 締めが飛び道具（Line）。体は止まらず、揺れは届いた時に出る。新しい技は、その場で当たる形にする`
			)
		else
			local state = AtariTome.new()
			AtariTome.tomeru(
				state,
				0,
				Tegotae.tomeOf(bukishu, { omosa = "Tame", kazu = Config.Tegotae.Tome.Ninzu.Kazu } :: any)
			)
			local nokori = AtariTome.zureOf(state, jiyu)
			if nokori > NOKORI then
				iu("△", string.format("C%d 止めの遅れが次の受付まで %.3f 秒残る", dan, nokori))
			end
		end
		local ugokenai = mubobi(owari.hit)
		print(
			string.format(
				"    C%d %7.2f %8s %9s %11.0f %11.2f %8.2f %8.2f",
				dan,
				hatsu,
				if (waza.Advance or 0) == 0 then "-" else string.format("%.2f", (waza.AdvanceFrom or 0) / hayasa),
				tsunagari,
				shomen(waza) * kougeki,
				ugokenai,
				jiyu,
				ugokenai - jiyu
			)
		)
	end

	-- C4 の最初の判定 1 つで、無傷の下忍が倒れるか
	local c4 = kumi.ChargeKogeki[4]
	local ichigeki = ActionState.hits(c4)[1].hit
	local atae: number, tairyoku: number = ichigeki.Power * kougeki, Config.Genin.MaxHealth
	local moji = string.format("C4 の一撃 %.1f / 下忍の体力 %d", atae, tairyoku)
	if atae >= tairyoku then
		iu("・", moji)
	elseif ichigeki.Doku then
		iu("・", `{moji} 残りは毒 {math.ceil((tairyoku - atae) / Config.Poison.Damage)} 回で倒れる`)
	else
		iu("×", moji .. " 無傷の下忍が残る")
	end

	-- 1 人に当て続けた時、C4 まで入れるのが通常の連打より速くならないか（1 秒あたり。毒は続いている間の分を足す）
	local function byoAtari(wazaRetsu: { any }): number
		local wa, byo = 0, 0
		for _, waza in wazaRetsu do
			wa += shomen(waza) * kougeki
			byo += akeru(waza) / hayasa
		end
		return wa / byo
	end
	local made4 = byoAtari({ kumi.Attack[1], kumi.Attack[2], kumi.Attack[3], c4 })
	if ichigeki.Doku then
		made4 += Config.Poison.Damage / Config.Poison.Interval
	end
	local wariai = made4 / byoAtari(kumi.Attack)
	iu(
		if wariai > SHO_WARIAI then "△" else "・",
		string.format("1 人に当て続けた時の威力は、C4 までの連撃が通常 6 段の %.2f 倍", wariai)
	)

	-- 将は、1 つの連なりでのけぞる秒の合計に上限がある。5 段目までの当たりを順に受けさせ、踏ん張られずに C6 へ続くか
	for _, shuryo in { false, true } do
		local mado = Hirumi.madoOf(shuryo)
		local jotai, hajimari = Hirumi.new(), 0
		for i = 1, 5 do
			for _, h in ActionState.hits(kumi.Attack[i]) do
				local kekka = Hirumi.kimeru(mado, jotai, hajimari + h.at / hayasa, false)
				jotai = kekka.jotai
				if kekka.kimekata ~= "Hirumu" then
					iu(
						"△",
						`{if shuryo then "首領" else "上忍"}が通常 {i} 段目で踏ん張り、C6 までつながらない（Hirumi の Gendo {mado.Gendo} 秒）`
					)
					break
				end
			end
			hajimari += akeru(kumi.Attack[i]) / hayasa
		end
	end

	omosaNoJun("体の止め", function(omosa, kazu)
		-- 遅れの上限（Tegotae 節の Jogen）で切られた後の、一番遅れた時の秒で比べる
		local state = AtariTome.new()
		AtariTome.tomeru(state, 0, Tegotae.tomeOf(bukishu, { omosa = omosa, kazu = kazu } :: any))
		return AtariTome.zureOf(state, state.byo)
	end)
	if Config.KameraYure.Bukishu[bukishu] then
		omosaNoJun("カメラの揺れ", function(omosa, kazu)
			return KameraYure.tsuyosaOf(bukishu, omosa, kazu)
		end)
	end
end

local hitobito: { string } = table.clone(process.args) :: any
if #hitobito == 0 then
	for _, clan in Characters.clanIds do
		for _, chara in Characters.playableOf(clan) do
			table.insert(hitobito, chara.id)
		end
	end
end
print(
	string.format(
		"のけぞりの標準値 %.2f 秒。飛び道具は %d スタッド先に届くまでを数える",
		Config.EnemyReaction.Flinch,
		KYORI
	)
)
for _, id in hitobito do
	shiraberu(id)
end
print(string.format("\n%d 人。× %d 件、△ %d 件", #hitobito, dame, miru))
process.exit(if dame > 0 then 1 else 0)
