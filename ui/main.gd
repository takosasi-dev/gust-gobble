# Phase 1 の入口: 入力の動作名を登録し(キーボードとゲームパッド、§9.1)、面 1-1 の画面(ui/stage_view.gd)を開く。
# 起動引数 --shake=0|half|full・--no-flash(設定の画面は Phase 3)。写し元: knock-chain の ui/main.gd(コミット 533c192)の形。
# --smoke: 1-1 を記録(data/replays/1-1.json)のとおり自動で遊び、期待した events が出たら SMOKE_OK と終了コード 0。
extends Node2D

const B := preload("res://core/balance.gd")
const Replay := preload("res://core/replay.gd")
const StageView := preload("res://ui/stage_view.gd")
const FIRST_STAGE := "1-1"

# 初期の割り当て(§9.1)。[キー, ボタン, 軸, 軸の向き]。吐く・一時停止は Phase 2 以降
const BINDINGS := {
	"move_left": [KEY_A, JOY_BUTTON_DPAD_LEFT, JOY_AXIS_LEFT_X, -1.0],
	"move_right": [KEY_D, JOY_BUTTON_DPAD_RIGHT, JOY_AXIS_LEFT_X, 1.0],
	"suck": [KEY_J, -1, JOY_AXIS_TRIGGER_RIGHT, 1.0],
}

var stage: StageView
var smoke := false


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
		var axis := InputEventJoypadMotion.new()
		axis.axis = b[2]
		axis.axis_value = b[3]
		InputMap.action_add_event(action, axis)


func _ready() -> void:
	register_inputs()
	var args := Array(OS.get_cmdline_user_args()) + Array(OS.get_cmdline_args())
	smoke = "--smoke" in args
	stage = StageView.new()
	for a: String in args:
		if a.begins_with("--shake="):
			stage.fx.shake_scale = float(B.SHAKE_LEVELS.get(a.trim_prefix("--shake="), 1.0))
		elif a == "--no-flash":
			stage.fx.flash_on = false
	add_child(stage)
	if smoke:
		var rec := Replay.load_replay(FIRST_STAGE)
		stage.start(FIRST_STAGE, int(rec.get("seed", 1)), Replay.expand(rec.get("inputs", [])))
		stage.replay_done.connect(_smoke_end.bind(true), CONNECT_ONE_SHOT)
		get_tree().create_timer(B.SMOKE_TIMEOUT_SECONDS).timeout.connect(_smoke_end.bind(false))
	else:
		stage.start(FIRST_STAGE)


func _smoke_end(finished: bool) -> void:
	var c: Dictionary = stage.counts
	var w := stage.world
	var size := w.twister.size if w != null else 0.0
	print("SMOKE stage=%s ticks=%d pull=%d gobble=%d bump=%d scatter=%d milestone=%d late_gobble=%d size=%.2f orbit_max=%d sfx=%d draws=%d painted=%d top=%d" % [
		FIRST_STAGE, w.tick if w != null else 0, c.get("pull", 0), c.get("gobble", 0), c.get("bump", 0), c.get("scatter", 0),
		c.get("milestone", 0), stage.late_gobbles, size, stage.orbit_max_seen, stage.sfx.played, stage.draws, stage.painted, stage.top_draws])
	var ok: bool = finished and w != null and int(c.get("gobble", 0)) >= 100 and int(c.get("bump", 0)) >= 1 \
		and stage.late_gobbles >= 1 and int(c.get("milestone", 0)) >= 1 and stage.orbit_max_seen <= B.ORBIT_MAX and stage.draws > 0 and stage.painted > 0 and stage.top_draws > 0
	if ok:
		print("SMOKE_OK")
	get_tree().quit(0 if ok else 1)
