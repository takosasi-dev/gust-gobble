# 結果の画面(FR-13・FR-14): 終わりの大きさと目標・評価(大きく)・巻き込んだ物の種類ごとの数と重さ・一番大きい 1 個・新記録と開いた面。
# 「次の面へ(開いていれば)・もう一度・区域選択へ」。戻る(Esc・K・B)は区域選択へ。開いてから RESULT_WAIT_MS は入力を捨てる
# (時間切れの瞬間に吐く K を連打していても飛ばさない)。判定はしない。
extends "res://ui/screen.gd"

const S := preload("res://core/strings.gd")

var opened_at := 0


## 一覧の行(文字)を返す。テストが中身を見る。
static func lines(r: Dictionary) -> Array:
	var out: Array = []
	var rows: Array = r["rows"]
	for row: Array in rows.slice(0, B.RESULT_ROWS_MAX):
		out.append(S.RESULT_ROW_FMT % [S.KIND_NAMES.get(row[0], row[0]), row[1], row[2]])
	if rows.size() > B.RESULT_ROWS_MAX:
		out.append(S.RESULT_MORE_FMT % (rows.size() - B.RESULT_ROWS_MAX))
	if rows.is_empty():
		out.append(S.RESULT_NONE)
	return out


## r は world.result()、saved は save_store.record_result の戻り {new_best, area_opened}、next_id は次の面(無ければ空)、next_open はそれが開いたか。
func setup(id: String, r: Dictionary, saved: Dictionary, next_id: String, next_open: bool) -> void:
	opened_at = Time.get_ticks_msec()
	backdrop(Kit.C_SHADE)
	box.add_theme_constant_override("separation", 6)
	add_label(S.RESULT_TITLE % [id, S.STAGE_NAMES.get(id, "")], 32, Kit.C_TEXT, 700)
	var clear: bool = r["grade"] != "C"
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 60)
	box.add_child(row)
	var left := VBoxContainer.new()
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(left)
	left.add_child(Kit.label(S.RESULT_GRADE % r["grade"], 96, Kit.C_GRADE[r["grade"]], 800))
	left.add_child(Kit.label(S.RESULT_SIZE_FMT % [r["size"], r["target"]], 28))
	left.add_child(Kit.label(S.RESULT_CLEAR if clear else S.RESULT_NOT_CLEAR, 24, Kit.C_GRADE["B"] if clear else Kit.C_WARN))
	if r["biggest"] != "":
		left.add_child(Kit.label(S.RESULT_BIGGEST % S.KIND_NAMES.get(r["biggest"], r["biggest"]), 22))
	if saved.get("new_best", false):
		left.add_child(Kit.label(S.RESULT_NEW, 26, Kit.C_FOCUS, 800))
	if next_open and next_id != "":
		left.add_child(Kit.label(S.RESULT_STAGE_OPEN % next_id, 26, Kit.C_FOCUS, 700))
	if saved.get("area_opened", false):
		left.add_child(Kit.label(S.RESULT_AREA_OPEN, 26, Kit.C_FOCUS, 700))
	var right := VBoxContainer.new()
	row.add_child(right)
	right.add_child(Kit.label(S.RESULT_LIST, 24, Kit.C_TEXT, 700))
	for line: String in lines(r):
		var l := Kit.label(line, 20)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		right.add_child(l)
	add_gap(10)
	if next_open and next_id != "":
		add_button("next", S.RESULT_NEXT)
	add_button("retry", S.RESULT_RETRY)
	add_button("areas", S.RESULT_AREAS)


## 入力を受け付けているか(開いてから RESULT_WAIT_MS 経った)。--smoke も見る。
func accepting() -> bool:
	return Time.get_ticks_msec() - opened_at >= B.RESULT_WAIT_MS


func _input(event: InputEvent) -> void:
	if not accepting() and not (event is InputEventMouseMotion):
		get_viewport().set_input_as_handled()
