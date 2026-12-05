# 竜巻の体(ui/funnel.gd の ops())のテスト: 同じ大きさと時刻で同じ形・全部の多角形が塗れる・大きさが連続で効く(D-5)・
# 回る物が手前と奥に正しく分かれ、向きが 8 方向の中に収まる。
extends "res://tests/suite.gd"

const B := preload("res://core/balance.gd")
const Funnel := preload("res://ui/funnel.gd")
const Orbit := preload("res://ui/orbit.gd")


static func with_orbit(size_m: float, t: float, items: Array) -> Array:
	var placed := Orbit.place(items, size_m, t)
	return Funnel.ops(size_m, t, placed["back"], placed["front"])


func _width(size_m: float, t: float) -> float:
	var lo := INF
	var hi := -INF
	for op: Dictionary in Funnel.ops(size_m, t):
		if op.has("poly"):
			for p: Vector2 in op["poly"]:
				lo = minf(lo, p.x)
				hi = maxf(hi, p.x)
	return hi - lo


func test_same_input_same_shape() -> bool:
	eq(var_to_str(with_orbit(2.3, 1.7, B.DEMO_ORBIT)), var_to_str(with_orbit(2.3, 1.7, B.DEMO_ORBIT)), "同じ大きさと時刻")
	ok(var_to_str(with_orbit(2.3, 1.7, B.DEMO_ORBIT)) != var_to_str(with_orbit(2.3, 1.8, B.DEMO_ORBIT)), "時刻で形が変わらない")
	return true


func test_every_polygon_triangulates() -> bool:
	# draw_colored_polygon は三角に割れない多角形を描かない。大きさと時刻を広く振って全部割れること
	var bad := 0
	var total := 0
	for size_m: float in [0.3, 1.0, 2.5, 10.0, 60.0]:
		for i in 40:
			for op: Dictionary in with_orbit(size_m, i * 0.137, B.DEMO_ORBIT):
				if op.has("poly"):
					total += 1
					if Geometry2D.triangulate_polygon(op["poly"]).size() < 3:
						bad += 1
	eq(bad, 0, "三角に割れない多角形(%d 個中)" % total)
	return true


func test_size_is_continuous() -> bool:
	# 大きさを少し変えると幅も少しだけ変わる(段にならない)。幅は大きさに比例する
	var t := 0.9
	var prev := _width(1.0, t)
	for i in range(1, 201):
		var w := _width(1.0 + i * 0.01, t)
		var step := w - prev
		if step <= 0.0 or step > prev * 0.02:
			errors.append("大きさ %.2f で幅が %.2f から %.2f に跳んだ" % [1.0 + i * 0.01, prev, w])
			break
		prev = w
	ok(absf(_width(4.0, t) / _width(2.0, t) - 2.0) < 1e-3, "幅が大きさに比例しない")
	return true


func test_orbit_front_back_and_direction() -> bool:
	# 体の 1 枚目は点の数(縁の左右)で見分ける。帯は 4 点、土ぼこりは FUNNEL_SEGMENTS 点
	for i in 60:
		var t := i * 0.09
		var list := with_orbit(2.0, t, [[0.5, 0.0, "trash_can"]])
		var a := t * B.ORBIT_SPIN
		var item_at := -1
		var body_at := -1
		for k in list.size():
			if list[k].has("frame"):
				item_at = k
				var f: int = list[k]["frame"]
				ok(f >= 0 and f < B.PROP_DIRS, "向き %d が範囲の外" % f)
			elif body_at < 0 and list[k]["poly"].size() == 2 * (B.FUNNEL_SEGMENTS + 1):
				body_at = k
		ok(item_at >= 0 and body_at >= 0, "物か体が無い")
		ok((item_at > body_at) == (cos(a) > 0.0), "t=%.2f で物の手前と奥が逆" % t)
	return true
