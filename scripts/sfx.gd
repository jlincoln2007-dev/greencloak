extends Node
## Lightweight one-shot SFX player + ambient bed.
## Loads PCM WAVs at runtime (no editor import step required).

const FILES := {
	"bow_fire": "res://assets/sfx/bow_fire.wav",
	"knife_throw": "res://assets/sfx/knife_throw.wav",
	"atlatl_fire": "res://assets/sfx/atlatl_fire.wav",
	"hit": "res://assets/sfx/hit.wav",
	"player_hurt": "res://assets/sfx/player_hurt.wav",
	"enemy_death": "res://assets/sfx/enemy_death.wav",
	"reload": "res://assets/sfx/reload.wav",
	"cover": "res://assets/sfx/cover.wav",
	"intro": "res://assets/sfx/intro.wav",
	"victory": "res://assets/sfx/victory.wav",
	"defeat": "res://assets/sfx/defeat.wav",
	"pickup": "res://assets/sfx/pickup.wav",
	"forest_ambient": "res://assets/sfx/forest_ambient.wav",
}

var _streams: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []
var _ambient: AudioStreamPlayer


func _ready() -> void:
	for id in FILES.keys():
		var stream := _load_wav(FILES[id])
		if stream:
			_streams[id] = stream
	for i in 10:
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_pool.append(p)
	_ambient = AudioStreamPlayer.new()
	_ambient.bus = "Master"
	_ambient.volume_db = -16.0
	add_child(_ambient)


func play(id: String, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	if not _streams.has(id):
		return
	var player := _claim()
	player.stream = _streams[id]
	player.volume_db = volume_db
	player.pitch_scale = clampf(pitch, 0.7, 1.4)
	player.play()


func play_varied(id: String, volume_db: float = 0.0) -> void:
	play(id, volume_db, randf_range(0.92, 1.08))


func start_ambient() -> void:
	if not _streams.has("forest_ambient"):
		return
	_ambient.stream = _streams["forest_ambient"]
	_ambient.volume_db = -16.0
	if not _ambient.playing:
		_ambient.play()
	if not _ambient.finished.is_connected(_on_ambient_finished):
		_ambient.finished.connect(_on_ambient_finished)


func stop_ambient() -> void:
	if _ambient.finished.is_connected(_on_ambient_finished):
		_ambient.finished.disconnect(_on_ambient_finished)
	_ambient.stop()


func _on_ambient_finished() -> void:
	_ambient.play()


func _claim() -> AudioStreamPlayer:
	for p in _pool:
		if not p.playing:
			return p
	return _pool[0]


func _load_wav(path: String) -> AudioStreamWAV:
	# Prefer the imported audio resource: it ships in every default export.
	var imported := _load_imported(path)
	if imported:
		return imported
	# Fall back to parsing the raw PCM file (works when running from source).
	var stream := _parse_raw_wav(path)
	if stream:
		return stream
	push_warning("SFX missing: %s" % path)
	return null


func _load_imported(path: String) -> AudioStreamWAV:
	if not ResourceLoader.exists(path):
		return null
	var imported = load(path)
	if imported is AudioStreamWAV:
		return imported
	return null


func _parse_raw_wav(path: String) -> AudioStreamWAV:
	var bytes := FileAccess.get_file_as_bytes(path)
	if bytes.is_empty():
		return null
	# Minimal RIFF/WAVE PCM parser for our generated mono 16-bit files.
	if bytes.size() < 44:
		return null
	if bytes.slice(0, 4).get_string_from_ascii() != "RIFF":
		return null
	var offset := 12
	var data_offset := -1
	var data_size := 0
	var sample_rate := 22050
	while offset + 8 <= bytes.size():
		var chunk_id := bytes.slice(offset, offset + 4).get_string_from_ascii()
		var chunk_size := bytes.decode_u32(offset + 4)
		var chunk_data := offset + 8
		if chunk_id == "fmt ":
			var audio_format := bytes.decode_u16(chunk_data)
			var channels := bytes.decode_u16(chunk_data + 2)
			sample_rate = bytes.decode_u32(chunk_data + 4)
			var bits := bytes.decode_u16(chunk_data + 14)
			# Only plain mono 16-bit PCM; anything else goes through the importer.
			if audio_format != 1 or channels != 1 or bits != 16:
				return null
		elif chunk_id == "data":
			data_offset = chunk_data
			data_size = chunk_size
			break
		offset = chunk_data + chunk_size
		if chunk_size % 2 == 1:
			offset += 1
	if data_offset < 0:
		return null
	var pcm := bytes.slice(data_offset, data_offset + data_size)
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = sample_rate
	stream.stereo = false
	stream.data = pcm
	return stream
