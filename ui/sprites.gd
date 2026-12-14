# assets/sprites/<物>.json(共通 §5.3 の形)とシートから SpriteFrames を組む(インポーターは作らない)。
# 足元の点(pivot)と印(marks)はコマごとに持ち、演出に使う。当たりの時刻には使わない(共通 §5.2)。物・部品・建物・邪魔物・背景のどれもシート。
# 写し元: knock-chain の ui/sprites.gd(コミット 242bcba)。
extends RefCounted

const B := preload("res://core/balance.gd")
const Kit := preload("res://ui/kit.gd")
const DIR := "res://assets/sprites"
static var _cache := {}


## 読めなければ空の辞書。{frames: SpriteFrames, scale: float, pivots: {動き: [Vector2]}, marks: {動き: [[印]]}, size: {動き: [Vector2]}}
## 読んだシートは覚えておく(面を始めるたびに読み直さない)。
static func load_sheet(thing: String) -> Dictionary:
	if not _cache.has(thing):
		_cache[thing] = _load(thing)
	return _cache[thing]


static func _load(thing: String) -> Dictionary:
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


## シートの 1 コマを、足元 foot に立たせて ci に描く(Actor を作らずに大勢を描く時)。flip で左右を反転する(左向きの邪魔物)。
## flip は draw_set_transform を使うので、ci に別の変換を掛けている間(Funnel.paint の中)は使わない。
static func draw_frame(ci: CanvasItem, sheet: Dictionary, anim: String, f: int, foot: Vector2, tint: Color = Color.WHITE, flip: bool = false) -> void:
	var sc := float(sheet["scale"])
	var tex: Texture2D = sheet["frames"].get_frame_texture(anim, f)
	var pivot: Vector2 = sheet["pivots"][anim][f]
	var size: Vector2 = sheet["size"][anim][f]
	if flip:
		ci.draw_set_transform(foot, 0.0, Vector2(-1.0, 1.0))
		ci.draw_texture_rect(tex, Rect2(-pivot * sc, size * sc), false, tint)
		ci.draw_set_transform(Vector2.ZERO)
		return
	ci.draw_texture_rect(tex, Rect2(foot - pivot * sc, size * sc), false, tint)
