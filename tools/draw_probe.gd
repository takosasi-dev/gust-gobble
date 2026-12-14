# 窓なしで、面の画面(ui/stage_view.gd)に 12 面を記録のとおり遊ばせ、描く所を全部の状態で走らせる(テストの中では _draw が走らないため)。
# 面ごとに 1 フレームの描画命令の数の最大と、_draw_view で命令を積む時間(中央・p99・最大、µs)を出す。GPU で描く時間は窓なしで測れない。
# 建物 8 種の stand・crack、邪魔物の全部の絵、区域 1〜4 の背景をシートで描き、SCRIPT ERROR が無ければ DRAW_OK。
# 実行: python tools/gd.py run res://tools/draw_probe.gd
extends SceneTree

const StageView := preload("res://ui/stage_view.gd")
const StageStore := preload("res://core/stage_store.gd")
const Replay := preload("res://core/replay.gd")
const NEED_HAZARDS := ["water_truck/active", "water_truck/stopped", "windbreak/active", "windbreak/broken", "fan/spin"]

var v: StageView
var ids: Array = []
var at := -1
var rows: Array = []
var draws_all := {}


func _initialize() -> void:
	preload("res://ui/main.gd").register_inputs()  # 面の画面が読む動作名
	ids = StageStore.list_ids()
	v = StageView.new()
	root.add_child(v)


func _process(_delta: float) -> bool:
	if at >= 0 and v.world != null and v.world.state() == "playing":
		return false
	if at >= 0:
		var st: Dictionary = v.draw_stats()
		rows.append(st)
		print("    %s: フレーム %d・描画命令の最大 %d(%s)・命令を積む時間 中央 %dus p99 %dus 最大 %dus・飲めない印 %d" % [ids[at], st["frames"],
			st["cmds_max"], st["at"], st["us_median"], st["us_p99"], st["us_max"], v.big_marks])
		for k: String in v.sprite_draws:
			draws_all[k] = true
	at += 1
	if at >= ids.size():
		return _finish()
	var rec := Replay.load_replay(ids[at])
	v.start(ids[at], int(rec.get("seed", 1)), Replay.expand(rec.get("inputs", [])))
	v.cmds_max = 0
	v.draw_us = []
	v.big_marks = 0
	v.sprite_draws = {}
	return false


func _finish() -> bool:
	var need: Array = NEED_HAZARDS.duplicate()
	var cat: Dictionary = StageStore.load_catalog()["catalog"]
	for k: String in cat:
		if cat[k]["type"] == "building":
			need += [k + "/stand", k + "/crack"]
	for a in range(1, 5):
		need.append("bg/a%d" % a)
	var missing := need.filter(func(k: String) -> bool: return not draws_all.has(k))
	var worst := 0
	for r: Dictionary in rows:
		worst = maxi(worst, int(r["cmds_max"]))
	print("描画命令の最大 %d・描いた絵 %d 種類の状態・描かなかった物 %s・読めたシート(部品・建物・邪魔物・背景) %d" % [worst, draws_all.size(), missing,
		v.art_loaded])
	if missing.is_empty() and rows.size() == ids.size():
		print("DRAW_OK")
	v.free()
	quit(0 if missing.is_empty() else 1)
	return true
