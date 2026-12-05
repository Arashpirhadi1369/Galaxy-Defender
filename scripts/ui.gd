extends CanvasLayer
## Mobile-friendly screens and HUD. All controls are native Godot UI components.
signal play_requested
signal endless_requested
signal stage_select_requested
signal stage_requested(stage_number: int)
signal pause_requested
signal resume_requested
signal restart_requested
signal home_requested
signal settings_requested
signal settings_back_requested
signal howto_requested
signal practice_menu_requested
signal practice_requested(boss_number: int)
signal setting_changed(key: String, value: Variant)
signal hangar_requested
signal ship_requested(ship_id: String)
signal upgrades_requested
signal upgrade_requested(upgrade_id: String)
signal achievements_requested
signal statistics_requested
signal about_requested

const LOGO = preload("res://assets/art/title.png")
const Progression = preload("res://scripts/progression.gd")
const W = 480.0
const BOSS_NAMES = ["THE SENTINEL", "VOID MANTIS", "NOVA CORE"]
const STAGE_NAMES = ["FRONTIER", "SHATTERED BELT", "IRON NEBULA", "RIFT PASSAGE", "BLACK SPIRAL", "FINAL HORIZON"]
const H = 800.0
const CYAN = Color("#75eaff")
const GOLD = Color("#ffda91")
const TEXT = Color("#f4fbff")
const MUTED = Color("#b1c8df")
const PANEL = Color("#0c1731")
const BUTTON = Color("#154c73")
var overlay: Control
var hud: Control
var score_label: Label
var best_label: Label
var wave_label: Label
var hp_label: Label
var weapon_label: Label
var status_label: Label
var fps_label: Label
var perf_label: Label
var wave_fill: ColorRect
var boss_meter: ProgressBar
var boss_name: Label
var alert_label: Label
var alert_timer: float = 0.0
var countdown_label: Label

func _ready() -> void:
	_build_hud()

func _process(delta: float) -> void:
	if alert_timer > 0.0:
		alert_timer -= delta
		if alert_timer <= 0.0 and is_instance_valid(alert_label):
			alert_label.visible = false

func _make_label(value: String, font_size: int, color: Color = TEXT, centered: bool = true) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if centered else HORIZONTAL_ALIGNMENT_LEFT
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

func _style(color: Color, radius: int = 12) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	box.border_color = Color("#497591")
	box.shadow_color = Color(.01, .02, .08, .38)
	box.shadow_size = 4
	box.set_border_width_all(1)
	box.content_margin_left = 10.0
	box.content_margin_right = 10.0
	box.content_margin_top = 8.0
	box.content_margin_bottom = 8.0
	return box

func _button(value: String, callback: Callable, emphasize: bool = false) -> Button:
	var b := Button.new()
	b.text = value
	b.custom_minimum_size = Vector2(0, 51)
	b.add_theme_font_size_override("font_size", 18)
	b.add_theme_color_override("font_color", TEXT)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_stylebox_override("normal", _style(Color("#1686a8") if emphasize else BUTTON))
	b.add_theme_stylebox_override("hover", _style(Color("#28aeca") if emphasize else Color("#286d98")))
	b.add_theme_stylebox_override("pressed", _style(Color("#0f6080")))
	b.add_theme_stylebox_override("disabled", _style(Color("#253044")))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.pressed.connect(callback)
	return b

func _compact_button(value: String, callback: Callable, emphasize: bool = false) -> Button:
	var b := _button(value, callback, emphasize)
	b.custom_minimum_size = Vector2(0, 44)
	return b

func _adjust_slider(slider: HSlider, direction: int) -> void:
	slider.value = clampf(slider.value + slider.step * float(direction), slider.min_value, slider.max_value)

func _touch_slider(parent: VBoxContainer, minimum: float, maximum: float, step_value: float, initial: float) -> HSlider:
	# The slider track is draggable on Android (with mouse-from-touch emulation).
	# Large +/- buttons also work if the user's swipe is intercepted by scrolling.
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 9)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(row)
	var slider := HSlider.new()
	slider.min_value = minimum
	slider.max_value = maximum
	slider.step = step_value
	slider.value = initial
	slider.custom_minimum_size = Vector2(0, 48)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.mouse_filter = Control.MOUSE_FILTER_STOP
	var minus := _compact_button("-", Callable(self, "_adjust_slider").bind(slider, -1))
	minus.custom_minimum_size = Vector2(44, 48)
	row.add_child(minus)
	row.add_child(slider)
	var plus := _compact_button("+", Callable(self, "_adjust_slider").bind(slider, 1))
	plus.custom_minimum_size = Vector2(44, 48)
	row.add_child(plus)
	return slider

func _build_hud() -> void:
	hud = Control.new()
	hud.size = Vector2(W, H)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hud)
	var band := ColorRect.new()
	band.position = Vector2.ZERO
	band.size = Vector2(W, 78)
	band.color = Color(0.02, 0.06, 0.15, 0.9)
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(band)
	var progress_bg := ColorRect.new()
	progress_bg.position = Vector2(0, 76)
	progress_bg.size = Vector2(W, 4)
	progress_bg.color = Color("#1a3752")
	progress_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(progress_bg)
	wave_fill = ColorRect.new()
	wave_fill.position = Vector2(0, 76)
	wave_fill.size = Vector2(0, 4)
	wave_fill.color = CYAN
	wave_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(wave_fill)
	score_label = _hud_text(Vector2(12, 8), Vector2(145, 34), "000000", 24)
	best_label = _hud_text(Vector2(320, 8), Vector2(105, 34), "BEST 0", 16)
	wave_label = _hud_text(Vector2(162, 8), Vector2(158, 30), "STAGE 1", 16)
	hp_label = _hud_text(Vector2(170, 40), Vector2(152, 30), "HP 3", 15)
	weapon_label = _hud_text(Vector2(12, 44), Vector2(150, 27), "BLASTER", 13)
	status_label = _hud_text(Vector2(314, 43), Vector2(120, 25), "", 12)
	var pause := _button("II", func(): pause_requested.emit())
	pause.position = Vector2(432, 10)
	pause.size = Vector2(38, 42)
	pause.custom_minimum_size = Vector2(38, 42)
	pause.add_theme_font_size_override("font_size", 15)
	hud.add_child(pause)
	best_label.size = Vector2(108, 33)
	boss_name = _hud_text(Vector2(85, 88), Vector2(310, 23), "BOSS", 13)
	boss_meter = ProgressBar.new()
	boss_meter.position = Vector2(85, 110)
	boss_meter.size = Vector2(310, 12)
	boss_meter.max_value = 100.0
	boss_meter.show_percentage = false
	boss_meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(boss_meter)
	alert_label = _hud_text(Vector2(25, 200), Vector2(430, 65), "", 23)
	alert_label.add_theme_color_override("font_color", Color("#ffdf8a"))
	countdown_label = _hud_text(Vector2(75, 326), Vector2(330, 135), "", 78)
	countdown_label.add_theme_color_override("font_color", GOLD)
	countdown_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.85))
	countdown_label.add_theme_constant_override("shadow_offset_x", 3)
	countdown_label.add_theme_constant_override("shadow_offset_y", 4)
	countdown_label.visible = false
	fps_label = _hud_text(Vector2(405, 755), Vector2(70, 25), "", 12)
	perf_label = _hud_text(Vector2(6, 757), Vector2(380, 26), "", 11)
	perf_label.add_theme_color_override("font_color", Color("#d2eaff"))
	perf_label.visible = false
	boss_name.visible = false
	boss_meter.visible = false
	alert_label.visible = false
	fps_label.visible = false
	hud.visible = false

func _hud_text(pos: Vector2, dims: Vector2, value: String, font_size: int) -> Label:
	var label := _make_label(value, font_size)
	label.position = pos
	label.size = dims
	hud.add_child(label)
	return label

func _clear_overlay() -> void:
	if is_instance_valid(overlay):
		remove_child(overlay)
		overlay.queue_free()
	overlay = null

func _panel(title: String, subtitle: String, y: float = 173.0, height: float = 475.0) -> VBoxContainer:
	_clear_overlay()
	overlay = Control.new()
	overlay.size = Vector2(W, H)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(overlay)
	var shade := ColorRect.new()
	shade.color = Color(0.015, 0.025, 0.075, 0.91)
	shade.size = Vector2(W, H)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.add_child(shade)
	var panel := PanelContainer.new()
	panel.position = Vector2(29, y)
	panel.size = Vector2(422, height)
	panel.add_theme_stylebox_override("panel", _style(PANEL, 18))
	overlay.add_child(panel)
	var padding := MarginContainer.new()
	padding.add_theme_constant_override("margin_left", 19)
	padding.add_theme_constant_override("margin_right", 19)
	padding.add_theme_constant_override("margin_top", 15)
	padding.add_theme_constant_override("margin_bottom", 16)
	panel.add_child(padding)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 13)
	padding.add_child(stack)
	if title == "GALAXY DEFENDER":
		var logo := TextureRect.new()
		logo.texture = LOGO
		logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		logo.custom_minimum_size = Vector2(0, 77)
		logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stack.add_child(logo)
	else:
		stack.add_child(_make_label(title, 29, CYAN))
	stack.add_child(_make_label(subtitle, 14, MUTED))
	return stack

func _spacer(height: float) -> Control:
	var control := Control.new()
	control.custom_minimum_size.y = height
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return control

func show_home(best_campaign: int, best_endless: int, unlocked: int, completed: bool, wallet: int, ship_name: String) -> void:
	hud.visible = false
	var stack := _panel("GALAXY DEFENDER", "CAMPAIGN  +  ENDLESS ARCADE", 81, 660)
	stack.add_theme_constant_override("separation", 7)
	stack.add_child(_make_label("CREDITS: %d     SHIP: %s" % [wallet, ship_name], 16, Color("#ffdf91")))
	stack.add_child(_make_label("CAMPAIGN %06d    /    ENDLESS %06d" % [best_campaign, best_endless], 14, MUTED))
	stack.add_child(_make_label("CAMPAIGN CLEARED  •  6/6" if completed else "STAGES UNLOCKED: %d / 6" % unlocked, 12, MUTED))
	var menu_names: Array = ["CAMPAIGN", "ENDLESS", "STAGE SELECT", "BOSS PRACTICE", "HANGAR", "UPGRADES", "ACHIEVEMENTS", "STATISTICS", "SETTINGS", "HOW TO PLAY", "ABOUT"]
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var grid_scroll := ScrollContainer.new()
	grid_scroll.custom_minimum_size.y = 335.0
	grid_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	grid_scroll.scroll_deadzone = 12
	grid_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid_scroll.add_child(grid)
	stack.add_child(grid_scroll)
	for i in range(menu_names.size()):
		var b := _compact_button(str(menu_names[i]), Callable(self, "_home_action").bind(i), i < 2)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 14)
		grid.add_child(b)
	stack.add_child(_make_label("v1.0.1  •  OFFLINE ARCADE EDITION", 12, MUTED))

func _home_action(action: int) -> void:
	match action:
		0:
			play_requested.emit()
		1:
			endless_requested.emit()
		2:
			stage_select_requested.emit()
		3:
			practice_menu_requested.emit()
		4:
			hangar_requested.emit()
		5:
			upgrades_requested.emit()
		6:
			achievements_requested.emit()
		7:
			statistics_requested.emit()
		8:
			settings_requested.emit()
		9:
			howto_requested.emit()
		10:
			about_requested.emit()

func _scroll_list(stack: VBoxContainer, visible_height: float) -> VBoxContainer:
	var scroller := ScrollContainer.new()
	scroller.custom_minimum_size = Vector2(0, visible_height)
	scroller.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroller.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroller.scroll_deadzone = 12
	stack.add_child(scroller)
	# Keep labels and numeric values clear of the vertical scrollbar on small screens.
	var inset := MarginContainer.new()
	inset.add_theme_constant_override("margin_right", 18)
	inset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroller.add_child(inset)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 11)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inset.add_child(content)
	return content

func _listing(parent: VBoxContainer, title: String, description: String, button_text: String, callback: Callable, enabled: bool, highlighted: bool = false) -> void:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _style(Color("#132441"), 10))
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	card.add_child(box)
	box.add_child(_make_label(title, 18, CYAN if highlighted else TEXT, false))
	box.add_child(_make_label(description, 13, MUTED, false))
	var b := _compact_button(button_text, callback, highlighted)
	b.disabled = not enabled
	box.add_child(b)

func show_hangar(wallet: int, owned: Array, selected: String) -> void:
	hud.visible = false
	var stack := _panel("SHIP HANGAR", "Unlock a ship, then select it for your next run.", 66, 684)
	stack.add_child(_make_label("AVAILABLE CREDITS: %d" % wallet, 18, GOLD))
	var content := _scroll_list(stack, 457)
	for ship in Progression.SHIPS:
		var ship_id: String = str(ship["id"])
		var unlocked: bool = owned.has(ship_id)
		var is_selected: bool = selected == ship_id
		var details: String = "HP %d  •  SPEED %.2fx  •  SHIELD %d\n%s" % [int(ship["hp"]), float(ship["speed"]), int(ship["shield"]), str(ship["detail"])]
		var btn_text: String = "SELECTED" if is_selected else ("EQUIP SHIP" if unlocked else "UNLOCK • %d CR" % int(ship["cost"]))
		_listing(content, str(ship["name"]), details, btn_text, Callable(self, "_emit_ship").bind(ship_id), not is_selected and (unlocked or wallet >= int(ship["cost"])), is_selected)
	stack.add_child(_compact_button("BACK TO MENU", func(): home_requested.emit(), true))

func _emit_ship(ship_id: String) -> void:
	ship_requested.emit(ship_id)

func show_upgrades(wallet: int, levels: Dictionary) -> void:
	hud.visible = false
	var stack := _panel("WORKSHOP", "Permanent upgrades apply to every ship.", 66, 684)
	stack.add_child(_make_label("AVAILABLE CREDITS: %d" % wallet, 18, GOLD))
	var content := _scroll_list(stack, 457)
	for item in Progression.UPGRADES:
		var upgrade_id: String = str(item["id"])
		var level: int = int(levels.get(upgrade_id, 0))
		var limit: int = int(item["max"])
		var price: int = Progression.upgrade_cost(upgrade_id, level)
		var caption: String = "%s  •  LEVEL %d/%d" % [str(item["detail"]), level, limit]
		var btn_text: String = "MAX LEVEL" if level >= limit else "UPGRADE • %d CR" % price
		_listing(content, str(item["name"]), caption, btn_text, Callable(self, "_emit_upgrade").bind(upgrade_id), price >= 0 and wallet >= price, level >= limit)
	stack.add_child(_compact_button("BACK TO MENU", func(): home_requested.emit(), true))

func _emit_upgrade(upgrade_id: String) -> void:
	upgrade_requested.emit(upgrade_id)

func show_achievements(unlocked: Array, stats: Dictionary, completed: bool) -> void:
	hud.visible = false
	var stack := _panel("ACHIEVEMENTS", "Earn one-time credit rewards for milestones.", 66, 684)
	stack.add_child(_make_label("UNLOCKED: %d / %d" % [unlocked.size(), Progression.ACHIEVEMENTS.size()], 16, GOLD))
	var content := _scroll_list(stack, 457)
	for item in Progression.ACHIEVEMENTS:
		var owned: bool = unlocked.has(item["id"])
		var current: int = int(stats.get(str(item["stat"]), 0))
		if str(item["stat"]) == "campaign_completed":
			current = 1 if completed else 0
		var goal: int = int(item["goal"])
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _style(Color("#16364d") if owned else Color("#132441")))
		content.add_child(card)
		var row_box := VBoxContainer.new()
		row_box.add_theme_constant_override("separation", 4)
		card.add_child(row_box)
		row_box.add_child(_make_label(("UNLOCKED • " if owned else "LOCKED • ") + str(item["name"]), 16, GOLD if owned else TEXT, false))
		row_box.add_child(_make_label(str(item["desc"]), 13, MUTED, false))
		row_box.add_child(_make_label("%d / %d    •    REWARD %d CR" % [mini(current, goal), goal, int(item["reward"])], 13, CYAN, false))
	stack.add_child(_compact_button("BACK TO MENU", func(): home_requested.emit(), true))

func show_statistics(stats: Dictionary, wallet: int, best_campaign: int, best_endless: int, stage_unlocked: int, ship_count: int) -> void:
	hud.visible = false
	var stack := _panel("PILOT STATISTICS", "Lifetime progress stored offline on this device.", 66, 684)
	var content := _scroll_list(stack, 468)
	var items: Array = [
		["CURRENT CREDITS", wallet],
		["TOTAL CREDITS EARNED", int(stats.get("credits_earned", 0))],
		["RUNS STARTED", int(stats.get("runs_started", 0))],
		["ENEMIES DESTROYED", int(stats.get("kills", 0))],
		["BOSSES DEFEATED", int(stats.get("bosses", 0))],
		["POWER-UPS COLLECTED", int(stats.get("pickups", 0))],
		["CAMPAIGN STAGES CLEARED", int(stats.get("stages_cleared", 0))],
		["MISSIONS WON", int(stats.get("missions_won", 0))],
		["BEST CAMPAIGN SCORE", best_campaign],
		["BEST ENDLESS SCORE", best_endless],
		["HIGHEST ENDLESS WAVE", int(stats.get("max_endless_wave", 0))],
		["PLAY TIME (MIN)", int(float(stats.get("play_seconds", 0)) / 60.0)],
		["STAGES UNLOCKED", stage_unlocked],
		["SHIPS OWNED", ship_count]
	]
	for item in items:
		var line := HBoxContainer.new()
		content.add_child(line)
		var label := _make_label(str(item[0]), 14, MUTED, false)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(label)
		var number_label := _make_label(str(item[1]), 17, GOLD, false)
		number_label.custom_minimum_size.x = 60
		number_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		line.add_child(number_label)
	stack.add_child(_compact_button("BACK TO MENU", func(): home_requested.emit(), true))

func show_stage_select(unlocked: int) -> void:
	hud.visible = false
	var stack := _panel("CAMPAIGN STAGES", "Defeat each boss to unlock the next.", 164, 480)
	stack.add_child(_spacer(12))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 11)
	grid.add_theme_constant_override("v_separation", 11)
	stack.add_child(grid)
	for stage_number in range(1, STAGE_NAMES.size() + 1):
		var selected: int = stage_number
		var display_name: String = "%d  %s" % [selected, STAGE_NAMES[selected - 1]]
		if selected > unlocked:
			display_name = "%d  LOCKED" % selected
		var b := _compact_button(display_name, Callable(self, "_select_campaign_stage").bind(selected), selected == unlocked)
		b.add_theme_font_size_override("font_size", 13)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.disabled = selected > unlocked
		grid.add_child(b)
	stack.add_child(_spacer(10))
	stack.add_child(_button("BACK", func(): home_requested.emit()))

func _select_campaign_stage(number: int) -> void:
	stage_requested.emit(number)

func show_practice_select() -> void:
	hud.visible = false
	var stack := _panel("BOSS PRACTICE", "Try every boss without waiting.", 218, 382)
	stack.add_child(_spacer(7))
	stack.add_child(_button("BOSS 1  •  SENTINEL", func(): practice_requested.emit(1), true))
	stack.add_child(_button("BOSS 2  •  MANTIS", func(): practice_requested.emit(2)))
	stack.add_child(_button("BOSS 3  •  NOVA", func(): practice_requested.emit(3)))
	stack.add_child(_button("BACK", func(): home_requested.emit()))

func show_playing() -> void:
	_clear_overlay()
	hud.visible = true
	countdown_label.visible = false

func set_countdown(seconds: int) -> void:
	if not is_instance_valid(countdown_label):
		return
	countdown_label.visible = seconds > 0
	if seconds > 0:
		countdown_label.text = str(seconds)

func show_paused() -> void:
	hud.visible = false
	var stack := _panel("PAUSED", "Take a break. Your run is safe.", 221, 376)
	stack.add_child(_spacer(14))
	stack.add_child(_button("RESUME", func(): resume_requested.emit(), true))
	stack.add_child(_button("SETTINGS", func(): settings_requested.emit()))
	stack.add_child(_button("RESTART", func(): restart_requested.emit()))
	stack.add_child(_button("MAIN MENU", func(): home_requested.emit()))

func show_settings(settings: Dictionary) -> void:
	hud.visible = false
	var stack := _panel("CONTROLS & AUDIO", "Control, sound and mobile performance.", 88, 641)
	stack.add_theme_constant_override("separation", 8)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.scroll_deadzone = 18
	stack.add_child(scroll)
	var inset := MarginContainer.new()
	inset.add_theme_constant_override("margin_right", 18)
	inset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(inset)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 8)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inset.add_child(content)
	content.add_child(_spacer(9))
	var touch_value := float(settings.get("touch_sensitivity", 1.0))
	var touch_label := _make_label("TOUCH SENSITIVITY  %.2fx" % touch_value, 16, CYAN)
	content.add_child(touch_label)
	var touch_slider := _touch_slider(content, 0.6, 1.8, 0.05, touch_value)
	touch_slider.value_changed.connect(func(v: float):
		touch_label.text = "TOUCH SENSITIVITY  %.2fx" % v
		setting_changed.emit("touch_sensitivity", v)
	)
	var response_value := float(settings.get("ship_response", 25.0))
	var response_label := _make_label("SHIP RESPONSE  %d" % int(response_value), 16, CYAN)
	content.add_child(response_label)
	var response_slider := _touch_slider(content, 10.0, 40.0, 1.0, response_value)
	response_slider.value_changed.connect(func(v: float):
		response_label.text = "SHIP RESPONSE  %d" % int(v)
		setting_changed.emit("ship_response", v)
	)
	var quality_label := _make_label("GRAPHICS / FRAME RATE", 16, CYAN)
	content.add_child(quality_label)
	var quality_select := OptionButton.new()
	quality_select.add_item("BATTERY  •  30 FPS / LIGHT FX", 0)
	quality_select.add_item("BALANCED  •  60 FPS", 1)
	quality_select.add_item("QUALITY  •  60 FPS / FULL FX", 2)
	quality_select.select(clampi(int(settings.get("graphics_quality", 1)), 0, 2))
	quality_select.custom_minimum_size.y = 42.0
	content.add_child(quality_select)
	quality_select.item_selected.connect(func(index: int): setting_changed.emit("graphics_quality", index))
	var perf_toggle := CheckButton.new()
	perf_toggle.text = "PERFORMANCE HUD (FPS / SHOTS / MEM)"
	perf_toggle.button_pressed = bool(settings.get("show_performance_stats", false))
	perf_toggle.toggled.connect(func(on: bool): setting_changed.emit("show_performance_stats", on))
	content.add_child(perf_toggle)
	var fps_toggle := CheckButton.new()
	fps_toggle.text = "SHOW FPS"
	fps_toggle.button_pressed = bool(settings.get("show_fps", false))
	fps_toggle.toggled.connect(func(on: bool): setting_changed.emit("show_fps", on))
	content.add_child(fps_toggle)
	var motion_toggle := CheckButton.new()
	motion_toggle.text = "SCREEN SHAKE & FULL FLASH EFFECTS"
	motion_toggle.button_pressed = bool(settings.get("screen_shake_enabled", true))
	motion_toggle.toggled.connect(func(on: bool): setting_changed.emit("screen_shake_enabled", on))
	content.add_child(motion_toggle)
	var music_toggle := CheckButton.new()
	music_toggle.text = "MUSIC"
	music_toggle.button_pressed = bool(settings.get("music_enabled", true))
	music_toggle.toggled.connect(func(on: bool): setting_changed.emit("music_enabled", on))
	content.add_child(music_toggle)
	var sfx_toggle := CheckButton.new()
	sfx_toggle.text = "SOUND EFFECTS"
	sfx_toggle.button_pressed = bool(settings.get("sfx_enabled", true))
	sfx_toggle.toggled.connect(func(on: bool): setting_changed.emit("sfx_enabled", on))
	content.add_child(sfx_toggle)
	var volume_label := _make_label("AUDIO VOLUME  %d%%" % int(float(settings.get("audio_volume", .70))*100), 15, CYAN)
	content.add_child(volume_label)
	var volume_slider := _touch_slider(content, 0.0, 1.0, 0.05, float(settings.get("audio_volume", .70)))
	volume_slider.value_changed.connect(func(v: float):
		volume_label.text = "AUDIO VOLUME  %d%%" % int(v*100)
		setting_changed.emit("audio_volume", v)
	)
	stack.add_child(_button("BACK", func(): settings_back_requested.emit(), true))

func show_help() -> void:
	hud.visible = false
	var stack := _panel("HOW TO PLAY", "Pilot briefing • your ship fires automatically.", 110, 641)
	var content := _scroll_list(stack, 345)
	var instructions: Array = [
		"1. DRAG anywhere on the screen to steer.",
		"2. Lift and touch again: your ship stays put.",
		"3. AUTOFIRE is on. Dodge enemy bullets.",
		"4. Collect POWER-UPS to improve weapons and shields.",
		"5. Clear three waves + a Boss in each campaign stage.",
		"6. ENDLESS mode lets you chase your personal record.",
		"7. Earn credits to unlock ships and permanent upgrades.",
		"8. Tap II to pause. ESC / P pauses on desktop.",
		"TIP: Touch sensitivity and reduced screen shake are in Settings."
	]
	if OS.is_debug_build():
		instructions.append("DEBUG ONLY: 1-5 weapons, B Boss, N wave, K Boss clear, F8 credits.")
	for instruction in instructions:
		content.add_child(_make_label(str(instruction), 14, MUTED, false))
	stack.add_child(_button("START CAMPAIGN", func(): play_requested.emit(), true))
	stack.add_child(_compact_button("BACK TO MENU", func(): home_requested.emit()))

func show_about() -> void:
	hud.visible = false
	var stack := _panel("GALAXY DEFENDER", "VERSION 1.0.1  •  OFFLINE EDITION", 151, 530)
	stack.add_child(_spacer(9))
	for line in [
		"A 2D space-arcade game built in Godot.",
		"6 campaign stages • Endless • Boss Practice",
		"4 ships • 5 weapon modes • 3 Boss archetypes",
		"Progress and settings are saved on this device.",
		"No account, online store, tracking or advertisements.",
		"Engine: Godot (MIT License).",
		"Graphics and sounds: project-specific assets."
	]:
		stack.add_child(_make_label(line, 14, MUTED))
	stack.add_child(_spacer(12))
	stack.add_child(_button("MAIN MENU", func(): home_requested.emit(), true))

func show_result(won: bool, score: int, best: int, run_name: String, summary: String, earned_credits: int = 0, wallet: int = 0) -> void:
	hud.visible = false
	var title: String = "MISSION COMPLETE" if won else ("ENDLESS OVER" if run_name == "ENDLESS" else "GAME OVER")
	var stack := _panel(title, "%s  •  %s" % [run_name, summary], 188, 462)
	stack.add_child(_spacer(12))
	stack.add_child(_make_label("SCORE: %06d" % score, 25, Color("#ffe29c")))
	if run_name != "BOSS PRACTICE":
		stack.add_child(_make_label("BEST: %06d" % best, 17, MUTED))
	stack.add_child(_make_label("EARNED: +%d CR    /    WALLET: %d CR" % [earned_credits, wallet], 15, GOLD))
	stack.add_child(_spacer(12))
	stack.add_child(_button("PLAY AGAIN", func(): restart_requested.emit(), true))
	stack.add_child(_button("MAIN MENU", func(): home_requested.emit()))

func update_hud(score: int, best: int, stage: int, hp: int, shield: int, weapon: String, rapid: float, current_boss: Variant, fps_visible: bool, wave_text: String, wave_progress: float, performance_text: String = "") -> void:
	if not hud.visible:
		return
	score_label.text = "%06d" % score
	best_label.text = "BEST %d" % best
	wave_label.text = wave_text
	wave_fill.size.x = W * clampf(wave_progress, 0.0, 1.0)
	hp_label.text = "HP %d   SH %d" % [hp, shield]
	weapon_label.text = weapon
	status_label.text = "RAPID %.0fs" % rapid if rapid > 0.0 else "AUTO FIRE"
	var boss_on: bool = current_boss != null and is_instance_valid(current_boss)
	boss_meter.visible = boss_on
	boss_name.visible = boss_on
	if boss_on:
		boss_meter.max_value = maxf(1.0, float(current_boss.max_hp))
		boss_meter.value = maxf(0.0, float(current_boss.hp))
		boss_name.text = BOSS_NAMES[clampi(int(current_boss.boss_id) - 1, 0, 2)] + ("  •  PHASE 2" if current_boss.phase == 2 else "")
	fps_label.visible = fps_visible
	if fps_visible:
		fps_label.text = "%d FPS" % Engine.get_frames_per_second()
	perf_label.visible = not performance_text.is_empty()
	if perf_label.visible:
		perf_label.text = performance_text

func notify(message: String, seconds: float = 2.0) -> void:
	alert_label.text = message
	alert_label.visible = true
	alert_timer = seconds
