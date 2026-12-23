extends AudioStreamPlayer3D

## Somebody runs along the corridor of floor 8, always to the same place. The one who
## goes up finds a page there, and hears the steps from below.

const Block = preload("res://scripts/lobby/block.gd")
const HEARD_ON: int = 7

@export var steps: Array[AudioStream] = []
@export var stride_seconds: float = 0.27
@export var stride: float = 0.95
@export var run: float = 13.0
@export var rest_seconds: Vector2 = Vector2(4.0, 7.0)

var block: Block
var player: CharacterBody3D
## Where the steps end, in the space of a level.
var goal: Vector3

var _gone: float = 0.0
var _wait: float = 2.0
var _heard: Dictionary[int, bool] = {}


func _process(delta: float) -> void:
	var storey: int = roundi(block.to_local(player.global_position).y / block.height_step) + 1
	if storey not in [HEARD_ON, HEARD_ON + 1] or GameState.traces.has(&"page_4"):
		return
	if Subtitles.is_talk(get_tree()):
		return
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = stride_seconds
	_gone += stride
	if _gone >= run:
		_gone = 0.0
		_wait = randf_range(rest_seconds.x, rest_seconds.y)
		if not _heard.has(storey):
			_heard[storey] = true
			var thought: String = "steps_above" if storey == HEARD_ON else "steps_below"
			player.get_node("InnerVoice").think(thought)
		return
	var other: Node3D = block.levels[HEARD_ON + 1 if storey == HEARD_ON else HEARD_ON]
	global_position = other.to_global(goal + Vector3((_gone - run) * signf(goal.x), 0.1, 0))
	stream = steps.pick_random()
	play()
