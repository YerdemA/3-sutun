extends Node

## Child of the dorm. Remembers the last corridor of the building the player walked in, so
## that a save goes on close to where it was made. Rooms, stairs and the far places are left
## out: only in a corridor is it sure that every way is open.

const Night = preload("res://scripts/atmosphere/night.gd")
const Block = preload("res://scripts/lobby/block.gd")
const ClosedWays = preload("res://scripts/story/closed_ways.gd")
## Half of the corridor, without the strip along its walls.
const CORRIDOR: Rect2 = Rect2(-22.0, -10.6, 44.0, 2.2)
const OWN_ROOM: AABB = AABB(Vector3(-2.3, -0.5, -6.6), Vector3(4.6, 1.5, 11.0))
const EVERY: float = 0.5

@export var night: Night
@export var block: Block
@export var ways: ClosedWays
@export var player: CharacterBody3D

var _left: float = EVERY


func _physics_process(delta: float) -> void:
	_left -= delta
	if _left > 0.0:
		return
	_left = EVERY
	if night.begun and player.is_physics_processing() and player.is_on_floor():
		if not player.rooted and player.seat == null:
			remember()


func remember() -> void:
	# Between two chapters the story decides where the player is.
	if GameState.pending_pillar != 0:
		return
	if OWN_ROOM.has_point(get_parent().to_local(player.global_position)):
		GameState.spot.clear()
		return
	var at: Vector3 = block.to_local(player.global_position)
	var storey: int = roundi(at.y / block.height_step) + 1
	if storey < 0 or storey >= block.levels.size():
		return
	if absf(at.y - block.levels[storey].position.y) > 0.3:
		return
	if CORRIDOR.has_point(Vector2(at.x, at.z)):
		GameState.spot.assign([storey, at.x, at.z, player.global_rotation.y])


## Stays in the own room if the way there is closed by now.
func return_there() -> void:
	if GameState.spot.is_empty() or GameState.pending_pillar != 0:
		return
	var spot: Array[float] = GameState.spot.duplicate()
	set_physics_process(false)
	# The grilles find their floors first.
	await get_tree().physics_frame
	await get_tree().physics_frame
	set_physics_process(true)
	var storey: int = roundi(spot[0])
	if storey < 0 or storey >= block.levels.size():
		return
	if not CORRIDOR.has_point(Vector2(spot[1], spot[2])):
		return
	if ways.top != ways.OPEN and storey > ways.top:
		return
	if ways.bottom != ways.OPEN and storey < ways.bottom:
		return
	var level: Node3D = block.levels[storey]
	var there: Transform3D = Transform3D(
		Basis(Vector3.UP, spot[3]), level.to_global(Vector3(spot[1], 0.05, spot[2]))
	)
	if player.test_move(there, Vector3.UP * 0.02, null, 0.001, true):
		return
	player.global_transform = there
	player.reset_physics_interpolation()
