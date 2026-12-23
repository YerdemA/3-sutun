extends Node

## Writes one save file at every checkpoint. A broken file is ignored, never fatal.

const VERSION: int = 1

var path: String = "user://save.json"


func _ready() -> void:
	GameState.checkpoint_reached.connect(save_game)
	# Runs from the editor never touch the save of the real game.
	if OS.has_feature("editor"):
		path = "user://save_dev.json"


func has_save() -> bool:
	return GameState.is_valid_save(_read())


func save_game() -> bool:
	var temporary: String = path + ".tmp"
	var file: FileAccess = FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		push_warning("Save failed: %s" % error_string(FileAccess.get_open_error()))
		return false
	file.store_string(JSON.stringify({"version": VERSION, "state": GameState.to_save()}))
	file.close()
	# Replace in one step so a crash while writing keeps the previous save.
	return DirAccess.rename_absolute(temporary, path) == OK


## The story is over, there is nothing left to continue.
func clear() -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)


func load_game() -> bool:
	var state: Dictionary = _read()
	return not state.is_empty() and GameState.from_save(state)


func _read() -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var json: JSON = JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or json.data is not Dictionary:
		return {}
	var state: Variant = json.data.get("state")
	if int(json.data.get("version", 0)) != VERSION or state is not Dictionary:
		return {}
	return state
