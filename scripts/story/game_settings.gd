class_name GameSettings
extends RefCounted

## What the player has set in the pause menu. Belongs to the computer, not to a save.

const SECTION: String = "player"
const SILENT_DB: float = -80.0
const DARKEST: float = 0.7
const BRIGHTEST: float = 1.6
const PICTURE: ShaderMaterial = preload("res://shaders/psx/materials/dither-banding_mat.tres")

static var path: String = "user://settings.cfg"
static var volume: float = 1.0
## Multiplies the turning speed of the head.
static var mouse: float = 1.0
static var is_fullscreen: bool = true
## Above 1 the dark parts of the picture open up.
static var brightness: float = 1.0:
	set = set_brightness
## The head sinks and sways with the steps.
static var is_head_moving: bool = true
## Somebody has seen the end on this computer. The board at the gate remembers it.
static var has_finished: bool = false

static var _has_started: bool = false


## Reads the file once, at the first scene of a run.
static func start() -> void:
	if _has_started:
		return
	_has_started = true
	# The editor keeps its small window.
	is_fullscreen = not OS.has_feature("editor")
	read()
	apply_volume()
	apply_window()


static func read() -> void:
	var file: ConfigFile = ConfigFile.new()
	if file.load(path) != OK:
		return
	volume = clampf(_number(file, "volume", volume), 0.0, 1.0)
	mouse = clampf(_number(file, "mouse", mouse), 0.2, 2.0)
	brightness = _number(file, "brightness", brightness)
	is_head_moving = file.get_value(SECTION, "head", is_head_moving) == true
	has_finished = file.get_value(SECTION, "finished", has_finished) == true
	is_fullscreen = file.get_value(SECTION, "fullscreen", is_fullscreen) == true


static func save() -> void:
	var file: ConfigFile = ConfigFile.new()
	file.set_value(SECTION, "volume", volume)
	file.set_value(SECTION, "mouse", mouse)
	file.set_value(SECTION, "fullscreen", is_fullscreen)
	file.set_value(SECTION, "brightness", brightness)
	file.set_value(SECTION, "head", is_head_moving)
	file.set_value(SECTION, "finished", has_finished)
	if file.save(path) != OK:
		push_warning("The settings could not be saved.")


static func set_brightness(value: float) -> void:
	brightness = clampf(value, DARKEST, BRIGHTEST)
	PICTURE.set_shader_parameter("brightness", brightness)


static func apply_volume() -> void:
	AudioServer.set_bus_volume_db(0, maxf(linear_to_db(volume), SILENT_DB))


static func apply_window() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var full: bool = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	if full != is_fullscreen:
		DisplayServer.window_set_mode(
			(
				DisplayServer.WINDOW_MODE_FULLSCREEN
				if is_fullscreen
				else DisplayServer.WINDOW_MODE_WINDOWED
			)
		)


static func _number(file: ConfigFile, key: String, usual: float) -> float:
	var value: Variant = file.get_value(SECTION, key, usual)
	return value if value is float and is_finite(value) else usual
