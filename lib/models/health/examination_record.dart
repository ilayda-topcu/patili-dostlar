class ExaminationRecord {
  final String id;
  final String petId;
  final DateTime examinationDate;
  final String veterinarianName;
  final String clinicName;
  final String examinationReason;
  final String diagnosis;
  final String treatment;
  final DateTime? nextAppointment;
  final int? reminderLeadDays;
  final bool appointmentCompleted;
  final String notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  const ExaminationRecord({
    required this.id,
    required this.petId,
    required this.examinationDate,
    this.veterinarianName = '',
    this.clinicName = '',
    this.examinationReason = '',
    this.diagnosis = '',
    this.treatment = '',
    this.nextAppointment,
    this.reminderLeadDays,
    this.appointmentCompleted = false,
    this.notes = '',
    required this.createdAt,
    required this.updatedAt,
  });

  factory ExaminationRecord.fromJson(Map<String, dynamic> json) {
    final now = DateTime.now();
    return ExaminationRecord(
      id: (json['id'] ?? '').toString(),
      petId: (json['petId'] ?? json['pet_id'] ?? '').toString(),
      examinationDate:
          DateTime.tryParse((json['examinationDate'] ?? '').toString()) ?? now,
      veterinarianName: (json['veterinarianName'] ?? json['hekim'] ?? '')
          .toString(),
      clinicName: (json['clinicName'] ?? json['klinik'] ?? '').toString(),
      examinationReason:
          (json['examinationReason'] ?? json['muayeneSebebi'] ?? '').toString(),
      diagnosis: (json['diagnosis'] ?? json['tani'] ?? '').toString(),
      treatment: (json['treatment'] ?? json['tedavi'] ?? '').toString(),
      nextAppointment: DateTime.tryParse(
        (json['nextAppointment'] ?? '').toString(),
      ),
      reminderLeadDays: json['reminderLeadDays'] is int &&
              (json['reminderLeadDays'] as int) >= 0 &&
              (json['reminderLeadDays'] as int) <= 1
          ? json['reminderLeadDays'] as int
          : null,
      appointmentCompleted: json['appointmentCompleted'] == true,
      notes: (json['notes'] ?? json['not'] ?? '').toString(),
      createdAt: DateTime.tryParse((json['createdAt'] ?? '').toString()) ?? now,
      updatedAt: DateTime.tryParse((json['updatedAt'] ?? '').toString()) ?? now,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'petId': petId,
    'examinationDate': examinationDate.toIso8601String(),
    'veterinarianName': veterinarianName,
    'clinicName': clinicName,
    'examinationReason': examinationReason,
    'diagnosis': diagnosis,
    'treatment': treatment,
    'notes': notes,
    'nextAppointment': nextAppointment?.toIso8601String(),
    'reminderLeadDays': reminderLeadDays,
    'appointmentCompleted': appointmentCompleted,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  ExaminationRecord copyWith({
    String? id,
    String? petId,
    DateTime? examinationDate,
    String? veterinarianName,
    String? clinicName,
    String? examinationReason,
    String? diagnosis,
    String? treatment,
    DateTime? nextAppointment,
    bool clearNextAppointment = false,
    int? reminderLeadDays,
    bool clearReminderLeadDays = false,
    bool? appointmentCompleted,
    String? notes,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ExaminationRecord(
      id: id ?? this.id,
      petId: petId ?? this.petId,
      examinationDate: examinationDate ?? this.examinationDate,
      veterinarianName: veterinarianName ?? this.veterinarianName,
      clinicName: clinicName ?? this.clinicName,
      examinationReason: examinationReason ?? this.examinationReason,
      diagnosis: diagnosis ?? this.diagnosis,
      treatment: treatment ?? this.treatment,
      nextAppointment: clearNextAppointment
          ? null
          : (nextAppointment ?? this.nextAppointment),
      reminderLeadDays: clearReminderLeadDays
          ? null
          : reminderLeadDays ?? this.reminderLeadDays,
      appointmentCompleted:
          appointmentCompleted ?? this.appointmentCompleted,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
