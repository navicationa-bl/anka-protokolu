class_name MatLib
## Named material registry: meshes baked by the pipeline carry only names, everything visual is bound here.
static var cache := {}
const TILED := { # name: [texture set, metres per repeat, tint, normal, rough_mul, metal(-1 = map), puddles, macro]
	"asphalt": ["asphalt_old", 11.0, Color(.42, .43, .47), 1.3, .92, 0.0, 1.0, .6], "asphalt_old": ["asphalt_old", 9.0, Color(.6, .6, .63), 1.0, 1.0, 0.0, 1.0, .4],
	"sidewalk": ["pave", 2.4, Color(.86, .85, .83), 1.0, 1.0, 0.0, .55, .35], "curb": ["concrete", 2.0, Color(.72, .72, .7), .6, 1.0, 0.0, 0.0, .3], "plaza": ["plaza", 3.0, Color(.85, .84, .83), .8, .8, 0.0, .5, .3],
	"herring": ["herring", 2.2, Color(.9, .85, .8), 1.0, 1.0, 0.0, .4, .35], "cobble": ["cobble", 2.6, Color(.8, .8, .8), 1.2, .9, 0.0, .5, .35], "cobble2": ["cobble2", 2.6, Color(.85, .82, .8), 1.2, 1.0, 0.0, .5, .3],
	"stone": ["stone", 3.2, Color(.93, .9, .86), .8, 1.0, 0.0, 0.0, .25], "castle": ["castle", 3.4, Color(.95, .93, .9), 1.2, 1.0, 0.0, 0.0, .3], "medieval": ["medieval", 3.0, Color(1, 1, 1), 1.2, 1.0, 0.0, 0.0, .3],
	"concrete": ["concrete", 3.0, Color(.8, .8, .79), .8, 1.0, 0.0, 0.0, .35], "concrete2": ["concrete2", 3.0, Color(.85, .84, .82), 1.0, 1.0, 0.0, 0.0, .35], "plaster": ["plaster", 3.0, Color(1, 1, 1), .7, 1.0, 0.0, 0.0, .25], "beige": ["beige", 3.0, Color(1, 1, 1), .7, 1.0, 0.0, 0.0, .2],
	"plaster_white": ["plaster", 3.0, Color(.78, .76, .72), .5, .9, 0.0, 0.0, .18], "brick": ["brick", 2.4, Color(1, 1, 1), 1.2, 1.0, 0.0, 0.0, .3], "slate": ["slate", 2.4, Color(.62, .68, .74), 1.2, .8, 0.0, 0.0, .3], "corrugated": ["corrugated", 2.6, Color(.9, .92, .95), 1.0, 1.0, -1.0, 0.0, .3],
	"marble": ["marble", 2.4, Color(1.05, 1.04, 1.02), .3, .45, 0.0, 0.0, .1], "tile": ["tile", 2.0, Color(.9, .9, .9), .6, .8, 0.0, 0.0, .1], "facade_tile": ["facade_tile", 2.4, Color(1, 1, 1), .8, 1.0, 0.0, 0.0, .2], "wood": ["wood", 2.2, Color(.85, .75, .66), .8, .8, 0.0, 0.0, .1], "wood_green": ["wood", 2.0, Color(.025, .075, .055), .5, .55, 0.0, 0.0, .1],
	"wood_dark": ["wood", 2.0, Color(.34, .22, .16), .6, .6, 0.0, 0.0, .1], "terracotta": ["plaster", 1.0, Color(.42, .13, .07), 1.0, 1.0, 0.0, 0.0, .2], "roof": ["concrete2", 4.0, Color(.42, .42, .42), 1.0, 1.1, 0.0, .8, .5], "floor_worn": ["floor_worn", 3.5, Color(.9, .9, .9), .8, .9, 0.0, .3, .3], "hangar": ["hangar", 4.0, Color(.85, .85, .85), .8, 1.0, 0.0, .5, .3],
	"metal_dark": ["concrete", 2.0, Color(.075, .08, .09), .15, .62, .7, 0.0, .1], "metal_light": ["concrete", 2.0, Color(.66, .68, .7), .15, .5, .75, 0.0, .1], "metal_brass": ["concrete", 2.0, Color(.72, .52, .26), .15, .45, .95, 0.0, .15], "silver": ["concrete", 2.0, Color(.82, .85, .9), .12, .32, 1.0, 0.0, .12],
	"metal_plate": ["metal_plate", 1.6, Color(.9, .9, .9), 1.0, .9, -1.0, 0.0, .1], "metal_plate2": ["metal_plate2", 1.6, Color(.9, .9, .9), 1.0, .9, -1.0, 0.0, .1], "bluemetal": ["bluemetal", 2.4, Color(1, 1, 1), 1.0, 1.0, -1.0, 0.0, .2], "rust": ["rust", 2.4, Color(1, 1, 1), 1.0, 1.0, -1.0, 0.0, .2], "container": ["container", 2.6, Color(1, 1, 1), 1.0, 1.0, -1.0, 0.0, .2],
	"ind_white": ["painted", 2.6, Color(.70, .71, .71), .5, .75, 0.0, 0.0, .15], "ind_yellow": ["painted", 2.6, Color(.80, .46, .03), .5, .75, 0.0, 0.0, .15], "ind_orange": ["painted", 2.6, Color(.78, .22, .03), .5, .75, 0.0, 0.0, .15], "ind_dark": ["painted", 2.6, Color(.045, .05, .058), .5, .8, .3, 0.0, .15], "ind_grey": ["painted", 2.6, Color(.25, .27, .29), .5, .8, .2, 0.0, .15],
	"rubber": ["concrete", 1.5, Color(.045, .045, .05), .8, 1.2, 0.0, 0.0, .1], "rock": ["g_rock", 5.0, Color(1, 1, 1), 1.2, 1.0, 0.0, 0.0, .3], "grass": ["g_grass", 6.0, Color(.72, .85, .6), 1.0, 1.0, 0.0, 0.0, .5], "gravel": ["g_river", 3.0, Color(.9, .9, .9), 1.0, 1.0, 0.0, .4, .3], "steel": ["concrete", 2.0, Color(.46, .47, .49), .2, .45, .9, 0.0, .15], "carpet": ["painted", 2.0, Color(.22, .012, .02), .4, 1.4, 0.0, 0.0, .1],
}
const KITMAT := {"apt_plaster": "apt_plaster", "apt_objects": "apt_objects", "apt_trim_01": "apt_trim_01", "apt_trim_02": "apt_trim_02", "fac_brick": "fac_brick", "fac_brick_doors": "fac_doors", "fac_doors": "fac_doors", "fac_garage": "fac_garage", "fac_trim_01": "fac_trim_01", "fac_windows": "fac_windows"}
const EMIT := {"neon": [Color(.2, .6, 1.0), 3.0], "neon_red": [Color(1, .06, .03), 4.0], "neon_pink": [Color(1, .08, .45), 3.0], "neon_amber": [Color(1, .5, .1), 3.0], "lamp": [Color(1, .86, .66), 6.0], "lamp_white": [Color(.9, .96, 1), 6.0], "glow_kor": [Color(1, .28, .03), 3.6], "glow_cyan": [Color(.08, .75, 1), 2.6], "glow_green": [Color(.1, 1, .3), 2.0], "headlight": [Color(1, .97, .9), 4.0], "taillight": [Color(1, .05, .03), 2.5], "lava": [Color(1, .22, .02), 5.0]}

static func get_mat(n: String) -> Material:
	n = n.split(".")[0]
	if cache.has(n): return cache[n]
	var m: Material = null
	if TILED.has(n):
		var t: Array = TILED[n]; m = surface("res://assets/tex/" + t[0], 1.0 / t[1], t[2], t[3], t[4], t[5], t[6], t[7])
		if n.begins_with("ind_") or n.begins_with("metal_") and t[0] == "concrete" or n in ["silver", "steel", "rubber", "wood_green", "terracotta", "plaster_white", "carpet"]: m.set_shader_parameter("paintmode", .45 if n.begins_with("ind_") else .3)
	elif KITMAT.has(n):
		m = surface("res://assets/city/tex/" + KITMAT[n], 1.0, Color.WHITE, 1.0, 1.0, -1.0, 0.0, .22)
	elif EMIT.has(n):
		var s := StandardMaterial3D.new(); s.albedo_color = EMIT[n][0] * .4; s.emission_enabled = true; s.emission = EMIT[n][0]; s.emission_energy_multiplier = EMIT[n][1]; s.roughness = .3; m = s
	else:
		match n:
			"win", "apt_glass", "fac_windows_glass", "shop", "win_office":
				var s := ShaderMaterial.new(); s.shader = load("res://shaders/window.gdshader"); s.set_shader_parameter("rooms", load("res://assets/city/rooms.jpg"))
				if n == "shop": s.set_shader_parameter("room", Vector2(6.0, 4.6)); s.set_shader_parameter("kind", 1); s.set_shader_parameter("mirror", .12); s.set_shader_parameter("offs", Vector2(0, .2)); s.set_shader_parameter("glass", Vector3(.95, .97, 1.0))
				elif n == "win": s.set_shader_parameter("kind", 2); s.set_shader_parameter("room", Vector2(3.0, 3.6)); s.set_shader_parameter("mirror", .55); s.set_shader_parameter("offs", Vector2(0, 5.0)); s.set_shader_parameter("lit_ratio", .42)
				else: s.set_shader_parameter("use_uv", false); s.set_shader_parameter("room", Vector2(3.0, 3.2)); s.set_shader_parameter("mirror", .25); s.set_shader_parameter("lit_ratio", .5); s.set_shader_parameter("offs", Vector2(0, 4.6) if n == "apt_glass" else Vector2.ZERO)
				m = s
			"fascia":
				var s := ShaderMaterial.new(); s.shader = load("res://shaders/sign.gdshader"); s.set_shader_parameter("atlas", load("res://assets/signs/fascia.png")); s.set_shader_parameter("glow", load("res://assets/signs/fascia_e.png")); m = s
			"screen":
				var s := ShaderMaterial.new(); s.shader = load("res://shaders/screen.gdshader"); s.set_shader_parameter("ads", load("res://assets/signs/ads.jpg")); m = s
			"rail", "glass":
				var s := StandardMaterial3D.new(); s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; s.albedo_color = Color(.6, .75, .8, .22); s.roughness = .05; s.metallic = .3; s.cull_mode = BaseMaterial3D.CULL_DISABLED; m = s
			"paint", "paint_yellow":
				var s := ShaderMaterial.new(); s.shader = load("res://shaders/roadpaint.gdshader"); s.set_shader_parameter("col", Color(.85, .85, .83) if n == "paint" else Color(.9, .62, .1)); m = s
			"neonsign":
				var s := StandardMaterial3D.new(); s.albedo_texture = load("res://assets/signs/neon.png"); s.emission_enabled = true; s.emission_texture = s.albedo_texture; s.emission_energy_multiplier = 3.6; s.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY; s.emission = Color.WHITE; m = s
			"water_pool":
				var s := StandardMaterial3D.new(); s.albedo_color = Color(.03, .12, .14, .8); s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; s.roughness = .03; s.metallic = .2; m = s
			"belt":
				var s := ShaderMaterial.new(); s.shader = load("res://shaders/belt.gdshader"); m = s
			"car_paint":
				var s := ShaderMaterial.new(); s.shader = load("res://shaders/carpaint.gdshader"); m = s
			"car_dark", "car_trim", "car_leather", "car_dash", "car_plate":
				var s := StandardMaterial3D.new(); s.albedo_color = {"car_dark": Color(.02, .021, .024), "car_trim": Color(.025, .025, .027), "car_leather": Color(.16, .07, .045), "car_dash": Color(.02, .05, .08), "car_plate": Color(.8, .8, .8)}[n]; s.roughness = .22 if n == "car_dark" else .6; s.metallic = .4 if n == "car_dark" else 0.0
				if n == "car_dash": s.emission_enabled = true; s.emission = Color(.1, .5, .8); s.emission_energy_multiplier = .7
				m = s
			"car_glass":
				var s := StandardMaterial3D.new(); s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; s.albedo_color = Color(.02, .03, .035, .72); s.roughness = .02; s.metallic = .5; s.metallic_specular = .9; m = s
			"glow_ore_kor", "glow_ore_akim", "glow_ore_kristal", "ore_iron":
				var s := ShaderMaterial.new(); s.shader = load("res://shaders/crystal.gdshader"); s.set_shader_parameter("col", {"glow_ore_kor": Color(1, .32, .05), "glow_ore_akim": Color(.15, .55, 1), "glow_ore_kristal": Color(.75, .3, 1), "ore_iron": Color(.4, .34, .3)}[n]); s.set_shader_parameter("glow", .15 if n == "ore_iron" else 2.2); m = s
			"hazard":
				var s := ShaderMaterial.new(); s.shader = load("res://shaders/hazard.gdshader"); m = s
			_:
				push_warning("MatLib: unknown material " + n); var s := StandardMaterial3D.new(); s.albedo_color = Color(1, 0, 1); m = s
	m.resource_name = n; cache[n] = m
	return m

static func surface(base: String, sc: float, tint := Color.WHITE, nrm := 1.0, rgh := 1.0, met := -1.0, pud := 0.0, macro := .25) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/surface.gdshader")
	m.set_shader_parameter("albedo_tex", load(base + "_d.jpg")); m.set_shader_parameter("normal_tex", load(base + "_n.jpg")); m.set_shader_parameter("orm_tex", load(base + "_o.jpg"))
	m.set_shader_parameter("scale", sc); m.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b)); m.set_shader_parameter("normal_strength", nrm); m.set_shader_parameter("rough_mul", rgh); m.set_shader_parameter("metal", met); m.set_shader_parameter("puddles", pud); m.set_shader_parameter("macro", macro)
	return m

## Replace placeholder materials (by name) on every mesh below a node.
static func bind(root: Node) -> void:
	for mi in root.find_children("*", "MeshInstance3D", true, false): bind_mesh(mi.mesh)
	if root is MeshInstance3D: bind_mesh(root.mesh)
static func bind_mesh(mesh: Mesh) -> void:
	if mesh == null or mesh.has_meta("bound"): return
	mesh.set_meta("bound", true)
	for i in mesh.get_surface_count():
		var o := mesh.surface_get_material(i)
		if o != null and o.resource_name != "": mesh.surface_set_material(i, get_mat(o.resource_name))
