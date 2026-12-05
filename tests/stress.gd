# stress(§9.10・R-2・AC-6 の材料): 物 3000 個の面を種つきで作り(小さい物ほど左)、bot に 120 秒動かさせて、world.step() 1 回と snapshot() 1 回の時間を測る。
# 1 フレームの見積り = 60 fps の 1 フレームぶん(2 step)+ snapshot 1 回。描く時間は測れない(窓なし)。巻き込んだ数が 1000 に届いたかも出す。
# 実行: python tools/gd.py run res://tests/stress.gd [秒 [物の数]]
extends SceneTree

const B := preload("res://core/balance.gd")
const Rng := preload("res://core/rng.gd")
const World := preload("res://core/world.gd")
const StageStore := preload("res://core/stage_store.gd")
const Camera := preload("res://ui/camera.gd")
const Bot := preload("res://tests/bot.gd")

const WIDTH := 30000.0
const KINDS := [["can", 5], ["ball", 5], ["bottle", 5], ["flower_pot", 3], ["bucket", 3], ["cardboard", 3], ["trash_can", 2],
	["cone", 2], ["bench", 1], ["vending", 1]]


static func make_stage(n: int, seed_value: int) -> Dictionary:
	var rng := Rng.new(seed_value)
	var total := 0
	for k: Array in KINDS:
		total += int(k[1])
	var props: Array = []
	for i in n:
		var r := rng.range_int(total)
		var kind := ""
		for k: Array in KINDS:
			r -= int(k[1])
			if r < 0:
				kind = k[0]
				break
		props.append({"kind": kind, "x": 0.0})
	# 小さい物ほど左に寄せる(育ちながら右へ進めるように)。並びは種類の順 + 揺れ
	var order := KINDS.map(func(k: Array) -> String: return k[0])
	props.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return order.find(a["kind"]) < order.find(b["kind"]))
	for i in n:
		var u := clampf((i + (rng.unit() - 0.5) * n * 0.15) / n, 0.0, 1.0)
		props[i]["x"] = 200.0 + u * (WIDTH - 400.0)
	return {"version": 1, "id": "stress", "width": WIDTH, "time_seconds": 600, "target_size": 10, "start_x": 300,
		"props": props, "buildings": [], "hazards": []}


static func pct(sorted: Array, p: float) -> int:
	return sorted[mini(int(sorted.size() * p), sorted.size() - 1)]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var seconds := args[0].to_int() if args.size() > 0 else 120
	var n := args[1].to_int() if args.size() > 1 else 3000
	var catalog: Dictionary = StageStore.load_catalog()["catalog"]
	var stage := make_stage(n, 3)
	var errors := StageStore.validate_stage(stage, catalog)
	if not errors.is_empty():
		print(errors)
		quit(1)
		return
	var w := World.new(stage, 1, catalog)
	var bot := Bot.new(catalog, WIDTH)
	var steps: Array = []
	var snaps: Array = []
	var frames: Array = []
	var frame_us := 0
	var ev: Array = []
	var max_pulled := 0
	var max_near := 0  # 1 フレームに描く物の数(描く時間の目安)
	for i in seconds * B.TICK_HZ:
		var input := bot.decide(w.snapshot(), ev)
		var t0 := Time.get_ticks_usec()
		w.step(input)
		var dt := Time.get_ticks_usec() - t0
		steps.append(dt)
		frame_us += dt
		ev = w.events()
		max_pulled = maxi(max_pulled, w.props.pulled.size())
		if i % 2 == 1:  # 60 fps の 1 フレーム = 2 step + 画面の幅の snapshot 1 回
			var half := Camera.new()
			half.snap_to(w.twister.x, w.twister.size, WIDTH)
			var t1 := Time.get_ticks_usec()
			var near: int = w.snapshot(half.half_w() + B.NEAR_MARGIN_PX)["props_near"].size()
			var ds := Time.get_ticks_usec() - t1
			max_near = maxi(max_near, near)
			snaps.append(ds)
			frames.append(frame_us + ds)
			frame_us = 0
	steps.sort()
	snaps.sort()
	frames.sort()
	print("STRESS props=%d seconds=%d gobbled=%d (1000 以上: %s) max_pulled=%d max_props_near=%d size=%.2f mass=%.1f build=%s" % [n, seconds,
		w.twister.serial, "はい" if w.twister.serial >= 1000 else "いいえ", max_pulled, max_near, w.twister.size, w.twister.mass,
		"debug" if OS.is_debug_build() else "release"])
	print("STEP     median=%dus p99=%dus max=%dus" % [pct(steps, 0.5), pct(steps, 0.99), steps[-1]])
	print("SNAPSHOT median=%dus p99=%dus max=%dus" % [pct(snaps, 0.5), pct(snaps, 0.99), snaps[-1]])
	print("FRAME(2 step + snapshot) median=%dus p99=%dus max=%dus  上限 16 ms 以下: %s" % [pct(frames, 0.5), pct(frames, 0.99),
		frames[-1], "はい" if frames[-1] <= 16000 else "いいえ"])
	print("WORST(8 step の最大 × 8 + snapshot の最大)=%dus" % [steps[-1] * B.MAX_STEPS_PER_FRAME + snaps[-1]])
	quit(0)
