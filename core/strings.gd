# 文言。画面に出す文字はここだけに置く(INV-6)。
# 変えたら python tools/subset_font.py で字体を作り直す(tests/test_font.gd が「ここの全部の字が字体にある」を見る)。
# 写し元: knock-chain の core/strings.gd(コミット ecb5ef4)の形。
extends RefCounted

const TITLE := "GustGobble"
const SUBTITLE := "竜巻巻き込みアクション(仮称)"
const SIZE_FMT := "%.2f m"  # 大きさの数字(FR-6)
const SIZE_LABEL := "大きさ"
const MILESTONE_FMT := "%d m!"  # 区切りの大きさを越えた時の大きな表示
const STAGE_ERROR := "面 %s を読み込めないので、区域選択に戻りました: %s"  # §10
const TIME_FMT := "残り %d:%02d"  # FR-12
const TARGET_FMT := "目標 %.1f m"
const TARGET_DONE := "達成"

# タイトル
const TITLE_START := "はじめる"
const TITLE_SETTINGS := "設定"
const TITLE_QUIT := "おわる"
const MENU_HINT := "選ぶ: 上下左右(WASD・十字キー)  決定: Enter・Space・J / A ボタン  戻る: Esc・K / B ボタン"
const SAVE_BROKEN := "保存が読めなかったので、新しく始めました(古い物は save.broken.json に残しています)"

# 区域選択(FR-14)
const AREA_SELECT := "区域選択"
const AREA_FMT := "区域 %d  %s"
const AREA_NAMES := {1: "公園", 2: "住宅街", 3: "港", 4: "都心"}
const AREA_HINT := "目標の大きさに届く(評価 B 以上)と、次の面が開きます"
const STAGE_NAMES := {"1-1": "公園の入口", "1-2": "噴水の広場", "1-3": "公園の奥", "2-1": "静かな通り", "2-2": "ゴミ出しの朝", "2-3": "坂の上の団地",
	"3-1": "朝の船着き場", "3-2": "コンテナ置き場", "3-3": "漁港の奥",
	"4-1": "駅前の通り", "4-2": "大きな交差点", "4-3": "都心の真ん中"}
const STAGE_TILE := "%s\n%s\n%s"  # id・名前・評価(まだなら NO_GRADE、開いていなければ LOCKED)
const NO_GRADE := "-"
const LOCKED := "まだ開いていない"
const BEST := "最高: 評価 %s ・ 最大の大きさ %.2f m ・ 目標 %.1f m ・ 制限時間 %d 秒"
const BEST_NONE := "まだ記録がありません ・ 目標 %.1f m ・ 制限時間 %d 秒"
const BEST_LOCKED := "前の面で目標の大きさに届くと開きます"
const BACK := "戻る"

# 結果の画面(FR-13・FR-14)
const RESULT_TITLE := "%s %s  時間切れ"
const RESULT_SIZE_FMT := "大きさ %.2f m(目標 %.1f m)"
const RESULT_GRADE := "評価 %s"
const RESULT_CLEAR := "目標に届いた"
const RESULT_NOT_CLEAR := "目標に届かなかった(次の面は開かない)"
const RESULT_LIST := "巻き込んだ物"
const RESULT_ROW_FMT := "%s  %d 個  重さ %.1f"
const RESULT_MORE_FMT := "ほか %d 種"
const RESULT_NONE := "(なし)"
const RESULT_BIGGEST := "一番大きい 1 個: %s"
const RESULT_NEW := "最大の大きさの新記録!"
const RESULT_STAGE_OPEN := "次の面 %s が開いた!"
const RESULT_AREA_OPEN := "次の区域が開いた!"
const RESULT_NEXT := "次の面へ"
const RESULT_RETRY := "もう一度"
const RESULT_AREAS := "区域選択へ"

# 一時停止(FR-17)
const PAUSE := "一時停止"
const PAUSE_RESUME := "つづける"
const PAUSE_RESTART := "面のやり直し"
const PAUSE_SETTINGS := "設定"
const PAUSE_AREAS := "区域選択へ"
const PAUSE_WHY := {"key": "", "focus": "窓が選ばれていないので止めました", "pad": "ゲームパッドが抜けたので止めました"}

# 設定(FR-18・FR-19)
const SETTINGS := "設定"
const SET_SFX := "効果音の音量: %d%%"
const SET_BGM := "曲の音量: %d%%"
const SET_SHAKE := "画面の揺れ: %s"
const SHAKE_NAMES := {"0": "なし", "half": "半分", "full": "普通"}
const SET_FLASH := "白い光: %s"
const FLASH_NAMES := ["なし", "あり"]
const SET_KEYS := "キーの割り当て"
const SETTINGS_HINT := "左右か決定で変えます。変えるとすぐ効いて保存されます"
const KEYS := "キーの割り当て(キーボード)"
const KEY_LINE := "%s: %s"
const KEY_WAIT := "%s: 割り当てるキーを押してください(Esc でやめる)"
const KEYS_RESET := "初期に戻す"
const KEYS_HINT := "選んで決定し、次に押したキーを割り当てます。他の動作と同じキーなら入れ替えます。ゲームパッドは変わりません"
const ACTION_NAMES := {"move_left": "左へ動く", "move_right": "右へ動く", "suck": "強く吸う", "spit": "吐く"}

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
	"watering_can": "じょうろ",
	"tire": "古タイヤ",
	"planter": "植え込みの箱",
	"drum": "ドラム缶",
	"sign_board": "案内板",
	"picnic_table": "ピクニックテーブル",
	"parasol": "パラソル",
	"slide": "すべり台",
	"street_lamp": "街灯",
	"tree": "木",
	"roof_panel": "屋根の板",
	"wall_panel": "壁の板",
	"door": "戸",
	"shed": "物置",
	"house": "家",
	"laundry_basket": "洗濯かご",
	"ac_unit": "エアコンの室外機",
	"mailbox": "郵便受け",
	"bicycle": "自転車",
	"scooter": "原付",
	"fridge": "冷蔵庫",
	"trampoline": "トランポリン",
	"utility_pole": "電柱",
	"car": "乗用車",
	"delivery_van": "配達のバン",
	"big_roof": "大屋根",
	"balcony": "ベランダ",
	"slab": "床板",
	"two_story": "二階建ての家",
	"apartment": "アパート",
	"crate": "木箱",
	"life_ring": "浮き輪",
	"bollard": "係船柱",
	"buoy": "ブイ",
	"rope_reel": "綱の巻き",
	"anchor": "錨",
	"forklift": "フォークリフト",
	"small_boat": "小舟",
	"container": "コンテナ",
	"fishing_boat": "漁船",
	"steel_sheet": "鉄板",
	"shutter": "シャッター",
	"harbor_office": "港の事務所",
	"warehouse": "倉庫",
	"a_frame_sign": "立て看板",
	"mail_post": "郵便ポスト",
	"phone_booth": "電話ボックス",
	"kiosk": "売店",
	"traffic_light": "信号機",
	"taxi": "タクシー",
	"billboard": "看板",
	"dump_truck": "ダンプカー",
	"bus": "バス",
	"mobile_crane": "クレーン車",
	"glass_wall": "ガラスの壁",
	"steel_beam": "鉄骨",
	"office": "オフィスビル",
	"department_store": "百貨店",
}
