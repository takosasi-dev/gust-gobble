# 邪魔する物 3 種(FR-9〜FR-11): 放水車(前の水に当たると重さを失う)・防風壁(大きさに関係なく通れない、向こうの物も吸えない)・
# 大型扇風機(前の風が竜巻を向いている方へ押す)。吐いた物が当たった時(放水車は止まる・防風壁は壊れる)もここ。
# 1 つは {id, kind, x, dir, state, hitting}。state は active・stopped(放水車)・broken(防風壁)。重さを減らした後の大きさは world が gobble.gd の式で直す。
extends RefCounted

const B := preload("res://core/balance.gd")

const KINDS := ["water_truck", "windbreak", "fan"]
const HAS_DIR := ["water_truck", "fan"]  # 向きを持つ物(面の json の dir: -1 か 1)


static func make(list: Array) -> Array:
	var out: Array = []
	for e: Dictionary in list:
		out.append({"id": out.size(), "kind": e["kind"], "x": float(e["x"]), "dir": int(e.get("dir", 1)), "state": "active", "hitting": false})
	return out


static func half_of(h: Dictionary) -> float:
	match h["kind"]:
		"water_truck":
			return B.TRUCK_HALF_PX
		"fan":
			return B.FAN_HALF_PX
	return B.WALL_HALF_PX


## 前の帯(水・風)に竜巻の足元が重なるか。帯は前の端から reach px。
static func _in_front(h: Dictionary, tx: float, half_w: float, reach: float) -> bool:
	var a: float = h["x"] + h["dir"] * half_of(h)
	var b: float = a + h["dir"] * reach
	return tx + half_w > minf(a, b) and tx - half_w < maxf(a, b)


## 扇風機の風が竜巻を押す速さ(px / 秒、符号つき)。twister.step_move に渡す。
static func drift(w: RefCounted) -> float:
	var v := 0.0
	for h: Dictionary in w.hazards:
		h["hitting"] = false
		if h["kind"] == "fan" and _in_front(h, w.twister.x, w.twister.half_w(), B.FAN_REACH_PX):
			h["hitting"] = true
			v += h["dir"] * B.FAN_SPEED
	return v


## 動いた後に呼ぶ。防風壁に重なったら、来た側の縁へ戻して止める(FR-10)。放水に当たっていたら重さを失う(FR-9、INV-3)。
static func after_move(w: RefCounted, prev_x: float) -> void:
	var t: RefCounted = w.twister
	for h: Dictionary in w.hazards:
		if h["state"] != "active":
			continue
		match h["kind"]:
			"windbreak":
				var gap: float = B.WALL_HALF_PX + t.half_w()
				if absf(t.x - h["x"]) < gap:
					t.x = h["x"] - gap if prev_x < h["x"] else h["x"] + gap
					t.vel = 0.0
			"water_truck":
				if _in_front(h, t.x, t.half_w(), B.WATER_REACH_PX):
					h["hitting"] = true
					t.mass = maxf(t.mass - B.WATER_DRAIN / B.TICK_HZ, 0.0)


## 吸える範囲の左右の端(px)。立っている防風壁の向こうは吸わない・割らない。
static func reach_limits(w: RefCounted) -> Vector2:
	var lo := -INF
	var hi := INF
	var tx: float = w.twister.x
	for h: Dictionary in w.hazards:
		if h["kind"] == "windbreak" and h["state"] == "active":
			if h["x"] < tx:
				lo = maxf(lo, h["x"])
			else:
				hi = minf(hi, h["x"])
	return Vector2(lo, hi)


## 吐いた物が lo〜hi(px)を通った時に当たる邪魔物(動いている放水車か、立っている防風壁)。無ければ空。
static func spit_target(w: RefCounted, lo: float, hi: float) -> Dictionary:
	for h: Dictionary in w.hazards:
		if h["state"] == "active" and h["kind"] != "fan" and hi > h["x"] - half_of(h) and lo < h["x"] + half_of(h):
			return h
	return {}


## 吐いた物が当たった(D-8): 放水車は止まり、防風壁は壊れる。
static func hit(h: Dictionary) -> void:
	h["state"] = "stopped" if h["kind"] == "water_truck" else "broken"
	h["hitting"] = false
