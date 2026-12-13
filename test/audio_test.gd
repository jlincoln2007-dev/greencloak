extends Node
## Dev-only: plays a few SFX and reports the actual Master bus output level.

func _ready() -> void:
	print("output device: ", AudioServer.get_output_device())
	print("mix rate: ", AudioServer.get_mix_rate())
	print("streams loaded: ", SFX._streams.size(), " / ", SFX.FILES.size())
	var imported: AudioStreamWAV = SFX._load_imported("res://assets/sfx/bow_fire.wav")
	print("imported path: ", imported != null)
	var raw: AudioStreamWAV = SFX._parse_raw_wav("res://assets/sfx/bow_fire.wav")
	print("raw path: ", raw != null)

	SFX.play("bow_fire", 0.0)
	SFX.play("forest_ambient", 0.0)
	await get_tree().create_timer(0.25).timeout

	var left := AudioServer.get_bus_peak_volume_left_db(0, 0)
	var right := AudioServer.get_bus_peak_volume_right_db(0, 0)
	print("master peak dB: %.1f / %.1f" % [left, right])
	var playing := 0
	for p in SFX._pool:
		if p.playing:
			playing += 1
	print("players playing: ", playing)
	print("AUDIO %s" % ("OK" if maxf(left, right) > -60.0 else "SILENT"))
	get_tree().quit(0 if maxf(left, right) > -60.0 else 1)
