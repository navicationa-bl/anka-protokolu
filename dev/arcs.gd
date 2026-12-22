extends SceneTree
## For every strike: plane normal and mid direction of the weapon sweep in hero space (+Z forward), peak tip speed inside the window.
const K := {"a": ["sword_regular_a", .10, .255, .42], "b": ["sword_regular_b", .10, .255, .50], "c": ["sword_regular_c", .42, .655, 1.15], "s": ["sword_attack", .36, .50, .95], "k": ["melee_hook", .08, .25, .46], "o": ["overhandthrow", .24, .36, .75], "j": ["jump_attack", .85, 1.13, 1.6], "ks": ["kick_spin", .30, .54, 1.0], "kr": ["kick_roundhouse", .16, .38, .70], "th": ["two_handed_horizontal_swing", .36, .60, 1.05], "to": ["two_handed_overhead_slam", .50, .72, 1.15], "gp": ["attack_ground_pound", .20, .50, .85], "st": ["spear_thrust", .36, .52, .95], "ch": ["chop_tree", .0, .14, .40]}
func _initialize() -> void: _go()
func _go() -> void:
	var lib: AnimationLibrary = load("res://assets/chars/anims.glb"); var l2: AnimationLibrary = load("res://assets/chars/anims2.res"); var sc: Node3D = load("res://assets/chars/deniz_f.glb").instantiate(); root.add_child(sc); var sk: Skeleton3D = sc.find_child("Skeleton3D", true, false); var ap := AnimationPlayer.new(); sc.add_child(ap); ap.root_node = ap.get_path_to(sc); ap.add_animation_library("", lib); ap.add_animation_library("m", l2); await process_frame; await process_frame
	var CV = load("res://scripts/char_visual.gd"); var gr := {"r": CV.grip(sk, "r"), "l": CV.grip(sk, "l")}; var ch := sk.find_bone("spine_03")
	for key in K:
		for mir in [false, true]:
			var q: Array = K[key]; var n: String = q[0]
			if mir: n = "m/" + n + "_m"
			if not ap.has_animation(n): continue
			var side := "l" if mir else "r"; var kick: bool = String(key).begins_with("k") and key != "k"; ap.play(n); var V := []; var P := Vector3.ZERO; var top := 0.0; var pr := Vector3.INF; var tt := 0.0; var best := {}
			for sd in (["r", "l"] if kick or key == "gp" else [side]):
				var L := []; var mx := 0.0; var mt := 0.0; var pv := Vector3.INF
				for i in 60:
					var tm := lerpf(q[1], q[3], i / 59.0); ap.seek(tm, true); var tip: Vector3 = sk.get_bone_global_pose(sk.find_bone("foot_" + sd)).origin if kick else sk.get_bone_global_pose(sk.find_bone("hand_" + sd)) * (gr[sd] as Transform3D) * Vector3(0, .85, 0); var pv0 := sk.get_bone_global_pose(ch).origin if not kick else sk.get_bone_global_pose(sk.find_bone("pelvis")).origin
					L.append([tm, tip, pv0]); if pv != Vector3.INF: var s: float = (tip - pv).length() / ((q[3] - q[1]) / 59.0); if s > mx: mx = s; mt = tm
					pv = tip
				if best.is_empty() or mx > best.mx: best = {"mx": mx, "mt": mt, "L": L, "sd": sd}
			var nrm := Vector3.ZERO; var vh := Vector3.ZERO; var bd := 9.0
			for i in range(1, best.L.size()):
				var A: Array = best.L[i - 1]; var B: Array = best.L[i]
				if absf(B[0] - best.mt) < .075: nrm += ((A[1] as Vector3) - (A[2] as Vector3)).cross((B[1] as Vector3) - (B[2] as Vector3))
				if absf(B[0] - best.mt) < bd: bd = absf(B[0] - best.mt); vh = B[1] - B[2]
			nrm = nrm.normalized(); print("%s%s side=%s peak=%.1f at %.3f (hit %.3f) normal=(%.2f, %.2f, %.2f) dir=(%.2f, %.2f, %.2f)" % [key, "_m" if mir else "", best.sd, best.mx, best.mt, q[2], nrm.x, nrm.y, nrm.z, vh.normalized().x, vh.normalized().y, vh.normalized().z])
	quit()
