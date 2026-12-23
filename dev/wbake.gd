extends SceneTree
## Turns the generator output into engine resources: godot --headless -s res://dev/wbake.gd
const L := "/home/user/lab/w/"; const O := "res://assets/world/"
var keep := {}; var jobs := []
func _initialize() -> void:
	var t0 := Time.get_ticks_msec(); var sh := int(OS.get_cmdline_user_args()[0]); var of := int(OS.get_cmdline_user_args()[1])
	for f in DirAccess.get_files_at(L + "chunks"): jobs.append([L + "chunks/" + f, O + "c/" + f.get_basename() + ".res", true])
	for f in DirAccess.get_files_at(L + "inst"): jobs.append([L + "inst/" + f, O + "i/" + f.get_basename() + ".res", not f.get_basename().ends_with("f") and not f.begins_with("t_")])
	for f in DirAccess.get_files_at(L + "sets"): jobs.append([L + "sets/" + f, O + "s/" + f.get_basename() + ".res", true])
	for f in DirAccess.get_files_at(L + "mach"): jobs.append([L + "mach/" + f, O + "m/" + f.get_basename() + ".res", true])
	for i in jobs.size(): if i % of == sh: _one(jobs[i])
	var h := FileAccess.get_file_as_bytes(L + "height.f32").to_float32_array(); for i in 256: if i % of == sh: _terr(h, i % 16, i / 16)
	print("shard ", sh, " ", jobs.size(), " meshes, ", Time.get_ticks_msec() - t0, " ms"); quit()
const FMT := (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
func _one(j: Array) -> void:
	var im := ImporterMesh.new(); im.add_surface(Mesh.PRIMITIVE_TRIANGLES, MeshBin.arrays(j[0]), [], {}, null, "w", FMT); if j[2]: im.generate_lods(25.0, 60.0, [])
	ResourceSaver.save(im.get_mesh(), j[1], ResourceSaver.FLAG_COMPRESS)
func _terr(h: PackedFloat32Array, cx: int, cz: int) -> void:
	var n := 64; var mx := -99.0; var V := PackedVector3Array(); var N := PackedVector3Array(); var at := func(x, z): return h[clampi(z, 0, 1024) * 1025 + clampi(x, 0, 1024)]
	for z in n + 1: for x in n + 1:
		var gx := cx * n + x; var gz := cz * n + z; var y: float = at.call(gx, gz); mx = maxf(mx, y); V.append(Vector3(x * 1.25, y, z * 1.25)); N.append(Vector3(at.call(gx - 1, gz) - at.call(gx + 1, gz), 2.5, at.call(gx, gz - 1) - at.call(gx, gz + 1)).normalized())
	if mx < .2: return
	var S := V.size(); var ring := []; for i in n: ring.append(i)
	for i in n: ring.append(n + i * (n + 1))
	for i in n: ring.append((n + 1) * (n + 1) - 1 - i)
	for i in n: ring.append((n - i) * (n + 1))
	for r in ring: V.append(V[r] - Vector3(0, 2.6, 0)); N.append(N[r])
	var mk := func(s: int) -> PackedInt32Array:
		var I := PackedInt32Array()
		for z in range(0, n, s): for x in range(0, n, s): var a := z * (n + 1) + x; var b := a + s; var c := a + s * (n + 1); var d := c + s; I.append_array([a, b, d, a, d, c] if ((x + z) / s) % 2 == 0 else [a, b, c, b, d, c])
		var m := ring.size(); for i in range(0, m, s): var a: int = ring[i]; var b: int = ring[(i + s) % m]; var c := S + i; var d := S + (i + s) % m; I.append_array([a, c, d, a, d, b])
		return I
	var A := []; A.resize(Mesh.ARRAY_MAX); A[Mesh.ARRAY_VERTEX] = V; A[Mesh.ARRAY_NORMAL] = N; A[Mesh.ARRAY_INDEX] = mk.call(1); var me := ArrayMesh.new(); me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A, [], {.10: mk.call(2), .34: mk.call(4), 1.1: mk.call(8), 3.0: mk.call(16)}); ResourceSaver.save(me, O + "t/%d_%d.res" % [cx, cz], ResourceSaver.FLAG_COMPRESS)
