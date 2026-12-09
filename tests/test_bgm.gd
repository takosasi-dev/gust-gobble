# BGM(Phase 4): 区域ごとの 4 曲が読めて繰り返しになっている・長さ・繰り返しの継ぎ目(頭と尻が 0 近く、Godot で回った後が頭から鳴らした物と同じ)・
# 再生の決まり(区域で曲を選ぶ・同じ曲で始め直さない・音量 0 で鳴らさない・設定の音量が効く)・面に入ると鳴り、区域選択で止まる。
# 窓なしで音は出ないので、鳴ったかは AudioStreamPlayer.playing と Bgm.started で見る。写し元: parry-duel の tests/test_bgm.gd(コミット df8197f)の形。
extends "res://tests/suite.gd"

const BgmScript := preload("res://audio/bgm.gd")
const T := preload("res://tests/test_screens.gd")
const NAMES := ["park", "town", "harbor", "city"]


func _fresh() -> Node:
	var b: Node = BgmScript.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(b)
	return b


## WAV の data の 16bit の値(ヘッダーを飛ばす)。
static func samples(track: String) -> PackedInt32Array:
	var bytes := FileAccess.get_file_as_bytes("res://assets/bgm/%s.wav" % track)
	var out := PackedInt32Array()
	var i := 12
	while i + 8 <= bytes.size():
		var id := bytes.slice(i, i + 4).get_string_from_ascii()
		var size := bytes.decode_u32(i + 4)
		if id == "data":
			for k in range(i + 8, i + 8 + size, 2):
				out.append(bytes.decode_s16(k))
			break
		i += 8 + size
	return out


func test_four_tracks_load_and_loop() -> bool:
	var b := _fresh()
	eq(BgmScript.TRACKS.values(), NAMES, "区域 1〜4 の曲(tools/gen_bgm.py の TRACKS と同じ)")
	eq(b.loaded, 4, "4 曲とも読めた(無ければ python tools/gd.py test が作る)")
	for track: String in NAMES:
		var s: AudioStreamWAV = b.streams.get(track)
		if s == null:
			continue
		eq(s.loop_mode, AudioStreamWAV.LOOP_FORWARD, track + ": 繰り返す")
		eq(s.loop_begin, 0, track + ": 頭から")
		var sec := s.get_length()
		ok(sec >= 20.0 and sec <= 40.0, "%s: 1 周 %.2f 秒(20〜40 秒)" % [track, sec])
		eq(s.loop_end, int(round(sec * s.mix_rate)), track + ": 尻まで鳴らしてから頭へ")
	b.free()
	return true


func test_seam_is_near_zero_and_continuous() -> bool:
	# 頭と尻の振幅が 0 近く(継ぎ目で音が切れてプツッとしない)。0 へ寄せる坂(tools/gen_bgm.py の EDGE)があり、端の 3 点も小さい
	for track: String in NAMES:
		var d := samples(track)
		ok(d.size() > 22050 * 20, track + ": 読めた")
		if d.size() < 1000:
			continue
		ok(absi(d[0]) <= 64 and absi(d[-1]) <= 64, "%s: 頭 %d と尻 %d が 0 近く" % [track, d[0], d[-1]])
		var edge := 0
		for k in 3:
			edge = maxi(edge, maxi(absi(d[k]), absi(d[d.size() - 1 - k])))
		ok(edge <= 400, "%s: 頭と尻の 3 点の最大 %d が小さい" % [track, edge])
	return true


func test_loop_through_godot_playback() -> bool:
	# Godot の再生で尻の 50 ms から頭へ回った後が、頭から鳴らした物と同じ(隙間やずれが無い)
	var b := _fresh()
	for track: String in NAMES:
		var s: AudioStreamWAV = b.streams.get(track)
		if s == null:
			continue
		var half := int(AudioServer.get_mix_rate()) / 20  # mix_audio は再生の速さ(AudioServer)で出す
		var tail := s.instantiate_playback()
		tail.start(s.get_length() - 0.05)
		var a := tail.mix_audio(1.0, half * 2)
		var head := s.instantiate_playback()
		head.start(0.0)
		var h := head.mix_audio(1.0, half)
		if a.size() != half * 2 or h.size() != half:
			ok(false, track + ": 取り出せない")
			continue
		var best := INF
		for shift in range(-3, 4):
			var worst := 0.0
			for k in range(8, half - 4):
				worst = maxf(worst, absf(a[half + shift + k].x - h[k].x))
			best = minf(best, worst)
		ok(best < 0.02, "%s: 尻から回った後が頭から鳴らした物と違う(差 %f)" % [track, best])
	b.free()
	return true


func test_play_rules_and_volume() -> bool:
	var b := _fresh()
	b.play(2)
	eq(b.current, "town", "区域 2 は住宅街の曲")
	ok(b.player.playing, "鳴る")
	b.play(2)
	eq(b.started, 1, "同じ曲で始め直さない")
	b.play(4)
	eq([b.current, b.started], ["city", 2], "区域が変わると入れ替える")
	b.set_volume(0.0)
	ok(not b.player.playing, "音量 0 で止まる")
	b.set_volume(0.5)
	ok(b.player.playing, "音量を戻すと鳴る")
	ok(absf(b.player.volume_db - (preload("res://core/balance.gd").BGM_VOLUME_DB + linear_to_db(0.5))) < 0.01, "音量が効く")
	b.stop()
	ok(not b.player.playing and b.current == "", "止める")
	b.free()
	return true


func test_stage_plays_area_track_and_menus_stop() -> bool:
	var m := T.make_main()
	m.play("1-1")
	eq(m.bgm.current, "park", "1-1 で公園の曲")
	ok(m.bgm.player.playing, "鳴っている")
	m.show_settings("title")
	m.store.set_setting("sfx", 0.3)
	m._on_setting_changed("sfx", 0.3)
	ok(absf(m.bgm.volume - 0.3) < 0.001, "設定の音量が曲にもすぐ効く")
	m.show_areas("1-1")
	eq(m.bgm.current, "", "区域選択では止める")
	m.free()
	return true
