extends GutTest

const SOURCES: String = "res://assets/source/"


## A second part with the same name silently replaces the first one in the exported model.
## That is how the glass of the ground floor was once lost.
func test_every_part_of_a_model_has_its_own_name() -> void:
	var part: RegEx = RegEx.create_from_string("(?m)^(\\w+) = ")
	var checked: int = 0
	for file: String in DirAccess.get_files_at(SOURCES):
		if file.get_extension() != "sculta":
			continue
		var names: Dictionary[String, bool] = {}
		for found: RegExMatch in part.search_all(FileAccess.get_file_as_string(SOURCES + file)):
			assert_false(names.has(found.get_string(1)), "%s: %s" % [file, found.get_string(1)])
			names[found.get_string(1)] = true
		checked += 1
	assert_gt(checked, 0)
