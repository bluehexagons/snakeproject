extends Control
class_name GameUI

const LOSS_MESSAGES = {
	Player.Loss.WALL: "You hit the arena wall.",
	Player.Loss.ROCK: "You hit a red rock.",
	Player.Loss.BODY: "You hit a red body piece.",
	Player.Loss.STUCK: "You stopped for three seconds.",
	Player.Loss.FALL: "You fell out of the arena.",
}
const LOSS_TIPS = {
	Player.Loss.WALL: "Release early to coast, or steer back to brake before the rail.",
	Player.Loss.ROCK: "Only gray rocks can break. Watch for the X on red rocks.",
	Player.Loss.BODY: "A tail piece that hits the rail turns red. Give it room on the next turn.",
	Player.Loss.STUCK: "Steer straight back to reverse out of a tight spot.",
	Player.Loss.FALL: "Turn toward open tiles before you reach the edge.",
}
const VIEWPORT_MARGIN = 16.0
const HUD_MARGIN = 12.0
const HUD_CARD_WIDTH = 230.0
const ACTION_BAR_WIDTH = 208.0
const MENU_PADDING = 48.0
const MENU_FADE_DURATION = 0.18

signal play_area_changed(area: Rect2)
signal pause_requested
signal camera_requested
signal resume_requested
signal quit_requested
signal retry_requested
signal main_menu_requested

@onready var score_label: Label = $ScoreLabel
@onready var stats_label: Label = $StatsLabel
@onready var pause_menu: Control = $PauseMenu
@onready var game_over_menu: Control = $GameOverMenu
@onready var gameplay_pause_label: Label = $GameplayPauseLabel
@onready var hint_label: Label = $HintLabel
@onready var control_hint: Label = $ControlHintLabel
@onready var action_bar: BoxContainer = $ActionBar
@onready var pause_button: Button = $ActionBar/PauseButton
@onready var steering: GameplaySteering = $Steering
@onready var save_error_label: Label = $PauseMenu/VBoxContainer/SaveErrorLabel
@onready var loss_label: Label = $GameOverMenu/VBoxContainer/Reason
@onready var menu_shade: ColorRect = $MenuShade

var locator_time := 0.0
var player: Player
var compact_hud: bool = false
var current_score: int = 0
var menu_tween: Tween
var shown_length := -1
var shown_speed := -1.0

func _ready() -> void:
	get_viewport().size_changed.connect(_layout_hud)
	# Wrapped labels report their final height after the first layout pass.
	for panel in [pause_menu, game_over_menu]:
		panel.get_node("VBoxContainer").minimum_size_changed.connect(_fit_panel_to_viewport.bind(panel))
	pause_button.pressed.connect(func(): pause_requested.emit())
	$ActionBar/CameraButton.pressed.connect(func(): camera_requested.emit())
	steering.hint_changed.connect(_set_hint)
	_set_hint(steering.hint)
	$PauseMenu/VBoxContainer/ResumeButton.pressed.connect(on_resume_pressed)
	$PauseMenu/VBoxContainer/MainMenuButton.pressed.connect(on_main_menu_pressed)
	$PauseMenu/VBoxContainer/QuitButton.pressed.connect(on_quit_pressed)
	$PauseMenu/VBoxContainer/QuitButton.visible = not OS.has_feature("web")
	$GameOverMenu/VBoxContainer/RetryButton.pressed.connect(on_retry_pressed)
	$GameOverMenu/VBoxContainer/MainMenuButton.pressed.connect(on_main_menu_pressed)
	_layout_hud()

func _set_hint(text: String) -> void:
	control_hint.text = text
	match text:
		GameplaySteering.TOUCH_HINT:
			gameplay_pause_label.text = "Paused   ·   Tap Resume"
		GameplaySteering.GAMEPAD_HINT:
			gameplay_pause_label.text = "Paused   ·   A / Cross to resume"
		_:
			gameplay_pause_label.text = "Paused   ·   Space to resume"

func _side_width(viewport_size: Vector2) -> float:
	if viewport_size.x < 520 or viewport_size.x < viewport_size.y * 1.55:
		return 0.0
	# Leave space for the wider projection at the end of the camera orbit.
	return clampf((viewport_size.x - viewport_size.y * 1.14) * 0.5 - HUD_MARGIN, 108, HUD_CARD_WIDTH)

func get_play_area() -> Rect2:
	var viewport_rect := get_viewport_rect()
	var side := _side_width(viewport_rect.size)
	if side > 0:
		var inset := side + HUD_MARGIN * 2
		return viewport_rect.grow_individual(-inset, -8, -inset, -69)
	return viewport_rect.grow_individual(-HUD_MARGIN, -66, -HUD_MARGIN, -121)

func _layout_hud() -> void:
	var viewport_size := get_viewport_rect().size
	var side := _side_width(viewport_size)
	var wide := side > 0
	var card_width := side if wide else minf((viewport_size.x - 3 * HUD_MARGIN) * 0.5, HUD_CARD_WIDTH)
	compact_hud = card_width < 202.0
	stats_label.add_theme_font_size_override("font_size", 15 if compact_hud else 16)
	update_score(current_score)
	_refresh_stats_text(true)
	score_label.position = Vector2(HUD_MARGIN if wide else viewport_size.x - card_width - HUD_MARGIN, HUD_MARGIN)
	score_label.size = Vector2(card_width, 52)
	stats_label.position = Vector2(HUD_MARGIN, 72 if wide else HUD_MARGIN)
	stats_label.size = Vector2(card_width, 52)

	action_bar.vertical = wide and side < ACTION_BAR_WIDTH
	var bar_width := side if wide else ACTION_BAR_WIDTH
	var separation := action_bar.get_theme_constant("separation")
	var button_width := bar_width if action_bar.vertical else (bar_width - separation) * 0.5
	for button: Button in action_bar.get_children():
		button.custom_minimum_size = Vector2(button_width, 48)
	action_bar.size = Vector2(bar_width, 96 + separation if action_bar.vertical else 48)
	action_bar.position = Vector2(viewport_size.x - HUD_MARGIN - side, HUD_MARGIN) if wide else Vector2(
		(viewport_size.x - bar_width) * 0.5, viewport_size.y - 56)

	var footer_shift := 0.0 if wide else 52.0
	control_hint.offset_top = -35.0 - footer_shift
	control_hint.offset_bottom = -9.0 - footer_shift
	for label in [hint_label, gameplay_pause_label]:
		label.offset_top = -65.0 - footer_shift
		label.offset_bottom = -37.0 - footer_shift

	_fit_panel_to_viewport(pause_menu)
	_fit_panel_to_viewport(game_over_menu)
	play_area_changed.emit(get_play_area())

func _fit_panel_to_viewport(panel: Control) -> void:
	var content: VBoxContainer = panel.get_node("VBoxContainer")
	var height := content.get_combined_minimum_size().y + MENU_PADDING
	panel.offset_top = -height * 0.5
	panel.offset_bottom = height * 0.5
	panel.pivot_offset = panel.size * 0.5
	var available := get_viewport_rect().size - Vector2.ONE * VIEWPORT_MARGIN * 2.0
	var fit := available / panel.size
	panel.scale = Vector2.ONE * clampf(minf(fit.x, fit.y), 0.01, 1.0)

func _refresh_stats_text(force := false) -> void:
	var length := 1
	var speed := 1.0
	if is_instance_valid(player):
		length = player.segments.size() + 1
		speed = player.current_speed_boost
	if not force and length == shown_length and is_equal_approx(speed, shown_speed):
		return
	shown_length = length
	shown_speed = speed
	var stats_format := "Length %d\nSpeed %.2f×" if compact_hud or length >= 100 else "Length %d  ·  Speed %.2f×"
	stats_label.text = stats_format % [length, speed]

func _process(delta: float) -> void:
	if not is_instance_valid(player):
		return

	queue_redraw()
	_refresh_stats_text()
	if pause_menu.visible or gameplay_pause_label.visible or game_over_menu.visible:
		hint_label.hide()
		return
	if player.has_started_moving:
		hint_label.visible = player.stuck_elapsed >= Player.STUCK_WARNING_START
		if hint_label.visible:
			if not hint_label.text.begins_with("Keep moving"):
				hint_label.add_theme_color_override("font_color", Color(1.0, 0.68, 0.38))
			hint_label.text = "Keep moving  ·  %.1fs" % maxf(Player.STUCK_TIMEOUT - player.stuck_elapsed - player.motion_sample_elapsed, 0.0)
	else:
		locator_time += delta
		hint_label.visible = true

func _draw() -> void:
	if not is_instance_valid(player) or player.has_lost:
		return
	var camera := get_viewport().get_camera_3d()
	if not camera:
		return
	# UI-space marks remain legible on small screens and in both camera views.
	var pixels_per_unit := get_viewport_rect().size.y / camera.size
	var center := camera.unproject_position(player.get_global_transform_interpolated().origin)
	var radius := maxf(7.0, pixels_per_unit * 0.45)
	var color := Color("9affed")
	if player.stuck_elapsed >= Player.STUCK_WARNING_START:
		color = Color("ff9567")
	elif player.pickup_speed_bonus >= Player.ROCK_SHATTER_MIN_BOOST:
		color = Color("ffdc62")
	draw_arc(center, radius, 0, TAU, 32, color, 1.6, true)
	if not player.has_started_moving:
		var tip := center - Vector2(0, radius + 5.0 + 3.0 * sin(locator_time * 4.0))
		draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-8, -10), tip + Vector2(8, -10)]), color)
	for hazard in get_tree().get_nodes_in_group("dangerous"):
		if hazard is PhysicsObject:
			var point := camera.unproject_position(hazard.get_global_transform_interpolated().origin)
			var arm := clampf(pixels_per_unit * 0.17, 2.5, 6.0)
			for axis in [Vector2(arm, arm), Vector2(arm, -arm)]:
				draw_line(point - axis, point + axis, Color("530f24"), 4.0, true)
				draw_line(point - axis, point + axis, Color.WHITE, 2.0, true)

func update_score(new_score: int) -> void:
	current_score = new_score
	var stacked := compact_hud or new_score >= 1000000
	score_label.add_theme_font_size_override("font_size", 15 if stacked else 21)
	var score_format := "Score\n%d" if stacked else "Score  ·  %d"
	score_label.text = score_format % current_score

func set_player(new_player: Player) -> void:
	player = new_player
	_refresh_stats_text()

func set_gameplay_paused(is_paused: bool) -> void:
	gameplay_pause_label.visible = is_paused
	pause_button.text = "Resume" if is_paused else "Pause"
	pause_button.tooltip_text = "Resume (Space)" if is_paused else "Pause (Esc)"

func toggle_pause_menu(is_paused: bool) -> void:
	if pause_menu.visible == is_paused:
		return
	action_bar.visible = not is_paused
	control_hint.visible = not is_paused
	if is_paused:
		_show_menu(pause_menu, $PauseMenu/VBoxContainer/ResumeButton)
	else:
		pause_menu.hide()
		save_error_label.hide()
		var tween := _fade_menu_shade(0.0)
		tween.tween_callback(menu_shade.hide)

func show_save_error() -> void:
	save_error_label.show()
	_fit_panel_to_viewport(pause_menu)

func show_game_over(final_score: int, best_score: int, is_new_best: bool, reason: Player.Loss) -> void:
	loss_label.text = LOSS_MESSAGES[reason]
	$GameOverMenu/VBoxContainer/Tip.text = LOSS_TIPS[reason]
	$GameOverMenu/VBoxContainer/RunStats.text = "Gems  %d     ·     Rocks broken  %d" % [
		player.food_eaten, player.rocks_broken]
	score_label.hide()
	stats_label.hide()
	$ScorePopups.hide()
	action_bar.hide()
	control_hint.hide()
	gameplay_pause_label.hide()
	$GameOverMenu/VBoxContainer/ScoreLabel.text = "Score  ·  %d" % final_score
	var summary: Label = $GameOverMenu/VBoxContainer/Record/SummaryLabel
	summary.text = "New best score" if is_new_best else "Best  ·  %d" % best_score
	if is_new_best:
		summary.add_theme_color_override("font_color", Color(1.0, 0.87, 0.57))
	_show_menu(game_over_menu, $GameOverMenu/VBoxContainer/RetryButton)

func _show_menu(panel: Control, default_button: Button) -> void:
	panel.modulate.a = 0.0
	panel.show()
	_fit_panel_to_viewport(panel)
	default_button.grab_focus()
	if not menu_shade.visible:
		menu_shade.modulate.a = 0.0
		menu_shade.show()
	_fade_menu_shade(1.0).parallel().tween_property(panel, "modulate:a", 1.0, MENU_FADE_DURATION)

func _fade_menu_shade(alpha: float) -> Tween:
	if menu_tween:
		menu_tween.kill()
	menu_tween = create_tween().set_ignore_time_scale(true)
	menu_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	menu_tween.tween_property(menu_shade, "modulate:a", alpha, MENU_FADE_DURATION)
	return menu_tween

func on_resume_pressed() -> void:
	resume_requested.emit()

func on_quit_pressed() -> void:
	quit_requested.emit()

func on_retry_pressed() -> void:
	retry_requested.emit()

func on_main_menu_pressed() -> void:
	main_menu_requested.emit()
