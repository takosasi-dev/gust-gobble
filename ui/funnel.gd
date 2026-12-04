# 竜巻の体(D-5): Blender の連番でなく、回る帯と半透明の体を多角形で重ねて描く。大きさ(m)は連続で変えられる。
# 形は ops() の純関数(大きさ・時刻・回る物 → 塗る順の多角形と絵の置き場)で決め、_draw はそれを塗るだけ。
# tools/shoot_funnel.gd も同じ ops() を書き出して確認画像にする。原点は竜巻の足元、上が -y。
extends Node2D

const B := preload("res://core/balance.gd")
const Kit := preload("res://ui/kit.gd")
const GOLDEN := 2.39996  # 帯の出だしの角度をずらす量(黄金角、rad)

var size_m := 1.0
var time_s := 0.0
var items: Array = []  # 回る物 [[高さの割合, 角度のずれ], ...]
var sheet: Dictionary = {}  # 回る物の絵(ui/sprites.gd の形、動き spin)。空なら物を描かない
var draws := 0  # _draw が呼ばれた回数(--smoke の印字用)


## 高さの割合 u(0 = 足元、1 = てっぺん)での体の中心(くねり込み)。
static func center(u: float, size_m: float, t: float) -> Vector2:
	var ppm := B.SCREEN_PX_PER_M * size_m
	var sway := B.FUNNEL_SWAY * ppm * u * sin(TAU * B.FUNNEL_SWAY_HZ * t + u * PI)
	return Vector2(sway, -u * B.FUNNEL_HEIGHT * ppm)


## 高さの割合 u での体の半径(px)。
static func radius(u: float, size_m: float) -> float:
	var k := B.FUNNEL_R_BOTTOM + (B.FUNNEL_R_TOP - B.FUNNEL_R_BOTTOM) * pow(u, B.FUNNEL_FLARE)
	return k * B.SCREEN_PX_PER_M * size_m


## 塗る順の一覧。{"poly": PackedVector2Array, "color": Color} か {"frame": 向き, "pos": 足元の点}。
## 奥の土ぼこりと帯 → 奥の物 → 体 → 手前の物 → 手前の帯。
static func ops(size_m: float, t: float, orbit: Array) -> Array:
	var ppm := B.SCREEN_PX_PER_M * size_m
	var back: Array = []
	var front: Array = []
	var dust := Kit.color("wind_dark")
	dust.a = B.FUNNEL_DUST_ALPHA
	back.append({"poly": _ellipse(Vector2.ZERO, B.FUNNEL_DUST_R * ppm, B.FUNNEL_DUST_R * ppm * B.FUNNEL_TILT), "color": dust})
	for j in B.FUNNEL_BANDS:
		_band(j, size_m, t, back, front)
	var body: Array = []
	for layer: Array in B.FUNNEL_BODY_LAYERS:
		var left := PackedVector2Array()
		var right := PackedVector2Array()
		for i in B.FUNNEL_SEGMENTS + 1:
			var u := float(i) / B.FUNNEL_SEGMENTS
			var c := center(u, size_m, t)
			var r := radius(u, size_m) * float(layer[0])
			left.append(c + Vector2(-r, 0))
			right.append(c + Vector2(r, 0))
		right.reverse()
		var col := Kit.color("wind")
		col.a = float(layer[1])
		body.append({"poly": left + right, "color": col})
	var cap := Kit.color("wind")  # てっぺんの口を楕円にして、平らな切り口に見せない
	cap.a = B.FUNNEL_CAP_ALPHA
	var top_r := radius(1.0, size_m)
	body.append({"poly": _ellipse(center(1.0, size_m, t), top_r, top_r * B.FUNNEL_TILT), "color": cap})
	var items_back: Array = []
	var items_front: Array = []
	for it: Array in orbit:
		var u: float = it[0]
		var a: float = t * B.ORBIT_SPIN + float(it[1])
		var r := radius(u, size_m) * B.ORBIT_R
		var pos := center(u, size_m, t) + Vector2(r * sin(a), r * B.FUNNEL_TILT * cos(a))
		var dir := posmod(int(floor(a * B.ORBIT_SELF_SPIN / (TAU / B.PROP_DIRS))), B.PROP_DIRS)
		(items_front if cos(a) > 0.0 else items_back).append({"frame": dir, "pos": pos})
	return back + items_back + body + items_front + front


## 帯 j: 体の周りを回る螺旋の弧。区切りごとの四角(凸)にして、手前(cos > 0)と奥に分ける。
static func _band(j: int, size_m: float, t: float, back: Array, front: Array) -> void:
	var ppm := B.SCREEN_PX_PER_M * size_m
	var uc := (j + 0.5) / B.FUNNEL_BANDS
	var a0 := t * B.FUNNEL_SPIN + j * GOLDEN
	var pts: Array = []
	for k in B.FUNNEL_BAND_POINTS:
		var s := float(k) / (B.FUNNEL_BAND_POINTS - 1)
		var a := a0 + s * B.FUNNEL_BAND_ARC
		var u := clampf(uc + (s - 0.5) * B.FUNNEL_BAND_ARC * B.FUNNEL_BAND_SLOPE, 0.0, 1.0)
		var r := radius(u, size_m)
		var p := center(u, size_m, t) + Vector2(r * sin(a), r * B.FUNNEL_TILT * cos(a))
		var w := B.FUNNEL_BAND_W * ppm * lerpf(B.FUNNEL_BAND_W_FOOT, 1.0, u) * lerpf(B.FUNNEL_BAND_TIP, 1.0, sin(PI * s))  # 上ほど太く、両端は細く
		pts.append([p, w, a])
	for k in pts.size() - 1:
		var p0: Vector2 = pts[k][0]
		var p1: Vector2 = pts[k + 1][0]
		var w0: float = pts[k][1] / 2.0
		var w1: float = pts[k + 1][1] / 2.0
		var quad := PackedVector2Array([p0 + Vector2(0, -w0), p1 + Vector2(0, -w1), p1 + Vector2(0, w1), p0 + Vector2(0, w0)])
		var near := cos((float(pts[k][2]) + float(pts[k + 1][2])) / 2.0) > 0.0
		(front if near else back).append({"poly": quad, "color": Kit.color("wind_light" if near else "wind_dark")})


static func _ellipse(c: Vector2, rx: float, ry: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in B.FUNNEL_SEGMENTS:
		var a := TAU * i / B.FUNNEL_SEGMENTS
		pts.append(c + Vector2(rx * cos(a), ry * sin(a)))
	return pts


func _draw() -> void:
	draws += 1
	for op: Dictionary in ops(size_m, time_s, items):
		if op.has("poly"):
			draw_colored_polygon(op["poly"], op["color"])
		elif not sheet.is_empty():
			var f: int = op["frame"]
			var sc := float(sheet["scale"])
			var tex: Texture2D = sheet["frames"].get_frame_texture("spin", f)
			var pivot: Vector2 = sheet["pivots"]["spin"][f]
			var size: Vector2 = sheet["size"]["spin"][f]
			draw_texture_rect(tex, Rect2(op["pos"] - pivot * sc, size * sc), false)
