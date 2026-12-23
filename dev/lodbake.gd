extends SceneTree
## City chunks with hand-made detail levels (pipeline2/citylod.py). godot --headless -s res://dev/lodbake.gd -- shard of
const L := "/home/user/lab/w/"; const O := "res://assets/world/c/"; const FMT := (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
func _initialize() -> void:
	var sh := int(OS.get_cmdline_user_args()[0]); var of := int(OS.get_cmdline_user_args()[1]); var fs := DirAccess.get_files_at(L + "chunks"); var n := [0, 0, 0, 0, 0, 0, 0]
	for i in fs.size():
		if i % of != sh: continue
		var f := FileAccess.open(L + "lod/" + fs[i], FileAccess.READ); var nb := f.get_32(); var nk := f.get_32(); var keys := f.get_buffer(nk * 4).to_float32_array(); var cnt := f.get_buffer(nk * 4).to_int32_array(); var big := f.get_buffer(nb * 4).to_int32_array(); var A := MeshBin.arrays(L + "chunks/" + fs[i]); var bl := [[0.0, big]]
		if nb >= 90:
			var B := []; B.resize(Mesh.ARRAY_MAX); B[Mesh.ARRAY_VERTEX] = A[Mesh.ARRAY_VERTEX]; B[Mesh.ARRAY_NORMAL] = A[Mesh.ARRAY_NORMAL]; B[Mesh.ARRAY_TEX_UV] = A[Mesh.ARRAY_TEX_UV]; B[Mesh.ARRAY_INDEX] = big
			var im := ImporterMesh.new(); im.add_surface(Mesh.PRIMITIVE_TRIANGLES, B); im.generate_lods(25.0, 60.0, [])
			for k in im.get_surface_lod_count(0): bl.append([im.get_surface_lod_size(0, k), im.get_surface_lod_indices(0, k)])
		n[0] += A[Mesh.ARRAY_INDEX].size() / 3; var D := {}; var last: int = A[Mesh.ARRAY_INDEX].size()
		for k in nk:
			var I: PackedInt32Array = big; var lim: float = keys[k] * 1.6
			for b in bl: if b[0] <= lim: I = b[1]
			I = I.duplicate(); I.append_array(f.get_buffer(cnt[k] * 4).to_int32_array()); n[k + 1] += I.size() / 3
			if I.size() >= 3 and I.size() < last * .92: D[float(keys[k])] = I; last = I.size()
		var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A, [], D, FMT); ResourceSaver.save(m, O + fs[i].get_basename() + ".res", ResourceSaver.FLAG_COMPRESS)
	print("LODBAKE ", sh, " ", n); quit()
