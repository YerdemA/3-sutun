extends StaticBody3D

const SETTINGS: Resource = preload("res://data/lobby_text.tres")


func _ready() -> void:
	$Title.text = SETTINGS.get_meta("missing_title")


func interact(actor: CharacterBody3D) -> void:
	scan(actor)


func scan(player: CharacterBody3D) -> void:
	var feet: Vector3 = to_local(player.global_position)
	if (
		feet.z > 0
		and feet.distance_to(Vector3(0.86, 0, 0)) < float(SETTINGS.get_meta("scan_range"))
	):
		grant_entry()


func grant_entry() -> void:
	$Check.disabled = true
	$Status.light_color = Color(0.08, 1.0, 0.25)
