--!strict
-- 増援（#181 の PM判断 2026-10-23 00:38「補充へ帰らず、増援が将へ駆けつける」）を戦場につなぐ。敵味方共通・全ステージ（軍団の帳簿を
-- 使うステージ。今は全ステージ）。GundanService が帳簿を進める間隔（Config.luau の Butai 節の MoveInterval）ごとに、健在・増援・
-- 突撃の上忍の軍団について step を呼ぶ（帳簿の状態は GundanService が持つ）。
-- 判断は ReplicatedStorage.Shared.Zoen（便・出す位置・追いかけ・合流）と Hoshin.zoenMichi（将から本陣へ戻る道筋と孤立）、
-- 帳簿は ReplicatedStorage.Shared.Gundan の zoen・gouryu、値は Config.luau の Zoen 節にある。
--
-- - 便: Zoen.plan で、率いる兵と合流中の増援の兵の和が定員（再編の上限）より少なく予備兵があれば、Interval（率いる兵も合流中の増援も
--   0 になったときは FirstDelay）ごとに Heisu まで出す。出すときに将（率いる部隊があれば部隊）から本陣へ戻る道筋
--   （HoshinService.zoenMichiOf）を求め、無ければ孤立として手配を外す（次の間隔で確かめ直し、再接続したら再開する。補充のための
--   安全な拠点探しや非交戦の待ちはしない）。出す位置（Zoen.shutsugenOf）が無ければ、予備兵を減らさずに次の間隔で出し直す
-- - 出す: 帳簿の Gundan.zoen で予備兵から増援の部隊へ移し、ButaiService.add で出す位置に増援の部隊（zoen に上忍、speed に
--   Zoen 節の Speed）を足して、出す位置から将まで道筋を逆にたどる目的地と経由点を渡す。理由は Gouryu（合流）、目指すのは将の名前
--   （ミニマップの詳細は「合流 → 上忍1」）。戦場に足せなければ予備兵へ戻す（返却。損耗にしない）。将の足元に瞬間移動させない
-- - 走る: 間隔ごとに将（率いる部隊があれば部隊）の位置を見て、AshiatoKyori 以上動いていれば、通った跡を経由点に足して追いかけさせる
--   （Zoen.oikake。将の歩いた道は通れる道なので、壁・岩・相手の拠点を越えない。後から落ちた岩は下の「落石の岩」）。データが将の
--   位置の GouryuKyori の内に入り、
--   出ている下忍の個体（見えている兵。GeninKotaiService.kotaiPointsOf）がどれも将の位置の KotaiGouryuKyori の内に来たら合流する
--   （Zoen.gouryuOf。#181 の PM判断 2026-10-23 朝「増援が本当に駆けつける」。データだけ先に着いて見えている兵が残らないように。
--   データが入ってから KotaiMachi 秒たったら、遠い兵が残っていても合流する）。走る間の個体の歩く速さは、GeninKotaiService が増援の
--   部隊の速さにそろえ、合流したら戻す。窓口の SetZoenKotai off で、前の決まり（データの位置だけで合流し、個体の速さはそろえない）と
--   比べられる。走る間の個体は、両軍ともプレイヤーも個体戦の相手も狙わない（#181 の PM判断 2026-10-23 11:45。EnemyService。
--   GeninKotaiService が Zoen.neraiOsaeOf で渡す）。待つ上限で合流した（Machikiri）ときは、将から KotaiGouryuKyori より遠く
--   残った兵の名前・距離・狙い・届かなかった理由の手がかり（Zoen.todokanaiRiyuOf）を記録と出力に添える（上限は詰まりの対策として残す）。
--   見えている兵 0 で合流したときは、見えない理由の手がかり（Zoen.mienaiRiyuOf。Kengai 実体化圏の外・Mokuhyo0 個体の目標 0・
--   Dasenai 目標はあるが出せていない）と、データの位置から一番近いプレイヤーまでの距離・個体の目標（GeninKotaiService.wakuOf。
--   最後の出し入れの判断の値）・走る間に見えていた兵の最多を記録と出力に添える（#181 の残件。動きは変えない）。どの合流にも、
--   合流した増援の部隊 ID・便を出してから合流までの秒・見えている兵が初めて出るまでの秒・その間に将（率いる部隊があれば部隊）が
--   動いたまっすぐの距離・便を出したときに将が率いる部隊を持っていなかったかを記録と出力に添える（#181 の PM判断 2026-10-23 15:45 の
--   確認条件「出現→実合流時間」。止まっている将・部隊を率いて進む将・部隊を失って歩く将を分けて見る。動きは変えない）
-- - 合流: Gundan.gouryu で将の率いる部隊へ移し（合流する前に倒れた分は、間隔の初めの douki で損耗にしてある）、戦場の率いる部隊の
--   兵数を同じだけ増やし（ButaiService.changeHeisu）、出ている個体を合流した部隊の個体にして（GeninKotaiService.transfer。個体を
--   消さずに歩かせる）、増援の部隊を外す。率いる部隊が無ければ（増援・突撃の上忍）、その兵で将の位置に率いる部隊を作り、将に
--   率いさせ（JoninService.setButai）、配置の部隊の方針を継がせる（HoshinService.inheritHoshin）
-- - 上忍が撃破されたら（GundanService が onGekiha を呼ぶ）、合流する前の増援の部隊は、増援の印を外して上忍なしの部隊として残し
--   （現役の兵を予備兵へ戻さない）、配置の部隊の方針で動かす
-- - 落石の岩（#99 の PM判断 2026-10-23 17:45「増援の部隊データを同じ通行判定へつなぐ」）。増援の軍を止める岩（RakusekiService.iwaListOf。
--   #114 の PM判断 2026-10-24 から、どちらの軍が落とした岩も）を、方針で動く部隊と同じ通行判定で見る（決まりは Zoen.luau の冒頭）
--   - 出す: 将から本陣へ戻る道筋は、将の今いる道の岩を越えずに測る（HoshinService.zoenMichiOf）。念のため、出す位置から将への道筋が
--     岩を横切るか並びの中へ入るなら出さず、予備兵を減らさずに次の間隔で出し直す（出せない理由 Iwa）。本陣へ戻る道筋が無いのが、
--     兵站線ではつながっていて岩（自軍が落とした岩も）で道が塞がれているだけなら、孤立（Koritsu）と分けて IwaMichi にする
--     （HoshinService.zoenIwaDakeOf。#114 の PM判断 2026-10-24 15:45。どちらも増援を岩の向こうに出さず、次の間隔で確かめ直す）
--   - 走る: 間隔ごとに、残りの道筋（将の跡を足した後）が岩を横切るか並びの中へ入るなら、増援と将の両方から岩を越えずに測った迂回路
--     （HoshinService.zoenUkairoOf）へ引き直す。迂回路も無く、岩が無ければ道がある（岩のためだけ。HoshinService.zoenUkairoIwaDakeOf）
--     なら、今いる側の今の位置（ButaiService が岩の手前で止めた所）で止めて待ち、間隔ごとに迂回路を求め直して、岩が消えるか将が
--     向かえる所へ動いたら走り出す（止めたままにしない。将は増援を待たない）。岩がある間は兵を返さず、合流するまで合流中の増援の
--     まま数える（二重の返却・二重の合流をしない）
--   - 合流: データが合流の距離の内でも、データの位置から将の位置へのまっすぐの線が岩を横切るなら合流しない（待つ上限の合流も。
--     Zoen.gouryuOf の iwagoshi。岩越しに合流させない）
-- - 道の障壁の壁（#181 の PM判断 2026-10-28 17:45「道の障壁で隔てられたままの合流は成立させない」）。障壁を置いている間は、
--   データの位置から将の位置へのまっすぐの線を壁（落石地点の狭めの岩を含む）が隔てても合流しない（待つ上限の合流も。
--   Zoen.gouryuOf の kabegoshi）。岩と壁は saegiriOf で、部隊どうしの交戦の始まり（ButaiService の saegiruOf）と同じく
--   Rakuseki.saegiriOf と MichiShohekiService.mitooshi で見る（角をかすめるだけの線は隔てない）。隔てられた間も今までの追いかけで
--   走り（部隊のデータの道筋は範囲の中だけを通る）、将の側に来るか障壁を外した次の間隔で合流する。DumpZoenKotai の増援ごとの
--   saegiri（Iwa・Kabe）で読む
-- - 将へ向かえない増援（#114 の PM判断 2026-10-27 11:46 の3。決まりは Zoen.luau の冒頭と Zoen.michiHandanOf）。拠点の所属
--   （KyotenService.list の拠点ごとの軍）が前の間隔から変わったら、走る増援も将への道筋を求め直す。将への道筋が無く、岩のためでも
--   ないなら、本陣へもたどれる一番近い自分の軍の拠点（HoshinService.zoenKikanOf）へ道に沿って帰らせ（部隊の理由は Kikan、目指すのは
--   その拠点。ミニマップの詳細は「帰還 → 中央」）、その拠点の中に着いたら、部隊を返却で外して（ButaiService.remove の Henkyaku。
--   GundanService が外す前の兵数で合わせてから Gundan.removeButai で予備兵へ戻す）手配を取り消す。帰る間も将への道筋ができたら
--   将へ走らせ直す（理由を Gouryu に戻す）。将へも帰る拠点へも向かえなければ今の位置で止め（理由は KeiroNashi）、間隔ごとに
--   求め直す
-- - 窓口の記録に、軍団ごとの便と合流の数（bin・binHei・gouryu・gouryuHei・shippai）と、岩のために迂回路へ引き直した回数 ukai・岩の
--   手前で待ち始めた回数 iwaMachi・帰り始めた回数 kikan・返した便の数 henkyaku と兵の合計 henkyakuHei・待つか帰る間から将へ走り
--   直した回数 fukki・その場で待ち始めた回数 keiroNashi と次の便までの秒・最後の判断の理由と、最近の出来事（出した・合流した・
--   出せなかった・孤立で止めた・迂回路へ引き直した Ukai・岩の手前で待ち始めた IwaMachi・帰り始めた Kikan・予備兵へ返した Henkyaku・
--   将へ走り直した Fukki・その場で待ち始めた KeiroNashi）を残す（GundanService の DumpGundan の gundan の zoenJokyo と zoenKiroku）。
--   DumpZoenKotai の増援ごとに、道の様子 michi（Hashiru・Matsu・Kikan・KeiroNashi）と帰る拠点 kikan を出す
-- - 待ちの記録（#114 の PM判断 2026-10-27 13:51 の3「将にも帰還先にも道がない増援の一時待機は…暫定維持」「通常戦闘で発生する
--   条件・兵数・継続時間を記録し、兵力枯渇や試合停滞が実測されたら見直す」。記録だけで、動きは変えない。数え方は
--   ReplicatedStorage.Shared.ZoenMachi）。増援がその場で待つ（KeiroNashi）・岩の手前で待つ（Matsu）ごとに、待ち始めた時刻・兵数と
--   条件（増援と将の位置・まっすぐの距離・いる拠点・増援の軍を止める岩の地点と残す岩か・相手の軍が持つ拠点・前の道の様子・
--   拠点の所属が変わった間隔か）を覚え、待ちが解けたら待った秒と解け方（Gouryu・Ukai・Fukki・Kikan・Henkyaku・待ちの種類の
--   替わり・Gekiha・Haiso・決着の Ketchaku）とそのときの兵数を残す。窓口の DumpGundan の zoenMachi（1行の文 bun・種類ごとの
--   まとめ matome・今待っている増援 ima・記録 kiroku）と、DumpZoenKotai の増援ごとのその場で待っている秒 keiroNashi で読み、
--   決着のときに1行の文を出力に出す（GundanService）。記録はサーバーの中だけで、ロビーへの戻りと次の出撃で空にする

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Butai = require(ReplicatedStorage.Shared.Butai)
local Config = require(ReplicatedStorage.Shared.Config)
local Gun = require(ReplicatedStorage.Shared.Gun)
local Gundan = require(ReplicatedStorage.Shared.Gundan)
local Jonin = require(ReplicatedStorage.Shared.Jonin)
local Rakuseki = require(ReplicatedStorage.Shared.Rakuseki)
local Zoen = require(ReplicatedStorage.Shared.Zoen)
local ZoenMachi = require(ReplicatedStorage.Shared.ZoenMachi)
local ButaiService = require(script.Parent.ButaiService)
local GeninKotaiService = require(script.Parent.GeninKotaiService)
local HoshinService = require(script.Parent.HoshinService)
local JoninService = require(script.Parent.JoninService)
local KyotenService = require(script.Parent.KyotenService)
local MichiShohekiService = require(script.Parent.MichiShohekiService)
local RakusekiService = require(script.Parent.RakusekiService)

-- 軍団ごとの便と合流の数。bin は出した便の数、binHei は出した兵の合計、gouryu は合流した便の数、gouryuHei は合流した兵の合計、
-- shippai は出す位置が無いか・道筋が落石の岩を横切るか・将から本陣へ戻る道を岩が塞いでいるか（孤立は数えない）・戦場に足せずに
-- 出せなかった回数（同じ理由が続く間は1回）、ukai は走る増援を岩のために迂回路へ引き直した回数、iwaMachi は迂回路が無くて岩の
-- 手前で待ち始めた回数（#99）。kikan は将へ向かえないので自分の軍の拠点へ帰り始めた回数、henkyaku は帰る拠点に着いて手配を取り消した
-- 便の数、henkyakuHei はそのとき予備兵へ返した兵の合計、fukki は岩の手前で待つ・帰る・その場で待つ間から将へ走り直した回数、
-- keiroNashi は将へも帰る拠点へも向かえずにその場で待ち始めた回数（#114 の PM判断 2026-10-27 11:46 の3）
export type Kazu = {
	bin: number,
	binHei: number,
	gouryu: number,
	gouryuHei: number,
	shippai: number,
	ukai: number,
	iwaMachi: number,
	kikan: number,
	henkyaku: number,
	henkyakuHei: number,
	fukki: number,
	keiroNashi: number,
}

-- 最近の出来事。kind は Bin（出した）・Gouryu（合流した）・Ichinashi（出す位置が無い）・Iwa（出す位置から将への道筋が落石の岩を
-- 横切るので出さない）・Shippai（戦場に足せない）・Koritsu（孤立で手配を外した）・IwaMichi（兵站線はつながっているが、将から
-- 本陣へ戻る道を落石の岩が塞いでいるので手配を外した。#114）・Hanare（上忍が撃破されて、上忍なしの部隊として
-- 残した）・Ukai（走る増援を岩のために迂回路へ引き直した。kyori は迂回路の道のり、machi は岩の手前で待っていた秒）・IwaMachi
-- （迂回路が無いので岩の手前で待ち始めた）・Kikan（将へ向かえないので kyoten へ帰り始めた。mae は前の道の様子、shozoku は拠点の
-- 所属が変わった間隔か、kyori は帰る道のり）・Henkyaku（帰る拠点 kyoten に着いて手配を取り消し、heisu を予備兵へ返した）・Fukki
-- （待つか帰る間に将への道ができたので、将へ走り直した。mae は前の道の様子、machi はその様子だった秒、kyori は将への道のり）・
-- KeiroNashi（将へも帰る拠点へも向かえないので、その場で待ち始めた。mae・shozoku は Kikan と同じ）（#114 の PM判断 2026-10-27 11:46 の3）
export type Dekigoto = {
	jikoku: number,
	gundan: string,
	kind: string,
	butai: string?,
	heisu: number?,
	-- 出した位置から将までのまっすぐの距離（出したとき）
	kyori: number?,
	-- 合流したときの、データが合流の距離に入ってから待った秒数と、見えている兵の数と、将から一番遠い兵までの距離（兵が出ていなければ
	-- nil）、合流の理由（Gouryu・Machikiri）。Gouryu は見えている兵が将の近くに来た自然な合流、Machikiri は待つ上限での打ち切り
	machi: number?,
	kotai: number?,
	kotaiKyori: number?,
	riyu: string?,
	-- 待つ上限で合流した（Machikiri）ときの、将から KotaiGouryuKyori より遠く残った見えている兵（遠い順）。兵の名前 name・将からの
	-- 距離 kyori・狙っていたもの nerai（無ければ nil）・被弾の反応 hanno・届かなかった理由の手がかり riyu（Zoen.todokanaiRiyuOf）
	tooi: { Tooi }?,
	-- 合流したときの、走る間（便を出してから合流まで、帳簿を進める間隔ごとに数えた）に見えていた兵の数の最多
	saidai: number?,
	-- 見えている兵 0 で合流したときの、見えない理由の手がかり（Zoen.mienaiRiyuOf）と、増援の部隊のデータの位置から一番近いプレイヤー
	-- までの距離（いなければ nil）と、個体の目標（どちらも最後の出し入れの判断の値。GeninKotaiService.wakuOf）
	mienai: string?,
	purei: number?,
	mokuhyo: number?,
	-- 合流したときの、合流した増援の部隊 ID（butai は合流先の将の部隊）と、便を出してから合流までの秒 hashiru・便を出してから見えている
	-- 兵が初めて出るまでの秒 mieru（帳簿を進める間隔ごとに数える。出なければ nil）・便を出したときの将（率いる部隊があれば部隊）の位置
	-- から合流したときの将の位置までのまっすぐの距離 susumi・便を出したときに将が率いる部隊を持っていなかったら butaiNashi（true。
	-- 部隊を失って単騎で歩く将を、部隊を率いて進む将・止まっている将と分ける）（#181 の PM判断 2026-10-23 15:45 の確認条件
	-- 「出現→実合流時間」。動きは変えない）
	zoen: string?,
	hashiru: number?,
	mieru: number?,
	susumi: number?,
	butaiNashi: boolean?,
	-- 帰る・返した拠点、前の道の様子、拠点の所属が変わった間隔か（Kikan・Henkyaku・Fukki・KeiroNashi）
	kyoten: string?,
	mae: string?,
	shozoku: boolean?,
}

-- 待つ上限で合流したときに遠く残った見えている兵1体（Dekigoto の tooi）
export type Tooi = { name: string, kyori: number, nerai: string?, hanno: string?, riyu: string }

local ZoenService = {}

-- 窓口に残す最近の出来事の件数（新しいものを残す）
local KIROKU_MAX = 40

-- 軍団 ID から引く、次の便の時刻（os.clock。手配していなければ nil）と、最後の便の判断の理由
local nextAtOf: { [string]: number } = {}
local riyuOf: { [string]: string } = {}
-- 軍団 ID から引く、便と合流の数
local kazuOf: { [string]: Kazu } = {}
-- 軍団 ID から引く、続いている出せない理由（Koritsu・IwaMichi・Ichinashi・Iwa・Shippai）。理由が替わったときだけ記録と出力に出す（間隔ごとに重ねない）。
-- 便を出せたら外す
local fuseiOf: { [string]: string } = {}
-- 増援の部隊 ID から引く、最後に跡として残した将の位置
local ashiatoOf: { [string]: Butai.Point } = {}
-- 増援の部隊 ID から引く、データが将の位置の合流の距離に入った時刻（os.clock。離れたら外す）
local tochakuAtOf: { [string]: number } = {}
-- 増援の部隊 ID から引く、走る間に見えていた兵の数の最多（帳簿を進める間隔ごとに数える。#181 の残件）
local saidaiOf: { [string]: number } = {}
-- 増援の部隊 ID から引く、便を出した時刻（os.clock）と、そのときの将（率いる部隊があれば部隊）の位置と、将が率いる部隊を持って
-- いなかったか（#181 の PM判断 2026-10-23 15:45 の確認条件の記録。動きは変えない）
local binOf: { [string]: { at: number, sho: Butai.Point, butaiNashi: boolean } } = {}
-- 増援の部隊 ID から引く、見えている兵が初めて出た時刻（os.clock。帳簿を進める間隔ごとに数える）
local mieAtOf: { [string]: number } = {}
-- 増援の部隊 ID から引く、迂回路が無いので落石の岩の手前で待ち始めた時刻（os.clock。#99。走り出したら外す）
local iwaMachiOf: { [string]: number } = {}
-- 増援の部隊 ID から引く、将へ向かえないので帰っている拠点と帰り始めた時刻と、将へも帰る拠点へも向かえずにその場で待ち始めた
-- 時刻（os.clock。#114 の PM判断 2026-10-27 11:46 の3。将へ走り直すか返したら外す）
local kikanOf: { [string]: { kyoten: string, at: number } } = {}
local nashiOf: { [string]: number } = {}
-- 増援の部隊 ID から引く、前の間隔に見た拠点の所属（shozokuKey。変わったら将への道筋を求め直す）
local shozokuOf: { [string]: string } = {}
-- 増援がその場で待つ・岩の手前で待つ間の記録（#114 の PM判断 2026-10-27 13:51 の3。記録だけで、動きは変えない）
local machiState = ZoenMachi.new(KIROKU_MAX)
-- 見えている兵が近づくまで合流を待つか（#181 の PM判断 2026-10-23 朝。窓口の SetZoenKotai で比べるときに切る）
local kotaiMachiEnabled = true
-- 軍団 ID から引く、増援の部隊に振った番号
local numberOf: { [string]: number } = {}
local kiroku: { Dekigoto } = {}
-- 出撃した時刻（os.clock。窓口の時刻を出撃からの秒数で出す）
local startedAt = 0
local logger: ((message: string) -> ())? = nil

local function log(message: string)
	local current = logger
	if current then
		current(message)
	end
end

local function round(value: number): number
	return math.round(value * 10) / 10
end

local function kazuFor(gundanId: string): Kazu
	local kazu = kazuOf[gundanId]
	if not kazu then
		kazu = {
			bin = 0,
			binHei = 0,
			gouryu = 0,
			gouryuHei = 0,
			shippai = 0,
			ukai = 0,
			iwaMachi = 0,
			kikan = 0,
			henkyaku = 0,
			henkyakuHei = 0,
			fukki = 0,
			keiroNashi = 0,
		}
		kazuOf[gundanId] = kazu
	end
	return kazu
end

local function addKiroku(item: Dekigoto)
	table.insert(kiroku, item)
	while #kiroku > KIROKU_MAX do
		table.remove(kiroku, 1)
	end
end

-- 出来事を出力に出す関数を渡す（GundanService の LogGundan）
function ZoenService.setLogger(fn: ((message: string) -> ())?)
	logger = fn
end

-- 出撃ごとに記録を空にする。now は出撃した時刻（os.clock）
function ZoenService.clear(now: number?)
	table.clear(nextAtOf)
	table.clear(riyuOf)
	table.clear(kazuOf)
	table.clear(fuseiOf)
	table.clear(ashiatoOf)
	table.clear(tochakuAtOf)
	table.clear(saidaiOf)
	table.clear(binOf)
	table.clear(mieAtOf)
	table.clear(iwaMachiOf)
	table.clear(kikanOf)
	table.clear(nashiOf)
	table.clear(shozokuOf)
	table.clear(numberOf)
	table.clear(kiroku)
	machiState = ZoenMachi.new(KIROKU_MAX)
	startedAt = now or os.clock()
end

-- 部隊が外れたら、跡の記録を捨てる（GundanService が部隊を外す前に呼ぶ）。mode は外し方、heisu は外す前の兵数。待っている増援なら、
-- 返却（帰る拠点に着いた）は Henkyaku、敗走（倒れた・陥落）は Haiso で待ちを閉じる（合流は gouryu が先に閉じる）
function ZoenService.forget(butaiId: string, mode: ButaiService.RemoveMode?, heisu: number?)
	ZoenMachi.owari(machiState, butaiId, if mode == "Henkyaku" then "Henkyaku" else "Haiso", os.clock(), heisu)
	ashiatoOf[butaiId] = nil
	tochakuAtOf[butaiId] = nil
	saidaiOf[butaiId] = nil
	binOf[butaiId] = nil
	mieAtOf[butaiId] = nil
	iwaMachiOf[butaiId] = nil
	kikanOf[butaiId] = nil
	nashiOf[butaiId] = nil
	shozokuOf[butaiId] = nil
end

-- 見えている兵が近づくまで合流を待つかを切り替える（#181 の比べる設定。窓口の SetZoenKotai。個体の速さは GeninKotaiService.setZoenSpeed）
function ZoenService.setKotaiMachi(enabled: boolean)
	kotaiMachiEnabled = enabled
end

function ZoenService.kotaiMachiEnabled(): boolean
	return kotaiMachiEnabled
end

-- 新しい増援の部隊 ID（{軍団 ID}Zoen{番号}。帳簿にも戦場にも無い番号）
local function newZoenId(current: Gundan.State, gundan: Gundan.Gundan): string
	local number = numberOf[gundan.id] or 0
	local id
	repeat
		number += 1
		id = `{gundan.id}Zoen{number}`
	until not current.butaiOf[id] and not ButaiService.get(id)
	numberOf[gundan.id] = number
	return id
end

-- 部隊 butaiId の見えている兵のうち、将の位置 target から KotaiGouryuKyori より遠い兵（遠い順。狙いと届かなかった理由の手がかりつき）
local function tooiOf(butaiId: string, target: Butai.Point): { Tooi }
	local list: { Tooi } = {}
	for _, item in GeninKotaiService.kotaiYosuOf(butaiId, target) do
		if item.kyori > Config.Zoen.KotaiGouryuKyori then
			table.insert(list, {
				name = item.name,
				kyori = round(item.kyori),
				nerai = item.nerai,
				hanno = item.hanno,
				riyu = item.riyu,
			})
		end
	end
	return list
end

-- 遠く残った見えている兵の出力の文（「Genin12（距離 31.2・標的 yhei_hei・Nerai）、…」）
local function tooiText(tooi: { Tooi }): string
	local parts = {}
	for _, item in tooi do
		local hanno = if item.hanno then ` {item.hanno}` else ""
		table.insert(
			parts,
			`{item.name}（距離 {item.kyori}・標的 {item.nerai or "無し"}・{item.riyu}{hanno}）`
		)
	end
	return table.concat(parts, "、")
end

-- 増援の部隊を将の部隊に合流させる（決まりは冒頭のコメント）
-- kansoku は合流したときの様子（待った秒数・見えている兵の数・一番遠い兵までの距離・理由と、待つ上限で合流したときの遠く残った兵と、
-- 走る間に見えていた兵の最多と、見えている兵 0 のときの手がかり・一番近いプレイヤーまでの距離・個体の目標と、便を出してから合流までの
-- 秒・見えている兵が出るまでの秒・その間に将が動いた距離。記録に残す）
local function gouryu(
	current: Gundan.State,
	gundan: Gundan.Gundan,
	jonin: Jonin.Jonin,
	butai: Butai.Butai,
	now: number,
	kansoku: {
		machi: number?,
		kotai: number,
		kotaiKyori: number?,
		riyu: string,
		tooi: { Tooi }?,
		saidai: number,
		mienai: Zoen.MienaiRiyu?,
		purei: number?,
		mokuhyo: number?,
		hashiru: number?,
		mieru: number?,
		susumi: number?,
		butaiNashi: boolean?,
	}
)
	local move = Gundan.gouryu(current, butai.id)
	if not move then
		return
	end
	if move.created then
		local created = ButaiService.add({
			id = move.butai,
			gun = gundan.gun,
			heisu = move.amount,
			position = { x = jonin.position.x, z = jonin.position.z },
			jonin = jonin.id,
			kyoten = JoninService.kyotenOf(jonin.id) or KyotenService.kyotenAt(jonin.position),
		})
		if created then
			GeninKotaiService.transfer(butai.id, created.id)
			JoninService.setButai(jonin.id, created.id)
			HoshinService.inheritHoshin(created.id, gundan.id)
		else
			-- 戦場に作れなければ、合流した兵を予備兵へ戻す（損耗にしない）
			Gundan.removeButai(current, move.butai, "Henkyaku")
			log(
				`増援 {butai.id} の合流で部隊 {move.butai} を作れず、{move.amount} を予備兵へ戻した`
			)
		end
	else
		ButaiService.changeHeisu(move.butai, move.amount)
		GeninKotaiService.transfer(butai.id, move.butai)
	end
	ashiatoOf[butai.id] = nil
	tochakuAtOf[butai.id] = nil
	saidaiOf[butai.id] = nil
	binOf[butai.id] = nil
	mieAtOf[butai.id] = nil
	iwaMachiOf[butai.id] = nil
	kikanOf[butai.id] = nil
	nashiOf[butai.id] = nil
	shozokuOf[butai.id] = nil
	-- 待ったまま将が来て合流したら、待ちを閉じる（外すときの返却に数えない）
	ZoenMachi.owari(machiState, butai.id, "Gouryu", now, move.amount)
	-- 増援の部隊は帳簿からもう外れている（部隊を外す前の関数は、帳簿に無い部隊を何もせずに通す）
	ButaiService.remove(butai.id, "Henkyaku")
	local kazu = kazuFor(gundan.id)
	kazu.gouryu += 1
	kazu.gouryuHei += move.amount
	addKiroku({
		jikoku = round(now - startedAt),
		gundan = gundan.id,
		kind = "Gouryu",
		butai = move.butai,
		heisu = move.amount,
		machi = if kansoku.machi then round(kansoku.machi) else nil,
		kotai = kansoku.kotai,
		kotaiKyori = if kansoku.kotaiKyori then round(kansoku.kotaiKyori) else nil,
		riyu = kansoku.riyu,
		tooi = kansoku.tooi,
		saidai = kansoku.saidai,
		mienai = kansoku.mienai,
		purei = if kansoku.purei then round(kansoku.purei) else nil,
		mokuhyo = kansoku.mokuhyo,
		zoen = butai.id,
		hashiru = if kansoku.hashiru then round(kansoku.hashiru) else nil,
		mieru = if kansoku.mieru then round(kansoku.mieru) else nil,
		susumi = if kansoku.susumi then round(kansoku.susumi) else nil,
		butaiNashi = kansoku.butaiNashi,
	})
	local tooi = kansoku.tooi
	local tooiPart = if tooi and #tooi > 0 then `。届かなかった兵 {tooiText(tooi)}` else ""
	-- 見えている兵 0 なら、見えない理由の手がかり・一番近いプレイヤーからの距離・個体の目標・走る間の最多を添える（#181 の残件）
	local mienai = kansoku.mienai
	local mienaiPart = if mienai
		then `（{mienai}・プレイヤーから {if kansoku.purei then round(kansoku.purei) else "-"}・目標 {kansoku.mokuhyo or "-"}・走る間の最多 {kansoku.saidai}）`
		else ""
	-- 便を出してから合流までの秒・見えている兵が出てから合流までの秒・その間に将が動いた距離（#181 の PM判断 2026-10-23 15:45）
	local hashiru = kansoku.hashiru
	local mieru = kansoku.mieru
	local jikanPart = if hashiru
		then `。出してから {round(hashiru)} 秒（見えてから {if mieru then round(hashiru - mieru) else "-"} 秒）・将が動いた {if kansoku.susumi
			then round(kansoku.susumi)
			else "-"}{if kansoku.butaiNashi then "（出したとき部隊なし）" else ""}`
		else ""
	log(
		`増援 {butai.id} が上忍 {jonin.id} に合流した（{move.amount} 兵を部隊 {move.butai} へ{if move.created
			then "。部隊を作り直した"
			else ""}。待った秒 {if kansoku.machi then round(kansoku.machi) else 0}・見えている兵 {kansoku.kotai}{mienaiPart}・一番遠い兵 {if kansoku.kotaiKyori
			then round(kansoku.kotaiKyori)
			else "-"}・{kansoku.riyu}{tooiPart}{jikanPart}。予備兵 {gundan.yobihei}・合流中 {Gundan.zoenHeisuOf(
			gundan
		)}）`
	)
end

-- 増援の部隊に、将の今の位置 target を追いかけさせる（将の通った跡を経由点に足す）
local function oikake(butai: Butai.Butai, target: Butai.Point)
	local ashiato = ashiatoOf[butai.id] or target
	local route = Zoen.oikake(butai.keiyuten, butai.mokutekichi, ashiato, target)
	if route then
		ButaiService.setMokutekichi(butai.id, route.mokutekichi, route.keiyuten)
		ashiatoOf[butai.id] = route.ashiato
	elseif not butai.mokutekichi then
		-- 跡に着いて止まっている（道の障壁で寄せられたなど）。将の今の位置へ向かう
		ButaiService.setMokutekichi(butai.id, target)
	end
end

-- 軍 gun を止める落石の岩の並び（#99）。無ければ空
local function narabiOf(gun: Gun.Gun): { Rakuseki.Narabi }
	local list: { Rakuseki.Narabi } = {}
	for _, item in RakusekiService.iwaListOf(gun) do
		table.insert(list, item.narabi)
	end
	return list
end

-- 増援のデータの位置 position と将の位置 target の間を隔てるもの（Rakuseki.saegiriOf）。岩は増援の軍を止める落石の岩の並び narabi
-- （縁ちょうどまで。#99）、壁は道の障壁を置いている間だけ MichiShohekiService.mitooshi（#181 の PM判断 2026-10-28 17:45。部隊どうしの
-- 交戦の始まり（ButaiService の saegiruOf）と同じ見方）。両方なら Iwa、どちらも無ければ nil
local function saegiriOf(narabi: { Rakuseki.Narabi }, position: Butai.Point, target: Butai.Point): Rakuseki.Saegiri?
	local kabe = if MichiShohekiService.isActive() then MichiShohekiService.mitooshi else nil
	return Rakuseki.saegiriOf(narabi, kabe, position.x, position.z, target.x, target.z)
end

-- 拠点の所属（拠点 ID と軍を ID の順につないだ文）。前の間隔から変わったら、走る増援も将への道筋を求め直す（#114 の PM判断
-- 2026-10-27 11:46 の3）
local function shozokuKey(): string
	local list: { string } = {}
	for _, kyoten in KyotenService.list() do
		table.insert(list, `{kyoten.id}={kyoten.gun}`)
	end
	table.sort(list)
	return table.concat(list, ",")
end

-- 増援 zoenId の道の様子（Zoen.MichiJotai）
local function michiJotaiOf(zoenId: string): Zoen.MichiJotai
	if kikanOf[zoenId] then
		return "Kikan"
	elseif nashiOf[zoenId] then
		return "KeiroNashi"
	elseif iwaMachiOf[zoenId] then
		return "Matsu"
	end
	return "Hashiru"
end

-- 位置 from から点の並び points をたどる道のり
local function michiKyoriOf(from: Butai.Point, points: { Butai.Point }): number
	local kyori = 0
	local here = from
	for _, point in points do
		kyori += Butai.distance(here, point)
		here = point
	end
	return kyori
end

-- 走る増援 butai の道の判断（Zoen.michiHandanOf。#99 の PM判断 2026-10-23 17:45・#114 の PM判断 2026-10-27 11:46 の3）。残りの道筋が
-- 岩を横切るか、拠点の所属が変わったか（key は今の shozokuKey）、待つか帰っていれば、将（target。率いる部隊 ledId があれば部隊）への
-- 迂回路を求め、あれば引き直す。無ければ、岩のためだけなら今の位置で止めて待たせ、ほかは自分の軍の拠点へ帰らせ、帰る拠点の中に
-- 着いたら返却で外して予備兵へ返す（手配の取り消し）。帰る道も無ければ今の位置で止めて待たせる。引き直した道筋が（道の障壁で直した
-- 後に）岩を横切るなら、将へ向かう道は岩の手前で、帰る道はその場で待たせる。様子が変わったときだけ記録と出力に出す。返したら true
local function michiStep(
	gundan: Gundan.Gundan,
	jonin: Jonin.Jonin,
	butai: Butai.Butai,
	target: Butai.Point,
	ledId: string?,
	narabi: { Rakuseki.Narabi },
	key: string,
	now: number
): boolean
	local id = butai.id
	local jotai = michiJotaiOf(id)
	local maeKey = shozokuOf[id]
	local shozoku = maeKey ~= nil and maeKey ~= key
	shozokuOf[id] = key
	if jotai == "Hashiru" and #narabi == 0 and not shozoku then
		return false
	end
	local kikan = kikanOf[id]
	local yokogitta = Zoen.michiYokogiru(butai.position, Butai.routeOf(butai), narabi)
	local handan, michi, kyoten = Zoen.michiHandanOf({
		position = butai.position,
		route = Butai.routeOf(butai),
		narabi = narabi,
		jotai = jotai,
		kikanSaki = if kikan then kikan.kyoten else nil,
		shozoku = shozoku,
		ukairo = function()
			return HoshinService.zoenUkairoOf(id, jonin.id, ledId)
		end,
		iwaDake = function()
			return HoshinService.zoenUkairoIwaDakeOf(id, jonin.id, ledId)
		end,
		kikan = function()
			return HoshinService.zoenKikanOf(id)
		end,
	})
	if handan == "Susumu" then
		return false
	end
	-- 前の様子（岩の手前で待つ・帰る・その場で待つ）になってからの秒
	local maeAt = if jotai == "Kikan" and kikan
		then kikan.at
		elseif jotai == "KeiroNashi" then nashiOf[id]
		elseif jotai == "Matsu" then iwaMachiOf[id]
		else nil
	local machi = if maeAt then round(now - maeAt) else nil
	if handan == "Henkyaku" then
		-- 帰る拠点の中に着いた。返却で外す（GundanService が外す前の兵数で合わせてから予備兵へ戻す。外した部隊は次の間隔に出てこない）
		local saki = kyoten or "-"
		local before = gundan.yobihei
		ButaiService.remove(id, "Henkyaku")
		local returned = gundan.yobihei - before
		local kazu = kazuFor(gundan.id)
		kazu.henkyaku += 1
		kazu.henkyakuHei += returned
		addKiroku({
			jikoku = round(now - startedAt),
			gundan = gundan.id,
			kind = "Henkyaku",
			butai = id,
			heisu = returned,
			kyoten = saki,
			mae = jotai,
			machi = machi,
		})
		log(
			`増援 {id} は {saki} に帰り着いたので、手配を取り消して {returned} 兵を予備兵へ返した（軍団 {gundan.id}。予備兵 {gundan.yobihei}・合流中 {Gundan.zoenHeisuOf(
				gundan
			)}）`
		)
		return true
	end
	if handan == "Hikinaoshi" and michi then
		ButaiService.setMokutekichi(id, michi[#michi], table.move(michi, 1, #michi - 1, 1, {}))
		if not Zoen.michiYokogiru(butai.position, Butai.routeOf(butai), narabi) then
			ashiatoOf[id] = { x = target.x, z = target.z }
			iwaMachiOf[id] = nil
			kikanOf[id] = nil
			nashiOf[id] = nil
			local kyori = round(michiKyoriOf(butai.position, michi))
			if jotai == "Kikan" or jotai == "KeiroNashi" then
				-- 帰る・その場で待つ間に将への道ができた。将へ走り直す
				ButaiService.setRiyu(id, "Gouryu", jonin.displayFugo)
				kazuFor(gundan.id).fukki += 1
				addKiroku({
					jikoku = round(now - startedAt),
					gundan = gundan.id,
					kind = "Fukki",
					butai = id,
					kyori = kyori,
					machi = machi,
					mae = jotai,
				})
				log(
					`増援 {id} は将 {jonin.id} への道（{kyori}）ができたので、{if jotai == "Kikan"
						then "帰るのをやめて"
						else "待つのをやめて"}将へ走り直した（{machi or 0} 秒。軍団 {gundan.id}）`
				)
			elseif jotai == "Matsu" or yokogitta then
				kazuFor(gundan.id).ukai += 1
				addKiroku({
					jikoku = round(now - startedAt),
					gundan = gundan.id,
					kind = "Ukai",
					butai = id,
					kyori = kyori,
					machi = machi,
				})
				log(
					`増援 {id} の道筋が落石の岩を横切るので、迂回路（{kyori}）へ引き直した{if machi
						then `（岩の手前で {machi} 秒待った）`
						else ""}（軍団 {gundan.id}）`
				)
			else
				log(
					`増援 {id} は拠点の所属が変わったので、将 {jonin.id} への道筋（{kyori}）を引き直した（軍団 {gundan.id}）`
				)
			end
			return false
		end
		-- 直した道筋も岩を横切る。岩の手前で待つ
		handan = "Matsu"
	end
	if handan == "Kikan" and michi then
		ButaiService.setMokutekichi(id, michi[#michi], table.move(michi, 1, #michi - 1, 1, {}))
		if not Zoen.michiYokogiru(butai.position, Butai.routeOf(butai), narabi) then
			local saki = kyoten or "-"
			local hajime = jotai ~= "Kikan"
			kikanOf[id] = { kyoten = saki, at = if kikan and not hajime then kikan.at else now }
			iwaMachiOf[id] = nil
			nashiOf[id] = nil
			ButaiService.setRiyu(id, "Kikan", saki)
			if hajime or (kikan and kikan.kyoten ~= saki) then
				if hajime then
					kazuFor(gundan.id).kikan += 1
				end
				local kyori = round(michiKyoriOf(butai.position, michi))
				addKiroku({
					jikoku = round(now - startedAt),
					gundan = gundan.id,
					kind = "Kikan",
					butai = id,
					kyoten = saki,
					kyori = kyori,
					mae = jotai,
					shozoku = shozoku,
					machi = machi,
				})
				log(
					`増援 {id} は将 {jonin.id} へ向かう道が無いので、{saki} へ帰る（{kyori}。前は {jotai}{if shozoku
						then "・拠点の所属が変わった"
						else ""}。着いたら予備兵へ返す。軍団 {gundan.id}）`
				)
			end
			return false
		end
		-- 直した帰る道筋も岩を横切る。その場で待つ
		handan = "KeiroNashi"
	end
	-- 止めて待つ（岩の手前で待つか、将へも帰る拠点へも向かえずにその場で待つ）
	if butai.mokutekichi then
		ButaiService.setMokutekichi(id, nil)
	end
	if handan == "Matsu" then
		kikanOf[id] = nil
		nashiOf[id] = nil
		if jotai ~= "Matsu" then
			iwaMachiOf[id] = now
			if jotai == "Kikan" or jotai == "KeiroNashi" then
				ButaiService.setRiyu(id, "Gouryu", jonin.displayFugo)
			end
			kazuFor(gundan.id).iwaMachi += 1
			addKiroku({ jikoku = round(now - startedAt), gundan = gundan.id, kind = "IwaMachi", butai = id })
			log(
				`増援 {id} は落石の岩の向こうの将へ向かう迂回路が無いので、岩の手前で待つ（軍団 {gundan.id}。間隔ごとに求め直す）`
			)
		end
		return false
	end
	iwaMachiOf[id] = nil
	kikanOf[id] = nil
	if jotai ~= "KeiroNashi" then
		nashiOf[id] = now
		ButaiService.setRiyu(id, "KeiroNashi")
		kazuFor(gundan.id).keiroNashi += 1
		addKiroku({
			jikoku = round(now - startedAt),
			gundan = gundan.id,
			kind = "KeiroNashi",
			butai = id,
			mae = jotai,
			shozoku = shozoku,
			machi = machi,
		})
		log(
			`増援 {id} は将 {jonin.id} へも帰る拠点へも向かう道が無いので、その場で待つ（前は {jotai}{if shozoku
				then "・拠点の所属が変わった"
				else ""}。軍団 {gundan.id}。間隔ごとに求め直す）`
		)
	end
	return false
end

-- 増援 butai の道の様子が mae（michiStep の前）から今の様子へ移ったら、待ちの記録に渡す（#114 の PM判断 2026-10-27 13:51 の3。
-- 動きは変えない）。target は将（率いる部隊があれば部隊）の位置、shozoku は拠点の所属が変わった間隔か。条件は待ち始めるときだけ求める
local function machiStep(
	gundan: Gundan.Gundan,
	butai: Butai.Butai,
	target: Butai.Point,
	mae: Zoen.MichiJotai,
	shozoku: boolean,
	now: number
)
	local ato = michiJotaiOf(butai.id)
	if ato == mae then
		return
	end
	ZoenMachi.utsuri(machiState, {
		butai = butai.id,
		gundan = gundan.id,
		ato = ato,
		now = now,
		heisu = butai.heisu,
		joken = function(): ZoenMachi.Joken
			local iwa = {}
			for _, item in RakusekiService.iwaListOf(gundan.gun) do
				table.insert(iwa, { chiten = item.chiten, nokosu = RakusekiService.nokosuOf(item.chiten) })
			end
			local aite: { string } = {}
			for _, kyoten in KyotenService.list() do
				if kyoten.gun ~= gundan.gun then
					table.insert(aite, kyoten.id)
				end
			end
			table.sort(aite)
			return {
				ichi = { x = round(butai.position.x), z = round(butai.position.z) },
				sho = { x = round(target.x), z = round(target.z) },
				kyori = round(Butai.distance(butai.position, target)),
				kyoten = KyotenService.kyotenAt(butai.position),
				shoKyoten = KyotenService.kyotenAt(target),
				iwa = iwa,
				aite = aite,
				mae = mae,
				shozoku = shozoku,
			}
		end,
	})
end

-- 増援の便を1つ出す。sho は出すときの将（率いる部隊があれば部隊）の位置、butaiNashi は将が率いる部隊を持っていないか（記録に使う）。
-- 出せたら true
local function dispatch(
	current: Gundan.State,
	gundan: Gundan.Gundan,
	jonin: Jonin.Jonin,
	amount: number,
	shutsugen: Zoen.Shutsugen,
	sho: Butai.Point,
	butaiNashi: boolean,
	now: number
): boolean
	local id = newZoenId(current, gundan)
	local moved = Gundan.zoen(current, gundan.id, id, amount)
	if moved <= 0 then
		return false
	end
	local created = ButaiService.add({
		id = id,
		gun = gundan.gun,
		heisu = moved,
		position = shutsugen.position,
		kyoten = KyotenService.kyotenAt(shutsugen.position),
		zoen = jonin.id,
		speed = Config.Zoen.Speed,
	})
	if not created then
		-- 戦場に足せなければ予備兵へ戻す（損耗にしない。次の機会に出し直す）
		Gundan.removeButai(current, id, "Henkyaku")
		return false
	end
	ButaiService.setMokutekichi(id, shutsugen.mokutekichi, shutsugen.keiyuten)
	ButaiService.setRiyu(id, "Gouryu", jonin.displayFugo)
	ashiatoOf[id] = shutsugen.mokutekichi
	shozokuOf[id] = shozokuKey()
	binOf[id] = { at = now, sho = { x = sho.x, z = sho.z }, butaiNashi = butaiNashi }
	local kyori = Butai.distance(created.position, shutsugen.mokutekichi)
	local kazu = kazuFor(gundan.id)
	kazu.bin += 1
	kazu.binHei += moved
	addKiroku({
		jikoku = round(now - startedAt),
		gundan = gundan.id,
		kind = "Bin",
		butai = id,
		heisu = moved,
		kyori = round(kyori),
	})
	log(
		`軍団 {gundan.id} の増援 {id} を {moved} 兵で出した（将から {round(kyori)}。予備兵 {gundan.yobihei}・合流中 {Gundan.zoenHeisuOf(
			gundan
		)}）`
	)
	return true
end

-- 健在・増援・突撃の上忍の軍団の増援を1つ進める（決まりは冒頭のコメント）。jonin は軍団長の上忍、now は os.clock。
-- gouryuDake が true なら、走っている増援を合流させるだけで、次の便は出さない（船に乗る・戦場を離れる将の隊。#668）
function ZoenService.step(
	current: Gundan.State,
	gundan: Gundan.Gundan,
	jonin: Jonin.Jonin,
	now: number,
	gouryuDake: boolean?
)
	local jotai = gundan.jotai
	if gundan.kind ~= "Jonin" or (jotai ~= "Kenzai" and jotai ~= "Zoen" and jotai ~= "Totsugeki") then
		return
	end
	if Jonin.isDefeated(jonin) then
		return
	end
	-- 将（率いる部隊があれば部隊）の位置
	local function targetOf(): (Butai.Point, string?)
		local led = gundan.butai
		local ledButai = if led then ButaiService.get(led) else nil
		if ledButai then
			return ledButai.position, ledButai.id
		end
		return jonin.position, nil
	end
	-- 増援の軍を止める落石の岩（#99）
	local narabi = narabiOf(gundan.gun)
	-- 拠点の所属（要るときに1回だけ求める）
	local key: string? = nil
	-- 合流中の増援を走らせ、着いたら合流させる
	for _, zoenId in Gundan.zoenListOf(gundan) do
		local butai = ButaiService.get(zoenId)
		if not butai then
			continue
		end
		local target, ledId = targetOf()
		-- 将との間を岩か道の障壁の壁が隔てていれば、合流の距離の内でも合流しない（待つ上限も数えない。#99・#181 の PM判断
		-- 2026-10-28 17:45）
		local saegiri = saegiriOf(narabi, butai.position, target)
		if Zoen.isGouryu(butai.position, target) and saegiri == nil then
			tochakuAtOf[zoenId] = tochakuAtOf[zoenId] or now
		else
			tochakuAtOf[zoenId] = nil
		end
		local kotai = GeninKotaiService.kotaiPointsOf(zoenId)
		local saidai = math.max(saidaiOf[zoenId] or 0, #kotai)
		saidaiOf[zoenId] = saidai
		if #kotai > 0 and not mieAtOf[zoenId] then
			mieAtOf[zoenId] = now
		end
		local tochakuAt = tochakuAtOf[zoenId]
		local ok, riyu = Zoen.gouryuOf({
			position = butai.position,
			target = target,
			kotai = kotai,
			tochakuAt = tochakuAt,
			now = now,
			kotaiMachi = kotaiMachiEnabled,
			iwagoshi = saegiri == "Iwa",
			kabegoshi = saegiri == "Kabe",
		})
		if ok then
			-- 見えている兵 0 なら、最後の出し入れの判断のデータの位置からプレイヤーまでの距離と目標で手がかりを選ぶ（#181 の残件）
			local waku = if #kotai == 0 then GeninKotaiService.wakuOf(zoenId) else nil
			-- 便を出してから合流までの秒・見えている兵が出るまでの秒・将が動いた距離（#181 の PM判断 2026-10-23 15:45 の確認の記録）
			local bin = binOf[zoenId]
			local mieAt = mieAtOf[zoenId]
			gouryu(current, gundan, jonin, butai, now, {
				machi = if tochakuAt then now - tochakuAt else nil,
				kotai = #kotai,
				kotaiKyori = Zoen.kotaiKyoriOf(kotai, target),
				riyu = riyu,
				-- 待つ上限で合流したら、遠く残った兵の狙いと様子を残す（合流で個体を移す前に見る。#181 の PM判断 2026-10-23 11:45）
				tooi = if riyu == "Machikiri" then tooiOf(zoenId, target) else nil,
				saidai = saidai,
				mienai = if waku then Zoen.mienaiRiyuOf(#kotai, waku.kyori, waku.mokuhyo) else nil,
				purei = if waku then waku.kyori else nil,
				mokuhyo = if waku then waku.mokuhyo else nil,
				hashiru = if bin then now - bin.at else nil,
				mieru = if bin and mieAt then mieAt - bin.at else nil,
				susumi = if bin then Butai.distance(bin.sho, target) else nil,
				butaiNashi = if bin and bin.butaiNashi then true else nil,
			})
		else
			-- 見えている兵を待つ間も、将が動けば追いかける（岩の手前で待つ・帰る・その場で待つ間は追わずに道を求め直す）。追った
			-- 道筋が落石の岩を横切るなら、迂回路へ引き直すか岩の手前で待つ（#99 の PM判断 2026-10-23 17:45）。拠点の所属が変わったら、
			-- 岩を横切らなくても求め直し、将へ向かえなければ帰らせ、帰る拠点に着いたら返す（#114 の PM判断 2026-10-27 11:46 の3）
			local mae = michiJotaiOf(zoenId)
			if mae == "Hashiru" then
				oikake(butai, target)
			end
			key = key or shozokuKey()
			local maeKey = shozokuOf[zoenId]
			if not michiStep(gundan, jonin, butai, target, ledId, narabi, key :: string, now) then
				-- 待ち始めた・待ちが解けたら記録する（返した増援は、部隊を外すときの forget が閉じる）
				machiStep(gundan, butai, target, mae, maeKey ~= nil and maeKey ~= key, now)
			end
		end
	end
	if gouryuDake then
		return
	end
	-- 次の便
	local led = gundan.butai
	local plan = Zoen.plan({
		now = now,
		nextAt = nextAtOf[gundan.id],
		ledHeisu = if led then gundan.heisu[led] or 0 else 0,
		transit = Gundan.zoenHeisuOf(gundan),
		max = gundan.saihenMax,
		yobihei = gundan.yobihei,
		koritsu = false,
	})
	nextAtOf[gundan.id] = plan.nextAt
	riyuOf[gundan.id] = plan.riyu
	if plan.riyu ~= "Bin" then
		return
	end
	local sho, ledId = targetOf()
	-- 出せなかった理由を、替わったときだけ記録と出力に出す
	local function fusei(kind: string, message: string)
		riyuOf[gundan.id] = kind
		if fuseiOf[gundan.id] == kind then
			return
		end
		fuseiOf[gundan.id] = kind
		if kind ~= "Koritsu" then
			kazuFor(gundan.id).shippai += 1
		end
		addKiroku({ jikoku = round(now - startedAt), gundan = gundan.id, kind = kind })
		log(message)
	end
	local michi = HoshinService.zoenMichiOf(jonin.id, ledId, Config.Zoen.Kyori, true)
	if not michi then
		-- 本陣へ戻る道筋が無い。手配を外し、次の間隔で確かめ直す。兵站線ではつながっていて、落石の岩（自軍が落とした岩も）で
		-- 道が塞がれているだけなら孤立と分ける（IwaMichi。#114 の PM判断 2026-10-24 15:45。増援を岩の向こうに出さないのは同じ）
		nextAtOf[gundan.id] = nil
		if HoshinService.zoenIwaDakeOf(jonin.id, ledId) then
			fusei(
				"IwaMichi",
				`軍団 {gundan.id} の将から本陣へ戻る道を落石の岩が塞いでいるので、増援を出さない（孤立ではない。予備兵 {gundan.yobihei}）`
			)
		else
			fusei(
				"Koritsu",
				`軍団 {gundan.id} は孤立しているので増援を出さない（予備兵 {gundan.yobihei}）`
			)
		end
		return
	end
	local shutsugen = Zoen.shutsugenOf(michi.points)
	if not shutsugen then
		fusei(
			"Ichinashi",
			`軍団 {gundan.id} の増援を出す位置が無い（予備兵を減らさずに次の間隔で出し直す）`
		)
		return
	end
	-- 出す位置から将への道筋が落石の岩を横切らないか（道筋は岩を越えずに測るので、ふだんは横切らない。#99）
	local route = table.clone(shutsugen.keiyuten)
	table.insert(route, shutsugen.mokutekichi)
	if Zoen.michiYokogiru(shutsugen.position, route, narabi) then
		fusei(
			"Iwa",
			`軍団 {gundan.id} の増援を出す位置から将への道筋が落石の岩を横切るので出さない（予備兵を減らさずに次の間隔で出し直す）`
		)
		return
	end
	if dispatch(current, gundan, jonin, plan.amount, shutsugen, sho, ledId == nil, now) then
		nextAtOf[gundan.id] = Zoen.tsugiOf(now)
		fuseiOf[gundan.id] = nil
	else
		fusei(
			"Shippai",
			`軍団 {gundan.id} の増援を戦場に足せなかった（予備兵へ戻した。次の間隔で出し直す）`
		)
	end
end

-- 上忍が撃破された軍団の、合流する前だった増援の部隊 zoenIds（撃破の前に Gundan.zoenListOf で取った一覧）を、増援の印を外して
-- 上忍なしの部隊として残し、配置の部隊の方針で動かす（帳簿の印は Gundan.gekiha が外す）。手配も外す
function ZoenService.onGekiha(gundan: Gundan.Gundan, zoenIds: { string }, now: number)
	nextAtOf[gundan.id] = nil
	riyuOf[gundan.id] = nil
	fuseiOf[gundan.id] = nil
	for _, id in zoenIds do
		-- 待っていた増援は、将の撃破で待ちが解ける（上忍なしの部隊として残る）
		local zoenButai = ButaiService.get(id)
		ZoenMachi.owari(machiState, id, "Gekiha", now, if zoenButai then zoenButai.heisu else nil)
		ashiatoOf[id] = nil
		saidaiOf[id] = nil
		binOf[id] = nil
		mieAtOf[id] = nil
		iwaMachiOf[id] = nil
		kikanOf[id] = nil
		nashiOf[id] = nil
		shozokuOf[id] = nil
		if ButaiService.setZoen(id, nil) then
			ButaiService.setMokutekichi(id, nil)
			ButaiService.setRiyu(id, nil)
			HoshinService.inheritHoshin(id, gundan.id)
			addKiroku({ jikoku = round(now - startedAt), gundan = gundan.id, kind = "Hanare", butai = id })
			log(
				`上忍が撃破されたので、増援 {id} を上忍なしの部隊として残した（軍団 {gundan.id}）`
			)
		end
	end
end

-- 位置 position の、軍 gun を止める落石の岩ごとの、岩の並びの真ん中の線から区間の向き（kyotenA から kyotenB）への距離（窓口の
-- 確かめ用。+ は区間の kyotenB の側。#99）。岩が無ければ nil
local function iwaKyoriOf(gun: Gun.Gun, position: Butai.Point): { [string]: number }?
	local list = RakusekiService.iwaListOf(gun)
	if #list == 0 then
		return nil
	end
	local result: { [string]: number } = {}
	for _, item in list do
		local narabi = item.narabi
		result[item.chiten] = round((position.x - narabi.x) * narabi.uz - (position.z - narabi.z) * narabi.ux)
	end
	return result
end

-- 窓口に出す、軍団の増援の様子。tsugi は次の便までの秒（手配していなければ nil）、riyu は最後の便の判断の理由
-- （Zoen.luau の PlanRiyu か、出せなかった理由の IwaMichi・Ichinashi・Iwa・Shippai）、fusei は続いている出せない理由
-- （Koritsu・IwaMichi・Ichinashi・Iwa・Shippai。便を出せたら外す）、kazu は便と合流の数
function ZoenService.jokyoOf(gundanId: string, now: number): { [string]: any }
	local nextAt = nextAtOf[gundanId]
	local kazu = kazuOf[gundanId]
	return {
		tsugi = if nextAt then round(math.max(nextAt - now, 0)) else nil,
		riyu = riyuOf[gundanId],
		fusei = fuseiOf[gundanId],
		kazu = if kazu then table.clone(kazu) else nil,
	}
end

-- 窓口に出す、軍団の見えている兵と将の距離（#181 の PM判断 2026-10-23 朝の確かめ用。DumpZoenKotai）。target は将（率いる部隊が
-- あれば部隊）の位置、zoen は合流する前の増援の部隊ごとのデータの距離 data・道の様子 michi と帰っている拠点 kikan（#114）・
-- 見えている兵の距離 kotai（近い順）・データが合流の距離に
-- 入ってからの秒 machi・見えている兵のうち狙う相手を持つ兵の名前と狙い nerai（PM判断 2026-10-23 11:45 で、合流を優先する間は空）・
-- 将から KotaiGouryuKyori より遠い兵の狙いと届かなかった理由の手がかり tooi（遠い順）・データの位置と将の位置の間を隔てるもの
-- saegiri（Iwa・Kabe。隔てていれば合流の距離の内でも合流しない。#181 の PM判断 2026-10-28 17:45）、butai は率いる部隊の見えている
-- 兵の、部隊の位置からの距離（近い順。合流した兵が取り残されていないかを見る）
function ZoenService.kotaiJokyoOf(gundan: Gundan.Gundan, jonin: Jonin.Jonin, now: number): { [string]: any }
	local led = gundan.butai
	local ledButai = if led then ButaiService.get(led) else nil
	local target = if ledButai then ledButai.position else jonin.position
	local narabi = narabiOf(gundan.gun)
	local function distancesOf(points: { { x: number, z: number } }, center: Butai.Point): { number }
		local list = {}
		for _, point in points do
			table.insert(list, round(Butai.distance(point, center)))
		end
		table.sort(list)
		return list
	end
	local zoen = {}
	for _, zoenId in Gundan.zoenListOf(gundan) do
		local butai = ButaiService.get(zoenId)
		if butai then
			local tochakuAt = tochakuAtOf[zoenId]
			local nerai: { [string]: string } = {}
			for _, item in GeninKotaiService.kotaiYosuOf(zoenId, target) do
				if item.nerai then
					nerai[item.name] = item.nerai
				end
			end
			local iwaMachiAt = iwaMachiOf[zoenId]
			local nashiAt = nashiOf[zoenId]
			local kikan = kikanOf[zoenId]
			table.insert(zoen, {
				id = zoenId,
				data = round(Butai.distance(butai.position, target)),
				-- 迂回路が無いので落石の岩の手前で待っている秒と、岩ごとの岩の並びの真ん中の線からの距離（#99）
				iwaMachi = if iwaMachiAt then round(now - iwaMachiAt) else nil,
				-- 道の様子（Hashiru・Matsu・Kikan・KeiroNashi）と帰っている拠点（#114 の PM判断 2026-10-27 11:46 の3）
				michi = michiJotaiOf(zoenId),
				kikan = if kikan then kikan.kyoten else nil,
				-- 将へも帰る拠点へも向かえずにその場で待っている秒（#114 の PM判断 2026-10-27 13:51 の3）
				keiroNashi = if nashiAt then round(now - nashiAt) else nil,
				iwa = iwaKyoriOf(gundan.gun, butai.position),
				kotai = distancesOf(GeninKotaiService.kotaiPointsOf(zoenId), target),
				machi = if tochakuAt then round(now - tochakuAt) else nil,
				nerai = nerai,
				tooi = tooiOf(zoenId, target),
				-- データの位置と将の位置の間を隔てるもの（#181 の PM判断 2026-10-28 17:45。合流の判断と同じ見方）
				saegiri = saegiriOf(narabi, butai.position, target),
			})
		end
	end
	return {
		gundan = gundan.id,
		jotai = gundan.jotai,
		target = { round(target.x), round(target.z) },
		iwa = iwaKyoriOf(gundan.gun, target),
		zoen = zoen,
		butai = if ledButai then distancesOf(GeninKotaiService.kotaiPointsOf(ledButai.id), target) else nil,
	}
end

-- 窓口に出す、最近の出来事（写し）
function ZoenService.kirokuList(): { Dekigoto }
	return table.clone(kiroku)
end

-- 決着で、待ったままの増援の待ちを打ち切る（解け方 Ketchaku。#114 の PM判断 2026-10-27 13:51 の3）。記録はロビーへの戻りか
-- 次の出撃まで窓口で読める。待ちのまとめの1行の文を返す（GundanService が出力に出す）
function ZoenService.ketchaku(now: number): string
	ZoenMachi.ketchaku(machiState, now, function(butaiId)
		local butai = ButaiService.get(butaiId)
		return if butai then butai.heisu else nil
	end)
	return ZoenMachi.bunOf(ZoenMachi.matomeOf(machiState, now))
end

-- 窓口に出す、増援がその場で待つ・岩の手前で待つ間の記録（#114 の PM判断 2026-10-27 13:51 の3。DumpGundan の zoenMachi）。bun は
-- 1行の文、matome は種類ごと（KeiroNashi・Matsu）のまとめ、ima は今待っている増援（長い順）、kiroku は最近の待ち（古い順）。
-- 秒は小数1桁、時刻は出撃からの秒数
function ZoenService.machiOf(now: number): { [string]: any }
	local matome = ZoenMachi.matomeOf(machiState, now)
	local matomeList: { [string]: any } = {}
	for kind, item in matome do
		local saicho = item.saicho
		matomeList[kind] = {
			kaisu = item.kaisu,
			heisu = item.heisu,
			byo = round(item.byo),
			saicho = if saicho
				then {
					byo = round(saicho.byo),
					heisu = saicho.heisu,
					butai = saicho.butai,
					gundan = saicho.gundan,
					owari = saicho.owari,
				}
				else nil,
			owari = item.owari,
			ima = item.ima,
			imaHeisu = item.imaHeisu,
			imaSaicho = if item.imaSaicho then round(item.imaSaicho) else nil,
		}
	end
	local ima = {}
	for _, item in ZoenMachi.imaOf(machiState, now) do
		table.insert(ima, {
			butai = item.butai,
			gundan = item.gundan,
			kind = item.kind,
			byo = round(item.byo),
			heisu = item.heisu,
		})
	end
	local list = {}
	for _, machi in machiState.kiroku do
		local owariAt = machi.owariAt
		table.insert(list, {
			jikoku = round(machi.at - startedAt),
			gundan = machi.gundan,
			butai = machi.butai,
			kind = machi.kind,
			heisu = machi.heisu,
			byo = round(ZoenMachi.byoOf(machi, now)),
			owari = machi.owari,
			owariJikoku = if owariAt then round(owariAt - startedAt) else nil,
			nokori = machi.nokori,
			joken = machi.joken,
		})
	end
	return { bun = ZoenMachi.bunOf(matome), matome = matomeList, ima = ima, kiroku = list }
end

return ZoenService
