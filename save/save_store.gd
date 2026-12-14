# 記録と設定の保存(§9.10・共通 §3): user://save.json。先頭に version。読めない・形が違う時は save.broken.json に退避して新しく始める(§10)。
# 面ごとの評価と最大の大きさ・区域の解放(FR-14: B 以上で次の面、区域の最後の面が B 以上で次の区域)・設定(効果音と曲の音量・揺れ・光)・キーの割り当てを持つ。
# 書く時は .tmp に書いてから置き換える。場所は引数で変えられる(テストと --smoke は別の場所)。写し元: knock-chain の save/save_store.gd(コミット ecb5ef4)。
extends RefCounted

const VERSION := 1
const SHAKES := ["0", "half", "full"]
const RANK := {"C": 0, "B": 1, "A": 2, "S": 3}

var path: String
var data: Dictionary = {}
var broken := false  # 読めなかったので退避して新しく始めた(タイトルに 1 行出す)


func _init(save_path: String = "user://save.json") -> void:
	path = save_path


static func fresh() -> Dictionary:
	return {"version": VERSION, "areas_open": 1, "stages": {}, "settings": {"sfx": 0.8, "bgm": 0.8, "shake": "full", "flash": true}, "keys": {}}


func broken_path() -> String:
	return path.get_base_dir().path_join("save.broken.json")


## 読む。無ければ新しく、読めなければ退避して新しく始めて書く。
func load_or_new() -> void:
	broken = false
	if not FileAccess.file_exists(path):
		data = fresh()
		return
	var json := JSON.new()  # parse_string と違い、読めない時にエラーを印字しない
	var doc: Variant = json.data if json.parse(FileAccess.get_file_as_string(path)) == OK else null
	if not valid(doc):
		var dst := broken_path()
		if FileAccess.file_exists(dst):
			DirAccess.remove_absolute(dst)
		DirAccess.rename_absolute(path, dst)
		broken = true
		data = fresh()
		save()
		return
	data = doc
	for k: String in fresh()["settings"]:  # 足りない設定は既定で埋める(版を上げずに設定を足した時のため)
		if not data["settings"].has(k):
			data["settings"][k] = fresh()["settings"][k]
	if not data.has("keys"):
		data["keys"] = {}


static func _num(v: Variant) -> bool:
	return typeof(v) in [TYPE_INT, TYPE_FLOAT]


## 形を見る(版・区域の数・面の記録・設定とキーの型)。
static func valid(doc: Variant) -> bool:
	if typeof(doc) != TYPE_DICTIONARY or not _num(doc.get("version")) or int(doc["version"]) != VERSION:
		return false
	if not _num(doc.get("areas_open")) or int(doc["areas_open"]) < 1:
		return false
	if typeof(doc.get("stages")) != TYPE_DICTIONARY or typeof(doc.get("settings")) != TYPE_DICTIONARY:
		return false
	for id: String in doc["stages"]:
		var r: Variant = doc["stages"][id]
		if typeof(r) != TYPE_DICTIONARY or not RANK.has(r.get("grade")) or not _num(r.get("best_size")) or float(r["best_size"]) < 0.0:
			return false
	var s: Dictionary = doc["settings"]
	for k: String in ["sfx", "bgm"]:  # 効果音の音量・曲の音量(0.4.0 までの保存に bgm は無い。無ければ load_or_new が既定で埋める)
		if s.has(k) and not _num(s[k]):
			return false
	if s.has("shake") and not str(s["shake"]) in SHAKES:
		return false
	if s.has("flash") and typeof(s["flash"]) != TYPE_BOOL:
		return false
	if doc.has("keys"):
		if typeof(doc["keys"]) != TYPE_DICTIONARY:
			return false
		for a: String in doc["keys"]:
			if not _num(doc["keys"][a]):
				return false
	return true


## 書く。.tmp に書いてから置き換える(書いている途中で落ちても前の保存が残る)。書けたら真。
func save() -> bool:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_warning("保存を書けない: %s" % tmp)
		return false
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	return DirAccess.rename_absolute(tmp, path) == OK


func setting(key: String) -> Variant:
	return data["settings"][key]


func set_setting(key: String, value: Variant) -> void:
	data["settings"][key] = value
	save()


## キーの割り当て(動作 → physical_keycode)。無い動作は初期の割り当て。
func key_of(action: String, default_key: int) -> int:
	return int(data["keys"].get(action, default_key))


func set_keys(keys: Dictionary) -> void:
	data["keys"] = keys
	save()


func stage_best(id: String) -> Dictionary:
	return data["stages"].get(id, {})


func areas_open() -> int:
	return int(data["areas_open"])


static func cleared(grade: String) -> bool:
	return RANK.get(grade, 0) >= RANK["B"]


## 面 id が遊べるか。ids は全部の面の id(区域と面の順)。区域が開いていて、区域の最初の面か、同じ区域の 1 つ前の面が B 以上。
func stage_open(id: String, ids: Array) -> bool:
	var area := int(id.split("-")[0])
	if area > areas_open():
		return false
	var i := ids.find(id)
	if i <= 0 or int(ids[i - 1].split("-")[0]) != area:
		return true
	return cleared(stage_best(ids[i - 1]).get("grade", "C"))


## 面を終えた結果を記録して書く。最大の大きさは大きい方、評価は上の方を残す。last_in_area(区域の最後の面で、次の区域がある。main が決める)が B 以上なら次の区域を開く。
## {new_best: 最大の大きさを伸ばした, area_opened: 次の区域が開いた}。
func record_result(id: String, grade: String, size: float, last_in_area: bool) -> Dictionary:
	var old := stage_best(id)
	var new_best := old.is_empty() or size > float(old["best_size"])
	var best_grade: String = grade if old.is_empty() or RANK[grade] > RANK[old["grade"]] else old["grade"]
	data["stages"][id] = {"grade": best_grade, "best_size": maxf(size, float(old.get("best_size", 0.0)))}
	var was := areas_open()
	if last_in_area and cleared(grade):
		data["areas_open"] = maxi(was, int(id.split("-")[0]) + 1)
	save()
	return {"new_best": new_best, "area_opened": areas_open() > was}
