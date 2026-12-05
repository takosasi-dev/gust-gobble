# 面と物の表のテスト: 同梱の props.json と全部の面が検査を通る(AC-2)、検査が悪い物を止める(§9.7・§10)、
# 同じ面・種・入力で snapshot が同じ(INV-1)、1-1 の記録を 2 回流して大きさと重さが同じ(AC-4)、
# 1-1 を記録のとおり通しで遊ぶと「弾かれた物を、育ってから巻き込む」が起きる(§1・成功の状態 1)、格子が崩れない。
extends "res://tests/suite.gd"

const B := preload("res://core/balance.gd")
const World := preload("res://core/world.gd")
const StageStore := preload("res://core/stage_store.gd")
const Replay := preload("res://core/replay.gd")
const Props := preload("res://core/props.gd")


## 1-1 を記録のとおり流す。{world, events, snapshots(each 秒ごと)}。
static func play(stage_id: String, each_ticks: int = 0) -> Dictionary:
	var catalog: Dictionary = StageStore.load_catalog()["catalog"]
	var rec := Replay.load_replay(stage_id)
	var w := World.new(StageStore.load_stage(stage_id, catalog)["stage"], int(rec["seed"]), catalog)
	var events: Array = []
	var snaps: Array = []
	for input: Dictionary in Replay.expand(rec["inputs"]):
		w.step(input)
		for e: Dictionary in w.events():
			e["tick"] = w.tick
			events.append(e)
		if each_ticks > 0 and w.tick % each_ticks == 0:
			snaps.append(w.snapshot())
	return {"world": w, "events": events, "snapshots": snaps}


func test_ac2_bundled_data_passes() -> bool:
	var cat := StageStore.load_catalog()
	eq(cat["errors"], [], "props.json の検査")
	eq(cat["catalog"].size(), 10, "Phase 1 の小物 10 種")
	var ids := StageStore.list_ids()
	ok(ids.has("1-1"), "1-1 がある")
	for id: String in ids:
		eq(StageStore.load_stage(id, cat["catalog"])["errors"], [], "%s の検査" % id)
	for k: String in cat["catalog"]:
		eq(int(cat["catalog"][k]["area"]), 1, "%s は区域 1" % k)
	return true


func test_catalog_check_rejects_bad() -> bool:
	var good := {"kind": "x", "size": 1.0, "mass": 1.0, "area": 1, "sprite": "trash_can"}
	eq(StageStore.validate_catalog({"version": 1, "props": [good]}, true), [], "正しい物")
	var dup := StageStore.validate_catalog({"version": 1, "props": [good, good]}, true)
	ok(dup.size() == 1 and "重複" in str(dup[0]), "kind の重複")
	var bad := good.duplicate()
	bad["size"] = 0
	ok(not StageStore.validate_catalog({"version": 1, "props": [bad]}, true).is_empty(), "size が 0")
	bad = good.duplicate()
	bad["mass"] = -1.0
	ok(not StageStore.validate_catalog({"version": 1, "props": [bad]}, true).is_empty(), "mass が負")
	bad = good.duplicate()
	bad["sprite"] = "no_such_sheet"
	ok(not StageStore.validate_catalog({"version": 1, "props": [bad]}, true).is_empty(), "シートが無い")
	eq(StageStore.validate_catalog({"version": 1, "props": [bad]}, false), [], "シートを見ない時は通す")
	return true


func test_stage_check_rejects_bad() -> bool:
	var cat: Dictionary = StageStore.load_catalog()["catalog"]
	var base := {"version": 1, "id": "t", "width": 1000, "time_seconds": 60, "target_size": 3, "start_x": 100,
		"props": [{"kind": "can", "x": 10}], "buildings": [], "hazards": []}
	eq(StageStore.validate_stage(base, cat), [], "正しい面")
	var many: Array = []
	for i in B.STAGE_PROPS_MAX + 1:
		many.append({"kind": "can", "x": 10})
	var d := base.duplicate(true)
	d["props"] = many
	ok(not StageStore.validate_stage(d, cat).is_empty(), "物が 3000 を超えたら読み込まない(§10)")
	d["props"] = many.slice(0, B.STAGE_PROPS_MAX)
	eq(StageStore.validate_stage(d, cat), [], "3000 個ちょうどは読む")
	d = base.duplicate(true)
	d["props"] = [{"kind": "person", "x": 10}]
	ok(not StageStore.validate_stage(d, cat).is_empty(), "知らない物")
	d = base.duplicate(true)
	d["props"] = [{"kind": "can", "x": 1001}]
	ok(not StageStore.validate_stage(d, cat).is_empty(), "面の外の物")
	d = base.duplicate(true)
	d["start_x"] = -1
	ok(not StageStore.validate_stage(d, cat).is_empty(), "面の外の始まり")
	d = base.duplicate(true)
	d.erase("target_size")
	ok(not StageStore.validate_stage(d, cat).is_empty(), "目標の大きさが無い")
	return true


func test_inv1_same_input_same_snapshot() -> bool:
	var a := play("1-1", 600)
	var b := play("1-1", 600)
	eq(a["snapshots"].size(), b["snapshots"].size(), "snapshot の数")
	var same := true
	for i in a["snapshots"].size():
		if var_to_str(a["snapshots"][i]) != var_to_str(b["snapshots"][i]):
			errors.append("%d 番目の snapshot が違う" % i)
			same = false
			break
	ok(same, "INV-1")
	eq(var_to_str(a["events"]), var_to_str(b["events"]), "events も同じ")
	return true


func test_ac4_replay_twice_same_size_and_mass() -> bool:
	var a: World = play("1-1")["world"]
	var b: World = play("1-1")["world"]
	eq(a.twister.size, b.twister.size, "終わりの size")
	eq(a.twister.mass, b.twister.mass, "終わりの mass")
	ok(a.tick == Replay.expand(Replay.load_replay("1-1")["inputs"]).size(), "記録の全部を流した")
	return true


func test_1_1_playthrough_bumped_then_gobbled() -> bool:
	var r := play("1-1")
	var w: World = r["world"]
	var ev: Array = r["events"]
	var bumped := {}
	var late := 0
	var first_bump := -1
	for e: Dictionary in ev:
		if e["type"] == "bump":
			bumped[int(e["id"])] = true
			if first_bump < 0:
				first_bump = int(e["tick"])
		elif e["type"] == "gobble" and bumped.has(int(e["id"])):
			late += 1
	ok(late >= 2, "弾かれた物を後で巻き込んだ数 %d(§1・成功の状態 1)" % late)
	ok(first_bump >= 10 * B.TICK_HZ and first_bump < 20 * B.TICK_HZ, "最初に弾かれるのは 10〜20 秒(§1): %d tick" % first_bump)
	var first_id := -1
	for e: Dictionary in ev:
		if e["type"] == "bump":
			first_id = int(e["id"])
			break
	var soon: Array = ev.filter(func(e: Dictionary) -> bool:
		return e["type"] == "gobble" and int(e["id"]) == first_id and int(e["tick"]) < first_bump + 5 * B.TICK_HZ)
	eq(soon.size(), 0, "最初に弾かれた物を、すぐ(5 秒以内)には巻き込まない(壁越しに吸って育たない)")
	var before_first: Array = ev.filter(func(e: Dictionary) -> bool: return e["type"] == "gobble" and int(e["tick"]) < first_bump)
	ok(before_first.size() >= 3, "最初の弾かれの前に小物を巻き込んでいる")
	ok(w.twister.size >= float(w.stage["target_size"]), "目標の大きさ %s に届く(今 %.2f)" % [w.stage["target_size"], w.twister.size])
	ok(ev.any(func(e: Dictionary) -> bool: return e["type"] == "milestone"), "区切りの大きさを越える")
	# 格子: 置いてある物はちょうど 1 回、自分の x の帯にだけいる
	var p: Props = w.props
	var seen := {}
	for c in p.cells.size():
		for id: int in p.cells[c]:
			ok(not seen.has(id), "%d が 2 か所にいる" % id)
			seen[id] = true
			eq(p.state[id], Props.PLACED, "格子の物は置いてある")
			eq(c, p.cell_of(p.x[id]), "%d の帯" % id)
	for id in p.count():
		if p.state[id] == Props.PLACED:
			ok(seen.has(id), "置いてある %d が格子にいない" % id)
	return true


func test_snapshot_near_and_time() -> bool:
	var cat: Dictionary = StageStore.load_catalog()["catalog"]
	var w := World.new(StageStore.load_stage("1-1", cat)["stage"], 1, cat)
	var s := w.snapshot(500.0)
	for p: Dictionary in s["props_near"]:
		ok(absf(float(p["pos"][0]) - w.twister.x) <= 500.0, "半幅の外の物が混じる")
	ok(s["props_near"].size() < w.props.count(), "全部は返さない")
	eq(s["time_left_ticks"], int(w.stage["time_seconds"]) * B.TICK_HZ, "残り時間")
	for k: String in ["twister", "props_near", "recent_gobbled", "hazards", "time_left_ticks", "tick"]:
		ok(s.has(k), "snapshot に %s(§9.3)" % k)
	return true
