extends CharacterBody3D

const MovementSettings = preload("res://scripts/room/movement_settings.gd")

@export var settings: MovementSettings

@onready var camera: Camera3D = $Camera3D


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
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
