# 効果音の再生。assets/sfx/*.wav(tools/gen_sfx.py が作る)を読み、プレイヤーを順繰りに使って重ねて鳴らす。
# 同じ音を同じフレームに重ねない(共通 §4)。よく続けて鳴る音(JITTER)は鳴らすたびに音程を少し揺らす(巻き込みの音は物の大きさの音程なので揺らさない)。
# 知らない名前・読めないファイルは音なしで続ける。音量は設定の「効果音の音量」(set_volume)。
# 写し元: knock-chain の audio/sfx.gd(コミット 533c192。元は parry-duel の audio/sfx.gd)。音の名前をこのゲームの物にした。
extends Node

const B := preload("res://core/balance.gd")
const NAMES: Array = ["pull", "gobble", "bump", "scatter", "milestone", "spit", "whiff", "crash", "clang", "warn", "time_low", "end"]
const JITTER: Array = ["pull", "bump", "scatter", "crash", "clang", "spit"]  # 鳴らすたびに B.SFX_JITTER の半音を順に足す

var dir := "res://assets/sfx/"
var played := 0  # 再生を始めた回数(テストが読む)
var last_pitch := 1.0
var volume := 1.0  # 設定の効果音の音量(0〜1、FR-18)

var _streams := {}
var _voices: Array[AudioStreamPlayer] = []
var _next := 0
var _frame := -1
var _this_frame := {}
var _jitter_at := {}  # 名前 → 次に使う揺れの番号


func _ready() -> void:
	for sound_name: String in NAMES:
		var path := dir + sound_name + ".wav"
		if ResourceLoader.exists(path):
			var stream := load(path) as AudioStream
			if stream != null:
				_streams[sound_name] = stream
	for i in B.SFX_VOICES:
		var voice := AudioStreamPlayer.new()
		voice.volume_db = _db()
		add_child(voice)
		_voices.append(voice)


## 設定の音量(0〜1)。すぐ効く。0 は鳴らさない。
func set_volume(v: float) -> void:
	volume = clampf(v, 0.0, 1.0)
	for voice: AudioStreamPlayer in _voices:
		voice.volume_db = _db()


func _db() -> float:
	return B.SFX_VOLUME_DB + linear_to_db(maxf(volume, 0.0001))


## 鳴らしたら真。同じフレームにもう鳴らした音は鳴らさない。
func play(sound_name: String, semitones: int = 0) -> bool:
	var f := Engine.get_process_frames()
	if f != _frame:
		_frame = f
		_this_frame.clear()
	if _this_frame.has(sound_name) or not _streams.has(sound_name):
		return false
	_this_frame[sound_name] = true
	var voice := _voices[_next]
	_next = (_next + 1) % _voices.size()
	var st := float(semitones)
	if sound_name in JITTER:
		var k: int = _jitter_at.get(sound_name, 0)
		st += float(B.SFX_JITTER[k % B.SFX_JITTER.size()])
		_jitter_at[sound_name] = k + 1
	last_pitch = pow(2.0, st / 12.0)
	voice.stream = _streams[sound_name]
	voice.pitch_scale = last_pitch
	voice.play()
	played += 1
	return true
