extends Node3D
class_name OrbitCamera

@export var target: VoxelBody
@export var mouse_sensitivity := 0.003
@export var follow_speed := 12.0          # higher = tighter follow
@export var min_distance := 3.0
@export var max_distance := 60.0
@export var zoom_step := 1.1
@export var chase_mode := false           # false = sticky orbit, true = turns with the car
@export var chase_turn_speed := 3.0

@export var vehicle_scene: PackedScene

@onready var arm: SpringArm3D = $SpringArm3D

var yaw := 0.0
var pitch := -0.4
var distance := 15.0
var orbiting := true

func set_target(node: Node3D) -> void:
	target = node
	if target:
		global_position = _focus()   # snap, so it doesn't swoop from the old position

func _focus() -> Vector3:
	if target is RigidBody3D:
		return target.global_transform * target.center_of_mass
	return target.global_position

func _ready() -> void:
	top_level = true
	arm.spring_length = distance
	arm.collision_mask = 2
	arm.margin = 0.3

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				if event.pressed:
					orbiting = true
			MOUSE_BUTTON_WHEEL_UP:
				distance = max(min_distance, distance / zoom_step)
			MOUSE_BUTTON_WHEEL_DOWN:
				distance = min(max_distance, distance * zoom_step)
	elif event is InputEventMouseMotion and orbiting:
		yaw -= event.relative.x * mouse_sensitivity
		pitch = clampf(pitch - event.relative.y * mouse_sensitivity, -1.4, 1.2)
	
	elif event is InputEventKey and event.is_pressed() and not event.is_echo() and event.is_action("ui_cancel"):
		orbiting = false
	elif event is InputEventKey and event.pressed and not event.echo \
			and event.physical_keycode == KEY_R:
		respawn_vehicle()

func _process(delta: float) -> void:
	if  not is_instance_valid(target):
		return
	
	global_position = global_position.lerp(_focus(), 1.0 - exp(-follow_speed * delta))
	
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if orbiting else Input.MOUSE_MODE_VISIBLE
	
	if chase_mode:
		# Ease the yaw toward the car's heading, but keep any mouse offset
		var fwd := -target.global_transform.basis.z
		var car_yaw := atan2(-fwd.x, -fwd.z)
		yaw = lerp_angle(yaw, car_yaw, 1.0 - exp(-chase_turn_speed * delta))

	global_rotation = Vector3(pitch, yaw, 0.0)
	arm.spring_length = lerpf(arm.spring_length, distance, 1.0 - exp(-10.0 * delta))

func respawn_vehicle() -> void:
	var old := get_node("../Vehicle")
	var xform: Transform3D
	if (old):
		xform = old.global_transform  # or a stored spawn transform
		old.queue_free()
	
	await get_tree().process_frame
	var new_vehicle := vehicle_scene.instantiate()
	add_sibling(new_vehicle)
	new_vehicle.name = "Vehicle"
	new_vehicle.global_transform = xform
