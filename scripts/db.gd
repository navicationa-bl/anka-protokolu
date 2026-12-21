class_name DB
## Static game data: elements, heroes, enemies, items, recipes, machines, gear.
const EL := {
	"kor": {"n": "Kor", "c": Color(1.0, .36, .08)}, "akim": {"n": "Akım", "c": Color(.62, .42, 1.0)}, "ayaz": {"n": "Ayaz", "c": Color(.42, .82, 1.0)},
	"bosluk": {"n": "Boşluk", "c": Color(.86, .16, .52)}, "filiz": {"n": "Filiz", "c": Color(.42, .9, .32)}, "isima": {"n": "Işıma", "c": Color(1.0, .82, .36)}, "fiz": {"n": "Fiziksel", "c": Color(.9, .92, .95)}}
const RING := ["kor", "akim", "ayaz", "bosluk", "filiz", "isima"]
const REACT := { # neighbour pair on the ring -> chain effect
	"kor+akim": ["Patlama", 3.2, "aoe"], "akim+ayaz": ["Süperiletim", 2.2, "shred"], "ayaz+bosluk": ["Mutlak Sıfır", 2.0, "freeze"], "bosluk+filiz": ["Çürüme", 2.6, "dot"], "filiz+isima": ["Çiçeklenme", 2.0, "heal"], "isima+kor": ["Nova", 3.6, "aoe"]}
# moves: [anim, speed, hit time (s), damage multiplier, range, arc deg, lunge, poise]
const HEROES := {
	"deniz": {"n": "Deniz", "t": "İz Sürücü", "el": "isima", "w": "katana", "star": 5, "hp": 1180, "atk": 92, "def": 58, "crit": .08, "role": "Hasar",
		"combo": [["sword_regular_a", 1.0, .2, .62, 3.0, 120, 2.0, 12], ["sword_regular_b", 1.1, .24, .70, 3.0, 120, 2.0, 12], ["sword_regular_c", 1.35, .36, 1.05, 3.4, 150, 2.6, 20], ["sword_regular_combo", 1.7, .5, 1.5, 3.6, 200, 3.0, 30]],
		"heavy": ["two_handed_overhead_slam", 1.35, .55, 2.4, 4.0, 160, 3.5, 46], "skill": ["sword_attack", 1.7, .3, 2.9, 5.0, 200, 9.0, 40, 8.0, "Hatıra Kesiği"], "ult": ["sword_regular_combo", 1.2, .5, 9.5, 9.0, 360, 4.0, 120, "ANKA: YENİDEN DOĞUŞ"], "bio": "Kırılma'dan yedi yıl sonra göğsünde kor bir çekirdekle uyandı. Adını hatırlıyor; gerisini şehir hatırlıyor."},
	"mira": {"n": "Mira", "t": "Gece Kuryesi", "el": "akim", "w": "pistol", "star": 5, "hp": 960, "atk": 98, "def": 46, "crit": .12, "role": "Menzilli",
		"combo": [["pistol_shoot", 1.6, .12, .48, 26.0, 8, 0.0, 8], ["pistol_shoot", 1.6, .12, .48, 26.0, 8, 0.0, 8], ["pistol_shoot", 1.7, .12, .55, 26.0, 8, 0.0, 9], ["kick_spin", 1.4, .32, 1.1, 3.0, 180, 2.0, 24]],
		"heavy": ["pistol_shoot", 1.0, .2, 2.2, 32.0, 10, -1.0, 34], "skill": ["dodge_back", 1.2, .18, 2.7, 24.0, 40, -5.0, 36, 7.0, "Kısa Devre"], "ult": ["spell_simple_shoot", .9, .5, 8.8, 14.0, 360, 0.0, 110, "SON TESLİMAT: YILDIRIM"], "bio": "Nova Galata'nın en hızlı kuryesi. Paketi sormaz, plakayı ezberler."},
	"kaan": {"n": "Kaan", "t": "Hat Mühendisi", "el": "kor", "w": "hammer", "star": 4, "hp": 1460, "atk": 88, "def": 78, "crit": .05, "role": "Kırıcı",
		"combo": [["two_handed_horizontal_swing", 1.35, .42, .95, 3.4, 150, 1.6, 24], ["two_handed_horizontal_swing", 1.35, .42, 1.0, 3.4, 150, 1.6, 24], ["two_handed_overhead_slam", 1.35, .55, 1.7, 3.8, 160, 2.0, 40]],
		"heavy": ["two_handed_overhead_slam", 1.1, .66, 3.2, 4.8, 360, 2.5, 70], "skill": ["attack_ground_pound", 1.2, .5, 3.1, 6.0, 360, 2.0, 80, 10.0, "Şahmerdan"], "ult": ["two_handed_overhead_slam", .85, .85, 10.5, 9.0, 360, 3.0, 190, "FIRIN KAPAĞI"], "bio": "Çorak Hat'taki ilk fabrikayı üç kişiyle kurdu. Hâlâ her cıvatasını tanır."},
	"selin": {"n": "Selin", "t": "Adli Dedektif", "el": "bosluk", "w": "dagger", "star": 5, "hp": 1020, "atk": 101, "def": 50, "crit": .14, "role": "Hasar",
		"combo": [["dual_wield_cross_slash", 1.7, .2, .5, 2.7, 120, 2.2, 9], ["dagger_stab", 1.7, .2, .55, 2.8, 70, 2.4, 9], ["dual_wield_cross_slash", 1.6, .22, .7, 2.8, 130, 2.0, 12], ["dual_wield_combo", 1.8, .45, 1.6, 3.2, 180, 2.8, 26]],
		"heavy": ["dagger_stab", 1.2, .28, 2.3, 3.6, 80, 6.0, 38], "skill": ["dual_wield_combo", 1.7, .3, 3.0, 4.6, 360, 7.0, 34, 7.5, "Olay Yeri"], "ult": ["dual_wield_combo", 1.2, .5, 9.2, 8.0, 360, 5.0, 110, "DOSYA KAPANDI"], "bio": "Gümüş Maske davasını kapatmadı; dava onu kapatmaya çalıştı."},
	"poyraz": {"n": "Poyraz", "t": "Eski Muhafız", "el": "ayaz", "w": "halberd", "star": 4, "hp": 1390, "atk": 86, "def": 82, "crit": .05, "role": "Koruyucu",
		"combo": [["spear_thrust", 1.4, .32, .8, 4.0, 60, 2.0, 16], ["two_handed_horizontal_swing", 1.4, .4, .95, 4.0, 170, 1.4, 20], ["staff_combo", 1.6, .5, 1.5, 4.0, 200, 2.0, 30]],
		"heavy": ["spear_thrust", 1.0, .45, 2.6, 5.4, 60, 6.0, 48], "skill": ["defend", 1.0, .3, 2.2, 6.0, 360, 0.0, 60, 10.0, "Buz Siper"], "ult": ["attack_ground_pound", 1.0, .6, 8.6, 11.0, 360, 0.0, 160, "BÜYÜK KIŞ"], "bio": "Naipliğe on iki yıl hizmet etti. Bir gece emre değil, vicdanına uydu."},
	"defne": {"n": "Defne", "t": "Saha Hekimi", "el": "filiz", "w": "staff", "star": 4, "hp": 1120, "atk": 78, "def": 60, "crit": .06, "role": "Şifacı",
		"combo": [["staff_combo", 1.7, .35, .7, 3.4, 150, 1.4, 12], ["one_hand_slash_combo", 1.6, .3, .75, 3.4, 150, 1.6, 12], ["spell_simple_shoot", 1.4, .25, 1.3, 18.0, 20, 0.0, 20]],
		"heavy": ["spell_simple_shoot", 1.0, .35, 2.1, 20.0, 40, 0.0, 30], "skill": ["two_hand_blast", .8, .3, 1.6, 7.0, 360, 0.0, 24, 9.0, "Nefes Bahçesi"], "ult": ["power_burst", 1.9, .7, 6.0, 12.0, 360, 0.0, 90, "BAHAR DALGASI"], "bio": "Yankıların da canının yandığını ilk fark eden kişi."},
	"teo": {"n": "Teo", "t": "Sürgün Kont", "el": "bosluk", "w": "rapier", "star": 5, "hp": 1040, "atk": 99, "def": 52, "crit": .16, "role": "Hasar",
		"combo": [["dagger_stab", 1.8, .18, .55, 3.4, 60, 2.4, 9], ["one_hand_slash_combo", 1.8, .25, .7, 3.2, 130, 1.8, 11], ["spear_thrust", 1.7, .26, 1.3, 4.2, 50, 3.4, 22]],
		"heavy": ["spear_thrust", 1.2, .36, 2.5, 5.2, 50, 7.0, 40], "skill": ["one_hand_slash_combo", 1.7, .28, 2.8, 5.0, 220, 6.0, 36, 7.0, "Reverans"], "ult": ["one_hand_slash_combo", 1.1, .5, 9.6, 8.0, 360, 5.0, 115, "SON PERDE"], "bio": "Unvanı alındı, zevki kaldı. Sarayın bütün gizli kapılarını bilir."},
	"idil": {"n": "İdil", "t": "Çatı Gölgesi", "el": "ayaz", "w": "claw", "star": 4, "hp": 990, "atk": 95, "def": 48, "crit": .13, "role": "Suikast",
		"combo": [["dual_wield_cross_slash", 1.9, .18, .48, 2.6, 130, 2.4, 8], ["kick_spin", 1.6, .28, .7, 2.8, 180, 1.6, 14], ["dual_wield_combo", 1.9, .4, 1.4, 3.0, 180, 2.6, 24]],
		"heavy": ["kick_spin", 1.2, .36, 2.2, 3.4, 360, 4.0, 40], "skill": ["dual_wield_cross_slash", 1.4, .24, 2.7, 4.4, 240, 8.0, 34, 6.5, "Kar İzi"], "ult": ["dual_wield_combo", 1.2, .5, 9.0, 8.0, 360, 6.0, 105, "SESSİZ ÇATI"], "bio": "Limanın çocukları ona masal kahramanı der. O düzeltmez."}}
const WEAPON := {"katana": ["env:antique_katana_01", .0], "pistol": ["w_pistol", 1.0], "hammer": ["w_hammer", 1.0], "dagger": ["w_dagger", 1.0], "halberd": ["w_halberd", 1.0], "staff": ["w_staff", 1.0], "rapier": ["w_rapier", 1.0], "claw": ["w_claw", 1.0], "blade": ["w_blade", 1.0], "scythe": ["w_scythe", 1.0]}
const DUAL := ["pistol", "dagger", "claw"]
const ENEMIES := {
	"yanki_avci": {"n": "Yankı Avcısı", "hp": 620, "atk": 46, "poise": 90, "spd": 5.2, "range": 2.3, "vis": "char", "w": "", "atks": [["dual_wield_cross_slash", 1.1, .42, 1.0, 2.8, 110], ["kick_spin", 1.0, .5, 1.3, 2.8, 180]], "el": "bosluk", "drop": "yanki_tozu"},
	"yanki_buyucu": {"n": "Yankı Dokuyan", "hp": 520, "atk": 52, "poise": 70, "spd": 3.4, "range": 15.0, "vis": "char", "w": "scythe", "atks": [["spell_simple_shoot", .9, .5, 1.1, 22.0, 6]], "el": "akim", "drop": "yanki_tozu"},
	"yanki_dev": {"n": "Yankı Devi", "hp": 1900, "atk": 78, "poise": 220, "spd": 3.4, "range": 3.4, "vis": "char", "w": "", "atks": [["attack_ground_pound", .9, .75, 1.5, 5.0, 360], ["two_handed_overhead_slam", .85, .8, 1.3, 4.0, 120]], "el": "kor", "drop": "cekirdek"},
	"naip_muhafizi": {"n": "Naip Muhafızı", "hp": 980, "atk": 58, "poise": 130, "spd": 4.6, "range": 2.6, "vis": "char", "w": "blade", "atks": [["sword_regular_a", 1.0, .4, 1.0, 3.0, 120], ["sword_regular_c", .95, .5, 1.4, 3.2, 140]], "el": "ayaz", "drop": "gumus_parca"},
	"drone": {"n": "Gözcü Dron", "hp": 380, "atk": 34, "poise": 50, "spd": 5.6, "range": 13.0, "vis": "drone", "atks": [["shoot", 1.0, .4, .8, 20.0, 4]], "el": "akim", "drop": "devre"},
	"sentinel": {"n": "Nöbetçi", "hp": 1500, "atk": 62, "poise": 170, "spd": 3.6, "range": 11.0, "vis": "sentinel", "atks": [["shoot", 1.0, .5, 1.0, 20.0, 5], ["stomp", 1.0, .6, 1.5, 4.5, 360]], "el": "kor", "drop": "devre"},
	"spider": {"n": "Ağ Yankısı", "hp": 820, "atk": 50, "poise": 100, "spd": 6.2, "range": 2.8, "vis": "beast", "atks": [["attack", 1.0, .45, 1.0, 3.4, 120], ["bite", 1.0, .4, 1.2, 3.2, 90]], "el": "filiz", "drop": "yanki_tozu"},
	"kolos": {"n": "KOLOS", "hp": 9000, "atk": 88, "poise": 520, "spd": 4.2, "range": 9.0, "vis": "sentinel", "scale": 2.7, "boss": true, "atks": [["shoot", 1.0, .5, .8, 26.0, 5], ["stomp", 1.0, .8, 1.6, 9.0, 360], ["charge", 1.0, .6, 1.5, 5.0, 160]], "el": "kor", "drop": "cekirdek"},
	"dragon": {"n": "AZHİ", "hp": 12000, "atk": 108, "poise": 700, "spd": 5.0, "range": 7.0, "vis": "beast", "scale": 1.0, "boss": true, "atks": [["attack", 1.0, .6, 1.2, 8.0, 130], ["fire-breath", 1.0, .8, 1.5, 16.0, 40]], "el": "kor", "drop": "anka_tuyu"},
	"gumus_maske": {"n": "GÜMÜŞ MASKE", "hp": 13000, "atk": 112, "poise": 640, "spd": 6.6, "range": 3.0, "vis": "char", "w": "scythe", "boss": true, "atks": [["sword_regular_combo", 1.1, .5, 1.1, 4.2, 180], ["two_handed_horizontal_swing", 1.1, .45, 1.3, 4.6, 200], ["spell_simple_shoot", 1.0, .4, 1.0, 26.0, 8], ["blink", 1.0, .3, 1.6, 4.0, 200]], "el": "ayaz", "drop": "gumus_parca"},
	"kaiju": {"n": "DERİN YANKI", "hp": 17000, "atk": 130, "poise": 900, "spd": 4.4, "range": 7.0, "vis": "beast", "scale": 1.0, "boss": true, "atks": [["attack", 1.0, .6, 1.3, 9.0, 150], ["stomp", 1.0, .8, 1.5, 11.0, 360]], "el": "bosluk", "drop": "anka_tuyu"},
	"anka": {"n": "ANKA — KÜL VE HATIRA", "hp": 21000, "atk": 138, "poise": 1000, "spd": 7.0, "range": 9.0, "vis": "beast", "scale": 1.0, "boss": true, "atks": [["flap", 1.0, .5, 1.2, 12.0, 160], ["dive", 1.0, .7, 1.7, 8.0, 360], ["rain", 1.0, .5, 1.0, 30.0, 360]], "el": "isima", "drop": "anka_tuyu"}}
const ITEMS := {
	"kredi": {"n": "Kredi", "r": 1, "i": "₺"}, "anka_isigi": {"n": "Anka Işığı", "r": 5, "i": "✦"}, "xp_kitap": {"n": "Saha Kaydı", "r": 3, "i": "▤"}, "yanki_tozu": {"n": "Yankı Tozu", "r": 2, "i": "❖"}, "cekirdek": {"n": "Yankı Çekirdeği", "r": 4, "i": "◉"}, "devre": {"n": "Devre Parçası", "r": 2, "i": "▦"}, "gumus_parca": {"n": "Gümüş Parça", "r": 3, "i": "◈"}, "anka_tuyu": {"n": "Anka Tüyü", "r": 5, "i": "❧"},
	"kor_cevher": {"n": "Kor Cevheri", "r": 1, "i": "▲", "c": "#ff6a1f"}, "demir_cevher": {"n": "Demir Cevheri", "r": 1, "i": "▲", "c": "#a08670"}, "akim_tasi": {"n": "Akım Taşı", "r": 1, "i": "▲", "c": "#4aa3ff"}, "kristal": {"n": "Yankı Kristali", "r": 2, "i": "◆", "c": "#c06bff"},
	"demir_kulce": {"n": "Demir Külçe", "r": 2, "i": "▬", "c": "#c9c4bd"}, "kor_kulce": {"n": "Kor Külçe", "r": 2, "i": "▬", "c": "#ff8a3a"}, "cam_lif": {"n": "Akım Lifi", "r": 2, "i": "❋", "c": "#7cc4ff"}, "celik_parca": {"n": "Çelik Parça", "r": 2, "i": "✇", "c": "#d7dde2"}, "pil": {"n": "Kor Pili", "r": 3, "i": "▮", "c": "#ffb04a"}, "ilac": {"n": "Saha İlacı", "r": 3, "i": "✚", "c": "#58e08a"}, "muhimmat": {"n": "Taret Mühimmatı", "r": 3, "i": "⦿", "c": "#ffd86b"}, "cekirdek_modul": {"n": "Çekirdek Modül", "r": 4, "i": "⬡", "c": "#ff5fa8"}, "ekipman_kasa": {"n": "Ekipman Kasası", "r": 4, "i": "▣", "c": "#ffcf5a"}, "cay": {"n": "Demli Çay", "r": 2, "i": "☕"}, "simit": {"n": "Simit", "r": 1, "i": "◯"}}
const ORE := {"kor": "kor_cevher", "demir": "demir_cevher", "akim": "akim_tasi", "kristal": "kristal"}
# machines: size in 2 m cells, power (+ produces / - uses), cost, tooltip
const MACH := {
	"conveyor": {"n": "Konveyör", "s": Vector2i(1, 1), "p": 0, "cost": {"demir_cevher": 1}, "d": "Eşyayı ok yönünde taşır."}, "splitter": {"n": "Ayırıcı", "s": Vector2i(1, 1), "p": 0, "cost": {"demir_kulce": 2}, "d": "Gelen eşyayı üç yöne sırayla böler."},
	"miner": {"n": "Kor Sondajı", "s": Vector2i(2, 2), "p": -5, "cost": {"demir_kulce": 6}, "d": "Cevher damarı üzerine kurulur, sürekli cevher çıkarır."}, "smelter": {"n": "İzabe Fırını", "s": Vector2i(2, 2), "p": -8, "cost": {"demir_kulce": 8}, "d": "Cevheri külçeye dönüştürür."},
	"press": {"n": "Parça Presi", "s": Vector2i(2, 2), "p": -10, "cost": {"demir_kulce": 12}, "d": "Külçeden hassas parça basar."}, "refinery": {"n": "Rafineri", "s": Vector2i(2, 2), "p": -12, "cost": {"celik_parca": 6}, "d": "Lif, pil ve ilaç üretir."},
	"assembler": {"n": "Montaj Hücresi", "s": Vector2i(3, 3), "p": -20, "cost": {"celik_parca": 14, "cam_lif": 6}, "d": "İki girdiyi birleştirip ileri ürün üretir."}, "generator": {"n": "Kor Jeneratörü", "s": Vector2i(2, 2), "p": 40, "cost": {"demir_kulce": 10}, "d": "Kor külçe veya pil yakarak elektrik üretir."},
	"pole": {"n": "Güç Direği", "s": Vector2i(1, 1), "p": 0, "cost": {"demir_kulce": 1}, "d": "18 m içindeki direkleri ve 12 m içindeki makineleri bağlar."}, "storage": {"n": "Depo", "s": Vector2i(2, 2), "p": 0, "cost": {"demir_kulce": 8}, "d": "Gelen her şeyi Merkez Depo'ya yollar."},
	"turret": {"n": "Savunma Tareti", "s": Vector2i(1, 1), "p": -6, "cost": {"celik_parca": 8, "devre": 2}, "d": "Yakındaki düşmanlara ateş eder; mühimmat harcar."}, "pylon": {"n": "Zipline Kulesi", "s": Vector2i(1, 1), "p": -2, "cost": {"celik_parca": 4}, "d": "90 m içindeki kulelere kayarak geç."}}
const RECIPES := {
	"smelter": [{"in": {"demir_cevher": 2}, "out": {"demir_kulce": 1}, "t": 3.0}, {"in": {"kor_cevher": 2}, "out": {"kor_kulce": 1}, "t": 3.0}], "press": [{"in": {"demir_kulce": 1}, "out": {"celik_parca": 1}, "t": 3.0}, {"in": {"celik_parca": 1, "kor_kulce": 1}, "out": {"muhimmat": 3}, "t": 4.0}],
	"refinery": [{"in": {"akim_tasi": 2}, "out": {"cam_lif": 1}, "t": 4.0}, {"in": {"kor_kulce": 2, "cam_lif": 1}, "out": {"pil": 1}, "t": 5.0}, {"in": {"kristal": 1, "cam_lif": 1}, "out": {"ilac": 1}, "t": 6.0}], "assembler": [{"in": {"celik_parca": 2, "pil": 1}, "out": {"cekirdek_modul": 1}, "t": 8.0}, {"in": {"celik_parca": 3, "cam_lif": 1}, "out": {"ekipman_kasa": 1}, "t": 10.0}]}
const SETS := {"Nova": ["Işıma/Kor hasarı", "atk"], "Kale": ["Savunma", "def"], "Rüzgâr": ["Kritik şans", "crit"], "Çınar": ["Can", "hp"]}
const SLOTS := ["Zırh", "Eldiven", "Modül", "Tılsım"]

static func react(a: String, b: String) -> Array:
	for k in [a + "+" + b, b + "+" + a]:
		if REACT.has(k): return REACT[k]
	return []
static func hero_model(id: String, male := false) -> String: return ("deniz_m" if male else "deniz_f") if id == "deniz" else id
