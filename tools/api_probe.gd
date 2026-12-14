# このプロジェクトで使う Godot の API 名が、この版の ClassDB に実在するかを確かめて印字する(仕様書 §0「推測で書かない」)。
# 実行: python tools/gd.py run res://tools/api_probe.gd   全部あれば API_OK、無ければ MISSING の行と終了コード 1。
# 写し元: knock-chain の tools/api_probe.gd(コミット 242bcba)。調べる名前はこのゲームの物。
extends SceneTree

const METHODS := {
	"SpriteFrames": ["add_animation", "remove_animation", "has_animation", "set_animation_speed", "set_animation_loop",
		"get_animation_loop", "add_frame", "get_frame_count", "get_frame_texture"],
	"FileAccess": ["get_file_as_string", "file_exists", "open", "store_string", "close", "get_file_as_bytes"],
	"JSON": ["parse_string", "stringify", "parse"],
	"RegEx": ["create_from_string", "search_all"],
	"SceneTree": ["create_timer", "quit"],
	"OS": ["get_cmdline_user_args", "get_cmdline_args", "get_keycode_string"],
	"CanvasItem": ["draw_colored_polygon", "draw_texture_rect", "draw_rect", "draw_string", "draw_string_outline",
		"draw_set_transform", "queue_redraw", "draw_circle", "draw_polyline", "draw_line", "draw_arc", "draw_texture", "draw_polygon"],
	"Geometry2D": ["triangulate_polygon"],
	"Image": ["load_from_file", "get_region", "get_data"],
	"ProjectSettings": ["globalize_path"],
	"InputMap": ["add_action", "has_action", "action_add_event", "action_has_event", "action_get_events", "action_erase_event"],
	"Input": ["is_action_pressed", "is_action_just_pressed", "parse_input_event", "action_press", "action_release"],
	"Time": ["get_ticks_usec", "get_ticks_msec"],
	"AudioStreamPlayer": ["play", "stop"],
	"ResourceLoader": ["exists"],
	"DirAccess": ["get_files_at", "rename_absolute", "remove_absolute", "make_dir_recursive_absolute"],
	"Engine": ["get_process_frames"],
	"ThemeDB": ["get_fallback_font"],
	# Phase 3 の画面・保存・字体
	"Control": ["add_theme_font_size_override", "add_theme_font_override", "add_theme_color_override", "add_theme_constant_override",
		"grab_focus", "has_focus", "accept_event", "set_anchors_preset", "get_viewport", "get_combined_minimum_size"],
	"Viewport": ["set_input_as_handled", "gui_get_focus_owner"],
	"Node": ["queue_free", "move_child", "remove_child", "add_child", "is_inside_tree", "find_child", "find_children"],
	"Theme": ["set_stylebox", "set_color"],
	"StyleBoxFlat": ["set_border_width_all", "set_corner_radius_all"],
	"FontFile": ["has_char"],
	"TextServer": ["name_to_tag"],
	"TextServerManager": ["get_primary_interface"],
	"InputEvent": ["is_action_pressed", "is_action", "is_pressed", "is_echo"],
	"Script": ["get_script_constant_map"],
	# Phase 4 の曲(audio/bgm.gd・tests/test_bgm.gd)と区域選択
	"AudioStreamWAV": ["get_length", "instantiate_playback"],
	"Texture2D": ["get_width", "get_height"],
	"AudioStreamPlayback": ["start", "mix_audio"],
	"AudioServer": ["get_mix_rate", "get_bus_index", "add_bus", "get_bus_count", "set_bus_name", "set_bus_send", "set_bus_volume_db",
		"get_bus_volume_db", "set_bus_mute", "is_bus_mute"],
	}
const PROPS := {
	"AtlasTexture": ["atlas", "region"],
	"InputEventKey": ["physical_keycode"],
	"InputEventJoypadButton": ["button_index"],
	"InputEventJoypadMotion": ["axis", "axis_value"],
	"AudioStreamPlayer": ["stream", "pitch_scale", "volume_db", "playing", "bus"],
	"Node2D": ["position", "scale"],
	"CanvasItem": ["material"],
	"CanvasItemMaterial": ["blend_mode"],
	"Label": ["text", "horizontal_alignment"],
	"FontVariation": ["base_font", "variation_opentype"],
	"Theme": ["default_font", "default_font_size"],
	"StyleBoxFlat": ["bg_color", "border_color", "content_margin_left"],
	"Control": ["theme", "focus_mode", "custom_minimum_size", "size_flags_horizontal", "mouse_filter", "size"],
	"Button": ["text", "alignment"],
	"BaseButton": ["disabled"],
	"GridContainer": ["columns"],
	"BoxContainer": ["alignment"],
	"ColorRect": ["color"],
	"InputEventAction": ["action", "pressed"],
	"JSON": ["data"],
	"AudioStreamWAV": ["loop_mode", "loop_begin", "loop_end", "mix_rate"],
	"HBoxContainer": ["alignment"],
}
const SIGNALS := {
	"CanvasItem": ["draw"],
	"SceneTree": ["process_frame"],
	"BaseButton": ["pressed"],
	"Control": ["focus_entered", "gui_input"],
	"Input": ["joy_connection_changed"],
}
# 定数はここで参照する(無い名前ならこのスクリプトが読み込めず、API_OK が出ない)
const CONSTS := [KEY_A, KEY_D, KEY_J, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT, JOY_AXIS_LEFT_X, JOY_AXIS_TRIGGER_RIGHT,
	CanvasItemMaterial.BLEND_MODE_ADD, HORIZONTAL_ALIGNMENT_LEFT, HORIZONTAL_ALIGNMENT_CENTER, CONNECT_ONE_SHOT,
	KEY_K, JOY_BUTTON_X, HORIZONTAL_ALIGNMENT_RIGHT,
	KEY_ESCAPE, JOY_BUTTON_START, JOY_BUTTON_A, JOY_BUTTON_B, KEY_W, KEY_S, KEY_ENTER, Node.NOTIFICATION_APPLICATION_FOCUS_OUT,
	Control.PRESET_FULL_RECT, Control.FOCUS_ALL, Control.SIZE_SHRINK_CENTER, Control.MOUSE_FILTER_IGNORE, BoxContainer.ALIGNMENT_CENTER,
	AudioStreamWAV.LOOP_FORWARD]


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
