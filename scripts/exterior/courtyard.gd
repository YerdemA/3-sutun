extends Node3D

const TEXT: Resource = preload("res://data/exterior_text.tres")
const SURFACE: Shader = preload("res://shaders/courtyard.gdshader")
const FINISHES: Dictionary[String, int] = {
	"facade": 1,
	"campus": 11,
	"valley": 12,
	"kiosk_wall": 13,
	"tower": 1,
	"asphalt": 2,
	"pave": 2,
	"stone": 3,
	"grass": 4,
	"pine": 8,
	"sage": 8,
	"leaf": 8,
	"cedar": 9,
	"glow": 5,
	"fixture": 5,
	"lobby": 6,
	"glass": 10,
	"roof": 7
}


func _ready() -> void:
	$Building/Sign.text = TEXT.get_meta("dorm_name")
	var surfaces: Dictionary[String, ShaderMaterial] = {}
	for part: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		part.layers = 2
		if part.mesh is not ArrayMesh:
			continue
		for index: int in part.mesh.get_surface_count():
			var original: StandardMaterial3D = part.get_active_material(index)
			var key: String = original.resource_name
			if not surfaces.has(key):
				var surface: ShaderMaterial = ShaderMaterial.new()
				surface.shader = SURFACE
				surface.set_shader_parameter("tint", original.albedo_color)
				surface.set_shader_parameter("finish", FINISHES.get(key, 0))
				surface.set_shader_parameter("garden_origin", global_position)
				surfaces[key] = surface
			part.set_surface_override_material(index, surfaces[key])
