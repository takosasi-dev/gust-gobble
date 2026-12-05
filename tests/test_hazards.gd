# 邪魔する物 3 種(FR-9〜FR-11)と、制限時間・評価・終わり(FR-12・FR-14・D-10・§9.8)を tick の単位で確かめる。
# 放水車: 前の水の中だけ重さを毎秒 WATER_DRAIN 失い、吐いた物で止まる。AC-7(10 分当て続けても 0 未満にならない)。
# 防風壁: 大きさに関係なく通れず、向こうの物も吸えない。吐いた物で壊れる。扇風機: 前の風の中だけ向いている方へ押す。吐いた物では止まらない。
extends "res://tests/suite.gd"

const B := preload("res://core/balance.gd")
const World := preload("res://core/world.gd")
const Gobble := preload("res://core/gobble.gd")
const Grade := preload("res://core/grade.gd")
const T := preload("res://tests/test_gobble.gd")
const TB := preload("res://tests/test_building.gd")

const IDLE := {"move": 0, "suck": false}
const SPIT := {"move": 0, "suck": false, "spit": true}


static func world(props: Array, hazards: Array, start_x: float = 1000.0, seconds: int = 60) -> World:
	var s := TB.stage(props, [], hazards, 8000.0, start_x)
	s["time_seconds"] = seconds
	return World.new(s, 1, TB.CATALOG)


func test_water_truck_drains_only_in_front() -> bool:
	# 放水車は x 1500 で左向き。水は前の端(1380)から 640 px(740〜1380)
	var truck := {"kind": "water_truck", "x": 1500, "dir": -1}
	var w := world([], [truck], 1000.0)
	T.give(w, 10.0)
	T.run(w, B.TICK_HZ)
	ok(absf(w.twister.mass - (10.0 - B.WATER_DRAIN)) < 1e-6, "1 秒で WATER_DRAIN 失う(今 %f)" % w.twister.mass)
	ok(absf(w.twister.size - Gobble.size_of(w.twister.mass)) < 1e-9, "大きさも減る")
	ok(w.hazards[0]["hitting"], "当たっている印")
	var behind := world([], [truck], 2000.0)  # 後ろ
	T.give(behind, 10.0)
	T.run(behind, B.TICK_HZ)
	eq(behind.twister.mass, 10.0, "放水車の後ろでは減らない")
	var far := world([], [truck], 400.0)  # 水の先より遠い
	T.give(far, 10.0)
	T.run(far, B.TICK_HZ)
	eq(far.twister.mass, 10.0, "水の届かない所では減らない")
	return true


func test_water_truck_stopped_by_spit() -> bool:
	var w := world([], [{"kind": "water_truck", "x": 1300, "dir": -1}], 1000.0)
	T.give(w, 10.0)
	w.twister.by_kind = {"mid": [1, 0.3]}
	var e := T.run(w, 1, SPIT)
	e.append_array(T.run(w, B.SPIT_TICKS))
	var hits := T.types(e, "spit_hit")
	eq(hits.map(func(h: Dictionary) -> String: return h["target"]), ["water_truck"], "吐いた物が放水車に当たる")
	eq(w.hazards[0]["state"], "stopped", "止まる")
	var m := w.twister.mass
	T.run(w, B.TICK_HZ)
	eq(w.twister.mass, m, "止まった放水車の水では減らない")
	return true


func test_ac7_ten_minutes_of_water_never_negative() -> bool:
	var w := world([["tiny", 1000.0]], [{"kind": "water_truck", "x": 1300, "dir": -1}], 1000.0, 700)
	T.give(w, 3.0)
	var low := INF
	for i in 10 * 60 * B.TICK_HZ:
		w.step(IDLE)
		w.events()
		low = minf(low, w.twister.mass)
	eq(w.state(), "playing", "10 分の間、面は続いている(終わりの後の空回りで通っていない)")
	ok(low >= 0.0, "重さが 0 未満にならない(INV-3、AC-7): 最小 %f" % low)
	eq(w.twister.mass, 0.0, "水を浴び続けると 0 で止まる")
	eq(w.twister.size, B.SIZE_BASE, "大きさは最小")
	return true


func test_windbreak_blocks_any_size() -> bool:
	for mass: float in [0.0, 200.0]:  # 大きさ 1 と 8.3
		var w := world([], [{"kind": "windbreak", "x": 2000}], 1000.0)
		T.give(w, mass)
		T.run(w, 6 * B.TICK_HZ, {"move": 1, "suck": false})
		ok(w.twister.x <= 2000.0 - B.WALL_HALF_PX - w.twister.half_w() + 1e-6, "大きさ %.1f で防風壁を越えない" % w.twister.size)
		ok(w.twister.x > 1800.0 - w.twister.half_w(), "壁の手前まで来ている")
	return true


func test_windbreak_blocks_suck_and_breaks_by_spit() -> bool:
	# 壁の向こう 40 px の物は吸う範囲の中だが、壁が立っている間は吸わない
	var w := world([["tiny", 2040.0]], [{"kind": "windbreak", "x": 2000}], 1000.0)
	T.give(w, 4.0)
	w.twister.by_kind = {"mid": [1, 0.3]}
	var e := T.run(w, 3 * B.TICK_HZ, {"move": 1, "suck": true})
	eq(T.types(e, "pull").size(), 0, "壁の向こうは吸わない")
	e = T.run(w, 1, {"move": 1, "suck": false, "spit": true})
	e.append_array(T.run(w, B.SPIT_TICKS))
	eq(T.types(e, "spit_hit").map(func(h: Dictionary) -> String: return h["target"]), ["windbreak"], "吐いた物が防風壁に当たる")
	eq(w.hazards[0]["state"], "broken", "壊れる")
	e = T.run(w, 2 * B.TICK_HZ, {"move": 1, "suck": false})
	ok(T.types(e, "gobble").size() >= 1, "壊れたら向こうの物を巻き込める")
	ok(w.twister.x > 2000.0, "通れる")
	return true


func test_fast_spit_never_passes_through_windbreak() -> bool:
	# 大きい竜巻の吐いた物は 1 tick に 40 px 飛ぶ(防風壁の幅 32 px より速い)。竜巻の位置を 1 px ずつ 40 通りずらしても、必ず当たる
	var missed: Array = []
	for i in 40:
		var w := world([], [{"kind": "windbreak", "x": 2000}], 1000.0 + i)
		T.give(w, 200.0)
		w.twister.by_kind = {"mid": [1, 0.3]}
		var e := T.run(w, 1, SPIT)
		e.append_array(T.run(w, B.SPIT_TICKS + 2))
		if T.types(e, "spit_hit").size() != 1 or w.hazards[0]["state"] != "broken":
			missed.append(i)
		var id: int = T.types(e, "spit")[0]["id"]
		ok(w.props.cells[w.props.cell_of(w.props.x[id])].count(id) == 1, "吐いた物は格子に 1 回だけ入る")
	eq(missed, [], "すり抜けた位置")
	# 着地の直前の区間に壁がある時も当たる(落ちる所が壁のすぐ向こう)
	var land := minf(B.SPIT_DIST * Gobble.size_of(199.7) * B.SCREEN_PX_PER_M, B.SCATTER_DIST_MAX_PX)
	var w2 := world([], [{"kind": "windbreak", "x": 1000.0 + land - 20.0}], 1000.0)
	T.give(w2, 200.0)
	w2.twister.by_kind = {"mid": [1, 0.3]}
	var e2 := T.run(w2, 1, SPIT)
	e2.append_array(T.run(w2, B.SPIT_TICKS + 2))
	eq(T.types(e2, "spit_hit").size(), 1, "最後の区間でも当たる")
	return true


func test_fan_pushes_in_its_direction() -> bool:
	# 扇風機は x 2000 で左向き。風は 1940 から 960 px(980〜1940)
	var fan := {"kind": "fan", "x": 2000, "dir": -1}
	var w := world([], [fan], 1500.0)
	T.run(w, B.TICK_HZ)
	ok(absf(w.twister.x - (1500.0 - B.FAN_SPEED)) < 1e-6, "1 秒で FAN_SPEED px 左へ押す(今 %f)" % w.twister.x)
	var against := world([], [fan], 1500.0)
	T.run(against, B.TICK_HZ, {"move": 1, "suck": false})
	var free := world([], [], 1500.0)
	T.run(free, B.TICK_HZ, {"move": 1, "suck": false})
	ok(against.twister.x < free.twister.x - B.FAN_SPEED * 0.9, "向かい風では進みが遅い")
	var out := world([], [fan], 500.0)
	T.run(out, B.TICK_HZ)
	eq(out.twister.x, 500.0, "風の外では押さない")
	var back := world([], [fan], 2500.0)
	T.run(back, B.TICK_HZ)
	eq(back.twister.x, 2500.0, "扇風機の後ろでは押さない")
	return true


func test_fan_not_stopped_by_spit() -> bool:
	var w := world([], [{"kind": "fan", "x": 1250, "dir": -1}], 1000.0)
	T.give(w, 2.0)
	w.twister.by_kind = {"mid": [1, 0.3]}
	var e := T.run(w, 1, SPIT)
	e.append_array(T.run(w, B.SPIT_TICKS))
	eq(T.types(e, "spit_hit").size(), 0, "扇風機には当たらない(仕様書に止め方が無い)")
	eq(w.hazards[0]["state"], "active", "動いたまま")
	return true


func test_time_low_and_stage_end() -> bool:
	var w := world([], [], 1000.0, 12)
	var e := T.run(w, 12 * B.TICK_HZ + 50)
	var low := T.types(e, "time_low")
	eq(low.size(), 1, "残り 10 秒で 1 回(FR-12)")
	var ends := T.types(e, "stage_end")
	eq(ends.size(), 1, "時間切れで 1 回")
	eq(w.tick, 12 * B.TICK_HZ, "終わった後は tick も進まない")
	eq(w.state(), "ended", "終わり")
	eq(w.time_left_ticks, 0, "残り 0")
	eq(ends[0]["grade"] if not ends.is_empty() else "", "C", "大きさ 1 で目標 3 に届かない")
	var x := w.twister.x
	T.run(w, 10, {"move": 1, "suck": false})
	eq(w.twister.x, x, "終わった後は動かない")
	return true


func test_target_does_not_end_stage_d10() -> bool:
	var w := world([], [], 1000.0, 5)
	T.give(w, 200.0)  # 目標 3 を大きく越える
	var e := T.run(w, 4 * B.TICK_HZ)
	eq(T.types(e, "stage_end").size(), 0, "目標に届いても、時間いっぱいまで続く")
	e = T.run(w, B.TICK_HZ)
	eq(T.types(e, "stage_end").map(func(s: Dictionary) -> String: return s["grade"]), ["S"], "終わりに評価")
	return true


func test_grade_thresholds() -> bool:
	eq(Grade.of(6.0, 3.0), "S", "目標の S_MUL 倍ちょうど")
	eq(Grade.of(5.99, 3.0), "A", "S の手前")
	eq(Grade.of(3.0 * B.A_MUL, 3.0), "A", "A_MUL 倍ちょうど")
	eq(Grade.of(4.19, 3.0), "B", "A の手前")
	eq(Grade.of(3.0, 3.0), "B", "目標ちょうど")
	eq(Grade.of(2.99, 3.0), "C", "届かない")
	return true


func test_result_rows_and_biggest() -> bool:
	var w := world([["tiny", 1000.0], ["tiny", 1010.0], ["mid", 1020.0]], [], 1000.0, 3)
	T.run(w, 3 * B.TICK_HZ + 10)
	var r := w.result()
	eq(r["grade"], "C", "評価")
	eq(r["rows"], [["mid", 1, 0.3], ["tiny", 2, 0.1]], "種類ごとの数と重さ(重い順)")
	eq(r["biggest"], "mid", "一番大きい 1 個")
	ok(absf(float(r["size"]) - Gobble.size_of(0.4)) < 1e-9, "終わりの大きさ")
	return true
