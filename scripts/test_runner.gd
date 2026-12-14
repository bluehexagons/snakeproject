extends Node

const LOAD_TARGETS = [
	"res://scripts/debug_telemetry.gd",
	"res://scripts/game_camera.gd",
	"res://scripts/game_manager.gd",
	"res://scripts/game_state.gd",
	"res://scripts/food.gd",
	"res://scripts/physics_object.gd",
	"res://scripts/physics_constants.gd",
	"res://scripts/segment_constants.gd",
	"res://scripts/sound_fx.gd",
	"res://scripts/player.gd",
	"res://scripts/segment.gd",
	"res://scripts/rock.gd",
	"res://scenes/player.tscn",
	"res://scenes/segment.tscn",
	"res://scenes/rock.tscn",
	"res://scenes/main.tscn",
	"res://scenes/main_menu.tscn",
	"res://scenes/arena_loading.tscn",
]

const ROCK_SCENE = preload("res://scenes/rock.tscn")
const PLAYER_SCENE = preload("res://scenes/player.tscn")
const SEGMENT_SCENE = preload("res://scenes/segment.tscn")

class FailingSave:
	extends "res://scripts/game_state.gd"
	var fail_promotion = false
	func _promote_save(directory: DirAccess, source: String, destination: String) -> Error:
		if fail_promotion:
			return ERR_CANT_CREATE
		return super(directory, source, destination)

func _ready() -> void:
	call_deferred("run")

func run() -> void:
	if GameState.save_file_path.begins_with("user://"):
		push_error("Run tests using scripts/verify_project.py to isolate player saves")
		get_tree().quit(1)
		return
	var failed := false
	if not GameState.is_supported_save_version(1) or not GameState.is_supported_save_version(1.0):
		push_error("Save version validation rejected a supported numeric version")
		failed = true
	if GameState.is_supported_save_version(0.5) or GameState.is_supported_save_version("1"):
		push_error("Save version validation accepted an invalid version")
		failed = true
	if not GameState.is_valid_saved_score(0) or not GameState.is_valid_saved_score(1.0):
		push_error("Save score validation rejected a supported numeric score")
		failed = true
	if GameState.is_valid_saved_score(-1) or GameState.is_valid_saved_score(1.5) or GameState.is_valid_saved_score("1"):
		push_error("Save score validation accepted an invalid score")
		failed = true
	if not GameState.is_valid_saved_vector({"x": 1, "y": 2.0, "z": -3}):
		push_error("Save vector validation rejected a supported vector")
		failed = true
	if GameState.is_valid_saved_vector({"x": 1001, "y": 0, "z": 0}) or GameState.is_valid_saved_vector({"x": "1", "y": 0, "z": 0}):
		push_error("Save vector validation accepted an invalid vector")
		failed = true

	if not _check_save_validation():
		failed = true
	if not _check_reload_recovery():
		failed = true
	if not _check_interrupted_save():
		failed = true
	if not _check_corrupt_primary():
		failed = true
	if not _check_wind():
		failed = true
	if not _check_chimes():
		failed = true
	if not _check_impact_audio():
		failed = true

	for path in LOAD_TARGETS:
		var resource := load(path)
		if resource == null:
			push_error("Failed to load %s" % path)
			failed = true

	if not is_equal_approx(Player.calculate_max_speed(1.0), Player.BASE_MAX_SPEED):
		push_error("Player base speed limit did not use the unboosted cap")
		failed = true
	if not is_equal_approx(Player.calculate_max_speed(2.0), PhysicsConstants.PLAYER_MAX_SPEED):
		push_error("Player boosted speed limit did not respect the absolute cap")
		failed = true

	var ultra_hd := DisplayScale.scale_for_size(Vector2i(3840, 2160), 1.0)
	if ultra_hd < 2.5 or ultra_hd > 3.0 or ultra_hd != DisplayScale.scale_for_size(Vector2i(2160, 3840), 1.0):
		push_error("Large displays need readable controls in either orientation")
		failed = true
	if DisplayScale.scale_for_size(Vector2i(1170, 2532), 3.0) != 3.0 or DisplayScale.scale_for_size(Vector2i(1280, 720), 1.0) != 1.0:
		push_error("Display scaling changed phone touch targets or the default window")
		failed = true

	# A quarter circumference brings the crown to the front of the ball.
	var travel := Vector3.RIGHT * (0.35 * PI * 0.5)
	var turn := RollingGlass.roll_step(travel, 0.35)
	if not (turn * Vector3.UP).is_equal_approx(Vector3.RIGHT) or not (
			RollingGlass.roll_step(-travel, 0.35) * turn).is_equal_approx(Basis.IDENTITY):
		push_error("Rolling a bead forward and back did not retrace the surface")
		failed = true
	if not RollingGlass.roll_step(Vector3.DOWN, 0.4).is_equal_approx(Basis.IDENTITY):
		push_error("Vertical bounce rotated the glass surface")
		failed = true

	var rotated_ground_basis = Basis(Vector3.FORWARD, PI * 0.5)
	var local_ground_normal = rotated_ground_basis.inverse() * Vector3.UP
	if not PhysicsObject.is_ground_contact(local_ground_normal, rotated_ground_basis):
		push_error("Ground contact detection did not transform a rotating body's local normal")
		failed = true
	var stationary_separation = PhysicsObject.calculate_proximity_force(
		Vector3.RIGHT, 0.6, 1.2, 110.0, 2.0, Vector3.ZERO, 6.0
	)
	var approaching_separation = PhysicsObject.calculate_proximity_force(
		Vector3.RIGHT, 0.6, 1.2, 110.0, 2.0, Vector3.LEFT, 6.0
	)
	var departing_separation = PhysicsObject.calculate_proximity_force(
		Vector3.RIGHT, 0.6, 1.2, 110.0, 2.0, Vector3.RIGHT, 6.0
	)
	if approaching_separation.x >= stationary_separation.x or departing_separation.x <= stationary_separation.x or departing_separation.x > 0.0:
		push_error("Proximity damping did not resist closing motion and release separating bodies")
		failed = true

	var test_rock = ROCK_SCENE.instantiate()
	add_child(test_rock)
	test_rock.setup_rock(Vector3(2, 0, 3))
	test_rock._physics_process(0.12)
	var saved_scale = test_rock.mesh.scale
	var saved_velocity = test_rock.linear_velocity
	var saved_gravity = test_rock.gravity_scale
	var saved_rock_data = test_rock.get_save_data()
	test_rock.position = Vector3.ZERO
	test_rock.restore_from_save_data(saved_rock_data)
	if not test_rock.global_position.is_equal_approx(Vector3(2, Rock.SPAWN_HEIGHT, 3)) or not test_rock.linear_velocity.is_equal_approx(saved_velocity):
		push_error("Rock restore did not preserve its saved position and drop velocity")
		failed = true
	if not test_rock.is_spawning or not test_rock.mesh.scale.is_equal_approx(saved_scale) or not is_equal_approx(test_rock.gravity_scale, saved_gravity) or not test_rock.landing_marker.visible:
		push_error("Rock restore skipped its saved entrance animation")
		failed = true
	var legacy_rock_data = saved_rock_data.duplicate(true)
	legacy_rock_data.position.y = 13.0
	legacy_rock_data.spawn_timer = 0.6
	legacy_rock_data.current_scale = 1.2
	test_rock.restore_from_save_data(legacy_rock_data)
	if not test_rock.is_spawning or not test_rock.landing_marker.visible or not test_rock.collision_shape.scale.is_equal_approx(Vector3.ONE):
		push_error("An older save interrupted its airborne rock or restored an oversized collider")
		failed = true
	legacy_rock_data.erase("is_spawning")
	legacy_rock_data.erase("spawn_timer")
	test_rock.restore_from_save_data(legacy_rock_data)
	if test_rock.is_spawning or not is_equal_approx(test_rock.current_scale, 1.0) or test_rock.landing_marker.visible:
		push_error("Legacy rock save did not restore as a full-sized rock")
		failed = true
	test_rock.queue_free()
	await get_tree().process_frame

	var main_scene := load("res://scenes/main.tscn")
	if main_scene and main_scene is PackedScene:
		var main: Node = main_scene.instantiate()
		add_child(main)
		for i in 5:
			await get_tree().physics_frame
		if not is_instance_valid(main.player) or main.player.global_position.y < 0.2:
			push_error("Fresh player spawn intersected or fell through the ground")
			failed = true
		main.queue_free()
		await get_tree().process_frame

	if failed:
		get_tree().quit(1)
		return

	if not await _check_arena_loading():
		get_tree().quit(1)
		return

	print("Smoke test passed")
	SoundFx.quit_game()

func _check_menu_snake(snake: Node3D) -> bool:
	if snake.chain.size() < 3 or snake.chain[1].get_active_material(0) == snake.chain[2].get_active_material(0):
		push_error("Menu beads need independent rolling materials")
		return false
	var first: Basis = snake.chain[1].get_active_material(0).get_shader_parameter("skin_basis")
	var second: Basis = snake.chain[2].get_active_material(0).get_shader_parameter("skin_basis")
	if first.is_equal_approx(second):
		push_error("The initial scale orientation repeated on adjacent beads")
		return false
	var eyes: MeshInstance3D = snake.head.get_node("Eyes")
	for piece: MeshInstance3D in [snake.head, eyes, snake.head.get_node("Diadem"),
			snake.chain[1], snake.gem, snake.gem.get_node("Orbit")]:
		var mesh := piece.mesh as ArrayMesh
		if not mesh or mesh.get_surface_count() != 1 or not piece.get_active_material(0) is ShaderMaterial:
			push_error("Missing Blender mesh or procedural material on %s" % piece.name)
			return false
		if piece == eyes or piece == snake.chain[1]:
			if not (mesh.surface_get_format(0) & Mesh.ARRAY_FORMAT_TEX_UV):
				push_error("Inlay coordinates missing from %s" % piece.name)
				return false
	if not snake.find_children("*", "CollisionObject3D", true, false).is_empty():
		push_error("The menu loaded gameplay colliders with the artwork")
		return false
	# Check adjacent spheres throughout the idle cycle, including both extremes.
	for step in 32:
		snake._pose(TAU * step / (32.0 * snake.IDLE_RATE))
		var previous: RollingGlass = snake.head
		for index in range(1, snake.chain.size()):
			var bead: RollingGlass = snake.chain[index]
			var clearance := previous.radius * previous.scale.x + bead.radius * bead.scale.x
			if previous.position.distance_to(bead.position) < clearance:
				push_error("Menu bead %d intersects its neighbor" % index)
				return false
			previous = bead
	return true

func _check_arena_loading() -> bool:
	var tree := get_tree()
	# Keep the runner in the tree while the game's entry points change scenes.
	tree.current_scene = null
	if tree.change_scene_to_file("res://scenes/main_menu.tscn") != OK:
		push_error("Could not open the main menu for the loading transition check")
		return false
	await tree.scene_changed
	await tree.process_frame
	var menu := tree.current_scene
	if not _check_menu_snake(menu.snake):
		return false
	menu.help_button.pressed.emit()
	if not menu.back_button.has_focus() or menu.new_game_button.is_visible_in_tree():
		push_error("The guide did not take menu focus")
		return false
	menu.back_button.pressed.emit()
	if not menu.help_button.has_focus():
		push_error("Back did not return to How to Play")
		return false
	menu.get_node("Sound").pressed.emit()
	if not SoundFx.muted:
		push_error("Sound button did not mute")
		return false
	menu.on_new_game_pressed()
	if not ArenaLoading.screen.visible or not tree.paused:
		push_error("New Game did not show the loading screen and suspend the old scene")
		return false
	await ArenaLoading.transition_finished
	var arena := tree.current_scene
	if ArenaLoading.screen.visible or tree.paused or arena.score != 0:
		push_error("New Game did not hand control to a fresh arena")
		return false

	if arena.score_popups.get_child_count() or arena.find_child("PickupBurst", true, false):
		push_error("Pickup effects from loading survived the reveal")
		return false
	var air := arena.get_node("GameplayContainer/Air")
	var initial_rotation: Vector3 = air.key.rotation
	await tree.process_frame
	await tree.process_frame
	if not air.multimesh or air.elapsed <= 0.0 or air.key.rotation.is_equal_approx(initial_rotation):
		push_error("The arena wind and lights did not start")
		return false

	arena.player.facing_direction = Vector3.RIGHT
	arena.player.has_started_moving = true
	arena.player.stuck_elapsed = 1.5
	arena.camera.toggle_view()
	arena.player.rocks_broken = 2
	arena.update_score(87)
	arena.return_to_main_menu()
	if not ArenaLoading.is_transitioning() or not tree.paused:
		push_error("Returning to the main menu did not cover and suspend the arena")
		return false
	await ArenaLoading.transition_finished
	menu = tree.current_scene
	menu.on_new_game_pressed()
	if not menu.back_button.has_focus() or ArenaLoading.is_transitioning() or not SoundFx.muted:
		push_error("New Game bypassed Cancel or returning to the menu reset sound")
		return false
	menu.back_button.pressed.emit()
	if not menu.new_game_button.has_focus() or GameState.load_game_state().score != 87:
		push_error("Cancel did not keep the saved run and restore New Game focus")
		return false
	menu.get_node("Sound").pressed.emit()
	menu.continue_button.pressed.emit()
	await ArenaLoading.transition_finished
	arena = tree.current_scene
	if arena.score != 87 or tree.paused or not arena.camera.is_third_person:
		push_error("Continue did not restore the saved run through the loading screen")
		return false

	if not arena.is_new_best or arena.player.rocks_broken != 2:
		push_error("Continue lost the record or rock count")
		return false
	if arena.session_mode != arena.SessionMode.QUICK_PAUSED or arena.ui.steering.steering_enabled:
		push_error("Restoring a saved run did not wait for the player")
		return false
	if not (-arena.player.mesh_instance.basis.z).is_equal_approx(Vector3.RIGHT):
		push_error("The paused head did not face the saved direction")
		return false
	air = arena.get_node("GameplayContainer/Air")
	var paused_air: float = air.elapsed
	var paused_view: Transform3D = arena.camera.get_camera_transform()
	var saved_position: Vector3 = arena.player.position
	for frame in 4:
		await tree.physics_frame
	if air.elapsed != paused_air or not arena.camera.get_camera_transform().is_equal_approx(paused_view):
		push_error("Wind or camera tracking advanced in quick pause")
		return false
	if not arena.player.position.is_equal_approx(saved_position) or not is_equal_approx(arena.player.stuck_elapsed, 1.5):
		push_error("A continued run advanced while waiting for Resume")
		return false
	arena.ui.pause_requested.emit()
	if arena.session_mode != arena.SessionMode.PLAYING:
		push_error("Resume did not start the restored run")
		return false
	arena.game_over()
	var results := arena.get_node("UI/GameOverMenu/VBoxContainer")
	if results.get_node("Record/SummaryLabel").text != "New best score" or not results.get_node("RunStats").text.ends_with("2"):
		push_error("The recap did not show the restored record and broken rocks")
		return false
	arena.ui.on_retry_pressed()
	await ArenaLoading.transition_finished
	if ArenaLoading.screen.visible or tree.paused or tree.current_scene.score != 0 or Engine.time_scale != 1.0:
		push_error("Retry did not hand control to a fresh arena at normal speed")
		return false

	if tree.current_scene.is_new_best or tree.current_scene.player.rocks_broken != 0:
		push_error("Retry kept the previous run's stats")
		return false

	# Let the new arena tick and leave it through the normal scene-change path
	# before shutting down the engine.
	await tree.physics_frame
	tree.current_scene.return_to_main_menu()
	await ArenaLoading.transition_finished
	await tree.process_frame
	return true


func _check_wind() -> bool:
	var wind := SoundFx._wind
	var clip := wind.stream as AudioStreamWAV
	if not wind.playing or not clip or not clip.stereo or clip.format != AudioStreamWAV.FORMAT_16_BITS:
		push_error("The stereo wind loop did not start")
		return false
	var pcm := clip.data
	if clip.loop_mode != AudioStreamWAV.LOOP_FORWARD or clip.loop_begin != 0 or clip.loop_end * 4 != pcm.size():
		push_error("Wind loop boundaries must cover the full stereo sample")
		return false
	for channel in [0, 2]:
		var peak := 0
		var max_step := 0
		var previous := pcm.decode_s16(channel)
		for offset in range(channel + 4, pcm.size(), 4):
			var sample := pcm.decode_s16(offset)
			peak = maxi(peak, absi(sample))
			max_step = maxi(max_step, absi(sample - previous))
			previous = sample
		if peak < 1024 or peak >= 32767 or absi(previous - pcm.decode_s16(channel)) > max_step:
			push_error("Wind channel is silent, clipped or discontinuous at the join")
			return false

	var tapered := GlassWind.render(true).data
	if tapered.size() != pcm.size() or tapered.decode_u32(0) != 0 or tapered.decode_u32(tapered.size() - 4) != 0:
		push_error("The Web wind sample must start and end at silence")
		return false
	if tapered.count(0) == tapered.size():
		push_error("Empty Web wind sample")
		return false

	SoundFx.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	SoundFx.play(SoundFx.Cue.WARNING)
	var silent := not wind.playing and not SoundFx._alert.playing
	SoundFx.notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	if not silent or not wind.playing or SoundFx.muted:
		push_error("Focus change did not suspend and restore ambience")
		return false
	return true

func _check_chimes() -> bool:
	for cue in SoundFx.Cue.values():
		var clip: AudioStreamWAV = SoundFx._clips[cue]
		var pcm := clip.data
		if not clip.stereo or clip.format != AudioStreamWAV.FORMAT_16_BITS or pcm.is_empty() or pcm.size() % 4 != 0:
			push_error("Invalid stereo chime for %s" % SoundFx.Cue.keys()[cue])
			return false
		if pcm.decode_u32(0) != 0 or pcm.decode_u32(pcm.size() - 4) != 0:
			push_error("Chime did not fade to silence")
			return false

	# The pickup's last oscillator ends at 1.1s. Its remaining sound
	# should come from the room, with different returns in each ear.
	var pickup: AudioStreamWAV = SoundFx._clips[SoundFx.Cue.PICKUP]
	var data := pickup.data
	var width := 0
	for i in range(roundi(pickup.mix_rate * 1.2) * 4, data.size(), 64):
		width = maxi(width, absi(data.decode_s16(i) - data.decode_s16(i + 2)))
	if width < 32:
		push_error("The pickup lost its stereo echo")
		return false

	for voice in SoundFx._cue_voices:
		SoundFx.play(SoundFx.Cue.PICKUP)
	SoundFx.play(SoundFx.Cue.WARNING)
	var warning := SoundFx._alert.playing and SoundFx._alert.stream == SoundFx._clips[SoundFx.Cue.WARNING]
	SoundFx.play(SoundFx.Cue.LOSS)
	var loss := SoundFx._alert.playing and SoundFx._alert.stream == SoundFx._clips[SoundFx.Cue.LOSS]
	SoundFx.play(SoundFx.Cue.BODY_TAP)
	SoundFx.set_muted(true)
	SoundFx.play(SoundFx.Cue.WIND)
	SoundFx.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	SoundFx.notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	var quiet := not SoundFx._alert.playing and not SoundFx._wind.playing
	for voice in SoundFx._cue_voices + SoundFx._impact_voices:
		quiet = quiet and not voice.playing
	SoundFx.set_muted(false)
	if not warning or not loss or not quiet or not SoundFx._wind.playing:
		push_error("Alert priority or immediate muting failed in a busy mix")
		return false
	return true

func _check_impact_audio() -> bool:
	var body := Node.new()
	var light_rock := Node.new()
	var heavy_rock := Node.new()
	for node in [body, light_rock, heavy_rock]:
		node.add_to_group("physics_object")
		add_child(node)
	light_rock.add_to_group("rock")
	heavy_rock.add_to_group("rock")

	var voices := SoundFx._impact_voices
	SoundFx.queue_impact(body, light_rock, 0.55)
	SoundFx._process(0.0)
	var quiet_contact_is_silent := not voices[0].playing
	SoundFx.queue_impact(body, light_rock, 1.1)
	SoundFx._process(0.0)
	SoundFx.queue_impact(body, heavy_rock, 5.0)
	SoundFx._process(0.0)
	SoundFx.queue_impact(heavy_rock, body, 5.0)
	SoundFx._process(0.0)
	var distinct := voices[0].playing and voices[1].playing and not voices[2].playing
	var responsive := voices[1].volume_linear > voices[0].volume_linear and voices[1].pitch_scale < voices[0].pitch_scale
	for voice in voices:
		voice.stop()
	body.free()
	light_rock.free()
	heavy_rock.free()
	if not quiet_contact_is_silent or not distinct or not responsive:
		push_error("Impact audio failed its threshold, pair deduplication, or gain and pitch response")
		return false
	return true

func _check_save_validation() -> bool:
	var valid = {
		"score": 10,
		"player_state": {"position": {"x": 0, "y": 0.5, "z": 0}},
	}
	if not GameState.is_valid_save_data(valid):
		push_error("Minimal legacy save was rejected")
		return false
	var cases: Array[Dictionary] = []
	for field in ["food_eaten", "rocks_broken", "current_speed_boost", "current_scale", "ground_contact_timer",
			"is_grounded", "has_started_moving", "stuck_elapsed", "pending_pickup_impulse",
			"pickup_speed_bonus", "digestion_timer"]:
		var malformed = valid.duplicate(true)
		malformed.player_state[field] = {}
		cases.append(malformed)
	for count in [-1, 1.5, 2147483648]:
		var malformed = valid.duplicate(true)
		malformed.player_state.food_eaten = count
		cases.append(malformed)
	for elapsed in [-1.0, Player.STUCK_TIMEOUT]:
		var malformed = valid.duplicate(true)
		malformed.player_state.stuck_elapsed = elapsed
		cases.append(malformed)
	for value in [NAN, INF]:
		var malformed = valid.duplicate(true)
		malformed.player_state.current_speed_boost = value
		if GameState.is_valid_save_data(malformed):
			push_error("Non-finite speed boost was accepted")
			return false
	for entry in [
		{"segments": [{"position": {"x": 0, "y": 0.35, "z": 0}, "growth": []}]},
		{"segments": [{"position": {"x": 0, "y": 0.35, "z": 0}, "is_solid": "true"}]},
		{"segments": [{"position": {"x": 0, "y": 0.35, "z": 0}, "path_target": {}}]},
		{"pickup_speed_bonus": Player.MAX_PICKUP_BOOST + 1.0},
		{"pending_pickup_impulse": -1.0},
		{"digestion_timer": Player.DIGESTION_DURATION},
		{"motion_sample": {"start": {"x": 0, "y": 0, "z": 0}, "elapsed": Player.STUCK_CHECK_INTERVAL}},
		{"motion_sample": {"start": {"x": "bad", "y": 0, "z": 0}, "elapsed": 0.1}},
		{"trail": [{"x": "bad", "y": 0, "z": 0}]},
	]:
		var malformed = valid.duplicate(true)
		malformed.player_state.merge(entry)
		cases.append(malformed)
	for entry in [
		{"rocks": [{"position": {"x": 0, "y": 1, "z": 0}, "current_scale": {}}]},
		{"rocks": [{"position": {"x": 0, "y": 1, "z": 0}, "is_dangerous": "false"}]},
		{"rocks": [{"position": {"x": 0, "y": 1, "z": 0}, "is_spawning": "false"}]},
		{"rocks": [{"position": {"x": 0, "y": 1, "z": 0}, "spawn_timer": {}}]},
		{"food_positions": [null]},
		{"angled_view": "false"},
		{"is_new_best": "false"},
	]:
		var malformed = valid.duplicate(true)
		malformed.merge(entry)
		cases.append(malformed)
	for malformed in cases:
		if GameState.save_game_state(malformed):
			push_error("Save writer accepted invalid game data")
			return false
		if not _write_fixture(GameState.save_file_path, JSON.stringify(malformed)):
			push_error("Failed to write malformed-save fixture")
			return false
		if GameState.is_valid_save_data(malformed) or GameState.has_saved_game():
			push_error("Malformed save was accepted by validation or Continue")
			return false
	if not GameState.save_game_state(valid) or not GameState.has_saved_game():
		push_error("Continue rejected a valid legacy save")
		return false
	return GameState.delete_save_game()

func _check_reload_recovery() -> bool:
	var storage = load("res://scripts/game_state.gd").new()
	var directory: String = GameState.save_file_path.get_base_dir()
	storage.save_file_path = directory.path_join("reload.dat")
	storage.best_score_file_path = directory.path_join("reload-best.dat")
	var run := {"score": 20, "player_state": {"position": {"x": 0, "y": 0.5, "z": 0}}}
	var pending := {"run": run, "best": 20, "saved_at": Time.get_unix_time_from_system()}
	storage._recover_checkpoint(JSON.stringify(pending))
	var passed: bool = storage.load_game_state().get("score") == 20 and storage.get_best_score() == 20
	storage._recover_checkpoint(null)
	storage._recover_checkpoint("broken")
	storage._recover_checkpoint(JSON.stringify({"run": {}, "best": 200, "saved_at": pending.saved_at}))
	passed = passed and storage.get_best_score() == 20 and storage.has_saved_game()
	pending.run = null
	pending.saved_at = 1
	storage._recover_checkpoint(JSON.stringify(pending))
	passed = passed and storage.has_saved_game()
	pending.saved_at = Time.get_unix_time_from_system()
	storage._recover_checkpoint(JSON.stringify(pending))
	passed = passed and not storage.has_saved_game() and storage.get_best_score() == 20
	storage.free()
	if not passed:
		push_error("Reload recovery lost a checkpoint, trusted invalid data or restored a finished run")
	return passed

func _check_interrupted_save() -> bool:
	var storage = FailingSave.new()
	storage.save_file_path = GameState.save_file_path.get_base_dir().path_join("failure-save.dat")
	storage.best_score_file_path = GameState.save_file_path.get_base_dir().path_join("failure-best.dat")
	var original = {"score": 10, "player_state": {"position": {"x": 0, "y": 0.5, "z": 0}}}
	var newer = original.duplicate()
	newer.score = 20
	var passed = storage.save_game_state(original) and storage.save_best_score(10)
	storage.fail_promotion = true
	passed = not storage.save_game_state(newer) and passed
	passed = not storage.save_best_score(20) and passed
	# A missing primary after failed promotion must be recoverable by both
	# Continue and the gameplay loader, including after restarting the process.
	var recovered = load("res://scripts/game_state.gd").new()
	recovered.save_file_path = storage.save_file_path
	recovered.best_score_file_path = storage.best_score_file_path
	passed = recovered.has_saved_game() and recovered.load_game_state().get("score") == 10 and recovered.get_best_score() == 10 and passed
	passed = recovered.delete_save_game() and not recovered.has_saved_game() and passed
	passed = not FileAccess.file_exists(storage.save_file_path + ".tmp") and not FileAccess.file_exists(storage.save_file_path + ".bak") and passed
	storage.fail_promotion = false
	passed = storage.save_game_state(original) and storage.save_best_score(30) and passed
	passed = storage.get_best_score() == 30 and storage.delete_save_game() and passed
	storage.free()
	recovered.free()
	if not passed:
		push_error("Interrupted save recovery, cleanup, or subsequent write failed")
	return passed

func _check_corrupt_primary() -> bool:
	var storage = FailingSave.new()
	var directory = GameState.save_file_path.get_base_dir()
	storage.save_file_path = directory.path_join("corrupt-save.dat")
	storage.best_score_file_path = directory.path_join("corrupt-best.dat")
	var original = {"score": 10, "player_state": {"position": {"x": 0, "y": 0.5, "z": 0}}}
	var newer = original.duplicate()
	newer.score = 20
	var passed = storage.save_game_state(original) and storage.save_game_state(newer)
	passed = (storage.save_best_score(10) and storage.save_best_score(20)) and passed
	passed = _write_fixture(storage.save_file_path, '{"score": 20}') and passed
	passed = storage.has_saved_game() and storage.load_game_state().get("score") == 10 and passed
	passed = _write_fixture(storage.save_file_path, "{") and passed
	passed = _write_fixture(storage.best_score_file_path, "broken") and passed
	passed = storage.has_saved_game() and storage.load_game_state().get("score") == 10 and passed
	passed = storage.get_best_score() == 10 and passed
	# A failed write after recovery must leave the last valid copy intact.
	storage.fail_promotion = true
	passed = not storage.save_game_state(newer) and not storage.save_best_score(20) and passed
	passed = storage.load_game_state().get("score") == 10 and storage.get_best_score() == 10 and passed
	storage.fail_promotion = false
	passed = storage.save_game_state(newer) and storage.save_best_score(20) and passed
	passed = storage.load_game_state().get("score") == 20 and storage.get_best_score() == 20 and passed
	storage.free()
	if not passed:
		push_error("Corrupt primary hid a valid backup or a subsequent write lost recovery data")
	return passed

func _write_fixture(path: String, contents: String) -> bool:
	var file = FileAccess.open(path, FileAccess.WRITE)
	if not file:
		return false
	file.store_string(contents)
	file.flush()
	return file.get_error() == OK
