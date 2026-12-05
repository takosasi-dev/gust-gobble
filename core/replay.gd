# 入力の記録(data/replays/<面>.json)を、step() 1 回ごとの入力の列に広げる。テスト・--smoke・tools/record_replay.gd が使う。
# 記録の形: {"version": 1, "stage": "1-1", "seed": 1, "inputs": [[回数, "文字"], ...]}。文字は L 左・R 右・S 強く吸う・K 吐く(押した瞬間)。
# 回数は step() を呼ぶ回数(ヒットストップの間の step も 1 回に数える)。写し元: knock-chain の core/replay.gd(コミット 533c192)。
extends RefCounted

const DIR := "res://data/replays"


static func input_of(keys: String) -> Dictionary:
	return {"move": (1 if "R" in keys else 0) - (1 if "L" in keys else 0), "suck": "S" in keys, "spit": "K" in keys}


static func keys_of(input: Dictionary) -> String:
	var m := int(input["move"])
	return ("L" if m < 0 else "R" if m > 0 else "") + ("S" if input["suck"] else "") + ("K" if input.get("spit", false) else "")


static func expand(segments: Array) -> Array:
	var out: Array = []
	for seg: Array in segments:
		var one := input_of(str(seg[1]))
		for i in int(seg[0]):
			out.append(one)
	return out


## 入力の列を [[回数, "文字"], ...] に縮める。
static func compress(inputs: Array) -> Array:
	var out: Array = []
	for i: Dictionary in inputs:
		var k := keys_of(i)
		if not out.is_empty() and out[-1][1] == k:
			out[-1][0] += 1
		else:
			out.append([1, k])
	return out


## 読めなければ空の辞書。
static func load_replay(stage_id: String) -> Dictionary:
	var doc: Variant = JSON.parse_string(FileAccess.get_file_as_string(DIR.path_join(stage_id + ".json")))
	if typeof(doc) != TYPE_DICTIONARY or int(doc.get("version", 0)) != 1:
		return {}
	return doc
