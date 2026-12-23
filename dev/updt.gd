extends Node
## Updater checks that need no phone: play not required -- fresh dev=updt base=<url> | dev=updt web=<file to compare>
var g: Game
func _ready() -> void: g = Game.inst; process_mode = Node.PROCESS_MODE_ALWAYS; _run()
func _run() -> void:
	if g.args.has("web"): # the real download host, through this machine's proxy
		var px := OS.get_environment("HTTPS_PROXY").get_slice("://", 1).trim_suffix("/"); var c := X509Certificate.new(); c.load("/root/.ccr/ca-bundle.crt"); Upd.proxy = px.get_slice("@", 1) if px.contains("@") else px; Upd.tls = TLSOptions.client(c)
		var th := Thread.new(); th.start(_web); while th.is_alive(): await get_tree().process_frame
		th.wait_to_finish(); get_tree().quit(); return
	Upd.sim = "android"; Upd.base = "http://" + g.args.base + "/"; DirAccess.remove_absolute(Upd.apk()); var t0 := Time.get_ticks_msec(); Upd.check(true); await _till(["var", "hata", "elle", "guncel"]); print("UPDT ", Upd.st, " ", Upd.err, " indirilecek ", Upd.size, " plan ms ", Time.get_ticks_msec() - t0)
	for o in Upd._ops: var k := {}; for x in o[1]: k[x[0]] = k.get(x[0], 0) + 1; if x == o[1][-1]: print("UPDT islem ", k)
	Upd.start(); await _till(["hazir", "hata"]); print("UPDT ", Upd.st, " ", Upd.err, " inen ", Upd.got, " sha ", FileAccess.get_sha256(Upd.apk()), " ms ", Time.get_ticks_msec() - t0); get_tree().quit()
func _till(a: Array) -> void: while not Upd.st in a: await get_tree().process_frame
func _web() -> void:
	var w := Upd.Web.new(Upd); var u := Upd.REPO + "download/v2.0.0/AnkaProtokolu-Android.apk"; var f := FileAccess.open(g.args.web, FileAccess.READ); var bad := 0
	for a in [0, 5000000, 300000123, 866775710 - 70000, 12345678, 700000001]:
		var n: int = [70000, 3000000, 900, 65536][a % 4]; n = mini(n, 866775710 - a); var o := [PackedByteArray()]; var t := Time.get_ticks_msec(); var got: int = w.fetch(u, func(b: PackedByteArray) -> bool: o[0].append_array(b); return true, a, a + n - 1); f.seek(a); var ok: bool = got == n and o[0] == f.get_buffer(n); bad += 0 if ok else 1; print("UPDT ag ", a, " +", n, " ", "ok" if ok else "HATA", " ", Time.get_ticks_msec() - t, " ms")
	print("UPDT eksik dosya: '", w.text(Upd.REPO + "latest/download/yok.json"), "'  bad=", bad)
