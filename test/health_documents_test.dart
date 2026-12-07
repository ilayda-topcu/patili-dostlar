import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:patili_dostlar/models/health/health_document.dart';
import 'package:patili_dostlar/services/health_document_storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('validates PDF, PNG and JPEG signatures and rejects invalid files', () {
    expect(
      HealthDocumentStorageService.validateFileBytes([
        0x25,
        0x50,
        0x44,
        0x46,
        0x2D,
        1,
        2,
      ], 'pdf'),
      isTrue,
    );
    expect(
      HealthDocumentStorageService.validateFileBytes([
        137,
        80,
        78,
        71,
        13,
        10,
        26,
        10,
        1,
      ], 'png'),
      isTrue,
    );
    expect(
      HealthDocumentStorageService.validateFileBytes([
        0xFF,
        0xD8,
        0xFF,
        1,
        2,
      ], 'jpg'),
      isTrue,
    );
    expect(
      HealthDocumentStorageService.validateFileBytes([1, 2, 3, 4], 'pdf'),
      isFalse,
    );
    expect(
      HealthDocumentStorageService.validateFileBytes([
        0x25,
        0x50,
        0x44,
        0x46,
        0x2D,
      ], 'gif'),
      isFalse,
    );
  });

  test('rejects files larger than 15 MB', () {
    final bytes = List<int>.filled(
      HealthDocumentStorageService.maxFileSizeBytes + 1,
      0,
    );
    expect(
      HealthDocumentStorageService.validateFileBytes(bytes, 'pdf'),
      isFalse,
    );
  });

  test('document JSON round-trip preserves metadata and petId', () {
    final now = DateTime(2026, 12, 6);
    final document = HealthDocument(
      id: 'document-1',
      petId: 'pet-a',
      name: 'Kuduz raporu',
      category: HealthDocumentCategory.veterinaryReports,
      documentDate: now,
      description: 'Kontrol raporu',
      filePath: '/tmp/report.pdf',
      mimeType: 'application/pdf',
      fileSize: 1024,
      createdAt: now,
      updatedAt: now,
    );

    final restored = HealthDocument.fromJson(document.toJson());
    expect(restored.id, 'document-1');
    expect(restored.petId, 'pet-a');
    expect(restored.name, 'Kuduz raporu');
    expect(restored.category, HealthDocumentCategory.veterinaryReports);
    expect(restored.isPdf, isTrue);
  });

  test('documents persist, update and stay isolated between pets', () async {
    final now = DateTime.now();
    final tempDirectory = await Directory.systemTemp.createTemp(
      'health-document-test',
    );
    addTearDown(() async {
      if (await tempDirectory.exists()) {
        await tempDirectory.delete(recursive: true);
      }
    });
    final tempFile = File(
      '${tempDirectory.path}${Platform.pathSeparator}pet-a.pdf',
    );
    await tempFile.writeAsBytes([0x25, 0x50, 0x44, 0x46, 0x2D]);

    final documentA = HealthDocument(
      id: 'document-a',
      petId: 'pet-a',
      name: 'A raporu',
      category: HealthDocumentCategory.veterinaryReports,
      documentDate: now,
      filePath: tempFile.path,
      mimeType: 'application/pdf',
      fileSize: 5,
      createdAt: now,
      updatedAt: now,
    );
    await HealthDocumentStorageService.addDocument(documentA);

    final documentB = documentA.copyWith(
      id: 'document-b',
      petId: 'pet-b',
      name: 'B raporu',
      filePath: tempFile.path,
    );
    await HealthDocumentStorageService.addDocument(documentB);

    var petADocuments = await HealthDocumentStorageService.loadForPet('pet-a');
    var petBDocuments = await HealthDocumentStorageService.loadForPet('pet-b');
    expect(petADocuments.map((item) => item.id), ['document-a']);
    expect(petBDocuments.map((item) => item.id), ['document-b']);

    final updated = documentA.copyWith(name: 'Güncel rapor');
    await HealthDocumentStorageService.updateDocument(updated);
    petADocuments = await HealthDocumentStorageService.loadForPet('pet-a');
    expect(petADocuments.single.name, 'Güncel rapor');

    await HealthDocumentStorageService.deleteDocument('pet-a', updated);
    petADocuments = await HealthDocumentStorageService.loadForPet('pet-a');
    expect(petADocuments, isEmpty);
    expect(await tempFile.exists(), isFalse);
  });
}
