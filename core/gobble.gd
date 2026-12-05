# 吸う・巻き込む・弾かれる・散らばる・大きさ・建物の割れ・吐く(§9.5、D-1〜D-3・D-7・D-8)。この判定はここにだけ書く(§0、INV-2)。
# 1 tick の順: 吸う範囲の物を吸い始める・建物を揺らす → 飲めない物・建物との重なりで弾かれる → 吸われている物を螺旋で寄せて巻き込む
# → 吐いた物の当たり → 飛んでいる物を進める。建物は大きさが D-1 を満たすと BREAK_WARN_TICKS 揺れてから部品に割れる。立っている防風壁の向こうは吸わない。
extends RefCounted

const B := preload("res://core/balance.gd")
const Props := preload("res://core/props.gd")
const Hazards := preload("res://core/hazards.gd")


## D-2: 大きさ = SIZE_BASE × (重さ + 1) ^ SIZE_EXP。
static func size_of(mass: float) -> float:
	return B.SIZE_BASE * pow(maxf(mass, 0.0) + 1.0, B.SIZE_EXP)


## D-1: 飲めるかの判定はこの式だけ(INV-2)。
static func can_absorb(prop_size: float, twister_size: float) -> bool:
	return prop_size <= twister_size * B.ABSORB_RATIO


## 吸う範囲の半径(px、FR-2・FR-3)。
static func suck_radius(size: float, strong: bool) -> float:
	return size * B.SUCK_RADIUS_MUL * B.SCREEN_PX_PER_M * (B.SUCK_STRONG_MUL if strong else 1.0)


## 飲めない物の当たりの半幅(px)。物の大きさの半分。
static func prop_half(prop_size: float) -> float:
	return prop_size * 0.5 * B.SCREEN_PX_PER_M


static func step(w: RefCounted) -> void:
	var t: RefCounted = w.twister
	var p: Props = w.props
	var lim := Hazards.reach_limits(w)
	var reach := suck_radius(t.size, t.suck)
	var reach_bump: float = t.half_w() + prop_half(w.largest_size)
	var bump_id := -1
	var bump_b := {}
	var bump_d := INF
	for id: int in p.placed_between(t.x - maxf(reach, reach_bump), t.x + maxf(reach, reach_bump)):
		var dx: float = p.x[id] - t.x
		if can_absorb(p.size_m[id], t.size):
			if absf(dx) <= reach and w.tick >= p.ignore_until[id] and p.x[id] > lim.x and p.x[id] < lim.y:
				var rel := maxf(absf(dx) / (t.size * B.SCREEN_PX_PER_M), B.CORE_RADIUS + 0.01)
				p.start_pull(id, rel, PI / 2.0 if dx >= 0.0 else -PI / 2.0)
				w.emit({"type": "pull", "id": id})
		elif absf(dx) < t.half_w() + prop_half(p.size_m[id]) and absf(dx) < bump_d:
			bump_id = id
			bump_d = absf(dx)
	for b: Dictionary in w.buildings:
		if b["state"] == "broken":
			continue
		var dx: float = b["x"] - t.x
		if can_absorb(b["size"], t.size):  # 建物も D-1 の式だけで決める(INV-2)
			_shake_building(w, b, absf(dx) - b["half"] <= reach and b["x"] > lim.x and b["x"] < lim.y)
		elif absf(dx) < t.half_w() + b["half"] and absf(dx) < bump_d:
			bump_b = b
			bump_d = absf(dx)
	if not bump_b.is_empty():
		_bump(w, bump_b["id"], bump_b["x"], bump_b)
	elif bump_id >= 0:
		_bump(w, bump_id, p.x[bump_id], {})
	_step_pulled(w)
	_step_thrown(w)
	p.step_flying(w.tick)


## 飲めない物・建物と縁が重なった(D-3、FR-5)。押し戻しは毎 tick、重さを失うのは BUMP_COOLDOWN ごと。b は建物の時だけ渡す。
static func _bump(w: RefCounted, id: int, bx: float, b: Dictionary) -> void:
	var t: RefCounted = w.twister
	var p: Props = w.props
	var away := -1.0 if bx > t.x else 1.0
	if t.vel * away < B.BUMP_PUSH:
		t.vel = away * B.BUMP_PUSH
	var last: int = b["last_bump"] if not b.is_empty() else p.last_bump[id]
	if w.tick - last < B.BUMP_COOLDOWN:
		return
	if b.is_empty():
		p.last_bump[id] = w.tick
	else:
		b["last_bump"] = w.tick
	var lost: float = t.mass * B.BUMP_LOSS
	var out := _scatter(w, lost, away)
	lost = minf(maxf(lost, out[1]), t.mass)  # 最低 1 個を散らした時は、その重さを失う(拾い直して増えないように)
	t.mass = maxf(t.mass - lost, 0.0)
	t.size = size_of(t.mass)
	w.hitstop_left = maxi(w.hitstop_left, B.HITSTOP_BUMP)
	var e := {"type": "bump", "id": id, "lost_mass": lost}
	if not b.is_empty():
		e["building"] = true  # id は建物の番号(物の id とは別)
	w.emit(e)
	if not out[0].is_empty():
		w.emit({"type": "scatter", "ids": out[0]})


## 失った重さの中に収まる物を、最新の巻き込みから新しい順に選んで、押し戻される向きへ散らす(D-3)。
## 収まらない端の重さは消える。1 個も収まらなくても、巻き込んだ物があれば最新の 1 個は散らす(序盤でも拾い直せる)。
## [散らした id の配列, 散らした重さの合計] を返す。
static func _scatter(w: RefCounted, budget: float, away: float) -> Array:
	var t: RefCounted = w.twister
	var ids: Array = []
	var total := 0.0
	var i: int = t.recent.size() - 1
	while i >= 0 and ids.size() < B.SCATTER_MAX:
		var m: float = w.catalog[t.recent[i]["kind"]]["mass"]
		if m <= budget:
			budget -= m
			total += m
			ids.append(_throw_out(w, i, away))
		i -= 1
	if ids.is_empty() and not t.recent.is_empty():
		total = w.catalog[t.recent[-1]["kind"]]["mass"]
		ids.append(_throw_out(w, t.recent.size() - 1, away))
	return [ids, total]


## 最新の巻き込みの i 番目を抜いて、away の向きへ散らす。新しい物の id を返す。
static func _throw_out(w: RefCounted, i: int, away: float) -> int:
	var t: RefCounted = w.twister
	var p: Props = w.props
	var k: String = t.recent[i]["kind"]
	var info: Dictionary = w.catalog[k]
	var m: float = info["mass"]
	t.recent.remove_at(i)
	var row: Array = t.by_kind[k]
	row[0] = int(row[0]) - 1
	row[1] = maxf(float(row[1]) - m, 0.0)
	var span: Array = B.SCATTER_DIST
	var d := minf(lerpf(span[0], span[1], w.rng.unit()) * t.size * B.SCREEN_PX_PER_M, B.SCATTER_DIST_MAX_PX)
	var id := p.add(k, info["size"], m, t.x)
	p.start_fly(id, t.x, -B.SCATTER_FROM * t.size * B.SCREEN_PX_PER_M, t.x + away * d,
		B.SCATTER_ARC * t.size * B.SCREEN_PX_PER_M, w.tick)
	return id


## 吸われている物を中心へ螺旋で寄せ、CORE_RADIUS 未満で巻き込む(§9.5 の 2)。途中で竜巻が縮んでも最後まで巻き込む(§10)。
static func _step_pulled(w: RefCounted) -> void:
	var t: RefCounted = w.twister
	var p: Props = w.props
	var shrink: float = B.PULL_RATE * (B.SUCK_STRONG_MUL if t.suck else 1.0) / B.TICK_HZ
	var spin := B.PULL_SPIN / B.TICK_HZ
	var done: Array[int] = []
	var ppm: float = t.size * B.SCREEN_PX_PER_M
	for id: int in p.pulled:
		p.r_rel[id] -= shrink
		p.ang[id] += spin
		p.x[id] = t.x + p.r_rel[id] * ppm * sin(p.ang[id])
		p.y[id] = -B.PULL_RISE * ppm * (1.0 - p.r_rel[id] / p.r0[id])
		if p.r_rel[id] < B.CORE_RADIUS:
			done.append(id)
	for id: int in done:
		_gobble(w, id)


static func _gobble(w: RefCounted, id: int) -> void:
	var t: RefCounted = w.twister
	var p: Props = w.props
	p.gobbled(id)
	var k: String = p.kind[id]
	var m: float = p.mass[id]
	t.mass += m
	t.size = size_of(t.mass)
	var row: Array = t.by_kind.get(k, [0, 0.0])
	t.by_kind[k] = [int(row[0]) + 1, float(row[1]) + m]
	if t.biggest == "" or float(w.catalog[k]["size"]) > float(w.catalog[t.biggest]["size"]):
		t.biggest = k
	t.serial += 1
	t.recent.append({"kind": k, "n": t.serial})
	if t.recent.size() > B.ORBIT_MAX:
		t.recent.pop_front()
	w.emit({"type": "gobble", "id": id, "kind": k, "mass": m, "new_size": t.size})
	var ms: Array = B.MILESTONES
	while t.best_milestone + 1 < ms.size() and t.size >= float(ms[t.best_milestone + 1]):
		t.best_milestone += 1
		w.emit({"type": "milestone", "size": ms[t.best_milestone]})


## 建物を揺らす(FR-7)。吸う範囲に入っている間 BREAK_WARN_TICKS 数えて割る。離れたら揺れを止めて元に戻す(§10)。
static func _shake_building(w: RefCounted, b: Dictionary, near: bool) -> void:
	if not near:
		b["state"] = "standing"
		return
	if b["state"] == "standing":
		b["state"] = "warn"
		b["warn_left"] = B.BREAK_WARN_TICKS
		w.emit({"type": "building_warn", "id": b["id"]})
		return
	b["warn_left"] -= 1
	if b["warn_left"] <= 0:
		_break(w, b)


## 建物を部品に割る(D-7)。部品(data/props.json の parts)は建物の高さから、建物の幅の BREAK_SPREAD 倍に散って地面に着く。
static func _break(w: RefCounted, b: Dictionary) -> void:
	var p: Props = w.props
	b["state"] = "broken"
	var list: Array = []
	for row: Array in w.catalog[b["kind"]]["parts"]:
		for i in int(row[1]):
			list.append(row[0])
	var ids: Array = []
	var h: float = B.BUILDING_H * b["size"] * B.SCREEN_PX_PER_M
	var spread: float = b["half"] * B.BREAK_SPREAD
	for j in list.size():
		var info: Dictionary = w.catalog[list[j]]
		var u := (j + 0.5) / list.size()
		var id := p.add(list[j], info["size"], info["mass"], b["x"])
		p.start_fly(id, b["x"] + (u - 0.5) * b["half"], -h * (1.0 - B.BREAK_FROM_DROP * u), b["x"] + (u * 2.0 - 1.0) * spread,
			h * B.BREAK_ARC, w.tick, B.BREAK_FLY_TICKS)
		ids.append(id)
	w.hitstop_left = maxi(w.hitstop_left, B.HITSTOP_BREAK)
	w.emit({"type": "building_break", "id": b["id"], "parts": ids})


## 吐く(D-8、FR-8)。持っている物のうち一番大きい 1 つを、最後に動いた向きへ投げる。待ち SPIT_COOLDOWN。何も無ければ空振り(§10)。
static func spit(w: RefCounted) -> void:
	var t: RefCounted = w.twister
	var p: Props = w.props
	if w.tick < t.spit_ready:
		return
	t.spit_ready = w.tick + B.SPIT_COOLDOWN
	var k := ""
	for kind: String in t.by_kind:
		if int(t.by_kind[kind][0]) > 0 and (k == "" or float(w.catalog[kind]["size"]) > float(w.catalog[k]["size"])):
			k = kind
	if k == "":
		w.emit({"type": "spit", "kind": "", "id": -1})
		return
	var info: Dictionary = w.catalog[k]
	var m: float = info["mass"]
	var row: Array = t.by_kind[k]
	row[0] = int(row[0]) - 1
	row[1] = maxf(float(row[1]) - m, 0.0)
	for i in range(t.recent.size() - 1, -1, -1):
		if t.recent[i]["kind"] == k:
			t.recent.remove_at(i)
			break
	t.mass = maxf(t.mass - m, 0.0)
	t.size = size_of(t.mass)
	var ppm: float = t.size * B.SCREEN_PX_PER_M
	var id := p.add(k, info["size"], m, t.x)
	p.ignore_until[id] = w.tick + B.SPIT_IGNORE_TICKS
	p.start_fly(id, t.x, -B.SCATTER_FROM * ppm, t.x + t.facing * minf(B.SPIT_DIST * ppm, B.SCATTER_DIST_MAX_PX), B.SPIT_ARC * ppm,
		w.tick, B.SPIT_TICKS)
	w.thrown[id] = t.x  # 前の tick にいた x(当たりは前の x から今の x までの区間で見る)
	w.emit({"type": "spit", "kind": k, "id": id})


## 吐いた物が、前の tick の x から今の x までの間に、建物(割る)・動いている放水車(止める)・立っている防風壁(壊す)を通ったら当てて、
## その場に落とす。速い物が薄い防風壁をすり抜けないように、点でなく区間で見る。着いた tick の最後の区間も見てから外す。
static func _step_thrown(w: RefCounted) -> void:
	var p: Props = w.props
	for id: int in w.thrown.keys():
		var flying: bool = p.state[id] == Props.SCATTERED
		var x: float = p.x[id]
		var lo := minf(float(w.thrown[id]), x)
		var hi := maxf(float(w.thrown[id]), x)
		w.thrown[id] = x
		var hit := {}
		for b: Dictionary in w.buildings:
			if b["state"] != "broken" and hi > b["x"] - b["half"] and lo < b["x"] + b["half"]:
				hit = {"type": "spit_hit", "target": "building", "id": b["id"]}
				_break(w, b)
				break
		if hit.is_empty():
			var h := Hazards.spit_target(w, lo, hi)
			if not h.is_empty():
				hit = {"type": "spit_hit", "target": h["kind"], "id": h["id"]}
				Hazards.hit(h)
		if not hit.is_empty():
			w.emit(hit)
			if flying:
				p.land_now(id, x)
		if not hit.is_empty() or not flying:
			w.thrown.erase(id)
