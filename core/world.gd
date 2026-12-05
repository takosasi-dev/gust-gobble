# 1 面の全状態と step()(§9.2): 竜巻・物・ヒットストップ・残り時間。core は ui を知らない(RefCounted だけ)。
# 吸う・巻き込む・弾かれるは gobble.gd、物の置き場は props.gd、竜巻の動きは twister.gd。
# 同じ面・同じ種・同じ入力の列なら snapshot は毎回同じ(INV-1)。入力は {move: -1|0|1, suck: bool}(どちらも押している間の物)。
extends RefCounted

const B := preload("res://core/balance.gd")
const Rng := preload("res://core/rng.gd")
const Props := preload("res://core/props.gd")
const Twister := preload("res://core/twister.gd")
const Gobble := preload("res://core/gobble.gd")
const StageStore := preload("res://core/stage_store.gd")

var stage: Dictionary
var catalog: Dictionary
var rng: Rng
var tick := 0
var hitstop_left := 0
var time_left_ticks := 0  # Phase 1 は数えるだけ(時間切れと評価は Phase 2)
var twister: Twister
var props: Props
var largest_size := 0.0  # 物の種類で一番大きい物(弾かれの当たりを探す幅)
var _events: Array = []


## catalog を省くと data/props.json を読む。
func _init(stage_doc: Dictionary, seed_value: int, catalog_doc: Dictionary = {}) -> void:
	stage = stage_doc
	catalog = catalog_doc if not catalog_doc.is_empty() else StageStore.load_catalog()["catalog"]
	rng = Rng.new(seed_value)
	time_left_ticks = int(stage["time_seconds"]) * B.TICK_HZ
	props = Props.new(float(stage["width"]))
	for e: Dictionary in stage["props"]:
		var info: Dictionary = catalog[e["kind"]]
		props.add(e["kind"], info["size"], info["mass"], float(e["x"]))
	for k: String in catalog:
		largest_size = maxf(largest_size, float(catalog[k]["size"]))
	twister = Twister.new(float(stage["start_x"]))
	twister.size = Gobble.size_of(0.0)


func state() -> String:
	return "playing"


func emit(e: Dictionary) -> void:
	_events.append(e)


func events() -> Array:
	var out := _events
	_events = []
	return out


func step(input: Dictionary) -> void:
	tick += 1
	twister.suck = bool(input["suck"])  # 押している間だけの入力なので、止めの間に貯める押し下げは無い
	if hitstop_left > 0:  # 止めの間は進めない(共通 §4)
		hitstop_left -= 1
		return
	time_left_ticks = maxi(time_left_ticks - 1, 0)
	twister.step_move(int(input["move"]), props.width)
	Gobble.step(self)


## 描くための状態(§9.3)。props_near は竜巻から half_w(px)の中の物と、吸われている物の全部。
func snapshot(half_w: float = B.NEAR_HALF_W_PX) -> Dictionary:
	var near: Array = []
	var lo := twister.x - half_w
	var hi := twister.x + half_w
	for id: int in props.placed_between(lo, hi):
		if props.x[id] >= lo and props.x[id] <= hi:
			near.append(_prop(id))
	for id: int in props.flying:
		if props.x[id] >= lo and props.x[id] <= hi:
			near.append(_prop(id))
	for id: int in props.pulled:
		near.append(_prop(id))
	return {
		"tick": tick,
		"hitstop_left": hitstop_left,
		"twister": {"x": twister.x, "vel": twister.vel, "size": twister.size, "mass": twister.mass, "suck": twister.suck},
		"props_near": near,
		"recent_gobbled": twister.recent.duplicate(true),
		"hazards": [],  # Phase 2
		"time_left_ticks": time_left_ticks,
	}


func _prop(id: int) -> Dictionary:
	var a := props.ang[id] if props.state[id] == Props.PULLED else 0.0
	if props.state[id] == Props.SCATTERED:
		a = float(tick - props.fly_start[id]) * B.SCATTER_SPIN
	return {"id": id, "kind": props.kind[id], "pos": [props.x[id], props.y[id]], "angle": a, "state": Props.STATE_NAMES[props.state[id]]}
