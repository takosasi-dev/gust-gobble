# assets/sprites/<物>.json(共通 §5.3 の形)とシートから SpriteFrames を組む(インポーターは作らない)。
# 足元の点(pivot)と印(marks)はコマごとに持ち、Actor が offset と演出に使う。当たりの時刻には使わない(共通 §5.2)。形だけの物は shape_sheet。
# 写し元: knock-chain の ui/sprites.gd(コミット 242bcba)。
extends RefCounted

const B := preload("res://core/balance.gd")
const Kit := preload("res://ui/kit.gd")
const DIR := "res://assets/sprites"


## 読めなければ空の辞書。{frames: SpriteFrames, scale: float, pivots: {動き: [Vector2]}, marks: {動き: [[印]]}, size: {動き: [Vector2]}}
static func load_sheet(thing: String) -> Dictionary:
	var text := FileAccess.get_file_as_string(DIR.path_join(thing + ".json"))
	var doc: Variant = JSON.parse_string(text)
	if typeof(doc) != TYPE_DICTIONARY or int(doc.get("version", 0)) != 1:
		push_error("シートの表を読めない: %s" % thing)
		return {}
	var tex := load(DIR.path_join(thing + ".png")) as Texture2D
	if tex == null:
		push_error("シートの画像を読めない: %s" % thing)
		return {}
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	var pivots := {}
	var marks := {}
	var sizes := {}
	for anim: String in doc["animations"]:
		var a: Dictionary = doc["animations"][anim]
		frames.add_animation(anim)
		frames.set_animation_speed(anim, float(a["fps"]))
		frames.set_animation_loop(anim, bool(a["loop"]))
		pivots[anim] = []
		marks[anim] = []
		sizes[anim] = []
		for fr: Dictionary in a["frames"]:
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(fr["x"], fr["y"], fr["w"], fr["h"])
			frames.add_frame(anim, at)
			pivots[anim].append(Vector2(fr["pivot"][0], fr["pivot"][1]))
			marks[anim].append(Array(fr["marks"]))
			sizes[anim].append(Vector2(fr["w"], fr["h"]))
	return {"frames": frames, "scale": float(doc["scale"]), "pivots": pivots, "marks": marks, "size": sizes}


## 形だけの物(建物の部品。絵は Phase 5)の「シート」。draw_frame に渡すと、色の板を向き f に合わせた幅で描く。
static func shape_sheet(color: Color, size_px: float) -> Dictionary:
	return {"shape": color, "px": size_px}


## シートの 1 コマを、足元 foot に立たせて ci に描く(Actor を作らずに大勢を描く時)。
static func draw_frame(ci: CanvasItem, sheet: Dictionary, anim: String, f: int, foot: Vector2, tint: Color = Color.WHITE) -> void:
	if sheet.has("shape"):
		var px: float = sheet["px"]
		var w := px * maxf(absf(cos(f * TAU / B.PROP_DIRS)), 0.3)  # 回ると幅が変わる板
		var r := Rect2(foot.x - w / 2.0, foot.y - px * 0.6, w, px * 0.6)
		ci.draw_rect(r, sheet["shape"] * tint)
		ci.draw_rect(r, Kit.UI["line"] * tint, false, 2.0)
		return
	var sc := float(sheet["scale"])
	var tex: Texture2D = sheet["frames"].get_frame_texture(anim, f)
	var pivot: Vector2 = sheet["pivots"][anim][f]
	var size: Vector2 = sheet["size"][anim][f]
	ci.draw_texture_rect(tex, Rect2(foot - pivot * sc, size * sc), false, tint)
