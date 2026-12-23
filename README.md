# ANKA PROTOKOLÜ: KÜL ÇAĞI

Bilgisayar ve Android için karanlık fantastik, açık dünya aksiyon RPG. Tek başına ya da 16 kişiye kadar çevrimiçi oynanır. Tarayıcıda çalışmaz: indirip açtığın gerçek bir oyundur.

![Yedi kadın kahraman, kızıl zambak tarlasında](docs/img/kapak.jpg)

> Güneş yüz yirmi yıl önce öldü. Düştüğü yerde kaburgalarının içine bir şehir kuruldu. Şehir ışığını kandillerden alıyor. Kandillerin neyle yandığını kimse yüksek sesle söylemiyor.

## İndir

**[Son sürüm](../../releases/latest)** sayfasından cihazına uygun dosyayı al.

| Sistem | Dosya | Nasıl açılır |
|---|---|---|
| Windows 10/11 | `AnkaProtokolu-Windows.zip` | Bir klasöre çıkar, `AnkaProtokolu.exe` dosyasını aç |
| Android 7+ | `AnkaProtokolu-Android.apk` | Telefona indir, aç, "bilinmeyen kaynak" iznini ver |
| Linux | `AnkaProtokolu-Linux.zip` | Çıkar, `AnkaProtokolu.x86_64` dosyasını çalıştır |

Windows "bilinmeyen yayıncı" uyarısı gösterirse **Ek bilgi → Yine de çalıştır** seçeneğini kullan.

### Güncellemeler

Oyun yeni sürümü açılışta kendisi bulur (2.1 ve sonrası).

- **Windows ve Linux:** Yalnızca değişen dosyaları indirir, sonra kendini kurup yeniden açar. Oynarken indirirse bir sonraki açılışta kurar. **Ayarlar → Kendiliğinden güncelle** ile kapatılabilir.
- **Android:** Yeni sürümü haber verir. **Güncelle** dediğinde değişen kısmı indirir, ardından telefon kurulum için onay ister.
- **Sunucu:** Kendini güncellemez, yeni zip dosyasını elle çıkar.

Kayıtların güncellemeden etkilenmez.

**Öneri:** PC'de Vulkan destekli ve en az 2 GB bellekli bir ekran kartı (en yüksek ayar için 4 GB), 8 GB RAM. Android'de Vulkan destekli, 6 GB RAM'li bir telefon. Oyun kaliteyi ilk açılışta cihaza göre seçer ve kare hızı düşerse çözünürlüğü kendisi ayarlar. Yine de kasarsa **Ayarlar → Grafik kalitesi** değerini düşür.

## Oyunda ne var

| | |
|---|---|
| ![Kandilkale meydanı](docs/img/sehir.jpg) | ![Işıyan orman](docs/img/orman.jpg) |
| ![Kor Yarığı](docs/img/yarik.jpg) | ![Leyl'in nihaisi: tutulma](docs/img/tutulma.jpg) |
| ![Yoldaş ekranı](docs/img/yoldaslar.jpg) | ![Hikâyeden bir sahne](docs/img/sahne.jpg) |
| ![Ocakta üretim hattı](docs/img/fabrika.jpg) | ![Kor motoru](docs/img/motor.jpg) |

Telefonda:

![Telefon arayüzü](docs/img/telefon.jpg)

- **Hikâye:** 16 bölüm ve bir son sözden oluşan karanlık bir ana hikâye, yedi yoldaş hikâyesi ve iki ayrı son. Ölülerin son nefesini toplayan Lâl'ı oynarsın.
- **Dünya:** Ölü Anka'nın kaburgaları altındaki Kandilkale, çevresinde Kül Ovası, ışıyan orman, Kor Yarığı, batık manastır ve Kafatası. Kor motoruyla gezilir, kor hatlarıyla uçulur, Anka kanatlarıyla süzülünür.
- **Fabrika:** Maden, konveyör, izabe fırını, pres, rafineri ve montaj hücrelerini elektrikle besleyip üretim hattı kurarsın. Ocağını taretlerle yankı baskınlarına karşı savunursun.
- **Çağrı sistemi:** Yoldaşlar yalnızca oyun içinde kazanılan parayla açılır. Gerçek parayla satılan hiçbir şey yoktur.

### Sekiz kahraman, sekiz ayrı dövüş

Dört kişilik ekip kurar, dövüşün ortasında aralarında geçiş yaparsın.

| Kahraman | Soyu | Nasıl dövüşür |
|---|---|---|
| **Lâl** | Kurt | Her yara bir nefes işareti bırakır. İşaretler dolunca hepsini tek kılıç darbesiyle toplar |
| **Nihan** | Tilki | Arkasında ayna yansımaları bırakır. Yansımalar vuruşlarını tekrarlar, onlarla yer değiştirir ve kırar |
| **Yaren** | Tavşan | Çift tabancasının şarjörünü sayar. Tam zamanında doldurursa mermileri güçlenir |
| **Tomris** | Ejder | Vurdukça ısınır. Isı arttıkça hasarı da artar, ama fazlası onu da yakar |
| **Sera** | Geyik | Önce tohum eker, olgunlaşınca hepsini açtırır. Ekibi iyileştirir |
| **Leyl** | Baykuş | Süzülerek savaşır. Gökyüzüne yıldız asar, sonra onları hizalar |
| **Mirsa** | Kedi | Vurdukça hızlanır. Ölümden bir can karşılığı döner |
| **Boran** | Ayı | Kapıyı tutar. Kalkanıyla karşıladığı darbeyi geri öder |

## Arkadaşlarınla oyna

1. Biriniz oyunda **Menü → Birlikte → Oda aç** seçer ve çıkan kodu paylaşır.
2. Diğerleri aynı sayfaya kodu yazıp **Katıl** der. Aynı Wi-Fi'daysanız oda listede kendiliğinden görünür.

İnternet üzerinden oynarken oyun, oda sahibinin modeminden 24760 numaralı UDP portunu geçici olarak açmasını ister. Modem buna izin vermiyorsa portu elle yönlendir ya da aşağıdaki sunucuyu kullan. PC ve Android oyuncuları aynı odada oynayabilir. İlerleme herkesin kendi kaydında kalır.

<details><summary>7/24 açık sunucu kurmak</summary>

`AnkaProtokolu-Sunucu-Linux.zip` dosyasını bir Linux makinede çıkarıp çalıştır:

```bash
./anka-sunucu.x86_64 --headless -- server port=24760
```

Docker ile, `SAHİP/DEPO` yerine bu deponun adını yazarak:

```bash
docker build --build-arg REPO=SAHİP/DEPO -t anka-sunucu server
docker run -d --restart unless-stopped -p 24760:24760/udp anka-sunucu
```

Oyuncular `sunucu-ip:24760` adresini yazarak katılır.
</details>

## Kontroller

| Eylem | Klavye ve fare | Oyun kolu (Xbox) |
|---|---|---|
| Hareket / kamera | WASD / fare | Sol / sağ çubuk |
| Saldırı, basılı tut: ağır saldırı | Sol tık | X |
| Kaçınma, koşma | Shift veya sağ tık | B |
| Zıpla, havada tekrar: süzül | Boşluk | A |
| Yetenek / nihai | E / Q | Y / RB |
| Yoldaş değiştir | 1-4 | Yön tuşları |
| İyileş / hedef kilitle | H / T veya orta tık | LB / sol çubuğa bas |
| Etkileşim | F | Sağ çubuğa bas |
| Kor motoruna bin, in | X | |
| Motorda: turbo / drift ve sıçrama | Shift / Boşluk | B / A |
| İnşa kipi, döndür, sök | B, R, Z | |
| Harita / hikâye / çanta / yoldaşlar / çağrı | M / J / I / C / G | Harita: Back |
| Arayüzü gizle | P | |
| Sohbet | Enter | |
| Menülerde imleç | Fare | Sol çubuk, tıklamak için A |

Telefonda ekrandaki çubuk ve düğmeler kullanılır.

## Geliştirme

Oyun [Godot 4.8](https://godotengine.org) ile yazıldı. Depoyu klonla, `project.godot` dosyasını Godot 4.8 ile aç. İlk açılışta varlıkların içe aktarılması yaklaşık 20 dakika sürer.

### Yeni sürüm yayınlamak

`main` dalında `project.godot` içindeki `config/version` değerini yükselt ve `docs/SURUM.md` notlarını yaz. Gerisini GitHub Actions yapar (`.github/workflows/build.yml`):

1. Bütün sürümleri derleyip taslak bir yayına yükler.
2. Oyunu gerçek bir Windows makinesinde kendini güncelletip sınar.
3. Sınav geçerse yayını açar. Kurulu oyunlar yeni sürümü bir sonraki açılışta bulur.

Telefonların güncellemeyi eski sürümün üzerine kurabilmesi için APK hep aynı anahtarla imzalanmalıdır. Anahtar, deponun gizli ayarlarında `ANDROID_KEYSTORE_B64` adıyla durur: base64 biçiminde bir keystore, takma adı `anka`, parolası `ankaprotokolu`. Ayar yoksa her sürüm geçici bir anahtarla imzalanır ve telefonda önce eski sürümü kaldırmak gerekir.

`derleme-onbellegi` adlı ön sürüm oyunculara göre değildir. İşlenmiş dokuları saklar, böylece değişmeyen dosyalar her sürümde aynı kalır ve güncellemeler küçük olur.

Testler (`dev/` klasöründe):

```bash
godot --headless --path . --fixed-fps 60 -- play fresh dev=story until=b14 side   # hikâyeyi baştan oynayan bot
godot --headless --path . --fixed-fps 60 -- play fresh dev=keys                   # her tuşu gerçek girdiyle dener
godot --headless --path . --fixed-fps 60 -- play fresh dev=sys touch              # fabrika, taret ve dokunmatik inşa
```

## Lisans

Kod ve bu proje için üretilen içerik MIT lisanslıdır. Hazır kaynaklar ve yapımcıları [CREDITS.md](CREDITS.md) içinde listelenir.
