# 画面の切り替え: タイトル → 区域選択 → 面 → 結果、設定・キーの割り当て・一時停止(§2・FR-14・FR-17〜FR-19)。面は ui/stage_view.gd、画面は ui/<名前>.gd。
# 保存(save/save_store.gd)を読み、設定とキーをすぐ効かせて書く。窓のフォーカスが外れた・ゲームパッドが抜けたら一時停止(FR-17)。
# --smoke: タイトルから設定とキーを 1 つずつ変え、区域選択 → 1-1 を記録のとおり自動で遊び(途中で一時停止)→ 結果 → 区域選択、
# 続けて区域選択のボタンから 1-2〜4-3 を順に遊んで区域 4 まで開き(Phase 4)、保存を読み直して見る。
extends Node2D

const B := preload("res://core/balance.gd")
const Kit := preload("res://ui/kit.gd")
const Replay := preload("res://core/replay.gd")
const StageStore := preload("res://core/stage_store.gd")
const SaveStore := preload("res://save/save_store.gd")
const StageView := preload("res://ui/stage_view.gd")
const Title := preload("res://ui/title.gd")
const AreaSelect := preload("res://ui/area_select.gd")
const Result := preload("res://ui/result.gd")
const Settings := preload("res://ui/settings.gd")
const Keys := preload("res://ui/keys.gd")
const Pause := preload("res://ui/pause.gd")
const Bgm := preload("res://audio/bgm.gd")
const SMOKE_STAGE := "1-1"
const SMOKE_NEED := ["gobble", "bump", "scatter", "milestone", "spit", "spit_hit", "building_warn", "building_break", "time_low", "stage_end"]
const SMOKE_KEY := KEY_L  # --smoke が「左へ動く」に割り当てるキー
const SMOKE_ART := 22  # 部品 10・建物 8・邪魔物 3・背景 1 のシート(Phase 5)

# 初期の割り当て(§9.1)。[キー, ボタン, 軸, 軸の向き]。ボタン・軸の無い物は -1
const BINDINGS := {
	"move_left": [KEY_A, JOY_BUTTON_DPAD_LEFT, JOY_AXIS_LEFT_X, -1.0],
	"move_right": [KEY_D, JOY_BUTTON_DPAD_RIGHT, JOY_AXIS_LEFT_X, 1.0],
	"suck": [KEY_J, -1, JOY_AXIS_TRIGGER_RIGHT, 1.0],
	"spit": [KEY_K, JOY_BUTTON_X, -1, 0.0],
	"pause": [KEY_ESCAPE, JOY_BUTTON_START, -1, 0.0],
}
# 画面の操作に足す物(Godot の既定は矢印・Enter・Space・Esc・十字キー・左スティック。A と B ボタンが無い)
const UI_EXTRA := {
	"ui_accept": [KEY_J, JOY_BUTTON_A],
	"ui_cancel": [KEY_K, JOY_BUTTON_B],
	"ui_up": [KEY_W, -1],
	"ui_down": [KEY_S, -1],
	"ui_left": [KEY_A, -1],
	"ui_right": [KEY_D, -1],
}

var save_path := "user://save.json"  # --smoke は別の場所にする(本物の保存を触らない)
var store: SaveStore
var stage: StageView
var bgm: Bgm  # メニューの画面はタイトルの曲、面を遊んでいる間と結果・一時停止(と、そこから開いた設定)は区域の曲
var menus := CanvasLayer.new()
var screen := ""  # "title" | "areas" | "stage" | "result" | "settings" | "keys" | "pause"
var current: Control  # 今の画面(面を遊んでいる間は null)
var stage_ids: Array = []
var info := {}  # 面の id → {target, time}(区域選択に出す)
var _settings_from := ""  # 設定をどこから開いたか(戻る先)
var _pause_why := ""
# --smoke
var smoke := false
var _smoke_plan: Array = []  # [画面, 送る動作] の列。その画面が出て数フレーム後に動作を送る
var _smoke_wait := 0
var _smoke_screens := {}
var _smoke_grades: Array = []
var _smoke_menu_track_ok := true  # タイトルと区域選択の間はずっとタイトルの曲だった


static func register_inputs() -> void:
	for action: String in BINDINGS:
		if InputMap.has_action(action):
			continue
		var b: Array = BINDINGS[action]
		InputMap.add_action(action, 0.5)
		var key := InputEventKey.new()
		key.physical_keycode = b[0]
		InputMap.action_add_event(action, key)
		if int(b[1]) >= 0:
			var pad := InputEventJoypadButton.new()
			pad.button_index = b[1]
			InputMap.action_add_event(action, pad)
		if int(b[2]) >= 0:
			var axis := InputEventJoypadMotion.new()
			axis.axis = b[2]
			axis.axis_value = b[3]
			InputMap.action_add_event(action, axis)
	for action: String in UI_EXTRA:
		var e: Array = UI_EXTRA[action]
		var key := InputEventKey.new()
		key.physical_keycode = e[0]
		if not InputMap.action_has_event(action, key):
			InputMap.action_add_event(action, key)
		if int(e[1]) >= 0:
			var pad := InputEventJoypadButton.new()
			pad.button_index = e[1]
			if not InputMap.action_has_event(action, pad):
				InputMap.action_add_event(action, pad)


## 設定から演出の値へ(揺れ 0・半分・普通 → 0・0.5・1、白い光)。
static func effects_of(settings: Dictionary) -> Dictionary:
	return {"shake": float(B.SHAKE_LEVELS.get(str(settings["shake"]), 1.0)), "flash": bool(settings["flash"])}


func _ready() -> void:
	register_inputs()
	var args := Array(OS.get_cmdline_user_args()) + Array(OS.get_cmdline_args())
	smoke = "--smoke" in args
	if smoke:  # 本物の保存を触らない。前の回の残りで通らないよう、毎回消してから始める
		save_path = "user://smoke/save.json"
		for f: String in ["save.json", "save.broken.json"]:
			DirAccess.remove_absolute("user://smoke".path_join(f))
	store = SaveStore.new(save_path)
	store.load_or_new()
	stage = StageView.new()
	stage.visible = false
	stage.ended.connect(_on_ended)
	stage.load_failed.connect(_on_load_failed)
	add_child(stage)
	bgm = Bgm.new()
	add_child(bgm)
	add_child(menus)
	_apply_settings()
	apply_keys()
	stage_ids = StageStore.list_ids()
	var cat: Dictionary = StageStore.load_catalog()["catalog"]
	for id: String in stage_ids:
		var loaded := StageStore.load_stage(id, cat)
		if loaded["errors"].is_empty():
			info[id] = {"target": float(loaded["stage"]["target_size"]), "time": int(loaded["stage"]["time_seconds"])}
	Input.joy_connection_changed.connect(_on_joy_connection)
	if smoke:
		_smoke_setup()
	show_title()


func _apply_settings() -> void:
	var fx := effects_of(store.data["settings"])
	stage.set_effects(fx["shake"], fx["flash"])
	stage.sfx.set_volume(float(store.setting("sfx")))
	bgm.set_volume(float(store.setting("bgm")))  # 曲の音量は別の行(Phase 5 の決定 1)


func _set_screen(screen_name: String, node: Control) -> void:
	if current != null:  # すぐ木から外す(同じフレームの入力を古い画面が受けないように)
		menus.remove_child(current)
		current.queue_free()
	current = node
	screen = screen_name
	if node != null:
		menus.add_child(node)
		node.focus_first()
	_smoke_wait = 0


## 面を離れてメニューの画面(タイトル・区域選択)へ。曲はタイトルとメニューの曲(鳴っていれば頭から鳴り直さない)。
func _leave_stage() -> void:
	bgm.play(Bgm.MENU)
	stage.visible = false
	stage.world = null
	stage.snap = {}


func show_title() -> void:
	_leave_stage()
	var t := Title.new()
	t.setup(store.broken)
	t.chosen.connect(_on_title)
	_set_screen("title", t)


func _on_title(what: String) -> void:
	match what:
		"start":
			show_areas("")
		"settings":
			show_settings("title")
		"quit":
			get_tree().quit(0)


func show_areas(focus_id: String, error: String = "") -> void:
	_leave_stage()
	var a := AreaSelect.new()
	a.setup(stage_ids, info, store, focus_id, error)
	a.chosen.connect(_on_areas)
	_set_screen("areas", a)


func _on_areas(what: String) -> void:
	if what.begins_with("stage:"):
		play(what.trim_prefix("stage:"))
	elif what == "back":
		show_title()


func play(id: String) -> void:
	_set_screen("stage", null)
	stage.visible = true
	bgm.play(int(id.split("-")[0]))
	if smoke:
		var rec := Replay.load_replay(id)
		stage.start(id, int(rec.get("seed", 1)), Replay.expand(rec.get("inputs", [])))
	else:
		stage.start(id)


## 面を読めない(§10): 理由を出して区域選択へ。
func _on_load_failed(message: String) -> void:
	show_areas(stage.stage_id, message)


func show_settings(from: String) -> void:
	_settings_from = from
	var s := Settings.new()
	s.setup(store.data["settings"], from == "pause")
	s.setting_changed.connect(_on_setting_changed)
	s.chosen.connect(_on_settings)
	_set_screen("settings", s)


## 設定はすぐ効いて保存される(FR-18)。
func _on_setting_changed(key: String, value: Variant) -> void:
	store.set_setting(key, value)
	_apply_settings()


func _on_settings(what: String) -> void:
	if what == "keys":
		show_keys("")
	elif _settings_from == "pause":
		pause(_pause_why)
	else:
		show_title()


# --- キーの割り当て(FR-19) ---------------------------------------------------

func key_of(action: String) -> int:
	return store.key_of(action, BINDINGS[action][0])


## 保存の割り当てを InputMap に入れる(キーボードのキーだけ差し替える。ゲームパッドはそのまま)。
func apply_keys() -> void:
	for action: String in Keys.ACTIONS:
		for e: InputEvent in InputMap.action_get_events(action):
			if e is InputEventKey:
				InputMap.action_erase_event(action, e)
		var k := InputEventKey.new()
		k.physical_keycode = key_of(action) as Key
		InputMap.action_add_event(action, k)


## action に code を割り当てる。他の動作が同じキーなら、その動作に action の前のキーを渡す(入れ替え)。
func set_key(action: String, code: int) -> void:
	var keys := {}
	for a: String in Keys.ACTIONS:
		keys[a] = key_of(a)
	var old: int = keys[action]
	for a: String in Keys.ACTIONS:
		if a != action and keys[a] == code:
			keys[a] = old
	keys[action] = code
	store.set_keys(keys)
	apply_keys()


func show_keys(focus_action: String) -> void:
	var names := {}
	for a: String in Keys.ACTIONS:
		names[a] = OS.get_keycode_string(key_of(a) as Key)
	var k := Keys.new()
	k.setup(names, _settings_from == "pause", focus_action)
	k.chosen.connect(_on_keys)
	k.key_chosen.connect(func(action: String, code: int) -> void:
		set_key(action, code)
		show_keys.call_deferred(action))
	_set_screen("keys", k)


func _on_keys(what: String) -> void:
	match what:
		"reset":
			store.set_keys({})
			apply_keys()
			show_keys("")
		"cancel":
			show_keys.call_deferred("")
		_:
			show_settings(_settings_from)


# --- 一時停止(FR-17) ---------------------------------------------------------

## 面を遊んでいる時だけ効く。why: "key"(自分で)・"focus"(窓)・"pad"(ゲームパッドが抜けた)。
func pause(why: String) -> void:
	if not screen in ["stage", "settings", "keys"] or stage.world == null or stage.world.state() != "playing":
		return
	_pause_why = why
	stage.paused = true
	var p := Pause.new()
	p.setup(why)
	p.chosen.connect(_on_pause)
	_set_screen("pause", p)


func _on_pause(what: String) -> void:
	match what:
		"resume":
			_set_screen("stage", null)
			stage.resume()
		"restart":
			play(stage.stage_id)
		"settings":
			show_settings("pause")
		"areas":
			show_areas(stage.stage_id)


func _unhandled_input(event: InputEvent) -> void:
	if screen == "stage" and event.is_action_pressed("pause", false):
		get_viewport().set_input_as_handled()
		pause("key")


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and screen == "stage" and not smoke:
		pause("focus")


func _on_joy_connection(_device: int, connected: bool) -> void:
	if not connected and screen == "stage":
		pause("pad")


# --- 結果 ---------------------------------------------------------------------

## 時間切れ: 記録して結果の画面を面の上に出す(FR-13・FR-14)。
func _on_ended(r: Dictionary) -> void:
	var id: String = stage.stage_id
	var nxt := _next_in_area(id)
	var area := int(id.split("-")[0])
	var opens_area := nxt == "" and stage_ids.any(func(s: String) -> bool: return int(s.split("-")[0]) == area + 1)  # 最後の区域の後は開かない
	var saved := store.record_result(id, r["grade"], float(r["size"]), opens_area)
	_smoke_grades.append(r["grade"])
	var res := Result.new()
	res.setup(id, r, saved, nxt, nxt != "" and store.stage_open(nxt, stage_ids))
	res.chosen.connect(_on_result.bind(id))
	_set_screen("result", res)


func _on_result(what: String, id: String) -> void:
	match what:
		"next":
			play(_next_in_area(id))
		"retry":
			play(id)
		"areas", "back":
			show_areas(id)


## 同じ区域の次の面の id(区域の最後なら "")。
func _next_in_area(id: String) -> String:
	var i := stage_ids.find(id)
	if i < 0 or i + 1 >= stage_ids.size() or stage_ids[i + 1].split("-")[0] != id.split("-")[0]:
		return ""
	return stage_ids[i + 1]


# --- --smoke -------------------------------------------------------------------

func _smoke_setup() -> void:
	get_tree().create_timer(B.SMOKE_TIMEOUT_SECONDS).timeout.connect(_smoke_end.bind(false))
	# タイトル → 設定: 揺れと曲の音量を 1 つずつ変える → キーの割り当て: 左へ動くを L に → 戻る 2 回 → はじめる → 区域選択の 1-1
	_smoke_plan = [["title", "ui_down"], ["title", "ui_accept"], ["settings", "pick:set_shake"], ["settings", "pick:set_bgm"],
		["settings", "pick:keys"], ["keys", "ui_accept"], ["keys", "key"],
		["keys", "ui_cancel"], ["settings", "ui_cancel"], ["title", "ui_accept"], ["areas", "ui_accept"],
		["stage", "pause"], ["pause", "ui_accept"],  # 1-1 の途中で止めて、つづける
		["result", "ui_down"], ["result", "ui_down"], ["result", "ui_accept"]]  # 次の面へ・もう一度・区域選択へ の 3 つ目
	for id: String in stage_ids.slice(1):  # 残りの面を区域選択のボタンから順に(開いていなければ止まって失敗)
		_smoke_plan += [["areas", "pick:stage_" + id], ["result", "pick:areas"]]
	_smoke_plan.append(["areas", "end"])


func _process(_delta: float) -> void:
	if not smoke or _smoke_plan.is_empty():
		return
	_smoke_screens[screen] = true
	if screen in ["title", "areas"] and bgm.current != Bgm.TRACKS[Bgm.MENU]:
		_smoke_menu_track_ok = false
	var step: Array = _smoke_plan[0]
	if screen != step[0]:
		return
	if current != null and current.has_method("accepting") and not current.accepting():
		return
	_smoke_wait += 1
	if _smoke_wait < B.SMOKE_MENU_FRAMES:
		return
	_smoke_plan.pop_front()
	_smoke_wait = 0
	if step[1] == "end":
		_smoke_end(true)
		return
	if step[1].begins_with("pick:"):  # その名前のボタンを選んで決定(選べないボタンなら押さない → 時間切れで失敗)
		var b: Button = current.find_child(step[1].trim_prefix("pick:"), true, false) if current != null else null
		if b == null or b.disabled:
			push_warning("smoke: %s を押せない" % step[1])
			return
		b.grab_focus()
		step[1] = "ui_accept"
	if step[1] == "key":
		for pressed: bool in [true, false]:
			var k := InputEventKey.new()
			k.physical_keycode = SMOKE_KEY
			k.pressed = pressed
			Input.parse_input_event(k)
		return
	for pressed: bool in [true, false]:
		var ev := InputEventAction.new()
		ev.action = step[1]
		ev.pressed = pressed
		Input.parse_input_event(ev)


func _smoke_end(finished: bool) -> void:
	if not smoke:
		return
	smoke = false
	var c: Dictionary = stage.counts
	var saved := SaveStore.new(save_path)  # 書いた保存を読み直して見る
	saved.load_or_new()
	var best := saved.stage_best(SMOKE_STAGE)
	var nxt := _next_in_area(SMOKE_STAGE)
	var font := load(Kit.FONT_PATH) as FontFile
	var font_ok: bool = font != null and font.has_char("竜".unicode_at(0)) \
		and ProjectSettings.get_setting("gui/theme/custom_font") == Kit.FONT_PATH
	print("SMOKE first=%s(数えは 12 面の合計) pull=%d gobble=%d bump=%d scatter=%d milestone=%d late_gobble=%d spit=%d spit_hit=%d warn=%d break=%d time_low=%d end=%d" % [
		SMOKE_STAGE, c.get("pull", 0), c.get("gobble", 0), c.get("bump", 0), c.get("scatter", 0), c.get("milestone", 0), stage.late_gobbles,
		c.get("spit", 0), c.get("spit_hit", 0), c.get("building_warn", 0), c.get("building_break", 0), c.get("time_low", 0), c.get("stage_end", 0)])
	print("SMOKE grades=%s orbit_max=%d sfx=%d draws=%d painted=%d top=%d hazards_drawn=%d water_frames=%d wind_frames=%d font=%s" % [
		"".join(_smoke_grades), stage.orbit_max_seen, stage.sfx.played, stage.draws, stage.painted, stage.top_draws, stage.hazard_draws,
		stage.water_frames, stage.wind_frames, font_ok])
	print("SMOKE screens=%s saved=%s next=%s next_open=%s shake=%s key_left=%s stages=%d" % [",".join(_smoke_screens.keys()), best, nxt,
		saved.stage_open(nxt, stage_ids), saved.setting("shake"), OS.get_keycode_string(saved.key_of("move_left", KEY_A) as Key), stage_ids.size()])
	var recorded := stage_ids.filter(func(id: String) -> bool: return not saved.stage_best(id).is_empty())
	print("SMOKE areas_open=%d recorded=%d/%d last_open=%s bgm_loaded=%d bgm_started=%d bgm_volume=%.2f" % [saved.areas_open(), recorded.size(),
		stage_ids.size(), saved.stage_open(stage_ids[-1], stage_ids), bgm.loaded, bgm.started, bgm.volume])
	var drawn: Array = stage.sprite_draws.keys()
	drawn.sort()
	print("SMOKE art_loaded=%d big_marks=%d drawn=%s draw=%s" % [stage.art_loaded, stage.big_marks, ",".join(drawn), stage.draw_stats()])
	var ok: bool = finished and not saved.broken
	# 部品 10・建物 8・邪魔物 3・背景 1 のシートが exe に入っていて読め、4 区域の背景・建物の予兆の絵・止まった放水車・壊れた防風壁を描いた
	ok = ok and stage.art_loaded == SMOKE_ART and stage.big_marks > 0
	ok = ok and ["bg/a1", "bg/a2", "bg/a3", "bg/a4", "water_truck/stopped", "windbreak/broken", "fan/spin", "shed/crack"].all(
		func(k: String) -> bool: return stage.sprite_draws.has(k)) and _smoke_grades.size() == stage_ids.size() and not "C" in _smoke_grades
	# 曲は 5 つ読めて、区域の曲は面ごとに・タイトルの曲は区域選択へ戻るたびに頭から(メニューの画面の間では鳴り直さない)
	ok = ok and saved.areas_open() == 4 and recorded.size() == stage_ids.size() and bgm.loaded == 5 and bgm.started == stage_ids.size() * 2 + 1
	ok = ok and _smoke_menu_track_ok
	ok = ok and int(c.get("gobble", 0)) >= 100 and stage.late_gobbles >= 1 and SMOKE_NEED.all(func(k: String) -> bool: return int(c.get(k, 0)) >= 1)
	ok = ok and stage.orbit_max_seen <= B.ORBIT_MAX and stage.draws > 0 and stage.painted > 0 and stage.top_draws > 0 \
		and stage.hazard_draws > 0 and stage.water_frames > 0 and stage.wind_frames > 0 and font_ok
	ok = ok and best.get("grade", "") == _smoke_grades[0] and (nxt == "" or saved.stage_open(nxt, stage_ids))
	ok = ok and saved.setting("shake") == "0" and saved.key_of("move_left", KEY_A) == SMOKE_KEY
	ok = ok and absf(float(saved.setting("bgm")) - 0.9) < 0.001 and absf(bgm.volume - 0.9) < 0.001  # 曲の音量の行(0.8 → 0.9)
	for s: String in ["title", "settings", "keys", "areas", "stage", "pause", "result"]:
		ok = ok and _smoke_screens.has(s)
	if ok:
		print("SMOKE_OK")
	get_tree().quit(0 if ok else 1)
