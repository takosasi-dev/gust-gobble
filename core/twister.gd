# 竜巻の位置・速さ・大きさ・重さ・吸う力と、巻き込んだ物の記録(種類ごとの数と重さ・最新 ORBIT_MAX 個、D-4)。
# 動き(FR-1・FR-3・§10 の面の端)はここ。大きさの式と巻き込み・弾かれの判定は gobble.gd だけが持つ。
extends RefCounted

const B := preload("res://core/balance.gd")

var x := 0.0  # px
var vel := 0.0  # px / 秒
var size := B.SIZE_BASE  # m(gobble.gd が重さから決める)
var mass := 0.0  # 巻き込んだ重さ(INV-3: 0 未満にならない)
var suck := false  # 強く吸っている
var by_kind := {}  # 種類 → [数, 重さ]
var recent: Array = []  # 最新 ORBIT_MAX 個の {kind, n}(n は巻き込んだ通し番号。ui が回す位置を決めるのに使う)
var serial := 0
var best_milestone := -1  # 越えた MILESTONES の添字(縮んでも戻さない)
var facing := 1  # 最後に動いた向き(吐く向き)
var spit_ready := 0  # この tick から吐ける
var biggest := ""  # 巻き込んだ中で一番大きい物の種類(結果の画面)


func _init(start_x: float) -> void:
	x = start_x


## 足元の半幅(px)。
func half_w() -> float:
	return B.TWISTER_HALF_W * size * B.SCREEN_PX_PER_M


func max_speed() -> float:
	var v := B.SPEED_BASE * (1.0 + B.SPEED_BY_SIZE * (size - B.SIZE_BASE))
	return v * (B.SUCK_SLOW if suck else 1.0)


## 1 tick 動かす。move は -1・0・1。drift は扇風機の風(px / 秒、速さとは別に足す)。面の端は見えない壁(§10)。
func step_move(move: int, width: float, drift: float = 0.0) -> void:
	var dt := 1.0 / B.TICK_HZ
	if move != 0:
		facing = move
		vel = move_toward(vel, move * max_speed(), B.ACCEL * dt)
	else:
		vel = move_toward(vel, 0.0, B.FRICTION * dt)
	x += (vel + drift) * dt
	var lo := half_w()
	var hi := width - half_w()
	if x < lo or x > hi:
		x = clampf(x, lo, maxf(lo, hi))
		vel = 0.0
