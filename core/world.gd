# 1 面の全状態と step()(§9.2): 竜巻・物・建物・邪魔物・ヒットストップ・残り時間と終わり(D-10、FR-12)。core は ui を知らない(RefCounted だけ)。
# 吸う・巻き込む・弾かれる・建物の割れ・吐くは gobble.gd、邪魔物は hazards.gd、物の置き場は props.gd、竜巻の動きは twister.gd、評価は grade.gd。
# 同じ面・同じ種・同じ入力の列なら snapshot は毎回同じ(INV-1)。入力は {move: -1|0|1, suck: bool, spit: bool}(spit は押した瞬間だけ真。無くてもよい)。
extends RefCounted

const B := preload("res://core/balance.gd")
const Rng := preload("res://core/rng.gd")
const Props := preload("res://core/props.gd")
const Twister := preload("res://core/twister.gd")
const Gobble := preload("res://core/gobble.gd")
const Hazards := preload("res://core/hazards.gd")
const Grade := preload("res://core/grade.gd")
const StageStore := preload("res://core/stage_store.gd")

var stage: Dictionary
var catalog: Dictionary
var rng: Rng
var tick := 0
var hitstop_left := 0
var time_left_ticks := 0
var twister: Twister
var props: Props
var buildings: Array = []  # {id, kind, x, size, half, state(standing・warn・broken), warn_left, last_bump}
var hazards: Array = []  # hazards.gd の形
var thrown := {}  # 吐いて飛んでいる物の id(当たりを見る)
var largest_size := 0.0  # 物の種類で一番大きい物(弾かれの当たりを探す幅)
var ended := false
var grade := ""
var _spit_queued := false  # ヒットストップの間に押した「吐く」を貯める(共通 §4)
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
		if catalog[k].get("type", "prop") != "building":
			largest_size = maxf(largest_size, float(catalog[k]["size"]))
	for e: Dictionary in stage.get("buildings", []):
		var s: float = catalog[e["kind"]]["size"]
		buildings.append({"id": buildings.size(), "kind": e["kind"], "x": float(e["x"]), "size": s, "half": Gobble.prop_half(s),
			"state": "standing", "warn_left": 0, "last_bump": -1000000})
	hazards = Hazards.make(stage.get("hazards", []))
	twister = Twister.new(float(stage["start_x"]))
	twister.size = Gobble.size_of(0.0)


func state() -> String:
	return "ended" if ended else "playing"


func emit(e: Dictionary) -> void:
	_events.append(e)


func events() -> Array:
	var out := _events
	_events = []
	return out


func step(input: Dictionary) -> void:
	if ended:  # 終わった後は何も進めない
		return
	tick += 1
	twister.suck = bool(input["suck"])  # 押している間だけの入力
	if input.get("spit", false):
		_spit_queued = true
	if hitstop_left > 0:  # 止めの間は進めない(共通 §4)。吐くの押し下げは貯める
		hitstop_left -= 1
		return
	time_left_ticks = maxi(time_left_ticks - 1, 0)
	if time_left_ticks == B.TIME_LOW_SECONDS * B.TICK_HZ:
		emit({"type": "time_low"})
	var prev_x := twister.x
	twister.step_move(int(input["move"]), props.width, Hazards.drift(self))
	Hazards.after_move(self, prev_x)
	twister.size = Gobble.size_of(twister.mass)  # 放水で減った重さを大きさに映す
	if _spit_queued:
		_spit_queued = false
		Gobble.spit(self)
	Gobble.step(self)
	if time_left_ticks == 0:
		ended = true
		grade = Grade.of(twister.size, float(stage["target_size"]))
		emit({"type": "stage_end", "size": twister.size, "grade": grade})


## 結果の画面(FR-13)の中身: 終わりの大きさ・目標・評価・持っている物の種類ごとの [種類, 数, 重さ](重い順)・巻き込んだ中で一番大きい物。
func result() -> Dictionary:
	var rows: Array = []
	for k: String in twister.by_kind:
		if int(twister.by_kind[k][0]) > 0:
			rows.append([k, int(twister.by_kind[k][0]), float(twister.by_kind[k][1])])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[2] > b[2] or (a[2] == b[2] and a[0] < b[0]))
	return {"size": twister.size, "mass": twister.mass, "target": float(stage["target_size"]), "grade": grade, "rows": rows,
		"biggest": twister.biggest}


## 描くための状態(§9.3)。props_near は竜巻から half_w(px)の中の物と、吸われている物の全部。buildings は §9.3 に足した物。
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
		"state": state(),
		"hitstop_left": hitstop_left,
		"twister": {"x": twister.x, "vel": twister.vel, "size": twister.size, "mass": twister.mass, "suck": twister.suck,
			"facing": twister.facing, "spit_ready": tick >= twister.spit_ready},
		"props_near": near,
		"recent_gobbled": twister.recent.duplicate(true),
		"buildings": buildings.duplicate(true),
		"hazards": hazards.duplicate(true),
		"time_left_ticks": time_left_ticks,
		"target_size": float(stage["target_size"]),
	}


func _prop(id: int) -> Dictionary:
	var a := props.ang[id] if props.state[id] == Props.PULLED else 0.0
	if props.state[id] == Props.SCATTERED:
		a = float(tick - props.fly_start[id]) * B.SCATTER_SPIN
	return {"id": id, "kind": props.kind[id], "pos": [props.x[id], props.y[id]], "angle": a, "state": Props.STATE_NAMES[props.state[id]]}
