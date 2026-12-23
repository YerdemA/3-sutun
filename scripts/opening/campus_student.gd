extends Node3D

## Closer than this somebody could still stand at the edge of the view.
const NEAR: float = 1.8
## Cosine of the angle to the corner of the widest view.
const SIDE: float = 0.4

## Feet and wrists constrain two-link limbs. All targets are in the student's space.
@export var action: StringName
@export var coat: Color
@export var period: float
@export_range(0, 1) var offset: float
@export var lane: float
@export var seated: bool
## Under many lamps no shadow is made out, but each of them would have to draw it.
@export var indoors: bool

var viewer: Camera3D
var _origin: Vector3
var _time: float
var _glance: float
var _pace: float
var _rise: float
var _tilt: float
var _roll: float
var _bones: Dictionary[String, Node3D] = {}
var _dyes: Array[StandardMaterial3D] = []


func _ready() -> void:
	_origin = position
	_time = offset * period
	for part: MeshInstance3D in $Model.get_children():
		_bones[part.name] = part
		if indoors:
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i: int in part.mesh.get_surface_count():
			var cloth: StandardMaterial3D = part.get_active_material(i)
			if cloth.resource_name in ["sea", "coal", "slate", "warm"]:
				var dye: StandardMaterial3D = cloth.duplicate()
				match cloth.resource_name:
					"sea":
						dye.albedo_color = coat
					"coal":
						dye.albedo_color = Color("261c1c").lerp(Color("694733"), offset)
					"slate":
						dye.albedo_color = Color("262730").lerp(Color("516174"), offset)
					"warm":
						dye.albedo_color = Color("97644c").lerp(Color("e4b590"), offset)
				# Keep the dyes alive until the child mesh instances have been freed.
				_dyes.append(dye)
				part.set_surface_override_material(i, dye)
	_process(0)


func _is_in_sight() -> bool:
	var eye: Camera3D = viewer if viewer else get_viewport().get_camera_3d()
	if eye == null:
		return true
	var to: Vector3 = global_position + Vector3.UP - eye.global_position
	return to.length() < NEAR or to.normalized().dot(-eye.global_basis.z) > SIDE


func _process(delta: float) -> void:
	_time = fposmod(_time + delta, period)
	var t: float = TAU * _time / period
	_move(t)
	# Every limb that moves makes the lamps around it draw their shadows again.
	if delta > 0.0 and not _is_in_sight():
		return
	var beat: float = smoothstep(.15, .92, sin(t * 2 + .26 * sin(t * 3)))
	var laugh: float = beat * sin(t * 18) if action == &"laugh" else 0.0
	var stature: float = 1.0 if seated else .91 + .18 * offset
	var lean: float = .042 * sin(t) + .018 * sin(3 * t)
	var hip: Vector3 = Vector3(lean, (.595 if seated else .9) + _rise, 0)
	var chest: Node3D = _bones["Coat"]
	chest.scale.y = stature
	chest.position = hip
	chest.rotation = Vector3(-.08 + .05 * sin(t * 2) + laugh * .08, lean, -lean * .75)
	var head: Node3D = _bones["Head"]
	head.position = chest.transform * Vector3(0, .565, 0)
	var eye: Camera3D = viewer if viewer else get_viewport().get_camera_3d()
	var look: float = 0.0
	if eye:
		var target: Vector3 = to_local(eye.global_position) - head.position
		if target.length() < 6.0 and target.z < -.15 and sin(t) > .84:
			look = clampf(atan2(-target.x, -target.z), -.77, .77)
	_glance = lerpf(_glance, look, 1.0 - exp(-6 * delta))
	head.rotation = Vector3(-.1 + .075 * cos(3 * t) + .12 * laugh, .26 * sin(t * 2) + _glance, lean)
	if action == &"ball":
		var bounce: float = absf(sin(6 * t + .28 * sin(2 * t)))
		$Ball.position = Vector3(.31, .121 + .91 * bounce * (2 - bounce), -.38)
		$Ball.rotation.z = t * 3
	for sign_x: int in [-1, 1]:
		var side: String = "L" if sign_x < 0 else "R"
		_leg(hip, side, sign_x)
		var shoulder: Vector3 = chest.transform * Vector3(.204 * sign_x, .445, -.02)
		var wrist: Vector3 = _target(sign_x, hip, head.position, beat, t)
		_bones["Hand" + side].position = wrist
		_joint("Sleeve" + side, "Cuff" + side, shoulder, wrist, Vector3(.46 * sign_x, -1, .32), .29)
	_props()


func _target(q: int, hip: Vector3, head: Vector3, beat: float, t: float) -> Vector3:
	var lap: Vector3 = hip + Vector3(q * .16, .15, -.28)
	var low: Vector3 = hip + Vector3(q * .24, -.11, -.12 + .16 * sin(_pace) * q)
	var face: Vector3 = head + Vector3(.066 * q, .073, -.126)
	var goal: Vector3 = lap if seated else low
	match action:
		&"smoke":
			if q > 0:
				goal = lap.lerp(head + Vector3(.046, .025, -.14), beat)
		&"phone":
			if q > 0:
				goal = head + Vector3(.129, .078, -.01)
		&"ball":
			if q > 0:
				goal = Vector3(.31, maxf(.85, $Ball.position.y + .152), -.36)
		&"hide":
			goal = lap.lerp(face, smoothstep(-.8, .05, cos(t)))
		&"point":
			if q > 0:
				goal = lap.lerp(hip + Vector3(.17 + .21 * sin(t), .43, -.59), beat)
		&"argue", &"chat":
			goal = lap + Vector3(.053 * q, .28, -.13) * smoothstep(-.4, .95, sin(3 * t + q))
		&"laugh":
			if q < 0:
				goal = lap.lerp(face, beat)
	return goal


func _props() -> void:
	var hand: Vector3 = _bones["HandR"].position
	match action:
		&"smoke":
			$Ember.position = hand + Vector3(0, .016, -.085)
		&"phone":
			$Phone.position = hand + Vector3(-.028, 0, -.006)
		&"point":
			$Finger.position = hand + Vector3(0, .023, -.073)


func _move(t: float) -> void:
	var travel: float
	match action:
		&"phone":
			position = _origin + Vector3(cos(t), 0, sin(t)) * lane
			rotation.y = PI - t
			travel = t * lane
		&"downhill":
			travel = _walk_road(t / TAU)
		_:
			return
	_pace = travel * TAU
	_rise = .025 * absf(sin(_pace))


## Two concentric lanes meet at a hairpin under the gate and one behind the bank.
func _walk_road(phase: float) -> float:
	var straight: float = 83.0 - _origin.z
	var outward: float = straight + (8.0 - lane) * PI / 2.0 + 13.0
	var back: float = straight + (8.0 + lane) * PI / 2.0 + 13.0
	var turn: float = PI * lane
	var length: float = outward + back + 2.0 * turn
	var d: float = phase * length
	if d < outward:
		_on_bend(d, lane)
	elif d < outward + turn:
		var angle: float = (d - outward) / lane
		position = Vector3(21.0 + lane * sin(angle), 0, 91.0 - lane * cos(angle))
		rotation.y = -PI / 2.0 - angle
	elif d < length - turn:
		_on_bend(length - turn - d, -lane)
		rotation.y += PI
	else:
		var angle: float = (length - d) / lane
		position = Vector3(lane * cos(angle), 0, _origin.z - lane * sin(angle))
		rotation.y = PI - angle
	position.y = _road_height(position.z)
	var grade: float = (_road_height(position.z - .15) - _road_height(position.z + .15)) / .3
	_tilt = atan(grade) * cos(rotation.y)
	_roll = atan(grade) * sin(rotation.y)
	return phase * roundf(length)


func _on_bend(d: float, side: float) -> void:
	var radius: float = 8.0 - side
	var beyond: float = d - (83.0 - _origin.z)
	var angle: float = clampf(beyond / radius, 0, PI / 2.0)
	position = Vector3(
		8.0 - radius * cos(angle) + maxf(0, beyond - radius * PI / 2.0),
		0,
		83.0 + radius * sin(angle) + minf(0, beyond)
	)
	rotation.y = PI + angle


func _road_height(z: float) -> float:
	return -2.72 + .13 * maxf(0, 64.0 - z) - .12 * clampf(z - 71.0, 0, 12)


func _leg(hip: Vector3, side: String, q: int) -> void:
	var foot: Vector3 = Vector3(.159 * q, .086, -.415 if seated else .03 * q)
	if action in [&"phone", &"downhill"]:
		var step: float = fposmod(_pace / TAU + (.5 if q > 0 else 0.0), 1.0)
		foot.z = step - .25 if step < .5 else .25 * cos((step - .5) * TAU)
		foot.y += maxf(0, -sin(step * TAU)) * .115
		if action == &"downhill":
			foot.y += _road_height((transform * foot).z) - position.y
	var boot: Node3D = _bones["Boot" + side]
	boot.position = foot
	boot.rotation = (Vector3(_tilt, 0, _roll) if action == &"downhill" else Vector3.ZERO)
	_joint(
		"Thigh" + side, "Shin" + side, hip + Vector3(.105 * q, 0, 0), foot, Vector3(0, 0, -1), .422
	)


func _joint(
	first: String, second: String, a: Vector3, b: Vector3, pole: Vector3, length: float
) -> void:
	var axis: Vector3 = (b - a).normalized()
	var reach: float = sqrt(maxf(0, length * length - a.distance_squared_to(b) * .25))
	var joint: Vector3 = (a + b) * .5 + pole.slide(axis).normalized() * reach
	_link(_bones[first], a, joint, length)
	_link(_bones[second], joint, b, length)


func _link(node: Node3D, a: Vector3, b: Vector3, length: float) -> void:
	node.position = a
	node.basis = Basis(Quaternion(Vector3.DOWN, (b - a).normalized()))
	node.scale = Vector3(1, a.distance_to(b) / length, 1)
