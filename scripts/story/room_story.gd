extends Node

## Child of the player's room. Shows the pillar that is due to fall and keeps the
## front of the building in step with the story.

const PillarView = preload("res://scripts/exam_hall/presentation/pillar_view.gd")
const PillarBank = preload("res://scripts/exam_hall/presentation/pillar_bank.gd")

@export var window: PillarView
@export var facade: PillarBank


func _ready() -> void:
	window.collapse_finished.connect(_on_collapse_finished)
	_begin.call_deferred()


func _begin() -> void:
	# In the morning all three stand again.
	if GameState.chapter == GameState.Chapter.ENDING:
		return
	for index: int in range(1, GameState.fallen_pillars + 1):
		facade.collapse(index, true)
	if GameState.pending_pillar not in [1, 2]:
		return
	var player: CharacterBody3D = %Player
	player.position = GameState.config.room_arrival
	player.rotation = Vector3.ZERO
	show_pending()


## The third pillar is seen from the final corridor instead.
func show_pending() -> void:
	if GameState.pending_pillar not in [1, 2]:
		return
	var player: CharacterBody3D = %Player
	window.arm(GameState.pending_pillar, player.get_node("Camera3D"))


func _on_collapse_finished(index: int) -> void:
	facade.collapse(index, true)
	GameState.confirm_pillar_fall(index)
