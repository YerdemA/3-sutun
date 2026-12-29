extends Resource

## What the floors of the game sound like, and how the places around them echo.
## The nearest entry on the way up from the floor counts: first `regions`, by the name of a
## node, then the scenes, by the name of their file.

## Name of a node to its echo.
@export var region_echoes: Dictionary[String, StringName] = {}
@export var region_floors: Dictionary[String, StringName] = {}
## Name of a scene file to its echo.
@export var echoes: Dictionary[String, StringName] = {}
@export var floors: Dictionary[String, StringName] = {}
## Parts of a floor that differ from the rest of it, on x and z of that scene.
@export var wet_patches: Dictionary[String, Rect2] = {}
@export var carpet_patches: Dictionary[String, Rect2] = {}
## For each echo: size of the room, how much the walls swallow, how loud it is, and the time
## until it comes back in milliseconds.
@export var looks: Dictionary[StringName, Vector4] = {}
## How fast one echo turns into the next.
@export var change_seconds: float = 0.5


func echo_of(ground: Node) -> StringName:
	return _find(ground, region_echoes, echoes)


## `at` is the place of the foot in the world.
func floor_of(ground: Node, at: Vector3) -> StringName:
	var node: Node = ground
	while node:
		var scene: String = _scene(node)
		if node is Node3D and (wet_patches.has(scene) or carpet_patches.has(scene)):
			var here: Vector3 = (node as Node3D).to_local(at)
			var spot: Vector2 = Vector2(here.x, here.z)
			if wet_patches.has(scene) and wet_patches[scene].has_point(spot):
				return &"wet"
			if carpet_patches.has(scene) and carpet_patches[scene].has_point(spot):
				return &"carpet"
		node = node.get_parent()
	return _find(ground, region_floors, floors)


static func _find(
	ground: Node, regions: Dictionary[String, StringName], scenes: Dictionary[String, StringName]
) -> StringName:
	var node: Node = ground
	while node:
		if regions.has(String(node.name)):
			return regions[String(node.name)]
		node = node.get_parent()
	node = ground
	while node:
		if scenes.has(_scene(node)):
			return scenes[_scene(node)]
		node = node.get_parent()
	return &""


static func _scene(node: Node) -> String:
	return node.scene_file_path.get_file().get_basename()
