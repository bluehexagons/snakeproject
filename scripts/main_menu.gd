extends Control

const GUIDE = """Hold WASD, arrows, the left stick or D-pad to steer. You can also drag on the arena or hold the left mouse button to aim.

Eat gold gems to grow. Faster pickups score more. Lunge straight into gray rocks after a pickup to break them.

Avoid walls, red rocks and red body pieces. Keep moving once you start. Stopping for three seconds ends the run.

Esc / Start   Pause menu
Space   Quick pause
F / Y   Switch camera"""

const SHORT_GUIDE = """Steer with WASD, arrows, stick, D-pad, mouse hold or touch drag.
Collect gems. Avoid walls and red objects. Keep moving!
Esc / Start to pause · F / Y for camera"""

@onready var menu: VBoxContainer = $Menu
@onready var actions: VBoxContainer = $Menu/Actions
@onready var continue_button: Button = $Menu/Actions/Continue
@onready var new_game_button: Button = $Menu/Actions/NewGame
@onready var help_button: Button = $Menu/Actions/Help
@onready var snake: Control = $Snake
@onready var dialog: PanelContainer = $Overlay/Dialog
@onready var content: VBoxContainer = $Overlay/Dialog/Padding/Content
@onready var back_button: Button = $Overlay/Dialog/Padding/Content/Back
var return_focus: Button
var wide: bool

func _ready() -> void:
	resized.connect(_layout)
	$Menu/Actions/Quit.visible = not OS.has_feature("web")
	$Menu/Best/Score.text = "Best score   %d" % GameState.get_best_score()
	$Version.text = "v%s" % ProjectSettings.get_setting("application/config/version")
	continue_button.pressed.connect(_continue)
	new_game_button.pressed.connect(on_new_game_pressed)
	help_button.pressed.connect(_show_guide)
	$Menu/Actions/Quit.pressed.connect(get_tree().quit)
	back_button.pressed.connect(_close_dialog)
	content.get_node("Replace").pressed.connect(ArenaLoading.open_arena.bind(false))
	dialog.minimum_size_changed.connect(_center_dialog)
	menu.minimum_size_changed.connect(_position_menu)
	_refresh_actions()
	_layout()
	_focus_default.call_deferred()

func _focus_default() -> void:
	_refresh_actions()
	var first := continue_button if continue_button.visible else new_game_button
	first.grab_focus()

func _refresh_actions() -> void:
	var save := GameState.load_game_state()
	continue_button.visible = not save.is_empty()
	if continue_button.visible:
		continue_button.text = "Continue   ·   %d" % save.score
		continue_button.add_theme_font_size_override("font_size", 16 if save.score > 99999 else 20)
	new_game_button.theme_type_variation = &"" if continue_button.visible else &"PrimaryButton"
	new_game_button.icon = null if continue_button.visible else preload("res://artwork/play.svg")
	new_game_button.add_theme_font_size_override("font_size", 18 if continue_button.visible else 21)

func _layout() -> void:
	wide = size.x > size.y * 1.13 and size.x >= 550
	var width := clampf(size.x * 0.405 if wide else size.x - 40, 274, 590 if wide else 430)
	$Corners.visible = wide and size.y > 570.0 and size.x > 920.0
	var short := size.y < 530
	menu.add_theme_constant_override("separation", 9 if short else 20)
	actions.add_theme_constant_override("separation", 10 if short else 15)
	$Menu/Title.custom_minimum_size = Vector2(width, width * 184 / 600)
	for button: Button in actions.get_children():
		button.custom_minimum_size = Vector2(maxf(width * 0.74, 242), 44 if short else 56)
	$Menu/Actions/Quit.custom_minimum_size.y = 40
	_position_menu()
	if return_focus == help_button:
		content.get_node("Text").text = _guide_text()
	_center_dialog()

func _position_menu() -> void:
	menu.reset_size()
	var fit := minf(1.0, (size.y - (32 if wide else 84)) / menu.size.y)
	menu.scale = Vector2.ONE * fit
	var extent := menu.size * fit
	var center := Vector2(size.x * 0.275, size.y * 0.5)
	var art_area := Rect2(size.x * 0.48, size.y * 0.064, size.x * 0.49, size.y * 0.872)
	if not wide:
		var room := size.y - extent.y - 46
		var height := minf(room, size.x * 0.78)
		if height < 135:
			height = 0
		center = Vector2(size.x * 0.5, (size.y + height - 20) * 0.5 if height else (size.y + 60) * 0.5)
		art_area = Rect2(0, center.y - extent.y * 0.5 - height - 8, size.x, height)
	menu.position = (center - extent * 0.5).round()
	var art_fit: Vector2 = art_area.size / snake.ART_SIZE
	snake.visible = wide or art_area.size.y > 130
	snake.scale = Vector2.ONE * minf(art_fit.x, art_fit.y)
	snake.position = art_area.get_center() - snake.scale * snake.ART_SIZE * 0.5
	$Version.visible = size.y > 500

func _center_dialog() -> void:
	dialog.size = Vector2(clampf(size.x - 32, 310, 490), 0)
	var fit := (size - Vector2.ONE * 24) / dialog.size
	dialog.scale = Vector2.ONE * minf(1.0, minf(fit.x, fit.y))
	dialog.position = ((size - dialog.size * dialog.scale) * 0.5).round()

func _guide_text() -> String:
	return SHORT_GUIDE if size.y < 530 else GUIDE

func _show_guide() -> void:
	_open_dialog(help_button, "How to Play", _guide_text())

func on_new_game_pressed() -> void:
	var save := GameState.load_game_state()
	if save.is_empty():
		ArenaLoading.open_arena(false)
	else:
		_open_dialog(new_game_button, "Start over?",
			"Starting a new game will erase your saved run with %d points. Your best score will stay." % save.score)

func _open_dialog(source: Button, heading: String, message: String) -> void:
	return_focus = source
	content.get_node("Heading").text = heading
	content.get_node("Text").text = message
	content.get_node("Replace").visible = source == new_game_button
	back_button.text = "Cancel" if source == new_game_button else "Back"
	$Overlay.show()
	menu.hide()
	$Sound.hide()
	back_button.grab_focus()
	_center_dialog()

func _close_dialog() -> void:
	$Overlay.hide()
	menu.show()
	$Sound.show()
	return_focus.grab_focus()

func _unhandled_input(event: InputEvent) -> void:
	if $Overlay.visible and event.is_action_pressed("ui_cancel"):
		_close_dialog()
		get_viewport().set_input_as_handled()

func _continue() -> void:
	if GameState.has_saved_game():
		ArenaLoading.open_arena(true)
	else:
		_focus_default()
