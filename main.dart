import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const PatiliDostlarApp());
}

// ---------------------------------------------------------
// KÜRK RENGİ TEMA MODELİ
// ---------------------------------------------------------

/// Bir hayvanın kürk rengine karşılık gelen renk paletini ve
/// açık/beyaz renkler için okunabilirlik renklerini tanımlar.
class FurColorTheme {
  final String name;
  final Color primary;
  final Color dark;
  final Color light;
  final Color swatch;
  final bool isLight;
  final List<Color>? patternColors;

  const FurColorTheme({
    required this.name,
    required this.primary,
    required this.dark,
    required this.light,
    required this.swatch,
    this.isLight = false,
    this.patternColors,
  });

  /// Ana renk veya AppBar degradesi üzerindeki metin/ikon rengi.
  Color get textOnPrimary => isLight ? dark : Colors.white;

  /// Açık tonlu kart ve etiketlerin üzerindeki metin rengi.
  Color get textOnLight => dark;

  /// Beyaz kart yüzeyi üzerindeki simge, grafik ve vurgu rengi.
  Color get accentForSurface => isLight ? dark : primary;

  /// Detay sayfası AppBar için degrade renk listesi.
  List<Color> get appBarGradient =>
      isLight ? [light, primary] : [dark, primary];

  /// Eski kayıtlar veya kürk rengi boş olan kayıtlar için varsayılan yeşil-turkuaz tema.
  static const FurColorTheme defaultTheme = FurColorTheme(
    name: 'Varsayılan',
    primary: Color(0xFF2A9D8F),
    dark: Color(0xFF1A665D),
    light: Color(0xFFE0F2EF),
    swatch: Color(0xFF2A9D8F),
  );

  /// Hayvan eklerken seçilebilen 7 kürk rengi seçeneği.
  static const List<FurColorTheme> options = [
    FurColorTheme(
      name: 'Sarman (turuncu)',
      primary: Color(0xFFE07B39),
      dark: Color(0xFF9E4710),
      light: Color(0xFFFCE7D6),
      swatch: Color(0xFFE88642),
    ),
    FurColorTheme(
      name: 'Siyah',
      primary: Color(0xFF3E3A47),
      dark: Color(0xFF1E1B24),
      light: Color(0xFFE8E6EE),
      swatch: Color(0xFF2B2832),
    ),
    FurColorTheme(
      name: 'Beyaz',
      primary: Color(0xFFD5E0E8),
      dark: Color(0xFF334E5E),
      light: Color(0xFFF2F6F9),
      swatch: Color(0xFFFAFBFD),
      isLight: true,
    ),
    FurColorTheme(
      name: 'Gri',
      primary: Color(0xFF6B7B8C),
      dark: Color(0xFF3D4A57),
      light: Color(0xFFE7ECF0),
      swatch: Color(0xFF7D8C9C),
    ),
    FurColorTheme(
      name: 'Tekir (kahverengi)',
      primary: Color(0xFF8C6239),
      dark: Color(0xFF56381B),
      light: Color(0xFFF0E4D7),
      swatch: Color(0xFF8C6239),
    ),
    FurColorTheme(
      name: 'Üç renk (kaplan)',
      primary: Color(0xFFC96B3B),
      dark: Color(0xFF6E351A),
      light: Color(0xFFF7E5D8),
      swatch: Color(0xFFC96B3B),
      patternColors: [Color(0xFFE88642), Color(0xFF2B2832), Color(0xFFFAFBFD)],
    ),
    FurColorTheme(
      name: 'Krem',
      primary: Color(0xFFE8CFA8),
      dark: Color(0xFF6B4E23),
      light: Color(0xFFFAF1E2),
      swatch: Color(0xFFF3DEC0),
      isLight: true,
    ),
  ];

  /// Verilen kürk rengi metnine göre uygun temayı döndürür.
  /// Null, boş veya tanımsız değerlerde varsayılan yeşil-turkuaz temayı verir.
  static FurColorTheme fromName(String? furColor) {
    if (furColor == null || furColor.trim().isEmpty) {
      return defaultTheme;
    }

    final normalized = furColor.trim().toLowerCase();

    if (normalized.contains('sarman') || normalized.contains('turuncu')) {
      return options[0];
    }
    if (normalized.contains('siyah')) {
      return options[1];
    }
    if (normalized.contains('beyaz')) {
      return options[2];
    }
    if (normalized.contains('gri')) {
      return options[3];
    }
    if (normalized.contains('tekir') || normalized.contains('kahverengi')) {
      return options[4];
    }
    if (normalized.contains('üç renk') ||
        normalized.contains('uc renk') ||
        normalized.contains('kaplan')) {
      return options[5];
    }
    if (normalized.contains('krem')) {
      return options[6];
    }

    return defaultTheme;
  }
}

// ---------------------------------------------------------
// HAYVAN MODELİ & KALICI DEPOLAMA (SHARED PREFERENCES + JSON)
// ---------------------------------------------------------

/// Türkçe isimlendirme uyumluluğu için Pet modeline takma ad.
typedef Hayvan = Pet;

class Pet {
  final String id;
  final String name;
  final String type;
  final String breed;
  final String? furColor;
  final int age;

  // Yeni alanlar: eski JSON kayıtları için tamamı güvenli varsayılan değerlere sahiptir.
  final bool isStreetPet;
  final String? location;
  final String? feedingNote;
  final String? careNote;
  final String? galleryImagePath;

  Pet({
    String? id,
    required this.name,
    required this.type,
    required this.breed,
    required this.furColor,
    required this.age,
    this.isStreetPet = false,
    this.location,
    this.feedingNote,
    this.careNote,
    this.galleryImagePath,
  }) : id = id ?? '${name.toLowerCase()}_$age';

  /// Eski kayıtları bozmadan yeni alanları güvenli varsayılanlarla okur.
  factory Pet.fromJson(Map<String, dynamic> json) {
    final dynamic rawFurColor = json['furColor'] ?? json['kurkRengi'];
    final String? parsedFurColor =
        rawFurColor is String && rawFurColor.trim().isNotEmpty
        ? rawFurColor.trim()
        : null;

    final dynamic rawAge = json['age'] ?? json['yas'];
    final int parsedAge = rawAge is int
        ? rawAge
        : int.tryParse(rawAge?.toString() ?? '') ?? 1;

    return Pet(
      id: (json['id'] as String?)?.trim().isNotEmpty == true
          ? json['id'] as String
          : null,
      name: (json['name'] ?? json['ad'] ?? 'Patili Dost').toString(),
      type: (json['type'] ?? json['tur'] ?? 'Kedi').toString(),
      breed: (json['breed'] ?? json['cins'] ?? 'Melez').toString(),
      furColor: parsedFurColor,
      age: parsedAge,
      isStreetPet:
          json['isStreetPet'] == true ||
          json['sahipsiz'] == true ||
          json['isOwned'] == false,
      location: _nullableString(json['location'] ?? json['konum']),
      feedingNote: _nullableString(json['feedingNote'] ?? json['beslemeNotu']),
      careNote: _nullableString(json['careNote'] ?? json['bakimNotu']),
      galleryImagePath: _nullableString(
        json['galleryImagePath'] ?? json['gorselYolu'],
      ),
    );
  }

  static String? _nullableString(dynamic value) {
    if (value == null) return null;
    final text = value.toString().trim();
    return text.isEmpty ? null : text;
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'type': type,
      'breed': breed,
      'furColor': furColor,
      'age': age,
      'isStreetPet': isStreetPet,
      'location': location,
      'feedingNote': feedingNote,
      'careNote': careNote,
      'galleryImagePath': galleryImagePath,
    };
  }

  FurColorTheme get colorTheme => FurColorTheme.fromName(furColor);

  String get furColorDisplay => (furColor == null || furColor!.trim().isEmpty)
      ? 'Belirtilmedi'
      : furColor!;

  String get ownershipLabel => isStreetPet ? 'Sokak Dostu' : 'Sahipli';

  String get emoji {
    switch (type) {
      case 'Kedi':
        return '🐱';
      case 'Köpek':
        return '🐶';
      case 'Kuş':
        return '🐦';
      case 'Tavşan':
        return '🐰';
      default:
        return '🐾';
    }
  }
}

/// Hayvan listesini ve seçili hayvan indeksini SharedPreferences içinde JSON olarak saklar.
class PetStorage {
  static const String _petsKey = 'patili_dostlar_pets_v1';
  static const String _selectedPetIndexKey = 'patili_dostlar_selected_pet_v1';

  static List<Pet> defaultPets() {
    return [
      Pet(
        id: 'default-luna',
        name: 'Luna',
        type: 'Kedi',
        breed: 'Tekir',
        furColor: 'Sarman (turuncu)',
        age: 2,
      ),
    ];
  }

  static Future<List<Pet>> loadPets() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_petsKey);
    if (raw == null || raw.trim().isEmpty) {
      final defaults = defaultPets();
      await savePets(defaults);
      return defaults;
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        final loaded = decoded
            .whereType<Map>()
            .map((item) => Pet.fromJson(Map<String, dynamic>.from(item)))
            .toList();
        if (loaded.isNotEmpty) {
          return loaded;
        }
      }
    } catch (_) {
      // Bozuk JSON varsa uygulamayı çökertmeden varsayılan kayda dön.
    }

    return defaultPets();
  }

  static Future<void> savePets(List<Pet> pets) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(pets.map((p) => p.toJson()).toList());
    await prefs.setString(_petsKey, encoded);
  }

  static Future<int> loadSelectedIndex() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_selectedPetIndexKey) ?? 0;
  }

  static Future<void> saveSelectedIndex(int index) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_selectedPetIndexKey, index);
  }
}

// ---------------------------------------------------------
// BAKIM KAYIT MODELLERİ (AŞI, YEMEK, KİLO) & DEPOLAMA
// ---------------------------------------------------------

/// Hayvanın aşı/veteriner randevu kaydını tutar.
class AsiKaydi {
  final String id;
  final String asiAdi;
  final DateTime planlananTarih;
  final DateTime? yapilanTarih;
  final String not;

  const AsiKaydi({
    required this.id,
    required this.asiAdi,
    required this.planlananTarih,
    this.yapilanTarih,
    this.not = '',
  });

  factory AsiKaydi.fromJson(Map<String, dynamic> json) {
    return AsiKaydi(
      id: (json['id'] ?? '').toString(),
      asiAdi: (json['asiAdi'] ?? 'Aşı').toString(),
      planlananTarih:
          DateTime.tryParse((json['planlananTarih'] ?? '').toString()) ??
          DateTime.now(),
      yapilanTarih: json['yapilanTarih'] != null
          ? DateTime.tryParse(json['yapilanTarih'].toString())
          : null,
      not: (json['not'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'asiAdi': asiAdi,
      'planlananTarih': planlananTarih.toIso8601String(),
      'yapilanTarih': yapilanTarih?.toIso8601String(),
      'not': not,
    };
  }

  AsiKaydi copyWith({DateTime? yapilanTarih, bool clearYapilanTarih = false}) {
    return AsiKaydi(
      id: id,
      asiAdi: asiAdi,
      planlananTarih: planlananTarih,
      yapilanTarih: clearYapilanTarih
          ? null
          : (yapilanTarih ?? this.yapilanTarih),
      not: not,
    );
  }
}

/// Hayvanın öğün/mama tüketim kaydını (gram cinsinden) tutar.
class YemekKaydi {
  final String id;
  final DateTime tarih;
  final String ogun;
  final String mamaAdi;
  final double miktarGram;

  const YemekKaydi({
    required this.id,
    required this.tarih,
    required this.ogun,
    required this.mamaAdi,
    required this.miktarGram,
  });

  factory YemekKaydi.fromJson(Map<String, dynamic> json) {
    final rawGram = json['miktarGram'];
    final gram = rawGram is num
        ? rawGram.toDouble()
        : double.tryParse(rawGram?.toString() ?? '') ?? 0.0;
    return YemekKaydi(
      id: (json['id'] ?? '').toString(),
      tarih:
          DateTime.tryParse((json['tarih'] ?? '').toString()) ?? DateTime.now(),
      ogun: (json['ogun'] ?? 'Öğün').toString(),
      mamaAdi: (json['mamaAdi'] ?? 'Kuru Mama').toString(),
      miktarGram: gram,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'tarih': tarih.toIso8601String(),
      'ogun': ogun,
      'mamaAdi': mamaAdi,
      'miktarGram': miktarGram,
    };
  }
}

/// Hayvanın kilo ölçüm kaydını (kg cinsinden) tutar.
class KiloKaydi {
  final String id;
  final DateTime tarih;
  final double kiloKg;

  const KiloKaydi({
    required this.id,
    required this.tarih,
    required this.kiloKg,
  });

  factory KiloKaydi.fromJson(Map<String, dynamic> json) {
    final rawKg = json['kiloKg'];
    final kg = rawKg is num
        ? rawKg.toDouble()
        : double.tryParse(rawKg?.toString() ?? '') ?? 0.0;
    return KiloKaydi(
      id: (json['id'] ?? '').toString(),
      tarih:
          DateTime.tryParse((json['tarih'] ?? '').toString()) ?? DateTime.now(),
      kiloKg: kg,
    );
  }

  Map<String, dynamic> toJson() {
    return {'id': id, 'tarih': tarih.toIso8601String(), 'kiloKg': kiloKg};
  }
}

/// Veteriner kontrolü veya genel bakım planı.
/// Ayrı bir liste olarak tutulur; eski bakım JSON'larında alan yoksa [] kullanılır.
class KontrolKaydi {
  final String id;
  final String baslik;
  final DateTime planlananTarih;
  final String tur;
  final String not;

  const KontrolKaydi({
    required this.id,
    required this.baslik,
    required this.planlananTarih,
    this.tur = 'Veteriner',
    this.not = '',
  });

  factory KontrolKaydi.fromJson(Map<String, dynamic> json) {
    return KontrolKaydi(
      id: (json['id'] ?? '').toString(),
      baslik: (json['baslik'] ?? json['title'] ?? 'Kontrol').toString(),
      planlananTarih:
          DateTime.tryParse((json['planlananTarih'] ?? '').toString()) ??
          DateTime.now(),
      tur: (json['tur'] ?? 'Veteriner').toString(),
      not: (json['not'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'baslik': baslik,
    'planlananTarih': planlananTarih.toIso8601String(),
    'tur': tur,
    'not': not,
  };
}

/// Bir hayvana ait aşı, yemek, kilo, veteriner ve bakım kayıtlarını bir arada tutar.
/// Mevcut Pet/Hayvan JSON yapısını bozmamak için ayrı anahtar altında saklanır.
class PetCareData {
  final List<AsiKaydi> asilar;
  final List<YemekKaydi> yemekler;
  final List<KiloKaydi> kilolar;
  final List<KontrolKaydi> kontroller;

  const PetCareData({
    required this.asilar,
    required this.yemekler,
    required this.kilolar,
    this.kontroller = const [],
  });

  factory PetCareData.empty() =>
      const PetCareData(asilar: [], yemekler: [], kilolar: [], kontroller: []);

  factory PetCareData.fromJson(Map<String, dynamic> json) {
    final rawAsilar = json['asilar'];
    final rawYemekler = json['yemekler'];
    final rawKilolar = json['kilolar'];
    final rawKontroller = json['kontroller'];

    return PetCareData(
      asilar: rawAsilar is List
          ? rawAsilar
                .whereType<Map>()
                .map((e) => AsiKaydi.fromJson(Map<String, dynamic>.from(e)))
                .toList()
          : [],
      yemekler: rawYemekler is List
          ? rawYemekler
                .whereType<Map>()
                .map((e) => YemekKaydi.fromJson(Map<String, dynamic>.from(e)))
                .toList()
          : [],
      kilolar: rawKilolar is List
          ? rawKilolar
                .whereType<Map>()
                .map((e) => KiloKaydi.fromJson(Map<String, dynamic>.from(e)))
                .toList()
          : [],
      kontroller: rawKontroller is List
          ? rawKontroller
                .whereType<Map>()
                .map((e) => KontrolKaydi.fromJson(Map<String, dynamic>.from(e)))
                .toList()
          : [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'asilar': asilar.map((e) => e.toJson()).toList(),
      'yemekler': yemekler.map((e) => e.toJson()).toList(),
      'kilolar': kilolar.map((e) => e.toJson()).toList(),
      'kontroller': kontroller.map((e) => e.toJson()).toList(),
    };
  }

  PetCareData copyWith({
    List<AsiKaydi>? asilar,
    List<YemekKaydi>? yemekler,
    List<KiloKaydi>? kilolar,
    List<KontrolKaydi>? kontroller,
  }) {
    return PetCareData(
      asilar: asilar ?? this.asilar,
      yemekler: yemekler ?? this.yemekler,
      kilolar: kilolar ?? this.kilolar,
      kontroller: kontroller ?? this.kontroller,
    );
  }
}

/// Hayvana özel bakım kayıtlarını (Aşı, Yemek, Kilo) SharedPreferences'ta saklar.
class PetCareStorage {
  static const String _carePrefix = 'patili_dostlar_care_v1_';

  static DateTime _dayOffset(DateTime base, int days) {
    final midnight = DateTime(base.year, base.month, base.day);
    return midnight.add(Duration(days: days));
  }

  /// Varsayılan "Luna" kaydı için 6 haftalık örnek bakım verisi üretir.
  static PetCareData defaultCareForLuna() {
    final today = DateTime.now();
    final kilolar = [
      KiloKaydi(id: 'k1', tarih: _dayOffset(today, -38), kiloKg: 4.05),
      KiloKaydi(id: 'k2', tarih: _dayOffset(today, -31), kiloKg: 4.12),
      KiloKaydi(id: 'k3', tarih: _dayOffset(today, -24), kiloKg: 4.18),
      KiloKaydi(id: 'k4', tarih: _dayOffset(today, -17), kiloKg: 4.24),
      KiloKaydi(id: 'k5', tarih: _dayOffset(today, -10), kiloKg: 4.30),
      KiloKaydi(id: 'k6', tarih: _dayOffset(today, -4), kiloKg: 4.36),
      KiloKaydi(id: 'k7', tarih: _dayOffset(today, -1), kiloKg: 4.40),
    ];

    final yemekler = <YemekKaydi>[
      // 6, 5, 4 ve 3 hafta önceki haftalık örnek öğünler (korelasyon eşleşmesi için)
      YemekKaydi(
        id: 'y_w6_1',
        tarih: _dayOffset(today, -38),
        ogun: 'Sabah',
        mamaAdi: 'Somunlu Kuru Mama',
        miktarGram: 50,
      ),
      YemekKaydi(
        id: 'y_w6_2',
        tarih: _dayOffset(today, -38),
        ogun: 'Akşam',
        mamaAdi: 'Somunlu Kuru Mama',
        miktarGram: 45,
      ),
      YemekKaydi(
        id: 'y_w5_1',
        tarih: _dayOffset(today, -31),
        ogun: 'Sabah',
        mamaAdi: 'Somunlu Kuru Mama',
        miktarGram: 50,
      ),
      YemekKaydi(
        id: 'y_w5_2',
        tarih: _dayOffset(today, -31),
        ogun: 'Akşam',
        mamaAdi: 'Somunlu Kuru Mama',
        miktarGram: 50,
      ),
      YemekKaydi(
        id: 'y_w4_1',
        tarih: _dayOffset(today, -24),
        ogun: 'Sabah',
        mamaAdi: 'Somunlu Kuru Mama',
        miktarGram: 55,
      ),
      YemekKaydi(
        id: 'y_w4_2',
        tarih: _dayOffset(today, -24),
        ogun: 'Akşam',
        mamaAdi: 'Somunlu Kuru Mama',
        miktarGram: 50,
      ),
      YemekKaydi(
        id: 'y_w3_1',
        tarih: _dayOffset(today, -17),
        ogun: 'Sabah',
        mamaAdi: 'Somunlu Kuru Mama',
        miktarGram: 55,
      ),
      YemekKaydi(
        id: 'y_w3_2',
        tarih: _dayOffset(today, -17),
        ogun: 'Akşam',
        mamaAdi: 'Somunlu Kuru Mama',
        miktarGram: 53,
      ),
    ];

    // Önceki 7 gün (-13..-7) ve Son 7 gün (-6..0) günlük öğünler
    const prevWeekTotals = [106.0, 110.0, 108.0, 112.0, 110.0, 114.0, 110.0];
    for (int i = 0; i < prevWeekTotals.length; i++) {
      final day = _dayOffset(today, -13 + i);
      final morning = (prevWeekTotals[i] / 2).roundToDouble();
      final evening = prevWeekTotals[i] - morning;
      yemekler.add(
        YemekKaydi(
          id: 'y_p_${i}_a',
          tarih: day,
          ogun: 'Sabah',
          mamaAdi: 'Somunlu Kuru Mama',
          miktarGram: morning,
        ),
      );
      yemekler.add(
        YemekKaydi(
          id: 'y_p_${i}_b',
          tarih: day,
          ogun: 'Akşam',
          mamaAdi: 'Somunlu Kuru Mama',
          miktarGram: evening,
        ),
      );
    }

    const lastWeekTotals = [118.0, 120.0, 122.0, 118.0, 124.0, 120.0, 122.0];
    for (int i = 0; i < lastWeekTotals.length; i++) {
      final day = _dayOffset(today, -6 + i);
      final morning = (lastWeekTotals[i] / 2).roundToDouble();
      final evening = lastWeekTotals[i] - morning;
      yemekler.add(
        YemekKaydi(
          id: 'y_l_${i}_a',
          tarih: day,
          ogun: 'Sabah',
          mamaAdi: 'Somunlu Kuru Mama',
          miktarGram: morning,
        ),
      );
      yemekler.add(
        YemekKaydi(
          id: 'y_l_${i}_b',
          tarih: day,
          ogun: 'Akşam',
          mamaAdi: 'Somunlu Kuru Mama',
          miktarGram: evening,
        ),
      );
    }

    final asilar = [
      AsiKaydi(
        id: 'a1',
        asiAdi: 'Karma Aşı',
        planlananTarih: _dayOffset(today, -60),
        yapilanTarih: _dayOffset(today, -60),
        not: 'Yıllık tekrar tamamlandı.',
      ),
      AsiKaydi(
        id: 'a2',
        asiAdi: 'İç/Dış Parazit',
        planlananTarih: _dayOffset(today, -25),
        yapilanTarih: _dayOffset(today, -21),
        not: '4 gün gecikmeli uygulandı.',
      ),
      AsiKaydi(
        id: 'a3',
        asiAdi: 'Kuduz Aşısı',
        planlananTarih: _dayOffset(today, 18),
        not: 'Veteriner randevusu planlı.',
      ),
      AsiKaydi(
        id: 'a4',
        asiAdi: 'Lösemi Aşısı',
        planlananTarih: _dayOffset(today, 42),
        not: 'Hatırlatma takviminde.',
      ),
    ];

    return PetCareData(asilar: asilar, yemekler: yemekler, kilolar: kilolar);
  }

  static Future<PetCareData> loadForPet(String petId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('$_carePrefix$petId');
    if (raw == null || raw.trim().isEmpty) {
      if (petId == 'default-luna') {
        final seeded = defaultCareForLuna();
        await saveForPet(petId, seeded);
        return seeded;
      }
      return PetCareData.empty();
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return PetCareData.fromJson(Map<String, dynamic>.from(decoded));
      }
    } catch (_) {
      // Bozuk bakım verisi varsa uygulamayı çökertmeden boş veri döndür.
    }
    return PetCareData.empty();
  }

  static Future<void> saveForPet(String petId, PetCareData data) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('$_carePrefix$petId', jsonEncode(data.toJson()));
  }
}

// ---------------------------------------------------------
// İSTATİSTİK HESAPLAMA SINIFI (dart:math ile saf hesaplamalar)
// ---------------------------------------------------------

/// Tüm istatistik sonuçlarında gösterilen zorunlu tıbbi uyarı notu.
const String kTibbiUyariNotu =
    'Bu değerler bilgilendirme amaçlıdır, tıbbi tavsiye yerine geçmez; endişeniz varsa veterinerinize danışın.';

/// Kilo analizinin sayısal sonuçlarını ve grafik/uyarı verilerini taşır.
class KiloAnalizSonucu {
  final List<KiloKaydi> siraliKayitlar;
  final double? ortalama;
  final double? ortanca;
  final double? standartSapma;
  final double? enKucuk;
  final double? enBuyuk;

  /// Basit doğrusal regresyondan elde edilen haftalık eğim (kg/hafta).
  final double? haftalikEgim;
  final String? trendYorumu;
  final String? trendMesaji;

  /// Son 3 ölçümün hareketli ortalaması (ilk 2 ölçüm için null).
  final List<double?> hareketliOrtalama;

  /// Z-skoru |z| > 2 olan ölçümlerin indeksleri ve z-skorları.
  final Map<int, double> aykiriZSkorlari;

  /// Ortalama kilo için %95 güven aralığı alt ve üst sınırları (en az 5 kayıt varsa).
  final double? guvenAlt;
  final double? guvenUst;
  final double? kullanilanTDegeri;
  final String? guvenAraligiMesaji;

  final String? yetersizVeriMesaji;

  const KiloAnalizSonucu({
    required this.siraliKayitlar,
    this.ortalama,
    this.ortanca,
    this.standartSapma,
    this.enKucuk,
    this.enBuyuk,
    this.haftalikEgim,
    this.trendYorumu,
    this.trendMesaji,
    required this.hareketliOrtalama,
    required this.aykiriZSkorlari,
    this.guvenAlt,
    this.guvenUst,
    this.kullanilanTDegeri,
    this.guvenAraligiMesaji,
    this.yetersizVeriMesaji,
  });

  bool get veriVar => siraliKayitlar.isNotEmpty;
}

/// Beslenme analizinin sonuçlarını taşır.
class BeslenmeAnalizSonucu {
  final int toplamGunSayisi;
  final double? gunlukOrtalamaGram;
  final double? gunlukStandartSapma;

  final double? son7GunOrtalama;
  final double? onceki7GunOrtalama;
  final double? yuzdeDegisim;
  final String? karsilastirmaMesaji;

  final int eslesenHaftaSayisi;
  final double? pearsonKorelasyon;
  final String? korelasyonYorumu;
  final String? korelasyonMesaji;

  final String? yetersizVeriMesaji;

  const BeslenmeAnalizSonucu({
    required this.toplamGunSayisi,
    this.gunlukOrtalamaGram,
    this.gunlukStandartSapma,
    this.son7GunOrtalama,
    this.onceki7GunOrtalama,
    this.yuzdeDegisim,
    this.karsilastirmaMesaji,
    required this.eslesenHaftaSayisi,
    this.pearsonKorelasyon,
    this.korelasyonYorumu,
    this.korelasyonMesaji,
    this.yetersizVeriMesaji,
  });

  bool get veriVar => toplamGunSayisi > 0;
}

/// Aşı ve veteriner takvimi analizinin sonuçlarını taşır.
class AsiAnalizSonucu {
  final int toplamAsiSayisi;
  final int gecikenAsiSayisi;
  final double? gecikenOranYuzde;
  final int yaklasanAsiSayisi;
  final double? ortalamaKalanGun;
  final int? enYakinKalanGun;
  final String? yetersizVeriMesaji;
  final String? yaklasanMesaji;

  const AsiAnalizSonucu({
    required this.toplamAsiSayisi,
    required this.gecikenAsiSayisi,
    this.gecikenOranYuzde,
    required this.yaklasanAsiSayisi,
    this.ortalamaKalanGun,
    this.enYakinKalanGun,
    this.yetersizVeriMesaji,
    this.yaklasanMesaji,
  });

  bool get veriVar => toplamAsiSayisi > 0;
}

/// Kilo, beslenme ve aşı istatistiklerini `dart:math` kullanarak hesaplayan sınıf.
class Istatistik {
  const Istatistik._();

  /// Verilen sayı listesinin aritmetik ortalamasını hesaplar.
  /// Formül: x̄ = (Σ x_i) / n
  static double ortalama(List<double> degerler) {
    if (degerler.isEmpty) return 0.0;
    double toplam = 0.0;
    for (final v in degerler) {
      toplam += v;
    }
    return toplam / degerler.length;
  }

  /// Verilen sayı listesinin ortanca (medyan) değerini hesaplar.
  /// Sıralı dizide n tek ise ortadaki eleman, çift ise ortadaki iki elemanın ortalaması alınır.
  static double ortanca(List<double> degerler) {
    if (degerler.isEmpty) return 0.0;
    final sirali = List<double>.from(degerler)..sort();
    final n = sirali.length;
    if (n.isOdd) {
      return sirali[n ~/ 2];
    }
    return (sirali[n ~/ 2 - 1] + sirali[n ~/ 2]) / 2.0;
  }

  /// Örneklem standart sapmasını hesaplar (Bessel düzeltmesi: n - 1 paydası).
  /// Formül: s = √[ Σ(x_i - x̄)² / (n - 1) ]
  /// n < 2 ise dağılım hesaplanamayacağı için 0.0 döndürür.
  static double standartSapma(List<double> degerler) {
    final n = degerler.length;
    if (n < 2) return 0.0;
    final ort = ortalama(degerler);
    double karelerToplami = 0.0;
    for (final v in degerler) {
      final fark = v - ort;
      karelerToplami += fark * fark;
    }
    return math.sqrt(karelerToplami / (n - 1));
  }

  /// Küçük örneklemler için %95 çift kuyruklu Student t kritik değer tablosu.
  /// Serbestlik derecesi df = n - 1 için yaklaşık t_(0.025, df) değerini verir;
  /// df > 30 olduğunda normal dağılım yaklaşımı olan 1.96 değerini döndürür.
  static double tKritikDegeri95(int serbestlikDerecesi) {
    const tablo = <int, double>{
      1: 12.706,
      2: 4.303,
      3: 3.182,
      4: 2.776,
      5: 2.571,
      6: 2.447,
      7: 2.365,
      8: 2.306,
      9: 2.262,
      10: 2.228,
      11: 2.201,
      12: 2.179,
      13: 2.160,
      14: 2.145,
      15: 2.131,
      16: 2.120,
      17: 2.110,
      18: 2.101,
      19: 2.093,
      20: 2.086,
      21: 2.080,
      22: 2.074,
      23: 2.069,
      24: 2.064,
      25: 2.060,
      26: 2.056,
      27: 2.052,
      28: 2.048,
      29: 2.045,
      30: 2.042,
    };
    if (serbestlikDerecesi <= 0) return 1.96;
    if (serbestlikDerecesi > 30) return 1.96;
    return tablo[serbestlikDerecesi] ?? 1.96;
  }

  /// Kilo kayıtları üzerinde tüm tanımlayıcı istatistikleri, regresyon trendini,
  /// 3 ölçümlü hareketli ortalamayı, z-skoru aykırı değerlerini ve %95 güven aralığını hesaplar.
  static KiloAnalizSonucu kiloAnalizi(List<KiloKaydi> kayitlar) {
    if (kayitlar.isEmpty) {
      return const KiloAnalizSonucu(
        siraliKayitlar: [],
        hareketliOrtalama: [],
        aykiriZSkorlari: {},
        yetersizVeriMesaji: 'Henüz kilo kaydı bulunmuyor. Analiz için "Kilo" sekmesinden ölçüm ekleyin.',
      );
    }

    // Ölçümleri kronolojik sıraya diz (eskiden yeniye).
    final sirali = List<KiloKaydi>.from(kayitlar)
      ..sort((a, b) => a.tarih.compareTo(b.tarih));

    final kilolar = sirali.map((k) => k.kiloKg).toList();
    final n = kilolar.length;
    final ort = ortalama(kilolar);
    final med = ortanca(kilolar);
    final sd = standartSapma(kilolar);
    final minVal = kilolar.reduce(math.min);
    final maxVal = kilolar.reduce(math.max);

    // 1) Hareketli ortalama (son 3 ölçüm):
    // i >= 2 için MA_i = (y_i + y_(i-1) + y_(i-2)) / 3
    final maList = List<double?>.filled(n, null);
    for (int i = 2; i < n; i++) {
      maList[i] = (kilolar[i] + kilolar[i - 1] + kilolar[i - 2]) / 3.0;
    }

    // 2) Aykırı değer tespiti (z-skoru |z| > 2):
    // Formül: z_i = (x_i - x̄) / s
    final aykirilar = <int, double>{};
    if (n >= 3 && sd > 1e-9) {
      for (int i = 0; i < n; i++) {
        final z = (kilolar[i] - ort) / sd;
        if (z.abs() > 2.0) {
          aykirilar[i] = z;
        }
      }
    }

    // 3) Basit doğrusal regresyon ile trend analizi (x = ilk günden geçen gün sayısı, y = kg):
    // Eğim formülü: b = Σ((x_i - x̄)(y_i - ȳ)) / Σ((x_i - x̄)²)
    // Haftalık değişim = b * 7
    double? haftalikEgim;
    String? trendYorumu;
    String? trendMesaji;
    if (n < 2) {
      trendMesaji = 'Trend analizi için en az 2 kilo ölçümü gerekir.';
    } else {
      final ilkTarih = sirali.first.tarih;
      final gunler = sirali
          .map((k) => k.tarih.difference(ilkTarih).inMinutes / 1440.0)
          .toList();
      final gunOrt = ortalama(gunler);

      double pay = 0.0;
      double payda = 0.0;
      for (int i = 0; i < n; i++) {
        final dx = gunler[i] - gunOrt;
        final dy = kilolar[i] - ort;
        pay += dx * dy;
        payda += dx * dx;
      }

      if (payda <= 1e-9) {
        trendMesaji = 'Tüm ölçümler aynı günde yapıldığı için haftalık trend hesaplanamadı.';
      } else {
        final gunlukEgim = pay / payda;
        haftalikEgim = gunlukEgim * 7.0;
        if (haftalikEgim.abs() < 0.03) {
          trendYorumu = 'sabit';
        } else if (haftalikEgim > 0) {
          trendYorumu = 'artış';
        } else {
          trendYorumu = 'azalış';
        }
      }
    }

    // 4) Ortalama kilo için %95 güven aralığı (en az 5 kayıt varsa):
    // Formül: x̄ ± t_(0.025, n-1) * (s / √n)
    double? guvenAlt;
    double? guvenUst;
    double? kullanilanT;
    String? guvenMesaji;
    if (n < 5) {
      guvenMesaji =
          'Yaklaşık %95 güven aralığı için en az 5 kilo ölçümü gerekir (mevcut: $n).';
    } else {
      final tDegeri = tKritikDegeri95(n - 1);
      final standartHata = sd / math.sqrt(n);
      final hataPayi = tDegeri * standartHata;
      guvenAlt = ort - hataPayi;
      guvenUst = ort + hataPayi;
      kullanilanT = tDegeri;
    }

    return KiloAnalizSonucu(
      siraliKayitlar: sirali,
      ortalama: ort,
      ortanca: med,
      standartSapma: sd,
      enKucuk: minVal,
      enBuyuk: maxVal,
      haftalikEgim: haftalikEgim,
      trendYorumu: trendYorumu,
      trendMesaji: trendMesaji,
      hareketliOrtalama: maList,
      aykiriZSkorlari: aykirilar,
      guvenAlt: guvenAlt,
      guvenUst: guvenUst,
      kullanilanTDegeri: kullanilanT,
      guvenAraligiMesaji: guvenMesaji,
    );
  }

  /// Bir tarihin takvim gününü (saat/dakika sıfırlanmış) döndürür.
  static DateTime _gunBasi(DateTime t) => DateTime(t.year, t.month, t.day);

  /// Bir tarihin bulunduğu haftanın Pazartesi gününü döndürür (haftalık eşleştirme anahtarı).
  static DateTime _haftaBasi(DateTime t) {
    final gun = _gunBasi(t);
    return gun.subtract(Duration(days: gun.weekday - 1));
  }

  /// Beslenme (günlük toplam mama miktarı) ve mama-kilo Pearson korelasyonunu hesaplar.
  static BeslenmeAnalizSonucu beslenmeAnalizi(
    List<YemekKaydi> yemekler,
    List<KiloKaydi> kilolar, {
    DateTime? referansBugun,
  }) {
    if (yemekler.isEmpty) {
      return const BeslenmeAnalizSonucu(
        toplamGunSayisi: 0,
        eslesenHaftaSayisi: 0,
        yetersizVeriMesaji: 'Henüz yemek kaydı bulunmuyor. Analiz için "Yemek" sekmesinden öğün ekleyin.',
      );
    }

    // Aynı gün içindeki tüm öğünleri toplayarak günlük toplam mama miktarlarını elde et.
    final gunlukToplamlar = <DateTime, double>{};
    for (final y in yemekler) {
      final gun = _gunBasi(y.tarih);
      gunlukToplamlar[gun] = (gunlukToplamlar[gun] ?? 0.0) + y.miktarGram;
    }

    final gunDegerleri = gunlukToplamlar.values.toList();
    final gunlukOrt = ortalama(gunDegerleri);
    final gunlukSd = standartSapma(gunDegerleri);

    // Son 7 gün (bugün dahil -6..0) ile Önceki 7 gün (-13..-7) karşılaştırması
    final bugun = _gunBasi(referansBugun ?? DateTime.now());
    final son7Baslangic = bugun.subtract(const Duration(days: 6));
    final onceki7Baslangic = bugun.subtract(const Duration(days: 13));
    final onceki7Bitis = bugun.subtract(const Duration(days: 7));

    final son7Degerler = <double>[];
    final onceki7Degerler = <double>[];

    for (final entry in gunlukToplamlar.entries) {
      final gun = entry.key;
      if (!gun.isBefore(son7Baslangic) && !gun.isAfter(bugun)) {
        son7Degerler.add(entry.value);
      } else if (!gun.isBefore(onceki7Baslangic) &&
          !gun.isAfter(onceki7Bitis)) {
        onceki7Degerler.add(entry.value);
      }
    }

    double? son7Ort;
    double? onceki7Ort;
    double? yuzdeDegisim;
    String? karsilastirmaMesaji;

    if (son7Degerler.isEmpty || onceki7Degerler.isEmpty) {
      karsilastirmaMesaji = 'Son 7 gün ve önceki 7 gün karşılaştırması için her iki haftada da kayıt gerekir.';
    } else {
      son7Ort = ortalama(son7Degerler);
      onceki7Ort = ortalama(onceki7Degerler);
      if (onceki7Ort <= 1e-9) {
        karsilastirmaMesaji = 'Önceki 7 gün ortalaması 0 olduğu için yüzde değişim hesaplanamadı.';
      } else {
        yuzdeDegisim = ((son7Ort - onceki7Ort) / onceki7Ort) * 100.0;
      }
    }

    // Mama miktarı ile kilo arasındaki Pearson korelasyonu (aynı hafta içinde eşleşen veriler):
    // Önce her haftanın günlük ortalama mama miktarını ve haftalık ortalama kilosunu grupla.
    final haftaMamaListesi = <DateTime, List<double>>{};
    for (final entry in gunlukToplamlar.entries) {
      final hafta = _haftaBasi(entry.key);
      haftaMamaListesi.putIfAbsent(hafta, () => []).add(entry.value);
    }

    final haftaKiloListesi = <DateTime, List<double>>{};
    for (final k in kilolar) {
      final hafta = _haftaBasi(k.tarih);
      haftaKiloListesi.putIfAbsent(hafta, () => []).add(k.kiloKg);
    }

    final eslesenMama = <double>[];
    final eslesenKilo = <double>[];
    for (final hafta in haftaMamaListesi.keys) {
      if (haftaKiloListesi.containsKey(hafta)) {
        eslesenMama.add(ortalama(haftaMamaListesi[hafta]!));
        eslesenKilo.add(ortalama(haftaKiloListesi[hafta]!));
      }
    }

    final eslesmeSayisi = eslesenMama.length;
    double? pearsonR;
    String? korelasyonYorumu;
    String? korelasyonMesaji;

    if (eslesmeSayisi < 5) {
      korelasyonMesaji = 'Yeterli veri yok (en az 5 eşleşme gerekir)';
    } else {
      // Pearson korelasyon katsayısı formülü:
      // r = Σ((x_i - x̄)(y_i - ȳ)) / √[ Σ(x_i - x̄)² * Σ(y_i - ȳ)² ]
      final xOrt = ortalama(eslesenMama);
      final yOrt = ortalama(eslesenKilo);
      double pay = 0.0;
      double sumDx2 = 0.0;
      double sumDy2 = 0.0;
      for (int i = 0; i < eslesmeSayisi; i++) {
        final dx = eslesenMama[i] - xOrt;
        final dy = eslesenKilo[i] - yOrt;
        pay += dx * dy;
        sumDx2 += dx * dx;
        sumDy2 += dy * dy;
      }
      final payda = math.sqrt(sumDx2 * sumDy2);
      if (payda <= 1e-9) {
        korelasyonMesaji =
            'Değerler sabit kaldığı için korelasyon katsayısı hesaplanamadı.';
      } else {
        pearsonR = (pay / payda).clamp(-1.0, 1.0);
        final mutlak = pearsonR.abs();
        final yon = pearsonR >= 0 ? 'pozitif' : 'negatif';
        if (mutlak < 0.2) {
          korelasyonYorumu = 'İlişki çok zayıf veya yok';
        } else if (mutlak < 0.5) {
          korelasyonYorumu = 'Zayıf-orta düzeyde $yon ilişki';
        } else if (mutlak < 0.8) {
          korelasyonYorumu = 'Orta-güçlü $yon ilişki';
        } else {
          korelasyonYorumu = 'Güçlü $yon ilişki';
        }
      }
    }

    return BeslenmeAnalizSonucu(
      toplamGunSayisi: gunlukToplamlar.length,
      gunlukOrtalamaGram: gunlukOrt,
      gunlukStandartSapma: gunlukSd,
      son7GunOrtalama: son7Ort,
      onceki7GunOrtalama: onceki7Ort,
      yuzdeDegisim: yuzdeDegisim,
      karsilastirmaMesaji: karsilastirmaMesaji,
      eslesenHaftaSayisi: eslesmeSayisi,
      pearsonKorelasyon: pearsonR,
      korelasyonYorumu: korelasyonYorumu,
      korelasyonMesaji: korelasyonMesaji,
    );
  }

  /// Aşı/veteriner kayıtlarından toplam sayı, gecikme oranı (%) ve
  /// bir sonraki aşıya ortalama kalan günü hesaplar.
  static AsiAnalizSonucu asiAnalizi(
    List<AsiKaydi> asilar, {
    DateTime? referansBugun,
  }) {
    if (asilar.isEmpty) {
      return const AsiAnalizSonucu(
        toplamAsiSayisi: 0,
        gecikenAsiSayisi: 0,
        yaklasanAsiSayisi: 0,
        yetersizVeriMesaji: 'Henüz aşı kaydı bulunmuyor. Analiz için "Aşı" sekmesinden kayıt ekleyin.',
      );
    }

    final bugun = _gunBasi(referansBugun ?? DateTime.now());
    int gecikenSayisi = 0;
    final yaklasanGunler = <int>[];

    for (final asi in asilar) {
      final plan = _gunBasi(asi.planlananTarih);
      if (asi.yapilanTarih != null) {
        final yapilan = _gunBasi(asi.yapilanTarih!);
        if (yapilan.isAfter(plan)) {
          gecikenSayisi++;
        }
      } else {
        if (bugun.isAfter(plan)) {
          // Planlanan tarihi geçmiş ama henüz yapılmamış aşı gecikmiş sayılır.
          gecikenSayisi++;
        } else {
          yaklasanGunler.add(plan.difference(bugun).inDays);
        }
      }
    }

    final toplam = asilar.length;
    final gecikenOran = (gecikenSayisi / toplam) * 100.0;

    double? ortKalanGun;
    int? enYakinGun;
    String? yaklasanMesaji;
    if (yaklasanGunler.isEmpty) {
      yaklasanMesaji = 'Planlanmış yaklaşan aşı kaydı bulunmuyor.';
    } else {
      ortKalanGun =
          yaklasanGunler.reduce((a, b) => a + b) / yaklasanGunler.length;
      enYakinGun = yaklasanGunler.reduce(math.min);
    }

    return AsiAnalizSonucu(
      toplamAsiSayisi: toplam,
      gecikenAsiSayisi: gecikenSayisi,
      gecikenOranYuzde: gecikenOran,
      yaklasanAsiSayisi: yaklasanGunler.length,
      ortalamaKalanGun: ortKalanGun,
      enYakinKalanGun: enYakinGun,
      yaklasanMesaji: yaklasanMesaji,
    );
  }
}

// ---------------------------------------------------------
// UYGULAMA
// ---------------------------------------------------------

class PatiliDostlarApp extends StatefulWidget {
  const PatiliDostlarApp({super.key});

  @override
  State<PatiliDostlarApp> createState() => _PatiliDostlarAppState();
}

class _PatiliDostlarAppState extends State<PatiliDostlarApp> {
  int selectedIndex = 0;
  int activePetIndex = 0;
  List<Pet> pets = PetStorage.defaultPets();

  @override
  void initState() {
    super.initState();
    _loadSavedPets();
  }

  Future<void> _loadSavedPets() async {
    final loadedPets = await PetStorage.loadPets();
    final savedIndex = await PetStorage.loadSelectedIndex();
    if (!mounted) return;
    setState(() {
      pets = loadedPets;
      activePetIndex = savedIndex >= 0 && savedIndex < loadedPets.length
          ? savedIndex
          : 0;
    });
  }

  Pet get selectedPet =>
      pets.isNotEmpty ? pets[activePetIndex] : PetStorage.defaultPets().first;

  FurColorTheme get activeTheme => selectedPet.colorTheme;

  // Okunabilirliği koruyarak alt sayfalara geçirilen ana ve ikincil renkler
  Color get primaryColor => activeTheme.accentForSurface;
  Color get secondaryColor => activeTheme.light;

  Future<void> _selectPet(int index) async {
    if (index < 0 || index >= pets.length) return;
    setState(() {
      activePetIndex = index;
    });
    await PetStorage.saveSelectedIndex(index);
  }

  Future<void> _addPet(Pet pet) async {
    final updated = [...pets, pet];
    final newIndex = updated.length - 1;
    setState(() {
      pets = updated;
      activePetIndex = newIndex;
    });
    await PetStorage.savePets(updated);
    await PetStorage.saveSelectedIndex(newIndex);
  }

  Future<void> _deletePet(int index) async {
    if (pets.length <= 1 || index < 0 || index >= pets.length) return;
    final updated = [...pets]..removeAt(index);
    final nextActive = activePetIndex >= updated.length
        ? updated.length - 1
        : activePetIndex;
    setState(() {
      pets = updated;
      activePetIndex = nextActive;
    });
    await PetStorage.savePets(updated);
    await PetStorage.saveSelectedIndex(nextActive);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Patili Dostlar',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF9F8F5),
        colorScheme: ColorScheme.fromSeed(
          seedColor: activeTheme.accentForSurface,
        ),
        fontFamily: 'Roboto',
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFF9F8F5),
          elevation: 0,
          centerTitle: false,
        ),
      ),
      home: MainScreen(
        pets: pets,
        activePetIndex: activePetIndex,
        selectedPet: selectedPet,
        furTheme: activeTheme,
        primaryColor: primaryColor,
        secondaryColor: secondaryColor,
        selectedIndex: selectedIndex,
        onIndexChanged: (index) {
          setState(() {
            selectedIndex = index;
          });
        },
        onSelectPet: _selectPet,
        onAddPet: _addPet,
        onDeletePet: _deletePet,
      ),
    );
  }
}

// ---------------------------------------------------------
// ANA EKRAN
// ---------------------------------------------------------

class MainScreen extends StatelessWidget {
  final List<Pet> pets;
  final int activePetIndex;
  final Pet selectedPet;
  final FurColorTheme furTheme;
  final Color primaryColor;
  final Color secondaryColor;
  final int selectedIndex;
  final Function(int) onIndexChanged;
  final Future<void> Function(int) onSelectPet;
  final Future<void> Function(Pet) onAddPet;
  final Future<void> Function(int) onDeletePet;

  const MainScreen({
    super.key,
    required this.pets,
    required this.activePetIndex,
    required this.selectedPet,
    required this.furTheme,
    required this.primaryColor,
    required this.secondaryColor,
    required this.selectedIndex,
    required this.onIndexChanged,
    required this.onSelectPet,
    required this.onAddPet,
    required this.onDeletePet,
  });

  Future<void> _openAddPetScreen(BuildContext context) async {
    final created = await Navigator.of(context).push<Pet>(
      MaterialPageRoute(builder: (_) => AddPetScreen(initialTheme: furTheme)),
    );
    if (created != null) {
      await onAddPet(created);
    }
  }

  Future<void> _openPetDetail(BuildContext context, int index) async {
    final pet = pets[index];
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PetDetailScreen(
          pet: pet,
          isActive: index == activePetIndex,
          canDelete: pets.length > 1,
          onSelectAsActive: () async {
            await onSelectPet(index);
          },
          onDelete: () async {
            await onDeletePet(index);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      DostlarHomeScreen(
        pets: pets,
        activePetIndex: activePetIndex,
        selectedPet: selectedPet,
        furTheme: furTheme,
        onSelectPet: onSelectPet,
        onAddPetTap: () => _openAddPetScreen(context),
        onOpenPetDetail: (index) => _openPetDetail(context, index),
      ),
      HealthScreen(pet: selectedPet, primaryColor: primaryColor),
      StatisticsScreen(pet: selectedPet, primaryColor: primaryColor),
      StoreScreen(primaryColor: primaryColor),
      ProfileScreen(
        pets: pets,
        activePetIndex: activePetIndex,
        pet: selectedPet,
        primaryColor: primaryColor,
        onSelectPet: onSelectPet,
        onAddPetTap: () => _openAddPetScreen(context),
        onOpenPetDetail: (index) => _openPetDetail(context, index),
      ),
    ];

    return Scaffold(
      body: screens[selectedIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: onIndexChanged,
        indicatorColor: secondaryColor,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Ana Sayfa',
          ),
          NavigationDestination(
            icon: Icon(Icons.favorite_border),
            selectedIcon: Icon(Icons.favorite),
            label: 'Sağlık',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart),
            label: 'İstatistik',
          ),
          NavigationDestination(
            icon: Icon(Icons.shopping_bag_outlined),
            selectedIcon: Icon(Icons.shopping_bag),
            label: 'Mağaza',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------
// PLATFORM ANA SAYFASI: FİLTRE + KART/GRID + YAKLAŞAN KONTROLLER
// ---------------------------------------------------------

enum PetFilter { all, owned, street }

class DostlarHomeScreen extends StatefulWidget {
  final List<Pet> pets;
  final int activePetIndex;
  final Pet selectedPet;
  final FurColorTheme furTheme;
  final Future<void> Function(int) onSelectPet;
  final VoidCallback onAddPetTap;
  final Future<void> Function(int) onOpenPetDetail;

  const DostlarHomeScreen({
    super.key,
    required this.pets,
    required this.activePetIndex,
    required this.selectedPet,
    required this.furTheme,
    required this.onSelectPet,
    required this.onAddPetTap,
    required this.onOpenPetDetail,
  });

  @override
  State<DostlarHomeScreen> createState() => _DostlarHomeScreenState();
}

class _DostlarHomeScreenState extends State<DostlarHomeScreen> {
  PetFilter _filter = PetFilter.all;
  bool _gridView = true;
  final Map<String, PetCareData> _care = {};
  bool _loadingCare = true;

  @override
  void initState() {
    super.initState();
    _loadCare();
  }

  @override
  void didUpdateWidget(covariant DostlarHomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.pets.length != widget.pets.length ||
        oldWidget.pets.map((p) => p.id).join('|') !=
            widget.pets.map((p) => p.id).join('|')) {
      _loadCare();
    }
  }

  Future<void> _loadCare() async {
    setState(() => _loadingCare = true);
    final result = <String, PetCareData>{};
    for (final pet in widget.pets) {
      result[pet.id] = await PetCareStorage.loadForPet(pet.id);
    }
    if (!mounted) return;
    setState(() {
      _care
        ..clear()
        ..addAll(result);
      _loadingCare = false;
    });
  }

  List<Pet> get _filteredPets {
    switch (_filter) {
      case PetFilter.owned:
        return widget.pets.where((p) => !p.isStreetPet).toList();
      case PetFilter.street:
        return widget.pets.where((p) => p.isStreetPet).toList();
      case PetFilter.all:
        return widget.pets;
    }
  }

  List<_UpcomingItem> get _upcoming {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final items = <_UpcomingItem>[];

    for (final pet in widget.pets) {
      final data = _care[pet.id];
      if (data == null) continue;

      for (final a in data.asilar) {
        if (a.yapilanTarih == null) {
          final d = DateTime(
            a.planlananTarih.year,
            a.planlananTarih.month,
            a.planlananTarih.day,
          );
          items.add(
            _UpcomingItem(
              pet: pet,
              title: a.asiAdi,
              date: d,
              type: 'Aşı',
              overdue: d.isBefore(today),
            ),
          );
        }
      }

      for (final c in data.kontroller) {
        final d = DateTime(
          c.planlananTarih.year,
          c.planlananTarih.month,
          c.planlananTarih.day,
        );
        items.add(
          _UpcomingItem(
            pet: pet,
            title: c.baslik,
            date: d,
            type: c.tur,
            overdue: d.isBefore(today),
          ),
        );
      }
    }

    items.sort((a, b) {
      if (a.overdue != b.overdue) return a.overdue ? -1 : 1;
      return a.date.compareTo(b.date);
    });
    return items.take(8).toList();
  }

  String _dateText(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year}';

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredPets;
    final theme = widget.selectedPet.colorTheme;
    final upcoming = _upcoming;

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: _loadCare,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
              sliver: SliverToBoxAdapter(
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          Text(
                            'Patili Dostlar',
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Sahipli ve sokak hayvanları için sağlık takip platformu',
                            style: TextStyle(color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                    IconButton.filledTonal(
                      tooltip: 'Görünümü değiştir',
                      onPressed: () => setState(() => _gridView = !_gridView),
                      icon: Icon(
                        _gridView ? Icons.view_list_outlined : Icons.grid_view,
                      ),
                    ),
                    const SizedBox(width: 6),
                    FilledButton.icon(
                      onPressed: widget.onAddPetTap,
                      style: FilledButton.styleFrom(
                        backgroundColor: theme.primary,
                        foregroundColor: theme.textOnPrimary,
                      ),
                      icon: const Icon(Icons.add),
                      label: const Text('Ekle'),
                    ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              sliver: SliverToBoxAdapter(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SegmentedButton<PetFilter>(
                    segments: const [
                      ButtonSegment(value: PetFilter.all, label: Text('Tümü')),
                      ButtonSegment(
                        value: PetFilter.owned,
                        label: Text('Sahipli'),
                      ),
                      ButtonSegment(
                        value: PetFilter.street,
                        label: Text('Sokak Dostu'),
                      ),
                    ],
                    selected: {_filter},
                    onSelectionChanged: (value) =>
                        setState(() => _filter = value.first),
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
              sliver: SliverToBoxAdapter(
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Dostlarım',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Text(
                      '${filtered.length} hayvan',
                      style: const TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
              ),
            ),
            if (filtered.isEmpty)
              const SliverPadding(
                padding: EdgeInsets.all(20),
                sliver: SliverToBoxAdapter(
                  child: _EmptyRecordCard(
                    message: 'Bu filtrede henüz hayvan bulunmuyor.',
                  ),
                ),
              )
            else if (_gridView)
              SliverPadding(
                padding: const EdgeInsets.all(20),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 0.78,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, index) => _PetPlatformCard(
                      pet: filtered[index],
                      care: _care[filtered[index].id],
                      compact: true,
                      onTap: () => widget.onOpenPetDetail(
                        widget.pets.indexOf(filtered[index]),
                      ),
                    ),
                    childCount: filtered.length,
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.all(20),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate((context, index) {
                    final pet = filtered[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _PetPlatformCard(
                        pet: pet,
                        care: _care[pet.id],
                        compact: false,
                        onTap: () =>
                            widget.onOpenPetDetail(widget.pets.indexOf(pet)),
                      ),
                    );
                  }, childCount: filtered.length),
                ),
              ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
              sliver: SliverToBoxAdapter(
                child: _UpcomingControlsCard(
                  items: upcoming,
                  loading: _loadingCare,
                  dateText: _dateText,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _UpcomingItem {
  final Pet pet;
  final String title;
  final DateTime date;
  final String type;
  final bool overdue;

  const _UpcomingItem({
    required this.pet,
    required this.title,
    required this.date,
    required this.type,
    required this.overdue,
  });
}

class _PetPlatformCard extends StatelessWidget {
  final Pet pet;
  final PetCareData? care;
  final bool compact;
  final VoidCallback onTap;

  const _PetPlatformCard({
    required this.pet,
    required this.care,
    required this.compact,
    required this.onTap,
  });

  int get _pendingCount {
    if (care == null) return 0;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    int count = 0;
    for (final a in care!.asilar) {
      final d = DateTime(
        a.planlananTarih.year,
        a.planlananTarih.month,
        a.planlananTarih.day,
      );
      if (a.yapilanTarih == null && !d.isBefore(today)) count++;
    }
    for (final c in care!.kontroller) {
      final d = DateTime(
        c.planlananTarih.year,
        c.planlananTarih.month,
        c.planlananTarih.day,
      );
      if (!d.isBefore(today)) count++;
    }
    return count;
  }

  bool get _hasOverdue {
    if (care == null) return false;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    for (final a in care!.asilar) {
      final d = DateTime(
        a.planlananTarih.year,
        a.planlananTarih.month,
        a.planlananTarih.day,
      );
      if (a.yapilanTarih == null && d.isBefore(today)) return true;
    }
    for (final c in care!.kontroller) {
      final d = DateTime(
        c.planlananTarih.year,
        c.planlananTarih.month,
        c.planlananTarih.day,
      );
      if (d.isBefore(today)) return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final theme = pet.colorTheme;
    final statusColor = _hasOverdue
        ? Colors.red.shade700
        : theme.accentForSurface;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: Container(
        padding: EdgeInsets.all(compact ? 14 : 18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: theme.primary.withValues(alpha: 0.45)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0A000000),
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: compact
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _PetAvatar(pet: pet, size: 58),
                      const Spacer(),
                      _OwnershipChip(pet: pet),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    pet.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${pet.type} • ${pet.breed}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                  const Spacer(),
                  Text(
                    '${pet.furColorDisplay} teması',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: theme.textOnLight,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _ControlStatusChip(
                    text: _hasOverdue
                        ? 'Gecikmiş kontrol'
                        : _pendingCount > 0
                        ? '$_pendingCount yaklaşan kayıt'
                        : 'Kontrol planı yok',
                    color: statusColor,
                  ),
                  if (pet.location != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      '📍 ${pet.location}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11, color: Colors.grey),
                    ),
                  ],
                ],
              )
            : Row(
                children: [
                  _PetAvatar(pet: pet, size: 72),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                pet.name,
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            _OwnershipChip(pet: pet),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${pet.emoji} ${pet.type} • ${pet.breed} • ${pet.age} yaş',
                          style: const TextStyle(color: Colors.grey),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            _ControlStatusChip(
                              text: _hasOverdue
                                  ? 'Gecikmiş kontrol'
                                  : _pendingCount > 0
                                  ? '$_pendingCount yaklaşan kayıt'
                                  : 'Kontrol planı yok',
                              color: statusColor,
                            ),
                            _PetTag(
                              label: '${pet.furColorDisplay} tüy',
                              theme: theme,
                              filled: false,
                            ),
                          ],
                        ),
                        if (pet.location != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            '📍 ${pet.location}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right),
                ],
              ),
      ),
    );
  }
}

class _PetAvatar extends StatelessWidget {
  final Pet pet;
  final double size;

  const _PetAvatar({required this.pet, required this.size});

  @override
  Widget build(BuildContext context) {
    final theme = pet.colorTheme;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: theme.light,
        shape: BoxShape.circle,
        border: Border.all(color: theme.primary, width: 2),
      ),
      child: ClipOval(
        child: pet.galleryImagePath != null
            ? Image.file(
                File(pet.galleryImagePath!),
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Center(
                  child: Text(
                    pet.emoji,
                    style: TextStyle(fontSize: size * .48),
                  ),
                ),
              )
            : Center(
                child: Text(pet.emoji, style: TextStyle(fontSize: size * .48)),
              ),
      ),
    );
  }
}

class _OwnershipChip extends StatelessWidget {
  final Pet pet;

  const _OwnershipChip({required this.pet});

  @override
  Widget build(BuildContext context) {
    final theme = pet.colorTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: pet.isStreetPet ? Colors.orange.shade50 : theme.light,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        pet.isStreetPet ? '🐾 Sokak Dostu' : '🏠 Sahipli',
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: pet.isStreetPet
              ? Colors.deepOrange.shade800
              : theme.textOnLight,
        ),
      ),
    );
  }
}

class _ControlStatusChip extends StatelessWidget {
  final String text;
  final Color color;

  const _ControlStatusChip({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .10),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _UpcomingControlsCard extends StatelessWidget {
  final List<_UpcomingItem> items;
  final bool loading;
  final String Function(DateTime) dateText;

  const _UpcomingControlsCard({
    required this.items,
    required this.loading,
    required this.dateText,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.notifications_active_outlined),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Yaklaşan Kontroller',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
                ),
              ),
              if (loading)
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
            ],
          ),
          const SizedBox(height: 10),
          if (!loading && items.isEmpty)
            const Text(
              'Yaklaşan veya gecikmiş aşı/veteriner kaydı bulunmuyor.',
              style: TextStyle(color: Colors.grey),
            )
          else
            ...items.map((item) {
              final color = item.overdue
                  ? Colors.red.shade700
                  : item.pet.colorTheme.accentForSurface;
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: .07),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Text(item.pet.emoji, style: const TextStyle(fontSize: 24)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${item.pet.name} • ${item.title}',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${item.type} • ${dateText(item.date)}',
                            style: TextStyle(color: color, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    if (item.overdue)
                      const Icon(
                        Icons.warning_amber_rounded,
                        color: Colors.red,
                      ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------
// KÜRK RENGİ DAİRE GÖSTERGELERİ & SEÇİCİSİ
// ---------------------------------------------------------

/// Renkli daire içinde tek veya üç renk (kaplan) desenini çizer.
class FurSwatchCircle extends StatelessWidget {
  final FurColorTheme theme;
  final double size;
  final bool selected;
  final bool showCheck;

  const FurSwatchCircle({
    super.key,
    required this.theme,
    this.size = 42,
    this.selected = false,
    this.showCheck = false,
  });

  @override
  Widget build(BuildContext context) {
    final borderColor = selected
        ? theme.dark
        : theme.isLight
        ? Colors.grey.shade400
        : Colors.black12;

    Widget fill;
    if (theme.patternColors != null && theme.patternColors!.length >= 3) {
      fill = CustomPaint(painter: _TricolorCirclePainter(theme.patternColors!));
    } else {
      fill = ColoredBox(color: theme.swatch);
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: borderColor, width: selected ? 3 : 1.5),
        boxShadow: selected
            ? [
                BoxShadow(
                  color: theme.accentForSurface.withValues(alpha: 0.25),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ]
            : null,
      ),
      child: ClipOval(
        child: Stack(
          fit: StackFit.expand,
          children: [
            fill,
            if (selected && showCheck)
              Center(
                child: Icon(
                  Icons.check,
                  size: size * 0.48,
                  color: theme.patternColors != null
                      ? Colors.white
                      : theme.textOnPrimary,
                  shadows: theme.patternColors != null
                      ? const [Shadow(color: Colors.black54, blurRadius: 4)]
                      : null,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _TricolorCirclePainter extends CustomPainter {
  final List<Color> colors;

  const _TricolorCirclePainter(this.colors);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final paint = Paint()..style = PaintingStyle.fill;
    final sweep = 2 * 3.141592653589793 / colors.length;
    for (int i = 0; i < colors.length; i++) {
      paint.color = colors[i];
      canvas.drawArc(rect, -1.57079632679 + i * sweep, sweep, true, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _TricolorCirclePainter oldDelegate) => false;
}

// ---------------------------------------------------------
// ANA SAYFA
// ---------------------------------------------------------

class HomeScreen extends StatelessWidget {
  final List<Pet> pets;
  final int activePetIndex;
  final Pet pet;
  final FurColorTheme furTheme;
  final Color primaryColor;
  final Color secondaryColor;
  final Future<void> Function(int) onSelectPet;
  final VoidCallback onAddPetTap;
  final VoidCallback onOpenPetDetail;

  const HomeScreen({
    super.key,
    required this.pets,
    required this.activePetIndex,
    required this.pet,
    required this.furTheme,
    required this.primaryColor,
    required this.secondaryColor,
    required this.onSelectPet,
    required this.onAddPetTap,
    required this.onOpenPetDetail,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Günaydın 👋',
                        style: TextStyle(fontSize: 16, color: Colors.grey),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Bugün nasıl gidiyor?',
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                FilledButton.icon(
                  onPressed: onAddPetTap,
                  style: FilledButton.styleFrom(
                    backgroundColor: furTheme.primary,
                    foregroundColor: furTheme.textOnPrimary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                  ),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Hayvan Ekle'),
                ),
              ],
            ),

            if (pets.length > 1) ...[
              const SizedBox(height: 16),
              SizedBox(
                height: 40,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: pets.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final item = pets[index];
                    final itemTheme = item.colorTheme;
                    final isSelected = index == activePetIndex;
                    return InkWell(
                      onTap: () => onSelectPet(index),
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected ? itemTheme.primary : Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: isSelected
                                ? itemTheme.dark
                                : Colors.grey.shade300,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            FurSwatchCircle(theme: itemTheme, size: 16),
                            const SizedBox(width: 8),
                            Text(
                              item.name,
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: isSelected
                                    ? itemTheme.textOnPrimary
                                    : Colors.black87,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],

            const SizedBox(height: 20),

            // PET CARD (Kürk rengine göre avatar arka planı, etiketler ve okunabilirlik)
            InkWell(
              onTap: onOpenPetDetail,
              borderRadius: BorderRadius.circular(24),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: secondaryColor,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: furTheme.primary.withValues(alpha: 0.45),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: furTheme.isLight
                              ? furTheme.dark.withValues(alpha: 0.35)
                              : Colors.white.withValues(alpha: 0.8),
                          width: 2.5,
                        ),
                      ),
                      child: CircleAvatar(
                        radius: 38,
                        backgroundColor: furTheme.primary,
                        child: Text(
                          pet.emoji,
                          style: const TextStyle(fontSize: 40),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  pet.name,
                                  style: TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold,
                                    color: furTheme.textOnLight,
                                  ),
                                ),
                              ),
                              Icon(
                                Icons.arrow_forward_ios,
                                size: 15,
                                color: furTheme.textOnLight,
                              ),
                            ],
                          ),
                          const SizedBox(height: 5),
                          Text(
                            '${pet.breed} • ${pet.age} yaşında',
                            style: TextStyle(
                              color: furTheme.textOnLight.withValues(
                                alpha: 0.78,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              _PetTag(
                                label: pet.type,
                                theme: furTheme,
                                filled: true,
                              ),
                              _PetTag(
                                label: '${pet.furColorDisplay} tüy',
                                theme: furTheme,
                                filled: false,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 25),

            const Text(
              'Bugünün Bakımı',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 15),

            Row(
              children: [
                Expanded(
                  child: CareCard(
                    icon: '🍖',
                    title: 'Beslenme',
                    value: '2 / 3',
                    color: primaryColor,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: CareCard(
                    icon: '💧',
                    title: 'Su',
                    value: '620 ml',
                    color: primaryColor,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: CareCard(
                    icon: '🏃',
                    title: 'Aktivite',
                    value: '32 dk',
                    color: primaryColor,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: CareCard(
                    icon: '💉',
                    title: 'Aşı',
                    value: '18 gün',
                    color: primaryColor,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 25),

            // WELLNESS SCORE
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.pets, color: primaryColor),
                      const SizedBox(width: 8),
                      const Text(
                        'Bakım Düzeni',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Text(
                        '87',
                        style: TextStyle(
                          fontSize: 40,
                          fontWeight: FontWeight.bold,
                          color: primaryColor,
                        ),
                      ),
                      const Text(
                        ' / 100',
                        style: TextStyle(color: Colors.grey),
                      ),
                      const Spacer(),
                      const Text(
                        'İyi gidiyor',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: 0.87,
                      minHeight: 9,
                      color: primaryColor,
                      backgroundColor: secondaryColor,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 25),

            // EMERGENCY
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF0EE),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Row(
                children: [
                  Text('🚨', style: TextStyle(fontSize: 28)),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Acil Durum',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 17,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Veteriner desteğine hızlıca ulaşın.',
                          style: TextStyle(color: Colors.black54),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.arrow_forward_ios, size: 16),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PetTag extends StatelessWidget {
  final String label;
  final FurColorTheme theme;
  final bool filled;

  const _PetTag({
    required this.label,
    required this.theme,
    required this.filled,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = filled
        ? theme.primary
        : Colors.white.withValues(alpha: theme.isLight ? 0.92 : 0.72);
    final textColor = filled ? theme.textOnPrimary : theme.textOnLight;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: theme.dark.withValues(alpha: filled ? 0.15 : 0.28),
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: textColor,
        ),
      ),
    );
  }
}

// ---------------------------------------------------------
// HAYVAN EKLEME EKRANI
// ---------------------------------------------------------

class AddPetScreen extends StatefulWidget {
  final FurColorTheme initialTheme;

  const AddPetScreen({super.key, required this.initialTheme});

  @override
  State<AddPetScreen> createState() => _AddPetScreenState();
}

class _AddPetScreenState extends State<AddPetScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _breedController = TextEditingController();
  final _ageController = TextEditingController(text: '1');
  final _locationController = TextEditingController();
  final _feedingController = TextEditingController();
  final _careController = TextEditingController();

  String _selectedType = 'Kedi';
  String _selectedFurColor = FurColorTheme.options.first.name;
  bool _isStreetPet = false;

  static const List<String> _petTypes = ['Kedi', 'Köpek', 'Kuş', 'Tavşan'];

  @override
  void dispose() {
    _nameController.dispose();
    _breedController.dispose();
    _ageController.dispose();
    _locationController.dispose();
    _feedingController.dispose();
    _careController.dispose();
    super.dispose();
  }

  FurColorTheme get _previewTheme => FurColorTheme.fromName(_selectedFurColor);

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    final age = int.tryParse(_ageController.text.trim()) ?? 1;
    final pet = Pet(
      id: 'pet_${DateTime.now().millisecondsSinceEpoch}',
      name: _nameController.text.trim(),
      type: _selectedType,
      breed: _breedController.text.trim().isEmpty
          ? 'Melez'
          : _breedController.text.trim(),
      furColor: _selectedFurColor,
      age: age,
      isStreetPet: _isStreetPet,
      location: _locationController.text.trim().isEmpty
          ? null
          : _locationController.text.trim(),
      feedingNote: _feedingController.text.trim().isEmpty
          ? null
          : _feedingController.text.trim(),
      careNote: _careController.text.trim().isEmpty
          ? null
          : _careController.text.trim(),
    );

    Navigator.of(context).pop(pet);
  }

  @override
  Widget build(BuildContext context) {
    final preview = _previewTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Yeni Hayvan Ekle'),
        foregroundColor: preview.textOnPrimary,
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: preview.appBarGradient,
            ),
          ),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: preview.light,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: preview.primary.withValues(alpha: 0.45),
                ),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: preview.primary,
                    child: Text(
                      _selectedType == 'Kedi'
                          ? '🐱'
                          : _selectedType == 'Köpek'
                          ? '🐶'
                          : _selectedType == 'Kuş'
                          ? '🐦'
                          : '🐰',
                      style: const TextStyle(fontSize: 28),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      _isStreetPet
                          ? 'Sokak dostu profili'
                          : 'Sahipli hayvan profili',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: preview.textOnLight,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            TextFormField(
              controller: _nameController,
              decoration: _input('Adı', 'Örn. Pamuk, Tarçın'),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Lütfen bir isim girin'
                  : null,
            ),
            const SizedBox(height: 16),
            const Text(
              'Profil türü',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(
                  value: false,
                  icon: Icon(Icons.home_outlined),
                  label: Text('Sahipli'),
                ),
                ButtonSegment(
                  value: true,
                  icon: Icon(Icons.pets),
                  label: Text('Sokak Dostu'),
                ),
              ],
              selected: {_isStreetPet},
              onSelectionChanged: (v) => setState(() => _isStreetPet = v.first),
            ),
            const SizedBox(height: 16),
            const Text(
              'Tür',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _petTypes.map((type) {
                final isSelected = _selectedType == type;
                return ChoiceChip(
                  label: Text(type),
                  selected: isSelected,
                  selectedColor: preview.primary,
                  labelStyle: TextStyle(
                    color: isSelected ? preview.textOnPrimary : Colors.black87,
                    fontWeight: FontWeight.w600,
                  ),
                  onSelected: (_) => setState(() => _selectedType = type),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: TextFormField(
                    controller: _breedController,
                    decoration: _input('Cinsi', 'Örn. Tekir, Golden'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _ageController,
                    keyboardType: TextInputType.number,
                    decoration: _input('Yaş', null),
                    validator: (value) {
                      final parsed = int.tryParse(value?.trim() ?? '');
                      if (parsed == null || parsed < 0 || parsed > 40) {
                        return 'Geçerli yaş';
                      }
                      return null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _locationController,
              decoration: _input(
                _isStreetPet ? 'Konum / Besleme noktası' : 'Konum',
                _isStreetPet ? 'Örn. park, mahalle, sokak' : 'İsteğe bağlı',
              ).copyWith(prefixIcon: const Icon(Icons.location_on_outlined)),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _feedingController,
              maxLines: 2,
              decoration: _input(
                'Besleme notu',
                'Mama türü, saat, miktar vb.',
              ).copyWith(prefixIcon: const Icon(Icons.restaurant_outlined)),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _careController,
              maxLines: 3,
              decoration: _input(
                'Bakım / sağlık notu',
                'Veteriner önerisi, özel bakım, ilaç notu vb.',
              ).copyWith(prefixIcon: const Icon(Icons.notes_outlined)),
            ),
            const SizedBox(height: 22),
            const Text(
              'Kürk rengi',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            const Text(
              'Kürk rengi kart ve detay ekranının temasını belirler.',
              style: TextStyle(fontSize: 13, color: Colors.grey),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 12,
              runSpacing: 14,
              children: FurColorTheme.options.map((option) {
                final isSelected = _selectedFurColor == option.name;
                return InkWell(
                  onTap: () => setState(() => _selectedFurColor = option.name),
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    width: 98,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected ? option.light : Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isSelected ? option.dark : Colors.grey.shade300,
                        width: isSelected ? 1.8 : 1,
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        FurSwatchCircle(
                          theme: option,
                          size: 42,
                          selected: isSelected,
                          showCheck: true,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          option.name,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.w500,
                            color: isSelected
                                ? option.textOnLight
                                : Colors.black87,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 28),
            SizedBox(
              height: 52,
              child: ElevatedButton.icon(
                onPressed: _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: preview.primary,
                  foregroundColor: preview.textOnPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                icon: const Icon(Icons.check),
                label: const Text(
                  'Kaydet ve Ekle',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _input(String label, String? hint) => InputDecoration(
    labelText: label,
    hintText: hint,
    filled: true,
    fillColor: Colors.white,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
  );
}

// ---------------------------------------------------------
// HAYVAN DETAY SAYFASI (AŞI, YEMEK, KİLO, İSTATİSTİK)
// ---------------------------------------------------------

class PetDetailScreen extends StatefulWidget {
  final Pet pet;
  final bool isActive;
  final bool canDelete;
  final Future<void> Function() onSelectAsActive;
  final Future<void> Function() onDelete;

  const PetDetailScreen({
    super.key,
    required this.pet,
    required this.isActive,
    required this.canDelete,
    required this.onSelectAsActive,
    required this.onDelete,
  });

  @override
  State<PetDetailScreen> createState() => _PetDetailScreenState();
}

class _PetDetailScreenState extends State<PetDetailScreen> {
  PetCareData _careData = PetCareData.empty();
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadCareData();
  }

  Future<void> _loadCareData() async {
    final loaded = await PetCareStorage.loadForPet(widget.pet.id);
    if (!mounted) return;
    setState(() {
      _careData = loaded;
      _loading = false;
    });
  }

  Future<void> _saveCareData(PetCareData updated) async {
    setState(() {
      _careData = updated;
    });
    await PetCareStorage.saveForPet(widget.pet.id, updated);
  }

  String _formatDate(DateTime date) {
    final d = date.day.toString().padLeft(2, '0');
    final m = date.month.toString().padLeft(2, '0');
    return '$d.$m.${date.year}';
  }

  void _showPetInfoSheet() {
    final theme = widget.pet.colorTheme;
    final surfaceAccent = theme.accentForSurface;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: theme.light,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: theme.primary.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 30,
                        backgroundColor: theme.primary,
                        child: Text(
                          widget.pet.emoji,
                          style: const TextStyle(fontSize: 30),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.pet.name,
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: theme.textOnLight,
                              ),
                            ),
                            const SizedBox(height: 6),
                            _PetTag(
                              label: widget.pet.furColorDisplay,
                              theme: theme,
                              filled: true,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                _DetailInfoCard(
                  icon: Icons.pets,
                  label: 'Tür',
                  value: widget.pet.type,
                  theme: theme,
                ),
                _DetailInfoCard(
                  icon: Icons.category_outlined,
                  label: 'Cins',
                  value: widget.pet.breed,
                  theme: theme,
                ),
                _DetailInfoCard(
                  icon: Icons.cake_outlined,
                  label: 'Yaş',
                  value: '${widget.pet.age} yaşında',
                  theme: theme,
                ),
                _DetailInfoCard(
                  icon: Icons.palette_outlined,
                  label: 'Kürk Rengi',
                  value: widget.pet.furColorDisplay,
                  theme: theme,
                ),
                const SizedBox(height: 10),
                ElevatedButton.icon(
                  onPressed: widget.isActive
                      ? null
                      : () async {
                          await widget.onSelectAsActive();
                          if (sheetContext.mounted) {
                            Navigator.of(sheetContext).pop();
                          }
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  '${widget.pet.name} ana dost olarak seçildi.',
                                ),
                              ),
                            );
                            Navigator.of(context).pop();
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theme.primary,
                    foregroundColor: theme.textOnPrimary,
                    disabledBackgroundColor: theme.light,
                    disabledForegroundColor: theme.textOnLight,
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: Icon(
                    widget.isActive ? Icons.check_circle : Icons.star_outline,
                  ),
                  label: Text(
                    widget.isActive
                        ? 'Şu An Aktif Dost'
                        : 'Ana Sayfada Aktif Dost Yap',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                if (widget.canDelete) ...[
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () async {
                      await widget.onDelete();
                      if (sheetContext.mounted) {
                        Navigator.of(sheetContext).pop();
                      }
                      if (mounted) {
                        Navigator.of(context).pop();
                      }
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: surfaceAccent,
                      side: BorderSide(color: surfaceAccent),
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Kaydı Sil'),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _showAddKontrolDialog() async {
    final titleController = TextEditingController();
    final noteController = TextEditingController();
    DateTime plannedDate = DateTime.now().add(const Duration(days: 14));
    String type = 'Veteriner';

    final added = await showDialog<KontrolKaydi>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Veteriner / Bakım Kontrolü'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleController,
                  decoration: const InputDecoration(
                    labelText: 'Kontrol başlığı',
                    hintText: 'Örn. Genel muayene, tırnak bakımı',
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: type,
                  decoration: const InputDecoration(labelText: 'Tür'),
                  items: const [
                    DropdownMenuItem(
                      value: 'Veteriner',
                      child: Text('Veteriner'),
                    ),
                    DropdownMenuItem(value: 'Bakım', child: Text('Bakım')),
                    DropdownMenuItem(value: 'Kontrol', child: Text('Kontrol')),
                  ],
                  onChanged: (v) =>
                      setDialogState(() => type = v ?? 'Veteriner'),
                ),
                const SizedBox(height: 12),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Planlanan tarih'),
                  subtitle: Text(
                    '${plannedDate.day}.${plannedDate.month}.${plannedDate.year}',
                  ),
                  trailing: const Icon(Icons.calendar_month),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: ctx,
                      initialDate: plannedDate,
                      firstDate: DateTime.now().subtract(
                        const Duration(days: 3650),
                      ),
                      lastDate: DateTime.now().add(const Duration(days: 3650)),
                    );
                    if (picked != null) {
                      setDialogState(() => plannedDate = picked);
                    }
                  },
                ),
                TextField(
                  controller: noteController,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Not'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Vazgeç'),
            ),
            FilledButton(
              onPressed: () {
                final title = titleController.text.trim();
                if (title.isEmpty) return;
                Navigator.pop(
                  dialogContext,
                  KontrolKaydi(
                    id: 'kontrol_${DateTime.now().microsecondsSinceEpoch}',
                    baslik: title,
                    planlananTarih: plannedDate,
                    tur: type,
                    not: noteController.text.trim(),
                  ),
                );
              },
              child: const Text('Kaydet'),
            ),
          ],
        ),
      ),
    );

    titleController.dispose();
    noteController.dispose();

    if (added != null) {
      await _saveCareData(
        _careData.copyWith(kontroller: [..._careData.kontroller, added]),
      );
    }
  }

  Future<void> _showAddAsiDialog() async {
    final nameController = TextEditingController();
    final noteController = TextEditingController();
    DateTime plannedDate = DateTime.now().add(const Duration(days: 14));
    bool alreadyDone = false;

    final added = await showDialog<AsiKaydi>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              title: const Text('Aşı Kaydı Ekle'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameController,
                      decoration: const InputDecoration(
                        labelText: 'Aşı Adı',
                        hintText: 'Örn. Kuduz, Karma',
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Tarih: ${_formatDate(plannedDate)}',
                            style: const TextStyle(fontWeight: FontWeight.w500),
                          ),
                        ),
                        TextButton(
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: ctx,
                              initialDate: plannedDate,
                              firstDate: DateTime(2020),
                              lastDate: DateTime(2035),
                            );
                            if (picked != null) {
                              setDialogState(() {
                                plannedDate = picked;
                              });
                            }
                          },
                          child: const Text('Seç'),
                        ),
                      ],
                    ),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Yapıldı olarak işaretle'),
                      value: alreadyDone,
                      onChanged: (val) {
                        setDialogState(() {
                          alreadyDone = val ?? false;
                        });
                      },
                    ),
                    TextField(
                      controller: noteController,
                      decoration: const InputDecoration(
                        labelText: 'Not (isteğe bağlı)',
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('İptal'),
                ),
                ElevatedButton(
                  onPressed: () {
                    final name = nameController.text.trim();
                    if (name.isEmpty) return;
                    Navigator.of(dialogContext).pop(
                      AsiKaydi(
                        id: 'asi_${DateTime.now().millisecondsSinceEpoch}',
                        asiAdi: name,
                        planlananTarih: plannedDate,
                        yapilanTarih: alreadyDone ? DateTime.now() : null,
                        not: noteController.text.trim(),
                      ),
                    );
                  },
                  child: const Text('Ekle'),
                ),
              ],
            );
          },
        );
      },
    );

    nameController.dispose();
    noteController.dispose();

    if (added != null) {
      await _saveCareData(
        _careData.copyWith(asilar: [..._careData.asilar, added]),
      );
    }
  }

  Future<void> _showAddYemekDialog() async {
    final mamaController = TextEditingController(text: 'Kuru Mama');
    final gramController = TextEditingController(text: '60');
    String selectedOgun = 'Sabah';
    DateTime mealDate = DateTime.now();

    final added = await showDialog<YemekKaydi>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              title: const Text('Yemek Kaydı Ekle'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<String>(
                      initialValue: selectedOgun,
                      decoration: const InputDecoration(labelText: 'Öğün'),
                      items: const ['Sabah', 'Öğle', 'Akşam', 'Ara Öğün']
                          .map(
                            (o) => DropdownMenuItem(value: o, child: Text(o)),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setDialogState(() {
                            selectedOgun = val;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: mamaController,
                      decoration: const InputDecoration(labelText: 'Mama Adı'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: gramController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Miktar (gram)',
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: Text('Tarih: ${_formatDate(mealDate)}'),
                        ),
                        TextButton(
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: ctx,
                              initialDate: mealDate,
                              firstDate: DateTime(2020),
                              lastDate: DateTime(2035),
                            );
                            if (picked != null) {
                              setDialogState(() {
                                mealDate = picked;
                              });
                            }
                          },
                          child: const Text('Seç'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('İptal'),
                ),
                ElevatedButton(
                  onPressed: () {
                    final gram = double.tryParse(
                      gramController.text.trim().replaceAll(',', '.'),
                    );
                    if (gram == null || gram <= 0) return;
                    Navigator.of(dialogContext).pop(
                      YemekKaydi(
                        id: 'ymk_${DateTime.now().millisecondsSinceEpoch}',
                        tarih: mealDate,
                        ogun: selectedOgun,
                        mamaAdi: mamaController.text.trim().isEmpty
                            ? 'Mama'
                            : mamaController.text.trim(),
                        miktarGram: gram,
                      ),
                    );
                  },
                  child: const Text('Ekle'),
                ),
              ],
            );
          },
        );
      },
    );

    mamaController.dispose();
    gramController.dispose();

    if (added != null) {
      await _saveCareData(
        _careData.copyWith(yemekler: [..._careData.yemekler, added]),
      );
    }
  }

  Future<void> _showAddKiloDialog() async {
    final kgController = TextEditingController();
    DateTime weightDate = DateTime.now();

    final added = await showDialog<KiloKaydi>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              title: const Text('Kilo Ölçümü Ekle'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: kgController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Kilo (kg)',
                      hintText: 'Örn. 4.45',
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Text('Tarih: ${_formatDate(weightDate)}'),
                      ),
                      TextButton(
                        onPressed: () async {
                          final picked = await showDatePicker(
                            context: ctx,
                            initialDate: weightDate,
                            firstDate: DateTime(2020),
                            lastDate: DateTime(2035),
                          );
                          if (picked != null) {
                            setDialogState(() {
                              weightDate = picked;
                            });
                          }
                        },
                        child: const Text('Seç'),
                      ),
                    ],
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('İptal'),
                ),
                ElevatedButton(
                  onPressed: () {
                    final kg = double.tryParse(
                      kgController.text.trim().replaceAll(',', '.'),
                    );
                    if (kg == null || kg <= 0) return;
                    Navigator.of(dialogContext).pop(
                      KiloKaydi(
                        id: 'kl_${DateTime.now().millisecondsSinceEpoch}',
                        tarih: weightDate,
                        kiloKg: kg,
                      ),
                    );
                  },
                  child: const Text('Ekle'),
                ),
              ],
            );
          },
        );
      },
    );

    kgController.dispose();

    if (added != null) {
      await _saveCareData(
        _careData.copyWith(kilolar: [..._careData.kilolar, added]),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.pet.colorTheme;
    final kiloAnaliz = Istatistik.kiloAnalizi(_careData.kilolar);
    final beslenmeAnaliz = Istatistik.beslenmeAnalizi(
      _careData.yemekler,
      _careData.kilolar,
    );
    final asiAnaliz = Istatistik.asiAnalizi(_careData.asilar);

    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: Row(
            children: [
              Text(widget.pet.emoji, style: const TextStyle(fontSize: 22)),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.pet.name),
                    Text(
                      widget.pet.furColorDisplay,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: theme.textOnPrimary.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          foregroundColor: theme.textOnPrimary,
          actions: [
            IconButton(
              tooltip: 'Kontrol / Bakım Ekle',
              icon: const Icon(Icons.event_available),
              onPressed: _showAddKontrolDialog,
            ),
            IconButton(
              tooltip: 'Hayvan Bilgileri',
              icon: const Icon(Icons.info_outline),
              onPressed: _showPetInfoSheet,
            ),
          ],
          flexibleSpace: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: theme.appBarGradient,
              ),
            ),
          ),
          bottom: TabBar(
            indicatorColor: theme.textOnPrimary,
            indicatorWeight: 3,
            labelColor: theme.textOnPrimary,
            unselectedLabelColor: theme.textOnPrimary.withValues(alpha: 0.72),
            tabs: const [
              Tab(icon: Icon(Icons.vaccines_outlined), text: 'Aşı'),
              Tab(icon: Icon(Icons.restaurant_outlined), text: 'Yemek'),
              Tab(icon: Icon(Icons.monitor_weight_outlined), text: 'Kilo'),
              Tab(icon: Icon(Icons.analytics_outlined), text: 'İstatistik'),
            ],
          ),
        ),
        body: _loading
            ? Center(
                child: CircularProgressIndicator(color: theme.accentForSurface),
              )
            : TabBarView(
                children: [
                  _buildAsiTab(theme),
                  _buildYemekTab(theme),
                  _buildKiloTab(theme, kiloAnaliz),
                  _buildIstatistikTab(
                    theme,
                    kiloAnaliz,
                    beslenmeAnaliz,
                    asiAnaliz,
                  ),
                ],
              ),
      ),
    );
  }

  // 1. SEKME: AŞI
  Widget _buildAsiTab(FurColorTheme theme) {
    final sorted = List<AsiKaydi>.from(_careData.asilar)
      ..sort((a, b) => b.planlananTarih.compareTo(a.planlananTarih));
    final today = DateTime.now();
    final todayMidnight = DateTime(today.year, today.month, today.day);

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        ElevatedButton.icon(
          onPressed: _showAddAsiDialog,
          style: ElevatedButton.styleFrom(
            backgroundColor: theme.primary,
            foregroundColor: theme.textOnPrimary,
            minimumSize: const Size.fromHeight(48),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          icon: const Icon(Icons.add),
          label: const Text(
            'Yeni Aşı Kaydı Ekle',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(height: 16),
        if (sorted.isEmpty)
          const _EmptyRecordCard(
            message:
                'Henüz aşı kaydı yok. Yeni bir aşı ekleyerek takibe başlayın.',
          )
        else
          ...sorted.map((asi) {
            final planDay = DateTime(
              asi.planlananTarih.year,
              asi.planlananTarih.month,
              asi.planlananTarih.day,
            );
            final bool isDone = asi.yapilanTarih != null;
            final bool isDelayed = isDone
                ? DateTime(
                    asi.yapilanTarih!.year,
                    asi.yapilanTarih!.month,
                    asi.yapilanTarih!.day,
                  ).isAfter(planDay)
                : todayMidnight.isAfter(planDay);

            final String statusText;
            final Color statusColor;
            if (isDone && isDelayed) {
              statusText = 'Gecikmeli yapıldı';
              statusColor = Colors.orange.shade800;
            } else if (isDone) {
              statusText = 'Zamanında yapıldı';
              statusColor = Colors.green.shade700;
            } else if (isDelayed) {
              statusText = 'Gecikti!';
              statusColor = Colors.red.shade700;
            } else {
              final kalan = planDay.difference(todayMidnight).inDays;
              statusText = '$kalan gün kaldı';
              statusColor = theme.accentForSurface;
            }

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: theme.light,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.vaccines_outlined,
                      color: theme.accentForSurface,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          asi.asiAdi,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Plan: ${_formatDate(asi.planlananTarih)} • $statusText',
                          style: TextStyle(
                            color: statusColor,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (asi.not.isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Text(
                            asi.not,
                            style: const TextStyle(
                              color: Colors.grey,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (!isDone)
                    IconButton(
                      tooltip: 'Yapıldı İşaretle',
                      icon: Icon(
                        Icons.check_circle_outline,
                        color: theme.accentForSurface,
                      ),
                      onPressed: () async {
                        final updatedList = _careData.asilar.map((e) {
                          if (e.id == asi.id) {
                            return e.copyWith(yapilanTarih: DateTime.now());
                          }
                          return e;
                        }).toList();
                        await _saveCareData(
                          _careData.copyWith(asilar: updatedList),
                        );
                      },
                    ),
                  IconButton(
                    tooltip: 'Sil',
                    icon: const Icon(Icons.delete_outline, color: Colors.grey),
                    onPressed: () async {
                      final updatedList = _careData.asilar
                          .where((e) => e.id != asi.id)
                          .toList();
                      await _saveCareData(
                        _careData.copyWith(asilar: updatedList),
                      );
                    },
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }

  // 2. SEKME: YEMEK
  Widget _buildYemekTab(FurColorTheme theme) {
    final sorted = List<YemekKaydi>.from(_careData.yemekler)
      ..sort((a, b) => b.tarih.compareTo(a.tarih));

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        ElevatedButton.icon(
          onPressed: _showAddYemekDialog,
          style: ElevatedButton.styleFrom(
            backgroundColor: theme.primary,
            foregroundColor: theme.textOnPrimary,
            minimumSize: const Size.fromHeight(48),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          icon: const Icon(Icons.add),
          label: const Text(
            'Yeni Yemek Kaydı Ekle',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(height: 16),
        if (sorted.isEmpty)
          const _EmptyRecordCard(
            message: 'Henüz yemek kaydı yok. Öğün ekleyerek beslenme analizi oluşturun.',
          )
        else
          ...sorted.map((yemek) {
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: theme.light,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.restaurant_outlined,
                      color: theme.accentForSurface,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${yemek.ogun} • ${yemek.mamaAdi}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${_formatDate(yemek.tarih)} • ${yemek.miktarGram.toStringAsFixed(1)} g',
                          style: TextStyle(
                            color: theme.accentForSurface,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Sil',
                    icon: const Icon(Icons.delete_outline, color: Colors.grey),
                    onPressed: () async {
                      final updatedList = _careData.yemekler
                          .where((e) => e.id != yemek.id)
                          .toList();
                      await _saveCareData(
                        _careData.copyWith(yemekler: updatedList),
                      );
                    },
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }

  // 3. SEKME: KİLO
  Widget _buildKiloTab(FurColorTheme theme, KiloAnalizSonucu kiloAnaliz) {
    final reversed = List<KiloKaydi>.from(kiloAnaliz.siraliKayitlar.reversed);

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        ElevatedButton.icon(
          onPressed: _showAddKiloDialog,
          style: ElevatedButton.styleFrom(
            backgroundColor: theme.primary,
            foregroundColor: theme.textOnPrimary,
            minimumSize: const Size.fromHeight(48),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          icon: const Icon(Icons.add),
          label: const Text(
            'Yeni Kilo Ölçümü Ekle',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(height: 16),
        KiloGrafikKarti(analiz: kiloAnaliz, theme: theme),
        const SizedBox(height: 16),
        if (reversed.isEmpty)
          const _EmptyRecordCard(
            message: 'Henüz kilo ölçümü yok. İlk kilo ölçümünü ekleyerek grafiği oluşturun.',
          )
        else
          ...reversed.map((kilo) {
            final originalIndex = kiloAnaliz.siraliKayitlar.indexOf(kilo);
            final aykiriZ = kiloAnaliz.aykiriZSkorlari[originalIndex];
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: aykiriZ != null
                    ? Border.all(color: Colors.red.shade300, width: 1.5)
                    : null,
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: aykiriZ != null ? Colors.red.shade50 : theme.light,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      aykiriZ != null
                          ? Icons.warning_amber_rounded
                          : Icons.monitor_weight_outlined,
                      color: aykiriZ != null
                          ? Colors.red.shade700
                          : theme.accentForSurface,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${kilo.kiloKg.toStringAsFixed(2)} kg',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          aykiriZ != null
                              ? '${_formatDate(kilo.tarih)} • Aykırı değer (z = ${aykiriZ.toStringAsFixed(2)})'
                              : _formatDate(kilo.tarih),
                          style: TextStyle(
                            color: aykiriZ != null
                                ? Colors.red.shade700
                                : Colors.grey,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Sil',
                    icon: const Icon(Icons.delete_outline, color: Colors.grey),
                    onPressed: () async {
                      final updatedList = _careData.kilolar
                          .where((e) => e.id != kilo.id)
                          .toList();
                      await _saveCareData(
                        _careData.copyWith(kilolar: updatedList),
                      );
                    },
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }

  // 4. SEKME: İSTATİSTİK
  Widget _buildIstatistikTab(
    FurColorTheme theme,
    KiloAnalizSonucu kilo,
    BeslenmeAnalizSonucu beslenme,
    AsiAnalizSonucu asi,
  ) {
    final accent = theme.accentForSurface;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        // 1) KİLO ANALİZİ
        _AnalizBolumKarti(
          icon: Icons.monitor_weight_outlined,
          title: '1) Kilo Analizi',
          theme: theme,
          children: [
            if (!kilo.veriVar)
              _YetersizVeriKutusu(mesaj: kilo.yetersizVeriMesaji!)
            else ...[
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _MetrikKutu(
                    etiket: 'Ortalama',
                    deger: '${kilo.ortalama!.toStringAsFixed(2)} kg',
                    accent: accent,
                    bg: theme.light,
                  ),
                  _MetrikKutu(
                    etiket: 'Ortanca (Medyan)',
                    deger: '${kilo.ortanca!.toStringAsFixed(2)} kg',
                    accent: accent,
                    bg: theme.light,
                  ),
                  _MetrikKutu(
                    etiket: 'Standart Sapma',
                    deger: kilo.siraliKayitlar.length < 2
                        ? 'En az 2 kayıt'
                        : '${kilo.standartSapma!.toStringAsFixed(2)} kg',
                    accent: accent,
                    bg: theme.light,
                  ),
                  _MetrikKutu(
                    etiket: 'En Küçük',
                    deger: '${kilo.enKucuk!.toStringAsFixed(2)} kg',
                    accent: accent,
                    bg: theme.light,
                  ),
                  _MetrikKutu(
                    etiket: 'En Büyük',
                    deger: '${kilo.enBuyuk!.toStringAsFixed(2)} kg',
                    accent: accent,
                    bg: theme.light,
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Trend (Basit doğrusal regresyon)
              if (kilo.haftalikEgim != null)
                _BilgiSatiriKutusu(
                  icon: kilo.trendYorumu == 'artış'
                      ? Icons.trending_up
                      : kilo.trendYorumu == 'azalış'
                      ? Icons.trending_down
                      : Icons.trending_flat,
                  baslik: 'Kilo Trendi (Doğrusal Regresyon)',
                  aciklama:
                      'Haftada ${kilo.haftalikEgim! >= 0 ? '+' : ''}${kilo.haftalikEgim!.toStringAsFixed(2)} kg (${kilo.trendYorumu})',
                  accent: accent,
                  bg: theme.light,
                )
              else
                _YetersizVeriKutusu(mesaj: kilo.trendMesaji!),

              const SizedBox(height: 12),

              // Hareketli ortalama (son 3 ölçüm) çizgili grafik + aykırı değerler
              KiloGrafikKarti(analiz: kilo, theme: theme),

              const SizedBox(height: 12),

              // Aykırı değer (z-skoru |z| > 2) uyarısı
              if (kilo.siraliKayitlar.length < 3)
                const _YetersizVeriKutusu(
                  mesaj: 'Aykırı değer (z-skoru) analizi için en az 3 ölçüm gerekir.',
                )
              else if (kilo.aykiriZSkorlari.isNotEmpty)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.red.shade300),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        color: Colors.red.shade700,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Aykırı ölçüm uyarısı (|z| > 2): '
                          '${kilo.aykiriZSkorlari.entries.map((e) {
                            final item = kilo.siraliKayitlar[e.key];
                            return '${_formatDate(item.tarih)} (${item.kiloKg.toStringAsFixed(2)} kg, z=${e.value.toStringAsFixed(2)})';
                          }).join(', ')}. Ölçüm hatası veya ani değişim olabilir.',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: Colors.red.shade900,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              else
                _BilgiSatiriKutusu(
                  icon: Icons.check_circle_outline,
                  baslik: 'Aykırı Değer Kontrolü (|z| > 2)',
                  aciklama: 'Aykırı kilo ölçümü tespit edilmedi.',
                  accent: accent,
                  bg: theme.light,
                ),

              const SizedBox(height: 12),

              // Ortalama kilo için %95 güven aralığı
              if (kilo.guvenAlt != null && kilo.guvenUst != null)
                _BilgiSatiriKutusu(
                  icon: Icons.straighten,
                  baslik: 'Ortalama Kilo İçin %95 Güven Aralığı',
                  aciklama:
                      '${kilo.guvenAlt!.toStringAsFixed(2)} kg – ${kilo.guvenUst!.toStringAsFixed(2)} kg '
                      '(küçük örneklem t-tablosu: t = ${kilo.kullanilanTDegeri!.toStringAsFixed(2)}, n = ${kilo.siraliKayitlar.length})',
                  accent: accent,
                  bg: theme.light,
                )
              else
                _YetersizVeriKutusu(mesaj: kilo.guvenAraligiMesaji!),
            ],
            const SizedBox(height: 12),
            const _TibbiUyariNotu(),
          ],
        ),

        const SizedBox(height: 18),

        // 2) BESLENME ANALİZİ
        _AnalizBolumKarti(
          icon: Icons.restaurant_outlined,
          title: '2) Beslenme Analizi',
          theme: theme,
          children: [
            if (!beslenme.veriVar)
              _YetersizVeriKutusu(mesaj: beslenme.yetersizVeriMesaji!)
            else ...[
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _MetrikKutu(
                    etiket: 'Günlük Ort. Mama',
                    deger:
                        '${beslenme.gunlukOrtalamaGram!.toStringAsFixed(1)} g',
                    accent: accent,
                    bg: theme.light,
                  ),
                  _MetrikKutu(
                    etiket: 'Standart Sapma',
                    deger: beslenme.toplamGunSayisi < 2
                        ? 'En az 2 gün'
                        : '${beslenme.gunlukStandartSapma!.toStringAsFixed(1)} g',
                    accent: accent,
                    bg: theme.light,
                  ),
                  _MetrikKutu(
                    etiket: 'Kayıtlı Gün',
                    deger: '${beslenme.toplamGunSayisi} gün',
                    accent: accent,
                    bg: theme.light,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (beslenme.yuzdeDegisim != null)
                _BilgiSatiriKutusu(
                  icon: Icons.compare_arrows,
                  baslik: 'Son 7 Gün vs Önceki 7 Gün',
                  aciklama:
                      'Son 7 gün: ${beslenme.son7GunOrtalama!.toStringAsFixed(1)} g/gün • '
                      'Önceki 7 gün: ${beslenme.onceki7GunOrtalama!.toStringAsFixed(1)} g/gün • '
                      'Değişim: ${beslenme.yuzdeDegisim! >= 0 ? '+' : ''}%${beslenme.yuzdeDegisim!.toStringAsFixed(1)}',
                  accent: accent,
                  bg: theme.light,
                )
              else
                _YetersizVeriKutusu(mesaj: beslenme.karsilastirmaMesaji!),
              const SizedBox(height: 12),
              if (beslenme.pearsonKorelasyon != null)
                _BilgiSatiriKutusu(
                  icon: Icons.scatter_plot_outlined,
                  baslik: 'Mama – Kilo Pearson Korelasyonu',
                  aciklama:
                      'r = ${beslenme.pearsonKorelasyon!.toStringAsFixed(2)} (${beslenme.korelasyonYorumu}, ${beslenme.eslesenHaftaSayisi} hafta eşleşti)',
                  accent: accent,
                  bg: theme.light,
                )
              else
                _YetersizVeriKutusu(mesaj: beslenme.korelasyonMesaji!),
            ],
            const SizedBox(height: 12),
            const _TibbiUyariNotu(),
          ],
        ),

        const SizedBox(height: 18),

        // 3) AŞI / VETERİNER ANALİZİ
        _AnalizBolumKarti(
          icon: Icons.vaccines_outlined,
          title: '3) Aşı / Veteriner Analizi',
          theme: theme,
          children: [
            if (!asi.veriVar)
              _YetersizVeriKutusu(mesaj: asi.yetersizVeriMesaji!)
            else ...[
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _MetrikKutu(
                    etiket: 'Toplam Aşı',
                    deger: '${asi.toplamAsiSayisi} kayıt',
                    accent: accent,
                    bg: theme.light,
                  ),
                  _MetrikKutu(
                    etiket: 'Geciken Aşı Oranı',
                    deger: '%${asi.gecikenOranYuzde!.toStringAsFixed(1)}',
                    accent: accent,
                    bg: theme.light,
                  ),
                  _MetrikKutu(
                    etiket: 'Geciken Sayısı',
                    deger: '${asi.gecikenAsiSayisi} aşı',
                    accent: accent,
                    bg: theme.light,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (asi.ortalamaKalanGun != null)
                _BilgiSatiriKutusu(
                  icon: Icons.event_available,
                  baslik: 'Bir Sonraki Aşıya Ortalama Kalan Gün',
                  aciklama:
                      'Ortalama ${asi.ortalamaKalanGun!.toStringAsFixed(1)} gün '
                      '(en yakın aşı: ${asi.enYakinKalanGun} gün sonra, ${asi.yaklasanAsiSayisi} planlı aşı)',
                  accent: accent,
                  bg: theme.light,
                )
              else
                _YetersizVeriKutusu(mesaj: asi.yaklasanMesaji!),
            ],
            const SizedBox(height: 12),
            const _TibbiUyariNotu(),
          ],
        ),
      ],
    );
  }
}

// ---------------------------------------------------------
// KİLO GRAFİĞİ (GERÇEK ÖLÇÜM + HAREKETLİ ORTALAMA + AYKIRI DEĞER)
// ---------------------------------------------------------

class KiloGrafikKarti extends StatelessWidget {
  final KiloAnalizSonucu analiz;
  final FurColorTheme theme;

  const KiloGrafikKarti({super.key, required this.analiz, required this.theme});

  @override
  Widget build(BuildContext context) {
    final accent = theme.accentForSurface;
    final maColor = theme.isLight
        ? Colors.teal.shade700
        : Colors.amber.shade800;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.show_chart, color: accent),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Kilo Grafiği ve Hareketli Ortalama',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (analiz.siraliKayitlar.length < 2)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Text(
                'Çizgi grafik için en az 2 kilo ölçümü gerekir.',
                style: TextStyle(color: Colors.grey, fontSize: 13),
              ),
            )
          else ...[
            SizedBox(
              height: 170,
              width: double.infinity,
              child: CustomPaint(
                painter: _KiloGrafikPainter(
                  analiz: analiz,
                  lineColor: accent,
                  movingAvgColor: maColor,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 14,
              runSpacing: 6,
              children: [
                _GrafikLejant(color: accent, etiket: 'Kilo (kg)'),
                _GrafikLejant(
                  color: maColor,
                  etiket: 'Hareketli Ort. (son 3 ölçüm)',
                  kesikli: true,
                ),
                if (analiz.aykiriZSkorlari.isNotEmpty)
                  _GrafikLejant(
                    color: Colors.red.shade700,
                    etiket: 'Aykırı değer (|z| > 2)',
                  ),
              ],
            ),
            if (analiz.siraliKayitlar.length < 3) ...[
              const SizedBox(height: 6),
              const Text(
                'Not: Hareketli ortalama çizgisi en az 3 ölçüm olduğunda çizilir.',
                style: TextStyle(color: Colors.grey, fontSize: 11.5),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _GrafikLejant extends StatelessWidget {
  final Color color;
  final String etiket;
  final bool kesikli;

  const _GrafikLejant({
    required this.color,
    required this.etiket,
    this.kesikli = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 14,
          height: 3.5,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
            border: kesikli ? Border.all(color: color, width: 0.5) : null,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          etiket,
          style: const TextStyle(fontSize: 11.5, color: Colors.black87),
        ),
      ],
    );
  }
}

class _KiloGrafikPainter extends CustomPainter {
  final KiloAnalizSonucu analiz;
  final Color lineColor;
  final Color movingAvgColor;

  const _KiloGrafikPainter({
    required this.analiz,
    required this.lineColor,
    required this.movingAvgColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final records = analiz.siraliKayitlar;
    if (records.length < 2) return;

    const leftPad = 38.0;
    const rightPad = 14.0;
    const topPad = 12.0;
    const bottomPad = 24.0;

    final chartWidth = size.width - leftPad - rightPad;
    final chartHeight = size.height - topPad - bottomPad;
    if (chartWidth <= 0 || chartHeight <= 0) return;

    final minKg = analiz.enKucuk ?? 0.0;
    final maxKg = analiz.enBuyuk ?? 1.0;
    final range = (maxKg - minKg).abs() < 0.05 ? 0.2 : (maxKg - minKg);
    final paddedMin = minKg - range * 0.15;
    final paddedMax = maxKg + range * 0.15;
    final span = paddedMax - paddedMin;

    Offset pointAt(int index, double kg) {
      final x = leftPad + (index / (records.length - 1)) * chartWidth;
      final normY = (kg - paddedMin) / span;
      final y = topPad + chartHeight - (normY * chartHeight);
      return Offset(x, y);
    }

    // Yatay kılavuz çizgileri ve Y ekseni etiketleri
    final gridPaint = Paint()
      ..color = Colors.grey.shade200
      ..strokeWidth = 1;

    for (int step = 0; step <= 2; step++) {
      final value = paddedMin + (span * step / 2);
      final y = topPad + chartHeight - (step / 2) * chartHeight;
      canvas.drawLine(
        Offset(leftPad, y),
        Offset(leftPad + chartWidth, y),
        gridPaint,
      );
      final tp = TextPainter(
        text: TextSpan(
          text: value.toStringAsFixed(1),
          style: const TextStyle(fontSize: 10, color: Colors.grey),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(2, y - tp.height / 2));
    }

    // Gerçek kilo çizgisi
    final weightPath = Path();
    for (int i = 0; i < records.length; i++) {
      final pt = pointAt(i, records[i].kiloKg);
      if (i == 0) {
        weightPath.moveTo(pt.dx, pt.dy);
      } else {
        weightPath.lineTo(pt.dx, pt.dy);
      }
    }
    canvas.drawPath(
      weightPath,
      Paint()
        ..color = lineColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round,
    );

    // Hareketli ortalama (son 3 ölçüm) kesikli çizgisi
    final maPoints = <Offset>[];
    for (int i = 0; i < analiz.hareketliOrtalama.length; i++) {
      final ma = analiz.hareketliOrtalama[i];
      if (ma != null) {
        maPoints.add(pointAt(i, ma));
      }
    }
    if (maPoints.length >= 2) {
      final maPaint = Paint()
        ..color = movingAvgColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round;

      for (int i = 0; i < maPoints.length - 1; i++) {
        _drawDashedLine(canvas, maPoints[i], maPoints[i + 1], maPaint);
      }
    }

    // Ölçüm noktaları ve |z| > 2 aykırı değer vurgusu
    for (int i = 0; i < records.length; i++) {
      final pt = pointAt(i, records[i].kiloKg);
      final isOutlier = analiz.aykiriZSkorlari.containsKey(i);
      if (isOutlier) {
        canvas.drawCircle(pt, 7, Paint()..color = Colors.red.shade100);
        canvas.drawCircle(pt, 4.5, Paint()..color = Colors.red.shade700);
      } else {
        canvas.drawCircle(pt, 4, Paint()..color = lineColor);
        canvas.drawCircle(pt, 2, Paint()..color = Colors.white);
      }
    }

    // İlk ve son tarih etiketleri
    final firstLabel =
        '${records.first.tarih.day}.${records.first.tarih.month}';
    final lastLabel = '${records.last.tarih.day}.${records.last.tarih.month}';
    final tpFirst = TextPainter(
      text: TextSpan(
        text: firstLabel,
        style: const TextStyle(fontSize: 10, color: Colors.grey),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tpFirst.paint(canvas, Offset(leftPad, size.height - 16));

    final tpLast = TextPainter(
      text: TextSpan(
        text: lastLabel,
        style: const TextStyle(fontSize: 10, color: Colors.grey),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tpLast.paint(
      canvas,
      Offset(leftPad + chartWidth - tpLast.width, size.height - 16),
    );
  }

  void _drawDashedLine(Canvas canvas, Offset p1, Offset p2, Paint paint) {
    final total = (p2 - p1).distance;
    if (total <= 0) return;
    final dir = (p2 - p1) / total;
    const dashLen = 6.0;
    const gapLen = 4.0;
    double dist = 0.0;
    while (dist < total) {
      final end = math.min(dist + dashLen, total);
      canvas.drawLine(p1 + dir * dist, p1 + dir * end, paint);
      dist += dashLen + gapLen;
    }
  }

  @override
  bool shouldRepaint(covariant _KiloGrafikPainter oldDelegate) => true;
}

// ---------------------------------------------------------
// İSTATİSTİK YARDIMCI KARTLARI
// ---------------------------------------------------------

class _AnalizBolumKarti extends StatelessWidget {
  final IconData icon;
  final String title;
  final FurColorTheme theme;
  final List<Widget> children;

  const _AnalizBolumKarti({
    required this.icon,
    required this.title,
    required this.theme,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: theme.light,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: theme.accentForSurface),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    );
  }
}

class _MetrikKutu extends StatelessWidget {
  final String etiket;
  final String deger;
  final Color accent;
  final Color bg;

  const _MetrikKutu({
    required this.etiket,
    required this.deger,
    required this.accent,
    required this.bg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            etiket,
            style: const TextStyle(fontSize: 11.5, color: Colors.black54),
          ),
          const SizedBox(height: 3),
          Text(
            deger,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: accent,
            ),
          ),
        ],
      ),
    );
  }
}

class _BilgiSatiriKutusu extends StatelessWidget {
  final IconData icon;
  final String baslik;
  final String aciklama;
  final Color accent;
  final Color bg;

  const _BilgiSatiriKutusu({
    required this.icon,
    required this.baslik,
    required this.aciklama,
    required this.accent,
    required this.bg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bg.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: accent, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  baslik,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: accent,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  aciklama,
                  style: const TextStyle(fontSize: 13, color: Colors.black87),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _YetersizVeriKutusu extends StatelessWidget {
  final String mesaj;

  const _YetersizVeriKutusu({required this.mesaj});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline, size: 18, color: Colors.grey),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              mesaj,
              style: const TextStyle(fontSize: 13, color: Colors.black54),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyRecordCard extends StatelessWidget {
  final String message;

  const _EmptyRecordCard({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        message,
        style: const TextStyle(color: Colors.grey, fontSize: 14),
      ),
    );
  }
}

class _TibbiUyariNotu extends StatelessWidget {
  const _TibbiUyariNotu();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8E7),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFEBD299)),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.medical_information_outlined,
            size: 16,
            color: Color(0xFF7D5A18),
          ),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              kTibbiUyariNotu,
              style: TextStyle(fontSize: 11.5, color: Color(0xFF6B4E15)),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailInfoCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final FurColorTheme theme;

  const _DetailInfoCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: theme.light,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: theme.accentForSurface),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(color: Colors.grey, fontSize: 12),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------
// BAKIM KARTI
// ---------------------------------------------------------

class CareCard extends StatelessWidget {
  final String icon;
  final String title;
  final String value;
  final Color color;

  const CareCard({
    super.key,
    required this.icon,
    required this.title,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(icon, style: const TextStyle(fontSize: 25)),
          const SizedBox(height: 12),
          Text(title, style: const TextStyle(color: Colors.grey)),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------
// SAĞLIK
// ---------------------------------------------------------

class HealthScreen extends StatelessWidget {
  final Pet pet;
  final Color primaryColor;

  const HealthScreen({
    super.key,
    required this.pet,
    required this.primaryColor,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'Sağlık',
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            '${pet.name} için sağlık kayıtları',
            style: const TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 25),
          HealthCard(
            icon: '💉',
            title: 'Aşı Takvimi',
            subtitle: 'Kuduz aşısına 18 gün kaldı',
            color: primaryColor,
          ),
          HealthCard(
            icon: '🩺',
            title: 'Veteriner Geçmişi',
            subtitle: 'Son kontrol: 12 Kasım 2026',
            color: primaryColor,
          ),
          HealthCard(
            icon: '📄',
            title: 'Sağlık Belgeleri',
            subtitle: '3 kayıt mevcut',
            color: primaryColor,
          ),
          HealthCard(
            icon: '📅',
            title: 'Randevular',
            subtitle: 'Yaklaşan randevu bulunuyor',
            color: primaryColor,
          ),
        ],
      ),
    );
  }
}

class HealthCard extends StatelessWidget {
  final String icon;
  final String title;
  final String subtitle;
  final Color color;

  const HealthCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Text(icon, style: const TextStyle(fontSize: 28)),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 17,
                  ),
                ),
                const SizedBox(height: 5),
                Text(subtitle, style: const TextStyle(color: Colors.grey)),
              ],
            ),
          ),
          Icon(Icons.arrow_forward_ios, size: 15, color: color),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------
// İSTATİSTİK
// ---------------------------------------------------------

class StatisticsScreen extends StatelessWidget {
  final Pet pet;
  final Color primaryColor;

  const StatisticsScreen({
    super.key,
    required this.pet,
    required this.primaryColor,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'İstatistikler',
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            "${pet.name}'ın son 30 günlük verileri",
            style: const TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 25),
          StatisticCard(
            icon: '🍖',
            title: 'Beslenme Düzeni',
            value: '%91',
            description: 'Beslenme rutininde düzenli bir seyir görülüyor.',
            color: primaryColor,
          ),
          StatisticCard(
            icon: '💧',
            title: 'Su Tüketimi',
            value: '620 ml',
            description: 'Günlük ortalama su tüketimi.',
            color: primaryColor,
          ),
          StatisticCard(
            icon: '🏃',
            title: 'Aktivite',
            value: '34 dk',
            description: 'Geçen aya göre %12 artış.',
            color: primaryColor,
          ),
          StatisticCard(
            icon: '🧼',
            title: 'Bakım Düzeni',
            value: '%87',
            description: 'Bakım görevlerinin zamanında tamamlanma oranı.',
            color: primaryColor,
          ),
          const SizedBox(height: 15),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '📈 Haftalık Aktivite',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    StatisticBar(day: 'Pzt', height: 45, color: primaryColor),
                    StatisticBar(day: 'Sal', height: 60, color: primaryColor),
                    StatisticBar(day: 'Çar', height: 50, color: primaryColor),
                    StatisticBar(day: 'Per', height: 75, color: primaryColor),
                    StatisticBar(day: 'Cum', height: 65, color: primaryColor),
                    StatisticBar(day: 'Cmt', height: 85, color: primaryColor),
                    StatisticBar(day: 'Paz', height: 70, color: primaryColor),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class StatisticCard extends StatelessWidget {
  final String icon;
  final String title;
  final String value;
  final String description;
  final Color color;

  const StatisticCard({
    super.key,
    required this.icon,
    required this.title,
    required this.value,
    required this.description,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Text(icon, style: const TextStyle(fontSize: 30)),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 5),
                Text(
                  description,
                  style: const TextStyle(color: Colors.grey, fontSize: 12),
                ),
              ],
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class StatisticBar extends StatelessWidget {
  final String day;
  final double height;
  final Color color;

  const StatisticBar({
    super.key,
    required this.day,
    required this.height,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Container(
          width: 22,
          height: height,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.78),
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        const SizedBox(height: 6),
        Text(day, style: const TextStyle(fontSize: 11, color: Colors.grey)),
      ],
    );
  }
}

// ---------------------------------------------------------
// MAĞAZA
// ---------------------------------------------------------

class StoreScreen extends StatelessWidget {
  final Color primaryColor;

  const StoreScreen({super.key, required this.primaryColor});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'Patili Mağaza',
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'Dostunuz için seçilmiş ürünler',
            style: TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 25),
          ProductCard(
            emoji: '🍖',
            title: 'Doğal İçerikli Mama',
            price: '349 TL',
            color: primaryColor,
          ),
          ProductCard(
            emoji: '🧸',
            title: 'Geri Dönüştürülebilir Oyuncak',
            price: '179 TL',
            color: primaryColor,
          ),
          ProductCard(
            emoji: '🧴',
            title: 'Doğal İçerikli Şampuan',
            price: '219 TL',
            color: primaryColor,
          ),
        ],
      ),
    );
  }
}

class ProductCard extends StatelessWidget {
  final String emoji;
  final String title;
  final String price;
  final Color color;

  const ProductCard({
    super.key,
    required this.emoji,
    required this.title,
    required this.price,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            width: 65,
            height: 65,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Center(
              child: Text(emoji, style: const TextStyle(fontSize: 30)),
            ),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(
                  price,
                  style: TextStyle(color: color, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () {},
            icon: Icon(Icons.add_shopping_cart, color: color),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------
// PROFİL
// ---------------------------------------------------------

class ProfileScreen extends StatelessWidget {
  final List<Pet> pets;
  final int activePetIndex;
  final Pet pet;
  final Color primaryColor;
  final Future<void> Function(int) onSelectPet;
  final VoidCallback onAddPetTap;
  final Future<void> Function(int) onOpenPetDetail;

  const ProfileScreen({
    super.key,
    required this.pets,
    required this.activePetIndex,
    required this.pet,
    required this.primaryColor,
    required this.onSelectPet,
    required this.onAddPetTap,
    required this.onOpenPetDetail,
  });

  void _showPetsSheet(BuildContext context) {
    final theme = pet.colorTheme;
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Hayvanlarım',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () {
                        Navigator.of(sheetContext).pop();
                        onAddPetTap();
                      },
                      icon: Icon(Icons.add, color: theme.accentForSurface),
                      label: Text(
                        'Yeni Ekle',
                        style: TextStyle(color: theme.accentForSurface),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ...List.generate(pets.length, (index) {
                  final item = pets[index];
                  final itemTheme = item.colorTheme;
                  final isCurrent = index == activePetIndex;
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      backgroundColor: itemTheme.primary,
                      child: Text(item.emoji),
                    ),
                    title: Text(
                      item.name,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text('${item.type} • ${item.furColorDisplay}'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (isCurrent)
                          Icon(
                            Icons.check_circle,
                            color: itemTheme.accentForSurface,
                          ),
                        IconButton(
                          icon: const Icon(Icons.open_in_new, size: 20),
                          onPressed: () {
                            Navigator.of(sheetContext).pop();
                            onOpenPetDetail(index);
                          },
                        ),
                      ],
                    ),
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      onSelectPet(index);
                    },
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = pet.colorTheme;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'Profil',
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 25),
          Center(
            child: CircleAvatar(
              radius: 45,
              backgroundColor: theme.light,
              child: Text(pet.emoji, style: const TextStyle(fontSize: 45)),
            ),
          ),
          const SizedBox(height: 12),
          Center(
            child: Text(
              pet.name,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 30),
          ProfileItem(
            icon: Icons.pets,
            title: 'Hayvanlarım (${pets.length})',
            color: primaryColor,
            onTap: () => _showPetsSheet(context),
          ),
          ProfileItem(
            icon: Icons.notifications_none,
            title: 'Bildirimler',
            color: primaryColor,
          ),
          ProfileItem(
            icon: Icons.settings_outlined,
            title: 'Ayarlar',
            color: primaryColor,
          ),
          ProfileItem(
            icon: Icons.help_outline,
            title: 'Destek',
            color: primaryColor,
          ),
        ],
      ),
    );
  }
}

class ProfileItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final Color color;
  final VoidCallback? onTap;

  const ProfileItem({
    super.key,
    required this.icon,
    required this.title,
    required this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(17),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Icon(icon, color: color),
              const SizedBox(width: 15),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
              ),
              const Icon(Icons.arrow_forward_ios, size: 15, color: Colors.grey),
            ],
          ),
        ),
      ),
    );
  }
}
