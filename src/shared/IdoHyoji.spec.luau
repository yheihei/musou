--!strict
local Config = require("./Config")
local IdoHyoji = require("./IdoHyoji")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local function tsuchi(
	ban: number,
	dan: IdoHyoji.TsuchiDan,
	shurui: IdoHyoji.Shurui?,
	riyu: IdoHyoji.Riyu?,
	basho: IdoHyoji.Basho?
): IdoHyoji.Tsuchi
	return { ban = ban, shurui = shurui or "Shutsugeki", dan = dan, riyu = riyu, basho = basho, kaisu = 0, hozon = nil }
end

local function oshita(shurui: IdoHyoji.Shurui, now: number): IdoHyoji.State
	local state, uketa = IdoHyoji.osu(IdoHyoji.new(), shurui, now)
	expect(uketa).toBe(true)
	return state
end

test("知らせは Attribute の文字列にして、同じ中身で読める", function()
	local list: { IdoHyoji.Tsuchi } = {
		tsuchi(1, "Hozon"),
		{ ban = 12, shurui = "Kikan", dan = "Setsuzoku", riyu = nil, basho = nil, kaisu = 2, hozon = 4.5 },
		{
			ban = 3,
			shurui = "Kikan",
			dan = "Shippai",
			riyu = "HozonShippai",
			basho = "ImaLobby",
			kaisu = 0,
			hozon = 5,
		},
	}
	for _, value in list do
		expect(IdoHyoji.yomu(IdoHyoji.kaku(value))).toEqual(value)
	end
end)

test("形の正しくない知らせは読まない", function()
	for _, value in
		{
			nil,
			12,
			"",
			"1|Shutsugeki|Hozon",
			"0|Shutsugeki|Hozon|||0|",
			"-1|Shutsugeki|Hozon|||0|",
			"1.5|Shutsugeki|Hozon|||0|",
			"1|Tabi|Hozon|||0|",
			"1|Shutsugeki|Oshita|||0|",
			"1|Shutsugeki|Junbi|||0|",
			-- 失敗は、サーバーの理由と場所が要る
			"1|Shutsugeki|Shippai|||0|",
			"1|Shutsugeki|Shippai|Kyohi|Lobby|0|",
			"1|Shutsugeki|Shippai|Teleport|Sakino|0|",
			-- 失敗でない段階は、理由と場所を持たない
			"1|Shutsugeki|Hozon|Teleport|Lobby|0|",
			"1|Shutsugeki|Hozon|||x|",
			"1|Shutsugeki|Hozon|||0|abc",
			"1|Shutsugeki|Hozon|||0|-1",
			"1|Shutsugeki|Hozon|||0||",
			string.rep("1", 100),
		} :: { any }
	do
		expect(IdoHyoji.yomu(value)).toBe(nil)
	end
	expect(IdoHyoji.yomu("1|Shutsugeki|Hozon|||0|")).toEqual(tsuchi(1, "Hozon"))
end)

test(
	"押した直後から覆いを出し、出撃前の画面は隠さない（拒否の文を出せるように）",
	function()
		local state = oshita("Shutsugeki", 10)
		expect(state.dan).toBe("Oshita")
		expect(state.shurui).toBe("Shutsugeki")
		expect(IdoHyoji.busy(state)).toBe(true)
		expect(IdoHyoji.kakusu(state)).toBe(false)
		expect(IdoHyoji.busy(IdoHyoji.new())).toBe(false)
	end
)

test("覆いを出している間は、出撃も帰還も受け付けない（連打と二重の操作）", function()
	local state = oshita("Shutsugeki", 10)
	local next, uketa = IdoHyoji.osu(state, "Shutsugeki", 10.1)
	expect(uketa).toBe(false)
	expect(next).toBe(state)
	next, uketa = IdoHyoji.osu(state, "Kikan", 10.2)
	expect(uketa).toBe(false)
	-- サーバーが番号を知らせた後も、着いた後の準備の間も同じ
	local hozon = IdoHyoji.tsuchi(state, tsuchi(1, "Hozon"), 10.3)
	next, uketa = IdoHyoji.osu(hozon, "Shutsugeki", 11)
	expect(uketa).toBe(false)
	local tsuita = IdoHyoji.tsuita(IdoHyoji.new(), "Shutsugeki", 0)
	next, uketa = IdoHyoji.osu(tsuita, "Kikan", 1)
	expect(uketa).toBe(false)
end)

test("サーバーの知らせで、保存の待ち・接続・やり直しへ進む", function()
	local state = oshita("Shutsugeki", 10)
	state = IdoHyoji.tsuchi(state, tsuchi(4, "Hozon"), 10.2)
	expect(state.dan).toBe("Hozon")
	expect(state.ban).toBe(4)
	expect(state.hajime).toBe(10.2)
	-- 覆いを出した時刻は押したときのまま
	expect(state.saisho).toBe(10)
	expect(IdoHyoji.kakusu(state)).toBe(true)
	state = IdoHyoji.tsuchi(state, { ban = 4, shurui = "Shutsugeki", dan = "Setsuzoku", kaisu = 0, hozon = 1.5 }, 11.7)
	expect(state.dan).toBe("Setsuzoku")
	expect(state.hozon).toBe(1.5)
	expect(state.hajime).toBe(11.7)
	state = IdoHyoji.tsuchi(state, { ban = 4, shurui = "Shutsugeki", dan = "Setsuzoku", kaisu = 1, hozon = 1.5 }, 13)
	expect(state.kaisu).toBe(1)
	-- 同じ段階のやり直しでは、期限を数え直さない
	expect(state.hajime).toBe(11.7)
	expect(IdoHyoji.jotai("Setsuzoku", "Shutsugeki", state.kaisu)).toBe("接続をやり直しています")
end)

test("押していない同行者も、知らせで覆いが出る", function()
	local state = IdoHyoji.tsuchi(IdoHyoji.new(), tsuchi(2, "Setsuzoku", "Kikan"), 30)
	expect(state.dan).toBe("Setsuzoku")
	expect(state.shurui).toBe("Kikan")
	expect(state.saisho).toBe(30)
	expect(IdoHyoji.busy(state)).toBe(true)
end)

test("失敗の知らせで覆いが外れ、理由と今いる場所が残る", function()
	local state = oshita("Shutsugeki", 0)
	state = IdoHyoji.tsuchi(state, tsuchi(1, "Hozon"), 0.1)
	state = IdoHyoji.tsuchi(state, tsuchi(1, "Shippai", "Shutsugeki", "HozonShippai", "Lobby"), 5.1)
	expect(IdoHyoji.busy(state)).toBe(false)
	expect(state.owatta).toBe(1)
	expect(state.owari).toBe(1)
	local kekka = state.kekka :: IdoHyoji.Kekka
	expect(kekka.riyu).toBe("HozonShippai")
	expect(kekka.basho).toBe("Lobby")
	expect(IdoHyoji.shippaiBun(kekka)).toBe(
		"記録を保存できなかったため、移動をやめました。ロビーにいます。もう一度出撃できます"
	)
	-- 押し直せる
	local _, uketa = IdoHyoji.osu(state, "Shutsugeki", 6)
	expect(uketa).toBe(true)
end)

test("古い失敗・遅れた知らせ・重なった知らせは、新しい表示を消さない", function()
	-- 1 回目が失敗で終わる
	local state = oshita("Shutsugeki", 0)
	state = IdoHyoji.tsuchi(state, tsuchi(1, "Setsuzoku"), 0.1)
	state = IdoHyoji.tsuchi(state, tsuchi(1, "Shippai", "Shutsugeki", "Teleport", "Lobby"), 3)
	expect(state.owari).toBe(1)
	-- 2 回目を押す
	local uketa: boolean
	state, uketa = IdoHyoji.osu(state, "Shutsugeki", 4)
	expect(uketa).toBe(true)
	-- 1 回目の失敗がもう一度届く（重なり）、1 回目の前の段階が遅れて届く
	local onaji = IdoHyoji.tsuchi(state, tsuchi(1, "Shippai", "Shutsugeki", "Teleport", "Lobby"), 4.1)
	expect(onaji).toBe(state)
	expect(IdoHyoji.tsuchi(state, tsuchi(1, "Setsuzoku"), 4.1)).toBe(state)
	expect(IdoHyoji.tsuchi(state, tsuchi(1, "Hozon"), 4.1)).toBe(state)
	expect(state.dan).toBe("Oshita")
	-- 2 回目の知らせが届いた後も、1 回目の失敗では消えない
	state = IdoHyoji.tsuchi(state, tsuchi(2, "Setsuzoku"), 4.2)
	expect(state.dan).toBe("Setsuzoku")
	expect(IdoHyoji.tsuchi(state, tsuchi(1, "Shippai", "Shutsugeki", "IdoKigen", "Lobby"), 30)).toBe(state)
	-- 同じ試行の、前の段階へ戻る知らせと、同じ知らせの重なりも捨てる
	expect(IdoHyoji.tsuchi(state, tsuchi(2, "Hozon"), 4.3)).toBe(state)
	expect(IdoHyoji.tsuchi(state, tsuchi(2, "Setsuzoku"), 4.4)).toBe(state)
	-- 2 回目の失敗は効く。もう一度届いても数え直さない
	state = IdoHyoji.tsuchi(state, tsuchi(2, "Shippai", "Shutsugeki", "InitFailed", "Lobby"), 9)
	expect(IdoHyoji.busy(state)).toBe(false)
	expect(state.owari).toBe(2)
	expect(IdoHyoji.tsuchi(state, tsuchi(2, "Shippai", "Shutsugeki", "InitFailed", "Lobby"), 9.1)).toBe(state)
end)

test(
	"拒否で消えるのは押した直後の表示だけ。サーバーが番号を知らせた後の表示と、着いた後の準備は消さない",
	function()
		local state = oshita("Shutsugeki", 0)
		local kyohi = IdoHyoji.kyohi(state)
		expect(IdoHyoji.busy(kyohi)).toBe(false)
		expect((kyohi.kekka :: IdoHyoji.Kekka).riyu).toBe("Kyohi")
		-- 理由は出撃前の画面が出すので、ここからは出さない
		expect(IdoHyoji.shippaiBun(kyohi.kekka :: IdoHyoji.Kekka)).toBe(nil)
		local hozon = IdoHyoji.tsuchi(state, tsuchi(1, "Hozon"), 0.1)
		-- 続けて押した 2 回目の NotLobby など
		expect(IdoHyoji.kyohi(hozon)).toBe(hozon)
		expect(IdoHyoji.kirikae(hozon)).toBe(hozon)
		local tsuita = IdoHyoji.tsuita(IdoHyoji.new(), "Shutsugeki", 0)
		expect(IdoHyoji.kyohi(tsuita)).toBe(tsuita)
		expect(IdoHyoji.kyohi(IdoHyoji.new()).owari).toBe(0)
	end
)

test(
	"押した直後に同じサーバーの中でフェーズが変わったら、何も書かずに覆いを外す",
	function()
		local state = IdoHyoji.kirikae(oshita("Kikan", 0))
		expect(IdoHyoji.busy(state)).toBe(false)
		expect(IdoHyoji.shippaiBun(state.kekka :: IdoHyoji.Kekka)).toBe(nil)
	end
)

test(
	"返事が無いまま期限が来たら、覆いを外して押し直せるようにする（送り直さない）",
	function()
		local state = oshita("Shutsugeki", 100)
		expect(IdoHyoji.toki(state, 100 + Config.Ido.OutoMachi - 0.1)).toBe(state)
		local owatta = IdoHyoji.toki(state, 100 + Config.Ido.OutoMachi)
		expect(IdoHyoji.busy(owatta)).toBe(false)
		expect(IdoHyoji.shippaiBun(owatta.kekka :: IdoHyoji.Kekka)).toBe(
			"サーバーから応答がありませんでした。今の場所のままです"
		)
		-- 期限の後に遅れて届いた知らせは、今の試行としてもう一度覆いを出す（サーバーは送っている最中）
		local okureta = IdoHyoji.tsuchi(owatta, tsuchi(1, "Setsuzoku"), 100 + Config.Ido.OutoMachi + 1)
		expect(okureta.dan).toBe("Setsuzoku")
		expect(okureta.saisho).toBe(100 + Config.Ido.OutoMachi + 1)
		-- 期限は覆いを出していないときには何もしない
		expect(IdoHyoji.toki(IdoHyoji.new(), 1000).owari).toBe(0)
	end
)

test(
	"サーバーの失敗の知らせが届かなくても、サーバーの期限より後で覆いを外す",
	function()
		local kigen = IdoHyoji.kigen("Setsuzoku", "Shutsugeki")
		expect(kigen > Config.Ido.HozonMachi + Config.Ido.IdoKigen).toBe(true)
		expect(IdoHyoji.kigen("Hozon", "Kikan")).toBe(kigen)
		local state = IdoHyoji.tsuchi(oshita("Kikan", 0), tsuchi(7, "Setsuzoku", "Kikan"), 1)
		expect(IdoHyoji.toki(state, 1 + kigen - 0.1)).toBe(state)
		local owatta = IdoHyoji.toki(state, 1 + kigen)
		expect(IdoHyoji.busy(owatta)).toBe(false)
		expect(owatta.owatta).toBe(7)
		expect(IdoHyoji.shippaiBun(owatta.kekka :: IdoHyoji.Kekka)).toBe(
			"移動が終わりませんでした。今の場所のままです"
		)
		-- 外した後に届いた、同じ試行の知らせでは出し直さない
		expect(IdoHyoji.tsuchi(owatta, tsuchi(7, "Setsuzoku", "Kikan"), 1 + kigen + 1)).toBe(owatta)
	end
)

test("押してからの返事の期限は、保存の待ちより短くない", function()
	-- 保存の待ちに入った知らせは押してすぐ届くが、返事の期限が短すぎると遅い回線で押し直しを誘う
	expect(Config.Ido.OutoMachi >= 3).toBe(true)
	expect(Config.Ido.HyojiYoyu > 0).toBe(true)
	expect(Config.Ido.KikanJunbiKigen > 0).toBe(true)
	expect(Config.Ido.ShippaiHyoji > 0).toBe(true)
	expect(Config.Ido.TenShuki > 0).toBe(true)
	expect(Config.Ido.UketsukeTomei > 0 and Config.Ido.UketsukeTomei < 1).toBe(true)
end)

test("切符を持って着いたら、準備が済むまで覆いを出す", function()
	local state = IdoHyoji.tsuita(IdoHyoji.new(), "Shutsugeki", 2)
	expect(state.dan).toBe("Junbi")
	expect(IdoHyoji.kakusu(state)).toBe(true)
	expect(IdoHyoji.jotai("Junbi", "Shutsugeki", 0)).toBe("戦場を準備しています")
	expect(IdoHyoji.jotai("Junbi", "Kikan", 0)).toBe("ロビーを準備しています")
	local dekita = IdoHyoji.junbiOwari(state, "Dekita")
	expect(IdoHyoji.busy(dekita)).toBe(false)
	expect(IdoHyoji.shippaiBun(dekita.kekka :: IdoHyoji.Kekka)).toBe(nil)
	-- 準備の間でなければ何もしない
	expect(IdoHyoji.junbiOwari(dekita, "Akirameta")).toBe(dekita)
end)

test(
	"着いたサーバーがあきらめたら、覆いを外して、今のサーバーのロビーにいると書く",
	function()
		local state = IdoHyoji.tsuita(IdoHyoji.new(), "Shutsugeki", 0)
		local akirameta = IdoHyoji.junbiOwari(state, "Akirameta")
		expect(IdoHyoji.busy(akirameta)).toBe(false)
		expect(IdoHyoji.shippaiBun(akirameta.kekka :: IdoHyoji.Kekka)).toBe(
			"出撃の準備ができませんでした。今のサーバーのロビーにいます"
		)
		-- サーバーの合図が読めなくても、期限で同じ終わり方になる
		expect(IdoHyoji.toki(state, Config.Ido.ErabiKigen - 0.1)).toBe(state)
		local kigen = IdoHyoji.toki(state, Config.Ido.ErabiKigen)
		expect(IdoHyoji.busy(kigen)).toBe(false)
		expect(IdoHyoji.shippaiBun(kigen.kekka :: IdoHyoji.Kekka)).toBe(
			"出撃の準備ができませんでした。今のサーバーのロビーにいます"
		)
		-- もう戦いが始まっていたときは、待機の表示に任せる
		local yameta = IdoHyoji.junbiOwari(state, "Yameta")
		expect(IdoHyoji.shippaiBun(yameta.kekka :: IdoHyoji.Kekka)).toBe(nil)
	end
)

test(
	"着いたサーバーが出撃を中止したら、覆いを外して、そろわなかったことと今いる場所を書く（#190）",
	function()
		local bun =
			"全員がそろわなかったため、出撃を中止しました。今のサーバーのロビーにいます"
		-- 切符を持って着いて、準備の覆いを出している人
		local state = IdoHyoji.tsuita(IdoHyoji.new(), "Shutsugeki", 0)
		local chushi = IdoHyoji.chushi(state)
		expect(IdoHyoji.busy(chushi)).toBe(false)
		local kekka = chushi.kekka :: IdoHyoji.Kekka
		expect(kekka.riyu).toBe("Chushi")
		expect(kekka.basho).toBe("ImaLobby")
		expect(IdoHyoji.shippaiBun(kekka)).toBe(bun)
		expect(chushi.owari).toBe(state.owari + 1)
		-- 準備の終わりとして渡しても同じ文
		expect(IdoHyoji.shippaiBun(IdoHyoji.junbiOwari(state, "Chushi").kekka :: IdoHyoji.Kekka)).toBe(bun)
		-- 覆いを出していない人（切符が読めずに着いた人）にも出す
		local nashi = IdoHyoji.chushi(IdoHyoji.new())
		expect(IdoHyoji.shippaiBun(nashi.kekka :: IdoHyoji.Kekka)).toBe(bun)
		-- 帰還を送っている間の表示と、帰還して着いた準備には触らない
		local kikan = IdoHyoji.osu(IdoHyoji.new(), "Kikan", 0)
		expect(IdoHyoji.chushi(kikan)).toBe(kikan)
		local tsuita = IdoHyoji.tsuita(IdoHyoji.new(), "Kikan", 0)
		expect(IdoHyoji.chushi(tsuita)).toBe(tsuita)
		-- 中止の後の「公開ロビーへ戻る」の知らせ（番号 1 から）は、そのまま読む
		local modoru = IdoHyoji.tsuchi(chushi, {
			ban = 1,
			shurui = "Kikan",
			dan = "Setsuzoku",
			riyu = nil,
			basho = nil,
			kaisu = 0,
			hozon = nil,
		}, 1)
		expect(modoru.dan).toBe("Setsuzoku")
		-- 中止の後は、戦闘のサーバーのロビーで「公開ロビーへ戻る」を出し、リーダーの帰還を受け付ける（待っている間は受け付けない）
		expect(IdoHyoji.modoruDasu(true, "Lobby")).toBe(true)
		expect(IdoHyoji.modoreru(true, "Lobby", true, false)).toBe(true)
		expect(IdoHyoji.modoreru(true, "Lobby", true, true)).toBe(false)
		-- 着いたサーバーが出撃を中止した後は、リーダーが全員を移す帰還を受け付けない（各自が本人だけで帰る。#190）
		expect(IdoHyoji.modoreru(true, "Lobby", true, false, true)).toBe(false)
		expect(IdoHyoji.modoreru(true, "Lobby", true, false, false)).toBe(true)
	end
)

test(
	"帰還して着いたロビーの準備は、期限で覆いを外すだけ（公開ロビーには着いている）",
	function()
		local state = IdoHyoji.tsuita(IdoHyoji.new(), "Kikan", 0)
		expect(IdoHyoji.toki(state, Config.Ido.KikanJunbiKigen - 0.1)).toBe(state)
		local kigen = IdoHyoji.toki(state, Config.Ido.KikanJunbiKigen)
		expect(IdoHyoji.busy(kigen)).toBe(false)
		expect((kigen.kekka :: IdoHyoji.Kekka).riyu).toBe("JunbiKigen")
		expect(IdoHyoji.shippaiBun(kigen.kekka :: IdoHyoji.Kekka)).toBe(nil)
	end
)

test("帰還できずに今のサーバーのロビーに残ったら、帰還できたとは書かない", function()
	for _, riyu in { "HozonShippai", "HozonJikangire", "Teleport", "InitFailed", "IdoKigen" } :: { IdoHyoji.Riyu } do
		local state = IdoHyoji.tsuchi(oshita("Kikan", 0), tsuchi(1, "Shippai", "Kikan", riyu, "ImaLobby"), 1)
		local bun = IdoHyoji.shippaiBun(state.kekka :: IdoHyoji.Kekka) :: string
		expect(string.find(bun, "今のサーバーのロビーにいます", 1, true) ~= nil).toBe(true)
		expect(
			string.find(bun, "できませんでした", 1, true) ~= nil
				or string.find(bun, "やめました", 1, true) ~= nil
		).toBe(true)
	end
	local state = IdoHyoji.tsuchi(oshita("Kikan", 0), tsuchi(1, "Shippai", "Kikan", "Teleport", "ImaLobby"), 1)
	expect(IdoHyoji.shippaiBun(state.kekka :: IdoHyoji.Kekka)).toBe(
		"公開ロビーへ帰還できませんでした。今のサーバーのロビーにいます"
	)
end)

test("1人の出撃が移れなかったら、このサーバーで出撃すると書く", function()
	local state = IdoHyoji.tsuchi(oshita("Shutsugeki", 0), tsuchi(1, "Shippai", "Shutsugeki", "InitFailed", "Koko"), 1)
	expect(IdoHyoji.shippaiBun(state.kekka :: IdoHyoji.Kekka)).toBe(
		"戦場へ移動できませんでした。このサーバーで出撃します"
	)
end)

test("押した直後から覆いを出すのは、移動になるときだけ", function()
	-- 帰還は戦闘のサーバーからだけ
	expect(IdoHyoji.idoSuru("Kikan", true, false, false, 1)).toBe(true)
	expect(IdoHyoji.idoSuru("Kikan", false, true, true, 1)).toBe(false)
	-- 出撃は、募集の組ならいつも、主のパーティーは旗が有効で 1 人のときだけ
	expect(IdoHyoji.idoSuru("Shutsugeki", false, false, true, 3)).toBe(true)
	expect(IdoHyoji.idoSuru("Shutsugeki", false, true, false, 1)).toBe(true)
	expect(IdoHyoji.idoSuru("Shutsugeki", false, true, false, 2)).toBe(false)
	expect(IdoHyoji.idoSuru("Shutsugeki", false, false, false, 1)).toBe(false)
	-- 戦闘のサーバーからの出撃（リトライの後）は移動しない
	expect(IdoHyoji.idoSuru("Shutsugeki", true, true, true, 1)).toBe(false)
	expect(IdoHyoji.tsugi(true)).toBe("Kikan")
	expect(IdoHyoji.tsugi(false)).toBe("Shutsugeki")
end)

test("公開ロビーへ戻るボタンは、戦闘のサーバーのロビーでだけ出す", function()
	expect(IdoHyoji.modoruDasu(true, "Lobby")).toBe(true)
	-- 公開ロビーでは出さない
	expect(IdoHyoji.modoruDasu(false, "Lobby")).toBe(false)
	for _, phase in { "EventScene", "Battle", "Ketchaku", "Result" } do
		expect(IdoHyoji.modoruDasu(true, phase)).toBe(false)
		expect(IdoHyoji.modoruDasu(false, phase)).toBe(false)
	end
	expect(IdoHyoji.modoruText()).toBe("公開ロビーへ戻る")
end)

test(
	"ロビーからの帰還は、戦闘のサーバーのロビーで、リーダーが、切符からの出撃を待っていないときだけ受け付ける",
	function()
		expect(IdoHyoji.modoreru(true, "Lobby", true, false)).toBe(true)
		expect(IdoHyoji.modoreru(false, "Lobby", true, false)).toBe(false)
		expect(IdoHyoji.modoreru(true, "Result", true, false)).toBe(false)
		expect(IdoHyoji.modoreru(true, "Battle", true, false)).toBe(false)
		expect(IdoHyoji.modoreru(true, "Lobby", false, false)).toBe(false)
		expect(IdoHyoji.modoreru(true, "Lobby", true, true)).toBe(false)
	end
)

test("帰還の試行が終わった直後は、公開ロビーへ戻るを受け付けない", function()
	local machi = Config.Ido.ModoruMachi
	expect(machi > 0).toBe(true)
	-- まだ試行が無ければ待たない
	expect(IdoHyoji.modoruMachi(nil, 100)).toBe(false)
	expect(IdoHyoji.modoruNokori(nil, 100)).toBe(0)
	-- 終わった瞬間と、150ms 後の 2 回目のクリック
	expect(IdoHyoji.modoruMachi(100, 100)).toBe(true)
	expect(IdoHyoji.modoruMachi(100, 100.15)).toBe(true)
	expect(IdoHyoji.modoruNokori(100, 100.15)).toBeNear(machi - 0.15)
	-- 過ぎたら受け付ける
	expect(IdoHyoji.modoruMachi(100, 100 + machi)).toBe(false)
	expect(IdoHyoji.modoruNokori(100, 100 + machi)).toBe(0)
	expect(IdoHyoji.modoruNokori(100, 100 + machi + 5)).toBe(0)
end)

test(
	"公開ロビーへ戻るの下の 1 行は、リーダー以外に理由、2 人以上のリーダーに一緒に移る人",
	function()
		expect(IdoHyoji.modoruSetsumei(false, 1)).toBe("リーダーだけが戻せます")
		expect(IdoHyoji.modoruSetsumei(false, 3)).toBe("リーダーだけが戻せます")
		expect(IdoHyoji.modoruSetsumei(true, 1)).toBe(nil)
		expect(IdoHyoji.modoruSetsumei(true, 2)).toBe("出撃メンバー全員で戻ります")
		expect(IdoHyoji.modoruSetsumei(true, 4)).toBe("出撃メンバー全員で戻ります")
	end
)

test("押した直後のフェーズの変化は、押したときのフェーズと比べる", function()
	-- リザルトから押した帰還が、同じサーバーのロビーへ戻った
	expect(IdoHyoji.kirikaeta("Kikan", "Result", "Lobby")).toBe(true)
	expect(IdoHyoji.kirikaeta("Kikan", "Result", "Result")).toBe(false)
	-- ロビーから押した帰還は、ロビーのままなら覆いを外さない（PartyState が届いただけ）
	expect(IdoHyoji.kirikaeta("Kikan", "Lobby", "Lobby")).toBe(false)
	expect(IdoHyoji.kirikaeta("Shutsugeki", "Lobby", "Lobby")).toBe(false)
	expect(IdoHyoji.kirikaeta("Shutsugeki", "Lobby", "EventScene")).toBe(true)
	-- 押したときのフェーズが分からなければ、出撃はロビー、帰還はリザルトから
	expect(IdoHyoji.kirikaeta("Shutsugeki", nil, "Lobby")).toBe(false)
	expect(IdoHyoji.kirikaeta("Kikan", nil, "Result")).toBe(false)
	expect(IdoHyoji.kirikaeta("Kikan", nil, "Lobby")).toBe(true)
end)

test(
	"ロビーから押した帰還も、連打は 1 つにまとまり、失敗の知らせで覆いが外れて押し直せる。古い知らせは新しい試行を消さない",
	function()
		local state = oshita("Kikan", 10)
		local again, uketa = IdoHyoji.osu(state, "Kikan", 10.1)
		expect(uketa).toBe(false)
		expect(again).toBe(state)
		state = IdoHyoji.tsuchi(state, tsuchi(4, "Hozon", "Kikan"), 10.2)
		expect(IdoHyoji.busy(state)).toBe(true)
		local shippai = tsuchi(4, "Shippai", "Kikan", "HozonShippai", "ImaLobby")
		state = IdoHyoji.tsuchi(state, shippai, 12)
		expect(IdoHyoji.busy(state)).toBe(false)
		local kekka = state.kekka :: IdoHyoji.Kekka
		expect(kekka.basho).toBe("ImaLobby")
		expect(IdoHyoji.shippaiBun(kekka) ~= nil).toBe(true)
		-- 押し直した新しい試行（番号 5）を、前の試行（番号 4）の遅れた知らせは消さない
		local nextState, uketa2 = IdoHyoji.osu(state, "Kikan", 20)
		expect(uketa2).toBe(true)
		expect(IdoHyoji.tsuchi(nextState, shippai, 20.1)).toBe(nextState)
		nextState = IdoHyoji.tsuchi(nextState, tsuchi(5, "Setsuzoku", "Kikan"), 20.2)
		expect(nextState.dan).toBe("Setsuzoku")
		expect(IdoHyoji.tsuchi(nextState, shippai, 20.3)).toBe(nextState)
		expect(IdoHyoji.busy(nextState)).toBe(true)
	end
)

test("覆いの文は、見出しと状態の 1 行。文は重ならない", function()
	expect(IdoHyoji.midashi("Shutsugeki")).toBe("戦場へ移動中")
	expect(IdoHyoji.midashi("Kikan")).toBe("ロビーへ帰還中")
	expect(IdoHyoji.jotai("Oshita", "Kikan", 0)).toBe("受付を待っています")
	expect(IdoHyoji.jotai("Hozon", "Kikan", 0)).toBe("記録を保存しています")
	expect(IdoHyoji.jotai("Yomikomi", "Kikan", 0)).toBe("記録を読み込んでいます")
	expect(IdoHyoji.jotai("Setsuzoku", "Kikan", 0)).toBe("サーバーへ接続しています")
	local list = IdoHyoji.bunIchiran()
	expect(#list).toBe(27)
	local seen: { [string]: boolean } = {}
	for _, text in list do
		expect(seen[text]).toBe(nil)
		seen[text] = true
		-- 進み具合の割合は書かない
		expect(string.find(text, "%%") == nil).toBe(true)
	end
end)

test("計測の 1 行は、無い値を - にして、送った側と着いた側の版を添える", function()
	expect(IdoHyoji.keisokuBun({
		shurui = "Shutsugeki",
		ban = 3,
		hyoji = 0.016,
		hozon = 0,
		ido = 6.25,
		junbi = 2.5,
		moto = "1/120",
		saki = "1/121",
		kekka = "Dekita",
	})).toBe("shurui=Shutsugeki ban=3 hyoji=0.016 hozon=0.0 ido=6.2 junbi=2.5 moto=1/120 saki=1/121 kekka=Dekita")
	expect(IdoHyoji.keisokuBun({ shurui = "Kikan" })).toBe(
		"shurui=Kikan ban=- hyoji=- hozon=- ido=- junbi=- moto=- saki=- kekka=-"
	)
end)

test(
	"中止の後に常設する文は、中止を見たときに出す文と同じ（理由と今いる場所）",
	function()
		local state = IdoHyoji.chushi(IdoHyoji.new())
		expect(IdoHyoji.chushiBun()).toBe(IdoHyoji.shippaiBun(state.kekka :: IdoHyoji.Kekka))
		expect(IdoHyoji.chushiBun()).toBe(
			"全員がそろわなかったため、出撃を中止しました。今のサーバーのロビーにいます"
		)
	end
)

test(
	"帰還の下に常設する理由は、最後に終わった試行が帰還の失敗のときだけ。今いる場所は重ねない",
	function()
		expect(IdoHyoji.kikanShippaiBun(nil)).toBe(nil)
		-- 中止を見ただけ（出撃の試行）では出さない
		expect(IdoHyoji.kikanShippaiBun(IdoHyoji.chushi(IdoHyoji.new()).kekka)).toBe(nil)
		expect(IdoHyoji.kikanShippaiBun({ shurui = "Kikan", riyu = "Kyohi", basho = "Ima", ban = 0 })).toBe(nil)
		expect(IdoHyoji.kikanShippaiBun({ shurui = "Kikan", riyu = "HozonShippai", basho = "ImaLobby", ban = 2 })).toBe(
			"記録を保存できなかったため、移動をやめました"
		)
		expect(IdoHyoji.kikanShippaiBun({ shurui = "Kikan", riyu = "HozonJikangire", basho = "ImaLobby", ban = 2 })).toBe(
			"記録を保存できなかったため、移動をやめました"
		)
		expect(IdoHyoji.kikanShippaiBun({ shurui = "Kikan", riyu = "YomikomiShippai", basho = "ImaLobby", ban = 2 })).toBe(
			"記録を読み込めるまで、公開ロビーへは戻れません。もう一度お試しください"
		)
		expect(IdoHyoji.kikanShippaiBun({ shurui = "Kikan", riyu = "YomikomiJikangire", basho = "ImaLobby", ban = 2 })).toBe(
			"記録を読み込めるまで、公開ロビーへは戻れません。もう一度お試しください"
		)
		for _, riyu in { "Teleport", "InitFailed", "IdoKigen" } :: { IdoHyoji.Riyu } do
			expect(IdoHyoji.kikanShippaiBun({ shurui = "Kikan", riyu = riyu, basho = "ImaLobby", ban = 2 })).toBe(
				"サーバーへ接続できなかったため、公開ロビーへ戻れませんでした"
			)
		end
		-- リーダーが全員を移す今までの帰還の文は変えない
		expect(IdoHyoji.riyuBun({ shurui = "Kikan", riyu = "Teleport", basho = "ImaLobby", ban = 2 })).toBe(
			"公開ロビーへ帰還できませんでした"
		)
		expect(IdoHyoji.riyuBun({ shurui = "Kikan", riyu = "YomikomiShippai", basho = "ImaLobby", ban = 2 })).toBe(
			"記録を読み込めるまで、公開ロビーへは戻れません"
		)
		expect(IdoHyoji.kikanShippaiBun({ shurui = "Kikan", riyu = "OutoNashi", basho = "Ima", ban = 0 })).toBe(
			"サーバーから応答がありませんでした"
		)
	end
)

test(
	"読み込みの理由の知らせは、失敗の知らせとして読めて、覆いを外して理由を残す",
	function()
		for _, riyu in { "YomikomiShippai", "YomikomiJikangire" } :: { IdoHyoji.Riyu } do
			local text = IdoHyoji.kaku({
				ban = 4,
				shurui = "Kikan",
				dan = "Shippai",
				riyu = riyu,
				basho = "ImaLobby",
				kaisu = 0,
				hozon = 5,
			})
			local yonda = IdoHyoji.yomu(text) :: IdoHyoji.Tsuchi
			expect(yonda.riyu).toBe(riyu)
			local mae = IdoHyoji.osu(IdoHyoji.new(), "Kikan", 10)
			local next = IdoHyoji.tsuchi(mae, yonda, 11)
			expect(IdoHyoji.busy(next)).toBe(false)
			expect((next.kekka :: IdoHyoji.Kekka).riyu).toBe(riyu)
			expect(IdoHyoji.shippaiBun(next.kekka :: IdoHyoji.Kekka)).toBe(
				"記録を読み込めるまで、公開ロビーへは戻れません。今のサーバーのロビーにいます"
			)
		end
	end
)

test(
	"読み込みの待ちの知らせは保存の待ちと分けて読めて、同じ試行の中で入れ替わる（接続の後へは戻らない）",
	function()
		local function tsuchiOf(dan: IdoHyoji.TsuchiDan): IdoHyoji.Tsuchi
			return { ban = 1, shurui = "Kikan", dan = dan, kaisu = 0 }
		end
		expect(IdoHyoji.yomu(IdoHyoji.kaku(tsuchiOf("Yomikomi")))).toEqual(tsuchiOf("Yomikomi"))
		local state = IdoHyoji.osu(IdoHyoji.new(), "Kikan", 0)
		state = IdoHyoji.tsuchi(state, tsuchiOf("Yomikomi"), 0.1)
		expect(state.dan).toBe("Yomikomi")
		expect(IdoHyoji.jotai(state.dan :: IdoHyoji.Dan, "Kikan", 0)).toBe("記録を読み込んでいます")
		-- 読めた後に、書いていない変更を待つ
		state = IdoHyoji.tsuchi(state, tsuchiOf("Hozon"), 1)
		expect(state.dan).toBe("Hozon")
		state = IdoHyoji.tsuchi(state, tsuchiOf("Yomikomi"), 1.5)
		expect(state.dan).toBe("Yomikomi")
		state = IdoHyoji.tsuchi(state, tsuchiOf("Setsuzoku"), 2)
		expect(IdoHyoji.tsuchi(state, tsuchiOf("Yomikomi"), 2.1)).toBe(state)
		-- 期限は保存の待ちと同じ（サーバーの上限と移動の期限の後）
		expect(IdoHyoji.kigen("Yomikomi", "Kikan")).toBe(IdoHyoji.kigen("Hozon", "Kikan"))
	end
)

test("中止の後の帰還の下の 1 行は、人数によらず出す", function()
	expect(IdoHyoji.modoruJibunSetsumei()).toBe("自分だけが戻ります")
end)
