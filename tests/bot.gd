# 自動で遊ぶ bot: snapshot だけを見て、進む向きの先の飲める物へ動く。一度弾かれた物(壁)の向こうの物は狙わない。
# 先に無ければ後ろへ戻り、何も無ければ探す向きへ進んで、飲めない物に突き当たったら返す。狙いが吸う範囲の外なら強く吸う。
# 吐く: 進む向きの先の吐ける距離に、立っている防風壁・飲めない建物があるか、放水を浴びている時は、そちらを向いて吐く。
# tools/record_replay.gd(1-1 の記録を作る)・tests/stress.gd・テストが使う。飲めるかは core の Gobble.can_absorb(INV-2)で見る。
extends RefCounted

const B := preload("res://core/balance.gd")
const Gobble := preload("res://core/gobble.gd")

var catalog: Dictionary
var width := 0.0
var explore := 1
var known := {}  # 弾かれた物の id(人と同じく、一度ぶつかった物だけを壁として避ける)


func _init(catalog_doc: Dictionary, stage_width: float) -> void:
	catalog = catalog_doc
	width = stage_width


## 前の step で出た events を渡す(bump を覚える)。
func decide(snap: Dictionary, events: Array = []) -> Dictionary:
	for e: Dictionary in events:
		if e["type"] == "bump":
			known[int(e["id"])] = true
	var t: Dictionary = snap["twister"]
	var tx: float = t["x"]
	var size: float = t["size"]
	var half := B.TWISTER_HALF_W * size * B.SCREEN_PX_PER_M
	var aim := _spit_aim(snap, tx, size)
	if aim != 0:
		return {"move": aim, "suck": false, "spit": true}
	var walls: Array = []
	var known_walls: Array = []
	var foods: Array = []
	for p: Dictionary in snap["props_near"]:
		if p["state"] != "placed":
			continue
		var s: float = catalog[p["kind"]]["size"]
		var px: float = p["pos"][0]
		if Gobble.can_absorb(s, size):
			foods.append(px)
		else:
			walls.append([px, half + Gobble.prop_half(s)])
			if known.has(int(p["id"])):
				known_walls.append(walls[-1])
	# 進む向き(explore)の先を優先する。先に無ければ後ろも見て、向きを返す(人が右へ進み、詰まったら戻るのに似せる)
	var best := INF
	var target := NAN
	for ahead: bool in [true, false]:
		for fx: float in foods:
			var d := absf(fx - tx)
			if ahead and (fx - tx) * explore < -8.0:
				continue
			if d < best and not _blocked(tx, fx, known_walls):
				best = d
				target = fx
		if not is_nan(target):
			break
	if not is_nan(target) and absf(target - tx) > 8.0:
		explore = 1 if target > tx else -1
	var reach := Gobble.suck_radius(size, false)
	if not is_nan(target):
		return {"move": signi(int(signf(target - tx))), "suck": best > reach * 0.9}
	if (explore > 0 and tx > width - half - 8.0) or (explore < 0 and tx < half + 8.0):
		explore = -explore  # 面の端
	else:
		for w: Array in walls:  # 探す向きのすぐ先が壁なら返す
			var dx: float = (float(w[0]) - tx) * explore
			if dx > 0.0 and dx < float(w[1]) + 24.0:
				explore = -explore
				break
	return {"move": explore, "suck": false}


## 吐く相手の向き(-1・1)。いなければ 0。
func _spit_aim(snap: Dictionary, tx: float, size: float) -> int:
	var reach := minf(B.SPIT_DIST * size * B.SCREEN_PX_PER_M, B.SCATTER_DIST_MAX_PX) * 0.9
	for h: Dictionary in snap.get("hazards", []):
		var dx: float = float(h["x"]) - tx
		if h["state"] != "active" or absf(dx) > reach:
			continue
		if (h["kind"] == "windbreak" and dx * explore > 0.0) or (h["kind"] == "water_truck" and h["hitting"]):
			return 1 if dx > 0.0 else -1
	for b: Dictionary in snap.get("buildings", []):
		var dx: float = float(b["x"]) - tx
		if b["state"] != "broken" and not Gobble.can_absorb(float(b["size"]), size) and dx * explore > 0.0 and absf(dx) <= reach:
			return explore
	return 0


static func _blocked(tx: float, fx: float, walls: Array) -> bool:
	var lo := minf(tx, fx)
	var hi := maxf(tx, fx)
	for w: Array in walls:
		if float(w[0]) + float(w[1]) > lo and float(w[0]) - float(w[1]) < hi:
			return true
	return false
