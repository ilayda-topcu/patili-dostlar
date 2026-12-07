class SymptomLogRecord {
  final String id;
  final String petId;
  final DateTime recordedAt;
  final String symptom;
  final String notes;
  final int? severity;

  const SymptomLogRecord({
    required this.id,
    required this.petId,
    required this.recordedAt,
    required this.symptom,
    this.notes = '',
    this.severity,
  });

  factory SymptomLogRecord.fromJson(Map<String, dynamic> json) {
    final rawSeverity = json['severity'];
    return SymptomLogRecord(
      id: (json['id'] ?? '').toString(),
      petId: (json['petId'] ?? '').toString(),
      recordedAt:
          DateTime.tryParse((json['recordedAt'] ?? '').toString()) ??
          DateTime.now(),
      symptom: (json['symptom'] ?? '').toString(),
      notes: (json['notes'] ?? '').toString(),
      severity: rawSeverity is num ? rawSeverity.toInt() : null,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'petId': petId,
    'recordedAt': recordedAt.toIso8601String(),
    'symptom': symptom,
    'notes': notes,
    'severity': severity,
  };

  SymptomLogRecord copyWith({
    String? id,
    String? petId,
    DateTime? recordedAt,
    String? symptom,
    String? notes,
    int? severity,
    bool clearSeverity = false,
  }) => SymptomLogRecord(
    id: id ?? this.id,
    petId: petId ?? this.petId,
    recordedAt: recordedAt ?? this.recordedAt,
    symptom: symptom ?? this.symptom,
    notes: notes ?? this.notes,
    severity: clearSeverity ? null : severity ?? this.severity,
  );
}
