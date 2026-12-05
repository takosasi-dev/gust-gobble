# このプロジェクトで使う Godot の API 名が、この版の ClassDB に実在するかを確かめて印字する(仕様書 §0「推測で書かない」)。
# 実行: python tools/gd.py run res://tools/api_probe.gd   全部あれば API_OK、無ければ MISSING の行と終了コード 1。
# 写し元: knock-chain の tools/api_probe.gd(コミット 242bcba)。調べる名前はこのゲームの物。
extends SceneTree

const METHODS := {
	"SpriteFrames": ["add_animation", "remove_animation", "has_animation", "set_animation_speed", "set_animation_loop",
		"get_animation_loop", "add_frame", "get_frame_count", "get_frame_texture"],
	"FileAccess": ["get_file_as_string", "file_exists", "open", "store_string", "close"],
	"JSON": ["parse_string", "stringify"],
	"RegEx": ["create_from_string", "search_all"],
	"SceneTree": ["create_timer", "quit"],
	"OS": ["get_cmdline_user_args", "get_cmdline_args"],
	"CanvasItem": ["draw_colored_polygon", "draw_texture_rect", "draw_rect", "draw_string", "draw_string_outline",
		"draw_set_transform", "queue_redraw", "draw_circle", "draw_polyline", "draw_line"],
	"Geometry2D": ["triangulate_polygon"],
	"Image": ["load_from_file", "get_region", "get_data"],
	"ProjectSettings": ["globalize_path"],
	"InputMap": ["add_action", "has_action", "action_add_event"],
	"Input": ["is_action_pressed", "is_action_just_pressed"],
	"Time": ["get_ticks_usec", "get_ticks_msec"],
	"AudioStreamPlayer": ["play"],
	"ResourceLoader": ["exists"],
	"DirAccess": ["get_files_at"],
	"Engine": ["get_process_frames"],
	"ThemeDB": ["get_fallback_font"],
}
const PROPS := {
	"AtlasTexture": ["atlas", "region"],
	"InputEventKey": ["physical_keycode"],
	"InputEventJoypadButton": ["button_index"],
	"InputEventJoypadMotion": ["axis", "axis_value"],
	"AudioStreamPlayer": ["stream", "pitch_scale", "volume_db"],
	"Node2D": ["position", "scale"],
	"CanvasItem": ["material"],
	"CanvasItemMaterial": ["blend_mode"],
}
const SIGNALS := {
	"CanvasItem": ["draw"],
	"SceneTree": ["process_frame"],
}
# 定数はここで参照する(無い名前ならこのスクリプトが読み込めず、API_OK が出ない)
const CONSTS := [KEY_A, KEY_D, KEY_J, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT, JOY_AXIS_LEFT_X, JOY_AXIS_TRIGGER_RIGHT,
	CanvasItemMaterial.BLEND_MODE_ADD, HORIZONTAL_ALIGNMENT_LEFT, HORIZONTAL_ALIGNMENT_CENTER, CONNECT_ONE_SHOT,
	KEY_K, JOY_BUTTON_X, HORIZONTAL_ALIGNMENT_RIGHT]


func _initialize() -> void:
	var missing := 0
	for cls: String in METHODS:
		for m: String in METHODS[cls]:
			if not ClassDB.class_has_method(cls, m):
				print("MISSING method %s.%s" % [cls, m])
				missing += 1
	for cls: String in PROPS:
		var names := ClassDB.class_get_property_list(cls).map(func(p: Dictionary) -> String: return p["name"])
		for p: String in PROPS[cls]:
			if not p in names:
				print("MISSING property %s.%s" % [cls, p])
				missing += 1
	for cls: String in SIGNALS:
		for s: String in SIGNALS[cls]:
			if not ClassDB.class_has_signal(cls, s):
				print("MISSING signal %s.%s" % [cls, s])
				missing += 1
	print("Godot %s" % Engine.get_version_info()["string"])
	if missing == 0:
		print("API_OK")
	quit(1 if missing else 0)
