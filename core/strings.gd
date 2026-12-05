# 文言。画面に出す文字はここだけに置く(INV-6)。
# 写し元: knock-chain の core/strings.gd(コミット 242bcba)。
extends RefCounted

const TITLE := "GustGobble"
const SIZE_FMT := "%.2f m"  # 大きさの数字(FR-6)
const SIZE_LABEL := "大きさ"
const MILESTONE_FMT := "%d m!"  # 区切りの大きさを越えた時の大きな表示
const STAGE_ERROR := "面を読み込めない"
const TIME_FMT := "残り %d:%02d"  # FR-12
const TARGET_FMT := "目標 %.1f m"
const TARGET_DONE := "達成"

# 結果の画面(FR-13・FR-14)
const RESULT_TITLE := "時間切れ"
const RESULT_SIZE_FMT := "大きさ %.2f m(目標 %.1f m)"
const RESULT_GRADE := "評価"
const RESULT_CLEAR := "クリア"
const RESULT_NOT_CLEAR := "目標に届かなかった"
const RESULT_LIST := "巻き込んだ物"
const RESULT_ROW_FMT := "%s  %d 個  重さ %.1f"
const RESULT_MORE_FMT := "ほか %d 種"
const RESULT_NONE := "(なし)"
const RESULT_BIGGEST := "一番大きい 1 個: %s"
const RESULT_RETRY := "K(ゲームパッドは X)でもう一度"

# 物の名前(結果の画面)。data/props.json の全部の種類に名前がある(tests/test_ui.gd)
const KIND_NAMES := {
	"can": "空き缶",
	"ball": "ボール",
	"bottle": "ペットボトル",
	"flower_pot": "植木鉢",
	"bucket": "バケツ",
	"cardboard": "段ボール箱",
	"trash_can": "ゴミ箱",
	"cone": "三角コーン",
	"bench": "ベンチ",
	"vending": "自動販売機",
	"roof_panel": "屋根の板",
	"wall_panel": "壁の板",
	"door": "戸",
	"shed": "物置",
	"house": "家",
}
