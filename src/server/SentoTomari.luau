--!strict
-- 見せ場の間、サーバーの戦場を止める共通の口（#680。本人 2026-12-27「橋が壊れる演出中、味方と敵って止まってる？ 止まってるといいな」）。
-- クライアントの MisebaMa が自分の操作と HUD を止める間に、サーバーの将・兵・部隊・拠点・段の秒を止める。時間の数え方は
-- ReplicatedStorage.Shared.SentoTome、値は Config.luau の SentoTome 節。戦闘の周期を持つサービスの多くが読むので、SentoHantei と
-- 同じく、どのサービスにも依らない部品にしている。
--
-- - 決まり: 将と兵が始める物は全部止まる。プレイヤーが先に始めた物（出した技・毒）だけ、最後まで通る
-- - 止める側は tomeru(秒) を呼ぶ（今は HashiService だけ）。止まる側は、周期の入口・ダメージの受け口・行動の受付で chuKa を読み、
--   true なら進めずに戻る。フェーズを見る条件には混ぜず、別の行で抜ける（戦闘でない時の片付けを起こさないため）
-- - 前に見た時刻との差で進める処理は、抜ける前にその時刻だけを進める（戻った時に、止めていた秒の分をまとめて進めない）
-- - 始まりに 1 度だけ行うこと（体を止める・型をやめる）は onHajime、終わりに行うこと（止めていた秒だけ時刻をずらす・守る）は
--   onOwari で登録する。onOwari の関数は、止めていた秒を受ける。戦闘のフェーズを抜けた時にも呼ばれる
-- - 必ず戻る: 予約した時計で終わり、戦闘のフェーズを抜けた時（StageService）と橋を戻した時（HashiService.modosu）にも終わる。
--   予約や合図が失敗しても、期限から Yobun 秒で chuKa が false になる。印は合図より先に消すので、合図の 1 つが失敗しても戻る

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local SentoTome = require(ReplicatedStorage.Shared.SentoTome)

local SentoTomari = {}

-- 最後に止めた間の記録（窓口用）。at は始めた時刻（サーバーの時計）、yotei は止める予定の秒、byo は止めていた秒（まだ終えて
-- いなければ nil）、owari は終わり方（Yotei 予約どおり・Tochu 途中で終えた）
export type Kiroku = { at: number, yotei: number, byo: number?, owari: ("Yotei" | "Tochu")? }

local jotai = SentoTome.new()
local hajimeList: { () -> () } = {}
local owariList: { (byo: number) -> () } = {}
local kaisu = 0
local shippai = 0
local saigo: Kiroku? = nil

-- 合図の関数を 1 つ呼ぶ。失敗しても、ほかの合図と戦闘を止めない
local function yobu(f: (...any) -> (), ...: any)
	local ok, err = xpcall(f, debug.traceback, ...)
	if not ok then
		shippai += 1
		warn(`[SentoTomari] 合図の処理に失敗した: {err}`)
	end
end

-- 戦場を止めているか。周期の入口などで読むだけの口（合図は出さない。周期の途中で様子を変えない）
function SentoTomari.chuKa(): boolean
	return SentoTome.chuKa(jotai, os.clock(), Config.SentoTome.Yobun)
end

-- 止め始めた時に呼ぶ関数を登録する
function SentoTomari.onHajime(f: () -> ())
	table.insert(hajimeList, f)
end

-- 終えた時に、止めていた秒を渡して呼ぶ関数を登録する
function SentoTomari.onOwari(f: (byo: number) -> ())
	table.insert(owariList, f)
end

-- 止めるのを終える。ban（予約の番号）を省くと今の間を終える。止めていなければ何もしないので、何度呼んでもよい
function SentoTomari.owaru(ban: number?)
	local byo = SentoTome.owaru(jotai, os.clock(), ban)
	if not byo then
		return
	end
	local kiroku = saigo
	if kiroku then
		kiroku.byo = byo
		kiroku.owari = if ban then "Yotei" else "Tochu"
	end
	for _, f in owariList do
		yobu(f, byo)
	end
end

-- 戦場を byo 秒（Config.SentoTome.Jogen まで）止める。もう止めているか、秒が 0 以下なら始めずに false
function SentoTomari.tomeru(byo: number): boolean
	local params = Config.SentoTome
	local ban = SentoTome.hajimeru(jotai, os.clock(), byo, params.Jogen, params.Yobun)
	if not ban then
		return false
	end
	local nagasa = math.min(byo, params.Jogen)
	-- 終わりの予約を先にする（始まりの合図が失敗しても戻る）
	task.delay(nagasa, SentoTomari.owaru, ban)
	kaisu += 1
	saigo = { at = workspace:GetServerTimeNow(), yotei = nagasa, byo = nil, owari = nil }
	for _, f in hajimeList do
		yobu(f)
	end
	return true
end

-- 今の様子（窓口の DumpSentoTome）。shippai はこのサーバーで失敗した合図の数、uke は登録した合図の数
function SentoTomari.yosu(): { [string]: any }
	local now = os.clock()
	local chu = SentoTomari.chuKa()
	return {
		chu = chu,
		nokori = if chu then math.max(math.round((jotai.made - now) * 100) / 100, 0) else 0,
		kaisu = kaisu,
		shippai = shippai,
		uke = { hajime = #hajimeList, owari = #owariList },
		saigo = saigo,
	}
end

return SentoTomari
