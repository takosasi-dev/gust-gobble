# 区域選択の画面(FR-14): data/stages にある区域ごとに面を並べる。開いている面(保存の stage_open)だけ選べる。
# 面のボタンには番号・名前・最高の評価、選んでいる面の最高・目標・制限時間を下に出す。面を読めずに戻った時は理由を上に出す(§10)。
# 面を選ぶと chosen("stage:<id>")、戻ると chosen("back")。写し元: knock-chain の ui/area_select.gd(コミット ecb5ef4)の形。
extends "res://ui/screen.gd"

const S := preload("res://core/strings.gd")
const COLUMNS := 3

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
	add_label(S.AREA_SELECT, 48, Kit.C_FOCUS, 800)
	if error != "":
		add_label(error, 20, Kit.C_WARN)
	add_label(S.AREA_HINT, 22, Kit.C_DIM)
	var areas: Array = []
	for id: String in ids:
		var a := int(id.split("-")[0])
		if not a in areas:
			areas.append(a)
	for a: int in areas:
		if a > store.areas_open():
			continue  # 開いていない区域は出さない(区域 2 からは Phase 4 で作る)
		add_label(S.AREA_FMT % [a, S.AREA_NAMES.get(a, "")], 32, Kit.C_TEXT, 700)
		var grid := GridContainer.new()
		grid.columns = COLUMNS
		grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		grid.add_theme_constant_override("h_separation", 16)
		grid.add_theme_constant_override("v_separation", 16)
		box.add_child(grid)
		for id: String in ids:
			if int(id.split("-")[0]) != a:
				continue
			var open: bool = store.stage_open(id, ids)
			var mark: String = store.stage_best(id).get("grade", S.NO_GRADE) if open else S.LOCKED
			var b := Kit.button("stage_" + id, S.STAGE_TILE % [id, S.STAGE_NAMES.get(id, ""), mark], 24, 260.0)
			b.custom_minimum_size.y = 130
			b.disabled = not open
			b.pressed.connect(func() -> void: chosen.emit("stage:" + id))
			b.focus_entered.connect(_show_best.bind(id))
			grid.add_child(b)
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
