enum HealthDocumentCategory {
  vaccineCards,
  veterinaryReports,
  laboratoryResults,
  testsAndExaminations,
  prescriptions,
  other,
}

extension HealthDocumentCategoryUi on HealthDocumentCategory {
  String get label {
    switch (this) {
      case HealthDocumentCategory.vaccineCards:
        return 'Aşı kartları';
      case HealthDocumentCategory.veterinaryReports:
        return 'Veteriner raporları';
      case HealthDocumentCategory.laboratoryResults:
        return 'Laboratuvar sonuçları';
      case HealthDocumentCategory.testsAndExaminations:
        return 'Tahlil ve tetkikler';
      case HealthDocumentCategory.prescriptions:
        return 'Reçeteler';
      case HealthDocumentCategory.other:
        return 'Diğer sağlık belgeleri';
    }
  }
}

class HealthDocument {
  final String id;
  final String petId;
  final String name;
  final HealthDocumentCategory category;
  final DateTime documentDate;
  final String description;
  final String filePath;
  final String mimeType;
  final int fileSize;
  final DateTime createdAt;
  final DateTime updatedAt;

  const HealthDocument({
    required this.id,
    required this.petId,
    required this.name,
    required this.category,
    required this.documentDate,
    this.description = '',
    required this.filePath,
    required this.mimeType,
    required this.fileSize,
    required this.createdAt,
    required this.updatedAt,
  });

  factory HealthDocument.fromJson(Map<String, dynamic> json) {
    final now = DateTime.now();
    final categoryName = (json['category'] ?? json['kategori'] ?? '')
        .toString();
    final category =
        HealthDocumentCategory.values
            .cast<HealthDocumentCategory?>()
            .firstWhere(
              (item) => item?.name == categoryName,
              orElse: () => null,
            ) ??
        HealthDocumentCategory.other;
    final size = json['fileSize'];
    return HealthDocument(
      id: (json['id'] ?? '').toString(),
      petId: (json['petId'] ?? '').toString(),
      name: (json['name'] ?? json['nameWithoutExtension'] ?? 'Belge')
          .toString(),
      category: category,
      documentDate:
          DateTime.tryParse((json['documentDate'] ?? '').toString()) ?? now,
      description: (json['description'] ?? json['aciklama'] ?? '').toString(),
      filePath: (json['filePath'] ?? '').toString(),
      mimeType: (json['mimeType'] ?? '').toString(),
      fileSize: size is num
          ? size.toInt()
          : int.tryParse(size?.toString() ?? '') ?? 0,
      createdAt: DateTime.tryParse((json['createdAt'] ?? '').toString()) ?? now,
      updatedAt: DateTime.tryParse((json['updatedAt'] ?? '').toString()) ?? now,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'petId': petId,
    'name': name,
    'category': category.name,
    'documentDate': documentDate.toIso8601String(),
    'description': description,
    'filePath': filePath,
    'mimeType': mimeType,
    'fileSize': fileSize,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  HealthDocument copyWith({
    String? id,
    String? petId,
    String? name,
    HealthDocumentCategory? category,
    DateTime? documentDate,
    String? description,
    String? filePath,
    String? mimeType,
    int? fileSize,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return HealthDocument(
      id: id ?? this.id,
      petId: petId ?? this.petId,
      name: name ?? this.name,
      category: category ?? this.category,
      documentDate: documentDate ?? this.documentDate,
      description: description ?? this.description,
      filePath: filePath ?? this.filePath,
      mimeType: mimeType ?? this.mimeType,
      fileSize: fileSize ?? this.fileSize,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  String get extension {
    final dot = filePath.lastIndexOf('.');
    if (dot < 0) return '';
    return filePath.substring(dot + 1).toLowerCase();
  }

  bool get isPdf => mimeType == 'application/pdf' || extension == 'pdf';

  bool get isImage =>
      mimeType.startsWith('image/') &&
      (extension == 'png' || extension == 'jpg' || extension == 'jpeg');
}
