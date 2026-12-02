extends Node
## 効果音をその場で合成して鳴らす（音声ファイルを同梱しない）。セリフ音声は audio/ の wav を鳴らす。

const RATE := 44100

var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0


func _ready() -> void:
	for name in ["light_hit", "heavy_hit", "guard", "whiff", "special", "ko", "round", "counter", "jump", "window", "warp", "parry"]:
		_streams[name] = _make(name)
	for i in 8:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)


func play(name: String) -> void:
	var s: AudioStream = _streams.get(name)
	if s == null:
		return
	var p := _player()
	p.stream = s
	p.play()


func play_voice(path: String) -> void:
	if not _streams.has(path):
		_streams[path] = load(path)
	var p := _player()
	p.stream = _streams[path]
	p.play()


func _player() -> AudioStreamPlayer:
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	return p


func _make(name: String) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(name)
	var dur := 0.1
	match name:
		"light_hit": dur = 0.08
		"heavy_hit": dur = 0.22
		"guard": dur = 0.1
		"whiff": dur = 0.06
		"special": dur = 0.35
		"ko": dur = 0.7
		"round": dur = 0.4
		"counter": dur = 0.45
		"jump": dur = 0.12
		"window": dur = 0.7
		"warp": dur = 1.2
		"parry": dur = 0.3
	var n := int(dur * RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var t := float(i) / RATE
		var noise := rng.randf() * 2.0 - 1.0
		var v := 0.0
		match name:
			"light_hit": v = noise * 0.6 * exp(-t * 40.0) + _sq(t, 220.0 - t * 900.0) * 0.3 * exp(-t * 30.0)
			"heavy_hit": v = noise * 0.7 * exp(-t * 18.0) + sin(TAU * (90.0 - t * 160.0) * t) * exp(-t * 10.0)
			"guard": v = _sq(t, 880.0) * 0.25 * exp(-t * 35.0) + _sq(t, 1320.0) * 0.15 * exp(-t * 35.0)
			"whiff": v = noise * 0.25 * sin(PI * t / 0.06)
			"special": v = _sq(t, 330.0 + t * 1200.0) * 0.25 * exp(-t * 6.0)
			"ko": v = sin(TAU * (300.0 - t * 280.0) * t) * 0.6 * exp(-t * 3.0) + noise * 0.3 * exp(-t * 8.0)
			"round": v = _sq(t, 523.0 if t < 0.12 else 784.0) * 0.25 * exp(-t * 4.0)
			"counter": v = (_sq(t, 659.0) + _sq(t, 988.0)) * 0.18 * exp(-t * 5.0)
			"jump": v = _sq(t, 300.0 + t * 2400.0) * 0.15 * exp(-t * 20.0)
			# 窓が現れる: きらきら上がっていくチャイム
			"window": v = sin(TAU * (880.0 + 600.0 * t) * t) * 0.18 * (1.0 - t / dur) * (1.0 if int(t * 20) % 2 == 0 else 0.4)
			# 窓の外へ落ちていく: 下がっていく笛の音
			"warp": v = sin(TAU * (1400.0 - 900.0 * t) * t) * 0.3 * (1.0 - t / dur)
			# 崩し: 金属的に「キィン」と鳴る
			"parry": v = (sin(TAU * 1760.0 * t) * 0.5 + _sq(t, 2640.0) * 0.15 + noise * 0.2 * exp(-t * 60.0)) * exp(-t * 9.0)
		data.encode_s16(i * 2, int(clampf(v * 0.5, -1.0, 1.0) * 32767))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.stereo = false
	s.data = data
	return s


func _sq(t: float, hz: float) -> float:
	return 1.0 if sin(TAU * hz * t) >= 0.0 else -1.0
