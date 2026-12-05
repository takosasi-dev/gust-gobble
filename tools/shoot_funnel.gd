# 竜巻の体の ops()(ui/funnel.gd)を、大きさと時刻を変えていくつか JSON に書き出す。窓を出せないので、画面の代わりに
# tools/art/funnel_preview.py がこれを Pillow で塗って docs/phase0-funnel.png にする(python tools/gd.py funnel)。
# 実行: godot --headless --path . --script res://tools/shoot_funnel.gd -- <出力.json>
extends SceneTree

const B := preload("res://core/balance.gd")
const Funnel := preload("res://ui/funnel.gd")
const Orbit := preload("res://ui/orbit.gd")
const SIZES := [1.0, 2.0, 3.0]  # 時刻を進める行の大きさ(m)
const STEPS := 6  # 1 行のコマ数
const DT := 1.0 / 6.0  # コマの間(秒)
const SWEEP := [1.0, 1.4, 1.8, 2.2, 2.6, 3.0]  # 最後の行: 時刻を止めて大きさだけ変える


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		print("使い方: --script res://tools/shoot_funnel.gd -- <出力.json>")
		quit(2)
		return
	var shots: Array = []
	for row in SIZES.size():
		for k in STEPS:
			shots.append(_shot(row, SIZES[row], k * DT))
	for s: float in SWEEP:
		shots.append(_shot(SIZES.size(), s, 0.5))
	var f := FileAccess.open(args[0], FileAccess.WRITE)
	f.store_string(JSON.stringify({"version": 1, "shots": shots}))
	f.close()
	print("FUNNEL_OK %d" % shots.size())
	quit(0)


func _shot(row: int, size_m: float, t: float) -> Dictionary:
	var out: Array = []
	var placed := Orbit.place(B.DEMO_ORBIT, size_m, t)
	for op: Dictionary in Funnel.ops(size_m, t, placed["back"], placed["front"]):
		if op.has("poly"):
			var c: Color = op["color"]
			out.append({"poly": Array(op["poly"]).map(func(p: Vector2) -> Array: return [p.x, p.y]), "color": [c.r, c.g, c.b, c.a]})
		else:
			out.append({"frame": op["frame"], "pos": [op["pos"].x, op["pos"].y]})
	return {"row": row, "size": size_m, "t": t, "ops": out}
