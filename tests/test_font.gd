# 字体のテスト(写し元: knock-chain の tests/test_font.gd、コミット ecb5ef4): strings.gd の全部の文言の全部の字が、同梱の字体(Noto Sans JP を絞った物)にある。
# 面を読めない理由(stage_store.gd)の字も見る。画面の Control の既定の字体(project.godot)と、面の字(大きさ・残り時間)を描く Kit.font() がその字体を使う。
extends "res://tests/suite.gd"

const S := preload("res://core/strings.gd")
const Kit := preload("res://ui/kit.gd")
const StageStore := preload("res://core/stage_store.gd")


## 定数の値から文字列を全部集める(辞書の値と鍵・配列の中も)。
static func texts_of(v: Variant, out: Array) -> void:
	match typeof(v):
		TYPE_STRING:
			out.append(v)
		TYPE_ARRAY:
			for x: Variant in v:
				texts_of(x, out)
		TYPE_DICTIONARY:
			for k: Variant in v:
				texts_of(k, out)
				texts_of(v[k], out)


func test_every_string_char_in_font() -> bool:
	var font := load(Kit.FONT_PATH) as FontFile
	ok(font != null, "字体を読める")
	var texts: Array = []
	texts_of((S as Script).get_script_constant_map().values(), texts)
	ok(texts.size() > 40, "文言を集めた: %d" % texts.size())
	var missing := {}
	for t: String in texts:
		for ch in t:
			var code := ch.unicode_at(0)
			if code >= 0x20 and not font.has_char(code):
				missing[ch] = true
	eq("".join(missing.keys()), "", "字体に無い字(python tools/subset_font.py を回し直す)")
	return true


func test_fonts_wired() -> bool:
	eq(ProjectSettings.get_setting("gui/theme/custom_font"), Kit.FONT_PATH, "画面の既定の字体")
	var fv := Kit.font(700) as FontVariation
	ok(fv != null and fv.base_font.resource_path == Kit.FONT_PATH, "面の字の字体")
	eq(Kit.theme().default_font, Kit.font(500), "画面の見た目の字体")
	return true


func test_stage_error_chars_in_font() -> bool:
	# 面を読めない理由(core/stage_store.gd の文)は区域選択に出る(§10)。悪い面と表で出した理由の字も字体にある
	var font := load(Kit.FONT_PATH) as FontFile
	var cat: Dictionary = StageStore.load_catalog()["catalog"]
	var msgs: Array = StageStore.load_stage("no_such", cat)["errors"]
	msgs += StageStore.validate_stage({"version": 2, "id": "x", "width": 100, "time_seconds": 1, "target_size": 1, "start_x": 500,
		"props": [{"kind": "nope", "x": 5}], "buildings": [], "hazards": []}, cat)
	msgs += StageStore.validate_stage({"version": 1, "id": "x", "width": 100, "time_seconds": 1, "target_size": 1, "start_x": 5,
		"props": [{"kind": "can", "x": 500}], "buildings": [], "hazards": [{"kind": "fan", "x": 5}]}, cat)
	msgs += StageStore.validate_catalog({"version": 1, "props": [{"kind": "a", "size": 0, "mass": 1, "sprite": "nope"}]}, true)
	ok(msgs.size() >= 5, "理由を集めた: %d" % msgs.size())
	var missing := {}
	for t: String in msgs:
		for ch in t:
			if ch.unicode_at(0) >= 0x20 and not font.has_char(ch.unicode_at(0)):
				missing[ch] = true
	eq("".join(missing.keys()), "", "字体に無い字(python tools/subset_font.py を回し直す)")
	return true
