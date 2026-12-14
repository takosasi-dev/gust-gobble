# 絵の通り道のテスト: シートが共通 §5.3 の形で読め、props.json の物と部品が 8 方向で撮ってある。建物は stand と crack(割れる前の予兆)の
# 違う絵で幅が当たりの幅に合い、邪魔物 3 種は状態ごとの絵、区域の背景は 4 区域で違い横につながる(Phase 5)。色の表が palette.py と同じ。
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
		if cat[k]["type"] == "building":
			continue  # 建物は test_buildings_stand_and_crack
		var name: String = cat[k]["sprite"] if cat[k]["type"] == "prop" else k  # 部品のシートは種類の名前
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


func test_buildings_stand_and_crack() -> bool:
	# 建物 8 種: stand と crack の 1 コマずつ、2 つの絵が違い(予兆は形で分かる)、絵の幅が当たりの幅(大きさ m)より広い
	var cat: Dictionary = StageStore.load_catalog()["catalog"]
	var n := 0
	for k: String in cat:
		if cat[k]["type"] != "building":
			continue
		n += 1
		var s := Sprites.load_sheet(k)
		ok(not s.is_empty(), "%s のシートを読めない" % k)
		if s.is_empty():
			continue
		for anim: String in ["stand", "crack"]:
			eq(s["frames"].get_frame_count(anim), 1, "%s の %s" % [k, anim])
		var fr: Vector2 = s["size"]["stand"][0]
		ok(fr.x * float(s["scale"]) >= float(cat[k]["size"]) * B.SCREEN_PX_PER_M, "%s の絵の幅が当たりの幅より狭い" % k)
		var img := Image.load_from_file(ProjectSettings.globalize_path("res://assets/sprites/%s.png" % k))
		var doc: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/sprites/%s.json" % k))
		var a: Dictionary = doc["animations"]["stand"]["frames"][0]
		var b: Dictionary = doc["animations"]["crack"]["frames"][0]
		ok(img.get_region(Rect2i(a["x"], a["y"], a["w"], a["h"])).get_data() != img.get_region(Rect2i(b["x"], b["y"], b["w"], b["h"])).get_data(),
			"%s の stand と crack が同じ絵" % k)
	eq(n, 8, "建物 8 種")
	return true


func test_hazard_sheets() -> bool:
	# 邪魔物 3 種の状態ごとの絵(放水車 active・stopped、防風壁 active・broken、扇風機は羽の回る 4 コマ)。右向きに描き、ui が反転する
	var want := {"water_truck": ["active", "stopped"], "windbreak": ["active", "broken"], "fan": ["spin"]}
	for k: String in want:
		var s := Sprites.load_sheet(k)
		ok(not s.is_empty(), "%s のシートを読めない" % k)
		if s.is_empty():
			continue
		for anim: String in want[k]:
			ok(s["frames"].has_animation(anim), "%s に %s が無い" % [k, anim])
	eq(Sprites.load_sheet("fan")["frames"].get_frame_count("spin"), 4, "扇風機の羽は 4 コマ")
	return true


func test_background_per_area() -> bool:
	# 区域 1〜4 の背景: 1280 x 640 で 4 枚とも違い、左と右の端の列がほぼ同じ(横に並べてつながる)。上の端は Kit.BG_SKY の色
	var s := Sprites.load_sheet("bg")
	ok(not s.is_empty(), "bg のシートを読めない")
	if s.is_empty():
		return true
	eq(float(s["scale"]), 1.0, "背景は 1 倍")
	var img := Image.load_from_file(ProjectSettings.globalize_path("res://assets/sprites/bg.png"))
	var doc: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/sprites/bg.json"))
	var seen := {}
	for a in range(1, 5):
		var fr: Dictionary = doc["animations"]["a%d" % a]["frames"][0]
		eq([int(fr["w"]), int(fr["h"])], [1280, 640], "区域 %d の大きさ" % a)
		var data := img.get_region(Rect2i(fr["x"], fr["y"], fr["w"], fr["h"])).get_data()
		ok(not seen.has(data), "区域 %d の背景が他と同じ" % a)
		seen[data] = true
		var worst := 0.0
		for y in range(0, 640, 8):
			var l := img.get_pixel(fr["x"], fr["y"] + y)
			var r := img.get_pixel(fr["x"] + 1279, fr["y"] + y)
			worst = maxf(worst, maxf(absf(l.r - r.r), maxf(absf(l.g - r.g), absf(l.b - r.b))))
		ok(worst < 0.12, "区域 %d の背景の左右の端が離れている(差 %.3f)" % [a, worst])
		var top := img.get_pixel(fr["x"] + 640, fr["y"] + 3)
		var sky: Color = Kit.BG_SKY[a]
		ok(absf(top.r - sky.r) + absf(top.g - sky.g) + absf(top.b - sky.b) < 0.03, "区域 %d の空の色 %s が Kit.BG_SKY と違う" % [a, top.to_html(false)])
	return true
