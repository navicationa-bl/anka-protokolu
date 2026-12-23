extends Node
## Sound effects (2D/3D pools), ambience beds and cross-faded adaptive music.
var _c := {}; var _p2: Array[AudioStreamPlayer] = []; var _p3: Array[AudioStreamPlayer3D] = []; var _i2 := 0; var _i3 := 0
var _mus := {}; var _track := ""; var _amb := {}; var off := DisplayServer.get_name() == "headless"
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for n in ["Music", "Amb"]: AudioServer.add_bus(); AudioServer.set_bus_name(AudioServer.bus_count - 1, n)
	if off: return
	for i in 14: var p := AudioStreamPlayer.new(); add_child(p); _p2.append(p)
	for i in 26: var p := AudioStreamPlayer3D.new(); p.unit_size = 7.0; p.max_distance = 90.0; p.attenuation_filter_cutoff_hz = 9000; add_child(p); _p3.append(p)
	apply()
func apply() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(.0001, G.set_.vol))); AudioServer.set_bus_volume_db(1, linear_to_db(maxf(.0001, G.set_.mus)))
func get_s(n: String) -> AudioStream:
	if not _c.has(n): var p := "res://assets/sfx/%s.ogg" % n; _c[n] = load(p) if ResourceLoader.exists(p) else null
	return _c[n]
func play(n: String, db := 0.0, pitch := 1.0) -> void:
	if off: return
	var s := get_s(n)
	if s == null: return
	var p := _p2[_i2]; _i2 = (_i2 + 1) % _p2.size(); p.stream = s; p.volume_db = db; p.pitch_scale = pitch * randf_range(.97, 1.03); p.play()
func at(n: String, pos: Vector3, db := 0.0, pitch := 1.0) -> void:
	if off: return
	var s := get_s(n)
	if s == null: return
	var p := _p3[_i3]; _i3 = (_i3 + 1) % _p3.size(); p.stream = s; p.global_position = pos; p.volume_db = db; p.pitch_scale = pitch * randf_range(.93, 1.07); p.play()
func music(n: String) -> void:
	if off or n == _track: return
	_track = n
	if n != "" and not _mus.has(n):
		var pa := "res://assets/music/%s.ogg" % n
		if not ResourceLoader.exists(pa): return
		var st: AudioStreamOggVorbis = load(pa); st.loop = true; var p := AudioStreamPlayer.new(); p.stream = st; p.bus = "Music"; p.volume_db = -60; add_child(p); _mus[n] = p
	for k in _mus:
		var p: AudioStreamPlayer = _mus[k]; var tw := create_tween()
		if k == n:
			if not p.playing: p.play()
			tw.tween_property(p, "volume_db", 0.0, 1.2)
		else: tw.tween_property(p, "volume_db", -60.0, 2.2); tw.tween_callback(p.stop)
func amb(n: String, v: float) -> void:
	# v 0..1
	if off: return
	if not _amb.has(n):
		if v <= .01: return
		var pa := "res://assets/sfx/%s.ogg" % n
		if not ResourceLoader.exists(pa): return
		var st: AudioStreamOggVorbis = load(pa); st.loop = true; var p := AudioStreamPlayer.new(); p.stream = st; p.bus = "Amb"; add_child(p); p.play(); _amb[n] = p
	var q: AudioStreamPlayer = _amb[n]; q.volume_db = lerpf(q.volume_db, linear_to_db(maxf(.001, v)), .15); q.stream_paused = v <= .01 and q.volume_db < -50
func loop3(n: String, parent: Node3D, db := 0.0) -> AudioStreamPlayer3D:
	if off: return null
	var s := get_s(n)
	if s == null: return null
	if s is AudioStreamOggVorbis: s.loop = true
	var p := AudioStreamPlayer3D.new(); p.stream = s; p.volume_db = db; p.unit_size = 6.0; p.max_distance = 70; parent.add_child(p); p.play(); return p
