extends Node3D

const NUMBERS: Resource = preload("res://data/dorm_numbers.tres")
const SURFACE: Shader = preload("res://shaders/ps1_surface.gdshader")
const FINISHES: Dictionary[String, int] = {
	"ceramic": 1,
	"oak": 2,
	"ash": 2,
	"wood": 2,
	"birch": 2,
	"honey": 2,
	"quilt": 3,
	"night": 4,
	"fixture": 5,
	"shade": 6,
	"tile": 7,
	"band": 7,
	"stripe": 8,
	"mirror": 9,
	"ceiling": 10
}


func _ready() -> void:
	var finishes: Dictionary[String, ShaderMaterial] = {}
	for part: MeshInstance3D in $Interior.find_children("*", "MeshInstance3D", true, false):
		for surface: int in part.mesh.get_surface_count():
			var original: StandardMaterial3D = part.get_active_material(surface)
			var key: String = original.resource_name
			if not finishes.has(key):
				var finish: ShaderMaterial = ShaderMaterial.new()
				finish.shader = SURFACE
				finish.set_shader_parameter("tint", original.albedo_color)
				finish.set_shader_parameter("finish", FINISHES.get(key, 0))
				finishes[key] = finish
			part.set_surface_override_material(surface, finishes[key])
	for label: Label3D in $Interior.find_children("*", "Label3D"):
		label.text = NUMBERS.get_meta(String(label.name).replace("locker_", "bed_"))
