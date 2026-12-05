# data/props.json(§9.7)と data/stages/<id>.json(§9.4)の読み込みと検査。検査を通らない物は理由を返して使わない(§10)。
# 物の表は 3 節: props(置く物、8 方向のシート)・parts(建物の部品。絵は Phase 5 まで図形で、色の名前を持つ)・buildings(大きさと部品の数)。
# 読んだ表は 1 つの辞書(種類 → {type, size, mass, area, sprite, color, parts})にまとめる。
extends RefCounted

const B := preload("res://core/balance.gd")
const Hazards := preload("res://core/hazards.gd")
const PROPS_PATH := "res://data/props.json"
const STAGE_DIR := "res://data/stages"
const SPRITE_DIR := "res://assets/sprites"


static func _read(path: String) -> Variant:
	var text := FileAccess.get_file_as_string(path)
	return null if text.is_empty() else JSON.parse_string(text)


## {catalog: {kind: {type, size, mass, area, sprite, color, parts}}, errors: Array}。type は prop・part・building。
static func load_catalog(path: String = PROPS_PATH) -> Dictionary:
	var doc: Variant = _read(path)
	if typeof(doc) != TYPE_DICTIONARY:
		return {"catalog": {}, "errors": ["%s: json として読めない" % path.get_file()]}
	var errors := validate_catalog(doc, true)
	var catalog := {}
	if errors.is_empty():
		for e: Dictionary in doc["props"]:
			catalog[e["kind"]] = {"type": "prop", "size": float(e["size"]), "mass": float(e["mass"]), "area": int(e["area"]),
				"sprite": e["sprite"], "color": "", "parts": []}
		for e: Dictionary in doc.get("parts", []):
			catalog[e["kind"]] = {"type": "part", "size": float(e["size"]), "mass": float(e["mass"]), "area": int(e["area"]),
				"sprite": "", "color": e["color"], "parts": []}
		for e: Dictionary in doc.get("buildings", []):
			catalog[e["kind"]] = {"type": "building", "size": float(e["size"]), "mass": 0.0, "area": int(e["area"]),
				"sprite": "", "color": e["color"], "parts": e["parts"]}
	return {"catalog": catalog, "errors": errors}


## §9.7 の検査: kind の重複、sprite のシートがある、size と mass が正。check_sprites を偽にするとシートを見ない(core のテスト用)。
static func validate_catalog(doc: Dictionary, check_sprites: bool) -> Array:
	var errors: Array = []
	if int(doc.get("version", 0)) != 1:
		errors.append("props.json: version が 1 でない")
	if typeof(doc.get("props")) != TYPE_ARRAY or doc["props"].is_empty():
		errors.append("props.json: props が無い")
		return errors
	var seen := {}
	for e: Variant in doc["props"]:
		if typeof(e) != TYPE_DICTIONARY:
			errors.append("props.json: 辞書でない項目がある")
			continue
		var k := str(e.get("kind", ""))
		if k.is_empty():
			errors.append("props.json: kind の無い項目がある")
			continue
		if seen.has(k):
			errors.append("props.json: kind %s が重複" % k)
		seen[k] = true
		for key: String in ["size", "mass"]:
			var v: Variant = e.get(key)
			if not (typeof(v) == TYPE_FLOAT or typeof(v) == TYPE_INT) or float(v) <= 0.0:
				errors.append("props.json: %s の %s が正の数でない" % [k, key])
		if int(e.get("area", 0)) < 1:
			errors.append("props.json: %s の area が無い" % k)
		var sprite := str(e.get("sprite", ""))
		if sprite.is_empty():
			errors.append("props.json: %s の sprite が無い" % k)
		elif check_sprites and not (FileAccess.file_exists(SPRITE_DIR.path_join(sprite + ".json"))
				and ResourceLoader.exists(SPRITE_DIR.path_join(sprite + ".png"))):
			errors.append("props.json: %s のシート %s が無い" % [k, sprite])
	for key: String in ["parts", "buildings"]:
		if typeof(doc.get(key, [])) != TYPE_ARRAY:
			errors.append("props.json: %s が配列でない" % key)
			return errors
	var part_size := {}
	for e: Variant in doc.get("parts", []) + doc.get("buildings", []):
		if typeof(e) != TYPE_DICTIONARY or str(e.get("kind", "")).is_empty():
			errors.append("props.json: 部品か建物に kind の無い項目がある")
			continue
		var k := str(e["kind"])
		if seen.has(k):
			errors.append("props.json: kind %s が重複" % k)
		seen[k] = true
		var is_building: bool = e.has("parts")
		for key: String in (["size"] if is_building else ["size", "mass"]):
			var v: Variant = e.get(key)
			if not (typeof(v) == TYPE_FLOAT or typeof(v) == TYPE_INT) or float(v) <= 0.0:
				errors.append("props.json: %s の %s が正の数でない" % [k, key])
		if int(e.get("area", 0)) < 1:
			errors.append("props.json: %s の area が無い" % k)
		if str(e.get("color", "")).is_empty():
			errors.append("props.json: %s の color が無い" % k)
		if not is_building:
			part_size[k] = float(e.get("size", 0.0))
			continue
		var rows: Variant = e["parts"]
		if typeof(rows) != TYPE_ARRAY or rows.is_empty():
			errors.append("props.json: 建物 %s の parts が無い" % k)
			continue
		for row: Variant in rows:
			if typeof(row) != TYPE_ARRAY or row.size() != 2 or not part_size.has(str(row[0])) or int(row[1]) < 1:
				errors.append("props.json: 建物 %s の部品 %s が parts に無いか、数が 1 未満" % [k, row])
			elif part_size[str(row[0])] > float(e.get("size", 0.0)):
				errors.append("props.json: 建物 %s の部品 %s が建物より大きい" % [k, row[0]])
	return errors


## 面の id の一覧(ファイル名の順)。
static func list_ids() -> Array:
	var ids: Array = Array(DirAccess.get_files_at(STAGE_DIR)).filter(func(f: String) -> bool: return f.ends_with(".json")).map(
		func(f: String) -> String: return f.get_basename())
	ids.sort()
	return ids


## {stage: Dictionary, errors: Array}。errors が空でなければ stage は使わない。
static func load_stage(id: String, catalog: Dictionary) -> Dictionary:
	var doc: Variant = _read(STAGE_DIR.path_join(id + ".json"))
	if typeof(doc) != TYPE_DICTIONARY:
		return {"stage": {}, "errors": ["%s: 読めないか json でない" % id]}
	var errors := validate_stage(doc, catalog)
	if errors.is_empty() and str(doc["id"]) != id:
		errors.append("%s: 中の id が %s(ファイル名と違う)" % [id, doc["id"]])
	return {"stage": doc, "errors": errors}


## §9.4 の検査。物の数が STAGE_PROPS_MAX を超えたら読み込まない(§10)。
static func validate_stage(doc: Dictionary, catalog: Dictionary) -> Array:
	var errors: Array = []
	var id := str(doc.get("id", "?"))
	if int(doc.get("version", 0)) != 1:
		errors.append("%s: version が 1 でない" % id)
	for key: String in ["width", "time_seconds", "target_size"]:
		var v: Variant = doc.get(key)
		if not (typeof(v) == TYPE_FLOAT or typeof(v) == TYPE_INT) or float(v) <= 0.0:
			errors.append("%s: %s が正の数でない" % [id, key])
	if not errors.is_empty():
		return errors
	var width := float(doc["width"])
	var sx: Variant = doc.get("start_x")
	if not (typeof(sx) == TYPE_FLOAT or typeof(sx) == TYPE_INT) or float(sx) < 0.0 or float(sx) > width:
		errors.append("%s: start_x が面の外" % id)
	for key: String in ["props", "buildings", "hazards"]:
		if typeof(doc.get(key)) != TYPE_ARRAY:
			errors.append("%s: %s が配列でない" % [id, key])
	if not errors.is_empty():
		return errors
	if doc["props"].size() > B.STAGE_PROPS_MAX:
		errors.append("%s: 物が %d 個(上限 %d)" % [id, doc["props"].size(), B.STAGE_PROPS_MAX])
		return errors
	for key: String in ["props", "buildings", "hazards"]:
		for e: Variant in doc[key]:
			var k := str(e.get("kind", "")) if typeof(e) == TYPE_DICTIONARY else ""
			var known: bool = (Hazards.KINDS.has(k) if key == "hazards"
				else catalog.has(k) and catalog[k].get("type", "prop") == ("building" if key == "buildings" else "prop"))
			if not known:
				errors.append("%s: %s に知らない物 %s" % [id, key, e])
				break
			var px: Variant = e.get("x")
			if not (typeof(px) == TYPE_FLOAT or typeof(px) == TYPE_INT) or float(px) < 0.0 or float(px) > width:
				errors.append("%s: %s の x が面の外" % [id, k])
				break
			if key == "hazards" and Hazards.HAS_DIR.has(k) and not int(e.get("dir", 0)) in [-1, 1]:
				errors.append("%s: %s の dir が -1 か 1 でない" % [id, k])
				break
	return errors
