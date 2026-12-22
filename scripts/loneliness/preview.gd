extends Node3D

## Opens the dorm in Bölüm 2, for trying its moments without playing up to them.


func _enter_tree() -> void:
	GameState.chapter = GameState.Chapter.LONELINESS
	GameState.fallen_pillars = 1
	GameState.pending_pillar = 0
