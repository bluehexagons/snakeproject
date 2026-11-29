extends Control

const VIEWPORT_MARGIN = 16.0

@onready var panel: Panel = $Panel
@onready var content: VBoxContainer = $Panel/VBoxContainer
@onready var continue_button: Button = $Panel/VBoxContainer/ContinueButton
@onready var new_run_actions: BoxContainer = $Panel/VBoxContainer/NewRunActions
@onready var new_game_button: Button = $Panel/VBoxContainer/NewRunActions/NewGameButton
@onready var quit_button: Button = $Panel/VBoxContainer/NewRunActions/QuitButton
@onready var best_score_label: Label = $Panel/VBoxContainer/BestScoreLabel

func _ready() -> void:
	resized.connect(_fit_panel_to_viewport)
	quit_button.visible = not OS.has_feature("web")
	_refresh_continue_button()
	best_score_label.text = "Best score  ·  %d" % GameState.get_best_score()
	$Panel/VersionLabel.text = "v%s" % ProjectSettings.get_setting("application/config/version")
	continue_button.pressed.connect(_on_continue_button_pressed)
	new_game_button.pressed.connect(on_new_game_pressed)
	quit_button.pressed.connect(on_quit_pressed)
	# Web storage commits asynchronously. Refresh once after the scene enters
	# the tree so a save made immediately before returning here is discoverable.
	call_deferred("_finish_layout")
	if not ArenaLoading.is_transitioning():
		panel.modulate.a = 0.0
		var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tween.tween_property(panel, "modulate:a", 1.0, 0.24)

func _finish_layout() -> void:
	_refresh_continue_button()
	_fit_panel_to_viewport()
	var default_button := continue_button if continue_button.visible else new_game_button
	default_button.grab_focus()

func _fit_panel_to_viewport() -> void:
	var available := size - Vector2.ONE * VIEWPORT_MARGIN * 2.0
	var compact := available.y < 390.0
	var width := clampf(available.x, 288.0, 368.0)
	new_run_actions.vertical = not compact
	var height := 247.0 if compact else 284.0
	if continue_button.visible:
		height += 55.0 if compact else 60.0
	if quit_button.visible and not compact:
		height += 60.0
	panel.offset_left = -width * 0.5
	panel.offset_right = width * 0.5
	panel.offset_top = -height * 0.5
	panel.offset_bottom = height * 0.5
	content.add_theme_constant_override("separation", 7 if compact else 12)
	new_run_actions.add_theme_constant_override("separation", content.get_theme_constant("separation"))
	$Panel/VBoxContainer/TitleLabel.add_theme_font_size_override("font_size", 38 if compact else 48)
	panel.pivot_offset = panel.size * 0.5
	var fit := available / panel.size
	panel.scale = Vector2.ONE * clampf(minf(fit.x, fit.y), 0.01, 1.0)

func _refresh_continue_button() -> void:
	var has_save := GameState.has_saved_game()
	continue_button.visible = has_save
	continue_button.theme_type_variation = &"PrimaryButton"
	new_game_button.theme_type_variation = &"" if has_save else &"PrimaryButton"

func on_new_game_pressed() -> void:
	ArenaLoading.open_arena(false)

func on_quit_pressed() -> void:
	get_tree().quit()

func _on_continue_button_pressed() -> void:
	if GameState.has_saved_game():
		ArenaLoading.open_arena(true)
