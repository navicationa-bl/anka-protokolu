extends SceneTree
## Builds assets/chars/anims2.res: left-right mirrored copies ("<clip>_m") of the dynamic combat clips.
const SRC := ["sword_regular_a", "sword_regular_b", "sword_regular_c", "sword_attack", "melee_hook", "kick_spin", "kick_roundhouse", "overhandthrow", "jump_attack", "two_handed_horizontal_swing", "dodge_left"]
func _initialize() -> void: _go()
func other(n: String) -> String: return n.trim_suffix("_l") + "_r" if n.ends_with("_l") else n.trim_suffix("_r") + "_l" if n.ends_with("_r") else n
func _go() -> void:
	var lib: AnimationLibrary = load("res://assets/chars/anims.glb"); var sc: Node3D = load("res://assets/chars/deniz_f.glb").instantiate(); root.add_child(sc); var sk: Skeleton3D = sc.find_child("Skeleton3D", true, false); var ap := AnimationPlayer.new(); sc.add_child(ap); ap.root_node = ap.get_path_to(sc); ap.add_animation_library("", lib); await process_frame; await process_frame
	var out := AnimationLibrary.new(); var N := sk.get_bone_count(); var rest := []; var pair := PackedInt32Array(); var M := Basis.from_scale(Vector3(-1, 1, 1))
	for b in N: rest.append(sk.get_bone_global_rest(b)); pair.append(sk.find_bone(other(sk.get_bone_name(b))))
	var a0 := lib.get_animation("sword_regular_a"); var pre := String(a0.track_get_path(0)).get_slice(":", 0); var used := {}
	for t in a0.get_track_count(): used[String(a0.track_get_path(t)).get_slice(":", 1)] = true
	print("tracks ", a0.get_track_count(), " path ", a0.track_get_path(0), " bones ", N, " unpaired ", range(N).filter(func(b): return pair[b] < 0).map(func(b): return sk.get_bone_name(b)))
	for n in SRC:
		var src := lib.get_animation(n); var an := Animation.new(); an.length = src.length; var fps := 30.0; var K := int(ceil(src.length * fps)); var rt := {}; var pt := {}
		for b in N:
			var bn := sk.get_bone_name(b)
			if not used.has(bn): continue
			rt[b] = an.add_track(Animation.TYPE_ROTATION_3D); an.track_set_path(rt[b], pre + ":" + bn)
			if sk.get_bone_parent(b) < 0 or bn == "pelvis": pt[b] = an.add_track(Animation.TYPE_POSITION_3D); an.track_set_path(pt[b], pre + ":" + bn)
		ap.play(n)
		for k in K + 1:
			var tm := minf(k / fps, src.length); ap.seek(tm, true); var G := []; G.resize(N)
			for b in N:
				var s := pair[b]; var g := sk.get_bone_global_pose(s); var db: Basis = g.basis.orthonormalized() * (rest[s].basis as Basis).orthonormalized().inverse(); G[b] = Transform3D((M * db * M) * (rest[b].basis as Basis).orthonormalized(), M * g.origin)
			for b in N:
				if not rt.has(b): continue
				var p := sk.get_bone_parent(b); var L: Transform3D = G[p].affine_inverse() * G[b] if p >= 0 else G[b]; an.rotation_track_insert_key(rt[b], tm, L.basis.get_rotation_quaternion())
				if pt.has(b): an.position_track_insert_key(pt[b], tm, L.origin / sk.motion_scale)
		out.add_animation(n + "_m", an)
	print("save ", ResourceSaver.save(out, "res://assets/chars/anims2.res", ResourceSaver.FLAG_COMPRESS), " ", out.get_animation_list()); quit()
