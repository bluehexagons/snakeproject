extends SceneTree

var output: String

func _initialize() -> void:
	_render.call_deferred()

func _render() -> void:
	var args := OS.get_cmdline_user_args()
	var saves := root.get_node("GameState")
	if (args.is_empty() or not DirAccess.dir_exists_absolute(args[0])
			or saves.save_file_path.begins_with("user://") or saves.has_saved_game()):
		printerr("Use an isolated test save and supply an existing output directory.")
		quit(1)
		return
	output = args[0]
	await _cover()
	root.size = Vector2i(1920, 1080)
	change_scene_to_file("res://scenes/main_menu.tscn")
	await scene_changed
	await _capture("03-menu", 20)
	await _play()
	root.get_node("SoundFx").quit_game()

func _capture(name: String, frames: int) -> void:
	for frame in frames:
		await RenderingServer.frame_post_draw
	var file := output.path_join(name + ".png")
	var image := root.get_texture().get_image()
	var expected := Vector2i(1260, 1000) if name == "cover" else Vector2i(1920, 1080)
	if image.get_size() != expected:
		push_error("Expected %s pixels for %s. Check the display size." % [expected, name])
		quit(1)
		return
	var result := image.save_png(file)
	if result != OK:
		push_error("Could not save " + file)
		quit(1)
	print(file)

func _cover() -> void:
	change_scene_to_file("res://scenes/menu_snake.tscn")
	await scene_changed
	var snake := current_scene
	snake.set_process(false)
	snake.camera.size = 5.35
	snake.head.get_node("Locator").hide()
	snake.gem.position = Vector3(2.18, 0.7, 0.87)
	snake.gem.scale = Vector3.ONE * 1.68
	snake.gem.rotation.y = 0.48
	var sweep := Curve2D.new()
	sweep.add_point(Vector2(0.40, 0.46), Vector2.ZERO, Vector2(-1.4, -0.76))
	sweep.add_point(Vector2(-1.73, 1.08), Vector2(0.68, -0.91), Vector2(-0.78, 1.06))
	sweep.add_point(Vector2(-3.96, 1.8), Vector2(1.17, 0.29))
	var distance := 0.0
	for i in snake.chain.size():
		var bead = snake.chain[i]
		bead.visible = distance <= sweep.get_baked_length()
		var point := sweep.sample_baked(distance, true)
		bead.scale = Vector3.ONE * (1.78 if i == 0 else 1.39)
		bead.position = Vector3(point.x, bead.radius * bead.scale.x, point.y)
		distance += 1.42 if i == 0 else 1.04
	snake.head.look_at(Vector3(snake.gem.position.x, snake.head.position.y, snake.gem.position.z))

	var shade := GradientTexture2D.new()
	shade.fill_to = Vector2(0, 0.55)
	shade.gradient = Gradient.new()
	shade.gradient.colors = PackedColorArray([Color("01161efa"), Color("00141c00")])
	var veil := TextureRect.new()
	veil.texture = shade
	veil.size = Vector2(root.size)
	snake.add_child(veil)
	var title := TextureRect.new()
	title.texture = load("res://artwork/title.svg")
	title.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	title.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	title.size = Vector2(1050, 322)
	title.position = Vector2(105, 78)
	title.material = ShaderMaterial.new()
	title.material.shader = load("res://shaders/wordmark.gdshader")
	snake.add_child(title)
	await _capture("cover", 22)

func _point(x: float, z: float, y := 0.5) -> Dictionary:
	return {"x": x, "y": y, "z": z}

# Stage a mid-run save, then use ordinary steering, physics and pickup effects.
func _play() -> void:
	var path := Curve2D.new()
	path.add_point(Vector2(0, -3), Vector2.ZERO, Vector2(-2.5, 0))
	path.add_point(Vector2(-4.2, -1.0), Vector2(0, -1.25), Vector2(0, 3.1))
	path.add_point(Vector2(2.0, 3.6), Vector2(-0.1, -2.5), Vector2(0.12, 3.1))
	path.add_point(Vector2(-4, 6), Vector2(3.2, 0))
	var beads := []
	for i in range(1, 21):
		var point := path.sample_baked(0.8 * i, true)
		var velocity := (path.sample_baked(0.8 * i - 0.12, true) - point).normalized() * 11.8
		beads.append({"position": _point(point.x, point.y, 0.35), "velocity": _point(velocity.x, velocity.y, 0),
			"is_solid": true, "is_dangerous": i == 11})
	var rocks := []
	for point in [Vector2(-6, -6), Vector2(3, 6), Vector2(-8, 2), Vector2(6, -7),
			Vector2(-4, 2), Vector2(0, -7), Vector2(8, -2), Vector2(-7, -2), Vector2(7, 5),
			Vector2(-1, -0.6), Vector2(5, 3), Vector2(-5, 7), Vector2(2.5, -6.2), Vector2(-8, 7)]:
		rocks.append({"position": _point(point.x, point.y), "is_dangerous": rocks.size() < 3})
	var state := {
		"score": 374, "rocks": rocks, "angled_view": true,
		"player_state": {"position": _point(0, -3, 0.41), "segments": beads, "food_eaten": 20,
			"current_speed_boost": 1.5, "has_started_moving": true,
			"velocity": _point(11.8, 0, 0), "facing_direction": _point(1, 0, 0)},
		"food_positions": [_point(3.5, -3, 0), _point(-6.4, 4.7, 0), _point(7.75, 1.7, 0)]
	}
	seed(812)
	if not root.get_node("GameState").save_game_state(state):
		quit(1)
		return
	change_scene_to_file("res://scenes/main.tscn")
	await scene_changed
	Input.action_press("move_right")
	await _capture("01-pickup", 12)
	Input.action_release("move_right")
	Input.action_press("move_down")
	current_scene.camera.set_view(false, false)
	for frame in 15:
		await RenderingServer.frame_post_draw
	Input.action_release("move_down")
	Input.action_press("move_left")
	await _capture("02-overhead", 11)
	Input.action_release("move_left")
	if current_scene.player.has_lost or current_scene.player.food_eaten != 21:
		push_error("The gallery route changed. Check the pickup and overhead views.")
		quit(1)
