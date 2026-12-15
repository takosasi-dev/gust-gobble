# 竜巻の体(D-5): Blender の連番でなく、回る帯と半透明の体を多角形で重ねて描く。大きさ(m)は連続で変えられる。
# 形は ops() の純関数(大きさ・時刻・奥と手前に挟む物 → 塗る順の多角形と絵の置き場)で決め、paint() はそれを塗るだけ。
# 回る物の置き方は ui/orbit.gd。tools/shoot_funnel.gd も同じ ops() を書き出して確認画像にする。原点は竜巻の足元、上が -y。
extends RefCounted

const B := preload("res://core/balance.gd")
const Kit := preload("res://ui/kit.gd")
const Sprites := preload("res://ui/sprites.gd")
const GOLDEN := 2.39996  # 帯の出だしの角度をずらす量(黄金角、rad)


## 高さの割合 u(0 = 足元、1 = てっぺん)での体の中心(くねり込み)。
static func center(u: float, size_m: float, t: float) -> Vector2:
	var ppm := B.SCREEN_PX_PER_M * size_m
	var sway := B.FUNNEL_SWAY * ppm * u * sin(TAU * B.FUNNEL_SWAY_HZ * t + u * PI)
	return Vector2(sway, -u * B.FUNNEL_HEIGHT * ppm)


## 高さの割合 u での体の半径(px)。
static func radius(u: float, size_m: float) -> float:
	var k := B.FUNNEL_R_BOTTOM + (B.FUNNEL_R_TOP - B.FUNNEL_R_BOTTOM) * pow(u, B.FUNNEL_FLARE)
	return k * B.SCREEN_PX_PER_M * size_m


## 塗る順の一覧。{"poly": PackedVector2Array, "color": Color}(体は上下で色の違う "colors" も持つ)か {"kind": 物, "frame": 向き, "pos": 足元の点}。
## 奥の土ぼこりと帯と粒 → 奥の物(back)→ 体 → 手前の物(front)→ 手前の帯と粒と土煙。back・front は orbit.gd の place() などが作る。
## strong(強く吸う間、FR-3)は帯を速く回して太くし、足元の土煙を濃くする(吸う力が強まったことを形で見せる)。
static func ops(size_m: float, t: float, back_items: Array = [], front_items: Array = [], strong: bool = false) -> Array:
	var ppm := B.SCREEN_PX_PER_M * size_m
	var back: Array = []
	var front: Array = []
	var dust := Kit.color("wind_dark")
	dust.a = B.FUNNEL_DUST_ALPHA
	back.append({"poly": _ellipse(Vector2.ZERO, B.FUNNEL_DUST_R * ppm, B.FUNNEL_DUST_R * ppm * B.FUNNEL_TILT), "color": dust})
	var spin_t := t * (B.FUNNEL_STRONG_SPIN if strong else 1.0)
	for j in B.FUNNEL_BANDS:
		_band(j, size_m, spin_t, back, front, B.FUNNEL_STRONG_BAND_W if strong else 1.0)
	_debris(size_m, spin_t, back, front)
	_puffs(size_m, t, back, front, strong)
	var body: Array = []
	var foot := Kit.color("wind").lerp(Kit.color("ground"), B.FUNNEL_FOOT_TINT)  # 足元は巻き上げた土の色、上は雲の色
	var head := Kit.color("wind").lerp(Kit.color("wind_dark"), B.FUNNEL_HEAD_TINT)
	for layer: Array in B.FUNNEL_BODY_LAYERS:
		var left := PackedVector2Array()
		var right := PackedVector2Array()
		var lc := PackedColorArray()
		var rc := PackedColorArray()
		for i in B.FUNNEL_SEGMENTS + 1:
			var u := float(i) / B.FUNNEL_SEGMENTS
			var c := center(u, size_m, t)
			var r := radius(u, size_m) * float(layer[0])
			left.append(c + Vector2(-r, 0))
			right.append(c + Vector2(r, 0))
			var col := foot.lerp(head, u)
			col.a = float(layer[1])
			lc.append(col)
			rc.append(col)
		right.reverse()
		rc.reverse()
		var mid := foot.lerp(head, 0.5)
		mid.a = float(layer[1])
		body.append({"poly": left + right, "color": mid, "colors": lc + rc})
	var top_r := radius(1.0, size_m)
	var cloud := Kit.color("wind_dark")  # てっぺんの雲(口を楕円にして、平らな切り口に見せない)
	cloud.a = B.FUNNEL_CLOUD_ALPHA
	body.append({"poly": _ellipse(center(1.0, size_m, t) + Vector2(0, -top_r * 0.08), top_r * B.FUNNEL_CLOUD_R,
		top_r * B.FUNNEL_CLOUD_R * B.FUNNEL_TILT * 1.6, B.FUNNEL_TOP_SEGMENTS), "color": cloud})
	var cap := Kit.color("wind")
	cap.a = B.FUNNEL_CAP_ALPHA
	body.append({"poly": _ellipse(center(1.0, size_m, t), top_r, top_r * B.FUNNEL_TILT, B.FUNNEL_TOP_SEGMENTS), "color": cap})
	return back + back_items + body + front_items + front


## 体の周りを螺旋で上がる小さな粒(葉や砂。回る物とは別の飾りで、数は FUNNEL_DEBRIS で決まり増えない)。
static func _debris(size_m: float, t: float, back: Array, front: Array) -> void:
	var ppm := B.SCREEN_PX_PER_M * size_m
	var col := Kit.color("wind_dark").darkened(0.35)
	col.a = B.FUNNEL_DEBRIS_ALPHA
	for k in B.FUNNEL_DEBRIS:
		var u := fposmod(k * 0.618034 + t * B.FUNNEL_DEBRIS_RISE, 1.0) * 0.85 + 0.05
		var a := t * B.FUNNEL_SPIN * 1.3 + k * GOLDEN
		var r := radius(u, size_m) * 1.1
		var p := center(u, size_m, t) + Vector2(r * sin(a), r * B.FUNNEL_TILT * cos(a))
		var h := B.FUNNEL_DEBRIS_SIZE * ppm * (0.6 + 0.4 * float(k % 3))
		var spin := a * 2.0
		var quad := PackedVector2Array()
		for q in 4:
			quad.append(p + Vector2(h, 0).rotated(spin + q * TAU / 4.0) * Vector2(1.0, 0.6))
		(front if cos(a) > 0.0 else back).append({"poly": quad, "color": col})


## 足元の土煙(地面すれすれで外へ広がって消える楕円)。強く吸う間は濃く大きい。
static func _puffs(size_m: float, t: float, back: Array, front: Array, strong: bool) -> void:
	var ppm := B.SCREEN_PX_PER_M * size_m
	var base := Kit.color("wind").lerp(Kit.color("ground"), 0.6)
	for k in B.FUNNEL_PUFFS:
		var life := fposmod(t * B.FUNNEL_PUFF_RATE + float(k) / B.FUNNEL_PUFFS, 1.0)
		var a := k * GOLDEN + t * 0.7
		var d := B.FUNNEL_DUST_R * ppm * (0.5 + life * 0.9)
		var p := Vector2(d * sin(a), d * B.FUNNEL_TILT * cos(a) - life * ppm * 0.15)
		var r := ppm * B.FUNNEL_PUFF_R * (0.5 + life) * (1.4 if strong else 1.0)
		var col := base
		col.a = B.FUNNEL_PUFF_ALPHA * (1.0 - life) * (1.6 if strong else 1.0)
		(front if cos(a) > 0.0 else back).append({"poly": _ellipse(p, r, r * 0.55), "color": col})


## 帯 j: 体の周りを回る螺旋の弧。区切りごとの四角(凸)にして、手前(cos > 0)と奥に分ける。
static func _band(j: int, size_m: float, t: float, back: Array, front: Array, wide: float = 1.0) -> void:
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
		var w := wide * B.FUNNEL_BAND_W * ppm * lerpf(B.FUNNEL_BAND_W_FOOT, 1.0, u) * lerpf(B.FUNNEL_BAND_TIP, 1.0, sin(PI * s))  # 上ほど太く、両端は細く
		pts.append([p, w, a])
	for k in pts.size() - 1:
		var p0: Vector2 = pts[k][0]
		var p1: Vector2 = pts[k + 1][0]
		if absf(p1.x - p0.x) < 0.05:  # 回りの真横で幅が 0 の四角は三角に割れない(見えないので描かない)
			continue
		var w0: float = pts[k][1] / 2.0
		var w1: float = pts[k + 1][1] / 2.0
		var quad := PackedVector2Array([p0 + Vector2(0, -w0), p1 + Vector2(0, -w1), p1 + Vector2(0, w1), p0 + Vector2(0, w0)])
		var near := cos((float(pts[k][2]) + float(pts[k + 1][2])) / 2.0) > 0.0
		(front if near else back).append({"poly": quad, "color": Kit.color("wind_light" if near else "wind_dark")})


static func _ellipse(c: Vector2, rx: float, ry: float, segments: int = B.FUNNEL_SEGMENTS) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in segments:
		var a := TAU * i / segments
		pts.append(c + Vector2(rx * cos(a), ry * sin(a)))
	return pts


## ops を ci に、竜巻の足元 origin を原点にして塗る。物の絵は sheets(種類 → ui/sprites.gd のシート)から。塗った物の絵の数を返す。
static func paint(ci: CanvasItem, list: Array, origin: Vector2, sheets: Dictionary) -> int:
	var items := 0
	ci.draw_set_transform(origin)
	for op: Dictionary in list:
		if op.has("colors"):
			ci.draw_polygon(op["poly"], op["colors"])
		elif op.has("poly"):
			ci.draw_colored_polygon(op["poly"], op["color"])
		elif sheets.has(op["kind"]):
			Sprites.draw_frame(ci, sheets[op["kind"]], "spin", int(op["frame"]), op["pos"])
			items += 1
	ci.draw_set_transform(Vector2.ZERO)
	return items
