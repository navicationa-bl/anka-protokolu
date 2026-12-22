class_name DB
## Static game data: elements, heroes, enemies, items, recipes, machines, gear.
const EL := {
	"kor": {"n": "Kor", "c": Color(1.0, .36, .08)}, "akim": {"n": "Akım", "c": Color(.62, .42, 1.0)}, "ayaz": {"n": "Ayaz", "c": Color(.42, .82, 1.0)},
	"bosluk": {"n": "Boşluk", "c": Color(.86, .16, .52)}, "filiz": {"n": "Filiz", "c": Color(.42, .9, .32)}, "isima": {"n": "Işıma", "c": Color(1.0, .82, .36)}, "fiz": {"n": "Fiziksel", "c": Color(.9, .92, .95)}}
const RING := ["kor", "akim", "ayaz", "bosluk", "filiz", "isima"]
const REACT := { # neighbour pair on the ring -> chain effect
	"kor+akim": ["Patlama", 3.2, "aoe"], "akim+ayaz": ["Süperiletim", 2.2, "shred"], "ayaz+bosluk": ["Mutlak Sıfır", 2.0, "freeze"], "bosluk+filiz": ["Çürüme", 2.6, "dot"], "filiz+isima": ["Çiçeklenme", 2.0, "heal"], "isima+kor": ["Nova", 3.6, "aoe"]}
## Strike key -> [clip, start, contact, end (clip seconds), sweep plane normal, sweep mid direction]. Measured with dev/arcs.gd; "_m" is the mirrored clip.
const STRIKE := {
	"a": ["sword_regular_a", 0.09, 0.245, 0.42, Vector3(-0.68, 0.71, 0.2), Vector3(-0.23, -0.22, 0.95)],
	"a_m": ["sword_regular_a_m", 0.09, 0.245, 0.42, Vector3(-0.68, -0.71, -0.2), Vector3(0.23, -0.22, 0.95)],
	"b": ["sword_regular_b", 0.09, 0.262, 0.5, Vector3(-0.2, -0.94, -0.27), Vector3(-0.31, -0.2, 0.93)],
	"b_m": ["sword_regular_b_m", 0.09, 0.262, 0.5, Vector3(-0.2, 0.94, 0.27), Vector3(0.31, -0.2, 0.93)],
	"c": ["sword_regular_c", 0.36, 0.655, 1.1, Vector3(0.42, 0.84, 0.35), Vector3(-0.67, 0.27, 0.69)],
	"c_m": ["sword_regular_c_m", 0.36, 0.655, 1.1, Vector3(0.42, -0.84, -0.35), Vector3(0.67, 0.27, 0.69)],
	"s": ["sword_attack", 0.34, 0.5, 0.92, Vector3(0.73, 0.68, -0.02), Vector3(-0.32, 0.65, 0.69)],
	"s_m": ["sword_attack_m", 0.34, 0.5, 0.92, Vector3(0.73, -0.68, 0.02), Vector3(0.32, 0.65, 0.69)],
	"k": ["melee_hook", 0.06, 0.242, 0.46, Vector3(0.84, 0.53, -0.15), Vector3(-0.03, 0.67, 0.74)],
	"k_m": ["melee_hook_m", 0.06, 0.242, 0.46, Vector3(0.84, -0.53, 0.15), Vector3(0.03, 0.67, 0.74)],
	"o": ["overhandthrow", 0.22, 0.361, 0.72, Vector3(0.86, 0.4, -0.3), Vector3(0.2, 0.74, 0.62)],
	"o_m": ["overhandthrow_m", 0.22, 0.361, 0.72, Vector3(0.86, -0.4, 0.3), Vector3(-0.2, 0.74, 0.62)],
	"j": ["jump_attack", 0.8, 1.1, 1.6, Vector3(0.98, -0.03, 0.2), Vector3(-0.06, 0.8, 0.6)],
	"j_m": ["jump_attack_m", 0.8, 1.1, 1.6, Vector3(0.98, 0.03, -0.2), Vector3(0.06, 0.8, 0.6)],
	"ks": ["kick_spin", 0.28, 0.55, 0.98, Vector3(0.1, 0.97, -0.2), Vector3(0.3, 0, 0.95)],
	"ks_m": ["kick_spin_m", 0.28, 0.55, 0.98, Vector3(0.1, -0.97, 0.2), Vector3(-0.3, 0, 0.95)],
	"kr": ["kick_roundhouse", 0.14, 0.38, 0.7, Vector3(-0.3, -0.94, 0.1), Vector3(0.1, 0.1, 0.98)],
	"kr_m": ["kick_roundhouse_m", 0.14, 0.38, 0.7, Vector3(-0.3, 0.94, -0.1), Vector3(-0.1, 0.1, 0.98)],
	"th": ["two_handed_horizontal_swing", 0.34, 0.58, 1, Vector3(0.4, 0.88, 0.25), Vector3(-0.6, 0.25, 0.75)],
	"th_m": ["two_handed_horizontal_swing_m", 0.34, 0.58, 1, Vector3(0.4, -0.88, -0.25), Vector3(0.6, 0.25, 0.75)],
	"ch": ["chop_tree", 0, 0.155, 0.4, Vector3(0.73, 0.68, 0.03), Vector3(-0.37, 0.6, 0.71)],
	"to": ["two_handed_overhead_slam", .46, .72, 1.12, Vector3(1, .03, .02), Vector3(-.03, .5, .86)],
	"st": ["spear_thrust", .34, .515, .92, Vector3.ZERO, Vector3(0, 0, 1)],
	"gp": ["attack_ground_pound", .22, .50, .86, Vector3.ZERO, Vector3(0, 0, 1)],
	"sh": ["pistol_shoot", .02, .10, .42, Vector3.ZERO, Vector3(0, 0, 1)],
	"sp": ["spell_simple_shoot", .02, .16, .55, Vector3.ZERO, Vector3(0, 0, 1)],
	"bl": ["two_hand_blast", .0, .12, .42, Vector3.ZERO, Vector3(0, 0, 1)],
	"df": ["defend", .05, .30, .85, Vector3.ZERO, Vector3(0, 0, 1)],
	"pb": ["power_burst", .9, 1.68, 2.4, Vector3.ZERO, Vector3(0, 0, 1)],
	"bk": ["dodge_back", .08, .22, .75, Vector3.ZERO, Vector3(0, 0, 1)]}
# moves: [strike key, total s, contact s, damage multiplier, range, arc deg, lunge, poise]
const HEROES := {
	"deniz": {"n": "Deniz", "t": "İz Sürücü", "el": "isima", "w": "katana", "star": 5, "hp": 1180, "atk": 92, "def": 58, "crit": .08, "role": "Hasar",
		"combo": [["a", 0.38, 0.085, 0.44, 3.2, 140, 2.4, 8], ["b", 0.38, 0.085, 0.44, 3.2, 150, 2, 8], ["s", 0.42, 0.1, 0.54, 3.4, 150, 2.4, 9], ["a", 0.36, 0.075, 0.44, 3.2, 150, 1.6, 8], ["c", 0.62, 0.18, 1.03, 3.8, 230, 3.2, 19]],
		"heavy": ["c", 0.7, 0.2, 2.4, 4.6, 260, 6.5, 46], "skill": ["c", 0.8, 0.16, 2.9, 5, 220, 9, 40, 8, "Hatıra Kesiği"], "ult": ["sword_regular_combo", 1.2, .5, 9.5, 9.0, 360, 4.0, 120, "ANKA: YENİDEN DOĞUŞ"], "bio": "Kırılma'dan yedi yıl sonra göğsünde kor bir çekirdekle uyandı. Adını hatırlıyor; gerisini şehir hatırlıyor."},
	"mira": {"n": "Mira", "t": "Gece Kuryesi", "el": "akim", "w": "pistol", "star": 5, "hp": 960, "atk": 98, "def": 46, "crit": .12, "role": "Menzilli",
		"combo": [["sh", 0.26, 0.03, 0.32, 26, 8, 0, 5], ["sh", 0.26, 0.03, 0.32, 26, 8, 0, 5], ["sh", 0.26, 0.03, 0.32, 26, 8, 0, 5], ["sh", 0.26, 0.03, 0.35, 26, 8, 0, 6], ["ks", 0.52, 0.14, 0.71, 3.4, 220, 3, 14]],
		"heavy": ["sh", 0.5, 0.1, 2.2, 32, 10, -1, 34], "skill": ["bk", 0.72, 0.12, 2.7, 24, 40, -5, 36, 7, "Kısa Devre"], "ult": ["spell_simple_shoot", .9, .5, 8.8, 14.0, 360, 0.0, 110, "SON TESLİMAT: YILDIRIM"], "bio": "Nova Galata'nın en hızlı kuryesi. Paketi sormaz, plakayı ezberler."},
	"kaan": {"n": "Kaan", "t": "Hat Mühendisi", "el": "kor", "w": "hammer", "star": 4, "hp": 1460, "atk": 88, "def": 78, "crit": .05, "role": "Kırıcı",
		"combo": [["th", 0.56, 0.17, 0.62, 3.6, 170, 2.2, 14], ["th_m", 0.56, 0.17, 0.62, 3.6, 170, 1.8, 14], ["ch", 0.46, 0.13, 0.56, 3.6, 150, 1.8, 12], ["to", 0.74, 0.24, 1.30, 4.2, 200, 3, 30]],
		"heavy": ["to", 0.86, 0.3, 3.2, 5, 360, 3, 70], "skill": ["to", 0.92, 0.3, 3.1, 6, 360, 3, 80, 10, "Şahmerdan"], "ult": ["two_handed_overhead_slam", .85, .85, 10.5, 9.0, 360, 3.0, 190, "FIRIN KAPAĞI"], "bio": "Çorak Hat'taki ilk fabrikayı üç kişiyle kurdu. Hâlâ her cıvatasını tanır."},
	"selin": {"n": "Selin", "t": "Adli Dedektif", "el": "bosluk", "w": "dagger", "star": 5, "hp": 1020, "atk": 101, "def": 50, "crit": .14, "role": "Hasar",
		"combo": [["a", 0.32, 0.07, 0.33, 2.9, 140, 2.6, 6], ["a_m", 0.32, 0.07, 0.33, 2.9, 140, 2, 6], ["k", 0.32, 0.08, 0.42, 3, 120, 2.4, 6], ["k_m", 0.32, 0.08, 0.42, 3, 120, 2, 6], ["b_m", 0.34, 0.08, 0.42, 3, 180, 1.8, 6], ["c", 0.56, 0.16, 0.91, 3.4, 240, 3.4, 14]],
		"heavy": ["o", 0.56, 0.13, 2.3, 4, 110, 6.5, 38], "skill": ["c_m", 0.74, 0.14, 3, 4.6, 360, 7, 34, 7.5, "Olay Yeri"], "ult": ["dual_wield_combo", 1.2, .5, 9.2, 8.0, 360, 5.0, 110, "DOSYA KAPANDI"], "bio": "Gümüş Maske davasını kapatmadı; dava onu kapatmaya çalıştı."},
	"poyraz": {"n": "Poyraz", "t": "Eski Muhafız", "el": "ayaz", "w": "halberd", "star": 4, "hp": 1390, "atk": 86, "def": 82, "crit": .05, "role": "Koruyucu",
		"combo": [["st", 0.42, 0.1, 0.42, 4.8, 50, 2.8, 9], ["th", 0.5, 0.14, 0.51, 4.4, 190, 1.8, 9], ["th_m", 0.5, 0.14, 0.51, 4.4, 190, 1.6, 9], ["j", 0.76, 0.27, 1.07, 4.8, 200, 3.2, 20]],
		"heavy": ["st", 0.6, 0.15, 2.6, 6.2, 60, 7, 48], "skill": ["df", 0.62, 0.14, 2.2, 6, 360, 0, 60, 10, "Buz Siper"], "ult": ["attack_ground_pound", 1.0, .6, 8.6, 11.0, 360, 0.0, 160, "BÜYÜK KIŞ"], "bio": "Naipliğe on iki yıl hizmet etti. Bir gece emre değil, vicdanına uydu."},
	"defne": {"n": "Defne", "t": "Saha Hekimi", "el": "filiz", "w": "staff", "star": 4, "hp": 1120, "atk": 78, "def": 60, "crit": .06, "role": "Şifacı",
		"combo": [["b", 0.4, 0.1, 0.36, 3.6, 160, 1.6, 6], ["s", 0.42, 0.11, 0.41, 3.6, 150, 1.8, 6], ["sp", 0.36, 0.09, 0.41, 18, 16, 0, 6], ["bl", 0.56, 0.15, 0.81, 18, 20, 0, 13]],
		"heavy": ["bl", 0.56, 0.18, 2.1, 20, 40, 0, 30], "skill": ["bl", 0.66, 0.16, 1.6, 7, 360, 0, 24, 9, "Nefes Bahçesi"], "ult": ["power_burst", 1.9, .7, 6.0, 12.0, 360, 0.0, 90, "BAHAR DALGASI"], "bio": "Yankıların da canının yandığını ilk fark eden kişi."},
	"teo": {"n": "Teo", "t": "Sürgün Kont", "el": "bosluk", "w": "rapier", "star": 5, "hp": 1040, "atk": 99, "def": 52, "crit": .16, "role": "Hasar",
		"combo": [["st", 0.3, 0.07, 0.34, 3.8, 50, 2.8, 5], ["s", 0.36, 0.09, 0.42, 3.4, 140, 1.8, 6], ["b", 0.34, 0.08, 0.42, 3.4, 160, 1.6, 6], ["st", 0.28, 0.065, 0.34, 4, 50, 2.6, 5], ["o", 0.6, 0.16, 0.93, 4.6, 120, 4.2, 15]],
		"heavy": ["st", 0.52, 0.12, 2.5, 6, 50, 7.5, 40], "skill": ["st", 0.86, 0.1, 2.8, 5.4, 220, 6, 36, 7, "Reverans"], "ult": ["one_hand_slash_combo", 1.1, .5, 9.6, 8.0, 360, 5.0, 115, "SON PERDE"], "bio": "Unvanı alındı, zevki kaldı. Sarayın bütün gizli kapılarını bilir."},
	"idil": {"n": "İdil", "t": "Çatı Gölgesi", "el": "ayaz", "w": "claw", "star": 4, "hp": 990, "atk": 95, "def": 48, "crit": .13, "role": "Suikast",
		"combo": [["k", 0.3, 0.075, 0.36, 2.8, 130, 2.8, 6], ["k_m", 0.3, 0.075, 0.36, 2.8, 130, 2, 6], ["kr", 0.4, 0.11, 0.44, 3, 180, 1.8, 7], ["b_m", 0.32, 0.08, 0.40, 2.8, 170, 1.8, 6], ["ks", 0.54, 0.15, 0.87, 3.4, 300, 2.8, 15]],
		"heavy": ["ks", 0.6, 0.16, 2.2, 3.8, 360, 4.5, 40], "skill": ["b_m", 0.7, 0.1, 2.7, 4.6, 260, 8, 34, 6.5, "Kar İzi"], "ult": ["dual_wield_combo", 1.2, .5, 9.0, 8.0, 360, 6.0, 105, "SESSİZ ÇATI"], "bio": "Limanın çocukları ona masal kahramanı der. O düzeltmez."}}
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
