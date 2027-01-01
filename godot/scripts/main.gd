extends Node3D

@export var city_asset_dir := "res://assets/city"
@export var vehicle_asset_dir := "res://assets/vehicles"
@export var character_asset_dir := "res://assets/characters"

var status_label: Label
var loaded_assets := 0

func _ready() -> void:
	_setup_world()
	_setup_hud()
	_load_asset_folder(city_asset_dir, Vector3.ZERO)
	_load_asset_folder(vehicle_asset_dir, Vector3(4, 0, 0))
	_load_asset_folder(character_asset_dir, Vector3(-4, 0, 0))
	if loaded_assets == 0:
		status_label.text = "لم يتم العثور على ملفات النماذج ثلاثية الأبعاد."
	else:
		status_label.text = "تم تحميل %d نموذج ثلاثي الأبعاد — مشهد معاينة أولي." % loaded_assets

func _setup_world() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = ProceduralSkyMaterial.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world.environment = env
	add_child(world)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -32, 0)
	sun.light_energy = 1.2
	sun.shadow_enabled = true
	add_child(sun)

	var ground := MeshInstance3D.new()
	ground.name = "PreviewGround"
	var ground_mesh := PlaneMesh.new()
	ground_mesh.size = Vector2(32, 32)
	ground.mesh = ground_mesh
	var ground_material := StandardMaterial3D.new()
	ground_material.albedo_color = Color(0.32, 0.29, 0.24)
	ground_material.roughness = 1.0
	ground.material_override = ground_material
	ground.position.y = -0.04
	add_child(ground)

	var camera := Camera3D.new()
	camera.name = "PreviewCamera"
	camera.position = Vector3(5.5, 4.0, 7.0)
	camera.look_at(Vector3(0, 0.8, 0), Vector3.UP)
	camera.current = true
	add_child(camera)

func _setup_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	panel.offset_bottom = 78
	layer.add_child(panel)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_bottom", 12)
	panel.add_child(margin)
	status_label = Label.new()
	status_label.text = "جاري تحميل نماذج دمشق..."
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.add_theme_font_size_override("font_size", 20)
	margin.add_child(status_label)

func _load_asset_folder(path: String, offset: Vector3) -> void:
	var dir := DirAccess.open(path)
	if dir == null:
		return
	dir.list_dir_begin()
	var file := dir.get_next()
	while file != "":
		if file.get_extension().to_lower() in ["glb", "gltf"]:
			var packed := load(path.path_join(file)) as PackedScene
			if packed:
				var instance := packed.instantiate()
				if instance is Node3D:
					instance.position += offset
					add_child(instance)
					loaded_assets += 1
		file = dir.get_next()
	dir.list_dir_end()
