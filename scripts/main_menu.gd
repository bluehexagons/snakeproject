extends Control

const GUIDE = """Hold WASD, arrows, the left stick or D-pad to steer. You can also drag on the arena or hold the left mouse button to aim.

Eat gold gems to grow. Faster pickups score more. Lunge straight into gray rocks after a pickup to break them.

Avoid walls, red rocks and red body pieces. Keep moving once you start. Stopping for three seconds ends the run.

Esc / Start   Pause menu
Space   Quick pause
F / Y   Switch camera"""

const SHORT_GUIDE = """Steer with WASD, arrows, stick or D-pad. Hold left click or drag to aim.
Grab gold gems. Avoid walls and red pieces. Keep moving!
Esc / Start   Menu     Space   Pause     F / Y   Camera"""

@onready var menu: VBoxContainer = $Menu
@onready var actions: VBoxContainer = $Menu/Actions
@onready var continue_button: Button = $Menu/Actions/Continue
@onready var new_game_button: Button = $Menu/Actions/NewGame
@onready var help_button: Button = $Menu/Actions/Help
@onready var snake: Node3D = $Snake
@onready var dialog: PanelContainer = $Overlay/Dialog
@onready var content: VBoxContainer = $Overlay/Dialog/Padding/Content
@onready var back_button: Button = $Overlay/Dialog/Padding/Content/Back
var return_focus: Button
var wide: bool

# Small, irregular gusts leave silence between phrases. Use a separate
# random sequence so listening on the menu never changes an arena layout.
const WIND_NOTES := [-5, 0, 2, 4, 7, 9, 12]
var wind := RandomNumberGenerator.new()
var wind_index := 0
var notes_left := 0

var previous_auto_accept_quit: bool

func _enter_tree() -> void:
	previous_auto_accept_quit = get_tree().auto_accept_quit
	get_tree().auto_accept_quit = false

func _exit_tree() -> void:
	get_tree().auto_accept_quit = previous_auto_accept_quit

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready():
		SoundFx.quit_game()

func _ready() -> void:
	resized.connect(_layout)
	$Menu/Actions/Quit.visible = not OS.has_feature("web")
	$Menu/Best/Score.text = "Best score   %d" % GameState.get_best_score()
	# Embedded games can have a working in-memory filesystem without
	# permission to keep it when the player closes the tab.
	$Menu/Temporary.visible = OS.has_feature("web") and not OS.is_userfs_persistent()
	$Version.text = "v%s" % ProjectSettings.get_setting("application/config/version")
	continue_button.pressed.connect(_continue)
	new_game_button.pressed.connect(on_new_game_pressed)
	help_button.pressed.connect(_show_guide)
	$Menu/Actions/Quit.pressed.connect(SoundFx.quit_game)
	back_button.pressed.connect(_close_dialog)
	content.get_node("Replace").pressed.connect(ArenaLoading.open_arena.bind(false))
	dialog.minimum_size_changed.connect(_center_dialog)
	menu.minimum_size_changed.connect(_position_menu)
	_refresh_actions()
	_layout()
	_focus_default.call_deferred()
	$Wind.timeout.connect(_wind_chime)
	$Wind.start(3.5)

func _wind_chime() -> void:
	if menu.visible and get_window().has_focus() and SoundFx.can_autoplay and not SoundFx.muted:
		if notes_left == 0:
			notes_left = wind.randi_range(2, 4)
			wind_index = wind.randi_range(0, 3)
		else:
			wind_index = (wind_index + wind.randi_range(1, 3)) % WIND_NOTES.size()
		SoundFx.play(SoundFx.Cue.WIND, wind.randf_range(0.16, 0.28), WIND_NOTES[wind_index])
		notes_left -= 1
	else:
		notes_left = 0
	$Wind.start(wind.randf_range(0.13, 0.61) if notes_left else wind.randf_range(11.0, 23.0))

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
	var center := Vector2(size.x * 0.294, size.y * 0.5)
	var art_area := Rect2(size.x * 0.49, size.y * 0.095, size.x * 0.44, size.y * 0.81)
	if not wide:
		var room := size.y - extent.y - 46
		var height := minf(room, size.x * 0.72)
		if height < 135:
			height = 0
		center = Vector2(size.x * 0.5, (size.y + height - 20) * 0.5 if height else (size.y + 60) * 0.5)
		art_area = Rect2(0, center.y - extent.y * 0.5 - height - 8, size.x, height)
	menu.position = (center - extent * 0.5).round()
	snake.fit_area(art_area, size)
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
	SoundFx.play(SoundFx.Cue.UI, 0.45, 4)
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
	SoundFx.play(SoundFx.Cue.UI, 0.41, -3)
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
