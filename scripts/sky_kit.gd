class_name SkyKit
## Sky, fog and grade of the Ash Age. Every region has a mood; World blends between them.
const MOODS := { # fog colour, density, height fog, ambient colour, ambient energy, key colour, key energy, horizon, mid, ash tint+amount, saturation
	"kandil": {"fog": Color(.155, .105, .11), "den": 0.0026, "amb": Color(.46, .43, .55), "ae": .80, "key": Color(.78, .76, .98), "ke": .90, "hor": Color(.21, .13, .13), "mid": Color(.055, .050, .088), "ash": Color(.19, .185, .20, .55), "mist": .30, "sat": 1.06},
	"ova": {"fog": Color(.150, .092, .112), "den": .0036, "amb": Color(.36, .36, .54), "ae": .62, "key": Color(1.0, .66, .48), "ke": 1.45, "hor": Color(.33, .15, .15), "mid": Color(.080, .070, .105), "ash": Color(.150, .145, .172, .85), "mist": 1.0, "sat": 1.08},
	"orman": {"fog": Color(.040, .130, .150), "den": 0.0070, "amb": Color(.24, .48, .56), "ae": .66, "key": Color(.48, .80, 1.0), "ke": .95, "hor": Color(.10, .20, .24), "mid": Color(.035, .075, .11), "ash": Color(.045, .120, .115, .75), "mist": .60, "sat": 1.12},
	"yarik": {"fog": Color(.20, .062, .050), "den": 0.0041, "amb": Color(.42, .34, .60), "ae": .58, "key": Color(1.0, .70, .56), "ke": 1.6, "hor": Color(.34, .13, .075), "mid": Color(.095, .048, .062), "ash": Color(.075, .052, .060, .72), "mist": .42, "sat": 1.08},
	"manastir": {"fog": Color(.10, .12, .19), "den": 0.0048, "amb": Color(.36, .42, .66), "ae": .70, "key": Color(.70, .78, 1.0), "ke": .95, "hor": Color(.20, .19, .27), "mid": Color(.07, .075, .13), "ash": Color(.15, .16, .20, .55), "mist": .75, "sat": .94},
	"yuva": {"fog": Color(.150, .070, .095), "den": 0.0027, "amb": Color(.40, .32, .54), "ae": .60, "key": Color(1.0, .62, .44), "ke": 1.5, "hor": Color(.31, .14, .12), "mid": Color(.075, .045, .080), "ash": Color(.095, .080, .105, .85), "mist": .50, "sat": 1.08},
	"mahzen": {"fog": Color(.10, .030, .018), "den": 0.0105, "amb": Color(.50, .30, .30), "ae": .40, "key": Color(1.0, .6, .4), "ke": 0.0, "hor": Color(.2, .05, .02), "mid": Color(.05, .02, .02), "ash": Color(.14, .12, .12, .15), "mist": .3, "sat": 1.05},
	"ote": {"fog": Color(.085, .035, .085), "den": 0.0062, "amb": Color(.44, .38, .60), "ae": .78, "key": Color(.96, .74, .88), "ke": 1.05, "hor": Color(.30, .075, .13), "mid": Color(.055, .025, .085), "ash": Color(.10, .08, .12, .5), "mist": .5, "sat": 1.02}}
static func noise_tex() -> Texture2D:
	var n := NoiseTexture2D.new(); n.width = 512; n.height = 512; n.seamless = true; n.generate_mipmaps = true; n.normalize = true; var f := FastNoiseLite.new(); f.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH; f.frequency = .012; f.fractal_octaves = 5; n.noise = f; return n
static func make(q: int) -> WorldEnvironment:
	var e := Environment.new(); var s := Sky.new(); var m := ShaderMaterial.new(); m.shader = load("res://shaders/sky.gdshader"); m.set_shader_parameter("nz", noise_tex()); s.sky_material = m; s.radiance_size = Sky.RADIANCE_SIZE_128; s.process_mode = Sky.PROCESS_MODE_INCREMENTAL if q > 0 else Sky.PROCESS_MODE_QUALITY
	e.background_mode = Environment.BG_SKY; e.sky = s; e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_sky_contribution = 0.0; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.tonemap_exposure = 1.25; e.tonemap_white = 8.0; e.glow_enabled = true; e.glow_intensity = .48; e.glow_strength = 1.05; e.glow_bloom = .02; e.glow_hdr_threshold = 1.25; e.glow_hdr_scale = 2.0; e.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE; for i in 7: e.set_glow_level(i, [0.0, .5, .8, 1.0, .8, .5, 0.0][i])
	e.fog_enabled = true; e.fog_mode = Environment.FOG_MODE_EXPONENTIAL; e.fog_aerial_perspective = .30; e.fog_sky_affect = 0.0; e.fog_sun_scatter = .12; e.fog_height = 6.0; e.fog_height_density = .012; e.ssao_enabled = q >= 2; e.ssao_radius = 1.4; e.ssao_intensity = 1.7; e.ssao_power = 1.4; e.ssao_light_affect = .15; e.adjustment_enabled = true; e.adjustment_contrast = 1.06
	var w := WorldEnvironment.new(); w.environment = e; apply(e, null, MOODS.kandil); return w
static func apply(e: Environment, key: DirectionalLight3D, m: Dictionary) -> void:
	e.fog_light_color = m.fog; e.fog_density = m.den; e.ambient_light_color = m.amb; e.ambient_light_energy = m.ae; e.adjustment_saturation = m.sat; var s: ShaderMaterial = e.sky.sky_material; s.set_shader_parameter("horizon", m.hor); s.set_shader_parameter("mid_c", m.mid); RenderingServer.global_shader_parameter_set("mood", Vector4(m.ash.r, m.ash.g, m.ash.b, m.ash.a))
	if key: key.light_color = m.key; key.light_energy = m.ke
static func blend(a: Dictionary, b: Dictionary, t: float) -> Dictionary:
	var o := {}; for k in a: o[k] = a[k].lerp(b[k], t) if a[k] is Color else lerpf(a[k], b[k], t)
	return o
