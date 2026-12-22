extends SceneTree
## Finds where each combat clip really strikes: hand / foot speed curve, plus ground speed of the locomotion clips.
func _initialize() -> void: _go()
func _go() -> void:
	var sc: Node3D = load("res://assets/chars/deniz_f.glb").instantiate(); root.add_child(sc); var sk: Skeleton3D = sc.find_child("Skeleton3D", true, false); var ap := AnimationPlayer.new(); sc.add_child(ap); ap.root_node = ap.get_path_to(sc); ap.add_animation_library("", load("res://assets/chars/anims.glb"))
	await process_frame; await process_frame
	var hr := sk.find_bone("hand_r"); var hl := sk.find_bone("hand_l"); var fr := sk.find_bone("foot_r"); var fl := sk.find_bone("foot_l"); var pv := sk.find_bone("pelvis")
	for n in ["sword_regular_a","sword_regular_b","sword_regular_c","sword_regular_combo","sword_attack","two_handed_overhead_slam","two_handed_horizontal_swing","attack_ground_pound","dual_wield_cross_slash","dual_wield_combo","dagger_stab","spear_thrust","staff_combo","one_hand_slash_combo","kick_spin","kick_front","kick_roundhouse","kick_side","punch_cross","punch_jab","melee_hook","fighting_left_jab","fighting_right_jab","jump_attack","sword_attack_air_vertical","spell_simple_shoot","two_hand_blast","power_burst","pistol_shoot","pistol_fire","chop_tree","shield_oneshot","knife_throw","overhandthrow","weapon_draw","staff_spin"]:
		if not ap.has_animation(n): continue
		var len: float = ap.get_animation(n).length; ap.play(n); var P := []; var dt := 1.0 / 30.0; var k := int(len / dt)
		for i in k + 1:
			ap.seek(minf(i * dt, len), true); var w := func(b): return sk.get_bone_global_pose(b)
			var R: Transform3D = w.call(hr); var q: Transform3D = w.call(hl); P.append([R.origin + R.basis.y.normalized() * .1 , q.origin, w.call(fr).origin, w.call(fl).origin, w.call(pv).origin])
		var V := []
		for i in range(1, P.size()): V.append(range(4).map(func(j): return (P[i][j] - P[i - 1][j]).length() / dt))
		var out := []
		for i in range(1, V.size() - 1):
			for j in 4: if V[i][j] > 3.6 and V[i][j] >= V[i - 1][j] and V[i][j] > V[i + 1][j]: out.append("%.2f%s%.0f" % [(i + .5) * dt, ["R", "L", "r", "l"][j], V[i][j]])
		print(n, " len=%.2f pelvisXZ=%s peaks " % [len, str(((P[-1][4] - P[0][4]) * 100).round())], " ".join(out))
	for n in ["walk","walk_female","walk_relaxed","jog","run_anime","run_female","sprint","run_stealth","rifle_run","polearm_run"]:
		if not ap.has_animation(n): continue
		var len: float = ap.get_animation(n).length; ap.play(n); var best := []; var pr := Vector3.INF; var N := 40
		for i in N + 1:
			ap.seek(len * i / N, true); var a := sk.get_bone_global_pose(fr).origin
			if pr != Vector3.INF: best.append([a.y, absf((a - pr).z) / (len / N)])
			pr = a
		best.sort_custom(func(x, y): return x[0] < y[0]); var s := 0.0; for i in 8: s += best[i][1]
		print("LOCO ", n, " len=%.2f ground speed=%.2f" % [len, s / 8.0])
	quit()
