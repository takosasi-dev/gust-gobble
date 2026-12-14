# 手応えの演出(共通 §4): world.events() を受けて、画面の揺れ(カメラのずれ)・弾いた物を白く光らせる・大きさの数字の跳ね(FR-6)・
# 区切りの大きさの大きな表示(MILESTONES、大きく出すのはここ 1 か所)を持つ。判定はしない。時間は画面の時計(ms)。
# 揺れ 0 ならずれは常に (0, 0)、光を切ったら光る物を持たない。写し元: knock-chain の ui/fx.gd(コミット 533c192)の形。
extends RefCounted

const B := preload("res://core/balance.gd")

var shake_scale := 1.0  # 0・0.5・1(B.SHAKE_LEVELS)
var flash_on := true
var flashes := {}  # 物の id → 光り始めた ms
var bumps := {}  # 弾いた物の id → 弾いた ms(光の設定に関係なく持つ。飲めない印を太くする)
var size_at := -100000  # 大きさが増えた ms
var milestone := {}  # {size, at}
var _shake_at := -100000
var _shake_amp := 0.0


func on_event(e: Dictionary, now: int) -> void:
	match e["type"]:
		"bump":
			var key := key_of(e)
			bumps[key] = now
			if flash_on:
				flashes[key] = now
			_shake(B.SHAKE_BUMP, now)
		"gobble":
			size_at = now
		"milestone":
			milestone = {"size": int(e["size"]), "at": now}
			_shake(B.SHAKE_MILESTONE, now)
		"building_break":
			_shake(B.SHAKE_BREAK, now)
		"spit_hit":
			_shake(B.SHAKE_HIT, now)


## 弾いた物の印の鍵: 物は id、建物は -(id + 1)(建物の id は物の id と重なる)。
static func key_of(e: Dictionary) -> int:
	return -(int(e["id"]) + 1) if e.get("building", false) else int(e["id"])


func _shake(amp: float, now: int) -> void:
	if amp >= _remaining(now):
		_shake_amp = amp
		_shake_at = now


func _remaining(now: int) -> float:
	var t := float(now - _shake_at) / B.SHAKE_MS
	return 0.0 if t >= 1.0 or t < 0.0 else _shake_amp * (1.0 - t)


## カメラのずれ(画面の px)。揺れ 0 なら必ず (0, 0)。
func offset(now: int) -> Vector2:
	if shake_scale <= 0.0:
		return Vector2.ZERO
	var a := _remaining(now) * shake_scale
	if a <= 0.0:
		return Vector2.ZERO
	return Vector2(sin(now * 0.091) * a, cos(now * 0.127) * a).round()


## いま白く光らせる物の鍵(key_of)。光を切っていれば空。
func flash_ids(now: int) -> Array:
	if not flash_on:
		return []
	return flashes.keys().filter(func(id: int) -> bool: return now - int(flashes[id]) < B.FLASH_MS)


## key(key_of の鍵)の物を弾いてから BUMP_MARK_MS の中か(光の設定に関係ない。飲めない印を太くする)。
func bumped_recently(key: int, now: int) -> bool:
	return bumps.has(key) and now - int(bumps[key]) < B.BUMP_MARK_MS


## 大きさの数字の跳ね(1 が普段)。
func size_bump(now: int) -> float:
	var t := float(now - size_at) / B.SIZE_BUMP_MS
	return 1.0 if t < 0.0 or t >= 1.0 else 1.0 + B.SIZE_BUMP_SCALE * (1.0 - t) * (1.0 - t)


## 区切りの表示の進み(0〜1)。出していなければ -1。
func milestone_t(now: int) -> float:
	if milestone.is_empty():
		return -1.0
	var t := float(now - int(milestone["at"])) / B.MILESTONE_MS
	return t if t < 1.0 else -1.0
