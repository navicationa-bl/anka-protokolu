class_name MeshBin
## Reads the raw chunk files written by the world generator (editor-side bake only).
static func arrays(path: String) -> Array:
	var f := FileAccess.open(path, FileAccess.READ); var n := f.get_32(); var ni := f.get_32(); var a := []; a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = f.get_buffer(n * 12).to_vector3_array(); a[Mesh.ARRAY_NORMAL] = f.get_buffer(n * 12).to_vector3_array(); a[Mesh.ARRAY_TEX_UV] = f.get_buffer(n * 8).to_vector2_array(); var l := f.get_buffer(n * 4).to_float32_array(); var u2 := PackedVector2Array(); u2.resize(n); for i in n: u2[i] = Vector2(l[i], 0)
	a[Mesh.ARRAY_TEX_UV2] = u2; var c := f.get_buffer(n * 4); var col := PackedColorArray(); col.resize(n); for i in n: col[i] = Color8(c[i * 4], c[i * 4 + 1], c[i * 4 + 2], c[i * 4 + 3])
	a[Mesh.ARRAY_COLOR] = col; a[Mesh.ARRAY_CUSTOM0] = f.get_buffer(n * 4); a[Mesh.ARRAY_INDEX] = f.get_buffer(ni * 4).to_int32_array(); return a
const FMT := Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
static func mesh(path: String, mat: Material, lod := true) -> ArrayMesh:
	var im := ImporterMesh.new(); im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays(path), [], {}, mat, "w", FMT); if lod: im.generate_lods(25.0, 60.0, [])
	return im.get_mesh()
