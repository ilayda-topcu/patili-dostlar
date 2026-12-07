enum RecoveryStatus { recovering, recovered, chronic }

RecoveryStatus _parseRecoveryStatus(dynamic value) {
  final name = value?.toString().toLowerCase();
  for (final status in RecoveryStatus.values) {
    if (status.name == name) return status;
  }
  return RecoveryStatus.recovering;
}

class DiseaseRecord {
  final String id;
  final String petId;
  final String diseaseName;
  final String symptoms;
  final DateTime diagnosisDate;
  final String treatment;
  final String veterinarian;
  final RecoveryStatus recoveryStatus;
  final String notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  const DiseaseRecord({
    required this.id,
    required this.petId,
    required this.diseaseName,
    this.symptoms = '',
    required this.diagnosisDate,
    this.treatment = '',
    this.veterinarian = '',
    this.recoveryStatus = RecoveryStatus.recovering,
    this.notes = '',
    required this.createdAt,
    required this.updatedAt,
  });

  factory DiseaseRecord.fromJson(Map<String, dynamic> json) {
    final now = DateTime.now();
    return DiseaseRecord(
      id: (json['id'] ?? '').toString(),
      petId: (json['petId'] ?? json['pet_id'] ?? '').toString(),
      diseaseName: (json['diseaseName'] ?? json['hastalikAdi'] ?? '')
          .toString(),
      symptoms: (json['symptoms'] ?? json['belirtiler'] ?? '').toString(),
      diagnosisDate:
          DateTime.tryParse((json['diagnosisDate'] ?? '').toString()) ?? now,
      treatment: (json['treatment'] ?? json['tedavi'] ?? '').toString(),
      veterinarian: (json['veterinarian'] ?? json['hekim'] ?? '').toString(),
      recoveryStatus: _parseRecoveryStatus(json['recoveryStatus']),
      notes: (json['notes'] ?? json['not'] ?? '').toString(),
      createdAt: DateTime.tryParse((json['createdAt'] ?? '').toString()) ?? now,
      updatedAt: DateTime.tryParse((json['updatedAt'] ?? '').toString()) ?? now,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'petId': petId,
    'diseaseName': diseaseName,
    'symptoms': symptoms,
    'diagnosisDate': diagnosisDate.toIso8601String(),
    'treatment': treatment,
    'veterinarian': veterinarian,
    'recoveryStatus': recoveryStatus.name,
    'notes': notes,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  DiseaseRecord copyWith({
    String? id,
    String? petId,
    String? diseaseName,
    String? symptoms,
    DateTime? diagnosisDate,
    String? treatment,
    String? veterinarian,
    RecoveryStatus? recoveryStatus,
    String? notes,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return DiseaseRecord(
      id: id ?? this.id,
      petId: petId ?? this.petId,
      diseaseName: diseaseName ?? this.diseaseName,
      symptoms: symptoms ?? this.symptoms,
      diagnosisDate: diagnosisDate ?? this.diagnosisDate,
      treatment: treatment ?? this.treatment,
      veterinarian: veterinarian ?? this.veterinarian,
      recoveryStatus: recoveryStatus ?? this.recoveryStatus,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
