extends Node
## Lightweight audio manager. All sounds are procedurally generated WAVs in
## res://assets/audio (see tools/gen_audio.py). Uses small voice pools so the
## number of active players stays bounded.

const AUDIO_DIR := "res://assets/audio/"
const POOL_3D := 24
const POOL_UI := 6

var _cache := {}
var _pool3d: Array[AudioStreamPlayer3D] = []
var _pool_ui: Array[AudioStreamPlayer] = []
var _i3d := 0
var _iui := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in POOL_UI:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool_ui.append(p)

func get_stream(sound_name: String, loop := false) -> AudioStream:
	var key := sound_name + ("#loop" if loop else "")
	if _cache.has(key):
		return _cache[key]
	var path := AUDIO_DIR + sound_name + ".wav"
	if not ResourceLoader.exists(path):
		push_warning("Missing sound: " + path)
		return null
	var s: AudioStreamWAV = load(path)
	if loop:
		s = s.duplicate()
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = s.data.size() / 2
	_cache[key] = s
	return s

func _ensure_3d_pool() -> void:
	# 3D players must live inside the current scene's world to be heard.
	_pool3d = _pool3d.filter(func(p): return is_instance_valid(p))
	if _pool3d.size() >= POOL_3D:
		return
	var root := get_tree().current_scene
	if root == null:
		return
	while _pool3d.size() < POOL_3D:
		var p := AudioStreamPlayer3D.new()
		p.unit_size = 6.0
		p.max_distance = 60.0
		p.attenuation_filter_cutoff_hz = 6000.0
		root.add_child(p)
		_pool3d.append(p)

func play_at(sound_name: String, pos: Vector3, volume_db := 0.0, pitch_var := 0.08) -> void:
	var s := get_stream(sound_name)
	if s == null:
		return
	_ensure_3d_pool()
	if _pool3d.is_empty():
		return
	var p := _pool3d[_i3d % _pool3d.size()]
	_i3d += 1
	p.stop()
	p.stream = s
	p.global_position = pos
	p.volume_db = volume_db
	p.pitch_scale = 1.0 + randf_range(-pitch_var, pitch_var)
	p.play()

func play_ui(sound_name: String, volume_db := 0.0) -> void:
	var s := get_stream(sound_name)
	if s == null:
		return
	var p := _pool_ui[_iui % _pool_ui.size()]
	_iui += 1
	p.stream = s
	p.volume_db = volume_db
	p.play()

## Creates a looping 3D emitter attached to `parent` (ambience, alarm, siren).
func make_loop(sound_name: String, parent: Node3D, volume_db := 0.0, unit_size := 6.0) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.stream = get_stream(sound_name, true)
	p.volume_db = volume_db
	p.unit_size = unit_size
	p.max_distance = 80.0
	parent.add_child(p)
	p.play()
	return p

func make_loop_2d(sound_name: String, parent: Node, volume_db := 0.0) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = get_stream(sound_name, true)
	p.volume_db = volume_db
	parent.add_child(p)
	p.play()
	return p
