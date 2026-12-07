enum VaccineStatus { scheduled, completed, overdue }

VaccineStatus _parseVaccineStatus(dynamic value) {
  final name = value?.toString().toLowerCase();
  for (final status in VaccineStatus.values) {
    if (status.name == name) return status;
  }
  return VaccineStatus.scheduled;
}

class VaccineRecord {
  final String id;
  final String petId;
  final String vaccineName;
  final DateTime vaccineDate;
  final DateTime? nextDueDate;
  final String veterinarian;
  final String clinicName;
  final String notes;
  final VaccineStatus status;
  final int? reminderLeadDays;
  final bool calendarEventCompleted;
  final DateTime createdAt;
  final DateTime updatedAt;

  const VaccineRecord({
    required this.id,
    required this.petId,
    required this.vaccineName,
    required this.vaccineDate,
    this.nextDueDate,
    this.veterinarian = '',
    this.clinicName = '',
    this.notes = '',
    this.status = VaccineStatus.scheduled,
    this.reminderLeadDays,
    this.calendarEventCompleted = false,
    required this.createdAt,
    required this.updatedAt,
  });

  factory VaccineRecord.fromJson(Map<String, dynamic> json) {
    final now = DateTime.now();
    return VaccineRecord(
      id: (json['id'] ?? '').toString(),
      petId: (json['petId'] ?? json['pet_id'] ?? '').toString(),
      vaccineName: (json['vaccineName'] ?? json['asiAdi'] ?? '').toString(),
      vaccineDate:
          DateTime.tryParse(
            (json['vaccineDate'] ?? json['planlananTarih'] ?? '').toString(),
          ) ??
          now,
      nextDueDate: DateTime.tryParse((json['nextDueDate'] ?? '').toString()),
      veterinarian: (json['veterinarian'] ?? json['hekim'] ?? '').toString(),
      clinicName: (json['clinicName'] ?? json['klinik'] ?? '').toString(),
      notes: (json['notes'] ?? json['not'] ?? '').toString(),
      status: _parseVaccineStatus(json['status']),
      reminderLeadDays: json['reminderLeadDays'] is int &&
              (json['reminderLeadDays'] as int) >= 0 &&
              (json['reminderLeadDays'] as int) <= 1
          ? json['reminderLeadDays'] as int
          : null,
      calendarEventCompleted: json['calendarEventCompleted'] == true,
      createdAt: DateTime.tryParse((json['createdAt'] ?? '').toString()) ?? now,
      updatedAt: DateTime.tryParse((json['updatedAt'] ?? '').toString()) ?? now,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'petId': petId,
    'vaccineName': vaccineName,
    'vaccineDate': vaccineDate.toIso8601String(),
    'nextDueDate': nextDueDate?.toIso8601String(),
    'veterinarian': veterinarian,
    'clinicName': clinicName,
    'notes': notes,
    'status': status.name,
    'reminderLeadDays': reminderLeadDays,
    'calendarEventCompleted': calendarEventCompleted,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  VaccineRecord copyWith({
    String? id,
    String? petId,
    String? vaccineName,
    DateTime? vaccineDate,
    DateTime? nextDueDate,
    bool clearNextDueDate = false,
    String? veterinarian,
    String? clinicName,
    String? notes,
    VaccineStatus? status,
    int? reminderLeadDays,
    bool clearReminderLeadDays = false,
    bool? calendarEventCompleted,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return VaccineRecord(
      id: id ?? this.id,
      petId: petId ?? this.petId,
      vaccineName: vaccineName ?? this.vaccineName,
      vaccineDate: vaccineDate ?? this.vaccineDate,
      nextDueDate: clearNextDueDate ? null : (nextDueDate ?? this.nextDueDate),
      veterinarian: veterinarian ?? this.veterinarian,
      clinicName: clinicName ?? this.clinicName,
      notes: notes ?? this.notes,
      status: status ?? this.status,
      reminderLeadDays: clearReminderLeadDays
          ? null
          : reminderLeadDays ?? this.reminderLeadDays,
      calendarEventCompleted:
          calendarEventCompleted ?? this.calendarEventCompleted,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
