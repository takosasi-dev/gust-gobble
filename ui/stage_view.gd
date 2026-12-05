# 面の画面: 経った時間ぶん world.step() を回し(1 フレームの上限は balance)、snapshot を描き、events を演出と音に渡す。
# 描く物: 地面と面の端・置いてある物と散らばった物(8 方向のシート)・竜巻の体と吸われている物と回る物(funnel・orbit)・大きさの数字。
# 判定はしない(core/gobble.gd)。replay を渡すと入力の代わりに記録を流す(--smoke)。カメラの引きは ui/camera.gd、揺れと光は ui/fx.gd。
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
const Sfx := preload("res://audio/sfx.gd")
const PLACED_DIRS := [0, 1, 7, 0]  # 置いてある物の向き(正面寄りを id で散らす)

var world: World
var catalog: Dictionary = {}
var snap: Dictionary = {}
var cam := Camera.new()
var fx := Fx.new()
var sfx: Sfx
var sheets := {}
var view := Node2D.new()  # 面の物と竜巻。カメラの寄りと位置(と揺れ)をこのノードに置く
var glow := Node2D.new()  # 白く光らせる物を足し算で重ねる(view の子)
var top := Node2D.new()  # 字(揺らさない)
var error := ""
var replay: Array = []  # 空でなければ記録を流す
var replay_pos := 0
var _acc := 0.0
# 数え(--smoke とテストが読む)
var counts := {}
var bumped := {}
var late_gobbles := 0  # 一度弾いた物を後で巻き込んだ数
var orbit_shown := 0
var orbit_max_seen := 0
var draws := 0
var painted := 0  # Funnel.paint が塗った物の絵の数の合計(描く所が最後まで走った証拠)
var top_draws := 0  # 字を最後まで描いた回数


func _ready() -> void:
	sfx = Sfx.new()
	add_child(sfx)
	add_child(view)
	add_child(top)
	view.add_child(glow)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.material = add
	view.draw.connect(_draw_view)
	glow.draw.connect(_draw_glow)
	top.draw.connect(_draw_top)


## 面を始める。読めなければ理由を出して止まる(§10。区域選択は Phase 3)。
func start(stage_id: String, seed_value: int = 1, replay_inputs: Array = []) -> void:
	var cat := StageStore.load_catalog()
	var loaded := StageStore.load_stage(stage_id, cat["catalog"]) if cat["errors"].is_empty() else {"errors": cat["errors"]}
	if not loaded["errors"].is_empty():
		error = "%s\n%s" % [S.STAGE_ERROR, "\n".join(loaded["errors"])]
		push_warning(error)
		world = null
		return
	catalog = cat["catalog"]
	for k: String in catalog:
		var sheet := Sprites.load_sheet(catalog[k]["sprite"])
		if not sheet.is_empty():
			sheets[k] = sheet
	world = World.new(loaded["stage"], seed_value, catalog)
	replay = replay_inputs
	replay_pos = 0
	cam.snap_to(world.twister.x, world.twister.size, world.props.width)
	snap = world.snapshot(cam.half_w() + B.NEAR_MARGIN_PX)


func _read_input() -> Dictionary:
	if not replay.is_empty():
		var i: Dictionary = replay[replay_pos]
		replay_pos += 1
		return i
	var move := int(Input.is_action_pressed("move_right")) - int(Input.is_action_pressed("move_left"))
	return {"move": move, "suck": Input.is_action_pressed("suck")}


func _process(delta: float) -> void:
	var now := Time.get_ticks_msec()
	if world != null:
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
				replay_done.emit()
				break
			world.step(_read_input())
			for e: Dictionary in world.events():
				_on_event(e, now)
		cam.follow(world.twister.x, world.twister.size, delta, world.props.width)
		snap = world.snapshot(cam.half_w() + B.NEAR_MARGIN_PX)
	view.position = cam.origin() + fx.offset(now)
	view.scale = Vector2.ONE * cam.zoom
	view.queue_redraw()
	glow.queue_redraw()
	top.queue_redraw()


func _on_event(e: Dictionary, now: int) -> void:
	fx.on_event(e, now)
	counts[e["type"]] = int(counts.get(e["type"], 0)) + 1
	match e["type"]:
		"pull":
			sfx.play("pull")
		"gobble":
			if bumped.has(int(e["id"])):
				late_gobbles += 1
			var g: Array = B.GOBBLE_PITCH
			var k := clampf(inverse_lerp(g[0], g[1], float(catalog[e["kind"]]["size"])), 0.0, 1.0)
			sfx.play("gobble", roundi(lerpf(g[2], g[3], k)))
		"bump":
			bumped[int(e["id"])] = true
			sfx.play("bump")
		"milestone":
			sfx.play("milestone")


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
	var t := Time.get_ticks_msec() / 1000.0
	var size: float = tw["size"]
	var placed := Orbit.place(Orbit.items_of(snap["recent_gobbled"]), size, t)
	orbit_shown = placed["back"].size() + placed["front"].size()
	orbit_max_seen = maxi(orbit_max_seen, orbit_shown)
	painted += Funnel.paint(view, Funnel.ops(size, t, pulled_back + placed["back"], placed["front"] + pulled_front), Vector2(tx, 0.0), sheets)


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
	top.draw_string_outline(font, Vector2(40, 46), S.SIZE_LABEL, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, 6, Kit.UI["line"])
	top.draw_string(font, Vector2(40, 46), S.SIZE_LABEL, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Kit.UI["text"])
	var big := int(44 * fx.size_bump(now))
	var num := S.SIZE_FMT % float(snap["twister"]["size"])
	top.draw_string_outline(font, Vector2(40, 98), num, HORIZONTAL_ALIGNMENT_LEFT, -1, big, 10, Kit.UI["line"])
	top.draw_string(font, Vector2(40, 98), num, HORIZONTAL_ALIGNMENT_LEFT, -1, big, Kit.UI["text"])
	var m := fx.milestone_t(now)
	top_draws += 1
	if m >= 0.0:  # 区切りの大きさ(MILESTONES)を越えた時だけ大きく出す(FR-6)
		var fade := 1.0 if m < 0.7 else 1.0 - (m - 0.7) / 0.3
		var pop := 1.0 + 0.4 * maxf(0.0, 1.0 - m * 6.0)
		var text := S.MILESTONE_FMT % int(fx.milestone["size"])
		var y := 260.0 - 30.0 * m
		top.draw_string_outline(font, Vector2(0, y), text, HORIZONTAL_ALIGNMENT_CENTER, B.SCREEN_W, int(96 * pop), 14, Color(Kit.UI["line"], fade))
		top.draw_string(font, Vector2(0, y), text, HORIZONTAL_ALIGNMENT_CENTER, B.SCREEN_W, int(96 * pop), Color(Kit.UI["milestone"], fade))
