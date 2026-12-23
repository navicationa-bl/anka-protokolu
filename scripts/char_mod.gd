class_name CharMod extends SkeletonModifier3D
## Procedural layer on top of the clips: lean into turns, head look-at, closed fists around weapons.
var cv: CharVisual; var _l := Vector2.ZERO; var _h := Vector2.ZERO; var _i := {}
func _bone(n: String) -> int:
	if not _i.has(n): _i[n] = get_skeleton().find_bone(n)
	return _i[n]
func _rot(b: int, q: Quaternion) -> void:
	# rotate around a skeleton-space axis, all bones have identity rest rotation
	var s := get_skeleton(); var p := s.get_bone_parent(b); var g := s.get_bone_global_pose(p).basis.get_rotation_quaternion() if p >= 0 else Quaternion.IDENTITY; s.set_bone_pose_rotation(b, g.inverse() * q * g * s.get_bone_pose_rotation(b))
func _process_modification_with_delta(dt: float) -> void:
	if cv == null: return
	var s := get_skeleton(); _l = _l.lerp(cv.lean, 1.0 - exp(-9.0 * dt))
	if _l.length() > .004: var q := Quaternion(Vector3(0, 0, 1), -_l.x * .5) * Quaternion(Vector3(1, 0, 0), _l.y * .5); _rot(_bone("Hips"), q); _rot(_bone("Chest"), q)
	var t := Vector2.ZERO
	if cv.look_at != null:
		var h := _bone("Head"); var p: Vector3 = s.global_transform.affine_inverse() * (cv.look_at as Vector3) - s.get_bone_global_pose(h).origin - Vector3(0, .07, 0); var f := s.get_bone_global_pose(_bone("UpperChest")).basis; p = f.inverse() * p
		if p.z > -.2 * p.length(): t = Vector2(clampf(atan2(p.x, maxf(p.z, .01)), -1.0, 1.0), clampf(atan2(-p.y, Vector2(p.x, p.z).length()), -.45, .5))
	_h = _h.lerp(t, 1.0 - exp(-7.0 * dt))
	if _h.length() > .004:
		var q2 := Quaternion(Vector3.UP, _h.x * .5) * Quaternion(Vector3.RIGHT, _h.y * .5)
		for n in ["Neck", "Head"]: _rot(_bone(n), q2)
	_carry(dt); _ride(dt)
	if cv.hold > .01:
		for k in ["Index", "Middle", "Ring", "Little"]:
			for i in 3: s.set_bone_pose_rotation(_bone("R_%s%d" % [k, i + 1]), Quaternion(Vector3(0, 0, 1), 1.15)); if cv.weap.size() > 1: s.set_bone_pose_rotation(_bone("L_%s%d" % [k, i + 1]), Quaternion(Vector3(0, 0, 1), -1.15))

## Carry poses, given in chest space: bone -> [direction of the bone, direction of its forward (+Z) side]
const CARRY := {
	"pole": {"R_UpperArm": [Vector3(-.38, -.90, .10), Vector3(0, .2, 1)], "R_LowerArm": [Vector3(-.22, -.12, 1), Vector3(-.1, 1, .1)], "R_Hand": [Vector3(-.10, -.10, 1), Vector3(-.12, 1, .12)]},
	"shoulder": {"R_UpperArm": [Vector3(-.30, -.86, .42), Vector3(0, .4, 1)], "R_LowerArm": [Vector3(.02, .72, .70), Vector3(0, .7, -.7)], "R_Hand": [Vector3(.10, .62, .78), Vector3(-.28, .52, -.80)]},
	"shield": {"L_UpperArm": [Vector3(.30, -.72, .55), Vector3(0, .6, 1)], "L_LowerArm": [Vector3(-.82, .22, .42), Vector3(.30, .05, 1)], "L_Hand": [Vector3(-.9, .1, .3), Vector3(.2, .05, 1)]},
	"aim_r": {"R_UpperArm": [Vector3(-.20, .02, 1), Vector3(0, 1, 0)], "R_LowerArm": [Vector3(-.02, .05, 1), Vector3(0, 1, 0)], "R_Hand": [Vector3(.04, .02, 1), Vector3(0, 1, 0)]},
	"aim_l": {"L_UpperArm": [Vector3(.20, -.06, 1), Vector3(0, 1, 0)], "L_LowerArm": [Vector3(.02, .03, 1), Vector3(0, 1, 0)], "L_Hand": [Vector3(-.04, .02, 1), Vector3(0, 1, 0)]},
	"side": {"L_UpperArm": [Vector3(.42, -.88, .12), Vector3(.2, .1, 1)], "L_LowerArm": [Vector3(.10, -.62, .78), Vector3(.95, .1, .2)], "L_Hand": [Vector3(.05, -.5, .86), Vector3(.95, 0, .2)]}}
var _cw := {}
func _carry(dt: float) -> void:
	for n in cv.carry: if not _cw.has(n): _cw[n] = 0.0
	if _cw.is_empty(): return
	var s := get_skeleton(); var c := s.get_bone_global_pose(_bone("UpperChest")).basis.get_rotation_quaternion(); var e := c.get_euler(EULER_ORDER_YXZ); var yaw := Quaternion(Vector3.UP, e.y) * Quaternion(Vector3.RIGHT, e.x * .5)
	for n in _cw.keys():
		var w: float = lerpf(_cw[n], cv.carry.get(n, 0.0), 1.0 - exp(-14.0 * dt)); _cw[n] = w
		if w < .01:
			if not cv.carry.has(n): _cw.erase(n)
			continue
		var ay := Quaternion.IDENTITY
		if n.begins_with("aim") and cv.aim_at != null:
			var tp: Vector3 = s.global_transform.affine_inverse() * (cv.aim_at as Vector3) - s.get_bone_global_pose(_bone("UpperChest")).origin; var ang := wrapf(atan2(tp.x, tp.z) - e.y, -PI, PI); ay = Quaternion(Vector3.UP, clampf(ang, -1.9, 1.9)) * Quaternion(Vector3.RIGHT, clampf(atan2(-tp.y, Vector2(tp.x, tp.z).length()), -.9, .9)); yaw = Quaternion(Vector3.UP, e.y)
		for b in CARRY[n]:
			var a: Array = CARRY[n][b]; var r := b.begins_with("R") as bool; var d: Vector3 = (a[0] as Vector3).normalized(); var z: Vector3 = a[1]; z = (z - d * z.dot(d)).normalized(); var x := -d if r else d; var g := yaw * ay * Basis(x, z.cross(x), z).get_rotation_quaternion()
			var i := _bone(b); var pg := s.get_bone_global_pose(s.get_bone_parent(i)).basis.get_rotation_quaternion(); s.set_bone_pose_rotation(i, s.get_bone_pose_rotation(i).slerp(pg.inverse() * g, w))

## Riding: hips on the seat, hands on the grips, feet on the pegs, in the bike's own space.
var _rw := 0.0
func _aim(b: String, rest: Vector3, rz: Vector3, d: Vector3, z: Vector3, w: float) -> void: # turns a bone so that its rest direction points along d and rest side rz along z
	var s := get_skeleton(); var i := _bone(b); rest = rest.normalized(); d = d.normalized(); rz = (rz - rest * rz.dot(rest)).normalized(); z = (z - d * z.dot(d)).normalized()
	var g := (Basis(d, z.cross(d), z) * Basis(rest, rz.cross(rest), rz).transposed()).get_rotation_quaternion(); var pg := s.get_bone_global_pose(s.get_bone_parent(i)).basis.get_rotation_quaternion(); s.set_bone_pose_rotation(i, s.get_bone_pose_rotation(i).slerp(pg.inverse() * g, w))
func _ik(up_: String, lo: String, end: String, t: Vector3, pole: Vector3, rz: Vector3, side: float, w: float) -> void: # two-bone chain; pole is where the joint points, rz the rest side that faces it
	var s := get_skeleton(); var a := s.get_bone_global_pose(_bone(up_)).origin; var r1 := s.get_bone_rest(_bone(lo)).origin; var r2 := s.get_bone_rest(_bone(end)).origin; var l1 := r1.length(); var l2 := r2.length(); var v := t - a; var L := clampf(v.length(), absf(l1 - l2) + .02, (l1 + l2) * .995); var d := v.normalized(); t = a + d * L
	var x := (l1 * l1 - l2 * l2 + L * L) / (2.0 * L); var y := sqrt(maxf(l1 * l1 - x * x, 0.0)); var pl := (pole - d * pole.dot(d)).normalized(); var k := a + d * x + pl * y
	_aim(up_, r1, rz, k - a, pl * side, w); _aim(lo, r2, rz, t - k, pl * side, w)
func _ride(dt: float) -> void:
	_rw = move_toward(_rw, 1.0 if cv.ride else 0.0, dt * 7.0); if _rw < .01: return
	var s := get_skeleton(); var w := smoothstep(0.0, 1.0, _rw); var T := s.global_transform.affine_inverse() * (cv.get_parent() as Node3D).global_transform; var sc := T.basis.get_scale().x; var cr := cv.crouch; var X := Vector3.RIGHT
	var h := _bone("Hips"); var hp := T * Vector3(0, .875 + cv.rise * .14, -.36 + cv.rise * .06); var pp := s.get_bone_global_pose(s.get_bone_parent(h)) if s.get_bone_parent(h) >= 0 else Transform3D.IDENTITY
	s.set_bone_pose_position(h, s.get_bone_pose_position(h).lerp(pp.affine_inverse() * hp, w)); s.set_bone_pose_rotation(h, s.get_bone_pose_rotation(h).slerp(Quaternion(X, .42 + cr * .16), w))
	for b in [["Spine", .16], ["Chest", .14], ["UpperChest", .05], ["Neck", -.18], ["Head", -.34]]: s.set_bone_pose_rotation(_bone(b[0]), s.get_bone_pose_rotation(_bone(b[0])).slerp(Quaternion(X, b[1] + (cr * .10 if b[1] > 0.0 else -cr * .14)) * Quaternion(Vector3.UP, _h.x * .5 if b[1] < 0.0 else 0.0), w))
	for q in [["L_", 1.0], ["R_", -1.0]]:
		var n: String = q[0]; var x: float = q[1]
		_ik(n + "UpperLeg", n + "LowerLeg", n + "Foot", T * Vector3(.225 * x, .40, -.27), Vector3(.42 * x, .35, 1), Vector3(0, 0, 1), 1.0, w); _aim(n + "Foot", Vector3(0, -.5, 1), Vector3.UP, Vector3(.12 * x, -.72, 1), Vector3.UP, w)
		_ik(n + "UpperArm", n + "LowerArm", n + "Hand", T * Vector3(.318 * x, .915, .235), Vector3(.75 * x, -.8, -.25), Vector3(0, 0, -1), 1.0, w); _aim(n + "Hand", Vector3(x, 0, 0), Vector3.UP, Vector3(-.22 * x, -.16, 1), Vector3(.12 * x, 1, .15), w)
		for f in ["Index", "Middle", "Ring", "Little"]: for i in 3: s.set_bone_pose_rotation(_bone("%s%s%d" % [n, f, i + 1]), Quaternion(Vector3(0, 0, 1), -.95 * x * w))
