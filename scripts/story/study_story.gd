extends Node

## Child of the study hall. Remembers the lost student's card once it was found.

@export var card: CollisionObject3D


func _ready() -> void:
	card.connect("interacted", _on_card_used)


func _on_card_used(_actor: Node3D) -> void:
	GameState.find_student_card()
