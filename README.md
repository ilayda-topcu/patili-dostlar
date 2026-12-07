# Patİzi 🐾

**Evcil ve sokak hayvanları için bakım, sağlık ve beslenme takip uygulaması.**

Patİzi (eski adıyla *Patili Dostlar*), hayvan sahiplerinin ve sokak hayvanlarına bakım verenlerin; aşı, mama, kilo ve veteriner kayıtlarını tek yerden tutmasını, bunlardan **gerçek verilerle hesaplanan istatistikler** görmesini ve izin verirse mama/su hatırlatmaları almasını sağlayan bir Flutter mobil uygulamasıdır.

> Bu proje bir **<!-- Ders adı, ör. Girişimcilik -->** dersi kapsamında geliştirilmiş bir prototiptir. Uygulama tıbbi tavsiye vermez; endişe duyduğunuz durumlarda veterinerinize danışın.

<!-- Buraya uygulamanın ana ekranından bir ekran görüntüsü veya kısa bir GIF ekle:
![Patİzi](docs/screenshots/ana-sayfa.png)
-->

---

## İçindekiler

- [Neden Patİzi?](#neden-patİzi)
- [Özellikler](#özellikler)
- [Ekran görüntüleri](#ekran-görüntüleri)
- [İstatistik katmanı](#istatistik-katmanı)
- [Kullanılan teknolojiler](#kullanılan-teknolojiler)
- [Kurulum ve çalıştırma](#kurulum-ve-çalıştırma)
- [APK oluşturma](#apk-oluşturma)
- [Proje yapısı](#proje-yapısı)
- [Gizlilik](#gizlilik)
- [Bilinen sınırlamalar ve yol haritası](#bilinen-sınırlamalar-ve-yol-haritası)
- [Geliştirici](#geliştirici)

---

## Neden Patİzi?

Mevcut evcil hayvan uygulamalarının çoğu yalnızca **sahipli** hayvanlara odaklanır ve genellikle yabancı dilde, Türkiye'ye uygun olmayan içeriklerle gelir. Patİzi üç noktada farklılaşmayı hedefler:

1. **Türkçe ve yerel:** Tüm arayüz Türkçedir.
2. **Sahipli + sokak hayvanı:** Mahalledeki sokak kedi ve köpeklerinin beslenme, aşı ve kısırlaştırma durumu da takip edilebilir.
3. **Veriden anlam üretir:** Kayıt tutmakla kalmaz; kilo trendi, beslenme düzeni ve bakım skoru gibi değerleri girilen kayıtlardan hesaplar.

## Özellikler

| Özellik | Açıklama |
|---|---|
| 🐱 **Hayvan profilleri** | Birden fazla hayvan ekleme; ad, tür, cins, yaş ve fotoğraf |
| 🎨 **Kürk rengine göre tema** | Her hayvanın kürk rengine göre uygulamanın renkleri değişir |
| 💉 **Aşı takibi** | Planlanan ve yapılan aşılar, kalan gün ve geciken aşı uyarısı |
| 🍖 **Beslenme takibi** | Öğün, mama türü ve miktar kaydı; günlük özetler |
| ⚖️ **Kilo takibi** | Kilo kayıtları, grafik ve trend |
| 🩺 **Sağlık sekmesi** | Aşı, veteriner geçmişi, randevular, ilaç ve belge kayıtları |
| 🔥 **Seri ve bakım skoru** | Art arda bakım kaydı serisi ve kayıtlardan hesaplanan Bakım Düzeni Skoru |
| 🏠 **Sokak Dostları** | Sokak hayvanlarını kaydetme, "Besledim" ile son beslenmeyi işaretleme, kısırlık/aşı durumu |
| 🔔 **Hatırlatıcılar** | **İzinle** çalışan mama ve su saati bildirimleri (yerel bildirim) |
| 📊 **İstatistik sekmesi** | Gerçek kayıtlardan hesaplanan beslenme, kilo ve skor özetleri |

## Ekran görüntüleri

<!-- Ekran görüntülerini docs/screenshots/ klasörüne koyup yolları aşağıda güncelle. -->

| Ana Sayfa | Sağlık | İstatistik |
|:---:|:---:|:---:|
| ![Ana Sayfa](<img width="921" height="1815" alt="Anasayfa" src="https://github.com/user-attachments/assets/1e90512b-665e-4115-974f-178fc2e44284" />
) | ![Sağlık](<img width="921" height="1824" alt="Sağlık" src="https://github.com/user-attachments/assets/94b93467-7597-4977-a638-d7ac36e8c297" />
) | ![İstatistik](<img width="921" height="1807" alt="WhatsApp Image 2026-12-07 at 15 31 21 (2)" src="https://github.com/user-attachments/assets/00a8073f-11da-44d1-b407-929720365fa3" />
) |


| Sokak Dostları | Profil |
|:---:|:---:|:---:|
| ![Sokak Dostları](<img width="921" height="1798" alt="SokakDostları" src="https://github.com/user-attachments/assets/7d119f45-e205-4e74-9832-d2b51689eebc" />
) | ![Profil](<img width="921" height="1815" alt="Profil" src="https://github.com/user-attachments/assets/16c5d938-85cc-4989-acc1-c7ded1f54823" />
) |

## İstatistik katmanı

Uygulamadaki sayılar **sabit değil, kullanıcının girdiği kayıtlardan** hesaplanır.

**Bakım Düzeni Skoru (0-100)**, üç bileşenin ortalamasıdır:

- **Beslenme:** Son 7 günün kaçında en az bir öğün kaydı var (gün sayısı / 7 × 100)
- **Aşı:** Geciken aşısı olmayan kayıtların oranı (aşı kaydı varsa)
- **Kilo:** Son 30 gün içinde en az bir kilo ölçümü varsa 100, yoksa 0

**Seri:** Bugünden (kayıt yoksa dünden) geriye doğru art arda öğün kaydı olan gün sayısı. Skor kayıt düzenini ölçer, verilen mama miktarını ödüllendirmez.

**Kilo ve beslenme analizi** (hayvan detay sayfasında): ortalama, standart sapma, doğrusal regresyonla haftalık kilo trendi, günlük ortalama mama miktarı gibi özet istatistikler. Yeterli veri yoksa uygulama sonuç uydurmak yerine açıklayıcı mesaj gösterir.

<!-- Kodda başka analiz varsa (güven aralığı, korelasyon, aykırı değer işaretleme, 7 gün karşılaştırma vb.) buraya ekle. -->

> Bu değerler bilgilendirme amaçlıdır; tıbbi tanı veya tedavi önerisi değildir.

## Kullanılan teknolojiler

- **Flutter / Dart** (Material 3)
- **shared_preferences:** Verilerin cihazda yerel olarak saklanması (JSON)
- **flutter_local_notifications** ve **timezone:** İzinli, yerel mama/su hatırlatıcıları
- **image_picker:** Hayvan fotoğrafı ekleme <!-- projede kullanılmıyorsa bu satırı sil -->
- **flutter_launcher_icons:** Uygulama simgesi
- Geliştirme: Visual Studio Code, Android Studio (Android SDK), Git/GitHub

Android 16 (API 36) cihazda test edilmiştir. Bildirimler yalnızca Android'de çalışır.

## Kurulum ve çalıştırma

**Gereksinimler:** [Flutter SDK](https://docs.flutter.dev/get-started/install), Android SDK (Android Studio ile gelir), Android telefon (USB hata ayıklama açık) veya emülatör.

```bash
# 1) Projeyi indir
git clone https://github.com/KULLANICI_ADI/DEPO_ADI.git
cd DEPO_ADI

# 2) Paketleri yükle
flutter pub get

# 3) Ortamı kontrol et
flutter doctor

# 4) Bağlı cihazı gör ve çalıştır
flutter devices
flutter run
```

Kod değişikliklerini anında görmek için çalışırken terminalde **r** (hot reload) veya **R** (hot restart) tuşuna basın.

## APK oluşturma

```bash
flutter build apk --release
```

Oluşan dosya: `build/app/outputs/flutter-apk/app-release.apk`

Telefona kurmak için APK'yı cihaza kopyalayıp açın (bilinmeyen kaynaklardan yüklemeye izin vermeniz gerekebilir). Hazır APK, deponun **Releases** bölümünden de indirilebilir. <!-- Releases'e APK yüklediysen bağlantıyı ekle. -->

## Proje yapısı

```text
lib/
├── main.dart                  # Uygulama girişi, ana ekranlar, bakım özeti ve istatistik hesapları
├── notification_service.dart  # Yerel bildirim servisi ve hatırlatıcı ayarları
├── reminder_card.dart         # Mama/su hatırlatıcı kartı
├── street_friends.dart        # Sokak Dostları modeli, kaydı ve ekranı
├── selected_pet_card.dart     # Ana sayfadaki "Seçili dostun" kartı
└── services/
    └── health_storage_service.dart   # Sağlık kayıtlarının saklanması
test/                          # Birim ve widget testleri
assets/                        # Simge ve görseller
```

<!-- Dosya yapısı değiştiyse bu bölümü kendi klasörlerine göre güncelle. -->

## Gizlilik

- Tüm veriler **yalnızca kullanıcının telefonunda** saklanır; bir sunucuya gönderilmez.
- Bildirimler **kullanıcı izin verirse** ve yalnızca cihazda planlanır; izin verilmezse uygulama çalışmaya devam eder.
- Sokak Dostları kayıtlarında konum güvenliği için **tam adres yerine mahalle veya genel bölge** girilmesi önerilir.

## Bilinen sınırlamalar ve yol haritası

**Şu an:**
- Sağlık takvimi etkinlikleri, mama/su hatırlatıcılarındaki bildirim servisine henüz bağlı değildir.
- Bildirimler Android'in pil kısıtlamalarına bağlı olarak birkaç dakika gecikebilir.
- Zaman dilimi Türkiye (UTC+3) olarak sabittir.
- iOS sürümü test edilmemiştir.

**Planlananlar:**
- [ ] Sağlık takvimi hatırlatıcılarını bildirim servisine bağlama
- [ ] Veteriner kartı, ilaç ve parazit takibi, masraf takibi
- [ ] Hava durumuna göre değişen karşılama ve kedi ruh hali animasyonları
- [ ] Hayvan fotoğraflarıyla Sokak Dostları galerisi
- [ ] Veri yedekleme ve dışa aktarma
- [ ] Mağaza, topluluk ve veteriner iletişimi (iş planındaki gelecek aşamalar)

## Geliştirici

**İlayda TOPÇU**
<!-- Üniversite/bölüm ve iletişim istersen ekle. Kişisel bilgileri (telefon, kimlik vb.) ekleme. -->

---

*Patİzi, bu proje tıbbi tavsiye vermez.*
