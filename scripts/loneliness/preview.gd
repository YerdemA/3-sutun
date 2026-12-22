extends Node3D

## Opens the dorm in Bölüm 2, for trying its moments without playing up to them.


func _enter_tree() -> void:
	GameState.chapter = GameState.Chapter.LONELINESS
	GameState.fallen_pillars = 1
	GameState.pending_pillar = 0
	# Four traces open the corridor behind the laundry.
	for id: StringName in GameState.traces.config.writing_ids:
		GameState.traces.collect(id)
