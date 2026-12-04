# 絵の通り道のテスト: ゴミ箱のシートが共通 §5.3 の形で読め、8 方向のコマ・足元の点が合う。色の表が palette.py と同じ。
# 写し元: knock-chain の tests/test_art.gd(コミット 242bcba)。人型の動きの代わりに 8 方向の spin を見る。
extends "res://tests/suite.gd"

const B := preload("res://core/balance.gd")
const Sprites := preload("res://ui/sprites.gd")
const Actor := preload("res://ui/actor.gd")
const Kit := preload("res://ui/kit.gd")


func test_trash_can_sheet_loads() -> bool:
	var s := Sprites.load_sheet("trash_can")
	ok(not s.is_empty(), "trash_can のシートを読めない")
	if s.is_empty():
		return true
	var f: SpriteFrames = s["frames"]
	ok(f.has_animation("spin"), "動き spin が無い")
	eq(f.get_frame_count("spin"), B.PROP_DIRS, "8 方向")
	eq(f.get_animation_loop("spin"), true, "spin は繰り返す")
	eq(float(s["scale"]), 0.5, "2 倍で描いて半分で出す(共通 §5.2)")
	return true


func test_sheet_counts_match_json() -> bool:
	var doc: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/sprites/trash_can.json"))
	var s := Sprites.load_sheet("trash_can")
	for anim: String in doc["animations"]:
		eq(s["frames"].get_frame_count(anim), doc["animations"][anim]["frames"].size(), "%s のコマの数" % anim)
	return true


func test_directions_differ() -> bool:
	# 8 方向が同じ絵だと回って見えない(前提 4)。隣り合う向きの絵が 1 つも同じでないこと
	var img := Image.load_from_file(ProjectSettings.globalize_path("res://assets/sprites/trash_can.png"))
	var doc: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/sprites/trash_can.json"))
	var frames: Array = doc["animations"]["spin"]["frames"]
	var parts: Array = frames.map(func(fr: Dictionary) -> PackedByteArray:
		return img.get_region(Rect2i(fr["x"], fr["y"], fr["w"], fr["h"])).get_data())
	for i in parts.size():
		ok(parts[i] != parts[(i + 1) % parts.size()], "向き %d と %d が同じ絵" % [i, (i + 1) % parts.size()])
	return true


func test_actor_stands_on_pivot() -> bool:
	var s := Sprites.load_sheet("trash_can")
	var right: AnimatedSprite2D = Actor.new()
	var left: AnimatedSprite2D = Actor.new()
	right.setup(s, "spin", 1)
	left.setup(s, "spin", -1)
	var p: Vector2 = s["pivots"]["spin"][0]
	var w: float = s["size"]["spin"][0].x
	eq(right.offset, -p, "右向きの足元")
	eq(left.offset, Vector2(-(w - p.x), -p.y), "左向きは足元の点も左右を返す")
	right.free()
	left.free()
	return true


func test_palette_matches_art_src() -> bool:
	var text := FileAccess.get_file_as_string("res://art_src/palette.py")
	ok(not text.is_empty(), "art_src/palette.py を読めない")
	var re := RegEx.create_from_string("\"(\\w+)\":\\s*\"(#[0-9A-Fa-f]{6})\"")
	var py := {}
	for m in re.search_all(text):
		py[m.get_string(1)] = m.get_string(2).to_upper()
	eq(py, Kit.PALETTE, "palette.py と ui/kit.gd の色")
	return true
