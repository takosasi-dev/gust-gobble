# Phase 2 の入口: 入力の動作名を登録し(キーボードとゲームパッド、§9.1)、面 1-1 の画面(ui/stage_view.gd)を開く。
# 起動引数 --shake=0|half|full・--no-flash(設定の画面は Phase 3)。写し元: knock-chain の ui/main.gd(コミット 533c192)の形。
# --smoke: 1-1 を記録(data/replays/1-1.json)のとおり時間切れまで自動で遊び、期待した events と結果の画面が出て、やり直せたら SMOKE_OK と終了コード 0。
extends Node2D

const B := preload("res://core/balance.gd")
const Replay := preload("res://core/replay.gd")
const StageView := preload("res://ui/stage_view.gd")
const FIRST_STAGE := "1-1"
const SMOKE_NEED := ["gobble", "bump", "scatter", "milestone", "spit", "spit_hit", "building_warn", "building_break", "time_low", "stage_end"]

# 初期の割り当て(§9.1)。[キー, ボタン, 軸, 軸の向き]。軸の無い物は -1。一時停止は Phase 3
const BINDINGS := {
	"move_left": [KEY_A, JOY_BUTTON_DPAD_LEFT, JOY_AXIS_LEFT_X, -1.0],
	"move_right": [KEY_D, JOY_BUTTON_DPAD_RIGHT, JOY_AXIS_LEFT_X, 1.0],
	"suck": [KEY_J, -1, JOY_AXIS_TRIGGER_RIGHT, 1.0],
	"spit": [KEY_K, JOY_BUTTON_X, -1, 0.0],
}

var stage: StageView
var smoke := false
var _ending := false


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


## 記録を流し終えたら、結果の画面を数フレーム描かせてから数を出し、やり直して新しい面が始まるかを見る。
func _smoke_end(finished: bool) -> void:
	if _ending:
		return
	_ending = true
	for i in 3:
		await get_tree().process_frame
	var c: Dictionary = stage.counts
	var w := stage.world
	var size := w.twister.size if w != null else 0.0
	var grade := w.grade if w != null else ""
	print("SMOKE stage=%s ticks=%d pull=%d gobble=%d bump=%d scatter=%d milestone=%d late_gobble=%d spit=%d spit_hit=%d warn=%d break=%d time_low=%d end=%d" % [
		FIRST_STAGE, w.tick if w != null else 0, c.get("pull", 0), c.get("gobble", 0), c.get("bump", 0), c.get("scatter", 0),
		c.get("milestone", 0), stage.late_gobbles, c.get("spit", 0), c.get("spit_hit", 0), c.get("building_warn", 0),
		c.get("building_break", 0), c.get("time_low", 0), c.get("stage_end", 0)])
	print("SMOKE size=%.2f grade=%s state=%s orbit_max=%d sfx=%d draws=%d painted=%d top=%d hazards_drawn=%d water_frames=%d wind_frames=%d result_draws=%d" % [
		size, grade, w.state() if w != null else "", stage.orbit_max_seen, stage.sfx.played, stage.draws, stage.painted, stage.top_draws,
		stage.hazard_draws, stage.water_frames, stage.wind_frames, stage.result_draws])
	var ok: bool = finished and w != null and w.state() == "ended" and int(c.get("gobble", 0)) >= 100 and stage.late_gobbles >= 1 \
		and SMOKE_NEED.all(func(k: String) -> bool: return int(c.get(k, 0)) >= 1) and grade != "C" \
		and stage.orbit_max_seen <= B.ORBIT_MAX and stage.draws > 0 and stage.painted > 0 and stage.top_draws > 0 \
		and stage.hazard_draws > 0 and stage.water_frames > 0 and stage.wind_frames > 0 and stage.result_draws > 0
	# やり直し: 結果の画面から同じ面を最初から
	stage.retry()
	for i in 3:
		await get_tree().process_frame
	var again := stage.world
	var retried := again != null and again != w and again.state() == "playing" and again.tick < B.TICK_HZ and again.twister.mass == 0.0
	print("SMOKE retry=%s tick=%d" % [retried, again.tick if again != null else -1])
	if ok and retried:
		print("SMOKE_OK")
	get_tree().quit(0 if ok and retried else 1)
