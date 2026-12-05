# 評価(§9.8、FR-14): 終わりの大きさと目標の大きさから S・A・B・C を決める。C だけが「目標に届かない」(次は開かない)。
# 区域の解放と保存は save/save_store.gd(ここは評価の文字だけを返す)。
extends RefCounted

const B := preload("res://core/balance.gd")


static func of(size: float, target: float) -> String:
	if size >= target * B.S_MUL:
		return "S"
	if size >= target * B.A_MUL:
		return "A"
	if size >= target:
		return "B"
	return "C"
