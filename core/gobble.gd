# 吸う・巻き込む・弾かれる・散らばる・大きさ(§9.5、D-1〜D-3)。この判定はここにだけ書く(§0、INV-2)。
# 1 tick の順: 吸う範囲の物を吸い始める → 飲めない物との重なりで弾かれる → 吸われている物を螺旋で寄せて巻き込む → 散らばった物を飛ばす。
# 吐く(D-8)と建物の割れ(D-7)は Phase 2。
extends RefCounted

const B := preload("res://core/balance.gd")
const Props := preload("res://core/props.gd")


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
	var reach := suck_radius(t.size, t.suck)
	var reach_bump: float = t.half_w() + prop_half(w.largest_size)
	var bump_id := -1
	var bump_d := INF
	for id: int in p.placed_between(t.x - maxf(reach, reach_bump), t.x + maxf(reach, reach_bump)):
		var dx: float = p.x[id] - t.x
		if can_absorb(p.size_m[id], t.size):
			if absf(dx) <= reach:
				var rel := maxf(absf(dx) / (t.size * B.SCREEN_PX_PER_M), B.CORE_RADIUS + 0.01)
				p.start_pull(id, rel, PI / 2.0 if dx >= 0.0 else -PI / 2.0)
				w.emit({"type": "pull", "id": id})
		elif absf(dx) < t.half_w() + prop_half(p.size_m[id]) and absf(dx) < bump_d:
			bump_id = id
			bump_d = absf(dx)
	if bump_id >= 0:
		_bump(w, bump_id)
	_step_pulled(w)
	p.step_flying(w.tick)


## 飲めない物と縁が重なった(D-3、FR-5)。押し戻しは毎 tick、重さを失うのは BUMP_COOLDOWN ごと。
static func _bump(w: RefCounted, id: int) -> void:
	var t: RefCounted = w.twister
	var p: Props = w.props
	var away := -1.0 if p.x[id] > t.x else 1.0
	if t.vel * away < B.BUMP_PUSH:
		t.vel = away * B.BUMP_PUSH
	if w.tick - p.last_bump[id] < B.BUMP_COOLDOWN:
		return
	p.last_bump[id] = w.tick
	var lost: float = t.mass * B.BUMP_LOSS
	t.mass = maxf(t.mass - lost, 0.0)
	t.size = size_of(t.mass)
	w.hitstop_left = maxi(w.hitstop_left, B.HITSTOP_BUMP)
	w.emit({"type": "bump", "id": id, "lost_mass": lost})
	var ids := _scatter(w, lost, away)
	if not ids.is_empty():
		w.emit({"type": "scatter", "ids": ids})


## 失った重さの中に収まる物を、最新の巻き込みから新しい順に選んで、押し戻される向きへ散らす(D-3)。
## 収まらない端の重さは消える(散らばる物にしない)。
static func _scatter(w: RefCounted, budget: float, away: float) -> Array:
	var t: RefCounted = w.twister
	var p: Props = w.props
	var ids: Array = []
	var i: int = t.recent.size() - 1
	while i >= 0 and ids.size() < B.SCATTER_MAX:
		var k: String = t.recent[i]["kind"]
		var info: Dictionary = w.catalog[k]
		var m: float = info["mass"]
		if m <= budget:
			budget -= m
			t.recent.remove_at(i)
			var row: Array = t.by_kind[k]
			row[0] = int(row[0]) - 1
			row[1] = maxf(float(row[1]) - m, 0.0)
			var span: Array = B.SCATTER_DIST
			var d := minf(lerpf(span[0], span[1], w.rng.unit()) * t.size * B.SCREEN_PX_PER_M, B.SCATTER_DIST_MAX_PX)
			var id := p.add(k, info["size"], m, t.x)
			p.start_fly(id, t.x, -B.SCATTER_FROM * t.size * B.SCREEN_PX_PER_M, t.x + away * d,
				B.SCATTER_ARC * t.size * B.SCREEN_PX_PER_M, w.tick)
			ids.append(id)
		i -= 1
	return ids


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
	t.serial += 1
	t.recent.append({"kind": k, "n": t.serial})
	if t.recent.size() > B.ORBIT_MAX:
		t.recent.pop_front()
	w.emit({"type": "gobble", "id": id, "kind": k, "mass": m, "new_size": t.size})
	var ms: Array = B.MILESTONES
	while t.best_milestone + 1 < ms.size() and t.size >= float(ms[t.best_milestone + 1]):
		t.best_milestone += 1
		w.emit({"type": "milestone", "size": ms[t.best_milestone]})
