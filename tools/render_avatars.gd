extends SceneTree

## Takes the pictures the friends have on the phone, from their own models.
## Usage: godot --path . -s tools/render_avatars.gd

const ROOM: PackedScene = preload("res://scenes/opening/evening_room.tscn")
const OUT: String = "res://assets/textures/opening/avatar_%s.png"
const SIZE: int = 128
## Where each head is, where the camera stands and what is behind.
const FRIENDS: Dictionary[String, Array] = {
	"bed": [Vector3(-1.72, 1.42, -3.42), Vector3(0.56, -0.27, 0.14), Color(0.35, 0.47, 0.55)],
	"desk": [Vector3(1.38, 1.21, -2.08), Vector3(0.62, 0.02, 0.2), Color(0.62, 0.5, 0.36)],
}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT.get_base_dir()))
	for id: String in FRIENDS:
		var view: SubViewport = SubViewport.new()
		view.size = Vector2i.ONE * SIZE
		view.own_world_3d = true
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(view)
		var room: Node3D = ROOM.instantiate()
		view.add_child(room)
		room.get_node("Light").hide()
		room.get_node("MateBed/Phone").hide()
		room.get_node("MateDesk" if id == "bed" else "MateBed").hide()
		room.get_node("MateDesk/Head").rotation = Vector3.ZERO
		var air: Environment = Environment.new()
		air.background_mode = Environment.BG_COLOR
		air.background_color = FRIENDS[id][2]
		air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		air.ambient_light_color = Color(0.86, 0.88, 0.95)
		air.ambient_light_energy = 0.55
		var camera: Camera3D = Camera3D.new()
		camera.environment = air
		camera.fov = 40.0
		view.add_child(camera)
		var head: Vector3 = FRIENDS[id][0]
		camera.look_at_from_position(head + FRIENDS[id][1], head)
		var sun: DirectionalLight3D = DirectionalLight3D.new()
		sun.light_energy = 0.9
		view.add_child(sun)
		sun.look_at_from_position(head + Vector3(0.6, 0.9, 0.9), head)
		for frame: int in 6:
			await process_frame
		await RenderingServer.frame_post_draw
		view.get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT % id))
	quit()
