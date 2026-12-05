# tests/bot.gd に面を遊ばせ、入力の列を data/replays/<面>.json に書く(AC-4・--smoke・テストの記録)。結果の大きさと events の数、途中の様子(10 秒ごと・弾かれ・当たり・割れ)を印字する(面を作る時の手がかり)。
# 実行: python tools/gd.py run res://tools/record_replay.gd [面 [秒]]   既定は 1-1 を、時間切れ(stage_end)まで。秒を渡すとそこで切る。
extends SceneTree

const B := preload("res://core/balance.gd")
const World := preload("res://core/world.gd")
const StageStore := preload("res://core/stage_store.gd")
const Replay := preload("res://core/replay.gd")
const Bot := preload("res://tests/bot.gd")


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var id: String = args[0] if args.size() > 0 else "1-1"
	var seconds := args[1].to_int() if args.size() > 1 else 100000
	var catalog: Dictionary = StageStore.load_catalog()["catalog"]
	var loaded := StageStore.load_stage(id, catalog)
	if not loaded["errors"].is_empty():
		print(loaded["errors"])
		quit(1)
		return
	var w := World.new(loaded["stage"], 1, catalog)
	var bot := Bot.new(catalog, float(loaded["stage"]["width"]))
	var inputs: Array = []
	var counts := {}
	var ev: Array = []
	for i in seconds * B.TICK_HZ:
		if w.state() != "playing":
			break
		var input := bot.decide(w.snapshot(), ev)
		inputs.append(input)
		w.step(input)
		ev = w.events()
		for e: Dictionary in ev:
			counts[e["type"]] = int(counts.get(e["type"], 0)) + 1
			if e["type"] in ["bump", "spit_hit", "building_break", "milestone"]:  # 面を作る時の手がかり(どこで何が起きたか)
				var what: String = e.get("target", "")
				if e["type"] == "bump" and not e.get("building", false):
					what = w.props.kind[int(e["id"])]
				print("  %5.1f 秒 x=%.0f 大きさ %.2f %s %s" % [w.tick / float(B.TICK_HZ), w.twister.x, w.twister.size, e["type"], what])
		if w.tick % (10 * B.TICK_HZ) == 0:
			print("  %5.1f 秒 x=%.0f 大きさ %.2f 重さ %.1f" % [w.tick / float(B.TICK_HZ), w.twister.x, w.twister.size, w.twister.mass])
	var doc := {"version": 1, "stage": id, "seed": 1, "inputs": Replay.compress(inputs)}
	var f := FileAccess.open("res://data/replays/%s.json" % id, FileAccess.WRITE)
	f.store_string(JSON.stringify(doc) + "\n")
	f.close()
	print("RECORD %s ticks=%d segments=%d size=%.3f mass=%.3f x=%.0f state=%s grade=%s %s" % [id, inputs.size(), doc["inputs"].size(),
		w.twister.size, w.twister.mass, w.twister.x, w.state(), w.grade, counts])
	quit(0)
