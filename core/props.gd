# 物の状態(置いてある・吸われている・巻き込まれた・散らばって飛んでいる)と空間の格子(§9.6)。判定はしない(gobble.gd)。
# 物は id(配列の添字)で持つ。置いてある物だけ幅 CELL_PX の縦の帯に入れ、吸われている物と飛んでいる物は別の配列で毎 tick 動かす。
# 位置は px。x は面の左端から、y は地面からの高さ(上が負。置いてある物は 0)。散らばった物・吐いた物・割れた部品は「飛んでいる」。
extends RefCounted

const B := preload("res://core/balance.gd")

enum { PLACED, PULLED, GOBBLED, SCATTERED }
const STATE_NAMES := ["placed", "pulled", "gobbled", "scattered"]

var width := 0.0
var kind: Array[String] = []
var size_m := PackedFloat64Array()
var mass := PackedFloat64Array()
var x := PackedFloat64Array()
var y := PackedFloat64Array()
var state := PackedInt32Array()
var last_bump := PackedInt32Array()  # 最後に弾いた tick(BUMP_COOLDOWN)
var ignore_until := PackedInt32Array()  # この tick までは吸わない(吐いた物、§10)
# 吸われている間: 竜巻の中心からの半径(大きさを 1 とした割合)・角度・吸われ始めの半径
var r_rel := PackedFloat64Array()
var ang := PackedFloat64Array()
var r0 := PackedFloat64Array()
# 飛んでいる間: 出た点・着く x・出た tick
var fly_x0 := PackedFloat64Array()
var fly_y0 := PackedFloat64Array()
var fly_land := PackedFloat64Array()
var fly_start := PackedInt32Array()
var fly_ticks := PackedInt32Array()  # 着くまでの tick
var arc := PackedFloat64Array()

var cells: Array = []  # 帯ごとの、置いてある物の id(入れた順)
var pulled: Array[int] = []
var flying: Array[int] = []


func _init(stage_width: float) -> void:
	width = stage_width
	for i in int(ceil(width / B.CELL_PX)) + 1:
		cells.append([])


func count() -> int:
	return kind.size()


func cell_of(px: float) -> int:
	return clampi(int(floor(px / B.CELL_PX)), 0, cells.size() - 1)


## 置いてある物を 1 つ足して id を返す。
func add(k: String, s: float, m: float, px: float) -> int:
	var id := kind.size()
	kind.append(k)
	size_m.append(s)
	mass.append(m)
	x.append(px)
	y.append(0.0)
	state.append(PLACED)
	last_bump.append(-1000000)
	ignore_until.append(0)
	r_rel.append(0.0)  # Packed 配列は値で渡るので、配列に入れて回すと元に足されない。1 つずつ足す
	ang.append(0.0)
	r0.append(0.0)
	fly_x0.append(0.0)
	fly_y0.append(0.0)
	fly_land.append(0.0)
	arc.append(0.0)
	fly_start.append(0)
	fly_ticks.append(B.SCATTER_TICKS)
	cells[cell_of(px)].append(id)
	return id


## 置いてある物を格子から外して、吸われている状態にする。
func start_pull(id: int, rel: float, a: float) -> void:
	cells[cell_of(x[id])].erase(id)
	state[id] = PULLED
	r_rel[id] = rel
	r0[id] = rel
	ang[id] = a
	pulled.append(id)


func gobbled(id: int) -> void:
	state[id] = GOBBLED
	pulled.erase(id)


## 飛ばす(散らばる)。着いたら land() で置いてある状態に戻る。
func start_fly(id: int, from_x: float, from_y: float, land_x: float, arc_px: float, tick: int, ticks: int = B.SCATTER_TICKS) -> void:
	if state[id] == PLACED:
		cells[cell_of(x[id])].erase(id)
	state[id] = SCATTERED
	fly_x0[id] = from_x
	fly_y0[id] = from_y
	fly_land[id] = clampf(land_x, 0.0, width)
	fly_start[id] = tick
	fly_ticks[id] = ticks
	arc[id] = arc_px
	x[id] = from_x
	y[id] = from_y
	flying.append(id)


## 飛んでいる物を 1 tick 進める。着いた物の id を返す。
func step_flying(tick: int) -> Array[int]:
	var landed: Array[int] = []
	for id: int in flying:
		var k := clampf(float(tick - fly_start[id]) / fly_ticks[id], 0.0, 1.0)
		x[id] = lerpf(fly_x0[id], fly_land[id], k)
		y[id] = fly_y0[id] * (1.0 - k) - arc[id] * 4.0 * k * (1.0 - k)
		if k >= 1.0:
			landed.append(id)
	for id: int in landed:
		land_now(id, fly_land[id])
	return landed


## 飛んでいる物をその場(x)で地面に置く(吐いた物が当たった時も)。
func land_now(id: int, at_x: float) -> void:
	flying.erase(id)
	x[id] = clampf(at_x, 0.0, width)
	y[id] = 0.0
	state[id] = PLACED
	cells[cell_of(x[id])].append(id)


## x0〜x1 に重なる帯の、置いてある物の id(帯の順、入れた順)。帯の幅ぶん外の物も混じる。
func placed_between(x0: float, x1: float) -> Array[int]:
	var out: Array[int] = []
	for c in range(cell_of(x0), cell_of(x1) + 1):
		out.append_array(cells[c])
	return out
