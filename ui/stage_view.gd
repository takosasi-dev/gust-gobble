# 面の画面: 経った時間ぶん world.step() を回し(1 フレームの上限は balance)、snapshot を描き、events を演出と音に渡す。時間切れで ended を出す。
# 描く物: 区域の背景(視差)・地面と面の端・建物と邪魔物と物と部品(Blender のシート)・竜巻の体と回る物(funnel・orbit)・大きさ・残り時間・目標。
# 置いてある物と建物は、gobble.gd の can_absorb(D-1 の式、INV-2)で飲めない物を暗く青みに寄せ、足元に当たりの幅の橙の帯を出す(弾いた直後は太く、建物はもっと太く。帯は物を全部描いた後に描く)。
# 判定はしない(core)。replay を渡すと入力の代わりに記録を流す(--smoke)。paused の間は進めない(FR-17)。画面の切り替えは main.gd。
extends Node2D

signal ended(result: Dictionary)  # 時間切れ(結果の画面は main が出す)
signal load_failed(message: String)  # 面を読めない(§10: main が区域選択へ戻す)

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
const Gobble := preload("res://core/gobble.gd")
const HAZARD_SHEETS := ["water_truck", "windbreak", "fan"]
const Sfx := preload("res://audio/sfx.gd")
const PLACED_DIRS := [0, 1, 7, 0]  # 置いてある物の向き(正面寄りを id で散らす)
const GLOW_SHADER := "shader_type canvas_item;\nvoid fragment() { COLOR = vec4(1.0, 1.0, 1.0, texture(TEXTURE, UV).a); }\n"
const SOUNDS := {"pull": "pull", "bump": "bump", "scatter": "scatter", "milestone": "milestone", "building_warn": "warn",
	"building_break": "crash", "time_low": "time_low", "stage_end": "end"}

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
var back := Node2D.new()  # 区域の背景(画面に固定、横だけ視差でずらす。揺らさない)
var glow := Node2D.new()  # 白く光らせる物の形を白で重ねる(view の子)
var hazard_sheets := {}  # 邪魔物の種類 → シート
var bg_sheet := {}
var area := 1
var bg_scroll := 0.0  # 背景の横のずれ(背景の絵の px。縮める前の大きさで数えるので、寄りが変わっても絵が横に滑らない)
var _bg_cam_x := 0.0
var top := Node2D.new()  # 字(揺らさない)
var paused := false  # 一時停止の間は step を回さず、時間も貯めない
var replay: Array = []  # 空でなければ記録を流す
var replay_pos := 0
var _acc := 0.0
var _spit_latch := false  # 押した「吐く」を、次に回す最初の step にだけ渡す
var _spit_held := true  # 吐くのキーが押されたまま。離れるまで新しい押下に数えない(面の始まりと一時停止の後は真から)
var _end_sent := false
# 数え(--smoke とテストが読む)
var counts := {}
var bumped := {}
var late_gobbles := 0  # 一度弾いた物を後で巻き込んだ数
var orbit_shown := 0
var orbit_max_seen := 0
var draws := 0
var painted := 0  # Funnel.paint が塗った物の絵の数の合計(描く所が最後まで走った証拠)
var top_draws := 0  # 字を最後まで描いた回数
var hazard_draws := 0  # 邪魔物と建物を描いた数の合計
var water_frames := 0  # 放水を浴びている所を描いたフレームの数
var wind_frames := 0  # 扇風機の風に押されている所を描いたフレームの数
var art_loaded := 0  # 読めた部品・建物・邪魔物・背景のシートの数(--smoke が exe に入っているかを見る)
var sprite_draws := {}  # 建物・邪魔物・背景をシートで描いた数("種類/動き" → 数。--smoke と tools/draw_probe.gd が全部の状態を描いたかを見る)
var big_marks := 0  # 飲めない印を描いた数の合計
var _bars: Array = []  # このフレームの飲めない印(Rect2)(物を全部描いた後に描く)
# 描く数の材料(1 フレームの描画命令の数と、_draw_view の時間。窓なしでは GPU の時間は測れない)
var frame_cmds := 0
var cmds_max := 0
var cmds_max_at := ""  # 一番多かった時の面と大きさ
var draw_us: Array = []


func _ready() -> void:
	sfx = Sfx.new()
	add_child(sfx)
	add_child(back)
	add_child(view)
	add_child(top)
	view.add_child(glow)
	var white := ShaderMaterial.new()  # 絵の形だけを白で塗る(足し算では暗い物・色の濃い物が白くならなかった。窓で確かめた 0.5.1)
	white.shader = Shader.new()
	white.shader.code = GLOW_SHADER
	glow.material = white
	view.draw.connect(_draw_view)
	glow.draw.connect(_draw_glow)
	top.draw.connect(_draw_top)
	back.draw.connect(_draw_back)
	for k: String in HAZARD_SHEETS:
		var sh := Sprites.load_sheet(k)
		if not sh.is_empty():
			hazard_sheets[k] = sh
	bg_sheet = Sprites.load_sheet("bg")


## 面を始める。読めなければ load_failed で理由を出し(§10)、偽を返す。
func start(id: String, seed_value: int = 1, replay_inputs: Array = []) -> bool:
	stage_id = id
	seed_used = seed_value
	var cat := StageStore.load_catalog()
	var loaded := StageStore.load_stage(id, cat["catalog"]) if cat["errors"].is_empty() else {"errors": cat["errors"]}
	if not loaded["errors"].is_empty():
		var message: String = S.STAGE_ERROR % [id, " / ".join(loaded["errors"])]
		push_warning(message)
		world = null
		snap = {}
		load_failed.emit(message)
		return false
	catalog = cat["catalog"]
	art_loaded = hazard_sheets.size() + int(not bg_sheet.is_empty())
	for k: String in catalog:  # 物は props.json の sprite、部品と建物は種類の名前のシート
		var sheet := Sprites.load_sheet(catalog[k]["sprite"] if catalog[k]["type"] == "prop" else k)
		if not sheet.is_empty():
			sheets[k] = sheet
			art_loaded += int(catalog[k]["type"] != "prop")
	area = int(id.split("-")[0])
	world = World.new(loaded["stage"], seed_value, catalog)
	replay = replay_inputs
	replay_pos = 0
	_acc = 0.0
	_spit_latch = false
	_spit_held = true
	_end_sent = false
	paused = false
	bumped = {}
	cam.snap_to(world.twister.x, world.twister.size, world.props.width)
	_bg_cam_x = cam.x
	bg_scroll = 0.0
	cmds_max = 0
	cmds_max_at = ""
	draw_us = []
	snap = world.snapshot(cam.half_w() + B.NEAR_MARGIN_PX)
	return true


## 描く数の材料: {cmds_max, at, us_median, us_p99, us_max, frames}(_draw_view の時間は GDScript で描画命令を積む時間。GPU は含まない)。
func draw_stats() -> Dictionary:
	var us := draw_us.duplicate()
	us.sort()
	if us.is_empty():
		return {"cmds_max": cmds_max, "at": cmds_max_at, "us_median": 0, "us_p99": 0, "us_max": 0, "frames": 0}
	return {"cmds_max": cmds_max, "at": cmds_max_at, "us_median": us[us.size() / 2], "us_p99": us[int(us.size() * 0.99)], "us_max": us[-1],
		"frames": us.size()}


## 同じ面を最初から(一時停止の「面のやり直し」)。
func retry() -> void:
	start(stage_id, seed_used)


## 一時停止を解く。止めていた間の時間と、止める前に押した「吐く」は捨て、押したままの K(一時停止を抜けた K)は離れるまで吐かない。
func resume() -> void:
	paused = false
	_acc = 0.0
	_spit_latch = false
	_spit_held = true


## 設定の揺れ(0・0.5・1)と白い光(共通 §4)。
func set_effects(shake: float, flash: bool) -> void:
	fx.shake_scale = shake
	fx.flash_on = flash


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
	if world != null and world.state() == "playing" and not paused:
		var down := Input.is_action_pressed("spit")  # 押し下げの縁を自分で見る(ponytail: 1 フレームより短い押下は拾わない)
		if down and not _spit_held:
			_spit_latch = true
		_spit_held = down
		var steps := B.REPLAY_STEPS_PER_FRAME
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
				break
		cam.follow(world.twister.x, world.twister.size, delta, world.props.width)
		snap = world.snapshot(cam.half_w() + B.NEAR_MARGIN_PX)
	if world != null and world.state() == "ended" and not _end_sent:
		_end_sent = true
		ended.emit(world.result())
	bg_scroll += (cam.x - _bg_cam_x) * cam.zoom * B.BG_PARALLAX / bg_scale(cam.zoom)  # 地面の画面での動きの一部だけ動かす
	_bg_cam_x = cam.x
	view.position = cam.origin() + fx.offset(now)
	view.scale = Vector2.ONE * cam.zoom
	view.queue_redraw()
	glow.queue_redraw()
	top.queue_redraw()
	back.queue_redraw()


func _on_event(e: Dictionary, now: int) -> void:
	fx.on_event(e, now)
	counts[e["type"]] = int(counts.get(e["type"], 0)) + 1
	match e["type"]:
		"gobble":
			if bumped.has(int(e["id"])):
				late_gobbles += 1
		"bump":
			if not e.get("building", false):
				bumped[int(e["id"])] = true
	var snd := sound_of(e, catalog)
	if not snd.is_empty():
		sfx.play(snd[0], snd[1])


## event の音 [名前, 半音](音の無い event は空)。巻き込みは物の大きさで音程を変える(小さい物ほど高い)、吐いた物が邪魔物に当たったら金属の音。
static func sound_of(e: Dictionary, cat: Dictionary) -> Array:
	match e["type"]:
		"gobble":
			var g: Array = B.GOBBLE_PITCH
			var k := clampf(inverse_lerp(g[0], g[1], float(cat[e["kind"]]["size"])), 0.0, 1.0)
			return ["gobble", roundi(lerpf(g[2], g[3], k))]
		"spit":
			return ["spit" if e["kind"] != "" else "whiff", 0]
		"spit_hit":
			return ["crash" if e["target"] == "building" else "clang", 0]
	return [SOUNDS[e["type"]], 0] if SOUNDS.has(e["type"]) else []


func _draw_view() -> void:
	draws += 1
	if world == null or snap.is_empty():
		return
	var t0 := Time.get_ticks_usec()
	frame_cmds = 0
	_draw_world()
	draw_us.append(Time.get_ticks_usec() - t0)
	if frame_cmds > cmds_max:
		cmds_max = frame_cmds
		cmds_max_at = "%s 大きさ %.1f m" % [stage_id, float(snap["twister"]["size"])]


func _draw_world() -> void:
	var z := cam.zoom
	var hw := cam.half_w() + B.NEAR_MARGIN_PX
	var x0 := cam.x - hw
	var x1 := cam.x + hw
	var below := (B.SCREEN_H - B.GROUND_SCREEN_Y) / z + 40.0
	var above := B.GROUND_SCREEN_Y / z + 40.0
	view.draw_rect(Rect2(x0, 0.0, x1 - x0, below), Kit.color("ground"))
	frame_cmds += 1
	var step := B.GROUND_STRIPE_PX * pow(2.0, maxf(floor(log(1.0 / z) / log(2.0)), 0.0))  # 引くほど縞を倍に広げる(段は 2 倍ずつ)
	for i in range(int(floor(x0 / step)), int(ceil(x1 / step)) + 1):
		if i % 2 == 0:
			view.draw_rect(Rect2(i * step, 0.0, step, 10.0 / z), Kit.UI["ground_stripe"])
			frame_cmds += 1
	if x0 < 0.0:  # 面の端の外(見えない壁、§10)
		view.draw_rect(Rect2(x0, -above, -x0, above + below), Kit.UI["edge"])
	if x1 > world.props.width:
		view.draw_rect(Rect2(world.props.width, -above, x1 - world.props.width, above + below), Kit.UI["edge"])
	var now := Time.get_ticks_msec()
	var t := now / 1000.0
	var tw: Dictionary = snap["twister"]
	var size: float = tw["size"]
	for b: Dictionary in snap["buildings"]:
		if b["state"] != "broken" and absf(float(b["x"]) - cam.x) < hw + float(b["half"]):
			_draw_building(b, t, size, now)
	for h: Dictionary in snap["hazards"]:
		if absf(float(h["x"]) - cam.x) < hw + B.FAN_REACH_PX + B.WATER_REACH_PX:
			_draw_hazard(h, t)
	var tx: float = tw["x"]
	if tw["suck"]:  # 強く吸う間(FR-3)は、吸う範囲を地面の輪で見せる(範囲は gobble.gd の式)
		var r := Gobble.suck_radius(size, true)
		var ring := PackedVector2Array()
		for i in 49:  # 地面に寝かせた輪(体の傾きと同じ楕円)
			ring.append(Vector2(tx + r * cos(TAU * i / 48.0), r * B.FUNNEL_TILT * sin(TAU * i / 48.0)))
		view.draw_polyline(ring, Kit.UI["suck_ring"], B.SUCK_RING_PX / z)
		frame_cmds += 1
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
				var k: String = p["kind"]
				var big := not Gobble.can_absorb(float(catalog[k]["size"]), size)  # D-1 の式は gobble.gd だけ(INV-2)
				Sprites.draw_frame(view, sheets[k], "spin", PLACED_DIRS[int(p["id"]) % PLACED_DIRS.size()], pos,
					Kit.UI["big_tint"] if big else Color.WHITE)
				if big:
					_big_mark(float(p["pos"][0]), Gobble.prop_half(float(catalog[k]["size"])), int(p["id"]), now)
		frame_cmds += 1
	for r: Rect2 in _bars:  # 飲めない印は手前の物より後に描く(0.5.1。看板などに隠れていた)
		view.draw_rect(r, Kit.UI["big_bar"])
		frame_cmds += 1
	_bars = []
	var placed := Orbit.place(Orbit.items_of(snap["recent_gobbled"]), size, t)
	orbit_shown = placed["back"].size() + placed["front"].size()
	orbit_max_seen = maxi(orbit_max_seen, orbit_shown)
	var ops := Funnel.ops(size, t, pulled_back + placed["back"], placed["front"] + pulled_front, bool(tw["suck"]))
	painted += Funnel.paint(view, ops, Vector2(tx, 0.0), sheets)
	frame_cmds += ops.size()


## 飲めない物の印: 足元に当たりの幅(半幅 half)の橙の帯。弾いた直後は太く、建物はもっと太い(BIG_BAR_BUILDING_PX)。key は fx.key_of の鍵。
## ここでは集めるだけで、置いてある物を全部描いた後に _draw_world が描く。
func _big_mark(x: float, half: float, key: int, now: int, px: float = B.BIG_BAR_PX) -> void:
	var th := px * (B.BIG_BAR_BUMP if fx.bumped_recently(key, now) else 1.0) / cam.zoom
	_bars.append(Rect2(x - half, 0.0, half * 2.0, th))
	big_marks += 1


## 建物(シートの stand と crack)。揺れている間(割れる前の予兆、FR-7)はひびの入った crack を横にずらし(割れる直前ほど大きく)、赤みに寄せる。
## 飲めない大きさの間は暗く青みに寄せ、足元に帯(物と同じ見分け)。
func _draw_building(b: Dictionary, t: float, size: float, now: int) -> void:
	var x: float = b["x"]
	var sheet: Dictionary = sheets.get(b["kind"], {})
	if sheet.is_empty():
		return
	var tint := Color.WHITE
	var anim := "stand"
	if b["state"] == "warn":
		var k := 1.0 - float(b["warn_left"]) / B.BREAK_WARN_TICKS
		x += sin(t * TAU * B.WARN_SHAKE_HZ) * B.WARN_SHAKE_PX * (0.4 + k)
		anim = "crack"
		tint = Color.WHITE.lerp(Kit.UI["warn_tint"], 0.4 + 0.6 * k)
	var big := not Gobble.can_absorb(float(b["size"]), size)
	if big:
		tint = Kit.UI["big_tint"]
	Sprites.draw_frame(view, sheet, anim, 0, Vector2(x, 0.0), tint)
	_count(b["kind"] + "/" + anim)
	frame_cmds += 1
	if big:
		_big_mark(x, float(b["half"]), -(int(b["id"]) + 1), now, B.BIG_BAR_BUILDING_PX)
	hazard_draws += 1


## 邪魔する物(シート。右向きに描いた絵を dir で反転)。放水車は前へ水を出す(止まったら stopped の絵で水なし)、
## 防風壁は壊れたら broken の絵、扇風機は羽が回り(spin の 4 コマ)風の筋が流れる。水と風の筋は図形。
func _draw_hazard(h: Dictionary, t: float) -> void:
	var x: float = h["x"]
	var d: int = h["dir"]
	var kind: String = h["kind"]
	var sheet: Dictionary = hazard_sheets.get(kind, {})
	if not sheet.is_empty():
		var anim: String = {"water_truck": "active" if h["state"] == "active" else "stopped",
			"windbreak": "active" if h["state"] == "active" else "broken", "fan": "spin"}[kind]
		var f := 0
		if kind == "fan":
			f = posmod(int(floor(t * B.FAN_SPIN / (TAU / 3.0) * 4.0 * d)), 4)  # 3 枚羽なので 4 コマで 120°
		Sprites.draw_frame(view, sheet, anim, f, Vector2(x, 0.0), Color.WHITE, d < 0)
		_count(kind + "/" + anim)
		frame_cmds += 1
	match kind:
		"water_truck":
			if h["state"] == "active":
				var half := B.TRUCK_HALF_PX
				var hh := B.TRUCK_H_PX
				var from := Vector2(x + d * half, -hh * B.WATER_FROM)
				var to_x := x + d * (half + B.WATER_REACH_PX)
				var wob := sin(t * 11.0) * 6.0
				var water := Color(Kit.UI["water"], B.WATER_ALPHA)
				view.draw_colored_polygon(PackedVector2Array([from + Vector2(0, -8), Vector2(to_x, -12.0 + wob), Vector2(to_x, 4.0),
					from + Vector2(0, 8)]), water)
				frame_cmds += 1
				if h["hitting"]:
					water_frames += 1
		"fan":
			var front := x + d * B.FAN_HALF_PX
			for i in B.WIND_LINES:  # 風の筋(向いている方へ流れる)
				var u := fposmod(t * B.WIND_LINE_SPEED / B.FAN_REACH_PX + float(i) / B.WIND_LINES, 1.0)
				var lx := front + d * u * B.FAN_REACH_PX
				var ly := -B.FAN_H_PX * (0.3 + 0.9 * float(i) / B.WIND_LINES)
				view.draw_line(Vector2(lx, ly), Vector2(lx + d * 90.0, ly), Kit.UI["wind_line"], 4.0)
				frame_cmds += 1
			if h["hitting"]:
				wind_frames += 1
	hazard_draws += 1


## 背景の絵を縮める倍率(寄りの BG_ZOOM_EXP 乗。遠くの物は地面ほど縮まない)。
static func bg_scale(zoom: float) -> float:
	return pow(zoom, B.BG_ZOOM_EXP)


## 背景の絵を並べる左の端の x(画面の px)の一覧。scroll は絵の px、tex_w は絵の幅、k は縮める倍率。縮みの中心は画面の真ん中
## (寄りが変わっても、画面の真ん中にある絵の点は動かない。tests/test_ui.gd)。
static func bg_tiles(scroll: float, tex_w: float, k: float) -> Array:
	var w := tex_w * k
	var x := B.SCREEN_W * 0.5 - fposmod(scroll, tex_w) * k
	while x > 0.0:
		x -= w
	var out: Array = []
	while x < B.SCREEN_W:
		out.append(x)
		x += w
	return out


## 区域の背景(画面に固定、地面の線の上)。遠くの物ほど引いても小さくならないので bg_scale だけ縮める
## (竜巻が育つと背景の街より大きく見える)。横は bg_scroll だけずらして並べ(絵は横に 1 周でつながる)、上の空いた所は空の色で塗る。
func _draw_back() -> void:
	if world == null or bg_sheet.is_empty() or not (bg_sheet["frames"] as SpriteFrames).has_animation("a%d" % area):
		return
	var tex: Texture2D = bg_sheet["frames"].get_frame_texture("a%d" % area, 0)
	var k := bg_scale(cam.zoom)
	var w := float(tex.get_width()) * k
	var h := float(tex.get_height()) * k
	var y := B.GROUND_SCREEN_Y - h
	back.draw_rect(Rect2(0.0, 0.0, B.SCREEN_W, y + 1.0), Kit.BG_SKY[area])
	for x: float in bg_tiles(bg_scroll, float(tex.get_width()), k):
		back.draw_texture_rect(tex, Rect2(x, y, w, h), false)
	_count("bg/a%d" % area)


func _count(key: String) -> void:
	sprite_draws[key] = int(sprite_draws.get(key, 0)) + 1


## 弾いた物を白く光らせる(GLOW_SHADER で絵の形を白く塗って上に重ねる)。光を切ったら fx が空を返す。
func _draw_glow() -> void:
	if snap.is_empty():
		return
	var lit := fx.flash_ids(Time.get_ticks_msec())
	if lit.is_empty():
		return
	for b: Dictionary in snap["buildings"]:
		if -(int(b["id"]) + 1) in lit and sheets.has(b["kind"]) and b["state"] != "broken":
			Sprites.draw_frame(glow, sheets[b["kind"]], "stand", 0, Vector2(b["x"], 0.0))
	for p: Dictionary in snap["props_near"]:
		if int(p["id"]) in lit and sheets.has(p["kind"]) and p["state"] == "placed":
			Sprites.draw_frame(glow, sheets[p["kind"]], "spin", PLACED_DIRS[int(p["id"]) % PLACED_DIRS.size()],
				Vector2(p["pos"][0], p["pos"][1]))


func _draw_top() -> void:
	var font := Kit.font(600)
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

