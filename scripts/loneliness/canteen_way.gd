extends Way

## Child of the dorm. The door at the end of the entrance floor leads into the cafeteria
## during Bölüm 2, as often as the player likes.

const Canteen = preload("res://scripts/loneliness/canteen.gd")
const Night = preload("res://scripts/atmosphere/night.gd")
const Block = preload("res://scripts/lobby/block.gd")
const CANTEEN: PackedScene = preload("res://scenes/loneliness/canteen.tscn")
const PAGE: StringName = &"page_2"
## The floor and the spot of the door, see data/rooms_config.tres.
const FLOOR: int = 1
const DOOR: Vector3 = Vector3(20.54, 0, -11)
const SLOT: int = 5
## A step into the corridor, and a spot between the tables.
const FRONT: Vector3 = Vector3(20.54, 0, -9.5)
const INSIDE: Vector3 = Vector3(4.0, 0, 0)

@export var night: Night
@export var block: Block
@export var visitor: CharacterBody3D

var canteen: Canteen


func _ready() -> void:
	dorm = get_parent()
	player = visitor


## The place with the page, built on the first call.
func prepare() -> Canteen:
	if canteen:
		return canteen
	var level: Node3D = block.levels[FLOOR]
	var height: float = dorm.to_local(level.global_position).y
	canteen = Places.bring(CANTEEN, dorm, player, SLOT, height)
	canteen.begin(player, GameState.traces.has(PAGE))
	var passage: Passage = join(
		block.nearest_door(FLOOR, DOOR),
		level.to_global(FRONT),
		canteen.get_node("Door"),
		canteen.to_global(INSIDE),
		null
	)
	passage.round_trip = true
	passage.entered.connect(canteen.arrive)
	GameState.traces.trace_found.connect(_on_trace_found)
	return canteen


func clear() -> void:
	if canteen == null:
		return
	GameState.traces.trace_found.disconnect(_on_trace_found)
	finish_all()
	canteen.queue_free()
	canteen = null


func _on_trace_found(id: StringName, _total: int) -> void:
	if id == PAGE:
		canteen.fill()
