extends Node3D

const PLAYER_SCENE: PackedScene = preload("res://scenes/player.tscn")
const ROAD_LENGTH := 150.0
const ROAD_WIDTH := 13.0

var status_label: Label
var mission_label: Label
var player: CharacterBody3D
var vehicle: LiberationVehicle
var driving := false
var mission_complete := false
var mission_marker: Area3D
var city_models: Array[PackedScene] = []

func _ready() -> void:
	_setup_world()
	_build_asset_district()
	_build_damascus_district()
	_setup_hud()
	_spawn_player()
	_spawn_vehicle()
	_spawn_mission()
	status_label.text = "حي الميدان | دمشق — الفصل الأول"
	mission_label.text = "المهمة: وصل إلى نقطة اللقاء عند نهاية السوق"

func _build_asset_district() -> void:
	# Keep only simple collision/road surfaces; all visible architecture comes from imported GLB assets.
	var ground := MeshInstance3D.new()
	ground.name = "DistrictGround"
	var ground_mesh := PlaneMesh.new()
	ground_mesh.size = Vector2(180, 180)
	ground.mesh = ground_mesh
	var ground_mat := StandardMaterial3D.new()
	ground_mat.albedo_color = Color(0.36, 0.33, 0.29)
	ground_mat.roughness = 1.0
	ground.material_override = ground_mat
	ground.position.y = -0.04
	add_child(ground)

	var road := MeshInstance3D.new()
	road.name = "MainRoad"
	var road_mesh := PlaneMesh.new()
	road_mesh.size = Vector2(13, 150)
	road.mesh = road_mesh
	var road_mat := StandardMaterial3D.new()
	road_mat.albedo_color = Color(0.075, 0.082, 0.09)
	road_mat.roughness = 0.98
	road.material_override = road_mat
	road.position.y = 0.01
	add_child(road)

	var ground_body := StaticBody3D.new()
	ground_body.name = "GroundCollision"
	var ground_shape := CollisionShape3D.new()
	var ground_box := BoxShape3D.new()
	ground_box.size = Vector3(180, 0.5, 180)
	ground_shape.shape = ground_box
	ground_shape.position.y = -0.3
	ground_body.add_child(ground_shape)
	add_child(ground_body)

	# Import the actual detailed environment models downloaded by the build workflow.
	var bazaar_path := "res://assets/city/middle_eastern_bazaar_street.glb"
	var building_path := "res://assets/city/middle_eastern_town_building.glb"
	if ResourceLoader.exists(bazaar_path):
		var bazaar_scene := load(bazaar_path) as PackedScene
		if bazaar_scene:
			var bazaar := bazaar_scene.instantiate() as Node3D
			if bazaar:
				bazaar.name = "ImportedDamascusBazaar"
				add_child(bazaar)
				_fit_model_to_height(bazaar, 8.0)
				bazaar.position += Vector3(0, 0, -24)
	if ResourceLoader.exists(building_path):
		var building_scene := load(building_path) as PackedScene
		if building_scene:
			for i in range(10):
				var building := building_scene.instantiate() as Node3D
				if building:
					building.name = "ImportedStoneBuilding_%02d" % i
					add_child(building)
					_fit_model_to_height(building, 8.5)
					_add_model_collision(building)
					var side := -1.0 if i % 2 == 0 else 1.0
					var row := float(i / 2)
					building.position += Vector3(side * 9.5, 0, -48.0 + row * 23.0)


func _fit_model_to_height(root: Node3D, target_height: float) -> void:
	# GLB files from different libraries use different units and origins.
	# Measure the imported meshes and normalize each model before placing it.
	var meshes: Array[MeshInstance3D] = []
	_collect_mesh_instances(root, meshes)
	var has_bounds := false
	var bounds := AABB()
	for mesh_instance in meshes:
		if mesh_instance.mesh == null:
			continue
		var relative_transform := root.global_transform.affine_inverse() * mesh_instance.global_transform
		var mesh_bounds := relative_transform * mesh_instance.get_aabb()
		if not has_bounds:
			bounds = mesh_bounds
			has_bounds = true
		else:
			bounds = bounds.merge(mesh_bounds)
	if not has_bounds or bounds.size.y <= 0.001:
		return
	var factor := target_height / bounds.size.y
	root.scale *= Vector3.ONE * factor
	var center_x := bounds.position.x + bounds.size.x * 0.5
	var center_z := bounds.position.z + bounds.size.z * 0.5
	root.position -= Vector3(center_x, bounds.position.y, center_z) * factor

func _add_model_collision(root: Node3D) -> void:
	# Imported buildings need physical boundaries, not just visible meshes.
	var meshes: Array[MeshInstance3D] = []
	_collect_mesh_instances(root, meshes)
	var has_bounds := false
	var bounds := AABB()
	for mesh_instance in meshes:
		if mesh_instance.mesh == null:
			continue
		var relative_transform := root.global_transform.affine_inverse() * mesh_instance.global_transform
		var mesh_bounds := relative_transform * mesh_instance.get_aabb()
		if not has_bounds:
			bounds = mesh_bounds
			has_bounds = true
		else:
			bounds = bounds.merge(mesh_bounds)
	if not has_bounds or bounds.size.length() <= 0.01:
		return
	var body := StaticBody3D.new()
	body.name = "ImportedBuildingCollision"
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = bounds.size
	shape.shape = box
	shape.position = bounds.position + bounds.size * 0.5
	body.add_child(shape)
	root.add_child(body)

func _collect_mesh_instances(node: Node, output: Array[MeshInstance3D]) -> void:
	if node is MeshInstance3D:
		output.append(node as MeshInstance3D)
	for child in node.get_children():
		_collect_mesh_instances(child, output)

func _setup_world() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = ProceduralSkyMaterial.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.75
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world.environment = env
	add_child(world)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, -28, 0)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	add_child(sun)

	_add_box("DistrictBase", Vector3(0, -0.35, 0), Vector3(150, 0.6, 150), Color(0.48, 0.43, 0.35), true)

func _build_damascus_district() -> void:
	# Street dressing and navigation markings; detailed architecture is supplied by the imported GLB assets.
	for z in range(-68, 75, 14):
		_add_box("LaneDash", Vector3(0, 0.07, z), Vector3(0.16, 0.025, 5.0), Color(0.88, 0.78, 0.52), false)
	for side in [-1.0, 1.0]:
		_add_box("Sidewalk", Vector3(side * 9.0, 0.12, 0), Vector3(4.0, 0.18, 150), Color(0.62, 0.57, 0.48), false)
		for z in range(-64, 70, 22):
			_add_lamp(side * 10.5, z)
			_add_block_facade(side, float(z))
	_add_box("MarketSquare", Vector3(0, 0.02, -68), Vector3(42, 0.12, 18), Color(0.57, 0.49, 0.38), false)
	for x in [-16.0, 16.0]:
		_add_tree(x, -68)

func _add_block_facade(side: float, z: float) -> void:
	var depth := 7.0
	var x := side * 19.0
	var base_color := Color(0.67, 0.57, 0.43) if int(absf(z)) % 2 == 0 else Color(0.58, 0.49, 0.39)
	_add_box("DamascusStoneBuilding", Vector3(x, 5.0, z), Vector3(12, 10, depth), base_color, true)
	_add_box("RoofParapet", Vector3(x, 10.2, z), Vector3(12.3, 0.5, depth + 0.3), Color(0.46, 0.39, 0.31), true)
	for floor in range(2):
		for window_index in range(3):
			var wx := x + (window_index - 1) * 3.5
			var wz := z - side * (depth / 2.0 + 0.055)
			_add_box("DarkWindow", Vector3(wx, 3.0 + floor * 3.8, wz), Vector3(1.35, 1.8, 0.12), Color(0.12, 0.19, 0.22), false)
			_add_box("WindowLintel", Vector3(wx, 4.0 + floor * 3.8, wz - side * 0.08), Vector3(1.7, 0.18, 0.22), Color(0.78, 0.69, 0.55), false)
	_add_box("Shopfront", Vector3(x, 1.4, z - side * 3.58), Vector3(5.2, 2.5, 0.18), Color(0.24, 0.18, 0.13), false)
	_add_box("ShopAwning", Vector3(x, 2.9, z - side * 4.0), Vector3(6.0, 0.22, 1.1), Color(0.48, 0.18, 0.12), false)
	if int(absf(z)) % 3 == 0:
		_add_tree(side * 12.0, z)

func _add_lamp(x: float, z: float) -> void:
	_add_box("StreetLampPole", Vector3(x, 2.0, z), Vector3(0.12, 4.0, 0.12), Color(0.12, 0.13, 0.13), true)
	_add_box("StreetLampHead", Vector3(x, 4.05, z), Vector3(0.75, 0.18, 0.3), Color(0.95, 0.78, 0.48), false)

func _add_tree(x: float, z: float) -> void:
	_add_box("TreeTrunk", Vector3(x, 1.0, z), Vector3(0.35, 2.0, 0.35), Color(0.28, 0.17, 0.1), true)
	var crown := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 1.35
	mesh.height = 2.5
	crown.mesh = mesh
	crown.position = Vector3(x, 2.8, z)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.17, 0.32, 0.19)
	crown.material_override = mat
	add_child(crown)

func _add_box(label: String, pos: Vector3, dimensions: Vector3, tint: Color, collision: bool) -> void:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = label
	var box_mesh := BoxMesh.new()
	box_mesh.size = dimensions
	mesh_instance.mesh = box_mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = 0.92
	mesh_instance.material_override = material
	mesh_instance.position = pos
	add_child(mesh_instance)
	if collision:
		var body := StaticBody3D.new()
		body.position = pos
		var shape := CollisionShape3D.new()
		var box_shape := BoxShape3D.new()
		box_shape.size = dimensions
		shape.shape = box_shape
		body.add_child(shape)
		add_child(body)

func _setup_hud() -> void:
	var layer := CanvasLayer.new()
	layer.name = "GameHUD"
	add_child(layer)
	var top := PanelContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_bottom = 92
	layer.add_child(top)
	var column := VBoxContainer.new()
	top.add_child(column)
	status_label = Label.new()
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.add_theme_font_size_override("font_size", 20)
	column.add_child(status_label)
	mission_label = Label.new()
	mission_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mission_label.add_theme_font_size_override("font_size", 16)
	column.add_child(mission_label)

func _load_city_models() -> void:
	var dir := DirAccess.open("res://assets/city")
	if dir == null:
		return
	dir.list_dir_begin()
	var file := dir.get_next()
	while file != "":
		if file.get_extension().to_lower() in ["glb", "gltf"]:
			var model := load("res://assets/city".path_join(file)) as PackedScene
			if model:
				city_models.append(model)
		file = dir.get_next()
	dir.list_dir_end()
	if city_models.size() > 0:
		for i in range(4):
			var instance := city_models[i % city_models.size()].instantiate()
			if instance is Node3D:
				instance.position = Vector3(-18 if i % 2 == 0 else 18, 0, -54 + i * 25)
				instance.scale = Vector3.ONE * 1.5
				add_child(instance)

func _spawn_player() -> void:
	player = PLAYER_SCENE.instantiate() as CharacterBody3D
	player.name = "Player"
	player.position = Vector3(0, 0.2, 8)
	add_child(player)
	var model_path := "res://assets/characters/arab_man_animated.glb"
	var has_player_model := false
	if ResourceLoader.exists(model_path):
		var packed := load(model_path) as PackedScene
		if packed:
			var model := packed.instantiate() as Node3D
			if model:
				player.add_child(model)
				_fit_model_to_height(model, 1.78)
				has_player_model = true
				var anim := _find_animation_player(model)
				if anim:
					var controller := player as LiberationPlayer
					for animation_name in anim.get_animation_list():
						var lower := animation_name.to_lower()
						if "idle" in lower:
							controller.idle_animation = animation_name
						elif "walk" in lower:
							controller.walk_animation = animation_name
						elif "run" in lower:
							controller.run_animation = animation_name
					controller.animation_player = anim
					if controller.idle_animation != "":
						anim.play(controller.idle_animation)
	if not has_player_model:
		_add_humanoid_fallback(player)
	# Keep the character in the lower half of the view and show the street ahead.
	player.camera_pivot.rotation = Vector3.ZERO
	player.camera.position = Vector3(0, 2.8, 7.8)
	player.camera.look_at(player.global_position + Vector3(0, 1.25, -3.8), Vector3.UP)
	player.camera.current = true
	_add_player_controls()

func _add_humanoid_fallback(parent: Node3D) -> void:
	# A complete young adult male silhouette with layered clothing and facial details.
	var skin := _make_material(Color(0.70, 0.49, 0.35))
	var skin_light := _make_material(Color(0.82, 0.63, 0.48))
	var shirt := _make_material(Color(0.16, 0.25, 0.34))
	var shirt_dark := _make_material(Color(0.08, 0.13, 0.20))
	var pants := _make_material(Color(0.10, 0.13, 0.18))
	var shoe := _make_material(Color(0.035, 0.04, 0.05))
	var hair := _make_material(Color(0.055, 0.045, 0.035))
	var white := _make_material(Color(0.88, 0.85, 0.78))
	var eye := _make_material(Color(0.035, 0.025, 0.02))
	# Torso, neck and head.
	_add_capsule_part(parent, "JacketTorso", Vector3(0, 1.17, 0), 0.29, 0.82, shirt)
	_add_capsule_part(parent, "Neck", Vector3(0, 1.67, 0), 0.095, 0.22, skin)
	_add_sphere_part(parent, "YoungManHead", Vector3(0, 1.88, -0.015), 0.205, skin)
	_add_sphere_part(parent, "HairTop", Vector3(0, 2.015, 0.015), 0.205, hair)
	_add_sphere_part(parent, "HairBack", Vector3(0, 1.88, 0.105), 0.17, hair)
	_add_sphere_part(parent, "LeftEar", Vector3(-0.202, 1.87, 0), 0.052, skin)
	_add_sphere_part(parent, "RightEar", Vector3(0.202, 1.87, 0), 0.052, skin)
	# Face points toward the street (-Z).
	_add_sphere_part(parent, "LeftEye", Vector3(-0.073, 1.91, -0.202), 0.022, eye)
	_add_sphere_part(parent, "RightEye", Vector3(0.073, 1.91, -0.202), 0.022, eye)
	_add_sphere_part(parent, "Nose", Vector3(0, 1.855, -0.225), 0.032, skin_light)
	_add_capsule_part(parent, "Mouth", Vector3(0, 1.805, -0.207), 0.012, 0.045, shirt_dark)
	# Jacket details and arms.
	_add_capsule_part(parent, "JacketLeftSleeve", Vector3(-0.355, 1.18, 0), 0.105, 0.67, shirt)
	_add_capsule_part(parent, "JacketRightSleeve", Vector3(0.355, 1.18, 0), 0.105, 0.67, shirt)
	_add_sphere_part(parent, "LeftHand", Vector3(-0.36, 0.79, -0.015), 0.09, skin)
	_add_sphere_part(parent, "RightHand", Vector3(0.36, 0.79, -0.015), 0.09, skin)
	_add_box_child(parent, "JacketZip", Vector3(0, 1.18, -0.286), Vector3(0.018, 0.48, 0.012), shirt_dark)
	# Jeans, knees and shoes give the legs a clear human shape.
	_add_capsule_part(parent, "LeftJeansLeg", Vector3(-0.145, 0.48, 0), 0.115, 0.76, pants)
	_add_capsule_part(parent, "RightJeansLeg", Vector3(0.145, 0.48, 0), 0.115, 0.76, pants)
	_add_box_child(parent, "LeftSneaker", Vector3(-0.145, 0.105, -0.07), Vector3(0.22, 0.16, 0.38), shoe)
	_add_box_child(parent, "RightSneaker", Vector3(0.145, 0.105, -0.07), Vector3(0.22, 0.16, 0.38), shoe)
	_add_box_child(parent, "LeftSole", Vector3(-0.145, 0.035, -0.07), Vector3(0.23, 0.045, 0.39), white)
	_add_box_child(parent, "RightSole", Vector3(0.145, 0.035, -0.07), Vector3(0.23, 0.045, 0.39), white)

func _add_box_child(parent: Node3D, part_name: String, part_position: Vector3, dimensions: Vector3, material: Material) -> void:
	var part := MeshInstance3D.new()
	part.name = part_name
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	part.mesh = mesh
	part.position = part_position
	part.material_override = material
	parent.add_child(part)

func _make_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.88
	return material

func _add_capsule_part(parent: Node3D, part_name: String, part_position: Vector3, radius: float, height: float, material: Material) -> void:
	var part := MeshInstance3D.new()
	part.name = part_name
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	part.mesh = mesh
	part.position = part_position
	part.material_override = material
	parent.add_child(part)

func _add_sphere_part(parent: Node3D, part_name: String, part_position: Vector3, radius: float, material: Material) -> void:
	var part := MeshInstance3D.new()
	part.name = part_name
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	part.mesh = mesh
	part.position = part_position
	part.material_override = material
	parent.add_child(part)

func _spawn_vehicle() -> void:
	vehicle = preload("res://scenes/vehicle.tscn").instantiate() as LiberationVehicle
	vehicle.position = Vector3(2.4, 0.15, 5.0)
	add_child(vehicle)
	var car_path := "res://assets/vehicles/black_car.glb"
	var has_car_model := false
	if ResourceLoader.exists(car_path):
		var packed := load(car_path) as PackedScene
		if packed:
			var car_model := packed.instantiate() as Node3D
			if car_model:
				vehicle.add_child(car_model)
				_fit_model_to_height(car_model, 1.55)
				has_car_model = true
	if not has_car_model:
		var car_body := MeshInstance3D.new()
		car_body.name = "VisibleCarFallback"
		var car_mesh := BoxMesh.new()
		car_mesh.size = Vector3(1.9, 0.75, 4.0)
		car_body.mesh = car_mesh
		car_body.position.y = 0.85
		var car_mat := StandardMaterial3D.new()
		car_mat.albedo_color = Color(0.08, 0.12, 0.18)
		car_body.material_override = car_mat
		vehicle.add_child(car_body)
		for wheel_x in [-1.0, 1.0]:
			for wheel_z in [-1.25, 1.25]:
				var wheel := MeshInstance3D.new()
				var wheel_mesh := CylinderMesh.new()
				wheel_mesh.top_radius = 0.38
				wheel_mesh.bottom_radius = 0.38
				wheel_mesh.height = 0.22
				wheel.mesh = wheel_mesh
				wheel.position = Vector3(wheel_x, 0.42, wheel_z)
				wheel.rotation_degrees.z = 90
				var wheel_mat := StandardMaterial3D.new()
				wheel_mat.albedo_color = Color(0.025, 0.025, 0.03)
				wheel.material_override = wheel_mat
				vehicle.add_child(wheel)
	_add_drive_controls()

func _add_player_controls() -> void:
	var layer := get_node("GameHUD") as CanvasLayer
	# Clear directional pad on the lower-left; camera remains controlled by dragging the right side.
	var up := _make_left_button(layer, "▲", Vector2(82, -174), Vector2(146, -110))
	up.button_down.connect(player.set_touch_direction.bind(Vector2(0, -1), true))
	up.button_up.connect(player.set_touch_direction.bind(Vector2(0, -1), false))
	var down := _make_left_button(layer, "▼", Vector2(82, -48), Vector2(146, 16))
	down.button_down.connect(player.set_touch_direction.bind(Vector2(0, 1), true))
	down.button_up.connect(player.set_touch_direction.bind(Vector2(0, 1), false))
	var left := _make_left_button(layer, "◀", Vector2(16, -110), Vector2(80, -46))
	left.button_down.connect(player.set_touch_direction.bind(Vector2(-1, 0), true))
	left.button_up.connect(player.set_touch_direction.bind(Vector2(-1, 0), false))
	var right := _make_left_button(layer, "▶", Vector2(148, -110), Vector2(212, -46))
	right.button_down.connect(player.set_touch_direction.bind(Vector2(1, 0), true))
	right.button_up.connect(player.set_touch_direction.bind(Vector2(1, 0), false))
	var sprint := _make_button(layer, "ركض", Vector2(-128, -110), Vector2(-24, -48))
	sprint.button_down.connect(player.set_sprinting.bind(true))
	sprint.button_up.connect(player.set_sprinting.bind(false))
	var jump := _make_button(layer, "قفز", Vector2(-250, -110), Vector2(-146, -48))
	jump.pressed.connect(player.request_jump)

func _make_left_button(layer: CanvasLayer, caption: String, top_left: Vector2, bottom_right: Vector2) -> Button:
	var button := Button.new()
	button.text = caption
	button.anchor_left = 0.0
	button.anchor_top = 1.0
	button.anchor_right = 0.0
	button.anchor_bottom = 1.0
	button.offset_left = top_left.x
	button.offset_top = top_left.y
	button.offset_right = bottom_right.x
	button.offset_bottom = bottom_right.y
	button.add_theme_font_size_override("font_size", 22)
	layer.add_child(button)
	return button

func _add_drive_controls() -> void:
	var layer := get_node("GameHUD") as CanvasLayer
	var drive := _make_button(layer, "قيادة", Vector2(-178, -190), Vector2(-24, -128))
	drive.pressed.connect(_toggle_driving)
	var accel := _make_button(layer, "بنزين", Vector2(-178, -270), Vector2(-24, -208))
	accel.button_down.connect(vehicle.set_throttle.bind(1.0))
	accel.button_up.connect(vehicle.set_throttle.bind(0.0))
	var brake := _make_button(layer, "فرامل", Vector2(-178, -350), Vector2(-24, -288))
	brake.button_down.connect(vehicle.set_braking.bind(true))
	brake.button_up.connect(vehicle.set_braking.bind(false))
	var left := _make_button(layer, "يسار", Vector2(-352, -270), Vector2(-198, -208))
	left.button_down.connect(vehicle.set_steering.bind(-1.0))
	left.button_up.connect(vehicle.set_steering.bind(0.0))
	var right := _make_button(layer, "يمين", Vector2(-352, -350), Vector2(-198, -288))
	right.button_down.connect(vehicle.set_steering.bind(1.0))
	right.button_up.connect(vehicle.set_steering.bind(0.0))

func _make_button(layer: CanvasLayer, caption: String, top_left: Vector2, bottom_right: Vector2) -> Button:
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
	button.add_theme_font_size_override("font_size", 17)
	layer.add_child(button)
	return button

func _toggle_driving() -> void:
	if player == null or vehicle == null:
		return
	if not driving and player.global_position.distance_to(vehicle.global_position) > 4.5:
		status_label.text = "اقترب من السيارة لتتمكن من قيادتها"
		return
	driving = not driving
	player.visible = not driving
	player.set_physics_process(not driving)
	if driving:
		status_label.text = "أنت تقود السيارة — استخدم البنزين والفرامل والمقود"
		player.camera.current = false
		vehicle.set_camera_active(true)
	else:
		vehicle.set_camera_active(false)
		player.global_position = vehicle.global_position + Vector3(2, 0, 0)
		player.camera.current = true
		status_label.text = "حي الميدان | دمشق — الفصل الأول"

func _spawn_mission() -> void:
	mission_marker = Area3D.new()
	mission_marker.name = "MeetupMissionTrigger"
	mission_marker.position = Vector3(0, 0.8, -67)
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 3.0
	shape.shape = sphere
	mission_marker.add_child(shape)
	var beacon := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.55
	cylinder.bottom_radius = 0.55
	cylinder.height = 2.2
	beacon.mesh = cylinder
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.95, 0.62, 0.12, 0.75)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beacon.material_override = mat
	mission_marker.add_child(beacon)
	add_child(mission_marker)
	mission_marker.body_entered.connect(_on_mission_reached)

func _on_mission_reached(body: Node3D) -> void:
	if body != player or mission_complete:
		return
	mission_complete = true
	mission_label.text = "اكتملت المهمة الأولى: وصلت إلى نقطة اللقاء — تابع الاستكشاف"
	mission_marker.queue_free()

func _find_animation_player(root: Node) -> AnimationPlayer:
	if root is AnimationPlayer:
		return root
	for child in root.get_children():
		var found := _find_animation_player(child)
		if found:
			return found
	return null
