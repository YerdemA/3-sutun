extends Node3D

## Start of the game. The menu is the board at the garden gate. A new game goes on from
## there without a cut: the notice, two students in passing, the walk up to the pillars.

enum State { MENU, SCENE, GONE }

const OpeningConfig = preload("res://scripts/opening/opening_config.gd")
const MenuPaper = preload("res://scripts/opening/menu_paper.gd")
const Eyes = preload("res://scripts/ending/eyes.gd")
const TEXT: Resource = preload("res://data/opening_text.tres")
const LINES: DialogueResource = preload("res://dialogue/opening.dialogue")
const ROOM: String = "res://scenes/room/dorm_room.tscn"
const FADED: Color = Color(0.36, 0.2, 0.17)

@export var config: OpeningConfig
@export var player: CharacterBody3D
@export var reader: Node3D
@export var steps: Array[AudioStream] = []
@export var voices: Dictionary[StringName, AudioStream] = {}

var state: State = State.MENU
var papers: Dictionary[StringName, MenuPaper] = {}

var _stride: float = 0.0
var _walkers: Array[Node3D] = []

@onready var eyes: Eyes = $Eyes
@onready var _board: Node3D = $MenuBoard
@onready var _voice: AudioStreamPlayer3D = $Voice
@onready var _life: Node3D = $GardenLife
@onready var _passers: Array[Node3D] = [_life.get_node("PasserA"), _life.get_node("PasserB")]


func _ready() -> void:
	_pin(&"title", "TitlePaper", 0.62)
	_pin(&"continue", "PaperContinue", 0.55).interacted.connect(_on_continue)
	_pin(&"new", "PaperNew", 0.55).interacted.connect(_on_new)
	_pin(&"quit", "PaperQuit", 0.55).interacted.connect(_on_quit)
	# The title only looks back.
	papers[&"title"].collision_layer = 0
	_board.get_node("PaperContinue").visible = SaveSystem.has_save()
	if not SaveSystem.has_save():
		papers[&"continue"].process_mode = Node.PROCESS_MODE_DISABLED
	var notice: Node3D = _board.get_node("MissingNotice")
	var size: Vector2 = notice.get_meta("paper_size")
	for words: Array in [["missing", 0.36, 0.13], ["missing_year", -0.36, 0.1]]:
		var text: Label3D = MenuPaper.label(TEXT.get_meta(words[0]), size.y * words[2], FADED)
		text.position.y = size.y * words[1]
		notice.add_child(text)
	for passer: Node3D in _passers:
		passer.hide()
	$CaptionTimer.timeout.connect($Subtitles.caption.hide)
	_stand.call_deferred()


func _pin(id: StringName, paper: String, share: float) -> MenuPaper:
	var body: StaticBody3D = StaticBody3D.new()
	body.set_script(MenuPaper)
	body.name = "Touch"
	var sheet: MenuPaper = body as Node as MenuPaper
	sheet.hand = "press"
	_board.get_node(paper).add_child(sheet)
	sheet.write(TEXT.get_meta(id), share)
	papers[id] = sheet
	return sheet


## After the dorm has put the player at the gate.
func _stand() -> void:
	eyes.take(player)
	player.rooted = true
	var spot: Marker3D = _board.get_node("StandSpot")
	player.global_position = spot.global_position
	player.global_rotation = Vector3(0, spot.global_rotation.y, 0)
	eyes.camera.rotation.x = 0.0


func _on_continue(_actor: CharacterBody3D) -> void:
	if state != State.MENU or not SaveSystem.load_game():
		return
	state = State.GONE
	SceneFade.change_to(get_tree(), ROOM)


func _on_quit(_actor: CharacterBody3D) -> void:
	if state != State.MENU:
		return
	state = State.GONE
	await eyes.pause(0.5)
	get_tree().quit()


func _on_new(_actor: CharacterBody3D) -> void:
	if state != State.MENU:
		return
	state = State.SCENE
	GameState.begin_story()
	await eyes.pause(0.5)
	$Wind.play()
	for paper: String in ["TitlePaper", "PaperContinue", "PaperNew", "PaperQuit"]:
		var touch: MenuPaper = _board.get_node(paper).get_node("Touch")
		touch.blow_away(config.wind_seconds * randf_range(0.7, 1.1))
	await eyes.pause(config.wind_seconds * 0.8)
	await _read_notice()
	await _meet_passers()
	await _go_in()


func _read_notice() -> void:
	player.set_held(true)
	var notice: Vector3 = _board.get_node("MissingNotice").global_position
	var here: Vector3 = player.global_position
	await eyes.look(here, notice, config.turn_seconds, config.notice_fov)
	_send_walkers()
	await eyes.pause(config.notice_seconds)
	await eyes.look(here, notice + Vector3.LEFT * 0.4, 1.0)
	player.set_held(false)


## Two students go past behind the player and through the gate.
func _send_walkers() -> void:
	for index: int in _passers.size():
		var passer: Node3D = _passers[index]
		passer.show()
		_play(passer, "walk")
		_follow(passer, $PasserWay.get_children(), Vector3(0, 0, index * 0.75))


func _play(who: Node3D, motion: String) -> void:
	var player_node: AnimationPlayer = who.find_children("*", "AnimationPlayer", true, false)[0]
	player_node.play(motion)


func _follow(who: Node3D, way: Array[Node], aside: Vector3) -> void:
	who.global_position = way[0].global_position + aside
	for mark: Node3D in way.slice(1):
		var goal: Vector3 = mark.global_position + aside.rotated(Vector3.UP, mark.rotation.y)
		var gone: Vector3 = goal - who.global_position
		var yaw: float = who.rotation.y + angle_difference(who.rotation.y, atan2(-gone.x, -gone.z))
		var move: Tween = who.create_tween().set_parallel()
		move.tween_property(who, "global_position", goal, gone.length() / config.passer_speed)
		move.tween_property(who, "rotation:y", yaw, 0.5)
		await move.finished
	who.hide()


func _meet_passers() -> void:
	await _say(&"passer_missing", _passers[0])
	await _say(&"passer_ran", _passers[1])


func _say(id: StringName, who: Node3D) -> void:
	_voice.reparent(who, false)
	_voice.position = Vector3.UP * 1.6
	_voice.stream = voices.get(id)
	_voice.play()
	var line: DialogueLine = await LINES.get_next_dialogue_line(String(id))
	$Subtitles.caption.text = line.text
	$Subtitles.caption.show()
	$CaptionTimer.start(config.line_seconds)
	await eyes.pause(config.line_seconds + config.line_pause)


## Past the reader and up the path. The feet go by themselves, the head is free.
func _go_in() -> void:
	var way: Array[Node] = $PlayerWay.get_children()
	player.set_held(true)
	var first: Vector3 = way[0].global_position
	var pace: float = player.global_position.distance_to(first) / config.walk_speed
	await _walk_and_look(first, reader.global_position + Vector3(0.86, 1.34, 0.1), pace)
	player.get_node("Camera3D/Arm").use($ReaderTouch, "press")
	await eyes.pause(config.reader_seconds * 0.3)
	reader.grant_entry()
	await eyes.pause(config.reader_seconds)
	var building: Vector3 = Vector3(0, 3.4, 4)
	var second: Vector3 = way[1].global_position
	pace = player.global_position.distance_to(second) / config.walk_speed
	await _walk_and_look(second, building, pace)
	player.set_held(false)
	for mark: Node3D in way.slice(2):
		await _walk(mark.global_position)
		if mark == way[-2]:
			state = State.GONE
			SceneFade.change_to(get_tree(), ROOM)


func _walk_and_look(to: Vector3, target: Vector3, seconds: float) -> void:
	_walkers = [player]
	await eyes.look(to, target, seconds)
	_walkers = []


func _walk(to: Vector3) -> void:
	_walkers = [player]
	var move: Tween = create_tween()
	var seconds: float = player.global_position.distance_to(to) / config.walk_speed
	move.tween_property(player, "global_position", to, seconds)
	await move.finished
	_walkers = []


## Steps are heard for the way the feet have really gone.
func _process(delta: float) -> void:
	if _walkers.is_empty():
		return
	_stride += config.walk_speed * delta
	if _stride >= config.step_length:
		_stride = 0.0
		$Step.stream = steps.pick_random()
		$Step.play()
