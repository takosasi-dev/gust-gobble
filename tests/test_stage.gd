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
	var props_in := {}  # 区域 → 置く物の種類の数(FR-16: 区域ごとに 10 以上)
	for k: String in cat["catalog"]:
		var e: Dictionary = cat["catalog"][k]
		if e["type"] == "prop":
			props_in[int(e["area"])] = int(props_in.get(int(e["area"]), 0)) + 1
	var ids := StageStore.list_ids()
	var stages_in := {}  # 区域 → 面の数
	for id: String in ids:
		stages_in[int(id.split("-")[0])] = int(stages_in.get(int(id.split("-")[0]), 0)) + 1
		eq(StageStore.load_stage(id, cat["catalog"])["errors"], [], "%s の検査" % id)
	for a: int in stages_in:
		eq(stages_in[a], 3, "区域 %d の面は 3 つ" % a)
		ok(int(props_in.get(a, 0)) >= 10, "区域 %d の置く物が 10 種以上(%d 種)" % [a, int(props_in.get(a, 0))])
	eq(stages_in.keys().filter(func(a: int) -> bool: return a < 1 or a > 4), [], "区域は 1〜4")
	return true


func test_ac9_four_areas_three_stages_and_40_kinds() -> bool:
	# AC-9: 区域 1〜4 に面が各 3、props.json の置く物の種類が 40 以上(FR-16: 区域ごとに 10 以上)
	var cat: Dictionary = StageStore.load_catalog()["catalog"]
	var kinds := 0
	var per := {}
	for k: String in cat:
		if cat[k]["type"] == "prop":
			kinds += 1
			per[int(cat[k]["area"])] = int(per.get(int(cat[k]["area"]), 0)) + 1
	ok(kinds >= 40, "置く物 %d 種(40 以上)" % kinds)
	var want: Array = []
	for a in range(1, 5):
		ok(int(per.get(a, 0)) >= 10, "区域 %d の置く物 %d 種(10 以上)" % [a, int(per.get(a, 0))])
		for n in range(1, 4):
			want.append("%d-%d" % [a, n])
	eq(StageStore.list_ids(), want, "区域 1〜4 に面が各 3")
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
	d = base.duplicate(true)
	d["buildings"] = [{"kind": "shed", "x": 500}]
	d["hazards"] = [{"kind": "water_truck", "x": 300, "dir": -1}, {"kind": "windbreak", "x": 600}, {"kind": "fan", "x": 900, "dir": 1}]
	eq(StageStore.validate_stage(d, cat), [], "建物と邪魔物のある正しい面")
	var bads := [["buildings", [{"kind": "can", "x": 500}], "物を建物に置いた"],
		["props", [{"kind": "shed", "x": 500}], "建物を物に置いた"],
		["props", [{"kind": "roof_panel", "x": 500}], "部品を面に置いた"],
		["buildings", [{"kind": "shed", "x": 2000}], "面の外の建物"],
		["hazards", [{"kind": "tank", "x": 300}], "知らない邪魔物"],
		["hazards", [{"kind": "fan", "x": 300}], "扇風機に向きが無い"],
		["hazards", [{"kind": "water_truck", "x": 300, "dir": 0}], "放水車の向きが 0"]]
	for b: Array in bads:
		var e := base.duplicate(true)
		e[b[0]] = b[1]
		ok(not StageStore.validate_stage(e, cat).is_empty(), b[2])
	return true


func test_catalog_parts_and_buildings_checked() -> bool:
	var prop := {"kind": "x", "size": 1.0, "mass": 1.0, "area": 1, "sprite": "trash_can"}
	var part := {"kind": "p", "size": 0.9, "mass": 1.0, "area": 1, "color": "plank"}
	var bld := {"kind": "b", "size": 1.8, "area": 1, "color": "plank", "parts": [["p", 2]]}
	var doc := {"version": 1, "props": [prop], "parts": [part], "buildings": [bld]}
	eq(StageStore.validate_catalog(doc, true), [], "正しい表")
	var cases := [["parts", "size", 0, "部品の size が 0"], ["parts", "color", "", "部品の色が無い"], ["buildings", "parts", [], "部品が無い建物"],
		["buildings", "parts", [["nope", 1]], "知らない部品"], ["buildings", "parts", [["p", 0]], "部品の数が 0"],
		["buildings", "size", 0.5, "部品より小さい建物"], ["parts", "kind", "x", "props と kind が重複"]]
	for c: Array in cases:
		var d := doc.duplicate(true)
		d[c[0]][0][c[1]] = c[2]
		ok(not StageStore.validate_catalog(d, true).is_empty(), c[3])
	return true


func test_inv1_same_input_same_snapshot() -> bool:
	for id: String in StageStore.list_ids():
		var a := play(id, 600)
		var b := play(id, 600)
		eq(a["snapshots"].size(), b["snapshots"].size(), "%s: snapshot の数" % id)
		var same := true
		for i in a["snapshots"].size():
			if var_to_str(a["snapshots"][i]) != var_to_str(b["snapshots"][i]):
				errors.append("%s: %d 番目の snapshot が違う" % [id, i])
				same = false
				break
		ok(same, "%s: INV-1" % id)
		eq(var_to_str(a["events"]), var_to_str(b["events"]), "%s: events も同じ" % id)
	return true


func test_every_stage_replay_clears_and_teaches() -> bool:
	# 区域 1 の各面: 記録(bot)を時間切れまで流すと C でない・どの面も途中で弾かれて、弾かれた物を後で巻き込む(§1)・
	# 面ごとに新しい物を出す(1-2 は放水車・防風壁・物置、1-3 は扇風機・家と大きい物)
	var teach := {"1-1": [], "1-2": ["water_truck", "windbreak", "shed"], "1-3": ["fan", "house", "tree", "street_lamp", "slide", "parasol"]}
	for id: String in StageStore.list_ids():
		var r := play(id)
		var w: World = r["world"]
		var ev: Array = r["events"]
		eq(w.state(), "ended", "%s: 時間切れまで" % id)
		eq(w.tick, Replay.expand(Replay.load_replay(id)["inputs"]).size(), "%s: 記録の全部を流した" % id)
		ok(w.grade in ["S", "A", "B"], "%s: 目標に届く(%s、大きさ %.2f)" % [id, w.grade, w.twister.size])
		var bumped := {}
		var late := 0
		for e: Dictionary in ev:
			if e["type"] == "bump" and not e.get("building", false):
				bumped[int(e["id"])] = true
			elif e["type"] == "gobble" and bumped.has(int(e["id"])):
				late += 1
		ok(late >= 1, "%s: 弾かれた物を後で巻き込む" % id)
		var kinds := {}
		for p: Dictionary in w.stage["props"] + w.stage["buildings"] + w.stage["hazards"]:
			kinds[p["kind"]] = true
		for k: String in teach.get(id, []):
			ok(kinds.has(k), "%s に %s がある" % [id, k])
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


func test_1_1_phase2_section_playthrough() -> bool:
	# 1-1 の右の区画を記録のとおり通す: 放水を浴びて吐き返す → 防風壁を吐いて壊す → 扇風機の向かい風 → 物置が揺れて割れる → 家を吐いて割る → 時間切れと評価
	var r := play("1-1")
	var w: World = r["world"]
	var ev: Array = r["events"]
	var hits: Array = ev.filter(func(e: Dictionary) -> bool: return e["type"] == "spit_hit").map(func(e: Dictionary) -> String: return e["target"])
	for target: String in ["water_truck", "windbreak", "building"]:
		ok(target in hits, "吐いた物が %s に当たる" % target)
	var warn: Array = ev.filter(func(e: Dictionary) -> bool: return e["type"] == "building_warn")
	var brk: Array = ev.filter(func(e: Dictionary) -> bool: return e["type"] == "building_break" and int(e["id"]) == 0)
	ok(warn.size() >= 1 and brk.size() == 1, "物置が揺れて割れる")
	if warn.size() >= 1 and brk.size() == 1:
		ok(int(brk[0]["tick"]) - int(warn[-1]["tick"]) >= B.BREAK_WARN_TICKS, "揺れの予兆の後に割れる")
	eq(w.hazards.map(func(h: Dictionary) -> String: return h["state"]), ["stopped", "broken", "active"], "放水車は止まり・防風壁は壊れ・扇風機は動いたまま")
	eq(w.buildings.map(func(b: Dictionary) -> String: return b["state"]), ["broken", "broken"], "建物は両方割れた")
	eq(ev.filter(func(e: Dictionary) -> bool: return e["type"] == "time_low").size(), 1, "残り 10 秒")
	var ends: Array = ev.filter(func(e: Dictionary) -> bool: return e["type"] == "stage_end")
	eq(ends.size(), 1, "時間切れ")
	eq(w.state(), "ended", "終わり")
	ok(not ends.is_empty() and ends[0]["grade"] in ["S", "A", "B"], "目標に届いて C でない")
	return true
