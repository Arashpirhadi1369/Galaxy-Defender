extends SceneTree
## Non-destructive smoke test: UI/launch countdown. Does not mutate pilot save files.
const MAIN = preload("res://scenes/main.tscn")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var game = MAIN.instantiate()
	root.add_child(game)
	await process_frame
	if game.ui == null or not game.ui.has_method("show_about"):
		push_error("PHASE8 FAIL: missing final UI")
		quit(1)
		return
	var before_score: int = game.score
	var before_time: float = game.pending_time
	game._begin_countdown(2.0)
	game._tick(0.8)
	if game.resume_countdown <= 0.0 or game.score != before_score or game.pending_time != before_time:
		push_error("PHASE8 FAIL: countdown did not freeze gameplay")
		quit(1)
		return
	game._tick(1.3)
	if game.resume_countdown > 0.0:
		push_error("PHASE8 FAIL: countdown did not finish")
		quit(1)
		return
	game.ui.show_about()
	if game.ui.overlay == null:
		push_error("PHASE8 FAIL: About panel did not open")
		quit(1)
		return
	print("PHASE8 PASS: countdown freezes state and About view opens")
	quit(0)
