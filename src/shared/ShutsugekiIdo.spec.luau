--!strict
local Config = require("./Config")
local Hikei = require("./Hikei")
local RejectMessage = require("./RejectMessage")
local RemoteSchema = require("./RemoteSchema")
local ShutsugekiIdo = require("./ShutsugekiIdo")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local function kippuOf(): ShutsugekiIdo.Kippu
	return ShutsugekiIdo.shutsugekiKippu("iga_1", {
		{ id = 11, chara = "karma", hikei = { "hyoroko", "rakuseki" } },
		{ id = -2, chara = nil, hikei = {} },
	})
end

test(
	"経路の旗の既定は、本番のサーバーで有効、Studio のテストで無効（#187、本人 2026-11-12）",
	function()
		expect(ShutsugekiIdo.hata(false)).toBe(Config.Ido.Yukou)
		expect(ShutsugekiIdo.hata(true)).toBe(Config.Ido.YukouStudio)
		expect(Config.Ido.Yukou).toBe(true)
		-- Studio で移った先は同期した直後のコードを持たないので、既定で使わない
		expect(Config.Ido.YukouStudio).toBe(false)
	end
)

test("選び直しの期限は到着を待つ期限より長い", function()
	expect(Config.Ido.ErabiKigen > Config.Ido.TochakuKigen).toBe(true)
	expect(Config.Ido.ErabiMachi > 0).toBe(true)
end)

test("出撃の切符は作ったものを読み戻せる", function()
	local kippu = kippuOf()
	expect(ShutsugekiIdo.yomu(kippu)).toEqual(kippu)
	expect(kippu.shurui).toBe("Shutsugeki")
	expect(kippu.stage).toBe("iga_1")
end)

test("切符を作るとき、渡した秘計の表を共有しない", function()
	local hikei = { "hyoroko" }
	local kippu = ShutsugekiIdo.shutsugekiKippu("iga_1", { { id = 1, chara = "karma", hikei = hikei } })
	table.insert(hikei, "rakuseki")
	expect((kippu.members :: { ShutsugekiIdo.Member })[1].hikei).toEqual({ "hyoroko" })
end)

test("切符のリーダーはメンバーの中の人だけ", function()
	local members = { { id = 11, chara = "karma", hikei = {} }, { id = 12, chara = nil, hikei = {} } }
	local kippu = ShutsugekiIdo.shutsugekiKippu("iga_1", members, 12)
	expect((ShutsugekiIdo.yomu(kippu) :: ShutsugekiIdo.Kippu).leader).toBe(12)
	-- リーダーの無い切符（#187 の1人の経路）も読める
	expect((ShutsugekiIdo.yomu(kippuOf()) :: ShutsugekiIdo.Kippu).leader).toBe(nil)
	expect(ShutsugekiIdo.yomu(ShutsugekiIdo.shutsugekiKippu("iga_1", members, 99))).toBe(nil)
	local broken = ShutsugekiIdo.shutsugekiKippu("iga_1", members, 12) :: any
	broken.leader = "12"
	expect(ShutsugekiIdo.yomu(broken)).toBe(nil)
end)

test("帰還の切符は種類だけを持つ", function()
	local kippu = ShutsugekiIdo.kikanKippu()
	expect(ShutsugekiIdo.yomu(kippu)).toEqual(kippu)
	expect(kippu.stage).toBe(nil)
	expect(kippu.members).toBe(nil)
	-- 帰還の切符に余計な値が付いていても、種類だけを読む
	expect(ShutsugekiIdo.yomu({ v = ShutsugekiIdo.VERSION, shurui = "Kikan", stage = "iga_1" })).toEqual(kippu)
end)

test("切符でないものは読まない", function()
	expect(ShutsugekiIdo.yomu(nil)).toBe(nil)
	expect(ShutsugekiIdo.yomu("Shutsugeki")).toBe(nil)
	expect(ShutsugekiIdo.yomu({})).toBe(nil)
	expect(ShutsugekiIdo.yomu({ kensho = 185 })).toBe(nil)
	expect(ShutsugekiIdo.yomu({ v = ShutsugekiIdo.VERSION, shurui = "Hoka" })).toBe(nil)
end)

test("版の違う切符は読まない", function()
	local kippu = kippuOf() :: any
	kippu.v = ShutsugekiIdo.VERSION + 1
	expect(ShutsugekiIdo.yomu(kippu)).toBe(nil)
end)

test("形の崩れた出撃の切符は読まない", function()
	local function broken(change: (kippu: any) -> ()): ShutsugekiIdo.Kippu?
		local kippu = kippuOf() :: any
		change(kippu)
		return ShutsugekiIdo.yomu(kippu)
	end
	expect(broken(function(kippu)
		kippu.stage = nil
	end)).toBe(nil)
	expect(broken(function(kippu)
		kippu.stage = "iga 1; drop"
	end)).toBe(nil)
	expect(broken(function(kippu)
		kippu.members = {}
	end)).toBe(nil)
	expect(broken(function(kippu)
		kippu.members = "all"
	end)).toBe(nil)
	expect(broken(function(kippu)
		kippu.members = { a = kippu.members[1] }
	end)).toBe(nil)
	expect(broken(function(kippu)
		kippu.members[1].id = "11"
	end)).toBe(nil)
	expect(broken(function(kippu)
		kippu.members[1].id = 1.5
	end)).toBe(nil)
	expect(broken(function(kippu)
		kippu.members[1].id = 0
	end)).toBe(nil)
	expect(broken(function(kippu)
		kippu.members[1].chara = 3
	end)).toBe(nil)
	expect(broken(function(kippu)
		kippu.members[1].hikei = nil
	end)).toBe(nil)
	expect(broken(function(kippu)
		kippu.members[1].hikei = { "hyoroko", "hyoroko" }
	end)).toBe(nil)
	expect(broken(function(kippu)
		kippu.members[1].hikei = { 1 }
	end)).toBe(nil)
	-- 同じ人が2回
	expect(broken(function(kippu)
		kippu.members[2].id = kippu.members[1].id
	end)).toBe(nil)
end)

test("人数と秘計の枚数は上限まで", function()
	local members: { ShutsugekiIdo.Member } = {}
	for index = 1, Config.Party.MaxMembers + 1 do
		table.insert(members, { id = index, chara = nil, hikei = {} })
	end
	expect(ShutsugekiIdo.yomu(ShutsugekiIdo.shutsugekiKippu("iga_1", members))).toBe(nil)
	table.remove(members)
	expect(ShutsugekiIdo.yomu(ShutsugekiIdo.shutsugekiKippu("iga_1", members)) ~= nil).toBe(true)

	local hikei: { string } = {}
	for index = 1, Hikei.MOCHIKOMI_MAX + 1 do
		table.insert(hikei, `hikei_{index}`)
	end
	local one = { { id = 1, chara = nil, hikei = hikei } }
	expect(ShutsugekiIdo.yomu(ShutsugekiIdo.shutsugekiKippu("iga_1", one))).toBe(nil)
	table.remove(hikei)
	expect(ShutsugekiIdo.yomu(ShutsugekiIdo.shutsugekiKippu("iga_1", one)) ~= nil).toBe(true)
end)

test("読んだ切符は元の表と別の写し", function()
	local raw = kippuOf()
	local kippu = ShutsugekiIdo.yomu(raw) :: ShutsugekiIdo.Kippu
	table.insert((raw.members :: { ShutsugekiIdo.Member })[1].hikei, "fukuhei")
	expect((kippu.members :: { ShutsugekiIdo.Member })[1].hikei).toEqual({ "hyoroko", "rakuseki" })
end)

test("切符から本人の分を引ける", function()
	local kippu = kippuOf()
	expect((ShutsugekiIdo.memberOf(kippu, 11) :: ShutsugekiIdo.Member).chara).toBe("karma")
	expect(ShutsugekiIdo.memberOf(kippu, 99)).toBe(nil)
	expect(ShutsugekiIdo.memberOf(ShutsugekiIdo.kikanKippu(), 11)).toBe(nil)
end)

test("本番の戦闘のサーバーは予約サーバーの印で決め、切符は見ない", function()
	local kippu = kippuOf()
	expect(ShutsugekiIdo.isSentoServer("guid", 0, false, nil)).toBe(true)
	-- 公開サーバーは、出撃の切符を持った人が入っても戦闘のサーバーにならない（切符は作り変えられる）
	expect(ShutsugekiIdo.isSentoServer("", 0, false, kippu)).toBe(false)
	-- 持ち主のいるプライベートサーバーはロビー
	expect(ShutsugekiIdo.isSentoServer("vip", 123, false, kippu)).toBe(false)
end)

test("Studio の戦闘のサーバーは出撃の切符で決める（PrivateServerId はいつも空）", function()
	expect(ShutsugekiIdo.isSentoServer("", 0, true, kippuOf())).toBe(true)
	expect(ShutsugekiIdo.isSentoServer("", 0, true, nil)).toBe(false)
	-- 帰還した先はロビー
	expect(ShutsugekiIdo.isSentoServer("", 0, true, ShutsugekiIdo.kikanKippu())).toBe(false)
end)

test("送るのは、旗が有効で、戦闘のサーバーでなく、1人の出撃だけ", function()
	expect(ShutsugekiIdo.okuruBeki(true, false, 1)).toBe(true)
	expect(ShutsugekiIdo.okuruBeki(false, false, 1)).toBe(false)
	-- 戦闘のサーバーでのリトライからの出撃は、同じサーバーで始める
	expect(ShutsugekiIdo.okuruBeki(true, true, 1)).toBe(false)
	expect(ShutsugekiIdo.okuruBeki(true, false, 2)).toBe(false)
	expect(ShutsugekiIdo.okuruBeki(true, false, 0)).toBe(false)
end)

test(
	"着いたサーバーは全員とリーダーが着いたら始め、期限が来てもそろわなければ中止する（#190 の PM判断 2026-11-14）",
	function()
		local kigen = Config.Ido.TochakuKigen
		-- 全員到着
		expect(ShutsugekiIdo.tochaku(3, 3, true, 0)).toBe("Hajimeru")
		expect(ShutsugekiIdo.tochaku(4, 4, true, kigen - 0.1)).toBe("Hajimeru")
		-- 1 人未着。期限までは待ち、期限が来たら着いた人だけでは始めずに中止する
		expect(ShutsugekiIdo.tochaku(3, 2, true, kigen - 0.1)).toBe("Matsu")
		expect(ShutsugekiIdo.tochaku(3, 2, true, kigen)).toBe("Chushi")
		expect(ShutsugekiIdo.tochaku(4, 1, true, kigen - 0.1)).toBe("Matsu")
		expect(ShutsugekiIdo.tochaku(4, 1, true, kigen)).toBe("Chushi")
		-- 期限を大きく過ぎても中止のまま（待ちを延ばさない）
		expect(ShutsugekiIdo.tochaku(4, 3, true, kigen + 100)).toBe("Chushi")
		-- 誰も数えられなくても、期限で中止する（出撃前の画面に任せて、いる人だけで始めさせない）
		expect(ShutsugekiIdo.tochaku(3, 0, false, kigen - 0.1)).toBe("Matsu")
		expect(ShutsugekiIdo.tochaku(3, 0, false, kigen)).toBe("Chushi")
		-- メンバーのいない切符は読まれないが、来ても始めずに期限で中止する
		expect(ShutsugekiIdo.tochaku(0, 0, true, 0)).toBe("Matsu")
		expect(ShutsugekiIdo.tochaku(0, 0, true, kigen)).toBe("Chushi")
	end
)

test("リーダー未着では始めない。期限で中止する", function()
	local kigen = Config.Ido.TochakuKigen
	-- リーダー以外が着いた
	expect(ShutsugekiIdo.tochaku(3, 2, false, 0)).toBe("Matsu")
	expect(ShutsugekiIdo.tochaku(3, 2, false, kigen)).toBe("Chushi")
	-- 数がそろっていても（数え方の食い違い）、リーダーが着いていなければ始めない
	expect(ShutsugekiIdo.tochaku(2, 2, false, 0)).toBe("Matsu")
	expect(ShutsugekiIdo.tochaku(2, 3, false, kigen)).toBe("Chushi")
	-- 期限の前にリーダーが遅れて着けば、その時点で始める
	expect(ShutsugekiIdo.tochaku(3, 3, true, kigen - 0.1)).toBe("Hajimeru")
end)

test("期待 1 人（1人の出撃と 1 人の組）は、着いたらすぐ始める", function()
	-- 1人の出撃の切符はリーダーが無いので、呼ぶ側が true を渡す。1 人の組はリーダー本人
	expect(ShutsugekiIdo.tochaku(1, 1, true, 0)).toBe("Hajimeru")
	expect(ShutsugekiIdo.tochaku(1, 1, true, Config.Ido.TochakuKigen + 100)).toBe("Hajimeru")
	-- 到着の待ちの期限は、選び直しの期限より短い（そろった後も、記録の読み込みを待って選び直しをくり返す時間が残る）
	expect(Config.Ido.TochakuKigen < Config.Ido.ErabiKigen).toBe(true)
	expect(ShutsugekiIdo.erabinaosu(Config.Ido.TochakuKigen)).toBe(true)
end)

local function kumiKippu(shiko: string?): ShutsugekiIdo.Kippu
	return ShutsugekiIdo.shutsugekiKippu("iga_1", {
		{ id = 11, chara = "karma", hikei = { "hyoroko", "rakuseki" } },
		{ id = 22, chara = "aun", hikei = {} },
	}, 11, shiko)
end

test(
	"切符は試行の名前を運ぶ。形が正しくなければ読まない。無い切符（前の版）も読む",
	function()
		local yonda = ShutsugekiIdo.yomu(kumiKippu("3F2504E0-4F89-11D3-9A0C-0305E82C3301")) :: ShutsugekiIdo.Kippu
		expect(yonda.shiko).toBe("3F2504E0-4F89-11D3-9A0C-0305E82C3301")
		expect((ShutsugekiIdo.yomu(kumiKippu(nil)) :: ShutsugekiIdo.Kippu).shiko).toBe(nil)
		for _, warui in { "", "a b", "a|b", string.rep("a", 65) } do
			expect(ShutsugekiIdo.yomu(kumiKippu(warui))).toBe(nil)
		end
		local kata = kumiKippu("abc") :: any
		kata.shiko = 5
		expect(ShutsugekiIdo.yomu(kata)).toBe(nil)
	end
)

local function membersOf(kippu: ShutsugekiIdo.Kippu): { ShutsugekiIdo.Member }
	return kippu.members :: { ShutsugekiIdo.Member }
end

test(
	"後から着いた人の切符を、最初の切符と照らす（遅着・重複・異なる切符）",
	function()
		local saisho = kumiKippu("A-1")
		-- 同じ試行の切符で着いた期待メンバー（遅着も、入り直しの重複も同じ結果）
		expect(ShutsugekiIdo.shogo(saisho, saisho, 11)).toBe("Au")
		expect(ShutsugekiIdo.shogo(saisho, ShutsugekiIdo.yomu(kumiKippu("A-1")), 22)).toBe("Au")
		expect(ShutsugekiIdo.shogo(saisho, kumiKippu("A-1"), 22)).toBe("Au")
		-- 切符なし、帰還の切符
		expect(ShutsugekiIdo.shogo(saisho, nil, 22)).toBe("KippuNashi")
		expect(ShutsugekiIdo.shogo(saisho, ShutsugekiIdo.kikanKippu(), 22)).toBe("Shurui")
		-- 試行が違う（同じ組の出し直し、試行の名前の無い切符）
		expect(ShutsugekiIdo.shogo(saisho, kumiKippu("A-2"), 22)).toBe("Shiko")
		expect(ShutsugekiIdo.shogo(saisho, kumiKippu(nil), 22)).toBe("Shiko")
		-- 試行の名前の無い切符どうし（前の版）は、ほかの中身で照らす
		expect(ShutsugekiIdo.shogo(kumiKippu(nil), kumiKippu(nil), 22)).toBe("Au")
		-- ステージが違う
		local stage = kumiKippu("A-1")
		stage.stage = "iga_2"
		expect(ShutsugekiIdo.shogo(saisho, stage, 22)).toBe("Stage")
		-- 期待メンバーが違う（人数、人、順、選択）
		local fueta = kumiKippu("A-1")
		table.insert(fueta.members :: { ShutsugekiIdo.Member }, { id = 33, chara = nil, hikei = {} })
		expect(ShutsugekiIdo.shogo(saisho, fueta, 33)).toBe("Member")
		local betsu = kumiKippu("A-1")
		membersOf(betsu)[2].id = 33
		expect(ShutsugekiIdo.shogo(saisho, betsu, 33)).toBe("Member")
		local jun = kumiKippu("A-1")
		local members = jun.members :: { ShutsugekiIdo.Member }
		members[1], members[2] = members[2], members[1]
		expect(ShutsugekiIdo.shogo(saisho, jun, 22)).toBe("Member")
		local chara = kumiKippu("A-1")
		membersOf(chara)[2].chara = "hayate"
		expect(ShutsugekiIdo.shogo(saisho, chara, 22)).toBe("Member")
		local hikei = kumiKippu("A-1")
		membersOf(hikei)[1].hikei = { "rakuseki", "hyoroko" }
		expect(ShutsugekiIdo.shogo(saisho, hikei, 22)).toBe("Member")
		-- リーダーが違う
		local leader = kumiKippu("A-1")
		leader.leader = 22
		expect(ShutsugekiIdo.shogo(saisho, leader, 22)).toBe("Leader")
		-- 切符は同じでも、その人が期待メンバーにいない（最初の人が自分の切符にいないときも）
		expect(ShutsugekiIdo.shogo(saisho, saisho, 33)).toBe("Hazure")
	end
)

test(
	"中止の後はこのサーバーの出撃を断り、待っている間は切符からの出撃だけを通す",
	function()
		expect(ShutsugekiIdo.shutsugekiTome("Chushi", false)).toBe("TochakuChushi")
		-- 中止は戻らない。切符からの出撃も通さない
		expect(ShutsugekiIdo.shutsugekiTome("Chushi", true)).toBe("TochakuChushi")
		expect(ShutsugekiIdo.shutsugekiTome("Machi", false)).toBe("TochakuMachi")
		expect(ShutsugekiIdo.shutsugekiTome("Machi", true)).toBe(nil)
		-- 出撃した後（もう一度挑むからの出撃）、あきらめた後（全員いて選び直しが通らなかった。出撃前の画面に任せる）、
		-- 切符からの出撃の無いサーバーは断らない
		expect(ShutsugekiIdo.shutsugekiTome("Hajimeta", false)).toBe(nil)
		expect(ShutsugekiIdo.shutsugekiTome("Akirameta", false)).toBe(nil)
		expect(ShutsugekiIdo.shutsugekiTome("Yameta", false)).toBe(nil)
		expect(ShutsugekiIdo.shutsugekiTome(nil, false)).toBe(nil)
		for _, riyu in { "TochakuChushi", "TochakuMachi" } do
			expect(table.find(RemoteSchema.rejectReasons, riyu :: any) ~= nil).toBe(true)
			expect(RejectMessage.of(riyu) ~= riyu).toBe(true)
		end
		-- クライアントは、中止を見たら切符からの出撃を待たない（覆いを外す）
		expect(ShutsugekiIdo.shutsugekiMachi(kumiKippu("A-1"), false, "Machi", 0)).toBe(true)
		expect(ShutsugekiIdo.shutsugekiMachi(kumiKippu("A-1"), false, "Chushi", 0)).toBe(false)
	end
)

test(
	"同じ人が 2 回入った切符と、メンバーでないリーダーの切符は読まない（重複到着の入口）",
	function()
		local a = { id = 11, chara = nil, hikei = {} }
		local b = { id = 22, chara = nil, hikei = {} }
		expect(ShutsugekiIdo.yomu(ShutsugekiIdo.shutsugekiKippu("Iga1", { a, b }, 11)) ~= nil).toBe(true)
		expect(ShutsugekiIdo.yomu(ShutsugekiIdo.shutsugekiKippu("Iga1", { a, a }, 11))).toBe(nil)
		expect(ShutsugekiIdo.yomu(ShutsugekiIdo.shutsugekiKippu("Iga1", { a, b }, 33))).toBe(nil)
		-- リーダーの無い切符は読む（着いたサーバーが、着いた人の中でリーダーを決める）
		local kippu = ShutsugekiIdo.yomu(ShutsugekiIdo.shutsugekiKippu("Iga1", { a, b }, nil))
		expect(kippu ~= nil and kippu.leader == nil).toBe(true)
	end
)

test("選び直しは期限までくり返す", function()
	expect(ShutsugekiIdo.erabinaosu(0)).toBe(true)
	expect(ShutsugekiIdo.erabinaosu(Config.Ido.ErabiKigen - 0.1)).toBe(true)
	expect(ShutsugekiIdo.erabinaosu(Config.Ido.ErabiKigen)).toBe(false)
end)

test("切符を持って着いた人にはタイトル画面を出さない", function()
	expect(ShutsugekiIdo.titleDasu(nil)).toBe(true)
	expect(ShutsugekiIdo.titleDasu(kippuOf())).toBe(false)
	expect(ShutsugekiIdo.titleDasu(ShutsugekiIdo.kikanKippu())).toBe(false)
end)

test("出撃の切符で着いた人は、出撃が始まるまで待つ", function()
	local kippu = kippuOf()
	expect(ShutsugekiIdo.shutsugekiMachi(kippu, false, nil, 0)).toBe(true)
	expect(ShutsugekiIdo.shutsugekiMachi(kippu, false, "Machi", 1)).toBe(true)
	-- サーバーが出撃しても、フェーズが届くまでは待つ
	expect(ShutsugekiIdo.shutsugekiMachi(kippu, false, "Hajimeta", 1)).toBe(true)
	-- 出撃を見たら終わり（リトライでロビーのフェーズへ戻っても、もう待たない）
	expect(ShutsugekiIdo.shutsugekiMachi(kippu, true, "Hajimeta", 1)).toBe(false)
	-- サーバーがあきらめたら、出撃前の画面に任せる
	expect(ShutsugekiIdo.shutsugekiMachi(kippu, false, "Akirameta", 1)).toBe(false)
	expect(ShutsugekiIdo.shutsugekiMachi(kippu, false, "Yameta", 1)).toBe(false)
	-- 知らせが届かなくても、期限で終わる
	expect(ShutsugekiIdo.shutsugekiMachi(kippu, false, nil, Config.Ido.ErabiKigen)).toBe(false)
	-- 帰還した人と、切符の無い人は待たない
	expect(ShutsugekiIdo.shutsugekiMachi(ShutsugekiIdo.kikanKippu(), false, nil, 0)).toBe(false)
	expect(ShutsugekiIdo.shutsugekiMachi(nil, false, nil, 0)).toBe(false)
end)

test(
	"送る前に、記録の書き込みが済むのを上限の秒まで待ち、書けなければ送らない",
	function()
		expect(ShutsugekiIdo.hozon(true, false, 0)).toBe("Matsu")
		expect(ShutsugekiIdo.hozon(true, false, Config.Ido.HozonMachi - 0.1)).toBe("Matsu")
		-- 失敗が出ていても、上限までは書き直しを待つ
		expect(ShutsugekiIdo.hozon(true, true, Config.Ido.HozonMachi - 0.1)).toBe("Matsu")
		-- 上限が来ても書けていなければ、送らない。失敗が出ていたかで分ける
		expect(ShutsugekiIdo.hozon(true, false, Config.Ido.HozonMachi)).toBe("Jikangire")
		expect(ShutsugekiIdo.hozon(true, true, Config.Ido.HozonMachi)).toBe("Shippai")
		-- 書き込みが済んでいれば待たずに送る。待った後に書けたときも送る
		expect(ShutsugekiIdo.hozon(false, false, 0)).toBe("Kaketa")
		expect(ShutsugekiIdo.hozon(false, false, Config.Ido.HozonMachi + 1)).toBe("Kaketa")
		-- 移動の時間切れより先に送る
		expect(Config.Ido.HozonMachi < Config.Ido.IdoKigen).toBe(true)
	end
)

test("移動の初期化の失敗は、決めた回数までやり直す", function()
	expect(ShutsugekiIdo.yarinaosu(0)).toBe(true)
	expect(ShutsugekiIdo.yarinaosu(Config.Ido.Yarinaoshi - 1)).toBe(true)
	expect(ShutsugekiIdo.yarinaosu(Config.Ido.Yarinaoshi)).toBe(false)
end)
