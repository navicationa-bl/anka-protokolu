**Oyun artık kendini güncelliyor.** Bu sürümü bir kez elle kurman yeterli.

**Yenilikler**
- **Windows ve Linux:** Oyun açılışta yeni sürümü bulur, yalnızca değişen dosyaları indirir ve kendini kurar. Oynarken indirirse bir sonraki açılışta kurar. **Ayarlar → Kendiliğinden güncelle** ile kapatabilirsin.
- **Android:** Yeni sürüm çıkınca haber verir. **Güncelle** dediğinde indirir, sonra telefon kurulum için onay ister.
- **Güvenli kurulum:** İndirilen dosyalar kurulmadan önce doğrulanır. Bağlantı koparsa kaldığı yerden devam eder, bir şey ters giderse eski sürüm çalışmayı sürdürür.
- Farklı sürümdeki bir odaya katılmaya çalışırsan oyun güncellemeyi kendisi arar.

**Kurmadan önce**
- 2.0 kayıtların devam eder.
- 2.0 ve 2.1 oyuncuları birlikte oynayabilir. 1.x oyuncularının güncellemesi gerekir, 1.x kayıtları 2.x'te devam etmez.
- Android "uygulama yüklenmedi" derse önce eski sürümü kaldır. Bu, telefondaki kaydı siler.

| Dosya | Sistem | Kurulum |
|---|---|---|
| `AnkaProtokolu-Windows.zip` | Windows 10/11, 64 bit | Zip'i klasöre çıkar, `AnkaProtokolu.exe` dosyasını aç |
| `AnkaProtokolu-Android.apk` | Android 7+, 64 bit | Dosyayı telefona indir, aç ve "bilinmeyen kaynak" iznini ver |
| `AnkaProtokolu-Linux.zip` | Linux, 64 bit | Çıkar, `AnkaProtokolu.x86_64` dosyasını çalıştır |
| `AnkaProtokolu-Sunucu-Linux.zip` | Linux sunucu | İsteğe bağlı 7/24 sunucu. Oynamak için gerekmez |

Adı `guncelleme` ile başlayan ya da `.idx` ile biten dosyaları indirme, onları oyun kullanır.

Windows ilk açılışta "bilinmeyen yayıncı" uyarısı gösterebilir, çünkü oyun ücretli bir sertifikayla imzalı değil. **Ek bilgi → Yine de çalıştır** ile açılır. Oyunu `Program Files` gibi korumalı bir klasöre koyma, yoksa kendini güncelleyemez.
