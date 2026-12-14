# 効果音と曲の WAV のテスト(Phase 5): 波形の最大が割れない(-1 dBFS 未満)・効果音の長さ・画面に届く全部の event に音がある・
# よく続けて鳴る音は鳴らすたびに音程を揺らし、巻き込みの音は物の大きさの音程のまま揺らさない。音は鳴らして確かめない(窓なし)。
# 写し元: knock-chain の tests/test_sfx.gd(コミット f3b2d38)の形。
extends "res://tests/suite.gd"

const Sfx := preload("res://audio/sfx.gd")
const Bgm := preload("res://audio/bgm.gd")
const StageView := preload("res://ui/stage_view.gd")
const StageStore := preload("res://core/stage_store.gd")
const TestBgm := preload("res://tests/test_bgm.gd")
const CLIP := 29204  # -1 dBFS(32767 × 10^(-1/20))
# core が積む event の全部(§9.3)
const EVENTS := ["pull", "gobble", "bump", "scatter", "building_warn", "building_break", "spit", "spit_hit", "milestone", "time_low", "stage_end"]


## WAV の 16bit の値の絶対値の最大。
static func peak(path: String) -> int:
	var bytes := FileAccess.get_file_as_bytes(path)
	var m := 0
	var i := 12
	while i + 8 <= bytes.size():
		var id := bytes.slice(i, i + 4).get_string_from_ascii()
		var size := bytes.decode_u32(i + 4)
		if id == "data":
			for k in range(i + 8, i + 8 + size, 2):
				m = maxi(m, absi(bytes.decode_s16(k)))
			break
		i += 8 + size
	return m


func test_no_wav_clips() -> bool:
	var paths: Array = []
	for n: String in Sfx.NAMES:
		paths.append("res://assets/sfx/%s.wav" % n)
	for t: String in Bgm.TRACKS.values():
		paths.append("res://assets/bgm/%s.wav" % t)
	for p: String in paths:
		ok(FileAccess.file_exists(p), "%s がある" % p)
		var pk := peak(p)
		ok(pk > 1000 and pk < CLIP, "%s の最大 %d が割れない(-1 dBFS 未満)" % [p, pk])
	return true


func test_sfx_lengths_and_quiet_ends() -> bool:
	for n: String in Sfx.NAMES:
		var s := load("res://assets/sfx/%s.wav" % n) as AudioStreamWAV
		ok(s != null and s.get_length() > 0.05 and s.get_length() <= 1.5, "%s の長さ %.2f 秒(0.05〜1.5)" % [n, s.get_length() if s else -1.0])
	var warn := load("res://assets/sfx/warn.wav") as AudioStreamWAV
	ok(warn.get_length() <= float(preload("res://core/balance.gd").BREAK_WARN_TICKS) / 120.0, "揺れの音は割れるまで(0.4 秒)に収まる")
	return true


func test_every_event_has_a_sound() -> bool:
	var cat: Dictionary = StageStore.load_catalog()["catalog"]
	for t: String in EVENTS:
		var e := {"type": t, "id": 1, "kind": "can", "target": "water_truck"}
		var snd := StageView.sound_of(e, cat)
		ok(not snd.is_empty() and snd[0] in Sfx.NAMES, "%s に音がある: %s" % [t, snd])
	eq(StageView.sound_of({"type": "spit", "kind": ""}, cat)[0], "whiff", "空振り")
	eq(StageView.sound_of({"type": "spit_hit", "target": "building"}, cat)[0], "crash", "建物に当たると割れる音")
	eq(StageView.sound_of({"type": "spit_hit", "target": "windbreak"}, cat)[0], "clang", "邪魔物に当たると金属の音")
	var small: int = StageView.sound_of({"type": "gobble", "kind": "can"}, cat)[1]
	var big: int = StageView.sound_of({"type": "gobble", "kind": "vending"}, cat)[1]
	ok(small > big, "小さい物ほど高い")
	return true


func test_jitter_varies_pitch_but_not_gobble() -> bool:
	var s := Sfx.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(s)
	var pitches := {}
	for i in 4:
		s._this_frame.clear()  # 別のフレームとして鳴らす
		s.play("pull")
		pitches[snappedf(s.last_pitch, 0.0001)] = true
	ok(pitches.size() >= 3, "吸い始めの音は鳴らすたびに音程が揺れる: %s" % [pitches.keys()])
	for i in 4:
		s._this_frame.clear()
		s.play("gobble", 2)
		ok(absf(s.last_pitch - pow(2.0, 2.0 / 12.0)) < 0.0001, "巻き込みの音は物の大きさの音程のまま揺らさない")
	s.free()
	return true
