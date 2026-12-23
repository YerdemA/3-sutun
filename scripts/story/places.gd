extends RefCounted

## Brings a place that was built as its own scene into the one world of the game. It stands
## far beside the building, on the height of the floor whose door leads there.

const SPACING: float = 400.0


## `slot` keeps the places apart. The player walks in later through a Passage.
static func bring(
	scene: PackedScene, world: Node3D, player: CharacterBody3D, slot: int, height: float
) -> Node3D:
	var place: Node3D = scene.instantiate()
	# Its own player and light belong to the preview of that scene.
	for part: String in ["PS1View", "Daylight"]:
		if place.has_node(part):
			place.get_node(part).free()
	place.set_meta("air", _take_air(place))
	for node: Node in [place] + place.find_children("*", "", true, false):
		if "player" in node:
			node.set("player", player)
		if "hosted" in node:
			node.set("hosted", true)
	place.position = Vector3(slot * SPACING, height, 0)
	world.add_child(place)
	return place


static func _take_air(place: Node3D) -> Environment:
	var found: Array[Node] = place.find_children("*", "WorldEnvironment", true, false)
	if found.is_empty():
		return null
	var air: Environment = (found[0] as WorldEnvironment).environment
	for node: Node in found:
		node.free()
	# Its light may change, and the other places share the file.
	return air.duplicate()
