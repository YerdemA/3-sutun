extends Node3D

const TEXT: Resource = preload("res://data/exterior_text.tres")
const SURFACE: Shader = preload("res://shaders/courtyard.gdshader")
const FINISHES: Dictionary[String, int] = {
	"facade": 1,
	"tower": 1,
	"asphalt": 2,
	"pave": 2,
	"stone": 3,
	"grass": 4,
	"glow": 5,
	"lobby": 6,
	"roof": 7
}

@onready var player: CharacterBody3D = %Player


func _ready() -> void:
	$Building/Sign.text = TEXT.get_meta("dorm_name")
	var camera: Camera3D = player.get_viewport().get_camera_3d()
	camera.rotation_degrees.x = 15.5
	camera.fov = 64.0
	var surfaces: Dictionary[String, ShaderMaterial] = {}
	for part: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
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
				surfaces[key] = surface
			part.set_surface_override_material(index, surfaces[key])
