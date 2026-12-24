extends CharacterBody3D

## Emitted when the player starts or stops looking at something usable.
signal focus_changed(target: PhysicsBody3D)
## Emitted on every use, also with nothing in reach. `target` is then null.
signal used(target: PhysicsBody3D)
signal sat_down(seat: Seat)
signal stood_up
## The player wants to get up from a chair that does not let go.
signal held_back

const GROUND_LAYER: int = 1
const MovementSettings = preload("res://scripts/room/movement_settings.gd")

@export var settings: MovementSettings

## The head and the hand are free, the feet stay where they are.
var rooted: bool = false
var focus: PhysicsBody3D
## The chair the player sits on, or null.
var seat: Seat

var _interact: bool = false
var _lean: float = 0.0
var _glide: float = 1.0
var _glide_from: Vector3
var _turn: Tween
## Keys held while sitting down must be let go before they stand the player up.
var _may_stand: bool = false
var _was_held: bool = false

@onready var camera: Camera3D = $Camera3D
@onready var _dot: Control = $Focus/Dot
@onready var _arm: Node3D = $Camera3D/Arm
@onready var _eyes: Vector3 = camera.position
@onready var _fov: float = camera.fov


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
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			_interact = true
		else:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var speed: float = settings.radians_per_pixel * GameSettings.mouse
		var look: Vector2 = event.screen_relative * speed * camera.fov / _fov
		var limit: float = deg_to_rad(settings.pitch_limit_degrees)
		if _turn == null or not _turn.is_running():
			rotate_y(-look.x)
		_limit_seated_turn()
		camera.rotation.x = clampf(camera.rotation.x - look.y, -limit, limit)


func _process(delta: float) -> void:
	_move_eyes(delta)


func _physics_process(delta: float) -> void:
	if _interact:
		_interact = false
		interact()
	if rooted:
		_update_focus()
		return
	var direction: Vector3 = Vector3.ZERO
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		direction.x = (
			int(Input.is_physical_key_pressed(KEY_D)) - int(Input.is_physical_key_pressed(KEY_A))
		)
		direction.z = (
			int(Input.is_physical_key_pressed(KEY_S)) - int(Input.is_physical_key_pressed(KEY_W))
		)
	if seat:
		if direction == Vector3.ZERO:
			_may_stand = true
			_was_held = false
		elif _may_stand:
			try_to_stand()
		_update_focus()
		return
	var walk: Vector3 = basis * direction.normalized() * settings.walk_speed
	velocity.x = walk.x
	velocity.z = walk.z
	if not is_on_floor():
		velocity += get_gravity() * delta
	move_and_slide()
	_update_focus()


func interact() -> void:
	var target: PhysicsBody3D = _looked_at()
	if target == null:
		target = _underfoot()
	used.emit(target)
	if target == null:
		return
	target.call("interact", self)
	var hand: Variant = target.get("hand") if is_instance_valid(target) else null
	if hand is String and hand != "none":
		var touch: Variant = target.get("touch")
		_arm.call("use", touch if touch is Node3D else target, hand)


## `at_once` skips the movement, for scenes that begin on a chair.
func sit(on: Seat, at_once: bool = false) -> void:
	if seat:
		return
	_start_glide(at_once)
	seat = on
	seat.set_taken(true)
	_may_stand = false
	velocity = Vector3.ZERO
	$CollisionShape3D.set_deferred("disabled", true)
	global_position = Vector3(
		on.eyes.global_position.x, global_position.y, on.eyes.global_position.z
	)
	_face_front(at_once)
	_move_eyes(0.0)
	sat_down.emit(on)


## Takes the controls away while a scene plays through the player's eyes. With `may_look`
## the head stays free.
func set_held(held: bool, may_look: bool = false) -> void:
	velocity = Vector3.ZERO
	_interact = false
	set_physics_process(not held)
	set_process_unhandled_input(may_look or not held)
	$Focus.visible = not held


## Bent over the table.
func is_leaning() -> bool:
	return _lean > 0.0


func try_to_stand() -> void:
	if seat and seat.holds:
		# Once for every press. Whoever still holds the key gets up when the chair lets go.
		if not _was_held:
			_was_held = true
			held_back.emit()
	else:
		stand_up()


func stand_up() -> void:
	if seat == null:
		return
	if _turn:
		_turn.kill()
	_start_glide(false)
	global_position = seat.exit.global_position
	seat.set_taken(false)
	seat = null
	$CollisionShape3D.set_deferred("disabled", false)
	_move_eyes(0.0)
	stood_up.emit()


func _face_front(at_once: bool) -> void:
	var away: float = angle_difference(global_rotation.y, seat.eyes.global_rotation.y)
	if at_once:
		rotation.y += away
	elif absf(away) > PI / 4:
		_turn = create_tween().set_trans(Tween.TRANS_SINE)
		_turn.tween_property(self, "rotation:y", rotation.y + away, settings.sit_seconds)


func _start_glide(at_once: bool) -> void:
	_glide = 1.0 if at_once else 0.0
	_glide_from = camera.global_position


func _limit_seated_turn() -> void:
	if seat == null or (_turn and _turn.is_running()):
		return
	var limit: float = deg_to_rad(settings.seated_yaw_limit_degrees)
	var front: float = seat.eyes.global_rotation.y
	global_rotation.y = front + clampf(angle_difference(front, global_rotation.y), -limit, limit)


## Moves the head between standing, sitting and leaning over the table.
func _move_eyes(delta: float) -> void:
	if seat == null and _glide >= 1.0 and _lean <= 0.0:
		return
	_glide = minf(_glide + delta / settings.sit_seconds, 1.0)
	_lean = move_toward(_lean, 1.0 if _wants_to_lean() else 0.0, delta / settings.lean_seconds)
	var bend: float = smoothstep(0.0, 1.0, _lean)
	var eye: Vector3 = to_global(_eyes)
	if seat:
		eye = seat.eyes.global_position
		if seat.lean:
			eye = eye.lerp(seat.lean.global_position, bend)
	camera.global_position = _glide_from.lerp(eye, smoothstep(0.0, 1.0, _glide))
	camera.fov = lerpf(_fov, settings.lean_fov, bend)


func _wants_to_lean() -> bool:
	if seat == null or seat.lean == null:
		return false
	if absf(angle_difference(seat.eyes.global_rotation.y, global_rotation.y)) > PI / 4:
		return false
	var edge: float = settings.lean_out_degrees if _lean > 0.0 else settings.lean_in_degrees
	return camera.rotation.x < deg_to_rad(edge)


func _update_focus() -> void:
	var target: PhysicsBody3D = null
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		target = _looked_at()
	_set_focus(target)


func _set_focus(target: PhysicsBody3D) -> void:
	# A freed target compares equal to null, so the dot is checked as well.
	if target == focus and _dot.visible == (target != null):
		return
	focus = target
	_dot.visible = focus != null
	focus_changed.emit(focus)


func _looked_at() -> PhysicsBody3D:
	var eye: Vector3 = camera.global_position
	return _usable(eye, eye - camera.global_basis.z * settings.door_reach)


func _underfoot() -> PhysicsBody3D:
	var feet: Vector3 = global_position
	var body: PhysicsBody3D = _usable(feet + Vector3.UP * 0.2, feet + Vector3.DOWN * 0.15)
	return body if body and body.get("works_underfoot") == true else null


func _usable(from: Vector3, to: Vector3) -> PhysicsBody3D:
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		from, to, GROUND_LAYER
	)
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(ray)
	var body: PhysicsBody3D = hit.get("collider") as PhysicsBody3D
	return body if body and body.has_method("interact") else null
