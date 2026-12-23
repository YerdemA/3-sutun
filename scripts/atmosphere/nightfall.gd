extends RefCounted

## Darkens the building once, when the night begins, and lists the lamps that are left.

const NightConfig = preload("res://scripts/atmosphere/night_config.gd")
const TEXT: Resource = preload("res://data/lobby_text.tres")

## Corridor lamps, one list for each floor.
var corridors: Array[Array] = []
## Every lamp with the tube it shines from.
var fixtures: Dictionary[OmniLight3D, MeshInstance3D] = {}
## The few lamps that still work.
var lit_lamps: Array[OmniLight3D] = []

var _config: NightConfig
var _dead: ShaderMaterial


func _init(config: NightConfig, dead: ShaderMaterial) -> void:
	_config = config
	_dead = dead


func darken_level(level: Node3D, index: int) -> void:
	var corridor: Array[OmniLight3D] = []
	var meshes: Array[MeshInstance3D] = []
	for mesh: MeshInstance3D in level.find_children("*", "MeshInstance3D", true, false):
		if mesh.mesh.get_surface_count() == 1 and _is_fixture(mesh, 0):
			meshes.append(mesh)
			mesh.set_surface_override_material(0, _dead)
	for room: Node in level.get_children():
		if room.has_node("Contents"):
			darken_room(room, false)
	for lamp: OmniLight3D in level.find_children("*", "OmniLight3D", true, false):
		var path: String = String(level.get_path_to(lamp))
		if "Contents" in path:
			continue
		fixtures[lamp] = _closest_mesh(lamp, meshes)
		var lit: bool
		if lamp.get_parent().get_parent() == level and "hall" in path.to_lower():
			lit = corridor.size() % _config.lit_every == (index + 1) % _config.lit_every
			corridor.append(lamp)
		else:
			# One lamp at the lifts and one on the way up keep the stairs walkable.
			# The far corner of the laundry keeps its own.
			lit = (
				path.ends_with("t/Lamp9")
				or path.ends_with("stair_turn/Lamp3")
				or path == "Laundry/Lamp10"
			)
		lamp.light_color = _config.lamp_color
		lamp.light_energy = _config.lamp_energy
		if lit:
			lit_lamps.append(lamp)
	corridors.append(corridor)
	for label: Label3D in level.find_children("*", "Label3D", true, false):
		if label.text != String(TEXT.get_meta("exit")):
			label.shaded = true
			continue
		var glow: OmniLight3D = OmniLight3D.new()
		glow.light_color = _config.exit_color
		glow.light_energy = _config.exit_energy
		glow.omni_range = 4.0
		glow.position = label.position + Vector3(0, -0.1, 0.5)
		level.add_child(glow)


func darken_room(room: Node3D, own: bool) -> void:
	for mesh: MeshInstance3D in room.find_children("*", "MeshInstance3D", true, false):
		for surface: int in mesh.mesh.get_surface_count():
			if _is_fixture(mesh, surface):
				mesh.set_surface_override_material(surface, _dead)
	for lamp: OmniLight3D in room.find_children("*", "OmniLight3D", true, false):
		if lamp.name == &"WindowLight":
			lamp.light_color = _config.moon_color
			lamp.light_energy = _config.window_energy
			lamp.position += Vector3(0, -0.7, -1.2)
		elif own and lamp.name == &"BathLight":
			lamp.light_energy = _config.bathroom_energy
		else:
			lamp.hide()


## Falls through the window of the player's room onto the floor between the beds.
func moonbeam(room: Node3D) -> void:
	var beam: SpotLight3D = SpotLight3D.new()
	beam.light_color = _config.moon_color
	beam.light_energy = _config.beam_energy
	beam.spot_range = 11.0
	beam.spot_angle = 24.0
	beam.shadow_enabled = true
	room.add_child(beam)
	beam.position = Vector3(-0.7, 3.4, -8.6)
	beam.look_at(room.to_global(Vector3(0.35, 0.0, -3.4)))


func _closest_mesh(lamp: OmniLight3D, meshes: Array[MeshInstance3D]) -> MeshInstance3D:
	var best: MeshInstance3D = null
	var closest: float = 1.6
	for mesh: MeshInstance3D in meshes:
		var center: Vector3 = mesh.global_transform * mesh.mesh.get_aabb().get_center()
		var distance: float = center.distance_to(lamp.global_position)
		if distance < closest:
			closest = distance
			best = mesh
	return best


func _is_fixture(mesh: MeshInstance3D, surface: int) -> bool:
	var paint: Material = mesh.mesh.surface_get_material(surface)
	return paint != null and paint.resource_name == "fixture"
