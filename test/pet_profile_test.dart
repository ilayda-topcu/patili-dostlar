import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patili_dostlar/main.dart';

void main() {
  group('Pet profile persistence', () {
    test('loads legacy records without the new profile fields', () {
      final pet = Pet.fromJson({
        'name': 'Luna',
        'type': 'Kedi',
        'breed': 'Tekir',
        'furColor': 'Sarman',
        'age': 2,
      });

      expect(pet.name, 'Luna');
      expect(pet.gender, isNull);
      expect(pet.furPattern, isNull);
      expect(pet.description, isNull);
      expect(pet.galleryImagePath, isNull);
    });

    test('round-trips the new profile details through JSON', () {
      final accent = FurColorTheme.accentOptions[0].color.toARGB32();
      final pet = Pet(
        id: 'profile-1',
        name: 'Misket',
        type: 'Kedi',
        breed: 'Tekir',
        furColor: 'Gri',
        age: 4,
        gender: 'Dişi',
        furPattern: 'Çizgili',
        description: 'Sakin ve oyuncu',
        galleryImagePath: 'profile-1.jpg',
        customThemeColor: accent,
      );

      final restored = Pet.fromJson(pet.toJson());

      expect(restored.gender, 'Dişi');
      expect(restored.furPattern, 'Çizgili');
      expect(restored.description, 'Sakin ve oyuncu');
      expect(restored.galleryImagePath, 'profile-1.jpg');
      expect(restored.customThemeColor, accent);
      expect(restored.colorTheme.accentForSurface, Color(accent));
    });

    test('uses the fur pattern when color is not specified', () {
      final pet = Pet(
        name: 'Bulut',
        type: 'Kedi',
        breed: 'Melez',
        furColor: null,
        age: 1,
        furPattern: 'Gri tekir',
      );

      expect(pet.colorTheme.primary, FurColorTheme.options[3].primary);
    });
  });
}
