extends CharacterBody3D
class_name LiberationVehicle

@export var acceleration := 12.0
@export var reverse_speed := 5.0
@export var max_speed := 18.0
@export var steering_rate := 1.8
var throttle := 0.0
var steering := 0.0
var current_speed := 0.0
var braking := false
var drive_camera: Camera3D

func _ready() -> void:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.9, 1.1, 4.2)
	shape.shape = box
	shape.position.y = 0.65
	add_child(shape)
	drive_camera = Camera3D.new()
	drive_camera.position = Vector3(0, 2.7, 6.8)
	drive_camera.rotation_degrees.x = -12
	drive_camera.current = false
	add_child(drive_camera)

func _physics_process(delta: float) -> void:
	var accel_input := Input.get_action_strength("vehicle_accel") - Input.get_action_strength("vehicle_brake")
	var steer_input := Input.get_action_strength("vehicle_right") - Input.get_action_strength("vehicle_left")
	if absf(throttle) > 0.01:
		accel_input = throttle
	if absf(steering) > 0.01:
		steer_input = steering
	if braking:
		current_speed = move_toward(current_speed, 0.0, acceleration * 2.8 * delta)
	elif absf(accel_input) > 0.01:
		var target_speed := max_speed if accel_input > 0 else -reverse_speed
		current_speed = move_toward(current_speed, target_speed, acceleration * delta)
	else:
		current_speed = move_toward(current_speed, 0.0, acceleration * 0.55 * delta)
	if absf(current_speed) > 0.2:
		rotation.y -= steer_input * steering_rate * delta * signf(current_speed) * minf(absf(current_speed) / 4.0, 1.0)
	var forward := -global_transform.basis.z
	velocity.x = forward.x * current_speed
	velocity.z = forward.z * current_speed
	velocity.y -= float(ProjectSettings.get_setting("physics/3d/default_gravity")) * delta
	move_and_slide()

func set_throttle(value: float) -> void:
	throttle = clampf(value, -1.0, 1.0)

func set_steering(value: float) -> void:
	steering = clampf(value, -1.0, 1.0)

func set_braking(value: bool) -> void:
	braking = value

func set_camera_active(value: bool) -> void:
	drive_camera.current = value
