# 【窓を出す】本物の GPU で面の画面を確かめる台本(tools/gd.py からは呼ばない。gd.py は窓を出さない)。保存は読まず書かない。
# 面の画面(ui/stage_view.gd)を bot(tests/bot.gd)に実速で遊ばせる(経った時間ぶん step、1 フレームの上限は balance と同じ)。
# 開始の秒までは描かずに step だけ回して早送りし、そこからコマ数だけ描く。区域の曲と効果音も鳴らす。
#   撮る: Godot --path . --resolution 1280x720 --write-movie <dir>/f.png --fixed-fps 60 --script res://tools/window_check.gd -- shots <面> <開始秒> <コマ数>
#         (録画の 1 コマ = 1/60 秒。弾き・揺れ・区切りが出たコマを MARK で印字する。光と揺れは壁時計の ms で動くので、録画ではコマ数が実際とずれる)
#   測る: Godot --path . --resolution 1280x720 --script res://tools/window_check.gd -- perf <面> <開始秒> <コマ数>
#         (録画なし・垂直同期を切る。フレームの間隔と、描画の CPU・GPU の時間の中央・p99 を出す)
#   窓の大きさ: Godot --path . --resolution 960x540 --script res://tools/window_check.gd -- menu <出力の dir>
#         (録画は窓の大きさに関係なく 1280x720 になるので、画面を窓の画素のまま PNG に書く: タイトル・設定・キー・区域選択・面・一時停止・結果)
#   フォーカス: ... -- focus <出力の dir>(1-1 を遊ばせて待つ。別の窓を前に出すと、一時停止の画面が木に入ったかを出し focus.png を書いて終わる)
#   撮る秒を探す(窓なしでよい): ... --headless ... -- scan <面> <秒> 1(bump・建物の揺れの秒と、5 秒ごとに近くの飲めない物の数)
extends SceneTree

const B := preload("res://core/balance.gd")
const StageView := preload("res://ui/stage_view.gd")
const Bot := preload("res://tests/bot.gd")
const Bgm := preload("res://audio/bgm.gd")
const Gobble := preload("res://core/gobble.gd")

var mode := ""
var frames := 0
var v: StageView
var bot: Bot
var evs: Array = []
var acc := 0.0
var n := 0
var last_us := 0
var gaps: Array = []
var cpu: Array = []
var gpu: Array = []


var main: Node
var bgm: Bgm
var out_dir := ""
const MENU_STEPS := ["title", "settings", "keys", "areas", "stage", "pause", "result"]


func _initialize() -> void:
	var a := Array(OS.get_cmdline_user_args())
	mode = a[0]
	if mode in ["menu", "focus"]:
		out_dir = a[1]
		main = load("res://ui/main.tscn").instantiate()
		root.add_child(main)
		return
	var id: String = a[1]
	var skip := int(float(a[2]) * B.TICK_HZ)
	frames = int(a[3])
	preload("res://ui/main.gd").register_inputs()
	v = StageView.new()
	root.add_child(v)
	bgm = Bgm.new()
	root.add_child(bgm)
	v.start(id)
	v.paused = true  # step はこの台本が回す(面の画面は描くだけ)
	bot = Bot.new(v.catalog, v.world.props.width)
	for i in skip:
		_step(false)
	v.cam.snap_to(v.world.twister.x, v.world.twister.size, v.world.props.width)
	v._bg_cam_x = v.cam.x
	v.snap = v.world.snapshot(v.cam.half_w() + B.NEAR_MARGIN_PX)
	if mode == "perf":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	print("START %s 秒 %.1f 大きさ %.2f m" % [id, skip / float(B.TICK_HZ), v.world.twister.size])


func _step(live: bool) -> void:
	var input := bot.decide(v.world.snapshot(), evs)
	v.world.step(input)
	evs = v.world.events()
	if mode == "scan":  # 窓なしでも回せる: 早送りの間の出来事の秒と、5 秒ごとに近くの飲めない物の数を出す(撮る秒を決める)
		if v.world.tick % 600 == 0:
			var s := v.world.snapshot()
			var size: float = s["twister"]["size"]
			var big: int = s["props_near"].filter(func(p: Dictionary) -> bool: return p["state"] == "placed" \
				and not Gobble.can_absorb(float(v.catalog[p["kind"]]["size"]), size)).size()
			big += s["buildings"].filter(func(b: Dictionary) -> bool: return b["state"] != "broken" \
				and not Gobble.can_absorb(float(b["size"]), size) and absf(float(b["x"]) - v.world.twister.x) < B.SCREEN_W / preload("res://ui/camera.gd").zoom_for(size)).size()
			print("NEAR %.0f 大きさ %.2f 飲めない %d" % [v.world.tick / float(B.TICK_HZ), size, big])
		for e: Dictionary in evs:
			if e["type"] in ["bump", "building_warn", "milestone"]:
				print("AT %.1f %s %s 大きさ %.2f" % [v.world.tick / float(B.TICK_HZ), e["type"], e.get("kind", ""), v.world.twister.size])
	if live:
		for e: Dictionary in evs:
			v._on_event(e, Time.get_ticks_msec())
			if e["type"] in ["bump", "building_warn", "building_break", "milestone", "spit_hit"]:
				print("MARK %d %s %s" % [n, e["type"], e.get("kind", "")])


## 画面を 1 つずつ出し、40 コマ後に窓の画素のまま書く。
func _menu() -> bool:
	n += 1
	var i := n / 40
	if n % 40 == 39:
		root.get_texture().get_image().save_png(out_dir.path_join("%d_%s.png" % [i, MENU_STEPS[i]]))
		print("SHOT %s %s" % [MENU_STEPS[i], root.get_texture().get_size()])
	if n % 40 != 0:
		return false
	if i >= MENU_STEPS.size():
		quit(0)
		return true
	match MENU_STEPS[i]:
		"settings":
			main.show_settings("title")
		"keys":
			main.show_keys("")
		"areas":
			main.show_areas("")
		"stage":
			main.play("1-1")
			main.stage.paused = true  # 動かさず描くだけ
		"pause":
			main.stage.paused = false
			main.pause("key")
		"result":
			main.stage.world.time_left_ticks = 1
			main._on_pause("resume")
	return false


func _process(delta: float) -> bool:
	if mode == "menu":
		return _menu()
	if mode == "focus":  # 1-1 を遊ばせたまま待つ。ほかの窓が前に出たら、一時停止の画面が木に入って描かれたかを出す
		n += 1
		if n == 30:
			main.play("1-1")
		if n % 60 == 0:
			print("FOCUS %d 窓が前 %s 画面 %s 木に入っている %s" % [n, DisplayServer.window_is_focused(), main.screen,
				main.current != null and main.current.is_inside_tree()])
		if n == 90 * 60 - 1 or (n > 60 and main.screen == "pause" and main.current.is_inside_tree() and n % 60 == 30):
			root.get_texture().get_image().save_png(out_dir.path_join("focus.png"))
			quit(0)
			return true
		return false
	if n == 0:  # 曲は最初のフレームで鳴らす(_initialize の間は、足したノードの _ready がまだ走っていない)
		bgm.play(v.area)
	var now := Time.get_ticks_usec()
	if mode == "perf" and n > 30:  # 最初の 30 コマ(読み込み直後)は数えない
		gaps.append(now - last_us)
		cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(root.get_viewport_rid()))
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
	last_us = now
	acc += delta
	var steps := mini(int(acc * B.TICK_HZ), B.MAX_STEPS_PER_FRAME)
	acc = 0.0 if steps == B.MAX_STEPS_PER_FRAME else acc - float(steps) / B.TICK_HZ
	for i in steps:
		if v.world.state() == "playing":
			_step(true)
	v.cam.follow(v.world.twister.x, v.world.twister.size, delta, v.world.props.width)
	v.snap = v.world.snapshot(v.cam.half_w() + B.NEAR_MARGIN_PX)
	n += 1
	if n < frames:
		return false
	print("END 大きさ %.2f m 描画命令の最大 %d" % [v.world.twister.size, v.cmds_max])
	if mode == "perf":
		print("PERF フレームの間隔 ms %s・描画 CPU ms %s・GPU ms %s" % [_stat(gaps, 0.001), _stat(cpu, 1.0), _stat(gpu, 1.0)])
	quit(0)
	return true


static func _stat(xs: Array, k: float) -> String:
	var s := xs.duplicate()
	s.sort()
	if s.is_empty():
		return "-"
	return "中央 %.2f p99 %.2f 最大 %.2f(%d コマ)" % [s[s.size() / 2] * k, s[int(s.size() * 0.99)] * k, s[-1] * k, s.size()]
