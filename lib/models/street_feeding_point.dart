enum StreetCareType { food, water, healthObservation, veterinarySupport, note }

extension StreetCareTypeDetails on StreetCareType {
  String get label => switch (this) {
    StreetCareType.food => 'Mama verildi',
    StreetCareType.water => 'Su yenilendi',
    StreetCareType.healthObservation => 'Sağlık gözlemi',
    StreetCareType.veterinarySupport => 'Veteriner desteği gerekli',
    StreetCareType.note => 'Gönüllü notu',
  };
}

class StreetCareLog {
  final String id;
  final StreetCareType type;
  final DateTime occurredAt;
  final String note;

  const StreetCareLog({
    required this.id,
    required this.type,
    required this.occurredAt,
    this.note = '',
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type.name,
    'occurredAt': occurredAt.toIso8601String(),
    'note': note,
  };

  factory StreetCareLog.fromJson(Map<String, dynamic> json) {
    final typeName = json['type'];
    final type = StreetCareType.values.firstWhere(
      (value) => value.name == typeName,
      orElse: () => StreetCareType.note,
    );
    final occurredAt = DateTime.tryParse(json['occurredAt']?.toString() ?? '');
    if (occurredAt == null) {
      throw const FormatException('Bakım kaydının tarihi geçersiz.');
    }

    return StreetCareLog(
      id: _requiredString(json['id'], 'Bakım kaydı kimliği'),
      type: type,
      occurredAt: occurredAt,
      note: json['note']?.toString() ?? '',
    );
  }
}

class StreetFeedingPoint {
  final String id;
  final String name;
  final double latitude;
  final double longitude;
  final String address;
  final String animalType;
  final DateTime? lastFoodAt;
  final DateTime? lastWaterAt;
  final bool needsWater;
  final String volunteerNote;
  final String? photoPath;
  final List<StreetCareLog> history;

  const StreetFeedingPoint({
    required this.id,
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.address,
    required this.animalType,
    this.lastFoodAt,
    this.lastWaterAt,
    this.needsWater = false,
    this.volunteerNote = '',
    this.photoPath,
    this.history = const [],
  });

  StreetFeedingPoint copyWith({
    String? name,
    double? latitude,
    double? longitude,
    String? address,
    String? animalType,
    DateTime? lastFoodAt,
    DateTime? lastWaterAt,
    bool? needsWater,
    String? volunteerNote,
    String? photoPath,
    bool clearPhotoPath = false,
    List<StreetCareLog>? history,
  }) {
    return StreetFeedingPoint(
      id: id,
      name: name ?? this.name,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      address: address ?? this.address,
      animalType: animalType ?? this.animalType,
      lastFoodAt: lastFoodAt ?? this.lastFoodAt,
      lastWaterAt: lastWaterAt ?? this.lastWaterAt,
      needsWater: needsWater ?? this.needsWater,
      volunteerNote: volunteerNote ?? this.volunteerNote,
      photoPath: clearPhotoPath ? null : photoPath ?? this.photoPath,
      history: history ?? this.history,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'latitude': latitude,
    'longitude': longitude,
    'address': address,
    'animalType': animalType,
    'lastFoodAt': lastFoodAt?.toIso8601String(),
    'lastWaterAt': lastWaterAt?.toIso8601String(),
    'needsWater': needsWater,
    'volunteerNote': volunteerNote,
    'photoPath': photoPath,
    'history': history.map((entry) => entry.toJson()).toList(),
  };

  factory StreetFeedingPoint.fromJson(Map<String, dynamic> json) {
    final latitude = _coordinate(json['latitude'], 'Enlem', -90, 90);
    final longitude = _coordinate(json['longitude'], 'Boylam', -180, 180);
    final historyValue = json['history'];
    if (historyValue != null && historyValue is! List) {
      throw const FormatException('Besleme geçmişi geçersiz.');
    }

    final lastFoodAt = _optionalDate(json['lastFoodAt']);
    final lastWaterAt = _optionalDate(json['lastWaterAt']);
    return StreetFeedingPoint(
      id: _requiredString(json['id'], 'Nokta kimliği'),
      name: _requiredString(json['name'], 'Nokta adı'),
      latitude: latitude,
      longitude: longitude,
      address: json['address']?.toString() ?? '',
      animalType: json['animalType']?.toString() ?? 'Kedi',
      lastFoodAt: lastFoodAt,
      lastWaterAt: lastWaterAt,
      needsWater: json['needsWater'] == true,
      volunteerNote: json['volunteerNote']?.toString() ?? '',
      photoPath: _optionalString(json['photoPath']),
      history: (historyValue as List<dynamic>? ?? const [])
          .map(
            (entry) =>
                StreetCareLog.fromJson(Map<String, dynamic>.from(entry as Map)),
          )
          .toList(),
    );
  }
}

String _requiredString(dynamic value, String fieldName) {
  if (value is String && value.trim().isNotEmpty) return value;
  throw FormatException('$fieldName eksik veya geçersiz.');
}

String? _optionalString(dynamic value) {
  if (value is! String || value.trim().isEmpty) return null;
  return value;
}

DateTime? _optionalDate(dynamic value) {
  if (value == null) return null;
  final date = DateTime.tryParse(value.toString());
  if (date == null) throw const FormatException('Kayıt tarihi geçersiz.');
  return date;
}

double _coordinate(dynamic value, String name, double min, double max) {
  final coordinate = value is num
      ? value.toDouble()
      : double.tryParse(value?.toString() ?? '');
  if (coordinate == null ||
      !coordinate.isFinite ||
      coordinate < min ||
      coordinate > max) {
    throw FormatException('$name değeri geçersiz.');
  }
  return coordinate;
}
