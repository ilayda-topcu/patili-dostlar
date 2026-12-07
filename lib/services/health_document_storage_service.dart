import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../models/health/health_document.dart';

import 'package:shared_preferences/shared_preferences.dart';

class HealthDocumentStorageException implements Exception {
  final String message;

  const HealthDocumentStorageException(this.message);

  @override
  String toString() => message;
}

class HealthDocumentStorageService {
  static const String _documentPrefix = 'patili_dostlar_health_documents_v1_';
  static const int maxFileSizeBytes = 15 * 1024 * 1024;

  static String mimeForExtension(String extension) =>
      _mimeForExtension(extension);

  static bool validateFileBytes(List<int> bytes, String extension) {
    final normalized = extension.toLowerCase().replaceFirst('.', '');
    final mimeType = _mimeForExtension(normalized);
    if (mimeType.isEmpty) return false;
    return bytes.length <= maxFileSizeBytes &&
        _matchesMime(bytes, normalized, mimeType);
  }

  static String _safePetId(String petId) {
    final sanitized = petId.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    return sanitized.isEmpty ? 'unknown_pet' : sanitized;
  }

  static String _mimeForExtension(String extension) {
    switch (extension.toLowerCase()) {
      case 'pdf':
        return 'application/pdf';
      case 'png':
        return 'image/png';
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      default:
        return '';
    }
  }

  static Future<HealthDocument?> pickAndStore({
    required String petId,
    required String name,
    required HealthDocumentCategory category,
    required DateTime documentDate,
    required String description,
  }) async {
    final result = await FilePicker.pickFile(
      dialogTitle: 'Sağlık belgesi seç',
      type: FileType.custom,
      allowedExtensions: const ['pdf', 'png', 'jpg', 'jpeg'],
    );
    if (result == null) return null;

    final file = result;
    final extension = (file.extension ?? '').toLowerCase();
    final mimeType = _mimeForExtension(extension);
    if (mimeType.isEmpty) {
      throw const HealthDocumentStorageException(
        'Yalnızca PDF, PNG, JPG ve JPEG dosyaları desteklenir.',
      );
    }

    final size = await file.length();
    if (size == null) {
      throw const HealthDocumentStorageException('Dosya boyutu okunamadı.');
    }
    if (size <= 0) {
      throw const HealthDocumentStorageException('Seçilen dosya boş.');
    }
    if (size > maxFileSizeBytes) {
      throw const HealthDocumentStorageException(
        'Dosya boyutu 15 MB sınırını aşamaz.',
      );
    }

    final path = file.path;
    if (path == null || path.isEmpty) {
      throw const HealthDocumentStorageException(
        'Seçilen dosyanın geçerli bir yolu bulunamadı.',
      );
    }
    final source = File(path);
    if (!await source.exists()) {
      throw const HealthDocumentStorageException(
        'Dosya bulunamadı veya erişilemedi.',
      );
    }

    final bytes = await source.readAsBytes();
    if (!_matchesMime(bytes, extension, mimeType)) {
      throw const HealthDocumentStorageException(
        'Dosya içeriği uzantısı veya MIME türüyle uyumsuz.',
      );
    }

    final documentsDirectory = await getApplicationDocumentsDirectory();
    final petDirectory = Directory(
      '${documentsDirectory.path}${Platform.pathSeparator}'
      'health_documents${Platform.pathSeparator}${_safePetId(petId)}',
    );
    if (!await petDirectory.exists()) {
      await petDirectory.create(recursive: true);
    }

    final now = DateTime.now();
    final id = 'document_${now.microsecondsSinceEpoch}_${_safePetId(petId)}';
    final destination = File(
      '${petDirectory.path}${Platform.pathSeparator}'
      '$id.$extension',
    );
    await source.copy(destination.path);

    final document = HealthDocument(
      id: id,
      petId: petId,
      name: name.trim(),
      category: category,
      documentDate: documentDate,
      description: description.trim(),
      filePath: destination.path,
      mimeType: mimeType,
      fileSize: bytes.length,
      createdAt: now,
      updatedAt: now,
    );
    await addDocument(document);
    return document;
  }

  static bool _matchesMime(List<int> bytes, String extension, String mimeType) {
    if (extension == 'pdf') {
      final signature = String.fromCharCodes(bytes.take(5));
      return mimeType == 'application/pdf' && signature == '%PDF-';
    }
    if (extension == 'png') {
      if (bytes.length < 8) return false;
      const signature = [137, 80, 78, 71, 13, 10, 26, 10];
      for (var index = 0; index < signature.length; index++) {
        if (bytes[index] != signature[index]) return false;
      }
      return mimeType == 'image/png';
    }
    if (extension == 'jpg' || extension == 'jpeg') {
      return bytes.length >= 3 &&
          bytes[0] == 0xFF &&
          bytes[1] == 0xD8 &&
          bytes[2] == 0xFF &&
          mimeType == 'image/jpeg';
    }
    return false;
  }

  static Future<List<HealthDocument>> loadForPet(String petId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('$_documentPrefix$petId');
    if (raw == null || raw.trim().isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      final documents = decoded
          .whereType<Map>()
          .map(
            (item) => HealthDocument.fromJson(Map<String, dynamic>.from(item)),
          )
          .where((document) => document.petId == petId)
          .toList();
      documents.sort(
        (left, right) => right.documentDate.compareTo(left.documentDate),
      );
      return documents;
    } catch (_) {
      return [];
    }
  }

  static Future<void> saveForPet(
    String petId,
    List<HealthDocument> documents,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      '$_documentPrefix$petId',
      jsonEncode(
        documents
            .where((document) => document.petId == petId)
            .map((document) => document.toJson())
            .toList(),
      ),
    );
  }

  static Future<void> addDocument(HealthDocument document) async {
    final documents = await loadForPet(document.petId);
    await saveForPet(document.petId, [...documents, document]);
  }

  static Future<void> updateDocument(HealthDocument document) async {
    final documents = await loadForPet(document.petId);
    final updated = documents.where((item) => item.id != document.id).toList();
    await saveForPet(document.petId, [
      ...updated,
      document.copyWith(updatedAt: DateTime.now()),
    ]);
  }

  static Future<void> deleteDocument(
    String petId,
    HealthDocument document,
  ) async {
    if (document.petId != petId) {
      throw const HealthDocumentStorageException('Belge bu hayvana ait değil.');
    }
    final documents = await loadForPet(petId);
    await saveForPet(
      petId,
      documents.where((item) => item.id != document.id).toList(),
    );
    final file = File(document.filePath);
    if (await file.exists()) {
      try {
        await file.delete();
      } catch (_) {
        // Metadata silindiğinde dosyanın kalan kısmı sonraki temizlikte yok sayılır.
      }
    }
  }

  static Future<bool> fileExists(HealthDocument document) =>
      File(document.filePath).exists();
}
