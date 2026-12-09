# 建物の割れ(D-7・FR-7)と吐く(D-8・FR-8)の決まりを tick の単位で確かめる。物の表はテスト用の小さな物を渡す。
# 予兆: 大きさで割れる時は必ず BREAK_WARN_TICKS 揺れてから割れる・離れたら戻る(§10)。吐く: 一番大きい物・向き・待ち・空振り・吸わない間。
extends "res://tests/suite.gd"

const B := preload("res://core/balance.gd")
const World := preload("res://core/world.gd")
const Gobble := preload("res://core/gobble.gd")
const Props := preload("res://core/props.gd")
const T := preload("res://tests/test_gobble.gd")

const CATALOG := {
	"tiny": {"type": "prop", "size": 0.1, "mass": 0.05, "area": 1, "sprite": "tiny"},
	"mid": {"type": "prop", "size": 0.4, "mass": 0.3, "area": 1, "sprite": "mid"},
	"roof": {"type": "part", "size": 1.0, "mass": 1.4, "area": 1, "sprite": "", "color": "roof"},
	"wall": {"type": "part", "size": 0.9, "mass": 1.0, "area": 1, "sprite": "", "color": "plank"},
	"shed": {"type": "building", "size": 1.8, "mass": 0.0, "area": 1, "sprite": "", "color": "plank", "parts": [["roof", 1], ["wall", 2]]},
}
const IDLE := {"move": 0, "suck": false}
const SPIT := {"move": 0, "suck": false, "spit": true}


static func stage(props: Array, buildings: Array, hazards: Array = [], width: float = 8000.0, start_x: float = 1000.0) -> Dictionary:
	var s := T.stage(props, width, start_x)
	s["buildings"] = buildings.map(func(b: Array) -> Dictionary: return {"kind": b[0], "x": b[1]})
	s["hazards"] = hazards
	return s


static func world(props: Array, buildings: Array, hazards: Array = [], start_x: float = 1000.0) -> World:
	return World.new(stage(props, buildings, hazards, 8000.0, start_x), 1, CATALOG)


func test_small_twister_bumps_off_building() -> bool:
	var w := world([], [["shed", 1100.0]])
	T.give(w, 2.0)  # 大きさ 1.55 < 3.6
	var e := T.run(w, 1)
	var bumps := T.types(e, "bump")
	eq(bumps.size(), 1, "飲めない建物に弾かれる(D-3)")
	ok(bumps.size() == 1 and bumps[0].get("building", false), "建物の印")
	ok(w.twister.vel < 0.0, "押し戻す")
	eq(w.buildings[0]["state"], "standing", "割れない")
	return true


func test_telegraph_warn_then_break_after_exact_ticks() -> bool:
	# 大きさ 3.6 以上(1.8 ≤ 大きさ × 0.5)になれば、吸う範囲にいる間 BREAK_WARN_TICKS 揺れてから割れる
	var w := world([], [["shed", 1300.0]])
	T.give(w, pow(3.6, 1.0 / B.SIZE_EXP) - 1.0 + 0.01)
	ok(Gobble.can_absorb(1.8, w.twister.size), "飲める大きさ")
	var warn_at := -1
	var break_at := -1
	var parts: Array = []
	for i in 200:
		w.step(IDLE)
		for ev: Dictionary in w.events():
			if ev["type"] == "building_warn":
				warn_at = w.tick
			elif ev["type"] == "building_break":
				break_at = w.tick
				parts = ev["parts"]
		if break_at > 0:
			break
	eq(warn_at, 1, "吸う範囲に入った tick に揺れ始める")
	eq(break_at - warn_at, B.BREAK_WARN_TICKS, "予兆の長さちょうどで割れる(より早く割れない)")
	eq(parts.size(), 3, "部品の数(屋根 1・壁 2)")
	eq(w.buildings[0]["state"], "broken", "割れた")
	eq(w.hitstop_left, B.HITSTOP_BREAK, "割れたらヒットストップ")
	# 部品は飛んで地面に着き、吸われて巻き込まれる
	var e := T.run(w, 600)
	var got := T.types(e, "gobble").map(func(g: Dictionary) -> int: return g["id"])
	for id: int in parts:
		ok(id in got, "部品 %d を巻き込む" % id)
	ok(w.twister.by_kind.has("roof") and w.twister.by_kind.has("wall"), "部品の種類で数える")
	return true


func test_leaving_during_warn_resets() -> bool:
	# §10: 揺れの間に竜巻が離れたら揺れは止まり、建物は元に戻る。戻ってくると数え直す
	var w := world([], [["shed", 1300.0]])
	T.give(w, pow(3.6, 1.0 / B.SIZE_EXP) - 1.0 + 0.01)
	T.run(w, B.BREAK_WARN_TICKS - 5)
	eq(w.buildings[0]["state"], "warn", "揺れている")
	w.twister.x = 4000.0
	T.run(w, 1)
	eq(w.buildings[0]["state"], "standing", "離れたら戻る")
	w.twister.x = 1000.0
	var e := T.run(w, B.BREAK_WARN_TICKS)
	eq(T.types(e, "building_warn").size(), 1, "戻ると揺れ直す")
	eq(T.types(e, "building_break").size(), 0, "数え直すので、まだ割れない")
	eq(T.types(T.run(w, 1), "building_break").size(), 1, "揺れ直してから BREAK_WARN_TICKS で割れる")
	return true


func test_hitstop_does_not_shorten_warn() -> bool:
	# 揺れの間にヒットストップが入っても、割れるまでの core の tick は BREAK_WARN_TICKS より短くならない
	var w := world([], [["shed", 1300.0]])
	T.give(w, pow(3.6, 1.0 / B.SIZE_EXP) - 1.0 + 0.01)
	T.run(w, 10)
	w.hitstop_left = 20
	var e := T.run(w, 20 + B.BREAK_WARN_TICKS - 10)
	eq(T.types(e, "building_break").size(), 0, "止めの間は数えない")
	eq(T.types(T.run(w, 1), "building_break").size(), 1, "止めが明けてから残りを数えて割れる")
	return true


func test_spit_throws_biggest_forward() -> bool:
	var w := world([], [])
	T.run(w, 30, {"move": -1, "suck": false})  # 左を向く
	T.give(w, 1.0)
	w.twister.by_kind = {"tiny": [2, 0.1], "mid": [1, 0.3]}
	w.twister.recent = [{"kind": "mid", "n": 1}, {"kind": "tiny", "n": 2}, {"kind": "tiny", "n": 3}]
	var x0 := w.twister.x
	var e := T.run(w, 1, SPIT)
	var sp := T.types(e, "spit")
	eq(sp.size(), 1, "吐く")
	eq(sp[0]["kind"] if not sp.is_empty() else "", "mid", "一番大きい物を吐く(D-8)")
	ok(absf(w.twister.mass - 0.7) < 1e-9, "その重さを失う")
	eq(w.twister.by_kind["mid"][0], 0, "持っている数が減る")
	eq(w.twister.recent.size(), 2, "回る物からも抜ける")
	var id: int = sp[0]["id"]
	T.run(w, B.SPIT_TICKS + 2)
	eq(w.props.state[id], Props.PLACED, "地面に着く")
	ok(w.props.x[id] < x0 - 100.0, "向いている方(左)へ飛ぶ")
	return true


func test_spit_cooldown_and_whiff() -> bool:
	var w := world([], [])
	var e := T.run(w, 1, SPIT)
	eq(T.types(e, "spit").map(func(s: Dictionary) -> String: return s["kind"]), [""], "何も無ければ空振り(§10)")
	eq(w.props.count(), 0, "物は出ない")
	T.give(w, 1.0)
	w.twister.by_kind = {"tiny": [5, 0.25]}
	eq(T.types(T.run(w, B.SPIT_COOLDOWN - 1, SPIT), "spit").size(), 0, "待ちの間は吐けない")
	eq(T.types(T.run(w, 1, SPIT), "spit").size(), 1, "待ちが明けたら吐ける")
	return true


func test_spit_during_hitstop_is_kept() -> bool:
	var w := world([], [])
	T.give(w, 1.0)
	w.twister.by_kind = {"tiny": [5, 0.25]}
	w.hitstop_left = 5
	T.run(w, 1, SPIT)
	eq(T.types(T.run(w, 3), "spit").size(), 0, "止めの間は吐かない")
	eq(T.types(T.run(w, 2), "spit").size(), 1, "止めの間に押した分を、明けた tick に吐く")
	return true


func test_spit_ignore_ticks() -> bool:
	# §10: 吐いた物は SPIT_IGNORE_TICKS の間は吸わない(竜巻のすぐ前に落ちても)
	var w := world([], [])
	T.give(w, 4.0)
	w.twister.by_kind = {"mid": [1, 0.3]}
	w.twister.facing = 1
	var e := T.run(w, 1, SPIT)
	var id: int = T.types(e, "spit")[0]["id"]
	var spat_at := w.tick
	T.run(w, B.SPIT_TICKS + 1)
	eq(w.props.state[id], Props.PLACED, "着いた")
	w.twister.x = w.props.x[id] - 50.0  # 落ちた物のすぐ横へ寄せる
	var pulled_at := -1
	for i in 300:
		w.step(IDLE)
		for ev: Dictionary in w.events():
			if ev["type"] == "pull" and int(ev["id"]) == id and pulled_at < 0:
				pulled_at = w.tick
	ok(absf(w.props.x[id] - w.twister.x) < Gobble.suck_radius(w.twister.size, false), "吸う範囲に落ちた(試験が空振りしていない)")
	eq(pulled_at - spat_at, B.SPIT_IGNORE_TICKS, "吸わない間が明けた tick に吸い始める")
	return true


func test_spit_breaks_building_regardless_of_size() -> bool:
	# D-8: 吐いた物が当たった建物は、大きさが届かなくても割れる
	var w := world([], [["shed", 1250.0]])
	T.give(w, 2.0)
	w.twister.by_kind = {"mid": [1, 0.3]}
	ok(not Gobble.can_absorb(1.8, w.twister.size), "大きさは届かない")
	var e := T.run(w, 1, SPIT)
	e.append_array(T.run(w, B.SPIT_TICKS))
	var hits := T.types(e, "spit_hit")
	eq(hits.size(), 1, "当たる")
	eq(hits[0]["target"] if not hits.is_empty() else "", "building", "建物に")
	eq(T.types(e, "building_warn").size(), 0, "吐いて割る時は揺れを待たない")
	eq(T.types(e, "building_break").size(), 1, "割れる")
	return true


func test_every_bundled_building_warns_before_break() -> bool:
	# 同梱の全部の建物(区域 1〜4)で、飲める大きさになって吸う範囲に入ると BREAK_WARN_TICKS ちょうど揺れてから割れ、部品が表のとおり出る
	var StageStore := preload("res://core/stage_store.gd")
	var cat: Dictionary = StageStore.load_catalog()["catalog"]
	var n := 0
	for k: String in cat:
		if cat[k]["type"] != "building":
			continue
		n += 1
		var size: float = cat[k]["size"]
		var s := stage([], [[k, 1000.0 + size * B.SCREEN_PX_PER_M]], [], 8000.0 + size * 400.0)
		var w := World.new(s, 1, cat)
		T.give(w, pow(size / B.ABSORB_RATIO, 1.0 / B.SIZE_EXP) - 1.0 + 0.01)
		var warn_at := -1
		var break_at := -1
		var parts: Array = []
		for i in 200:
			w.step(IDLE)
			for ev: Dictionary in w.events():
				if ev["type"] == "building_warn" and warn_at < 0:
					warn_at = w.tick
				elif ev["type"] == "building_break":
					break_at = w.tick
					parts = ev["parts"]
			if break_at > 0:
				break
		ok(warn_at > 0, "%s が揺れる" % k)
		eq(break_at - warn_at, B.BREAK_WARN_TICKS, "%s は予兆の長さちょうどで割れる" % k)
		var want := 0
		for row: Array in cat[k]["parts"]:
			want += int(row[1])
		eq(parts.size(), want, "%s の部品の数" % k)
	ok(n >= 2, "建物がある")
	return true
