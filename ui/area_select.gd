# 区域選択の画面(FR-14): data/stages にある区域ごとに 1 行で面を並べる(開いていない区域も出す)。開いている面(保存の stage_open)だけ選べる。
# 面のボタンには番号・名前・最高の評価、選んでいる面の最高・目標・制限時間を下に出す。面を読めずに戻った時は理由を上に出す(§10)。
# 面を選ぶと chosen("stage:<id>")、戻ると chosen("back")。写し元: knock-chain の ui/area_select.gd(コミット ecb5ef4)の形。
extends "res://ui/screen.gd"

const S := preload("res://core/strings.gd")
const AREA_LABEL_W := 220.0  # 区域の名前の幅
const TILE_W := 250.0  # 面のボタン(4 区域 x 3 面が 1280x720 に収まる大きさ。tests/test_screens.gd が見る)
const TILE_H := 92.0

var detail: Label
var _store: RefCounted
var _info := {}
var _ids: Array = []


## ids は全部の面の id(区域の順)、info は id → {target, time}(読めた面だけ)、store は保存(save_store.gd)。
## focus_id の面のボタンを最初に選ぶ(戻ってきた時に、さっきの面のまま)。error は面を読めなかった理由(無ければ空)。
func setup(ids: Array, info: Dictionary, store: RefCounted, focus_id: String, error: String) -> void:
	_store = store
	_info = info
	_ids = ids
	backdrop(Kit.C_BG)
	add_label(S.AREA_SELECT, 40, Kit.C_FOCUS, 800)
	if error != "":
		add_label(error, 20, Kit.C_WARN)
	add_label(S.AREA_HINT, 22, Kit.C_DIM)
	var areas: Array = []
	for id: String in ids:
		var a := int(id.split("-")[0])
		if not a in areas:
			areas.append(a)
	for a: int in areas:  # 開いていない区域も出す(面は選べない。Phase 4 の決定: 作った区域は区域選択に出す)
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 16)
		box.add_child(row)
		var title := Kit.label(S.AREA_FMT % [a, S.AREA_NAMES.get(a, "")], 26, Kit.C_TEXT if a <= store.areas_open() else Kit.C_DIM, 700)
		title.custom_minimum_size.x = AREA_LABEL_W
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(title)
		for id: String in ids:
			if int(id.split("-")[0]) != a:
				continue
			var open: bool = store.stage_open(id, ids)
			var mark: String = store.stage_best(id).get("grade", S.NO_GRADE) if open else S.LOCKED
			var b := Kit.button("stage_" + id, S.STAGE_TILE % [id, S.STAGE_NAMES.get(id, ""), mark], 18, TILE_W)
			b.custom_minimum_size.y = TILE_H
			b.disabled = not open
			b.pressed.connect(func() -> void: chosen.emit("stage:" + id))
			b.focus_entered.connect(_show_best.bind(id))
			row.add_child(b)
			if open and (first_focus == null or id == focus_id):
				first_focus = b
	detail = add_label("", 22, Kit.C_TEXT)
	add_gap(8)
	add_button("back", S.BACK).custom_minimum_size.x = 240


func _show_best(id: String) -> void:
	if not _store.stage_open(id, _ids):
		detail.text = S.BEST_LOCKED
		return
	var r: Dictionary = _store.stage_best(id)
	var i: Dictionary = _info.get(id, {"target": 0.0, "time": 0})
	detail.text = S.BEST_NONE % [i["target"], i["time"]] if r.is_empty() \
		else S.BEST % [r["grade"], float(r["best_size"]), i["target"], i["time"]]
