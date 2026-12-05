# キーの割り当ての画面(FR-19、キーボードだけ): 動作のボタンを決定すると、次に押したキーを key_chosen(動作, キー) で知らせる。
# Esc(ゲームパッドは B)で待つのをやめる。「初期に戻す」は chosen("reset")、戻るは chosen("back")。入れ替えと保存は main がやる。
# 写し元: rubble-route の ui/settings.gd(コミット 7df1cc5)のキーの割り当ての所を、knock-chain の画面の形(screen.gd)にした。
extends "res://ui/screen.gd"

const S := preload("res://core/strings.gd")
const ACTIONS := ["move_left", "move_right", "suck", "spit"]

signal key_chosen(action: String, keycode: int)

var waiting := ""  # キーを待っている動作
var _buttons := {}


## names は動作 → 今のキーの名前。focus_action のボタンを最初に選ぶ。
func setup(names: Dictionary, shaded: bool, focus_action: String) -> void:
	backdrop(Kit.C_SHADE if shaded else Kit.C_BG)
	add_label(S.KEYS, 40, Kit.C_FOCUS, 800)
	for action: String in ACTIONS:
		var b := Kit.button("key_" + action, S.KEY_LINE % [S.ACTION_NAMES[action], names[action]], 26, 760.0)
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		b.pressed.connect(_wait.bind(action))
		box.add_child(b)
		_buttons[action] = b
		if first_focus == null or action == focus_action:
			first_focus = b
	add_label(S.KEYS_HINT, 18, Kit.C_DIM)
	add_button("reset", S.KEYS_RESET).custom_minimum_size.x = 320
	add_button("back", S.BACK).custom_minimum_size.x = 240


func _wait(action: String) -> void:
	waiting = action
	_buttons[action].text = S.KEY_WAIT % S.ACTION_NAMES[action]


func _input(event: InputEvent) -> void:
	# キーを待っている間は、次に押したキー(Esc 以外)を割り当てる。ボタンの決定より先に取る
	if waiting == "" or not event.is_pressed() or event.is_echo():
		return
	if event is InputEventKey:
		get_viewport().set_input_as_handled()
		var action := waiting
		waiting = ""
		var code := (event as InputEventKey).physical_keycode
		if code == KEY_ESCAPE:
			chosen.emit("cancel")
		else:
			key_chosen.emit(action, int(code))
	elif event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		waiting = ""
		chosen.emit("cancel")
