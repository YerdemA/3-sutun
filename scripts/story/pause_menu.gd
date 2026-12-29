class_name PauseMenu
extends CanvasLayer

## Esc stops the world. The menu is a sheet of paper in the handwriting of the character,
## the story is a page of the same notebook.

const PAPERS: String = "res://assets/textures/pause/word_%s.png"
const MAIN: String = "application/run/main_scene"
const BOX: Texture2D = preload("res://assets/textures/pause/box.png")
const TICKED: Texture2D = preload("res://assets/textures/pause/box_on.png")

## At the gate the board is the menu: nothing can be saved, and new games start there.
var is_at_board: bool = false
var is_open: bool = false

var _is_sure: bool = false

@onready var sheet: Control = $Sheet
@onready var page: Control = $Page
@onready var words: VBoxContainer = $Sheet/Words
@onready var settings: VBoxContainer = $Sheet/Settings
@onready var _note: TextureRect = $Sheet/Note


func _ready() -> void:
	hide()
	GameSettings.start()
	for word: TextureButton in _all_words():
		var line: TextureRect = word.get_node("Line")
		line.hide()
		word.mouse_entered.connect(word.grab_focus)
		word.focus_entered.connect(line.show)
		word.focus_exited.connect(line.hide)
	words.get_node("Resume").pressed.connect(close)
	words.get_node("Save").pressed.connect(_on_save)
	words.get_node("Story").pressed.connect(_show_page.bind(true))
	words.get_node("Settings").pressed.connect(_show_settings.bind(true))
	words.get_node("New").pressed.connect(_on_new)
	words.get_node("Quit").pressed.connect(func() -> void: get_tree().quit())
	$Page/Back.pressed.connect(_show_page.bind(false))
	_connect_settings()


func _exit_tree() -> void:
	# The window can be closed while the settings are open.
	if settings.visible:
		GameSettings.save()
	if is_open:
		get_tree().paused = false


func _input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	get_viewport().set_input_as_handled()
	if not is_open:
		open()
	elif settings.visible:
		_show_settings(false)
	elif page.visible:
		_show_page(false)
	else:
		close()


func open() -> void:
	if is_open:
		return
	# Between two scenes the press waits until the picture is back.
	var fade: Node = get_tree().root.get_node_or_null("SceneFade")
	if fade != null:
		if not fade.tree_exited.is_connected(_open_later):
			fade.tree_exited.connect(_open_later)
		return
	is_open = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_write("Save", "save")
	_note.hide()
	words.get_node("Save").visible = not is_at_board
	words.get_node("New").visible = not is_at_board
	show()
	settings.hide()
	words.show()
	_show_page(false)
	$Rustle.play()


func _open_later() -> void:
	if is_inside_tree():
		open.call_deferred()


func close() -> void:
	if not is_open:
		return
	is_open = false
	hide()
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _all_words() -> Array[Node]:
	return words.get_children() + [$Page/Back, settings.get_node("Back")]


func _write(node: String, word: String) -> void:
	words.get_node(node).texture_normal = load(PAPERS % word)


func _show_page(is_shown: bool) -> void:
	if page.visible != is_shown:
		$Rustle.play()
	_is_sure = false
	_write("New", "new")
	page.visible = is_shown
	sheet.visible = not is_shown
	var first: Control = $Page/Back if is_shown else words.get_node("Resume")
	first.grab_focus()


func _connect_settings() -> void:
	var sound: HSlider = settings.get_node("Volume/Slider")
	var mouse: HSlider = settings.get_node("Mouse/Slider")
	var light: HSlider = settings.get_node("Light/Slider")
	var full: TextureButton = settings.get_node("Fullscreen/Box")
	var head: TextureButton = settings.get_node("Head/Box")
	for control: Control in [sound, mouse, light, full, head]:
		var line: TextureRect = control.get_node("../Word/Line")
		line.hide()
		control.mouse_entered.connect(control.grab_focus)
		control.focus_entered.connect(line.show)
		control.focus_exited.connect(line.hide)
	sound.value_changed.connect(
		func(value: float) -> void:
			GameSettings.volume = value
			GameSettings.apply_volume()
			if not $Pen.playing:
				$Pen.play()
	)
	mouse.value_changed.connect(func(value: float) -> void: GameSettings.mouse = value)
	light.value_changed.connect(func(value: float) -> void: GameSettings.brightness = value)
	head.pressed.connect(
		func() -> void:
			GameSettings.is_head_moving = not GameSettings.is_head_moving
			_tick(head, GameSettings.is_head_moving)
			$Pen.play()
	)
	full.pressed.connect(
		func() -> void:
			GameSettings.is_fullscreen = not GameSettings.is_fullscreen
			GameSettings.apply_window()
			full.texture_normal = TICKED if GameSettings.is_fullscreen else BOX
			$Pen.play()
	)
	settings.get_node("Back").pressed.connect(_show_settings.bind(false))


func _show_settings(is_shown: bool) -> void:
	$Rustle.play()
	_note.hide()
	settings.visible = is_shown
	words.visible = not is_shown
	if is_shown:
		settings.get_node("Volume/Slider").set_value_no_signal(GameSettings.volume)
		settings.get_node("Mouse/Slider").set_value_no_signal(GameSettings.mouse)
		settings.get_node("Light/Slider").set_value_no_signal(GameSettings.brightness)
		_tick(settings.get_node("Fullscreen/Box"), GameSettings.is_fullscreen)
		_tick(settings.get_node("Head/Box"), GameSettings.is_head_moving)
		settings.get_node("Volume/Slider").grab_focus()
	else:
		GameSettings.save()
		words.get_node("Settings").grab_focus()


func _tick(box: TextureButton, is_on: bool) -> void:
	box.texture_normal = TICKED if is_on else BOX


func _on_save() -> void:
	var is_saved: bool = SaveSystem.save_game()
	_write("Save", "saved" if is_saved else "save_failed")
	_note.visible = is_saved
	$Pen.play()


## The second press means it. The old scene stays stopped until it is gone, so that nothing in
## it can write into the new game.
func _on_new() -> void:
	if not _is_sure:
		_is_sure = true
		_write("New", "new_sure")
		return
	set_process_input(false)
	hide()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	GameState.reset()
	GameState.came_from = GameState.NEW_GAME
	SceneFade.change_to(get_tree(), ProjectSettings.get_setting(MAIN))
