extends Node3D

const NUMBERS: Resource = preload("res://data/dorm_numbers.tres")
const SURFACE: Shader = preload("res://shaders/ps1_surface.gdshader")
const INTERIOR: Environment = preload("res://data/ps1_environment.tres")
const GLASS: Material = preload("res://data/lobby_glass.tres")
const FINISHES: Dictionary[String, int] = {
	"ceramic": 1,
	"tilecream": 1,
	"onyx": 11,
	"brushed": 12,
	"steel": 12,
	"ledgreen": 13,
	"carpet": 14,
	"oak": 2,
	"ash": 2,
	"wood": 2,
	"birch": 2,
	"honey": 2,
	"quilt": 3,
	"fixture": 5,
	"shade": 6,
	"tile": 7,
	"band": 7,
	"stripe": 8,
	"mirror": 9,
	"ceiling": 10,
	"amber": 5
}

@export var start_in_garden: bool = false

var _last_weight: float = -1.0

@onready var player: CharacterBody3D = %Player
@onready var outside: Environment = $Grounds/Sky.environment
@onready var lighting: Environment = outside.duplicate()


func _ready() -> void:
	if start_in_garden:
		player.global_position = $Grounds/Arrival.global_position
		var camera: Camera3D = player.get_viewport().get_camera_3d()
		player.rotation_degrees.y = -18.0
		camera.rotation_degrees.x = -6.0
		camera.fov = 64.0
	else:
		$Grounds/Approach/Access.grant_entry()
	$Grounds/Sky.environment = lighting
	_update_lighting()
	_apply_finishes()
	for label: Label3D in find_children("*", "Label3D", true, false):
		var key: String = String(label.name).replace("locker_", "bed_")
		if NUMBERS.has_meta(key):
			label.text = NUMBERS.get_meta(key)


func _physics_process(_delta: float) -> void:
	_update_lighting()


func _update_lighting() -> void:
	$Block.update_visibility(player.global_position.y - $Block.global_position.y)
	var weight: float = smoothstep(0.0, 8.0, $Grounds.global_position.z - player.global_position.z)
	if is_equal_approx(weight, _last_weight):
		return
	_last_weight = weight
	lighting.ambient_light_energy = lerpf(
		outside.ambient_light_energy, INTERIOR.ambient_light_energy, weight
	)
	lighting.ambient_light_color = outside.ambient_light_color.lerp(
		INTERIOR.ambient_light_color, weight
	)
	lighting.fog_density = lerpf(outside.fog_density, INTERIOR.fog_density * .44, weight)
	lighting.fog_light_color = outside.fog_light_color.lerp(INTERIOR.fog_light_color, weight)


func _apply_finishes() -> void:
	var finishes: Dictionary[String, ShaderMaterial] = {}
	var parts: Array[Node] = $Interior.find_children("*", "MeshInstance3D", true, false)
	parts.append_array($Block.find_children("*", "MeshInstance3D", true, false))
	for part: MeshInstance3D in parts:
		for surface: int in part.mesh.get_surface_count():
			var original: StandardMaterial3D = part.get_active_material(surface)
			var key: String = original.resource_name
			if key == "tinted" or key == "night":
				part.set_surface_override_material(surface, GLASS)
				continue
			if not finishes.has(key):
				var finish: ShaderMaterial = ShaderMaterial.new()
				finish.shader = SURFACE
				finish.set_shader_parameter("tint", original.albedo_color)
				finish.set_shader_parameter("finish", FINISHES.get(key, 0))
				finishes[key] = finish
			part.set_surface_override_material(surface, finishes[key])
