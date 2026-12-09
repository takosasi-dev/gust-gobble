# BGM の再生: 区域ごとの曲(assets/bgm/<名前>.wav、tools/gen_bgm.py が作る)を読み、頭から尻までを繰り返す設定にして鳴らす。
# play(区域) で入れ替え、stop で止める。同じ曲を頼まれたら頭から始め直さない。音量は設定の「音量」(効果音と同じ値、FR-18)。0 は鳴らさない。
# 読めない曲は鳴らさずに続ける(loaded に数えない。テストと --smoke が 4 曲とも読めたかを見る)。写し元: parry-duel の audio/bgm.gd(コミット df8197f)の形。
extends Node

const B := preload("res://core/balance.gd")
const TRACKS := {1: "park", 2: "town", 3: "harbor", 4: "city"}  # 区域 → 曲(tools/gen_bgm.py の TRACKS と同じ)

var dir := "res://assets/bgm/"
var volume := 1.0  # 0〜1
var current := ""  # 鳴らしている(か、音量 0 で待っている)曲。"" は無し
var started := 0  # 頭から始めた回数(テストが読む)
var loaded := 0  # 読めた曲の数
var streams := {}  # 曲 → AudioStreamWAV
var player := AudioStreamPlayer.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for track: String in TRACKS.values():
		var path := dir + track + ".wav"
		var s: AudioStreamWAV = load(path) as AudioStreamWAV if ResourceLoader.exists(path) else null
		if s == null:
			continue
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD  # 曲は 1 周ぴったりの長さ。読んだ後に付ける(取り込みの設定に頼らない)
		s.loop_begin = 0
		s.loop_end = int(round(s.get_length() * s.mix_rate))
		streams[track] = s
		loaded += 1
	add_child(player)
	set_volume(volume)


## 区域の曲を鳴らす。同じ曲なら何もしない。
func play(area: int) -> void:
	var track: String = TRACKS.get(area, "")
	if track == current:
		return
	current = track
	player.stop()
	_start()


func stop() -> void:
	current = ""
	player.stop()


func set_volume(v: float) -> void:
	volume = clampf(v, 0.0, 1.0)
	player.volume_db = B.BGM_VOLUME_DB + linear_to_db(maxf(volume, 0.0001))
	if volume <= 0.0:
		player.stop()
	else:
		_start()


func _start() -> void:
	if current == "" or volume <= 0.0 or not streams.has(current) or player.playing:
		return
	player.stream = streams[current]
	player.play()
	started += 1
