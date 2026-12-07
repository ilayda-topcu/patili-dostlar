class HealthMeasurement {
  final String id;
  final String petId;
  final DateTime measurementDate;
  final double weight;
  final double? height;
  final String notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  const HealthMeasurement({
    required this.id,
    required this.petId,
    required this.measurementDate,
    required this.weight,
    this.height,
    this.notes = '',
    required this.createdAt,
    required this.updatedAt,
  });

  factory HealthMeasurement.fromJson(Map<String, dynamic> json) {
    final now = DateTime.now();
    num? parseNum(dynamic value) => value is num
        ? value
        : double.tryParse(value?.toString().replaceAll(',', '.') ?? '');

    return HealthMeasurement(
      id: (json['id'] ?? '').toString(),
      petId: (json['petId'] ?? json['pet_id'] ?? '').toString(),
      measurementDate:
          DateTime.tryParse((json['measurementDate'] ?? '').toString()) ?? now,
      weight:
          parseNum(json['weight'])?.toDouble() ??
          parseNum(json['kiloKg'])?.toDouble() ??
          0,
      height: parseNum(json['height'])?.toDouble(),
      notes: (json['notes'] ?? json['not'] ?? '').toString(),
      createdAt: DateTime.tryParse((json['createdAt'] ?? '').toString()) ?? now,
      updatedAt: DateTime.tryParse((json['updatedAt'] ?? '').toString()) ?? now,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'petId': petId,
    'measurementDate': measurementDate.toIso8601String(),
    'weight': weight,
    'height': height,
    'notes': notes,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  HealthMeasurement copyWith({
    String? id,
    String? petId,
    DateTime? measurementDate,
    double? weight,
    double? height,
    bool clearHeight = false,
    String? notes,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return HealthMeasurement(
      id: id ?? this.id,
      petId: petId ?? this.petId,
      measurementDate: measurementDate ?? this.measurementDate,
      weight: weight ?? this.weight,
      height: clearHeight ? null : (height ?? this.height),
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
