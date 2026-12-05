# 面の画面: 経った時間ぶん world.step() を回し(1 フレームの上限は balance)、snapshot を描き、events を演出と音に渡す。時間切れで結果の画面。
# 描く物: 地面と面の端・建物と邪魔物(Phase 2 は図形)・物(8 方向のシート、部品は図形)・竜巻の体と回る物(funnel・orbit)・大きさ・残り時間・目標。
# 判定はしない(core)。replay を渡すと入力の代わりに記録を流す(--smoke)。カメラは ui/camera.gd、揺れと光は ui/fx.gd、結果は ui/result.gd。
extends Node2D

signal replay_done

const B := preload("res://core/balance.gd")
const S := preload("res://core/strings.gd")
const World := preload("res://core/world.gd")
const StageStore := preload("res://core/stage_store.gd")
const Sprites := preload("res://ui/sprites.gd")
const Kit := preload("res://ui/kit.gd")
const Funnel := preload("res://ui/funnel.gd")
const Orbit := preload("res://ui/orbit.gd")
const Camera := preload("res://ui/camera.gd")
const Fx := preload("res://ui/fx.gd")
const Result := preload("res://ui/result.gd")
const Sfx := preload("res://audio/sfx.gd")
const PLACED_DIRS := [0, 1, 7, 0]  # 置いてある物の向き(正面寄りを id で散らす)
const SOUNDS := {"pull": "pull", "bump": "bump", "milestone": "milestone", "building_warn": "warn", "building_break": "crash",
	"spit_hit": "crash", "time_low": "time_low", "stage_end": "end"}

var world: World
var stage_id := ""
var seed_used := 1
var catalog: Dictionary = {}
var snap: Dictionary = {}
var cam := Camera.new()
var fx := Fx.new()
var sfx: Sfx
var sheets := {}
var view := Node2D.new()  # 面の物と竜巻。カメラの寄りと位置(と揺れ)をこのノードに置く
var glow := Node2D.new()  # 白く光らせる物を足し算で重ねる(view の子)
var top := Node2D.new()  # 字(揺らさない)
var panel := Node2D.new()  # 結果の画面
var error := ""
var replay: Array = []  # 空でなければ記録を流す
var replay_pos := 0
var ended_at := -1  # 時間切れになった画面の ms
var _acc := 0.0
var _spit_latch := false  # 押した「吐く」を、次に回す最初の step にだけ渡す
var _done_sent := false
# 数え(--smoke とテストが読む)
var counts := {}
var bumped := {}
var late_gobbles := 0  # 一度弾いた物を後で巻き込んだ数
var orbit_shown := 0
var orbit_max_seen := 0
var draws := 0
var painted := 0  # Funnel.paint が塗った物の絵の数の合計(描く所が最後まで走った証拠)
var top_draws := 0  # 字を最後まで描いた回数
var result_draws := 0  # 結果の画面を描いた回数
var hazard_draws := 0  # 邪魔物と建物を描いた数の合計
var water_frames := 0  # 放水を浴びている所を描いたフレームの数
var wind_frames := 0  # 扇風機の風に押されている所を描いたフレームの数


func _ready() -> void:
	sfx = Sfx.new()
	add_child(sfx)
	add_child(view)
	add_child(top)
	add_child(panel)
	view.add_child(glow)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.material = add
	view.draw.connect(_draw_view)
	glow.draw.connect(_draw_glow)
	top.draw.connect(_draw_top)
	panel.draw.connect(_draw_panel)


## 面を始める。読めなければ理由を出して止まる(§10。区域選択は Phase 3)。
func start(id: String, seed_value: int = 1, replay_inputs: Array = []) -> void:
	stage_id = id
	seed_used = seed_value
	var cat := StageStore.load_catalog()
	var loaded := StageStore.load_stage(id, cat["catalog"]) if cat["errors"].is_empty() else {"errors": cat["errors"]}
	if not loaded["errors"].is_empty():
		error = "%s\n%s" % [S.STAGE_ERROR, "\n".join(loaded["errors"])]
		push_warning(error)
		world = null
		return
	catalog = cat["catalog"]
	for k: String in catalog:
		match catalog[k]["type"]:
			"prop":
				var sheet := Sprites.load_sheet(catalog[k]["sprite"])
				if not sheet.is_empty():
					sheets[k] = sheet
			"part":  # 絵は Phase 5。今は色の板
				sheets[k] = Sprites.shape_sheet(Kit.color(catalog[k]["color"]), float(catalog[k]["size"]) * B.SCREEN_PX_PER_M)
	world = World.new(loaded["stage"], seed_value, catalog)
	replay = replay_inputs
	replay_pos = 0
	ended_at = -1
	_acc = 0.0
	_spit_latch = false
	_done_sent = false
	bumped = {}
	cam.snap_to(world.twister.x, world.twister.size, world.props.width)
	snap = world.snapshot(cam.half_w() + B.NEAR_MARGIN_PX)


## 同じ面を最初から(結果の画面から)。
func retry() -> void:
	start(stage_id, seed_used)


func _read_input() -> Dictionary:
	if not replay.is_empty():
		var i: Dictionary = replay[replay_pos]
		replay_pos += 1
		return i
	var move := int(Input.is_action_pressed("move_right")) - int(Input.is_action_pressed("move_left"))
	var spit := _spit_latch
	_spit_latch = false
	return {"move": move, "suck": Input.is_action_pressed("suck"), "spit": spit}


func _process(delta: float) -> void:
	var now := Time.get_ticks_msec()
	if world != null and world.state() == "playing":
		if Input.is_action_just_pressed("spit"):
			_spit_latch = true
		var steps := B.MAX_STEPS_PER_FRAME
		if replay.is_empty():
			_acc += delta
			steps = int(_acc * B.TICK_HZ)
			if steps > B.MAX_STEPS_PER_FRAME:  # 長すぎるフレームは打ち切り、残りの時間は捨てる
				steps = B.MAX_STEPS_PER_FRAME
				_acc = 0.0
			else:
				_acc -= float(steps) / B.TICK_HZ
		for i in steps:
			if not replay.is_empty() and replay_pos >= replay.size():
				break
			world.step(_read_input())
			for e: Dictionary in world.events():
				_on_event(e, now)
			if world.state() != "playing":
				ended_at = now
				break
		cam.follow(world.twister.x, world.twister.size, delta, world.props.width)
		snap = world.snapshot(cam.half_w() + B.NEAR_MARGIN_PX)
	if world != null and not replay.is_empty() and not _done_sent and (world.state() != "playing" or replay_pos >= replay.size()):
		_done_sent = true
		replay_done.emit()
	elif world != null and replay.is_empty() and ended_at >= 0 and now - ended_at >= B.RESULT_WAIT_MS and Input.is_action_just_pressed("spit"):
		retry()
	view.position = cam.origin() + fx.offset(now)
	view.scale = Vector2.ONE * cam.zoom
	view.queue_redraw()
	glow.queue_redraw()
	top.queue_redraw()
	panel.queue_redraw()


func _on_event(e: Dictionary, now: int) -> void:
	fx.on_event(e, now)
	counts[e["type"]] = int(counts.get(e["type"], 0)) + 1
	match e["type"]:
		"gobble":
			if bumped.has(int(e["id"])):
				late_gobbles += 1
			var g: Array = B.GOBBLE_PITCH
			var k := clampf(inverse_lerp(g[0], g[1], float(catalog[e["kind"]]["size"])), 0.0, 1.0)
			sfx.play("gobble", roundi(lerpf(g[2], g[3], k)))
		"bump":
			if not e.get("building", false):
				bumped[int(e["id"])] = true
			sfx.play("bump")
		"spit":
			sfx.play("spit" if e["kind"] != "" else "whiff")
		_:
			if SOUNDS.has(e["type"]):
				sfx.play(SOUNDS[e["type"]])


func _draw_view() -> void:
	draws += 1
	if world == null or snap.is_empty():
		return
	var z := cam.zoom
	var hw := cam.half_w() + B.NEAR_MARGIN_PX
	var x0 := cam.x - hw
	var x1 := cam.x + hw
	var below := (B.SCREEN_H - B.GROUND_SCREEN_Y) / z + 40.0
	var above := B.GROUND_SCREEN_Y / z + 40.0
	view.draw_rect(Rect2(x0, 0.0, x1 - x0, below), Kit.color("ground"))
	var step := B.GROUND_STRIPE_PX * pow(2.0, maxf(floor(log(1.0 / z) / log(2.0)), 0.0))  # 引くほど縞を倍に広げる(段は 2 倍ずつ)
	for i in range(int(floor(x0 / step)), int(ceil(x1 / step)) + 1):
		if i % 2 == 0:
			view.draw_rect(Rect2(i * step, 0.0, step, 10.0 / z), Kit.UI["ground_stripe"])
	if x0 < 0.0:  # 面の端の外(見えない壁、§10)
		view.draw_rect(Rect2(x0, -above, -x0, above + below), Kit.UI["edge"])
	if x1 > world.props.width:
		view.draw_rect(Rect2(world.props.width, -above, x1 - world.props.width, above + below), Kit.UI["edge"])
	var t := Time.get_ticks_msec() / 1000.0
	for b: Dictionary in snap["buildings"]:
		if b["state"] != "broken" and absf(float(b["x"]) - cam.x) < hw + float(b["half"]):
			_draw_building(b, t)
	for h: Dictionary in snap["hazards"]:
		if absf(float(h["x"]) - cam.x) < hw + B.FAN_REACH_PX + B.WATER_REACH_PX:
			_draw_hazard(h, t)
	var tw: Dictionary = snap["twister"]
	var tx: float = tw["x"]
	var pulled_back: Array = []
	var pulled_front: Array = []
	for p: Dictionary in snap["props_near"]:
		if not sheets.has(p["kind"]):
			continue
		var pos := Vector2(p["pos"][0], p["pos"][1])
		match p["state"]:
			"pulled":
				var a: float = p["angle"]
				(pulled_front if cos(a) > 0.0 else pulled_back).append({"kind": p["kind"], "frame": Orbit.dir_of(a), "pos": pos - Vector2(tx, 0.0)})
			"scattered":
				Sprites.draw_frame(view, sheets[p["kind"]], "spin", Orbit.dir_of(float(p["angle"])), pos)
			_:
				Sprites.draw_frame(view, sheets[p["kind"]], "spin", PLACED_DIRS[int(p["id"]) % PLACED_DIRS.size()], pos)
	var size: float = tw["size"]
	var placed := Orbit.place(Orbit.items_of(snap["recent_gobbled"]), size, t)
	orbit_shown = placed["back"].size() + placed["front"].size()
	orbit_max_seen = maxi(orbit_max_seen, orbit_shown)
	painted += Funnel.paint(view, Funnel.ops(size, t, pulled_back + placed["back"], placed["front"] + pulled_front), Vector2(tx, 0.0), sheets)


## 建物(Phase 2 は図形): 壁・屋根・戸・窓。揺れている間は横にずらす(割れる直前ほど大きく)。
func _draw_building(b: Dictionary, t: float) -> void:
	var half: float = b["half"]
	var h: float = B.BUILDING_H * float(b["size"]) * B.SCREEN_PX_PER_M
	var x: float = b["x"]
	if b["state"] == "warn":
		var k := 1.0 - float(b["warn_left"]) / B.BREAK_WARN_TICKS
		x += sin(t * TAU * B.WARN_SHAKE_HZ) * B.WARN_SHAKE_PX * (0.4 + k)
	var line: Color = Kit.UI["line"]
	var wall := Rect2(x - half, -h * 0.7, half * 2.0, h * 0.7)
	view.draw_rect(wall, Kit.color(catalog[b["kind"]]["color"]))
	view.draw_rect(wall, line, false, 3.0)
	var roof := PackedVector2Array([Vector2(x - half * 1.15, -h * 0.7), Vector2(x, -h), Vector2(x + half * 1.15, -h * 0.7)])
	view.draw_colored_polygon(roof, Kit.color("roof"))
	view.draw_polyline(roof + PackedVector2Array([roof[0]]), line, 3.0)
	var door := Rect2(x - half * 0.2, -h * 0.4, half * 0.4, h * 0.4)
	view.draw_rect(door, Kit.color("door"))
	view.draw_rect(door, line, false, 2.0)
	for sx: float in [-0.6, 0.6]:
		var win := Rect2(x + half * sx - half * 0.14, -h * 0.55, half * 0.28, h * 0.18)
		view.draw_rect(win, Kit.UI["window"])
		view.draw_rect(win, line, false, 2.0)
	hazard_draws += 1


## 邪魔する物(Phase 2 は図形)。放水車は前へ水を出す(止まったら出さない)、防風壁は壊れたら低い瓦礫、扇風機は羽が回り風の筋が流れる。
func _draw_hazard(h: Dictionary, t: float) -> void:
	var x: float = h["x"]
	var d: int = h["dir"]
	var line: Color = Kit.UI["line"]
	match h["kind"]:
		"water_truck":
			var half := B.TRUCK_HALF_PX
			var hh := B.TRUCK_H_PX
			var body := Rect2(x - half, -hh * 0.75, half * 2.0, hh * 0.6)
			view.draw_rect(body, Kit.UI["truck"])
			view.draw_rect(body, line, false, 3.0)
			var tank := Rect2(x - half * 0.85 - d * half * 0.1, -hh, half * 1.3, hh * 0.3)
			view.draw_rect(tank, Kit.UI["truck_tank"])
			view.draw_rect(tank, line, false, 2.0)
			var cab := Rect2(x + d * half * 0.55 - half * 0.25, -hh * 0.98, half * 0.5, hh * 0.3)
			view.draw_rect(cab, Kit.UI["truck_cab"])
			view.draw_rect(cab, line, false, 2.0)
			for wx: float in [-0.6, 0.6]:
				view.draw_circle(Vector2(x + half * wx, -hh * 0.15), hh * 0.15, Kit.color("wheel"))
			if h["state"] == "active":
				var from := Vector2(x + d * half, -hh * B.WATER_FROM)
				var to_x := x + d * (half + B.WATER_REACH_PX)
				var wob := sin(t * 11.0) * 6.0
				var water := Color(Kit.UI["water"], B.WATER_ALPHA)
				view.draw_colored_polygon(PackedVector2Array([from + Vector2(0, -8), Vector2(to_x, -12.0 + wob), Vector2(to_x, 4.0),
					from + Vector2(0, 8)]), water)
				if h["hitting"]:
					water_frames += 1
		"windbreak":
			var half := B.WALL_HALF_PX
			if h["state"] == "active":
				var r := Rect2(x - half, -B.WALL_H_PX, half * 2.0, B.WALL_H_PX)
				view.draw_rect(r, Kit.UI["wall"])
				for i in 6:
					view.draw_rect(Rect2(x - half, -B.WALL_H_PX + i * B.WALL_H_PX / 6.0, half * 2.0, B.WALL_H_PX / 24.0), Kit.UI["wall_stripe"])
				view.draw_rect(r, line, false, 3.0)
			else:
				var rubble := Rect2(x - half * 3.0, -half, half * 6.0, half)
				view.draw_rect(rubble, Kit.UI["wall"])
				view.draw_rect(rubble, line, false, 2.0)
		"fan":
			var c := Vector2(x, -B.FAN_H_PX)
			view.draw_rect(Rect2(x - 8.0, -B.FAN_H_PX, 16.0, B.FAN_H_PX), Kit.UI["fan"])
			view.draw_circle(c, B.FAN_HALF_PX, Kit.UI["fan"])
			for i in 3:
				var a := t * B.FAN_SPIN * d + i * TAU / 3.0
				view.draw_line(c, c + Vector2(cos(a), sin(a)) * B.FAN_HALF_PX * 0.9, Kit.UI["fan_blade"], 10.0)
			var front := x + d * B.FAN_HALF_PX
			for i in B.WIND_LINES:  # 風の筋(向いている方へ流れる)
				var u := fposmod(t * B.WIND_LINE_SPEED / B.FAN_REACH_PX + float(i) / B.WIND_LINES, 1.0)
				var lx := front + d * u * B.FAN_REACH_PX
				var ly := -B.FAN_H_PX * (0.3 + 0.9 * float(i) / B.WIND_LINES)
				view.draw_line(Vector2(lx, ly), Vector2(lx + d * 90.0, ly), Kit.UI["wind_line"], 4.0)
			if h["hitting"]:
				wind_frames += 1
	hazard_draws += 1


## 弾いた物を白く光らせる(足し算で 2 回重ねる)。光を切ったら fx が空を返す。
func _draw_glow() -> void:
	if snap.is_empty():
		return
	var lit := fx.flash_ids(Time.get_ticks_msec())
	if lit.is_empty():
		return
	for p: Dictionary in snap["props_near"]:
		if int(p["id"]) in lit and sheets.has(p["kind"]) and p["state"] == "placed":
			for k in 2:
				Sprites.draw_frame(glow, sheets[p["kind"]], "spin", PLACED_DIRS[int(p["id"]) % PLACED_DIRS.size()],
					Vector2(p["pos"][0], p["pos"][1]))


func _draw_top() -> void:
	var font := ThemeDB.fallback_font
	if error != "":
		top.draw_string(font, Vector2(0, 340), error, HORIZONTAL_ALIGNMENT_CENTER, B.SCREEN_W, 26, Kit.UI["error"])
		return
	if snap.is_empty():
		return
	var now := Time.get_ticks_msec()
	_label(font, Vector2(40, 46), S.SIZE_LABEL, 22, Kit.UI["text"])
	var size: float = snap["twister"]["size"]
	_label(font, Vector2(40, 98), S.SIZE_FMT % size, int(44 * fx.size_bump(now)), Kit.UI["text"])
	var target: float = snap["target_size"]
	var reached := size >= target
	_label(font, Vector2(40, 136), S.TARGET_FMT % target + ("  " + S.TARGET_DONE if reached else ""), 22,
		Kit.UI["done"] if reached else Kit.UI["text"])
	var secs := int(ceil(float(snap["time_left_ticks"]) / B.TICK_HZ))
	var low := secs <= B.TIME_LOW_SECONDS  # FR-12: 残り 10 秒で色と大きさを変える
	var tsize := int(34 * (B.TIME_LOW_SCALE if low else 1.0))
	var ttext := S.TIME_FMT % [secs / 60, secs % 60]
	top.draw_string_outline(font, Vector2(0, 60), ttext, HORIZONTAL_ALIGNMENT_RIGHT, B.SCREEN_W - 40, tsize, 8, Kit.UI["line"])
	top.draw_string(font, Vector2(0, 60), ttext, HORIZONTAL_ALIGNMENT_RIGHT, B.SCREEN_W - 40, tsize, Kit.UI["time_low"] if low else Kit.UI["text"])
	var m := fx.milestone_t(now)
	top_draws += 1
	if m >= 0.0:  # 区切りの大きさ(MILESTONES)を越えた時だけ大きく出す(FR-6)
		var fade := 1.0 if m < 0.7 else 1.0 - (m - 0.7) / 0.3
		var pop := 1.0 + 0.4 * maxf(0.0, 1.0 - m * 6.0)
		var text := S.MILESTONE_FMT % int(fx.milestone["size"])
		var y := 260.0 - 30.0 * m
		top.draw_string_outline(font, Vector2(0, y), text, HORIZONTAL_ALIGNMENT_CENTER, B.SCREEN_W, int(96 * pop), 14, Color(Kit.UI["line"], fade))
		top.draw_string(font, Vector2(0, y), text, HORIZONTAL_ALIGNMENT_CENTER, B.SCREEN_W, int(96 * pop), Color(Kit.UI["milestone"], fade))


func _label(font: Font, at: Vector2, text: String, size: int, color: Color) -> void:
	top.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, maxi(6, size / 4), Kit.UI["line"])
	top.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


func _draw_panel() -> void:
	if world == null or world.state() != "ended":
		return
	Result.paint(panel, world.result())
	result_draws += 1
