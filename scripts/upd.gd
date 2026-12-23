extends Node
## Keeps the game current. A release carries a small manifest and an index of every packed file; only the pieces this copy does not have are
## fetched (byte ranges), the new package is put together next to the old one, checked, then swapped in by a copy of the game itself.
const REPO := "https://github.com/navicationa-bl/anka-protokolu/releases/"
const SMALL := 24576 # a local piece smaller than this between two missing ones is fetched with them: fewer requests
var st := "bos" # bos, bakiyor, guncel, var, iniyor, hazir, kuruyor, elle, hata
var info := {}; var size := 0; var got := 0; var err := ""; var asked := false; var installing := false; var step := ""; var frac := 0.0
var base := REPO; var _th: Thread; var _stop := false; var _t := 0.0; var _args := {}; var _ops := []; var _lits := {}; var _lbl: Label; var _bar: ProgressBar
static var proxy := ""; static var tls: TLSOptions; static var sim := "" # development only

func ver() -> String: return str(ProjectSettings.get_setting("application/config/version", "0"))
func plat() -> String: return sim if sim != "" else "android" if OS.has_feature("android") else "windows" if OS.has_feature("windows") else "linux" if OS.has_feature("linux") else ""
func phone() -> bool: return plat() == "android"
static func newer(a: String, b: String) -> bool:
	var x := a.trim_prefix("v").split("."); var y := b.trim_prefix("v").split(".")
	for i in 3:
		var p := int(x[i]) if i < x.size() else 0; var q := int(y[i]) if i < y.size() else 0
		if p != q: return p > q
	return false
# -- where things live
func exe() -> String: return OS.get_executable_path()
func stem(new := false) -> String: var e := exe().get_basename().trim_suffix("Yeni"); return e + ("Yeni" if new else "")
func ext() -> String: return "." + exe().get_extension() if exe().get_extension() != "" else ""
func mark() -> String: return stem(true) + ".json"
func apk() -> String: return OS.get_user_data_dir() + "/guncelleme/anka.apk"

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args(): _args[a.get_slice("=", 0)] = a.get_slice("=", 1) if a.contains("=") else "1"
	if _args.has("guncel") and String(_args.guncel).begins_with("http://127.0.0.1:"): base = _args.guncel
	if not OS.has_feature("template"): set_process(false); return
	print("ANKA v", ver())
	if phone():
		if FileAccess.file_exists(apk()) and not newer(_mark_v(apk() + ".json"), ver()): _rm(apk()); _rm(apk() + ".json")
	elif exe().get_basename().ends_with("Yeni"): installing = true; _install_ui(); _go(_install); return
	else: _boot()
func _mark_v(p: String) -> String: var d = JSON.parse_string(FileAccess.get_file_as_string(p)) if FileAccess.file_exists(p) else null; return str(d.get("v", "0")) if d is Dictionary else "0"
func _boot() -> void:
	if not FileAccess.file_exists(mark()):
		if FileAccess.file_exists(stem(true) + ext()): _clean()
		return
	var d = JSON.parse_string(FileAccess.get_file_as_string(mark())); var ok: bool = d is Dictionary and newer(str(d.get("v", "0")), ver()) and int(d.get("n", 0)) < 2 and FileAccess.file_exists(stem(true) + ".pck") and FileAccess.file_exists(stem(true) + ext())
	if ok and not _args.has("server"): d.n = int(d.get("n", 0)) + 1; _put(mark(), JSON.stringify(d)); installing = _launch(stem(true) + ext())
	if not installing: _clean()
func _clean() -> void: # the installer may still be closing
	for i in 20:
		var left := false
		for f in [stem(true) + ext(), stem(true) + ".pck", mark(), stem() + ".pck.gec", stem() + ext() + ".gec"]: _rm(f); left = left or FileAccess.file_exists(f)
		if not left: return
		await get_tree().create_timer(.5).timeout
func _launch(p: String) -> bool:
	var a := PackedStringArray(["--headless"] if DisplayServer.get_name() == "headless" else []); var keep := OS.get_cmdline_user_args(); if not keep.is_empty(): a.append("--"); a.append_array(keep)
	if OS.create_process(p, a) <= 0: return false
	get_tree().quit(); return true
func _rm(p: String) -> void: if FileAccess.file_exists(p): DirAccess.remove_absolute(p)
func _move(a: String, b: String) -> bool: # virus scanners like to hold a fresh file for a moment
	for i in 60:
		if DirAccess.rename_absolute(a, b) == OK: return true
		OS.delay_msec(250)
	return false
func _put(p: String, t: String) -> bool:
	var f := FileAccess.open(p, FileAccess.WRITE)
	return f != null and f.store_string(t)
func _go(c: Callable) -> void:
	if _th and _th.is_started(): _th.wait_to_finish()
	_th = Thread.new(); _th.start(c)
func busy() -> bool: return _th != null and _th.is_alive()
func _exit_tree() -> void: _stop = true; if _th and _th.is_started(): _th.wait_to_finish()
func _process(dt: float) -> void:
	if installing:
		if _bar: _bar.value = frac; _lbl.text = step
		return
	_t -= dt; if _t < 0.0 and st in ["bos", "guncel", "hata"] and not _args.has("server") and not _args.has("guncelleme"): _t = 3600.0; check(false)

# -- looking and fetching (worker thread)
func check(by_player: bool) -> void:
	if busy() or st in ["hazir", "iniyor", "kuruyor"]: return
	asked = by_player; st = "bakiyor"; _go(_look)
func start() -> void: if not busy() and st == "var": st = "iniyor"; _go(_fetch)
func page() -> void: OS.shell_open(REPO + "latest")
func _fail(t: String) -> void: err = t; st = "hata"; print("guncelleme: ", t)
func _look() -> void:
	var w := Web.new(self); var b := w.text(base + "latest/download/guncelleme.json"); var d = JSON.parse_string(b) if b != "" else null
	if not d is Dictionary or not d.has("v"): _fail("Sürüm bilgisi alınamadı"); return
	if not newer(str(d.v), ver()): st = "guncel"; return
	info = d; var e = d.get("files", {}).get(plat())
	if not e is Array or e.is_empty(): st = "elle"; return
	if phone():
		if str(d.get("imza", "")) != str(ProjectSettings.get_setting("application/config/imza", "-")): st = "elle"; return # another signature cannot replace this install
	else:
		var t := stem() + ".yaz"; if not _put(t, "x"): st = "elle"; return
		_rm(t)
	_ops = []; size = 0; got = 0
	for f in e:
		var x = JSON.parse_string(w.text(base + "download/v%s/%s" % [d.v, f.idx], true))
		if not x is Dictionary: _fail("Güncelleme listesi okunamadı"); return
		var ops := _plan(x, f); _ops.append([f, ops]); for o in ops: if o[0] == "r": size += o[2]
	var room := DirAccess.open(apk().get_base_dir().get_base_dir() if phone() else exe().get_base_dir()); var need := 200000000; for f in e: need += int(f.size) * (1 if phone() else 2)
	if room and room.get_space_left() > 0 and room.get_space_left() < need: _fail("Güncelleme için %.1f GB boş yer gerekiyor" % (need / 1e9)); return
	st = "var"; if not phone() and G.set_.get("upd", true): st = "iniyor"; _fetch()
func _plan(x: Dictionary, f: Dictionary) -> Array:
	var have := {} if phone() else _pck(stem() + ".pck") if f.kind == "pck" else _blocks(exe()); var ops := []; var at := 0; var lit := 0; _lits[f.url] = Marshalls.base64_to_raw(x.get("lit", ""))
	for s in x.seg:
		var o := int(s[0]); var n := int(s[1]); if o > at: _op(ops, ["r", at, o - at])
		if s[2] == "!": _op(ops, ["b", o, n, f.url, lit]); lit += n
		elif phone() and s.size() > 3 and _same("res://" + str(s[3]), n, str(s[2])): _op(ops, ["l", o, n, "res://" + str(s[3]), 0])
		elif have.has(s[2]) and have[s[2]][2] == n: _op(ops, ["l", o, n, have[s[2]][0], have[s[2]][1]])
		else: _op(ops, ["r", o, n])
		at = o + n
		if _stop: break
	if int(f.size) > at: _op(ops, ["r", at, int(f.size) - at])
	return ops
func _op(ops: Array, o: Array) -> void:
	if o[0] == "r":
		var k := ops.size() - 1; var between := 0
		while k >= 0 and ops[k][0] != "r" and between < SMALL: between += ops[k][2]; k -= 1
		if k >= 0 and ops[k][0] == "r" and between < SMALL: ops.resize(k + 1); ops[k][2] += between + o[2]; return
	ops.append(o)
func _same(p: String, n: int, md5: String) -> bool:
	var f := FileAccess.open(p, FileAccess.READ); if f == null or f.get_length() != n: return false
	return FileAccess.get_md5(p) == md5
func _blocks(p: String) -> Dictionary:
	var f := FileAccess.open(p, FileAccess.READ); var d := {}
	while f and f.get_position() < f.get_length():
		var a := f.get_position(); var b := f.get_buffer(131072); var h := HashingContext.new(); h.start(HashingContext.HASH_MD5); h.update(b); d[h.finish().hex_encode()] = [p, a, b.size()]
	return d
func _pck(p: String) -> Dictionary: # md5 -> [file, offset, size] out of the package directory
	var f := FileAccess.open(p, FileAccess.READ); var d := {}; if f == null or f.get_32() != 0x43504447: return d
	f.seek(20); f.get_32(); var b := f.get_64(); var dir := f.get_64(); f.seek(dir); var n := f.get_32(); if n > 200000: return d
	for i in n:
		f.seek(f.get_position() + 4 + _peek(f)); var o := f.get_64() + b; var s := f.get_64(); var m := f.get_buffer(16).hex_encode(); f.get_32(); d[m] = [p, o, s]
	return d
func _peek(f: FileAccess) -> int: var n := f.get_32(); f.seek(f.get_position() - 4); return n
func _fetch() -> void:
	got = 0
	for x in _ops:
		var f: Dictionary = x[0]; var out: String = apk() if phone() else stem(true) + (".pck" if f.kind == "pck" else ext())
		for k in 2:
			if FileAccess.file_exists(out) and FileAccess.get_sha256(out) == f.sha: break
			var g0 := got; var ok := _build(f, x[1], out + ".indir")
			if _stop: return
			if not ok: _fail("İndirme yarıda kaldı"); return
			if FileAccess.get_sha256(out + ".indir") == f.sha: 
				_rm(out); if not _move(out + ".indir", out): _fail("Dosya yerine konamadı"); return
				break
			_rm(out + ".indir"); _rm(out + ".indir.txt"); got = g0
			if k == 1: _fail("İndirilen dosya doğrulanamadı"); return
		_rm(out + ".indir.txt")
	if not phone(): FileAccess.set_unix_permissions(stem(true) + ext(), 493)
	_put((apk() + ".json") if phone() else mark(), JSON.stringify({"v": info.v, "n": 0})); print("guncelleme: v", info.v, " hazir, ", got, " bayt indirildi"); st = "hazir"
func _build(f: Dictionary, ops: Array, tmp: String) -> bool:
	DirAccess.make_dir_recursive_absolute(tmp.get_base_dir()); var at := 0
	if FileAccess.file_exists(tmp) and FileAccess.get_file_as_string(tmp + ".txt") == str(f.sha): at = FileAccess.get_size(tmp)
	else: _rm(tmp); _put(tmp + ".txt", str(f.sha)); FileAccess.open(tmp, FileAccess.WRITE).close()
	var h := FileAccess.open(tmp, FileAccess.READ_WRITE); if h == null: return false
	h.seek_end(); var w := Web.new(self); var url := base + "download/v%s/%s" % [info.v, f.url]; var src: FileAccess; var sp := ""
	for o in ops:
		var a: int = o[1]; var n: int = o[2]
		if a + n <= at: got += n if o[0] == "r" else 0; continue
		var skip := maxi(0, at - a)
		if o[0] == "b":
			if not h.store_buffer(_lits[o[3]].slice(o[4] + skip, o[4] + n)): return false
		elif o[0] == "l":
			if sp != o[3]: src = FileAccess.open(o[3], FileAccess.READ); sp = o[3]
			if src == null: return false
			src.seek(o[4] + skip); var left := n - skip
			while left > 0:
				var b := src.get_buffer(mini(left, 4194304)); left -= b.size()
				if b.is_empty() or not h.store_buffer(b) or _stop: return false
		else:
			got += skip; var from := a + skip; var tries := 0
			while from < a + n:
				var c := w.fetch(url, func(b: PackedByteArray) -> bool: got += b.size(); return h.store_buffer(b), from, a + n - 1); from += c
				if _stop: h.close(); return false
				tries = tries + 1 if c == 0 else 0
				if tries > 6: h.close(); return false
				if tries > 0: OS.delay_msec(500 * tries)
	h.close(); return true

# -- swapping
func install() -> void:
	if st != "hazir": return
	st = "kuruyor"; if G.s.get("created", false): G.save()
	if phone() and sim == "": OS.shell_open(apk())
	if phone(): st = "hazir"; return
	if not _launch(stem(true) + ext()): st = "hazir"; page()
func _install_ui() -> void:
	RenderingServer.set_default_clear_color(Color(.012, .010, .016)); var l := CanvasLayer.new(); add_child(l); var c := CenterContainer.new(); c.set_anchors_preset(Control.PRESET_FULL_RECT); l.add_child(c); var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 18); c.add_child(v)
	v.add_child(UiKit.label("Güncelleme kuruluyor", 44, UiKit.TXT, "title")); _bar = UiKit.bar(UiKit.GOLD, 8, Color(1, 1, 1, .12)); _bar.custom_minimum_size.x = 620; v.add_child(_bar); step = "Hazırlanıyor"; _lbl = UiKit.label(step, 22, UiKit.DIM); v.add_child(_lbl)
func _install() -> void: # runs inside the new copy; the old game has just closed
	OS.delay_msec(1200); step = "Dosyalar kopyalanıyor"; var ok := true
	for e in [".pck", ext()]: ok = ok and _copy(stem(true) + e, stem() + e + ".gec")
	if ok:
		step = "Son dokunuşlar"
		for e in [ext(), ".pck"]:
			for i in 120:
				_rm(stem() + e); if not FileAccess.file_exists(stem() + e): break
				OS.delay_msec(250) # still locked by the old game
			if FileAccess.file_exists(stem() + e) or not _move(stem() + e + ".gec", stem() + e): ok = false; break
		FileAccess.set_unix_permissions(stem() + ext(), 493)
	print("guncelleme: v", ver(), " kuruldu" if ok else " KURULAMADI"); _done.call_deferred(ok)
func _done(ok: bool) -> void:
	if ok: _rm(mark())
	else: for e in [".pck", ext()]: _rm(stem() + e + ".gec")
	if FileAccess.file_exists(stem() + ext()): _launch(stem() + ext())
	else: _lbl.text = "Kurulamadı. Oyunu yeniden indirmen gerekiyor."; installing = false; page()
func _copy(a: String, b: String) -> bool:
	var f := FileAccess.open(a, FileAccess.READ); var g := FileAccess.open(b, FileAccess.WRITE); if f == null or g == null: return false
	var n := f.get_length(); var left := n
	while left > 0:
		var c := f.get_buffer(mini(left, 8388608)); if c.is_empty() or not g.store_buffer(c): return false
		left -= c.size(); if a.ends_with(".pck"): frac = 1.0 - float(left) / n
	g.close(); return true

## Blocking HTTP for the worker: redirects, byte ranges, one kept connection.
class Web:
	var c := HTTPClient.new(); var up: Node; var at := ""; var real := {}
	func _init(u: Node) -> void: up = u; c.read_chunk_size = 262144
	func text(u: String, gz := false) -> String:
		var o := [PackedByteArray()]
		for k in 3:
			o[0] = PackedByteArray(); if fetch(u, func(b: PackedByteArray) -> bool: o[0].append_array(b); return o[0].size() < 8000000) > 0: break
			if up._stop: return ""
			OS.delay_msec(800)
		return (o[0].decompress_dynamic(32000000, FileAccess.COMPRESSION_GZIP) if gz and o[0].size() > 0 else o[0]).get_string_from_utf8()
	func _wait(s: Array) -> bool:
		var t := Time.get_ticks_msec()
		while c.get_status() in s: c.poll(); OS.delay_msec(2); if up._stop or Time.get_ticks_msec() - t > 25000: return false
		return true
	func _open(u: String) -> String: # returns the path part, "" when the host cannot be reached
		var s := u.begins_with("https"); var r := u.get_slice("://", 1); var h := r.get_slice("/", 0); var p := r.substr(h.length()); c.poll()
		if at == h and c.get_status() == HTTPClient.STATUS_CONNECTED: return p
		c.close(); at = ""; if s and up.proxy != "": c.set_https_proxy(up.proxy.get_slice(":", 0), int(up.proxy.get_slice(":", 1)))
		var port := int(h.get_slice(":", 1)) if h.contains(":") else 443 if s else 80
		if c.connect_to_host(h.get_slice(":", 0), port, (up.tls if up.tls else TLSOptions.client()) if s else null) != OK or not _wait([HTTPClient.STATUS_RESOLVING, HTTPClient.STATUS_CONNECTING]) or c.get_status() != HTTPClient.STATUS_CONNECTED: return ""
		at = h; return p
	func fetch(u: String, sink: Callable, a := -1, b := -1) -> int: # bytes delivered; 0 means try again
		var url: String = real.get(u, u)
		for hop in 6:
			var p := _open(url); var hd := PackedStringArray(["User-Agent: AnkaProtokolu", "Accept: */*"])
			if p == "": real.erase(u); return 0
			if a >= 0: hd.append("Range: bytes=%d-%d" % [a, b])
			if c.request(HTTPClient.METHOD_GET, p, hd) != OK or not _wait([HTTPClient.STATUS_REQUESTING]) or not c.has_response(): c.close(); at = ""; real.erase(u); return 0
			var code := c.get_response_code()
			if code in [301, 302, 303, 307, 308]:
				var n := ""
				for k in c.get_response_headers(): if k.to_lower().begins_with("location:"): n = k.substr(9).strip_edges()
				while c.get_status() == HTTPClient.STATUS_BODY: c.read_response_body_chunk(); c.poll()
				if n == "" or url.begins_with("https") and not n.begins_with("https"): return 0
				url = n; real[u] = n; continue
			if code != (206 if a >= 0 else 200): c.close(); at = ""; real.erase(u); return 0
			var got := 0; var t := Time.get_ticks_msec()
			while c.get_status() == HTTPClient.STATUS_BODY:
				c.poll(); var x := c.read_response_body_chunk()
				if x.is_empty():
					if up._stop or Time.get_ticks_msec() - t > 25000: break
					OS.delay_msec(1); continue
				t = Time.get_ticks_msec(); got += x.size()
				if not sink.call(x): break
			if c.get_status() != HTTPClient.STATUS_CONNECTED: c.close(); at = ""
			return got
		return 0
