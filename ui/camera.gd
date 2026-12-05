# カメラの引き(FR-15): 竜巻の大きさで寄りを決め(上限あり)、横は竜巻を追う。地面は常に画面の GROUND_SCREEN_Y に置く。
# 位置は core の px(寄り 1 の時の画面の px)。view ノードに origin() と zoom を渡して使う。揺れは足さない(ui/fx.gd)。
extends RefCounted

const B := preload("res://core/balance.gd")

var x := 0.0
var zoom := 1.0


## 大きさ(m)に合う寄り。CAM_REF_SIZE までは 1、そこから (REF / 大きさ) ^ CAM_EXP で引き、CAM_ZOOM_MIN で止まる。
static func zoom_for(size_m: float) -> float:
	return clampf(pow(B.CAM_REF_SIZE / maxf(size_m, 0.001), B.CAM_EXP), B.CAM_ZOOM_MIN, 1.0)


func snap_to(tx: float, size_m: float, width: float) -> void:
	zoom = zoom_for(size_m)
	x = _clamp_x(tx, tx, width)


## dt 秒ぶん追う。竜巻が画面の真ん中から CAM_LEAD より外へ出ないようにする。
func follow(tx: float, size_m: float, dt: float, width: float) -> void:
	var k := 1.0 - exp(-B.CAM_FOLLOW * dt)
	zoom = lerpf(zoom, zoom_for(size_m), k)
	x = _clamp_x(lerpf(x, tx, k), tx, width)


func _clamp_x(cx: float, tx: float, width: float) -> float:
	var lead := half_w() * B.CAM_LEAD
	cx = clampf(cx, tx - lead, tx + lead)
	if width > 2.0 * half_w():
		cx = clampf(cx, half_w(), width - half_w())
	else:
		cx = width / 2.0
	return cx


## 画面の横の半分が、core の px で何 px か。
func half_w() -> float:
	return B.SCREEN_W * 0.5 / zoom


## view ノードの位置(core の (x, 0) が画面のどこに来るか)。
func origin() -> Vector2:
	return Vector2(B.SCREEN_W * 0.5 - x * zoom, B.GROUND_SCREEN_Y)
