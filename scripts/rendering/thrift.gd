extends Node

## Child of the dorm. Keeps what nobody can see away from the graphics card: things behind
## floors and walls, small things far away, and hundreds of equal parts that are one front.

const Block = preload("res://scripts/lobby/block.gd")
const ThriftConfig = preload("res://scripts/rendering/thrift_config.gd")

@export var config: ThriftConfig = preload("res://data/thrift_config.tres")
@export var block: Block
@export var world: SubViewport
## Models of many parts that never move and that no script asks for.
@export var fronts: Array[Node3D] = []


func _ready() -> void:
	world.use_occlusion_culling = true
	_hide_floors_from_each_other()
	_save.call_deferred()


## After everybody has put on the final materials.
func _save() -> void:
	for front: Node3D in fronts:
		_merge(front)
	for part: Node in block.find_children("*", "GeometryInstance3D", true, false):
		_fade_out(part)
	for part: Node in get_parent().get_node("Grounds").find_children(
		"*", "GeometryInstance3D", true, false
	):
		_fade_out(part)


## A box in the middle of every floor, and one in front of the cellar.
func _hide_floors_from_each_other() -> void:
	for index: int in range(1, block.levels.size()):
		var height: float = (index - 1) * block.height_step - config.slab_depth
		var solid: Array[Rect2] = config.solid_everywhere.duplicate()
		if index > 1:
			solid.append_array(config.solid_upstairs)
		for area: Rect2 in solid:
			_occlude(
				Vector3(area.get_center().x, height, area.get_center().y),
				Vector3(area.size.x, 0.1, area.size.y)
			)
	_occlude(config.cellar_front.get_center(), config.cellar_front.size)


func _occlude(at: Vector3, size: Vector3) -> void:
	var box: BoxOccluder3D = BoxOccluder3D.new()
	box.size = size
	var occluder: OccluderInstance3D = OccluderInstance3D.new()
	occluder.occluder = box
	occluder.position = at
	block.add_child(occluder)


## Light can be seen from far away, however small it is.
func _fade_out(part: GeometryInstance3D) -> void:
	if part.visibility_range_end > 0.0 or _shines(part):
		return
	var scaled: Vector3 = part.get_aabb().size * part.global_basis.get_scale()
	var longest: float = maxf(scaled.x, maxf(scaled.y, scaled.z))
	if longest <= 0.0 or longest > config.small:
		return
	part.visibility_range_end = maxf(longest * config.reach_per_metre, config.least_reach)
	part.visibility_range_end_margin = config.reach_margin


func _shines(part: GeometryInstance3D) -> bool:
	var model: MeshInstance3D = part as MeshInstance3D
	if model == null or model.mesh == null:
		return false
	for index: int in model.mesh.get_surface_count():
		var look: Material = model.get_active_material(index)
		if look is BaseMaterial3D and (look as BaseMaterial3D).emission_enabled:
			return true
		if look is ShaderMaterial:
			var finish: Variant = look.get_shader_parameter("finish")
			if finish is int and finish in config.shining:
				return true
	return false


## One mesh for each material. The old parts stay where they are, only unseen.
func _merge(front: Node3D) -> void:
	var tools: Dictionary[Material, SurfaceTool] = {}
	var inverse: Transform3D = front.global_transform.affine_inverse()
	var layers: int = 0
	for part: MeshInstance3D in front.find_children("*", "MeshInstance3D", true, false):
		if not part.is_visible_in_tree():
			continue
		layers |= part.layers
		for index: int in part.mesh.get_surface_count():
			var look: Material = part.get_active_material(index)
			if not tools.has(look):
				tools[look] = SurfaceTool.new()
				tools[look].begin(Mesh.PRIMITIVE_TRIANGLES)
				tools[look].set_material(look)
			tools[look].append_from(part.mesh, index, inverse * part.global_transform)
		part.hide()
	var whole: ArrayMesh = ArrayMesh.new()
	for tool: SurfaceTool in tools.values():
		tool.commit(whole)
	var one: MeshInstance3D = MeshInstance3D.new()
	one.name = "Whole"
	one.mesh = whole
	one.layers = layers
	front.add_child(one)
