extends CharacterBody3D
class_name LiberationPlayer

@export var walk_speed := 4.2
@export var sprint_speed := 6.8
@export var acceleration := 18.0
@export var jump_velocity := 4.5
@export var mouse_sensitivity := 0.0025
@export var touch_sensitivity := 0.004

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var touch_move := Vector2.ZERO
var button_move := Vector2.ZERO
var touch_look := Vector2.ZERO
var _move_finger := -1
var _look_finger := -1
var _look_delta := Vector2.ZERO
var _move_touch_origin := Vector2.ZERO
var animation_player: AnimationPlayer
var idle_animation := ""
var walk_animation := ""
var run_animation := ""
var _camera_pitch := deg_to_rad(-12.0)
var _camera_yaw := 0.0
var _sprinting := false
var _jump_requested := false
var camera_pivot: Node3D
var camera: Camera3D

func _ready() -> void:
	_build_camera()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _build_camera() -> void:
	camera_pivot = Node3D.new()
	camera_pivot.name = "CameraPivot"
	camera_pivot.position = Vector3(0, 1.55, 0)
	add_child(camera_pivot)
	camera = Camera3D.new()
	camera.name = "ThirdPersonCamera"
	camera.position = Vector3(0, 0.25, 4.2)
	camera.current = true
	camera_pivot.add_child(camera)
	camera_pivot.rotation.x = _camera_pitch

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_rotate_camera(event.relative * mouse_sensitivity)
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventScreenTouch:
		if event.pressed:
			if event.position.x < get_viewport().get_visible_rect().size.x * 0.48 and _move_finger == -1:
				_move_finger = event.index
				_move_touch_origin = event.position
			else:
				_look_finger = event.index
		else:
			if event.index == _move_finger:
				_move_finger = -1
				touch_move = Vector2.ZERO
			if event.index == _look_finger:
				_look_finger = -1
	elif event is InputEventScreenDrag:
		if event.index == _move_finger:
			touch_move = ((event.position - _move_touch_origin) / 95.0).limit_length(1.0)
		elif event.index == _look_finger:
			_rotate_camera(event.relative * touch_sensitivity)

func _rotate_camera(delta: Vector2) -> void:
	_camera_yaw -= delta.x
	_camera_pitch = clamp(_camera_pitch - delta.y, deg_to_rad(-55), deg_to_rad(25))
	rotation.y = _camera_yaw
	camera_pivot.rotation.x = _camera_pitch

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		if Input.is_action_just_pressed("ui_accept") or _jump_requested:
			velocity.y = jump_velocity
			_jump_requested = false
	var keyboard := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var input_vector := (keyboard + touch_move + button_move).limit_length(1.0)
	var basis := global_transform.basis
	var direction := (basis.x * input_vector.x + basis.z * input_vector.y).normalized()
	var speed := sprint_speed if _sprinting or Input.is_key_pressed(KEY_SHIFT) else walk_speed
	var target := direction * speed
	velocity.x = move_toward(velocity.x, target.x, acceleration * delta)
	velocity.z = move_toward(velocity.z, target.z, acceleration * delta)
	move_and_slide()
	if animation_player:
		var desired_animation := idle_animation
		if direction.length() > 0.12:
			desired_animation = run_animation if speed == sprint_speed else walk_animation
		if desired_animation != "" and animation_player.current_animation != desired_animation:
			animation_player.play(desired_animation)
	if direction.length() > 0.12:
		var target_yaw := atan2(-direction.x, -direction.z)
		rotation.y = lerp_angle(rotation.y, target_yaw, min(1.0, delta * 9.0))
		_camera_yaw = rotation.y

func request_jump() -> void:
	_jump_requested = true

func set_sprinting(value: bool) -> void:
	_sprinting = value

func set_touch_direction(direction: Vector2, pressed: bool) -> void:
	if pressed:
		button_move = direction
	elif button_move == direction:
		button_move = Vector2.ZERO
