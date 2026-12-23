extends Node

const Ink = preload("res://scripts/loneliness/trace_ink.gd")
const Night = preload("res://scripts/atmosphere/night.gd")
const Block = preload("res://scripts/lobby/block.gd")
const DarkWriting = preload("res://scripts/loneliness/dark_writing.gd")
const PhoneRoom = preload("res://scripts/loneliness/phone_room.gd")
const SteamMirror = preload("res://scripts/loneliness/steam_mirror.gd")
const StepsAbove = preload("res://scripts/loneliness/steps_above.gd")
const CanteenWay = preload("res://scripts/loneliness/canteen_way.gd")
const PHONE_ROOM: PackedScene = preload("res://scenes/loneliness/phone_room.tscn")
const STEAM_MIRROR: PackedScene = preload("res://scenes/loneliness/steam_mirror.tscn")
const SmallSteps = preload("res://scripts/loneliness/small_steps.gd")
const SMALL_STEPS: PackedScene = preload("res://scenes/loneliness/small_steps.tscn")
## A bench in the garden, as seen from the entrance level.
const BENCH: Vector3 = Vector3(7.2, -0.701, 31.15)
const STEPS_ABOVE: PackedScene = preload("res://scenes/loneliness/steps_above.tscn")
## These doors are open in Bölüm 2, see data/rooms_config.tres.
const PHONE_DOOR: Vector3 = Vector3(-20.54, 0, -11)
const STEAM_DOOR: Vector3 = Vector3(17.06, 0, -11)
const STEPS_END: Vector3 = Vector3(5.6, 1.2, -10.94)
## The front rim of the washbasin.
const BASIN: Vector3 = Vector3(-1.05, .915, 1.35)
const LEVER: Vector3 = Vector3(.8, 1.0545, -.086)
const SCARVES: Array[PackedScene] = [
	preload("res://assets/models/scarf_1.glb"),
	preload("res://assets/models/scarf_2.glb"),
	preload("res://assets/models/scarf_3.glb"),
	preload("res://assets/models/scarf_4.glb")
]

const WRITING: Vector2 = Vector2(1.05, 1.4)

@export var block: Block
@export var night: Night
@export var interior: Node3D
@export var player: CharacterBody3D
@export var canteen_way: CanteenWay

var _placed: Array[Node3D] = []


func _ready() -> void:
	GameState.chapter_changed.connect(_update)
	GameState.traces.trace_found.connect(_on_trace_found)
	_update.call_deferred(GameState.chapter)
	# Not a lambda: a deferred one crashes the engine when this node is freed first.
	night.started.connect(_on_night_started, CONNECT_DEFERRED)


func _on_night_started() -> void:
	_update(GameState.chapter)


func _update(chapter: GameState.Chapter) -> void:
	if not night.begun or chapter != GameState.Chapter.LONELINESS:
		for part: Node3D in _placed:
			if is_instance_valid(part):
				part.queue_free()
		_placed.clear()
		canteen_way.clear()
		for id: StringName in GameState.traces.config.all_ids():
			night.release_light(id)
		return
	if not _placed.is_empty():
		return
	# Up to floor 2: the building the player knows.
	var floors: Array[Node3D] = block.levels
	_page(1, interior, Vector3(-.32, 1.52, 1.38), 90)
	var spot: Marker3D = canteen_way.prepare().page_spot
	_page(2, spot, Vector3.ZERO, 0)
	_page(3, floors[0], Vector3(-15.7, 1.49, -8.06), 180)
	_page(5, floors[1], BENCH, 76)
	_writing(1, 2, -5.8)
	# Rim of the first washer on the left, then the outer handrail above the lobby.
	_scarf(1, floors[0], Vector3(9.235, .764, -6.69), 90)
	_scarf(2, floors[1], Vector3(12.365, 1.51, -17.75), 90)
	# One floor, one story each.
	_scarf(3, floors[3].get_node("EastRoom/HallDoor"), LEVER, 180)
	_dark_writing()
	_phone_room()
	_steam_mirror()
	_steps_above()
	_small_steps()
	_page(6, floors[10], Vector3(10.7, 0, -13.4), 12)
	_writing(4, 10, -5.8)
	# A lamp stays on wherever something can still be found.
	for part: Node3D in _placed:
		var trace: TracePickup = part as TracePickup
		if trace and not GameState.traces.has(trace.trace_id):
			night.hold_light(trace.trace_id, trace.global_position)


func _small_steps() -> void:
	var story: SmallSteps = SMALL_STEPS.instantiate()
	_mount(block.levels[1], story, Vector3.ZERO, 0)
	story.begin(player, GameState.traces.has(&"page_5"))


func _dark_writing() -> void:
	var trace: TracePickup = _writing(2, 4, 5.8)
	var dark: DarkWriting = DarkWriting.new()
	dark.night = night
	dark.player = player
	trace.add_child(dark)
	dark.begin(trace)


func _phone_room() -> void:
	var room: Node3D = block.nearest_door(5, PHONE_DOOR).get_parent()
	var story: PhoneRoom = PHONE_ROOM.instantiate()
	_mount(room, story, Vector3.ZERO, 0)
	story.begin(player, GameState.traces.has(&"scarf_4"))
	_scarf(4, room, BASIN, 0)


func _steam_mirror() -> void:
	var room: Node3D = block.nearest_door(6, STEAM_DOOR).get_parent()
	var story: SteamMirror = STEAM_MIRROR.instantiate()
	_mount(room, story, Vector3.ZERO, 0)
	var is_over: bool = GameState.traces.has(&"writing_3")
	story.begin(is_over)
	if not is_over:
		story.written.connect(_offer_mirror.bind(story))


func _offer_mirror(story: SteamMirror) -> void:
	var body: TracePickup = _pickup(&"writing_3")
	_shape(body, Vector3(.78, .8, .02), Vector3(0, 0, .012))
	story.get_node("Glass").add_child(body)


func _steps_above() -> void:
	_page(4, block.levels[8], STEPS_END, 0)
	var steps: StepsAbove = STEPS_ABOVE.instantiate()
	steps.block = block
	steps.player = player
	steps.goal = STEPS_END * Vector3(1, 0, 1)
	_mount(block.levels[8], steps, Vector3.ZERO, 0)


func _on_trace_found(id: StringName, _total: int) -> void:
	night.set_held_light(id, true)
	night.release_light(id)


func _mount(parent: Node3D, part: Node3D, at: Vector3, yaw: float) -> void:
	part.position = at
	part.rotation_degrees.y = yaw
	parent.add_child(part)
	_placed.append(part)


func _shape(body: StaticBody3D, size: Vector3, at: Vector3) -> void:
	var hit: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	hit.shape = box
	hit.position = at
	body.add_child(hit)


func _pickup(id: StringName) -> TracePickup:
	var body: TracePickup = TracePickup.new()
	body.trace_id = id
	body.name = id
	return body


func _page(index: int, parent: Node3D, at: Vector3, yaw: float) -> void:
	var body: TracePickup = _pickup(GameState.traces.config.page_ids[index - 1])
	body.add_child(Ink.sheet(body.trace_id))
	if index in [1, 3, 4]:
		body.add_child(Ink.strip())
		body.rotation_degrees.x = 90
	if index == 5:
		# Stands out of the bench, whose body would catch the ray.
		_shape(body, Vector3(.5, .6, .76), Vector3(0, .25, 0))
	else:
		_shape(body, Vector3(.28, .012, .35), Vector3(0, .006, 0))
	_mount(parent, body, at, yaw)


func _writing(index: int, level: int, x: float) -> TracePickup:
	var body: TracePickup = _pickup(GameState.traces.config.writing_ids[index - 1])
	Ink.writing(body, body.trace_id, WRITING)
	_shape(body, Vector3(WRITING.x, WRITING.y, .02), Vector3(0, 0, .01))
	_mount(block.levels[level], body, Vector3(x, 1.42, -10.94), 0)
	return body


func _scarf(index: int, parent: Node3D, at: Vector3, yaw: float) -> void:
	var body: TracePickup = _pickup(GameState.traces.config.scarf_ids[index - 1])
	var fragment: Node3D = SCARVES[index - 1].instantiate()
	if index >= 4:
		# Fit the loose threads to the lever while keeping the fold on its upper edge.
		fragment.scale.y = .78
		fragment.position.y = .002
	body.add_child(fragment)
	Ink.finish(body, true)
	if index == 1:
		Ink.caption(body, body.trace_id, Vector3(0, -.177, .084), .031).rotation.x = .21
	var long: bool = index < 3
	var height: float = .48 if long else .32
	_shape(
		body,
		Vector3(.22 if long else .12, height, .094),
		Vector3(0, .04 - height / 2, .048 if index == 1 else 0)
	)
	_mount(parent, body, at, yaw)
