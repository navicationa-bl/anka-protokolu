# ANKA PROTOKOLÜ

Bilgisayar ve Android için açık dünya aksiyon RPG. Tek başına ya da 16 kişiye kadar çevrimiçi oynanır. Tarayıcıda çalışmaz: indirip açtığın gerçek bir oyundur.

![Sekiz kahraman, gece Nova Galata](docs/img/kapak.jpg)

## İndir

**[Son sürüm](../../releases/latest)** sayfasından cihazına uygun dosyayı al.

| Sistem | Dosya | Nasıl açılır |
|---|---|---|
| Windows 10/11 | `AnkaProtokolu-Windows.zip` | Bir klasöre çıkar, `AnkaProtokolu.exe` dosyasını aç |
| Android 7+ | `AnkaProtokolu-Android.apk` | Telefona indir, aç, "bilinmeyen kaynak" iznini ver |
| Linux | `AnkaProtokolu-Linux.zip` | Çıkar, `AnkaProtokolu.x86_64` dosyasını çalıştır |

Windows "bilinmeyen yayıncı" uyarısı gösterirse **Ek bilgi → Yine de çalıştır** seçeneğini kullan.

**Öneri:** PC'de Vulkan destekli ve en az 4 GB bellekli bir ekran kartı, 8 GB RAM. Android'de Vulkan destekli, 6 GB RAM'li bir telefon. Oyun kaliteyi ilk açılışta cihaza göre seçer ve kare hızı düşerse çözünürlüğü kendisi ayarlar. Yine de kasarsa **Ayarlar → Grafik kalitesi** değerini düşür.

## Oyunda ne var

| | |
|---|---|
| ![Deniz'in yeteneği: Hatıra Kesiği](docs/img/dovus.jpg) | ![Deniz'in ultisi: Anka, Yeniden Doğuş](docs/img/ulti.jpg) |
| ![Şehirde sürüş](docs/img/surus.jpg) | ![Anka kanatlarıyla süzülme](docs/img/ucus.jpg) |
| ![Derin Yankı patronu](docs/img/patron.jpg) | ![Fabrika kurma](docs/img/fabrika.jpg) |
| ![Gümüş Saray](docs/img/saray.jpg) | ![Öte](docs/img/ote.jpg) |

Telefonda, en düşük grafik ayarında:

![Telefon arayüzü](docs/img/telefon.jpg)

- **Dünya:** 700'den fazla binasıyla Nova Galata, çöldeki Çorak Hat, Gümüş Saray adası ve göğünde tutulma yanan Öte. Trafik, yayalar, gece gündüz döngüsü ve yağmur var. Otomobil, minibüs ve otobüs kullanabilir, Anka kanatlarıyla süzülebilirsin.
- **Dövüş:** Sekiz kahramandan dördüyle ekip kurar, dövüşün ortasında aralarında geçiş yaparsın. Vuruşlar, yetenekler ve kaçış birbirini keser, havada da kombo yapılır. Son anda kaçınırsan zaman yavaşlar. Düşmanın dengesini kırarsan savunmasız kalır. Halkada komşu iki element altı farklı zincirleme tepki verir.
- **Fabrika:** Maden, konveyör, izabe fırını, pres, rafineri ve montaj hücrelerini elektrikle besleyip üretim hattı kurarsın. Direkler arasında teleferikle gezer, üssünü taretlerle baskınlara karşı savunursun.
- **Hikâye:** Beş bölümde 15 ana görev ve beş yan görev. Ayrıca saklı sandıklar ve anka tüyleri, sokak yarışı, kuryelik, dünya patronları ve kat kat zorlaşan Öte koşusu.
- **Çağrı sistemi:** Kahramanlar yalnızca oyun içinde kazanılan parayla açılır. Gerçek parayla satılan hiçbir şey yoktur.

## Arkadaşlarınla oyna

1. Biriniz oyunda **Menü → Çevrimiçi → Oda aç** seçer ve çıkan kodu paylaşır.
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
| Saldırı | Sol tık | X |
| Kaçınma, koşma | Shift veya sağ tık | B |
| Zıpla, havada tekrar: süzül | Boşluk | A |
| Yetenek / nihai | E / Q | Y / RB |
| Kahraman değiştir | 1-4 | Yön tuşları |
| İyileş / hedef kilitle | H / T veya orta tık | LB / sol çubuğa bas |
| Etkileşim, araca bin | F | Sağ çubuğa bas |
| İnşa kipi | B | |
| Harita / görev / çanta / ekip / çağrı | M / J / I / C / G | Harita: Back |
| Sohbet | Enter | |
| Menülerde imleç | Fare | Sol çubuk, tıklamak için A |

Telefonda ekrandaki çubuk ve düğmeler kullanılır.

## Geliştirme

Oyun [Godot 4.8](https://godotengine.org) ile yazıldı. Depoyu klonla, `project.godot` dosyasını Godot 4.8 ile aç. İlk açılışta varlıkların içe aktarılması birkaç dakika sürer ve yaklaşık 4 GB yer kaplar.

`v` ile başlayan bir etiket gönderildiğinde GitHub Actions bütün sürümleri derleyip yayın sayfasına ekler (`.github/workflows/build.yml`). Android güncellemelerinin eski sürümün üzerine kurulabilmesi için depoya `ANDROID_KEYSTORE_B64`, `ANDROID_KEYSTORE_USER` ve `ANDROID_KEYSTORE_PASS` gizli değerlerini ekle. Bunlar yoksa her derleme yeni bir anahtarla imzalanır ve güncelleme için eski sürümü kaldırmak gerekir.

Hikâyeyi baştan sona oynayan test botu:

```bash
godot --headless --path . res://scenes/main.tscn -- bot fresh play ts=6
```

## Lisans

Kod ve bu proje için üretilen içerik MIT lisanslıdır. Hazır kaynaklar ve yapımcıları [CREDITS.md](CREDITS.md) içinde listelenir.
