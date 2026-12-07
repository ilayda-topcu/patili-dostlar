enum MedicineStatus { active, completed, cancelled }

enum MedicineDoseStatus { taken, skipped }

class MedicineDoseLog {
  final String id;
  final DateTime recordedAt;
  final MedicineDoseStatus status;
  final String notes;

  const MedicineDoseLog({
    required this.id,
    required this.recordedAt,
    required this.status,
    this.notes = '',
  });

  factory MedicineDoseLog.fromJson(Map<String, dynamic> json) =>
      MedicineDoseLog(
        id: (json['id'] ?? '').toString(),
        recordedAt:
            DateTime.tryParse((json['recordedAt'] ?? '').toString()) ??
            DateTime.now(),
        status: MedicineDoseStatus.values.firstWhere(
          (status) => status.name == json['status'],
          orElse: () => MedicineDoseStatus.taken,
        ),
        notes: (json['notes'] ?? '').toString(),
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'recordedAt': recordedAt.toIso8601String(),
    'status': status.name,
    'notes': notes,
  };
}

MedicineStatus _parseMedicineStatus(dynamic value) {
  final name = value?.toString().toLowerCase();
  for (final status in MedicineStatus.values) {
    if (status.name == name) return status;
  }
  return MedicineStatus.active;
}

class MedicineRecord {
  final String id;
  final String petId;
  final String medicineName;
  final String dosage;
  final String frequency;
  final DateTime startDate;
  final DateTime? endDate;
  final String veterinarian;
  final String usageInstructions;
  final String notes;
  final MedicineStatus status;
  final List<MedicineDoseLog> doseLogs;
  final DateTime createdAt;
  final DateTime updatedAt;

  const MedicineRecord({
    required this.id,
    required this.petId,
    required this.medicineName,
    this.dosage = '',
    this.frequency = '',
    required this.startDate,
    this.endDate,
    this.veterinarian = '',
    this.usageInstructions = '',
    this.notes = '',
    this.status = MedicineStatus.active,
    this.doseLogs = const [],
    required this.createdAt,
    required this.updatedAt,
  });

  factory MedicineRecord.fromJson(Map<String, dynamic> json) {
    final now = DateTime.now();
    return MedicineRecord(
      id: (json['id'] ?? '').toString(),
      petId: (json['petId'] ?? json['pet_id'] ?? '').toString(),
      medicineName: (json['medicineName'] ?? json['ilacAdi'] ?? '').toString(),
      dosage: (json['dosage'] ?? json['doz'] ?? '').toString(),
      frequency: (json['frequency'] ?? json['kullanimSikligi'] ?? '')
          .toString(),
      startDate: DateTime.tryParse((json['startDate'] ?? '').toString()) ?? now,
      endDate: DateTime.tryParse((json['endDate'] ?? '').toString()),
      veterinarian: (json['veterinarian'] ?? json['hekim'] ?? '').toString(),
      usageInstructions:
          (json['usageInstructions'] ?? json['kullanimTalimatlari'] ?? '')
              .toString(),
      notes: (json['notes'] ?? json['not'] ?? '').toString(),
      status: _parseMedicineStatus(json['status']),
      doseLogs: json['doseLogs'] is List
          ? (json['doseLogs'] as List)
                .whereType<Map>()
                .map(
                  (item) =>
                      MedicineDoseLog.fromJson(Map<String, dynamic>.from(item)),
                )
                .toList()
          : const [],
      createdAt: DateTime.tryParse((json['createdAt'] ?? '').toString()) ?? now,
      updatedAt: DateTime.tryParse((json['updatedAt'] ?? '').toString()) ?? now,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'petId': petId,
    'medicineName': medicineName,
    'dosage': dosage,
    'frequency': frequency,
    'startDate': startDate.toIso8601String(),
    'endDate': endDate?.toIso8601String(),
    'veterinarian': veterinarian,
    'usageInstructions': usageInstructions,
    'notes': notes,
    'status': status.name,
    'doseLogs': doseLogs.map((item) => item.toJson()).toList(),
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  MedicineRecord copyWith({
    String? id,
    String? petId,
    String? medicineName,
    String? dosage,
    String? frequency,
    DateTime? startDate,
    DateTime? endDate,
    bool clearEndDate = false,
    String? veterinarian,
    String? usageInstructions,
    String? notes,
    MedicineStatus? status,
    List<MedicineDoseLog>? doseLogs,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return MedicineRecord(
      id: id ?? this.id,
      petId: petId ?? this.petId,
      medicineName: medicineName ?? this.medicineName,
      dosage: dosage ?? this.dosage,
      frequency: frequency ?? this.frequency,
      startDate: startDate ?? this.startDate,
      endDate: clearEndDate ? null : (endDate ?? this.endDate),
      veterinarian: veterinarian ?? this.veterinarian,
      usageInstructions: usageInstructions ?? this.usageInstructions,
      notes: notes ?? this.notes,
      status: status ?? this.status,
      doseLogs: doseLogs ?? this.doseLogs,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
