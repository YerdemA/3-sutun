extends GutHookScript

## Keeps test runs away from the player's real save file.


func run() -> void:
	# Several runs at the same time must not see the saves of each other.
	SaveSystem.path = "user://test_save_%d.json" % OS.get_process_id()
	GameSettings.path = "user://test_settings_%d.cfg" % OS.get_process_id()
