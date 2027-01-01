extends Node3D

const PLAYER_SCENE: PackedScene = preload("res://scenes/player.tscn")
@export var city_asset_dir := "res://assets/city"
@export var vehicle_asset_dir := "res://assets/vehicles"
@export var character_asset_dir := "res://assets/characters"

var status_label: Label
var loaded_assets := 0
var player: CharacterBody3D
var vehicle: LiberationVehicle
var driving := false

func _ready() -> void:
	_setup_world()
	_setup_hud()
	_load_asset_folder(city_asset_dir, Vector3.ZERO, 4.0)
	_spawn_player()
	_spawn_vehicle()
	if loaded_assets == 0:
		status_label.text = "دمشق الحرة — لم يتم تحميل أصول البيئة."
	else:
		status_label.text = "دمشق الحرة | %d أصل ثلاثي الأبعاد | اسحب يساراً للحركة ويميناً للكاميرا" % loaded_assets

func _setup_world() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = ProceduralSkyMaterial.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ambient_light_energy = 0.8
	world.environment = env
	add_child(world)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -32, 0)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	add_child(sun)

	var ground := MeshInstance3D.new()
	ground.name = "StreetGround"
	var ground_mesh := PlaneMesh.new()
	ground_mesh.size = Vector2(90, 90)
	ground.mesh = ground_mesh
	var ground_material := StandardMaterial3D.new()
	ground_material.albedo_color = Color(0.25, 0.24, 0.22)
	ground_material.roughness = 1.0
	ground.material_override = ground_material
	ground.position.y = -0.05
	add_child(ground)
	var floor_body := StaticBody3D.new()
	floor_body.name = "GroundCollision"
	var floor_shape := CollisionShape3D.new()
	var floor_box := BoxShape3D.new()
	floor_box.size = Vector3(90, 0.2, 90)
	floor_shape.shape = floor_box
	floor_shape.position.y = -0.1
	floor_body.add_child(floor_shape)
	add_child(floor_body)

func _setup_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	panel.offset_bottom = 68
	layer.add_child(panel)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_bottom", 10)
	panel.add_child(margin)
	status_label = Label.new()
	status_label.text = "جاري تحميل دمشق الحرة..."
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.add_theme_font_size_override("font_size", 18)
	margin.add_child(status_label)

func _spawn_player() -> void:
	player = PLAYER_SCENE.instantiate() as CharacterBody3D
	player.name = "Player"
	player.position = Vector3(0, 0.1, 5)
	add_child(player)
	var model_path := "res://assets/characters/arab_man_animated.glb"
	if ResourceLoader.exists(model_path):
		var packed := load(model_path) as PackedScene
		if packed:
			var model := packed.instantiate()
			model.position.y = 0.0
			player.add_child(model)
			var player_script := player as LiberationPlayer
			var anim := _find_animation_player(model)
			if anim and player_script:
				player_script.animation_player = anim
				for animation_name in anim.get_animation_list():
					var lower_name := animation_name.to_lower()
					if "idle" in lower_name:
						player_script.idle_animation = animation_name
					elif "walk" in lower_name:
						player_script.walk_animation = animation_name
					elif "run" in lower_name:
						player_script.run_animation = animation_name
				if player_script.idle_animation != "":
					anim.play(player_script.idle_animation)
				elif player_script.walk_animation != "":
					anim.play(player_script.walk_animation)
	_add_sprint_button()

func _spawn_vehicle() -> void:
	vehicle = preload("res://scenes/vehicle.tscn").instantiate() as LiberationVehicle
	vehicle.position = Vector3(0, 0.1, -9)
	add_child(vehicle)
	var car_path := "res://assets/vehicles/black_car.glb"
	if ResourceLoader.exists(car_path):
		var packed := load(car_path) as PackedScene
		if packed:
			var car_model := packed.instantiate()
			vehicle.add_child(car_model)
	_add_drive_controls()

func _find_animation_player(root: Node) -> AnimationPlayer:
	if root is AnimationPlayer:
		return root
	for child in root.get_children():
		var found := _find_animation_player(child)
		if found:
			return found
	return null

func _add_sprint_button() -> void:
	var layer := CanvasLayer.new()
	layer.name = "TouchControls"
	add_child(layer)
	var sprint := Button.new()
	sprint.text = "ركض"
	sprint.custom_minimum_size = Vector2(104, 64)
	sprint.anchor_left = 1.0
	sprint.anchor_top = 1.0
	sprint.anchor_right = 1.0
	sprint.anchor_bottom = 1.0
	sprint.offset_left = -128
	sprint.offset_top = -112
	sprint.offset_right = -24
	sprint.offset_bottom = -48
	sprint.add_theme_font_size_override("font_size", 22)
	sprint.button_down.connect(player.set_sprinting.bind(true))
	sprint.button_up.connect(player.set_sprinting.bind(false))
	layer.add_child(sprint)
	var drive := Button.new()
	drive.text = "قيادة السيارة"
	drive.custom_minimum_size = Vector2(150, 64)
	drive.anchor_left = 1.0
	drive.anchor_top = 1.0
	drive.anchor_right = 1.0
	drive.anchor_bottom = 1.0
	drive.offset_left = -178
	drive.offset_top = -196
	drive.offset_right = -24
	drive.offset_bottom = -132
	drive.add_theme_font_size_override("font_size", 18)
	drive.pressed.connect(_toggle_driving)
	layer.add_child(drive)

func _add_drive_controls() -> void:
	var layer := get_node_or_null("TouchControls") as CanvasLayer
	if layer == null:
		return
	var accel := _make_hold_button(layer, "بنزين", Vector2(-178, -280), Vector2(-24, -216))
	accel.button_down.connect(vehicle.set_throttle.bind(1.0))
	accel.button_up.connect(vehicle.set_throttle.bind(0.0))
	var brake := _make_hold_button(layer, "فرامل", Vector2(-178, -360), Vector2(-24, -296))
	brake.button_down.connect(vehicle.set_throttle.bind(-1.0))
	brake.button_up.connect(vehicle.set_throttle.bind(0.0))
	var left := _make_hold_button(layer, "يسار", Vector2(-352, -280), Vector2(-198, -216))
	left.button_down.connect(vehicle.set_steering.bind(-1.0))
	left.button_up.connect(vehicle.set_steering.bind(0.0))
	var right := _make_hold_button(layer, "يمين", Vector2(-352, -360), Vector2(-198, -296))
	right.button_down.connect(vehicle.set_steering.bind(1.0))
	right.button_up.connect(vehicle.set_steering.bind(0.0))

func _make_hold_button(layer: CanvasLayer, caption: String, top_left: Vector2, bottom_right: Vector2) -> Button:
	var button := Button.new()
	button.text = caption
	button.anchor_left = 1.0
	button.anchor_top = 1.0
	button.anchor_right = 1.0
	button.anchor_bottom = 1.0
	button.offset_left = top_left.x
	button.offset_top = top_left.y
	button.offset_right = bottom_right.x
	button.offset_bottom = bottom_right.y
	button.add_theme_font_size_override("font_size", 18)
	layer.add_child(button)
	return button

func _toggle_driving() -> void:
	if player == null or vehicle == null:
		return
	driving = not driving
	player.visible = not driving
	player.set_physics_process(not driving)
	if driving:
		player.camera.current = false
		vehicle.set_camera_active(true)
	else:
		vehicle.set_camera_active(false)
		player.global_position = vehicle.global_position + Vector3(2, 0, 0)
		player.camera.current = true

func _load_asset_folder(path: String, origin: Vector3, spacing: float) -> void:
	var dir := DirAccess.open(path)
	if dir == null:
		return
	dir.list_dir_begin()
	var file := dir.get_next()
	var local_index := 0
	while file != "":
		if file.get_extension().to_lower() in ["glb", "gltf"]:
			var packed := load(path.path_join(file)) as PackedScene
			if packed:
				for copy_index in range(3):
					var instance := packed.instantiate()
					if instance is Node3D:
						var side := -1.0 if copy_index % 2 == 0 else 1.0
						instance.position = origin + Vector3(side * 6.0, 0, float(copy_index - 1) * 11.0)
						instance.rotation.y = PI if side > 0.0 else 0.0
						instance.scale = Vector3.ONE * 2.6
						add_child(instance)
						loaded_assets += 1
				local_index += 1
		file = dir.get_next()
	dir.list_dir_end()
