extends Node
## measures the sweep of every strike clip (blade tip around the contact frame) and stores plane normal + arc direction in anims.json
func _ready() -> void:
	var v := CharVisual.new(); add_child(v); v.setup("lal", false); v.mod.active = false; var J: Dictionary = CharVisual.clips; var n := 0; var foot := ["s_k", "s_ks", "s_kr", "s_kf"]
	for c: String in J.keys():
		if not J[c].has("tc"): continue
		var tc: float = J[c].tc; var b0 := c.trim_suffix("_m"); var kick := b0 in ["s_ks", "s_kr", "s_kf"]; var left := c.ends_with("_m"); var bone := (("L_Foot" if left else "R_Foot") if kick else ("L_Hand" if left else "R_Hand")); var g := CharVisual.grip(["", bone, Vector3(.075 if left else -.075, -.022, .012), 12.0]) if not kick else Transform3D(); var P := []; var C := []
		for i in 13:
			var t := clampf(tc + (i - 7) * .011, 0.0, J[c].len); v.play(c, 0.0, 1.0, -1.0, true); v.ap.seek(t, true); v.sk.force_update_all_bone_transforms(); var x := v.sk.get_bone_global_pose(v.sk.find_bone(bone)); var y := x * g; P.append(y * Vector3(0, .8 if not kick else 0.0, 0)); C.append(v.sk.get_bone_global_pose(v.sk.find_bone("UpperChest")).origin if not kick else v.sk.get_bone_global_pose(v.sk.find_bone("Hips")).origin)
		var N := Vector3.ZERO; var ctr := Vector3.ZERO; for q in C: ctr += q / C.size()
		for i in P.size() - 1: N += (P[i] - ctr).cross(P[i + 1] - ctr)
		var m: Vector3 = (P[7] + P[8] - ctr * 2.0).normalized(); var L: float = 0.0; for i in P.size() - 1: L += P[i].distance_to(P[i + 1])
		J[c].n = [snappedf(N.normalized().x, .01), snappedf(N.normalized().y, .01), snappedf(N.normalized().z, .01)]; J[c].m = [snappedf(m.x, .01), snappedf(m.y, .01), snappedf(m.z, .01)]; n += 1; print("%s tc=%.2f len=%.2f n=%s m=%s path=%.2f" % [c, tc, J[c].len, J[c].n, J[c].m, L])
	for c in J: J[c].len = snappedf(J[c].len, .001)
	FileAccess.open("res://assets/chars/anims.json", FileAccess.WRITE).store_string(JSON.stringify(J)); print("OK ", n); get_tree().quit()
