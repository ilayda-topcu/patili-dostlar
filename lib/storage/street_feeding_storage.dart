import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/street_feeding_point.dart';

class StreetFeedingStorage {
  static const String _key = 'patili_dostlar_street_feeding_points_v1';
  static const int _schemaVersion = 1;

  static Future<List<StreetFeedingPoint>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null || raw.trim().isEmpty) return [];

    try {
      final decoded = jsonDecode(raw);
      final List<dynamic> entries;
      if (decoded is List) {
        entries = decoded;
      } else if (decoded is Map<String, dynamic>) {
        final version = decoded['version'];
        if (version is int && version > _schemaVersion) {
          throw const FormatException('Desteklenmeyen kayıt sürümü.');
        }
        final points = decoded['points'];
        if (points is! List) {
          throw const FormatException('Besleme noktaları verisi geçersiz.');
        }
        entries = points;
      } else {
        throw const FormatException('Besleme noktaları verisi geçersiz.');
      }

      return entries
          .map(
            (entry) => StreetFeedingPoint.fromJson(
              Map<String, dynamic>.from(entry as Map),
            ),
          )
          .toList();
    } on FormatException {
      rethrow;
    } catch (error) {
      throw FormatException(
        'Besleme kayıtları okunamadı. Mevcut veriler korunuyor.',
        error,
      );
    }
  }

  static Future<void> save(List<StreetFeedingPoint> points) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode({
      'version': _schemaVersion,
      'points': points.map((point) => point.toJson()).toList(),
    });
    final saved = await prefs.setString(_key, encoded);
    if (!saved) {
      throw StateError('Besleme kayıtları cihazda saklanamadı.');
    }
  }
}
