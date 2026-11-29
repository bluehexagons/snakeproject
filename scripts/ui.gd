extends Control
class_name GameUI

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
@onready var action_bar: HBoxContainer = $ActionBar
@onready var pause_button: Button = $ActionBar/PauseButton
@onready var steering: GameplaySteering = $Steering
@onready var save_error_label: Label = $PauseMenu/VBoxContainer/SaveErrorLabel
@onready var menu_shade: ColorRect = $MenuShade

var hint_elapsed: float = 0.0
var player: Player
var compact_hud: bool = false
var current_score: int = 0
var menu_tween: Tween

func _ready() -> void:
	get_viewport().size_changed.connect(_layout_hud)
	pause_button.pressed.connect(func(): pause_requested.emit())
	$ActionBar/CameraButton.pressed.connect(func(): camera_requested.emit())
	control_hint.text = steering.hint
	steering.hint_changed.connect(func(text: String): control_hint.text = text)
	$PauseMenu/VBoxContainer/ResumeButton.pressed.connect(on_resume_pressed)
	$PauseMenu/VBoxContainer/MainMenuButton.pressed.connect(on_main_menu_pressed)
	$PauseMenu/VBoxContainer/QuitButton.pressed.connect(on_quit_pressed)
	$PauseMenu/VBoxContainer/QuitButton.visible = not OS.has_feature("web")
	$GameOverMenu/VBoxContainer/RetryButton.pressed.connect(on_retry_pressed)
	$GameOverMenu/VBoxContainer/MainMenuButton.pressed.connect(on_main_menu_pressed)
	_layout_hud()

func _actions_at_top(viewport_size: Vector2) -> bool:
	return viewport_size.x >= 520.0 and viewport_size.x >= viewport_size.y * 1.55

func get_play_area() -> Rect2:
	var viewport_rect = get_viewport_rect()
	var bottom = 69.0 if _actions_at_top(viewport_rect.size) else 121.0
	return viewport_rect.grow_individual(-HUD_MARGIN, -66.0, -HUD_MARGIN, -bottom)

func _layout_hud() -> void:
	var viewport_size = get_viewport_rect().size
	var top = _actions_at_top(viewport_size)
	var center_gap = ACTION_BAR_WIDTH + HUD_MARGIN if top else HUD_MARGIN
	var card_width = clampf((viewport_size.x - 2.0 * HUD_MARGIN - center_gap) * 0.5, 1.0, HUD_CARD_WIDTH)
	compact_hud = card_width < 195.0
	score_label.add_theme_font_size_override("font_size", 15 if compact_hud else 22)
	stats_label.add_theme_font_size_override("font_size", 15 if compact_hud else 16)
	update_score(current_score)
	_refresh_stats_text()
	stats_label.offset_right = HUD_MARGIN + card_width
	score_label.offset_left = -HUD_MARGIN - card_width

	var action_width := clampf(viewport_size.x - 2.0 * HUD_MARGIN, 128.0, ACTION_BAR_WIDTH)
	action_bar.offset_left = -action_width * 0.5
	action_bar.offset_right = action_width * 0.5
	for button: Button in action_bar.get_children():
		button.custom_minimum_size.x = (action_width - action_bar.get_theme_constant("separation")) * 0.5

	action_bar.anchor_top = 0.0 if top else 1.0
	action_bar.anchor_bottom = action_bar.anchor_top
	action_bar.offset_top = 12.0 if top else -56.0
	action_bar.offset_bottom = action_bar.offset_top + 48.0
	var footer_shift = 0.0 if top else 52.0
	control_hint.offset_top = -35.0 - footer_shift
	control_hint.offset_bottom = -9.0 - footer_shift
	hint_label.offset_top = -65.0 - footer_shift
	hint_label.offset_bottom = -37.0 - footer_shift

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

func _refresh_stats_text() -> void:
	var length := 1
	var speed := 1.0
	if is_instance_valid(player):
		length = player.segments.size() + 1
		speed = player.current_speed_boost
	var stats_format := "Length %d\nSpeed %.1f×" if compact_hud else "Length %d  ·  Speed %.1f×"
	stats_label.text = stats_format % [length, speed]

func _process(delta: float) -> void:
	if not is_instance_valid(player):
		return

	_refresh_stats_text()
	if pause_menu.visible or gameplay_pause_label.visible or game_over_menu.visible:
		hint_label.hide()
		return
	if player.has_started_moving:
		hint_label.visible = player.stuck_elapsed >= Player.STUCK_WARNING_START
		if hint_label.visible:
			if not hint_label.text.begins_with("Keep moving"):
				hint_label.add_theme_color_override("font_color", Color(1.0, 0.68, 0.38))
			hint_label.text = "Keep moving  ·  %.1fs" % maxf(Player.STUCK_TIMEOUT - player.stuck_elapsed, 0.0)
	else:
		hint_elapsed += delta
		hint_label.visible = hint_elapsed < 8.0

func update_score(new_score: int) -> void:
	current_score = new_score
	var score_format = "Score\n%d" if compact_hud else "Score  ·  %d"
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

func show_game_over(final_score: int, best_score: int, is_new_best: bool) -> void:
	action_bar.hide()
	control_hint.hide()
	gameplay_pause_label.hide()
	$GameOverMenu/VBoxContainer/ScoreLabel.text = "Score  ·  %d" % final_score
	var summary: Label = $GameOverMenu/VBoxContainer/SummaryLabel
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
