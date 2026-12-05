# 巻き込みの決まりを tick の単位で確かめる(core/gobble.gd・twister.gd・props.gd)。物の表はテスト用の小さな物を渡す(絵に依らない)。
# AC-5(0.5 は飲め、0.51 は弾かれる)、D-2 の大きさ、螺旋で巻き込むまでの tick、強く吸う、弾かれの重さと間、散らばり、§10 の端の場合、INV-3。
extends "res://tests/suite.gd"

const B := preload("res://core/balance.gd")
const World := preload("res://core/world.gd")
const Gobble := preload("res://core/gobble.gd")
const Props := preload("res://core/props.gd")

const CATALOG := {
	"a": {"size": 0.5, "mass": 0.2, "area": 1, "sprite": "a"},
	"b": {"size": 0.51, "mass": 0.3, "area": 1, "sprite": "b"},
	"tiny": {"size": 0.1, "mass": 0.05, "area": 1, "sprite": "tiny"},
	"big": {"size": 2.0, "mass": 5.0, "area": 1, "sprite": "big"},
}
const IDLE := {"move": 0, "suck": false}


static func stage(props: Array, width: float = 4000.0, start_x: float = 400.0) -> Dictionary:
	return {"version": 1, "id": "t", "width": width, "time_seconds": 60, "target_size": 3, "start_x": start_x,
		"props": props.map(func(p: Array) -> Dictionary: return {"kind": p[0], "x": p[1]}), "buildings": [], "hazards": []}


static func run(w: World, ticks: int, input: Dictionary = IDLE) -> Array:
	var all: Array = []
	for i in ticks:
		w.step(input)
		all.append_array(w.events())
	return all


static func types(events: Array, t: String) -> Array:
	return events.filter(func(e: Dictionary) -> bool: return e["type"] == t)


## 竜巻の重さを決めて大きさを合わせる(巻き込んだ物の記録には tiny を足す)。
static func give(w: World, mass: float, tinies: int = 0) -> void:
	w.twister.mass = mass
	w.twister.size = Gobble.size_of(mass)
	for i in tinies:
		w.twister.serial += 1
		w.twister.recent.append({"kind": "tiny", "n": w.twister.serial})


func test_ac5_half_is_gobbled_and_051_bumps() -> bool:
	eq(Gobble.size_of(0.0), 1.0, "重さ 0 の大きさ")
	ok(Gobble.can_absorb(0.5, 1.0) and not Gobble.can_absorb(0.51, 1.0), "D-1 の境")
	var wa := World.new(stage([["a", 400.0]]), 1, CATALOG)
	var ea := run(wa, 600)
	eq(types(ea, "gobble").size(), 1, "0.5 は巻き込む")
	eq(types(ea, "bump").size(), 0, "0.5 は弾かれない")
	var wb := World.new(stage([["b", 400.0]]), 1, CATALOG)
	var eb := run(wb, 600)
	eq(types(eb, "gobble").size(), 0, "0.51 は巻き込まない")
	ok(types(eb, "bump").size() >= 1, "0.51 は弾かれる")
	return true


func test_size_formula_d2() -> bool:
	ok(absf(Gobble.size_of(1.0) - pow(2.0, B.SIZE_EXP) * B.SIZE_BASE) < 1e-9, "重さ 1")
	ok(absf(Gobble.size_of(31.0) - pow(32.0, B.SIZE_EXP) * B.SIZE_BASE) < 1e-9, "重さ 31")
	eq(Gobble.size_of(-5.0), B.SIZE_BASE, "負の重さは 0 と同じ")
	return true


func test_pull_spiral_ticks() -> bool:
	# 100 px 先の物: 吸い始めの半径 = 100 / 80 = 1.25。1 tick に PULL_RATE / 120 ずつ縮み、CORE_RADIUS 未満で巻き込む
	var w := World.new(stage([["a", 500.0]]), 1, CATALOG)
	var at := -1
	var pulled_at := -1
	for i in 600:
		w.step(IDLE)
		for e: Dictionary in w.events():
			if e["type"] == "pull":
				pulled_at = w.tick
			if e["type"] == "gobble":
				at = w.tick
				eq(e["kind"], "a", "巻き込んだ物")
				ok(absf(float(e["new_size"]) - Gobble.size_of(0.2)) < 1e-9, "new_size は D-2")
	eq(pulled_at, 1, "吸う範囲(128 px)の中なので最初の tick で吸い始める")
	var want := int(ceil((1.25 - B.CORE_RADIUS) / (B.PULL_RATE / B.TICK_HZ) - 1e-9))
	ok(absi(at - want) <= 1, "巻き込むまで %d tick のはずが %d" % [want, at])
	ok(absf(w.twister.mass - 0.2) < 1e-9, "重さを足す")
	eq(w.twister.by_kind, {"a": [1, 0.2]}, "種類ごとの数と重さ(D-4)")
	eq(w.twister.recent.size(), 1, "最新の巻き込み")
	return true


func test_strong_suck_reaches_further_and_slows() -> bool:
	# 170 px 先: 普通の範囲 128 px の外、強く吸う範囲 192 px の中
	var w := World.new(stage([["a", 570.0]]), 1, CATALOG)
	eq(types(run(w, 5), "pull").size(), 0, "普通は吸わない")
	var w2 := World.new(stage([["a", 570.0]]), 1, CATALOG)
	eq(types(run(w2, 5, {"move": 0, "suck": true}), "pull").size(), 1, "強く吸うと吸う")
	var fast := World.new(stage([]), 1, CATALOG)
	var slow := World.new(stage([]), 1, CATALOG)
	run(fast, 240, {"move": 1, "suck": false})
	run(slow, 240, {"move": 1, "suck": true})
	ok(absf(fast.twister.vel - B.SPEED_BASE) < 1e-6, "最高速")
	ok(absf(slow.twister.vel - B.SPEED_BASE * B.SUCK_SLOW) < 1e-6, "強く吸う間は遅い(FR-3)")
	return true


func test_speed_grows_with_size_fr1() -> bool:
	var small := World.new(stage([]), 1, CATALOG)
	var large := World.new(stage([]), 1, CATALOG)
	give(large, 31.0)
	ok(large.twister.max_speed() > small.twister.max_speed(), "大きいほど速い")
	ok(absf(large.twister.max_speed() - B.SPEED_BASE * (1.0 + B.SPEED_BY_SIZE * (large.twister.size - 1.0))) < 1e-6, "SPEED_BY_SIZE の式")
	return true


func test_bump_loss_cooldown_and_push() -> bool:
	var w := World.new(stage([["big", 420.0]]), 1, CATALOG)
	give(w, 2.0)
	var e := run(w, 1)
	var bumps := types(e, "bump")
	eq(bumps.size(), 1, "重なった tick で弾かれる")
	ok(absf(float(bumps[0]["lost_mass"]) - 2.0 * B.BUMP_LOSS) < 1e-9, "BUMP_LOSS ぶん失う")
	ok(absf(w.twister.mass - 2.0 * (1.0 - B.BUMP_LOSS)) < 1e-9, "重さが減る")
	ok(w.twister.vel < 0.0, "弾かれた向き(左)へ押し戻す")
	eq(w.hitstop_left, B.HITSTOP_BUMP, "ヒットストップ")
	# 間の中で重ね直しても、重さは失わない(押し戻しはする)
	run(w, B.HITSTOP_BUMP)
	w.twister.x = 405.0  # 竜巻が左、物が右
	w.twister.vel = 100.0
	eq(types(run(w, 1), "bump").size(), 0, "BUMP_COOLDOWN の間は弾かれの event を出さない")
	ok(w.twister.vel < 0.0, "間の中でも押し戻す(すり抜けない)")
	w.twister.x = 405.0
	w.tick = B.BUMP_COOLDOWN + 2
	eq(types(run(w, 1), "bump").size(), 1, "間が過ぎればまた弾かれる")
	return true


func test_hitstop_freezes_core() -> bool:
	var w := World.new(stage([["big", 420.0], ["a", 3000.0]]), 1, CATALOG)
	give(w, 2.0)
	run(w, 1)
	var x := w.twister.x
	var left := w.time_left_ticks
	run(w, B.HITSTOP_BUMP, {"move": 1, "suck": false})
	eq(w.twister.x, x, "止めの間は動かない")
	eq(w.time_left_ticks, left, "止めの間は時間も進まない")
	run(w, 1, {"move": 1, "suck": false})
	ok(w.twister.x != x, "明けたら動く")
	return true


func test_scatter_lands_capped_and_regrabbable() -> bool:
	# 重さ 12、tiny を 20 個巻き込んだことにして弾かれる。失う 0.36 の中に tiny(0.05)が 7 個収まるが、散らすのは SCATTER_MAX まで
	var w := World.new(stage([["big", 1020.0]], 8000.0, 1000.0), 1, CATALOG)
	give(w, 12.0, 20)
	w.twister.by_kind = {"tiny": [20, 1.0]}
	var e := run(w, 1)
	var sc := types(e, "scatter")
	eq(sc.size(), 1, "散らばる")
	var ids: Array = sc[0]["ids"]
	eq(ids.size(), B.SCATTER_MAX, "散らばる数の上限")
	eq(w.twister.recent.size(), 20 - B.SCATTER_MAX, "散らばった物は最新の巻き込みから抜ける")
	eq(int(w.twister.by_kind["tiny"][0]), 20 - B.SCATTER_MAX, "種類ごとの数も減る")
	run(w, B.SCATTER_TICKS + B.HITSTOP_BUMP + 2)
	var tx := 1020.0  # 弾かれた時の竜巻の位置の近く
	for id: int in ids:
		if w.props.state[id] == Props.PULLED or w.props.state[id] == Props.GOBBLED:
			continue  # 着いてすぐ吸い直されることもある(拾い直せる)
		eq(w.props.state[id], Props.PLACED, "着いたら置いてある状態に戻る")
		eq(w.props.y[id], 0.0, "地面の上")
		ok(absf(w.props.x[id] - tx) <= B.SCATTER_DIST_MAX_PX + 40.0, "散らばる距離の上限(§10)")
		ok(w.props.x[id] < tx, "押し戻される向き(左)へ散らばる")
		ok(id in w.props.cells[w.props.cell_of(w.props.x[id])], "格子に戻る")
	return true


func test_early_bump_scatters_at_least_one() -> bool:
	# Phase 2 の決定: 失う重さ(0.6 × 0.03 = 0.018)が一番軽い物(tiny 0.05)より小さくても、最新の 1 個は散らす
	var w := World.new(stage([["big", 420.0]]), 1, CATALOG)
	give(w, 0.6, 3)
	w.twister.by_kind = {"tiny": [3, 0.15]}
	var e := run(w, 1)
	var sc := types(e, "scatter")
	eq(sc.size(), 1, "序盤でも散らばる")
	eq(sc[0]["ids"].size() if not sc.is_empty() else 0, 1, "1 個だけ")
	eq(w.twister.recent.size(), 2, "最新の巻き込みから抜ける")
	ok(absf(float(types(e, "bump")[0]["lost_mass"]) - 0.05) < 1e-9, "散らした物の重さを失う(拾い直しで増えない)")
	ok(absf(w.twister.mass - 0.55) < 1e-9, "重さ 0.6 → 0.55")
	var w0 := World.new(stage([["big", 420.0]]), 1, CATALOG)
	eq(types(run(w0, 1), "scatter").size(), 0, "何も巻き込んでいなければ散らさない")
	return true


func test_inv3_mass_never_negative() -> bool:
	var w := World.new(stage([["big", 420.0]]), 1, CATALOG)
	for i in 400:
		w.twister.x = 420.0
		w.step({"move": 1, "suck": true})
		w.events()
		if w.twister.mass < 0.0:
			errors.append("重さが 0 未満: %f" % w.twister.mass)
			break
	eq(w.twister.mass, 0.0, "重さ 0 のまま弾かれ続けても 0")
	return true


func test_pulled_finishes_even_if_shrunk() -> bool:
	# §10: 吸われている途中で縮んで飲めなくなっても、最後まで巻き込む
	var w := World.new(stage([["b", 500.0]]), 1, CATALOG)
	give(w, 0.06)  # 大きさ 1.0236 → 0.51 を飲める
	ok(Gobble.can_absorb(0.51, w.twister.size), "始めは飲める")
	run(w, 2)
	eq(w.props.state[0], Props.PULLED, "吸われている")
	give(w, 0.0)
	ok(not Gobble.can_absorb(0.51, w.twister.size), "縮んだ")
	var e := run(w, 600)
	eq(types(e, "gobble").size(), 1, "最後まで巻き込む")
	eq(types(e, "bump").size(), 0, "途中で弾かない")
	return true


func test_stage_edges_stop() -> bool:
	var w := World.new(stage([], 2000.0, 300.0), 1, CATALOG)
	run(w, 600, {"move": -1, "suck": false})
	ok(absf(w.twister.x - w.twister.half_w()) < 1e-6, "左の端で止まる")
	eq(w.twister.vel, 0.0, "端で速さ 0")
	run(w, 1200, {"move": 1, "suck": false})
	ok(absf(w.twister.x - (2000.0 - w.twister.half_w())) < 1e-6, "右の端で止まる")
	return true


func test_milestone_once() -> bool:
	var w := World.new(stage([["a", 420.0], ["a", 3020.0]]), 1, CATALOG)
	give(w, pow(2.0, 1.0 / B.SIZE_EXP) - 1.0 - 0.1)  # 大きさ 2 の少し手前
	var e := run(w, 400)
	eq(types(e, "milestone").map(func(m: Dictionary) -> int: return m["size"]), [2], "2 m を越えた時に 1 回")
	give(w, 1.0)  # 縮める
	w.twister.x = 3000.0
	e = run(w, 400)
	eq(types(e, "gobble").size(), 1, "もう 1 つ巻き込む")
	eq(types(e, "milestone").size(), 0, "縮んでから越え直しても出さない")
	return true


func test_recent_capped_at_orbit_max() -> bool:
	var props: Array = []
	for i in B.ORBIT_MAX + 30:
		props.append(["tiny", 400.0 + (i % 3) * 10.0])
	var w := World.new(stage(props), 1, CATALOG)
	run(w, 600)
	eq(w.twister.serial, B.ORBIT_MAX + 30, "全部巻き込んだ")
	eq(w.twister.recent.size(), B.ORBIT_MAX, "最新は ORBIT_MAX 個まで(D-4)")
	eq(int(w.twister.recent[-1]["n"]), B.ORBIT_MAX + 30, "一番新しい物が最後")
	return true
