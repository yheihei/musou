--!strict
local Config = require("./Config")
local IdoHyoji = require("./IdoHyoji")
local KobetsuKikan = require("./KobetsuKikan")
local RejectMessage = require("./RejectMessage")
local RemoteSchema = require("./RemoteSchema")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

type Input = {
	sento: boolean,
	phase: string,
	jotai: unknown,
	yokyu: number,
	taisho: number,
	iru: boolean,
	soshinChu: boolean,
	owatta: number?,
	now: number,
}

-- 受け付ける要求（中止の状態のロビーで、本人が自分を頼んだ）
local function yoi(): Input
	return {
		sento = true,
		phase = "Lobby",
		jotai = "Chushi",
		yokyu = 11,
		taisho = 11,
		iru = true,
		soshinChu = false,
		owatta = nil,
		now = 100,
	}
end

test(
	"中止の状態のロビーで、本人が自分を頼んだら受け付ける（リーダーかどうかは入力に無い）",
	function()
		expect(KobetsuKikan.uketsuke(yoi())).toBe("Ukeru")
		expect(KobetsuKikan.kotowatta("Ukeru")).toBe(false)
	end
)

test(
	"中止の状態でなければ断る（待ち・出撃した後・あきらめた後・到着の待ちの無いサーバー）",
	function()
		for _, jotai in { "Machi", "Hajimeta", "Akirameta", "Yameta", "chushi", "" } do
			local input = yoi()
			input.jotai = jotai
			expect(KobetsuKikan.uketsuke(input)).toBe("Jotai")
		end
		local nashi = yoi()
		nashi.jotai = nil
		expect(KobetsuKikan.uketsuke(nashi)).toBe("Jotai")
		local kazu = yoi()
		kazu.jotai = 1
		expect(KobetsuKikan.uketsuke(kazu)).toBe("Jotai")
		expect(KobetsuKikan.kotowatta("Jotai")).toBe(true)
	end
)

test("ロビーのフェーズでなければ断る。戦闘のサーバーでなければ断る", function()
	for _, phase in { "Battle", "Result", "EventScene", "Ketchaku" } do
		local input = yoi()
		input.phase = phase
		expect(KobetsuKikan.uketsuke(input)).toBe("Phase")
	end
	local kokai = yoi()
	kokai.sento = false
	expect(KobetsuKikan.uketsuke(kokai)).toBe("Sento")
end)

test(
	"頼んだ人と移す人が違えば、ほかの条件がそろっていても断る（他人を移さない）",
	function()
		local input = yoi()
		input.taisho = 22
		expect(KobetsuKikan.uketsuke(input)).toBe("Hoka")
		-- 送っている最中の人を、ほかの人が頼んでも、まとめずに断る
		input.soshinChu = true
		expect(KobetsuKikan.uketsuke(input)).toBe("Hoka")
		expect(KobetsuKikan.kotowatta("Hoka")).toBe(true)
	end
)

test("移す人がサーバーにいなければ断る", function()
	local input = yoi()
	input.iru = false
	expect(KobetsuKikan.uketsuke(input)).toBe("Inai")
end)

test(
	"送っている最中の重なりは、今の試行にまとめる（新しい試行にしない。断らない）",
	function()
		local input = yoi()
		input.soshinChu = true
		expect(KobetsuKikan.uketsuke(input)).toBe("Matomeru")
		expect(KobetsuKikan.kotowatta("Matomeru")).toBe(false)
		-- 終わった直後の抑止より先に見る
		input.owatta = input.now
		expect(KobetsuKikan.uketsuke(input)).toBe("Matomeru")
	end
)

test("送っている最中でも、中止の状態でなくなっていたら断る（まとめない）", function()
	local input = yoi()
	input.soshinChu = true
	input.jotai = "Hajimeta"
	expect(KobetsuKikan.uketsuke(input)).toBe("Jotai")
end)

test(
	"本人の前の試行が終わった直後は受け付けず、ModoruMachi 秒たてば受け付ける",
	function()
		local input = yoi()
		input.owatta = input.now - Config.Ido.ModoruMachi + 0.1
		expect(KobetsuKikan.uketsuke(input)).toBe("Machi")
		input.owatta = input.now - Config.Ido.ModoruMachi
		expect(KobetsuKikan.uketsuke(input)).toBe("Ukeru")
		expect(KobetsuKikan.kotowatta("Machi")).toBe(true)
	end
)

test(
	"記録の様子は、読み込みを先に見る（読み込めていない記録を保存済みとみなさない）",
	function()
		expect(KobetsuKikan.kiroku("Yometa", false, false)).toBe("Sumi")
		expect(KobetsuKikan.kiroku("Yometa", true, false)).toBe("Kakikomi")
		expect(KobetsuKikan.kiroku("Yometa", true, true)).toBe("Mihozon")
		expect(KobetsuKikan.kiroku("Yometa", false, true)).toBe("Mihozon")
		-- 書いていない変更が無くても、読み込みが済んでいなければ済んだことにしない
		expect(KobetsuKikan.kiroku("Chu", false, false)).toBe("YomikomiChu")
		expect(KobetsuKikan.kiroku("Shippai", false, false)).toBe("YomikomiShippai")
		expect(KobetsuKikan.kiroku("Chu", true, true)).toBe("YomikomiChu")
		expect(KobetsuKikan.kiroku("Shippai", true, true)).toBe("YomikomiShippai")
	end
)

test("済んでいればすぐ送る。読み込めなかった記録があれば待たずにやめる", function()
	expect(KobetsuKikan.matsu("Sumi", 0)).toBe("Okuru")
	expect(KobetsuKikan.matsu("Sumi", Config.Ido.HozonMachi + 10)).toBe("Okuru")
	expect(KobetsuKikan.matsu("YomikomiShippai", 0)).toBe("YomikomiShippai")
	expect(KobetsuKikan.matsu("YomikomiShippai", Config.Ido.HozonMachi)).toBe("YomikomiShippai")
end)

test(
	"読み込みの途中・書いている最中・未保存は HozonMachi 秒まで待ち、過ぎたら移さない",
	function()
		local mae = Config.Ido.HozonMachi - 0.1
		local ato = Config.Ido.HozonMachi
		for _, kiroku in { "Kakikomi", "Mihozon", "YomikomiChu" } :: { KobetsuKikan.Kiroku } do
			expect(KobetsuKikan.matsu(kiroku, 0)).toBe("Matsu")
			expect(KobetsuKikan.matsu(kiroku, mae)).toBe("Matsu")
		end
		expect(KobetsuKikan.matsu("Kakikomi", ato)).toBe("HozonJikangire")
		expect(KobetsuKikan.matsu("Mihozon", ato)).toBe("HozonShippai")
		expect(KobetsuKikan.matsu("YomikomiChu", ato)).toBe("YomikomiJikangire")
	end
)

test(
	"移さない理由は、サーバーの知らせに載せて読み戻せて、画面に出す文がある",
	function()
		for _, kiroku in { "Kakikomi", "Mihozon", "YomikomiChu", "YomikomiShippai" } :: { KobetsuKikan.Kiroku } do
			local riyu = KobetsuKikan.matsu(kiroku, Config.Ido.HozonMachi) :: IdoHyoji.Riyu
			local tsuchi = IdoHyoji.yomu(IdoHyoji.kaku({
				ban = 3,
				shurui = "Kikan",
				dan = "Shippai",
				riyu = riyu,
				basho = "ImaLobby",
				kaisu = 0,
				hozon = Config.Ido.HozonMachi,
			})) :: IdoHyoji.Tsuchi
			expect(tsuchi.riyu).toBe(riyu)
			local bun = IdoHyoji.shippaiBun({ shurui = "Kikan", riyu = riyu, basho = "ImaLobby", ban = 3 }) :: string
			-- 公開ロビーへ帰還したとは書かない
			expect(string.find(bun, "今のサーバーのロビーにいます", 1, true) ~= nil).toBe(true)
			-- 読み込みで止まったときは、帯の文と同じ言い回し（読み込めるまで戻れない）。保存は今までの文
			local yomikomi = kiroku == "YomikomiChu" or kiroku == "YomikomiShippai"
			expect(
				string.find(bun, "記録を読み込めるまで、公開ロビーへは戻れません", 1, true)
					~= nil
			).toBe(yomikomi)
			expect(string.find(bun, "移動をやめました", 1, true) ~= nil).toBe(not yomikomi)
		end
	end
)

test(
	"常設の表示は、戦闘のサーバーのロビーのフェーズの中止の状態のときだけ出す",
	function()
		expect(KobetsuKikan.dasu(true, "Lobby", "Chushi")).toBe(true)
		expect(KobetsuKikan.dasu(false, "Lobby", "Chushi")).toBe(false)
		expect(KobetsuKikan.dasu(true, "Result", "Chushi")).toBe(false)
		expect(KobetsuKikan.dasu(true, "Lobby", "Akirameta")).toBe(false)
		expect(KobetsuKikan.dasu(true, "Lobby", nil)).toBe(false)
	end
)

test("断ったときの理由と Remote は、RemoteSchema にあり、文がある", function()
	expect(table.find(RemoteSchema.rejectReasons, KobetsuKikan.REJECT :: any) ~= nil).toBe(true)
	expect(RejectMessage.of(KobetsuKikan.REJECT) ~= KobetsuKikan.REJECT).toBe(true)
	expect(table.find(RemoteSchema.clientToServer, KobetsuKikan.REMOTE) ~= nil).toBe(true)
	expect(RemoteSchema.validate.KobetsuKikan()).toBe(true)
end)
