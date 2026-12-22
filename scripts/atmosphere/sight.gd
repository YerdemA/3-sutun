extends RefCounted

## What the player cannot see right now.


## True when `point` is at least `distance` away and well behind the camera, with room to
## spare for the light or the shadow that belongs to it.
static func is_behind(camera: Camera3D, point: Vector3, distance: float) -> bool:
	var away: Vector3 = point - camera.global_position
	away.y = 0.0
	if away.length() < distance:
		return false
	var forward: Vector3 = -camera.global_basis.z
	forward.y = 0.0
	return away.normalized().dot(forward.normalized()) < -0.7
