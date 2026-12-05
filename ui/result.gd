# 結果の画面(FR-13・FR-14): world.result() の中身(終わりの大きさ・目標・評価・巻き込んだ物の種類ごとの数と重さ・一番大きい 1 個)を描く。
# やり直しの受け付けは stage_view.gd(区域選択・タイトルは Phase 3)。判定はしない。
extends RefCounted

const B := preload("res://core/balance.gd")
const S := preload("res://core/strings.gd")
const Kit := preload("res://ui/kit.gd")


## 表示する行(文字)を返す。テストが中身を見る。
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


static func paint(ci: CanvasItem, r: Dictionary) -> void:
	var font := ThemeDB.fallback_font
	var w := B.SCREEN_W
	ci.draw_rect(Rect2(0, 0, w, B.SCREEN_H), Kit.UI["dim"])
	_text(ci, font, Vector2(0, 90), S.RESULT_TITLE, 44, Kit.UI["text"], w)
	var clear: bool = r["grade"] != "C"
	_text(ci, font, Vector2(0, 150), S.RESULT_SIZE_FMT % [r["size"], r["target"]], 28, Kit.UI["text"], w)
	_text(ci, font, Vector2(0, 196), S.RESULT_CLEAR if clear else S.RESULT_NOT_CLEAR, 26, Kit.UI["done"] if clear else Kit.UI["time_low"], w)
	# 左に評価、右に巻き込んだ物の一覧
	_text(ci, font, Vector2(140, 270), S.RESULT_GRADE, 26, Kit.UI["text"], 260)
	_text(ci, font, Vector2(140, 420), str(r["grade"]), 140, Kit.UI["grade"], 260)
	var x := 520.0
	var y := 262.0
	ci.draw_string(font, Vector2(x, y), S.RESULT_LIST, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Kit.UI["text"])
	for line: String in lines(r):
		y += 32.0
		ci.draw_string(font, Vector2(x + 16, y), line, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Kit.UI["text"])
	if r["biggest"] != "":
		_text(ci, font, Vector2(140, 520), S.RESULT_BIGGEST % S.KIND_NAMES.get(r["biggest"], r["biggest"]), 22, Kit.UI["text"], 360)
	_text(ci, font, Vector2(0, 676), S.RESULT_RETRY, 24, Kit.UI["text"], w)


static func _text(ci: CanvasItem, font: Font, at: Vector2, text: String, size: int, color: Color, width: float) -> void:
	ci.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, width, size, 8, Kit.UI["line"])
	ci.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, width, size, color)
