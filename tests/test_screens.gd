# 画面のテスト(窓なし): ゲームパッドの A でフォーカス中のボタンが押される・B で戻る・窓のフォーカスが外れた/パッドが抜けたら一時停止(FR-17)・
# 止めている間は面が進まず、つづけた直後に止める前の「吐く」を出さない・結果の画面は開いてすぐの入力を捨てる・読めない面は区域選択へ(§10)・
# 設定とキーはすぐ効いて保存される(FR-18・FR-19)・時間切れで記録して次の面が開く(FR-14)。保存は user://test_main/(本物を触らない)。
extends "res://tests/suite.gd"

const B := preload("res://core/balance.gd")
const Main := preload("res://ui/main.gd")
const SaveStore := preload("res://save/save_store.gd")
const AreaSelect := preload("res://ui/area_select.gd")
const DIR := "user://test_main"


## save_text を渡すと、その中身の save.json を置いてから起動する(古い形の保存を読むテスト)。
static func make_main(save_text: String = "") -> Main:
	DirAccess.make_dir_recursive_absolute(DIR)
	for f: String in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(DIR.path_join(f))
	if not save_text.is_empty():
		var f := FileAccess.open(DIR.path_join("save.json"), FileAccess.WRITE)
		f.store_string(save_text)
		f.close()
	var m := Main.new()
	m.save_path = DIR.path_join("save.json")
	(Engine.get_main_loop() as SceneTree).root.add_child(m)
	return m


static func press(m: Main, ev: InputEvent) -> void:
	for pressed: bool in [true, false]:
		var e: InputEvent = ev.duplicate()
		e.set("pressed", pressed)
		m.get_viewport().push_input(e)


static func pad(button: JoyButton) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	return e


static func key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	return e


func test_pad_a_presses_focused_button_and_b_goes_back() -> bool:
	var m := make_main()
	eq(m.screen, "title", "タイトルから始まる")
	press(m, pad(JOY_BUTTON_A))
	eq(m.screen, "areas", "A ボタンで「はじめる」が押される")
	press(m, pad(JOY_BUTTON_A))
	eq(m.screen, "stage", "区域選択で A")
	eq(m.stage.stage_id, "1-1", "最初に選んでいる面")
	ok(m.stage.world != null and m.stage.visible, "面が始まる")
	m.free()
	m = make_main()
	press(m, pad(JOY_BUTTON_A))
	press(m, pad(JOY_BUTTON_B))
	eq(m.screen, "title", "B ボタンで戻る")
	press(m, key(KEY_J))
	eq(m.screen, "areas", "キーボードの J でも決定")
	press(m, key(KEY_K))
	eq(m.screen, "title", "キーボードの K でも戻る")
	m.free()
	return true


func test_locked_stage_cannot_be_chosen() -> bool:
	var m := make_main()
	m.show_areas("")
	var b: Button = m.current.find_child("stage_1-2", true, false)
	ok(b != null and b.disabled, "1-1 で目標に届くまで 1-2 は選べない")
	ok(not (m.current.find_child("stage_1-1", true, false) as Button).disabled, "1-1 は選べる")
	m.free()
	return true


func test_auto_pause_on_focus_out_and_pad_unplug() -> bool:
	var m := make_main()
	m.play("1-1")
	m.stage._process(0.1)
	var t0: int = m.stage.world.tick
	ok(t0 > 0, "面が進む")
	# 本物の窓では、木の根から propagate_notification の中で届く(その間は add_child できない木がある。TrickTrail で固まった)
	m.get_tree().root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	eq(m.screen, "pause", "窓のフォーカスが外れたら止まる")
	ok(m.current != null and m.current.is_inside_tree(), "一時停止の画面が木に入っている")
	ok(m.stage.paused, "面が止まる")
	m.stage._process(0.5)
	eq(m.stage.world.tick, t0, "止めている間は進まない")
	m.stage._spit_latch = true  # 止める前に押した「吐く」(K で一時停止を抜けると、その K が残りうる)
	m._on_pause("resume")
	eq(m.screen, "stage", "つづける")
	ok(not m.stage._spit_latch, "つづけた直後に吐かない")
	m.stage._process(0.05)
	ok(m.stage.world.tick > t0 and m.stage.world.tick <= t0 + 7, "また進む(止めていた間の時間は貯めない): %d" % (m.stage.world.tick - t0))
	m._on_joy_connection(0, false)
	eq(m.screen, "pause", "ゲームパッドが抜けたら止まる")
	m._on_pause("resume")
	m._on_joy_connection(0, true)
	eq(m.screen, "stage", "つながった時は止めない")
	var esc := InputEventAction.new()
	esc.action = "pause"
	esc.pressed = true
	m.get_viewport().push_input(esc)
	eq(m.screen, "pause", "Esc で止まる")
	m.get_viewport().push_input(esc)
	eq(m.screen, "stage", "もう一度 Esc でつづける")
	m.show_title()
	m.get_tree().root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	eq(m.screen, "title", "面の外では止めない")
	m.free()
	return true


func test_k_held_through_resume_does_not_spit() -> bool:
	# K(戻る)で一時停止を抜けた時、その K はまだ押されている。離すまで吐かない。面の始まり(結果の画面の K)も同じ
	var m := make_main()
	m.play("1-1")
	m.stage.world.twister.by_kind["can"] = [1, 0.06]  # 吐ける物を持たせる
	m.stage.world.twister.mass = 0.06
	m.stage._process(0.05)
	m.pause("key")
	Input.action_press("spit")
	m._on_pause("resume")
	m.stage._process(0.05)
	m.stage._process(0.05)
	eq(int(m.stage.counts.get("spit", 0)), 0, "押したままの K では吐かない")
	Input.action_release("spit")
	m.stage._process(0.05)
	Input.action_press("spit")
	m.stage._process(0.05)
	m.stage._process(0.05)
	Input.action_release("spit")
	eq(int(m.stage.counts.get("spit", 0)), 1, "離してから押し直すと吐く")
	m.free()
	return true


func test_bad_stage_goes_back_to_area_select() -> bool:
	var m := make_main()
	m.play("7-7")
	ok(m.stage.world == null, "読み込まない")
	eq(m.screen, "areas", "区域選択へ戻る(§10)")
	var shown := false
	for l: Node in m.current.find_children("*", "Label", true, false):
		if "7-7" in (l as Label).text:
			shown = true
	ok(shown, "理由を出す")
	m.free()
	return true


func test_settings_apply_now_and_save() -> bool:
	var m := make_main()
	m.show_settings("title")
	var s: Control = m.current
	s.step("shake", 1)  # 普通 → なし
	s.step("flash", 1)
	s.step("sfx", -1)
	eq(m.stage.fx.shake_scale, 0.0, "揺れ 0 がすぐ効く")
	eq(m.stage.fx.flash_on, false, "光なしがすぐ効く")
	ok(absf(m.stage.sfx.volume - 0.7) < 0.001, "音量がすぐ効く")
	s.step("shake", 1)
	eq(m.stage.fx.shake_scale, 0.5, "半分")
	var again := SaveStore.new(m.save_path)
	again.load_or_new()
	eq(again.setting("shake"), "half", "揺れが保存される")
	eq(again.setting("flash"), false, "光が保存される")
	m.free()
	eq(Main.effects_of({"shake": "half", "flash": true}), {"shake": 0.5, "flash": true}, "半分")
	eq(Main.effects_of({"shake": "full", "flash": false}), {"shake": 1.0, "flash": false}, "普通・光なし")
	return true


func test_keys_rebind_swap_and_save() -> bool:
	var m := make_main()
	m.show_settings("title")
	m.show_keys("")
	m.set_key("suck", KEY_L)
	ok(InputMap.action_has_event("suck", key(KEY_L)) and not InputMap.action_has_event("suck", key(KEY_J)), "吸うが L になる")
	m.set_key("spit", KEY_L)
	eq(m.key_of("spit"), KEY_L, "吐くを L に")
	eq(m.key_of("suck"), KEY_K, "同じキーだった吸うは、吐くの前のキー K と入れ替わる")
	var pads := InputMap.action_get_events("spit").filter(func(e: InputEvent) -> bool: return e is InputEventJoypadButton)
	eq(pads.size(), 1, "ゲームパッドの割り当ては残る")
	var again := SaveStore.new(m.save_path)
	again.load_or_new()
	eq(again.key_of("spit", KEY_K), KEY_L, "保存される")
	m._on_keys("reset")
	eq(m.key_of("suck"), KEY_J, "初期に戻す")
	ok(InputMap.action_has_event("spit", key(KEY_K)), "InputMap も戻る")
	m.free()
	return true


func test_ended_records_and_opens_next_stage() -> bool:
	var m := make_main()
	m.play("1-1")
	m._on_ended({"size": 4.0, "mass": 30.0, "target": 3.0, "grade": "B", "rows": [["can", 3, 0.18]], "biggest": "can"})
	eq(m.screen, "result", "結果の画面")
	eq(m.store.stage_best("1-1")["grade"], "B", "記録した")
	ok(m.store.stage_open("1-2", m.stage_ids), "次の面が開く")
	ok(m.current.find_child("next", true, false) != null, "次の面へ のボタン")
	press(m, key(KEY_K))
	eq(m.screen, "result", "開いてすぐの K(吐くの連打)は捨てる")
	m.current.opened_at -= B.RESULT_WAIT_MS
	press(m, key(KEY_K))
	eq(m.screen, "areas", "待った後の K で区域選択へ")
	m._on_result("next", "1-1")
	eq(m.stage.stage_id, "1-2", "次の面へ")
	m.free()
	m = make_main()
	m.play("1-1")
	m._on_ended({"size": 2.0, "mass": 5.0, "target": 3.0, "grade": "C", "rows": [], "biggest": ""})
	ok(not m.store.stage_open("1-2", m.stage_ids), "C では開かない")
	ok(m.current.find_child("next", true, false) == null, "次の面へ のボタンは無い")
	m.free()
	return true


func test_area_select_shows_locked_areas_and_fits() -> bool:
	# 作った区域は開く前から出す(Phase 4 の決定)。4 区域 x 3 面が 1280x720 に収まり、開いていない区域の面は選べない
	var ids := []
	for a in range(1, 5):
		for n in range(1, 4):
			ids.append("%d-%d" % [a, n])
	var store := SaveStore.new(DIR.path_join("layout.json"))
	store.data = SaveStore.fresh()
	var s: Control = AreaSelect.new()
	s.setup(ids, {}, store, "", "面 x を読み込めないので、区域選択に戻りました: 長い理由の行")
	for id: String in ids:
		var b: Button = s.find_child("stage_" + id, true, false)
		ok(b != null, "%s のボタンがある" % id)
		if b != null:
			eq(b.disabled, id != "1-1", "%s は開いていれば選べる" % id)
	var need: Vector2 = s.box.get_combined_minimum_size()
	ok(need.x <= B.SCREEN_W and need.y <= B.SCREEN_H, "区域選択が画面に収まる(%s)" % need)
	s.free()
	return true


func test_last_area_does_not_open_a_missing_area() -> bool:
	var m := make_main()
	var last: String = m.stage_ids[-1]
	m.store.data["areas_open"] = int(last.split("-")[0])
	m.play(last)
	m._on_ended({"size": 40.0, "mass": 300.0, "target": 3.0, "grade": "S", "rows": [], "biggest": ""})
	eq(m.store.areas_open(), int(last.split("-")[0]), "最後の区域の最後の面の後に、無い区域を開かない")
	ok(not m.current.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text == preload("res://core/strings.gd").RESULT_AREA_OPEN),
		"「次の区域が開いた」を出さない")
	m.free()
	return true


func test_old_save_without_bgm_volume_uses_default() -> bool:
	# 0.4.0 までの保存(settings に曲の音量 bgm が無い)で起動すると、壊れた扱いにせず既定で埋める(Phase 5 の決定 1)
	var old := JSON.stringify({"version": 1, "areas_open": 2, "stages": {"1-1": {"grade": "A", "best_size": 4.2}},
		"settings": {"sfx": 0.4, "shake": "half", "flash": false}, "keys": {}})
	var m := make_main(old)
	ok(not m.store.broken, "壊れた扱いにしない")
	eq(m.store.areas_open(), 2, "記録は残る")
	ok(absf(float(m.store.setting("bgm")) - float(SaveStore.fresh()["settings"]["bgm"])) < 0.001, "曲の音量は既定")
	ok(absf(float(m.store.setting("sfx")) - 0.4) < 0.001, "効果音の音量は保存の値")
	ok(absf(m.bgm.volume - float(SaveStore.fresh()["settings"]["bgm"])) < 0.001, "曲に既定の音量が効く")
	m.free()
	return true


func test_bgm_volume_zero_mutes_bgm_bus_only() -> bool:
	var m := make_main()
	m.show_settings("title")
	var s: Control = m.current
	for i in 10:
		s.step("bgm", -1)
	var i := AudioServer.get_bus_index(preload("res://audio/bgm.gd").BUS)
	ok(i >= 0 and AudioServer.is_bus_mute(i), "曲の音量 0 で母線 Bgm が無音")
	ok(m.stage.sfx.volume > 0.0, "効果音の音量は変わらない")
	var again := SaveStore.new(m.save_path)
	again.load_or_new()
	eq(float(again.setting("bgm")), 0.0, "曲の音量 0 が保存される")
	s.step("bgm", 1)
	ok(not AudioServer.is_bus_mute(i), "上げると鳴る")
	m.free()
	return true


func test_settings_screen_fits() -> bool:
	# 行が 4 つ(効果音の音量・曲の音量・揺れ・白い光)+ キーの割り当て・説明・戻る が 1280x720 に収まる
	var m := make_main()
	m.show_settings("title")
	var s: Control = m.current
	for k: String in ["set_sfx", "set_bgm", "set_shake", "set_flash", "keys", "back"]:
		ok(s.find_child(k, true, false) != null, "%s がある" % k)
	var need: Vector2 = s.box.get_combined_minimum_size()
	ok(need.x <= B.SCREEN_W and need.y <= B.SCREEN_H, "設定の画面が画面に収まる(%s)" % need)
	m.free()
	return true
