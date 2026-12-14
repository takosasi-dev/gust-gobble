# BGM の再生: タイトルとメニューの曲(区域 0)と区域ごとの曲(assets/bgm/<名前>.wav、tools/gen_bgm.py が作る)を読み、頭から尻までを繰り返す設定にして鳴らす。
# play(区域) で入れ替え、stop で止める。同じ曲を頼まれたら頭から始め直さない(メニューの画面を移っても頭に戻らない)。鳴らすのは母線 Bgm で、設定の「曲の音量」は母線に掛ける
# (0 は母線を消音。曲は止めないので、音量を戻しても頭に戻らない)。読めない曲は鳴らさずに続ける(loaded に数えない)。
# 写し元: parry-duel の audio/bgm.gd(コミット df8197f)の形。母線は parry-storm の audio/bgm.gd(コミット 6422803)の bus() を写した。
extends Node

const B := preload("res://core/balance.gd")
const MENU := 0  # タイトル・区域選択・タイトルから開いた設定(Phase 5 の決定 2)
const TRACKS := {MENU: "title", 1: "park", 2: "town", 3: "harbor", 4: "city"}  # 区域 → 曲(tools/gen_bgm.py の TRACKS と同じ)
const BUS := "Bgm"

var dir := "res://assets/bgm/"
var volume := 1.0  # 0〜1(設定の「曲の音量」)
var current := ""  # 鳴らしている曲。"" は無し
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
	bus(BUS)
	player.bus = BUS
	player.volume_db = B.BGM_VOLUME_DB
	add_child(player)
	set_volume(volume)


## 区域の曲(MENU はタイトルとメニューの曲)を鳴らす。同じ曲なら何もしない。
func play(area: int) -> void:
	var track: String = TRACKS.get(area, "")
	if track == current:
		return
	current = track
	player.stop()
	if streams.has(track):
		player.stream = streams[track]
		player.play()
		started += 1


func stop() -> void:
	current = ""
	player.stop()


## 曲の音量(0〜1)を母線 Bgm に掛ける。0 は消音(曲は止めない)。
func set_volume(v: float) -> void:
	volume = clampf(v, 0.0, 1.0)
	var i := bus(BUS)
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(volume, 0.0001)))
	AudioServer.set_bus_mute(i, volume <= 0.0)


## 母線 bus_name が無ければ作って Master へ送る。母線の番号を返す。
static func bus(bus_name: String) -> int:
	var i := AudioServer.get_bus_index(bus_name)
	if i < 0:
		AudioServer.add_bus()
		i = AudioServer.get_bus_count() - 1
		AudioServer.set_bus_name(i, bus_name)
		AudioServer.set_bus_send(i, "Master")
	return i
