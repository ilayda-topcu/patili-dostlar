enum ParasiteType { internal, external, combined }

class ParasiteRecord {
  final String id;
  final String petId;
  final ParasiteType type;
  final String productName;
  final DateTime appliedDate;
  final DateTime? nextDueDate;
  final int? reminderLeadDays;
  final bool nextDueCompleted;
  final String veterinarian;
  final String notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  const ParasiteRecord({
    required this.id,
    required this.petId,
    required this.type,
    required this.productName,
    required this.appliedDate,
    this.nextDueDate,
    this.reminderLeadDays,
    this.nextDueCompleted = false,
    this.veterinarian = '',
    this.notes = '',
    required this.createdAt,
    required this.updatedAt,
  });

  factory ParasiteRecord.fromJson(Map<String, dynamic> json) {
    final now = DateTime.now();
    final rawType = json['type']?.toString();
    return ParasiteRecord(
      id: (json['id'] ?? '').toString(),
      petId: (json['petId'] ?? '').toString(),
      type: ParasiteType.values.firstWhere(
        (value) => value.name == rawType,
        orElse: () => ParasiteType.combined,
      ),
      productName: (json['productName'] ?? '').toString(),
      appliedDate:
          DateTime.tryParse((json['appliedDate'] ?? '').toString()) ?? now,
      nextDueDate: DateTime.tryParse((json['nextDueDate'] ?? '').toString()),
      reminderLeadDays: json['reminderLeadDays'] is int &&
              (json['reminderLeadDays'] as int) >= 0 &&
              (json['reminderLeadDays'] as int) <= 1
          ? json['reminderLeadDays'] as int
          : null,
      nextDueCompleted: json['nextDueCompleted'] == true,
      veterinarian: (json['veterinarian'] ?? '').toString(),
      notes: (json['notes'] ?? '').toString(),
      createdAt: DateTime.tryParse((json['createdAt'] ?? '').toString()) ?? now,
      updatedAt: DateTime.tryParse((json['updatedAt'] ?? '').toString()) ?? now,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'petId': petId,
    'type': type.name,
    'productName': productName,
    'appliedDate': appliedDate.toIso8601String(),
    'nextDueDate': nextDueDate?.toIso8601String(),
    'reminderLeadDays': reminderLeadDays,
    'nextDueCompleted': nextDueCompleted,
    'veterinarian': veterinarian,
    'notes': notes,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  ParasiteRecord copyWith({
    String? id,
    String? petId,
    ParasiteType? type,
    String? productName,
    DateTime? appliedDate,
    DateTime? nextDueDate,
    bool clearNextDueDate = false,
    int? reminderLeadDays,
    bool clearReminderLeadDays = false,
    bool? nextDueCompleted,
    String? veterinarian,
    String? notes,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => ParasiteRecord(
    id: id ?? this.id,
    petId: petId ?? this.petId,
    type: type ?? this.type,
    productName: productName ?? this.productName,
    appliedDate: appliedDate ?? this.appliedDate,
    nextDueDate: clearNextDueDate ? null : nextDueDate ?? this.nextDueDate,
    reminderLeadDays: clearReminderLeadDays
        ? null
        : reminderLeadDays ?? this.reminderLeadDays,
    nextDueCompleted: nextDueCompleted ?? this.nextDueCompleted,
    veterinarian: veterinarian ?? this.veterinarian,
    notes: notes ?? this.notes,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
}
