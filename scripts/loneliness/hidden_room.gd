extends Node3D

## A blank piece of corridor wall. Once every page is found, a door with a scratched
## number stands there, with the last piece of the scarf on its handle and Defne behind it.

## A line of Defne. The story plays it from where she is.
signal spoken(line_id: StringName)
signal rescue_started

const Sight = preload("res://scripts/atmosphere/sight.gd")
const LoneConfig = preload("res://scripts/loneliness/loneliness_config.gd")
const Rescue = preload("res://scripts/loneliness/rescue.gd")
const HingedDoor = preload("res://scripts/room/hinged_door.gd")
const FIGURE: Shader = preload("res://shaders/figure.gdshader")
const TEXT: Resource = preload("res://data/defne_text.tres")

@export var config: LoneConfig
@export var blank: StaticBody3D
@export var opened: Node3D
@export var door: HingedDoor
@export var defne: InteractiveBody
@export var rescue: Rescue
@export var lamp_shade: NodePath
## Red wool that leads here. It stays readable in the dark.
@export var threads: Array[Node3D]

var revealed: bool = false


func _ready() -> void:
	for label: Label3D in find_children("Note*", "Label3D", true, false):
		label.text = TEXT.get_meta(String(label.name).to_snake_case())
	opened.hide()
	# Takes every body behind the wall out of the physics space.
	opened.process_mode = Node.PROCESS_MODE_DISABLED
	defne.interacted.connect(_on_defne_used)
	door.toggled.connect(_on_door_toggled)
	rescue.spoken.connect(spoken.emit)


## After the dorm has painted all of its walls.
func begin() -> void:
	rescue.prepare()
	(get_node(lamp_shade) as MeshInstance3D).set_surface_override_material(
		0, _lit(Color(0.85, 0.75, 0.52), 0.9)
	)
	var wool: ShaderMaterial = _lit(Color(0.62, 0.02, 0.025), 0.3)
	for thread: Node3D in threads:
		for part: MeshInstance3D in thread.find_children("*", "MeshInstance3D", true, false):
			part.set_surface_override_material(0, wool)
	if is_due():
		reveal()


func is_due() -> bool:
	return (
		GameState.chapter == GameState.Chapter.LONELINESS
		and GameState.pending_pillar == 0
		and GameState.traces.is_room_revealed()
	)


## Called every frame. The wall changes only while nobody looks at it.
func follow(camera: Camera3D) -> void:
	if revealed or not is_due():
		return
	var spot: Vector3 = door.global_position
	if (
		absf(spot.y - camera.global_position.y) > 3.0
		or Sight.is_behind(camera, spot, config.door_distance)
	):
		reveal()


func reveal() -> void:
	revealed = true
	blank.queue_free()
	opened.show()
	opened.process_mode = Node.PROCESS_MODE_INHERIT


func _on_defne_used(actor: CharacterBody3D) -> void:
	if rescue.state != Rescue.State.WAITING or not GameState.traces.is_scarf_complete():
		return
	door.set_open(false)
	rescue_started.emit()
	rescue.play(actor)


## The way out of this room is the player's own door.
func _on_door_toggled(opening: bool) -> void:
	if opening and rescue.state == Rescue.State.OVER:
		SceneFade.change_to(get_tree(), GameState.config.room_scene)


func _lit(tint: Color, warmth: float) -> ShaderMaterial:
	var surface: ShaderMaterial = ShaderMaterial.new()
	surface.shader = FIGURE
	surface.set_shader_parameter("tint", tint)
	surface.set_shader_parameter("warmth", warmth)
	return surface
