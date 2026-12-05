extends SceneTree
## Run: godot --headless --path . --script res://tools/test_wave_data.gd
const WaveData = preload("res://scripts/wave_data.gd")

func _initialize() -> void:
	var problems: Array[String] = []
	if WaveData.stage_count() != 6:
		problems.append("Campaign must contain six stages.")
	for stage in range(1, WaveData.stage_count() + 1):
		var level: Dictionary = WaveData.get_stage(stage)
		var waves: Array = level["waves"]
		if waves.size() != 3:
			problems.append("Stage %d must have three waves." % stage)
		if int(level["boss"]) < 1 or int(level["boss"]) > 3:
			problems.append("Invalid boss kind in stage %d." % stage)
		for wave in waves:
			if float(wave["seconds"]) <= 0.0 or float(wave["interval"]) <= 0.0:
				problems.append("Invalid wave timing in stage %d." % stage)
			if wave["kinds"].is_empty():
				problems.append("Empty enemies in stage %d." % stage)
	for n in range(1, 121):
		var wave: Dictionary = WaveData.endless_wave(n)
		if float(wave["seconds"]) <= 0.0 or float(wave["interval"]) < 0.50:
			problems.append("Invalid endless wave %d timing." % n)
		if int(wave["difficulty"]) < 1 or int(wave["difficulty"]) > 12:
			problems.append("Invalid endless wave difficulty at %d." % n)
	if problems.is_empty():
		print("PASS: 6 campaign stages, 18 waves, 120 endless waves validated.")
		quit(0)
	else:
		for error_message in problems:
			push_error(error_message)
		quit(1)
