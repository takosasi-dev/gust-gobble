# 絵の通り道のテスト: シートが共通 §5.3 の形で読め、props.json の全種類が 8 方向で撮ってある。色の表が palette.py と同じ。
# 写し元: knock-chain の tests/test_art.gd(コミット 242bcba)。人型の動きの代わりに 8 方向の spin を見る。
extends "res://tests/suite.gd"

const B := preload("res://core/balance.gd")
const Sprites := preload("res://ui/sprites.gd")
const StageStore := preload("res://core/stage_store.gd")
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


func test_every_prop_has_8_direction_sheet() -> bool:
	# props.json の全種類にシートがあり、8 方向のコマで、隣り合う向きの絵が 1 つも同じでない(前提 4: 同じだと回って見えない)
	var cat: Dictionary = StageStore.load_catalog()["catalog"]
	ok(cat.size() >= 20, "置く物 20 種以上")
	for k: String in cat:
		if cat[k]["type"] != "prop":
			continue  # 建物と部品は Phase 5 まで図形(test_shape_colors_in_palette)
		var name: String = cat[k]["sprite"]
		var s := Sprites.load_sheet(name)
		ok(not s.is_empty(), "%s のシートを読めない" % name)
		if s.is_empty():
			continue
		eq(s["frames"].get_frame_count("spin"), B.PROP_DIRS, "%s の向きの数" % name)
		var sc := float(s["scale"])
		ok(sc >= 0.5 and sc <= 2.5, "%s は 2 倍(scale 0.5)か、大きい物はもっと粗く描く(1 m 32 px 以上。scale %s)" % [name, sc])
		var fr: Vector2 = s["size"]["spin"][0]
		ok(maxf(fr.x, fr.y) * sc >= float(cat[k]["size"]) * B.SCREEN_PX_PER_M * 0.95, "%s のコマが物の大きさ %s m より小さい" % [name, cat[k]["size"]])
		var img := Image.load_from_file(ProjectSettings.globalize_path("res://assets/sprites/%s.png" % name))
		var doc: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/sprites/%s.json" % name))
		var frames: Array = doc["animations"]["spin"]["frames"]
		var parts: Array = frames.map(func(fr: Dictionary) -> PackedByteArray:
			return img.get_region(Rect2i(fr["x"], fr["y"], fr["w"], fr["h"])).get_data())
		for i in parts.size():
			ok(parts[i] != parts[(i + 1) % parts.size()], "%s の向き %d と %d が同じ絵" % [name, i, (i + 1) % parts.size()])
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


func test_shape_colors_in_palette() -> bool:
	# 図形で描く建物と部品の色の名前が、色の表にある
	var cat: Dictionary = StageStore.load_catalog()["catalog"]
	var shapes := 0
	for k: String in cat:
		if cat[k]["type"] != "prop":
			shapes += 1
			ok(Kit.PALETTE.has(cat[k]["color"]), "%s の色 %s が色の表に無い" % [k, cat[k]["color"]])
	ok(shapes >= 2, "建物と部品がある")
	return true
