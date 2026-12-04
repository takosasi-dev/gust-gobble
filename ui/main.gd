# Phase 0 の画面: 題名、Blender で 8 方向から撮ったゴミ箱を回して見せる 2 体(画面の大きさと 2 倍)、
# 大きさが連続で変わる竜巻の体の試し描き(D-5)と、その周りを回るゴミ箱。写し元: knock-chain の ui/main.gd(コミット 242bcba)の形。
# --smoke: 1 秒後に、ゴミ箱のコマが進んだか・竜巻の時刻が進んだかを確かめて終わる(SMOKE_OK と終了コード 0、でなければ 1)。
extends Node2D

const B := preload("res://core/balance.gd")
const S := preload("res://core/strings.gd")
const Kit := preload("res://ui/kit.gd")
const Sprites := preload("res://ui/sprites.gd")
const Actor := preload("res://ui/actor.gd")
const Funnel := preload("res://ui/funnel.gd")
const FLOOR_Y := 620.0
const FUNNEL_X := 880.0

var actors: Array = []
var funnel: Funnel
var size_label: Label
var t := 0.0


func _ready() -> void:
	_label(S.TITLE, Vector2(0, 60), 64, 640)
	_label(S.SUBTITLE, Vector2(0, 140), 28, 640)
	_label(S.PHASE0_NOTE, Vector2(0, 670), 18, 1280)
	var sheet := Sprites.load_sheet("trash_can")
	if sheet.is_empty():
		_label(S.SHEET_MISSING, Vector2(0, 360), 28, 640)
	else:
		for row: Array in [[180.0, 1.0, S.SPIN_LABEL], [420.0, 2.0, S.SPIN_LABEL_2X]]:
			var a: AnimatedSprite2D = Actor.new()
			a.position = Vector2(row[0], FLOOR_Y)
			add_child(a)
			a.setup(sheet, "spin")
			a.scale *= float(row[1])
			actors.append(a)
			_label(row[2], Vector2(float(row[0]) - 150, FLOOR_Y + 8), 20, 300)
	funnel = Funnel.new()
	funnel.position = Vector2(FUNNEL_X, FLOOR_Y)
	funnel.items = B.DEMO_ORBIT
	funnel.sheet = sheet
	add_child(funnel)
	size_label = _label("", Vector2(FUNNEL_X - 150, FLOOR_Y + 8), 20, 300)
	_advance(0.0)
	if "--smoke" in OS.get_cmdline_user_args() or "--smoke" in OS.get_cmdline_args():
		get_tree().create_timer(B.SMOKE_SECONDS).timeout.connect(_smoke_end)


func _process(delta: float) -> void:
	_advance(delta)


## 時刻を進め、大きさを DEMO_SIZE_MIN〜MAX の間でなめらかに往復させる(段の切り替えが見えないかを見る)。
func _advance(delta: float) -> void:
	t += delta
	var k := 0.5 - 0.5 * cos(TAU * t / B.DEMO_SIZE_PERIOD)
	funnel.size_m = lerpf(B.DEMO_SIZE_MIN, B.DEMO_SIZE_MAX, k)
	funnel.time_s = t
	funnel.queue_redraw()
	size_label.text = S.SIZE_FMT % funnel.size_m


func _draw() -> void:
	draw_rect(Rect2(0, FLOOR_Y, 1280, 720 - FLOOR_Y), Kit.color("ground"))


func _label(text: String, pos: Vector2, size: int, width: float) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.size = Vector2(width, size * 1.5)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	add_child(l)
	return l


func _smoke_end() -> void:
	var moved := actors.filter(func(a: AnimatedSprite2D) -> bool: return a.frames_seen > 0).size()
	var ok := not actors.is_empty() and moved == actors.size() and t > 0.0
	print("SMOKE actors=%d moved=%d funnel_t=%.2f size=%.2f draws=%d" % [actors.size(), moved, t, funnel.size_m, funnel.draws])
	if ok:
		print("SMOKE_OK")
	get_tree().quit(0 if ok else 1)
