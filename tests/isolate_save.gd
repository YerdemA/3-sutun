extends GutHookScript

## Keeps test runs away from the player's real save file.


func run() -> void:
	SaveSystem.path = "user://test_save.json"
