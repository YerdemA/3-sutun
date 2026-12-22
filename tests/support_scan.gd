extends RefCounted

## Finds parts that touch nothing and long parts that end in the air. Every mesh gets a
## body of its own, and two parts belong together when they are closer than GAP.

const LAYER: int = 1 << 20
const GAP: float = 0.012
## Jolt holds about 10000 bodies, so repeated floors have to be skipped.
const MOST: int = 8000

var _meshes: Array[MeshInstance3D] = []
var _hulls: Array[PackedVector3Array] = []
var _boxes: Array[AABB] = []
var _shapes: Array[ConcavePolygonShape3D] = []
var _index: Dictionary[RID, int] = {}
var _parent: PackedInt32Array = []
var _root: Node3D
var _space: PhysicsDirectSpaceState3D


func _init(root: Node3D, skip: String = "") -> void:
	_root = root
	_space = root.get_world_3d().direct_space_state
	var pattern: RegEx = RegEx.create_from_string(skip)
	for part: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		var is_skipped: bool = skip != "" and pattern.search(name_of(part)) != null
		if part.mesh == null or part.find_parent("Camera3D") or is_skipped:
			continue
		_add(part)
	assert(_meshes.size() < MOST, "skip repeated parts")


func count() -> int:
	return _meshes.size()


func name_of(part: Node) -> String:
	return String(_root.get_path_to(part))


func free_bodies() -> void:
	for body: RID in _index:
		PhysicsServer3D.free_rid(body)
	_index.clear()


## The names of parts that belong to no group of at least `least` parts. Call it after
## a physics frame.
func floating(least: int) -> Array[String]:
	for index: int in _meshes.size():
		for other: int in _touching(_hulls[index], GAP, index):
			_parent[_group(index)] = _group(other)
	var groups: Dictionary[int, PackedInt32Array] = {}
	for index: int in _meshes.size():
		var group: int = _group(index)
		var members: PackedInt32Array = groups.get(group, PackedInt32Array())
		members.append(index)
		groups[group] = members
	var found: Array[String] = []
	for members: PackedInt32Array in groups.values():
		if members.size() < least and not _is_enclosed(members):
			found.append(name_of(_meshes[members[0]]))
	return found


## Bars, rails and posts with an end that nothing holds within 20 cm. The upper end of
## something that stands upright may be free.
func loose_ends() -> Array[String]:
	var found: Array[String] = []
	for index: int in _meshes.size():
		var part: MeshInstance3D = _meshes[index]
		var box: AABB = part.mesh.get_aabb()
		var scale: Vector3 = part.global_basis.get_scale()
		var size: Vector3 = box.size * scale
		var axis: int = size.max_axis_index()
		var thin: Vector3 = size
		thin[axis] = 0.0
		if size[axis] < 0.35 or thin[thin.max_axis_index()] > 0.13:
			continue
		var rise: float = part.global_basis[axis].normalized().y
		for end: int in 2:
			if absf(rise) > 0.6 and (rise > 0.0) == (end == 1):
				continue
			var limit: float = box.end[axis] if end == 1 else box.position[axis]
			var inward: Vector3 = Vector3.ZERO
			inward[axis] = (-0.2 if end == 1 else 0.2) / scale[axis]
			var points: PackedVector3Array = []
			for point: Vector3 in part.mesh.get_faces():
				if absf(point[axis] - limit) * scale[axis] < 0.03:
					points.append(part.global_transform * point)
					points.append(part.global_transform * (point + inward))
			if _touching(points, 0.02, index).is_empty() and not _is_inside(points, index):
				found.append(name_of(part))
	return found


func _add(part: MeshInstance3D) -> void:
	var faces: PackedVector3Array = part.global_transform * part.mesh.get_faces()
	if faces.is_empty():
		return
	var shape: ConcavePolygonShape3D = ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	var body: RID = PhysicsServer3D.body_create()
	PhysicsServer3D.body_set_mode(body, PhysicsServer3D.BODY_MODE_STATIC)
	PhysicsServer3D.body_add_shape(body, shape.get_rid())
	PhysicsServer3D.body_set_collision_layer(body, LAYER)
	PhysicsServer3D.body_set_collision_mask(body, 0)
	PhysicsServer3D.body_set_space(body, _root.get_world_3d().space)
	_index[body] = _meshes.size()
	_parent.append(_meshes.size())
	_meshes.append(part)
	_shapes.append(shape)
	_hulls.append(faces)
	_boxes.append(part.global_transform * part.get_aabb())


func _group(index: int) -> int:
	while _parent[index] != index:
		_parent[index] = _parent[_parent[index]]
		index = _parent[index]
	return index


func _touching(points: PackedVector3Array, gap: float, own: int) -> PackedInt32Array:
	var box: AABB = _bounds(points)
	var center: Vector3 = box.get_center()
	var half: Vector3 = (box.size / 2.0).max(Vector3.ONE * 0.004)
	var grown: Vector3 = (half + Vector3.ONE * gap) / half
	var corners: Dictionary[Vector3, bool] = {}
	for point: Vector3 in points:
		corners[((point - center) * grown).snapped(Vector3.ONE * 0.001)] = true
	var hull: ConvexPolygonShape3D = ConvexPolygonShape3D.new()
	hull.points = PackedVector3Array(corners.keys())
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = hull
	query.transform.origin = center
	query.collision_mask = LAYER
	query.margin = 0.0
	var found: PackedInt32Array = []
	for hit: Dictionary in _space.intersect_shape(query, 1024):
		var other: int = _index.get(hit.rid, own)
		if other != own:
			found.append(other)
	return found


## A part inside a solid block touches none of its faces.
func _is_enclosed(members: PackedInt32Array) -> bool:
	for index: int in members:
		if _is_inside(_hulls[index], index):
			return true
	return false


func _is_inside(points: PackedVector3Array, own: int) -> bool:
	var center: Vector3 = _bounds(points).get_center()
	for index: int in _boxes.size():
		if index != own and _boxes[index].has_point(center) and _is_in_block(center, index):
			return true
	return false


## Only a plain box is solid. A turned one is smaller than its bounds.
func _is_in_block(point: Vector3, index: int) -> bool:
	var corners: PackedVector3Array = _hulls[index]
	if corners.size() != 36:
		return false
	var middle: Vector3 = _boxes[index].get_center()
	for i: int in range(0, 36, 3):
		var side: Plane = Plane(corners[i], corners[i + 1], corners[i + 2])
		if side.distance_to(point) * side.distance_to(middle) < 0.0:
			return false
	return true


func _bounds(points: PackedVector3Array) -> AABB:
	var box: AABB = AABB(points[0], Vector3.ZERO)
	for point: Vector3 in points:
		box = box.expand(point)
	return box
