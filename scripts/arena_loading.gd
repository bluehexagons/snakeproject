extends CanvasLayer

signal transition_finished

const ARENA_PATH = "res://scenes/main.tscn"
const MENU_PATH = "res://scenes/main_menu.tscn"
const COVER_DURATION = 0.18
const REVEAL_DURATION = 0.26
const MIN_COVERED_MSEC = 110

@onready var screen: Control = $Screen
@onready var panel: Panel = $Screen/Center/Panel
@onready var status_label: Label = $Screen/Center/Panel/Content/Status
@onready var activity: Control = $Screen/Center/Panel/Content/Activity
@onready var back_button: Button = $Screen/Center/Panel/Content/Back

var previous_focus: Control
var was_paused := false
var lost_focus := false

func _ready() -> void:
	# The editor loads autoload scenes before importing SVGs on a fresh checkout.
	screen.theme = load("res://resources/arena_theme.tres")
	back_button.pressed.connect(_dismiss_error)
	screen.resized.connect(_fit_panel)
	panel.resized.connect(_fit_panel)
	set_process_input(false)

func is_transitioning() -> bool:
	return screen.visible

func open_arena(resume: bool) -> void:
	var status := "Restoring your run…" if resume else "Preparing the arena…"
	_change_scene(ARENA_PATH, status, not resume)

func open_main_menu() -> void:
	_change_scene(MENU_PATH, "Returning to the main menu…", false)

func _change_scene(path: String, status: String, clear_save: bool) -> void:
	if is_transitioning():
		return

	var tree := get_tree()
	was_paused = tree.paused
	lost_focus = false
	previous_focus = get_viewport().gui_get_focus_owner()
	if is_instance_valid(previous_focus):
		previous_focus.release_focus()

	tree.paused = true
	set_process_input(true)
	status_label.text = status
	back_button.hide()
	activity.show()
	screen.modulate.a = 0.0
	screen.show()
	_fit_panel()
	if path == ARENA_PATH:
		SoundFx.play(SoundFx.Cue.BREEZE, 0.70 if clear_save else 0.54)
	else:
		SoundFx.play(SoundFx.Cue.WIND, 0.54, -5)

	await _fade_screen(1.0, COVER_DURATION)
	var covered_at := Time.get_ticks_msec()
	# Present the opaque screen before a synchronous Web load or scene setup.
	await tree.process_frame
	await tree.process_frame
	var destination := await _load_scene(path)
	var remaining_msec := MIN_COVERED_MSEC - (Time.get_ticks_msec() - covered_at)
	if remaining_msec > 0:
		await tree.create_timer(remaining_msec / 1000.0, true, false, true).timeout

	if destination == null:
		_show_error("Couldn't load the next screen.")
		return
	if clear_save and not GameState.delete_save_game():
		_show_error("Couldn't clear the saved run.")
		return
	if tree.change_scene_to_packed(destination) != OK:
		_show_error("Couldn't open the next screen.")
		return

	await tree.scene_changed
	await tree.process_frame
	Engine.time_scale = 1.0
	await _fade_screen(0.0, REVEAL_DURATION)
	var new_scene := tree.current_scene
	_close_screen(false)
	previous_focus = null
	if lost_focus and is_instance_valid(new_scene) and path == ARENA_PATH:
		new_scene.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	transition_finished.emit.call_deferred()

func _fit_panel() -> void:
	var available := screen.size - Vector2(24, 24)
	panel.pivot_offset = panel.size * 0.5
	var fit := available / panel.size
	panel.scale = Vector2.ONE * clampf(minf(fit.x, fit.y), 0.01, 1.0)

func _fade_screen(alpha: float, duration: float) -> Signal:
	var tween := create_tween().set_ignore_time_scale(true)
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(screen, "modulate:a", alpha, duration)
	return tween.finished

func _load_scene(path: String) -> PackedScene:
	if path == MENU_PATH or OS.has_feature("web"):
		return ResourceLoader.load(path, "PackedScene") as PackedScene
	if ResourceLoader.load_threaded_request(path, "PackedScene") != OK:
		return null
	var status := ResourceLoader.load_threaded_get_status(path)
	while status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await get_tree().process_frame
		status = ResourceLoader.load_threaded_get_status(path)
	if status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		return null
	return ResourceLoader.load_threaded_get(path) as PackedScene

func _show_error(message: String) -> void:
	status_label.text = message
	activity.hide()
	back_button.show()
	back_button.grab_focus()

func _dismiss_error() -> void:
	SoundFx.play(SoundFx.Cue.UI, 0.45, -5)
	# Keep input blocked while the recovery screen fades away.
	back_button.hide()
	await _fade_screen(0.0, COVER_DURATION)
	_close_screen(was_paused)
	if is_instance_valid(previous_focus) and previous_focus.is_visible_in_tree():
		previous_focus.grab_focus()
	previous_focus = null
	transition_finished.emit.call_deferred()

func _close_screen(paused: bool) -> void:
	screen.hide()
	set_process_input(false)
	get_tree().paused = paused

func _input(event: InputEvent) -> void:
	if not back_button.visible:
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_dismiss_error()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready() and is_transitioning():
		lost_focus = true
