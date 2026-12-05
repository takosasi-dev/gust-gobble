# 保存のテスト(§9.10・§10・FR-14): 壊れた save.json は save.broken.json に退避して新しく始まる・記録と設定とキーは読み直しても残る・
# 最大の大きさと評価の残し方・B 以上で次の面が開き、区域の最後の面が B 以上で次の区域が開く(C では開かない)。
# 本物の user://save.json は触らない(user://test_save/ を使って最後に消す)。写し元: knock-chain の tests/test_save.gd(コミット ecb5ef4)。
extends "res://tests/suite.gd"

const SaveStore := preload("res://save/save_store.gd")
const DIR := "user://test_save"
const IDS := ["1-1", "1-2", "1-3", "2-1", "2-2"]


static func clean() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	for f: String in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(DIR.path_join(f))


static func store() -> SaveStore:
	DirAccess.make_dir_recursive_absolute(DIR)
	return SaveStore.new(DIR.path_join("save.json"))


static func write(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func test_broken_save_is_moved_aside() -> bool:
	clean()
	var s := store()
	write(s.path, "{ これは json ではない")
	s.load_or_new()
	ok(s.broken, "壊れていたと分かる(タイトルに 1 行出す)")
	ok(FileAccess.file_exists(s.broken_path()), "save.broken.json ができる")
	eq(s.broken_path().get_file(), "save.broken.json", "退避の名前(共通 §3)")
	eq(FileAccess.get_file_as_string(s.broken_path()), "{ これは json ではない", "壊れた中身はそのまま退避")
	var again := store()
	again.load_or_new()
	ok(not again.broken, "新しい save.json で始まる(読み直すと壊れていない)")
	ok(again.areas_open() == 1 and again.data["stages"].is_empty() and again.setting("shake") == "full", "中身は新しい物")
	for bad: String in ['{"version": 9, "areas_open": 1, "stages": {}, "settings": {}}',
			'{"version": 1, "areas_open": 1, "stages": {}, "settings": {"shake": "very"}}',
			'{"version": 1, "areas_open": 1, "stages": {"1-1": {"grade": "Z", "best_size": 2}}, "settings": {}}',
			'{"version": 1, "areas_open": 0, "stages": {}, "settings": {}}',
			'{"version": 1, "areas_open": 1, "stages": {}, "settings": {}, "keys": {"spit": "K"}}', "[]", ""]:
		clean()
		var b := store()
		write(b.path, bad)
		b.load_or_new()
		ok(b.broken and FileAccess.file_exists(b.broken_path()), "退避する: %s" % bad)
	clean()
	return true


func test_no_file_starts_fresh_without_broken() -> bool:
	clean()
	var s := store()
	s.load_or_new()
	ok(not s.broken, "無いのは壊れていない")
	eq(s.areas_open(), 1, "区域 1 だけ開いている")
	ok(s.stage_open("1-1", IDS) and not s.stage_open("1-2", IDS) and not s.stage_open("2-1", IDS), "最初は 1-1 だけ")
	return true


func test_records_settings_keys_survive_reload() -> bool:
	clean()
	var s := store()
	s.load_or_new()
	ok(s.record_result("1-2", "B", 4.0, false)["new_best"], "初めては新記録")
	ok(not s.record_result("1-2", "C", 3.0, false)["new_best"], "小さいのは新記録でない")
	ok(s.record_result("1-2", "A", 6.0, false)["new_best"], "大きいと新記録")
	s.record_result("1-2", "C", 1.0, false)
	s.set_setting("shake", "0")
	s.set_setting("flash", false)
	s.set_setting("sfx", 0.3)
	s.set_keys({"suck": KEY_L})
	var r := store()
	r.load_or_new()
	eq(r.stage_best("1-2")["grade"], "A", "評価は上の方が残る")
	eq(float(r.stage_best("1-2")["best_size"]), 6.0, "最大の大きさが残る")
	eq(r.setting("shake"), "0", "揺れの設定が残る")
	eq(r.setting("flash"), false, "光の設定が残る")
	ok(absf(float(r.setting("sfx")) - 0.3) < 0.001, "音量が残る")
	eq(r.key_of("suck", KEY_J), KEY_L, "キーの割り当てが残る")
	eq(r.key_of("spit", KEY_K), KEY_K, "変えていない動作は初期のまま")
	ok(not r.record_result("1-2", "A", 6.0, false)["new_best"], "読み直した後も同じ大きさは新記録でない(json の数は float)")
	ok(not FileAccess.file_exists(r.path + ".tmp"), "書きかけの .tmp が残らない")
	clean()
	return true


func test_unlock_next_stage_and_area() -> bool:
	clean()
	var s := store()
	s.load_or_new()
	s.record_result("1-1", "C", 2.0, false)
	ok(not s.stage_open("1-2", IDS), "C では次の面が開かない(§9.8)")
	s.record_result("1-1", "B", 3.1, false)
	ok(s.stage_open("1-2", IDS) and not s.stage_open("1-3", IDS), "B で次の面が開く")
	s.record_result("1-2", "S", 9.0, false)
	ok(s.stage_open("1-3", IDS), "1-3 が開く")
	var r := s.record_result("1-3", "C", 2.0, true)
	ok(not r["area_opened"] and s.areas_open() == 1 and not s.stage_open("2-1", IDS), "区域の最後が C では次の区域が開かない")
	r = s.record_result("1-3", "B", 7.0, true)
	ok(r["area_opened"], "区域の最後が B 以上で次の区域が開いたと分かる")
	eq(s.areas_open(), 2, "区域 2 が開く")
	ok(s.stage_open("2-1", IDS) and not s.stage_open("2-2", IDS), "区域 2 の最初の面だけ開く")
	ok(not s.record_result("1-3", "S", 9.0, true)["area_opened"], "もう開いている区域は「開いた」にしない")
	var again := store()
	again.load_or_new()
	eq(again.areas_open(), 2, "区域の解放が残る")
	clean()
	return true
