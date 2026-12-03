--!strict
-- スマホ横画面のタッチの配置の計算。Roblox の API は使わない。
-- タッチの操作ボタンを出している間（TouchControlsController）は、戦闘の画面（HUD・戦況・ミニマップ・台詞・秘計の知らせと
-- タッチの操作ボタン）を同じ倍率で縮め、縮める前の大きさ（設計の大きさ）の画面に置いたように並べる。
-- 画面が小さい人の戦闘の画面は、操作ボタンを出していなくても（ゲームパッドをつないだスマホ・狭い PC の窓）同じ配置にする
-- （#222 の PM判断 2026-12-03。条件は Tanmatsu.hudTouchHaichiOf）。その間は操作ボタンの範囲を空けたままにし、秘計の枚の範囲には
-- HUD がキーの札つきの枚を収める（HikeiMai.touchWakuOf）。配置の計算は操作ボタンを出しているかで変えない
-- PC の配置（下の pcScreensOf・pcGekihasuOf・pcButaiShosaiOf・pcKoteiFudaOf）を戦闘の画面で使うのは、安全な範囲が幅 1000・
-- 高さ 480 以上（SmallScreen.isSmall でない）で、操作ボタンを出していない画面だけ。下の PC の決まりのうち、それに満たない窓の
-- 行（撃破数を幅が足りずに右下へ置く幅 991 以下の窓、固定札の幅 248〜437・694〜769 の窓、高さ 480 未満の窓）は、計算と
-- 検査は残してあるが、今は戦闘の画面に出ない（窓口の SetScreenSize でその大きさにしても、戦闘はタッチの配置になる）
-- 大きさと余白は Config.luau の TouchControls 節にある。位置と大きさは、どれも画面の左上を (0, 0) とするピクセル。
--
-- - 倍率は、設計の大きさが DesignWidth x DesignHeight 以上になるように決める。大きい画面では 1 のまま
-- - 右下には Roblox 標準のジャンプボタンが出る。位置は PlayerModule の TouchJump と同じ計算で求め、
--   その左上から画面の右下の角までにはボタンを置かない
-- - 下の段は、ジャンプボタンの左に通常攻撃、その左にチャージ攻撃。通常攻撃の上端はジャンプボタンの上端にそろえる
--   （下の余白に収まらなければ上げる）
-- - 上の段は、ガードを通常攻撃のすぐ上に、横の中心をそろえて置く（#144 の PM判断 2026-11-12。本人がガードを押したまま
--   チャージ攻撃でカウンターしやすい場所を望んだ）。奥義は右の余白に付けてジャンプボタンの上（ミニマップの下）に置き、
--   入らない画面（一番低い横画面など）では前と同じく、通常攻撃の上に右端をそろえて、右からガードと奥義を置く
-- - タブレット（SmallScreen.isTablet）では、ジャンプを含む右下の操作ボタンを、並びはスマホのまま詰める（tabletBotan。#144 の
--   PM判断 2026-11-01 17:00。本人が 10 インチで指の移動距離が大きいと報告した）。大きさと間は Config.luau の TouchControls 節の
--   TabletAttackSize など（実際の画面のピクセルで、倍率を掛けない）。下の段は右の余白から順にジャンプ・通常攻撃・チャージ攻撃で、
--   真ん中の高さをそろえ、通常攻撃の下端を下の余白に付ける。上の段は、ガードが通常攻撃のすぐ上、奥義がジャンプのすぐ上。
--   標準のジャンプボタンは実際にこの範囲（jump）へ動かす（HyojunJump）。戦闘の画面のほかの部品の倍率は変えない
-- - 秘計の枚は、左上へ移した撃破数（HUD）の下に、枚の順に横に並べる。タブレット（SmallScreen.isTablet）では、名前と「済」を
--   残して余白と幅を詰めた小さい枚（Config.luau の TouchControls 節の TabletHikeiWidth x TabletHikeiHeight。実際の画面の
--   ピクセルで、倍率を掛けない）にする（#119 の PM判断 2026-10-31。本人がタブレットで、左上の秘計の枚が大きく戦場を覆うと
--   報告した。大きい画面では倍率が 1 で、通常の 140x96 がそのまま出ていた）。枚どうしの間（Gap）と押せる大きさは変えず、
--   ほかの部品の倍率と配置も変えない（hikeiChiisaiOf）
-- - ほかの戦闘の画面の部品（screensOf）と、標準のサムスティックを出す範囲とは Gap 以上あける。
--   秘計の枚だけは、低い画面で最小寸法を保つためにサムスティックの範囲への余白を詰めてよい（範囲には重ねない）
-- - 戦闘中の台詞と秘計の知らせは、文字が読める下限（SmallScreen.withReadableFloor）を下回るほどは縮めないので、
--   ほかの部品より大きく出る。秘計の知らせは、ミニマップの左に HikeiNoticeMax 件まで積み、左の秘計の枚に重なるなら
--   重ならない幅まで狭める。ボタンは秘計の知らせも避ける
-- - 台詞は、ボタンを置いた後に、左下の HUD の上（既定の位置）に置く。ボタンや秘計の知らせに重なるときは、
--   重ならない高さのうち既定の位置に一番近い高さへずらす（スマホより正方形に近い小さい画面で、それでも置けなければ、
--   読める下限の倍率から縮める）。サムスティックの範囲には重ねてよい（入力を受け取らない表示だけ）
-- - 見ている対象の詳細（#119。ミニマップの詳細。上段に味方軍、下段に敵軍の2段。#119 の PM判断 2026-10-23 20:01）は、台詞の後に、
--   ミニマップの左の、秘計の知らせの並び（積める件数のすべて）の下に、読める下限（withReadableFloor）で止めた倍率で置く。
--   範囲は2段の枠と間（段が空のときも2段ぶん。下段を繰り上げないので）。通常の2段（3行の段）を置けなければ、2行目を出さない
--   省スペースの2段（ShosaiWaku の compact）を試す。どちらもボタン・ジャンプボタン・台詞・ほかの部品と Gap 以上あけられなければ
--   出さない（読めない大きさまでは縮めない。一番小さいスマホでは台詞と重なるので出さない）。ボタンの配置は詳細で変えない
-- - スマホの小さい画面（SmallScreen.isSumaho。タッチの端末で、安全な範囲の短い辺が 480 未満）では、詳細の2段を置ける場合も出さない
--   （#119 の PM判断 2026-10-24 13:41。本人がスマホで、右上の武将の詳細が戦場を覆うと報告した。compute と pcButaiShosaiOf に
--   sumaho を渡す）。出さない詳細はほかの部品の置き場所の障害物にも空白にもしない（固定札と節目の大見出しは詳細の無い画面として
--   置く）。ただし固定札は、空いた場所を大きい札で埋めないよう、通常の固定札を試さずに省スペース版だけを置く（#119 の PM判断
--   2026-10-24 15:45。PC の配置の pcKoteiFudaOf も同じ）。ボタン・台詞・秘計の知らせの配置は詳細で変えないので、そのまま。
--   PC の詳細と固定札は今のまま
-- - タブレット（SmallScreen.isTablet。タッチの端末で、スマホの小さい画面でない画面）でも、詳細の2段を置ける場合も出さない
--   （#119 の PM判断 2026-10-31。本人がタブレットで、スマホと同じく右上の情報を出さないよう求めた。compute と pcButaiShosaiOf に
--   tablet を渡す。ゲームパッドをつないで PC の配置になっても出さない）。スマホの小さい画面と違い、固定札は詳細を出す画面と
--   同じに置き（通常の固定札を先に試し、出さない詳細の範囲も避ける。消した詳細の空白を別の札で埋めない。pcKoteiFudaOf と
--   GekihaEnshutsu の PC の節目の大見出しにも tablet を渡さない）、ミニマップ・秘計の知らせ・ボタン・台詞もそのまま
-- - タッチの配置でない画面（PC）の詳細（pcButaiShosaiOf）も、ほかの PC の画面の部品（pcScreensOf）と重なるなら出さない。
--   ミニマップの下に縮めずに置き、通常の2段が入らない窓（右下の秘計の枚を出していれば高さ 644 ピクセルより低い窓。出して
--   いなければ連続撃破の帯と重なる 582 より低い窓）では省スペースの2段にし、それも入らない高さの足りない窓（右下の秘計の
--   枚を出していれば高さ 604 ピクセルより低い窓）では出さない（置けなければ隠す決まりを PC にも当てる。#119 の PM判断 10/19。
--   ミニマップの部隊の状態の印は出したまま）。画面に使わなくなった右下の節目の大見出しの定位置は空けない（#182 の PM判断
--   2026-10-28 09:45。前は通常の2段をその定位置も空けられる窓（秘計の枚を出していれば高さ 734 から）だけにしたので、今ある
--   部品と重ならないのに省スペースの2段になる窓があった）
-- - タッチの配置と PC の窓では、通常の2段にすると中にいる拠点の固定札が通常の形で置けなくなり、省スペースの2段なら置ける画面では、
--   省スペースの2段にする（#180 の固定札の形を、詳細の2段で落とさない。通常の2段で固定札をどこにも置けなくなる画面では、
--   省スペースの2段で省スペース版を置けるときも）。PC では次の窓だけ（幅 100〜2000・高さ 300〜1200 を1ピクセルごとに、
--   秘計の枚 0〜3 で Lune で数えた。#182 の PM判断 2026-10-28 11:45 で、狭い窓にも同じ決まりを当てたままにした）
--   - 秘計の枚を出していない幅 694〜701・高さ 586〜637 と、幅 702〜769・高さ 598〜637。固定札は詳細の下の (470, 414) に
--     通常の形で置く（幅 694〜701 の高さ 586〜597 だけは省スペース版）。#182 の PM判断 2026-10-28 09:45 で大見出しの定位置を
--     空けなくなった後も、前と同じ形と場所に固定札を残す窓
--   - 秘計の枚の有無によらず、幅 370〜437・高さ 726〜765 と、幅 248〜369・高さ 714〜765。固定札は詳細の下の (8, 414) に
--     通常の形で置く（幅 248〜369 の高さ 714〜725 だけは省スペース版）。通常の2段だと、固定札は省スペース版（幅 370〜437 は
--     左の (8, 338)）に落ちるか置けない。同じ PM判断 09:45 から通常の2段が省スペースの2段に替わった窓（秘計の枚を出していれば、
--     高さ 733 以下は前も省スペースの2段）
-- - 中にいる拠点の固定札（#180 の PM判断 10/19。選び方は LabelSentaku.luau）は、候補の位置を順に試し、ほかの部品と間を
--   あけられる最初の位置に置く。候補は、戦況の真下の中央、戦況の真下で戦況の左端にそろえた位置、戦況の右（画面の右上。
--   ミニマップの上）、画面の左端の戦況の真下の高さ、下の段の真ん中（左下の HUD と右下の部品の間）の順。
--   再出撃の保護の間に上へ寄せる台詞と、保護の表示も避ける（保護の有無で置き場所を変えないよう、寄せる前と
--   寄せた後の両方を避ける）。置ける候補が無い画面では nil（固定札を出さず、中にいる拠点はワールドの名札で出す）。
--   PC（pcKoteiFudaOf）は縮めずに置き、間を Config.luau の LabelSentaku 節の KoteiGap あける。タッチの配置（compute）は
--   読める下限（withReadableFloor）で止めた倍率で置き、ボタン・ジャンプボタン・台詞・ほかの部品・詳細・サムスティックの範囲と
--   Gap 以上あける（読めない大きさまでは縮めない。ボタンの配置も変えない。サムスティックの範囲は、台詞と違って重ねない。
--   移動の指で隠れず、移動の操作の場所を狭めないように。#180 の PM判断 10/20 朝）。
--   定位置がすべて埋まる画面では、部品の縁に沿った空き領域も探す（FreeSpace）。PC の追加候補では画面端の余白だけを
--   SmallScreen.Margin まで狭める。文字の大きさと部品間の余白を保ち、部隊の詳細も隠さず避ける。
--   それでも置けない画面（低いスマホの横画面）に限り、幅・高さ・内側の余白を詰めた省スペース版の固定札
--   （KOTEI_COMPACT_WIDTH x KOTEI_COMPACT_HEIGHT。#180 の PM判断 10/20）を、同じ部品と余白で同じ順に試す。2行と文は
--   通常の固定札と同じで、文字は読める下限を下回らない。通常の固定札を置ける画面では、今までどおり通常の固定札を置く
--   （スマホの小さい画面だけは、置けても省スペース版にする。上の #119 の PM判断 2026-10-24 15:45）

local Config = require("./Config")
local Hikei = require("./Hikei")
local HudKankaku = require("./HudKankaku")
local SmallScreen = require("./SmallScreen")
local TairyokuWaku = require("./TairyokuWaku")

export type Rect = {
	x: number,
	y: number,
	width: number,
	height: number,
}

-- 固定札の置き場所の候補の名前（試す順）。戦況の真下の中央、戦況の真下で戦況の左端にそろえた位置、戦況の右（画面の右上。
-- ミニマップの上）、画面の左端の戦況の真下の高さ、下の段の真ん中。確認用に LocalPlayer の Attribute にも書く
export type KoteiFudaBasho = "BelowStatus" | "BelowStatusLeft" | "TopRight" | "TopLeft" | "BottomCenter" | "FreeSpace"

-- 固定札の置き場所の候補1つ。名前と範囲
export type KoteiFudaCandidate = {
	basho: KoteiFudaBasho,
	rect: Rect,
}

-- 固定札の置き場所の比較用の条件（compute の koteiHikaku。#144 の PM判断 2026-11-14 23:00。HikeiNoticeFuda だけが渡す。
-- 省くと今までと同じ配置）。sakeru は固定札だけが追加で避ける範囲（設計の大きさ。ほかの部品と同じ Gap あける）、
-- shiraseNozoku は固定札が秘計の知らせの並びの範囲（screensOf の HikeiNotice）を避けないか。固定札の大きさ・形の選び方・
-- 候補の順・ほかの避ける部品は変えない
export type KoteiHikaku = {
	sakeru: { Rect }?,
	shiraseNozoku: boolean?,
}

export type Layout = {
	-- 戦闘の画面を縮める倍率
	scale: number,
	-- 設計の大きさ（実際の画面の大きさを倍率で割った値）
	width: number,
	height: number,
	-- 標準のジャンプボタンの範囲（設計の大きさ）。tabletBotan なら、標準のボタンを動かす先
	jump: Rect,
	-- タブレットの詰めた操作ボタンのまとまりか。ボタンの範囲は Config.luau の TouchControls 節の TabletAttackSize などを
	-- 設計の大きさに直した値
	tabletBotan: boolean,
	attack: Rect,
	chargeKogeki: Rect,
	guard: Rect,
	ougi: Rect,
	-- 秘計の枚。枚の順
	hikei: { Rect },
	-- 戦闘中の台詞の枠の範囲（設計の大きさ）と、枠を縮める倍率（読める下限で止めた倍率）
	serifu: Rect,
	serifuScale: number,
	-- 秘計の知らせの並びの範囲（設計の大きさ。積める件数のすべて）と、並びを縮める倍率（読める下限で止めた倍率）と、
	-- 知らせ1件の幅（縮める前）
	hikeiNotice: Rect,
	hikeiNoticeScale: number,
	hikeiNoticeWidth: number,
	-- 見ている対象の詳細（2段）の範囲（設計の大きさ）と、詳細を縮める倍率（読める下限で止めた倍率）。置けなければ nil（出さない）。
	-- butaiShosaiCompact は、2行目を出さない省スペースの2段にしたか
	butaiShosai: Rect?,
	butaiShosaiScale: number,
	butaiShosaiCompact: boolean,
	-- 中にいる拠点の固定札の範囲（設計の大きさ）と候補の名前と、固定札を縮める倍率（読める下限で止めた倍率）。
	-- 置けなければ nil（出さない）。koteiFudaCompact は、省スペース版の固定札を置いたか（通常の固定札なら false）
	koteiFuda: Rect?,
	koteiFudaBasho: KoteiFudaBasho?,
	koteiFudaScale: number,
	koteiFudaCompact: boolean,
	-- 秘計の枚の中の大きさ（枚の UIScale を掛ける前）と、枚の UIScale と、タブレットの小さい枚か（hikeiChiisaiOf）。
	-- 通常の枚は hikei の大きさ（設計の大きさ）を戦闘の画面の倍率で縮め、小さい枚は実際の画面のピクセルの
	-- TabletHikeiWidth x TabletHikeiHeight を縮めずに出す（hikei の範囲は、その大きさを設計の大きさに直した値）。
	-- どちらも hikeiMaiWidth * hikeiMaiScale が実際の画面の枚の幅（hikei の幅 * scale）になる
	hikeiMaiWidth: number,
	hikeiMaiHeight: number,
	hikeiMaiScale: number,
	hikeiChiisai: boolean,
	-- 全部のボタンと台詞が画面に収まり、ほかの部品と重ならないか
	fits: boolean,
}

local TouchLayout = {}

-- ほかの戦闘の画面の部品の位置と大きさ（設計の大きさのピクセル）。大きさは各コントローラーの定数と同じ値にする（変えたら
-- ここも直す）。部品と部品の間と画面の端からの余白は、コントローラーと同じ HUD の間隔の決まり（HudKankaku.luau）を読む
local SCREEN_MARGIN = HudKankaku.Hashi -- 画面の端（HUDController・SerifuController の MARGIN と、Ui.Minimap の Right）
local STATUS_WIDTH = TairyokuWaku.WIDTH -- HUDController の PANEL_WIDTH（左下の体力と奥義ゲージの枠）
local STATUS_HEIGHT = TairyokuWaku.HEIGHT -- HUDController の PANEL_HEIGHT
-- 撃破数の枠をいつも空けておく範囲（PC の右下と、タッチの配置の左上）。枠は PC の形（PC_GEKIHASU_WIDTH x PC_GEKIHASU_HEIGHT）を
-- この範囲に収まる倍率（gekihasuOsameOf）で出す
local GEKIHASU_WIDTH = 240
local GEKIHASU_HEIGHT = 72
local BATTLE_STATUS_TOP = 8 -- BattleStatusController の TOP
local BATTLE_STATUS_WIDTH = 560 -- BattleStatus.PANEL_WIDTH（BattleStatusController の枠の幅）
local BATTLE_STATUS_HEIGHT = 68 -- BattleStatus.PANEL_HEIGHT（BattleStatusController の枠の高さ）
local MINIMAP_TOP = 84 -- Ui.Minimap の Top
local MINIMAP_SIZE = 200 -- Ui.Minimap の Size
-- HikeiNoticeController の RIGHT（画面の右端から知らせの右端まで。ミニマップの左に、ミニマップとの間をあける）
local NOTICE_RIGHT = SCREEN_MARGIN + MINIMAP_SIZE + HudKankaku.TonariShirase
local NOTICE_WIDTH = 320 -- HikeiNoticeController の WIDTH（知らせ1件の幅の上限）
-- HikeiNoticeController の HEIGHT + 知らせどうしの間（知らせ1件。積む数は HikeiNoticeMax）
local NOTICE_ITEM_HEIGHT = 56 + HudKankaku.Narabi
local NOTICE_TEXT_MIN = 14 -- HikeiNoticeController の知らせの一番小さい文字（Detail の Ui.TextSize.Small）
-- タッチの配置で台詞を置く既定の位置（画面の下端から枠の下端まで。設計の大きさ）。PC の位置（PC_SERIFU_BOTTOM）は、#182 の
-- PM判断 2026-10-22 18:46 で左下の枠の上の操作の案内を消したときに下げた。タッチの配置は案内を出していなかったので前の値のまま
local SERIFU_BOTTOM = 148
local SERIFU_WIDTH = 360 -- SerifuController の TOUCH_WIDTH（タッチの配置での枠の幅）
local SERIFU_HEIGHT = 108 -- SerifuController の TOUCH_HEIGHT（タッチの配置での枠の高さ）
local SERIFU_TEXT_MIN = 13 -- SerifuController の TEXT_SIZE_MIN（長い台詞を縮めて収めるときの一番小さい文字）
-- 台詞を読める下限の倍率で置けないときに、戦闘の画面の倍率へ近づける段階の数
local SERIFU_SHRINK_STEPS = 8
local SHOSAI_WIDTH = 200 -- ShosaiWaku.WIDTH（見ている対象の詳細の幅。ミニマップの一辺と同じ）
-- ShosaiWaku.HEIGHT・HEIGHT_COMPACT・DAN_KAN（詳細の1段の高さ（3行と、2行目を出さない省スペースの形）と、上段と下段の間）。
-- 範囲は2段ぶん（ShosaiWaku.nidanHeightOf。段が空のときも、2行目を出さない段も同じ高さで置く）
local SHOSAI_DAN_HEIGHT = 76
local SHOSAI_DAN_COMPACT_HEIGHT = 56
local SHOSAI_DAN_KAN = HudKankaku.TonariShosai
local SHOSAI_HEIGHT = SHOSAI_DAN_HEIGHT * 2 + SHOSAI_DAN_KAN
local SHOSAI_COMPACT_HEIGHT = SHOSAI_DAN_COMPACT_HEIGHT * 2 + SHOSAI_DAN_KAN
local SHOSAI_TEXT_MIN = 14 -- ShosaiWaku.TEXT_MIN（詳細の字の大きさの下限。字は欄に入れば 16〜20 に上げる）
-- PC でのミニマップと詳細の間（MinimapController の SHOSAI_GAP と同じ値。ほかの部品ともこの幅をあける）
local SHOSAI_GAP = HudKankaku.TonariShosai
local KOTEI_FUDA_WIDTH = 200 -- LabelSentakuController の KOTEI_WIDTH（中にいる拠点の固定札の幅）
local KOTEI_FUDA_HEIGHT = 50 -- LabelSentakuController の KOTEI_HEIGHT（固定札の高さ。2行）
local KOTEI_FUDA_TEXT_MIN = 14 -- 固定札の一番小さい文字（2行目の Ui.TextSize.Small。省スペース版も同じ）
-- LabelSentakuController の KOTEI_COMPACT_WIDTH・KOTEI_COMPACT_HEIGHT（省スペース版の固定札の幅と高さ。2行）
local KOTEI_COMPACT_WIDTH = 132
local KOTEI_COMPACT_HEIGHT = 38
local HOGO_WIDTH = 300 -- HUDController の HOGO_WIDTH（再出撃の保護の表示。左下の枠の上に出す）
local HOGO_HEIGHT = 46 -- HUDController の HOGO_HEIGHT
local HOGO_GAP = HudKankaku.TsumiHogo -- 左下の枠と保護の表示の間（HUDController の HOGO_GAP と同じ値）
-- HUDController が再出撃の保護の間に、左下の HUD の上の台詞を上へ寄せる高さ（HOGO_HEIGHT + HOGO_GAP。Ui.hudLift の値）
local HUD_LIFT = HOGO_HEIGHT + HOGO_GAP
-- タッチの配置でない画面（PC）だけの部品の位置と大きさ（ピクセル）。各コントローラーの定数と同じ値にする（変えたらここも直す）
-- SerifuController の BOTTOM（PC の台詞の、画面の下端から枠の下端まで。左下の体力の枠の上に HudKankaku.TsumiSerifu あける）
local PC_SERIFU_BOTTOM = SCREEN_MARGIN + STATUS_HEIGHT + HudKankaku.TsumiSerifu
local PC_HIKEI_WIDTH = 112 -- HUDController の HIKEI_WIDTH（右下の撃破数の上に、右寄せで並べる秘計の枚）
local PC_HIKEI_HEIGHT = 58 -- HUDController の HIKEI_HEIGHT
local PC_HIKEI_GAP = HudKankaku.Narabi -- 秘計の枚どうしの間（HUDController の HIKEI_GAP と同じ値）
-- 右下の撃破数の直上の連続撃破の帯の高さ（GekihaEnshutsu の RENZOKU_HEIGHT）と、帯の上と下の間（HudKankaku.TonariRenzoku）。
-- 帯は札を出していない間も空けておき、秘計の枚の並びはその上に積む（#182 の PM判断 10/21 20:52。右下の秘計→連続撃破→撃破の
-- 合計を近い一群にする）
local PC_RENZOKU_HEIGHT = 28
local PC_RENZOKU_GAP = HudKankaku.TonariRenzoku
-- 撃破数の枠と秘計の枚の並びの間（HUDController の HIKEI_ABOVE と同じ値。間に連続撃破の帯を挟む）
local PC_HIKEI_ABOVE = PC_RENZOKU_GAP * 2 + PC_RENZOKU_HEIGHT
-- PC の撃破数の枠（GekihaEnshutsu の PC_WAKU_WIDTH・PC_WAKU_HEIGHT と同じ値）
local PC_GEKIHASU_WIDTH = 280
local PC_GEKIHASU_HEIGHT = 96
-- PC でトップバーの空きへ寄せるときの、画面の上端からの余白（#182 の本人の指定 2026-11-07）。
-- 上部の戦況と撃破数の枠の間の幅と、撃破数の枠を縮める下限（これより小さくなる窓では右上に置かず、右下のままにする）
local PC_TOP_YOSE = 6
local PC_GEKIHASU_STATUS_GAP = 10
-- タッチの配置で、上部の戦況をトップバーの空きへ寄せるときの、空きの左右の端（Roblox の操作・ノッチ）からあける幅
-- （実際のピクセル。#182 の PM判断 2026-11-18）
local TOUCH_JOKYO_GAP = 8
local PC_GEKIHASU_SCALE_MIN = 0.65
-- GuiService の値を渡さないとき（テストと、窓の大きさだけの判断）に使うトップバーの高さと、左の Roblox のボタンの右端
local PC_TOPBAR_HEIGHT = 58
local PC_TOPBAR_LEFT = 208
local PC_SERIFU_WIDTH = 440 -- SerifuController の WIDTH（PC の台詞の枠）
local PC_SERIFU_HEIGHT = 96 -- SerifuController の HEIGHT
local PC_NOTICE_MAX = 4 -- HikeiNoticeController の MAX_NOTICES（PC で積む秘計の知らせの数）
-- ちょうど Gap あけて並ぶ部品どうしを、計算の誤差で重なるとみなさないための許し（ピクセル）
local GAP_TOLERANCE = 1e-6

-- 標準のサムスティック（PlayerModule の DynamicThumbstick）を出す範囲。横画面では、左から幅の 4 割、上から高さの 3 分の 1 より下
local THUMBSTICK_WIDTH = 0.4
local THUMBSTICK_TOP = 1 / 3

-- 標準のジャンプボタン（PlayerModule の TouchJump）。画面の短い辺が JUMP_SMALL_SCREEN 以下なら一辺 70、それより大きければ 120
local JUMP_SMALL_SCREEN = 500
local JUMP_SMALL_SIZE = 70
local JUMP_LARGE_SIZE = 120
-- ジャンプボタンの画面（TouchGui）は端末の安全な範囲（ノッチやホームバー）の外まで広がることがあり、
-- こちらの画面より短い辺が長く測られる。短い辺が境目からこの幅の内なら、大きいほうのジャンプボタンの範囲も避ける
local JUMP_SLACK = 40

local function rect(x: number, y: number, width: number, height: number): Rect
	return { x = x, y = y, width = width, height = height }
end

local function rightOf(r: Rect): number
	return r.x + r.width
end

local function bottomOf(r: Rect): number
	return r.y + r.height
end

-- 2つの四角を囲む四角
local function union(a: Rect, b: Rect): Rect
	local x = math.min(a.x, b.x)
	local y = math.min(a.y, b.y)
	return rect(x, y, math.max(rightOf(a), rightOf(b)) - x, math.max(bottomOf(a), bottomOf(b)) - y)
end

-- 2つの四角が重なるか。gap を渡すと、間が gap より狭いときも重なるとみなす（ちょうど gap なら重ならない）
function TouchLayout.overlaps(a: Rect, b: Rect, gap: number?): boolean
	local g = gap or 0
	return a.x < rightOf(b) + g and b.x < rightOf(a) + g and a.y < bottomOf(b) + g and b.y < bottomOf(a) + g
end

-- 実際の画面の大きさから、戦闘の画面を縮める倍率を決める。params を省くと Config.luau の TouchControls 節を使う
function TouchLayout.scaleOf(width: number, height: number, params: Config.TouchControlsSection?): number
	local p = params or Config.TouchControls
	if width <= 0 or height <= 0 then
		return 1
	end
	return math.min(1, width / p.DesignWidth, height / p.DesignHeight)
end

-- 戦闘の画面を倍率 scale で縮めるときの、戦闘中の台詞の枠の倍率（一番小さい文字が読める下限を下回らない倍率）
function TouchLayout.serifuScaleOf(scale: number): number
	return SmallScreen.withReadableFloor(scale, SERIFU_TEXT_MIN)
end

-- 戦闘の画面を倍率 scale で縮めるときの、秘計の知らせの並びの倍率（一番小さい文字が読める下限を下回らない倍率）
function TouchLayout.hikeiNoticeScaleOf(scale: number): number
	return SmallScreen.withReadableFloor(scale, NOTICE_TEXT_MIN)
end

-- 戦闘の画面を倍率 scale で縮めるときの、見ている対象の詳細の倍率（一番小さい文字が読める下限を下回らない倍率）
function TouchLayout.butaiShosaiScaleOf(scale: number): number
	return SmallScreen.withReadableFloor(scale, SHOSAI_TEXT_MIN)
end

-- 戦闘の画面を倍率 scale で縮めるときの、中にいる拠点の固定札の倍率（一番小さい文字が読める下限を下回らない倍率）
function TouchLayout.koteiFudaScaleOf(scale: number): number
	return SmallScreen.withReadableFloor(scale, KOTEI_FUDA_TEXT_MIN)
end

-- 一辺の大きさを決めた標準のジャンプボタンの範囲（実際の画面のピクセル）
local function jumpFor(width: number, height: number, small: boolean): Rect
	local size = if small then JUMP_SMALL_SIZE else JUMP_LARGE_SIZE
	local x = width - (size * 1.5 - 10)
	local y = if small then height - size - 20 else height - size * 1.75
	return rect(x, y, size, size)
end

-- 標準のジャンプボタンの範囲を、画面の大きさから 1 つに決める（PlayerModule の TouchJump の決まりそのまま。実際のピクセル）。
-- 短い辺が JUMP_SMALL_SCREEN 以下なら 70x70 を (幅 - 95, 高さ - 90)、それより大きければ 120x120 を (幅 - 170, 高さ - 210)。
-- jumpOf は境目の近くで大小両方を囲むが、こちらは囲まない（秘計の知らせの候補 E の検査だけが使う。#144）
function TouchLayout.jumpHitotsuOf(width: number, height: number): Rect
	if math.min(width, height) <= JUMP_SMALL_SCREEN then
		return rect(width - 95, height - 90, JUMP_SMALL_SIZE, JUMP_SMALL_SIZE)
	end
	return rect(width - 170, height - 210, JUMP_LARGE_SIZE, JUMP_LARGE_SIZE)
end

-- 標準のジャンプボタンが出る範囲（実際の画面のピクセル）。短い辺が境目に近ければ、大小のどちらも囲む
function TouchLayout.jumpOf(width: number, height: number): Rect
	local shortSide = math.min(width, height)
	local small = shortSide <= JUMP_SMALL_SCREEN
	local result = jumpFor(width, height, small)
	if small and shortSide > JUMP_SMALL_SCREEN - JUMP_SLACK then
		result = union(result, jumpFor(width, height, false))
	end
	return result
end

-- タッチの配置での撃破数（HUD）の範囲（設計の大きさ）。左上の、画面上部の戦況と同じ高さに置く。ほかの部品（秘計の枚・
-- 連続撃破の札・墨帯）はこの範囲を避ける。枠そのものの範囲と倍率は touchGekihasuOf
function TouchLayout.gekihasuOf(params: Config.TouchControlsSection?): Rect
	local p = params or Config.TouchControls
	return rect(p.Margin, BATTLE_STATUS_TOP, GEKIHASU_WIDTH, GEKIHASU_HEIGHT)
end

-- 撃破数の枠（PC の形。PC_GEKIHASU_WIDTH x PC_GEKIHASU_HEIGHT）を、縦横の比を変えずに範囲 r へ収める倍率（1 より大きくしない）。
-- PC の右下とタッチの配置の左上で、同じ式を使う
local function gekihasuOsameOf(r: Rect): number
	return math.min(r.width / PC_GEKIHASU_WIDTH, r.height / PC_GEKIHASU_HEIGHT, 1)
end

-- タブレット（SmallScreen.isTablet）の小さい秘計の枚にするか（#119 の PM判断 2026-10-31）。scale は戦闘の画面の倍率。
-- タブレットで、Config.luau の TouchControls 節の TabletHikeiWidth x TabletHikeiHeight（実際の画面のピクセル）が、通常の枚に
-- 倍率を掛けた大きさ（HikeiWidth x HikeiHeight の scale 倍）より幅も高さも小さいとき。通常の枚がもう小さい画面（倍率が
-- TabletHikeiWidth / HikeiWidth 以下。今の値では 88 / 140 ≈ 0.629 で、高さの 56 / 96 より先に効く）は、通常の枚のまま
function TouchLayout.hikeiChiisaiOf(scale: number, tablet: boolean?, params: Config.TouchControlsSection?): boolean
	if not tablet then
		return false
	end
	local p = params or Config.TouchControls
	return p.TabletHikeiWidth < p.HikeiWidth * scale and p.TabletHikeiHeight < p.HikeiHeight * scale
end

-- タッチの配置での秘計の枚の範囲（設計の大きさ）。左上の撃破数の下に、枚の順に横に並べる
local function hikeiOf(p: Config.TouchControlsSection): { Rect }
	local gekihasu = TouchLayout.gekihasuOf(p)
	local result: { Rect } = {}
	for slot = 1, Hikei.MOCHIKOMI_MAX do
		table.insert(
			result,
			rect(
				p.Margin + (slot - 1) * (p.HikeiWidth + p.Gap),
				bottomOf(gekihasu) + p.Gap,
				p.HikeiWidth,
				p.HikeiHeight
			)
		)
	end
	return result
end

-- タッチの配置での秘計の知らせの並びの範囲（設計の大きさ）。width と height は設計の大きさ、scale は戦闘の画面を
-- 縮める倍率。ミニマップの左（右上の角を固定）から下へ HikeiNoticeMax 件を積む。読める下限で止めた倍率で縮めるので
-- 設計の大きさではほかの部品より大きく、左の秘計の枚に Gap より近づく幅なら、近づかない幅まで狭める
function TouchLayout.hikeiNoticeOf(
	width: number,
	_height: number,
	params: Config.TouchControlsSection?,
	scale: number?
): Rect
	local p = params or Config.TouchControls
	local s = scale or 1
	-- 読める下限で止めた倍率の、ほかの部品の倍率に対する比
	local ratio = TouchLayout.hikeiNoticeScaleOf(s) / s
	local right = width - NOTICE_RIGHT
	local hikei = hikeiOf(p)
	local left = math.max(right - NOTICE_WIDTH * ratio, rightOf(hikei[#hikei]) + p.Gap)
	return rect(left, MINIMAP_TOP, right - left, NOTICE_ITEM_HEIGHT * p.HikeiNoticeMax * ratio)
end

-- Roblox のトップバーの実際の値（Ui.topbar）。height は安全な範囲より上の高さ、left と right は開発者が使ってよい横の範囲
-- （GuiService.TopbarInset の Min.X と Max.X）
export type Topbar = {
	height: number,
	left: number,
	right: number,
}

-- 撃破数の置き場所（PC は pcGekihasuOf、タッチの配置は touchGekihasuOf）。migiue は PC の右上に置けたか（置けなければ右下）、
-- rect は PC では安全な範囲の座標（右上は y が負で、トップバーの空きの中。枠はこの範囲の右上にそろえて置く）、タッチの配置では
-- 設計の大きさ（枠はこの範囲の左上にそろえて置く）、scale は枠（GekihaEnshutsu.PC_WAKU_WIDTH の大きさ）を縮める倍率
export type PcGekihasu = {
	migiue: boolean,
	rect: Rect,
	scale: number,
}

-- クライアントが知っているトップバーの実際の値（Ui が設定する）。無ければ（テストなど）仮の値を使う
local actualTopbar: Topbar? = nil

-- トップバーの実際の値を覚える（Ui が起動時と、トップバーの空きが変わったときに呼ぶ）。値を渡さない呼び出しの既定になる
function TouchLayout.setTopbar(topbar: Topbar?)
	actualTopbar = topbar
end

local function topbarOr(topbar: Topbar?, width: number): Topbar
	return topbar or actualTopbar or { height = PC_TOPBAR_HEIGHT, left = PC_TOPBAR_LEFT, right = width }
end

-- 上部の戦況の枠の上端の y（安全な範囲の座標。#182 の本人の指定 2026-11-07 で上へ寄せる）。枠がトップバーの空きに入る窓は
-- トップバーの空きの中（y が負）、入らなければ今までどおりトップバーの下（BATTLE_STATUS_TOP）
function TouchLayout.pcJokyoYOf(width: number, topbar: Topbar?): number
	local bar = topbarOr(topbar, width)
	local left = (width - BATTLE_STATUS_WIDTH) / 2
	if left - PC_GEKIHASU_STATUS_GAP >= bar.left and left + BATTLE_STATUS_WIDTH <= bar.right then
		return PC_TOP_YOSE - bar.height
	end
	return BATTLE_STATUS_TOP
end

-- タッチの配置（スマホもタブレットも）での、上部の戦況の枠の上端の y（安全な範囲の座標。実際のピクセル）。#182 の PM判断
-- 2026-11-18（本人の「兵数と士気の表示のUIを上の画面のギリギリのとこまで」「目的はスマホ時の視認性」）で、スマホの小さい
-- 画面を寄せた。タブレットも同じ式で寄せる（#221 の PM判断 2026-12-01。PC・スマホとそろえる）。width は安全な範囲の
-- 幅（実際のピクセル）、scale は戦闘の画面を縮める倍率、topbar は狭く見積もったトップバーの値（Ui.touchTopbar）。
-- 縮めた枠が、トップバーの空きに左右とも TOUCH_JOKYO_GAP をあけて入れば、トップバーの空きの中（画面の上端から
-- PC_TOP_YOSE。y は負）。入らないか、トップバーの値が無ければ、今までどおりトップバーの下（BATTLE_STATUS_TOP × scale）。
-- 入れるために枠を縮めない（文字の大きさは変えない）。枠は上へ動くだけなので、今までの範囲を避けている部品とは重ならない
function TouchLayout.touchJokyoYOf(width: number, scale: number, topbar: Topbar?): number
	local shita = BATTLE_STATUS_TOP * scale
	if not topbar or topbar.height <= 0 then
		return shita
	end
	local placed = BATTLE_STATUS_WIDTH * scale
	local left = (width - placed) / 2
	local akiLeft = math.max(topbar.left, 0)
	local akiRight = math.min(topbar.right, width)
	if left - TOUCH_JOKYO_GAP < akiLeft or left + placed + TOUCH_JOKYO_GAP > akiRight then
		return shita
	end
	return math.min(PC_TOP_YOSE - topbar.height, shita)
end

-- タッチの配置での撃破数の枠の置き場所（#221 の PM判断 2026-12-01。見た目は PC の形にそろえ、操作ボタンに掛からないよう
-- 大きさだけ詰める）。左上の空けてある範囲（gekihasuOf）の左上にそろえ、PC の形をその範囲に収まる倍率で置く（PC の右下と
-- 同じ式。範囲の高さで決まり、すぐ下の秘計の枚との間 Gap は変わらない）。rect は枠の範囲（設計の大きさ）、scale は枠
-- （PC_GEKIHASU_WIDTH の大きさ）を設計の大きさへ縮める倍率（実際の画面では、戦闘の画面の倍率も掛かる）。migiue は false
function TouchLayout.touchGekihasuOf(params: Config.TouchControlsSection?): PcGekihasu
	local slot = TouchLayout.gekihasuOf(params)
	local scale = gekihasuOsameOf(slot)
	return {
		migiue = false,
		rect = rect(slot.x, slot.y, PC_GEKIHASU_WIDTH * scale, PC_GEKIHASU_HEIGHT * scale),
		scale = scale,
	}
end

-- PC の撃破数を右上に置けないときの右下の枠の範囲（今までの大きさ。連続撃破の帯と秘計の枚はこの上に積む）
local function pcGekihasuMigishita(width: number, height: number): Rect
	return rect(
		width - SCREEN_MARGIN - GEKIHASU_WIDTH,
		height - SCREEN_MARGIN - GEKIHASU_HEIGHT,
		GEKIHASU_WIDTH,
		GEKIHASU_HEIGHT
	)
end

-- PC の撃破数の置き場所（#182 の本人の指定 2026-11-07 で右上へ）。トップバーの空きの中に、上部の戦況の右へ間をあけて置く。
-- 幅が足りなければ PC_GEKIHASU_SCALE_MIN まで縮め、それでも足りない窓か、トップバーの空きに入らない窓は右下のまま
function TouchLayout.pcGekihasuOf(width: number, height: number, topbar: Topbar?): PcGekihasu
	local bar = topbarOr(topbar, width)
	local right = width - SCREEN_MARGIN
	local available = right - ((width + BATTLE_STATUS_WIDTH) / 2 + PC_GEKIHASU_STATUS_GAP)
	local y = PC_TOP_YOSE - bar.height
	-- 枠の下に連続撃破の帯を置いても、ミニマップの上端との間をあけられる倍率まで（トップバーが低い環境で帯を掛けない）
	local yukaScale = (MINIMAP_TOP - PC_RENZOKU_GAP * 2 - PC_RENZOKU_HEIGHT - y) / PC_GEKIHASU_HEIGHT
	local scale = math.min(available / PC_GEKIHASU_WIDTH, yukaScale, 1)
	local placedWidth = PC_GEKIHASU_WIDTH * scale
	if scale < PC_GEKIHASU_SCALE_MIN or right > bar.right or right - placedWidth < bar.left then
		local migishita = pcGekihasuMigishita(width, height)
		return { migiue = false, rect = migishita, scale = gekihasuOsameOf(migishita) }
	end
	return {
		migiue = true,
		rect = rect(right - placedWidth, y, placedWidth, PC_GEKIHASU_HEIGHT * scale),
		scale = scale,
	}
end

-- PC で撃破数を右上へ移した後の、右下の空いた場所（節目の大見出しの置き場所の基準。pcScreensOf の Gekihasu と同じ形）
function TouchLayout.pcMigishitaOf(width: number, height: number): Rect
	return pcGekihasuMigishita(width, height)
end

-- タッチの配置でない画面（PC）の、戦闘の画面の部品の範囲（安全な範囲のピクセル。縮めない）。hikeiCount は右下に出している
-- 秘計の枚の数（持ち込みの数。0 なら並びを出さないので Hikei を入れない）。秘計の知らせは出ていないときも、出たときの範囲
-- （積める件数のすべて）を返す。撃破数の直下（右下に置く窓は直上）の連続撃破の帯（Renzoku）も、札を出していないときも空けた
-- 範囲を返す。再出撃の保護の間（最大3秒）に左下の HUD の上の台詞を上へ寄せる高さ（Ui.hudLift）は見ない。
-- topbar は Roblox のトップバーの実際の値（省くと PC_TOPBAR_HEIGHT の仮の値）
function TouchLayout.pcScreensOf(width: number, height: number, hikeiCount: number, topbar: Topbar?): { [string]: Rect }
	local status = rect(SCREEN_MARGIN, height - SCREEN_MARGIN - STATUS_HEIGHT, STATUS_WIDTH, STATUS_HEIGHT)
	local pcGekihasu = TouchLayout.pcGekihasuOf(width, height, topbar)
	local gekihasu = pcGekihasu.rect
	local renzokuY = if pcGekihasu.migiue
		then bottomOf(gekihasu) + PC_RENZOKU_GAP
		else gekihasu.y - PC_RENZOKU_GAP - PC_RENZOKU_HEIGHT
	local screens: { [string]: Rect } = {
		Status = status,
		Serifu = rect(SCREEN_MARGIN, height - PC_SERIFU_BOTTOM - PC_SERIFU_HEIGHT, PC_SERIFU_WIDTH, PC_SERIFU_HEIGHT),
		Gekihasu = gekihasu,
		Renzoku = rect(gekihasu.x, renzokuY, gekihasu.width, PC_RENZOKU_HEIGHT),
		BattleStatus = rect(
			(width - BATTLE_STATUS_WIDTH) / 2,
			TouchLayout.pcJokyoYOf(width, topbar),
			BATTLE_STATUS_WIDTH,
			BATTLE_STATUS_HEIGHT
		),
		Minimap = rect(width - SCREEN_MARGIN - MINIMAP_SIZE, MINIMAP_TOP, MINIMAP_SIZE, MINIMAP_SIZE),
		HikeiNotice = rect(
			width - NOTICE_RIGHT - NOTICE_WIDTH,
			MINIMAP_TOP,
			NOTICE_WIDTH,
			NOTICE_ITEM_HEIGHT * PC_NOTICE_MAX
		),
	}
	local count = math.clamp(math.floor(hikeiCount), 0, Hikei.MOCHIKOMI_MAX)
	if count > 0 then
		local rowWidth = count * PC_HIKEI_WIDTH + (count - 1) * PC_HIKEI_GAP
		-- 撃破数を右上へ移した窓は画面の下の余白にそろえ、右下に置く窓は撃破の表示と連続撃破の帯の上に積む
		screens.Hikei = rect(
			width - SCREEN_MARGIN - rowWidth,
			if pcGekihasu.migiue
				then height - SCREEN_MARGIN - PC_HIKEI_HEIGHT
				else gekihasu.y - PC_HIKEI_ABOVE - PC_HIKEI_HEIGHT,
			rowWidth,
			PC_HIKEI_HEIGHT
		)
	end
	return screens
end

-- タッチの配置でない画面（PC）での、見ている対象の詳細（2段）の候補（安全な範囲のピクセル。通常の2段、省スペースの2段の順）。
-- width と height は安全な範囲の実際の大きさ、hikeiCount は右下に出している秘計の枚の数。ミニマップの下に SHOSAI_GAP あけて
-- 縮めずに置き、画面の下の余白に収まり、ほかの PC の部品（pcScreensOf）と SHOSAI_GAP 以上あけられる形だけを候補にする。
-- 画面に使わなくなった節目の大見出しの定位置は空けない（#182 の PM判断 2026-10-28 09:45。前は通常の2段をその定位置と
-- 間をあけられる窓だけの候補にした）
local function pcShosaiKohoOf(width: number, height: number, hikeiCount: number): { { rect: Rect, compact: boolean } }
	local screens = TouchLayout.pcScreensOf(width, height, hikeiCount)
	local koho: { { rect: Rect, compact: boolean } } = {}
	for _, compact in { false, true } do
		local candidate = rect(
			width - SCREEN_MARGIN - SHOSAI_WIDTH,
			MINIMAP_TOP + MINIMAP_SIZE + SHOSAI_GAP,
			SHOSAI_WIDTH,
			if compact then SHOSAI_COMPACT_HEIGHT else SHOSAI_HEIGHT
		)
		local fits = candidate.x >= SCREEN_MARGIN and bottomOf(candidate) <= height - SCREEN_MARGIN
		for _, screen in screens do
			-- ミニマップとはちょうど SHOSAI_GAP あけて並ぶ。計算の誤差で重なるとみなさないよう、わずかに狭く測る
			if fits and TouchLayout.overlaps(candidate, screen, SHOSAI_GAP - GAP_TOLERANCE) then
				fits = false
			end
		end
		if fits then
			table.insert(koho, { rect = candidate, compact = compact })
		end
	end
	return koho
end

-- 再出撃の保護の表示の範囲。左下の体力と奥義ゲージの枠（status）の上に、HOGO_GAP あけて出す
local function hogoOf(status: Rect): Rect
	return rect(status.x, status.y - HOGO_GAP - HOGO_HEIGHT, HOGO_WIDTH, HOGO_HEIGHT)
end

-- r を高さ lift だけ上へ寄せた範囲
local function lifted(r: Rect, lift: number): Rect
	return rect(r.x, r.y - lift, r.width, r.height)
end

-- 中にいる拠点の固定札が、ほかの部品のほかに避ける範囲（設計の大きさ。compute の固定札の決まりと同じ）: 再出撃の保護の間に
-- 上へ寄せた台詞と、保護の表示。比較用の不足の計算（HikeiNoticeFuda）が読む
function TouchLayout.koteiHogoOf(layout: Layout): { Rect }
	local status = TouchLayout.screensOf(layout.width, layout.height, nil, layout.scale).Status
	return { lifted(layout.serifu, HUD_LIFT), hogoOf(status) }
end

-- 中にいる拠点の固定札の置き場所の候補（試す順）。width と height は画面の大きさ、cardWidth と cardHeight は固定札の大きさ、
-- margin は画面の端からの余白、gap は戦況との間。戦況の真下は戦況から gap あけ、戦況の右は戦況と上端をそろえ、
-- 下の段の真ん中は画面の下の余白の上に置く
function TouchLayout.koteiFudaCandidatesOf(
	width: number,
	height: number,
	cardWidth: number,
	cardHeight: number,
	margin: number,
	gap: number
): { KoteiFudaCandidate }
	local battle = rect((width - BATTLE_STATUS_WIDTH) / 2, BATTLE_STATUS_TOP, BATTLE_STATUS_WIDTH, BATTLE_STATUS_HEIGHT)
	local below = bottomOf(battle) + gap
	local center = (width - cardWidth) / 2
	return {
		{ basho = "BelowStatus", rect = rect(center, below, cardWidth, cardHeight) },
		{ basho = "BelowStatusLeft", rect = rect(battle.x, below, cardWidth, cardHeight) },
		{ basho = "TopRight", rect = rect(width - margin - cardWidth, battle.y, cardWidth, cardHeight) },
		{ basho = "TopLeft", rect = rect(margin, below, cardWidth, cardHeight) },
		{ basho = "BottomCenter", rect = rect(center, height - margin - cardHeight, cardWidth, cardHeight) },
	}
end

-- 中にいる拠点の固定札を置く位置を、候補の順に試して決める。width と height は画面の大きさ、cardWidth と cardHeight は
-- 固定札の大きさ、margin は画面の端からの余白、gap はほかの部品との間。画面の端から margin の内に収まり、obstacles と
-- gap 以上あけられる最初の候補の範囲と名前を返す。定位置に無ければ部品の縁の座標で探す。fallbackMargin はその探索だけの
-- 画面端の余白。空き領域が無ければ nil（その画面では固定札を出さない）。探索は画面の大きさや配置が変わるときだけ行う。
local function koteiFudaSlot(
	width: number,
	height: number,
	cardWidth: number,
	cardHeight: number,
	margin: number,
	gap: number,
	obstacles: { Rect },
	fallbackMargin: number?
): (Rect?, KoteiFudaBasho?)
	local function fits(r: Rect, edge: number): boolean
		if r.x < edge or r.y < 0 or rightOf(r) > width - edge or bottomOf(r) > height - edge then
			return false
		end
		for _, obstacle in obstacles do
			-- 戦況とはちょうど gap あけて並ぶ。計算の誤差で重なるとみなさないよう、わずかに狭く測る
			if TouchLayout.overlaps(r, obstacle, gap - GAP_TOLERANCE) then
				return false
			end
		end
		return true
	end
	for _, candidate in TouchLayout.koteiFudaCandidatesOf(width, height, cardWidth, cardHeight, margin, gap) do
		if fits(candidate.rect, margin) then
			return candidate.rect, candidate.basho
		end
	end

	-- 定位置が埋まっていても、部品の縁に沿う空き領域を探す。文字や既存部品は縮めない。
	-- 座標を並べ替え、同じ画面では障害物の列挙順によらず同じ位置を選ぶ。
	local edge = fallbackMargin or margin
	local xs, ys = { edge, width - edge - cardWidth }, { BATTLE_STATUS_TOP, height - edge - cardHeight }
	for _, obstacle in obstacles do
		table.insert(xs, obstacle.x - gap - cardWidth)
		table.insert(xs, rightOf(obstacle) + gap)
		table.insert(ys, obstacle.y - gap - cardHeight)
		table.insert(ys, bottomOf(obstacle) + gap)
	end
	table.sort(xs)
	table.sort(ys)
	local previousY: number? = nil
	for _, y in ys do
		if y == previousY then
			continue
		end
		previousY = y
		local previousX: number? = nil
		for _, x in xs do
			if x == previousX then
				continue
			end
			previousX = x
			local candidate = rect(x, y, cardWidth, cardHeight)
			if fits(candidate, edge) then
				return candidate, "FreeSpace"
			end
		end
	end
	return nil, nil
end

-- PC の窓で、見ている味方部隊の詳細の範囲 shosai（出さなければ nil）を避けたときの、中にいる拠点の固定札の範囲・候補の名前・
-- 省スペース版か。up は再出撃の保護の間に寄せる高さ、sumaho はスマホの小さい画面か（pcKoteiFudaOf）
local function pcKoteiFor(
	width: number,
	height: number,
	hikeiCount: number,
	up: number,
	sumaho: boolean?,
	shosai: Rect?
): (Rect?, KoteiFudaBasho?, boolean)
	local screens = TouchLayout.pcScreensOf(width, height, hikeiCount)
	local obstacles: { Rect } = {}
	for _, screen in screens do
		table.insert(obstacles, screen)
	end
	if up > 0 then
		table.insert(obstacles, lifted(screens.Serifu, up))
		table.insert(obstacles, hogoOf(screens.Status))
	end
	if shosai then
		table.insert(obstacles, shosai)
	end
	local gap = Config.LabelSentaku.KoteiGap
	local margin = Config.SmallScreen.Margin
	if not sumaho then
		local card, basho =
			koteiFudaSlot(width, height, KOTEI_FUDA_WIDTH, KOTEI_FUDA_HEIGHT, SCREEN_MARGIN, gap, obstacles, margin)
		if card then
			return card, basho, false
		end
	end
	local card, basho =
		koteiFudaSlot(width, height, KOTEI_COMPACT_WIDTH, KOTEI_COMPACT_HEIGHT, SCREEN_MARGIN, gap, obstacles, margin)
	return card, basho, card ~= nil
end

-- タッチの配置でない画面（PC）での、見ている対象の詳細（2段）の範囲（安全な範囲のピクセル）と、省スペースの2段にしたか。
-- width と height は安全な範囲の実際の大きさ、hikeiCount は右下に出している秘計の枚の数。候補（pcShosaiKohoOf）の最初の形
-- （通常の2段を先）にし、置ける形が無ければ nil（出さない）。ただしタッチの配置（compute）と同じく、通常の2段で中にいる拠点の
-- 固定札が通常の形で置けなくなり、省スペースの2段なら置けるなら（置けなくなるなら、省スペース版でも置けるなら）、省スペースの
-- 2段にする（#180 の固定札の形を、詳細の2段で落とさない。固定札は再出撃の保護の間に寄せる高さ HUD_LIFT で測る）。
-- sumaho（SmallScreen.isSumaho。スマホにゲームパッドをつないで PC の配置になったとき）か tablet（SmallScreen.isTablet。
-- タブレットにゲームパッドをつないだとき。#119 の PM判断 2026-10-31）なら、置けても nil
function TouchLayout.pcButaiShosaiOf(
	width: number,
	height: number,
	hikeiCount: number,
	sumaho: boolean?,
	tablet: boolean?
): (Rect?, boolean)
	if sumaho or tablet then
		return nil, false
	end
	local koho = pcShosaiKohoOf(width, height, hikeiCount)
	local chosen = koho[1]
	local other = koho[2]
	if chosen and other then
		local kotei, _, koteiCompact = pcKoteiFor(width, height, hikeiCount, HUD_LIFT, false, chosen.rect)
		if kotei == nil or koteiCompact then
			local otherKotei, _, otherCompact = pcKoteiFor(width, height, hikeiCount, HUD_LIFT, false, other.rect)
			if otherKotei and (kotei == nil or not otherCompact) then
				chosen = other
			end
		end
	end
	if chosen then
		return chosen.rect, chosen.compact
	end
	return nil, false
end

-- タッチの配置でない画面（PC）での、中にいる拠点の固定札の範囲と候補の名前（安全な範囲のピクセル）。width と height は
-- 安全な範囲の実際の大きさ、hikeiCount は右下に出している秘計の枚の数。固定札は縮めずに置き、PC の部品（pcScreensOf）・
-- 再出撃の保護の間に上へ寄せた台詞・保護の表示・見ている味方部隊の詳細（置ける窓だけ。pcButaiShosaiOf）と、Config.luau の
-- LabelSentaku 節の KoteiGap 以上あけられる最初の候補を選ぶ。lift は保護の間に寄せる高さで、省くと HUDController の値
-- （0 なら保護を出さない画面として測る。確かめる用）。通常の固定札をどこにも置けなければ、省スペース版の固定札を同じ順で
-- 試す。3つ目の返り値は省スペース版を置いたか。どちらも置けなければ nil。sumaho（スマホの小さい画面。スマホにゲームパッドを
-- つないで PC の配置になったとき）なら、出さない詳細を避けず、通常の固定札を試さずに省スペース版だけを置く（#119 の PM判断
-- 2026-10-24 15:45。空いた場所を大きい札で埋めない）。タブレット（詳細を出さない）は渡さず、詳細を出す画面と同じに置く
-- （出さない詳細の範囲も避ける。#119 の PM判断 2026-10-31）
function TouchLayout.pcKoteiFudaOf(
	width: number,
	height: number,
	hikeiCount: number,
	lift: number?,
	sumaho: boolean?
): (Rect?, KoteiFudaBasho?, boolean)
	local shosai = TouchLayout.pcButaiShosaiOf(width, height, hikeiCount, sumaho)
	return pcKoteiFor(width, height, hikeiCount, lift or HUD_LIFT, sumaho, shosai)
end

-- タッチの配置での、ほかの戦闘の画面の部品の範囲（設計の大きさ）。width と height は設計の大きさ、
-- scale は戦闘の画面を縮める倍率（省くと 1）。秘計の知らせは出ていないときも、出たときの範囲（積める件数のすべて）を返す。
-- 台詞はボタンを置いてから置くので含めない（compute の serifu）。HUD の秘計の枚は、タッチの配置では隠すか（操作ボタンを
-- 出している間）、操作ボタンの秘計の枚の範囲（compute の hikei）に収めるので含めない
function TouchLayout.screensOf(
	width: number,
	height: number,
	params: Config.TouchControlsSection?,
	scale: number?
): { [string]: Rect }
	return {
		Status = rect(SCREEN_MARGIN, height - SCREEN_MARGIN - STATUS_HEIGHT, STATUS_WIDTH, STATUS_HEIGHT),
		Gekihasu = TouchLayout.gekihasuOf(params),
		BattleStatus = rect(
			(width - BATTLE_STATUS_WIDTH) / 2,
			BATTLE_STATUS_TOP,
			BATTLE_STATUS_WIDTH,
			BATTLE_STATUS_HEIGHT
		),
		Minimap = rect(width - SCREEN_MARGIN - MINIMAP_SIZE, MINIMAP_TOP, MINIMAP_SIZE, MINIMAP_SIZE),
		HikeiNotice = TouchLayout.hikeiNoticeOf(width, height, params, scale),
	}
end

-- 標準のサムスティックを出す範囲（設計の大きさ）
function TouchLayout.thumbstickOf(width: number, height: number): Rect
	return rect(0, height * THUMBSTICK_TOP, width * THUMBSTICK_WIDTH, height * (1 - THUMBSTICK_TOP))
end

-- 横の範囲が x から x + w で高さ h の四角を、上端 minY から下端 maxY の間に、obstacles と gap 以上あけて置けるときの上端のうち、
-- preferred に一番近いもの。置けなければ nil
local function verticalSlot(
	obstacles: { Rect },
	x: number,
	w: number,
	h: number,
	preferred: number,
	minY: number,
	maxY: number,
	gap: number
): number?
	-- 横の範囲に掛かる部品が塞ぐ縦の範囲（間隔を含める）
	local blocked: { { number } } = {}
	for _, obstacle in obstacles do
		if obstacle.x < x + w + gap and x < rightOf(obstacle) + gap then
			table.insert(blocked, { obstacle.y - gap, bottomOf(obstacle) + gap })
		end
	end
	table.sort(blocked, function(a, b)
		return a[1] < b[1]
	end)
	local best: number? = nil
	-- 空いている縦の範囲 [from, to] に置けるなら、preferred に一番近い上端を候補にする
	local function consider(from: number, to: number)
		if to - from < h then
			return
		end
		local y = math.clamp(preferred, from, to - h)
		if best == nil or math.abs(y - preferred) < math.abs(best - preferred) then
			best = y
		end
	end
	local cursor = minY
	for _, range in blocked do
		if range[1] > cursor then
			consider(cursor, math.min(range[1], maxY))
		end
		cursor = math.max(cursor, range[2])
	end
	consider(cursor, maxY)
	return best
end

-- 実際の画面の大きさ（realWidth x realHeight）から、タッチの配置を決める。params を省くと Config.luau の TouchControls 節を使う。
-- sumaho（SmallScreen.isSumaho。スマホの小さい画面）なら、見ている対象の詳細（2段）を置かない（butaiShosai を nil にし、
-- 固定札は詳細の無い画面として、省スペース版だけを置く）。tablet（SmallScreen.isTablet。タブレット）なら、詳細の2段を置かず
-- （固定札は詳細を出す画面と同じに置く）、秘計の枚を小さい枚にする（hikeiChiisaiOf。#119 の PM判断 2026-10-31）。
-- 右下の操作ボタンもジャンプごと詰める（tabletBotan。#144 の PM判断 2026-11-01 17:00）。
-- どちらも渡したときはスマホの小さい画面にする
function TouchLayout.compute(
	realWidth: number,
	realHeight: number,
	params: Config.TouchControlsSection?,
	sumaho: boolean?,
	tablet: boolean?,
	koteiHikaku: KoteiHikaku?
): Layout
	local p = table.clone(params or Config.TouchControls)
	local scale = TouchLayout.scaleOf(realWidth, realHeight, p)
	-- 安全な範囲が低い端末でも、縮めた後のボタンを押せる大きさに保つ。
	-- UDim の Offset は整数なので切り上げ、実際の表示でも下限を割らないようにする。
	local minButton = math.ceil(Config.SmallScreen.MinTouchSize / scale)
	p.AttackSize = math.max(p.AttackSize, minButton)
	p.ChargeKogekiSize = math.max(p.ChargeKogekiSize, minButton)
	p.GuardSize = math.max(p.GuardSize, minButton)
	p.OugiSize = math.max(p.OugiSize, minButton)
	p.HikeiWidth = math.max(p.HikeiWidth, minButton)
	p.HikeiHeight = math.max(p.HikeiHeight, minButton)
	-- タブレットの小さい秘計の枚は、実際の画面のピクセルの大きさを縮める前の大きさに直して並べる。押せる大きさは
	-- TabletHikeiWidth・TabletHikeiHeight が下回らない（TouchLayout.spec）。秘計の知らせの幅とほかの部品が避ける範囲もこの大きさで決める
	local tabletOnly = tablet == true and not sumaho
	local hikeiChiisai = TouchLayout.hikeiChiisaiOf(scale, tabletOnly, p)
	if hikeiChiisai then
		p.HikeiWidth = p.TabletHikeiWidth / scale
		p.HikeiHeight = p.TabletHikeiHeight / scale
	end
	local width, height = realWidth / scale, realHeight / scale
	local realJump = TouchLayout.jumpOf(realWidth, realHeight)
	local jump = rect(realJump.x / scale, realJump.y / scale, realJump.width / scale, realJump.height / scale)
	local gap = p.Gap
	-- 右下の操作ボタンどうしの間。タブレットの詰めたボタンは、実際の画面のピクセルの大きさを縮める前の大きさに直して並べ、
	-- ジャンプボタンの中心の高さを通常攻撃の中心にそろえる
	local botanGap = gap
	if tabletOnly then
		botanGap = p.TabletBotanGap / scale
		p.AttackSize = p.TabletAttackSize / scale
		p.ChargeKogekiSize = p.TabletChargeKogekiSize / scale
		p.GuardSize = p.TabletGuardSize / scale
		p.OugiSize = p.TabletOugiSize / scale
		local jumpSize = p.TabletJumpSize / scale
		local center = height - p.Margin - p.AttackSize / 2
		jump = rect(width - p.Margin - jumpSize, center - jumpSize / 2, jumpSize, jumpSize)
	end
	-- 詰めたボタンの大きさは実際の画面のピクセルを倍率で割った値なので、右の余白と下の余白に付けた端を計算の誤差ではみ出すと
	-- みなさない。タブレットでない画面の判定は変えない
	local edgeTolerance = if tabletOnly then GAP_TOLERANCE else 0

	-- ほかの戦闘の画面の部品。上の段を通常攻撃の上に置くときは、上の段の横の範囲にある部品の下に入れる
	local screenMap = TouchLayout.screensOf(width, height, p, scale)
	local screens: { Rect } = {}
	for _, screen in screenMap do
		table.insert(screens, screen)
	end
	-- 避ける範囲。ジャンプボタンは左上から画面の右下の角まで
	local jumpArea = rect(jump.x, jump.y, width - jump.x, height - jump.y)
	local obstacles: { Rect } = table.clone(screens)
	table.insert(obstacles, jumpArea)
	local thumbstick = TouchLayout.thumbstickOf(width, height)
	table.insert(obstacles, thumbstick)

	local function fits(r: Rect, hikeiCard: boolean?): boolean
		if
			r.x < p.Margin
			or r.y < 0
			or rightOf(r) > width - p.Margin + edgeTolerance
			or bottomOf(r) > height - p.Margin + edgeTolerance
		then
			return false
		end
		for _, obstacle in obstacles do
			-- 秘計の列は移動操作の領域の上に置く。低い画面では見えない境界への余白だけを詰め、領域自体は侵さない。
			-- ジャンプボタンは右下の操作ボタンのまとまりの1つ（タブレットで間が詰まる）
			local spacing = if hikeiCard and obstacle == thumbstick
				then 0
				elseif obstacle == jumpArea then botanGap
				else gap
			if TouchLayout.overlaps(r, obstacle, spacing - GAP_TOLERANCE) then
				return false
			end
		end
		return true
	end

	-- 下の段。通常攻撃の上端を y にしてジャンプボタンの左に置き、チャージ攻撃をその左に、中心の高さをそろえて置く
	local function lowerRow(y: number): (Rect, Rect)
		local attack = rect(jump.x - botanGap - p.AttackSize, y, p.AttackSize, p.AttackSize)
		local charge = rect(
			attack.x - botanGap - p.ChargeKogekiSize,
			y + (p.AttackSize - p.ChargeKogekiSize) / 2,
			p.ChargeKogekiSize,
			p.ChargeKogekiSize
		)
		return attack, charge
	end
	-- 上の段。ガードは通常攻撃のすぐ上に置く（ガードを押したまま、別の指でチャージ攻撃へ届く。#144 の PM判断 2026-11-12）。
	-- migi なら、ガードの横の中心を通常攻撃にそろえ、奥義を右の余白に付けて置く（ジャンプボタンの上。ガードからチャージ攻撃への
	-- 指の道から離す）。そうでなければ、ガードの右端を通常攻撃の右端にそろえ、奥義をその左に置く
	local function upperRow(attack: Rect, migi: boolean): (Rect, Rect)
		local guardX = if migi then attack.x + (p.AttackSize - p.GuardSize) / 2 else rightOf(attack) - p.GuardSize
		local guard = rect(guardX, attack.y - botanGap - p.GuardSize, p.GuardSize, p.GuardSize)
		local ougiX = if migi then width - p.Margin - p.OugiSize else guard.x - botanGap - p.OugiSize
		local ougi = rect(ougiX, bottomOf(guard) - p.OugiSize, p.OugiSize, p.OugiSize)
		return guard, ougi
	end

	-- 通常攻撃の上端の下限（下の余白に収まる一番下）
	local lowest = height - p.Margin - p.AttackSize
	-- タブレットは通常攻撃の下端を下の余白に付ける（詰めたジャンプボタンの上端にはそろえない）
	local attack, charge = lowerRow(if tabletOnly then lowest else math.min(jump.y, lowest))
	local guard, ougi = upperRow(attack, true)
	if not tabletOnly and not (fits(guard) and fits(ougi)) then
		-- 奥義がジャンプボタンの上に入らないときは、上の段を通常攻撃の上に右端をそろえて置く（ガードが右、奥義が左。前と同じ）。
		-- 上の段の横の範囲で一番下にある部品の下に入るまで、下の段を下げる
		local rowRight = jump.x - gap
		local rowLeft = rowRight - p.GuardSize - gap - p.OugiSize
		local above = 0
		for _, screen in screens do
			if screen.y < attack.y and screen.x < rowRight + gap and rowLeft < rightOf(screen) + gap then
				above = math.max(above, bottomOf(screen))
			end
		end
		local rowHeight = math.max(p.GuardSize, p.OugiSize)
		attack, charge = lowerRow(math.min(math.max(attack.y, above + gap + rowHeight + gap), lowest))
		guard, ougi = upperRow(attack, false)
	end

	local hikei = hikeiOf(p)
	local placed = { attack, charge, guard, ougi }
	for _, r in hikei do
		table.insert(placed, r)
	end
	local ok = true
	for index, r in placed do
		if not fits(r, index > 4) then
			ok = false
		end
		for other = index + 1, #placed do
			-- 秘計の枚どうしはちょうど Gap あけて並ぶ。タブレットの小さい枚は設計の大きさが整数でないので、計算の誤差で
			-- 重なるとみなさないよう、わずかに狭く測る。右下の操作ボタンどうしは、タブレットで間が詰まる
			local spacing = if other <= 4 then botanGap else gap
			if TouchLayout.overlaps(r, placed[other], spacing - GAP_TOLERANCE) then
				ok = false
			end
		end
	end

	-- 台詞。既定の位置は左下の HUD の上。ボタン・ジャンプボタン・ほかの部品と重ならない高さのうち、既定の位置に一番近い高さに置く。
	-- 読める下限で止めた倍率ではどこにも置けない画面（スマホより正方形に近い、小さい画面）では、置けるまで倍率を
	-- 戦闘の画面の倍率へ近づける
	local serifuObstacles: { Rect } = table.clone(screens)
	table.insert(serifuObstacles, jumpArea)
	for _, r in placed do
		table.insert(serifuObstacles, r)
	end
	local readable = TouchLayout.serifuScaleOf(scale)
	local serifu: Rect? = nil
	local serifuScale = scale
	for step = 0, SERIFU_SHRINK_STEPS do
		local candidate = readable + (scale - readable) * step / SERIFU_SHRINK_STEPS
		local serifuWidth = SERIFU_WIDTH * candidate / scale
		local serifuHeight = SERIFU_HEIGHT * candidate / scale
		local preferred = height - SERIFU_BOTTOM - serifuHeight
		local y = verticalSlot(serifuObstacles, SCREEN_MARGIN, serifuWidth, serifuHeight, preferred, 0, height, gap)
		if y and SCREEN_MARGIN + serifuWidth <= width then
			serifu = rect(SCREEN_MARGIN, y, serifuWidth, serifuHeight)
			serifuScale = candidate
			break
		end
	end
	if not serifu then
		ok = false
	end
	local serifuRect = serifu
		or rect(SCREEN_MARGIN, height - SERIFU_BOTTOM - SERIFU_HEIGHT, SERIFU_WIDTH, SERIFU_HEIGHT)

	local noticeScale = TouchLayout.hikeiNoticeScaleOf(scale)
	local notice = TouchLayout.hikeiNoticeOf(width, height, p, scale)

	-- 見ている対象の詳細（2段）。右端をミニマップの左（秘計の知らせの並びの右端）にそろえ、秘計の知らせの並びの下に、
	-- 読める下限で止めた倍率で置く。通常の2段と省スペースの2段のうち、ボタン・ジャンプボタン・台詞・ほかの部品と Gap 以上
	-- あけられるものを候補にし、どちらも置けなければ出さない（読めない大きさまでは縮めない。ボタンの配置も変えない）。
	-- スマホの小さい画面では候補を作らない（#119 の PM判断 2026-10-24 13:41）
	local shosaiScale = TouchLayout.butaiShosaiScaleOf(scale)
	local shosaiWidth = SHOSAI_WIDTH * shosaiScale / scale
	local shosaiObstacles: { Rect } = table.clone(serifuObstacles)
	table.insert(shosaiObstacles, serifuRect)
	local shosaiKoho: { { rect: Rect, compact: boolean } } = {}
	local katachi: { boolean } = if sumaho then {} else { false, true }
	for _, compact in katachi do
		local candidate = rect(
			width - NOTICE_RIGHT - shosaiWidth,
			bottomOf(notice) + gap,
			shosaiWidth,
			(if compact then SHOSAI_COMPACT_HEIGHT else SHOSAI_HEIGHT) * shosaiScale / scale
		)
		local shosaiFits = candidate.x >= p.Margin and bottomOf(candidate) <= height - p.Margin
		for _, obstacle in shosaiObstacles do
			-- ミニマップと奥義のボタンとは、ちょうど Gap あけて並ぶ。計算の誤差で重なるとみなさないよう、わずかに狭く測る
			if TouchLayout.overlaps(candidate, obstacle, gap - GAP_TOLERANCE) then
				shosaiFits = false
			end
		end
		if shosaiFits then
			table.insert(shosaiKoho, { rect = candidate, compact = compact })
		end
	end

	-- 中にいる拠点の固定札。読める下限で止めた倍率で、ボタン・ジャンプボタン・台詞（再出撃の保護の間に上へ寄せた位置も）・
	-- 保護の表示・ほかの部品・詳細・サムスティックの範囲と Gap 以上あけて置ける最初の候補に置く。置けなければ出さない
	-- （読めない大きさまでは縮めない。ボタンの配置も変えない）。サムスティックの範囲は、通常の固定札も省スペース版も避ける
	-- （移動の指で隠れず、移動の操作の場所を狭めないように。#180 の PM判断 10/20 朝）。スマホの小さい画面では、通常の固定札を
	-- 試さずに省スペース版だけを置く（#119 の PM判断 2026-10-24 15:45。消した詳細の2段の空きを、大きい札で埋めない）。
	-- 詳細の範囲 shosaiRect を避けたときの、固定札の範囲・候補の名前・省スペース版か
	local koteiScale = TouchLayout.koteiFudaScaleOf(scale)
	local function koteiFor(shosaiRect: Rect?): (Rect?, KoteiFudaBasho?, boolean)
		local koteiObstacles: { Rect } = table.clone(shosaiObstacles)
		if koteiHikaku then
			if koteiHikaku.shiraseNozoku then
				local at = table.find(koteiObstacles, screenMap.HikeiNotice)
				if at then
					table.remove(koteiObstacles, at)
				end
			end
			for _, each in koteiHikaku.sakeru or {} do
				table.insert(koteiObstacles, each)
			end
		end
		table.insert(koteiObstacles, lifted(serifuRect, HUD_LIFT))
		table.insert(koteiObstacles, hogoOf(screenMap.Status))
		if shosaiRect then
			table.insert(koteiObstacles, shosaiRect)
		end
		table.insert(koteiObstacles, thumbstick)
		if not sumaho then
			local card, basho = koteiFudaSlot(
				width,
				height,
				KOTEI_FUDA_WIDTH * koteiScale / scale,
				KOTEI_FUDA_HEIGHT * koteiScale / scale,
				p.Margin,
				gap,
				koteiObstacles
			)
			if card then
				return card, basho, false
			end
		end
		-- 通常の固定札を置けない画面とスマホの小さい画面では、同じ倍率の省スペース版を、同じ部品と余白で試す
		local card, basho = koteiFudaSlot(
			width,
			height,
			KOTEI_COMPACT_WIDTH * koteiScale / scale,
			KOTEI_COMPACT_HEIGHT * koteiScale / scale,
			p.Margin,
			gap,
			koteiObstacles
		)
		return card, basho, card ~= nil
	end

	-- 詳細は置ける最初の形（通常の2段を先）にする。ただし通常の2段で固定札が通常の形で置けなくなり、省スペースの2段なら
	-- 置けるなら（置けなくなるなら、省スペース版でも置けるなら）、省スペースの2段にする
	local chosen = shosaiKoho[1]
	local kotei, koteiBasho, koteiCompact = koteiFor(if chosen then chosen.rect else nil)
	local other = shosaiKoho[2]
	if chosen and other and (kotei == nil or koteiCompact) then
		local otherKotei, otherBasho, otherCompact = koteiFor(other.rect)
		if otherKotei and (kotei == nil or not otherCompact) then
			chosen = other
			kotei, koteiBasho, koteiCompact = otherKotei, otherBasho, otherCompact
		end
	end
	local shosai = if chosen then chosen.rect else nil
	local shosaiCompact = if chosen then chosen.compact else false
	-- タブレットでは、詳細の2段を置ける画面でも出さない（#119 の PM判断 2026-10-31）。固定札は上で、詳細を出す画面と同じに
	-- 置いた（通常の固定札を先に試し、出さない詳細の範囲も避ける。消した詳細の空白を別の札で埋めない）
	if tabletOnly then
		shosai = nil
		shosaiCompact = false
	end

	return {
		scale = scale,
		width = width,
		height = height,
		jump = jump,
		tabletBotan = tabletOnly,
		attack = attack,
		chargeKogeki = charge,
		guard = guard,
		ougi = ougi,
		hikei = hikei,
		serifu = serifuRect,
		serifuScale = serifuScale,
		hikeiNotice = notice,
		hikeiNoticeScale = noticeScale,
		hikeiNoticeWidth = notice.width * scale / noticeScale,
		butaiShosai = shosai,
		butaiShosaiScale = shosaiScale,
		butaiShosaiCompact = shosaiCompact,
		koteiFuda = kotei,
		koteiFudaBasho = koteiBasho,
		koteiFudaScale = koteiScale,
		koteiFudaCompact = koteiCompact,
		hikeiMaiWidth = if hikeiChiisai then p.TabletHikeiWidth else p.HikeiWidth,
		hikeiMaiHeight = if hikeiChiisai then p.TabletHikeiHeight else p.HikeiHeight,
		hikeiMaiScale = if hikeiChiisai then 1 else scale,
		hikeiChiisai = hikeiChiisai,
		fits = ok,
	}
end

-- 前の配置 previous（まだ無ければ nil）から次の配置 placement へ替えるとき、置き直さなくてよいか（Ui.setTouchLayout）。
-- 同じ大きさでも、スマホの小さい画面かが変わると、詳細の2段を置くかと、中にいる拠点の固定札の置き場所と省スペース版かが
-- 変わる。詳細の2段がどちらも無い画面（600x370 など）でも固定札は変わるので、固定札の範囲と形も比べる（#119。戦闘中に
-- 窓口の SetSumaho を切り替えたとき、固定札を前の位置と形のまま残さない）。タブレットかが変わると秘計の枚の大きさも
-- 変わるので比べる（墨帯と連続撃破の札が避ける枚を、前の大きさのまま残さない。#119 の PM判断 2026-10-31）。操作ボタンの
-- まとまりも変わるので比べる（#144 の PM判断 2026-11-01 17:00）
function TouchLayout.sameHaichi(previous: Layout?, placement: Layout): boolean
	if previous == nil or previous.width ~= placement.width or previous.height ~= placement.height then
		return false
	end
	if previous.hikeiChiisai ~= placement.hikeiChiisai or previous.tabletBotan ~= placement.tabletBotan then
		return false
	end
	if (previous.butaiShosai == nil) ~= (placement.butaiShosai == nil) then
		return false
	end
	if previous.koteiFudaCompact ~= placement.koteiFudaCompact then
		return false
	end
	local a, b = previous.koteiFuda, placement.koteiFuda
	if a == nil or b == nil then
		return a == b
	end
	return a.x == b.x and a.y == b.y and a.width == b.width and a.height == b.height
end

return TouchLayout
