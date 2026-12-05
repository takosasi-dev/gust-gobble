# 巻き込んだ物の見せ方(D-4): core の最新の巻き込み [{kind, n}] から、竜巻の周りを回す物を多くても ORBIT_MAX 個選び(INV-5)、
# 時刻ごとの置き場(奥か手前・向き・足元の点)を決める。n(通し番号)で高さと角度のずれを決めるので、増えても前の物は動かない。
# Phase 0 で ui/funnel.gd の中にあった置き方をここに分けた。判定はしない。
extends RefCounted

const B := preload("res://core/balance.gd")
const Funnel := preload("res://ui/funnel.gd")
const PHI := 0.6180339887
const GOLDEN := 2.39996


## 回す物 [[高さの割合, 角度のずれ, 種類], ...]。最新の ORBIT_MAX 個だけ(INV-5)。
static func items_of(recent: Array) -> Array:
	var out: Array = []
	for r: Dictionary in recent.slice(maxi(recent.size() - B.ORBIT_MAX, 0)):
		var n := int(r["n"])
		out.append([lerpf(B.ORBIT_U[0], B.ORBIT_U[1], fposmod(n * PHI, 1.0)), fposmod(n * GOLDEN, TAU), r["kind"]])
	return out


## 回る角度 a の物を見せる向き(撮った 8 方向のどれか)。
static func dir_of(a: float) -> int:
	return posmod(int(floor(a * B.ORBIT_SELF_SPIN / (TAU / B.PROP_DIRS))), B.PROP_DIRS)


## {"back": [...], "front": [...]}。各 {"kind", "frame", "pos"}(竜巻の足元が原点)。funnel.gd の ops() に渡す。
static func place(items: Array, size_m: float, t: float) -> Dictionary:
	var back: Array = []
	var front: Array = []
	for it: Array in items.slice(maxi(items.size() - B.ORBIT_MAX, 0)):
		var u: float = it[0]
		var a: float = t * B.ORBIT_SPIN + float(it[1])
		var r := Funnel.radius(u, size_m) * B.ORBIT_R
		var pos := Funnel.center(u, size_m, t) + Vector2(r * sin(a), r * B.FUNNEL_TILT * cos(a))
		var kind: String = it[2] if it.size() > 2 else "trash_can"
		(front if cos(a) > 0.0 else back).append({"kind": kind, "frame": dir_of(a), "pos": pos})
	return {"back": back, "front": front}
