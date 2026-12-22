extends CharacterBody3D

const Lift = preload("res://scripts/lobby/lift.gd")
const Reader = preload("res://scripts/lobby/access_point.gd")

const MovementSettings = preload("res://scripts/room/movement_settings.gd")
const HingedDoor = preload("res://scripts/room/hinged_door.gd")

@export var settings: MovementSettings

var _interact: bool = false

@onready var camera: Camera3D = $Camera3D


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif (
		event is InputEventKey
		and event.physical_keycode == KEY_E
		and event.is_pressed()
		and not event.echo
	):
		_interact = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	elif (
		event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var look: Vector2 = event.screen_relative * settings.radians_per_pixel
		var limit: float = deg_to_rad(settings.pitch_limit_degrees)
		rotate_y(-look.x)
		camera.rotation.x = clampf(camera.rotation.x - look.y, -limit, limit)


func _physics_process(delta: float) -> void:
	if _interact:
		_interact = false
		_try_door()
	var direction: Vector3 = Vector3.ZERO
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		direction.x = (
			int(Input.is_physical_key_pressed(KEY_D)) - int(Input.is_physical_key_pressed(KEY_A))
		)
		direction.z = (
			int(Input.is_physical_key_pressed(KEY_S)) - int(Input.is_physical_key_pressed(KEY_W))
		)
	var walk: Vector3 = basis * direction.normalized() * settings.walk_speed
	velocity.x = walk.x
	velocity.z = walk.z
	if not is_on_floor():
		velocity += get_gravity() * delta
	move_and_slide()


func _try_door() -> void:
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var down: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		global_position + Vector3.UP * 0.2, global_position + Vector3.DOWN * 0.15, 1
	)
	var floor_body: PhysicsBody3D = space.intersect_ray(down).get("collider")
	if floor_body and floor_body.get_parent() is Lift:
		var lift: Lift = floor_body.get_parent()
		lift.request(floor_body, self)
		return
	var eye: Vector3 = camera.global_position
	var end: Vector3 = eye - camera.global_basis.z * settings.door_reach
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(eye, end, 1)
	var hit: Dictionary = space.intersect_ray(ray)
	var door: HingedDoor = hit.get("collider") as HingedDoor
	if door:
		door.toggle()
	elif hit:
		var body: PhysicsBody3D = hit.collider
		if body is Reader:
			body.scan(self)
		elif body.get_parent() is Lift:
			var lift: Lift = body.get_parent()
			lift.request(body, self)
