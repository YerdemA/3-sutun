extends Node3D

const Places = preload("res://scripts/story/places.gd")
const NUMBERS: Resource = preload("res://data/dorm_numbers.tres")
const SURFACE: Shader = preload("res://shaders/ps1_surface.gdshader")
const INTERIOR: Environment = preload("res://data/ps1_environment.tres")
const MOVEMENT: Resource = preload("res://data/room_movement.tres")
const CREDITS: String = "res://scenes/story/credits.tscn"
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

## How old the walls, floors and ceilings look.
@export_range(0.0, 1.0) var wear: float = 1.0
## The real dorm is only a little worn.
@export_range(0.0, 1.0) var morning_wear: float = 0.12

var _last_weight: float = -1.0
## The last place inside the dorm the player was at, or looks into from afar.
var _spot: Vector3
var _interior: Environment = INTERIOR
## Everything that does not move, with its age in the shader.
var _aged: Array[ShaderMaterial] = []

@onready var player: CharacterBody3D = %Player
@onready var outside: Environment = $Grounds/Sky.environment
@onready var lighting: Environment = outside.duplicate()


func _ready() -> void:
	$Evening.asleep.connect(_on_asleep)
	if start_in_garden:
		$Evening.prepare()
		player.global_position = $Grounds/Arrival.global_position
		var camera: Camera3D = player.get_viewport().get_camera_3d()
		player.rotation_degrees.y = -18.0
		camera.rotation_degrees.x = -6.0
		camera.fov = 64.0
	else:
		$Grounds/Approach/Access.grant_entry()
	# The real dorm, before the night and after it.
	var is_real: bool = GameState.chapter in [GameState.Chapter.INTRO, GameState.Chapter.ENDING]
	if start_in_garden or is_real:
		wear = morning_wear
	_apply_finishes()
	# The garden is seen at dusk. Everyone who starts inside wakes up at 03:33, until the
	# last pillar has fallen.
	if not start_in_garden and GameState.chapter == GameState.Chapter.ENDING:
		_interior = $Morning.interior
		outside = $Morning.sky
		lighting = outside.duplicate()
		$Morning.over.connect(_on_story_over)
		$Morning.begin(self)
	elif not start_in_garden and GameState.chapter == GameState.Chapter.INTRO:
		$Evening.begin()
	elif not start_in_garden:
		_begin_night()
		if GameState.came_from == &"sleep":
			$Waking.begin()
		else:
			$LastSpot.return_there()
	$Grounds/Sky.environment = lighting
	_update_lighting()
	for label: Label3D in find_children("*", "Label3D", true, false):
		var key: String = String(label.name).replace("locker_", "bed_")
		if NUMBERS.has_meta(key):
			label.text = NUMBERS.get_meta(key)


func _begin_night() -> void:
	_interior = $Night.config.interior
	outside = $Night.config.sky
	lighting = outside.duplicate()
	$Night.begin(self)


## Behind the closed lids the dorm grows old, dark and empty.
func _on_asleep() -> void:
	if has_node("Arrival"):
		$Arrival.queue_free()
	$Interior/HallDoor.shut_at_once()
	player.settings = MOVEMENT
	wear = 1.0
	for finish: ShaderMaterial in _aged:
		finish.set_shader_parameter("wear", wear)
	_begin_night()
	$Grounds/Sky.environment = lighting
	_last_weight = -1.0
	_update_lighting()
	$Waking.begin()
	$Evening.end()


func _physics_process(_delta: float) -> void:
	_update_lighting()


## The next start is a new game.
func _on_story_over() -> void:
	GameSettings.has_finished = true
	GameSettings.save()
	GameState.reset()
	SaveSystem.clear()
	SceneFade.change_to(get_tree(), CREDITS)


## Shows the building around `spot`, although the player is far away from it.
func look_in(spot: Vector3) -> void:
	_spot = spot
	_update_lighting()


func _update_lighting() -> void:
	if player.global_position.x < Places.SPACING / 2.0:
		_spot = player.global_position
	$Block.update_visibility($Block.to_local(_spot))
	$Interior.visible = $Block.levels[2].visible
	var weight: float = smoothstep(0.0, 8.0, $Grounds.global_position.z - _spot.z)
	if is_equal_approx(weight, _last_weight):
		return
	_last_weight = weight
	lighting.ambient_light_energy = lerpf(
		outside.ambient_light_energy, _interior.ambient_light_energy, weight
	)
	lighting.ambient_light_color = outside.ambient_light_color.lerp(
		_interior.ambient_light_color, weight
	)
	lighting.fog_density = lerpf(outside.fog_density, _interior.fog_density * .44, weight)
	lighting.fog_light_color = outside.fog_light_color.lerp(_interior.fog_light_color, weight)


func _apply_finishes() -> void:
	var finishes: Dictionary[String, ShaderMaterial] = {}
	var parts: Array[Node] = $Interior.find_children("*", "MeshInstance3D", true, false)
	parts.append_array($Block.find_children("*", "MeshInstance3D", true, false))
	parts.append_array($Signs/Bed.find_children("*", "MeshInstance3D", true, false))
	for part: MeshInstance3D in parts:
		for surface: int in part.mesh.get_surface_count():
			var original: StandardMaterial3D = part.get_active_material(surface)
			var key: String = original.resource_name
			if key == "tinted" or key == "night":
				part.set_surface_override_material(surface, GLASS)
				continue
			var linen: Color = (
				part.get_meta("linen", Color.WHITE) if key in ["quilt", "stripe"] else Color.WHITE
			)
			var cache_key: String = key if linen == Color.WHITE else key + linen.to_html()
			var moves: bool = _moves(part)
			if moves:
				cache_key += "moving"
			if not finishes.has(cache_key):
				var finish: ShaderMaterial = ShaderMaterial.new()
				finish.shader = SURFACE
				finish.set_shader_parameter("tint", original.albedo_color)
				finish.set_shader_parameter("finish", FINISHES.get(key, 0))
				finish.set_shader_parameter("linen", linen)
				finish.set_shader_parameter("wear", 0.0 if moves else wear)
				finish.set_shader_parameter("floor_height", global_position.y)
				finish.set_shader_parameter("storey", $Block.height_step)
				finishes[cache_key] = finish
				if not moves:
					_aged.append(finish)
			part.set_surface_override_material(surface, finishes[cache_key])


func _moves(part: Node) -> bool:
	var node: Node = part
	while node != self:
		if node is AnimatableBody3D:
			return true
		node = node.get_parent()
	return false
