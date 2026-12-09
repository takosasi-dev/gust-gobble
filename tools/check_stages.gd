# 面の検査(§2・AC-2): data/props.json と data/stages の全部の面を stage_store の検査に通し、さらに面ごとに
# ・物と建物の全部を巻き込んだ時の大きさで、その面のどの物・建物も飲める(永久に飲めない壁が無い。D-1)
# ・記録(data/replays/<面>.json、bot)を時間切れまで流すと C でない、を見る。失敗 0 なら STAGES_OK と終了コード 0。
# 面ごとに 1 step の時間(中央・p99・最大)も出す(一番重い面を見つける)。
# 実行: python tools/gd.py run res://tools/check_stages.gd
extends SceneTree

const World := preload("res://core/world.gd")
const StageStore := preload("res://core/stage_store.gd")
const Gobble := preload("res://core/gobble.gd")
const Replay := preload("res://core/replay.gd")


func _initialize() -> void:
	var cat := StageStore.load_catalog()
	var bad := 0
	for e: String in cat["errors"]:
		print("NG  ", e)
		bad += 1
	var ids := StageStore.list_ids()
	for id: String in ids:
		var loaded := StageStore.load_stage(id, cat["catalog"])
		var errors: Array = loaded["errors"].duplicate()
		if errors.is_empty():
			errors += _check(id, loaded["stage"], cat["catalog"])
		for e: String in errors:
			print("NG  ", e)
		bad += 1 if not errors.is_empty() else 0
	print("%d 面中 %d 面が失敗" % [ids.size(), bad])
	if bad == 0 and not ids.is_empty():
		print("STAGES_OK")
	quit(0 if bad == 0 and not ids.is_empty() else 1)


static func _check(id: String, stage: Dictionary, catalog: Dictionary) -> Array:
	var errors: Array = []
	var total := 0.0
	for p: Dictionary in stage["props"]:
		total += float(catalog[p["kind"]]["mass"])
	for b: Dictionary in stage["buildings"]:
		for row: Array in catalog[b["kind"]]["parts"]:
			total += float(catalog[row[0]]["mass"]) * int(row[1])
	var most := Gobble.size_of(total)
	for p: Dictionary in stage["props"] + stage["buildings"]:
		if not Gobble.can_absorb(float(catalog[p["kind"]]["size"]), most):
			errors.append("%s: %s(x %d)は全部を巻き込んでも飲めない(全部で大きさ %.2f)" % [id, p["kind"], p["x"], most])
	var rec := Replay.load_replay(id)
	if rec.is_empty():
		errors.append("%s: 記録 data/replays/%s.json が無い(tools/record_replay.gd で作る)" % [id, id])
		return errors
	var w := World.new(stage, int(rec["seed"]), catalog)
	var us: Array = []  # 1 step の時間(重い面を見つける。デバッグ版の値)
	for input: Dictionary in Replay.expand(rec["inputs"]):
		var t0 := Time.get_ticks_usec()
		w.step(input)
		us.append(Time.get_ticks_usec() - t0)
		w.events()
	us.sort()
	if w.state() != "ended" or w.grade == "C":
		errors.append("%s: 記録を流すと %s・評価 %s(大きさ %.2f、目標 %s)" % [id, w.state(), w.grade, w.twister.size, stage["target_size"]])
	print("    %s: 物 %d 個・全部で大きさ %.2f・目標 %s・記録の終わり 大きさ %.2f 評価 %s・step 中央 %dus p99 %dus 最大 %dus" % [id,
		stage["props"].size(), most, stage["target_size"], w.twister.size, w.grade, us[us.size() / 2], us[int(us.size() * 0.99)], us[-1]])
	return errors
