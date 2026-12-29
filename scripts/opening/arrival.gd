extends Node3D

## Start of the game. The menu is the board at the garden gate. A new game goes on from
## there without a cut: the notice, two students in passing, the way home. Until the
## character is asleep the player only looks round.

enum State { MENU, SCENE, GONE }

const OpeningConfig = preload("res://scripts/opening/opening_config.gd")
const MenuPaper = preload("res://scripts/opening/menu_paper.gd")
const Eyes = preload("res://scripts/ending/eyes.gd")
const TEXT: Resource = preload("res://data/opening_text.tres")
const LINES: DialogueResource = preload("res://dialogue/opening.dialogue")
const ROOM: String = "res://scenes/room/dorm_room.tscn"
const LOGO: Texture2D = preload("res://assets/textures/logo/printed.png")
const FADED: Color = Color(0.36, 0.2, 0.17)

@export var config: OpeningConfig
@export var player: CharacterBody3D
@export var reader: Node3D
@export var voices: Dictionary[StringName, AudioStream] = {}

var state: State = State.MENU
var papers: Dictionary[StringName, MenuPaper] = {}

## Sentences for the way, each one is thought once.
var _hints: Array[StringName] = [&"at_reader", &"at_door", &"at_lifts"]

@onready var eyes: Eyes = $Eyes
@onready var _board: Node3D = $MenuBoard
@onready var _pause_menu: PauseMenu = $"../PauseMenu"
@onready var _voice: AudioStreamPlayer3D = $Voice
@onready var _life: Node3D = $GardenLife
@onready var _passers: Array[Node3D] = [_life.get_node("PasserA"), _life.get_node("PasserB")]


func _ready() -> void:
	_pin(&"title", "TitlePaper", 0.62)
	_pin(&"continue", "PaperContinue", 0.55).interacted.connect(_on_continue)
	_pin(&"new", "PaperNew", 0.55).interacted.connect(_on_new)
	_pin(&"quit", "PaperQuit", 0.55).interacted.connect(_on_quit)
	_print_logo()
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
	_write_keys()
	_board.get_node("RedThread").visible = GameSettings.has_finished
	for passer: Node3D in _passers:
		passer.hide()
	set_process(false)
	_pause_menu.is_at_board = true
	_stand.call_deferred()
	if GameState.came_from == GameState.NEW_GAME:
		_on_new.call_deferred(null)


func _print_logo() -> void:
	var logo: Sprite3D = Sprite3D.new()
	logo.name = "Logo"
	logo.texture = LOGO
	logo.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	logo.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	logo.pixel_size = (
		_board.get_node("TitlePaper").get_meta("paper_size").x * 0.88 / LOGO.get_width()
	)
	logo.position.z = 0.008
	for words: Node in papers[&"title"].find_children("*", "Label3D", true, false):
		(words as Label3D).hide()
	papers[&"title"].add_child(logo)


## Somebody has noted how the hands work.
func _write_keys() -> void:
	var at: float = 0.25
	for id: String in ["key_use", "key_pocket", "key_empty", "key_pause"]:
		var key: Label3D = MenuPaper.label(TEXT.get_meta(id), 0.085, Color(0.13, 0.11, 0.15))
		key.position.y = at
		var means: Label3D = MenuPaper.label(TEXT.get_meta(id + "_means"), 0.062, FADED)
		means.position.y = at - 0.07
		_board.get_node("KeysNote").add_child(key)
		_board.get_node("KeysNote").add_child(means)
		at -= 0.158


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
	_pause_menu.is_at_board = false
	GameState.begin_story()
	await eyes.pause(0.5)
	player.set_held(true, true)
	$Wind.play()
	for paper: String in ["TitlePaper", "PaperContinue", "PaperNew", "PaperQuit"]:
		var touch: MenuPaper = _board.get_node(paper).get_node("Touch")
		touch.blow_away(config.wind_seconds * randf_range(0.7, 1.1))
	await eyes.pause(config.wind_seconds * 0.8)
	await _read_notice()
	await _meet_passers()


## A short look, then the feet set off by themselves.
func _read_notice() -> void:
	var notice: Vector3 = _board.get_node("MissingNotice").global_position
	var here: Vector3 = player.global_position
	await eyes.look(here, notice, config.turn_seconds, config.notice_fov)
	await eyes.pause(config.notice_seconds)
	await eyes.look(here, here + Vector3(-1.2, 1.9, -6.0), config.turn_seconds)
	player.rooted = false
	set_process(true)
	$Homeward.go(player)


## Two students come down the road and go past the player.
func _send_walkers() -> void:
	for index: int in _passers.size():
		var passer: Node3D = _passers[index]
		passer.show()
		_play(passer, "walk")
		_follow(passer, $PasserWay.get_children(), Vector3(index * 0.62, 0, index * 0.3))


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
	_send_walkers()
	while (
		_passers[0].visible
		and (
			_passers[0].global_position.distance_to(player.global_position) > config.passer_distance
		)
	):
		await get_tree().process_frame
		if not is_inside_tree():
			return
	await _say(&"passer_missing", _passers[0])
	await _say(&"passer_ran", _passers[1])


func _say(id: StringName, who: Node3D) -> void:
	_voice.reparent(who, false)
	_voice.position = Vector3.UP * 1.6
	_voice.stream = voices.get(id)
	_voice.play()
	var line: DialogueLine = await LINES.get_next_dialogue_line(String(id))
	$Subtitles.say(line, config.line_seconds)
	await eyes.pause(config.line_seconds + config.line_pause)


## The thoughts that lead home.
func _process(_delta: float) -> void:
	var feet: Vector3 = to_local(player.global_position)
	var spots: Dictionary[StringName, bool] = {
		&"at_reader": feet.z < reader.position.z + config.reader_distance,
		&"at_door": feet.z < 14.0,
		&"at_lifts": feet.z < -4.0,
	}
	for hint: StringName in _hints.duplicate():
		if spots[hint]:
			_hints.erase(hint)
			player.get_node("InnerVoice").think(String(hint))
	if _hints.is_empty():
		set_process(false)
